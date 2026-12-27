import Byte
import W3C

extension W3C.XML.Entity {

    struct Expanded {

        let written: ArraySlice<Byte>

        let inclusions: [Inclusion]
    }
}

extension W3C.XML.Entity.Expanded {

    func written(before index: Int) -> ArraySlice<Byte> {
        let inclusion = inclusions.last { $0.expanded.lowerBound <= index }
        let reference = inclusion?.reference ?? written.prefix(0).indices
        let end = inclusion?.expanded.upperBound ?? 0
        guard index >= end else { return written.before(reference.lowerBound) }
        let after = written.dropFirst(written.before(reference.upperBound).count).dropFirst((end..<index).count)
        return written.dropLast(after.count)
    }
}
