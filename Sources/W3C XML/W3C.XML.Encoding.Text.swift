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

        init(_ bytes: W3C.XML.Parse.ByteInput, offset: Int, end: Int) {
            self.bytes = bytes
            self.offset = offset
            self.end = end
        }
    }
}

extension W3C.XML.Encoding.Text {

    mutating func append(_ scalar: Unicode.Scalar, width: Int) -> Bool {
        let endsReturn = followsReturn && scalar == "\n"
        guard bytes.count < end || endsReturn else { return false }
        guard W3C.XML.isChar(scalar) else {
            reason = .forbiddenCharacter(scalar)
            return false
        }

        if scalar == "\r" {
            bytes.append(ASCII.Code.lf.byte)
        } else if !endsReturn {
            for unit in scalar.utf8 {
                bytes.append(Byte(bitPattern: unit))
            }
        }
        followsReturn = scalar == "\r"
        offset += width
        return true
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
            text.bytes.reserveCapacity(source.count / 2)
            decode(units(of: source), as: UTF16.self, into: &text)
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

        text.bytes.reserveCapacity(source.count)
        let rest = source[start...].lazy.map { $0.bitPattern }
        switch self {
        case .iso8859_1:
            for value in rest {
                guard text.append(Unicode.Scalar(value), width: 1) else { break }
            }

        case .ascii:
            decode(rest, as: Unicode.ASCII.self, into: &text)

        case .utf8, .utf16be, .utf16le:
            decode(rest, as: UTF8.self, into: &text)
        }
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
