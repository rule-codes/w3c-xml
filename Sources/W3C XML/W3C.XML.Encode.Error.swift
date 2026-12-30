public import W3C

extension W3C.XML.Encode {

    public enum Error: Swift.Error, Hashable {

        case character(Unicode.Scalar)

        case comment(String)

        case cdata(String)

        case instruction(W3C.XML.Instruction)

        case doctype(W3C.XML.Doctype)

        case namespace(prefix: String)

        case attribute(repeated: String)

        case outsideRoot(W3C.XML.Content)
    }
}

extension W3C.XML.Encode.Error: CustomStringConvertible {
    public var description: String {
        switch self {
        case .character(let scalar): "U+\(String(scalar.value, radix: 16, uppercase: true)) is not an XML character"
        case .comment: "a comment holds two hyphens in a row, ends with one, or holds a carriage return"
        case .cdata: "a CDATA section holds a carriage return, which reads back as a line feed"
        case .instruction: "a processing instruction has a target that is not allowed, or data that does not read back"
        case .doctype: "a document type declaration has a name, an identifier or an internal subset that does not read back"
        case .namespace(let prefix): "\(String(reflecting: prefix)) is not a namespace prefix"
        case .attribute(let name): "the attribute \(String(reflecting: name)) is written twice on one element"
        case .outsideRoot: "only comments, processing instructions and white space stand outside the root element"
        }
    }
}
