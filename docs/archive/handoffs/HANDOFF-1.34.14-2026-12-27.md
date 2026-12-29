# Archived handoff entries (1.34.14)

## 1.34.14 stable (Codex)

- Promote 1.34.14-beta1 after owner in-game acceptance. The first full-suite pass exposed eight invalidly blocked group-spell refreshes. Fixed the selection so the actual group spell rank determines whether it can refresh a stronger aura. The affected Supplies cases and the matching-rank regression passed focused checks. No related open or recent GitHub issue found. Final mocked Lua 5.1 suite passed 4,990 checks with zero failures, docs/reviews/1.34.14-full-suite.txt. The final group-refresh correction was verified in the mocked suite.

- Stable ZIP _releases/BuffTap-1.34.14.zip, 169 files, 8,354,191 bytes, SHA-256 3d32365a6dc18763c49c5bf25c677739c7cfac39891a717cc1ae3ea3d8b798eb. Receipt _releases/receipts/BuffTap-1.34.14-build.json. Preflight compiled 66 Lua files and passed the 11-client-locale audit. Published [GitHub release 1.34.14](https://github.com/Hitshade/BuffTap/releases/tag/v1.34.14) at 8424554eb79f59e66accecab85e5018f2e4c6eaa, release 498849986, asset 948576218. Public ZIP SHA-256 verified. Receipt _releases/receipts/BuffTap-1.34.14-github.json.

- Submitted [CurseForge file 10633329](https://www.curseforge.com/wow/addons/bufftap/files/10633329) as Release for 1.60.1 with automatic publication and Embedded LibDBIcon-1.0. Last observed Under Review. CDN ZIP SHA-256 verified. Receipt _releases/receipts/BuffTap-1.34.14-curseforge.json.
- Replied as Hitshade in Lufia_TM's original stronger-buff report and verified the reply appeared in that thread. Archive _curseforge/archive-replies/reply-Lufia_TM-1.34.14.txt.

## 1.34.14-beta1 stronger party buffs (Codex)

- Wait through verified stronger ranks on party and raid recipients. A confirmed stronger-effect rejection with no verified blocker reuses the ten-second recipient/spell backoff, including with the optional helper off. Reagent group casts use their existing fallback.
- Focused mocked Lua 5.1 checks: 381 PASS, 0 FAIL across test_ranked_buffs_1345, test_helpers, test_cast_retry, test_nearby, test_nearby_retry_1315, and test_group_fallback_1302. Covered stronger-rank expiry, early removal, equal rank, unreadable blocker retry and retry isolation. No matching recent GitHub issue. Live gameplay testing pending.
- Build: _releases/betas/BuffTap-1.34.14-beta1.zip, 169 files, 8,354,003 bytes, SHA-256 295d9bc2773bd7ee93bea148f85c04870e582e2a4d22f61df606e8af33afb6a0. Receipt _releases/betas/BuffTap-1.34.14-beta1-receipt.json. Compiled 66 Lua files and passed the 11-client-locale audit.
- Installed over 1.34.13 in C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap. Backup _releases/betas/installed-before-1.34.14-beta1-20261226-153657.zip. Install receipt _releases/betas/BuffTap-1.34.14-beta1-installed.json. All 169 files byte-verified. WTF and SavedVariables were not accessed. Hold publication and replies.

## Stronger-buff report triage (Codex)

- Reviewed Desktop 1.34.13 at f22287d with existing CLAUDE.md and handoff edits. Lufia_TM reports a group buff suggestion against a stronger active aura. Options.lua and Helpers.lua confirm Conveniences > Everyday helpers > Stop repeated stronger-buff errors suppresses the reminder after the first matched stronger-aura rejection out of combat when enabled. Ranked coverage already has a same-family stronger-buff case in tests/test_ranked_buffs_1345.py.
- Follow-up on f22287d: helperBounce defaults off in Engine.lua. Recommended onboarding offers it. Mocked Lua 5.1 focused run (test_bufftap, test_helpers, test_ranked_buffs_1345, one inline party probe) passed 171 checks. With rank 7 Fortitude active, rank 6 was suggested for a party member only after entering the refresh window. Simulating the stronger-aura rejection left the reminder queued with protection off. With protection on, suppression persisted after removing rank 7 and Restore reminders made rank 6 available again.
- Proposed: wait for a verified stronger aura to expire or disappear. After a specific stronger-aura rejection with no verifiable blocker, use a short per-target, per-spell cooldown, then recheck under normal aura rules. Keep manual dismissal separate. Reporter settings and actual spell pair are unknown. No matching GitHub issue in the recent list. No addon edit, live reproduction or reply.

