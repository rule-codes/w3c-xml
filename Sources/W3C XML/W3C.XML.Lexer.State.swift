import Cursor
import Parser
public import W3C

extension W3C.XML.Lexer {

    @usableFromInline
    internal enum State {

        case content

        case inStartTag

        case inEndTag
    }
}
