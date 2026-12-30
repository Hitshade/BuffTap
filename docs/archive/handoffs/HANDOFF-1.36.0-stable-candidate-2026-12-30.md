## 1.36.0 stable candidate (Claude, 2026-12-29)

- Review: Codex `_briefs/050-1.36.0-beta23-codex-review/REPORT.md`, "Ready for version 1.36.0 and the full suite", no findings to fix.
- Same code as beta23. Only the version in five files changed, and `CHANGELOG.md` gained a Verification section.
- Full mocked Lua 5.1 release suite: 5,411 checks passed, zero failures, one unbroken run. Log `docs/reviews/1.36.0-full-suite.txt`. Addon and test source did not change during the run; only the logs the tests write themselves did.
- **Not confirmed live yet:** order of cast events around a click; a held-back sound; Keep these weapons; the four coating poisons beside an oil; the fishing swap across a fight and `/reload`.
- ZIP `_releases/BuffTap-1.36.0.zip`, 180 files, 8,908,383 bytes, SHA-256 `1d87b12379ca6b9f8a2d0bc3789f816f27cb247ebef231b53f4efa427573bd26`. Receipt `_releases/receipts/BuffTap-1.36.0-build.json`.
- CurseForge screenshots of the Situational page: `_curseforge/assets/screenshots-1.36.0/situational.png` (gallery, blurred border) and `situational-cropped.png` (window only, transparent corners, for the description if the owner wants it).
- Install: over beta23 in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`, all 180 files byte-verified. Backup `_releases/betas/installed-before-1.36.0-20261229-230628.zip`. Install receipt `_releases/receipts/BuffTap-1.36.0-installed.json`. WTF and SavedVariables untouched. GitHub issues checked: one open (17).

