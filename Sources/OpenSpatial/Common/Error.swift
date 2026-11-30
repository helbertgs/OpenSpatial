
// Error.swift
// This source file is part of the OpenSpatial open source project
//
// Copyright (c) 2026 Helbert Gomes. All rights reserved.
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
//
// See https://swift.org/LICENSE.txt for license information
// See https://swift.org/CONTRIBUTORS.txt for the list of Swift project authors

import Foundation

/// The errors thrown by OpenSpatial.
public enum Error: Swift.Error, Equatable, Hashable, Sendable {

    /// A component index is outside the valid range (for a 3D value, 0, 1 or 2; for a quaternion, 0 to 3).
    case outOfRange

    /// A coordinate space has no ancestor, so it has no transform to an ancestor.
    case noAncestorSpace

    /// A transform that must be inverted is singular.
    case nonInvertibleTransform
}

extension Error: LocalizedError, CustomStringConvertible {

    /// A message that describes the error.
    public var errorDescription: String? {
        switch self {
        case .outOfRange:
            "The component index is out of range."
        case .noAncestorSpace:
            "The coordinate space has no ancestor space."
        case .nonInvertibleTransform:
            "The transform is singular and cannot be inverted."
        }
    }

    /// A textual representation of the error.
    public var description: String {
        errorDescription ?? "OpenSpatial error"
    }
}
