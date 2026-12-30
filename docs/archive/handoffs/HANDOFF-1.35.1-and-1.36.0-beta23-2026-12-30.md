# Rolled from docs/HANDOFF.md on 2026-12-30, verbatim

## 1.36.0-beta23 fixes from the beta22 review (Claude, 2026-12-29)

- Review: Codex `_briefs/049-1.36.0-beta22-codex-review/REPORT.md` (hold, 4 blockers, 3 corrections). All seven reproduced on beta22 and fixed. The three beta21 blockers stay closed.
- **1, blocker, fixed:** `OpenPlaceClick` starts a click context before the protected use, on the separate icon and the main reminder; `ClosePlaceClick` ends it in PostClick. Only a cast ID sent inside it confirms the item (`PlaceSent`, `PlaceCast`). Without one, a smaller stack or the visible effect counts, otherwise the item is offered again with growing pauses.
- **2, blocker, fixed:** exact spots are saved as `at:Zone>Area` with coded names. Older `spot:` keys with one meaning are converted by `cleanRule`. Keys with two possible meanings answer "unknown", so they start nothing, as a place or as an exception. Keys may be 240 bytes long.
- **3, blocker, fixed:** `PlaceQueueSound` keeps one pending sound while the reminder stays up and plays it when the pause ends. It is dropped when the reminder goes, sounds are off, or the other reminder sounded. The separate icon had the same gap and is fixed too.
- **4, blocker, fixed:** `KeepTheseHands` needs a readable main hand and a readable or certainly empty off-hand. Otherwise nothing changes and a chat line says so.
- **5 to 7, fixed:** copying uses only the setup a character uses now; the introduction is scheduled when the setup guide ends; release wording names compatible oils, and the internal cleanup line is gone. The Weapons tooltip says the same.
- 28 new tests in `tests/test_places_final.py` and `tests/test_places_fishing.py`. Every one of the six code findings has a test that fails on the beta22 source.
- **Needs a live check:** whether the game sends `UNIT_SPELLCAST_SENT` during the click. If it comes later, an item without a visible effect or smaller stack is offered again after a pause instead of counting as used. Also: a held-back sound on the main reminder; Keep these weapons; a Rogue with an imbue poison and an oil on one hand, and each of the four poisons beside an oil; importing changed Automatic fishing settings and back while a shield is pending; changing poles while a cast ends; sword and shield across a fight and `/reload`; two identical weapons.
- Focused mocked Lua 5.1 checks: 2,908 distinct checks passed, zero failures. Locale audit passed. Log `docs/reviews/1.36.0-beta23-focused.txt`. Full suite not run.
- ZIP `_releases/betas/BuffTap-1.36.0-beta23.zip`, 180 files, 8,908,322 bytes, SHA-256 `6ecfe896bab9a03409614640d096e74499334849b18249a211cdf42946eddd3d`. Receipt `_releases/betas/BuffTap-1.36.0-beta23-receipt.json`.
- Install: over beta22 in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`, all 180 files byte-verified. Backup `_releases/betas/installed-before-1.36.0-beta23-20261229-225004.zip`. Install receipt `_releases/betas/BuffTap-1.36.0-beta23-installed.json`. WTF and SavedVariables untouched. GitHub issues checked: one open (17).

## 1.35.1 Stable promotion (Codex)

- Owner approved the local beta in game and authorized publication contingent on the full suite, followed by a CurseForge reply thanking Optix. The stable promotion changes only version and release-note identity. Owner feedback did not specify individual native edge cases.
- Rechecked GitHub issues (nine returned, all closed, no new blocker) and verified Optix's unanswered CurseForge report. Preserved the older candidate ZIP, receipts and suite log in `_releases/archive/1.35.1-superseded-candidate/`.
- Final stable source passed all 5,090 mocked Lua 5.1 scenarios with zero failures. Log `docs/reviews/1.35.1-full-suite.txt`. Only the result line in the changelog was updated after the run.
- Built `_releases/BuffTap-1.35.1.zip`, 169 files, 8,378,868 bytes, SHA-256 `4a539793e1912c0d1c1883785e8ec7a525e0465efe2b0740b9970de5270b7e92`. All contents match the checkout. Preflight compiled 66 Lua files and the 11-client-locale audit passed. Receipt `_releases/receipts/BuffTap-1.35.1-build.json`.
- Pushed commit `24a64885d08d5fa930298ad6d251517fd4fce718` and tag `v1.35.1`. Published [GitHub release 502133466](https://github.com/Hitshade/BuffTap/releases/tag/v1.35.1), asset `964050803`. The public ZIP matches the build digest. Receipt `_releases/receipts/BuffTap-1.35.1-github.json`.
- Published [CurseForge file 10702833](https://www.curseforge.com/wow/addons/bufftap/files/10702833) as Release for Forever 1.60.1 with automatic publication and Embedded LibDBIcon-1.0. Dashboard Approved and public release notes verified. The CDN ZIP matches the build digest. Receipt `_releases/receipts/BuffTap-1.35.1-curseforge.json`.
- Posted and verified the [reply to Optix](https://www.curseforge.com/wow/addons/bufftap/comments) thanking them for the report and explaining that 1.35.1 stays quiet when a missing Spellstone cannot be made because there are no Soul Shards. The reminder can return once a shard is available.

