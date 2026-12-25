import Byte
import Cursor
import Parser
import W3C

extension W3C.XML.Encoding {

    struct Text {

        fileprivate(set) var bytes: W3C.XML.Parse.ByteInput

        private(set) var offset: Int

        fileprivate(set) var reason: W3C.XML.Parse.Error.Reason?

        private let end: Int

        private var followsReturn = false

        private var output: [Byte] = []

        init(_ bytes: W3C.XML.Parse.ByteInput, offset: Int, end: Int) {
            self.bytes = bytes
            self.offset = offset
            self.end = end
        }
    }
}

extension W3C.XML.Encoding.Text {

    mutating func reserve(_ capacity: Int) {
        output.reserveCapacity(capacity)
        output.append(contentsOf: bytes)
    }

    mutating func finish() {
        bytes = output[...]
    }

    mutating func append(_ scalar: Unicode.Scalar, width: Int) -> Bool {
        let endsReturn = followsReturn && scalar == "\n"
        guard output.count < end || endsReturn else { return false }
        guard W3C.XML.isChar(scalar) else {
            reason = .forbiddenCharacter(scalar)
            return false
        }

        if scalar == "\r" {
            output.append(ASCII.Code.lf.byte)
        } else if !endsReturn {
            if scalar.isASCII {
                output.append(Byte(bitPattern: UInt8(truncatingIfNeeded: scalar.value)))
            } else {
                for unit in scalar.utf8 {
                    output.append(Byte(bitPattern: unit))
                }
            }
        }
        followsReturn = scalar == "\r"
        offset += width
        return true
    }

    @discardableResult
    mutating func append(utf8 source: W3C.XML.Parse.ByteInput) -> Bool {
        let room = end - output.count
        var written = 0
        var index = source.startIndex
        var run = index
        while index < source.endIndex {
            let lead = source[index].bitPattern
            if lead &- 0x20 < 0x60, written < room {
                followsReturn = false
                written += 1
                index += 1
                continue
            }
            var width = 1
            if lead >= 0x80 {
                guard let length = Self.width(of: source[index...]) else {
                    reason = .invalidBytes(.utf8)
                    break
                }
                width = length
            }
            let endsReturn = followsReturn && lead == 0x0A
            guard written < room || endsReturn else { break }
            if let scalar = Self.forbidden(in: source[index...]) {
                reason = .forbiddenCharacter(scalar)
                break
            }
            if lead == 0x0D || endsReturn {
                output.append(contentsOf: source[run..<index])
                run = index + 1
                if !endsReturn {
                    output.append(ASCII.Code.lf.byte)
                    written += 1
                }
            } else {
                written += width
            }
            followsReturn = lead == 0x0D
            index += width
        }
        output.append(contentsOf: source[run..<index])
        offset += index - source.startIndex
        return index == source.endIndex
    }

    private static func width(of bytes: W3C.XML.Parse.ByteInput) -> Int? {
        let width: Int
        let second: ClosedRange<UInt8>
        switch bytes[bytes.startIndex].bitPattern {
        case 0xC2...0xDF: (width, second) = (2, 0x80...0xBF)
        case 0xE0: (width, second) = (3, 0xA0...0xBF)
        case 0xE1...0xEC, 0xEE, 0xEF: (width, second) = (3, 0x80...0xBF)
        case 0xED: (width, second) = (3, 0x80...0x9F)
        case 0xF0: (width, second) = (4, 0x90...0xBF)
        case 0xF1...0xF3: (width, second) = (4, 0x80...0xBF)
        case 0xF4: (width, second) = (4, 0x80...0x8F)
        default: return nil
        }
        guard bytes.count >= width, second.contains(bytes[bytes.startIndex + 1].bitPattern) else { return nil }
        for index in bytes.startIndex + 2..<bytes.startIndex + width where bytes[index].bitPattern & 0xC0 != 0x80 {
            return nil
        }
        return width
    }

    private static func forbidden(in bytes: W3C.XML.Parse.ByteInput) -> Unicode.Scalar? {
        let lead = bytes[bytes.startIndex].bitPattern
        if lead < 0x20 {
            return lead == 0x09 || lead == 0x0A || lead == 0x0D ? nil : Unicode.Scalar(lead)
        }
        guard lead == 0xEF, bytes[bytes.startIndex + 1].bitPattern == 0xBF else { return nil }
        return switch bytes[bytes.startIndex + 2].bitPattern {
        case 0xBE: "\u{FFFE}"
        case 0xBF: "\u{FFFF}"
        default: nil
        }
    }
}

extension W3C.XML.Encoding {

    func text(of entity: W3C.XML.Parse.ByteInput, upTo end: Int = .max) -> Text {
        var source = entity

        if self == .utf16be || self == .utf16le {
            if units(of: source.prefix(2)).elementsEqual([0xFEFF]) {
                source = source.dropFirst(2)
            }
            var text = Text([], offset: source.startIndex - entity.startIndex, end: end)
            text.reserve(source.count / 2)
            decode(units(of: source), as: UTF16.self, into: &text)
            text.finish()
            if text.reason == nil, !source.count.isMultiple(of: 2) {
                text.reason = .invalidBytes(self)
            }
            return text
        }

        if self == .utf8 {
            _ = source.xmlSkipByteOrderMark()
        }
        let start =
            source.firstIndex { byte in
                let value = byte.bitPattern
                return value >= 0x7F || value < 0x20 && value != 0x09 && value != 0x0A
            } ?? source.endIndex
        let plain = source[..<start].prefix(end)
        var text = Text(plain, offset: plain.endIndex - entity.startIndex, end: end)
        guard plain.count < end, start < source.endIndex else { return text }

        text.reserve(source.count)
        switch self {
        case .iso8859_1, .ascii:
            let high = source[start...].firstIndex { $0.bitPattern >= 0x80 } ?? source.endIndex
            guard text.append(utf8: source[start..<high]), high < source.endIndex else { break }
            guard self == .iso8859_1 else {
                text.reason = .invalidBytes(self)
                break
            }
            for byte in source[high...] {
                guard text.append(Unicode.Scalar(byte.bitPattern), width: 1) else { break }
            }

        case .utf8, .utf16be, .utf16le:
            text.append(utf8: source[start...])
        }
        text.finish()
        return text
    }

    private func decode<Form: Unicode.Encoding>(
        _ units: some Swift::Sequence<Form.CodeUnit>,
        as form: Form.Type,
        into text: inout Text
    ) {
        var units = units.makeIterator()
        var parser = Form.ForwardParser()
        while true {
            switch parser.parseScalar(from: &units) {
            case .valid(let encoded):
                let width = encoded.count * (Form.CodeUnit.bitWidth / 8)
                guard text.append(Form.decode(encoded), width: width) else { return }

            case .error:
                text.reason = .invalidBytes(self)
                return

            case .emptyInput:
                return
            }
        }
    }
}
