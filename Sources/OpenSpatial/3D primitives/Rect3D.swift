
// Rect3D.swift
// This source file is part of the OpenSpatial open source project
//
// Copyright (c) 2026 Helbert Gomes. All rights reserved.
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
//
// See https://swift.org/LICENSE.txt for license information
// See https://swift.org/CONTRIBUTORS.txt for the list of Swift project authors

import Foundation

/// A rectangle in a 3D coordinate system.
///
/// The size may have negative components. ``min`` and ``max`` always return the smallest and the largest
/// corner, so ``intersects(_:)``, ``contains(_:)``, ``contains(point:)``, ``intersection(_:)`` and ``union(_:)``
/// give the same answer as they would for ``standardized``. Equality (`==`) compares `origin` and `size` as stored:
/// a rectangle with a negative size is not equal to its ``standardized`` form.
@frozen public struct Rect3D: Copyable, Codable, Equatable, Hashable, Sendable {

    // MARK: - Creating a 3D rectangle structure

    /// Creates a rectangle structure.
    @inline(__always)
    public init() {
        self.init(
            origin: Point3D.zero,
            size: Size3D.zero
        )
    }

    /// Creates a rectangle with the specified center and the specified size from Spatial structures.
    ///
    /// - Parameters:
    ///  - center: The center point of the rectangle. The default is the origin point
    ///  - size: The size of the rectangle.
    @inline(__always)
    public init(center: Point3D, size: Size3D) {
        self.init(
            origin: Point3D(
                x: center.x - size.width / 2,
                y: center.y - size.height / 2,
                z: center.z - size.depth / 2
            ),
            size: size
        )
    }

    /// Creates a rectangle with the specified center and the specified size from Spatial vectors.
    ///
    /// - Parameters:
    ///  - center: The center point of the rectangle. The default is the origin point
    ///  - size: The size of the rectangle.
    @inline(__always)
    public init(center: Vector3D = .zero, size: Vector3D) {
        self.init(
            center: Point3D(x: center.x, y: center.y, z: center.z),
            size: Size3D(width: size.x, height: size.y, depth: size.z)
        )
    }

    /// Creates a rectangle with the specified origin and the specified size from Spatial vectors.
    ///
    /// - Parameters:
    ///  - origin: The origin point of the rectangle. The default is the origin point
    ///  - size: The size of the rectangle.
    @inline(__always)
    public init(origin: Vector3D = .zero, size: Vector3D) {
        self.init(
            origin: Point3D(x: origin.x, y: origin.y, z: origin.z),
            size: Size3D(width: size.x, height: size.y, depth: size.z)
        )
    }

    /// Creates a rectangle at the specified origin and the specified size from Spatial structures.
    ///
    /// - Parameters:
    ///   - origin: The origin point of the rectangle. The default is the origin point
    ///   - size: The size of the rectangle.
    @inline(__always)
    public init(origin: Point3D, size: Size3D) {
        self.origin = origin
        self.size = size
    }

    // MARK: - Inspecting a 3D rectangle’s properties

    /// The center of the rectangle.
    @inline(__always)
    public var center: Point3D {
        Point3D(
            x: origin.x + size.width / 2,
            y: origin.y + size.height / 2,
            z: origin.z + size.depth / 2
        )
    }

    /// The corner points of the rectangle.
    @inline(__always)
    public var cornerPoints: [Point3D] {
        [
            Point3D(x: origin.x, y: origin.y, z: origin.z),
            Point3D(x: origin.x, y: origin.y + size.height, z: origin.z),
            Point3D(x: origin.x + size.width, y: origin.y + size.height, z: origin.z),
            Point3D(x: origin.x + size.width, y: origin.y, z: origin.z),
            Point3D(x: origin.x, y: origin.y, z: origin.z + size.depth),
            Point3D(x: origin.x, y: origin.y + size.height, z: origin.z + size.depth),
            Point3D(x: origin.x + size.width, y: origin.y + size.height, z: origin.z + size.depth),
            Point3D(x: origin.x + size.width, y: origin.y, z: origin.z + size.depth),
        ]
    }

    /// Both extreme corners with one addition per axis.
    @inline(__always)
    var extents: (min: Point3D, max: Point3D) {
        let farX = origin.x + size.width
        let farY = origin.y + size.height
        let farZ = origin.z + size.depth
        return (
            Point3D(x: Swift.min(origin.x, farX), y: Swift.min(origin.y, farY), z: Swift.min(origin.z, farZ)),
            Point3D(x: Swift.max(origin.x, farX), y: Swift.max(origin.y, farY), z: Swift.max(origin.z, farZ))
        )
    }

    /// A point that represents the corner of the rectangle with the largest x-, y-, and z-coordinates.
    ///
    /// The result is correct even when the size has negative components: it is the largest corner
    /// of the rectangle, not `origin + size`.
    @inline(__always)
    public var max: Point3D {
        Point3D(
            x: Swift.max(origin.x, origin.x + size.width),
            y: Swift.max(origin.y, origin.y + size.height),
            z: Swift.max(origin.z, origin.z + size.depth)
        )
    }

    /// A point that represents the corner of the rectangle with the smallest x-, y-, and z-coordinates.
    ///
    /// The result is correct even when the size has negative components: it is the smallest corner
    /// of the rectangle, not `origin`.
    @inline(__always)
    public var min: Point3D {
        Point3D(
            x: Swift.min(origin.x, origin.x + size.width),
            y: Swift.min(origin.y, origin.y + size.height),
            z: Swift.min(origin.z, origin.z + size.depth)
        )
    }

    /// The origin of the rectangle.
    public private(set) var origin: Point3D

    /// The size of the rectangle.
    public private(set) var size: Size3D

    // MARK: - Checking characteristics

    /// Returns a Boolean value that indicates whether two rectangles intersect.
    ///
    /// - Note: A ``null`` rectangle never intersects.
    /// - Parameter other: The other rectangle to compare against.
    /// - Returns: A Boolean value that indicates whether the two rectangles intersect.
    /// - Complexity: O(1)
    @inline(__always)
    public func intersects(_ other: Rect3D) -> Bool {
        if isNull || other.isNull { return false }
        let (lo, hi) = extents
        let (otherLo, otherHi) = other.extents
        return !(otherLo.x > hi.x || otherHi.x < lo.x || otherLo.y > hi.y || otherHi.y < lo.y
            || otherLo.z > hi.z || otherHi.z < lo.z)
    }

    /// A Boolean value that indicates whether two or three of the dimensions are zero.
    @inline(__always)
    public var isEmpty: Bool {
        if isNull { return true }
        var zeroDimensions = 0
        if size.width == 0 { zeroDimensions += 1 }
        if size.height == 0 { zeroDimensions += 1 }
        if size.depth == 0 { zeroDimensions += 1 }
        return zeroDimensions >= 2
    }

    /// The rectangle that represents the absence of a rectangle.
    public static let null = Rect3D(origin: Point3D.infinity, size: Size3D.zero)

    /// A Boolean value that indicates whether this rectangle is ``null``.
    @inline(__always)
    public var isNull: Bool {
        origin == Point3D.infinity && size == Size3D.zero
    }

    // MARK: - Creating derived 3D rectangles

    /// The smallest rectangle with integer coordinates that contains this rectangle.
    ///
    /// The origin is rounded down and the far corner is rounded up on each axis, so the result always
    /// contains the original rectangle and has a non-negative size. A ``null`` or non-finite rectangle
    /// is returned unchanged.
    @inline(__always)
    public var integral: Rect3D {
        guard isNull == false, isFinite else { return self }
        let (lo, hi) = extents
        let newOrigin = Point3D(x: floor(lo.x), y: floor(lo.y), z: floor(lo.z))
        let far = Point3D(x: ceil(hi.x), y: ceil(hi.y), z: ceil(hi.z))
        return Rect3D(
            origin: newOrigin,
            size: Size3D(
                width: far.x - newOrigin.x, height: far.y - newOrigin.y, depth: far.z - newOrigin.z)
        )
    }

    /// A rectangle with positive dimensions.
    @inline(__always)
    public var standardized: Rect3D {
        var newOrigin = origin
        var newSize = size

        if size.width < 0 {
            newOrigin.x += size.width
            newSize.width = -size.width
        }

        if size.height < 0 {
            newOrigin.y += size.height
            newSize.height = -size.height
        }

        if size.depth < 0 {
            newOrigin.z += size.depth
            newSize.depth = -size.depth
        }

        return Rect3D(origin: newOrigin, size: newSize)
    }
}

extension Rect3D: ProjectiveTransformable3D {

    /// Returns a transformed copy of the rectangle.
    ///
    /// Returns the normalized axis-aligned bounding box of the eight transformed corners
    /// (the perspective divide is applied to each corner).
    ///
    /// - Parameter transform: A projective transform to apply.
    /// - Returns: The transformed rectangle.
    /// - Complexity: O(1)
    @inline(__always)
    public func applying(_ transform: ProjectiveTransform3D) -> Rect3D {
        guard isNull == false, isFinite else { return self }
        return Rect3D.boundingBox(of: self) { $0.applying(transform) }
    }
}

extension Rect3D: Shearable3D {

    /// Returns a sheared rectangle.
    ///
    /// Computes the axis-aligned bounding box of all 8 sheared corner points.
    ///
    /// - Parameter shear: The axis and shear factors.
    /// - Returns: The sheared rectangle.
    public func sheared(_ shear: AxisWithFactors) -> Rect3D {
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
        return Rect3D.boundingBox(of: self, transforming: shearPoint)
    }
}

extension Rect3D: CustomStringConvertible {

    // MARK: - CustomStringConvertible

    /// A textual representation of the rectangle.
    public var description: String {
        "(origin: \(origin), size: \(size))"
    }
}

extension Rect3D: Primitive3D {

    // MARK: - Primitive3D

    /// Returns a Boolean value that indicates whether the primitive is infinite.
    public var isFinite: Bool {
        origin.isFinite && size.isFinite
    }

    /// Returns a Boolean value that indicates whether the primitive contains any NaN values.
    public var isNaN: Bool {
        origin.isNaN || size.isNaN
    }

    /// Returns a Boolean value that indicates whether the primitive is zero.
    public var isZero: Bool {
        origin.isZero && size.isZero
    }

    // MARK: - Type properties

    /// A primitive with infinite values.
    public static var infinity: Rect3D {
        .init(origin: Point3D.infinity, size: Size3D.infinity)
    }

    /// A primitive with zero values.
    public static var zero: Rect3D {
        .init(origin: Point3D.zero, size: Size3D.zero)
    }

    // MARK: - Transforming primitives

    /// Applies an affine transform.
    ///
    /// - Parameter transform: The affine transform to apply.
    /// - Returns: A new transformed rectangle.
    /// - Complexity: O(1)
    @inline(__always)
    public func applying(_ transform: AffineTransform3D) -> Rect3D {
        guard isNull == false, isFinite else { return self }
        return Rect3D.boundingBox(of: self) { $0.applying(transform) }
    }

    @inline(__always)
    static func boundingBox(of rect: Rect3D, transforming map: (Point3D) -> Point3D) -> Rect3D {
        let low = rect.min
        let high = rect.max
        var minimum = Point3D(x: Double.infinity, y: Double.infinity, z: Double.infinity)
        var maximum = Point3D(x: -Double.infinity, y: -Double.infinity, z: -Double.infinity)
        for cornerIndex in 0..<8 {
            let corner = map(Point3D(
                x: cornerIndex & 1 == 0 ? low.x : high.x,
                y: cornerIndex & 2 == 0 ? low.y : high.y,
                z: cornerIndex & 4 == 0 ? low.z : high.z
            ))
            minimum = Point3D(
                x: Swift.min(minimum.x, corner.x), y: Swift.min(minimum.y, corner.y),
                z: Swift.min(minimum.z, corner.z))
            maximum = Point3D(
                x: Swift.max(maximum.x, corner.x), y: Swift.max(maximum.y, corner.y),
                z: Swift.max(maximum.z, corner.z))
        }
        return Rect3D(
            origin: minimum,
            size: Size3D(
                width: maximum.x - minimum.x, height: maximum.y - minimum.y,
                depth: maximum.z - minimum.z)
        )
    }
}

extension Rect3D: Scalable3D {

    // MARK: - Scalable3D

    /// Returns a new rectangle with the scaled size.
    ///
    /// - Parameter size: The size to scale the rectangle by.
    /// - Returns: A new scaled rectangle.
    /// - Complexity: O(1)
    @inline(__always)
    public func scaled(by size: Size3D) -> Rect3D {
        .init(
            origin: origin.scaled(by: size),
            size: self.size.scaled(by: size)
        )
    }

    /// Returns a new rectangle with the uniformly scaled size.
    ///
    /// - Parameter scale: The scale factor.
    /// - Returns: A new uniformly scaled rectangle.
    /// - Complexity: O(1)
    @inline(__always)
    public func uniformlyScaled(by scale: Double) -> Rect3D {
        .init(origin: origin.uniformlyScaled(by: scale), size: size.uniformlyScaled(by: scale))
    }
}

extension Rect3D: Translatable3D {

    // MARK: - Translatable3D

    /// Returns a new rectangle with the translated origin.
    ///
    /// - Parameter vector: The translation vector.
    /// - Returns: A new translated rectangle.
    /// - Complexity: O(1)
    @inline(__always)
    public func translated(by vector: Vector3D) -> Rect3D {
        .init(origin: origin.translated(by: vector), size: size)
    }
}

extension Rect3D: Volumetric {

    // MARK: - Instance methods

    /// Returns a Boolean value that indicates whether the entity contains the specified volumetric entity.
    ///
    /// - Note: A ``null`` rectangle contains nothing.
    /// - Parameter other: The volumetric entity that the function compares against.
    /// - Returns: A Boolean value that indicates whether the entity contains the specified volumetric entity
    /// - Complexity: O(1)
    @inline(__always)
    public func contains(_ other: Rect3D) -> Bool {
        if isNull || other.isNull { return false }
        let (lo, hi) = extents
        let (otherLo, otherHi) = other.extents
        return otherLo.x >= lo.x && otherHi.x <= hi.x && otherLo.y >= lo.y && otherHi.y <= hi.y
            && otherLo.z >= lo.z && otherHi.z <= hi.z
    }

    /// Returns a Boolean value that indicates whether this volume contains the specified point.
    ///
    /// - Parameter point: The point that the function compares against.
    /// - Returns: A Boolean value that indicates whether this volume contains the specified point.
    /// - Complexity: O(1)
    @inline(__always)
    public func contains(point: Point3D) -> Bool {
        let (lo, hi) = extents
        return point.x >= lo.x && point.x <= hi.x && point.y >= lo.y && point.y <= hi.y
            && point.z >= lo.z && point.z <= hi.z
    }

    /// Returns the intersection of this primitive and the specified primitive.
    ///
    /// - Note: Intersecting with ``null`` returns `nil`.
    /// - Parameter other: The rectangle to intersect with.
    /// - Returns: The intersection of this primitive and the specified primitive, or `nil` if they do not intersect.
    /// - Complexity: O(1)
    @inline(__always)
    public func intersection(_ other: Rect3D) -> Rect3D? {
        if isNull || other.isNull { return nil }
        let (lo, hi) = extents
        let (otherLo, otherHi) = other.extents
        let newMin = Point3D(
            x: Swift.max(lo.x, otherLo.x), y: Swift.max(lo.y, otherLo.y), z: Swift.max(lo.z, otherLo.z))
        let newMax = Point3D(
            x: Swift.min(hi.x, otherHi.x), y: Swift.min(hi.y, otherHi.y), z: Swift.min(hi.z, otherHi.z))
        guard newMin.x <= newMax.x, newMin.y <= newMax.y, newMin.z <= newMax.z else { return nil }
        return Rect3D(
            origin: newMin,
            size: Size3D(
                width: newMax.x - newMin.x, height: newMax.y - newMin.y, depth: newMax.z - newMin.z)
        )
    }

    /// Returns the union of this rectangle and the specified rectangle.
    ///
    /// - Note: ``null`` is the neutral element.
    /// - Parameter other: The rectangle to union with.
    /// - Returns: The union of this rectangle and the specified rectangle.
    /// - Complexity: O(1)
    @inline(__always)
    public func union(_ other: Rect3D) -> Rect3D {
        if isNull { return other }
        if other.isNull { return self }
        let (lo, hi) = extents
        let (otherLo, otherHi) = other.extents
        let newOrigin = Point3D(
            x: Swift.min(lo.x, otherLo.x), y: Swift.min(lo.y, otherLo.y), z: Swift.min(lo.z, otherLo.z))
        let newMax = Point3D(
            x: Swift.max(hi.x, otherHi.x), y: Swift.max(hi.y, otherHi.y), z: Swift.max(hi.z, otherHi.z))
        return Rect3D(
            origin: newOrigin,
            size: Size3D(
                width: newMax.x - newOrigin.x, height: newMax.y - newOrigin.y,
                depth: newMax.z - newOrigin.z)
        )
    }
}
