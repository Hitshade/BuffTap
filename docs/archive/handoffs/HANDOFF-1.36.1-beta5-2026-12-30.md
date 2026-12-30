## 1.36.1-beta5 window behavior and shared look (Claude, 2026-12-30)

- Owner requests after seeing beta4 in game:
  - **Shared look:** the Situational window follows Nearby's scale, rows, width, background, text, title bar, layer and animation settings. Position and lock stay separate. Nearby-only: button side, cast result, idle text, keep open in combat.
  - **Only when something is ready** (`placeWindowAuto`, default on): hidden while no rule is ready. `/bt here` says so in chat when nothing shows.
  - **Replaces the separate icon** while on. Queue rules keep the main reminder and are still listed. Applied changes (automatic, or by the BuffTap key) show as a line at the bottom for four seconds.
  - Nearby's title is now "Nearby".
  - Target page: Target and Nearby checkbox columns side by side, headings aligned. Nearby stays usable when Target is off, because it also filters group offers.
- **Tests:** 1,808 distinct focused checks passed, 0 failed (window, places, fishing, Nearby, Target page, profiles, settings search, options, layout). Locale audit passed at 2,284 keys. Lua 5.1 mock only; no full suite and no live client check.
- **Package:** `_releases/betas/BuffTap-1.36.1-beta5.zip`, 181 files, 8,956,223 bytes, SHA-256 `9379066cd6bf9cdaac9d50d431800e747969a01de4cbcb8e5e4812d64575616e`. Installed to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`, 181 files byte-verified, WTF and SavedVariables untouched. Backup `_releases/betas/installed-before-1.36.1-beta5-20261230-114930.zip`. Receipts: `BuffTap-1.36.1-beta5-receipt.json`, `BuffTap-1.36.1-beta5-installed.json`. No commit, push or publication.
- **Live checks:** Target page columns including the Target heading (it was missing in the owner's beta4 screenshot, cause not found; now shown explicitly); window appears and leaves by itself; icon absent while the window is on; automatic swap line; change Nearby's scale, width and rows and watch both windows.
