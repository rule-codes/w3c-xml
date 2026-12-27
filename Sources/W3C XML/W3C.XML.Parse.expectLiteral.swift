public import Cursor
import Parser
public import W3C

extension W3C.XML.Parse {

    @inlinable
    package static func expectLiteral<Input: Cursor.`Protocol`>(
        _ input: inout Input,
        _ literal: String
    ) throws(W3C.XML.Parse.Error.Reason)
    where Input.Element == Byte, Input.Failure == Never {
        for expected in literal.utf8 {
            guard let actual = input.xmlPeek() else {
                throw .unexpectedEndOfInput(expected: literal)
            }
            guard actual.bitPattern == expected else {
                throw .expected(literal)
            }
            _ = input.next()
        }
    }
}
