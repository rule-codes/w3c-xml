import ASCII
import Byte
public import Cardinal
public import Cursor
import Machine
import Machine_Parser
import Parser
public import W3C

extension W3C.XML.Parse {

    public struct Document<Input: Cursor.`Protocol`>: Parser::Parsing, Sendable
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {

        @usableFromInline
        let depth: Cardinal

        @inlinable
        public init(depth: Cardinal = 512) {
            self.depth = depth
        }
    }
}

extension W3C.XML.Parse.Document {

    @available(*, deprecated, renamed: "init(depth:)")
    @inlinable
    public init(maxDepth: Cardinal) {
        self.init(depth: maxDepth)
    }

    @available(*, deprecated, message: "rewrite: Document.init(depth: Cardinal(UInt(clamping: $0)))")
    @_disfavoredOverload
    @inlinable
    public init(maxDepth: some BinaryInteger) {
        self.init(depth: Cardinal(UInt(clamping: maxDepth)))
    }
}

extension W3C.XML.Parse.Document {

    public typealias Output = W3C.XML.Document
    public typealias Failure = W3C.XML.Parse.Error

    @inlinable
    public func parse(_ input: inout Input) throws(Failure) -> Output {
        var declaration: W3C.XML.Declaration? = nil
        var doctype: W3C.XML.Doctype? = nil
        var prologue: [W3C.XML.Content] = []
        var root: W3C.XML.Element? = nil
        var epilogue: [W3C.XML.Content] = []

        W3C.XML.Parse.Whitespace<Input>().parse(&input)

        while let byte = input.xmlPeek() {
            if byte == ASCII.Code.lessThanSign.byte {
                let saved = input.checkpoint
                _ = input.next()

                guard let next = input.xmlPeek() else {
                    input.seek(to: saved)
                    throw .unexpectedEndOfInput(expected: "element")
                }

                if next == ASCII.Code.questionMark.byte {

                    input.seek(to: saved)

                    if isXMLDeclaration(&input) {
                        declaration = try W3C.XML.Parse.XMLDeclaration<Input>().parse(&input)
                    } else {
                        let pi = try W3C.XML.Parse.ProcessingInstruction<Input>().parse(&input)
                        if root == nil {
                            prologue.append(.instruction(pi))
                        } else {
                            epilogue.append(.instruction(pi))
                        }
                    }
                } else if next == ASCII.Code.exclamationPoint.byte {

                    _ = input.next()
                    guard let third = input.xmlPeek() else {
                        input.seek(to: saved)
                        throw .unexpectedEndOfInput(expected: "comment or DOCTYPE")
                    }

                    if third == ASCII.Code.hyphen.byte {

                        input.seek(to: saved)
                        let text = try W3C.XML.Parse.Comment<Input>().parse(&input)
                        if root == nil {
                            prologue.append(.comment(text))
                        } else {
                            epilogue.append(.comment(text))
                        }

                    } else if third == ASCII.Code.D.byte {

                        input.seek(to: saved)
                        doctype = try W3C.XML.Parse.Doctype<Input>().parse(&input)
                    } else {
                        input.seek(to: saved)
                        throw .expected("comment or DOCTYPE")
                    }
                } else {

                    input.seek(to: saved)
                    if root != nil {
                        throw .multipleRootElements
                    }
                    root = try W3C.XML.Parse.Element<Input>(depth: W3C.XML.Parse.Depth(limit: depth)).parse(&input)
                }
            } else if W3C.XML.isWhitespace(byte) {
                W3C.XML.Parse.Whitespace<Input>().parse(&input)
            } else {
                throw .expected("< or whitespace")
            }
        }

        guard let rootElement = root else {
            throw .missingRootElement
        }

        return W3C.XML.Document(
            declaration: declaration,
            doctype: doctype,
            root: rootElement,
            prologue: prologue,
            epilogue: epilogue
        )
    }

    @inlinable
    package func isXMLDeclaration(_ input: inout Input) -> Bool {
        let saved = input.checkpoint

        let pattern: [Byte] = [
            ASCII.Code.lessThanSign.byte,
            ASCII.Code.questionMark.byte,
            ASCII.Code.x.byte, ASCII.Code.m.byte, ASCII.Code.l.byte,
        ]

        for expected in pattern {
            guard let actual = input.xmlPeek(), actual == expected else {
                input.seek(to: saved)
                return false
            }
            _ = input.next()
        }

        let result = input.xmlPeek().map { W3C.XML.isWhitespace($0) } ?? false
        input.seek(to: saved)
        return result
    }
}

extension W3C.XML {

    /// Parses a document, including the replacement text of general entities declared in
    /// its internal DTD subset within `entityLimits`. External entities are never resolved.
    public static func parse(
        _ string: String,
        depth: Cardinal = 10000,
        entityLimits: Entity.Limits = Entity.Limits()
    ) throws(Parse.Error) -> Document {
        var input = [Byte](utf8: String(string))[...]
        return try parseDocument(&input, depth: Int(clamping: depth), entityLimits: entityLimits)
    }

    /// Parses a document, including the replacement text of general entities declared in
    /// its internal DTD subset within `entityLimits`. External entities are never resolved.
    public static func parse<Bytes>(
        _ bytes: Bytes,
        depth: Cardinal = 10000,
        entityLimits: Entity.Limits = Entity.Limits()
    ) throws(Parse.Error) -> Document
    where Bytes: Swift::Collection<UInt8>, Bytes: Sendable {
        var input = [Byte](bitPatterns: bytes)[...]
        return try parseDocument(&input, depth: Int(clamping: depth), entityLimits: entityLimits)
    }

    static func parseDocument(
        _ input: inout ArraySlice<Byte>,
        depth: Int,
        entityLimits: Entity.Limits
    ) throws(Parse.Error) -> Document {
        _ = input.xmlSkipByteOrderMark()
        Parse.Whitespace<ArraySlice<Byte>>().parse(&input)

        var declaration: Declaration?
        if Parse.Document<ArraySlice<Byte>>().isXMLDeclaration(&input) {
            declaration = try Parse.XMLDeclaration<ArraySlice<Byte>>().parse(&input)
        }

        var doctype: Doctype?
        var prologue: [Content] = []
        while true {
            Parse.Whitespace<ArraySlice<Byte>>().parse(&input)
            guard let byte = input.xmlPeek() else { throw .missingRootElement }
            guard byte == ASCII.Code.lessThanSign.byte else { throw .expected("<") }

            let saved = input.checkpoint
            _ = input.next()
            let next = input.xmlPeek()
            _ = input.next()
            let third = input.xmlPeek()
            input.seek(to: saved)

            if next == ASCII.Code.questionMark.byte {
                prologue.append(.instruction(try Parse.ProcessingInstruction<ArraySlice<Byte>>().parse(&input)))
            } else if next == ASCII.Code.exclamationPoint.byte, third == ASCII.Code.hyphen.byte {
                prologue.append(.comment(try Parse.Comment<ArraySlice<Byte>>().parse(&input)))
            } else if next == ASCII.Code.exclamationPoint.byte, third == ASCII.Code.D.byte {
                guard doctype == nil else { throw .expected("one DOCTYPE") }
                doctype = try Parse.Doctype<ArraySlice<Byte>>().parse(&input)
            } else if next == ASCII.Code.exclamationPoint.byte {
                throw .expected("comment or DOCTYPE")
            } else {
                break
            }
        }

        if let subset = doctype?.internalSubset {
            let declarations = try Entity.Declarations(subset: subset)
            if !declarations.isEmpty {
                var expansion = Entity.Expansion(
                    declarations: declarations,
                    limits: entityLimits,
                    depth: depth
                )
                let expanded = try expansion.markup(input.map(\.bitPattern))
                input = expanded.map(Byte.init(bitPattern:))[...]
            }
        }

        let root = try Parse.element(&input, depth: depth)

        var epilogue: [Content] = []
        while true {
            Parse.Whitespace<ArraySlice<Byte>>().parse(&input)
            guard let byte = input.xmlPeek() else { break }
            guard byte == ASCII.Code.lessThanSign.byte else { throw .expected("end of input") }

            let saved = input.checkpoint
            _ = input.next()
            let next = input.xmlPeek()
            input.seek(to: saved)

            if next == ASCII.Code.questionMark.byte {
                epilogue.append(.instruction(try Parse.ProcessingInstruction<ArraySlice<Byte>>().parse(&input)))
            } else if next == ASCII.Code.exclamationPoint.byte {
                epilogue.append(.comment(try Parse.Comment<ArraySlice<Byte>>().parse(&input)))
            } else {
                throw .multipleRootElements
            }
        }

        return Document(
            declaration: declaration,
            doctype: doctype,
            root: root,
            prologue: prologue,
            epilogue: epilogue
        )
    }

    public static func fragment(
        _ string: String,
        depth: Cardinal = 10000
    ) throws(Parse.Error) -> Element {
        var input = [Byte](utf8: String(string))[...]
        Parse.Whitespace<ArraySlice<Byte>>().parse(&input)

        return try Parse.element(&input, depth: Int(clamping: depth))
    }
}

extension W3C.XML {

    @available(*, deprecated, message: "rewrite: parse($0, depth: Cardinal(UInt(clamping: $1)))")
    @_disfavoredOverload
    public static func parse(_ string: String, maxDepth: some BinaryInteger) throws(Parse.Error) -> Document {
        try parse(string, depth: Cardinal(UInt(clamping: maxDepth)))
    }

    @available(
        *,
        deprecated,
        message: "rewrite: parse($0, depth: Cardinal(UInt(clamping: $1)), entityLimits: $2)"
    )
    @_disfavoredOverload
    public static func parse(
        _ string: String,
        maxDepth: some BinaryInteger,
        entityLimits: Entity.Limits
    ) throws(Parse.Error) -> Document {
        try parse(string, depth: Cardinal(UInt(clamping: maxDepth)), entityLimits: entityLimits)
    }

    @available(*, deprecated, message: "rewrite: parse($0, depth: Cardinal(UInt(clamping: $1)))")
    @_disfavoredOverload
    public static func parse<Bytes>(_ bytes: Bytes, maxDepth: some BinaryInteger) throws(Parse.Error) -> Document
    where Bytes: Swift::Collection<UInt8>, Bytes: Sendable {
        try parse(bytes, depth: Cardinal(UInt(clamping: maxDepth)))
    }

    @available(
        *,
        deprecated,
        message: "rewrite: parse($0, depth: Cardinal(UInt(clamping: $1)), entityLimits: $2)"
    )
    @_disfavoredOverload
    public static func parse<Bytes>(
        _ bytes: Bytes,
        maxDepth: some BinaryInteger,
        entityLimits: Entity.Limits
    ) throws(Parse.Error) -> Document
    where Bytes: Swift::Collection<UInt8>, Bytes: Sendable {
        try parse(bytes, depth: Cardinal(UInt(clamping: maxDepth)), entityLimits: entityLimits)
    }

    @available(*, deprecated, message: "rewrite: fragment($0, depth: Cardinal(UInt(clamping: $1)))")
    @_disfavoredOverload
    public static func fragment(_ string: String, maxDepth: some BinaryInteger) throws(Parse.Error) -> Element {
        try fragment(string, depth: Cardinal(UInt(clamping: maxDepth)))
    }

    @available(*, deprecated, renamed: "parse(_:depth:entityLimits:)")
    public static func parse(
        _ string: String,
        maxDepth: Cardinal,
        entityLimits: Entity.Limits = Entity.Limits()
    ) throws(Parse.Error) -> Document {
        try parse(string, depth: maxDepth, entityLimits: entityLimits)
    }

    @available(*, deprecated, renamed: "parse(_:depth:entityLimits:)")
    public static func parse<Bytes>(
        _ bytes: Bytes,
        maxDepth: Cardinal,
        entityLimits: Entity.Limits = Entity.Limits()
    ) throws(Parse.Error) -> Document
    where Bytes: Swift::Collection<UInt8>, Bytes: Sendable {
        try parse(bytes, depth: maxDepth, entityLimits: entityLimits)
    }

    @available(*, deprecated, renamed: "fragment(_:depth:)")
    public static func fragment(_ string: String, maxDepth: Cardinal) throws(Parse.Error) -> Element {
        try fragment(string, depth: maxDepth)
    }
}
