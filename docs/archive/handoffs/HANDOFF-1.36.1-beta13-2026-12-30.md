## 1.36.1-beta13 fixes for the independent beta12 review (Claude, 2026-12-30)

All six findings in `_briefs/055-1.36.1-codex-full-review.md` were confirmed and fixed. Findings 1 to 5 failed as new tests on beta12 first.

1. **Scroll:** rows no longer slide. New rows fade in place, so art, click area and armed action always match.
2. **Batch:** the click records rule, slot, GUID and full link. Each step rechecks the rule and finds that exact copy. Remind only, a missing or unreadable copy, or a rule that no longer applies leaves the piece in the bags with a chat reason. A foreign copy in the slot never counts. An identical full link after our own request does, as in `landed`. A loading screen makes the batch wait.
3. **Window off:** `PlaceNeedsWindow` rules no longer claim a slot, an effect or the fishing weapons ahead of rules that work without the window. An Automatic rule that would need a click also steps aside. Order is unchanged while the window is on.
4. **Binding:** `note="unbound"` gear is left out of the plan with a reason and checked again before each request. Its own warned row stays.
5. **Restore:** `PlaceGearRestorable(true)` keeps a restore-only window for gear put on from the window (row or batch), and for an off-hand still to follow after fishing. New optional saved flag `mem.window`. **Choice to confirm with the owner:** Automatic and BuffTap key swaps, and simply holding the pole, do not keep it open, because the owner asked for those to show briefly and leave.
6. **Notes:** all three records corrected.

- **GitHub issues checked 2026-12-30:** none open. Latest is closed issue 17, unrelated.
- **Tests:** 1,971 distinct focused checks passed, 0 failed, over 28 modules (eight Situational and layout modules rerun after the last edit). 22 new. Logs: `_releases/betas/BuffTap-1.36.1-beta13-focused.txt` and `BuffTap-1.36.1-beta13-repro-on-beta12.txt` (13 failures expected there, two of them partly test setup). Locale audit passed at 2,281 keys. Lua 5.1 mock only; no full suite and no live client check.
- **Package:** `_releases/betas/BuffTap-1.36.1-beta13.zip`, 181 files, 8,957,490 bytes, SHA-256 `c6d036ddbd1c9f6b04db3a8fe40e5ef39908c072963c4132bef010745d6051a7`. Every file matches the checkout. Receipt `_releases/betas/BuffTap-1.36.1-beta13-receipt.json`. Installed to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`, 181 files byte-verified, WTF and SavedVariables untouched. Backup `_releases/betas/installed-before-1.36.1-beta13-20261230-140828.zip`. Install receipt `_releases/betas/BuffTap-1.36.1-beta13-installed.json`. No commit, push or publication.
- **Live:** the owner reported that beta13 seems fine in game (2026-12-30). Not confirmed case by case: clicking and wheel scrolling over filled rows with the default wheel binding; combat starting during a scroll, drag or batch; a portal or loading screen mid-batch; Restore usual gear after the last row clears; a piece that may bind, clicked on its own row.
