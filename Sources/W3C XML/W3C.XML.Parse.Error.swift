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
        var text = position.description
        text.insert(contentsOf: " at ", at: text.startIndex)
        text.insert(contentsOf: reason.description, at: text.startIndex)
        guard let opening else { return text }
        text += ", opened at "
        text += opening.description
        return text
    }
}
