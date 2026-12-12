-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
local _,B=...
-- Keep the ten most recent releases within a 24 KiB content ceiling.
B.PatchNotes={
 {version="1.32.7",title="Auto food and flasks by benefit",items={
  "Browse Food and Flask by benefit. Click a category to collapse it, or search directly for an item.",
  "Food and Flask item choosers now offer an optional Auto type, such as Strength food or a Mana flask. Any type keeps the previous behavior. Select Auto first if you have a specific item chosen.",
  "Lowest stock first and Lowest level first work within your chosen type. If you carry no matching item, Auto does not substitute another benefit. Scenario and spec setups keep their own choices.",
  "A specific chosen item still takes priority. Existing food and flask buffs are preserved, and ordinary use restrictions remain.",
  "Reviewed the consumable mappings and clarified Flask benefits, including the zone-limited extra bonuses on Natural flasks.",
  "Thanks to tinect for the weapon Auto selection idea that inspired these filters!"}},
 {version="1.32.6",title="Item choices for each situation",items={
  "Weapons and Consumables now have Solo, Group, Dungeons and raids, and Raids only buttons below the spec controls, replacing the old Where dropdowns. Existing location choices move into their matching tab automatically.",
  "Changing a choice gives that tab its own settings. Unchanged tabs follow broader choices: Raids only takes priority over Dungeons and raids, then Group, then Solo. Use Follow broader setups to undo a tab's changes.",
  "Different settings per spec still works: choose the spec first, then its situation button. Simply viewing another button does not change which setup is active.",
  "Fixed the off-hand weapon switch overlapping the Oils and stones heading on some classes, and clarified the footer message in town when weapon or consumable reminders stay active while resting.",
  "Thank you, noci__, for highlighting the need for different weapon imbues while solo and grouped!"}},
 {version="1.32.5",title="Easier searches and automatic weapon coatings",items={
  "Settings search recognizes more everyday words and phrases in every supported language, including whispers, food choices, low-stock alerts and dungeon-only weapon reminders. English searches still work.",
  "Find the English language option using its local name. Search handles more Chinese phrases without spaces, common word endings and compounds, and keeps exact setting names easy to find.",
  "Weapons > Oils and stones has optional Auto choices for spell damage, healing and mana, or melee. Each hand selects a suitable usable item from your bags. An active coating in the chosen group is kept until refresh time; other coatings are left alone.",
  "The None choice now explains that it stops oil and stone reminders for that hand without changing your class weapon buffs.",
  "Thank you, tinect, for the automatic coating choices, clearer tooltips and tests!"}},
 {version="1.32.4",title="Full language support across WoW",items={
  "BuffTap now supports all 11 World of Warcraft client languages. Added Russian, Simplified Chinese, Traditional Chinese, Korean and Italian alongside English, German, Spanish, French and Portuguese.",
  "Chinese and Korean clients automatically use native game fonts for the BuffTap settings window and reminders so menus, spell names and player names remain clear, including when you choose the English language override.",
  "Settings search now understands Russian, Chinese, Korean and Italian queries, including accent-free searches and common short words.",
  "Improved wording and consistency across German, Spanish, French and Portuguese, and finished translating remaining tooltips, stock messages and the manual thank-you button. Patch notes remain in English."}},
 {version="1.32.3",title="More dependable reminders and clearer choices",items={
  "Target choices work independently of My buffs. Nearby buff requests automatically include players who can help, without a second provider switch.",
  "Consumables and Weapons follow their own resting switches. Pausing ordinary buffs in town no longer pauses those reminders too.",
  "Paladin role priorities and skip choices survive reloading. Group queue icons honor group assignments even when that blessing is off for personal reminders.",
  "Blessing requests avoid asking a known provider to replace their own blessing, while still allowing missing blessings from other Paladins. Each request asks for one blessing; the existing per-player cooldown remains.",
  "Fixed reminders after using the last consumable and restocking, and separated Abolish Poison from Abolish Disease checks. Soulstone healer mode waits for an unavailable healer instead of switching to you.",
  "More consistent settings search, class choices before learning spells, reset controls and button alignment. Older profile imports keep class tools safe and do not restore retired setup layers.",
  "Improved combat binding cleanup, reminder effects, thank-you backup handling and diagnostic privacy."}},
 {version="1.32.2",title="Your blessing, your spec",items={
  "Personal blessing reminders keep an enabled blessing you applied yourself, such as Wisdom, instead of replacing it with a higher-priority Kings. It still refreshes when due. Group buffing keeps its existing assignments.",
  "My buffs priorities now save separately when Different settings per spec is enabled. Every buff row shows the spec you are editing; buff refresh timers remain shared.",
  "Thank you, antarek and Skjoldur, for reporting the blessing and spec behavior!"}},
 {version="1.32.1",title="Tidier pages and a clearer way back",items={
  "New on Consumables: Hide when out of stock. When it is on, the Click icon for something you have run out of goes away instead of sitting there greyed out with a 0. It is off unless you turn it on.",
  "A Back button now appears at the bottom of the sidebar whenever a link takes you to another page, such as Friend sound, Window appearance, Customize look or Open Nearby. One click returns you to where you were.",
  "Scrolling is smoother everywhere. My buffs, Groups, Target, Blacklist, Diagnostics and the rest glide the way Patch notes does. Lists made of whole rows still move one row at a time.",
  "Real pictures instead of question marks: the Minor Wizard Oil row on Supplies, food and elixir rows, tracking, Camping and the click icons now show the proper item or spell icon. Nothing selected shows a red circle with a cross.",
  "Consumables rows are easier to read. What you have in bags and the Auto order note sit on one line under the item, and the Refresh slider can always be changed, even while that consumable is switched off.",
  "A few more tidy-ups: more room for the thank-you message, a rearranged Appearance card for Combat cleansing (Class colors is now a short switch), taller Blacklist lists, lined-up Diagnostics buttons, and a Groups page that no longer offers a different party choice per buff, since in a party it is just yes or no."}},
 {version="1.32.0",title="A calmer, clearer BuffTap",items={
  "BuffTap has grown substantially since its release, and the settings started to look more intimidating than they should. This redesign keeps every tool and every option. It just makes them easier to find, read and use.",
  "Every page follows the same recipe: a banner picture on top, titled cards, and one switch per row with its current value on the right. Pages show everything at once now, with no More options bars to open, and explanations live in tooltips.",
  "A calmer look: softer panels, fewer outlines, a banner picture on each page, popups and menus that stand out from the window behind them, and a sidebar grouped into Buffing, Items and Settings. Helpers is now Conveniences, and Buff requests moved to the Nearby page.",
  "Times read the way you say them: 5 min instead of 300 sec. Sliders snap to whole minutes past 2 minutes, and you can type 5m or 90s.",
  "One set of choices: My buffs, Weapons and Consumables no longer keep separate Party and Raid copies, since group buffing already takes over when you group up. Different settings per spec still works. Older Party and Raid changes are cleared once when you update, so what you see on each page is what you get everywhere.",
  "Weapons and each consumable can now remind Everywhere, in Dungeons and raids, In any group or Raids only, so flask and oil reminders stay quiet while you quest.",
  "Groups is tidier: an All buffs card for the settings every buff shares, and an Each buff card with a list that says who gets each buff, class icons on every switch, and raid group switches for a single buff kept out of the way until you ask for them.",
  "Conveniences, Cleanse & revive, Nearby, Consumables, Weapons, Supplies and Camping share the new layout, so every page feels familiar. Cleanse lists only what your class can remove, and How Nearby works sits at the bottom of Nearby.",
  "My buffs lost the extras nobody needed. The setup walkthrough moved to Diagnostics as Run initial setup.",
  "A friendlier first run: new players get one page of plain switches and a single Finish setup button, then a page of shortcuts. Esc or the close button counts as Finish. Buffing friendly players you target stays off but is one switch away. Run it again any time from Diagnostics > Run initial setup.",
  "Better starting defaults: new characters begin with weapon buffs on remind and apply, empty hands skipped, a sound for every alert, and readiness helpers for Hunters, Warlocks and Paladins. Characters you already set up keep what they have.",
  "Why nothing shows: Diagnostics > Why nothing shows lists, line by line, whether BuffTap is on, paused, blocked or simply has nothing to do. Reset all settings now sits beside Run initial setup there.",
  "Groups > Each buff: the second group number is now an Own group threshold link. Click it to give just that buff its own number; the shared one still covers everything else.",
  "Customization is tidier: even spacing, compact Camping and Supplies pages, and on Interface the custom colour box only appears when you pick Custom colour.",
  "Fixes: Hawk is no longer hidden while Cheetah is active unless you chose Cheetah, the My buffs list no longer runs under the settings below it, tooltips close as soon as you move away or scroll, Keybind and Click each explain themselves, and buttons in a row share one size."}},
 {version="1.31.1",title="Usability upgrades",items={
  "A round of changes to make BuffTap easier to understand. Nothing here changes how your buffs work unless you choose to change a setting.",
  "Group spells are easier to find. My buffs > Party and Raid now have a Group spells button that opens the group spell settings directly, and the settings say whether you are editing Party or Raid.",
  "Group spells while alone: for Druid, Mage, Priest and Paladin, the Solo tab button Solo group spells lets you pick the group spell (like Arcane Brilliance) or the single-target spell for yourself. It no longer needs Party buffing turned on, and the default keeps things as they were.",
  "Search finds more of what you type, such as lowest stock, blocked players and group spell names. If nothing matches closely, a few Related settings may be suggested.",
  "Clearer wording and tooltips for the resting pauses, Retry reminders, Restore, the blacklist checkbox and Buff requests. Food and Flask show their Auto order under the name.",
  "Layout fixes: a few buttons that sat too close to the header line were moved, and the Auto order line no longer overlaps other text."}},
 {version="1.31.0",title="Find your settings",items={
  "Find a setting: type in the search box at the top of the sidebar, or use /bt find followed by a few words. Results open the right page and highlight the setting without changing anything. Try food hover, oil dungeon or hide nearby text.",
  "Some results also show your current choice, such as where weapon reminders appear or whether a resting pause is on.",
  "Nearby and its window appearance settings now link to each other, and Consumables has a Hover choices shortcut to the matching Helpers option.",
  "Location choices on Weapons and Consumables now have visible labels. Resting pauses, Restore buttons and dismiss tips explain exactly what they cover.",
  "The My buffs light shows whether any personal buffs are selected, and the spec bar names the spec you are in. Blacklist explains what Profiles > Share settings transfers.",
  "Food and Flask can use up older stock: in the item chooser, set Auto order to Lowest stock first or Lowest level first. Either may use a weaker item before a better one. Items above your level are still skipped, a chosen item always wins, and List order stays the default.",
  "Thank you, chinibop, for suggesting the option to use up your remaining food stock first!",
  "Thank you, Fastpoke, for suggesting settings search!"}},

}
function B:PatchNotesUnread()
  return self.profileDB and self.db.optionsPatchDot~=false and self.profileDB.global.patchNotesSeen~=self.version
end
function B:MarkPatchNotesRead()
  if self.profileDB then self.profileDB.global.patchNotesSeen=self.version end
end
