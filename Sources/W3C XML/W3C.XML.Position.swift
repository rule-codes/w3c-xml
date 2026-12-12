public import Cardinal
public import Ordinal
public import W3C

extension W3C.XML {

    public struct Position: Sendable, Hashable {

        public let offset: Int

        public let line: Int

        public let column: Int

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
        var result = ""
        result.reserveCapacity(80)
        result += "line "
        result += String(line)
        result += ", column "
        result += String(column)
        result += " (byte "
        result += String(offset)
        result += ")"
        return result
    }
}
