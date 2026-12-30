public import Cursor
import Parser
public import W3C

extension W3C.XML.Parse {

    public struct Attribute<Input: Cursor.`Protocol`>: Parser::Parsing, Sendable
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {

        @inlinable
        public init() {}
    }
}

extension W3C.XML.Parse.Attribute {

    public typealias Output = W3C.XML.Attribute
    public typealias Failure = W3C.XML.Parse.Error.Reason

    @inlinable
    public func parse(_ input: inout Input) throws(Failure) -> Output {

        let name = try W3C.XML.Parse.Name<Input>().parse(&input)

        W3C.XML.Parse.Whitespace<Input>().parse(&input)

        guard input.xmlPeek() == ASCII.Code.equalsSign.byte else {
            throw .expected("=")
        }
        _ = input.next()

        W3C.XML.Parse.Whitespace<Input>().parse(&input)

        let value = try parseAttValue(&input)

        return W3C.XML.Attribute(name: name, value: value)
    }

    @inlinable
    package func parseAttValue(_ input: inout Input) throws(Failure) -> String {
        guard let quote = input.xmlPeek(),
            quote == ASCII.Code.quotationMark.byte || quote == ASCII.Code.apostrophe.byte
        else {
            throw .expected("\" or '")
        }
        _ = input.next()

        var value = W3C.XML.Parse.TextBuffer()

        while let byte = input.xmlPeek() {
            if byte == quote {
                _ = input.next()
                return value.finish()
            } else if byte == ASCII.Code.ampersand.byte {

                let resolved = try W3C.XML.Parse.Reference<Input>().parse(&input)
                value.append(resolved)
            } else if byte == ASCII.Code.lessThanSign.byte {

                throw .expected("valid attribute character (not <)")
            } else if W3C.XML.isWhitespace(byte) {
                _ = input.next()
                value.append(ASCII.Code.sp.byte)
            } else {
                value.append(try input.xmlTake(expected: "character"))
            }
        }

        throw .unexpectedEndOfInput(expected: String(UnicodeScalar(quote.bitPattern)))
    }
}

extension W3C.XML.Parse.Attribute: Swift.Equatable where Input: Swift.Equatable {}
extension W3C.XML.Parse.Attribute: Swift.Hashable where Input: Swift.Hashable {}
