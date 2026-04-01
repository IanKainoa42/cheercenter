//
//  PoseDetectionStabilizerTests.swift
//  CheerCenterTests
//
//  Created by Ian Richardson on 3/29/26.
//

import CoreGraphics
import XCTest
@testable import CheerCenter

final class PoseDetectionStabilizerTests: XCTestCase {
    func test_GivenSwappedObservationOrder_WhenUpdating_ThenTrackIDsRemainBoundByIoU() {
        var sut = PoseDetectionStabilizer(maxTracks: 4, minKeypointMatchJoints: 2)

        let frame1: [PoseDetectionStabilizer.PoseObservation] = [
            makeObservation(originX: 0.05, originY: 0.05, jointX: 0.10),
            makeObservation(originX: 0.60, originY: 0.05, jointX: 0.65)
        ]

        let initialPoses = sut.update(observations: frame1, timestamp: 0.0)
        XCTAssertEqual(initialPoses.count, 2)

        let leftID = initialPoses.min { $0.boundingBox.minX < $1.boundingBox.minX }?.id
        let rightID = initialPoses.max { $0.boundingBox.minX < $1.boundingBox.minX }?.id

        let frame2: [PoseDetectionStabilizer.PoseObservation] = [
            makeObservation(originX: 0.62, originY: 0.06, jointX: 0.67), // right first
            makeObservation(originX: 0.06, originY: 0.06, jointX: 0.11)  // left second
        ]

        let updatedPoses = sut.update(observations: frame2, timestamp: 1.0 / 60.0)
        XCTAssertEqual(updatedPoses.count, 2)

        let updatedLeftID = updatedPoses.min { $0.boundingBox.minX < $1.boundingBox.minX }?.id
        let updatedRightID = updatedPoses.max { $0.boundingBox.minX < $1.boundingBox.minX }?.id

        XCTAssertEqual(updatedLeftID, leftID)
        XCTAssertEqual(updatedRightID, rightID)
    }

    func test_GivenLowConfidenceJoint_WhenUpdating_ThenLastJointIsHeld() {
        var sut = PoseDetectionStabilizer(confidenceThreshold: 0.4)

        _ = sut.update(
            observations: [makeObservation(originX: 0.1, originY: 0.1, jointX: 0.2, confidence: 0.9)],
            timestamp: 0.0
        )

        let heldFrame = sut.update(
            observations: [makeObservation(originX: 0.1, originY: 0.1, jointX: 0.8, confidence: 0.2)],
            timestamp: 1.0 / 60.0
        )

        guard let joint = heldFrame.first?.joints["neck"] else {
            XCTFail("Expected neck joint")
            return
        }

        XCTAssertEqual(joint.point.x, 0.2, accuracy: 0.001)
        XCTAssertEqual(joint.confidence, 0)
        XCTAssertTrue(joint.isHeldFromPreviousFrame)
    }

    func test_GivenLargePositionJump_WhenFiltering_ThenOutputIsSmoothed() {
        var sut = PoseDetectionStabilizer(confidenceThreshold: 0.4)

        _ = sut.update(
            observations: [makeObservation(originX: 0.1, originY: 0.1, jointX: 0.1, confidence: 0.95)],
            timestamp: 0.0
        )

        let smoothedFrame = sut.update(
            observations: [makeObservation(originX: 0.1, originY: 0.1, jointX: 0.9, confidence: 0.95)],
            timestamp: 1.0 / 120.0
        )

        guard let joint = smoothedFrame.first?.joints["neck"] else {
            XCTFail("Expected neck joint")
            return
        }

        XCTAssertGreaterThan(joint.point.x, 0.1)
        XCTAssertLessThan(joint.point.x, 0.9)
        XCTAssertFalse(joint.isHeldFromPreviousFrame)
    }

    func test_GivenThreeNearbyTracks_WhenJitterAndReordered_ThenAssignmentsRemainStable() {
        var sut = PoseDetectionStabilizer(
            maxTracks: 4,
            confidenceThreshold: 0.3,
            minimumIoUForMatch: 0.05,
            minKeypointMatchJoints: 4,
            maxKeypointDistance: 0.2
        )

        let initialFrame = [
            makePersonObservation(boxX: 0.10, shoulderX: 0.14, hipX: 0.13),
            makePersonObservation(boxX: 0.18, shoulderX: 0.22, hipX: 0.21),
            makePersonObservation(boxX: 0.26, shoulderX: 0.30, hipX: 0.29)
        ]

        let initialPoses = sut.update(observations: initialFrame, timestamp: 0)
        XCTAssertEqual(initialPoses.count, 3)

        let idByPosition = Dictionary(uniqueKeysWithValues: initialPoses.map { ($0.joints["neck"]?.point.x ?? 0, $0.id) })

        let jitteredReorderedFrame = [
            makePersonObservation(boxX: 0.257, shoulderX: 0.298, hipX: 0.292),
            makePersonObservation(boxX: 0.105, shoulderX: 0.143, hipX: 0.134),
            makePersonObservation(boxX: 0.184, shoulderX: 0.223, hipX: 0.214)
        ]

        let updatedPoses = sut.update(observations: jitteredReorderedFrame, timestamp: 1.0 / 60.0)
        XCTAssertEqual(updatedPoses.count, 3)

        let sortedInitial = idByPosition.keys.sorted()
        let sortedUpdated = updatedPoses.sorted {
            ($0.joints["neck"]?.point.x ?? 0) < ($1.joints["neck"]?.point.x ?? 0)
        }

        for (index, pose) in sortedUpdated.enumerated() {
            let initialX = sortedInitial[index]
            XCTAssertEqual(pose.id, idByPosition[initialX])
        }
    }

    func test_GivenSparseKeypoints_WhenUpdating_ThenFallsBackToIoU() {
        var sut = PoseDetectionStabilizer(
            maxTracks: 2,
            confidenceThreshold: 0.4,
            minimumIoUForMatch: 0.05,
            minKeypointMatchJoints: 4
        )

        _ = sut.update(
            observations: [makeObservation(originX: 0.15, originY: 0.1, jointX: 0.2, confidence: 0.95)],
            timestamp: 0
        )

        let updated = sut.update(
            observations: [makeObservation(originX: 0.155, originY: 0.1, jointX: 0.8, confidence: 0.95)],
            timestamp: 1.0 / 60.0
        )

        XCTAssertEqual(updated.count, 1)
        XCTAssertLessThan(updated[0].boundingBox.minX, 0.2)
    }

    private func makeObservation(
        originX: CGFloat,
        originY: CGFloat,
        jointX: CGFloat,
        confidence: CGFloat = 0.9
    ) -> PoseDetectionStabilizer.PoseObservation {
        PoseDetectionStabilizer.PoseObservation(
            boundingBox: CGRect(x: originX, y: originY, width: 0.25, height: 0.5),
            joints: [
                "neck": PoseDetectionStabilizer.JointMeasurement(
                    point: CGPoint(x: jointX, y: 0.5),
                    confidence: confidence
                )
            ]
        )
    }

    private func makePersonObservation(
        boxX: CGFloat,
        shoulderX: CGFloat,
        hipX: CGFloat
    ) -> PoseDetectionStabilizer.PoseObservation {
        PoseDetectionStabilizer.PoseObservation(
            boundingBox: CGRect(x: boxX, y: 0.05, width: 0.21, height: 0.6),
            joints: [
                "neck": .init(point: CGPoint(x: shoulderX, y: 0.72), confidence: 0.95),
                "leftShoulder": .init(point: CGPoint(x: shoulderX - 0.03, y: 0.68), confidence: 0.9),
                "rightShoulder": .init(point: CGPoint(x: shoulderX + 0.03, y: 0.68), confidence: 0.9),
                "leftHip": .init(point: CGPoint(x: hipX - 0.03, y: 0.44), confidence: 0.9),
                "rightHip": .init(point: CGPoint(x: hipX + 0.03, y: 0.44), confidence: 0.9)
            ]
        )
    }
}
