import Byte
import Testing

@testable import W3C_XML

enum `W3C.XML.Parse.Attribute Tests` {}

extension `W3C.XML.Parse.Attribute Tests` {
    @Suite
    struct `Well-formedness` {
        @Test
        func `an attribute without white space before it is an error`() {
            #expect {
                try W3C.XML.Document("<a b='1'c='2'/>")
            } throws: { error in
                (error as? W3C.XML.Parse.Error)?.reason == .expected("white space before an attribute")
            }
        }

        @Test(arguments: ["xmlns", "xmlns:p", "b"])
        func `an attribute stands once in a tag, a namespace declaration too`(_ name: String) {
            #expect {
                try W3C.XML.Document("<a \(name)='u' \(name)='v'/>")
            } throws: { error in
                (error as? W3C.XML.Parse.Error)?.reason == .duplicateAttribute(name: name)
            }
        }

        @Test
        func `white space may stand before the end of a tag`() throws {
            #expect(try W3C.XML.Document("<a b='1'\n c='2' ><b /></a>").root.attribute("c") == "2")
        }
    }

    @Suite
    struct `UTF-8 values` {
        @Test
        func `a non-ASCII attribute value decodes as UTF-8`() throws {
            let doc = try W3C.XML.Document(#"<root name="café ✓ 𝄞"/>"#)
            #expect(doc.root.attribute("name") == "café ✓ 𝄞")
        }

        @Test
        func `a non-ASCII attribute value decodes as UTF-8 from bytes`() throws {
            let doc = try W3C.XML.Document(Array(#"<root name="é&amp;é"/>"#.utf8))
            #expect(doc.root.attribute("name") == "é&é")
        }

        @Test
        func `text content decodes as UTF-8`() throws {
            var input = [Byte](utf8: "é&lt;ü")[...]
            let text = try W3C.XML.Parse.TextContent<ArraySlice<Byte>>().parse(&input)
            #expect(text == "é<ü")
        }
    }
}
