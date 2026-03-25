# ModelRigKit Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Extract CheerCOM's 3D biomechanics engine and pose system into a reusable `ModelRigKit` Swift package at `/Users/ianrichardson/Projects/ModelRigKit/`.

**Architecture:** Single SPM package with three internal directories (Core, Biomechanics, Poses). Depends on SceneKit. Replaces ~1,100 lines of CheerCOM code with `import ModelRigKit`. All magic strings replaced by a type-safe `Joint` enum.

**Tech Stack:** Swift 5.9, SPM, SceneKit, XCTest

**Spec:** `/Users/ianrichardson/Projects/CheerCenter/docs/superpowers/specs/2026-03-24-modelrigkit-design.md`

**Source (CheerCOM):** `/Users/ianrichardson/Projects/CheerCOM/CheerComCaluculatorApp/CheerComCaluculatorApp/`

---

## File Map

| File | Action | Responsibility |
|------|--------|---------------|
| `ModelRigKit/Package.swift` | CREATE | SPM manifest, iOS 15+, SceneKit dependency |
| `Sources/ModelRigKit/Core/Joint.swift` | CREATE | 24-case enum mapping Swift names → Mixamo strings |
| `Sources/ModelRigKit/Core/Vector3Extensions.swift` | CREATE | SCNVector3 +, -, * operators |
| `Sources/ModelRigKit/Core/AngleConversions.swift` | CREATE | `Float.degToRad` computed property |
| `Sources/ModelRigKit/Biomechanics/SegmentData.swift` | CREATE | 17-segment anthropometric constants |
| `Sources/ModelRigKit/Biomechanics/BodyPreset.swift` | CREATE | `BodyPreset` enum with region multipliers |
| `Sources/ModelRigKit/Biomechanics/CalculationResult.swift` | CREATE | `SegmentResult`, `CalculationResult` structs |
| `Sources/ModelRigKit/Biomechanics/COMCalculator.swift` | CREATE | 17-segment COM engine with bind/calculate API |
| `Sources/ModelRigKit/Poses/PoseType.swift` | CREATE | `PoseType` (34 cases) + `PoseCategory` + `JointAxis` |
| `Sources/ModelRigKit/Poses/PoseDefinition.swift` | CREATE | `PoseDefinition` struct |
| `Sources/ModelRigKit/Poses/PosePresets.swift` | CREATE | Joint angle data for all 34 poses |
| `Sources/ModelRigKit/Poses/JointLimits.swift` | CREATE | Euler angle constraints for 17 joints |
| `Sources/ModelRigKit/Poses/SavedPose.swift` | CREATE | Codable pose serialization struct |
| `Tests/ModelRigKitTests/JointTests.swift` | CREATE | Joint enum coverage + rawValue tests |
| `Tests/ModelRigKitTests/COMCalculatorTests.swift` | CREATE | COM calculation correctness tests |
| `Tests/ModelRigKitTests/PosePresetsTests.swift` | CREATE | Pose preset completeness + validity tests |
| `Tests/ModelRigKitTests/JointLimitsTests.swift` | CREATE | Joint limits coverage + clamping tests |

---

## Task 1: Create SPM Package Scaffold

**Files:**
- Create: `ModelRigKit/Package.swift`
- Create: `ModelRigKit/Sources/ModelRigKit/ModelRigKit.swift` (placeholder re-export)

- [ ] **Step 1: Create the package directory and Package.swift**

```bash
mkdir -p /Users/ianrichardson/Projects/ModelRigKit
cd /Users/ianrichardson/Projects/ModelRigKit
swift package init --name ModelRigKit --type library
```

- [ ] **Step 2: Replace generated Package.swift with correct manifest**

Replace the contents of `Package.swift` with:

```swift
// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ModelRigKit",
    platforms: [
        .iOS(.v15),
        .macOS(.v12),
    ],
    products: [
        .library(name: "ModelRigKit", targets: ["ModelRigKit"]),
    ],
    targets: [
        .target(
            name: "ModelRigKit",
            dependencies: [],
            linkerSettings: [
                .linkedFramework("SceneKit"),
            ]
        ),
        .testTarget(
            name: "ModelRigKitTests",
            dependencies: ["ModelRigKit"]
        ),
    ]
)
```

- [ ] **Step 3: Create directory structure**

```bash
mkdir -p Sources/ModelRigKit/Core
mkdir -p Sources/ModelRigKit/Biomechanics
mkdir -p Sources/ModelRigKit/Poses
mkdir -p Tests/ModelRigKitTests
```

- [ ] **Step 4: Create placeholder source so it compiles**

Replace `Sources/ModelRigKit/ModelRigKit.swift` (the auto-generated file) with:

```swift
// ModelRigKit — 3D biomechanics and pose system for humanoid rigs
// Re-exports all public types
```

- [ ] **Step 5: Verify it builds**

```bash
cd /Users/ianrichardson/Projects/ModelRigKit && swift build
```

Expected: Build succeeds with no errors.

- [ ] **Step 6: Initialize git and commit**

```bash
cd /Users/ianrichardson/Projects/ModelRigKit
git init
git add -A
git commit -m "feat: initialize ModelRigKit SPM package scaffold"
```

---

## Task 2: Core — Joint Enum

**Files:**
- Create: `Sources/ModelRigKit/Core/Joint.swift`
- Create: `Tests/ModelRigKitTests/JointTests.swift`

- [ ] **Step 1: Write the failing test**

Create `Tests/ModelRigKitTests/JointTests.swift`:

```swift
import XCTest
@testable import ModelRigKit

final class JointTests: XCTestCase {

    func test_jointCount_is24() {
        XCTAssertEqual(Joint.allCases.count, 24)
    }

    func test_hips_rawValue_isMixamoString() {
        XCTAssertEqual(Joint.hips.rawValue, "mixamorig_Hips")
    }

    func test_rightArm_rawValue_isMixamoString() {
        XCTAssertEqual(Joint.rightArm.rawValue, "mixamorig_RightArm")
    }

    func test_leftToeBase_rawValue_isMixamoString() {
        XCTAssertEqual(Joint.leftToeBase.rawValue, "mixamorig_LeftToeBase")
    }

    func test_allCases_haveUniqueRawValues() {
        let rawValues = Joint.allCases.map(\.rawValue)
        XCTAssertEqual(rawValues.count, Set(rawValues).count, "Duplicate raw values found")
    }

    func test_allRawValues_startWithMixamorigPrefix() {
        for joint in Joint.allCases {
            XCTAssertTrue(
                joint.rawValue.hasPrefix("mixamorig_"),
                "\(joint) has unexpected raw value: \(joint.rawValue)"
            )
        }
    }
}
```

- [ ] **Step 2: Run test to verify it fails**

```bash
cd /Users/ianrichardson/Projects/ModelRigKit && swift test --filter JointTests 2>&1 | tail -5
```

Expected: FAIL — `Joint` not defined.

- [ ] **Step 3: Write Joint.swift**

Create `Sources/ModelRigKit/Core/Joint.swift`:

```swift
import Foundation

/// Type-safe representation of joints in a Mixamo humanoid skeleton.
///
/// Each case maps to a Mixamo joint name string via `rawValue`.
/// Use `Joint.rightArm.rawValue` to get `"mixamorig_RightArm"` for SceneKit lookups.
public enum Joint: String, CaseIterable, Sendable, Hashable {
    case hips = "mixamorig_Hips"
    case spine = "mixamorig_Spine"
    case spine1 = "mixamorig_Spine1"
    case spine2 = "mixamorig_Spine2"
    case neck = "mixamorig_Neck"
    case head = "mixamorig_Head"
    case rightShoulder = "mixamorig_RightShoulder"
    case rightArm = "mixamorig_RightArm"
    case rightForeArm = "mixamorig_RightForeArm"
    case rightHand = "mixamorig_RightHand"
    case leftShoulder = "mixamorig_LeftShoulder"
    case leftArm = "mixamorig_LeftArm"
    case leftForeArm = "mixamorig_LeftForeArm"
    case leftHand = "mixamorig_LeftHand"
    case rightUpLeg = "mixamorig_RightUpLeg"
    case rightLeg = "mixamorig_RightLeg"
    case rightFoot = "mixamorig_RightFoot"
    case leftUpLeg = "mixamorig_LeftUpLeg"
    case leftLeg = "mixamorig_LeftLeg"
    case leftFoot = "mixamorig_LeftFoot"
    case leftToeBase = "mixamorig_LeftToeBase"
    case rightToeBase = "mixamorig_RightToeBase"
    case leftHandMiddle1 = "mixamorig_LeftHandMiddle1"
    case rightHandMiddle1 = "mixamorig_RightHandMiddle1"
}
```

- [ ] **Step 4: Run tests to verify they pass**

```bash
cd /Users/ianrichardson/Projects/ModelRigKit && swift test --filter JointTests 2>&1 | tail -5
```

Expected: All 6 tests PASS.

- [ ] **Step 5: Commit**

```bash
cd /Users/ianrichardson/Projects/ModelRigKit
git add Sources/ModelRigKit/Core/Joint.swift Tests/ModelRigKitTests/JointTests.swift
git commit -m "feat: add Joint enum with 24 Mixamo joint mappings"
```

---

## Task 3: Core — Vector3 Extensions & Angle Conversions

**Files:**
- Create: `Sources/ModelRigKit/Core/Vector3Extensions.swift`
- Create: `Sources/ModelRigKit/Core/AngleConversions.swift`
- Create: `Tests/ModelRigKitTests/CoreExtensionsTests.swift`

- [ ] **Step 1: Write failing tests**

Create `Tests/ModelRigKitTests/CoreExtensionsTests.swift`:

```swift
import SceneKit
import XCTest
@testable import ModelRigKit

final class CoreExtensionsTests: XCTestCase {

    func test_vector3_addition() {
        let a = SCNVector3(1, 2, 3)
        let b = SCNVector3(4, 5, 6)
        let result = a + b
        XCTAssertEqual(result.x, 5, accuracy: 0.001)
        XCTAssertEqual(result.y, 7, accuracy: 0.001)
        XCTAssertEqual(result.z, 9, accuracy: 0.001)
    }

    func test_vector3_subtraction() {
        let a = SCNVector3(5, 7, 9)
        let b = SCNVector3(1, 2, 3)
        let result = a - b
        XCTAssertEqual(result.x, 4, accuracy: 0.001)
        XCTAssertEqual(result.y, 5, accuracy: 0.001)
        XCTAssertEqual(result.z, 6, accuracy: 0.001)
    }

    func test_vector3_scalarMultiplication() {
        let v = SCNVector3(2, 3, 4)
        let result = v * 0.5
        XCTAssertEqual(result.x, 1, accuracy: 0.001)
        XCTAssertEqual(result.y, 1.5, accuracy: 0.001)
        XCTAssertEqual(result.z, 2, accuracy: 0.001)
    }

    func test_degToRad_180_isPi() {
        XCTAssertEqual(Float(180).degToRad, .pi, accuracy: 0.0001)
    }

    func test_degToRad_90_isHalfPi() {
        XCTAssertEqual(Float(90).degToRad, .pi / 2, accuracy: 0.0001)
    }

    func test_degToRad_0_isZero() {
        XCTAssertEqual(Float(0).degToRad, 0, accuracy: 0.0001)
    }

    func test_degToRad_negative45() {
        XCTAssertEqual(Float(-45).degToRad, -.pi / 4, accuracy: 0.0001)
    }
}
```

- [ ] **Step 2: Run tests to verify they fail**

```bash
cd /Users/ianrichardson/Projects/ModelRigKit && swift test --filter CoreExtensionsTests 2>&1 | tail -5
```

Expected: FAIL — operators and `degToRad` not defined.

- [ ] **Step 3: Write Vector3Extensions.swift**

Source: extracted from `COMCalculator.swift:258-270`.

Create `Sources/ModelRigKit/Core/Vector3Extensions.swift`:

```swift
import SceneKit

extension SCNVector3 {
    public static func + (l: SCNVector3, r: SCNVector3) -> SCNVector3 {
        SCNVector3(l.x + r.x, l.y + r.y, l.z + r.z)
    }

    public static func - (l: SCNVector3, r: SCNVector3) -> SCNVector3 {
        SCNVector3(l.x - r.x, l.y - r.y, l.z - r.z)
    }

    public static func * (v: SCNVector3, s: Float) -> SCNVector3 {
        SCNVector3(v.x * s, v.y * s, v.z * s)
    }
}
```

- [ ] **Step 2: Write AngleConversions.swift**

Replaces the free `deg()` function from PosePresets.

Create `Sources/ModelRigKit/Core/AngleConversions.swift`:

```swift
import Foundation

extension Float {
    /// Converts degrees to radians.
    public var degToRad: Float {
        self * .pi / 180
    }
}
```

- [ ] **Step 5: Run tests to verify they pass**

```bash
cd /Users/ianrichardson/Projects/ModelRigKit && swift test --filter CoreExtensionsTests 2>&1 | tail -10
```

Expected: All 7 tests PASS.

- [ ] **Step 6: Commit**

```bash
cd /Users/ianrichardson/Projects/ModelRigKit
git add Sources/ModelRigKit/Core/Vector3Extensions.swift Sources/ModelRigKit/Core/AngleConversions.swift Tests/ModelRigKitTests/CoreExtensionsTests.swift
git commit -m "feat: add SCNVector3 arithmetic operators and Float.degToRad"
```

---

## Task 4: Biomechanics — SegmentData, BodyPreset, CalculationResult

**Files:**
- Create: `Sources/ModelRigKit/Biomechanics/SegmentData.swift`
- Create: `Sources/ModelRigKit/Biomechanics/BodyPreset.swift`
- Create: `Sources/ModelRigKit/Biomechanics/CalculationResult.swift`

- [ ] **Step 1: Write SegmentData.swift**

17-segment constants extracted from `COMCalculator.swift:43-70`. Retyped with `Joint` keys.

Create `Sources/ModelRigKit/Biomechanics/SegmentData.swift`:

```swift
import Foundation

/// A single body segment for center-of-mass calculation.
///
/// Based on anthropometric data from Winter (2009) and de Leva (1996).
public struct SegmentData: Sendable {
    /// Human-readable segment name (e.g., "Pelvis", "R Upper Arm")
    public let name: String
    /// Joint at the proximal end of the segment
    public let proximalJoint: Joint
    /// Joint at the distal end of the segment
    public let distalJoint: Joint
    /// Fraction of total body mass (0.0–1.0)
    public let massRatio: Double
    /// Center of mass position as fraction from proximal to distal (0.0–1.0)
    public let comRatio: Double
}

extension SegmentData {
    /// The 17 standard body segments with anthropometric mass and COM ratios.
    public static let standard: [SegmentData] = [
        // Trunk (total ~49.7%)
        SegmentData(name: "Pelvis", proximalJoint: .hips, distalJoint: .spine, massRatio: 0.146, comRatio: 0.50),
        SegmentData(name: "Abdomen Lower", proximalJoint: .spine, distalJoint: .spine1, massRatio: 0.0855, comRatio: 0.50),
        SegmentData(name: "Abdomen Upper", proximalJoint: .spine1, distalJoint: .spine2, massRatio: 0.0855, comRatio: 0.50),
        SegmentData(name: "Thorax", proximalJoint: .spine2, distalJoint: .neck, massRatio: 0.180, comRatio: 0.50),

        // Head (8.1%)
        SegmentData(name: "Head", proximalJoint: .neck, distalJoint: .head, massRatio: 0.081, comRatio: 0.50),

        // Upper Limbs (total ~10.0%)
        SegmentData(name: "R Upper Arm", proximalJoint: .rightArm, distalJoint: .rightForeArm, massRatio: 0.028, comRatio: 0.44),
        SegmentData(name: "R Forearm", proximalJoint: .rightForeArm, distalJoint: .rightHand, massRatio: 0.016, comRatio: 0.43),
        SegmentData(name: "R Hand", proximalJoint: .rightHand, distalJoint: .rightHandMiddle1, massRatio: 0.006, comRatio: 0.50),
        SegmentData(name: "L Upper Arm", proximalJoint: .leftArm, distalJoint: .leftForeArm, massRatio: 0.028, comRatio: 0.44),
        SegmentData(name: "L Forearm", proximalJoint: .leftForeArm, distalJoint: .leftHand, massRatio: 0.016, comRatio: 0.43),
        SegmentData(name: "L Hand", proximalJoint: .leftHand, distalJoint: .leftHandMiddle1, massRatio: 0.006, comRatio: 0.50),

        // Lower Limbs (total ~32.2%)
        SegmentData(name: "R Thigh", proximalJoint: .rightUpLeg, distalJoint: .rightLeg, massRatio: 0.100, comRatio: 0.43),
        SegmentData(name: "R Shank", proximalJoint: .rightLeg, distalJoint: .rightFoot, massRatio: 0.0465, comRatio: 0.43),
        SegmentData(name: "R Foot", proximalJoint: .rightFoot, distalJoint: .rightToeBase, massRatio: 0.0145, comRatio: 0.50),
        SegmentData(name: "L Thigh", proximalJoint: .leftUpLeg, distalJoint: .leftLeg, massRatio: 0.100, comRatio: 0.43),
        SegmentData(name: "L Shank", proximalJoint: .leftLeg, distalJoint: .leftFoot, massRatio: 0.0465, comRatio: 0.43),
        SegmentData(name: "L Foot", proximalJoint: .leftFoot, distalJoint: .leftToeBase, massRatio: 0.0145, comRatio: 0.50),
    ]
}
```

- [ ] **Step 2: Write BodyPreset.swift**

Source: `COMCalculator.swift:14-33`.

Create `Sources/ModelRigKit/Biomechanics/BodyPreset.swift`:

```swift
import Foundation

/// Body type preset that adjusts mass distribution across trunk, upper, and lower limbs.
public enum BodyPreset: Sendable {
    case averageNeutral
    case athleticFemale
    case athleticMale

    /// Multipliers for (trunk, upperLimbs, lowerLimbs) relative to average neutral.
    public var multipliers: (trunk: Double, upper: Double, lower: Double) {
        switch self {
        case .averageNeutral:
            return (1.0, 1.0, 1.0)
        case .athleticFemale:
            return (0.95, 0.95, 1.08)
        case .athleticMale:
            return (1.05, 1.15, 0.95)
        }
    }
}
```

- [ ] **Step 3: Write CalculationResult.swift**

Source: `COMCalculator.swift:3-12`.

Create `Sources/ModelRigKit/Biomechanics/CalculationResult.swift`:

```swift
import SceneKit

/// Result for a single body segment's center of mass.
public struct SegmentResult: Sendable {
    public let name: String
    public let position: SCNVector3
    public let mass: Double

    public init(name: String, position: SCNVector3, mass: Double) {
        self.name = name
        self.position = position
        self.mass = mass
    }
}

/// Complete result of a body center-of-mass calculation.
public struct CalculationResult: Sendable {
    public let totalCOM: SCNVector3
    public let segmentCOMs: [SegmentResult]

    public init(totalCOM: SCNVector3, segmentCOMs: [SegmentResult]) {
        self.totalCOM = totalCOM
        self.segmentCOMs = segmentCOMs
    }
}
```

- [ ] **Step 4: Verify build**

```bash
cd /Users/ianrichardson/Projects/ModelRigKit && swift build 2>&1 | tail -3
```

Expected: Build succeeds.

- [ ] **Step 5: Commit**

```bash
cd /Users/ianrichardson/Projects/ModelRigKit
git add Sources/ModelRigKit/Biomechanics/
git commit -m "feat: add SegmentData, BodyPreset, and CalculationResult types"
```

---

## Task 5: Biomechanics — COMCalculator

**Files:**
- Create: `Sources/ModelRigKit/Biomechanics/COMCalculator.swift`
- Create: `Tests/ModelRigKitTests/COMCalculatorTests.swift`

- [ ] **Step 1: Write the failing tests**

Create `Tests/ModelRigKitTests/COMCalculatorTests.swift`:

```swift
import SceneKit
import XCTest
@testable import ModelRigKit

final class COMCalculatorTests: XCTestCase {

    func test_segmentData_massRatiosSumToApproximately1() {
        let total = SegmentData.standard.reduce(0.0) { $0 + $1.massRatio }
        XCTAssertEqual(total, 1.0, accuracy: 0.01, "Mass ratios should sum to ~1.0, got \(total)")
    }

    func test_segmentData_has17Segments() {
        XCTAssertEqual(SegmentData.standard.count, 17)
    }

    func test_calculatorInit_setsBodyMassAndPreset() {
        let calc = COMCalculator(bodyMass: 60.0, preset: .athleticFemale)
        XCTAssertEqual(calc.bodyMass, 60.0)
        XCTAssertTrue(calc.isBound == false)
    }

    func test_calculateDetailedCOM_whenNotBound_returnsZero() {
        let calc = COMCalculator(bodyMass: 70.0)
        let result = calc.calculateDetailedBodyCOM()
        XCTAssertEqual(result.totalCOM.x, 0, accuracy: 0.001)
        XCTAssertEqual(result.totalCOM.y, 0, accuracy: 0.001)
        XCTAssertEqual(result.totalCOM.z, 0, accuracy: 0.001)
        XCTAssertTrue(result.segmentCOMs.isEmpty)
    }

    func test_legacyCalculation_withAllZeroPositions_returnsZero() {
        let calc = COMCalculator(bodyMass: 70.0)
        var positions: [Joint: SCNVector3] = [:]
        for joint in Joint.allCases {
            positions[joint] = SCNVector3Zero
        }
        let result = calc.calculateBodyCOM(jointPositions: positions)
        XCTAssertEqual(result.x, 0, accuracy: 0.001)
        XCTAssertEqual(result.y, 0, accuracy: 0.001)
        XCTAssertEqual(result.z, 0, accuracy: 0.001)
    }

    func test_legacyCalculation_withKnownPositions_returnsExpectedCOM() {
        // If every joint is at (0, 1, 0), COM should be at (0, 1, 0)
        let calc = COMCalculator(bodyMass: 70.0)
        var positions: [Joint: SCNVector3] = [:]
        for joint in Joint.allCases {
            positions[joint] = SCNVector3(0, 1, 0)
        }
        let result = calc.calculateBodyCOM(jointPositions: positions)
        XCTAssertEqual(result.x, 0, accuracy: 0.001)
        XCTAssertEqual(result.y, 1, accuracy: 0.001)
        XCTAssertEqual(result.z, 0, accuracy: 0.001)
    }

    func test_bodyPreset_athleticFemale_hasHigherLowerMultiplier() {
        let m = BodyPreset.athleticFemale.multipliers
        XCTAssertGreaterThan(m.lower, m.upper)
    }

    func test_bodyPreset_athleticMale_hasHigherUpperMultiplier() {
        let m = BodyPreset.athleticMale.multipliers
        XCTAssertGreaterThan(m.upper, m.lower)
    }
}
```

- [ ] **Step 2: Run tests to verify they fail**

```bash
cd /Users/ianrichardson/Projects/ModelRigKit && swift test --filter COMCalculatorTests 2>&1 | tail -5
```

Expected: FAIL — `COMCalculator` not defined.

- [ ] **Step 3: Write COMCalculator.swift**

Source: `COMCalculator.swift:35-253`, retyped with `Joint` keys.

Create `Sources/ModelRigKit/Biomechanics/COMCalculator.swift`:

```swift
import SceneKit

/// Calculates center of mass for a 17-segment humanoid body model.
///
/// Two usage modes:
/// 1. **Bound mode** (fast): Call `bind(jointNodes:)` once, then `calculateBodyCOM()` per frame.
/// 2. **Dictionary mode** (simple): Call `calculateBodyCOM(jointPositions:)` with positions each time.
public class COMCalculator {
    public var bodyMass: Double
    public private(set) var preset: BodyPreset

    private struct BoundSegment {
        let name: String
        let prox: SCNNode
        let dist: SCNNode
        let baseMassRatio: Double
        let comRatio: Double
        var currentMassRatio: Double
    }

    private var boundSegments: [BoundSegment] = []

    /// Whether the calculator has been bound to scene nodes.
    public var isBound: Bool { !boundSegments.isEmpty }

    public init(bodyMass: Double, preset: BodyPreset = .averageNeutral) {
        self.bodyMass = bodyMass
        self.preset = preset
    }

    // MARK: - Binding

    /// Binds the calculator to SceneKit nodes for fast per-frame calculation.
    /// Call once during setup or when the character model changes.
    public func bind(jointNodes: [Joint: SCNNode]) {
        boundSegments.removeAll()

        for segment in SegmentData.standard {
            guard let proxNode = jointNodes[segment.proximalJoint] else { continue }

            let distNode: SCNNode
            if let node = jointNodes[segment.distalJoint] {
                distNode = node
            } else if segment.name.contains("Hand") {
                // Hand tips may be missing — use proximal as fallback (COM at wrist)
                distNode = proxNode
            } else {
                continue
            }

            boundSegments.append(BoundSegment(
                name: segment.name,
                prox: proxNode,
                dist: distNode,
                baseMassRatio: segment.massRatio,
                comRatio: segment.comRatio,
                currentMassRatio: segment.massRatio
            ))
        }

        applyPresetMultipliers()
    }

    /// Updates the body preset and recalculates mass ratios.
    public func setPreset(_ newPreset: BodyPreset) {
        self.preset = newPreset
        applyPresetMultipliers()
    }

    // MARK: - Calculation (Bound Mode)

    /// Fast COM calculation using bound nodes. Returns just the total COM position.
    public func calculateBodyCOM() -> SCNVector3 {
        calculateDetailedBodyCOM(detailed: false).totalCOM
    }

    /// Detailed COM calculation returning per-segment data.
    /// - Parameter detailed: If false, `segmentCOMs` will be empty to save allocations.
    public func calculateDetailedBodyCOM(detailed: Bool = true) -> CalculationResult {
        guard !boundSegments.isEmpty else {
            return CalculationResult(totalCOM: SCNVector3Zero, segmentCOMs: [])
        }

        var totalWeighted = SCNVector3Zero
        var totalMass: Double = 0
        var segmentResults: [SegmentResult] = []
        if detailed { segmentResults.reserveCapacity(boundSegments.count) }

        for segment in boundSegments {
            let proxPos = segment.prox.worldPosition
            let distPos = segment.dist.worldPosition
            let segCOM = proxPos + ((distPos - proxPos) * Float(segment.comRatio))
            let segMass = bodyMass * segment.currentMassRatio

            totalWeighted = totalWeighted + (segCOM * Float(segMass))
            totalMass += segMass

            if detailed {
                segmentResults.append(SegmentResult(name: segment.name, position: segCOM, mass: segMass))
            }
        }

        let totalCOM = totalMass > 0 ? (totalWeighted * Float(1.0 / totalMass)) : SCNVector3Zero
        return CalculationResult(totalCOM: totalCOM, segmentCOMs: segmentResults)
    }

    // MARK: - Calculation (Dictionary Mode)

    /// Simple COM calculation from a dictionary of joint positions.
    /// Slower than bound mode — use for one-off calculations, not per-frame.
    public func calculateBodyCOM(jointPositions: [Joint: SCNVector3]) -> SCNVector3 {
        var totalWeighted = SCNVector3Zero
        var totalMass: Double = 0

        for segment in SegmentData.standard {
            guard let proxPos = jointPositions[segment.proximalJoint] else { continue }
            let distPos = jointPositions[segment.distalJoint] ?? proxPos

            let segCOM = proxPos + ((distPos - proxPos) * Float(segment.comRatio))
            let segMass = bodyMass * segment.massRatio

            totalWeighted = totalWeighted + (segCOM * Float(segMass))
            totalMass += segMass
        }

        return totalMass > 0 ? (totalWeighted * Float(1.0 / totalMass)) : SCNVector3Zero
    }

    // MARK: - Private

    private func applyPresetMultipliers() {
        guard !boundSegments.isEmpty else { return }

        var totalMassRatio = 0.0

        for i in 0..<boundSegments.count {
            let name = boundSegments[i].name
            let multiplier: Double
            if name.contains("Arm") || name.contains("Forearm") || name.contains("Hand") {
                multiplier = preset.multipliers.upper
            } else if name.contains("Thigh") || name.contains("Shank") || name.contains("Foot") {
                multiplier = preset.multipliers.lower
            } else {
                multiplier = preset.multipliers.trunk
            }
            boundSegments[i].currentMassRatio = boundSegments[i].baseMassRatio * multiplier
            totalMassRatio += boundSegments[i].currentMassRatio
        }

        // Normalize back to 1.0
        for i in 0..<boundSegments.count {
            boundSegments[i].currentMassRatio /= totalMassRatio
        }
    }
}
```

- [ ] **Step 4: Run tests to verify they pass**

```bash
cd /Users/ianrichardson/Projects/ModelRigKit && swift test --filter COMCalculatorTests 2>&1 | tail -10
```

Expected: All 8 tests PASS.

- [ ] **Step 5: Commit**

```bash
cd /Users/ianrichardson/Projects/ModelRigKit
git add Sources/ModelRigKit/Biomechanics/COMCalculator.swift Tests/ModelRigKitTests/COMCalculatorTests.swift
git commit -m "feat: add COMCalculator with 17-segment COM engine"
```

---

## Task 6: Poses — PoseType, PoseCategory, JointAxis

**Files:**
- Create: `Sources/ModelRigKit/Poses/PoseType.swift`

- [ ] **Step 1: Write PoseType.swift**

Source: `SharedTypes.swift:1-165`. Extract `JointAxis`, `PoseCategory`, and `PoseType`.

Create `Sources/ModelRigKit/Poses/PoseType.swift`:

```swift
import Foundation

/// Axis of rotation for joint manipulation.
public enum JointAxis: String, Sendable {
    case x = "X-Axis"
    case y = "Y-Axis"
    case z = "Z-Axis"
}

/// Category grouping for pose presets.
public enum PoseCategory: Sendable {
    case fullBody
    case armsOnly
    case legsOnly
    case saved

    public var displayName: String {
        switch self {
        case .fullBody: return "Full Body"
        case .armsOnly: return "Arms Only"
        case .legsOnly: return "Legs Only"
        case .saved: return "Saved Poses"
        }
    }
}

/// All built-in pose types with display metadata.
public enum PoseType: Sendable {
    // Full Body Poses
    case tPose
    case highV
    case lowV
    case touchdown
    case bowAndArrow
    case liberty
    case scale
    case arabesque
    case bridge
    case backbend
    case standingSplit
    case prepPosition
    case squat
    case pike
    case layout
    case sideLean
    case lunge

    // Arms Only Poses
    case armsHighV
    case armsLowV
    case armsT
    case armsTouchdown
    case armsBowAndArrow
    case armsDaggers
    case armsBrokenT
    case armsHalfHighVHalfT

    // Legs Only Poses
    case legsStanding
    case legsLibertyRight
    case legsLibertyLeft
    case legsScaleRight
    case legsScaleLeft
    case legsArabesque
    case legsStraddle
    case legsPike
    case legsSquat

    public var category: PoseCategory {
        switch self {
        case .tPose, .highV, .lowV, .touchdown, .bowAndArrow, .liberty, .scale, .arabesque, .bridge,
            .backbend, .standingSplit, .prepPosition, .squat, .pike, .layout, .sideLean, .lunge:
            return .fullBody
        case .armsHighV, .armsLowV, .armsT, .armsTouchdown, .armsBowAndArrow, .armsDaggers,
            .armsBrokenT, .armsHalfHighVHalfT:
            return .armsOnly
        case .legsStanding, .legsLibertyRight, .legsLibertyLeft, .legsScaleRight, .legsScaleLeft,
            .legsArabesque, .legsStraddle, .legsPike, .legsSquat:
            return .legsOnly
        }
    }

    public var displayName: String {
        switch self {
        case .tPose: return "T-Pose"
        case .highV: return "High V"
        case .lowV: return "Low V"
        case .touchdown: return "Touchdown"
        case .bowAndArrow: return "Bow & Arrow"
        case .liberty: return "Liberty"
        case .scale: return "Scale"
        case .arabesque: return "Arabesque"
        case .bridge: return "Bridge"
        case .backbend: return "Backbend"
        case .standingSplit: return "Standing Split"
        case .prepPosition: return "Prep Position"
        case .squat: return "Squat"
        case .pike: return "Pike"
        case .layout: return "Layout"
        case .sideLean: return "Side Lean"
        case .lunge: return "Lunge"
        case .armsHighV: return "High V Arms"
        case .armsLowV: return "Low V Arms"
        case .armsT: return "T Arms"
        case .armsTouchdown: return "Touchdown Arms"
        case .armsBowAndArrow: return "Bow & Arrow Arms"
        case .armsDaggers: return "Daggers"
        case .armsBrokenT: return "Broken T"
        case .armsHalfHighVHalfT: return "Half High V / Half T"
        case .legsStanding: return "Standing"
        case .legsLibertyRight: return "Liberty (Right)"
        case .legsLibertyLeft: return "Liberty (Left)"
        case .legsScaleRight: return "Scale (Right)"
        case .legsScaleLeft: return "Scale (Left)"
        case .legsArabesque: return "Arabesque Legs"
        case .legsStraddle: return "Straddle"
        case .legsPike: return "Pike"
        case .legsSquat: return "Squat"
        }
    }

    public var emoji: String {
        switch self {
        case .tPose: return "🧍"
        case .highV: return "🙌"
        case .lowV: return "👐"
        case .touchdown: return "🙋"
        case .bowAndArrow: return "🏹"
        case .liberty: return "🦩"
        case .scale: return "⚖️"
        case .arabesque: return "🩰"
        case .bridge: return "🌉"
        case .backbend: return "🤸"
        case .standingSplit: return "🤸‍♀️"
        case .prepPosition: return "👯"
        case .squat: return "🏋️"
        case .pike: return "📐"
        case .layout: return "🧍"
        case .sideLean: return "📐"
        case .lunge: return "🤺"
        case .armsHighV: return "🙌"
        case .armsLowV: return "👐"
        case .armsT: return "✝️"
        case .armsTouchdown: return "🙋"
        case .armsBowAndArrow: return "🏹"
        case .armsDaggers: return "🗡️"
        case .armsBrokenT: return "⚡"
        case .armsHalfHighVHalfT: return "🔀"
        case .legsStanding: return "🧍"
        case .legsLibertyRight, .legsLibertyLeft: return "🦩"
        case .legsScaleRight, .legsScaleLeft: return "⚖️"
        case .legsArabesque: return "🩰"
        case .legsStraddle: return "🤸‍♀️"
        case .legsPike: return "📐"
        case .legsSquat: return "🏋️"
        }
    }
}
```

- [ ] **Step 2: Verify build**

```bash
cd /Users/ianrichardson/Projects/ModelRigKit && swift build 2>&1 | tail -3
```

Expected: Build succeeds.

- [ ] **Step 3: Commit**

```bash
cd /Users/ianrichardson/Projects/ModelRigKit
git add Sources/ModelRigKit/Poses/PoseType.swift
git commit -m "feat: add PoseType (34 cases), PoseCategory, and JointAxis enums"
```

---

## Task 7: Poses — PoseDefinition, PosePresets, SavedPose

**Files:**
- Create: `Sources/ModelRigKit/Poses/PoseDefinition.swift`
- Create: `Sources/ModelRigKit/Poses/PosePresets.swift`
- Create: `Sources/ModelRigKit/Poses/SavedPose.swift`
- Create: `Tests/ModelRigKitTests/PosePresetsTests.swift`

- [ ] **Step 1: Write the failing tests**

Create `Tests/ModelRigKitTests/PosePresetsTests.swift`:

```swift
import SceneKit
import XCTest
@testable import ModelRigKit

final class PosePresetsTests: XCTestCase {

    func test_allPoseTypes_havePoseDefinitions() {
        let allTypes: [PoseType] = [
            .tPose, .highV, .lowV, .touchdown, .bowAndArrow, .liberty, .scale, .arabesque,
            .bridge, .backbend, .standingSplit, .prepPosition, .squat, .pike, .layout, .sideLean, .lunge,
            .armsHighV, .armsLowV, .armsT, .armsTouchdown, .armsBowAndArrow,
            .armsDaggers, .armsBrokenT, .armsHalfHighVHalfT,
            .legsStanding, .legsLibertyRight, .legsLibertyLeft, .legsScaleRight, .legsScaleLeft,
            .legsArabesque, .legsStraddle, .legsPike, .legsSquat,
        ]

        for type in allTypes {
            let pose = PosePresets.shared.getPose(type)
            XCTAssertFalse(pose.name.isEmpty, "\(type) has empty name")
            XCTAssertFalse(pose.jointAngles.isEmpty, "\(type) has no joint angles")
        }
    }

    func test_tPose_has20JointAngles() {
        let pose = PosePresets.shared.getPose(.tPose)
        XCTAssertEqual(pose.jointAngles.count, 20)
    }

    func test_armsOnlyPoses_haveAffectedJoints() {
        let armsPoses: [PoseType] = [.armsHighV, .armsLowV, .armsT, .armsTouchdown,
                                      .armsBowAndArrow, .armsDaggers, .armsBrokenT, .armsHalfHighVHalfT]
        for type in armsPoses {
            let pose = PosePresets.shared.getPose(type)
            XCTAssertNotNil(pose.affectedJoints, "\(type) should have affectedJoints set")
        }
    }

    func test_fullBodyPoses_haveNilAffectedJoints() {
        let pose = PosePresets.shared.getPose(.tPose)
        XCTAssertNil(pose.affectedJoints, "Full body poses should have nil affectedJoints")
    }

    func test_getPoses_fullBody_returns17() {
        let poses = PosePresets.shared.getPoses(for: .fullBody)
        XCTAssertEqual(poses.count, 17)
    }

    func test_getPoses_armsOnly_returns8() {
        let poses = PosePresets.shared.getPoses(for: .armsOnly)
        XCTAssertEqual(poses.count, 8)
    }

    func test_getPoses_legsOnly_returns9() {
        let poses = PosePresets.shared.getPoses(for: .legsOnly)
        XCTAssertEqual(poses.count, 9)
    }

    func test_jointAngles_useJointEnumKeys() {
        let pose = PosePresets.shared.getPose(.liberty)
        // Should contain .rightUpLeg, not a string
        XCTAssertNotNil(pose.jointAngles[.rightUpLeg])
    }
}
```

- [ ] **Step 2: Run tests to verify they fail**

```bash
cd /Users/ianrichardson/Projects/ModelRigKit && swift test --filter PosePresetsTests 2>&1 | tail -5
```

Expected: FAIL — `PoseDefinition`, `PosePresets` not defined.

- [ ] **Step 3: Write PoseDefinition.swift**

Create `Sources/ModelRigKit/Poses/PoseDefinition.swift`:

```swift
import SceneKit

/// A complete pose definition with joint angles and metadata.
public struct PoseDefinition: Sendable {
    /// Human-readable pose name
    public let name: String
    /// Category (fullBody, armsOnly, legsOnly)
    public let category: PoseCategory
    /// Joint angles as euler angles in radians
    public let jointAngles: [Joint: SCNVector3]
    /// Description of the pose
    public let description: String
    /// Which joints this pose affects. `nil` means all joints.
    public let affectedJoints: Set<Joint>?

    public init(
        name: String,
        category: PoseCategory,
        jointAngles: [Joint: SCNVector3],
        description: String,
        affectedJoints: Set<Joint>? = nil
    ) {
        self.name = name
        self.category = category
        self.jointAngles = jointAngles
        self.description = description
        self.affectedJoints = affectedJoints
    }
}
```

- [ ] **Step 4: Write PosePresets.swift**

Source: `PosePresets.swift` (600 lines). Convert all string keys to `Joint` cases, replace `deg()` with `Float.degToRad`.

Create `Sources/ModelRigKit/Poses/PosePresets.swift` with the full 34-pose switch statement. This is a large file — copy the structure from the CheerCOM source at `/Users/ianrichardson/Projects/CheerCOM/CheerComCaluculatorApp/CheerComCaluculatorApp/Managers/PosePresets.swift` and make these transformations:

1. Replace all `"mixamorig_Hips"` → `.hips`, `"mixamorig_RightArm"` → `.rightArm`, etc.
2. Replace `deg(N)` → `Float(N).degToRad`
3. Replace `Set(["mixamorig_X", ...])` → `Set([.x, ...])`
4. Make the class `public`
5. Keep the `getPoses(for:)` method

The resulting file should be `~550 lines`. The exact content is a mechanical transformation — every string key becomes a Joint enum case, every `deg()` becomes `Float.degToRad`.

Example of a single pose after transformation:

```swift
case .tPose:
    return PoseDefinition(
        name: "T-Pose",
        category: .fullBody,
        jointAngles: [
            .hips: SCNVector3Zero,
            .spine: SCNVector3Zero,
            .spine1: SCNVector3Zero,
            .spine2: SCNVector3Zero,
            .neck: SCNVector3Zero,
            .head: SCNVector3Zero,
            .rightShoulder: SCNVector3Zero,
            .rightArm: SCNVector3(Float(0).degToRad, Float(0).degToRad, Float(-90).degToRad),
            .rightForeArm: SCNVector3Zero,
            .rightHand: SCNVector3Zero,
            .leftShoulder: SCNVector3Zero,
            .leftArm: SCNVector3(Float(0).degToRad, Float(0).degToRad, Float(90).degToRad),
            .leftForeArm: SCNVector3Zero,
            .leftHand: SCNVector3Zero,
            .rightUpLeg: SCNVector3Zero,
            .rightLeg: SCNVector3Zero,
            .rightFoot: SCNVector3Zero,
            .leftUpLeg: SCNVector3Zero,
            .leftLeg: SCNVector3Zero,
            .leftFoot: SCNVector3Zero,
        ],
        description: "Standard T-Pose with arms extended to sides"
    )
```

Apply this same pattern to all 34 poses.

- [ ] **Step 5: Write SavedPose.swift**

Source: `PoseStorageManager.swift:4-15`.

Create `Sources/ModelRigKit/Poses/SavedPose.swift`:

```swift
import SceneKit

/// A user-saved pose that can be serialized to/from JSON.
///
/// Joint angles are stored as `[Float]` arrays (x, y, z in radians) for Codable conformance.
public struct SavedPose: Codable, Sendable {
    public let id: UUID
    public let name: String
    public let jointAngles: [String: [Float]]
    public let timestamp: Date

    public init(id: UUID = UUID(), name: String, jointAngles: [String: [Float]], timestamp: Date = Date()) {
        self.id = id
        self.name = name
        self.jointAngles = jointAngles
        self.timestamp = timestamp
    }

    /// Returns the angle vector for a joint, or nil if not present.
    public func getVector(for joint: Joint) -> SCNVector3? {
        guard let angles = jointAngles[joint.rawValue], angles.count == 3 else { return nil }
        return SCNVector3(angles[0], angles[1], angles[2])
    }
}
```

- [ ] **Step 6: Run tests to verify they pass**

```bash
cd /Users/ianrichardson/Projects/ModelRigKit && swift test --filter PosePresetsTests 2>&1 | tail -10
```

Expected: All 8 tests PASS.

- [ ] **Step 7: Commit**

```bash
cd /Users/ianrichardson/Projects/ModelRigKit
git add Sources/ModelRigKit/Poses/ Tests/ModelRigKitTests/PosePresetsTests.swift
git commit -m "feat: add PoseDefinition, PosePresets (34 poses), and SavedPose"
```

---

## Task 8: Poses — JointLimits

**Files:**
- Create: `Sources/ModelRigKit/Poses/JointLimits.swift`
- Create: `Tests/ModelRigKitTests/JointLimitsTests.swift`

- [ ] **Step 1: Write the failing tests**

Create `Tests/ModelRigKitTests/JointLimitsTests.swift`:

```swift
import SceneKit
import XCTest
@testable import ModelRigKit

final class JointLimitsTests: XCTestCase {

    func test_limits_has17ConstrainedJoints() {
        XCTAssertEqual(JointLimits.constrainedJoints.count, 17)
    }

    func test_limitForRightLeg_exists() {
        let limit = JointLimits.limit(for: .rightLeg)
        XCTAssertNotNil(limit)
    }

    func test_limitForHips_isNil() {
        // Hips are not constrained
        let limit = JointLimits.limit(for: .hips)
        XCTAssertNil(limit)
    }

    func test_clampAngles_withinRange_returnsUnchanged() {
        let angles = SCNVector3(0, 0, 0)
        let clamped = JointLimits.clampAngles(for: .spine, angles: angles)
        XCTAssertEqual(clamped.x, angles.x, accuracy: 0.001)
        XCTAssertEqual(clamped.y, angles.y, accuracy: 0.001)
        XCTAssertEqual(clamped.z, angles.z, accuracy: 0.001)
    }

    func test_clampAngles_outsideRange_clampsToMax() {
        // Spine maxX is 45 degrees = 0.785 radians
        let angles = SCNVector3(2.0, 0, 0) // > 0.785 rad
        let clamped = JointLimits.clampAngles(for: .spine, angles: angles)
        let maxX = Float(45) * .pi / 180
        XCTAssertEqual(clamped.x, maxX, accuracy: 0.001)
    }

    func test_clampAngles_unconstrainedJoint_returnsUnchanged() {
        let angles = SCNVector3(999, 999, 999)
        let clamped = JointLimits.clampAngles(for: .hips, angles: angles)
        XCTAssertEqual(clamped.x, 999, accuracy: 0.001)
    }
}
```

- [ ] **Step 2: Run tests to verify they fail**

```bash
cd /Users/ianrichardson/Projects/ModelRigKit && swift test --filter JointLimitsTests 2>&1 | tail -5
```

Expected: FAIL — `JointLimits` not defined.

- [ ] **Step 3: Write JointLimits.swift**

Source: `JointLimits.swift` (66 lines). Retype with `Joint` keys.

Create `Sources/ModelRigKit/Poses/JointLimits.swift`:

```swift
import SceneKit

/// Euler angle constraint for a joint.
public struct JointLimit: Sendable {
    public let minAngle: SCNVector3
    public let maxAngle: SCNVector3

    public init(minX: Float, maxX: Float, minY: Float, maxY: Float, minZ: Float, maxZ: Float) {
        self.minAngle = SCNVector3(minX * .pi / 180, minY * .pi / 180, minZ * .pi / 180)
        self.maxAngle = SCNVector3(maxX * .pi / 180, maxY * .pi / 180, maxZ * .pi / 180)
    }
}

/// Static joint angle constraints for the Mixamo humanoid skeleton.
public enum JointLimits {
    private static let limits: [Joint: JointLimit] = [
        .rightLeg: JointLimit(minX: -160, maxX: 0, minY: -360, maxY: 360, minZ: -360, maxZ: 360),
        .leftLeg: JointLimit(minX: -160, maxX: 0, minY: -360, maxY: 360, minZ: -360, maxZ: 360),
        .rightForeArm: JointLimit(minX: -360, maxX: 360, minY: -360, maxY: 360, minZ: 0, maxZ: 160),
        .leftForeArm: JointLimit(minX: -360, maxX: 360, minY: -360, maxY: 360, minZ: -160, maxZ: 0),
        .rightArm: JointLimit(minX: -180, maxX: 90, minY: -90, maxY: 90, minZ: -180, maxZ: 0),
        .leftArm: JointLimit(minX: -180, maxX: 90, minY: -90, maxY: 90, minZ: 0, maxZ: 180),
        .spine: JointLimit(minX: -45, maxX: 45, minY: -45, maxY: 45, minZ: -45, maxZ: 45),
        .spine1: JointLimit(minX: -45, maxX: 45, minY: -45, maxY: 45, minZ: -45, maxZ: 45),
        .spine2: JointLimit(minX: -45, maxX: 45, minY: -45, maxY: 45, minZ: -45, maxZ: 45),
        .neck: JointLimit(minX: -60, maxX: 60, minY: -80, maxY: 80, minZ: -45, maxZ: 45),
        .head: JointLimit(minX: -60, maxX: 60, minY: -80, maxY: 80, minZ: -45, maxZ: 45),
        .rightUpLeg: JointLimit(minX: -180, maxX: 90, minY: -90, maxY: 90, minZ: -180, maxZ: 180),
        .leftUpLeg: JointLimit(minX: -180, maxX: 90, minY: -90, maxY: 90, minZ: -180, maxZ: 180),
        .rightHand: JointLimit(minX: -90, maxX: 90, minY: -45, maxY: 45, minZ: -45, maxZ: 45),
        .leftHand: JointLimit(minX: -90, maxX: 90, minY: -45, maxY: 45, minZ: -45, maxZ: 45),
        .rightFoot: JointLimit(minX: -45, maxX: 45, minY: -30, maxY: 30, minZ: -30, maxZ: 30),
        .leftFoot: JointLimit(minX: -45, maxX: 45, minY: -30, maxY: 30, minZ: -30, maxZ: 30),
    ]

    /// All joints that have angle constraints.
    public static var constrainedJoints: [Joint] {
        Array(limits.keys)
    }

    /// Returns the limit for a joint, or nil if unconstrained.
    public static func limit(for joint: Joint) -> JointLimit? {
        limits[joint]
    }

    /// Clamps angles to the joint's limits. Returns angles unchanged if joint is unconstrained.
    public static func clampAngles(for joint: Joint, angles: SCNVector3) -> SCNVector3 {
        guard let limit = limits[joint] else { return angles }

        let clampedX = max(limit.minAngle.x, min(limit.maxAngle.x, angles.x))
        let clampedY = max(limit.minAngle.y, min(limit.maxAngle.y, angles.y))
        let clampedZ = max(limit.minAngle.z, min(limit.maxAngle.z, angles.z))

        return SCNVector3(clampedX, clampedY, clampedZ)
    }
}
```

- [ ] **Step 4: Run tests to verify they pass**

```bash
cd /Users/ianrichardson/Projects/ModelRigKit && swift test --filter JointLimitsTests 2>&1 | tail -10
```

Expected: All 6 tests PASS.

- [ ] **Step 5: Commit**

```bash
cd /Users/ianrichardson/Projects/ModelRigKit
git add Sources/ModelRigKit/Poses/JointLimits.swift Tests/ModelRigKitTests/JointLimitsTests.swift
git commit -m "feat: add JointLimits with 17-joint angle constraints"
```

---

## Task 9: Clean Up Placeholder & Run Full Test Suite

**Files:**
- Modify: `Sources/ModelRigKit/ModelRigKit.swift` (delete or keep as re-export file)

- [ ] **Step 1: Delete the placeholder file**

The auto-generated `Sources/ModelRigKit/ModelRigKit.swift` placeholder comment can be removed — all public types are already in their own files.

```bash
rm /Users/ianrichardson/Projects/ModelRigKit/Sources/ModelRigKit/ModelRigKit.swift
```

- [ ] **Step 2: Run full test suite**

```bash
cd /Users/ianrichardson/Projects/ModelRigKit && swift test 2>&1 | tail -20
```

Expected: All tests pass (JointTests + COMCalculatorTests + PosePresetsTests + JointLimitsTests).

- [ ] **Step 3: Commit and push**

```bash
cd /Users/ianrichardson/Projects/ModelRigKit
git add -A
git commit -m "chore: remove placeholder file, all tests passing"
```

---

## Task 10: Create GitHub Repo & Push

- [ ] **Step 1: Create GitHub repo**

```bash
cd /Users/ianrichardson/Projects/ModelRigKit
gh repo create IanKainoa42/ModelRigKit --private --source=. --push
```

- [ ] **Step 2: Verify remote**

```bash
git remote -v
git log --oneline
```

Expected: Remote set to `IanKainoa42/ModelRigKit`, all commits visible.

---

## Task 11: Migrate CheerCOM to Use ModelRigKit

> **Important:** This task modifies `/Users/ianrichardson/Projects/CheerCOM/`. It does NOT use a worktree — it edits the CheerCOM project directly. Work carefully.

**Files to modify (all under `CheerCOM/CheerComCaluculatorApp/CheerComCaluculatorApp/`):**
- Delete: `COMCalculator.swift`
- Delete: `Managers/JointLimits.swift`
- Delete: `Managers/PosePresets.swift`
- Modify: `SharedTypes.swift` — remove `JointAxis`, `PoseCategory`, `PoseType`; keep `RotationDirection`, `TransformMode`, `TransformDirection`
- Modify: `Managers/PoseStorageManager.swift` — remove `SavedPose` struct, add `import ModelRigKit`
- Modify: `Managers/CheerCOMSceneManager.swift` — change `[String: SCNNode]` → `[Joint: SCNNode]`, string literals → Joint cases
- Modify: all files referencing string joint names → use `Joint` cases
- Add: ModelRigKit as local SPM dependency in Xcode project

This task is best done interactively in Xcode because:
1. Adding a local SPM dependency requires Xcode project file changes
2. The compiler will show all remaining string→Joint migration points
3. Build verification needs the full Xcode toolchain (SceneKit + iOS SDK)

**Migration steps:**

- [ ] **Step 1: Add ModelRigKit as local package dependency in Xcode**

Open `CheerComCaluculatorApp.xcodeproj` in Xcode → File → Add Package Dependencies → Add Local → select `/Users/ianrichardson/Projects/ModelRigKit/`

- [ ] **Step 2: Add `import ModelRigKit` to all files that use extracted types**

Add to: `CheerCOMSceneManager.swift`, `PoseStorageManager.swift`, `VisualizationsManager.swift`, `SceneViewController.swift` (and any other files that reference COMCalculator, PosePresets, JointLimits, PoseType, etc.)

- [ ] **Step 3: Delete fully-extracted files**

```bash
cd /Users/ianrichardson/Projects/CheerCOM/CheerComCaluculatorApp/CheerComCaluculatorApp
rm COMCalculator.swift
rm Managers/JointLimits.swift
rm Managers/PosePresets.swift
```

Then in Xcode, remove all three file references from the project navigator:
- `COMCalculator.swift` (in root source group)
- `Managers/JointLimits.swift`
- `Managers/PosePresets.swift`

Right-click each → Delete → "Remove Reference" (files are already deleted from disk).

- [ ] **Step 4: Trim SharedTypes.swift**

Remove `JointAxis`, `PoseCategory`, and `PoseType` from `SharedTypes.swift`. Keep only:

```swift
import Foundation

enum RotationDirection {
    case positive
    case negative
}

enum TransformMode {
    case position, rotation, scale
}

enum TransformDirection {
    case up, down, left, right
}
```

- [ ] **Step 5: Trim PoseStorageManager.swift**

Remove the `SavedPose` struct (lines 4-15). The `SavedPose` type is now provided by ModelRigKit. Note: `PoseStorageManager` uses `[String: [Float]]` keys in `SavedPose.jointAngles` which is preserved in ModelRigKit's version.

- [ ] **Step 6: Update CheerCOMSceneManager.swift**

Change `cachedBoneNodes: [String: SCNNode]` → `[Joint: SCNNode]`
Change `controllableJoints` array of strings → filtered `Joint.allCases`
Change `findBone(named:)` to accept `Joint`
Update `cacheBoneNodes()` to use `Joint` keys

- [ ] **Step 7: Explicitly migrate `controllableJoints`**

`CheerCOMSceneManager.swift` declares `controllableJoints` as a `[String]` array of 20 joint names. This will NOT trigger a compiler error since `[String]` still compiles. Explicitly replace it:

```swift
// Before:
let controllableJoints = ["mixamorig_Hips", "mixamorig_Spine", ...]

// After:
let controllableJoints: [Joint] = [
    .hips, .spine, .spine1, .spine2, .neck, .head,
    .rightShoulder, .rightArm, .rightForeArm, .rightHand,
    .leftShoulder, .leftArm, .leftForeArm, .leftHand,
    .rightUpLeg, .rightLeg, .rightFoot,
    .leftUpLeg, .leftLeg, .leftFoot,
]
```

Also grep for `controllableJoints` in other files to catch any secondary references:

```bash
grep -r "controllableJoints" /Users/ianrichardson/Projects/CheerCOM/ --include="*.swift"
```

- [ ] **Step 8: Update all remaining string references**

Build in Xcode. The compiler will flag every remaining `"mixamorig_..."` string used where `Joint` is now expected. Replace each with the corresponding `Joint` case. Use `joint.rawValue` where a string is still needed (e.g., `childNode(withName: joint.rawValue, recursively: true)`).

- [ ] **Step 9: Build and test in Xcode**

Build → Run on simulator. Verify:
- Character loads and displays
- Pose presets apply correctly
- COM indicator appears and tracks
- Joint manipulation works
- Saved poses load/save

- [ ] **Step 10: Commit CheerCOM changes**

```bash
cd /Users/ianrichardson/Projects/CheerCOM
git add -A
git commit -m "refactor: adopt ModelRigKit, remove ~1100 lines of extracted code"
git push origin main
```
