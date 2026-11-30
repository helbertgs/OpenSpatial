# Changelog

All notable changes to OpenSpatial will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/).

---

## [0.2.0](https://github.com/helbertgs/OpenSpatial/compare/0.1.1...v0.2.0) (2026-11-30)

### Added

- `Rect3D.null` and `Rect3D.isNull`: a rectangle that means "no rectangle", neutral for `union`, without `NaN`.
- `Quaternion3D.eulerAngles(order:)`, with gimbal-lock handling for the `xyz` and `zxy` orders.
- `AxisWithFactors` now conforms to `Codable`, `Equatable`, `Hashable` and `Sendable`.
- `Error.nonInvertibleTransform`.
- README sections on rectangles, coordinate spaces and conventions (row vectors, rotation direction, Euler orders, pose composition).

### Changed

- `Rect3D.isEmpty` is true only when two or more dimensions are zero, so planar (2D) rectangles are not empty.
- `Rect3D.min` and `max` are always the smallest and largest corner, so `contains`, `intersects`, `intersection`, `union` and `clamped(to:)` work with negative sizes.
- `Rect3D.applying(AffineTransform3D)` and `applying(ProjectiveTransform3D)` return the normalized bounding box of the eight transformed corners.
- `ProjectiveTransform3D.isAffine` checks the last column, so a translation no longer makes a transform "non-affine".
- `Vector3D.applying(AffineTransform3D)` ignores translation, `Size3D.applying` uses the full linear part, and `Vector3D.reflected` normalizes the normal.
- `CoordinateSpace3D.convert(value:to:)` and `convert(value:from:)` convert in the direction of their names.
- `Quaternion3D.applying(AffineTransform3D)`, `Rotation3D.applying(ProjectiveTransform3D)` and `Pose3D.applying(AffineTransform3D)` rotate the orientation by the transform rotation (`transform.rotation * self`).
- `Quaternion3D(_:order:)`: `order` is now optional and defaults to `angles.order`.
- `Ray3D.applying(Pose3D)` rotates the ray origin as well as its direction.
- `Point3D.rotated(by:)` normalizes the quaternion.
- `AffineTransform3D.scale` has a negative width when the transform reverses orientation, and `ScaledPose3D(transform:)` rejects reflections and shears.
- `Error.outOfRage` was renamed to `Error.outOfRange`.

### Fixed

- `Rect3D.integral` now contains the original rectangle.
- `CoordinateSpace3D.transform(from:)` multiplied in the wrong order when transforms did not commute (for example scale plus translation).
- `Quaternion3D(EulerAngles)` ignored half angles, and `Rotation3D(eulerAngles:)` had wrong signs for the `zxy` order.
- `Quaternion3D.applying(AffineTransform3D)` ignored the quaternion it was called on.
- `Ray3D.intersects` returned wrong results for rays parallel to a face, zero directions and negative sizes. `Ray3D.infinity` no longer has a `NaN` direction.
- `Rotation3D(quaternion:)` with a zero or non-finite quaternion now gives the identity, `Rotation3D.angle` is accurate for tiny angles, `description` shows the angle, and `init(forward:up:)` handles zero or parallel `up` vectors.
- Decoding a transform that is not 4x4 throws `DecodingError` instead of crashing.
- `SphericalCoordinates3D(Point3D)` no longer produces `NaN` near the poles.
- `Error.noAncestorSpace` no longer shows the index-out-of-range message.

### Performance

- `Point3D.applying(AffineTransform3D)` is about 3000 times faster (2101 ns to 0.6 ns): transform storage is read directly instead of building `[[Double]]` on every call.
- `AffineTransform3D.inverse` and `ProjectiveTransform3D.inverse` run without heap allocation (about 8 times faster, identical results).
- `scaled(by:)`, `translated(by:)` and `sheared(_:)` update only the affected entries (about 3 times faster).
- `Rect3D.sheared`, `ScaledPose3D(transform:)` and `Rotation3D.applying(ProjectiveTransform3D)` no longer build intermediate arrays (8 to 20 times faster).

### Removed

- Unused private math helpers in `Angle2D`.

## [0.1.0] - 2026-06-24

### Added

- Initial implementation of OpenSpatial framework
- Core 2D and 3D mathematical primitives:
  - Point3D, Vector3D, Size3D, Rect3D
  - Ray3D, Pose3D, ScaledPose3D
  - Rotation3D, Quaternion3D, EulerAngles
  - SphericalCoordinates3D
- Transform system:
  - AffineTransform3D
  - ProjectiveTransform3D
- Coordinate space abstractions:
  - CoordinateSpace3D
  - CoordinateSpaceValue3D
  - WorldReferenceCoordinateSpace
- Protocol-based architecture:
  - Primitive3D
  - Rotatable3D
  - Translatable3D
  - Scalable3D
  - Shearable3D
  - Clampable3D
  - Volumetric
- Full unit test suite (Swift Testing)
- Cross-platform CI pipelines (macOS, Linux, Windows)
- Codecov integration for coverage tracking
- DocC documentation generation and GitHub Pages deployment
- Swift Package Index configuration

### Notes

- This is the first public release of OpenSpatial.
- API is considered unstable during the 0.x series.
- Future releases may introduce breaking changes as the API stabilizes.
