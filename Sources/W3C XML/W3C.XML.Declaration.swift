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
