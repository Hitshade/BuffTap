# Archived handoff entry: 1.36.0-beta22

## 1.36.0-beta22 fixes from the beta21 review and all deferred findings (Claude, 2026-12-29)

- Review: Codex `_briefs/048-1.36.0-beta21-codex-review/REPORT.md` (hold, 3 blockers). All three reproduced on beta21 and fixed, with its other items.
- **Codex 1 and 2, blockers, fixed** (`WeaponCoatings.lua`): `WeaponChoiceState` reads the slot a choice uses. Sebacious, Numbing, Atrophic and Occult Poison are judged only on the Temporary slot, and recognized there by enchant ID. Selection and click validation share `WeaponActionFor`.
- **Precedence:** an oil or stone chosen for a hand always comes before one of these poisons on that hand, also with an empty slot, unless it does not fit the weapon. Imbue poisons and oils stay independent. The poison's tooltip on the Weapons page says so.
- **Codex 3, blocker, fixed** (`PlaceFishing.lua`): when a fishing rule changes, `PlaceFishingRules` drops click permission and the saved Automatic continuation for good. Re-importing the old terms does not restore them. The off-hand stays recoverable.
- **Findings earlier reviews had left for later, all fixed:** a suppressed sound used up the shared run (beta14 3); item confirmation by cast ID, early success, and longer pauses for items with no visible effect (beta14 4); gear kept on in unnamed zones, polling backoff, border wait for a first Automatic rule (beta14 5); place names with `>` and incomplete exception lists (beta14 6); introduction for existing accounts with an unfinished guide (beta14 7); giving up a missing off-hand with **Keep these weapons** (beta19 Codex 3); copying rules between characters and classes; Situational coatings renewed in their last minute; stat scrolls and matching elixirs share a turn, also with everyday reminders; two hidden labels removed.
- Zone names are saved account-wide in `profileDB.global.placeNames`, per game language. Existing settings need no migration.
- 7 new fishing tests and the new module `tests/test_places_final.py` (24 tests, added to `tests/run_release.py`). 27 of these 31 fail on the beta21 source. One older test was replaced because the oil precedence changed.
- **Needs a live check:** a Rogue with an imbue poison and an oil on one hand, and each of the four poisons beside an oil; importing changed Automatic fishing settings and back while a shield is pending; changing poles while a cast ends; sword and shield across a fight and `/reload`; two identical weapons; order of cast events for used items.
- Still open by owner choice, not defects: the backburner features in the list below, and casting on others.
- Focused mocked Lua 5.1 checks: 2,883 distinct checks passed, zero failures. Locale audit passed. Log `docs/reviews/1.36.0-beta22-focused.txt`. Full suite not run.
- ZIP `_releases/betas/BuffTap-1.36.0-beta22.zip`, 180 files, 8,906,682 bytes, SHA-256 `c03ab64643280518a6c245544aa5f8ce76e3773ed3f205a457c3a0805a1d3189`. Receipt `_releases/betas/BuffTap-1.36.0-beta22-receipt.json`.
- Install: over beta21 in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`, all 180 files byte-verified. Backup `_releases/betas/installed-before-1.36.0-beta22-20261229-221010.zip`. Install receipt `_releases/betas/BuffTap-1.36.0-beta22-installed.json`. WTF and SavedVariables untouched. GitHub issues checked: one open (17).

