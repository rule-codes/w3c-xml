import Cardinal
public import Cursor
import Machine
import Machine_Parser
import Parser
public import W3C

extension W3C.XML.Parse {

    @usableFromInline
    struct StartTagOutput: Sendable {
        @usableFromInline let name: W3C.XML.Name
        @usableFromInline let attributes: [W3C.XML.Attribute]
        @usableFromInline let namespaces: [W3C.XML.Namespace]
        @usableFromInline let isEmpty: Bool

        @usableFromInline
        init(
            name: W3C.XML.Name,
            attributes: [W3C.XML.Attribute],
            namespaces: [W3C.XML.Namespace],
            isEmpty: Bool
        ) {
            self.name = name
            self.attributes = attributes
            self.namespaces = namespaces
            self.isEmpty = isEmpty
        }
    }

    @usableFromInline
    struct StartTag<Input: Cursor.`Protocol`>: Parser::Parsing,
        Sendable
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {

        @usableFromInline typealias Output = StartTagOutput
        @usableFromInline typealias Failure = W3C.XML.Parse.Error

        @usableFromInline
        init() {}

        @usableFromInline
        func parse(_ input: inout Input) throws(Failure) -> Output {

            guard input.xmlPeek() == ASCII.Code.lessThanSign.byte else {
                throw .expected("<")
            }
            _ = input.next()

            let name = try Name<Input>().parse(&input)

            var attributes: [W3C.XML.Attribute] = []
            var namespaces: [W3C.XML.Namespace] = []
            var seenAttributes: Swift::Set<String> = Swift::Set()

            while true {
                Whitespace<Input>().parse(&input)

                guard let byte = input.xmlPeek() else {
                    throw .unexpectedEndOfInput(expected: "> or />")
                }

                if byte == ASCII.Code.greaterThanSign.byte {
                    _ = input.next()
                    return StartTagOutput(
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
                    return StartTagOutput(
                        name: name,
                        attributes: attributes,
                        namespaces: namespaces,
                        isEmpty: true
                    )
                }

                let attr = try Attribute<Input>().parse(&input)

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
}

extension W3C.XML.Parse {

    @usableFromInline
    struct EndTagAny<Input: Cursor.`Protocol`>: Parser::Parsing,
        Sendable
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {

        @usableFromInline typealias Output = W3C.XML.Name
        @usableFromInline typealias Failure = W3C.XML.Parse.Error

        @usableFromInline
        init() {}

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

            let endName = try Name<Input>().parse(&input)

            Whitespace<Input>().parse(&input)

            guard input.xmlPeek() == ASCII.Code.greaterThanSign.byte else {
                throw .expected(">")
            }
            _ = input.next()

            return endName
        }
    }
}

extension W3C.XML.Parse {

    @usableFromInline
    struct NonEmptyElementParts: Sendable {
        @usableFromInline let start: StartTagOutput
        @usableFromInline let content: [W3C.XML.Content]
        @usableFromInline let endName: W3C.XML.Name

        @usableFromInline
        init(start: StartTagOutput, content: [W3C.XML.Content], endName: W3C.XML.Name) {
            self.start = start
            self.content = content
            self.endName = endName
        }
    }

    static func machineElement<Input: Cursor.`Protocol`>(
        maxDepth: Int = 10000,
        text failure: TextFailure
    ) -> Machine::Machine.Parser.Prepared<Input, W3C.XML.Element, W3C.XML.Parse.Error>
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {
        typealias Builder = Machine::Machine.Parser.Builder<Input, W3C.XML.Parse.Error>
        typealias Expr<T> = Machine::Machine.Parser.Expression<
            Input, W3C.XML.Parse.Error, T
        >
        typealias Ref<T> = Machine::Machine.Parser.Reference<Input, W3C.XML.Parse.Error, T>

        return Machine::Machine.Parser.recursive(
            { (builder: inout Builder, elementRef: Ref<W3C.XML.Element>) -> Expr<W3C.XML.Element> in

                let startTag: Expr<StartTagOutput> = Machine::Machine.Parser.leaf(
                    StartTag<Input>(),
                    in: &builder
                )

                let comment: Expr<W3C.XML.Content> = Machine::Machine.Parser.leaf(
                    Comment<Input>(),
                    in: &builder
                ).map({ W3C.XML.Content.comment($0) }, in: &builder)

                let cdata: Expr<W3C.XML.Content> = Machine::Machine.Parser.leaf(
                    CDATASection<Input>(),
                    in: &builder
                ).map({ W3C.XML.Content.cdata($0) }, in: &builder)

                let pi: Expr<W3C.XML.Content> = Machine::Machine.Parser.leaf(
                    ProcessingInstruction<Input>(),
                    in: &builder
                ).map({ W3C.XML.Content.instruction($0) }, in: &builder)

                let text: Expr<W3C.XML.Content> = Machine::Machine.Parser.leaf(
                    RecordedTextContent<Input>(failure: failure),
                    in: &builder
                ).map({ W3C.XML.Content.text($0) }, in: &builder)

                let elementContent: Expr<W3C.XML.Content> = elementRef.expression(in: &builder)
                    .map({ W3C.XML.Content.element($0) }, in: &builder)

                let contentItem: Expr<W3C.XML.Content> = Machine::Machine.Parser.choice(
                    elementContent,
                    comment,
                    cdata,
                    pi,
                    text,
                    in: &builder
                )

                let content: Expr<[W3C.XML.Content]> = Machine::Machine.Parser.many(
                    contentItem,
                    in: &builder
                )

                let endTagAny: Expr<W3C.XML.Name> = Machine::Machine.Parser.leaf(
                    EndTagAny<Input>(),
                    in: &builder
                )

                let contentAndEndTag: Expr<([W3C.XML.Content], W3C.XML.Name)> = Machine::Machine.Parser.sequence(
                    content,
                    endTagAny,
                    combine: { ($0, $1) },
                    in: &builder
                )

                let emptyElement: Expr<W3C.XML.Element> = startTag.map(
                    throwing: { start throws(W3C.XML.Parse.Error) -> W3C.XML.Element in
                        guard start.isEmpty else {
                            throw .expected("/>")
                        }
                        return W3C.XML.Element(
                            name: start.name,
                            attributes: start.attributes,
                            content: [],
                            namespaces: start.namespaces
                        )
                    },
                    in: &builder
                )

                let openTag: Expr<StartTagOutput> = startTag.map(
                    throwing: { start throws(W3C.XML.Parse.Error) -> StartTagOutput in
                        guard !start.isEmpty else {
                            throw .expected(">")
                        }
                        return start
                    },
                    in: &builder
                )

                let openWithContentEnd: Expr<(StartTagOutput, ([W3C.XML.Content], W3C.XML.Name))> =
                    Machine::Machine.Parser.sequence(
                        openTag,
                        contentAndEndTag,
                        combine: { ($0, $1) },
                        in: &builder
                    )

                let nonEmptyElement: Expr<W3C.XML.Element> = openWithContentEnd.map(
                    throwing: { parts throws(W3C.XML.Parse.Error) -> W3C.XML.Element in
                        let (start, contentAndEnd) = parts
                        let (contents, endName) = contentAndEnd

                        guard start.name.qualified == endName.qualified else {
                            throw .mismatchedTags(
                                open: start.name.qualified,
                                close: endName.qualified
                            )
                        }

                        let merged = mergeTextNodes(contents)

                        return W3C.XML.Element(
                            name: start.name,
                            attributes: start.attributes,
                            content: merged,
                            namespaces: start.namespaces
                        )
                    },
                    in: &builder
                )

                return Machine::Machine.Parser.choice(
                    emptyElement,
                    nonEmptyElement,
                    in: &builder
                )
            }
        )
        .limited(depth: Cardinal(UInt(clamping: maxDepth))) { _ in
            W3C.XML.Parse.Error.depthExceeded(limit: maxDepth)
        }
    }

    @usableFromInline
    static func mergeTextNodes(_ content: [W3C.XML.Content]) -> [W3C.XML.Content] {
        var result: [W3C.XML.Content] = []
        for item in content {
            if case .text(let text) = item, case .text(let prev) = result.last {
                result.removeLast()
                result.append(.text(prev + text))
            } else {
                result.append(item)
            }
        }
        return result
    }
}

extension W3C.XML.Parse {

    @usableFromInline
    struct NonEmptyTextContent<Input: Cursor.`Protocol`>: Parser::Parsing, Sendable
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {

        @usableFromInline typealias Output = String
        @usableFromInline typealias Failure = W3C.XML.Parse.Error

        @usableFromInline
        init() {}

        @usableFromInline
        func parse(_ input: inout Input) throws(Failure) -> String {
            var result: [Byte] = []

            while let byte = input.xmlPeek() {
                if byte == ASCII.Code.lessThanSign.byte {

                    break
                } else if byte == ASCII.Code.ampersand.byte {

                    let resolved = try Reference<Input>().parse(&input)
                    result.append(contentsOf: resolved.utf8.map(Byte.init(bitPattern:)))
                } else {

                    let text = CharData<Input>().parse(&input)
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
}

extension W3C.XML.Parse {

    /// The first error of malformed text content, such as an undeclared entity reference.
    ///
    /// The machine's content loop backtracks over an item that fails, and so does each enclosing
    /// element, so the machine reports the end tag it then misses. Text that fails for any reason
    /// but being absent leaves the document unparseable, so its error is the one to report.
    @usableFromInline
    final class TextFailure {
        @usableFromInline var error: W3C.XML.Parse.Error?

        @usableFromInline
        init() {}
    }

    @usableFromInline
    struct RecordedTextContent<Input: Cursor.`Protocol`>: Parser::Parsing
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {

        @usableFromInline typealias Output = String
        @usableFromInline typealias Failure = W3C.XML.Parse.Error

        @usableFromInline let failure: TextFailure

        @usableFromInline
        init(failure: TextFailure) {
            self.failure = failure
        }

        @usableFromInline
        func parse(_ input: inout Input) throws(Failure) -> String {
            do throws(Failure) {
                return try NonEmptyTextContent<Input>().parse(&input)
            } catch .expected("text content") {
                throw .expected("text content")
            } catch {
                if failure.error == nil { failure.error = error }
                throw error
            }
        }
    }

    /// Parses one element with the machine, reporting malformed text content by its own error.
    static func element(
        _ input: inout ArraySlice<Byte>,
        maxDepth: Int
    ) throws(W3C.XML.Parse.Error) -> W3C.XML.Element {
        let failure = TextFailure()
        let parser =
            machineElement(maxDepth: maxDepth, text: failure)
            as Machine::Machine.Parser.Prepared<ArraySlice<Byte>, W3C.XML.Element, W3C.XML.Parse.Error>
        do throws(W3C.XML.Parse.Error) {
            return try parser.parse(&input)
        } catch {
            throw failure.error ?? error
        }
    }
}
