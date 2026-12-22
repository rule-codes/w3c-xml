import Testing

@testable import W3C_XML

enum `W3C.XML.isNameChar Tests` {}

extension `W3C.XML.isNameChar Tests` {
    @Suite
    struct `Names and characters` {
        static func scalars(_ values: [UInt32]) -> [Unicode.Scalar] {
            values.compactMap(Unicode.Scalar.init)
        }

        static let starting: [UInt32] = [
            0x3A, 0x41, 0x5A, 0x5F, 0x61, 0x7A, 0xC0, 0xD6, 0xD8, 0xF6, 0xF8, 0x2FF, 0x370, 0x37D, 0x37F, 0x1FFF,
            0x200C, 0x200D, 0x2070, 0x218F, 0x2C00, 0x2FEF, 0x3001, 0xD7FF, 0xF900, 0xFDCF, 0xFDF0, 0xFFFD, 0x10000, 0xEFFFF,
        ]

        static let following: [UInt32] = [0x2D, 0x2E, 0x30, 0x39, 0xB7, 0x300, 0x36F, 0x203F, 0x2040]

        @Test
        func `every range that starts a name is in both name productions`() {
            #expect(Self.scalars(Self.starting).allSatisfy(W3C.XML.isNameStartChar))
            #expect(Self.scalars(Self.starting).allSatisfy(W3C.XML.isNameChar))
        }

        @Test
        func `a character that only follows does not start a name`() {
            #expect(Self.scalars(Self.following).allSatisfy(W3C.XML.isNameChar))
            #expect(!Self.scalars(Self.following).contains(where: W3C.XML.isNameStartChar))
        }

        @Test
        func `the code points around the ranges are in no name`() {
            let outside: [UInt32] = [
                0x20, 0x2C, 0x2F, 0x3B, 0x40, 0x5B, 0x60, 0x7B, 0xBF, 0xD7, 0xF7, 0x37E, 0x2000, 0x2041, 0x2190, 0x2BFF, 0x2FF0, 0x3000,
                0xE000, 0xF8FF, 0xFDD0, 0xFDEF, 0xFFFE, 0xF0000,
            ]
            #expect(!Self.scalars(outside).contains(where: W3C.XML.isNameStartChar))
            #expect(!Self.scalars(outside).contains(where: W3C.XML.isNameChar))
        }

        @Test
        func `a character is one of production 2`() {
            #expect(Self.scalars([0x9, 0xA, 0xD, 0x20, 0xD7FF, 0xE000, 0xFFFD, 0x10000, 0x10FFFF]).allSatisfy(W3C.XML.isChar))
            #expect(!Self.scalars([0x0, 0x8, 0xB, 0xC, 0xE, 0x1F, 0xFFFE, 0xFFFF]).contains(where: W3C.XML.isChar))
        }

        @Test
        func `a numeric reference names a character in decimal or hexadecimal`() {
            let accepted = ["9", "10", "13", "65", "x41", "x6A", "x6a", "xD7FF", "xE000", "xFFFD", "x10000", "x10FFFF"]
            #expect(accepted.map(W3C.XML.Entity.numeric).map { $0?.value } == [9, 10, 13, 65, 0x41, 0x6A, 0x6A, 0xD7FF, 0xE000, 0xFFFD, 0x10000, 0x10FFFF])
        }

        @Test
        func `a numeric reference to no character is refused`() {
            let refused = ["", "0", "8", "1a", "x", "xG", "x0", "xD800", "xFFFF", "x110000", "99999999999"]
            #expect(refused.compactMap(W3C.XML.Entity.numeric).isEmpty)
        }
    }
}
