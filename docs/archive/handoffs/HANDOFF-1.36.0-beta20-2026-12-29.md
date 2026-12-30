# Archived handoff entry: 1.36.0-beta20

## 1.36.0-beta20 fixes from both beta19 reviews (Claude, 2026-12-29)

- Reviews: Codex `_briefs/044-1.36.0-beta19-codex-review/REPORT.md` (hold, 2 blockers), Antigravity `_briefs/045-1.36.0-beta19-antigravity-addon-review/REPORT.md` (hold, 1 blocker). All three blockers were real and are fixed.
- **Codex 1, blocker, fixed** (`PlaceFishing.lua`): the saved off-hand (`placeHands.back`) and the permission to equip it (`placeHandsGo`) are separate. Permission ends after three refusals, an edit of that rule, an item missing for a second in a complete bag scan, or a minute outside combat. Remind only never equips. An unreadable bag only pauses it. An Automatic rule may still resume.
- **Codex 2, blocker, fixed:** a cast is stored with the pole's item GUID. Another pole, an unreadable pole, or the rule or page being off means a new cast is needed. A reload with the same pole keeps it.
- **Codex 3, part fixed:** chat lines wait at most 8 seconds for the second hand. **Codex 4, fixed:** editing another rule keeps a dismissal. **Codex 5, done:** suggested public text applied, adjusted where beta20 changed behavior.
- **Antigravity 1, blocker, fixed** (`PlaceRules.lua`, `WeaponCoatings.lua`): poisons, imbue scrolls and Warlock stones (`weapon-imbue`) are apart from oils and stones (`weapon-coating`), with class and weapon checks. Enchants 2684 and 2685 (Consecrated Sharpening Stone, Blessed Wizard Oil, from client spell effects) no longer make a Rogue's poison reminder manual.
- **Antigravity 2 to 5, fixed:** exclusive consumable lines share one turn; `WEAPON_ENCHANT_CHANGED` is watched and there is no polling while unarmed or fishing; the icon's name and sound switches follow the general profile (test version choices are kept) while rules stay per character; the introduction checks other characters; SmartShift goes first.
- **Antigravity 6, no change:** both old labels are always hidden, so players never see them.
- 16 new fishing tests and `tests/test_places_review19.py` (11 tests, imported by `run_release.py`). 21 of the new tests fail on the beta19 source.
- **Needs a live check:** Fishing channel IDs and event order; sword and shield and two identical weapons; a fight and `/reload` between the hands; a shield returned after changing modes; changing poles without casting; a poison, scroll or Warlock stone rule next to an oil; the Open Situational footer in German and Russian at a small scale with a paused effect.
- Focused mocked Lua 5.1 checks: 2,839 distinct checks passed, zero failures. Locale audit passed. Log `docs/reviews/1.36.0-beta20-focused.txt`. Full suite not run.
- ZIP `_releases/betas/BuffTap-1.36.0-beta20.zip`, 180 files, 8,900,584 bytes, SHA-256 `baa38346c358618e9aa97d940ada40c6404c68809052cd1d0f1a23593dd4b53f`. Receipt `_releases/betas/BuffTap-1.36.0-beta20-receipt.json`.
- Install: over beta19 in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`, all 180 files byte-verified. Backup `_releases/betas/installed-before-1.36.0-beta20-20261229-213948.zip`. Install receipt `_releases/betas/BuffTap-1.36.0-beta20-installed.json`. WTF and SavedVariables untouched. GitHub issues checked: one open (17).

