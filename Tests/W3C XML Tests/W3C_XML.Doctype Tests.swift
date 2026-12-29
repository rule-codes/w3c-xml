import Testing

@testable import W3C_XML

@Suite
struct `W3C.XML.Doctype Tests` {
    @Test
    func `a document type and a declaration take single quoted values`() throws {
        let document = try W3C.XML.Document("<?xml version='1.0' encoding='UTF-8'?><!DOCTYPE a PUBLIC 'p' 's'><a/>")
        #expect(document.declaration?.encoding == "UTF-8")
        #expect(document.doctype == W3C.XML.Doctype(name: "a", publicID: "p", systemID: "s"))
    }

    @Test(arguments: ["&", "<", ">", "\"", "[", "é", "\t"])
    func `a public identifier takes only the characters of production 13`(character: String) throws {
        let allowed = "-//A//B c'd()+,./:=?;!*#@$_%\n9"
        #expect(try W3C.XML.Document("<!DOCTYPE a PUBLIC \"\(allowed)\" \"&\"><a/>").doctype?.publicID == allowed)
        let error = #expect(throws: W3C.XML.Parse.Error.self) {
            _ = try W3C.XML.Document("<!DOCTYPE a PUBLIC '-//\(character)' 's'><a/>")
        }
        #expect(error?.reason == .expected("a character of a public identifier"))
        #expect(error.map { UInt($0.position.location.column) } == 24)
    }

    @Test(arguments: [
        W3C.XML.Doctype(name: "a"),
        W3C.XML.Doctype(name: "a", publicID: "p", systemID: "s"),
        W3C.XML.Doctype(name: "a", systemID: "s"),
        W3C.XML.Doctype(name: "a", internalSubset: "<!ENTITY e \"v\">"),
    ])
    func `an encoded document type reads back as it was`(doctype: W3C.XML.Doctype) throws {
        let document = W3C.XML.Document(doctype: doctype, root: W3C.XML.Element(name: "a"))
        #expect(try W3C.XML.Document(document.encode()).doctype == doctype)
    }

    @Test
    func `the reserved opening alone is refused`() {
        #expect(throws: W3C.XML.Parse.Error.self) {
            _ = try W3C.XML.Document("<?xml")
        }
    }

    @Test
    func `an empty default namespace is encoded as empty`() throws {
        let element = W3C.XML.Element(name: "a", namespaces: [W3C.XML.Namespace(uri: nil as IETF.RFC.`3987`.IRI.Reference?)])
        #expect(String(decoding: try element.encode(), as: UTF8.self) == "<a xmlns=\"\"/>")
    }

    @Test
    func `references that the subset does not declare stay in tags and replacements`() throws {
        let document = try W3C.XML.Document(
            "<!DOCTYPE a [<!ENTITY e \"x&#38;#38;y&amp;z\"><!ENTITY f \"<b c='&e;&lt;'/>\">]><a d=\"&amp;&e;\">&f;</a>"
        )
        #expect(document.root.attribute("d") == "&x&y&z")
        #expect(document.root.child("b")?.attribute("c") == "x&y&z<")
    }
}
