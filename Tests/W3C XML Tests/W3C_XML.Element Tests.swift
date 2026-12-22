import Testing

@testable import W3C_XML

@Suite
struct `W3C.XML.Element Tests` {
    static let catalogue = "<a:list xmlns:a=\"urn:a\"><a:item>1</a:item><group><item>2</item></group><item>3</item></a:list>"

    @Test
    func `children are found by their local or qualified name`() throws {
        let list = try W3C.XML.fragment(Self.catalogue)
        #expect(list.children("item").map(\.textContent) == ["1", "3"])
        #expect(list.children("a:item").map(\.textContent) == ["1"])
    }

    @Test
    func `descendants are found depth first`() throws {
        let list = try W3C.XML.fragment(Self.catalogue)
        #expect(list.descendants("item").map(\.textContent) == ["1", "2", "3"])
        #expect(list.descendant("a:item")?.textContent == "1")
        #expect(list.descendant("group")?.descendant("item")?.textContent == "2")
        #expect(list.descendant("absent") == nil)
    }

    @Test
    func `only text content has text`() {
        #expect(W3C.XML.Content.text("t").text == "t")
        #expect(W3C.XML.Content.cdata("t").text == nil)
    }

    @Test
    func `a name is written as its prefix and local part`() {
        #expect("\(W3C.XML.Name(local: "item", prefix: "a"))" == "a:item")
        #expect(W3C.XML.Name(local: "item", prefix: "a") == "a:item")
        #expect("\(W3C.XML.Name(local: "item"))" == "item")
    }

    @Test
    func `escaped text reads back as it was`() throws {
        let text = "a < b && c > d \"e\" 'f'"
        #expect(try W3C.XML.fragment("<t>\(W3C.XML.Entity.escapeText(text))</t>").textContent == text)
    }

    @Test
    func `a fragment deeper than the limit is refused`() throws {
        #expect(try W3C.XML.fragment("<a><b/></a>").children.count == 1)
        #expect(throws: W3C.XML.Parse.Error.depthExceeded(limit: 1)) {
            _ = try W3C.XML.fragment("<a><b/></a>", depth: 1)
        }
    }
}
