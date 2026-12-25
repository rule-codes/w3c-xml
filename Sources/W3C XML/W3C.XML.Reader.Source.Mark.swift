import Byte
import Cardinal
import Lexer
import Ordinal
import Text
import W3C

extension W3C.XML.Reader.Source {

    struct Mark {

        var offset = 0

        private(set) var written = 0

        var returns = 0

        private var line: UInt = 1

        private var start = 0
    }
}

extension W3C.XML.Reader.Source.Mark {

    var position: Lexer.Position {
        Lexer.Position(
            offset: Text.Position(_unchecked: Ordinal(UInt(offset))),
            location: Text.Location(
                line: Text.Line.Number(line),
                column: Text.Line.Column(_unchecked: Cardinal(UInt(written - start + 1)))
            )
        )
    }

    mutating func advance(over byte: Byte, unit: Int, returns collapsed: [Int]) {
        let value = byte.bitPattern
        if unit == 2 {
            offset += value & 0xC0 == 0x80 ? 0 : value >= 0xF0 ? 4 : 2
        } else {
            offset += 1
        }
        if returns < collapsed.count, collapsed[returns] == written {
            offset += unit
            returns += 1
        }
        written += 1
        if value == 0x0A {
            line += 1
            start = written
        }
    }
}
