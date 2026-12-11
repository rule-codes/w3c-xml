public import W3C

extension W3C.XML.Entity {

    public struct Limits: Sendable, Hashable {

        public var depth: Int

        public var expandedBytes: Int

        @inlinable
        public init() {
            self.depth = 16
            self.expandedBytes = 1 << 22
        }
    }
}
