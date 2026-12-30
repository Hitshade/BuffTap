## 1.36.0-beta12 side-by-side Situational page (Claude, 2026-12-29)

- Owner found the beta11 page too cramped, especially the rule table and the conditions, and rejected a two-page view and pop-up editors. The page now has the rule table on the left (nine rules before scrolling) and the selected rule on the right, with one labeled line per condition and one line per place.
- Owner request: an item dropped anywhere on the table or editor adds a rule. The add box still works.
- Move up and Move down sit in the table header. "Add where I am now" became Add beside the location.
- Only `PlaceOptions.lua`, one `SettingsFinder.lua` mapping, seven translated strings, tests and notes changed. No rule behavior or saved settings changed. Not seen in the game yet; live checks from beta9 and beta10 still apply.
- Codex had not started the beta11 review, so brief 038 was updated for beta12.
- Focused mocked Lua 5.1 checks: 2,695 distinct checks passed, zero failures. Log `docs/reviews/1.36.0-beta12-focused.txt`. Full suite not run. The koKR title check in `test_search_languages_1325.py` is still open.
- ZIP `_releases/betas/BuffTap-1.36.0-beta12.zip`, 179 files, 8,886,397 bytes, SHA-256 `2ab9add0bc648ed5cb513ec5433e0f5934279e4a37d3512ae36d792b9ccdbebf`. Receipt `_releases/betas/BuffTap-1.36.0-beta12-receipt.json`.
- Install: over beta11 in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`, all 179 files byte-verified. Backup `_releases/betas/installed-before-1.36.0-beta12-20261229-190209.zip`. Install receipt `_releases/betas/BuffTap-1.36.0-beta12-installed.json`. WTF and SavedVariables untouched. GitHub issues checked: one open (17).

## 1.36.0-beta9 More situations, sounds and the normal reminder (Claude, 2026-12-29)

- Owner requests: rule icon in the editor; single spots, cities and inns, all battlegrounds, underwater and Except places; an optional sound; one alert per queue; and a per-rule choice to use BuffTap's normal reminder and binding (`PlaceQueue.lua`).
- Queue check: four gear slots at once go on and come back, one at a time, in Automatic, icon and normal reminder modes, with delayed swaps in the mocked game.
- The main button's mounted block is lifted only while a Situational action is on it. **Check this live first:** the carrot rule set to Use my BuffTap reminder.
- Everything new in beta8 and beta9 is untested live, including `IsSubmerged`, resting, spots, weapon swaps, worn effects and empty slots. The Eastern Plaguelands riding reminder still needs the owner's check.
- 17 new or changed strings in nine locales. Locale audit passed.
- Focused mocked Lua 5.1 checks: 2,686 distinct checks passed, zero failures. Log `docs/reviews/1.36.0-beta9-focused.txt`. Full suite not run. The koKR title check in `test_search_languages_1325.py` noted under beta8 is still open.
- ZIP `_releases/betas/BuffTap-1.36.0-beta9.zip`, 177 files, 8,457,762 bytes, SHA-256 `010a830bf5fa969dfd9cb6b66f508654da982e74636475451231fc2c8a101d84`. Receipt `_releases/betas/BuffTap-1.36.0-beta9-receipt.json`.
- Install: over beta8 in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`, all 177 files byte-verified. Backup `_releases/betas/installed-before-1.36.0-beta9-20261229-181509.zip`. Install receipt `_releases/betas/BuffTap-1.36.0-beta9-installed.json`. WTF and SavedVariables untouched. GitHub issues checked: one open (17).

