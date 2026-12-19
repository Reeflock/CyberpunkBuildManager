// ============================================================================
// Cyberpunk Build Manager - Compact UI Button Component
// Language: Redscript (.reds)
// Path: r6\scripts\CyberpunkBuildManager\UI\CompactButton.reds
// ============================================================================

module CyberpunkBuildManager.UI

import Codeware.UI.*

public class CompactButton extends SimpleButton {
    protected func CreateWidgets() {
        super.CreateWidgets();
        this.m_root.SetAnchor(inkEAnchor.TopLeft);
        this.m_root.SetAnchorPoint(Vector2(0.0, 0.0));
    }

    public func SetFontSize(size: Int32) {
        if IsDefined(this.m_label) {
            this.m_label.SetFontSize(size);
        }
    }

    public func SetHeight(height: Float) {
        if IsDefined(this.m_root) {
            this.m_root.SetHeight(height);
        }
    }

    public func SetTextColor(colorProp: CName) {
        if IsDefined(this.m_label) {
            this.m_label.BindProperty(n"tintColor", colorProp);
        }
    }

    public func SetVisible(visible: Bool) {
        if IsDefined(this.m_root) {
            this.m_root.SetVisible(visible);
        }
    }

    public func SetOpacity(opacity: Float) {
        if IsDefined(this.m_root) {
            this.m_root.SetOpacity(opacity);
        }
    }

    public static func Action(parent: ref<inkCompoundWidget>, label: String, width: Float, page: ref<inkCustomController>, callback: CName) -> ref<CompactButton> {
        let button: ref<CompactButton> = CompactButton.Create();
        button.SetText(label);
        button.SetWidth(width);
        button.SetHeight(76.0);
        button.SetFontSize(32);
        button.SetTextColor(n"MainColors.Blue");
        button.ToggleAnimations(true);
        button.ToggleSounds(true);
        button.RegisterToCallback(n"OnBtnClick", page, callback);
        button.Reparent(parent);
        return button;
    }

    public static func Create() -> ref<CompactButton> {
        let self: ref<CompactButton> = new CompactButton();
        self.CreateInstance();
        return self;
    }
}
