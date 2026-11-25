# Cyberpunk Build Manager (Build Presets for Cyberpunk 2077)

A native in-game Build & Loadout Preset Manager for **Cyberpunk 2077 (Patch 2.0+)**.

Seamlessly integrated as a first-class tab into the native Hub Menu navigation carousel alongside *CYBERWARE, INVENTORY, MAP, CHARACTER, JOURNAL, and CRAFTING*, as well as directly inside every **Ripperdoc Clinic** interface across Night City and Dogtown.

---

## Key Features

### 1. Hybrid Dual-Scope Storage (Local & Global Cross-Save)
* **This Save (Local Character Storage)**: Presets are embedded directly inside the player's active `.dat` character save file using Redscript persistent storage. Works 100% standalone with zero external dependencies.
* **Global Presets (Cross-Save Sharing)**: Share presets across completely different playthroughs, life paths, and character saves! Powered by a lightweight Cyber Engine Tweaks (CET) companion bridge.
* **Interoperability**: Seamless 1-click **EXPORT TO GLOBAL** and **COPY TO SAVE** actions to move loadouts freely between individual saves and the global library.

### 2. Comprehensive 1-Click Build Snapshots
Atomically snapshots your complete character configuration:
* **Attributes**: *Body, Reflexes, Technical Ability, Intelligence, Cool* (isolated from temporary buffs and cyberware stat bonuses).
* **Primary Perks**: All skill trees, purchased perks, and exact rank/tier levels.
* **Relic (Espionage) Perks**: Milestone perks (*Jailbreak, Emergency Cloaking, Vulnerability Analytics*) and upgrade nodes.
* **Equipped Cyberware**: All 10 equipment areas across all unlocked slots.
* **Cyberdeck Quickhacks (Optional)**: Snapshots your complete program loadout (all 8 slots). Automatically detected and enabled when a Cyberdeck is installed; dynamically greyed out if a Sandevistan, Berserk, or Compressor is equipped.
* **Weapons & Quickslots (Optional)**: Preserves your 3 weapon slots, active healing stim, and combat gadget.
* **Cyberware Capacity & Humanity**: Snapshot allocated capacity and humanity thresholds.
* **Timestamps & Custom Naming**: In-game day/hour timestamp with custom name support on snapshot.

### 3. Pre-Load Audit Report
Clicking **`LOAD`** on any preset performs an atomic audit and displays a rich inspection report before making any changes:
* **Attribute Points**: Required vs. Available pool (`[MET]` or `[MISSING: X]`).
* **Primary Perk Points**: Required vs. Available pool (`[MET]` or `[MISSING: X]`).
* **Relic (Espionage) Points**: Required vs. Available pool (`[MET]`, `[TREE LOCKED]`, or `[MISSING: X]`).
* **Cyberware Capacity & Edgerunner**: Calculates required capacity against the player's effective ceiling, properly factoring in the **+50 Humanity buffer** from the *Edgerunner* perk (`Tech_Master_Perk_3`).
* **Cyberware Inventory Audit**: Tally of owned vs. missing items with localized item display names.
* **Cyberdeck Quickhacks Audit**: Evaluates quickhack readiness, reporting exact matches, fallback tiers, and unowned programs.
* **Weapons Audit**: Checks backpack readiness for recorded weapons and gadgets.
* **Modded Slot Availability Audit**: Evaluates expanded slots (e.g. Cyberware-EX), confirming whether modded slots are available in the current session or will be skipped safely on vanilla slots.

### 4. Dual-Mode Loading Engine
Choose how you want to apply the build directly from the confirmation modal:

| Mode | Type | Description |
| :--- | :--- | :--- |
| **`STANDARD LOAD`** | *Default (RPG Progression)* | Strict progression check. Loads only with points and items you already possess. Surplus points are preserved as **unspent points** in your pool. Fails safely if point thresholds are unmet. **Non-destructive equipment & quickhack handling**: skips unowned cyberware items without breaking slots, automatically selects the highest-tier owned version of matching quickhack spells (leaving unowned slots untouched), and preserves your current drawn weapons if recorded weapons are missing from inventory. |
| **`FORCE LOAD (AUTO-GRANT)`** | *Sandbox / Auto-Fulfill* | Activates **The Adder** pipeline to grant missing requirements so the build is 100% playable immediately: auto-grants missing Attribute & Perk points, unlocks the Relic tree if locked, adds humanity capacity if needed, and auto-spawns missing cyberware, quickhacks, and weapons directly into your inventory. Protected by a dedicated in-place **Safety Confirmation Screen** (`AUTO-GRANT & FORCE LOAD` vs. `BACK TO AUDIT`) to prevent accidental save modifications. |

### 5. Modded Slot & Cyberware-EX Compatibility
* **`[MODDED]` Preset Badge**: Presets that utilize expanded slots (such as Cyberware-EX multi-OS or extra slots) display an authentic game-styled `[MODDED]` badge directly beside the preset name.
* **Non-Destructive Vanilla Fallback**: Presets with modded slots remain 100% safe to load on vanilla saves—unsupported extra slots are skipped gracefully without breaking existing cyberware.

### 6. Dynamic Build Inspector Dock (Full Blueprint Inspection)
Clicking on any preset card in the list highlights it in gold and dynamically updates the high-density Build Inspector Dock on the left:
* **Native Typography Scale**: Uses authentic Cyberpunk 2077 UI typography (26–38pt) for crisp readability from couch or desk.
* **4 Mini-Tabs for Deep Inspection**:
  * **`[ OVERVIEW ]`**: Large attribute readouts (`BODY 20 • REF 20 • TECH 20`), humanity capacity meter, perk point totals, included module breakdown, and a direct `[ APPLY THIS PRESET ]` action button.
  * **`[ PERKS ]`**: Macro tree allocation distribution (`REFLEXES: 15 PTS`, `TECH: 18 PTS`, etc.) and a curated roster of equipped **Keystone & Capstone Mastery Perks** (`• Air Dash`, `• Edgerunner`, `• Adrenaline Rush`, `• License to Chrome`).
  * **`[ CHROME ]`**: Anatomical body system breakdown (`OPERATING SYSTEM`, `ARMS`, `SKELETON`, `CIRCULATORY`, `NERVOUS`, etc.) displaying installed cyberware pieces with quality tier tags (`[T5++]`, `[T5+]`).
  * **`[ KIT ]`**: Arsenal (Slots 1–3 Primary/Secondary/Sidearm), Tactical Quickslots (Combat Gadget & Healing Stims), and complete Cyberdeck program roster (Quickhacks 1–8).
* **Dual-State Inspection**: Clicking a selected card again seamlessly deselects it and returns the dock to live telemetry for the active player character (`ACTIVE V`).

### 7. Safe & Polished Native UI
* **Confirmation Popups**: Immersive dark modal dialogs prevent accidental overrides on **LOAD**, **DELETE**, and **CLEAR ALL**.
* **In-Game Renaming**: Dedicated **RENAME** button on every preset card with live keyboard input via Codeware's `HubTextInput`.
* **Ergonomic Layout**: Scaled preset group tabs and color-coded buttons (`LOAD`, `RENAME`, `CODE`, `EXPORT` / `COPY TO SAVE`, `DELETE`).
* **Scrollable Preset List**: Vertical `inkScrollArea` with auto-hiding scrollbar slider supports large preset libraries cleanly.
* **Universal Hub Menu & Composable Ripperdoc Integration**: Accessible seamlessly from the main pause Hub Menu (<kbd>I</kbd>) anywhere in Night City and Dogtown, and via non-destructive `@wrapMethod` hooks inside every Ripperdoc clinic chair (compatible with third-party vendor mods).
* **Controller & Keyboard Support**: Full gamepad navigation (<kbd>LB</kbd> / <kbd>RB</kbd>, <kbd>ESC</kbd>, <kbd>B</kbd>).

### 8. Compact Clipboard Build Sharing (`CBM3`)
Share complete builds effortlessly across Discord, Reddit, and forums with zero file transfers:
* **1-Click Export**: Click `[ CODE ]` on any preset card or `[ COPY BUILD CODE ]` in the Inspector Dock to generate and copy a compact, Discord-safe alphanumeric string (`CBM3:...`) to your clipboard.
* **1-Click Import**: Click `[ IMPORT FROM CLIPBOARD ]` in the navigation column to read shared codes from clipboard with automatic input sanitization.
* **Atomic 7-Gate Validator**: Recomputes IEEE 802.3 CRC-32 checksums, checks length prefixes, and verifies data integrity before touching memory.
* **Interactive Preview Modal**: Shows an itemized summary of incoming attributes, perk totals, and chrome count, warning you if any mod or DLC items are not present in your game depot.

### 9. Preset Name Deduplication & Collision Prevention
* **In-Modal Rename Rejection**: Renaming a preset to a name already present in the active scope is rejected in-place with an error sound and red modal header, keeping typed input intact for quick editing.
* **Automatic Disambiguation**: Creating snapshots, importing build codes, or copying presets between Local and Global libraries automatically appends sequential numbering (`"Name (1)"`, `"Name (2)"`) to prevent accidental duplicate cards.

---

## Architecture & Project Structure

```
CyberpunkBuildManager/
├── bin/
│   └── x64/
│       └── plugins/
│           └── cyber_engine_tweaks/
│               └── mods/
│                   └── CyberpunkBuildManager/
│                       └── init.lua                # CET companion bridge for cross-save disk I/O
├── r6/
│   └── scripts/
│       └── CyberpunkBuildManager/
│           ├── Core/
│           │   ├── BuildCodeCodec.reds             # URL-safe Base64 and bitwise CRC-32 codec engine
│           │   ├── BuildCodeTests.reds             # Automated in-engine codec verification test suite
│           │   ├── BuildCodeValidator.reds         # 7-gate atomic validator & CBM3 binary wire serializer
│           │   ├── BuildPreset.reds                # Data models, audit structures, serialization
│           │   ├── BuildPresetInspector.reds       # Tree tallies, keystone perks, and inspector formatting
│           │   └── BuildPresetManager.reds         # Snapshot, Audit, The Adder, and Injection engine
│           ├── Storage/
│           │   └── BuildPresetStorage.reds         # ScriptableSystem local & global store, deduplication engine
│           └── UI/
│               ├── BuildManagerPageController.reds # Inspector dock, mini-tabs, page controller & modals
│               ├── CompactButton.reds              # Scaled, color-coded button component
│               ├── HubMenuIntegration.reds         # Native Hub Menu tab registration & routing
│               ├── PresetListItemController.reds   # Dynamic preset card controller & selection highlight
│               └── VendorHubIntegration.reds       # Native Ripperdoc clinic carousel tab registration & routing
├── .gitignore
└── README.md
```

---

## Changelog

* **v1.1.3** *(2026-11-25)*: Hardened Standard Load cyberware capacity gates, exact-tier Force Load spawning, atomic CET `presets.json` write validation, quickslots audit tallies, whitespace-only name rejection, CBM3 input/packing bounds, lazy Vendor Hub initialization, Relic perk point math, and removed 13 dead methods.
* **v1.1.2** *(2026-11-25)*: Added vertical preset list scrolling, 2-pass cyberware swap (unequip pass before perk selling, empty-area unequip, and `SystemReplacementCW`-first ordering for Chrome Compressor capacity), and decoupled quickslot force-load + unarmed weapon resolution.
* **v1.1.1** *(2026-11-24)*: Refactored Ripperdoc clinic hooks (`VendorHubIntegration.reds`) from `@replaceMethod` to composable `@wrapMethod` for full third-party vendor mod compatibility.
* **v1.1.0** *(2026-11-23)*: Added Compact Clipboard Build Sharing (`CBM3`), preset name deduplication/collision prevention, and Cyberware-EX extra slot synchronization fixes.
* **v1.0.0** *(2026-11-23)*: Initial release — Hub Menu & Ripperdoc integration, Local/Global dual-scope storage, Pre-Load Audit, Standard/Force Load modes, and Dynamic Build Inspector Dock.

---

## Dependencies

* **Cyberpunk 2077**: Patch 2.0, 2.1, 2.11, 2.12+ (Phantom Liberty recommended for Relic perks)
* **[Redscript](https://github.com/jac3km4/redscript)**: 0.5.15+ (Required)
* **[Codeware](https://github.com/psiberx/cp2077-codeware)**: 1.5.0+ (Required for custom UI & Hub text input)
* **[Cyber Engine Tweaks (CET)](https://github.com/maximebf/CyberEngineTweaks)**: 1.25.0+ (*Optional* — required only for Global Cross-Save Presets)

---

## Installation

1. Download or clone this repository.
2. Copy the folders to your Cyberpunk 2077 game directory:
   * Copy `r6/` $\rightarrow$ `<Cyberpunk 2077>/r6/`
   * Copy `bin/` $\rightarrow$ `<Cyberpunk 2077>/bin/` *(Optional, for global cross-save support)*
3. Launch Cyberpunk 2077.
4. Press <kbd>I</kbd> to open the Hub Menu (or visit any Ripperdoc clinic) and switch to the **BUILDS** tab!


