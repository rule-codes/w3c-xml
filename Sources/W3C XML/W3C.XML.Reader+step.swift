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
            throw self.error(error, at: source.head)
        }

        while true {
            if phase != .content {
                skipWhitespace()
            }

            guard source.head < source.end else { return try exhausted() }

            guard source.text[source.head] == ASCII.Code.lessThanSign.byte else {
                guard phase == .content else {
                    let reason: W3C.XML.Parse.Error.Reason = .expected(phase == .prologue ? "<" : "end of input")
                    throw error(reason, at: source.head)
                }
                guard let token = token(.text) else { return try starved() }
                if try expand(token) { continue }
                return try text(token)
            }

            guard let kind = kind() else { return try starved() }
            guard let token = token(kind) else { return try starved() }

            if kind == .tag, try expand(token) { continue }

            switch phase {
            case .prologue: return try prologue(kind, token)

            case .content: return try content(kind, token)

            case .epilogue: return try epilogue(kind, token)
            }
        }
    }

    mutating func consume(to index: Int) {
        source.consume(to: index)
        scan = Scan()
    }

    private mutating func skipWhitespace() {
        var index = source.head
        while index < source.end, W3C.XML.isWhitespace(source.text[index]) {
            index += 1
        }
        guard index > source.head else { return }
        isAtStart = false
        consume(to: index)
    }

    private func starved() throws(W3C.XML.Parse.Error) -> W3C.XML.Event? {
        if let reason = source.reason { throw error(reason, at: source.end) }
        return nil
    }

    private func exhausted() throws(W3C.XML.Parse.Error) -> W3C.XML.Event? {
        if let reason = source.reason { throw error(reason, at: source.end) }
        guard source.isFinished else { return nil }
        switch phase {
        case .prologue: throw error(.missingRootElement, at: source.end)

        case .content: throw error(.expected("</"), at: source.end)

        case .epilogue: return nil
        }
    }

    private func kind() -> Scan.Kind? {
        let head = source.head
        let isComplete = source.isFinished && source.reason == nil
        guard head + 1 < source.end else { return isComplete ? .tag : nil }

        let second = source.text[head + 1]
        if second == ASCII.Code.questionMark.byte { return .instruction }
        guard second == ASCII.Code.exclamationPoint.byte else { return .tag }

        guard head + 2 < source.end else { return isComplete ? .markup : nil }
        switch source.text[head + 2] {
        case ASCII.Code.hyphen.byte: return .comment

        case ASCII.Code.leftBracket.byte: return .cdata

        case ASCII.Code.D.byte: return .doctype

        default: return .markup
        }
    }

    private mutating func token(_ kind: Scan.Kind) -> Scan.Token? {
        if let token = scan.token(kind, in: source.text, from: source.head) { return token }
        guard source.isFinished, source.reason == nil else { return nil }
        return Scan.Token(end: source.end, lookahead: source.end)
    }

    private mutating func expand(_ token: Scan.Token) throws(W3C.XML.Parse.Error) -> Bool {
        guard var expansion, phase != .epilogue, !source.isExpanded else { return false }
        let written = source.text[source.head..<token.end]
        guard written.contains(ASCII.Code.ampersand.byte) else { return false }

        expansion.inclusions = []
        let output: [UInt8]
        do throws(W3C.XML.Parse.Error.Reason) {
            output = try expansion.markup(written.map { $0.bitPattern })
        } catch {
            throw self.error(error, at: source.head + expansion.reference)
        }
        self.expansion = expansion
        guard !expansion.inclusions.isEmpty else { return false }

        source.expand(to: token.end, with: output, inclusions: expansion.inclusions)
        scan = Scan()
        return true
    }
}
