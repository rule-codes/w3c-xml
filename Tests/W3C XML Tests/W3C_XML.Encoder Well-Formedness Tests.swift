import Testing

@testable import W3C_XML

extension `W3C.XML.Encoder Tests` {
    @Suite
    struct `Well-formed output` {
        @Test
        func `CDATA containing the end marker is split`() throws {
            let element = W3C.XML.Element(name: "root", content: [.cdata("a]]>b")])
            let output = String(decoding: try element.encode(), as: UTF8.self)
            #expect(output == "<root><![CDATA[a]]]]><![CDATA[>b]]></root>")
            let parsed = try W3C.XML.Document(output)
            #expect(parsed.root.content == [.cdata("a]]"), .cdata(">b")])
        }

        @Test(arguments: ["a--b", "a-", "a\rb", "a\u{1}"])
        func `a comment that would not read back is refused`(text: String) throws {
            let element = W3C.XML.Element(name: "root", content: [.comment(text)])
            #expect(throws: W3C.XML.Encode.Error.self) { try element.encode() }
        }

        @Test
        func `instruction data containing the end marker is refused`() throws {
            let instruction = W3C.XML.Instruction(target: "pi", data: "a?>b?")
            let element = W3C.XML.Element(name: "root", content: [.instruction(instruction)])
            #expect(throws: W3C.XML.Encode.Error.instruction(instruction)) { try element.encode() }
        }

        @Test(arguments: ["x><evil/><x", "a b", "", "1a", "a\u{1}", "<", "a="])
        func `a text that is not an XML name is no name`(text: String) throws {
            #expect(throws: W3C.XML.Name.Error.self) { try W3C.XML.Name(text) }
            #expect(throws: W3C.XML.Name.Error.self) { try W3C.XML.Name(local: text) }
            #expect(throws: W3C.XML.Name.Error.self) { try W3C.XML.Name(local: "a", prefix: text.isEmpty ? "a:b" : text) }
        }

        @Test
        func `a colon stands only between the prefix and the local part`() throws {
            #expect(throws: W3C.XML.Name.Error.self) { try W3C.XML.Name(local: "a:b") }
            #expect(throws: W3C.XML.Name.Error.self) { try W3C.XML.Name(local: "b", prefix: "a:c") }
        }

        @Test
        func `U+0001 in text is refused`() throws {
            let element = W3C.XML.Element(name: "root", content: [.text("a\u{1}b")])
            #expect(throws: W3C.XML.Encode.Error.character("\u{1}")) { try element.encode() }
        }

        @Test
        func `U+0001 in an attribute is refused`() throws {
            let element = W3C.XML.Element(name: "root", attributes: [W3C.XML.Attribute(name: "a", value: "\u{1}")])
            #expect(throws: W3C.XML.Encode.Error.character("\u{1}")) { try element.encode() }
        }

        @Test
        func `an attribute written twice is refused`() throws {
            let attribute = W3C.XML.Attribute(name: "a", value: "1")
            let element = W3C.XML.Element(name: "root", attributes: [attribute, attribute])
            #expect(throws: W3C.XML.Encode.Error.attribute(repeated: "a")) { try element.encode() }
        }

        @Test
        func `text outside the root element is refused`() throws {
            let document = W3C.XML.Document(root: W3C.XML.Element(name: "root"), prologue: [.text("<evil/>")])
            #expect(throws: W3C.XML.Encode.Error.outsideRoot(.text("<evil/>"))) { try document.encode() }
        }

        @Test
        func `random names, texts and attribute values read back equal or are refused`() throws {
            let alphabet: [String] = [
                "a", "Z", "_", ":", "-", ".", "1", " ", "\t", "\n", "\r", "<", ">", "&", "\"", "'", "/", "=", "]", "é", "\u{B7}",
                "\u{1}", "\u{FFFE}", "\u{FFFD}", "\u{1F600}",
            ]
            var generator = Seeded(state: 0x5EED)
            func random() -> String {
                var text = ""
                for _ in 0..<Int.random(in: 0...8, using: &generator) {
                    text += alphabet.randomElement(using: &generator) ?? "a"
                }
                return text
            }
            for _ in 0..<5_000 {
                let key = random()
                let value = random()
                let name: W3C.XML.Name
                do throws(W3C.XML.Name.Error) { name = try W3C.XML.Name(key) } catch { continue }
                let element = W3C.XML.Element(
                    name: name,
                    attributes: [W3C.XML.Attribute(name: name, value: value)],
                    content: value.isEmpty ? [] : [.text(value)]
                )
                guard W3C.XML.refused(in: value) == nil else {
                    #expect(throws: W3C.XML.Encode.Error.self) { try element.encode() }
                    continue
                }
                let read = try W3C.XML.Document(element.encode(), namespaces: .unchecked).root
                #expect(read == element)
            }
        }
    }
}

private struct Seeded: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var mixed = state
        mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
        return mixed ^ (mixed >> 31)
    }
}
