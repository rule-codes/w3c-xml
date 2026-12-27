import ASCII
import Byte
import W3C

extension W3C.XML.Reader.Source {

    mutating func decode(_ encoding: W3C.XML.Encoding) {
        guard reason == nil else { return }
        let left =
            switch encoding {
            case .utf16be, .utf16le: decodeUnits(as: encoding)

            case .utf8, .iso8859_1, .ascii: decodeRuns(as: encoding)
            }
        guard !isFinished else {
            raw = []
            return
        }
        raw.removeAll(keepingCapacity: true)
        raw.append(contentsOf: left)
    }

    private mutating func decodeUnits(as encoding: W3C.XML.Encoding) -> [Byte] {
        var rest = ArraySlice(raw)
        while !rest.isEmpty {
            let first = encoding.unit(of: rest)
            let isPair = first.map { $0 & 0xFC00 == 0xD800 } == true
            guard let first, let second = isPair ? encoding.unit(of: rest.dropFirst(2)) : 0 else {
                if isFinished { reason = .invalidBytes(encoding) }
                break
            }
            guard let scalar = isPair ? Self.scalar(first, second) : Unicode.Scalar(first) else {
                reason = .invalidBytes(encoding)
                break
            }
            guard W3C.XML.isChar(scalar) else {
                reason = .forbiddenCharacter(scalar)
                break
            }
            append(scalar)
            rest = rest.dropFirst(isPair ? 4 : 2)
        }
        return Swift::Array(rest)
    }

    private mutating func append(_ scalar: Unicode.Scalar) {
        let endsReturn = followsReturn && scalar == "\n"
        followsReturn = scalar == "\r"
        if endsReturn {
            endReturn()
        } else if scalar == "\n" || scalar == "\r" {
            text.append(ASCII.Code.lf.byte)
            line += 1
        } else {
            for byte in scalar.utf8 {
                text.append(Byte(bitPattern: byte))
            }
        }
    }

    private mutating func decodeRuns(as encoding: W3C.XML.Encoding) -> [Byte] {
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

            if lead < 0x20 {
                guard lead == 0x09 || lead == 0x0A || lead == 0x0D else {
                    reason = .forbiddenCharacter(Unicode.Scalar(lead))
                    break
                }
                let endsReturn = follows && lead == 0x0A
                follows = lead == 0x0D
                if endsReturn {
                    endReturn()
                    run = index + 1
                } else if lead != 0x09 {
                    line += 1
                }
                if follows {
                    text.append(contentsOf: raw.slice(from: run, to: index))
                    text.append(ASCII.Code.lf.byte)
                    run = index + 1
                }
                index += 1
                continue
            }

            follows = false
            if encoding == .iso8859_1 {
                text.append(contentsOf: raw.slice(from: run, to: index))
                for byte in Unicode.Scalar(lead).utf8 {
                    text.append(Byte(bitPattern: byte))
                }
                index += 1
                run = index
                continue
            }
            let length = lead < 0xE0 ? 2 : lead < 0xF0 ? 3 : 4
            if encoding == .utf8, raw.count - index < length, !isFinished { break }
            guard encoding == .utf8, isScalar(lead, at: index) else {
                reason = .invalidBytes(encoding)
                break
            }
            if lead == 0xEF, let forbidden = forbidden(at: index) {
                reason = .forbiddenCharacter(forbidden)
                break
            }
            switch length {
            case 2: index += 2

            case 3: index += 3

            default: index += 4
            }
        }
        text.append(contentsOf: raw.slice(from: run, to: index))
        followsReturn = follows
        return Swift::Array(raw.dropFirst(index))
    }

    private func byte(at index: Int) -> UInt8 {
        index >= 0 && index < raw.count ? raw[index].bitPattern : 0
    }

    private func isContinuation(at index: Int) -> Bool {
        byte(at: index) & 0xC0 == 0x80
    }

    private func isScalar(_ lead: UInt8, at index: Int) -> Bool {
        let second: ClosedRange<UInt8>
        switch lead {
        case 0xC2...0xDF, 0xE1...0xEC, 0xEE, 0xEF, 0xF1...0xF3: second = 0x80...0xBF
        case 0xE0: second = 0xA0...0xBF
        case 0xED: second = 0x80...0x9F
        case 0xF0: second = 0x90...0xBF
        case 0xF4: second = 0x80...0x8F
        default: return false
        }
        guard second.contains(byte(at: index + 1)) else { return false }
        return (lead < 0xE0 || isContinuation(at: index + 2)) && (lead < 0xF0 || isContinuation(at: index + 3))
    }

    private func forbidden(at index: Int) -> Unicode.Scalar? {
        guard byte(at: index + 1) == 0xBF else { return nil }
        return switch byte(at: index + 2) {
        case 0xBE: "\u{FFFE}"
        case 0xBF: "\u{FFFF}"
        default: nil
        }
    }

    private static func scalar(_ lead: UInt16, _ trail: UInt16) -> Unicode.Scalar? {
        guard trail & 0xFC00 == 0xDC00 else { return nil }
        return Unicode.Scalar((UInt32(lead & 0x3FF) + 0x40) << 10 | UInt32(trail & 0x3FF))
    }
}
