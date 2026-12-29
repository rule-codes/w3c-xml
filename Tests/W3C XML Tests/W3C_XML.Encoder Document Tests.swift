import Testing

import W3C_XML

extension `W3C.XML.Encoder Tests` {
    @Suite
    struct `Whole documents` {

        static let document = W3C.XML.Document(
            declaration: W3C.XML.Declaration(encoding: "utf-8", standalone: true),
            doctype: W3C.XML.Doctype(name: "p:r", publicID: "-//P", systemID: "r.dtd", internalSubset: "<!ENTITY e 'x'>"),
            root: W3C.XML.Element(
                name: "p:r",
                attributes: [W3C.XML.Attribute(name: "a", value: "<&\"'>\t\n\r")],
                content: [
                    .element(W3C.XML.Element(name: "c", content: [.element(W3C.XML.Element(name: "d"))])),
                    .element(W3C.XML.Element(name: "t", content: [.text("<&>\r")])),
                ],
                namespaces: [W3C.XML.Namespace(prefix: "p", uri: "urn:p"), W3C.XML.Namespace(prefix: nil, uri: nil)]
            ),
            prologue: [.comment("before"), .instruction(W3C.XML.Instruction(target: "p"))],
            epilogue: [.comment("after"), .instruction(W3C.XML.Instruction(target: "q", data: "z"))]
        )

        @Test
        func `writes every part of a document without a line between`() throws {
            #expect(
                String(decoding: try Self.document.encode(), as: UTF8.self)
                    == """
                    <?xml version="1.0" encoding="utf-8" standalone="yes"?>\
                    <!DOCTYPE p:r PUBLIC "-//P" "r.dtd" [<!ENTITY e 'x'>]>\
                    <!--before--><?p?>\
                    <p:r xmlns:p="urn:p" xmlns="" a="&lt;&amp;&quot;'>&#9;&#10;&#13;">\
                    <c><d/></c><t>&lt;&amp;&gt;&#13;</t></p:r>\
                    <!--after--><?q z?>
                    """
            )
        }

        @Test
        func `writes each part on its own line, indented by its depth`() throws {
            let options = W3C.XML.Options(prettyPrint: true, indent: "\t", escapeApostrophe: true, emptyElementForm: .startAndEndTags)
            #expect(
                String(decoding: try Self.document.encode(options: options), as: UTF8.self)
                    == """
                    <?xml version="1.0" encoding="utf-8" standalone="yes"?>
                    <!DOCTYPE p:r PUBLIC "-//P" "r.dtd" [<!ENTITY e 'x'>]>
                    <!--before-->
                    <?p?>
                    <p:r xmlns:p="urn:p" xmlns="" a="&lt;&amp;&quot;&apos;>&#9;&#10;&#13;">
                    \t<c>
                    \t\t<d></d>
                    \t</c>
                    \t<t>&lt;&amp;&gt;&#13;</t>
                    </p:r>
                    <!--after-->
                    <?q z?>
                    """
            )
        }

        @Test
        func `leaves out the declaration when it is not wanted, and writes a system identifier alone`() throws {
            let document = W3C.XML.Document(
                declaration: W3C.XML.Declaration(standalone: false),
                doctype: W3C.XML.Doctype(name: "r", systemID: "r.dtd"),
                root: W3C.XML.Element(name: "r")
            )
            #expect(
                String(decoding: try document.encode(), as: UTF8.self)
                    == "<?xml version=\"1.0\" standalone=\"no\"?><!DOCTYPE r SYSTEM \"r.dtd\"><r/>"
            )
            #expect(
                String(decoding: try document.encode(options: W3C.XML.Options(includeDeclaration: false)), as: UTF8.self)
                    == "<!DOCTYPE r SYSTEM \"r.dtd\"><r/>"
            )
        }
    }
}
