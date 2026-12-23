public import Lexer
public import W3C

extension W3C.XML.Parse {

    public struct Error: Swift::Error, Sendable, Hashable {

        public let reason: Reason

        public let position: Lexer.Position

        public let opening: Lexer.Position?

        @inlinable
        public init(reason: Reason, position: Lexer.Position, opening: Lexer.Position? = nil) {
            self.reason = reason
            self.position = position
            self.opening = opening
        }
    }
}

extension W3C.XML.Parse.Error: CustomStringConvertible {
    public var description: String {
        guard let opening else { return "\(reason) at \(position)" }
        return "\(reason) at \(position), opened at \(opening)"
    }
}
