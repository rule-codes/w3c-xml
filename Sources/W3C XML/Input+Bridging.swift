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
    package mutating func xmlSkipByteOrderMark() -> Bool {
        let saved = checkpoint
        if next()?.bitPattern == 0xEF, next()?.bitPattern == 0xBB, next()?.bitPattern == 0xBF {
            return true
        }
        seek(to: saved)
        return false
    }
}
