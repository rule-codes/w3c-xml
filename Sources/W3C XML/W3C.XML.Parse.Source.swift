import Byte
import Lexer
import Ordinal
import Text
import W3C

extension W3C.XML.Parse {

    struct Source {

        let input: ArraySlice<Byte>

        private var expansion: (start: Int, inclusions: [W3C.XML.Entity.Inclusion])?

        init(_ input: ArraySlice<Byte>) {
            self.input = input
        }
    }
}

extension W3C.XML.Parse.Source {

    mutating func expand(from start: Int, _ inclusions: [W3C.XML.Entity.Inclusion]) {
        expansion = (start, inclusions)
    }

    func error(_ fault: W3C.XML.Parse.Fault) -> W3C.XML.Parse.Error {
        let lines = Text.Line.Map(scanning: Swift::Array(input))
        return W3C.XML.Parse.Error(
            reason: fault.reason,
            position: position(of: fault.offset, in: lines),
            opening: fault.opening.map { position(of: $0, in: lines) }
        )
    }

    private func position(of index: Int, in lines: Text.Line.Map) -> Lexer.Position {
        let offset = Text.Position(_unchecked: Ordinal(UInt(written(index) - input.startIndex)))
        return Lexer.Position(offset: offset, location: lines.location(for: offset))
    }

    private func written(_ index: Int) -> Int {
        guard let expansion else { return index }
        guard let inclusion = expansion.inclusions.last(where: { $0.expanded.lowerBound <= index }) else {
            return expansion.start + index
        }
        guard index >= inclusion.expanded.upperBound else {
            return expansion.start + inclusion.reference.lowerBound
        }
        return expansion.start + inclusion.reference.upperBound + (index - inclusion.expanded.upperBound)
    }
}
