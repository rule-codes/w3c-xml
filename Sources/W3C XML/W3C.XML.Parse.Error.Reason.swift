public import W3C

extension W3C.XML.Parse.Error {

    public enum Reason: Swift::Error, Sendable, Hashable {

        case depthExceeded(limit: Int)

        case expected(String)

        case mismatchedTags(open: String, close: String)

        case invalidName

        case invalidCharacterReference(String)

        case unknownEntity(String)

        case unexpectedEndOfInput(expected: String)

        case duplicateAttribute(name: String)

        case invalidNamespaceName(String)

        case namespaceConstraint(W3C.XML.Namespace.Constraint, name: String)

        case multipleRootElements

        case missingRootElement

        case externalEntity(String)

        case recursiveEntity(String)

        case entityDepthExceeded(limit: Int)

        case entityExpansionExceeded(limit: Int)

        case unsupportedEncoding(String)

        case encodingMismatch(stated: String, found: W3C.XML.Encoding)

        case invalidBytes(W3C.XML.Encoding)

        case forbiddenCharacter(Unicode.Scalar)

        case whitespaceBeforeDeclaration
    }
}

extension W3C.XML.Parse.Error.Reason: CustomStringConvertible {
    public var description: String {
        switch self {
        case .depthExceeded(let limit):
            return "Maximum nesting depth (\(limit)) exceeded"

        case .expected(let what):
            return "Expected \(what)"

        case .mismatchedTags(let open, let close):
            return "Mismatched tags: opened '\(open)' but closed '\(close)'"

        case .invalidName:
            return "Invalid XML name"

        case .invalidCharacterReference(let ref):
            return "Invalid character reference: \(ref)"

        case .unknownEntity(let name):
            return "Unknown entity reference: &\(name);"

        case .unexpectedEndOfInput(let expected):
            return "Unexpected end of input, expected \(expected)"

        case .duplicateAttribute(let name):
            return "Duplicate attribute: \(name)"

        case .invalidNamespaceName(let value):
            return "Namespace name is not an IRI reference: \(value)"

        case .namespaceConstraint(let constraint, let name):
            return "Namespace constraint \(constraint.rawValue) broken by: \(name)"

        case .multipleRootElements:
            return "Multiple root elements found"

        case .missingRootElement:
            return "Missing root element"

        case .externalEntity(let name):
            return "External entity reference is not resolved: &\(name);"

        case .recursiveEntity(let name):
            return "Recursive entity reference: &\(name);"

        case .entityDepthExceeded(let limit):
            return "Entity references nested deeper than \(limit)"

        case .entityExpansionExceeded(let limit):
            return "Entity expansion exceeds \(limit) bytes"

        case .unsupportedEncoding(let name):
            return "Encoding is not supported: \(name)"

        case .encodingMismatch(let stated, let found):
            return "Encoding is stated as \(stated) but the bytes are \(found)"

        case .invalidBytes(let encoding):
            return "Bytes are invalid in \(encoding)"

        case .forbiddenCharacter(let scalar):
            return "Character is not allowed in XML: U+\(String(scalar.value, radix: 16, uppercase: true))"

        case .whitespaceBeforeDeclaration:
            return "White space before the XML declaration"
        }
    }
}
