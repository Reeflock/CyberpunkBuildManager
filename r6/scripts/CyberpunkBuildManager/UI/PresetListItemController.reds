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
    private let m_index: Int32;
    private let m_isGlobal: Bool;
    private let m_parent: wref<BuildManagerPageController>;

    private let m_nameText: wref<inkText>;
    private let m_slotBadgeText: wref<inkText>;
    private let m_timeText: wref<inkText>;
    private let m_capacityText: wref<inkText>;
    private let m_attributesText: wref<inkText>;
    private let m_summaryText: wref<inkText>;
    private let m_border: wref<inkRectangle>;
    private let m_bg: wref<inkRectangle>;
    private let m_isSelected: Bool;
    private let m_loadBtn: ref<CompactButton>;
    private let m_renameBtn: ref<CompactButton>;
    private let m_codeBtn: ref<CompactButton>;
    private let m_actionBtn: ref<CompactButton>;
    private let m_deleteBtn: ref<CompactButton>;

    protected cb func OnCreate() {
        let root: ref<inkCanvas> = new inkCanvas();
        root.SetName(n"PresetItemRoot");
        root.SetSize(Vector2(2400.0, 190.0));
        root.SetInteractive(true);

        // Background card plate
        let bg: ref<inkRectangle> = new inkRectangle();
        bg.SetName(n"ItemBg");
        bg.SetAnchor(inkEAnchor.Fill);
        bg.SetSize(Vector2(2400.0, 190.0));
        bg.SetOpacity(0.70);
        bg.SetStyle(r"base\\gameplay\\gui\\common\\dialogs_popups.inkstyle");
        bg.BindProperty(n"tintColor", n"Popup.faderColor");
        bg.Reparent(root);
        this.m_bg = bg;

        root.RegisterToCallback(n"OnRelease", this, n"OnCardClicked");

        // Accent border line on the left (Blue for Local, Yellow for Global)
        let border: ref<inkRectangle> = new inkRectangle();
        border.SetName(n"ItemBorder");
        border.SetAnchor(inkEAnchor.TopLeft);
        border.SetAnchorPoint(Vector2(0.0, 0.0));
        border.SetSize(Vector2(6.0, 190.0));
        border.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        border.BindProperty(n"tintColor", n"MainColors.Blue");
        border.Reparent(root);
        this.m_border = border;

        // Left info container (Name + Attributes + Progression Summary)
        // Positioned cleanly with TopLeft and exact padding to fit 100% inside the card background
        let infoPanel: ref<inkVerticalPanel> = new inkVerticalPanel();
        infoPanel.SetName(n"InfoPanel");
        infoPanel.SetAnchor(inkEAnchor.TopLeft);
        infoPanel.SetAnchorPoint(Vector2(0.0, 0.0));
        infoPanel.SetMargin(inkMargin(40.0, 22.0, 0.0, 22.0));
        infoPanel.SetChildMargin(inkMargin(0.0, 6.0, 0.0, 6.0));
        infoPanel.Reparent(root);

        // Row 1: Preset Title + Timestamp Badge + Cyberware Capacity Badge
        let titleRow: ref<inkHorizontalPanel> = new inkHorizontalPanel();
        titleRow.SetName(n"TitleRow");
        titleRow.SetChildMargin(inkMargin(20.0, 0.0, 0.0, 0.0));
        titleRow.Reparent(infoPanel);

        let nameText: ref<inkText> = new inkText();
        nameText.SetName(n"PresetName");
        nameText.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        nameText.SetFontStyle(n"Bold");
        nameText.SetFontSize(42);
        nameText.SetText("Preset Name");
        nameText.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        nameText.BindProperty(n"tintColor", n"MainColors.White");
        nameText.Reparent(titleRow);
        this.m_nameText = nameText;

        let slotBadgeText: ref<inkText> = new inkText();
        slotBadgeText.SetName(n"PresetSlotBadge");
        slotBadgeText.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        slotBadgeText.SetFontStyle(n"Bold");
        slotBadgeText.SetFontSize(26);
        slotBadgeText.SetMargin(inkMargin(0.0, 8.0, 0.0, 0.0));
        slotBadgeText.SetText("[ MODDED ]");
        slotBadgeText.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        slotBadgeText.BindProperty(n"tintColor", n"MainColors.ActiveGreen");
        slotBadgeText.SetVisible(false);
        slotBadgeText.Reparent(titleRow);
        this.m_slotBadgeText = slotBadgeText;

        let timeText: ref<inkText> = new inkText();
        timeText.SetName(n"PresetTime");
        timeText.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        timeText.SetFontStyle(n"Medium");
        timeText.SetFontSize(28);
        timeText.SetMargin(inkMargin(0.0, 6.0, 0.0, 0.0));
        timeText.SetText("");
        timeText.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        timeText.BindProperty(n"tintColor", n"MainColors.Blue");
        timeText.Reparent(titleRow);
        this.m_timeText = timeText;

        let capacityText: ref<inkText> = new inkText();
        capacityText.SetName(n"PresetCapacity");
        capacityText.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        capacityText.SetFontStyle(n"Bold");
        capacityText.SetFontSize(28);
        capacityText.SetMargin(inkMargin(0.0, 6.0, 0.0, 0.0));
        capacityText.SetText("");
        capacityText.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        capacityText.BindProperty(n"tintColor", n"MainColors.Yellow");
        capacityText.Reparent(titleRow);
        this.m_capacityText = capacityText;

        // Row 2: Attributes Breakdown
        let attributesText: ref<inkText> = new inkText();
        attributesText.SetName(n"PresetAttributes");
        attributesText.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        attributesText.SetFontStyle(n"Medium");
        attributesText.SetFontSize(30);
        attributesText.SetText("Attributes");
        attributesText.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        attributesText.BindProperty(n"tintColor", n"MainColors.White");
        attributesText.Reparent(infoPanel);
        this.m_attributesText = attributesText;

        // Row 3: Perks, Relic, and Cyberware Count
        let summaryText: ref<inkText> = new inkText();
        summaryText.SetName(n"PresetSummary");
        summaryText.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        summaryText.SetFontStyle(n"Medium");
        summaryText.SetFontSize(26);
        summaryText.SetText("Summary");
        summaryText.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        summaryText.BindProperty(n"tintColor", n"MainColors.Grey");
        summaryText.Reparent(infoPanel);
        this.m_summaryText = summaryText;

        // Right button panel (LOAD & RENAME & ACTION & DELETE)
        let btnPanel: ref<inkHorizontalPanel> = new inkHorizontalPanel();
        btnPanel.SetName(n"BtnPanel");
        btnPanel.SetAnchor(inkEAnchor.CenterRight);
        btnPanel.SetAnchorPoint(Vector2(1.0, 0.5));
        btnPanel.SetChildMargin(inkMargin(14.0, 0.0, 14.0, 0.0));
        btnPanel.SetMargin(inkMargin(0.0, 0.0, 45.0, 0.0));
        btnPanel.Reparent(root);

        // LOAD Button
        let loadBtn: ref<CompactButton> = CompactButton.Create();
        loadBtn.SetName(n"LoadBtn");
        loadBtn.SetText("LOAD");
        loadBtn.SetWidth(150.0);
        loadBtn.SetHeight(68.0);
        loadBtn.SetFontSize(26);
        loadBtn.SetTextColor(n"MainColors.Blue");
        loadBtn.ToggleAnimations(true);
        loadBtn.ToggleSounds(true);
        loadBtn.RegisterToCallback(n"OnBtnClick", this, n"OnLoadClicked");
        loadBtn.Reparent(btnPanel);
        this.m_loadBtn = loadBtn;

        // RENAME Button
        let renameBtn: ref<CompactButton> = CompactButton.Create();
        renameBtn.SetName(n"RenameBtn");
        renameBtn.SetText("RENAME");
        renameBtn.SetWidth(170.0);
        renameBtn.SetHeight(68.0);
        renameBtn.SetFontSize(26);
        renameBtn.SetTextColor(n"MainColors.White");
        renameBtn.ToggleAnimations(true);
        renameBtn.ToggleSounds(true);
        renameBtn.RegisterToCallback(n"OnBtnClick", this, n"OnRenameClicked");
        renameBtn.Reparent(btnPanel);
        this.m_renameBtn = renameBtn;

        // CODE Button (Share / Copy Build Code)
        let codeBtn: ref<CompactButton> = CompactButton.Create();
        codeBtn.SetName(n"CodeBtn");
        codeBtn.SetText("CODE");
        codeBtn.SetWidth(140.0);
        codeBtn.SetHeight(68.0);
        codeBtn.SetFontSize(26);
        codeBtn.SetTextColor(n"MainColors.Blue");
        codeBtn.ToggleAnimations(true);
        codeBtn.ToggleSounds(true);
        codeBtn.RegisterToCallback(n"OnBtnClick", this, n"OnCodeClicked");
        codeBtn.Reparent(btnPanel);
        this.m_codeBtn = codeBtn;

        // Action Button (EXPORT for Local, COPY TO SAVE for Global)
        let actionBtn: ref<CompactButton> = CompactButton.Create();
        actionBtn.SetName(n"ActionBtn");
        actionBtn.SetText("EXPORT");
        actionBtn.SetWidth(250.0);
        actionBtn.SetHeight(68.0);
        actionBtn.SetFontSize(26);
        actionBtn.SetTextColor(n"MainColors.Blue");
        actionBtn.ToggleAnimations(true);
        actionBtn.ToggleSounds(true);
        actionBtn.RegisterToCallback(n"OnBtnClick", this, n"OnActionClicked");
        actionBtn.Reparent(btnPanel);
        this.m_actionBtn = actionBtn;

        // DELETE Button
        let deleteBtn: ref<CompactButton> = CompactButton.Create();
        deleteBtn.SetName(n"DeleteBtn");
        deleteBtn.SetText("DELETE");
        deleteBtn.SetWidth(150.0);
        deleteBtn.SetHeight(68.0);
        deleteBtn.SetFontSize(26);
        deleteBtn.SetTextColor(n"MainColors.Red");
        deleteBtn.ToggleAnimations(true);
        deleteBtn.ToggleSounds(true);
        deleteBtn.RegisterToCallback(n"OnBtnClick", this, n"OnDeleteClicked");
        deleteBtn.Reparent(btnPanel);
        this.m_deleteBtn = deleteBtn;

        this.SetRootWidget(root);
    }

    public func Setup(preset: ref<BuildPreset>, index: Int32, isGlobal: Bool, parent: ref<BuildManagerPageController>) {
        this.m_preset = preset;
        this.m_index = index;
        this.m_isGlobal = isGlobal;
        this.m_parent = parent;

        if isGlobal {
            this.m_actionBtn.SetText("COPY TO SAVE");
            this.m_actionBtn.SetTextColor(n"MainColors.Yellow");
            this.m_loadBtn.SetTextColor(n"MainColors.Yellow");
            this.m_renameBtn.SetTextColor(n"MainColors.Yellow");
            this.m_codeBtn.SetTextColor(n"MainColors.Yellow");
            if IsDefined(this.m_border) {
                this.m_border.BindProperty(n"tintColor", n"MainColors.Yellow");
            }
        } else {
            this.m_actionBtn.SetText("EXPORT");
            this.m_actionBtn.SetTextColor(n"MainColors.Blue");
            this.m_loadBtn.SetTextColor(n"MainColors.Blue");
            this.m_renameBtn.SetTextColor(n"MainColors.White");
            this.m_codeBtn.SetTextColor(n"MainColors.Blue");
            if IsDefined(this.m_border) {
                this.m_border.BindProperty(n"tintColor", n"MainColors.Blue");
            }
        }

        if IsDefined(preset) {
            this.m_nameText.SetText(preset.GetPresetName());
            if IsDefined(this.m_slotBadgeText) {
                this.m_slotBadgeText.SetVisible(preset.HasExpandedSlots());
            }
            let timeStr: String = preset.GetTimestamp();
            if StrLen(timeStr) > 0 {
                this.m_timeText.SetText("[" + timeStr + "]");
                this.m_timeText.SetVisible(true);
            } else {
                this.m_timeText.SetVisible(false);
            }

            let capStr: String = preset.GetCapacityText();
            if StrLen(capStr) > 0 {
                this.m_capacityText.SetText("[" + capStr + "]");
                this.m_capacityText.SetVisible(true);
            } else {
                this.m_capacityText.SetVisible(false);
            }

            // Attributes line
            let attrStr: String = "BODY " + ToString(preset.body) 
                + "   REF " + ToString(preset.reflexes) 
                + "   TECH " + ToString(preset.technicalAbility) 
                + "   INT " + ToString(preset.intelligence) 
                + "   COOL " + ToString(preset.cool);
            this.m_attributesText.SetText(attrStr);

            // Progression summary line
            let relicStr: String = "";
            let relicPoints: Int32 = preset.GetTotalRequiredRelicPoints();
            if relicPoints > 0 {
                relicStr = "   •   Relic: " + ToString(relicPoints) + " pts";
            }
            let summaryStr: String = "Perks: " + ToString(preset.GetTotalRequiredPerkPoints()) + " pts" 
                + relicStr 
                + "   •   Cyberware: " + ToString(ArraySize(preset.cyberware)) + " installed";

            if preset.HasQuickhacks() {
                summaryStr += "   •   Quickhacks: " + ToString(preset.QuickhackCount());
            }
            if preset.HasWeapons() {
                summaryStr += "   •   Weapons: " + ToString(ArraySize(preset.weapons));
            }
            this.m_summaryText.SetText(summaryStr);
        }
    }

    protected cb func OnCardClicked(evt: ref<inkPointerEvent>) {
        if evt.IsAction(n"click") && !evt.IsHandled() {
            if IsDefined(this.m_parent) && IsDefined(this.m_preset) {
                if this.m_parent.Resolve(this.m_preset, this.m_isGlobal) >= 0 { this.m_parent.OnPresetCardSelected(this.m_preset, this); }
            }
        }
    }

    public func SetSelected(isSelected: Bool) -> Void {
        this.m_isSelected = isSelected;
        if isSelected {
            this.m_border.SetTintColor(HDRColor(1.0, 0.85, 0.1, 1.0));
            this.m_border.SetSize(Vector2(10.0, 190.0));
            if IsDefined(this.m_bg) {
                this.m_bg.SetOpacity(0.92);
            }
        } else {
            if this.m_isGlobal {
                this.m_border.BindProperty(n"tintColor", n"MainColors.Yellow");
            } else {
                this.m_border.BindProperty(n"tintColor", n"MainColors.Blue");
            }
            this.m_border.SetSize(Vector2(6.0, 190.0));
            if IsDefined(this.m_bg) {
                this.m_bg.SetOpacity(0.70);
            }
        }
    }

    public func IsSelected() -> Bool {
        return this.m_isSelected;
    }

    protected cb func OnLoadClicked(widget: wref<inkWidget>) {
        if IsDefined(this.m_parent) && IsDefined(this.m_preset) {
            this.m_parent.OnPresetLoadRequested(this.m_preset);
        }
    }

    protected cb func OnRenameClicked(widget: wref<inkWidget>) {
        if IsDefined(this.m_parent) && IsDefined(this.m_preset) {
            this.m_parent.OnPresetRenameRequested(this.m_parent.Resolve(this.m_preset, this.m_isGlobal), this.m_preset.GetPresetName(), this.m_isGlobal);
        }
    }

    protected cb func OnCodeClicked(widget: wref<inkWidget>) {
        if IsDefined(this.m_parent) && IsDefined(this.m_preset) {
            this.m_parent.OnPresetCopyCodeRequested(this.m_preset);
        }
    }

    protected cb func OnDeleteClicked(widget: wref<inkWidget>) {
        if IsDefined(this.m_parent) {
            this.m_parent.OnPresetDeleteRequested(this.m_parent.Resolve(this.m_preset, this.m_isGlobal));
        }
    }

    protected cb func OnActionClicked(widget: wref<inkWidget>) {
        if IsDefined(this.m_parent) {
            if this.m_isGlobal {
                this.m_parent.OnPresetCopyRequested(this.m_parent.Resolve(this.m_preset, this.m_isGlobal));
            } else {
                this.m_parent.OnPresetExportRequested(this.m_parent.Resolve(this.m_preset, this.m_isGlobal));
            }
        }
    }

    public static func Create() -> ref<PresetListItemController> {
        let self: ref<PresetListItemController> = new PresetListItemController();
        self.CreateInstance();
        return self;
    }
}
