## 1.34.11 stable (Codex)

- Promoting the Mage mana gem reminder and the dedicated Familiar scrolls section with one-at-a-time protection. Full mocked Lua 5.1 suite passed 4,981 checks with zero failures, docs/reviews/1.34.11-full-suite.txt. GitHub issue preflight found no related reports.

- Stable ZIP _releases/BuffTap-1.34.11.zip, 169 files, 8,351,152 bytes, SHA-256 619f45717dd5d1b463304945213c795a838a6fa3b1336d635666bc9507f0ef8c. Receipt _releases/receipts/BuffTap-1.34.11-build.json. Lua compilation and 11-client-locale audit passed.

- Published [GitHub release 1.34.11](https://github.com/Hitshade/BuffTap/releases/tag/v1.34.11), commit c57f8d4b52517f5b0e279699749ec182c50cf008, release 493991186, asset 925664790. Verified public download SHA-256. Receipt _releases/receipts/BuffTap-1.34.11-github.json.
- Submitted [CurseForge file 10541082](https://www.curseforge.com/wow/addons/bufftap/files/10541082), Release for 1.60.1 with Embedded LibDBIcon-1.0 and automatic publication. Last observed Under Review. Receipt _releases/receipts/BuffTap-1.34.11-curseforge.json. Posted and verified the threaded reply to Bendo14 with both settings paths. Archive _curseforge/archive-replies/reply-Bendo14-1.34.11.txt.

## 1.34.11-beta1 Mage beta (Codex)

- Requested a OneDrive beta containing the mana gem creation reminder and all three familiar scrolls. Hold publication and replies. Focused mocked Lua 5.1 suite passed 240/240 (_releases/betas/1.34.11-beta1-focused.txt).

- Built _releases/betas/BuffTap-1.34.11-beta1.zip (169 files, 8,351,005 bytes, SHA-256 b2ae2ea67eabeec40c2a2c7c90288b891b5c41d230e24f93817e095aaca3f3f6). Receipt _releases/betas/BuffTap-1.34.11-beta1-receipt.json. Copied to C:/OneDrive/Documents/ChatGPT/BUFFTAP - WoW Forever/BuffTap-1.34.11-beta1.zip and verified matching SHA-256. Preflight compiled 66 Lua modules and passed the locale audit for 11 client locales. Laptop sync and live behavior remain unverified. No installation, publishing, or reply.

- Owner reported missing Mage scrolls on the laptop. Inspected the OneDrive ZIP directly and confirmed its TOC version, all three familiar records and the picker class gate. Source defaults to In bags only; the shared Scrolls heading starts collapsed and familiar entries follow the stat scrolls. Searching for Familiar with the bag filter off bypasses that layout. The laptop client state is unverified. No code changes in this triage.

- After confirming the owner could find the scrolls, added a localized collapsible Familiar scrolls heading at the top of Utility for Mages. The three choices retain one shared selection per setup. Existing aura checks wait for an active familiar and ignore Arcane Intellect as a blocker. Player reports suggest journal pets can replace familiars and their effects, but cross-familiar stat stacking and coexistence with other Intellect buffs remain unverified in the live client. Focused mocked Elixirs/Utility tests and canonical 66-module, 11-client-locale preflight passed. The category change is local and is pending the next package.

## Mage familiar scrolls (Codex)

- Added Rat (275069/1296202), Frog (277483/1302285), and Cat (277493/1302303) to Consumables > Utility > Scrolls on Mages. Forever spell records show the item spell summons the familiar and applies the named one-hour Intellect aura. The three entries share one opt-in selection and preserve any active familiar, including the selected familiar until it expires. No Arcane Intellect relationship inferred. Allowed a five-second confirmation window for the three-second cast.
- WUBBA WUBBA, UPDOG, and similar scrolls are undeciphered Comprehend Scroll inputs with random decoded results by tier. Raw scrolls are outside reminder coverage. The existing 15 supported decoded weapon imbues remain in Weapons.
- Working tree based on stable 1.34.10 with existing Mage gem changes. GitHub open and recent issues checked, none in scope. Focused mocked Lua 5.1 elixir and Utility checks passed, including familiar selection, aura protection, class gating and search. Canonical preflight passed compilation and all 11 locales. Live familiar use and aura removal still need verification. No package, install, publication, or public reply.

## Mage mana gems and scroll review (Codex)

- Bendo14 requested a Mage creation reminder and asked about Scroll of Cat Familiar. Implemented the opt-in Conjure a mana gem control under My buffs > Class helpers. It maintains the strongest learned gem, rechecks bag contents before casting and uses the existing readiness safeguards. No beta package, install, publication, or reply.
- [ForeverDB](https://foreverdb.net/item/277493-scroll-of-cat-familiar) records Scroll of Cat Familiar (277493) as Mage-only at level 25, summoning a familiar for one hour that gives +12 Intellect. [Mage scroll reference](https://www.method.gg/wow-forever/mage-comprehension-and-study-guide-in-wow-forever-how-scrolls-work-and-all-scroll-effects) lists Rat and Frog familiars and other effects. BuffTap already supports 15 Mage weapon imbue scrolls. Cat, Frog and Rat are candidates for opt-in reminders after verifying familiar aura identity, coexistence and expiration in game. Utility such as attacks, teleports, unlocks and crafting transformations remain outside this pass. No scroll data changed.
- GitHub showed no open issues. Canonical preflight passed 66 Lua modules and 11 client locales. Focused mocked suite passed 368/368 (log _releases/betas/mage-mana-gem-final.txt). Native Mage check pending.

## 1.34.10 stable release (Codex)

- Owner accepted the beta in game and approved publishing conditional on the full suite, plus a reply to justme_39365. All 169 beta manifest entries matched before promotion. Biome and boss-specific reminders remain on the future backlog. Full mocked Lua 5.1 suite passed 4,978 checks with zero failures, docs/reviews/1.34.10-full-suite.txt.

- Stable ZIP _releases/BuffTap-1.34.10.zip, 169 files, 8,349,069 bytes, SHA-256 9caa9ecd47544690fc28c4fbf2fdf2db936a7516e5fba7590960e79f0dc742f7. Build receipt _releases/receipts/BuffTap-1.34.10-build.json. Locale audit and compilation passed.

- [GitHub](https://github.com/Hitshade/BuffTap/releases/tag/v1.34.10) tag v1.34.10, commit a66bd87bbf08a6ee46efa6d83aada7090fe53d9d, release 493146027, asset 922593196. [CurseForge file 10528556](https://www.curseforge.com/wow/addons/bufftap/files/10528556) is Under Review and set to publish automatically, Release for 1.60.1 with embedded LibDBIcon-1.0. Both hosted ZIP hashes verified. Receipts in _releases/receipts/.
- Posted and verified the thank-you to justme_39365 on the original CurseForge comment. Archive _curseforge/archive-replies/reply-justme_39365-1.34.10.txt. The reply explains where to find Click icon size and keeps the encounter idea deferred.

## 1.34.10-beta1 Click-mode consumable icon sizing (Codex)

- Added Click icon size under Customization > Buff reminder > Layout. The slider sets 16 to 44 px with a 22 px default and updates the preview, attached and detached Click icons, and overflow layout. Main reminder size remains independent. The appearance reset restores the default. The control is searchable and localized.
- Deferred biome and encounter reminders at the owner's direction. Stable 1.34.9 remains the shipped build. The owner requested a beta ZIP in OneDrive for laptop testing and asked to hold publication and replies.

- Focused mocked Lua 5.1 checks passed 266/266 (_releases/betas/click-mode-icon-size-focused.txt), including existing button resize, detached anchor stability, layout, and finder. The new result exposed a search ranking issue with bare numbers, fixed by excluding them from exact-match ranking as well as token matching. Locale audit passed all 11 client locales and Lua compilation passed. GitHub showed no open issues or related recent reports. No in-game layout check performed.

- Beta ZIP _releases/betas/BuffTap-1.34.10-beta1.zip, 169 files, 8,349,102 bytes, SHA-256 955544d25c158d1342ada229d5ce06f20d28545b66884bb24ff3e379bea33e20. Receipt _releases/betas/BuffTap-1.34.10-beta1-receipt.json. Canonical build compiled 66 Lua modules and passed the 11-client locale audit. The OneDrive copy matched SHA-256 on the desktop. No install, publication, or reply.

## CurseForge consumable suggestions (Codex)

- justme_39365 asks for consumable icon sizing and encounter-specific reminders. Reviewed stable 1.34.9. Click-mode consumables are fixed at 22 px in ManualConsumables.lua whether attached or detached. Keybind reminders use the main adjustable buff icon.
- Candidate follow-ups: separate Click-mode icon size setting. Explore opt-in pre-pull reminders for verified targets or encounters, starting with the reported example after confirming the item, aura and encounter in Forever. No implementation or reply authorized in this turn.

## 1.34.9 stable release (Codex)

- Owner approved publication and a reply to Trickerie. All 169 beta3 manifest entries matched source before stable promotion. Full mocked Lua 5.1 release suite passed **4,977 PASS / 0 FAIL**, docs/reviews/1.34.9-full-suite.txt. GitHub issue preflight found no relevant recent reports.

- Stable ZIP _releases/BuffTap-1.34.9.zip, 169 files, 8,349,124 bytes, SHA-256 28be4619e83ce06b79a1cf9655ffb2f185b1de5d74889f66656a82f3da60eaab. Receipt _releases/receipts/BuffTap-1.34.9-build.json. Lua 5.1 compiled all 66 modules and locale audit passed all 11 client locales.

- Published [GitHub release 1.34.9](https://github.com/Hitshade/BuffTap/releases/tag/v1.34.9), commit a343185a5ae843e0ee0247d868c89830eb7c1426, release 491893604, asset 918003614. Public download SHA-256 verified. Receipt _releases/receipts/BuffTap-1.34.9-github.json.
- Submitted [CurseForge file 10511174](https://www.curseforge.com/wow/addons/bufftap/files/10511174) as Release for 1.60.1 with Embedded LibDBIcon-1.0 and automatic publication. Last observed Processing File. CDN SHA-256 verified. Receipt _releases/receipts/BuffTap-1.34.9-curseforge.json.
- Posted and verified the reply to Trickerie on the original CurseForge Gamepad UI thread. Archived at _curseforge/archive-replies/reply-Trickerie-1.34.9.txt.

## 1.34.9-beta3 separate Nearby macro (Codex)

- Create Nearby macro is optional and enables Separate Nearby slot only after successful creation or reuse. The toggle can restore Nearby to the main queue when no direct Nearby key is set. The secure frame shares row selection and click validation with the existing Nearby route, rechecks readiness on press, and clears after each attempt and when blocked. Existing bindings are kept.
- The in-game, CurseForge and GitHub notes cover direct controller binding and both macro options and credit Trickerie. GitHub showed no open issues or relevant recent closed reports. Hold publication and replies.

- Mocked Lua 5.1 focused coverage: **523 PASS / 0 FAIL**, _releases/betas/BuffTap-1.34.9-beta3-focused.txt, including layout and finder audits. Reran the binding, macro, and Nearby tests after tightening the empty-click guard: **401 PASS / 0 FAIL**, _releases/betas/BuffTap-1.34.9-beta3-routing-final.txt. Native activation of the new Nearby macro is pending.
- ZIP _releases/betas/BuffTap-1.34.9-beta3.zip, **169 files, 8,349,137 bytes**, SHA-256 351843b62c4bac4356e7f1f4fd204e25dd3e0215b13da9700750b17b9a62d4ad. Receipt _releases/betas/BuffTap-1.34.9-beta3-receipt.json. Compiled 66 Lua files and passed the 11-client-locale audit. OneDrive copy verified on desktop HITSHADE-X3D. No beta3 installation, publication or reply. Source changes remain uncommitted.

## Forever 1.60.2 PTR review (Codex)
- Reviewed BuffTap 1.34.4 at `3bdeb6e`. [API notes](https://warcraft.wiki.gg/wiki/Patch_1.60.2/API_changes) list Interface 16002 and tighter unit-name rules. AceDB uses the player's own name. Check profile load and unreadable names in Nearby, thanks, Oath and Group check. Verify combat cleanse and controller modifier bindings.
- [Build 71567 report](https://www.reddit.com/r/wowaddons/comments/1yobesj/rip_positions_in_forever_dungeons_a_lot_of_api/) lists navigation APIs BuffTap does not call. Test the existing group-cast range fallback with a visible ally outside the spell radius in instances. No new group-range API change verified. Compare build-matched API dumps when available, then smoke-test a PTR-only build before updating live metadata. Host build manifest showed only Forever 1.60.1. No in-game PTR test.
