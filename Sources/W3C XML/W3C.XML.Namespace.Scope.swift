public import IETF_RFC_3987
public import W3C

extension W3C.XML.Namespace {

    public struct Scope: Sendable, Hashable {
        private var bindings: [String?: IETF.RFC.`3987`.IRI.Reference]

        public init(_ namespaces: [W3C.XML.Namespace] = []) {
            bindings = [:]
            bind(namespaces)
        }
    }
}

extension W3C.XML.Namespace.Scope {

    public func entering(_ element: W3C.XML.Element) -> Self {
        var inner = self
        inner.bind(element.namespaces)
        return inner
    }

    public func namespace(prefix: String?) -> IETF.RFC.`3987`.IRI.Reference? {
        prefix == W3C.XML.Namespace.xml.prefix ? W3C.XML.Namespace.xml.uri : bindings[prefix]
    }

    private mutating func bind(_ namespaces: [W3C.XML.Namespace]) {
        for namespace in namespaces where namespace.prefix != W3C.XML.Namespace.xml.prefix {
            bindings[namespace.prefix] = namespace.uri
        }
    }
}

extension W3C.XML.Element {

    public func detached(from scope: W3C.XML.Namespace.Scope) -> Self {
        var element = self
        collect(into: &element.namespaces, from: scope, bound: [])
        return element
    }

    private func collect(
        into declarations: inout [W3C.XML.Namespace],
        from scope: W3C.XML.Namespace.Scope,
        bound: Set<String?>
    ) {
        let bound = bound.union(namespaces.map { $0.prefix })
        func declare(_ prefix: String?) {
            guard prefix != W3C.XML.Namespace.xml.prefix, !bound.contains(prefix),
                !declarations.contains(where: { $0.prefix == prefix }),
                let uri = scope.namespace(prefix: prefix)
            else { return }
            declarations.append(W3C.XML.Namespace(prefix: prefix, uri: uri))
        }
        declare(name.prefix)
        for attribute in attributes where attribute.name.prefix != nil { declare(attribute.name.prefix) }
        for case .element(let child) in content { child.collect(into: &declarations, from: scope, bound: bound) }
    }
}
