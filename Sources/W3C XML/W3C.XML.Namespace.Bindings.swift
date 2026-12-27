import IETF_RFC_3987
import W3C

extension W3C.XML.Namespace {

    struct Bindings: Sendable {

        private var declared: [(prefix: String, uri: String, level: Int)] = []

        private var level = 0
    }
}

extension W3C.XML.Namespace.Bindings {

    mutating func enter(
        _ name: W3C.XML.Name,
        attributes: [W3C.XML.Attribute],
        namespaces: [W3C.XML.Namespace]
    ) throws(W3C.XML.Parse.Error.Reason) {
        level += 1
        for namespace in namespaces {
            try declare(namespace)
        }

        if name.prefix != nil {
            guard name.prefix != W3C.XML.Namespace.xmlns.prefix else {
                throw .namespaceConstraint(.reservedPrefixesAndNamespaceNames, name: name.qualified)
            }
            _ = try uri(of: name)
        }

        var first: [String]?
        var expanded: Swift::Set<[String]> = []
        for attribute in attributes where attribute.name.prefix != nil {
            let key = [try uri(of: attribute.name), attribute.name.local]
            guard let earlier = first else {
                first = key
                continue
            }
            if expanded.isEmpty {
                expanded.insert(earlier)
            }
            guard expanded.insert(key).inserted else {
                throw .namespaceConstraint(.attributesUnique, name: attribute.name.qualified)
            }
        }
    }

    mutating func leave() {
        while declared.last?.level == level {
            _ = declared.popLast()
        }
        level -= 1
    }

    private mutating func declare(_ namespace: W3C.XML.Namespace) throws(W3C.XML.Parse.Error.Reason) {
        let value = namespace.uri?.value ?? ""
        let xml = W3C.XML.Namespace.xml.uri?.value
        let xmlns = W3C.XML.Namespace.xmlns.uri?.value

        guard let prefix = namespace.prefix else {
            guard value != xml, value != xmlns else {
                throw .namespaceConstraint(.reservedPrefixesAndNamespaceNames, name: "xmlns")
            }
            return
        }

        guard Self.isUncolonized(prefix) else {
            throw .namespaceConstraint(.qualifiedName, name: "xmlns:" + prefix)
        }
        guard prefix != W3C.XML.Namespace.xmlns.prefix, value != xmlns,
            (prefix == W3C.XML.Namespace.xml.prefix) == (value == xml)
        else {
            throw .namespaceConstraint(.reservedPrefixesAndNamespaceNames, name: "xmlns:" + prefix)
        }
        guard !value.isEmpty else {
            throw .namespaceConstraint(.noPrefixUndeclaring, name: "xmlns:" + prefix)
        }
        declared.append((prefix, value, level))
    }

    private func uri(of name: W3C.XML.Name) throws(W3C.XML.Parse.Error.Reason) -> String {
        guard let prefix = name.prefix, Self.isUncolonized(prefix), Self.isUncolonized(name.local) else {
            throw .namespaceConstraint(.qualifiedName, name: name.qualified)
        }
        if prefix == W3C.XML.Namespace.xml.prefix, let xml = W3C.XML.Namespace.xml.uri?.value {
            return xml
        }
        guard let binding = declared.last(where: { $0.prefix == prefix }) else {
            throw .namespaceConstraint(.prefixDeclared, name: name.qualified)
        }
        return binding.uri
    }

    private static func isUncolonized(_ part: String) -> Bool {
        guard let first = firstScalar(of: part), !part.utf8.contains(UInt8(ascii: ":")) else { return false }
        return W3C.XML.isNameStartChar(first)
    }

    private static func firstScalar(of part: String) -> Unicode.Scalar? {
        part.unicodeScalars.first
    }
}
