import Testing
@testable import OpenSpatial

// A simple concrete coordinate space used only in tests.
// Each instance holds a fixed ProjectiveTransform3D as its "offset from parent".
private struct TestSpace: CoordinateSpace3D {
    typealias AncestorCoordinateSpace = WorldReferenceCoordinateSpace

    let ancestorSpace: WorldReferenceCoordinateSpace? = WorldReferenceCoordinateSpace()
    let offsetTransform: ProjectiveTransform3D

    func ancestorFromSpaceTransform() throws -> ProjectiveTransform3D {
        offsetTransform
    }
}

private func translation(x: Double = 0, y: Double = 0, z: Double = 0) -> ProjectiveTransform3D {
    ProjectiveTransform3D(AffineTransform3D(translation: Vector3D(x: x, y: y, z: z)))
}

private func uniformScale(_ factor: Double) -> ProjectiveTransform3D {
    ProjectiveTransform3D(AffineTransform3D(scale: Size3D(width: factor, height: factor, depth: factor)))
}

struct CoordinateSpace3DTests {

    @Test func testWorldReferenceAncestorSpaceIsNil() {
        let world = WorldReferenceCoordinateSpace()
        #expect(world.ancestorSpace == nil)
    }

    @Test func testWorldReferenceAncestorFromSpaceTransformThrows() {
        let world = WorldReferenceCoordinateSpace()
        #expect(throws: (any Swift.Error).self) {
            try world.ancestorFromSpaceTransform()
        }
    }

    @Test func testWorldReferenceStaticProperty() {
        let world: WorldReferenceCoordinateSpace = .worldReference
        #expect(world.ancestorSpace == nil)
    }

    @Test func testWorldReferenceTransformFromSelfIsIdentity() throws {
        let world = WorldReferenceCoordinateSpace()
        let t = try world.transform(from: world)
        #expect(t.isIdentity)
    }

    @Test func testWorldReferenceConvertPointToSelf() throws {
        let world = WorldReferenceCoordinateSpace()
        let point = Point3D(x: 1, y: 2, z: 3)
        let result = try world.convert(value: point, to: world)
        #expect(result == point)
    }

    // MARK: - TestSpace (child of world)

    @Test func testChildSpaceTransformToRootIsItsOwnTransform() throws {
        let offset = ProjectiveTransform3D(AffineTransform3D(translation: Vector3D(x: 5, y: 0, z: 0)))
        let child = TestSpace(offsetTransform: offset)
        let toRoot = try child._transformToRoot()
        #expect(toRoot[3, 0].rounded(toPlaces: 10) == 5.0)
    }

    @Test func testTransformBetweenTwoChildSpaces() throws {
        // childA is offset +10 on X from world, childB is offset +3 on X from world.
        // transform(from: childB) as seen by childA should give -7 on X (childB - childA).
        let offsetA = ProjectiveTransform3D(AffineTransform3D(translation: Vector3D(x: 10, y: 0, z: 0)))
        let offsetB = ProjectiveTransform3D(AffineTransform3D(translation: Vector3D(x: 3, y: 0, z: 0)))
        let childA = TestSpace(offsetTransform: offsetA)
        let childB = TestSpace(offsetTransform: offsetB)
        let t = try childA.transform(from: childB)
        let point = Point3D(x: 0, y: 0, z: 0)
        let converted = point.applying(t)
        #expect(converted.x.rounded(toPlaces: 8) == -7.0)
        #expect(converted.y.rounded(toPlaces: 8) == 0.0)
        #expect(converted.z.rounded(toPlaces: 8) == 0.0)
    }

    @Test func testConvertValueBetweenChildSpaces() throws {
        // childA sits at Y+5 in world and childB at Y+2.
        // The origin of childA is at world Y=5, which is Y=5-2=3 in childB coordinates.
        let childA = TestSpace(offsetTransform: translation(y: 5))
        let childB = TestSpace(offsetTransform: translation(y: 2))
        let result = try childA.convert(value: Point3D.zero, to: childB)
        #expect(result.y.rounded(toPlaces: 8) == 3.0)
    }

    @Test func testConvertValueFromChildSpaceToWorld() throws {
        // The child sits at Z+7 in world, so the child's point (1, 2, 3) is at world (1, 2, 10).
        let child = TestSpace(offsetTransform: translation(z: 7))
        let world = WorldReferenceCoordinateSpace()
        let point = Point3D(x: 1, y: 2, z: 3)
        let result = try world.convert(value: point, from: child)
        #expect(result.z.rounded(toPlaces: 8) == 10.0)
        #expect(result.x.rounded(toPlaces: 8) == 1.0)
    }

    @Test func testConvertValueToChildSpaceFromWorld() throws {
        // A world point at Z=10 is at Z=3 in a child that sits at Z+7.
        let child = TestSpace(offsetTransform: translation(z: 7))
        let world = WorldReferenceCoordinateSpace()
        let result = try world.convert(value: Point3D(x: 1, y: 2, z: 10), to: child)
        #expect(result.z.rounded(toPlaces: 8) == 3.0)
    }

    // MARK: - Transforms that do not commute (scale and translation)

    @Test func testTransformWithScaleAndTranslationUsesCorrectOrder() throws {
        // A: coordinates are doubled to reach world. B: coordinates are shifted by +3 to reach world.
        // The origin of B is at world X=3, which is X=1.5 in A coordinates.
        let spaceA = TestSpace(offsetTransform: uniformScale(2))
        let spaceB = TestSpace(offsetTransform: translation(x: 3))
        let fromB = try spaceA.transform(from: spaceB)
        #expect(Point3D.zero.applying(fromB).x.rounded(toPlaces: 8) == 1.5)
        // The point (1, 0, 0) of B is at world X=4, which is X=2 in A coordinates.
        #expect(Point3D(x: 1, y: 0, z: 0).applying(fromB).x.rounded(toPlaces: 8) == 2.0)

        // The origin of A is at world X=0, which is X=-3 in B coordinates.
        let fromA = try spaceB.transform(from: spaceA)
        #expect(Point3D.zero.applying(fromA).x.rounded(toPlaces: 8) == -3.0)
        // The point (1, 0, 0) of A is at world X=2, which is X=-1 in B coordinates.
        #expect(Point3D(x: 1, y: 0, z: 0).applying(fromA).x.rounded(toPlaces: 8) == -1.0)
    }

    @Test func testConvertWithScaleAndTranslationRoundTrips() throws {
        let rotation = ProjectiveTransform3D(AffineTransform3D(rotation: Rotation3D(angle: .degrees(35), axis: .z)))
        let spaceA = TestSpace(offsetTransform: rotation * translation(x: 4, y: -2))
        let spaceB = TestSpace(offsetTransform: uniformScale(3) * translation(y: 5))
        let point = Point3D(x: 1.5, y: -2.25, z: 0.5)

        let inB = try spaceA.convert(value: point, to: spaceB)
        let backInA = try spaceA.convert(value: inB, from: spaceB)

        #expect(abs(backInA.x - point.x) < 1e-9)
        #expect(abs(backInA.y - point.y) < 1e-9)
        #expect(abs(backInA.z - point.z) < 1e-9)
    }

    @Test func testConvertToAndFromAgreeWithTransform() throws {
        let spaceA = TestSpace(offsetTransform: uniformScale(2))
        let spaceB = TestSpace(offsetTransform: translation(x: 3))
        let point = Point3D(x: 1, y: 2, z: 3)

        let viaFrom = try spaceA.convert(value: point, from: spaceB)
        let viaTransform = point.applying(try spaceA.transform(from: spaceB))
        let viaTo = try spaceB.convert(value: point, to: spaceA)

        #expect(viaFrom == viaTransform)
        #expect(viaTo == viaTransform)
    }

    @Test func testConvertRectKeepsVolumeInfo() throws {
        let child = TestSpace(offsetTransform: translation(x: 10))
        let rect = Rect3D(origin: Point3D(x: 1, y: 1, z: 0), size: Size3D(width: 2, height: 2, depth: 0))
        let inWorld = try WorldReferenceCoordinateSpace().convert(value: rect, from: child)
        #expect(inWorld.min.x.rounded(toPlaces: 8) == 11.0)
        #expect(inWorld.size.width.rounded(toPlaces: 8) == 2.0)
    }

    @Test func testTransformFromSelfIsIdentity() throws {
        let offset = ProjectiveTransform3D(AffineTransform3D(translation: Vector3D(x: 4, y: 4, z: 4)))
        let child = TestSpace(offsetTransform: offset)
        let t = try child.transform(from: child)
        #expect(t.isIdentity)
    }

    @Test func testTransformSpaceModifiesConversion() throws {
        let world = WorldReferenceCoordinateSpace()
        // Add a 2× uniform scale via transformSpace
        let scaled = world.transformSpace { _ in
            ProjectiveTransform3D(AffineTransform3D(scale: Size3D(width: 2, height: 2, depth: 2)))
        }
        let toRoot = try scaled._transformToRoot()
        // The scale should appear in the transform chain
        #expect(toRoot[0, 0].rounded(toPlaces: 8) == 2.0)
        #expect(toRoot[1, 1].rounded(toPlaces: 8) == 2.0)
        #expect(toRoot[2, 2].rounded(toPlaces: 8) == 2.0)
    }
}
