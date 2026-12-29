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

        @Test
        func `W3C.XML.Encode into a buffer by hand`() {
            let encode = W3C.XML.Document(root: W3C.XML.Element(name: "a")).encode
            // CEILING: the bytes are appended to the caller's buffer, which takes storage to hold them.
            Self.record("W3C.XML.Encode.callAsFunction(into:options:)", expected: 1) {
                var buffer: [UInt8] = []
                do { try encode.callAsFunction(into: &buffer) } catch {}
                Benchmark.consume(buffer)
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
        func `W3C.XML.Reader by hand`() {
            // CEILING: the reader keeps the bytes of the token it reads, the open names and each event's strings.
            Self.record("W3C.XML.Reader.next()", expected: 8) {
                var reader = W3C.XML.Reader()
                reader.append(Self.input)
                reader.finish()
                do {
                    while let event = try reader.next() {
                        Benchmark.consume(event)
                    }
                } catch {}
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
