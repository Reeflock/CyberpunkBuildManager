// ============================================================================
// Cyberpunk Build Manager - Preset List Item Card Component
// Language: Redscript (.reds)
// Path: r6\scripts\CyberpunkBuildManager\UI\PresetListItemController.reds
// ============================================================================

module CyberpunkBuildManager.UI

import Codeware.UI.*
import CyberpunkBuildManager.Core.*
import CyberpunkBuildManager.Storage.*

public class PresetListItemController extends inkCustomController {
    private let m_preset: ref<BuildPreset>;
    private let m_isGlobal: Bool;
    private let m_parent: wref<BuildManagerPageController>;

    private let m_bg: wref<inkRectangle>;
    private let m_border: wref<inkRectangle>;
    private let m_load: ref<CompactButton>;
    private let m_actions: ref<CompactButton>;

    protected cb func OnCreate() {
        let root: ref<inkCanvas> = new inkCanvas();
        root.SetSize(Vector2(2540.0, 212.0));
        this.m_bg = BuildWidgets.Rect(root, 0.0, 0.0, 2540.0, 212.0, HDRColor(0.0, 0.0, 0.0, 0.72));
        this.m_border = BuildWidgets.Rect(root, 0.0, 0.0, 12.0, 212.0, HDRColor(0.0, 0.8, 1.0, 1.0));
        // The selectable body is a sibling of both actions, never their parent.
        let body: ref<inkCanvas> = BuildWidgets.Panel(root, 0.0, 0.0, 2020.0, 212.0);
        body.SetInteractive(true);
        body.RegisterToCallback(n"OnRelease", this, n"OnCardClicked");
        this.m_load = CompactButton.Action(BuildWidgets.Panel(root, 2050.0, 62.0, 202.0, 86.0), "LOAD", 202.0, this, n"OnLoad");
        this.m_actions = CompactButton.Action(BuildWidgets.Panel(root, 2280.0, 62.0, 208.0, 86.0), "MORE", 208.0, this, n"OnMore");
        this.m_load.SetHeight(86.0);
        this.m_actions.SetHeight(86.0);
        this.m_actions.SetTextColor(n"MainColors.Red");
        this.SetRootWidget(root);
    }

    public func Setup(preset: ref<BuildPreset>, isGlobal: Bool, parent: ref<BuildManagerPageController>) {
        this.m_parent = parent;
        this.m_isGlobal = isGlobal;
        this.m_preset = preset;
        this.m_load.SetTextColor(isGlobal ? n"MainColors.Yellow" : n"MainColors.Blue");
        let root: ref<inkCanvas> = this.GetRootWidget() as inkCanvas;
        let header: ref<inkHorizontalPanel> = new inkHorizontalPanel();
        BuildWidgets.Place(header, 54.0, 14.0);
        header.SetChildMargin(inkMargin(0.0, 0.0, 22.0, 0.0));
        header.Reparent(root);
        let name: String = preset.GetPresetName();
        if StrLen(name) > 24 { name = StrLeft(name, 21) + "..."; }
        BuildWidgets.Label(header, name, 46, n"MainColors.White", 0.0, 0.0);
        if preset.HasExpandedSlots() {
            let badge: ref<inkText> = BuildWidgets.Label(header, "[ MODDED ]", 26, n"MainColors.Blue", 0.0, 12.0);
            badge.UnbindProperty(n"tintColor");
            badge.SetTintColor(HDRColor(0.05, 1.0, 0.65, 1.0));
        }
        let stamp: String = preset.GetTimestamp();
        if StrLen(stamp) > 0 { BuildWidgets.Label(header, "[" + StrLeft(stamp, 22) + "]", 30, n"MainColors.Blue", 0.0, 10.0); }
        if preset.maxCyberwareCapacity > 0 { BuildWidgets.Label(header, "[" + preset.GetCapacityText() + "]", 30, n"MainColors.Yellow", 0.0, 10.0); }
        if preset.pinned { BuildWidgets.Label(header, "[PIN]", 28, n"MainColors.Yellow", 0.0, 10.0); }
        let attributes: String = "BODY " + ToString(preset.body) + "    REF " + ToString(preset.reflexes)
            + "    TECH " + ToString(preset.technicalAbility) + "    INT " + ToString(preset.intelligence) + "    COOL " + ToString(preset.cool);
        BuildWidgets.Label(root, attributes, 34, n"MainColors.White", 54.0, 82.0, true);
        let summary: String = "Perks: " + ToString(preset.GetTotalRequiredPerkPoints()) + " pts";
        if ArraySize(preset.relicPerks) > 0 { summary += "    /    Relic: " + ToString(preset.GetTotalRequiredRelicPoints()) + " pts"; }
        summary += "    /    Cyberware: " + ToString(ArraySize(preset.cyberware)) + " installed";
        if preset.HasQuickhacks() { summary += "    /    Quickhacks: " + ToString(preset.QuickhackCount()); }
        if preset.HasWeapons() { summary += "    /    Weapons: " + ToString(ArraySize(preset.weapons)); }
        BuildWidgets.Label(root, summary, 32, n"MainColors.Grey", 54.0, 138.0, true);
        this.SetSelected(false);
    }

    protected cb func OnCardClicked(evt: ref<inkPointerEvent>) {
        if evt.IsAction(n"click") && !evt.IsHandled() && IsDefined(this.m_parent) {
            evt.Handle();
            this.m_parent.ActivateRow(this, this.m_preset, this.m_isGlobal, 0);
        }
    }

    protected cb func OnLoad(widget: wref<inkWidget>) {
        if IsDefined(this.m_parent) { this.m_parent.ActivateRow(this, this.m_preset, this.m_isGlobal, 1); }
    }

    protected cb func OnMore(widget: wref<inkWidget>) {
        if IsDefined(this.m_parent) { this.m_parent.ActivateRow(this, this.m_preset, this.m_isGlobal, 2); }
    }

    public func ActionWidget(more: Bool) -> wref<inkWidget> {
        return more ? this.m_actions.GetRootWidget() : this.m_load.GetRootWidget();
    }

    public func SetSelected(selected: Bool) {
        this.m_bg.SetTintColor(selected ? HDRColor(0.0, 0.15, 0.19, 0.78) : HDRColor(0.0, 0.0, 0.0, 0.72));
        this.m_bg.SetOpacity(selected ? 0.78 : 0.72);
        this.m_border.SetTintColor(selected ? HDRColor(0.0, 1.0, 1.0, 1.0) :
            (this.m_isGlobal ? HDRColor(1.0, 0.78, 0.0, 1.0) : HDRColor(0.0, 0.58, 0.74, 1.0)));
    }

    public static func Create() -> ref<PresetListItemController> {
        let self: ref<PresetListItemController> = new PresetListItemController();
        self.CreateInstance();
        return self;
    }
}
