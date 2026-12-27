## 1.34.13 stable (Codex)

- Show disabled Remove buttons on Supplies rows created by Consumables and Weapons, with a tooltip pointing to the source selection. Keep custom Supplies removal enabled. Thanks to techwolf. Owner requested no native test and approved publication. No relevant GitHub reports found.
- Replied directly to chinibop on CurseForge about the existing Nearby keybind and verified the post. Archive _curseforge/archive-replies/reply-chinibop-nearby-key.txt.

- Final mocked Lua 5.1 release suite passed 4,985 checks with zero failures, docs/reviews/1.34.13-full-suite.txt. No native test requested.

- Stable ZIP _releases/BuffTap-1.34.13.zip, 169 files, 8,353,522 bytes, SHA-256 bdf665ee5fd0a4e23b5480759a25d6a0092d5118e6ff13de7e0edb42f8bdb53f. Receipt _releases/receipts/BuffTap-1.34.13-build.json. Lua compilation and all client locale checks passed.

- Published [GitHub release 1.34.13](https://github.com/Hitshade/BuffTap/releases/tag/v1.34.13), commit f22287defff3980ac86b337f37b8a427651f53f8, release 496455627, asset 936013797. Public download SHA-256 verified. Receipt _releases/receipts/BuffTap-1.34.13-github.json.
- Submitted [CurseForge file 10583292](https://www.curseforge.com/wow/addons/bufftap/files/10583292) as Release for 1.60.1 with Embedded LibDBIcon-1.0 and automatic publication. Last observed Processing. CDN SHA-256 verified. Receipt _releases/receipts/BuffTap-1.34.13-curseforge.json. Thanked techwolf in their original thread and verified the reply.

## Documentation refresh (Codex)

- Archived the old development log and 0.9.5 GitHub baseline. Updated both READMEs and contributor setup against stable 1.34.12. Dated reviews and the changelog remain historical records.

## GitHub branch audit (Codex)

- Verified live heads against GitHub. Besides main (4ca4474), only work/manual-consumables-1260 (233266b) exists. Its tip is an ancestor of main, with zero unique commits and no open PRs. origin/pr-14 is a stale local reference only. Main is the only local branch and checked-out worktree. Owner subsequently approved cleanup. Deleted work/manual-consumables-1260 on GitHub after rechecking ancestry, pruned stale origin/pr-14 locally, and verified that local and remote main remained at 4ca4474. GitHub now lists only main.

## 1.34.12 stable (Codex)

- Promote Righteous Fury dungeon tank and side label placement with the beta3 spacing corrections. Leave backgrounds under consideration. All 169 beta archive entries checked against stable sources; only the version and release notes differ. Full mocked Lua 5.1 suite passed 4,984 checks with zero failures, docs/reviews/1.34.12-full-suite.txt. No relevant GitHub issues found.

- Stable ZIP _releases/BuffTap-1.34.12.zip, 169 files, 8,352,625 bytes, SHA-256 d0a2394da17bb8bb7882076c781036d8ce0c9c8fa329574077d02c88cb3db11a. Receipt _releases/receipts/BuffTap-1.34.12-build.json. Lua compilation and the 11-client-locale audit passed.

- Published [GitHub release 1.34.12](https://github.com/Hitshade/BuffTap/releases/tag/v1.34.12), commit 4ca4474a4c2783c18010a63ca339e97bf34cde85, release 495087491, asset 929877233. Verified the public download SHA-256. Receipt _releases/receipts/BuffTap-1.34.12-github.json.
- Submitted [CurseForge file 10557630](https://www.curseforge.com/wow/addons/bufftap/files/10557630), Release for 1.60.1 with Embedded LibDBIcon-1.0 and automatic publication. Last observed Under Review. CDN SHA-256 verified. Receipt _releases/receipts/BuffTap-1.34.12-curseforge.json. Posted and verified the threaded reply to Jonexe with both settings paths, and left backgrounds as an idea for consideration. Archive _curseforge/archive-replies/reply-Jonexe-1.34.12.txt.

## 1.34.12-beta3 stacked labels (Codex)

- The owner's beta2 screenshot showed the buff and recipient names overlapping when both were visible. Anchor the bottom of the upper label and top of the lower label around the icon's midpoint with a fixed gap in the shared live and preview style. Keep single labels centered vertically.

- The owner confirmed the intended order by asking for buff name on top and recipient name below. Both side positions use that order.
- Focused mocked Lua 5.1 suite passed 132/132 (_releases/betas/1.34.12-beta3-focused.txt), including both stacked anchor directions and single-label centering. Preflight compiled 66 modules and passed the audit for all 11 client locales.
- Built _releases/betas/BuffTap-1.34.12-beta3.zip, 169 files, 8,352,646 bytes, SHA-256 99599fc0ecc276b06da884deaf815dc4792e6b1a8795aecaec0c28773fc08de6. Receipt _releases/betas/BuffTap-1.34.12-beta3-receipt.json. Copied to C:/OneDrive/Documents/ChatGPT/BUFFTAP - WoW Forever/BuffTap-1.34.12-beta3.zip and verified hash and ZIP integrity. Laptop sync and live rendering remain unverified. No install, publication or reply.

## 1.34.12-beta2 preview spacing (Codex)

- Live beta1 screenshots showed a wide gap to the right with only the recipient label enabled. Side previews now size each label to its rendered text and center the icon and visible labels as a block. Keep the same label spacing on both sides. Existing publication and reply hold applies.

- Focused mocked Lua 5.1 suite passed 132/132 (_releases/betas/1.34.12-beta2-focused.txt), including the recipient-only mirrored preview. Preflight compiled 66 modules and passed the audit for all 11 client locales.
- Built _releases/betas/BuffTap-1.34.12-beta2.zip, 169 files, 8,352,569 bytes, SHA-256 1321a9bea5e65251ae4e802a48865a300d014665189412f0094bd4b7b5e76c4a. Receipt _releases/betas/BuffTap-1.34.12-beta2-receipt.json. Copied to C:/OneDrive/Documents/ChatGPT/BUFFTAP - WoW Forever/BuffTap-1.34.12-beta2.zip and verified hash and ZIP integrity. Laptop sync and live rendering remain unverified. No install, publication or reply.

## 1.34.12-beta1 Jonexe beta (Codex)

- Add optional Righteous Fury dungeon tank gating and left/right reminder text. Defer the background. Owner requested a OneDrive beta and a hold on publication and replies.

- Focused mocked Lua 5.1 suite passed 486/486 (_releases/betas/1.34.12-beta1-focused.txt), including role loss at click, dungeon-only gating, side anchors, preview layout, and attached rows. Preflight compiled 66 Lua modules and audited all 11 client locales. Recent GitHub issues reviewed with none related.
- Built _releases/betas/BuffTap-1.34.12-beta1.zip, 169 files, 8,352,405 bytes, SHA-256 c4b5c1d443b498333dfe2684c681c8be1d819b5b6eb18618290f330027fed153. Receipt _releases/betas/BuffTap-1.34.12-beta1-receipt.json. Copied to C:/OneDrive/Documents/ChatGPT/BUFFTAP - WoW Forever/BuffTap-1.34.12-beta1.zip and verified the same SHA-256 and ZIP integrity. Laptop sync, live role availability and in-game layout remain unverified. No installation, publication or reply.

## Jonexe suggestions triage (Codex)

- Reviewed the 1.34.11 working tree. Righteous Fury is an opt-in Paladin self buff. A dungeon tank condition fits on its row. Read explicit role assignment rather than the existing role guess, which can infer tank from Righteous Fury itself. Verify queued and premade dungeon role availability and recheck eligibility before use.
- Left/right text fits the existing Buff reminder > Visible labels > Position selector. Shared anchoring already serves live and preview. Check attached Click icons, upcoming buffs and single-label layouts. An optional background belongs in Layout and needs dynamic bounds for visible labels and icon. No code change or public reply.
