import Foundation
import Testing
@testable import OpenSpatial

private func close(_ a: Vector3D, _ b: Vector3D, _ tolerance: Double = 1e-9) -> Bool {
    a.isApproximatelyEqual(to: b, tolerance: tolerance)
}

private let probeVectors: [Vector3D] = [
    Vector3D(x: 1, y: 0, z: 0), Vector3D(x: 0, y: 1, z: 0), Vector3D(x: 0, y: 0, z: 1),
    Vector3D(x: 1, y: 2, z: 3), Vector3D(x: -2.5, y: 0.75, z: 4),
]

// MARK: - Decoding untrusted input

struct DecodingRobustnessTests {

    private func decode<T: Decodable>(_ type: T.Type, _ json: String) throws -> T {
        try JSONDecoder().decode(type, from: Data(json.utf8))
    }

    @Test func malformedAffineMatricesThrowInsteadOfCrashing() {
        for json in ["[]", "[[1,0],[0,1]]", "[[1,0,0,0],[0,1,0,0],[0,0,1,0]]", "[[1,0,0,0],[0,1,0,0],[0,0,1,0],[0,0,0]]", "[[1,0,0,0,0],[0,1,0,0,0],[0,0,1,0,0],[0,0,0,1,0]]"] {
            #expect(throws: DecodingError.self) { try decode(AffineTransform3D.self, json) }
            #expect(throws: DecodingError.self) { try decode(ProjectiveTransform3D.self, json) }
        }
    }

    @Test func wellFormedMatricesRoundTrip() throws {
        let affine = AffineTransform3D(rotation: Rotation3D(angle: .degrees(20), axis: .y))
            * AffineTransform3D(translation: Vector3D(x: 1, y: 2, z: 3))
        let data = try JSONEncoder().encode(affine)
        #expect(try JSONDecoder().decode(AffineTransform3D.self, from: data) == affine)

        let projective = ProjectiveTransform3D(affine)
        let projectiveData = try JSONEncoder().encode(projective)
        #expect(try JSONDecoder().decode(ProjectiveTransform3D.self, from: projectiveData) == projective)
    }

    @Test func shearFactorsRoundTrip() throws {
        let shears: [AxisWithFactors] = [
            .xAxis(yShearFactor: 1, zShearFactor: 2), .yAxis(xShearFactor: 3, zShearFactor: 4),
            .zAxis(xShearFactor: 5, yShearFactor: 6),
        ]
        for shear in shears {
            let data = try JSONEncoder().encode(shear)
            #expect(try JSONDecoder().decode(AxisWithFactors.self, from: data) == shear)
        }
        #expect(Set(shears).count == 3)
    }
}

// MARK: - Errors

private struct ScaledSpace: CoordinateSpace3D {
    typealias AncestorCoordinateSpace = WorldReferenceCoordinateSpace
    let ancestorSpace: WorldReferenceCoordinateSpace? = WorldReferenceCoordinateSpace()
    let factor: Double

    func ancestorFromSpaceTransform() throws -> ProjectiveTransform3D {
        ProjectiveTransform3D(AffineTransform3D(scale: Size3D(width: factor, height: factor, depth: factor)))
    }
}

struct ErrorTests {

    @Test func outOfRangeIndexThrowsTheNamedError() {
        #expect(throws: OpenSpatial.Error.outOfRange) { try Point3D()[3] }
        #expect(throws: OpenSpatial.Error.outOfRange) { try Size3D()[-1] }
        #expect(throws: OpenSpatial.Error.outOfRange) { try Vector3D()[3] }
        #expect(throws: OpenSpatial.Error.outOfRange) { try Quaternion3D()[4] }
    }

    @Test func everyErrorHasItsOwnMessage() {
        let messages = [OpenSpatial.Error.outOfRange, .noAncestorSpace, .nonInvertibleTransform].map(\.localizedDescription)
        #expect(Set(messages).count == 3)
        #expect(messages.allSatisfy { $0.isEmpty == false })
        #expect(OpenSpatial.Error.noAncestorSpace.description.contains("index") == false)
    }

    @Test func singularSpaceThrowsNonInvertibleTransform() {
        let flat = ScaledSpace(factor: 0)
        let normal = ScaledSpace(factor: 2)
        #expect(throws: OpenSpatial.Error.nonInvertibleTransform) { try flat.transform(from: normal) }
        #expect(throws: OpenSpatial.Error.nonInvertibleTransform) { try flat.convert(value: Point3D.zero, from: normal) }
    }

    @Test func worldReferenceHasNoAncestorTransform() {
        #expect(throws: OpenSpatial.Error.noAncestorSpace) { try WorldReferenceCoordinateSpace().ancestorFromSpaceTransform() }
    }
}

// MARK: - Euler angles at gimbal lock and for ZXY

struct EulerRobustnessTests {

    private func sameRotation(_ a: Quaternion3D, _ b: Quaternion3D) -> Bool {
        probeVectors.allSatisfy { close(a.act($0), b.act($0)) }
    }

    @Test func gimbalLockRoundTripsForXYZ() {
        for sign in [1.0, -1.0] {
            for (a, c) in [(0.4, 0.9), (-1.2, 0.3), (0.0, 0.0)] {
                let angles = EulerAngles(x: .radians(a), y: .radians(sign * Double.pi / 2), z: .radians(c), order: .xyz)
                let q = Quaternion3D(angles)
                let back = q.eulerAngles(order: .xyz)
                #expect(back.y.radians.isNaN == false)
                #expect(sameRotation(Quaternion3D(back), q))
            }
        }
    }

    @Test func gimbalLockRoundTripsForZXY() {
        for sign in [1.0, -1.0] {
            for (b, c) in [(0.4, 0.9), (-1.2, 0.3), (0.0, 0.0)] {
                let angles = EulerAngles(x: .radians(sign * Double.pi / 2), y: .radians(b), z: .radians(c), order: .zxy)
                let q = Quaternion3D(angles)
                let back = q.eulerAngles(order: .zxy)
                #expect(back.x.radians.isNaN == false)
                #expect(sameRotation(Quaternion3D(back), q))
            }
        }
    }

    @Test func generalRoundTripForZXY() {
        for (a, b, c) in [(0.3, 0.2, -0.5), (1.0, -0.7, 0.4), (-0.9, 1.2, 2.0), (0.2, 2.5, -2.9)] {
            let angles = EulerAngles(x: .radians(a), y: .radians(b), z: .radians(c), order: .zxy)
            let q = Quaternion3D(angles)
            let back = q.eulerAngles(order: .zxy)
            #expect(sameRotation(Quaternion3D(back), q))
            #expect(back.order == .zxy)
        }
    }

    @Test func eulerAnglesPropertyIsTheXYZOrder() {
        let q = Quaternion3D(angle: .degrees(50), axis: Vector3D(x: 1, y: 2, z: 3))
        #expect(q.eulerAngles.order == .xyz)
        #expect(q.eulerAngles == q.eulerAngles(order: .xyz))
    }

    @Test func angleOrderIsUsedWhenNoOrderIsPassed() {
        let angles = EulerAngles(x: .radians(0.3), y: .radians(0.2), z: .radians(-0.5), order: .zxy)
        #expect(Quaternion3D(angles) == Quaternion3D(angles, order: .zxy))
        #expect(Quaternion3D(angles) != Quaternion3D(angles, order: .xyz))
    }
}

// MARK: - Decomposition and rotations

struct DecompositionRobustnessTests {

    @Test func reflectionsDecomposeIntoANegativeScaleAndAProperRotation() {
        let rotation = Rotation3D(angle: .degrees(30), axis: RotationAxis3D(x: 1, y: 1, z: 0))
        let scale = Size3D(width: -2, height: 3, depth: 4)
        let transform = AffineTransform3D(rotation: rotation, scale: scale, translation: Vector3D(x: 1, y: 2, z: 3))
        #expect(transform.scale.width < 0)
        #expect(abs(abs(transform.scale.width) - 2) < 1e-9)
        for v in probeVectors {
            #expect(close(transform.rotation.act(v), rotation.act(v)))
        }
        let rebuilt = AffineTransform3D(rotation: transform.rotation, scale: transform.scale, translation: transform.translation)
        for i in 0..<4 {
            for j in 0..<4 {
                #expect(abs(rebuilt[i, j] - transform[i, j]) < 1e-9)
            }
        }
    }

    @Test func scaledPoseRejectsReflectionsAndShears() {
        let reflection = AffineTransform3D(scale: Size3D(width: -1, height: 1, depth: 1))
        #expect(ScaledPose3D(transform: reflection) == nil)
        var shear = AffineTransform3D()
        shear[0, 1] = 0.5
        #expect(ScaledPose3D(transform: shear) == nil)
    }

    @Test func scaledPoseAcceptsRotationsWithPositiveUniformScale() {
        let transform = AffineTransform3D(rotation: Rotation3D(angle: .degrees(75), axis: .y), scale: Size3D(width: 2, height: 2, depth: 2), translation: Vector3D(x: 1, y: 2, z: 3))
        #expect(ScaledPose3D(transform: transform) != nil)
    }

    @Test func tinyRotationAnglesAreNotLost() {
        let rotation = Rotation3D(angle: .radians(1e-9), axis: .x)
        #expect(abs(rotation.angle.radians - 1e-9) < 1e-15)
        #expect(close(Vector3D(x: rotation.axis.x, y: rotation.axis.y, z: rotation.axis.z), Vector3D(x: 1, y: 0, z: 0)))
    }

    @Test func nearOppositeVectorsStillRotateOntoEachOther() {
        let from = Vector3D(x: 1, y: 0, z: 0)
        let to = Vector3D(x: -1, y: 1e-7, z: 0)
        let q = Quaternion3D(from: from, to: to)
        #expect(close(q.act(from), to.normalized, 1e-6))
    }

    @Test func reflectedUsesTheDirectionOfTheNormal() {
        let v = Vector3D(x: 1, y: -1, z: 0)
        #expect(close(v.reflected(Vector3D(x: 0, y: 5, z: 0)), Vector3D(x: 1, y: 1, z: 0)))
        #expect(v.reflected(.zero) == v)
    }

    @Test func affineOperatorMatchesApplying() {
        let transform = AffineTransform3D(rotation: Rotation3D(angle: .degrees(41), axis: .z))
            * AffineTransform3D(translation: Vector3D(x: 3, y: 4, z: 5))
        let p = Point3D(x: 1, y: 2, z: 3)
        #expect(transform * p == p.applying(transform))
    }

    @Test func rotationInverseIsTheConjugate() {
        let rotation = Rotation3D(angle: .degrees(100), axis: RotationAxis3D(x: 1, y: 2, z: 3))
        for v in probeVectors {
            #expect(close(rotation.inverse.act(rotation.act(v)), v))
        }
        #expect(abs(rotation.inverse.quaternion.length - 1) < 1e-12)
    }
}

// MARK: - Degenerate rays and rectangles

struct DegenerateInputTests {

    @Test func zeroDirectionRayIsAPointTest() {
        let rect = Rect3D(origin: Point3D(x: 0, y: 0, z: 0), size: Size3D(width: 2, height: 2, depth: 2))
        var inside = Ray3D()
        inside.origin = Point3D(x: 1, y: 1, z: 1)
        var outside = Ray3D()
        outside.origin = Point3D(x: 5, y: 1, z: 1)
        #expect(inside.intersects(rect))
        #expect(outside.intersects(rect) == false)
    }

    @Test func nullRectangleIsNeverHit() {
        let ray = Ray3D(origin: .zero, direction: Vector3D(x: 1, y: 0, z: 0))
        #expect(ray.intersects(.null) == false)
    }

    @Test func rectangleWithNegativeSizeIsHitLikeItsStandardizedForm() {
        let negative = Rect3D(origin: Point3D(x: 2, y: 2, z: 2), size: Size3D(width: -2, height: -2, depth: -2))
        let ray = Ray3D(origin: Point3D(x: -1, y: 1, z: 1), direction: Vector3D(x: 1, y: 0, z: 0))
        #expect(ray.intersects(negative))
        #expect(ray.intersects(negative.standardized))
    }

    @Test func integralOfANegativeSizeRectangleIsNormalized() {
        let negative = Rect3D(origin: Point3D(x: 2.5, y: 2.5, z: 0), size: Size3D(width: -1.2, height: -1.2, depth: 0))
        let integral = negative.integral
        #expect(integral.min == Point3D(x: 1, y: 1, z: 0))
        #expect(integral.max == Point3D(x: 3, y: 3, z: 0))
        #expect(integral.size.width >= 0)
    }

    @Test func scalingARectangleByANegativeFactorKeepsItsExtent() {
        let rect = Rect3D(origin: Point3D(x: 1, y: 1, z: 0), size: Size3D(width: 2, height: 2, depth: 0))
        let mirrored = rect.scaled(by: Size3D(width: -1, height: 1, depth: 1))
        #expect(mirrored.min.x == -3)
        #expect(mirrored.max.x == -1)
        #expect(mirrored.contains(point: Point3D(x: -2, y: 2, z: 0)))
    }
}
