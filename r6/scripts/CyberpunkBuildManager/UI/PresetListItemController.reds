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

    private let m_nameText: wref<inkText>;
    private let m_border: wref<inkRectangle>;
    private let m_bg: wref<inkRectangle>;
    private let m_isSelected: Bool;
    protected cb func OnCreate() {
        let root: ref<inkCanvas> = new inkCanvas();
        root.SetName(n"PresetItemRoot");
        root.SetSize(Vector2(1290.0, 94.0));
        root.SetInteractive(true);

        // Background card plate
        let bg: ref<inkRectangle> = new inkRectangle();
        bg.SetName(n"ItemBg");
        bg.SetAnchor(inkEAnchor.Fill);
        bg.SetSize(Vector2(1290.0, 94.0));
        bg.SetOpacity(0.70);
        bg.SetStyle(r"base\\gameplay\\gui\\common\\dialogs_popups.inkstyle");
        bg.BindProperty(n"tintColor", n"Popup.faderColor");
        bg.Reparent(root);
        this.m_bg = bg;

        root.RegisterToCallback(n"OnRelease", this, n"OnCardClicked");

        let border: ref<inkRectangle> = new inkRectangle();
        border.SetName(n"ItemBorder");
        border.SetAnchor(inkEAnchor.TopLeft);
        border.SetAnchorPoint(Vector2(0.0, 0.0));
        border.SetSize(Vector2(6.0, 94.0));
        border.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        border.BindProperty(n"tintColor", n"MainColors.Blue");
        border.Reparent(root);
        this.m_border = border;

        let nameText: ref<inkText> = new inkText();
        nameText.SetName(n"PresetName");
        nameText.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        nameText.SetFontStyle(n"Bold");
        nameText.SetFontSize(34);
        nameText.SetText("Preset Name");
        nameText.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        nameText.BindProperty(n"tintColor", n"MainColors.White");
        nameText.SetMargin(inkMargin(30.0, 22.0, 0.0, 0.0));
        nameText.Reparent(root);
        this.m_nameText = nameText;
        this.SetRootWidget(root);
    }

    public func Setup(preset: ref<BuildPreset>, isGlobal: Bool, parent: ref<BuildManagerPageController>) {
        this.m_parent = parent;
        this.m_isGlobal = isGlobal;
        this.m_preset = preset;
        this.SetSelected(false);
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
        let label: String = this.m_preset.GetPresetName();
        if StrLen(label) > 52 { label = StrLeft(label, 49) + "..."; }
        this.m_nameText.SetText((this.m_preset.pinned ? "[PIN]  " : "") + label);
        this.m_nameText.BindProperty(n"tintColor", isSelected ? n"MainColors.Blue" : n"MainColors.White");
        this.m_border.BindProperty(n"tintColor", isSelected ? n"MainColors.Blue" : n"MainColors.Grey");
        this.m_border.SetSize(Vector2(isSelected ? 12.0 : 3.0, 94.0));
        this.m_bg.SetOpacity(isSelected ? 0.95 : 0.60);
    }

    public static func Create() -> ref<PresetListItemController> {
        let self: ref<PresetListItemController> = new PresetListItemController();
        self.CreateInstance();
        return self;
    }
}
