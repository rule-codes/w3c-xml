import Testing

import W3C_XML

@Suite
struct `W3C_XML.Encoder Empty Element Tests` {
    @Test
    func `is self-closing by default`() throws {
        let element = W3C.XML.Element(name: "root", content: [])
        #expect(String(decoding: try element.encode(), as: UTF8.self) == "<root/>")
    }

    @Test
    func `is written with a start and an end tag when startAndEndTags is set`() throws {
        let element = W3C.XML.Element(name: "root", attributes: [W3C.XML.Attribute(name: "a", value: "1")], content: [])
        let output = String(decoding: try element.encode(options: .init(emptyElementForm: .startAndEndTags)), as: UTF8.self)
        #expect(output == #"<root a="1"></root>"#)
        #expect(try W3C.XML.Document(output).root == element)
    }

    @Test
    func `both forms read back to the same element`() throws {
        let element = W3C.XML.Element(name: "root", content: [.element(W3C.XML.Element(name: "empty"))])
        let selfClosing = String(decoding: try element.encode(), as: UTF8.self)
        let startAndEnd = String(decoding: try element.encode(options: .init(emptyElementForm: .startAndEndTags)), as: UTF8.self)
        #expect(selfClosing == "<root><empty/></root>")
        #expect(startAndEnd == "<root><empty></empty></root>")
        #expect(try W3C.XML.Document(selfClosing).root == element)
        #expect(try W3C.XML.Document(startAndEnd).root == element)
    }

    @Test
    func `is written with a start and an end tag in pretty-printed output`() throws {
        let element = W3C.XML.Element(
            name: "root",
            content: [
                .element(W3C.XML.Element(name: "a")),
                .element(W3C.XML.Element(name: "b", content: [.text("x")])),
            ]
        )
        let options = W3C.XML.Options(prettyPrint: true, emptyElementForm: .startAndEndTags)
        let output = String(decoding: try element.encode(options: options), as: UTF8.self)
        #expect(output == "<root>\n  <a></a>\n  <b>x</b>\n</root>")
        #expect(try W3C.XML.Document(output).root.children.map(\.name.local) == ["a", "b"])
    }

    @Test
    func `is followed by the document encoder`() throws {
        let root = W3C.XML.Element(name: "root", content: [.element(W3C.XML.Element(name: "empty"))])
        let document = W3C.XML.Document(declaration: W3C.XML.Declaration(), root: root)
        let options = W3C.XML.Options(emptyElementForm: .startAndEndTags)
        let output = String(decoding: try document.encode(options: options), as: UTF8.self)
        #expect(output == #"<?xml version="1.0"?><root><empty></empty></root>"#)
        #expect(try W3C.XML.Document(output).root == root)

        let selfClosing = String(decoding: try document.encode(), as: UTF8.self)
        #expect(selfClosing == #"<?xml version="1.0"?><root><empty/></root>"#)
    }

    @Test
    func `is followed by the document encoder with pretty printing`() throws {
        let root = W3C.XML.Element(name: "root", content: [.element(W3C.XML.Element(name: "empty"))])
        let document = W3C.XML.Document(root: root)
        let options = W3C.XML.Options(prettyPrint: true, emptyElementForm: .startAndEndTags)
        let output = String(decoding: try document.encode(options: options), as: UTF8.self)
        #expect(output == "<root>\n  <empty></empty>\n</root>")
        #expect(try W3C.XML.Document(output).root.children == root.children)
    }
}
