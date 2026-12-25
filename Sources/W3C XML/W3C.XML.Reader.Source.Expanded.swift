import Byte
import W3C

extension W3C.XML.Reader.Source {

    struct Expanded {

        let end: Int

        let start: Int

        let written: [Byte]

        let inclusions: [W3C.XML.Entity.Inclusion]
    }
}

extension W3C.XML.Reader.Source.Expanded {

    func written(_ index: Int) -> Int {
        guard let inclusion = inclusions.last(where: { $0.expanded.lowerBound <= index }) else { return index }
        guard index >= inclusion.expanded.upperBound else { return inclusion.reference.lowerBound }
        return inclusion.reference.upperBound + (index - inclusion.expanded.upperBound)
    }
}
