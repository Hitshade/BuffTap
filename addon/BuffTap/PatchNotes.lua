-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
local _,B=...
-- Keep the ten most recent releases within a 24 KiB content ceiling.
B.PatchNotes={
 {version="1.38.2",title="New artwork for cards and icons",items={
  "Halo sweeps a golden ring of sparks across your card. Prism splits a beam of light into crystal shards. They join Vortex, Wildfire and Comet in Full animation, each with its own tint.",
  "The main Classic icon has a touch of class color. The cooldown runs along the edge so you can still see the spell. With the queue on, the next icon rises into place.",
  "A crown for Kings, tangled briars for Thorns and a violet eclipse for Shadow Protection. 52 new paintings bring your class buffs to life. The smaller cards keep their artwork a little softer so the next cast stands out.",
  "Prefer Minimal? Painted backgrounds fill the card right up to its rounded border. Turn them on under Customization > Cards or keep the plain look.",
  "With Target and Nearby buffing on, select a friendly player outside your group to move them to the top of Nearby. They stay handy for an invite while the queue moves on.",
  "Nearby highlights the next player in their class colour by default. Your saved colour stays the same. Choose the colour and strength or turn off highlights and class stripes under Customization > Nearby window. In Situational, gold lettering shows which gear buttons you can use.",
  "Group check uses blue for class buffs and gold for consumables. In raid Details, pick a group above the list to see who needs what.",
  "Watch your class buffs cycle through all five effects at the top of Customization > Cards. Choose Full under Display & animation to see them.",
  "Try a glow under Customization > Icons. Watch the sample buff count down, expire and start again as you adjust the effect.",
  "Camping and Supplies labels are easier to read against bright scenery. Combat cleansing shows L or R on the group buttons so you know which mouse button to use.",
  "All five effects finish with a flash at the far edge of the card as the next buff rises during the global cooldown. Cast again and the animation gets out of your way."}},
 {version="1.38.1",title="A starting point for your class",items={
  "Essentials now includes Weapons for Rogues and Shamans, so poisons and weapon buffs are easy to find. Priests, Paladins, Druids and Shamans also get Cleanse & resurrection.",
  "Everyday is our pick for most players. Everyone gets Nearby, Consumables and Weapons. Hunters, Rogues and Warlocks also get Supplies. Classes that can cleanse or resurrect get those reminders, too.",
  "Sidebar icons now use a softer shade of your interface color. The selected page lights up in full color.",
  "Your current setup stays the same. Type /bt setup to preview the presets, or open Features to mix and match."}},
 {version="1.38.0",title="BuffTap is now modular",items={
  "One key to buff up on your alt. A full raid toolkit on your main. You can now choose exactly which parts of BuffTap each character uses, even if they share a profile.",
  "Open /bt and choose Features under Settings. Nine optional features have their own switches. Turn one off and its menus and reminders disappear. BuffTap skips its background checks and remembers your settings if you bring it back.",
  "Start with Everyday if you're unsure. Pick Essentials for a simpler setup or Full toolkit for all nine features. Any preset is yours to change.",
  "Want to buff passing players without all the extras? Pick Essentials and add Nearby. Already use another addon for dispels in combat? Keep Cleanse & resurrection for between pulls and leave Combat cleansing off.",
  "Choose Apply and reload when you're ready. Updating keeps your current setup. You can preview the new welcome screen anytime with /bt setup.",
  "Combat buttons now follow their own switches. If you turned them on in the past, check Cleanse > Combat cleansing. Turning off ordinary reminders no longer hides those buttons.",
  "Look under Tools for Situational, Conveniences and the new Group check page. Try the sample raid there to see who's missing buffs, even while you're solo.",
  "Thanks to demongodlikee for reporting repeat Blessing reminders after a battleground resurrection. BuffTap now recognizes more self-buffs across classes, including action bar casts when the game confirms your full name."}},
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

}
function B:PatchNotesUnread()
  return self.profileDB and self.db.optionsPatchDot~=false and self.profileDB.global.patchNotesSeen~=self.version
end
function B:MarkPatchNotesRead()
  if self.profileDB then self.profileDB.global.patchNotesSeen=self.version end
end
