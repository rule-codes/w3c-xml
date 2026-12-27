import ASCII
import Byte
import Cursor
import Parser
import W3C

extension W3C.XML.Entity.Declarations {

    mutating func declareAttributes(
        _ input: inout ArraySlice<Byte>,
        limits: W3C.XML.Entity.Limits,
        depth: Int
    ) throws(W3C.XML.Parse.Fault) {
        try Self.requireSpace(&input)
        let element = try Self.name(&input)

        while true {
            var next = input
            Self.skipSpace(&next)
            guard let byte = next.first else {
                throw W3C.XML.Parse.Fault(reason: .unexpectedEndOfInput(expected: ">"), offset: next.startIndex)
            }
            if byte == ASCII.Code.greaterThanSign.byte {
                input = next.dropFirst()
                return
            }

            try Self.requireSpace(&input)
            let name = try Self.name(&input)
            try Self.requireSpace(&input)
            let isTokenized = try Self.attributeType(&input)
            try Self.requireSpace(&input)

            var value: String?
            if !input.xmlMatch("#REQUIRED"), !input.xmlMatch("#IMPLIED") {
                if input.xmlMatch("#FIXED") {
                    try Self.requireSpace(&input)
                }
                let literal = try Self.literal(&input)
                if isProcessing {
                    value = try attributeValue(literal, limits: limits, depth: depth)
                } else {
                    try Self.checkAttributeValue(literal)
                }
            }
            if isProcessing {
                attributes[element, default: W3C.XML.Attribute.Declarations()]
                    .declare(name, isTokenized: isTokenized, default: value)
            }
        }
    }

    private mutating func attributeValue(
        _ literal: ArraySlice<Byte>,
        limits: W3C.XML.Entity.Limits,
        depth: Int
    ) throws(W3C.XML.Parse.Fault) -> String {
        var expansion = W3C.XML.Entity.Expansion(declarations: self, limits: limits, depth: depth)
        var text = [ASCII.Code.quotationMark.byte]
        do throws(W3C.XML.Parse.Error.Reason) {
            try expansion.attributeText(literal, into: &text, open: [])
            text.append(ASCII.Code.quotationMark.byte)
            expandedBytes = expansion.expandedBytes

            var input = ArraySlice(text)
            return try W3C.XML.Parse.Attribute<ArraySlice<Byte>>().parseAttValue(&input)
        } catch {
            throw W3C.XML.Parse.Fault(reason: error, offset: literal.startIndex)
        }
    }

    private static func checkAttributeValue(_ literal: ArraySlice<Byte>) throws(W3C.XML.Parse.Fault) {
        if let index = literal.firstIndex(of: ASCII.Code.lessThanSign.byte) {
            throw W3C.XML.Parse.Fault(reason: .expected("no < in an attribute value"), offset: index)
        }
        var input = literal
        while true {
            input = input.drop { $0 != ASCII.Code.ampersand.byte }
            guard !input.isEmpty else { return }
            _ = try reference(&input)
        }
    }

    private static func attributeType(_ input: inout ArraySlice<Byte>) throws(W3C.XML.Parse.Fault) -> Bool {
        let start = input.startIndex
        let type = word(&input)
        switch String(decoding: type, as: UTF8.self) {
        case "CDATA":
            return false

        case "ID", "IDREF", "IDREFS", "ENTITY", "ENTITIES", "NMTOKEN", "NMTOKENS":
            return true

        case "NOTATION":
            try requireSpace(&input)
            try enumeration(&input, ofNames: true)
            return true

        case "":
            try enumeration(&input, ofNames: false)
            return true

        default:
            throw W3C.XML.Parse.Fault(reason: .expected("attribute type"), offset: start)
        }
    }

    private static func enumeration(
        _ input: inout ArraySlice<Byte>,
        ofNames: Bool
    ) throws(W3C.XML.Parse.Fault) {
        guard input.first == ASCII.Code.leftParenthesis.byte else {
            throw W3C.XML.Parse.Fault(reason: .expected("attribute type"), offset: input.startIndex)
        }
        repeat {
            input = input.dropFirst()
            skipSpace(&input)
            let start = input.startIndex
            let token = word(&input)
            guard !token.isEmpty else {
                throw W3C.XML.Parse.Fault(reason: .invalidName, offset: start)
            }
            var name = ofNames ? token : [ASCII.Code.underline.byte] + token
            do throws(W3C.XML.Parse.Error.Reason) {
                _ = try W3C.XML.Parse.Name<ArraySlice<Byte>>().parse(&name)
                guard name.isEmpty else { throw .invalidName }
            } catch {
                throw W3C.XML.Parse.Fault(reason: error, offset: start)
            }
            skipSpace(&input)
        } while input.first == ASCII.Code.verticalLine.byte

        guard input.first == ASCII.Code.rightParenthesis.byte else {
            throw W3C.XML.Parse.Fault(reason: .expected("| or )"), offset: input.startIndex)
        }
        input = input.dropFirst()
    }

    private static func word(_ input: inout ArraySlice<Byte>) -> ArraySlice<Byte> {
        let word = input.prefix { !W3C.XML.isWhitespace($0) && !"()|>".utf8.contains($0.bitPattern) }
        input = input.dropFirst(word.count)
        return word
    }
}
