# Archived handoff entries, rolled verbatim from docs/HANDOFF.md

## Review of 1.36.0-beta7 (Claude, 2026-12-29)

- Verdict: hold. Reviewed the uncommitted beta7 tree against packaged beta6. Report and probes: `_briefs/037-1.36.0-beta7-claude-review/`. No code or tests changed.
- Codex's three gear identity fixes work. New problems: a swap that never happens blocks its slot permanently, empty slots get nothing, `/bt gear` restores one slot per press, identical copies are refused, and food is offered twice after a click. Three CHANGELOG lines are out of date.
- Reran six focused modules on beta7 with zero failures; locale audit passed. Full suite not run. `C_Item.GetItemGUID` still needs a live check, because every gear rule now depends on it.

## 1.36.0-beta7 Situational recovery and reminder handoff (Codex)

- Addressed the gear and handoff findings in `_briefs/036-1.36.0-beta6-codex-review/REPORT.md`. Original and pending request survive a late swap. Restoration requires matching copy identities at selection and settlement. Unknown GUIDs, indistinguishable links, empty slots and older unidentified records are left for manual handling. Test Forever's ItemLocation support and exact link equip in the client.
- Only a visible, armed Situational item takes over its regular reminder. Dismissal, stealth, unavailable secure actions, and an item waiting behind another reminder release ownership. Cooldown or dismissal does not block an eligible alternative with the same effect. Explicit manual consumable clicks remain independent.
- Focused mocked Lua 5.1 checks: 1,522 passed, 0 failed (112 Situational). Log `docs/reviews/1.36.0-beta7-focused.txt`. Locale audit and Lua preflight passed. Full release suite and in-game beta7 checks have not run. GitHub issue 17 remains open.
- Package: `_releases/betas/BuffTap-1.36.0-beta7.zip`, 176 files, 8,446,138 bytes, SHA-256 `d5025995f07287c4850addd3b4f84fba7182749da88daa1a6b491af7c96067ca`. Build receipt `_releases/betas/BuffTap-1.36.0-beta7-receipt.json`. Installed over 1.36.0-beta6 in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`. The installed TOC reports beta7, and all 176 files were byte-verified. Backup `_releases/betas/installed-before-1.36.0-beta7-20261229-172650.zip` passed CRC verification. Install receipt `_releases/betas/BuffTap-1.36.0-beta7-installed.json`. WTF and SavedVariables were not touched.

## Situational page plan and mock-up (Claude, 2026-12-29)

- Owner reopened Situational and asked for a plan covering place gear, optional automatic equipping, riding gear, consumables, Fear Ward and custom items, all editable from one page. Plan `_briefs/029-situational-page-plan/PLAN.md`, interactive mock-up `mockup.html` beside it. Inspected `24a6488`.
- Design: one rule list (What, Where, When, How, Who). How is Situational icon (default, separate from the BuffTap key), BuffTap queue, Automatic (gear only) or Remind only. Supersedes the narrower advice in briefs 020 and 025.
- **Live check passed (owner, 2026-12-29):** `C_Item.EquipItemByName(12846,14)` from an 8 second `C_Timer` equipped the Argent Dawn Commission without a click while mounted, and a second test restored the previous trinket by its saved item link, so Automatic is possible on Forever.
- Forever has no biome API; use game area lists by ID. Enemy-based rules stay out.
- No addon code, tests, package or install changed by the plan itself. Mock-up clicked through in a browser only. Open: owner approval, whether restoring a use-effect trinket starts a cooldown, and whether combat potions stay off the queue.

