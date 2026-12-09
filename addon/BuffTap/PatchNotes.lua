-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
local _,B=...
-- Keep the ten most recent releases within a 24 KiB content ceiling.
B.PatchNotes={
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
 {version="1.30.16",title="Weapon reminders where you want them",items={
  "Weapons now offers Everywhere or Dungeons and raids in its settings card. Applies to oils, stones, poisons and class imbues, with separate Party, Raid and spec choices. Everywhere keeps the previous behavior. Thanks, robotrex71457!"}},
 {version="1.30.15",title="A second chance nearby",items={
  "Nearby can keep a player with an available nameplate in a deferred row after a range or sight failure. Your binding skips that player/spell for 10 seconds; click their row to retry sooner. Deferred rows move below others when you are not hovering the list. Thanks, Fastpoke!"}},
 {version="1.30.14",title="A quieter Nearby and room for more supplies",items={
  "Buff requests now include Thorns. Show potential providers is renamed to explain that it can add players to Nearby, not just sort them. Requests still need your click.",
  "Groups now offers Tanks for Amplify Magic, and Tanks or Healers for Dampen Magic. Existing buff choices stay as they were.",
  "Thank you, tinect, for the request improvements, and abrockhoff for suggesting the Mage role choices!",
  "Supplies now accepts Warn below and Want values up to 9,999, useful for arrows and other large stocks. Thanks, Jackster_s!",
  "Customization > Nearby window has Hide idle and paused text. Explanations remain available on hover; invites and requests stay available.",
  "Choose consumables from the icon now works on separate Manual food, flask and elixir reminders too. Thanks, Fastpoke, for the feedback!"}},
 {version="1.30.13",title="Ready after reviving",items={
  "Buff reminders check again promptly after you recover your corpse or accept a resurrection, including when the game takes a moment to update your character."}},
 {version="1.30.12",title="A little less hesitation nearby",items={
  "While solo outdoors, Nearby can offer another missing blessing when the existing blessing's caster is unknown and fallback is enabled. Recent successful casts help prevent repeated swapping. An initial replacement is still possible.",
  "Your known blessings stay protected. Direct Target, groups, dungeons and battlegrounds keep their existing rules. Thanks to Gisborne for raising this!"}},
 {version="1.30.11",title="A little help from your group",items={
  "Party and raid buff requests can now list group members without friendly nameplates. Enable them in Helpers, then use Nearby to ask for selected buffs you are missing. Main-icon and minimap tooltips also show who might help.",
  "Optional Dungeon chat sends your clicked request to group chat in a five-player dungeon. It starts off; whispers remain the default and the three-minute wait per player still applies.",
  "More Nearby messages, tooltips and Supplies explanations are translated.",
  "Thank you, tinect, for contributing the group-request improvements, translation fixes and tests!"}},
 {version="1.30.10",title="Personal buffs in battlegrounds",items={
  "My buffs now has an optional Rebuff after BG deaths switch. After you die, use your usual binding outside combat to work through selected personal buffs on the main icon. It starts off.",
  "Hidden buffs use an unverified rebuff checklist, not live detection. Buffs from others, later expiry and dispels may go unseen. Leaving or reloading clears the checklist. Readable personal buffs still use normal checks and refresh timing. Thanks to user_qgcre5cpsukgxn3x for asking about battleground support."}},
 {version="1.30.9",title="A timely sleeping-bag reminder",items={
  "Sleeping-bag XP now warns before it expires even away from camp. Missing buffs and incomplete stacks still follow your Warn away from camp preference, and your usual pause and sound choices still apply. Thanks to B-nayas for reporting this."}},

}
function B:PatchNotesUnread()
  return self.profileDB and self.db.optionsPatchDot~=false and self.profileDB.global.patchNotesSeen~=self.version
end
function B:MarkPatchNotesRead()
  if self.profileDB then self.profileDB.global.patchNotesSeen=self.version end
end
