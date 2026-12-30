import ASCII
import Byte
public import Cursor
import Parser
public import W3C

extension W3C.XML.Parse {

    public struct Whitespace<Input: Cursor.`Protocol`>: Parser::Parsing, Sendable
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {

        @inlinable
        public init() {}
    }
}

extension W3C.XML.Parse.Whitespace {

    public typealias Output = Void
    public typealias Failure = Never

    @inlinable
    public func parse(_ input: inout Input) {
        while let byte = input.xmlPeek(), W3C.XML.isWhitespace(byte) {
            _ = input.next()
        }
    }
}

extension W3C.XML.Parse.Whitespace: Swift.Equatable where Input: Swift.Equatable {}
extension W3C.XML.Parse.Whitespace: Swift.Hashable where Input: Swift.Hashable {}
