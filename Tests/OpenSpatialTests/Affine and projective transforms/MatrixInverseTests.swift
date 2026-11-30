import Testing
@testable import OpenSpatial

/// The previous array-based Gauss-Jordan elimination, kept as a reference to prove that the
/// allocation-free implementation returns exactly the same values.
private func referenceInverse(_ source: [[Double]]) -> [[Double]]? {
    var m = source
    var inv: [[Double]] = [
        [1, 0, 0, 0],
        [0, 1, 0, 0],
        [0, 0, 1, 0],
        [0, 0, 0, 1],
    ]
    for col in 0..<4 {
        var pivotRow = col
        var maxVal = Swift.abs(m[col][col])
        for row in (col + 1)..<4 {
            let v = Swift.abs(m[row][col])
            if v > maxVal { maxVal = v; pivotRow = row }
        }
        guard maxVal > 1e-12 else { return nil }
        if pivotRow != col {
            m.swapAt(col, pivotRow)
            inv.swapAt(col, pivotRow)
        }
        let pivot = m[col][col]
        for j in 0..<4 {
            m[col][j] /= pivot
            inv[col][j] /= pivot
        }
        for row in 0..<4 where row != col {
            let factor = m[row][col]
            for j in 0..<4 {
                m[row][j] -= factor * m[col][j]
                inv[row][j] -= factor * inv[col][j]
            }
        }
    }
    return inv
}

private func sampleMatrices() -> [[[Double]]] {
    var matrices: [[[Double]]] = [
        [[1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 1, 0], [0, 0, 0, 1]],
        [[1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 1, 0], [5, -7, 9, 1]],
        [[2, 0, 0, 0], [0, 3, 0, 0], [0, 0, 4, 0], [0, 0, 0, 1]],
        [[0, 1, 0, 0], [1, 0, 0, 0], [0, 0, 1, 0], [3, 4, 5, 1]],
        [[0, 0, 1, 0], [0, 1, 0, 0], [1, 0, 0, 0], [0, 0, 0, 1]],
        [[1, 0.5, 0, 0], [0, 1, 0.25, 0], [0.75, 0, 1, 0], [1, 2, 3, 1]],
        [[1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 1, -0.2], [0, 0, 0.5, 1]],
    ]
    var state: UInt64 = 0x9E37_79B9_7F4A_7C15
    func next() -> Double {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Double(Int64(bitPattern: state >> 11) % 2000) / 100 - 10
    }
    for _ in 0..<40 {
        matrices.append((0..<4).map { _ in (0..<4).map { _ in next() } })
    }
    return matrices
}

struct MatrixInverseTests {

    @Test func affineInverseMatchesReferenceExactly() {
        for matrix in sampleMatrices() {
            let transform = AffineTransform3D(matrix: matrix)
            let expected = referenceInverse(matrix)
            let actual = transform.inverse?.matrix
            #expect(actual == expected)
        }
    }

    @Test func projectiveInverseMatchesReferenceExactly() {
        for matrix in sampleMatrices() {
            let transform = ProjectiveTransform3D(matrix: matrix)
            let expected = referenceInverse(matrix)
            let actual = transform.inverse?.matrix
            #expect(actual == expected)
        }
    }

    @Test func singularMatricesHaveNoInverse() {
        let zeroRow: [[Double]] = [[1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 0, 0], [0, 0, 0, 1]]
        let duplicated: [[Double]] = [[1, 2, 3, 0], [1, 2, 3, 0], [0, 0, 1, 0], [0, 0, 0, 1]]
        let tiny: [[Double]] = [[1e-13, 0, 0, 0], [0, 1, 0, 0], [0, 0, 1, 0], [0, 0, 0, 1]]
        for matrix in [zeroRow, duplicated, tiny] {
            #expect(AffineTransform3D(matrix: matrix).inverse == nil)
            #expect(ProjectiveTransform3D(matrix: matrix).inverse == nil)
        }
    }

    @Test func inverseUndoesTheTransform() throws {
        let transform = AffineTransform3D(rotation: Rotation3D(angle: .degrees(40), axis: .z))
            * AffineTransform3D(scale: Size3D(width: 2, height: 3, depth: 1))
            * AffineTransform3D(translation: Vector3D(x: 7, y: -4, z: 2))
        let inverse = try #require(transform.inverse)
        let product = transform * inverse
        for row in 0..<4 {
            for column in 0..<4 {
                let expected = row == column ? 1.0 : 0.0
                #expect(abs(product[row, column] - expected) < 1e-12)
            }
        }
    }

    @Test func inverseOfPerspectiveTransformUndoesIt() throws {
        let perspective = ProjectiveTransform3D(matrix: [
            [1, 0, 0, 0],
            [0, 1, 0, 0],
            [0, 0, 1, 0.1],
            [0, 0, 0, 1],
        ])
        let inverse = try #require(perspective.inverse)
        let product = perspective * inverse
        #expect(product.isIdentity || (0..<4).allSatisfy { row in
            (0..<4).allSatisfy { column in abs(product[row, column] - (row == column ? 1 : 0)) < 1e-12 }
        })
    }

    @Test func inverseDoesNotChangeTheOriginalTransform() {
        let transform = AffineTransform3D(translation: Vector3D(x: 1, y: 2, z: 3))
        let copy = transform
        _ = transform.inverse
        #expect(transform == copy)
    }
}
