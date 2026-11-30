import Foundation
import Testing
@testable import OpenSpatial

// MARK: - Independent references (column-vector 3x3 rotation matrices)

private typealias Matrix3 = [[Double]]

private func rotationX(_ a: Double) -> Matrix3 {
    [[1, 0, 0], [0, cos(a), -sin(a)], [0, sin(a), cos(a)]]
}

private func rotationY(_ a: Double) -> Matrix3 {
    [[cos(a), 0, sin(a)], [0, 1, 0], [-sin(a), 0, cos(a)]]
}

private func rotationZ(_ a: Double) -> Matrix3 {
    [[cos(a), -sin(a), 0], [sin(a), cos(a), 0], [0, 0, 1]]
}

private func multiply(_ a: Matrix3, _ b: Matrix3) -> Matrix3 {
    (0..<3).map { r in (0..<3).map { c in (0..<3).reduce(0.0) { $0 + a[r][$1] * b[$1][c] } } }
}

private func apply(_ m: Matrix3, to v: Vector3D) -> Vector3D {
    Vector3D(
        x: m[0][0] * v.x + m[0][1] * v.y + m[0][2] * v.z,
        y: m[1][0] * v.x + m[1][1] * v.y + m[1][2] * v.z,
        z: m[2][0] * v.x + m[2][1] * v.y + m[2][2] * v.z
    )
}

private func rodrigues(_ v: Vector3D, axis: Vector3D, angle: Double) -> Vector3D {
    let k = axis.normalized
    let c = cos(angle)
    let s = sin(angle)
    let kv = k.cross(v)
    let kd = k.dot(v)
    return Vector3D(
        x: v.x * c + kv.x * s + k.x * kd * (1 - c),
        y: v.y * c + kv.y * s + k.y * kd * (1 - c),
        z: v.z * c + kv.z * s + k.z * kd * (1 - c)
    )
}

private func close(_ a: Vector3D, _ b: Vector3D, _ tolerance: Double = 1e-9) -> Bool {
    a.isApproximatelyEqual(to: b, tolerance: tolerance)
}

private func close(_ a: Point3D, _ b: Point3D, _ tolerance: Double = 1e-9) -> Bool {
    a.isApproximatelyEqual(to: b, tolerance: tolerance)
}

private let sampleVectors: [Vector3D] = [
    Vector3D(x: 1, y: 0, z: 0), Vector3D(x: 0, y: 1, z: 0), Vector3D(x: 0, y: 0, z: 1),
    Vector3D(x: 1, y: 2, z: 3), Vector3D(x: -2.5, y: 0.75, z: 4),
]

private let sampleAxes: [Vector3D] = [
    Vector3D(x: 1, y: 0, z: 0), Vector3D(x: 0, y: 1, z: 0), Vector3D(x: 0, y: 0, z: 1),
    Vector3D(x: 1, y: 1, z: 0), Vector3D(x: 1, y: -2, z: 3),
]

private let sampleAngles: [Double] = [0, 0.3, Double.pi / 2, 2.0, Double.pi, -1.1, 4.5]

// MARK: - Rotation conventions

struct RotationConventionTests {

    @Test func quaternionFromAngleAxisMatchesRodrigues() {
        for axis in sampleAxes {
            for angle in sampleAngles {
                let q = Quaternion3D(angle: .radians(angle), axis: axis)
                for v in sampleVectors {
                    #expect(close(q.act(v), rodrigues(v, axis: axis, angle: angle)))
                }
            }
        }
    }

    @Test func rotationAboutZMapsXToY() {
        let rotation = Rotation3D(angle: .degrees(90), axis: .z)
        #expect(close(rotation.act(Vector3D(x: 1, y: 0, z: 0)), Vector3D(x: 0, y: 1, z: 0)))
    }

    @Test func affineRotationMatrixMatchesTheQuaternion() {
        for axis in sampleAxes {
            for angle in sampleAngles {
                let rotation = Rotation3D(angle: .radians(angle), axis: RotationAxis3D(axis))
                let transform = AffineTransform3D(rotation: rotation)
                for v in sampleVectors {
                    let viaMatrix = Point3D(v).applying(transform)
                    let viaQuaternion = Point3D(rotation.act(v))
                    #expect(close(viaMatrix, viaQuaternion))
                }
            }
        }
    }

    @Test func pointRotationMatchesVectorRotation() {
        for axis in sampleAxes {
            for angle in sampleAngles {
                let q = Quaternion3D(angle: .radians(angle), axis: axis)
                for v in sampleVectors {
                    #expect(close(Point3D(v).rotated(by: q), Point3D(v.rotated(by: q))))
                }
            }
        }
    }

    @Test func pointRotationIgnoresTheLengthOfTheQuaternion() {
        let q = Quaternion3D(angle: .degrees(70), axis: Vector3D(x: 1, y: 1, z: 0))
        let scaled = Quaternion3D(x: q.x * 3, y: q.y * 3, z: q.z * 3, w: q.w * 3)
        let p = Point3D(x: 1, y: 2, z: 3)
        #expect(close(p.rotated(by: scaled), p.rotated(by: q)))
    }

    @Test func quaternionFromToMapsFromOntoTo() {
        let pairs: [(Vector3D, Vector3D)] = [
            (Vector3D(x: 1, y: 0, z: 0), Vector3D(x: 0, y: 1, z: 0)),
            (Vector3D(x: 1, y: 2, z: 3), Vector3D(x: -3, y: 0.5, z: 2)),
            (Vector3D(x: 0, y: 0, z: 1), Vector3D(x: 0, y: 0, z: -1)),
            (Vector3D(x: 1, y: 0, z: 0), Vector3D(x: -1, y: 0, z: 0)),
            (Vector3D(x: 0, y: 1, z: 0), Vector3D(x: 0, y: 1, z: 0)),
        ]
        for (from, to) in pairs {
            let q = Quaternion3D(from: from, to: to)
            #expect(close(q.act(from.normalized), to.normalized))
            #expect(abs(q.length - 1) < 1e-9)
        }
    }

    @Test func slerpEndpointsAndMidpoint() {
        let a = Quaternion3D(angle: .degrees(10), axis: Vector3D(x: 0, y: 0, z: 1))
        let b = Quaternion3D(angle: .degrees(110), axis: Vector3D(x: 0, y: 0, z: 1))
        let start = Quaternion3D.slerp(a, b, t: 0)
        let end = Quaternion3D.slerp(a, b, t: 1)
        let middle = Quaternion3D.slerp(a, b, t: 0.5)
        let x = Vector3D(x: 1, y: 0, z: 0)
        #expect(close(start.act(x), a.act(x)))
        #expect(close(end.act(x), b.act(x)))
        #expect(close(middle.act(x), Quaternion3D(angle: .degrees(60), axis: Vector3D(x: 0, y: 0, z: 1)).act(x)))
    }

    @Test func rotationAngleAndAxisReproduceTheRotation() {
        for axis in sampleAxes {
            for angle in [0.3, 2.0, 3.0, -1.1] {
                let rotation = Rotation3D(angle: .radians(angle), axis: RotationAxis3D(axis))
                let rebuilt = Rotation3D(angle: rotation.angle, axis: rotation.axis)
                for v in sampleVectors {
                    #expect(close(rebuilt.act(v), rotation.act(v)))
                }
            }
        }
    }
}

// MARK: - Euler angles

struct EulerConventionTests {

    private let samples: [(Double, Double, Double)] = [
        (0.3, 0.2, -0.5), (1.0, -0.7, 0.4), (-0.9, 1.2, 2.0), (0, 0, 0), (2.5, 0.1, -2.9),
    ]

    @Test func rotationXYZAppliesXThenYThenZ() {
        for (a, b, c) in samples {
            let expected = multiply(rotationZ(c), multiply(rotationY(b), rotationX(a)))
            let angles = EulerAngles(x: .radians(a), y: .radians(b), z: .radians(c), order: .xyz)
            let rotation = Rotation3D(eulerAngles: angles)
            for v in sampleVectors {
                #expect(close(rotation.act(v), apply(expected, to: v)))
            }
        }
    }

    @Test func rotationZXYAppliesZThenXThenY() {
        for (a, b, c) in samples {
            let expected = multiply(rotationY(b), multiply(rotationX(a), rotationZ(c)))
            let angles = EulerAngles(x: .radians(a), y: .radians(b), z: .radians(c), order: .zxy)
            let rotation = Rotation3D(eulerAngles: angles)
            for v in sampleVectors {
                #expect(close(rotation.act(v), apply(expected, to: v)))
            }
        }
    }

    @Test func quaternionEulerInitializerAgreesWithRotation() {
        for order in EulerAngles.Order.allCases {
            for (a, b, c) in samples {
                let angles = EulerAngles(x: .radians(a), y: .radians(b), z: .radians(c), order: order)
                let fromQuaternion = Quaternion3D(angles, order: order)
                let fromRotation = Rotation3D(eulerAngles: angles)
                for v in sampleVectors {
                    #expect(close(fromQuaternion.act(v), fromRotation.act(v)))
                }
            }
        }
    }

    @Test func eulerAnglesRoundTripForXYZ() {
        for (a, b, c) in samples where abs(b) < 1.5 {
            let angles = EulerAngles(x: .radians(a), y: .radians(b), z: .radians(c), order: .xyz)
            let q = Rotation3D(eulerAngles: angles).quaternion
            let back = q.eulerAngles
            let rebuilt = Rotation3D(eulerAngles: back)
            for v in sampleVectors {
                #expect(close(rebuilt.act(v), q.act(v)))
            }
        }
    }
}

// MARK: - Transforms and poses

struct TransformConventionTests {

    @Test func scaleRotateTranslateDecomposesBack() {
        let rotation = Rotation3D(angle: .degrees(37), axis: RotationAxis3D(x: 1, y: 2, z: -1))
        let scale = Size3D(width: 2, height: 3, depth: 0.5)
        let translation = Vector3D(x: 4, y: -5, z: 6)
        let transform = AffineTransform3D(rotation: rotation, scale: scale, translation: translation)
        #expect(transform.translation == translation)
        #expect(abs(transform.scale.width - 2) < 1e-9)
        #expect(abs(transform.scale.height - 3) < 1e-9)
        #expect(abs(transform.scale.depth - 0.5) < 1e-9)
        for v in sampleVectors {
            #expect(close(transform.rotation.act(v), rotation.act(v)))
        }
    }

    @Test func quaternionApplyingAffineTransformComposesWithTheTransformRotation() {
        let q = Quaternion3D(angle: .degrees(40), axis: Vector3D(x: 1, y: 0, z: 0))
        let transform = AffineTransform3D(rotation: Rotation3D(angle: .degrees(70), axis: .z))
        let result = q.applying(transform)
        let expected = transform.rotation.quaternion * q
        for v in sampleVectors {
            #expect(close(result.act(v), expected.act(v)))
        }
    }

    @Test func quaternionApplyingIdentityKeepsTheQuaternion() {
        let q = Quaternion3D(angle: .degrees(200), axis: Vector3D(x: 1, y: 2, z: 3))
        let result = q.applying(AffineTransform3D.identity)
        for v in sampleVectors {
            #expect(close(result.act(v), q.act(v)))
        }
    }

    @Test func poseAppliedToATransformBehavesLikeTheTransformAfterThePose() {
        let pose = Pose3D(
            position: Point3D(x: 1, y: 2, z: 3),
            rotation: Rotation3D(angle: .degrees(35), axis: RotationAxis3D(x: 0, y: 1, z: 1))
        )
        let transform = AffineTransform3D(rotation: Rotation3D(angle: .degrees(60), axis: .x))
            * AffineTransform3D(translation: Vector3D(x: -2, y: 5, z: 1))
        let moved = pose.applying(transform)
        #expect(close(moved.position, pose.position.applying(transform)))
        let probe = Vector3D(x: 0.3, y: -0.8, z: 1.4)
        let throughPose = Point3D(pose.rotation.act(probe)) + Vector3D(pose.position)
        let expected = throughPose.applying(transform)
        let actual = Point3D(moved.rotation.act(probe)) + Vector3D(moved.position)
        #expect(close(actual, expected))
    }

    @Test func rotationApplyingAProjectiveTransformComposesInTheSameOrder() {
        let rotation = Rotation3D(angle: .degrees(35), axis: RotationAxis3D(x: 0, y: 1, z: 1))
        let transform = AffineTransform3D(rotation: Rotation3D(angle: .degrees(60), axis: .x))
        let result = rotation.applying(ProjectiveTransform3D(transform))
        let expected = transform.rotation.quaternion * rotation.quaternion
        for v in sampleVectors {
            #expect(close(result.act(v), expected.act(v)))
        }
    }

    @Test func rotationApplyingATranslatedProjectiveTransformStillRotates() {
        let rotation = Rotation3D(angle: .degrees(35), axis: RotationAxis3D(x: 0, y: 1, z: 1))
        let transform = AffineTransform3D(rotation: Rotation3D(angle: .degrees(60), axis: .x))
            * AffineTransform3D(translation: Vector3D(x: 9, y: 8, z: 7))
        let result = rotation.applying(ProjectiveTransform3D(transform))
        #expect(result != rotation)
    }

    @Test func scaledPoseMatrixRoundTripsThroughTheTransform() throws {
        let pose = ScaledPose3D(
            position: Point3D(x: 1, y: -2, z: 3),
            rotation: Rotation3D(angle: .degrees(50), axis: RotationAxis3D(x: 1, y: 1, z: 0)),
            scale: 2.5
        )
        let transform = AffineTransform3D(matrix: pose.matrix)
        let back = try #require(ScaledPose3D(transform: transform))
        #expect(back.isApproximatelyEqual(to: pose, tolerance: 1e-9))
        for v in sampleVectors {
            let viaPose = Point3D(pose.rotation.act(v * pose.scale)) + Vector3D(pose.position)
            #expect(close(Point3D(v).applying(transform), viaPose))
        }
    }

    @Test func scaledPoseProductIsTheComposition() {
        let a = ScaledPose3D(
            position: Point3D(x: 1, y: 2, z: 3),
            rotation: Rotation3D(angle: .degrees(30), axis: .y), scale: 2
        )
        let b = ScaledPose3D(
            position: Point3D(x: -4, y: 0, z: 1),
            rotation: Rotation3D(angle: .degrees(75), axis: .x), scale: 0.5
        )
        let product = a * b
        for v in sampleVectors {
            let throughB = Point3D(b.rotation.act(v * b.scale)) + Vector3D(b.position)
            let throughBoth = Point3D(a.rotation.act(Vector3D(throughB) * a.scale)) + Vector3D(a.position)
            let direct = Point3D(product.rotation.act(v * product.scale)) + Vector3D(product.position)
            #expect(close(direct, throughBoth))
        }
    }

    @Test func scaledPoseInverseUndoesThePose() {
        let pose = ScaledPose3D(
            position: Point3D(x: 1, y: -2, z: 3),
            rotation: Rotation3D(angle: .degrees(50), axis: RotationAxis3D(x: 1, y: 1, z: 0)),
            scale: 2.5
        )
        let identity = pose * pose.inverse
        #expect(identity.isApproximatelyEqual(to: .identity, tolerance: 1e-9))
    }

    @Test func poseInverseUndoesThePose() {
        let pose = Pose3D(
            position: Point3D(x: 4, y: 5, z: -6),
            rotation: Rotation3D(angle: .degrees(80), axis: RotationAxis3D(x: 0, y: 1, z: 1))
        )
        let inverse = pose.inverse
        let p = Vector3D(x: 1, y: 2, z: 3)
        let there = Point3D(pose.rotation.act(p)) + Vector3D(pose.position)
        let back = Point3D(inverse.rotation.act(Vector3D(there))) + Vector3D(inverse.position)
        #expect(close(back, Point3D(p)))
    }
}

// MARK: - Look rotation

struct LookRotationTests {

    @Test func forwardIsMappedOntoTheForwardAxis() {
        let forwards: [Vector3D] = [
            Vector3D(x: 0, y: 0, z: 1), Vector3D(x: 1, y: 0, z: 0), Vector3D(x: -1, y: 2, z: 3),
            Vector3D(x: 0, y: 0, z: -1), Vector3D(x: 0.2, y: -1, z: 0.1),
        ]
        for forward in forwards {
            let rotation = Rotation3D(forward: forward)
            #expect(close(rotation.act(Vector3D(x: 0, y: 0, z: 1)), forward.normalized))
        }
    }

    @Test func forwardParallelToUpStillMapsTheForwardAxis() {
        for forward in [Vector3D(x: 0, y: 1, z: 0), Vector3D(x: 0, y: -1, z: 0)] {
            let rotation = Rotation3D(forward: forward, up: Vector3D(x: 0, y: 1, z: 0))
            #expect(close(rotation.act(Vector3D(x: 0, y: 0, z: 1)), forward.normalized))
            #expect(abs(rotation.quaternion.length - 1) < 1e-9)
        }
    }

    @Test func zeroQuaternionBecomesTheIdentityRotation() {
        let rotation = Rotation3D(quaternion: Quaternion3D(x: 0, y: 0, z: 0, w: 0))
        #expect(rotation.isIdentity)
        #expect(close(rotation.act(Vector3D(x: 1, y: 2, z: 3)), Vector3D(x: 1, y: 2, z: 3)))
    }

    @Test func rotationDescriptionShowsTheAngleNotTheScalarPart() {
        let rotation = Rotation3D(angle: .radians(1.0), axis: .z)
        #expect(rotation.description.contains("angle: 1.0"))
    }
}

// MARK: - Rays

struct RayConventionTests {

    @Test func rayAppliedToAPoseRotatesTheOriginToo() {
        let pose = Pose3D(position: Point3D(x: 0, y: 0, z: 5), rotation: Rotation3D(angle: .degrees(90), axis: .z))
        let ray = Ray3D(origin: Point3D(x: 1, y: 0, z: 0), direction: Vector3D(x: 1, y: 0, z: 0))
        let moved = ray.applying(pose)
        #expect(close(moved.origin, Point3D(x: 0, y: 1, z: 5)))
        #expect(close(moved.direction, Vector3D(x: 0, y: 1, z: 0)))
    }

    @Test func rayUnapplyingAPoseUndoesApplying() {
        let pose = Pose3D(position: Point3D(x: 3, y: -1, z: 5), rotation: Rotation3D(angle: .degrees(120), axis: RotationAxis3D(x: 1, y: 1, z: 0)))
        let ray = Ray3D(origin: Point3D(x: 1, y: 2, z: 3), direction: Vector3D(x: 1, y: -1, z: 2))
        let back = ray.applying(pose).unapplying(pose)
        #expect(close(back.origin, ray.origin))
        #expect(close(back.direction, ray.direction))
    }

    @Test func rayAppliedToAScaledPoseAndUnappliedReturnsTheRay() {
        let pose = ScaledPose3D(position: Point3D(x: 3, y: -1, z: 5), rotation: Rotation3D(angle: .degrees(120), axis: RotationAxis3D(x: 1, y: 1, z: 0)), scale: 2)
        let ray = Ray3D(origin: Point3D(x: 1, y: 2, z: 3), direction: Vector3D(x: 1, y: -1, z: 2))
        let back = ray.applying(pose).unapplying(pose)
        #expect(close(back.origin, ray.origin))
        #expect(close(back.direction, ray.direction))
    }

    @Test func rayAppliedToATransformMatchesApplyingThePoint() {
        let transform = AffineTransform3D(rotation: Rotation3D(angle: .degrees(33), axis: .y))
            * AffineTransform3D(translation: Vector3D(x: 1, y: 2, z: 3))
        let ray = Ray3D(origin: Point3D(x: 1, y: 2, z: 3), direction: Vector3D(x: 1, y: -1, z: 2))
        let moved = ray.applying(transform)
        #expect(close(moved.origin, ray.origin.applying(transform)))
        let end = (ray.origin + ray.direction).applying(transform)
        let direction = Vector3D(end - moved.origin).normalized
        #expect(close(moved.direction, direction))
    }

    @Test func rayInsideTheRectangleIntersects() {
        let rect = Rect3D(origin: Point3D(x: -1, y: -1, z: -1), size: Size3D(width: 2, height: 2, depth: 2))
        let ray = Ray3D(origin: .zero, direction: Vector3D(x: 1, y: 0, z: 0))
        #expect(ray.intersects(rect))
    }

    @Test func rayParallelToAFaceOnTheBoundaryPlaneIntersects() {
        let rect = Rect3D(origin: Point3D(x: 0, y: 0, z: 0), size: Size3D(width: 2, height: 2, depth: 2))
        let alongTheBottomFace = Ray3D(origin: Point3D(x: -1, y: 0, z: 1), direction: Vector3D(x: 1, y: 0, z: 0))
        #expect(alongTheBottomFace.intersects(rect))
        let alongTheTopFace = Ray3D(origin: Point3D(x: -1, y: 2, z: 1), direction: Vector3D(x: 1, y: 0, z: 0))
        #expect(alongTheTopFace.intersects(rect))
    }

    @Test func rayParallelAndOutsideTheSlabMisses() {
        let rect = Rect3D(origin: Point3D(x: 0, y: 0, z: 0), size: Size3D(width: 2, height: 2, depth: 2))
        let ray = Ray3D(origin: Point3D(x: -1, y: 3, z: 1), direction: Vector3D(x: 1, y: 0, z: 0))
        #expect(ray.intersects(rect) == false)
    }

    @Test func rayPointingAwayMisses() {
        let rect = Rect3D(origin: Point3D(x: 0, y: 0, z: 0), size: Size3D(width: 2, height: 2, depth: 2))
        let ray = Ray3D(origin: Point3D(x: -1, y: 1, z: 1), direction: Vector3D(x: -1, y: 0, z: 0))
        #expect(ray.intersects(rect) == false)
    }

    @Test func infiniteRayHasNoNaNDirection() {
        #expect(Ray3D.infinity.direction.isNaN == false)
    }
}

// MARK: - Spherical coordinates

struct SphericalConventionTests {

    @Test func roundTripsAwayFromThePoles() {
        for p in [Point3D(x: 1, y: 2, z: 3), Point3D(x: -2, y: -1, z: 0.5), Point3D(x: 0, y: 0, z: 4)] {
            #expect(close(SphericalCoordinates3D(p).point, p))
        }
    }

    @Test func pointsOnThePolesNeverProduceNaN() {
        for y in [1.0, -1.0, 1e-300, 3.0e200] {
            let p = Point3D(x: 0, y: y, z: 0)
            let spherical = SphericalCoordinates3D(p)
            #expect(spherical.inclination.radians.isNaN == false)
            #expect(close(spherical.point, p, abs(y) * 1e-9 + 1e-12))
        }
    }

    @Test func tinyAccumulatedErrorDoesNotBreakAcos() {
        let p = Point3D(x: 1e-9, y: 1, z: 0)
        #expect(SphericalCoordinates3D(p).inclination.radians.isNaN == false)
    }
}

// MARK: - Rect3D

struct RectConventionTests {

    private let negative = Rect3D(
        origin: Point3D(x: 5, y: 5, z: 0), size: Size3D(width: -4, height: -2, depth: 0)
    )

    @Test func negativeSizeBehavesLikeTheStandardizedRectangle() {
        let normal = negative.standardized
        let inside = Point3D(x: 3, y: 4, z: 0)
        let outside = Point3D(x: 6, y: 4, z: 0)
        #expect(negative.contains(point: inside) == normal.contains(point: inside))
        #expect(negative.contains(point: outside) == normal.contains(point: outside))
        #expect(negative.contains(point: inside))
        let other = Rect3D(origin: Point3D(x: 2, y: 2, z: 0), size: Size3D(width: 2, height: 2, depth: 0))
        #expect(negative.intersects(other) == normal.intersects(other))
        #expect(negative.intersection(other)?.standardized == normal.intersection(other)?.standardized)
        #expect(negative.union(other).standardized == normal.union(other).standardized)
        #expect(negative.contains(other) == normal.contains(other))
    }

    @Test func minAndMaxAreTheExtremeCornersEvenForNegativeSizes() {
        #expect(negative.min == Point3D(x: 1, y: 3, z: 0))
        #expect(negative.max == Point3D(x: 5, y: 5, z: 0))
    }

    @Test func clampingToANegativeSizeRectangleStillClamps() {
        let p = Point3D(x: 100, y: -100, z: 0)
        #expect(p.clamped(to: negative) == p.clamped(to: negative.standardized))
    }

    @Test func integralContainsTheOriginalRectangle() {
        let rects = [
            Rect3D(origin: Point3D(x: 0.6, y: 0.2, z: 0), size: Size3D(width: 0.6, height: 0.9, depth: 0)),
            Rect3D(origin: Point3D(x: -1.5, y: 2.25, z: 0), size: Size3D(width: 3.2, height: 1.1, depth: 0)),
            Rect3D(origin: Point3D(x: 2, y: 3, z: 0), size: Size3D(width: 4, height: 5, depth: 0)),
        ]
        for rect in rects {
            let integral = rect.integral
            #expect(integral.contains(rect))
            #expect(integral.origin.x == integral.origin.x.rounded(.down))
            #expect(integral.max.x == integral.max.x.rounded(.up))
            #expect(integral.size.width == integral.size.width.rounded())
        }
    }

    @Test func integralIsTheSmallestIntegerRectangle() {
        let rect = Rect3D(origin: Point3D(x: 0.6, y: 0.2, z: 0), size: Size3D(width: 0.6, height: 0.9, depth: 0))
        let integral = rect.integral
        #expect(integral.min == Point3D(x: 0, y: 0, z: 0))
        #expect(integral.max == Point3D(x: 2, y: 2, z: 0))
    }

    @Test func integralOfNullAndNonFiniteRectangles() {
        #expect(Rect3D.null.integral.isNull)
        #expect(Rect3D.infinity.integral == Rect3D.infinity)
    }
}

// MARK: - Transform predicates

struct TransformPredicateTests {

    @Test func affineTransformsWithTranslationAreAffine() {
        let transform = ProjectiveTransform3D(AffineTransform3D(translation: Vector3D(x: 3, y: -4, z: 5)))
        #expect(transform.isAffine)
    }

    @Test func perspectiveTransformsAreNotAffine() {
        let perspective = ProjectiveTransform3D(matrix: [
            [1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 1, 0.5], [0, 0, 0, 1],
        ])
        #expect(perspective.isAffine == false)
        var scaleOfW = ProjectiveTransform3D()
        scaleOfW[3, 3] = 2
        #expect(scaleOfW.isAffine == false)
    }
}

// MARK: - Concatenation and specialised builders

struct ConcatenationEquivalenceTests {

    private func samples() -> [AffineTransform3D] {
        var state: UInt64 = 0x1234_5678_9ABC_DEF0
        func next() -> Double {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Double(Int64(bitPattern: state >> 11) % 2000) / 100 - 10
        }
        var result: [AffineTransform3D] = [.identity]
        for _ in 0..<20 {
            result.append(AffineTransform3D(matrix: (0..<4).map { _ in (0..<4).map { _ in next() } }))
        }
        result.append(AffineTransform3D(rotation: Rotation3D(angle: .degrees(33), axis: .y)) * AffineTransform3D(translation: Vector3D(x: 1, y: 2, z: 3)))
        return result
    }

    @Test func scaledMatchesTheFullProduct() {
        let factors = [Size3D(width: 2, height: -3, depth: 0.5), Size3D(width: 0, height: 1, depth: 1), Size3D.one]
        for transform in samples() {
            for factor in factors {
                var scale = AffineTransform3D()
                scale[0, 0] = factor.width
                scale[1, 1] = factor.height
                scale[2, 2] = factor.depth
                #expect(transform.scaled(by: factor) == transform * scale)
            }
        }
    }

    @Test func translatedMatchesTheFullProduct() {
        let vectors = [Vector3D(x: 1, y: -2, z: 3), Vector3D.zero, Vector3D(x: 0.5, y: 0, z: -7)]
        for transform in samples() {
            for vector in vectors {
                let translation = AffineTransform3D(translation: vector)
                #expect(transform.translated(by: vector) == transform * translation)
            }
        }
    }
}
