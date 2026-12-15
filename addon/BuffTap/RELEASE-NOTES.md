# BuffTap 1.33.1

## Fix: settings sometimes opened to a blank page

If the last settings page you viewed was **Conveniences**, entering combat could make that page disappear. The next time you opened BuffTap's settings, the sidebar still showed Conveniences but the page itself was empty until you clicked a different page and came back. This bug has been around for a long time and is now fixed: combat no longer touches the page, and the settings window always shows the page you were on when it reopens.


# BuffTap 1.33.0

## Group check before the pull

**Who still needs Fortitude? Did Group 3 flask? Which buffs does your dungeon party already have?** Group check gives raid and party leaders a place to answer those questions between pulls. It replaces the old party coverage popup with a movable window that works for both parties and raids.

- **Raid leaders and assists:** See how many players are missing each checked buff or consumable, their names and their raid groups. Click a group to narrow the view, and use the raid-wide and subgroup effect strips when reviewing your setup.
- **Party leaders:** See one row per player, with gaps alongside icons for active effects. Buff checks account for the classes available in your group. If there's no druid to provide Mark of the Wild, the group won't be flagged for it.
- **Set the checks for this run:** Choose class buffs, auras, food, flasks and elixirs in the window. Turn on Flask for progression or leave Elixirs off during a practice pull. Consumable checks run in dungeons and raids by default. **Consumables > Group check everywhere** also enables them outside instances.
- **Tell the group what it needs:** Click **Report to raid** or **Report to party** to send a short list of confirmed buff and consumable gaps to the whole group. The window checks the roster again when you send.

**Open it with `/bt check` or Ctrl-left-click on the minimap button.** Drag the title bar to move it. **Conveniences > Group check** has **Reset position**, optional automatic opening for raids or parties and raids, and **Open on ready check** for leaders and raid assists.

Group check works out of combat in a party or raid and closes on the pull. Chat reports skip players whose buffs can't be checked, including distant or offline members. Some of the aura icons indicate which classes can provide an effect. Weapon coatings are outside Group check's coverage.

The Restore reminders button now draws above its section in Conveniences.

Thanks to **Ollv3** and **Fastpoke** for the feedback on the old window and what would make it more useful.

## 1.32.15

Applying a poison does not break Rogue Stealth, so BuffTap now offers your selected poisons while you are stealthed when one is missing or about to expire. You no longer need to leave Stealth to see that a poison has worn off. This is automatic; there is nothing to turn on.

Other protections still apply. Oils, sharpening stones, buffs, food and other consumables stay paused while stealthed, nothing is offered in combat, and every application still needs your click or keypress.

Thanks to **mexyn**, whose request to see poison reminders in Stealth led us to check whether poisons could be applied there.

# BuffTap 1.32.14

Selected Rogue poisons and other weapon buffs can now appear out of combat in battlegrounds when BuffTap can read the weapon information. Your weapon preferences still apply, and application requires your click or keypress.

Warlocks can also get a reminder to create a missing weapon stone when the weapon and inventory checks succeed. Food, flask, elixir and utility reminders still require readable buff data.

Thanks to **mexyn** for reporting the missing poison reminders in Alterac Valley.

# BuffTap 1.32.13

Reliability, safety and translation fixes from the review of 1.32.12.

- **Reminder returns right after combat:** The reminder icon now comes back as soon as combat ends, you are resurrected or you dismount, instead of sometimes waiting for something else to happen. A rare setup error no longer hides the reminder until you reload.
- **Safer cleansing:** BuffTap no longer offers a cleanse spell that could also remove a debuff on your Never cleanse list, such as Mutating Injection in Naxxramas. Spells for other debuff types are still offered. Cleansing from the in-combat cleanse grid is unchanged: check the player and debuff before clicking.
- **Resurrection and pets:** Resurrection is never offered for an enemy player's corpse. With Buff pets on, a group member's newly summoned or replaced pet is noticed straight away.
- **Dual spec:** With per-spec settings on, BuffTap waits briefly instead of falling back to your shared setup when the game has not yet reported your active spec.
- **Translations:** Weapon and poison reminders, their tooltips and the Weapons page status now appear in your language. If your game client cannot load the Chinese or Korean font, those languages are marked unavailable instead of showing empty boxes.
- **Smoother raids and cleaner profiles:** Less background work during busy raid health, flag and aura updates. Reset everything now resets your own profile in place instead of leaving an unused copy in the profile list.

**Unreadable debuffs and weapon stones:** BuffTap skips an out-of-combat cleanse if it cannot read the information needed to protect a Never cleanse entry. Warlocks also wait for their active spec before BuffTap offers to create a weapon stone.



# BuffTap 1.32.12

- Improved label spacing and readability on the Italian, Portuguese, and Russian options pages.

BuffTap now applies your saved interface language after Reload UI.

- **Saved language now applies on reload:** Fixed a bug where choosing English under **Customization > Interface > Language** saved the setting on disk, yet BuffTap still loaded in the game client's language after **Reload UI**. Thanks to **GhostvOne** for confirming the issue in-game. (Note: **Outgoing message language** already defaulted to English independently since `1.32.9`.)
- **Pick any supported language:** The Language dropdown now offers **Automatic (game language)** plus all 10 supported BuffTap languages (**English**, **Deutsch**, **Español**, **Français**, **Italiano**, **Português**, **Русский**, **Chinese (Simplified)**, **Chinese (Traditional)**, and **Korean**).
- **Safe font switching and ASCII shortcut:** Asian language options appear in readable English before switching, and `/bt language <code|auto>` (such as `/bt language enUS`) lets you switch or inspect language and font status directly from chat.


# BuffTap 1.32.11

Performance, reliability, and small UI polish update on top of 1.32.10.

- **Smoother performance in raids, cities, and idle play:** Cuts unnecessary inventory, spec, group, and aura checks during normal refreshes and filters out unrelated world unit updates when listeners have no work to do.
- **Small fixes and polish:** Role marks are now included in full profile exports, pressing Enter submits New and Rename profile boxes, changing Nearby's short-buff toggle takes effect immediately, multi-class group diagnostics keep each class's reason separate, outgoing chat language shows up in search for requests and thanks, and tight translated labels have more room.
- **Extra safety:** Adds stronger combat and restricted-value checks and stops missing font previews from piling up.
