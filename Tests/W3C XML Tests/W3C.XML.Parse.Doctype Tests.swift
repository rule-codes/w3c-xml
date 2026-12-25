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
}
