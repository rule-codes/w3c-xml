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

        public var encoding: W3C.XML.Encoding?

        public var namespaces: W3C.XML.Namespace.Processing

        public init(
            depth: Cardinal = 10000,
            limits: W3C.XML.Entity.Limits = W3C.XML.Entity.Limits(),
            encoding: W3C.XML.Encoding? = nil,
            namespaces: W3C.XML.Namespace.Processing = .checked
        ) {
            self.depth = depth
            self.limits = limits
            self.encoding = encoding
            self.namespaces = namespaces
        }
    }
}

extension W3C.XML.Document.Parser: Swift.Equatable {}
extension W3C.XML.Document.Parser: Swift.Hashable {}

extension W3C.XML.Document.Parser {

    public func document<Bytes>(of bytes: Bytes) -> W3C.XML.Document?
    where Bytes: Swift::Collection<UInt8>, Bytes: Sendable {
        var source = W3C.XML.Parse.Source(ArraySlice([Byte](bitPatterns: bytes)))
        do throws(W3C.XML.Parse.Fault) {
            return try document(&source)
        } catch {
            return nil
        }
    }
}

extension W3C.XML.Document.Parser: Parsing {

    public typealias Input = W3C.XML.Parse.ByteInput
    public typealias Failure = W3C.XML.Parse.Error

    public func parse(_ input: inout Input) throws(Failure) -> W3C.XML.Document {
        var source = W3C.XML.Parse.Source(input)
        do throws(W3C.XML.Parse.Fault) {
            let document = try document(&source)
            input = input[input.endIndex...]
            return document
        } catch {
            throw source.error(error)
        }
    }

    private func document(_ source: inout W3C.XML.Parse.Source) throws(W3C.XML.Parse.Fault) -> W3C.XML.Document {
        let levels = Int(clamping: depth)
        try source.read(as: encoding)
        var markup = source.text

        var declaration: W3C.XML.Declaration?
        if W3C.XML.Declaration.opens(markup) {
            declaration = try W3C.XML.Parse.XMLDeclaration<ArraySlice<Byte>>().parse(locating: &markup)
        } else {
            W3C.XML.Parse.Whitespace<ArraySlice<Byte>>().parse(&markup)
            guard !W3C.XML.Declaration.opens(markup) else {
                throw W3C.XML.Parse.Fault(reason: .whitespaceBeforeDeclaration, offset: markup.startIndex)
            }
        }

        var doctype: W3C.XML.Doctype?
        var subset: (start: Input.Checkpoint, end: Input.Checkpoint)?
        var prologue: [W3C.XML.Content] = []
        while true {
            W3C.XML.Parse.Whitespace<ArraySlice<Byte>>().parse(&markup)
            guard let byte = markup.xmlPeek() else { throw W3C.XML.Parse.Fault(reason: .missingRootElement, offset: markup.startIndex) }
            guard byte == ASCII.Code.lessThanSign.byte else { throw W3C.XML.Parse.Fault(reason: .expected("<"), offset: markup.startIndex) }

            let saved = markup.checkpoint
            _ = markup.next()
            let next = markup.xmlPeek()
            _ = markup.next()
            let third = markup.xmlPeek()
            markup.seek(to: saved)

            if next == ASCII.Code.questionMark.byte {
                prologue.append(.instruction(try W3C.XML.Parse.ProcessingInstruction<ArraySlice<Byte>>(namespaces: namespaces).parse(locating: &markup)))
            } else if next == ASCII.Code.exclamationPoint.byte, third == ASCII.Code.hyphen.byte {
                prologue.append(.comment(try W3C.XML.Parse.Comment<ArraySlice<Byte>>().parse(locating: &markup)))
            } else if next == ASCII.Code.exclamationPoint.byte, third == ASCII.Code.D.byte {
                guard doctype == nil else { throw W3C.XML.Parse.Fault(reason: .expected("one DOCTYPE"), offset: markup.startIndex) }
                do throws(W3C.XML.Parse.Error.Reason) {
                    doctype = try W3C.XML.Parse.Doctype<ArraySlice<Byte>>().parse(&markup, subset: &subset)
                } catch {
                    throw W3C.XML.Parse.Fault(reason: error, offset: markup.startIndex)
                }
            } else if next == ASCII.Code.exclamationPoint.byte {
                throw W3C.XML.Parse.Fault(reason: .expected("comment or DOCTYPE"), offset: markup.startIndex)
            } else {
                break
            }
        }

        var declarations = W3C.XML.Entity.Declarations()
        declarations.namespaces = namespaces
        if let subset {
            var written = source.text
            written.seek(to: subset.end)
            let end = written.startIndex
            written.seek(to: subset.start)
            written = written[..<end]
            do throws(W3C.XML.Parse.Fault) {
                try declarations.read(
                    ArraySlice(written.map { $0.bitPattern }),
                    isStandalone: declaration?.standalone == true,
                    limits: limits,
                    depth: levels
                )
            } catch {
                throw W3C.XML.Parse.Fault(reason: error.reason, offset: written.startIndex + error.offset)
            }
            if !declarations.isEmpty {
                var expansion = W3C.XML.Entity.Expansion(
                    declarations: declarations,
                    limits: limits,
                    depth: levels
                )
                let start = markup.startIndex
                let expanded: [UInt8]
                do throws(W3C.XML.Parse.Error.Reason) {
                    expanded = try expansion.markup(markup.map { $0.bitPattern })
                } catch {
                    throw W3C.XML.Parse.Fault(reason: error, offset: start + expansion.reference)
                }
                source.expand(from: start, expansion.inclusions)
                markup = ArraySlice(expanded.map(Byte.init(bitPattern:)))
                declarations.expandedBytes = expansion.expandedBytes
            }
        }

        let root = try W3C.XML.Parse.element(&markup, depth: levels, declarations: declarations, limits: limits, namespaces: namespaces)

        var epilogue: [W3C.XML.Content] = []
        while true {
            W3C.XML.Parse.Whitespace<ArraySlice<Byte>>().parse(&markup)
            guard let byte = markup.xmlPeek() else { break }
            guard byte == ASCII.Code.lessThanSign.byte else { throw W3C.XML.Parse.Fault(reason: .expected("end of input"), offset: markup.startIndex) }

            let saved = markup.checkpoint
            _ = markup.next()
            let next = markup.xmlPeek()
            markup.seek(to: saved)

            if next == ASCII.Code.questionMark.byte {
                epilogue.append(.instruction(try W3C.XML.Parse.ProcessingInstruction<ArraySlice<Byte>>(namespaces: namespaces).parse(locating: &markup)))
            } else if next == ASCII.Code.exclamationPoint.byte {
                epilogue.append(.comment(try W3C.XML.Parse.Comment<ArraySlice<Byte>>().parse(locating: &markup)))
            } else {
                throw W3C.XML.Parse.Fault(reason: .multipleRootElements, offset: markup.startIndex)
            }
        }

        return W3C.XML.Document(
            declaration: declaration,
            doctype: doctype,
            root: root,
            prologue: prologue,
            epilogue: epilogue
        )
    }
}
