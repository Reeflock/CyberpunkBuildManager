"""Static contracts only. Run from the checkout with Python 3."""
from pathlib import Path
import re
import unittest


ROOT = Path(__file__).resolve().parents[1] / "r6/scripts/CyberpunkBuildManager"
PAGE = (ROOT / "UI/BuildManagerPageController.reds").read_text(encoding="utf8")
MANAGER = (ROOT / "Core/BuildPresetManager.reds").read_text(encoding="utf8")


class BuildsUI(unittest.TestCase):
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


if __name__ == "__main__":
    unittest.main()
