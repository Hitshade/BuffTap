# Archived handoff entries: 1.36.0-beta4 to beta6

## 1.36.0-beta6 Codex beta5 review fixes (Claude, 2026-12-29)

- Checked every finding in `_briefs/034-1.36.0-beta5-codex-review/REPORT.md` against the source. `_briefs/035-1.36.0-beta6-codex-comparison.md` lists fixed, declined and open items. All three blockers are fixed.
- Main changes: usual gear survives unreadable or late swaps and is matched by item GUID when available; clicks verify the rule and the exact button contents; effects that do the same job share one turn; situational flasks, food and main-hand coatings hold back the matching main reminder; places and ready-made rules are grouped under headings.
- 7 new strings in nine locales. Locale audit passed.
- Focused mocked Lua 5.1 checks: 2,430 distinct checks passed, zero failures. Log `docs/reviews/1.36.0-beta6-focused.txt`. Full suite not run. Nothing in beta4, beta5 or beta6 is confirmed live, including GUID lookup by plain location table.
- ZIP `_releases/betas/BuffTap-1.36.0-beta6.zip`, 176 files, 8,440,320 bytes, SHA-256 `7c44e36aa62eac97032990b8a316b7291818c98b724ab169210fe20b6703470d`. Receipt `_releases/betas/BuffTap-1.36.0-beta6-receipt.json`.
- Install: over beta5 in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`, all 176 files byte-verified. Backup `_releases/betas/installed-before-1.36.0-beta6-20261229-171007.zip`. Install receipt `_releases/betas/BuffTap-1.36.0-beta6-installed.json`. WTF and SavedVariables untouched. GitHub issues checked: one open (17).

## 1.36.0-beta5 Situational class buffs and tooltips (Claude, 2026-12-29)

- Added class buff rules (`kind="spell"`) for Priest, Mage, Warlock and Shaman: 15 entries in `B.PlaceSpells`, including Fear Ward. Cast on the player from the existing secure Situational button, click only. Quiet when the same buff is on in My buffs, and while mounted. Unlearned spells can be set up.
- Paladin, Hunter, Warrior, Rogue and Druid have no entries: their candidates are combat cooldowns or replace something My buffs already manages. Default Fear Ward raids come from known encounters, not client data.
- Owner request: item and spell tooltips in the ready-made rules list and on rule rows (`control.showTip` on the shared selector).
- 12 new strings in nine locales. Locale audit passed.
- Focused mocked Lua 5.1 checks: 2,413 distinct checks passed, zero failures. Log `docs/reviews/1.36.0-beta5-focused.txt`. Full suite not run. Nothing in beta4 or beta5 is confirmed live.
- ZIP `_releases/betas/BuffTap-1.36.0-beta5.zip`, 176 files, 8,435,979 bytes, SHA-256 `9221d04a5ac2b4a0ee3fb967b5f687056212ea5e065c45ffeb741ac62c98ca24`. Receipt `_releases/betas/BuffTap-1.36.0-beta5-receipt.json`.
- Install: over beta4 in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`, all 176 files byte-verified. Backup `_releases/betas/installed-before-1.36.0-beta5-20261229-164438.zip`. Install receipt `_releases/betas/BuffTap-1.36.0-beta5-installed.json`. WTF and SavedVariables untouched. GitHub issues checked: one open (17).

## 1.36.0-beta4 Situational reminders and review fixes (Claude, 2026-12-29)

- Compared the Codex and Antigravity reviews against the source: `_briefs/033-1.36.0-beta4-review-comparison.md` lists what was fixed, declined and left open. Six item-ID claims were withdrawn by Antigravity.
- Gear: usual item saved before the swap, exact-copy restore, manual changes respected, settings reset keeps it, clicks rechecked, unreadable states pause.
- Added consumable rules on a separate secure button (`PlaceIcon.lua`), `PlacePresets.lua`, and every ready-made rule and tracked consumable listed before it is carried. Place data regenerated with 14 more instances and Zephras Isle.
- Owner reports: reminders now wait 2 seconds instead of 10, recheck after late zone names, and ignore a taxi reading while the player has control. The live cause is still unconfirmed. Move reminders always shows the Situational handle.
- GitHub issue 17 (rowdy82): shared `ItemUsable` helper accepts the no-mana answer only for characters without a mana pool.
- Focused mocked Lua 5.1 checks: 2,404 distinct checks passed, zero failures. Log `docs/reviews/1.36.0-beta4-focused.txt`. Locale audit passed. Page layout checked as a German wireframe only. Full suite not run. Nothing in this beta is tested live, including the item button, weapon oils and the new place names.
- ZIP `_releases/betas/BuffTap-1.36.0-beta4.zip`, 176 files, 8,430,123 bytes, SHA-256 `2735b1b7afd4ae608b346eed60e6c09541d4d5313a8507f7c71a35a5a1ccd65b`. Receipt `_releases/betas/BuffTap-1.36.0-beta4-receipt.json`.
- Install: over beta3 in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`, all 176 files byte-verified. Backup `_releases/betas/installed-before-1.36.0-beta4-20261229-163131.zip`. Install receipt `_releases/betas/BuffTap-1.36.0-beta4-installed.json`. WTF and SavedVariables untouched. GitHub issues checked: one open (17).

