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
        var index = markup.startIndex
        for expected in "<?xml".utf8 {
            guard index < markup.endIndex, markup[index].bitPattern == expected else { return false }
            index += 1
        }
        return index < markup.endIndex && W3C.XML.isWhitespace(markup[index])
    }
}
