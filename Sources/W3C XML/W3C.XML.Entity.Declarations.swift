import ASCII
import Byte
import Cursor
import Parser
import W3C

extension W3C.XML.Entity {

    struct Declarations: Sendable {

        var replacements: [String: [Byte]] = [:]

        var external: Swift::Set<String> = []

        var attributes: [String: W3C.XML.Attribute.Declarations] = [:]

        var expandedBytes = 0

        var isProcessing = true

        var namespaces = W3C.XML.Namespace.Processing.checked
    }
}

extension W3C.XML.Entity.Declarations {

    var isEmpty: Bool { replacements.isEmpty && external.isEmpty }

    func declares(_ name: String) -> Bool {
        replacements[name] != nil || external.contains(name)
    }
}

extension W3C.XML.Entity.Declarations {

    mutating func read(
        _ subset: ArraySlice<Byte>,
        isStandalone: Bool,
        limits: W3C.XML.Entity.Limits,
        depth: Int
    ) throws(W3C.XML.Parse.Fault) {
        var input = subset

        while let byte = input.first {
            if W3C.XML.isWhitespace(byte) {
                Self.skipSpace(&input)
            } else if input.starts(with: [Byte](utf8: "<!--")) {
                _ = try W3C.XML.Parse.Comment<ArraySlice<Byte>>().parse(locating: &input)
            } else if input.starts(with: [Byte](utf8: "<?")) {
                _ = try W3C.XML.Parse.ProcessingInstruction<ArraySlice<Byte>>(namespaces: namespaces).parse(locating: &input)
            } else if byte == ASCII.Code.percentSign.byte {
                input = input.dropFirst()
                _ = try Self.name(&input)
                guard input.first == ASCII.Code.semicolon.byte else {
                    throw W3C.XML.Parse.Fault(reason: .expected(";"), offset: input.startIndex)
                }
                input = input.dropFirst()
                if !isStandalone { isProcessing = false }
            } else if input.xmlMatch("<!ENTITY") {
                try declareEntity(&input)
            } else if input.xmlMatch("<!ATTLIST") {
                try declareAttributes(&input, limits: limits, depth: depth)
            } else if input.xmlMatch("<!ELEMENT") {
                try Self.elementDeclaration(&input)
            } else if input.xmlMatch("<!NOTATION") {
                try notationDeclaration(&input)
            } else {
                throw W3C.XML.Parse.Fault(reason: .expected("markup declaration in the internal subset"), offset: input.startIndex)
            }
        }
    }
}

extension W3C.XML.Entity.Declarations {

    private mutating func declareEntity(_ input: inout ArraySlice<Byte>) throws(W3C.XML.Parse.Fault) {
        try Self.requireSpace(&input)

        var isParameter = false
        if input.first == ASCII.Code.percentSign.byte {
            isParameter = true
            input = input.dropFirst()
            try Self.requireSpace(&input)
        }

        let name = try uncolonizedName(&input)
        try Self.requireSpace(&input)

        var replacement: [Byte]? = nil
        if Self.isQuote(input.first) {
            let text = try Self.replacementText(Self.literal(&input))
            if !isParameter {
                replacement = text
            }
        } else if try !Self.externalID(&input) {
            throw W3C.XML.Parse.Fault(reason: .expected("entity value or external ID"), offset: input.startIndex)
        }

        if replacement == nil, !isParameter {
            var rest = input
            Self.skipSpace(&rest)
            if rest.startIndex > input.startIndex, rest.xmlMatch("NDATA") {
                try Self.requireSpace(&rest)
                _ = try uncolonizedName(&rest)
                input = rest
            }
        }

        Self.skipSpace(&input)
        guard input.first == ASCII.Code.greaterThanSign.byte else {
            throw W3C.XML.Parse.Fault(reason: .expected("> after entity declaration"), offset: input.startIndex)
        }
        input = input.dropFirst()

        if isProcessing, !isParameter, !declares(name), W3C.XML.Entity.predefined(name) == nil {
            if let replacement {
                replacements[name] = replacement
            } else {
                external.insert(name)
            }
        }
    }

    func uncolonizedName(_ input: inout ArraySlice<Byte>) throws(W3C.XML.Parse.Fault) -> String {
        let start = input.startIndex
        let name = try Self.name(&input)
        try checkUncolonized(name, at: start)
        return name
    }

    func checkUncolonized(_ name: String, at offset: Int) throws(W3C.XML.Parse.Fault) {
        guard namespaces == .checked, name.utf8.contains(UInt8(ascii: ":")) else { return }
        throw W3C.XML.Parse.Fault(reason: .namespaceConstraint(.noColon, name: name), offset: offset)
    }

    private static func replacementText(_ literal: ArraySlice<Byte>) throws(W3C.XML.Parse.Fault) -> [Byte] {
        var result: [Byte] = []
        var input = literal

        while let byte = input.first {
            if byte == ASCII.Code.percentSign.byte {
                throw W3C.XML.Parse.Fault(
                    reason: .expected("no parameter-entity reference inside an internal-subset declaration"),
                    offset: input.startIndex
                )
            }
            guard byte == ASCII.Code.ampersand.byte else {
                result.append(byte)
                input = input.dropFirst()
                continue
            }
            let written = input
            if let scalar = try reference(&input) {
                result.append(contentsOf: [Byte](utf8: String(scalar)))
            } else {
                result.append(contentsOf: written.dropLast(input.count))
            }
        }

        return result
    }
}

extension W3C.XML.Entity.Declarations {

    static func isQuote(_ byte: Byte?) -> Bool {
        byte == ASCII.Code.quotationMark.byte || byte == ASCII.Code.apostrophe.byte
    }

    static func skipSpace(_ input: inout ArraySlice<Byte>) {
        W3C.XML.Parse.Whitespace<ArraySlice<Byte>>().parse(&input)
    }

    static func requireSpace(_ input: inout ArraySlice<Byte>) throws(W3C.XML.Parse.Fault) {
        try W3C.XML.Parse.RequiredWhitespace<ArraySlice<Byte>>().parse(locating: &input)
    }

    static func reference(_ input: inout ArraySlice<Byte>) throws(W3C.XML.Parse.Fault) -> Unicode.Scalar? {
        let start = input.startIndex
        let rest = input.dropFirst()
        var body = rest.prefix { $0 != ASCII.Code.semicolon.byte }
        let end = rest.dropFirst(body.count)
        guard !end.isEmpty else {
            throw W3C.XML.Parse.Fault(reason: .expected(";"), offset: start)
        }
        input = end.dropFirst()
        guard body.first != ASCII.Code.numberSign.byte else {
            let reference = String(decoding: body.dropFirst(), as: UTF8.self)
            guard let scalar = W3C.XML.Entity.numeric(reference) else {
                throw W3C.XML.Parse.Fault(reason: .invalidCharacterReference("&#\(reference);"), offset: start)
            }
            return scalar
        }
        _ = try name(&body)
        guard body.isEmpty else {
            throw W3C.XML.Parse.Fault(reason: .invalidName, offset: body.startIndex)
        }
        return nil
    }

    static func name(_ input: inout ArraySlice<Byte>) throws(W3C.XML.Parse.Fault) -> String {
        guard !endsName(input.first) else {
            throw W3C.XML.Parse.Fault(reason: .invalidName, offset: input.startIndex)
        }
        let name = try W3C.XML.Parse.Name<ArraySlice<Byte>>().parse(locating: &input)
        guard endsName(input.first) else {
            throw W3C.XML.Parse.Fault(reason: .invalidName, offset: input.startIndex)
        }
        return name.qualified
    }

    private static func endsName(_ byte: Byte?) -> Bool {
        guard let byte else { return true }
        return W3C.XML.isWhitespace(byte) || isQuote(byte)
            || byte == ASCII.Code.greaterThanSign.byte || byte == ASCII.Code.semicolon.byte
    }

    static func literal(_ input: inout ArraySlice<Byte>) throws(W3C.XML.Parse.Fault) -> ArraySlice<Byte> {
        guard let quote = input.first, isQuote(quote) else {
            throw W3C.XML.Parse.Fault(reason: .expected("\" or '"), offset: input.startIndex)
        }
        let rest = input.dropFirst()
        let value = rest.prefix { $0 != quote }
        let end = rest.dropFirst(value.count)
        guard !end.isEmpty else {
            throw W3C.XML.Parse.Fault(
                reason: .unexpectedEndOfInput(expected: String(UnicodeScalar(quote.bitPattern))),
                offset: end.startIndex
            )
        }
        input = end.dropFirst()
        return value
    }
}
