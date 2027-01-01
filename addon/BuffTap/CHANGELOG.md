# BuffTap 1.38.4

## Reminder audio

- Reset the heard state for ordinary class buffs on combat entry. Keep other reminder histories intact. Cards and Icons retry an eligible buff sound after both alert intervals clear, with a fresh identity and visibility check.
- Cancel pending audio on replacement, a buff press or renewed combat. Nearby stays silent. No change to protected actions, bindings or saved settings. No migration required.
- Full suite passed 6,630 checks with zero failures under Lua 5.1 with mocked APIs, including delayed audio and Nearby handoffs. The 120-step gameplay comparison matched 1.38.3. Simulated checks cannot verify audible output in the live client.

# BuffTap 1.38.3

## Runtime fixes

- Cards cap the queued handoff at 300 ms while keeping the full sweep. Restore channel-stop refresh, combat expiry on dismount, and reminder sound continuity. A Nearby press no longer suppresses a newly due personal buff.
- Engine protects higher ranks on self, distinguishes readable Paladin aura owners and tracks accepted battleground self casts across duplicate presses. Separate raid and party secure visibility. Skip unusable dispels and treat unmatched nameless auras as uncertain in Group check.
- Situational resets visits on import, honors manual changes to paired slots and checks module ownership before fishing recovery. Explicit restore rechecks empty slots and exact item identity. Hand conflicts stop automatic attempts and give a reason.
- Preserve low-supply episodes during weapon swaps. Correct Bloodkelp and Gift of Arthas durations, Shaman card artwork and interface help. Use the available pool functions for bundled glows, prefer modern whisper handling and respect reported chat lockdown.
- Refresh visible spec options, scope color callbacks to the profile, protect changes made during onboarding and disable ineffective resting controls.
- Nearby separates social eligibility from combat safety. Only a validated direct Target action may help a known fighting outsider. Temporary targets and unknown combat state stay excluded. Preserve a confirmed nameplate under the pointer through macro target clearing and show selected range warnings without arming them.

## Compatibility and verification

No saved-variable migration. Full exports can mark absent defaults explicitly. Old exports and privacy-filtered snapshots remain readable. Reject malformed plan containers before applying settings and restore saved data on apply errors. Preserve missing Situational fields on legacy copies.

Focused Lua 5.1 runs passed 2,564, 554 and 1,038 checks respectively, with overlap. Nine locale files passed validation. The seeded 120-step comparison against 1.38.2 matched all action IDs. Four deliberately removed safeguards were each caught by a regression test. The full 1.38.3 release suite passed all 6,612 checks under Lua 5.1 using mocked game APIs. The owner tested beta1 in game. Live secure frames, graphics and actual combat event timing still need client verification.

# BuffTap 1.38.2

## Floating windows

- All five effects follow the right edge of each skin at every width. Keep the final trail and glint visible through the handoff without changing the cast clock.

- The Cards page now fits a class sample across the top, with Display & animation beside the card settings. Its effect renderer is independent of gameplay.

- Icon previews loop a sample expiration and show urgency and one-shot effects without changing the active reminder.

- Camping and Supplies icons use shaded labels. Sleeping bag stacks have dots alongside the count. Extra supply warnings share a corner counter. Combat cleansing adds contrast behind self labels and left/right click cues on the group grid. Sizes, anchors and bindings are unchanged.

- Group check keeps the one-line strip. Chips and raid rows distinguish class buffs from consumables with blue and amber fades. Group filters now sit above the results. Short lists have larger icons and more space, while longer lists and the settings sample stay compact. Coverage rules and reporting are unchanged.
- Nearby retains row geometry, controls and bindings. Added class accents, a borderless gradient ending before the current recipient’s tags and spell icons and clearer buff borders. Mark the first fresh, ready row independently of the main queue. New profiles and restored defaults use recipient class color at 45% strength. Saved choices are retained. Profiles store the highlight and class stripe toggles, color source, custom RGB and 10–75% strength. Restore window defaults resets all five. Dispel colors are independent. Refresh the crosshair when selection changes without a change in spells.
- PlaceWindow adds four units of vertical space per row, a common backdrop and separate ready and disabled gear label colors. Existing background and text preferences still apply. No new settings.

## Target and Nearby

- Route selected friendly passersby through Nearby when both features are active. Keep Target spell preferences, direct casts and identity checks. Keep a selected nameplate available for invites while the queue advances.

## Cast effects and icons

- The fixed 160 ms opacity fade could finish ahead of the swipe. CardMagic now clears the painting under the moving masks, with a longer finish for the last card. A new reminder interrupts that finish.
- Track overlapping Nearby macro targets independently and settle each when observed. Guard the temporary target even when a binding reports only a release, so a Nearby buff or cleanse does not trigger a target card or sound.
- Clear outgoing artwork before the next reveal completes. A matching spell start finishes a pending promotion and prevents a late replay covering the new main card. Queued wipes and promotions share the remaining global cooldown budget, keeping the short reveal when no cooldown is known. The matching spell request can interrupt the lift without waiting for the visual effect. Added stronger tints, orbiting Halo sparks and split Prism shards.
- Full card animations rotate through five effects. Halo and Prism use the same timing and cleanup as the other three. Minimal keeps its accent.
- Classic icons keep the game artwork with a class accent on the main reminder and softer queued icons. The main icon uses an edge countdown on supported clients. Queue promotion animates a copy after a confirmed main cast, with no new binding or click target.

## Class buff artwork

- Added 52 backgrounds for 60 class spells. Ranks, party versions and Greater Blessings share artwork with the corresponding single buff.
- Subdued spell artwork on small cards. Added an independent Minimal background preference, off by default. Minimal fills the inside of the rounded border, including behind the spell icon. The cast masks leave one slot for the corner stencil. Kept the original icons, bindings and item reminders.

## Verification

The owner tested beta16 in game. The final beta passed 698 focused Lua 5.1 checks and an overlapping 256-check animation run, including all five effects at both width limits, preview isolation and early interruption.

## Compatibility

No settings migration. Existing highlights retain their saved colors. Invites still need a friendly nameplate. Without mask support, the outgoing card fades under the effect.

# BuffTap 1.38.1

## Class-aware presets

- Replaced fixed preset membership with class-based recommendations shared by first login, setup and Features. Class tokens keep recommendations consistent as a character learns spells.
- Essentials includes Weapons for Rogue and Shaman, plus Cleanse & resurrection for Druid, Paladin, Priest and Shaman. Everyday includes Nearby, Weapons and Consumables, adds Mage to the cleanse classes, and includes Supplies for Hunter, Rogue and Warlock.
- Setup cards list additions relative to the previous preset. Long translations have a compact count and a full tooltip.
- All sidebar icons, including the four Features tiles, follow the selected interface accent. Inactive icons use a muted tint. Selected icons and page headers retain the full accent.
- Revised the in-game 1.38.0 history to explain per-character modules and the separate combat switches.
- No migration. Existing character choices, shared profiles, Full toolkit and independent combat cleansing remain unchanged. No new update popup.

## Verification

Focused Lua 5.1 tests with mocked game APIs passed 720 checks with zero failures, including all nine classes and 512 saved feature combinations. Owner approved the beta presets in game. The final sidebar tint was verified in the mock client. Full release suite under mocked Lua 5.1 APIs, 6536 PASS / 0 FAIL (docs/reviews/1.38.1-full-suite.txt).

# BuffTap 1.38.0

## Added

- New characters start with Everyday. The illustrated welcome screen stages class-specific switches with the selected preset. Reopening /bt setup on an existing character requires explicit confirmation to save changes.
- Existing accounts get a one-time Features update with one crossroads scene, a centered release heading, three left-aligned benefits with gold icons and a reminder that existing choices are preserved. It appears outside combat and instances. The account flag featureIntroSeen is independent of Cards and Situational. Use /bt new to reopen it.
- Modular setup per character. A leveling alt can keep core self, group and target buffs while a raid main uses the complete toolkit on the same profile. Feature availability is independent of the individual reminder preferences.
- Essentials, Everyday and Full toolkit stage zero, four or nine optional features. A preset is selected only while its switches match. Custom edits, Cancel and Apply use the same pending state. No preset identifier is persisted.
- Features controls nine optional systems per character. Disabled modules skip their dedicated UI and reminder work. Nearby, Group check, Combat cleansing, Camping and Situational skip their dedicated event registrations when disabled. Shared Lua and item metadata remain loaded for other consumers.
- Tools groups Situational, Group check and Conveniences. Group check consolidates controls from Conveniences and Consumables. The private raid sample uses the live raid row renderer with its own frame and synthetic roster. Consumable switches still apply to live checks.

## Fixed

- Battleground self checks accept positive evidence from either permitted spell-specific aura query. A public player lookup returning explicit nil survives a failed or zero-return secondary lookup when the secrecy predicate permits the check. Protected results and unreadable primary data cannot prove absence. After a witnessed death, opt-in recovery matches a public self recipient with the spell ID, cast GUID and success within eight seconds. Manual casts require the exact full name. A prepared self action also accepts the player token, abbreviated names and equivalent surname separators or a matching realm suffix. This covers targeted ranks and paired group spells. Confirmed absence can still prompt a new cast. Thanks to demongodlikee for the Kings report.
- Combat self and grid buttons previously inherited ordinary cleanse switches. Existing combat opt-ins now work independently. Shared debuff filters and exclusions remain accessible with only combat cleansing enabled.
- Group provider tooltips omit the Nearby instruction when the module or window is disabled.
- Pin Settings across feature combinations and route search around hidden pages. Keep the dismissal switch, restore action and duration together at the bottom of Everyday helpers.
- Separate automatic stock entries from manual tracking. Retain Situational item access when everyday reminders are disabled and gear recovery when Situational is off.

## Compatibility

The character's modulesOff table requires no migration. Missing entries default to available. Apply uses C_UI.Reload with ReloadUI fallback and refuses changes during combat or a pending swap. Combat buttons still require a player click.

## Verification

Focused Lua 5.1 checks covered all 512 feature combinations, translated onboarding and popup behavior, and battleground self-buff detection. Live battleground confirmation remains pending. Full release suite under mocked Lua 5.1 APIs, 6525 PASS / 0 FAIL (docs/reviews/1.38.0-full-suite.txt).

# BuffTap 1.37.4

## Fixed

- A temporary gap in the displayed action could replay its alert. BuffTap and Cards now remember successful playback separately from secure button preparation. Selection preserves the same need through target changes, Nearby priority, spell and item cooldowns, and movement blocks for class helpers. An observed return to buff coverage clears that history.
- Cleanse tracks up to 40 recent aura instances by recipient, effect, stack count and expiry. A matching Nearby offer can transfer quietly to Target. Without instance IDs, consecutive Nearby presses extend a three-second window only for an already announced reminder with a matching future expiration. Uncertain matches keep normal alert behavior.
- Moved the shared test log write to the successful release runner and added the embedded LibCustomGlow attribution.

## Compatibility and verification

No settings migration. Cast eligibility, bindings and cooldowns are unchanged. All 1,649 focused Lua 5.1 mock checks passed, including 22 scenarios in test_sound_return_1374.py. The full Lua 5.1 release suite passed all 5,931 checks with mocked game APIs. Live behavior unverified.

# BuffTap 1.37.3

## Fixed

- After Shadowform or another buff, Cards keeps eligible spells visible with dimmed icons while the game confirms a short cooldown. The keybind becomes available as soon as BuffTap can safely offer the next spell.
- With full animations, the next small card moves into the main reminder. The transition speeds up when little cooldown time remains. Casting never waits for the animation.
- Personal class buff alerts play with the visible lead card. Replaced reminders stay quiet, and Nearby casts stay separate.

## Compatibility and verification

No settings changes or migration required. The owner approved the beta in game. All 1,158 focused checks passed, including nine simulated cooldown windows from 40 ms to 1.5 seconds.

# BuffTap 1.37.2

1.37.1 was tagged but never offered for download. This version includes its changes, listed below.

## Added

- `CardMagic.lua` draws an animated exit for the large card. `dissolve` in `Cards.lua` starts it when `UNIT_SPELLCAST_SUCCEEDED` confirmed the spell of the card that is leaving. It needs `cardMotion` **Full** (the default). **Fades only** and Reduce motion keep the plain fade, **Off** switches at once, and in those modes nothing is loaded. There is no new setting.
- Three fronts, Vortex, Wildfire and Comet, are dealt in shuffled sets of three without direct repeats. Colors and particles come from the twelve card styles. Minimal cards get a quieter version in their accent color.
- The leaving card is cut by two moving mask textures, plus a rotating one for Vortex. The trail behind the front is a row of gradient strips that fade by age.
- 41 generated textures in `Media/Cards`, drawn from fixed seeds by `tools/build_card_magic.py`.
- Never cleanse window: entries of the player are labelled, rows show the game's spell tooltip when the spell is known (`cleanseNeverIDs`), and **Remove all of mine** (`ClearCleanseNever`, two clicks) clears every added entry. Built-in entries are not affected.
- In combat, `CombatCleanseError` answers `SPELL_FAILED_NOTHING_TO_DISPEL` within a second of a combat cleanse click by naming the other mouse button. A cast, any other error, a try with another spell or the end of combat cancels it. Only for characters with a different cleanse on each button. Whether the live client passes this error to addons in combat is not confirmed.

- Target page: order arrows and a rank per spell. `targetPriorities` (class setting, included in profiles, export and the page reset) is applied by `TargetOrder` to the friendly target pass, the Nearby window and the rows of the page. An empty table keeps the My buffs order, so nothing changes for existing setups. Personal and group reminders do not use it, and neither do a Paladin's blessings for group members.

## Changed

- The next large card is placed at its final spot when the animation starts. Its button takes the mouse after 0.18 seconds, when the old words are gone and the new card is fully visible (`live.covered`), even while small cards still move. Before, every button waited until all cards had stopped moving. The key binding never waits.
- A cast is tied to one card. `UNIT_SPELLCAST_SENT` stores the key of the clicked action, or of the current action when an action bar cast has the same spell and player, under the cast ID. `UNIT_SPELLCAST_SUCCEEDED` looks it up once. Only a validated click that casts is remembered, for one second, together with the click before it. A start on another known player does not use it, full names tell apart players who share a first name, and actions that only work on yourself count whoever is targeted. If the client reports no starts at all, the last click decides, then the spell ID of the card on screen.
- The report can come in either order. Up to a second after the card left (`live.left`) it brings that card back for its exit, and one that arrives before its card is in front (`live.heard`) counts when that card leaves within two seconds.
- Combat cleanse buttons with only one cleanse in use now have it on both mouse buttons.
- The limit that turns animation off while the list changes very quickly now applies to the moves of cards only. It no longer stops or skips the exit of a card that was cast.

## Fixed

- Nearby marks its own casts, including cleanses, separately from the large card. The brief target switch during an exact-name macro no longer creates a friendly target reminder. Existing manual selections and unrelated alerts remain independent.
- Recheck held actions against the original row, recipient, item and equipment copy. A changed consumable, queued buff, thank-you recipient or Situational action cancels the click. A changed rule selection cancels an old removal confirmation.
- Group Check distinguishes a successful party buff rank comparison from an empty check. Upgrading the last low-rank Battle Shout now shows the covered confirmation. Losing the only effect does not.
- Raid PvP checks fail closed when the player’s subgroup cannot be established. Group check handles player aliases and empty checks. Corrected setup writes, reminder position and preview, minimap first click, search and long selection lists.
- Reuse complete aura snapshots within one queue search only while the frame, cache and unit identity still match. Target, forced and unreadable scans keep their normal checks.

- BuffTap.lua checks the original mouse press against the action on release. A replacement action is suppressed for that click, including item and gear follow-up. A missing mouse-up outside the frame no longer counts a key release as another attempt.
- Cards.lua snapshots recipient names against the clicked GUID and checks both pending spells when target or cast-start data is absent. Live event timing remains unverified.
- Profiles.lua rejects imports with no applicable fields before legacy resets. Only shared blacklist maps can exceed 2,000 entries. The byte, depth and total node limits still apply.
- A right-click on a cleanse reminder outside combat added the debuff to the account-wide Never cleanse list without a message, while the combat frames teach left and right click. The button now has the same cast on `type2`, validated like a left-click. Only a press that began on a cleanse can cast one, and not while Shift, Ctrl or Alt is held at the release. Adding takes Shift + right-click and prints a chat line. A right-click never dismisses a cleanse (`helperDismiss`), and otherwise only the reminder that was there at the press. Reported through a question from rarecandytattoo on CurseForge.
- Mouse clicks on the main reminder were validated on the press, but Forever casts them on the release (`SecureActionButton_OnClick`). A buff or debuff that changed in between was not checked again. Every press is now validated, and again every mouse release. A left release that cannot be told from a key casts nothing (`heldType`). `clickPhase` only decides which of the two counts as the attempt. Releasing a key no longer repeats the bookkeeping for consumables.
- A number typed into a slider field without Enter survived a drag, and a later Enter saved it over the dragged value. Starting a drag now drops it.
- `/bt status`, the usage lines, the language replies and the help line were English in every language. They are translated now. `/bt debug` keeps its technical lines, and these stay in English for bug reports; some of them moved there from `/bt status`. The help line now names every command.

- Target page: switching **Override** off deleted the custom refresh time, so switching it on started from the default again. The time is now kept in `targetBuffSecondsOff` (class setting). The slider track was only about 50 px long for 30 minutes; it is longer now, keeps its place while dragging, and is less faint while off.
- All time sliders (`T.StyleSlider`) flickered between two values while dragged. Above two minutes the snap to whole minutes moved the thumb, and the game moved it back to the cursor every frame. The thumb now follows the cursor until it is released, and only the value snaps. The field has one width for seconds and minutes, so the track does not shift.
- Captured reports on the Diagnostics page opened with all text marked and focused. They now open unmarked, above the panel behind them, so single lines can be selected with the mouse. **Unknown items** opens the same way (`ShowCapturedText`). Typing no longer changes the report.

## Performance

- The exit animation sets sizes, rotations, cells and visibility only when they change, and redraws its trail about 60 times a second at most. Diagnostics reports plays, frame rate and drawing time (`CardMagicCostLine`).
- The search for the next buffs (`CollectBuffQueue`) starts over for every card. Within one search it now remembers who needed nothing (`queueSettled`) and who may receive a buff (`queueRecipients`). Blessings, the friendly target and players whose buffs cannot be read are still checked every time.
- The item setup in effect is looked up once per refresh, and one class list serves a whole redraw of the Nearby window.
- Removed three unused textures and several unused functions.

## Timing and safety

- The animation is planned to end 0.12 seconds before the global cooldown does, within limits of 0.45 and 1.4 seconds. Below 0.57 seconds of cooldown the lower limit applies. It lasts 0.95 seconds when the cooldown is not readable and 0.6 seconds when it is already over. A new cast of another card ends a running animation as soon as it is confirmed.
- It only draws. Its frame is not protected, takes no mouse input and changes no secure attribute or binding. Combat, a moved stack and a style, size or motion change end it and hand the card back.
- Without mask support the card fades and only the light plays. Masks that fail once are not tried again in that session (`cardMagicMaskError`). If a drawing call fails, the plain fade is used for the rest of the session. Every clean-up step runs on its own, so one failure cannot skip the others. The reason is kept in `cardMagicError` and listed in the diagnostics.

## Compatibility

- One new account-wide table, `cleanseNeverIDs`, used only for tooltips. No migration: existing Never cleanse entries are kept, but without a description. New texture files need a full restart of the game client. The Cards introduction and `cardIntroSeen` are unchanged.

## Verification

All 2,559 focused checks and 14 supplementary checks passed in the Lua 5.1 mock client. They cover card attribution, temporary Nearby targets, mouse release, queue equivalence, equipment identity, setup and localization. The owner tested beta10 in game. The full release suite results are in `docs/reviews/1.37.2-full-suite.txt`.

# BuffTap 1.37.1

## Added

- `cardRowFrame` (default `same`) gives small cards their own frame. It accepts every `cardFrame` value. `CardFrame(key,kind)` and `CardIsMinimal(kind)` resolve the frame per card size, and geometry, fonts, outline, text measurement, colors, style keys and timers in `Cards.lua` now look up the size they draw. Samples that force one frame (`cardFrameOverride`) still use it for both sizes.
- `CardTint` supplies a background and accent from `B.CardTints` when small cards are Minimal and the large card is painted. The accent colors the border, a side bar and the count. `cardRowColor` (default empty, meaning match) replaces the background only. Text, count, bar and border pass the same contrast check as a chosen Minimal background, and the hover border goes further than the resting one.
- The Cards page adds a **Style** choice under **Small cards**. **Height** and **Background** appear when either size is Minimal. `CardColorKey` decides whether the color picker edits `cardColor` or `cardRowColor`, and changing either style closes an open picker.

## Changed

- `cardScale` below 60% and `cardWidth` below 100% need both sizes to be Minimal, because the two sizes share these settings.
- With one painted and one Minimal size, the normal text outline applies to the painted cards only. The thick outline applies to both. The default outline changes to none only when both sizes become Minimal, and none changes back when either becomes painted. Other style changes leave it alone.
- The default entry under **Font** reads **Style default** while the cards on screen have different default fonts.
- **Line up** and **Place** share a line, and **Painted backgrounds** moved to **Behavior**.
- New art for three card styles, in the `Main`, `Row` and half-size textures: a hooded helm for Paladin instead of the lion, a horned totem with fire, storm and healing stones for Shaman, and a curved gold and crystal frame for BuffTap. Their measured icon openings and crest limits in `CardData.lua` were updated, and the Shaman match colors changed from orange to blue.

## Compatibility

- Two new shared profile keys, `cardRowFrame` and `cardRowColor`. No migration: existing setups keep one style for both sizes. The Cards introduction and `cardIntroSeen` are unchanged.

## Verification

Full release suite on the final source, one unbroken run in the mocked Lua 5.1 client: 5,630 PASS, 0 FAIL (`docs/reviews/1.37.1-full-suite.txt`). It includes the new `tests/test_card_rows_1371.py`. The separate small card style and the new art have no confirmed test in the live Forever client.

# BuffTap 1.37.0

## Added

- Cards, an optional reminder style. `reminderStyle` (`icons` or `cards`, default `icons`) is changed only by `SetReminderStyle`, from the **Icons | Cards** switch on Customization, the introduction or a loaded profile. It is refused in combat.
- `Cards.lua` draws and never decides. The existing buttons keep their secure payloads, bindings, click-time checks and state drivers. Out of combat they are resized under the art at alpha 0. Mouse input is enabled only on buttons that have a settled card: it is off for every button while any card moves or fades, and off for buttons whose card did not fit. `assertClicks` applies this to every button, including the Hunter pet food button, after each draw and again whenever a reminder updates by itself, so a button that was moved or enabled on its own is put back in the same call. It also compares what the button would do now with what its card shows, so a button that was given another action or made quiet takes no click until its card is redrawn. If drawing fails, all of them stop taking the mouse, every card in use is hidden, the original error is reported, and the next refresh draws them anew. Key bindings are not affected. Card art is made of plain frames on `UIParent` and is never a parent, child or anchor of a protected frame.
- A last `after` refresh hook builds one ordered list from the main button, mana wait, thank-you, buff queue, Click consumables, camp and supply reminders. Wrappers on their update functions make the icons invisible at once and resolve changes outside a refresh on the next frame. In combat the art is hidden and no protected frame is touched.
- `BuffQueueEnabled` is true in Cards whenever small cards are allowed, regardless of `buffQueue`, which keeps its saved value for Icons. The queue collects up to five buff families for Cards and four for Icons. The +N label lists the titles that did not fit in its tooltip.
- `CollectUpcoming` lists consumables and weapon buffs that the BuffTap key will offer after the current action. It runs in the refresh before the next wake is scheduled. `ConsumablesUpcoming` goes through `ResolveConsumable` and `ValidateConsumable`, so stock, level, usability, cooldown, pauses, locations and Situational rules are checked by the reminder's own code. `action.projected` keeps those checks from writing any item state and ignores cooldowns up to 1.6 seconds, so cards do not blink during the global cooldown. `WeaponsUpcoming` does the same through `WeaponActionFor` with `upcoming`, and each result passes `ActionPauseReason` on its own, so Rogue poisons can be listed in stealth and weapon buffs in restricted battlegrounds. Selection state is saved and restored, except for the next wake time and the loading flag that schedules a retry. Item information may be cached. Nothing is armed, confirmed or retried. An error in one provider only drops its cards. These cards have no button, use the same identity as the later action, and only take places that clickable cards leave free.
- The first card draws the global cooldown and the rebuff window, like the icon does, as a `Cooldown` sweep over the icon opening and a line on the lower edge of the text opening. New setting `cardTimer`: `both` (default), `icon`, `line` or `off`. It is independent of the icons' `showSwipe`. The sweep works like any game cooldown for both uses: dark at first, then cleared clockwise. The line is a countdown for both: it starts full and its right end shrinks to nothing on the left. Neither is drawn until the card has finished moving.
- `combatSelf` gives the combat self-cleanse icon its own `size`, `opacity`, `style`, `x` and `y`. Each value falls back to the main buff icon until it is set, so existing setups do not move and no migration is needed. The border uses the `combatGrid` debuff colors. **Icon settings** and **Frame settings** on Combat cleansing switch the section below, each with its own preview (`SetCombatSection`). Move reminders shows a separate handle once the icon has its own place. The key is stored with the class setup, like `combatGrid`. The icon and the group frames use their own `cleanse` layer and do not follow the reminder style.
- In a new profile, party and raid cleanse frames start beside the self-cleanse icon, clear of the card stack, on the left if the right side has no room. New profiles carry `combatGrid.fresh`. The place is saved when the frames are switched on or off. Profiles from earlier versions keep the previous starting place, whether or not the frames were in use, because a saved `false` does not show if they ever were. **Reset frames** uses the new place.
- `/bt position` moves the card stack in Cards and the main icon in Icons.
- Motion: the used card fades out first, then the next card and the rows below rise together with a slight overshoot. A row that becomes the large card fades its text before its panel. Nothing changes size while moving. The new large card gets one band of light (skipped if the client lacks gradients or clipping), and the +N label fades. If the list keeps changing for more than half a second, changes are drawn without animation until it has been calm for a second.
- The global cooldown is not drawn on a card for its own cast. A card that was already waiting shows it after 0.4 seconds, a new card once it has settled.
- On screens too small for the chosen size, art and click areas are scaled down together. The saved size is not changed.
- Card text is measured again when the font file behind the chosen font changes or the screen size changes. A font the client refuses is replaced and tried again at the first refresh after five seconds. Unit-name and combat-number fonts that are no longer available are listed as not installed.
- `cardLarge` (default true, **Show large card**). When off, the current reminder is the first small card, with the click area, key, timer and the name of another player it is for, or the hand for a weapon buff. At least that one card is always shown. Cards no longer read `showReminder`, which only hides the icon.
- The combat expiry warning is drawn as the first card. A small one marks the time with "~" because it is an estimate.
- `CardData.lua` holds measured layout for 12 frames and 16 scenes. Frames are cut in three and only the middle stretches. Half-size copies are used below 60% of native pixel size.
- `cardFrame="minimal"` is drawn without textures from `Media/Cards`: the `T.NewBox` panel, outline, accent color and font of the settings window. It has its own measurements (`B.CardFrames.minimal.kinds`, rebuilt from the new `cardHeight`, 70% to 140%) and allows `cardScale` from 40% and `cardWidth` from 50%. Painted cards keep 60% and 100% as their lower limits, applied in `NormalizeCards`. Outline and lines are never thinner than one physical pixel. Corners never exceed half the card, and two-line text shrinks to fit slim cards. `cardColor` sets its background (empty uses the window color). Text, count, timer line, accent bar and highlight are checked against it by relative luminance and shifted towards black or white where contrast is too low. The +N label lies outside the card and is checked against its own black outline. The color picker opens on a clear blue when no color is set, because it keeps the brightness it starts with. It closes when the profile or style actually changes (a refused import leaves it open), and Cancel also works in combat. Choosing Minimal changes the default text outline to none, and leaving it changes none back to the default.
- `CardOptions.lua` adds the Cards page with a live preview and swaps the Customization tabs, search destinations and movers with the style. `CardIntro.lua` adds a once-per-account introduction (`cardIntroSeen`) with samples of BuffTap, WoW Forever, the player's own class and Minimal. `/bt new` now opens it. The Situational introduction waits for a later session.
- New shared profile keys: `cardFrame`, `cardScenes`, `cardScale`, `cardWidth`, `cardHeight`, `cardOpacity`, `cardAlign`, `cardGrow`, `cardRows`, `cardFont`, `cardTextScale`, `cardOutline`, `cardMotion`, `cardTimer`, `cardOnTop`, `cardLarge`, `cardColor`, `cardX`, `cardY`. No migration. The position is copied from the main icon the first time Cards is chosen. Icon settings are never written by Cards.
- The Cards and Situational introductions are tried again after a fight that was going on when they were due.
- Cancel in Move reminders restores the saved group frame values, so a place that was never chosen stays unset. The card handle follows a change of screen size, also when it happens during a drag.
- `Media/Cards/` adds 73 original textures. `tools/build_card_assets.py` builds and verifies them from the approved paintings.

## Changed

- The icon's optional sweep for a buff that is running out now clears clockwise, like its global cooldown sweep. It used to fill in.

## Known limits

- Upcoming consumables and weapon buffs handled by the BuffTap key are display only. They are checked again when their turn comes.
- Combat self-cleanse stays an icon in Cards. Until it is moved it shares the main icon's place, so it can overlap the combat expiry card there.
- Cards cannot be clicked while the stack is moving, usually about half a second. When reminders change constantly it can take slightly longer. The key binding is not affected.
- Icon effects are not drawn on cards. Only the first card has a timer.

## Verification

The full release suite passed 5,617 checks with 0 failures in the mocked Lua 5.1 client (`docs/reviews/1.37.0-full-suite.txt`). It includes `tests/test_cards_1370.py` and an upgrade test that loads settings saved by the released 1.36.0 code. Cards were tried in the live Forever client during the betas: look, animation, small and Minimal cards, and out-of-combat clicking with a separate test addon. The final build, combat transitions in a busy raid and the contrast of chosen background colors were only checked against the mocked game API.

# BuffTap 1.36.1

## Added

- `PlaceWindow.lua` adds an optional Situational window (`/bt here`, on by default once Situational is enabled). It renders `placeDue`, `placeQueueDue` and `placeStatus` from `PlaceRules.lua` and makes no decisions of its own. Rows are secure buttons that share arming and click-time checks through `ArmPlaceButton` and `PlaceButtonArmed` in `PlaceButton.lua`. Five rows show by default before row-by-row scrolling. The count comes from the Nearby **Visible rows** setting. The keycap names the mouse wheel in words with a direction arrow, and the row tooltip gives the full key name. Order, row count and button positions are frozen while the mouse is over the window, so a newly ready row cannot arm under the cursor. Rows never slide. After scrolling, the new rows fade in place, so the art, click area and armed action always match. **Reduce animation** turns all motion off.
- Secure rows cannot be shown, hidden, moved or armed in combat. A state driver empties them and hides the window when combat starts. Nothing is offered or armed in stealth, vehicles or pet battles, and the rows are filled again afterward.
- **Equip ready gear** plans by rule order, resolves two-hander and off-hand conflicts, and confirms each swap before sending the next. The click records the rule, slot and item GUID of each piece. Before each request `StepPlaceEquip` checks the live rule and finds that exact copy again, even in another bag slot. A piece whose rule became **Remind only** or stopped applying, whose copy is gone or can't be identified, or that may bind stays in the bags and is named in chat with the reason. When the swap preflight can't tell two copies apart, that piece is named with the reason and later slots that still qualify go on, because nothing was requested for it. During a loading screen the step waits within the five-second limit, while combat, confirmed death or a confirmed flight stops the batch at once. Arrival needs the planned GUID, or an identical full item link after our own request, the same test swap settlement uses. Items that may bind are left out of the plan and keep their warned row. The batch stops on combat, a refused swap or a five-second timeout and lists what is left. Any usual-gear restore cancels it. The preview also names gear held back by a higher rule or your other hand. Spells and consumables are never batched.
- New settings `placeWindow`, `placeWindowMore`, `placeWindowLocked`, `placeWindowX` and `placeWindowY` belong to the general profile. No migration is needed. **Reset position** on the Situational page moves the window back, and **Move reminders** includes a placeholder for it.
- Situational offers a **Useful here** picker for carried and equipped items. It checks the existing place and movement conditions and uses a readable hostile target's creature type for advice. Creature matches leave the rule editor in charge of its locations. The section shows a live count or an empty state (`UpdatePlaceUseful`), recounted every two seconds while the page is open, and the rule list no longer scrolls underneath it.
- Added 52 equipment presets, the last 20 checked one by one against the Forever item tooltip or the 1.60.1.71619 client tables, an informational Spirit of Eskhandar set entry and a Stratholme Holy Water nudge. Day and night use the client cycle signal. Argent Dawn discovery accounts for Exalted reputation while the existing trinket rules remain available.
- Each spell family has a Nearby choice (`nearbyBuffs`) that is independent of Target. `NearbyBuffOffered` decides offers to players outside the group at selection, validation and click time, and `NearbyBuffAllowed` filters group members, who still follow Groups. An unset choice follows Target, so existing profiles behave as before. Changing Target stores the current Nearby state first (`SetTargetBuffEnabled`), so one checkbox never moves the other. Existing Target, Groups and personal queues retain their own eligibility rules. Thanks to drewwww7460, whose CurseForge comment inspired the Nearby choices.
- `placeWindowAuto` (default on) hides the window while `PlaceWindowReady` is empty. It stays while hovered, during an equip batch and for the sample list. It also stays as a restore-only window while the second result of `PlaceGearRestorable` finds restorable gear put on from the window, or an off-hand still to follow after fishing. Both answers come from one bag reading per window update, also when part of the bags can't be read. The saved gear record gains an optional `window` flag for this. Automatic and BuffTap key swaps don't set it.
- With `placeWindow` off, a rule that needs a window click no longer claims its gear slot, effect or the fishing weapons ahead of a lower rule on the BuffTap key or on Automatic (`PlaceNeedsWindow`). `PlaceActionList` skips every such gear rule, keeps the first only as a fallback, and lets that fallback neither reserve a bag copy nor hide a queued return of the usual item. An Automatic gear or fishing rule that gave up after three refusals counts as needing a click. An off-hand already on its way keeps the rule it began with. Rule order is unchanged while the window is on, even when a row is scrolled out of view.
- Removed the separate Situational icon. `PlaceIcon.lua` is replaced by `PlaceButton.lua`, which keeps only the shared secure-button code, and `UpdatePlaceIcon` by `UpdatePlaceOffers`. Rules keep the stored `how="icon"` value, so no migration is needed, and it now reads **Click it in the window**. The settings `placeX`, `placeY`, `placeSize` and `placeShowName` are no longer used. Effects offered for a click are owned by a new `"window"` owner in `HoldPlaceEffects` and `PlaceOwns`, checked live. Queue rules keep the main reminder.
- Applied-change lines: automatic swaps are noted from `announce`, and queued entries once the rule status or the worn item confirms them. Up to three lines at the bottom for four seconds.
- The window reads `nearbyScale`, `nearbyRows`, `nearbyWidth`, `nearbyOpacity`, the Nearby font settings, `nearbyOnTop`, `nearbyHideHeader`, `nearbyKeepLine` and `nearbyAnimate`. Position and lock stay separate. Coordinates are stored in screen units, so scaling keeps the corner in place.
- The Nearby window's title is **Nearby** instead of BuffTap. Nearby help text now says the Target page decides what strangers are offered, and settings search for **Include in Nearby** highlights the spell list for classes without the Paladin button.
- Target page: the **Target** and **Nearby** checkbox columns are side by side, headings are aligned with their columns and the class selector no longer touches the Nearby checkbox.
- Test builds only: `/bt here test` toggles a session-only sample list. Its rows are never armed and its clicks do nothing. Public builds refuse it.

## Known limits

- The window can't be used in combat, because the game doesn't let addons change secure buttons during a fight.
- With **Click it in the window** rules and the window switched off, nothing offers those rules until it is switched on again.
- The tooltip of the Nearby status button is not translated yet.

## Verification

The full release suite passed 5,516 checks with 0 failures in the mocked Lua 5.1 client (`docs/reviews/1.36.1-full-suite.txt`). It includes an upgrade test that loads settings saved by the released 1.36.0 code. The betas were also tried in the live Forever client and worked in general play. Portals, loading screens and combat at every point of a gear change were only checked against the mocked game API.

# BuffTap 1.36.0

## Added

**Situational** lets players make their own rules for the places they actually play. Set up a reminder for a potion in one raid, wear swim gear when you go underwater, or keep a personal spell on your list only in the zones you choose. The page is opt-in. Start with a preset or a supported item, then combine places, exceptions, movement and group conditions. Rules can use the shared Situational icon, the usual BuffTap binding, or a plain reminder. Gear can also swap automatically between fights, with a choice of what to do afterward.

- `PlaceRules.lua`, `PlaceData.lua` and `PlacePresets.lua` handle rule evaluation, location data, and the ready-made gear, consumable, coating and personal-spell choices. `PlaceOptions.lua` provides the editor, grouped selectors and bag-item drop target. `PlaceIntro.lua` adds a one-time introduction and `/bt new` can open it again.
- Rule order and conditions stay with the character. Same-class settings copies can include rules. `CopyPlaceRulesFrom` copies the rules in another character's current setup that fit this class, without duplicates. Gear recovery stays in `BuffTapDB.placeGear` and `BuffTapDB.placeHands` and is excluded from exports. The icon's position, size, name and sound follow the general profile. Situational starts off on upgrade. No migration is required for the public 1.35.1 settings. Imported rules with invalid state or group restrictions are switched off.
- Items and spells use secured click actions through `PlaceIcon.lua` or `PlaceQueue.lua`. The main button allows mounted Situational actions only when its state driver is confirmed. Gear uses `C_Item.EquipItemByName` out of combat, with `C_Item.GetItemGUID` to identify the original piece. The restore command and binding go through changed slots in sequence.
- The empty rule editor, the page switch tooltip and the introduction say that Situational is optional fine-tuning, that the everyday pages cover normal buffing, and that an available rule comes before the everyday consumable or weapon reminder for that effect.
- Ready-made rules for nine protection potions start with suggested raids for that kind of damage (`PlacePresets.lua`). Onyxia's Lair, Hyjal Summit and Barrow Deeps follow Forever raid guides. Molten Core, Blackwing Lair, Ahn'Qiraj Temple and Naxxramas follow Classic guides. Holy protection and other potions whose best place is unclear still start empty.
- **Weapons after fishing** (`PlaceFishing.lua`) records the usual weapons per character. After a recognized Fishing cast, the wait is 30, 60, 120 or 300 seconds. Mounting, changing zones or finishing combat can shorten it. A cast only counts for the pole it was made with. The main hand goes first. A pending off-hand is saved for recovery through **Restore my usual gear** or `/bt gear`, and **Keep these weapons** gives it up. If an edit, import or settings copy changes the rule during a swap, the swap needs a new click.
- Situational rules track main-hand imbues and coatings separately. A recognized poison, imbue scroll or Warlock stone can satisfy its own rule while an oil or sharpening stone has a separate reminder. Sebacious, Numbing, Atrophic and Occult Poison count as coatings, because their spells use the coating effect. Uncertain enchant data is handled conservatively.
- When the main button cannot offer a rule, the separate icon can take over. An available Situational action, a use awaiting confirmation, or an active effect can suppress the matching everyday reminder.
- The Consumables page has a line that opens Situational.
- The editor shows your current location in its own strip above the conditions.

## Fixed

- Gift of Arthas could be marked unusable on a character without mana. BuffTap now accounts for the client's separate no-mana flag on a character that has no mana pool. Thanks to rowdy82 for the report. [Issue #17](https://github.com/Hitshade/BuffTap/issues/17)
- Weapon reminders now check the slot the selected poison uses. Sebacious, Numbing, Atrophic and Occult Poison use spell effect 54 and the coating slot, like oils. Before, their reminder read the imbue slot. It could offer to replace an active oil, or stay silent while the coating slot was empty and another poison was active. A selected oil or stone that fits the weapon takes precedence on that hand (`WeaponChoiceState` and `WeaponActionFor` in `WeaponCoatings.lua`).
- Searching settings for an exact title in Korean could find nothing. The search treated a byte inside a Korean letter as a space. Only plain spaces are trimmed now.

## Known limits

- Situational spells target you. Spells and items require input. Gear swaps wait for combat to end and require readable item identity. If the game has never named a rule's zones, BuffTap may keep your gear on until your location is clear. Use `/bt gear` to request a restore. An originally empty slot has no previous item to put back.
- Automatic gear changes never equip an unbound item, and leave two-handed and off-hand conflicts alone, except when putting weapons back after fishing.
- The implementation history is in [the 1.36.0 beta history](../../docs/reviews/1.36.0-beta-history.md).

## Verification

In the Forever client, the owner confirmed with a test script that an addon can equip a trinket while mounted and put the previous one back. The finished feature was checked against the mocked game API only, apart from owner feedback on beta reminders and the settings page.

- Full mocked Lua 5.1 release suite passed 5,411 scenarios with zero failures.

# BuffTap 1.35.1

**Added**
- `supplyReagents` adds opt-in Supplies rows for Mage, Priest, Druid, Paladin, Shaman, Warlock and Rogue without enabling supply warnings. Selectable lower ranks of Prayer of Fortitude and Gift of the Wild get their own item rows, and spells that share a reagent share one row. Rebirth still follows its highest known rank. Settings are keyed by item ID. Settings from the earlier local candidate move to the item of the highest known rank when that rank can be read. Hand-tracked rows take precedence.
- `ReagentEconomyActive` reads perk spell 1225503 through `C_SpellBook.IsSpellKnown` and `IsPlayerSpell`. Covered rows enter a `waived` state that never warns. If neither call answers, covered rows stay `unknown` and do not warn. Coverage comes from the perk's class spell masks in client data build 1.60.1.71619.
- The search entry and imported switch are class-bound. Talent, trait, spec and spellbook changes coalesce a refresh even when warnings are off and Supplies is open. Cold or unreadable spellbook data gets a bounded retry.

**Fixed**
- Limit the secure Feed Pet bag and slot attributes to left-click and clear them on disarm or lockdown. If the validated feeding click leaves an item cursor open, show Escape guidance and release an unconfirmed attempt. Never cancel the player's cursor from an addon callback.
- Treat unreadable slot IDs as incomplete in both Hunter food scans. Auto can use a verified candidate from a partial scan without caching the choice, while Supplies reports unknown stock and suppresses alerts.
- `WeaponActionFor` no longer returns the manual out-of-stock reminder for a missing Firestone or Spellstone at zero Soul Shards. The create action was already withheld there, which left an icon and alert with nothing to act on. An unreadable shard count keeps the earlier behavior, and carried stones are still applied. Reported by Optix.
- The same manual reminder no longer replaces a paused create action. While `CanCreateWeaponStone` is true (application enabled and a create rank known), movement, low mana, full bags or a dismissal leave the slot empty. Remind-only setups and unlearned stones keep the manual reminder.
- `SoulstoneCandidate` checks the Soulstone cooldown before offering Create Soulstone, through `C_Item.GetItemCooldown` for the stone it would create. It also remembers your own Soulstone use for 30 minutes in the session, because the client may not report a cooldown for an item you do not carry. That memory does not survive a reload.

**Known limits**
- Slow Fall, Levitate, Water Breathing, Water Walking and Blind are outside the perk's masks, so their reagents still warn when ticked. This has not been confirmed in game.
- Poison ingredients are not tracked; finished poisons already are.

The owner read the perk state in the Forever client on one character with it and one without. The rest was checked against the mocked game API only.

- Full mocked Lua 5.1 release suite passed 5,090 scenarios with zero failures.

# BuffTap 1.35.0

- Added an opt-in Hunter readiness notification for a living pet in the Content or Unhappy state. Readable mood and pet aura data are required. Active Feed Pet Effect suppresses the notice. Pet events refresh the reminder independently of call and revive reminders.
- Allow hunters to designate one item for click-only feeding. A separate secure button targets the selected bag slot after rechecking pet identity, diet, food, and feeding state. The main reminder binding and macro do not feed the pet.
- Reload the selected item's metadata as needed and accept both dragging and click-to-place. Handle carried bag slots, locked or missing food, pet combat and spell usability. Movement, mood updates and other spell casts no longer clear and replay the feeding alert; only a changed pet or vehicle clears it. Hold repeat feeds after a successful cast until its aura is observed or the confirmation window expires.
- Align the Hunter readiness switches and place the food control beneath the feeding switch.
- Add a Hunter-only Auto preference, off by default. When no item is pinned, select the lowest tier of known plain food in carried bags that keeps its full benefit at the pet's level (food item level plus five), then the smallest stack. Require a matching healing-only item spell and native diet approval, with a required level no higher than the pet's. Include the newer Forever plain foods. Cache complete scans only, so a locked slot or unready diet or item data cannot leave a stale empty result. Pinned food also uses its smallest stack. Revalidate the exact item and slot at click time. An unavailable pin does not fall back to Auto. While cheaper food is still loading, Auto waits for up to three metadata requests instead of arming a dearer stack.
- Suppress the absent-pet notice in `PetReadinessCandidate` for hunters with Lone Wolf (passive talent 415370, through `IsSpellKnown` or `IsPlayerSpell`). A visible dead pet still offers Revive Pet. If the client does not report the talent, the earlier reminder behavior remains.
- Add `supplyHunter` (Hunter-only, off by default) to Supplies. `auto:ammo` follows the ammo slot while a bow, gun or crossbow is equipped, and remembers the last ammo for the session when the slot empties. `auto:petfood` counts the pinned food, or all carried food Auto could feed to the current pet. Thresholds are stored per role. Items in `supplyCustom` keep their own rows. Tracked ammo and pinned food get no second row; the Auto food total still includes food tracked by hand. Changing the food pin or feeding switches refreshes the row and its warning. Missing pet, diet or item data reads as unknown and never warns. The option does not change `suppliesEnabled`; without it there are no alerts. No migration is needed. A Hunter-only row under Pet and tracking opens Supplies and changes no setting.
- Add `supplyShards` (Warlock-only, off by default) to Supplies as `auto:shards`, defaulting to warn below 3 and want 10. Readiness creation and summon actions other than Imp stay unarmed at zero shards, which previously gave no notice. A Soul Shard row in `supplyCustom` takes precedence, and `suppliesEnabled` is never changed.
- Add a per-entry `anywhere` flag to `supplySettings`. `SupplyVisibleWarnings` filters the reminder icon, its count and its tooltip outside resting areas; `supplyAnywhere` still shows every entry and keeps the per-entry choices. `InitSupplies` fills a missing flag with true for `auto:` rows and false otherwise, so existing rows behave as before. Chat, sound and ready-check summaries are unaffected.
- Align Supplies column headers with their fields, refresh an open row tooltip when its count settles, wrap long translated switch labels, and even out the Hunter readiness card.
- Added lock and unlock terms to the existing reminder-position search destination.
- Thanks tovrin for the feeding suggestion and for explaining how they searched for positioning.
- Full mocked Lua 5.1 release suite passed 5,066 checks with zero failures. Native feeding, the Lone Wolf talent check, the ammo slot and the new layout were checked against the mocked game API only.

# BuffTap 1.34.15

General reliability and upkeep for WoW Forever.

- **Group buffs and maintenance.** Use the selected group spell's rank when counting eligible refreshes and maintain equal-rank refresh timing. Refresh Group check when evidence for Divine Spirit or Kings changes. Keep cleanse and resurrection cooldown wakes through reminder selection and respect dismissal.
- **Class and item reminders.** Track Battle Shout in Combat expiry, allow more time to confirm Mage familiar scrolls, and retain pending mana gem creation. Retry incomplete item metadata with backoff and keep PvE item setups out of battlegrounds.
- **Supplies and settings.** Check level requirements for tracked consumables and coatings. Keep enabled stock alerts available while resting. Correct profile import and per-spec reset behavior, with no new settings required. Improve picker labels, search, preview layout and font fallbacks.
- **Performance and tooling.** Reduce repeated aura and item setup reads. Preserve extra files on install and verify the installation destination. Keep cooldown estimates based on last readable data where combat hides auras.

- Full mocked Lua 5.1 release suite passed 5,014 checks with zero failures.

# BuffTap 1.34.14

- Use catalog rank order and explicitly paired spell tiers to defer weaker party and raid buff reminders through the stronger aura's expiration. The normal aura update path rechecks early removals. Evaluate the actual group spell rank separately for expiring stronger coverage, so a suitable group refresh still qualifies while the weaker single-target action waits.
- Route matching stronger-aura rejections on party and raid recipients into the existing ten-second recipient/spell retry when a fresh aura read cannot verify the stronger rank. Reagent group casts with a fallback scope use their existing singles fallback. Manual dismissals and saved preferences retain their behavior.
- Thanks to Lufia_TM for the report.
- Full mocked Lua 5.1 suite: 4,990 checks passed with zero failures.

# BuffTap 1.34.13

- Keep Remove visible for Supplies rows derived from Consumables or Weapons, and show the source-specific tooltip on hover. The button is enabled for custom Supplies entries. Thanks to techwolf for reporting the confusing control.

- Full mocked Lua 5.1 suite passed 4,985 checks with zero failures.

# BuffTap 1.34.12

- Add an opt-in Paladin Righteous Fury condition. Require a party instance and a readable native Tank assignment at selection and click time.
- Add left and right reminder label anchors in the live icon and preview. Size and center side previews using the visible label widths. Anchor stacked labels by their edges with a fixed vertical gap. Reserve space below the icon only for labels placed there. Thanks to Jonexe for both suggestions.

- Full mocked Lua 5.1 release suite passed 4,984 checks with zero failures.

# BuffTap 1.34.11

- Add opt-in Mage readiness support for the highest learned mana gem. Recheck bag stock at click time.
- Register three Mage-only familiar scrolls as a mutually exclusive Utility choice. Preserve active familiar auras and allow time for the summon to finish before confirming the effect.
- The full mocked Lua 5.1 release suite passed 4,981 checks with zero failures. Live testing is pending. Thanks to Bendo14 for the requests.

# BuffTap 1.34.10

- Add a profile-backed 16–44 px size setting for manual consumable buttons and apply it to the preview, row spacing, overflow and detached holder. Default to 22 px for existing profiles. Keep the main icon size independent and preserve exact search ranking when a query includes bare numbers.
- Full mocked Lua 5.1 release suite passed 4,978 checks with zero failures.
- Thanks to justme_39365 for reporting the sizing gap.

# BuffTap 1.34.9

- Add opt-in general macros for the main queue and a separate Nearby action-bar slot. Creation reuses matching macro bodies and uses an available name across general and current-character slots.
- A separate Nearby slot removes Nearby from the main queue without requiring a physical Nearby binding. The dedicated macro selects the same ready visible row as the direct Nearby key, uses the shared click validation, and clears its protected payload after the click and whenever the safety driver blocks it.
- Keep direct gamepad capture for the main and Nearby bindings. Preserve the selected chord and save it on release. Add translated setup text, macro feedback, and settings search entries.
- Thanks to Trickerie for suggesting action-bar access for Gamepad UI.

- Full release suite (mocked Lua 5.1) passed 4,977 checks with zero failures.

# BuffTap 1.34.8

- Register Rumsey Rum Light, Dark, and Black Label as opt-in Utility items with verified use and aura spells.
- Mark Alcohol and Blasted Lands as separate exclusive lines. Defer item use while another recognized aura from the same line remains active.
- Organize the Utility picker into searchable, collapsible categories.


- Full release suite (mocked Lua 5.1): 4,965 passed, 0 failed.

# BuffTap 1.34.7

- Add 24 opt-in stat scroll items to the Utility checklist, grouped by stat and rank. Preserve the existing setup, specialization, click, and keybind behavior.
- Resolve scrolls to their exact self-targeted item action. Suppress reminders while a higher scroll rank or a recognized overlapping class buff, elixir, or Juju is up.
- Add a collapsible Scrolls group and a Settings Search shortcut to the Utility chooser.

- Full release suite (mocked Lua 5.1): 4,962 passed, 0 failed. The owner also checked the picker in game on beta1.

# BuffTap 1.34.6

- Gate the Sleeping Bag XP reminder and sound on a verified carried Cozy Sleeping Bag. Refresh on bag updates so bank deposits and withdrawals are reflected. Camp Benefits remain independent.

- Full release suite (mocked Lua 5.1): 4,957 passed, 0 failed. Bank deposit and withdrawal also verified in game on beta1.

# BuffTap 1.34.5

### Buff reminders

- Compare readable buff ranks for personal reminders and eligible party and raid recipients in PvE instances. Equal-strength group versions satisfy coverage. Existing assignments, buff choices, and charge thresholds still apply.
- Keep rank-only upgrades out of automatic reagent thresholds. The explicit solo group-spell preference can offer a stronger group spell when it improves on your best learned single-target rank. Recheck coverage on click.

### Group check

- Report low-rank class buffs and verified low-rank party effects separately from missing buffs. Evaluate Paladin auras and Blood Pact within their subgroup. Raid expectations account for trained ranks, verified spell-book ranks, and whether Divine Spirit is available.
- Keep the quick strip on one row with icons and counts for busy checks. Closing Details returns to the strip when confirmed gaps remain.

### Verification

- Full release suite (mocked Lua 5.1): 4,954 passed, 0 failed. Locale audit passed across 11 client locales.

# BuffTap 1.34.4

### Fixed

- **Thank-you and Return-the-Favor reliability (reported on CurseForge by antarek):**
  - `Nearby.lua` (`ScanFavors`): falls back to `B:AuraCasterGUID("player", a)` when `sourceUnit` is nil/empty/secret, scans up to 255 slots without aborting on secret/unreadable slots, preserves tracked `favorAuras` when any slot is unreadable, accepts auras with secret `expirationTime`, and primes on `SyncNearby` and `PLAYER_ENTERING_WORLD` so the first incoming buff after login or reload is not swallowed.
  - `Nearby.lua` (`NearbyCastSucceeded`): records `favorGiven` and clears `favors` on successful casts even when `nearbyCastResult` is turned off.
  - `Helpers.lua` (`ObserveSoloThanks`, `DispatchSoloThanks`): settles the baseline across two identical scans on readable auras even when an unrelated aura slot is unreadable, updates `pending.guid` when a caster GUID becomes readable on retry, and falls back to `OfferManualThanks` when a queued delayed auto-emote loses its live unit before dispatch.
  - `ManualThanks.lua`: re-checks `state-safety == "blocked"` right after creating `manualThanksBindingOwner`.
- **Main keybind, Nearby & Cleanse:**
  - `BuffTap.lua` (`PreClick` / `PostClick`): ignores paired `LeftButton` release events after a key-down press (preventing `NoteNearbyClick(nil)` from wiping Nearby cast feedback and redundant group teardown) and returns after `ValidateNearby` + `PrepareNearbyCast` so Return-the-Favor early refreshes are not cancelled by the non-favor `B:Missing` fallthrough.
  - `Cleanse.lua`: `SelectCleanse` gates Nearby cleanses on `NearbyOnMainKey()`, `NearbyRunning()`, and `NearbyPauseReason()`; `ValidateCleanse` checks `ActionPauseReason(action)` instead of `ReminderPauseReason()`; casting/channeling checks fail closed on `A.Call` errors.
  - `Nearby.lua`: clears `nearbyDragging` on combat entry and stops moving on combat exit; `NearbyGroupActions` respects `NearbyPauseReason()`.
  - `BuffTap.lua`: stops storing unbounded `nameplate*` entries in `pvpStates` (clearing `pvpStates` on roster/zone changes), and resolves root keys (`b.singleKey or b.key`) in `/bt enable`, `/bt disable`, and `/bt priority`.
- **Live combat-entry, Camping, Consumables & Profiles:**
  - `Extras.lua` & `Convenience.lua`: passes an explicit `enteringCombat` flag from `PLAYER_REGEN_DISABLED` into `FinishMovingFrames` and `SetEditModeActive` so moving frames into combat neither re-runs `Refresh(false)` nor reopens Options while `InCombatLockdown()` is still false. `ApplyNearbyBinding` now fails closed on `state-safety ~= "ready"`. Quick Menu master toggle now calls `InitSupplies()` and `UpdateCamping()`.
  - `Camping.lua` & `IconEffects.lua`: `UpdateCamping(enteringCombat)` hides the camp reminder and snooze menu on `PLAYER_REGEN_DISABLED`, hides when `db.enabled` becomes false, fixes `"bounce"` via `frame.icon or frame.art`, appends frame size to the effect cache key, and cancels `effect-urgency` in `StopIconEffect`.
  - `ManualConsumables.lua`: hooks `OnAttributeChanged` on `caption` and manual item buttons so leaving Stealth rearms immediately, and dims disarmed buttons when `state-safety ~= "ready"`.
  - `Consumables.lua` & `WeaponCoatings.lua`: preserves `itemRequestState` backoff across `ItemDataResult(id, true)` until `loaded and spellID` are observed (eliminating 20 Hz reload storms), and fails Shaman dual-wield detection closed on unreadable off-hand state.
  - `CombatExpiry.lua` & `Engine.lua`: deduplicates `PlanCombatExpiry()` by `coverageFamily` (tracking all ranks of same-family self buffs), falls back to live aura duration, and checks `b.key`, `b.name`, and localized spell names in `BuffDuration(b)`.
  - `Engine.lua`, `GroupFallback.lua` & `Profiles.lua`: skips pet entries in `BlessingGreaterSafe`, adds `buffPets` to `classSpellKeys`, adds `nearbyInInstances` to `shared` (preserving legacy per-character booleans on load), guards `BlessingActionAllowed` against `nil == nil` GUID matches, and prevents empty folded names from poisoning `coverCache`.
  - `Safety.lua`, `BuffQueue.lua`, `SmartShift.lua`, `GroupCheck.lua`, `Readiness.lua`, `CombatCleanseGrid.lua`: fails closed on unreadable party units in `PvPActionAllowed`, skips `CollectBuffQueue` when hidden, clears SmartShift intent on `PLAYER_DEAD`, reconciles `groupCheckDismissedRoster` on combat exit, adds `AuraCasterGUID` fallback in `SoulstoneCoverage`, and wraps `retire()` teardown in `pcall`.
- **UI, Options, Search, Fonts & Localization:**
  - `Options.lua`: keeps `BuffTapNearbyIntro` visible when enabling Nearby for the first time; searches English, localized name, and localized source in searchable dropdowns; preserves accented characters on non-ASCII sidebar headings; wraps static `addHelp` fragments in `L(...)`; uses `className(row.class)` for blessing exception headers; uses `T.FontName(...)` in `CaptureBinding` and `MoveAnchor`; parents `BuffTapItemPicker` safely when Options has not opened; uses `ItemEditScope` / `ActiveItemScope` in Consumables picker title and row tooltip; registers coating/soul/demon menus with `activeSelector`; adds combat guards in `check()` and `campingResume`.
  - `OptionsStyle.lua`: prefers `SECTION_ICONS`-matching keys in `englishTitle` reverse lookup to eliminate collisions across 6 locales.
  - `VisualOptions.lua` & `OptionsRefinement.lua`: uses `GameplayFontPath()` for `"default"` font choices, skips `PreviewChoiceFont` across mismatched UI/client scripts, localizes the reminder preview spell name, and adds combat guards with revert on refinement checkboxes.
  - `Onboarding.lua`, `BuffSoundOptions.lua`, `SituationOptions.lua`, `SettingsFinder.lua`: sets `f.stage = "features"`, refreshes Options on `BuffSoundEditor` hide/toggle and reverts failed toggles, hides `Group spells...` for non-group-buff classes, folds typographic quotes/punctuation, and closes the Nearby guide when searching into Nearby.
  - `Locales/*.lua`: added 15 missing UI strings across all 9 locale files (`1,946` keys each, `0` audit errors).
- **Stable review correction:** `Helpers.lua` (`ObserveSoloThanks`) tested an empty baseline with `#current==0`, but `current` is keyed by aura instance strings, so the length was always 0. It now uses `next(current)==nil`. This branch only runs when a thank-you option is toggled; the normal settle path was already correct.
- **Stable review corrections from the full suite:** (1) `SoulstoneCoverage` again decides ownership with `UnitIsUnit(sourceUnit,"player")` and fails closed when that unit does not exist; the beta's `AuraCasterGUID` fallback is kept, now used only when the aura carries no caster unit. (2) `SmartShiftBegin` no longer replaces a pending intent when a second press asks for a different buff before the form exits, restoring the original-cast guarantee covered by `test_smartshift_reliability`. (3) The key-up skip in the main button's `PreClick`/`PostClick` is kept: the secure action fires on key down only (`useOnKeyDown`), and a second press is still revalidated, so `test_readiness` now asserts that the release enqueues nothing and a second press finds no secure spell. (4) `test_mage_release` now expects item-data backoff to persist after a load success until spell data is readable, matching the intended `Consumables.lua` change.

### Tests

- New `tests/test_audit_fixes_1344.py`, registered in `tests/run_release.py`, and extended `tests/test_favor.py`. Focused mocked Lua 5.1 runs during 1.34.4-beta1 ended with 0 failures after fixes.
- Full release suite on the final 1.34.4 source (mocked Lua 5.1): 4,922 PASS / 0 FAIL (`docs/reviews/1.34.4-full-suite.txt`). Not tested in the live WoW Forever client by the release agent.

## 1.34.3

### Added

- Class helpers can save the current character as the Oath of Light recipient directly. The self and current-target actions share GUID and name validation and use the existing character-specific assignment. Combat protection and learned-spell checks still apply.
- The Nearby buffing card links to Target configuration for classes with nearby buffs. The existing Back action returns to Nearby. The link leaves the configured buffing modes and saved recipient filters intact.
- Localized the new controls and assignment feedback across all supported languages. Thanks to F_O_R_K_S for prompting both changes.

### Fixed

- Secondary Buff Queue clicks share the main reminder's role check. Both re-read role eligibility for role-filtered buffs and preserve explicit Target behavior.
- Group check uses the outgoing chat locale for blessing detail, records full-window dismissal the same way as the strip, closes the strip when BuffTap is disabled, and refreshes consumable coverage when Group check everywhere changes. Connected, identified players who are dead still count toward the group's buff requirements, while their own auras remain unchecked. Divine Spirit requires talent evidence and is scanned once per aura.
- Toggling Party and raid buff requests starts or stops Nearby in PvE instances immediately. The minimap shortcut can reopen a paused Nearby window without flipping the persistent switch off first.
- Older same-class imports that lack role-based self choices default to Follow my role for the imported group plans. The selector closes on group view changes and has localized help and search terms.
- Oath self-assignment works with confirmed player identity during incomplete raid roster updates. Both assignment and load validation reject malformed IDs, Clear removes stale confirmation text, and French Oath button labels are shorter. Page shortcuts also clear any prior search notice.

### Validation

- The stable release suite and mocked Lua 5.1 results are recorded in `docs/reviews/1.34.3-full-suite.txt`.

## 1.34.2

### Fixed

- Personal buffs honor the saved Also on me preference while grouped with group buffing disabled. A saved role filter no longer overrides this preference.

### Added

- Role-based party and raid assignments offer Follow my role, Always include me, and Skip me under On me. Explicit choices are saved separately per buff and group type. Existing class-based self preferences are retained.

### Validation

- Full mocked Lua 5.1 suite results are in `docs/reviews/1.34.2-full-suite.txt`. The owner checked the beta in game.

## 1.34.1

### Fixed

- **Tanks/Healers role mode never applied to you.** `RecipientAllowed` (`Engine.lua`) routes the `player` roster entry through `SelfRecipientAllowed` only, while every other member goes through `GroupRecipientAllowed`, which applies `BuffRoleMode`. So with a single-target buff such as Thorns set to Tanks, the "Also on me" switch (`buffSelf`) alone decided: on, you got it even when you were not a tank; off, you never got it even when you were. This affected parties and raids alike, since the raid roster also represents you as the `player` entry. Reported on CurseForge by Nangz.
- `SelfRecipientAllowed` now checks the buff's role mode first: in a party or raid with Tanks or Healers chosen, you qualify only while `UnitRole("player")` matches (role mark, assigned group role, raid main tank assignment, or the tank-aura guess when enabled), and `buffSelf` is not consulted. By class mode still honours `buffSelf`. Solo is unchanged: you always qualify. The same function feeds the combat expiry plan (`CombatExpiry.lua`) and broadcast recipient safety, so both follow the fix.
- The click-time role recheck (`BuffTap.lua` PreClick) now covers an action aimed at you, not only other members, so a cast is cancelled if your role changes between selection and click.

### Changed

- Groups page (`Options.lua`): "Also on me" is hidden while Tanks or Healers is chosen for a buff, and the rows below close the gap in both layout passes. Its help text now says your own role decides in that mode (all nine locales updated).

### Tests

- New `tests/test_self_role_1341.py` (11 tests: party and raid, tank and not tank, Also on me on and off, raid main tank assignment, Healers mode with Dampen Magic, By class mode, solo, role lost before the click, and the hidden switch), registered in `tests/run_release.py`. Seven of them fail against 1.34.0 and all pass with the fix.
- Full release suite on the final 1.34.1 source (mocked Lua 5.1): 4,879 PASS / 0 FAIL (`docs/reviews/1.34.1-full-suite.txt`). Not tested in the live WoW Forever client.

# BuffTap 1.34.0

### Added

- **Quick strip for automatic Group check display** (`GroupCheck.lua`: `BuildGroupCheckStrip`, `DrawGroupCheckStrip`, `UpdateGroupCheckStrip`, `ScheduleGroupCheckStrip`). Automatic display (`helperCoverage` with `groupCheckAuto`) no longer opens the full window. It shows a one-line strip of confirmed gaps per check (icon, name, count) only when at least one checked player is missing something. Report posts the existing one-line-per-check report through the shared `ReportGroupCheck(source)`; Details opens the full window; close dismisses the strip until the roster signature (mode and member count) changes. The strip is draggable and saves `groupCheckStripX/Y`. Requested by Ollv3.
- **Strip timing:** evaluated after a 4 second settle following roster changes, zone changes, `PLAYER_ENTERING_WORLD` and combat end; while visible it refreshes through coalesced `UNIT_AURA` (0.5 s) and a 3 second poll. When the last gap is filled it shows "Everyone covered" for 2 seconds and hides. It hides at combat start. While grouped with automatic display wanted, an idle check every 10 seconds out of combat (`EnsureGroupCheckIdle`, `GroupCheckIdleTick`; skipped while the strip or window is open, while dismissed, or while a settle is pending) brings the strip back when a buff drops without any roster, zone or combat event. The Helpers refresh pass no longer opens anything and makes no roster API calls while Group check is closed; it only closes stale windows when the group ends.
- **Unchecked players are never treated as covered.** Out of range, Unreadable, Offline and Dead players form an amber "Not checked" chip on the strip (`uncheckedGap`) and an amber status line in the full window naming each player and state. The full window shows a green "Everyone is covered." line (ready-check icon) and green footer only when there are no gaps and every player was checked. A visible or ready-check strip with only unchecked players stays with "No gaps found" and Report disabled instead of claiming coverage.
- **Right-click on a Food, Flask or Elixir chip** turns that consumable check off (`SetGroupCheckCheck`) and prints a local note. Class-buff chips ignore right-click.
- **Ready check** (leaders and assists with `groupCheckReadyCheck`) shows the strip even with automatic display off. It prints a local "everyone covered (n of m readable)" line only when every player was checked and nobody has a gap. An already open full window is refreshed instead.
- **Raid strip tooltips** list players by subgroup, one line per group with class-coloured names, so even a 20-name list stays within eight lines.

- **Nearby pauses in dungeons and raids** (`Nearby.lua`: `NearbyPausedHere`, `NearbyRunning`). Inside a `party` or `raid` instance, `SyncNearby` unregisters the nameplate, cast and error events, `NearbyEntry` returns nothing and the window hides; it resumes on the next `PLAYER_ENTERING_WORLD` outside. Battlegrounds and arenas are unaffected, and so is anyone with party and raid buff requests on (`groupRequests`), since those list the group's own buffers in Nearby (the dungeon chat request path, found by `test_group_providers_1311` in the first final-source suite run). New profile field `nearbyInInstances` (default off) and a "Show in dungeons and raids" switch on the Nearby page (settings search `nearby.instances`). Opening the window yourself (`ShowNearbySetup`, `ToggleNearby`) inside an instance sets a session override that lasts until the next loading screen.

### Changed

- **Blessings** (`blessingSuits`, `blessingState`, `blessingMissingText`): Group check counts Might, Wisdom and Kings. A player's count includes only kinds that suit their class (Might not for Mage, Warlock, Priest; Wisdom not for Warrior, Rogue; Kings once seen on anyone or known by the local paladin), capped by the number of paladins. Missing suitable kinds are named in the report, strip tooltip and party Missing column ("Cora (Wisdom, Kings)", or "1 of Wisdom/Kings" when fewer are needed than remain). Raid table rows keep the compact have/need fraction for column alignment.
- **Always-on checks:** class buffs (including Blessings and Divine Spirit) and party/raid effects are always checked. `CHECKS` is now Food, Flask and Elixirs; saved `buffs` and `party` values are ignored. The full window shows three checkboxes.
- Group and party effect strips no longer emit "No paladin aura" or "No shaman" warnings; they show only effects present.
- Conveniences: the automatic switch is now "Show missing buffs in" with updated help and settings-search title. `ResetGroupCheckPosition` also resets the strip position and moves a visible strip back.
- Beta-only sample views (Party view / Raid view buttons, `/bt check sample party|raid`) stay gated by `GroupCheckSamplesAllowed()`, which requires a version containing "beta". They are not reachable in 1.34.0.

### Tests

- New `tests/test_group_check_strip_1340.py` (23 tests: settle delay, gaps only, covered fade, idle return after a buff drops, no roster calls while closed, unchecked players on strip, window and ready check, right-click, tooltips and raid grouping, dismissal by roster, Details, report throttle, combat, automatic settings, ready-check paths, beta-only samples, slash command, position save and reset), registered in `tests/run_release.py`. New `tests/test_nearby_instances_1340.py` (5 tests: pause and resume around a dungeon, raids paused but battlegrounds not, the opt-in switch, party and raid requests keep it running, and opening the window yourself until the next loading screen). `tests/test_group_check_13216.py` updated for strip auto display, always-on class buffs, three checkboxes, no aura warnings, class-suitable blessings (Might, Wisdom, Kings), and a stable-version solo refusal.
- Focused mocked Lua 5.1 runs during betas 1 to 5 (0 failures each). Full release suite on the final 1.34.0 source (mocked Lua 5.1): 4,868 PASS / 0 FAIL (`docs/reviews/1.34.0-full-suite.txt`). Not tested in the live WoW Forever client.

# BuffTap 1.33.1

### Fixed

- The options window could reopen with its sidebar on Conveniences and an empty page area. Root cause: the helper combat handler in `Helpers.lua` still hid `B.helperWindow` on `PLAYER_REGEN_DISABLED`, a leftover from when the helpers were a separate window (present since 1.0.0). `helperWindow` has long been the Conveniences page inside the options window (`Options.lua`), so every combat start hid that page, even with options closed. Reopening calls `B:Options()`, which showed the window without re-selecting the active tab, so the stored `activeTab` pointed at a hidden page.
- Removed the stale page hide; the options window already closes itself at combat start. `B:Options()` now re-shows the active page whenever it was hidden while the window was closed, so no other path can produce a blank page the same way.
- An owner report also mentioned Consumables; no path hiding that page was found, so that report is not confirmed separately.

### Tests

- `tests/test_helpers.py`: the combat test now checks that combat closes the options window, leaves the Conveniences page selected and reopens with content. A new test hides the active page while the window is closed and checks that reopening shows it again and only it. Both fail against 1.33.0 and pass with the fix.
- Full mocked Lua 5.1 release suite on the final 1.33.1 source: 4,839 PASS / 0 FAIL (`docs/reviews/1.33.1-full-suite.txt`).
- The owner confirmed the fix in the WoW Forever client with the 1.33.1-beta1 build, whose code is identical to 1.33.1 apart from the version text and notes.

# BuffTap 1.33.0

### Added

- Replaced the party coverage overlay with `GroupCheck.lua`. Raid view groups missing effects by spell or consumable and adds subgroup tags, per-group filtering and group effect summaries. Party view presents per-player gaps and observed active effects. Registered `/bt check` and `/bt groupcheck`, minimap and broker Ctrl-left-click, title-bar position persistence, and separate automatic and role-gated ready-check options.
- Class-buff evaluation uses roster class and level, supported buff-family coverage and positive evidence for talent buffs. The blessing estimate compares distinct Might, Wisdom, Kings and Light against the number of qualifying paladins and class-appropriate kinds. The existing `helperCoverage` profile flag controls automatic opening. Added profile fields for group type, ready checks, selected checks and open-world consumable checks.

### Changed

- Added a bounded, explicit group-chat report. It takes a fresh roster and aura snapshot, groups names by missing effect, splits long lines, caps output and throttles repeated sends. The subgroup display filter applies to the window. Reports go to the applicable party, raid or instance channel.
- Group check reads supported food, flask and elixir auras, including all catalogued elixir families. Consumables default to instance-only coverage. The visible window coalesces aura events for watched units. Roster and connection changes cause a full scan. A once-per-second availability check runs only while the window is open. Range or life-state changes rescan the roster and recalculate provider eligibility.

### Fixed

- Raid summaries use the selected subgroup's eligible checks. Unavailable coverage is shown in a neutral state, and a subgroup with no applicable checks receives no green readiness mark.
- Restore reminders uses the same section frame as the dismiss duration selector, keeping the button above the section background.
- Removed the beta-only party and raid previews, sample reports and localizations. Group check now requires a live party or raid.

### Known limits

- Group check requires a PvE party or raid and closes on combat entry. Missing claims exclude offline, dead, out-of-range or unreadable recipients at the time of the scan. Class-based aura hints indicate roster capability. Temporary weapon enchants on other players are outside the scope.
- Talent detection and blessing counts use observed auras or known local spells where applicable. The count does not identify which paladin supplied each blessing.

### Tests and release evidence

See `docs/reviews/1.33.0-full-suite.txt` for the stable suite results. Live range transitions, font spacing, and chat delivery still need in-game verification.

Thanks to Ollv3 and Fastpoke for the feedback that prompted the overhaul.

## 1.32.15

- **Rogue poisons while stealthed (GitHub #16):** `BasePauseReason()` paused every action in Stealth because most casts and item uses break it. Applying a Rogue poison does not (Patch 1.10.0; confirmed on Forever by the owner). New `B:StealthSafeAction(action)` recognizes weapon reminders flagged `poison` (set in `WeaponCoatings.lua` for Rogue catalog choices and the manual Rogue reminder, never for oils or stones). `Select` offers only that reminder while stealthed, `ActionPauseReason` lets it through at click time, and the reminder tooltip stays available. It is on by default with no new setting.
- **Unchanged:** Oils, stones, buffs, consumables, Nearby and every other action keep the stealth pause; combat, the secure safety driver and the Weapons resting pause still apply; an armed non-poison action is still cleared at the click when Stealth starts. Prowl and Shadowmeld are unaffected because only Rogues have poison choices.

### Tests
- New `tests/test_stealth_poisons_13215.py` (10 scenarios) registered in `tests/run_release.py`.
- Full mocked Lua 5.1 release suite: 4,815 passed, zero failed. The owner confirmed in game that applying a poison keeps Stealth; the stealthed reminder itself is covered by the mocked suite.

### Thanks
- **mexyn** (#16) asked to see poison reminders while stealthed; that request led to checking whether poison application breaks Stealth.

# BuffTap 1.32.14

- Fixed battleground selection exiting before weapon maintenance. The battleground branch now uses the standard weapon selector after self spells and tracking, with the existing click-time validation.
- Added battleground regressions for readable missing poisons, restricted enchant data, combat, and remind-only mode.
- Restricted battlegrounds now check Warlock weapon-stone creation through readiness and revalidate stock and weapon conditions before casting. Consumable validation rejects restricted battleground aura data even if an earlier scan was cached.
- Thanks to **mexyn** for reporting and tracing the Alterac Valley failure in issue #15.

- Full mocked Lua 5.1 release suite: **4,805 passed, zero failed**.

# BuffTap 1.32.13

Reliability, safety and translation fixes from the December 13 Claude and GPT code reviews of 1.32.12.

### Fixed
- **Follow-up review:** Out-of-combat cleanse selection and click validation treat restricted harmful aura types and spell IDs as incomplete scans. A readable aura name alone cannot rule out a protected debuff.
- **Follow-up review:** Warlock weapon-stone creation now waits for the active spec, just like applying a stone. The creation reminder previously bypassed the guard because it was classified as class readiness.
- **Reminder stayed hidden after combat, death or a dismount (`BuffTap.lua`, `BuffQueue.lua`):**
  - **Root cause:** `Commit` refused to arm while `state-safety` was `"blocked"`, but the combat-end and mount handlers refreshed immediately. The client's state-driver manager only re-evaluates `[combat]` on its next update after the event (and `[mounted]` on its 0.2 s throttle), so the refresh saw `"blocked"`, cleared `dirty` and scheduled nothing. The mocked `RegisterStateDriver` flipped synchronously, which hid the race.
  - **Fix:** The main and queue buttons hook `OnAttributeChanged` and request a refresh when `state-safety` becomes `"ready"`. Arming now requires a confirmed `"ready"` state (a missing state no longer counts as safe).
- **One setup or binding error disabled the reminder until reload (`BuffTap.lua`):** `CreateButton` stored the frame before secure setup completed, so a failed `RegisterStateDriver` (including an explicit `false` return) was never retried, and a thrown `ClearOverrideBindings` became a permanent `setupError`. Setup is now split into creation, safety installation and visuals with a `buttonReady` flag, retried out of combat with backoff (1 to 16 s, five attempts). Binding cleanup failures set a separate `bindingError`, keep the payload cleared and retry the same way.
- **Never cleanse could still remove the protected debuff (`Cleanse.lua`):** Selection skipped the protected aura but offered the same removal spell for another debuff of that type; the client chooses which effect a cast removes. `CleanseSpellFor` now vetoes any spell whose removal types (`CleanseRemovalTypes`, covering Paladin Cleanse and Purify) include a protected type on that unit, at selection and at `PreClick`. Out-of-combat only; the in-combat native grid keeps its documented limit.
- **Restricted harmful aura record truncated the cleanse scan (`Cleanse.lua`):** The scan now separates the end of the list from an unreadable record, marks the list incomplete and offers nothing for that unit (`cleanseIncomplete`).
- **Cleanse and resurrection selection errors were swallowed (`Cleanse.lua`, `BuffTap.lua`, `Extras.lua`):** `maintenancePick` records errors in `maintenanceErrors`, shown by `/bt debug` and Full check-up.
- **Enemy corpses could occupy the resurrection reminder (`Cleanse.lua`):** Revive eligibility now requires a readable `UnitCanAssist("player", unit) == true`.
- **Buff pets missed newly summoned or replaced party pets (`BuffTap.lua`):** `UNIT_PET` was registered only by the readiness helper, unit-filtered to the player. A separate frame now invalidates the roster and that pet's aura cache for player, party and raid owners while Buff pets is on.
- **Unreadable active spec fell back to the shared setup (`Situations.lua`, `BuffTap.lua`, `BuffQueue.lua`, `ManualConsumables.lua`):** With per-spec settings on, `SpecUnresolved()` now defers spec-routed actions (buffs, consumables, weapon reminders, queue and manual consumable buttons) and retries through the existing data-pending backoff. `tests/test_dualspec.py` previously asserted the old fallback and was updated.
- **Untranslated weapon reminders (`WeaponCoatings.lua`, `Options.lua`, `Locales/*.lua`):** The on-icon label (`"Main hand • manual"`), name, tooltip reason and Weapons page status were raw English. They now use translation keys; `WeaponReminderSummary(true)` is localized for the options page while diagnostics stay English. 23 keys added to all 9 locale files.
- **Chinese and Korean on a client without those fonts (`OptionsStyle.lua`, `Localization.lua`, `BuffTap.lua`, `ManualThanks.lua`, `ManualConsumables.lua`, `Nearby.lua`):** `T.LocaleFontAvailable` probes the native CJK font once. The picker labels and `SetLanguagePreference` refuse an unloadable language, and a saved one falls back to the game language for the session (`languageFontFallback`, reported by `/bt language status`). Gameplay labels that forced `STANDARD_TEXT_FONT` now use `B:GameplayFontPath()`, which follows the addon language (native CJK font, or bundled Inter for Russian on a Latin client).
- **Reset everything left orphaned profiles (`Profiles.lua`):** A profile used only by this character is reset in place instead of detaching into a new `Name (2)` profile each time. Shared profiles still detach.

### Performance
- **`UNIT_HEALTH`:** No resurrection work in combat; unchanged states return before the spellbook check and reuse the saved table.
- **`UNIT_FLAGS`:** Roster invalidation only when a unit's PvP or free-for-all state actually changes (unreadable state always counts as a change).
- **`SPELL_UPDATE_COOLDOWN`:** GCD observation stays inside the event, but the full refresh runs there only when GCD evidence exists, appeared or disappeared, a cooldown is blocking, or the displayed action is not a spell whose own cooldown reads idle (so a spell that just went on cooldown is still disarmed within the event); otherwise it is debounced. `SpecUnresolved()` reuses the state recorded by `SyncSituation`, adding no spec API calls to the refresh path. No per-event closure.
- **`UNIT_AURA`:** Group, pet and nameplate units use a 0.2 s debounce; player and target keep 0.05 s.

### Tests
- New `tests/test_review_fixes_13213.py` (32 scenarios, including cold loads with failing CJK fonts) registered in `tests/run_release.py`.
- Locale audit: 9 locale files (11 WoW client locales) x 1,830 keys, 0 errors.
- All results are mocked Lua 5.1. Nothing here has been verified in the live Forever client yet.

### Known limits
- The state-driver timing fix follows Blizzard's standard secure-state behavior and needs live confirmation on Forever.
- Never cleanse cannot be enforced for in-combat clicks on the native cleanse grid (unchanged and documented in its safety text).
- Full mocked Lua 5.1 release suite: 4,796 passed, zero failed. The owner approved beta2 after checking it in game.

# BuffTap 1.32.12

- Improved label spacing and readability on the Italian, Portuguese, and Russian options pages.

Fixes GhostvOne's `ADDON_LOADED` SavedVariables language-override bug and expands the Language picker to all 10 supported languages on top of 1.32.11.

### Fixed
- **Saved language override ignored on live reload (`Localization.lua`, `Engine.lua`, `Options.lua`, `Locales/*.lua`):**
  - **Root cause:** `Localization.lua` previously read `BuffTapProfiles.global.languageOverride` only at `.toc` file-load time, when live WoW SavedVariables (`BuffTapProfiles`) are still `nil` (they are restored by the client just before `ADDON_LOADED("BuffTap")`). Meanwhile, `Options.lua` pre-translated `TAB_NAMES` at file-load time and `OptionsStyle.lua` resolved CJK fonts at file-load time. As a result, `B.locale` remained locked to `GetLocale()` after `/reload` even though `languageOverride = "enUS"` saved cleanly to disk.
  - **Fix:** Converted all 9 locale files in `addon/BuffTap/Locales/*.lua` to register backwards-compatible `B.LocaleLoaders[<loc>]` callbacks; added one-shot `B:SyncLanguagePreference()` called from `B:InitDB()` right after `ProfileSettings()` resolves `BuffTapProfiles` (running the chosen loader, pruning all unused locale tables and `B.LocaleLoaders`, and calling `T.ApplyLocaleFonts()`); deferred sidebar `TAB_NAMES` translation in `Options.lua` to raw English keys translated when `B:Options()` builds buttons.
  - Thanks to **GhostvOne** for confirming the French client persistence failure after `1.32.11`.

### Added
- **All-language selector (`Localization.lua`, `Options.lua`, `OptionsRefinement.lua`):** Expanded `B:LanguageChoices()` and the Customization > Interface scrollable `languageChoice` dropdown to offer `auto` plus all 10 supported languages (`enUS`, `deDE`, `esES`, `frFR`, `itIT`, `ptBR`, `ruRU`, `zhCN`, `zhTW`, `koKR`), labeling CJK/Korean options in ASCII (`"Chinese (Simplified)"`, `"Chinese (Traditional)"`, `"Korean"`) unless that CJK locale is active so non-CJK fonts never render tofu boxes in the menu.
- **`OptionsStyle.ApplyLocaleFonts()` (`OptionsStyle.lua`):** Re-evaluates CJK vs. Inter font faces after `ADDON_LOADED` and tracks `T.requestedLocaleFont`, `T.localeFontPath`, and `T.localeFontLoaded`, falling back to `STANDARD_TEXT_FONT` if `SetFont` fails or returns `false`.
- **`/bt language` ASCII escape hatch (`BuffTap.lua`, `Localization.lua`):** Added `/bt language [status|<code|auto|alias>]` (`/bt lang ...`) printing pure-ASCII status (`pref`, `active`, `client`, `font`, `loaded`) and setting `languageOverride` safely so users/testers can always recover via `/bt language enUS` + `/reload`.

### Validation & Known Limits
- Locale audit (`tools/audit_locales.py`): **9 locale files (11 WoW client locales) x 1,807 keys, 0 errors**.
- Focused mocked Lua 5.1 localization, translation-gap, search-language, and layout suite (`tests/test_localization_1305.py`, `tests/test_translation_gaps.py`, `tests/test_search_languages_1325.py`, `tests/test_layout_audit.py`): **418 PASS / 0 FAIL**, including realistic `BuffTapProfiles = nil` during `.toc` load followed by `ADDON_LOADED` cold-load assertions across `frFR -> enUS` and `enUS -> frFR/deDE/esES/itIT/ptBR/ruRU/zhCN/zhTW/koKR`, CJK `SetFont` failure fallback, and `/bt language` checks.
- Full mocked Lua 5.1 release suite: 4,759 passed, zero failed. Native layout coverage is partial.

# BuffTap 1.32.11

Performance improvements, defensive hardening, and targeted fixes since 1.32.10.

### Performance optimizations
- **Item setup pass caching and fast short-circuits (`ItemSetups.lua`, `BuffTap.lua`, `Consumables.lua`, `ManualConsumables.lua`, `Supplies.lua`, `WeaponCoatings.lua`, `Situations.lua`):** Short-circuits `B:Preference` and `B:ActiveItemScope` when no scenario setup is stored for that category, checks saved tables before live API queries in priority order (`raids > instances > groups`), and caches active spec/scope state across a refresh or projection pass (`BeginItemSetupPass` / `EndItemSetupPass` with guaranteed error cleanup) while keeping `PreClick` and direct queries live.
- **Unfiltered event reductions (`CombatCleanseGrid.lua`, `ThanksDiagnostics.lua`, `Camping.lua`):** Filters `CombatCleanseGrid` `UNIT_NAME_UPDATE` / `UNIT_CONNECTION` / `UNIT_FACTION` events to `player`/`partyN`/`raidN` and skips work when the grid is off and inactive; short-circuits `ThanksUnitEvent` before `SoloThanksAllowed()` when queues are empty; switches `Camping.lua` `UNIT_AURA` registration to `RegisterUnitEvent("UNIT_AURA", "player")` with explicit unit/item-ID guards.
- **Raid group-cast validation dedupe & Nearby scan narrowing (`Engine.lua`, `Nearby.lua`, `WeaponCoatings.lua`):** Deduplicates repeated failed `Validate(ga)` calls per `(spellID, target)` inside a raid bucket while keeping diagnostic capture verbose; narrows `Nearby.lua` `CheckNearbyNeedSettings()` to the 21 raw `BuffTapDB` keys relevant to Nearby needs (plus shared `nearbyHoldShort`); reuses resolved coating preference in `WeaponCoatings:WeaponActionFor`.

### Defensive hardening & bug fixes (`beta2`)
- **Nested item-setup pass error unwinding (`Consumables.lua`, `WeaponCoatings.lua`, `ManualConsumables.lua`, `BuffTap.lua`):** Wraps `SelectConsumable`, `SelectWeaponReminder`, and `ManualConsumableProjection` pass bodies in `pcall` via zero-closure module-local helpers so thrown errors cleanly unwind `EndItemSetupPass()` without leaving `itemSetupPassDepth` positive, plus defense-in-depth reset in `BuffTap:Refresh` (resolves the independent release review blocker).
- **Restricted/secret-value edge guards & combat safety (`Consumables.lua`, `WeaponCoatings.lua`, `Nearby.lua`, `Cleanse.lua`, `Engine.lua`, `Helpers.lua`, `BuffTap.lua`, `Options.lua`, `OptionsStyle.lua`):** Guards `A.Public`/`A.Text`/`A.Number` before comparisons or indexing (including cooldown `enabled`, item spell nil checks, instance `inside`/`kind`, `UnitBuff` name nil checks, `UnitClass`, `GetShapeshiftFormID`, and `OnEvent` `unit`/`arg` comparisons); adds missing `if A.Combat() then return end` guards on `SetCleanseNever`, `SetCleanseBuiltInAllowed`, `cleanseInput` Add/Enter, and collapsible category headers; removes duplicate `SECTION_ICONS["spell availability"]` entry in `OptionsStyle.lua`.
- **Preview font reuse (`VisualOptions.lua`):** Reuses a single scratch font object when `SetFont` returns `false` on a missing SharedMedia font and caches failed lookups, preventing repeated global `CreateFont` allocations.
- **Multi-class diagnostics, Nearby cache, Profiles, Search & localized spacing (`Engine.lua`, `Nearby.lua`, `Profiles.lua`, `ProfileOptions.lua`, `SettingsFinder.lua`, `SearchVocabulary.lua`, `OptionsStyle.lua`, `Options.lua`, `SituationOptions.lua`):** Keeps per-class `groupWhyByKey` diagnostics distinct across multiple class buckets; checks shared `db.nearbyHoldShort` in `CheckNearbyNeedSettings()`; exports/imports `roleMarks` in `Profiles.lua` (stripped on private diagnostic exports); adds `OnEnterPressed` submission to profile Create and Rename boxes; adds `"request"` / `"thank"` search terms for `interface.chatlanguage` and registers `settingsBackButton.halo` for accent repaints; widens localized Thank Delay/Emote/Message labels and Spec `Editing`/checkbox text without clipping or overlap.

### Structural cleanup
- **Flattened refresh pipeline (`BuffTap.lua`, `Helpers.lua`, `Nearby.lua`, `Extras.lua`, `CombatExpiry.lua`, `ManualThanks.lua`, `CombatCleanse.lua`, `CombatCleanseGrid.lua`):** Replaced the 8-deep TOC-order `B:Refresh` wrapper chain with `B:RegisterRefreshHook("before" | "pass" | "after", fn)` preserving exact execution order and `classListPassActive` scope.
- **Shared folding & minor deduplication (`Engine.lua`, `Consumables.lua`, `Supplies.lua`, `SituationOptions.lua`, `Cleanse.lua`, `Options.lua`, `Camping.lua`):** Exposed shared `A.Fold`, removed duplicated button setup and Cleanse text updates, removed dead `consumablePicker` check and redundant double `L()` lookup, and guarded `UISpecialFrames` writes.

### Deferred items
- Splitting `Options.lua` and retiring hidden pre-1.32 widgets (`OptionsRefinement.lua`) is deferred to a future architectural pass per owner decision.
- Other behavior-changing items (such as remaining `T.Row` hover unification and `ConsumableChecklistExplanation` path in `Options.lua`) remain deferred for separate owner approval. (`Onboarding.lua` frame reuse and slider `edit.unsaved` focus-loss reset were already shipped in `1.32.10`.)

### Benchmarks (mocked Lua 5.1)
Measured in the headless Lua 5.1 (`lupa.lua51`) harness comparing `1.32.10` (BEFORE) vs. `1.32.11-beta2` (AFTER) across six scripted workloads with deterministic behavior traces (`_briefs/006-1.32.11-beta2-hardening-and-fixes-evidence.md`):

| Workload | Latency (median ms) | Lua Heap Alloc (KiB) | Mocked WoW API Calls | `C_Timer` Created | Trace Parity |
| --- | --- | --- | --- | --- | --- |
| `startup` (5 trials) | `160.1 -> 199.8` (`+24.8%`, noise) | `40,681.6 -> 40,689.8` (`+0.0%`) | `1,593 -> 759` (`-52.4%`) | `164 -> 164` (`0.0%`) | Exact |
| `idle` (50 iters) | `5.69 -> 3.19` (`-44.0%`) | `355.9 -> 225.9` (`-36.5%`) | `3,400 -> 300` (`-91.2%`) | `100 -> 0` (`-100%`) | Gameplay exact* |
| `busy_nearby` (40 plates, 25 iters) | `226.3 -> 249.6` (`+10.3%`, noise) | `18,674.4 -> 18,620.8` (`-0.3%`) | `211,000 -> 189,825` (`-10.0%`) | `50 -> 50` (`0.0%`) | Exact |
| `raid_40` (40-player outdoor fallback, 15 iters) | `95.69 -> 19.89` (`-79.2%`) | `12,019.8 -> 3,694.6` (`-69.3%`) | `136,620 -> 17,520` (`-87.2%`) | `45 -> 15` (`-66.7%`) | Gameplay exact* |
| `combat_cycle` (25 cycles) | `53.10 -> 30.39` (`-42.8%`) | `3,268.6 -> 2,335.0` (`-28.6%`) | `37,625 -> 3,025` (`-92.0%`) | `125 -> 125` (`0.0%`) | Gameplay exact* |
| `switches` (10x spec/ctx/profile/Options) | `415.2 -> 454.0` (`+9.3%`, noise) | `12,291.1 -> 10,862.9` (`-11.6%`) | `301,231 -> 188,761` (`-37.3%`) | `0 -> 0` (`0.0%`) | Exact + `roleMarks` export** |

Benchmark caveats:
1. Measurements come from the mocked Lua 5.1 harness (`lupa.lua51`), not live WoW Forever profiling; real-client CPU scaling depends on native C-API cost, though eliminated API calls, Lua allocations, and timer creations are real in-client reductions.
2. `raid_40` models a worst-case outdoor 40-player validation-failure fallback (group buff fails validation across 40 missing recipients); routine single-pass raid refreshes without validation failures will see smaller gains.
3. Wall-clock timings on `startup`, `busy_nearby`, and `switches` are sensitive to host background load variance across runs, whereas Lua heap allocations (`-0.3%` to `-69.3%`), mocked API calls (`-10.0%` to `-92.0%`), and timer creations (`-66.7%` / `-100%`) remain identical and deterministic.
4. `*` Trace parity is byte-identical across all gameplay state (`action`, `attrs`, `reason`, `mana`, `range`, `bindings`, `supplies`, `nearby`, `grid`, `prints`); the only timer delta is intentionally dropping spurious `combat-grid-setup` timers triggered by non-group `nameplate` unit events. `**` In `switches`, `ExportSettings(false)` intentionally adds `"roleMarks"={};` and is otherwise byte-identical.

### Validation
- Full mocked Lua 5.1 release suite (`tests/run_release.py`, `docs/reviews/1.32.11-beta2-full-suite.txt`): **4,750 PASS / 0 FAIL** (including 9 regressions in `tests/test_performance_cleanup_13211.py` and 8 regressions in `tests/test_hardening_fixes_13211.py`).
- Locale audit (`tools/audit_locales.py`): **9 locale files (11 WoW client locales) x 1,807 keys, 0 errors**.
- Layout audit (`tests/test_layout_audit.py`): `BASELINE = 0` findings across all 9 classes and all 9 dictionaries.
- Owner verified `1.32.11-beta1` running smoothly in WoW Forever; `1.32.11-beta2` live gameplay testing is still pending.

# BuffTap 1.32.10

### Supplies and saved settings

- Supply quantity edits commit on focus loss, Tab, or Enter. Escape cancels. The page explains when it raises the restock target to match the warning threshold, and charged coatings identify stock in uses.
- Cross-class profile imports retain custom item thresholds. Shared profiles preserve Nearby animation and resting choices, and unavailable class identity during startup no longer removes valid weapon setup choices.

### Consumable setups and options

- The item picker and Auto order respect the selected spec and scenario. The slash toggle writes to the active setup, including per-spec overrides of inherited scenarios.
- Corrected weakest-first ordering for shared stat bonuses and fixed the picker fallback label. Restored checklist status tooltips and Escape dismissal for the reset prompt.

### Setup wizard and chat

- Setup pages reuse controls and scroll panes across navigation.
- Buff requests use the available chat API, check applicable chat restrictions, and truncate at UTF-8 character boundaries. Saving a built-in request or thank-you template retains automatic language selection.

Thanks to **user_8o4xyajxbiv95cu3** for the Supplies feedback.

Validation: 4,733 passed, zero failed in the full mocked Lua 5.1 suite. The owner checked the installed beta in WoW Forever.

# BuffTap 1.32.9

Outgoing buff requests and thank-you whispers default to English, including known buff names. Change this under Customization > Interface. Custom message wording is preserved.

Anchored the Patch Notes scroll viewport above the footer. The disclaimer and history link stay outside the scrollable content as the options frame changes height.
Default thank-you wording also follows the selected message language. Thanks to **GhostvOne** for reporting the issue.

Full mocked Lua 5.1 release suite: 4727 passed after rechecking one obsolete footer test assertion. No addon code changes during validation.

# BuffTap 1.32.8

- Elixir browsing uses collapsible benefit groups. Food, Flask and Elixir display ranks compare like effects in ascending order, separating damage schools and health/mana regeneration. Picker ordering does not feed Auto selection.
- Utility rows display curated benefit summaries, and Natural Flask rows show the location restrictions for their secondary effects. Updated affected Elixir and Firewater descriptions for the December 11 Forever hotfix. Refresh still uses live aura timing.
- Full check-up reports more skipped group recipients, including known coverage and incomplete aura scans, and explains single-cast fallback using the existing group threshold, rank, assignment and usability decisions.
- Styled the row-based scrollbar on creation and moved the reset confirmation clear of the Diagnostics controls.

Full mocked Lua 5.1 release suite: 4726 passed, zero failures.

# BuffTap 1.32.7

Food and Flask are grouped by benefit and sorted by name within each group. Click a heading to collapse it. Search still shows matching items from collapsed groups.

## Added
- Optional curated effect-type filters for Food and Flask Auto selection. New class-owned consumableAutoTypes map follows existing baseline/spec layers and complete scenario snapshots. Default Any type is unstored and preserves prior Auto behavior; explicit item choices bypass Auto filtering.
- A compact ConsumableTypes module classifies supported foods by verified effect IDs and flasks by item ID. No parsing of localized runtime tooltip text, class/spec guessing or new polling. Unknown/unclassified items are excluded from a specific type, while Any type retains the existing catalog.
- The existing ordered-candidate path filters before list/lowest-stock/lowest-level sorting, so action selection, preview and click-only icons agree. Click validation rejects an Auto item after its type changes. Supplies aggregate only matching items, while explicitly selected items remain authoritative.
- Food/Flask chooser uses its existing category row for Auto type, disabled while an explicit item is selected. Elixir browsing remains a display filter. Chosen purpose and candidate are shown on the main row. All new UI keys translated across nine dictionaries.

## Catalog audit
- Fresh item tooltips for all 219 whitelist entries across 610 preserved candidates: every configured use-spell link present, zero current-whitelist fetch errors. Food/Flask subset is 135 items. Method, results and limitations: docs/reviews/consumables-1.32.7/AUDIT-REPORT.md. Raw tooltip captures were kept locally and are not committed.
- Replaced generic Classic/Forever Flask notes with current effects. Natural flasks are grouped by their always-present Stamina; their conditional secondary bonuses are described but not exposed as universally available Auto targets.
- Existing food/flask coverage and replacement policy is unchanged. Other candidate records are not automatically added from tooltip existence alone; acquisition and feature-scope verification remain necessary.

## Validation
- Full release suite (single fresh run): **4,722 PASS / 0 FAIL**, exit 0, mocked Lua 5.1 only. Log: `docs/reviews/1.32.7-full-suite.txt`. New regressions in `tests/test_consumable_types_1327.py` are registered in `tests/run_release.py`.
- The owner accepted the installed 1.32.7-beta2 in WoW Forever. That review is not exhaustive native-client coverage across classes, raids or languages; no other live-client verification is claimed.

## Thanks
Inspired by **tinect**'s contribution of purpose-based weapon coating Auto choices.

# BuffTap 1.32.6

## Added
- Independent, opt-in full snapshots for Weapons and Consumables in `itemSetups`: `Solo` (`everywhere`), `Group` (`groups`), `Dungeons and raids` (`instances`), and `Raids only` (`raids`), plus per-spec copies. Segmented pill buttons sit on their own row below the spec controls on both pages, replacing the former `Where to remind` dropdown on Weapons and per-family `Where:` dropdowns on Consumables.
- One-time `MigrateItemLocations()` upgrade moves existing non-default `weaponLocation` and per-family `consumableLocations` (including per-spec entries and legacy `consumablesInstanceOnly`) into their matching setup tabs and clears hidden location gates so checked controls on each tab reflect full runtime behavior.
- Selection uses only matching scopes (`raids > instances > groups > everywhere`); uncustomized scopes fall through. Viewing or switching pill tabs does not save a snapshot or change the active action. Resetting a spec-scoped snapshot via `Follow broader setups` suppresses the shared copy at that scope without deleting other specs.
- Scoped application/replacement/stock/rest rules, Food/Flask Auto order and consumable checklist choices flow through selection, click validation, manual icons, sound gates and Supplies. Quick choices edit the live scope and spec while preserving the Options editor selection.

## Fixed
- Final review corrected migration to use `situationSettings.spec`, capture inherited choices before baseline changes, preserve elixir checklist children, and persist the migration marker with class settings.
- Increased the options window height by 36 pixels (`936`, updating small-screen scaling and footer text positioning) and rearranged Weapons' `Timing and rules` card and Consumables' refresh rows after removing the duplicate `Where` dropdowns.
- When ordinary class buffs pause in cities/inns (`pauseResting`) while Weapons, Consumables, or Nearby remain active while resting, the window/minimap/Broker status now states `Class buffs pause in cities and inns.` rather than implying all reminders are paused.
- Rogue off-hand poison controls remain within their two-row class card. Other classes place the off-hand toggle in the oil/stone row and remove the duplicate label, fixing Shaman header overlap.
- Instance transitions within an unchanged group invalidate situation-dependent state and Supplies. Runtime preference checks read current scope facts again at click time.

## Validation and limits
- Full mocked Lua 5.1 release suite and build gates are recorded in `docs/reviews/1.32.6-full-suite.txt` and `docs/HANDOFF.md`. Owner visually accepted the installed local beta in WoW Forever; owner review is not exhaustive automated native-client coverage across all classes, raids or languages.
- Existing eligibility, cooldown, resource, replacement and secure-action restrictions remain. A scope is an independently edited complete setup, not a set of per-field inheritance overrides.

## Thanks
- Thank you, **noci__**, for the solo/group imbue use case that exposed the lost capability.

# BuffTap 1.32.5

## Added
- Merged tinect's PR #14 (head 3b546b61bb310b75025a57bde9290c9c861534fc): opt-in automatic wizard-oil, mana-oil and melee-stone groups. Saved auto preferences resolve to concrete compatible, carried, usable items for existing selection, click-time validation, diagnostics and Supplies paths. Active same-group coatings are retained until their threshold; auto groups never replace unrelated coatings, including when replacement permission is enabled. Existing fixed choices/defaults remain.
- Added a small SearchVocabulary module for all nine translated dictionaries and existing runtime locale aliases. Search resolves curated words, option-value names and phrases to existing destination terms; includes Chinese segmentation and selected compound/inflection variants. English UI override retains the client's task vocabulary. No network calls, extra gameplay polling or settings writes.

## Fixed
- Trim normalized title punctuation so exact-label queries retain first-tier ranking; preserve exact-label matches before synonym expansion. Negation cannot be dropped by related-result fallback. Unknown Chinese tails do not silently become partial matches.
- Removed ambiguous Korean global mappings from generic all/enchanting words to rebirth/oil.
- PR #14 distinguishes no-coating help from fixed oils and multi-rank stones, translates the existing manual-alert None label, and adds ten keys to every locale dictionary.

## Compatibility and validation
- No saved-variable migration. Downgrading to a version without auto coating support normalizes those new preferences back to None. Supplies tracks the currently resolved coating item, not a total across the auto group.
- Search remains a bounded local finder, not arbitrary sentence understanding. Wording is machine-authored and native-speaker feedback remains useful. No new in-client validation is claimed by the maintainer; the contributor reports live testing of their feature.
- Full release validation: **4,666 PASS / 0 FAIL** under mocked Lua 5.1, `docs/reviews/1.32.5-full-suite.txt`. The owner accepted the installed beta. The 13-code locale probe retained 2,509/2,509 exact-label routes and all 104 sampled task phrases in the intended top three; these authored samples do not establish general fluency. Nine dictionaries x 1,774 keys pass audit; all 63 Lua modules compile. The stable promotion changes only five metadata/note files; all 161 other package files match the approved beta.

## Contributor thanks
- Thank you, tinect, for the automatic coating groups, tooltip corrections, translations and regression tests in PR #14.

# BuffTap 1.32.4

Localization maintenance release adding dictionary coverage for all 11 official World of Warcraft client locales, native CJK/Hangul font routing, UTF-8-safe multilingual settings search, and refinements across all four existing translations.

## Added
- **Five new locale files (`BuffTap.toc`, `Locales/ruRU.lua`, `Locales/zhCN.lua`, `Locales/zhTW.lua`, `Locales/koKR.lua`, `Locales/itIT.lua`):** Full 1,764-key translations (UTF-8 without BOM, LF newlines) using WoW-oriented terminology, format specifier ordering (no Lua 5.1-incompatible positional `%1$s`), WoW escape preservation, and leading/trailing whitespace parity.
- **Regional client mapping (`Localization.lua`):** Added `rawClientLocale` plus explicit `enGB -> enUS` and `ptPT -> ptBR` normalization alongside `esMX -> esES`, covering all 11 official WoW client locales.
- **Native CJK/Hangul font routing (`OptionsStyle.lua`, `VisualOptions.lua`, `Convenience.lua`, `ManualConsumables.lua`, `ManualThanks.lua`):** Route options and reminder fonts to native client font files (`ARKai_T`/`ARKai_C` for `zhCN`, `blei00d`/`bHEI01B` for `zhTW`, `2002`/`2002B` for `koKR`, falling back to `STANDARD_TEXT_FONT`) whenever either `B.locale` or `B.clientLocale` is CJK/Hangul, preventing missing-glyph boxes even when `languageOverride == "enUS"` on a CJK/Hangul client. `ruRU` and `itIT` continue using bundled `Inter-*.ttf` (verified Latin + Cyrillic cmap coverage). Added friendly labels for regional font files and replaced hardcoded `FRIZQT__.TTF` fallbacks.
- **Locale audit tool (`tools/audit_locales.py`):** Validates BOM absence, Lua 5.1 execution, duplicate keys, 1:1 key parity across all 9 locale files, format/escape/color/whitespace preservation, mojibake absence, and Cyrillic/CJK/Hangul script coverage.

## Fixed
- **Settings finder UTF-8 corruption and multilingual matching (`SettingsFinder.lua`):** Replaced C-locale-dependent `string.lower`, `%p`, `%c`, and `%s` in `normalized()` and tokenization with pure ASCII byte classes (`[A-Z]` and `[^0-9a-z\128-\255]+`) so Windows C-locale byte classification cannot corrupt UTF-8 lead or continuation bytes (reproduced with `毒` = `0xE6 0xAF 0x92`). Added full 33-letter Cyrillic case folding (`Ё/ё -> е`), Italian accent folds (`Ì/ì`, `Ò/ò`), CJK full-width punctuation folding, CJK/Hangul substring matching, and curated aliases for `ruRU`, `zhCN`, `zhTW`, `koKR`, and `itIT`.
- **Remaining unwrapped strings and locale-sensitive parsing (`Nearby.lua`, `Supplies.lua`, `Camping.lua`, `Extras.lua`, `Options.lua`, `SituationOptions.lua`, `ManualThanks.lua`, `BuffTap.lua`, `OptionsRefinement.lua`):** Wrapped remaining user-visible chat, status, button (`THANK`), spec-label, and tooltip strings in `B:Text(...)`; expanded Nearby range-error global checks (`ERR_SPELL_OUT_OF_RANGE`, `ERR_BADATTACKPOS`, `ERR_UNIT_TOO_FAR`) and gated the English `"closer"` fallback on `clientLocale == "enUS"`. Removed `B:Text()` wrapping from `PatchNotes.lua` rendering so in-game patch notes stay English-only by design.
- **Existing four locales (`deDE.lua`, `esES.lua`, `frFR.lua`, `ptBR.lua`):** Fixed terminology, register consistency (`esES` neutral Spanish without `vosotros`, `frFR` consistent `vous` and straight apostrophes, `ptBR` `ajudante`/`Pedra de Vida`, `deDE` accuracy refinements), added the 10 newly wrapped keys, and pruned 236 dead keys to establish exact 1,764-key parity across all 9 files.

## Compatibility & Known Limits
- No SavedVariables schema changes or migrations; existing `languageOverride` (`"auto"` / `"enUS"`) behavior is unchanged.
- `PatchNotes.lua` intentionally remains English-only.
- Native WoW Forever 1.60.1 FreeType font rendering, CJK/Cyrillic/Italian glyph metrics, mixed client + English override display, and narrow button truncation have **not** yet been verified in the live game client.

## Verification
- `tools/audit_locales.py`: `9 locale files (11 WoW client locales) x 1764 keys, 0 errors`.
- Full mocked Lua 5.1 release suite (`tests/run_release.py` on the identical addon code immediately prior to the 5-file beta metadata/note bump): **4,607 PASS / 0 FAIL** (exit 0), including expanded 9-file / 11-locale coverage in `test_localization_1305.py`, `test_settings_finder_1310.py`, `test_translation_gaps.py`, `test_layout_audit.py`, `test_usability.py`, `test_dualspec.py`, `test_polish_127.py`, `test_polish_1330.py`, and `test_thanks_outsiders.py`.
- Post-bump localization validation: **136 PASS / 0 FAIL**; independent localized-search probes: **5 PASS / 0 FAIL**. Compilation of all **62** addon Lua files passed. Owner explicitly waived repeating the full suite for version-and-notes-only promotion; all other packaged files match the reviewed beta. Automated checks establish structural consistency and mocked behavior, not native translation fluency or live text fit.

# BuffTap 1.32.3

Maintenance release following independent source and lifecycle review and an owner-approved local beta.

- Secure lifecycle: Nearby overrides now have a safety state driver and invalidate their binding cache on state transitions. Cancel stale icon-effect timers at combat entry and guard callbacks. Recover manual-thanks bindings after safety transitions. Non-secure setup dialogs close in combat without applying staged choices.
- Persistence: preserve valid Paladin role priority/skip tokens and restrict imported role families. Protect class tools on cross-class imports, migrate obsolete same-class situation layers with backups, normalize imported blacklist/message/spec data, and clear session attempts/caches on profile changes. Bound decoder work; disable the drifted historical catalog exporter rather than silently regenerate current data.
- Selection: modern readable aura lookup for optional tank inference; matching-type Abolish suppression; retain core PLAYER_UNGHOST registration; expire consumed-item confirmation records independently of remaining stock. Preserve pure ManualConsumables projection and route cleanup through its updater.
- Preferences and input: Target/Nearby no longer depend on personal enable flags. Category resting choices are enforced at selection and click boundaries. Scope slash commands to active spec/group settings. Cache group membership at the out-of-combat synchronization boundary, preserving deferred combat transitions. Keep both main-button input phases; do not overwrite the initial item count on a held release.
- Requests: automatically include eligible providers, keep missing blessing families independently selectable, suppress only readable same-provider blessing ownership, and cap each message to one blessing. Existing 180-second per-provider cooldown is unchanged. Premade dungeon requests use the instance channel.
- UI/reporting: configure applicable unlearned Target spells and demons; store sparse class-filter edits; correct search capability filters, anchors and return paths; close stale pickers; improve reset guards, footer clearance and small-control alignment; avoid false stock alerts for reusable equipped utility gear. UTF-8-aware name redaction and profile-only redaction preserve useful report text.
- Compatibility decisions: unknown helper range remains supported only after the live unit eligibility checks; UnitIsVisible does not prove line of sight. Unknown blessing timing still fails closed. Combat widgets and protected-frame behavior require native Forever verification; mocked checks cannot establish absence of taint.
- Verification: regression and layout evidence is recorded in docs/reviews. Full mocked release suite: 4,510 PASS / 0 FAIL on the approved beta. Stable promotion changes only version metadata and release notes; all other packaged files match the tested beta. Owner accepted the installed beta; exhaustive native taint/class/raid coverage is not claimed. No new game-data build claim.

# BuffTap 1.32.2

Maintenance release following the 1.32.2-beta1 review.

- Route My buffs priority map entries through the existing spec layer. Unedited specs inherit the existing base order; disabling spec settings restores that shared order. No settings are cleared and export/import preserves the layer.
- Retain a confirmed own, enabled, active personal blessing family during personal maintenance; refresh that family with its existing timer. Do not infer ownership from another caster or unreadable identity. Tactical, disabled and expired blessings do not satisfy the policy. Explicit Party/Raid plans and legacy active group casting remain unchanged. Input validation rechecks retention to refuse stale replacement actions.
- Label all spec-routed buff rows consistently and clarify shared refresh timers in all four supported locales.
- Harden the geometry audit against swallowed page-build errors and overlapping controls. Track reparenting in its recorder so moved controls are evaluated in their actual panels. This remains a mocked geometry check, not native visual proof.
- Guard restricted spec-count/index/loadout values before conversion or counting in the read-only talent diagnostics. The full check-up retains its section instead of reporting it unavailable.
- Remove the obsolete spec-tag comment and superseded tooltip translations.
- Thanks to antarek and Skjoldur for the reports.

Validation: full mocked release suite **4,442 PASS / 0 FAIL**, exit 0; all **57 Lua files compile**. No native gameplay test is claimed.

# BuffTap 1.32.1

Polish release on top of 1.32.0. One new option, a way back after cross-page links, smoother scrolling, real icons in place of placeholders, and a round of layout fixes with a new geometry check. Saved-variable change: one new per-profile key, `consumableHideEmpty` (default `false`); nothing is migrated or cleared. Everything below was checked against the mocked game API only; none of it was observed in the Forever client by the person who wrote this note.

## Added
- **Hide when out of stock** (Consumables, per profile, default off; Settings finder id `cons.hideempty`). `ManualConsumables` drops a Click icon only when `consumableHideEmpty==true`, the stock is known and the count is zero; unknown stock keeps the icon. Translated in deDE, esES, frFR and ptBR (label, tooltip, finder note).
- **Back after in-page links.** `B:LinkNavigate(fn)` (SettingsFinder.lua) records the current tab, Customization view, Cleanse view and My buffs view before running a link, then shows the existing finder Back button. Wired to Friend sound, Window appearance, Nearby settings, Customize look, Cleanse Sound settings, Buff requests and the Open Weapons / Open Nearby / Open My buffs buttons. A plain tab change still clears Back. The button is now accent-filled with a halo and sits where the sidebar note used to (the "Every cast still needs your click or binding." line is removed).
- **One smooth wheel everywhere.** `T.SmoothWheel(scroll,step)` installs once per scroll area (step in `scroll.smoothStep`, honours Reduce motion) and is called at every ScrollFrame creation: My buffs 40, Groups list 36, Target 40, Blacklist lists 32, menus 32, Diagnostics 40, Cleanse list 36, Extras report 36, Onboarding 36, Patch notes 48. Whole-row lists (consumable picker, blessing player list) now move one row per notch (was three).
- **Layout helpers and a geometry check.** `T.ControlHeight` (26) and `T.PlaceCentered(control,x,centerY)` in OptionsStyle.lua; text boxes default to 26 tall. `tests/layout_audit.py` plus `tests/test_layout_audit.py` report same-row controls whose centres or heights differ (all pages, six classes, zero allowed). Limits: it only sees controls placed with simple anchors, and pairs more than 30 units apart are ignored.

## Fixed
- **Placeholder icons.** New `B.QuestionIcon`, `B.NoneIcon` (`Interface\Buttons\UI-GroupLoot-Pass-Up`, a red circle with a cross; the texture path was not independently verified, but the owner saw it render), `A.IconUsable` and `B:IconFor(itemID,spellID,fallback)` in Engine.lua. Supplies coating rows, imbue fallbacks, custom tracked items, consumable families, pickers, Camping, Helpers tracking, SmartShift and manual consumable icons go through it; "nothing" states use `B.NoneIcon`. Weapon coating picker's None button now uses the same icon as its list row.
- **Consumables rows.** Status (stock, Out of stock) and the Auto order note now share one line under the item; Keybind, Click and Choose share one centre line; Retry reminders stays above the footer rule (tested). Refresh sliders were disabled while a family was switched off and are now always adjustable.
- **Conveniences.** Thank-you Emote/Delay and Message rows are 40 high so the dropdowns, message box and Reset line up; the Restore reminders button is standard size and level with the dismiss dropdown.
- **Combat cleansing.** Appearance card regrouped (Idle color label with a Choose swatch, Class colors beside it); section title rules stop at their own card.
- **Target and Blacklist.** Removed a duplicate full-width rule above "Spell availability & refresh timing" (a reading of the code, not reproduced in game); Blacklist Players/Guilds cards 196 to 236 high.
- **Groups.** In Party the per-buff "Different party choice for this buff" link is gone (raid keeps its group link).
- **Diagnostics.** Bottom button rows aligned to the switch columns; Rescan bags widened by 4.
- **Package.** The five unused scene pictures (CampScene, CleanseScene, CleanseSceneHorde, ThanksScene, ThanksSceneHorde) are removed; the page banners they were replaced by are unchanged.

## Known limits
- Layout fixes were verified with the mocked API and the geometry audit; the owner supplied in-game screenshots during development for Consumables, Blacklist, Customization, Binding & sound and Diagnostics. Target, Profiles and the Conveniences Restore button were adjusted from code and screenshots, not seen in the final build by the author.
- Auto flask order and the stale ForeverDataBuild label (71091 against client 71346) are unchanged and remain open decisions.

## Tests
- Full release suite (`tests/run_release.py`): 4,412 PASS, 0 FAIL (mocked game API only; a first run found five older Consumables tests that still expected the pre-1.32.1 row layout, which were updated, and the suite was rerun in full). Evidence is the committed run in this release; new cases are in `tests/test_polish_1330.py` and `tests/test_layout_audit.py`.

# BuffTap 1.32.0

Final release of the 1.32 redesign. The sections below list what changed in each beta; this section lists the last changes before release.

## Changed since beta8
- Patch notes: the "Recent updates only" note no longer overlaps the last lines of the scrolling list (the list now ends 152 px above the page bottom).
- Onboarding: one switches page (Finish setup, Open all settings, Copy settings from another character), Esc and the close button apply the current switches, then a tiles page (Change binding, Reminder look, Sounds, Set up supplies, How BuffTap works, Open all settings). Friendly-target buffing is off but offered; solo thank-yous on; weapon buffs remind and apply with empty hands skipped; Nearby friend and guild alert on; class colours; per-class readiness switches for Hunter, Warlock and Paladin.
- Diagnostics: Why nothing shows (plain-line health check, also in the full check-up); Reset all settings moved here from Binding & sound.
- Groups: Own group threshold link replaces the always-visible per-buff Group spell at row.
- Engine: an aspect only counts another aspect as covering it when the player has that aspect enabled (Hawk is shown while an unchosen Cheetah is active).
- Customization: even row spacing, compact Camping and Supplies cards (preview 200 px, one action row across both columns), accent colour row, custom colour controls only for Custom colour, Move Nearby window, Preview header rule fixed, Effect and Text cards no longer clip their last control.
- Cleanup: removed six unused functions, the unused More options bar and its stale comments. Locales: new strings in deDE, esES, frFR and ptBR.

# BuffTap 1.32.0-beta8

## Changed since beta7
- Every page uses one recipe: a 120 px banner (Consumables, Weapons, Supplies, Camping and Nearby new, Conveniences and Cleanse kept), titled cards, one switch per row with a quiet value on the right, and no More options bars. Explanations moved into tooltips.
- Consumables: rows are 76 px (106 for the multi-choice row), always showing Where, refresh timing and the order note. Weapons: class, coating and timing cards stack under the banner; timing always visible.
- Conveniences: always open, rows 30 px apart. Cleanse: What to remove and On who share one card.
- Nearby, Supplies, Camping: rebuilt under their banners; the Nearby guide hides the two cards while open.
- Groups: All buffs card (coverage, group spells with a quiet "N+ players" value, pets, ready checks) and an Each buff card (list with a who-gets-it line, segment, class chips, Also on me, Group spell at, raid groups link).
- Popups, menus and the item picker are lighter with an accent border and a dimmed window behind.
- The My buffs sidebar tip is shorter and closes on click.
- Cleanse: switches instead of chips (two columns), tabs moved into the header so the banner sits where it does on every page. Groups: tabs clear of the first card, "Use the shared groups" link, list titles no longer wrap. Nearby: Window appearance sits in the list title row.
- Locales: new strings in deDE, esES, frFR and ptBR.

# BuffTap 1.32.0-beta7

## Changed since beta5 (approved mockup)
- Conveniences: art band (tavern art cropped to 690x52), "Thank-yous" and "Everyday helpers" cards with one switch per 32 px row, hairlines and quiet right-side values (emote and delay, resting exceptions, dismiss length). More options adds outsiders, resting, emote/delay, message, unrecognized items and the dismiss length selector. The beta5 explanation lines are gone.
- Cleanse & revive: art band; What to remove and On who are chips (spell names in the chip tooltip, unavailable types named after the chips); border colour row; Resurrection rows with a quiet "Group and target" value, targets on one row. No More options bar on this page. Spell names are listed once across ranks.
- Nearby: two cards (Buffing nearby players, The list) with one switch per 30 px row; Buff requests below; How Nearby works last.
- Locales: new strings in deDE, esES, frFR and ptBR.

# BuffTap 1.32.0-beta5

## Changed since beta4
- Situations: one-time migration (`situationsRetired=1`) clears saved Party/Raid values for My buffs, Weapons and Consumables; the old values are kept in `situationRetiredBackup` and not used. Later Party/Raid data (an imported profile) still shows the tabs with Reset to Solo.
- Class crests: placed from the control's left edge (switch track is 32 px even on 20 px controls), 18 px, label 7 px after. "Also on me" label clears its switch.
- Groups per-buff card: link at -50; class choices move up 30 px when the buff has no own group switches; rows 27 px apart; list and detail cards are sized to the content (list keeps room for every buff). Cards start 16 px higher.
- Conveniences: Solo thanks in two columns beside the art with one-line notes; emote and delay share a row above the message. Conveniences card is two columns of switches with notes (226 px). More options bar at -542.
- Cleanse: Who switches each have a note; Resurrection is three columns with notes and the "Uses ..." note in the title row. Never-cleanse list section 150 px.
- Locales: new strings in deDE, esES, frFR and ptBR.

# BuffTap 1.32.0-beta4

## Changed since beta3
- Situations: Party and Raid copies of My buffs, Weapons and Consumables are retired from the UI. `B:SituationLegacy(category)` is true when saved Party/Raid values exist; only then are the Solo/Party/Raid tabs and Reset to Solo shown. Existing Party/Raid values still apply at runtime. Reset returns the editor to Solo once nothing is left. My buffs keeps a "Buffs" tab beside Class helpers; Weapons and Consumables lift the spec row and body 28 px into the empty tab row.
- New location values `groups` (any party or raid) and `raids` for `weaponLocation` and `consumableLocations`, via `B:LocationPause`, `B:LocationName`, `B:LocationChoices`. Normalizers and situation cleaning accept them.
- Class crests beside every class switch: Groups per-buff recipient classes, the blessing recipient popup, class-aware target blessings.
- Groups: per-buff raid group / party switches hidden behind "+ Different raid groups for this buff" unless a group differs.
- My buffs: More options bar, Reset default timings and Review class setup removed; switch row on a card. Class setup moved to Diagnostics as "Run initial setup".
- Reset to Solo is an inline accent link after the status sentence.
- Conveniences: More options (thank-you message, emote, delay, outsiders, resting, dismiss) with a one-line thanks summary when closed.
- Cleanse: rows only for types your class can remove, plus "Your class can't remove: ..."; Never-cleanse list and border colour behind More options.
- Locales: all new strings in deDE, esES, frFR and ptBR.

# BuffTap 1.32.0-beta3

## Changed since beta2
- More options is now a full-width bar (accent title, summary of what it holds, Show/Hide, chevron) placed directly under the content it extends.
- My buffs: Combat expiry warning no longer re-anchored over the list by the options refresh; feature switches in three even columns; Default timings and Review class setup open from the bar; the list, switch row and bar stack bottom-up with no overlap in either state.
- Weapons: the timing card is hidden with its controls when More options is closed (it had stayed as an empty card).
- Locales: Show, Hide and three summaries.

# BuffTap 1.32.0-beta2

Redesign, presentation only. New saved key `moreOptions` (per-page open state, character profile). Mocked tests only; not committed, pushed or published.

## Changed since beta1
- `T.MoreToggle(parent,key,onToggle)`: per-page "More options / Fewer options" link stored in `db.moreOptions[key]`.
- My buffs: feature switches (Combat expiry warning, Rebuff after BG deaths, SmartShift) in one row under the list; Default refresh timings in More options; Review class setup bottom right. The list ends above them (fixes the overlap from beta1's taller page).
- Consumables: rows collapse to 56 px (80 with the elixir strip); Where, refresh timing, auto order, Pause while resting and Hover choices show with More options (`f.layoutConsumables`).
- Weapons: refresh timing card (timing, replace, resting pause, where, skip) and the hands note show with More options.
- Seconds sliders snap to whole minutes from 120 s while dragging.
- Tooltips: `T.Tooltip` watches its owner and hides as soon as the owner is not under the pointer or not visible (scrolling, page changes).
- Keybind and Click have separate tooltips; consumable timing label is "Refresh".
- My buffs Party/Raid: Group spells... and Reset to Solo are equal width (115).
- Theme: calmer palette, card outlines .035, row outlines removed (hover outline kept), radius 10 for cards, 6 for controls.

# BuffTap 1.32.0-beta1

Redesign step 1 (presentation only). No saved-variable schema change. Mocked tests only; not committed, pushed or published.

## Changed
- Header: banner art 340 px wide in an 86 px header (was 120). `B.OptionsPageTop` -132 -> -98; search box and results popup moved up 32-34 px. "Active setup" -> "Now using", placed left of the Enable switch.
- Sidebar: three labelled groups (Buffing: My buffs, Groups, Target, Nearby, Cleanse; Items: Consumables, Weapons, Supplies, Camping; Settings: Conveniences, Customization, Blacklist, Profiles, Diagnostics, Patch notes). Items 32 px tall on a 36 px rhythm; `f.navSections` holds the headings.
- Helpers page renamed Conveniences (tab name, title, description, cross-references in tooltips and search). The Buff requests section frame (`helperWindow.requests`) is reparented to the Nearby page between Player list and How Nearby works; the open guide replaces it while shown. Conveniences cards below Solo thanks move up 200 px. Finder entries `requests.*` now point at tab 4. The Nearby header shortcut is removed; the Groups shortcut opens Nearby.
- Theme: seconds sliders show whole minutes as "N min" and accept `Nm`/`Ns` input (a bare number uses the unit shown). Selected chips are accent-tinted instead of solid. Switch knobs turn dark when the accent is pale.
- Wording: consumable mode buttons Keybind/Click with a new tooltip; "Auto: X" -> "Best available: X"; My buffs and consumable timing headers -> "Refresh before expiry"; "not learned yet" in grey; Paladin "Use Buffs settings" -> "Follow My buffs", "Buffs recipient filters" -> "Recipient filters"; "Open setup tray" -> "Open camp tray"; Profiles description says profiles.
- Situations: "Use Solo settings" -> "Reset to Solo", shown only when the Party/Raid tab is customized, with a tooltip. The status line is re-shown after the page-head cleanup (it had been hidden) and reads "Following Solo..." or "... has its own changes...". On My buffs, Group spells... widens when Reset is hidden.
- Groups: the per-buff threshold label reads "Own threshold" when the buff overrides the shared value.
- Locales: new strings in deDE, esES, frFR and ptBR.
- PatchNotes: 1.32.0-beta1 entry added; oldest entry dropped to keep ten.

## Tests
- Updated for the new design: sidebar geometry (test_options1170, test_blessings), unlearned colour (test_visual_status), situation reset visibility and status text (test_situation_controls_1269, test_class_helpers_tab).

# BuffTap 1.31.1

## Added
- SoloPolicy.lua adds character-owned soloGroupVersion (group/single; absent or invalid follows Party). Profiles includes it in class-owned exports and prevents cross-class import. No destructive migration or default change.
- Druid/Mage/Priest/Paladin can independently prefer the learned group version for selected personal buffs while genuinely ungrouped. This bypasses only Party enable/smart/coverage/threshold for the player, retaining personal selection, priority, aura, rank, resource, reagent, cooldown, dismissal, stronger-effect and PreClick validation. Existing scoped GroupFallback handles failures and normal singles remain the fallback. Unknown group state, grouped play, BG/arena and other recipients do not activate the override.
- Diagnostics identify the solo policy and fallback decision; the main action carries a group badge. Secondary queue previews retain existing single-target behavior.

## Usability
- Solo group spells opener on My buffs Solo; direct group-policy openers on My buffs Party/Raid. Group popups identify edited context and mirror prerequisite switches using shared handlers, including Paladin exclusion side effects. Threshold overrides and coverage remain explicit.
- SettingsFinder includes a class-filtered solo destination, additional task/spell terms and a bounded Related settings fallback only after strict matching fails. Navigation never changes options. Food/Flask rows show non-default Auto order.
- Clarified resting/recovery/PvP-mirror/request/blacklist/manual-thanks help. Retry remains item-loading/effect-pause recovery, distinct from dismiss/snooze restoration. Four locale dictionaries updated; layout overlaps and Paladin button edge corrected.

## Compatibility and limits
- Follow Party settings preserves published behavior. Solo policy is character-wide, not per-spec. Existing secure/combat/BG restrictions remain unchanged. No new gameplay polling or external search.
- Owner visually checked beta2/beta3. Automated evidence is mocked game APIs, not independent native combat validation.

## Validation
- Claude completed every run_release.py module: **4,320 PASS / 0 FAIL / 0 module errors**, before publication. Evidence committed at docs/reviews/1.31.1-full-suite.txt. Codex reviewed source, confirmed package bytes against source and reused that full run at the owner's request; no duplicate full run.
- New registered regressions: test_solo_version_policy, test_settings_discovery_beta2, test_beta2_popups_updates. Local beta history retained in docs/reviews/1.31.1-beta-history.md.

# BuffTap 1.31.0

## Added
- Local SettingsFinder with explicit destinations, localized labels/task aliases, class filters, bounded results, keyboard navigation, breadcrumbs, Back and destination highlighting. Sidebar search and `/bt find` navigate without invoking controls or changing setup/spec/profile. Selected-value previews use explicit read-only readers. Index construction is lazy, with no network search or added gameplay polling.
- Food/Flask Auto order: catalog order (default), lowest total carried count, or lowest cached requirement level. Counts tie by level, levels tie by count, then catalog order; unknown requirements sort last. Totals are per item ID, not individual bag stacks.
- Character-owned `consumableAutoOrder` applies across setups and is normalized on load. Explicit selections retain priority; Elixir/Utility checklists are unchanged. Existing use/click validation remains in place.

## Fixes and refinements
- Guard empty Button FontStrings and isolate search startup failures so they cannot abort options construction. Mocks reproduce native empty-text Button behavior; options smoke tests cover all nine classes.
- Auto previews/manual projections skip known over-level candidates, preserving usable alternatives. Explicit unavailable choices remain visible without substitution.
- Nearby/appearance links, Consumables hover-choice shortcut, visible location labels, clearer resting/restore/dismissal and cleanse-sound scope, active/edited spec labels and Paladin player-exception wording.
- My buffs status reads active personal selections. Blacklist transfer explains full-profile scope. Search notes avoid targets; lazy/dynamic controls have section fallbacks. Weapons refresh keeps its location label beside the selector.
- Updated deDE, esES, frFR and ptBR dictionaries.

## Compatibility and limits
- No window enlargement, combat navigation or protected-action eligibility changes. Search covers settings rather than the item/spell catalog; short localized or English phrases work best.
- Stock/level ordering is optional and may choose a weaker consumable. Existing defaults and explicit selections retain their behavior; older builds ignore the added map.
- Automated checks use mocked game APIs, not native-client verification. Local beta history is retained in docs/reviews.

## Thanks
- Thank you, Fastpoke, for suggesting settings search.
- Thank you, chinibop, for requesting lowest-stock food selection. Lowest-level ordering was an additional owner suggestion.

## Validation
- Full mocked release suite: **4,103 PASS / 0 FAIL**, exit 0, before publication. Evidence: `docs/reviews/1.31.0-full-suite.txt`. Focused 353/0 overlaps this run. All 56 TOC modules compile as Lua 5.1; exactly ten in-game note versions retained.

# BuffTap 1.30.16

### Added
- Context-aware weaponLocation enum (everywhere/instances) in the Weapons category, profile class keys, defaults and normalization. Integrates Solo inheritance, sparse Party/Raid overrides and spec layers using existing situation settings. No destructive migration; missing/invalid baseline values use everywhere, invalid context entries are dropped.
- Weapons settings-card selector uses the unused lower-left position beside Skip when I have none; no card height or page reflow. Tooltip translated in four locales. Thanks to robotrex71457 for requesting oils restricted to instances.

### Eligibility
- Existing CategoryRestingPause weapons path now applies InGroupInstance for restricted locations, covering spell imbues, poison/item coatings, manual alerts, display validation and actual PreClick validation. Same group-instance definition as Consumables: party/raid instances only, not open-world groups, battlegrounds or arenas; unknown instance data does not allow restricted use. No timer/polling additions or changes to Supplies/Consumables/normal buffs.

### Validation
- Initial affected weapon/coating/context/translation run:755 PASS/1 test-fixture failure (spec API absent). Corrected fixture and final weapon-location/dual-spec run:169 PASS/0 FAIL, docs/reviews/1.30.16-location-final.txt. Counts overlap. All55 TOC modules load; ten in-game versions. No full suite rerun. Owner accepted the installed beta layout; no independent native gameplay test claimed. Stable promotion changes only the five version/release-note files.

# BuffTap 1.30.15

### Changed (Nearby, requested by Fastpoke)
- After a confirmed range or line-of-sight failure, a player whose tracked nameplate still has the same GUID, and who passes every other check, stays listed as a deferred action. It is never `ready`, so the main key and SelectNearby skip it for the existing 10 s delay. NearbyCandidates and the row display sort deferred players last; the display does not reorder while held under the mouse.
- A deliberate left click on a deferred row lifts that recipient's delay only after its nameplate token and GUID re-verify, then follows the normal ValidateNearby/PreClick path. Right click does not lift the delay. A missing or recycled nameplate stays uncastable and is not kept as a candidate. Combat behaviour is unchanged.
- Implementation: NearbyNeeds scans with a scoped `castRetryNeedScan`, and NearbyActions asks with a scoped `castRetryBypass` whether a delayed recipient is otherwise eligible. Neither changes real selection, Validate or click-time checks. Helpers exports `CastRetryKey`. One new tooltip string, with draft translations in four locales.
- Restore the previous retry-probe bypass even when Validate or HelperSuppressed raises, then propagate the original error. Prevents a failed eligibility probe from disabling the real recipient/spell retry guard. Three regressions cover both error paths and nested state restoration.
- Fixed a mis-encoded apostrophe in the 1.30.12 in-game note.

### Validation
- Claude full mocked suite before final error-cleanup correction: **3,971 PASS / 0 FAIL**, docs/reviews/1.30.15-release-final.txt. Final focused Nearby/retry suite after the correction: **263 PASS / 0 FAIL**, docs/reviews/1.30.15-cleanup-final.txt. Includes14 deferred-row regressions and real failure/click checks. No full suite repeated for this narrow correction. All55 TOC modules load and compile. No independent native gameplay test claimed. No self-escape feature, changed stronger-buff suppression policy, or saved-variable migration.


# BuffTap 1.30.14

### Added
- Adapts tinect PR #12 (original commits 5279e9d and 3ac5b60, review head 3ac5b60cb781c19583b313e00e551d62f4b664e9). RequestDefinitions includes Thorns without changing party coverage. Existing default class usefulness enables Thorns requests for Warrior/Rogue/Paladin/Druid only when request features are already enabled; explicit saved opt-out wins. Current presence/rank checks, per-player 180s cooldown, click-only messaging and provider priorities remain intact. Provider wording and four-locale translations explain row admission.
- Implements abrockhoff issue #13 via existing BuffCapabilities role policy: Amplify tank, Dampen tank/healer. Existing class mode/default-off spells, role detection hierarchy, learned/recipient/click gates and Party/Raid separation remain. No talent inspection or new role inference.
- Helpers request card grows 12 units for a ninth choice and separate provider row. Conveniences rows compact to 24-unit spacing and card height132; class-helper pointer ends at714, retaining14 units of footer clearance. No Solo thanks layout change.
- Supplies thresholds and targets now clamp to 9999 in initialization and UI entry. Numeric fields widened to fit four digits. Existing smaller values remain unchanged; no saved-data migration. Thanks to Jackster_s for the ammo use case.
- Shared opt-in quietStatusText under Customization > Nearby window hides empty status labels and pause-overlay graphics, retaining hover explanations and existing player/invite/request paths. Appearance and Position panels compacted to retain space above the footer. Starts off; restore Nearby defaults clears it. No changes to buff selection or combat payloads.

### Fixed and diagnostics
- Main PreClick now rechecks role-filtered single-target group recipients against current role evidence; a changed role cancels the stale payload. Explicit Target/Nearby and personal actions retain their independent rules. Real-dispatcher regression exposed this existing gap during Mage integration.
- Manual consumable icon hover now invokes the existing helperQuick chooser with that icon as anchor. Pager retains the initiating action/anchor rather than depending on the unrelated main action; choices still update preferences and pass existing current-item secure validation at use. The old hook existed only on the main reminder. Thanks to Fastpoke for the report; this is a reproduced missing hook in mocks, not confirmation of their particular setup.
- Dismissal diagnostics distinguish manual versus stronger-effect rejection, show recorded age and remaining time or zone-reset lifetime, and retain the existing Restore action. New session-only helperDismissAt metadata clears on restoration, zone change and expiry. Suppression behavior itself is unchanged; the owner's original incident is not conclusively diagnosed.

### Thanks
- Thank you, tinect, for the provider explanation, Thorns feature, translations and tests. Thank you, abrockhoff, for the Mage role-targeting suggestion. Original PR commits preserved in the integration merge.

### Validation and scope
- Full mocked release suite: **3,960 PASS / 0 FAIL**, evidence docs/reviews/1.30.14-release-final.txt. Prior focused integration passed374/0, including real Mage PreClick role-change rejection, provider/Thorns behavior, request cooldowns, Helpers geometry and translation coverage. All55 TOC Lua modules load and compile. Owner approved the installed beta layout; no independent native gameplay test claimed. Stable promotion changes only version and release-note files from approved beta2. No food stock-order or suppression-policy change.


# BuffTap 1.30.13

### Fixed
- Register PLAYER_UNGHOST in the core dispatcher. Process death/release/revival cache invalidation and refresh before the class-readiness handler can consume the event. Previously a disabled readiness helper could swallow the corpse-return wake, and PLAYER_ALIVE did not explicitly invalidate cached coverage.
- Invalidate roster and aura snapshots immediately and schedule bounded 0.25s/1s follow-ups for late life/aura state. Another death cancels those follow-ups. Existing combat, resting, settings and BG secrecy checks remain unchanged. No new settings or saved-variable migration.

### Validation
- Focused mocked integration: 192 PASS / 0 FAIL, covering corpse recovery, direct resurrection, delayed state, retained buffs, combat, repeated death, BG recovery and Utility cancellation. Full mocked release suite: **3,918 PASS / 0 FAIL**. All 55 Lua modules load and compile. Native-client revival behavior has not been independently verified.

# BuffTap 1.30.12

### Added
- Narrow unknown-owner blessing fallback for solo open-world Nearby strangers, using the existing targetBlessingFallback preference. Scope requires a current tracked nameplate Player GUID, an explicitly non-grouped player and explicitly outside any instance. Direct Target, party/raid and all instanced behavior retain the strict ownership guard. Complete readable aura identities and existing recipient/secure-click eligibility remain required.
- Up to 64 session-only records correlate a successful prepared Nearby single blessing with spell, recipient identity, current player/profile and cast identity where supplied. Both main and row click paths participate. Failed/interrupted, stale, recycled or mismatched events do not confirm a record. Greater/group cast coverage is not inferred.
- Matching effects retain their chosen family through unknown ownership and ordinary nameplate departures. A two-second settling window handles delayed application; complete readable removal or public expiry retires a record. A one-hour retention ceiling and oldest-entry eviction bound memory. World/zone entry resets it. Verified foreign ownership supersedes memory; known own blessings and unknown tactical blessings remain protected.

### Compatibility and limits
- There is no new saved setting or UI control. The existing fallback tooltip, with four translations, explains the solo Nearby exception. The record is not persisted. A reload, eviction or unobserved manual cast can leave no evidence of a previous own blessing, so an initial replacement remains possible. Memory reduces repeated switching rather than proving hidden ownership. Unknown/incomplete aura identity still blocks selection.
- Thanks to Gisborne for the report that prompted this usability improvement. Their specific settings/ownership failure has not been independently reproduced.

### Validation
- Affected mocked run: 901 PASS / 1 test-fixture FAIL; the corrected profile-isolation follow-up passes (91 PASS / 0 FAIL including baseline). The original focused run passed 266 checks. Full mocked release suite: **3,909 PASS / 0 FAIL**. All 55 Lua modules load and compile. Native open-world behavior is not independently verified.

# BuffTap 1.30.11

### Added
- Integrates tinect's PR #10 (b474cd2) and PR #11 (de14ac8). GroupRequestProviders reads party/raid units for the existing opt-in group requests and appends request-only roster rows when no corresponding nameplate row exists. Main and Broker tooltips list at most five possible providers. Class hints do not prove a learned spell.
- Default-off groupRequestPartyChat profile preference routes explicit five-player dungeon requests to PARTY, or INSTANCE_CHAT for instance-only groups. Other requests retain WHISPER. Existing current-recipient, public missing-aura, per-player 180-second cooldown and chat-lockdown checks remain authoritative. No automatic messages, new casting payloads or BG aura inference.
- Completes four-locale dictionary gaps and display-time translation wiring for Nearby statuses/errors, Broker hint, Supplies and spec titles. Includes contributor regression tests and literal-key coverage scanner. Translations remain LLM-assisted without native-speaker validation.

### Integration corrections
- Count appended unique roster providers in Nearby totals, without treating them as pending casts or double-counting nameplate duplicates. Keep roster display stability when plates are disabled, and show an appropriate no-group-request empty state instead of demanding nameplates.
- Preserve complete Forever character names in dungeon chat. Refuse a group-chat destination when instance information is hidden/unavailable. Existing request eligibility remains unchanged.
- Adds contributor credit in repository and packaged CREDITS.md. Original contributor commits are retained in the integration history for attribution.

### Validation
- Affected mocked integration run: **356 PASS / 0 FAIL**, including both contributor test modules, six additional integration regressions, existing group-request and blessing cooldown cases, four-locale text checks and imported baseline. Owner accepted the installed beta. Full mocked release suite: **3,870 PASS / 0 FAIL**; all **55** TOC Lua modules load/compile. Exhaustive native roster/chat and native-speaker translation validation are not claimed. Saved-settings files remain untouched.

### Thanks
Thank you, **[tinect](https://github.com/tinect)**, for the group-request improvements, localization fixes and regression coverage in [PR #10](https://github.com/Hitshade/BuffTap/pull/10) and [PR #11](https://github.com/Hitshade/BuffTap/pull/11)!

# BuffTap 1.30.10

### Added
- Thanks to user_qgcre5cpsukgxn3x for the battleground question that prompted this work.
- Opt-in, profile-scoped post-death battleground self-rebuff checklist, using the existing protected main reminder and normal binding outside combat. A witnessed PLAYER_DEAD arms memory only in a restricted PvP instance. Reload, zone/world entry, profile changes and disabling the preference invalidate or isolate this evidence. No group display, group estimate, timer-based hidden coverage, automatic cast or chat behavior is added.
- Matching successful prepared self-casts complete a coverage family. Untargetable personal spells also accept the player's ordinary action-bar success. Shared spells require the captured player-targeted attempt, current identity, spell ID, recent attempt and matching cast identity where available. Failed/interrupted attempts do not complete the checklist. Armor and blessing alternatives share coverage.
- My buffs switch and explanatory tooltip, four locale translations, and diagnostics for enabled state, recorded death, completed families and current unverified action. The new saved preference defaults false; evidence is session-only and never serialized.

### Fixed
- BG per-spell reads distinguish zero returned values (refusal/unknown) from one explicit nil (readable absence); missing player getter can use the player-only unit getter. Secrecy checks remain mandatory. Readable public aura timing now participates in ordinary refresh thresholds and exact wake scheduling; unreadable timing preserves presence.
- Self-only BG selection now includes applicable auras and Battle Shout while retaining the personal-aspect whitelist; party-wide Hunter aspects remain excluded. Existing resource, spell availability, combat, pause and protected-click validation remain in force. Fresh click checks also verify the secure spell and player recipient payload.

### Validation and limits
- Local focused mocked run: 163 PASS / 0 FAIL including imported baseline, covering real event dispatch and PreClick, death/reset, successful/failed/unrelated casts, profiles, class families, resources, public/hidden reads and scheduled expiry. Full release run: 3,813 PASS / 1 FAIL, the sole failure being an obsolete Druid footer-position expectation after the owner-approved uniform alignment. Updated that expectation; the affected layout run passes 320 / 0, including both class positions. No unresolved failures; the complete suite was not repeated for the test-only expectation correction. Native Forever battleground behavior has not been confirmed.
- Hidden aura memory is deliberately limited: another caster's buff may produce a redundant offer; later expiry or dispels cannot be detected reliably. No ongoing hidden-buff refresh is inferred. Only a death observed after enabling the preference starts the checklist. Ordinary non-BG selection and group BG support are outside this change.

# BuffTap 1.30.9

### Fixed
- Camping expiry reminders no longer require camp proximity for an active sleeping-bag XP aura with readable, positive remaining time at or below the configured warning threshold. The previous shared campAnywhere/proximity gate suppressed the expiry warning when Warn away from camp was off.
- Missing XP buffs, healthy incomplete stacks, unknown expiry and expired effects retain the existing proximity preference. The portable exception ends when the aura disappears. Camp-benefit proximity, master/XP eligibility, combat, mounted, dead, instance, resting/AFK, snooze, tray and sound behavior remain unchanged. No item-use or casting changes and no saved-settings migration.
- Updated the proximity tooltip and its four locale translations to explain the active-expiry exception. Thanks to B-nayas for GitHub #9 and the useful settings screenshot.

### Validation and limits
- Affected mocked camping run: 228 PASS / 0 FAIL including imported baseline; covers scheduled expiry, partial-stack distinction, proximity on/off, aura removal, unreadable expiry, existing pause gates and sound behavior. All 55 Lua modules compile. Full mocked release suite: 3,772 PASS / 0 FAIL. No native-client reproduction or verification claimed.

# BuffTap 1.30.8

### Fixed
- Nearby and party/raid buff requests now evaluate every selected blessing independently using the existing missing-effect check. Removed the blanket any-blessing veto and one-blessing selection, which suppressed all further blessing requests after receiving any blessing. Greater equivalents still satisfy their corresponding effect; active effects and disabled choices are excluded.
- Credits: moe0110 reported the Paladin-specific request failure.

### Compatibility and validation
- The existing 180-second per-recipient cooldown, explicit whisper input, recipient identity and scope checks are unchanged. This affects requests only, not Paladin casting priorities or assignments. No saved-settings migration.
- Focused regression run: 114 PASS / 0 FAIL, including 24 new cases and imported baseline. Existing group-request/provider affected checks: 288 PASS / 0 FAIL (overlapping coverage). Full mocked release suite: 3,752 PASS / 0 FAIL; all 55 Lua modules compile. No native-client verification claimed.

# BuffTap 1.30.7

### Added
- Credits: user_wd9jcv476g95ecdl's Headmaster's Charge question prompted the researched equipment entries and focused integration into Utility.
- Utility checklist entries for Headmaster's Charge (13937/use and aura 18264, main-hand slot 16) and Admiral's Hat (10030/12022, head slot 1). Both require explicit selection, including on legacy Auto setups. They can coexist with Arcane Censer and other independently selected Utility effects.
- Small equippedSlot metadata extension: current slot identity is validated at selection, preparation and input; equipped presence supplies stock even when bag counting excludes the worn item; cooldown validation uses the inventory slot API. Missing/unreadable readiness fails closed. Equipment changes invalidate inventory metadata/UI, and unequipped gear is omitted from manual icons.

### Compatibility and limits
- Equipment secure item payloads now name the inventory slot, avoiding by-name ambiguity with another copy in bags. Current item identity and the prepared slot payload are rechecked at physical input on both main and manual buttons.
- Picker, checklist strip/summary and manual tooltip show equipped status rather than counting worn gear as bag stock. Manual equipment icons have no low-stock number; ordinary consumable counts remain unchanged. Regression fixtures start gear with zero bag copies, with separate spare-copy and equip-cooldown cases.
- Existing consumable whitelist, item-use metadata, level, aura, usability, cooldown and pause validation remain in place. No gear swaps, new page, raid coverage planner, automatic activation or combat aura decisions. Existing Utility confirmations support reusable items through the use-spell event and observed aura. A gear reminder's unavailable state does not block another checklist effect.
- Current Forever build 71139 item/aura mappings were researched; live equipment activation, stacking and party range/unequip behavior still need owner testing. Reminder eligibility observes the player's matching effect; it does not claim every party member is covered. Focused verification results are recorded in docs/HANDOFF.md.

### Validation
- Full mocked release suite: 3,728 passed, zero failed. Earlier affected checks: 202 passed, zero failed (overlapping coverage). All 55 registered Lua modules compile. Owner reviewed the beta layout; native equipment activation and stacking are not claimed.

# BuffTap 1.30.6

### Added
- Eight verified food entries: Boiled Clams, Clam Chowder, Undermine Clam Chowder, Blessed Sunfruit, Prowler Steak, Filet o' Flank, Sunrise Omelette and Clam Linguine. Added their lasting-effect and eating recognition. Thanks to tholo for GitHub #8, which prompted the broader audit.

### Fixed
- Updated Murloc Fin Soup's current use spell and 3-Stamina description, and Goblin Deviled Clams' current use/buff mapping and 5-Stamina description. The latter no longer claims Spirit. Old curated data described Undermine Clam Chowder as regeneration-only, omitting its maintained buff.
- Refreshed food against eight client tables from build 1.60.1.71139 and 320 current Forever tooltips; cross-checked public addon food/discovery data. All 127 food-use mappings match current exports. Prowler Steak and Sunrise Omelette required scanning beyond the ordinary food subclass.

### Compatibility and limits
- Appended additions after the original 119 choices, preserving Auto order and saved selections. No settings migration or runtime eligibility changes. Retained seasonal recognition where current tooltips confirm buffs but exported trigger chains are incomplete. Shared aura IDs cannot identify an exact meal or effect strength. Global data-build label remains 71091 because other consumable families were not re-audited.
- Full mocked release suite: 3,702 passed, zero failed. Earlier affected run: 478 passed, zero failed, including 34 dedicated new scenarios (overlapping coverage, not summed). All 55 Lua modules compile. No native-client food test claimed.

# BuffTap 1.30.5

### Added
- Account-global Automatic/English preference in Customization > Interface, outside profile/class/export settings. Localization resolves it before locale-file guards and cached navigation labels. Selection remains pending until explicit UI reload; game-supplied item/spell names and user-authored messages are not rewritten.

### Fixed
- Supplies refresh now localizes stock states, normal/snoozed/disabled/empty explanations and tooltip templates. Consumable stock labels, weapon suffixes, binding-failure messages and group-number labels use lookup before interpolation.
- Filled the 147-key German-only gap in Spanish, French and Brazilian Portuguese; four dictionaries now have matching key sets. Consolidated duplicate keys, retained prefix spacing, corrected Spanish resurrection-cleanse wording and German combat-safety ambiguity, and aligned generic French/Portuguese cleanse terminology and quoted option labels.
- Credits: Xprit44's Supplies report prompted the work. Independent Claude review corroborated coverage and wording issues. Translation drafts remain LLM-assisted, not native-speaker or official-client terminology certification. We rejected the proposed English wording that incorrectly described Never cleanse as a player list; it lists debuffs. Existing runtime/gameplay safeguards unchanged.

### Validation and limits
- 109 dedicated localization checks passed, zero failed; separate affected Supplies/profile run: 895 passed, zero failed (overlapping baseline checks, not summed). All 55 Lua modules compile. Review reconciliation recorded in docs/HANDOFF.md. No full gameplay suite or native layout/translation testing claimed. English override requires reload; unsupported locales retain English fallback. Owner accepted the installed beta and authorized stable publication.

# BuffTap 1.30.4

### Fixed
- CleanseNeed accepts positive remaining lifetime instead of requiring more than three seconds. This shared predicate applies to out-of-combat selection and fresh input validation, including group/target/Nearby scopes. A short remaining duration no longer cancels an otherwise valid cleanse. Expired records still fail; untimed effects keep their existing behavior.
- Never cleanse, allowed types, scope/identity, range, resource and existing Abolish suppression policies unchanged. Combat native controls do not use this duration predicate and are unchanged. No saved-settings migration.

### Validation
- 114 focused mocked checks passed, zero failed, including actual input validation at 3, 1 and 0.1 seconds, expired-record rejection and last-second Never cleanse coverage. Owner accepted the installed beta for release. No full-suite rerun or native combat testing claimed; combat implementation unchanged.

# BuffTap 1.30.3

### Added
- GitHub #7: allow all group-spell thresholds to range from 1 to 5, including Greater Blessings. Updated legacy settings normalization, Party/Raid context cloning, per-buff setter/resolver, slash commands and all three threshold sliders. Defaults remain groupNeed=3 and blessingNeed=2; no migration or talent detection required.
- Existing assignments, explicit exclusions, spell/rank/resource checks, live reagent-usability policy and bounded group-cast fallback remain in effect. Player input is still required. Thanks to Pepperybacon (GitHub #7) for the suggestion; expanded to all classes at the owner's request.

### Validation and limits
- 414 focused mocked checks passed, zero failed, including 12 new threshold cases. All 55 Lua modules compile. Existing 1.30.2 full-suite evidence remains separate; no full-suite rerun or native Forever test is claimed for this narrow change.

# BuffTap 1.30.2

### Group eligibility and affected scope
- Centralized the five supported long-duration Mage/Priest/Druid paired spells as caster-centered raid-wide casts. Selection counts eligible missing players across raid subgroups and revalidates the current roster at input time. Greater Blessings remain class-wide with assignment/replacement checks.
- Group candidate ranks now apply the catalog learning-level-minus-ten allowance to individually known paired ranks. Unknown external levels still fail closed; ordinary singles and unpaired broadcasts retain their existing rank policy. Current server recipient minima have not been independently tested.
- Automatic class-benefit defaults govern counts without vetoing incidental coverage. Explicit false class/subgroup/self preferences and dismissal protections remain meaningful. Pets neither count toward player group thresholds nor veto group casts.
- Caster-centered preparation no longer relies on direct range to each recipient. An explicitly verified UnitDistanceSquared result outside 100 yards excludes that need; unavailable distance falls back to the existing visible, connected, identified roster checks without claiming exact radius verification.
- PvPGuardActive exempts PvE party/raid instances, retaining the existing battleground/arena exemptions. Outdoors, paired raid casts and the client-data-backed raid-wide Battle Shout guard inspect all affected raid members, rather than just the anchor subgroup.

### Bounded recovery and diagnostics
- Added session-only group-family/raid-or-class fallback. Real input captures recipient identities; sent cast GUIDs correlate result events when available. Matching recipient-level refusal holds the group family for five minutes; an unspecified rejection uses a short 15-second fallback. Recognized caster, resource, cooldown, range and line-of-sight errors do not imply recipient ineligibility.
- After success, two settled out-of-combat reads can identify the same still-missing recipients and offer singles for 60 seconds. A single late read, unreadable aura, changed identity, combat interruption, disabled addon or changed context does not establish failed coverage. Roster/zone changes reset temporary state; all casting continues to require ordinary user input.
- Full check-up captures scope/count/threshold/rank rejection, explicit versus default-filter semantics, validation failure and native usability/no-power plus reagent stock. Extra diagnostic reagent queries run only during capture. Debug/check-up include the bounded latest cast outcome and active fallback count. No permanent polling or combat aura inspection added.
- Existing reagent IDs, quantity policy and live-usability waiver behavior are unchanged. No saved-settings migration. New English tooltip guidance explains incidental group coverage and outdoor-only PvP protection; localized fallback remains available.

### Validation and limits
- Owner accepted the local beta for release. Full release verification is recorded in the release build receipt. No native Forever test is claimed. Not a confirmed diagnosis or resolution of the original Arcane Brilliance report. Thanks to the reporter for prompting the review; existing contributor credits remain intact.

# BuffTap 1.30.1

### Fixed
- Combat self/grid controls retain a bounded pool of conventional secure buttons, native containers and cosmetic resources instead of discarding/recreating them on signature changes. Appearance is reapplied outside combat using the public GetAuraSlotFrame interface; native references and aura observations are not retained. Existing native slots are enabled/filtered in place; learning a previously unsupported type creates only its first slot per unit. Removed actions clear stale mouse spell attributes. Input hooks are installed once. Position/opacity-only self updates do not restyle native controls.
- Grid refresh computes a lightweight settings/plan/revision key and skips layout, raid subgroup reads, all 45 anchor writes and idle recoloring when unchanged. Group/identity/connection/faction and combat-exit events invalidate the cached placement. Combat changes still defer to combat exit; no cast-target or aura-reading behavior is added.
- ConsumableChecklistExplanation now passes parent to CategoryRestingPause. Elixirs/Utility status respects the family's location override instead of an undefined variable selecting the legacy category gate. Runtime consumable eligibility is unchanged.

### Clarity and maintenance
- Added 36 combat-control, direction, preview, status and safety strings in each supported locale: deDE, esES, frFR and ptBR. Authored translations are not native-speaker verified. Removed stale experimental/beta wording from stable feature tooltips and the diagnostic heading.
- Combat self/group tooltips and the group hover guide explicitly explain current-unit slot targeting and bypassed blacklist/PvP protection; combat Never cleanse exclusions remain unguaranteed. No attempt is made to inspect secret combat auras or silently add dynamic click-time gates.
- Position card ends at the page's 720-unit bound. Unexpected native initialization during combat records a diagnostic and returns without touching the frame, instead of throwing. Historical handoff/development receipts are archived intact, with current docs consolidated.
- Reviewed duplicate food names: the additional Grilled Squid/Tender Wolf Steak IDs are intentional distinct items sharing effects. Picker data has no duplicate IDs; carried quantities and exact selected IDs remain separate. No item variants were removed.

### Validation
- Affected regression run: 1,222 mocked scenarios passed, zero failed (combat controls, cleansing, consumables, manual consumables and profile persistence). Full release runner: 3,600 mocked scenarios passed, zero failed. Dedicated allocation checks cover repeated size/style/color/spell/toggle changes, zero unchanged-refresh layout work, palette updates, combat deferral and correct location explanations. The owner reports the local beta seems good after testing. This is not exhaustive class/raid-transition validation; mocks cannot prove native forbidden/secure interoperability.
- GitHub open/recent issue searches on 2026-11-27 returned no issues. Owner approved promotion of the tested local beta to 1.30.1; gameplay code is unchanged during promotion.

# BuffTap 1.30.0

### Added: optional combat cleansing
BuffTap can now prepare manual combat-cleanse buttons for the player and a party/raid grid. Both options default off under Cleanse > Combat cleansing. This is separate from the existing out-of-combat maintenance queue: every combat cast requires a direct left/right mouse click, and the normal buff binding is unchanged. Combat displays do not schedule alert sounds.

- CombatCleanse.lua prepares a conventional secure action parent for player, with mouse-disabled native aura indicators. Fixed learned-spell mouse mappings cover Druid Curse/Poison, Priest Magic/Disease, Shaman Poison/Disease, Mage Curse and Paladin cleansing. The self display follows main-icon position, size, opacity, style and strata, works while grouped when enabled, and retains an invisible hit area throughout alive combat even without a warning.
- CombatCleanseGrid.lua prepares 40 raid tokens plus player/four party tokens outside combat. Each secure unit matches its native aura container unit. Exclusive party/raid native visibility drivers require unit existence; no addon combat aura inspection, protected retargeting, automatic casts or override-binding changes are introduced. Group frames remain visible while grouped, including outside combat.
- Grid settings include 18–64 px icons, spacing, columns, four growth directions, five-slot subgroup lines, modern/classic styling, idle opacity/color, class idle colors, per-dispel colors and independent positioning or main-icon following. Compact L/R cues and current-unit hover guides explain prepared mouse assignments. Group layout/subgroup reflow and spell updates defer until combat ends; unique reserved positions avoid overlaps for newly occupied tokens.
- One coordinate/bounds calculation drives live placement, settings preview and the non-casting 40-slot actual-size Edit Mode preview. Move frames uses the standard Done/Cancel session, returns to Combat cleansing and restores grid placement/following on Cancel.

### Changed: clearer cleansing settings
- Two underline-navigation tabs match Customization. Cleansing retains type/scope choices, resurrection and the shared Never cleanse list. Owner-provided faction illustrations use padded native TGA assets. Compact cards recover list space; non-resurrecting classes omit the unused resurrection panel and gain another 104 UI units. Applicable low-level classes can still configure resurrection before learning it.
- Border-color sample aligns with type toggles. Subgroup mode clearly disables and fixes line length at five while retaining the stored free-layout column preference. New settings are class-scoped through existing profile copying; defaults preserve previous behavior.

### Fixed: Nearby mana notice
- Nearby spell-cost failures have their own scan-local state and pinned shortage banner when no Nearby action is affordable. The notice remains visible alongside player rows, clears after recovery and does not feed the personal reminder. Existing reserve, casting and browsing eligibility remains unchanged.

### Compatibility, limits and verification
- Existing out-of-combat identity, eligibility, PvP and Never cleanse checks are unchanged. Native hidden combat auras may ignore spell-ID exclusions; name-based Never cleanse matching cannot run there. No guarantee of combat exclusions is made. The player decides whether removing a debuff is safe. No friendly-target combat display or combat resurrection grid is included.
- Owner confirmed live self-cleansing in beta4 and successful group combat cleansing during release preparation. Combat roster transitions across all raid sizes/classes are not exhaustively live-tested. Final full release runner: 3,584 mocked scenarios passed, zero failed. The earlier 161 focused scenarios covered setup, mappings, driver emission, combat deferral, failure cleanup, layout and move flows. Mock contracts do not establish native secure casting. New captions currently use English fallback where translations are unavailable.
- Public Decursive and Blizzard AuraContainer sources informed the design. Implementation is independent, with no copied Decursive dependency. Thanks to the players requesting combat cleansing, including user_kbs7uyenzaek2kc2, and the owner's beta feedback. GitHub open/recent searches on 2026-11-27 returned no issues.

# BuffTap 1.29.4

### Fixed
- The passive main mana-wait display used shared manaBlocked/manaFloorBlocked flags. Nearby validation and the friendly-target reserve gate could set them without any pending main buff, showing a grey main icon on a fully buffed character. This dates to the mana-wait display added in 1.26.1 and is not Priest-specific.
- mainManaBlocked is reset during Select and set by non-Nearby, non-nameplate spell validation or a needed SmartShift return. ShowManaWait now requires this main-action evidence. Queue passes save/restore it. Existing shared resource flags, recovery events, cast eligibility, reserve settings and Nearby pause/status handling are unchanged. No settings migration.

### Validation and limits
- Affected mocked checks cover mana displays, Nearby, Warrior rage suppression, SmartShift and buff queues. 562 checks passed, zero failed; the full suite was not repeated for this scoped fix. All registered Lua modules compile. No live-client verification claimed.
- GitHub open/recent issue searches on 2026-11-26 found no reports requiring additional scope.

# BuffTap 1.29.3

### Added
- Per-visible-family consumableLocations choices (everywhere/instances), routed through Solo/Party/Raid and spec overlays, including reset/copy and profile import/export allowlists. The legacy consumablesInstanceOnly flag remains the fallback for unset entries, preserving old choices. Food, Flask, Elixirs and Utility get selectors in existing rows; child checklist families inherit their parent location.
- Optional groupRequests, off by default and independent of Nearby/group buffing. Helpers provides independent Nearby players / Party and raid switches plus an Open window shortcut. Requests are shown on the existing Nearby rows; no separate recipient selector remains. Groups also has a settings shortcut. Nameplate GUIDs are matched against the current party/raid roster, class and identity; missing buffs are rechecked on click. Reuses requestBuffs, requestMessage, blessing coverage and the shared 180-second per-GUID throttle. One explicit request-icon click sends one whisper; no bulk or automatic chat.
- Full check-up includes on-demand learned maintenance spell usability/cooldown return shapes and carried bag slots. No polling or weaker readiness gate. Live cooldown responses remain to be collected.

### Fixed and reviewed
- A.CarriedBagIDs includes the extra equipped bag slot reported through Enum.BagIndex.ReagentBag or NUM_TOTAL_EQUIPPED_BAG_SLOTS. Discovery, camp bag lookup and class-item inventory/capacity checks use the same bounded carried-only enumeration. No bank or saved inventory scanning.
- Reviewed all 207 existing visible consumable item-to-use-spell mappings against Blizzard Forever 1.60.1.71091 client DB2 exports mirrored by wago.tools: all matched. Added food variants 287973/287974 with existing use/effect chains. Mithril Head Trout was already supported. Eight new Endless elixirs remain deferred because client-table presence alone does not establish availability or maintenance suitability.
- Auto, Manual and PreClick validation all honor category location rules. The resting switch remains common. Existing active-effect protection, item metadata/level checks and verified spell mappings remain intact.

### Validation and limits
- Owner approved stable publication after installing and reviewing the beta. Beta1 baseline: 3,518 full mocked scenarios passed, zero failed. This correction uses affected Nearby/group-request/provider-sort/consumable/layout checks; 350 affected mocked checks passed, zero failed (including real Nearby request-row clicks). Full suite not rerun for this scoped correction. Final visual follow-ups passed 144 affected mocked layout checks, zero failed; the full suite was not repeated. All 52 registered Lua modules compile. GitHub review on 2026-11-25 found no open or newly updated issues. UI geometry checks and translations are author-reviewed, not native client/native-speaker verification.
- No shopping list, arbitrary buff groups, combat casting, automatic whispers or purchase/bank features added. No live-client result claimed. Evidence: research/consumables-1.29.3 and research/competitor-review-2026-11-24.json.

# BuffTap 1.29.2

### Fixed
- Main PreClick returns after successful resurrection-specific validation rather than trying to resolve a revive:<GUID> key as a catalogued buff. Preserves all existing revive recipient, scope, incoming-resurrection and spell checks. Adds successful click and invalidation regressions for Priest, Paladin, Shaman and Druid.
- Cleanse.lua requires explicit spell usability and readable, enabled, non-active cooldown data. Maintenance waits for active cooldowns, including the GCD, rather than guessing from a short duration. Nil/restricted/error answers no longer authorize the reminder. Existing unknown-range compatibility behavior is unchanged.
- Non-Nearby out-of-range cleanses collect bounded candidates alongside revive candidates. The range heartbeat uses ValidateCleanse for cleanse actions. Grey-notice dismissal remains separate from the real cast. Retains beta1's nameplate exclusion so Nearby never feeds main range notices.
- ThanksInGroup requires explicit group/raid state, a valid roster count and complete readable expected units before authorizing an outsider. It rechecks group state/count before returning false. Shared automatic/manual callers inherit the stricter gate without new settings, caches or messages.

### Cleanup and text
- Restore reminders, zone resets and ResetEverything cancel dismissal timers as well as their maps. Nearby history pruning removes expired favor, request and social records during existing activity, at most once a minute; no new polling timer.
- Replaced three hard-coded Linux test paths with ROOT. Replaced the Nearby reset test's tautology with actual two-click confirmation and false-to-true assertions. The aggregate prints its true final total after every import and exits nonzero for recorded failures.
- Localized remaining reported Nearby tooltip paths and seven missing reminder/Camping/Thanks labels in deDE/esES/frFR/ptBR. These are author-written translations, not native-speaker verification. Lightly revised the ten in-game note records, preserving historical scope and retained credits.
- Updated stale spec comments; dual-spec routing and event coverage are unchanged. No new settings, SavedVariables schema changes, dependencies or secure-button layout changes. Archived release receipts remain historical.

### Validation and status
- Validation: 531 focused and 3,481 full mocked scenarios passed, zero failed. The portable aggregate completed without harness errors in 332.5 seconds; Lua/Python/TOC source hashes were unchanged throughout. All 51 registered Lua modules compile. No additional live-client verification claimed. Stable promotion changes only version identity and release wording; the tested beta2 behavior is unchanged.
- Owner authorized stable publication after installing beta2. GitHub review on 2026-11-24 found no open or newly updated issues; historical #3/#4/#5 reports and existing contributor credits remain unchanged.

# BuffTap 1.29.1

### Fixed
- Right-click dismiss did nothing on the greyed out-of-range reminder (Options: show out-of-range reminders). The display stood in for the blocked spell reminder but recorded the dismissal under its own `range:` key, and `OutOfRangeDisplay` always picked the first blocked player without checking suppression, so the icon stayed. `OutOfRangeDisplay` now skips players whose greyed notice was dismissed (their own `range:` key, same timer as other dismissals), so the next out-of-range player shows instead. The real spell reminder is not dismissed, so it returns by itself once the player is back in range and still missing the buff. Restore reminders clears it as before. Reported for Blessings; the same path served every buff. Test added in tests/test_review_1263.py.

# BuffTap 1.29.0

### Added
- Dual spec. One per-character switch, "Different settings per spec", on My buffs, Weapons and Consumables, with Spec 1 and Spec 2 pills keyed to the spec group number (`GetNumSpecGroups`, `C_SpecializationInfo.GetActiveSpecGroup`, read on every refresh; the spec index is not trusted). A green dot marks the active spec. While the switch is on, every edit on those pages goes to the spec shown; Solo, Party and Raid still apply underneath. Storage is `db.situationSettings.spec = {enabled, [1], [2]}` layered on top of the situation result in every context; "default" in a spec value falls back to the situation value, and explicit values are never removed for equalling the base.
- Scope: every My buffs on/off row (`buffs` map), shield charge refresh (`buffCharges` for Lightning and Water Shield), the whole Weapons page and the whole Consumables page, for all nine classes. Shared across specs: buff timers, priorities and everything else. Rows show a "Spec N" tag (either-or families: mage armor, seals, paladin auras, shields, aspects, demon armor) or "Differs from Spec N" (other rows, Consumables).
- The row shows for every character. With one spec group the active spec reads as Spec 1 and Spec 2 edits are stored and applied once dual spec is learned. If the group cannot be read, no spec layer is applied.
- New code: `B:SpecGroup`, `SpecEnabled`, `ActiveSpec`, `EditSpec`, `SpecValues`, `SpecApplies`, `SpecRoutes`, `SpecDiffers`, `SpecTag`, `SetSpecEnabled`, `SetEditSpec`, `SetSpecValue` (Situations.lua); bar in SituationOptions.lua (controls set `visualInsetX` so the card inset leaves them alone); `SituationPreview(context,category,spec)`; Catalog.lua keeps `coverageFamily`.
- Solo thanks: new "Thank players outside my group" switch (`helperThanksOutsiders`, default off, needs the first switch; shared across profiles). In a group outdoors it thanks casters outside the group only. `B:ThanksInGroup(guid)` is false when ungrouped, nil when the roster or GUID is unreadable and true for a member; nil blocks (fail closed). Checked at capture, at dispatch and for manual thank-yous (also re-checked when the manual thank-you is sent). Never in instances or combat; ignored players are still skipped. Thanks diagnostics reports the setting.
- Quick item choice (main-icon popup) now writes to the spec you are in when the switch is on.
- Text: new strings with deDE, esES, frFR and ptBR translations (author's own, not reviewed by a native speaker).
- Tests: tests/test_dualspec.py (58) and tests/test_thanks_outsiders.py (about 20), plus quick-choice, Nearby bounce and manual-thanks coverage.

### Fixed
- Nearby: a stronger-effect failure ("A more powerful spell is already active") did not always clear the person, so BuffTap retried several times. `CheckHelperBounce` now allows 1.5 s (was 0.5 s) between the click and the failure, and `HandleHelperError` no longer cancels the wait on an unrelated error message.

### Known limits
- Dual spec has only been checked in the mocked suite and on single-spec characters in the client. Whether the game fires an event on a spec switch, and what a switch looks like in between, is unknown, so the spec is read on every refresh.
- Outsider thanks depends on the game exposing who cast a stranger's buff while you are grouped. If it does not, nobody is thanked.
- The Nearby fix is covered by tests but has not been seen with a real stronger-buff failure in the client.

# BuffTap 1.28.1

### Fixed
- 1.28.0 regression: for a class with no aura buffs (Rogue) My buffs showed only the "No personal buff reminders for this class" card (`classEmpty`), so the Tracking pane that 1.28.0 moved onto My buffs was unreachable. My buffs for a class with no aura buffs to remind (Rogue; any class where `B:HasPersonalReminderBuffs()` is false) is now a compact page. New `B:MyBuffsCompact()` (SituationOptions.lua) is true for those classes. `UpdateContextControls()` then forces `B.buffsHelpersView=true` so the Tracking pane is shown directly, and hides the Solo / Party / Raid pills, the Class helpers tab strip, the Use Solo settings button and the status line. `UpdateHelperOptions()` starts the pane at `top=-8` instead of `-62` because no tab strip sits above it. `ClassHelpersSummary()` returns "This class has no aura buffs to remind. Tracking is below." for the page subtitle. Classes with buffs keep the full layout.
- `UpdateClassAwarePages()` no longer replaces My buffs with the "No personal buff reminders for this class" card for these classes: page 1 stays applicable (`{1,true,...}`), so the Tracking controls remain reachable.

### Changed
- Nearby page, How Nearby works card: the lower-right notes (plates and combat) ran to the card's bottom border. The open card now starts 10 px higher (`guideCard(-296)`, was -306) and is 424 tall (was 418) so it still ends 8 px above the footer (page area is 728 tall); the guide frame moved to match (`-336`) and the toggle to `-306`. `DrawNearbyGuide` (shared with the Nearby introduction window) tightens three gaps in the right column (PvP note 46 -> 42, nameplate note 12 -> 8, combat note 8 -> 6). New assertion in tests/test_class_card_polish_1269.py: the open card's bottom stays at or above 720.

### Added
- SpecProbe.lua, a read-only probe for dual talent specs, added to the TOC after Extras.lua and reported in the Full check-up as "Talents and spec" (`B:SpecProbeLines()`, called from `CheckupLines()`). It reports `GetNumSpecGroups`, `C_SpecializationInfo.GetActiveSpecGroup`, `GetNumSpecializations`, `C_SpecializationInfo.GetSpecialization` (current), `CanPlayerUseTalentSpecUI`, `CanPlayerUseTalentUI`, `IsInitialized`, `GetNumUnspentTalents`, `C_ClassTalents.GetActiveConfigID`, and per spec group the spec index, spec id/name/role, `GetCombatConfigIDForSpecGroup` and the number of saved loadouts. It also registers talent and spec events (ACTIVE_TALENT_GROUP_CHANGED, PLAYER_TALENT_UPDATE, CHARACTER_POINTS_CHANGED, PLAYER_SPECIALIZATION_CHANGED, TALENT_GROUP_ROLE_CHANGED, ACTIVE_PLAYER_SPECIALIZATION_CHANGED, TRAIT_CONFIG_UPDATED) and lists which the client refused and which fired. Every call goes through `pcall` and a type check; nothing is written, no setting changes, and no spec feature exists yet. The classic calls (`GetNumTalentGroups`, `GetActiveTalentGroup`, `GetTalentTabInfo`) were checked on a single-spec Forever character and are absent from this client.
- Text: one new string ("This class has no aura buffs to remind. Tracking is below.") with deDE, esES, frFR and ptBR translations.
- Tests: tests/test_class_helpers_tab.py gains the compact-layout loop over the nine classes and two SpecProbe tests; tests/test_class_followup_1269.py now asserts My buffs stays open for every class; the open-card height assertion in tests/test_polish_127.py is 424.

### Known limits
- The compact Rogue page and the reworked Nearby guide card are checked in the mocked suite, and the owner looked at both in the client. The SpecProbe has only been run (by the owner, as chat one-liners) on a character with one spec. Output on a character with two specs is still unknown, which is why nothing is built on it.

# BuffTap 1.28.0

### Added
- My buffs: a **Class helpers** button beside Solo / Party / Raid (`BuildContextControls`, `group.helpers`, set apart by a thin rule texture so it does not read as a fourth setup). Its label comes from `B:ClassHelpersLabel()`: "Class helpers" for Warlock and Paladin, "Pet and tracking" for Hunter, "Tracking" for every other class. `B:ClassHelpersSummary()` replaces the page subtitle while it is open.
- `B:ApplyClassHelpersView()` swaps `f.buffContent` (list, column headers, footers) for the new `f.helpersPane`. The view is session state (`B.buffsHelpersView`): choosing Solo, Party or Raid, or closing the options window, clears it, so My buffs always opens on the buff list.
- Helpers page: a pointer card (`classHelpersCard`, `classHelpersTitle`, `classHelpersNote`, `classHelpersOpen`) and `B:OpenClassHelpers()`, which opens My buffs on the new tab.

### Changed
- The Tracking section and the Class readiness frame are still built by `BuildHelperPage`, but `StandardizeOptionsPages` reparents them into `f.helpersPane` and `UpdateHelperOptions` positions them there: class readiness first, tracking 8 px below it, or at the top for classes with no class readiness. Same widgets and the same `B.db` keys (helperTracking, helperTrackingFollow, helperTracker, helperTreasure, helperPet, helperHealthstone, helperSoulstone, helperOath, helperDemon, soulstoneParty, soulstoneRaid, soulstoneAssigned, soulstoneAssignedGUID, oathAssigned), so there is no saved-variable change or migration, and profiles export and import as before.
- The Soulstone target and preferred demon menus are reparented with their controls and now open downward from their buttons.
- The Hunter readiness card is shorter (100 px, Warlock and Paladin keep 144 px).
- While the tab is open, "Use Solo settings" and the Party/Raid status line are hidden, and none of Solo, Party or Raid is highlighted. The page's other buffs footer and refresh-timing panels belong to the buff list and are hidden with it.
- Text: the onboarding line and the demon diagnostic now say "Class helpers (My buffs)"; nine new strings (tab names, subtitles, pointer note, button, tab tooltip) with deDE, esES, frFR and ptBR translations, and one onboarding string replaced in all four locales.
- tests/test_helpers_spacing_1268.py now checks the pointer card instead of the moved cards.

- Helpers page redesign (`BuildHelperPage`): Solo thanks, Buff requests and Conveniences are now three full-width (692 px) cards stacked in that order with 8 px gaps, followed by the class helpers pointer card. Solo thanks gets a 215x224 picture on the left (`Media/ThanksScene.tga`, `f.thanksScene` with a 1 px rule edge, same pattern as the Camping scene), its checkboxes beside it, the emote picker with the Delay picker beneath it, and the thank-you message across the full bottom. The Camping picture (`Media/CampScene.tga`) was replaced with a 430x272 image in a 512x512 texture (shown at the same 215x136); the Solo thanks picture is now a 430x448 image in a 512x512 texture (shown at 215x224 for sharpness on scaled UIs), colour-graded and edge-faded to the panel. The Conveniences checkboxes are in two columns. No setting keys, handlers or tooltips changed.
- Helpers section titles (Solo thanks, Buff requests, Conveniences, Class helpers, Pet and tracking, Tracking) now get the same accent icon and hairline as other pages, through new `SECTION_ICONS` entries in OptionsStyle.lua. The thank-you message box and Reset button keep an 8 px gap.
- The Solo thanks picture follows faction: `UnitFactionGroup("player")` (already used by Camping.lua), called under `pcall`, selects `Media/ThanksSceneHorde.tga` for Horde and `Media/ThanksScene.tga` for Alliance or when the faction cannot be read. Both are 430x448 images in 512x512 textures. tests/test_thanks_art_faction.py (4 cases: Horde, Alliance, nil, error) is imported by tests/run_release.py.
- The Class helpers button gained a wand icon and more room from the Solo/Party/Raid separator.
- tests/test_helpers_spacing_1268.py rewritten for the new order (gaps, full width, art present, footer clearance, provider sort position).

### Known limits
- The owner reviewed the Class helpers tab and the redesigned Helpers page in the Forever client (screenshots of Warlock, Hunter, Paladin and Druid). Not confirmed in the client: the downward opening of the Soulstone and demon menus, the Horde Solo thanks picture, and the new Camping picture.
- Frame stacking of the reparented menus follows the pattern other moved controls use, but should be confirmed in game.

### Validation
- New tests/test_class_helpers_tab.py (15 cases: Druid, Warlock, Hunter and Paladin in enUS, deDE and frFR, plus combat, the Helpers pointer card and unchanged setting keys) is imported by tests/run_release.py. It covers the tab label per class, the pane replacing the list, Use Solo settings hidden on the tab, controls and menus reparented into the pane, the 8 px gap between class readiness and tracking, and the view resetting when Solo is chosen or the window closes.
- Updated for the move: test_helpers_spacing_1268 (pointer card instead of the moved cards), test_readiness (1 case) and test_warlock_review (5 Soulstone cases now open the tab first). A first full run had exactly those 5 failures, all assuming the old page; none remained after the update.
- Final full integrated mocked run on the release files: 3,319 PASS lines, zero FAIL records, no Lua tracebacks (log tests/release-1280-full.txt, kept locally). Includes tests/test_class_helpers_tab.py (15), the rewritten tests/test_helpers_spacing_1268.py and tests/test_thanks_art_faction.py (4). Not run in the Forever client; see Known limits.


# BuffTap 1.27.1

### Fixed
- Nearby.lua: the list is held still while the mouse is on a row (`nearbyHovered`), so rows do not jump under a click. The game does not always deliver `OnLeave` when the mouse sweeps off quickly or a row is hidden under it, which left the hold set and kept rows of players who had already left on screen until the next mouse event. `NearbyDisplayList` now calls `NearbyMouseHoldIsStale`, which clears the hold when `IsMouseOver()` returns false for every row, invite button and request button. It only acts on a plain `false`, so the mocked environment (no real mouse) is unaffected.
- A row that was blanked or hidden while its slide-and-fade animation (animated list) was playing could keep a faint ghost wash. `stopMotion` now stops that animation, and a hidden row is reset to full alpha.

### Validation
- Focused mocked runs of the Nearby modules (test_nearby, test_nearby_motion, test_nearby_invites, test_nearby_cleanse, test_nearby_resting, test_paladin_nearby_short, test_smartshift_nearby) and test_cleanups_12615: zero failures. Full integrated mocked run on the final files: 3,300 PASS records, zero FAIL records, exit 0.
- Seen by the owner in the Forever client while sweeping the mouse in a crowded area with the animated list on, out of combat; not reproduced after the change, which is evidence rather than proof.

# BuffTap 1.27.0

### Options window redesign
- OptionsStyle.lua: window and sidebar share one darker tone; new `PageTitle` font (SemiBold 22); section font is Bold 12. `T.Tile` adds an inset tile for card contents. `T.SectionTitle(fs,rightEdge)` uppercases ASCII titles, adds an accent icon from a prefix map (`SECTION_ICONS`), and `T.LayoutSectionRules()` draws a hairline from the measured text end to the card edge. `T.SectionIconFor` also matches the English original through a reverse lookup of the active locale, so translated titles keep their icons; titles that start empty can pass `sectionKey` and `sectionRight`.
- Page headers (OptionsRefinement.lua) are open and minimal: icon, title, description and an accent rule segment, with no header box.
- Scrollbars hide when the scroll range fits (`OnScrollRangeChanged`), and use a faint own thumb texture.
- Boxes inside boxes were removed: outer cards stay; plain switch rows lost their tiles (Weapons, Consumables, Cleanse, Blacklist, Groups). Camping keeps its tiles. Cards use 16 px equal spacing.
- Pages reworked: Weapons (application mode, coating and timing cards; Off hand row, picker, switch and tile only for classes that can dual wield or with an off-hand weapon equipped), Consumables (rules tile and family rows aligned), Supplies (item rows with icon, name, state, count and Remove; Add by name box aligned with the list card), Cleanse, My buffs (column headers centred, Sound and Priority separated), Target (wider list), Blacklist (target label and Block buttons), Groups.
- Camping: night-camp scene with timer tiles; new Media files CampScene, CampFlame, CampMoon, CampPin and CampClock.
- Groups: "All buffs" card has an emblem tile (GroupParty, GroupRaid textures), a hairline under the title row, a vertical hairline between columns and a short note under each setting. The per-buff section moves down with the card; the detail pane keeps its full height. Combat expiry on My buffs takes SmartShift's row for classes without SmartShift.

### Nearby
- `nearbyInCombat` now defaults on. A one-time rule (`nearbyInCombatRule`, shared across profiles) turns it on for existing characters, so a later choice sticks.
- "How Nearby works" starts collapsed; `db.nearbyGuideOpen` remembers the Show/Hide choice. The guide footer notes that Nearby stays open in combat.

### Localization
- New strings use `B:Text` with deDE, esES, frFR and ptBR entries: Show, Hide, the Nearby combat note, the four Groups helper lines, and the Camping tile strings. The Section icon lookup works in every locale.

### Fixed
- Blacklist list titles ran past their card edge (titles created empty missed the card's right edge).
- The Paladin Weapons page showed an Off hand switch over the timing card.
- Dead helper `supplyTile` removed; `T.LayoutSectionRules` and the icon guard use `rawget` so they behave the same in the mock environment.

### Validation
- Full integrated mocked run on the final files: 3,300 PASS records, zero FAIL records, exit 0. Tests pinning pre-1.27 coordinates (Weapons, Consumables, Groups) were updated to the new layout.
- All Lua modules compile under Lua 5.1; locale files compile and keep their format placeholders.
- Visual checks were done in the Forever client by the owner, one page at a time.

# BuffTap 1.26.15

### Added: Nearby can stay open in combat
- New shared profile preference `nearbyInCombat` (default false; included in profile copies, exports and Restore window defaults). Switch: Customization > Nearby window > Position > Keep open in combat.
- Nearby.lua `ApplyNearbyCombatVisibility` runs from `UpdateNearbyWindow` outside combat only. Off keeps the existing `[combat] hide` visibility driver; on calls `UnregisterStateDriver`, so the window stays up through combat. The per-row `[combat] blocked` driver that clears `type1`/`macrotext`/`spell`/`unit` is unchanged, so no row can cast in combat either way.
- Secure rows cannot be shown or hidden in combat, so with the option on, out-of-combat updates keep every visible slot (1..visible rows) shown; empty slots are drawn blank (`blankRow`: text and textures hidden, wash/hover alpha 0). The status button is raised above blank rows.
- `UpdateNearbyCombatList` refills those same rows in combat from `NearbyCombatPlayers`: tracked, live-GUID-verified, assistable, non-grouped players (friends/guild first, then arrival order), with PvP/blacklist/social tags and no aura reads. Row 1 shows the existing pause banner with the new reason "Paused: in combat. Invites still work." Only regions, the invite/request child buttons, the scroll slider and row alpha change; no secure frame is shown, hidden, moved, resized or given attributes in combat (the test mock asserts this). Runs on `PLAYER_REGEN_DISABLED` (and 0.2 s later), nameplate add/remove, invites, mouse wheel and the scroll slider. Afterwards the normal update clears combat style caches and redraws.
- `NearbyInviteName` permits combat only when `nearbyInCombat` is on. Click-time checks are unchanged: tracked nameplate GUID, live `UnitGUID`, assistable, not grouped, group size/leader rules and `GetDisplayedInviteType`. Buff requests (whispers), the right-click menu, view switching and dragging remain out-of-combat only.
- Diagnostics: Nearby line reports in-combat mode.

### Localization
- Added 131 missing translations to esES, frFR and ptBR and 48 to deDE (the strings deDE lacked), plus the new "Paused: in combat" banner reason. Covers text added since 1.26.9 that already passes through `B:Text`: Nearby combat option and tooltip, class information cards (Groups, Target, My buffs), shared blacklist and profile copy, manual thanks, per-buff sounds, buff queue, combat expiry warning, shield charges, layering switches, onboarding buttons and Diagnostics labels. Found by extracting literals passed to the translation helpers and diffing each locale; 29 internal keys (class tokens, identifiers) were excluded. Placeholders verified per string; new lines appended after each locale's guard, so other locales are unaffected.
- Not covered: in-game patch notes (never localized) and older hard-coded English that does not pass through `B:Text`, such as several Nearby window status lines and tooltips.

### Fixed
- ManualThanks.lua: `UpdateManualThanks` runs on every helper event (global `UNIT_AURA`) and every refresh. With manual thanks off it no longer allocates a queue table or cancels a timer per call. While THANK is visible it no longer re-sets position or restarts its expiry timer per event, and only rebinds override keys when the key list changes or after a clear (each rebind fires `UPDATE_BINDINGS` for every addon). The `Commit` wrapper now clears THANK keys only when committing a real action, not on empty refreshes. In combat the stored key list is forgotten so keys are rebound after combat.
- Options.lua: the Groups buff list hides its scrollbar and resets scroll when all buffs fit (more than six rows still scroll). Renamed a shadowed role-button local; no behavior change.
- Test mock gains `UnregisterStateDriver` (asserts out of combat).

### Known limits
- Party invites and join requests during combat use `C_PartyInfo.InviteUnit` / `RequestInviteFromUnit`, which are not protected on the mocked API. The owner tested beta2 in the Forever client and reported it working.
- With the option on, empty visible slots are mouse-enabled blank rows; clicking one does nothing.
- New translations are AI-assisted and not yet reviewed by native speakers; corrections welcome.

### Validation
- Full integrated mocked run: 3,258 PASS records, zero FAIL records, exit 0 (tests/release-12615-full.txt, run on the final files including translations; the runner's own FINAL_TOTAL line excludes later-imported modules). Includes 23 new checks in tests/test_cleanups_12615.py; mutation-checked by reverting each fix (manual thanks idle work, scrollbar, blank combat slots). The mock asserts no protected show, hide, move, resize or attribute write happens in combat.
- The first full run exposed a stale 1.26.4 regression fixture that also fails on unmodified 1.26.14: it removed the reagent but the mock client still reported the group spell usable. Updated it like the two fixtures 1.26.14 changed, so the mock client refuses the cast. No addon code change for this.
- All 50 TOC Lua modules compile under Lua 5.1.
- Locale files: all four compile and return the new strings for their locale; every translation keeps its %s/%d placeholders.
- GitHub issue review before publication (API): no open issues or pull requests; #1 to #6 are closed, the latest updated 2026-11-19. No reports in scope for this release. Live-client testing is limited to the owner reporting beta2 working.

# BuffTap 1.26.14

### Forever reagent compatibility
- Engine.lua now accepts explicit live spell usability before consulting static GroupReagents costs. Historical vendor reagent requirements no longer veto spells the Forever client permits, including Reagent Economy waived casts.
- On explicit refusal, mana failures retain precedence; definite reagent shortages retain their existing reason. Unknown usability fails closed. No talent IDs, aura detection, settings, schema changes or secure-action changes. Selection thresholds, recipients, range, cooldowns and click-time revalidation remain unchanged.
- Validation: 410 focused mocked scenarios passed, zero failed, covering the base suite, blessings, Supplies and ten new legacy regressions. All 50 TOC Lua modules compile. Full aggregate suite not rerun for this bounded correction. No live-client testing claimed.
- Updated two historical reagent-failure fixtures to make the mock client explicitly refuse the cast. The food regression uses the lasting Well Fed aura, not the eating channel.
- GitHub review before development and publication: no open issues. Previously closed #4/#5 and adapted PR #6 remain outside this patch; existing contributor credits preserved.

# BuffTap 1.26.13

### Incoming thanks identity capture
- Helpers.lua passes the player UNIT_AURA added-aura payload into Solo Thanks observation. Captures a readable helpful aura's live player source, GUID and full name before scanning the aura list. This closes a reproduced mocked gap where the event knows the unit but the subsequent scan and unit enumeration do not.
- Event hints are local to this observation, never cached across events. They are used only for a matching spell plus aura instance when normal recipient resolution needs retry; live GUID/name are revalidated and a contradictory readable current aura caster GUID rejects the hint. Existing ignore, solo, pause, baseline, cooldown and delayed-dispatch identity checks remain unchanged. No new settings, automatic whispers or untargeted emotes.
- Validation: 84 focused mocked checks passed, zero failed (tests/thanks-payload-12613-focused.txt), including actual dispatcher delivery, duplicate suppression, mismatched payloads, restricted data, ignored players, combat, disabled thanks, mounting and changed identity during delay. All 50 TOC modules compile; ten in-game versions retained. Full suite not rerun for this targeted change; 1.26.12 had 3,213 passing checks. No live-client claim.
- A plausible cause, not a confirmed resolution of waggz81's report. Thanks to waggz81 for continued reports. Compared TFTB's public added-aura handling while investigating; implementation is independent and keeps BuffTap's stricter identity policy. Prepublication GitHub #6/#5/#4 remain closed, no new issue scope.

# BuffTap 1.26.12

### Mounted thanks and optional whisper backup
- Automatic and manual Solo Thanks ignore the buff-action mounted pause. An independent resting check preserves the thanks resting preference when mounted. Other pauses, identity, solo and chat checks remain in force; ordinary spell/item selection remains mounted-paused.
- Includes the preceding local experiment: matching nameplate, target, mouseover and focus events wake a known-GUID pending automatic thank within its existing ten-second limit. Temporary verified unit hint is cleared even on errors. Session diagnostics retain first/last lookup and outcome without adding player identities to reports.
- Adds ManualThanks.lua with profile-shared manualThanks (default false) and thankMessage (default Thank you for %s!). Existing saved choices remain unchanged.
- Genuine unresolved incoming buffs offer a user-triggered THANK button immediately when UnitNameFromGUID supplies a readable full Forever name. The captured GUID must resolve to the identical full name again at click. Unknown, restricted and changed identities fail closed.
- Session queue merges buff names per giver, caps at eight givers and expires after 15 seconds. Solo, combat, chat, ignored-player and Keep thanking while resting gates apply. Ready buffs take precedence. Right-click dismissal suppresses repeated offers for 15 seconds. The regular main binding targets THANK only while it occupies the reminder. A dedicated secure binding owner clears thanks overrides for combat/death/vehicle/pet-battle states but intentionally excludes mounting; normal Commit restores buff bindings.
- Manual dispatch cancels automatic pending/queued thanks for that provider; successful automatic emote requests remove the manual offer. Both routes share provider cooldowns. An API request does not prove delivery.
- Controls fit the existing Solo Thanks card. Handshake candidate Achievement_Reputation_01 needs owner visual review. Reminder follows main size, style, opacity, position and layering without glow.
- Validation: 72 focused mocked checks passed, zero failed (tests/manual-thanks-12612-focused.txt), including real unresolved-aura integration and automatic/manual duplicate prevention. No full suite or live-client claim. Full release validation: 3,213 integrated mocked Lua 5.1 checks passed, VERIFIED_FAILED 0, zero FAIL records (tests/release-12612-verified.txt). All 50 TOC modules compile and ten in-game versions remain. Initial run exposed one stale mock expectation after cached layering; tests/mock.lua now records actual SetFrameStrata calls, then the full suite was rerun clean. No live-client claim. Owner-approved stable release.

# BuffTap 1.26.12-beta1

### Event-driven Solo Thanks retry
- Independent bounded event listener observes nameplate add/remove, target, mouseover and focus changes. It retries only while a known-GUID incoming thanks record remains within its existing ten-second window and a live event unit matches that GUID. No polling, new settings, cached-name fallback or extension of eligibility/expiry gates.
- A temporary GUID-verified event-unit hint lets FindCasterUnit use the newly available nameplate before Nearby or the plate enumeration catches up. Normal recipient/name/GUID/ignore validation and dispatch cooldowns remain authoritative. Hint is cleared after observation even on failure. Idle/unrelated events do not rescan auras.
- Session diagnostics retain first/last lookup snapshots for the latest incoming incident, ever-matched state, matching-event retry count and outcome. Queued nameplate departure and pre-send identity loss remain distinguishable. No added caster names/GUIDs in report text; first observation time is not the actual server buff timestamp.
- Validation: 43 focused mocked directed-thanks, late-caster, diagnostic and event cases passed, zero failed (tests/thanks-events-12612-focused.txt). No full suite or live behavior claim. Existing ten-second discard, wrong-target prevention, disabled/group/combat gates and baseline behavior remain covered.
- GitHub start review: #6/#5/#4 closed, no new scope. Local beta only, no publication.

# BuffTap 1.26.11

### Overlay layering
- Adds shared profile preferences reminderOnTop, campOnTop and supplyOnTop (false by default); existing nearbyOnTop is preserved. GameplayStrata maps disabled to LOW and enabled to DIALOG. Main reminder, queue, manual consumables (attached or detached) and combat-expiry warnings share reminderOnTop; camp, supply and Nearby remain independent.
- Applies cached strata to existing frames after profile/visual changes and normal out-of-combat refresh. Protected frame writes are guarded in combat. First creation of the separate nonsecure combat-warning frame uses the saved layer even during combat. Settings, trays, menus and confirmations retain their intentional higher strata.
- Adds uniform Keep above other windows switches at x230/y-554 above Move/Reset in the three reminder editors, beside Detach consumables on the main editor. Preview guidance is shortened to keep the row clear. Nearby retains its Position placement, aligned to x230. Reset appearance/window defaults clears each scope's switch. Profile copies and exports include the new preferences.
- No casting, buff selection or sound-policy changes. No direct settings-file edits. Existing Nearby opt-in stays enabled; other overlays adopt LOW unless explicitly raised.
- Validation: 12 focused checks passed, zero failed (tests/overlay-layers-12611-focused.txt), covering actual creation, independent layer scopes, real UI callbacks/coordinates, copy/export/import/profile switching, combat deferral and late-created queue/nonsecure warning inheritance. All 49 TOC modules compile; ten in-game entries retained. No full suite or live Auction House rendering claim.
- Thanks to WareWolf44 for the report. Start GitHub review: #6/#5/#4 closed, no new issue scope.

# BuffTap 1.26.10

### Fixed
- ShowManaWait suppresses its passive resource-shortage icon for Warriors. Rage-blocked work retains powerBlocked so the existing UNIT_POWER_UPDATE path restores normal eligible Battle Shout actions. No polling, schema migration or settings changes. Other classes and ordinary casting/combat safeguards remain unchanged.
- Thanks to ichkruchka for reporting unwanted grey Battle Shout reminders outside fighting.
- Validation: 15 focused resource-display/event/combat checks passed, 0 failed (tests/warrior-rage-12610-focused.txt); 49 TOC modules compile and ten in-game entries load. No full suite or live client verification claimed.

# BuffTap 1.26.9

### Added
- Optional account-wide player/guild blacklist in AceDB global storage, disabled by default. Enabling merges the active profile list; disabling restores the untouched profile lists. Other profiles can be merged explicitly using Blacklist > Copy from profile > Add entries. Duplicates are skipped, malformed names rejected, and unrelated settings are not copied.
- Effective blacklist scope is used by target/Nearby selection, context menus, editing and counts. Full settings exports include the active names; private diagnostic exports exclude them. Imports merge names when account sharing is active and never change its enabled flag. Ignore/target/instance rules remain profile-specific. Profile changes and resets preserve shared data.

### Class-aware presentation and policy
- New BuffCapabilities module distinguishes targeted assignments, single/group pairs, broadcast self effects, approved pet recipients and supported roles. Groups hides inapplicable controls and reclaims their space while retaining supported unlearned spell configuration. Paladins retain their specialized blessing workflow.
- Warlock/Shaman utility layouts omit unsupported thresholds, pets and roles. Warrior/Hunter broadcast effects remain in My buffs with guidance on Groups. Rogue empty pages link to Weapons/Nearby. My buffs and Target explain class-inapplicable modes, including Hunter/Warrior Target, without removing sidebar navigation.
- Nearby reflows non-casting classes into aligned display/social columns and removes irrelevant casting pauses and favor observation. Browsing, invitations and existing request validation remain available; no automatic requests are added.
- Approved pet buffs: Mark, Thorns, Fortitude and Shadow Protection; Intellect/Spirit require readable mana power. Thorns supports Tanks; Fear Ward supports Tanks/Healers. Unsupported saved roles remain stored but evaluate as class mode. Broadcast effects are player-only and ignore recipient assignments.
- Fresh utility-only group setups start off. Existing explicit choices win; the old unconditional group-enable migration no longer overrides them. Utility timing does not inherit hidden ready-check top-ups. Hidden preferences remain saved and exportable.

### Fixed
- Use Solo settings remains available in Party/Raid outside combat, with immediate status refresh after edits. Paladin target-blessing planning works while Target/Nearby are off.
- Weapon reminder eligibility checks public client item minimum level, usability and exact effect metadata, including lower eligible carried ranks. Unusable stock and unknown requirements remain quiet while bounded item metadata loading completes. Saved choices are preserved; no guessed Rogue level threshold or defaults reset.
- Ordinary quick-target validation rechecks current friendly-target policy at click time, disarming newly blocked recipients. Party/raid action scope is unchanged.
- Consistent information-card placement, active accent headings and thin header dividers; aligned Nearby controls; separate Blacklist entry and sharing cards with equal-width action columns and preserved footer margin.

### Compatibility and validation
- Forever only. Existing class/profile lists and settings are preserved. Account blacklist storage is additive and opt-in; no direct WTF or SavedVariables edits.
- Final behavior run: **3,158 mocked Lua 5.1 checks passed, 0 failed** (tests/release-1269-beta4-final.txt). Subsequent layout-only change: one focused UI callback/geometry check and two edited-file syntax checks passed; no full suite repeated. Stable identity/package checks compile all 49 TOC modules and retain ten in-game entries.
- Owner reviewed the local beta. Automated results do not establish live API behavior on every class. Unknown item requirements remain silent until verified. New text falls back to English where translations are unavailable.
- Pre-publication GitHub review: PR #6 remains open; recent issues #5/#4/#3 are closed. No new issue expanded this release. tinect's PR #6 contribution was adapted and co-authored in 1.26.8; credit is retained.

# BuffTap 1.26.8

### Optional queue and combat estimates
- Adapts tinect's PR #6 with existing selection, identity and protected-action safeguards. buffQueue and combatExpiry are shared profile preferences, both off by default. Existing settings and positions are preserved.
- BuffQueue shows up to four centered clickable canonical buff families from bounded selection passes. Group spells and Greater Blessings stay on the main icon; bindings remain there. A trailing + denotes a lower-bound count, excluding the main recipient. PreClick revalidates live identity, payload, eligibility, cooldown, range and missing-buff state before helper tracking, preserving SmartShift and quiet sequences. Secure state drivers disarm restricted actions. Every cast requires hardware input.
- CombatExpiry records enabled own buffs out of combat and schedules nonsecure warnings about ten seconds before predicted expiry. No combat aura reads or secure action writes. Death/loading clears plans; only confirmed true self-only casts renew estimates. Dispels and another player's refresh cannot be inferred. Explicit sound context preserves Personal mute/custom choices and category, pause and rate gates.

### Nearby and Paladin corrections
- Optional nearbyProviderSort, false by default, lives under Helpers > Buff requests > Prioritize providers. It uses existing RequestableBuffs and blocked-row rules without new level/learned-spell validation. Providers can appear in buffs-only view after existing action, cleanse, favor and social priorities. Mouse freezes remain. Cast selection and binding recipients are unchanged; no automatic requests. Existing-buff and click-time checks remain authoritative. Potential provider status does not prove a spell is learned.
- Removes obsolete short flags from Kings, Might and Wisdom; updates five locale tooltips. Other short-buff handling is unchanged. Paladin priorities skip nil Resolve results for unlearned blessings before Missing; spells remain configurable.

### Solo Thanks recovery and evidence
- Known incoming caster identities get up to ten seconds for live-unit resolution; unknown identities retain the shorter window. Retries remain bounded with no idle polling. Queued providers can rebind only to the same GUID and original full name. Initial baselines discard pending candidates; final identity checks, pauses and cooldowns remain.
- ThanksDiagnostics adds bounded session-only recent stages to Debug, Diagnostics and Full check-up: effective settings, context/activity observations, status/lookup ages, pending retries, lookup outcomes and actual emote API attempts. Activity observations add no gates. New trace contains no raw names/GUIDs; profile labels use existing redaction. Nothing is persisted or transmitted.
- waggz81's exact live failure remains unreproduced and unconfirmed fixed. A caster never exposed as a live unit still cannot safely receive a directed thank.

### Presentation and compatibility
- Main/manual/queue/estimate frames use MEDIUM strata. Secondary icons and consumable preview reuse Classic/Modern style without glows; attached consumables sit below the queue.
- Helpers uses even eight-unit card gaps, aligned controls and footer clearance for class-dependent layouts. Provider sorting occupies the unused ninth request-grid slot. All ten in-game entries use friendlier wording while preserving scope and credits.
- German translations are expanded, not complete. Existing sound schemas and saved choices remain compatible. No direct WTF/SavedVariables edits or destructive migration.

### Validation and credit
- Final integrated mocked Lua 5.1 behavior run: **2,961 passed, zero FAIL records**, terminal FINAL_TOTAL verified in tests/release-1268-beta4-complete.txt. All 48 TOC Lua files compiled independently. Subsequent changes were presentation/wording only; final beta8 focused run passed **98 checks**, including Druid, Warlock, Hunter and Paladin in English/German (tests/helpers-spacing-1268-beta8-focused.txt). Owner reviewed the local beta and approved publication. Not exhaustive live Forever API or all-class rendering verification.
- Thanks to [tinect](https://github.com/tinect) and [PR #6](https://github.com/Hitshade/BuffTap/pull/6) for the queue, combat estimate, layering, translations, provider proposal and Paladin correction; to waggz81 for the Solo Thanks report. Integration commit 98a4234 retains linked Co-authored-by attribution. No access granted or wholesale merge of the newer PR.
- Pre-release issue review found only PR #6 open, no new issue requiring closure. Stable promotion changes identity and notes only.
# BuffTap 1.26.7

### Scoped sound selection
- Adds versioned character/class buffAlerts preferences for personal, party and raid scopes, keyed by canonical buff family. Records hold enabled and optional validated sound keys. Missing values inherit enabled/default behavior; single/group spell versions share their family. Same-class copy and export/import preserve selections and sanitize invalid records. Unlearned class-applicable spells remain configurable.
- Personal controls affect ordinary personal/pet maintenance even while grouped. Party/Raid controls apply to external roster actions and group casts. QuickTarget, Nearby, Cleanse, readiness and consumables do not inherit personal mutes. Existing category, pause, rate and smooth-queue gates run before scoped playback; SmartShift remains explicitly silent. Selection, priorities, secure payloads and hardware-input requirements are unchanged.
- BuffSoundOptions provides an explicitly scoped searchable editor, default inheritance, separate Preview actions and immediate persistence. Left-click toggles without clearing overrides; right-click edits. Preview neither saves a selection nor arms an action. Unavailable SharedMedia choices remain saved/visible with existing fallback behavior. Tooltips explain scope, current sound and muting.

### Category permissions and presentation
- Existing sound, campSound and suppliesSound permissions retain state as independent category controls. New cleanseSoundEnabled inherits the old sound permission once; socialSoundEnabled defaults true to preserve separately opt-in social behavior. Fresh setup's sound choice sets all five permissions; returning setup review preserves individual choices. No direct WTF or SavedVariables file edits.
- State-aware accent speakers replace group switches at the selected card's top right. Paladin Buff sounds aligns with Casting. The default-sounds card places compact category controls beside Preview and explains inheritance in place of the former master switch.
- Selector lists reset stale searches, open around the current selection and use exact sound keys. OptionsStyle scrolling uses 20-unit eased steps, cancels on hide or scrollbar drag, and is immediate under Reduce animation. No idle polling is added.

### Audio assets
- Adds ten owner-created 44.1 kHz stereo Ogg alerts, each 0.98 seconds. Gain-only normalization preserves the recordings' content and stereo, followed by Vorbis encoding. Following owner feedback, target loudness is -20.82 LUFS, 1 dB above the initial matching target; decoded additions remain within 0.1 dB with peaks below -7.7 dBFS. The eight previously shipped assets and all owner originals are byte-identical.
- research/owner-sounds-1267.json records hashes, gains and measurements; tools/import_owner_sounds.py reproduces the conversion. Five rejected internal-beta keys map to corresponding new choices, including scoped overrides. Their unregistered prototype audio files are excluded from the release archive, retained on disk without deletion.

### Automatic Abolish selection
- CleanseSpellFor now chooses the first learned spell from the existing Abolish-first lists for Druid Poison and Priest Disease. Cure/Abolish Poison each cost 16% base mana; Disease counterparts each cost 15% in published client-derived 1.60.1.70888 spellbook extracts. Preserved Spell/SpellEffect records confirm immediate dispel plus periodic removal. Direct SpellPower CSV retrieval returned HTTP 403; it is not claimed as evidence. Sources and records: research/abolish-cost-1267.json.
- The conditional stacks/duration preference could choose Cure despite equal cost. Learned Abolish now applies to all otherwise eligible effects; Cure remains the pre-learning fallback. Active-Abolish suppression, Never cleanse, duration eligibility, identity, range, PvP and PreClick safeguards remain. Legacy cleansePreferAbolish is retained but ignored; class-specific guidance replaces the control. Thanks to jimbo1111 for identifying this unnecessary distinction.

### Validation and release scope
- Final committed beta5 integrated mocked Lua 5.1 suite: **2,881 checks passed, zero recorded failures**; FINAL_TOTAL and absence of FAIL records verified. Focused editor/scrolling/scoped-sound run: **98 passed, 0 failed**. Logs: tests/release-1267-beta5-full.txt and tests/sound-editor-1267-beta5-focused.txt. Nine focused modules and eight affected Lua files compiled independently. Asset hashes, stereo/rate/duration, loudness and headroom were checked.
- Owner authorized publication after beta iteration. Stable promotion changes version identity and these audience-specific notes only. Automated mock UI checks are not exhaustive live Forever rendering, listening or all-class verification. GitHub open/recent issue review found no new open reports; closed issues #4/#5 require no release action. Combat aura restrictions and protected-action rules remain unchanged.

# BuffTap 1.26.6

### Settings polish
- Presentation only: reduce Consumables toolbar spacing by 40 UI units; widen Nearby font and size selectors without changing class-dependent panels; distinguish stored custom hex from active accent; clarify manual selection, disabled weapons and Camping pause status; standardize movement labels. No saved-setting or secure-action changes. GitHub review: no open issues; closed #4/#5 remain outside this visual scope. Beta 2 passed 40 focused pause/layout cases and syntax checks; the owner authorized stable publication after local testing.

### Pause consistency
- Camping's normal eligibility now observes ReminderPauseReason, including temporary/resting/stealth/edit states. Entering editing hides the live reminder before showing the mover; temporary pause/cancel/expiry updates it independently. Its own event frame now observes resting and stealth updates, without relying on group/Target/Nearby toggles. Existing snooze, instance, mount, death and combat protections remain.
- Automatic camp alerts use the non-preview path. PlayAlert chooses campSound separately from main sound permission while retaining automatic pause checks and shared pacing. Explicit sound/visual previews retain deliberate exceptions; a visual preview does not emit an automatic alert. Resuming an already-alerted missing effect does not replay the same alert; a newly missing effect can alert normally.
- Manual consumable rendering now checks global and category/scope pauses before projection/inventory work. Buttons, caption and holder are hidden/disarmed, and visible entries cleared. Resume reconstructs fresh payloads. Click-boundary validation and secure combat drivers remain unchanged. Grey missing-stock information remains outside pauses.

### Placement, reset and wording
- Shared starter geometry reserves space for the attached caption and two Manual rows. Normal UIs keep the vertical column; short UI spaces put Supplies beneath Nearby instead. Saved/copied positions are never migrated. Explicit reset uses the same shared provider for main/Camping/Supplies, with module-local coordinates only and conservative geometry-unavailable fallbacks.
- Main and both Camping reset paths use the shared helper. Supplies normalization uses the shared default only when coordinates require repair. Enabled features and consumable modes are preserved. The hidden legacy Center action remains a center operation, separate from a default reset.
- Warrior/Rogue player-facing resource status now agrees with the power-wait icon instead of calling the shortage mana. Internal reason keys remain compatible.

### Evidence and scope
- Forty focused corrected-behavior scenarios passed, plus Lua 5.1 compilation of seven changed behavior modules. They include actual reset buttons and event handlers, pause/expiry/combat transitions, sound permission/rate/preview distinctions, stale-click disarming and UI-space layout checks. The integrated full mocked Lua 5.1 run completed with **2,791 passed, 0 recorded failures**; FINAL_TOTAL and the absence of FAIL records were checked. Focused and full logs accompany the committed scenarios. Historical 1.26.5 audit probes remain evidence of the old behavior and are not part of the release suite.
- Owner authorized stable publication on 2026-11-18 after reporting the beta stable and requesting the final visual polish. Stable promotion changes release identity and notes only; beta validation is retained. No catalog/rank, cast-selection, profile migration or SavedVariables/WTF file changes. Automated validation uses the mocked API; the owner reported the beta stable. No exhaustive all-class or all-resolution live verification is claimed.

# BuffTap 1.26.5

### Onboarding and preferences
- One welcome decision and one optional compact selection view replace the required recommendations/review/features sequence. Explicit staged application validates class-applicable booleans, preserves sound selections and unrelated settings, rolls back the character facade and shared-profile table on apply failure, and finishes only on success. Profile copy closes directly on success; errors leave it open. Back is nonmutating; explicit X/ESC finish without applying. Loading-screen hides do not finish.
- Fresh quick start enables Nearby, reminder sound only, the resting pause, stronger-effect protection and class-capable Cleanse/normal Resurrection. Cleanse-first is enabled with both fresh recommendations. Existing unconfigured Thorns/Paladin plan closures are reused, with extra protection for configured Paladin role plans. Fear Ward, guessed Shaman weapon choices, SmartShift, class readiness, consumables and social automation are not newly enabled. Existing enabled preferences survive. Manual review reflects current values and applies explicit selections; onboarding version remains 1, with completed/returning eligibility preventing replay.
- Friendly names-only is a separate out-of-combat action, requiring readable visibility and presentation CVars. It establishes presentation before visibility, verifies both by read-back and attempts restoration on failure. No login changes, enemy CVar writes or new scan loop. Unsupported/unknown support gets manual guidance. Public return values do not establish live rendering support on Forever.
- Fresh characters with no saved positions get a one-time upper-right icon column plus adjacent Nearby, calculated in scaled UIParent space with a bounded group layout. Saved/copied coordinates and later screen changes never trigger repositioning. Edit Mode exposes disabled Camping, Supplies and Nearby without changing feature permissions. Attached consumables retain their shared anchor.

### Click and display fixes
- Nearby rank-upgrade detection now recognizes an actual Nearby action at the main button's fresh Missing check after the scanning flag has cleared. Fresh identity, current coverage, toggle, eligibility, range and secure macro checks remain. Equal/higher/unknown effects still revoke obsolete payloads.
- Passive mana/power waiting labels honor showBuffName/showTargetName, preserving the grey display and tooltip without adding actions or sounds. Existing Helpers resting pause already suppresses these states; it is not silently enabled for returning users. Thanks to sevaniuz for reporting the cluttered power-wait text.
- Automatic non-social sounds now stay silent when an enabled resting pause cannot obtain an explicitly false resting state. Confirmed-city self-buff sound could not be reproduced against the mocked API; this is a bounded unreadable-state safeguard, not proof of the live report's cause. A session-only last-sound record and resting/pause diagnostics distinguish actual reminders, previews and social alerts without names or persistent logging.

### Validation and limits
- Initial focused onboarding/Nearby/profile/class/nameplate checks: 77 passed. Expanded focused click/resting/edit/placement checks: 134 passed, 0 failed, plus Lua 5.1 compilation of the five touched behavior modules. No live Forever UI, clipboard, friendly-names rendering or reported city sound reproduction is claimed. The integrated full mocked Lua 5.1 run subsequently completed with **2,751 passed, 0 recorded failures**; FINAL_TOTAL and the absence of FAIL records were checked. Both focused and full logs are committed. Initial test-only encoding/escaped-newline issues were corrected before these final runs.
- Owner authorized stable publication on 2026-11-18. Runtime behavior is unchanged from the tested beta; final edits are release identity and notes. Existing runtime defaults/coordinates are preserved except the explicitly described fresh setup and fresh unpositioned layout. No WTF/SavedVariables file operation, cast automation or combat-rule change.

# BuffTap 1.26.4

### Rank selection and optional maintenance
- Ordinary ranked Mark, Thorns, Intellect, Dampen/Amplify Magic, Fortitude, Divine Spirit, Shadow Protection, Might and Wisdom use `max(1, RankLevel[id]-10)` for external recipients, independently of learning API metadata. The 53 catalog ranks retain Forever-derived levels. Individual rank ownership, unknown-level rejection and exact-rank secure casting remain required. Group/Greater versions and unusual spells retain their prior policy.
- Opt-in Nearby **Offer higher rank buffs** compares complete, readable coverage with the selected known recipient-compatible rank. Only identified lower ranks in the same ordinary family can justify an upgrade; unknown, group-equivalent and equal/higher coverage cannot. Toggle state participates in need caching; fresh click validation revokes obsolete upgrades. Rank ordering does not establish relative strength after every talent bonus; existing stronger-effect refusals/backoff remain applicable.
- Optional Lightning Shield/Water Shield refresh thresholds use public positive integer applications at one/two remaining charges. Missing, zero or restricted counts retain timing behavior. Settings are class-specific and support Solo/Party/Raid inheritance, same-class transfer and reload persistence. No combat prediction or new polling.

### Safety and class behavior
- Nearby rows now inherit the native secure state-handler template as well as the action template; failed state registration cannot arm a row. Existing combat clearing, exact targeting and cooldown feedback remain.
- Group affected-recipient preflight honors explicit self exclusions and verifies usable effect information outside the missing bucket. Unknown affected coverage falls back to singles, while readable covered members, known-positive partial coverage and other raid subgroups retain their intended behavior.
- Verified Demonic Pact ownership allows the already-selected different demon while sacrifice is active. The sacrificed family remains suppressed, including shared Succubus/Incubus identity; unknown ownership keeps protection. Shards, cooldowns, resources and explicit-input checks remain intact.

### Diagnostics, setup and appearance
- Read-only self-buff inspection uses the actual class/consumable recognition sets and is included in Full check-up. It reports public IDs, ranks, source unit tokens, counts and timing without caster-name/GUID lookup, persistent history or casting permissions. Incomplete data is labeled; combat cannot create a current snapshot from cached data.
- Main and captured Diagnostics text remain native selectable/copyable editors without inset/focus-box styling. Select all replaces Print to chat on the page; native Ctrl+C copies selected text. Focused main text survives redraws, explicit Refresh recaptures, and name hiding applies without recursive action refresh.
- Fresh setup presents class-applicable Cleanse, normal Resurrection, cleanse-first ordering and Druid/Shaman SmartShift recommendations on its first review page, independently of learning/level. Each may be declined. Existing profiles require opt-in/review, and completed onboarding is not replayed. Class-specific Supplies guidance opens existing manual tracking without auto-selecting items or enabling warnings.
- Nearby switches use distinct compact positions, collapse the unavailable upgrade row for other classes, and keep Mana reserve at the bottom. Diagnostics actions no longer overlap. Existing settings, priorities, positions and secure-action rules are preserved; new optional controls default off outside accepted setup recommendations. No saved-variable migration or deletion.

### Verification and known limits
- Last strict full mocked Lua 5.1 run: **2,676 passed, 0 failed** on beta4, including 98 audit/fix cases, 134 rank-policy cases, 86 maintenance-feature cases and 37 layout/copy/setup cases added during this release cycle. Tests and run logs are committed. The final beta5/beta6 changes were visual-only; the owner explicitly requested no test rerun, and no fresh final-version test result is claimed.
- Owner reported rank-2 Mark landing on a level-1 recipient and reviewed the displayed beta UI. No agent-operated live WoW, shield-count API, complete class-boundary matrix, Pact lifecycle or system-clipboard validation is claimed. Unknown data remains conservative. Archive/source delivery hashes are checked independently of regression tests.
- Owner authorized publication of the final beta6 behavior as 1.26.4. GitHub issue review found no open issues; closed #4/#5 remain previously resolved, with no new issue changes or replies in this release.

# BuffTap 1.26.4-beta6

### Class-aware visual spacing
- Collapse the hidden Nearby upgrade row for classes outside Druid/Mage/Priest/Paladin by shifting the remaining four left-column controls up one row. Supported classes keep the existing positions; Mana reserve and right-column controls do not move. No setting or action logic changes.
- Visual-only follow-up. No tests rerun at owner request; beta4's 2,676-pass result remains historical. In-game visual beta notes are folded into the latest entry.

# BuffTap 1.26.4-beta5

### Visual-only follow-up
- Move Return the favor from row 224 to row 196, directly below the other right-column list switches. Mana reserve remains at its beta4 coordinates.
- Mark both Diagnostics edit boxes as plain report text. The shared styling pass preserves their font/text colour but skips the inset surface and focus-border decoration. Native selection, Ctrl+C, focus handling, report capture and all addon behavior are unchanged.
- In-game beta4 notes are folded into the beta5 entry, retaining exactly ten versions. No regression tests were run, at the owner's explicit request. The last full run was beta4's 2,676 passes; that is not a new beta5 validation claim. Packaging hashes verify delivery integrity only.

# BuffTap 1.26.4-beta4

### Options layout and copyable diagnostics
- Correct the screenshot-confirmed Nearby collision: the upgrade control no longer shares the social-marker coordinates. Use six compact rows in the existing Player list card, with Return the favor above the bottom Mana reserve control. Other preferences and visibility rules are retained.
- Replace the Diagnostics live FontString with a multiline native EditBox, preserving the bounded scroll viewport and using a hidden FontString for height measurement. Mouse selection and native Ctrl+C are available; Select all focuses/highlights whichever live/captured report is visible. Local typing restores the snapshot rather than editing diagnostics. Focused text is not overwritten by background option redraws; explicit Refresh clears focus and recaptures. The live report path applies existing name redaction without recursively refreshing action selection.
- Remove the Print to chat page button; existing status slash commands are unchanged. Pack Refresh, Select all, Reset metrics, Inspect buffs, Unknown items and Rescan bags into separate bounded action slots, fixing the Inspect/Unknown overlap. The inspector remains included in Full check-up. No clipboard API, game automation or insecure action path was added; copying uses the native editor's keyboard handling.

### Class setup recommendations
- Offer Cleanse for the existing supported cleanse classes and normal Resurrection for Druid, Priest, Paladin and Shaman independently of learned spells or player level. Offer cleanse-first ordering when both are class-applicable, plus SmartShift for Druid/Shaman. These recommendations are checked when reviewed in fresh-character setup; each can be declined and applies only with the selected recommendations. Existing characters see opt-in choices, with review confirmation retained. The explicit recommended-class-setup shortcut includes them in its review.
- `CanConfigureRevive` shares the normal resurrection class catalog without treating an unlearned spell as an unsupported class. Runtime learned/resource/identity/combat gates, old baseline defaults, completed onboarding, all stored choices and secure casting rules are unchanged. No forced onboarding replay or migration.
- Class recommendations precede general appearance/convenience choices, so the fresh player's cleanse/resurrection/ordering/SmartShift choices are visible and applicable on the first review page.
- Validation: strict full mocked Lua 5.1 suite **2,676 passed, 0 failed**, including 37 new layout/copy/setup cases. The new cases verify Nearby coordinate separation and non-overlapping Diagnostics actions in five locales; native EditBox focus/highlight routing for visible main/captured text; selection preservation, editing rejection, refresh, privacy and no-refresh capture; inspector retention in Full check-up; all nine classes with unlearned abilities; first-page application, declining defaults and existing-character review confirmation. The existing long-diagnostics test now measures the hidden sizing FontString. Log: `tests/layout-setup-beta4-release.txt`. No actual WoW rendering or system-clipboard operation was performed by the agent.

# BuffTap 1.26.4-beta3

### Optional maintenance controls
- Add `buffCharges` for Lightning Shield and Water Shield, default off, with explicit 0/1/2 values and Solo/Party/Raid inheritance. Preserve only public nonnegative integer aura applications; zero, missing and restricted values cannot imply depleted charges. A verified positive low count can request a self refresh alongside normal timing. Only the active shield's own spell identity is eligible, so an alternative shield does not trigger replacement. Existing cooldown, resource, aura-confirmation, combat and click-time guards remain authoritative. Current Forever tooltips independently confirm three charges for both shields. No combat prediction, new polling or Inner Fire/poison charge engine.
- Add shared opt-in `nearbyRankUpgrades` and the Nearby control **Offer higher rank buffs**. Within the existing Nearby need scan only, compare a complete readable matching effect against the highest known recipient-compatible rank in the ordinary rank-policy allowlist. Every matching covered effect must be an identified lower rank in that exact family. Same/higher ranks, unknown identities, missing metadata, restricted timing, incomplete scans and group equivalents cannot justify an upgrade. Existing eligibility, policy, priorities, exact-rank macros and click-time reselection apply. Cache identity includes the toggle; temporary scan scope clears on errors. Rank comparison does not prove relative potency after talent bonuses; the game's stronger-effect refusal and existing backoff still apply.

### Diagnostics and onboarding
- Extract the existing class recognition sets into `BuffCoverage`, preserving the `Missing` path, and expose the existing consumable recognition sets for inspection. `BuffInspectorLines` performs one explicit fresh self-aura snapshot, reports readable spell identity/subtext, source unit token, count, remaining time and actual recognition matches. It never changes settings, casts or bindings, and does not refresh action selection. Unknown helpful effects remain informational. Combat returns an unavailable explanation without reusing a stale snapshot. No caster GUID/name lookup or persistent aura history. Partial data is labeled; ranks and counts are never invented.
- Add **Inspect buffs** to the existing Diagnostics capture pane and include the snapshot in Full check-up. Class-appropriate Supplies guidance and a **Set up supplies** shortcut appear on the final onboarding page. Hunters choose their actual ammo; Warlocks can add Soul Shards; reagent classes see group-buff supply guidance. The shortcut completes onboarding and opens existing Supplies controls without enabling warnings or choosing items. The final guide scrolls within its pane; existing returning users are not forced through setup again.
- Compatibility: old settings retain time-only shield refresh and no buff-grade behavior. New fields survive same-class profiles, settings transfer and context preferences; shield class settings are not imported across classes. No existing choices, reminder positions or secure-action rules are migrated.
- Validation: strict mocked Lua 5.1 full runner **2,634 passed, 0 failed**, including 81 new feature cases. After the final class-only visibility refinement, all **86 focused feature cases passed**, including five additional inapplicable-class controls. Final focused execution uses the same harness/fixtures with their unrelated top-level scenario runs omitted; the normal release runner imports the complete module. Logs: `tests/shield-inspector-beta3-release.txt` and `tests/shield-inspector-beta3-final-focused.txt`. Coverage includes indexed/batch count extraction, invalid/secret fields, real UNIT_AURA and PreClick paths, cooldown/combat restrictions, context inheritance, cross-class transfer, fresh-Lua reload, inspection privacy/read-only behavior, actual coverage sets, copyable/full reports, onboarding navigation, rank-upgrade boundaries/cache/revalidation and error-scope cleanup. No live shield/API or upgrade validation claimed. Owner reported Mark rank 2 on a level-1 recipient during beta2 testing; that is one case, not comprehensive rank verification.

# BuffTap 1.26.4-beta2

### Recipient rank eligibility
- `Engine.lua`: separate ordinary ranked recipient requirements from caster learning metadata. The explicit allowlist is Mark of the Wild, Thorns, Arcane Intellect, Dampen Magic, Amplify Magic, Power Word: Fortitude, Divine Spirit, Shadow Protection, Blessing of Might and Blessing of Wisdom. For a catalogued rank in its own family, apply `max(1, RankLevel[id] - 10)` using the existing Forever 70888 client-derived rank record. This replaces the learning-level comparison for those families and preserves Mark's established allowance.
- No new inference of learned ranks. Unrecognized/remapped IDs or missing catalog levels retain the learning-level fallback without an allowance. Self still uses its highest known rank. Restricted, absent and invalid external levels remain ineligible. Candidate ordering, localized exact-rank macros, identity checks and cache invalidation stay in place.
- Group/Greater versions, Kings, Fear Ward, utility spells, shouts and auras retain their existing recipient policy. No saved-variable migration, configuration gating, layout, priority, assignment, event or secure-action redesign. The four beta1 corrections are retained.
- The Classic formula and an independent Forever implementation justify a focused beta, not a claim of comprehensive Forever server verification. CheaperBuffs explicitly requests retesting on the current build; its historical spell table was compared, not copied into runtime. The linked Blizzard-hosted discussion is player discussion, not an official server specification. Representative live boundary casts remain a release gate.
- Validation: strict mocked Lua 5.1 release suite **2,553 passed, 0 failed**, including 134 new recipient-rank cases. All 53 affected fixture levels match the preserved Forever SpellLevels export. Tests cover every exact/below boundary, unknown/remapped/missing data, adjusted learning metadata, ownership, cache/event behavior, 14 excluded families, exact-rank Nearby macros and click-time rejection. An existing Priest ordering fixture now uses a genuinely eligible recipient and Divine Spirit's real learning level. Log: `tests/recipient-ranks-beta2-release.txt`. No live casts claimed.

# BuffTap 1.26.4-beta1

### Corrected audit findings
- `Nearby.lua`: row buttons now inherit `SecureHandlerStateTemplate` alongside `SecureActionButtonTemplate`, connecting the registered combat state to the existing clearing snippet. The earlier tests executed the snippet directly and missed its absent callback wiring. Rows whose state-driver registration errors or explicitly fails remain disarmed, including PreClick. Parent visibility, row layout, ordinary main-button safeguards, macros and GCD/error handling are preserved.
- `Engine.lua`: the affected-recipient group preflight now uses existing recipient policy, including `SelfRecipientAllowed`, so a broadcast cannot bypass `buffSelf=false`. Checks apply to the actual existing subgroup/class bucket; a cast in another raid subgroup remains permitted when the player is outside that affected set.
- Covered recipients outside the missing bucket must also have verifiable applicable buff information. Unavailable/incomplete absence evidence causes single-target fallback. Known-positive equivalent coverage survives an unrelated restricted aura. Known corpses do not require helpful-aura scans. Existing scans/errors are reused within selection, and click-time `RevalidateGroupAction` reuses this selection path. Rank counts, thresholds, assignments and reagent checks are retained; captured diagnostics explain the new blocker.
- `Readiness.lua`: verified Forever Demonic Pact 425464 permits the already-selected different demon while a sacrifice aura is present. Ownership requires a public positive from `C_SpellBook.IsSpellKnown` or `IsPlayerSpell`. Unknown/unlearned ownership retains the existing conservative guard. Sacrifice-to-summon family mappings preserve Imp, Voidwalker, Felhunter and the shared Succubus/Incubus family. Removing Pact or changing the selected family is rechecked at explicit input. Existing shard, movement, identity, cooldown and pet-lifecycle checks remain authoritative. No maintained sacrifice spell, automatic demon preference change or new control.
- Current primary evidence: Forever Pact tooltip and build 70938 Spell records; native state-handler wiring checked against Forever UI mirror commit 3d8abb1da73acd38e412e24fb3f99454a6392346. The separate 425473 wrapper is not used as a capability signal.

### Compatibility and validation
- UI layout, appearance, Solo/Party/Raid inheritance, existing preference order, Manual consumables and all saved-variable formats are preserved. No new event subscription or recurring polling, automatic cast, target or item use.
- Final mocked Lua 5.1 release suite: **2,419 passed, 0 failed**. All 65 audit probes pass, including the five failing acceptance cases from unchanged 1.26.3. Another 33 checks cover native state delivery and ready-state behavior, registration failure, Party/Raid self exclusion, another raid subgroup, healthy/partially readable coverage, corpses, click-time changes, Greater Blessings, all supported sacrifice/demon pairings, Pact ownership/removal and retained shard requirements. New module is imported by the release runner.
- No live Forever validation claimed. Native combat delivery and passive-talent ownership need owner testing; unknown Pact information continues to suppress potentially destructive resummons.

# BuffTap 1.26.3

### Nearby confirmations and timing

- Replace the rectangular native cooldown presentation with a horizontal, right-anchored StatusBar shade that reveals the successful Nearby confirmation left to right. Raise black shade opacity from 0.18 to 0.22. The visual uses the absolute cooldown deadline, so row redraws do not restart it. Its brief visual-only OnUpdate stops at expiry or hiding; no action selection or secure attributes are written by the animation.
- Remove the 0.6-second minimum confirmation tail, invented 1.5-second fallback, two-second pending-input lock and 20/30ms expiry padding. Unknown timing grants no fabricated cooldown; pending deduplication is limited to the same input frame. Each later physical press reads live cooldown state. Future public timing blocks Nearby target/restore macros even when `isActive=false`, avoiding accidental queuing across restored targets. Independent real spell cooldowns still apply. No settings migration.
- Nearby result errors now require the exact player spell failure and unchanged recipient identity; a global UI error alone cannot mark the row failed. Failure callbacks are bound to the original result, canceled on a new attempt or success, and a matching success can replace a provisional failure. Real failures retain their reasons and immediate explicit retry. This reproduces misleading error correlation and contradictory cooldown-flag paths, not the owner's exact live range incident.
- Validation: the final beta2 full suite passed **2,321 mocked Lua 5.1 scenarios, 0 failed**, including nine new sweep/timing/error-correlation cases. The mock supplies actual cooldown evidence on successful Nearby casts instead of relying on the removed production fallback. Coverage checks absolute progress, redraws, hide/expiry cleanup, a one-second GCD confirmed near its end, absent timing, ready input without a fixed lock, contradictory cooldown flags and both error-event orders. The owner confirmed the initial visible effect and authorized publication; the exact live range incident remains unconfirmed.

### Class spells and consumables
- `Cleanse.lua`: added all five normal Druid Revive ranks (437138, 1237948–1237951), independent of the optional Rebirth setting. Selection prefers the highest known normal rank. The omission was confirmed against preserved Forever class/rank/effect tables; other normal resurrection classes have complete ranks in those inputs.
- Out-of-range corpse candidates now survive ordinary selection and join the existing conditional range heartbeat. The heartbeat validates resurrection recipients with corpse eligibility rather than the living-buff filter, including while a self buff is displayed. No new permanent poll, weakened identity check or combat action.
- `SmartShift.lua`: validated cleanse input can capture the current form for self, group and Nearby recipients. Exact player spell success and confirmed form exit are still required; failure grants no return. Ordinary foreign-recipient buffs remain excluded. Every return requires another hardware action.
- `Nearby.lua` and main PreClick block repeat target/restore payloads during a real active cooldown or duplicate input in the same frame. Successful confirmations use the horizontal sweep above. A bounded expiry timer refreshes readiness; it never casts. Real failures remain visible and immediately retryable. The guard also works with result display disabled.
- `ConsumableData.lua`: append 15 foods to preserve existing Auto order. Add exact food-use and Well Fed mappings, including legacy Stamina/Spirit, seasonal, skill and regional food. Exclude stale Lightning in a Bottle data after a fresh Forever tooltip shows no Well Fed. Preserve region restrictions in descriptions and do not invent an XP bonus for legacy foods. Thanks to **shaunpearsondev**, GitHub #5, for reporting Goblin Deviled Clams.
- No saved-variable migration or preference reset. Class-applicable options remain configurable before learning. Existing secure-action and combat restrictions remain in force.
- `Catalog.lua` and generator specification: add Druid Track Humanoids and Warlock Sense Demons to ahead-of-learning tracking choices. Dynamic runtime discovery already supported the learned spells, but the fallback list omitted them. Preserve default-off behavior and the existing Druid Cat Form guard. Supplemental facts were rechecked against refreshed 70888 tables matching the generated manifest's source hashes.

### Audit and validation
- Repeatable tools review 3,037 class-mask spell records across nine classes in refreshed build 70888 tables, producing 268 maintenance/resurrection/dispel candidates, and 605 consumable candidates against the 207-item visible whitelist. All 207 use-spell mappings match fresh Forever tooltips. There were 378 successful tooltip fetches and 22 failed candidate requests; none of the shipped whitelist requests failed. Candidate records are not proof of current trainability or acquisition. Reports distinguish triggered effects, retired families, separate helpers, non-maintenance abilities and unresolved legacy records.
- The full final beta suite above includes all 62 class/consumable review scenarios. Final 1.26.3 identity passed **367 focused scenarios, 0 failed**. All 15 Mage item/use/enchant/weapon mappings also match reviewed evidence. Release runtime matches the tested beta2 except version identity. No comprehensive live-client validation is claimed. See the development audit reports for evidence limits and deferred candidates.

# BuffTap 1.26.2

### Fixed
- Fixed a sound-notification edge case introduced by 1.26.1's smooth-buffing changes. Reproduced extra sounds when ordinary class-buff selection changes and when the 0.75s self-buff aura grace temporarily clears the action before it returns. Existing sound eligibility treated these as new reminders whenever `soundInterval` allowed.
- Validated ordinary buff input starts/renews a four-second in-memory quiet window. `Commit` suppresses ordinary class-buff reminder sounds during that active sequence, including nil-action gaps. No input means original alert behavior; inactivity expiry and combat/zone boundaries restore normal alerts. SmartShift stays silent, and cleanse/revive/items/manual reminders retain their existing sound rules. No settings migration, timers, polling or secure-action eligibility changes.

### Validation
- Full mocked Lua 5.1 beta release run: **2,250 passed, 0 failed**, including seven new queue-sound cases. Final 1.26.2 identity passed **97 focused checks, 0 failed**; runtime behavior is unchanged from the tested beta. Two original sound regressions failed on 1.26.1 and pass with the fix; coverage also checks initial/new-need alerts, independent cleanse sounds, sequences lasting more than five seconds and combat reset. No new live-client verification claimed.

# BuffTap 1.26.1

### Added
- GCD-aware ordinary class-buff and SmartShift preparation keeps a verified secure action and override binding available during a confirmed global cooldown. `SPELL_UPDATE_COOLDOWN` captures per-spell public start/duration evidence because Forever limits trust in `isOnGCD` to that event. Every later validation, including PreClick, requires matching timing and a fresh public zero from `GetSpellCooldownDuration(id,true):GetRemainingDuration()`. Independent cooldowns, missing APIs and restricted data retain conservative waiting behavior. Item, tracking, weapon and readiness cooldown permissions are unchanged.
- A forward GCD sweep takes precedence over the optional reverse rebuff sweep and clears at expiry through the existing exact wake. No second completion alert, polling loop or preference migration.
- A passive main-reminder status explains mana shortages and configured reserve pauses while keeping `B.action=nil`, no secure payload, no override binding and no sound/effects. Existing power events restore selection. Visibility preferences, other pauses and secure combat hiding remain enforced; non-mana classes say power.

### Fixed
- SmartShift now observes its intent form's cooldown before success/form-exit events arrive, but still grants restoration only after both confirmations and all runtime guards pass. Confirmation observes the original exact player spell/GUID independently of the shared general attempt, with the existing four-second bound. Rapid pre-exit input preserves the first intent; a later repeated failure cannot revoke an already confirmed success.
- Restore usability failures set the existing power/mana flags so resource recovery triggers a refresh. Validated restoration precedes optional consumables, tracking, weapons, readiness and ordinary Nearby buffs, reserving the binding during a cooldown wait. Class/group/target spell maintenance and cleanse/revive precedence remain unchanged. Check-up reports pending SmartShift stages.
- A successful self-cast confirmation starts a 0.75-second same-spell aura-settling deferral, keyed by readable self GUID. Captured-attempt and confirmation maps are bounded to 16 entries, expire, and clear on combat. Confirmation refreshes the player's aura cache and existing three-second fresh-scan window. This does not mark an aura present: the spell becomes retryable after expiry if still missing. Other spell IDs, recipients and group casts are unaffected; failed/unconfirmed clicks grant no deferral.
- Preserved all settings, refresh thresholds and priorities. No SavedVariables migration, automatic casts or new permanent polling. Consolidated internal beta notes into one current release while retaining ten in-game versions.
- Thanks to **Mechrite** for the responsiveness suggestion and **jimbo1111** for reporting repeated Thorns.

### Validation and limits
- Final 1.26.1 mocked Lua 5.1 release suite: **2,243 passed, 0 failed**. All 15 Mage item/use/enchant/weapon mappings match reviewed catalog evidence. Runtime Lua was compared with the owner-tested beta6 archive and matches apart from release identity; in-game notes retain exactly ten entries and both contributor credits.
- Owner confirmed the beta6 live smoke test: rapid self-buffing, low mana/recovery, SmartShift return with Nearby enabled and settings surviving reload. This does not establish every class, latency or server-event combination.
- The delayed-aura duplicate path was reproduced in mocks; jimbo1111's exact live incident remains unconfirmed. The safeguard mitigates that window without claiming every possible repeat cast is eliminated. The timing probe measured earlier action preparation, not a reduction in the game's GCD or guaranteed casting throughput.

# BuffTap 1.26.0

### Added
- Registered the timing information heading with the existing theme label tracking, so its section highlight follows the selected accent like other headings. Cosmetic follow-up only; no regression-suite rerun.
- Replaced the visible shared rebuff slider with a Default refresh timings information panel. It explains one effective timer per buff and the actual duration rules (45 seconds, five minutes for durations of at least 45 minutes, missing-only below two minutes/untimed). Reset default timings restores the selected context's 45-second baseline and clears per-buff overrides without altering enables/priorities. Existing legacy baselines remain unchanged unless explicitly reset; per-row edits remain available. Removed the unused shared slider factory and updated its superseded UI regression.
- `ManualConsumables.lua`: independent secure click-only buttons for Manual Food, Flask, Elixirs and Utility. Auto remains the default; Manual families never enter `B.action` or override bindings. Exact item identity, current stock, metadata/use spell, level, cooldown, aura state, settings and pending/quarantined effects are revalidated before preparation and click.
- `consumableModes` persists per visible family in profiles and situation settings; checklist children inherit it. Missing values retain Auto. No destructive saved-variable migration, new catalog, polling loop or insecure item-use calls.
- Centered 22px rows support eight clickable effects plus an informational overflow list for bag use. Unknown stock/effects remain uncertain, active effects leave the strip, and the strip survives a hidden/idle main reminder. Secure drivers revoke unsafe payloads without restoring stale actions.
- Optional shared detached anchor and an unprotected edit-mode mover, available even without active items. One Move reminders action positions reminders; Done saves and Cancel rolls all coordinates back to the session baseline. Reset look & position replaces Center and preserves consumable selections/modes.
- Appearance pages order Layout, Visible labels, Text; label position lives under Visible labels. Taller Camping/Supplies panes, themed previews, centered timer, top-right group count and a labeled Manual sample strip improve consistency. Modern Soft/Pulse uses rounded inner artwork contours and a square feathered outside; Classic retains game art. Camping applies its icon style before its effect. Extra Camping/Supplies backdrops were removed.
- Thanks to **Xprit44** for suggesting manual reminders without accidental mouse-wheel consumption.

### Fixed in the pre-ship review
- **Consumables row overlap (`Options.lua`):** selected checklist thumbnails and overflow now occupy the bottom-left footer, separate from the Manual/ticked summary; timing label/slider move to the bottom-right. Native row heights and saved settings are unchanged. Added a geometry regression for the full twelve-icon strip.
- **Master-off click gap (`Engine.lua`):** `ActionPauseReason` now checks the master switch at the shared click boundary, preventing a prepared action from firing before a queued settings refresh revokes it.
- **SmartShift fallback (`SmartShift.lua`):** return actions now respect master disable, loading/session/resting/edit pauses, current situation and readable self identity. A raw form index must confirm caster form; unreadable metadata or another active form cannot authorize a return. Casting/channeling and unconfirmed/active cooldowns block it. A bounded wake schedules the cooldown end. Druid and Shaman cases are tested.
- **Manual threshold scheduling (`ManualConsumables.lua`):** the read-only projection returns the earliest future threshold even when all effects are active and no icon is shown. The update path retains that wake without adding polling or display-time use confirmation.
- **Incomplete appearance reset (`Options.lua`, `OptionsRefinement.lua`):** reset also restores Classic icon style, split placement, swipe/range and urgency/flash options; Camping resets its icon style too.

### Validation and limits
- Late Consumables footer correction: 171 focused scenarios passed, zero failed across review/appearance/Manual modules, after the full run below.
- Full mocked Lua 5.1 release suite: **2,162 passed, zero failed**, including 17 new pre-ship review scenarios. All 15 Mage item/use/enchant/weapon mappings match reviewed offline evidence. See `RELEASE-REVIEW-1.26.0-beta2.md`.
- The owner visually tested earlier beta layouts and glow revisions. Native secure execution across every class, raid and item combination has not been established by these mocked checks. Final SmartShift, timing and edit-mode smoke tests remain recommended.
- Eight Manual effects are clickable; overflow is a named informational list for bag use. Buffs unavailable under Forever combat restrictions are never inferred missing. Manual food does not add Auto food's global eating gate to class readiness. Supplies tracking/alert behavior is unchanged; appearance is updated.
- Final release identity is 1.26.0, so previously read beta notes become unread again. Publication approved by the owner on 2026-11-17; beta wording removed from current in-game notes and package metadata.

# BuffTap 1.25.0

### Added
- `SmartShift.lua`: opt-in Druid and Ghost Wolf restoration through the existing secure button. Captures the form on a BuffTap self-buff attempt, requires correlated success and form exit, defers restoration until ordinary work is complete, and revalidates before use. Restoration is silent; active forms, combat, mounting and stale state cannot trigger a toggle.
- Food and Elixir category dropdowns and secondary benefit text in the existing picker. Categories use curated static notes and do not alter inventory eligibility, item actions, Auto semantics or elixir stacking.
- Adaptive Paladin class/role blessing orders, stored with class-profile settings. Accepted orders evaluate learned spells at selection time; fixed manual choices remain authoritative. Shaman setup writes the actual main-hand preference without enabling application. Added optional Atrophic, Numbing, Sebacious and Occult I/II poison mappings.

### Fixed
- Cleanse/resurrection preferences can be configured before spells are learned. Unsupported classes retain explanatory status; Abolish is shown only for classes with an Abolish spell. Runtime learned-spell and secure-action eligibility remains unchanged.
- Setup pagination preserves selections across pages. Review requires confirmation, offers an ordinary profile backup and applies all selected pages. Existing recommendations can be reviewed without resetting setup history. Removed the unsupported assertion that custom settings already match recommendations.
- SmartShift settings occupy their own area. Corrected frame parenting to use the settings frame rather than a decorative texture. The UI mock now rejects texture parents.
- Corrected a Windows-only test source-path escape error.

### Compatibility and known limits
- Fresh resurrection defaults to off; saved true/false values are preserved. New class fields participate in profile copy/export/import. No game SavedVariables files are edited by installation.
- Installation and settings have been exercised by the owner. This is not a claim of full live-client class, raid or SmartShift validation. High-level behavior is covered through mocked APIs.
- Executed mocked regression suite: 2,092 passed, zero failed. The final focused run after setup preview/localization additions passed 107 scenarios, zero failed. See VERIFICATION-1.25.0.md for commands and live-test limits. Publication approved by the owner on 2026-11-16.

# BuffTap 1.24.8

### Fixed
- **Independent cleanse and resurrection events (`BuffTap.lua`):** `PLAYER_TARGET_CHANGED` returned early unless Target buffs (`friendlyTarget`) was on, and `IsWatchedUnit()` watched party and raid tokens only for group buffing or the Soulstone helper, so Cleanse and Resurrection (separate options) missed target changes and group aura updates. New `WatchesMaintenanceTarget()` and `WatchesMaintenanceGroup()` also count Cleanse (target, group) and Resurrection (target, group, gated on `CanRevive()` because `reviveEnabled` and `reviveTarget` default to on for every class). A class with nothing target-dependent still ignores target changes, so the idle-event and timer tests keep their meaning. `UNIT_AURA` still refreshes only for watched units.
- **Death state for standalone resurrection (`BuffTap.lua`):** `UNIT_HEALTH` is now registered through the existing protected loop (a rejected registration lands in `unsupportedEvents`; no polling fallback). The handler does cheap token checks first, then for a group member or the target compares `UnitGUID` plus `UnitIsDead` with a one-entry-per-token cache (`reviveDeathStates`) and calls `RequestRefresh` only when the GUID or dead state changed, so ordinary health changes cause no refreshes. The cache is cleared on `GROUP_ROSTER_UPDATE`, `PLAYER_ENTERING_WORLD` and `ZONE_CHANGED_NEW_AREA`; an unreadable GUID or death state does nothing. No secure writes occur in this path.
- **Cleanse identity and click-time checks (`Cleanse.lua`, `BuffTap.lua`):** `BuildCleanseAction()` needs one readable public GUID (also for the player) and stores it; `tryUnit()` records the scope (`self`, `group`, `target`, `nearby`). `ValidateCleanse()` now also requires a readable saved GUID (nil is never identity), the addon and cleanse enabled and no pause, `CleanseScopeAllowed()` (same scope rules as selection: group token shape, target is a non-grouped assistable player, PvP guard, block list, Nearby tracking and pause), the type still enabled and learned, and re-runs `CleanseNeed()` so the first eligible debuff must be the same one (spell ID when known; by name only when no ID was recorded) with the same spell, which also covers Never cleanse and the 3-second expiry cut-off. If the priority changed the click cancels and a refresh follows; it never casts a different cleanse. The Nearby click path validates before arming the macro, so no macro is set for an unverified recipient.
- **Resurrection identity and scope (`Cleanse.lua`):** `BuildReviveAction()` reads one GUID (nil means no action) and stores `scope` (`group` or `target`) and `key="revive:"..guid`. `ValidateRevive()` re-checks the addon and option, pause, saved GUID, the scope's own toggle and token or target shape, that the spell is still the normal resurrection or the enabled Druid Rebirth, then `reviveTargetOk()` (connection, dead not ghost, incoming resurrection, block list, PvP). The range policy is unchanged.

### Changed
- **Shared reports hide remembered players (`Extras.lua`):** the name hider for the Full check-up and other reports now also covers the saved Soulstone and Oath players (first name, surname and punctuation parts), even when they are not in the group. Settings exports are unchanged (they already leave these out, and player IDs).
- **Soulstone strings translated (`Readiness.lua`, `Locales/`):** the fixed notices and reasons ("not in your group", "dead, offline or out of range", ambiguous, no assigned player, the strict-assignment notice and the raid notice) now go through `B:Text()` with translations in deDE, esES, frFR and ptBR; placeholder counts are unchanged and a test renders each locale.

### Tests
- New `test_maintenance_1248.py` (27 scenarios) through the real event dispatcher and `PreClick`: target and group events for cleanse and resurrection alone, idle and gated cases, `UNIT_HEALTH` transitions with no refresh storm and ignored units, unreadable GUID at selection and at click, changed recipient, nil-ID debuffs, replaced debuff, Never cleanse after selection, type and scope off, PvP flip, resurrection scope, disconnect, incoming resurrection and Rebirth off, report redaction (name and ID), and locale rendering. Deliberately removing the event predicates or the `CleanseNeed` re-check made the matching tests fail.
- Full suite (`BT_KEEP_GOING=1 python tests/run_release.py`): 2079 scenarios passed, 0 failed, exit 0 (mocked game API).

### Known limits
- Range is unchanged: an unknown cleanse or resurrection range still counts as usable until Forever samples exist.
- A party Soulstone already on anyone still counts as coverage before an assigned player is chosen; this release does not change that.
- Nothing here has been checked in the Forever client beyond the mocked game API.

---

# BuffTap 1.24.7

### Fixed
- **Soulstone assignment is strict in a party (`Readiness.lua`, `SoulstoneTarget`, `SoulstoneCandidate`):** with `soulstoneParty="assigned"`, `SoulstoneAssignedUnit()` returning no unit used to fall through to the Healer pick and then to the player. It now returns no target together with the reason, and `SoulstoneCandidate()` produces the existing manual-notice action ("Soulstone not placed", `manual=true`, no `secureType`, no item, unit or binding installed). Healer mode still falls back to self, Me mode stays self, and raids were already strict. The saved mode and GUID are never rewritten; when the assigned GUID is eligible again the next action targets it. `SoulstoneCoverage()` and the click-time GUID check in `PreClick` are unchanged. The Soulstone target tooltip (and its four translations) no longer promises a fallback.
- **Resurrection needs a confirmed connection (`Cleanse.lua`, `reviveTargetOk`):** `UnitIsConnected(unit)==false` became `~=true`, so an unreadable or `nil` result no longer counts as connected. This matches `stoneEligible()` and `TargetEligible()`.
- **Competing manual notices (`Engine.lua`, `Select`):** a manual weapon-coating notice is now held like the manual class-readiness notice instead of being returned immediately. Order: castable actions first (buffs, cleanse and revive, castable readiness, consumables, tracking, castable weapon work, Nearby), then the manual pet or readiness notice, then the manual weapon notice. Dismissed and disabled reminders are filtered as before.

### Changed
- **Checklist status (`Consumables.lua`, `Options.lua`):** new read-only `ConsumableChecklistExplanation()` for the Elixirs and Utility rows, shown in the row tooltip when it opens (no timers, events or combat reads). It reports selected, active, expiring, missing, out of stock, paused and unknown counts and one line per selected effect (up to seven), using `ConsumableFamilyState()` and the cached item counts. Sources that share one effect count together, an unreadable bag count is reported as unknown rather than out of stock, and a failed effect is shown as paused with the Retry reminders hint. The tooltip for another setup being edited still says live status is not shown. Selection, thresholds, aura matching and item use are unchanged. New strings are in all four translated locales.

### Tests
- New and replaced coverage: `test_warlock_stones.py` and `test_warlock_review.py` (the three party fallback assertions were replaced by strict manual-notice assertions; GUID absent, GUID on another unit token, Healer and Me modes), `test_food_status.py` (checklist states, combat, unreadable auras, other-setup tooltip, no state change from opening it), `test_revive.py` (connection state `nil`, `false`, `true`; range characterization), `test_readiness.py` (manual pet over manual weapon, castable work over manual notices).
- The 1.24.6 test changes, including `test_food_status.py`, were not in the 1.24.6 commit; they are committed with this release. The 2035 figure quoted for 1.24.6 came from a local run of the uncommitted tree.
- Full suite (`BT_KEEP_GOING=1 python tests/run_release.py`): 2052 scenarios passed, 0 failed (mocked game API). `tools/verify_mage_catalog.py` was not run in this session.

### Known limits
- Range: `SpellRange()` can return `nil` (unknown) and cleanse and revive still treat that as usable. Changing it to require a confirmed `true` needs Forever client checks (Priest, Paladin, Shaman and Druid resurrection, each cleanse type, near and far) before it can ship; a test now documents the current behaviour.
- Nothing here has been checked in the Forever client beyond the mocked game API.

---

# BuffTap 1.24.6

### Fixed
- **Resurrection eligibility (`Cleanse.lua`, `reviveTargetOk`):** the incoming-resurrection probe was `A.Call(UnitHasIncomingResurrection,unit)~=false`. `A.Call` returns only the value, and the game answers `nil` (not `false`) when no resurrection is incoming, so `nil~=false` rejected every eligible dead player on those builds. A new local `incomingResurrection()` calls the API under `pcall`: `true` blocks, `false` or a successful `nil` allows, and a failed call, a secret value or an unexpected type stays unknown and still blocks. A client without the API keeps the old behaviour (allowed).
- **Soulstone recipient identity (`Readiness.lua`, `Engine.lua`, `Profiles.lua`, `Options.lua`):** an assignment was stored only as a name built from `UnitName` plus the client surname separator (`Constants.CharacterNameSeparatorConsts`), so it could not be saved when that constant was missing and could not tell two players with the same given name apart. New assignments also store the target's validated `Player-` GUID in `soulstoneAssignedGUID` (alongside the display text in `soulstoneAssigned`). `SoulstoneAssignedUnit()` resolves a stored GUID against the current roster first and never falls back to a same-named player: if that GUID is not in the group the result is "not in your group". Legacy name-only assignments keep their old matching and fail closed when ambiguous. Both fields are cleared by Clear, validated in `InitDB` (a GUID must start with `Player-`, contain no control characters or `|`, and needs a name beside it), are class-only on import (skipped on another class), and are left out of the privacy-filtered Full check-up like `soulstoneAssigned`. Importing an older export that has the name but no GUID clears the stored GUID so a stale ID never sits beside a new name. Saving from the current target is refused in combat or without a readable GUID.

### Changed
- **Battleground tracking (`Engine.lua`, `Select`):** the `BGSelfMode()` branch returned `SelectBGSelf()` directly, which also skipped `TrackingAction()`. It now falls through to `TrackingAction()` when no self buff is actionable and the player is out of combat. Tracking reads the minimap tracking list, not unit auras, so the aura-secrecy rules are unchanged: group, consumable, weapon and Nearby checks stay disabled in battlegrounds, and an unreadable tracking list still offers nothing.
- **Readiness before optional consumables (`Engine.lua`, `Select`):** `SelectReadiness()` is now called once, before consumables, instead of after tracking. A castable result (pet recovery, Healthstone, Soulstone) is returned immediately; a manual-only result is held and returned only after consumables, tracking, weapon reminders and the Nearby fallback found nothing. Previously a Warlock needing a Healthstone, or a pet to summon, waited behind optional food and flasks, and a manual pet notice sat ahead of castable weapon work. Ordinary class, group and friendly-target buffs still come first. No new setting; `Readiness.lua` is unchanged.
- **Cleanse and revive order (`Cleanse.lua`, `Engine.lua`, `Profiles.lua`):** the two stacked `B:Select()` wrappers became one wrapper with a shared `maintenancePick()` helper. New `cleanseFirst` (default `false`, so existing behaviour is the default) swaps the order; either action still falls through to the other, then to the normal selector. Added to the class-settings export and to the class-spell list (not imported onto another class). Cleanse page: new "Cleanse before resurrection" checkbox, shown only for a class that can both cleanse and resurrect. The Validate wrappers and secure payloads are untouched.
- **Informational status text (`Consumables.lua`, `Options.lua`, `Helpers.lua`, `BuffTap.lua`):** added `FoodPreferenceStatus()` (states: compatible, different, ambiguous, missing, auto, disabled, unknown), `ConsumableExplanation()` and `TrackingStatusText()`. They only produce text, shown in the food picker note, the Consumables row tooltip and the tracking dropdown tooltip, and are built when the tooltip opens (no timers, no events, no combat reads). `ConsumableFamilyState()` and `ValidateConsumable()` are unchanged: any recognised Well Fed effect still satisfies the food family, a mismatch never selects or replaces anything, and the text never claims the exact meal because several items share one effect ID. Live buff state is only shown for the current setup. Diagnostics gained two lines (tracking following the minimap, an effect that was not detected). New strings are in all four translated locales.

### Compatibility and migration
- New saved keys: `cleanseFirst` and `soulstoneAssignedGUID`. Existing saved data loads unchanged (revive first; Soulstone assignments made before this version stay name-based until chosen again from the target).
- No automatic casting or item use was added; every action still needs the player's click or binding.

### Tests
- `test_revive.py`: incoming resurrection `nil`, `true`, `false`, error, odd value and missing API; cleanse/revive order both ways and defaults; checkbox visibility, save and export/import.
- `test_bg_self.py`: tracking in a battleground when off, active and unreadable.
- `test_warlock_stones.py`, `test_warlock_review.py`: saving without the separator constant, same-named players, player leaving, roster token change, invalid and name-less GUIDs.
- `test_readiness.py`: castable readiness ahead of food, manual notice not blocking castable food, manual notice when nothing else remains.
- `test_food_status.py` (new): food status states and explanation texts.
- Full suite: 2035 scenarios passed, 0 failed (mocked game API). The test changes listed here were not committed with this release; they were added to the repository in 1.24.7.

### Known limits
- Cleanse and resurrection range checks still treat an unknown range result as usable. Whether Forever reports range for these spells has not been probed in game, so this is unchanged.
- None of the above has been checked in the Forever client yet beyond the mocked game API.

---

# BuffTap 1.24.5

### Fixed: tracking state and preference persistence
- Replaced the legacy gathering-only saved-ID validator in `Engine.lua` with bounded, integral spell-ID validation. Class tracking selections, including Hunter and Paladin tracking, now persist through database initialization, reload and profile operations; runtime spellbook/trackability checks remain separate from saved-setting normalization.
- Reworked minimap tracking reconciliation in `Helpers.lua` and `BuffTap.lua`: `MINIMAP_UPDATE_TRACKING` schedules a debounced update, prevents the previously preferred tracker from being re-armed while the client settles, and refreshes the secure action only after the selection is reconciled.
- Reconcile tracking again when the helper is enabled, after post-login/loading settling, and following `PLAYER_REGEN_ENABLED` when a switch occurred during combat. Maintain the last preference when no primary tracker is currently active; independent Find Treasure tracking remains separate.

### Fixed: inventory, privacy and defensive data handling
- Restricted `weaponSkipEmpty` suppression in `WeaponCoatings.lua` to ordinary coatings (oils/sharpening stones) and Rogue poisons. Mage scroll and Warlock stone readiness still produce their normal out-of-stock reminders.
- Extended privacy-filtered `ExportSettings(true)` in `Profiles.lua` to omit `blessingSaved`, `oathAssigned` and `soulstoneAssigned`, as well as the previously excluded blacklist identities. Explicit user-requested settings exports preserve class settings. This specifically affects shareable Full check-up reports, not normal gameplay preferences.
- Hardened `NormalizeBlessingAssignments()` for imported `blessingSaved` tables: validate Player GUIDs, recognized classes and blessing choices, remove unsafe name markup and invalid records, sort keys deterministically and cap accepted records at 200.
- Corrected the Full check-up's instance-type diagnostic by collecting both results of `IsInInstance()` through a protected multi-return call instead of the single-value `A.Call` helper.

### Compatibility and validation notes
- The release retains the existing secure-action architecture and does not introduce automatic spellcasting. Tracking still requires a user click/binding.
- Covered by regression tests in `test_helpers.py`, `test_player_exceptions.py` and `test_weapons.py`.

---

# BuffTap 1.24.4

### Changed: dedicated Supplies configuration page
- Promoted Supplies from the Consumables page's internal view switch to its own sidebar tab and settings panel. `Options.lua` defines the additional page at internal index 15 and inserts it immediately after Consumables in the visible navigation order; the global UI now contains 15 page definitions.
- Routed entry points such as `ShowSuppliesOptions()` to the new page; updated `OptionsRefinement.lua` page titles, descriptions, header controls, Customize look shortcut and Supply appearance navigation accordingly.
- Separated navigation-status lights: the Consumables indicator now reflects `consumablesEnabled` alone, while Supplies reflects `suppliesEnabled`, removing the previous combined active state.
- Removed the obsolete Consumables/Supplies subview switch; expanded available Consumables content space and adjusted controls and coordinates on Supplies. The consumable item picker now closes when navigating away from Consumables.
- Updated the bundled locale files and affected options, navigation, profile, camping and Supplies tests for the revised page structure.

### Compatibility
- Existing tracked supply IDs, thresholds, warning preferences, icon styling and positions remain in their saved-variable keys. This is a UI/navigation migration, not a reset of user preferences.
- The main consumable application queue is unchanged by the page separation.

---

# BuffTap 1.24.3

### Added: class-aware minimap tracking
- Expanded `Helpers.lua` tracking discovery from three gathering spell IDs to learned, spell-backed entries exposed by `C_Minimap.GetNumTrackingTypes()` / `GetTrackingInfo()`, including class-specific tracking such as Hunter tracking and Paladin Sense Undead.
- Added `TrackingChoices()` to combine the active/learned minimap list with eligible curated-but-unlearned spellbook catalog entries, allowing a preference to be selected before its ability is trained.
- Replaced the three hard-coded tracking buttons with an icon-bearing, scrollable selector in Helpers. Added `helperTrackingFollow` (default on): after a minimap-menu change, the selected primary tracking spell becomes BuffTap's preferred tracker instead of being immediately replaced. Dwarf Find Treasure stays on its own independent toggle.
- Added a Druid Track Humanoids guard: only offer that reminder while in Cat Form (`GetShapeshiftFormID()==1`). Tracking choice persistence and event-race issues in this first implementation were subsequently corrected in **1.24.5**.

### Changed: weapon stock and untimed buffs
- Added the `weaponSkipEmpty` preference and Weapons-page control to omit reminders for out-of-stock weapon consumables; persisted it in class-settings import/export. The initial condition was broader than intended; **1.24.5** narrowed it so class-created Mage/Warlock items remain eligible for their normal reminders.
- Marked until-cancelled auras and aspects as `noTimer` / `permanent` in `Catalog.lua`, including Trueshot Aura, Shadowform and Soul Link. The Buffs settings display now shows an untimed state rather than a nonfunctional rebuff slider.
- Resolved overlapping Resurrection controls for Druids without a learned resurrection spell. The UI conditionally shows Rebirth options or a single not-yet-learned note.

### Compatibility
- `helperTrackingFollow` and `weaponSkipEmpty` are incorporated into the saved class-specific settings schema. The implementation reads player-selected tracking but never performs timer-driven, automatic tracking casts.

- Thanks to waggz81 for the tracking idea and the Rebirth report, and a big shoutout to noci__, who has been with BuffTap since the beta, for the weapon idea.

---

# BuffTap 1.24.2

### Fixed: secure item use and blessing resolution
- For self-maintenance consumables, `BuffTap.lua` now writes `unit="player"` alongside secure item attributes and verifies that `type1`, `item` and `unit` match before the action is offered. This prevents a targetable Juju or Crystal from unintentionally using an arbitrary selected friendly target; weapon-item actions retain their distinct handling.
- Corrected context-specific Paladin blessing exceptions: `GetBlessingPlayer()` now returns no override if the requested Party/Raid choice does not exist, so a Raid-only saved choice cannot suppress Party healer/tank role preferences, or vice versa.
- Kept the per-class remembered-player editor accessible even when no player of that class currently appears in the group, allowing absent remembered records to be inspected and removed.
- Corrected retrieval of the second `UnitClass()` return when persisting remembered blessings, instead of relying on the first-value-only API wrapper.

### Fixed: settings export/import and layout
- Suppressed `blessingSaved` in privacy-filtered Full check-up settings exports while retaining it in explicit profile exports. **This version did not yet exclude Oath/Soulstone assignment identities; that was extended in 1.24.5.**
- Added `blessingSelf` and `blessingSaved` to the class-spell exclusion rules so Paladin-specific player exceptions cannot be imported unintentionally onto another class.
- Corrected the Supplies page's overlapping master warning/icon checkbox positions and synchronized the root and bundled READMEs.

### Tests
- Regression coverage for Party-only and Raid-only exceptions, remembered absent players and cross-class imports. Live Forever behaviour of the secure item target was not separately verified in game.

---

# BuffTap 1.24.1

### Added: persistent Paladin per-player blessing exceptions
- Added `blessingSelf`: the Paladin's personal blessing exception now persists across sessions, independently for the Party and Raid contexts.
- Added opt-in `blessingSaved`, keyed by recipient GUID, for retaining other players' blessing exceptions across sessions. Unremembered exceptions remain session-scoped. Saving and forgetting a player invalidates relevant aura checks and refreshes recommendations.
- Expanded the Groups player-exception editor with **Remember** controls for current members and a greyed-out display with **Remove** for absent remembered members. Display names preserve WoW Forever surname information when available.
- Added the new fields to the class-specific settings export/profile schema. Context precedence and absent-player management received follow-up corrections in **1.24.2**, and imported-data sanitization in **1.24.5**.

- Thanks to Misketadam for the report.

---

# BuffTap 1.24.0

### Added: curated specialty utility consumables
- Extended `ConsumableData.lua`'s utility checklist with Magical Awareness source items (Elemental Attractor and Arcane Censer), Spirit/Sheen/Swiftness of Zanza, Juju Power/Might/Guile/Ember/Chill, Blasted Lands stat consumables, Crystal Force/Ward and Dire Maul drinks.
- Extended `MakeChecklist(parent,prefix,lines,sharedLines)` so distinct item IDs may be alternative sources of the same recognized effect. Magical Awareness can be refreshed from either carried source; Zanza choices are mutually exclusive as a replacement line. Existing same-effect Firewaters retain their shared-line behaviour.
- Retained conservative curated item mapping and effect-pause behaviour. New utility entries were registered with Forever on-use spell IDs as expected aura IDs; if the expected buff isn't observed after use, the reminder is paused rather than repeatedly consuming items. The aura IDs have not all been verified in game.
- Excluded intentionally short/combat-only Juju Flurry/Juju Escape, Flask of Petrification, Predatory Senses, targetable Crystal Spire and zone-specific Winterspring Shrouding from automatic maintenance. The comprehensive external consumables research catalog is broader than the application's active whitelist.

### Fixed: Supplies and configuration portability
- Kept Supplies inventory counts fresh when warning delivery is disabled by invalidating the stock cache on relevant bag/item events, while not producing alerts. The Supplies list remains readable in the options window.
- Added a repeating alpha-animation group for the live Supplies icon's Pulse effect, matching the functioning preview rather than leaving the live glow static.
- Extended the class-settings schema to include `supplyCustom`, `supplyReminder`, `supplyAnywhere` and picker preferences. Extended shared profile appearance serialization for the Supplies reminder's size, position, text formatting, icon style and effects.

- Thanks to Lufia_TM for the Elemental Attractor request.

---

# BuffTap 1.23.0

### Added: independently maintained elixirs and utility buffs
- Converted the previously single-choice elixir and utility families into checklists. `MakeChecklist()` creates hidden child families for individual items; each checked item has its own maintenance reminder, while its refresh threshold inherits the parent family via `thresholdKey`.
- Added explicit replacement-line definitions for elixir families. Selecting one item unticks other members of that *same line*, and their equivalent recognized auras can satisfy it; unrelated checked elixirs can be maintained simultaneously on WoW Forever. The two Firewater item IDs likewise share one utility effect.
- Extended the item chooser with multi-select checkmarks, same-line conflict feedback, item counts, search, a clear-all operation and remembered **In bags only** preference. Existing single-item elixir/utility choices are used as a migration fallback until an explicit checklist preference exists.
- Adjusted `Consumables.lua` selection and `Supplies.lua` tracking to skip the new parent multi-families and evaluate the selected hidden child families, preventing duplicate parent-and-child maintenance actions.

### Added: custom stock-only Supplies tracking and movable reminder
- Added arbitrary tracked inventory IDs (`supplyCustom`) and per-item `custom:<itemID>` stock entries. Item IDs can be resolved from supported item links/names or selected from bags; adding an item does not grant permission to use or cast it.
- Added custom tracked-item remove controls, a scrollable Supplies list, and display-only stock refresh even with the alerts master switch off. Custom entries count carried inventory, not spell usability; they never become secure consumable actions.
- Replaced the compact Supplies status badge with a dedicated movable, nonsecure reminder featuring per-category stock details, icon/text appearance controls, click-through to settings and 10-minute snooze. By default it appears while resting; an optional setting permits display outdoors. Added its own positioning support to Edit Mode and the Customization editor.
- **Historical UI placement:** At this release the Supplies controls lived under the Consumables page's internal Supplies view, not an independent sidebar page. The independent page arrived in **1.24.4**.

### Compatibility and testing
- Preserved previous elixir/utility selections during checklist migration and reused the existing consumable metadata checks and normal secure-action click/validation path.
- Added or expanded regression coverage in `tests/test_elixirs.py`, `tests/test_supplies.py` and the release test runner.

- Thanks to Drusangus for the suggestion.

---

# BuffTap 1.22.7

### Added: Return the Favor priority for Nearby recipients
- Added optional-on-by-default favor detection driven by newly observed or refreshed player helpful auras (`UNIT_AURA` for `player`), using identifiable player-source units and GUIDs. This is evidence-driven rather than automatic chat or combat-log guessing.
- A detected favor remains eligible for 300 seconds; a buff BuffTap itself gave is excluded from reciprocation for 300 seconds, and the same recipient cannot be bumped again for 1,800 seconds. Favor state is reflected in Nearby cache keys and invalidates cached recipients when necessary.
- Nearby sorts actionable cleanses first, followed by favorable recipients needing buffs, then other buff candidates with friend/guild priority. A small gold icon marks favor status while an action is available. Every spell still requires an explicit click or assigned binding.
- Improved default priority for friends and guild members within eligible Nearby buff recipients, with deterministic ordering within priority tiers.

### Fixed: readable Nearby errors
- Normalized Blizzard's long range-related `UI_ERROR_MESSAGE` strings to a short localized **Out of range** result, using known error constants and a narrow string fallback so the message fits the Nearby row.

---

# BuffTap 1.22.6

### Changes
- Nearby: the animated list is now on for everyone (turned on once; switch it off under Customization > Nearby window > Title bar and rows if you prefer, and it stays off).
- Nearby: when your mana reserve holds back Nearby buffs, the first row now says "Paused: saving mana" (with "Invites still work." in the all-players view), like the stealth and resting pauses. Before, buffs just stopped without saying why. It only shows when BuffTap can tell you are below your reserve, so in cat or bear form buffs stay available as before.
- Nearby window: new icons in the title bar. The resting button shows rising z's, and the lock is a padlock: closed and gold when the window is locked, open and grey when it is not. Both match the style of the all-players icon.

---

# BuffTap 1.22.5

### Changes
- Nearby: new optional "Animated list" (Customization > Nearby window > Title bar and rows, off by default). When someone new arrives, the rows below glide down to make room and the newcomer fades in. Gaps left by players who were buffed or walked away close instantly, so all visible motion flows the same way. Only the drawing moves: each clickable row stays in its slot, so a click always reaches the player shown there. No animation in combat, while scrolling, or with Reduce animation on.
- Nearby, all-players view: below the players who need a buff and your friends and guildmates, everyone else is now listed newest arrival first. Someone who just came into range always appears in the same place, near the top, instead of at the bottom or wherever they happened to sort.
- Nearby: "Buff while resting" now works on its own. Before, it only mattered when the Helpers "Pause reminders while resting" was on; otherwise Nearby always buffed in cities and inns. Characters that were buffing in towns keep doing so; new characters start with Nearby paused there. Your own reminders still follow the Helpers pause.
- Nearby window: new zZ button in the title bar to switch Nearby buffing in cities and inns on (gold) or off (grey) without opening the settings.
- Cleanse & revive: the Resurrection switches now line up with the Who switches above them.
- New `/bt combatprobe` (diagnostic): during your next fight it records whether WoW Forever lets addons read who cast your buffs and send emotes, and prints the results when combat ends. Nothing is cast or sent.

---

# BuffTap 1.22.4

### Fix
- Nearby: "Buff while resting" now works while "Pause reminders while resting" (Helpers) is on. The list filled up, but your binding, the click check and Nearby cleanses still obeyed the resting pause, so nothing was cast until that pause was turned off. Now, in cities and inns, Nearby players are offered while your own buffs stay paused.
- Nearby: new players now join the list at the bottom even while your mouse is over the window. Before, the list held still until you moved the mouse away.
- Friend and guildmate alert: the sound and glow now wait until the friend's row is actually on screen. Before, the sound could play while the list was held under the mouse, and the glow had already ended by the time the row appeared. The glow is also brighter, shown at full row brightness, gently pulses and fades out over four seconds.
- Friends who don't get a row still get the sound: while you are mounted, stealthed or resting with the all-players view off, or when they need no buff in the buff-only view.

---

# BuffTap 1.22.3

### New
- "Also on me" switch for each single-target buff on the Groups page, under the class choices. It is on by default. Turn it off and, while you are in a party or raid, BuffTap casts that buff on the people it picks but not on you, for example Thorns only on your tank. It is saved separately for your party and raid setups, like the other Groups settings. Solo, you always get it.
- Before, you were always included: turning Thorns off under My buffs turned it off for everyone, and leaving it on with "Tanks" still buffed you as well as the tank.
- The hint under the class choices is shorter and no longer says personal buffs ignore these settings.

Thanks to Lufia_TM for reporting this.

---

# BuffTap 1.22.2

### Fixes
- Nearby and PvP realms: PvP protection now skips flagged Nearby players only while you are unflagged (or your flag is running out), the same rule your group and target already used. Before, Nearby skipped every flagged player even when you were flagged yourself, so on PvP realms it did nothing in contested zones. Battlegrounds and arenas keep the stricter check.
- The "Prevent accidental PvP flagging" switch is now also on the Nearby page, under Player list. It is the same setting as the one on Helpers.
- Stealth: BuffTap offers nothing while you are in Stealth, Prowl, Shadowmeld or any other stealth, so a buff, cleanse or item can't break it. Reminders come back as soon as stealth ends. With "Show all nearby players" on, the Nearby window stays listed while you are stealthed, so invite buttons keep working; only buffing pauses, as it already did while mounted or resting.
- Nearby: while paused (stealthed, mounted or resting), the first row now says so, for example "Paused: stealthed. Invites still work.", in the same style as cast results. It shows whether or not the title bar is hidden, and the title bar keeps its usual count.

Thanks to bruinsfan825 (PvP realms) and user_vvl9721yymgwdslx85417 (stealth) for reporting these.

---

# BuffTap 1.22.1

### Fix
- Nearby: players with nothing to cast show the small grey dash on the right of their row again. 1.22.0 removed it by mistake.

---

# BuffTap 1.22.0

### Resurrection (new)
- Priests, Paladins and Shamans: when a group member is dead (not yet released) and you are out of combat, your binding offers your highest known Resurrection, Redemption or Ancestral Spirit on them. A dead player you target outside your group is offered too.
- Druids can turn on "Also use Rebirth" (off by default, since it has a long cooldown and a reagent).
- Players who have released their spirit, are offline, or are already being resurrected by someone else are skipped.
- Settings are on the Cleanse page, now called "Cleanse & revive": Offer resurrection, Your group, Your target and (Druids) Also use Rebirth.
- Nearby players can't be resurrected: the game removes nameplates from dead players, so they never appear in the Nearby list.

### Smaller changes
- The cleanse sound is now chosen with the other sounds under Customization > Binding & sound; the Cleanse & revive page has a "Sound settings" button that goes straight there. "Border colour by type" moved into What to remove, and the Never cleanse list shows more entries.
- The cleanse alert now uses Warm bell, which sounds more like a warning. This applies once to every character; you can pick another sound afterwards.
- New characters start with these sounds: Cleansing wash for buff reminders, Glass chime for supplies, Harp arpeggio for camping, Warm bell for cleansing and Happy hello for friends. Existing characters keep their other choices.
- Customization > Binding & sound: the buff reminder position now sits inside the Quick access card, so the page no longer overlaps.

### Friend and guildmate alert (new, off by default)
- Turn on "Alert me when a friend or guildmate appears in Nearby" under Customization > Binding & sound. The first time a friend or guild member shows up in your Nearby list, BuffTap plays the new "Happy hello" sound (a bouncy kalimba "hey there", level-matched to the other BuffTap sounds; any sound can be chosen as the Friend sound) and their row glows briefly in blue for a friend or green for a guild member.
- Two more new BuffTap sounds come with it, usable for any alert: "Twin bells" (a bright, cheerful ding-ding) and "Playful marimba".
- Separate Friends and Guild switches. It works whether or not the heart and shield name tags are shown.
- At most once per player per hour and one alert every 20 seconds; never in combat, in instances or for people in your group; quiet for the first seconds after a loading screen, so arriving in a busy guild hub doesn't set off a string of chimes.
- It uses the Nearby list, so it works wherever that list is active (with "Buff while resting" on, also in cities and inns). It has its own pacing, separate from the reminder sound's switch and minimum interval.

---

# BuffTap 1.21.2

### Mana reserve on WoW Forever
- The Nearby mana reserve never triggered on Forever: the game hides your current mana from addons (your maximum stays readable), so the reserve check could not compare anything and let every cast through, down to zero mana.
- When your exact mana is hidden, BuffTap now judges it from your own spells: it reads each rank's mana cost and asks the game which ones you can afford right now. A spell costing no more than the reserve that you can't afford means you are below it; one costing at least the reserve that you can afford means you are above it; in between, the middle of what is known decides. With many ranks (Healing Touch, Regrowth, heals, armors) it lands close to the reserve. When the exact value is readable it is still used.
- Once it is saving mana, Nearby waits until you are 5% above the reserve before offering again, so it doesn't flicker on and off.
- Nearby cleanses respect the reserve too.
- Full check-up: "Hide player names" now also hides players named in BuffTap's own status lines (last Nearby click, invitations, thanks) after they have walked away, and the Game line shows your class and interface number instead of "nil".
- The Full check-up's Nearby section shows the reserve, how your mana was read (exact or an estimated range) and whether it is saving mana.

### Tests
- 1888 Lua tests passed.

---

# BuffTap 1.21.1

### Who gets each buff (friendly targets and Nearby)
- Each single-target buff on the Target page has a Classes button that opens a class picker with class colours. The choice applies to friendly targets and Nearby players alike; party and raid keep their own class filters on the Groups page.
- Defaults are unchanged except one fix: Arcane Intellect and Divine Spirit are no longer offered to Warriors and Rogues you target yourself (Nearby already skipped them). Thorns now defaults to Warrior, Rogue, Paladin and Druid, in groups too. A target you click still gets other buffs whatever the class, until you choose classes.
- The first change in the picker saves every class, starting from what the picker shows, so targets and Nearby follow the same list from then on. "Use defaults" clears it. Choices save as you click, and the picker has a Done button.
- Blessings keep their own class choices.

### Nearby cleansing shows in the Nearby window
- With "Nearby players" on in Cleanse, a stranger with a debuff could put a cleanse on your binding while the main icon stayed hidden (Nearby casts never show it) and the Nearby window, which only listed buff needs, showed nothing. Nearby rows now include the cleanse as their first icon, and clicking the row casts it.
- Players who need a cleanse sort to the top of the window. Their row gets a faint tint and a left bar in the debuff's colour, and the cleanse icon has a border in that colour. The tooltip reads "Click: cleanse <debuff>".
- Nearby cleanses stay silent, like Nearby buffs.

### Nearby page
- New "Hold back short buffs, like Thorns" (off by default): in cities and inns, Nearby doesn't offer buffs of ten minutes or less (Thorns, Dampen and Amplify Magic, Fear Ward, Shadow Protection, single blessings, Water Breathing and Walking, Unending Breath, Detect Invisibility). Longer buffs are still offered.
- Player list rearranged: who and when you buff on the left (Offer nearby buffs, Buff while resting, Hold back short buffs, invite buttons), how the list looks on the right (Show all, Show full names, Show level, Mark friends and guild members, Mana reserve). "Open window" moved to the page header next to "Buff requests".

### Nearby cast results
- After you buff or cleanse a Nearby player (row click or binding), their row shows the result until the global cooldown from that cast ends (1.5 seconds when the game doesn't say): green with a tick and "<buff>: done" (or "Cleansed: <debuff>"), or red with a cross and the game's reason, such as out of range. Then the row clears, shows their next buff, or comes back so you can try again.
- The result covers the whole row: the player's name, class icon, buff icons and tags hide while it shows and come back afterwards.
- While a cast is pending or its result shows, the list holds still, so the row doesn't move away in busy places.
- A failed row stays clickable: clicking it retries at once, even after an out of range or line of sight error that would otherwise skip that player for a few seconds.
- A Nearby cleanse cast with your binding no longer plays the cleanse sound for that player while the cast briefly targets them.
- Only a cast of that spell in the next 2 seconds counts. The text shortens and then shrinks to fit narrow windows and long names like Greater Blessing of Wisdom.
- On by default; Customization > Nearby window > "Show whether each cast worked" turns it off.

### Status lights
- The Nearby light turns red when Nearby is on but friendly nameplates are off, with a tooltip pointing to Shift+V.

### Diagnostics
- "Copy for a report" is now "Full check-up": game and character, Diagnostics, Debug, Nearby, Supplies and your settings import string in one box to copy. Also /bt checkup. The names on your blacklist are left out of it (only how many there are), since bug reports are often posted publicly; Export settings still includes them.

### Customization page
- The right column (Icon, Preview, Effect) no longer runs past the bottom of the page onto the status bar. The Icon and Preview cards are a little more compact, and the preview icon tops out at 72 pixels.

### Tests
- 1878 Lua tests passed.

---

# BuffTap 1.21.0

1.21.0 also includes everything from the unreleased 1.20.1 build, listed below the new features.

### Cleansing (new)
- New Cleanse page, right after My buffs in the menu. Off by default. Classes with nothing to remove (Warriors, Rogues, Hunters, Warlocks) don't see it.
- BuffTap reads debuffs with their type (Magic, Curse, Poison, Disease), stacks and time left, and puts the right removal spell on the reminder, out of combat only. You still click or press your binding. A due cleanse comes before buffs.
- Spells: Druid Remove Curse, Cure Poison, Abolish Poison; Mage Remove Lesser Curse; Priest Dispel Magic, Cure Disease, Abolish Disease; Paladin Purify and Cleanse; Shaman Cure Poison and Cure Disease.
- Abolish Poison and Abolish Disease are chosen when the debuff has 2 or more stacks, when several of that type are on the same player, or when it will last more than about 8 seconds. A single short one gets the plain cure. If Abolish is already ticking on that player, BuffTap waits for it. "Prefer Abolish" can be turned off.
- Who: you, then your group, your friendly target, then Nearby players (option, off by default; uses the same safety rules as Nearby buffing, including PvP protection and the blacklist).
- Debuffs with under 3 seconds left are skipped.
- Never cleanse list, shared by all your characters: type a name on the Cleanse page, or right-click a cleanse reminder to add its debuff. A built-in list (starting with Naxxramas' Mutating Injection) is included.
- Cleanse reminders read "Cleanse: <debuff>" with the stack count, play their own sound (new "Cleansing wash", a rising airy shimmer with a bright two-note sparkle; any sound can be chosen on the Cleanse page) and get a border in the debuff colour (blue Magic, purple Curse, green Poison, brown Disease; can be turned off).
- The click checks again that the debuff is still there, the spell is usable and the player is in range.
- The Never cleanse list shows each debuff's icon and name with a Remove button. Built-in entries can be removed too if you really want to cleanse them, and "Restore built-in entries" brings them back.

### Settings window
- Status lights in the sidebar: a green light when a page's feature is on, a hollow ring when it is off (My buffs, Cleanse, Groups, Target, Nearby, Consumables, Camping, Weapons). Hover for "Turned on" or "Turned off".
- Blacklist moved down with the settings-only pages (Customization, Helpers, Profiles, Diagnostics, Patch notes).

### Weapons and consumables
- Weapon menus show the oil, stone or poison's own icon even when none are in your bags, instead of a question mark.
- Consumables show the item's own icon when none are in your bags, instead of a question mark.
- Weapons page: the status line no longer runs under the Retry reminders button.

### Nearby
- Hide the title bar until the mouse is over the window (Customization > Nearby window > Title bar), with an option to keep the hairline. Off by default.
- New "Buff while resting" option on the Nearby page: Nearby keeps working in cities and inns while your own reminders still pause. In the all players view while resting or mounted the list is kept and the count shows why buffing is paused.
- Fix: the mana reserve didn't notice when your mana crossed it, so buffs kept being offered below the reserve.
- All players view: once nobody needs a buff, friends and guild members are listed first, so they stay in the visible rows. Players who need a buff still come first.
- First-time setup turns on every Nearby option except buff requests. Existing settings are not changed.

### Camping
- Camp text wraps instead of being cut off, and the bag line shows whenever you have sleeping bag stacks.

### Nearby guide and fonts
- The Nearby guide (Nearby page and first-time introduction) is redrawn to look like the real Nearby window: header with count, people icon, lock and close, gold-edged class and buff icons, levels before names, and the gold row your binding buffs next. Numbered markers point at each part, with a numbered key in two groups: Buttons (invite, ask to join, ask for a buff, all players view) and On each row (needs your buff, nothing needed), plus name tags in a two-by-two grid. It says "press your BuffTap binding" instead of naming a key.
- The first-time introduction is wider to fit the new guide. The Nearby page note about nameplates and window options moved into the guide.
- Font menus (Nearby window font, buff and camp reminder fonts) show each font name in its own font, and the box shows your current choice in its font, also while hovering.

### Fixes from a full code review
- Combat safety: Nearby rows clear their cast the moment combat starts, so the separate Nearby key can never cast a stale buff in combat.
- Nearby right-click menu and blacklist use the full name (first name and surname), so blacklisting one "Bob" no longer blocks every Bob. Entries typed with a first name only still match by first name.
- "Hide player names" in Diagnostics reports also hides surnames, and only replaces whole words.
- The Nearby list is found again after combat on clients where nameplates expose their unit only as a field.
- Nearby works out group members once per update instead of once per player, which is much lighter in raids.
- Underwater buffs: after a /reload while underwater, BuffTap reads the running breath timer instead of waiting for it to restart.
- Pets: Arcane Intellect and Divine Spirit are only offered to pets that use mana (Thorns still is). Pet buff changes are noticed straight away when pet buffing is on.
- Party and Raid per-buff timing kept values only from 15 s to 3 minutes; it now keeps When gone up to 10 minutes like Solo. /bt rebuff uses the same range.
- /bt group, /bt smartgroup, /bt groupneed and /bt groups now change the active Party or Raid setup instead of settings that setup ignores.
- Consumables: an item cooldown reported as 1/0 instead of true/false is accepted, and items whose spell data loads late are requested again instead of staying unusable until /reload.
- Cross-class import keeps your class's own supplies (poisons, stones) and only brings over food, drink and coatings.
- Deleting a profile other characters use: the warning now says they go back to their own character settings at their next login, which is what happens.
- Settings window: the window scale applies when you let go of the slider instead of rescaling under the mouse; colour and scale changes, and bag or item-data bursts, no longer rebuild the window on every tick; an open dropdown is no longer closed by a bag change.
- The camp reminder updates again when the settings window closes, and it no longer schedules work during combat.
- A second "Click again to confirm" within four seconds of leaving a page now works.
- Changing the main key to one used by the Nearby key rebinds Nearby straight away.
- The urgency colour no longer restarts its timer on every refresh.
- Searchable lists (sounds) highlight the current choice.
- Em dashes removed from interface text in all languages.

### Tests
- 1838 Lua tests passed (full release suite, 0 failures).

---

# BuffTap 1.20.0

- Fix: the reminder could pop up (and play its sound) right after login or a loading screen, before the game had reported your buffs. BuffTap now waits 4 seconds after loading, then checks once.
- Smarter default timing: buffs under 2 minutes (such as Nature's Grasp) remind when they wear off, and buffs of 45 minutes or more refresh 5 minutes early. Food now reminds 1 minute before it ends (was 5), flasks 5 minutes (was 10) and Elixir of Ferocity 1 minute (was 3). The same rules apply in party and raid, and short buffs also wait until they wear off on friendly targets and Nearby players. Timing you set yourself is kept.
- Party and raid buffing is on by default. This update turns it on once for every character; turning it off on the Groups page afterwards sticks.
- Right-click dismiss is on by default for new characters and lasts 10 minutes (new 10 minute choice). Existing characters keep their setting.
- Import from another class keeps everything except settings tied to that class's spells (buff choices, blessings, class tools) and says what was skipped.
- Four new icon effects for the buff and camp reminders: Shine (a light sweep), Ripple (an expanding ring), Bounce (a small hop) and Orbit (a small comet circling the icon). They run on their own, without the soft glow underneath. Two new options for the buff reminder: Urgency colour (amber in the last half of the refresh window, red once the buff is gone) and Flash once, then settle.
- Clearer status when nothing needs doing: "All your buffs are up", with a note when no players are nearby or nearby players already have your buffs, and a separate message when a buff is due but the player is out of range.
- The live status line moved from the header to the bottom bar of the settings window, so it is no longer cut off. The old "save immediately" note there is gone.
- The Buffs page is now called My buffs, with a shorter description.
- Profile lists show each profile in its class colour with the class in brackets when all of its characters share a class.
- "Move buff reminder" and "Move camping reminder" now open the same Move BuffTap frames mode and return to the tab you came from. The export and import window, the Done bar and the Nearby right-click menu use the settings window's styling.
- Customization > Binding & sound: "Move BuffTap frames" shows the buff reminder, Nearby and camp movers with a Done button, without opening Blizzard's Edit Mode.
- Setup: new recommendations (party and raid buffing, right-click dismiss) and an updated "Worth knowing" page covering the blacklist, the Nearby key, Mana reserve, ready check top-ups, export and import, and the smart underwater buffs. The Buffs page labels breathing buffs and Aquatic Form "Reminds when underwater".
- Page headers: the page switch sits at the top right with its label first and the switch at the right edge, and shortcuts such as Customize look sit right below it with the same right edge, on every page. More space between the header text and the line under it. Dropdown lists match their box width and show five rows.
- Groups page: "Use group spells automatically", "Buff pets" and "Top up at ready checks" sit inside the Shared group settings box.
- Customization > Buff reminder: "Show icon" is the first row of the Icon box, and the preview note is centred.
- Diagnostics: the report box is taller, so most reports fit without scrolling.
- Profiles: any profile except the active one can be deleted. If other characters (including deleted ones) still use it, the confirmation says how many, and they start a fresh profile at their next login.
- Timing sliders on My buffs and Target show the timing a buff really gets when you have not set your own, for example 5 minutes for hour-long buffs and "When gone" for short ones. Your own timing can now range from "When gone" up to 10 minutes. BuffTap learns each buff's length the first time it sees it.

- Blacklist page (in the menu under Nearby): never offer buffs or invites to players you name, whole guilds, or anyone on your ignore list (on by default). Add by typing a name, from your target, or by right-clicking a name in the Nearby window. Guild names must match exactly, including accents and special characters. Rules: apply to players you target yourself (on by default) and optionally ignore the blacklist in dungeons and raids. Your own group is never affected.
- Nearby window name tags, at the right end of the name next to the buffs: a blue heart for friends (character or Battle.net), a green shield for your guild, a red flag for PvP-flagged players (shown even with PvP protection off, since buffing them flags you; faded when their status can't be read) and a red crossed circle for blacklisted players. The buff icon or dash keeps its own place, and the dash is now centred like the icons. In the buff-only view, the counter notes how many were left out for PvP or the blacklist. Hover a row for details. Turn off friend and guild tags on the Nearby page.
- The Nearby window's people toggle has a new round-headed icon (same size).
- Right-click a blacklisted name in the Nearby window to remove the player or their guild from the blacklist.
- Fix: the Nearby buff request button could show for a player with nothing to request (for example a blacklisted player, or one whose information was not ready yet).
- Nearby window: right-click a name to whisper, invite, add to your ignore list, or blacklist the player or their guild.
- Optional Nearby key (Customization > Binding & sound): a second key that buffs the top player in the Nearby window. With it set, your main key covers only you and your group.
- Mana reserve (Nearby page, a slider from 0 to 50%; 0 is off): pause buffs for players outside your group while your mana is below that level. Your own and your group's buffs are unaffected. The status shows why it is waiting.
- Ready check top-up (Groups page, on by default): during a ready check, buffs with less than half their time left count as missing.
- Long buffs (20 minutes or more) top up a little earlier inside dungeons and raids: at 10% of their duration, up to 5 minutes.
- Consumables: new "Only in dungeons and raids" option next to "Pause while resting".
- Dismiss a reminder for now: choose until zone change (as before), 5, 15 or 30 minutes.
- Buff pets (Groups page, off by default): single-target buffs such as Mark of the Wild for your pet and your group's pets. Blessings and group spells stay with players.
- Solo thanks: optional short random delay before the emote.
- Unending Breath and Water Breathing only remind for you, your group and Nearby while the breath timer is running. A friendly player you target yourself can get them any time. Druids can turn on an Aquatic Form reminder for the same moment (Buffs page, off by default).
- Profiles page: export your settings as a text string and import them on another character or account. Buff settings only import onto the same class.
- Diagnostics: capture the Debug, Status, Nearby and Supplies reports on the page instead of in chat, and "Copy for a report" selects everything for Ctrl+C. Player names are hidden by default.
- When reminders stop because the game is not sharing buff information (some battlegrounds), BuffTap says so once per zone. Turn it off on the Diagnostics page.
- Settings window: "Customize look" sits in the header on Buffs, Consumables, Weapons and Camping; retry and reset buttons sit at the bottom right; the Helpers page has more room; Export and Import sit in a Share settings box on Profiles; the Supplies view no longer leaves an empty gap; the header status uses smaller text so it is not cut off; patch notes scroll in smaller steps; Mana reserve replaces "Buff others at".

- New smooth icons for the Nearby invite (+) and request to join (arrow) buttons, also used in the Nearby guide.
- Nearby window options (size, rows, width, background, button side, text and position) moved to a new Customization > Nearby window tab. The Nearby page now shows the Nearby guide in its place, updated with the name tags and with more space between its paragraphs; the separate "How Nearby works" button is gone.
- Nearby text options: font, size and outline, under Customization > Nearby window. The font list now has all four game fonts (Friz Quadrata, Arial Narrow, Morpheus, Skurri) plus any font registered through SharedMedia. A SharedMedia font that is later uninstalled falls back to the game font. The BuffTap title and the counter use the same font and outline, capped at 13 px so they fit the header. Rows grow to fit larger text. Restore window defaults resets them.
- New "Show level" option on the Nearby page shows each player's level before their name, for example (28) Bob Loblaw. Off by default; players too high to read show (??).
- Forever is now recognised by its game type instead of its version number, so solo thanks keeps writing names correctly after future Forever patches.

---

# BuffTap 1.19.3

- The Nearby window now sits under interface windows such as professions and bags instead of covering them. A new "Keep above other windows" option on the Nearby page restores the old behaviour.
- Fix: the Nearby window jumped away from where you dropped it when its scale was not 100%. Its position is now saved in screen units, so it also stays centred when you change the scale. Edit Mode uses the same fix.

---

# BuffTap 1.19.2

Release summary. Internal builds 1.19.2-beta1 to beta8 are listed below.

- One-time setup for each character, shown after any login cinematic and reopened with /bufftap setup: "Set me up" or "Leave me alone", recommended settings that only change what you haven't touched, and copying settings from another character.
- Class presets: Paladin blessing plan (Kings first once learned, Wisdom for Priests, Druids, Shamans and healers), Druid Thorns on tanks, optional Fear Ward on tanks, Shaman caster or healer imbue, and class readiness for Hunters, Warlocks and Paladins.
- Smarter built-in defaults for every class: situational buffs such as Dampen Magic, Amplify Magic and Shadow Protection stay off, Arcane Intellect and Divine Spirit go to mana users, and buff requests fit your class.
- Nearby guide on first use: a preview of the window with the invite, join and request buttons explained, quick choices, and a button to turn on friendly nameplates. The setup explains why Nearby helps your class.
- Nearby shows full player names by default, with a "Show full names" option.
- BuffTap's own sounds for supplies (Glass chime) and camp (Warm bell), with a separate camp sound setting.
- Edit Mode now also moves the Nearby window and the camp reminder.
- Reset and clear buttons ask for a second click.
- Fixes: the camp reminder preview offset, see-through dropdowns, and the old welcome card appearing after setup.

---

# BuffTap 1.19.2-beta8

Internal build. Not published.

- Paladin setup plan puts Kings first once it is learned: Kings for Warriors, Rogues, Hunters, Mages, Warlocks, Paladins and tanks; Wisdom for Priests, Druids, Shamans and healers. Before Kings, Might for physical classes and Wisdom for mana users.

---

# BuffTap 1.19.2-beta7

Internal build. Not published.

- Edit Mode now also moves the Nearby window (when Nearby is on) and the camp reminder icon (when the camp reminder is on), using placeholders so you can place them anytime outside combat.
- Setup: the Nearby offer now explains the benefit for your class (non-buffers get invites and buff requests) and opens the guide first; Nearby turns on from there.

---

# BuffTap 1.19.2-beta6

Internal build. Not published.

One-time setup additions:
- Copy settings from another character (alts), including buff and class settings when the source is the same class.
- Change binding and Customize reminders buttons on the last page; an optional Modern square icon choice.
- Shaman: choose caster (Flametongue) or healer (Flametongue and Water Shield); melee keeps Windfury.
- Tips for roles (Mark target role, Guess tanks from stance) and the minimap icon's quick controls.
- The Nearby guide offers to turn on friendly nameplates when they are off.

---

# BuffTap 1.19.2-beta5

Internal build. Not published.

- Nearby introduction: the first time you turn Nearby on (from the setup, the settings or the minimap), a short guide shows a drawn example of the window and explains the + invite, the blue arrow (ask to join) and the buff request tile. Quick choices turn on party invites, buff requests and the all-players view. Reopen it with "How Nearby works" on the Nearby page. Players who already use Nearby are not interrupted.

---

# BuffTap 1.19.2-beta4

Internal build. Not published.

Buffing defaults reviewed class by class, so new characters work well without setup:
- Situational buffs are no longer offered to friendly targets unless you allow them: Dampen and Amplify Magic, Shadow Protection, Fear Ward, Water Breathing and Walking, Unending Breath, Detect Invisibility.
- Arcane Intellect and Divine Spirit go to mana users by default (not Warriors or Rogues), in groups and to nearby players. Your own class choices still win.
- Paladins without Blessing of Kings maintain Blessing of Might by default; with Kings, Kings only.
- Low-level fallbacks are on: Rockbiter Weapon until Windfury, Aspect of the Monkey until Hawk.
- The one-time setup no longer needs Mage, Priest or Shaman presets for these; it keeps Thorns on tanks, the Paladin blessing plan, optional Fear Ward on tanks and class readiness.

---

# BuffTap 1.19.2-beta3

Internal build. Not published.

- Fix: the one-time setup now appears on its own for new characters. A new character's intro cinematic hid it and that counted as "Leave me alone"; only an explicit choice (or the X button) finishes it now, and it waits while the UI is hidden.
- The setup replaces the old first-use card; its "how to buff" tip with your binding is on the last page.
- Supply alerts now default to Glass chime and camp alerts to Warm bell. Alerts still on the old default (Ding) switch once.
- Buff requests default to what helps your class: no Blessing of Might for casters, no Arcane Intellect or Divine Spirit for Warriors and Rogues. Your own ticks still win.
- Situational buffs stay opt-in: Shadow Protection is no longer requested by default, and the Priest Fear Ward setup is listed as optional rather than preselected.
- The one-time setup points out Class readiness for Hunters, Warlocks and Paladins and offers to turn on the pet, Healthstone, Soulstone or Oath reminders.

---

# BuffTap 1.19.2-beta2

Internal build. Not published.

- One-time setup: class presets for every class, each offered only when you have not set it up yourself:
  - Paladin: a full blessing plan for party and raid (Might for Warriors, Rogues and Hunters; Wisdom for casters; Kings for Druids, Shamans and Paladins when known), plus Kings (or Might) for tanks and Wisdom for healers.
  - Druid: Thorns on tanks. Mage: Arcane Intellect for mana users only. Priest: Divine Spirit for mana users only, and Fear Ward on tanks when known.
  - Shaman: Rockbiter Weapon until Windfury is learned.
  - Warrior, Hunter, Warlock and Rogue defaults already match the recommendation; the setup says so.

---

# BuffTap 1.19.2-beta1

Internal build. Not published.

- One-time setup: new players get a short guided setup; existing players see it once after updating. "Leave me alone" changes nothing. "Set me up" lists recommended settings (alert sounds, BuffTap chime, solo thanks, pause while resting, PvP protection, stop repeated stronger-buff errors, class-colour highlight) and only preselects ones you never changed. Class setups: Thorns on tanks (Druid), Arcane Intellect and Divine Spirit for mana users only (Mage, Priest). Points out Nearby and offers to turn it on. Reopen any time with /bufftap setup.
- Camp reminder has its own sound (default: Warm bell).
- Nearby shows full names (first name and surname) by default, with an option for first names only. The default width grows from 210 to 240 px once.
- New installs use the class colour as the highlight colour.
- Fix: the camp preview card is no longer offset from the cards above and below it.

---

# BuffTap 1.19.1


- BuffTap's own alert sounds: Marimba rise (the new reminder default), Glass chime, Warm bell and Harp arpeggio. Original recordings, about 9 KB each.
- Existing reminders using the old default switch to Marimba rise once; Ding stays available as "Ding (game)". The supply alert keeps Ding so the two alerts stay distinct.
- The sounds are registered with SharedMedia whenever another addon provides it, so other addons can use them too.
- Fix: dropdown menus on some settings pages were see-through and could sit under nearby controls.

---

# BuffTap 1.19.0

Release summary. Internal builds 1.19.0-beta1 to beta3 are listed below.

- Roles: each party/raid buff can go By class, to Tanks or to Healers. Roles come from your mark, the group role, the raid Main Tank, or optionally a tanking stance or form.
- Paladin blessings: separate Tank and Healer choices per class.
- Nearby: request a missing class buff from a passing player (one whisper per click, three-minute cooldown); request to join a player's group when the client offers it; invite and request buttons on the left or right.
- Reminder icon: Classic or Modern square style, label placement, rebuff countdown sweep, greyed out-of-range reminder.
- Helpers fits on one page with Solo thanks at the top; thanks can continue while resting.
- Camp setup tray uses the settings theme; Customize look shortcuts; accent colour swatch; Nearby hairline follows the accent colour.
- Destructive buttons need a second click to confirm.
- Fixes: camp effect dropdowns, target refresh field showing "00", settings window shadow gap, group-count badge character, header seams, font fallback.

---

# BuffTap 1.19.0-beta3

Internal build. Not published. No test suites run.

- Helpers page no longer scrolls. Solo thanks and Conveniences share the top row, Buff requests and Tracking follow, and Class readiness fills the space below for Warlocks, Hunters and Paladins. Restore reminders and View discovery report moved to the page header. Longer explanations moved into tooltips.
- Header banner: the artwork's dark backdrop is now transparent, so it blends into the window instead of looking pasted in.
- Groups: the selected buff's settings no longer draw a second panel inside the card (fixes the offset double border).
- Nearby: new Invite and request buttons setting (Left side or Right side), under Nearby > Window appearance.
- Nearby: Request to join now shows a bold blue arrow on the same tile as the invite plus (replaces the hard-to-see teal glyph).
- Customization: the reminder editor's right column is now Icon, a more compact Preview, then Effect, so both columns end level.
- Fixes: camp reminder Effect, colour and speed dropdowns now open in Customization (their menus stayed on the hidden Camping page); an unavailable unit-name font is no longer mistaken for the combat-number font.
- Destructive buttons need a second click within four seconds ("Click again to confirm"): Clear binding, Reset look, Reset camp look, Reset buffs, Reset target settings, Restore window defaults.
- Nearby: the header hairline follows your accent colour.
- Customization: the camp preview card lines up with the Icon and Effect cards; the settings header no longer shows faint seams at its sides.
- Visual pass:
  - Customize look buttons sit on the header line, left of the switch on Consumables and Weapons, so they no longer collide with the switch or with "Use Solo settings".
  - Target: sections start directly under the header, matching other pages.
  - Nearby: appearance slider tracks line up; the card fits its two-line note.
  - Camping: Setup & appearance card fits its content.
  - Profiles: the copy card shrinks when same-class copy options are hidden, removing the empty gap.
  - Helpers: buff request choices use three even columns (long names no longer collide); the message field uses the standard text size.

---

# BuffTap 1.19.0-beta2

Internal build. Not published. No test suites run.

- Roles simplified: each buff has "Who gets this buff": By class, Tanks or Healers. Tanks/Healers give the buff to every player with that role whatever the class; the class checkboxes are dimmed and unused. "Everyone except tanks" removed.
- Modern icon: crisp dark edge only (accent hairline removed).
- Helpers page rebuilt as a scrolling stack of evenly spaced sections (Solo thanks, buff requests, conveniences, class readiness, tracking, actions). Fixes overlapping sections.
- Request to join: availability now follows the client's invite logic (GetDisplayedInviteType), with a fallback for grouped players.

---

# BuffTap 1.19.0-beta1

Internal build. Not published. No test suites run.

- Roles: party/raid buffs can target Everyone, Tanks only, Healers only or Everyone except tanks. Roles come from a BuffTap mark, the group role, the raid Main Tank, then optionally a tanking stance or form (off by default).
- Paladin blessings: per-class Tank and Healer choices between player exceptions and class choices; mixed choices use single blessings for that class.
- Nearby: Request to join for grouped players when the client offers it; optional buff requests (whisper on click, three-minute cooldown per player) configured in Helpers.
- Reminder icon: Classic or Modern square style (buff and camp reminders), label placement, rebuff countdown sweep, greyed out-of-range reminder (display only).
- Helpers: Solo thanks moved to the top with a larger card; Keep thanking while resting.
- Camp setup tray uses the settings theme. Customize look shortcuts on Buffs, Consumables and Weapons. Accent colour swatch.
- Fixes: target refresh value field showed "00" for four-digit values; light gap under the settings window shadow; group-count badge showed a garbled character; gold button text is now bold without a shadow.

---

# BuffTap 1.18.0

Release summary. Internal builds 1.18.0-beta1 to beta9 are listed below.

- Redesigned settings window: sidebar with icons, page headers, rounded controls, switches, Inter typeface, accent colour and window scale.
- Sliders show their units (sec, px, %, players) inside the value field; the range is in the tooltip.
- New: pause consumable and weapon reminders while resting (Consumables and Weapons pages).
- Reminder previews, Nearby appearance settings and in-game patch notes for the ten most recent versions.
- Fixed: undefined-global reads in group preference loading, consumable resolution and the item picker.
- `/bt reset` requires `/bt reset confirm`; the window and slash command share one reset path.
- Translated the missing settings text in deDE, frFR, esES and ptBR and removed unused translation keys.

---

# BuffTap 1.18.0-beta9

Internal build. Not published.

- Design pass: one type scale, 16 px card padding, collapsible patch notes, slider ranges moved to tooltips.
- Buffs rows: faint outline with hover highlight, unchecked rows dimmed, Default shown only for customized timing, read-only priority rank.
- Group thresholds are labelled in players. Long translated button labels step down a size instead of overflowing.
- No test suites run.

---

# BuffTap 1.18.0-beta8

Internal build. Not published.

- Implemented review items 1 to 10, the resting pause for consumables and weapons, slider units, and borderless list rows.
- No test suites run.

---

# BuffTap 1.18.0-beta7

Internal visual redesign build. Not published.

- Redesigned the settings window: rounded surfaces with a soft shadow, a header holding the banner, status and master switch, a full-height sidebar and a taller page area.
- New typeface for the settings window: Inter (SIL Open Font License), with Arial Narrow as a fallback.
- Rebuilt controls: rounded buttons with hover and pressed states, accent primary actions and red-outlined reset actions, on/off switches for settings, compact checkboxes for lists and grids, rounded fields and dropdowns, pill-shaped sliders and thin scrollbars.
- Page headers now show the page icon; section titles use consistent small capitals inside their boxes.
- Fixed stray value labels (for example "40 px", "100%", "5 sec" and duplicated slider values) and the overlapping "45 sec" text in buff rows.
- Fixed left-aligned button text, weapon checkboxes touching their section border, and profile buttons touching their box edges.
- Replaced the old yellow arrow buttons with matching chevrons.
- No settings, callbacks or saved data changed. No test suites run.

---

# BuffTap 1.18.0-beta6

Internal visual redesign build. Not published.

- Modernized the options window: flat dark surfaces, hairline borders and a single clean typeface throughout.
- New sidebar with matching line icons, an accent bar on the selected page and dimmed icons for the others.
- Open page headers with a large title and a divider, replacing the boxed title band.
- Redrawn controls: flat checkboxes with an accent fill, round slider thumbs, dropdown chevrons, flat text fields with an accent focus outline, and thin scrollbars.
- Customization sub-tabs use an underline style; Solo/Party/Raid switches use a segmented style.
- Added small generated interface textures (checkmark, chevron, slider thumb and twelve sidebar icons).
- No settings, callbacks or saved data changed. No test suites run.

---

# BuffTap 1.18.0-beta5

Internal visual correction build. Not published.

- Added separation between weapon application controls and the oils/stones section.
- Added bottom padding beneath label-visibility checkboxes in both reminder editors.
- Matched helper-card heights and checkbox insets; aligned solo-thanks and tracking captions.
- Inset the default rebuff controls and Reset buffs button from their section border.
- Retained ten versions of patch notes. No test suites run and no gameplay changes.

---

# BuffTap 1.18.0-beta4

Internal visual correction build. Not published.

- Matched gold borders across page frames, title bands, preview panels and section boxes.
- Preserved native page borders while replacing Nearby, Camping and Customization content.
- Aligned full-width section boxes and title insets, added missing section outlines, and matched slider fills to thumb centers.
- Removed the duplicate weapon description and improved the patch-history link's font and padding.
- Kept the ten-version patch history. No test suites run and no gameplay changes.

---

# BuffTap 1.18.0-beta3

Internal visual correction build. Not published.

- Applied the same four-sided border to shared title and section boxes.
- Kept each page border in place when positioning its content, so title areas stay inside the page frame.
- Used explicit Buffs/Weapons content references instead of relying on native child order.
- Expanded the in-game patch history from five to ten versions, using the existing release notes.
- No test suites run, as requested. No changes to buffing behavior or profile preferences.

---

# BuffTap 1.18.0-beta2

Internal visual correction build. Not published.

- Corrected the Patch notes panel background template so options initialization can finish and apply the shared headers and layouts.
- Kept pages and customization subpanels hidden until selected, preventing initial overlap.
- Kept native checkbox artwork at 24 x 24 instead of stretching it to label width.
- Removed the old slider track and thumb behind the new slider controls.
- Added a matching title-area background on every options page.
- Buffing logic, scanning, profiles and gameplay behavior are unchanged.

No test suites were run for this correction, as requested. Native in-game visual confirmation is still needed.

---

# BuffTap 1.18.0-beta1

Internal testing build. Not published.

## Consistent options

- Retained the BuffTap banner and vertical navigation, with matching page headings, section cards, spacing and action controls.
- Aligned Solo / Party / Raid editing controls across Buffs, Weapons and Consumables, and Party / Raid controls in Groups. Descriptions explain automatic application and inheritance in plain language.
- Standardized sliders with a numeric field on the left, immediate saving, keyboard entry, cancellation and focused-input protection.
- Kept precise buff-icon coordinates in Binding & sound.

## Appearance and previews

- Added separate Buff reminder and Camping reminder editors with live sample displays. Samples use the real icon effects and text styling without casting, changing targets or playing notification sounds.
- Grouped binding, sound and quick-access settings together.
- Added gold, class-colour and custom-hex interface accents, a colour picker where supported, window scale and a reduced-animation preference.
- Preserved warning colours and player-class colours. Dark custom accents are brightened for readable contrast.
- Moved Camping appearance into Customization with a direct shortcut from Camping.

## Nearby and patch notes

- Added Nearby scale, width, background-opacity, position-lock and visible-row controls. Choose 2–40 rows, limited by screen space; extra players remain available by scrolling.
- Kept a stable footprint when switching player-list views. Layout changes defer until out of combat and secure row payloads are cleared when hidden.
- Added Patch notes with five recent updates, short nontechnical explanations, contribution thanks and a copyable link to older history. An optional unread dot uses one shared seen-version marker.

## Compatibility

- New shared appearance preferences participate in named-profile copying. Class-specific buff, weapon, consumable and group preferences retain their existing behavior.
- Retained existing spell selection, PvP checks, aura protection, click validation and scanning logic.
- Uses the existing banner, icon assets and libraries; no new artwork pack or UI dependency.

---

# BuffTap 1.17.1

## Preferences for Solo, Party and Raid

- Added Solo, Party and Raid selectors directly to Buffs, Weapons and Consumables. You can prepare any setup while ungrouped; selecting a setup edits it without activating it.
- Solo is the baseline. Party and Raid independently inherit unchanged preferences. Changing one setting leaves the rest following Solo, and Use Solo settings restores inheritance for that section.
- Added separate five-player Party and Raid preferences to Groups for every class. Existing group settings are preserved in both before customization, with independent enablement, recipient filters and group-spell thresholds.
- Party shows simple party inclusion controls. Raid retains G1–G8 responsibility controls and per-buff group filters.
- Paladins retain separate blessing plans, class choices and player exceptions, with independent Party/Raid assignment enablement, Greater Blessing settings and thresholds. Explicit assignments remain authoritative.
- Context changes apply automatically out of combat. Changes during combat wait until combat ends, and a stale prepared action is cancelled before casting.
- Context preferences remain character-specific. Explicit same-class profile copying includes them; shared-only and cross-class copies do not import them.

## Corrections

- Corrected the weapon refresh slider's numeric value handling.
- Kept item labels, stock previews and timing controls matched to the setup being edited.
- Invalidated roster and Nearby selection caches when the active setup changes.

Weapon application and replacement permissions remain common explicit choices. Target preferences remain separate. Battlegrounds, arenas and unavailable group state use Solo buff/weapon/consumable preferences with the existing client restrictions intact.

---

# BuffTap 1.17.0

## Options and navigation

- Replaced the crowded horizontal tabs with an icon-led sidebar. All eleven pages remain directly accessible, with the same usable page area and no scrolling of the options window itself.
- Refined the dark surfaces, section cards, muted descriptions, selected navigation, selector arrow wells, menu selection highlights and text-field focus indicators. Native WoW action buttons and the existing banner remain in use.
- Grouped Profiles into clear active, create, copy and removal areas, preserving the existing create-from-current choice and confirmations.
- Removed the empty class-imbue area for classes that only use oils and stones, placing their hand checkboxes beside those choices. Class-specific imbue controls remain available where supported.
- Clarified Nearby instructions, including scrolling inside the window and using the buff binding after moving the pointer away. Configuration menus are opaque and clamped to the screen.
- Applied matching surfaces to onboarding, quick controls, item selection, assignment dialogs and camp setup. The Nearby player window keeps its established design.
- Added the current version to the options header, alongside the existing Diagnostics and debug version details.

## Camping and sleeping bag

- Added a separate Camping page and an optional, movable reminder for Camp Benefits and the sleeping bag's Well-Rested bonus. Track either benefit independently, including missing or expiring benefits away from a camp.
- Shows sleeping bag stacks and remaining duration alongside camp timing, with independent countdown and stack visibility. Live label timers reuse cached expiry information.
- Added warning thresholds, optional sound and snooze/resume controls. Camping stays separate from the regular buff queue and binding. Food reminders remain under Consumables.
- Added a compact setup tray for carried camping items and relevant profession recipes, using 39 verified recipe/item/use mappings across twelve professions. Carried items take precedence where appropriate.
- Item use rechecks the bag slot, spell, usability, cooldown and proximity before a click. Crafting opens the relevant profession first and requires another click to craft one item. Ground placement remains manual where required.

## Reminder customization

- Added soft glow, pulse, pixel border, sparkles and spell glow choices, with color and animation-speed options for both reminders. Corrected tinting so white and cyan retain their intended colors.
- Added font, pixel size, color, outline and text-spacing controls to regular Customization and Camping. Camp styling is independent of the regular reminder.
- Centered camp text beneath the icon and centered the Nearby invite plus independently of font bearings.
- Replaced ambiguous text defaults with the actual inherited game font/size where available. Outlines offer None, Thin and Thick; duplicate inherited choices are removed. Returning to the game font and size restores them correctly.
- General visual and camping preferences participate in named profiles. Temporary snoozes, inventory and profession knowledge are not copied.

## Catalog, helpers and Nearby

- Removed passive Omen of Clarity from selectable Druid buffs and corrected a Seal of Fury fallback rank level. Removed unused reagent entries for retired spells and verified catalog regeneration retains the supported spell and alternate-aura data.
- Added an opt-in Paladin Oath of Light helper for an explicitly assigned recipient, using the normal buff binding or click. Requires the talent. Its assignment remains character-specific and is available in explicit same-class profile copies.
- Added the opt-in Utility (selected) consumable family: Distilled Firewater, Winterfall Firewater, Dragonbreath Chili or Gift of Arthas. It maintains one selected preference and preserves a recognized existing utility effect until expiry.
- Fixed Nearby scrolling over player rows and invite controls, including when the configured buff binding uses the mouse wheel. The pointer must leave the Nearby window to use that wheel binding for buffing.

Existing preferences and profiles are preserved. Every cast, item use and craft still requires input. In-combat casting remains disabled. The prior Nearby allocation improvements and verified-recipient solo-thanks safeguards are retained.

# BuffTap 1.16.10

- Reduced temporary memory allocations and processing overhead while Nearby buffing is enabled, especially around larger groups of players.
- Avoided repeatedly rebuilding and sorting the same class buff list during a single refresh.
- Added short-lived reuse of unchanged Nearby buff checks, with invalidation when auras, player identity, spellbook data, or settings change.
- Preserved fresh pre-cast checks for buffs, recipient identity, PvP status, range, mana, and cooldowns.

Existing settings and profiles are preserved. Every buff cast still requires your click or binding. Combat casting remains disabled.

# BuffTap 1.16.9

- Fixed a solo-thanks path that could produce a general thank-you emote when the game could not resolve a caster by name.
- Added native GUID-to-unit lookup to recover a live buff provider where available. Automatic thanks now always requires a live recipient whose identity is checked immediately before the emote.
- When a provider is identified only by GUID/name, BuffTap skips the emote and reports that no live unit is available. It never changes your selected target or falls back to a general thank-you.

Existing settings and profiles are preserved. Every buff cast still requires your click or binding. Combat casting remains disabled.

# BuffTap 1.16.8

- Improved solo thanks with a verified aura-caster GUID fallback when the game does not provide a source unit. The provider can be resolved to a live player or a game-reported name without changing your target.
- Added safeguards against automatic thanks while stealthed, feigning death or chat-restricted, and excluded ignored players. Existing one-second spacing and the one-minute per-player cooldown are preserved.
- Added exact caster-GUID evidence to blessing ownership checks while retaining protection when ownership remains unknown.
- Improved cooldown validation to use public readiness information when timing values are hidden, and recover correctly when cooldowns change.
- Extended out-of-combat battleground self-buff checks to enabled Paladin seals and self-only Hunter aspects. Group-affecting aspects remain excluded, and hidden buff information is never treated as missing.
- Consolidated temporary failed-cast handling so Restore reminders clears the delay completely.
- Preserved unfinished numeric settings during refreshes and avoided unrelated options updates after bag changes.
- Reduced unnecessary aura scanning, clarified mana/cooldown status, improved debug information, and removed obsolete active settings and redundant lookups.

Existing settings and profiles are preserved. Every buff cast still requires your click or binding. Combat casting remains disabled. The client must provide readable identity and buff information; these changes do not bypass API restrictions.

# BuffTap 1.16.7

- Improved solo thanks by capturing the buff provider immediately when your helpful auras change, independently of the buff-selection cache.
- Solo thanks now accepts any helpful effect from another identifiable player, including short-duration effects, rather than a fixed spell list.
- Removed unnecessary eligibility checks that could prevent thanking a valid player. Improved full-name handling and rechecks the provider before directing an emote.
- Corrected reporting of the client emote result and added more specific debug reasons when the provider cannot be identified.
- Preserved one-second spacing between different players, the one-minute cooldown per player, and protections against duplicate or misdirected emotes.

Existing settings and profiles are preserved. Solo thanks remains limited to solo outdoor play outside combat. The game must expose the provider's identity; restricted or missing caster information cannot be recovered reliably.

# BuffTap 1.16.6

- Added a dedicated Nearby tab with independent controls for buffing, an optional all-players view, and party invitation shortcuts.
- Nearby players can remain listed after buffing. Buff candidates appear first, with stable arrival order, missing-buff icons and subdued inactive rows. Hovering keeps rows steady while you interact.
- Added compact party invite buttons beside players, or invite suggestions to the group leader when offered by the game. Available in either view; every invitation requires your click.
- Added a small grey/gold people icon to switch views and a queued-buff / nearby-player counter with tooltips.
- Kept a fixed-size five-row window with a scrollbar for up to 40 detected players. Invite buttons sit on the left and remain within screen limits.
- Current group members appear only while an eligible group-configured buff is queued. Strangers use Target preferences. New Nearby preferences participate in shared profiles.
- Improved Diagnostics with a contained scrolling report, clearer spacing and controls, and complete Nearby debug output. Fixed stale Nearby counts and removed redundant event handling.

Existing settings and profiles are preserved. Friendly player nameplates are required for Nearby. Every cast requires your click or binding, and combat casting remains disabled.

# BuffTap 1.16.5

- Improved solo-thanks detection and recovery from incomplete aura data. Tracks identifiable buff applications, replacements and refreshes, with brief retries for delayed caster information.
- Thanks different providers one second apart, with a one-minute cooldown per player. Short bursts are queued and duplicate providers are coalesced.
- Discards queued thanks when conditions change and verifies the caster before sending. Debug and Diagnostics include thanks status.
- Corrected Mark of the Wild rank selection for lower-level recipients using the ten-level allowance. Other spell families retain their existing rank rules.
- Clarified the unlearned group-spell label to explicitly name Gift of the Wild.

Existing settings and profiles are preserved. Combat casting remains disabled.

# BuffTap 1.16.4

- Nearby now detects changes to PvP flags and recipient combat state without movement. Unsafe recipients are removed even while a row is hovered, and rejected binding attempts refresh the next selection.
- Confirmed range and line-of-sight cast failures temporarily skip that recipient and spell for ten seconds, then retry automatically. Mana, cooldown and unrelated errors do not delay recipients. Failed rows do not remain stuck under the cursor.
- Added Soul Link's pet-applied aura (25228) to detection, including BG self checks. The cast spell remains 19028; restricted aura data still counts as unknown.
- Uses existing settings and profiles. No new settings or migration.


# BuffTap 1.16.3

- Added a battleground self-buff fallback while out of combat. Enabled self-castable class buffs are checked individually when normal aura scanning is restricted.
- Only verified missing self buffs are offered. Hidden or unreadable data is never treated as a missing buff. Existing blessings and related group-buff coverage are preserved.
- Rechecks buff state before casting and uses existing buff preferences and profiles. No profile migration is required.
- Debug output identifies BG self-only mode and unavailable self-buff information.
- Buffing other players remains unavailable while BG aura restrictions prevent verification. In-combat casting remains disabled.

BG self-buff support still needs live testing. Some spells may remain restricted. If a missing self buff is not offered while out of combat, please provide /bt debug output from inside the battleground.

# BuffTap 1.16.2

- Fixed corrupted punctuation in group spell labels and other options text.
- Fixed the Nearby window reopening after clicking its close button. Nearby still hides automatically during combat.

# BuffTap 1.16.1

- Retired Salvation, Mass Salvation and the Blessing of Light family from BuffTap. Removed Salvation options.
- Saved fixed assignments for retired blessings become Skip. Priority lists retain their remaining spells in order.
- Corrected the Righteous Fury fallback training level to 10 and Elixir of Wisdom's picker text to 3 Intellect for 30 minutes.
- WoW Forever interface remains 16001.

# BuffTap 1.16.0

## Nearby player buffing

- Optional compact Nearby window lists eligible nearby players with class-coloured names and missing-buff icons. Click a name or use your existing buff binding to apply the next buff.
- Friendly player nameplates must be enabled, normally with Shift+V. Enable it in the Target tab, or Shift-left-click the minimap icon to toggle Nearby. The feature starts disabled and follows your Target preferences.
- Movable, lockable window with stable rows and a scrollbar. Nearby casts restore your previous target and keep reminder sounds and the normal reminder icon quiet.
- Nearby skips players in combat. PvP protection also skips flagged or unreadable recipients. Every cast requires player input and remains out of combat.

## Reliability and clarity

- Keeps verified missing buffs visible but disarmed during cooldown, preventing the Nearby list from emptying after each cast.
- Refreshes the cast recipient's aura data after normal and nearby buffs, improving follow-up detection for spells such as Thorns.
- Watches each missing spell's range separately, so secondary buffs can become available without manually selecting the player.
- Distinguishes insufficient mana from no missing nearby buffs.
- Automatically skips confirmed stronger-effect rejections for nearby buffing, allowing another missing buff or another recipient. Restore reminders clears these skips. The normal stronger-effect helper remains optional.

General Nearby preferences follow named profiles. Class and Target buff preferences retain their existing character-specific behaviour.

Validation: 1,184 automated mocked Lua 5.1 scenarios passed, plus Lua syntax and package integrity checks. Nearby has been tested in game during the private beta. Automated tests do not establish behaviour under every client restriction.

# 1.15.5

Added exact-instance filtered blessing ownership evidence, conservative partial-aura coverage, and suppression-aware blessing priorities. Unknown ownership, unreadable identities, explicit assignments and own blessings remain protected.

Added default-on profile-aware PvP protection, 10-second failed-recipient retries, and explicit restricted-data/safety diagnostics. Group casts check affected members and retain safe single-target alternatives.

# 1.15.4

Improved friendly-target diagnostic reasons and bounded late-data recovery. Fixed disabled-fallback target selection bypassing own-blessing protection. Unknown ownership remains fail-closed.

# 1.15.3

Added a profile-aware Show reminder button toggle. Hidden mode preserves the buffing binding and optional audio without an invisible mouse-interactive area.

# BuffTap 1.15.2

Prepared for local in-game testing. Not published.

- Paladin Groups now opens with Party setup, or Raid when already in a raid. Both views can be configured before joining a group.
- Party class assignments and raid defaults are separate. Raid groups can inherit defaults or use their own class assignments or one blessing for everyone.
- Same blessing for everyone hides and overrides saved class and player choices. Returning to By class restores those choices.
- Raid group buttons show blessing icons, class-assignment icon clusters, inherited defaults and excluded groups. Use raid defaults removes only that group's override.
- Class and player selectors retain spell/class icons; inherited choices show the selected blessing instead of a generic settings icon. Player exceptions are highlighted when present.
- Greater Blessings still require agreement across the full affected class, including other raid groups. Conflicts or exclusions use individual blessings. Casting thresholds are under Casting.
- Removed the redundant Other group buffs route from Paladins. Blessings, Salvation recipients and casting thresholds remain on their current dedicated controls. Other classes retain their simpler existing per-buff group controls. No whole-window scrolling or live-roster redesign was added.
- Fixed open player lists not updating after roster changes. Inventory updates now refresh each visible options/picker window once; unrelated item completions are ignored.
- Removed hidden class-inappropriate assignment controls, unused widgets, obsolete exclusive-Salvation branches and stale/repeated comments. Plan lookups no longer repeatedly normalize settings.
- Added a compact Buffs recipient filters window for inherited blessing filters, without restoring the old page.
- Fixed malformed non-Paladin profile validation and removed profile snapshot copies from ordinary options refreshes. Profiles still save on entry, profile operations and logout.
- Existing class choices migrate into independent party/raid plans. Old effective party exclusions are retained until explicitly enabled from Party setup, independently of later raid G1 changes. A former G1 class override becomes the party choice while the original raid defaults remain intact. Plans are not reset on reload.
- Profiles keep these plans character-specific. Shared-profile switching/copy/reset leaves them intact. Optional same-class copying includes both plans, priorities and subgroup overrides, using independent copies. Cross-class imports are rejected. Session player exceptions are not imported and party/raid exception choices are separate.
- Salvation and Mass Salvation remain separate from blessings, using verified build 1.60.1.70425 IDs 1038 and 25895. Group, personal and friendly-target permissions are independent. Prior Salvation opt-ins pause on upgrade for review.
- Salvation recipients includes a dedicated player-exclusions entry, also accessible while uniform blessings are active. Never Salvation protection, class-wide safety, reagents and click-time checks remain enforced. Revoke remains manual.

Validation: 983 mocked Lua 5.1 scenarios passed, including roster UI updates, preserved exclusions, compact filter editing, single event ownership, malformed profile recovery, profile copy isolation, uniform-mode precedence, subgroup inheritance, combat guards and fixed-panel geometry. Shipped Lua and archive contents verified. Live casting and visual layout require in-game testing.

# BuffTap 1.15.1 - Named profiles

Prepared locally for in-game testing. Published stable remains 1.14.2. This release contains named profiles, not the discarded live roster beta.

- Clarified creation with Create & switch, explicit starting settings, confirmation before default creation, and a dedicated Rename dialog beside Active profile.
- New Profiles tab with active-profile selection, create from defaults/current preferences, copy, rename, reset and unused-profile deletion.
- Profiles share bindings, reminder appearance/position, sounds, minimap/Broker preferences and general reminder behavior. Existing characters are migrated to independent named profiles, preserving their setup.
- Buff selections, priorities, timing, target/group assignments, weapon/consumable/supply settings and class readiness stay character-specific when switching or copying shared preferences.
- Copying optionally includes a saved buff/class setup from a matching-class character. The checkbox appears only when a compatible source exists; the copy function independently rejects other or unreadable classes. Copied values pass through normal validation.
- Shared profile edits affect characters linked to it. Copy into a separate profile to keep independent preferences. Class copies are one-time imports, never live links.
- Temporary player exceptions, pause/dismissal state, caches and onboarding state are not imported. Individual player exceptions retain their existing group-session/reload behavior.
- Profile operations are blocked in combat. Switching refreshes the reminder and secure bindings immediately. Copy/reset/delete require confirmation; deletion is limited to profiles unused by known characters. Reset all settings detaches the current character rather than resetting another character's shared profile.
- Embedded unmodified AceDB-3.0 minor 39, with its license; no AceGUI/AceConfig dependencies. Profile controls and confirmations are localized in German, French, Spanish and Brazilian Portuguese.

Validation: 882 mocked Lua 5.1 scenarios passed. Coverage includes real database serialization/reload across characters, opt-in same-class copies, cross-class/unknown-class rejection, immediate binding replacement, migration backup recovery, reset isolation, combat guards, localization and panel geometry. Shipped Lua syntax, TOC paths and archive contents verified. Live client interaction/appearance remains for testing.

# BuffTap 1.15.0 - Named profiles

Prepared locally for in-game testing. Published stable remains 1.14.2. This release contains named profiles, not the discarded live roster beta.

- New Profiles tab with active-profile selection, create from defaults/current preferences, copy, rename, reset and unused-profile deletion.
- Profiles share bindings, reminder appearance/position, sounds, minimap/Broker preferences and general reminder behavior. Existing characters are migrated to independent named profiles, preserving their setup.
- Buff selections, priorities, timing, target/group assignments, weapon/consumable/supply settings and class readiness stay character-specific when switching or copying shared preferences.
- Copying optionally includes a saved buff/class setup from a matching-class character. The checkbox appears only when a compatible source exists; the copy function independently rejects other or unreadable classes. Copied values pass through normal validation.
- Shared profile edits affect characters linked to it. Copy into a separate profile to keep independent preferences. Class copies are one-time imports, never live links.
- Temporary player exceptions, pause/dismissal state, caches and onboarding state are not imported. Individual player exceptions retain their existing group-session/reload behavior.
- Profile operations are blocked in combat. Switching refreshes the reminder and secure bindings immediately. Copy/reset/delete require confirmation; deletion is limited to profiles unused by known characters. Reset all settings detaches the current character rather than resetting another character's shared profile.
- Embedded unmodified AceDB-3.0 minor 39, with its license; no AceGUI/AceConfig dependencies. Profile controls and confirmations are localized in German, French, Spanish and Brazilian Portuguese.

Validation: 876 mocked Lua 5.1 scenarios passed. Coverage includes real database serialization/reload across characters, opt-in same-class copies, cross-class/unknown-class rejection, immediate binding replacement, migration backup recovery, reset isolation, combat guards, localization and panel geometry. Shipped Lua syntax, TOC paths and archive contents verified. Live client interaction/appearance remains for testing.

# BuffTap 1.14.2 - Player exception usability

- Retains your own planned Paladin group exception during solo refreshes and after leaving a group. Solo maintenance still follows personal Buffs settings. Other players' exceptions remain group-session choices; all individual exceptions reset on reload.
- Replaces two-player Previous/Next paging with a five-player exception editor, mouse-wheel scrolling and a scrollbar. Supports all 40 recipients of the same class. Done, Escape and the class button close the editor.
- Keeps the established 1.14.1 options design. No beta roster redesign included.

Validation: 840 mocked Lua 5.1 scenarios passed, including solo retention, rejoining, all-40 scrolling, selection identity and closing. Syntax and archive contents verified. Live client interaction and visual verification remain pending.

Prepared locally; not published.

# BuffTap 1.14.1 - Find Treasure tracking

- Renamed the Helpers Gathering tracker section to Tracking.
- Added an independent, opt-in Keep Find Treasure active checkbox for characters who know the Dwarf racial ability. Gathering preferences remain unchanged; both reminders can be enabled together.
- Restores missing tracking through the normal player-triggered binding, with fresh tracking-state checks before use. Unknown tracking data does not arm an action.
- Localized the new controls in German, French, Spanish and Brazilian Portuguese.

Thanks to noci_ for the Find Treasure suggestion.

Validation: 834 mocked Lua 5.1 scenarios passed, including nine new tracking cases. All shipped Lua syntax and archive contents verified. Live Dwarf tracking verification remains pending.

# BuffTap 1.14.0 - Warlock stones and Soulstone

- Diagnostics displays the installed BuffTap version. Status and debug chat output already include it.
- Helpers places the emote picker beside Solo thanks and shows Class readiness with your Hunter or Warlock icon. Gathering tracker appears last, below readiness, with inset footer actions and comfortable bottom spacing. All settings stay visible without scrolling; full details remain in tooltips.
- Choose Firestone or Spellstone for your main hand in Weapons. Oils and other temporary coatings remain independent.
- In Remind and apply mode, BuffTap can offer creation when your chosen stone is missing, then application on a separate click. Creation requires a learned spell, Soul Shard and free bag space. Remind only stays informational.
- Soulstone target settings use an opaque, clearly separated popup and explicitly show that solo upkeep targets yourself. Use current target saves a friendly player and enables Assigned player for the current party/raid context; Clear restores the default modes. The popup stays open while making changes; press Escape or use Done to close it. It uses an interactive foreground layer without a full-screen click overlay.
- Enable Keep a Soulstone up in Helpers for optional creation and upkeep. Party targets can use a healer role, yourself or an assigned player; an unavailable party assignment falls back to a healer, then yourself. Raids default to a manual reminder, with explicit assigned targeting available.
- Soulstone placement rechecks inventory, cooldown, coverage, range and recipient identity. Unreadable ownership or group data suppresses the action. Forever assignments distinguish first names and surnames.

Thanks to **kristofdenolf1985-arch** for the Warlock contribution in [PR #2](https://github.com/Hitshade/BuffTap/pull/2). Original contributor commits are preserved. See CREDITS.md for attribution.

All casts and item uses require player input and remain out of combat. Soulstone upkeep is off by default; weapon stone creation/application requires Remind and apply.

Validation: 825 mocked Lua 5.1 scenarios passed, with independent client-data checks and package integrity verification. Live Warlock verification remains pending for enchant reporting, Soulstone item range/secure targeting and the creation hand-off. New Soulstone option strings use English fallback in other locales.

# BuffTap 1.13.2 — Solo response emotes

- Choose from 30 built-in directed emotes, including Thank, Bow, Salute, Fart, Burp and Mock. Thank remains the default.
- Solo thanks now has its own Helpers section, with compact gathering controls below.
- Choose an emote even while Solo thanks is off. The dropdown scrolls without a search box and closes when clicked again.
- Existing solo-only restrictions, provider checks and cooldowns remain. Posture-changing commands and custom chat are excluded.

Validation: 728 mocked Lua 5.1 scenarios passed; Lua syntax and package integrity verified. Live client verification remains pending.

# BuffTap 1.13.1 — Visual polish and cleanup

Consolidates the latest local 1.13.0 refinements into one versioned build.

- Compact image banner in options and onboarding; fixed foreground layering and unsupported Ready-status character.
- Native action buttons, explicit Close artwork, cleaner priority arrows, and aligned Weapons/Customization controls.
- Balanced Groups layout and Paladin-only Greater Blessings threshold controls.
- Removed unused PNG and three uncalled helpers; active compatibility paths retained.
- Includes the 1.13.0 convenience features: minimap quick controls, timed pause, onboarding, reminder fonts/colors and safe Edit Mode movement preview.

Validation: 719 mocked Lua 5.1 scenarios, Lua syntax and ZIP integrity checks. Live visual confirmation remains necessary. Not published.

# BuffTap 1.13.0 — Convenience and customization

- Right-click the minimap icon or broker display for Settings, Enable/Disable, temporary pause, Resume, and a safe reminder preview.
- Pause reminders for 5, 15, or 30 minutes without changing buff selections or bindings. The pause also quiets automatic stock alerts and solo thanks; it ends automatically and resets on reload.
- Move a harmless BuffTap preview while Blizzard Edit Mode is open. Its position is shared with Customization → Move icon. The protected casting button never participates in dragging.
- Actual compact banner artwork in options and onboarding, sharing one 512×256 RGB TGA. The visible banner is about 600×123 in options and 528×109 in onboarding; the existing options page area is preserved.
- Brief first-use guidance explains the current binding and minimap controls. Reopen it with Customization → How to buff.
- Built-in game-font choices and white/default, gold, cyan, and green label colors; defaults preserve the existing appearance.
- New menu and onboarding text localized in Spanish, German, French, and Brazilian Portuguese, with English fallback.

No group-composition tracker, additional buff display, new casting permissions, permanent polling, or additional library dependencies.

Validation: 669 isolated mocked Lua 5.1 scenarios passed. Live Forever Edit Mode positioning, translated layout fit, and font appearance require in-game verification. Edit Mode integration uses guarded OnShow/OnHide hooks and our own unprotected preview; it does not register a Blizzard system or save separate positions per Blizzard layout. If Edit Mode is unavailable, Move icon remains usable.

Local build prepared; not published. Latest published release remains 1.12.0.

# BuffTap 1.12.0

- Expanded game sound choices: Whisper ping, Alarm clock 1 and 3, and Quest complete, offered when the client exposes the corresponding sound constant.
- Optional LibSharedMedia-3.0 support for sounds registered by installed addons and media packs, including sound paths and FileDataIDs.
- Searchable sound pickers with a mouse-wheel scrollable list and native scrollbar; existing Preview controls and separate reminder/low-stock selections remain.
- Missing media selections remain saved and visibly unavailable; playback temporarily falls back to the default. Broken library calls and failed media playback are contained.
- No polling, bundled sound pack, forced dependency, or change to casting/buff selection.

Validation: 638 mocked Lua 5.1 scenarios passed. Added SoundKit IDs exist in the Forever 1.60.1.70009 database; named constants also gate availability at runtime. Native client listening and media-pack integration still need user verification.

# BuffTap 1.11.0

- Display actual icons for unlearned spells and group versions using verified Forever SpellMisc metadata; casting eligibility is unchanged.
- Mark unlearned spells in red and display opacity as a 0–100% field, retaining fractional saved values.
- Rename Appearance to Customization and clearly separate Binding, Reminder appearance, Sounds and Quick access.
- Replace ambiguous weapon application toggles with explicit Remind only / Remind and apply choices. Existing preferences and opt-in defaults are preserved.
- Sound and audio-channel selectors now show explicit lists instead of cycling. Weapon, oil/stone and demon selectors have visible dropdown arrows; reclicking closes menus.
- Add an event-updated status line to settings, including accurate manual-application status. Move header troubleshooting access to the existing Diagnostics page.
- Add saving guidance: immediate checkbox/list/slider changes, Enter or Escape for numeric fields, and clear Apply guidance for appearance fields.
- Correct consumable and target help; explain Automatic versus checked custom blessing priorities. Give the priority editor more space for its instructions.
- Preserve content space beneath the header and add localized primary labels for Spanish, German, French and Brazilian Portuguese.

Validation: 630 mocked Lua 5.1 scenarios pass, including explicit selection, close/reopen, combat protection and status updates. In-game visual confirmation remains pending. No buff selection, ownership, reagent or secure casting logic changes.

# BuffTap 1.11.0

- Display actual icons for unlearned spells and group versions using verified Forever SpellMisc metadata; casting eligibility is unchanged.
- Mark unlearned spells in red and display opacity as a 0–100% field, retaining fractional saved values.
- Rename Appearance to Customization and clearly separate Binding, Reminder appearance, Sounds and Quick access.
- Replace ambiguous weapon application toggles with explicit Remind only / Remind and apply choices. Existing preferences and opt-in defaults are preserved.
- Sound and audio-channel selectors now show explicit lists instead of cycling. Weapon, oil/stone and demon selectors have visible dropdown arrows; reclicking closes menus.
- Add an event-updated status line to settings, including accurate manual-application status. Move header troubleshooting access to the existing Diagnostics page.
- Add saving guidance: immediate checkbox/list/slider changes, Enter or Escape for numeric fields, and clear Apply guidance for appearance fields.
- Correct consumable and target help; explain Automatic versus checked custom blessing priorities. Give the priority editor more space for its instructions.
- Preserve content space beneath the header and add localized primary labels for Spanish, German, French and Brazilian Portuguese.

Validation: 630 mocked Lua 5.1 scenarios pass, including explicit selection, close/reopen, combat protection and status updates. In-game visual confirmation remains pending. No buff selection, ownership, reagent or secure casting logic changes.

# BuffTap 1.10.2

- Target and Groups class dropdowns now open the numbered blessing editor directly. Include blessings and use arrows to reorder in one panel; Automatic/Buff settings, Skip and Done remain in that panel.
- Opening and closing the editor does not change settings. Automatic, fixed and skipped choices are previewed; the first checkbox or arrow edit saves a custom list. Existing settings and player exceptions are preserved.
- Remove the intermediate selection menu and Custom priorities submenu for class controls. Individual player exceptions retain their appropriate single-choice selector.
- Preserve arrow-only ordering, simplified Paladin target controls, ownership checks and Greater Blessing safeguards.

Validation: 608 mocked Lua 5.1 scenarios pass. Live-client layout and two-Paladin confirmation remain pending. Not published.

# BuffTap 1.10.1

- Remove priority icon dragging and related controls/help. Use up/down arrows to arrange buffs and Paladin blessing lists.
- Simplify class-aware Paladin Target options: remove the redundant lower spell section. Checking a blessing in a custom list enables that blessing for target use independently of personal buff toggles. All class choices use the visible default target refresh setting.
- Automatic follows enabled Buffs settings; custom lists use exactly their checked learned blessings. Unlearned entries remain saved and are skipped. Existing personal buff settings are preserved.
- Group custom lists likewise enable their selected blessings without a second personal-buff gate. Shared raid-group exclusions, explicit player exceptions, ownership checks and Greater Blessing safeguards remain authoritative.
- Other classes retain their necessary target spell controls, clearly labeled Spell availability & refresh timing. Legacy Paladin controls remain accessible when class-aware mode is disabled.

Validation: 602 mocked Lua 5.1 scenarios pass. Live two-Paladin testing and native layout confirmation remain pending. Not published.

# BuffTap 1.10.0

- Arrange your main Buffs list by using up/down arrows. Applies to every class with maintainable spell entries; priorities update automatically and group/single ranks remain paired.
- Add independent per-class Paladin priority lists to Target and Groups. Choose Custom priorities in a class dropdown, check which blessings to include, and use arrows to order them. All five supported maintenance blessings may be included once. A compact summary shows the first choices; hover reveals the complete sequence.
- Fixed group class assignments and individual player exceptions retain precedence. Custom group priorities are opt-in. Existing settings are preserved; selecting Custom priorities seeds the existing preference first.
- Maintain your own blessing, skip healthy blessings supplied by other Paladins, and stop fallback when ownership is unknown or the caster cannot be verified. Tactical blessings are recognized for ownership safety only and never offered for maintenance.
- Use individual blessings when same-class fallback choices differ. Greater Blessings require agreement across the affected class, eligible recipients, and the configured reagent threshold. Fresh click-time checks cancel stale casts rather than substitute another spell.
- Target fallback can be disabled. Unlearned or disabled custom entries are skipped; empty lists offer no blessing. Automatic mode remains available.
- Use existing aura caches, bounded threshold wake-ups and a static blessing-ID lookup. No new polling, communication protocol, or libraries.

Validation: 600 isolated mocked Lua 5.1 scenarios pass. Live two-Paladin testing and options layout confirmation remain pending. No publication performed.

## 1.9.1

- Add ownership-aware Paladin friendly-target blessing fallback, with a Target toggle. Class preference is first; remaining enabled, suitable blessings follow Buffs priorities.
- Preserve own blessings and stop fallback when caster identity cannot be verified. Fresh click-time scans cancel stale recommendations. Group assignments remain authoritative.

# BuffTap 1.9.0

- All Paladin seals now start off; explicitly saved seal choices are preserved. Tactical combat abilities remain excluded.
- Refined Paladin assignment controls with native dropdown arrows, icons, selection checks, clearer labels, and distinct player-exception expansion. Re-clicking an expanded class now closes it. Inactive group/target controls are dimmed and explained; paging appears only when needed. Buff timing and priority controls include clearer help.
- Friendly-target Paladin blessings now consider the recipient’s class before selecting from enabled buff priorities. Customize each class independently in Target, choose Skip, or disable class-aware selection to retain unrestricted priorities.
- Grouped targets still follow enabled party/raid blessing assignments and player exceptions. Automatic target choices avoid inappropriate Might/Wisdom suggestions; explicit class choices can override suitability. Unlearned or disabled target choices fall back to Automatic without deleting the saved preference.
- Added an optional Helpers → Reminder behavior setting to pause reminders in cities and inns using the client’s resting state. Disabled by default.
- Mounting now also quiets stock badges, automatic stock messages, ready-check summaries, and alert sounds. Settings access remains available; sound previews and explicitly requested stock reports remain usable.
- Pause/resume updates are event-driven. Prepared blessings are revalidated before use, and pet-return grace after dismounting is preserved.

Validation: 531 isolated mocked Lua 5.1 scenarios passed, including 53 new cases. Live-client confirmation of target preference layout, Paladin target choices, and city/inn/mount transitions remains required. No periodic location polling or new libraries.

# BuffTap 1.8.1

- Fix an options/diagnostics error when an oil or stone reminder lacked its weapon-hand label, including out-of-stock reminders.
- Ensure main-hand and off-hand coating reminders carry readable hand labels.
- Handle incomplete action display metadata safely in diagnostics.
- Include the shortened addon overview.

Validation: 478 mocked Lua 5.1 scenarios passed, including three new regression cases. Live-client verification of this hotfix remains pending.

# BuffTap 1.8.0

- Added 15 verified Mage imbue scroll choices in Weapons, with compatible staff, dagger or sword checks. Main-hand only; preferences start at None.
- Scrolls use your existing BuffTap click/scroll binding and stay separate from oils/stones. Optional Supplies warnings include the selected compatible Mage scroll.
- Added Crippling Poison II, including highest usable carried rank selection and enchant recognition.
- Fixed bag updates for selected oils/stones on every class and Mage scrolls, including restocking an idle reminder.
- Bounded item-data loading to three attempts with backoff. Retries suspend during combat; successful loads release cached metadata.
- Added Retry reminders in Consumables and Weapons. An unobserved flask/elixir effect gets a second check before its family pauses, preventing Auto from offering another item. Retry restores reminders without reloading; changed item mappings remain blocked.
- Bounded the class weapon picker, added translated retry controls, and removed an overwritten food-aura table.
- Includes the prepared minimap button, opt-in broker display, and all-class oils/stones from 1.6.0–1.7.0.

475 mocked Lua 5.1 scenarios passed. Prepared locally; not published. In-game Mage scroll application and visual checks remain pending. Spellbreak remains excluded because its name and live mapping disagree.

# BuffTap 1.7.0

- Added separate per-hand oil and stone preferences in Weapons for every class, alongside existing Rogue poisons and Shaman imbues.
- Supports Wizard/Mana Oils, leveling sharpening stones and weightstones, Elemental Sharpening Stone, Frost Oil and Shadow Oil.
- Reuses the normal scroll/click binding, missing/expiry reminders and safe replacement controls. New preferences default to None.
- Enforces client weapon restrictions and preserves separate enchant categories. Unknown effects are never overwritten automatically.
- Optional Supplies warnings track selected oils/stones; multi-use oils count remaining applications. Shared hand choices count once.
- Includes the previously prepared minimap button and opt-in broker display from 1.6.0.

444 mocked Lua 5.1 checks passed. Live weapon application/stacking and layout verification remain pending. This build is prepared locally and not published.

# BuffTap 1.6.0

- Added a draggable minimap settings button, enabled by default, with saved positioning and standard LibDBIcon support.
- Added an optional LibDataBroker display, disabled by default. Shows the next queued reminder and its recipient using existing cached status, without additional buff scans.
- Independent controls in Appearance → Quick access allow either display, both or neither. Broker bars require a separate display addon; disabling an already registered broker requires a UI reload.
- Clicking either display opens settings; neither casts spells. Settings remain unavailable during combat.
- Bundled upstream LibStub, CallbackHandler, LibDataBroker and LibDBIcon with their original notices.
- BuffTap remains uncategorized in the addon menu.

Validation: 420 mocked Lua 5.1 scenarios passed. Live placement, translated layout and compatibility with minimap managers and broker bars still require in-game verification. Not published.

# BuffTap 1.5.0 — Alerts and localization

- Groups clearly separates Shared group settings from Per-buff customization, with recipient-scope guidance and a labeled buff selector. Casting and assignment behavior are unchanged.
- Automatic client-language detection and first-pass Spanish (Spain/Latin America), German, French and Brazilian Portuguese translations. 212 messages per language; missing translations and technical diagnostics retain English. No language selector or added library dependency.
- Client-provided spell and item names in options when available; item picker searches localized names as well as catalog names and IDs. Catalog IDs, saved keys, aura matching and casting decisions remain unchanged.
- Independent buff-reminder and low-stock sound choices, using supported client sound constants. Click the sound name to cycle choices, then Preview to listen. Defaults preserve the existing sound and disabled sound toggles.
- Master / sound-effects channel selection and a 5–60-second shared minimum audio interval. Previews ignore alert toggles and do not consume live alert cooldowns. Supply warnings still notify on shortage episodes rather than recurring polling.
- Safe appearance preview for size, opacity, labels, timers, group count, glow and pulse. Click it to close; changing tabs, closing options or entering combat also closes it. It cannot cast or install bindings.
- Confirmation before resetting all settings through the options interface. Cancel, closing options or changing tabs preserves preferences. The explicitly typed /bt reset command remains direct.
- Plain-language status summary and Check now action on Diagnostics; no speculative explanation of why an individual recipient was excluded.
- Includes the prepared 1.4.0 Paladin assignments and shared UI refinements.

Validation: 412 mocked Lua 5.1 scenarios passed. This includes format checks across all four dictionaries, Spanish locale aliases, unknown-locale fallback, localized names/search, audio throttling, preview isolation, reset protection and layout bounds. Client sound availability/playback, translated text rendering and native-speaker review remain pending. Prepared locally; not published.

---

# BuffTap 1.4.0 — Blessings made clearer

## New
- Paladin class blessing assignments inside Groups: choose a blessing for each recipient class, inherit existing settings, or skip a class.
- Expand a class for individual player choices and a Never Salvation safeguard. Exceptions use player identity and last until you leave the group or reload.
- Clear casting status explains when Greater Blessings are allowed, assignments conflict, or the chosen spell is unavailable. Learned game spells and native class/spell icons are used.
- Explicit class assignments start disabled, preserving existing settings. Solo personal settings and ungrouped target preferences remain independent; grouped targets follow enabled assignments.

## Safety and efficiency
- Greater Blessings require matching choices across affected same-class group members. Mixed choices, skipped/excluded members, and protected Salvation recipients use individual blessings.
- Group need thresholds still count verified recipients of the same spell rank; click validation cancels an outdated suggestion instead of substituting a spell on that input.
- Healthy matching blessings from other Paladins count as coverage. No automatic spec guessing, inspection, shared assignments or chat coordination.
- Uses existing event-driven roster and aura caches; no new recurring polling.

## Interface
- Refined header: left-aligned logo/title, aligned controls, native red Close artwork, roomier tabs sized for their labels; preserves the page area and screen scaling.
- Consistent dark cards, subdued gold borders, clearer buttons and compact rows throughout the options pages and item picker.
- Shared group settings remain visible above the buff editor. Paladins can still access existing buff filters.
- Weapons remains before Appearance; Helpers precedes Diagnostics.
- Class rows stay visible with one inline exception section open. Large class rosters page two players at a time within that section.
- Window scales to smaller screens.

Validation: 383 mocked Lua 5.1 scenarios passed, including 38 assignment/UI cases and three header regressions and layout-bound checks. Actual client visuals, blessing overwrite behavior, and secure casting still require in-game verification. Prepared locally; not published.

---

# BuffTap changelog

## 1.3.0 â€” Supply warnings and smarter group recasts

- Optional Supplies controls are integrated in Consumables. Track your selected Rogue poisons, food buffs, flasks and elixirs with per-supply warning minimums and desired quantities.
- Separate stock indicator plus optional private chat alerts, sound and ready-check supply summaries. Stock alerts can be snoozed for ten minutes. All new features start disabled.
- Usable poison ranks are combined and shared hand preferences counted once. Explicit consumable preferences remain unchanged when out of stock.
- Empty, low, unusable, loading and unreadable stock are distinguished. Unknown data never generates an empty-bag warning; mismatched item effects do not count as supported usable supplies.
- Reagent-consuming group buffs now recount eligible recipients at the click. An obsolete group cast cancels safely; a new suggestion requires the next click or binding input.
- Group ranks no longer combine incompatible recipients to meet group spell thresholds. Existing healthy group-buff coverage remains respected across all supported classes.
- Stock checks use coalesced inventory events and caches, with startup/combat safeguards. No new recurring polling, purchasing, bank/alt tracking, or cross-player coordination.

Group/recovery reagent stock warnings and Reagent Economy detection are deferred because the hidden active perk state is not yet verified in Forever. Existing reagent checks and Healthstone/pet behavior are unchanged. Oils, stones and Mage imbue scrolls remain outside automatic weapon application.

Validation: 342 mocked Lua 5.1 scenarios passed, including 108 new stock and group-recast cases. Ten runtime Lua files loaded successfully. Live UI rendering and actual native API/cast behavior require the checks in docs/RELEASE-REVIEW-1.3.0.md. Prepared locally; not published.

## 1.2.1 â€” Weapon options and reliability cleanup

- Moved Weapons immediately before Appearance in the main options window.
- Hid weapon-specific controls and explanatory labels for unsupported classes; kept the class availability message.
- Uncached Rogue poison spell data now requests loading and recovers through the existing item-data event.
- Unified item-loading request timestamps across weapons, consumables, and optional discovery; failed requests can retry without adding polling.
- Preserved valid saved weapon preferences when player-class information is temporarily unavailable during initialization.
- Consolidated manual weapon-selection helpers and centralized tab indices so Helpers and Diagnostics shortcuts continue opening the correct pages.

Validation: all 234 mocked Lua 5.1 scenarios passed, including six new regression scenarios. All nine runtime Lua files load during these checks. The release ZIP is verified against the source and manifest. Live weapon application and Rogue off-hand targeting remain unverified in this review; use the existing in-game checks before publication.


## 1.2.0 â€” Scroll-to-apply weapon buffs

- New integrated Weapons options page with native icons, preferred buff selectors, and poison stock availability.
- Opt-in scroll/click application for learned Shaman main-hand imbues and supported carried Rogue poison items on either hand.
- Separate Rogue hand preferences; Shamans maintain their single main-hand weapon. Shields, held off-hand items, and fishing poles are excluded.
- Choose a refresh threshold from 0 to 300 seconds. A different existing buff is preserved unless replacement is explicitly enabled; unknown effects remain manual.
- Uses Forever's weapon-enchant categories so an oil cannot satisfy a missing Shaman imbue. Permanent enchants never satisfy weapon-buff reminders.
- Schedules threshold/expiry checks through the existing wake timer; no new polling loop. Bag restocks and metadata-load events restore ready poison actions.
- Revalidates preferences, weapon identity, stock, usability and cooldown before arming/clicking; clears weapon targeting on combat entry and when returning to ordinary buffs.
- Weapon application starts disabled, preserving existing manual-alert behavior. Open `/bt` â†’ Weapons, choose preferences, and enable Apply through scroll / click.

Validation: 228 mocked Lua 5.1 scenarios passed (189 prior plus 39 weapon scenarios). Live-client application, especially Rogue off-hand targeting and the options layout, needs an in-game smoke test before publication.

## 1.1.2 â€” Mouse-button bindings

- Added middle-click and side-button binding capture in options, including Shift/Ctrl/Alt combinations.
- Left/right click requires a modifier; clearer instructions explain the available inputs.
- Existing secure casting and combat restrictions remain in place. No polling or background scanning added.
- Based on juan-medina's GitHub PR #1, with input validation and expanded regression scenarios.

All 189 mocked Lua 5.1 scenarios passed, including eight new mouse-binding checks. Package integrity verified; live-client verification remains outstanding.

## 1.1.1 â€” Runtime efficiency

- Reused normalized aura and consumable names to avoid repeated string work during refreshes.
- Disabled pet and Healthstone helpers now bypass class queries; successful class detection is cached for the character.
- Player-only power and spellcast events use filtered registration when supported, with full-event fallback for compatibility.
- Optional readiness events use the same safe filtered registration and fallback behavior.
- Avoided reminder-key and diagnostic-string work when those features are inactive.
- Preserved existing aura and roster cache lifetimes, friendly-target response timing, weapon-reminder behavior and bindings.

This maintenance build received Lua syntax/load and package-integrity checks. The Python regression suite was intentionally not run for this build.

## 1.1.0 â€” Class readiness

- New optional Hunter and Warlock pet readiness in the main Helpers tab; disabled by default.
- Warlocks choose a learned preferred demon. Any living pet satisfies the reminder; Demonic Sacrifice suppresses summons.
- Hunters can revive a visible dead pet with one tap. An absent assigned pet gets a manual call/revive reminder because its life state cannot be reliably verified.
- New optional personal Healthstone preparation for Warlocks. Offers the highest learned creation spell only when no supported Healthstone is carried, a Soul Shard is available, and general bag space is verified. Never consumes a Healthstone.
- Recovery actions respect combat, mount/vehicle state, casting, movement and existing queue priorities. Inventory results are cached; pet transitions and cast retries use bounded event-driven delays.
- Compact class-specific controls, explanations and native spell icons are integrated into Helpers. Existing saved preferences remain intact.
- Rebuilt the class catalog from Forever client spell, skill, level, effect and reagent tables. Corrected missing Seal of Righteousness, Seal of Fury and Trueshot ranks, Demon Armor rank membership/levels, and poison application/recipe records.
- Updated current documentation and MPL 2.0 license scope for the replacement catalog. Earlier releases remain unchanged.

181 mocked Lua 5.1 regression scenarios pass. Live-client pet transitions, Healthstone creation and the compact Helpers layout still need in-game verification.


## 1.0.0 â€” Smart buffing, fewer chores (2026-09-27)

- Automatic missing/expiring buff checks and one-tap spell/item preparation, with player input required for each use.
- Configurable personal, friendly-target, party and raid buffing; per-buff class/group filters, priorities and smart group-spell thresholds.
- Food, flask and elixir preferences with a searchable picker, quick bag choices and saved out-of-stock selections.
- Integrated Helpers tab with visible explanations for dismissal, stronger-effect error suppression, gathering tracking, party coverage, unknown-consumable discovery and optional solo thanks.
- Solo thanks is opt-in, requires an identifiable friendly player caster, and stays off in parties, raids, instances and combat. Global and per-player cooldowns prevent repeated thanks.
- Removed potion inventory tracking and its 85-item inventory-only catalog. Existing potion settings are cleared on upgrade; food, flask and elixir choices remain intact.
- Rogue/Shaman missing-coating reminders remain manual-only. No automatic poison application or camp interaction.
- Fixed Shadow Protection party coverage and clarified unselected gathering tracking.
- Stronger-effect suppression now requires a matching spell-failure event as well as the error message.
- Removed obsolete potion-only guards and corrected historical changelog formatting.
- Updated README and CurseForge description for the 1.0.0 feature set.


## 0.10.0-beta2 â€” Integrated helper options (2026-09-27)

- Replaced the separate helper window with a Helpers tab in the main options. `/bt helpers` selects that tab.
- Added visible plain-language descriptions beneath every helper toggle, explaining actions, limits and how to undo dismissals.
- All helper settings fit on one page. Discovery report and rescan controls now live in Diagnostics, with a shortcut from Helpers.
- Gathering choices display native icons and are disabled until the tracking reminder is enabled.
- Existing saved preferences and buffing behavior are unchanged.
- 122 mocked Lua 5.1 regression scenarios pass. In-game visual verification remains pending.


## 0.10.0-beta1 â€” Optional helpers (2026-09-27)

- New Helpers window; all new features are independently opt-in and default off.
- Temporary reminder dismissal with manual restore and zone-change reset; group and single versions share a family. Group casts respect dismissed recipients.
- Recent stronger-effect errors can suppress the responsible BuffTap action until restored.
- Quick consumable preference panel with native icons, bag counts and six choices per page. Selection prepares a preference; the main icon remains the only item-use action.
- Explicit gathering-tracker preference, checked again before its secure cast.
- Separate five-player party coverage information; unknown auras are not reported as missing and no chat is sent.
- Event-driven unknown-consumable report with bounded metadata requests. Does not create unverified item actions.
- Optional automatic targeted thanks for recognized buffs received solo in the open world. Requires a verified other player caster; no party, raid, instance or combat messages. 60-second global and 10-minute per-player limits.
- Updated README and CurseForge description emphasizing automatic checks, one-tap convenience and customization without claiming unattended casting.
- Existing consumable defaults, Paladin priorities and manual weapon application are preserved.

Beta: mocked tests pass; real-client UI, caster attribution and emote availability still require validation. No live release was published.


## 0.9.5 â€” 2026-09-25

- Redesigned options with charcoal panels, restrained gold accents, readable secondary text, and neutral action buttons.
- Consumable rows keep the chosen item, native icon, bag count, timing, and Choose action aligned. Auto counts describe the currently preferred item.
- Replaced paginated item buttons with a searchable eight-row scrolling catalog, in-bags filter enabled on opening, native icons, stock counts, effect tooltips, and persistent selected-item summary. Turn off In bags only to choose absent items.
- Auto and specific items are mutually exclusive; selection applies immediately and Done closes the chooser. Absent choices stay saved.
- Party/raid assignments use a buff list and detail pane with native spell icons, full class names, All classes and Reset. Shared group defaults and thresholds expand below the pane.
- Existing buff logic, Paladin sorting, food database, opt-in defaults, manual weapon coatings, and camping behavior are unchanged.
- 88 mocked Lua 5.1 scenarios pass. Real-client rendering and interaction testing remain required.

## 0.9.4 â€” 2026-09-25

- Expanded verified food choices from 2 to 102, including Herb Baked Egg and leveling foods. Added exact resulting buff IDs and 67 eating-state IDs.
- While food reminders are enabled, recognized eating pauses the reminder queue so class buffs do not interrupt a meal. Existing food buffs remain protected under the configured refresh timing.
- Added 59 elixir choices with one explicit selected-item reminder. Any recognized active elixir is preserved until it expires; no stacking rules are assumed. Existing Ferocity preferences are retained.
- Added 85 potion inventory choices. Potions are tracked in options and always used manually; no potion secure action is generated.
- Added a searchable dropdown with selection checkmarks, pagination, an In bags only filter, effect tooltips, and Out of stock status. Selected unavailable items remain selected and do not substitute another item.
- Bag changes refresh visible counts; inventory and coverage caches avoid periodic scans. Food and flask Auto selection remains available. Consumables remain opt-in.
- Camping and weapon application are unchanged. 82 mocked Lua 5.1 scenarios pass; in-game eating, items and dropdown layout require validation.

## 0.9.3 â€” 2026-09-25

- Compacted the options header and Party & Raid controls without reducing the main window size or font sizes.
- Removed the Party & Raid assignment scrollbar. All current class assignment lists fit at once, including five Paladin blessing families.
- Compact class labels have full-name hover help; each buff retains group checkboxes, threshold, class toggles, and Reset.
- Buff selection and filtering behavior are unchanged. All 70 mocked Lua 5.1 scenarios pass; in-client visual confirmation remains pending.

## 0.9.2 â€” 2026-09-25

- Fixed friendly-target Thorns being skipped on classes such as Shaman and Warlock. Explicit friendly targets now ignore party/raid class and group filters for all supported target buffs.
- Added per-buff recipient-class checkboxes and Reset classes to Party & Raid options. Recipients must match both group and class; parties use G1. Defaults preserve previous class preferences.
- Personal buff maintenance stays independent of group class assignments.
- Paladin blessings retain configured priority and one-family selection. Greater Blessings share their single-target class settings; group casts fall back to single-target casts when filters would be bypassed.
- 70 mocked Lua 5.1 scenarios pass. In-game casting and options layout still require testing.

## 0.9.1 â€” 2026-09-25

- Fixed an unreadable main-hand enchant state suppressing a definite missing off-hand coating warning.
- Treats an inventory item ID of zero as an empty hand.
- Reuses an unchanged manual-alert display without clearing and rebuilding the empty secure payload.
- Keeps all ready spell and consumable actions ahead of a manual coating warning.
- Corrected three catalog IDs: Nature's Grasp rank 6, Lightning Shield rank 4, and removal of Hunter's Mark from Aspect of the Hawk.
- Added verified fallback levels for current Water Shield, Aspect of the Beast, and Seal of Fury records.
- Updated the mixed-license scope for 0.9.1 and included `WeaponCoatings.lua` explicitly.
- 60 mocked Lua 5.1 scenarios pass. Live Rogue/Shaman weapon-event testing remains necessary.

## 0.9.0 â€” 2026-09-25

- Added event-driven, manual-only missing weapon-coating alerts for Rogues and Shamans.
- Tracks equipped main-hand and off-hand weapons separately, ignores shields and nonweapon off hands, and lets each hand be enabled independently.
- Coating alerts never receive a secure action or temporary BuffTap binding; poison and imbue application remains manual.
- Uses Forever's structured temporary-enchantment API plus weapon/enchant events without tooltip parsing or permanent polling.
- Added exact recognition of the ten hidden Camp Benefits addition auras and displays their names in options and diagnostics.
- Kept class buffs ahead of manual coating alerts and retained conservative fail-closed behavior when equipment or enchant state is unreadable.
- 55 mocked Lua 5.1 scenarios pass. Real-client weapon event behavior and visual layout still require smoke testing.

## 0.8.1 â€” 2026-09-25

- Fixed consumable mouse clicks being blocked between input phases; settling now follows observed use.
- Preserved friendly-target refresh timing when validating clicks.
- Corrected group-vs-single priority, range-aware group counts, Greater Blessing conflicts, and group reagent checks.
- Pinned food/flask/elixir use and aura IDs to Forever 1.60.1.70009; reject incomplete metadata and quarantine changed or unobserved non-food effects locally. Auto can try another supported item.
- Added optional Water Shield support and current Aspect of the Beast / Seal of Fury ranks; retained known-spell checks.
- Cancelled obsolete timers, ignored unrelated target/aura/data events, and bounded spellbook retries.
- Hardened saved settings and restricted aura reads. Added a main enable control, compact bag counts, small-screen scaling, and clearer options spacing.
- Adopted MPL 2.0 for original code; preserved the original catalog permission and notice for that release.
- 48 mocked Lua 5.1 scenarios passed. In-game smoke testing remains necessary.


## 0.8.0 - Consumables foundation

- Added an opt-in Consumables tab with curated food, flask, and Elixir of Ferocity reminders.
- Consumables use the same secure BuffTap button and binding, but only for explicitly whitelisted item IDs.
- Added event-driven bag count caching; no bag polling or nearby-player scanning.
- Added conservative effect-family tracking: any recognized Well Fed satisfies Food, and any current known flask satisfies Flask.
- Added separate consumable rebuff thresholds and preferred-item selection.
- Added bounded post-use settling windows so food cannot be repeatedly offered while Well Fed is being acquired.
- Added passive Camp Benefits detection (spell 1229741) as recognition-only status. BuffTap does not infer individual camp benefits or interact with camp objects yet.
- Added secure item pre-click revalidation, cooldown/usability checks, and fail-closed handling for missing or unreadable item APIs/data.
- Expanded diagnostics and profiler counters for consumable work.
- Curated Forever data is tagged to client database build 1.60.1.69913.

## 0.7.0 - Dedicated friendly-target buffing

- Moved friendly-player target buffing out of the Groups page into its own **Target** tab.
- Added per-buff target-mode enable/disable controls.
- Added a separate target-mode refresh threshold from 30 seconds to 30 minutes, with optional per-buff overrides.
- Target-mode timing remains independent from normal solo/party/raid rebuff timing and is still capped at half of the aura's full duration.
- Added two one-shot settling retries after `PLAYER_TARGET_CHANGED` to handle brief target metadata/aura propagation delays seen in beta/service conditions.
- Target changes now clear the previous secure action before rebuilding the new target action.
- Reduced the current-target aura cache lifetime and force-invalidates it during settling retries so stale target snapshots do not linger.
- Added target-settling work to diagnostics/performance counters.
- Split long rebuff/cooldown wake timers from short event-debounce timers so routine aura events no longer churn long-lived callbacks.
- Runtime work counters remain disabled unless the optional profiler is enabled.
- Restored a hard 48-entry cap on pathological out-of-range watch lists.
- Kept friendly-target scanning event-driven: no nearby-player scans, nameplate sweeps, or permanent polling loop were added.
- Added `/bt targetrebuff <seconds>` and `/bt targetrebuff <buff> <seconds>` for testing.

## 0.6.1 - Friendly target quick buffing

- Added optional **Buff friendly player target** mode for quickly buffing friendly players you click in the world.
- Friendly-target mode uses only single-target spells and takes priority while a valid friendly player is targeted.
- Added immediate `PLAYER_TARGET_CHANGED` revalidation so the secure button cannot carry a stale spell onto a newly selected target.
- Reuses the existing aura cache, exact spell-range checks, and event-driven refresh path; no new polling loop was added.
- `UNIT_AURA` watches the current target only while friendly-target mode is enabled and the target is friendly.
- Fixed the recipient label so **Show buff recipient** also displays self actions instead of appearing to do nothing when BuffTap selected the player.
- Added `/bt target on|off`.

## 0.6.0 - Hardening, range awareness, and efficiency pass

- Removed redundant per-buff raid-assignment reset buttons and added checked/unchecked/mixed master group states.
- Added clearer group-spell icon/name information and per-buff smart-group `Need` thresholds.
- Added exact spell-specific range filtering with a spellbook fallback; unreachable members are skipped without estimated-distance heuristics.
- Completely missing buffs now outrank merely expiring buffs; expiring targets are ordered by shortest remaining duration.
- Added optional remaining-time and group-count overlays to the reminder.
- Added a Diagnostics & Performance tab with runtime work counters and an opt-in session profiler.
- Reworked refresh scheduling around coalesced timers/events instead of a permanent high-frequency polling loop.
- Added batch/cached aura reads, roster caching, and rank-resolution caching to reduce repeated API work.
- Limited exact range checks to missing/expiring candidates and uses a lightweight active-target range heartbeat only when needed.
- Hardened timer/event/refresh paths with protected error handling, cache invalidation, secret-value checks, and combat-safe deferred refreshes.
- Migrated the older reminder overlay settings to the 0.6 names automatically.

## 0.5.1 - Raid assignment behavior cleanup

- Renamed the per-buff `Global` action to the clearer `Default`.
- Per-buff overrides now disappear automatically when their selections match the raid-group defaults.
- The `Default` button only lights when that row actually differs from the defaults.
- If every per-buff row is manually changed to the same value for a raid group, that common value is promoted back to the master default automatically.
- Changing a raid-group default now clears stale overrides that have become identical to the defaults.
- Updated the Groups-tab help text to better explain inherited versus customized assignments.

## 0.5.0 - Per-buff raid assignments and reminder polish

- Fixed per-buff **Default** buttons so they enable immediately after a custom rebuff threshold is set.
- Added per-buff raid group assignments. Each buff inherits the global group selection until individually customized.
- Added a one-click **Global** reset for each buff assignment row.
- Group scanning now evaluates all roster members and applies the assignment for the specific buff being considered.
- Added optional buff-name and target-name labels around the reminder icon.
- Kept self-buffing independent from raid assignments so BuffTap can still maintain the player's own buffs.

## 0.4.0 - Smarter timing controls

- Added per-buff rebuff thresholds from 15 seconds to 3 minutes.
- Kept a global default threshold for buffs without a custom value.
- Added spell icons and reorganized the Buffs page into clearer Buff, Rebuff, and Priority columns.
- Added configurable smart group thresholds for party/raid group spells and Greater Blessings.
- Added `/bt rebuff <buff> <seconds>`, `/bt groupneed`, and `/bt blessingneed` commands.
- Preserved the half-duration safety cap for short-duration buffs.

## 0.3.3 - Forever event and debug cleanup

- Removed redundant events that WoW Forever reports as unsupported: `PLAYER_UNGHOSTED` and `LEARNED_SPELL_IN_TAB`.
- Clarified binding diagnostics so the normal WoW binding and BuffTap's secure override are reported separately.
- Debug output now reports whether each BuffTap secure override is active, inactive, or failed.

## 0.3.2 - Priority numbering fix

- Buff priorities now start at 1 for each class.
- Group and single-target versions of the same logical buff share one priority.
- Priority values entered through the UI or slash command are clamped to 1 or higher.

## 0.3.1 - UI and rebuff timing test build

- Added a 15-second to 3-minute rebuff threshold slider with a 45-second default.
- Added BuffTap to the in-game Settings > AddOns menu, with a legacy Interface Options fallback.
- Kept `/bt` as a quick way to open the full BuffTap window.
- Fixed tab/header spacing and the Buffs-page footer alignment.
- Added a visible Priority label for the buff order fields.
- Preserved the 0.3.0 party/raid assignment and smart group-buff behavior.

## 0.3.0 - Group buffing test build

- Added party and raid buff scanning.
- Added selectable raid group assignments (1-8).
- Added smart group-buff selection with single-target fallback.
- Added class-wide handling for Greater Blessings.
- Redesigned the settings window into Buffs, Groups, and Appearance tabs.
- Added group assignment and smart-group slash commands.
- Preserved the existing secure one-tap casting path and BuffTap branding.

## 0.2.0

- Added BuffTap artwork and addon icon support.
- Redesigned the initial settings interface.
