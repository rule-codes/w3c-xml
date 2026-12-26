import ASCII
import Byte
public import Cursor
import Parser
public import W3C

extension W3C.XML.Parse {

    public struct XMLDeclaration<Input: Cursor.`Protocol`>: Parser::Parsing, Sendable
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {

        @inlinable
        public init() {}
    }
}

extension W3C.XML.Parse.XMLDeclaration {

    public typealias Output = W3C.XML.Declaration
    public typealias Failure = W3C.XML.Parse.Error.Reason

    @inlinable
    public func parse(_ input: inout Input) throws(Failure) -> Output {

        try W3C.XML.Parse.expectLiteral(&input, "<?xml")

        guard let ws = input.xmlPeek(), W3C.XML.isWhitespace(ws) else {
            throw .expected("whitespace after <?xml")
        }
        W3C.XML.Parse.Whitespace<Input>().parse(&input)

        try W3C.XML.Parse.expectLiteral(&input, "version")
        W3C.XML.Parse.Whitespace<Input>().parse(&input)
        try W3C.XML.Parse.expectLiteral(&input, "=")
        W3C.XML.Parse.Whitespace<Input>().parse(&input)

        let versionStart = input.checkpoint
        let versionString = try parseQuotedValue(&input)
        let version: W3C.XML.Declaration.Version
        switch versionString {
        case "1.1": version = .v1_1

        default:
            guard isVersionNumber(versionString) else {
                input.seek(to: versionStart)
                throw .expected("XML version number (1. and digits)")
            }
            version = .v1_0
        }

        var encoding: String? = nil
        if try matchSeparated(&input, "encoding") {
            W3C.XML.Parse.Whitespace<Input>().parse(&input)
            try W3C.XML.Parse.expectLiteral(&input, "=")
            W3C.XML.Parse.Whitespace<Input>().parse(&input)
            let nameStart = input.checkpoint
            let name = try parseQuotedValue(&input)
            guard isEncodingName(name) else {
                input.seek(to: nameStart)
                throw .expected("encoding name")
            }
            encoding = name
        }

        var standalone: Bool? = nil
        if try matchSeparated(&input, "standalone") {
            W3C.XML.Parse.Whitespace<Input>().parse(&input)
            try W3C.XML.Parse.expectLiteral(&input, "=")
            W3C.XML.Parse.Whitespace<Input>().parse(&input)
            let valueStart = input.checkpoint
            let value = try parseQuotedValue(&input)
            switch value {
            case "yes": standalone = true
            case "no": standalone = false

            default:
                input.seek(to: valueStart)
                throw .expected("'yes' or 'no'")
            }
        }

        W3C.XML.Parse.Whitespace<Input>().parse(&input)
        try W3C.XML.Parse.expectLiteral(&input, "?>")

        return W3C.XML.Declaration(
            version: version,
            encoding: encoding,
            standalone: standalone
        )
    }

    @inlinable
    package func isVersionNumber(_ number: String) -> Bool {
        let digits = number.utf8.dropFirst(2)
        return number.utf8.starts(with: "1.".utf8) && !digits.isEmpty
            && digits.allSatisfy { UInt8(ascii: "0")...UInt8(ascii: "9") ~= $0 }
    }

    @inlinable
    package func parseQuotedValue(_ input: inout Input) throws(Failure) -> String {
        guard let quote = input.xmlPeek(),
            quote == ASCII.Code.quotationMark.byte || quote == ASCII.Code.apostrophe.byte
        else {
            throw .expected("\" or '")
        }
        _ = input.next()

        let start = input.checkpoint
        var count = 0
        while let byte = input.xmlPeek(), byte != quote {
            _ = input.next()
            count += 1
        }

        guard input.xmlPeek() == quote else {
            throw .unexpectedEndOfInput(expected: String(UnicodeScalar(quote.bitPattern)))
        }
        input.seek(to: start)

        let value = String(unsafeUninitializedCapacity: count) { buffer in
            for index in 0..<count {
                unsafe buffer[index] = input.next().map { $0.bitPattern } ?? 0
            }
            return count
        }
        _ = input.next()

        return value
    }

    @inlinable
    package func matchSeparated(_ input: inout Input, _ string: StaticString) throws(Failure) -> Bool {
        let saved = input.checkpoint
        let isSeparated = input.xmlPeek().map { W3C.XML.isWhitespace($0) } ?? false
        W3C.XML.Parse.Whitespace<Input>().parse(&input)
        guard matchLiteral(&input, string) else {
            input.seek(to: saved)
            return false
        }
        guard isSeparated else { throw .expected("whitespace") }
        return true
    }

    @inlinable
    package func isEncodingName(_ name: String) -> Bool {
        let letters = name.utf8.lazy.map { Byte(bitPattern: $0) }
        guard let first = letters.first, first != ASCII.Code.colon.byte, first != ASCII.Code.underline.byte else {
            return false
        }
        return W3C.XML.isASCIINameStartChar(first)
            && letters.allSatisfy { W3C.XML.isASCIINameChar($0) && $0 != ASCII.Code.colon.byte }
    }

    @inlinable
    package func matchLiteral(_ input: inout Input, _ string: StaticString) -> Bool {
        precondition(string.hasPointerRepresentation)

        let saved = input.checkpoint
        for offset in 0..<string.utf8CodeUnitCount {
            guard let actual = input.xmlPeek(), unsafe actual.underlying == string.utf8Start[offset] else {
                input.seek(to: saved)
                return false
            }
            _ = input.next()
        }
        return true
    }
}
