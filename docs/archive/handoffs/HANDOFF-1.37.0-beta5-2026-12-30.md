# Archived handoff entries: 1.37.0-beta5

## 1.37.0-beta5 three-way review: Claude's part done (Claude, 2026-12-30)

- Working tree reviewed as installed in beta5, base `17809c1`. Briefs, shared facts, diff and reports in `_briefs/063-1.37.0-beta5-three-way-review/`. All three reports are in and were compared for beta6.
- Claude: no blocker, 3 Medium (C1 cleanse layer follows Cards, C2 camp/supply warnings crowded out, C3 upcoming cards without the large card), 9 Low. Probes `claude/probe_cards.py`, mocked Lua 5.1. No source or test changed.
- Owner decided C2 and C7, see the beta6 entry.
- GitHub issues checked through the public API: none open.

## 1.37.0-beta5 self-cleanse off the cards, own icon settings (Claude, 2026-12-30)

- Owner decision: combat self-cleanse is a separate module and does **not** belong on the cards. The beta3 card is removed (`PaintCleanseCard`, `combatCleanseCardPool` and related code). The beta3 notes about it no longer apply.
- **Icon settings:** new `db.combatSelf` (`size`, `opacity`, `style`, `x`, `y`), each falling back to the main icon until set. Border uses the `combatGrid` debuff colors. Popup, mover, cancel, profile and class-setup export included. `CombatCleanse.lua`, `CombatCleanseGrid.lua`, `Extras.lua`, `Profiles.lua`, `SettingsFinder.lua`, nine locales.
- The combat expiry warning always uses the large card. It can overlap the self-cleanse icon until the owner moves that icon.
- **Tests:** 4,654 focused passes, 0 failures, 13 runs, mocked Lua 5.1, run before the version and release-note edits. Log `docs/reviews/1.37.0-beta5-focused.txt`. Full suite NOT run (beta). Not seen in the game.
- **Package:** `_releases/betas/BuffTap-1.37.0-beta5.zip`, 258 files, 16,273,528 bytes, SHA-256 `4bb90ae42cdbf7612931e87c7bc91917cbaf60fc145a18df143f57c605e97e4d`. Receipt `_releases/betas/BuffTap-1.37.0-beta5-receipt.json`.
- **Install:** 258 byte-verified files to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`. Backup `_releases/betas/installed-before-1.37.0-beta5-20261230-201006.zip`, receipt `_releases/betas/BuffTap-1.37.0-beta5-installed.json`. WTF and SavedVariables untouched.

