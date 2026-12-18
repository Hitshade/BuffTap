# BuffTap handoff archive: 1.33.1 through 1.34.0-beta5

## 1.34.0-beta5 strip position reset (2026-12-16, Claude)
- Strip already saved its dragged position (`groupCheckStripX/Y`) and reopens there; Reset position now resets the strip too (and moves a visible one). Help text updated in nine locales (audit 1,920 keys, 0 errors). New position test. Focused mocked Lua 5.1: strip, group check, convenience 922 PASS / 0 FAIL. Not checked in game.
- Package `_releases/betas/BuffTap-1.34.0-beta5.zip`: 169 files, 8,313,089 bytes, SHA-256 `1a9e9c31cc12ac37cbc0842eb45bfb5f772f046011e4ffec8d99627e58edd1b0`. Installed, 169 byte-verified files, backup `_releases/betas/installed-before-1.34.0-beta5-20261216-010820.zip`, WTF/SavedVariables not touched. Nothing committed.

## 1.34.0-beta4 blessings and grouped tooltips (2026-12-16, Claude)
- Blessings count only class-suitable kinds (Might not for Mage/Warlock/Priest, Wisdom not for Warrior/Rogue, Kings once seen); missing kinds are named in report, strip tooltip and party column ("Cora (Wisdom, Kings)" or "1 of Wisdom/Kings"). Raid table rows keep have/need for alignment.
- **Owner fact: Blessing of Light does not exist in Forever.** Removed from Group check (not expected, counted or named). The 1.33.0 research (`research/forever-aura-scope-1.33.0.md`) only showed spell-table rows; owner knowledge overrides it. Do not reintroduce Light.
- Raid strip tooltips grouped by subgroup, one line per group with class colours (at most 8 lines).
- Package `_releases/betas/BuffTap-1.34.0-beta4.zip`: 169 files, 8,312,787 bytes, SHA-256 `46d0f0b9dcbbb4af02b2c67a1b40988e169778f811391e202a9001efc622b017`. Installed, 169 byte-verified files, backup `_releases/betas/installed-before-1.34.0-beta4-20261216-010145.zip`, WTF/SavedVariables not touched. Nothing committed.
- Locales +4 keys (audit 1,920, 0 errors). Tests: blessing test rewritten, mage-Might test and raid tooltip test added. Focused mocked Lua 5.1: strip, group check, settings finder, convenience, helpers 1,247 PASS / 0 FAIL. Not checked in game.

## 1.34.0-beta3 covered line and unchecked players (2026-12-16, Claude)
- Owner asked for a clear covered line, and that out-of-range or unreadable players must never read as good to go. Full window: green "Everyone is covered." (ready icon) only with no gaps and every player checked; otherwise amber "Not checked: Name (state)" (prefixed "No gaps found, but not everyone could be checked." when no gaps). Strip: amber "Not checked" chip with names; a visible or ready-check strip stays with "No gaps found" and Report disabled instead of saying covered. Ready-check covered chat line only when all were checked. 5 new locale keys (audit 1,916 keys 0 errors).
- Tests: 4 new strip-module tests. Focused mocked Lua 5.1: strip module 109/0; group check, settings finder, convenience, helpers 0 failures. Not checked in game.
- Package `_releases/betas/BuffTap-1.34.0-beta3.zip`: 169 files, 8,311,184 bytes, SHA-256 `bcd64787ae729518d73f44bbeebd6a202a4670609825743ac53c9c93f140ad78`. Installed, 169 byte-verified files, backup `_releases/betas/installed-before-1.34.0-beta3-20261216-005534.zip`, WTF/SavedVariables not touched. Nothing committed.
- Owner approved the tooltip tidy-up and blessing refinements; built in beta4.

## 1.34.0-beta2 sample party providers (2026-12-16, Claude)
- Owner saw no class-buff coverage in the beta1 sample party. Cause: sample party picks had only a mage as provider, so only Arcane Intellect was checked (correct "only when someone can cast it" behavior). Sample party now picks a priest, rogue, mage, paladin (unreadable) and druid (`PreviewGroupCheck` in `GroupCheck.lua`). Real group checks unchanged.
- `tests/test_group_check_13216.py`: solo-refusal test pinned to a stable version, since betas open samples. Focused mocked Lua 5.1: group check, strip, settings finder, convenience, helpers 1,241 PASS / 0 FAIL.
- Version 1.34.0-beta2 in all five files; CHANGELOG/RELEASE-NOTES note the sample change.
- Package `_releases/betas/BuffTap-1.34.0-beta2.zip`: 169 files, 8,308,512 bytes, SHA-256 `15ba1a0be5397fcdbe10cc940b4bed6e7c93f5893dde36d4fef4933eb0aa4dbd`. Installed, 169 byte-verified files, backup `_releases/betas/installed-before-1.34.0-beta2-20261216-004724.zip`, WTF/SavedVariables not touched. Nothing committed.

## 1.34.0-beta1 Group check quick strip (2026-12-16, Claude)
- Owner decisions: build the quick strip from `_briefs/014`; right-click a consumable chip stops checking it; class buffs (with Blessings, Divine Spirit) and party/raid auras are always checked, only Food, Flask and Elixirs are optional; auras show only what a group has, no "No paladin aura"/"No shaman" warnings; beta-only test views in game for party and raid.
- Code: `GroupCheck.lua` (strip, auto rules, ready check, samples restored from beta12, `ReportGroupCheck(source)`, three consumable checkboxes, `GroupCheckGaps`), `BuffTap.lua` (`/bt check sample party|raid`), `Options.lua` + `SettingsFinder.lua` (switch renamed "Show missing buffs in", new help; enabling schedules the strip), nine locales (17 new keys, old card/warning keys removed; audit 1,911 keys 0 errors).
- Tests: new `tests/test_group_check_strip_1340.py` (15 tests) imported in `tests/run_release.py`; `tests/test_group_check_13216.py` updated (8 tests). Focused mocked Lua 5.1 only: strip module 105/0; group check, settings finder, convenience, helpers, helpers spacing, class helpers tab, consumables 1,634/0. Full suite not run. Not checked in the Forever client.
- Package `_releases/betas/BuffTap-1.34.0-beta1.zip`: 169 files, 8,308,293 bytes, SHA-256 `635bf872452f5c9788ee03eae72421ca9e043f5d809ad0797fb058343b9f0040` (preflight: 66 Lua compiled, 1,911 locale keys 0 errors, 10 patch notes). Installed locally, 169 byte-verified files, backup `_releases/betas/installed-before-1.34.0-beta1-20261216-003920.zip`, WTF/SavedVariables not touched. Nothing committed.
- Notes: PatchNotes entry added (1.32.8 dropped, 10 kept), CHANGELOG and RELEASE-NOTES written, Ollv3 credited. Reply to Ollv3 not drafted or posted.

## Group check quick strip proposal (2026-12-16, Claude)
- Trigger: Ollv3 asked (CurseForge comments) for Group check to close itself or not appear when everyone is covered. Cause in source: `UpdateCoverageDisplay` in `GroupCheck.lua` auto-opens the full window on any qualifying roster, gaps or not. Owner is not yet happy with the feature and asked for a better approach.
- Proposal: automatic opening shows a one-line "quick strip" only for confirmed gaps (chips with counts, hover for names and groups, Report, Details, close), settles a few seconds after roster changes, shows "Everyone covered" briefly then fades. Manual open (`/bt check`, Ctrl-click, Details) keeps the full window, never auto-closes, and shows "Everyone is covered" when empty. Ready check with no gaps prints one local chat line instead of a window.
- Mock-up: `_briefs/014-1.33.x-group-check-quick-strip-mockup.html`. No code changed. Awaiting owner decision; reply to Ollv3 not drafted or posted.

## 1.33.1 stable (2026-12-14, Claude)
- Owner confirmed the blank Conveniences fix in game with 1.33.1-beta1 and approved packaging and publishing 1.33.1. Source is beta1 with the version set to 1.33.1 in all five files, beta wording removed from RELEASE-NOTES and the full-suite result added to CHANGELOG.
- GitHub issues checked through the public API: no open issues (latest updated, #16, is closed). `gh` CLI is not installed on this machine.
- Full mocked Lua 5.1 release suite on final source: 4,839 PASS / 0 FAIL, `docs/reviews/1.33.1-full-suite.txt`.
- Stable package `_releases/BuffTap-1.33.1.zip`: 169 files, 8,298,730 bytes, SHA-256 `9627bce7797f00cc9d58616f1bd53e579448ecda43d9279b81db5a835481f5ff` (preflight: 66 Lua compiled, 1,899 locale keys 0 errors, 10 patch notes). Installed locally, 169 byte-verified files, backup `_releases/betas/installed-before-1.33.1-20261214-234637.zip`, WTF/SavedVariables not touched.
- Release commit `a482dc2f915407ea5fa029c386586a9ca7a520df` (author Hitshade noreply) and tag `v1.33.1` pushed to `main`. Owner's local `CLAUDE.md` edit left uncommitted.
- GitHub release 482692025 (Latest), asset 883330665; downloaded asset SHA-256 matches. Receipt `_releases/receipts/BuffTap-1.33.1-github.json`.
- CurseForge file 10319612 submitted as Release for 1.60.1, automatic publication, Embedded LibDBIcon-1.0, Markdown changelog from RELEASE-NOTES.md. Dashboard status: Processing File. CDN download matches the package SHA-256. Receipt `_releases/receipts/BuffTap-1.33.1-curseforge.json`.

