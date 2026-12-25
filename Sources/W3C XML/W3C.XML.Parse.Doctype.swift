import ASCII
import Byte
public import Cursor
import Parser
public import W3C

extension W3C.XML.Parse.Doctype {

    @inlinable
    package func copyBytes(
        _ input: inout Input,
        through terminator: [Byte],
        into bytes: inout [Byte]
    ) throws(Failure) {
        let expected = String(decoding: terminator, as: UTF8.self)
        let start = bytes.count
        while true {
            bytes.append(try input.xmlTake(expected: expected))
            guard bytes.count - start >= terminator.count else { continue }
            if bytes[(bytes.count - terminator.count)...].elementsEqual(terminator) { return }
        }
    }
}

extension W3C.XML.Parse {

    public struct Doctype<Input: Cursor.`Protocol`>: Parser::Parsing, Sendable
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {

        @inlinable
        public init() {}
    }
}

extension W3C.XML.Parse.Doctype {

    public typealias Output = W3C.XML.Doctype
    public typealias Failure = W3C.XML.Parse.Error.Reason

    @inlinable
    public func parse(_ input: inout Input) throws(Failure) -> Output {
        var subset: (start: Input.Checkpoint, end: Input.Checkpoint)?
        let doctype = try parse(&input, subset: &subset)
        if let internalSubset = doctype.internalSubset {
            try check(internalSubset: internalSubset)
        }
        return doctype
    }

    @usableFromInline
    func check(internalSubset: String) throws(Failure) {
        var declarations = W3C.XML.Entity.Declarations()
        declarations.isProcessing = false
        do throws(W3C.XML.Parse.Fault) {
            try declarations.read(
                ArraySlice(internalSubset.utf8),
                isStandalone: false,
                limits: W3C.XML.Entity.Limits(),
                depth: 0
            )
        } catch {
            throw error.reason
        }
    }

    @inlinable
    package func parse(
        _ input: inout Input,
        subset: inout (start: Input.Checkpoint, end: Input.Checkpoint)?
    ) throws(Failure) -> Output {

        try W3C.XML.Parse.expectLiteral(&input, "<!DOCTYPE")

        try W3C.XML.Parse.RequiredWhitespace<Input>().parse(&input)

        let name = try W3C.XML.Parse.Name<Input>().parse(&input)

        var publicID: String? = nil
        var systemID: String? = nil
        var internalSubset: String? = nil

        W3C.XML.Parse.Whitespace<Input>().parse(&input)

        if matchLiteral(&input, "PUBLIC") {
            try W3C.XML.Parse.RequiredWhitespace<Input>().parse(&input)
            publicID = try parseQuotedValue(&input, allowing: W3C.XML.isPublicIdentifierChar)
            try W3C.XML.Parse.RequiredWhitespace<Input>().parse(&input)
            systemID = try parseQuotedValue(&input)
        } else if matchLiteral(&input, "SYSTEM") {
            try W3C.XML.Parse.RequiredWhitespace<Input>().parse(&input)
            systemID = try parseQuotedValue(&input)
        }

        W3C.XML.Parse.Whitespace<Input>().parse(&input)

        if input.xmlPeek() == ASCII.Code.leftBracket.byte {
            _ = input.next()
            let start = input.checkpoint
            var bytes: [Byte] = []

            while true {
                guard let byte = input.xmlPeek() else {
                    throw .unexpectedEndOfInput(expected: "]")
                }
                if byte == ASCII.Code.rightBracket.byte {
                    subset = (start, input.checkpoint)
                    _ = input.next()
                    break
                }
                if byte == ASCII.Code.quotationMark.byte || byte == ASCII.Code.apostrophe.byte {
                    bytes.append(try input.xmlTake(expected: "character"))
                    try copyBytes(&input, through: [byte], into: &bytes)
                } else if matchLiteral(&input, "<!--") {
                    bytes.append(contentsOf: [Byte](utf8: "<!--"))
                    try copyBytes(&input, through: [Byte](utf8: "-->"), into: &bytes)
                } else if matchLiteral(&input, "<?") {
                    bytes.append(contentsOf: [Byte](utf8: "<?"))
                    try copyBytes(&input, through: [Byte](utf8: "?>"), into: &bytes)
                } else {
                    bytes.append(try input.xmlTake(expected: "character"))
                }
            }
            internalSubset = String(decoding: bytes, as: UTF8.self)
        }

        W3C.XML.Parse.Whitespace<Input>().parse(&input)

        guard input.xmlPeek() == ASCII.Code.greaterThanSign.byte else {
            throw .expected(">")
        }
        _ = input.next()

        return W3C.XML.Doctype(
            name: name.qualified,
            publicID: publicID,
            systemID: systemID,
            internalSubset: internalSubset
        )
    }

    @inlinable
    package func parseQuotedValue(
        _ input: inout Input,
        allowing isAllowed: (Byte) -> Bool = { _ in true }
    ) throws(Failure) -> String {
        guard let quote = input.xmlPeek(),
            quote == ASCII.Code.quotationMark.byte || quote == ASCII.Code.apostrophe.byte
        else {
            throw .expected("\" or '")
        }
        _ = input.next()

        var bytes: [Byte] = []
        while let byte = input.xmlPeek(), byte != quote {
            guard isAllowed(byte) else { throw .expected("a character of a public identifier") }
            bytes.append(try input.xmlTake(expected: "character"))
        }

        guard input.xmlPeek() == quote else {
            throw .unexpectedEndOfInput(expected: String(UnicodeScalar(quote.bitPattern)))
        }
        _ = input.next()

        return String(decoding: bytes, as: UTF8.self)
    }

    @inlinable
    package func matchLiteral(_ input: inout Input, _ string: StaticString) -> Bool {
        let bytes = string.withUTF8Buffer { unsafe Swift::Array($0) }

        let saved = input.checkpoint
        for expected in bytes {
            guard let actual = input.xmlPeek(), actual.underlying == expected else {
                input.seek(to: saved)
                return false
            }
            _ = input.next()
        }
        return true
    }
}
