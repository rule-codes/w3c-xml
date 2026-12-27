import Byte
import Testing

@testable import W3C_XML

enum `W3C.XML.Parse.Error Tests` {}

private func failure(_ text: String) -> W3C.XML.Parse.Error? {
    do throws(W3C.XML.Parse.Error) {
        _ = try W3C.XML.Document(text)
        return nil
    } catch {
        return error
    }
}

private func position(_ offset: Int, line: UInt, column: Int) -> Lexer.Position {
    Lexer.Position(
        offset: Text.Position(_unchecked: Ordinal(UInt(offset))),
        location: Text.Location(
            line: Text.Line.Number(line),
            column: Text.Line.Column(_unchecked: Cardinal(UInt(column)))
        )
    )
}

private let lineEnds = ["\n", "\r\n", "\r"]

extension `W3C.XML.Parse.Error Tests` {
    @Suite
    struct `Position` {
        typealias Reason = W3C.XML.Parse.Error.Reason

        static let content: [(text: String, distance: Int, reason: Reason)] = [
            ("<1/>", 1, .invalidName),
            ("<b é/>", 5, .expected("=")),
            ("<b é=1/>", 6, .expected("\" or '")),
            ("<b é=\"1\" é=\"2\"/>", 10, .duplicateAttribute(name: "é")),
            ("<b a=\"é<\"/>", 8, .expected("valid attribute character (not <)")),
            ("<b xmlns=\"no iri\"/>", 3, .invalidNamespaceName("no iri")),
            ("<b/ >", 3, .expected(">")),
            ("é&other;", 2, .unknownEntity("other")),
            ("é&#xD800;", 2, .invalidCharacterReference("&#x55296;")),
            ("é&#xZZ;", 2, .invalidCharacterReference("&#x...")),
            ("&#;", 0, .invalidCharacterReference("&#;")),
            ("&amp</r>", 4, .expected(";")),
            ("&×;", 1, .invalidName),
            ("é]]>", 2, .expected("</")),
            ("<!--é-- -->", 8, .expected("> after --")),
            ("<?xml é?>", 2, .expected("processing instruction target (not 'xml')")),
            ("<b", 2, .unexpectedEndOfInput(expected: "> or />")),
            ("<b a=\"é", 8, .unexpectedEndOfInput(expected: "\"")),
            ("<", 1, .unexpectedEndOfInput(expected: "name")),
            ("<!--é", 6, .unexpectedEndOfInput(expected: "-->")),
            ("<![CDATA[é", 11, .unexpectedEndOfInput(expected: "]]>")),
            ("é", 2, .expected("</")),
            ("<b a×='1'/>", 4, .expected("=")),
            ("<?é:b c?>", 2, .namespaceConstraint(.noColon, name: "é:b")),
            ("<?p é", 6, .unexpectedEndOfInput(expected: "?>")),
            ("<!--é-", 7, .unexpectedEndOfInput(expected: "-->")),
            ("&", 1, .unexpectedEndOfInput(expected: "entity or character reference")),
            ("&#x;", 0, .invalidCharacterReference("&#x;")),
            ("&#a;", 0, .invalidCharacterReference("&#...")),
            ("&#6a;", 0, .invalidCharacterReference("&#...")),
            ("&#x4g;", 0, .invalidCharacterReference("&#x...")),
            ("&#0;", 0, .invalidCharacterReference("&#0;")),
            ("&#65", 4, .expected(";")),
        ]

        @Test(arguments: lineEnds)
        func `an error in content is where the mistake stands`(lineEnd: String) {
            let before = "<r é='ü'>世😀\(lineEnd)ü"
            for example in Self.content {
                let error = failure(before + example.text)
                let expected = position(before.utf8.count + example.distance, line: 2, column: 3 + example.distance)
                #expect(error == W3C.XML.Parse.Error(reason: example.reason, position: expected), "\(example.text)")
            }
        }

        static let documents: [(text: String, distance: Int, reason: Reason)] = [
            ("", 0, .missingRootElement),
            ("é", 0, .expected("<")),
            ("<!é>", 0, .expected("comment or DOCTYPE")),
            ("<é/><b/>", 5, .multipleRootElements),
            ("<é/>é", 5, .expected("end of input")),
            ("<!DOCTYPE é><!DOCTYPE é><é/>", 13, .expected("one DOCTYPE")),
            ("<!DOCTYPE é", 12, .expected(">")),
            ("<!DOCTYPE é [", 14, .unexpectedEndOfInput(expected: "]")),
            ("<!DOCTYPE é [é]><é/>", 14, .expected("markup declaration in the internal subset")),
            ("<!DOCTYPE é [<!ENTITY>]><é/>", 22, .expected("whitespace")),
            ("<!DOCTYPE é [<!ENTITY é->]><é/>", 26, .expected("whitespace")),
            ("<!DOCTYPE é [<!ENTITY aé× 'x'>]><é/>", 26, .invalidName),
            ("<!DOCTYPE é [<!ENTITY é x>]><é/>", 26, .expected("entity value or external ID")),
            ("<!DOCTYPE é [<!ENTITY é 'é%p;'>]><é/>", 29, .expected("no parameter-entity reference inside an internal-subset declaration")),
            ("<!DOCTYPE é [<!ENTITY é 'é&#0;'>]><é/>", 29, .invalidCharacterReference("&#0;")),
            ("<!DOCTYPE é [<!ENTITY é 'é&a×;'>]><é/>", 31, .invalidName),
            ("<!DOCTYPE é [<!ENTITY é 'é&a'>]><é/>", 29, .expected(";")),
            ("<!DOCTYPE é [<!ENTITY é 'x' é>]><é/>", 30, .expected("> after entity declaration")),
            ("<!DOCTYPE é [<!ELEMENT é]><é/>", 26, .unexpectedEndOfInput(expected: ">")),
            ("<!DOCTYPE é SYSTEM é>", 20, .expected("\" or '")),
            ("<!DOCTYPE é SYSTEM 'é", 23, .unexpectedEndOfInput(expected: "'")),
            ("<!DOCTYPE é [%é]><é/>", 17, .expected(";")),
            ("<!DOCTYPE é [<!ENTITY é:b 'x'>]><é/>", 23, .namespaceConstraint(.noColon, name: "é:b")),
            ("<!DOCTYPE é [<!ENTITY é 'é&é é;'>]><é/>", 32, .invalidName),
            ("<!DOCTYPE é [<!ATTLIST é]><é/>", 26, .unexpectedEndOfInput(expected: ">")),
            ("<!DOCTYPE é [<!ATTLIST é b]><é/>", 28, .expected("whitespace")),
            ("<!DOCTYPE é [<!ATTLIST é b >]><é/>", 29, .expected("attribute type")),
            ("<!DOCTYPE é [<!ATTLIST é b CDAT 'x'>]><é/>", 29, .expected("attribute type")),
            ("<!DOCTYPE é [<!ATTLIST é b (é|) 'x'>]><é/>", 33, .invalidName),
            ("<!DOCTYPE é [<!ATTLIST é b (é×) 'x'>]><é/>", 30, .invalidName),
            ("<!DOCTYPE é [<!ATTLIST é b (é]><é/>", 32, .expected("| or )")),
            ("<!DOCTYPE é [<!ATTLIST é b (é é) 'x'>]><é/>", 33, .expected("| or )")),
            ("<!DOCTYPE é [<!ATTLIST é b CDATA '<'>]><é/>", 36, .expected("valid attribute character (not <)")),
            ("<!DOCTYPE é [%p;<!ATTLIST é b CDATA 'é<'>]><é/>", 41, .expected("no < in an attribute value")),
            ("<!DOCTYPE é [<!ELEMENT é EMPTY]><é/>", 32, .unexpectedEndOfInput(expected: ">")),
            ("<!DOCTYPE é [<!ELEMENT é ANYé>]><é/>", 30, .expected("> after element declaration")),
            ("<!DOCTYPE é [<!ELEMENT é é>]><é/>", 27, .expected("content specification")),
            ("<!DOCTYPE é [<!ELEMENT é;x (é)>]><é/>", 24, .invalidName),
            ("<!DOCTYPE é [<!ELEMENT é (#PCDATA]><é/>", 35, .expected("| or )")),
            ("<!DOCTYPE é [<!ELEMENT é (#PCDATA|é)>]><é/>", 38, .expected(")*")),
            ("<!DOCTYPE é [<!ELEMENT é (é]><é/>", 30, .expected("|, a comma or )")),
            ("<!DOCTYPE é [<!ELEMENT é (é|é,é)>]><é/>", 33, .expected("one separator in a group")),
            ("<!DOCTYPE é [<!NOTATION é x>]><é/>", 28, .expected("external ID or public ID")),
            ("<!DOCTYPE é [<!NOTATION é:n SYSTEM 's'>]><é/>", 25, .namespaceConstraint(.noColon, name: "é:n")),
            ("<!DOCTYPE é [<!NOTATION n PUBLIC 'é'>]><é/>", 35, .expected("a character of a public identifier")),
        ]

        @Test(arguments: lineEnds)
        func `an error outside the root is where the mistake stands`(lineEnd: String) {
            let before = "<!--世😀\(lineEnd)ü-->"
            for example in Self.documents {
                let error = failure(before + example.text)
                let expected = position(before.utf8.count + example.distance, line: 2, column: 6 + example.distance)
                #expect(error == W3C.XML.Parse.Error(reason: example.reason, position: expected), "\(example.text)")
            }
        }

        @Test(arguments: lineEnds)
        func `an error in the XML declaration points at the value`(lineEnd: String) {
            let version = failure("<?xml\(lineEnd)version='é'?><a/>")
            #expect(version?.position == position(5 + lineEnd.utf8.count + 8, line: 2, column: 9))
            let standalone = failure("<?xml version='1.0'\(lineEnd)standalone='é'?><a/>")
            #expect(standalone?.position == position(19 + lineEnd.utf8.count + 11, line: 2, column: 12))
        }

        @Test
        func `the depth limit points at the tag that passes it`() {
            let error = #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.fragment("<a>é\n<b/></a>", depth: 1)
            }
            #expect(error?.position == position(6, line: 2, column: 1))
        }

        @Test
        func `the offset counts a byte order mark and the column does not`() {
            var input = [Byte](utf8: "<x/>\u{FEFF}<a>\né</b>").dropFirst(4)
            let error = #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document.Parser().parse(&input)
            }
            #expect(error?.position == position(9, line: 2, column: 3))
            #expect(error?.opening == position(3, line: 1, column: 1))
        }

        @Test
        func `a malformed UTF-8 name points at its first byte`() {
            let error = #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document([0x3C, 0xE2, 0x82, 0x3E] as [UInt8])
            }
            #expect(error?.reason == .invalidBytes(.utf8))
            #expect(error?.position == position(1, line: 1, column: 2))
        }
    }

    @Suite
    struct `Mismatched tags` {
        @Test(arguments: lineEnds)
        func `the error holds both the end tag and its open tag`(lineEnd: String) {
            let end = lineEnd.utf8.count
            let error = failure("<é>世\(lineEnd)😀<b><c/>\(lineEnd)ü</d></é>")
            #expect(error?.reason == .mismatchedTags(open: "b", close: "d"))
            #expect(error?.opening == position(11 + end, line: 2, column: 5))
            #expect(error?.position == position(20 + 2 * end, line: 3, column: 3))
        }

        @Test
        func `the open tag is the parent's again after a child has closed`() {
            let error = failure("<a>\n<b></b></c>")
            #expect(error?.opening == position(0, line: 1, column: 1))
            #expect(error?.position == position(11, line: 2, column: 8))
        }

        @Test
        func `the description names both places`() {
            #expect(
                failure("<a>\n</b>").map { "\($0)" }
                    == "Mismatched tags: opened 'a' but closed 'b' at line 2, column 1 (byte 4), opened at line 1, column 1 (byte 0)"
            )
            #expect(failure("<a/>é").map { "\($0)" } == "Expected end of input at line 1, column 5 (byte 4)")
        }
    }

    @Suite
    struct `Entities` {
        static let subset = """
            <!DOCTYPE r [<!ENTITY open "é<b>"><!ENTITY nested "x&open;"><!ENTITY less "&#38;#60;é<"><!ENTITY loop "&loop;">
            <!ENTITY ext SYSTEM "e"><!ENTITY wide "世界世界世界"><!ENTITY none ""><!ENTITY other "&absent;">]>
            """

        @Test(arguments: lineEnds)
        func `an error in replacement text points at the reference`(lineEnd: String) {
            let before = "\(Self.subset)<r>&wide;\(lineEnd)ü&none;"
            for text in ["&open;", "&nested;", "&loop;", "&ext;", "&other;"] {
                let error = failure("\(before)\(text)</r>")
                #expect(error?.position == position(before.utf8.count, line: 3, column: 9), "\(text)")
            }
        }

        @Test(arguments: lineEnds)
        func `an error in an attribute's replacement text points at the reference`(lineEnd: String) {
            let before = "\(Self.subset)<r\(lineEnd)é='&wide;"
            let error = failure("\(before)&less;'/>")
            #expect(error?.reason == .expected("valid attribute character (not <)"))
            #expect(error?.position == position(before.utf8.count, line: 3, column: 11))
        }

        @Test(arguments: lineEnds)
        func `an error after references is where it is written`(lineEnd: String) {
            let root = Self.subset.utf8.count
            let before = "\(Self.subset)<r>&wide;&none;\(lineEnd)é&wide;"
            let error = failure("\(before)</s>")
            #expect(error?.reason == .mismatchedTags(open: "r", close: "s"))
            #expect(error?.position == position(before.utf8.count, line: 3, column: 9))
            #expect(error?.opening?.offset == Text.Position(_unchecked: Ordinal(UInt(root))))
        }
    }
}
