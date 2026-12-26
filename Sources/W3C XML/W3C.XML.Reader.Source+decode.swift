import ASCII
import Byte
import W3C

extension W3C.XML.Reader.Source {

    mutating func decode(_ encoding: W3C.XML.Encoding) {
        guard reason == nil else { return }
        var index = 0
        scalars: while index < raw.count {
            let available = raw.count - index
            let first = raw[index].bitPattern
            let scalar: Unicode.Scalar
            let width: Int

            switch encoding {
            case .iso8859_1:
                (scalar, width) = (Unicode.Scalar(first), 1)

            case .ascii:
                guard first < 0x80 else {
                    reason = .invalidBytes(encoding)
                    break scalars
                }
                (scalar, width) = (Unicode.Scalar(first), 1)

            case .utf8:
                decodeRuns()
                return

            case .utf16be, .utf16le:
                if available < 2, !isFinished { break scalars }
                guard available >= 2 else {
                    reason = .invalidBytes(encoding)
                    break scalars
                }
                let length = 0xD800...0xDBFF ~= code(at: index, encoding) ? 4 : 2
                if length > available, !isFinished { break scalars }
                var pairs: [UInt16] = []
                pairs.reserveCapacity(2)
                for offset in stride(from: index, to: index + Swift::min(length, available - available % 2), by: 2) {
                    pairs.append(code(at: offset, encoding))
                }
                var units = pairs.makeIterator()
                var parser = Unicode.UTF16.ForwardParser()
                guard case .valid(let encoded) = parser.parseScalar(from: &units) else {
                    reason = .invalidBytes(encoding)
                    break scalars
                }
                (scalar, width) = (Unicode.UTF16.decode(encoded), encoded.count * 2)
            }

            guard W3C.XML.isChar(scalar) else {
                reason = .forbiddenCharacter(scalar)
                break
            }
            append(scalar)
            index += width
        }
        raw.removeFirst(index)
    }

    private mutating func decodeRuns() {
        var index = 0
        var run = 0
        var follows = followsReturn
        while index < raw.count {
            let lead = raw[index].bitPattern
            if lead >= 0x20, lead < 0x80 {
                follows = false
                index += 1
                continue
            }
            var width = 1
            if lead >= 0x80 {
                let length = lead & 0xE0 == 0xC0 ? 2 : lead & 0xF0 == 0xE0 ? 3 : 4
                if length > raw.count - index, !isFinished { break }
                guard let valid = W3C.XML.Encoding.Text.width(of: raw[index...]) else {
                    reason = .invalidBytes(.utf8)
                    break
                }
                width = valid
            }
            if let scalar = W3C.XML.Encoding.Text.forbidden(in: raw[index...]) {
                reason = .forbiddenCharacter(scalar)
                break
            }
            let endsReturn = follows && lead == 0x0A
            follows = lead == 0x0D
            if follows || endsReturn {
                append(run: raw[run..<index])
                run = index + 1
                if endsReturn {
                    endReturn()
                } else {
                    append(run: [ASCII.Code.lf.byte][...])
                }
            }
            index += width
        }
        append(run: raw[run..<index])
        followsReturn = follows
        raw.removeFirst(index)
    }

    private func code(at index: Int, _ encoding: W3C.XML.Encoding) -> UInt16 {
        let high = encoding == .utf16be ? index : index + 1
        let low = encoding == .utf16be ? index + 1 : index
        return UInt16(raw[high].bitPattern) << 8 | UInt16(raw[low].bitPattern)
    }
}
