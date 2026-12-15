# Archived HANDOFF entries: 1.33.0-beta7 to beta11 (rolled 2026-12-14)

## 1.33.0-beta11 checkboxes, Blessings under Class buffs (2026-12-14)

- Owner: no separate Blessings switch; the highlighted toggle buttons felt out of place, use labels and checkboxes. `GroupCheck.lua`: `CHECKS`/`CHECK_DEFAULTS` drop `blessings`, the Blessings column follows `checks.buffs`; `f.toggles` are five `UICheckButtonTemplate` checkboxes (`visualCompact`, `T.Check`) at y -41 laid out by label width; content starts at y -66.
- Tests: card/window test drives the checkboxes (5 toggles, Flask on, Elixirs off); `blessings=false` lines dropped. Focused checks only: Group check, translation gaps, settings finder **584 PASS / 0 FAIL** (after fixing one test that turned Class buffs off) (`docs/reviews/1.33.0-beta11-focused.txt`). No locale changes. Not verified in the live client.
- Version 1.33.0-beta11; PatchNotes item 5, CHANGELOG and RELEASE-NOTES updated.
- Package: `_releases/betas/BuffTap-1.33.0-beta11.zip`, 169 files, 8,302,979 bytes, SHA-256 `b6d5979254c8e9ffbcfa449788c88d8f1f3f564d727981296f6fe9a549cef0a7`. Preflight PASS (66 Lua modules, 10 patch notes, 1,903 locale keys).
- Installed to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`, 169 byte-verified files. Backup `_releases/betas/installed-before-1.33.0-beta11-20261214-164237.zip`; receipts `_releases/betas/BuffTap-1.33.0-beta11-receipt.json` and `-installed.json`. WTF/SavedVariables not touched.

## 1.33.0-beta10 checks in the window, table party view (2026-12-14)

- Owner: move the check toggles into the window (dry runs without elixirs), make the party view like the raid view, expand the report; no mock-up this time.
- `GroupCheck.lua`: `f.toggles` (6 segment buttons at y -42, `CHECKS` order, "Auras" label for the party toggle) drive `SetGroupCheckCheck`; content starts at y -70. All modes use the 592 px table (`DrawGroupCheckBuffRows`); group tags only in raids; parties get a "Party effects" strip with warnings; empty state reused. Removed the 444 px list rows/headers and `playerTooltip`, and the unused `f.filter`. Footer names unavailable players in parties too. `REPORT_LINES` 6 to 8.
- `Options.lua`: Group check card pills removed (card 70 units); `SettingsFinder.lua` drops `helpers.coverageChecks`. Locales: "Auras" added; the six pill help strings and "Party auras" removed (1,903 keys).
- Tests: solo/sample test uses the table (no tags in party), raid height bound 470, report bounds 9 lines; card test now drives the window toggles (Flask on, Elixirs off removes the elixir row). Focused checks only: Group check, translation gaps, settings finder **584 PASS / 0 FAIL** (`docs/reviews/1.33.0-beta10-focused.txt`). Not verified in the live client.
- Version 1.33.0-beta10; PatchNotes items 1 and 5, CHANGELOG and RELEASE-NOTES updated.
- Package: `_releases/betas/BuffTap-1.33.0-beta10.zip`, 169 files, 8,302,801 bytes, SHA-256 `c515baf80de993f1284792608f41d91ebff714734ff1a41108ac094487ba1a1e`. Preflight PASS (66 Lua modules, 10 patch notes, 1,903 locale keys).
- Installed to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`, 169 byte-verified files. Backup `_releases/betas/installed-before-1.33.0-beta10-20261214-163636.zip`; receipts `_releases/betas/BuffTap-1.33.0-beta10-receipt.json` and `-installed.json`. WTF/SavedVariables not touched.

## 1.33.0-beta9 Forever effect scope and blessing counts (2026-12-14)

- Owner: "this is a FOREVER client"; verify, then fix both blessing issues. Evidence from Forever DB2 build 1.60.1.70425 via wago.tools, saved in `research/forever-aura-scope-1.33.0.md` (root allowlist ignores it; `git add -f` when committing): Trueshot, Moonkin, Leader of the Pack (Effect 65) and Battle Shout (target 56) are raid-wide; paladin auras, Blood Pact (Effect 35) are party; totems mixed. Blessing of Light learnable (19977-19979, Greater 25890); Salvation/Mass Salvation are not blessings; Sanctuary has no name row (removed). This corrects the earlier vanilla-based review entry below.
- `GroupCheck.lua`: `scope="raid"` on shout/trueshot/moonkin/pack; `GroupCheckPartyStrip(members,ctx,scope)`; raid view draws `f.raidLabel`/`f.raidStrip` above the cells; cells use "party". Blessing column "Blessings": kinds counted per player (Might/Wisdom/Kings via catalog coverage, Light via `LIGHT_IDS`+names), `blessingNeed(class,providers)` = min(paladins, suitable kinds), `providers.paladins`/`kingsSeen` (two-pass), have/need in rows, list gap text and report "(1/3)". Samples carry have/need. Locales: "Raid-wide effects" added, unused "Blessing" removed (1,909 keys).
- Tests: blessing test now one paladin; new test for Light/Salvation/paladin count/Kings re-read/report; raid test checks the raid-wide line, no raid effects in cells, and blessing fractions. Focused checks only: Group check, translation gaps, settings finder **584 PASS / 0 FAIL** (`docs/reviews/1.33.0-beta9-focused.txt`). Not verified in the live client; one-blessing-per-paladin stacking not verified live.
- Version 1.33.0-beta9; PatchNotes item 3 replaced (the stale "click a count" text), CHANGELOG and RELEASE-NOTES updated.
- Package: `_releases/betas/BuffTap-1.33.0-beta9.zip`, 169 files, 8,306,054 bytes, SHA-256 `c456f71d0e28b6f96df9447b0508c01d01762ed14ef8f6579fe6674ff2331e38`. Preflight PASS (66 Lua modules, 10 patch notes, 1,909 locale keys).
- Installed to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`, 169 byte-verified files. Backup `_releases/betas/installed-before-1.33.0-beta9-20261214-162656.zip`; receipts `_releases/betas/BuffTap-1.33.0-beta9-receipt.json` and `-installed.json`. WTF/SavedVariables not touched. Older beta1-beta6 entries rolled to `docs/archive/handoffs/HANDOFF-1.32.14-to-1.33.0-beta1-2026-12-14.md`.

## Group check party-effect and blessing review (2026-12-14, read-only)

- Owner accepted the beta8 raid layout and asked for a review of raid-wide vs party auras and the Blessing check. No code changed.
- Party effects (`PARTY_EFFECTS`): Battle Shout, paladin auras, totems, Trueshot, Moonkin, Leader of the Pack, Blood Pact and Vampiric Embrace are all party (raid subgroup) scoped in vanilla rules, so showing them per group is correct. No raid-wide aura is missing from the list.
- Blessing finding 1 (false gap): the Blessing column only counts Kings, Might and Wisdom (`coverageKeys` bom/bow/bok + greater). A player whose only blessing is Salvation, Light or Sanctuary is reported missing a Blessing.
- Blessing finding 2 (weak check): "has at least one blessing" cannot see a player with 1 blessing when 3 paladins are present. Proposed: expected count = min(readable paladins, 4) per player, shown as "Missing blessings" with "1/3"; owner decision pending.
- Report shows at most 6 lines plus "+n more"; consumable lines can be cut in raids (owner not yet asked).

## 1.33.0-beta8 aligned group tags (2026-12-14)

- Owner tested beta7: names lined up, asked for the group numbers to line up too. `GroupCheck.lua`: each name cell is now a name fontstring (width from the widest missing player's name) plus a separate `G<n>` tag fontstring at a fixed offset (`piece.tag`), shared by every row.
- Tests: raid test asserts every tag in a column shares one x across the Flask and Fortitude rows. Focused checks only, per owner: Group check module **114 PASS / 0 FAIL** (`docs/reviews/1.33.0-beta8-focused.txt`). No new strings. Not verified in the live client.
- Version 1.33.0-beta8; CHANGELOG raid bullet updated; RELEASE-NOTES heading.
- Package: `_releases/betas/BuffTap-1.33.0-beta8.zip`, 169 files, 8,303,865 bytes, SHA-256 `2416809654fb3fb6b406dedd9e11ceb7a645e4b7793b023517f0e4ab576c20d8`. Preflight PASS (66 Lua modules, 10 patch notes, 1,909 locale keys).
- Installed to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`, 169 byte-verified files. Backup `_releases/betas/installed-before-1.33.0-beta8-20261214-161406.zip`; receipts `_releases/betas/BuffTap-1.33.0-beta8-receipt.json` and `-installed.json`. WTF/SavedVariables not touched.

## 1.33.0-beta7 raid view polish (2026-12-14)

- Owner tested beta6: "so close"; group boxes clipped their text ("4 missi…", "No paladin a…") and expanded name lists did not line up. (Rings over the header were from the owner's mouse addon, not BuffTap.)
- `GroupCheck.lua`: cell count fontstring 72 px; cell height 44; warning measured against the room beside the effect icons and shortened to "No aura" only when needed, full warnings in the cell tooltip (`cell.warnings`). Buff rows place each missing player in fixed columns shared by all rows (`row.pieces`, width from the widest "Name G8"); `row.listText` keeps the plain list. Locale: "No aura" (1,909 keys).
- Tests: raid test checks count width, warning fallback (group 3 short, group 6 full) and column alignment within the expanded Flask list and across rows (Fortitude over Flask). Focused checks only, per owner: Group check, translation gaps, settings finder **583 PASS / 0 FAIL**, then Group check module rerun with a cross-row column check **114 PASS / 0 FAIL** (`docs/reviews/1.33.0-beta7-focused.txt`). Not verified in the live client.
- Version 1.33.0-beta7; CHANGELOG raid bullet updated; RELEASE-NOTES heading.
- Package: `_releases/betas/BuffTap-1.33.0-beta7.zip`, 169 files, 8,303,713 bytes, SHA-256 `d3ebe5044ddae5eee853aaf38b603f0f4f320841d8f8708b91f472598fee65c8`. Preflight PASS (66 Lua modules, 10 patch notes, 1,909 locale keys).
- Installed to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`, 169 byte-verified files. Backup `_releases/betas/installed-before-1.33.0-beta7-20261214-161053.zip`; receipts `_releases/betas/BuffTap-1.33.0-beta7-receipt.json` and `-installed.json`. WTF/SavedVariables not touched.

