# Archived handoff entry: 1.37.0-beta7

## 1.37.0-beta7 second-review fixes and new card motion (Claude, 2026-12-30)

- **Both beta6 reviews compared** (`_briefs/064-1.37.0-beta6-second-review/`, `gpt/REPORT.md` and `antigravity/REPORT.md`): GPT 9 new findings (GPT-13 to 21: 5 High, 3 Medium, 1 Low) and 5 beta5 items marked Partly. Antigravity 1 Low (F5, same as GPT-17). Owner: fix everything, no consensus needed.
- **Fixed:** GPT-01/02/13/14 one mouse gate (`assertClicks`) after every draw and every independent update, including the pet food button, and fail closed. GPT-15 changes snap after half a second of constant change until calm for one second. GPT-11 projected consumables keep the aura wake. GPT-12/16 words re-measured on new font file or screen; missing game fonts named. GPT-17/F5 corners clamped. GPT-18 two-line fit. GPT-09/20 one capped scale for art and clicks (`CardScale`). GPT-21 style override restored after errors. GPT-19 see next line.
- **Group cleanse default:** `combatCleanseGroup` is saved as `false` for everybody, so "never used" cannot be recognised in older profiles. Only new profiles carry `combatGrid.fresh` and start beside the self-cleanse icon. All older profiles keep 240,-140 until moved or **Reset frames** is used. This replaces the beta6 rule.
- **Motion:** patch from `_briefs/065-card-animation-fix/` applied, plus slight overshoot, a band of light on the new large card and a fading +N label. Checked in an offline sketch only.
- **Tests:** 6,122 focused passes, 0 failures, 49 module runs on the final source, mocked Lua 5.1 (shared base tests are counted in each run). Log `docs/reviews/1.37.0-beta7-focused.txt`. Locale audit passed at 2,330 keys. Full suite NOT run (beta). Nothing in beta7 has been seen in the game.
- **GitHub issues:** GPT found none open the same day.
- **Next review round:** `_briefs/066-1.37.0-beta7-third-review/` has `GPT-PROMPT.md`, `ANTIGRAVITY-PROMPT.md`, shared facts and `beta6-to-beta7.diff`.
- **Package:** `_releases/betas/BuffTap-1.37.0-beta7.zip`, 258 files, 16,285,337 bytes, SHA-256 `dc6261213c6b938908ab2c0a21f79a58bac48d607a15efd1a919391d7de7ddab`. Receipt `_releases/betas/BuffTap-1.37.0-beta7-receipt.json`.
- **Install:** 258 byte-verified files to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`. Backup `_releases/betas/installed-before-1.37.0-beta7-20261230-205937.zip`, receipt `_releases/betas/BuffTap-1.37.0-beta7-installed.json`. WTF and SavedVariables untouched.

