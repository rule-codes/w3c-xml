import Byte
import Cursor
import Parser
public import W3C

extension W3C.XML.Parse {

    public struct Depth: Sendable, Hashable {

        public let value: Int

        public let limit: Int

        @inlinable
        public init(value: Int = 0, limit: Int = 512) {
            self.value = value
            self.limit = limit
        }
    }
}

extension W3C.XML.Parse.Depth {

    @inlinable
    public func incremented() -> Self {
        Self(value: value + 1, limit: limit)
    }

    @inlinable
    public var isExceeded: Bool {
        value > limit
    }
}
