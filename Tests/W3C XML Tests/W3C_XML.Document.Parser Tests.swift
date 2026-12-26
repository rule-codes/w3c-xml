import Byte
import Testing

@testable import W3C_XML

enum `W3C.XML.Document.Parser Tests` {}

extension `W3C.XML.Document.Parser Tests` {
    @Suite
    struct `Strings and bytes` {
        @Test
        func `bytes with two roots are refused like a string`() {
            let first = #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document(Array("<a/><b/>".utf8))
            }
            #expect(first?.reason == .multipleRootElements)
            let second = #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document("<a/><b/>")
            }
            #expect(second?.reason == .multipleRootElements)
        }

        @Test
        func `bytes keep the prologue and epilogue`() throws {
            let doc = try W3C.XML.Document(Array("<?xml version=\"1.0\"?><?pi data?><!--c--><a/><!--d-->".utf8))
            #expect(doc.declaration?.version == .v1_0)
            #expect(doc.prologue == [.instruction(W3C.XML.Instruction(target: "pi", data: "data")), .comment("c")])
            #expect(doc.epilogue == [.comment("d")])
        }

        @Test
        func `a UTF-8 byte order mark before the document is skipped`() throws {
            let bytes: [UInt8] = [0xEF, 0xBB, 0xBF] + Array("<?xml version=\"1.0\"?><a/>".utf8)
            let doc = try W3C.XML.Document(bytes)
            #expect(doc.declaration?.version == .v1_0)
            #expect(doc.root.name.local == "a")
            #expect(try W3C.XML.Document("\u{FEFF}<a/>").root.name.local == "a")
        }

        @Test
        func `text after the root is refused`() {
            #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document("<a/>text")
            }
        }

        @Test
        func `a malformed XML declaration reports its own error`() {
            let error = #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document(#"<?xml version="2.0"?><a/>"#)
            }
            #expect(error?.reason == .expected("XML version number (1. and digits)"))
        }
    }

    @Suite
    struct `Without a position` {
        @Test
        func `the document is the one the throwing parse gives`() throws {
            let bytes = Array("<?xml version=\"1.0\"?><a b=\"c\">text</a>".utf8)
            #expect(W3C.XML.Document.Parser().document(of: bytes) == (try W3C.XML.Document(bytes)))
        }

        @Test
        func `bytes that hold no document give nil`() {
            #expect(W3C.XML.Document.Parser().document(of: Array("<a/><b/>".utf8)) == nil)
            #expect(W3C.XML.Document.Parser(depth: 1).document(of: Array("<a><b/></a>".utf8)) == nil)
        }
    }

    @Suite
    struct `Input` {
        @Test
        func `a parsed document takes the whole input`() throws {
            var input = ArraySlice([Byte](utf8: #"<!DOCTYPE a [<!ENTITY e "x">]><a>&e;</a><!--end-->"#))
            let document = try W3C.XML.Document.Parser().parse(&input)
            #expect(document.root.textContent == "x")
            #expect(input.isEmpty)
        }

        @Test
        func `a refused document leaves the input as it was`() {
            let bytes = ArraySlice([Byte](utf8: "<a/><b/>"))
            var input = bytes
            let error = #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document.Parser().parse(&input)
            }
            #expect(error?.reason == .multipleRootElements)
            #expect(input == bytes)
        }

        @Test
        func `the parser holds its limit on depth`() {
            var input = ArraySlice([Byte](utf8: "<a><b/></a>"))
            let error = #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document.Parser(depth: 1).parse(&input)
            }
            #expect(error?.reason == .depthExceeded(limit: 1))
        }
    }

    @Suite
    struct `Prologue` {
        @Test
        func `a DOCTYPE is parsed into the document`() throws {
            let doc = try W3C.XML.Document(
                #"<?xml version="1.0"?><!DOCTYPE note SYSTEM "note.dtd"><note/>"#
            )
            #expect(doc.doctype == W3C.XML.Doctype(name: "note", systemID: "note.dtd"))
            #expect(doc.root.name.local == "note")
        }

        @Test
        func `a DOCTYPE with an internal subset is parsed`() throws {
            let doc = try W3C.XML.Document("<!DOCTYPE a [<!ELEMENT a (#PCDATA)><!-- ] --><!ATTLIST a b CDATA ']'>]><a/>")
            #expect(doc.doctype?.name == "a")
            #expect(doc.doctype?.internalSubset == "<!ELEMENT a (#PCDATA)><!-- ] --><!ATTLIST a b CDATA ']'>")
        }

        @Test
        func `comments before the root are kept in order`() throws {
            let doc = try W3C.XML.Document("<!--one--><?pi?><!--two--><a/>")
            #expect(doc.prologue == [.comment("one"), .instruction(W3C.XML.Instruction(target: "pi")), .comment("two")])
        }

        @Test
        func `a second DOCTYPE is refused`() {
            #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document("<!DOCTYPE a><!DOCTYPE a><a/>")
            }
        }
    }

    @Suite
    struct `Long text` {
        @Test
        func `a million references in one text node parse`() throws {
            let count = 1_000_001
            let doc = try W3C.XML.Document("<a>" + String(repeating: "&lt;", count: count) + "</a>")
            #expect(doc.root.textContent.utf8.count == count)
        }
    }
}
