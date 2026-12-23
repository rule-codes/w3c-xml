import Byte
public import Cardinal
import Parser
public import W3C

extension W3C.XML {

    public static func fragment(
        _ string: String,
        depth: Cardinal = 10000
    ) throws(Parse.Error) -> Element {
        var input = ArraySlice([Byte](utf8: String(string)))
        let source = Parse.Source(input)
        Parse.Whitespace<ArraySlice<Byte>>().parse(&input)

        do throws(Parse.Fault) {
            return try Parse.element(&input, depth: Int(clamping: depth))
        } catch {
            throw source.error(error)
        }
    }
}
