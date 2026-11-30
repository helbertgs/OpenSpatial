// Matrix4x4.swift
// This source file is part of the OpenSpatial open source project
//
// Copyright (c) 2026 Helbert Gomes. All rights reserved.
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
//
// See https://swift.org/LICENSE.txt for license information
// See https://swift.org/CONTRIBUTORS.txt for the list of Swift project authors

import Foundation

/// Shared helpers for the 4×4 matrices stored by ``AffineTransform3D`` and ``ProjectiveTransform3D``.
enum Matrix4x4 {

    /// The smallest pivot magnitude that is still considered invertible.
    static let singularityThreshold = 1e-12

    /// Inverts a 4×4 row-major matrix with Gauss-Jordan elimination and partial pivoting, without heap allocation.
    ///
    /// The buffer holds 32 values. On entry, the first 16 hold the matrix in row-major order.
    /// The method overwrites them while it works, then writes the inverse into the last 16 values.
    ///
    /// - Parameter buffer: Scratch storage with room for 32 values, such as the one provided by
    ///   `withUnsafeTemporaryAllocation(of:capacity:_:)`.
    /// - Returns: `true` when the matrix was inverted, or `false` when it is singular
    ///   (a pivot is not greater than ``singularityThreshold``). The buffer contents are unspecified in that case.
    /// - Complexity: O(1)
    @inline(__always)
    static func invertInPlace(_ buffer: UnsafeMutableBufferPointer<Double>) -> Bool {
        precondition(buffer.count >= 32, "The buffer must hold 32 values.")

        for index in 0..<16 {
            buffer[16 + index] = 0
        }
        for diagonal in 0..<4 {
            buffer[16 + diagonal * 5] = 1
        }

        for column in 0..<4 {
            var pivotRow = column
            var maxValue = Swift.abs(buffer[column * 4 + column])
            for row in (column + 1)..<4 {
                let value = Swift.abs(buffer[row * 4 + column])
                if value > maxValue {
                    maxValue = value
                    pivotRow = row
                }
            }
            guard maxValue > singularityThreshold else { return false }

            if pivotRow != column {
                for j in 0..<4 {
                    buffer.swapAt(column * 4 + j, pivotRow * 4 + j)
                    buffer.swapAt(16 + column * 4 + j, 16 + pivotRow * 4 + j)
                }
            }

            let pivot = buffer[column * 4 + column]
            for j in 0..<4 {
                buffer[column * 4 + j] /= pivot
                buffer[16 + column * 4 + j] /= pivot
            }

            for row in 0..<4 where row != column {
                let factor = buffer[row * 4 + column]
                for j in 0..<4 {
                    buffer[row * 4 + j] -= factor * buffer[column * 4 + j]
                    buffer[16 + row * 4 + j] -= factor * buffer[16 + column * 4 + j]
                }
            }
        }
        return true
    }
}
