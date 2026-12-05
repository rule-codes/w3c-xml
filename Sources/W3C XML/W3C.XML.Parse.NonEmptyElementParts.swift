import Cardinal
import Cursor
import Machine
import Machine_Parser
import Parser
public import W3C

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
}
