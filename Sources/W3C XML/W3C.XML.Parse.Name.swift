import ASCII
import Byte
public import Cursor
import Parser
public import W3C

extension W3C.XML.Parse {

    public struct Name<Input: Cursor.`Protocol`>: Parser::Parsing, Sendable
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {

        @inlinable
        public init() {}
    }
}

extension W3C.XML.Parse.Name {

    public typealias Output = W3C.XML.Name
    public typealias Failure = W3C.XML.Parse.Error.Reason

    @inlinable
    public func parse(_ input: inout Input) throws(Failure) -> Output {
        let start = input.checkpoint

        guard let first = input.xmlPeek() else {
            throw .unexpectedEndOfInput(expected: "name")
        }

        var length: Int
        if W3C.XML.isASCIINameStartChar(first) {
            _ = input.next()
            length = 1
        } else {
            let scalar = try consumeUTF8Scalar(&input)
            guard W3C.XML.isNameStartChar(scalar) else {
                input.seek(to: start)
                throw .invalidName
            }
            length = scalar.utf8.count
        }

        while let byte = input.xmlPeek() {
            if W3C.XML.isASCIINameChar(byte) {
                _ = input.next()
                length += 1
            } else if byte.bitPattern >= 0x80 {
                let saved = input.checkpoint
                do throws(Failure) {
                    let scalar = try consumeUTF8Scalar(&input)
                    guard W3C.XML.isNameChar(scalar) else {
                        input.seek(to: saved)
                        break
                    }
                    length += scalar.utf8.count
                } catch {
                    input.seek(to: saved)
                    break
                }
            } else {
                break
            }
        }

        input.seek(to: start)
        return W3C.XML.Name(input.xmlString(ofNext: length))
    }

    @inlinable
    package func consumeUTF8Scalar(
        _ input: inout Input
    ) throws(Failure) -> Unicode.Scalar {
        guard let first = input.xmlPeek() else {
            throw .unexpectedEndOfInput(expected: "character")
        }

        var remaining: Int
        let value: UInt32

        if first.bitPattern < 0x80 {

            _ = try input.xmlTake(expected: "character")
            return Unicode.Scalar(first.bitPattern)
        } else if first.bitPattern & 0xE0 == 0xC0 {

            remaining = 1
            value = UInt32(first.bitPattern & 0x1F)
        } else if first.bitPattern & 0xF0 == 0xE0 {

            remaining = 2
            value = UInt32(first.bitPattern & 0x0F)
        } else if first.bitPattern & 0xF8 == 0xF0 {

            remaining = 3
            value = UInt32(first.bitPattern & 0x07)
        } else {
            throw .invalidName
        }

        let least: UInt32 = remaining == 1 ? 0x80 : remaining == 2 ? 0x800 : 0x10000
        let start = input.checkpoint
        _ = try input.xmlTake(expected: "character")
        var scalarValue = value

        while remaining > 0 {
            guard let cont = input.xmlPeek(), cont.bitPattern & 0xC0 == 0x80 else {
                input.seek(to: start)
                throw .invalidName
            }
            scalarValue = (scalarValue << 6) | UInt32(cont.bitPattern & 0x3F)
            _ = try input.xmlTake(expected: "character")
            remaining -= 1
        }

        guard scalarValue >= least, let scalar = Unicode.Scalar(scalarValue) else {
            input.seek(to: start)
            throw .invalidName
        }

        return scalar
    }
}
