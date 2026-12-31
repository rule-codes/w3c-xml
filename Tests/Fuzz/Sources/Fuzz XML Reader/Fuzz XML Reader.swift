import Byte
import Fuzz_Support
import Memory_Peak_Test_Support
import W3C_XML

/// What a reader gives for a document.
struct Reading: Equatable {

    var events: [W3C.XML.Event] = []

    var error: W3C.XML.Parse.Error?

    /// Reads `bytes`, which arrive `piece` at a time.
    init(_ bytes: [Byte], piece: Int, limits: W3C.XML.Entity.Limits) {
        var reader = W3C.XML.Reader(limits: limits)
        var start = 0
        do throws(W3C.XML.Parse.Error) {
            while true {
                if let event = try reader.next() {
                    events.append(event)
                } else if start < bytes.count {
                    let end = min(bytes.count, start + piece)
                    reader.append(bytes[start..<end])
                    start = end
                    if start == bytes.count { reader.finish() }
                } else {
                    if bytes.isEmpty { reader.finish() }
                    while let event = try reader.next() { events.append(event) }
                    return
                }
            }
        } catch {
            self.error = error
        }
    }

    /// Reads `bytes` as a tree, and gives the events it stands for.
    init(tree bytes: [Byte], limits: W3C.XML.Entity.Limits) {
        do throws(W3C.XML.Parse.Error) {
            let document = try W3C.XML.Document(bytes.map(\.bitPattern), limits: limits)
            if let declaration = document.declaration { events.append(.declaration(declaration)) }
            if let doctype = document.doctype { events.append(.doctype(doctype)) }
            for content in document.prologue { append(content) }
            append(.element(document.root))
            for content in document.epilogue { append(content) }
        } catch {
            self.error = error
        }
    }

    private mutating func append(_ content: W3C.XML.Content) {
        switch content {
        case .element(let element):
            events.append(.start(name: element.name, attributes: element.attributes, namespaces: element.namespaces))
            for content in element.content { append(content) }
            events.append(.end(name: element.name))

        case .text(let text): events.append(.text(text))
        case .cdata(let text): events.append(.cdata(text))
        case .comment(let text): events.append(.comment(text))
        case .instruction(let instruction): events.append(.instruction(instruction))
        }
    }

    /// The events with the document type first after the declaration, where a tree has it.
    var ordered: [W3C.XML.Event] {
        var events = events
        guard let place = events.firstIndex(where: { if case .doctype = $0 { true } else { false } }) else { return events }
        let doctype = events.remove(at: place)
        if case .declaration = events.first { events.insert(doctype, at: 1) } else { events.insert(doctype, at: 0) }
        return events
    }
}

/// Reads a document as events, within a fixed multiple of the size of the input and of what its entities may stand
/// for. The size of the pieces in which the bytes arrive, given by the first byte, changes nothing, and the reader
/// gives what the tree gives, or refuses what the tree refuses.
@c(LLVMFuzzerTestOneInput)
public func fuzz(_ data: UnsafePointer<UInt8>?, _ size: Int) -> CInt {
    let given = unsafe input(data, size)
    guard let first = given.first else { return 0 }
    let bytes = given.dropFirst().map(Byte.init(bitPattern:))
    var limits = W3C.XML.Entity.Limits()
    limits.expandedBytes = 4_096
    let bound = (16_384 + limits.expandedBytes + bytes.count) * 256
    let whole = Memory.Peak.within(Cardinal(UInt(bound))) { Reading(bytes, piece: max(bytes.count, 1), limits: limits) }
    let pieces = Memory.Peak.within(Cardinal(UInt(bound))) { Reading(bytes, piece: Int(first % 32) + 1, limits: limits) }
    require(pieces == whole, "bytes in pieces are read as something else: \(pieces) and \(whole)")

    let tree = Reading(tree: bytes, limits: limits)
    // The tree reads all bytes as characters, and then all references, before it reads a tag, so of two faults in one
    // document it may give another than the reader.
    require((tree.error == nil) == (whole.error == nil), "the tree gives \(tree.error, default: "no error"), the reader \(whole.error, default: "no error")")
    if tree.error == nil {
        require(tree.events == whole.ordered, "the tree gives other events than the reader: \(tree.events) and \(whole.ordered)")
    }
    return 0
}
