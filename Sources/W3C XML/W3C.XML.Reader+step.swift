import ASCII
import Byte
import W3C

extension W3C.XML.Reader {

    mutating func step() throws(W3C.XML.Parse.Error) -> W3C.XML.Event? {
        if let name = closing {
            closing = nil
            close()
            return .end(name: name)
        }

        do throws(W3C.XML.Parse.Error.Reason) {
            guard try source.open() else { return nil }
        } catch {
            throw self.error(error)
        }

        while true {
            if phase != .content {
                skipWhitespace()
            }

            let rest = source.rest
            guard let first = rest.first else { return try exhausted() }

            guard first == ASCII.Code.lessThanSign.byte else {
                guard phase == .content else {
                    let reason: W3C.XML.Parse.Error.Reason = .expected(phase == .prologue ? "<" : "end of input")
                    throw error(reason)
                }
                guard let token = token(.text, in: rest) else { return try starved() }
                if try expand(token) { continue }
                return try text(token)
            }

            guard let kind = kind(of: rest.dropFirst()) else { return try starved() }
            guard let token = token(kind, in: rest) else { return try starved() }

            if kind == .tag, try expand(token) { continue }

            switch phase {
            case .prologue: return try prologue(kind, token)

            case .content: return try content(kind, token)

            case .epilogue: return try epilogue(kind, token)
            }
        }
    }

    private mutating func skipWhitespace() {
        let rest = source.rest
        let index = rest.drop(while: W3C.XML.isWhitespace).startIndex
        guard index > rest.startIndex else { return }
        isAtStart = false
        consume(to: index)
    }

    private func starved() throws(W3C.XML.Parse.Error) -> W3C.XML.Event? {
        if let reason = source.reason { throw error(reason, at: source.text.endIndex) }
        return nil
    }

    private func exhausted() throws(W3C.XML.Parse.Error) -> W3C.XML.Event? {
        if let reason = source.reason { throw error(reason, at: source.text.endIndex) }
        guard source.isFinished else { return nil }
        switch phase {
        case .prologue: throw error(.missingRootElement, at: source.text.endIndex)

        case .content: throw error(.expected("</"), at: source.text.endIndex)

        case .epilogue: return nil
        }
    }

    private func kind(of rest: ArraySlice<Byte>) -> Scan.Kind? {
        let isComplete = source.isFinished && source.reason == nil
        guard let second = rest.first else { return isComplete ? .tag : nil }

        if second == ASCII.Code.questionMark.byte { return .instruction }
        guard second == ASCII.Code.exclamationPoint.byte else { return .tag }

        guard let third = rest.dropFirst().first else { return isComplete ? .markup : nil }
        switch third {
        case ASCII.Code.hyphen.byte: return .comment

        case ASCII.Code.leftBracket.byte: return .cdata

        case ASCII.Code.D.byte: return .doctype

        default: return .markup
        }
    }

    private mutating func token(_ kind: Scan.Kind, in rest: ArraySlice<Byte>) -> Scan.Token? {
        if let token = scan.token(kind, in: rest) { return token }
        guard source.isFinished, source.reason == nil else { return nil }
        return Scan.Token(end: rest.endIndex, lookahead: rest.endIndex)
    }

    private mutating func expand(_ token: Scan.Token) throws(W3C.XML.Parse.Error) -> Bool {
        guard var expansion, phase != .epilogue, !source.isExpanded else { return false }
        guard source.rest(to: token.end).contains(ASCII.Code.ampersand.byte) else { return false }

        let written = Swift::Array(source.rest(to: token.end))
        expansion.inclusions = []
        let output: [Byte]
        do throws(W3C.XML.Parse.Error.Reason) {
            output = try expansion.markup(ArraySlice(written))
        } catch {
            let read = ArraySlice(written).before(expansion.reference)
            throw W3C.XML.Parse.Error(reason: error, position: source.position(after: read))
        }
        self.expansion = expansion
        guard !expansion.inclusions.isEmpty else { return false }

        source.expand(written, to: output, inclusions: expansion.inclusions)
        scan = Scan()
        return true
    }
}
