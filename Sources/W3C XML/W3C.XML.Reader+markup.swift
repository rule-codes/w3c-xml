import ASCII
import Byte
import Cursor
import Parser
import W3C

extension W3C.XML.Reader {

    mutating func prologue(_ kind: Scan.Kind, _ token: Scan.Token) throws(W3C.XML.Parse.Error) -> W3C.XML.Event {
        let start = source.head
        var input = source.text[start..<token.lookahead]

        switch kind {
        case .instruction:
            guard W3C.XML.Declaration.opens(input) else { return try instruction(&input, from: start) }
            guard isAtStart else { throw error(.whitespaceBeforeDeclaration, at: start) }
            let declaration: W3C.XML.Declaration
            do throws(W3C.XML.Parse.Fault) {
                declaration = try W3C.XML.Parse.XMLDeclaration<ArraySlice<Byte>>().parse(locating: &input)
            } catch {
                throw self.error(error)
            }
            self.declaration = declaration
            return emit(.declaration(declaration), from: start, to: input.startIndex)

        case .comment:
            return try comment(&input, from: start)

        case .doctype:
            return try doctype(&input, from: start)

        case .cdata, .markup:
            throw error(.expected("comment or DOCTYPE"), at: start)

        case .tag, .text:
            phase = .content
            return try element(&input, from: start)
        }
    }

    mutating func content(_ kind: Scan.Kind, _ token: Scan.Token) throws(W3C.XML.Parse.Error) -> W3C.XML.Event {
        let start = source.head
        var input = source.text[start..<token.lookahead]

        switch kind {
        case .instruction:
            return try instruction(&input, from: start)

        case .comment:
            return try comment(&input, from: start)

        case .cdata:
            let text: String
            do throws(W3C.XML.Parse.Fault) {
                text = try W3C.XML.Parse.CDATASection<ArraySlice<Byte>>().parse(locating: &input)
            } catch {
                throw self.error(error)
            }
            return emit(.cdata(text), from: start, to: input.startIndex)

        case .tag, .text, .doctype, .markup:
            guard kind == .tag, input.dropFirst().first != ASCII.Code.solidus.byte else {
                return try end(&input, from: start)
            }
            return try element(&input, from: start)
        }
    }

    mutating func epilogue(_ kind: Scan.Kind, _ token: Scan.Token) throws(W3C.XML.Parse.Error) -> W3C.XML.Event {
        let start = source.head
        var input = source.text[start..<token.lookahead]

        switch kind {
        case .instruction:
            return try instruction(&input, from: start)

        case .comment, .cdata, .doctype, .markup:
            return try comment(&input, from: start)

        case .tag, .text:
            throw error(.multipleRootElements, at: start)
        }
    }

    mutating func text(_ token: Scan.Token) throws(W3C.XML.Parse.Error) -> W3C.XML.Event {
        let start = source.head
        var input = source.text[start..<token.lookahead]
        let text: String
        do throws(W3C.XML.Parse.Fault) {
            text = try W3C.XML.Parse.NonEmptyTextContent<ArraySlice<Byte>>().parse(locating: &input)
        } catch {
            guard error.reason == .expected("text content") else { throw self.error(error) }
            throw self.error(.expected("</"), at: error.offset)
        }
        return emit(.text(text), from: start, to: input.startIndex)
    }

    mutating func close() {
        _ = open.popLast()
        if namespaces == .checked {
            bindings.leave()
        }
        if open.isEmpty {
            phase = .epilogue
        }
    }

    private mutating func emit(_ event: W3C.XML.Event, from start: Int, to end: Int) -> W3C.XML.Event {
        occurred(at: start)
        isAtStart = false
        consume(to: end)
        return event
    }

    private mutating func instruction(
        _ input: inout ArraySlice<Byte>,
        from start: Int
    ) throws(W3C.XML.Parse.Error) -> W3C.XML.Event {
        let instruction: W3C.XML.Instruction
        do throws(W3C.XML.Parse.Fault) {
            instruction = try W3C.XML.Parse.ProcessingInstruction<ArraySlice<Byte>>(namespaces: namespaces).parse(locating: &input)
        } catch {
            throw self.error(error)
        }
        return emit(.instruction(instruction), from: start, to: input.startIndex)
    }

    private mutating func comment(
        _ input: inout ArraySlice<Byte>,
        from start: Int
    ) throws(W3C.XML.Parse.Error) -> W3C.XML.Event {
        let comment: String
        do throws(W3C.XML.Parse.Fault) {
            comment = try W3C.XML.Parse.Comment<ArraySlice<Byte>>().parse(locating: &input)
        } catch {
            throw self.error(error)
        }
        return emit(.comment(comment), from: start, to: input.startIndex)
    }

    private mutating func doctype(
        _ input: inout ArraySlice<Byte>,
        from start: Int
    ) throws(W3C.XML.Parse.Error) -> W3C.XML.Event {
        guard !hasDoctype else { throw error(.expected("one DOCTYPE"), at: start) }
        var subset: (start: ArraySlice<Byte>.Checkpoint, end: ArraySlice<Byte>.Checkpoint)?
        let doctype: W3C.XML.Doctype
        do throws(W3C.XML.Parse.Error.Reason) {
            doctype = try W3C.XML.Parse.Doctype<ArraySlice<Byte>>().parse(&input, subset: &subset)
        } catch {
            throw self.error(error, at: input.startIndex)
        }
        hasDoctype = true
        if let subset {
            var written = source.text[start..<input.startIndex]
            written.seek(to: subset.end)
            let end = written.startIndex
            written.seek(to: subset.start)
            try declare(written[..<end])
        }
        return emit(.doctype(doctype), from: start, to: input.startIndex)
    }

    private mutating func declare(_ subset: ArraySlice<Byte>) throws(W3C.XML.Parse.Error) {
        let levels = Int(clamping: depth)
        do throws(W3C.XML.Parse.Fault) {
            try declarations.read(
                ArraySlice(subset.map { $0.bitPattern }),
                isStandalone: declaration?.standalone == true,
                limits: limits,
                depth: levels
            )
        } catch {
            throw self.error(error.reason, at: subset.startIndex + error.offset)
        }
        guard !declarations.isEmpty else { return }
        expansion = W3C.XML.Entity.Expansion(declarations: declarations, limits: limits, depth: levels)
    }

    private mutating func element(
        _ input: inout ArraySlice<Byte>,
        from start: Int
    ) throws(W3C.XML.Parse.Error) -> W3C.XML.Event {
        let levels = Int(clamping: depth)
        guard open.count < levels else { throw error(.depthExceeded(limit: levels), at: start) }

        var tag: W3C.XML.Parse.StartTagOutput
        do throws(W3C.XML.Parse.Fault) {
            tag = try W3C.XML.Parse.Start<ArraySlice<Byte>>(attributes: declarations.attributes).parse(locating: &input)
            let expandedBytes = expansion?.expandedBytes ?? declarations.expandedBytes
            var total = expandedBytes + defaultedBytes
            try tag.count(into: &total, limit: limits.expandedBytes, at: start)
            defaultedBytes = total - expandedBytes
        } catch {
            throw self.error(error)
        }

        if namespaces == .checked {
            do throws(W3C.XML.Parse.Error.Reason) {
                try bindings.enter(tag.name, attributes: tag.attributes, namespaces: tag.namespaces)
            } catch {
                throw self.error(error, at: start)
            }
        }

        let event = emit(
            .start(name: tag.name, attributes: tag.attributes, namespaces: tag.namespaces),
            from: start,
            to: input.startIndex
        )
        open.append((tag.name, position))
        if tag.isEmpty {
            closing = tag.name
        }
        return event
    }

    private mutating func end(
        _ input: inout ArraySlice<Byte>,
        from start: Int
    ) throws(W3C.XML.Parse.Error) -> W3C.XML.Event {
        let name: W3C.XML.Name
        do throws(W3C.XML.Parse.Fault) {
            name = try W3C.XML.Parse.End<ArraySlice<Byte>>().parse(locating: &input)
        } catch {
            throw self.error(error)
        }
        if let current = open.last, current.name.qualified != name.qualified {
            throw W3C.XML.Parse.Error(
                reason: .mismatchedTags(open: current.name.qualified, close: name.qualified),
                position: source.position(at: start),
                opening: current.position
            )
        }
        let event = emit(.end(name: name), from: start, to: input.startIndex)
        close()
        return event
    }
}
