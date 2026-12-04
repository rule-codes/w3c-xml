public import Cardinal
public import W3C

extension W3C.XML.Parse {

    public struct Depth: Sendable, Hashable {

        public let value: Int

        public let limit: Int

        /// A nesting depth of `value` elements, which may not exceed `limit` elements.
        @inlinable
        public init(value: Cardinal = 0, limit: Cardinal = 512) {
            self.value = Int(clamping: value)
            self.limit = Int(clamping: limit)
        }
    }
}

extension W3C.XML.Parse.Depth {

    @available(
        *,
        deprecated,
        message: "rewrite: Depth.init(value: Cardinal(UInt(clamping: $0)), limit: Cardinal(UInt(clamping: $1)))"
    )
    @_disfavoredOverload
    @inlinable
    public init(value: some BinaryInteger, limit: some BinaryInteger) {
        self.init(value: Cardinal(UInt(clamping: value)), limit: Cardinal(UInt(clamping: limit)))
    }

    @available(*, deprecated, message: "rewrite: Depth.init(value: Cardinal(UInt(clamping: $0)))")
    @_disfavoredOverload
    @inlinable
    public init(value: some BinaryInteger) {
        self.init(value: Cardinal(UInt(clamping: value)))
    }

    @available(*, deprecated, message: "rewrite: Depth.init(limit: Cardinal(UInt(clamping: $0)))")
    @_disfavoredOverload
    @inlinable
    public init(limit: some BinaryInteger) {
        self.init(limit: Cardinal(UInt(clamping: limit)))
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
