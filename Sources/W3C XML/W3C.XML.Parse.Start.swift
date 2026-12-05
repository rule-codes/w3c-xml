import Cardinal
public import Cursor
import Machine
import Machine_Parser
import Parser
public import W3C

extension W3C.XML.Parse {

    /// Parses a start tag or an empty-element tag: its name, attributes and namespace declarations.
    @usableFromInline
    struct Start<Input: Cursor.`Protocol`>: Parser::Parsing, Sendable
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {

        @usableFromInline
        init() {}
    }
}

extension W3C.XML.Parse.Start {

    @usableFromInline typealias Output = W3C.XML.Parse.StartTagOutput
    @usableFromInline typealias Failure = W3C.XML.Parse.Error

    @usableFromInline
    func parse(_ input: inout Input) throws(Failure) -> Output {

        guard input.xmlPeek() == ASCII.Code.lessThanSign.byte else {
            throw .expected("<")
        }
        _ = input.next()

        let name = try W3C.XML.Parse.Name<Input>().parse(&input)

        var attributes: [W3C.XML.Attribute] = []
        var namespaces: [W3C.XML.Namespace] = []
        var seenAttributes: Swift::Set<String> = Swift::Set()

        while true {
            W3C.XML.Parse.Whitespace<Input>().parse(&input)

            guard let byte = input.xmlPeek() else {
                throw .unexpectedEndOfInput(expected: "> or />")
            }

            if byte == ASCII.Code.greaterThanSign.byte {
                _ = input.next()
                return W3C.XML.Parse.StartTagOutput(
                    name: name,
                    attributes: attributes,
                    namespaces: namespaces,
                    isEmpty: false
                )
            }

            if byte == ASCII.Code.solidus.byte {
                _ = input.next()
                guard input.xmlPeek() == ASCII.Code.greaterThanSign.byte else {
                    throw .expected(">")
                }
                _ = input.next()
                return W3C.XML.Parse.StartTagOutput(
                    name: name,
                    attributes: attributes,
                    namespaces: namespaces,
                    isEmpty: true
                )
            }

            let attr = try W3C.XML.Parse.Attribute<Input>().parse(&input)

            if attr.name.qualified == "xmlns" {
                namespaces.append(W3C.XML.Namespace(prefix: nil, uri: attr.value))
            } else if attr.name.prefix == "xmlns" {
                namespaces.append(W3C.XML.Namespace(prefix: attr.name.local, uri: attr.value))
            } else {

                guard !seenAttributes.contains(attr.name.qualified) else {
                    throw .duplicateAttribute(name: attr.name.qualified)
                }
                seenAttributes.insert(attr.name.qualified)
                attributes.append(attr)
            }
        }
    }
}
