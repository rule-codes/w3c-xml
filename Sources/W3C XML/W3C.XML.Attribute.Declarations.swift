import W3C

extension W3C.XML.Attribute {

    struct Declarations: Sendable {

        private var names: Swift::Set<String> = []

        private var tokenized: Swift::Set<String> = []

        private(set) var defaults: [W3C.XML.Attribute] = []

        init() {}
    }
}

extension W3C.XML.Attribute.Declarations {

    mutating func declare(_ name: String, isTokenized: Bool, default value: String?) {
        guard names.insert(name).inserted else { return }
        if isTokenized {
            tokenized.insert(name)
        }
        if let value {
            defaults.append(normalized(W3C.XML.Attribute(name: W3C.XML.Name(unchecked: name), value: value)))
        }
    }

    func normalized(_ attribute: W3C.XML.Attribute) -> W3C.XML.Attribute {
        guard !tokenized.isEmpty, tokenized.contains(attribute.name.qualified) else { return attribute }
        var value = ""
        for token in attribute.value.utf8.split(separator: UInt8(ascii: " ")) {
            if !value.isEmpty {
                value += " "
            }
            value += Substring(token)
        }
        return W3C.XML.Attribute(name: attribute.name, value: value)
    }
}
