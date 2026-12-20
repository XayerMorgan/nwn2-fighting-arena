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
4. *(Added Pass 1)* Scan `module.IFO` hooks in orphan checks and add a permanent static invariant assertion to `tools\verify_module.ps1` for every bug fixed.
5. *(Added Pass 2)* Every combat mode and station script must respect `ARENA_BUSY` on both entry and periodic tick loops (`ArenaDuelTick`, `ArenaWaveTick`, etc.) to prevent overlap races or runaway timers.
6. *(Added Pass 3)* Guard all destructive/restorative loadout stations (`arena_parity`, `arena_stripgear`) with `ARENA_BUSY` checks and enforce `README.md` keyword parity in `tools\verify_module.ps1`.

---

## Pass History

### Pass 1 (`26057b2`, `f3aa3ee`) — State Hardening, Dead-Code Removal & Help Sync
- **Cleanup (`26057b2`)**: Verified 0 binary/script references and deleted dead `arena_sign.nss`, `arena_sign.NCS`, and stale `verify2.txt` (-3 files, -33 lines).
- **Pain Killers (`f3aa3ee`)**:
  - `arena_clearsand.nss`: Now lifts active Trial debuffs (`ArenaRemoveTrialEffects`) from all PCs in the arena when clearing the sand.
  - `arena_bet.nss`: Blocks *all* wagers while `ARENA_BUSY` (closing the `nOld == 0` mid-fight bet exploit) and guards negative amounts.
  - `arena_firejet.nss`: Scales `Vulcan's Breath` fire damage with `ARENA_PARTY_HD` (`1d6` to `8d6`) and protects `ARENA_BOX_GUARD`, `ARENA_BOOKMAKER`, and `ARENA_CAPTAIN`.
- **Help Sync**: Updated `arena_handbook.uti`, 11 entries in `arena_help.dlg`, and `arena_onenter.nss` welcome text to match 100% of shipped features.
- **Verify Result**: `569 passed, 0 failed, 0 warnings` (down from 4 warnings); `38/38` compiled in `182 ms`.
- **Meta-Recursion**: `verify_module.ps1` initially false-flagged `arena_unaqu.nss` because `module.IFO` hooks weren't scanned → added Rule #4.

### Pass 2 (`53e6282`) — PvP/Ally Resilience, Persistent DPS Dummy & 1-Click Rematch
- **Pain Killers**:
  - `arena_duel.nss`: Clears stale challengers who left/died, blocks duel acceptance while `ARENA_BUSY`, and halts `ArenaDuelTick` if the sand is cleared.
  - `arena_dismiss.nss`: Dismisses *only* `ARENA_ALLY` henchmen so player companions are never accidentally removed.
- **Foundation**: `arena_dummy.nss` now attributes ally/pet hits to their PC master and persists `DPR_BEST` in `ARENA_DB`.
- **Signature Wow**: Added 1-click **`[REMATCH] Repeat my last bout at once!`** at index 0 of `arena_horn.dlg`, wired across `arena_hornact.nss`, `arena_waves.nss`, `arena_boss.nss`, `arena_endless.nss`, `arena_ladder.nss`, and `arena_clone.nss`.
- **Verify Result**: `574 passed, 0 failed, 0 warnings`; `38/38` compiled in `218 ms`.
- **Meta-Recursion**: Noticed `arena_release.nss` (Pit Master) and mid-fight loadout swaps still lacked `ARENA_LAST_MODE` / `ARENA_BUSY` guards → added Rule #5 and queued for Pass 3.

### Pass 3 (Current) — Mid-Fight Loadout Guards, Win Streaks & Full Repo Sync
- **Pain Killers**: Guarded `arena_parity.nss` and `arena_stripgear.nss` against mid-fight `ARENA_BUSY` execution; wired `ARENA_LAST_MODE = "pit"` in `arena_release.nss`.
- **Signature Wow**: Added session **Win Streak** tracking + post-fight recap (`Victory in Xs | Streak: N | +G gp`) and 3/5/10-win milestone crowd celebrations in `arena_inc.nss` (reset cleanly on Defeat/Draw).
- **Docs & Verify Sync**: Updated `README.md` with Scales of Fairness, 1-Click Rematch, Solo/Party scaling, Direct NPC dialogue, Persistent Dummy, Win Streaks, and `tools/verify_module.ps1`; added Pass 3 + `README.md` checks to `tools/verify_module.ps1`.
- **Verify Result**: `580 passed, 0 failed, 0 warnings`; `38/38` compiled in `188 ms` (`625 ms` total suite).

## Final Scorecard (End of Pass 3, Evidence-Capped)
| Dimension | Baseline | Final | Hard Evidence |
| :--- | :---: | :---: | :--- |
| 1. Core Value | 7 | **8** | `580/580` checks pass, `0` warnings; clearsand, bet, duel, dismiss, firejet, and mid-fight loadout bugs fixed + guarded. |
| 2. UX & Flow | 6 | **8** | 1-click `[REMATCH]` on Horn, Scales of Fairness, 100% synced `arena_handbook.uti` / `arena_help.dlg` / `arena_onenter.nss` / `README.md`. |
| 3. Visual Craft | 5 | **5** | `UNVERIFIED (headless-blocked)` — 48 PlacedFX & thickened entrance verified in GFF; live 3D feel capped at 5 without live render. |
| 4. Sound & Feedback | 5 | **5** | `UNVERIFIED (headless-blocked)` — Win streak announcements, Tale of the Tape, and gong/cheer hooks verified in script; live audio capped at 5. |
| 5. Performance | 7 | **8** | Full 38-script compile in `188 ms` (down from `577 ms` cold), full verify suite in `625 ms`; 48 native PlacedFX (0 script overhead). |
| 6. Code & Asset Health | 6 | **8** | `38/38` scripts compile cleanly, `22/22` GFFs valid, 3 dead files removed, `0` orphan scripts, 12 regression invariants in `tools/verify_module.ps1`. |
| 7. Resilience & Data Safety | 6 | **8** | Closed mid-fight bet, clearsand debuff leak, PvP duel overlap, companion dismissal, and mid-fight gear strip/rest; persisted Proving Dummy DPR best in `ARENA_DB`. |
| 8. Accessibility | N/A | **N/A** | Engine-controlled NWN2 UI. |
| 9. Identity | 8 | **8** | Cohesive Roman Colosseum identity across all 20 stations, Herald barks, Scales of Fairness, and Win Streak celebrations. |
| 10. Signature Wow | 7 | **8** | 1-click `[REMATCH]`, Win Streak milestones, DPR-calibrated Challenge Mode, Scales of Fairness, and 22 randomized bosses. |

