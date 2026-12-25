import ASCII
import Byte
import W3C

extension W3C.XML.Reader {

    struct Scan {

        private var scanned = 0

        private var until: [Byte] = []

        private var inSubset = false
    }
}

extension W3C.XML.Reader.Scan {

    mutating func token(_ kind: Kind, in text: [Byte], from head: Int) -> Token? {
        switch kind {
        case .text:
            guard let index = first(ASCII.Code.lessThanSign.byte, in: text, from: head) else { return nil }
            return Token(end: index, lookahead: index + 1)

        case .tag:
            return tag(in: text, from: head)

        case .comment:
            return terminated([Byte](utf8: "-->"), after: 4, in: text, from: head)

        case .cdata:
            return terminated([Byte](utf8: "]]>"), after: 9, in: text, from: head)

        case .instruction:
            return terminated([Byte](utf8: "?>"), after: 2, in: text, from: head)

        case .doctype:
            return doctype(in: text, from: head)

        case .markup:
            return Token(end: text.count, lookahead: text.count)
        }
    }

    private mutating func first(_ byte: Byte, in text: [Byte], from head: Int) -> Int? {
        var index = head + scanned
        while index < text.count {
            if text[index] == byte { return index }
            index += 1
        }
        scanned = index - head
        return nil
    }

    private mutating func terminated(
        _ terminator: [Byte],
        after opening: Int,
        in text: [Byte],
        from head: Int
    ) -> Token? {
        var index = head + Swift::max(scanned, opening)
        while index + terminator.count <= text.count {
            if Self.matches(terminator, in: text, at: index) {
                return Token(end: index + terminator.count, lookahead: index + terminator.count)
            }
            index += 1
        }
        scanned = index - head
        return nil
    }

    private mutating func tag(in text: [Byte], from head: Int) -> Token? {
        var index = head + Swift::max(scanned, 1)
        while index < text.count {
            let byte = text[index]
            if byte == ASCII.Code.lessThanSign.byte || until.isEmpty && byte == ASCII.Code.greaterThanSign.byte {
                return Token(end: index + 1, lookahead: index + 1)
            }
            if until.first == byte {
                until = []
            } else if until.isEmpty, byte == ASCII.Code.quotationMark.byte || byte == ASCII.Code.apostrophe.byte {
                until = [byte]
            }
            index += 1
        }
        scanned = index - head
        return nil
    }

    private mutating func doctype(in text: [Byte], from head: Int) -> Token? {
        var index = head + Swift::max(scanned, 2)
        while index < text.count {
            let byte = text[index]
            if !until.isEmpty {
                guard index + until.count <= text.count else { break }
                if Self.matches(until, in: text, at: index) {
                    index += until.count
                    until = []
                } else {
                    index += 1
                }
                continue
            }
            if byte == ASCII.Code.quotationMark.byte || byte == ASCII.Code.apostrophe.byte {
                until = [byte]
            } else if inSubset, byte == ASCII.Code.lessThanSign.byte {
                guard index + 4 <= text.count else { break }
                if Self.matches([Byte](utf8: "<!--"), in: text, at: index) {
                    until = [Byte](utf8: "-->")
                    index += 4
                    continue
                }
                if Self.matches([Byte](utf8: "<?"), in: text, at: index) {
                    until = [Byte](utf8: "?>")
                    index += 2
                    continue
                }
            } else if byte == ASCII.Code.leftBracket.byte {
                inSubset = true
            } else if byte == ASCII.Code.rightBracket.byte {
                inSubset = false
            } else if !inSubset, byte == ASCII.Code.greaterThanSign.byte {
                return Token(end: index + 1, lookahead: index + 1)
            }
            index += 1
        }
        scanned = index - head
        return nil
    }

    private static func matches(_ literal: [Byte], in text: [Byte], at index: Int) -> Bool {
        text[index..<(index + literal.count)].elementsEqual(literal)
    }
}
