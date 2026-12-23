import Cursor
import W3C

extension W3C.XML.Entity {

    struct Declarations: Sendable {

        var replacements: [String: [UInt8]] = [:]

        var external: Swift::Set<String> = []

        var attributes: [String: W3C.XML.Attribute.Declarations] = [:]

        var expandedBytes = 0
    }
}

extension W3C.XML.Entity.Declarations {

    mutating func read(
        _ bytes: ArraySlice<UInt8>,
        isStandalone: Bool,
        limits: W3C.XML.Entity.Limits,
        depth: Int
    ) throws(W3C.XML.Parse.Fault) {
        var index = bytes.startIndex

        while index < bytes.endIndex {
            let byte = bytes[index]
            if Self.isSpace(byte) {
                index += 1
            } else if Self.starts(bytes, at: index, with: "<!--") {
                index = try Self.end(of: "-->", in: bytes, from: index + 4)
            } else if Self.starts(bytes, at: index, with: "<?") {
                index = try Self.end(of: "?>", in: bytes, from: index + 2)
            } else if byte == UInt8(ascii: "%") {
                let (_, end) = try Self.name(bytes, from: index + 1)
                guard end < bytes.endIndex, bytes[end] == UInt8(ascii: ";") else {
                    throw W3C.XML.Parse.Fault(reason: .expected(";"), offset: end)
                }
                guard isStandalone else { return }
                index = end + 1
            } else if Self.starts(bytes, at: index, with: "<!ENTITY") {
                index = try declareEntity(bytes, from: index + 8)
            } else if Self.starts(bytes, at: index, with: "<!ATTLIST") {
                index = try declareAttributes(bytes, from: index + 9, limits: limits, depth: depth)
            } else if Self.starts(bytes, at: index, with: "<!ELEMENT")
                || Self.starts(bytes, at: index, with: "<!NOTATION")
            {
                index = try Self.skipDeclaration(bytes, from: index + 2)
            } else {
                throw W3C.XML.Parse.Fault(reason: .expected("markup declaration in the internal subset"), offset: index)
            }
        }
    }
}

extension W3C.XML.Entity.Declarations {

    mutating func declareEntity(_ bytes: ArraySlice<UInt8>, from start: Int) throws(W3C.XML.Parse.Fault) -> Int {
        var index = try Self.requiredSpace(bytes, from: start)

        var isParameter = false
        if index < bytes.endIndex, bytes[index] == UInt8(ascii: "%") {
            isParameter = true
            index = try Self.requiredSpace(bytes, from: index + 1)
        }

        let (name, afterName) = try Self.name(bytes, from: index)
        index = try Self.requiredSpace(bytes, from: afterName)

        var replacement: [UInt8]? = nil
        if index < bytes.endIndex, bytes[index] == UInt8(ascii: "\"") || bytes[index] == UInt8(ascii: "'") {
            let (literal, afterLiteral) = try Self.literal(bytes, from: index)
            index = afterLiteral
            if !isParameter {
                replacement = try Self.replacementText(literal)
            }
        } else if Self.starts(bytes, at: index, with: "SYSTEM") {
            index = try Self.requiredSpace(bytes, from: index + 6)
            index = try Self.literal(bytes, from: index).end
        } else if Self.starts(bytes, at: index, with: "PUBLIC") {
            index = try Self.requiredSpace(bytes, from: index + 6)
            index = try Self.literal(bytes, from: index).end
            index = try Self.requiredSpace(bytes, from: index)
            index = try Self.literal(bytes, from: index).end
        } else {
            throw W3C.XML.Parse.Fault(reason: .expected("entity value or external ID"), offset: index)
        }

        if replacement == nil, !isParameter {
            let afterSpace = Self.skipSpace(bytes, from: index)
            if afterSpace > index, Self.starts(bytes, at: afterSpace, with: "NDATA") {
                index = try Self.requiredSpace(bytes, from: afterSpace + 5)
                index = try Self.name(bytes, from: index).end
            }
        }

        index = Self.skipSpace(bytes, from: index)
        guard index < bytes.endIndex, bytes[index] == UInt8(ascii: ">") else {
            throw W3C.XML.Parse.Fault(reason: .expected("> after entity declaration"), offset: index)
        }

        let isDeclared = replacements[name] != nil || external.contains(name)
        if !isParameter, !isDeclared, W3C.XML.Entity.predefined(name) == nil {
            if let replacement {
                replacements[name] = replacement
            } else {
                external.insert(name)
            }
        }

        return index + 1
    }

    static func replacementText(_ literal: ArraySlice<UInt8>) throws(W3C.XML.Parse.Fault) -> [UInt8] {
        var result: [UInt8] = []
        var index = literal.startIndex

        while index < literal.endIndex {
            let byte = literal[index]
            if byte == UInt8(ascii: "%") {
                throw W3C.XML.Parse.Fault(reason: .expected("no parameter-entity reference inside an internal-subset declaration"), offset: index)
            }
            guard byte == UInt8(ascii: "&") else {
                result.append(byte)
                index += 1
                continue
            }
            guard let semicolon = literal[index...].firstIndex(of: UInt8(ascii: ";")) else {
                throw W3C.XML.Parse.Fault(reason: .expected(";"), offset: index)
            }
            let body = literal[(index + 1)..<semicolon]
            if body.first == UInt8(ascii: "#") {
                let reference = String(decoding: body.dropFirst(), as: UTF8.self)
                guard let scalar = W3C.XML.Entity.numeric(reference) else {
                    throw W3C.XML.Parse.Fault(reason: .invalidCharacterReference("&#\(reference);"), offset: index)
                }
                result.append(contentsOf: Swift::Array(String(scalar).utf8))
            } else {
                let end = try name(body, from: body.startIndex).end
                guard end == body.endIndex else {
                    throw W3C.XML.Parse.Fault(reason: .invalidName, offset: end)
                }
                result.append(contentsOf: literal[index...semicolon])
            }
            index = semicolon + 1
        }

        return result
    }
}

extension W3C.XML.Entity.Declarations {

    static func isSpace(_ byte: UInt8) -> Bool {
        byte == 0x20 || byte == 0x09 || byte == 0x0A || byte == 0x0D
    }

    static func starts(_ bytes: ArraySlice<UInt8>, at index: Int, with literal: String) -> Bool {
        let prefix = Swift::Array(literal.utf8)
        guard index + prefix.count <= bytes.endIndex else { return false }
        return bytes[index..<(index + prefix.count)].elementsEqual(prefix)
    }

    static func end(of terminator: String, in bytes: ArraySlice<UInt8>, from start: Int) throws(W3C.XML.Parse.Fault) -> Int {
        let pattern = Swift::Array(terminator.utf8)
        var index = start
        while index + pattern.count <= bytes.endIndex {
            if bytes[index..<(index + pattern.count)].elementsEqual(pattern) {
                return index + pattern.count
            }
            index += 1
        }
        throw W3C.XML.Parse.Fault(reason: .unexpectedEndOfInput(expected: terminator), offset: bytes.endIndex)
    }

    static func skipSpace(_ bytes: ArraySlice<UInt8>, from start: Int) -> Int {
        var index = start
        while index < bytes.endIndex, isSpace(bytes[index]) {
            index += 1
        }
        return index
    }

    static func requiredSpace(_ bytes: ArraySlice<UInt8>, from start: Int) throws(W3C.XML.Parse.Fault) -> Int {
        let index = skipSpace(bytes, from: start)
        guard index > start else { throw W3C.XML.Parse.Fault(reason: .expected("whitespace"), offset: start) }
        return index
    }

    static func name(_ bytes: ArraySlice<UInt8>, from start: Int) throws(W3C.XML.Parse.Fault) -> (name: String, end: Int) {
        var index = start
        while index < bytes.endIndex {
            let byte = bytes[index]
            if isSpace(byte) || byte == UInt8(ascii: ">") || byte == UInt8(ascii: "\"")
                || byte == UInt8(ascii: "'") || byte == UInt8(ascii: ";")
            {
                break
            }
            index += 1
        }
        guard index > start else { throw W3C.XML.Parse.Fault(reason: .invalidName, offset: start) }
        var input = ArraySlice([Byte](bitPatterns: bytes[start..<index]))
        let name: W3C.XML.Name
        do throws(W3C.XML.Parse.Fault) {
            name = try W3C.XML.Parse.Name<ArraySlice<Byte>>().parse(locating: &input)
        } catch {
            throw W3C.XML.Parse.Fault(reason: error.reason, offset: start + error.offset)
        }
        guard input.isEmpty else {
            throw W3C.XML.Parse.Fault(reason: .invalidName, offset: start + input.startIndex)
        }
        return (name.qualified, index)
    }

    static func literal(
        _ bytes: ArraySlice<UInt8>,
        from start: Int
    ) throws(W3C.XML.Parse.Fault) -> (value: ArraySlice<UInt8>, end: Int) {
        guard start < bytes.endIndex, bytes[start] == UInt8(ascii: "\"") || bytes[start] == UInt8(ascii: "'") else {
            throw W3C.XML.Parse.Fault(reason: .expected("\" or '"), offset: start)
        }
        let quote = bytes[start]
        guard let close = bytes[(start + 1)...].firstIndex(of: quote) else {
            throw W3C.XML.Parse.Fault(reason: .unexpectedEndOfInput(expected: String(UnicodeScalar(quote))), offset: bytes.endIndex)
        }
        return (bytes[(start + 1)..<close], close + 1)
    }

    static func skipDeclaration(_ bytes: ArraySlice<UInt8>, from start: Int) throws(W3C.XML.Parse.Fault) -> Int {
        var index = start
        while index < bytes.endIndex {
            let byte = bytes[index]
            if byte == UInt8(ascii: ">") {
                return index + 1
            }
            if byte == UInt8(ascii: "\"") || byte == UInt8(ascii: "'") {
                index = try literal(bytes, from: index).end
            } else {
                index += 1
            }
        }
        throw W3C.XML.Parse.Fault(reason: .unexpectedEndOfInput(expected: ">"), offset: bytes.endIndex)
    }
}

extension W3C.XML.Entity.Declarations {
    var isEmpty: Bool { replacements.isEmpty && external.isEmpty }
}
