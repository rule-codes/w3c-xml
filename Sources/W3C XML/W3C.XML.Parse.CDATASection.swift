public import Cursor
import Parser
public import W3C

extension W3C.XML.Parse {

    public struct CDATASection<Input: Cursor.`Protocol`>: Parser::Parsing, Sendable
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {

        @inlinable
        public init() {}
    }
}

extension W3C.XML.Parse.CDATASection {

    public typealias Output = String
    public typealias Failure = W3C.XML.Parse.Error.Reason

    @inlinable
    public func parse(_ input: inout Input) throws(Failure) -> Output {

        try W3C.XML.Parse.expectLiteral(&input, "<![CDATA[")

        var bytes: [Byte] = []

        while true {
            let byte = try input.xmlTake(expected: "]]>")
            if byte == ASCII.Code.greaterThanSign.byte,
                bytes.suffix(2).elementsEqual([ASCII.Code.rightBracket.byte, ASCII.Code.rightBracket.byte])
            {
                return String(decoding: bytes.dropLast(2), as: UTF8.self)
            }
            bytes.append(byte)
        }
    }
}

extension W3C.XML.Parse.CDATASection: Swift.Equatable where Input: Swift.Equatable {}
extension W3C.XML.Parse.CDATASection: Swift.Hashable where Input: Swift.Hashable {}
