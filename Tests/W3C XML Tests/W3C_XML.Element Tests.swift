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
    func `a descendant is found below a child that has another name`() throws {
        let list = try W3C.XML.fragment("<a><b><c><d/></c></b><d>later</d></a>")
        #expect(list.descendant("d")?.content.isEmpty == true)
    }

    @Test
    func `a child is found by its place, and none past the last`() throws {
        let list = try W3C.XML.fragment("<a>t<b/><c/></a>")
        #expect(list[Ordinal(UInt(0))]?.name == "b")
        #expect(list[Ordinal(UInt(1))]?.name == "c")
        #expect(list[Ordinal(UInt(2))] == nil)
    }

    @Test
    func `text content joins text and character data, and passes over the rest`() throws {
        #expect(try W3C.XML.fragment("<a>x<![CDATA[<y>]]><!--n--><b>n</b>z</a>").textContent == "x<y>z")
    }

    @Test
    func `an attribute is found by its local name whatever its prefix`() throws {
        let element = try W3C.XML.fragment("<a xmlns:r=\"urn:r\" r:id=\"rId1\"/>")
        #expect(element.attribute(local: "id") == "rId1")
        #expect(element.attribute("id") == nil)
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
        let error = #expect(throws: W3C.XML.Parse.Error.self) {
            _ = try W3C.XML.fragment("<a><b/></a>", depth: 1)
        }
        #expect(error?.reason == .depthExceeded(limit: 1))
    }

    @Test
    func `nesting far past the call stack's room is parsed`() throws {
        let depth = 9000
        let xml = String(repeating: "<a>", count: depth) + String(repeating: "</a>", count: depth)
        var element = try W3C.XML.fragment(xml, depth: 9000)
        var count = 1
        while let child = element.children.first {
            element = child
            count += 1
        }
        #expect(count == depth)
    }

    @Test
    func `the failure inside a child element is the one thrown`() {
        let error = #expect(throws: W3C.XML.Parse.Error.self) {
            _ = try W3C.XML.fragment("<a><b></c></a>")
        }
        #expect(error?.reason == .mismatchedTags(open: "b", close: "c"))
    }

    @Test
    func `a repeated attribute is refused however many stand before it`() {
        for count in [1, 7, 8, 9, 20] {
            let attributes = (0..<count).map { "a\($0)=\"\"" }.joined(separator: " ")
            for repeated in ["a0", "a\(count - 1)"] {
                let error = #expect(throws: W3C.XML.Parse.Error.self) {
                    _ = try W3C.XML.fragment("<t \(attributes) \(repeated)=\"\"/>")
                }
                #expect(error?.reason == .duplicateAttribute(name: repeated))
            }
        }
    }

    @Test(arguments: ["xmlns", "xmlns:p"])
    func `a repeated namespace declaration is refused as any attribute`(name: String) {
        let error = #expect(throws: W3C.XML.Parse.Error.self) {
            _ = try W3C.XML.fragment("<t \(name)='u' a='1' \(name)='u'/>")
        }
        #expect(error?.reason == .duplicateAttribute(name: name))
    }

    @Test
    func `names, values and text outside ASCII are read as they stand`() throws {
        let element = try W3C.XML.fragment("<é ü=\"naïve ü\">Grüße, 世界 &amp; ]] 😀</é>")
        #expect(element.name == "é")
        #expect(element.attributes.map(\.value) == ["naïve ü"])
        #expect(element.textContent == "Grüße, 世界 & ]] 😀")
    }

    @Test
    func `an overlong form is not a name`() {
        #expect(throws: W3C.XML.Parse.Error.self) {
            _ = try W3C.XML.Document([0x3C, 0xC1, 0xA1, 0x2F, 0x3E] as [UInt8])
        }
    }

    @Test
    func `a name is split at its colon whatever follows the colon`() {
        let name = W3C.XML.Name("p:\u{301}a")
        #expect(name.prefix == "p")
        #expect(name.local == "\u{301}a")
    }
}
