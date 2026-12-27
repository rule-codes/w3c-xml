import Byte
import Lexer
import W3C

extension W3C.XML.Parse {

    struct Source {

        let input: ArraySlice<Byte>

        private(set) var text: ArraySlice<Byte>

        private var decoded = W3C.XML.Reader.Source(encoding: nil)

        private var expanded: W3C.XML.Entity.Expanded?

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
            guard !Self.isPlain(input, in: encoding) else {
                text = input
                return
            }
            decoded = W3C.XML.Reader.Source(input, as: encoding)
            text = ArraySlice(decoded.text)
            if let reason = decoded.reason { throw reason }
        } catch {
            throw W3C.XML.Parse.Fault(reason: error, offset: text.endIndex)
        }
    }

    private static func isPlain(_ input: ArraySlice<Byte>, in encoding: W3C.XML.Encoding) -> Bool {
        guard encoding != .utf16be, encoding != .utf16le else { return false }
        return input.allSatisfy { byte in
            let value = byte.bitPattern
            return value < 0x80 && value >= 0x20 || value == 0x09 || value == 0x0A
        }
    }

    mutating func expand(_ written: ArraySlice<Byte>, _ inclusions: [W3C.XML.Entity.Inclusion]) {
        expanded = W3C.XML.Entity.Expanded(written: written, inclusions: inclusions)
    }

    func error(_ fault: W3C.XML.Parse.Fault) -> W3C.XML.Parse.Error {
        W3C.XML.Parse.Error(
            reason: fault.reason,
            position: decoded.position(after: written(before: fault.offset)),
            opening: fault.opening.map { decoded.position(after: written(before: $0)) }
        )
    }

    private func written(before index: Int) -> ArraySlice<Byte> {
        guard let expanded else { return text.before(index) }
        let read = expanded.written(before: index)
        return text.dropLast(expanded.written.dropFirst(read.count).count)
    }
}
