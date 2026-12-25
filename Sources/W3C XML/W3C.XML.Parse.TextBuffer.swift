import ASCII
import Byte

extension W3C.XML.Parse {

    @usableFromInline
    struct TextBuffer {
        private var text = ""
        private var pending: [Byte] = []

        @usableFromInline
        init() {}
    }
}

extension W3C.XML.Parse.TextBuffer {

    @usableFromInline
    mutating func append(_ byte: Byte) {
        guard byte.bitPattern < 0x80 else {
            pending.append(byte)
            return
        }
        decodePending()
        text.unicodeScalars.append(Unicode.Scalar(byte.bitPattern))
    }

    @usableFromInline
    mutating func append(_ string: String) {
        decodePending()
        text += string
    }

    @usableFromInline
    mutating func finish() -> String {
        decodePending()
        return text
    }

    private mutating func decodePending() {
        guard !pending.isEmpty else { return }
        text += String(decoding: pending.lazy.map { $0.bitPattern }, as: UTF8.self)
        pending.removeAll(keepingCapacity: true)
    }
}
