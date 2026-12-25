import Byte
import Cursor
import Lexer
import Ordinal
import Text
import W3C

extension W3C.XML.Parse {

    struct Source {

        let input: ArraySlice<Byte>

        private(set) var text: ArraySlice<Byte>

        private var encoding: W3C.XML.Encoding?

        private var expansion: (start: Int, inclusions: [W3C.XML.Entity.Inclusion])?

        init(_ input: ArraySlice<Byte>) {
            self.input = input
            text = input.prefix(0)
        }
    }
}

extension W3C.XML.Parse.Source {

    mutating func read(as known: W3C.XML.Encoding?) throws(W3C.XML.Parse.Fault) {
        do throws(W3C.XML.Parse.Error.Reason) {
            let encoding = if let known { known } else { try W3C.XML.Encoding(of: input) }
            let decoded = encoding.text(of: input)
            self.encoding = encoding
            text = decoded.bytes
            if let reason = decoded.reason { throw reason }
        } catch {
            throw W3C.XML.Parse.Fault(reason: error, offset: text.endIndex)
        }
    }

    mutating func expand(from start: Int, _ inclusions: [W3C.XML.Entity.Inclusion]) {
        expansion = (start, inclusions)
    }

    func error(_ fault: W3C.XML.Parse.Fault) -> W3C.XML.Parse.Error {
        W3C.XML.Parse.Error(
            reason: fault.reason,
            position: position(of: fault.offset),
            opening: fault.opening.map { position(of: $0) }
        )
    }

    private func position(of index: Int) -> Lexer.Position {
        let read = written(index) - text.startIndex
        let offset = offset(upTo: read)
        return Lexer.Position(
            offset: Text.Position(_unchecked: Ordinal(UInt(offset))),
            location: Text.Location(of: Text.Position(_unchecked: Ordinal(UInt(read))), scanning: text)
        )
    }

    private func offset(upTo read: Int) -> Int {
        switch encoding {
        case nil: return 0

        case .utf16be, .utf16le: return encoding?.text(of: input, upTo: read).offset ?? 0

        case .utf8, .ascii, .iso8859_1:
            var source = input
            if encoding == .utf8 {
                _ = source.xmlSkipByteOrderMark()
            }
            var offset = source.startIndex - input.startIndex
            var produced = 0
            var followsReturn = false
            for byte in source {
                let value = byte.bitPattern
                if followsReturn, value == 0x0A {
                    followsReturn = false
                } else {
                    guard produced < read else { break }
                    produced += encoding == .iso8859_1 && value >= 0x80 ? 2 : 1
                    followsReturn = value == 0x0D
                }
                offset += 1
            }
            return offset
        }
    }

    private func written(_ index: Int) -> Int {
        guard let expansion else { return index }
        guard let inclusion = expansion.inclusions.last(where: { $0.expanded.lowerBound <= index }) else {
            return expansion.start + index
        }
        guard index >= inclusion.expanded.upperBound else {
            return expansion.start + inclusion.reference.lowerBound
        }
        return expansion.start + inclusion.reference.upperBound + (index - inclusion.expanded.upperBound)
    }
}
