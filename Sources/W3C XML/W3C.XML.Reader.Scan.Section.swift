import W3C

extension W3C.XML.Reader.Scan {

    enum Section {

        case comment

        case cdata

        case instruction
    }
}

extension W3C.XML.Reader.Scan.Section {

    var terminator: String {
        switch self {
        case .comment: "-->"

        case .cdata: "]]>"

        case .instruction: "?>"
        }
    }
}
