# Rolled over from docs/HANDOFF.md on 2026-12-31

## 1.37.2-beta8 override sliders and Nearby order (Claude, 2026-12-31)

- **Owner live feedback on beta7:** the arrows did not change the Nearby window; the Override sliders are hard to set; switching Override off lost its time.
- **Nearby** now uses `TargetOrder` as well (`NearbyActions`, `NearbyGroupActions` except for Paladins, and blessing choice without class-aware blessings).
- **Sliders:** the track had about 35 px of travel for 30 minutes. The repeated Override label per row moved to the column heading, so the track is about twice as long, and it keeps its place while dragging.
- **Override time** is kept in `targetBuffSecondsOff` and returns when switched on again.
- **Tests (mocked Lua 5.1, focused only):** `test_target_order_1372` 7 own tests; test_nearby 152, test_nearby_blessing_memory_1312 191, test_nearby_retry_1315 166, test_smartshift_nearby 160, test_target_classes 159, test_requests_target_1323 170, test_ordered_blessings 622, test_settings_finder_1310 95, test_layout_audit 31, test_profiles 907, test_translation_gaps 207, test_branding 689, `test_bufftap.py` itself 95 and 8 more, all 0 failures. Locale audit PASS, 2,339 keys. **Full suite not run on 1.37.2.** Not confirmed live.
- **Package:** `_releases/betas/BuffTap-1.37.2-beta8.zip`, 300 files, 17,134,873 bytes, SHA-256 `bbbea846ddb8b119dbe42ab37b9b318a72bfefd13a7d81307b21501d124af0a3`, receipt `BuffTap-1.37.2-beta8-receipt.json`.
- **Install:** 300 files byte-verified in the Forever addon folder; backup `_releases/betas/installed-before-1.37.2-beta8-20261231-032232.zip`; receipt `BuffTap-1.37.2-beta8-installed.json`. `WTF`/SavedVariables were not touched.

## 1.37.2-beta7 target buff order (Claude, 2026-12-31)

- **Owner request:** priority arrows on the Target page, like My buffs (for example Spirit before Fortitude). Added `targetPriorities`, `TargetOrder`, `MoveTargetPriority` and the arrows and rank on each row. My buffs keeps its own order; empty means the My buffs order. The refresh slider on these rows is slightly shorter to make room. Not checked live.
- **Owner:** GPT does not need to review this part.
- **Tests (mocked Lua 5.1, focused only):** new `test_target_order_1372` 4; test_settings_finder_1310 95, test_options_smoke_1310 12, test_layout_audit 31, test_target_classes 159, test_requests_target_1323 170, test_nearby 152, test_profiles 907, test_ordered_blessings 622, test_upgrade_1360 6, test_buff_queue 370, test_cards_1370 95, test_card_magic_1372 139, test_cleanse 58, `test_bufftap.py` itself 95 and 8 more, all 0 failures. Locale audit PASS, 2,339 keys. **Full suite not run on 1.37.2.** Not checked live.
- **Package:** `_releases/betas/BuffTap-1.37.2-beta7.zip`, 300 files, 17,134,361 bytes, SHA-256 `72ccc59acc4cf91f7af35fcf278c7f7786d21825d5ce0ec91c4148ca09401c65`, receipt `BuffTap-1.37.2-beta7-receipt.json`.
- **Install:** 300 files byte-verified in the Forever addon folder; backup `_releases/betas/installed-before-1.37.2-beta7-20261231-031840.zip`; receipt `BuffTap-1.37.2-beta7-installed.json`. `WTF`/SavedVariables were not touched.
- **Review prompt:** `_briefs/080-1.37.2-beta8-review/` (GPT only, covers the beta6 fixes). Do not edit code while it runs, and wait for the owner to say it is done.

## 1.37.1-beta2 review fixes (Claude, 2026-12-31)

- **Both beta1 reviews compared** (`_briefs/069-1.37.1-beta1-small-card-style/`). GPT: ready, two Medium and one Low. Antigravity: one Low, the same font label. Neither found a click, combat or settings-loss problem. GPT compared `same` with the released 1.37.0 source and found it identical.
- **Fixed:** GPT-34 choosing Minimal for the large card no longer removes the outline from painted small cards; it changes only when both sizes become Minimal. GPT-35 the matched border is contrast-checked after blending (3:1 or better) and the hover border goes further. GPT-36 / F8 the default font is named for the cards on screen, **Style default** when they differ.
- **Tests strengthened** where GPT showed they could pass without the feature: click areas, the rise animation, reset look. Three new regression tests.
- **Tests (mocked Lua 5.1, focused only):** 16 modules, 0 failures, plus the locale audit at 2,333 keys. No full suite and no live test.
- **Package:** `_releases/betas/BuffTap-1.37.1-beta2.zip`, 258 files, 16,293,329 bytes, SHA-256 `9c50fd6d1e928d145698c8c17a661f8acf5091f08a0530fad9f6520f4c46cd20`.
- **Install:** 258 byte-verified files to the Forever AddOns folder. Backup `_releases/betas/installed-before-1.37.1-beta2-20261231-001500.zip`, receipt beside it. WTF and SavedVariables untouched.
- **Remaining:** owner live test, full suite, publication approval.

## 1.37.1-beta1 separate small card style (Claude, 2026-12-30)

- **Added:** `cardRowFrame` (default `same`), `cardRowColor`, `B.CardTints`, `CardTint`, `CardAccent`, `CardColorKey`. `CardFrame`, `CardIsMinimal` and every drawing helper in `Cards.lua` take the card size. Cards page: Style under Small cards, Line up and Place on one line, Painted backgrounds moved to Behavior.
- **Rules:** `AGENTS.md` now says later patches keep the current popup unchanged, and minor versions are for major features (uncommitted).
- **GitHub issues:** none open, checked through the public API.
- **Tests (mocked Lua 5.1, focused only):** 17 modules, 0 failures, including new `tests/test_card_rows_1371.py`. Locale audit passed at 2,332 keys. No full suite and no live test. Colors were checked in an offline picture only.
- **Package:** `_releases/betas/BuffTap-1.37.1-beta1.zip`, 258 files, 16,292,739 bytes, SHA-256 `a9605536d1fa3b14636d2684dae15adf861a896293e0b8943b36f94a8589972c`.
- **Install:** 258 byte-verified files to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`. Backup `_releases/betas/installed-before-1.37.1-beta1-20261230-235547.zip`, receipt beside it. WTF and SavedVariables untouched.
- **Review prompts:** `_briefs/069-1.37.1-beta1-small-card-style/`. New GPT findings start at GPT-34, Antigravity at F8.
- **Remaining:** owner live test, two reviews, full suite, publication approval.

## 1.37.0 publication (started by ChatGPT/Codex, completed by Claude, 2026-12-30)

- Owner explicitly approved publication. Reused the unbroken mocked Lua 5.1 full suite: 5,617 PASS / 0 FAIL, `docs/reviews/1.37.0-full-suite.txt`. Preflight independently passed 79 compiled Lua files, 2,330 locale keys, zero errors, 10 in-game patch notes. Verified all 258 ZIP files against the build manifest and current checkout, SHA-256 and CRC; 16,289,553 bytes, `9f139cd19601b9f59f295c90981c6a72eafa0569f6cb51f56a3389bc8381b144`. No rebuild or reinstall. No final-build live test independently performed.
- GitHub issues rechecked: zero open; #17 (rowdy82), #15/#16 (mexyn), previously shipped and answered; relevant comments reread. No new issue in scope. Three release notes checked for 1.37.0 and final-suite evidence.
- Publication blocked at `git add`: `.git/index.lock` permission denied by read-only `.git` sandbox. No index changes, commit, push, tag, GitHub release or CurseForge submission made. Do not publish ZIP before its matching source commit/tag. Leave unrelated `CLAUDE.md` out. Owner approval already recorded; resume after access restored.
- **Claude continued:** committed as `294b282` with the public no-reply identity, `CLAUDE.md` left out, all 258 ZIP files matched against the commit, `main` and annotated tag `v1.37.0` pushed and read back.
- **GitHub:** [release 504887814](https://github.com/Hitshade/BuffTap/releases/tag/v1.37.0), asset `975832355`, 16,289,553 bytes. GitHub's own SHA-256 digest for the asset matches the package. Not downloaded separately. Receipt `_releases/receipts/BuffTap-1.37.0-github.json`.
- **CurseForge:** [file 10758837](https://www.curseforge.com/wow/addons/bufftap/files/10758837), Release, Forever 1.60.1, automatic publication, Embedded LibDBIcon-1.0. Saved changelog read back. Last observed status **Approved**. File 1.36.1 (`10748189`) is now **Approved**. Receipt `_releases/receipts/BuffTap-1.37.0-curseforge.json`.
- The owner attached both ZIPs because the browser tool stops at 10 MB. Expect the same for later releases.
- **Description:** at the owner's request, replaced the main screenshot and its caption with one showing icons and Cards. Saved text read back (only those two lines differ) and the image checked on the public page. `docs/CURSEFORGE-DESCRIPTION.md` has the same two lines. Sources and scripts: `_curseforge/assets/screenshots-1.37.0/`.
- **Gallery:** at the owner's request, the old "BuffTap in game" picture (2368/453) was deleted and replaced by the full-size new one, [2560/852](https://media.forgecdn.net/attachments/2560/852/01-in-game-1-37-0-png.png), starred and in the same second place. Checked on the public gallery.
- **Description image upload:** place the cursor in the text with nothing selected, press Insert image, then Upload image. Width must be under 850 px.
- No user reply or issue change was made.

## 1.37.0 stable candidate (Claude, 2026-12-30)

- **Source:** beta10 with only the version changed. After the suite, only the Verification text in `CHANGELOG.md` was edited; no Lua, TOC or test file changed (checked by hash).
- **Tests:** full release suite 5,617 PASS, 0 FAIL in one unbroken run on the final source, mocked Lua 5.1. Log `docs/reviews/1.37.0-full-suite.txt`. Locale audit passed at 2,330 keys.
- **GitHub issues:** read through the public API. None open, nothing new since the 1.36.1 review. #17 (rowdy82) and #15/#16 (mexyn) were already shipped and answered.
- **Live evidence:** the owner tried Cards in several betas. beta10 and this build have no confirmed live test.
- **Package:** `_releases/BuffTap-1.37.0.zip`, 258 files, 16,289,553 bytes, SHA-256 `9f139cd19601b9f59f295c90981c6a72eafa0569f6cb51f56a3389bc8381b144`. Receipt `_releases/receipts/BuffTap-1.37.0-build.json`.
- **Install:** 258 byte-verified files to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`. Backup `_releases/betas/installed-before-1.37.0-20261230-221455.zip`, receipt `_releases/receipts/BuffTap-1.37.0-installed.json`. WTF and SavedVariables untouched.
- **Not done, needs the owner's approval:** commit, push, tag, GitHub release, CurseForge upload, and a Cards section and screenshots for the CurseForge description. New files need `git add` (Cards Lua files, `Media/Cards/`, `tests/test_cards_1370.py`, `tools/build_card_assets.py`, archives; `docs/reviews/1.37.0-full-suite.txt` with `-f`). Leave the unrelated `CLAUDE.md` edit out.


## 1.37.1 stable candidate (Claude, 2026-12-31)

- **Source:** beta2 plus the final version number and new card art for Paladin (hooded helm), Shaman (horned totem) and BuffTap (curved gold and crystals), with their measured layouts and new Shaman match colors in `CardData.lua`. After the suite, only the Verification text in `CHANGELOG.md` was edited; no Lua, TOC or test file changed (checked by hash).
- **Tests:** full release suite 5,630 PASS, 0 FAIL in one unbroken run on the final source, mocked Lua 5.1. Log `docs/reviews/1.37.1-full-suite.txt`. Locale audit passed at 2,333 keys.
- **GitHub issues:** none open, nothing new since the 1.37.0 review.
- **Live evidence:** no confirmed live test of the separate small card style.
- **Package:** `_releases/BuffTap-1.37.1.zip`, 258 files, 16,169,587 bytes, SHA-256 `4bfa55fe740404f35b1e0b87b30f5018b3ed6998d739882939dea6974ce03d90`. Receipts in `_releases/receipts/`.
- **Install:** 258 byte-verified files to the Forever AddOns folder. Backup `_releases/betas/installed-before-1.37.1-20261231-005817.zip`. WTF and SavedVariables untouched.
- **Not done:** commit, push, tag, GitHub release, CurseForge upload. New file to add: `tests/test_card_rows_1371.py`; `docs/reviews/1.37.1-full-suite.txt` needs `git add -f`. Leave `CLAUDE.md` out.


## 1.37.2-beta2 every cast plays (Claude, 2026-12-31)

- **Owner, live in the Forever client, beta1:** the animations work and look good, but with fast casting some casts had none.
- **Reproduced in the mocked client, three causes:** the limit for busy lists switched the exit off (1 of 20 casts played with five list changes per cast); a cast reported after the buff landed found no card (0 of 20); a list change during the animation made the next card unclickable until the rows settled. Which of them the owner hit is not known.
- **Fixed in `Cards.lua`:** `wasCast`, `replay` and `confirmed` match a report to its card in either order; the limit now only covers card moves; `live.magic` keeps the next card clickable. `CardMagic.lua` is unchanged. After the fix 20 of 20 casts play in all nine replayed situations.
- **Tests (mocked Lua 5.1, focused only):** `test_card_magic_1372` 114, `test_cards_1370` 95, `test_card_rows_1371` 108, `test_readiness` 145, `test_situations` 102, `test_branding` 689, `test_profiles` 907, all with 0 failures on the final source (modules share cases). Locale audit passed at 2,333 keys. No full suite.
- **Package:** `_releases/betas/BuffTap-1.37.2-beta2.zip`, 300 files, 17,121,537 bytes, SHA-256 `4b64a709b5106cc02424aae73e77ce608dad6b1dad1fcf1be161dddf89a89bbd`.
- **Install:** 300 byte-verified files to the Forever AddOns folder. Backup `_releases/betas/installed-before-1.37.2-beta2-20261231-015529.zip`, receipt beside it. WTF and SavedVariables untouched.
- **Owner, live in the Forever client, beta2:** every cast plays when spamming. No other live checks reported.
- **Agreed for beta3, start only after Antigravity reports (owner):** a cleanse right-click casts instead of adding to Never cleanse; in combat both buttons cast when there is one spell, with two a wrong click gets a message (error event unverified live). Shift + right-click adds, with a chat line. List: "Added by you", debuff description, "Remove all of mine". From rarecandytattoo's CurseForge comment; reply drafted, not posted.
- **Remaining:** the two reviews in `_briefs/076-1.37.2-beta2-cast-animation/`, full suite on the final source, publication approval.

## 1.37.2-beta1 cast animation (Claude, 2026-12-31)

- **Approved by the owner** from the browser preview (`_briefs/075-cast-animation/preview.html`): Vortex, Wildfire and Comet, shuffled, full strength.
- **Code:** new `CardMagic.lua` (drawing only) and `dissolve` in `Cards.lua`. Plays on a confirmed cast of the large card with Animation **Full**. **Fades only**, **Off** and Reduce motion are unchanged. The next large card is clickable at once; small cards still wait for their move. Uses at most three masks per texture. On a drawing error it falls back to the plain fade for the session (`B.cardMagicError`).
- **Textures:** 41 from `tools/build_card_magic.py`. The hard left edge of the trail that the owner spotted in the mockup is fixed in code and mockup.
- **Checked:** frames of the real Lua code were rendered offline for the Shaman style. Up to about 200 pictures per frame; about 0.1 ms calculation per frame with mocked textures. Real drawing cost in the client is unknown.
- **Tests (mocked Lua 5.1, focused only):** `test_card_magic_1372` 109, `test_cards_1370` 95, `test_card_rows_1371` 108, `test_readiness` 145, `test_situations` 102, `test_combat_expiry` 13, `test_polish_1330` 33, `test_branding` 689, `test_profiles` 907, `test_shields_inspector` 1,155, all with 0 failures (modules share cases, so do not add them up). `test_translation_gaps` ran as well. Locale audit passed at 2,333 keys. No full suite.
- **Package:** `_releases/betas/BuffTap-1.37.2-beta1.zip`, 300 files, 17,120,870 bytes, SHA-256 `b5ae2c8867b12154bdffc57ef45639aa2436b7ac119a14a808ecf9adff16b72e`.
- **Install:** 300 byte-verified files to the Forever AddOns folder. Backup `_releases/betas/installed-before-1.37.2-beta1-20261231-014428.zip`, receipt beside it. WTF and SavedVariables untouched.
- **Remaining:** owner live test after a **full game restart** (new textures), full suite on the final source, publication approval. A leftover draft GitHub release for `v1.37.1` may exist.


## 1.37.2-beta3 review fixes and cleanse clicks (Claude, 2026-12-31)

- **Reviews of beta2:** GPT (`_briefs/076-1.37.2-beta2-cast-animation/gpt/REPORT.md`, GPT-37 to GPT-44, verdict not ready) and Antigravity (7 findings). Antigravity followed the GPT prompt and wrote into the GPT folder, where GPT later replaced it; the text is recovered in `antigravity/REPORT-recovered.md`, and its IDs overlap with GPT's. All findings of both are handled in code, tests or notes.
- **Animation:** a cast is tied to the clicked card by cast ID (`started`, `credit`, `confirmed`), so a failed or foreign cast of the same spell cannot play for another player. The next card takes the mouse after 0.18 s, once it is readable; the key never waits. Only one copy of a late card. `live.magic` is cleared. Protected clean-up. Failed masks are tried once per session. A confirmed new cast ends the running animation.
- **Cost:** owner measured about 180 to 160 fps while spamming on beta2. Texture calls per frame in the mocked client went from 890-1,019 to 403-466. Real fps on beta3 not measured.
- **Cleanse (owner request):** both mouse buttons cast the reminder's cleanse; Shift + right-click adds to Never cleanse with a chat line; combat buttons with one cleanse use both buttons; with two, a hint after "nothing to dispel" (event in combat **unverified live**). Never cleanse window: "Added by you", spell tooltip, "Remove all of mine". New account-wide table `cleanseNeverIDs`; existing entries untouched.
- **CurseForge:** reply to rarecandytattoo is drafted in `_curseforge/reply-draft-rarecandytattoo.md`. Post it when 1.37.2 is published (owner).
- **Tests (mocked Lua 5.1, focused only):** `test_card_magic_1372` 125, `test_card_rows_1371` 108, `test_cards_1370` 95, `test_cleanse` 30, `test_combat_grid` 59, `test_combat_cleanse` 25, `test_review_1301` 75, `test_maintenance_1248` 82, `test_translation_gaps` 207, `test_readiness` 145, `test_situations` 102, `test_branding` 689, `test_profiles` 907, `test_shields_inspector` 1,155, `test_polish_1330` 33, `test_combat_expiry` 13, `test_nearby` 152, `test_hardening_fixes_13211` 8, `test_review_fixes_13213` 90, all with 0 failures (modules share cases). Locale audit passed at 2,338 keys. No full suite.
- **GitHub issues:** none open (public API, 2026-12-31).
- **Package:** `_releases/betas/BuffTap-1.37.2-beta3.zip`, 300 files, 17,128,481 bytes, SHA-256 `ca7c34f0843e2ce9c98222150c2b63a21a0dfd6e26e5fdea26ace5b5f7961d36`. Receipt beside it.
- **Install:** 300 byte-verified files to the Forever AddOns folder. Backup `_releases/betas/installed-before-1.37.2-beta3-20261231-021451.zip`, receipt `BuffTap-1.37.2-beta3-installed.json`. WTF and SavedVariables untouched.
- **Remaining:** owner live test, reviews in `_briefs/077-1.37.2-beta3-review/`, full suite on the final source, publication approval.


## 1.37.2-beta5 review fixes and selectable reports (Claude, 2026-12-31)

- **Reviews of beta4** (`_briefs/078-1.37.2-beta4-review/`): GPT not ready, GPT-54 to GPT-61 (one blocker); Antigravity F13, the same defect as the blocker. All are handled in code and tests.
- **Blocker GPT-54/F13, plus GPT-55:** beta4 skipped the check on a mouse press, so a key pressed while the mouse was held, or after a lost mouse release, could cast unchecked. Now every press is checked and every possible mouse release again; mouse or key only decides when an attempt counts (`clickPhase`).
- **Clicks:** Shift, Ctrl or Alt at the release cancels a right-click cleanse (GPT-56); a key release repeats nothing for consumables (GPT-58); a right-click only dismisses the reminder that was pressed (GPT-61).
- **Casts:** a start on another known player no longer uses the click, the click before the last one is kept, an unmatched older failure is ignored, and unmatched successes expire after 1 s (GPT-57). An unknown name format still counts for a clicked card, on purpose.
- **Diagnostics:** the cost timer cannot raise errors and shows "unknown" without a frame rate (GPT-59). The combat hint ends with any other error or spell (GPT-60).
- **Owner request:** captured reports open unmarked so single lines can be copied; Select all still marks everything. Why the mouse did nothing before was not reproduced offline, so this needs a live check.
- **Not changed:** GPT measured six repeated size calls on the main button per unchanged refresh. Harmless, left for a later version.
- **Tests (mocked Lua 5.1, focused only):** all 0 failures on the final beta5 source: test_card_magic_1372 134, test_cards_1370 95, test_cleanse 49, test_combat_grid 59, test_layout_setup_beta4 38, test_review_1301 75, test_maintenance_1248 101, test_readiness 145, test_nearby 152, test_places_final 421, test_places_review19 375, test_weapons 216, test_consumables_1293 195, test_mage_release 496, test_branding 689, test_profiles 907, test_shields_inspector 1155, and six smaller click modules. Before a last one-line consumable fix, also test_card_rows_1371, test_place_window, test_places, test_buff_queue and test_translation_gaps, 0 failures. Locale audit PASS, 2,338 keys. **Full suite not run on 1.37.2.** Not checked live.
- **Package:** `_releases/betas/BuffTap-1.37.2-beta5.zip`, 300 files, 17,131,636 bytes, SHA-256 `f98049d1989313b9ac2f8eb5d7515bb504c30c4775881829543cde52f9472639`, receipt `BuffTap-1.37.2-beta5-receipt.json`.
- **Install:** 300 files byte-verified in the Forever addon folder; backup `_releases/betas/installed-before-1.37.2-beta5-20261231-025439.zip`; receipt `BuffTap-1.37.2-beta5-installed.json`. `WTF`/SavedVariables were not touched.
- **Review prompts:** `_briefs/079-1.37.2-beta5-review/` (GPT from GPT-62, Antigravity from F14).
- **Remaining:** the two reviews, owner live test, full suite on the final source, publication approval, CurseForge reply when published.


## 1.37.2-beta6 review fixes (Claude, 2026-12-31)

- **Reviews of beta5** (`_briefs/archive/079-1.37.2-beta5-review/`): GPT not ready, GPT-62 to GPT-67; Antigravity F14 to F18 (F14 = GPT-62, F15 = GPT-64, F18 = GPT-66). Owner: nothing waits. All are handled. Antigravity is out of use for about 2.5 days.
- **Must-fix GPT-62/F14:** with right-click dismiss on (the default), a right-click on a cleanse also dismissed that debuff for ten minutes. A cleanse is now never dismissed by a click. A release without a press dismisses nothing.
- **GPT-63:** safety no longer depends on recognizing the mouse. Every release with the cursor on the reminder is checked again.
- **GPT-64/F15:** mouse and key together count each cast once, also in the same moment.
- **GPT-65/F17:** full names, targets outside the group, self-only spells, and two quick clicks reported in any order.
- **F16:** `tests/test_bufftap.py` line 102 failed on beta5. `run_focus.py` skips that file's own tests, so **run `tests/test_bufftap.py` directly as well**. It passes unchanged now.
- **GPT-66/F18, GPT-67:** Unknown items opens unmarked, leaving the page drops focus, an unreadable error also ends the combat hint.
- **Changed old tests:** four right-click tests released the button without a press; they now send the full click with the same assertions (`test_helpers.py`, `test_places.py`, `test_audit_fixes_13415.py`).
- **Tests (mocked Lua 5.1, focused only):** 35 modules, all 0 failures on the final source: `test_bufftap.py` itself 95, test_card_magic_1372 139, test_cards_1370 95, test_card_rows_1371 108, test_cleanse 58, test_combat_grid 59, test_combat_cleanse 25, test_layout_setup_beta4 39, test_helpers 54, test_readiness 145, test_places 202, test_places_final 421, test_places_review19 375, test_weapons 216, test_nearby 152, test_consumables_1293 195, test_mage_release 496, test_branding 689, test_profiles 907, test_shields_inspector 1155 and 15 more. Locale audit PASS, 2,338 keys. **Full suite not run on 1.37.2.** Not checked live.
- **Package:** `_releases/betas/BuffTap-1.37.2-beta6.zip`, 300 files, 17,132,484 bytes, SHA-256 `c2002f7d4e556f7f52ed4b09be894cff4f56d0e22cdd4712fa847f57d372471c`, receipt `BuffTap-1.37.2-beta6-receipt.json`.
- **Install:** 300 files byte-verified in the Forever addon folder; backup `_releases/betas/installed-before-1.37.2-beta6-20261231-031305.zip`; receipt `BuffTap-1.37.2-beta6-installed.json`. `WTF`/SavedVariables were not touched.
- **Remaining:** owner live test, full suite on the final source, publication approval, CurseForge reply when published.

## 1.37.2-beta4 click timing and review fixes (Claude, 2026-12-31)

- **Reviews of beta3** (`_briefs/077-1.37.2-beta3-review/`): GPT not ready, GPT-45 to GPT-53 (one blocker); Antigravity F9 to F12, all low. All 13 are handled in code and tests.
- **Blocker GPT-45, confirmed in the Forever interface source:** a mouse click casts on the release, a key on the press. BuffTap validated on the press. Mouse clicks, left and right, are now validated on the release (`OnMouseDown` marks them); a right-click casts only when its press began on a cleanse; combat cancels a held press.
- **Animation:** only validated casting clicks are credited, used up when the cast starts and dropped when it fails; the clicked player counts whatever name format the game sends; a next card replaced within 0.18 s hands its place to the new one; the next card is made visible even after an error; early reports are kept per card.
- **Cleanse:** hint cancelled by success or the end of combat; Remove all also clears leftover metadata; `type2` is verified and repaired.
- **Frame rate:** owner saw a larger drop on beta3 than on beta2 (about 180 to 160), in a possibly busier area; **cause not established**. Texture calls per frame at 180 fps in the mocked client: beta2 890-1,019, beta3 403-466, beta4 308-370. The diagnostics now have a "Cast animation" line with fps before and during and the drawing time.
- **Tests (mocked Lua 5.1, focused only):** all 0 failures: test_card_magic_1372 131, test_card_rows_1371 108, test_cards_1370 95, test_cleanse 40, test_combat_grid 59, test_combat_cleanse 25, test_review_1301 75, test_maintenance_1248 92, test_helpers 54, test_nearby 152, test_places 202, test_places_final 421, test_place_window 281, test_weapons 216, test_consumables_1293 195, test_profiles 907, test_shields_inspector 1155, plus 23 further click, class and layout modules. New: a real mouse press and release where only the release casts. Locale audit PASS. **Full suite not run on 1.37.2.** Not checked live.
- **Cost per cast (mocked, 10 casts each):** 2 refreshes of 0.6 ms, 1 animation start of 0.8 ms; 10.6 ms in all over 1.5 s with the animation, 0.7 ms without. No burst of extra scans found, so the live drop is more likely the drawing itself. Real numbers need the "Cast animation" diagnostics line.
- **Live beta4 (owner diagnostics, 5 plays, Priest, class card with Minimal small cards):** 94 fps during, 100 before; drawing code 0.28 ms per frame, 0.74 ms at most; no error recorded. About 0.6 ms per frame in all. The owner casts with MOUSEWHEELDOWN, so this does not cover mouse clicks.
- **Release path (owner intends to publish 1.37.2 this session):** reviews in, fixes, final version, one clean full suite, stable build, then owner approval to publish. In the final CHANGELOG, fold the "Since beta2" and beta-relative cost bullets into plain fixes. Public GitHub is still at v1.37.0.
- **GitHub issues:** none open (public API, 2026-12-31).
- **Package:** `_releases/betas/BuffTap-1.37.2-beta4.zip`, 300 files, 17,130,271 bytes, SHA-256 `9ce33c40f613c8f053cbd8c2190c7ab4ab6584187ad02a4ade518f748ce945e4`, receipt `BuffTap-1.37.2-beta4-receipt.json`.
- **Install:** 300 files byte-verified in the Forever addon folder; backup `_releases/betas/installed-before-1.37.2-beta4-20261231-023644.zip`; receipt `BuffTap-1.37.2-beta4-installed.json`. `WTF`/SavedVariables were not touched.
- **Review prompts:** `_briefs/078-1.37.2-beta4-review/` (GPT from GPT-54, Antigravity from F13).
- **Remaining:** owner live test, reviews in `_briefs/078-1.37.2-beta4-review/`, full suite on the final source, publication approval, CurseForge reply when published.
