// ============================================================================
// Cyberpunk Build Manager - Atomic Build Code Validator & Deserializer
// Language: Redscript (.reds)
// Path: r6\scripts\CyberpunkBuildManager\Core\BuildCodeValidator.reds
// ============================================================================

module CyberpunkBuildManager.Core

public class BuildImportResult extends IScriptable {
    public let success: Bool;
    public let errorCode: Int32;
    // 0 = SUCCESS
    // 1 = SUCCESS_WITH_MISSING_ITEMS (Valid code, but some items missing in local game depot/mods)
    // 2 = ERR_EMPTY_STRING
    // 3 = ERR_BAD_HEADER (Not a CBM2 build code)
    // 4 = ERR_TRUNCATED_PAYLOAD (Payload length mismatch)
    // 5 = ERR_CHECKSUM_MISMATCH (CRC-32 mismatch: corrupted or altered characters)
    // 6 = ERR_MALFORMED_DATA (Failed to decode Base64 or byte alignment error)
    // 7 = ERR_UNSUPPORTED_VERSION (Header indicates future version)
    public let errorMessage: String;
    public let missingItemsCount: Int32;
    public let missingItemNames: array<String>;
    public let candidatePreset: ref<BuildPreset>;

    public func IsSuccess() -> Bool {
        return this.success;
    }

    public func HasMissingItems() -> Bool {
        return this.missingItemsCount > 0;
    }
}

public class BuildCodeValidator {

    public static func Clamp(val: Int32, minVal: Int32, maxVal: Int32) -> Int32 {
        if val < minVal { return minVal; }
        if val > maxVal { return maxVal; }
        return val;
    }

    // ------------------------------------------------------------------------
    // Input Sanitization: Strip whitespace, newlines, and markdown backticks
    // ------------------------------------------------------------------------
    public static func SanitizeInput(raw: String) -> String {
        // Strip every occurrence, including repeated delimiters in fenced pastes.
        let clean: String = BuildCodeValidator.StripAll(raw, "`");
        clean = BuildCodeValidator.StripAll(clean, "\r");
        clean = BuildCodeValidator.StripAll(clean, "\n");
        clean = BuildCodeValidator.StripAll(clean, "\t");
        clean = BuildCodeValidator.StripAll(clean, " ");
        return clean;
    }

    private static func StripAll(raw: String, separator: String) -> String {
        if StrFindFirst(raw, separator) < 0 { return raw; }
        let clean: String = "";
        for part in StrSplit(raw, separator) {
            clean += part;
        }
        return clean;
    }

    // ------------------------------------------------------------------------
    // Byte Helper: Uint64 to 8 bytes and back
    // ------------------------------------------------------------------------
    public static func PushUint64Bytes(out bytes: array<Int32>, val: Uint64) {
        let v: Uint64 = val;
        let b0: Int32 = Cast<Int32>((v / 72057594037927936ul) & 255ul); // >> 56
        let b1: Int32 = Cast<Int32>((v / 281474976710656ul) & 255ul);   // >> 48
        let b2: Int32 = Cast<Int32>((v / 1099511627776ul) & 255ul);     // >> 40
        let b3: Int32 = Cast<Int32>((v / 4294967296ul) & 255ul);       // >> 32
        let b4: Int32 = Cast<Int32>((v / 16777216ul) & 255ul);         // >> 24
        let b5: Int32 = Cast<Int32>((v / 65536ul) & 255ul);            // >> 16
        let b6: Int32 = Cast<Int32>((v / 256ul) & 255ul);              // >> 8
        let b7: Int32 = Cast<Int32>(v & 255ul);
        ArrayPush(bytes, b0);
        ArrayPush(bytes, b1);
        ArrayPush(bytes, b2);
        ArrayPush(bytes, b3);
        ArrayPush(bytes, b4);
        ArrayPush(bytes, b5);
        ArrayPush(bytes, b6);
        ArrayPush(bytes, b7);
    }

    public static func ReadUint64Bytes(bytes: array<Int32>, offset: Int32) -> Uint64 {
        if offset + 8 > ArraySize(bytes) {
            return 0ul;
        }
        let v: Uint64 = 0ul;
        let i: Int32 = 0;
        while i < 8 {
            let b: Uint64 = Cast<Uint64>(bytes[offset + i] & 255);
            v = (v * 256ul) + b;
            i += 1;
        }
        return v;
    }

    // ------------------------------------------------------------------------
    // Serialization: Pack BuildPreset into CBM2 String
    // Format: CBM2:<LenHex>:<PayloadBase64>:<CRC32Hex>
    // ------------------------------------------------------------------------
    public static func PackPreset(preset: ref<BuildPreset>) -> String {
        if !IsDefined(preset) {
            return "";
        }

        let bytes: array<Int32>;

        // 1. Header (2 bytes)
        ArrayPush(bytes, 3); // Version 3
        let flags: Int32 = 0;
        if preset.HasWeapons() { flags = flags | 1; }
        if preset.HasQuickhacks() { flags = flags | 2; }
        ArrayPush(bytes, flags);

        // 2. Preset Name (1 + N bytes, max 24 chars)
        let nameStr: String = preset.GetPresetName();
        if StrLen(nameStr) > 24 {
            nameStr = StrMid(nameStr, 0, 24);
        }
        let nameLen: Int32 = StrLen(nameStr);
        ArrayPush(bytes, nameLen);
        let nIdx: Int32 = 0;
        while nIdx < nameLen {
            ArrayPush(bytes, BuildCodeCodec.CharToAscii(StrMid(nameStr, nIdx, 1)));
            nIdx += 1;
        }

        // 3. Timestamp (3 bytes: Days mod 255, Hours 0-23, Mins 0-59)
        ArrayPush(bytes, 0); // Day placeholder
        ArrayPush(bytes, 0); // Hour placeholder
        ArrayPush(bytes, 0); // Min placeholder

        // 4. Attributes (5 bytes)
        ArrayPush(bytes, BuildCodeValidator.Clamp(preset.body, 3, 20));
        ArrayPush(bytes, BuildCodeValidator.Clamp(preset.reflexes, 3, 20));
        ArrayPush(bytes, BuildCodeValidator.Clamp(preset.technicalAbility, 3, 20));
        ArrayPush(bytes, BuildCodeValidator.Clamp(preset.intelligence, 3, 20));
        ArrayPush(bytes, BuildCodeValidator.Clamp(preset.cool, 3, 20));

        // 5. Capacity (4 bytes: Used high/low, Max high/low)
        let usedCap: Int32 = BuildCodeValidator.Clamp(preset.cyberwareCapacity, 0, 65535);
        let maxCap: Int32 = BuildCodeValidator.Clamp(preset.maxCyberwareCapacity, 0, 65535);
        ArrayPush(bytes, usedCap / 256);
        ArrayPush(bytes, usedCap % 256);
        ArrayPush(bytes, maxCap / 256);
        ArrayPush(bytes, maxCap % 256);

        // 6. Primary Perks (Count + 3 bytes per perk)
        let perkCount: Int32 = BuildCodeValidator.Clamp(ArraySize(preset.perks), 0, 255);
        ArrayPush(bytes, perkCount);
        let pIdx: Int32 = 0;
        while pIdx < perkCount {
            let p: SNewPerk = preset.perks[pIdx];
            let pTypeInt: Int32 = EnumInt(p.type);
            ArrayPush(bytes, pTypeInt / 256);
            ArrayPush(bytes, pTypeInt % 256);
            ArrayPush(bytes, BuildCodeValidator.Clamp(p.currLevel, 0, 3));
            pIdx += 1;
        }

        // 7. Relic Perks (Count + 3 bytes per perk)
        let relicCount: Int32 = BuildCodeValidator.Clamp(ArraySize(preset.relicPerks), 0, 255);
        ArrayPush(bytes, relicCount);
        let rIdx: Int32 = 0;
        while rIdx < relicCount {
            let rp: SNewPerk = preset.relicPerks[rIdx];
            let rpTypeInt: Int32 = EnumInt(rp.type);
            ArrayPush(bytes, rpTypeInt / 256);
            ArrayPush(bytes, rpTypeInt % 256);
            ArrayPush(bytes, BuildCodeValidator.Clamp(rp.currLevel, 0, 3));
            rIdx += 1;
        }

        // 8. Cyberware (Count + 10 bytes per item: 1 area byte + 1 slot byte + 8 hash)
        let cwCount: Int32 = BuildCodeValidator.Clamp(ArraySize(preset.cyberware), 0, 255);
        ArrayPush(bytes, cwCount);
        let cwIdx: Int32 = 0;
        while cwIdx < cwCount {
            let cw: ref<PresetCyberwareItem> = preset.cyberware[cwIdx];
            ArrayPush(bytes, EnumInt(cw.area) & 255);
            ArrayPush(bytes, cw.slotIndex & 255);
            let tdbid: TweakDBID = cw.RecordID();
            BuildCodeValidator.PushUint64Bytes(bytes, TDBID.ToNumber(tdbid));
            cwIdx += 1;
        }

        // 9. Weapons (Count + 9 bytes per weapon: 1 slot + 8 hash)
        let wCount: Int32 = BuildCodeValidator.Clamp(ArraySize(preset.weapons), 0, 255);
        ArrayPush(bytes, wCount);
        let wIdx: Int32 = 0;
        while wIdx < wCount {
            let w: ref<PresetWeaponItem> = preset.weapons[wIdx];
            ArrayPush(bytes, w.slotIndex & 255);
            let wTdbid: TweakDBID = ItemID.GetTDBID(w.itemID);
            BuildCodeValidator.PushUint64Bytes(bytes, TDBID.ToNumber(wTdbid));
            wIdx += 1;
        }

        // 10. Quickslots (Count + 9 bytes per quickslot: 1 type + 8 hash)
        let qCount: Int32 = BuildCodeValidator.Clamp(ArraySize(preset.quickslots), 0, 255);
        ArrayPush(bytes, qCount);
        let qIdx: Int32 = 0;
        while qIdx < qCount {
            let q: ref<PresetQuickslotItem> = preset.quickslots[qIdx];
            ArrayPush(bytes, q.slotType & 255);
            let qTdbid: TweakDBID = ItemID.GetTDBID(q.itemID);
            BuildCodeValidator.PushUint64Bytes(bytes, TDBID.ToNumber(qTdbid));
            qIdx += 1;
        }

        // 11. Quickhacks (Count + 8 bytes per program hash)
        let qhCount: Int32 = BuildCodeValidator.Clamp(ArraySize(preset.quickhacks), 0, 255);
        ArrayPush(bytes, qhCount);
        let qhIdx: Int32 = 0;
        while qhIdx < qhCount {
            BuildCodeValidator.PushUint64Bytes(bytes, TDBID.ToNumber(preset.quickhacks[qhIdx]));
            qhIdx += 1;
        }

        // Calculate CRC-32 over raw binary bytes
        let rawLen: Int32 = ArraySize(bytes);
        let crc: Uint32 = BuildCodeCodec.CalculateCRC32(bytes);

        // Encode binary buffer to Base64
        let b64: String = BuildCodeCodec.EncodeBase64(bytes);

        // Format Wire String: CBM3:<LenHex>:<PayloadBase64>:<CRC32Hex>
        let lenHex: String = BuildCodeCodec.Uint32ToHexPadded(Cast<Uint32>(rawLen), 4);
        let crcHex: String = BuildCodeCodec.Uint32ToHexPadded(crc, 8);

        return "CBM3:" + lenHex + ":" + b64 + ":" + crcHex;
    }

    // ------------------------------------------------------------------------
    // Atomic Validation & Parsing
    // ------------------------------------------------------------------------
    public static func ValidateAndParse(rawInput: String) -> ref<BuildImportResult> {
        let result: ref<BuildImportResult> = new BuildImportResult();

        // Step 1: Sanitize
        let clean: String = BuildCodeValidator.SanitizeInput(rawInput);
        if StrLen(clean) == 0 {
            result.success = false;
            result.errorCode = 2; // ERR_EMPTY_STRING
            result.errorMessage = "Clipboard is empty.";
            return result;
        }

        // Step 2: Minimum framing bounds check
        if StrLen(clean) < 16 {
            result.success = false;
            result.errorCode = 3; // ERR_BAD_HEADER
            result.errorMessage = "Input text is too short to be a valid build code.";
            return result;
        }

        if StrLen(clean) > 4096 {
            result.success = false;
            result.errorCode = 4; // ERR_TRUNCATED_PAYLOAD
            result.errorMessage = "Input text exceeds maximum safe size (4096 chars).";
            return result;
        }

        // Step 3: Header check
        let prefix: String = StrMid(clean, 0, 5);
        if !Equals(prefix, "CBM3:") {
            if Equals(StrMid(clean, 0, 5), "CBM2:") {
                result.success = false;
                result.errorCode = 7; // ERR_UNSUPPORTED_VERSION
                result.errorMessage = "Build code is from an older format version (CBM2). Please re-copy the code from the original build.";
                return result;
            }
            if Equals(StrMid(clean, 0, 4), "CBM4") || Equals(StrMid(clean, 0, 4), "CBM5") {
                result.success = false;
                result.errorCode = 7; // ERR_UNSUPPORTED_VERSION
                result.errorMessage = "Build code uses a newer format version. Please update Cyberpunk Build Manager.";
                return result;
            }
            result.success = false;
            result.errorCode = 3; // ERR_BAD_HEADER
            result.errorMessage = "Not a recognized Cyberpunk Build Manager code (missing 'CBM3:' header).";
            return result;
        }

        // Step 4: Token extraction
        let tokens: array<String> = StrSplit(clean, ":");
        if ArraySize(tokens) != 4 {
            result.success = false;
            result.errorCode = 3; // ERR_BAD_HEADER / Framing error
            result.errorMessage = "Malformed code framing (expected exactly 4 delimited sections).";
            return result;
        }

        let expectedLen: Int32 = Cast<Int32>(BuildCodeCodec.HexToUint32(tokens[1]));
        let b64Payload: String = tokens[2];
        let expectedCrc: Uint32 = BuildCodeCodec.HexToUint32(tokens[3]);

        // Step 5: Base64 decode
        let bytes: array<Int32> = BuildCodeCodec.DecodeBase64(b64Payload);
        let actualLen: Int32 = ArraySize(bytes);

        if actualLen != expectedLen || actualLen < 20 {
            result.success = false;
            result.errorCode = 4; // ERR_TRUNCATED_PAYLOAD
            result.errorMessage = "Code appears truncated or incomplete (expected " + ToString(expectedLen) + " bytes, got " + ToString(actualLen) + ").";
            return result;
        }

        // Step 6: CRC-32 Checksum Validation
        let computedCrc: Uint32 = BuildCodeCodec.CalculateCRC32(bytes);
        if computedCrc != expectedCrc {
            result.success = false;
            result.errorCode = 5; // ERR_CHECKSUM_MISMATCH
            result.errorMessage = "Checksum mismatch: one or more characters were modified, corrupted, or altered in transit.";
            return result;
        }

        // Step 7: Decoupled Semantic Parsing into Candidate Sandbox
        let candidate: ref<BuildPreset> = new BuildPreset();
        let ptr: Int32 = 0;

        // Version check
        let versionByte: Int32 = bytes[ptr]; ptr += 1;
        if versionByte != 3 {
            result.success = false;
            result.errorCode = 7;
            result.errorMessage = "Unsupported payload version (" + ToString(versionByte) + "). Expected version 3.";
            return result;
        }

        // Flags
        let flagsByte: Int32 = bytes[ptr]; ptr += 1;

        // Name
        let nameLen: Int32 = bytes[ptr]; ptr += 1;
        if nameLen < 0 || nameLen > 32 || ptr + nameLen > actualLen {
            result.success = false;
            result.errorCode = 6;
            result.errorMessage = "Invalid name encoding in payload.";
            return result;
        }
        let parsedName: String = "";
        let n: Int32 = 0;
        while n < nameLen {
            parsedName += BuildCodeCodec.AsciiToChar(bytes[ptr]);
            ptr += 1;
            n += 1;
        }
        candidate.SetPresetName(parsedName);

        // Timestamp (3 bytes)
        ptr += 3;
        candidate.SetTimestamp("Imported Code");

        // Attributes (5 bytes)
        candidate.body = BuildCodeValidator.Clamp(bytes[ptr], 3, 20); ptr += 1;
        candidate.reflexes = BuildCodeValidator.Clamp(bytes[ptr], 3, 20); ptr += 1;
        candidate.technicalAbility = BuildCodeValidator.Clamp(bytes[ptr], 3, 20); ptr += 1;
        candidate.intelligence = BuildCodeValidator.Clamp(bytes[ptr], 3, 20); ptr += 1;
        candidate.cool = BuildCodeValidator.Clamp(bytes[ptr], 3, 20); ptr += 1;

        // Capacity (4 bytes)
        let usedCapHigh: Int32 = bytes[ptr]; ptr += 1;
        let usedCapLow: Int32 = bytes[ptr]; ptr += 1;
        let maxCapHigh: Int32 = bytes[ptr]; ptr += 1;
        let maxCapLow: Int32 = bytes[ptr]; ptr += 1;
        candidate.cyberwareCapacity = BuildCodeValidator.Clamp((usedCapHigh * 256) + usedCapLow, 0, 65535);
        candidate.maxCyberwareCapacity = BuildCodeValidator.Clamp((maxCapHigh * 256) + maxCapLow, 0, 65535);

        // Primary Perks
        if ptr >= actualLen {
            result.success = false;
            result.errorCode = 6;
            result.errorMessage = "Unexpected end of perk data.";
            return result;
        }
        let pCount: Int32 = bytes[ptr]; ptr += 1;
        let pIdx: Int32 = 0;
        while pIdx < pCount && ptr + 3 <= actualLen {
            let pTypeVal: Int32 = (bytes[ptr] * 256) + bytes[ptr + 1]; ptr += 2;
            let pLevel: Int32 = BuildCodeValidator.Clamp(bytes[ptr], 0, 3); ptr += 1;

            let pType: gamedataNewPerkType = IntEnum<gamedataNewPerkType>(pTypeVal);
            let pRec: ref<NewPerk_Record> = RPGManager.GetNewPerkRecord(pType);
            if IsDefined(pRec) {
                let perkEntry: SNewPerk;
                perkEntry.type = pType;
                perkEntry.currLevel = pLevel;
                ArrayPush(candidate.perks, perkEntry);
            }
            pIdx += 1;
        }

        // Relic Perks
        if ptr < actualLen {
            let rpCount: Int32 = bytes[ptr]; ptr += 1;
            let rpIdx: Int32 = 0;
            while rpIdx < rpCount && ptr + 3 <= actualLen {
                let rpTypeVal: Int32 = (bytes[ptr] * 256) + bytes[ptr + 1]; ptr += 2;
                let rpLevel: Int32 = BuildCodeValidator.Clamp(bytes[ptr], 0, 3); ptr += 1;

                let rpType: gamedataNewPerkType = IntEnum<gamedataNewPerkType>(rpTypeVal);
                let rpRec: ref<NewPerk_Record> = RPGManager.GetNewPerkRecord(rpType);
                if IsDefined(rpRec) {
                    let relicEntry: SNewPerk;
                    relicEntry.type = rpType;
                    relicEntry.currLevel = rpLevel;
                    ArrayPush(candidate.relicPerks, relicEntry);
                }
                rpIdx += 1;
            }
        }

        // Cyberware Items
        let missingItems: Int32 = 0;
        let missingNames: array<String>;

        if ptr < actualLen {
            let cwCount: Int32 = bytes[ptr]; ptr += 1;
            let cwIdx: Int32 = 0;
            while cwIdx < cwCount && ptr + 10 <= actualLen {
                let areaInt: Int32 = bytes[ptr]; ptr += 1;
                let slotInt: Int32 = bytes[ptr]; ptr += 1;
                let hashNum: Uint64 = BuildCodeValidator.ReadUint64Bytes(bytes, ptr); ptr += 8;

                let tdbid: TweakDBID = TDBID.FromNumber(hashNum);
                let itemRec: ref<Item_Record> = TweakDBInterface.GetItemRecord(tdbid);

                // Keep unavailable records as slot placeholders so load can skip them.
                let cwItem: ref<PresetCyberwareItem> = new PresetCyberwareItem();
                cwItem.area = IntEnum<gamedataEquipmentArea>(areaInt);
                cwItem.slotIndex = slotInt;
                cwItem.SetRecord(tdbid);
                ArrayPush(candidate.cyberware, cwItem);
                if !IsDefined(itemRec) {
                    missingItems += 1;
                    ArrayPush(missingNames, "Cyberware (Hash " + BuildCodeCodec.Uint64ToHex(hashNum) + ")");
                }
                cwIdx += 1;
            }
        }

        // Weapons
        if ptr < actualLen {
            let wCount: Int32 = bytes[ptr]; ptr += 1;
            let wIdx: Int32 = 0;
            while wIdx < wCount && ptr + 9 <= actualLen {
                let slotIndex: Int32 = bytes[ptr]; ptr += 1;
                let wHash: Uint64 = BuildCodeValidator.ReadUint64Bytes(bytes, ptr); ptr += 8;

                let wTdbid: TweakDBID = TDBID.FromNumber(wHash);
                let wRec: ref<Item_Record> = TweakDBInterface.GetItemRecord(wTdbid);

                if IsDefined(wRec) {
                    let wItem: ref<PresetWeaponItem> = new PresetWeaponItem();
                    wItem.slotIndex = slotIndex;
                    wItem.itemID = ItemID.FromTDBID(wTdbid);
                    ArrayPush(candidate.weapons, wItem);
                } else {
                    missingItems += 1;
                    ArrayPush(missingNames, "Weapon (Hash " + BuildCodeCodec.Uint64ToHex(wHash) + ")");
                }
                wIdx += 1;
            }
        }

        // Quickslots
        if ptr < actualLen {
            let qCount: Int32 = bytes[ptr]; ptr += 1;
            let qIdx: Int32 = 0;
            while qIdx < qCount && ptr + 9 <= actualLen {
                let slotType: Int32 = bytes[ptr]; ptr += 1;
                let qHash: Uint64 = BuildCodeValidator.ReadUint64Bytes(bytes, ptr); ptr += 8;

                let qTdbid: TweakDBID = TDBID.FromNumber(qHash);
                let qRec: ref<Item_Record> = TweakDBInterface.GetItemRecord(qTdbid);

                if IsDefined(qRec) {
                    let qItem: ref<PresetQuickslotItem> = new PresetQuickslotItem();
                    qItem.slotType = slotType;
                    qItem.itemID = ItemID.FromTDBID(qTdbid);
                    ArrayPush(candidate.quickslots, qItem);
                } else {
                    missingItems += 1;
                    ArrayPush(missingNames, "Quickslot (Hash " + BuildCodeCodec.Uint64ToHex(qHash) + ")");
                }
                qIdx += 1;
            }
        }

        // Quickhacks
        if ptr < actualLen {
            let qhCount: Int32 = bytes[ptr]; ptr += 1;
            let qhIdx: Int32 = 0;
            while qhIdx < qhCount && ptr + 8 <= actualLen {
                let qhHash: Uint64 = BuildCodeValidator.ReadUint64Bytes(bytes, ptr); ptr += 8;
                let qhTdbid: TweakDBID = TDBID.FromNumber(qhHash);
                ArrayPush(candidate.quickhacks, qhTdbid);
                if TDBID.IsValid(qhTdbid) && !IsDefined(TweakDBInterface.GetItemRecord(qhTdbid)) {
                    missingItems += 1;
                    ArrayPush(missingNames, "Quickhack (Hash " + BuildCodeCodec.Uint64ToHex(qhHash) + ")");
                }
                qhIdx += 1;
            }
        }

        // Step 8: Assemble final result
        result.success = true;
        result.candidatePreset = candidate;
        result.missingItemsCount = missingItems;
        result.missingItemNames = missingNames;

        if missingItems > 0 {
            result.errorCode = 1; // SUCCESS_WITH_MISSING_ITEMS
            result.errorMessage = "Build code valid! Note: " + ToString(missingItems) + " items not found in current game install (DLC/Mod required). Missing items will be safely skipped.";
        } else {
            result.errorCode = 0; // SUCCESS
            result.errorMessage = "Build code validated successfully!";
        }

        return result;
    }
}
