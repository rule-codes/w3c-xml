import Cardinal
import Cursor
import Machine
import Machine_Parser
import Parser
public import W3C

extension W3C.XML.Parse {

    static func machineElement<Input: Cursor.`Protocol`>(
        maxDepth: Int = 10000,
        text failure: TextFailure
    ) -> Machine::Machine.Parser.Prepared<Input, W3C.XML.Element, W3C.XML.Parse.Error>
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {
        typealias Expr<T> = Machine::Machine.Parser.Expression<
            Input, W3C.XML.Parse.Error, T
        >
        typealias Ref<T> = Machine::Machine.Parser.Reference<Input, W3C.XML.Parse.Error, T>

        return Machine::Machine.Parser.recursive(
            {
                (
                    builder: inout Machine::Machine.Parser.Builder<Input, W3C.XML.Parse.Error>,
                    elementRef: Ref<W3C.XML.Element>
                ) -> Expr<W3C.XML.Element> in

                let startTag: Expr<StartTagOutput> = Machine::Machine.Parser.leaf(
                    Start<Input>(),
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
                    End<Input>(),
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
