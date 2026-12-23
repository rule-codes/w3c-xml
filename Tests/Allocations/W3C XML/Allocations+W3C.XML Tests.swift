#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Testing
    import W3C_XML

    extension Allocations {
        static let document = "<a b=\"c\"><d>e</d></a>"

        @Test
        func `W3C.XML.Document by hand`() {
            Self.record("W3C.XML.Document.init(_: String, depth: Cardinal, limits: W3C.XML.Entity.Limits)", expected: 5) {
                do { Benchmark.consume(try W3C.XML.Document(Self.document)) } catch {}
            }
        }

        @Test
        func `W3C.XML.Document of bytes by hand`() {
            Self.record("W3C.XML.Document.init(_: Bytes, depth: Cardinal, limits: W3C.XML.Entity.Limits, encoding: W3C.XML.Encoding?)", expected: 5) {
                do { Benchmark.consume(try W3C.XML.Document(Self.document.utf8)) } catch {}
            }
        }

        static let input = ArraySlice(document.utf8.map(Byte.init(bitPattern:)))

        @Test
        func `W3C.XML.Document.Parser by hand`() {
            Self.record("W3C.XML.Document.Parser.parse(_:)", expected: 4) {
                var input = Self.input
                do { Benchmark.consume(try W3C.XML.Document.Parser().parse(&input)) } catch {}
            }
        }

        @Test
        func `W3C.XML.fragment by hand`() {
            Self.record("W3C.XML.fragment(_:depth:)", expected: 5) {
                do { Benchmark.consume(try W3C.XML.fragment(Self.document)) } catch {}
            }
        }
    }
#endif
