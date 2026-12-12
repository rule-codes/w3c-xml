public import W3C

extension W3C.XML {

    public struct Declaration: Sendable, Hashable {

        public var version: Version

        public var encoding: String?

        public var standalone: Bool?

        @inlinable
        public init(
            version: Version = .v1_0,
            encoding: String? = nil,
            standalone: Bool? = nil
        ) {
            self.version = version
            self.encoding = encoding
            self.standalone = standalone
        }
    }
}

extension W3C.XML.Declaration: CustomStringConvertible {
    public var description: String {
        var result = ""
        result.reserveCapacity(64 + (encoding?.utf8.count ?? 0))
        result += "<?xml version=\""
        result += version.rawValue
        result += "\""

        if let encoding {
            result += " encoding=\""
            result += encoding
            result += "\""
        }

        if let standalone {
            result += standalone ? " standalone=\"yes\"" : " standalone=\"no\""
        }

        result += "?>"
        return result
    }
}
