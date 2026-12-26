import Byte
public import Cardinal
import Cursor
import Parser
public import W3C

extension W3C.XML {

    public static func fragment(
        _ string: String,
        depth: Cardinal = 10000,
        namespaces: Namespace.Processing = .unchecked
    ) throws(Parse.Error) -> Element {
        var source = Parse.Source(ArraySlice([Byte](utf8: String(string))))

        do throws(Parse.Fault) {
            try source.read(as: .utf8)
            var input = source.text
            Parse.Whitespace<ArraySlice<Byte>>().parse(&input)
            return try Parse.element(&input, depth: Int(clamping: depth), namespaces: namespaces)
        } catch {
            throw source.error(error)
        }
    }
}
