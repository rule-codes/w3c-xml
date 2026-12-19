public import IETF_RFC_3987
public import W3C

extension W3C.XML {

    public struct Namespace: Sendable, Hashable {

        public var prefix: String?

        public var uri: IETF.RFC.`3987`.IRI.Reference?

        @inlinable
        public init(prefix: String? = nil, uri: IETF.RFC.`3987`.IRI.Reference?) {
            self.prefix = prefix
            self.uri = uri
        }

        @inlinable
        public init(prefix: String? = nil, uri: IETF.RFC.`3987`.IRI) {
            self.init(prefix: prefix, uri: IETF.RFC.`3987`.IRI.Reference(iri: uri))
        }
    }
}

extension W3C.XML.Namespace {

    @usableFromInline
    static func declared(prefix: String?, value: String) -> Self? {
        guard !value.isEmpty else { return Self(prefix: prefix, uri: nil) }
        do throws(IETF.RFC.`3987`.IRI.Error) {
            return Self(prefix: prefix, uri: try IETF.RFC.`3987`.IRI.Reference(value))
        } catch {
            return nil
        }
    }
}

extension W3C.XML.Namespace {

    public static let xml = W3C.XML.Namespace(
        prefix: "xml",
        uri: "http://www.w3.org/XML/1998/namespace"
    )

    public static let xmlns = W3C.XML.Namespace(
        prefix: "xmlns",
        uri: "http://www.w3.org/2000/xmlns/"
    )
}

extension W3C.XML.Namespace: CustomStringConvertible {
    public var description: String {
        let name = uri?.value ?? ""
        var result = ""
        result.reserveCapacity(9 + (prefix?.utf8.count ?? 0) + name.utf8.count)
        if let prefix {
            result += "xmlns:"
            result += prefix
        } else {
            result += "xmlns"
        }
        result += "=\""
        result += name
        result += "\""
        return result
    }
}
