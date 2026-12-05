import Cardinal
import Cursor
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
}
