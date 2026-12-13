#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Testing
    import W3C_XML

    extension Allocations {
        static let document = "<a b=\"c\"><d>e</d></a>"

        @Test
        func `W3C.XML.parse by hand`() {
            Self.record("W3C.XML.parse(_:depth:entityLimits:)", expected: 758) {
                do { Benchmark.consume(try W3C.XML.parse(Self.document)) } catch {}
            }
        }

        @Test
        func `W3C.XML.fragment by hand`() {
            Self.record("W3C.XML.fragment(_:depth:)", expected: 5) {
                do { Benchmark.consume(try W3C.XML.fragment(Self.document)) } catch {}
            }
        }

        @Test
        func `W3C.XML.Element.encode(into:options:) by hand`() {
            let element = W3C.XML.Element(name: "a")
            var buffer: [UInt8] = []
            buffer.reserveCapacity(64)
            Self.record("W3C.XML.Element.encode(into:options:)", expected: 0) {
                buffer.removeAll(keepingCapacity: true)
                element.encode(into: &buffer)
                Benchmark.consume(buffer)
            }
        }
    }
#endif
