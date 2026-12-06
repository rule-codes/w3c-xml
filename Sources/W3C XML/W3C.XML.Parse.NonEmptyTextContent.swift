import Cardinal
public import Cursor
import Machine
import Parser_Machine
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
    @usableFromInline typealias Failure = W3C.XML.Parse.Error

    @usableFromInline
    func parse(_ input: inout Input) throws(Failure) -> String {
        var result: [Byte] = []

        while let byte = input.xmlPeek() {
            if byte == ASCII.Code.lessThanSign.byte {

                break
            } else if byte == ASCII.Code.ampersand.byte {

                let resolved = try W3C.XML.Parse.Reference<Input>().parse(&input)
                result.append(contentsOf: resolved.utf8.map(Byte.init(bitPattern:)))
            } else {

                let text = W3C.XML.Parse.CharData<Input>().parse(&input)
                if text.isEmpty {
                    break
                }
                result.append(contentsOf: text.utf8.map(Byte.init(bitPattern:)))
            }
        }

        guard !result.isEmpty else {
            throw .expected("text content")
        }

        return String(decoding: result, as: UTF8.self)
    }
}
