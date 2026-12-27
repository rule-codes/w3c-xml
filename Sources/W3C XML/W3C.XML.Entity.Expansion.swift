import ASCII
import Byte
import Cursor
import Parser
import W3C

extension W3C.XML.Entity {

    struct Expansion {

        let declarations: Declarations

        let limits: Limits

        let depth: Int

        var expandedBytes = 0

        var reference = 0

        var inclusions: [W3C.XML.Entity.Inclusion] = []

        var validated: Swift::Set<String> = []

        init(declarations: Declarations, limits: Limits, depth: Int) {
            self.declarations = declarations
            self.limits = limits
            self.depth = depth
        }
    }
}

extension W3C.XML.Entity.Expansion {

    mutating func markup(_ source: ArraySlice<Byte>) throws(W3C.XML.Parse.Error.Reason) -> [Byte] {
        var output: [Byte] = []
        output.reserveCapacity(source.count)
        try markup(source, into: &output, open: [])
        return output
    }

    private mutating func markup(
        _ source: ArraySlice<Byte>,
        into output: inout [Byte],
        open: [String]
    ) throws(W3C.XML.Parse.Error.Reason) {
        var input = source
        var level = 0

        while let byte = input.first {
            if byte == ASCII.Code.lessThanSign.byte {
                if let section = Self.section(of: input) {
                    output.append(contentsOf: section)
                    input = input.dropFirst(section.count)
                } else {
                    let closes = input.dropFirst().first == ASCII.Code.solidus.byte
                    try tag(&input, into: &output, open: open)
                    guard open.isEmpty else { continue }
                    if closes {
                        level -= 1
                    } else if output.dropLast().last != ASCII.Code.solidus.byte {
                        level += 1
                    }
                    if level == 0 {
                        output.append(contentsOf: input)
                        return
                    }
                }
            } else if try !include(&input, inAttribute: false, into: &output, open: open) {
                output.append(byte)
                input = input.dropFirst()
            }
        }
    }

    private mutating func tag(
        _ input: inout ArraySlice<Byte>,
        into output: inout [Byte],
        open: [String]
    ) throws(W3C.XML.Parse.Error.Reason) {
        var quote: Byte?
        while let byte = input.first {
            if quote != nil, try include(&input, inAttribute: true, into: &output, open: open) { continue }
            output.append(byte)
            input = input.dropFirst()
            if byte == quote {
                quote = nil
            } else if quote == nil {
                if byte == ASCII.Code.greaterThanSign.byte { return }
                if W3C.XML.Entity.Declarations.isQuote(byte) { quote = byte }
            }
        }
    }

    mutating func attributeText(
        _ source: ArraySlice<Byte>,
        into output: inout [Byte],
        open: [String]
    ) throws(W3C.XML.Parse.Error.Reason) {
        var input = source

        while let byte = input.first {
            if try include(&input, inAttribute: true, into: &output, open: open) { continue }
            if byte == ASCII.Code.quotationMark.byte {
                output.append(contentsOf: [Byte](utf8: "&#34;"))
            } else if byte == ASCII.Code.apostrophe.byte {
                output.append(contentsOf: [Byte](utf8: "&#39;"))
            } else {
                output.append(byte)
            }
            input = input.dropFirst()
        }
    }

    private mutating func include(
        _ input: inout ArraySlice<Byte>,
        inAttribute: Bool,
        into output: inout [Byte],
        open: [String]
    ) throws(W3C.XML.Parse.Error.Reason) -> Bool {
        if Self.isCutShort(input) {
            if open.isEmpty { reference = input.startIndex }
            throw .expected(";")
        }
        guard let (name, written) = Self.reference(in: input), declarations.declares(name) else { return false }
        if open.isEmpty { reference = written.startIndex }

        guard let text = declarations.replacements[name] else {
            throw .externalEntity(name)
        }
        guard !open.contains(name) else {
            throw .recursiveEntity(name)
        }
        guard open.count < limits.depth else {
            throw .entityDepthExceeded(limit: limits.depth)
        }

        var replacement: [Byte] = []
        if inAttribute {
            try attributeText(text[...], into: &replacement, open: open + [name])
        } else {
            try markup(text[...], into: &replacement, open: open + [name])
        }

        try limits.count(replacement.count, into: &expandedBytes)

        if !inAttribute {
            try validate(name, replacement)
        }
        output.append(contentsOf: replacement)
        if open.isEmpty {
            inclusions.append(
                W3C.XML.Entity.Inclusion(
                    reference: written.indices,
                    expanded: output.indices.suffix(replacement.count)
                )
            )
        }
        input = input.dropFirst(written.count)
        return true
    }

    private mutating func validate(_ name: String, _ replacement: [Byte]) throws(W3C.XML.Parse.Error.Reason) {
        guard !validated.contains(name) else { return }

        var input = ArraySlice([Byte](utf8: "<x>") + replacement + [Byte](utf8: "</x>"))

        do throws(W3C.XML.Parse.Fault) {
            _ = try W3C.XML.Parse.element(&input, depth: depth, declarations: declarations, limits: limits)
        } catch {
            throw error.reason
        }
        guard input.isEmpty else {
            throw .expected("well-formed replacement text for entity \(name)")
        }

        validated.insert(name)
    }
}

extension W3C.XML.Entity.Expansion {

    private static func section(of input: ArraySlice<Byte>) -> ArraySlice<Byte>? {
        var rest = input
        let terminator =
            if rest.xmlMatch("<!--") {
                "-->"
            } else if rest.xmlMatch("<![CDATA[") {
                "]]>"
            } else if rest.xmlMatch("<?") {
                "?>"
            } else {
                ""
            }
        guard !terminator.isEmpty else { return nil }
        while !rest.isEmpty, !rest.xmlMatch(terminator) {
            rest = rest.dropFirst()
        }
        return input.dropLast(rest.count)
    }

    private static func isCutShort(_ input: ArraySlice<Byte>) -> Bool {
        guard input.first == ASCII.Code.ampersand.byte else { return false }
        let rest = input.dropFirst()
        let body = rest.prefix { !W3C.XML.isWhitespace($0) && !"<>&\"';".utf8.contains($0.bitPattern) }
        return rest.dropFirst(body.count).first != ASCII.Code.semicolon.byte
    }

    private static func reference(in input: ArraySlice<Byte>) -> (name: String, written: ArraySlice<Byte>)? {
        guard input.first == ASCII.Code.ampersand.byte else { return nil }
        let rest = input.dropFirst()
        let name = rest.prefix { !W3C.XML.isWhitespace($0) && !"<>&\"';".utf8.contains($0.bitPattern) }
        let end = rest.dropFirst(name.count)
        guard let first = name.first, first != ASCII.Code.numberSign.byte, end.first == ASCII.Code.semicolon.byte else {
            return nil
        }
        return (String(decoding: name, as: UTF8.self), input.dropLast(end.dropFirst().count))
    }
}
