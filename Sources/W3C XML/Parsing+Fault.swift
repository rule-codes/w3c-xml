import Byte
import Parser
import W3C

extension Parser::Parsing where Input == ArraySlice<Byte>, Failure == W3C.XML.Parse.Error.Reason {

    func parse(locating input: inout Input) throws(W3C.XML.Parse.Fault) -> Output {
        do throws(Failure) {
            return try parse(&input)
        } catch {
            throw W3C.XML.Parse.Fault(reason: error, offset: input.startIndex)
        }
    }
}
