// ============================================================================
// Cyberpunk Build Manager - Data Models
// Language: Redscript (.reds)
// Path: r6\scripts\CyberpunkBuildManager\Core\BuildPreset.reds
// ============================================================================

module CyberpunkBuildManager.Core

public class PresetCyberwareItem extends IScriptable {
    public persistent let area: gamedataEquipmentArea;
    public persistent let slotIndex: Int32;
    public persistent let itemID: ItemID;
    // ItemID.FromTDBID returns None for records absent from this installation.
    public persistent let missingRecord: TweakDBID;

    public func SetRecord(id: TweakDBID) {
        this.itemID = ItemID.None();
        if IsDefined(TweakDBInterface.GetItemRecord(id)) {
            this.itemID = ItemID.FromTDBID(id);
        }
        this.missingRecord = ItemID.IsValid(this.itemID) ? TDBID.None() : id;
    }

    public func RecordID() -> TweakDBID {
        return ItemID.IsValid(this.itemID) ? ItemID.GetTDBID(this.itemID) : this.missingRecord;
    }

    public func ResolveID() -> ItemID {
        if !ItemID.IsValid(this.itemID) && IsDefined(TweakDBInterface.GetItemRecord(this.missingRecord)) {
            return ItemID.FromTDBID(this.missingRecord);
        }
        return this.itemID;
    }
}

public class PresetWeaponItem extends IScriptable {
    public persistent let slotIndex: Int32;
    public persistent let itemID: ItemID;
}

public class PresetQuickslotItem extends IScriptable {
    public persistent let slotType: Int32; // 0 = Consumable (Stim/Healing), 1 = Gadget (Grenade/Camo)
    public persistent let itemID: ItemID;
}

// Read-only Standard Load prediction. An absent target differs from a missing record.
public class BuildSlotPreview extends IScriptable {
    public let area: gamedataEquipmentArea;
    public let index: Int32;
    public let current: ItemID;
    public let saved: TweakDBID;
    public let expected: ItemID;
    public let reason: String;
    public let program: Bool;
    public let substituted: Bool;
}

public class BuildPresetAudit extends IScriptable {
    public let slots: array<ref<BuildSlotPreview>>;
    public let plannedDeck: ItemID;
    public let substitutions: Int32;
    public let blocked: Bool;

    private static func IsSideUpgradePair(a: TweakDBID, b: TweakDBID) -> Bool {
        if !TDBID.IsValid(a) || !TDBID.IsValid(b) { return false; }
        let recA: ref<Item_Record> = TweakDBInterface.GetItemRecord(a);
        if IsDefined(recA) && IsDefined(recA.SideUpgradeItem()) && recA.SideUpgradeItem().GetID() == b {
            return true;
        }
        let recB: ref<Item_Record> = TweakDBInterface.GetItemRecord(b);
        return IsDefined(recB) && IsDefined(recB.SideUpgradeItem()) && recB.SideUpgradeItem().GetID() == a;
    }

    public func RecordChoice(area: gamedataEquipmentArea, index: Int32, current: ItemID, target: ItemID, saved: TweakDBID, candidate: ItemID, reason: String, program: Bool, opt exactOwned: Bool) {
        let choice: ref<BuildSlotPreview> = new BuildSlotPreview();
        choice.area = area;
        choice.index = index;
        choice.current = current;
        choice.saved = saved;
        choice.expected = StrLen(reason) > 0 ? current : candidate;
        choice.reason = reason;
        choice.program = program;
        if StrLen(reason) == 0 && ItemID.IsValid(candidate) && TDBID.IsValid(saved) {
            let candTdb: TweakDBID = ItemID.GetTDBID(candidate);
            let sideUpgradeMatch: Bool = candTdb != saved && BuildPresetAudit.IsSideUpgradePair(saved, candTdb);
            choice.substituted = (candTdb != saved && !sideUpgradeMatch)
                || (!sideUpgradeMatch && exactOwned && ItemID.IsValid(target) && !ItemID.IsQuery(target) && target != candidate);
            if choice.substituted { this.substitutions += 1; }
        }
        ArrayPush(this.slots, choice);
    }

    // Compare the proposed results as well as totals. Two missing items can trade places.
    public func SamePlan(other: ref<BuildPresetAudit>) -> Bool {
        if !IsDefined(other) || NotEquals(this.Reasons(), other.Reasons()) || this.requiredCapacity != other.requiredCapacity
            || this.effectiveCeiling != other.effectiveCeiling || this.availableAttr != other.availableAttr
            || this.availablePerks != other.availablePerks || this.availableRelic != other.availableRelic
            || ArraySize(this.slots) != ArraySize(other.slots) { return false; }
        let i: Int32 = 0;
        for row in this.slots {
            let prior: ref<BuildSlotPreview> = other.slots[i];
            if NotEquals(row.area, prior.area) || row.index != prior.index || row.current != prior.current
                || row.expected != prior.expected || NotEquals(row.reason, prior.reason) { return false; }
            i += 1;
        }
        return true;
    }

    public func Readiness() -> String {
        if this.blocked { return "Blocked"; }
        return this.isFullyMet ? "Ready" : "Partial";
    }

    public func Reasons() -> String {
        let text: String = "";
        if this.missingAttr > 0 { text += "  Attributes short " + ToString(this.missingAttr); }
        if this.missingPerks > 0 { text += "  Perks short " + ToString(this.missingPerks); }
        if this.isRelicTreeLocked { text += "  Relic locked"; }
        if this.missingRelic > 0 { text += "  Relic short " + ToString(this.missingRelic); }
        if this.missingCapacity > 0 { text += "  Capacity short " + ToString(this.missingCapacity); }
        if this.missingSlotsCount > 0 { text += "  Slots unavailable " + ToString(this.missingSlotsCount); }
        if this.missingCyberwareCount > 0 { text += "  Missing implants " + ToString(this.missingCyberwareCount); }
        if this.missingWeaponsCount > 0 { text += "  Missing gear " + ToString(this.missingWeaponsCount); }
        if this.hasQuickhacks && !this.isDeckEquipped { text += "  No target deck"; }
        if this.missingQuickhacksCount > 0 { text += "  Programs skipped " + ToString(this.missingQuickhacksCount); }
        if this.substitutions > 0 { text += "  Substitutions " + ToString(this.substitutions); }
        return text;
    }

    public let isPointsMet: Bool;
    public let isFullyMet: Bool;

    // Attributes
    public let requiredAttr: Int32;
    public let availableAttr: Int32;
    public let missingAttr: Int32;

    // Primary Perks
    public let requiredPerks: Int32;
    public let availablePerks: Int32;
    public let missingPerks: Int32;

    // Relic (Espionage)
    public let requiredRelic: Int32;
    public let availableRelic: Int32;
    public let missingRelic: Int32;
    public let isRelicTreeLocked: Bool;

    // Cyberware Capacity & Edgerunner
    public let requiredCapacity: Int32;
    public let currentCapacity: Int32;
    public let effectiveCeiling: Int32;
    public let missingCapacity: Int32;
    public let hasEdgerunner: Bool;

    // Cyberware Inventory Status
    public let totalCyberware: Int32;
    public let ownedCyberware: Int32;
    public let missingCyberwareCount: Int32;
    public let missingCyberwareNames: array<String>;

    // Cyberware-EX / Expanded Slots Status
    public let hasExpandedSlots: Bool;
    public let missingSlotsCount: Int32;

    // Weapons Inventory Status
    public let hasWeapons: Bool;
    public let totalWeapons: Int32;
    public let ownedWeapons: Int32;
    public let missingWeaponsCount: Int32;
    public let missingWeaponsNames: array<String>;

    // Quickhacks Status
    public let hasQuickhacks: Bool;
    public let isDeckEquipped: Bool;
    public let totalQuickhacks: Int32;
    public let readyQuickhacks: Int32;
    public let fallbackQuickhacks: Int32;
    public let missingQuickhacksCount: Int32;
    public let missingQuickhacksNames: array<String>;
}

public class BuildPreset extends IScriptable {
    // Library-local metadata. Clone and the shared build codec intentionally omit it.
    public persistent let libraryId: Int32;
    public persistent let createdOrder: Int32;
    public persistent let updatedOrder: Int32;
    public persistent let pinned: Bool;

    public persistent let name: CName;
    public persistent let timestamp: CName;
    
    // Attributes (Base: 3, Max: 20)
    public persistent let body: Int32;
    public persistent let reflexes: Int32;
    public persistent let technicalAbility: Int32;
    public persistent let intelligence: Int32;
    public persistent let cool: Int32;

    // Primary Perks: bought perks and their tier/level
    public persistent let perks: array<SNewPerk>;

    // Relic (Espionage) Perks
    public persistent let relicPerks: array<SNewPerk>;

    // Cyberware: equipped items per slot
    public persistent let cyberware: array<ref<PresetCyberwareItem>>;

    // Weapons & Quickslots
    public persistent let weapons: array<ref<PresetWeaponItem>>;
    public persistent let quickslots: array<ref<PresetQuickslotItem>>;

    // Cyberdeck Quickhacks (Programs)
    public persistent let quickhacks: array<TweakDBID>;

    // Cyberware Capacity at snapshot time (Used / Total Max)
    public persistent let cyberwareCapacity: Int32;
    public persistent let maxCyberwareCapacity: Int32;

    public func HasWeapons() -> Bool {
        return ArraySize(this.weapons) > 0;
    }

    public func QuickhackCount() -> Int32 {
        let count: Int32 = 0;
        for id in this.quickhacks {
            if TDBID.IsValid(id) { count += 1; }
        }
        return count;
    }

    // None marks an intentionally empty slot. An empty array leaves the deck alone.
    public func HasQuickhacks() -> Bool {
        return ArraySize(this.quickhacks) > 0;
    }

    public func HasQuickslots() -> Bool {
        return ArraySize(this.quickslots) > 0;
    }

    public static func SanitizeText(str: String) -> String {
        let clean: String = StrReplace(str, "|", "-");
        clean = StrReplace(clean, ",", " ");
        clean = StrReplace(clean, ":", "-");
        return clean;
    }

    public func GetCapacityText() -> String {
        if this.maxCyberwareCapacity > 0 {
            return "CW Cap: " + ToString(this.cyberwareCapacity) + "/" + ToString(this.maxCyberwareCapacity);
        }
        return "";
    }

    public func GetPresetName() -> String {
        return NameToString(this.name);
    }

    public func SetPresetName(nameStr: String) {
        this.name = StringToName(BuildPreset.SanitizeText(nameStr));
    }

    public func GetTimestamp() -> String {
        return NameToString(this.timestamp);
    }

    public func SetTimestamp(timeStr: String) {
        this.timestamp = StringToName(timeStr);
    }

    // Calculates total attribute points required to reach these values from baseline (3)
    public func GetTotalRequiredAttributePoints() -> Int32 {
        let points: Int32 = 0;
        if this.body > 3 { points += this.body - 3; }
        if this.reflexes > 3 { points += this.reflexes - 3; }
        if this.technicalAbility > 3 { points += this.technicalAbility - 3; }
        if this.intelligence > 3 { points += this.intelligence - 3; }
        if this.cool > 3 { points += this.cool - 3; }
        return points;
    }

    // Calculates total primary perk points required to unlock all primary perks in this preset
    public func GetTotalRequiredPerkPoints() -> Int32 {
        let points: Int32 = 0;
        for perk in this.perks {
            points += perk.currLevel;
        }
        return points;
    }

    // Calculates total Relic (Espionage) points required to unlock all Relic perks in this preset
    public func GetTotalRequiredRelicPoints() -> Int32 {
        let points: Int32 = 0;
        for relicPerk in this.relicPerks {
            points += BuildPresetManager.GetRelicPerkCost(relicPerk.type);
        }
        return points;
    }

    // Returns the preset's target level for a specific primary perk (0 if not in preset)
    public func GetPresetPerkLevel(perkType: gamedataNewPerkType) -> Int32 {
        for perk in this.perks {
            if Equals(perk.type, perkType) {
                return perk.currLevel;
            }
        }
        return 0;
    }

    // Returns the preset's target level for a specific Relic perk (0 if not in preset)
    public func GetPresetRelicPerkLevel(perkType: gamedataNewPerkType) -> Int32 {
        for relicPerk in this.relicPerks {
            if Equals(relicPerk.type, perkType) {
                return relicPerk.currLevel;
            }
        }
        return 0;
    }

    // An omitted slot should clear. An explicit unavailable item should leave the slot alone.
    public func GetCyberwareSlot(area: gamedataEquipmentArea, slotIndex: Int32) -> ref<PresetCyberwareItem> {
        for item in this.cyberware {
            if Equals(item.area, area) && item.slotIndex == slotIndex {
                return item;
            }
        }
        return null;
    }

    public func GetCyberwareItem(area: gamedataEquipmentArea, slotIndex: Int32) -> ItemID {
        let slot = this.GetCyberwareSlot(area, slotIndex);
        return IsDefined(slot) ? slot.ResolveID() : ItemID.None();
    }

    // Canonical vanilla maximum slot ceilings per anatomical area
    public static func GetVanillaMaxSlots(area: gamedataEquipmentArea) -> Int32 {
        switch area {
            case gamedataEquipmentArea.SystemReplacementCW: return 1;
            case gamedataEquipmentArea.ArmsCW: return 1;
            case gamedataEquipmentArea.EyesCW: return 2; // Slot 0: Optics, Slot 1: Faceplate / MaskCW
            case gamedataEquipmentArea.LegsCW: return 1;
            case gamedataEquipmentArea.HandsCW: return 2; // Ambidextrous perk
            case gamedataEquipmentArea.FrontalCortexCW: return 3;
            case gamedataEquipmentArea.CardiovascularSystemCW: return 3;
            case gamedataEquipmentArea.IntegumentarySystemCW: return 3;
            case gamedataEquipmentArea.NervousSystemCW: return 3;
            case gamedataEquipmentArea.MusculoskeletalSystemCW: return 3; // License to Chrome perk
            default: return 1;
        };
    }

    // Counts number of cyberware items saved in a specific equipment area
    public func GetCyberwareCountInArea(area: gamedataEquipmentArea) -> Int32 {
        let count: Int32 = 0;
        for item in this.cyberware {
            if Equals(item.area, area) {
                count += 1;
            }
        }
        return count;
    }

    // Checks whether a specific equipment area utilizes expanded slots beyond vanilla ceiling
    public func HasExpandedSlotsInArea(area: gamedataEquipmentArea) -> Bool {
        let maxVanilla: Int32 = BuildPreset.GetVanillaMaxSlots(area);
        for item in this.cyberware {
            if Equals(item.area, area) && item.slotIndex >= maxVanilla {
                return true;
            }
        }
        return this.GetCyberwareCountInArea(area) > maxVanilla;
    }

    // Returns true if this preset utilizes expanded slots beyond vanilla limits (e.g. Cyberware-EX)
    public func HasExpandedSlots() -> Bool {
        for item in this.cyberware {
            if item.slotIndex >= BuildPreset.GetVanillaMaxSlots(item.area) {
                return true;
            }
        }
        if this.GetCyberwareCountInArea(gamedataEquipmentArea.SystemReplacementCW) > 1 ||
           this.GetCyberwareCountInArea(gamedataEquipmentArea.ArmsCW) > 1 ||
           this.GetCyberwareCountInArea(gamedataEquipmentArea.EyesCW) > 2 ||
           this.GetCyberwareCountInArea(gamedataEquipmentArea.LegsCW) > 1 ||
           this.GetCyberwareCountInArea(gamedataEquipmentArea.HandsCW) > 2 ||
           this.GetCyberwareCountInArea(gamedataEquipmentArea.FrontalCortexCW) > 3 ||
           this.GetCyberwareCountInArea(gamedataEquipmentArea.CardiovascularSystemCW) > 3 ||
           this.GetCyberwareCountInArea(gamedataEquipmentArea.IntegumentarySystemCW) > 3 ||
           this.GetCyberwareCountInArea(gamedataEquipmentArea.NervousSystemCW) > 3 ||
           this.GetCyberwareCountInArea(gamedataEquipmentArea.MusculoskeletalSystemCW) > 3 {
            return true;
        }
        return false;
    }

    // Returns total count of cyberware items installed in expanded slots
    public func GetExpandedSlotCount() -> Int32 {
        let count: Int32 = 0;
        for item in this.cyberware {
            if item.slotIndex >= BuildPreset.GetVanillaMaxSlots(item.area) {
                count += 1;
            }
        }
        return count;
    }

    // Returns true if preset equips more than 1 Operating System (Cyberware-EX Multi-OS)
    public func HasMultiOS() -> Bool {
        return this.GetCyberwareCountInArea(gamedataEquipmentArea.SystemReplacementCW) > 1;
    }

    // Clones the preset into an independent, deep-copied instance
    public func Clone() -> ref<BuildPreset> {
        let copy: ref<BuildPreset> = new BuildPreset();
        copy.name = this.name;
        copy.timestamp = this.timestamp;
        copy.body = this.body;
        copy.reflexes = this.reflexes;
        copy.technicalAbility = this.technicalAbility;
        copy.intelligence = this.intelligence;
        copy.cool = this.cool;
        copy.cyberwareCapacity = this.cyberwareCapacity;
        copy.maxCyberwareCapacity = this.maxCyberwareCapacity;
        
        for p in this.perks {
            ArrayPush(copy.perks, p);
        }
        for rp in this.relicPerks {
            ArrayPush(copy.relicPerks, rp);
        }
        for cw in this.cyberware {
            let cwCopy: ref<PresetCyberwareItem> = new PresetCyberwareItem();
            cwCopy.area = cw.area;
            cwCopy.slotIndex = cw.slotIndex;
            cwCopy.itemID = cw.itemID;
            cwCopy.missingRecord = cw.missingRecord;
            ArrayPush(copy.cyberware, cwCopy);
        }
        for w in this.weapons {
            let wCopy: ref<PresetWeaponItem> = new PresetWeaponItem();
            wCopy.slotIndex = w.slotIndex;
            wCopy.itemID = w.itemID;
            ArrayPush(copy.weapons, wCopy);
        }
        for q in this.quickslots {
            let qCopy: ref<PresetQuickslotItem> = new PresetQuickslotItem();
            qCopy.slotType = q.slotType;
            qCopy.itemID = q.itemID;
            ArrayPush(copy.quickslots, qCopy);
        }
        for qh in this.quickhacks {
            ArrayPush(copy.quickhacks, qh);
        }
        return copy;
    }

    // Unavailable mod records may lack a debug name. Preserve their numeric ID.
    private static func EncodeSlotRecord(id: TweakDBID) -> String {
        if TDBID.ToNumber(id) == 0ul { return "-"; }
        if !IsDefined(TweakDBInterface.GetItemRecord(id)) {
            return "#" + BuildCodeCodec.Uint64ToHex(TDBID.ToNumber(id));
        }
        return TDBID.ToStringDEBUG(id);
    }

    private static func DecodeSlotRecord(token: String) -> TweakDBID {
        if Equals(token, "-") { return TDBID.None(); }
        if Equals(StrLeft(token, 1), "#") {
            return TDBID.FromNumber(ParseUint64(StrRight(token, StrLen(token) - 1), 16));
        }
        return TDBID.Create(token);
    }

    public func SerializeToString() -> String {
        let safeName: String = BuildPreset.SanitizeText(this.GetPresetName());
        let safeTime: String = BuildPreset.SanitizeText(this.GetTimestamp());
        let result: String = safeName + "|" + safeTime + "|";
        result += ToString(this.body) + "," + ToString(this.reflexes) + "," + ToString(this.technicalAbility) + "," + ToString(this.intelligence) + "," + ToString(this.cool) + "|";
        result += ToString(this.cyberwareCapacity) + "," + ToString(this.maxCyberwareCapacity) + "|";

        // Perks: typeInt:level,typeInt:level...
        let pCount: Int32 = ArraySize(this.perks);
        let i: Int32 = 0;
        while i < pCount {
            if i > 0 { result += ","; }
            result += ToString(EnumInt(this.perks[i].type)) + ":" + ToString(this.perks[i].currLevel);
            i += 1;
        }
        result += "|";

        // Relic Perks
        let rpCount: Int32 = ArraySize(this.relicPerks);
        i = 0;
        while i < rpCount {
            if i > 0 { result += ","; }
            result += ToString(EnumInt(this.relicPerks[i].type)) + ":" + ToString(this.relicPerks[i].currLevel);
            i += 1;
        }
        result += "|";

        // Cyberware: areaInt:slot:tdbid,areaInt:slot:tdbid...
        let cwCount: Int32 = ArraySize(this.cyberware);
        i = 0;
        while i < cwCount {
            if i > 0 { result += ","; }
            let tdbid: TweakDBID = this.cyberware[i].RecordID();
            result += ToString(EnumInt(this.cyberware[i].area)) + ":" + ToString(this.cyberware[i].slotIndex) + ":" + BuildPreset.EncodeSlotRecord(tdbid);
            i += 1;
        }

        // Weapons: slotIndex:tdbid,slotIndex:tdbid...
        result += "|";
        let wCount: Int32 = ArraySize(this.weapons);
        i = 0;
        while i < wCount {
            if i > 0 { result += ","; }
            let wTdbid: TweakDBID = ItemID.GetTDBID(this.weapons[i].itemID);
            result += ToString(this.weapons[i].slotIndex) + ":" + TDBID.ToStringDEBUG(wTdbid);
            i += 1;
        }

        // Quickslots: slotType:tdbid,slotType:tdbid...
        result += "|";
        let qCount: Int32 = ArraySize(this.quickslots);
        i = 0;
        while i < qCount {
            if i > 0 { result += ","; }
            let qTdbid: TweakDBID = ItemID.GetTDBID(this.quickslots[i].itemID);
            result += ToString(this.quickslots[i].slotType) + ":" + TDBID.ToStringDEBUG(qTdbid);
            i += 1;
        }

        // Quickhacks: tdbid,tdbid...
        result += "|";
        let qhCount: Int32 = ArraySize(this.quickhacks);
        i = 0;
        while i < qhCount {
            if i > 0 { result += ","; }
            result += BuildPreset.EncodeSlotRecord(this.quickhacks[i]);
            i += 1;
        }

        return result + "|" + ToString(this.libraryId) + "," + ToString(this.createdOrder) + "," + ToString(this.updatedOrder) + "," + (this.pinned ? "1" : "0");
    }

    // Deserializes a string from external storage back into a BuildPreset
    public static func DeserializeFromString(raw: String) -> ref<BuildPreset> {
        // Keep empty fields so omitted weapons and quickslots cannot shift the deck.
        let sections: array<String> = StrSplit(raw, "|", true);
        if ArraySize(sections) < 7 {
            return null;
        }
        let preset: ref<BuildPreset> = new BuildPreset();
        preset.SetPresetName(sections[0]);
        preset.SetTimestamp(sections[1]);

        // Attributes: body,ref,tech,int,cool
        let attrs: array<String> = StrSplit(sections[2], ",");
        if ArraySize(attrs) >= 5 {
            preset.body = StringToInt(attrs[0], 3);
            preset.reflexes = StringToInt(attrs[1], 3);
            preset.technicalAbility = StringToInt(attrs[2], 3);
            preset.intelligence = StringToInt(attrs[3], 3);
            preset.cool = StringToInt(attrs[4], 3);
        }

        // Capacity: used,max
        let caps: array<String> = StrSplit(sections[3], ",");
        if ArraySize(caps) >= 2 {
            preset.cyberwareCapacity = StringToInt(caps[0], 0);
            preset.maxCyberwareCapacity = StringToInt(caps[1], 0);
        }

        // Perks
        if StrLen(sections[4]) > 0 {
            let perkTokens: array<String> = StrSplit(sections[4], ",");
            for tok in perkTokens {
                let pair: array<String> = StrSplit(tok, ":");
                if ArraySize(pair) == 2 {
                    let p: SNewPerk;
                    p.type = IntEnum<gamedataNewPerkType>(StringToInt(pair[0], 0));
                    p.currLevel = StringToInt(pair[1], 0);
                    ArrayPush(preset.perks, p);
                }
            }
        }

        // Relic Perks
        if StrLen(sections[5]) > 0 {
            let relicTokens: array<String> = StrSplit(sections[5], ",");
            for tok in relicTokens {
                let pair: array<String> = StrSplit(tok, ":");
                if ArraySize(pair) == 2 {
                    let rp: SNewPerk;
                    rp.type = IntEnum<gamedataNewPerkType>(StringToInt(pair[0], 0));
                    rp.currLevel = StringToInt(pair[1], 0);
                    ArrayPush(preset.relicPerks, rp);
                }
            }
        }

        // Cyberware: area:slot:tdbid
        if StrLen(sections[6]) > 0 {
            let cwTokens: array<String> = StrSplit(sections[6], ",");
            for tok in cwTokens {
                let parts: array<String> = StrSplit(tok, ":");
                if ArraySize(parts) == 3 {
                    let cw: ref<PresetCyberwareItem> = new PresetCyberwareItem();
                    cw.area = IntEnum<gamedataEquipmentArea>(StringToInt(parts[0], 0));
                    cw.slotIndex = StringToInt(parts[1], 0);
                    cw.SetRecord(BuildPreset.DecodeSlotRecord(parts[2]));
                    ArrayPush(preset.cyberware, cw);
                }
            }
        }

        // Weapons: slot:tdbid
        if ArraySize(sections) >= 8 && StrLen(sections[7]) > 0 {
            let wTokens: array<String> = StrSplit(sections[7], ",");
            for tok in wTokens {
                let parts: array<String> = StrSplit(tok, ":");
                if ArraySize(parts) == 2 {
                    let w: ref<PresetWeaponItem> = new PresetWeaponItem();
                    w.slotIndex = StringToInt(parts[0], 0);
                    w.itemID = ItemID.FromTDBID(TDBID.Create(parts[1]));
                    ArrayPush(preset.weapons, w);
                }
            }
        }

        // Quickslots: slotType:tdbid
        if ArraySize(sections) >= 9 && StrLen(sections[8]) > 0 {
            let qTokens: array<String> = StrSplit(sections[8], ",");
            for tok in qTokens {
                let parts: array<String> = StrSplit(tok, ":");
                if ArraySize(parts) == 2 {
                    let q: ref<PresetQuickslotItem> = new PresetQuickslotItem();
                    q.slotType = StringToInt(parts[0], 0);
                    q.itemID = ItemID.FromTDBID(TDBID.Create(parts[1]));
                    ArrayPush(preset.quickslots, q);
                }
            }
        }

        // Quickhacks: tdbid,tdbid...
        if ArraySize(sections) >= 10 && StrLen(sections[9]) > 0 {
            let qhTokens: array<String> = StrSplit(sections[9], ",");
            for tok in qhTokens {
                if StrLen(tok) > 0 {
                    ArrayPush(preset.quickhacks, BuildPreset.DecodeSlotRecord(tok));
                }
            }
        }

        if ArraySize(sections) > 10 {
            let metadata: array<String> = StrSplit(sections[10], ",");
            if ArraySize(metadata) == 4 {
                preset.libraryId = StringToInt(metadata[0], 0);
                preset.createdOrder = StringToInt(metadata[1], 0);
                preset.updatedOrder = StringToInt(metadata[2], 0);
                preset.pinned = Equals(metadata[3], "1");
            }
        }
        return preset;
    }

    // Exports this preset as a compact, shareable CBM3 build code
    public func ExportToBuildCode() -> String {
        return BuildCodeValidator.PackPreset(this);
    }
}
