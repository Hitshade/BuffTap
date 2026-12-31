# Archived handoff entry: 1.37.0-beta6

## 1.37.0-beta6 review fixes, Minimal cards, countdown line (Claude, 2026-12-30)

- **Three beta5 reviews compared** (`_briefs/063-1.37.0-beta5-three-way-review/`): GPT 12 findings (1 Blocker, 3 High), Claude 12, Antigravity 4. Most serious: a click could land on a button whose card was still moving, and rows that did not fit left invisible clickable buttons. Every confirmed finding is fixed except the known limits listed in `_briefs/064-1.37.0-beta6-second-review/SHARED-FACTS.md`, which also maps finding to change.
- **Owner decisions:** missing buffs come before supplies and camp. **Follow my buff icon** stays where it is. Never-placed group cleanse frames start beside the self-cleanse icon; existing positions do not move.
- **Owner requests added:** the thin line starts full and shrinks to the left for both uses. New **Minimal** style in the settings window's look, down to 40% size, 50% width and 70% height (`cardHeight`). **Icon settings** and **Frame settings** switch the section below with previews. The popup shows BuffTap, WoW Forever, the player's own class and Minimal (`/bt new` opens it).
- **Tests:** 5,959 focused passes, 0 failures, 48 module runs on the final source, mocked Lua 5.1 (shared base tests are counted in each run). Log `docs/reviews/1.37.0-beta6-focused.txt`. Locale audit passed at 2,330 keys. Full suite NOT run (beta). Minimal checked in an offline sketch only. Nothing in beta6 has been seen in the game.
- **GitHub issues:** last checked the same day for the beta5 review, none open.
- **Next review round:** `_briefs/064-1.37.0-beta6-second-review/` has `GPT-PROMPT.md`, `ANTIGRAVITY-PROMPT.md`, shared facts and `beta5-to-beta6.diff`. Claude does not review this round.
- **Package:** `_releases/betas/BuffTap-1.37.0-beta6.zip`, 258 files, 16,281,850 bytes, SHA-256 `441dff99cab62777f1f37baa27ef065c6c127ab521770cb28470fd07d199f52c`. Receipt `_releases/betas/BuffTap-1.37.0-beta6-receipt.json`.
- **Install:** 258 byte-verified files to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`. Backup `_releases/betas/installed-before-1.37.0-beta6-20261230-203925.zip`, receipt `_releases/betas/BuffTap-1.37.0-beta6-installed.json`. WTF and SavedVariables untouched.

