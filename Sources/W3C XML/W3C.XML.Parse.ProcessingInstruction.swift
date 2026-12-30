public import Cursor
import Parser
public import W3C

extension W3C.XML.Parse {

    public struct ProcessingInstruction<Input: Cursor.`Protocol`>: Parser::Parsing, Sendable
    where Input: Sendable, Input.Element == Byte, Input.Failure == Never {

        public let namespaces: W3C.XML.Namespace.Processing

        @inlinable
        public init(namespaces: W3C.XML.Namespace.Processing = .checked) {
            self.namespaces = namespaces
        }
    }
}

extension W3C.XML.Parse.ProcessingInstruction {

    public typealias Output = W3C.XML.Instruction
    public typealias Failure = W3C.XML.Parse.Error.Reason

    @inlinable
    public func parse(_ input: inout Input) throws(Failure) -> Output {

        try W3C.XML.Parse.expectLiteral(&input, "<?")

        let start = input.checkpoint
        let target = try W3C.XML.Parse.Name<Input>().parse(&input)

        if target.qualified.lowercased() == "xml" {
            input.seek(to: start)
            throw .expected("processing instruction target (not 'xml')")
        }

        if namespaces == .checked, target.prefix != nil {
            input.seek(to: start)
            throw .namespaceConstraint(.noColon, name: target.qualified)
        }

        var data: String? = nil

        if let byte = input.xmlPeek(), W3C.XML.isWhitespace(byte) {
            W3C.XML.Parse.Whitespace<Input>().parse(&input)

            var bytes: [Byte] = []

            while true {
                guard let byte = input.xmlPeek() else {
                    throw .unexpectedEndOfInput(expected: "?>")
                }

                if byte == ASCII.Code.questionMark.byte {
                    _ = input.next()
                    if input.xmlPeek() == ASCII.Code.greaterThanSign.byte {
                        _ = input.next()
                        if !bytes.isEmpty {
                            data = String(decoding: bytes, as: UTF8.self)
                        }
                        return W3C.XML.Instruction(target: target.qualified, data: data)
                    }

                    bytes.append(ASCII.Code.questionMark.byte)
                    continue
                }
                bytes.append(try input.xmlTake(expected: "character"))
            }
        }

        try W3C.XML.Parse.expectLiteral(&input, "?>")

        return W3C.XML.Instruction(target: target.qualified, data: nil)
    }
}

extension W3C.XML.Parse.ProcessingInstruction: Swift.Equatable where Input: Swift.Equatable {}
extension W3C.XML.Parse.ProcessingInstruction: Swift.Hashable where Input: Swift.Hashable {}
