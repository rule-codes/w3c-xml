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
        precondition(string.hasPointerRepresentation)

        for offset in 0..<string.utf8CodeUnitCount {
            guard let actual = input.xmlPeek() else {
                throw .unexpectedEndOfInput(expected: "\(string)")
            }
            guard unsafe actual.underlying == string.utf8Start[offset] else {
                throw .expected("\(string)")
            }
            _ = input.next()
        }
    }
}
