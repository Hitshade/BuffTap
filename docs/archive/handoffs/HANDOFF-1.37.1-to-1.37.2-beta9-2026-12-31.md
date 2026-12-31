## 1.37.2-beta9 slider flicker and self-review (Claude, 2026-12-31)

- **Owner live feedback on beta8:** sliders flicker and the numbers jitter between two values. **Cause:** the snap to whole minutes moved the thumb while the game moved it back to the cursor, on every time slider (older than 1.37.2). The thumb now belongs to the cursor until it is released; the field width is the same for sec and min.
- **GPT ran out of use** before starting `_briefs/080-1.37.2-beta8-review/`; Antigravity is out too. Claude reviewed that scope itself. This is **not** an independent review.
- **Found and fixed in the self-review:** (1) since beta6, letting go of a key with the cursor on the reminder ran the full check during the cooldown of its own cast and could empty the reminder. Such a left release now has `type1` cleared until PostClick instead. (2) Actions on yourself that are not catalogued buffs (tracking, conjuring, weapon) could lose their animation while a known player was targeted.
- **Tests (mocked Lua 5.1, focused only):** new `test_slider_drag_1372` 3; test_cleanse 59, test_card_magic_1372 139, test_cards_1370 95, test_helpers 54, test_readiness 145, test_gcd_queue 20, test_settings_finder_1310 95, test_layout_setup_beta4 39, `test_bufftap.py` itself 95, plus the modules run with the build: all 0 failures. **Full suite not run on 1.37.2.** Not confirmed live.
- **Package:** `_releases/betas/BuffTap-1.37.2-beta9.zip`, 300 files, 17,135,512 bytes, SHA-256 `04fa5a5c468387d831696e5b3dc59d7780329faa2fbfd4e0e2baef9010a4eafc`, receipt `BuffTap-1.37.2-beta9-receipt.json`.
- **Install:** byte-verified in the Forever addon folder; backup `_releases/betas/installed-before-1.37.2-beta9-20261231-032914.zip`; receipt `BuffTap-1.37.2-beta9-installed.json`. `WTF`/SavedVariables were not touched.
- **Remaining:** owner live test, then final 1.37.2, full suite, publication approval, CurseForge reply.

## 1.37.1 publication attempt (ChatGPT/Codex, 2026-12-31)

- Owner explicitly approved GitHub and CurseForge publication of the existing 1.37.1 package, without changes or rebuild.
- Canonical status reported `main` at `9130631`, 37 dirty files, candidate 16,169,587 bytes and logged `RELEASE_FINAL 5630 PASS 0 FAIL` (prior mocked Lua 5.1 run).
- First mandated preflight check failed: exclusive creation of a unique temporary `.git` write-probe file returned Access denied; no probe file was created. Stopped immediately per owner and brief. Remaining preflight checks (including independent ZIP hash, `--check`, duplicate release and issue checks) not run.
- No staging, commit, tag, push, GitHub release, CurseForge submission, code/test change, rebuild, install or WTF/SavedVariables access. `CLAUDE.md` untouched. Restore `.git` write access before resuming.

