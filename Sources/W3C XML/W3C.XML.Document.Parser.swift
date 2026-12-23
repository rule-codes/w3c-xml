import ASCII
import Byte
public import Cardinal
import Cursor
public import Parser
public import W3C

extension W3C.XML.Document {

    public struct Parser: Sendable {

        public var depth: Cardinal

        public var limits: W3C.XML.Entity.Limits

        public init(
            depth: Cardinal = 10000,
            limits: W3C.XML.Entity.Limits = W3C.XML.Entity.Limits()
        ) {
            self.depth = depth
            self.limits = limits
        }
    }
}

extension W3C.XML.Document.Parser: Parsing {

    public typealias Input = W3C.XML.Parse.ByteInput
    public typealias Failure = W3C.XML.Parse.Error

    public func parse(_ input: inout Input) throws(Failure) -> W3C.XML.Document {
        let levels = Int(clamping: depth)
        var markup = input
        _ = markup.xmlSkipByteOrderMark()
        W3C.XML.Parse.Whitespace<ArraySlice<Byte>>().parse(&markup)

        var declaration: W3C.XML.Declaration?
        if startsWithDeclaration(markup) {
            declaration = try W3C.XML.Parse.XMLDeclaration<ArraySlice<Byte>>().parse(&markup)
        }

        var doctype: W3C.XML.Doctype?
        var prologue: [W3C.XML.Content] = []
        while true {
            W3C.XML.Parse.Whitespace<ArraySlice<Byte>>().parse(&markup)
            guard let byte = markup.xmlPeek() else { throw .missingRootElement }
            guard byte == ASCII.Code.lessThanSign.byte else { throw .expected("<") }

            let saved = markup.checkpoint
            _ = markup.next()
            let next = markup.xmlPeek()
            _ = markup.next()
            let third = markup.xmlPeek()
            markup.seek(to: saved)

            if next == ASCII.Code.questionMark.byte {
                prologue.append(.instruction(try W3C.XML.Parse.ProcessingInstruction<ArraySlice<Byte>>().parse(&markup)))
            } else if next == ASCII.Code.exclamationPoint.byte, third == ASCII.Code.hyphen.byte {
                prologue.append(.comment(try W3C.XML.Parse.Comment<ArraySlice<Byte>>().parse(&markup)))
            } else if next == ASCII.Code.exclamationPoint.byte, third == ASCII.Code.D.byte {
                guard doctype == nil else { throw .expected("one DOCTYPE") }
                doctype = try W3C.XML.Parse.Doctype<ArraySlice<Byte>>().parse(&markup)
            } else if next == ASCII.Code.exclamationPoint.byte {
                throw .expected("comment or DOCTYPE")
            } else {
                break
            }
        }

        if let subset = doctype?.internalSubset {
            let declarations = try W3C.XML.Entity.Declarations(subset: subset)
            if !declarations.isEmpty {
                var expansion = W3C.XML.Entity.Expansion(
                    declarations: declarations,
                    limits: limits,
                    depth: levels
                )
                let expanded = try expansion.markup(markup.map(\.bitPattern))
                markup = ArraySlice(expanded.map(Byte.init(bitPattern:)))
            }
        }

        let root = try W3C.XML.Parse.element(&markup, depth: levels)

        var epilogue: [W3C.XML.Content] = []
        while true {
            W3C.XML.Parse.Whitespace<ArraySlice<Byte>>().parse(&markup)
            guard let byte = markup.xmlPeek() else { break }
            guard byte == ASCII.Code.lessThanSign.byte else { throw .expected("end of input") }

            let saved = markup.checkpoint
            _ = markup.next()
            let next = markup.xmlPeek()
            markup.seek(to: saved)

            if next == ASCII.Code.questionMark.byte {
                epilogue.append(.instruction(try W3C.XML.Parse.ProcessingInstruction<ArraySlice<Byte>>().parse(&markup)))
            } else if next == ASCII.Code.exclamationPoint.byte {
                epilogue.append(.comment(try W3C.XML.Parse.Comment<ArraySlice<Byte>>().parse(&markup)))
            } else {
                throw .multipleRootElements
            }
        }

        input = input[input.endIndex...]
        return W3C.XML.Document(
            declaration: declaration,
            doctype: doctype,
            root: root,
            prologue: prologue,
            epilogue: epilogue
        )
    }

    private func startsWithDeclaration(_ markup: Input) -> Bool {
        let opening = "<?xml".utf8
        guard markup.lazy.map(\.bitPattern).starts(with: opening) else { return false }
        return markup.dropFirst(opening.count).first.map { W3C.XML.isWhitespace($0) } ?? false
    }
}
