## 1.37.2 stable release (Codex)

- Pushed main and annotated tag v1.37.2 at 4373a9061b21eed30c5c28549dd69d6c0fb68f14. GitHub release 505536747 asset 978826949 downloaded and verified against the ZIP. Receipt _releases/receipts/BuffTap-1.37.2-github.json.
- CurseForge 1710644 file 10774417 submitted as Release for 1.60.1, automatic publication, last seen Processing. Receipt _releases/receipts/BuffTap-1.37.2-curseforge.json. Posted and verified the reply to rarecandytattoo about Never cleanse and cleaning up older entries.
- Installed from existing ZIP, verified all 297 files and 1.37.2 TOC. Reused _releases/betas/BuffTap-1.37.2-beta10.zip for recovery. WTF and SavedVariables untouched. Receipt _releases/receipts/BuffTap-1.37.2-installed.json.

- Initial regression reproduced on f87d1f7 + changes. Initial failed log in `_releases/archive/1.37.2-before-beta10/1.37.2-rank-failure.txt`. No open GitHub issues. #17, #16, #15, #13 and #9 reviewed with comments, unrelated.
- Fixed GroupCheck.lua to remember valid party rank comparisons even when the final low-rank column disappears. Test both upgrade and loss in tests/test_ranked_buffs_1345.py. Beta10 tested by owner, subsequent correction verified under mocked Lua 5.1. Focused 60 pass / 0 fail (console). Full rerun 5,801 pass / 0 fail (`docs/reviews/1.37.2-full-suite.txt`).

- Stable `_releases/BuffTap-1.37.2.zip`, 297 files, 17,142,848 bytes, SHA-256 047202a2a1cdba1b2fb9fcee43fc856c95c38ed7c185ee65032fd75b2d3b221c. Receipt `_releases/receipts/BuffTap-1.37.2-build.json`. 80 Lua modules compiled. Nine locale files passed. Earlier unshipped candidate archived.

## 1.37.2-beta10 local test (Codex)

- Post-install cleanup at owner request removed only ModernSquareGlowStrong.tga, FxIconMask.tga and FxInset.tga. All three matched the existing pre-install backup. Installed tree now matches the beta10 ZIP byte for byte (297 files, no extras). No new backup or reinstall.

- Built `_releases/betas/BuffTap-1.37.2-beta10.zip`, 297 files, 17,142,670 bytes, SHA-256 1f43c837469ee73f2273c5bd472d50d5234b25826ec4747d0bf0ca6b0e04384b. Receipt `_releases/betas/BuffTap-1.37.2-beta10-receipt.json`. Compiled 80 Lua files and audited 9 locales x 2,355 keys, zero errors.
- Installed 1.37.2-beta10 to `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`. TOC confirmed and 297 files byte-verified. Backup `_releases/betas/installed-before-1.37.2-beta10-20261231-044245.zip`. Receipt `_releases/betas/BuffTap-1.37.2-beta10-installed.json`. WTF/SavedVariables untouched.

- f87d1f7 + working tree. Extended review of 80 Lua files, findings in chat. GitHub issue check: none open. Closed #17, #16, #15 and #13 and replies reviewed, unrelated to this pass.
- Corrected held clicks and replacements (main, queue, Nearby, consumables, Situational, manual thanks), exact gear copies, long lists, rule deletion, setup and picker state, Cards coordinates and preview, Group check, minimap menu, raid PvP safety and localized help. Updated tests and all three release texts.
- Owner saw a Nearby cast animate and play sound in beta9. Check-up showed Fortitude, friendly Target on, last sound reminder. No proof which individual cast rang. Keep shared priority. Ignore the macro’s temporary recipient, exclude Nearby from card credit, quiet target retries and avoid replaying unchanged reminders. Added last sound scope. Test in game with friendly target enabled, main key, Nearby key and rows, then normal manual selection.
- Queue reuses complete aura reads only within a single collection. Extra mocked checks 14 pass / 0 fail, including 360 randomized 40-player comparisons and 2,000 mouse sequences. About 4,300 vs 21,656 GetAuras calls per 100 simulated cycles including cache hits, similar median time. Logs under `_briefs/082-1.37.2-full-gpt-review/gpt/` (beta10-extra.py, beta10-extra.txt). No live performance claim.
- Mocked Lua 5.1 focused 2,559 PASS / 0 FAIL (`_briefs/082-1.37.2-full-gpt-review/gpt/beta10-focused.txt`). Earlier release suite does not cover this beta. Full suite, live test and owner approval required before promotion.

## 1.37.2 local install and sound triage (Codex, 2026-12-31)

- Installed the existing revised ZIP above on f87d1f7 + changes. 297 files byte-verified, TOC 1.37.2. Backup `_releases/betas/installed-before-1.37.2-20261231-041650.zip`, receipt `_releases/receipts/BuffTap-1.37.2-installed.json`. WTF/SavedVariables untouched. Receipt published flag denotes stable only. No upload.
- Owner beta9 check-up recorded a cleanse sound without source unit. Six mocked solo Priest checks passed (082 review gpt/nearby_sound.py). Nearby alone, main key and row quiet. Same recipient selected manually or after five seconds can ring as Target. Target off silent. Live cause unresolved. Consider recording alert scope and timing without names.

## 1.37.2 independent review and corrections (Codex, 2026-12-31)

- Reviewed f87d1f7 + uncommitted tree matching the original ce55b785... ZIP. Report and probes in `_briefs/082-1.37.2-full-gpt-review/gpt/` (REPORT.md). Automated coverage of 80 TOC files, manual reading partial. Open GitHub issues none, recent #17/#16/#15/#13 and replies reviewed.
- GPT-68 through GPT-74 addressed. Held mouse clicks cancel on a replacement main action, off-frame lost releases no longer count twice, Cards follow the original recipient and delayed spell, empty imports rejected, large blacklists round-trip and hidden controls tested. Three release texts updated.
- Mocked Lua 5.1 tests/run_release.py 5,751 PASS, 0 FAIL (docs/reviews/1.37.2-full-suite.txt). Pre-fix focus 2,053 + 831 pass in overlapping batches, 95 core, 1,599 additional passes plus 3 fixture diversity failures resolved by raid.py. Post-fix fast.py 10/10, probe.py 7/7, controls.py 8/8 and gear.py 1/1 in the review folder. Locale audit 9 x 2,355 keys, 0 errors. Mocked only. No live confirmation after beta9. In game check holding a cleanse through a reminder change, ordinary mouse and key use, card animations while spamming, roster changes and slider drags.
- Rebuilt _releases/BuffTap-1.37.2.zip, 17,138,876 bytes, 297 files checked byte-for-byte, 80 Lua files compiled. SHA-256 7e83ebf6d7387988f01b57077cc2789941cc33ea63339c1ef03ad30c58ecaa91. Receipt _releases/receipts/BuffTap-1.37.2-build.json. No reinstall. Original ZIP and receipts preserved as original-* beside report.
- Publication, commit, tag, push and rarecandytattoo reply wait for owner approval. Keep CLAUDE.md out and include untracked assets, tools and tests when staging.

## 1.37.2 final build and full GPT review (Claude, 2026-12-31)

- **Owner:** "Fix everything", then a full top-to-bottom GPT review (GPT is available again on a Pro plan). **Publishing waits for that report and the owner's OK.**
- **Fixed from `_briefs/081-1.37.2-full-review/REPORT.md`:** E1 a drag drops a number typed without Enter. E2 `/bt status`, usage, language and help replies are translated (16 new keys, 9 files); technical lines are now only in `/bt debug`, in English. E3 the help line (`B.SlashHelp`) names every command. E4 CHANGELOG wording, Cards in README. O1/O2 `queueSettled`, `queueRecipients`, one setup lookup per refresh, one class list per Nearby redraw. O4 three unused pictures removed; `UIRing5/6/8/10` are used and stay. O5 unused code removed. O6 guards added.
- **Not done:** O3. Pictures cannot shrink without changing the look (about 0.1 MB possible), so the art is unchanged.
- **Changed old test:** `test_performance_cleanup_13211` now checks that the class list was released before the Nearby redraw, because that redraw has its own pass.
- **GitHub issues:** checked again, none open.
- **Tests (mocked Lua 5.1):** official `tests/run_release.py` on this source: **5,742 PASS, 0 FAIL**, log `docs/reviews/1.37.2-full-suite.txt`. New `test_final_review_1372`, 19 tests. Locale audit PASS, 2,355 keys. Nothing after beta9 is confirmed live.
- **Cost (mocked):** searching the next cards in a 24-player raid takes about 55% fewer Lua instructions (632,000 to 286,000). In a small group a cast with Cards barely changes (4.1 to 3.95 ms). Live frame rate not measured.
- **Package:** `_releases/BuffTap-1.37.2.zip`, 297 files, 17,137,759 bytes, SHA-256 `ce55b7856c15eb48dbb77e57c85770268ae960e349c9ab7852f27882efa495c6`, receipt `_releases/receipts/BuffTap-1.37.2-build.json`.
- **Install:** 297 files byte-verified in the Forever addon folder; backup `_releases/betas/installed-before-1.37.2-20261231-035558.zip`; receipt `_releases/receipts/BuffTap-1.37.2-installed.json`. `WTF`/SavedVariables were not touched.
- **Review prompt:** `_briefs/082-1.37.2-full-gpt-review/GPT-PROMPT.md`. It also hands primary development to GPT. `_briefs/080` never ran and is replaced by it.
- **Remaining (GPT):** report, fixes, a new full suite and package if anything changes, owner OK, publish on GitHub and CurseForge, then the CurseForge reply (`_curseforge/reply-draft-rarecandytattoo.md`).

## 1.37.2-beta9 full review (Claude, 2026-12-31)

- **Owner live feedback on beta9:** "looks fine in game".
- **Inspected:** commit `f87d1f7` plus the uncommitted 1.37.2 source. Read-only; no code or test changed. Report: `_briefs/081-1.37.2-full-review/REPORT.md`.
- **Open errors:** E1 a half-typed slider value survives a drag; E2 some chat replies are English in every language; E3 the `/bt` help line leaves out commands; E4 beta wording in CHANGELOG and no Cards in README.
- **Open opportunities:** O1 work per cast with Cards; O2 repeated settings lookups; O3 download size; O4 seven unnamed pictures; O5 unused code; O6 two guards.
- **Evidence (mocked Lua 5.1 only):** the suite in 8 parallel keep-going parts, 0 failures. **Not** the official release run.
- **Remaining:** owner decision, one fix pass, final 1.37.2, one clean `tests/run_release.py`, package, owner OK, publish, CurseForge reply.
