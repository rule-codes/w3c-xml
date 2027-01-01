import Fuzz_Support
import Memory_Peak_Test_Support
import W3C_XML

/// Reads a document as a tree, within a fixed multiple of the size of the input and of what its entities may stand
/// for. What was read is written, plain and with other options, and reads back as the same document. The one thing
/// read that XML cannot write is a carriage return that a reference in an entity's declaration brings into a comment,
/// a CDATA section or an instruction: such a document is refused, and is written once those are line feeds.
@c(LLVMFuzzerTestOneInput)
public func fuzz(_ data: UnsafePointer<UInt8>?, _ size: Int) -> CInt {
    let bytes = unsafe input(data, size)
    var limits = W3C.XML.Entity.Limits()
    limits.expandedBytes = 4_096
    let document: W3C.XML.Document
    do throws(W3C.XML.Parse.Error) {
        document = try Memory.Peak.within(Cardinal(UInt((16_384 + limits.expandedBytes + bytes.count) * 256))) { () throws(W3C.XML.Parse.Error) in
            try W3C.XML.Document(bytes, limits: limits)
        }
    } catch {
        return 0
    }

    check(document, W3C.XML.Options(), limits)
    check(document, W3C.XML.Options(escapeApostrophe: true, escapeQuotesInText: true, emptyElementForm: .startAndEndTags), limits)
    return 0
}

private func check(_ document: W3C.XML.Document, _ options: W3C.XML.Options, _ limits: W3C.XML.Entity.Limits) {
    var document = document
    let written: [UInt8]
    do throws(W3C.XML.Encode.Error) {
        written = try document.encode(options: options)
    } catch {
        // The refusal is for a carriage return, and for nothing else: without those the document is written.
        let read = document
        document.root = withoutCarriageReturns(document.root)
        require(document != read, "a document that was read is not written: \(error)")
        do throws(W3C.XML.Encode.Error) {
            written = try document.encode(options: options)
        } catch {
            fatalError("a document that was read is not written: \(error)")
        }
    }
    do throws(W3C.XML.Parse.Error) {
        var again = try W3C.XML.Document(written, limits: limits)
        // A document is written in UTF-8, whichever encoding it was read in.
        again.declaration?.encoding = document.declaration?.encoding
        require(again == document, "a written document reads as another document")
    } catch {
        fatalError("a written document is refused: \(error)")
    }
}

/// The element with a line feed for each carriage return where no reference can stand.
private func withoutCarriageReturns(_ element: W3C.XML.Element) -> W3C.XML.Element {
    func replaced(_ text: String) -> String {
        String(decoding: text.utf8.map { $0 == UInt8(ascii: "\r") ? UInt8(ascii: "\n") : $0 }, as: UTF8.self)
    }
    var element = element
    element.content = element.content.map { content in
        switch content {
        case .element(let child): .element(withoutCarriageReturns(child))
        case .text: content
        case .cdata(let text): .cdata(replaced(text))
        case .comment(let text): .comment(replaced(text))
        case .instruction(let instruction):
            .instruction(W3C.XML.Instruction(target: instruction.target, data: instruction.data.map(replaced)))
        }
    }
    return element
}
