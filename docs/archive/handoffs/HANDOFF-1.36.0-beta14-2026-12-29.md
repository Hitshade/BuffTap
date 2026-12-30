## 1.36.0-beta14 fixes from the Codex beta13 review (Claude, 2026-12-29)

- Codex independently reviewed the beta14 working tree at `6b399cc`; report `_briefs/039-1.36.0-beta14-codex-review/REPORT.md`. Focused Lua 5.1 mock: 269 passed, zero failed, plus in-memory probes. Hold the full suite for the main-button fallback and ownership problems.
- Rewrote `PatchNotes.lua`, `RELEASE-NOTES.md`, `CHANGELOG.md` and `docs/CURSEFORGE-DESCRIPTION.md` after packaging beta14. Preflight passed; these drafts are for the next build.
- Review: `_briefs/038-1.36.0-beta13-codex-review/REPORT.md`, 16 findings, 4 marked blockers. Each was checked against the code.
- Fixed: 1 driver failure recovery, 2 use during a cast while mounted, 3 one rule item at a time on the wheel, 4 gear needs a ready button and one press runs once, 5 missing place names no longer end or start a rule, 6 late landscape names and the border wait for new Automatic rules, 7 spot keys and imported limits, 8 one shared sound run, 9 the announcement (retry and other profiles), 11 drop area, 12 ownership only while the main button works, 13 dismissed rules, 14 shared cooldowns, 15 weapon limits, 16 wording.
- Not changed: 10 is mistaken, both place dropdowns already use headings (`placeChoices` sets `section`; now tested). From 9, a lone character with unfinished setup still counts as a new install. From 13, any main-hand coating still counts as covering a weapon rule, so two reminders never compete for the same weapon. From 12, the blocked-button case had little effect because everyday actions use the same button.
- This also closes the deferred beta6 findings on shared cooldowns, weapon fit, late landscape names and the arrival wait.
- 18 new tests. 17 of them fail against the beta13 source. Technical detail: `docs/reviews/1.36.0-beta-history.md`.
- Still live-only: wheel, key and macro on the real secure button through mounting and combat; a riding rule on the normal key; the Eastern Plaguelands reminder while riding.
- Focused mocked Lua 5.1 checks: 2,716 distinct checks passed, zero failures. Log `docs/reviews/1.36.0-beta14-focused.txt`. Full suite not run. The koKR title check is still open.
- ZIP `_releases/betas/BuffTap-1.36.0-beta14.zip`, 179 files, 8,887,919 bytes, SHA-256 `3c5cbbd5aaf8f064eaa5af092141261218417da59756412b5f89ab47b294ab51`. Receipt `_releases/betas/BuffTap-1.36.0-beta14-receipt.json`.
- Install: over beta13 in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`, all 179 files byte-verified. Backup `_releases/betas/installed-before-1.36.0-beta14-20261229-194005.zip`. Install receipt `_releases/betas/BuffTap-1.36.0-beta14-installed.json`. WTF and SavedVariables untouched. GitHub issues checked: one open (17).

