// ============================================================================
// Cyberpunk Build Manager - Fullscreen Page View Controller
// Language: Redscript (.reds)
// Path: r6\scripts\CyberpunkBuildManager\UI\BuildManagerPageController.reds
// ============================================================================

module CyberpunkBuildManager.UI

import Codeware.UI.*
import CyberpunkBuildManager.Core.*
import CyberpunkBuildManager.Storage.*

public class BuildManagerPageController extends inkCustomController {
    private let m_listScrollWrapper: wref<inkCanvas>;
    private let m_scrollController: wref<inkScrollController>;
    private let m_listContainer: wref<inkVerticalPanel>;
    private let m_emptyStateText: wref<inkText>;
    private let m_snapshotBtn: ref<CompactButton>;
    private let m_importBtn: ref<CompactButton>;
    private let m_clearAllBtn: ref<CompactButton>;
    private let m_thisSaveTabBtn: ref<CompactButton>;
    private let m_globalTabBtn: ref<CompactButton>;
    private let m_listHeading: wref<inkText>;
    private let m_isGlobalView: Bool;

    private let m_modalOverlay: ref<inkCanvas>;
    private let m_modalTitle: ref<inkText>;
    private let m_modalMessage: ref<inkText>;
    private let m_modalInput: ref<HubTextInput>;
    private let m_modalInputContainer: ref<inkCanvas>;
    private let m_modalTogglesRow: ref<inkHorizontalPanel>;
    private let m_modalWeaponsToggle: ref<CompactButton>;
    private let m_modalQuickhacksToggle: ref<CompactButton>;
    private let m_modalConfirmBtn: ref<CompactButton>;
    private let m_modalForceBtn: ref<CompactButton>;
    private let m_modalForceRow: ref<inkVerticalPanel>;
    private let m_modalCancelBtn: ref<CompactButton>;
    private let m_modalMode: Int32;
    private let m_modalTargetIndex: Int32;
    private let m_modalTargetPreset: ref<BuildPreset>;
    private let m_modalTargetIsGlobal: Bool;
    private let m_modalTargetAudit: ref<BuildPresetAudit>;
    private let m_importedCandidate: ref<BuildPreset>;
    private let m_activeVSnapshot: ref<BuildPreset>;
    private let m_snapshotIncludeWeapons: Bool;
    private let m_snapshotIncludeQuickhacks: Bool;

    private let m_statusText: wref<inkText>;

    // Build Inspector Dock State
    private let m_inspectedPreset: ref<BuildPreset>;
    private let m_selectedCard: ref<PresetListItemController>;
    private let m_inspectorActiveTab: Int32;
    private let m_inspectorBorder: wref<inkRectangle>;
    private let m_inspectorModeTag: wref<inkText>;
    private let m_inspectorTitle: wref<inkText>;
    private let m_inspectorSubTitle: wref<inkText>;
    private let m_inspectorTabOverviewBtn: ref<CompactButton>;
    private let m_inspectorTabPerksBtn: ref<CompactButton>;
    private let m_inspectorTabChromeBtn: ref<CompactButton>;
    private let m_inspectorTabKitBtn: ref<CompactButton>;
    private let m_inspectorContent: wref<inkVerticalPanel>;
    private let m_pageBg: wref<inkRectangle>;

    private let m_compare: Bool;
    private let m_compareButton: ref<CompactButton>;

    protected cb func OnCompareClicked(widget: wref<inkWidget>) {
        this.m_compare = !this.m_compare;
        this.RefreshInspector();
    }

    private let m_preview: ref<BuildPresetAudit>;
    private let m_bodyScroll: wref<inkScrollController>;
    private let m_footer: wref<inkHorizontalPanel>;
    private let m_more: wref<inkCanvas>;
    private let m_menuBox: wref<inkCanvas>;
    private let m_menuPin: ref<CompactButton>;
    private let m_cards: array<ref<PresetListItemController>>;
    private let m_pin: ref<CompactButton>;
    private let m_transfer: ref<CompactButton>;

    private func CreateBody(parent: ref<inkVerticalPanel>) {
        let listScrollWrapper: ref<inkCanvas> = new inkCanvas();
        listScrollWrapper.SetName(n"DetailsScrollWrapper");
        listScrollWrapper.SetSize(Vector2(836.0, 720.0));
        listScrollWrapper.SetInteractive(true);
        listScrollWrapper.Reparent(parent);


        let scrollArea: ref<inkScrollArea> = new inkScrollArea();
        scrollArea.SetName(n"DetailsScrollArea");
        scrollArea.SetAnchor(inkEAnchor.TopLeft);
        scrollArea.SetAnchorPoint(Vector2(0.0, 0.0));
        scrollArea.SetSize(Vector2(810.0, 720.0));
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
        listContainer.SetChildMargin(inkMargin(0.0, 14.0, 0.0, 14.0));
        listContainer.Reparent(scrollArea);
        this.m_inspectorContent = listContainer;

        let sliderArea: ref<inkCanvas> = new inkCanvas();
        sliderArea.SetName(n"DetailsScrollBar");
        sliderArea.SetSize(Vector2(8.0, 720.0));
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
        this.m_bodyScroll = scrollCtrl;

    }

    protected cb func OnCurrentClicked(widget: wref<inkWidget>) {
        if IsDefined(this.m_selectedCard) { this.OnPresetCardSelected(this.m_inspectedPreset, this.m_selectedCard); }
    }

    public func ActivateRow(card: ref<PresetListItemController>, record: ref<BuildPreset>, globalView: Bool, action: Int32) {
        if this.IsModalOpen() || this.m_more.IsVisible() || !ArrayContains(this.m_cards, card) || this.Resolve(record, globalView) < 0 { return; }
        if action == 0 || NotEquals(card, this.m_selectedCard) { this.OnPresetCardSelected(record, card); }
        if action == 1 { this.OnPresetLoadRequested(record); }
        if action == 2 {
            let offset: Float = this.m_scrollController.GetScrollPosition() * MaxF(0.0, Cast<Float>(ArraySize(this.m_cards)) * 240.0 - 1450.0);
            let top: Float = 290.0 + Cast<Float>(ArrayFindFirst(this.m_cards, card)) * 240.0 - offset;
            this.ShowMore(3090.0, ClampF(top + (top > 1070.0 ? -510.0 : 120.0), 180.0, 1250.0), true);
        }
    }

    private func ShowMore(x: Float, y: Float, includePin: Bool) {
        if this.SelectedIndex() < 0 { return; }
        this.m_menuPin.SetVisible(includePin);
        this.m_menuPin.SetText(this.m_inspectedPreset.pinned ? "UNPIN" : "PIN");
        BuildWidgets.Place(this.m_menuBox, x, y);
        this.m_more.SetVisible(true);
    }

    protected cb func OnMoreClicked(widget: wref<inkWidget>) {
        this.ShowMore(1590.0, 870.0, false);
    }

    protected cb func OnDismissMore(evt: ref<inkPointerEvent>) {
        if !evt.IsHandled() && evt.IsAction(n"click") {
            evt.Handle();
            this.m_more.SetVisible(false);
        }
    }

    protected cb func OnRenameClicked(widget: wref<inkWidget>) {
        let i: Int32 = this.SelectedIndex();
        if i >= 0 { this.OnPresetRenameRequested(i, this.m_inspectedPreset.GetPresetName(), this.m_isGlobalView); }
    }

    protected cb func OnTransferClicked(widget: wref<inkWidget>) {
        this.m_more.SetVisible(false);
        let i: Int32 = this.SelectedIndex();
        if i >= 0 {
            if this.m_isGlobalView { this.OnPresetCopyRequested(i); } else { this.OnPresetExportRequested(i); }
        }
    }

    protected cb func OnDeleteClicked(widget: wref<inkWidget>) {
        let i: Int32 = this.SelectedIndex();
        if i >= 0 { this.OnPresetDeleteRequested(i); }
    }

    private func SelectedIndex() -> Int32 {
        return this.Resolve(this.m_inspectedPreset, this.m_selectedGlobal);
    }

    public func CloseLayer() -> Bool {
        if this.IsModalOpen() { this.HideModal(); return true; }
        if this.m_search.IsFocused() { GameInstance.GetInkSystem().SetFocus(null); return true; }
        if this.m_more.IsVisible() { this.m_more.SetVisible(false); return true; }
        return false;
    }

    public func Navigate(evt: ref<inkPointerEvent>) -> Bool {
        if evt.IsHandled() || (!evt.IsAction(n"prior_menu") && !evt.IsAction(n"next_menu")) { return false; }
        if !this.IsModalOpen() && !this.m_search.IsFocused() {
            this.m_inspectorActiveTab = (this.m_inspectorActiveTab + (evt.IsAction(n"next_menu") ? 1 : 3)) % 4;
            this.RefreshInspector();
        }
        evt.Handle();
        return true;
    }

    protected cb func OnCreate() {
        // Fullscreen page container root (leaving 220px for the top heading bar)
        let root: ref<inkCanvas> = new inkCanvas();
        root.SetName(n"BuildManagerRoot");
        root.SetAnchor(inkEAnchor.Fill);
        root.SetMargin(inkMargin(0.0, 220.0, 0.0, 0.0));
        root.SetInteractive(true);

        // Background fader for Ripperdoc clinic screen (default: hidden for native transparent Hub Menu)
        let pageBg: ref<inkRectangle> = new inkRectangle();
        pageBg.SetName(n"PageBackground");
        pageBg.SetAnchor(inkEAnchor.Fill);
        pageBg.SetTintColor(HDRColor(0.035, 0.035, 0.05, 0.98));
        pageBg.SetVisible(false);
        pageBg.Reparent(root);
        this.m_pageBg = pageBg;

        let mainLayout: ref<inkCanvas> = new inkCanvas();
        mainLayout.SetAnchor(inkEAnchor.Fill);
        mainLayout.Reparent(root);
        let sidebar: ref<inkCanvas> = BuildWidgets.Panel(mainLayout, 150.0, 32.0, 890.0, 1740.0);
        BuildWidgets.Label(sidebar, "BUILD PRESETS", 64, n"MainColors.Red", 0.0, 0.0);
        BuildWidgets.Label(sidebar, "Manage, share, and reuse your builds.", 32, n"MainColors.Grey", 0.0, 100.0, true);
        this.m_snapshotBtn = CompactButton.Action(BuildWidgets.Panel(sidebar, 0.0, 210.0, 880.0, 110.0), "SNAPSHOT TO THIS SAVE", 880.0, this, n"OnSnapshotClicked");
        this.m_snapshotBtn.SetFontSize(52);
        this.m_snapshotBtn.SetHeight(110.0);
        this.m_importBtn = CompactButton.Action(BuildWidgets.Panel(sidebar, 0.0, 356.0, 880.0, 110.0), "IMPORT FROM CLIPBOARD", 880.0, this, n"OnImportClicked");
        this.m_importBtn.SetFontSize(52);
        this.m_importBtn.SetHeight(110.0);

        let libraryColumn: ref<inkVerticalPanel> = new inkVerticalPanel();
        BuildWidgets.Place(libraryColumn, 1100.0, 32.0);
        libraryColumn.SetWidth(2590.0);
        libraryColumn.Reparent(mainLayout);
        // Storage Mode Selector: THIS SAVE  /  GLOBAL
        let tabRow: ref<inkHorizontalPanel> = new inkHorizontalPanel();
        tabRow.SetName(n"StorageTabRow");
        tabRow.SetChildMargin(inkMargin(0.0, 0.0, 24.0, 0.0));
        tabRow.SetMargin(inkMargin(0.0, 0.0, 0.0, 20.0));
        tabRow.Reparent(libraryColumn);

        let thisSaveTabBtn: ref<CompactButton> = CompactButton.Create();
        thisSaveTabBtn.SetName(n"ThisSaveTabBtn");
        thisSaveTabBtn.SetText("THIS SAVE");
        thisSaveTabBtn.SetWidth(380.0);
        thisSaveTabBtn.SetHeight(76.0);
        thisSaveTabBtn.SetFontSize(34);
        thisSaveTabBtn.SetTextColor(n"MainColors.Blue");
        thisSaveTabBtn.ToggleAnimations(true);
        thisSaveTabBtn.ToggleSounds(true);
        thisSaveTabBtn.RegisterToCallback(n"OnBtnClick", this, n"OnThisSaveTabClicked");
        thisSaveTabBtn.Reparent(tabRow);
        this.m_thisSaveTabBtn = thisSaveTabBtn;

        let globalTabBtn: ref<CompactButton> = CompactButton.Create();
        globalTabBtn.SetName(n"GlobalTabBtn");
        globalTabBtn.SetText("GLOBAL (CROSS-SAVE)");
        globalTabBtn.SetWidth(520.0);
        globalTabBtn.SetHeight(76.0);
        globalTabBtn.SetFontSize(34);
        globalTabBtn.SetTextColor(n"MainColors.Grey");
        globalTabBtn.ToggleAnimations(true);
        globalTabBtn.ToggleSounds(true);
        globalTabBtn.RegisterToCallback(n"OnBtnClick", this, n"OnGlobalTabClicked");
        globalTabBtn.Reparent(tabRow);
        this.m_globalTabBtn = globalTabBtn;

        let inspectorBox: ref<inkCanvas> = new inkCanvas();
        inspectorBox.SetName(n"InspectorBox");
        inspectorBox.SetSize(Vector2(890.0, 1160.0));
        BuildWidgets.Place(inspectorBox, 0.0, 540.0);
        inspectorBox.Reparent(sidebar);

        let insBg: ref<inkRectangle> = new inkRectangle();
        insBg.SetName(n"InspectorBg");
        insBg.SetAnchor(inkEAnchor.Fill);
        insBg.SetSize(Vector2(890.0, 1160.0));
        insBg.SetOpacity(0.85);
        insBg.SetStyle(r"base\\gameplay\\gui\\common\\dialogs_popups.inkstyle");
        insBg.BindProperty(n"tintColor", n"Popup.faderColor");
        insBg.Reparent(inspectorBox);

        let insBorder: ref<inkRectangle> = new inkRectangle();
        insBorder.SetName(n"InspectorBorder");
        insBorder.SetAnchor(inkEAnchor.TopLeft);
        insBorder.SetAnchorPoint(Vector2(0.0, 0.0));
        insBorder.SetSize(Vector2(8.0, 1160.0));
        insBorder.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        insBorder.BindProperty(n"tintColor", n"MainColors.Red");
        insBorder.Reparent(inspectorBox);
        this.m_inspectorBorder = insBorder;

        let insMain: ref<inkVerticalPanel> = new inkVerticalPanel();
        insMain.SetName(n"InspectorMain");
        insMain.SetAnchor(inkEAnchor.TopLeft);
        insMain.SetMargin(inkMargin(24.0, 18.0, 20.0, 18.0));
        insMain.SetChildMargin(inkMargin(0.0, 4.0, 0.0, 4.0));
        insMain.Reparent(inspectorBox);

        // Header Line 1: Mode Tag ([ CURRENT V ] or [ SAVED BUILD ])
        let modeTag: ref<inkText> = new inkText();
        modeTag.SetName(n"InspectorModeTag");
        modeTag.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        modeTag.SetFontStyle(n"Bold");
        modeTag.SetFontSize(32);
        modeTag.SetLetterCase(textLetterCase.UpperCase);
        modeTag.SetText("[ CURRENT V ]");
        modeTag.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        modeTag.BindProperty(n"tintColor", n"MainColors.Red");
        modeTag.Reparent(insMain);
        this.m_inspectorModeTag = modeTag;

        // Header Line 2: Inspected Title (Name of Active V or Preset Name)
        let insTitle: ref<inkText> = new inkText();
        insTitle.SetName(n"InspectorTitle");
        insTitle.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        insTitle.SetFontStyle(n"Bold");
        insTitle.SetFontSize(42);
        insTitle.SetWrapping(true, 1860.0);
        insTitle.SetText("CURRENT V");
        insTitle.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        insTitle.BindProperty(n"tintColor", n"MainColors.White");
        insTitle.Reparent(insMain);
        this.m_inspectorTitle = insTitle;

        // Header Line 3: Subtitle / Capacity & Timestamp
        let insSubTitle: ref<inkText> = new inkText();
        insSubTitle.SetName(n"InspectorSubTitle");
        insSubTitle.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        insSubTitle.SetFontStyle(n"Medium");
        insSubTitle.SetFontSize(26);
        insSubTitle.SetText("Equipped now");
        insSubTitle.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        insSubTitle.BindProperty(n"tintColor", n"MainColors.Yellow");
        insSubTitle.Reparent(insMain);
        this.m_inspectorSubTitle = insSubTitle;

        // Inspector tabs
        let tabBar: ref<inkHorizontalPanel> = new inkHorizontalPanel();
        tabBar.SetName(n"InspectorTabBar");
        tabBar.SetMargin(inkMargin(0.0, 10.0, 0.0, 12.0));
        tabBar.SetChildMargin(inkMargin(0.0, 0.0, 6.0, 0.0));
        tabBar.Reparent(insMain);

        let tabOverviewBtn: ref<CompactButton> = CompactButton.Create();
        tabOverviewBtn.SetName(n"TabOverviewBtn");
        tabOverviewBtn.SetText("OVERVIEW");
        tabOverviewBtn.SetWidth(340.0);
        tabOverviewBtn.SetHeight(52.0);
        tabOverviewBtn.SetFontSize(32);
        tabOverviewBtn.SetTextColor(n"MainColors.Red");
        tabOverviewBtn.ToggleAnimations(true);
        tabOverviewBtn.ToggleSounds(true);
        tabOverviewBtn.RegisterToCallback(n"OnBtnClick", this, n"OnTabOverviewClicked");
        tabOverviewBtn.Reparent(tabBar);
        this.m_inspectorTabOverviewBtn = tabOverviewBtn;

        let tabPerksBtn: ref<CompactButton> = CompactButton.Create();
        tabPerksBtn.SetName(n"TabPerksBtn");
        tabPerksBtn.SetText("PERKS");
        tabPerksBtn.SetWidth(340.0);
        tabPerksBtn.SetHeight(52.0);
        tabPerksBtn.SetFontSize(32);
        tabPerksBtn.SetTextColor(n"MainColors.Grey");
        tabPerksBtn.ToggleAnimations(true);
        tabPerksBtn.ToggleSounds(true);
        tabPerksBtn.RegisterToCallback(n"OnBtnClick", this, n"OnTabPerksClicked");
        tabPerksBtn.Reparent(tabBar);
        this.m_inspectorTabPerksBtn = tabPerksBtn;

        let tabChromeBtn: ref<CompactButton> = CompactButton.Create();
        tabChromeBtn.SetName(n"TabChromeBtn");
        tabChromeBtn.SetText("CYBERWARE");
        tabChromeBtn.SetWidth(340.0);
        tabChromeBtn.SetHeight(52.0);
        tabChromeBtn.SetFontSize(32);
        tabChromeBtn.SetTextColor(n"MainColors.Grey");
        tabChromeBtn.ToggleAnimations(true);
        tabChromeBtn.ToggleSounds(true);
        tabChromeBtn.RegisterToCallback(n"OnBtnClick", this, n"OnTabChromeClicked");
        tabChromeBtn.Reparent(tabBar);
        this.m_inspectorTabChromeBtn = tabChromeBtn;

        let tabKitBtn: ref<CompactButton> = CompactButton.Create();
        tabKitBtn.SetName(n"TabKitBtn");
        tabKitBtn.SetText("EQUIPMENT");
        tabKitBtn.SetWidth(340.0);
        tabKitBtn.SetHeight(52.0);
        tabKitBtn.SetFontSize(32);
        tabKitBtn.SetTextColor(n"MainColors.Grey");
        tabKitBtn.ToggleAnimations(true);
        tabKitBtn.ToggleSounds(true);
        tabKitBtn.RegisterToCallback(n"OnBtnClick", this, n"OnTabKitClicked");
        tabKitBtn.Reparent(tabBar);
        this.m_inspectorTabKitBtn = tabKitBtn;

        this.m_compareButton = CompactButton.Action(tabBar, "COMPARE OFF", 400.0, this, n"OnCompareClicked");
        this.CreateBody(insMain);
        let footer: ref<inkHorizontalPanel> = new inkHorizontalPanel();
        footer.Reparent(insMain);
        this.m_footer = footer;
        CompactButton.Action(footer, "LOAD BUILD", 400.0, this, n"OnInspectorLoadClicked");
        this.m_pin = CompactButton.Action(footer, "PIN", 280.0, this, n"OnPinClicked");
        CompactButton.Action(footer, "MORE", 280.0, this, n"OnMoreClicked");
        let filters: ref<inkHorizontalPanel> = new inkHorizontalPanel();
        filters.SetMargin(inkMargin(2460.0, 32.0, 0.0, 0.0));
        filters.SetChildMargin(inkMargin(0.0, 0.0, 12.0, 0.0));
        filters.Reparent(mainLayout);
        let field: ref<inkCanvas> = new inkCanvas();
        field.SetSize(Vector2(560.0, 84.0));
        field.Reparent(filters);
        this.m_search = HubTextInput.Create();
        this.m_search.SetWidth(550.0);
        this.m_search.SetDefaultText("SEARCH BUILDS AND GEAR");
        this.m_search.SetMaxLength(48);
        this.m_search.Reparent(field);
        this.m_search.RegisterToCallback(n"OnInput", this, n"OnSearchInput");
        this.m_clearSearch = CompactButton.Action(filters, "CLEAR", 160.0, this, n"OnClearSearch");
        this.m_sort = CompactButton.Action(filters, "SORT: RECENT", 440.0, this, n"OnSort");

        // Header for presets column
        let listHeading: ref<inkText> = new inkText();
        listHeading.SetName(n"ListHeading");
        listHeading.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        listHeading.SetFontStyle(n"Bold");
        listHeading.SetFontSize(40);
        listHeading.SetLetterCase(textLetterCase.UpperCase);
        listHeading.SetText("Saved Loadouts (This Save)");
        listHeading.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        listHeading.BindProperty(n"tintColor", n"MainColors.White");
        listHeading.SetMargin(inkMargin(0.0, 8.0, 0.0, 18.0));
        listHeading.Reparent(libraryColumn);
        this.m_listHeading = listHeading;

        // Scrollable viewport for preset item rows (keeps presets 8..50 reachable)
        let listScrollWrapper: ref<inkCanvas> = new inkCanvas();
        listScrollWrapper.SetName(n"ListScrollWrapper");
        listScrollWrapper.SetSize(Vector2(2590.0, 1450.0));
        listScrollWrapper.SetInteractive(true);
        listScrollWrapper.Reparent(libraryColumn);
        this.m_listScrollWrapper = listScrollWrapper;

        let scrollArea: ref<inkScrollArea> = new inkScrollArea();
        scrollArea.SetName(n"ListScrollArea");
        scrollArea.SetAnchor(inkEAnchor.TopLeft);
        scrollArea.SetAnchorPoint(Vector2(0.0, 0.0));
        scrollArea.SetSize(Vector2(2560.0, 1450.0));
        scrollArea.SetFitToContentDirection(inkFitToContentDirection.Horizontal);
        scrollArea.SetConstrainContentPosition(true);
        scrollArea.SetUseInternalMask(true);
        scrollArea.SetInteractive(true);
        scrollArea.Reparent(listScrollWrapper);

        let listContainer: ref<inkVerticalPanel> = new inkVerticalPanel();
        listContainer.SetName(n"ListContainer");
        listContainer.SetFitToContent(true);
        listContainer.SetAnchor(inkEAnchor.TopLeft);
        listContainer.SetAnchorPoint(Vector2(0.0, 0.0));
        listContainer.SetChildMargin(inkMargin(0.0, 14.0, 0.0, 14.0));
        listContainer.Reparent(scrollArea);
        this.m_listContainer = listContainer;

        let sliderArea: ref<inkCanvas> = new inkCanvas();
        sliderArea.SetName(n"ListScrollBar");
        sliderArea.SetSize(Vector2(8.0, 1450.0));
        sliderArea.SetAnchor(inkEAnchor.TopRight);
        sliderArea.SetAnchorPoint(Vector2(1.0, 0.0));
        let sliderHandle: ref<inkRectangle> = new inkRectangle();
        sliderHandle.SetName(n"ListScrollHandle");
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
        this.m_scrollController = scrollCtrl;

        // Empty state label
        let emptyText: ref<inkText> = new inkText();
        emptyText.SetName(n"EmptyStateText");
        emptyText.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        emptyText.SetFontStyle(n"Italic");
        emptyText.SetFontSize(30);
        emptyText.SetText("No saved presets yet.\nClick 'SNAPSHOT CURRENT BUILD' to save your active build.");
        emptyText.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        emptyText.BindProperty(n"tintColor", n"MainColors.Grey");
        emptyText.SetWrapping(true, 1250.0);
        emptyText.Reparent(libraryColumn);
        this.m_emptyStateText = emptyText;

        let danger: ref<inkCanvas> = BuildWidgets.Panel(mainLayout, 3400.0, 1700.0, 280.0, 66.0);
        this.m_clearAllBtn = CompactButton.Action(danger, "CLEAR ALL", 280.0, this, n"OnClearAllClicked");
        this.m_clearAllBtn.SetTextColor(n"MainColors.Red");
        this.m_clearAllBtn.SetHeight(66.0);
        let statusText: ref<inkText> = new inkText();
        statusText.SetName(n"StatusFeedbackText");
        statusText.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        statusText.SetFontStyle(n"Bold");
        statusText.SetFontSize(32);
        statusText.SetWrapping(true, 2200.0);
        statusText.SetMargin(inkMargin(0.0, 16.0, 0.0, 0.0));
        statusText.SetText("");
        statusText.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        statusText.BindProperty(n"tintColor", n"MainColors.Blue");
        statusText.SetVisible(false);
        BuildWidgets.Place(statusText, 1100.0, 1700.0);
        statusText.Reparent(mainLayout);
        this.m_statusText = statusText;

        let shield: ref<inkCanvas> = new inkCanvas();
        shield.SetAnchor(inkEAnchor.Fill);
        shield.SetInteractive(true);
        shield.SetVisible(false);
        shield.Reparent(root);
        this.m_more = shield;
        let outside: ref<inkRectangle> = BuildWidgets.Rect(shield, 0.0, 0.0, 3840.0, 1940.0, HDRColor(0.0, 0.0, 0.0, 0.30));
        outside.SetInteractive(true);
        outside.RegisterToCallback(n"OnRelease", this, n"OnDismissMore");
        this.m_menuBox = BuildWidgets.Panel(shield, 0.0, 0.0, 520.0, 550.0);
        this.m_menuBox.SetInteractive(true);
        BuildWidgets.Rect(this.m_menuBox, 0.0, 0.0, 520.0, 550.0, HDRColor(0.04, 0.006, 0.012, 0.99));
        let more: ref<inkVerticalPanel> = new inkVerticalPanel();
        BuildWidgets.Place(more, 20.0, 18.0);
        more.SetChildMargin(inkMargin(0.0, 0.0, 0.0, 10.0));
        more.Reparent(this.m_menuBox);
        this.m_menuPin = CompactButton.Action(more, "PIN", 480.0, this, n"OnPinClicked");
        CompactButton.Action(more, "OVERWRITE", 480.0, this, n"OnOverwriteClicked");
        CompactButton.Action(more, "RENAME", 480.0, this, n"OnRenameClicked");
        CompactButton.Action(more, "COPY CODE", 480.0, this, n"OnInspectorCopyCodeClicked");
        this.m_transfer = CompactButton.Action(more, "EXPORT", 480.0, this, n"OnTransferClicked");
        CompactButton.Action(more, "DELETE", 480.0, this, n"OnDeleteClicked").SetTextColor(n"MainColors.Red");

        // --- MODAL DIALOG OVERLAY (Confirmations, Naming, Renaming) ---
        let modalOverlay: ref<inkCanvas> = new inkCanvas();
        modalOverlay.SetName(n"ModalOverlay");
        modalOverlay.SetAnchor(inkEAnchor.Fill);
        modalOverlay.SetInteractive(true);
        modalOverlay.SetVisible(false);
        modalOverlay.Reparent(root);
        this.m_modalOverlay = modalOverlay;

        // Dark dimming backdrop
        let fader: ref<inkRectangle> = new inkRectangle();
        fader.SetName(n"ModalFader");
        fader.SetAnchor(inkEAnchor.Fill);
        fader.SetOpacity(0.88);
        fader.SetStyle(r"base\\gameplay\\gui\\common\\dialogs_popups.inkstyle");
        fader.BindProperty(n"tintColor", n"Popup.faderColor");
        fader.SetInteractive(true);
        fader.Reparent(modalOverlay);

        // Centered Dialog Frame Box
        let modalBox: ref<inkCanvas> = new inkCanvas();
        modalBox.SetName(n"ModalBox");
        modalBox.SetAnchor(inkEAnchor.Centered);
        modalBox.SetAnchorPoint(Vector2(0.5, 0.5));
        modalBox.SetSize(Vector2(1400.0, 820.0));
        modalBox.SetInteractive(true);
        modalBox.Reparent(modalOverlay);

        let boxBg: ref<inkRectangle> = new inkRectangle();
        boxBg.SetName(n"BoxBg");
        boxBg.SetAnchor(inkEAnchor.Fill);
        boxBg.SetOpacity(0.95);
        boxBg.SetStyle(r"base\\gameplay\\gui\\common\\dialogs_popups.inkstyle");
        boxBg.BindProperty(n"tintColor", n"Popup.faderColor");
        boxBg.Reparent(modalBox);

        // Accent borders
        let topBorder: ref<inkRectangle> = new inkRectangle();
        topBorder.SetName(n"TopBorder");
        topBorder.SetAnchor(inkEAnchor.TopLeft);
        topBorder.SetSize(Vector2(1400.0, 6.0));
        topBorder.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        topBorder.BindProperty(n"tintColor", n"MainColors.Red");
        topBorder.Reparent(modalBox);

        let leftBorder: ref<inkRectangle> = new inkRectangle();
        leftBorder.SetName(n"LeftBorder");
        leftBorder.SetAnchor(inkEAnchor.TopLeft);
        leftBorder.SetSize(Vector2(6.0, 820.0));
        leftBorder.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        leftBorder.BindProperty(n"tintColor", n"MainColors.Red");
        leftBorder.Reparent(modalBox);

        // Content Layout inside Modal Box
        let modalContent: ref<inkVerticalPanel> = new inkVerticalPanel();
        modalContent.SetName(n"ModalContent");
        modalContent.SetAnchor(inkEAnchor.TopLeft);
        modalContent.SetMargin(inkMargin(60.0, 36.0, 60.0, 32.0));
        modalContent.SetChildMargin(inkMargin(0.0, 10.0, 0.0, 10.0));
        modalContent.Reparent(modalBox);

        let modalTitle: ref<inkText> = new inkText();
        modalTitle.SetName(n"ModalTitle");
        modalTitle.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        modalTitle.SetFontStyle(n"Bold");
        modalTitle.SetFontSize(46);
        modalTitle.SetLetterCase(textLetterCase.UpperCase);
        modalTitle.SetText("CONFIRMATION");
        modalTitle.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        modalTitle.BindProperty(n"tintColor", n"MainColors.Red");
        modalTitle.Reparent(modalContent);
        this.m_modalTitle = modalTitle;

        let modalMessage: ref<inkText> = new inkText();
        modalMessage.SetName(n"ModalMessage");
        modalMessage.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        modalMessage.SetFontStyle(n"Medium");
        modalMessage.SetFontSize(26);
        modalMessage.SetWrapping(true, 1280.0);
        modalMessage.SetText("Message goes here");
        modalMessage.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        modalMessage.BindProperty(n"tintColor", n"MainColors.White");
        modalMessage.Reparent(modalContent);
        this.m_modalMessage = modalMessage;

        // Text input field for Naming and Renaming
        let inputContainer: ref<inkCanvas> = new inkCanvas();
        inputContainer.SetName(n"InputContainer");
        inputContainer.SetSize(Vector2(1280.0, 80.0));
        inputContainer.SetMargin(inkMargin(0.0, 8.0, 0.0, 8.0));
        inputContainer.Reparent(modalContent);

        let modalInput: ref<HubTextInput> = HubTextInput.Create();
        modalInput.SetName(n"ModalTextInput");
        modalInput.SetWidth(1280.0);
        modalInput.SetMaxLength(24);
        modalInput.Reparent(inputContainer);
        this.m_modalInput = modalInput;
        this.m_modalInputContainer = inputContainer;

        // Snapshot Options Toggles Row (Weapons and Cyberdeck Quickhacks)
        let togglesRow: ref<inkHorizontalPanel> = new inkHorizontalPanel();
        togglesRow.SetName(n"SnapshotTogglesRow");
        togglesRow.SetMargin(inkMargin(0.0, 10.0, 0.0, 10.0));
        togglesRow.SetChildMargin(inkMargin(0.0, 0.0, 24.0, 0.0));
        togglesRow.SetVisible(false);
        togglesRow.Reparent(modalContent);
        this.m_modalTogglesRow = togglesRow;

        let weaponsToggle: ref<CompactButton> = CompactButton.Create();
        weaponsToggle.SetName(n"ModalWeaponsToggle");
        weaponsToggle.SetText("[X] INCLUDE WEAPONS & GADGETS");
        weaponsToggle.SetWidth(628.0);
        weaponsToggle.SetHeight(64.0);
        weaponsToggle.SetFontSize(24);
        weaponsToggle.SetTextColor(n"MainColors.Blue");
        weaponsToggle.ToggleAnimations(true);
        weaponsToggle.ToggleSounds(true);
        weaponsToggle.RegisterToCallback(n"OnBtnClick", this, n"OnWeaponsToggleClicked");
        weaponsToggle.Reparent(togglesRow);
        this.m_modalWeaponsToggle = weaponsToggle;

        let quickhacksToggle: ref<CompactButton> = CompactButton.Create();
        quickhacksToggle.SetName(n"ModalQuickhacksToggle");
        quickhacksToggle.SetText("[X] INCLUDE QUICKHACKS");
        quickhacksToggle.SetWidth(628.0);
        quickhacksToggle.SetHeight(64.0);
        quickhacksToggle.SetFontSize(24);
        quickhacksToggle.SetTextColor(n"MainColors.Blue");
        quickhacksToggle.ToggleAnimations(true);
        quickhacksToggle.ToggleSounds(true);
        quickhacksToggle.RegisterToCallback(n"OnBtnClick", this, n"OnQuickhacksToggleClicked");
        quickhacksToggle.Reparent(togglesRow);
        this.m_modalQuickhacksToggle = quickhacksToggle;

        // Modal Action Buttons Row (Primary: Standard Load / Confirm & Cancel)
        let modalBtnRow: ref<inkHorizontalPanel> = new inkHorizontalPanel();
        modalBtnRow.SetName(n"ModalBtnRow");
        modalBtnRow.SetMargin(inkMargin(0.0, 16.0, 0.0, 0.0));
        modalBtnRow.SetChildMargin(inkMargin(0.0, 0.0, 24.0, 0.0));
        modalBtnRow.Reparent(modalContent);

        let confirmBtn: ref<CompactButton> = CompactButton.Create();
        confirmBtn.SetName(n"ModalConfirmBtn");
        confirmBtn.SetText("CONFIRM");
        confirmBtn.SetWidth(440.0);
        confirmBtn.SetHeight(74.0);
        confirmBtn.SetFontSize(30);
        confirmBtn.SetTextColor(n"MainColors.Red");
        confirmBtn.ToggleAnimations(true);
        confirmBtn.ToggleSounds(true);
        confirmBtn.RegisterToCallback(n"OnBtnClick", this, n"OnModalConfirmClicked");
        confirmBtn.Reparent(modalBtnRow);
        this.m_modalConfirmBtn = confirmBtn;

        let cancelBtn: ref<CompactButton> = CompactButton.Create();
        cancelBtn.SetName(n"ModalCancelBtn");
        cancelBtn.SetText("CANCEL");
        cancelBtn.SetWidth(250.0);
        cancelBtn.SetHeight(74.0);
        cancelBtn.SetFontSize(30);
        cancelBtn.SetTextColor(n"MainColors.Grey");
        cancelBtn.ToggleAnimations(true);
        cancelBtn.ToggleSounds(true);
        cancelBtn.RegisterToCallback(n"OnBtnClick", this, n"OnModalCancelClicked");
        cancelBtn.Reparent(modalBtnRow);
        this.m_modalCancelBtn = cancelBtn;

        // Force Load Sub-Footer Zone (Demoted danger zone in audit view)
        let forceRow: ref<inkVerticalPanel> = new inkVerticalPanel();
        forceRow.SetName(n"ModalForceRow");
        forceRow.SetMargin(inkMargin(0.0, 14.0, 0.0, 0.0));
        forceRow.SetVisible(false);
        forceRow.Reparent(modalContent);
        this.m_modalForceRow = forceRow;

        let forceDivider: ref<inkRectangle> = new inkRectangle();
        forceDivider.SetName(n"ModalForceDivider");
        forceDivider.SetSize(Vector2(1280.0, 2.0));
        forceDivider.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        forceDivider.BindProperty(n"tintColor", n"MainColors.Grey");
        forceDivider.SetOpacity(0.40);
        forceDivider.Reparent(forceRow);

        let forceActionRow: ref<inkHorizontalPanel> = new inkHorizontalPanel();
        forceActionRow.SetName(n"ModalForceActionRow");
        forceActionRow.SetMargin(inkMargin(0.0, 12.0, 0.0, 0.0));
        forceActionRow.SetChildMargin(inkMargin(0.0, 0.0, 20.0, 0.0));
        forceActionRow.Reparent(forceRow);

        let forceLabel: ref<inkText> = new inkText();
        forceLabel.SetName(n"ModalForceLabel");
        forceLabel.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        forceLabel.SetFontStyle(n"Medium");
        forceLabel.SetFontSize(24);
        forceLabel.SetText("Missing points or items?");
        forceLabel.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        forceLabel.BindProperty(n"tintColor", n"MainColors.Grey");
        forceLabel.SetMargin(inkMargin(0.0, 18.0, 0.0, 0.0));
        forceLabel.Reparent(forceActionRow);

        let forceBtn: ref<CompactButton> = CompactButton.Create();
        forceBtn.SetName(n"ModalForceBtn");
        forceBtn.SetText("FORCE LOAD (AUTO-GRANT)");
        forceBtn.SetWidth(470.0);
        forceBtn.SetHeight(70.0);
        forceBtn.SetFontSize(26);
        forceBtn.SetTextColor(n"MainColors.Red");
        forceBtn.ToggleAnimations(true);
        forceBtn.ToggleSounds(true);
        forceBtn.RegisterToCallback(n"OnBtnClick", this, n"OnModalForceClicked");
        forceBtn.Reparent(forceActionRow);
        this.m_modalForceBtn = forceBtn;

        this.SetRootWidget(root);
    }

    // ========================================================================
    // BUILD INSPECTOR DOCK METHODS & EVENT HANDLERS
    // ========================================================================

    // Mini-Tab Navigation Callbacks
    protected cb func OnTabOverviewClicked(widget: wref<inkWidget>) {
        this.m_inspectorActiveTab = 0;
        this.RefreshInspector();
    }

    protected cb func OnTabPerksClicked(widget: wref<inkWidget>) {
        this.m_inspectorActiveTab = 1;
        this.RefreshInspector();
    }

    protected cb func OnTabChromeClicked(widget: wref<inkWidget>) {
        this.m_inspectorActiveTab = 2;
        this.RefreshInspector();
    }

    protected cb func OnTabKitClicked(widget: wref<inkWidget>) {
        this.m_inspectorActiveTab = 3;
        this.RefreshInspector();
    }

    // Direct Load from Inspector Dock
    protected cb func OnInspectorLoadClicked(widget: wref<inkWidget>) {
        if this.SelectedIndex() >= 0 {
            this.OnPresetLoadRequested(this.m_inspectedPreset);
        }
    }

    // Preset Card Selection Callback (Hooked from PresetListItemController)
    private let m_selectedGlobal: Bool;
    private let m_confirmedData: String;

    public func Resolve(record: ref<BuildPreset>, globalView: Bool) -> Int32 {
        let system: ref<BuildPresetSystem> = BuildPresetSystem.GetInstance(GetGameInstance());
        if !IsDefined(record) || !IsDefined(system) || NotEquals(globalView, this.m_isGlobalView) { return -1; }
        let records: array<ref<BuildPreset>> = globalView ? system.GetGlobalPresets() : system.GetPresets();
        let i: Int32 = 0;
        while i < ArraySize(records) {
            if Equals(records[i], record) { return i; }
            i += 1;
        }
        return -1;
    }

    private func LibraryContents() -> String {
        let system: ref<BuildPresetSystem> = BuildPresetSystem.GetInstance(GetGameInstance());
        let rows: array<ref<BuildPreset>> = this.m_isGlobalView ? system.GetGlobalPresets() : system.GetPresets();
        let result: String = "";
        for row in rows {
            let data: String = row.SerializeToString();
            result += ToString(StrLen(data)) + ":" + data;
        }
        return result;
    }

    private func OpenDialog() {
        this.m_more.SetVisible(false);
        if this.m_search.IsFocused() { GameInstance.GetInkSystem().SetFocus(null); }
        this.m_modalTargetIsGlobal = this.m_isGlobalView;
        if this.m_modalMode == 5 { this.m_confirmedData = this.LibraryContents(); }
        if this.m_modalMode == 2 || this.m_modalMode == 3 || this.m_modalMode == 4 || this.m_modalMode == 8 {
            this.m_modalTargetPreset = this.m_inspectedPreset;
            if this.Resolve(this.m_modalTargetPreset, this.m_selectedGlobal) < 0 { this.HideModal(); return; }
            this.m_confirmedData = this.m_modalTargetPreset.SerializeToString();
        }
        this.m_modalOverlay.SetVisible(true);
    }

    public func OnPresetCardSelected(preset: ref<BuildPreset>, card: ref<PresetListItemController>) {
        let player: ref<PlayerPuppet> = this.GetPlayer();
        if Equals(this.m_selectedCard, card) {
            // Deselect card and revert to Active Character telemetry
            card.SetSelected(false);
            this.m_inspectedPreset = null;
            this.m_selectedCard = null;
            if IsDefined(player) {
                GameObject.PlaySoundEvent(player, n"ui_menu_item_close");
            }
        } else {
            // Deselect previous card if any
            if IsDefined(this.m_selectedCard) {
                this.m_selectedCard.SetSelected(false);
            }
            this.m_selectedGlobal = this.m_isGlobalView;
            this.m_selectedCard = card;
            this.m_inspectedPreset = preset;
            card.SetSelected(true);
            if IsDefined(player) {
                GameObject.PlaySoundEvent(player, n"ui_menu_item_select");
            }
        }
        this.RefreshInspector();
    }

    private let m_previewRecord: ref<BuildPreset>;
    private let m_scrollTab: Int32;
    private let m_positions: array<Float>;

    // A view change is cheap. Only selection and data changes invalidate the audit.
    private func PrepareInspector(player: ref<PlayerPuppet>) {
        if NotEquals(this.m_previewRecord, this.m_inspectedPreset) {
            this.m_previewRecord = this.m_inspectedPreset;
            this.m_activeVSnapshot = null;
            this.m_preview = null;
            ArrayClear(this.m_positions);
        }
        if !IsDefined(this.m_activeVSnapshot) {
            this.m_activeVSnapshot = BuildPresetManager.TakeSnapshot(player, "Current V", true, true);
        }
        if IsDefined(this.m_inspectedPreset) && !IsDefined(this.m_preview) {
            this.m_preview = BuildPresetManager.AuditPreset(player, this.m_inspectedPreset);
        }
        if ArraySize(this.m_positions) == 0 {
            ArrayResize(this.m_positions, 4);
        } else if IsDefined(this.m_bodyScroll) {
            this.m_positions[this.m_scrollTab] = this.m_bodyScroll.GetScrollPosition();
        }
        this.m_scrollTab = this.m_inspectorActiveTab;
    }

    public func RefreshInspector() {
        if !IsDefined(this.m_inspectorContent) {
            return;
        }

        let player: ref<PlayerPuppet> = this.GetPlayer();
        if !IsDefined(player) {
            return;
        }

        let devData: ref<PlayerDevelopmentData> = PlayerDevelopmentSystem.GetData(player);
        if !IsDefined(devData) {
            return;
        }

        if this.SelectedIndex() < 0 { this.m_inspectedPreset = null; }
        this.PrepareInspector(player);
        this.m_footer.SetVisible(IsDefined(this.m_inspectedPreset));
        this.m_more.SetVisible(false);
        this.m_transfer.SetText(this.m_isGlobalView ? "COPY TO SAVE" : "EXPORT");
        this.m_inspectorContent.RemoveAllChildren();

        let targetPreset: ref<BuildPreset>;
        let isInspectingV: Bool = false;

        if IsDefined(this.m_inspectedPreset) {
            targetPreset = this.m_inspectedPreset;
            this.m_pin.SetText(targetPreset.pinned ? "UNPIN" : "PIN");
        } else {
            targetPreset = this.m_activeVSnapshot;
            isInspectingV = true;
        }

        if !IsDefined(targetPreset) {
            return;
        }

        let themeColor: CName = n"MainColors.Blue";
        this.m_inspectorBorder.BindProperty(n"tintColor", themeColor);
        this.m_inspectorTitle.SetText(isInspectingV ? "CURRENT V" : targetPreset.GetPresetName());
        if isInspectingV {
            this.m_inspectorModeTag.SetText(targetPreset.HasExpandedSlots() ? "EQUIPPED / MODDED" : "EQUIPPED");
            this.m_inspectorModeTag.BindProperty(n"tintColor", themeColor);
            this.m_inspectorSubTitle.SetText(targetPreset.GetCapacityText());
        }
        this.m_compareButton.SetVisible(!isInspectingV);
        if isInspectingV { this.m_compare = false; }
        this.m_compareButton.SetText(this.m_compare ? "COMPARE ON" : "COMPARE OFF");
        if !isInspectingV {
            this.m_inspectorModeTag.SetText((this.m_isGlobalView ? "GLOBAL" : "THIS SAVE") + (targetPreset.HasExpandedSlots() ? " / MODDED" : "") + "    STANDARD LOAD / " + this.m_preview.Readiness());
            this.m_inspectorModeTag.BindProperty(n"tintColor", this.m_preview.blocked ? n"MainColors.Red" : (this.m_preview.isFullyMet ? n"MainColors.Blue" : n"MainColors.Yellow"));
            this.m_inspectorSubTitle.SetWrapping(true, 1860.0);
            this.m_inspectorSubTitle.SetText(this.m_preview.isFullyMet ? "All managed targets available" : this.m_preview.Reasons());
        }

        // Highlight Active Mini-Tab Button
        let activeColor: CName = n"MainColors.Blue";

        this.m_inspectorTabOverviewBtn.SetTextColor((this.m_inspectorActiveTab == 0) ? activeColor : n"MainColors.Grey");
        this.m_inspectorTabPerksBtn.SetTextColor((this.m_inspectorActiveTab == 1) ? activeColor : n"MainColors.Grey");
        this.m_inspectorTabChromeBtn.SetTextColor((this.m_inspectorActiveTab == 2) ? activeColor : n"MainColors.Grey");
        this.m_inspectorTabKitBtn.SetTextColor((this.m_inspectorActiveTab == 3) ? activeColor : n"MainColors.Grey");

        switch this.m_inspectorActiveTab {
            case 0:
                this.RenderInspectorOverview(targetPreset, isInspectingV, themeColor);
                break;
            case 1:
                this.RenderInspectorPerks(targetPreset, devData, themeColor);
                break;
            case 2:
                this.RenderInspectorChrome(targetPreset, themeColor);
                break;
            case 3:
                this.RenderInspectorKit(targetPreset, themeColor);
                break;
            default:
                this.RenderInspectorOverview(targetPreset, isInspectingV, themeColor);
                break;
        };
        this.m_bodyScroll.SetScrollPosition(this.m_positions[this.m_scrollTab]);
    }

    private func AddInspectorLabel(text: String, fontSize: Int32, fontStyle: CName, colorProp: CName, opt isUpper: Bool) -> ref<inkText> {
        let txt: ref<inkText> = new inkText();
        txt.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        txt.SetFontStyle(fontStyle);
        txt.SetFontSize(fontSize);
        if isUpper {
            txt.SetLetterCase(textLetterCase.UpperCase);
        }
        txt.SetWrapping(true, 1860.0);
        txt.SetText(text);
        txt.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        txt.BindProperty(n"tintColor", colorProp);
        txt.Reparent(this.m_inspectorContent);
        return txt;
    }

    private func AddInspectorSpacer(height: Float) -> Void {
        let spacer: ref<inkCanvas> = new inkCanvas();
        spacer.SetSize(Vector2(600.0, height));
        spacer.Reparent(this.m_inspectorContent);
    }

    private func ValueLine(title: String, saved: Int32, current: Int32) {
        let changed: Bool = this.m_compare && saved != current;
        let text: String = title + "    " + ToString(saved);
        if changed {
            text = title + "    Current V " + ToString(current) + "    Saved " + ToString(saved);
            text += "    Expected " + ToString(this.m_preview.blocked ? current : saved);
        }
        this.AddInspectorLabel(text, 34, n"Medium", changed ? n"MainColors.Blue" : n"MainColors.White");
    }

    private func AttributeBar(title: String, saved: Int32, current: Int32) {
        this.ValueLine(title, saved, current);
        let track: ref<inkCanvas> = new inkCanvas();
        track.SetSize(Vector2(1200.0, 12.0));
        track.SetMargin(inkMargin(0.0, 0.0, 0.0, 16.0));
        track.Reparent(this.m_inspectorContent);
        let bg: ref<inkRectangle> = new inkRectangle();
        bg.SetSize(Vector2(1200.0, 12.0));
        bg.SetTintColor(HDRColor(0.10, 0.16, 0.20, 1.0));
        bg.Reparent(track);
        let fill: ref<inkRectangle> = new inkRectangle();
        fill.SetSize(Vector2(MinF(1200.0, Cast<Float>(saved) * 60.0), 12.0));
        fill.SetTintColor(HDRColor(0.10, 0.85, 0.95, 1.0));
        fill.Reparent(track);
    }

    private func RenderInspectorOverview(preset: ref<BuildPreset>, isInspectingV: Bool, themeColor: CName) {
        let live: ref<BuildPreset> = this.m_activeVSnapshot;
        this.AddInspectorLabel("Attributes", 36, n"Bold", themeColor, true);
        this.AttributeBar("Body", preset.body, live.body);
        this.AttributeBar("Reflexes", preset.reflexes, live.reflexes);
        this.AttributeBar("Technical Ability", preset.technicalAbility, live.technicalAbility);
        this.AttributeBar("Intelligence", preset.intelligence, live.intelligence);
        this.AttributeBar("Cool", preset.cool, live.cool);
        this.AddInspectorLabel("Points", 36, n"Bold", themeColor, true);
        this.ValueLine("Attributes", preset.GetTotalRequiredAttributePoints(), live.GetTotalRequiredAttributePoints());
        this.ValueLine("Perks", preset.GetTotalRequiredPerkPoints(), live.GetTotalRequiredPerkPoints());
        if !isInspectingV && ArraySize(preset.relicPerks) == 0 {
            this.AddInspectorLabel("Relic    Unmanaged", 32, n"Medium", n"MainColors.Grey");
        } else {
            this.ValueLine("Relic", preset.GetTotalRequiredRelicPoints(), live.GetTotalRequiredRelicPoints());
        }
        this.AddInspectorLabel("Cyberware capacity", 36, n"Bold", themeColor, true);
        if this.m_compare { this.AddInspectorLabel("Current V    " + live.GetCapacityText(), 32, n"Medium", n"MainColors.Blue"); }
        this.AddInspectorLabel((isInspectingV ? "Current V    " : "Saved    ") + preset.GetCapacityText(), 32, n"Medium", n"MainColors.White");
        if !isInspectingV {
            this.AddInspectorLabel((this.m_preview.blocked ? "Required    " : "Expected    ") + ToString(this.m_preview.requiredCapacity) + " / " + ToString(this.m_preview.effectiveCeiling), 32, n"Medium", n"MainColors.White");
            this.AddInspectorLabel(preset.GetTimestamp(), 28, n"Medium", n"MainColors.Grey");
        }
    }

    private func PerkGroup(title: String, tree: gamedataAttributeDataType, preset: ref<BuildPreset>, dev: ref<PlayerDevelopmentData>) {
        let relic: Bool = Equals(tree, gamedataAttributeDataType.EspionageAttributeData);
        let saved: array<SNewPerk> = relic ? preset.relicPerks : preset.perks;
        let live: array<SNewPerk> = relic ? this.m_activeVSnapshot.relicPerks : this.m_activeVSnapshot.perks;
        this.AddInspectorLabel(title, 36, n"Bold", n"MainColors.Blue", true);
        if relic && IsDefined(this.m_preview) && ArraySize(saved) == 0 {
            this.AddInspectorLabel("Unmanaged", 32, n"Medium", n"MainColors.Grey");
            return;
        }
        let count: Int32 = 0;
        for entry in saved {
            if relic || Equals(dev.GetPerkAttributeTree(entry.type), tree) {
                this.ValueLine(BuildPresetInspector.PerkName(entry.type), entry.currLevel, dev.GetBoughtPerkLevel(entry.type));
                count += 1;
            }
        }
        if this.m_compare {
            for old in live {
                let level: Int32 = relic ? preset.GetPresetRelicPerkLevel(old.type) : preset.GetPresetPerkLevel(old.type);
                if level == 0 && (relic || Equals(dev.GetPerkAttributeTree(old.type), tree)) {
                    this.ValueLine(BuildPresetInspector.PerkName(old.type), 0, old.currLevel);
                    count += 1;
                }
            }
        }
        if count == 0 { this.AddInspectorLabel("None", 30, n"Medium", n"MainColors.Grey"); }
    }

    private func RenderInspectorPerks(preset: ref<BuildPreset>, devData: ref<PlayerDevelopmentData>, themeColor: CName) {
        this.PerkGroup("Body", gamedataAttributeDataType.BodyAttributeData, preset, devData);
        this.PerkGroup("Reflexes", gamedataAttributeDataType.ReflexesAttributeData, preset, devData);
        this.PerkGroup("Technical Ability", gamedataAttributeDataType.TechnicalAbilityAttributeData, preset, devData);
        this.PerkGroup("Intelligence", gamedataAttributeDataType.IntelligenceAttributeData, preset, devData);
        this.PerkGroup("Cool", gamedataAttributeDataType.CoolAttributeData, preset, devData);
        this.PerkGroup("Relic", gamedataAttributeDataType.EspionageAttributeData, preset, devData);
        this.PerkGroup("Other", gamedataAttributeDataType.Invalid, preset, devData);
    }

    private func RenderChoice(label: String, row: ref<BuildSlotPreview>) {
        let target: String = TDBID.IsValid(row.saved) ? BuildPresetManager.GetItemDisplayName(row.saved) : "Empty";
        let current: String = BuildPresetInspector.ItemName(row.current);
        let changed: Bool = row.current != row.expected || row.substituted || StrLen(row.reason) > 0;
        if row.program {
            let live: TweakDBID = TDBID.None();
            if row.index < ArraySize(this.m_activeVSnapshot.quickhacks) { live = this.m_activeVSnapshot.quickhacks[row.index]; }
            current = TDBID.IsValid(live) ? BuildPresetInspector.FormatQuickhackName(live) : "Empty";
            changed = changed || live != row.saved;
        }
        let warning: Bool = row.substituted || StrLen(row.reason) > 0;
        let color: CName = warning ? n"MainColors.Yellow" : (this.m_compare && changed ? n"MainColors.Blue" : n"MainColors.White");
        let text: String = label;
        if this.m_compare && changed { text += "    Current V  " + current; }
        text += "    Saved  " + target;
        if this.m_preview.blocked {
            text += "    Expected  No change (blocked)";
            if warning { text += "    " + BuildPresetInspector.Expected(row); }
        } else {
            text += "    Expected  " + BuildPresetInspector.Expected(row);
        }
        this.AddInspectorLabel(text, 32, n"Medium", color);
    }

    private func RenderInspectorChrome(preset: ref<BuildPreset>, themeColor: CName) {
        this.AddInspectorLabel("CYBERWARE", 28, n"Bold", themeColor, true);

        this.RenderChromeAreaRow("OPERATING SYSTEM", preset, gamedataEquipmentArea.SystemReplacementCW, themeColor);
        this.RenderChromeAreaRow("ARMS", preset, gamedataEquipmentArea.ArmsCW, themeColor);
        this.RenderChromeAreaRow("SKELETON", preset, gamedataEquipmentArea.MusculoskeletalSystemCW, themeColor);
        this.RenderChromeAreaRow("CIRCULATORY", preset, gamedataEquipmentArea.CardiovascularSystemCW, themeColor);
        this.RenderChromeAreaRow("INTEGUMENTARY", preset, gamedataEquipmentArea.IntegumentarySystemCW, themeColor);
        this.RenderChromeAreaRow("NERVOUS SYSTEM", preset, gamedataEquipmentArea.NervousSystemCW, themeColor);
        this.RenderChromeAreaRow("FRONTAL CORTEX", preset, gamedataEquipmentArea.FrontalCortexCW, themeColor);
        this.RenderChromeAreaRow("OCULAR SYSTEM", preset, gamedataEquipmentArea.EyesCW, themeColor);
        this.RenderChromeAreaRow("LEGS", preset, gamedataEquipmentArea.LegsCW, themeColor);
        this.RenderChromeAreaRow("HANDS", preset, gamedataEquipmentArea.HandsCW, themeColor);
    }

    private func RenderChromeAreaRow(areaName: String, preset: ref<BuildPreset>, area: gamedataEquipmentArea, themeColor: CName) {
        if IsDefined(this.m_preview) {
            let badge: String = preset.HasExpandedSlotsInArea(area) ? " / MODDED" : "";
            if Equals(area, gamedataEquipmentArea.SystemReplacementCW) && preset.HasMultiOS() { badge += " / MULTI-OS"; }
            this.AddInspectorLabel(areaName + badge, 36, n"Bold", themeColor);
            for row in this.m_preview.slots {
                if !row.program && Equals(row.area, area) { this.RenderChoice("Slot " + ToString(row.index + 1), row); }
            }
            return;
        }
        let contentStr: String = BuildPresetInspector.FormatCyberwareArea(preset.cyberware, area);
        if !Equals(contentStr, "None equipped") {
            let areaLabel: String = areaName;
            if Equals(area, gamedataEquipmentArea.SystemReplacementCW) && preset.HasMultiOS() {
                areaLabel += " [MULTI-OS]";
            } else if preset.HasExpandedSlotsInArea(area) {
                areaLabel += " [MODDED]";
            }
            this.AddInspectorLabel(areaLabel + ":", 24, n"Bold", themeColor);
            this.AddInspectorLabel(contentStr, 26, n"Medium", n"MainColors.White");
            this.AddInspectorSpacer(4.0);
        }
    }

    private func RenderInspectorKit(preset: ref<BuildPreset>, themeColor: CName) {
        if IsDefined(this.m_preview) {
            this.AddInspectorLabel("Weapons and quickslots", 36, n"Bold", themeColor, true);
            if !preset.HasWeapons() { this.AddInspectorLabel("Weapons unmanaged", 32, n"Medium", n"MainColors.Grey"); }
            if !preset.HasQuickslots() { this.AddInspectorLabel("Quickslots unmanaged", 32, n"Medium", n"MainColors.Grey"); }
            for row in this.m_preview.slots {
                if Equals(row.area, gamedataEquipmentArea.Weapon) { this.RenderChoice("Weapon " + ToString(row.index + 1), row); }
                if Equals(row.area, gamedataEquipmentArea.Consumable) { this.RenderChoice("Consumable", row); }
                if Equals(row.area, gamedataEquipmentArea.QuickSlot) { this.RenderChoice("Gadget", row); }
            }
            this.AddInspectorLabel("Quickhacks", 36, n"Bold", themeColor, true);
            if !preset.HasQuickhacks() { this.AddInspectorLabel("Programs unmanaged", 32, n"Medium", n"MainColors.Grey"); }
            for program in this.m_preview.slots {
                if program.program { this.RenderChoice("Program " + ToString(program.index + 1), program); }
            }
            return;
        }
        // Weapons
        this.AddInspectorLabel("ARSENAL & WEAPONS", 28, n"Bold", themeColor, true);
        let wCount: Int32 = ArraySize(preset.weapons);
        if wCount == 0 {
            this.AddInspectorLabel("No weapons stored in this preset.", 26, n"Medium", n"MainColors.Grey");
        } else {
            let i: Int32 = 0;
            while i < wCount {
                let slotName: String = "Slot " + ToString(preset.weapons[i].slotIndex + 1);
                if preset.weapons[i].slotIndex == 0 { slotName = "Slot 1 (Primary)"; }
                else if preset.weapons[i].slotIndex == 1 { slotName = "Slot 2 (Secondary)"; }
                else if preset.weapons[i].slotIndex == 2 { slotName = "Slot 3 (Sidearm)"; }
                let wName: String = BuildPresetInspector.FormatWeaponName(preset.weapons[i].itemID);
                this.AddInspectorLabel("• " + slotName + ": " + wName, 26, n"Medium", n"MainColors.White");
                i += 1;
            }
        }

        this.AddInspectorSpacer(12.0);

        // Tactical Quickslots
        this.AddInspectorLabel("TACTICAL QUICKSLOTS", 28, n"Bold", themeColor, true);
        let qsCount: Int32 = ArraySize(preset.quickslots);
        if qsCount == 0 {
            this.AddInspectorLabel("No quickslots stored in this preset.", 26, n"Medium", n"MainColors.Grey");
        } else {
            let j: Int32 = 0;
            while j < qsCount {
                let qsLabel: String = "Tactical";
                if preset.quickslots[j].slotType == 0 { qsLabel = "Consumable (Healing/Stim)"; }
                else if preset.quickslots[j].slotType == 1 { qsLabel = "Combat Gadget (Grenade/Camo)"; }
                let qsName: String = BuildPresetInspector.FormatWeaponName(preset.quickslots[j].itemID);
                this.AddInspectorLabel("• " + qsLabel + ": " + qsName, 26, n"Medium", n"MainColors.White");
                j += 1;
            }
        }

        this.AddInspectorSpacer(12.0);

        // Cyberdeck Quickhacks
        this.AddInspectorLabel("CYBERDECK PROGRAMS (QUICKHACKS)", 28, n"Bold", themeColor, true);
        let qhCount: Int32 = ArraySize(preset.quickhacks);
        if qhCount == 0 {
            this.AddInspectorLabel("No quickhacks stored in this preset.", 26, n"Medium", n"MainColors.Grey");
        } else {
            let k: Int32 = 0;
            while k < qhCount {
                let qhName: String = TDBID.IsValid(preset.quickhacks[k]) ? BuildPresetInspector.FormatQuickhackName(preset.quickhacks[k]) : "Empty";
                this.AddInspectorLabel("• Slot " + ToString(k + 1) + ": " + qhName, 26, n"Medium", n"MainColors.White");
                k += 1;
            }
        }
    }

    public func UpdateOverview() {
        this.RefreshInspector();
    }

    protected cb func OnThisSaveTabClicked(widget: wref<inkWidget>) {
        this.m_isGlobalView = false;
        this.m_inspectedPreset = null;
        this.m_selectedCard = null;
        if IsDefined(this.m_scrollController) {
            this.m_scrollController.SetScrollPosition(0.0);
        }
        this.RefreshList();
    }

    protected cb func OnGlobalTabClicked(widget: wref<inkWidget>) {
        this.m_isGlobalView = true;
        this.m_inspectedPreset = null;
        this.m_selectedCard = null;
        if IsDefined(this.m_scrollController) {
            this.m_scrollController.SetScrollPosition(0.0);
        }
        this.RefreshList();
    }

    // Refreshes the list UI dynamically based on presets in storage
    public func RefreshList() {
        if !IsDefined(this.m_listContainer) {
            return;
        }

        this.m_activeVSnapshot = null;
        this.m_preview = null;
        let system: ref<BuildPresetSystem> = BuildPresetSystem.GetInstance(GetGameInstance());
        if !IsDefined(system) { return; }
        this.m_records = this.m_isGlobalView ? system.GetGlobalPresets() : system.GetPresets();
        ArrayClear(this.m_searchKeys);
        for row in this.m_records {
            ArrayPush(this.m_searchKeys, BuildPresetInspector.SearchText(row));
        }
        this.m_globalAvailable = system.IsCETAvailable();
        this.RenderList();
    }

    private let m_search: ref<HubTextInput>;
    private let m_clearSearch: ref<CompactButton>;
    private let m_sort: ref<CompactButton>;
    private let m_order: Int32;
    private let m_records: array<ref<BuildPreset>>;
    private let m_searchKeys: array<String>;
    private let m_globalAvailable: Bool;

    protected cb func OnSearchInput(widget: wref<inkWidget>) {
        if IsDefined(this.m_scrollController) { this.m_scrollController.SetScrollPosition(0.0); }
        this.RenderList();
    }

    protected cb func OnClearSearch(widget: wref<inkWidget>) {
        this.m_search.SetText("");
        this.OnSearchInput(widget);
    }

    protected cb func OnSort(widget: wref<inkWidget>) {
        this.m_order = (this.m_order + 1) % 3;
        this.m_sort.SetText(this.m_order == 0 ? "SORT: RECENT" : (this.m_order == 1 ? "SORT: CREATED" : "SORT: NAME"));
        this.OnSearchInput(widget);
    }

    private func Before(a: ref<BuildPreset>, b: ref<BuildPreset>) -> Bool {
        if NotEquals(a.pinned, b.pinned) { return a.pinned; }
        if this.m_order == 2 {
            let cmp: Int32 = StrCmp(StrLower(a.GetPresetName()), StrLower(b.GetPresetName()));
            if cmp != 0 { return cmp < 0; }
        } else {
            if this.m_order == 0 && a.updatedOrder != b.updatedOrder { return a.updatedOrder > b.updatedOrder; }
            if a.createdOrder != b.createdOrder { return a.createdOrder > b.createdOrder; }
        }
        return a.libraryId > b.libraryId;
    }

    private func RenderList() {
        if !IsDefined(this.m_listContainer) { return; }
        let query: String = StrLower(BuildPresetSystem.Trim(this.m_search.GetText()));
        let visible: array<ref<BuildPreset>>;
        let i: Int32 = 0;
        while i < ArraySize(this.m_records) && (!this.m_isGlobalView || this.m_globalAvailable) {
            if StrLen(query) == 0 || StrContains(this.m_searchKeys[i], query) {
                let pos: Int32 = ArraySize(visible);
                ArrayPush(visible, this.m_records[i]);
                while pos > 0 && this.Before(this.m_records[i], visible[pos - 1]) {
                    visible[pos] = visible[pos - 1];
                    pos -= 1;
                }
                visible[pos] = this.m_records[i];
            }
            i += 1;
        }

        this.m_more.SetVisible(false);
        ArrayClear(this.m_cards);
        this.m_listContainer.RemoveAllChildren();
        this.m_selectedCard = null;
        this.m_thisSaveTabBtn.SetTextColor(this.m_isGlobalView ? n"MainColors.Grey" : n"MainColors.Blue");
        this.m_globalTabBtn.SetTextColor(this.m_isGlobalView ? n"MainColors.Yellow" : n"MainColors.Grey");
        this.m_clearSearch.SetVisible(StrLen(this.m_search.GetText()) > 0);
        this.m_snapshotBtn.SetText(this.m_isGlobalView ? "SNAPSHOT TO GLOBAL" : "SNAPSHOT TO THIS SAVE");
        let heading: String = this.m_isGlobalView ? "GLOBAL LOADOUTS (ALL SAVES)" : "SAVED LOADOUTS (THIS SAVE)";
        if StrLen(query) > 0 { heading += "    " + ToString(ArraySize(visible)) + " / " + ToString(ArraySize(this.m_records)); }
        this.m_listHeading.SetText(heading);
        this.m_clearAllBtn.SetDisabled(ArraySize(this.m_records) == 0 || (this.m_isGlobalView && !this.m_globalAvailable));
        this.m_emptyStateText.SetVisible(ArraySize(visible) == 0);
        this.m_listScrollWrapper.SetVisible(ArraySize(visible) > 0);
        if this.m_isGlobalView && !this.m_globalAvailable {
            this.m_emptyStateText.SetText("Global storage unavailable. Check CET, presets.json, .bak and .tmp.");
        } else {
            this.m_emptyStateText.SetText(ArraySize(this.m_records) == 0 ? "No builds yet. Save Current V or import a code." : "No matches. Clear your search to see all builds.");
        }
        for row in visible {
            let card: ref<PresetListItemController> = PresetListItemController.Create();
            card.Setup(row, this.m_isGlobalView, this);
            card.Reparent(this.m_listContainer);
            ArrayPush(this.m_cards, card);
            if Equals(row, this.m_inspectedPreset) && Equals(this.m_selectedGlobal, this.m_isGlobalView) {
                this.m_selectedCard = card;
                card.SetSelected(true);
            }
        }
        if !IsDefined(this.m_selectedCard) { this.m_inspectedPreset = null; }
        this.UpdateOverview();
    }

    // Displays an in-page feedback banner directly in the Hub Menu
    public func ShowStatus(msg: String, statusType: Int32) {
        if IsDefined(this.m_statusText) {
            this.m_statusText.SetText(msg);
            this.m_statusText.SetVisible(true);
            if statusType == 0 {
                // Success: Blue / Cyan
                this.m_statusText.BindProperty(n"tintColor", n"MainColors.Blue");
            } else if statusType == 1 {
                // Warning / Notice: Yellow
                this.m_statusText.BindProperty(n"tintColor", n"MainColors.Yellow");
            } else {
                // Error: Red
                this.m_statusText.BindProperty(n"tintColor", n"MainColors.Red");
            }
        }
    }

    // Triggered when "SNAPSHOT" button is clicked (Left Column)
    protected cb func OnPinClicked(widget: wref<inkWidget>) {
        this.m_more.SetVisible(false);
        let system: ref<BuildPresetSystem> = BuildPresetSystem.GetInstance(GetGameInstance());
        if IsDefined(system) && system.TogglePin(this.SelectedIndex(), this.m_isGlobalView) { this.RefreshList(); }
        else { this.ShowStatus("Pin update failed", 2); }
    }

    protected cb func OnOverwriteClicked(widget: wref<inkWidget>) {
        if this.SelectedIndex() >= 0 { this.OpenSnapshot(true); }
    }

    protected cb func OnSnapshotClicked(widget: wref<inkWidget>) {
        this.OpenSnapshot(false);
    }

    private func OpenSnapshot(overwrite: Bool) {
        let player: ref<PlayerPuppet> = this.GetPlayer();
        let system: ref<BuildPresetSystem> = BuildPresetSystem.GetInstance(GetGameInstance());

        if IsDefined(player) && IsDefined(system) {
            if this.m_isGlobalView && !system.IsCETAvailable() {
                this.ShowStatus("CET required for Global Presets!", 2);
                GameObject.PlaySoundEvent(player, n"ui_menu_item_error");
                return;
            }

            if !overwrite && this.m_isGlobalView && !system.CanAddGlobalPreset() {
                this.ShowStatus("GLOBAL PRESET LIMIT REACHED (50 max)!", 2);
                GameObject.PlaySoundEvent(player, n"ui_menu_item_error");
                return;
            }

            if !overwrite && !this.m_isGlobalView && !system.CanAddPreset() {
                this.ShowStatus("LOCAL PRESET LIMIT REACHED (20 max)!", 2);
                GameObject.PlaySoundEvent(player, n"ui_menu_item_error");
                return;
            }

            let nextIndex: Int32 = this.m_isGlobalView ? (system.GetGlobalCount() + 1) : (system.GetCount() + 1);
            let prefix: String = this.m_isGlobalView ? "Global #" : "Build #";
            let defaultName: String = prefix + ToString(nextIndex);

            // Check if player has a Cyberdeck equipped (searches all slots for CyberwareEx multi-OS compatibility)
            let eqData: ref<EquipmentSystemPlayerData> = EquipmentSystem.GetData(player);
            let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(player.GetGame());
            let osItem: ItemID = BuildPresetManager.GetEquippedCyberdeck(eqData, ts, player);
            let hasCyberdeck: Bool = ItemID.IsValid(osItem);

            // Configure Weapons & Quickslots Toggle (Default: Checked)
            this.m_snapshotIncludeWeapons = true;
            this.m_modalWeaponsToggle.SetText("[X] INCLUDE WEAPONS & GADGETS");
            this.m_modalWeaponsToggle.SetTextColor(this.m_isGlobalView ? n"MainColors.Yellow" : n"MainColors.Blue");
            this.m_modalWeaponsToggle.SetDisabled(false);
            this.m_modalWeaponsToggle.SetOpacity(1.0);

            // Configure Quickhacks Toggle (Default: Checked if Deck equipped, Greyed out if not)
            if hasCyberdeck {
                this.m_snapshotIncludeQuickhacks = true;
                this.m_modalQuickhacksToggle.SetText("[X] INCLUDE QUICKHACKS");
                this.m_modalQuickhacksToggle.SetTextColor(this.m_isGlobalView ? n"MainColors.Yellow" : n"MainColors.Blue");
                this.m_modalQuickhacksToggle.SetDisabled(false);
                this.m_modalQuickhacksToggle.SetOpacity(1.0);
            } else {
                this.m_snapshotIncludeQuickhacks = false;
                this.m_modalQuickhacksToggle.SetText("[  ] QUICKHACKS (NO CYBERDECK)");
                this.m_modalQuickhacksToggle.SetTextColor(n"MainColors.Grey");
                this.m_modalQuickhacksToggle.SetDisabled(true);
                this.m_modalQuickhacksToggle.SetOpacity(0.35);
            }
            this.m_modalTogglesRow.SetVisible(true);

            this.m_modalMode = overwrite ? 8 : 1;
            this.m_modalTitle.SetText(this.m_isGlobalView ? "SAVE BUILD / GLOBAL" : "SAVE BUILD / THIS SAVE");
            this.m_modalTitle.BindProperty(n"tintColor", this.m_isGlobalView ? n"MainColors.Yellow" : n"MainColors.Blue");
            this.m_modalMessage.SetText("Enter a name for this build preset and choose snapshot options:");
            this.m_modalInput.SetText(defaultName);
            this.m_modalInputContainer.SetVisible(true);
            this.m_modalConfirmBtn.SetText("SAVE BUILD");
            if overwrite {
                this.m_modalTitle.SetText(this.m_isGlobalView ? "OVERWRITE / GLOBAL" : "OVERWRITE / THIS SAVE");
                this.m_modalMessage.SetText("Replace all of '" + this.m_inspectedPreset.GetPresetName() + "' with Current V? Excluded gear and programs will be cleared. The name and pin stay.");
                this.m_modalInputContainer.SetVisible(false);
                this.m_modalConfirmBtn.SetText("OVERWRITE");
            }
            this.m_modalConfirmBtn.SetTextColor(this.m_isGlobalView ? n"MainColors.Yellow" : n"MainColors.Blue");
            this.m_modalForceRow.SetVisible(false);
            this.m_modalCancelBtn.SetText("CANCEL");
            this.m_modalCancelBtn.SetTextColor(n"MainColors.Grey");
            this.OpenDialog();
            GameObject.PlaySoundEvent(player, n"ui_menu_item_select");
        }
    }

    protected cb func OnWeaponsToggleClicked(widget: wref<inkWidget>) {
        this.m_snapshotIncludeWeapons = !this.m_snapshotIncludeWeapons;
        if this.m_snapshotIncludeWeapons {
            this.m_modalWeaponsToggle.SetText("[X] INCLUDE WEAPONS & GADGETS");
            this.m_modalWeaponsToggle.SetTextColor(this.m_isGlobalView ? n"MainColors.Yellow" : n"MainColors.Blue");
        } else {
            this.m_modalWeaponsToggle.SetText("[  ] INCLUDE WEAPONS & GADGETS");
            this.m_modalWeaponsToggle.SetTextColor(n"MainColors.Grey");
        }
    }

    protected cb func OnQuickhacksToggleClicked(widget: wref<inkWidget>) {
        this.m_snapshotIncludeQuickhacks = !this.m_snapshotIncludeQuickhacks;
        if this.m_snapshotIncludeQuickhacks {
            this.m_modalQuickhacksToggle.SetText("[X] INCLUDE QUICKHACKS");
            this.m_modalQuickhacksToggle.SetTextColor(this.m_isGlobalView ? n"MainColors.Yellow" : n"MainColors.Blue");
        } else {
            this.m_modalQuickhacksToggle.SetText("[  ] INCLUDE QUICKHACKS");
            this.m_modalQuickhacksToggle.SetTextColor(n"MainColors.Grey");
        }
    }

    // Inspector action when player clicks "RENAME" on a preset card
    public func OnPresetRenameRequested(index: Int32, currentName: String, isGlobal: Bool) {
        let player: ref<PlayerPuppet> = this.GetPlayer();
        this.m_modalMode = 2;
        this.m_modalTargetIndex = index;
        this.m_modalTargetIsGlobal = isGlobal;
        this.m_modalTitle.SetText((this.m_isGlobalView ? "GLOBAL / " : "THIS SAVE / ") + "RENAME PRESET");
        this.m_modalTitle.BindProperty(n"tintColor", isGlobal ? n"MainColors.Yellow" : n"MainColors.Blue");
        this.m_modalMessage.SetText("Enter a new name for preset: " + currentName);
        this.m_modalInput.SetText(currentName);
        this.m_modalInputContainer.SetVisible(true);
        this.m_modalTogglesRow.SetVisible(false);
        this.m_modalConfirmBtn.SetText("SAVE NAME");
        this.m_modalConfirmBtn.SetTextColor(isGlobal ? n"MainColors.Yellow" : n"MainColors.Blue");
        this.m_modalForceRow.SetVisible(false);
        this.m_modalCancelBtn.SetText("CANCEL");
        this.m_modalCancelBtn.SetTextColor(n"MainColors.Grey");
        this.OpenDialog();
        if IsDefined(player) {
            GameObject.PlaySoundEvent(player, n"ui_menu_item_select");
        }
    }

    // Called when player clicks "EXPORT" on a local preset card
    public func OnPresetExportRequested(index: Int32) {
        let system: ref<BuildPresetSystem> = BuildPresetSystem.GetInstance(GetGameInstance());
        let player: ref<PlayerPuppet> = this.GetPlayer();
        if IsDefined(system) {
            if !system.IsCETAvailable() {
                this.ShowStatus("CET required to export to Global!", 2);
                if IsDefined(player) { GameObject.PlaySoundEvent(player, n"ui_menu_item_error"); }
                return;
            }
            if !system.CanAddGlobalPreset() {
                this.ShowStatus("GLOBAL PRESET LIMIT REACHED (50 max)!", 2);
                if IsDefined(player) { GameObject.PlaySoundEvent(player, n"ui_menu_item_error"); }
                return;
            }
            if system.ExportPresetToGlobal(index) {
                this.ShowStatus("PRESET EXPORTED TO GLOBAL LOADOUTS", 0);
                if IsDefined(player) { GameObject.PlaySoundEvent(player, n"ui_menu_item_select"); }
                this.UpdateOverview();
            } else {
                this.ShowStatus("Export failed. Check global storage.", 2);
            }
        }
    }

    // Called when player clicks "COPY TO SAVE" on a global preset card
    public func OnPresetCopyRequested(index: Int32) {
        let system: ref<BuildPresetSystem> = BuildPresetSystem.GetInstance(GetGameInstance());
        let player: ref<PlayerPuppet> = this.GetPlayer();
        if IsDefined(system) {
            if !system.CanAddPreset() {
                this.ShowStatus("LOCAL PRESET LIMIT REACHED (20 max)!", 2);
                if IsDefined(player) { GameObject.PlaySoundEvent(player, n"ui_menu_item_error"); }
                return;
            }
            if system.CopyGlobalPresetToLocal(index) {
                this.ShowStatus("PRESET COPIED TO THIS SAVE", 0);
                if IsDefined(player) { GameObject.PlaySoundEvent(player, n"ui_menu_item_select"); }
                this.UpdateOverview();
            }
        }
    }

    // Triggered when "IMPORT FROM CLIPBOARD" button is clicked (Left Column)
    protected cb func OnImportClicked(widget: wref<inkWidget>) {
        let player: ref<PlayerPuppet> = this.GetPlayer();
        let system: ref<BuildPresetSystem> = BuildPresetSystem.GetInstance(GetGameInstance());

        if !IsDefined(system) { return; }

        if this.m_isGlobalView && !system.IsCETAvailable() {
            this.ShowStatus("CET required for Global Presets!", 2);
            if IsDefined(player) { GameObject.PlaySoundEvent(player, n"ui_menu_item_error"); }
            return;
        }

        if this.m_isGlobalView && !system.CanAddGlobalPreset() {
            this.ShowStatus("GLOBAL PRESET LIMIT REACHED (50 max)!", 2);
            if IsDefined(player) { GameObject.PlaySoundEvent(player, n"ui_menu_item_error"); }
            return;
        }

        if !this.m_isGlobalView && !system.CanAddPreset() {
            this.ShowStatus("LOCAL PRESET LIMIT REACHED (20 max)!", 2);
            if IsDefined(player) { GameObject.PlaySoundEvent(player, n"ui_menu_item_error"); }
            return;
        }

        let clipboard: String = GameInstance.GetInkSystem().GetClipboardText();
        let result: ref<BuildImportResult> = BuildCodeValidator.ValidateAndParse(clipboard);

        if !result.IsSuccess() {
            this.ShowStatus(result.errorMessage, 2);
            if IsDefined(player) { GameObject.PlaySoundEvent(player, n"ui_menu_item_error"); }
            return;
        }

        // Candidate validated! Show preview and confirmation modal
        let candidate: ref<BuildPreset> = result.candidatePreset;
        this.m_importedCandidate = candidate;
        this.m_modalMode = 7;

        this.m_modalTitle.SetText("IMPORT BUILD CODE");
        this.m_modalTitle.BindProperty(n"tintColor", n"MainColors.Blue");

        let msg: String = "Build Name: " + candidate.GetPresetName() + "\n";
        msg += "Attributes: BODY " + ToString(candidate.body) + " • REF " + ToString(candidate.reflexes) + " • TECH " + ToString(candidate.technicalAbility) + " • INT " + ToString(candidate.intelligence) + " • COOL " + ToString(candidate.cool) + "\n";
        msg += "Perks: " + ToString(candidate.GetTotalRequiredPerkPoints()) + " pts";
        if candidate.GetTotalRequiredRelicPoints() > 0 {
            msg += " • Relic: " + ToString(candidate.GetTotalRequiredRelicPoints()) + " pts";
        }
        msg += " • Cyberware: " + ToString(ArraySize(candidate.cyberware)) + " items\n";

        if result.HasMissingItems() {
            msg += "\n[NOTICE] " + ToString(result.missingItemsCount) + " items not installed in game depot (mod/DLC required). Missing items will be safely skipped.\n";
        }

        if system.HasPresetWithName(candidate.GetPresetName(), this.m_isGlobalView) {
            msg += "\n[NOTICE] A preset named '" + candidate.GetPresetName() + "' already exists. It will be imported as '" + system.GetUniquePresetName(candidate.GetPresetName(), this.m_isGlobalView) + "'.\n";
        }

        let targetDest: String = this.m_isGlobalView ? "Global Library (Cross-Save)" : "This Save File";
        msg += "\nSave imported build to " + targetDest + "?";

        this.m_modalMessage.SetText(msg);
        this.m_modalInputContainer.SetVisible(false);
        this.m_modalTogglesRow.SetVisible(false);
        this.m_modalForceRow.SetVisible(false);

        this.m_modalConfirmBtn.SetText("IMPORT & SAVE");
        this.m_modalConfirmBtn.SetTextColor(n"MainColors.Blue");
        this.m_modalCancelBtn.SetText("CANCEL");
        this.m_modalCancelBtn.SetTextColor(n"MainColors.Grey");

        this.OpenDialog();
        if IsDefined(player) {
            GameObject.PlaySoundEvent(player, n"ui_menu_item_select");
        }
    }

    // Inspector action when player clicks "CODE" on a preset card
    public func OnPresetCopyCodeRequested(preset: ref<BuildPreset>) {
        if !IsDefined(preset) { return; }
        let code: String = preset.ExportToBuildCode();
        GameInstance.GetInkSystem().SetClipboardText(code);
        let player: ref<PlayerPuppet> = this.GetPlayer();
        if IsDefined(player) {
            GameObject.PlaySoundEvent(player, n"ui_menu_item_select");
        }
        this.ShowStatus("BUILD CODE COPIED TO CLIPBOARD ('" + preset.GetPresetName() + "')", 0);
    }

    // Called by Inspector Dock button when player clicks "COPY BUILD CODE"
    protected cb func OnInspectorCopyCodeClicked(widget: wref<inkWidget>) {
        this.m_more.SetVisible(false);
        if this.SelectedIndex() >= 0 {
            this.OnPresetCopyCodeRequested(this.m_inspectedPreset);
        }
    }

    // Triggered when "CLEAR ALL" button is clicked (Left Column)
    protected cb func OnClearAllClicked(widget: wref<inkWidget>) {
        let player: ref<PlayerPuppet> = this.GetPlayer();
        if ArraySize(this.m_records) == 0 || (this.m_isGlobalView && !this.m_globalAvailable) { return; }
        this.m_modalMode = 5;
        let targetLabel: String = this.m_isGlobalView ? "ALL GLOBAL PRESETS" : "ALL LOCAL PRESETS";
        this.m_modalTitle.SetText("CLEAR ALL PRESETS?");
        this.m_modalTitle.BindProperty(n"tintColor", n"MainColors.Red");
        this.m_modalMessage.SetText("Are you sure you want to delete " + targetLabel + "?\n\nThis deletes the entire library, including pinned builds and hidden search results.");
        this.m_modalInputContainer.SetVisible(false);
        this.m_modalTogglesRow.SetVisible(false);
        this.m_modalConfirmBtn.SetText("CLEAR ALL");
        this.m_modalConfirmBtn.SetTextColor(n"MainColors.Red");
        this.m_modalForceRow.SetVisible(false);
        this.m_modalCancelBtn.SetText("CANCEL");
        this.m_modalCancelBtn.SetTextColor(n"MainColors.Grey");
        this.OpenDialog();
        if IsDefined(player) {
            GameObject.PlaySoundEvent(player, n"ui_menu_item_select");
        }
    }

    // Inspector action when player clicks "LOAD" on a preset
    public func OnPresetLoadRequested(preset: ref<BuildPreset>) {
        let player: ref<PlayerPuppet> = this.GetPlayer();
        if !IsDefined(preset) || !IsDefined(player) {
            return;
        }

        // Run Pre-Load Audit to check point deficits, capacity, and owned cyberware
        let audit: ref<BuildPresetAudit> = BuildPresetManager.AuditPreset(player, preset);
        this.m_modalTargetAudit = audit;

        this.m_modalMode = 3;
        this.m_modalTargetPreset = preset;
        this.m_modalTitle.SetText((this.m_isGlobalView ? "GLOBAL / " : "THIS SAVE / ") + "LOAD PRESET: " + preset.GetPresetName());
        this.m_modalTitle.BindProperty(n"tintColor", n"MainColors.Blue");

        let msg: String = "PRE-LOAD AUDIT REPORT:\n";
        msg += "• Attributes: Required " + ToString(audit.requiredAttr) + " pts | Available " + ToString(audit.availableAttr) + " pts";
        if audit.missingAttr > 0 {
            msg += " [MISSING: " + ToString(audit.missingAttr) + "]\n";
        } else {
            msg += " [MET]\n";
        }

        msg += "• Primary Perks: Required " + ToString(audit.requiredPerks) + " pts | Available " + ToString(audit.availablePerks) + " pts";
        if audit.missingPerks > 0 {
            msg += " [MISSING: " + ToString(audit.missingPerks) + "]\n";
        } else {
            msg += " [MET]\n";
        }

        if audit.requiredRelic > 0 {
            msg += "• Relic: Required " + ToString(audit.requiredRelic) + " pts | Available " + ToString(audit.availableRelic) + " pts";
            if audit.isRelicTreeLocked {
                msg += " [TREE LOCKED]\n";
            } else if audit.missingRelic > 0 {
                msg += " [MISSING: " + ToString(audit.missingRelic) + "]\n";
            } else {
                msg += " [MET]\n";
            }
        }

        if audit.requiredCapacity > 0 {
            msg += "• Standard Load CW Capacity: Needed " + ToString(audit.requiredCapacity) + " | Ceiling " + ToString(audit.effectiveCeiling);
            if audit.hasEdgerunner {
                msg += " (+50 Edgerunner)";
            }
            if audit.missingCapacity > 0 {
                msg += " [DEFICIT: +" + ToString(audit.missingCapacity) + " needed]\n";
            } else {
                msg += " [MET]\n";
            }
        }

        msg += "• Cyberware Items: " + ToString(audit.ownedCyberware) + "/" + ToString(audit.totalCyberware) + " owned in inventory";
        if audit.missingCyberwareCount > 0 {
            msg += " [" + ToString(audit.missingCyberwareCount) + " MISSING]\n";
            msg += "  Missing: ";
            let showLimit: Int32 = (audit.missingCyberwareCount > 3) ? 3 : audit.missingCyberwareCount;
            let k: Int32 = 0;
            while k < showLimit {
                if k > 0 { msg += ", "; }
                msg += audit.missingCyberwareNames[k];
                k += 1;
            }
            if audit.missingCyberwareCount > 3 {
                msg += " (+" + ToString(audit.missingCyberwareCount - 3) + " more)";
            }
            msg += "\n";
        } else {
            msg += " [MET]\n";
        }

        if audit.hasQuickhacks {
            msg += "• Cyberdeck Quickhacks: " + ToString(audit.totalQuickhacks) + " programs in preset";
            if !audit.isDeckEquipped {
                msg += " [SKIPPED - No compatible target deck]\n";
            } else if audit.missingQuickhacksCount > 0 {
                msg += " [" + ToString(audit.readyQuickhacks + audit.fallbackQuickhacks) + "/" + ToString(audit.totalQuickhacks) + " ready, " + ToString(audit.missingQuickhacksCount) + " MISSING]\n";
                msg += "  Missing: ";
                let qhLimit: Int32 = (audit.missingQuickhacksCount > 3) ? 3 : audit.missingQuickhacksCount;
                let qIdx: Int32 = 0;
                while qIdx < qhLimit {
                    if qIdx > 0 { msg += ", "; }
                    msg += audit.missingQuickhacksNames[qIdx];
                    qIdx += 1;
                }
                if audit.missingQuickhacksCount > 3 {
                    msg += " (+" + ToString(audit.missingQuickhacksCount - 3) + " more)";
                }
                msg += " -> Unowned slots will remain untouched\n";
            } else if audit.fallbackQuickhacks > 0 {
                msg += " [MET - " + ToString(audit.fallbackQuickhacks) + " fallback tier used]\n";
            } else {
                msg += " [MET - All exact tiers owned]\n";
            }
        }

        if audit.hasWeapons {
            msg += "• Weapons & Arsenal: " + ToString(audit.ownedWeapons) + "/" + ToString(audit.totalWeapons) + " ready in backpack";
            if audit.missingWeaponsCount > 0 {
                msg += " [" + ToString(audit.missingWeaponsCount) + " MISSING]\n";
                msg += "  Missing: ";
                let wLimit: Int32 = (audit.missingWeaponsCount > 3) ? 3 : audit.missingWeaponsCount;
                let wIdx: Int32 = 0;
                while wIdx < wLimit {
                    if wIdx > 0 { msg += ", "; }
                    msg += audit.missingWeaponsNames[wIdx];
                    wIdx += 1;
                }
                if audit.missingWeaponsCount > 3 {
                    msg += " (+" + ToString(audit.missingWeaponsCount - 3) + " more)";
                }
                msg += " -> Current weapons will be kept\n";
            } else {
                msg += " [MET]\n";
            }
        }

        if audit.hasExpandedSlots {
            if audit.missingSlotsCount > 0 {
                msg += "• Slot Availability: " + ToString(audit.missingSlotsCount) + " modded slot(s) missing in current session.\n";
                msg += "  (Extra items will be skipped safely on vanilla slots).\n";
            } else {
                msg += "• Slot Availability: " + ToString(preset.GetExpandedSlotCount()) + " modded slot(s) active [MET]\n";
            }
        }

        msg += "\nSelect load method: STANDARD LOAD uses only your current points & inventory.";

        if audit.substitutions > 0 { msg += "\nSubstitutions: " + ToString(audit.substitutions); }
        this.m_modalMessage.SetText(msg);
        this.m_modalInputContainer.SetVisible(false);
        this.m_modalTogglesRow.SetVisible(false);

        this.m_modalConfirmBtn.SetText("STANDARD LOAD");
        this.m_modalConfirmBtn.SetTextColor(n"MainColors.Blue");

        this.m_modalForceBtn.SetText("FORCE LOAD (AUTO-GRANT)");
        this.m_modalForceBtn.SetTextColor(n"MainColors.Red");
        this.m_modalForceRow.SetVisible(true);

        this.m_modalCancelBtn.SetText("CANCEL");
        this.m_modalCancelBtn.SetTextColor(n"MainColors.Grey");

        this.OpenDialog();
        GameObject.PlaySoundEvent(player, n"ui_menu_item_select");
    }

    // Inspector action when player clicks "DELETE" on a preset
    public func OnPresetDeleteRequested(index: Int32) {
        let player: ref<PlayerPuppet> = this.GetPlayer();
        let system: ref<BuildPresetSystem> = BuildPresetSystem.GetInstance(GetGameInstance());
        if !IsDefined(system) {
            return;
        }

        let nameStr: String = "this preset";
        if this.m_isGlobalView {
            let gList: array<ref<BuildPreset>> = system.GetGlobalPresets();
            if index >= 0 && index < ArraySize(gList) {
                nameStr = gList[index].GetPresetName();
            }
        } else {
            let lList: array<ref<BuildPreset>> = system.GetPresets();
            if index >= 0 && index < ArraySize(lList) {
                nameStr = lList[index].GetPresetName();
            }
        }

        this.m_modalMode = 4;
        this.m_modalTargetIndex = index;
        this.m_modalTitle.SetText((this.m_isGlobalView ? "GLOBAL / " : "THIS SAVE / ") + "DELETE PRESET?");
        this.m_modalTitle.BindProperty(n"tintColor", n"MainColors.Red");
        this.m_modalMessage.SetText("Are you sure you want to permanently delete preset '" + nameStr + "'?\n\nThis action cannot be undone.");
        this.m_modalInputContainer.SetVisible(false);
        this.m_modalTogglesRow.SetVisible(false);
        this.m_modalConfirmBtn.SetText("DELETE");
        this.m_modalConfirmBtn.SetTextColor(n"MainColors.Red");
        this.m_modalForceRow.SetVisible(false);
        this.m_modalCancelBtn.SetText("CANCEL");
        this.m_modalCancelBtn.SetTextColor(n"MainColors.Grey");
        this.OpenDialog();
        if IsDefined(player) {
            GameObject.PlaySoundEvent(player, n"ui_menu_item_select");
        }
    }

    // Callback when user confirms in the modal popup
    protected cb func OnModalConfirmClicked(widget: wref<inkWidget>) {
        let player: ref<PlayerPuppet> = this.GetPlayer();
        let system: ref<BuildPresetSystem> = BuildPresetSystem.GetInstance(GetGameInstance());

        if !this.IsModalOpen() || NotEquals(this.m_modalTargetIsGlobal, this.m_isGlobalView) { this.HideModal(); return; }
        if this.m_modalMode == 2 || this.m_modalMode == 3 || this.m_modalMode == 4 || this.m_modalMode == 6 || this.m_modalMode == 8 {
            this.m_modalTargetIndex = this.Resolve(this.m_modalTargetPreset, this.m_modalTargetIsGlobal);
            if this.m_modalTargetIndex < 0 || NotEquals(this.m_modalTargetPreset, this.m_inspectedPreset) || NotEquals(this.m_confirmedData, this.m_modalTargetPreset.SerializeToString()) {
                this.HideModal();
                this.ShowStatus("Build changed. Select it again.", 2);
                this.RefreshList();
                return;
            }
        }
        if this.m_modalMode == 5 && NotEquals(this.m_confirmedData, this.LibraryContents()) {
            this.HideModal();
            this.ShowStatus("Library changed. Review all builds again.", 2);
            this.RefreshList();
            return;
        }
        if this.m_modalMode == 3 || this.m_modalMode == 6 {
            let latest: ref<BuildPresetAudit> = BuildPresetManager.AuditPreset(player, this.m_modalTargetPreset);
            if !latest.SamePlan(this.m_modalTargetAudit) {
                this.m_preview = latest;
                this.m_activeVSnapshot = null;
                this.RefreshInspector();
                this.OnPresetLoadRequested(this.m_modalTargetPreset);
                this.m_modalTitle.SetText((this.m_isGlobalView ? "GLOBAL / " : "THIS SAVE / ") + this.m_modalTargetPreset.GetPresetName() + " / REVIEW CHANGES");
                return;
            }
        }
        switch this.m_modalMode {
            case 8:
                this.HideModal();
                let replacement: ref<BuildPreset> = BuildPresetManager.TakeSnapshot(player, this.m_inspectedPreset.GetPresetName(), this.m_snapshotIncludeWeapons, this.m_snapshotIncludeQuickhacks);
                if IsDefined(replacement) && BuildPresetManager.ValidatePreset(player, replacement) == 1 && system.ReplaceBuild(this.m_modalTargetIndex, this.m_isGlobalView, this.m_inspectedPreset, replacement) {
                    this.m_inspectedPreset = replacement;
                    this.ShowStatus("Build replaced", 0);
                } else {
                    this.ShowStatus("Overwrite failed. Check storage and backups.", 2);
                }
                this.RefreshList();
                break;

            case 1: // Snapshot
                this.m_modalOverlay.SetVisible(false);
                let chosenName: String = BuildPresetSystem.Trim(BuildPreset.SanitizeText(this.m_modalInput.GetText()));
                if StrLen(chosenName) == 0 {
                    let nextIndex: Int32 = this.m_isGlobalView ? (system.GetGlobalCount() + 1) : (system.GetCount() + 1);
                    chosenName = (this.m_isGlobalView ? "Global #" : "Build #") + ToString(nextIndex);
                }
                this.ExecuteSnapshot(chosenName);
                break;

            case 2: // Rename
                let newName: String = BuildPresetSystem.Trim(BuildPreset.SanitizeText(this.m_modalInput.GetText()));
                if StrLen(newName) == 0 {
                    this.m_modalTitle.SetText("RENAME FAILED: NAME CANNOT BE EMPTY");
                    this.m_modalTitle.BindProperty(n"tintColor", n"MainColors.Red");
                    if IsDefined(player) {
                        GameObject.PlaySoundEvent(player, n"ui_menu_item_error");
                    }
                    return;
                }
                if IsDefined(system) {
                    if system.HasPresetWithName(newName, this.m_modalTargetIsGlobal, this.m_modalTargetIndex) {
                        this.m_modalTitle.SetText("RENAME FAILED: NAME ALREADY EXISTS");
                        this.m_modalTitle.BindProperty(n"tintColor", n"MainColors.Red");
                        if IsDefined(player) {
                            GameObject.PlaySoundEvent(player, n"ui_menu_item_error");
                        }
                        return;
                    }
                    this.m_modalOverlay.SetVisible(false);
                    if this.m_modalTargetIsGlobal {
                        if !system.RenameGlobalPreset(this.m_modalTargetIndex, newName) {
                            this.ShowStatus("Rename failed. Check global storage.", 2);
                            this.HideModal();
                            return;
                        }
                        this.ShowStatus("GLOBAL PRESET RENAMED: " + newName, 0);
                    } else {
                        system.RenamePreset(this.m_modalTargetIndex, newName);
                        this.ShowStatus("LOCAL PRESET RENAMED: " + newName, 0);
                    }
                    if IsDefined(player) {
                        GameObject.PlaySoundEvent(player, n"ui_menu_item_craft");
                    }
                    this.RefreshList();
                } else {
                    this.m_modalOverlay.SetVisible(false);
                }
                break;

            case 3: // Standard Load
                this.m_modalOverlay.SetVisible(false);
                if IsDefined(this.m_modalTargetPreset) {
                    this.ExecuteLoad(this.m_modalTargetPreset, false);
                }
                break;

            case 4: // Delete
                this.m_modalOverlay.SetVisible(false);
                this.ExecuteDelete(this.m_modalTargetIndex);
                break;

            case 5: // ClearAll
                this.m_modalOverlay.SetVisible(false);
                this.ExecuteClearAll();
                break;

            case 6: // Confirmed Force Load
                this.m_modalOverlay.SetVisible(false);
                if IsDefined(this.m_modalTargetPreset) {
                    this.ExecuteLoad(this.m_modalTargetPreset, true);
                }
                break;

            case 7: // Confirmed Import from Clipboard
                this.m_modalOverlay.SetVisible(false);
                if IsDefined(this.m_importedCandidate) && IsDefined(system) {
                    let uniqueName: String = system.GetUniquePresetName(this.m_importedCandidate.GetPresetName(), this.m_isGlobalView);
                    this.m_importedCandidate.SetPresetName(uniqueName);

                    let added: Bool = false;
                    if this.m_isGlobalView {
                        added = system.AddGlobalPreset(this.m_importedCandidate);
                    } else {
                        added = system.AddPreset(this.m_importedCandidate);
                    }
                    if added {
                        this.ShowStatus("BUILD IMPORTED: " + uniqueName, 0);
                        if IsDefined(player) {
                            GameObject.PlaySoundEvent(player, n"ui_menu_item_craft");
                        }
                        this.RefreshList();
                    } else {
                        this.ShowStatus("IMPORT FAILED - CHECK STORAGE", 2);
                        if IsDefined(player) {
                            GameObject.PlaySoundEvent(player, n"ui_menu_item_error");
                        }
                    }
                }
                break;
        }

        this.m_modalMode = 0;
    }

    // Callback when user clicks "FORCE LOAD (MODIFIES SAVE)" in the modal popup
    protected cb func OnModalForceClicked(widget: wref<inkWidget>) {
        if this.m_modalMode == 3 {
            this.ShowForceLoadWarning();
        }
    }

    // Transitions the modal in-place into the Force Load Warning / Confirmation screen
    private func ShowForceLoadWarning() {
        let player: ref<PlayerPuppet> = this.GetPlayer();
        this.m_modalMode = 6;
        this.m_modalTitle.SetText(this.m_isGlobalView ? "FORCE LOAD / GLOBAL" : "FORCE LOAD / THIS SAVE");
        this.m_modalTitle.BindProperty(n"tintColor", n"MainColors.Red");

        let warnMsg: String = "Force Load equips this entire build by automatically granting what your character is missing:\n\n";
        warnMsg += "• Points Deficit: Adds any missing Attribute, Perk, and Capacity points to your character.\n";
        warnMsg += "• Gear Deficit: Spawns unowned Cyberware, Weapons, and Quickhacks directly into your backpack.\n";
        warnMsg += "• Grants are permanent. Capacity is calculated after adding available gear and applying perks.\n\n";
        warnMsg += "(If you only want to use your existing points and gear, choose Standard Load instead).";

        this.m_modalMessage.SetText(this.m_modalTargetPreset.GetPresetName() + "\n" + warnMsg);
        this.m_modalInputContainer.SetVisible(false);
        this.m_modalTogglesRow.SetVisible(false);
        this.m_modalForceRow.SetVisible(false);

        this.m_modalConfirmBtn.SetText("AUTO-GRANT & FORCE LOAD");
        this.m_modalConfirmBtn.SetTextColor(n"MainColors.Red");

        this.m_modalCancelBtn.SetText("BACK TO AUDIT");
        this.m_modalCancelBtn.SetTextColor(n"MainColors.Blue");

        if IsDefined(player) {
            GameObject.PlaySoundEvent(player, n"ui_menu_item_error");
        }
    }

    public func IsModalOpen() -> Bool {
        return IsDefined(this.m_modalOverlay) && this.m_modalOverlay.IsVisible();
    }

    public func HideModal() -> Void {
        if IsDefined(this.m_modalOverlay) {
            this.m_modalOverlay.SetVisible(false);
        }
        this.m_modalTargetAudit = null;
        this.m_modalMode = 0;
    }

    public func SetBackgroundVisible(visible: Bool) -> Void {
        if IsDefined(this.m_pageBg) {
            this.m_pageBg.SetVisible(visible);
        }
    }

    // Callback when user cancels or closes the modal popup
    protected cb func OnModalCancelClicked(widget: wref<inkWidget>) {
        let player: ref<PlayerPuppet> = this.GetPlayer();

        if this.m_modalMode == 6 {
            // Player clicked "BACK TO AUDIT": return to the audit report view
            if IsDefined(this.m_modalTargetPreset) {
                this.OnPresetLoadRequested(this.m_modalTargetPreset);
                return;
            }
        }

        this.m_modalOverlay.SetVisible(false);
        this.m_modalTargetAudit = null;
        this.m_modalMode = 0;
        if IsDefined(player) {
            GameObject.PlaySoundEvent(player, n"ui_menu_item_close");
        }
    }

    // Executes the actual snapshot creation
    private func ExecuteSnapshot(presetName: String) {
        let player: ref<PlayerPuppet> = this.GetPlayer();
        let system: ref<BuildPresetSystem> = BuildPresetSystem.GetInstance(GetGameInstance());

        if !IsDefined(player) || !IsDefined(system) {
            return;
        }

        let isDuplicate: Bool = system.HasPresetWithName(presetName, this.m_isGlobalView);
        let finalName: String = isDuplicate ? system.GetUniquePresetName(presetName, this.m_isGlobalView) : presetName;

        let snapshot: ref<BuildPreset> = BuildPresetManager.TakeSnapshot(player, finalName, this.m_snapshotIncludeWeapons, this.m_snapshotIncludeQuickhacks);
        if IsDefined(snapshot) {
            let added: Bool = false;
            if this.m_isGlobalView {
                added = system.AddGlobalPreset(snapshot);
                if added {
                    if isDuplicate {
                        this.ShowStatus("SNAPSHOT SAVED AS '" + finalName + "' TO AVOID DUPLICATES", 1);
                    } else {
                        this.ShowStatus("SNAPSHOT SAVED TO GLOBAL: " + finalName, 0);
                    }
                } else {
                    this.ShowStatus("GLOBAL SAVE FAILED - CHECK STORAGE", 2);
                    GameObject.PlaySoundEvent(player, n"ui_menu_item_error");
                    return;
                }
            } else {
                added = system.AddPreset(snapshot);
                if added {
                    if isDuplicate {
                        this.ShowStatus("SNAPSHOT SAVED AS '" + finalName + "' TO AVOID DUPLICATES", 1);
                    } else {
                        this.ShowStatus("SNAPSHOT SAVED TO THIS SAVE: " + finalName, 0);
                    }
                } else {
                    this.ShowStatus("FAILED: LOCAL PRESET LIMIT REACHED (20 max)", 2);
                    GameObject.PlaySoundEvent(player, n"ui_menu_item_error");
                    return;
                }
            }

            player.SetWarningMessage("Build '" + finalName + "' saved!", SimpleMessageType.Neutral);
            GameObject.PlaySoundEvent(player, n"ui_perk_buy");

            this.RefreshList();
        } else {
            this.ShowStatus("FAILED TO SNAPSHOT CURRENT BUILD", 2);
            GameObject.PlaySoundEvent(player, n"ui_menu_item_error");
        }
    }

    // Executes loading of a preset (Standard or Force Load)
    private func ExecuteLoad(preset: ref<BuildPreset>, forceLoad: Bool) {
        let player: ref<PlayerPuppet> = this.GetPlayer();
        if IsDefined(player) && IsDefined(preset) {
            let res: Int32 = BuildPresetManager.LoadPreset(player, preset, forceLoad, this.m_modalTargetAudit);
            this.m_modalTargetAudit = null;
            if res == 1 {
                this.m_activeVSnapshot = null;
                if forceLoad {
                    this.ShowStatus("FORCE LOADED: " + preset.GetPresetName() + " (points & items auto-granted)!", 0);
                } else {
                    this.ShowStatus("LOADED: " + preset.GetPresetName() + " applied successfully!", 0);
                }
            } else if res == 2 {
                this.m_activeVSnapshot = null;
                this.ShowStatus("LOADED: " + preset.GetPresetName() + " (some perks or equipment skipped)", 1);
            } else if res == -4 {
                this.ShowStatus("LOAD FAILED: Insufficient cyberware capacity. No changes made.", 2);
            } else if res == 3 {
                this.m_activeVSnapshot = null;
                this.ShowStatus("PARTIAL LOAD: Quickhack layout incomplete. Check your cyberdeck.", 1);
            } else if res == -1 {
                this.ShowStatus("LOAD FAILED: Insufficient Attribute Points (use Force Load)", 2);
                GameObject.PlaySoundEvent(player, n"ui_menu_item_error");
            } else if res == -2 {
                this.ShowStatus("LOAD FAILED: Insufficient Perk Points (use Force Load)", 2);
                GameObject.PlaySoundEvent(player, n"ui_menu_item_error");
            } else if res == -3 {
                this.ShowStatus("LOAD FAILED: Relic locked or insufficient Relic points", 2);
                GameObject.PlaySoundEvent(player, n"ui_menu_item_error");
            } else {
                this.ShowStatus("LOAD FAILED: Validation error", 2);
                GameObject.PlaySoundEvent(player, n"ui_menu_item_error");
            }
            this.m_activeVSnapshot = null;
            this.m_preview = null;
            this.UpdateOverview();
        }
    }

    // Executes deletion of a preset
    private func ExecuteDelete(index: Int32) {
        let player: ref<PlayerPuppet> = this.GetPlayer();
        let system: ref<BuildPresetSystem> = BuildPresetSystem.GetInstance(GetGameInstance());

        if IsDefined(system) {
            if this.m_isGlobalView {
                system.DeleteGlobalPreset(index);
                if !system.IsCETAvailable() { this.ShowStatus("Delete failed. Check global storage.", 2); return; }
                this.ShowStatus("GLOBAL PRESET DELETED", 1);
            } else {
                system.DeletePreset(index);
                this.ShowStatus("LOCAL PRESET DELETED", 1);
            }
            this.RefreshList();
        }

        if IsDefined(player) {
            player.SetWarningMessage("Preset deleted.", SimpleMessageType.Neutral);
            GameObject.PlaySoundEvent(player, n"ui_menu_item_disassemble");
        }
    }

    // Executes clear all presets
    private func ExecuteClearAll() {
        let player: ref<PlayerPuppet> = this.GetPlayer();
        let system: ref<BuildPresetSystem> = BuildPresetSystem.GetInstance(GetGameInstance());

        if IsDefined(system) {
            if this.m_isGlobalView {
                system.ClearGlobalPresets();
                if !system.IsCETAvailable() { this.ShowStatus("Clear failed. Check global storage.", 2); return; }
                this.ShowStatus("ALL GLOBAL PRESETS CLEARED", 1);
            } else {
                system.ClearAll();
                this.ShowStatus("ALL LOCAL PRESETS CLEARED", 1);
            }
            this.RefreshList();
        }

        if IsDefined(player) {
            player.SetWarningMessage("All build presets cleared.", SimpleMessageType.Neutral);
            GameObject.PlaySoundEvent(player, n"ui_menu_item_disassemble");
        }
    }

    private func GetPlayer() -> ref<PlayerPuppet> {
        return GameInstance.GetPlayerSystem(GetGameInstance()).GetLocalPlayerControlledGameObject() as PlayerPuppet;
    }

    public static func Create() -> ref<BuildManagerPageController> {
        let self: ref<BuildManagerPageController> = new BuildManagerPageController();
        self.CreateInstance();
        return self;
    }
}
