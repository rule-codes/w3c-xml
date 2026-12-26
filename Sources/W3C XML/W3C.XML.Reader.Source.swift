import ASCII
import Byte
import Lexer
import W3C

extension W3C.XML.Reader {

    struct Source {

        private(set) var text: [Byte] = []

        private(set) var head = 0

        private(set) var isFinished = false

        var reason: W3C.XML.Parse.Error.Reason?

        private var encoding: W3C.XML.Encoding?

        private var isOpen = false

        var raw: [Byte] = []

        var followsReturn = false

        private var produced = 0

        private var returns: [Int] = []

        private var mark = Mark()

        private var expanded: Expanded?

        init(encoding: W3C.XML.Encoding?) {
            self.encoding = encoding
        }
    }
}

extension W3C.XML.Reader.Source {

    var end: Int { text.count }

    var isExpanded: Bool { expanded != nil }

    private var isComplete: Bool {
        if isFinished { return true }
        guard raw.count >= 4 else { return false }
        return raw.contains(ASCII.Code.greaterThanSign.byte)
    }

    private var unit: Int {
        switch encoding {
        case .utf16be, .utf16le: 2

        case .utf8, .iso8859_1, .ascii, nil: 1
        }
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

        if self.encoding == nil {
            self.encoding = try W3C.XML.Encoding(of: ArraySlice(raw))
        }
        guard let encoding else { return false }

        let order: [UInt8] =
            switch encoding {
            case .utf8: [0xEF, 0xBB, 0xBF]

            case .utf16be: [0xFE, 0xFF]

            case .utf16le: [0xFF, 0xFE]

            case .iso8859_1, .ascii: []
            }
        if !order.isEmpty, raw.prefix(order.count).map({ $0.bitPattern }) == order {
            raw.removeFirst(order.count)
            mark.offset += order.count
        }
        isOpen = true
        decode(encoding)
        return true
    }

    mutating func append(_ scalar: Unicode.Scalar) {
        let endsReturn = followsReturn && scalar == "\n"
        followsReturn = scalar == "\r"
        if endsReturn {
            endReturn()
        } else if scalar == "\r" {
            text.append(ASCII.Code.lf.byte)
            produced += 1
        } else {
            for byte in scalar.utf8 {
                text.append(Byte(bitPattern: byte))
                produced += 1
            }
        }
    }

    mutating func append(run bytes: ArraySlice<Byte>) {
        text.append(contentsOf: bytes)
        produced += bytes.count
    }

    mutating func endReturn() {
        if mark.written >= produced {
            mark.offset += unit
        } else {
            returns.append(produced - 1)
        }
    }

    mutating func consume(to index: Int) {
        if let expanded {
            if index >= expanded.end {
                for byte in expanded.written {
                    mark.advance(over: byte, unit: unit, returns: returns)
                }
                for byte in text[expanded.end..<index] {
                    mark.advance(over: byte, unit: unit, returns: returns)
                }
                self.expanded = nil
            }
        } else {
            for byte in text[head..<index] {
                mark.advance(over: byte, unit: unit, returns: returns)
            }
        }
        head = index
    }

    mutating func expand(to end: Int, with output: [UInt8], inclusions: [W3C.XML.Entity.Inclusion]) {
        expanded = Expanded(
            end: head + output.count,
            start: head,
            written: Swift::Array(text[head..<end]),
            inclusions: inclusions
        )
        text.replaceSubrange(head..<end, with: output.map { Byte(bitPattern: $0) })
        if output.isEmpty {
            consume(to: head)
        }
    }

    func position(at index: Int) -> Lexer.Position {
        var mark = self.mark
        if let expanded {
            let isWithin = index < expanded.end
            let count = isWithin ? expanded.written(index - expanded.start) : expanded.written.count
            for byte in expanded.written.prefix(count) {
                mark.advance(over: byte, unit: unit, returns: returns)
            }
            if !isWithin {
                for byte in text[expanded.end..<index] {
                    mark.advance(over: byte, unit: unit, returns: returns)
                }
            }
        } else {
            for byte in text[head..<index] {
                mark.advance(over: byte, unit: unit, returns: returns)
            }
        }
        return mark.position
    }

    private mutating func compact() {
        guard head > 4096, head > text.count / 2, expanded == nil else { return }
        text.removeFirst(head)
        head = 0
        returns.removeFirst(mark.returns)
        mark.returns = 0
    }
}
