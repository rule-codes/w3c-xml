import Byte
import Testing

import W3C_XML

@Suite
struct `W3C.XML.Parse.Doctype Tests` {
    @Test
    func `the parser of a document type reads one and leaves what follows`() throws {
        var input = ArraySlice([Byte](utf8: "<!DOCTYPE a PUBLIC 'p' 's' [<!ENTITY e \">\">]><a/>"))
        let doctype = try W3C.XML.Parse.Doctype<ArraySlice<Byte>>().parse(&input)
        #expect(
            doctype == W3C.XML.Doctype(name: "a", publicID: "p", systemID: "s", internalSubset: "<!ENTITY e \">\">")
        )
        #expect(input.elementsEqual([Byte](utf8: "<a/>")))
    }

    @Test(arguments: [
        "<!ELEMENT b (#PA)>",
        "<!ELEMEa ANY>",
        "garbage",
        "<!ELEMENT b>",
        "<!ELEMENT b ANYx>",
        "<!ELEMENT b(c)>",
        "<!ELEMENT b ()>",
        "<!ELEMENT b (c,d|e)>",
        "<!ELEMENT b (c|)>",
        "<!ELEMENT b (c) *>",
        "<!ELEMENT b (c))>",
        "<!ELEMENT b ((c)>",
        "<!ELEMENT b (#PCDATA|c)>",
        "<!ELEMENT b (c|#PCDATA)*>",
        "<!ELEMENT b %c;>",
        "<!NOTATION n>",
        "<!NOTATION n SYSTEM>",
        "<!NOTATION n PUBLIC '{'>",
        "<!NOTATION n PUBLIC 'p''s'>",
        "<!NOTATION n SYSTEM 's' x>",
        "<!ENTITY e PUBLIC 'p'>",
        "<!ENTITY % p '&'>",
        "<!ENTITY % p SYSTEM 's' NDATA n>",
        "<!ATTLIST a b CDATA '<'>",
        "<!-- a -- b -->",
        "<?xml version='1.0'?>",
        "% p;",
        "%p",
        "%p;<!ELEMENT b (#PA)>",
        "%p;<!ENTITY e '&'>",
        "%p;<!ATTLIST a b CDATA '&'>",
        "%p;<!ATTLIST a b CDATA '<'>",
    ])
    func `an internal subset that is not well-formed is refused`(subset: String) {
        let text = "<!DOCTYPE a [\(subset)]><a/>"
        #expect(throws: W3C.XML.Parse.Error.self) {
            _ = try W3C.XML.Document(text)
        }
        #expect(throws: W3C.XML.Parse.Error.Reason.self) {
            var input = ArraySlice([Byte](utf8: text))
            _ = try W3C.XML.Parse.Doctype<ArraySlice<Byte>>().parse(&input)
        }
    }

    @Test(arguments: [
        "<!ELEMENT b EMPTY><!ELEMENT c ANY >",
        "<!ELEMENT b (#PCDATA)><!ELEMENT c ( #PCDATA )*><!ELEMENT d (#PCDATA|b | c)*>",
        "<!ELEMENT b (c)><!ELEMENT d ( c? , (e|f)*, (g, h)+ )+ >",
        "<!ELEMENT é:b (é|(c))>",
        "<!ATTLIST a><!ATTLIST a b (x|1) 'x' c NOTATION (n) #IMPLIED d ID #REQUIRED e CDATA #FIXED '&amp;&#38;' >",
        "<!NOTATION n SYSTEM 's'><!NOTATION m PUBLIC 'p' ><!NOTATION o PUBLIC 'p' 's'>",
        "<!ENTITY e SYSTEM 's' NDATA n><!ENTITY % p PUBLIC 'p' 's'><!ENTITY f '&g;&#38;'>",
        "<!--]-->\n<?p ]?>",
        "%p;<!ENTITY e '&f;'><!ATTLIST a b CDATA '&f;'>",
    ])
    func `a well-formed internal subset is read`(subset: String) throws {
        let text = "<!DOCTYPE a [\(subset)]><a/>"
        #expect(try W3C.XML.Document(text).doctype?.internalSubset == subset)
        var input = ArraySlice([Byte](utf8: text))
        #expect(try W3C.XML.Parse.Doctype<ArraySlice<Byte>>().parse(&input).internalSubset == subset)
    }
}
