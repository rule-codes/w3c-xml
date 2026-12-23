import ASCII
import Byte
import Cursor
import W3C

extension W3C.XML.Parse {

    static func element(
        _ input: inout ArraySlice<Byte>,
        depth: Int
    ) throws(W3C.XML.Parse.Error) -> W3C.XML.Element {
        guard depth > 0 else { throw .depthExceeded(limit: depth) }

        var start = try Start<ArraySlice<Byte>>().parse(&input)
        var content: [W3C.XML.Content] = []
        var parents: [(start: StartTagOutput, content: [W3C.XML.Content])] = []

        while true {
            if !start.isEmpty {
                let isMarkup = input.first == ASCII.Code.lessThanSign.byte
                let second = input.dropFirst().first

                guard isMarkup else {
                    do throws(W3C.XML.Parse.Error) {
                        content.append(.text(try NonEmptyTextContent<ArraySlice<Byte>>().parse(&input)))
                    } catch .expected("text content") {
                        throw .expected("</")
                    }
                    continue
                }

                if second == ASCII.Code.questionMark.byte {
                    content.append(.instruction(try ProcessingInstruction<ArraySlice<Byte>>().parse(&input)))
                    continue
                }

                if second == ASCII.Code.exclamationPoint.byte {
                    let third = input.dropFirst(2).first
                    if third == ASCII.Code.hyphen.byte {
                        content.append(.comment(try Comment<ArraySlice<Byte>>().parse(&input)))
                        continue
                    }
                    if third == ASCII.Code.leftBracket.byte {
                        content.append(.cdata(try CDATASection<ArraySlice<Byte>>().parse(&input)))
                        continue
                    }
                } else if second != ASCII.Code.solidus.byte {
                    guard parents.count + 2 <= depth else { throw .depthExceeded(limit: depth) }
                    parents.append((start, content))
                    start = try Start<ArraySlice<Byte>>().parse(&input)
                    content = []
                    continue
                }

                let end = try End<ArraySlice<Byte>>().parse(&input)
                guard start.name.qualified == end.qualified else {
                    throw .mismatchedTags(open: start.name.qualified, close: end.qualified)
                }
            }

            let element = W3C.XML.Element(
                name: start.name,
                attributes: start.attributes,
                content: content,
                namespaces: start.namespaces
            )
            guard let parent = parents.popLast() else { return element }
            (start, content) = parent
            content.append(.element(element))
        }
    }
}
