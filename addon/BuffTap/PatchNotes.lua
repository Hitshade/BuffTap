-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
local _,B=...
-- Keep the ten most recent releases within a 24 KiB content ceiling.
B.PatchNotes={
 {version="1.34.14",title="Group reminders respect stronger buffs",items={
  "BuffTap waits for a known stronger buff on a party or raid member to wear off before offering a weaker rank.",
  "If the game rejects the cast and BuffTap cannot identify the stronger buff, it checks again after a short delay. Thanks, Lufia_TM, for reporting this!"}},
 {version="1.34.13",title="Clearer Supplies removal",items={
  "Supplies now shows Remove on every item. Hover a disabled button to see where to change the selection that added it.",
  "Thanks, techwolf, for suggesting this!"}},
 {version="1.34.12",title="Dungeon tank reminders and side labels",items={
  "Paladins can turn on Only as dungeon tank on the Righteous Fury row in My buffs. BuffTap checks for the assigned Tank role in a dungeon.",
  "Place reminder text to either side of the icon under Customization > Buff reminder > Visible labels > Position.",
  "Thanks, Jonexe, for the suggestions!"}},
 {version="1.34.11",title="Mage mana gems and familiars",items={
  "Open My buffs > Class helpers and turn on Conjure a mana gem for a reminder when you are missing your highest learned gem.",
  "Choose Rat, Frog, or Cat Familiar under Consumables > Utility > Choose > Familiar scrolls. The reminder waits while any familiar buff is active.",
  "Thanks, Bendo14, for suggesting mana gem and familiar support!"}},
 {version="1.34.10",title="Resize Click-mode consumable icons",items={
  "Open Customization > Buff reminder > Layout and adjust Click icon size. The preview and your Click-mode icons resize, even if you have detached them.",
  "Thanks, justme_39365, for suggesting this!"}},
 {version="1.34.9",title="Controller bindings and action-bar macros",items={
  "Press and release a controller button in Customization > Binding & sound > Set binding. Use Set Nearby key if you want a separate keyboard or controller button for nearby players.",
  "To put BuffTap on your action bar, choose Create action-bar macro under Quick access. Open /macro and drag the macro from General Macros to your bar. It follows your main buff queue, including consumables set to Keybind.",
  "If you want a second action-bar slot just for Nearby, choose Create Nearby macro. This separates Nearby from the main queue. Turn off Separate Nearby slot to put Nearby back on your main binding if you have no Nearby key.",
  "Thanks, Trickerie, for asking for a BuffTap macro for the Gamepad UI!"}},
 {version="1.34.8",title="Rumsey Rum and Utility categories",items={
  "Find Rumsey Rum Light, Dark, and Black Label under Consumables > Utility > Choose > Alcohol. Thanks, Drakamas, for the suggestion!",
  "Expand the new Utility categories to browse. Choose one Alcohol buff and one Blasted Lands buff per setup."}},
 {version="1.34.7",title="Stat scroll reminders",items={
  "Find stat scrolls under Consumables > Utility > Choose. Expand Scrolls and tick the rank you carry.",
  "Scroll reminders wait while a stronger scroll or a known overlapping buff is active."}},
 {version="1.34.6",title="Sleeping bag reminders follow your bags",items={
  "The Sleeping Bag XP reminder hides when you leave your Cozy Sleeping Bag in the bank. It can return as soon as you carry the bag again."}},
 {version="1.34.5",title="Buff rank upgrades and a compact Group check",items={
  "BuffTap reminds you when you can upgrade a lower-rank buff on yourself or an eligible ally in a dungeon or raid.",
  "Group check and its chat reports distinguish low-rank buffs from missing buffs.",
  "The quick strip stays on one row and switches to icons and counts when space is tight. Close Details to bring it back if gaps remain."}},
}
function B:PatchNotesUnread()
  return self.profileDB and self.db.optionsPatchDot~=false and self.profileDB.global.patchNotesSeen~=self.version
end
function B:MarkPatchNotesRead()
  if self.profileDB then self.profileDB.global.patchNotesSeen=self.version end
end
