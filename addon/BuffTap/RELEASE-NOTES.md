# BuffTap 1.38.4

If you went into a fight with a buff missing, you could see the reminder come back afterward and never hear it. Cards and Icons now give you another heads-up when combat ends.

Your sound interval still applies. If you just heard another alert, you can buff immediately. BuffTap skips the waiting sound if you act on the reminder or it goes away. Nearby buffs stay quiet.

If just one buff stays silent, check its speaker under **My buffs → Buffs**. Left-click to turn its sound on or off.

# BuffTap 1.38.3

This maintenance update fixes reminders that came back too often, a few that didn’t come back when they should, and several rough edges when changing gear or settings.

## Cards and reminders

- The next card is ready to click sooner, even while the previous swipe is finishing. Mouse-wheel and key bindings still work at their usual pace.
- Finishing a fishing cast brings reminders back. Casting an unrelated spell no longer makes the same reminder chime again.
- BuffTap waits out stronger buffs on you. A different aura from another Paladin no longer hides your chosen aura when the game identifies its caster.

## Gear and settings

- Switching weapons no longer repeats a low-stock warning for the same coating. If an off-hand item blocks a two-handed weapon, BuffTap explains what’s in the way. Clear the slot and use `/bt gear` to try again.
- Switching specs refreshes the open settings page. Closing the setup guide keeps choices you made in settings, and copying a profile from before Situational preserves your rules.

## Groups and Nearby

- Combat cleansing keeps party buttons out of raid layouts. Group check handles incomplete buff information more cautiously and flags chat restrictions when the game reports them.
- Nearby keeps invitations available for players who are fighting. The automatic queue passes them by. With Target and Nearby buffing enabled, you can still select one yourself while out of combat. Helping them can draw you into the fight.

# BuffTap 1.38.2

## Small reminders, clearer at a glance

Try the glow effects under **Customization → Icons**. The sample buff counts down and starts over so you can see the sweep, urgency colors and how the glow settles after a flash. Camping and Supplies show their own effects as you adjust them.

Camping shows sleeping bag stacks as three dots beside the count. Supplies puts the number of other low items in the corner of the icon. Both use a darker background behind the text so you can read it against bright scenery.

Combat cleansing keeps your buttons where you put them. Look for **L** or **R** on a group member’s debuff to see which button to click.

## Five ways to reveal your next buff

Open **Customization → Cards** and choose **Full** under **Display & animation**. The wider preview cycles through all five effects using sample buffs from your class. Try different sizes and styles without casting a spell.

**Halo** sends a ring of sparks from your icon across the card. **Prism** splits a beam of light into crystal shards. Both join Vortex, Wildfire and Comet when you choose **Full** animation under **Customization > Cards**.

A brighter sweep carries all the way to the far edge of your chosen frame as the next card rises. With buffs queued, the animation uses most of the global cooldown. If you cast again sooner, the next card comes straight into view.

The **Classic** reminder has a thin accent in your class color. The main cooldown follows the edge, keeping the spell visible. With the queue enabled, the next icon lifts into place as you buff.

## Who still needs a buff?

In **Group check**, look for blue behind class buffs and gold behind consumables. The Quick strip keeps its single row. Open **Details** in a raid and click a group above the list to see just those players. Click the same group again to see everyone. The report still covers the raid.

## A clearer view in a crowd

Nearby keeps your buttons and rows in place. A soft highlight marks the first visible player ready for a buff. It stays visible when your main reminder is busy or you use a separate Nearby key or macro. Other rows have a thin stripe in the player’s class color. Cleanse colors still take priority.

Nearby now highlights the next player in their class color by default. If you already have a color saved, it stays. Choose class color, BuffTap blue, your interface accent or a custom color under **Customization → Nearby window → Row highlights**. Adjust the strength from 10% to 75% or switch the highlight off. You can hide the class stripes separately.

Situational gives each item a little more space, with the reason just below its name. Available gear actions light up in gold. Both windows still use your background setting under **Customization > Nearby window**.

## Pick someone out of a crowd

With **Target** and **Nearby** buffing on, select a friendly player outside your group. Look for the gold crosshair in Nearby. Your Target spell choices still apply, without a separate card or chime. Once they’re buffed, their row stays handy for an invite while the queue moves on. When Nearby buffing is off or paused, Target works as usual.

A separate Nearby key or action-bar slot works for the selected player, too. Invites still require a friendly nameplate. Party and raid members keep their usual group rules.

## A painting for each buff

Spot a crown behind Blessing of Kings, a tangle of briars behind Thorns or a violet eclipse behind Shadow Protection. There are 52 new paintings for class buffs. The small cards use softer artwork so the next cast stands out.

**Minimal** stays plain until you turn on **Painted backgrounds** under **Customization > Cards**. If you mix styles, use **Minimal · Background** for the Minimal cards. The artwork fills the card to its rounded border, with your usual spell icon on top.

# BuffTap 1.38.1

## Pick a setup that fits your class

A Rogue can stick with Essentials and still get poison reminders. A Priest can use the same preset and keep cleanse and resurrection reminders between fights.

- **Essentials** includes core buffing and class helpers. Rogues and Shamans get Weapons. Druids, Paladins, Priests and Shamans get Cleanse & resurrection.
- **Everyday** is the recommended starting point for new characters. It includes Nearby, Consumables and Weapons for everyone. Mages join the four classes above in getting Cleanse & resurrection. Hunters, Rogues and Warlocks also get Supplies.
- **Full toolkit** still includes all nine optional features. Combat cleansing remains a separate choice.

Sidebar icons now use a muted shade of your class or chosen interface color. The active page keeps the full color so you can spot it at a glance.

Already playing? Your settings stay as they are. Use **/bt setup** to preview your class options. Hover over a card to see the full list of what it adds. To change just the available features, open **/bt → Features**, adjust your choices and select **Apply and reload** outside combat. You still choose which reminders to turn on.

# BuffTap 1.38.0

## BuffTap, your way

**We recommend Everyday for most players.** Buff yourself and your group, lend a hand to someone passing by and keep track of food, weapon buffs and cleanses between pulls. New characters start here. You can pick a different setup for each character, from one-key buffing to the full raid toolkit.

**BuffTap is now modular.** Nine features can be switched on or off individually, even on characters that share a profile. Switch one off and its controls disappear from your menus. BuffTap skips its dedicated background checks and remembers your settings for the day you want it back.

**Already happy with BuffTap?** Updating keeps your existing setup. Type **/bt setup** to preview the new welcome screen without creating another character. Only **Apply & finish** saves changes when you revisit setup.

Existing players get a one-time update with **Explore features** and **Got it!**. Neither button changes your settings. Type **/bt new** to see it again.

### Pick a starting point

Type **/bt** and open **Features** at the top of **Settings**.

- **Everyday** includes core buffing plus Nearby, Consumables, Weapons and Cleanse & resurrection. Buff someone on the road, keep your poisons up or get a reminder to eat before a dungeon.
- **Essentials** keeps your own buffs, group buffing and friendly targets front and center. All nine optional features are tucked away.
- **Full toolkit** adds Group check, Combat cleansing, Supplies, Camping and Situational. Check the raid before a pull, keep track of supplies and set up gear swaps for the places you visit.

### Make it yours

Love buffing strangers but want the shortest possible menu? Choose **Essentials** and switch on **Nearby**. Already have combat dispels covered by another addon? Keep **Cleanse & resurrection** for between fights and leave **Combat cleansing** off.

Choose **Apply and reload** outside combat once any gear swap is finished. **Cancel** discards pending changes. You can come back to Features any time. Making a feature available still leaves you in charge of which reminders it shows.

If you turn off **Situational** while wearing gear from a rule, you can still type **/bt gear** to restore your previous equipment.

## See who's missing what

**Tools** is the new home for **Situational**, **Group check** and **Conveniences**. Open **Group check** to choose when the quick strip appears, whether to open the window on a ready check and where to check consumables.

Try **Details** while solo. The sample raid shows missing buffs, class-colored names and group numbers just like the live raid window. Switching views is private. Changing the food, flask or elixir switches also changes what you check in a real group. To open the live window while grouped, type **/bt check** or Ctrl-click the minimap button.

## A note for healers

**Cleanse & resurrection** handles reminders between fights. **Combat cleansing** controls the buttons you use during a fight. If you previously enabled those buttons, they can now appear even when ordinary cleansing is off. Review them under **Cleanse → Combat cleansing**.

## Battleground rebuffs

Thanks to **demongodlikee** for the report about Blessing of Kings repeating after resurrection. BuffTap now checks a second source of buff information when the first lookup comes up empty. This applies to other classes too.

If you use rebuff reminders after death, BuffTap can now recognize its own successful self-buffs even when the game shortens your name. A buff you cast from your action bar also counts when the game confirms the cast and gives your full name. If the game hides the buff and BuffTap can't confirm who received it, you may still see a reminder.

# BuffTap 1.37.4

## Fewer repeat alerts

If you hear a reminder for Fortitude and then cleanse a nearby player, Fortitude can come back on screen without a second chime. BuffTap also remembers a cleanse you already heard about while you work through several Nearby players.

Changing targets could replay alerts for food, weapon buffs, tracking and resurrection. Warlocks could hear the same demon or Healthstone reminder every time they stopped moving. Those reminders can now return quietly in both Cards and Icons.

No settings need changing. A new debuff or a buff you lose again can still trigger an alert. If the game doesn't give BuffTap enough information to recognize the same debuff, you may still hear another chime.

# BuffTap 1.37.3

## Follow the next buff

Casting Shadowform could leave a blank space where the rest of your buffs should be. If the game needs a moment to confirm a short cooldown, Cards now keeps the next eligible buff spells on screen with dimmed icons. BuffTap only enables a spell when it can safely offer it again.

With full animations enabled, watch the first small card slide into the large reminder as you cast. If the game reports only a moment left on the cooldown, the effect speeds up to finish before your next cast. Your keybind never waits for it. No settings need changing.

## Reminder sounds

When a class buff alert starts a new stack, the first card appears immediately with the sound. If another reminder takes its place before you see it, the old one stays quiet. Nearby buffs still use their own window.

# BuffTap 1.37.2

## Cards that go out in style

If you use **Cards** with a large card, using it now sets off a short animation. One of three effects sweeps from left to right, breaks the card apart and uncovers the next one:

- **Vortex:** a spinning storm with lightning.
- **Wildfire:** flames that burn holes through the card.
- **Comet:** a bright front with streaks behind it.

They take turns, so you do not see the same one twice in a row. Colors and particles match your card style: leaves for Druid, storm sparks for Shaman, green fire for Warlock. Minimal cards get a quieter version in their own color.

**It does not slow you down.** Your BuffTap key works exactly as before, and the next card can be clicked as soon as its name is readable, a fraction of a second later. The effect is timed to finish just before your next cast is possible. After very short cooldowns it can run a moment longer, and it makes way when you cast again.

**Prefer it simple?** Open **Customization > Cards** and look for **Animation**. **Full** is the default. **Fades only** brings back the simple fade, and **Off** removes all card animation. Icons are not affected.

## Cleansing: no more accidental Never cleanse entries

Until now, right-clicking a cleanse reminder outside combat added that debuff to your **Never cleanse** list, for all your characters and without telling you. In combat the same click casts a cleanse for some classes, so this was easy to do by accident. **If BuffTap stopped offering debuffs you do want to remove, this is probably why.**

- **Both mouse buttons now cast** the cleanse you see. Right-clicking a cleanse no longer hides it, even if right-click dismisses your other reminders.
- **To add a debuff on purpose,** hold Shift and right-click. BuffTap confirms it in chat.
- **To clean up,** go to **Cleanse > Never cleanse**. Entries you added are marked, and **Remove all of mine** clears them together. The built-in Mutating Injection entry stays. Hover an entry to read about the debuff; entries from older versions only show their name.
- **In combat,** if you have two different cleanses and click the wrong button, BuffTap tries to point you to the other one. It cannot choose for you, because debuffs are hidden from addons during a fight.

Thank you to rarecandytattoo, whose question about this list uncovered the problem.

## Choose what others get first

The **Target** page now has the same priority arrows as **My buffs**. Move a buff up to offer it first to your friendly target and in the Nearby window, for example Divine Spirit before Power Word: Fortitude.

- Your own buff order does not change. Until you use the arrows, this order follows My buffs.
- Paladins with class-aware blessings keep setting their order per class, as before.
- The **Override** sliders on this page are longer and easier to set. Switching an override off and on again brings back the time you chose.
- Time sliders on every page no longer flicker or jump between two values while you drag them, and a number you typed but did not confirm no longer comes back afterwards.

## Diagnostics: copy just the lines you need

Reports such as **Full check-up** no longer open with everything marked. Drag over the lines you want and press Ctrl+C. **Select all** marks the whole report.

## Smaller improvements

- Buffing or cleansing through Nearby no longer calls up a card or plays a reminder sound when BuffTap briefly selects the player.
- If a row changes while you hold the mouse button down, releasing it won’t cast on the next player, use a different item or equip a different piece of gear.
- Situational checks the exact piece of gear before a swap. You can also reach places and exceptions further down long lists.
- The minimap menu opens on the first click, and moving Cards updates their saved position on the settings page.
- Cards follow the player you clicked when your group changes order, and handle delayed cast messages more reliably.
- Empty imports leave your settings alone. Profiles with more than 2,000 blocked names can be imported again within the usual overall size limits.
- `/bt status` and the replies to `/bt` commands now appear in your language, and `/bt help` lists every command.
- BuffTap does less work when it looks up your next buffs, mainly in larger groups.

## Good to know

- Close the game completely and start it again after updating. A reload is not enough to load the new artwork.
- The effect plays for the large card after your own successful cast. Buffs you get from others do not start it.
- It stops when a fight begins.
- This version also contains everything from 1.37.1, which was not released separately.

# BuffTap 1.37.1

## Mix and match your cards

If you use **Cards**, the small cards can now look different from the large one. Open **Customization > Cards** and choose a **Style** under **Small cards**. The default, **Same as large card**, leaves your cards as they are.

- **Art on top, quiet below:** use a painted style for the large card and **Minimal** for the small ones.
- **Colors that belong together:** Minimal small cards pick up the colors of the painted card above them. Each of the twelve painted styles has its own pair, and **My class** follows your character. If you want something else, choose a **Background** color. **Reset** goes back to matching.
- **Any mix works:** you can also use painted small cards under a Minimal large card.

## New art for three styles

- **Paladin:** a crimson and gold hooded helm with glowing eyes, in the spirit of classic Paladin raid armor. It replaces the lion, so the style suits any Paladin.
- **Shaman:** an angry horned totem with blue storm fire, and red, blue and green stones for fire, storm and healing.
- **BuffTap:** flowing gold, ribbons of blue magic and crystals instead of the old square corners.

If you already use one of these styles, the new art appears by itself.

## Good to know

- Both sizes share the size and width settings. The very smallest sizes are only available when both are Minimal, because painted cards lose their detail there.
- When one size is painted and the other is Minimal, the normal text outline is only used on the painted cards. Thick is used on both. **Style default** under **Font** means each style keeps its own font.
- On the Cards page, the two choices for where small cards go are now on one line, and **Painted backgrounds** is under **Behavior**.

# BuffTap 1.37.0

## Reminders with a little more flair

By popular demand, BuffTap has a second look. Open **Customization** and use the **Icons | Cards** switch at the top. **Icons** is what you have today and stays the default. **Cards** shows your reminders on cards instead, painted or plain.

The first card is what your BuffTap key does right now. It is large unless you choose small cards only. Small cards show what else is waiting: your next buffs, food, elixirs, flasks and weapon buffs that are due, your camp and low supplies. Cards are clicked just like the icons, and your key works the same. If more is waiting than fits, a **+number** appears. Hover it to see the list. Missing buffs come first, then consumables, camp and supplies.

- **Twelve painted styles:** BuffTap, WoW Classic, WoW Forever and one for each class. **My class** follows the character you are playing.
- **Minimal:** a plain style that matches the BuffTap settings window, with no artwork. It stays sharp when small, so it can be made smaller, narrower and slimmer than the painted cards. You can also give it any background color, and text and timers adjust so they stay readable.
- **One place for everything:** cards move together. Small cards can sit above or below and line up left, center or right.
- **Small cards only:** turn off **Show large card** and every reminder uses a small card. The first one is what your BuffTap key does now, and you can click it.
- **Your size:** change the size, width, opacity, font, text size and how many small cards to show. Animation can be full, fades only or off. When reminders change very quickly, such as in a busy raid, cards update without animation so you can keep clicking.
- **Timer:** the first card shows the global cooldown and the time left on a buff that is running out. Choose a sweep on the icon, a thin line that counts down to the left, both or neither.
- **Nothing is lost:** your icon settings are kept separately and return when you switch back.

People who already use BuffTap see a short introduction once. You can open it again with `/bt new`.

## Good to know

- Cards hide in combat, as the icons do. If you use the combat expiry warning, it appears as a card.
- A card can be clicked once it has settled into place. While cards are moving, your BuffTap key still works.
- Small cards for food, elixirs and weapon buffs on your BuffTap key only show what comes later. You use them from the first card when it is their turn. Consumables set to Click stay clickable.
- Combat self-cleansing stays an icon, whichever look you choose. Nearby, Situational and Group Check keep their own windows.
- On a very small screen, cards shrink to fit.
- The card art makes the download larger.
- If you use icons with the swipe for buffs that are running out, it now clears clockwise like a normal cooldown.

## Your own cleanse icon

The combat self-cleanse icon used to copy your main buff icon. It can now have its own size, opacity, style and place. Open **Cleanse > Combat cleansing** and choose **Icon settings** to see its options and a preview. **Frame settings** next to it has the party and raid frames. Nothing moves until you change something, and **Match my main icon** puts it back. Its border uses the same debuff colors as the party and raid frames. If you use Cards with the combat expiry warning, move the icon so the two don't overlap.

On a new BuffTap profile, the party and raid frames start beside your self-cleanse icon. If you already use BuffTap, their place does not change. To use the new spot, choose **Reset frames** under Frame settings. This also resets their other settings.

# BuffTap 1.36.1

## See what you can do right now

The new **Situational window** lists the gear, items and spells your rules can offer where you stand, with a short reason for each. Click a row to wear, use or cast what it shows, or let your usual BuffTap key handle the rows that show its key. Rows from **Remind only** rules are there to remind you, so you do those yourself. The gold edge marks the one it takes next. The list holds still while your mouse is on it, and **Reset position** on the **Situational** page brings it back if you lose track of it.

By default the window appears when something is ready and leaves again when you are done. It can stay a little longer to show what was just changed, or to let you put your usual gear back. Untick **Only when something is ready** to keep it on screen. Type `/bt here` to turn the window off or back on.

The window replaces the separate Situational icon from 1.36.0. Rules set to **Show an icon to click** now say **Click it in the window**, and you don't need to change anything. Rules on your BuffTap key still use your main reminder. If you turn the window off, only BuffTap key and automatic rules keep working, and rules that need a click in the window no longer hold them up. When BuffTap changes gear for you, or your key uses a rule, the window shows a short line saying what was applied.

It shares the Nearby window's look: scale, rows, width, background, text and title bar all follow **Customization > Nearby**. The Nearby window is now titled **Nearby**, so you can tell the two apart.

**Equip ready gear** puts on the pieces listed in its preview with one click. Hover the button first to see them, along with anything left out and the reason. Left out are **Remind only** pieces, gear that may bind to you when worn, weapons still waiting to go back after fishing, and pieces that clash with a rule higher in your list or with your other hand. Gear that may bind still has its own row, so putting it on is always your choice. BuffTap checks each piece again just before putting it on. If it no longer qualifies, or BuffTap can't confirm it is the same item you approved, it stays in your bags and chat tells you why. Moving that item to another bag slot is fine. If you carry two versions of an item that BuffTap can't tell apart, it names the item, leaves it for you to put on, and carries on with the other pieces that still qualify. Potions and spells still need their own click.

**Restore usual gear** puts back what you wore before. After you put gear on from this window, the button stays there even when nothing else is ready, as long as your usual piece is in your bags. If you left it in the bank, the window closes as usual. Gear changed automatically or by your BuffTap key doesn't keep the window open. You can always restore from the **Situational** page or with `/bt gear`.

The window hides in combat because the game doesn't let addons change clickable buttons during a fight. If combat starts while gear is going on, BuffTap stops and tells you what is left.

## Find what helps where you are

Look for **Useful here** under **Your rules** on the **Situational** page. It suggests relevant gear and consumables you already have with you, and says so when nothing extra fits. Items that already have a rule aren't suggested again. Hover an item for its tooltip and choose it to start a rule you can edit. The ready-made list gains more than 50 pieces: swim, travel and biome gear, gear that benefits from the game’s day and night cycle, and gear for fighting Undead and Beasts, which BuffTap suggests while you target a matching enemy. Stratholme Holy Water is there too.

## Choose what Nearby offers

On the **Target** page, every spell now has separate **Target** and **Nearby** choices. Offer it when you target someone, in the Nearby window, in both or in neither. For example, leave Fortitude enabled on Target and clear its Nearby checkbox to give Divine Spirit more room in the Nearby window. Or do the opposite and tick only **Nearby** for a spell you never want offered on your target. Your current setup carries over. Party and raid members in the Nearby window also follow your **Groups** settings. The **Target** and **Nearby** checkboxes now sit side by side. Paladins using class-aware blessings can choose **Include in Nearby** to see the checklist.

Thanks to **drewwww7460**, whose comment inspired these Nearby choices.

# BuffTap 1.36.0

## Give BuffTap a rule of your own

If you used to spend an evening making a WeakAura for one very specific thing, **Situational** is for you. Maybe you want a Fire Protection Potion in Onyxia's Lair, along with a reminder to cast Fear Ward on yourself, or your Argent Dawn trinket in the Plaguelands. Pick the item or buff, decide when it matters, and tell BuffTap what to do.

You don't need any of this for everyday buffing. **My buffs**, **Consumables** and **Weapons** are still the simplest way to stay covered. Situational is there for fine-tuning. When a Situational rule can offer a consumable or weapon buff, it takes priority over the everyday reminder for that effect. Personal spells you already maintain in **My buffs** stay there.

### Make your first rule

1. Open `/bt`, select **Situational**, and turn it on. It starts off.
2. Open **Choose a rule to add** and pick a ready-made rule. You can also drag gear or a usable item from your bags onto either half of the page. The ready-made list is searchable, and you can look through it before you own the items.
3. Set the places where the rule applies. Use **Add my location** for where you are now, **Add a place** to choose others, or **Add an exception** to leave somewhere out. Combine places with conditions such as riding, being underwater, or playing in a raid.
4. Choose what happens when the rule applies. Use **Show an icon to click**, **Use my BuffTap reminder** for your regular binding, or **Remind only** for a nudge. Gear rules can also use **Automatic**.

### Make it fit how you play

Copy a rule if you use the same item for different reasons. Rules from your other characters are at the bottom of **Choose a rule to add**. BuffTap copies the ones that fit your class. Choose **Show an icon to click** for a rare potion so your usual binding won't use it. For a riding trinket, use **Put my usual item back** to request a swap back when you dismount. You can also ask for a reminder to put it back or leave it on. The **Restore my usual gear** button and `/bt gear` are there when you want your gear back yourself.

The ready-made list includes flasks, food, elixirs, protection potions, oils, stones, riding and swimming gear, and selected personal spells for Priests, Mages, Warlocks and Shamans. Many of these start with sensible places, such as the raids where a protection potion helps, and you can change any of them. A spell or consumable still takes your input. Gear swaps happen out of combat, and BuffTap asks you to choose the item yourself if it can't tell two copies apart. If the slot started empty, there's no previous item to put back.

### Put your weapons back after fishing

It's easy to run into a fight with a fishing pole in your hands. Add **Weapons after fishing** from the ready-made list, and BuffTap remembers the weapon, shield or off-hand you had before. When you haven't cast your line for a minute, it can offer to put your main-hand weapon and any saved off-hand back on. You can change the wait to 30 seconds, 2 minutes or 5 minutes. Mounting up, leaving the zone or finishing a fight can skip the wait. Wear your usual weapons once with the rule on so BuffTap knows what they are. It can't change them during a fight. BuffTap puts your main hand back first. If the off-hand still needs attention, make sure it's in your bags and use **Restore my usual gear** or `/bt gear`. Sold or banked it? Select the fishing rule and press **Keep these weapons** to make what you are holding your usual set.

### Also fixed

Gift of Arthas can now be offered on characters without a mana pool. Thanks to **rowdy82** for reporting it and sharing what the game returned.

Sebacious, Numbing, Atrophic and Occult Poison use the same place on a weapon as oils and sharpening stones. If you choose one of these poisons and an oil or stone that fits the same weapon, BuffTap gives the oil or stone priority. With only the poison chosen, it leaves an active oil or stone alone unless you turn on **Replace a different buff with my preference**. Your other poisons use a separate place, so they work alongside an oil.

Searching for a setting by its full Korean name now finds the matching entry.

# BuffTap 1.35.1

BuffTap can now keep an eye on the reagents your class needs. Open **Supplies**, turn on **Track class reagents**, and make sure **Enable supply warnings** is on too. It’s off by default.

- **Mages:** Arcane Powder, plus teleport and portal runes and Light Feathers
- **Priests:** candles for your group Prayers, plus Light Feathers
- **Druids:** Gift of the Wild reagents and Rebirth seeds
- **Paladins:** Symbols of Kings and Symbols of Divinity
- **Shamans:** Ankhs, plus Shiny Fish Scales and Fish Oil
- **Warlocks:** Infernal Stones and Demonic Figurines, next to the existing Soul Shard switch
- **Rogues:** Flash Powder and Blinding Powder

You’ll see the reagents for spells you’ve learned. When BuffTap can use a lower group buff rank with a different reagent, you can track both items. For example, Prayer of Fortitude can have separate rows for Holy and Sacred Candles. Common reagents start ticked and you can opt into the others. Anything you already track by hand keeps its own row.

If you have the **Reagent Economy** perk, the reagents it covers show **Not needed** and never warn you. Supplies refreshes that status when your talents change. Soul Shards, Light Feathers, Shiny Fish Scales, Fish Oil and Blinding Powder don’t appear to be covered, so those can still warn if you track them.

**Hunters:** Only a left-click can feed your pet through the reminder. If a refused feed leaves the targeting cursor open, press **Escape** to clear it. Pet food stock shows as unknown while bag data is unreadable, so you won’t get a false low-stock warning.

**Warlocks:** BuffTap no longer reminds you about a missing Firestone or Spellstone when you have no Soul Shards to make one. The reminder comes back once you pick up a shard. Thanks, **Optix**, for reporting it!

Two more Warlock fixes: the reminder to create a weapon stone no longer turns into an “out of stock” icon while you’re walking or your bags are full, and BuffTap waits for your Soulstone cooldown before suggesting you create another one.

# BuffTap 1.35.0

On your Hunter, open **My buffs → Pet and tracking** and enable **Remind me to feed my pet**. Turn on **Auto-select pet food** to let BuffTap pick ordinary food from your bags based on your pet’s diet and level. It uses the cheapest food that still gives your pet the full benefit and finishes small stacks first. Hover the reminder to see what it picked, then click to feed. If there’s no suitable food, you’ll still get the reminder.

To choose a specific food, place it on **Drag pet food here**. Your choice takes priority, even if you run out. Right-click the food setting to clear your choice and use Auto again if enabled. Auto skips buff food, which you can still choose manually.

**Lone Wolf** hunters who keep **Keep my pet ready** turned on won’t be asked to call a pet anymore. If you do bring one out and it dies, you’ll still get the revive reminder while its body is there.

Hunters can also have **Supplies** keep up with what they use. Use **Open Supplies** under **Pet and tracking**, turn on **Track ammo and pet food** at the bottom of that page, and BuffTap follows your equipped ammo and your pet’s food, with your own warning levels for each. Anything you already track by hand stays as it is. This is off by default and doesn’t switch on supply warnings for you. The pet food row needs **Remind me to feed my pet**, and it can’t count Auto food while your pet is away.

**Warlocks** get a similar switch, **Track Soul Shards**, on the **Supplies** page. BuffTap can’t remind you to create stones or summon most demons when you’re out of shards, so this lets you know while you still have a few. It’s off by default and needs supply warnings turned on.

Each item on **Supplies** now has an **Everywhere** box. Tick it to see that item’s reminder wherever you are out of combat, instead of only in cities and inns. It starts ticked for ammo, pet food and Soul Shards from the switches above, and unticked for everything else. **Outside towns** still covers the whole list at once.

If you’re looking for the reminder button’s position controls, type **lock** or **unlock** in BuffTap’s search box to find **Move reminders**. Thanks tovrin for the idea and the feedback!

# BuffTap 1.34.15

A maintenance update for group buffs, reminders, and settings.

- **Group play:** Group check updates shared buff coverage more reliably. Cleanse and resurrection reminders can return when their cooldowns finish, and you can right-click to dismiss resurrection reminders.
- **Items and class reminders:** Enabled **Supplies** alerts work while resting in cities and inns. **Combat expiry warning** now tracks Battle Shout, and Mage familiar scroll reminders allow time for the cast to finish.
- **Settings and performance:** Fixed a handful of picker titles, search results and preview layouts. BuffTap also does fewer repeat aura checks.

# BuffTap 1.34.14

A stronger effect on a party or raid member can block a weaker cast even when the stronger buff is about to expire. BuffTap now waits until it wears off when it can read the rank. If the game reports a stronger buff that BuffTap cannot verify, it skips that player for that spell briefly and checks again automatically.

Thanks, **Lufia_TM**, for pointing out the repeat reminders!

# BuffTap 1.34.13

**Supplies** now shows a **Remove** button on every row. Use it for items you added directly. If the button is dimmed, hover it to find the **Consumables** or **Weapons** selection that controls the row.

Thanks, **techwolf**, for suggesting this!

# BuffTap 1.34.12

On a Paladin, open **My buffs**, enable **Righteous Fury**, and select **Only as dungeon tank** if you only want the reminder when the game has assigned you the Tank role in a dungeon.

Open **Customization → Buff reminder → Visible labels → Position** and choose **Left of icon** or **Right of icon**. The preview updates as you make your choice. Thanks, **Jonexe**, for both ideas!

# BuffTap 1.34.11

Mages can turn on **Conjure a mana gem** in **My buffs → Class helpers** to get a reminder for their highest learned gem when it is missing from their bags.

Pick a Rat, Frog, or Cat familiar in **Consumables → Utility → Choose → Familiar scrolls**. Your choice is saved with your setup, and the reminder waits until your current familiar buff ends. Thanks, **Bendo14**, for the suggestions!

# BuffTap 1.34.10

Open **Customization → Buff reminder → Layout** and use **Click icon size** to resize your consumable buttons. The setting works with both attached and detached icons, and the preview updates as you adjust it. The default is 22 px. Thanks to **justme_39365** for suggesting this!

# BuffTap 1.34.9

**Put BuffTap on the action bar.** Open **Customization → Binding & sound → Quick access** and choose **Create action-bar macro**. Open /macro and drag the macro named in chat from **General Macros** to the slot you want. It follows your regular BuffTap queue, including consumables set to **Keybind**.

**Use two slots if you prefer.** Choose **Create Nearby macro** only if you want a second action-bar button for Nearby buffs and cleanses. Creating it turns on **Separate Nearby slot**, so your main macro and binding leave Nearby to the second input. Turn that option off to bring Nearby back into the main queue when you have no dedicated Nearby key. One macro is enough if you want everything on the main queue.

**Bind a controller directly.** Use **Set binding**, then press and release the controller button you want. **Set Nearby key** still lets you give Nearby a dedicated keyboard or controller button.

Thanks to **Trickerie** for asking for an action-bar macro for the Gamepad UI!

# BuffTap 1.34.8

Open **Consumables → Utility → Choose → Alcohol** to select Rumsey Rum Light, Dark, or Black Label. Turn off **In bags only** to see every option. Utility choices are grouped into collapsible sections. Choose one drink and one Blasted Lands buff for each setup. The reminder stays quiet while another recognized effect in that group is active.

# BuffTap 1.34.7

Open **Consumables → Utility → Choose** and expand **Scrolls** to pick a stat scroll. Turn off **In bags only** to browse ranks you don't currently carry. You can choose one rank per stat. Scroll reminders wait for recognized competing buffs to expire, and each choice works with your existing Utility reminder mode.

# BuffTap 1.34.6

The Sleeping Bag XP reminder now hides while your Cozy Sleeping Bag is in the bank and can return when you take it out. Camp Benefits has its own reminder.

# BuffTap 1.34.5

- **Buff upgrades.** BuffTap now offers a higher rank when it can verify weaker coverage on you or an eligible ally in a dungeon or raid. If you prefer group spells while solo, it can offer the stronger group version.
- **Clearer Group check.** Low-rank buffs appear separately from missing buffs, including in party and raid reports.
- **Compact quick strip.** Busy checks use icons and counts on one row, with full names on hover. Close **Details** to return to the strip when gaps remain.

# BuffTap 1.34.4

This update addresses the missing thank-you and return-buff icons reported by **antarek**, along with fixes from a full addon audit across combat entry, Camping, Consumables, Cleanse, Nearby, Profiles, and localized settings.

### Thank-you & Return the favor
- **Return the favor** in Nearby now recognizes who buffed you even when the game omits the caster's live unit, ignores unreadable aura slots instead of stopping early or clearing tracked buffs, primes immediately after login or reload, handles hidden buff durations, and clears once you buff the player back even when cast-result row colors are turned off.
- **Automatic and manual `THANK` prompts** no longer stay stuck behind an unrelated unreadable aura on your character. If a passing player buffs you and rides away during a configured thank-you delay, BuffTap now offers the manual `THANK` whisper prompt (when enabled) instead of dropping the thank-you silently.

### Combat safety & reliability
- Entering combat while moving frames no longer reopens Settings or rearms reminders during the fight. Camping reminders and snooze menus now hide cleanly as combat starts and when BuffTap is disabled.
- Exiting Stealth rearms manual consumable buttons right away instead of leaving them looking clickable while inactive.
- Nearby cleanses now respect city/inn pauses, separate Nearby keybinds, and the **Buff while resting** setting. Combat-expiry warnings no longer duplicate Mage/Warlock armor families or break recast resets on non-English clients.
- Fixed Paladin Greater Blessings when pets are out after cross-class imports, prevented repeated item-data reloads when spell info is missing, and made **Show in dungeons and raids** sync across profiles and exports.
- Fixed the Camping **Bounce** effect, Quick Menu re-enabling for Supplies, and party PvP protection when a group slot is unreadable.

### Settings, search & translations
- First-time **Enable nearby window** keeps its intro dialog in front instead of burying it behind Settings.
- Searchable sound and font menus now match translated names, accented sidebar section headers stay intact, section icons display consistently across languages, and 15 missing labels/tooltips were translated across all supported languages.
- Fixed **Change binding** in Onboarding's **Worth knowing** guide, **Buff sounds** refreshes on Escape, **Group spells...** visibility on classes without group buffs, Consumables setup scope labels, and Settings search closing the Nearby guide automatically.

## 1.34.3

To maintain Oath of Light on yourself, open **My buffs → Class helpers**, enable **Maintain assigned Oath**, and click **Assign to myself**. When you have the talent, BuffTap offers the spell with your usual binding or reminder click outside combat.

**Nearby → Buffing nearby players → Target buff settings** opens the preferences used for players outside your group. Paladins can select **Skip this class** for Paladin under **Blessings by class**. This choice applies to Nearby and friendly-target blessings. Party and raid use their own preferences.

The smaller buff reminders now recheck a recipient’s role before casting. Search for **On me** to find the personal options for buffs assigned to tanks or healers. Older group settings that predate that choice now fall back to **Follow my role** when imported.

Group check stays dismissed when a roster update leaves the group size and type unchanged. Blessing details in chat follow your outgoing message language, and changing **Group check everywhere** updates the consumable checks immediately. Dead players still count as buff providers for the group where eligible, while their own buffs are marked **Not checked**. In a dungeon or raid, enabling **Party and raid** requests updates Nearby immediately. Shift-left-click the minimap icon to reopen Nearby if it paused on entry.

Thanks to **F_O_R_K_S** for the suggestions.

## 1.34.2

With group buffing off, your own buff reminders once again use your saved **Also on me** choice. In an active party or raid plan, choose **Tanks** or **Healers** and set **On me** to **Always include me** if you also want the buff yourself. **Follow my role** is the default and **Skip me** excludes you.

## 1.34.1

## Tank-only buffs now respect your own role

If you set a buff to go to **Tanks** (or **Healers**) on the Groups page, such as a druid's Thorns for the tank, BuffTap used to ignore your own role. Depending on how **Also on me** was set, you either always got the buff or never did, even when you were the tank yourself.

Now you're treated like everyone else in your party or raid:

- You get the buff only while you're marked as a tank (or healer). If someone else is tanking, it goes to them and skips you.
- Your role comes from the same places as everyone else's: the role you mark, your group role, or the raid's main tank assignment.
- **Also on me** only matters when a buff goes out by class, so it's hidden while Tanks or Healers is chosen.
- Solo, you still always get the buff.

Thanks to **Nangz** for reporting it.

# BuffTap 1.34.0

## Group check: quieter, smarter, and honest about who it could see

Group check grew up in this release. It now stays out of your way until there is actually something to fix, and tells you exactly what that is.

### A compact bar that only shows up when it matters

If you turned on automatic display under **Conveniences > Group check**, you no longer get the full window popping up whenever you join a group. Instead, a small bar appears **only when someone is missing a buff or consumable**:

- It lists each gap with a count, like **Fortitude 3 · Food 5**. Hover an entry to see who needs it; in raids the names are grouped by raid group, one line per group.
- When the last buff goes out, it says **Everyone covered** and fades away. If nothing is missing, you never see it at all. If a buff wears off later, the bar comes back by itself.
- **Report** posts the same short list to party or raid chat, **Details** opens the full Group check window, and the close button hides the bar until someone joins or leaves.
- **Right-click** Food, Flask or Elixir on the bar to stop checking it, perfect for practice pulls. Tick it again in the full window.
- Drag the bar wherever you like and it stays there. **Reset position** on the Group check card puts both the bar and the window back.
- It waits a few seconds after you join a group or zone in, so it does not flash up while buffs are still loading, and it closes on the pull.

### Never "ready" when someone wasn't checked

Players who are out of range, offline, dead or whose buffs can't be read are shown as **Not checked**, by name, on the bar and in the window. The full window only shows the green **Everyone is covered** line when every player was actually checked, so you never pull thinking everyone is ready when somebody simply wasn't seen.

### Blessings that make sense

Blessings are now judged per class. Only blessings that suit a class count, so **Might on a mage, warlock or priest** and **Wisdom on a warrior or rogue** don't count toward their blessings. Group check names exactly what's missing, for example **Cora (Wisdom, Kings)**, in the bar, the window and the chat report.

### Simpler choices

Class buffs, blessings and party auras are always checked. The only checks you can switch off are **Food**, **Flask** and **Elixirs**. Group boxes now just show the auras a group has, without "No paladin aura" warnings.

### Ready checks

With **Open on ready check** turned on, party leaders, raid leaders and assists get the bar when something is missing, or a single line in their own chat when the whole group is covered.

Opening Group check yourself with `/bt check` or Ctrl-click on the minimap button still gives you the full window.

## Nearby takes a break in dungeons and raids

Inside a dungeon or raid, the players around you are your own group, and group buffing already looks after them. Nearby now pauses there, hiding its window and stopping its scanning, and comes back as soon as you leave. Battlegrounds are unchanged, and if you've turned on **Party and raid** buff requests, Nearby keeps running so you can still ask your group. If you'd rather keep it anyway, turn on **Show in dungeons and raids** on the Nearby page, or simply open the window yourself while you're inside.

Thanks to **Ollv3** for asking for Group check to stay out of the way when nothing is missing.

# BuffTap 1.33.1

## Fix: settings sometimes opened to a blank page

If the last settings page you viewed was **Conveniences**, entering combat could make that page disappear. The next time you opened BuffTap's settings, the sidebar still showed Conveniences but the page itself was empty until you clicked a different page and came back. This bug has been around for a long time and is now fixed: combat no longer touches the page, and the settings window always shows the page you were on when it reopens.


# BuffTap 1.33.0

## Group check before the pull

**Who still needs Fortitude? Did Group 3 flask? Which buffs does your dungeon party already have?** Group check gives raid and party leaders a place to answer those questions between pulls. It replaces the old party coverage popup with a movable window that works for both parties and raids.

- **Raid leaders and assists:** See how many players are missing each checked buff or consumable, their names and their raid groups. Click a group to narrow the view, and use the raid-wide and subgroup effect strips when reviewing your setup.
- **Party leaders:** See one row per player, with gaps alongside icons for active effects. Buff checks account for the classes available in your group. If there's no druid to provide Mark of the Wild, the group won't be flagged for it.
- **Set the checks for this run:** Choose class buffs, auras, food, flasks and elixirs in the window. Turn on Flask for progression or leave Elixirs off during a practice pull. Consumable checks run in dungeons and raids by default. **Consumables > Group check everywhere** also enables them outside instances.
- **Tell the group what it needs:** Click **Report to raid** or **Report to party** to send a short list of confirmed buff and consumable gaps to the whole group. The window checks the roster again when you send.

**Open it with `/bt check` or Ctrl-left-click on the minimap button.** Drag the title bar to move it. **Conveniences > Group check** has **Reset position**, optional automatic opening for raids or parties and raids, and **Open on ready check** for leaders and raid assists.

Group check works out of combat in a party or raid and closes on the pull. Chat reports skip players whose buffs can't be checked, including distant or offline members. Some of the aura icons indicate which classes can provide an effect. Weapon coatings are outside Group check's coverage.

The Restore reminders button now draws above its section in Conveniences.

Thanks to **Ollv3** and **Fastpoke** for the feedback on the old window and what would make it more useful.

## 1.32.15

Applying a poison does not break Rogue Stealth, so BuffTap now offers your selected poisons while you are stealthed when one is missing or about to expire. You no longer need to leave Stealth to see that a poison has worn off. This is automatic; there is nothing to turn on.

Other protections still apply. Oils, sharpening stones, buffs, food and other consumables stay paused while stealthed, nothing is offered in combat, and every application still needs your click or keypress.

Thanks to **mexyn**, whose request to see poison reminders in Stealth led us to check whether poisons could be applied there.

# BuffTap 1.32.14

Selected Rogue poisons and other weapon buffs can now appear out of combat in battlegrounds when BuffTap can read the weapon information. Your weapon preferences still apply, and application requires your click or keypress.

Warlocks can also get a reminder to create a missing weapon stone when the weapon and inventory checks succeed. Food, flask, elixir and utility reminders still require readable buff data.

Thanks to **mexyn** for reporting the missing poison reminders in Alterac Valley.

# BuffTap 1.32.13

Reliability, safety and translation fixes from the review of 1.32.12.

- **Reminder returns right after combat:** The reminder icon now comes back as soon as combat ends, you are resurrected or you dismount, instead of sometimes waiting for something else to happen. A rare setup error no longer hides the reminder until you reload.
- **Safer cleansing:** BuffTap no longer offers a cleanse spell that could also remove a debuff on your Never cleanse list, such as Mutating Injection in Naxxramas. Spells for other debuff types are still offered. Cleansing from the in-combat cleanse grid is unchanged: check the player and debuff before clicking.
- **Resurrection and pets:** Resurrection is never offered for an enemy player's corpse. With Buff pets on, a group member's newly summoned or replaced pet is noticed straight away.
- **Dual spec:** With per-spec settings on, BuffTap waits briefly instead of falling back to your shared setup when the game has not yet reported your active spec.
- **Translations:** Weapon and poison reminders, their tooltips and the Weapons page status now appear in your language. If your game client cannot load the Chinese or Korean font, those languages are marked unavailable instead of showing empty boxes.
- **Smoother raids and cleaner profiles:** Less background work during busy raid health, flag and aura updates. Reset everything now resets your own profile in place instead of leaving an unused copy in the profile list.

**Unreadable debuffs and weapon stones:** BuffTap skips an out-of-combat cleanse if it cannot read the information needed to protect a Never cleanse entry. Warlocks also wait for their active spec before BuffTap offers to create a weapon stone.



# BuffTap 1.32.12

- Improved label spacing and readability on the Italian, Portuguese, and Russian options pages.

BuffTap now applies your saved interface language after Reload UI.

- **Saved language now applies on reload:** Fixed a bug where choosing English under **Customization > Interface > Language** saved the setting on disk, yet BuffTap still loaded in the game client's language after **Reload UI**. Thanks to **GhostvOne** for confirming the issue in-game. (Note: **Outgoing message language** already defaulted to English independently since `1.32.9`.)
- **Pick any supported language:** The Language dropdown now offers **Automatic (game language)** plus all 10 supported BuffTap languages (**English**, **Deutsch**, **Español**, **Français**, **Italiano**, **Português**, **Русский**, **Chinese (Simplified)**, **Chinese (Traditional)**, and **Korean**).
- **Safe font switching and ASCII shortcut:** Asian language options appear in readable English before switching, and `/bt language <code|auto>` (such as `/bt language enUS`) lets you switch or inspect language and font status directly from chat.


# BuffTap 1.32.11

Performance, reliability, and small UI polish update on top of 1.32.10.

- **Smoother performance in raids, cities, and idle play:** Cuts unnecessary inventory, spec, group, and aura checks during normal refreshes and filters out unrelated world unit updates when listeners have no work to do.
- **Small fixes and polish:** Role marks are now included in full profile exports, pressing Enter submits New and Rename profile boxes, changing Nearby's short-buff toggle takes effect immediately, multi-class group diagnostics keep each class's reason separate, outgoing chat language shows up in search for requests and thanks, and tight translated labels have more room.
- **Extra safety:** Adds stronger combat and restricted-value checks and stops missing font previews from piling up.
