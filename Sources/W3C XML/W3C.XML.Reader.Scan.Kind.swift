import W3C

extension W3C.XML.Reader.Scan {

    enum Kind {

        case text

        case tag

        case comment

        case cdata

        case instruction

        case doctype

        case markup
    }
}
