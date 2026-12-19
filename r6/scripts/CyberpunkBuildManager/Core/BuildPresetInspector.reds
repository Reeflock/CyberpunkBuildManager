// ============================================================================
// Cyberpunk Build Manager - Build Preset Inspector & Formatting Engine
// Language: Redscript (.reds)
// Path: r6\scripts\CyberpunkBuildManager\Core\BuildPresetInspector.reds
// ============================================================================

module CyberpunkBuildManager.Core

import CyberpunkBuildManager.Core.*

// ----------------------------------------------------------------------------
// Extend PlayerDevelopmentData with fast Perk -> Attribute Tree Lookup
// ----------------------------------------------------------------------------
@addMethod(PlayerDevelopmentData)
public func GetPerkAttributeTree(perkType: gamedataNewPerkType) -> gamedataAttributeDataType {
    let aCount: Int32 = ArraySize(this.m_attributesData);
    let i: Int32 = 0;
    while i < aCount {
        let pCount: Int32 = ArraySize(this.m_attributesData[i].unlockedPerks);
        let j: Int32 = 0;
        while j < pCount {
            if Equals(this.m_attributesData[i].unlockedPerks[j].type, perkType) {
                return this.m_attributesData[i].type;
            }
            j += 1;
        }
        i += 1;
    }
    // A saved perk can be absent from the current character's unlocked list.
    let key: String = EnumValueToString("gamedataNewPerkType", Cast<Int64>(EnumInt(perkType)));
    if Equals(StrLeft(key, 5), "Body_") { return gamedataAttributeDataType.BodyAttributeData; }
    if Equals(StrLeft(key, 9), "Reflexes_") { return gamedataAttributeDataType.ReflexesAttributeData; }
    if Equals(StrLeft(key, 5), "Tech_") { return gamedataAttributeDataType.TechnicalAbilityAttributeData; }
    if Equals(StrLeft(key, 13), "Intelligence_") || Equals(StrLeft(key, 4), "Int_") { return gamedataAttributeDataType.IntelligenceAttributeData; }
    if Equals(StrLeft(key, 5), "Cool_") { return gamedataAttributeDataType.CoolAttributeData; }
    return gamedataAttributeDataType.Invalid;
}

// ----------------------------------------------------------------------------
// Build Preset Inspector Helpers
// ----------------------------------------------------------------------------
public class BuildPresetInspector {
    public static func PerkName(kind: gamedataNewPerkType) -> String {
        let record: ref<NewPerk_Record> = RPGManager.GetNewPerkRecord(kind);
        if IsDefined(record) {
            let label: String = GetLocalizedText(record.Loc_name_key());
            if StrLen(label) > 0 { return label; }
        }
        return EnumValueToString("gamedataNewPerkType", Cast<Int64>(EnumInt(kind)));
    }

    public static func ItemName(item: ItemID) -> String {
        return ItemID.IsValid(item) ? BuildPresetManager.GetItemDisplayName(ItemID.GetTDBID(item)) : "Empty";
    }

    public static func Expected(row: ref<BuildSlotPreview>) -> String {
        if StrLen(row.reason) > 0 {
            return (ItemID.IsValid(row.expected) ? "Keep " + BuildPresetInspector.ItemName(row.expected) : "Skip") + " (" + row.reason + ")";
        }
        if !TDBID.IsValid(row.saved) { return ItemID.IsValid(row.current) ? "Remove" : "Empty"; }
        if row.substituted { return "Substitute " + BuildPresetInspector.ItemName(row.expected) + " (different tier or roll)"; }
        return (row.expected == row.current ? "Keep " : "Equip ") + BuildPresetInspector.ItemName(row.expected);
    }

    public static func SearchText(row: ref<BuildPreset>) -> String {
        let text: String = row.GetPresetName();
        for implant in row.cyberware { text += " " + BuildPresetManager.GetItemDisplayName(implant.RecordID()); }
        for weapon in row.weapons { text += " " + BuildPresetInspector.FormatWeaponName(weapon.itemID); }
        for slot in row.quickslots { text += " " + BuildPresetInspector.FormatWeaponName(slot.itemID); }
        for hack in row.quickhacks {
            if TDBID.IsValid(hack) { text += " " + BuildPresetInspector.FormatQuickhackName(hack); }
        }
        return StrLower(text);
    }


    // Tallies perk points invested per attribute tree
    public static func GetTreePointTally(devData: ref<PlayerDevelopmentData>, preset: ref<BuildPreset>, out bodyPts: Int32, out refPts: Int32, out techPts: Int32, out intPts: Int32, out coolPts: Int32, out relicPts: Int32) -> Void {
        bodyPts = 0;
        refPts = 0;
        techPts = 0;
        intPts = 0;
        coolPts = 0;
        relicPts = 0;

        if !IsDefined(devData) || !IsDefined(preset) {
            return;
        }

        for p in preset.perks {
            if p.currLevel > 0 {
                let attrType: gamedataAttributeDataType = devData.GetPerkAttributeTree(p.type);
                switch attrType {
                    case gamedataAttributeDataType.BodyAttributeData:
                        bodyPts += p.currLevel;
                        break;
                    case gamedataAttributeDataType.ReflexesAttributeData:
                        refPts += p.currLevel;
                        break;
                    case gamedataAttributeDataType.TechnicalAbilityAttributeData:
                        techPts += p.currLevel;
                        break;
                    case gamedataAttributeDataType.IntelligenceAttributeData:
                        intPts += p.currLevel;
                        break;
                    case gamedataAttributeDataType.CoolAttributeData:
                        coolPts += p.currLevel;
                        break;
                    case gamedataAttributeDataType.EspionageAttributeData:
                        relicPts += p.currLevel;
                        break;
                    default:
                        break;
                };
            }
        }

        for rp in preset.relicPerks {
            if rp.currLevel > 0 {
                relicPts += BuildPresetManager.GetRelicPerkCost(rp.type);
            }
        }
    }

    // Resolves localized weapon display name
    public static func FormatWeaponName(itemID: ItemID) -> String {
        if !ItemID.IsValid(itemID) {
            return "Empty Slot";
        }
        let tdbid: TweakDBID = ItemID.GetTDBID(itemID);
        let rec: ref<Item_Record> = TweakDBInterface.GetItemRecord(tdbid);
        if IsDefined(rec) {
            let nameStr: String = GetLocalizedTextByKey(rec.DisplayName());
            if StrLen(nameStr) > 0 {
                return nameStr;
            }
        }
        return ToString(tdbid);
    }

    // Resolves localized quickhack / program display name
    public static func FormatQuickhackName(tdbid: TweakDBID) -> String {
        if !TDBID.IsValid(tdbid) {
            return "Empty";
        }
        let rec: ref<Item_Record> = TweakDBInterface.GetItemRecord(tdbid);
        if IsDefined(rec) {
            let nameStr: String = GetLocalizedTextByKey(rec.DisplayName());
            if StrLen(nameStr) > 0 {
                return nameStr;
            }
        }
        return ToString(tdbid);
    }

    // Extracts all iconic Tier 3 and Master Capstone perks equipped in the build
    public static func GetKeystonePerks(perks: array<SNewPerk>) -> array<String> {
        let keystones: array<String>;
        for p in perks {
            if p.currLevel > 0 {
                let rec: ref<NewPerk_Record> = RPGManager.GetNewPerkRecord(p.type);
                if IsDefined(rec) && IsDefined(rec.Tier()) {
                    let reqPoints: Int32 = rec.Tier().RequiredAttributePoints();
                    // Tier 3 phenoms (15 pts) and Tier 4 masters (20 pts)
                    if reqPoints >= 15 {
                        let nameStr: String = GetLocalizedText(rec.Loc_name_key());
                        if StrLen(nameStr) > 0 {
                            if p.currLevel > 1 {
                                nameStr += " (" + ToString(p.currLevel) + ")";
                            }
                            ArrayPush(keystones, nameStr);
                        }
                    }
                }
            }
        }
        return keystones;
    }

    // Formats all cyberware items installed in a given anatomical body system
    public static func FormatCyberwareArea(cyberware: array<ref<PresetCyberwareItem>>, area: gamedataEquipmentArea) -> String {
        let items: array<String>;
        for c in cyberware {
            if Equals(c.area, area) {
                let tdbid: TweakDBID = c.RecordID();
                let rec: ref<Item_Record> = TweakDBInterface.GetItemRecord(tdbid);
                let nameStr: String = "";
                if IsDefined(rec) {
                    nameStr = GetLocalizedTextByKey(rec.DisplayName());
                }
                if StrLen(nameStr) == 0 {
                    nameStr = ToString(tdbid);
                }
                if IsDefined(rec) && IsDefined(rec.Quality()) {
                    let q: gamedataQuality = rec.Quality().Type();
                    switch q {
                        case gamedataQuality.Common: nameStr += " [T1]"; break;
                        case gamedataQuality.Uncommon: nameStr += " [T2]"; break;
                        case gamedataQuality.Rare: nameStr += " [T3]"; break;
                        case gamedataQuality.Epic: nameStr += " [T4]"; break;
                        case gamedataQuality.Legendary: nameStr += " [T5]"; break;
                        default: break;
                    };
                }
                ArrayPush(items, nameStr);
            }
        }

        if ArraySize(items) == 0 {
            return "None equipped";
        }

        let result: String = "";
        let i: Int32 = 0;
        let count: Int32 = ArraySize(items);
        while i < count {
            result += items[i];
            if i < (count - 1) {
                result += "  •  ";
            }
            i += 1;
        }
        return result;
    }
}
