import Byte
import Testing

@testable import W3C_XML

@Suite
struct `W3C.XML.Parse Tests` {
    typealias Input = ArraySlice<Byte>
    typealias Reason = W3C.XML.Parse.Error.Reason

    private static func read<Grammar: Parsing>(
        _ bytes: [UInt8],
        with grammar: Grammar
    ) -> (result: Result<Grammar.Output, Reason>, rest: [UInt8]) where Grammar.Input == Input, Grammar.Failure == Reason {
        var input = [Byte](bitPatterns: bytes)[...]
        do throws(Reason) {
            let output = try grammar.parse(&input)
            return (.success(output), input.map(\.bitPattern))
        } catch {
            return (.failure(error), input.map(\.bitPattern))
        }
    }

    private static func failure<Grammar: Parsing>(_ text: String, with grammar: Grammar) -> Reason?
    where Grammar.Input == Input, Grammar.Failure == Reason {
        switch read(Array(text.utf8), with: grammar).result {
        case .success: nil
        case .failure(let reason): reason
        }
    }

    @Test(arguments: ["a", "\u{800}", "\u{1FFF}b", "\u{10000}", "é\u{EFFFF}-9", "p:é"])
    func `a name is read to its last character`(name: String) throws {
        let (result, rest) = Self.read(Array("\(name)=".utf8), with: W3C.XML.Parse.Name<Input>())
        let expected = try W3C.XML.Name(name)
        #expect(result == .success(expected))
        #expect(rest == Array("=".utf8))
    }

    @Test(
        arguments: [
            [0xFF], [0xF8, 0x88, 0x80, 0x80], [0xE0, 0x41], [0xC3], [0xC1, 0xA1], [0xE0, 0x9F, 0xBF], [0xF0, 0x8F, 0xBF, 0xBF],
            [0xED, 0xA0, 0x80], [0xF4, 0x90, 0x80, 0x80], [0xC3, 0x97],
        ] as [[UInt8]]
    )
    func `bytes that are no character of a name are left where they stand`(bytes: [UInt8]) {
        let first = Self.read(bytes, with: W3C.XML.Parse.Name<Input>())
        #expect(first.result == .failure(.invalidName))
        #expect(first.rest == bytes)
        let later = Self.read([0x61] + bytes, with: W3C.XML.Parse.Name<Input>())
        #expect(later.result == .success("a"))
        #expect(later.rest == bytes)
    }

    @Test(arguments: ["\u{0}", "a", "\u{7F}", "\u{80}", "\u{7FF}", "\u{800}", "\u{FFFF}", "\u{10000}", "\u{10FFFF}"] as [Unicode.Scalar])
    func `a scalar is read at the edges of each length`(scalar: Unicode.Scalar) throws {
        var input = [Byte](utf8: String(scalar))[...]
        #expect(try W3C.XML.Parse.Name<Input>().consumeUTF8Scalar(&input) == scalar)
        #expect(input.isEmpty)
        #expect(throws: Reason.unexpectedEndOfInput(expected: "character")) {
            try W3C.XML.Parse.Name<Input>().consumeUTF8Scalar(&input)
        }
    }

    @Test
    func `each piece of a document names what it expects first`() {
        #expect(Self.failure("a", with: W3C.XML.Parse.Start<Input>()) == .expected("<"))
        #expect(Self.failure("a", with: W3C.XML.Parse.End<Input>()) == .expected("</"))
        #expect(Self.failure("<a", with: W3C.XML.Parse.End<Input>()) == .expected("</"))
        #expect(Self.failure("a", with: W3C.XML.Parse.Reference<Input>()) == .expected("&"))
        #expect(Self.failure("a", with: W3C.XML.Parse.RequiredWhitespace<Input>()) == .expected("whitespace"))
        #expect(Self.failure("", with: W3C.XML.Parse.RequiredWhitespace<Input>()) == .expected("whitespace"))
        #expect(Self.failure("<!-", with: W3C.XML.Parse.Comment<Input>()) == .unexpectedEndOfInput(expected: "<!--"))
        #expect(Self.failure("<!-x", with: W3C.XML.Parse.Comment<Input>()) == .expected("<!--"))
    }

    @Test
    func `required white space is read whole`() {
        #expect(Self.read(Array(" \t\r\n a".utf8), with: W3C.XML.Parse.RequiredWhitespace<Input>()).rest == [0x61])
    }

    @Test
    func `text ends where a tag starts`() {
        let (result, rest) = Self.read(Array("a&amp;b<c".utf8), with: W3C.XML.Parse.TextContent<Input>())
        #expect(result == .success("a&b"))
        #expect(rest == Array("<c".utf8))
    }

    @Test
    func `an XML declaration may have white space around each equals sign`() throws {
        let declaration = try W3C.XML.Document("<?xml version = \"1.1\" encoding = 'UTF-8' standalone = 'no' ?><a/>").declaration
        #expect(declaration == W3C.XML.Declaration(version: .v1_1, encoding: "UTF-8", standalone: false))
    }

    @Test(
        arguments: [
            ("<?xmlversion='1.0'?>", .expected("whitespace after <?xml"), "version='1.0'?>"),
            ("<?xml version=1.0?>", .expected("\" or '"), "1.0?>"),
            ("<?xml version='1.0", .unexpectedEndOfInput(expected: "'"), ""),
            ("<?xml version='1.'?>", .expected("XML version number (1. and digits)"), "'1.'?>"),
            ("<?xml version='1.0' encoding=':a'?>", .expected("encoding name"), "':a'?>"),
            ("<?xml version='1.0' standalone='si'?>", .expected("'yes' or 'no'"), "'si'?>"),
            ("<?xml version='1.0'standalone='no'?>", .expected("whitespace"), "='no'?>"),
            ("<?xml version='1.0' standalane='no'?>", .expected("?>"), "standalane='no'?>"),
        ] as [(String, Reason, String)]
    )
    func `a malformed XML declaration is refused where the mistake stands`(text: String, reason: Reason, rest: String) {
        let read = Self.read(Array(text.utf8), with: W3C.XML.Parse.XMLDeclaration<Input>())
        #expect(read.result == .failure(reason))
        #expect(String(decoding: read.rest, as: UTF8.self) == rest)
    }

    @Test
    func `white space may stand around the parts of a document type, an attribute and an end tag`() throws {
        let document = try W3C.XML.Document("<!DOCTYPE a SYSTEM 's' [ ] ><a b\n=\t'c'></a >")
        #expect(document.doctype == W3C.XML.Doctype(name: "a", systemID: "s", internalSubset: " "))
        #expect(document.root == W3C.XML.Element(name: "a", attributes: [W3C.XML.Attribute(name: "b", value: "c")]))
    }

    @Test
    func `single hyphens belong to a comment`() throws {
        #expect(try W3C.XML.fragment("<a><!--a-b- c--></a>").content == [.comment("a-b- c")])
    }

    @Test
    func `white space may stand before a fragment`() throws {
        #expect(try W3C.XML.fragment(" \n<a/>") == W3C.XML.Element(name: "a"))
    }

    @Test
    func `elements may nest to the limit and no deeper`() throws {
        #expect(try W3C.XML.fragment("<a><b/></a>", depth: 2).children.count == 1)
        for (text, depth) in [("<a><b/></a>", 1), ("<a/>", 0)] {
            let error = #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.fragment(text, depth: Cardinal(UInt(depth)))
            }
            #expect(error?.reason == .depthExceeded(limit: depth))
        }
    }

    @Test
    func `an attribute that stands twice is found among many`() {
        let names = (0..<12).map { "a\($0)" }
        for name in names {
            let tag = "<a " + (names + [name]).map { "\($0)=''" }.joined(separator: " ") + "/>"
            let error = #expect(throws: W3C.XML.Parse.Error.self) { _ = try W3C.XML.fragment(tag) }
            #expect(error?.reason == .duplicateAttribute(name: name))
        }
    }

    @Test(
        arguments: [
            (.depthExceeded(limit: 2), "Maximum nesting depth (2) exceeded"),
            (.expected("<"), "Expected <"),
            (.mismatchedTags(open: "a", close: "b"), "Mismatched tags: opened 'a' but closed 'b'"),
            (.invalidName, "Invalid XML name"),
            (.invalidCharacterReference("&#0;"), "Invalid character reference: &#0;"),
            (.unknownEntity("e"), "Unknown entity reference: &e;"),
            (.unexpectedEndOfInput(expected: ">"), "Unexpected end of input, expected >"),
            (.duplicateAttribute(name: "a"), "Duplicate attribute: a"),
            (.invalidNamespaceName("no iri"), "Namespace name is not an IRI reference: no iri"),
            (.namespaceConstraint(.prefixDeclared, name: "p:a"), "Namespace constraint \(W3C.XML.Namespace.Constraint.prefixDeclared.rawValue) broken by: p:a"),
            (.multipleRootElements, "Multiple root elements found"),
            (.missingRootElement, "Missing root element"),
            (.externalEntity("e"), "External entity reference is not resolved: &e;"),
            (.recursiveEntity("e"), "Recursive entity reference: &e;"),
            (.entityDepthExceeded(limit: 3), "Entity references nested deeper than 3"),
            (.entityExpansionExceeded(limit: 4), "Entity expansion exceeds 4 bytes"),
            (.unsupportedEncoding("EBCDIC"), "Encoding is not supported: EBCDIC"),
            (.encodingMismatch(stated: "UTF-8", found: .utf16be), "Encoding is stated as UTF-8 but the bytes are utf16be"),
            (.invalidBytes(.ascii), "Bytes are invalid in ascii"),
            (.forbiddenCharacter("\u{1F}"), "Character is not allowed in XML: U+1F"),
            (.whitespaceBeforeDeclaration, "White space before the XML declaration"),
        ] as [(Reason, String)]
    )
    func `each reason has its own sentence`(reason: Reason, sentence: String) {
        #expect(reason.description == sentence)
    }
}
