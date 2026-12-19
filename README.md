# Cyberpunk Build Manager

Save your current build, compare it with another loadout, and switch builds from the **Builds** tab in Cyberpunk 2077. Open it from the Hub menu or at a ripperdoc.

## Getting started

1. Open the Hub with <kbd>I</kbd> and select **Builds**.
2. Choose **This Save** for a character-specific preset or **Global (Cross-Save)** to use it across playthroughs.
3. Select **Snapshot**, name your build, and choose whether to include quickhacks, weapons and quickslots.
4. Select a preset to inspect it. Turn on **Compare** to see what would change.
5. Choose **Load** and review the report before confirming.

## Installation and updates

### Dependencies

* **Cyberpunk 2077**: Patch 2.0, 2.1, 2.11, 2.12+ (Phantom Liberty recommended for Relic perks)
* **[Redscript](https://github.com/jac3km4/redscript)**: 0.5.15+ (Required)
* **[Codeware](https://github.com/psiberx/cp2077-codeware)**: 1.5.0+ (Required for custom UI & Hub text input)
* **[Cyber Engine Tweaks (CET)](https://github.com/maximebf/CyberEngineTweaks)**: 1.25.0+ (*Optional* — required only for Global Cross-Save Presets)

---

### Install

1. Close the game and install the required dependencies.
2. Copy the mod's `r6` folder into the Cyberpunk 2077 installation folder. For global presets, also copy `bin` and install CET.
3. Launch the game and open **Builds**.

When updating, back up your saves and global library first. Keep your existing `presets.json` and its backup files. The global library folder is shown below.

```text
bin/x64/plugins/cyber_engine_tweaks/mods/CyberpunkBuildManager/
```

## Managing presets

| Library | Limit | Storage | Copy action |
| --- | ---: | --- | --- |
| This Save | 20 | Inside the character save | **More → Export** |
| Global | 50 | CET's `presets.json` | **More → Copy to Save** |

Make a game save after changing local presets. Loading an older save also restores its local preset list. Global changes persist across saves.

Search by build or gear and sort by **Recent**, **Created** or **Name**. Open **More** to pin, overwrite, rename, copy a code, transfer or delete a preset. **Overwrite** replaces the selected snapshot with your current build. Check the active library before using **Clear All**.

## Inspecting a build

Select a preset to update the compact inspector. Select it again to return to **Current V**. **Expand** opens a larger overlay using the same selection, tab and comparison setting. Use **Back** or <kbd>Esc</kbd> to return.

| Tab | What you can inspect |
| --- | --- |
| Overview | Attributes, point totals and cyberware capacity |
| Perks | Purchased ranks by attribute, including Relic perks. Select an attribute in the expanded view to browse its perks. |
| Cyberware | Implants by body area and slot, including extra slots provided by mods |
| Equipment | Weapons, consumables, gadgets and quickhack positions |

In **Compare**, **Current V** shows your character now, **Saved** shows the snapshot, and **Expected** previews the result of a Standard Load. Review any substitutions or missing items before loading.

## Loading safely

**Standard Load** uses your available points and owned equipment. The report checks attributes, primary and Relic perks, cyberware capacity and equipment availability. A blocked load requires you to resolve the listed requirements. A partial load can skip items or use substitutes.

**Force Load** can permanently grant points, equipment and cyberware capacity, and may unlock the Relic tree. Make a separate manual save before confirming **Auto-Grant & Force Load**.

- **Quickhacks** — With quickhacks included, empty slots are part of the snapshot. Loading an intentionally empty deck clears its programs. Leave quickhacks unchecked to keep your installed programs when switching builds.
- **Cyberware** — A local snapshot can identify a particular owned implant. Global presets and shared codes store model IDs, so secondary bonuses can differ. If an older preset recorded the wrong implant, equip the correct one and take a fresh snapshot.
- **Modded slots** — The **Modded** tag identifies expanded slots. Check the report when loading a build on a setup with different cyberware mods.

## Sharing builds

1. Choose **More → Copy Code** and share the complete `CBM3:` string.
2. Copy the received code, select the destination library and choose **Import from Clipboard**. Spaces, tabs, line breaks and Markdown backticks are accepted.
3. Check the preview for missing items and duplicate names. **Import & Save** adds a preset. Choose **Load** separately to apply it.

If the code is incomplete or fails its checksum, copy the full string again. For older CBM2 codes, ask the sender to export the original preset again in CBM3 format.

## Feedback

For display or navigation issues, include a screenshot, resolution, input device and the steps that triggered the issue. Reports from ultrawide displays, lower resolutions and controllers are welcome.

## Changelog

### Latest changes

- Added search, sorting, pinning and overwrite actions to the Builds tab.
- Added an expanded inspector with attribute navigation, aligned perk ranks and side-by-side comparisons.
- Refined the overlay with a dimmed background, a thin border and preset details beneath the title.
- Improved implant matching, missing-slot handling, quickhack placement and global library recovery safeguards.
- Fixed clipboard imports containing repeated whitespace or Markdown backticks.

### Earlier releases

* **v1.1.3** *(2026-11-25)*: Hardened Standard Load cyberware capacity gates, exact-tier Force Load spawning, atomic CET `presets.json` write validation, quickslots audit tallies, whitespace-only name rejection, CBM3 input/packing bounds, lazy Vendor Hub initialization, Relic perk point math, and removed 13 dead methods.
* **v1.1.2** *(2026-11-25)*: Added vertical preset list scrolling, 2-pass cyberware swap (unequip pass before perk selling, empty-area unequip, and `SystemReplacementCW`-first ordering for Chrome Compressor capacity), and decoupled quickslot force-load + unarmed weapon resolution.
* **v1.1.1** *(2026-11-24)*: Refactored Ripperdoc clinic hooks (`VendorHubIntegration.reds`) from `@replaceMethod` to composable `@wrapMethod` for full third-party vendor mod compatibility.
* **v1.1.0** *(2026-11-23)*: Added Compact Clipboard Build Sharing (`CBM3`), preset name deduplication/collision prevention, and Cyberware-EX extra slot synchronization fixes.
* **v1.0.0** *(2026-11-23)*: Initial release — Hub Menu & Ripperdoc integration, Local/Global dual-scope storage, Pre-Load Audit, Standard/Force Load modes, and Dynamic Build Inspector Dock.
