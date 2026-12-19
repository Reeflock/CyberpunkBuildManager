// ============================================================================
// Cyberpunk Build Manager - Core Manager (Snapshot, Validation, Restoration)
// Language: Redscript (.reds)
// Path: r6\scripts\CyberpunkBuildManager\Core\BuildPresetManager.reds
// ============================================================================

module CyberpunkBuildManager.Core

import CyberpunkBuildManager.Storage.*

// Run the same synchronous game routines as the queued requests, including UI and cache updates.
@addMethod(ItemModificationSystem)
public func CBMInstallProgram(player: ref<PlayerPuppet>, deck: ItemID, program: ItemID, slot: TweakDBID) -> Bool {
    return this.InstallItemPart(player, deck, program, slot);
}

@addMethod(ItemModificationSystem)
public func CBMRemoveProgram(player: ref<PlayerPuppet>, deck: ItemID, slot: TweakDBID) {
    this.RemoveItemPart(player, deck, slot, true);
}

// ----------------------------------------------------------------------------
// Extension on PlayerDevelopmentData for deterministic, bulletproof point setting
// ----------------------------------------------------------------------------
@addMethod(PlayerDevelopmentData)
public func SetDevPointsExact(type: gamedataDevelopmentPointType, unspent: Int32, spent: Int32) {
    let dIndex: Int32 = this.GetDevPointsIndex(type);
    if dIndex >= 0 {
        if unspent < 0 {
            unspent = 0;
        }
        if spent < 0 {
            spent = 0;
        }
        this.m_devPoints[dIndex].unspent = unspent;
        this.m_devPoints[dIndex].spent = spent;
        this.UpdateUIBB();
    }
}

@addMethod(PlayerDevelopmentData)
public func GetAllBoughtPerks() -> array<SNewPerk> {
    let result: array<SNewPerk>;
    let aCount: Int32 = ArraySize(this.m_attributesData);
    let i: Int32 = 0;
    while i < aCount {
        let pCount: Int32 = ArraySize(this.m_attributesData[i].unlockedPerks);
        let j: Int32 = 0;
        while j < pCount {
            let perk: SNewPerk = this.m_attributesData[i].unlockedPerks[j];
            if perk.currLevel > 0 {
                ArrayPush(result, perk);
            }
            j += 1;
        }
        i += 1;
    }
    return result;
}

@addMethod(PlayerDevelopmentData)
public func GetBoughtPerkLevel(perkType: gamedataNewPerkType) -> Int32 {
    let aCount: Int32 = ArraySize(this.m_attributesData);
    let i: Int32 = 0;
    while i < aCount {
        let pCount: Int32 = ArraySize(this.m_attributesData[i].unlockedPerks);
        let j: Int32 = 0;
        while j < pCount {
            if Equals(this.m_attributesData[i].unlockedPerks[j].type, perkType) {
                return this.m_attributesData[i].unlockedPerks[j].currLevel;
            }
            j += 1;
        }
        i += 1;
    }
    return 0;
}

@addMethod(PlayerDevelopmentData)
public func GetTotalSpentRelicPoints() -> Int32 {
    let total: Int32 = 0;
    let aCount: Int32 = ArraySize(this.m_attributesData);
    let i: Int32 = 0;
    while i < aCount {
        if Equals(this.m_attributesData[i].type, gamedataAttributeDataType.EspionageAttributeData) {
            let pCount: Int32 = ArraySize(this.m_attributesData[i].unlockedPerks);
            let j: Int32 = 0;
            while j < pCount {
                let perk: SNewPerk = this.m_attributesData[i].unlockedPerks[j];
                if perk.currLevel > 0 {
                    total += BuildPresetManager.GetRelicPerkCost(perk.type);
                }
                j += 1;
            }
        }
        i += 1;
    }
    return total;
}

public class BuildPresetManager {

    // Resolves localized item display name with TweakDB fallback
    public static func GetItemDisplayName(tdbid: TweakDBID) -> String {
        let rec: ref<Item_Record> = TweakDBInterface.GetItemRecord(tdbid);
        let nameStr: String = "";
        if IsDefined(rec) {
            nameStr = GetLocalizedTextByKey(rec.DisplayName());
        }
        if StrLen(nameStr) == 0 {
            nameStr = TDBID.ToStringDEBUG(tdbid);
        }
        return nameStr;
    }

    // Sells existing primary or Relic perks whose level exceeds the target preset
    private static func SellExcessPerks(devData: ref<PlayerDevelopmentData>, curBoughtPerks: array<SNewPerk>, preset: ref<BuildPreset>, isEspionage: Bool) {
        for curPerk in curBoughtPerks {
            if Equals(devData.IsNewPerkEspionage(curPerk.type), isEspionage) {
                let targetLvl: Int32 = isEspionage ? preset.GetPresetRelicPerkLevel(curPerk.type) : preset.GetPresetPerkLevel(curPerk.type);
                if curPerk.currLevel > targetLvl {
                    let soldLevel: Int32 = 0;
                    let toSell: Int32 = curPerk.currLevel - targetLvl;
                    let s: Int32 = 0;
                    while s < toSell {
                        devData.ForceSellNewPerk(curPerk.type, soldLevel);
                        s += 1;
                    }
                }
            }
        }
    }

    // Returns all 10 Cyberware equipment areas in Cyberpunk 2077 (SystemReplacementCW first so Chrome Compressor capacity applies early)
    public static func GetCyberwareAreas() -> array<gamedataEquipmentArea> {
        let areas: array<gamedataEquipmentArea>;
        ArrayPush(areas, gamedataEquipmentArea.SystemReplacementCW);
        ArrayPush(areas, gamedataEquipmentArea.FrontalCortexCW);
        ArrayPush(areas, gamedataEquipmentArea.ArmsCW);
        ArrayPush(areas, gamedataEquipmentArea.EyesCW);
        ArrayPush(areas, gamedataEquipmentArea.MusculoskeletalSystemCW);
        ArrayPush(areas, gamedataEquipmentArea.HandsCW);
        ArrayPush(areas, gamedataEquipmentArea.NervousSystemCW);
        ArrayPush(areas, gamedataEquipmentArea.CardiovascularSystemCW);
        ArrayPush(areas, gamedataEquipmentArea.IntegumentarySystemCW);
        ArrayPush(areas, gamedataEquipmentArea.LegsCW);
        return areas;
    }

    // Checks if a Relic perk is a Milestone perk (Jailbreak, Emergency Cloaking, Vulnerability Analytics)
    public static func IsRelicMilestone(perkType: gamedataNewPerkType) -> Bool {
        return Equals(perkType, gamedataNewPerkType.Espionage_Central_Milestone_1) 
            || Equals(perkType, gamedataNewPerkType.Espionage_Left_Milestone_Perk) 
            || Equals(perkType, gamedataNewPerkType.Espionage_Right_Milestone_1);
    }

    // Returns point cost for a given Relic (Espionage) perk: Milestones cost 3, Upgrades cost 1
    public static func GetRelicPerkCost(perkType: gamedataNewPerkType) -> Int32 {
        if BuildPresetManager.IsRelicMilestone(perkType) {
            return 3;
        }
        return 1;
    }

    // Checks if the Relic / Espionage skill tree is unlocked
    public static func IsRelicTreeUnlocked(player: ref<PlayerPuppet>) -> Bool {
        if !IsDefined(player) {
            return false;
        }
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(player.GetGame());
        if IsDefined(qs) {
            return qs.GetFactStr("ep1_tree_unlocked") > 0;
        }
        return false;
    }

    // Checks if two cyberware ItemIDs represent the same cyberware record (including base vs side-upgrade)
    public static func IsSameCyberware(itemA: ItemID, itemB: ItemID) -> Bool {
        if !ItemID.IsValid(itemA) || !ItemID.IsValid(itemB) {
            return false;
        }
        if itemA == itemB {
            return true;
        }
        let tdbA: TweakDBID = ItemID.GetTDBID(itemA);
        let tdbB: TweakDBID = ItemID.GetTDBID(itemB);
        if tdbA == tdbB {
            return true;
        }
        let recA: ref<Item_Record> = RPGManager.GetItemRecord(itemA);
        if IsDefined(recA) && IsDefined(recA.SideUpgradeItem()) && recA.SideUpgradeItem().GetID() == tdbB {
            return true;
        }
        let recB: ref<Item_Record> = RPGManager.GetItemRecord(itemB);
        if IsDefined(recB) && IsDefined(recB.SideUpgradeItem()) && recB.SideUpgradeItem().GetID() == tdbA {
            return true;
        }
        // Match items by localized DisplayName and EquipArea (handles tier differences like Tier 3 vs Tier 5)
        if IsDefined(recA) && IsDefined(recB) {
            if Equals(recA.EquipArea().Type(), recB.EquipArea().Type()) && Equals(recA.DisplayName(), recB.DisplayName()) {
                return true;
            }
        }
        return false;
    }

    // A local snapshot can identify a particular roll. Imported IDs only identify a model.
    private static func MatchesEquipped(player: ref<PlayerPuppet>, current: ItemID, target: ItemID, force: Bool) -> Bool {
        if !ItemID.IsValid(current) || !ItemID.IsValid(target) { return false; }
        let record: TweakDBID = ItemID.GetTDBID(target);
        if record == ItemID.GetTDBID(current) {
            return current == target || ItemID.IsQuery(target)
                || !GameInstance.GetTransactionSystem(player.GetGame()).HasItem(player, target);
        }
        if !IsDefined(TweakDBInterface.GetItemRecord(record)) { return false; }
        return !force && BuildPresetManager.IsSameCyberware(current, target);
    }

    // Resolves the best candidate ItemID in inventory for a target cyberware:
    // 1. If exact ItemID exists in inventory, returns it.
    // 2. Otherwise scans inventory for all items matching cyberware type,
    //    and selects the candidate with the highest Quality tier (and Plus tier).
    // 3. Falls back to GetItemDataByTDBID or targetItem.
    public static func ResolveBestCyberware(player: ref<PlayerPuppet>, targetItem: ItemID) -> ItemID {
        let emptyList: array<wref<gameItemData>>;
        return BuildPresetManager.ResolveBestCyberware(player, targetItem, emptyList);
    }

    public static func ResolveBestCyberware(player: ref<PlayerPuppet>, targetItem: ItemID, itemList: array<wref<gameItemData>>) -> ItemID {
        if !ItemID.IsValid(targetItem) || !IsDefined(player) {
            return targetItem;
        }

        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(player.GetGame());
        if !IsDefined(ts) {
            return targetItem;
        }

        if !IsDefined(TweakDBInterface.GetItemRecord(ItemID.GetTDBID(targetItem))) {
            return ItemID.None();
        }

        // If exact saved instance is still in inventory, use it directly
        if ts.HasItem(player, targetItem) {
            return targetItem;
        }

        let targetTDBID: TweakDBID = ItemID.GetTDBID(targetItem);
        let tgtRec: ref<Item_Record> = RPGManager.GetItemRecord(targetItem);
        let sideTDBID: TweakDBID = TDBID.None();
        if IsDefined(tgtRec) && IsDefined(tgtRec.SideUpgradeItem()) {
            sideTDBID = tgtRec.SideUpgradeItem().GetID();
        }

        if ArraySize(itemList) == 0 {
            ts.GetItemList(player, itemList);
        }

        let bestItem: ItemID = ItemID.None();
        let bestScore: Float = -1.0;

        for item in itemList {
            let curID: ItemID = item.GetID();
            let matches: Bool = BuildPresetManager.IsSameCyberware(curID, targetItem);

            if matches {
                // Tier Score: Quality (0-4) * 10.0 + IsItemPlus (0-2)
                let quality: Float = item.GetStatValueByType(gamedataStatType.Quality);
                let plus: Float = item.GetStatValueByType(gamedataStatType.IsItemPlus);
                let score: Float = (quality * 10.0) + plus;

                if score > bestScore {
                    bestScore = score;
                    bestItem = curID;
                }
            }
        }

        if ItemID.IsValid(bestItem) {
            return bestItem;
        }

        // Fallback: Query transaction system directly
        let invData: wref<gameItemData> = ts.GetItemDataByTDBID(player, targetTDBID);
        if IsDefined(invData) && ItemID.IsValid(invData.GetID()) {
            return invData.GetID();
        }

        if TDBID.IsValid(sideTDBID) {
            let sideData: wref<gameItemData> = ts.GetItemDataByTDBID(player, sideTDBID);
            if IsDefined(sideData) && ItemID.IsValid(sideData.GetID()) {
                return sideData.GetID();
            }
        }

        return targetItem;
    }

    // Returns the 8 Cyberdeck program attachment slot TweakDBIDs
    public static func GetCyberdeckProgramSlots() -> array<TweakDBID> {
        let slots: array<TweakDBID>;
        ArrayPush(slots, t"AttachmentSlots.CyberdeckProgram1");
        ArrayPush(slots, t"AttachmentSlots.CyberdeckProgram2");
        ArrayPush(slots, t"AttachmentSlots.CyberdeckProgram3");
        ArrayPush(slots, t"AttachmentSlots.CyberdeckProgram4");
        ArrayPush(slots, t"AttachmentSlots.CyberdeckProgram5");
        ArrayPush(slots, t"AttachmentSlots.CyberdeckProgram6");
        ArrayPush(slots, t"AttachmentSlots.CyberdeckProgram7");
        ArrayPush(slots, t"AttachmentSlots.CyberdeckProgram8");
        return slots;
    }

    // Returns total slot capacity for an equipment area, decoupled from asynchronous perk lock updates
    public static func GetMaxSlotsForArea(eqData: ref<EquipmentSystemPlayerData>, area: gamedataEquipmentArea) -> Int32 {
        if !IsDefined(eqData) {
            return 0;
        }
        let slotCount: Int32 = eqData.GetNumberOfSlots(area, false);
        let areaRecord: ref<EquipmentArea_Record> = eqData.GetEquipAreaRecordByType(area);
        if IsDefined(areaRecord) {
            let tdbCount: Int32 = areaRecord.GetEquipSlotsCount();
            if tdbCount > slotCount {
                slotCount = tdbCount;
            }
        }
        return slotCount;
    }

    // Finds the equipped Cyberdeck across any slot in SystemReplacementCW (essential for CyberwareEx multi-OS compatibility)
    public static func GetEquippedCyberdeck(eqData: ref<EquipmentSystemPlayerData>, ts: ref<TransactionSystem>, player: ref<PlayerPuppet>) -> ItemID {
        if !IsDefined(eqData) || !IsDefined(ts) || !IsDefined(player) {
            return ItemID.None();
        }
        let slotCount: Int32 = BuildPresetManager.GetMaxSlotsForArea(eqData, gamedataEquipmentArea.SystemReplacementCW);
        let s: Int32 = 0;
        while s < slotCount {
            let item: ItemID = eqData.GetItemInEquipSlot(gamedataEquipmentArea.SystemReplacementCW, s);
            if ItemID.IsValid(item) {
                let itemData: ref<gameItemData> = ts.GetItemData(player, item);
                if IsDefined(itemData) && itemData.HasTag(n"Cyberdeck") {
                    return item;
                }
            }
            s += 1;
        }
        return ItemID.None();
    }

    // Returns canonical spell name (shardType CName) from program TDBID
    public static func GetQuickhackShardType(tdbid: TweakDBID) -> CName {
        return TweakDBInterface.GetCName(tdbid + t".shardType", n"");
    }

    // Resolves best quickhack program in inventory: exact match first, highest quality same spell second
    public static func ResolveBestQuickhack(player: ref<PlayerPuppet>, targetTDBID: TweakDBID) -> ItemID {
        let emptyList: array<wref<gameItemData>>;
        return BuildPresetManager.ResolveBestQuickhack(player, targetTDBID, emptyList);
    }

    public static func ResolveBestQuickhack(player: ref<PlayerPuppet>, targetTDBID: TweakDBID, itemList: array<wref<gameItemData>>) -> ItemID {
        if !IsDefined(player) || !TDBID.IsValid(targetTDBID) || !IsDefined(TweakDBInterface.GetItemRecord(targetTDBID)) {
            return ItemID.None();
        }
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(player.GetGame());
        let exactID: ItemID = ItemID.FromTDBID(targetTDBID);
        if ts.HasItem(player, exactID) {
            return exactID;
        }

        let targetShard: CName = BuildPresetManager.GetQuickhackShardType(targetTDBID);
        if !IsNameValid(targetShard) {
            return ItemID.None();
        }

        if ArraySize(itemList) == 0 {
            ts.GetItemList(player, itemList);
        }

        let bestItem: ItemID = ItemID.None();
        let bestQuality: Int32 = -1;

        for item in itemList {
            let iid: ItemID = item.GetID();
            if Equals(RPGManager.GetItemType(iid), gamedataItemType.Prt_Program) {
                let shard: CName = BuildPresetManager.GetQuickhackShardType(ItemID.GetTDBID(iid));
                if Equals(shard, targetShard) {
                    let qVal: Int32 = UIItemsHelper.QualityEnumToInt(RPGManager.GetItemQuality(item));
                    if qVal > bestQuality {
                        bestQuality = qVal;
                        bestItem = iid;
                    }
                }
            }
        }
        return bestItem;
    }

    private static func RestoreProgram(player: ref<PlayerPuppet>, deckID: ItemID, slot: TweakDBID, wanted: TweakDBID, available: array<TweakDBID>, items: array<wref<gameItemData>>) -> Bool {
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(player.GetGame());
        let deck: ref<gameItemData> = ts.GetItemData(player, deckID);
        let mods: ref<ItemModificationSystem> = GameInstance.GetScriptableSystemsContainer(player.GetGame()).Get(n"ItemModificationSystem") as ItemModificationSystem;
        if !IsDefined(deck) || !IsDefined(mods) { return false; }
        if !TDBID.IsValid(wanted) {
            if deck.HasPartInSlot(slot) { mods.CBMRemoveProgram(player, deckID, slot); }
            return !deck.HasPartInSlot(slot);
        }
        let part: InnerItemData;
        if deck.HasPartInSlot(slot) {
            deck.GetItemPart(part, slot);
            if ItemID.GetTDBID(InnerItemData.GetItemID(part)) == wanted { return true; }
        } else if !ArrayContains(available, slot) {
            return false;
        }
        let candidate: ItemID = BuildPresetManager.ResolveBestQuickhack(player, wanted, items);
        if !ItemID.IsValid(candidate) || !ts.HasItem(player, candidate) { return false; }
        if !mods.CBMInstallProgram(player, deckID, candidate, slot) || !deck.HasPartInSlot(slot) { return false; }
        deck.GetItemPart(part, slot);
        return ItemID.GetTDBID(InnerItemData.GetItemID(part)) == ItemID.GetTDBID(candidate);
    }

    // Resolves best weapon in inventory: exact match first, highest quality same model second
    public static func ResolveBestWeapon(player: ref<PlayerPuppet>, targetItem: ItemID) -> ItemID {
        let emptyList: array<wref<gameItemData>>;
        return BuildPresetManager.ResolveBestWeapon(player, targetItem, emptyList);
    }

    public static func ResolveBestWeapon(player: ref<PlayerPuppet>, targetItem: ItemID, itemList: array<wref<gameItemData>>) -> ItemID {
        if !IsDefined(player) || !ItemID.IsValid(targetItem) {
            return ItemID.None();
        }
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(player.GetGame());
        if ts.HasItem(player, targetItem) {
            return targetItem;
        }

        let targetTDBID: TweakDBID = ItemID.GetTDBID(targetItem);
        if ArraySize(itemList) == 0 {
            ts.GetItemList(player, itemList);
        }

        let bestItem: ItemID = ItemID.None();
        let bestQuality: Int32 = -1;

        for item in itemList {
            let iid: ItemID = item.GetID();
            if ItemID.GetTDBID(iid) == targetTDBID {
                let qVal: Int32 = UIItemsHelper.QualityEnumToInt(RPGManager.GetItemQuality(item));
                if qVal > bestQuality {
                    bestQuality = qVal;
                    bestItem = iid;
                }
            }
        }
        return bestItem;
    }

    // ------------------------------------------------------------------------
    // SNAPSHOT: Captures current Attributes, Primary Perks, Relic Perks, Cyberware, and optional Arsenal
    // ------------------------------------------------------------------------
    public static func TakeSnapshot(player: ref<PlayerPuppet>, presetName: String) -> ref<BuildPreset> {
        return BuildPresetManager.TakeSnapshot(player, presetName, true, true);
    }

    public static func TakeSnapshot(player: ref<PlayerPuppet>, presetName: String, includeWeapons: Bool, includeQuickhacks: Bool) -> ref<BuildPreset> {
        if !IsDefined(player) {
            return null;
        }

        let preset: ref<BuildPreset> = new BuildPreset();
        preset.SetPresetName(presetName);

        let statsSys: ref<StatsSystem> = GameInstance.GetStatsSystem(player.GetGame());
        let devData: ref<PlayerDevelopmentData> = PlayerDevelopmentSystem.GetData(player);
        let eqData: ref<EquipmentSystemPlayerData> = EquipmentSystem.GetData(player);
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(player.GetGame());
        let pId: StatsObjectID = Cast<StatsObjectID>(player.GetEntityID());

        // 1. Snapshot Base Attributes (using devData to avoid Gorilla Arms / cyberware / buff stat inflation)
        preset.body = Cast<Int32>(devData.GetAttributeValue(gamedataStatType.Strength));
        preset.reflexes = Cast<Int32>(devData.GetAttributeValue(gamedataStatType.Reflexes));
        preset.technicalAbility = Cast<Int32>(devData.GetAttributeValue(gamedataStatType.TechnicalAbility));
        preset.intelligence = Cast<Int32>(devData.GetAttributeValue(gamedataStatType.Intelligence));
        preset.cool = Cast<Int32>(devData.GetAttributeValue(gamedataStatType.Cool));

        // Snapshot in-game timestamp
        let gt: GameTime = GameInstance.GetTimeSystem(player.GetGame()).GetGameTime();
        let days: Int32 = GameTime.Days(gt);
        let hours: Int32 = GameTime.Hours(gt);
        let mins: Int32 = GameTime.Minutes(gt);
        let hStr: String = (hours < 10) ? ("0" + ToString(hours)) : ToString(hours);
        let mStr: String = (mins < 10) ? ("0" + ToString(mins)) : ToString(mins);
        preset.SetTimestamp("Day " + ToString(days) + " • " + hStr + ":" + mStr);

        // 2. Snapshot Perks (Segregate Primary Perks vs Relic/Espionage Perks directly from m_attributesData)
        let boughtPerks: array<SNewPerk> = devData.GetAllBoughtPerks();
        for perkRecord in boughtPerks {
            if devData.IsNewPerkEspionage(perkRecord.type) {
                ArrayPush(preset.relicPerks, perkRecord);
            } else {
                ArrayPush(preset.perks, perkRecord);
            }
        }

        // 3. Snapshot Cyberware across all 10 areas
        let cwAreas: array<gamedataEquipmentArea> = BuildPresetManager.GetCyberwareAreas();
        for area in cwAreas {
            let slotCount: Int32 = BuildPresetManager.GetMaxSlotsForArea(eqData, area);
            let s: Int32 = 0;
            while s < slotCount {
                let equippedItem: ItemID = eqData.GetItemInEquipSlot(area, s);
                if ItemID.IsValid(equippedItem) {
                    let sideUpgrade: ref<Item_Record>;
                    if Equals(area, gamedataEquipmentArea.MusculoskeletalSystemCW)
                        && !RPGManager.CyberwareHasSideUpgrade(equippedItem, sideUpgrade) {
                        // The game's reverse lookup can also return a different implant
                        // with the same type, quality and stat shard (Rara Avis / Para Bellum).
                        let origItem: ItemID = eqData.GetOriginalItemIDFromSideUpgrade(equippedItem);
                        if ItemID.IsValid(origItem)
                            && RPGManager.CyberwareHasSideUpgrade(origItem, sideUpgrade)
                            && sideUpgrade.GetID() == ItemID.GetTDBID(equippedItem) {
                            equippedItem = origItem;
                        }
                    }
                    let cwItem: ref<PresetCyberwareItem> = new PresetCyberwareItem();
                    cwItem.area = area;
                    cwItem.slotIndex = s;
                    cwItem.itemID = equippedItem;
                    ArrayPush(preset.cyberware, cwItem);
                }
                s += 1;
            }
        }

        // 4. Snapshot Cyberware Capacity (Used / Max)
        preset.cyberwareCapacity = Cast<Int32>(statsSys.GetStatValue(pId, gamedataStatType.HumanityAllocated));
        preset.maxCyberwareCapacity = Cast<Int32>(statsSys.GetStatValue(pId, gamedataStatType.HumanityTotalMaxValue));

        // 5. Snapshot Cyberdeck Quickhacks (if option enabled and Cyberdeck equipped)
        if includeQuickhacks {
            let osItem: ItemID = BuildPresetManager.GetEquippedCyberdeck(eqData, ts, player);
            if ItemID.IsValid(osItem) {
                let osData: ref<gameItemData> = ts.GetItemData(player, osItem);
                if IsDefined(osData) {
                    let qhSlots: array<TweakDBID> = BuildPresetManager.GetCyberdeckProgramSlots();
                    let partData: InnerItemData;
                    for qSlot in qhSlots {
                        let program: TweakDBID = TDBID.None();
                        if osData.HasPartInSlot(qSlot) {
                            osData.GetItemPart(partData, qSlot);
                            let progID: ItemID = InnerItemData.GetItemID(partData);
                            if ItemID.IsValid(progID) {
                                program = ItemID.GetTDBID(progID);
                            }
                        }
                        ArrayPush(preset.quickhacks, program);
                    }
                }
            }
        }

        // 6. Snapshot Weapons & Quickslots (if option enabled)
        if includeWeapons {
            let wIdx: Int32 = 0;
            while wIdx < 3 {
                let wItem: ItemID = eqData.GetItemInEquipSlot(gamedataEquipmentArea.Weapon, wIdx);
                if ItemID.IsValid(wItem) {
                    let pw: ref<PresetWeaponItem> = new PresetWeaponItem();
                    pw.slotIndex = wIdx;
                    pw.itemID = wItem;
                    ArrayPush(preset.weapons, pw);
                }
                wIdx += 1;
            }

            // Consumable (Healing/Stim)
            let cItem: ItemID = eqData.GetItemInEquipSlot(gamedataEquipmentArea.Consumable, 0);
            if ItemID.IsValid(cItem) {
                let pq1: ref<PresetQuickslotItem> = new PresetQuickslotItem();
                pq1.slotType = 0;
                pq1.itemID = cItem;
                ArrayPush(preset.quickslots, pq1);
            }

            // Gadget (Grenade/Camo)
            let gItem: ItemID = eqData.GetItemInEquipSlot(gamedataEquipmentArea.QuickSlot, 0);
            if ItemID.IsValid(gItem) {
                let pq2: ref<PresetQuickslotItem> = new PresetQuickslotItem();
                pq2.slotType = 1;
                pq2.itemID = gItem;
                ArrayPush(preset.quickslots, pq2);
            }
        }

        return preset;
    }

    // ------------------------------------------------------------------------
    // POOL CALCULATORS (Single Source of Truth)
    // ------------------------------------------------------------------------
    public static func CalculateAttributePool(player: ref<PlayerPuppet>, devData: ref<PlayerDevelopmentData>) -> Int32 {
        let curSpent: Int32 = 0;
        let bVal: Int32 = Cast<Int32>(devData.GetAttributeValue(gamedataStatType.Strength));
        let rVal: Int32 = Cast<Int32>(devData.GetAttributeValue(gamedataStatType.Reflexes));
        let tVal: Int32 = Cast<Int32>(devData.GetAttributeValue(gamedataStatType.TechnicalAbility));
        let iVal: Int32 = Cast<Int32>(devData.GetAttributeValue(gamedataStatType.Intelligence));
        let cVal: Int32 = Cast<Int32>(devData.GetAttributeValue(gamedataStatType.Cool));

        if bVal > 3 { curSpent += bVal - 3; }
        if rVal > 3 { curSpent += rVal - 3; }
        if tVal > 3 { curSpent += tVal - 3; }
        if iVal > 3 { curSpent += iVal - 3; }
        if cVal > 3 { curSpent += cVal - 3; }

        let unspent: Int32 = devData.GetDevPoints(gamedataDevelopmentPointType.Attribute);
        if unspent < 0 { unspent = 0; }
        return unspent + curSpent;
    }

    private static func PrimarySpent(devData: ref<PlayerDevelopmentData>) -> Int32 {
        let curSpent: Int32 = 0;
        let boughtPerks: array<SNewPerk> = devData.GetAllBoughtPerks();
        for perk in boughtPerks {
            if !devData.IsNewPerkEspionage(perk.type) {
                curSpent += perk.currLevel;
            }
        }

        return curSpent;
    }

    public static func CalculatePerkPool(player: ref<PlayerPuppet>, statsSys: ref<StatsSystem>, devData: ref<PlayerDevelopmentData>) -> Int32 {
        let curSpent: Int32 = BuildPresetManager.PrimarySpent(devData);
        let unspent: Int32 = devData.GetDevPoints(gamedataDevelopmentPointType.Primary);
        let pId: StatsObjectID = Cast<StatsObjectID>(player.GetEntityID());
        let playerLevel: Int32 = Cast<Int32>(statsSys.GetStatValue(pId, gamedataStatType.Level));
        let minEarned: Int32 = (playerLevel > 1) ? (playerLevel - 1) : 0;

        let total: Int32 = unspent + curSpent;
        if total < minEarned {
            total = minEarned;
        }
        return total;
    }

    public static func CalculateRelicPool(player: ref<PlayerPuppet>, devData: ref<PlayerDevelopmentData>) -> Int32 {
        let profLevel: Int32 = devData.GetProficiencyLevel(gamedataProficiencyType.Espionage);
        let total: Int32 = (profLevel > 1) ? (profLevel - 1) : 0;
        let eIndex: Int32 = devData.GetDevPointsIndex(gamedataDevelopmentPointType.Espionage);
        if total <= 0 && eIndex >= 0 {
            let uR: Int32 = devData.m_devPoints[eIndex].unspent;
            let sR: Int32 = devData.m_devPoints[eIndex].spent;
            if uR < 0 { uR = 0; }
            if sR < 0 { sR = 0; }
            total = uR + sR;
        }

        // Strict Baseline Floor: Songbird grants exactly 3 points upon unlocking the Espionage tree
        if total == 0 && BuildPresetManager.IsRelicTreeUnlocked(player) {
            total = 3;
        }
        return total;
    }

    // ------------------------------------------------------------------------
    // VALIDATE: Check attribute, perk, and relic point availability
    // Returns:
    //  1 = Valid (Player has enough total points to load this preset)
    // -1 = Not enough Attribute Points
    // -2 = Not enough Perk Points
    // -3 = Not enough Relic Points
    //  0 = Invalid player or preset
    // ------------------------------------------------------------------------
    public static func ValidatePreset(player: ref<PlayerPuppet>, preset: ref<BuildPreset>) -> Int32 {
        if !IsDefined(player) || !IsDefined(preset) {
            return 0;
        }

        let statsSys: ref<StatsSystem> = GameInstance.GetStatsSystem(player.GetGame());
        let devData: ref<PlayerDevelopmentData> = PlayerDevelopmentSystem.GetData(player);

        // 1. Attribute Check
        let totalAttr: Int32 = BuildPresetManager.CalculateAttributePool(player, devData);
        if preset.GetTotalRequiredAttributePoints() > totalAttr {
            return -1;
        }

        // 2. Perk Check
        let totalPerks: Int32 = BuildPresetManager.CalculatePerkPool(player, statsSys, devData);
        if preset.GetTotalRequiredPerkPoints() > totalPerks {
            return -2;
        }

        // 3. Relic Check
        let reqRelic: Int32 = preset.GetTotalRequiredRelicPoints();
        if reqRelic > 0 {
            let totalRelic: Int32 = BuildPresetManager.CalculateRelicPool(player, devData);
            if reqRelic > totalRelic {
                return -3;
            }
        }

        return 1;
    }

    // Checks if preset has the Edgerunner perk (Tech_Master_Perk_3)
    public static func PresetHasEdgerunner(preset: ref<BuildPreset>) -> Bool {
        if !IsDefined(preset) {
            return false;
        }
        return preset.GetPresetPerkLevel(gamedataNewPerkType.Tech_Master_Perk_3) > 0;
    }

    // ------------------------------------------------------------------------
    private static func ImplantCost(player: ref<PlayerPuppet>, data: ref<gameItemData>) -> Float {
        if IsDefined(data) {
            let requirements: array<SItemStackRequirementData> = RPGManager.GetEquipRequirements(player, data);
            for requirement in requirements {
                if Equals(requirement.statType, gamedataStatType.HumanityAvailable) {
                    return requirement.requiredValue;
                }
            }
        }
        return 0.0;
    }

    // A null preset measures installed gear. Otherwise predict the items the loader will keep or equip.
    private static func LoadoutCapacity(player: ref<PlayerPuppet>, preset: ref<BuildPreset>, force: Bool, opt preview: ref<BuildPresetAudit>) -> Int32 {
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(player.GetGame());
        let eq: ref<EquipmentSystemPlayerData> = EquipmentSystem.GetData(player);
        let inventory: array<wref<gameItemData>>;
        if IsDefined(preset) { ts.GetItemList(player, inventory); }
        let cost: Float = 0.0;
        let areas: array<gamedataEquipmentArea> = BuildPresetManager.GetCyberwareAreas();
        for area in areas {
            let slots: Int32 = BuildPresetManager.GetMaxSlotsForArea(eq, area);
            let index: Int32 = 0;
            while index < slots {
                let current: ItemID = eq.GetItemInEquipSlot(area, index);
                let slot: ref<PresetCyberwareItem> = IsDefined(preset) ? preset.GetCyberwareSlot(area, index) : null;
                let target: ItemID = IsDefined(slot) ? slot.ResolveID() : ItemID.None();
                let planned: ItemID = current;
                let reason: String = "";
                if IsDefined(preset) {
                    if !IsDefined(slot) {
                        planned = ItemID.None();
                    } else if !ItemID.IsValid(target) {
                        reason = "Record unavailable";
                    } else if !BuildPresetManager.MatchesEquipped(player, current, target, force) {
                        let resolved: ItemID = BuildPresetManager.ResolveBestCyberware(player, target, inventory);
                        if ItemID.IsValid(resolved) && ts.HasItem(player, resolved) { planned = resolved; }
                        else { reason = "Not owned"; }
                    }
                }
                if IsDefined(preview) {
                    let saved: TweakDBID = IsDefined(slot) ? slot.RecordID() : TDBID.None();
                    preview.RecordChoice(area, index, current, target, saved, planned, reason, false, ItemID.IsValid(target) && ts.HasItem(player, target));
                    if StrLen(reason) > 0 {
                        preview.missingCyberwareCount += 1;
                        ArrayPush(preview.missingCyberwareNames, BuildPresetManager.GetItemDisplayName(saved));
                    } else if IsDefined(slot) {
                        preview.ownedCyberware += 1;
                    }
                }
                if ItemID.IsValid(planned) {
                    let data: ref<gameItemData> = ts.GetItemData(player, planned);
                    cost += BuildPresetManager.ImplantCost(player, data);
                    if IsDefined(preview) && Equals(area, gamedataEquipmentArea.SystemReplacementCW)
                        && !ItemID.IsValid(preview.plannedDeck) && IsDefined(data) && data.HasTag(n"Cyberdeck") {
                        preview.plannedDeck = planned;
                    }
                }
                index += 1;
            }
        }
        return CeilF(cost);
    }

    private static func PreviewWeapon(player: ref<PlayerPuppet>, audit: ref<BuildPresetAudit>, area: gamedataEquipmentArea, index: Int32, target: ItemID, items: array<wref<gameItemData>>) {
        let eq: ref<EquipmentSystemPlayerData> = EquipmentSystem.GetData(player);
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(player.GetGame());
        let candidate: ItemID = BuildPresetManager.ResolveBestWeapon(player, target, items);
        let current: ItemID;
        let reason: String = "";
        if index < 0 || index >= BuildPresetManager.GetMaxSlotsForArea(eq, area) {
            reason = "Slot unavailable";
        } else {
            current = eq.GetItemInEquipSlot(area, index);
            if !ItemID.IsValid(candidate) || !ts.HasItem(player, candidate) {
                if ItemID.IsValid(current) && ItemID.GetTDBID(current) == ItemID.GetTDBID(target) {
                    candidate = current;
                } else {
                    reason = "Not owned";
                }
            }
        }
        if StrLen(reason) > 0 {
            audit.missingWeaponsCount += 1;
            ArrayPush(audit.missingWeaponsNames, BuildPresetManager.GetItemDisplayName(ItemID.GetTDBID(target)));
        } else { audit.ownedWeapons += 1; }
        audit.RecordChoice(area, index, current, target, ItemID.GetTDBID(target), candidate, reason, false, ItemID.IsValid(target) && ts.HasItem(player, target));
    }

    private static func PreviewPrograms(player: ref<PlayerPuppet>, preset: ref<BuildPreset>, audit: ref<BuildPresetAudit>, items: array<wref<gameItemData>>) {
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(player.GetGame());
        let slots: array<TweakDBID> = BuildPresetManager.GetCyberdeckProgramSlots();
        let available: array<TweakDBID>;
        let deck: ref<gameItemData>;
        if audit.isDeckEquipped {
            deck = ts.GetItemData(player, audit.plannedDeck);
            ts.GetAvailableSlotsOnItem(player, audit.plannedDeck, available);
        }
        let i: Int32 = 0;
        for wanted in preset.quickhacks {
            let current: ItemID = ItemID.None();
            let candidate: ItemID = ItemID.None();
            let reason: String = "";
            if !IsDefined(deck) || i >= ArraySize(slots) {
                reason = IsDefined(deck) ? "Slot unavailable" : "No target deck";
            } else {
                if deck.HasPartInSlot(slots[i]) {
                    let part: InnerItemData;
                    deck.GetItemPart(part, slots[i]);
                    current = InnerItemData.GetItemID(part);
                }
                if TDBID.IsValid(wanted) {
                    if ItemID.IsValid(current) && ItemID.GetTDBID(current) == wanted {
                        candidate = current;
                    } else if !ItemID.IsValid(current) && !ArrayContains(available, slots[i]) {
                        reason = "Slot unavailable";
                    } else {
                        candidate = BuildPresetManager.ResolveBestQuickhack(player, wanted, items);
                        if !ItemID.IsValid(candidate) || !ts.HasItem(player, candidate) { reason = "Program unavailable"; }
                    }
                }
            }
            if StrLen(reason) > 0 {
                if TDBID.IsValid(wanted) || audit.isDeckEquipped {
                    audit.missingQuickhacksCount += 1;
                    ArrayPush(audit.missingQuickhacksNames, BuildPresetManager.GetItemDisplayName(wanted));
                }
            } else if TDBID.IsValid(wanted) {
                if ItemID.GetTDBID(candidate) == wanted { audit.readyQuickhacks += 1; }
                else { audit.fallbackQuickhacks += 1; }
            }
            audit.RecordChoice(gamedataEquipmentArea.SystemReplacementCW, i, current, ItemID.None(), wanted, candidate, reason, true);
            i += 1;
        }
    }

    // AUDIT: Pre-Load audit calculating exact point deltas, capacity, and missing items
    // ------------------------------------------------------------------------
    public static func AuditPreset(player: ref<PlayerPuppet>, preset: ref<BuildPreset>) -> ref<BuildPresetAudit> {
        let audit: ref<BuildPresetAudit> = new BuildPresetAudit();
        if !IsDefined(player) || !IsDefined(preset) {
            return audit;
        }

        let statsSys: ref<StatsSystem> = GameInstance.GetStatsSystem(player.GetGame());
        let devData: ref<PlayerDevelopmentData> = PlayerDevelopmentSystem.GetData(player);
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(player.GetGame());
        let eqData: ref<EquipmentSystemPlayerData> = EquipmentSystem.GetData(player);
        let pId: StatsObjectID = Cast<StatsObjectID>(player.GetEntityID());

        // 1. Audit Attributes
        audit.availableAttr = BuildPresetManager.CalculateAttributePool(player, devData);
        audit.requiredAttr = preset.GetTotalRequiredAttributePoints();
        if audit.requiredAttr > audit.availableAttr {
            audit.missingAttr = audit.requiredAttr - audit.availableAttr;
        } else {
            audit.missingAttr = 0;
        }

        // 2. Audit Primary Perks
        audit.availablePerks = BuildPresetManager.CalculatePerkPool(player, statsSys, devData);
        audit.requiredPerks = preset.GetTotalRequiredPerkPoints();
        if audit.requiredPerks > audit.availablePerks {
            audit.missingPerks = audit.requiredPerks - audit.availablePerks;
        } else {
            audit.missingPerks = 0;
        }

        // 3. Audit Relic (Espionage)
        audit.isRelicTreeLocked = preset.GetTotalRequiredRelicPoints() > 0 && !BuildPresetManager.IsRelicTreeUnlocked(player);
        audit.requiredRelic = preset.GetTotalRequiredRelicPoints();
        if audit.requiredRelic > 0 {
            audit.availableRelic = BuildPresetManager.CalculateRelicPool(player, devData);
            if audit.requiredRelic > audit.availableRelic {
                audit.missingRelic = audit.requiredRelic - audit.availableRelic;
            } else {
                audit.missingRelic = 0;
            }
        } else {
            audit.availableRelic = 0;
            audit.missingRelic = 0;
        }

        // 4. Audit Cyberware Capacity & Edgerunner
        audit.requiredCapacity = BuildPresetManager.LoadoutCapacity(player, preset, false, audit);
        audit.currentCapacity = Cast<Int32>(statsSys.GetStatValue(pId, gamedataStatType.Humanity));
        audit.hasEdgerunner = BuildPresetManager.PresetHasEdgerunner(preset);
        audit.effectiveCeiling = audit.currentCapacity + (audit.hasEdgerunner ? 50 : 0);
        if audit.requiredCapacity > audit.effectiveCeiling {
            audit.missingCapacity = audit.requiredCapacity - audit.effectiveCeiling;
        } else {
            audit.missingCapacity = 0;
        }

        // 5. Audit Cyberware Inventory Items
        let invItems: array<wref<gameItemData>>;
        ts.GetItemList(player, invItems);

        audit.totalCyberware = ArraySize(preset.cyberware);
        audit.hasExpandedSlots = preset.HasExpandedSlots();
        for cw in preset.cyberware {
            if cw.slotIndex < 0 || cw.slotIndex >= BuildPresetManager.GetMaxSlotsForArea(eqData, cw.area) {
                audit.missingSlotsCount += 1;
                audit.RecordChoice(cw.area, cw.slotIndex, ItemID.None(), cw.ResolveID(), cw.RecordID(), ItemID.None(), "Slot unavailable", false);
            }
        }

        audit.hasWeapons = preset.HasWeapons() || preset.HasQuickslots();
        audit.totalWeapons = ArraySize(preset.weapons) + ArraySize(preset.quickslots);
        for w in preset.weapons {
            BuildPresetManager.PreviewWeapon(player, audit, gamedataEquipmentArea.Weapon, w.slotIndex, w.itemID, invItems);
        }
        for q in preset.quickslots {
            BuildPresetManager.PreviewWeapon(player, audit, q.slotType == 0 ? gamedataEquipmentArea.Consumable : gamedataEquipmentArea.QuickSlot, 0, q.itemID, invItems);
        }
        audit.hasQuickhacks = preset.HasQuickhacks();
        audit.totalQuickhacks = preset.QuickhackCount();
        audit.isDeckEquipped = ItemID.IsValid(audit.plannedDeck);
        if audit.hasQuickhacks { BuildPresetManager.PreviewPrograms(player, preset, audit, invItems); }

        audit.isPointsMet = audit.missingAttr == 0 && audit.missingPerks == 0 && audit.missingRelic == 0;
        audit.blocked = !audit.isPointsMet || audit.missingCapacity > 0 || audit.isRelicTreeLocked;
        audit.isFullyMet = !audit.blocked && audit.missingCyberwareCount == 0 && audit.missingSlotsCount == 0
            && audit.missingWeaponsCount == 0 && audit.missingQuickhacksCount == 0 && audit.substitutions == 0
            && (!audit.hasQuickhacks || audit.isDeckEquipped);

        return audit;
    }

    // ------------------------------------------------------------------------
    // THE ADDER: Auto-grants missing points, capacity, unlocks Relic tree, and spawns missing items
    // ------------------------------------------------------------------------
    public static func ExecuteAdder(player: ref<PlayerPuppet>, preset: ref<BuildPreset>, audit: ref<BuildPresetAudit>) {
        if !IsDefined(player) || !IsDefined(preset) || !IsDefined(audit) {
            return;
        }

        let devData: ref<PlayerDevelopmentData> = PlayerDevelopmentSystem.GetData(player);
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(player.GetGame());
        let eqData: ref<EquipmentSystemPlayerData> = EquipmentSystem.GetData(player);

        // 1. Auto-grant missing Attribute Points
        if audit.missingAttr > 0 {
            let curUnspentAttr: Int32 = devData.GetDevPoints(gamedataDevelopmentPointType.Attribute);
            if curUnspentAttr < 0 { curUnspentAttr = 0; }
            let aIndex: Int32 = devData.GetDevPointsIndex(gamedataDevelopmentPointType.Attribute);
            let curSpentAttr: Int32 = (aIndex >= 0) ? devData.m_devPoints[aIndex].spent : 0;
            if curSpentAttr < 0 { curSpentAttr = 0; }
            devData.SetDevPointsExact(gamedataDevelopmentPointType.Attribute, curUnspentAttr + audit.missingAttr, curSpentAttr);
        }

        // 2. Auto-grant missing Primary Perk Points
        if audit.missingPerks > 0 {
            let curUnspentPerks: Int32 = devData.GetDevPoints(gamedataDevelopmentPointType.Primary);
            if curUnspentPerks < 0 { curUnspentPerks = 0; }
            let pIndex: Int32 = devData.GetDevPointsIndex(gamedataDevelopmentPointType.Primary);
            let curSpentPerks: Int32 = (pIndex >= 0) ? devData.m_devPoints[pIndex].spent : 0;
            if curSpentPerks < 0 { curSpentPerks = 0; }
            devData.SetDevPointsExact(gamedataDevelopmentPointType.Primary, curUnspentPerks + audit.missingPerks, curSpentPerks);
        }

        // 3. Unlock Relic tree if locked and auto-grant missing Relic points
        if audit.isRelicTreeLocked {
            let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(player.GetGame());
            if IsDefined(qs) {
                qs.SetFactStr("ep1_tree_unlocked", 1);
            }
        }
        if audit.missingRelic > 0 {
            let eIndex: Int32 = devData.GetDevPointsIndex(gamedataDevelopmentPointType.Espionage);
            let curUnspentRelic: Int32 = (eIndex >= 0) ? devData.m_devPoints[eIndex].unspent : 0;
            let curSpentRelic: Int32 = (eIndex >= 0) ? devData.m_devPoints[eIndex].spent : 0;
            if curUnspentRelic < 0 { curUnspentRelic = 0; }
            if curSpentRelic < 0 { curSpentRelic = 0; }
            devData.SetDevPointsExact(gamedataDevelopmentPointType.Espionage, curUnspentRelic + audit.missingRelic, curSpentRelic);
        }

        // 4. Auto-spawn exact-tier missing Cyberware items into player inventory
        for cw in preset.cyberware {
            let tdbid: TweakDBID = cw.RecordID();
            if TDBID.IsValid(tdbid) && IsDefined(TweakDBInterface.GetItemRecord(tdbid))
                && cw.slotIndex < BuildPresetManager.GetMaxSlotsForArea(eqData, cw.area)
                && !IsDefined(ts.GetItemDataByTDBID(player, tdbid)) {
                ts.GiveItemByTDBID(player, tdbid, 1);
            }
        }

        // 5. Auto-spawn missing Weapons into player inventory
        let invItems: array<wref<gameItemData>>;
        ts.GetItemList(player, invItems);
        if preset.HasWeapons() {
            for w in preset.weapons {
                let resolvedW: ItemID = BuildPresetManager.ResolveBestWeapon(player, w.itemID, invItems);
                if !ts.HasItem(player, resolvedW) && !eqData.IsEquipped(resolvedW) {
                    ts.GiveItemByTDBID(player, ItemID.GetTDBID(w.itemID), 1);
                }
            }
        }

        // 6. Auto-spawn exact-tier missing Quickhacks into player inventory
        if preset.HasQuickhacks() {
            for qh in preset.quickhacks {
                if TDBID.IsValid(qh) && IsDefined(TweakDBInterface.GetItemRecord(qh)) && !IsDefined(ts.GetItemDataByTDBID(player, qh)) {
                    ts.GiveItemByTDBID(player, qh, 1);
                }
            }
        }

        // 7. Auto-spawn missing Quickslots (consumables / gadgets) into player inventory
        if preset.HasQuickslots() {
            for pq in preset.quickslots {
                let resolvedQ: ItemID = BuildPresetManager.ResolveBestWeapon(player, pq.itemID, invItems);
                if !ts.HasItem(player, resolvedQ) && !eqData.IsEquipped(resolvedQ) {
                    ts.GiveItemByTDBID(player, ItemID.GetTDBID(pq.itemID), 1);
                }
            }
        }
    }

    // ------------------------------------------------------------------------
    // RESTORE: Deterministic Clean-Sheet Injection
    // Returns:
    //  1 = Success (Full load: attributes, perks, all cyberware)
    //  2 = Partial success (perks or equipment skipped)
    //  3 = Partial success (quickhack layout incomplete)
    // -4 = Failed: Insufficient cyberware capacity
    // -1 = Failed: Insufficient Attribute Points
    // -2 = Failed: Insufficient Perk Points
    // -3 = Failed: Insufficient Relic Points
    //  0 = Failed: Invalid arguments
    // ------------------------------------------------------------------------
    public static func LoadPreset(player: ref<PlayerPuppet>, preset: ref<BuildPreset>) -> Int32 {
        return BuildPresetManager.LoadPreset(player, preset, false, null);
    }

    public static func LoadPreset(player: ref<PlayerPuppet>, preset: ref<BuildPreset>, forceLoad: Bool) -> Int32 {
        return BuildPresetManager.LoadPreset(player, preset, forceLoad, null);
    }

    public static func LoadPreset(player: ref<PlayerPuppet>, preset: ref<BuildPreset>, forceLoad: Bool, opt preAudit: ref<BuildPresetAudit>) -> Int32 {
        if !IsDefined(player) || !IsDefined(preset) {
            return 0;
        }

        // Recheck inventory and point pools at confirmation, even if the UI has an older audit.
        let audit: ref<BuildPresetAudit> = BuildPresetManager.AuditPreset(player, preset);

        if forceLoad {
            // Force Load ("The Adder"): auto-grant all missing points, capacity, and items
            BuildPresetManager.ExecuteAdder(player, preset, audit);
        } else {
            // Standard Load: must satisfy RPG progression rules
            let valResult: Int32 = BuildPresetManager.ValidatePreset(player, preset);
            if audit.missingCapacity > 0 { return -4; }
            if audit.isRelicTreeLocked { return -3; }
            if valResult != 1 {
                return valResult;
            }
        }

        let statsSys: ref<StatsSystem> = GameInstance.GetStatsSystem(player.GetGame());
        let devData: ref<PlayerDevelopmentData> = PlayerDevelopmentSystem.GetData(player);
        let eqData: ref<EquipmentSystemPlayerData> = EquipmentSystem.GetData(player);
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(player.GetGame());
        let pId: StatsObjectID = Cast<StatsObjectID>(player.GetEntityID());

        // ====================================================================
        // CALCULATE TOTAL POOLS (BEFORE ANY MUTATIONS)
        // ====================================================================
        let totalAttributePool: Int32 = BuildPresetManager.CalculateAttributePool(player, devData);
        let totalPerkPool: Int32 = BuildPresetManager.CalculatePerkPool(player, statsSys, devData);
        let totalRelicPool: Int32 = BuildPresetManager.CalculateRelicPool(player, devData);
        let manageRelic: Bool = ArraySize(preset.relicPerks) > 0;

        // ====================================================================
        // PHASE 4A: UNEQUIP CLEARED & REPLACED CYBERWARE FIRST
        // Unequip before selling perks (e.g. Edgerunner) and before equipping new chrome
        // so Cyberware Capacity never transiently overflows.
        // ====================================================================
        let invItems: array<wref<gameItemData>>;
        ts.GetItemList(player, invItems);
        let cwAreas: array<gamedataEquipmentArea> = BuildPresetManager.GetCyberwareAreas();
        for area in cwAreas {
            let slotCount: Int32 = BuildPresetManager.GetMaxSlotsForArea(eqData, area);
            let s: Int32 = 0;
            while s < slotCount {
                let currentItem: ItemID = eqData.GetItemInEquipSlot(area, s);
                let slot = preset.GetCyberwareSlot(area, s);
                let targetItem: ItemID = IsDefined(slot) ? slot.ResolveID() : ItemID.None();
                let shouldUnequip: Bool = false;

                if !ItemID.IsValid(targetItem) {
                    shouldUnequip = !IsDefined(slot) && ItemID.IsValid(currentItem);
                } else {
                    let sameItem: Bool = BuildPresetManager.MatchesEquipped(player, currentItem, targetItem, forceLoad);
                    if !sameItem && ItemID.IsValid(currentItem) {
                        let candidateID: ItemID = BuildPresetManager.ResolveBestCyberware(player, targetItem, invItems);
                        shouldUnequip = ItemID.IsValid(candidateID) && ts.HasItem(player, candidateID);
                    }
                }

                if shouldUnequip {
                    let unequipReq = new UninstallCyberwareRequest();
                    unequipReq.owner = player;
                    unequipReq.areaType = area;
                    unequipReq.slotIndex = s;
                    unequipReq.force = true;
                    eqData.OnUninstallCyberwareRequest(unequipReq);
                }
                s += 1;
            }
        }

        // ====================================================================
        // PHASE 1: ATTRIBUTES (Set attributes first so perk trees can be unlocked)
        // ====================================================================
        devData.SetAttribute(gamedataStatType.Strength, Cast<Float>(preset.body));
        devData.SetAttribute(gamedataStatType.Reflexes, Cast<Float>(preset.reflexes));
        devData.SetAttribute(gamedataStatType.TechnicalAbility, Cast<Float>(preset.technicalAbility));
        devData.SetAttribute(gamedataStatType.Intelligence, Cast<Float>(preset.intelligence));
        devData.SetAttribute(gamedataStatType.Cool, Cast<Float>(preset.cool));

        // Deterministically assign exact attribute points
        let neededAttr: Int32 = preset.GetTotalRequiredAttributePoints();
        let remainingAttr: Int32 = totalAttributePool - neededAttr;
        if remainingAttr < 0 { remainingAttr = 0; }
        devData.SetDevPointsExact(gamedataDevelopmentPointType.Attribute, remainingAttr, neededAttr);

        // ====================================================================
        // PHASE 2: PRIMARY PERKS (Differential update - never sell what stays bought!)
        // ====================================================================
        let curBoughtPerks: array<SNewPerk> = devData.GetAllBoughtPerks();

        // Pass A: Sell excess primary perks that are not in the preset or exceed target level
        BuildPresetManager.SellExcessPerks(devData, curBoughtPerks, preset, false);

        // Pass B: Buy needed primary perks up to target level (Multi-pass loop to resolve prerequisites)
        let pass: Int32 = 0;
        while pass < 2 {
            for presetPerk in preset.perks {
                let curLvl: Int32 = devData.GetBoughtPerkLevel(presetPerk.type);
                if curLvl < presetPerk.currLevel {
                    devData.UnlockNewPerk(presetPerk.type);
                    let b: Int32 = curLvl;
                    while b < presetPerk.currLevel {
                        devData.BuyNewPerk(presetPerk.type, true);
                        b += 1;
                    }
                }
            }
            pass += 1;
        }

        // Deterministically assign exact perk points
        let neededPerks: Int32 = BuildPresetManager.PrimarySpent(devData);
        let partialPerks: Bool = neededPerks != preset.GetTotalRequiredPerkPoints();
        for requested in preset.perks {
            if devData.GetBoughtPerkLevel(requested.type) != requested.currLevel { partialPerks = true; }
        }
        let remainingPerks: Int32 = totalPerkPool - neededPerks;
        if remainingPerks < 0 { remainingPerks = 0; }
        devData.SetDevPointsExact(gamedataDevelopmentPointType.Primary, remainingPerks, neededPerks);

        // ====================================================================
        // PHASE 3: RELIC (ESPIONAGE) PERKS
        // ====================================================================
        if manageRelic {
            // Pass A: Sell excess Relic perks
            BuildPresetManager.SellExcessPerks(devData, curBoughtPerks, preset, true);

            // Pass B: Buy Milestone Relic perks first (Jailbreak, Emergency Cloaking, Vulnerability Analytics)
            for relicEntry in preset.relicPerks {
                if BuildPresetManager.IsRelicMilestone(relicEntry.type) {
                    let curLvl: Int32 = devData.GetBoughtPerkLevel(relicEntry.type);
                    if curLvl < relicEntry.currLevel {
                        devData.UnlockNewPerk(relicEntry.type);
                        devData.BuyNewPerk(relicEntry.type, true);
                    }
                }
            }

            // Pass C: Buy Modifier / Upgrade Relic perks second
            for relicEntry in preset.relicPerks {
                if !BuildPresetManager.IsRelicMilestone(relicEntry.type) {
                    let curLvl: Int32 = devData.GetBoughtPerkLevel(relicEntry.type);
                    if curLvl < relicEntry.currLevel {
                        devData.UnlockNewPerk(relicEntry.type);
                        devData.BuyNewPerk(relicEntry.type, true);
                    }
                }
            }

            // Deterministically assign exact Relic points
            let neededRelic: Int32 = devData.GetTotalSpentRelicPoints();
            if neededRelic != preset.GetTotalRequiredRelicPoints() { partialPerks = true; }
            for requested in preset.relicPerks {
                if devData.GetBoughtPerkLevel(requested.type) != requested.currLevel { partialPerks = true; }
            }
            let remainingRelic: Int32 = totalRelicPool - neededRelic;
            if remainingRelic < 0 { remainingRelic = 0; }
            devData.SetDevPointsExact(gamedataDevelopmentPointType.Espionage, remainingRelic, neededRelic);
        } else if totalRelicPool > 0 {
            // Preset did not manage relic perks (e.g. legacy/older preset).
            // Do NOT touch existing relic perks. Self-heal unspent/spent points so they are never zeroed!
            let activeRelicSpent: Int32 = devData.GetTotalSpentRelicPoints();
            let activeRelicUnspent: Int32 = totalRelicPool - activeRelicSpent;
            if activeRelicUnspent < 0 { activeRelicUnspent = 0; }
            devData.SetDevPointsExact(gamedataDevelopmentPointType.Espionage, activeRelicUnspent, activeRelicSpent);
        }

        // ====================================================================
        // Allow the planned loadout temporarily. Only commit the cost of installed gear.
        let provisional: ref<gameConstantStatModifierData>;
        let missingCWCount: Int32 = audit.missingSlotsCount;
        let ceiling: Int32 = 0;
        if forceLoad {
            let required: Int32 = BuildPresetManager.LoadoutCapacity(player, preset, true);
            ceiling = Cast<Int32>(statsSys.GetStatValue(pId, gamedataStatType.Humanity));
            if devData.GetBoughtPerkLevel(gamedataNewPerkType.Tech_Master_Perk_3) > 0 {
                ceiling += 50;
            }
            if required > ceiling {
                provisional = new gameConstantStatModifierData();
                provisional.modifierType = gameStatModifierType.Additive;
                provisional.statType = gamedataStatType.Humanity;
                provisional.value = Cast<Float>(required - ceiling);
                if !statsSys.AddModifier(pId, provisional) {
                    provisional = null;
                    missingCWCount += 1;
                }
            }
        }

        // PHASE 4B: EQUIP TARGET CYBERWARE (leave matching items untouched)
        // ====================================================================
        ArrayClear(invItems);
        ts.GetItemList(player, invItems);
        for area in cwAreas {
            let slotCount: Int32 = BuildPresetManager.GetMaxSlotsForArea(eqData, area);
            let s: Int32 = 0;
            while s < slotCount {
                let currentItem: ItemID = eqData.GetItemInEquipSlot(area, s);
                let slot = preset.GetCyberwareSlot(area, s);
                let targetItem: ItemID = IsDefined(slot) ? slot.ResolveID() : ItemID.None();

                let sameItem: Bool = BuildPresetManager.MatchesEquipped(player, currentItem, targetItem, forceLoad);
                if IsDefined(slot) && !ItemID.IsValid(targetItem) {
                    missingCWCount += 1;
                } else if ItemID.IsValid(targetItem) && !sameItem {
                    let realTargetID: ItemID = BuildPresetManager.ResolveBestCyberware(player, targetItem, invItems);
                    if ItemID.IsValid(realTargetID) && ts.HasItem(player, realTargetID) {
                        let equipReq = new EquipRequest();
                        equipReq.addToInventory = false;
                        equipReq.itemID = realTargetID;
                        equipReq.owner = player;
                        equipReq.slotIndex = s;
                        eqData.OnEquipRequest(equipReq);

                        // Direct equip fallback if not yet equipped
                        if !eqData.IsEquipped(realTargetID) && !eqData.IsSideUpgradeEquipped(realTargetID) {
                            eqData.EquipItem(realTargetID, s, true, false);
                        }

                        // shortcut: direct slot fallback gated to forceLoad or Cyberware-EX extra slots when capacity fits (prereqs refresh next frame)
                        if !eqData.IsEquipped(realTargetID) && !eqData.IsSideUpgradeEquipped(realTargetID) {
                            if forceLoad || (s >= BuildPreset.GetVanillaMaxSlots(area) && audit.missingCapacity == 0) {
                                let areaIdx: Int32 = eqData.GetEquipAreaIndex(area);
                                if areaIdx >= 0 {
                                    if s >= ArraySize(eqData.m_equipment.equipAreas[areaIdx].equipSlots) {
                                        ArrayResize(eqData.m_equipment.equipAreas[areaIdx].equipSlots, s + 1);
                                    }
                                    eqData.m_equipment.equipAreas[areaIdx].equipSlots[s].itemID = realTargetID;
                                }
                            } else {
                                missingCWCount += 1;
                            }
                        }
                    } else {
                        missingCWCount += 1;
                    }
                }
                s += 1;
            }
        }

        // ====================================================================
        if IsDefined(provisional) {
            let deficit: Int32 = BuildPresetManager.LoadoutCapacity(player, null, false) - ceiling;
            if !statsSys.RemoveModifier(pId, provisional) {
                missingCWCount += 1;
            } else if deficit > 0 {
                let permanent: ref<gameConstantStatModifierData> = new gameConstantStatModifierData();
                permanent.modifierType = gameStatModifierType.Additive;
                permanent.statType = gamedataStatType.Humanity;
                permanent.value = MinF(provisional.value, Cast<Float>(deficit));
                if !statsSys.AddSavedModifier(pId, permanent) { missingCWCount += 1; }
            }
        }

        // PHASE 5: A missing deck or rejected installation must not report success.
        let missingQHCount: Int32 = 0;
        if preset.HasQuickhacks() {
            let activeOS: ItemID = BuildPresetManager.GetEquippedCyberdeck(eqData, ts, player);
            if !ItemID.IsValid(activeOS) {
                missingQHCount = 1;
            } else {
                let slots: array<TweakDBID> = BuildPresetManager.GetCyberdeckProgramSlots();
                let available: array<TweakDBID>;
                ts.GetAvailableSlotsOnItem(player, activeOS, available);
                let q: Int32 = 0;
                for wanted in preset.quickhacks {
                    q += 1;
                    if q > ArraySize(slots) || !BuildPresetManager.RestoreProgram(player, activeOS, slots[q - 1], wanted, available, invItems) {
                        missingQHCount += 1;
                    }
                }
                // Installing another tier of a spell can remove a previously installed program.
                let deck: ref<gameItemData> = ts.GetItemData(player, activeOS);
                q = 0;
                while missingQHCount == 0 && q < ArraySize(preset.quickhacks) {
                    let expected: TweakDBID = preset.quickhacks[q];
                    if !IsDefined(deck) || NotEquals(deck.HasPartInSlot(slots[q]), TDBID.IsValid(expected)) {
                        missingQHCount += 1;
                    } else if TDBID.IsValid(expected) {
                        let part: InnerItemData;
                        deck.GetItemPart(part, slots[q]);
                        let actual: TweakDBID = ItemID.GetTDBID(InnerItemData.GetItemID(part));
                        if actual != expected && (!IsNameValid(BuildPresetManager.GetQuickhackShardType(expected))
                            || NotEquals(BuildPresetManager.GetQuickhackShardType(actual), BuildPresetManager.GetQuickhackShardType(expected))) {
                            missingQHCount += 1;
                        }
                    }
                    q += 1;
                }
            }
        }

        // ====================================================================
        // PHASE 6: WEAPONS & QUICKSLOTS (Non-destructive: keep current if not owned)
        // ====================================================================
        let missingWCount: Int32 = 0;
        if preset.HasWeapons() {
            let maxWeaponSlots: Int32 = BuildPresetManager.GetMaxSlotsForArea(eqData, gamedataEquipmentArea.Weapon);
            for pw in preset.weapons {
                let resolvedW: ItemID = BuildPresetManager.ResolveBestWeapon(player, pw.itemID, invItems);
                let currentWeapon: ItemID = pw.slotIndex >= 0 && pw.slotIndex < maxWeaponSlots
                    ? eqData.GetItemInEquipSlot(gamedataEquipmentArea.Weapon, pw.slotIndex) : ItemID.None();
                let keepEquippedW: Bool = (!ItemID.IsValid(resolvedW) || !ts.HasItem(player, resolvedW))
                    && ItemID.IsValid(currentWeapon) && ItemID.GetTDBID(currentWeapon) == ItemID.GetTDBID(pw.itemID);

                if keepEquippedW {
                    resolvedW = currentWeapon;
                } else if !ItemID.IsValid(resolvedW) && forceLoad {
                    let wTDBID: TweakDBID = ItemID.GetTDBID(pw.itemID);
                    ts.GiveItemByTDBID(player, wTDBID, 1);
                    resolvedW = ItemID.FromTDBID(wTDBID);
                }

                if pw.slotIndex >= 0 && pw.slotIndex < maxWeaponSlots && ItemID.IsValid(resolvedW) && (keepEquippedW || ts.HasItem(player, resolvedW)) {
                    if !(currentWeapon == resolvedW) {
                        let equipReq: ref<EquipRequest> = new EquipRequest();
                        equipReq.addToInventory = false;
                        equipReq.itemID = resolvedW;
                        equipReq.owner = player;
                        equipReq.slotIndex = pw.slotIndex;
                        eqData.OnEquipRequest(equipReq);

                        if !eqData.IsEquipped(resolvedW) {
                            eqData.EquipItem(resolvedW, pw.slotIndex, true, false);
                        }
                    }
                } else {
                    // Weapon not owned in inventory: DO NOTHING! Keep currently equipped gun!
                    missingWCount += 1;
                }
            }
        }

        if preset.HasQuickslots() {
            for pq in preset.quickslots {
                let qArea: gamedataEquipmentArea = (pq.slotType == 0) ? gamedataEquipmentArea.Consumable : gamedataEquipmentArea.QuickSlot;
                let hasQSlot: Bool = BuildPresetManager.GetMaxSlotsForArea(eqData, qArea) > 0;
                let curQ: ItemID = hasQSlot ? eqData.GetItemInEquipSlot(qArea, 0) : ItemID.None();
                let resolvedQ: ItemID = BuildPresetManager.ResolveBestWeapon(player, pq.itemID, invItems);
                let keepEquippedQ: Bool = (!ItemID.IsValid(resolvedQ) || !ts.HasItem(player, resolvedQ))
                    && ItemID.IsValid(curQ) && ItemID.GetTDBID(curQ) == ItemID.GetTDBID(pq.itemID);

                if keepEquippedQ {
                    resolvedQ = curQ;
                } else if !ItemID.IsValid(resolvedQ) && forceLoad {
                    let qTDBID: TweakDBID = ItemID.GetTDBID(pq.itemID);
                    ts.GiveItemByTDBID(player, qTDBID, 1);
                    resolvedQ = ItemID.FromTDBID(qTDBID);
                }

                if hasQSlot && ItemID.IsValid(resolvedQ) && (keepEquippedQ || ts.HasItem(player, resolvedQ)) {
                    if !(curQ == resolvedQ) {
                        eqData.EquipItem(resolvedQ, 0, true, false);
                    }
                } else {
                    missingWCount += 1;
                }
            }
        }

        // Feedback & Confirmation
        GameObject.PlaySoundEvent(player, n"ui_menu_item_select");
        if missingQHCount > 0 {
            player.SetWarningMessage("Partial load: check your cyberdeck. Quickhack layout incomplete.", SimpleMessageType.Neutral);
            return 3;
        }
        if partialPerks || missingCWCount > 0 || missingWCount > 0 {
            player.SetWarningMessage("Build Preset loaded! (Some perks or equipment skipped)", SimpleMessageType.Neutral);
            return 2;
        }

        player.SetWarningMessage("Build Preset '" + preset.GetPresetName() + "' loaded successfully!", SimpleMessageType.Neutral);
        return 1;
    }
}
