import Byte

extension W3C.XML.Parse {

    @usableFromInline
    struct TextBuffer {
        private var bytes: [UInt8] = []

        @usableFromInline
        init() {}
    }
}

extension W3C.XML.Parse.TextBuffer {

    @usableFromInline
    mutating func append(_ byte: Byte) {
        if bytes.isEmpty {
            bytes.reserveCapacity(16)
        }
        bytes.append(byte.bitPattern)
    }

    @usableFromInline
    mutating func append(_ string: String) {
        bytes.append(contentsOf: string.utf8)
    }

    @usableFromInline
    func finish() -> String {
        String(decoding: bytes, as: UTF8.self)
    }
}
