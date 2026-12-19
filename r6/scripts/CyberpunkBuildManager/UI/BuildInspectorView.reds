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

    public let overlay: wref<inkCanvas>;
    public let pin: ref<CompactButton>;
    public let actions: ref<CompactButton>;
    public let load: ref<CompactButton>;
    public let back: ref<CompactButton>;
    private let metadata: wref<inkHorizontalPanel>;
    private let dialog: wref<inkCanvas>;
    private let wrapper: wref<inkCanvas>;
    private let viewport: wref<inkScrollArea>;
    private let categories: wref<inkCanvas>;
    private let selection: wref<inkRectangle>;
    private let groups: array<ref<CompactButton>>;
    public let group: Int32;
    public let perksVisible: Bool;
    private let columns: wref<inkCanvas>;

    public func CreateExpanded(root: ref<inkCanvas>, page: ref<BuildManagerPageController>) {
        this.wide = true;
        let layer: ref<inkCanvas> = new inkCanvas();
        layer.SetAnchor(inkEAnchor.Fill);
        layer.SetInteractive(true);
        layer.SetVisible(false);
        layer.Reparent(root);
        this.overlay = layer;
        let shade: ref<inkRectangle> = BuildWidgets.Rect(layer, 0.0, 0.0, 3840.0, 1940.0, HDRColor(0.0, 0.0, 0.0, 0.56));
        shade.SetAnchor(inkEAnchor.Fill);
        shade.SetInteractive(true);
        let box: ref<inkCanvas> = BuildWidgets.Panel(layer, 0.0, 0.0, 2040.0, 1460.0);
        box.SetAnchor(inkEAnchor.Centered);
        box.SetAnchorPoint(Vector2(0.5, 0.5));
        box.SetInteractive(true);
        this.dialog = box;
        box.SetRenderTransformPivot(Vector2(0.5, 0.5));
        let red: HDRColor = HDRColor(0.78, 0.09, 0.11, 0.68);
        BuildWidgets.Rect(box, 0.0, 0.0, 2040.0, 1460.0, HDRColor(0.018, 0.005, 0.012, 0.96));
        BuildWidgets.Rect(box, 0.0, 0.0, 2040.0, 172.0, HDRColor(0.13, 0.013, 0.023, 0.55));
        let border: HDRColor = HDRColor(0.76, 0.13, 0.15, 0.90);
        BuildWidgets.Rect(box, 0.0, 0.0, 2040.0, 4.0, border);
        BuildWidgets.Rect(box, 0.0, 1456.0, 2040.0, 4.0, border);
        BuildWidgets.Rect(box, 0.0, 4.0, 4.0, 1452.0, border);
        BuildWidgets.Rect(box, 2036.0, 4.0, 4.0, 1452.0, border);
        BuildWidgets.Rect(box, 72.0, 38.0, 10.0, 96.0, HDRColor(1.0, 0.83, 0.0, 1.0));
        this.title = BuildWidgets.Label(box, "", 56, n"MainColors.White", 110.0, 20.0);
        let tags: ref<inkHorizontalPanel> = new inkHorizontalPanel();
        BuildWidgets.Place(tags, 110.0, 94.0);
        tags.SetChildMargin(inkMargin(0.0, 0.0, 28.0, 0.0));
        tags.Reparent(box);
        this.metadata = tags;
        this.mode = BuildWidgets.Label(box, "", 34, n"MainColors.Grey", 1630.0, 32.0);
        this.status = BuildWidgets.Label(box, "", 40, n"MainColors.Yellow", 1630.0, 82.0);
        BuildWidgets.Rect(box, 66.0, 172.0, 1900.0, 2.0, red);
        this.CreateTabs(BuildWidgets.Panel(box, 76.0, 212.0, 1320.0, 96.0), page);
        this.compare = CompactButton.Action(BuildWidgets.Panel(box, 1490.0, 220.0, 460.0, 80.0), "COMPARE OFF", 460.0, page, n"OnCompareClicked");
        this.columns = BuildWidgets.Panel(box, 82.0, 360.0, 1860.0, 80.0);
        this.categories = BuildWidgets.Panel(box, 82.0, 450.0, 540.0, 760.0);
        this.selection = BuildWidgets.Rect(this.categories, 0.0, 0.0, 540.0, 92.0, HDRColor(0.82, 0.43, 0.0, 0.25));
        this.AddGroup("BODY", page, n"OnBodyGroup");
        this.AddGroup("REFLEXES", page, n"OnReflexesGroup");
        this.AddGroup("TECHNICAL ABILITY", page, n"OnTechnicalGroup");
        this.AddGroup("INTELLIGENCE", page, n"OnIntelligenceGroup");
        this.AddGroup("COOL", page, n"OnCoolGroup");
        this.AddGroup("RELIC", page, n"OnRelicGroup");
        this.AddGroup("OTHER", page, n"OnOtherGroup");
        this.CreateBody(box, 82.0, 450.0, 1880.0, 760.0);
        BuildWidgets.Rect(box, 70.0, 1250.0, 1900.0, 2.0, red);
        this.load = CompactButton.Action(BuildWidgets.Panel(box, 78.0, 1310.0, 370.0, 96.0), "LOAD BUILD", 370.0, page, n"OnInspectorLoadClicked");
        this.pin = CompactButton.Action(BuildWidgets.Panel(box, 484.0, 1310.0, 270.0, 96.0), "PIN", 270.0, page, n"OnPinClicked");
        this.actions = CompactButton.Action(BuildWidgets.Panel(box, 798.0, 1310.0, 286.0, 96.0), "MORE", 286.0, page, n"OnMoreClicked");
        this.back = CompactButton.Action(BuildWidgets.Panel(box, 1590.0, 1310.0, 360.0, 96.0), "BACK", 360.0, page, n"OnCollapseClicked");
        this.back.SetTextColor(n"MainColors.Red");
    }

    private func AddGroup(label: String, page: ref<BuildManagerPageController>, callback: CName) {
        let y: Float = Cast<Float>(ArraySize(this.groups)) * 106.0;
        let button: ref<CompactButton> = CompactButton.Action(BuildWidgets.Panel(this.categories, 0.0, y, 540.0, 92.0), label, 540.0, page, callback);
        button.SetHeight(92.0);
        button.SetFontSize(37);
        ArrayPush(this.groups, button);
    }

    private func Layout(active: Int32, comparing: Bool) {
        // The hub already scales its 2160-unit canvas. Use extra vertical
        // space for legibility at lower resolutions and cap ultrawide growth.
        let screen: Vector2 = ScreenHelper.GetScreenSize(GetGameInstance());
        let scale: Float = 1.0;
        if screen.X > 0.0 && screen.Y > 0.0 {
            let safeWidth: Float = MinF(3840.0, 2160.0 * screen.X / screen.Y);
            let preferred: Float = ClampF(1080.0 / screen.Y, 1.0, 1.18);
            scale = MinF(preferred, safeWidth / 2280.0);
        }
        this.dialog.SetScale(Vector2(scale, scale));
        this.perksVisible = active == 1;
        this.categories.SetVisible(this.perksVisible);
        let inset: Float = this.perksVisible ? 600.0 : 0.0;
        BuildWidgets.Place(this.wrapper, 82.0 + inset, 450.0);
        this.wrapper.SetWidth(1880.0 - inset);
        this.viewport.SetWidth(1856.0 - inset);
        if this.perksVisible {
            BuildWidgets.Place(this.selection, 0.0, 106.0 * Cast<Float>(this.group));
            let i: Int32 = 0;
            for button in this.groups {
                button.SetTextColor(i == this.group ? n"MainColors.Yellow" : n"MainColors.Blue");
                i += 1;
            }
            BuildWidgets.Label(this.columns, "ATTRIBUTES", 38, n"MainColors.Red", 0.0, 0.0);
            let header: ref<inkHorizontalPanel> = new inkHorizontalPanel();
            header.SetFitToContent(true);
            header.SetMargin(inkMargin(600.0, 0.0, 0.0, 0.0));
            header.Reparent(this.columns);
            this.RankCells(header, "PERK", "CURRENT", comparing ? "SAVED" : "RANK", "EXPECTED", comparing, true);
        }
    }

    private func RankCells(row: ref<inkHorizontalPanel>, title: String, current: String, saved: String, expected: String, comparing: Bool, heading: Bool) {
        let accent: CName = heading ? n"MainColors.Red" : n"MainColors.Blue";
        this.Column(row, title, comparing ? 570.0 : 1090.0, heading ? accent : n"MainColors.White", heading);
        if comparing { this.Column(row, current, 230.0, accent, heading); }
        this.Column(row, saved, comparing ? 180.0 : 145.0, accent, heading);
        if comparing { this.Column(row, expected, 250.0, accent, heading); }
    }

    public func PerkRow(title: String, current: Int32, saved: Int32, expected: Int32, comparing: Bool) {
        let row: ref<inkHorizontalPanel> = new inkHorizontalPanel();
        row.SetFitToContent(true);
        row.Reparent(this.content);
        this.RankCells(row, title, ToString(current), ToString(saved), ToString(expected), comparing, false);
        BuildWidgets.Rect(this.content, 0.0, 0.0, 1220.0, 2.0, HDRColor(0.36, 0.08, 0.10, 0.55));
    }

    private func Column(parent: ref<inkHorizontalPanel>, text: String, width: Float, color: CName, heading: Bool) {
        // Keep column widths stable while the longest wrapped label sets row height.
        let column: ref<inkVerticalPanel> = new inkVerticalPanel();
        column.SetFitToContent(true);
        column.Reparent(parent);
        BuildWidgets.Panel(column, 0.0, 0.0, width, 1.0);
        let cell: ref<inkText> = BuildWidgets.Label(column, text, heading ? 34 : 39, color, 0.0, 0.0, heading);
        cell.SetWrapping(true, width - 28.0);
        cell.SetFitToContent(true);
    }

    public func TableRow(label: String, current: String, saved: String, outcome: String, comparing: Bool, color: CName, opt heading: Bool) {
        let row: ref<inkHorizontalPanel> = new inkHorizontalPanel();
        row.SetFitToContent(true);
        if heading {
            row.Reparent(this.columns);
        } else {
            row.SetMargin(inkMargin(0.0, 14.0, 0.0, 14.0));
            row.Reparent(this.content);
        }
        let neutral: CName = heading ? n"MainColors.Grey" : n"MainColors.White";
        this.Column(row, label, 410.0, neutral, heading);
        if comparing { this.Column(row, current, 444.0, neutral, heading); }
        this.Column(row, saved, comparing ? 450.0 : 650.0, neutral, heading);
        this.Column(row, outcome, comparing ? 536.0 : 780.0, color, heading);
        if !heading { BuildWidgets.Rect(this.content, 0.0, 0.0, 1830.0, 2.0, HDRColor(0.36, 0.25, 0.27, 0.62)); }
    }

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
        if this.wide {
            this.title.SetText(StrUpper(StrLeft(name, 28)));
            this.mode.SetText(saved ? (globalView ? "GLOBAL" : "THIS SAVE") : "EQUIPPED");
            this.metadata.RemoveAllChildren();
            if saved && StrLen(record.GetTimestamp()) > 0 {
                BuildWidgets.Label(this.metadata, StrLeft(record.GetTimestamp(), 22), 34, n"MainColors.Blue", 0.0, 0.0);
            }
            if record.HasExpandedSlots() {
                let badge: ref<inkText> = BuildWidgets.Label(this.metadata, "[ MODDED ]", 32, n"MainColors.Blue", 0.0, 0.0);
                badge.UnbindProperty(n"tintColor");
                badge.SetTintColor(HDRColor(0.05, 1.0, 0.65, 1.0));
            }
            if saved && record.pinned {
                BuildWidgets.Label(this.metadata, "[ PINNED ]", 32, n"MainColors.Yellow", 0.0, 0.0);
            }
            if active != 0 && record.maxCyberwareCapacity > 0 {
                BuildWidgets.Label(this.metadata, record.GetCapacityText(), 32, n"MainColors.Yellow", 0.0, 0.0);
            }
            let hasTags: Bool = this.metadata.GetNumChildren() > 0;
            BuildWidgets.Place(this.title, 110.0, hasTags ? 20.0 : 46.0);
            BuildWidgets.Place(this.mode, 1630.0, saved ? 32.0 : 65.0);
            this.load.SetVisible(saved);
            this.pin.SetVisible(saved);
            this.actions.SetVisible(saved);
            this.pin.SetText(record.pinned ? "UNPIN" : "PIN");
            let accent: CName = globalView ? n"MainColors.Yellow" : n"MainColors.Blue";
            this.load.SetTextColor(accent);
            this.pin.SetTextColor(accent);
            this.actions.SetTextColor(accent);
            this.columns.RemoveAllChildren();
            this.Layout(active, comparing);
            if saved && active >= 2 {
                this.TableRow("SLOT", "CURRENT V", "SAVED", "EXPECTED", comparing, n"MainColors.Grey", true);
            } else if active != 1 {
                let summary: String = active == 3 ? "EQUIPPED GEAR" : "CYBERWARE CAPACITY    " + ToString(record.cyberwareCapacity) + " / " + ToString(record.maxCyberwareCapacity);
                BuildWidgets.Label(this.columns, summary, 38, n"MainColors.Yellow", 0.0, 0.0);
            }
        } else {
            this.title.SetText(name);
            this.mode.SetText((saved ? (globalView ? "SELECTED BUILD / GLOBAL" : "SELECTED BUILD / THIS SAVE") : "EQUIPPED") + (record.HasExpandedSlots() ? " / MODDED" : ""));
        }
        this.status.SetVisible(saved);
        if saved {
            this.status.SetText(StrUpper(audit.Readiness()));
            this.status.UnbindProperty(n"tintColor");
            this.status.SetTintColor(audit.blocked ? HDRColor(1.0, 0.08, 0.09, 1.0) :
                (audit.isFullyMet ? HDRColor(0.0, 1.0, 0.56, 1.0) : HDRColor(1.0, 0.82, 0.0, 1.0)));
        }
        if !this.wide { this.stats.SetText("BODY " + ToString(record.body) + "    REF " + ToString(record.reflexes) + "    TECH " + ToString(record.technicalAbility)
            + "    INT " + ToString(record.intelligence) + "    COOL " + ToString(record.cool)); }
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


        this.wrapper = listScrollWrapper;
        let scrollArea: ref<inkScrollArea> = new inkScrollArea();
        this.viewport = scrollArea;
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
