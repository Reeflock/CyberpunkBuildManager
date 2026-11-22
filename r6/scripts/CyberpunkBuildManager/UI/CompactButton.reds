// ============================================================================
// Cyberpunk Build Manager - Compact UI Button Component
// Language: Redscript (.reds)
// Path: r6\scripts\CyberpunkBuildManager\UI\CompactButton.reds
// ============================================================================

module CyberpunkBuildManager.UI

import Codeware.UI.*

public class CompactButton extends SimpleButton {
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

    public func SetButtonSize(width: Float, height: Float) {
        if IsDefined(this.m_root) {
            this.m_root.SetSize(Vector2(width, height));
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

    public static func Create() -> ref<CompactButton> {
        let self: ref<CompactButton> = new CompactButton();
        self.CreateInstance();
        return self;
    }
}
