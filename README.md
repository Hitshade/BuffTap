# BuffTap

**One-key buff reminders for every class in WoW Forever.**

BuffTap spots missing or expiring buffs, follows your priorities and prepares the next spell or item. **Scroll to buff, then keep adventuring.** Every cast and item use takes your input.

## Your BuffTap. Your way.

**BuffTap is modular.** Keep one-key buffing simple on your alt and bring the full raid toolkit on your main. Each character can mix and match **nine optional features**, even when they share a profile.

- **Essentials** keeps the basics close at hand. Rogues get poisons, Shamans get weapon buffs, and Druids, Paladins, Priests and Shamans get cleansing and resurrection reminders between fights.
- **Everyday** is our pick for most players. It includes everything in Essentials plus Nearby, Consumables and Weapons for every class. Mages also get curse removal, and Hunters, Rogues and Warlocks get Supplies.
- **Full toolkit** gives you all nine features, including Group check, Combat cleansing, Camping and Situational gear swaps.

Want just the basics and a way to buff people you pass? Start with **Essentials** and add **Nearby**. Switch a feature off and its menus and reminders disappear. BuffTap skips that feature's dedicated background checks and remembers your settings for when you want it back.

![BuffTap settings beside the buff reminder and Nearby window, with a choice of simple icons or detailed cards.](https://media.forgecdn.net/attachments/description/1710644/description_f5100463-27b9-4f05-9bb4-1d62ded6b915.png)

![BuffTap demo showing class card animations, the Nearby and Situational windows, and queued buff icons.](docs/bufftap-showcase.gif)

## Get started

Install the **BuffTap** folder in your client's `Interface/AddOns` directory and log in.

1. Choose a preset on the welcome screen. New characters start with **Everyday**. Review the switches, select **Finish setup** and choose **Reload UI** if prompted.
2. Open `/bt` and choose **Settings → Features** to mix and match. Select **Apply and reload** outside combat, then open each feature’s page to choose your reminders.
3. Set your key or mouse wheel under **Customization → Binding & sound**.

Already using BuffTap? Your setup stays as it is. Type `/bt setup` to preview your class presets. Only **Apply & finish** saves changes when you revisit setup.

You can configure class abilities before you learn them. Use the mouse wheel, a keyboard or controller binding, the clickable reminder or an action-bar macro. **Customization → Binding & sound** lets you create a main macro and a separate Nearby macro if you want a second slot. Your normal binding handles buffs outside combat. In combat, you can click dedicated cleanse buttons if you've enabled them.

## 🛡️ Buff yourself, your party, or your raid

Choose what to maintain, who receives it, and when to refresh it.

- **Personal and friendly-target buffing** with independent settings and class-aware Paladin target choices.
- **Per-buff class, role and raid-group filters:** give Thorns to the tank or Wisdom to healers, with priorities and refresh thresholds. Groups lists who gets each buff, with shared settings in one **All buffs** card and an **Own group threshold** link when a single buff needs its own number.
- **Smart group spells** that check who still needs the buff before spending reagents.
- **Group check** shows missing or low-rank buffs and missing consumables before a pull. Enable **Group check** under **Settings → Features**, then open **Tools → Group check** to configure the quick strip or preview a sample raid while solo. Use `/bt check` or Ctrl-click the minimap button while grouped. Use the compact strip for a quick look or open Details for player-by-player coverage and a party or raid report.
- **Paladin blessing plans** with separate party/raid choices, priorities that adapt as spells are learned, subgroup overrides and remembered player exceptions. Fixed manual choices stay fixed.
- **SmartShift for Druids and Shamans:** optionally offer your previous form after a BuffTap buff or cleanse shifts you out. Returning takes another click or binding press and is always silent.

## 🗺️ Situational reminders you build yourself

Want a Fire Protection reminder in Onyxia's Lair, swim gear underwater or your weapons back after fishing? Enable **Situational** in **Features**, then open **Tools → Situational** and switch it on.

1. Select **Choose a rule to add** or drag an item from your bags.
2. Pick a zone, dungeon or biome and add conditions such as swimming, riding or being in a group. Use **Add my location** to start where you're standing or **Add an exception** to exclude a place.
3. Choose **Click it in the window**, **Use my BuffTap reminder** for your regular binding, or a reminder only.

Type `/bt here` to toggle the Situational window. **Equip ready gear** equips the pieces in the preview. **Restore usual gear** puts your previous equipment back. Gear rules can swap items outside combat. Buffs and consumables always wait for your input.

## 💧 Cleansing, in combat and out

Cleansing and resurrection are included in the recommended setup for classes that can use them. Enable or adjust cleansing on the **Cleanse** page to remove poisons, curses, diseases and magic from you, your group, your target and, if you like, nearby players.

- **Smart spell choice:** uses Abolish Poison or Abolish Disease when learned, otherwise the plain cure, and lets an active Abolish keep working.
- **Its own sound and a border in the debuff's colour,** so a cleanse is easy to tell from a buff.
- **Never cleanse list,** shared by all your characters, with dangerous debuffs such as Mutating Injection already on it. Shift + right-click a cleanse reminder to add its debuff.
- **Resurrection:** Druids, Priests, Paladins and Shamans get their normal resurrection spell offered for dead group members or a dead player they target. Druids can optionally allow Rebirth too.

**Combat cleansing** works independently of **Cleanse & resurrection**. Enable it in **Features**, then open **Cleanse → Combat cleansing** and choose **Yourself** (main icon), **Party and raid**, or both. Both switches start off. Left- or right-click the indicated frame during combat. Hover for its spell guide. Combat displays stay silent and your usual buff binding stays unchanged.

The group grid has 18–64 px icons, configurable spacing, growth, subgroup layout and colors. Move frames shows all 40 positions at actual size, even solo; only current members appear during play. Layout changes wait until combat ends.

The personal combat option retains an invisible click area throughout combat, even without a warning. Never cleanse exclusions cannot be guaranteed in combat, so decide whether removing the debuff is safe before clicking. Direct combat clicks follow current unit slots and do not apply BuffTap's blacklist or PvP protection. Ordinary out-of-combat cleansing keeps its existing safeguards. Resurrection reminders remain outside combat.

## 👥 Nearby buffing & quick party invites

Share buffs with nearby players from a **compact, movable window**, with class-coloured names and missing-buff icons. Click a player or use your normal mouse-wheel or key binding to apply the next buff.

With **Target** and **Nearby** buffing on, select a friendly player outside your group to pin them at the top. Look for the gold crosshair. Your Target spell choices still apply. Their row stays handy for an invite while the highlight moves to the next player who needs a buff. If Nearby buffing is off or paused, Target works as usual.

The highlight uses class colours by default. Change its colour or strength under **Customization → Nearby window → Row highlights**.

- **Configurable list** with 2–40 visible rows (five by default), a scrollbar and support for up to 40 detected players.
- **Optional all-players view** keeps nearby strangers listed after buffing, with a small header icon to switch views.
- **One-click social buttons** beside player names: invite, suggest an invite to your leader, or ask to join their group, whichever the game offers.
- **Ask for a buff you are missing** with a polite whisper to a nearby Mage, Priest, Druid or Paladin.
- **See whether each cast worked:** after you buff or cleanse a nearby player, their row briefly turns green, or red with the reason, such as out of range.
- **Friend and guildmate alert (optional):** a friendly sound and a brief row highlight when a friend or guild member shows up nearby, so you never walk past them unnoticed.
- **Independent controls** for nearby buffing, the player list and invitation buttons on the **Nearby** page. **Shift-left-click the minimap icon** to toggle the window.
- **Choose which buffs to share.** On the **Target** page, each spell has separate **Target** and **Nearby** switches. Current party and raid members also follow your **Groups** settings. Group members leave the list when no eligible buff is queued.
- **Quiet buffing,** with no extra reminder icon or notification ding.

**Friendly player names must be enabled,** normally with **Shift+V**; full health-bar nameplates are not required. Nearby is included in **Everyday** for every class, and a short guide explains how it works. Every cast and invitation requires your input, and Nearby can stay open during combat for social controls; buff casting waits until combat ends. Nearby skips players who are fighting when choosing whom to buff automatically. With Target and Nearby buffing enabled, you can still select one yourself. Helping them can pull you into combat. PvP protection still applies.

## ⚔️ Keep your weapons ready

Maintain **Rogue poisons, Shaman imbues, supported Mage imbue scrolls, Warlock Firestones and Spellstones, oils, sharpening stones, and weightstones** through the same convenient binding.

Choose poisons and compatible oils/stones independently for each hand; Shaman imbues, Mage scrolls and Warlock stones use the main hand. Set your refresh timing and decide whether different existing effects may be replaced. Preferences remain saved when supplies run out.

With **Weapons** enabled, new characters start with weapon buffs set to remind and apply, with missing oils, stones and poisons skipped (Skip when I have none; unarmed hands are always skipped). Characters you already set up keep what they have.

## 🧪 Consumables without the bag search

Choose supported **food, flasks, elixirs and utility buffs** with search and an in-bags filter. Pick **Keybind** to use your regular BuffTap binding or **Click** for separate consumable icons. Food and Flask Auto can filter by effect type, then pick a usable item by list order, lowest stock, or lowest level. Weapons and Consumables have separate setups for **Solo**, **Group**, **Dungeons and raids**, and **Raids only**, with optional per-spec settings.

The **Supplies** page tracks stock for your selected consumables and weapon items, plus custom carried items, with optional warnings, private alerts, sounds and ready-check summaries. Consumable reminders and stock warnings start off.

## 🔥 Camping & sleeping bag

Keep Camp Benefits and your sleeping bag's Well-Rested bonus in view with an optional, separately movable reminder. Check stacks and timers, snooze reminders, and open a compact tray for carried camp items and profession recipes. Customize its icon and text independently. Every craft or placement requires your click; food stays under Consumables.

## ✨ Helpful extras, when you want them

Enable Hunter/Warlock pet readiness, personal Healthstone creation, Soulstone upkeep for yourself, a healer or an assigned player, Paladin Oath of Light upkeep, Mage mana gem creation, or class and gathering tracking reminders. Dismiss unwanted reminders, reduce repeated stronger-effect errors, or optionally thank players who buff you while questing solo. These live under **Tools → Conveniences** and **My buffs → Class helpers**, and each can be enabled individually.

## 🎨 Make it your own

Show your reminders as simple **icons** or as detailed **Cards**. The large card is what your BuffTap key does now, and small cards show what comes next. Choose a style for each size, such as WoW Classic, WoW Forever, your class or a slim Minimal look, under **Customization > Cards**. You can reduce or turn off cast animations there.

Preview your class buffs under **Customization → Cards**. Choose **Full** under **Display & animation** to see all five cast effects. The 52 paintings across the classes are softer on queued cards so your next cast stands out.

Open **Customization** for live previews of your reminders, with separate Buff reminder, Camping, Supplies, Nearby window, Binding & sound and Interface sections. Use arrows to arrange buff priorities. Pick a Classic or Modern square icon, move and resize the reminder, and adjust opacity, label fonts and colors, timers, and glow. Place reminder text above, below, or beside the icon, and resize the Click-mode consumable icons independently. Choose a gold, class or custom interface accent and window scale. Blizzard Edit Mode can also move Nearby, Camp, Supplies and detached Manual consumables. Every page follows the same layout, with a switch per row and its current value on the right, and explanations in tooltips. Times read the way you say them: 5 min, or type `5m` or `90s`.

Optional Buff Queue icons can show upcoming buffs, while Combat Expiry can warn when one of your own buffs is expected to run out during a fight.

The main, Camp and Supplies reminders have independent text font, size, color, outline and spacing controls. Choose reminder, low-stock and camp sounds from BuffTap's own set, game sounds or installed SharedMedia packs, preview them, and control alert frequency. Ordinary buff reminders pause while mounted. You can also pause them in cities and inns.

Run the setup again any time from **Diagnostics > Run initial setup** (or `/bt setup`), and right-click the minimap icon for quick controls or a temporary pause. Open settings from the draggable minimap button or enable an optional LibDataBroker display alongside, or in place of, the standard reminder. BuffTap supports all 11 WoW client locales. In **Customization → Interface**, choose the menu language and set **Outgoing message language** separately for buff requests and thank-you whispers.

**Can't find a setting?** If a page is missing, check **Settings → Features** first. Type in the search box at the top of the sidebar, or use `/bt find` followed by a few words such as food hover or oil dungeon. If no reminder is showing, **Diagnostics > Why nothing shows** checks the usual reasons line by line without changing anything. **Reset all settings** on the same page starts over.

## Downloads and support

[Download on CurseForge](https://www.curseforge.com/wow/addons/bufftap) · [Latest GitHub release](https://github.com/Hitshade/BuffTap/releases/latest) · [Changelog](addon/BuffTap/CHANGELOG.md) · [Report an issue](https://github.com/Hitshade/BuffTap/issues/new/choose)

Found a problem? Include your class and level, addon version, game build, relevant feature, expected behavior and steps to reproduce it.

---

**MPL 2.0.** See [LICENSE](LICENSE) and the bundled license notices in `addon/BuffTap`. Game data and artwork belong to their respective owners. Developed with AI-assisted coding and review.

## Repository layout

- `addon/BuffTap` is the addon exactly as shipped. Copy this folder into `Interface/AddOns`.
- `tests` holds the mocked Lua 5.1 test suite (see [CONTRIBUTING.md](CONTRIBUTING.md)).
- `tools` holds the generators and audits used to build the spell and consumable catalogs.
- `docs` and `research` hold design notes and evidence; older release notes and review records are in `docs/archive`.
