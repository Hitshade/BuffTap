# Archived handoff entry: 1.36.0-beta19

## 1.36.0-beta19 fixes from the Codex and Antigravity beta18 reviews (Claude, 2026-12-29)

- Reviews: Codex `_briefs/042-1.36.0-beta18-codex-review/REPORT.md` (hold, 3 blockers), Antigravity `_briefs/043-1.36.0-beta18-antigravity-quick-review/REPORT.md` (ready, reading only). Codex confirmed its four beta15 findings closed in the mock. All in `PlaceFishing.lua` unless noted.
- **Codex 1, blocker, fixed:** with two identical weapons, the off-hand uses whichever copy the main hand did not take.
- **Codex 2, blocker, fixed:** `placeHands.back` saves an off-hand still to come. It survives a reload, a fight, the rule or page being off, and three refusals. Only the same uninterrupted swap or the same Automatic rule continues by itself; otherwise it waits for a click. Hiding it, wearing another main hand or filling the slot ends it.
- **Codex 3, blocker, fixed:** an unreadable off-hand is not saved as empty. An off-hand that disappears is remembered for 10 seconds, so a slow pole swap keeps it.
- **Codex 4, fixed:** only the Fishing channel counts, and an old cast is cleared once normal weapons are seen. **Codex 5, fixed:** a dismissal lasts until the next cast. **Codex 6, fixed:** `/bt gear` and the page button restore a fishing swap (`PlaceRules.lua`).
- **Antigravity:** the clash with a gear rule due in the same pass is fixed, and a failed main-hand swap forgets its off-hand step after a minute. Not real: shared retries (the count resets when the pole comes off).
- Owner request: Consumables has a line with an Open Situational button (`Options.lua`). Nine locales translated. Codex's suggested wording used in the notes.
- 12 new tests in `tests/test_places_fishing.py`. **Needs a live check:** the two-hand swap with a shield and with two identical weapons, a fight or `/reload` between the hands, and Forever's fishing channel spell ID.
- Focused mocked Lua 5.1 checks: 2,812 distinct checks passed, zero failures. Locale audit passed. Log `docs/reviews/1.36.0-beta19-focused.txt`. Full suite not run.
- ZIP `_releases/betas/BuffTap-1.36.0-beta19.zip`, 180 files, 8,900,097 bytes, SHA-256 `f70d3b0d1bb73c2fdddf77bba8624f32c2ece0c7ca02b53af3f56caca39c8723`. Receipt `_releases/betas/BuffTap-1.36.0-beta19-receipt.json`.
- Install: over beta18 in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`, all 180 files byte-verified. Backup `_releases/betas/installed-before-1.36.0-beta19-20261229-210823.zip`. Install receipt `_releases/betas/BuffTap-1.36.0-beta19-installed.json`. WTF and SavedVariables untouched. GitHub issues checked: one open (17).

