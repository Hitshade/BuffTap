# Archived handoff entry: 1.37.0-beta8

## 1.37.0-beta8 third-review fixes, small cards only, Minimal color (Claude, 2026-12-30)

- **Both beta7 reviews compared** (`_briefs/066-1.37.0-beta7-third-review/`): GPT 6 new findings (GPT-22 to 27: 2 High, 2 Medium, 2 Low) plus the rest of GPT-18. Antigravity none.
- **Fixed:** GPT-22 `placed` stores what the card shows and `doing(b)` must match before a button takes the mouse, quiet state included. GPT-23 every card in use is in `owned`, `purge` clears all of them after a failed draw, art and word keys are set only when drawing is done. GPT-24 a refused font is retried after 5 seconds and has its own cache key. GPT-25 `+N` label and light band stop with the motion setting, label fades in from zero. GPT-18 Minimal line boxes no longer intersect (painted cards keep 1.4 line boxes on purpose; only the boxes overlap). GPT-26 card handle follows the screen size. GPT-27 Cancel restores raw group frame values. Weak tests named by GPT were tightened and checked against deliberately broken code.
- **Not changed:** GPT's cost note on repeated geometry writes (bounded, no measured problem).
- **Owner requests:** sweep always clears clockwise, on cards and for the icon's expiring-buff swipe (stable used reverse there). `cardLarge` replaces `showReminder` on the Cards page: off means small cards only, the current reminder first. Cards ignore `showReminder` (`B:ReminderShown`). `cardColor` for Minimal.
- **Tests:** 9,609 focused passes, 0 failures, 53 module runs on the final source, mocked Lua 5.1 (shared base tests are counted in each run). Log `docs/reviews/1.37.0-beta8-focused.txt`. Locale audit passed at 2,330 keys. Full suite NOT run (beta). Nothing in beta8 has been seen in the game.
- **GitHub issues:** GPT found none open the same day.
- **Next review round:** `_briefs/067-1.37.0-beta8-fourth-review/` has `GPT-PROMPT.md`, `ANTIGRAVITY-PROMPT.md`, shared facts and `beta7-to-beta8.diff`. Antigravity may stop early (weekly allowance).
- **Package:** `_releases/betas/BuffTap-1.37.0-beta8.zip`, 258 files, 16,288,032 bytes, SHA-256 `0acb4ebe96da43f291b8626d19a63e1363ccb5acde23b7de82ac8a10f3504dc6`. Receipt `_releases/betas/BuffTap-1.37.0-beta8-receipt.json`.
- **Install:** 258 byte-verified files to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`. Backup `_releases/betas/installed-before-1.37.0-beta8-20261230-211938.zip`, receipt `_releases/betas/BuffTap-1.37.0-beta8-installed.json`. WTF and SavedVariables untouched.

