## 1.36.1-beta7 Situational page cleanup (Claude, 2026-12-30)

- Owner feedback on a beta6 screenshot: the page needed cleanup, and **Useful here** went unnoticed because nothing said it was empty.
- **Useful here** is now a titled section under Your rules with "Suggestions: N" or a disabled "Nothing extra fits right now". Recounted every two seconds while the page is open (`UpdatePlaceUseful`), so target and bag changes show.
- **Fixed:** the rule list scrolled underneath the Useful here dropdown with many rules (since beta1).
- Bottom card: Move reminders and Reset position no longer touch, Preview sits beside the sound. The location line uses the full editor width without its own box.
- **Tests:** 757 distinct focused checks passed, 0 failed (Situational, settings search, options, layout); two are new. Locale audit passed at 2,279 keys. Lua 5.1 mock only; no visual render, no full suite and no live client check.
- **Package:** `_releases/betas/BuffTap-1.36.1-beta7.zip`, 181 files, 8,953,786 bytes, SHA-256 `8aebc63c79588a0a37335f6df93487659e9223d6ef1200b583ecf78d253a308e`. Installed to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`, 181 files byte-verified, WTF and SavedVariables untouched. Backup `_releases/betas/installed-before-1.36.1-beta7-20261230-121139.zip`. Receipts: `BuffTap-1.36.1-beta7-receipt.json`, `BuffTap-1.36.1-beta7-installed.json`. No commit, push or publication.
- **Live checks:** page spacing; Useful here empty state; target a Beast or Undead while carrying matching gear and watch the count; more than six rules.
