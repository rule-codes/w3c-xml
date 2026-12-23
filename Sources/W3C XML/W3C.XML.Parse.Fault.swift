import W3C

extension W3C.XML.Parse {

    struct Fault: Swift::Error {

        let reason: Error.Reason

        let offset: Int

        var opening: Int?
    }
}
