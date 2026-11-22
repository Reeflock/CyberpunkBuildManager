// ============================================================================
// Cyberpunk Build Manager - Native Ripperdoc Hub Menu Integration
// Language: Redscript (.reds)
// Path: r6\scripts\CyberpunkBuildManager\UI\VendorHubIntegration.reds
// ============================================================================

import Codeware.UI.*
import CyberpunkBuildManager.UI.*

// ----------------------------------------------------------------------------
// 1. Intercept Glamdoc Switch on MenuScenario_Vendor for BUILDS Tab
// Closes any active sub-menu (ripperdoc, trade, character) without opening Glamdoc
// ----------------------------------------------------------------------------
@wrapMethod(MenuScenario_Vendor)
protected cb func OnSwitchToGlamdoc(opt userData: ref<IScriptable>) -> Void {
    let vendorUserData: ref<VendorUserData> = userData as VendorUserData;
    if IsDefined(vendorUserData) && Equals(vendorUserData.menu, "BUILDS") {
        this.CloseMenu();
        return;
    }
    wrappedMethod(userData);
}

// ----------------------------------------------------------------------------
// 2. Extend VendorHubMenuGameController with Build Manager Page & Tab Index
// ----------------------------------------------------------------------------
@addField(VendorHubMenuGameController)
private let m_buildManagerPage: ref<BuildManagerPageController>;

@addField(VendorHubMenuGameController)
private let m_buildsTabIndex: Int32;

// ----------------------------------------------------------------------------
// 3. Lifecycle Hook: Initialize Build Manager Page inside Vendor Hub
// ----------------------------------------------------------------------------
@wrapMethod(VendorHubMenuGameController)
protected cb func OnInitialize() -> Void {
    wrappedMethod();

    let root: ref<inkCompoundWidget> = this.GetRootCompoundWidget();
    this.m_buildManagerPage = BuildManagerPageController.Create();
    this.m_buildManagerPage.Reparent(root);
    this.m_buildManagerPage.GetRootWidget().SetVisible(false);
    // NOTE: m_buildsTabIndex is intentionally NOT set here.
    // SetupMenuTabs() runs before OnInitialize() in the engine lifecycle,
    // so setting it here would clobber the value already assigned by SetupMenuTabs.
    // The Int32 zero-default is safe; SetupMenuTabs will assign the correct index (>= 3).
}

// ----------------------------------------------------------------------------
// 4. Tab Bar Setup: Replace SetupMenuTabs to Build Clean 5-Tab Radio Group
// ----------------------------------------------------------------------------
@replaceMethod(VendorHubMenuGameController)
private func SetupMenuTabs(tutorialFinished: Bool) -> Void {
    let labels: array<String>;
    let icons: array<String>;
    let cyberwareTutorial: Bool;
    let psmBlackboard: ref<IBlackboard>;
    let isCraftingAvailable: Bool = true;

    psmBlackboard = this.m_player.GetPlayerStateMachineBlackboard();
    isCraftingAvailable = (psmBlackboard.GetInt(GetAllBlackboardDefs().PlayerStateMachine.Combat) != EnumInt(gamePSMCombat.InCombat)) && !StatusEffectSystem.ObjectHasStatusEffectWithTag(this.m_player, n"NoCrafting");
    inkWidgetRef.SetVisible(this.m_tabRootContainer, false);

    if IsDefined(this.m_vendorUserData) && this.m_isRipperdoc {
        cyberwareTutorial = (this.m_VendorDataManager.GetVendorID() == t"Vendors.wat_lch_ripperdoc_01") && (this.m_questSystem.GetFact(n"q001_ripperdoc_done") == 0);
        cyberwareTutorial = cyberwareTutorial || ((((this.m_questSystem.GetFact(n"mq048_active") > 0) && (this.m_questSystem.GetFact(n"mq048_done") == 0)) || (this.m_questSystem.GetFact(n"ep1_standalone") > 0)) && (this.m_questSystem.GetFact(n"ep1_ripperdoc_tutorial_seen") == 0));
        cyberwareTutorial = cyberwareTutorial && !tutorialFinished;
        this.m_tabRoot = inkWidgetRef.GetController(this.m_tabRootRef) as TabRadioGroup;

        if !cyberwareTutorial {
            // Tab 0: TRADE
            ArrayPush(labels, "UI-PanelNames-TRADE");
            ArrayPush(icons, "ico_cyberware");

            // Tab 1: CYBERWARE
            ArrayPush(labels, "UI-PanelNames-CYBERWARE");
            ArrayPush(icons, "ico_cyberware");

            // Tab 2: CHARACTER
            ArrayPush(labels, "UI-PanelNames-CHARACTER");
            ArrayPush(icons, "ico_cyberware");

            // Tab 3: CRAFTING (if available)
            if isCraftingAvailable {
                ArrayPush(labels, "Gameplay-RPG-Skills-CraftingName");
                ArrayPush(icons, "ico_cyberware");
            }

            // Tab BUILDS
            this.m_buildsTabIndex = ArraySize(labels);
            ArrayPush(labels, "BUILDS");
            ArrayPush(icons, "ico_skills");

            let totalTabs: Int32 = ArraySize(labels);
            this.m_tabRoot.SetData(totalTabs, null, labels, icons);
            inkWidgetRef.SetVisible(this.m_tabRootContainer, true);
            this.m_tabRoot.RegisterToCallback(n"OnValueChanged", this, n"OnValueChanged");
            this.m_activeMenu = 1;
            this.m_tabRoot.Toggle(1);
            this.OnValueChanged(this.m_tabRoot, 1);
        } else {
            this.m_buildsTabIndex = -1;
            ArrayPush(labels, "UI-PanelNames-CYBERWARE");
            ArrayPush(icons, "ico_cyberware");
            this.m_tabRoot.SetData(1, null, labels, icons);
            inkWidgetRef.SetVisible(this.m_tabRootContainer, true);
            this.m_tabRoot.RegisterToCallback(n"OnValueChanged", this, n"OnValueChanged");
            this.m_activeMenu = 1;
            this.m_tabRoot.Toggle(1);
            this.OnValueChanged(this.m_tabRoot, 1);
        }
    } else if IsDefined(this.m_vendorUserData) && this.m_isGlamdoc {
        this.OnValueChanged(this.m_tabRoot, 4);
    } else {
        this.m_activeMenu = 0;
        this.m_vendorUserData.menu = "TRADE";
        this.m_menuEventDispatcher.SpawnEvent(n"OnSwitchToVendor", this.m_vendorUserData);
    }
}

// ----------------------------------------------------------------------------
// 5. Tab Selection Router: Replace OnValueChanged to prevent Glamdoc hijacking
// ----------------------------------------------------------------------------
@replaceMethod(VendorHubMenuGameController)
protected cb func OnValueChanged(controller: wref<inkRadioGroupController>, selectedIndex: Int32) -> Void {
    inkWidgetRef.SetVisible(this.m_playerWeight, true);
    if this.m_isChangedManually {
        this.m_isChangedManually = false;
        return;
    }

    // Handle BUILDS tab selection
    if this.m_isRipperdoc && this.m_buildsTabIndex > 0 && selectedIndex == this.m_buildsTabIndex {
        if !IsDefined(this.m_buildManagerPage) {
            let root: ref<inkCompoundWidget> = this.GetRootCompoundWidget();
            if IsDefined(root) {
                this.m_buildManagerPage = BuildManagerPageController.Create();
                this.m_buildManagerPage.Reparent(root);
                this.m_buildManagerPage.GetRootWidget().SetVisible(false);
            }
        }
        if IsDefined(this.m_buildManagerPage) {
            this.m_buildManagerPage.SetBackgroundVisible(true);
            this.m_buildManagerPage.GetRootWidget().SetVisible(true);
            this.m_buildManagerPage.RefreshList();
        }
        inkWidgetRef.SetVisible(this.m_playerWeight, false);
        this.m_activeMenu = selectedIndex;
        this.m_vendorUserData.menu = "BUILDS";
        if IsDefined(this.m_menuEventDispatcher) {
            this.m_menuEventDispatcher.SpawnEvent(n"OnSwitchToGlamdoc", this.m_vendorUserData);
        }
        this.ForceResetCursorType();
        return;
    }

    // Hide BUILDS page when switching to standard vendor tabs
    if IsDefined(this.m_buildManagerPage) {
        this.m_buildManagerPage.GetRootWidget().SetVisible(false);
    }

    switch selectedIndex {
        case 0:
            this.m_vendorUserData.menu = "TRADE";
            this.m_menuEventDispatcher.SpawnEvent(n"OnSwitchToVendor", this.m_vendorUserData);
            break;
        case 1:
            this.m_vendorUserData.menu = "CYBERWARE";
            inkWidgetRef.SetVisible(this.m_playerWeight, false);
            this.m_menuEventDispatcher.SpawnEvent(n"OnSwitchToRipperDoc", this.m_vendorUserData);
            break;
        case 2:
            this.m_vendorUserData.menu = "CHARACTER";
            this.m_menuEventDispatcher.SpawnEvent(n"OnSwitchToCharacter", this.m_vendorUserData);
            break;
        case 3:
            this.m_vendorUserData.menu = "CRAFTING";
            this.m_menuEventDispatcher.SpawnEvent(n"OnSwitchToCrafting", this.m_vendorUserData);
            break;
        case 4:
            // ONLY spawn Glamdoc if the vendor is actually a Glamdoc appearance vendor!
            if this.m_isGlamdoc {
                this.m_vendorUserData.menu = "GLAMDOC";
                inkWidgetRef.SetVisible(this.m_playerWeight, false);
                this.m_menuEventDispatcher.SpawnEvent(n"OnSwitchToGlamdoc", this.m_vendorUserData);
            }
            break;
    };

    this.m_activeMenu = selectedIndex;
    if selectedIndex == 0 {
        this.NotifyActivePanel(HubVendorMenuItems.Trade);
    } else if selectedIndex == 1 {
        this.NotifyActivePanel(HubVendorMenuItems.Cyberware);
    }
    this.ForceResetCursorType();
}

// ----------------------------------------------------------------------------
// 6. Input Router: Support Full 5-Tab Bumper Cycling and Safe Back Navigation
// ----------------------------------------------------------------------------
@replaceMethod(VendorHubMenuGameController)
protected cb func OnButtonRelease(evt: ref<inkPointerEvent>) -> Bool {
    if evt.IsHandled() {
        return false;
    }

    let maxTabs: Int32 = (this.m_isRipperdoc && this.m_buildsTabIndex > 0) ? this.m_buildsTabIndex : 3;

    // Bumper Left (Prior Menu)
    if evt.IsAction(n"prior_menu") {
        this.PlayRumble(RumbleStrength.SuperLight, RumbleType.Pulse, RumblePosition.Left);
        this.m_activeMenu -= 1;
        if this.m_activeMenu < 0 {
            this.m_activeMenu = maxTabs;
        }
        this.m_tabRoot.Toggle(this.m_activeMenu);
        evt.Handle();
        return true;
    }

    // Bumper Right (Next Menu)
    if evt.IsAction(n"next_menu") {
        this.PlayRumble(RumbleStrength.SuperLight, RumbleType.Pulse, RumblePosition.Right);
        this.m_activeMenu += 1;
        if this.m_activeMenu > maxTabs {
            this.m_activeMenu = 0;
        }
        this.m_tabRoot.Toggle(this.m_activeMenu);
        evt.Handle();
        return true;
    }

    // Back / Cancel Navigation (Esc / B Button)
    if evt.IsAction(n"back") {
        if StatusEffectSystem.ObjectHasStatusEffectWithTag(this.GetPlayerControlledObject(), n"LockInHubMenu") {
            return false;
        }

        // If inside BUILDS tab:
        if IsDefined(this.m_buildManagerPage) && this.m_buildManagerPage.GetRootWidget().IsVisible() {
            if this.m_buildManagerPage.IsModalOpen() {
                this.m_buildManagerPage.HideModal();
            } else {
                this.m_tabRoot.Toggle(1); // Return cleanly to CYBERWARE tab
            }
            evt.Handle();
            return true;
        }

        if Equals(this.m_vendorUserData.menu, "CHARACTER") || Equals(this.m_vendorUserData.menu, "GLAMDOC") {
            return false;
        }

        this.CloseVendor();
        evt.Handle();
        return true;
    }

    return false;
}
