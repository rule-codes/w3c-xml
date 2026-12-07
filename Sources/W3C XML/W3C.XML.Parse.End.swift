import Cardinal
public import Cursor
import Machine
import Parser
import Parser_Machine
public import W3C

extension W3C.XML.Parse {

    /// Parses an end tag, whatever its name, and returns the name.
    @usableFromInline
    struct End<Input: Cursor.`Protocol`>: Parser::Parsing, Sendable
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {

        @usableFromInline
        init() {}
    }
}

extension W3C.XML.Parse.End {

    @usableFromInline typealias Output = W3C.XML.Name
    @usableFromInline typealias Failure = W3C.XML.Parse.Error

    @usableFromInline
    func parse(_ input: inout Input) throws(Failure) -> W3C.XML.Name {

        guard input.xmlPeek() == ASCII.Code.lessThanSign.byte else {
            throw .expected("</")
        }
        _ = input.next()

        guard input.xmlPeek() == ASCII.Code.solidus.byte else {
            throw .expected("</")
        }
        _ = input.next()

        let endName = try W3C.XML.Parse.Name<Input>().parse(&input)

        W3C.XML.Parse.Whitespace<Input>().parse(&input)

        guard input.xmlPeek() == ASCII.Code.greaterThanSign.byte else {
            throw .expected(">")
        }
        _ = input.next()

        return endName
    }
}
