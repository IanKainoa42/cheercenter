# ModelRigKit — Design Spec

**Date:** 2026-03-24
**Status:** Approved
**Package location:** `/Users/ianrichardson/Projects/ModelRigKit/`

## Purpose

Extract CheerCOM's 3D biomechanics engine and pose system into a reusable Swift package. Enables any cheer app to work with humanoid rig poses, center-of-mass calculations, and joint constraints without duplicating CheerCOM internals.

**Net deletion from CheerCOM:** ~1,100 lines replaced by `import ModelRigKit`.

## Package Structure

```
ModelRigKit/
├── Package.swift                     # iOS 15+, depends on SceneKit
├── Sources/ModelRigKit/
│   ├── Core/
│   │   ├── Joint.swift               # 24-case enum replacing magic strings
│   │   ├── Vector3Extensions.swift   # SCNVector3 +, -, * operators
│   │   └── AngleConversions.swift    # Float.degToRad extension
│   ├── Biomechanics/
│   │   ├── COMCalculator.swift       # 17-segment COM engine
│   │   ├── BodyPreset.swift          # averageNeutral, athleticFemale, athleticMale
│   │   ├── SegmentData.swift         # segment definitions (mass %, COM %)
│   │   └── CalculationResult.swift   # SegmentResult, CalculationResult
│   └── Poses/
│       ├── PoseDefinition.swift      # PoseDefinition struct
│       ├── PoseType.swift            # 34-case enum + PoseCategory
│       ├── PosePresets.swift         # Joint angle data for all 48 poses
│       ├── JointLimits.swift         # Euler angle constraints per joint
│       └── SavedPose.swift           # Codable pose serialization
└── Tests/ModelRigKitTests/
    ├── JointTests.swift
    ├── COMCalculatorTests.swift
    ├── PosePresetsTests.swift
    └── JointLimitsTests.swift
```

## Key Design Decisions

### 1. Single package, internal separation (not two packages)
Biomechanics and Poses are closely related (poses feed into COM calculations). One package avoids circular dependency risk and simplifies consumer imports.

### 2. SceneKit dependency — use SCNVector3 directly
All consumers are Apple-platform apps. No custom Vector3 type — uses SceneKit's `SCNVector3` throughout. Avoids conversion overhead and keeps the API familiar.

### 3. Type-safe Joint enum replacing magic strings
Eliminates ~200+ occurrences of `"mixamorig_RightArm"` string literals across CheerCOM.

```swift
public enum Joint: String, CaseIterable, Sendable {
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

`Joint.rawValue` returns the Mixamo string for SceneKit lookups. Consumer code: `Joint.rightArm.rawValue` → `"mixamorig_RightArm"`.

## API Surface — What Changes

| Before (CheerCOM) | After (ModelRigKit) |
|---|---|
| `jointAngles: [String: SCNVector3]` | `jointAngles: [Joint: SCNVector3]` |
| `JointLimits.limits["mixamorig_RightLeg"]` | `JointLimits.limit(for: .rightLeg)` |
| `COMCalculator.bind(jointNodes: [String: SCNNode])` | `COMCalculator.bind(jointNodes: [Joint: SCNNode])` |
| Free `deg()` function | `Float.degToRad` extension |
| `PosePresets.shared.all` unchanged | Same API, typed keys |

## Source Files Extracted from CheerCOM

| CheerCOM file | Lines | Extraction |
|---|---|---|
| `COMCalculator.swift` | 271 | Split → `Biomechanics/COMCalculator.swift` (logic), `Biomechanics/SegmentData.swift` (17-segment constants), `Biomechanics/CalculationResult.swift` (result types), `Biomechanics/BodyPreset.swift` (presets) |
| `SharedTypes.swift` | 179 | Partial — `PoseType`, `PoseCategory`, `JointAxis` extracted to `Poses/`; `TransformMode`, `RotationDirection` stay in CheerCOM |
| `JointLimits.swift` | 66 | Full → `Poses/JointLimits.swift` |
| `PosePresets.swift` | 600 | Full → `Poses/PosePresets.swift` |

**Total extracted:** ~1,100 lines

**Note:** `SegmentData.swift` is not a 1:1 extraction — the 17-segment anthropometric constants are currently inline in `COMCalculator.swift`'s `segments` array and are factored out into their own file.

## What Stays in CheerCOM

These are app-specific and NOT extracted:

- **VisualizationsManager** — SceneKit scene node rendering (COM trail, gravity line, stability polygon)
- **CheerCOMSceneManager** — Scene setup, character loading, lighting, bone caching
- **CameraManager** — 5 fixed camera positions with transitions
- **PoseStorageManager** — UserDefaults persistence (but `SavedPose` struct IS extracted)
- **SceneViewController** — UIKit view controller
- **TransformMode / TransformDirection / RotationDirection** — UI interaction enums
- **CoMValidationHarness** — Debug/testing harness
- **All CheerUI** — SwiftUI views

## Biomechanics Data (Anthropometric Constants)

From Winter (2009) and de Leva (1996). 17 segments with mass percentages and center-of-mass ratios:

| Segment | Proximal Joint | Distal Joint | Mass % | COM % |
|---|---|---|---|---|
| Pelvis | Hips | Spine | 14.6 | 0.50 |
| Abdomen Lower | Spine | Spine1 | 8.55 | 0.50 |
| Abdomen Upper | Spine1 | Spine2 | 8.55 | 0.50 |
| Thorax | Spine2 | Neck | 18.0 | 0.50 |
| Head | Neck | Head | 8.1 | 0.50 |
| R Upper Arm | RightArm | RightForeArm | 2.8 | 0.44 |
| R Forearm | RightForeArm | RightHand | 1.6 | 0.43 |
| R Hand | RightHand | RightHandMiddle1 | 0.6 | 0.50 |
| L Upper Arm | LeftArm | LeftForeArm | 2.8 | 0.44 |
| L Forearm | LeftForeArm | LeftHand | 1.6 | 0.43 |
| L Hand | LeftHand | LeftHandMiddle1 | 0.6 | 0.50 |
| R Thigh | RightUpLeg | RightLeg | 10.0 | 0.43 |
| R Shank | RightLeg | RightFoot | 4.65 | 0.43 |
| R Foot | RightFoot | RightToeBase | 1.45 | 0.50 |
| L Thigh | LeftUpLeg | LeftLeg | 10.0 | 0.43 |
| L Shank | LeftLeg | LeftFoot | 4.65 | 0.43 |
| L Foot | LeftFoot | LeftToeBase | 1.45 | 0.50 |

**Note:** Trunk is subdivided into 4 segments (Pelvis + Abdomen Lower + Abdomen Upper + Thorax = 49.7%) matching the actual COMCalculator source. COM ratios are rounded to 2 decimal places as used in the source code.

## Joint Limits (17 Constrained Joints)

Euler angle constraints per joint, extracted from CheerCOM's `JointLimits.swift`. Values in degrees:

| Joint | Min X | Max X | Min Y | Max Y | Min Z | Max Z |
|---|---|---|---|---|---|---|
| `.rightLeg` | -160 | 0 | -360 | 360 | -360 | 360 |
| `.leftLeg` | -160 | 0 | -360 | 360 | -360 | 360 |
| `.rightForeArm` | -360 | 360 | -360 | 360 | 0 | 160 |
| `.leftForeArm` | -360 | 360 | -360 | 360 | -160 | 0 |
| `.rightArm` | -180 | 90 | -90 | 90 | -180 | 0 |
| `.leftArm` | -180 | 90 | -90 | 90 | 0 | 180 |
| `.spine` | -45 | 45 | -45 | 45 | -45 | 45 |
| `.spine1` | -45 | 45 | -45 | 45 | -45 | 45 |
| `.spine2` | -45 | 45 | -45 | 45 | -45 | 45 |
| `.neck` | -60 | 60 | -80 | 80 | -45 | 45 |
| `.head` | -60 | 60 | -80 | 80 | -45 | 45 |
| `.rightUpLeg` | -180 | 90 | -90 | 90 | -180 | 180 |
| `.leftUpLeg` | -180 | 90 | -90 | 90 | -180 | 180 |
| `.rightHand` | -90 | 90 | -45 | 45 | -45 | 45 |
| `.leftHand` | -90 | 90 | -45 | 45 | -45 | 45 |
| `.rightFoot` | -45 | 45 | -30 | 30 | -30 | 30 |
| `.leftFoot` | -45 | 45 | -30 | 30 | -30 | 30 |

**Note:** `rightShoulder`, `leftShoulder`, `hips`, toe, and finger joints are NOT constrained — they appear in the Joint enum for COM calculation and pose definition but have no angle limits.

## Pose Presets (34 Total)

These are the poses currently defined in CheerCOM's `PosePresets.swift`:

**Full Body (17):** T-Pose, High V, Low V, Touchdown, Bow & Arrow, Liberty, Scale, Arabesque, Bridge, Backbend, Standing Split, Prep Position, Squat, Pike, Layout, Side Lean, Lunge

**Arms Only (8):** High V Arms, Low V Arms, T Arms, Touchdown Arms, Bow & Arrow Arms, Daggers, Broken T, Half High V / Half T

**Legs Only (9):** Standing, Liberty (Right), Liberty (Left), Scale (Right), Scale (Left), Arabesque Legs, Straddle, Pike, Squat

## Migration Path for CheerCOM

1. Add ModelRigKit as local SPM dependency
2. Replace imports: `import ModelRigKit`
3. Update all `[String: SCNVector3]` dictionaries to `[Joint: SCNVector3]`
4. Update `CheerCOMSceneManager.cachedBoneNodes` to `[Joint: SCNNode]`
5. Replace string literals in `controllableJoints` array with `Joint.allCases` (or subset)
6. Remove fully-extracted source files from CheerCOM (`COMCalculator.swift`, `JointLimits.swift`, `PosePresets.swift`). **Do not delete `SharedTypes.swift`** — remove only the extracted types (`PoseType`, `PoseCategory`, `JointAxis`) and keep `TransformMode`, `RotationDirection`, `TransformDirection` in place

## Future Consumers

- **CheerCenter** — pose overlay for tumbler visualization (after ModelRigKit ships)
- **FormationFlow** — potential pose thumbnails in formation editor
- **Stunt group solving** — PARKED feature using COM calculator for flyer stability analysis (depends on this package shipping first)
