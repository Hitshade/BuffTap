-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
local _,B=...
-- Keep the ten most recent releases within a 24 KiB content ceiling.
B.PatchNotes={
 {version="1.38.0",title="BuffTap, your way",items={
  "We recommend Everyday for most players. Alongside your own buffs, group buffs and friendly targets, you get Nearby, Consumables, Weapons and Cleanse & resurrection. It is the starting point for new characters.",
  "Already playing? Your setup stays yours. Type /bt setup to try the new welcome screen, or open /bt and choose Features to pick exactly what you want on this character.",
  "Prefer just the core buffs? Choose Essentials. Want to check the raid before a pull or swap gear for a fishing trip? Full toolkit adds Group check, Situational, Supplies, Camping and Combat cleansing.",
  "Mix and match even on characters that share a profile. Click Apply and reload to tuck unused features out of your menus and skip their background checks. Bring them back anytime with your settings intact.",
  "Happy with your setup? No preset required. Look under Tools for Situational, Conveniences and the new Group check page. Try a sample raid there, even while solo.",
  "Combat cleansing now works independently. If you enabled its buttons before, they may reappear even with regular cleansing off. Review them under Cleanse > Combat cleansing.",
  "Thanks to demongodlikee for reporting repeat blessing reminders after a battleground resurrection. BuffTap now recognizes more self-buffs across classes, including action bar casts when the game confirms your full name."}},
 {version="1.37.4",title="Fewer repeat alerts",items={
  "Cleansing several nearby players in a row could make the same buff or cleanse reminder chime again. BuffTap now remembers which alerts you already heard.",
  "Changing targets, waiting out a cooldown or stopping to summon a demon or create a Healthstone should be quieter, too."}},
 {version="1.37.3",title="A smoother buff queue",items={
  "After a cast like Shadowform, the next buffs stay in view with dimmed icons while the game checks a short cooldown.",
  "With full animations on, the next card slides into place as you cast. The effect speeds up when the cooldown is nearly over. Your key never waits for the animation.",
  "Class buff sounds now follow the card you can see. Nearby buffs stay in the Nearby window."}},
 {version="1.37.2",title="A little magic when you cast",items={
  "Use a large card and it now goes out in style: a spinning storm, a wildfire or a comet sweeps across it and leaves the next card behind. Which one you get changes from cast to cast, and the sparks suit your card style.",
  "It never holds you up. Your BuffTap key works as before, the next card can be clicked as soon as you can read it, and the show is usually over just before you can cast again.",
  "Rather keep it calm? Under Customization, Cards, set Animation to Fades only for the simple fade, or Off for no animation at all.",
  "Cleanse reminders now work with either mouse button. A right-click used to put the debuff on your Never cleanse list without telling you. Now that takes Shift and a right-click, and BuffTap tells you in chat.",
  "Nearby casts stay in the Nearby window, without a reminder sound or a card animation. If a button changes while you hold it down, releasing it leaves the new reminder alone.",
  "Want to give others Divine Spirit before Fortitude? The Target page now has arrows to set which buff your target and Nearby players are offered first. Until you use them, it follows the order in My buffs. The Override sliders there are easier to set, and switching one off and on again keeps your time.",
  "Is your Never cleanse list full of things you do not remember? On the Cleanse page, open Never cleanse. Your own entries are marked, and Remove all of mine clears them in one go. Thanks to rarecandytattoo for bringing this up."}},
 {version="1.37.1",title="Mix and match your cards",items={
  "Small cards can now have a style of their own. Under Customization, Cards, find Small cards and pick a Style. Same as large card keeps things as they were.",
  "Try a painted large card with Minimal small cards. They take on the colors of the large card, like purple and green for Warlock, and you can choose another background color if you prefer.",
  "Line up now has both choices on one line: left, center or right, and below or above. Painted backgrounds moved to Behavior.",
  "New card art: a hooded helm for Paladin, a horned totem for Shaman, and flowing gold and crystals for BuffTap."}},
 {version="1.37.0",title="Cards for your reminders",items={
  "By popular demand, your reminders can now have a little more flair. Open Customization and choose Cards at the top to show them on detailed cards. Icons are still the default, and nothing changes unless you switch.",
  "The first card, large unless you choose otherwise, is what your BuffTap key does now. Small cards show what else is waiting: your next buffs, food, elixirs, flasks and weapon buffs, plus camp and low supplies. Click a card just like you would click its icon. Cards for what your BuffTap key does later are only there to show you. Hover the +number to see what else is waiting.",
  "The first card shows cooldowns and time left as a sweep on its icon, a thin line that counts down, or both. Choose under Timer.",
  "Your combat self-cleanse icon now has its own size, opacity, style and place, and uses your debuff colors. Look for Icon settings under Cleanse, Combat cleansing, with a preview. It stays an icon with either look.",
  "Pick a look: BuffTap, WoW Classic, WoW Forever, or a style for any class. My class follows the character you play. Want it plain? Minimal matches the BuffTap settings window, can be made much smaller and slimmer, and takes any background color.",
  "All cards share one place, so there is only one thing to move. Set the size, width, opacity, font and animation, and choose where the small cards line up. Prefer to keep it small? Turn off Show large card and every reminder uses a small one.",
  "Switch back to Icons whenever you like. Your icon sizes, places and effects come back just as you left them."}},
 {version="1.36.1",title="A window for what helps right now",items={
  "New Situational window: a small list of the gear, items and spells your rules can offer where you stand. Click a row to use it, or let your BuffTap key take the marked one. Rows set to Remind only just remind you. By default it appears when something is ready. It replaces the separate Situational icon, and your rules carry over. Drag it where you like, or type /bt here to turn it off or on. With it off, rules on your BuffTap key and automatic rules carry on without it.",
  "Equip ready gear puts on the gear it can safely change in one click. Hover it first to see what goes on, what is left out and why. Gear that may bind to you keeps its own click. After you put gear on from the window, Restore usual gear stays there while your own pieces are in your bags to put back.",
  "When a rule changes gear for you, the window shows a short line about it. It hides in combat, and if a fight starts while you are changing gear, BuffTap stops and tells you what is left.",
  "Useful here, under Your rules on the Situational page, suggests gear and consumables you already carry that fit your location or current enemy. It tells you when nothing fits. Pick an item to start a rule.",
  "The ready-made list has over fifty more pieces, with gear for swimming, travel, certain biomes and fighting Undead or Beasts, plus Stratholme Holy Water. You can also make rules that apply during the day or at night.",
  "On the Target page, each buff now has separate Target and Nearby choices. Offer it when you target someone, in the Nearby window, in both or in neither. Paladins using class-aware blessings can open Include in Nearby. The Nearby window is now titled Nearby, and the Situational window shares its look settings. Thanks to drewwww7460, whose comment inspired the Nearby choices."}},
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

}
function B:PatchNotesUnread()
  return self.profileDB and self.db.optionsPatchDot~=false and self.profileDB.global.patchNotesSeen~=self.version
end
function B:MarkPatchNotesRead()
  if self.profileDB then self.profileDB.global.patchNotesSeen=self.version end
end
