import Byte
import Cursor
import Lexer
import W3C

extension W3C.XML.Reader {

    struct Source {

        var text: [Byte] = []

        private var head = 0

        private(set) var isFinished = false

        var reason: W3C.XML.Parse.Error.Reason?

        private var encoding: W3C.XML.Encoding?

        private var isOpen = false

        var raw: [Byte] = []

        var followsReturn = false

        var line: UInt = 1

        private var returns: [UInt] = []

        private var mark = Mark()

        private var expanded: (markup: W3C.XML.Entity.Expanded, start: Int, end: Int)?

        init(encoding: W3C.XML.Encoding?) {
            self.encoding = encoding
        }

        init(_ input: ArraySlice<Byte>, as encoding: W3C.XML.Encoding) {
            self.encoding = encoding
            raw = Swift::Array(input)
            text.reserveCapacity(raw.count)
            isFinished = true
            begin(encoding)
        }
    }
}

extension W3C.XML.Reader.Source {

    var rest: ArraySlice<Byte> { rest(to: text.count) }

    var isExpanded: Bool { expanded != nil }

    var position: Lexer.Position { isExpanded ? position(at: head) : mark.position }

    func rest(to index: Int) -> ArraySlice<Byte> {
        text.slice(from: head, to: index)
    }

    private var isComplete: Bool {
        if isFinished { return true }
        guard raw.count >= 4 else { return false }
        return raw.contains(ASCII.Code.greaterThanSign.byte)
    }

    mutating func append(_ bytes: some Swift::Collection<Byte>) {
        guard !isFinished else { return }
        compact()
        raw.append(contentsOf: bytes)
        if isOpen, let encoding {
            decode(encoding)
        }
    }

    mutating func finish() {
        isFinished = true
        if isOpen, let encoding {
            decode(encoding)
        }
    }

    mutating func open() throws(W3C.XML.Parse.Error.Reason) -> Bool {
        guard !isOpen else { return true }
        guard isComplete else { return false }
        let encoding = if let encoding { encoding } else { try W3C.XML.Encoding(of: ArraySlice(raw)) }
        self.encoding = encoding
        begin(encoding)
        return true
    }

    private mutating func begin(_ encoding: W3C.XML.Encoding) {
        var rest = ArraySlice(raw)
        switch encoding {
        case .utf8:
            rest.xmlSkipByteOrderMark()

        case .utf16be, .utf16le:
            if encoding.unit(of: rest) == 0xFEFF { rest = rest.dropFirst(2) }

        case .iso8859_1, .ascii:
            break
        }
        if rest.count < raw.count {
            mark.skip(raw.dropLast(rest.count))
            raw = Swift::Array(rest)
        }
        isOpen = true
        decode(encoding)
    }

    mutating func endReturn() {
        if mark.line == line {
            mark.endReturn(in: encoding)
        } else {
            returns.append(line)
        }
    }

    mutating func consume(to index: Int) {
        if let end = expanded?.end {
            if index >= end {
                mark = mark(at: index)
                expanded = nil
            }
        } else {
            mark.advance(over: rest(to: index), in: encoding, returns: returns)
        }
        head = index
    }

    mutating func expand(_ written: [Byte], to output: [Byte], inclusions: [W3C.XML.Entity.Inclusion]) {
        let range = rest.prefix(written.count).indices
        text.replaceSubrange(range, with: output)
        let end = rest.prefix(output.count).endIndex
        expanded = (W3C.XML.Entity.Expanded(written: ArraySlice(written), inclusions: inclusions), head, end)
        if output.isEmpty {
            consume(to: head)
        }
    }

    func position(at index: Int) -> Lexer.Position {
        mark(at: index).position
    }

    func position(after read: ArraySlice<Byte>) -> Lexer.Position {
        var mark = mark
        mark.advance(over: read, in: encoding, returns: returns)
        return mark.position
    }

    private func mark(at index: Int) -> Mark {
        var mark = mark
        if let expanded {
            let read = text.slice(from: expanded.start, to: index).count
            let written = index < expanded.end ? expanded.markup.written(before: read) : expanded.markup.written
            mark.advance(over: written, in: encoding, returns: returns)
        } else {
            mark.advance(over: rest(to: index), in: encoding, returns: returns)
        }
        return mark
    }

    private mutating func compact() {
        guard head > 4096, rest.count < head, expanded == nil else { return }
        let left = Swift::Array(rest)
        text.removeAll(keepingCapacity: true)
        text.append(contentsOf: left)
        head = 0
        returns.removeAll { $0 <= mark.line }
        mark.returns = 0
    }
}
