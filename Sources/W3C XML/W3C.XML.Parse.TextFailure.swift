import Cardinal
import Cursor
import Machine
import Parser_Machine
import Parser
public import W3C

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
}
