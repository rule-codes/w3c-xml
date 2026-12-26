public import W3C

extension W3C.XML.Namespace {

    public enum Constraint: String, Sendable, Hashable {

        case qualifiedName = "Qualified Name"

        case prefixDeclared = "Prefix Declared"

        case reservedPrefixesAndNamespaceNames = "Reserved Prefixes and Namespace Names"

        case noPrefixUndeclaring = "No Prefix Undeclaring"

        case attributesUnique = "Attributes Unique"

        case noColon = "No Colons"
    }
}
