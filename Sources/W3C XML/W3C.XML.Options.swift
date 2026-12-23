public import W3C

extension W3C.XML {

    public struct Options: Sendable {

        public var prettyPrint: Bool

        public var indent: String

        public var includeDeclaration: Bool

        public var escapeApostrophe: Bool

        public var escapeQuotesInText: Bool

        public var emptyElementForm: EmptyElementForm

        public init(
            prettyPrint: Bool = false,
            indent: String = "  ",
            includeDeclaration: Bool = true,
            escapeApostrophe: Bool = false,
            escapeQuotesInText: Bool = false,
            emptyElementForm: EmptyElementForm = .selfClosing
        ) {
            self.prettyPrint = prettyPrint
            self.indent = indent
            self.includeDeclaration = includeDeclaration
            self.escapeApostrophe = escapeApostrophe
            self.escapeQuotesInText = escapeQuotesInText
            self.emptyElementForm = emptyElementForm
        }
    }
}

extension W3C.XML.Options: Swift.Equatable {}
extension W3C.XML.Options: Swift.Hashable {}
