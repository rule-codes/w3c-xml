public import W3C

extension W3C.XML {

    public struct Document: Sendable, Hashable {

        public var declaration: Declaration?

        public var doctype: Doctype?

        public var root: Element

        public var prologue: [Content]

        public var epilogue: [Content]

        @inlinable
        public init(
            declaration: Declaration? = nil,
            doctype: Doctype? = nil,
            root: Element,
            prologue: [Content] = [],
            epilogue: [Content] = []
        ) {
            self.declaration = declaration
            self.doctype = doctype
            self.root = root
            self.prologue = prologue
            self.epilogue = epilogue
        }
    }
}
