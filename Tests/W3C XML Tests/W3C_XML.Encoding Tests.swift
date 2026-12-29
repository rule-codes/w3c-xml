import Testing

@testable import W3C_XML

enum `W3C.XML.Encoding Tests` {}

extension `W3C.XML.Encoding Tests` {

    static func utf16(_ text: String, _ encoding: W3C.XML.Encoding, isMarked: Bool = true) -> [UInt8] {
        ((isMarked ? "\u{FEFF}" : "") + text).utf16.flatMap { unit in
            let high = UInt8(truncatingIfNeeded: unit >> 8)
            let low = UInt8(truncatingIfNeeded: unit)
            return encoding == .utf16be ? [high, low] : [low, high]
        }
    }

    static let ill: [[UInt8]] = [
        [0xC1, 0x81], [0xE0, 0x80, 0x80], [0xED, 0xA0, 0x80], [0xF0, 0x80, 0x80, 0x80], [0xF4, 0x90, 0x80, 0x80],
        [0xF5, 0x80, 0x80, 0x80], [0x80], [0xE2, 0x82], [0xE2, 0x82, 0x28],
    ]

    static func latin1(_ text: String) -> [UInt8] {
        text.utf16.map { UInt8(truncatingIfNeeded: $0) }
    }

    @Suite
    struct `Detection` {
        @Test
        func `a byte order mark states the encoding`() throws {
            #expect(try W3C.XML.Encoding(of: ArraySlice([Byte](utf8: "\u{FEFF}<a/>"))) == .utf8)
            for encoding in [W3C.XML.Encoding.utf16be, .utf16le] {
                let bytes = [Byte](bitPatterns: utf16("<a/>", encoding))
                #expect(try W3C.XML.Encoding(of: ArraySlice(bytes)) == encoding)
            }
        }

        @Test
        func `a document that states nothing is UTF-8`() throws {
            for text in ["<a/>", "<", "", "<?xml version='1.0'?><a/>"] {
                #expect(try W3C.XML.Encoding(of: ArraySlice([Byte](utf8: text))) == .utf8)
            }
        }

        @Test(arguments: [
            ("utf-8", W3C.XML.Encoding.utf8),
            ("ISO-8859-1", .iso8859_1),
            ("latin1", .iso8859_1),
            ("us-ascii", .ascii),
        ])
        func `the XML declaration states the encoding in any case`(name: String, encoding: W3C.XML.Encoding) throws {
            let text = "<?xml version=\"1.0\" encoding=\"\(name)\"?><a/>"
            #expect(try W3C.XML.Encoding(of: ArraySlice([Byte](utf8: text))) == encoding)
        }

        @Test
        func `UTF-16 without a mark is found from its declaration`() throws {
            for (name, encoding) in [("UTF-16BE", W3C.XML.Encoding.utf16be), ("UTF-16LE", .utf16le), ("UTF-16", .utf16be)] {
                let bytes = utf16("<?xml version='1.0' encoding='\(name)'?><a>é</a>", encoding, isMarked: false)
                #expect(try W3C.XML.Document(bytes).root.textContent == "é")
            }
        }

        @Test
        func `an encoding known from outside goes before the declaration`() throws {
            let bytes = latin1("<?xml version='1.0' encoding='UTF-8'?><a>é</a>")
            #expect(try W3C.XML.Document(bytes, encoding: .iso8859_1).root.textContent == "é")
        }

        @Test(arguments: [W3C.XML.Encoding.utf16be, .utf16le])
        func `bytes known to be UTF-16 are not read as ASCII`(encoding: W3C.XML.Encoding) {
            #expect(throws: W3C.XML.Parse.Error.self) {
                try W3C.XML.Document(latin1("<ab/>\n"), encoding: encoding)
            }
        }

        @Test
        func `a string is read as it is whatever its declaration states`() throws {
            let document = try W3C.XML.Document("<?xml version='1.0' encoding='Shift_JIS'?><a>é</a>")
            #expect(document.root.textContent == "é")
            #expect(document.declaration?.encoding == "Shift_JIS")
        }
    }

    @Suite
    struct `Decoding` {
        @Test(arguments: [W3C.XML.Encoding.utf16be, .utf16le])
        func `UTF-16 is read in both byte orders`(encoding: W3C.XML.Encoding) throws {
            let document = try W3C.XML.Document(
                utf16("<?xml version='1.0' encoding='UTF-16'?><é b='€'>\u{1F600}</é>", encoding)
            )
            #expect(document.root == W3C.XML.Element(name: "é", attributes: [.init(name: "b", value: "€")], content: [.text("\u{1F600}")]))
        }

        @Test
        func `ISO-8859-1 maps each byte to its own character`() throws {
            let document = try W3C.XML.Document(
                latin1("<?xml version='1.0' encoding='ISO-8859-1'?><a>\u{80}é\u{FF}</a>")
            )
            #expect(document.root.textContent == "\u{80}é\u{FF}")
        }

        @Test
        func `UTF-8 reads every width and every end of line`() throws {
            let written: String = "<a>\r\né\r\r\n€\n\r\u{1F600}\u{40000}\u{10FFFF}\u{F900}\u{7F}\u{85}\u{FFFD}\r</a>"
            let read: String = "\né\n\n€\n\n\u{1F600}\u{40000}\u{10FFFF}\u{F900}\u{7F}\u{85}\u{FFFD}\n"
            let document = try W3C.XML.Document([UInt8](written.utf8))
            #expect(document.root.textContent == read)
        }

        @Test(arguments: `W3C.XML.Encoding Tests`.ill)
        func `bytes that are no UTF-8 are refused where they start`(bytes: [UInt8]) {
            #expect(
                Fixture.failure { () throws(W3C.XML.Parse.Error) in
                    _ = try W3C.XML.Document([0x3C, 0x61, 0x3E] + bytes)
                } == Fixture.Failure(reason: .invalidBytes(.utf8), offset: 3)
            )
        }

        @Test(arguments: ["\u{1}", "\u{FFFE}", "\u{FFFF}"] as [Unicode.Scalar])
        func `a character that XML does not allow is refused`(character: Unicode.Scalar) {
            #expect(
                Fixture.reason { () throws(W3C.XML.Parse.Error) in
                    _ = try W3C.XML.Document("<a>\(Character(character))</a>")
                } == .forbiddenCharacter(character)
            )
        }

        @Test
        func `US-ASCII is read`() throws {
            let document = try W3C.XML.Document(latin1("<?xml version='1.0' encoding='US-ASCII'?><a>b\r\n</a>"))
            #expect(document.root.textContent == "b\n")
        }

        @Test
        func `a document that was not UTF-8 is written with the encoding it is written in`() throws {
            let document = try W3C.XML.Document(latin1("<?xml version='1.0' encoding='ISO-8859-1'?><a>é</a>"))
            let written = try document.encode()
            #expect(String(decoding: written, as: UTF8.self) == "<?xml version=\"1.0\" encoding=\"UTF-8\"?><a>é</a>")
            #expect(try W3C.XML.Document(written).root == document.root)
        }
    }

    @Suite
    struct `Failures` {
        @Test
        func `an encoding that is not supported is named`() {
            #expect(
                Fixture.reason { () throws(W3C.XML.Parse.Error) in
                    _ = try W3C.XML.Document(latin1("<?xml version='1.0' encoding='Shift_JIS'?><a/>"))
                } == .unsupportedEncoding("Shift_JIS")
            )
            #expect(
                Fixture.reason { () throws(W3C.XML.Parse.Error) in
                    _ = try W3C.XML.Document([0, 0, 0xFE, 0xFF, 0, 0, 0, 0x3C])
                } == .unsupportedEncoding("ISO-10646-UCS-4")
            )
            #expect(
                Fixture.reason { () throws(W3C.XML.Parse.Error) in
                    _ = try W3C.XML.Document([0x4C, 0x6F, 0xA7, 0x94])
                } == .unsupportedEncoding("EBCDIC")
            )
        }

        @Test
        func `invalid bytes give their encoding and place`() {
            #expect(
                Fixture.failure { () throws(W3C.XML.Parse.Error) in
                    _ = try W3C.XML.Document(latin1("<a>bé</a>"))
                } == Fixture.Failure(reason: .invalidBytes(.utf8), offset: 4)
            )
            #expect(
                Fixture.failure { () throws(W3C.XML.Parse.Error) in
                    _ = try W3C.XML.Document([0x3C, 0x61, 0x3E, 0xC0, 0xAF])
                } == Fixture.Failure(reason: .invalidBytes(.utf8), offset: 3)
            )
            let ascii = "<?xml version='1.0' encoding='US-ASCII'?>"
            #expect(
                Fixture.failure { () throws(W3C.XML.Parse.Error) in
                    _ = try W3C.XML.Document(latin1(ascii + "<a>é</a>"))
                } == Fixture.Failure(reason: .invalidBytes(.ascii), offset: ascii.utf8.count + 3)
            )
        }

        @Test
        func `half a UTF-16 unit and half a surrogate pair are invalid`() {
            #expect(
                Fixture.failure { () throws(W3C.XML.Parse.Error) in
                    _ = try W3C.XML.Document(utf16("<a/>", .utf16be) + [0x20])
                } == Fixture.Failure(reason: .invalidBytes(.utf16be), offset: 10)
            )
            #expect(
                Fixture.failure { () throws(W3C.XML.Parse.Error) in
                    _ = try W3C.XML.Document(utf16("<a>", .utf16be) + [0xD8, 0x00] + utf16("</a>", .utf16be, isMarked: false))
                } == Fixture.Failure(reason: .invalidBytes(.utf16be), offset: 8)
            )
        }

        @Test
        func `the place of an error is that of the bytes as they were written`() {
            let tags = W3C.XML.Parse.Error.Reason.mismatchedTags(open: "b", close: "a")
            let text = "<a>\r\n\r<b>é</a>"
            #expect(Fixture.failure { () throws(W3C.XML.Parse.Error) in _ = try W3C.XML.Document(text) } == Fixture.Failure(reason: tags, offset: 11))
            for encoding in [W3C.XML.Encoding.utf16be, .utf16le] {
                #expect(
                    Fixture.failure { () throws(W3C.XML.Parse.Error) in
                        _ = try W3C.XML.Document(utf16(text, encoding))
                    } == Fixture.Failure(reason: tags, offset: 22)
                )
            }
            let error = Fixture.error { () throws(W3C.XML.Parse.Error) in _ = try W3C.XML.Document(text) }
            #expect(error?.position.location.line.underlying == 3)
        }

        @Test
        func `a declaration that contradicts the bytes is refused`() {
            #expect(
                Fixture.reason { () throws(W3C.XML.Parse.Error) in
                    _ = try W3C.XML.Document(latin1("<?xml version='1.0' encoding='UTF-16'?><a/>"))
                } == .encodingMismatch(stated: "UTF-16", found: .utf8)
            )
            #expect(
                Fixture.reason { () throws(W3C.XML.Parse.Error) in
                    _ = try W3C.XML.Document(utf16("<?xml version='1.0' encoding='utf-8'?><a/>", .utf16be))
                } == .encodingMismatch(stated: "utf-8", found: .utf16be)
            )
            #expect(
                Fixture.reason { () throws(W3C.XML.Parse.Error) in
                    _ = try W3C.XML.Document([0xEF, 0xBB, 0xBF] + latin1("<?xml version='1.0' encoding='ISO-8859-1'?><a/>"))
                } == .encodingMismatch(stated: "ISO-8859-1", found: .utf8)
            )
            #expect(
                Fixture.reason { () throws(W3C.XML.Parse.Error) in
                    _ = try W3C.XML.Document(utf16("<?xml version='1.0'?><a/>", .utf16le, isMarked: false))
                } == .encodingMismatch(stated: "UTF-8", found: .utf16le)
            )
        }

        @Test(arguments: ["", "8bit", "utf:8", "a b"])
        func `a name that no encoding can have is refused`(name: String) {
            #expect(
                Fixture.reason { () throws(W3C.XML.Parse.Error) in
                    _ = try W3C.XML.Document("<?xml version='1.0' encoding='\(name)'?><a/>")
                } == .expected("encoding name")
            )
        }

        @Test
        func `the encoding and the standalone statement follow white space`() {
            for rest in ["encoding='UTF-8'", "standalone='yes'"] {
                #expect(
                    Fixture.reason { () throws(W3C.XML.Parse.Error) in
                        _ = try W3C.XML.Document("<?xml version='1.0'\(rest)?><a/>")
                    } == .expected("whitespace")
                )
            }
        }
    }
}

private enum Fixture {
    struct Failure: Equatable {
        let reason: W3C.XML.Parse.Error.Reason
        let offset: Int
    }

    static func failure(_ body: () throws(W3C.XML.Parse.Error) -> Void) -> Failure? {
        error(body).map { Failure(reason: $0.reason, offset: Int(bitPattern: $0.position.offset)) }
    }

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
