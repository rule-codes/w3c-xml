import ASCII
import Byte
import Cursor
import Parser
import W3C

extension W3C.XML.Entity.Declarations {

    static func comment(_ bytes: ArraySlice<UInt8>, from start: Int) throws(W3C.XML.Parse.Fault) -> Int {
        let end = try end(of: "-->", in: bytes, from: start + 4)
        var input = ArraySlice([Byte](bitPatterns: bytes[start..<end]))
        do throws(W3C.XML.Parse.Fault) {
            _ = try W3C.XML.Parse.Comment<ArraySlice<Byte>>().parse(locating: &input)
        } catch {
            throw W3C.XML.Parse.Fault(reason: error.reason, offset: start + error.offset)
        }
        return end
    }

    static func instruction(
        _ bytes: ArraySlice<UInt8>,
        from start: Int,
        namespaces: W3C.XML.Namespace.Processing
    ) throws(W3C.XML.Parse.Fault) -> Int {
        let end = try end(of: "?>", in: bytes, from: start + 2)
        var input = ArraySlice([Byte](bitPatterns: bytes[start..<end]))
        do throws(W3C.XML.Parse.Fault) {
            _ = try W3C.XML.Parse.ProcessingInstruction<ArraySlice<Byte>>(namespaces: namespaces).parse(locating: &input)
        } catch {
            throw W3C.XML.Parse.Fault(reason: error.reason, offset: start + error.offset)
        }
        return end
    }

    static func elementDeclaration(_ bytes: ArraySlice<UInt8>, from start: Int) throws(W3C.XML.Parse.Fault) -> Int {
        var index = try word(bytes, from: requiredSpace(bytes, from: start))
        guard index < bytes.endIndex else {
            throw W3C.XML.Parse.Fault(reason: .unexpectedEndOfInput(expected: ">"), offset: index)
        }
        index = try requiredSpace(bytes, from: index)
        let end =
            if starts(bytes, at: index, with: "EMPTY") {
                index + 5
            } else if starts(bytes, at: index, with: "ANY") {
                index + 3
            } else {
                try contentModel(bytes, from: index)
            }
        return try close(bytes, from: end, after: "element")
    }

    private static func contentModel(_ bytes: ArraySlice<UInt8>, from start: Int) throws(W3C.XML.Parse.Fault) -> Int {
        guard starts(bytes, at: start, with: "(") else {
            throw W3C.XML.Parse.Fault(reason: .expected("content specification"), offset: start)
        }
        let first = skipSpace(bytes, from: start + 1)
        guard starts(bytes, at: first, with: "#PCDATA") else { return try elementContent(bytes, from: start) }
        return try mixedContent(bytes, from: first + 7)
    }

    static func notationDeclaration(
        _ bytes: ArraySlice<UInt8>,
        from start: Int,
        namespaces: W3C.XML.Namespace.Processing
    ) throws(W3C.XML.Parse.Fault) -> Int {
        let nameStart = try requiredSpace(bytes, from: start)
        var index = try word(bytes, from: nameStart)
        if namespaces == .checked, bytes[nameStart..<index].contains(UInt8(ascii: ":")) {
            let name = String(decoding: bytes[nameStart..<index], as: UTF8.self)
            throw W3C.XML.Parse.Fault(reason: .namespaceConstraint(.noColon, name: name), offset: nameStart)
        }
        index = try requiredSpace(bytes, from: index)
        guard let end = try externalID(bytes, from: index, allowingPublicOnly: true) else {
            throw W3C.XML.Parse.Fault(reason: .expected("external ID or public ID"), offset: index)
        }
        return try close(bytes, from: end, after: "notation")
    }

    static func externalID(
        _ bytes: ArraySlice<UInt8>,
        from start: Int,
        allowingPublicOnly: Bool = false
    ) throws(W3C.XML.Parse.Fault) -> Int? {
        if starts(bytes, at: start, with: "SYSTEM") {
            return try literal(bytes, from: requiredSpace(bytes, from: start + 6)).end
        }
        guard starts(bytes, at: start, with: "PUBLIC") else { return nil }
        let (identifier, end) = try literal(bytes, from: requiredSpace(bytes, from: start + 6))
        if let index = identifier.firstIndex(where: { !W3C.XML.isPublicIdentifierChar(Byte(bitPattern: $0)) }) {
            throw W3C.XML.Parse.Fault(reason: .expected("a character of a public identifier"), offset: index)
        }
        if allowingPublicOnly {
            let next = skipSpace(bytes, from: end)
            guard next < bytes.endIndex, bytes[next] == UInt8(ascii: "\"") || bytes[next] == UInt8(ascii: "'") else {
                return end
            }
        }
        return try literal(bytes, from: requiredSpace(bytes, from: end)).end
    }

    private static func close(
        _ bytes: ArraySlice<UInt8>,
        from start: Int,
        after declaration: String
    ) throws(W3C.XML.Parse.Fault) -> Int {
        let index = skipSpace(bytes, from: start)
        guard index < bytes.endIndex else {
            throw W3C.XML.Parse.Fault(reason: .unexpectedEndOfInput(expected: ">"), offset: index)
        }
        guard bytes[index] == UInt8(ascii: ">") else {
            throw W3C.XML.Parse.Fault(reason: .expected("> after \(declaration) declaration"), offset: index)
        }
        return index + 1
    }

    private static func word(_ bytes: ArraySlice<UInt8>, from start: Int) throws(W3C.XML.Parse.Fault) -> Int {
        let end = bytes[start...].firstIndex { isSpace($0) || "()|,?*+>".utf8.contains($0) } ?? bytes.endIndex
        guard try name(bytes[..<end], from: start).end == end else {
            throw W3C.XML.Parse.Fault(reason: .invalidName, offset: start)
        }
        return end
    }

    private static func mixedContent(_ bytes: ArraySlice<UInt8>, from start: Int) throws(W3C.XML.Parse.Fault) -> Int {
        var index = skipSpace(bytes, from: start)
        var hasNames = false
        while starts(bytes, at: index, with: "|") {
            index = skipSpace(bytes, from: try word(bytes, from: skipSpace(bytes, from: index + 1)))
            hasNames = true
        }
        guard starts(bytes, at: index, with: ")") else {
            throw W3C.XML.Parse.Fault(reason: .expected("| or )"), offset: index)
        }
        if starts(bytes, at: index + 1, with: "*") {
            return index + 2
        }
        guard !hasNames else {
            throw W3C.XML.Parse.Fault(reason: .expected(")*"), offset: index)
        }
        return index + 1
    }

    private static func elementContent(_ bytes: ArraySlice<UInt8>, from start: Int) throws(W3C.XML.Parse.Fault) -> Int {
        var separators: [UInt8?] = []
        var index = start
        repeat {
            while starts(bytes, at: index, with: "(") {
                separators.append(nil)
                index = skipSpace(bytes, from: index + 1)
            }
            index = occurrence(bytes, from: try word(bytes, from: index))

            var next = skipSpace(bytes, from: index)
            while starts(bytes, at: next, with: ")") {
                separators.removeLast()
                index = occurrence(bytes, from: next + 1)
                guard !separators.isEmpty else { return index }
                next = skipSpace(bytes, from: index)
            }

            guard next < bytes.endIndex, bytes[next] == UInt8(ascii: "|") || bytes[next] == UInt8(ascii: ",") else {
                throw W3C.XML.Parse.Fault(reason: .expected("|, a comma or )"), offset: next)
            }
            if let separator = separators.removeLast(), separator != bytes[next] {
                throw W3C.XML.Parse.Fault(reason: .expected("one separator in a group"), offset: next)
            }
            separators.append(bytes[next])
            index = skipSpace(bytes, from: next + 1)
        } while true
    }

    private static func occurrence(_ bytes: ArraySlice<UInt8>, from start: Int) -> Int {
        guard start < bytes.endIndex, "?*+".utf8.contains(bytes[start]) else { return start }
        return start + 1
    }
}
