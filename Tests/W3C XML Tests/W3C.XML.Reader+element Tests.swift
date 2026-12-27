import Byte
import Testing
import W3C_XML

@Suite
struct `W3C.XML.Reader+element Tests` {

    private static func reader(_ text: String, isWhole: Bool = true) -> W3C.XML.Reader {
        var reader = W3C.XML.Reader()
        reader.append([Byte](utf8: text))
        if isWhole { reader.finish() }
        return reader
    }

    @Test
    func `an element read from its start tag is the element of the document`() throws {
        let text = #"<r xmlns:p="urn:b">a<p:c p:d="1"><e/><![CDATA[<]]></p:c><!--n--><?pi x?>b</r>"#
        var reader = Self.reader(text)
        guard case .start(let name, let attributes, let namespaces)? = try reader.next() else {
            Issue.record("no start tag")
            return
        }
        let element = try reader.element(name, attributes: attributes, namespaces: namespaces)
        #expect(element == (try W3C.XML.Document(text).root))
        #expect(try reader.next() == nil)
    }

    @Test
    func `children are read one at a time`() throws {
        var reader = Self.reader("<r><a><b/></a><a>2</a></r>")
        _ = try reader.next()
        var texts: [Int] = []
        while case .start(let name, let attributes, let namespaces)? = try reader.next() {
            texts.append(try reader.element(name, attributes: attributes, namespaces: namespaces).content.count)
        }
        #expect(texts == [1, 1])
    }

    @Test
    func `an element whose bytes have not all come is refused`() throws {
        var reader = Self.reader("<r><a>", isWhole: false)
        _ = try reader.next()
        #expect(throws: W3C.XML.Parse.Error.self) { try reader.element("r", attributes: [], namespaces: []) }
    }
}
