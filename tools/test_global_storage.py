"""Run with Python and lupa. All file operations use a temporary directory."""
import json
import os
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from lupa import LuaRuntime


SOURCE = next((Path(__file__).resolve().parents[1] / "bin").rglob("CyberpunkBuildManager/init.lua"))


class GlobalStorage(unittest.TestCase):
    def setUp(self):
        folder = TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.addCleanup(os.chdir, os.getcwd())
        os.chdir(folder.name)
        self.file = Path("presets.json")
        self.lua = LuaRuntime()
        self.lua.globals().decode = lambda text: self.lua.table_from(json.loads(text), recursive=True)
        self.lua.globals().encode = lambda entries: json.dumps([dict(e) for e in entries.values()])
        self.lua.execute("""
            json = {decode=decode, encode=encode}
            system = {list={}}
            function system:LoadSerializedGlobalPresets(list)
                if list[1] == "invalid" then return false end
                self.list = list
                self.disabled = false
                return true
            end
            function system:DisableGlobalWrites() self.disabled = true end
            function system:GetGlobalCount() return #self.list end
            function system:GetSerializedGlobalPreset(i) return self.list[i+1] end
            Game = {GetPlayer=function() return true end,
                    GetScriptableSystemsContainer=function() return {Get=function() return system end} end}
            CName = {new=function(s) return s end}
            function registerForEvent(name, fn) _G[name] = fn end
            function Observe(_, name, fn) _G[name] = fn end
            function save() table.insert(system.list, "new|time"); OnGlobalPresetsChanged(system) end
        """)
        self.lua.execute(SOURCE.read_text(encoding="utf-8"))

    def test_metadata_survives_refresh_and_legacy_copy(self):
        legacy = "Old|time|3,3,3,3,3|0,0||||||"
        self.file.write_text(json.dumps([legacy]))
        self.lua.execute("onInit(); original = system.list; RefreshList(); assert(original == system.list)")
        self.lua.globals().record = legacy + "|5,5,8,1"
        self.lua.execute("system.list[2] = record; OnGlobalPresetsChanged()")
        self.assertEqual([row["data"] for row in json.loads(self.file.read_text())],
                         [legacy, self.lua.globals().record])

    def test_first_save_and_backup(self):
        self.lua.execute("onInit(); save()")
        first = self.file.read_bytes()
        self.lua.execute("RefreshList(); save()")
        self.assertEqual(Path("presets.json.bak").read_bytes(), first)
        self.assertEqual(len(json.loads(self.file.read_text())), 2)
        self.assertEqual(Path("presets.json.tmp").read_bytes(), self.file.read_bytes())

    def test_unexpected_write_error(self):
        self.file.write_text('["old"]')
        self.lua.execute('onInit(); io.open=function() error("I/O failure") end; save()')
        self.assertTrue(self.lua.eval("system.disabled"))
        self.assertEqual(self.file.read_text(), '["old"]')

    def test_invalid_input(self):
        for raw in ("", "{", '["valid",42]', '["invalid"]', '{"unknown":1}'):
            self.file.write_text(raw)
            self.lua.execute("onInit(); save()")
            self.assertEqual(self.file.read_text(), raw)
            self.assertTrue(self.lua.eval("system.disabled"))

    def test_concurrent_edit(self):
        self.file.write_text("[]")
        self.lua.execute("onInit()")
        self.file.write_text('["other"]')
        self.lua.execute("save()")
        self.assertEqual(self.file.read_text(), '["other"]')

    def test_read_error(self):
        self.file.write_text('["old"]')
        self.lua.execute('io.open=function() return nil, "Access denied", 13 end; onInit(); save()')
        self.assertEqual(self.file.read_text(), '["old"]')
        self.assertTrue(self.lua.eval("system.disabled"))

    def test_failed_backup(self):
        self.file.write_text('["old"]')
        Path("presets.json.bak").mkdir()
        self.lua.execute("onInit(); save()")
        self.assertEqual(self.file.read_text(), '["old"]')
        self.assertTrue(self.lua.eval("system.disabled"))

    def test_interrupted_write(self):
        self.file.write_text('["old"]')
        self.lua.execute("""
            local open = io.open
            io.open = function(path, mode)
                local f = open(path, mode)
                if path == "presets.json" and mode == "wb" then
                    return {write=function() return f:write("[") end, close=function() return f:close() end}
                end
                return f
            end
            onInit(); save(); RefreshList(); save()
        """)
        self.assertEqual(Path("presets.json.bak").read_text(), '["old"]')
        self.assertEqual(len(json.loads(Path("presets.json.tmp").read_text())), 2)
        self.assertTrue(self.lua.eval("system.disabled"))


if __name__ == "__main__":
    unittest.main()
