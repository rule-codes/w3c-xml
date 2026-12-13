public import Cardinal
public import W3C

extension W3C.XML.Parse {

    public struct Depth: Sendable, Hashable {

        public let value: Int

        public let limit: Int

        @inlinable
        public init(value: Cardinal = 0, limit: Cardinal = 512) {
            self.value = Int(clamping: value)
            self.limit = Int(clamping: limit)
        }
    }
}

extension W3C.XML.Parse.Depth {

    @inlinable
    public func incremented() -> Self {
        Self(value: Cardinal(UInt(value + 1)), limit: Cardinal(UInt(clamping: limit)))
    }

    @inlinable
    public var isExceeded: Bool {
        value > limit
    }
}
