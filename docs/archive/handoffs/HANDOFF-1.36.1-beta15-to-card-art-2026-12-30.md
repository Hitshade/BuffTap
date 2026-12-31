# Archived handoff entries (verbatim)

## Card technique test installed (Claude, 2026-12-30)

- Plan step 0, on the owner's go-ahead. Separate throwaway addon `BuffTapCardTest` (63 files), source in `_briefs/062-notification-cards/card-test/`, copied byte-identical to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTapCardTest`. New folder, so there was no backup to make. Installed BuffTap 1.36.1 was not changed; WTF and SavedVariables untouched. The test saves nothing.
- `/cardtest` shows one large and two small cards with controls for style, background, sharpness (A full size, B full size with trilinear filtering, C half-size copy), size, width, shading, alignment and animation. An alpha-0 secure button over the large card targets the player and counts clicks.
- **Checked offline only:** simulated under Lua 5.1 with a small stub: all 12 styles x 16 backgrounds, animation, size limits, no missing textures. **Not yet run in WoW Forever.** Remove the folder from AddOns when the owner is done.
- **Need from owner:** best sharpness letter, visible seams at each width, whether both click counters rise, and preferred shading.

## All card art built (Claude, 2026-12-30)

- Owner made the remaining 38 images in ChatGPT chat. Renamed the gryphon file to `ForeverMain.png`, copied all 40 to `approved/` and built them into `addon/BuffTap/Media/Cards/` (untracked, about 23 MB on disk, 6.3 MB zipped). `python tools/build_card_assets.py --verify`: 49 PASS, 0 FAIL, log `_curseforge/assets/cards/sheets/verify.txt`.
- **Script fixes (uncommitted):** crests that reach into the text well are no longer cut off; thicker icon borders accepted (22 px, 11 small); text opening may start 12 px (6) further left; violet contamination removed from Hunter; faint specks under 5% alpha cleared; left ornaments optional; stretch zone narrowed to 340-680 (140-370).
- Per-frame icon openings and crest starts are in plan section 10. Previews: `sheets/All-frames-preview.png`, `sheets/All-scenes-preview.png`. Offline only: nothing seen in the game, no addon tests run.

## First card frame built (Claude, 2026-12-30)

- Owner made `BuffTapMain.png` in ChatGPT chat (renamed from ChatGPT's own file name). Built `BuffTapMain.tga`: 1024x256, `--verify` PASS (10 PASS, 8 pilot files still missing). Preview: `_curseforge/assets/cards/sheets/BuffTapMain-preview.png`. Offline preview only, not seen in the game.
- `BuffTapRow.png` also received, renamed and built: 512x128 PASS. Stack preview: `sheets/BuffTap-stack-preview.png`. Remaining Batch 1: Forever, Classic, Druid frames and five scenes.
- `tools/build_card_assets.py` (uncommitted) now accepts any 3:2 canvas at least 1200 wide, ignores background noise, removes magenta tint at edges, lets painted borders overlap an opening by 14 px (7 on small), shortens ornaments that leave the band, and needs an 8 px outline break instead of 16.

## Cards Prompt 1 pilot (ChatGPT/Codex, 2026-12-30)

- Orientation: `python tools/build_and_install.py --status` reported main `4dd7734`, 1.36.1, dirty `CLAUDE.md` and `docs/HANDOFF.md`; existing edits preserved. Read plan, Parts A-E, pilot and scene/frame briefs, mockup source and reference boards. Safe-development pilot procedure applied. GitHub latest 10 issues checked (all closed; none relevant to art-only scope).
- Created the five prescribed directories. Owner installed Pillow 13.0.0 and NumPy 2.6.0 in `C:\Users\hitsh\AppData\Local\Temp\BuffTapCardAssets-venv`; import verified. Added uncommitted `tools/build_card_assets.py` (asset-only builder, TGA/key/geometry/verification) and generated nine effect TGAs under `addon/BuffTap/Media/Cards/`. `python tools/build_card_assets.py --effects`: 9 PASS; `--verify`: 9 PASS, 9 missing-art FAIL (pilot incomplete). First BuffTapMain image-generation call used `templates/template-main.png` and `references/bufftap.png` from the brief, but completed without an accessible new image in `C:\Users\hitsh\.codex\generated_images\` (latest existing file dated 2026-12-13); tool wrapper returned no serializable output hint. Owner explicitly required stopping if no file was written. No raw or approved art, frame/scene TGAs, or corresponding stretch/contact sheets created. Script supports per-asset generation, effects, stretch sheets and format/content verification; assembled contact sheet generation and visual checks remain pending. No replacement or placeholder generated. No Lua, TOC, version, package, install or release changes. `CLAUDE.md` untouched; `WTF`/`SavedVariables` untouched.

## Cards plan, mockup and art prompts (Claude, 2026-12-30)

- Owner asked for a card (placard) style as an alternative to reminder icons: concept, mockup, Codex art prompts and action plan. Planning only: no addon code, test, build, install, commit or publication.
- **Files in `_briefs/062-notification-cards/`:** `1-PLAN.md`, `2-CODEX-ASSET-PROMPTS.md`, `mockup.html`, `templates/` (three guide images), `references/` (12 boards).
- **Owner requirements:** one switch moves all icon reminders to Cards and back, with separate options kept for each. Rows align left, center or right. Announce it with the 1.36 Situational popup.
- **Main design rule:** card art is separate from the secure buttons, which keep all click and combat checks. Frames and scenes are separate images, so 12 frames x 16 scenes need 40 paintings.
- **Version 2 after owner feedback (same day):** frames were too plain and not close enough to the in-game UI. Briefs now follow real interface files for Forever 1.60.1 (public `Gethe/wow-ui-textures`, `forever` branch). Geometry changed: wider margins and a large crest that breaks the outline. Scenes keep the banner look but are recomposed, since Cleanse was cut off. Prompts now give exact save folders, names and a verify step. The boards and the mockup contain Blizzard art: private reference, never ship or publish.
- **Open:** owner decisions in plan section 9. Unproven until the step 0 live check: slice seams, sharpness when shrunk, alpha-0 clicks.
- **Checks:** mockup exercised in a browser only. GitHub issues checked: none open among the latest 12. Manners 1.17.3 was read for technique, nothing copied.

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

