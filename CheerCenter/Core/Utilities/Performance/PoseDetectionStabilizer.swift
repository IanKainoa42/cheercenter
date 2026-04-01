//
//  PoseDetectionStabilizer.swift
//  CheerCenter
//
//  Created by Ian Richardson on 3/29/26.
//

import CoreGraphics
import Foundation

/// Stabilizes multi-person pose observations with ID tracking and adaptive per-joint smoothing.
struct PoseDetectionStabilizer {
    struct JointMeasurement: Sendable {
        let point: CGPoint
        let confidence: CGFloat
    }

    struct PoseObservation: Sendable {
        let boundingBox: CGRect
        let joints: [String: JointMeasurement]
    }

    struct StableJoint: Sendable {
        let point: CGPoint
        let confidence: CGFloat
        let isHeldFromPreviousFrame: Bool
    }

    struct StablePose: Sendable {
        let id: UUID
        let boundingBox: CGRect
        let joints: [String: StableJoint]
        let opacity: CGFloat
    }

    private struct Track {
        let id: UUID
        var boundingBox: CGRect
        var jointFilters: [String: OneEuroFilter2D]
        var lastJoints: [String: StableJoint]
        var missedFrameCount: Int
    }

    var maxTracks: Int = 6
    var confidenceThreshold: CGFloat = 0.4
    var maxMissedFrames: Int = 5
    var minimumIoUForMatch: CGFloat = 0.05
    var minKeypointMatchJoints: Int = 4
    var maxKeypointDistance: CGFloat = 0.25

    var minCutoff: CGFloat = 1.0
    var beta: CGFloat = 0.4
    var derivativeCutoff: CGFloat = 1.0

    private(set) var frameIndex: Int = 0
    private var tracks: [Track] = []

    mutating func reset() {
        frameIndex = 0
        tracks.removeAll()
    }

    /// Updates active tracks with the latest frame observations.
    mutating func update(observations: [PoseObservation], timestamp: TimeInterval) -> [StablePose] {
        frameIndex += 1
        let (matches, unmatchedTrackIndexes, unmatchedObservationIndexes) = optimalKeypointMatch(observations: observations)

        for match in matches {
            updateTrack(
                at: match.trackIndex,
                with: observations[match.observationIndex],
                timestamp: timestamp
            )
        }

        for index in unmatchedTrackIndexes {
            incrementMiss(on: index)
        }

        for index in unmatchedObservationIndexes {
            addTrack(from: observations[index], timestamp: timestamp)
        }

        tracks = tracks
            .filter { $0.missedFrameCount <= maxMissedFrames }
            .sorted { lhs, rhs in
                lhs.missedFrameCount < rhs.missedFrameCount
            }

        return tracks.map { track in
            let fadeProgress = CGFloat(track.missedFrameCount) / CGFloat(max(1, maxMissedFrames + 1))
            return StablePose(
                id: track.id,
                boundingBox: track.boundingBox,
                joints: track.lastJoints,
                opacity: max(0, 1 - fadeProgress)
            )
        }
    }

    private mutating func addTrack(from observation: PoseObservation, timestamp: TimeInterval) {
        guard tracks.count < maxTracks else { return }

        var track = Track(
            id: UUID(),
            boundingBox: observation.boundingBox,
            jointFilters: [:],
            lastJoints: [:],
            missedFrameCount: 0
        )

        for (jointName, joint) in observation.joints where joint.confidence >= confidenceThreshold {
            var filter = OneEuroFilter2D(minCutoff: minCutoff, beta: beta, derivativeCutoff: derivativeCutoff)
            let filteredPoint = filter.filter(value: joint.point, timestamp: timestamp)
            track.jointFilters[jointName] = filter
            track.lastJoints[jointName] = StableJoint(
                point: filteredPoint,
                confidence: joint.confidence,
                isHeldFromPreviousFrame: false
            )
        }

        tracks.append(track)
    }

    private mutating func incrementMiss(on index: Int) {
        guard tracks.indices.contains(index) else { return }

        tracks[index].missedFrameCount += 1
        tracks[index].lastJoints = tracks[index].lastJoints.mapValues { joint in
            StableJoint(
                point: joint.point,
                confidence: 0,
                isHeldFromPreviousFrame: true
            )
        }
    }

    private mutating func updateTrack(at index: Int, with observation: PoseObservation, timestamp: TimeInterval) {
        guard tracks.indices.contains(index) else { return }

        tracks[index].missedFrameCount = 0
        tracks[index].boundingBox = observation.boundingBox

        var newJoints: [String: StableJoint] = [:]

        for (jointName, priorJoint) in tracks[index].lastJoints {
            if let measurement = observation.joints[jointName], measurement.confidence >= confidenceThreshold {
                var filter = tracks[index].jointFilters[jointName]
                    ?? OneEuroFilter2D(minCutoff: minCutoff, beta: beta, derivativeCutoff: derivativeCutoff)

                let filteredPoint = filter.filter(value: measurement.point, timestamp: timestamp)
                tracks[index].jointFilters[jointName] = filter
                newJoints[jointName] = StableJoint(
                    point: filteredPoint,
                    confidence: measurement.confidence,
                    isHeldFromPreviousFrame: false
                )
            } else {
                newJoints[jointName] = StableJoint(
                    point: priorJoint.point,
                    confidence: 0,
                    isHeldFromPreviousFrame: true
                )
            }
        }

        for (jointName, measurement) in observation.joints where newJoints[jointName] == nil {
            guard measurement.confidence >= confidenceThreshold else { continue }

            var filter = OneEuroFilter2D(minCutoff: minCutoff, beta: beta, derivativeCutoff: derivativeCutoff)
            let filteredPoint = filter.filter(value: measurement.point, timestamp: timestamp)
            tracks[index].jointFilters[jointName] = filter
            newJoints[jointName] = StableJoint(
                point: filteredPoint,
                confidence: measurement.confidence,
                isHeldFromPreviousFrame: false
            )
        }

        tracks[index].lastJoints = newJoints
    }

    private func optimalKeypointMatch(observations: [PoseObservation]) -> (
        matches: [(trackIndex: Int, observationIndex: Int)],
        unmatchedTrackIndexes: [Int],
        unmatchedObservationIndexes: [Int]
    ) {
        guard !tracks.isEmpty, !observations.isEmpty else {
            return ([], Array(tracks.indices), Array(observations.indices))
        }

        let orderedTrackIndexes = tracks.indices.sorted { lhs, rhs in
            tracks[lhs].missedFrameCount < tracks[rhs].missedFrameCount
        }
        let costMatrix = orderedTrackIndexes.map { trackIndex in
            observations.indices.map { observationIndex in
                matchingCost(track: tracks[trackIndex], observation: observations[observationIndex])
            }
        }
        let assignments = minimumCostAssignments(costMatrix: costMatrix)
            .map { assignment in
                (
                    cost: assignment.cost,
                    trackIndex: orderedTrackIndexes[assignment.trackOffset],
                    observationIndex: assignment.observationIndex
                )
            }

        var matchedTracks = Set<Int>()
        var matchedObservations = Set<Int>()
        var matches: [(trackIndex: Int, observationIndex: Int)] = []

        assignments.sort { $0.cost < $1.cost }
        for assignment in assignments {
            guard !matchedTracks.contains(assignment.trackIndex),
                  !matchedObservations.contains(assignment.observationIndex) else { continue }
            matchedTracks.insert(assignment.trackIndex)
            matchedObservations.insert(assignment.observationIndex)
            matches.append((assignment.trackIndex, assignment.observationIndex))
        }

        let unmatchedTracks = tracks.indices.filter { !matchedTracks.contains($0) }
        let unmatchedObservations = observations.indices.filter { !matchedObservations.contains($0) }

        return (matches, unmatchedTracks, unmatchedObservations)
    }

    private func minimumCostAssignments(costMatrix: [[CGFloat?]]) -> [(trackOffset: Int, observationIndex: Int, cost: CGFloat)] {
        guard !costMatrix.isEmpty else { return [] }
        let trackCount = costMatrix.count
        let observationCount = costMatrix[0].count
        guard observationCount > 0 else { return [] }

        var bestCost = CGFloat.infinity
        var bestAssignments: [(trackOffset: Int, observationIndex: Int, cost: CGFloat)] = []

        func search(
            trackOffset: Int,
            usedObservations: Set<Int>,
            currentCost: CGFloat,
            currentAssignments: [(trackOffset: Int, observationIndex: Int, cost: CGFloat)]
        ) {
            if currentCost >= bestCost { return }
            guard trackOffset < trackCount else {
                bestCost = currentCost
                bestAssignments = currentAssignments
                return
            }

            search(
                trackOffset: trackOffset + 1,
                usedObservations: usedObservations,
                currentCost: currentCost,
                currentAssignments: currentAssignments
            )

            for observationIndex in 0..<observationCount where !usedObservations.contains(observationIndex) {
                guard let cost = costMatrix[trackOffset][observationIndex] else { continue }
                var nextUsed = usedObservations
                nextUsed.insert(observationIndex)
                var nextAssignments = currentAssignments
                nextAssignments.append((trackOffset, observationIndex, cost))
                search(
                    trackOffset: trackOffset + 1,
                    usedObservations: nextUsed,
                    currentCost: currentCost + cost,
                    currentAssignments: nextAssignments
                )
            }
        }

        search(trackOffset: 0, usedObservations: [], currentCost: 0, currentAssignments: [])
        return bestAssignments
    }

    private func matchingCost(track: Track, observation: PoseObservation) -> CGFloat? {
        let iou = track.boundingBox.intersectionOverUnion(with: observation.boundingBox)
        let keypointDistance = averageJointDistance(track: track, observation: observation)
        let hasEnoughJointData = sharedConfidentJointCount(track: track, observation: observation) >= minKeypointMatchJoints

        if hasEnoughJointData, let keypointDistance {
            guard keypointDistance <= maxKeypointDistance else { return nil }
            let iouPenalty = max(0, minimumIoUForMatch - iou)
            return keypointDistance + iouPenalty
        }

        guard iou >= minimumIoUForMatch else { return nil }
        return 1 - iou
    }

    private func sharedConfidentJointCount(track: Track, observation: PoseObservation) -> Int {
        track.lastJoints.reduce(into: 0) { count, pair in
            guard let measurement = observation.joints[pair.key],
                  pair.value.confidence >= confidenceThreshold,
                  measurement.confidence >= confidenceThreshold else { return }
            count += 1
        }
    }

    private func averageJointDistance(track: Track, observation: PoseObservation) -> CGFloat? {
        var sum: CGFloat = 0
        var count: Int = 0

        for (jointName, joint) in track.lastJoints {
            guard let measurement = observation.joints[jointName],
                  joint.confidence >= confidenceThreshold,
                  measurement.confidence >= confidenceThreshold else { continue }
            sum += joint.point.distance(to: measurement.point)
            count += 1
        }

        guard count > 0 else { return nil }
        return sum / CGFloat(count)
    }
}

private struct OneEuroFilter2D {
    private var xFilter = LowPassFilter()
    private var yFilter = LowPassFilter()
    private var dxFilter = LowPassFilter()
    private var dyFilter = LowPassFilter()

    private var previousPoint: CGPoint?
    private var previousTimestamp: TimeInterval?

    private let minCutoff: CGFloat
    private let beta: CGFloat
    private let derivativeCutoff: CGFloat

    init(minCutoff: CGFloat, beta: CGFloat, derivativeCutoff: CGFloat) {
        self.minCutoff = minCutoff
        self.beta = beta
        self.derivativeCutoff = derivativeCutoff
    }

    mutating func filter(value: CGPoint, timestamp: TimeInterval) -> CGPoint {
        guard let previousTimestamp else {
            self.previousTimestamp = timestamp
            self.previousPoint = value
            xFilter.reset(value.x)
            yFilter.reset(value.y)
            dxFilter.reset(0)
            dyFilter.reset(0)
            return value
        }

        let deltaTime = max(timestamp - previousTimestamp, 1e-3)
        self.previousTimestamp = timestamp

        let dx = (value.x - (previousPoint?.x ?? value.x)) / CGFloat(deltaTime)
        let dy = (value.y - (previousPoint?.y ?? value.y)) / CGFloat(deltaTime)

        let derivativeAlpha = smoothingFactor(cutoff: derivativeCutoff, deltaTime: deltaTime)
        let dxHat = dxFilter.filter(dx, alpha: derivativeAlpha)
        let dyHat = dyFilter.filter(dy, alpha: derivativeAlpha)

        let xCutoff = minCutoff + beta * abs(dxHat)
        let yCutoff = minCutoff + beta * abs(dyHat)

        let xAlpha = smoothingFactor(cutoff: xCutoff, deltaTime: deltaTime)
        let yAlpha = smoothingFactor(cutoff: yCutoff, deltaTime: deltaTime)

        let xHat = xFilter.filter(value.x, alpha: xAlpha)
        let yHat = yFilter.filter(value.y, alpha: yAlpha)

        let output = CGPoint(x: xHat, y: yHat)
        previousPoint = output
        return output
    }

    private func smoothingFactor(cutoff: CGFloat, deltaTime: TimeInterval) -> CGFloat {
        let rate = CGFloat(2 * Double.pi) * cutoff
        let delta = CGFloat(deltaTime)
        return (rate * delta) / (rate * delta + 1)
    }
}

private struct LowPassFilter {
    private var state: CGFloat?

    mutating func reset(_ value: CGFloat) {
        state = value
    }

    mutating func filter(_ value: CGFloat, alpha: CGFloat) -> CGFloat {
        guard let state else {
            self.state = value
            return value
        }

        let next = alpha * value + (1 - alpha) * state
        self.state = next
        return next
    }
}

private extension CGRect {
    func intersectionOverUnion(with other: CGRect) -> CGFloat {
        let intersection = intersection(other)
        guard !intersection.isNull, intersection.width > 0, intersection.height > 0 else { return 0 }

        let intersectionArea = intersection.width * intersection.height
        let unionArea = width * height + other.width * other.height - intersectionArea
        guard unionArea > 0 else { return 0 }

        return intersectionArea / unionArea
    }
}

private extension CGPoint {
    func distance(to other: CGPoint) -> CGFloat {
        let deltaX = x - other.x
        let deltaY = y - other.y
        return sqrt(deltaX * deltaX + deltaY * deltaY)
    }
}

#if canImport(Vision)
import Vision

extension VNDetectHumanBodyPoseRequest {
    /// Creates a request configured for crowded scenes.
    static func makeMultiPersonRequest(maximumObservations: Int = 6) -> VNDetectHumanBodyPoseRequest {
        let request = VNDetectHumanBodyPoseRequest()
        request.maximumObservations = max(1, maximumObservations)
        return request
    }
}
#endif
