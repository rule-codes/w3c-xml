import ASCII
import Byte
import Cursor
import W3C

extension W3C.XML.Reader {

    struct Scan {

        private var scanned = 0

        private var quote: Byte?

        private var section: Section?

        private var inSubset = false

        init() {}
    }
}

extension W3C.XML.Reader.Scan {

    mutating func token(_ kind: Kind, in rest: ArraySlice<Byte>) -> Token? {
        switch kind {
        case .text: text(in: rest)

        case .tag: tag(in: rest)

        case .comment: terminated(.comment, after: 4, in: rest)

        case .cdata: terminated(.cdata, after: 9, in: rest)

        case .instruction: terminated(.instruction, after: 2, in: rest)

        case .doctype: doctype(in: rest)

        case .markup: Token(end: rest.endIndex, lookahead: rest.endIndex)
        }
    }

    private mutating func text(in rest: ArraySlice<Byte>) -> Token? {
        var unseen = rest.dropFirst(scanned)
        var end = unseen.startIndex
        while let byte = unseen.popFirst() {
            if byte == ASCII.Code.lessThanSign.byte { return Token(end: end, lookahead: unseen.startIndex) }
            end = unseen.startIndex
        }
        scanned = rest.count
        return nil
    }

    private mutating func terminated(
        _ section: Section,
        after opening: Int,
        in rest: ArraySlice<Byte>
    ) -> Token? {
        let terminator = section.terminator
        let first = terminator.utf8.first
        var unseen = rest.dropFirst(Swift::max(scanned, opening))
        while unseen.count >= terminator.utf8.count {
            if unseen.xmlMatch(terminator) { return Token(end: unseen.startIndex, lookahead: unseen.startIndex) }
            unseen = unseen.dropFirst().drop { $0.bitPattern != first }
        }
        scanned = rest.dropLast(unseen.count).count
        return nil
    }

    private mutating func tag(in rest: ArraySlice<Byte>) -> Token? {
        var unseen = rest.dropFirst(Swift::max(scanned, 1))
        while let byte = unseen.popFirst() {
            if byte == ASCII.Code.lessThanSign.byte || quote == nil && byte == ASCII.Code.greaterThanSign.byte {
                return Token(end: unseen.startIndex, lookahead: unseen.startIndex)
            }
            if byte == quote {
                quote = nil
            } else if quote == nil, W3C.XML.Entity.Declarations.isQuote(byte) {
                quote = byte
            }
        }
        scanned = rest.count
        return nil
    }

    private mutating func doctype(in rest: ArraySlice<Byte>) -> Token? {
        var unseen = rest.dropFirst(Swift::max(scanned, 2))
        while let byte = unseen.first {
            if let terminator = section?.terminator {
                guard unseen.count >= terminator.utf8.count else { break }
                if unseen.xmlMatch(terminator) {
                    section = nil
                } else {
                    unseen = unseen.dropFirst()
                }
                continue
            }
            if quote != nil {
                if byte == quote { quote = nil }
            } else if W3C.XML.Entity.Declarations.isQuote(byte) {
                quote = byte
            } else if inSubset, byte == ASCII.Code.lessThanSign.byte {
                guard unseen.count >= 4 else { break }
                if unseen.xmlMatch("<!--") {
                    section = .comment
                    continue
                }
                if unseen.xmlMatch("<?") {
                    section = .instruction
                    continue
                }
            } else if byte == ASCII.Code.leftBracket.byte {
                inSubset = true
            } else if byte == ASCII.Code.rightBracket.byte {
                inSubset = false
            } else if !inSubset, byte == ASCII.Code.greaterThanSign.byte {
                unseen = unseen.dropFirst()
                return Token(end: unseen.startIndex, lookahead: unseen.startIndex)
            }
            unseen = unseen.dropFirst()
        }
        scanned = rest.dropLast(unseen.count).count
        return nil
    }
}
