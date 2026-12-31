# Rolled from docs/HANDOFF.md on 2026-12-30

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

