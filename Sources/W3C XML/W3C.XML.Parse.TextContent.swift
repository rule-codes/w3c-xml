public import Cursor
import Parser
public import W3C

extension W3C.XML.Parse {

    public struct TextContent<Input: Cursor.`Protocol`>: Parser::Parsing, Sendable
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {

        @inlinable
        public init() {}
    }
}

extension W3C.XML.Parse.TextContent {

    public typealias Output = String
    public typealias Failure = W3C.XML.Parse.Error.Reason

    @inlinable
    public func parse(_ input: inout Input) throws(Failure) -> Output {
        var bytes: [Byte] = []

        while let byte = input.xmlPeek() {
            if byte == ASCII.Code.lessThanSign.byte {
                break
            } else if byte == ASCII.Code.ampersand.byte {

                let resolved = try W3C.XML.Parse.Reference<Input>().parse(&input)
                bytes.append(contentsOf: resolved.utf8.map(Byte.init(bitPattern:)))
            } else {

                bytes.append(try input.xmlTake(expected: "character"))
            }
        }

        return String(decoding: bytes, as: UTF8.self)
    }
}

extension W3C.XML.Parse.TextContent: Swift.Equatable where Input: Swift.Equatable {}
extension W3C.XML.Parse.TextContent: Swift.Hashable where Input: Swift.Hashable {}
