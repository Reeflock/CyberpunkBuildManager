# Builds UI test handoff

The test build is based on `codex/fix-rara-avis-preset` at `7e7ced4`. The installed mod and saves remain unchanged. The previous UI had Load, Rename, Copy Code, Delete and either Export (This Save) or Copy to Save (Global) on each card. Load and Copy Code also appeared in Overview. Force Load required a second warning. The new inspector keeps these actions and adds Pin and Overwrite.

## Phase evidence

| Phase | Commit | Offline evidence | Pending in game |
| --- | --- | --- | --- |
| Selection | cffa35c | Diff check and review of record, library and confirmation checks | Same-name builds with different gear, index shifts, stale confirmations |
| Layout | fba25cf | Isolated Redscript compile, list and body use separate masked scroll areas | Both menus at 1080p, wheel, controller, search focus, Back and bumpers |
| Storage | 12a81a3 | Seven storage tests and compile after correcting an import guard | Old saves and globals, independently pinned copies, reload after overwrite |
| Discovery | 969e0d8 | Compile, reviewed filtering before stable sorting and selection clearing | All sorts, name and gear queries, no matches, pin moves |
| Readiness | 4dc1000 | Compile, checked capacity and target deck selection against load code | Compare predictions against applied results and confirm inspection has no side effects |
| Inspector | cbace10 | Compile, reviewed all four tabs and Current V action visibility | Compare defaults off, changed and removed perks, wrapped names, last slot accessible |
| Verification | 800e09c | 8 Lua storage tests, 4 source checks, final isolated compile and package check | Full restart, CET and Redscript logs, runtime suite and regressions below |

Run `python -B -m unittest discover -s tools -v` with Python and lupa. The final isolated compile included Codeware, RED4ext script paths, CyberwareEx, PAFS and the existing external CBMTempQA scripts. The ZIP contains only the 12 tracked Redscript files and CET init.lua. Its CRC passed and all file contents matched the commit after normalizing Windows line endings. The build-code suite compiled. Its assertions require the game runtime and have not run.

## Test deployment

1. With the game closed, preserve both installed mod folders, all global library files and the character saves together. Refresh the backup if anything changed after preparation. Keep the original manual save untouched.
2. Install the test ZIP from commit 800e09c into the game root using its bin and r6 structure. Avoid merging stale Redscript files. Keep the CET library files. Prevent Vortex from restoring older scripts during testing.
3. Start the game from desktop. Check the new session in `r6/logs/redscript_rCURRENT.log`, the CET log and the mod log. Verify the compiler included the intended files. Run `CyberpunkBuildManager.Core.BuildCodeTestSuite.RunAllTests()` through a Redscript test harness outside the package and record the boolean result. A compile alone cannot establish the result.
4. Load a disposable manual save. In both menus test empty, full and long lists, scrolling each pane independently and selecting the last item. Confirm only one navigation layer responds at a time. Confirm Clear All warns about hidden rows. Cancel before deletion on personal libraries.
5. Create different local and global builds with the same name. Search by Rara Avis, weapon and program. Pin, rename, transfer, sort and filter. Verify filtering out the selected row returns to Current V and clearing the field leaves it there. Verify overwriting a pinned build without a deck with weapons excluded keeps its name and pin, removes saved weapons and programs and leaves the copy alone. Reload both libraries.
6. Compare each tab with Compare off and on. Check Ready, Partial and Blocked with full gear, missing targets, unavailable deck, low capacity and insufficient points. Record inventory, gear and point totals before and after repeated inspection. Change inventory during confirmation and review the refreshed prediction before proceeding. Check the actual result after loading. Engine rejection of a purchase or installation can still differ from a prediction.

## Regression matrix

Use the local CET in-game test guide for setup and reproduction. All actual results below await a test deployment. Reload the clean manual save between cases. Use disposable data for corruption tests and permanent grants.

| Case | Expected | Actual |
| --- | --- | --- |
| Rara Avis and Para Bellum | Matching quality and shard rolls retain the correct implant in both directions | Untested |
| Global recovery | Corruption disables writes and recovery copies remain usable | Untested |
| Primary and Relic points | Pool totals survive partial purchases and unused Relic stays untouched | Untested |
| Missing DLC or mod implant | Keep the replacement, remove the deliberately empty slot, report partial | Untested |
| Standard capacity | Deficit refuses before changes, sufficient capacity permits load | Untested |
| Deck gaps | Preserve positions 1, 3 and 5, clear managed gaps and leave excluded programs alone | Untested |
| Same model with different stats | Local hash and bonuses return to the saved instance | Untested |
| Force Load capacity | Grant only the real deficit once, with no stacking | Untested |
| Quickhack failure | Missing deck and rejected program report partial, valid setup restores | Untested |

For failures capture menu, source library, load mode, reproduction steps, audit screenshot, before and after values and fresh log excerpts. No runtime results are available from this checkout.

## Rollback

Exit the game. Preserve failed test artifacts separately. Restore the matching Redscript and CET mod folders from the same backup, including presets.json and its recovery files. Reopen the untouched manual save. If tests damaged a save, restore only the affected save folder from that backup with cloud synchronization paused. Restart and verify logs, libraries and gear before resuming play. The Git baseline remains on the original branch.
