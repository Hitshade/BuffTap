# Archived handoff entries: 1.35.1 beta1 to superseded candidate

## 1.35.1-beta1 Hunter and reagent review fixes (Codex)

- Left-click now owns both secure feeding targets. Right-click only dismisses. A cursor left by a validated feed gets Escape guidance, with no protected cancellation call. Partial bag-slot reads keep pet food stock unknown and prevent Auto from caching a partial choice.
- Supplies tracks distinct reagents from known ranks by item ID, merges shared items and migrates prior candidate settings when the original rank is readable. Talent, trait and player spec events refresh covered warnings. Cold or unreadable book data retries on a bounded timer. GitHub query returned nine closed issues, none relevant.
- Live checks pending: successful native feed, right-click while an item cursor is active, and recovery from a refused feed. Verify reagent rows and when perk or spec changes refresh them. The full suite is still required on final source before publication.
- Focused mocked Lua 5.1 checks passed 1,368 distinct scenarios with zero failures. Log `docs/reviews/1.35.1-beta1-focused.txt`. Nine locale files and 66 TOC Lua files passed preflight.
- ZIP `_releases/betas/BuffTap-1.35.1-beta1.zip`, 169 files, 8,378,924 bytes, SHA-256 `a9fbe725f1f49860d5a7a7dad7076914f0fe1344bc5c6f39ae7361591c476c54`. Build receipt `_releases/betas/BuffTap-1.35.1-beta1-receipt.json`.
- Installed `1.35.1-beta1` over the prior local candidate in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`. Verified version and all 169 files. Backup `_releases/betas/installed-before-1.35.1-beta1-20261229-040112.zip`. Install receipt `_releases/betas/BuffTap-1.35.1-beta1-installed.json`. WTF and SavedVariables were untouched.

## 1.35.0 and 1.35.1 independent review (Codex)

- Publish after fixes. Both builds need feeding targets scoped to left-click and safe recovery from a refused feed, plus unknown stock on failed bag-slot reads. 1.35.1 also needs coverage for distinct lower-rank reagents and perk invalidation on trait/spec changes. Optix's zero-shard case is fixed in the mock.
- Both patches match source exactly. ZIPs verified. Focused mocked Lua 5.1 checks: 1,049 passed, zero failures. Locale audit passed. No live verification or release actions. Report `_briefs/028-1.35.0-1.35.1-codex-review.md`.

## 1.35.1 Superseded candidate build (Claude, 2026-12-29)

- Owner chose 1.35.1 instead of 1.36.0. Same code as 1.36.0-beta2; only the version and notes changed.
- Full mocked Lua 5.1 release suite on the superseded candidate: 5,083 checks passed, zero failures. Archived log `_releases/archive/1.35.1-superseded-candidate/1.35.1-full-suite.txt`.
- Package: `_releases/BuffTap-1.35.1.zip`, 169 files, 8,371,980 bytes, SHA-256 `808d715dec1e9323ac5e2d11d1aba5eaff06033ceca159ceeea97d902c0805e2`. Installed over 1.36.0-beta2, all files byte-verified. Backup `_releases/betas/installed-before-1.35.1-20261229-033539.zip`. Receipts: `_releases/receipts/BuffTap-1.35.1-build.json`, `_releases/receipts/BuffTap-1.35.1-installed.json`, `_releases/receipts/BuffTap-1.35.1.zip.sha256`. WTF and SavedVariables were not touched. Not committed or published.
- GitHub issues checked 2026-12-29: 16 items, none open.
- This ZIP predates the independent review fixes. Do not publish it. After owner acceptance, run the full suite and package a new stable ZIP from the corrected source. Keep the reply to **Optix** on hold until authorized.

