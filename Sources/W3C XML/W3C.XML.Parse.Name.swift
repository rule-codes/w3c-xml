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
            length = UTF8.width(scalar)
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
                    length += UTF8.width(scalar)
                } catch {
                    input.seek(to: saved)
                    break
                }
            } else {
                break
            }
        }

        input.seek(to: start)
        let qualified = String(unsafeUninitializedCapacity: length) { buffer in
            for index in 0..<length {
                unsafe buffer.initializeElement(at: index, to: input.next()?.bitPattern ?? 0)
            }
            return length
        }

        return W3C.XML.Name(qualified)
    }

    @inlinable
    package func consumeUTF8Scalar(
        _ input: inout Input
    ) throws(Failure) -> Unicode.Scalar {
        guard let first = input.xmlPeek() else {
            throw .unexpectedEndOfInput(expected: "character")
        }

        let byteCount: Int
        let value: UInt32

        if first.bitPattern < 0x80 {

            _ = try input.xmlTake(expected: "character")
            return Unicode.Scalar(first.bitPattern)
        } else if first.bitPattern & 0xE0 == 0xC0 {

            byteCount = 2
            value = UInt32(first.bitPattern & 0x1F)
        } else if first.bitPattern & 0xF0 == 0xE0 {

            byteCount = 3
            value = UInt32(first.bitPattern & 0x0F)
        } else if first.bitPattern & 0xF8 == 0xF0 {

            byteCount = 4
            value = UInt32(first.bitPattern & 0x07)
        } else {
            throw .invalidName
        }

        let start = input.checkpoint
        _ = try input.xmlTake(expected: "character")
        var scalarValue = value

        for _ in 1..<byteCount {
            guard let cont = input.xmlPeek(), cont.bitPattern & 0xC0 == 0x80 else {
                input.seek(to: start)
                throw .invalidName
            }
            scalarValue = (scalarValue << 6) | UInt32(cont.bitPattern & 0x3F)
            _ = try input.xmlTake(expected: "character")
        }

        let least: UInt32 = byteCount == 2 ? 0x80 : byteCount == 3 ? 0x800 : 0x10000
        guard scalarValue >= least, let scalar = Unicode.Scalar(scalarValue) else {
            input.seek(to: start)
            throw .invalidName
        }

        return scalar
    }
}
