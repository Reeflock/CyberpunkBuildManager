module CyberpunkBuildManager.UI

import Codeware.UI.*
import CyberpunkBuildManager.Core.*

// Presentation only. Both instances receive the page's selected record and audit.
public class BuildInspectorView extends IScriptable {
    public let content: wref<inkVerticalPanel>;
    public let scroll: wref<inkScrollController>;
    public let wide: Bool;
    public let title: wref<inkText>;
    public let mode: wref<inkText>;
    public let status: wref<inkText>;
    public let stats: wref<inkText>;
    public let tabs: array<ref<CompactButton>>;
    public let compare: ref<CompactButton>;
    public let expand: ref<CompactButton>;

    public func CreateCompact(sidebar: ref<inkCanvas>, page: ref<BuildManagerPageController>) {
        let box: ref<inkCanvas> = BuildWidgets.Panel(sidebar, 0.0, 540.0, 890.0, 1160.0);
        BuildWidgets.Rect(box, 0.0, 0.0, 890.0, 1160.0, HDRColor(0.012, 0.003, 0.009, 0.84));
        BuildWidgets.Rect(box, 0.0, 0.0, 10.0, 1160.0, HDRColor(1.0, 0.08, 0.08, 1.0));
        this.mode = BuildWidgets.Label(box, "", 32, n"MainColors.Red", 40.0, 10.0);
        this.title = BuildWidgets.Label(box, "", 50, n"MainColors.White", 40.0, 60.0);
        this.status = BuildWidgets.Label(box, "", 34, n"MainColors.Yellow", 666.0, 73.0);
        this.stats = BuildWidgets.Label(box, "", 32, n"MainColors.White", 40.0, 154.0, true);
        this.CreateTabs(BuildWidgets.Panel(box, 40.0, 234.0, 808.0, 74.0), page);
        this.CreateBody(box, 40.0, 330.0, 836.0, 680.0);
        this.compare = CompactButton.Action(BuildWidgets.Panel(box, 42.0, 1040.0, 410.0, 78.0), "COMPARE OFF", 410.0, page, n"OnCompareClicked");
        this.expand = CompactButton.Action(BuildWidgets.Panel(box, 476.0, 1040.0, 350.0, 78.0), "EXPAND", 350.0, page, n"OnExpandClicked");
    }

    private func CreateTabs(parent: ref<inkCanvas>, page: ref<BuildManagerPageController>) {
        let row: ref<inkHorizontalPanel> = new inkHorizontalPanel();
        row.SetChildMargin(inkMargin(0.0, 0.0, 8.0, 0.0));
        row.Reparent(parent);
        let w: Float = this.wide ? 315.0 : 192.0;
        ArrayPush(this.tabs, CompactButton.Action(row, "OVERVIEW", w, page, n"OnTabOverviewClicked"));
        ArrayPush(this.tabs, CompactButton.Action(row, "PERKS", w, page, n"OnTabPerksClicked"));
        ArrayPush(this.tabs, CompactButton.Action(row, this.wide ? "CYBERWARE" : "CHROME", w, page, n"OnTabChromeClicked"));
        ArrayPush(this.tabs, CompactButton.Action(row, this.wide ? "EQUIPMENT" : "KIT", w, page, n"OnTabKitClicked"));
        for button in this.tabs {
            button.SetFontSize(this.wide ? 38 : 29);
            button.SetHeight(this.wide ? 92.0 : 70.0);
        }
    }

    public func Bind(record: ref<BuildPreset>, audit: ref<BuildPresetAudit>, globalView: Bool, active: Int32, comparing: Bool) {
        let saved: Bool = IsDefined(audit);
        let name: String = saved ? record.GetPresetName() : "CURRENT V";
        if StrLen(name) > 21 && !this.wide { name = StrLeft(name, 18) + "..."; }
        this.title.SetText(name);
        this.mode.SetText((saved ? (globalView ? "SELECTED BUILD / GLOBAL" : "SELECTED BUILD / THIS SAVE") : "EQUIPPED") + (record.HasExpandedSlots() ? " / MODDED" : ""));
        this.status.SetVisible(saved);
        if saved {
            this.status.SetText(StrUpper(audit.Readiness()));
            this.status.UnbindProperty(n"tintColor");
            this.status.SetTintColor(audit.blocked ? HDRColor(1.0, 0.08, 0.09, 1.0) :
                (audit.isFullyMet ? HDRColor(0.0, 1.0, 0.56, 1.0) : HDRColor(1.0, 0.82, 0.0, 1.0)));
        }
        this.stats.SetText("BODY " + ToString(record.body) + "    REF " + ToString(record.reflexes) + "    TECH " + ToString(record.technicalAbility)
            + "    INT " + ToString(record.intelligence) + "    COOL " + ToString(record.cool));
        this.compare.SetVisible(saved);
        this.compare.SetText(comparing ? "COMPARE ON" : "COMPARE OFF");
        this.compare.SetTextColor(comparing ? n"MainColors.Blue" : n"MainColors.Red");
        let i: Int32 = 0;
        for tab in this.tabs {
            tab.SetTextColor(i == active ? (this.wide ? n"MainColors.Blue" : n"MainColors.Red") : n"MainColors.Grey");
            i += 1;
        }
        this.content.RemoveAllChildren();
    }

    public func CreateBody(parent: ref<inkCanvas>, x: Float, y: Float, width: Float, height: Float) {
        let listScrollWrapper: ref<inkCanvas> = new inkCanvas();
        listScrollWrapper.SetName(n"DetailsScrollWrapper");
        listScrollWrapper.SetSize(Vector2(width, height));
        listScrollWrapper.SetInteractive(true);
        BuildWidgets.Place(listScrollWrapper, x, y);
        listScrollWrapper.Reparent(parent);


        let scrollArea: ref<inkScrollArea> = new inkScrollArea();
        scrollArea.SetName(n"DetailsScrollArea");
        scrollArea.SetAnchor(inkEAnchor.TopLeft);
        scrollArea.SetAnchorPoint(Vector2(0.0, 0.0));
        scrollArea.SetSize(Vector2(width - 24.0, height));
        scrollArea.SetFitToContentDirection(inkFitToContentDirection.Horizontal);
        scrollArea.SetConstrainContentPosition(true);
        scrollArea.SetUseInternalMask(true);
        scrollArea.SetInteractive(true);
        scrollArea.Reparent(listScrollWrapper);

        let listContainer: ref<inkVerticalPanel> = new inkVerticalPanel();
        listContainer.SetName(n"DetailsContainer");
        listContainer.SetFitToContent(true);
        listContainer.SetAnchor(inkEAnchor.TopLeft);
        listContainer.SetAnchorPoint(Vector2(0.0, 0.0));
        listContainer.SetChildMargin(inkMargin(0.0, 4.0, 0.0, 4.0));
        listContainer.Reparent(scrollArea);
        this.content = listContainer;

        let sliderArea: ref<inkCanvas> = new inkCanvas();
        sliderArea.SetName(n"DetailsScrollBar");
        sliderArea.SetSize(Vector2(8.0, height));
        sliderArea.SetAnchor(inkEAnchor.TopRight);
        sliderArea.SetAnchorPoint(Vector2(1.0, 0.0));
        let sliderHandle: ref<inkRectangle> = new inkRectangle();
        sliderHandle.SetName(n"DetailsScrollHandle");
        sliderHandle.SetAnchor(inkEAnchor.TopFillHorizontaly);
        sliderHandle.SetSize(Vector2(8.0, 60.0));
        sliderHandle.SetInteractive(true);
        sliderHandle.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        sliderHandle.BindProperty(n"tintColor", n"MainColors.Red");
        sliderHandle.SetOpacity(0.8);
        sliderHandle.Reparent(sliderArea);
        sliderArea.Reparent(listScrollWrapper);

        let sliderCtrl: ref<inkSliderController> = new inkSliderController();
        sliderCtrl.slidingAreaRef = inkWidgetRef.Create(sliderArea);
        sliderCtrl.handleRef = inkWidgetRef.Create(sliderHandle);
        sliderCtrl.direction = inkESliderDirection.Vertical;
        sliderCtrl.autoSizeHandle = true;
        sliderCtrl.percentHandleSize = 0.35;
        sliderCtrl.minHandleSize = 50.0;
        sliderCtrl.Setup(0.0, 1.0, 0.0);
        sliderArea.AttachController(sliderCtrl);

        let scrollCtrl: ref<inkScrollController> = new inkScrollController();
        scrollCtrl.ScrollArea = inkScrollAreaRef.Create(scrollArea);
        scrollCtrl.VerticalScrollBarRef = inkWidgetRef.Create(sliderArea);
        scrollCtrl.autoHideVertical = true;
        scrollCtrl.direction = inkEScrollDirection.Vertical;
        listScrollWrapper.AttachController(scrollCtrl);
        this.scroll = scrollCtrl;

    }

}
