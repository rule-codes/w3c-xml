import Cardinal
public import Cursor
import Parser
public import W3C

extension W3C.XML.Parse {

    @usableFromInline
    struct Start<Input: Cursor.`Protocol`>: Parser::Parsing, Sendable
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {

        let attributes: [String: W3C.XML.Attribute.Declarations]

        init(attributes: [String: W3C.XML.Attribute.Declarations] = [:]) {
            self.attributes = attributes
        }
    }
}

extension W3C.XML.Parse.Start {

    @usableFromInline typealias Output = W3C.XML.Parse.StartTagOutput
    @usableFromInline typealias Failure = W3C.XML.Parse.Error.Reason

    @usableFromInline
    func parse(_ input: inout Input) throws(Failure) -> Output {

        guard input.xmlPeek() == ASCII.Code.lessThanSign.byte else {
            throw .expected("<")
        }
        _ = input.next()

        let name = try W3C.XML.Parse.Name<Input>().parse(&input)

        let declared = attributes.isEmpty ? nil : attributes[name.qualified]
        var output = Output(name: name)

        while true {
            let isSpaced = input.xmlPeek().map(W3C.XML.isWhitespace) == true
            W3C.XML.Parse.Whitespace<Input>().parse(&input)

            guard let byte = input.xmlPeek() else {
                throw .unexpectedEndOfInput(expected: "> or />")
            }

            if byte == ASCII.Code.greaterThanSign.byte || byte == ASCII.Code.solidus.byte {
                _ = input.next()
                if byte == ASCII.Code.solidus.byte {
                    guard input.xmlPeek() == ASCII.Code.greaterThanSign.byte else {
                        throw .expected(">")
                    }
                    _ = input.next()
                    output.isEmpty = true
                }
                if let declared {
                    try output.complete(with: declared.defaults)
                }
                return output
            }

            guard isSpaced else { throw .expected("white space before an attribute") }

            let start = input.checkpoint
            let attribute = try W3C.XML.Parse.Attribute<Input>().parse(&input)
            do throws(Failure) {
                try output.append(declared?.normalized(attribute) ?? attribute)
            } catch {
                input.seek(to: start)
                throw error
            }
        }
    }
}
