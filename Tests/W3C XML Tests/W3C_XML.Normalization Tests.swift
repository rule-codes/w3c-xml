import Testing

@testable import W3C_XML

enum `W3C.XML Normalization Tests` {}

extension `W3C.XML Normalization Tests` {
    @Suite
    struct `Line ends` {
        @Test
        func `each line end becomes one line feed`() throws {
            let text = "<a>1\r\n2\r3\n4\r\r\n5\n\r6<!--\r\n--><![CDATA[\r]]></a>"
            let content: [W3C.XML.Content] = [.text("1\n2\n3\n4\n\n5\n\n6"), .comment("\n"), .cdata("\n")]
            #expect(try W3C.XML.Document(text).root.content == content)
            #expect(try W3C.XML.Document(Array(text.utf8)).root.content == content)
            #expect(try W3C.XML.fragment(text).content == content)
        }

        @Test
        func `a carriage return written as a reference stays and is written back as one`() throws {
            let document = try W3C.XML.Document("<!DOCTYPE a [<!ENTITY r '&#13;'>]><a>&#13;\n&r;</a>")
            #expect(document.root.textContent == "\r\n\r")
            #expect(try W3C.XML.Document(document.encode()).root == document.root)
        }

        @Test(arguments: [
            ("<?p a&#13;b?>", W3C.XML.Encode.Error.instruction(W3C.XML.Instruction(target: "p", data: "a\rb"))),
            ("<!--a&#13;b-->", W3C.XML.Encode.Error.comment("a\rb")),
            ("<![CDATA[a&#13;b]]>", W3C.XML.Encode.Error.cdata("a\rb")),
        ])
        func `a carriage return an entity brings where no reference stands is read and not written`(
            markup: String,
            refusal: W3C.XML.Encode.Error
        ) throws {
            let document = try W3C.XML.Document("<!DOCTYPE a [<!ENTITY e \"\(markup)\">]><a>&e;</a>")
            #expect(throws: refusal) { try document.encode() }
        }
    }

    @Suite
    struct `Attribute values` {
        @Test
        func `white space becomes a space and references to it stay`() throws {
            let document = try W3C.XML.Document("<a b=' x\ty\nz\r\n&#9;&#10;&#13;&#32; '/>")
            #expect(document.root.attribute("b") == " x y z \t\n\r  ")
        }

        @Test
        func `white space in the replacement text of an entity becomes a space`() throws {
            let document = try W3C.XML.Document(
                "<!DOCTYPE a [<!ENTITY raw '&#10;'><!ENTITY kept '&#38;#10;'>]><a b='&raw;|&kept;'/>"
            )
            #expect(document.root.attribute("b") == " |\n")
        }

        @Test(arguments: ["ID", "IDREF", "IDREFS", "ENTITY", "ENTITIES", "NMTOKEN", "NMTOKENS", "(x|y)", "( x | y )", "NOTATION (x|y)"])
        func `a value of a declared type other than CDATA loses its spare spaces`(type: String) throws {
            let document = try W3C.XML.Document(
                "<!DOCTYPE a [<!ATTLIST a b \(type) #IMPLIED c CDATA #IMPLIED>]><a b=' x \n&#32;y&#9; ' c=' x  y '/>"
            )
            #expect(document.root.attribute("b") == "x y\t")
            #expect(document.root.attribute("c") == " x  y ")
        }

        @Test
        func `the first declaration of an attribute holds and is for its own element`() throws {
            let document = try W3C.XML.Document(
                "<!DOCTYPE a [<!ATTLIST a b CDATA #IMPLIED><!ATTLIST a b ID 'z'>]><a b=' x '><c b=' y '/></a>"
            )
            #expect(document.root.attribute("b") == " x ")
            #expect(document.root.child("c")?.attribute("b") == " y ")
        }
    }

    @Suite
    struct `Attribute defaults` {
        @Test
        func `a default is given where the attribute is absent`() throws {
            let document = try W3C.XML.Document(
                """
                <!DOCTYPE a [<!ENTITY e 'v"&#38;amp;'>
                <!ATTLIST c p CDATA "1&e;\n2" q NMTOKENS #FIXED ' x  y ' r CDATA #REQUIRED s CDATA #IMPLIED>
                ]><a><c/><c p="own" r="r"/></a>
                """
            )
            let children = document.root.children
            #expect(children.map { $0.attribute("p") } == ["1v\"& 2", "own"])
            #expect(children.map { $0.attribute("q") } == ["x y", "x y"])
            #expect(children.map(\.attributes.count) == [2, 3])
        }

        @Test
        func `a default reaches an element that an entity brings`() throws {
            let document = try W3C.XML.Document("<!DOCTYPE a [<!ENTITY e '<c/>'><!ATTLIST c p CDATA '1'>]><a>&e;</a>")
            #expect(document.root.child("c")?.attribute("p") == "1")
        }

        @Test
        func `a default namespace declaration is a namespace`() throws {
            let document = try W3C.XML.Document(
                "<!DOCTYPE a [<!ATTLIST a xmlns CDATA #FIXED 'http://a/' xmlns:b CDATA 'http://b/'>]><a xmlns:b='http://c/'/>"
            )
            #expect(document.root.attributes.isEmpty)
            #expect(
                document.root.namespaces == [
                    W3C.XML.Namespace(prefix: "b", uri: "http://c/"), W3C.XML.Namespace(uri: "http://a/"),
                ]
            )
        }

        @Test
        func `a declaration after a parameter-entity reference counts in a standalone document only`() throws {
            let rest = "<!DOCTYPE a [%p;<!ATTLIST a b CDATA '1'>]><a/>"
            #expect(try W3C.XML.Document(rest).root.attribute("b") == nil)
            #expect(try W3C.XML.Document("<?xml version='1.0' standalone='yes'?>" + rest).root.attribute("b") == "1")
        }

        @Test
        func `defaults count towards the limit on expansion`() {
            var limits = W3C.XML.Entity.Limits()
            limits.expandedBytes = 10
            #expect(
                Fixture.reason { () throws(W3C.XML.Parse.Error) in
                    _ = try W3C.XML.Document("<!DOCTYPE a [<!ATTLIST c b CDATA '1234'>]><a><c/><c/><c/></a>", limits: limits)
                } == .entityExpansionExceeded(limit: 10)
            )
        }

        @Test(arguments: [
            "a b", "a b CDATA", "a b cdata 'x'", "a b CDATA x", "a b CDATA#IMPLIED", "a b CDATA #FIXED'x'",
            "a b () 'x'", "a b (x,y) 'x'", "a b (x|y 'x'", "a b NOTATION (1) 'x'", "a b NOTATION(x) 'x'",
            "a b CDATA '<'", "a b CDATA '&late;'", "a b CDATA 'x'c CDATA 'y'", "a %p; CDATA 'x'",
        ])
        func `a malformed attribute-list declaration is refused`(list: String) {
            #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document("<!DOCTYPE a [<!ATTLIST \(list)><!ENTITY late 'x'>]><a/>")
            }
        }

        @Test
        func `an unknown kind of declaration is refused`() {
            #expect(
                Fixture.reason { () throws(W3C.XML.Parse.Error) in
                    _ = try W3C.XML.Document("<!DOCTYPE a [<!Attlist a b CDATA 'x'>]><a/>")
                } == .expected("markup declaration in the internal subset")
            )
        }
    }

    @Suite
    struct `Characters` {
        @Test(arguments: ["\u{0}", "\u{1}", "\u{B}", "\u{1F}", "\u{FFFE}", "\u{FFFF}"] as [Unicode.Scalar])
        func `a character that XML forbids is refused wherever it stands`(scalar: Unicode.Scalar) {
            for text in ["<a>\(scalar)</a>", "<a b='\(scalar)'/>", "<a><!--\(scalar)--></a>", "<a/>\(scalar)"] {
                #expect(
                    Fixture.reason { () throws(W3C.XML.Parse.Error) in
                        _ = try W3C.XML.Document(text)
                    } == .forbiddenCharacter(scalar)
                )
            }
        }

        @Test
        func `the edges of the allowed ranges are read`() throws {
            let text = "\t\n \u{7F}\u{D7FF}\u{E000}\u{FFFD}\u{10000}\u{10FFFF}"
            #expect(try W3C.XML.Document("<a>\(text)</a>").root.textContent == text)
        }

        @Test
        func `white space before the XML declaration is refused`() throws {
            #expect(
                Fixture.reason { () throws(W3C.XML.Parse.Error) in
                    _ = try W3C.XML.Document(" <?xml version='1.0'?><a/>")
                } == .whitespaceBeforeDeclaration
            )
            #expect(try W3C.XML.Document(" \n<a/>").root == W3C.XML.Element(name: "a"))
        }

        @Test
        func `brackets before the end of a CDATA section belong to it`() throws {
            #expect(try W3C.XML.Document("<a><![CDATA[<&]>]]]></a>").root.content == [.cdata("<&]>]")])
            #expect(throws: W3C.XML.Parse.Error.self) {
                _ = try W3C.XML.Document("<a>]]]></a>")
            }
        }
    }
}

private enum Fixture {
    static func reason(_ body: () throws(W3C.XML.Parse.Error) -> Void) -> W3C.XML.Parse.Error.Reason? {
        error(body)?.reason
    }

    static func error(_ body: () throws(W3C.XML.Parse.Error) -> Void) -> W3C.XML.Parse.Error? {
        do throws(W3C.XML.Parse.Error) {
            try body()
            return nil
        } catch {
            return error
        }
    }
}
