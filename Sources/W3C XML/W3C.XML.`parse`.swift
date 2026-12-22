import ASCII
import Byte
public import Cardinal
import Cursor
import Machine
import Parser
public import W3C

extension W3C.XML.Parse {

    package static func isXMLDeclaration(_ input: inout ArraySlice<Byte>) -> Bool {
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

    public static func parse(
        _ string: String,
        depth: Cardinal = 10000,
        entityLimits: Entity.Limits = Entity.Limits()
    ) throws(Parse.Error) -> Document {
        var input = ArraySlice([Byte](utf8: String(string)))
        return try parseDocument(&input, depth: Int(clamping: depth), entityLimits: entityLimits)
    }

    public static func parse<Bytes>(
        _ bytes: Bytes,
        depth: Cardinal = 10000,
        entityLimits: Entity.Limits = Entity.Limits()
    ) throws(Parse.Error) -> Document
    where Bytes: Swift::Collection<UInt8>, Bytes: Sendable {
        var input = ArraySlice([Byte](bitPatterns: bytes))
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
        if Parse.isXMLDeclaration(&input) {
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
                input = ArraySlice(expanded.map(Byte.init(bitPattern:)))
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
        var input = ArraySlice([Byte](utf8: String(string)))
        Parse.Whitespace<ArraySlice<Byte>>().parse(&input)

        return try Parse.element(&input, depth: Int(clamping: depth))
    }
}
