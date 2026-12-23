import Cardinal
public import Cursor
import Parser
public import W3C

extension W3C.XML.Parse {

    @usableFromInline
    struct Start<Input: Cursor.`Protocol`>: Parser::Parsing, Sendable
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {

        @usableFromInline
        init() {}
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

        var attributes: [W3C.XML.Attribute] = []
        var namespaces: [W3C.XML.Namespace] = []
        var seenAttributes: Swift::Set<String>?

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

            let start = input.checkpoint
            let attr = try W3C.XML.Parse.Attribute<Input>().parse(&input)

            if attr.name.qualified == "xmlns" {
                guard let namespace = W3C.XML.Namespace.declared(prefix: nil, value: attr.value) else {
                    input.seek(to: start)
                    throw .invalidNamespaceName(attr.value)
                }
                namespaces.append(namespace)
            } else if attr.name.prefix == "xmlns" {
                guard let namespace = W3C.XML.Namespace.declared(prefix: attr.name.local, value: attr.value) else {
                    input.seek(to: start)
                    throw .invalidNamespaceName(attr.value)
                }
                namespaces.append(namespace)
            } else {

                let isDuplicate =
                    seenAttributes?.contains(attr.name.qualified)
                    ?? attributes.contains { $0.name.qualified == attr.name.qualified }
                guard !isDuplicate else {
                    input.seek(to: start)
                    throw .duplicateAttribute(name: attr.name.qualified)
                }
                seenAttributes?.insert(attr.name.qualified)
                if seenAttributes == nil, attributes.count == 8 {
                    seenAttributes = Swift::Set(attributes.map(\.name.qualified))
                    seenAttributes?.insert(attr.name.qualified)
                }
                attributes.append(attr)
            }
        }
    }
}
