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
        var sut = PoseDetectionStabilizer(maxTracks: 4)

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

    func test_GivenCrowdedScene_WhenIoUFallsBelowCrowdedThreshold_ThenTrackIsNotMatched() {
        var sut = PoseDetectionStabilizer(
            maxTracks: 6,
            confidenceThreshold: 0.4,
            maxMissedFrames: 5,
            singlePersonMinimumIoUForMatch: 0.05,
            crowdedSceneMinimumIoUForMatch: 0.3,
            crowdedScenePersonCountThreshold: 3
        )

        let frame1: [PoseDetectionStabilizer.PoseObservation] = [
            makeObservation(originX: 0.10, originY: 0.10, jointX: 0.20),
            makeObservation(originX: 0.50, originY: 0.10, jointX: 0.60),
            makeObservation(originX: 0.80, originY: 0.10, jointX: 0.90)
        ]
        let initialPoses = sut.update(observations: frame1, timestamp: 0.0)

        let leftTrack = initialPoses.min { $0.boundingBox.minX < $1.boundingBox.minX }
        XCTAssertNotNil(leftTrack)

        let frame2: [PoseDetectionStabilizer.PoseObservation] = [
            makeObservation(originX: 0.20, originY: 0.10, jointX: 0.30), // IoU ~= 0.11 with original left box
            makeObservation(originX: 0.50, originY: 0.10, jointX: 0.60),
            makeObservation(originX: 0.80, originY: 0.10, jointX: 0.90)
        ]
        let updatedPoses = sut.update(observations: frame2, timestamp: 1.0 / 60.0)
        let movedLeftPose = updatedPoses.min { $0.boundingBox.minX < $1.boundingBox.minX }

        XCTAssertNotEqual(movedLeftPose?.id, leftTrack?.id)
    }

    func test_GivenSparseScene_WhenIoUExceedsSinglePersonThreshold_ThenTrackRemainsMatched() {
        var sut = PoseDetectionStabilizer(
            maxTracks: 4,
            confidenceThreshold: 0.4,
            maxMissedFrames: 5,
            singlePersonMinimumIoUForMatch: 0.05,
            crowdedSceneMinimumIoUForMatch: 0.3,
            crowdedScenePersonCountThreshold: 3
        )

        let initialPoses = sut.update(
            observations: [makeObservation(originX: 0.10, originY: 0.10, jointX: 0.20)],
            timestamp: 0.0
        )

        let nextPoses = sut.update(
            observations: [makeObservation(originX: 0.20, originY: 0.10, jointX: 0.30)],
            timestamp: 1.0 / 60.0
        )

        XCTAssertEqual(initialPoses.first?.id, nextPoses.first?.id)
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
}
