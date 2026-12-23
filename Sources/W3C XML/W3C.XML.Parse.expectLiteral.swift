public import Cursor
import Parser
public import W3C

extension W3C.XML.Parse {

    @inlinable
    package static func expectLiteral<Input: Cursor.`Protocol`>(
        _ input: inout Input,
        _ string: StaticString
    ) throws(W3C.XML.Parse.Error.Reason)
    where Input.Element == Byte, Input.Failure == Never {
        let bytes = string.withUTF8Buffer { unsafe Swift::Array($0) }
        let expectedString = String(decoding: bytes, as: UTF8.self)

        for expected in bytes {
            guard let actual = input.xmlPeek() else {
                throw .unexpectedEndOfInput(expected: expectedString)
            }
            guard actual.underlying == expected else {
                throw .expected(expectedString)
            }
            _ = input.next()
        }
    }
}
