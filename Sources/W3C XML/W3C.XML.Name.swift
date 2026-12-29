public import W3C

extension W3C.XML {

    public struct Name: Sendable, Hashable {

        public private(set) var local: String

        public private(set) var prefix: String?

        @usableFromInline
        package init(unchecked qualified: String) {
            if let colonIndex = qualified.utf8.firstIndex(of: UInt8(ascii: ":")) {
                self.prefix = String(qualified[..<colonIndex])
                self.local = String(qualified[qualified.utf8.index(after: colonIndex)...])
            } else {
                self.prefix = nil
                self.local = qualified
            }
        }
    }
}

extension W3C.XML.Name {

    @inlinable
    public var qualified: String {
        if let prefix {
            return "\(prefix):\(local)"
        }
        return local
    }
}

extension W3C.XML.Name {

    public init(_ qualified: String) throws(Error) {
        guard !qualified.isEmpty, Self.refused(in: qualified) == nil else { throw .notAName(qualified) }
        self.init(unchecked: qualified)
    }

    public init(local: String, prefix: String? = nil) throws(Error) {
        if let prefix {
            guard !prefix.utf8.contains(UInt8(ascii: ":")) else { throw .notAName("\(prefix):\(local)") }
            try self.init("\(prefix):\(local)")
        } else {
            guard !local.utf8.contains(UInt8(ascii: ":")) else { throw .notAName(local) }
            try self.init(local)
        }
    }

    private static func refused(in text: String) -> Unicode.Scalar? {
        var scalars = text.unicodeScalars.makeIterator()
        guard let first = scalars.next() else { return nil }
        guard W3C.XML.isNameStartChar(first) else { return first }
        while let scalar = scalars.next() {
            guard W3C.XML.isNameChar(scalar) else { return scalar }
        }
        return nil
    }
}

extension W3C.XML.Name: CustomStringConvertible {
    public var description: String {
        qualified
    }
}

extension W3C.XML.Name: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        do throws(Error) {
            try self.init(value)
        } catch {
            preconditionFailure("a string literal that is not an XML name")
        }
    }
}
