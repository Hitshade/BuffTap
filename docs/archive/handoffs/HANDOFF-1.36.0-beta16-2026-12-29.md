## 1.36.0-beta16 fixes from the Codex and Antigravity beta15 reviews (Claude, 2026-12-29)

- Reviews: Codex `_briefs/040-1.36.0-beta15-codex-review/REPORT.md` (hold), Antigravity `_briefs/041-1.36.0-beta15-antigravity-quick-review/REPORT.md` (ready, reading only). Both agree the beta14 fallback finding is closed. Antigravity did not catch the drag blocker.
- **Codex 1, blocker, fixed:** dragging the separate icon or a rejected click cleared all holds, so two reminders could offer one flask.
- **Codex 2, fixed:** stealth, death and an icon that refuses its action now release its holds.
- **Codex 3, fixed in the mock:** a button still blocked one second after riding was allowed gives its rules to the separate icon and is tried again later. Needs a live check with vehicles and taxis.
- **Codex 4, fixed:** cast events fall back to the unfiltered registration.
- **Antigravity:** the dead check and the refresh after a failed riding attempt are in. Not real: a pause of the main button also pauses the separate icon, so nothing is blocked (1); queued rules never wait behind the separate icon (2); rules without a valid spell or item are dropped by `cleanRule`, so the nil cases can't happen (5).
- Wording: Codex's replacement for the priority sentence is on the page, in the tooltip, in nine locales and in the release notes, and its last sentence is in the description draft. The introduction is slightly taller.
- Findings 3 to 7 of the beta14 review are still deferred. Codex says none blocks the full suite; same-spell confirmation is a live watch item.
- 7 new Situational tests plus one updated for the wording. All 8 fail against the beta15 source.
- Focused mocked Lua 5.1 checks: 2,781 distinct checks passed, zero failures. Locale audit passed. Log `docs/reviews/1.36.0-beta16-focused.txt`. Full suite not run.
- ZIP `_releases/betas/BuffTap-1.36.0-beta16.zip`, 179 files, 8,890,000 bytes, SHA-256 `7dcea591d0c9878983aade8a7e3dfbe0feecd48a368dd38c7352e33dad1fcd48`. Receipt `_releases/betas/BuffTap-1.36.0-beta16-receipt.json`.
- Install: over beta15 in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`, all 179 files byte-verified. Backup `_releases/betas/installed-before-1.36.0-beta16-20261229-201754.zip`. Install receipt `_releases/betas/BuffTap-1.36.0-beta16-installed.json`. WTF and SavedVariables untouched. GitHub issues checked: one open (17).

