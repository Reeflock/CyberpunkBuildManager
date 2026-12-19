// ============================================================================
// Cyberpunk Build Manager - Test Suite for CBM2 Build Code System
// Language: Redscript (.reds)
// Path: r6\scripts\CyberpunkBuildManager\Core\BuildCodeTests.reds
// ============================================================================

module CyberpunkBuildManager.Core

public class BuildCodeTestSuite {

    // Runs all unit test cases and returns true if 100% of tests pass
    public static func RunAllTests() -> Bool {
        let allPassed: Bool = true;

        if !BuildCodeTestSuite.TestPreview() { allPassed = false; }
        if !BuildCodeTestSuite.TestSlotPreservation() { allPassed = false; }
        if !BuildCodeTestSuite.TestValidRoundtrip() { allPassed = false; }
        if !BuildCodeTestSuite.TestFlippedCharacter() { allPassed = false; }
        if !BuildCodeTestSuite.TestTruncatedCode() { allPassed = false; }
        if !BuildCodeTestSuite.TestForgivingPaste() { allPassed = false; }
        if !BuildCodeTestSuite.TestWrongPrefix() { allPassed = false; }
        if !BuildCodeTestSuite.TestEmptyString() { allPassed = false; }
        if !BuildCodeTestSuite.TestStringSerializationRoundtrip() { allPassed = false; }

        return allPassed;
    }

    private static func TestPreview() -> Bool {
        let audit: ref<BuildPresetAudit> = new BuildPresetAudit();
        let current: ItemID = ItemID.FromTDBID(t"Items.AdvancedT1000Legendary");
        audit.RecordChoice(gamedataEquipmentArea.MusculoskeletalSystemCW, 0, current, ItemID.None(), t"Items.CBMUnavailableTestImplant", ItemID.None(), "Record unavailable", false);
        audit.RecordChoice(gamedataEquipmentArea.MusculoskeletalSystemCW, 1, current, ItemID.None(), TDBID.None(), ItemID.None(), "", false);
        if audit.slots[0].expected != current || ItemID.IsValid(audit.slots[1].expected) { return false; }
        if !audit.SamePlan(audit) || NotEquals(audit.Readiness(), "Partial") { return false; }
        audit.blocked = true;
        return Equals(audit.Readiness(), "Blocked");
    }

    private static func TestSlotPreservation() -> Bool {
        let preset: ref<BuildPreset> = BuildCodeTestSuite.CreateMockPreset();
        let unavailable: TweakDBID = t"Items.CBMUnavailableTestImplant";
        preset.cyberware[0].SetRecord(unavailable);
        ArrayClear(preset.weapons);
        ArrayClear(preset.quickslots);
        ArrayClear(preset.quickhacks);
        ArrayPush(preset.quickhacks, TDBID.None());
        if !preset.HasQuickhacks() || preset.QuickhackCount() != 0 { return false; }
        ArrayPush(preset.quickhacks, t"Items.OverheatLvl4Program");
        ArrayPush(preset.quickhacks, TDBID.None());
        let result: ref<BuildImportResult> = BuildCodeValidator.ValidateAndParse(preset.ExportToBuildCode());
        if !result.IsSuccess() || !result.HasMissingItems() { return false; }
        let parsed: ref<BuildPreset> = BuildPreset.DeserializeFromString(result.candidatePreset.SerializeToString());
        return IsDefined(parsed) && ArraySize(parsed.cyberware) == 3
            && parsed.cyberware[0].RecordID() == unavailable && !ItemID.IsValid(parsed.cyberware[0].ResolveID())
            && ArraySize(parsed.quickhacks) == 3 && parsed.QuickhackCount() == 1
            && parsed.quickhacks[1] == t"Items.OverheatLvl4Program";
    }

    private static func CreateMockPreset() -> ref<BuildPreset> {
        let preset: ref<BuildPreset> = new BuildPreset();
        preset.SetPresetName("TestBuild");
        preset.SetTimestamp("Day 10");
        preset.body = 20;
        preset.reflexes = 20;
        preset.technicalAbility = 20;
        preset.intelligence = 15;
        preset.cool = 3;
        preset.cyberwareCapacity = 750;
        preset.maxCyberwareCapacity = 800;

        let p1: SNewPerk;
        p1.type = gamedataNewPerkType.Tech_Master_Perk_3; // Edgerunner
        p1.currLevel = 1;
        ArrayPush(preset.perks, p1);

        let p2: SNewPerk;
        p2.type = gamedataNewPerkType.Reflexes_Master_Perk_3; // Tailwind
        p2.currLevel = 1;
        ArrayPush(preset.perks, p2);

        let cw1: ref<PresetCyberwareItem> = new PresetCyberwareItem();
        cw1.area = gamedataEquipmentArea.SystemReplacementCW;
        cw1.slotIndex = 0;
        cw1.itemID = ItemID.FromTDBID(t"Items.MilitechSandevistanApogee");
        ArrayPush(preset.cyberware, cw1);

        let cw2: ref<PresetCyberwareItem> = new PresetCyberwareItem();
        cw2.area = gamedataEquipmentArea.MusculoskeletalSystemCW;
        cw2.slotIndex = 0;
        cw2.itemID = ItemID.FromTDBID(t"Items.TitaniumPlatingLegendary");
        ArrayPush(preset.cyberware, cw2);

        let cw3: ref<PresetCyberwareItem> = new PresetCyberwareItem();
        cw3.area = gamedataEquipmentArea.IntegumentarySystemCW;
        cw3.slotIndex = 0;
        cw3.itemID = ItemID.FromTDBID(t"Items.SubdermalArmorLegendary");
        ArrayPush(preset.cyberware, cw3);

        let rp1: SNewPerk;
        rp1.type = gamedataNewPerkType.Espionage_Central_Milestone_1;
        rp1.currLevel = 1;
        ArrayPush(preset.relicPerks, rp1);

        let w1: ref<PresetWeaponItem> = new PresetWeaponItem();
        w1.slotIndex = 0;
        w1.itemID = ItemID.FromTDBID(t"Items.Preset_Unity_Default");
        ArrayPush(preset.weapons, w1);

        let q1: ref<PresetQuickslotItem> = new PresetQuickslotItem();
        q1.slotType = 0;
        q1.itemID = ItemID.FromTDBID(t"Items.FirstAidWhiffV0");
        ArrayPush(preset.quickslots, q1);

        ArrayPush(preset.quickhacks, t"Items.OverheatLvl4Program");

        return preset;
    }

    // Case 1: Valid export and import roundtrip
    private static func TestValidRoundtrip() -> Bool {
        let preset: ref<BuildPreset> = BuildCodeTestSuite.CreateMockPreset();
        let packed: String = preset.ExportToBuildCode();

        if StrLen(packed) < 20 {
            return false;
        }

        let result: ref<BuildImportResult> = BuildCodeValidator.ValidateAndParse(packed);
        if !result.IsSuccess() {
            return false;
        }

        let candidate: ref<BuildPreset> = result.candidatePreset;
        if candidate.body != 20 || candidate.cool != 3 || candidate.cyberwareCapacity != 750 || candidate.maxCyberwareCapacity != 800 {
            return false;
        }

        if !Equals(candidate.GetPresetName(), "TestBuild") {
            return false;
        }

        if ArraySize(candidate.cyberware) != 3 {
            return false;
        }

        if !Equals(candidate.cyberware[0].area, gamedataEquipmentArea.SystemReplacementCW) {
            return false;
        }
        if !Equals(candidate.cyberware[1].area, gamedataEquipmentArea.MusculoskeletalSystemCW) {
            return false;
        }
        if !Equals(candidate.cyberware[2].area, gamedataEquipmentArea.IntegumentarySystemCW) {
            return false;
        }
        if ArraySize(candidate.relicPerks) != 1 || ArraySize(candidate.weapons) != 1 || ArraySize(candidate.quickslots) != 1 || ArraySize(candidate.quickhacks) != 1 {
            return false;
        }

        return true;
    }

    // Case 2: Catches single character flip/mutation via CRC-32
    private static func TestFlippedCharacter() -> Bool {
        let preset: ref<BuildPreset> = BuildCodeTestSuite.CreateMockPreset();
        let packed: String = preset.ExportToBuildCode();

        // Mutate a character inside the Base64 section
        let mid: Int32 = StrLen(packed) / 2;
        let origChar: String = StrMid(packed, mid, 1);
        let flippedChar: String = Equals(origChar, "A") ? "B" : "A";
        let corrupted: String = StrMid(packed, 0, mid) + flippedChar + StrMid(packed, mid + 1, StrLen(packed) - mid - 1);

        let result: ref<BuildImportResult> = BuildCodeValidator.ValidateAndParse(corrupted);
        if result.IsSuccess() {
            return false; // Must NOT succeed!
        }

        if result.errorCode != 5 && result.errorCode != 4 {
            return false; // Must be Checksum Mismatch (5) or Truncated (4)
        }

        return true;
    }

    // Case 3: Catches truncated/incomplete string
    private static func TestTruncatedCode() -> Bool {
        let preset: ref<BuildPreset> = BuildCodeTestSuite.CreateMockPreset();
        let packed: String = preset.ExportToBuildCode();

        // Slice off the last 12 characters (drops CRC)
        let truncated: String = StrMid(packed, 0, StrLen(packed) - 12);

        let result: ref<BuildImportResult> = BuildCodeValidator.ValidateAndParse(truncated);
        if result.IsSuccess() {
            return false; // Must NOT succeed!
        }

        return true;
    }

    // Case 4: Forgiving paste (backticks, newlines, and surrounding spaces)
    private static func TestForgivingPaste() -> Bool {
        let preset: ref<BuildPreset> = BuildCodeTestSuite.CreateMockPreset();
        let packed: String = preset.ExportToBuildCode();

        let fenced: String = "```\r\n\t" + packed + "\n\r\n```";
        if NotEquals(BuildCodeValidator.SanitizeInput(fenced), packed) { return false; }
        let wrapped: String = "  \n`" + packed + "` \r\n";

        let result: ref<BuildImportResult> = BuildCodeValidator.ValidateAndParse(wrapped);
        if !result.IsSuccess() {
            return false;
        }

        return true;
    }

    // Case 5: Wrong prefix / garbage text
    private static func TestWrongPrefix() -> Bool {
        let garbage: String = "https://www.nexusmods.com/cyberpunk2077/mods/12345";
        let result: ref<BuildImportResult> = BuildCodeValidator.ValidateAndParse(garbage);

        if result.IsSuccess() {
            return false;
        }

        if result.errorCode != 3 {
            return false; // Must be ERR_BAD_HEADER
        }

        return true;
    }

    // Case 6: Empty or whitespace string
    private static func TestEmptyString() -> Bool {
        let empty: String = "    \n\t  \r  ";
        let result: ref<BuildImportResult> = BuildCodeValidator.ValidateAndParse(empty);

        if result.IsSuccess() {
            return false;
        }

        if result.errorCode != 2 {
            return false; // Must be ERR_EMPTY_STRING
        }

        return true;
    }

    // Case 7: Global string SerializeToString / DeserializeFromString roundtrip
    private static func TestStringSerializationRoundtrip() -> Bool {
        let preset: ref<BuildPreset> = BuildCodeTestSuite.CreateMockPreset();
        let code: String = preset.ExportToBuildCode();
        preset.libraryId = 42;
        preset.pinned = true;
        preset.createdOrder = 13;
        preset.updatedOrder = 47;
        if NotEquals(code, preset.ExportToBuildCode()) || preset.Clone().pinned { return false; }
        let legacy: ref<BuildPreset> = BuildPreset.DeserializeFromString("Old|time|3,3,3,3,3|0,0||||||");
        if !IsDefined(legacy) || legacy.pinned || legacy.libraryId != 0 { return false; }
        let raw: String = preset.SerializeToString();
        let parsed: ref<BuildPreset> = BuildPreset.DeserializeFromString(raw);
        if !IsDefined(parsed) {
            return false;
        }
        if !parsed.pinned || parsed.libraryId != 42 || parsed.createdOrder != 13 || parsed.updatedOrder != 47 { return false; }
        if !Equals(parsed.GetPresetName(), "TestBuild") || parsed.body != 20 || ArraySize(parsed.perks) != 2 {
            return false;
        }
        if ArraySize(parsed.relicPerks) != 1 || ArraySize(parsed.cyberware) != 3 || ArraySize(parsed.weapons) != 1 || ArraySize(parsed.quickslots) != 1 || ArraySize(parsed.quickhacks) != 1 {
            return false;
        }
        return true;
    }
}
