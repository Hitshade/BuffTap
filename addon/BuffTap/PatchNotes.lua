-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
local _,B=...
-- Keep the ten most recent releases within a 24 KiB content ceiling.
B.PatchNotes={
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
}
function B:PatchNotesUnread()
  return self.profileDB and self.db.optionsPatchDot~=false and self.profileDB.global.patchNotesSeen~=self.version
end
function B:MarkPatchNotesRead()
  if self.profileDB then self.profileDB.global.patchNotesSeen=self.version end
end
