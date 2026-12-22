#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Testing
    import W3C_XML

    extension Allocations {
        static let document = "<a b=\"c\"><d>e</d></a>"

        @Test
        func `W3C.XML.parse by hand`() {
            Self.record("W3C.XML.parse(_: String, depth: Cardinal, entityLimits: Entity.Limits)", expected: 758) {
                do { Benchmark.consume(try W3C.XML.parse(Self.document)) } catch {}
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
