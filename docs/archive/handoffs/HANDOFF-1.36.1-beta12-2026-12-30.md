## 1.36.1-beta12 self-review of 1.36.1 (Claude, 2026-12-30)

- **Scope:** Claude read the full addon code diff from `v1.36.0` to beta11 (not test diffs or every translation) and ran about 25 throwaway probes in the mocked client: item gone or rule off before a click, queue potion clicked in the window, loading screen or missing item during Equip ready gear, profile switch, Move reminders, row limit changes, unreadable day/night, Paladin class-aware picks.
- **No crash, wrong cast or combat finding.** Three small problems fixed:
  - Help text on the Target and Nearby pages still said Nearby uses your Target preferences and that "Allow" picks the spells. It now describes the two separate choices, in all languages. Window names in the German, Spanish, French and Portuguese Nearby tooltip now match the window title.
  - Settings search for **Include in Nearby** pointed at a Paladin-only button. It now highlights the spell list for everyone else.
  - Beta-only wording removed from CHANGELOG.
- **Checked and left alone:** checkboxes in combat (settings close when combat starts), applied-change lines, live recount with a menu open. A left-out blessing stays out of Nearby even when picked for a class.
- **Known gap, older than 1.36.1:** the Nearby status button tooltip has no translations.
- **Tests:** 1,949 distinct focused checks passed, 0 failed, 2 new. Locale audit passed at 2,279 keys. Lua 5.1 mock only; no full suite and no live client check.
- **Package:** `_releases/betas/BuffTap-1.36.1-beta12.zip`, 181 files, 8,954,907 bytes, SHA-256 `a86d1f802fe86c26cb609cec1ac05414bd0a41842e5b2328e4bd75b3f10ebb25`. Installed to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`, byte-verified, WTF and SavedVariables untouched. Backup `_releases/betas/installed-before-1.36.1-beta12-20261230-124617.zip`. Receipts: `BuffTap-1.36.1-beta12-receipt.json`, `BuffTap-1.36.1-beta12-installed.json`. No commit, push or publication.
- **Before publishing:** clean full release suite; final version and notes; `docs/CURSEFORGE-DESCRIPTION.md` line 46 and the live page still describe the separate Situational icon.
