import ASCII
import Byte
import Cursor
import Parser
import W3C

extension W3C.XML.Entity.Declarations {

    static func elementDeclaration(_ input: inout ArraySlice<Byte>) throws(W3C.XML.Parse.Fault) {
        try requireSpace(&input)
        _ = try word(&input)
        guard !input.isEmpty else {
            throw W3C.XML.Parse.Fault(reason: .unexpectedEndOfInput(expected: ">"), offset: input.startIndex)
        }
        try requireSpace(&input)
        if !input.xmlMatch("EMPTY"), !input.xmlMatch("ANY") {
            try contentModel(&input)
        }
        try close(&input, after: "element")
    }

    private static func contentModel(_ input: inout ArraySlice<Byte>) throws(W3C.XML.Parse.Fault) {
        guard input.first == ASCII.Code.leftParenthesis.byte else {
            throw W3C.XML.Parse.Fault(reason: .expected("content specification"), offset: input.startIndex)
        }
        var rest = input.dropFirst()
        skipSpace(&rest)
        guard rest.xmlMatch("#PCDATA") else { return try elementContent(&input) }
        input = rest
        try mixedContent(&input)
    }

    func notationDeclaration(_ input: inout ArraySlice<Byte>) throws(W3C.XML.Parse.Fault) {
        try Self.requireSpace(&input)
        let start = input.startIndex
        try checkUncolonized(Self.word(&input), at: start)
        try Self.requireSpace(&input)
        guard try Self.externalID(&input, allowingPublicOnly: true) else {
            throw W3C.XML.Parse.Fault(reason: .expected("external ID or public ID"), offset: input.startIndex)
        }
        try Self.close(&input, after: "notation")
    }

    static func externalID(
        _ input: inout ArraySlice<Byte>,
        allowingPublicOnly: Bool = false
    ) throws(W3C.XML.Parse.Fault) -> Bool {
        if input.xmlMatch("SYSTEM") {
            try requireSpace(&input)
            _ = try literal(&input)
            return true
        }
        guard input.xmlMatch("PUBLIC") else { return false }
        try requireSpace(&input)
        let identifier = try literal(&input)
        if let index = identifier.firstIndex(where: { !W3C.XML.isPublicIdentifierChar($0) }) {
            throw W3C.XML.Parse.Fault(reason: .expected("a character of a public identifier"), offset: index)
        }
        if allowingPublicOnly {
            var rest = input
            skipSpace(&rest)
            guard isQuote(rest.first) else { return true }
        }
        try requireSpace(&input)
        _ = try literal(&input)
        return true
    }

    private static func close(
        _ input: inout ArraySlice<Byte>,
        after declaration: String
    ) throws(W3C.XML.Parse.Fault) {
        skipSpace(&input)
        guard let byte = input.first else {
            throw W3C.XML.Parse.Fault(reason: .unexpectedEndOfInput(expected: ">"), offset: input.startIndex)
        }
        guard byte == ASCII.Code.greaterThanSign.byte else {
            throw W3C.XML.Parse.Fault(reason: .expected("> after \(declaration) declaration"), offset: input.startIndex)
        }
        input = input.dropFirst()
    }

    private static func word(_ input: inout ArraySlice<Byte>) throws(W3C.XML.Parse.Fault) -> String {
        let start = input.startIndex
        var word = input.prefix { !W3C.XML.isWhitespace($0) && !"()|,?*+>".utf8.contains($0.bitPattern) }
        input = input.dropFirst(word.count)
        let name = try name(&word)
        guard word.isEmpty else {
            throw W3C.XML.Parse.Fault(reason: .invalidName, offset: start)
        }
        return name
    }

    private static func mixedContent(_ input: inout ArraySlice<Byte>) throws(W3C.XML.Parse.Fault) {
        skipSpace(&input)
        var hasNames = false
        while input.first == ASCII.Code.verticalLine.byte {
            input = input.dropFirst()
            skipSpace(&input)
            _ = try word(&input)
            skipSpace(&input)
            hasNames = true
        }
        guard input.first == ASCII.Code.rightParenthesis.byte else {
            throw W3C.XML.Parse.Fault(reason: .expected("| or )"), offset: input.startIndex)
        }
        let rest = input.dropFirst()
        if rest.first == ASCII.Code.asterisk.byte {
            input = rest.dropFirst()
            return
        }
        guard !hasNames else {
            throw W3C.XML.Parse.Fault(reason: .expected(")*"), offset: input.startIndex)
        }
        input = rest
    }

    private static func elementContent(_ input: inout ArraySlice<Byte>) throws(W3C.XML.Parse.Fault) {
        var separators: [Byte?] = []
        while true {
            while input.first == ASCII.Code.leftParenthesis.byte {
                separators.append(nil)
                input = input.dropFirst()
                skipSpace(&input)
            }
            _ = try word(&input)
            skipOccurrence(&input)
            skipSpace(&input)

            while input.first == ASCII.Code.rightParenthesis.byte {
                _ = separators.popLast()
                input = input.dropFirst()
                skipOccurrence(&input)
                guard !separators.isEmpty else { return }
                skipSpace(&input)
            }

            guard let byte = input.first, byte == ASCII.Code.verticalLine.byte || byte == ASCII.Code.comma.byte else {
                throw W3C.XML.Parse.Fault(reason: .expected("|, a comma or )"), offset: input.startIndex)
            }
            if let open = separators.popLast(), let separator = open, separator != byte {
                throw W3C.XML.Parse.Fault(reason: .expected("one separator in a group"), offset: input.startIndex)
            }
            separators.append(byte)
            input = input.dropFirst()
            skipSpace(&input)
        }
    }

    private static func skipOccurrence(_ input: inout ArraySlice<Byte>) {
        guard let byte = input.first, "?*+".utf8.contains(byte.bitPattern) else { return }
        input = input.dropFirst()
    }
}
