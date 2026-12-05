public import W3C

extension W3C.XML {

    public struct Encode: Sendable {

        public let document: Document

        @usableFromInline
        internal init(_ document: Document) {
            self.document = document
        }
    }
}

extension W3C.XML.Encode {

    @inlinable
    public func callAsFunction(options: W3C.XML.Options = W3C.XML.Options()) -> [UInt8] {
        var buffer: [UInt8] = []
        callAsFunction(into: &buffer, options: options)
        return buffer
    }

    @inlinable
    public func callAsFunction<Buffer: RangeReplaceableCollection>(
        into buffer: inout Buffer,
        options: W3C.XML.Options = W3C.XML.Options()
    ) where Buffer.Element == UInt8 {
        var encoder = W3C.XML.Encoder(options: options)
        encoder.encode(document, into: &buffer)
    }
}

extension W3C.XML.Document {

    public var encode: W3C.XML.Encode {
        W3C.XML.Encode(self)
    }
}

extension W3C.XML.Element {

    @inlinable
    public func encode(options: W3C.XML.Options = W3C.XML.Options()) -> [UInt8] {
        var buffer: [UInt8] = []
        var encoder = W3C.XML.Encoder(options: options)
        encoder.encodeElement(self, into: &buffer)
        return buffer
    }

    @inlinable
    public func encode<Buffer: RangeReplaceableCollection>(
        into buffer: inout Buffer,
        options: W3C.XML.Options = W3C.XML.Options()
    ) where Buffer.Element == UInt8 {
        var encoder = W3C.XML.Encoder(options: options)
        encoder.encodeElement(self, into: &buffer)
    }
}
