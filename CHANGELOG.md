# Changelog

All notable changes to OpenSpatial will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/).

---

## [0.2.0](https://github.com/helbertgs/OpenSpatial/compare/0.1.1...v0.2.0) (2026-11-30)


### Features

* make OpenSpatial correct and fast for 2D and 3D rendering ([#3](https://github.com/helbertgs/OpenSpatial/issues/3)) ([8fb1c9b](https://github.com/helbertgs/OpenSpatial/commit/8fb1c9b7607ea34425b1332526b83a699751f49e))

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
