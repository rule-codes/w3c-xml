#if os(macOS) || os(Linux) || os(Windows)
    import Foundation
    import Testing
    import W3C_XML

    @Suite
    struct `W3C_XML.Conformance Tests` {
        static let repository = "https://github.com/lddubeau/xml-conformance-suite"

        static let commit = "3fb4516daedd0ac736249a383733883b95fcdbb2"

        static let differences: [(reason: String, cases: [String])] = [
            (
                "the fault stands in an external subset or a parameter entity, which the parser does not read",
                [
                    "cond01", "cond02", "decl01", "dtd07", "ibm-not-wf-P30-ibm30n01.xml", "ibm-not-wf-P31-ibm31n01.xml",
                    "ibm-not-wf-P61-ibm61n01.xml", "ibm-not-wf-P62-ibm62n01.xml", "ibm-not-wf-P62-ibm62n02.xml",
                    "ibm-not-wf-P62-ibm62n03.xml", "ibm-not-wf-P62-ibm62n04.xml", "ibm-not-wf-P62-ibm62n05.xml",
                    "ibm-not-wf-P62-ibm62n06.xml", "ibm-not-wf-P62-ibm62n07.xml", "ibm-not-wf-P62-ibm62n08.xml",
                    "ibm-not-wf-P63-ibm63n01.xml", "ibm-not-wf-P63-ibm63n02.xml", "ibm-not-wf-P63-ibm63n03.xml",
                    "ibm-not-wf-P63-ibm63n04.xml", "ibm-not-wf-P63-ibm63n05.xml", "ibm-not-wf-P63-ibm63n06.xml",
                    "ibm-not-wf-P63-ibm63n07.xml", "ibm-not-wf-P64-ibm64n01.xml", "ibm-not-wf-P64-ibm64n02.xml",
                    "ibm-not-wf-P64-ibm64n03.xml", "ibm-not-wf-P65-ibm65n01.xml", "ibm-not-wf-P65-ibm65n02.xml",
                    "ibm-not-wf-P77-ibm77n03.xml", "ibm-not-wf-P77-ibm77n04.xml", "ibm-not-wf-P79-ibm79n01.xml",
                    "ibm-not-wf-P79-ibm79n02.xml", "ibm-not-wf-p28a-ibm28an01.xml", "not-wf-not-sa-001", "not-wf-not-sa-002",
                    "not-wf-not-sa-003", "not-wf-not-sa-004", "not-wf-not-sa-006", "not-wf-not-sa-007", "not-wf-not-sa-008",
                    "not-wf-not-sa-009", "o-p09fail1", "o-p09fail2", "o-p30fail1", "o-p31fail1", "o-p61fail1", "o-p62fail1", "o-p62fail2",
                    "o-p63fail1", "o-p63fail2", "o-p64fail1", "o-p64fail2",
                ]
            ),
            (
                "a reference to an external entity is refused, as the entity is not read",
                [
                    "ext01", "ext02", "ibm-valid-P78-ibm78v01.xml", "invalid-bo-1", "invalid-bo-2", "invalid-bo-3", "invalid-bo-4",
                    "invalid-bo-5", "invalid-bo-6", "valid-ext-sa-001", "valid-ext-sa-002", "valid-ext-sa-003", "valid-ext-sa-004",
                    "valid-ext-sa-005", "valid-ext-sa-006", "valid-ext-sa-007", "valid-ext-sa-008", "valid-ext-sa-009", "valid-ext-sa-011",
                    "valid-ext-sa-012", "valid-ext-sa-013", "valid-ext-sa-014",
                ]
            ),
            (
                "a reference to an entity whose declaration was not read is refused, as the tree cannot say that an entity was skipped",
                [
                    "ibm-valid-P09-ibm09v03.xml", "ibm-valid-P09-ibm09v05.xml", "ibm-valid-P32-ibm32v02.xml", "not-sa03", "rmt-e2e-18",
                    "rmt-e2e-19", "rmt-e3e-13", "v-pe00", "v-pe02", "valid-not-sa-031",
                ]
            ),
            (
                "attribute defaults and types come from an external subset or a parameter entity, which the parser does not read",
                [
                    "ibm-invalid-P32-ibm32i01.xml", "ibm-invalid-P32-ibm32i03.xml", "ibm-valid-P32-ibm32v01.xml",
                    "ibm-valid-P32-ibm32v03.xml", "ibm-valid-P32-ibm32v04.xml", "invalid-not-sa-022", "not-sa02", "valid-not-sa-003",
                    "valid-not-sa-004", "valid-not-sa-005", "valid-not-sa-006", "valid-not-sa-007", "valid-not-sa-008", "valid-not-sa-009",
                    "valid-not-sa-011", "valid-not-sa-012", "valid-not-sa-013", "valid-not-sa-014", "valid-not-sa-015", "valid-not-sa-016",
                    "valid-not-sa-017", "valid-not-sa-018", "valid-not-sa-019", "valid-not-sa-020", "valid-not-sa-021", "valid-not-sa-023",
                    "valid-not-sa-024", "valid-not-sa-025", "valid-not-sa-026", "valid-not-sa-028", "valid-not-sa-029",
                ]
            ),
            (
                "the canonical form states the notations, and the tree keeps them only in the internal subset text",
                [
                    "ibm-invalid-P58-ibm58i01.xml", "ibm-invalid-P58-ibm58i02.xml", "ibm-valid-P56-ibm56v08.xml",
                    "ibm-valid-P57-ibm57v01.xml", "ibm-valid-P58-ibm58v01.xml", "ibm-valid-P58-ibm58v02.xml", "ibm-valid-P70-ibm70v01.xml",
                    "ibm-valid-P82-ibm82v01.xml", "not-sa01", "not-sa04", "notation01", "sa02", "sa03", "sa04", "sa05", "valid-sa-069",
                    "valid-sa-076", "valid-sa-090", "valid-sa-091",
                ]
            ),
            (
                "the canonical form states a processing instruction of the DTD, and the tree keeps it only in the internal subset text",
                [
                    "ibm-valid-P28-ibm28v02.xml", "ibm-valid-P29-ibm29v01.xml", "ibm-valid-P29-ibm29v02.xml",
                ]
            ),
        ]

        @Test
        func `every case of the W3C XML conformance suite that applies ends as the catalogue says`() throws {
            let folder = FileManager.default.temporaryDirectory.appendingPathComponent("xmlconf-\(UUID().uuidString)")
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            defer { do { try FileManager.default.removeItem(at: folder) } catch {} }
            try Self.fetch(into: folder)
            let data = folder.appendingPathComponent("packages/test-data")
            let catalogue = try W3C.XML.Document(try Data(contentsOf: data.appendingPathComponent("cleaned/xmlconf-flattened.xml")))
            let cases = Self.cases(in: catalogue.root, base: "")

            var differing: [String: String] = [:]
            var left: [String: Int] = [:]
            var run = 0
            var compared = 0
            for test in cases {
                if let reason = test.reason {
                    left[reason, default: 0] += 1
                    continue
                }
                run += 1
                let root = data.appendingPathComponent("xmlconf")
                let bytes = try Data(contentsOf: root.appendingPathComponent(test.uri))
                let expected = try test.output.map { try Data(contentsOf: root.appendingPathComponent($0)) }
                let namespaces: W3C.XML.Namespace.Processing = test.namespaces ? .checked : .unchecked
                do throws(W3C.XML.Parse.Error) {
                    let document = try W3C.XML.Document(bytes, namespaces: namespaces)
                    if test.type == "not-wf" {
                        differing[test.id] = "accepted"
                    } else if let expected {
                        compared += 1
                        if Array(Self.canonical(document).utf8) != Array(expected) { differing[test.id] = "output" }
                    }
                } catch {
                    if test.type != "not-wf" { differing[test.id] = "refused: \(error.reason)" }
                }
            }
            let listed = Self.differences.flatMap(\.cases)
            #expect(differing.filter { !listed.contains($0.key) } == [:])
            #expect(listed.filter { differing[$0] == nil } == [])
            #expect(listed.count == 136)
            #expect(cases.count == 2585)
            #expect(run == 1974)
            #expect(compared == 348)
            #expect(left == ["XML 1.1 or Namespaces 1.1": 274, "an optional error": 27, "an edition before the fifth": 310])
        }
    }

    extension `W3C_XML.Conformance Tests` {
        struct Case {
            var id: String
            var type: String
            var uri: String
            var output: String?
            var namespaces: Bool
            var reason: String?
        }

        static func fetch(into folder: URL) throws {
            for arguments in [
                ["init", "-q"], ["fetch", "-q", "--depth", "1", repository, commit],
                ["-c", "core.autocrlf=false", "checkout", "-q", "FETCH_HEAD"],
            ] {
                let git = Process()
                git.executableURL = URL(fileURLWithPath: "/usr/bin/env")
                git.arguments = ["git"] + arguments
                git.currentDirectoryURL = folder
                try git.run()
                git.waitUntilExit()
                try #require(git.terminationStatus == 0, "git \(arguments)")
            }
        }

        static func cases(in element: W3C.XML.Element, base: String) -> [Case] {
            let base = base + (element.attribute("xml:base") ?? "")
            return element.children.flatMap { child -> [Case] in
                guard child.name.qualified == "TEST" else { return cases(in: child, base: base) }
                let recommendation = child.attribute("RECOMMENDATION") ?? "XML1.0"
                let type = child.attribute("TYPE") ?? ""
                var reason: String?
                if child.attribute("VERSION") == "1.1" || recommendation == "XML1.1" || recommendation == "NS1.1" {
                    reason = "XML 1.1 or Namespaces 1.1"
                } else if let editions = child.attribute("EDITION"), !editions.split(separator: " ").contains("5") {
                    reason = "an edition before the fifth"
                } else if type == "error" {
                    reason = "an optional error"
                }
                return [
                    Case(
                        id: child.attribute("ID") ?? "",
                        type: type,
                        uri: base + (child.attribute("URI") ?? ""),
                        output: child.attribute("OUTPUT").map { base + $0 },
                        namespaces: child.attribute("NAMESPACE") != "no",
                        reason: reason
                    )
                ]
            }
        }

        static func canonical(_ document: W3C.XML.Document) -> String {
            var text = ""
            for content in document.prologue { write(content, into: &text) }
            write(document.root, into: &text)
            for content in document.epilogue { write(content, into: &text) }
            return text
        }

        static func write(_ content: W3C.XML.Content, into text: inout String) {
            switch content {
            case .element(let element): write(element, into: &text)
            case .text(let value), .cdata(let value): text += escaped(value)
            case .instruction(let instruction): text += "<?\(instruction.target) \(instruction.data ?? "")?>"
            case .comment: break
            }
        }

        static func write(_ element: W3C.XML.Element, into text: inout String) {
            var attributes = element.attributes.map { ($0.name.qualified, $0.value) }
            attributes += element.namespaces.map { ($0.prefix.map { "xmlns:\($0)" } ?? "xmlns", $0.uri?.value ?? "") }
            text += "<\(element.name.qualified)"
            for (name, value) in attributes.sorted(by: { $0.0.utf8.lexicographicallyPrecedes($1.0.utf8) }) {
                text += " \(name)=\"\(escaped(value))\""
            }
            text += ">"
            for content in element.content { write(content, into: &text) }
            text += "</\(element.name.qualified)>"
        }

        static func escaped(_ value: String) -> String {
            var bytes: [UInt8] = []
            for byte in value.utf8 {
                switch byte {
                case UInt8(ascii: "&"): bytes += "&amp;".utf8
                case UInt8(ascii: "<"): bytes += "&lt;".utf8
                case UInt8(ascii: ">"): bytes += "&gt;".utf8
                case UInt8(ascii: "\""): bytes += "&quot;".utf8
                case UInt8(ascii: "\t"): bytes += "&#9;".utf8
                case UInt8(ascii: "\n"): bytes += "&#10;".utf8
                case UInt8(ascii: "\r"): bytes += "&#13;".utf8
                default: bytes.append(byte)
                }
            }
            return String(decoding: bytes, as: UTF8.self)
        }
    }
#endif
