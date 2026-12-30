import Byte
import Lexer
import Testing

@testable import W3C_XML

@Suite
struct `W3C.XML.Reader Tests` {

    static let documents: [String] = [
        "<root/>",
        "<root></root>",
        #"<?xml version="1.0"?><greeting>Hello, world!</greeting>"#,
        "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n<a>\n  <b x=\"1\" y='2'>t</b>\n  <b/>\n</a>\n",
        "<?xml version=\"1.0\"?>\n<!DOCTYPE greeting [\n  <!ELEMENT greeting (#PCDATA)>\n]>\n<greeting>Hello, world!</greeting>",
        "<greeting><![CDATA[<greeting>Hello, world!</greeting>]]></greeting>",
        "<!-- declarations for <head> & <body> --><a><!--b--><?pi data?></a><?after?><!--end-->",
        #"<?xml-stylesheet href="s.xsl"?><r xmlns="urn:a" xmlns:p="urn:b"><p:c p:d="&lt;&#x41;"/></r>"#,
        "<r>&lt;&gt;&amp;&apos;&quot;&#60;&#x3E;é€𝄞</r>",
        "<élan naïve='café'>über</élan>",
        "<r>\r\nline\rtwo\n</r>",
        "<!DOCTYPE r [<!ENTITY e \"<b>x</b>\"><!ENTITY t \"text\">]><r a=\"&t;\">a&e;b&t;</r>",
        "<!DOCTYPE r [<!ENTITY n \"\">]><r>&n;</r>",
        "<!DOCTYPE r [<!ENTITY example \"<p>An ampersand (&#38;#38;) may be escaped numerically (&#38;#38;#38;) or with a general entity (&amp;amp;).</p>\">]><r>&example;</r>",
        "<!DOCTYPE r [<!ATTLIST r id NMTOKEN \"d\" c CDATA #IMPLIED><!-- ]> --><?p ]>?>]><r/>",
        "<!DOCTYPE r SYSTEM \"r>.dtd\"><r/>",
        "<!DOCTYPE r [<!ENTITY e \"x\"><!ENTITY n \"\">]><r>&n;<a b=\"&e;\"/></r>",
        "<!DOCTYPE r [<!ENTITY e \"x\">]><r>&amp;<a b=\"&lt;\"/>&e;</r>",
        "<?xml version=\"1.0\" standalone=\"yes\"?><!DOCTYPE r [%p;<!ATTLIST r a CDATA \"d\">]><r/>",
        "<?xml version=\"1.0\" standalone=\"no\"?><!DOCTYPE r [%p;<!ATTLIST r a CDATA \"d\">]><r/>",
    ]

    static let faults: [String] = [
        "",
        "   ",
        "text",
        "<r>",
        "<r><a>1</a>",
        "<r><a>1</a><b>2</a></r>",
        "<r></other>",
        "<r/><s/>",
        "<r/>text",
        "<r/></r>",
        " <?xml version=\"1.0\"?><r/>",
        "<?xml version=\"2.0\"?><r/>",
        "<r a=\"1\" a=\"2\"/>",
        "<r a=\"<\"/>",
        "<r a=1/>",
        "<r <s/></r>",
        "<r>&nbsp;</r>",
        "<r>&amp</r>",
        "<r>]]></r>",
        "<r><!-- B+, B, or B---></r>",
        "<r><!-- open</r>",
        "<r><![CDATA[x</r>",
        "<r><!x></r>",
        "<![CDATA[x]]><r/>",
        "<!DOCTYPE r><!DOCTYPE r><r/>",
        "<!DOCTYPE r [<!BAD>]><r/>",
        "<!DOCTYPE r [;]>?<r/>",
        "<!DOCTYPE r [<!ENTITY a \"&a;\">]><r>&a;</r>",
        "<!DOCTYPE r [<!ENTITY a SYSTEM \"a\">]>\n<r>&a;</r>",
        "<!DOCTYPE r [<!ENTITY a \"<b>\">]><r>x &a;</r>",
        "<!DOCTYPE r [<!ENTITY a \"<b></c>\">]><r>\n &a;</r>",
        "<r>a\u{1}b</r>",
        "<r>\r\n\r\n<s></t></r>",
        "<?xml version=\"1.0\" encoding=\"EBCDIC\"?><r/>",
        "<",
        "<!",
        "<r><",
        "<r><!",
        "\u{1}",
        "<r/>\u{1}",
        "<r><\u{1}",
        "<r><!\u{1}",
        "<r><a \u{1}/></r>",
        "<!DOCTYPE r BAD><r/>",
        "<!DOCTYPE r [<!ENTITY a \"é\r\n\">]><r>\r\nx&a;y&a;&a;\r\nz]]></r>",
        "<!DOCTYPE r [<!ENTITY a \"é\">]><r>]]>&a;</r>",
        "<!DOCTYPE r [<!ENTITY a \"é\">]><r><s b=\"&a;\" c='&a;' b=\"1\"/></r>",
        "<!DOCTYPE r [<!ENTITY a \"<b>é</b>\">]><r>&a;\r\n&a;x</s></r>",
    ]

    @Test(arguments: documents)
    func `reads what the tree parser reads, whole or in pieces`(document: String) throws {
        let bytes = Self.bytes(document)
        let tree = try W3C.XML.Document(document)
        let expected = Self.events(tree)
        for size in Self.sizes(bytes.count) {
            let outcome = Self.read(bytes, size: size)
            #expect(outcome.failure == nil, "piece size \(size)")
            #expect(outcome.events.map(\.event) == expected, "piece size \(size)")
        }
    }

    @Test(arguments: documents)
    func `gives the same positions for every piece size`(document: String) {
        let bytes = Self.bytes(document)
        let whole = Self.read(bytes, size: Swift::max(bytes.count, 1)).events.map(\.position)
        for size in Self.sizes(bytes.count) {
            #expect(Self.read(bytes, size: size).events.map(\.position) == whole, "piece size \(size)")
        }
    }

    @Test(arguments: faults)
    func `fails as the tree parser fails, whole or in pieces`(document: String) {
        let bytes = Self.bytes(document)
        var expected: W3C.XML.Parse.Error?
        do throws(W3C.XML.Parse.Error) {
            var input = bytes[...]
            _ = try W3C.XML.Document.Parser().parse(&input)
        } catch {
            expected = error
        }
        #expect(expected != nil)
        for size in Self.sizes(bytes.count) {
            #expect(Self.read(bytes, size: size).failure == expected, "piece size \(size)")
        }
    }

    @Test(arguments: [
        ("<root>", "<!-- - a -> > -->"),
        ("<root>", "<![CDATA[]] > ]>]]>"),
        ("<root>", "<?p ? > a?>"),
        ("<root>", "text<"),
        ("<root>", "<a b='>\"' c=\">'\">"),
        ("", "<!DOCTYPE r>"),
        ("", "<!DOCTYPE r SYSTEM '>\"['>"),
        ("", "<!DOCTYPE r [<!ENTITY a ']>'><!ENTITY b \"]>'\">] >"),
        ("", "<!DOCTYPE r [<!-- ' ]> - -><? --><?p \" ]> ?>]>"),
        ("", "<!DOCTYPE r []>"),
    ])
    func `gives an event as soon as its last byte is there`(before: String, markup: String) throws {
        var reader = W3C.XML.Reader()
        reader.append(Self.bytes(before))
        while try reader.next() != nil {}
        for byte in Self.bytes(markup).dropLast() {
            reader.append(CollectionOfOne(byte))
            #expect(try reader.next() == nil)
        }
        reader.append(Self.bytes(markup).suffix(1))
        #expect(try reader.next() != nil)
    }

    @Test
    func `gives the place of what an entity became as the place of its reference`() throws {
        let bytes = Self.bytes("<!DOCTYPE r [<!ENTITY e \"<b>q</b>é\"><!ENTITY n \"\">]><r>x&e;y&n;<c/>\r\n&n;<d/>&n;</r>")
        let start = bytes.count - 31
        for size in Self.sizes(bytes.count) {
            let events = Self.read(bytes, size: size).events.dropFirst()
            #expect(
                events.map(\.position.offset.description)
                    == [0, 3, 4, 4, 4, 4, 11, 11, 15, 20, 20, 27].map { "\(start + $0)" },
                "piece size \(size)"
            )
        }
    }

    @Test(arguments: documents + faults.filter { !$0.isEmpty && !$0.contains("encoding=") })
    func `reads in UTF-16 what it reads in UTF-8`(document: String) {
        let document = document.replacing(" encoding=\"UTF-8\"", with: "")
        let expected = Self.read(Self.bytes(document), size: 1)
        for encoding in [W3C.XML.Encoding.utf16be, .utf16le] {
            let bytes = `W3C.XML.Encoding Tests`.utf16(document, encoding).map { Byte(bitPattern: $0) }
            for size in Self.sizes(bytes.count) {
                let outcome = Self.read(bytes, size: size)
                #expect(outcome.events.map(\.event) == expected.events.map(\.event), "piece size \(size)")
                #expect(outcome.events.map(\.position.location) == expected.events.map(\.position.location), "piece size \(size)")
                #expect(outcome.failure?.reason == expected.failure?.reason, "piece size \(size)")
                #expect(outcome.failure?.position.location == expected.failure?.position.location, "piece size \(size)")
            }
        }
    }

    @Test
    func `reads nothing that comes after a bad byte or after the end`() throws {
        var faulty = W3C.XML.Reader()
        faulty.append(Self.bytes("<r/>\u{1}"))
        _ = try faulty.next()
        faulty.append(Self.bytes("<s/>"))
        #expect(try faulty.next() == .end(name: "r"))
        #expect(throws: W3C.XML.Parse.Error(reason: .forbiddenCharacter("\u{1}"), position: Self.position("<r/>"))) {
            try faulty.next()
        }
        var finished = W3C.XML.Reader()
        finished.append(Self.bytes("<r/>"))
        finished.finish()
        finished.append(Self.bytes("<s/>"))
        #expect(try finished.next() == .start(name: "r", attributes: [], namespaces: []))
        #expect(try finished.next() == .end(name: "r"))
        #expect(try finished.next() == nil)
    }

    @Test
    func `counts one byte for each character of ISO 8859-1`() {
        let head = "<?xml version=\"1.0\" encoding=\"ISO-8859-1\"?><r>"
        let bytes = Self.bytes(head) + [0xE9, 0xFF].map { Byte(bitPattern: $0) } + Self.bytes("\r\n<s></t></r>")
        var expected: W3C.XML.Parse.Error?
        do throws(W3C.XML.Parse.Error) {
            var input = bytes[...]
            _ = try W3C.XML.Document.Parser().parse(&input)
        } catch {
            expected = error
        }
        #expect(expected?.opening?.offset.description == "\(head.utf8.count + 4)")
        for size in Self.sizes(bytes.count) {
            #expect(Self.read(bytes, size: size).failure == expected, "piece size \(size)")
        }
    }

    @Test(arguments: [false, true])
    func `reads UTF-16 with positions in source bytes`(isLittleEndian: Bool) throws {
        let text = "<?xml version=\"1.0\" encoding=\"UTF-16\"?>\r\n<r a=\"é\">𝄞<s/></r>"
        var bytes: [Byte] = []
        for unit in [0xFEFF] + Swift::Array(text.utf16) {
            let high = Byte(bitPattern: UInt8(unit >> 8))
            let low = Byte(bitPattern: UInt8(unit & 0xFF))
            bytes += isLittleEndian ? [low, high] : [high, low]
        }
        var input = bytes[...]
        let tree = try W3C.XML.Document.Parser().parse(&input)
        for size in Self.sizes(bytes.count) {
            let outcome = Self.read(bytes, size: size)
            #expect(outcome.failure == nil)
            #expect(outcome.events.map(\.event) == Self.events(tree))
            #expect(outcome.events.last.map { $0.position.offset.description } == "\(bytes.count - 8)")
        }
    }

    @Test
    func `reads ISO 8859-1`() {
        let bytes =
            Self.bytes("<?xml version=\"1.0\" encoding=\"ISO-8859-1\"?><r>") + [Byte(bitPattern: 0xE9)]
            + Self.bytes("</r>")
        for size in Self.sizes(bytes.count) {
            #expect(Self.read(bytes, size: size).events.map(\.event).contains(.text("é")))
        }
    }

    @Test
    func `reads bytes in the encoding it is told`() throws {
        var reader = W3C.XML.Reader(encoding: .iso8859_1)
        reader.append(Self.bytes("<r>") + [Byte(bitPattern: 0xE9)] + Self.bytes("</r>"))
        reader.finish()
        _ = try reader.next()
        #expect(try reader.next() == .text("é"))
        var marked = W3C.XML.Reader(encoding: .utf8)
        marked.append([0xEF, 0xBB, 0xBF].map { Byte(bitPattern: $0) } + Self.bytes("<r/>"))
        marked.finish()
        _ = try marked.next()
        #expect(marked.position.offset.description == "3")
    }

    @Test(arguments: `W3C.XML.Encoding Tests`.ill + [[0x01], [0xEF, 0xBF, 0xBE], [0xEF, 0xBF, 0xBF], [0xFF]])
    func `refuses a bad byte where the tree parser does, whole or in pieces`(bad: [UInt8]) {
        let bytes = Self.bytes("<r>é\r\nü\r") + bad.map { Byte(bitPattern: $0) } + Self.bytes("</r>")
        var expected: W3C.XML.Parse.Error?
        do throws(W3C.XML.Parse.Error) {
            var input = bytes[...]
            _ = try W3C.XML.Document.Parser().parse(&input)
        } catch {
            expected = error
        }
        #expect(expected != nil)
        for size in Self.sizes(bytes.count) {
            #expect(Self.read(bytes, size: size).failure == expected, "piece size \(size)")
        }
    }

    @Test
    func `reads an end of line cut by the end of a piece as one line feed`() throws {
        var reader = W3C.XML.Reader()
        reader.append(Self.bytes("<r>a\r"))
        _ = try reader.next()
        #expect(try reader.next() == nil)
        reader.append(Self.bytes("\nb<s/>\r"))
        #expect(try reader.next() == .text("a\nb"))
        #expect(try reader.next() == .start(name: "s", attributes: [], namespaces: []))
        #expect(reader.position.offset.description == "7")
        #expect(reader.position.location.description == "2:2")
        #expect(try reader.next() == .end(name: "s"))
        reader.append(Self.bytes("\n<t/></r>"))
        #expect(try reader.next() == .text("\n"))
        #expect(try reader.next() == .start(name: "t", attributes: [], namespaces: []))
        #expect(reader.position.offset.description == "13")
        #expect(reader.position.location.description == "3:1")
    }

    @Test
    func `waits for the rest of a scalar cut by the end of a piece`() throws {
        let scalar = Self.bytes("\u{1F600}")
        for cut in 1..<scalar.count {
            var reader = W3C.XML.Reader()
            reader.append(Self.bytes("<r>") + scalar[..<cut])
            _ = try reader.next()
            #expect(try reader.next() == nil, "cut after \(cut) bytes")
            reader.append(scalar[cut...] + Self.bytes("</r>"))
            #expect(try reader.next() == .text("\u{1F600}"), "cut after \(cut) bytes")
        }
    }

    @Test
    func `gives what precedes a fault before the fault`() {
        let outcome = Self.read(Self.bytes("<r><a>1</a><b>2</a></r>"), size: 3)
        #expect(
            outcome.events.map(\.event) == [
                .start(name: "r", attributes: [], namespaces: []),
                .start(name: "a", attributes: [], namespaces: []),
                .text("1"),
                .end(name: "a"),
                .start(name: "b", attributes: [], namespaces: []),
                .text("2"),
            ]
        )
        #expect(outcome.failure?.reason == .mismatchedTags(open: "b", close: "a"))
        #expect(outcome.failure?.position.location.description == "1:16")
        #expect(outcome.failure?.opening?.location.description == "1:12")
    }

    @Test
    func `gives what precedes a bad byte before the fault`() {
        let bytes = Self.bytes("<r><a/>x") + [Byte(bitPattern: 0xFF)]
        let outcome = Self.read(bytes, size: 2)
        #expect(outcome.events.count == 3)
        #expect(outcome.failure?.reason == .invalidBytes(.utf8))
    }

    @Test
    func `waits for more bytes and keeps a fault`() throws {
        var reader = W3C.XML.Reader()
        reader.append(Self.bytes("<r><a"))
        #expect(try reader.next() == .start(name: "r", attributes: [], namespaces: []))
        #expect(try reader.next() == nil)
        reader.append(Self.bytes("/></x>"))
        #expect(try reader.next() == .start(name: "a", attributes: [], namespaces: []))
        #expect(reader.position.location.description == "1:4")
        #expect(try reader.next() == .end(name: "a"))
        #expect(throws: W3C.XML.Parse.Error.self) { try reader.next() }
        #expect(throws: W3C.XML.Parse.Error.self) { try reader.next() }
    }

    @Test
    func `reads a long document with little kept`() throws {
        var reader = W3C.XML.Reader()
        reader.append(Self.bytes("<r>"))
        var count = 0
        for _ in 0..<10_000 {
            reader.append(Self.bytes("<a b=\"c\">text</a>\r\n"))
            while try reader.next() != nil {
                count += 1
            }
            #expect(reader.source.text.count < 20_000)
        }
        reader.append(Self.bytes("</r>"))
        reader.finish()
        while try reader.next() != nil {
            count += 1
        }
        #expect(count == 40_002)
        #expect(reader.position.location.description == "10001:1")
        #expect(reader.position.offset.description == "\(3 + 10_000 * 19)")
    }

    @Test
    func `stops at the depth and expansion limits`() {
        var reader = W3C.XML.Reader(depth: 2)
        reader.append(Self.bytes("<a><b><c/></b></a>"))
        reader.finish()
        #expect(throws: W3C.XML.Parse.Error.self) {
            while try reader.next() != nil {}
        }
        var limits = W3C.XML.Entity.Limits()
        limits.expandedBytes = 8
        var bounded = W3C.XML.Reader(limits: limits)
        bounded.append(Self.bytes("<!DOCTYPE r [<!ENTITY a \"12345\">]><r><s>&a;</s><s>&a;</s></r>"))
        bounded.finish()
        #expect(throws: W3C.XML.Parse.Error.self) {
            while try bounded.next() != nil {}
        }
    }
}

extension `W3C.XML.Reader Tests` {

    struct Occurrence {
        let event: W3C.XML.Event
        let position: Lexer.Position
    }

    static func bytes(_ text: String) -> [Byte] {
        text.utf8.map { Byte(bitPattern: $0) }
    }

    static func position(_ before: String) -> Lexer.Position {
        W3C.XML.Reader.Source(encoding: .utf8).position(after: ArraySlice(bytes(before)))
    }

    static func sizes(_ count: Int) -> [Int] {
        Swift::Array(1...Swift::max(Swift::min(count, 12), 1)) + [Swift::max(count, 1)]
    }

    static func read(_ bytes: [Byte], size: Int) -> (events: [Occurrence], failure: W3C.XML.Parse.Error?) {
        var reader = W3C.XML.Reader()
        var events: [Occurrence] = []
        var start = 0
        do throws(W3C.XML.Parse.Error) {
            while true {
                while let event = try reader.next() {
                    events.append(Occurrence(event: event, position: reader.position))
                }
                guard start < bytes.count else { break }
                reader.append(bytes[start..<Swift::min(start + size, bytes.count)])
                start += size
            }
            reader.finish()
            while let event = try reader.next() {
                events.append(Occurrence(event: event, position: reader.position))
            }
        } catch {
            return (events, error)
        }
        return (events, nil)
    }

    static func events(_ document: W3C.XML.Document) -> [W3C.XML.Event] {
        var events: [W3C.XML.Event] = []
        if let declaration = document.declaration {
            events.append(.declaration(declaration))
        }
        var prologue = document.prologue.map(event)
        if let doctype = document.doctype {
            prologue.insert(.doctype(doctype), at: 0)
        }
        events += prologue
        append(document.root, to: &events)
        events += document.epilogue.map(event)
        return events
    }

    static func event(_ content: W3C.XML.Content) -> W3C.XML.Event {
        switch content {
        case .element(let element):
            .start(name: element.name, attributes: element.attributes, namespaces: element.namespaces)

        case .text(let text): .text(text)

        case .cdata(let text): .cdata(text)

        case .comment(let text): .comment(text)

        case .instruction(let instruction): .instruction(instruction)
        }
    }

    static func append(_ element: W3C.XML.Element, to events: inout [W3C.XML.Event]) {
        events.append(event(.element(element)))
        for content in element.content {
            if case .element(let child) = content {
                append(child, to: &events)
            } else {
                events.append(event(content))
            }
        }
        events.append(.end(name: element.name))
    }
}
