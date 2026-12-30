## 1.36.0-beta13 fuller rule list, stronger override, clearer wording (Claude, 2026-12-29)

- Ready-made list: added weapon oils, stones, poisons (Rogue) and weapon scrolls (Mage), Stoneshield, Magic Resistance, Greater Holy Protection, Beast Slaying, water walking and detection draughts, Marks of the Dawn. IDs and buffs from the 1.60.1.71619 tables. New headings in `B.PlaceGroups`; elixirs split by purpose. Dropdown is 460 wide and 16 rows; place dropdowns 10 rows.
- Override: a rule now also holds the everyday reminder while its effect is up, while another Situational icon is in front of it, and for every elixir of the same line (`PlaceEffectKey`). Missing items, dismissed rules and Remind only still leave the everyday reminder alone.
- Owner asked for plainer notes with an old-school WeakAuras flavor. `PatchNotes.lua`, `RELEASE-NOTES.md`, the 1.36.0 `CHANGELOG.md` entry and the description section were rewritten. The old beta-by-beta changelog text is in `docs/reviews/1.36.0-beta-history.md` (use `git add -f`).
- Owner found the Add button beside the location and the "Nowhere" default confusing. They are now "Add my location" beside "Add a place", and "Add an exception". No saved settings changed.
- Brief 038 updated for beta13. Codex had not written a report when this was built. Not seen in the game yet.
- Focused mocked Lua 5.1 checks: 2,698 distinct checks passed, zero failures. Log `docs/reviews/1.36.0-beta13-focused.txt`. Full suite not run. The koKR title check is still open.
- ZIP `_releases/betas/BuffTap-1.36.0-beta13.zip`, 179 files, 8,885,930 bytes, SHA-256 `bd5eec9e0af33f6ae0bd07705b817555d6f0ca2ab70dd9d873931ba07e445d68`. Receipt `_releases/betas/BuffTap-1.36.0-beta13-receipt.json`.
- Install: over beta12 in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`, all 179 files byte-verified. Backup `_releases/betas/installed-before-1.36.0-beta13-20261229-191720.zip`. Install receipt `_releases/betas/BuffTap-1.36.0-beta13-installed.json`. WTF and SavedVariables untouched. GitHub issues checked: one open (17).

