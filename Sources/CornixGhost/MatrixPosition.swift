/// A key's position in the keyboard's switch matrix.
struct MatrixPosition: Hashable, Comparable, Sendable {
    let row: Int
    let col: Int

    static func < (lhs: MatrixPosition, rhs: MatrixPosition) -> Bool {
        (lhs.row, lhs.col) < (rhs.row, rhs.col)
    }
}
