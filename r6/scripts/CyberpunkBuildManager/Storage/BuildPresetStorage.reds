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
        return ArraySize(this.m_globalPresets) < BuildPresetSystem.GetMaxGlobalPresets();
    }

    private func Trim(str: String) -> String {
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
        let targetLower: String = StrLower(this.Trim(name));
        let i: Int32 = 0;
        while i < ArraySize(presets) {
            if excludeIndex < 0 || i != excludeIndex {
                if Equals(StrLower(this.Trim(presets[i].GetPresetName())), targetLower) {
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
        let cleanName: String = this.Trim(baseName);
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
    public func GetPresets() -> array<ref<BuildPreset>> {
        return this.m_presets;
    }

    public func AddPreset(preset: ref<BuildPreset>) -> Bool {
        if IsDefined(preset) && this.CanAddPreset() {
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
    public func IsCETAvailable() -> Bool {
        return this.m_isCETAvailable;
    }

    public func SetCETAvailable(available: Bool) {
        this.m_isCETAvailable = available;
    }

    public func GetGlobalPresets() -> array<ref<BuildPreset>> {
        return this.m_globalPresets;
    }

    public func GetGlobalCount() -> Int32 {
        return ArraySize(this.m_globalPresets);
    }

    public func AddGlobalPreset(preset: ref<BuildPreset>) -> Bool {
        if IsDefined(preset) && this.CanAddGlobalPreset() {
            ArrayPush(this.m_globalPresets, preset);
            this.OnGlobalPresetsChanged();
            return true;
        }
        return false;
    }

    public func DeleteGlobalPreset(index: Int32) {
        if index >= 0 && index < ArraySize(this.m_globalPresets) {
            ArrayErase(this.m_globalPresets, index);
            this.OnGlobalPresetsChanged();
        }
    }

    public func RenameGlobalPreset(index: Int32, newName: String) -> Bool {
        if index >= 0 && index < ArraySize(this.m_globalPresets) {
            if this.HasPresetWithName(newName, true, index) {
                return false;
            }
            this.m_globalPresets[index].SetPresetName(newName);
            this.OnGlobalPresetsChanged();
            return true;
        }
        return false;
    }

    public func ClearGlobalPresets() {
        ArrayClear(this.m_globalPresets);
        this.OnGlobalPresetsChanged();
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
            ArrayPush(this.m_globalPresets, copy);
            this.OnGlobalPresetsChanged();
            return true;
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
            ArrayPush(this.m_presets, copy);
            return true;
        }
        return false;
    }

    // Invoked whenever global presets are modified; CET observes this to write to disk
    public func OnGlobalPresetsChanged() {
        // Handled via CET Observe() in init.lua
    }

    // Clears global presets without triggering an on-disk save event (for CET synchronization)
    public func ClearGlobalPresetsInternal() {
        ArrayClear(this.m_globalPresets);
    }

    // Appends a single serialized global preset from CET
    public func AddSerializedGlobalPreset(raw: String) {
        if this.CanAddGlobalPreset() {
            let p: ref<BuildPreset> = BuildPreset.DeserializeFromString(raw);
            if IsDefined(p) {
                ArrayPush(this.m_globalPresets, p);
            }
        }
    }

    // Returns a single serialized global preset by index
    public func GetSerializedGlobalPreset(index: Int32) -> String {
        if index >= 0 && index < ArraySize(this.m_globalPresets) {
            return this.m_globalPresets[index].SerializeToString();
        }
        return "";
    }

    // Used by CET to retrieve all global presets as serialized strings
    public func GetSerializedGlobalPresets() -> array<String> {
        let result: array<String>;
        for p in this.m_globalPresets {
            ArrayPush(result, p.SerializeToString());
        }
        return result;
    }

    // Used by CET on startup/session start to inject presets from disk
    public func LoadSerializedGlobalPresets(serializedList: array<String>) {
        ArrayClear(this.m_globalPresets);
        for raw in serializedList {
            if this.CanAddGlobalPreset() {
                let p: ref<BuildPreset> = BuildPreset.DeserializeFromString(raw);
                if IsDefined(p) {
                    ArrayPush(this.m_globalPresets, p);
                }
            }
        }
        this.m_isCETAvailable = true;
    }
}
