// ============================================================================
// Cyberpunk Build Manager - Native Hub Menu Integration
// Language: Redscript (.reds)
// Path: r6\scripts\CyberpunkBuildManager\UI\HubMenuIntegration.reds
// ============================================================================

import Codeware.UI.*
import CyberpunkBuildManager.UI.*

// ----------------------------------------------------------------------------
// 1. Native Heading Tab Registration
// Hook into HubMenuUtility.CreateMenuData to add "BUILDS" to the top carousel
// alongside CYBERWARE, INVENTORY, MAP, CHARACTER, JOURNAL, CRAFTING.
// ----------------------------------------------------------------------------
@wrapMethod(HubMenuUtility)
public static func CreateMenuData(player: wref<PlayerPuppet>) -> ref<MenuDataBuilder> {
    let builder: ref<MenuDataBuilder> = wrappedMethod(player);
    
    let buildData: MenuData;
    buildData.label = "BUILDS";
    buildData.fullscreenName = n"build_manager_page";
    buildData.identifier = 9998;
    buildData.parentIdentifier = EnumInt(HubMenuItems.None); // Native top-level tab
    buildData.disabled = false;
    buildData.icon = n"ico_skills";
    
    ArrayPush(builder.m_data, buildData);
    return builder;
}

// ----------------------------------------------------------------------------
// 2. Hub Menu Page Controller Lifecycle & Screen Router
// ----------------------------------------------------------------------------
@addField(MenuHubGameController)
private let m_buildManagerPage: ref<BuildManagerPageController>;

@wrapMethod(MenuHubGameController)
protected cb func OnInitialize() -> Bool {
    let result: Bool = wrappedMethod();

    let root: ref<inkCompoundWidget> = this.GetRootCompoundWidget();
    this.m_buildManagerPage = BuildManagerPageController.Create();
    this.m_buildManagerPage.Reparent(root);
    this.m_buildManagerPage.GetRootWidget().SetVisible(false);

    return result;
}

@wrapMethod(MenuHubGameController)
protected cb func OnOpenMenuRequest(evt: ref<OpenMenuRequest>) -> Bool {
    let isBuildPage: Bool = Equals(evt.m_eventData.fullscreenName, n"build_manager_page") || Equals(evt.m_menuName, n"build_manager_page");
    
    if isBuildPage {
        if IsDefined(this.m_buildManagerPage) {
            this.m_buildManagerPage.SetBackgroundVisible(false);
            this.m_buildManagerPage.GetRootWidget().SetVisible(true);
            this.m_buildManagerPage.RefreshList(); // Dynamically update presets list on open
        }
        // Keep the top carousel header active for seamless navigation
        this.m_subMenuCtrl.SetActive(true);
        this.m_menuCtrl.SetActive(false);
        this.UnregisterFromGlobalInputCallback(n"OnPostOnRelease", this, n"OnButtonRelease");
        this.UnregisterFromGlobalInputCallback(n"OnPostOnRelease", this, n"OnBuildNavigation");
        this.RegisterToGlobalInputCallback(n"OnPostOnRelease", this, n"OnBuildNavigation");
    } else {
        if IsDefined(this.m_buildManagerPage) && this.m_buildManagerPage.GetRootWidget().IsVisible() {
            if this.m_buildManagerPage.IsModalOpen() {
                this.m_buildManagerPage.HideModal();
            }
            this.m_buildManagerPage.GetRootWidget().SetVisible(false);
            this.UnregisterFromGlobalInputCallback(n"OnPostOnRelease", this, n"OnBuildNavigation");
            this.RegisterToGlobalInputCallback(n"OnPostOnRelease", this, n"OnButtonRelease");
        }
    }

    return wrappedMethod(evt);
}

@addMethod(MenuHubGameController)
protected cb func OnBuildNavigation(evt: ref<inkPointerEvent>) -> Bool {
    return this.m_buildManagerPage.Navigate(evt);
}

@wrapMethod(MenuHubGameController)
protected cb func OnBackActionCallback(evt: ref<BackActionCallback>) -> Bool {
    if IsDefined(this.m_buildManagerPage) && this.m_buildManagerPage.GetRootWidget().IsVisible() {
        if this.m_buildManagerPage.CloseLayer() {
            return true;
        }
        this.m_buildManagerPage.GetRootWidget().SetVisible(false);
        this.m_subMenuCtrl.SetActive(false);
        this.m_menuCtrl.SetActive(true);
        this.UnregisterFromGlobalInputCallback(n"OnPostOnRelease", this, n"OnBuildNavigation");
        this.RegisterToGlobalInputCallback(n"OnPostOnRelease", this, n"OnButtonRelease");
        return true;
    }
    return wrappedMethod(evt);
}
