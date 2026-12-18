# Preset loading regression plan

Use disposable character saves and a separate copy of the global library. Install
the Lua and Redscript changes together. Run the [skeleton checks](skeleton-preset-regression.md)
alongside these cases.

| Case | Procedure and expected outcome |
| --- | --- |
| Global storage | Run `python tools/test_global_storage.py` with `lupa` installed. In CET, export two presets, reload, rename one and verify the prior library in `presets.json.bak`. Invalid JSON should disable global writes. |
| Point reconciliation | Load a preset with a perk that cannot be purchased. With 60 total and 52 actual ranks, expect 8 unspent and a partial load. Repeat with a failed Relic milestone and verify its three points remain available. Reload the save and check both pools. |
| Unavailable implant | Import a code containing an absent mod implant. Put an owned implant in that slot and another in an intentionally empty slot. The first should stay equipped and the second should clear. Repeat after copying to global storage. |
| Standard Load | Use owned implants whose combined cost exceeds the ceiling, including Edgerunner where applicable. Expect refusal before any changes to points, perks or gear. Repeat at the exact ceiling and check that loading proceeds. |
| Quickhack gaps | Save programs in slots 1, 3 and 5. Fill the gaps and load. Slots 2 and 4 should clear. Repeat via global storage and build code. Saving an empty deck with quickhacks enabled should clear programs. Disabling quickhacks should leave them alone. |
| Local implant identity | Save roll A, equip roll B of the same record and load while both are owned. Check the secondary stats of A. Remove A and confirm the model fallback still works. |
| Force Load | Import a 350-cost preset with 100 cost unavailable and a 280 ceiling. With 250 actually installed, expect no capacity grant. At 300 installed, expect +20. Repeat and reload to check for stacking. |
| Quickhack failure | Load with no usable deck, a deck with fewer slots, and an unavailable program. Expect a partial-load message. Check the combat quickhack menu after a successful swap. |

## Missing record and empty field checks

- Build the unavailable implant fixture with `PresetCyberwareItem.SetRecord`.
  Constructing an ItemID directly from an absent record discards its hash.
  Verify the hash with `RecordID()` after code import, global serialization
  and cloning. The resolved ItemID should remain invalid until the record exists.
- Standard Load the imported clone. Expect partial success (2) and the same
  equipped instance in the unavailable slot. An omitted slot still means clear.
  Check that the capacity audit includes the implant left in place.
- With the same deck, save global presets with weapons disabled and enabled.
  Compare every program slot after deserializing, including gaps. With weapons
  disabled the serialized text contains adjacent pipes before the program list.
  Also try a character with no Relic perks to check earlier empty fields.

Older presets only retain the quickhack sequence that was originally saved.
Recreate them to capture gaps. Previously discarded implant records require
reimporting the original code.

For interrupted disk writes, close the game and preserve all three files.
Inspect `presets.json.tmp` for the staged library and `presets.json.bak` for
the previous version before restoring a valid copy as `presets.json`.
