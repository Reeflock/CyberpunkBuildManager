"""Static contracts only. Run from the checkout with Python 3."""
from pathlib import Path
import re
import unittest


ROOT = Path(__file__).resolve().parents[1] / "r6/scripts/CyberpunkBuildManager"
PAGE = (ROOT / "UI/BuildManagerPageController.reds").read_text(encoding="utf8")
MANAGER = (ROOT / "Core/BuildPresetManager.reds").read_text(encoding="utf8")


VIEW = (ROOT / "UI/BuildInspectorView.reds").read_text(encoding="utf8")
ROW = (ROOT / "UI/PresetListItemController.reds").read_text(encoding="utf8")


class BuildsUI(unittest.TestCase):
    def test_cross_controller_callbacks(self):
        for source, owner, receiver in ((VIEW, PAGE, "page"), (ROW, ROW, "this")):
            wired = set(re.findall(receiver + r', n"(On\w+)"', source))
            self.assertTrue(wired)
            self.assertFalse(wired - set(re.findall(r'cb func (On\w+)\(', owner)))

    def test_shared_inspector(self):
        self.assertIn("this.RenderInspector(this.m_compact, devData)", PAGE)
        self.assertIn("this.RenderInspector(this.m_expanded, devData)", PAGE)
        self.assertIn("view.Bind(targetPreset, this.m_preview", PAGE)
        self.assertIn("this.m_positions[this.m_scrollTab]", PAGE)
        for token in ("AuditPreset(", "TakeSnapshot(", "RefreshList(", "LoadPreset("):
            self.assertNotIn(token, VIEW)
        for name in ("OnExpandClicked", "Collapse", "OnCompareClicked"):
            handler = PAGE.split("func " + name + "(", 1)[1].split("\n    }", 1)[0]
            self.assertNotIn("m_inspectorActiveTab =", handler)
            self.assertNotIn("RefreshList(", handler)

    def test_layer_order_and_host_cleanup(self):
        self.assertLess(PAGE.index("CreateExpanded(root"), PAGE.index("shield.Reparent(root)"))
        self.assertLess(PAGE.index("shield.Reparent(root)"), PAGE.index("modalOverlay.Reparent(root)"))
        for file in ("HubMenuIntegration.reds", "VendorHubIntegration.reds"):
            host = (ROOT / "UI" / file).read_text(encoding="utf8")
            for hook in ("Navigate(evt)", "CloseLayer()", "LeavePage()"):
                self.assertIn("m_buildManagerPage." + hook, host)

    def test_six_card_viewport(self):
        height = float(re.search(r'root.SetSize\(Vector2\([\d.]+, ([\d.]+)', ROW)[1])
        viewport = float(re.search(r'listScrollWrapper.SetSize\(Vector2\([\d.]+, ([\d.]+)', PAGE)[1])
        margins = re.search(r'listContainer.SetChildMargin\(inkMargin\(0.0, ([\d.]+), 0.0, ([\d.]+)', PAGE)
        self.assertGreaterEqual(viewport, 6 * (height + sum(map(float, margins.groups()))))

    def test_callbacks(self):
        registered = set(re.findall(r'this, n"(On\w+)"', PAGE))
        handlers = set(re.findall(r'cb func (On\w+)\(', PAGE))
        self.assertFalse(registered - handlers)
        self.assertTrue({"OnPinClicked", "OnOverwriteClicked", "OnSearchInput"} <= registered)

    def test_row_actions_and_no_inventory_scans(self):
        row = (ROOT / "UI/PresetListItemController.reds").read_text(encoding="utf8")
        self.assertEqual(re.findall(r'CompactButton.Action\(.*?this, n"(On\w+)"', row),
                         ["OnLoad", "OnMore"])
        for direct_action in ("LoadPreset(", "DeletePreset(", "ReplaceBuild("):
            self.assertNotIn(direct_action, row)
        listing = PAGE.split("private func RenderList()", 1)[1].split("public func ShowStatus", 1)[0]
        for body in (row, listing):
            for operation in ("AuditPreset(", "GetItemList(", "TakeSnapshot("):
                self.assertNotIn(operation, body)

    def test_preview_is_read_only(self):
        preview = MANAGER.split("private static func LoadoutCapacity(", 1)[1].split(
            "public static func ExecuteAdder(", 1)[0]
        for operation in ("GiveItem", "OnEquipRequest", "EquipItem(", "SetDevPoints",
                          "BuyNewPerk", "CBMInstallProgram", "CBMRemoveProgram",
                          "AddSavedModifier", "SetFactStr"):
            self.assertNotIn(operation, preview)
        self.assertIn("preview.plannedDeck", preview)
        self.assertIn("audit.missingWeaponsCount == 0", preview)
        self.assertIn("audit.missingQuickhacksCount == 0", preview)

    def test_metadata_is_private(self):
        codec = (ROOT / "Core/BuildCodeCodec.reds").read_text(encoding="utf8")
        model = (ROOT / "Core/BuildPreset.reds").read_text(encoding="utf8")
        clone = model.split("public func Clone()", 1)[1].split("return copy;", 1)[0]
        for field in ("libraryId", "createdOrder", "updatedOrder", "pinned"):
            self.assertNotIn(field, codec)
            self.assertNotIn(field, clone)

    def test_compact_button_top_left_anchor(self):
        button = (ROOT / "UI/CompactButton.reds").read_text(encoding="utf8")
        self.assertIn("protected func CreateWidgets()", button)
        self.assertIn("super.CreateWidgets();", button)
        self.assertIn("this.m_root.SetAnchor(inkEAnchor.TopLeft);", button)
        self.assertIn("this.m_root.SetAnchorPoint(Vector2(0.0, 0.0));", button)

    def test_rect_applies_alpha_and_backdrops_fill(self):
        widgets = (ROOT / "UI/BuildWidgets.reds").read_text(encoding="utf8")
        self.assertIn("rect.SetOpacity(tint.Alpha);", widgets)
        self.assertIn("outside.SetAnchor(inkEAnchor.Fill);", PAGE)
        self.assertIn("shade.SetAnchor(inkEAnchor.Fill);", VIEW)
        self.assertIn("this.m_bg.SetOpacity(selected ? 0.78 : 0.72);", ROW)

    def test_no_from_tdbid_sentinel_comparison(self):
        preset = (ROOT / "Core/BuildPreset.reds").read_text(encoding="utf8")
        self.assertNotIn("target != ItemID.FromTDBID(saved)", preset)
        self.assertNotIn("target == ItemID.FromTDBID(record)", MANAGER)
        self.assertIn("exactOwned && ItemID.IsValid(target)", preset)
        self.assertEqual(MANAGER.count("ItemID.IsValid(target) && ts.HasItem(player, target)"), 2)

    def test_side_upgrade_and_equipped_gear_checks(self):
        preset = (ROOT / "Core/BuildPreset.reds").read_text(encoding="utf8")
        self.assertIn("private static func IsSideUpgradePair(", preset)
        self.assertIn("SideUpgradeItem().GetID() == b", preset)
        self.assertIn("SideUpgradeItem().GetID() == a", preset)
        self.assertIn("!sideUpgradeMatch && exactOwned", preset)
        self.assertIn("ItemID.GetTDBID(current) == ItemID.GetTDBID(target)", MANAGER)
        self.assertIn("keepEquippedW", MANAGER)
        self.assertIn("keepEquippedQ", MANAGER)

    def test_centered_safe_canvas(self):
        self.assertIn("mainLayout.SetSize(Vector2(3840.0, 1940.0));", PAGE)
        self.assertIn("mainLayout.SetAnchor(inkEAnchor.Centered);", PAGE)
        self.assertIn("menuLayer.SetSize(Vector2(3840.0, 1940.0));", PAGE)
        self.assertIn("menuLayer.SetAnchor(inkEAnchor.Centered);", PAGE)
        self.assertIn("BuildWidgets.Panel(menuLayer,", PAGE)


if __name__ == "__main__":
    unittest.main()
