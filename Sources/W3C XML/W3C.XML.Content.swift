public import W3C

extension W3C.XML {

    public enum Content: Sendable, Hashable {

        case element(Element)

        case text(String)

        case cdata(String)

        case comment(String)

        case instruction(Instruction)
    }
}

extension W3C.XML.Content {

    @inlinable
    public var element: W3C.XML.Element? {
        guard case .element(let e) = self else { return nil }
        return e
    }

    @inlinable
    public var text: String? {
        guard case .text(let t) = self else { return nil }
        return t
    }

}

extension W3C.XML.Content {

    @inlinable
    public var isElement: Bool {
        if case .element = self { return true }
        return false
    }

}
