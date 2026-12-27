import Byte
import Testing

@testable import W3C_XML

enum `W3C.XML.Entity Tests` {}

extension `W3C.XML.Entity Tests` {
    @Suite
    struct `Internal entity declarations` {
        @Test
        func `an internal entity is included in content`() throws {
            let doc = try W3C.XML.Document(#"<!DOCTYPE a [<!ENTITY name "World">]><a>Hello &name;!</a>"#)
            #expect(doc.root.textContent == "Hello World!")
        }

        @Test
        func `an internal entity is included in an attribute value as data`() throws {
            let doc = try W3C.XML.Document(#"<!DOCTYPE a [<!ENTITY q 'say "hi"'>]><a t="&q;"/>"#)
            #expect(doc.root.attribute("t") == #"say "hi""#)
        }

        @Test
        func `markup in replacement text becomes elements`() throws {
            let doc = try W3C.XML.Document(#"<!DOCTYPE a [<!ENTITY b "<b>bold</b>">]><a>&b;</a>"#)
            #expect(doc.root.child("b")?.textContent == "bold")
        }

        @Test
        func `nested references and character references expand`() throws {
            let doc = try W3C.XML.Document(#"<!DOCTYPE a [<!ENTITY x "&#233;"><!ENTITY y "&x;&x;">]><a>&y;</a>"#)
            #expect(doc.root.textContent == "éé")
        }

        @Test
        func `the XML 1.0 appendix D example expands as specified`() throws {
            let doc = try W3C.XML.Document(
                """
                <!DOCTYPE a [<!ENTITY example "<p>An ampersand (&#38;#38;) may be escaped
                numerically (&#38;#38;#38;) or with a general entity
                (&amp;amp;).</p>" >]><a>&example;</a>
                """
            )
            #expect(
                doc.root.child("p")?.textContent
                    == "An ampersand (&) may be escaped\nnumerically (&#38;) or with a general entity\n(&amp;)."
            )
        }

        @Test
        func `the first declaration of an entity is binding`() throws {
            let doc = try W3C.XML.Document(#"<!DOCTYPE a [<!ENTITY e "first"><!ENTITY e "second">]><a>&e;</a>"#)
            #expect(doc.root.textContent == "first")
        }

        @Test
        func `references in CDATA and comments are not expanded`() throws {
            let doc = try W3C.XML.Document(#"<!DOCTYPE a [<!ENTITY e "x">]><a><![CDATA[&e;]]><!--&e;--></a>"#)
            #expect(doc.root.content == [.cdata("&e;"), .comment("&e;")])
        }

        @Test
        func `an entity is included after each section that keeps its reference as text`() throws {
            let doc = try W3C.XML.Document(
                #"<!DOCTYPE a [<!ENTITY e "x">]><a><![CDATA['&e;']]>&e;<!-->'&e;'-->&e;<?p >'&e;'?>&e;</a>"#
            )
            #expect(
                doc.root.content == [
                    .cdata("'&e;'"), .text("x"), .comment(">'&e;'"), .text("x"),
                    .instruction(W3C.XML.Instruction(target: "p", data: ">'&e;'")), .text("x"),
                ]
            )
        }

        @Test
        func `an apostrophe in replacement text ends no attribute value`() throws {
            let doc = try W3C.XML.Document(#"<!DOCTYPE a [<!ENTITY q "it's">]><a t='&q;'/>"#)
            #expect(doc.root.attribute("t") == "it's")
        }

        @Test(arguments: [("lt", "<"), ("gt", ">"), ("amp", "&"), ("apos", "'"), ("quot", "\"")] as [(String, Unicode.Scalar)])
        func `the five predefined entities have their character`(name: String, scalar: Unicode.Scalar) {
            #expect(W3C.XML.Entity.predefined(name) == scalar)
        }

        @Test
        func `the same document parses from bytes`() throws {
            let doc = try W3C.XML.Document(Array(#"<!DOCTYPE a [<!ENTITY e "é">]><a>&e;</a>"#.utf8))
            #expect(doc.root.textContent == "é")
        }
    }

    @Suite
    struct `Entity failures` {
        @Test
        func `an undeclared entity is still unknown`() {
            let error = #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document(#"<!DOCTYPE a [<!ENTITY e "x">]><a>&other;</a>"#)
            }
            #expect(error?.reason == .unknownEntity("other"))
        }

        @Test
        func `an undeclared entity in a nested element is still unknown`() {
            let error = #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document(#"<!DOCTYPE a [<!ENTITY e "x">]><a><b>text &other;</b></a>"#)
            }
            #expect(error?.reason == .unknownEntity("other"))
        }

        @Test
        func `a recursive entity is refused`() {
            let error = #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document(#"<!DOCTYPE r [<!ENTITY a "&b;"><!ENTITY b "&a;">]><r>&a;</r>"#)
            }
            #expect(error?.reason == .recursiveEntity("a"))
        }

        @Test
        func `nesting deeper than the limit is refused`() {
            let error = #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document(
                    #"<!DOCTYPE r [<!ENTITY e1 "&e2;"><!ENTITY e2 "&e3;"><!ENTITY e3 "x">]><r>&e1;</r>"#,
                    limits: {
                        var limits = W3C.XML.Entity.Limits()
                        limits.depth = 2
                        return limits
                    }()
                )
            }
            #expect(error?.reason == .entityDepthExceeded(limit: 2))
        }

        @Test
        func `exponential expansion is stopped at the size limit`() {
            let document = """
                <!DOCTYPE r [
                <!ENTITY l0 "lol">
                <!ENTITY l1 "&l0;&l0;&l0;&l0;&l0;&l0;&l0;&l0;&l0;&l0;">
                <!ENTITY l2 "&l1;&l1;&l1;&l1;&l1;&l1;&l1;&l1;&l1;&l1;">
                <!ENTITY l3 "&l2;&l2;&l2;&l2;&l2;&l2;&l2;&l2;&l2;&l2;">
                <!ENTITY l4 "&l3;&l3;&l3;&l3;&l3;&l3;&l3;&l3;&l3;&l3;">
                <!ENTITY l5 "&l4;&l4;&l4;&l4;&l4;&l4;&l4;&l4;&l4;&l4;">
                <!ENTITY l6 "&l5;&l5;&l5;&l5;&l5;&l5;&l5;&l5;&l5;&l5;">
                <!ENTITY l7 "&l6;&l6;&l6;&l6;&l6;&l6;&l6;&l6;&l6;&l6;">
                <!ENTITY l8 "&l7;&l7;&l7;&l7;&l7;&l7;&l7;&l7;&l7;&l7;">
                <!ENTITY l9 "&l8;&l8;&l8;&l8;&l8;&l8;&l8;&l8;&l8;&l8;">
                ]><r>&l9;</r>
                """
            let error = #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document(
                    document,
                    limits: {
                        var limits = W3C.XML.Entity.Limits()
                        limits.expandedBytes = 10_000
                        return limits
                    }()
                )
            }
            #expect(error?.reason == .entityExpansionExceeded(limit: 10_000))
        }

        private static func stream(_ text: String, limits: W3C.XML.Entity.Limits) throws(W3C.XML.Parse.Error) {
            var reader = W3C.XML.Reader(limits: limits)
            reader.append([Byte](utf8: text))
            reader.finish()
            while try reader.next() != nil {}
        }

        @Test
        func `expansion may reach the size limit and not pass it`() throws {
            var limits = W3C.XML.Entity.Limits()
            for (text, bytes) in [
                (#"<!DOCTYPE a [<!ENTITY e "123">]><a>&e;&e;</a>"#, 6),
                (#"<!DOCTYPE a [<!ATTLIST a b CDATA "1234">]><a/>"#, 5),
            ] {
                limits.expandedBytes = bytes
                _ = try W3C.XML.Document(text, limits: limits)
                try Self.stream(text, limits: limits)
                limits.expandedBytes = bytes - 1
                let error = #expect(throws: W3C.XML.Parse.Error.self) {
                    _ = try W3C.XML.Document(text, limits: limits)
                }
                #expect(error?.reason == .entityExpansionExceeded(limit: bytes - 1))
                #expect(throws: try #require(error)) { try Self.stream(text, limits: limits) }
            }
        }

        @Test
        func `a total that no integer holds is over the limit`() {
            var limits = W3C.XML.Entity.Limits()
            limits.expandedBytes = .max
            var total = Int.max - 1
            #expect(throws: Never.self) { try limits.count(1, into: &total) }
            #expect(total == .max)
            #expect(throws: W3C.XML.Parse.Error.Reason.entityExpansionExceeded(limit: .max)) {
                try limits.count(1, into: &total)
            }
        }

        @Test(
            arguments: [
                ("<b", .unexpectedEndOfInput(expected: "> or />")), ("&e", .expected(";")), ("&;", .invalidName), ("&e e;", .expected(";")),
                ("<!-- &e;", .unexpectedEndOfInput(expected: "-->")), ("&close;", .expected("well-formed replacement text for entity close")),
            ] as [(String, W3C.XML.Parse.Error.Reason)]
        )
        func `a malformed document with entities is refused for its own mistake`(content: String, reason: W3C.XML.Parse.Error.Reason) {
            let error = #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document(#"<!DOCTYPE a [<!ENTITY e "x"><!ENTITY close "</x><x>">]><a>\#(content)"#)
            }
            #expect(error?.reason == reason)
        }

        @Test
        func `a quoted value without its end is refused at the end of the subset`() {
            var declarations = W3C.XML.Entity.Declarations()
            let subset = [Byte](utf8: "<!ENTITY e 'é")
            let fault = #expect(throws: W3C.XML.Parse.Fault.self) {
                try declarations.read(subset[...], isStandalone: false, limits: W3C.XML.Entity.Limits(), depth: 1)
            }
            #expect(fault?.reason == .unexpectedEndOfInput(expected: "'"))
            #expect(fault?.offset == subset.count)
        }

        @Test
        func `an external entity is declared but never resolved`() throws {
            let declared = #"<!DOCTYPE a [<!ENTITY ext SYSTEM "file:///etc/passwd">]>"#
            _ = try W3C.XML.Document(declared + "<a/>")
            let error = #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document(declared + "<a>&ext;</a>")
            }
            #expect(error?.reason == .externalEntity("ext"))
        }

        @Test
        func `replacement text that is not well-formed content is refused`() {
            #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document(#"<!DOCTYPE a [<!ENTITY open "<b>">]><a>&open;</b></a>"#)
            }
        }

        @Test
        func `declarations after a parameter-entity reference are not processed`() {
            let error = #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document(#"<!DOCTYPE a [%pe;<!ENTITY n "x">]><a>&n;</a>"#)
            }
            #expect(error?.reason == .unknownEntity("n"))
        }

        @Test
        func `a hexadecimal character reference takes a lower-case x`() {
            #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document("<a>&#X58;</a>")
            }
        }

        @Test(arguments: ["<a/>&e;", "<a></a>&e;", "<a></a> &e; <!--c-->"])
        func `no reference is included after the root element`(document: String) {
            #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document(#"<!DOCTYPE a [<!ENTITY e "">]>\#(document)"#)
            }
        }

        @Test(arguments: ["<a>&&e;97;</a>", "<a>&am&p;;</a>", #"<a t="&&e;97;"/>"#])
        func `an expansion does not complete a reference that was cut short`(document: String) {
            let error = #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document(##"<!DOCTYPE a [<!ENTITY e "#"><!ENTITY p "p">]>\##(document)"##)
            }
            #expect(error?.reason == .expected(";"))
        }
    }
}
