public import Cursor
import Parser
public import W3C

extension W3C.XML.Parse {

    public struct Element<Input: Cursor.`Protocol`>: Parser::Parsing, Sendable
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {

        @usableFromInline
        let depth: Depth

        @inlinable
        public init(depth: Depth = Depth()) {
            self.depth = depth
        }
    }
}

extension W3C.XML.Parse.Element {

    public typealias Output = W3C.XML.Element
    public typealias Failure = W3C.XML.Parse.Error

    @inlinable
    public func parse(_ input: inout Input) throws(Failure) -> Output {

        guard !depth.isExceeded else {
            throw .depthExceeded(limit: depth.limit)
        }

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
                break
            }

            if byte == ASCII.Code.solidus.byte {
                _ = input.next()
                guard input.xmlPeek() == ASCII.Code.greaterThanSign.byte else {
                    throw .expected(">")
                }
                _ = input.next()

                return W3C.XML.Element(
                    name: name,
                    attributes: attributes,
                    content: [],
                    namespaces: namespaces
                )
            }

            let attr = try W3C.XML.Parse.Attribute<Input>().parse(&input)

            if attr.name.qualified == "xmlns" {
                guard let namespace = W3C.XML.Namespace.declared(prefix: nil, value: attr.value) else {
                    throw .invalidNamespaceName(attr.value)
                }
                namespaces.append(namespace)
            } else if attr.name.prefix == "xmlns" {
                guard let namespace = W3C.XML.Namespace.declared(prefix: attr.name.local, value: attr.value) else {
                    throw .invalidNamespaceName(attr.value)
                }
                namespaces.append(namespace)
            } else {

                guard !seenAttributes.contains(attr.name.qualified) else {
                    throw .duplicateAttribute(name: attr.name.qualified)
                }
                seenAttributes.insert(attr.name.qualified)
                attributes.append(attr)
            }
        }

        let content = try W3C.XML.Parse.Content<Input>(depth: depth).parse(&input)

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

        guard name.qualified == endName.qualified else {
            throw .mismatchedTags(open: name.qualified, close: endName.qualified)
        }

        return W3C.XML.Element(
            name: name,
            attributes: attributes,
            content: content,
            namespaces: namespaces
        )
    }
}
