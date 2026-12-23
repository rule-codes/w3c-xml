import Cardinal
public import Cursor
import Parser
public import W3C

extension W3C.XML.Parse {

    @usableFromInline
    struct NonEmptyTextContent<Input: Cursor.`Protocol`>: Parser::Parsing, Sendable
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {

        @usableFromInline
        init() {}
    }
}

extension W3C.XML.Parse.NonEmptyTextContent {

    @usableFromInline typealias Output = String
    @usableFromInline typealias Failure = W3C.XML.Parse.Error.Reason

    @usableFromInline
    func parse(_ input: inout Input) throws(Failure) -> String {
        var result = ""

        while let byte = input.xmlPeek() {
            if byte == ASCII.Code.lessThanSign.byte {

                break
            } else if byte == ASCII.Code.ampersand.byte {

                let resolved = try W3C.XML.Parse.Reference<Input>().parse(&input)
                result += resolved
            } else {

                let text = W3C.XML.Parse.CharData<Input>().parse(&input)
                if text.isEmpty {
                    break
                }
                result += text
            }
        }

        guard !result.isEmpty else {
            throw .expected("text content")
        }

        return result
    }
}
