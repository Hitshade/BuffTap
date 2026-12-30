## 1.36.0-beta15 reminder fallback, ownership and Korean search (Claude, 2026-12-29)

- Task: findings 1 and 2 of `_briefs/039-1.36.0-beta14-codex-review/REPORT.md` and the koKR search title. Findings 3 to 7 were left alone as instructed.
- **Fallback:** a rule the main button can't run no longer claims its effect, so a lower rule on the separate icon takes over and unrelated rules still get their turn. Retried after 10, 20, 40, then every 60 seconds. Normal priority returns when it works. A use that is settling keeps its turn.
- **Ownership:** an offer counts only while it can be clicked. Casts, channels, a blocked driver and failed arming release it; an active effect or a settling use does not. A rule waiting behind a class buff on the main button keeps its place.
- **Behavior change:** everyday click-only consumable icons were exempt from the hold (`ValidateConsumable`). They now follow it, so two reminders never offer the same effect.
- **koKR:** the mismatch was in the search code, not the translation or the test. `%s` matches byte A0 in the test's C runtime, and the title has that byte inside a letter. Whether the game's Lua does the same is unknown.
- **Owner request:** Situational now says it is optional fine-tuning and that everyday pages cover normal buffing (empty rule editor, switch tooltip, introduction, all notes, description draft). Nine locales translated.
- Codex's rewritten notes and description are carried forward. Only versions, the changelog lines about these fixes and the fine-tuning lines changed. rowdy82 credit and older entries kept.
- 12 new Situational tests for the fixes, plus one for the wording; 11 of the 12 fail against the beta14 source. The mocked game has to be sent the ready and channel events by hand, so native event timing is **not** verified.
- Needs a live check: the main button through mounting, taxi and combat; a channel (fishing) ending with a rule waiting; an everyday click icon next to a Situational rule for the same effect; wheel, key and macro input.
- Focused mocked Lua 5.1 checks: 2,774 distinct checks passed, zero failures, including all of `test_search_languages_1325.py`. Locale audit passed. Log `docs/reviews/1.36.0-beta15-focused.txt`. Full suite not run.
- ZIP `_releases/betas/BuffTap-1.36.0-beta15.zip`, 179 files, 8,888,747 bytes, SHA-256 `5cf969ed5201b7602a70eccc93f7c9574b3918bb750bec22cae94892a2ecf5ce`. Receipt `_releases/betas/BuffTap-1.36.0-beta15-receipt.json`.
- Install (the owner asked for it after the task said not to): over beta14 in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`, all 179 files byte-verified. Backup `_releases/betas/installed-before-1.36.0-beta15-20261229-200128.zip`. Install receipt `_releases/betas/BuffTap-1.36.0-beta15-installed.json`. WTF and SavedVariables untouched. GitHub issues checked: one open (17).

