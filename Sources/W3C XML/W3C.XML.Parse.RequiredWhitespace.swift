import ASCII
import Byte
public import Cursor
import Parser
public import W3C

extension W3C.XML.Parse {

    public struct RequiredWhitespace<Input: Cursor.`Protocol`>: Parser::Parsing, Sendable
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {

        @inlinable
        public init() {}
    }
}

extension W3C.XML.Parse.RequiredWhitespace {

    public typealias Output = Void
    public typealias Failure = W3C.XML.Parse.Error.Reason

    @inlinable
    public func parse(_ input: inout Input) throws(Failure) {
        guard let byte = input.xmlPeek(), W3C.XML.isWhitespace(byte) else {
            throw .expected("whitespace")
        }
        _ = input.next()
        while let byte = input.xmlPeek(), W3C.XML.isWhitespace(byte) {
            _ = input.next()
        }
    }
}

extension W3C.XML.Parse.RequiredWhitespace: Swift.Equatable where Input: Swift.Equatable {}
extension W3C.XML.Parse.RequiredWhitespace: Swift.Hashable where Input: Swift.Hashable {}
