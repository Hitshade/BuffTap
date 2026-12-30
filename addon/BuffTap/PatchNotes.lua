-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
local _,B=...
-- Keep the ten most recent releases within a 24 KiB content ceiling.
B.PatchNotes={
 {version="1.36.0",title="Situational reminders for the rules you make",items={
  "Remember building your own WeakAuras triggers? Situational brings that idea to BuffTap. Tell it when you want a buff, an item, or a change of gear.",
  "You don't need it for everyday buffing. My buffs, Consumables and Weapons are still the simplest way to stay covered. Use Situational when you want to fine-tune.",
  "Open Situational and turn it on. Start with Choose a rule to add, or drag a piece of gear or a usable item from your bags onto the page.",
  "Use Add my location to start where you stand, or pick places from the list. Add an exception to skip a place. You can also limit a rule to riding, swimming, being on foot, or playing with a group.",
  "Try a Fire Protection Potion reminder just for Onyxia's Lair, or a Carrot on a Stick rule for riding. Many ready-made rules already have places filled in, and you can change them. Copy a rule to use the same item in a different situation, or copy rules from your other characters.",
  "Choose a separate clickable reminder, Use my BuffTap reminder for your usual binding, or Remind only. Gear can also swap automatically out of combat. Spells and consumables still need your input.",
  "For gear, decide whether to put your usual item back, get a reminder, or leave the new piece on. Use /bt gear to request your usual gear back.",
  "Add Weapons after fishing while wearing your usual gear. Choose how long BuffTap waits after your last fishing cast before offering to put your weapons back.",
  "Gift of Arthas can now be offered to characters without mana. Thanks to rowdy82 for finding the issue.",
  "Rogues: Sebacious, Numbing, Atrophic and Occult Poison share a weapon slot with oils and sharpening stones. If you choose both for one hand, BuffTap gives a compatible oil or stone priority.",
  "Searching for a setting by its full Korean name works again."}},
 {version="1.35.1",title="Class reagents and pet feeding fixes",items={
  "Turn on Track class reagents on the Supplies page for low-stock warnings on Arcane Powder, candles, Ankhs, Flash Powder and other reagents your spells use. It starts off and only warns while supply warnings are on.",
  "Have the Reagent Economy perk? Reagents it covers show Not needed and never warn.",
  "Common reagents start ticked. Tick the others, like teleport runes and Light Feathers, if you want them.",
  "Supplies can track both reagents when different ranks of a group buff use different items. Perk status refreshes when your talents change.",
  "Right-clicking the pet feeding reminder only dismisses it. If the game leaves the targeting cursor open after a feeding attempt, BuffTap tells you how to clear it. Unreadable bag slots no longer cause false pet food warnings.",
  "Warlocks with no Soul Shards are no longer reminded about a missing Firestone or Spellstone. Thanks, Optix!",
  "Create Soulstone reminders wait for your Soulstone cooldown, and weapon stone reminders no longer switch to an out-of-stock icon while you walk."}},
 {version="1.35.0",title="Hunter pet care and smarter Supplies",items={
  "Hunters can turn on Remind me to feed my pet under My buffs > Pet and tracking. The reminder waits while your pet is eating.",
  "Turn on Auto-select pet food to use the cheapest ordinary food that suits your pet, smallest stack first. Buff food is skipped. Food you place in Drag pet food here takes priority.",
  "Hunters with the Lone Wolf talent are no longer asked to call a pet.",
  "On the Supplies page, hunters can turn on Track ammo and pet food. Pet and tracking has a shortcut to it. It follows the ammo you equip and the food your pet eats. It starts off and only warns while supply warnings are on.",
  "Warlocks can turn on Track Soul Shards on the Supplies page. It also starts off and needs supply warnings.",
  "Tick Everywhere beside an item on the Supplies page to be reminded about it outside cities and inns. Ammo, pet food and Soul Shards start ticked.",
  "Search for lock or unlock to find Move reminders. Thanks, tovrin, for both suggestions!"}},
 {version="1.34.15",title="General upkeep and fixes",items={
  "Group check updates coverage more reliably, and group spell reminders account for the ranks they can refresh.",
  "Cleanse and resurrection reminders return after cooldowns. Supplies can still warn you while you rest in cities and inns.",
  "Fixed several class reminders, settings layouts and search results, and reduced repeated aura checks."}},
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
}
function B:PatchNotesUnread()
  return self.profileDB and self.db.optionsPatchDot~=false and self.profileDB.global.patchNotesSeen~=self.version
end
function B:MarkPatchNotesRead()
  if self.profileDB then self.profileDB.global.patchNotesSeen=self.version end
end
