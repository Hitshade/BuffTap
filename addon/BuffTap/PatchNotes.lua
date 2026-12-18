-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
local _,B=...
-- Keep the ten most recent releases within a 24 KiB content ceiling.
B.PatchNotes={
 {version="1.34.4",title="Thank-you, favor, combat and UI fixes",items={
  "Return the favor in Nearby now spots who buffed you far more reliably, including passing players and buffs that arrive right after you log in or reload. It also clears properly once you buff them back.",
  "Manual thank-you prompts and automatic thanks no longer stall behind an unrelated unreadable aura on you, and now offer a THANK whisper prompt if a passing buffer leaves before a delayed thank-you sends.",
  "Moving frames or entering combat now closes and hides the Move bar, Settings, and Camping reminders cleanly instead of reopening or leaving them visible during combat. Exiting Stealth rearms manual consumable buttons right away.",
  "Fixed duplicate or stuck Combat Expiry armor warnings, non-English Combat Expiry duration resets, Nearby Cleanse pauses and main-key conflicts, Paladin Greater Blessings with pets out, and repeated item-data retries.",
  "Improved Options and language support: first-time Enable nearby window keeps its intro visible, sound and font search match translated names, accented sidebar headers stay intact, section icons no longer collide, and missing translations were added.",
  "Thanks to antarek for reporting the missing thank-you and return-buff icons."}},
 {version="1.34.3",title="Oath of Light and Nearby shortcuts",items={
  "Paladins can choose Assign to myself under My buffs > Class helpers to keep Oath of Light on themselves without switching targets.",
  "Open Target buff settings from Nearby to choose buffs and recipients. Paladins can use this shortcut to skip blessing other Paladins.",
  "Queued buffs now check the recipient's role when you click. Find On me through settings search when setting up buffs for tanks or healers.",
  "Group check respects your outgoing message language for blessings and stays closed after you dismiss it. Nearby can reopen with one minimap click inside a dungeon or raid.",
  "Thanks to F_O_R_K_S for the suggestions."}},
 {version="1.34.2",title="Personal buffs in parties and raids",items={
  "When group buffing is off, your own buffs follow the saved Also on me choice.",
  "For buffs set to Tanks or Healers, use On me to follow your role, always include yourself, or skip yourself. Party and Raid can use different choices."}},
 {version="1.34.1",title="Tank-only buffs and you",items={
  "Buffs set to go to Tanks or Healers on the Groups page, such as Thorns for your tank, now treat you like everyone else in your party or raid. You get the buff only while you are marked as a tank or healer yourself, and it skips you when you are not.",
  "Also on me now only matters when a buff goes out by class, so it is hidden while Tanks or Healers is chosen. When you are solo you still always get the buff.",
  "Thanks to Nangz for reporting that Thorns kept landing on them, or never did, no matter how Also on me was set."}},
 {version="1.34.0",title="Group check, quieter and smarter",items={
  "Group check now stays out of the way until it has something to tell you. Instead of opening the full window by itself, a small bar appears only when someone in your group is missing a buff or consumable, such as Fortitude 3 or Food 5. Hover an entry to see who needs it, listed by raid group in raids.",
  "When the last buff is handed out, the bar says Everyone covered and fades away. If nothing is missing, you never see it. If a buff wears off later, it comes back by itself. Drag it anywhere you like and it stays there.",
  "Use Report on the bar to post the list to party or raid chat, or Details to open the full Group check window. Right-click Food, Flask or Elixir to stop checking it for the night, handy for practice pulls.",
  "Group check never claims everyone is ready when it could not see someone. Players who are out of range, offline, dead or unreadable are named as Not checked, both on the bar and in the window, which shows a clear green Everyone is covered only when everyone was actually checked.",
  "Blessings are checked properly for each class. Only blessings that suit a class count, so Might on a mage does not, and you see exactly which ones are missing, for example Wisdom and Kings.",
  "Class buffs, blessings and party auras are always checked now. Only Food, Flask and Elixirs can be switched off. Groups no longer show a No paladin aura warning, just the auras they have.",
  "Leaders who turn on Open on ready check get the bar when something is missing, or one line in chat when the whole group is covered.",
  "Reset position on the Group check card now moves both the bar and the window back to their default places.",
  "Nearby now takes a break in dungeons and raids, where the players around you are your own group anyway, and comes back when you leave. It stays if you ask your group for buffs through Nearby. Want it there anyway? Turn on Show in dungeons and raids on the Nearby page, or open the window yourself.",
  "Thanks to Ollv3 for asking for Group check to stay out of the way when nothing is missing."}},
 {version="1.33.1",title="Blank settings page fix",items={
  "Fixed the settings window sometimes opening to an empty page. If you last viewed Conveniences, entering combat could leave that page blank the next time you opened BuffTap, until you clicked another page."}},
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
}
function B:PatchNotesUnread()
  return self.profileDB and self.db.optionsPatchDot~=false and self.profileDB.global.patchNotesSeen~=self.version
end
function B:MarkPatchNotesRead()
  if self.profileDB then self.profileDB.global.patchNotesSeen=self.version end
end
