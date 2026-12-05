public import Cardinal
public import Ordinal
public import W3C

extension W3C.XML {

    public struct Position: Sendable, Hashable {

        /// The number of bytes before this position.
        public let offset: Int

        /// The line, counted from 1.
        public let line: Int

        /// The column, counted from 1, in bytes.
        public let column: Int

        /// A position at `offset` bytes from the start, on line `line`, in column `column`.
        ///
        /// `line` and `column` count from 1: the first line is 1, the first column is 1.
        @inlinable
        public init(offset: Ordinal, line: Cardinal, column: Cardinal) {
            self.offset = Int(bitPattern: offset)
            self.line = Int(bitPattern: line)
            self.column = Int(bitPattern: column)
        }
    }
}

extension W3C.XML.Position {

    @available(
        *,
        deprecated,
        message: "rewrite: Position.init(offset: Ordinal(UInt(clamping: $0)), line: Cardinal(UInt(clamping: $1)), column: Cardinal(UInt(clamping: $2)))"
    )
    @_disfavoredOverload
    @inlinable
    public init(offset: some BinaryInteger, line: some BinaryInteger, column: some BinaryInteger) {
        self.init(offset: Ordinal(UInt(clamping: offset)), line: Cardinal(UInt(clamping: line)), column: Cardinal(UInt(clamping: column)))
    }
}

extension W3C.XML.Position {

    public static let start = Self(offset: .zero, line: .one, column: .one)
}

extension W3C.XML.Position: CustomStringConvertible {
    public var description: String {
        "line \(line), column \(column) (byte \(offset))"
    }
}
