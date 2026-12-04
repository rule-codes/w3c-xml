public import W3C

extension W3C.XML {

    public enum TokenKind: Sendable, Hashable {
        case startTag
        case endTag
        case tagClose
        case emptyTagClose
        case attributeName
        case attributeValue
        case equals
        case text
        case cdata
        case comment
        case instruction
        case xmlDeclaration
        case doctype
        case unknown(Byte)
    }
}

extension W3C.XML.TokenKind: CustomStringConvertible {
    public var description: String {
        switch self {
        case .startTag: return "start tag"
        case .endTag: return "end tag"
        case .tagClose: return "'>'"
        case .emptyTagClose: return "'/>'"
        case .attributeName: return "attribute name"
        case .attributeValue: return "attribute value"
        case .equals: return "'='"
        case .text: return "text"
        case .cdata: return "CDATA section"
        case .comment: return "comment"
        case .instruction: return "processing instruction"
        case .xmlDeclaration: return "XML declaration"
        case .doctype: return "DOCTYPE"
        case .unknown(let byte): return "0x\(String(byte.bitPattern, radix: 16))"
        }
    }
}
