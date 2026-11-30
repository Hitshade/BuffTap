-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
local _,B=...
-- Keep the ten most recent releases within a 24 KiB content ceiling.
B.PatchNotes={
 {version="1.30.6",title="More food on the menu",items={
  "Consumables now recognizes eight more buff foods, including Undermine Clam Chowder, Prowler Steak and Sunrise Omelette. Murloc Fin Soup and Goblin Deviled Clams have corrected effects and descriptions. Your existing Auto food priorities stay the same. Thanks to tholo for reporting the missing chowder."}},
 {version="1.30.5",title="Clearer in your language",items={
  "Customization > Interface now lets you choose Automatic or English for all your characters. Reload to apply your choice. Spell and item names keep the game's language.",
  "Supplies explanations and stock messages stay translated when the page updates. Missing translations and several unclear labels have been filled in or revised. Thanks to Xprit44 for pointing out the confusing Supplies hint. Native-speaker suggestions are always welcome."}},
 {version="1.30.4",title="Cleanse until the last moment",items={
  "Cleansing no longer stops offering a removable debuff in its final three seconds. Your usual cleanse reminder stays usable while the debuff is still active. Never cleanse exclusions still apply outside combat."}},
 {version="1.30.3",title="Group buffs, even for one",items={
  "Group spell thresholds can now go down to one player for every class, including Greater Blessings. Choose one under Groups to prefer group spells even when only one eligible player needs the buff. Existing defaults are unchanged. Thanks to Pepperybacon for suggesting this for Legacy builds."}},
 {version="1.30.2",title="A better fit for your group",items={
  "Group buffs now count across the raid. Classes and pets that do not benefit from a buff no longer hold up a useful group cast. Your explicit exclusions and different blessing assignments still matter.",
  "Mixed-level groups use the same ten-level rank allowance as ordinary buffs. Raid-wide spells are prepared on you, so they do not depend on another player's direct casting range.",
  "Rejected or persistently incomplete group casts can temporarily offer single buffs instead. PvP protection no longer holds up buffing inside dungeons or raids. Thanks to the player whose Arcane Brilliance report prompted this review."}},
 {version="1.30.1",title="A lighter touch",items={
  "Combat cleansing reuses its existing controls when you change their look or learn new spells, keeping repeated adjustments lighter. Unchanged group frames no longer get laid out again on every update.",
  "Elixirs and Utility now explain their Everywhere or Dungeons and raids choice correctly. Combat cleansing controls are translated into German, Spanish, French and Brazilian Portuguese, with clearer click-safety guidance.",
  "Direct combat clicks use the player currently in each slot and bypass BuffTap's blacklist and PvP protection. Never cleanse exclusions are not guaranteed in combat. Check the player and debuff before clicking."}},
 {version="1.30.0",title="A helping hand, mid-fight",items={
  "Combat cleansing is here, by popular request! Open Cleanse > Combat cleansing to enable a personal warning, a party and raid grid, or both. Click the indicated L or R mouse button to cleanse. Your usual buff binding stays unchanged, and combat warnings stay silent.",
  "Make the grid your own with 18–64 px icons, spacing, growth, subgroup layout and colors. Move frames shows all 40 positions at actual size, even while solo. Only present members appear during play; layout changes wait until combat ends.",
  "The personal combat option follows your main icon and has an invisible click area throughout combat, even without a warning. Never cleanse filters cannot be guaranteed in combat, so choose whether removal is safe before clicking. Both combat options start off.",
  "Cleansing has faction artwork, tidier controls and a roomier Never cleanse list. Classes without resurrection get that space back too. Thanks to everyone who asked for combat cleansing and helped shape it.",
  "Nearby keeps its low-mana notice visible alongside the player list, without lighting your main reminder."}},
 {version="1.29.4",title="Mana waits in the right place",items={
  "Nearby saving mana no longer lights up the main reminder when your buffs are already up. The main icon still shows Waiting for mana when a needed main action cannot be cast. Nearby keeps its own pause notice."}},
 {version="1.29.3",title="Food for the road, buffs for the group",items={
  "Consumables now lets you choose Everywhere or Dungeons and raids for each category. Keep food reminders on while leveling without being asked to use your flask. Your previous location choices are preserved.",
  "Helpers > Buff requests now has an optional Party and raid switch. Party and raid members now use the request icons in the Nearby list, just like other nearby players. Click an icon to ask for buffs you are missing. Uses your existing message and buff choices; nothing is sent automatically. Groups has a shortcut too.",
  "Extra equipped bag slots are now included when checking camp items, discovering consumables and checking space for class items. Two more versions of Tender Wolf Steak and Grilled Squid are recognized."}},
 {version="1.29.2",title="A few loose ends, tied up",items={
  "Resurrection reminders now keep their spell ready when you use your binding or click. Cleansing and resurrection wait when the game cannot confirm the spell is ready.",
  "Out-of-range Nearby players no longer appear on your main reminder. With greyed reminders enabled, a missing cleanse on your group or friendly target can now show there, and returns to a normal reminder when they are in range.",
  "Thanking players outside your group waits for reliable group information, so a temporarily incomplete roster is not mistaken for a stranger.",
  "Clearer wording and more translated labels, with some cleanup behind the scenes. Your settings are kept."}},





}
function B:PatchNotesUnread()
  return self.profileDB and self.db.optionsPatchDot~=false and self.profileDB.global.patchNotesSeen~=self.version
end
function B:MarkPatchNotesRead()
  if self.profileDB then self.profileDB.global.patchNotesSeen=self.version end
end
