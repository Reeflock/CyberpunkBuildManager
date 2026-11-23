// ============================================================================
// Cyberpunk Build Manager - Compact Build Code Codec (CBM2)
// Language: Redscript (.reds)
// Path: r6\scripts\CyberpunkBuildManager\Core\BuildCodeCodec.reds
// ============================================================================

module CyberpunkBuildManager.Core

public class BuildCodeCodec {

    // ------------------------------------------------------------------------
    // CRC-32 Checksum (IEEE 802.3 direct linear bitwise)
    // ------------------------------------------------------------------------
    public static func CalculateCRC32(bytes: array<Int32>) -> Uint32 {
        let poly: Uint32 = 3988292384u; // 0xEDB88320
        let crc: Uint32 = 4294967295u;  // 0xFFFFFFFF
        let count: Int32 = ArraySize(bytes);
        let i: Int32 = 0;
        while i < count {
            let b: Uint32 = Cast<Uint32>(bytes[i] & 255);
            crc = crc ^ b;
            let j: Int32 = 0;
            while j < 8 {
                if (crc & 1u) != 0u {
                    crc = poly ^ (crc / 2u);
                } else {
                    crc = crc / 2u;
                }
                j += 1;
            }
            i += 1;
        }
        return crc ^ 4294967295u;
    }

    public static func CalculateStringCRC32(str: String) -> Uint32 {
        let bytes: array<Int32>;
        let len: Int32 = StrLen(str);
        let i: Int32 = 0;
        while i < len {
            let ch: String = StrMid(str, i, 1);
            ArrayPush(bytes, BuildCodeCodec.CharToAscii(ch));
            i += 1;
        }
        return BuildCodeCodec.CalculateCRC32(bytes);
    }

    // ------------------------------------------------------------------------
    // URL-Safe Base64 Alphabet: A-Z, a-z, 0-9, -, _
    // ------------------------------------------------------------------------
    public static func GetBase64Chars() -> String {
        return "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_";
    }

    public static func Base64Val(ch: String) -> Int32 {
        let chars: String = BuildCodeCodec.GetBase64Chars();
        let idx: Int32 = StrFindFirst(chars, ch);
        return idx;
    }

    public static func EncodeBase64(bytes: array<Int32>) -> String {
        let chars: String = BuildCodeCodec.GetBase64Chars();
        let result: String = "";
        let count: Int32 = ArraySize(bytes);
        let i: Int32 = 0;

        while i < count {
            let b0: Int32 = bytes[i];
            let b1: Int32 = (i + 1 < count) ? bytes[i + 1] : 0;
            let b2: Int32 = (i + 2 < count) ? bytes[i + 2] : 0;
            let remaining: Int32 = count - i;

            let c0: Int32 = b0 / 4;
            let c1: Int32 = ((b0 % 4) * 16) + (b1 / 16);
            result += StrMid(chars, c0, 1);
            result += StrMid(chars, c1, 1);

            if remaining > 1 {
                let c2: Int32 = ((b1 % 16) * 4) + (b2 / 64);
                result += StrMid(chars, c2, 1);
            }
            if remaining > 2 {
                let c3: Int32 = b2 % 64;
                result += StrMid(chars, c3, 1);
            }

            i += 3;
        }
        return result;
    }

    public static func DecodeBase64(str: String) -> array<Int32> {
        let bytes: array<Int32>;
        let len: Int32 = StrLen(str);
        let i: Int32 = 0;

        while i < len {
            let remLen: Int32 = len - i;
            let v0: Int32 = BuildCodeCodec.Base64Val(StrMid(str, i, 1));
            let v1: Int32 = (remLen > 1) ? BuildCodeCodec.Base64Val(StrMid(str, i + 1, 1)) : 0;
            let v2: Int32 = (remLen > 2) ? BuildCodeCodec.Base64Val(StrMid(str, i + 2, 1)) : 0;
            let v3: Int32 = (remLen > 3) ? BuildCodeCodec.Base64Val(StrMid(str, i + 3, 1)) : 0;

            if v0 < 0 || v1 < 0 {
                // Invalid character encountered
                return bytes;
            }

            let b0: Int32 = (v0 * 4) + (v1 / 16);
            ArrayPush(bytes, b0);

            if remLen > 2 && v2 >= 0 {
                let b1: Int32 = ((v1 % 16) * 16) + (v2 / 4);
                ArrayPush(bytes, b1);
            }
            if remLen > 3 && v3 >= 0 {
                let b2: Int32 = ((v2 % 4) * 64) + v3;
                ArrayPush(bytes, b2);
            }

            i += 4;
        }
        return bytes;
    }

    // ------------------------------------------------------------------------
    // Hex Helpers
    // ------------------------------------------------------------------------
    public static func Uint32ToHex(val: Uint32) -> String {
        if val == 0u {
            return "0";
        }
        let hexChars: String = "0123456789abcdef";
        let res: String = "";
        let v: Uint32 = val;
        while v > 0u {
            let rem: Int32 = Cast<Int32>(v % 16u);
            res = StrMid(hexChars, rem, 1) + res;
            v = v / 16u;
        }
        return res;
    }

    public static func Uint32ToHexPadded(val: Uint32, digits: Int32) -> String {
        let h: String = BuildCodeCodec.Uint32ToHex(val);
        while StrLen(h) < digits {
            h = "0" + h;
        }
        return h;
    }

    public static func HexToUint32(hexStr: String) -> Uint32 {
        let val: Uint64 = ParseUint64(hexStr, 16);
        return Cast<Uint32>(val);
    }

    public static func Uint64ToHex(val: Uint64) -> String {
        if val == 0ul {
            return "0";
        }
        let hexChars: String = "0123456789abcdef";
        let res: String = "";
        let v: Uint64 = val;
        while v > 0ul {
            let rem: Int32 = Cast<Int32>(v % 16ul);
            res = StrMid(hexChars, rem, 1) + res;
            v = v / 16ul;
        }
        return res;
    }

    public static func Uint64ToHexPadded(val: Uint64, digits: Int32) -> String {
        let h: String = BuildCodeCodec.Uint64ToHex(val);
        while StrLen(h) < digits {
            h = "0" + h;
        }
        return h;
    }

    public static func HexToUint64(hexStr: String) -> Uint64 {
        return ParseUint64(hexStr, 16);
    }

    // Fast ASCII mapper for basic characters
    public static func CharToAscii(ch: String) -> Int32 {
        let ascii: String = " !\"#$%&'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~";
        let pos: Int32 = StrFindFirst(ascii, ch);
        if pos >= 0 {
            return 32 + pos;
        }
        return 63; // '?'
    }

    public static func AsciiToChar(code: Int32) -> String {
        let ascii: String = " !\"#$%&'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~";
        if code >= 32 && code <= 126 {
            return StrMid(ascii, code - 32, 1);
        }
        return "_";
    }
}
