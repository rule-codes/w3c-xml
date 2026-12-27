public import W3C

extension W3C.XML.Reader {

    public mutating func element(
        _ name: W3C.XML.Name,
        attributes: [W3C.XML.Attribute],
        namespaces: [W3C.XML.Namespace]
    ) throws(W3C.XML.Parse.Error) -> W3C.XML.Element {
        var open: [W3C.XML.Element] = []
        var current = W3C.XML.Element(name: name, attributes: attributes, namespaces: namespaces)
        while let event = try next() {
            switch event {
            case .start(let name, let attributes, let namespaces):
                open.append(current)
                current = W3C.XML.Element(name: name, attributes: attributes, namespaces: namespaces)

            case .end:
                guard var outer = open.popLast() else { return current }
                outer.content.append(.element(current))
                current = outer

            case .text(let text): current.content.append(.text(text))
            case .cdata(let text): current.content.append(.cdata(text))
            case .comment(let text): current.content.append(.comment(text))
            case .instruction(let instruction): current.content.append(.instruction(instruction))
            case .declaration, .doctype: continue
            }
        }
        throw error(.unexpectedEndOfInput(expected: "</\(current.name.qualified)>"))
    }
}
