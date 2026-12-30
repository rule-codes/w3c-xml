# w3c-xml

An independent implementation of W3C XML. Not affiliated with, endorsed by or certified by the W3C.

Use this package when you need to read an XML document into a tree of elements, or write such a tree back out as UTF-8 bytes.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/w3c-xml", branch: "main")`
- `.product(name: "W3C XML", package: "w3c-xml")`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `W3C XML` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### W3C_XML

- `W3C.XML` (enum)
- `W3C.XML.Attribute` (struct)
- `W3C.XML.Content` (enum)
- `W3C.XML.Declaration` (struct)
- `W3C.XML.Declaration.Version` (enum)
- `W3C.XML.Doctype` (struct)
- `W3C.XML.Document` (struct)
- `W3C.XML.Document.Parser` (struct)
- `W3C.XML.Document.Parser.Failure` (typealias)
- `W3C.XML.Document.Parser.Input` (typealias)
- `W3C.XML.Element` (struct)
- `W3C.XML.Encode` (struct)
- `W3C.XML.Encode.Error` (enum)
- `W3C.XML.Encoding` (enum)
- `W3C.XML.Entity` (enum)
- `W3C.XML.Entity.Limits` (struct)
- `W3C.XML.Event` (enum)
- `W3C.XML.Instruction` (struct)
- `W3C.XML.Name` (struct)
- `W3C.XML.Name.Error` (enum)
- `W3C.XML.Namespace` (struct)
- `W3C.XML.Namespace.Constraint` (enum)
- `W3C.XML.Namespace.Processing` (enum)
- `W3C.XML.Namespace.Scope` (struct)
- `W3C.XML.Options` (struct)
- `W3C.XML.Options.EmptyElementForm` (enum)
- `W3C.XML.Parse` (enum)
- `W3C.XML.Parse.Attribute` (struct)
- `W3C.XML.Parse.Attribute.Failure` (typealias)
- `W3C.XML.Parse.Attribute.Output` (typealias)
- `W3C.XML.Parse.ByteInput` (typealias)
- `W3C.XML.Parse.CDATASection` (struct)
- `W3C.XML.Parse.CDATASection.Failure` (typealias)
- `W3C.XML.Parse.CDATASection.Output` (typealias)
- `W3C.XML.Parse.CharData` (struct)
- `W3C.XML.Parse.CharData.Failure` (typealias)
- `W3C.XML.Parse.CharData.Output` (typealias)
- `W3C.XML.Parse.Comment` (struct)
- `W3C.XML.Parse.Comment.Failure` (typealias)
- `W3C.XML.Parse.Comment.Output` (typealias)
- `W3C.XML.Parse.Doctype` (struct)
- `W3C.XML.Parse.Doctype.Failure` (typealias)
- `W3C.XML.Parse.Doctype.Output` (typealias)
- `W3C.XML.Parse.Error` (struct)
- `W3C.XML.Parse.Error.Reason` (enum)
- `W3C.XML.Parse.Name` (struct)
- `W3C.XML.Parse.Name.Failure` (typealias)
- `W3C.XML.Parse.Name.Output` (typealias)
- `W3C.XML.Parse.ProcessingInstruction` (struct)
- `W3C.XML.Parse.ProcessingInstruction.Failure` (typealias)
- `W3C.XML.Parse.ProcessingInstruction.Output` (typealias)
- `W3C.XML.Parse.Reference` (struct)
- `W3C.XML.Parse.Reference.Failure` (typealias)
- `W3C.XML.Parse.Reference.Output` (typealias)
- `W3C.XML.Parse.RequiredWhitespace` (struct)
- `W3C.XML.Parse.RequiredWhitespace.Failure` (typealias)
- `W3C.XML.Parse.RequiredWhitespace.Output` (typealias)
- `W3C.XML.Parse.TextContent` (struct)
- `W3C.XML.Parse.TextContent.Failure` (typealias)
- `W3C.XML.Parse.TextContent.Output` (typealias)
- `W3C.XML.Parse.Whitespace` (struct)
- `W3C.XML.Parse.Whitespace.Failure` (typealias)
- `W3C.XML.Parse.Whitespace.Output` (typealias)
- `W3C.XML.Parse.XMLDeclaration` (struct)
- `W3C.XML.Parse.XMLDeclaration.Failure` (typealias)
- `W3C.XML.Parse.XMLDeclaration.Output` (typealias)
- `W3C.XML.Reader` (struct)
