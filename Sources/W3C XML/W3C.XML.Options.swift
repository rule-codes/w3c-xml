internal import Product_Macro
public import W3C

extension W3C.XML {

    @Memberwise
    public struct Options: Sendable {

        public var prettyPrint: Bool = false

        public var indent: String = "  "

        public var includeDeclaration: Bool = true

        public var escapeApostrophe: Bool = false

        public var escapeQuotesInText: Bool = false

        public var emptyElementForm: EmptyElementForm = .selfClosing
    }
}

extension W3C.XML.Options: Swift.Equatable {}
extension W3C.XML.Options: Swift.Hashable {}
