-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
local _,B=...
-- Keep the ten most recent releases within a 24 KiB content ceiling.
B.PatchNotes={
 {version="1.32.12",title="Language override and all-language picker",items={
  "Fixed a load-order bug where BuffTap saved your language choice but reverted to the game client's language after reloading the UI. Thanks to GhostvOne for confirming the issue.",
  "You can now choose any of BuffTap's supported languages under Customization > Interface > Language, or use /bt language <code|auto> and reload to switch.",
  "Chinese and Korean choices show readable English names before switching, and /bt language enUS provides a quick ASCII way back if a client font fails to load.",
  "Improved spacing for longer labels on several settings pages."}},
 {version="1.32.11",title="Performance, polish and reliability",items={
  "Reduced redundant inventory, talent, and aura work during normal refreshes, group checks, and raids.",
  "Filtered unrelated world unit updates out of combat cleanse and thank-you listeners so BuffTap stays quieter in busy areas.",
  "Saved role marks now export with full profile backups, pressing Enter submits profile creation and rename dialogs, and disabling short buffs updates Nearby immediately.",
  "Improved multi-class group check-up messages, search terms for outgoing message language, and label spacing across languages, with added combat and restricted-data safeguards."}},
 {version="1.32.10",title="Supplies, setups and chat",items={
  "Supplies quantities save when you leave the field. Escape cancels your edit. Charged coatings show remaining uses.",
  "Preserved custom Supplies thresholds on cross-class import, weapon choices during startup, and Nearby preferences on shared profiles.",
  "Corrected weakest-first ordering for consumables with shared stat bonuses and cleaned up the picker fallback label.",
  "Consumable choices follow the selected scenario and spec. Buff requests keep accented characters intact.",
  "Thanks to user_8o4xyajxbiv95cu3 for the feedback on Supplies."}},
 {version="1.32.9",title="Patch notes layout fix",items={
  "Choose the language for buff requests and thank-you whispers under Customization > Interface. English includes known buff names, even on a translated game client.",
  "Thanks to GhostvOne for reporting the outgoing message language issue.",
  "The recent-updates notice and release link now stay clear of the scrolling patch notes."}},
 {version="1.32.8",title="Easier consumable browsing",items={
  "Browse collapsible Elixir groups by benefit. Comparable Food, Flask and Elixir effects run from weakest to strongest.",
  "Utility rows show what each item does. Natural Flasks show where their extra bonuses apply.",
  "Elixir and Firewater descriptions reflect the December 11 hotfix.",
  "Run Full check-up in Diagnostics for more detail on skipped group members and why BuffTap offered a single cast.",
  "Fixed the chooser scrollbar on first open and the overlapping reset confirmation."}},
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
  "Improved combat binding cleanup, reminder effects, thank-you backup handling and diagnostic privacy."}}
}
function B:PatchNotesUnread()
  return self.profileDB and self.db.optionsPatchDot~=false and self.profileDB.global.patchNotesSeen~=self.version
end
function B:MarkPatchNotesRead()
  if self.profileDB then self.profileDB.global.patchNotesSeen=self.version end
end
