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
    public func callAsFunction(options: W3C.XML.Options = W3C.XML.Options()) throws(Error) -> [UInt8] {
        var buffer: [UInt8] = []
        try callAsFunction(into: &buffer, options: options)
        return buffer
    }

    @inlinable
    public func callAsFunction<Buffer: RangeReplaceableCollection>(
        into buffer: inout Buffer,
        options: W3C.XML.Options = W3C.XML.Options()
    ) throws(Error) where Buffer.Element == UInt8 {
        var encoder = W3C.XML.Encoder(options: options)
        try encoder.encode(document, into: &buffer)
    }
}

extension W3C.XML.Document {

    public var encode: W3C.XML.Encode {
        W3C.XML.Encode(self)
    }
}

extension W3C.XML.Element {

    @inlinable
    public func encode(options: W3C.XML.Options = W3C.XML.Options()) throws(W3C.XML.Encode.Error) -> [UInt8] {
        var buffer: [UInt8] = []
        var encoder = W3C.XML.Encoder(options: options)
        try encoder.encodeElement(self, into: &buffer)
        return buffer
    }

}

extension W3C.XML.Encode: Swift.Equatable {}
extension W3C.XML.Encode: Swift.Hashable {}
