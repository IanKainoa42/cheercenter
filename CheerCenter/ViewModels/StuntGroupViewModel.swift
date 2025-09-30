import CoreData
import Foundation
import SwiftUI

enum StuntGroupError: LocalizedError {
    case noTeamSelected
    case validationFailed(String)
    case coreDataError(Error)
    
    var errorDescription: String? {
        switch self {
        case .noTeamSelected:
            return "No team selected for stunt group"
        case .validationFailed(let message):
            return message
        case .coreDataError(let error):
            return "Database error: \(error.localizedDescription)"
        }
    }
}

@MainActor
class StuntGroupViewModel: BaseViewModelImpl {
    @Published var showingAddStuntGroup = false
    @Published var newStuntGroupName = ""
    @Published var selectedFlyer: Athlete?
    @Published var selectedSpotter: Athlete?
    @Published var selectedMainBase: Athlete?
    @Published var selectedSideBase: Athlete?
    @Published var selectedFrontSpot: Athlete?
    
    // Cached data to avoid repeated fetches
    @Published var stuntGroups: [StuntGroup] = []
    @Published var athletes: [Athlete] = []
    @Published var isDataLoaded = false
    
    private var team: Team?
    
    // Cache management
    private var lastTeamID: UUID?
    private var cacheTimestamp: Date?
    private let cacheValidityDuration: TimeInterval
    
    // MARK: - Initialization
    
    init(cacheValidityDuration: TimeInterval = 30.0) {
        self.cacheValidityDuration = cacheValidityDuration
        super.init()
    }
    
    func setTeam(_ team: Team) {
        self.team = team
        
        // Check if we need to refresh data
        if lastTeamID != team.id || shouldRefreshCache() {
            loadDataForTeam(team)
        }
    }
    
    private func shouldRefreshCache() -> Bool {
        guard let timestamp = cacheTimestamp else { return true }
        return Date().timeIntervalSince(timestamp) > cacheValidityDuration
    }
    
    private func loadDataForTeam(_ team: Team) {
        guard !isLoading else { return }
        
        Task {
            await withLoading(
                operation: { [weak self] in
                    guard let self = self else { throw NSError(domain: "StuntGroupViewModel", code: 1, userInfo: [NSLocalizedDescriptionKey: "ViewModel deallocated"]) }
                    
                    // Fetch stunt groups and athletes in parallel
                    async let stuntGroupsTask = self.coreDataService.fetchForTeamInBackground(
                        entityName: "StuntGroup",
                        team: team,
                        sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)]
                    ) as [StuntGroup]
                    
                    async let athletesTask = self.coreDataService.fetchForTeamInBackground(
                        entityName: "Athlete",
                        team: team,
                        sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)]
                    ) as [Athlete]
                    
                    let (fetchedStuntGroups, fetchedAthletes) = try await (stuntGroupsTask, athletesTask)
                    
                    return (fetchedStuntGroups, fetchedAthletes)
                },
                errorMessage: { _ in "Failed to load data" },
                onSuccess: { (fetchedStuntGroups, fetchedAthletes) in
                    self.stuntGroups = fetchedStuntGroups
                    self.athletes = fetchedAthletes
                    self.isDataLoaded = true
                    self.lastTeamID = team.id
                    self.cacheTimestamp = Date()
                }
            )
        }
    }
    
    func refreshData() {
        guard let team = team else { return }
        loadDataForTeam(team)
    }
    
    /// Check if cache is stale and refresh if needed
    /// Returns true if data was refreshed, false if cache was still valid
    @discardableResult
    func refreshIfStale() -> Bool {
        guard let team = team else { return false }
        
        if shouldRefreshCache() {
            loadDataForTeam(team)
            return true
        }
        return false
    }
    
    /// Force refresh data regardless of cache validity
    func forceRefresh() {
        guard let team = team else { return }
        cacheTimestamp = nil // Invalidate cache
        loadDataForTeam(team)
    }
    
    /// Check if cache is currently stale
    var isCacheStale: Bool {
        return shouldRefreshCache()
    }
    
    /// Get time remaining until cache expires
    var cacheTimeRemaining: TimeInterval? {
        guard let timestamp = cacheTimestamp else { return nil }
        let elapsed = Date().timeIntervalSince(timestamp)
        let remaining = cacheValidityDuration - elapsed
        return max(0, remaining)
    }
    
    func addStuntGroup() async throws {
        guard let team = team else {
            throw StuntGroupError.noTeamSelected
        }
        
        if let validationError = validateNotEmpty(newStuntGroupName, fieldName: "Stunt group name") {
            throw StuntGroupError.validationFailed(validationError)
        }
        
        _ = try await coreDataService.performInBackgroundAndSave { context in
            let stuntGroup = StuntGroup(context: context)
            stuntGroup.id = UUID()
            stuntGroup.name = self.newStuntGroupName
            stuntGroup.createdDate = Date()
            stuntGroup.team = context.object(with: team.objectID) as? Team

            // Convert athletes to background context
            if let flyer = self.selectedFlyer {
                stuntGroup.flyer = context.object(with: flyer.objectID) as? Athlete
            }
            if let spotter = self.selectedSpotter {
                stuntGroup.spotter = context.object(with: spotter.objectID) as? Athlete
            }
            if let mainBase = self.selectedMainBase {
                stuntGroup.mainBase = context.object(with: mainBase.objectID) as? Athlete
            }
            if let sideBase = self.selectedSideBase {
                stuntGroup.sideBase = context.object(with: sideBase.objectID) as? Athlete
            }
            if let frontSpot = self.selectedFrontSpot {
                stuntGroup.frontSpot = context.object(with: frontSpot.objectID) as? Athlete
            }

            return stuntGroup
        }
        
        // Update UI on main thread
        await MainActor.run {
            self.resetForm()
            self.refreshData() // Refresh cached data
        }
    }
    
    func deleteStuntGroup(_ stuntGroup: StuntGroup) async {
        await performCoreDataOperationAndSave(
            operation: { context in
                let stuntGroupInContext = context.object(with: stuntGroup.objectID) as! StuntGroup
                context.delete(stuntGroupInContext)
                return ()
            },
            onSuccess: { _ in
                self.refreshData() // Refresh cached data
            }
        )
    }
    
    func updateStuntGroup(_ stuntGroup: StuntGroup, name: String, flyer: Athlete?, spotter: Athlete?, mainBase: Athlete?, sideBase: Athlete?, frontSpot: Athlete?) async throws {
        _ = try await coreDataService.performInBackgroundAndSave { context in
            let stuntGroupInContext = context.object(with: stuntGroup.objectID) as! StuntGroup
            stuntGroupInContext.name = name
            
            // Convert athletes to background context
            stuntGroupInContext.flyer = flyer != nil ? context.object(with: flyer!.objectID) as? Athlete : nil
            stuntGroupInContext.spotter = spotter != nil ? context.object(with: spotter!.objectID) as? Athlete : nil
            stuntGroupInContext.mainBase = mainBase != nil ? context.object(with: mainBase!.objectID) as? Athlete : nil
            stuntGroupInContext.sideBase = sideBase != nil ? context.object(with: sideBase!.objectID) as? Athlete : nil
            stuntGroupInContext.frontSpot = frontSpot != nil ? context.object(with: frontSpot!.objectID) as? Athlete : nil

            return stuntGroupInContext
        }
        
        // Update UI on main thread
        await MainActor.run {
            self.refreshData() // Refresh cached data
        }
    }
    
    override func resetForm() {
        super.resetForm()
        newStuntGroupName = ""
        selectedFlyer = nil
        selectedSpotter = nil
        selectedMainBase = nil
        selectedSideBase = nil
        selectedFrontSpot = nil
        showingAddStuntGroup = false
    }
    
    // MARK: - Cached Data Access
    
    func getStuntGroups(for team: Team) -> [StuntGroup] {
        // Use cached data if available and for the same team
        if lastTeamID == team.id && isDataLoaded {
            return stuntGroups
        }
        
        // If not loaded or different team, trigger load
        if lastTeamID != team.id {
            setTeam(team)
        }
        
        return stuntGroups
    }
    
    func getAthletes(for team: Team) -> [Athlete] {
        // Use cached data if available and for the same team
        if lastTeamID == team.id && isDataLoaded {
            return athletes
        }
        
        // If not loaded or different team, trigger load
        if lastTeamID != team.id {
            setTeam(team)
        }
        
        return athletes
    }
    
    // MARK: - Helper Methods
    
    func getStuntGroupName(_ stuntGroup: StuntGroup) -> String {
        return stuntGroup.name ?? "Unknown Stunt Group"
    }
    
    func getStuntGroupTeam(_ stuntGroup: StuntGroup) -> Team? {
        return stuntGroup.team
    }
    
    func getStuntGroupFlyer(_ stuntGroup: StuntGroup) -> Athlete? {
        return stuntGroup.flyer
    }
    
    func getStuntGroupSpotter(_ stuntGroup: StuntGroup) -> Athlete? {
        return stuntGroup.spotter
    }
    
    func getStuntGroupMainBase(_ stuntGroup: StuntGroup) -> Athlete? {
        return stuntGroup.mainBase
    }
    
    func getStuntGroupSideBase(_ stuntGroup: StuntGroup) -> Athlete? {
        return stuntGroup.sideBase
    }
    
    func getStuntGroupFrontSpot(_ stuntGroup: StuntGroup) -> Athlete? {
        return stuntGroup.frontSpot
    }
    
    // MARK: - Dynamic Stunt Group Creation
    
    func createDynamicStuntGroup(
        for skill: Skill,
        team: Team,
        flyer: Athlete?,
        spotter: Athlete?,
        mainBase: Athlete?,
        sideBase: Athlete?,
        frontSpot: Athlete?,
        context: NSManagedObjectContext
    ) async {
        await performCoreDataOperationAndSave(
            operation: { backgroundContext in
                let skillInContext = backgroundContext.object(with: skill.objectID) as! Skill
                let teamInContext = backgroundContext.object(with: team.objectID) as! Team
                
                // Create new stunt group with generated name
                let stuntGroup = StuntGroup(context: backgroundContext)
                stuntGroup.id = UUID()
                stuntGroup.name = self.generateStuntGroupName(for: skillInContext.name ?? "Stunt")
                stuntGroup.createdDate = Date()
                stuntGroup.team = teamInContext
                
                // Add stunt group to skill's stunt groups
                skillInContext.addToStuntGroups(stuntGroup)
                
                // Assign athletes to positions
                stuntGroup.flyer = flyer != nil ? backgroundContext.object(with: flyer!.objectID) as? Athlete : nil
                stuntGroup.spotter = spotter != nil ? backgroundContext.object(with: spotter!.objectID) as? Athlete : nil
                stuntGroup.mainBase = mainBase != nil ? backgroundContext.object(with: mainBase!.objectID) as? Athlete : nil
                stuntGroup.sideBase = sideBase != nil ? backgroundContext.object(with: sideBase!.objectID) as? Athlete : nil
                stuntGroup.frontSpot = frontSpot != nil ? backgroundContext.object(with: frontSpot!.objectID) as? Athlete : nil
                
                return stuntGroup
            },
            onSuccess: { _ in
                self.refreshData()
            }
        )
    }
    
    private func generateStuntGroupName(for skillName: String) -> String {
        // Generate a concise name based on skill name
        let cleanSkillName = skillName.replacingOccurrences(of: " ", with: "")
        return "\(cleanSkillName)Group"
    }
    
    func createDynamicStuntGroupForAttempt(
        skill: Skill,
        attemptNumber: Int,
        team: Team,
        flyer: Athlete?,
        spotter: Athlete?,
        mainBase: Athlete?,
        sideBase: Athlete?,
        frontSpot: Athlete?,
        context: NSManagedObjectContext
    ) async {
        await performCoreDataOperationAndSave(
            operation: { backgroundContext in
                let skillInContext = backgroundContext.object(with: skill.objectID) as! Skill
                let teamInContext = backgroundContext.object(with: team.objectID) as! Team
                
                // Find or create the specific attempt
                var attempt: SkillAttempt
                if let existingAttempt = skillInContext.attempts?.first(where: { attempt in
                    (attempt as? SkillAttempt)?.attemptNumber == Int16(attemptNumber)
                }) as? SkillAttempt {
                    attempt = existingAttempt
                } else {
                    attempt = SkillAttempt(context: backgroundContext)
                    attempt.attemptNumber = Int16(attemptNumber)
                    attempt.skill = skillInContext
                }
                
                var stuntGroup: StuntGroup
                
                // Check if attempt already has a stunt group
                if let existingStuntGroup = attempt.stuntGroup {
                    // Update existing stunt group
                    stuntGroup = existingStuntGroup
                } else {
                    // Create new stunt group with generated name
                    stuntGroup = StuntGroup(context: backgroundContext)
                    stuntGroup.id = UUID()
                    stuntGroup.name = self.generateStuntGroupName(for: "\(skillInContext.name ?? "Stunt")_Attempt\(attemptNumber)")
                    stuntGroup.createdDate = Date()
                    stuntGroup.team = teamInContext
                    
                    // Assign stunt group to attempt
                    attempt.stuntGroup = stuntGroup
                    attempt.isAssigned = true
                }
                
                // Assign athletes to positions
                stuntGroup.flyer = flyer != nil ? backgroundContext.object(with: flyer!.objectID) as? Athlete : nil
                stuntGroup.spotter = spotter != nil ? backgroundContext.object(with: spotter!.objectID) as? Athlete : nil
                stuntGroup.mainBase = mainBase != nil ? backgroundContext.object(with: mainBase!.objectID) as? Athlete : nil
                stuntGroup.sideBase = sideBase != nil ? backgroundContext.object(with: sideBase!.objectID) as? Athlete : nil
                stuntGroup.frontSpot = frontSpot != nil ? backgroundContext.object(with: frontSpot!.objectID) as? Athlete : nil
                
                return stuntGroup
            },
            onSuccess: { (_: StuntGroup) in
                self.refreshData() // Refresh cached data
                // Also refresh the main view context to ensure UI updates
                Task {
                    await MainActor.run {
                        self.coreDataService.context.refreshAllObjects()
                    }
                }
            }
        )
    }
    
    // MARK: - Category Management
    
    /// Get skills for a stunt group by category
    func getSkillsForCategory(_ category: NSManagedObject, for stuntGroup: StuntGroup) -> [Skill] {
        guard let skills = stuntGroup.skills?.allObjects as? [Skill] else { return [] }
        return skills.filter { skill in
            skill.category?.objectID == category.objectID
        }
    }
    
    /// Get all categories that a stunt group has skills in
    func getCategoriesForStuntGroup(_ stuntGroup: StuntGroup) -> [NSManagedObject] {
        guard let skills = stuntGroup.skills?.allObjects as? [Skill] else { return [] }
        let categories = skills.compactMap { $0.category }
        let uniqueCategories = Array(Set(categories.map { $0.objectID }))
            .compactMap { objectID in
                categories.first { $0.objectID == objectID }
            }
        return uniqueCategories
    }
    
    /// Get skill count by category for a stunt group
    func getSkillCountByCategory(for stuntGroup: StuntGroup) -> [String: Int] {
        guard let skills = stuntGroup.skills?.allObjects as? [Skill] else { return [:] }
        
        var categoryCounts: [String: Int] = [:]
        for skill in skills {
            if let category = skill.category,
               let categoryName = category.value(forKey: "name") as? String {
                categoryCounts[categoryName, default: 0] += 1
            }
        }
        return categoryCounts
    }
    
    /// Get all available categories
    func getAllCategories() -> [NSManagedObject] {
        return CategoryService.shared.getAllCategories()
    }
    
    // MARK: - Form Management
}
