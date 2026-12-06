-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
local _,B=...
-- Keep the ten most recent releases within a 24 KiB content ceiling.
B.PatchNotes={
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
  "While solo outdoors, Nearby can offer another missing blessing when the existing blessingâ€™s caster is unknown and fallback is enabled. Recent successful casts help prevent repeated swapping. An initial replacement is still possible.",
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
 {version="1.30.8",title="Ask for the blessings you need",items={
  "Receiving one blessing no longer hides requests for other selected blessings you are missing. The three-minute wait between requests to the same player remains. Thanks to moe0110 for reporting this."}},
 {version="1.30.7",title="A couple of useful extras",items={
  "Headmaster's Charge and Admiral's Hat are optional choices under Consumables > Utility > Choose. Select either alongside Arcane Censer and your other Utility effects. Equipment reminders only work while the item is equipped; BuffTap never swaps your gear. Thanks to user_wd9jcv476g95ecdl for asking about Headmaster's Charge."}},
 {version="1.30.6",title="More food on the menu",items={
  "Consumables now recognizes eight more buff foods, including Undermine Clam Chowder, Prowler Steak and Sunrise Omelette. Murloc Fin Soup and Goblin Deviled Clams have corrected effects and descriptions. Your existing Auto food priorities stay the same. Thanks to tholo for reporting the missing chowder."}},
 {version="1.30.5",title="Clearer in your language",items={
  "Customization > Interface now lets you choose Automatic or English for all your characters. Reload to apply your choice. Spell and item names keep the game's language.",
  "Supplies explanations and stock messages stay translated when the page updates. Missing translations and several unclear labels have been filled in or revised. Thanks to Xprit44 for pointing out the confusing Supplies hint. Native-speaker suggestions are always welcome."}},

}
function B:PatchNotesUnread()
  return self.profileDB and self.db.optionsPatchDot~=false and self.profileDB.global.patchNotesSeen~=self.version
end
function B:MarkPatchNotesRead()
  if self.profileDB then self.profileDB.global.patchNotesSeen=self.version end
end
