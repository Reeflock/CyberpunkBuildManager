# Skeleton preset regression checks

Use a disposable game save. Record the equipped item before saving each preset.
Check both the preset preview and the item equipped after loading from an empty slot.

| Setup | Expected result |
| --- | --- |
| Own Rara Avis and Para Bellum with matching quality and stat shards. Equip Rara Avis. | Rara Avis is saved and restored. Version 1.1.3 can save Para Bellum here. |
| Repeat with Para Bellum equipped. | Para Bellum is saved and restored. |
| Own only Rara Avis. | Rara Avis is saved and restored. |
| Equip a skeleton item in a slot that activates its side upgrade. | The preset stores the original inventory item and loading restores the upgraded slot effect. |
| Equip a non-skeleton implant alongside Rara Avis. | Both implants are restored to their respective slots. |

Create fresh presets for these checks. A preset already saved with the wrong ID
has no record of which implant the player intended.
