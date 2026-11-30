import Testing
@testable import OpenSpatial

struct Rect3DPlanarTests {
    @Test func planarRectIsNotEmpty() {
        #expect(Rect3D(origin: .zero, size: Size3D(width: 10, height: 5, depth: 0)).isEmpty == false)
        #expect(Rect3D(origin: .zero, size: Size3D(width: 10, height: 0, depth: 0)).isEmpty)
        #expect(Rect3D(origin: .zero, size: Size3D(width: 0, height: 0, depth: 0)).isEmpty)
        #expect(Rect3D(origin: .zero, size: Size3D(width: 1, height: 1, depth: 1)).isEmpty == false)
    }

    @Test func rotatedRectBecomesBoundingBox() {
        let rotation = AffineTransform3D(rotation: Rotation3D(angle: .degrees(90), axis: .z))
        let rect = Rect3D(origin: Point3D(x: 10, y: 0, z: 0), size: Size3D(width: 10, height: 5, depth: 0))
        let result = rect.applying(rotation)
        #expect(abs(result.min.x - -5) < 1e-9)
        #expect(abs(result.max.x - 0) < 1e-9)
        #expect(abs(result.min.y - 10) < 1e-9)
        #expect(abs(result.max.y - 20) < 1e-9)
    }

    @Test func negativeScaleKeepsPositiveSize() {
        let flip = AffineTransform3D(scale: Size3D(width: 1, height: -1, depth: 1))
        let rect = Rect3D(origin: Point3D(x: 0, y: 10, z: 0), size: Size3D(width: 4, height: 6, depth: 0))
        let result = rect.applying(flip)
        #expect(result.size.height == 6)
        #expect(result.min.y == -16)
        #expect(result.contains(point: Point3D(x: 1, y: -13, z: 0)))
    }

    @Test func translationKeepsSize() {
        let move = AffineTransform3D(translation: Vector3D(x: 2, y: 4, z: 6))
        let rect = Rect3D(origin: Point3D(x: 1, y: 2, z: 3), size: Size3D(width: 4, height: 5, depth: 6))
        #expect(rect.applying(move) == Rect3D(origin: Point3D(x: 3, y: 6, z: 9), size: Size3D(width: 4, height: 5, depth: 6)))
    }

    @Test func nullRectBehavesAsIdentityForUnion() {
        let rect = Rect3D(origin: Point3D(x: 1, y: 1, z: 0), size: Size3D(width: 2, height: 2, depth: 0))
        #expect(Rect3D.null == Rect3D.null)
        #expect(Rect3D.null.isNull)
        #expect(Rect3D.null.isEmpty)
        #expect(Rect3D.null.isFinite == false)
        #expect(Rect3D.null.union(rect) == rect)
        #expect(rect.union(.null) == rect)
        #expect(rect.intersection(.null) == nil)
        #expect(Rect3D.null.intersects(rect) == false)
        #expect(Rect3D.null.applying(AffineTransform3D(translation: Vector3D(x: 5, y: 0, z: 0))).isNull)
        #expect(rect.isNull == false)
    }

    @Test func pointApplyingMatchesOperator() {
        let transform = AffineTransform3D(rotation: Rotation3D(angle: .degrees(33), axis: .z))
            * AffineTransform3D(translation: Vector3D(x: 7, y: -3, z: 1))
        let point = Point3D(x: 3, y: 4, z: 5)
        let viaMethod = point.applying(transform)
        let viaOperator = transform * point
        #expect(abs(viaMethod.x - viaOperator.x) < 1e-12)
        #expect(abs(viaMethod.y - viaOperator.y) < 1e-12)
        #expect(abs(viaMethod.z - viaOperator.z) < 1e-12)
        let vector = Vector3D(x: 3, y: 4, z: 5)
        let vectorResult = vector.applying(transform)
        #expect(abs(vectorResult.x - (viaMethod.x - transform.translation.x)) < 1e-12)
    }
}

struct DirectionSemanticsTests {
    @Test func vectorIgnoresTranslation() {
        let transform = AffineTransform3D(translation: Vector3D(x: 100, y: 200, z: 300))
        #expect(Vector3D(x: 1, y: 2, z: 3).applying(transform) == Vector3D(x: 1, y: 2, z: 3))
    }

    @Test func sizeUsesLinearPart() {
        let rotation = AffineTransform3D(rotation: Rotation3D(angle: .degrees(90), axis: .z))
        let result = Size3D(width: 10, height: 5, depth: 0).applying(rotation)
        #expect(abs(result.width - -5) < 1e-9)
        #expect(abs(result.height - 10) < 1e-9)
    }
}
