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
// 4. Tab Bar Setup: Non-destructive wrap of SetupMenuTabs to inject BUILDS tab
// ----------------------------------------------------------------------------
@wrapMethod(VendorHubMenuGameController)
private func SetupMenuTabs(tutorialFinished: Bool) -> Void {
    wrappedMethod(tutorialFinished);

    if !this.m_isRipperdoc || !IsDefined(this.m_vendorUserData) {
        this.m_buildsTabIndex = -1;
        return;
    }

    let cyberwareTutorial: Bool = (this.m_VendorDataManager.GetVendorID() == t"Vendors.wat_lch_ripperdoc_01") && (this.m_questSystem.GetFact(n"q001_ripperdoc_done") == 0);
    cyberwareTutorial = cyberwareTutorial || ((((this.m_questSystem.GetFact(n"mq048_active") > 0) && (this.m_questSystem.GetFact(n"mq048_done") == 0)) || (this.m_questSystem.GetFact(n"ep1_standalone") > 0)) && (this.m_questSystem.GetFact(n"ep1_ripperdoc_tutorial_seen") == 0));
    cyberwareTutorial = cyberwareTutorial && !tutorialFinished;

    if cyberwareTutorial {
        this.m_buildsTabIndex = -1;
        return;
    }

    let labels: array<String>;
    let icons: array<String>;
    let psmBlackboard: ref<IBlackboard> = this.m_player.GetPlayerStateMachineBlackboard();
    let isCraftingAvailable: Bool = (psmBlackboard.GetInt(GetAllBlackboardDefs().PlayerStateMachine.Combat) != EnumInt(gamePSMCombat.InCombat)) && !StatusEffectSystem.ObjectHasStatusEffectWithTag(this.m_player, n"NoCrafting");

    ArrayPush(labels, "UI-PanelNames-TRADE");
    ArrayPush(icons, "ico_cyberware");

    ArrayPush(labels, "UI-PanelNames-CYBERWARE");
    ArrayPush(icons, "ico_cyberware");

    ArrayPush(labels, "UI-PanelNames-CHARACTER");
    ArrayPush(icons, "ico_cyberware");

    if isCraftingAvailable {
        ArrayPush(labels, "Gameplay-RPG-Skills-CraftingName");
        ArrayPush(icons, "ico_cyberware");
    }

    this.m_buildsTabIndex = ArraySize(labels);
    ArrayPush(labels, "BUILDS");
    ArrayPush(icons, "ico_skills");

    let totalTabs: Int32 = ArraySize(labels);
    this.m_tabRoot.SetData(totalTabs, null, labels, icons);
    inkWidgetRef.SetVisible(this.m_tabRootContainer, true);

    this.m_activeMenu = 1;
    this.m_tabRoot.Toggle(1);
    this.OnValueChanged(this.m_tabRoot, 1);
}

// ----------------------------------------------------------------------------
// 5. Tab Selection Router: Non-destructive wrap of OnValueChanged
// Intercepts BUILDS tab early to prevent Glamdoc switch hijacking
// ----------------------------------------------------------------------------
@wrapMethod(VendorHubMenuGameController)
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
    if IsDefined(this.m_buildManagerPage) && this.m_buildManagerPage.GetRootWidget().IsVisible() {
        this.m_buildManagerPage.GetRootWidget().SetVisible(false);
    }

    wrappedMethod(controller, selectedIndex);
}

// ----------------------------------------------------------------------------
// 6. Input Router: Non-destructive wrap of OnButtonRelease
// Supports dynamic bumper cycling and safe Back navigation
// ----------------------------------------------------------------------------
@wrapMethod(VendorHubMenuGameController)
protected cb func OnButtonRelease(evt: ref<inkPointerEvent>) -> Bool {
    if evt.IsHandled() {
        return false;
    }

    // Back / Cancel Navigation (Esc / B Button) inside BUILDS tab
    if IsDefined(this.m_buildManagerPage) && this.m_buildManagerPage.GetRootWidget().IsVisible() {
        if evt.IsAction(n"back") {
            if StatusEffectSystem.ObjectHasStatusEffectWithTag(this.GetPlayerControlledObject(), n"LockInHubMenu") {
                return false;
            }

            // If inside BUILDS tab:
            if this.m_buildManagerPage.IsModalOpen() {
                this.m_buildManagerPage.HideModal();
            } else {
                this.m_tabRoot.Toggle(1); // Return cleanly to CYBERWARE tab
            }
            evt.Handle();
            return true;
        }
    }

    // Dynamic Bumper Navigation for Ripperdoc
    if this.m_isRipperdoc && this.m_buildsTabIndex > 0 {
        let maxTabs: Int32 = this.m_buildsTabIndex;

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
    }

    return wrappedMethod(evt);
}
