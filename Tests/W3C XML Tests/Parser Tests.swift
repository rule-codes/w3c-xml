import Byte
import Testing

@testable import W3C_XML

@Suite
struct `Parser Tests` {
    @Test
    func `Parse simple element`() throws {
        let doc = try W3C.XML.Document("<root/>")
        #expect(doc.root.name.local == "root")
        #expect(doc.root.content.isEmpty)
    }

    @Test
    func `Parse element with text`() throws {
        let doc = try W3C.XML.Document("<root>Hello</root>")
        #expect(doc.root.name.local == "root")
        #expect(doc.root.textContent == "Hello")
    }

    @Test
    func `Parse element with attributes`() throws {
        let doc = try W3C.XML.Document(#"<root id="123" class="test"/>"#)
        #expect(doc.root.name.local == "root")
        #expect(doc.root.attribute("id") == "123")
        #expect(doc.root.attribute("class") == "test")
    }

    @Test
    func `Parse nested elements`() throws {
        let doc = try W3C.XML.Document(
            """
            <root>
                <child1>First</child1>
                <child2>Second</child2>
            </root>
            """
        )
        #expect(doc.root.children.count == 2)
        #expect(doc.root.child("child1")?.textContent == "First")
        #expect(doc.root.child("child2")?.textContent == "Second")
    }

    @Test
    func `Parse with XML declaration`() throws {
        let doc = try W3C.XML.Document(
            """
            <?xml version="1.0" encoding="UTF-8"?>
            <root/>
            """
        )
        #expect(doc.declaration?.version == .v1_0)
        #expect(doc.declaration?.encoding == "UTF-8")
    }

    @Test
    func `Parse with namespace`() throws {
        let doc = try W3C.XML.Document(
            """
            <root xmlns="http://example.com" xmlns:ex="http://example.com/ex">
                <ex:child/>
            </root>
            """
        )
        #expect(doc.root.namespaces.count == 2)
        #expect(doc.root.namespaces[0].uri?.value == "http://example.com")
        #expect(doc.root.namespaces[1].prefix == "ex")
    }

    @Test
    func `Empty default namespace declaration undeclares it`() throws {
        let doc = try W3C.XML.Document(#"<root xmlns=""/>"#)
        #expect(doc.root.namespaces == [W3C.XML.Namespace(prefix: nil, uri: nil)])
    }

    @Test
    func `Relative namespace name is kept`() throws {
        let doc = try W3C.XML.Document(#"<root xmlns:my="myNS"/>"#)
        #expect(doc.root.namespaces.first?.uri?.value == "myNS")
    }

    @Test
    func `Namespace name that is not an IRI reference is a parse error`() {
        let error = #expect(throws: W3C.XML.Parse.Error.self) {
            _ = try W3C.XML.Document(#"<root xmlns:ex="not an iri"/>"#)
        }
        #expect(error?.reason == .invalidNamespaceName("not an iri"))
    }

    @Test
    func `Parse CDATA section`() throws {
        let doc = try W3C.XML.Document("<root><![CDATA[<script>alert('hi')</script>]]></root>")
        if case .cdata(let text) = doc.root.content.first {
            #expect(text == "<script>alert('hi')</script>")
        } else {
            Issue.record("Expected CDATA content")
        }
    }

    @Test
    func `Parse comment`() throws {
        let doc = try W3C.XML.Document("<root><!--This is a comment--></root>")
        if case .comment(let text) = doc.root.content.first {
            #expect(text == "This is a comment")
        } else {
            Issue.record("Expected comment content")
        }
    }

    @Test
    func `Parse processing instruction`() throws {
        let doc = try W3C.XML.Document(
            """
            <?xml-stylesheet type="text/xsl" href="style.xsl"?>
            <root/>
            """
        )
        #expect(doc.prologue == [.instruction(W3C.XML.Instruction(target: "xml-stylesheet", data: "type=\"text/xsl\" href=\"style.xsl\""))])
    }

    @Test
    func `Parse entity references`() throws {
        let doc = try W3C.XML.Document("<root>&lt;&gt;&amp;&apos;&quot;</root>")
        #expect(doc.root.textContent == "<>&'\"")
    }

    @Test
    func `Parse numeric character references`() throws {
        let doc = try W3C.XML.Document("<root>&#60;&#x3E;</root>")
        #expect(doc.root.textContent == "<>")
    }
}

extension `Parser Tests` {
    @Suite
    struct `Error Handling` {
        @Test
        func `Reject unclosed element`() {
            #expect(throws: (any Swift::Error).self) {
                _ = try W3C.XML.Document("<root>")
            }
        }

        @Test
        func `Reject mismatched tags`() {
            #expect(throws: (any Swift::Error).self) {
                _ = try W3C.XML.Document("<root></other>")
            }
        }

        @Test
        func `Truncated inputs report a typed parse error without terminating`() {

            let document = #"<root id="value"><child>text</child></root>"#
            for length in 0..<document.count {
                let truncated = String(document.prefix(length))
                #expect(throws: W3C.XML.Parse.Error.self, "input: \(truncated)") {
                    _ = try W3C.XML.Document(truncated)
                }
            }
        }

        @Test
        func `Input truncated before an attribute value reports a typed parse error`() {
            #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document("<root attr=")
            }
            #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document(#"<root attr=""#)
            }
        }

        @Test
        func `Reject missing root element`() {
            #expect(throws: (any Swift::Error).self) {
                _ = try W3C.XML.Document("")
            }
        }

        @Test
        func `Reject multiple root elements`() {
            #expect(throws: (any Swift::Error).self) {
                _ = try W3C.XML.Document("<a/><b/>")
            }
        }

        @Test
        func `Reject unterminated comment`() {
            #expect(throws: (any Swift::Error).self) {
                _ = try W3C.XML.Document("<root><!-- unterminated</root>")
            }
        }

        @Test
        func `Reject unterminated CDATA`() {
            #expect(throws: (any Swift::Error).self) {
                _ = try W3C.XML.Document("<root><![CDATA[unterminated</root>")
            }
        }

        @Test
        func `Reject unterminated attribute value`() {
            #expect(throws: (any Swift::Error).self) {
                _ = try W3C.XML.Document(#"<root attr="unterminated>"#)
            }
        }

        @Test
        func `Reject invalid entity reference`() {
            #expect(throws: (any Swift::Error).self) {
                _ = try W3C.XML.Document("<root>&invalid;</root>")
            }
        }

        @Test
        func `Reject unterminated entity reference`() {
            #expect(throws: (any Swift::Error).self) {
                _ = try W3C.XML.Document("<root>&amp</root>")
            }
        }

        @Test
        func `Reject invalid numeric character reference`() {
            #expect(throws: (any Swift::Error).self) {
                _ = try W3C.XML.Document("<root>&#xZZZ;</root>")
            }
        }

        @Test
        func `Reject less-than in attribute value`() {
            #expect(throws: (any Swift::Error).self) {
                _ = try W3C.XML.Document(#"<root attr="a<b"/>"#)
            }
        }

        @Test
        func `Reject duplicate attributes`() {
            #expect(throws: (any Swift::Error).self) {
                _ = try W3C.XML.Document(#"<root id="1" id="2"/>"#)
            }
        }

        @Test
        func `Reject invalid element name starting with number`() {
            #expect(throws: (any Swift::Error).self) {
                _ = try W3C.XML.Document("<123/>")
            }
        }

        @Test
        func `Reject unterminated processing instruction`() {
            #expect(throws: (any Swift::Error).self) {
                _ = try W3C.XML.Document("<?xml version=\"1.0\"")
            }
        }

        @Test
        func `Reject invalid XML declaration`() {
            #expect(throws: (any Swift::Error).self) {
                _ = try W3C.XML.Document("<?xml version=\"2.0\"?><root/>")
            }
        }

        @Test
        func `Reject double hyphen in comment`() {
            #expect(throws: (any Swift::Error).self) {
                _ = try W3C.XML.Document("<root><!-- -- --></root>")
            }
        }

        @Test
        func `Reject text before root element`() {
            #expect(throws: (any Swift::Error).self) {
                _ = try W3C.XML.Document("text<root/>")
            }
        }
    }
}

enum `W3C.XML.Encoder Tests` {}

extension `W3C.XML.Encoder Tests` {
    @Suite
    struct Test {
        @Test
        func `Encode empty element`() throws {
            let element = W3C.XML.Element(name: "root")
            let output = String(decoding: try element.encode(), as: UTF8.self)
            #expect(output == "<root/>")
        }

        @Test
        func `Encode element with text`() throws {
            let element = W3C.XML.Element(name: "root", content: [.text("Hello")])
            let output = String(decoding: try element.encode(), as: UTF8.self)
            #expect(output == "<root>Hello</root>")
        }

        @Test
        func `Encode escapes text entities`() throws {
            let element = W3C.XML.Element(name: "root", content: [.text("<>&")])
            let output = String(decoding: try element.encode(), as: UTF8.self)
            #expect(output == "<root>&lt;&gt;&amp;</root>")
        }

        @Test
        func `Encode escapes attribute entities`() throws {
            let element = W3C.XML.Element(
                name: "root",
                attributes: [W3C.XML.Attribute(name: "a", value: "<&\"")]
            )
            let output = String(decoding: try element.encode(), as: UTF8.self)
            #expect(output.contains("&lt;"))
            #expect(output.contains("&amp;"))
            #expect(output.contains("&quot;"))
        }

        @Test
        func `Encode CDATA section`() throws {
            let element = W3C.XML.Element(name: "root", content: [.cdata("<script>")])
            let output = String(decoding: try element.encode(), as: UTF8.self)
            #expect(output == "<root><![CDATA[<script>]]></root>")
        }

        @Test
        func `Encode comment`() throws {
            let element = W3C.XML.Element(name: "root", content: [.comment("note")])
            let output = String(decoding: try element.encode(), as: UTF8.self)
            #expect(output == "<root><!--note--></root>")
        }

        @Test
        func `Encode namespace declaration`() throws {
            let element = W3C.XML.Element(
                name: "root",
                namespaces: [W3C.XML.Namespace(prefix: nil, uri: "http://example.com")]
            )
            let output = String(decoding: try element.encode(), as: UTF8.self)
            #expect(output.contains("xmlns=\"http://example.com\""))
        }

        @Test
        func `Encode prefixed namespace`() throws {
            let element = W3C.XML.Element(
                name: "root",
                namespaces: [W3C.XML.Namespace(prefix: "ex", uri: "http://example.com")]
            )
            let output = String(decoding: try element.encode(), as: UTF8.self)
            #expect(output.contains("xmlns:ex=\"http://example.com\""))
        }

        @Test
        func `Encode pretty print`() throws {
            let element = W3C.XML.Element(
                name: "root",
                content: [.element(W3C.XML.Element(name: "child"))]
            )
            let output = String(
                decoding: try element.encode(options: .init(prettyPrint: true)),
                as: UTF8.self
            )
            #expect(output.contains("\n"))
            #expect(output.contains("  "))
        }

        @Test
        func `Encode processing instruction`() throws {
            let element = W3C.XML.Element(
                name: "root",
                content: [.instruction(W3C.XML.Instruction(target: "php", data: "echo 1"))]
            )
            let output = String(decoding: try element.encode(), as: UTF8.self)
            #expect(output.contains("<?php echo 1?>"))
        }

        @Test
        func `Encode Unicode content`() throws {
            let element = W3C.XML.Element(name: "root", content: [.text("日本語 🎉")])
            let output = String(decoding: try element.encode(), as: UTF8.self)
            #expect(output.contains("日本語 🎉"))
        }
    }
}

extension `Parser Tests` {
    @Suite
    struct `Edge Case` {
        @Test
        func `Parse empty element with explicit close tag`() throws {
            let doc = try W3C.XML.Document("<root></root>")
            #expect(doc.root.content.isEmpty)
        }

        @Test
        func `Parse whitespace-only content`() throws {
            let doc = try W3C.XML.Document("<root>   \n\t  </root>")
            #expect(doc.root.textContent == "   \n\t  ")
        }

        @Test
        func `Parse mixed content`() throws {
            let doc = try W3C.XML.Document("<root>text<b>bold</b>more</root>")
            #expect(doc.root.content.count == 3)
            #expect(doc.root.textContent == "textmore")
            #expect(doc.root.child("b")?.textContent == "bold")
        }

        @Test
        func `Parse attribute with single quotes`() throws {
            let doc = try W3C.XML.Document("<root attr='value'/>")
            #expect(doc.root.attribute("attr") == "value")
        }

        @Test
        func `Parse empty attribute value`() throws {
            let doc = try W3C.XML.Document(#"<root attr=""/>"#)
            #expect(doc.root.attribute("attr")?.isEmpty == true)
        }

        @Test
        func `Parse multiple attributes`() throws {
            let doc = try W3C.XML.Document(#"<root a="1" b="2" c="3"/>"#)
            #expect(doc.root.attributes.count == 3)
            #expect(doc.root.attribute("a") == "1")
            #expect(doc.root.attribute("b") == "2")
            #expect(doc.root.attribute("c") == "3")
        }

        @Test
        func `Parse nested elements 10 deep`() throws {
            var xml = ""
            for _ in 0..<10 {
                xml += "<a>"
            }
            xml += "deep"
            for _ in 0..<10 {
                xml += "</a>"
            }
            let doc = try W3C.XML.Document(xml)
            #expect(doc.root.name.local == "a")
        }

        @Test
        func `Parse adjacent text nodes`() throws {

            let doc = try W3C.XML.Document("<root>a&amp;b</root>")
            #expect(doc.root.textContent == "a&b")
        }

        @Test
        func `Parse element with all content types`() throws {
            let doc = try W3C.XML.Document(
                """
                <root>
                    text
                    <child/>
                    <![CDATA[cdata]]>
                    <!--comment-->
                    <?pi data?>
                </root>
                """
            )
            #expect(doc.root.content.count >= 5)
        }
    }
}

extension `Parser Tests` {
    @Suite
    struct `W3C.XML Type Tests` {
        @Test
        func `Name parses prefix and local`() {
            let name = W3C.XML.Name("prefix:local")
            #expect(name.prefix == "prefix")
            #expect(name.local == "local")
            #expect(name.qualified == "prefix:local")
        }

        @Test
        func `Name without prefix`() {
            let name = W3C.XML.Name("local")
            #expect(name.prefix == nil)
            #expect(name.local == "local")
            #expect(name.qualified == "local")
        }

        @Test
        func `Namespace equality`() {
            let ns1 = W3C.XML.Namespace(prefix: "ex", uri: "http://example.com")
            let ns2 = W3C.XML.Namespace(prefix: "ex", uri: "http://example.com")
            #expect(ns1 == ns2)
        }

        @Test
        func `Attribute equality`() {
            let attr1 = W3C.XML.Attribute(name: "id", value: "123")
            let attr2 = W3C.XML.Attribute(name: "id", value: "123")
            #expect(attr1 == attr2)
        }

        @Test
        func `Content element accessor`() {
            let element = W3C.XML.Element(name: "child")
            let content = W3C.XML.Content.element(element)
            #expect(content.element?.name.local == "child")
            #expect(content.isElement)
        }

        @Test
        func `Element children filter`() {
            let element = W3C.XML.Element(
                name: "root",
                content: [
                    .element(W3C.XML.Element(name: "a")),
                    .text("text"),
                    .element(W3C.XML.Element(name: "b")),
                    .comment("comment"),
                ]
            )
            #expect(element.children.count == 2)
        }

        @Test
        func `Element subscript by name`() {
            let element = W3C.XML.Element(
                name: "root",
                content: [.element(W3C.XML.Element(name: "child", content: [.text("value")]))]
            )
            #expect(element["child"]?.textContent == "value")
            #expect(element["nonexistent"] == nil)
        }

        @Test
        func `Element subscript by index`() {
            let element = W3C.XML.Element(
                name: "root",
                content: [
                    .element(W3C.XML.Element(name: "first")),
                    .element(W3C.XML.Element(name: "second")),
                ]
            )
            #expect(element[0]?.name.local == "first")
            #expect(element[1]?.name.local == "second")
            #expect(element[99] == nil)
        }
    }
}

enum `W3C.XML Tests` {}

extension `W3C.XML Tests` {
    @Suite
    struct Test {
        @Test
        func `isWhitespace`() {
            #expect(W3C.XML.isWhitespace(Byte(bitPattern: 0x20)))
            #expect(W3C.XML.isWhitespace(Byte(bitPattern: 0x09)))
            #expect(W3C.XML.isWhitespace(Byte(bitPattern: 0x0A)))
            #expect(W3C.XML.isWhitespace(Byte(bitPattern: 0x0D)))
            #expect(!W3C.XML.isWhitespace(Byte(bitPattern: 0x41)))
        }

        @Test
        func `isNameStartChar ASCII`() {
            #expect(W3C.XML.isNameStartChar(Unicode.Scalar("A")))
            #expect(W3C.XML.isNameStartChar(Unicode.Scalar("Z")))
            #expect(W3C.XML.isNameStartChar(Unicode.Scalar("a")))
            #expect(W3C.XML.isNameStartChar(Unicode.Scalar("z")))
            #expect(W3C.XML.isNameStartChar(Unicode.Scalar("_")))
            #expect(W3C.XML.isNameStartChar(Unicode.Scalar(":")))
            #expect(!W3C.XML.isNameStartChar(Unicode.Scalar("0")))
            #expect(!W3C.XML.isNameStartChar(Unicode.Scalar("-")))
            #expect(!W3C.XML.isNameStartChar(Unicode.Scalar(".")))
        }

        @Test
        func `isNameChar includes digits and hyphen`() {
            #expect(W3C.XML.isNameChar(Unicode.Scalar("0")))
            #expect(W3C.XML.isNameChar(Unicode.Scalar("9")))
            #expect(W3C.XML.isNameChar(Unicode.Scalar("-")))
            #expect(W3C.XML.isNameChar(Unicode.Scalar(".")))
            #expect(W3C.XML.isNameChar(Unicode.Scalar("A")))
        }

        @Test
        func `isChar valid characters`() {
            #expect(W3C.XML.isChar(Unicode.Scalar(0x09)!))
            #expect(W3C.XML.isChar(Unicode.Scalar(0x0A)!))
            #expect(W3C.XML.isChar(Unicode.Scalar(0x0D)!))
            #expect(W3C.XML.isChar(Unicode.Scalar(0x20)!))
            #expect(W3C.XML.isChar(Unicode.Scalar("A")))
        }

        @Test
        func `isChar invalid characters`() {
            #expect(!W3C.XML.isChar(Unicode.Scalar(0x00)!))
            #expect(!W3C.XML.isChar(Unicode.Scalar(0x01)!))
            #expect(!W3C.XML.isChar(Unicode.Scalar(0x1F)!))
        }

        @Test
        func `Parse Unicode element name`() throws {
            let doc = try W3C.XML.Document("<日本語/>")
            #expect(doc.root.name.local == "日本語")
        }

        @Test
        func `Parse Unicode text content`() throws {
            let doc = try W3C.XML.Document("<root>日本語 🎉 émojis</root>")
            #expect(doc.root.textContent == "日本語 🎉 émojis")
        }
    }
}

extension `Parser Tests` {
    @Suite
    struct `Deep Nesting` {
        @Test
        func `Parse 1000-level deep nesting without stack overflow`() throws {
            var xml = ""
            for i in 0..<1000 {
                xml += "<level\(i)>"
            }
            xml += "deep"
            for i in (0..<1000).reversed() {
                xml += "</level\(i)>"
            }

            let doc = try W3C.XML.Document(xml, depth: 1000)
            #expect(doc.root.name.local == "level0")

            var current: W3C.XML.Element? = doc.root
            for i in 1..<1000 {
                current = current?.child("level\(i)")
                #expect(current != nil, "Missing level\(i)")
            }
            #expect(current?.textContent == "deep")
        }

        @Test
        func `Parse 500-level deep nesting with attributes`() throws {
            var xml = ""
            for i in 0..<500 {
                xml += #"<level\#(i) id="\#(i)">"#
            }
            xml += "bottom"
            for i in (0..<500).reversed() {
                xml += "</level\(i)>"
            }

            let doc = try W3C.XML.Document(xml, depth: 500)
            #expect(doc.root.attribute("id") == "0")

            var current: W3C.XML.Element? = doc.root
            for i in 1..<500 {
                current = current?.child("level\(i)")
                #expect(current?.attribute("id") == "\(i)")
            }
        }

        @Test
        func `Depth limit is enforced`() {
            var xml = ""
            for i in 0..<600 {
                xml += "<a\(i)>"
            }
            xml += "x"
            for i in (0..<600).reversed() {
                xml += "</a\(i)>"
            }

            #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document(xml, depth: 500)
            }
        }

        @Test
        func `Custom depth limit via W3C.XML.Document`() throws {
            let depth = 37
            var xml = ""
            for _ in 0..<depth {
                xml += "<a>"
            }
            xml += "<inner/>"
            for _ in 0..<depth {
                xml += "</a>"
            }

            let doc = try W3C.XML.Document(xml, depth: 10000)
            #expect(doc.root.name.local == "a")
        }
    }
}

extension `Parser Tests` {
    @Suite
    struct `Round-trip` {
        @Test
        func `Round-trip simple document`() throws {
            let original = "<root/>"
            let doc = try W3C.XML.Document(original)
            let bytes = try doc.root.encode()
            let output = String(decoding: bytes, as: UTF8.self)
            #expect(output == original)
        }

        @Test
        func `Round-trip document with content`() throws {
            let original = try W3C.XML.Document(
                """
                <?xml version="1.0"?>
                <root>
                    <child id="1">First</child>
                    <child id="2">Second</child>
                </root>
                """
            )

            let bytes = try original.encode()
            let reparsed = try W3C.XML.Document(bytes)

            #expect(reparsed.declaration?.version == .v1_0)
            #expect(reparsed.root.name.local == "root")
            #expect(reparsed.root.children.count == 2)
        }

        @Test
        func `Round-trip preserves entities`() throws {
            let doc = try W3C.XML.Document("<root>&lt;&gt;&amp;</root>")
            let bytes = try doc.root.encode()
            let reparsed = try W3C.XML.Document(bytes)
            #expect(reparsed.root.textContent == "<>&")
        }

        @Test
        func `Round-trip preserves CDATA`() throws {
            let doc = try W3C.XML.Document("<root><![CDATA[<script>]]></root>")
            let bytes = try doc.root.encode()
            let output = String(decoding: bytes, as: UTF8.self)
            #expect(output.contains("<![CDATA["))
        }

        @Test
        func `Round-trip preserves namespaces`() throws {
            let doc = try W3C.XML.Document(#"<root xmlns="http://example.com" xmlns:ex="http://ex.com"/>"#)
            let bytes = try doc.root.encode()
            let output = String(decoding: bytes, as: UTF8.self)
            #expect(output.contains("xmlns=\"http://example.com\""))
            #expect(output.contains("xmlns:ex=\"http://ex.com\""))
        }
    }
}
