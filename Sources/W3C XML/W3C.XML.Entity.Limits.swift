public import W3C

extension W3C.XML.Entity {

    public struct Limits: Sendable, Hashable {

        public var depth: Int

        public var expandedBytes: Int

        @inlinable
        public init() {
            self.depth = 16
            self.expandedBytes = 1 << 22
        }
    }
}

extension W3C.XML.Entity.Limits {

    func count(_ bytes: Int, into total: inout Int) throws(W3C.XML.Parse.Error.Reason) {
        let sum = total.addingReportingOverflow(bytes)
        guard !sum.overflow, sum.partialValue <= expandedBytes else {
            throw .entityExpansionExceeded(limit: expandedBytes)
        }
        total = sum.partialValue
    }
}
