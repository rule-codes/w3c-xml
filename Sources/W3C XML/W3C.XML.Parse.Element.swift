import ASCII
import Byte
import Cursor
import W3C

extension W3C.XML.Parse {

    static func element(
        _ input: inout ArraySlice<Byte>,
        depth: Int,
        declarations: W3C.XML.Entity.Declarations = W3C.XML.Entity.Declarations(),
        limits: W3C.XML.Entity.Limits = W3C.XML.Entity.Limits(),
        namespaces: W3C.XML.Namespace.Processing = .checked
    ) throws(Fault) -> W3C.XML.Element {
        guard depth > 0 else { throw Fault(reason: .depthExceeded(limit: depth), offset: input.startIndex) }

        var opening = input.startIndex
        let tag = Start<ArraySlice<Byte>>(attributes: declarations.attributes)
        var expandedBytes = declarations.expandedBytes
        var start = try tag.parse(locating: &input)
        try start.count(into: &expandedBytes, limit: limits.expandedBytes, at: opening)
        var bindings = W3C.XML.Namespace.Bindings()
        if namespaces == .checked {
            try enter(start, into: &bindings, at: opening)
        }
        var content: [W3C.XML.Content] = []
        var parents: [(start: StartTagOutput, opening: Int, content: [W3C.XML.Content])] = []

        while true {
            if !start.isEmpty {
                let isMarkup = input.first == ASCII.Code.lessThanSign.byte
                let second = input.dropFirst().first

                guard isMarkup else {
                    do throws(Fault) {
                        content.append(.text(try NonEmptyTextContent<ArraySlice<Byte>>().parse(locating: &input)))
                    } catch {
                        guard error.reason == .expected("text content") else { throw error }
                        throw Fault(reason: .expected("</"), offset: error.offset)
                    }
                    continue
                }

                if second == ASCII.Code.questionMark.byte {
                    content.append(.instruction(try ProcessingInstruction<ArraySlice<Byte>>(namespaces: namespaces).parse(locating: &input)))
                    continue
                }

                if second == ASCII.Code.exclamationPoint.byte {
                    let third = input.dropFirst(2).first
                    if third == ASCII.Code.hyphen.byte {
                        content.append(.comment(try Comment<ArraySlice<Byte>>().parse(locating: &input)))
                        continue
                    }
                    if third == ASCII.Code.leftBracket.byte {
                        content.append(.cdata(try CDATASection<ArraySlice<Byte>>().parse(locating: &input)))
                        continue
                    }
                } else if second != ASCII.Code.solidus.byte {
                    guard parents.count + 2 <= depth else {
                        throw Fault(reason: .depthExceeded(limit: depth), offset: input.startIndex)
                    }
                    parents.append((start, opening, content))
                    opening = input.startIndex
                    start = try tag.parse(locating: &input)
                    try start.count(into: &expandedBytes, limit: limits.expandedBytes, at: opening)
                    if namespaces == .checked {
                        try enter(start, into: &bindings, at: opening)
                    }
                    content = []
                    continue
                }

                let closing = input.startIndex
                let end = try End<ArraySlice<Byte>>().parse(locating: &input)
                guard start.name.qualified == end.qualified else {
                    throw Fault(
                        reason: .mismatchedTags(open: start.name.qualified, close: end.qualified),
                        offset: closing,
                        opening: opening
                    )
                }
            }

            let element = W3C.XML.Element(
                name: start.name,
                attributes: start.attributes,
                content: content,
                namespaces: start.namespaces
            )
            if namespaces == .checked {
                bindings.leave()
            }
            guard let parent = parents.popLast() else { return element }
            (start, opening, content) = parent
            content.append(.element(element))
        }
    }

    private static func enter(
        _ tag: StartTagOutput,
        into bindings: inout W3C.XML.Namespace.Bindings,
        at offset: Int
    ) throws(Fault) {
        do throws(W3C.XML.Parse.Error.Reason) {
            try bindings.enter(tag.name, attributes: tag.attributes, namespaces: tag.namespaces)
        } catch {
            throw Fault(reason: error, offset: offset)
        }
    }
}
