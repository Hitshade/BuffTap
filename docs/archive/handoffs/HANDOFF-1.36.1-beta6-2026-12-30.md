## 1.36.1-beta6 separate icon removed (Claude, 2026-12-30)

- **Owner decision:** the separate Situational icon is gone. Click and remind-only rules show in the Situational window, key rules on the normal BuffTap icon (and in the window), automatic rules just happen with a short line.
- `PlaceIcon.lua` is replaced by `PlaceButton.lua` (shared secure-button code). `UpdatePlaceIcon` is now `UpdatePlaceOffers`. Rules keep the stored `how="icon"`, shown as "Click it in the window", so 1.36.0 rules carry over. `placeWindow` defaults to on; it still needs Situational enabled. "Name under the icon" is removed. With the window off, the page says click rules have nowhere to show.
- Move reminders has a placeholder for the window. `/bt here` turns Situational on if it was off.
- **Key label (owner feedback):** "W-" is now "Wheel" with an arrow. The row tooltip gives the full key name.
- **Fixed from earlier betas:** the window options' last row was drawn below the page, over the footer; the window position could skip a new character's starter layout.
- **Credit:** drewwww7460 (CurseForge comment) is thanked in all three notes for inspiring the Nearby choices.
- **Before publishing:** `docs/CURSEFORGE-DESCRIPTION.md` line 46 and the live page still describe "the separate Situational icon".
- **Tests:** 1,973 distinct focused checks passed, 0 failed. Locale audit passed at 2,276 keys. Lua 5.1 mock only; no full suite and no live client check.
- **Package:** `_releases/betas/BuffTap-1.36.1-beta6.zip`, 181 files, 8,952,811 bytes, SHA-256 `a2d0f6693c4ff09ed2abe67420e5351bacb48913a9871a5c054abae0d2d6a44b`. Installed to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`, 181 files byte-verified, WTF and SavedVariables untouched. Backup `_releases/betas/installed-before-1.36.1-beta6-20261230-120547.zip`. Receipts: `BuffTap-1.36.1-beta6-receipt.json`, `BuffTap-1.36.1-beta6-installed.json`. No commit, push or publication.
- **Live checks:** click rules appear in the window after `/reload` without setup; bottom card of the Situational page fits; Move reminders placeholder; Wheel label and arrow; then the beta5 list (except the icon item).
