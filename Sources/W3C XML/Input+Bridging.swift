import Byte
public import Cursor
public import W3C

extension Cursor.`Protocol` where Element: Copyable & Escapable, Failure == Never {
    @inlinable
    package mutating func xmlPeek() -> Element? {
        let saved = checkpoint
        let element = next()
        seek(to: saved)
        return element
    }

    @inlinable
    package mutating func xmlTake(expected: String) throws(W3C.XML.Parse.Error.Reason) -> Element {
        guard let element = next() else {
            throw .unexpectedEndOfInput(expected: expected)
        }
        return element
    }
}

extension Cursor.`Protocol` where Element == Byte, Failure == Never {
    @inlinable
    package mutating func xmlMatch(_ literal: String) -> Bool {
        let saved = checkpoint
        for expected in literal.utf8 {
            guard next()?.bitPattern == expected else {
                seek(to: saved)
                return false
            }
        }
        return true
    }

    @inlinable
    package mutating func xmlString(ofNext count: Int) -> String {
        String(unsafeUninitializedCapacity: count) { buffer in
            var written = 0
            while written < buffer.count, written < count, let byte = next() {
                unsafe buffer.initializeElement(at: written, to: byte.bitPattern)
                written += 1
            }
            return written
        }
    }

    @inlinable
    package mutating func xmlSkipByteOrderMark() {
        let saved = checkpoint
        if next()?.bitPattern == 0xEF, next()?.bitPattern == 0xBB, next()?.bitPattern == 0xBF { return }
        seek(to: saved)
    }
}

extension ArraySlice<Byte> {

    func before(_ index: Int) -> Self {
        prefix((startIndex..<Swift::max(index, startIndex)).count)
    }
}

extension [Byte] {

    func slice(from start: Int, to end: Int) -> ArraySlice<Byte> {
        let end = Swift::min(Swift::max(end, 0), count)
        return self[Swift::min(Swift::max(start, 0), end)..<end]
    }
}
