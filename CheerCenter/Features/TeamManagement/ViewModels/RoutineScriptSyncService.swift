//
//  RoutineScriptSyncService.swift
//  CheerCenter
//
//  Created by Ian Richardson on 2024-12-01.
//

import Combine
import CoreData
import Foundation

/// A service that synchronizes the `RoutineScriptViewModel` state with Core Data entities.
/// Acts as a coordinator, delegating to specialized mappers for sync operations.
@MainActor
final class RoutineScriptSyncService {
    /// Stream of updates when Core Data changes require the script to be reloaded.
    let scriptDidUpdate: AsyncStream<([RoutineScriptSection], [RoutineDifficultyCategoryPlan])>

    private let team: Team
    private let coreDataService: BaseCoreDataService
    private let mainContext: NSManagedObjectContext
    private var isSyncing = false
    private var isSyncingToCoreData = false
    private var debounceTask: Task<Void, Never>?
    private var continuation:
        AsyncStream<([RoutineScriptSection], [RoutineDifficultyCategoryPlan])>.Continuation?

    private static let syncDebounceInterval: UInt64 = 500_000_000  // 500ms
    private static let syncCompletionDelay: UInt64 = 100_000_000  // 100ms

    // MARK: - Lazy Mappers

    private lazy var toCoreDataMapper = RoutineScriptToCoreDataMapper()
    private lazy var fromCoreDataMapper = RoutineScriptFromCoreDataMapper(
        team: team, mainContext: mainContext)

    // MARK: - Initialization

    init(team: Team, coreDataService: BaseCoreDataService, mainContext: NSManagedObjectContext) {
        self.team = team
        self.coreDataService = coreDataService
        self.mainContext = mainContext

        // Create AsyncStream for script updates
        var continuation:
            AsyncStream<([RoutineScriptSection], [RoutineDifficultyCategoryPlan])>
                .Continuation?
        self.scriptDidUpdate = AsyncStream(
            ([RoutineScriptSection], [RoutineDifficultyCategoryPlan]).self
        ) { continuation = $0 }
        self.continuation = continuation

        setupCoreDataObservers()
        LegacyIdentityMigrationService.performMigration(for: team, coreDataService: coreDataService)
    }

    deinit {
        debounceTask?.cancel()
        continuation?.finish()
    }

    // MARK: - Sync Control

    /// Temporarily disable reverse sync to prevent observers from syncing back during bulk operations.
    /// Call `enableReverseSync()` when the operation is complete.
    func disableReverseSync() {
        isSyncingToCoreData = true
    }

    /// Re-enable reverse sync after a bulk operation completes.
    func enableReverseSync() {
        isSyncingToCoreData = false
    }

    // MARK: - Sync to Core Data

    func syncToCoreData(
        sections: [RoutineScriptSection], categories: [RoutineDifficultyCategoryPlan]
    ) async -> NSManagedObjectContext? {
        guard !isSyncing else { return nil }
        isSyncing = true
        isSyncingToCoreData = true  // Disable reverse sync before starting

        var usedContext: NSManagedObjectContext?
        do {
            try await coreDataService.performInBackgroundAndSave {
                [weak self] (context: NSManagedObjectContext) in
                usedContext = context  // Capture the context
                guard let self = self,
                    let teamInContext = try context.existingObject(with: self.team.objectID)
                        as? Team
                else {
                    throw NSError(
                        domain: "RoutineScriptSyncService", code: -1,
                        userInfo: [
                            NSLocalizedDescriptionKey: "Failed to fetch team in background context"
                        ])
                }
                let routine = self.toCoreDataMapper.ensureRoutineExists(
                    for: teamInContext, in: context)
                let sectionMap = self.toCoreDataMapper.syncSectionsToRoutine(
                    routine: routine, sections: sections, context: context)
                self.toCoreDataMapper.syncDifficultyCategoriesToSkills(
                    routine: routine, team: teamInContext, categories: categories,
                    sections: sections, sectionMap: sectionMap, context: context)
            }
        } catch { CoreDataErrorLogger.log(error, context: "syncToCoreData") }
        // Clean up state after the async operation is complete.
        do {
            try await Task.sleep(nanoseconds: Self.syncCompletionDelay)
        } catch {
            // Task was cancelled, which is fine.
        }
        isSyncingToCoreData = false
        isSyncing = false

        return usedContext
    }

    // MARK: - Sync from Core Data

    func syncFromCoreData() async {
        guard !isSyncing else { return }
        isSyncing = true

        do {
            let skillData = try await fromCoreDataMapper.fetchSkillData(using: coreDataService)
            let (updatedSections, updatedCategories) = fromCoreDataMapper.processSkillData(
                skillData)
            continuation?.yield((updatedSections, updatedCategories))
        } catch {
            CoreDataErrorLogger.log(error, context: "Sync from Core Data")
        }
        isSyncing = false
    }

    // MARK: - Core Data Observers

    private func setupCoreDataObservers() {
        Task { [weak self] in
            guard let self = self else { return }
            await self.observeAndProcessCoreDataChanges()
        }
    }

    /// Observes and processes merged Core Data notifications.
    private func observeAndProcessCoreDataChanges() async {
        guard !TestConfig.kIsRunningTests else { return }

        let saveNotifications = NotificationCenter.default.notifications(
            named: .NSManagedObjectContextDidSave)
        let assignmentNotifications = NotificationCenter.default.notifications(
            named: .skillAssignmentChanged)

        for await notification in merge(saveNotifications, assignmentNotifications) {
            handleCoreDataNotification(notification)
        }
    }

    /// Filters a notification and, if valid, triggers a debounced sync.
    private func handleCoreDataNotification(_ notification: Notification) {
        // 1. Filter out irrelevant notifications.
        guard shouldProcessNotification(notification) else { return }

        // 2. Trigger a debounced sync operation.
        debounceSyncFromCoreData()
    }

    /// Determines if a notification should trigger a sync operation.
    private func shouldProcessNotification(_ notification: Notification) -> Bool {
        // Don't sync if we are currently writing to Core Data.
        guard !isSyncingToCoreData else { return false }

        // For save notifications, ensure they come from our persistent store.
        if notification.name == .NSManagedObjectContextDidSave {
            guard let context = notification.object as? NSManagedObjectContext,
                context.persistentStoreCoordinator
                    == coreDataService.context.persistentStoreCoordinator
            else {
                return false
            }
        }

        return true
    }

    /// Schedules a `syncFromCoreData` call after a short delay, cancelling any previously scheduled sync.
    private func debounceSyncFromCoreData() {
        debounceTask?.cancel()

        debounceTask = Task { [weak self] in
            do {
                try await Task.sleep(nanoseconds: Self.syncDebounceInterval)
            } catch {
                return  // Task was cancelled, which is expected.
            }

            // Double-check after the delay that we are still clear to sync.
            guard let self = self, !self.isSyncingToCoreData else { return }

            await self.syncFromCoreData()
        }
    }

    /// Merge two async sequences into one AsyncStream
    private func merge(
        _ sequence1: NotificationCenter.Notifications,
        _ sequence2: NotificationCenter.Notifications
    ) -> AsyncStream<Notification> {
        AsyncStream { continuation in
            // swiftlint:disable:next weak_self_async
            let task1 = Task {
                for await notification in sequence1 {
                    continuation.yield(notification)
                }
            }

            // swiftlint:disable:next weak_self_async
            let task2 = Task {
                for await notification in sequence2 {
                    continuation.yield(notification)
                }
            }

            continuation.onTermination = { @Sendable _ in
                task1.cancel()
                task2.cancel()
            }
        }
    }
}
