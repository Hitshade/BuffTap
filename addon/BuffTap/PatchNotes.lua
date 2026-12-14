-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
local _,B=...
-- Keep the ten most recent releases within a 24 KiB content ceiling.
B.PatchNotes={
 {version="1.33.0",title="Group check",items={
  "Check your party or raid before the pull. In a party, each player gets a row showing what they’re missing and icons for their active effects. In a raid, buffs and consumables are listed by what’s missing, with player names and subgroup numbers. Click a subgroup to focus on it.",
  "Choose what matters for this run. Check class buffs, auras, food, flasks, or elixirs. Class buff checks account for who’s available to cast them. Consumables are checked in dungeons and raids by default. Turn on Group check everywhere under Consumables to check them in outdoor groups too.",
  "Share confirmed gaps. Click Report to party or Report to raid to send a fresh check to group chat. Players whose buffs can’t be read are shown as unavailable and left out of the report.",
  "Open it when you need it. Type /bt check or Ctrl-click the minimap button. Drag the title bar to move the window. Under Conveniences > Group check, you can choose when it opens automatically or enable Open on ready check for party leaders, raid leaders, and raid assists. The window is available while grouped and closes when combat starts.",
  "Thanks to Ollv3 and Fastpoke for helping shape the replacement for the old party coverage window."}},
 {version="1.32.15",title="Poisons while stealthed",items={
  "Applying a poison does not break Rogue Stealth, so BuffTap now offers missing or expiring poisons while you are stealthed. Other protections still apply: oils, stones, buffs and consumables stay paused in Stealth, and nothing is offered in combat.",
  "Thanks to mexyn, whose request to see poison reminders in Stealth led us to check whether poisons could be applied there."}},
 {version="1.32.14",title="Weapon reminders in battlegrounds",items={
  "Selected poisons and other weapon buffs can now be offered out of combat in battlegrounds when weapon enchant information is readable.",
  "Warlocks can also get a reminder to create a missing weapon stone when the required weapon and inventory checks succeed.",
  "Thanks, mexyn, for reporting the missing Rogue poison reminders in Alterac Valley."}},
 {version="1.32.13",title="Reliability and safety fixes",items={
  "The reminder icon now returns right after combat, death or dismounting, and recovers by itself from a rare setup error instead of staying hidden until you reload.",
  "Cleanse no longer offers a spell that could also remove a debuff on your Never cleanse list, such as Mutating Injection. BuffTap waits if it cannot safely read the debuffs.",
  "Resurrection is never offered for an enemy player's corpse. Buff pets notices a group member's new or replaced pet straight away.",
  "With per-spec settings on, BuffTap waits instead of using your shared setup while the game has not yet reported your active spec.",
  "Weapon and poison reminders and the Weapons page status are now translated. Chinese and Korean are marked unavailable when this game client cannot load their font.",
  "Less background work in busy raids. Reset everything now resets your own profile in place instead of leaving an unused copy behind."}},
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
  "Thanks to tinect for the weapon Auto selection idea that inspired these filters!"}}
}
function B:PatchNotesUnread()
  return self.profileDB and self.db.optionsPatchDot~=false and self.profileDB.global.patchNotesSeen~=self.version
end
function B:MarkPatchNotesRead()
  if self.profileDB then self.profileDB.global.patchNotesSeen=self.version end
end
