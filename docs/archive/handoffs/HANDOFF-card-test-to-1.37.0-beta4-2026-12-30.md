# Archived handoff entries: card test 0.2 to 1.37.0-beta4

## 1.37.0-beta4 hairline direction (Claude, 2026-12-30)

- Owner corrected the beta3 request: the hairline should run the other way, not the icon sweep. Sweep restored to the icons' behavior. The line is now anchored at the crest: fills towards the icon for the global cooldown, drains towards the crest for a rebuff. Only `Cards.lua` changed. Everything in the beta3 entry still applies, including the live fight check of the self-cleanse card.
- **Tests:** `test_cards_1370`, `test_combat_cleanse`, `test_combat_expiry` and `test_layout_audit` only, mocked Lua 5.1, 0 failures, log `docs/reviews/1.37.0-beta4-focused.txt`. The wider beta3 run was not repeated. Full suite NOT run (beta). Not seen in the game.
- **Package:** `_releases/betas/BuffTap-1.37.0-beta4.zip`, 258 files, 16,273,313 bytes, SHA-256 `f478039bc74f6322ae13fe68d4b4b78766c238d151f2e8bd3e5f8f2953777ed2`. Receipt `_releases/betas/BuffTap-1.37.0-beta4-receipt.json`.
- **Install:** 258 byte-verified files to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`. Backup `_releases/betas/installed-before-1.37.0-beta4-20261230-200011.zip`, receipt `_releases/betas/BuffTap-1.37.0-beta4-installed.json`. The client was running. WTF and SavedVariables untouched.

## 1.37.0-beta3 self-cleanse card, checked upcoming cards, timer fixes (Claude, 2026-12-30)

- Owner asked for: a combat self-cleanse card, the sweep in the opposite direction, no timer until the large card is in place, and upcoming cards with all the protections the buttons have.
- **Self-cleanse card:** `PaintCleanseCard` in `Cards.lua` creates its regions on the native aura button out of combat. Separate secure button (`combatCleanseCardPool`), click area is a square around the icon only, since it takes clicks all fight. Falls back to the icon if setup fails; reason in `combatCleanseCardError` and Full check-up.
- **Upcoming cards:** `ConsumablesUpcoming` uses `ResolveConsumable`/`ValidateConsumable` with `action.projected` (no item state written, cooldowns up to 1.6 s ignored). `WeaponActionFor` does the same with `hand.upcoming`. The beta2 projection argument is gone. Clickable cards still use the original buttons and their click-time checks.
- **Timer:** `SetReverse` flipped for both uses. `c.moving`/`c.waiting` hold it back until the card has settled.
- **Tests:** focused modules only, mocked Lua 5.1: 3,980 passes, 0 failures over nine parallel runs, log `docs/reviews/1.37.0-beta3-focused.txt`. Locale audit passed at 2,321 keys. Full suite NOT run (beta). Not seen in the game. **The native debuff button must be checked in a real fight.**
- **GitHub issues:** last checked for beta1 the same day, none open.
- **Package:** `_releases/betas/BuffTap-1.37.0-beta3.zip`, 258 files, 16,273,248 bytes, SHA-256 `b98c61e25defea8888fb43adb52b206b44f4a6e76578c01af30be934f726e939`. Receipt `_releases/betas/BuffTap-1.37.0-beta3-receipt.json`.
- **Install:** 258 byte-verified files to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`. Backup `_releases/betas/installed-before-1.37.0-beta3-20261230-195758.zip`, receipt `_releases/betas/BuffTap-1.37.0-beta3-installed.json`. The client was running. WTF and SavedVariables untouched.

## 1.37.0-beta2 upcoming cards and timer (Claude, 2026-12-30)

- Owner asked for upcoming food, elixir and weapon cards, and for a cooldown indicator (icon sweep or a hairline in the frame).
- **Upcoming:** `CollectUpcoming` in `Cards.lua`, called from the `UpdateBuffQueue` wrapper so its wake-ups are scheduled. Uses `ManualConsumableProjection(...,"auto")` and new `WeaponsUpcoming` (`WeaponActionFor` with `hand.upcoming`, which returns before the cooldown and spell checks). Read-only, saves and restores selection state, display-only rows without a button. Clickable cards get places first.
- **Timer:** `setTimer` in `Cards.lua`, large card only. Icon sweep and thin line (`FxTimer.tga`, position per frame in `B.CardLine`). Fills for the global cooldown, drains for the rebuff window. Setting `cardTimer` (both, icon, line, off; default both).
- **Tests:** focused modules only, mocked Lua 5.1: 3,643 passes, 0 failures over eight parallel runs, log `docs/reviews/1.37.0-beta2-focused.txt`. Locale audit passed at 2,318 keys. Full suite NOT run (beta). Line placement checked in an offline render of six frames. Neither feature has been seen in the game.
- **GitHub issues:** last checked for beta1 the same day, none open.
- **Package:** `_releases/betas/BuffTap-1.37.0-beta2.zip`, 258 files, 16,270,819 bytes, SHA-256 `783e449142020eb5cf6abd0ca489056c0bae77f83221a32b37372e5541047493`. Receipt `_releases/betas/BuffTap-1.37.0-beta2-receipt.json`.
- **Install:** 258 byte-verified files to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`. Backup `_releases/betas/installed-before-1.37.0-beta2-20261230-195018.zip`, receipt `_releases/betas/BuffTap-1.37.0-beta2-installed.json`. The client was running. WTF and SavedVariables untouched.

## 1.37.0-beta1 Cards reminder style (Claude, 2026-12-30)

- Owner said "start building cards into BuffTap". New files `CardData.lua`, `Cards.lua`, `CardOptions.lua`, `CardIntro.lua`, loaded after `SoloPolicy.lua`. Small edits: `OptionsRefinement.lua` (tab layout), `SettingsFinder.lua`, `Convenience.lua` (one mover), `Camping.lua`/`Supplies.lua` (no drag in Cards), `CombatCleanse.lua` (follows the stack), `Extras.lua`, `Profiles.lua`, `Onboarding.lua` (tile), `BuffTap.lua` (`/bt new`), nine locales.
- **Rule:** cards only draw. A last `after` hook reads the existing buttons, resizes them at alpha 0 under plain-frame art, and draws. Wrappers mark the stack stale for changes outside a refresh. Icons mode is the default and unchanged. `SetReminderStyle` is the only switch; a `before` hook also handles profile changes.
- Popup uses the owner's wording idea ("By popular demand... The simple icons aren't going anywhere"). Situational's popup waits for a later session; its older tests now set `cardIntroSeen`.
- **Not in this beta:** upcoming food/elixir/weapon rows (`CollectUpcoming`), combat self-cleanse art, waiting-card glow, GCD and rebuff sweeps on cards.
- **Tests:** focused modules only, mocked Lua 5.1: 2,356 passes, 0 failures over eight parallel runs, log `docs/reviews/1.37.0-beta1-focused.txt`. New module `tests/test_cards_1370.py` is imported in `run_release.py`. Locale audit passed. Full suite NOT run (beta). This build has NOT been seen in the game; only the art, motion and out-of-combat clicks were, in the separate card test.
- **GitHub issues:** none open; the latest 12 are closed and none concern reminder style (public API, 2026-12-30).
- **Package:** `_releases/betas/BuffTap-1.37.0-beta1.zip`, 258 files, 16,266,799 bytes, SHA-256 `243bc4264487a39fbc51ba9de3fc7b59b501ac0571b104263602f4e00732a365`. Receipt `_releases/betas/BuffTap-1.37.0-beta1-receipt.json`.
- **Install:** 258 byte-verified files to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`. Backup `_releases/betas/installed-before-1.37.0-beta1-20261230-193943.zip`, receipt `_releases/betas/BuffTap-1.37.0-beta1-installed.json`. The client was running, so it needs a full restart. `BuffTapCardTest` is still installed and can be removed. WTF and SavedVariables untouched.

## Card test 0.2 after first live feedback (Claude, 2026-12-30)

- Owner ran `/cardtest` 0.1 in WoW Forever: all styles look good, half-size textures best at small sizes, medium shading, 90% size, widest cards. Problems: highlight cut through the crest, long names cut off, small-card text sizes differed. Decisions are in plan section 11.
- **Fixed in 0.2:** highlight follows the painted frame; wider cards; one shared small-card text size; names shrink by measured size; automatic half-size textures. `tools/build_card_assets.py` (uncommitted) now also writes and verifies 24 `*Half.tga` copies: 49 PASS, 0 FAIL. Card art is now about 7.6 MB zipped.
- Updated `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTapCardTest`, 75 files, byte-identical to `_briefs/062-notification-cards/card-test/`. The client was running, so it needs a full restart. BuffTap 1.36.1, WTF and SavedVariables untouched.
- **0.3 fix, same day:** 0.2 opened with only the empty panel in the game. Cause: `SetText` ran before the font string had a font. Reproduced in the stub (now enforces that rule), fixed, and reinstalled byte-identical. The same rule applies to the real Cards code and its mock tests.
- **Checked offline only** (Lua 5.1 stub run). 0.3 not yet seen in the game. **Clicks passed live:** the owner reported 45 clicks received and 45 secure actions worked on the alpha-0 button, out of combat. Key presses and combat were not tested.

