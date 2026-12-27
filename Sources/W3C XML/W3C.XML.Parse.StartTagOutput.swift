import Cardinal
import Cursor
import Parser
public import W3C

extension W3C.XML.Parse {

    @usableFromInline
    struct StartTagOutput: Sendable {
        let name: W3C.XML.Name
        private(set) var attributes: [W3C.XML.Attribute] = []
        private(set) var namespaces: [W3C.XML.Namespace] = []
        var isEmpty = false
        private var seen: Swift::Set<String>?
        private var defaultedBytes = 0

        init(name: W3C.XML.Name) {
            self.name = name
        }
    }
}

extension W3C.XML.Parse.StartTagOutput {

    mutating func append(_ attribute: W3C.XML.Attribute) throws(W3C.XML.Parse.Error.Reason) {
        let name = attribute.name.qualified
        guard !contains(attribute.name) else {
            throw .duplicateAttribute(name: name)
        }

        if name == "xmlns" || attribute.name.prefix == "xmlns" {
            let prefix = name == "xmlns" ? nil : attribute.name.local
            guard let namespace = W3C.XML.Namespace.declared(prefix: prefix, value: attribute.value) else {
                throw .invalidNamespaceName(attribute.value)
            }
            namespaces.append(namespace)
            return
        }

        if seen == nil, attributes.count == 8 {
            seen = Swift::Set(attributes.map { $0.name.qualified })
        }
        seen?.insert(name)
        attributes.append(attribute)
    }

    mutating func complete(with defaults: [W3C.XML.Attribute]) throws(W3C.XML.Parse.Error.Reason) {
        for attribute in defaults where !contains(attribute.name) {
            try append(attribute)
            defaultedBytes += attribute.name.qualified.utf8.count + attribute.value.utf8.count
        }
        seen = nil
    }

    func count(
        into expandedBytes: inout Int,
        limits: W3C.XML.Entity.Limits,
        at offset: Int
    ) throws(W3C.XML.Parse.Fault) {
        do throws(W3C.XML.Parse.Error.Reason) {
            try limits.count(defaultedBytes, into: &expandedBytes)
        } catch {
            throw W3C.XML.Parse.Fault(reason: error, offset: offset)
        }
    }

    private func contains(_ name: W3C.XML.Name) -> Bool {
        let qualified = name.qualified
        if qualified == "xmlns" {
            return namespaces.contains { $0.prefix == nil }
        }
        if name.prefix == "xmlns" {
            return namespaces.contains { $0.prefix == name.local }
        }
        return seen?.contains(qualified) ?? attributes.contains { $0.name == name }
    }
}
