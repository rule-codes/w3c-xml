import Byte
public import Cardinal
import Parser
public import W3C

extension W3C.XML {

    public struct Document: Sendable, Hashable {

        public var declaration: Declaration?

        public var doctype: Doctype?

        public var root: Element

        public var prologue: [Content]

        public var epilogue: [Content]

        @inlinable
        public init(
            declaration: Declaration? = nil,
            doctype: Doctype? = nil,
            root: Element,
            prologue: [Content] = [],
            epilogue: [Content] = []
        ) {
            self.declaration = declaration
            self.doctype = doctype
            self.root = root
            self.prologue = prologue
            self.epilogue = epilogue
        }
    }
}

extension W3C.XML.Document {

    public init(
        _ string: String,
        depth: Cardinal = 10000,
        limits: W3C.XML.Entity.Limits = W3C.XML.Entity.Limits(),
        namespaces: W3C.XML.Namespace.Processing = .checked
    ) throws(W3C.XML.Parse.Error) {
        var input = ArraySlice([Byte](utf8: String(string)))
        self = try Parser(depth: depth, limits: limits, encoding: .utf8, namespaces: namespaces).parse(&input)
    }

    public init<Bytes>(
        _ bytes: Bytes,
        depth: Cardinal = 10000,
        limits: W3C.XML.Entity.Limits = W3C.XML.Entity.Limits(),
        encoding: W3C.XML.Encoding? = nil,
        namespaces: W3C.XML.Namespace.Processing = .checked
    ) throws(W3C.XML.Parse.Error)
    where Bytes: Swift::Collection<UInt8>, Bytes: Sendable {
        var input = ArraySlice([Byte](bitPatterns: bytes))
        self = try Parser(depth: depth, limits: limits, encoding: encoding, namespaces: namespaces).parse(&input)
    }
}
