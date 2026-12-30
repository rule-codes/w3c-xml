import Byte
public import W3C

extension W3C.XML.Encoder {

    @usableFromInline
    static func validate(characters text: String) throws(W3C.XML.Encode.Error) {
        if let scalar = W3C.XML.refused(in: text) { throw .character(scalar) }
    }

    private static func isName(_ text: String) -> Bool {
        do throws(W3C.XML.Name.Error) {
            _ = try W3C.XML.Name(text)
            return true
        } catch {
            return false
        }
    }

    @usableFromInline
    static func validate(comment text: String) throws(W3C.XML.Encode.Error) {
        try validate(characters: text)
        var previous: UInt8?
        for byte in text.utf8 {
            if byte == UInt8(ascii: "\r") || (byte == UInt8(ascii: "-") && previous == byte) { throw .comment(text) }
            previous = byte
        }
        if previous == UInt8(ascii: "-") { throw .comment(text) }
    }

    @usableFromInline
    static func validate(cdata text: String) throws(W3C.XML.Encode.Error) {
        try validate(characters: text)
        if text.utf8.contains(UInt8(ascii: "\r")) { throw .cdata(text) }
    }

    @usableFromInline
    static func validate(_ instruction: W3C.XML.Instruction) throws(W3C.XML.Encode.Error) {
        let target = instruction.target
        guard isName(target), target.lowercased() != "xml" else { throw .instruction(instruction) }
        guard let data = instruction.data else { return }
        try validate(characters: data)
        if let first = data.utf8.first, W3C.XML.isWhitespace(Byte(bitPattern: first)) { throw .instruction(instruction) }
        var previous: UInt8?
        for byte in data.utf8 {
            if byte == UInt8(ascii: "\r") || (byte == UInt8(ascii: ">") && previous == UInt8(ascii: "?")) {
                throw .instruction(instruction)
            }
            previous = byte
        }
    }

    @usableFromInline
    static func validate(_ doctype: W3C.XML.Doctype) throws(W3C.XML.Encode.Error) {
        guard isName(doctype.name) else { throw .doctype(doctype) }
        for text in [doctype.publicID, doctype.systemID, doctype.internalSubset] {
            guard text?.utf8.contains(UInt8(ascii: "\r")) != true else { throw .doctype(doctype) }
        }
        if let publicID = doctype.publicID {
            guard doctype.systemID != nil else { throw .doctype(doctype) }
            guard publicID.utf8.allSatisfy({ W3C.XML.isPublicIdentifierChar(Byte(bitPattern: $0)) }) else {
                throw .doctype(doctype)
            }
        }
        if let systemID = doctype.systemID {
            try validate(characters: systemID)
            let hasBothQuotes = systemID.utf8.contains(UInt8(ascii: "\"")) && systemID.utf8.contains(UInt8(ascii: "'"))
            guard !hasBothQuotes else { throw .doctype(doctype) }
        }
        if let subset = doctype.internalSubset {
            try validate(characters: subset)
            guard isSubset(subset) else { throw .doctype(doctype) }
        }
    }

    private static func isSubset(_ text: String) -> Bool {
        var input = ArraySlice([Byte](utf8: "<!DOCTYPE a [\(text)]>"))
        do throws(W3C.XML.Parse.Error.Reason) {
            let doctype = try W3C.XML.Parse.Doctype<ArraySlice<Byte>>().parse(&input)
            return input.isEmpty && doctype.internalSubset == text
        } catch {
            return false
        }
    }

    @usableFromInline
    static func validate(tagOf element: W3C.XML.Element) throws(W3C.XML.Encode.Error) {
        for namespace in element.namespaces {
            guard let prefix = namespace.prefix else { continue }
            guard isName(prefix), !prefix.utf8.contains(UInt8(ascii: ":")) else { throw .namespace(prefix: prefix) }
        }
        guard element.namespaces.count + element.attributes.count > 1 else { return }
        var names: Set<String> = []
        for namespace in element.namespaces {
            let name = namespace.prefix.map { "xmlns:\($0)" } ?? "xmlns"
            guard names.insert(name).inserted else { throw .attribute(repeated: name) }
        }
        for attribute in element.attributes {
            let name = attribute.name.qualified
            guard names.insert(name).inserted else { throw .attribute(repeated: name) }
        }
    }

    @usableFromInline
    static func validate(outsideRoot content: W3C.XML.Content) throws(W3C.XML.Encode.Error) {
        switch content {
        case .comment, .instruction:
            return

        case .text(let text) where text.utf8.allSatisfy({ W3C.XML.isWhitespace(Byte(bitPattern: $0)) }):
            return

        case .element, .text, .cdata:
            throw .outsideRoot(content)
        }
    }
}
