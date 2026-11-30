import Foundation
import Testing
@testable import OpenSpatial

// MARK: - Reference implementations (the previous array-based code)

private func referenceSheared(_ rect: Rect3D, _ shear: AxisWithFactors) -> Rect3D {
    let corners = rect.cornerPoints
    func shearPoint(_ p: Point3D) -> Point3D {
        switch shear {
        case .xAxis(let ky, let kz):
            return Point3D(x: p.x + ky * p.y + kz * p.z, y: p.y, z: p.z)
        case .yAxis(let kx, let kz):
            return Point3D(x: p.x, y: p.y + kx * p.x + kz * p.z, z: p.z)
        case .zAxis(let kx, let ky):
            return Point3D(x: p.x, y: p.y, z: p.z + kx * p.x + ky * p.y)
        }
    }
    let sheared = corners.map(shearPoint)
    let minX = sheared.min(by: { $0.x < $1.x })!.x
    let minY = sheared.min(by: { $0.y < $1.y })!.y
    let minZ = sheared.min(by: { $0.z < $1.z })!.z
    let maxX = sheared.max(by: { $0.x < $1.x })!.x
    let maxY = sheared.max(by: { $0.y < $1.y })!.y
    let maxZ = sheared.max(by: { $0.z < $1.z })!.z
    return Rect3D(
        origin: Point3D(x: minX, y: minY, z: minZ),
        size: Size3D(width: maxX - minX, height: maxY - minY, depth: maxZ - minZ)
    )
}

private func referenceDecomposeSRT(_ m: [[Double]]) -> (position: Point3D, rotation: Rotation3D, scale: Double)? {
    guard m.count == 4 && m.allSatisfy({ $0.count == 4 }) else { return nil }

    let col0 = Vector3D(x: m[0][0], y: m[0][1], z: m[0][2])
    let col1 = Vector3D(x: m[1][0], y: m[1][1], z: m[1][2])
    let col2 = Vector3D(x: m[2][0], y: m[2][1], z: m[2][2])

    let sx = col0.length
    let sy = col1.length
    let sz = col2.length

    let tolerance = Foundation.sqrt(.ulpOfOne)
    guard abs(sx - sy) <= tolerance && abs(sy - sz) <= tolerance else { return nil }

    let scale = (sx + sy + sz) / 3.0
    guard scale > 0 else { return nil }

    let invScale = 1.0 / scale
    let rotMatrix = [
        [col0.x * invScale, col0.y * invScale, col0.z * invScale, 0.0],
        [col1.x * invScale, col1.y * invScale, col1.z * invScale, 0.0],
        [col2.x * invScale, col2.y * invScale, col2.z * invScale, 0.0],
        [0.0, 0.0, 0.0, 1.0],
    ]

    let trace = rotMatrix[0][0] + rotMatrix[1][1] + rotMatrix[2][2]
    let q: Quaternion3D
    if trace > 0 {
        let s = 0.5 / Foundation.sqrt(trace + 1.0)
        q = Quaternion3D(
            x: (rotMatrix[1][2] - rotMatrix[2][1]) * s,
            y: (rotMatrix[2][0] - rotMatrix[0][2]) * s,
            z: (rotMatrix[0][1] - rotMatrix[1][0]) * s,
            w: 0.25 / s
        )
    } else if rotMatrix[0][0] > rotMatrix[1][1] && rotMatrix[0][0] > rotMatrix[2][2] {
        let s = 2.0 * Foundation.sqrt(1.0 + rotMatrix[0][0] - rotMatrix[1][1] - rotMatrix[2][2])
        q = Quaternion3D(
            x: 0.25 * s,
            y: (rotMatrix[0][1] + rotMatrix[1][0]) / s,
            z: (rotMatrix[2][0] + rotMatrix[0][2]) / s,
            w: (rotMatrix[1][2] - rotMatrix[2][1]) / s
        )
    } else if rotMatrix[1][1] > rotMatrix[2][2] {
        let s = 2.0 * Foundation.sqrt(1.0 + rotMatrix[1][1] - rotMatrix[0][0] - rotMatrix[2][2])
        q = Quaternion3D(
            x: (rotMatrix[0][1] + rotMatrix[1][0]) / s,
            y: 0.25 * s,
            z: (rotMatrix[1][2] + rotMatrix[2][1]) / s,
            w: (rotMatrix[2][0] - rotMatrix[0][2]) / s
        )
    } else {
        let s = 2.0 * Foundation.sqrt(1.0 + rotMatrix[2][2] - rotMatrix[0][0] - rotMatrix[1][1])
        q = Quaternion3D(
            x: (rotMatrix[2][0] + rotMatrix[0][2]) / s,
            y: (rotMatrix[1][2] + rotMatrix[2][1]) / s,
            z: 0.25 * s,
            w: (rotMatrix[0][1] - rotMatrix[1][0]) / s
        )
    }

    let position = Point3D(x: m[3][0], y: m[3][1], z: m[3][2])
    return (position, Rotation3D(quaternion: q), scale)
}

// MARK: - Sample data

private let sampleRects: [Rect3D] = [
    Rect3D(origin: Point3D(x: 1, y: 2, z: 3), size: Size3D(width: 4, height: 5, depth: 6)),
    Rect3D(origin: Point3D(x: 0, y: 10, z: 0), size: Size3D(width: 4, height: 6, depth: 0)),
    Rect3D(origin: Point3D(x: 5, y: 5, z: 5), size: Size3D(width: -2, height: 3, depth: -1)),
    Rect3D(origin: Point3D(x: -3.5, y: 0.25, z: 8), size: Size3D(width: 0.5, height: 0, depth: 2)),
    Rect3D.zero,
]

private func sampleShears() -> [AxisWithFactors] {
    [
    .xAxis(yShearFactor: 0.5, zShearFactor: -1),
    .yAxis(xShearFactor: 2, zShearFactor: -0.5),
    .zAxis(xShearFactor: 1.5, yShearFactor: 0.25),
    .xAxis(yShearFactor: 0, zShearFactor: 0),
    ]
}

private func sampleTransforms(translation: Vector3D = Vector3D(x: 3, y: -4, z: 5)) -> [AffineTransform3D] {
    var transforms: [AffineTransform3D] = []
    for (degrees, axis, scale) in [
        (0.0, RotationAxis3D.z, 1.0),
        (30.0, RotationAxis3D.z, 2.0),
        (90.0, RotationAxis3D.x, 0.5),
        (180.0, RotationAxis3D.x, 3.0),
        (180.0, RotationAxis3D.y, 1.0),
        (180.0, RotationAxis3D.z, 4.0),
        (123.0, RotationAxis3D(x: 1, y: 2, z: 3), 1.25),
    ] {
        let rotation = AffineTransform3D(rotation: Rotation3D(angle: .degrees(degrees), axis: axis))
        let uniform = AffineTransform3D(scale: Size3D(width: scale, height: scale, depth: scale))
        let move = AffineTransform3D(translation: translation)
        transforms.append(uniform * rotation * move)
    }
    transforms.append(AffineTransform3D(scale: Size3D(width: 1, height: 2, depth: 3)))
    transforms.append(AffineTransform3D(scale: Size3D(width: 0, height: 0, depth: 0)))
    return transforms
}

// MARK: - Tests

struct AllocationFreePathsTests {

    @Test func shearedRectMatchesTheCornerBasedReference() {
        for rect in sampleRects {
            for shear in sampleShears() {
                #expect(rect.sheared(shear) == referenceSheared(rect, shear))
            }
        }
    }

    @Test func scaledPoseFromTransformMatchesTheMatrixInitializer() {
        for transform in sampleTransforms() {
            let viaTransform = ScaledPose3D(transform: transform)
            let viaMatrix = ScaledPose3D(transform.matrix)
            #expect(viaTransform == viaMatrix)

            let viaProjective = ScaledPose3D(transform: ProjectiveTransform3D(transform))
            #expect(viaProjective == viaMatrix)
        }
    }

    @Test func scaledPoseDecompositionMatchesTheReference() {
        for transform in sampleTransforms() {
            let matrix = transform.matrix
            let expected = referenceDecomposeSRT(matrix)
            let actual = ScaledPose3D(matrix)
            #expect((actual == nil) == (expected == nil))
            if let actual, let expected {
                #expect(actual.position == expected.position)
                #expect(actual.rotation == expected.rotation)
                #expect(actual.scale == expected.scale)
            }
        }
    }

    @Test func scaledPoseRejectsMatricesThatAreNotFourByFour() {
        #expect(ScaledPose3D([[1, 0, 0], [0, 1, 0], [0, 0, 1]] as [[Double]]) == nil)
        #expect(ScaledPose3D([] as [[Double]]) == nil)
    }

    @Test func rotationApplyingAffineProjectiveMatchesTheReference() {
        let rotation = Rotation3D(angle: .degrees(25), axis: RotationAxis3D(x: 0, y: 1, z: 1))
        for transform in sampleTransforms(translation: .zero) {
            let projective = ProjectiveTransform3D(transform)
            #expect(projective.isAffine)
            let expected = Rotation3D(
                quaternion: AffineTransform3D(matrix: projective.matrix).rotation.quaternion * rotation.quaternion
            )
            #expect(rotation.applying(projective) == expected)
        }
    }

    @Test func rotationApplyingNonAffineProjectiveReturnsSelf() {
        let rotation = Rotation3D(angle: .degrees(25), axis: .z)
        let perspective = ProjectiveTransform3D(matrix: [
            [1, 0, 0, 0],
            [0, 1, 0, 0],
            [0, 0, 1, 0.5],
            [0, 0, 0, 1],
        ])
        #expect(rotation.applying(perspective) == rotation)
    }
}
