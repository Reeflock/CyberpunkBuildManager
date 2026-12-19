module CyberpunkBuildManager.UI

import Codeware.UI.*

// All measurements use the hub's 3840 x 2160 design canvas.
public class BuildWidgets {
    public static func Place(widget: ref<inkWidget>, x: Float, y: Float) {
        widget.SetAnchor(inkEAnchor.TopLeft);
        widget.SetAnchorPoint(Vector2(0.0, 0.0));
        widget.SetMargin(inkMargin(x, y, 0.0, 0.0));
    }

    public static func Panel(parent: ref<inkCompoundWidget>, x: Float, y: Float, width: Float, height: Float) -> ref<inkCanvas> {
        let panel: ref<inkCanvas> = new inkCanvas();
        BuildWidgets.Place(panel, x, y);
        panel.SetSize(Vector2(width, height));
        panel.Reparent(parent);
        return panel;
    }

    public static func Label(parent: ref<inkCompoundWidget>, text: String, size: Int32, color: CName, x: Float, y: Float, opt regular: Bool) -> ref<inkText> {
        let label: ref<inkText> = new inkText();
        BuildWidgets.Place(label, x, y);
        label.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        label.SetFontStyle(regular ? n"Medium" : n"Bold");
        label.SetFontSize(size);
        label.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        label.BindProperty(n"tintColor", color);
        label.SetText(text);
        label.Reparent(parent);
        return label;
    }

    public static func Rect(parent: ref<inkCompoundWidget>, x: Float, y: Float, width: Float, height: Float, tint: HDRColor) -> ref<inkRectangle> {
        let rect: ref<inkRectangle> = new inkRectangle();
        BuildWidgets.Place(rect, x, y);
        rect.SetSize(Vector2(width, height));
        rect.SetTintColor(tint);
        rect.SetOpacity(tint.Alpha);
        rect.Reparent(parent);
        return rect;
    }
}
