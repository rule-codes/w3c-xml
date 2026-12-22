public import W3C

extension W3C.XML {

    public struct Attribute: Sendable, Hashable {

        public var name: Name

        public var value: String

        @inlinable
        public init(name: Name, value: String) {
            self.name = name
            self.value = value
        }

        @inlinable
        public init(name: String, value: String) {
            self.name = Name(name)
            self.value = value
        }
    }
}
