## 1.35.0-beta1 Promotion from 1.34.16-beta9 (Claude)

- Owner approved the move to 1.35. Runtime code is the same as `1.34.16-beta9` apart from the version. All 1.34.16 beta notes now sit under 1.35.0, and the in-game title changed. 1.34.16 will not be released.
- Prepared the Antigravity prompt and diffs in `_briefs/023-1.35.0-beta1-antigravity-review/`. Report goes to `_briefs/024-1.35.0-beta1-antigravity-review.md`.
- **Before the final build:** act on required findings, recheck GitHub issues, finish the live checks listed under beta6 to beta9, update all three release notes, then one clean `tests/run_release.py` pass on the final source. Publication needs separate owner approval.
- Focused mocked Lua 5.1 readiness, supplies, search and layout checks passed 549 with zero failures. Log `docs/reviews/1.35.0-beta1-focused.txt`. Profiles, onboarding, localization, search terms and class helper modules also passed. Full suite not run.
- Preflight compiled 66 Lua files and passed the 11-client-locale audit. Beta ZIP `_releases/betas/BuffTap-1.35.0-beta1.zip`, 169 files, 8,365,830 bytes, SHA-256 `591cab4a16070f896c58bf0c6791a03ba9356fc418aedaa3ea541adc333104ca`. Receipt `_releases/betas/BuffTap-1.35.0-beta1-receipt.json`. Not committed or published.
- Installed `1.35.0-beta1` over 1.34.16-beta9 in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`. Verified all 169 files byte-for-byte. Backup `_releases/betas/installed-before-1.35.0-beta1-20261228-235220.zip`. Install receipt `_releases/betas/BuffTap-1.35.0-beta1-installed.json`. WTF and SavedVariables were not touched.

## 1.34.16-beta9 Per-item Everywhere and alignment (Claude)

- Each Supplies row has an Everywhere box (`supplySettings[key].anywhere`). Outside resting areas the icon, count and tooltip include only ticked items. Default on for `auto:` rows, off for the rest, including rows saved by older versions. Outside towns still shows all and locks the boxes without changing them. Supplies off, snooze, mounted and combat rules are unchanged.
- From the owner's beta8 screenshots: even 33 px pitch, shared right edge and a divider on the Hunter card; Supplies headers centered on their fields; an open row tooltip now refreshes when its count settles ("Carried: ?" beside "Out of stock"). The screenshots confirm the Hunter pointer and Soul Shard row render in the live client.
- Focused mocked Lua 5.1 readiness, supplies, search and layout checks passed 549 with zero failures. Log `docs/reviews/1.34.16-beta9-focused.txt`. Profiles, onboarding, localization, search terms, class helper, inspector, elixir, reload and Warlock stone modules also passed. Full suite not run. No new GitHub check.
- Live checks pending: earlier list, the new column's fit, and Everywhere reminders away from town.
- Preflight compiled 66 Lua files and passed the 11-client-locale audit. Beta ZIP `_releases/betas/BuffTap-1.34.16-beta9.zip`, 169 files, 8,365,843 bytes, SHA-256 `6f7ebccdb218505c4d5e2dffe4af7a9d4012d8f75a4ce84ac0d0a6f139c23420`. Receipt `_releases/betas/BuffTap-1.34.16-beta9-receipt.json`. Not committed or published.
- Installed `1.34.16-beta9` over beta8 in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`. Verified all 169 files byte-for-byte. Backup `_releases/betas/installed-before-1.34.16-beta9-20261228-234626.zip`. Install receipt `_releases/betas/BuffTap-1.34.16-beta9-installed.json`. WTF and SavedVariables were not touched.

## 1.34.16-beta8 Warlock Soul Shard tracking (Claude)

- Owner approved. `supplyShards`, Warlock-only and default off, adds the `auto:shards` row to Supplies (warn below 3, want 10). It never changes `suppliesEnabled`, and a hand-tracked shard row takes precedence. Onboarding text now names the switch. Reagent tracking for other classes stays deferred pending Reagent Economy detection.
- Focused mocked Lua 5.1 readiness, supplies, search and layout checks passed 544 with zero failures. Log `docs/reviews/1.34.16-beta8-focused.txt`. Profiles, onboarding, localization, search terms, class helper, shields/inspector and Warlock stone modules also passed. Full suite not run. No new GitHub check.
- Live checks pending: the beta6 list, both Supplies switches' layout, and shard counts after creating or using a stone.
- Preflight compiled 66 Lua files and passed the 11-client-locale audit. Beta ZIP `_releases/betas/BuffTap-1.34.16-beta8.zip`, 169 files, 8,364,035 bytes, SHA-256 `583ba2490350aab3e20bdafc09ca779fd099086212febf40cf224429274a4483`. Receipt `_releases/betas/BuffTap-1.34.16-beta8-receipt.json`. Not committed or published.
- Installed `1.34.16-beta8` over beta6 in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`. Verified all 169 files byte-for-byte. Backup `_releases/betas/installed-before-1.34.16-beta8-20261228-232715.zip`. Install receipt `_releases/betas/BuffTap-1.34.16-beta8-installed.json`. WTF and SavedVariables were not touched.

## 1.34.16-beta7 Pet and tracking pointer to Supplies (Claude)

- At the owner's request, added a Hunter-only row under Pet and tracking with an Open Supplies button, matching the Warlock Open Weapons row. It opens the page and changes no setting. The Hunter card is taller to fit.
- Reviewed other classes for the same pass. Proposed, not implemented: Warlock Soul Shard row in Supplies, because pet and stone reminders go silent at zero shards. Group-buff and recovery reagents stay deferred, since Reagent Economy can waive them and its state is not verified as readable.
- Focused mocked Lua 5.1 readiness, supplies, search and layout checks passed 541 with zero failures. Log `docs/reviews/1.34.16-beta7-focused.txt`. Search terms, class helper, onboarding and localization modules also passed. Full suite not run. The beta6 live checks still apply, plus the new row's layout. No new GitHub check this turn.
- Preflight compiled 66 Lua files and passed the 11-client-locale audit. Beta ZIP `_releases/betas/BuffTap-1.34.16-beta7.zip`, 169 files, 8,361,541 bytes, SHA-256 `bbe7c1d920c92c3d02f1fe377a5893d72af0120dced9953a472abbe27c57c09e`. Receipt `_releases/betas/BuffTap-1.34.16-beta7-receipt.json`. Not installed, committed or published. WTF and SavedVariables were not touched.

