## 1.38.0-beta2 (Codex)

Owner liked beta1's appearance. Features now stays above Patch notes even with every module off. Camping, Nearby, Situational and Combat cleansing use per-character choices. The last three retain party buff requests, /bt gear and ordinary cleanse respectively. Apply and reload tries C_UI.Reload then legacy ReloadUI if unavailable, outside combat and pending swaps. Verify the actual reload and position of localized controls in game. No open issues, recent closed list unchanged.

Mock Lua 5.1 logs in _briefs/085-modular-bufftap/ include beta2-final.txt 2561/2561 and beta2-commands.txt 156/156 overlapping after command help cleanup. All 16 combinations. Preflight 81 Lua files, 2371 keys across 9 locales. No full suite or publication.

_releases/betas/BuffTap-1.38.0-beta2.zip 17158852 bytes, SHA-256 6b27f058f5489ceb8d4205b3189f5900d7adcc265322a6ed8d518799f1bd3bc3. Installed 298 byte-verified files in C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap. Reused _releases/betas/BuffTap-1.38.0-beta1.zip for recovery. WTF untouched. Receipts _releases/betas/BuffTap-1.38.0-beta2-{receipt,installed}.json.

## 1.38.0-beta1 (Codex)

Owner approved development. Character-level module choice, Camping first. No open GitHub issues. Reviewed closed #17, #16, #15, #13 and #9 with comments. Keep B-nayas's sleeping bag behavior (#9) intact when enabled. No issue changes. Mock Lua 5.1 checks passed in _briefs/085-modular-bufftap/ (beta1-focused.txt 1489/1489 before UI polish, beta1-final.txt 1443/1443 afterward including dialog checks in 10 languages). Full suite reserved for release. Preflight 81 Lua, 2361 keys x 9 locales. No live verification or publication.

_releases/betas/BuffTap-1.38.0-beta1.zip 17153591 bytes, SHA-256 142a74f6439fb631e4726c84641b34d6fea6b5cbffbd6472e0d8896291a70ce3. Installed 298 byte-verified files to C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap. Reused _releases/BuffTap-1.37.4.zip for recovery. WTF/SavedVariables untouched. Receipts in _releases/betas/BuffTap-1.38.0-beta1-{receipt,installed}.json.

## Modular BuffTap planning (Codex)

See _briefs/085-modular-bufftap/ for CODEX-AUDIT.md, CODEX-PLAN.md, CLAUDE-PLAN.md and CSV evidence against a488b21. One folder with per-character choices applied on reload. Measure in Forever before adding on-demand loading.

Owner wants a future popup “BuffTap, your way” welcoming players who want just one key to stay buffed, those who want the full toolkit and everyone in between. Existing setups stay as they are, choices are reversible and preferences are kept. Offer “Choose features” and “Keep my setup”. Follow announcement rules at release, no popup in the pilot.

## 1.37.4 stable release (Codex)

Verified 297 files against source. 80 Lua files compiled, locale audit passed. Build receipt _releases/receipts/BuffTap-1.37.4-build.json.

Full tests/run_release.py passed 5,931/5,931 with 0 failures (mock Lua 5.1). Log docs/reviews/1.37.4-full-suite.txt. No open GitHub issues or related recent comments. No live test confirmed.

Pushed main a488b2146c32568f79212bd5d391c10d74b8fa1e and v1.37.4. GitHub release 505681324, asset 979467905 verified by public download SHA-256. CurseForge file 10777825 Processing, Release for 1.60.1 with automatic publication and Embedded LibDBIcon. Receipts _releases/receipts/BuffTap-1.37.4-{github,curseforge}.json. No install or comments.

## 1.37.4-beta1 source preparation (Codex)

After Claude review, addressed findings 1-7. Sound state follows confirmed playback rather than button lifetime. Covers target changes, Nearby displacement, repeated cleanse casts, cooldowns, Warlock movement, notes, log ownership and LibCustomGlow credits. Preserved secure target clearing. No package produced or installed.
- Focused Lua 5.1 mocks 1649 PASS / 0 FAIL, _briefs/084-1.37.4-focused.txt. Imported test_sound_return_1374, test_tracking, test_nearby_cleanse, test_gcd_queue, test_gcd_display, test_revive_refresh_1313, test_card_magic_1372, test_cast_result, test_card_queue_1373, test_buff_alerts_1267, test_combat_cleanse, test_cleanse, test_nearby, test_nearby_retry_1315 and dependencies.
- In game verify consecutive Nearby cleanses with a waiting Fortitude or own cleanse, shared and separate keys, food and weapon reminders across targets, Warlock movement, a genuinely new need sounding, and Shadowform continuity. No evidence yet of a new Shadowform regression.

## BuffTapDemo 1.2 private

Forever install, 2 files verified. No WTF/SavedVariables or stable edits. _curseforge/assets/BuffTapDemo-1.2-installed.json and BuffTapDemo-1.1-local.zip there. Lua 5.1 mock 95+1 passed, 0 failed. Crossfades and icon effects await live check.

## BuffTapDemo 1.1 private recording companion

Installed only the two demo files in Forever, both byte-verified. Receipt and recovery in _curseforge/assets/ as BuffTapDemo-1.1-installed.json and BuffTapDemo-1.0-local.zip. No WTF/SavedVariables or stable changes. Lua 5.1 mock 95 baseline + 1 two-loop test passed, zero failures. Forever Warlock opens, Priest icons close with four then three queued. Live review pending.

## BuffTapDemo 1.0 private recording companion

Fresh separate Forever AddOns/BuffTapDemo install from _curseforge/assets/BuffTapDemo. Both files byte-verified. No prior folder, backup or ZIP. Receipt _curseforge/assets/BuffTapDemo-1.0-installed.json. WTF and SavedVariables untouched. Stable BuffTap unchanged. Lua 5.1 mock 95 baseline + 1 playback test passed, 0 failed (two loops, interruption, combat). Live capture pending. /btdemo toggles, /btdemo 1.25 restarts scaled. Scripted examples only. Never package with BuffTap.

## 1.37.3 stable release (Codex)

Stable ZIP above. 297 files verified, 80 Lua compiled, 9 locale files passed. Build receipt _releases/receipts/BuffTap-1.37.3-build.json.

Owner tested beta1 in game and approved publication. Matched all 297 beta files before promotion. Only version and release text changed for stable. Full tests/run_release.py (mock Lua 5.1) passed 5855/5855, 0 failures. Log docs/reviews/1.37.3-full-suite.txt. No related open issues.

Pushed main d12e4e9a4bf952b43a0e2762a3cce3128f0a9522 and v1.37.3. GitHub release 505617196, asset 979173168 public download SHA verified. CurseForge 10776349 Processing, auto-publish, same ZIP. No comments. Installed stable 1.37.3 into WoW Forever. All 297 files byte-verified, WTF untouched, recovery reused _releases/betas/BuffTap-1.37.3-beta1.zip. Receipts _releases/receipts/BuffTap-1.37.3-{github,curseforge,installed}.json.

## 1.37.3-beta1 local (Codex)

- Final package cdcfbe467fc2a104b3aba8c6baf965e6ba937a0c18782a99322af1fe74604715, 17145689 bytes. Installed from ZIP with 297 files byte-verified. Recovery reused _releases/BuffTap-1.37.2.zip. WTF untouched. Receipts _releases/betas/BuffTap-1.37.3-beta1-{receipt,installed}.json. 80 Lua and 9 locales passed. All nine short-window effect tests passed with 40ms to 1.5s remaining. Unknown timing still falls back to normal effect duration.

- Initial package (dc97e44ac0112b090af7eb619483c288f263785f6f97b12cb9fe8779f0bd9b81, 17145183 bytes) was not installed. Owner asked about fast casts, added short cooldown handling and nine timing checks before final local packaging.

- No open issues. Recent #17, #16, #15, #13 and #9 unrelated. Reproduced a gap with uncertain short cooldowns in priest and druid simulations. Current scan supplies dim, inert cards only. Removed redundant wake margin, kept immediate validation on classified GCD. Full motion carries row into main icon. Personal spell audio checks visible lead. No new settings. User report had a Nearby candidate and a personal alert 12.1s earlier, no proof they were connected.
- Focused modules including tests/test_card_queue_1373.py passed 1158/1158. Simulated binding timing vs v1.37.2 unchanged at 0.00s confirmed, 1.53 vs 1.56s uncertain. No full suite or publication.
