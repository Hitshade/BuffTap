# Archived handoff entries: 1.36.0-beta18 and beta17

## 1.36.0-beta18 weapons after fishing, location strip (Claude, 2026-12-29)

- Owner request. New ready-made rule "Weapons after fishing" in `PlaceFishing.lua` (rule kind `fishing`, off until added). Remembers both hands before a pole goes on, offers them back after `wait` seconds without a channel (30/60/120/300), or at once after mounting, a zone change or a fight. Needs one cast first.
- Main hand first, then the off-hand by itself, even after a click. Uses the existing swap checks. Any channel with a pole in hand counts as fishing. Yields to a gear rule that already changed slot 16 or 17.
- Saved per character in `BuffTapDB.placeHands`; not exported; kept by a profile reset. A reload between the two swaps loses the off-hand step (not the weapon).
- Page: "You are in ..." moved out of the If section into its own strip above it. New Wait selector, shown only for this rule. Nine locales translated.
- 17 new tests in `tests/test_places_fishing.py`, imported by `run_release.py`. The mock is sent channel events by hand. **Not tested live:** the two-hand swap, two identical one-handed weapons, and Forever's fishing channel events.
- Focused mocked Lua 5.1 checks: 2,800 distinct checks passed, zero failures. Locale audit passed. Log `docs/reviews/1.36.0-beta18-focused.txt`. Full suite not run.
- ZIP `_releases/betas/BuffTap-1.36.0-beta18.zip`, 180 files, 8,897,112 bytes, SHA-256 `4acc449887b8dbb2b1037c4cc0b7a6a4be9cbb0f5fa6e7f6317ed088ba31c4f8`. Receipt `_releases/betas/BuffTap-1.36.0-beta18-receipt.json`.
- Install: over beta17 in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`, all 180 files byte-verified. Backup `_releases/betas/installed-before-1.36.0-beta18-20261229-205518.zip`. Install receipt `_releases/betas/BuffTap-1.36.0-beta18-installed.json`. WTF and SavedVariables untouched. GitHub issues checked: one open (17).

## 1.36.0-beta17 starting places for protection potions (Claude, 2026-12-29)

- Owner request. Nine protection potion presets now start with places; before, they did nothing until a place was picked. Only new rules are affected. No other behavior changed since beta16.
- Fire: Onyxia's Lair, Molten Core, Blackwing Lair. Frost: Barrow Deeps, Naxxramas. Nature: Hyjal Summit, Ahn'Qiraj Temple. Shadow: Hyjal Summit, Naxxramas. Arcane: Barrow Deeps.
- Evidence: potion schools from Forever 1.60.1.71619 spell data. Onyxia, Hyjal and Barrow Deeps from third-party Forever guides (rankedboost.com), partly read as summaries. The four older raids from Classic guides; one Forever guide lists Molten Core, Blackwing Lair and Ahn'Qiraj as not dated yet. **Boss damage was not verified in the Forever client.** Recheck when those raids open.
- Owner request: the Fire Protection example in the patch notes, release notes and description draft is now Onyxia's Lair, not Molten Core.
- Left empty on purpose: Holy Protection, Magic Resistance, Stoneshield, slaying and purging potions, detection draughts and similar.
- 2 new Situational tests. Focused mocked Lua 5.1 checks: 2,783 distinct checks passed, zero failures. Log `docs/reviews/1.36.0-beta17-focused.txt`. Full suite not run.
- ZIP `_releases/betas/BuffTap-1.36.0-beta17.zip`, 179 files, 8,890,497 bytes, SHA-256 `2242a8f128d808b0d1c1a909ee5a1c927c642ad5793b3bd0747c0e142564cf07`. Receipt `_releases/betas/BuffTap-1.36.0-beta17-receipt.json`.
- Install: over beta16 in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`, all 179 files byte-verified. Backup `_releases/betas/installed-before-1.36.0-beta17-20261229-203458.zip`. Install receipt `_releases/betas/BuffTap-1.36.0-beta17-installed.json`. WTF and SavedVariables untouched. GitHub issues checked: one open (17).

