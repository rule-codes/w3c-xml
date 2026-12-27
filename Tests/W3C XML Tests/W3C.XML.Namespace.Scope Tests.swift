import Testing
import W3C_XML

@Suite struct `W3C.XML.Namespace.Scope Tests` {
    static let text = #"<a xmlns="urn:a" xmlns:b="urn:b" xmlns:c="urn:c"><b:x c:y="1"><z/></b:x><w xmlns="" xmlns:b="urn:d"><b:v/></w></a>"#
}

extension `W3C.XML.Namespace.Scope Tests` {
    @Test
    func `a prefix stands for the nearest declaration around it`() throws {
        let root = try W3C.XML.Document(Self.text).root
        let outer = W3C.XML.Namespace.Scope().entering(root)
        #expect(outer.namespace(prefix: nil)?.value == "urn:a")
        #expect(outer.namespace(prefix: "b")?.value == "urn:b")
        #expect(outer.namespace(prefix: "q") == nil)
        #expect(outer.namespace(prefix: "xml")?.value == "http://www.w3.org/XML/1998/namespace")
        let inner = outer.entering(root.children[1])
        #expect(inner.namespace(prefix: nil) == nil)
        #expect(inner.namespace(prefix: "b")?.value == "urn:d")
        #expect(inner.namespace(prefix: "c")?.value == "urn:c")
    }

    @Test
    func `a detached element declares each prefix it uses, and no other`() throws {
        let root = try W3C.XML.Document(Self.text).root
        let scope = W3C.XML.Namespace.Scope().entering(root)
        let detached = root.children[0].detached(from: scope)
        #expect(detached.namespaces.map(\.prefix) == ["b", "c", nil])
        #expect(detached.namespaces.map(\.uri?.value) == ["urn:b", "urn:c", "urn:a"])
        #expect(root.children[1].detached(from: scope) == root.children[1])
        #expect(root.detached(from: W3C.XML.Namespace.Scope()) == root)
    }

    @Test
    func `a scope can start from declarations`() {
        let scope = W3C.XML.Namespace.Scope([W3C.XML.Namespace(prefix: "b", uri: "urn:b")])
        #expect(scope.namespace(prefix: "b")?.value == "urn:b")
        #expect(scope.namespace(prefix: nil) == nil)
    }
}
