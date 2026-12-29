import Testing

@testable import W3C_XML

extension `W3C.XML.Encoder Tests` {
    @Suite
    struct `Quotes in text` {
        @Test
        func `are written as they are by default`() throws {
            let element = W3C.XML.Element(name: "root", content: [.text(#"a'b"c"#)])
            #expect(String(decoding: try element.encode(), as: UTF8.self) == #"<root>a'b"c</root>"#)
        }

        @Test
        func `are escaped when escapeQuotesInText is set and parse back`() throws {
            let element = W3C.XML.Element(name: "root", content: [.text(#"a'b"c&d"#)])
            let output = String(decoding: try element.encode(options: .init(escapeQuotesInText: true)), as: UTF8.self)
            #expect(output == "<root>a&apos;b&quot;c&amp;d</root>")
            #expect(try W3C.XML.Document(output).root.textContent == #"a'b"c&d"#)
        }
    }
}
