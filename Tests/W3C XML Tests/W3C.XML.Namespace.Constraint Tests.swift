import Byte
import Testing

import W3C_XML

@Suite
struct `W3C.XML.Namespace.Constraint Tests` {

    typealias Constraint = W3C.XML.Namespace.Constraint

    static let faults: [(document: String, constraint: Constraint, name: String)] = [
        ("<edi:price units='Euro'>32.18</edi:price>", .prefixDeclared, "edi:price"),
        ("<x edi:taxClass='exempt'/>", .prefixDeclared, "edi:taxClass"),
        ("<x xmlns:n1='http://www.w3.org'><n2:y/></x>", .prefixDeclared, "n2:y"),
        ("<x><y xmlns:p='urn:a'/><p:z/></x>", .prefixDeclared, "p:z"),
        ("<x xmlns:p=''/>", .noPrefixUndeclaring, "xmlns:p"),
        ("<x xmlns:='urn:a'/>", .qualifiedName, "xmlns:"),
        ("<x xmlns::p='urn:a'/>", .qualifiedName, "xmlns::p"),
        ("<p::q xmlns:p='urn:a'/>", .qualifiedName, "p::q"),
        ("<p:q:r xmlns:p='urn:a'/>", .qualifiedName, "p:q:r"),
        ("<:x/>", .qualifiedName, ":x"),
        ("<x :a='1'/>", .qualifiedName, ":a"),
        ("<x a:='1'/>", .qualifiedName, "a:"),
        ("<p:1 xmlns:p='urn:a'/>", .qualifiedName, "p:1"),
        (
            "<x xmlns:n1='http://www.w3.org' xmlns:n2='http://www.w3.org'><bad n1:a='1' n2:a='2'/></x>",
            .attributesUnique, "n2:a"
        ),
        ("<x xmlns:xml='urn:a'/>", .reservedPrefixesAndNamespaceNames, "xmlns:xml"),
        ("<x xmlns:p='http://www.w3.org/XML/1998/namespace'/>", .reservedPrefixesAndNamespaceNames, "xmlns:p"),
        ("<x xmlns='http://www.w3.org/2000/xmlns/'/>", .reservedPrefixesAndNamespaceNames, "xmlns"),
        ("<x xmlns:xmlns='urn:a'/>", .reservedPrefixesAndNamespaceNames, "xmlns:xmlns"),
        ("<xmlns:x/>", .reservedPrefixesAndNamespaceNames, "xmlns:x"),
        ("<?a:b?><x/>", .noColon, "a:b"),
        ("<x><?a:b c?></x>", .noColon, "a:b"),
        ("<x/><?a:b?>", .noColon, "a:b"),
        ("<!DOCTYPE x [<?a:b?>]><x/>", .noColon, "a:b"),
        ("<!DOCTYPE x [<!ENTITY a:b 'c'>]><x/>", .noColon, "a:b"),
        ("<!DOCTYPE x [<!ENTITY a SYSTEM 'a' NDATA b:c>]><x/>", .noColon, "b:c"),
        ("<!DOCTYPE x [<!NOTATION a:b SYSTEM 'a'>]><x/>", .noColon, "a:b"),
    ]

    static let namespaceWellFormed: [String] = [
        "<edi:price xmlns:edi='http://ecommerce.example.org/schema' units='Euro'>32.18</edi:price>",
        "<x xmlns:n1='http://www.w3.org' xmlns='http://www.w3.org'><good a='1' b='2'/><good a='1' n1:a='2'/></x>",
        "<x xmlns:p='urn:a'><y xmlns:p='urn:b'><p:z/></y><p:z/></x>",
        "<x xmlns=''/>",
        "<x xmlns:p='urn:a' xmlns:q='urn:b' p:a='1' q:a='2' xml:a='3'/>",
        "<x xml:lang='en' xmlns:xml='http://www.w3.org/XML/1998/namespace'/>",
        "<!DOCTYPE x [<!ATTLIST x xmlns:p CDATA 'urn:a'>]><x p:a='1'/>",
    ]

    @Test(arguments: faults)
    func `a namespace fault is refused by both parsers`(document: String, constraint: Constraint, name: String) {
        let expected = W3C.XML.Parse.Error.Reason.namespaceConstraint(constraint, name: name)
        #expect(Self.tree(document)?.reason == expected)
        #expect(Self.stream(document) == Self.tree(document))
    }

    @Test(arguments: faults)
    func `a namespace fault is read without namespaces`(document: String, constraint: Constraint, name: String) {
        #expect(Self.tree(document, namespaces: .unchecked) == nil)
        #expect(Self.stream(document, namespaces: .unchecked) == nil)
    }

    @Test(arguments: namespaceWellFormed)
    func `a namespace-well-formed document is read`(document: String) {
        #expect(Self.tree(document) == nil)
        #expect(Self.stream(document) == nil)
    }

    @Test
    func `a namespace name whose port is no number is refused`() {
        let document = "<x xmlns='http://examp:le.co/n'/>"
        #expect(Self.tree(document)?.reason == .invalidNamespaceName("http://examp:le.co/n"))
        #expect(Self.stream(document) == Self.tree(document))
    }

    @Test(arguments: ["1.00", "1.2", "1.10"])
    func `another 1 x version number is read as 1 0`(version: String) throws {
        let document = "<?xml version='\(version)'?><x/>"
        #expect(try W3C.XML.Document(document).declaration?.version == .v1_0)
        #expect(Self.stream(document) == nil)
    }

    @Test(arguments: ["1.", "1", "2.0", "1.0a", "10", ""])
    func `what is no 1 x version number is refused`(version: String) {
        let document = "<?xml version='\(version)'?><x/>"
        #expect(Self.tree(document) != nil)
        #expect(Self.stream(document) == Self.tree(document))
    }

    private static func tree(
        _ document: String,
        namespaces: W3C.XML.Namespace.Processing = .checked
    ) -> W3C.XML.Parse.Error? {
        do throws(W3C.XML.Parse.Error) {
            _ = try W3C.XML.Document(document, namespaces: namespaces)
            return nil
        } catch {
            return error
        }
    }

    private static func stream(
        _ document: String,
        namespaces: W3C.XML.Namespace.Processing = .checked
    ) -> W3C.XML.Parse.Error? {
        var reader = W3C.XML.Reader(namespaces: namespaces)
        reader.append([Byte](utf8: document))
        reader.finish()
        do throws(W3C.XML.Parse.Error) {
            while try reader.next() != nil {}
            return nil
        } catch {
            return error
        }
    }
}
