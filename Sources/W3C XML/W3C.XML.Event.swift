public import W3C

extension W3C.XML {

    public enum Event: Sendable, Hashable {

        case declaration(Declaration)

        case doctype(Doctype)

        case start(name: Name, attributes: [Attribute], namespaces: [Namespace])

        case end(name: Name)

        case text(String)

        case cdata(String)

        case comment(String)

        case instruction(Instruction)
    }
}
