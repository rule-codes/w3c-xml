public import Cursor
import Parser
public import W3C

extension W3C.XML.Parse {

    public struct CharData<Input: Cursor.`Protocol`>: Parser::Parsing, Sendable
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {

        @inlinable
        public init() {}
    }
}

extension W3C.XML.Parse.CharData {

    public typealias Output = String
    public typealias Failure = Never

    @inlinable
    public func parse(_ input: inout Input) -> Output {
        var text = W3C.XML.Parse.TextBuffer()

        while let byte = input.xmlPeek() {

            if byte == ASCII.Code.lessThanSign.byte || byte == ASCII.Code.ampersand.byte {
                break
            }

            if byte == ASCII.Code.rightBracket.byte {

                let saved = input.checkpoint
                _ = input.next()
                if input.xmlPeek() == ASCII.Code.rightBracket.byte {
                    _ = input.next()
                    if input.xmlPeek() == ASCII.Code.greaterThanSign.byte {

                        input.seek(to: saved)
                        break
                    }

                    text.append(ASCII.Code.rightBracket.byte)
                    text.append(ASCII.Code.rightBracket.byte)
                    continue
                }

                text.append(ASCII.Code.rightBracket.byte)
                continue
            }
            text.append(byte)
            _ = input.next()
        }

        return text.finish()
    }
}
