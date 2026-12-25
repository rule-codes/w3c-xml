public import W3C

extension W3C.XML {

    public struct Name: Sendable, Hashable {

        public var local: String

        public var prefix: String?

        @inlinable
        public init(local: String, prefix: String? = nil) {
            self.local = local
            self.prefix = prefix
        }
    }
}

extension W3C.XML.Name {

    @inlinable
    public var qualified: String {
        if let prefix {
            return "\(prefix):\(local)"
        }
        return local
    }
}

extension W3C.XML.Name {

    @inlinable
    public init(_ qualified: String) {
        if let colonIndex = qualified.utf8.firstIndex(of: UInt8(ascii: ":")) {
            self.prefix = String(qualified[..<colonIndex])
            self.local = String(qualified[qualified.utf8.index(after: colonIndex)...])
        } else {
            self.prefix = nil
            self.local = qualified
        }
    }
}

extension W3C.XML.Name: CustomStringConvertible {
    public var description: String {
        qualified
    }
}

extension W3C.XML.Name: ExpressibleByStringLiteral {
    @inlinable
    public init(stringLiteral value: String) {
        self.init(value)
    }
}
