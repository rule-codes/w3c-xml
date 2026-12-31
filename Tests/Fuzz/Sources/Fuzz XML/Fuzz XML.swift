import Fuzz_Support
import Memory_Peak_Test_Support
import W3C_XML

/// Reads a document as a tree, within a fixed multiple of the size of the input and of what its entities may stand
/// for. What was read is written, plain and with other options, and reads back as the same document.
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
    let written: [UInt8]
    do throws(W3C.XML.Encode.Error) {
        written = try document.encode(options: options)
    } catch {
        fatalError("a document that was read is not written: \(error)")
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
