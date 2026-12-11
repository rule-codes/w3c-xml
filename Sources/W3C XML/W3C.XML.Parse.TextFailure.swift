import Cardinal
import Cursor
import Machine
import Parser
import Parser_Machine
public import W3C

extension W3C.XML.Parse {

    @usableFromInline
    final class TextFailure {
        @usableFromInline var error: W3C.XML.Parse.Error?

        @usableFromInline
        init() {}
    }
}
