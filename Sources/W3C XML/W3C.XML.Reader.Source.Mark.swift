import Byte
import Cardinal
import Lexer
import Ordinal
import Text
import W3C

extension W3C.XML.Reader.Source {

    struct Mark {

        private var offset: UInt = 0

        private(set) var line: UInt = 1

        private var column: UInt = 1

        var returns = 0

        init() {}
    }
}

extension W3C.XML.Reader.Source.Mark {

    var position: Lexer.Position {
        Lexer.Position(
            offset: Text.Position(_unchecked: Ordinal(offset)),
            location: Text.Location(
                line: Text.Line.Number(line),
                column: Text.Line.Column(_unchecked: Cardinal(column))
            )
        )
    }

    mutating func skip(_ bytes: ArraySlice<Byte>) {
        for _ in bytes { offset += 1 }
    }

    mutating func endReturn(in encoding: W3C.XML.Encoding?) {
        if encoding == .utf16be || encoding == .utf16le {
            offset += 2
        } else {
            offset += 1
        }
    }

    mutating func advance(over bytes: ArraySlice<Byte>, in encoding: W3C.XML.Encoding?, returns collapsed: [UInt]) {
        for byte in bytes {
            let value = byte.bitPattern
            let isContinuation = value & 0xC0 == 0x80
            switch encoding {
            case .utf16be, .utf16le:
                if value >= 0xF0 {
                    offset += 4
                } else if !isContinuation {
                    offset += 2
                }

            case .iso8859_1:
                if !isContinuation { offset += 1 }

            case .utf8, .ascii, nil:
                offset += 1
            }
            if value == 0x0A {
                line += 1
                column = 1
                if returns >= 0, returns < collapsed.count, collapsed[returns] == line {
                    endReturn(in: encoding)
                    returns += 1
                }
            } else {
                column += 1
            }
        }
    }
}
