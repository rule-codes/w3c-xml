public import Cursor
import Parser
public import W3C

extension W3C.XML.Parse {

    @inlinable
    package static func expectLiteral<Input: Cursor.`Protocol`>(
        _ input: inout Input,
        _ string: StaticString
    ) throws(W3C.XML.Parse.Error)
    where Input.Element == Byte, Input.Failure == Never {
        let bytes = string.withUTF8Buffer { unsafe Swift::Array($0) }
        let expectedString = String(decoding: bytes, as: UTF8.self)

        for expected in bytes {
            guard let actual = input.xmlPeek() else {
                throw .unexpectedEndOfInput(expected: expectedString)
            }
            guard actual.underlying == expected else {
                throw .expected(expectedString)
            }
            _ = input.next()
        }
    }
}

extension W3C.XML.Parse {

    public struct Content<Input: Cursor.`Protocol`>: Parser::Parsing, Sendable
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {

        @usableFromInline
        let depth: Depth

        @inlinable
        public init(depth: Depth) {
            self.depth = depth
        }
    }
}

extension W3C.XML.Parse.Content {

    public typealias Output = [W3C.XML.Content]
    public typealias Failure = W3C.XML.Parse.Error

    @inlinable
    public func parse(_ input: inout Input) throws(Failure) -> Output {
        var content: [W3C.XML.Content] = []

        while let byte = input.xmlPeek() {

            if byte == ASCII.Code.lessThanSign.byte {

                let saved = input.checkpoint
                _ = input.next()

                guard let next = input.xmlPeek() else {
                    input.seek(to: saved)
                    throw .unexpectedEndOfInput(expected: "element or end tag")
                }

                if next == ASCII.Code.solidus.byte {

                    input.seek(to: saved)
                    return content
                } else if next == ASCII.Code.exclamationPoint.byte {

                    input.seek(to: saved)
                    if let item = try parseMarkup(&input) {
                        content.append(item)
                    }
                } else if next == ASCII.Code.questionMark.byte {

                    input.seek(to: saved)
                    let pi = try W3C.XML.Parse.ProcessingInstruction<Input>().parse(&input)
                    content.append(.instruction(pi))
                } else {

                    input.seek(to: saved)
                    let element = try W3C.XML.Parse.Element<Input>(depth: depth.incremented()).parse(&input)
                    content.append(.element(element))
                }
            } else if byte == ASCII.Code.ampersand.byte {

                let resolved = try W3C.XML.Parse.Reference<Input>().parse(&input)
                appendText(&content, resolved)
            } else {

                let text = W3C.XML.Parse.CharData<Input>().parse(&input)
                guard !text.isEmpty else {

                    break
                }
                appendText(&content, text)
            }
        }

        return content
    }

    @inlinable
    package func parseMarkup(_ input: inout Input) throws(Failure) -> W3C.XML.Content? {

        let saved = input.checkpoint

        guard input.xmlPeek() == ASCII.Code.lessThanSign.byte else {
            return nil
        }
        _ = input.next()

        guard input.xmlPeek() == ASCII.Code.exclamationPoint.byte else {
            input.seek(to: saved)
            return nil
        }
        _ = input.next()

        guard let next = input.xmlPeek() else {
            input.seek(to: saved)
            throw .unexpectedEndOfInput(expected: "comment or CDATA")
        }

        if next == ASCII.Code.hyphen.byte {

            input.seek(to: saved)
            let text = try W3C.XML.Parse.Comment<Input>().parse(&input)
            return .comment(text)
        } else if next == ASCII.Code.leftBracket.byte {

            input.seek(to: saved)
            let text = try W3C.XML.Parse.CDATASection<Input>().parse(&input)
            return .cdata(text)
        } else {
            input.seek(to: saved)
            throw .expected("comment or CDATA section")
        }
    }

    @inlinable
    package func appendText(_ content: inout [W3C.XML.Content], _ text: String) {
        if let last = content.last, case .text(let prevText) = last {
            content.removeLast()
            content.append(.text(prevText + text))
        } else {
            content.append(.text(text))
        }
    }
}
