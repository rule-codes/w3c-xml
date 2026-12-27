public import Cardinal
public import Lexer
public import W3C

extension W3C.XML {

    public struct Reader: Sendable {

        public private(set) var position: Lexer.Position

        let depth: Cardinal

        let limits: W3C.XML.Entity.Limits

        var source: Source

        var scan = Scan()

        var phase = Phase.prologue

        var open: [(name: W3C.XML.Name, position: Lexer.Position)] = []

        var closing: W3C.XML.Name?

        var declaration: W3C.XML.Declaration?

        var declarations = W3C.XML.Entity.Declarations()

        let namespaces: W3C.XML.Namespace.Processing

        var bindings = W3C.XML.Namespace.Bindings()

        var expansion: W3C.XML.Entity.Expansion?

        var isAtStart = true

        var hasDoctype = false

        private(set) var failure: W3C.XML.Parse.Error?

        public init(
            depth: Cardinal = 10000,
            limits: W3C.XML.Entity.Limits = W3C.XML.Entity.Limits(),
            encoding: W3C.XML.Encoding? = nil,
            namespaces: W3C.XML.Namespace.Processing = .checked
        ) {
            self.depth = depth
            self.limits = limits
            self.namespaces = namespaces
            declarations.namespaces = namespaces
            source = Source(encoding: encoding)
            position = Source.Mark().position
        }
    }
}

extension W3C.XML.Reader {

    public mutating func append(_ bytes: some Swift::Collection<Byte>) {
        source.append(bytes)
    }

    public mutating func finish() {
        source.finish()
    }

    public mutating func next() throws(W3C.XML.Parse.Error) -> W3C.XML.Event? {
        if let failure { throw failure }
        do throws(W3C.XML.Parse.Error) {
            return try step()
        } catch {
            failure = error
            throw error
        }
    }

    mutating func consume(to index: Int) {
        source.consume(to: index)
        scan = Scan()
    }

    mutating func emit(_ event: W3C.XML.Event, to index: Int) -> W3C.XML.Event {
        position = source.position
        isAtStart = false
        consume(to: index)
        return event
    }

    func error(_ reason: W3C.XML.Parse.Error.Reason) -> W3C.XML.Parse.Error {
        W3C.XML.Parse.Error(reason: reason, position: source.position)
    }

    func error(_ reason: W3C.XML.Parse.Error.Reason, at index: Int) -> W3C.XML.Parse.Error {
        W3C.XML.Parse.Error(reason: reason, position: source.position(at: index))
    }

    func error(_ fault: W3C.XML.Parse.Fault) -> W3C.XML.Parse.Error {
        error(fault.reason, at: fault.offset)
    }
}
