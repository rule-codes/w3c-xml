import Cardinal
public import Cursor
import Machine
import Machine_Parser
import Parser
public import W3C

extension W3C.XML.Parse {

    @usableFromInline
    struct RecordedTextContent<Input: Cursor.`Protocol`>: Parser::Parsing
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {

        @usableFromInline let failure: TextFailure

        @usableFromInline
        init(failure: TextFailure) {
            self.failure = failure
        }
    }
}

extension W3C.XML.Parse.RecordedTextContent {

    @usableFromInline typealias Output = String
    @usableFromInline typealias Failure = W3C.XML.Parse.Error

    @usableFromInline
    func parse(_ input: inout Input) throws(Failure) -> String {
        do throws(Failure) {
            return try W3C.XML.Parse.NonEmptyTextContent<Input>().parse(&input)
        } catch .expected("text content") {
            throw .expected("text content")
        } catch {
            if failure.error == nil { failure.error = error }
            throw error
        }
    }
}
