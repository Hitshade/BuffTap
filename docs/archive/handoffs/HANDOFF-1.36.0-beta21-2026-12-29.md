# Archived handoff entry: 1.36.0-beta21

## 1.36.0-beta21 fixes from the beta20 reviews (Claude, 2026-12-29)

- Reviews: Codex `_briefs/046-1.36.0-beta20-codex-review/REPORT.md` (hold, 2 blockers), Antigravity `_briefs/047-1.36.0-beta20-antigravity-quick-review/REPORT.md` (ready, reading only, did not cover fishing). Both blockers reproduced on beta20 and fixed.
- **Codex 1, blocker, fixed** (`PlaceFishing.lua`, dispatcher in `PlaceRules.lua`): only a recognized channel start records the pole and cast. A stop only restarts the wait when it matches that cast and the same readable pole. A stop alone, late, or after a pole change proves nothing.
- **Codex 2, blocker, fixed:** permission to finish a swap, and the saved Automatic continuation, are tied to the rule's terms (`terms()`: number, how, wait, state, group, places, exceptions). An import or same-class copy that changes the rule ends them; the off-hand stays recoverable. A general profile switch keeps an unchanged rule going.
- **Weapon slot question, settled from Forever client data** (`SpellEffect`): Instant, Deadly, Crippling, Mind-numbing and Wound Poison, imbue scrolls, Warlock stones and Shaman imbues use effect 360 (imbue). Oils, sharpening stones and **Sebacious, Numbing, Atrophic and Occult Poison** use effect 54 (temporary). Codex's case (Instant Poison reported as Temporary) does not match this data. The four effect 54 poisons now count as coatings (`coating=true`).
- **Also fixed, present in public 1.35.1:** the everyday reminder for those four poisons could replace an active oil or stone without the replace option.
- Codex's two wording changes applied, the weapon bullet extended for the four poisons.
- 11 new fishing tests and 3 weapon tests. 11 of the 14 fail on the beta20 source; the other 3 guard behavior that already worked.
- **Needs a live check:** changing poles while a cast ends; importing changed fishing settings between hands; sword and shield across a fight and `/reload`; two identical weapons; Fishing event order; for a Rogue, one of the four poisons next to an oil.
- Focused mocked Lua 5.1 checks: 2,853 distinct checks passed, zero failures. Locale audit passed. Log `docs/reviews/1.36.0-beta21-focused.txt`. Full suite not run.
- ZIP `_releases/betas/BuffTap-1.36.0-beta21.zip`, 180 files, 8,901,432 bytes, SHA-256 `035f9dd39aaf8fd78d8073420134e4623893fb4355db956d42741abf9a79c056`. Receipt `_releases/betas/BuffTap-1.36.0-beta21-receipt.json`.
- Install: over beta20 in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`, all 180 files byte-verified. Backup `_releases/betas/installed-before-1.36.0-beta21-20261229-215137.zip`. Install receipt `_releases/betas/BuffTap-1.36.0-beta21-installed.json`. WTF and SavedVariables untouched. GitHub issues checked: one open (17).

