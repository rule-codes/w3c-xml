public import W3C

extension W3C.XML.Name {

    public enum Error: Swift.Error, Hashable {

        case notAName(String)
    }
}

extension W3C.XML.Name.Error: CustomStringConvertible {
    public var description: String {
        switch self {
        case .notAName(let text): "\(String(reflecting: text)) is not an XML name"
        }
    }
}
