## 1.36.0-beta8 Situational fixes and any-item rules (Claude, 2026-12-29)

- Fixed every finding in `_briefs/037-1.36.0-beta7-claude-review/REPORT.md`: abandoned swaps free the slot (late arrivals still recognized for 60 seconds), empty slots can be filled, `/bt gear` restores every slot, interchangeable copies work, no double offer after a click, and no false "not in your bags" message.
- Owner request, any item: weapons, off-hands, ranged and relics can have rules; worn gear with a use effect can be offered (`rule.use`); **Copy** gives one item several rules; unloaded items can be retried.
- Owner request, notes: PatchNotes.lua and RELEASE-NOTES.md rewritten as a setup guide with examples. New CurseForge description section, not live yet.
- **Live check passed (owner, 2026-12-29):** `C_Item.GetItemGUID` returns an `Item-` ID for an equipped item. Everything else in beta8 is untested live, including weapon swaps, worn-gear effects and empty slots.
- Open from Codex's beta6 report: shared cooldown or an unrelated cast marking an item used, weapon fit for the two undead weapon items, late biome names, a new rule skipping the arrival wait, and a nil mount answer for spells. Known limit: a two-handed weapon and an off-hand can't replace each other.
- Seven new strings and one changed string in nine locales. Locale audit passed.
- Focused mocked Lua 5.1 checks: 2,459 distinct checks passed, zero failures. Log `docs/reviews/1.36.0-beta8-focused.txt`. Full suite not run. The nine modules covering Situational, layout and settings search were rerun after the last edit (search mapping only); the other groups passed just before it. Outside that count, one koKR title check in `test_search_languages_1325.py` still fails, as it does on 1.35.1; resolve it before the full suite.
- ZIP `_releases/betas/BuffTap-1.36.0-beta8.zip`, 176 files, 8,448,396 bytes, SHA-256 `4ff853c3e85b989dbf25fcfe6a26d5d5e930385f32f994cf5596e4126edd5a15`. Receipt `_releases/betas/BuffTap-1.36.0-beta8-receipt.json`.
- Install: over beta7 in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`, all 176 files byte-verified. Backup `_releases/betas/installed-before-1.36.0-beta8-20261229-175156.zip`. Install receipt `_releases/betas/BuffTap-1.36.0-beta8-installed.json`. WTF and SavedVariables untouched. GitHub issues checked: one open (17).

