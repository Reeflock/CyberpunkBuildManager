// ============================================================================
// Cyberpunk Build Manager - Preset Storage System (ScriptableSystem)
// Language: Redscript (.reds)
// Path: r6\scripts\CyberpunkBuildManager\Storage\BuildPresetStorage.reds
// ============================================================================

module CyberpunkBuildManager.Storage

import CyberpunkBuildManager.Core.*

public class BuildPresetSystem extends ScriptableSystem {
    // Local presets saved directly inside the player's character save file (.dat)
    private persistent let m_presets: array<ref<BuildPreset>>;

    // Global presets loaded from / saved to external disk via CET companion bridge
    private let m_globalPresets: array<ref<BuildPreset>>;
    private let m_isCETAvailable: Bool;

    public final static func GetInstance(game: GameInstance) -> ref<BuildPresetSystem> {
        let system: ref<BuildPresetSystem> = GameInstance.GetScriptableSystemsContainer(game).Get(n"CyberpunkBuildManager.Storage.BuildPresetSystem") as BuildPresetSystem;
        return system;
    }

    public final static func GetMaxLocalPresets() -> Int32 {
        return 20;
    }

    public final static func GetMaxGlobalPresets() -> Int32 {
        return 50;
    }

    public func CanAddPreset() -> Bool {
        return ArraySize(this.m_presets) < BuildPresetSystem.GetMaxLocalPresets();
    }

    public func CanAddGlobalPreset() -> Bool {
        return this.m_isCETAvailable && ArraySize(this.m_globalPresets) < BuildPresetSystem.GetMaxGlobalPresets();
    }

    public static func Trim(str: String) -> String {
        let s: String = str;
        while StrLen(s) > 0 && (Equals(StrLeft(s, 1), " ") || Equals(StrLeft(s, 1), "\t")) {
            s = StrRight(s, StrLen(s) - 1);
        }
        while StrLen(s) > 0 && (Equals(StrRight(s, 1), " ") || Equals(StrRight(s, 1), "\t")) {
            s = StrLeft(s, StrLen(s) - 1);
        }
        return s;
    }

    // Checks if a preset name already exists within the specified scope (case-insensitive check)
    public func HasPresetWithName(name: String, isGlobal: Bool) -> Bool {
        return this.HasPresetWithName(name, isGlobal, -1);
    }

    public func HasPresetWithName(name: String, isGlobal: Bool, excludeIndex: Int32) -> Bool {
        let presets: array<ref<BuildPreset>> = isGlobal ? this.m_globalPresets : this.m_presets;
        let targetLower: String = StrLower(BuildPresetSystem.Trim(name));
        let i: Int32 = 0;
        while i < ArraySize(presets) {
            if excludeIndex < 0 || i != excludeIndex {
                if Equals(StrLower(BuildPresetSystem.Trim(presets[i].GetPresetName())), targetLower) {
                    return true;
                }
            }
            i += 1;
        }
        return false;
    }

    // Generates a collision-free unique name using auto-incrementing suffixes: "Name (1)", "Name (2)", etc.
    public func GetUniquePresetName(baseName: String, isGlobal: Bool) -> String {
        return this.GetUniquePresetName(baseName, isGlobal, -1);
    }

    public func GetUniquePresetName(baseName: String, isGlobal: Bool, excludeIndex: Int32) -> String {
        let cleanName: String = BuildPresetSystem.Trim(baseName);
        if StrLen(cleanName) == 0 {
            cleanName = "Build";
        }
        if !this.HasPresetWithName(cleanName, isGlobal, excludeIndex) {
            return cleanName;
        }

        // Auto-disambiguate with numbering
        // shortcut: capped at 100 collision retries, upgrade to hash or timestamp suffix if users exceed 100 duplicates
        let counter: Int32 = 1;
        let candidate: String = cleanName + " (" + ToString(counter) + ")";
        while this.HasPresetWithName(candidate, isGlobal, excludeIndex) && counter < 100 {
            counter += 1;
            candidate = cleanName + " (" + ToString(counter) + ")";
        }
        return candidate;
    }

    // ------------------------------------------------------------------------
    // LOCAL PRESETS (This Character Save)
    // ------------------------------------------------------------------------
    // Assign descending ranks to legacy rows so their existing order survives migration.
    private func NextOrder(globalView: Bool) -> Int32 {
        let rows: array<ref<BuildPreset>> = globalView ? this.m_globalPresets : this.m_presets;
        let highest: Int32 = ArraySize(rows);
        let i: Int32 = 0;
        for row in rows {
            if row.libraryId <= 0 {
                row.libraryId = ArraySize(rows) - i;
                row.createdOrder = row.libraryId;
                row.updatedOrder = row.libraryId;
            }
            highest = Max(highest, Max(row.libraryId, Max(row.createdOrder, row.updatedOrder)));
            i += 1;
        }
        return highest + 1;
    }

    private func InitializeRecord(row: ref<BuildPreset>, globalView: Bool) {
        row.libraryId = this.NextOrder(globalView);
        row.createdOrder = row.libraryId;
        row.updatedOrder = row.libraryId;
        row.pinned = false;
    }

    public func ReplaceBuild(index: Int32, globalView: Bool, original: ref<BuildPreset>, replacement: ref<BuildPreset>) -> Bool {
        let rows: array<ref<BuildPreset>> = globalView ? this.GetGlobalPresets() : this.GetPresets();
        if !IsDefined(replacement) || !IsDefined(original) || index < 0 || index >= ArraySize(rows) || NotEquals(rows[index], original) { return false; }
        replacement.name = original.name;
        replacement.libraryId = original.libraryId;
        replacement.createdOrder = original.createdOrder;
        replacement.updatedOrder = this.NextOrder(globalView);
        replacement.pinned = original.pinned;
        if globalView {
            if !this.m_isCETAvailable { return false; }
            this.m_globalPresets[index] = replacement;
            this.OnGlobalPresetsChanged();
            if !this.m_isCETAvailable {
                this.m_globalPresets[index] = original;
                return false;
            }
        } else {
            this.m_presets[index] = replacement;
        }
        return true;
    }

    public func TogglePin(index: Int32, globalView: Bool) -> Bool {
        let rows: array<ref<BuildPreset>> = globalView ? this.GetGlobalPresets() : this.GetPresets();
        if index < 0 || index >= ArraySize(rows) || (globalView && !this.m_isCETAvailable) { return false; }
        let row: ref<BuildPreset> = rows[index];
        row.pinned = !row.pinned;
        if globalView {
            this.OnGlobalPresetsChanged();
            if !this.m_isCETAvailable { row.pinned = !row.pinned; return false; }
        }
        return true;
    }

    public func GetPresets() -> array<ref<BuildPreset>> {
        this.NextOrder(false);
        return this.m_presets;
    }

    public func AddPreset(preset: ref<BuildPreset>) -> Bool {
        if IsDefined(preset) && this.CanAddPreset() {
            this.InitializeRecord(preset, false);
            ArrayPush(this.m_presets, preset);
            return true;
        }
        return false;
    }

    public func DeletePreset(index: Int32) {
        if index >= 0 && index < ArraySize(this.m_presets) {
            ArrayErase(this.m_presets, index);
        }
    }

    public func RenamePreset(index: Int32, newName: String) -> Bool {
        if index >= 0 && index < ArraySize(this.m_presets) {
            if this.HasPresetWithName(newName, false, index) {
                return false;
            }
            this.m_presets[index].updatedOrder = this.NextOrder(false);
            this.m_presets[index].SetPresetName(newName);
            return true;
        }
        return false;
    }

    public func ClearAll() {
        ArrayClear(this.m_presets);
    }

    public func GetCount() -> Int32 {
        return ArraySize(this.m_presets);
    }

    // ------------------------------------------------------------------------
    // GLOBAL PRESETS (Cross-Save / External Disk)
    // ------------------------------------------------------------------------
    public func DisableGlobalWrites() {
        this.m_isCETAvailable = false;
    }

    public func IsCETAvailable() -> Bool {
        return this.m_isCETAvailable;
    }

    public func GetGlobalPresets() -> array<ref<BuildPreset>> {
        this.NextOrder(true);
        return this.m_globalPresets;
    }

    public func GetGlobalCount() -> Int32 {
        return ArraySize(this.m_globalPresets);
    }

    public func AddGlobalPreset(preset: ref<BuildPreset>) -> Bool {
        if IsDefined(preset) && this.CanAddGlobalPreset() {
            this.InitializeRecord(preset, true);
            ArrayPush(this.m_globalPresets, preset);
            this.OnGlobalPresetsChanged();
            if !this.m_isCETAvailable { ArrayPop(this.m_globalPresets); return false; }
            return true;
        }
        return false;
    }

    public func DeleteGlobalPreset(index: Int32) {
        if !this.m_isCETAvailable { return; }
        if index >= 0 && index < ArraySize(this.m_globalPresets) {
            let previous: array<ref<BuildPreset>> = this.m_globalPresets;
            ArrayErase(this.m_globalPresets, index);
            this.OnGlobalPresetsChanged();
            if !this.m_isCETAvailable { this.m_globalPresets = previous; }
        }
    }

    public func RenameGlobalPreset(index: Int32, newName: String) -> Bool {
        if !this.m_isCETAvailable { return false; }
        if index >= 0 && index < ArraySize(this.m_globalPresets) {
            if this.HasPresetWithName(newName, true, index) {
                return false;
            }
            let oldName: CName = this.m_globalPresets[index].name;
            let oldOrder: Int32 = this.m_globalPresets[index].updatedOrder;
            this.m_globalPresets[index].updatedOrder = this.NextOrder(true);
            this.m_globalPresets[index].SetPresetName(newName);
            this.OnGlobalPresetsChanged();
            if !this.m_isCETAvailable {
                this.m_globalPresets[index].name = oldName;
                this.m_globalPresets[index].updatedOrder = oldOrder;
                return false;
            }
            return true;
        }
        return false;
    }

    public func ClearGlobalPresets() {
        if !this.m_isCETAvailable { return; }
        let previous: array<ref<BuildPreset>> = this.m_globalPresets;
        ArrayClear(this.m_globalPresets);
        this.OnGlobalPresetsChanged();
        if !this.m_isCETAvailable { this.m_globalPresets = previous; }
    }

    // Copies a local preset into global storage
    public func ExportPresetToGlobal(index: Int32) -> Bool {
        if !this.CanAddGlobalPreset() {
            return false;
        }
        if index >= 0 && index < ArraySize(this.m_presets) {
            let copy: ref<BuildPreset> = this.m_presets[index].Clone();
            let uniqueName: String = this.GetUniquePresetName(copy.GetPresetName(), true);
            copy.SetPresetName(uniqueName);
            return this.AddGlobalPreset(copy);
        }
        return false;
    }

    // Copies a global preset into this character's local save
    public func CopyGlobalPresetToLocal(index: Int32) -> Bool {
        if !this.CanAddPreset() {
            return false;
        }
        if index >= 0 && index < ArraySize(this.m_globalPresets) {
            let copy: ref<BuildPreset> = this.m_globalPresets[index].Clone();
            let uniqueName: String = this.GetUniquePresetName(copy.GetPresetName(), false);
            copy.SetPresetName(uniqueName);
            return this.AddPreset(copy);
        }
        return false;
    }

    // Invoked whenever global presets are modified; CET observes this to write to disk
    public func OnGlobalPresetsChanged() {
        // Handled via CET Observe() in init.lua
    }

    // Returns a single serialized global preset by index
    public func GetSerializedGlobalPreset(index: Int32) -> String {
        if index >= 0 && index < ArraySize(this.m_globalPresets) {
            return this.m_globalPresets[index].SerializeToString();
        }
        return "";
    }

    // Used by CET on startup/session start to inject presets from disk
    public func LoadSerializedGlobalPresets(serializedList: array<String>) -> Bool {
        let loaded: array<ref<BuildPreset>>;
        this.m_isCETAvailable = false;
        if ArraySize(serializedList) > BuildPresetSystem.GetMaxGlobalPresets() {
            return false;
        }
        for raw in serializedList {
            let p: ref<BuildPreset> = BuildPreset.DeserializeFromString(raw);
            if !IsDefined(p) {
                return false;
            }
            ArrayPush(loaded, p);
        }
        this.m_globalPresets = loaded;
        this.NextOrder(true);
        this.m_isCETAvailable = true;
        return true;
    }
}
