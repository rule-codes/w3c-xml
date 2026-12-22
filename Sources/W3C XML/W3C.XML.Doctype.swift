public import W3C

extension W3C.XML {

    public struct Doctype: Sendable, Hashable {

        public var name: String

        public var publicID: String?

        public var systemID: String?

        public var internalSubset: String?

        @inlinable
        public init(
            name: String,
            publicID: String? = nil,
            systemID: String? = nil,
            internalSubset: String? = nil
        ) {
            self.name = name
            self.publicID = publicID
            self.systemID = systemID
            self.internalSubset = internalSubset
        }
    }
}
