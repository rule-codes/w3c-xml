import Byte
import Testing
import W3C_XML

@Suite struct `W3C.XML.Document Tests` {
    static func nested(_ levels: Int) -> String {
        String(repeating: "<a>", count: levels) + String(repeating: "</a>", count: levels)
    }

    static func read(_ text: String) throws(W3C.XML.Parse.Error) {
        var reader = W3C.XML.Reader()
        reader.append(text.utf8.map(Byte.init(bitPattern:)))
        reader.finish()
        while try reader.next() != nil {}
    }

    @Test func `the default depth takes 256 levels`() throws {
        let text = Self.nested(256)
        _ = try W3C.XML.Document(text)
        _ = try W3C.XML.Document(Array(text.utf8))
        _ = try W3C.XML.fragment(text)
        try Self.read(text)
        #expect(W3C.XML.Document.Parser().document(of: Array(text.utf8)) != nil)
    }

    @Test(arguments: [257, 9_900])
    func `the default depth refuses more than 256 levels`(levels: Int) {
        let text = Self.nested(levels)
        let refusal = W3C.XML.Parse.Error.Reason.depthExceeded(limit: 256)
        #expect(W3C.XML.Document.Parser().document(of: Array(text.utf8)) == nil)
        #expect(#expect(throws: W3C.XML.Parse.Error.self) { _ = try W3C.XML.Document(text) }?.reason == refusal)
        #expect(#expect(throws: W3C.XML.Parse.Error.self) { _ = try W3C.XML.Document(Array(text.utf8)) }?.reason == refusal)
        #expect(#expect(throws: W3C.XML.Parse.Error.self) { _ = try W3C.XML.fragment(text) }?.reason == refusal)
        #expect(#expect(throws: W3C.XML.Parse.Error.self) { try Self.read(text) }?.reason == refusal)
    }
}
