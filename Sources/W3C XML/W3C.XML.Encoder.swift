public import W3C

extension W3C.XML {

    @usableFromInline
    internal struct Encoder {
        @usableFromInline
        let options: Options

        @usableFromInline
        var depth: Int = 0

        @usableFromInline
        init(options: Options) {
            self.options = options
        }
    }
}

extension W3C.XML.Encoder {

    @inlinable
    package mutating func encode<Buffer: RangeReplaceableCollection>(
        _ document: W3C.XML.Document,
        into buffer: inout Buffer
    ) throws(W3C.XML.Encode.Error) where Buffer.Element == UInt8 {

        if options.includeDeclaration, let decl = document.declaration {
            encodeDeclaration(decl, into: &buffer)
            if options.prettyPrint {
                buffer.append(ASCII.Code.lf.byte.underlying)
            }
        }

        if let doctype = document.doctype {
            try encodeDoctype(doctype, into: &buffer)
            if options.prettyPrint {
                buffer.append(ASCII.Code.lf.byte.underlying)
            }
        }

        for content in document.prologue {
            try Self.validate(outsideRoot: content)
            try encodeContent(content, into: &buffer)
            if options.prettyPrint {
                buffer.append(ASCII.Code.lf.byte.underlying)
            }
        }

        try encodeElement(document.root, into: &buffer)

        for content in document.epilogue {
            try Self.validate(outsideRoot: content)
            if options.prettyPrint {
                buffer.append(ASCII.Code.lf.byte.underlying)
            }
            try encodeContent(content, into: &buffer)
        }
    }

    @inlinable
    package mutating func encodeDeclaration<Buffer: RangeReplaceableCollection>(
        _ decl: W3C.XML.Declaration,
        into buffer: inout Buffer
    ) where Buffer.Element == UInt8 {
        buffer.append(ASCII.Code.lessThanSign.byte.underlying)
        buffer.append(ASCII.Code.questionMark.byte.underlying)
        buffer.append(contentsOf: "xml".utf8)

        buffer.append(contentsOf: " version=\"".utf8)
        buffer.append(contentsOf: decl.version.rawValue.utf8)
        buffer.append(ASCII.Code.quotationMark.byte.underlying)

        if let encoding = decl.encoding {
            buffer.append(contentsOf: " encoding=\"".utf8)
            buffer.append(contentsOf: (encoding.lowercased() == "utf-8" ? encoding : "UTF-8").utf8)
            buffer.append(ASCII.Code.quotationMark.byte.underlying)
        }

        if let standalone = decl.standalone {
            buffer.append(contentsOf: " standalone=\"".utf8)
            buffer.append(contentsOf: (standalone ? "yes" : "no").utf8)
            buffer.append(ASCII.Code.quotationMark.byte.underlying)
        }

        buffer.append(ASCII.Code.questionMark.byte.underlying)
        buffer.append(ASCII.Code.greaterThanSign.byte.underlying)
    }

    @inlinable
    package mutating func encodeDoctype<Buffer: RangeReplaceableCollection>(
        _ doctype: W3C.XML.Doctype,
        into buffer: inout Buffer
    ) throws(W3C.XML.Encode.Error) where Buffer.Element == UInt8 {
        try Self.validate(doctype)
        buffer.append(contentsOf: "<!DOCTYPE ".utf8)
        buffer.append(contentsOf: doctype.name.utf8)

        if let publicID = doctype.publicID, let systemID = doctype.systemID {
            buffer.append(contentsOf: " PUBLIC \"".utf8)
            buffer.append(contentsOf: publicID.utf8)
            buffer.append(contentsOf: "\" ".utf8)
            appendSystemID(systemID, into: &buffer)
        } else if let systemID = doctype.systemID {
            buffer.append(contentsOf: " SYSTEM ".utf8)
            appendSystemID(systemID, into: &buffer)
        }

        if let internalSubset = doctype.internalSubset {
            buffer.append(contentsOf: " [".utf8)
            buffer.append(contentsOf: internalSubset.utf8)
            buffer.append(ASCII.Code.rightBracket.byte.underlying)
        }

        buffer.append(ASCII.Code.greaterThanSign.byte.underlying)
    }

    @inlinable
    package mutating func encodeInstruction<Buffer: RangeReplaceableCollection>(
        _ instruction: W3C.XML.Instruction,
        into buffer: inout Buffer
    ) throws(W3C.XML.Encode.Error) where Buffer.Element == UInt8 {
        try Self.validate(instruction)
        buffer.append(ASCII.Code.lessThanSign.byte.underlying)
        buffer.append(ASCII.Code.questionMark.byte.underlying)
        buffer.append(contentsOf: instruction.target.utf8)

        if let data = instruction.data {
            buffer.append(ASCII.Code.sp.byte.underlying)
            buffer.append(contentsOf: data.utf8)
        }

        buffer.append(ASCII.Code.questionMark.byte.underlying)
        buffer.append(ASCII.Code.greaterThanSign.byte.underlying)
    }

    @inlinable
    package mutating func encodeElement<Buffer: RangeReplaceableCollection>(
        _ element: W3C.XML.Element,
        into buffer: inout Buffer
    ) throws(W3C.XML.Encode.Error) where Buffer.Element == UInt8 {
        var open: [(element: W3C.XML.Element, content: ArraySlice<W3C.XML.Content>, hasElementChildren: Bool)] = []
        var next: W3C.XML.Element? = element
        while true {
            if let element = next {
                next = nil
                if try encodeStartTag(element, into: &buffer) {
                    let hasElementChildren = element.content.contains { $0.isElement }
                    open.append((element: element, content: element.content[...], hasElementChildren: hasElementChildren))
                    depth += 1
                }
            }

            guard let last = open.indices.last else { return }

            if let content = open[last].content.popFirst() {
                if options.prettyPrint && open[last].hasElementChildren && content.isElement {
                    buffer.append(ASCII.Code.lf.byte.underlying)
                    appendIndent(into: &buffer)
                }
                if case .element(let child) = content {
                    next = child
                } else {
                    try encodeContent(content, into: &buffer)
                }
                continue
            }

            let closed = open.removeLast()
            depth -= 1

            if options.prettyPrint && closed.hasElementChildren {
                buffer.append(ASCII.Code.lf.byte.underlying)
                appendIndent(into: &buffer)
            }
            encodeEndTag(closed.element, into: &buffer)
        }
    }

    @inlinable
    package func encodeStartTag<Buffer: RangeReplaceableCollection>(
        _ element: W3C.XML.Element,
        into buffer: inout Buffer
    ) throws(W3C.XML.Encode.Error) -> Bool where Buffer.Element == UInt8 {
        try Self.validate(tagOf: element)

        buffer.append(ASCII.Code.lessThanSign.byte.underlying)
        appendName(element.name, into: &buffer)

        for ns in element.namespaces {
            buffer.append(ASCII.Code.sp.byte.underlying)
            if let prefix = ns.prefix {
                buffer.append(contentsOf: "xmlns:".utf8)
                buffer.append(contentsOf: prefix.utf8)
            } else {
                buffer.append(contentsOf: "xmlns".utf8)
            }
            buffer.append(ASCII.Code.equalsSign.byte.underlying)
            buffer.append(ASCII.Code.quotationMark.byte.underlying)
            try encodeAttributeValue(ns.uri?.value ?? "", into: &buffer)
            buffer.append(ASCII.Code.quotationMark.byte.underlying)
        }

        for attr in element.attributes {
            buffer.append(ASCII.Code.sp.byte.underlying)
            appendName(attr.name, into: &buffer)
            buffer.append(ASCII.Code.equalsSign.byte.underlying)
            buffer.append(ASCII.Code.quotationMark.byte.underlying)
            try encodeAttributeValue(attr.value, into: &buffer)
            buffer.append(ASCII.Code.quotationMark.byte.underlying)
        }

        if element.content.isEmpty, options.emptyElementForm == .selfClosing {
            buffer.append(ASCII.Code.solidus.byte.underlying)
            buffer.append(ASCII.Code.greaterThanSign.byte.underlying)
            return false
        }
        buffer.append(ASCII.Code.greaterThanSign.byte.underlying)
        return true
    }

    @inlinable
    package func encodeEndTag<Buffer: RangeReplaceableCollection>(
        _ element: W3C.XML.Element,
        into buffer: inout Buffer
    ) where Buffer.Element == UInt8 {
        buffer.append(ASCII.Code.lessThanSign.byte.underlying)
        buffer.append(ASCII.Code.solidus.byte.underlying)
        appendName(element.name, into: &buffer)
        buffer.append(ASCII.Code.greaterThanSign.byte.underlying)
    }

    @inlinable
    package mutating func encodeContent<Buffer: RangeReplaceableCollection>(
        _ content: W3C.XML.Content,
        into buffer: inout Buffer
    ) throws(W3C.XML.Encode.Error) where Buffer.Element == UInt8 {
        switch content {
        case .element(let element):
            try encodeElement(element, into: &buffer)

        case .text(let text):
            try encodeText(text, into: &buffer)

        case .cdata(let text):
            try encodeCDATA(text, into: &buffer)

        case .comment(let text):
            try encodeComment(text, into: &buffer)

        case .instruction(let pi):
            try encodeInstruction(pi, into: &buffer)
        }
    }

    @inlinable
    package mutating func encodeCDATA<Buffer: RangeReplaceableCollection>(
        _ text: String,
        into buffer: inout Buffer
    ) throws(W3C.XML.Encode.Error) where Buffer.Element == UInt8 {
        try Self.validate(cdata: text)
        buffer.append(contentsOf: "<![CDATA[".utf8)
        var last: (UInt8?, UInt8?) = (nil, nil)
        for byte in text.utf8 {
            if byte == ASCII.Code.greaterThanSign.byte.underlying,
                last.0 == ASCII.Code.rightBracket.byte.underlying,
                last.1 == ASCII.Code.rightBracket.byte.underlying
            {
                buffer.append(contentsOf: "]]><![CDATA[".utf8)
            }
            buffer.append(byte)
            last = (last.1, byte)
        }
        buffer.append(contentsOf: "]]>".utf8)
    }

    @inlinable
    package mutating func encodeComment<Buffer: RangeReplaceableCollection>(
        _ text: String,
        into buffer: inout Buffer
    ) throws(W3C.XML.Encode.Error) where Buffer.Element == UInt8 {
        try Self.validate(comment: text)
        buffer.append(contentsOf: "<!--".utf8)
        buffer.append(contentsOf: text.utf8)
        buffer.append(contentsOf: "-->".utf8)
    }

    @inlinable
    package mutating func encodeText<Buffer: RangeReplaceableCollection>(
        _ text: String,
        into buffer: inout Buffer
    ) throws(W3C.XML.Encode.Error) where Buffer.Element == UInt8 {
        try Self.validate(characters: text)
        for byte in text.utf8 {
            switch byte {
            case UInt8.ascii.lessThanSign:
                buffer.append(contentsOf: "&lt;".utf8)

            case UInt8.ascii.ampersand:
                buffer.append(contentsOf: "&amp;".utf8)

            case UInt8.ascii.greaterThanSign:
                buffer.append(contentsOf: "&gt;".utf8)

            case 0x0D:
                buffer.append(contentsOf: "&#13;".utf8)

            case UInt8.ascii.quotationMark where options.escapeQuotesInText:
                buffer.append(contentsOf: "&quot;".utf8)

            case UInt8.ascii.apostrophe where options.escapeQuotesInText:
                buffer.append(contentsOf: "&apos;".utf8)

            default:
                buffer.append(byte)
            }
        }
    }

    @inlinable
    package func encodeAttributeValue<Buffer: RangeReplaceableCollection>(
        _ value: String,
        into buffer: inout Buffer
    ) throws(W3C.XML.Encode.Error) where Buffer.Element == UInt8 {
        try Self.validate(characters: value)
        for byte in value.utf8 {
            switch byte {
            case UInt8.ascii.lessThanSign:
                buffer.append(contentsOf: "&lt;".utf8)

            case UInt8.ascii.ampersand:
                buffer.append(contentsOf: "&amp;".utf8)

            case UInt8.ascii.quotationMark:
                buffer.append(contentsOf: "&quot;".utf8)

            case UInt8.ascii.apostrophe where options.escapeApostrophe:
                buffer.append(contentsOf: "&apos;".utf8)

            case 0x09:
                buffer.append(contentsOf: "&#9;".utf8)

            case 0x0A:
                buffer.append(contentsOf: "&#10;".utf8)

            case 0x0D:
                buffer.append(contentsOf: "&#13;".utf8)

            default:
                buffer.append(byte)
            }
        }
    }

    @inlinable
    package func appendSystemID<Buffer: RangeReplaceableCollection>(
        _ systemID: String,
        into buffer: inout Buffer
    ) where Buffer.Element == UInt8 {
        let isQuoting = systemID.utf8.contains(ASCII.Code.quotationMark.byte.underlying)
        let quote = isQuoting ? ASCII.Code.apostrophe.byte.underlying : ASCII.Code.quotationMark.byte.underlying
        buffer.append(quote)
        buffer.append(contentsOf: systemID.utf8)
        buffer.append(quote)
    }

    @inlinable
    package func appendName<Buffer: RangeReplaceableCollection>(
        _ name: W3C.XML.Name,
        into buffer: inout Buffer
    ) where Buffer.Element == UInt8 {
        if let prefix = name.prefix {
            buffer.append(contentsOf: prefix.utf8)
            buffer.append(ASCII.Code.colon.byte.underlying)
        }
        buffer.append(contentsOf: name.local.utf8)
    }

    @inlinable
    package func appendIndent<Buffer: RangeReplaceableCollection>(
        into buffer: inout Buffer
    ) where Buffer.Element == UInt8 {
        for _ in stride(from: 0, to: depth, by: 1) {
            buffer.append(contentsOf: options.indent.utf8)
        }
    }
}
