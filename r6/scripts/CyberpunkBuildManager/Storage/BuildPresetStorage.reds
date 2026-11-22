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
