# Fighting Arena — Recursive Self-Improvement Log

- **Project:** Fighting Arena — The Colosseum (Neverwinter Nights 2 / NWN2:EE Unpacked Module)
- **Track:** `GAME`
- **Target Audience:** NWN2 / NWN2:EE players (solo and co-op/PvP) who want an instant, fair, replayable D&D 3.5e combat sandbox and build-testing colosseum.
- **Baseline Commit (`BASELINE_SHA`):** `40688432e2c14d750f5e3f4a08c2c4190c969463`
- **North Star:** *This product wins when any NWN2 player—solo or with friends—can step onto the sand in under 60 seconds, fight a fair, varied, high-tension bout tailored to their level and difficulty, and immediately launch the next round with zero friction.*

## Protected Strengths & Invariants
1. **All 20 interactive stations (`ARENA_*` tags)** and their `ARENA_DLG` / `OnUsed` hooks must remain intact and reachable.
2. **Neutral Audience Faction (`repute.FAC`)**: `Commoner (2)` MUST remain `50` (Neutral) with `Player (0)`, `Hostile (1)`, `Merchant (3)`, and `Defender (4)` in both directions.
3. **Campaign Persistence (`ARENA_DB`)**: Never break saved `OWN_XP`, `LADDER_RANK`, `CHALLENGE_RANK`, `HOF_*`, `TIMER_DISABLED`, or `DIFF_MODE` keys.
4. **Full Sandbox Freedom**: The Armory of Plenty stays free and unlimited; Scales of Fairness parity gear remains an explicit, opt-in choice with confirmation.
5. **Pre-compiled `.NCS` Bytecode**: Every `.nss` script (except `#include` libraries `arena_inc.nss` and `arena_items.nss`) must compile with 0 errors into matching `.NCS`.

## Verify Command
```powershell
powershell -ExecutionPolicy Bypass -File "tools\verify_module.ps1" -Compile
```
*(Headless-only verification: compiles all NWScripts via NWN2:EE `ManagedScriptCompiler`, validates all 22 GFF binary files via `OEIShared64.dll`, cross-references all `.dlg` scripts, `area1.GIT` station hooks, `module.IFO` hooks, creature `.utc` resrefs in `Data\templates*.zip`, `PlacedFX` `.sef` resrefs in `Data\nwn2_vfx*.zip`, `repute.FAC` neutrality invariants, dead/unreferenced scripts, and help/handbook drift. Live 3D rendering & in-game feel are marked `UNVERIFIED (headless-blocked)`.)*

## Baseline Metrics (`4068843`)
| Metric | Baseline Value |
| :--- | :--- |
| Verify Status | `PASS` (565 passed, 0 failed, **4 warnings**) |
| Script Compilation | `39/39` scripts compiled (`577 ms`) |
| GFF Binary Integrity | `22/22` valid |
| Cross-References Verified | `150` dlg scripts, `20` station hooks, `325` creature resrefs, `48` PlacedFX |
| Area1 Scene Density | `327` placeables, `54` lights, `48` PlacedFX |
| Module Footprint | `111` root files (`40.95 MB`), `5,513` NWScript LOC |
| Active Warnings | 2 unreferenced scripts (`arena_sign.nss`, `arena_unaqu.nss` [false pos on IFO]), 3 handbook drift warnings |

## Baseline Scorecard (Evidence-Capped)
| Dimension | Baseline | Evidence / Cap Notes |
| :--- | :---: | :--- |
| 1. Core Value | 7 | 39/39 scripts compile, 565/565 cross-ref checks pass; `arena_clearsand` leaves permanent Trial debuffs stuck on PC, `arena_bet` allows mid-fight betting exploit. |
| 2. UX & Flow | 6 | Quick Kit, Scales of Fairness, and Horn streamline flow, but `arena_handbook.uti`, `arena_help.dlg`, and `arena_onenter.nss` welcome text are stale vs shipped features. |
| 3. Visual Craft | 5 | `UNVERIFIED (headless-blocked)` — 48 PlacedFX & thickened entrance verified in GFF, live 3D feel unverified headlessly. |
| 4. Sound & Feedback | 5 | `UNVERIFIED (headless-blocked)` — Herald announcements & gong/cheer cues verified in script, audio mix unverified headlessly. |
| 5. Performance | 7 | Full module compile in 577 ms; verify suite in 1,505 ms; 327 placeables & 48 native PlacedFX (0 per-frame script overhead). |
| 6. Code & Asset Health | 6 | 39/39 clean compiles, but dead `arena_sign.nss/.NCS` & `verify2.txt` remain; `verify_module.ps1` missed `module.IFO` event hooks. |
| 7. Resilience & Data Safety | 6 | `arena_clearsand` fails to strip trial debuffs; `arena_bet` allows mid-fight bets when `nOld == 0`; `arena_firejet` doesn't scale damage or guard all NPC tags. |
| 8. Accessibility | N/A | Engine-controlled NWN2 UI (text formatting & color tags kept high-contrast gold/cyan/white). |
| 9. Identity | 8 | Distinct Roman Colosseum theme (Lanista's Ladder, Scales of Fairness, Herald's Horn, Emperor's Box, Tale of the Tape). |
| 10. Signature Wow | 7 | DPR-calibrated Challenge Mode + Scales of Fairness + 22 randomized bosses + live Hall of Fame; room to elevate victory/combat pacing & instant rematch flow. |

## Active Playbook
1. Always run `tools\verify_module.ps1 -Compile` after every change; 0 failures required before commit.
2. Never edit `.dlg` or `.GIT` without verifying round-trip load via `OEIShared64.dll`.
3. Keep `arena_handbook.uti`, `arena_help.dlg`, `arena_onenter.nss`, and `README.md` synchronized with any new mechanic or station.

---

## Pass History
*(Updated after each pass.)*
