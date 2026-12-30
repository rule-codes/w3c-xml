import ASCII
import ASCII_Grammar
import Byte
public import Cursor
import Parser
public import W3C

extension W3C.XML.Parse {

    public struct Reference<Input: Cursor.`Protocol`>: Parser::Parsing, Sendable
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {

        @inlinable
        public init() {}
    }
}

extension W3C.XML.Parse.Reference {

    public typealias Output = String
    public typealias Failure = W3C.XML.Parse.Error.Reason

    @inlinable
    public func parse(_ input: inout Input) throws(Failure) -> Output {

        let start = input.checkpoint
        guard input.xmlPeek() == ASCII.Code.ampersand.byte else {
            throw .expected("&")
        }
        _ = input.next()

        guard let next = input.xmlPeek() else {
            throw .unexpectedEndOfInput(expected: "entity or character reference")
        }

        guard next == ASCII.Code.numberSign.byte else {

            return try parseEntityRef(&input, from: start)
        }
        _ = input.next()
        return try parseCharRef(&input, from: start)
    }

    @usableFromInline
    func parseCharRef(_ input: inout Input, from start: Input.Checkpoint) throws(Failure) -> String {
        var isHex = false

        if input.xmlPeek() == ASCII.Code.x.byte {
            isHex = true
            _ = input.next()
        }

        var digits: [Byte] = []
        while let byte = input.xmlPeek(), byte != ASCII.Code.semicolon.byte {
            digits.append(byte)
            _ = input.next()
        }

        guard !digits.isEmpty else {
            input.seek(to: start)
            throw .invalidCharacterReference(isHex ? "&#x;" : "&#;")
        }

        var slice = ArraySlice(digits)
        let value: UInt32
        do {
            value =
                if isHex {
                    try ASCII.Hexadecimal.Parser<ArraySlice<Byte>, UInt32>().parse(&slice)
                } else {
                    try ASCII.Decimal.Parser<ArraySlice<Byte>, UInt32>().parse(&slice)
                }
        } catch {
            input.seek(to: start)
            throw .invalidCharacterReference(isHex ? "&#x..." : "&#...")
        }

        guard slice.isEmpty else {
            input.seek(to: start)
            throw .invalidCharacterReference(isHex ? "&#x..." : "&#...")
        }

        guard input.xmlPeek() == ASCII.Code.semicolon.byte else {
            throw .expected(";")
        }
        _ = input.next()

        guard let scalar = Unicode.Scalar(value), W3C.XML.isChar(scalar) else {
            input.seek(to: start)
            throw .invalidCharacterReference("&#\(isHex ? "x" : "")\(value);")
        }

        return String(scalar)
    }

    @inlinable
    package func parseEntityRef(_ input: inout Input, from start: Input.Checkpoint) throws(Failure) -> String {

        let name = try W3C.XML.Parse.Name<Input>().parse(&input)

        guard input.xmlPeek() == ASCII.Code.semicolon.byte else {
            throw .expected(";")
        }
        _ = input.next()

        switch name.qualified {
        case "lt": return "<"
        case "gt": return ">"
        case "amp": return "&"
        case "apos": return "'"
        case "quot": return "\""

        default:
            input.seek(to: start)
            throw .unknownEntity(name.qualified)
        }
    }
}

extension W3C.XML.Parse.Reference: Swift.Equatable where Input: Swift.Equatable {}
extension W3C.XML.Parse.Reference: Swift.Hashable where Input: Swift.Hashable {}
