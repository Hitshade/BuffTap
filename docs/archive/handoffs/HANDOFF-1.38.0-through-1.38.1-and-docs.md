## README (Codex)

Pushed README.md alone to main 080f68613061bbc0c291db089b860ed923cd83d5. Aligned presets and setup with CurseForge, added Situational guidance, retained images, links and detailed sections.

## CurseForge description (Codex)

Updated modularity, class presets and setup paths on project 1710644. Verified public text and editor readback with all ten image references and links unchanged. Pushed matching docs/CURSEFORGE-DESCRIPTION.md only to main d94815709613c340499af8ac244a34757664b357 and verified GitHub.

## 1.38.1 (Codex)

Pushed main c280bf95da1daf3deb8b0beafbfa7931211b28b5 and annotated tag v1.38.1. GitHub latest release 506057268, asset 981430635, public ZIP SHA-256 verified (_releases/receipts/BuffTap-1.38.1-github.json). CurseForge 1710644 file 10787139, Release for 1.60.1, automatic publication, Embedded LibDBIcon-1.0, observed Processing (_releases/receipts/BuffTap-1.38.1-curseforge.json). Previous 1.38.0 approved. No comments posted.

Installed stable 1.38.1 over beta1 in C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap, TOC confirmed and 298 files byte-verified. Reused _releases/betas/BuffTap-1.38.1-beta1.zip for recovery, no new backup. WTF and SavedVariables untouched. Receipt _releases/receipts/BuffTap-1.38.1-installed.json.

Built _releases/BuffTap-1.38.1.zip (298 files, 17179796 bytes, SHA-256 0050bf21420836b2168fc077d324d73ef4bee6f5b0044ee57ff9c398fbc3e89e). Receipt _releases/receipts/BuffTap-1.38.1-build.json. 81 Lua files compiled and locale audit passed (2405 keys across nine translations).

Owner approved beta1 in game. Promoting class-aware presets, including Nearby in Everyday for every class. No new popup or combat behavior changes. No open GitHub issues. Owner requested the sidebar Features tint fix after noticing an inactive orange icon. Stopped the initial run to include the navigation correction and regression test. Owner also requested clearer historical 1.38.0 in-game notes. Rewrote them for the new build and clarified Nearby in 1.38.1. Owner chose muted interface accent on all sidebar icons with full accent on selection, superseding gray. Interrupted the superseded runs and expanded the navigation test to cover both ordinary and multi-part icons. Final BT_KEEP_GOING=1 python tests/run_release.py under mocked Lua 5.1 passed 6536 PASS / 0 FAIL (docs/reviews/1.38.1-full-suite.txt). Sidebar tint verified in mock only. Checked recent issue comments, no new blockers.

## 1.38.1-beta1 (Codex)

Built _releases/betas/BuffTap-1.38.1-beta1.zip (298 files, 17179340 bytes, SHA-256 09dcc29f7ae6d2701d509dbc81fc95b1916f311ab613ff19678423386c80db2d). Receipt _releases/betas/BuffTap-1.38.1-beta1-receipt.json. Installed 1.38.1-beta1 in C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap, TOC confirmed, 298 files byte-verified. Reused _releases/BuffTap-1.38.0.zip for recovery, no new backup. WTF and SavedVariables untouched. Receipt _releases/betas/BuffTap-1.38.1-beta1-installed.json. No publication.

Base ebc7350. No open issues. Reviewed recent reports including mexyn's closed #15 and #16. No changes to poison behavior. Modules.lua and Onboarding.lua now share class membership for login, Features and setup cards. Essentials adds Weapons for Rogue/Shaman and Cleanse & resurrection for Druid, Paladin, Priest and Shaman. Everyday includes Nearby, Consumables and Weapons for everyone, adds Cleanse & resurrection for those four plus Mage, and Supplies for Hunter, Rogue and Warlock. Combat cleansing stays separate. Full toolkit and existing saved choices unchanged. Tests in test_modules_1380.py and test_onboarding_quickstart.py. Focused test_bufftap, test_onboarding_quickstart, test_modules_1380 and test_feature_intro_1380 under mocked Lua 5.1 passed 720 PASS / 0 FAIL (_releases/receipts/class-presets-focused.log). Preflight compiled 81 Lua files and audited 2405 keys across nine translations without errors. Version and three notes updated for beta1. Beta rerun of the same four modules passed 720 PASS / 0 FAIL under mocked Lua 5.1 (_releases/receipts/BuffTap-1.38.1-beta1-focused.log). Additional in-memory checks confirmed Nearby checked and enabled after applying Everyday for all nine classes, as requested. Before promotion check the cards in game and run the full release suite.

## 1.38.0 (Codex)

Pushed main ebc7350b39326d8120949020a0678d92ef171ef2 and annotated tag v1.38.0. GitHub latest release 506022883, asset 981232529, public ZIP SHA-256 verified (_releases/receipts/BuffTap-1.38.0-github.json). CurseForge 1710644 file 10786459, Release for 1.60.1, automatic publication, Embedded LibDBIcon-1.0, observed Processing File (_releases/receipts/BuffTap-1.38.0-curseforge.json). Posted and verified the reply to demongodlikee on the battleground Kings resurrection thread asking for the Blessing and cast method if it recurs.

Installed stable 1.38.0 over beta14 in C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap, TOC confirmed and 298 files byte-verified. Reused _releases/betas/BuffTap-1.38.0-beta14.zip for recovery, no new backup. WTF and SavedVariables untouched. Receipt _releases/receipts/BuffTap-1.38.0-installed.json.

Built _releases/BuffTap-1.38.0.zip (298 files, 17178487 bytes, SHA-256 17bb2b79d6ea560814bcc0e2e0971f471720bd03c3eda8edcf5522548d7a1c83). Receipt _releases/receipts/BuffTap-1.38.0-build.json. 81 Lua files compiled and locale audit passed (2405 keys, 9 translations, 0 errors).

Promoted beta14 with localized Got it! button. Base a488b21. No open issues, recent comments checked. BT_KEEP_GOING=1 python tests/run_release.py under mocked Lua 5.1, 6525 PASS / 0 FAIL (docs/reviews/1.38.0-full-suite.txt). Live battleground confirmation pending.

- Archived earlier entries in `docs/archive/handoffs/HANDOFF-1.38.0-beta9-to-beta14.md`.

