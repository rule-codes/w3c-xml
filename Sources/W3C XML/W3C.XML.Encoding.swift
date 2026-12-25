import Byte
import Cursor
import Parser
public import W3C

extension W3C.XML {

    public enum Encoding: Sendable, Hashable {

        case utf8

        case utf16be

        case utf16le

        case iso8859_1

        case ascii
    }
}

extension W3C.XML.Encoding {

    public init(of entity: W3C.XML.Parse.ByteInput) throws(W3C.XML.Parse.Error.Reason) {
        let bytes = entity.prefix(4)
        let head = bytes.reduce(UInt32(0)) { $0 << 8 | UInt32($1.bitPattern) } << (8 * UInt32(4 - bytes.count))

        if bytes.count == 4 {
            switch head {
            case 0x0000_FEFF, 0xFFFE_0000, 0x0000_FFFE, 0xFEFF_0000,
                0x0000_003C, 0x3C00_0000, 0x0000_3C00, 0x003C_0000:
                throw .unsupportedEncoding("ISO-10646-UCS-4")

            case 0x4C6F_A794:
                throw .unsupportedEncoding("EBCDIC")

            default:
                break
            }
        }

        if head >> 8 == 0xEF_BBBF {
            try self.init(of: entity.dropFirst(3), found: .utf8, isMarked: true)
        } else if head >> 16 == 0xFEFF {
            try self.init(of: entity.dropFirst(2), found: .utf16be, isMarked: true)
        } else if head >> 16 == 0xFFFE {
            try self.init(of: entity.dropFirst(2), found: .utf16le, isMarked: true)
        } else if head == 0x003C_003F {
            try self.init(of: entity, found: .utf16be, isMarked: false)
        } else if head == 0x3C00_3F00 {
            try self.init(of: entity, found: .utf16le, isMarked: false)
        } else {
            try self.init(of: entity, found: .utf8, isMarked: false)
        }
    }

    private init(
        of text: W3C.XML.Parse.ByteInput,
        found: Self,
        isMarked: Bool
    ) throws(W3C.XML.Parse.Error.Reason) {
        if found == .utf8, !Self.namesEncoding(text) {
            self = found
            return
        }
        var opening = found.opening(of: text)
        var name: String?
        if W3C.XML.Declaration.opens(opening) {
            do throws(W3C.XML.Parse.Error.Reason) {
                name = try W3C.XML.Parse.XMLDeclaration<ArraySlice<Byte>>().parse(&opening).encoding
            } catch {
                name = nil
            }
        }
        guard let name else {
            guard isMarked || found == .utf8 else {
                throw .encodingMismatch(stated: "UTF-8", found: found)
            }
            self = found
            return
        }

        let stated: Self
        switch name.lowercased() {
        case "utf-8", "csutf8":
            stated = .utf8

        case "utf-16", "csutf16":
            guard found == .utf16be || found == .utf16le else { throw .encodingMismatch(stated: name, found: found) }
            stated = found

        case "utf-16be", "csutf16be":
            stated = .utf16be

        case "utf-16le", "csutf16le":
            stated = .utf16le

        case "iso-8859-1", "iso_8859-1", "iso-ir-100", "latin1", "l1", "ibm819", "cp819", "csisolatin1":
            stated = .iso8859_1

        case "us-ascii", "ascii", "iso646-us", "iso-ir-6", "us", "ibm367", "cp367", "csascii":
            stated = .ascii

        default:
            throw .unsupportedEncoding(name)
        }

        let isOneBytePerCharacter = stated == .iso8859_1 || stated == .ascii
        guard stated == found || isOneBytePerCharacter && found == .utf8 && !isMarked else {
            throw .encodingMismatch(stated: name, found: found)
        }
        self = stated
    }

    private static func namesEncoding(_ text: W3C.XML.Parse.ByteInput) -> Bool {
        var window: UInt64 = 0
        for byte in text {
            let value = byte.bitPattern
            if value == 0x3E { return false }
            window = window << 8 | UInt64(value)
            if window == 0x656E_636F_6469_6E67 { return true }
        }
        return false
    }

    private func opening(of text: W3C.XML.Parse.ByteInput) -> W3C.XML.Parse.ByteInput {
        guard self == .utf16be || self == .utf16le else { return text }
        var opening: [Byte] = []
        for unit in units(of: text) {
            guard unit < 0x80 else { break }
            let byte = Byte(bitPattern: UInt8(truncatingIfNeeded: unit))
            opening.append(byte)
            if byte == ASCII.Code.greaterThanSign.byte { break }
        }
        return ArraySlice(opening)
    }

    func units(of bytes: W3C.XML.Parse.ByteInput) -> some Swift::Sequence<UInt16> {
        let high = self == .utf16be ? bytes.startIndex : bytes.startIndex + 1
        let low = self == .utf16be ? bytes.startIndex + 1 : bytes.startIndex
        return (0..<bytes.count / 2).lazy.map { index in
            UInt16(bytes[high + 2 * index].bitPattern) << 8 | UInt16(bytes[low + 2 * index].bitPattern)
        }
    }
}
