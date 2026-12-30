# Rolled from docs/HANDOFF.md on 2026-12-29 (verbatim)

## 1.36.0-beta2 Warlock stone follow-up (Claude, 2026-12-29)

- Owner approved fixing both quirks listed under beta1. The out-of-stock weapon stone icon no longer replaces a paused create reminder (`CanCreateWeaponStone`), and Create Soulstone waits for the Soulstone cooldown (`SoulstoneCooldownLeft`, plus a session memory of your own use). Files: `WeaponCoatings.lua`, `Readiness.lua`, `tests/test_warlock_stones.py`.
- Trade-off: with full bags the weapon stone reminder is now silent, like Healthstone and Soulstone.
- Tests (mocked Lua 5.1, focused only): 1,540 distinct checks passed, zero failures. Log `docs/reviews/1.36.0-beta2-focused.txt` (git-ignored). Full release suite not run.
- Package: `_releases/betas/BuffTap-1.36.0-beta2.zip`, 169 files, 8,372,029 bytes, SHA-256 `6ffddd520d64cd035c4bfa0c5925aadaa3a62a64c78b60b6d53e4b85d5f7a453`. Installed over beta1, all files byte-verified. Backup `_releases/betas/installed-before-1.36.0-beta2-20261229-031742.zip`, receipts `BuffTap-1.36.0-beta2-receipt.json` and `-installed.json` beside the ZIP. WTF and SavedVariables were not touched. Not committed or published.
- Live checks: everything under beta1, plus walking with shards and no weapon stone, and whether the client reports a Soulstone cooldown for a stone you do not carry.
- Next: owner live test, then the full suite and a final build. Reply to Optix only after a public release and with owner approval.

## 1.36.0-beta1 Class reagents and Warlock stones (Claude, 2026-12-29)

- **Track class reagents** on Supplies for seven classes, off by default, never enables supply warnings. Covered rows read Not needed with Reagent Economy (`1225503`). Research: `_briefs/026-reagent-economy-coverage.md`. Files: `Supplies.lua`, `Options.lua`, `Engine.lua`, `Profiles.lua`, `SettingsFinder.lua`, `Onboarding.lua`, nine locales.
- **Optix's Spellstone report was real.** Our earlier note was wrong: the create reminder paused at zero shards, but `WeaponActionFor` then showed a manual out-of-stock icon with the alert, and Skip when I have none excluded Warlock stones. Fixed for Firestone and Spellstone. Healthstone and Soulstone were already quiet at zero shards.
- Found here, fixed in beta2: (1) with shards but no weapon stone, the create icon swaps to the out-of-stock icon while walking or with full bags; no extra sound in the mock. (2) Create Soulstone can be offered while the Soulstone item is still on its 30 minute cooldown, spending a shard on a stone that cannot be used yet.
- Tests (mocked Lua 5.1, focused only): 1,535 distinct checks passed, zero failures. Log `docs/reviews/1.36.0-beta1-focused.txt` (git-ignored). Full release suite not run.
- GitHub issues checked 2026-12-29: 16 items, none open, nothing newer than 2026-12-14.
- Package: 169 files, 8,371,243 bytes, SHA-256 `54d1cab1338bfc8d4e69ddbd0cec46ffa1b2ad9da5d97842d7c9cf86aa886a94`. Installed over 1.35.0, all 169 files byte-verified. Backup `_releases/betas/installed-before-1.36.0-beta1-20261229-031354.zip`, receipts `BuffTap-1.36.0-beta1-receipt.json` and `-installed.json` beside the ZIP. WTF and SavedVariables were not touched. Not committed or published.
- Live checks: rows and warnings on a reagent class, Not needed with the perk, warnings without it, the two Warlock switches, no Spellstone icon at zero shards, and whether Slow Fall, Levitate, Water Breathing, Water Walking or Blind still need their item with the perk.

## Competitor and zone gear research (Claude, 2026-12-29)

- Research only at `9ce2b23`, no code, test, build, install or publication change. Report: `_briefs/025-1.35.0-competitor-and-zone-gear-research.md`.
- Recommends place-based reminders, starting with the Argent Dawn trinket (put on in the Plaguelands, Stratholme and Scholomance, take off elsewhere, click only). **Owner decision:** not now, too small on its own. Moved to the Situational backburner. Custom consumables stay on hold.
- CurseForge comment from **Optix** on Spellstones: see 1.36.0-beta1. Still unanswered.
- To check live: whether reminders show on flight paths. BuffTap has no `UnitOnTaxi` check.

## 1.35.0 Final build and self-review (Claude)

- Antigravity ran out of quota before reporting. Its unfinished probe results were rechecked against the source. Owner asked Claude to self-review instead, so no independent review was completed. Report: `_briefs/024-1.35.0-claude-self-review.md`.
- Fixed since beta1: feeding alerts replayed after mood updates and other casts; old pet food warnings stayed after settings changes; Auto could use dearer food while cheaper food loaded; long translated switch labels overlapped Check supplies; the ammo row went stale with warnings off. Every feeding click guard now has a test.
- Full mocked Lua 5.1 release suite passed **5,066** checks with zero failures on the final Lua and test source. Log `docs/reviews/1.35.0-full-suite.txt`. Only the result line in `CHANGELOG.md` changed afterward.
- GitHub issues and comments checked 2026-12-29: 16 items, none open, nothing newer than 2026-12-14. No blocker.
- Preflight and the locale audit passed. Final ZIP `_releases/BuffTap-1.35.0.zip`, 169 files, 8,366,315 bytes, SHA-256 `b162a8c22db8493ca07283588fe6c111a0bd39abdf80dfa0d708067fbee70f6a`. Installed over 1.35.0-beta1 and verified all 169 files byte-for-byte. Backup `_releases/betas/installed-before-1.35.0-20261229-002345.zip`. Receipts `_releases/receipts/BuffTap-1.35.0-build.json`, `_releases/receipts/BuffTap-1.35.0-installed.json`, `_releases/receipts/BuffTap-1.35.0.zip.sha256`. WTF and SavedVariables were not touched. Not committed or published.
- **Not confirmed in the live client:** Lone Wolf (415370), native feeding, ammo after a swap and after the last shot, Everywhere away from town, and the final layout. Do not describe these as tested in game.

**For Codex**
1. Commit the addon, tests, `docs/HANDOFF.md`, the new `docs/archive/handoffs/HANDOFF-1.34.1*` files and `docs/reviews/1.35.0-full-suite.txt` (ignored by Git, so `git add -f`). Leave the unrelated `CLAUDE.md` edit out. Tag `v1.35.0`.
2. Publish the exact ZIP above without rebuilding. GitHub uses the 1.35.0 section of `CHANGELOG.md`; CurseForge project `1710644` uses `RELEASE-NOTES.md`, Release, 1.60.1, Embedded LibDBIcon-1.0.
3. Reply to **tovrin** on CurseForge once 1.35.0 is public. They suggested the pet feeding reminder and the lock/unlock search. Tell them where it is: My buffs > Pet and tracking > Remind me to feed my pet, with Auto-select pet food optional and off by default. Recheck GitHub and CurseForge comments first.
4. Record the commit, release and file IDs, status and reply here. Update `docs/CURSEFORGE-DESCRIPTION.md` only if the live description changes.

- Publication preflight (Codex): Verified the existing ZIP hash, size, integrity, and all 169 file contents against the checkout. Confirmed the saved full-suite total. GitHub returned nine recent issues, all closed, with no new blocker. Found tovrin's unanswered pet-feeding request in CurseForge comments.
- Pushed release commit `8726a540afc2c5cb9292604e452403286b7b065d` and tag `v1.35.0` to GitHub. Left the unrelated `CLAUDE.md` edit out.
- Published [GitHub 1.35.0](https://github.com/Hitshade/BuffTap/releases/tag/v1.35.0), release `501918574`, asset `963061703`. Public download matched the existing ZIP's SHA-256. Receipt `_releases/receipts/BuffTap-1.35.0-github.json`.
- Published [CurseForge file 10698717](https://www.curseforge.com/wow/addons/bufftap/files/10698717) as Release for Forever 1.60.1 with automatic publication and Embedded LibDBIcon-1.0. Verified Approved in the dashboard and release notes on the public page. CDN ZIP matched the existing SHA-256. Receipt `_releases/receipts/BuffTap-1.35.0-curseforge.json`.
- Posted and verified Hitshade's reply under tovrin's pet-feeding request, thanking them for both suggestions and pointing to My buffs > Pet and tracking > Remind me to feed my pet. The reply explains that Auto-select pet food starts off, that a player can choose a specific food, and that lock/unlock search finds Move reminders. No claim of in-game testing was made.

