# Archived handoff: 1.36.1-beta4

## 1.36.1-beta4 sample list (Claude, 2026-12-30)

- `/bt here test` (owner request) toggles a sample list in the Situational window. Gated by `GroupCheckSamplesAllowed`, so stable builds refuse it. Session only: no settings or rules change, rows are never armed, and row, Equip and Restore clicks only print a note. One entry comes or goes every four seconds to show the flash and the hold under the mouse. The window's x or `/bt here` also ends it.
- **Tests:** 747 distinct focused checks passed, 0 failed (window, places, fishing, settings search, options, layout), 3 of them new. Locale audit passed at 2,278 keys. Lua 5.1 mock only; no full suite and no live client check.
- **Package:** `_releases/betas/BuffTap-1.36.1-beta4.zip`, 181 files, 8,950,481 bytes, SHA-256 `19a0035b9fb20145d54a79bf685c41d595e6fe8b6a2cf0282683fa43c0bd4208`. Installed to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`, 181 files byte-verified, WTF and SavedVariables untouched. Backup `_releases/betas/installed-before-1.36.1-beta4-20261230-113451.zip`. Receipts: `BuffTap-1.36.1-beta4-receipt.json`, `BuffTap-1.36.1-beta4-installed.json`. No commit, push or publication.

