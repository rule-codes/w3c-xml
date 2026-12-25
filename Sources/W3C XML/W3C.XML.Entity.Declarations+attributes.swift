import ASCII
import Byte
import Cursor
import Parser
import W3C

extension W3C.XML.Entity.Declarations {

    mutating func declareAttributes(
        _ bytes: ArraySlice<UInt8>,
        from start: Int,
        limits: W3C.XML.Entity.Limits,
        depth: Int
    ) throws(W3C.XML.Parse.Fault) -> Int {
        let (element, afterElement) = try Self.name(bytes, from: Self.requiredSpace(bytes, from: start))
        var index = afterElement

        while true {
            let next = Self.skipSpace(bytes, from: index)
            guard next < bytes.endIndex else { throw W3C.XML.Parse.Fault(reason: .unexpectedEndOfInput(expected: ">"), offset: next) }
            if bytes[next] == UInt8(ascii: ">") {
                return next + 1
            }

            let (name, afterName) = try Self.name(bytes, from: Self.requiredSpace(bytes, from: index))
            let (isTokenized, afterType) = try Self.attributeType(
                bytes,
                from: Self.requiredSpace(bytes, from: afterName)
            )
            index = try Self.requiredSpace(bytes, from: afterType)

            var value: String?
            if Self.starts(bytes, at: index, with: "#REQUIRED") {
                index += 9
            } else if Self.starts(bytes, at: index, with: "#IMPLIED") {
                index += 8
            } else {
                if Self.starts(bytes, at: index, with: "#FIXED") {
                    index = try Self.requiredSpace(bytes, from: index + 6)
                }
                let (literal, afterLiteral) = try Self.literal(bytes, from: index)
                if isProcessing {
                    value = try attributeValue(literal, limits: limits, depth: depth)
                } else {
                    try Self.checkAttributeValue(literal)
                }
                index = afterLiteral
            }
            if isProcessing {
                attributes[element, default: W3C.XML.Attribute.Declarations()]
                    .declare(name, isTokenized: isTokenized, default: value)
            }
        }
    }

    private mutating func attributeValue(
        _ literal: ArraySlice<UInt8>,
        limits: W3C.XML.Entity.Limits,
        depth: Int
    ) throws(W3C.XML.Parse.Fault) -> String {
        var expansion = W3C.XML.Entity.Expansion(declarations: self, limits: limits, depth: depth)
        var text = [UInt8(ascii: "\"")]
        do throws(W3C.XML.Parse.Error.Reason) {
            try expansion.attributeText(Swift::Array(literal), into: &text, open: [])
            text.append(UInt8(ascii: "\""))
            expandedBytes = expansion.expandedBytes

            var input = ArraySlice([Byte](bitPatterns: text))
            return try W3C.XML.Parse.Attribute<ArraySlice<Byte>>().parseAttValue(&input)
        } catch {
            throw W3C.XML.Parse.Fault(reason: error, offset: literal.startIndex)
        }
    }

    private static func checkAttributeValue(_ literal: ArraySlice<UInt8>) throws(W3C.XML.Parse.Fault) {
        if let index = literal.firstIndex(of: UInt8(ascii: "<")) {
            throw W3C.XML.Parse.Fault(reason: .expected("no < in an attribute value"), offset: index)
        }
        var index = literal.startIndex
        while let ampersand = literal[index...].firstIndex(of: UInt8(ascii: "&")) {
            index = try reference(literal, from: ampersand).end
        }
    }

    private static func attributeType(
        _ bytes: ArraySlice<UInt8>,
        from start: Int
    ) throws(W3C.XML.Parse.Fault) -> (isTokenized: Bool, end: Int) {
        let end = end(ofWordIn: bytes, from: start)
        switch String(decoding: bytes[start..<end], as: UTF8.self) {
        case "CDATA":
            return (false, end)

        case "ID", "IDREF", "IDREFS", "ENTITY", "ENTITIES", "NMTOKEN", "NMTOKENS":
            return (true, end)

        case "NOTATION":
            return (true, try enumeration(bytes, from: requiredSpace(bytes, from: end), ofNames: true))

        case "":
            return (true, try enumeration(bytes, from: start, ofNames: false))

        default:
            throw W3C.XML.Parse.Fault(reason: .expected("attribute type"), offset: start)
        }
    }

    private static func enumeration(
        _ bytes: ArraySlice<UInt8>,
        from start: Int,
        ofNames: Bool
    ) throws(W3C.XML.Parse.Fault) -> Int {
        guard start < bytes.endIndex, bytes[start] == UInt8(ascii: "(") else { throw W3C.XML.Parse.Fault(reason: .expected("attribute type"), offset: start) }
        var index = start
        repeat {
            let token = skipSpace(bytes, from: index + 1)
            index = end(ofWordIn: bytes, from: token)
            var name = ArraySlice((ofNames ? [] : [ASCII.Code.underline.byte]) + bytes[token..<index].map(Byte.init(bitPattern:)))
            guard index > token else {
                throw W3C.XML.Parse.Fault(reason: .invalidName, offset: token)
            }
            do throws(W3C.XML.Parse.Error.Reason) {
                _ = try W3C.XML.Parse.Name<ArraySlice<Byte>>().parse(&name)
                guard name.isEmpty else { throw .invalidName }
            } catch {
                throw W3C.XML.Parse.Fault(reason: error, offset: token)
            }
            index = skipSpace(bytes, from: index)
        } while index < bytes.endIndex && bytes[index] == UInt8(ascii: "|")

        guard index < bytes.endIndex, bytes[index] == UInt8(ascii: ")") else { throw W3C.XML.Parse.Fault(reason: .expected("| or )"), offset: index) }
        return index + 1
    }

    private static func end(ofWordIn bytes: ArraySlice<UInt8>, from start: Int) -> Int {
        bytes[start...].firstIndex { byte in
            isSpace(byte) || byte == UInt8(ascii: "(") || byte == UInt8(ascii: ")")
                || byte == UInt8(ascii: "|") || byte == UInt8(ascii: ">")
        } ?? bytes.endIndex
    }
}
