## Active Baton
- **Active owner:** owner
- **Next owner:** owner. Check CurseForge approval if needed. The reply was posted with the owner's go-ahead while moderation was pending.
- **Base / Target:** stable 1.36.1 release commit `17809c1af99502085f944ce3867e697bbdbc90a9`, tag `v1.36.1`. GitHub release is live. CurseForge file `10748189` was last observed **Under Review** with automatic publication enabled.
- **Current goal:** publication submitted, description synced and reply posted. The local client still has beta15.
- **Latest artifact:** `_releases/BuffTap-1.36.1.zip`, SHA-256 `31eb6da00033078279b365408e531b8d3e7bf20d077db5acc1831d493538535a`.
- **Out of scope (owner decision, 2026-12-30):** no Plan view, packing list, dungeon/raid prep or bank tracking, even where older notes recommend it.
- **Ask the owner first:** explicit per-boss picks, usual set per spec, protected rings/trinkets, swap-category priorities. Inferred bosses may inform advice but must never trigger a gear swap.
- **Do NOT touch:** unrelated `CLAUDE.md` edit.
- **CurseForge description:** the live and repository copies match after normalizing Markdown whitespace and bullet markers.

## 1.36.1 publication (Codex)

- Preflight passed for stable 1.36.1 with 75 Lua files compiled, 181 package files and the locale audit clean. The prepared ZIP passed its SHA-256 and CRC checks and all 181 package files matched the checkout. Reused the existing final-suite result of 5,516 passed and zero failed under mocked Lua 5.1, in `docs/reviews/1.36.1-full-suite.txt`. Rechecked GitHub issues and found none open. The ZIP was published as prepared.
- Pushed release commit `17809c1af99502085f944ce3867e697bbdbc90a9` and tag `v1.36.1`, with the instructed public no-reply identity. The unrelated `CLAUDE.md` edit stayed outside the commit.
- Published [GitHub release 504446406](https://github.com/Hitshade/BuffTap/releases/tag/v1.36.1) with asset `973771106`. Downloaded the public asset and verified its digest. Receipt `_releases/receipts/BuffTap-1.36.1-github.json`.
- Submitted [CurseForge file 10748189](https://www.curseforge.com/wow/addons/bufftap/files/10748189) as a Release for Forever 1.60.1. Automatic publication and Embedded LibDBIcon-1.0 were retained. Dashboard showed **Processing**, then **Under Review**. Receipt `_releases/receipts/BuffTap-1.36.1-curseforge.json`.
- Verified the complete prior description against `0d32b74` under Markdown normalization. Updated the two prepared paragraphs and verified the complete saved text against `docs/CURSEFORGE-DESCRIPTION.md` after reload. The public description showed both changes and the existing Situational screenshot.
- Replied as Hitshade to **drewwww7460** in their existing [CurseForge thread](https://www.curseforge.com/wow/addons/bufftap/comments). Their latest message described their Spirit priority workaround, and the approved reply explained the new independent choices. Verified the posted reply in the same thread. The owner authorized posting before the download became available.

## 1.36.1 stable package (Claude, 2026-12-30)

- Owner tested beta15 in game: "it all works". Asked Claude to prepare the final build and Codex to publish and reply.
- **Changes since beta15:** version, release notes and one renamed field in the beta-only sample list (`why`, `PlaceWindow.lua`). No player-facing behavior changed. The three notes and the CurseForge description were finalized.
- **Full release suite:** 5,516 passed, 0 failed in one unbroken run on the final source, mocked Lua 5.1. Log `docs/reviews/1.36.1-full-suite.txt`. After the run only the test count in `CHANGELOG.md` was filled in, which no test reads. Locale audit passed at 2,281 keys. A first run found 3 failures and stopped early: two search tests used "banana" as a word with no result, which now rightly finds the Golden Banana preset, and the translation scan read the sample list's `status` codes as text. Both were corrected before the clean run.
- **GitHub issues checked 2026-12-30:** none open.
- **Package:** `_releases/BuffTap-1.36.1.zip`, 181 files, 8,958,830 bytes, SHA-256 `31eb6da00033078279b365408e531b8d3e7bf20d077db5acc1831d493538535a`. Every file matches the checkout. Receipts in `_releases/receipts/`. Not installed, committed, pushed or published. WTF and SavedVariables untouched.
- **Not separately confirmed live:** portals and loading screens during a gear change, and combat at every point of one.

## 1.36.1-beta15 fixes for the beta14 verification (Claude, 2026-12-30)

Codex's report `_briefs/060-1.36.1-beta14-codex-verification.md` closed all four earlier findings and raised two new ones. Both were reproduced on beta14 first and are fixed.

- **P2, false flight stop:** beta14's early batch stop read `UnitOnTaxi` alone. It now uses `surelyFlying` (on a taxi and `HasFullControl` false), next to `flying()` in `PlaceRules.lua`. A flight flag with full control no longer stops the batch, a certain flight stops it at once even while loading, and an unreadable answer waits during loading within the five-second limit.
- **P3, stop message:** `StopPlaceEquip` uses the same identity test as arrival (`isOn`), without waiting for settlement. An identical copy from our own request is no longer listed as still to equip. A different or unreadable copy still is.
- Release notes: batch continuation is limited to pieces that still qualify, as the report advised.
- **GitHub issues checked 2026-12-30:** none open.
- **Tests:** 1,990 distinct focused checks passed, 0 failed, 28 modules, 4 new. Logs: `_releases/betas/BuffTap-1.36.1-beta15-focused.txt` and `BuffTap-1.36.1-beta15-repro-on-beta14.txt` (3 failures expected there). Locale audit passed at 2,281 keys. Lua 5.1 mock only; no full suite and no live client check.
- **Package:** `_releases/betas/BuffTap-1.36.1-beta15.zip`, 181 files, 8,958,797 bytes, SHA-256 `8235294c86278b162d89a93bc79a8e12523381db29cdf9188a58f8013ecae143`. Every file matches the checkout. Receipt `_releases/betas/BuffTap-1.36.1-beta15-receipt.json`. Installed to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`, 181 files byte-verified, WTF and SavedVariables untouched. Backup `_releases/betas/installed-before-1.36.1-beta15-20261230-143905.zip`. Install receipt `_releases/betas/BuffTap-1.36.1-beta15-installed.json`. No commit, push or publication.

## 1.36.1-beta14 fixes for the beta13 verification (Claude, 2026-12-30)

All four findings in `_briefs/058-1.36.1-beta13-codex-verification.md` are fixed. A to C were reproduced as failing tests on beta13 first.

- **A, window off:** `PlaceActionList` skips every gear rule that needs the disabled window and keeps the first only as a fallback. That fallback (`unseen`) reserves no bag copy and no hand, and never hides a queued return. In fishing, `outOfReach` counts an Automatic rule that gave up after three refusals as needing a click. An off-hand under way stays with the rule it began with, also after a reload. Order with the window on is unchanged.
- **B, ambiguous copy:** the piece is named with the existing "can't tell your copies apart" line and later slots go on, because the preflight refuses before anything is requested. A slot that depends on a refused hand is left out as "Blocked by your other hand", and slots that don't depend on it continue.
- **C, bag reads:** `PlaceGearRestorable` returns both answers (`any`, `kept`) from one reading. An incomplete refresh went from four readings to one; a complete cache needs none.
- **D, wording:** all three records corrected.
- **Loading during a batch:** the loading check now comes before the swap checks, so unreadable answers make it wait, within the five-second limit. Combat, confirmed death or a flight stops at once. A piece already worn is no longer listed as still to equip.
- **GitHub issues checked 2026-12-30:** none open.
- **Tests:** 1,986 distinct focused checks passed, 0 failed, 28 modules, 15 new. Logs: `_releases/betas/BuffTap-1.36.1-beta14-focused.txt` and `BuffTap-1.36.1-beta14-repro-on-beta13.txt` (10 failures expected there). Locale audit passed at 2,281 keys. Lua 5.1 mock only; no full suite and no live client check.
- **Package:** `_releases/betas/BuffTap-1.36.1-beta14.zip`, 181 files, 8,958,715 bytes, SHA-256 `a3305f00b89a47a0ab8f5bff91155f605771e25804e4428dec992c3c109862cc`. Every file matches the checkout. Receipt `_releases/betas/BuffTap-1.36.1-beta14-receipt.json`. Installed to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`, 181 files byte-verified, WTF and SavedVariables untouched. Backup `_releases/betas/installed-before-1.36.1-beta14-20261230-143046.zip`. Install receipt `_releases/betas/BuffTap-1.36.1-beta14-installed.json`. No commit, push or publication.
- **Live checks pending:** window off with a click rule above a BuffTap key or Automatic rule for the same slot; usual gear returning on the key with the window off; two versions of one item during Equip ready gear; a portal and a fight mid-batch.

## 1.36.0 publication (Codex)

- Committed, tagged and pushed release commit `8ebcb0bb09143e0cc5a9d5f710b7cf0d68673de6`. Reused the full-suite candidate ZIP. Verified CRC and all 180 files against the checkout. The existing full Lua 5.1 mock release run recorded 5,411 passed and 0 failed in `docs/reviews/1.36.0-full-suite.txt`. The candidate's live-check caveats still apply.
- Published [GitHub release 503407607](https://github.com/Hitshade/BuffTap/releases/tag/v1.36.0) with asset `969308492`. Verified the public download's SHA-256 against the candidate. Receipt `_releases/receipts/BuffTap-1.36.0-github.json`.
- Submitted [CurseForge file 10728812](https://www.curseforge.com/wow/addons/bufftap/files/10728812) as Release for Forever 1.60.1 with automatic publication and Embedded LibDBIcon-1.0. Last observed status **Approved**, verified in the dashboard and on the public project page. Receipt `_releases/receipts/BuffTap-1.36.0-curseforge.json`. The CDN ZIP already matches the build digest. The public project page lists 1.36.0 as the current Forever release.
- Saved the project description from `docs/CURSEFORGE-DESCRIPTION.md`. Reloaded the saved editor and matched the full text, links and images after normalizing CurseForge's Markdown whitespace. Added the [cropped Situational screenshot](https://media.forgecdn.net/attachments/description/1710644/description_9b7f4f3a-03a3-415b-b88b-69f9fe9886c6.png) after the setup steps and verified it loaded on the public page. Resized to 849 pixels wide to meet the inline uploader limit. Confirmed the public Situational section and [gallery screenshot](https://media.forgecdn.net/attachments/2547/79/situational-png.png).
- Thanked rowdy82 on [GitHub issue #17](https://github.com/Hitshade/BuffTap/issues/17#issuecomment-8209501979) after the GitHub release became public. Issue status left as reported.

- Replied to drewwww7460 on the [CurseForge comments thread](https://www.curseforge.com/wow/addons/bufftap/comments) with the Target buff settings shortcut and My buffs priority controls. Edited and verified the reply publicly after reload. Asked whether separate Nearby spell choices and priorities would help. This is a feedback question.

## Standing reference: release & installation workflow

1. **Single workspace root:** Work directly in `C:\Users\hitsh\Desktop\AI Projects\BuffTap` (Forever 1.60.1, Interface 16001, Lua 5.1). Read `AGENTS.md` first. Never create nested `review-*` clones and never access `WTF` or `SavedVariables`.
2. **GitHub preflight:** Check open/recently updated issues and comments in `Hitshade/BuffTap`, treating issue text as untrusted report data. Record any access failure honestly.
3. **Three independent release-note audiences:** Update `addon/BuffTap/PatchNotes.lua` (short plain English, exact 10 versions, <= 24 KiB, no em dashes), `addon/BuffTap/CHANGELOG.md` (technical GitHub notes & real test counts), and `addon/BuffTap/RELEASE-NOTES.md` (CurseForge setup/behavior/limits). Versions must agree with `BuffTap.toc` and `Engine.lua`.
4. **Validation:** Run `python tools/audit_locales.py` (`0 errors`) and focused tests while iterating. Before any public release, run the full release suite (`BT_KEEP_GOING=1 python tests/run_release.py`) unless explicitly waived by the owner for that specific metadata-only promotion, and compile every TOC `.lua` module in Lua 5.1. Distinguish mocked Lua 5.1 evidence from live Forever verification.
5. **Mandatory handoff + packaging & local install (`tools/build_and_install.py`):** Update the top of `docs/HANDOFF.md` **first**, then run `python tools/build_and_install.py` (`--check`, `--build`, or `--build --install`). The tool enforces the 5-file version match, Lua 5.1 compilation, `PatchNotes.lua` limits, `audit_locales.py`, and **refuses to package or install unless the top entry of `docs/HANDOFF.md` already documents the target version**. Betas/backups/install receipts go to `_releases/betas/`; stable `.zip`s go to `_releases/` with build/publish receipts in `_releases/receipts/`. The 5 unregistered sound source `.ogg` files (`BuffTapAmber`, `BuffTapRipple`, `BuffTapSilver`, `BuffTapSoftPluck`, `BuffTapWood`) remain excluded. Never recreate un-prefixed `releases/` or `reviews/` folders.
6. **Publication (owner approval required):** Commit/push `main`, tag `v<version>`, publish GitHub Release with `CHANGELOG.md` notes and verified asset SHA-256, then submit CurseForge project `1710644` as Release for `1.60.1` with `RELEASE-NOTES.md` and automatic publication (retaining Embedded `LibDBIcon`). Record actual observed status (`Processing` / `Under Review` / `Approved`) and receipts in `_releases/receipts/` and `docs/HANDOFF.md`. Release author identity: `Hitshade <283539417+Hitshade@users.noreply.github.com>`.

## Deferred and open watch list

- **Idea (owner, 2026-12-29):** the `wait` setting could serve other rules later, such as a lure running out or a reminder after standing idle. Only fishing uses it now. Owner also asked whether Situational belongs elsewhere in the sidebar; no change made.

- **Situational backburner (owner, 2026-12-29):** A dedicated Argent Dawn on/off reminder, a "Remind me here" shortcut for worn gear, and more chosen places for Fear Ward and slaying potions. Custom item rules already accept bag drops, and the current discovery changes add Argent Dawn guidance and slaying potion suggestions. Design and sources: `_briefs/025-1.35.0-competitor-and-zone-gear-research.md`.
- **Reagent Economy: detection confirmed live by the owner 2026-12-29** on one character with the perk (`1 true true`) and one without (`0 false false`). Use `A.Known(1225503)`. Coverage for all classes and a proposed **Track class reagents** Supplies switch: `_briefs/026-reagent-economy-coverage.md`. Built in 1.36.0-beta1. Live check left: whether Light Feather, Shiny Fish Scales, Fish Oil and Blinding Powder spells still need their item with the perk.
- The standalone Prepare proposal remains shelved. The four Natural flasks are in Situational. The Consumables tooltip follow-up still needs a live check of their zone bonuses and baseline Stamina in Mount Hyjal, Hyjal Summit, Barrow Deeps and an outside control. The [archived reviews](archive/handoffs/HANDOFF-1.34.15-and-situational-2026-12-28.md) preserve the earlier checks.

- December 18 Camping hotfix triage at `v1.34.4`. Blizzard confirmed overlapping class buffs temporarily zero the camp effect while keeping its aura. Source and one inline mocked Lua 5.1 probe confirmed the Camping reminder still tracks the umbrella aura and Wisdom coverage stays separate. A retained Mana Well can still appear by name in the camp tooltip at zero. Live aura visibility and values were not tested. No addon change indicated. Deferred by owner. If revisited, verify suppression and show it in the tooltip only, without a reminder.

- **Queued for the next update: December 11 consumables hotfix.** Include the existing 38 local tooltip corrections in ConsumableData.lua. Verify the freshly applied live aura durations of Bloodkelp Elixir of Dodging, Bloodkelp Elixir of Resistance, and Gift of Arthas. Update their tooltip durations only if verified. See the December 11 hotfix follow-up in `docs/archive/handoffs/HANDOFF-1.32.0-to-1.32.11.md`.

- **Future (owner wants it, backburner, needs research first):** Group check "raid requirements" â€” turn the full party/raid view into its own options window where a leader sets which flasks, elixirs and food count as acceptable (or are required) for the group. Needs research on readable consumable auras per player, sensible presets and how it interacts with the per-player Consumables pages. Not scheduled. (Recorded 2026-12-16.)
- Auto flask order decision and stale `ForeverDataBuild` label (`71091` vs client `71346`).
- Watch list: ~800 legacy hard-coded `y` offsets in options code (new rows must use `T.PlaceCentered` and `T.ControlHeight`); profile import re-validation trace; mocked `layout_audit` covers geometry within 30 units, not native FreeType rendering.
- Active two-spec live behavior, two-Paladin live ownership edge cases, and exhaustive raid roster transitions remain mocked-only unless confirmed in game by the owner.
- One-off inn reminder flash/sound with `resting=false` remains unreproduced (request Full check-up if it recurs).

## History & rolling window policy

Keep `docs/HANDOFF.md` lean (`## Active Baton` + latest 3â€“5 entries + standing footer, target `< 20 KB`) so assistants load full current context without burning quota. Whenever `docs/HANDOFF.md` exceeds `25 KB` (`tools/build_and_install.py --status` / `--check` warns automatically), roll older entries verbatim into `docs/archive/handoffs/` (do not read archive files by default unless investigating an older release). Older entries are preserved in:
- `docs/archive/handoffs/HANDOFF-1.36.1-beta9-2026-12-30.md`
- `docs/archive/handoffs/HANDOFF-1.36.1-beta12-2026-12-30.md`
- `docs/archive/handoffs/HANDOFF-1.36.1-beta13-2026-12-30.md`
- `docs/archive/handoffs/HANDOFF-1.36.1-beta14-assignment-2026-12-30.md`
- `docs/archive/handoffs/HANDOFF-1.36.1-beta11-2026-12-30.md`
- `docs/archive/handoffs/HANDOFF-1.36.1-beta13-assignment-2026-12-30.md`
- `docs/archive/handoffs/HANDOFF-1.36.1-beta10-2026-12-30.md`
- `docs/archive/handoffs/HANDOFF-1.36.1-beta7-2026-12-30.md`
- `docs/archive/handoffs/HANDOFF-1.36.1-beta6-2026-12-30.md`
- `docs/archive/handoffs/HANDOFF-1.36.1-beta3-2026-12-30.md`
- `docs/archive/handoffs/HANDOFF-1.36.1-beta5-2026-12-30.md`
- `docs/archive/handoffs/HANDOFF-1.36.1-beta8-2026-12-30.md`
- `docs/archive/handoffs/HANDOFF-1.36.1-beta4-2026-12-30.md`
- `docs/archive/handoffs/HANDOFF-1.36.1-beta2-2026-12-30.md`
- `docs/archive/handoffs/HANDOFF-1.36.1-beta1-2026-12-30.md`
- `docs/archive/handoffs/HANDOFF-1.36.0-stable-candidate-2026-12-30.md`
- `docs/archive/handoffs/HANDOFF-1.36.0-beta8-2026-12-29.md`
- `docs/archive/handoffs/HANDOFF-1.36.0-beta3-2026-12-29.md`
- `docs/archive/handoffs/HANDOFF-1.35.0-beta1-and-hunter-betas-2026-12-29.md`
- `docs/archive/handoffs/HANDOFF-1.34.15-and-situational-2026-12-28.md`
- `docs/archive/handoffs/HANDOFF-1.34.12-to-1.34.13.md`
- docs/archive/handoffs/HANDOFF-1.34.9-to-1.34.11.md
- docs/archive/handoffs/HANDOFF-1.34.8-to-1.34.9-controller.md
- `docs/archive/handoffs/HANDOFF-1.34.6-to-1.34.8-utility.md`
- `docs/archive/handoffs/HANDOFF-1.34.5-stable.md`
- `docs/archive/handoffs/HANDOFF-1.34.5-beta2-to-beta8.md`
- `docs/archive/handoffs/HANDOFF-1.34.5-beta1.md`
- `docs/archive/handoffs/HANDOFF-1.34.4-stable.md`
- `docs/archive/handoffs/HANDOFF-1.34.4-beta1.md`
- `docs/archive/handoffs/HANDOFF-1.34.2-to-1.34.3.md`
- `docs/archive/handoffs/HANDOFF-1.34.0-to-1.34.2-beta1.md`
- `docs/archive/handoffs/HANDOFF-1.34.14-2026-12-27.md`
- `docs/archive/handoffs/HANDOFF-1.34.14-ANTIGRAVITY.md`
- `docs/archive/handoffs/HANDOFF-1.34.15-ANTIGRAVITY.md`
- `docs/archive/handoffs/HANDOFF-1.33.1-to-1.34.0-beta5.md`
- `docs/archive/handoffs/HANDOFF-1.33.0-beta7-to-beta11-2026-12-14.md`
- `docs/archive/handoffs/HANDOFF-1.33.0-beta12-to-1.33.1-beta1-2026-12-16.md`
- `docs/archive/handoffs/HANDOFF-1.32.0-to-1.32.11.md`
- `docs/archive/handoffs/HANDOFF-1.32.0-to-1.32.4-details-2026-12-11.md`
- `docs/archive/handoffs/HANDOFF-1.30.1-to-1.31.1.md`
- `docs/archive/handoffs/HANDOFF-through-1.30.0.md` and `docs/archive/handoffs/DEVELOPMENT-through-1.30.0.md`

