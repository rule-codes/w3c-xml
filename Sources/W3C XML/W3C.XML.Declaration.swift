import Byte
import Parser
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

extension W3C.XML.Declaration {

    static func opens(_ markup: W3C.XML.Parse.ByteInput) -> Bool {
        let opening = "<?xml".utf8
        guard markup.lazy.map({ $0.bitPattern }).starts(with: opening) else { return false }
        return markup.dropFirst(opening.count).first.map { W3C.XML.isWhitespace($0) } ?? false
    }
}
