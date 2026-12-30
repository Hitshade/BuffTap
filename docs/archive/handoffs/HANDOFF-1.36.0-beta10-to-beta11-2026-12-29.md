## 1.36.0-beta11 Situational banner (Claude, 2026-12-29)

- Owner supplied the banner art. Source, prompt and style reference: `_curseforge/assets/situational-banner/`. The owner's third version is used (`source.webp`; an earlier one is kept as `unused-first-version.webp`). Cropped to 1960x335 at (20,178), scaled to 1024x175 and stored as `Media/BannerSituational.tga` in the same format as the other banners, with the same kind of edge fade.
- Page refitted under a standard-size banner: three visible rules, location on the table's title line, Slot beside the item name, "Also remind me to use it" beside Then.
- No behavior, strings or saved settings changed. Not seen rendered in the game yet; live checks from beta9 and beta10 still apply.
- Focused mocked Lua 5.1 checks: 2,692 distinct checks passed, zero failures. Log `docs/reviews/1.36.0-beta11-focused.txt`. Full suite not run. The koKR title check in `test_search_languages_1325.py` is still open.
- ZIP `_releases/betas/BuffTap-1.36.0-beta11.zip`, 179 files, 8,883,085 bytes, SHA-256 `bcb3bb0a919ee0243fb779e7996ac980d00f9e2f3d64f905a77cfd6a4a92e0f4`. Receipt `_releases/betas/BuffTap-1.36.0-beta11-receipt.json`.
- Install: over beta10 in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`, all 179 files byte-verified. Backup `_releases/betas/installed-before-1.36.0-beta11-20261229-184718.zip`. Install receipt `_releases/betas/BuffTap-1.36.0-beta11-installed.json`. WTF and SavedVariables untouched. GitHub issues checked: one open (17).

## 1.36.0-beta10 Situational page layout and announcement (Claude, 2026-12-29)

- Owner requests: a one-time pop-up for existing players (`PlaceIntro.lua`, `/bt new` to see it again) and a cleaner Situational page. Editor reads If / Then / Afterward, unused parts are hidden, statuses are colored. The owner asked for a fixed scrolling rule table instead of one that grows with the rules.
- Fixed from the owner's beta9 screenshot: the status line said reminders pause while mounted, which is not true for Situational rules.
- Not seen rendered in the game yet. Layout was checked by the mocked layout audit only. Beta9's live checks still apply.
- 11 new strings in nine locales. Locale audit passed.
- Focused mocked Lua 5.1 checks: 2,692 distinct checks passed, zero failures. Log `docs/reviews/1.36.0-beta10-focused.txt`. Full suite not run. The koKR title check in `test_search_languages_1325.py` is still open.
- ZIP `_releases/betas/BuffTap-1.36.0-beta10.zip`, 178 files, 8,464,387 bytes, SHA-256 `f9bf69c45862489e3201500c0b700d06caba8bbde79034571d5332e96c6819b7`. Receipt `_releases/betas/BuffTap-1.36.0-beta10-receipt.json`.
- Install: over beta9 in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`, all 178 files byte-verified. Backup `_releases/betas/installed-before-1.36.0-beta10-20261229-184011.zip`. Install receipt `_releases/betas/BuffTap-1.36.0-beta10-installed.json`. WTF and SavedVariables untouched. GitHub issues checked: one open (17).

