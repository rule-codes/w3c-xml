public import IETF_RFC_3987
public import W3C

extension W3C.XML.Namespace {

    public struct Scope: Sendable, Hashable {
        private var bindings: [String?: IETF.RFC.`3987`.IRI.Reference]

        public init(_ namespaces: [W3C.XML.Namespace] = []) {
            bindings = [:]
            for namespace in [.xml] + namespaces { bindings[namespace.prefix] = namespace.uri }
        }
    }
}

extension W3C.XML.Namespace.Scope {

    public func entering(_ element: W3C.XML.Element) -> Self {
        var inner = self
        for namespace in element.namespaces { inner.bindings[namespace.prefix] = namespace.uri }
        return inner
    }

    public func namespace(prefix: String?) -> IETF.RFC.`3987`.IRI.Reference? { bindings[prefix] }
}

extension W3C.XML.Element {

    public func detached(from scope: W3C.XML.Namespace.Scope) -> Self {
        var prefixes: [String?] = []
        collect(&prefixes, bound: [])
        var element = self
        for prefix in prefixes where prefix != "xml" {
            guard let uri = scope.namespace(prefix: prefix) else { continue }
            element.namespaces.append(W3C.XML.Namespace(prefix: prefix, uri: uri))
        }
        return element
    }

    private func collect(_ prefixes: inout [String?], bound: Set<String?>) {
        let bound = bound.union(namespaces.map(\.prefix))
        for prefix in [name.prefix] + attributes.lazy.map(\.name.prefix).filter({ $0 != nil })
        where !bound.contains(prefix) && !prefixes.contains(prefix) {
            prefixes.append(prefix)
        }
        for child in children { child.collect(&prefixes, bound: bound) }
    }
}
