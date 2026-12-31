# Rolled from docs/HANDOFF.md on 2026-12-31

## 1.37.0-beta10 final-review fixes, popup rule (Claude, 2026-12-30)

- **Both beta9 reviews compared** (`_briefs/068-1.37.0-beta9-final-review/`): both say ready for the full release suite. Antigravity no findings. GPT three Low items, all fixed.
- **Fixed:** GPT-31 a refused import, the same style or the same frame no longer closes the color picker. GPT-32 the hover outline on a chosen Minimal background is solid enough to keep 3:1 after blending. GPT-23 rest: cleanup is protected twice, so the first error is always the one reported.
- **Antigravity's two failing probes were rechecked:** both are probe mistakes. A new profile does start with default settings (its report says otherwise); the probe expected a click during that profile's default animation.
- **Owner rule added to `AGENTS.md`:** the new-feature popup is only for new version releases with a genuinely new feature.
- **Tests:** 9,618 focused passes, 0 failures, 53 module runs on the final source, mocked Lua 5.1 (shared base tests are counted in each run). Log `docs/reviews/1.37.0-beta10-focused.txt`. Each fix was removed in a scratch copy and a test failed. Locale audit passed at 2,330 keys. Full suite NOT run yet. Nothing in beta10 has been seen in the game.
- **GitHub issues:** GPT found none open the same day.
- **Package:** `_releases/betas/BuffTap-1.37.0-beta10.zip`, 258 files, 16,289,606 bytes, SHA-256 `a52a7b9ff3b14bde9fc5272c12341aa0c2deb072ce340ed4094d0f9aa8b93935`. Receipt `_releases/betas/BuffTap-1.37.0-beta10-receipt.json`.
- **Install:** 258 byte-verified files to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`. Backup `_releases/betas/installed-before-1.37.0-beta10-20261230-220724.zip`, receipt `_releases/betas/BuffTap-1.37.0-beta10-installed.json`. WTF and SavedVariables untouched.

## 1.37.0-beta9 fourth-review fixes, visible Minimal colors (Claude, 2026-12-30)

- **Both beta8 reviews compared** (`_briefs/067-1.37.0-beta8-fourth-review/`): GPT "ready for the full release suite", no blockers, GPT-28 to 30 (Medium) plus rests of GPT-23 and GPT-26. Antigravity F6 (High) and F7 (Low). No overlap, all confirmed, all fixed.
- **Fixed:** F6 existing small cards kept sliding while `restless`, so clicks stayed off (`slide` now needs `not still`). F7 picker values clamped. GPT-28 the color picker is one transaction (`cardColorPick`), ended by `EndCardColor` on profile, reset, import, style and frame changes; Cancel in combat restores the saved color. GPT-29 small-only weapon cards show the hand. GPT-30 `readable`/`onCard` check text, count, line, bar and highlight against the background by relative luminance; the +N label is checked against its black outline. GPT-23 a card counts as Minimal only when its panel exists, `purge` survives a card it cannot clean. GPT-26 handle is resized and re-anchored after a drag.
- **Owner feedback:** the background color was barely visible because the picker opened at the panel's 5% brightness. It now opens on a clear blue and applies it at once.
- **Tests:** 9,616 focused passes, 0 failures, 53 module runs on the final source, mocked Lua 5.1 (shared base tests are counted in each run). Log `docs/reviews/1.37.0-beta9-focused.txt`. Each fix was removed in a scratch copy and a test failed. The early state reset in `purge` is a second safety net without its own failing test. Locale audit passed at 2,330 keys. Full suite NOT run (beta). Nothing in beta9 has been seen in the game.
- **GitHub issues:** GPT found none open the same day.
- **Next review round:** `_briefs/068-1.37.0-beta9-final-review/` has both prompts, shared facts and `beta8-to-beta9.diff`. Meant to be the last one.
- **Package:** `_releases/betas/BuffTap-1.37.0-beta9.zip`, 258 files, 16,289,418 bytes, SHA-256 `6c3a37d4097cf9cf1b797611adfc033f075ef0f492e8ac0296480926a41d7110`. Receipt `_releases/betas/BuffTap-1.37.0-beta9-receipt.json`.
- **Install:** 258 byte-verified files to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`. Backup `_releases/betas/installed-before-1.37.0-beta9-20261230-213801.zip`, receipt `_releases/betas/BuffTap-1.37.0-beta9-installed.json`. WTF and SavedVariables untouched.

## 1.36.1 publication (Codex)

- Preflight passed for stable 1.36.1 with 75 Lua files compiled, 181 package files and the locale audit clean. The prepared ZIP passed its SHA-256 and CRC checks and all 181 package files matched the checkout. Reused the existing final-suite result of 5,516 passed and zero failed under mocked Lua 5.1, in `docs/reviews/1.36.1-full-suite.txt`. Rechecked GitHub issues and found none open. The ZIP was published as prepared.
- Pushed release commit `17809c1af99502085f944ce3867e697bbdbc90a9` and tag `v1.36.1`, with the instructed public no-reply identity. The unrelated `CLAUDE.md` edit stayed outside the commit.
- Published [GitHub release 504446406](https://github.com/Hitshade/BuffTap/releases/tag/v1.36.1) with asset `973771106`. Downloaded the public asset and verified its digest. Receipt `_releases/receipts/BuffTap-1.36.1-github.json`.
- Submitted [CurseForge file 10748189](https://www.curseforge.com/wow/addons/bufftap/files/10748189) as a Release for Forever 1.60.1. Automatic publication and Embedded LibDBIcon-1.0 were retained. Dashboard showed **Processing**, then **Under Review**. Receipt `_releases/receipts/BuffTap-1.36.1-curseforge.json`.
- Verified the complete prior description against `0d32b74` under Markdown normalization. Updated the two prepared paragraphs and verified the complete saved text against `docs/CURSEFORGE-DESCRIPTION.md` after reload. The public description showed both changes and the existing Situational screenshot.
- Replied as Hitshade to **drewwww7460** in their existing [CurseForge thread](https://www.curseforge.com/wow/addons/bufftap/comments). Their latest message described their Spirit priority workaround, and the approved reply explained the new independent choices. Verified the posted reply in the same thread. The owner authorized posting before the download became available.

