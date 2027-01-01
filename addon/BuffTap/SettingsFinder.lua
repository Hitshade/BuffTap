-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
-- A local destination finder. It never executes the control it highlights.
local _,B=...
local A,T=B.API,B.OptionsTheme
local function L(s,...) return B:Text(s,...) end
local pages={"My buffs","Groups","Target","Nearby","Consumables","Camping","Weapons","Customization","Conveniences","Profiles","Diagnostics","Patch notes","Blacklist","Cleanse","Supplies","Situational","Features","Group check"}
local views={buff="Buff reminder",camp="Camping",supply="Supplies",nearby="Nearby window",binding="Binding & sound",interface="Interface",cards="Cards",cleansing="Cleansing",combat="Combat cleansing",helpers="Class helpers"}
local registry={}
local helpGroups,helpExclusions
-- Stable IDs are independent of labels, order and locale. Repeated data rows are section destinations.
local function add(id,tab,view,title,anchor,terms,note,applies)
 registry[#registry+1]={id=id,tab=tab,view=view,title=title,anchor=anchor,terms=terms or "",note=note,applies=applies}
end
add("buffs.list",1,nil,"My buffs","buffScroll","personal self class buff priorities refresh seconds sound use solo settings baseline","Personal buff choices apply in every situation; Different settings per spec can keep separate choices.",nil)
add("buffs.dungeonTank",1,nil,"Only as dungeon tank","buffScroll","paladin righteous fury dungeon tank role",nil,"PALADIN")
add("buffs.expiry",1,nil,"Combat expiry warning","combatExpiry","expire combat warning",nil,nil)
add("buffs.bg",1,nil,"Rebuff after BG deaths","bgRecovery","battleground recovery death personal buffs bg",nil,nil)
add("buffs.form",1,nil,"SmartShift: restore previous form","smartShift","form ghost wolf",nil,"smartshift")
add("diag.setup",11,nil,"Run initial setup","classSetup","review class setup onboarding walkthrough wizard first time start again",nil,nil)
add("helpers.tracking",1,"helpers","Tracking","helpers.trackerPick","tracking minimap herbs mining pet and tracking class helpers","Class helpers are shared by this character's setups.",nil)
add("helpers.treasure",1,"helpers","Keep Find Treasure active","helpers.treasure","dwarf treasure racial",nil,"treasure")
add("helpers.pet",1,"helpers","Keep my pet ready","helpers.petCheck","hunter warlock demon pet class readiness lone wolf petless",nil,"pet")
add("helpers.petFeed",1,"helpers","Remind me to feed my pet","helpers.petFeedCheck","hunter pet feeding happiness content unhappy",nil,"HUNTER")
add("helpers.petFoodAuto",1,"helpers","Auto-select pet food","helpers.petFeedAutoCheck","hunter pet automatic feed food diet",nil,"HUNTER")
add("helpers.petFood",1,"helpers","Drag pet food here","helpers.petFeedFood","hunter pet food one click feed bag diet",nil,"HUNTER")
add("helpers.manaGem",1,"helpers","Conjure a mana gem","helpers.manaGemCheck","mage conjure mana ruby citrine jade agate class helpers",nil,"MAGE")
add("helpers.healthstone",1,"helpers","Prepare a personal Healthstone","helpers.stoneCheck","warlock healthstone class readiness",nil,"WARLOCK")
add("helpers.soulstone",1,"helpers","Keep a Soulstone up","helpers.soulCheck","warlock soulstone healer assigned target class readiness",nil,"WARLOCK")
add("helpers.oath",1,"helpers","Maintain assigned Oath","helpers.oathCheck","paladin oath class readiness",nil,"PALADIN")
add("cleanse.enable",14,"cleansing","Out-of-combat cleanse","cleanseEnable","cleanse dispel decurse debuff",nil,nil)
add("cleanse.types",14,"cleansing","What to remove","cleanseTypesAnchor","magic poison disease curse removal",nil,nil)
add("cleanse.border",14,"cleansing","Border colour by type","cleanseBorder","border outline glow color",nil,nil)
add("cleanse.who",14,"cleansing","Who","cleanseWho.cleanseSelf","self group target nearby",nil,nil)
add("cleanse.revive",14,"cleansing","Offer resurrection","reviveEnable","resurrect revive rebirth healer","Your class must have a resurrection ability.",nil)
add("cleanse.order",14,"cleansing","Cleanse before resurrection","cleanseFirst","order revive cleanse",nil,nil)
add("cleanse.never",14,"cleansing","Never cleanse","cleanseNeverButton","ignore blacklist debuff dangerous injection","Shared by all characters.",nil)
add("cleanse.restore",14,"cleansing","Restore built-in entries","cleanseNeverButton","reset dangerous exclusion",nil,nil)
add("cleanse.self",14,"combat","Yourself","combatCleanse","combat cleanse self solo click left right","Icon settings has its size, opacity, style and place.",nil)
add("cleanse.selficon",14,"combat","Icon settings","combatSelfButton","combat cleanse self icon size opacity style move position",nil,nil)
add("cleanse.preview",14,"combat","Self preview","combatCleansePreviewButton","combat cleanse preview",nil,nil)
add("cleanse.group",14,"combat","Party and raid","combatGridUI.enabled","combat cleanse group grid frames boxes","Prepared group clicks are independent of the main icon. No reminder sounds.",nil)
add("cleanse.size",14,"combat","Icon size","combatGridUI.size","combat cleanse tiny small boxes grid size",nil,nil)
add("cleanse.spacing",14,"combat","Spacing","combatGridUI.gap","combat cleanse grid spacing gap",nil,nil)
add("cleanse.columns",14,"combat","Icons per line","combatGridUI.columns","combat cleanse grid columns rows","Raid subgroup layout fixes five icons per line.",nil)
add("cleanse.grow",14,"combat","Grow","combatGridUI.direction","combat cleanse grid direction",nil,nil)
add("cleanse.subgroup",14,"combat","Group by raid subgroup (five per line)","combatGridUI.subgroup","combat cleanse grid subgroup",nil,nil)
add("cleanse.opacity",14,"combat","Idle opacity","combatGridUI.idleOpacity","combat cleanse grid opacity",nil,nil)
add("cleanse.style",14,"combat","Style","combatGridUI.style","combat cleanse grid style",nil,nil)
add("cleanse.colors",14,"combat","Class colors","combatGridUI.classColors","combat cleanse grid color colours",nil,nil)
add("cleanse.move",14,"combat","Move frames","combatGridUI.move","combat cleanse grid position edit preview",nil,nil)
add("cleanse.follow",14,"combat","Follow my buff icon","combatGridUI.follow","combat cleanse grid position follow",nil,nil)
add("cleanse.reset",14,"combat","Reset frames","combatGridUI.reset","combat cleanse grid defaults reset",nil,nil)
add("groups.enable",2,nil,"Enable party / raid","groupEnable","party raid group enable",nil,nil)
add("groups.smart",2,nil,"Use group spells automatically","smartGroup","prayer brilliance greater threshold group version spell arcane gift of the wild fortitude spirit shadow protection kings wisdom might sanctuary",nil,nil)
add("groups.threshold",2,nil,"Group threshold","groupCasting","one player solo self greater minimum needing three players threshold group version spell","Open the settings button to choose the minimum number of players.",nil)
add("groups.coverage",2,nil,"Default coverage","groupSharedTitle","include my party subgroup raid groups recipients coverage",nil,nil)
add("groups.buff",2,nil,"Per-buff customization","groupEachCard","class tank healer role self recipients who gets this buff single target when gone allow",nil,nil)
add("groups.pets",2,nil,"Buff pets","buffPets","pet group",nil,nil)
add("groups.ready",2,nil,"Top up at ready checks","readyTopUp","ready check group",nil,nil)
add("groups.role",2,nil,"Guess tanks from stance","roleGuess","tank healer role stance",nil,nil)
add("groups.self",2,nil,"On me","groupRoleSelf","tank healer role cast on myself self include exclude","Choose whether this buff follows your role, always includes you, or skips you. Party and raid save separate choices.",nil)
add("groups.paladin",2,nil,"Party blessings","blessingCardB","paladin class blessing kings wisdom might same everyone by class follow raid defaults group tank healer role order priority",nil,"PALADIN")
add("groups.exceptions",2,nil,"Player exceptions","blessingCardB","paladin wisdom blessing exception remember player","Expand a class row to choose a player's blessing and Remember it.","PALADIN")
add("groups.greater",2,nil,"Use Greater Blessings","blessingSmart","paladin greater reagent blessing kings wisdom might sanctuary group version",nil,"PALADIN")
add("groups.follow",2,nil,"Follow My buffs","followBuffSettings","paladin assignment reset use buffs settings follow",nil,"PALADIN")
add("groups.filters",2,nil,"Recipient filters","blessingFilterButton","paladin exclude skip players class filter recipients blessing",nil,"PALADIN")
add("groups.copy",2,nil,"Copy party assignments","copyPartyBlessings","paladin raid copy party blessings groups assignments",nil,"PALADIN")
add("groups.group",2,nil,"Buff this group","blessingSelected","paladin raid group subgroup enable skip blessing",nil,"PALADIN")
add("groups.sounds",2,nil,"Buff sounds","blessingSoundsButton","sound ding blessing buff mute",nil,"PALADIN")
add("cleanse.rebirth",14,"cleansing","Also use Rebirth","reviveRebirth","druid rebirth resurrect combat revive",nil,"DRUID")
add("thanks.heading",9,nil,"Thank-yous","helpers.checks.helperThanks","thank thanks yous emote whisper",nil,nil)
add("helpers.heading",9,nil,"Everyday helpers","pauseResting","everyday helpers conveniences resting pvp dismiss",nil,nil)
add("buffs.charges",1,nil,"Refresh at charges",nil,"shield lightning water earth charges stacks refresh",nil,"SHAMAN")
add("target.enable",3,nil,"Enable friendly target buffing","friendlyTarget","target player buff",nil,nil)
add("target.refresh",3,nil,"Default target refresh","targetDefaultSlider","target seconds refresh default timings",nil,nil)
add("target.blessings",3,nil,"Class-aware target blessings","targetClassAware","paladin priority kings wisdom might fallback",nil,"PALADIN")
add("target.fallback",3,nil,"Allow fallback to the next blessing","targetBlessingFallback","paladin fallback priority",nil,"PALADIN")
add("target.spells",3,nil,"Spell availability & refresh timing","targetHeaders","target class spells override timing allow availability priority order arrows first",nil,nil)
add("target.nearby",3,nil,"Include in Nearby","targetNearbyOptions","exclude disable nearby fortitude divine spirit friendly players filter",nil,nil)
add("nearby.enable",4,nil,"Enable nearby window","nearbyEnable","nearby list names",nil,nil)
add("nearby.all",4,nil,"Show all nearby players","nearbyAll","list everyone",nil,nil)
add("nearby.instances",4,nil,"Show in dungeons and raids","nearbyInInstances","nearby dungeon raid instance pause",nil,nil)
add("nearby.buff",4,nil,"Offer nearby buffs","nearbyBuffing","nearby buff offers",nil,nil)
add("nearby.invite",4,nil,"Show invite / suggest buttons","nearbyInvites","invite join group",nil,nil)
add("nearby.names",4,nil,"Show full names","nearbyFullNames","names surname",nil,nil)
add("nearby.level",4,nil,"Show level","nearbyShowLevel","level",nil,nil)
add("nearby.social",4,nil,"Mark friends and guild members","nearbyMarkSocial","friend guild",nil,nil)
add("nearby.rest",4,nil,"Buff while resting","nearbyWhileResting","town inn resting",nil,nil)
add("nearby.short",4,nil,"Hold back short buffs, like Thorns","nearbyHoldShort","short thorns",nil,nil)
add("nearby.rank",4,nil,"Offer higher rank buffs","nearbyRankUpgrades","rank upgrade",nil,nil)
add("nearby.favor",4,nil,"Return the favor","nearbyFavor","buff back",nil,nil)
add("nearby.mana",4,nil,"Mana reserve","nearbyManaFloor","mana pause",nil,nil)
add("nearby.pvp",4,nil,"Prevent accidental PvP flagging","nearbyPvp","pvp flag protection",nil,nil)
add("nearby.guide",4,nil,"How Nearby works","nearbyGuideToggle","guide help icons",nil,nil)
add("cons.enable",5,nil,"Enable consumable reminders","consumablesEnable","food flask elixir utility",nil,nil)
add("cons.rest",5,nil,"Pause while resting","consumableRestPause","food consumable town inn resting","Pauses consumable reminders in cities and inns for this setup. Ordinary buffs and weapons have separate resting choices.",nil)
add("cons.hideempty",5,nil,"Hide when out of stock","consumableHideEmpty","click icon hide empty none left zero stock consumable","Click reminders only. Off keeps the greyed icon with a 0.",nil)
add("cons.food",5,nil,"Food","consumableRows.1","food type strength agility stamina intellect spirit spell healing critical stat filter where location dungeon raid everywhere group raids only auto manual choose order priority smallest stack lowest stock fewest least lowest level leftovers use up",nil,nil)
add("cons.flask",5,nil,"Flask","consumableRows.2","flask type health mana spell resistance stamina stat filter where location dungeon raid group raids only auto manual choose order priority smallest stack lowest stock fewest least lowest level leftovers use up","Auto order (lowest stock or lowest level first) is in the item chooser.",nil)
add("cons.elixir",5,nil,"Elixirs","consumableRows.3","elixir where location dungeon raid auto manual choose multiple",nil,nil)
add("cons.utility",5,nil,"Utility","consumableRows.4","utility equipment censer headmaster where location choose multiple",nil,nil)
add("cons.scrolls",5,nil,"Scrolls","consumableRows.4.prev","scroll stat buff scrolls agility armor protection intellect spirit stamina strength",nil,nil)
add("cons.retry",5,nil,"Retry reminders","consumeRetry","consumable retry restore",nil,nil)
add("sup.enable",15,nil,"Enable supply warnings","supplyEnable","stock ammo arrows bullets reagent",nil,nil)
add("sup.hunter",15,nil,"Track ammo and pet food","supplyHunter","hunter stock ammo arrows bullets pet food automatic follow",nil,"HUNTER")
add("sup.shards",15,nil,"Track Soul Shards","supplyShards","warlock stock soul shard automatic",nil,"WARLOCK")
add("sup.reagents",15,nil,"Track class reagents","supplyReagents","stock reagent economy powder candle berries thornroot seed symbol ankh rune feather automatic",nil,"reagents")
add("sup.icon",15,nil,"Reminder icon","supplyShowIcon","stock display",nil,nil)
add("sup.where",15,nil,"Outside towns","supplyAnywhereCheck","stock town location everywhere per item",nil,nil)
add("sup.add",15,nil,"Add by name","supplyAddBox","stock ammo arrows reagent add drag bags",nil,nil)
add("sup.stock",15,nil,"Warn below","supplyHint","stock ammo arrows bullets reagent threshold want","Set Warn below and Want on the tracked item's row.",nil)
add("sup.sound",15,nil,"Sound","supplySound","stock sound alerts",nil,nil)
add("sup.chat",15,nil,"Chat summary","supplyChat","stock chat ready check",nil,nil)
add("sup.restore",15,nil,"Restore alerts","supplyRestore","stock snoozed restore resume","Use Restore alerts on this page to end a stock-alert snooze.",nil)
add("camp.enable",6,nil,"Separate camp reminder","campingEnable","camp sleeping bag",nil,nil)
add("camp.benefit",6,nil,"Camp benefits","campingTrack","camp buff track",nil,nil)
add("camp.bag",6,nil,"Sleeping bag XP","sleepingTrack","camp sleeping bag experience",nil,nil)
add("camp.away",6,nil,"Warn away from camp","campingAnywhere","camp where location",nil,nil)
add("camp.warning",6,nil,"Warning time","campingWarning","camp expiry seconds",nil,nil)
add("camp.sound",6,nil,"Sound","campingSound","camp sound",nil,nil)
add("camp.resume",6,nil,"Resume reminder","campingResume","camp bring back snoozed resume restore","Appears while the camp reminder is snoozed.",nil)
add("camp.tray",6,nil,"Open camp tray","campingTrayButton","camp setup tray",nil,nil)
add("weap.enable",7,nil,"Enable weapon reminders","weaponEnable","weapon oil stone poison imbue",nil,nil)
add("weap.mode",7,nil,"Application mode","weaponApply","weapon oil stone remind apply",nil,nil)
add("weap.main",7,nil,"Main hand","weaponMain","weapon poison imbue main hand hands maintain",nil,nil)
add("weap.off",7,nil,"Off hand","weaponOff","weapon poison imbue off",nil,nil)
add("weap.coating",7,nil,"Oils and stones","coatingHeading","weapon oil stone coating choose",nil,nil)
add("weap.timing",7,nil,"Refresh before expiry","weaponTiming","weapon seconds refresh",nil,nil)
add("weap.replace",7,nil,"Replace a different buff with my preference","weaponReplace","weapon overwrite replace",nil,nil)
add("weap.rest",7,nil,"Pause while resting","weaponRestPause","weapon oil town inn resting","Pauses weapon reminders in cities and inns for this setup. Ordinary buffs and consumables have separate resting choices.",nil)
add("weap.empty",7,nil,"Skip when I have none","weaponSkipEmpty","weapon oil stock missing",nil,nil)
add("weap.location",7,nil,"Item setups","weaponsSetup","weapon oil stone poison imbue solo group dungeon raid instance everywhere location raids only setup choices",nil,nil)
add("weap.retry",7,nil,"Retry reminders","weaponRetry","weapon retry restore",nil,nil)
add("black.add",13,nil,"Add to blacklist","blackInput","blacklist block ignore player guild",nil,nil)
add("black.share",13,nil,"Share across all characters","blackShared","blacklist ignore blocked players characters guild account shared",nil,nil)
add("black.copy",13,nil,"Copy from profile...","blackSource","blacklist import copy share add entries merge blocked players","Copy adds blacklist entries. Profiles imports full settings, not only the blacklist.",nil)
add("black.ignore",13,nil,"Also skip players on my ignore list","blackIgnored","blacklist ignore",nil,nil)
add("black.target",13,nil,"Honor the blacklist for targets I pick","blackTargets","blacklist blocked target manual friendly selection apply players i target myself",nil,nil)
add("black.instance",13,nil,"Ignore the blacklist in dungeons and raids","blackInstances","blacklist dungeon raid",nil,nil)
add("look.nearby.size",8,"nearby","Window appearance","finderVisual.nearbyScale","nearby list scale size width visible rows background",nil,nil)
add("look.nearby.font",8,"nearby","Font","nearbyFontButton","nearby names text font bigger size outline",nil,nil)
add("look.nearby.side",8,"nearby","Invite and request buttons","nearbySide.1","nearby invite button side",nil,nil)
add("look.nearby.lock",8,"nearby","Lock window position","nearbyLock","nearby lock move position",nil,nil)
add("look.nearby.top",8,"nearby","Keep above other windows","nearbyOnTop","nearby strata top",nil,nil)
add("look.nearby.combat",8,"nearby","Keep open in combat","nearbyInCombat","nearby invite combat",nil,nil)
add("look.nearby.header",8,"nearby","Hide the title bar until the mouse is over the window","nearbyHideHeader","nearby header hover",nil,nil)
add("look.nearby.highlight",8,"nearby","Highlight next player","nearbyHighlight","gradient next buff",nil,nil)
add("look.nearby.stripes",8,"nearby","Show class stripes","nearbyClassStripes","stripe tint class",nil,nil)
add("look.nearby.color",8,"nearby","Highlight colour","nearbyHighlightMode","custom color gradient blue accent",nil,nil)
add("look.nearby.strength",8,"nearby","Highlight strength","nearbyStrength","gradient intensity opacity",nil,nil)
add("look.nearby.line",8,"nearby","Keep the hairline","nearbyKeepLine","nearby header line",nil,nil)
add("look.nearby.animate",8,"nearby","Animated list","nearbyAnimate","nearby motion animation",nil,nil)
add("look.nearby.result",8,"nearby","Show whether each cast worked","nearbyCastResult","nearby success error result",nil,nil)
add("look.nearby.quiet",8,"nearby","Hide idle and paused text","quietStatus","nearby empty paused quiet status text idle blank no message hide","Nearby status text only. Player rows, invites and requests stay available.",nil)
add("look.nearby.reset",8,"nearby","Restore window defaults","nearbyResetLook","nearby reset defaults",nil,nil)
add("binding.main",8,"binding","Set binding","bindingText","key mouse scroll hotkey normal",nil,nil)
add("binding.nearby",8,"binding","Set Nearby key","nearbyBindingText","nearby key mouse scroll hotkey",nil,nil)
add("binding.macro",8,"binding","Create action-bar macro","actionBarMacroButton","macro action bar controller gamepad",nil,nil)
add("binding.nearbyMacro",8,"binding","Create Nearby macro","nearbyMacroButton","second nearby macro action bar controller gamepad",nil,nil)
add("binding.nearbySlot",8,"binding","Separate Nearby slot","nearbySeparateSlot","separate nearby binding macro second action bar slot",nil,nil)
add("sound.default",8,"binding","Default sounds","reminderSoundButton","sound mute ding reminder default",nil,nil)
add("sound.cleanse",8,"binding","Cleanse sound","cleanseSoundButton","cleanse sound mute ding","Out of combat only. Nearby actions and combat cleanse frames are silent.",nil)
add("sound.camp",8,"binding","Camp sound","campSoundButton","camp sound mute ding",nil,nil)
add("sound.supply",8,"binding","Supply sound","supplySoundButton","stock supply sound mute ding",nil,nil)
add("sound.social",8,"binding","Friend sound","socialSoundButton","friend guild sound mute",nil,nil)
add("sound.friend",8,"binding","Alert me when a friend or guildmate appears in Nearby","socialAlert","friend guild social",nil,nil)
add("sound.channel",8,"binding","Audio channel","channelButton","sound master sfx channel",nil,nil)
add("sound.interval",8,"binding","Minimum interval","soundInterval","sound spam cooldown interval",nil,nil)
add("access.minimap",8,"binding","Minimap button","minimapCheck","minimap launcher quick access",nil,nil)
add("access.broker",8,"binding","Broker display","brokerCheck","broker launcher",nil,nil)
add("reset.all",11,nil,"Reset all settings","resetAllButton","reset defaults all start over",nil,nil)
add("interface.accent",8,"interface","Accent colour","accentMode","theme color colour active custom saved hex",nil,nil)
add("interface.scale",8,"interface","Window scale","optionsScaleSlider","interface options size scale",nil,nil)
add("interface.motion",8,"interface","Reduce animation","reduceMotion","motion animation",nil,nil)
add("interface.chatlanguage",8,"interface","Outgoing message language","chatLanguageChoice","english pm whisper chat output request thank",nil,nil)
add("interface.language",8,"interface","Language","languageChoice","english translation locale","All characters. Reload to apply. Spell and item names keep the game's language.",nil)
add("interface.features",17,nil,"Manage features",nil,"features modules presets essentials everyday full toolkit enable disable camping sleeping bag situational nearby combat cleansing consumables supplies weapons group check resurrection",nil,nil)
add("interface.reset",8,"interface","Restore interface defaults","restoreInterface","interface theme reset defaults",nil,nil)
add("thanks.enable",9,nil,"Thank players who buff me solo","helpers.checks.helperThanks","thank emote solo",nil,nil)
add("thanks.outside",9,nil,"Thank players outside my group","helpers.thanksOutsiders","thank outsider group",nil,nil)
add("thanks.rest",9,nil,"Keep thanking while resting","helpers.thanksResting","thank town inn resting",nil,nil)
add("thanks.manual",9,nil,"Offer a manual thank-you","helpers.manualThanks","thank whisper backup",nil,nil)
add("thanks.message",9,nil,"Thank-you message","helpers.thankMessage","thank message whisper %s",nil,nil)
add("thanks.emote",9,nil,"Solo response emote","helpers.thankEmote","thank salute emote",nil,nil)
add("thanks.delay",9,nil,"Delay","helpers.thankDelay","thank delay seconds",nil,nil)
add("requests.enable",4,nil,"Offer buff requests in Nearby","helpers.requestEnable","request ask party raid buffs enable switch provider providers potential",nil,nil)
add("requests.group",4,nil,"Party and raid","helpers.groupRequestEnable","request ask party group raid buffs",nil,nil)
add("requests.chat",4,nil,"Dungeon chat","helpers.groupRequestPartyChat","request dungeon chat",nil,nil)
add("requests.message",4,nil,"Message","helpers.requestMessage","request ask message whisper",nil,nil)
add("requests.buffs",4,nil,"Buffs to request","helpers.requestBuffsAnchor","request buff buffs choose which blessing kings wisdom might thorns desired",nil,nil)
add("helpers.dismiss",9,nil,"Right-click to dismiss a reminder","helpers.checks.helperDismiss","dismiss right click duration",nil,nil)
add("helpers.duration",9,nil,"Dismiss lasts","helpers.dismissMinutes","dismiss seconds minutes duration",nil,nil)
add("helpers.restore",9,nil,"Restore reminders","helpers.restoreButton","restore dismissed buff stronger suppression","Camp snooze and stock alerts have separate restore controls.",nil)
add("helpers.bounce",9,nil,"Stop repeated stronger-buff errors","helpers.checks.helperBounce","stronger rank error suppress",nil,nil)
add("helpers.quick",9,nil,"Choose consumables from the icon","helpers.checks.helperQuick","food hover consumable choose",nil,nil)
add("check.food",18,nil,"Food","checkPage.food","group check food well fed",nil,nil)
add("check.flask",18,nil,"Flask","checkPage.flask","group check flasks",nil,nil)
add("check.elixirs",18,nil,"Elixirs","checkPage.elixirs","group check elixirs",nil,nil)
add("check.preview",18,nil,"Sample raid","checkPage.details","group check quick strip preview sample details",nil,nil)
add("helpers.coverage",18,nil,"Show missing buffs in","checkPage.stripEnabled","group check automatic open raid party missing buffs coverage",nil,nil)
add("helpers.coverageOpen",18,nil,"Open Group check","checkPage.groupCheckOpen","open group check raid party preview sample missing buffs report",nil,nil)
add("helpers.coverageReset",18,nil,"Reset position","checkPage.groupCheckReset","group check window position reset move drag",nil,nil)
add("helpers.groupcheck",18,nil,"Group check everywhere","groupCheckEverywhere","group check consumables food flask elixir outside instances open world everywhere","Off (default): Group check only checks consumables in dungeons and raids.",nil)
add("helpers.coverageReady",18,nil,"Open on ready check","checkPage.groupCheckReady","group check ready check raid leader assist",nil,nil)
add("helpers.discovery",9,nil,"Find unrecognized consumables","helpers.checks.helperDiscovery","unsupported discover consumable",nil,nil)
add("helpers.rest",9,nil,"Pause reminders while resting","pauseResting","town inn resting personal","Ordinary buffs and automatic stock alerts. Other features have their own resting choices.",nil)
add("helpers.pvp",9,nil,"Prevent accidental PvP flagging","pvpProtection","pvp protection flag",nil,nil)
add("profile.active",10,nil,"Active profile","profiles.active","profile switch shared",nil,nil)
add("profile.rename",10,nil,"Rename...","profiles.rename","profile rename name")
add("profile.create",10,nil,"Create a new profile","profiles.create","profile create rename",nil,nil)
add("profile.copy",10,nil,"Copy from profile","profiles.copy","profile copy class character",nil,nil)
add("profile.reset",10,nil,"Reset profile","profiles.reset","profile reset defaults",nil,nil)
add("profile.delete",10,nil,"Delete profile","profiles.delete","profile delete remove",nil,nil)
add("profile.share",10,nil,"Share settings","profiles.exportButton","profile export import full settings","Transfers more than blacklist entries. Review the import before applying it.",nil)
add("diag.full",11,nil,"Full check-up","diagCheckup","debug report log stuck diagnostic blocked paused reminder missing why reason",nil,nil)
add("diag.debug",11,nil,"Debug","diagText","debug status report",nil,nil)
add("diag.private",11,nil,"Hide player names","diagHideNames","privacy names report",nil,nil)
add("diag.pause",11,nil,"Explain pauses in chat","diagPauseNotes","pause debug chat",nil,nil)
add("diag.profile",11,nil,"Measure refresh cost","profileCheck","performance profiler",nil,nil)
add("diag.inspect",11,nil,"Inspect buffs","inspectBuffs","inspect aura debug",nil,nil)
add("diag.why",11,nil,"Why nothing shows","whyNothing","why no reminder nothing showing missing blank not working stuck paused hidden",nil,nil)
add("patch.notes",12,nil,"Patch notes","patchUnread","version release changelog",nil,nil)
add("buffs.context",1,nil,"Solo / Party / Raid","context.buffs.buttons.solo","setup context inheritance","Opens the controls for the setup you are editing. No setup, spec or values are changed.")
add("buffs.solo-version",1,nil,"Solo group spells","context.buffs.groupSpell","solo alone version group single self personal lowest prefer greater arcane brilliance gift of the wild prayer of fortitude shadow protection spirit blessing kings wisdom might sanctuary just me only me","Shown when you edit the Solo setup. Choose group or single-target versions for yourself; this never enables buffing other players.","solosupport")
add("buffs.solo",1,nil,"Reset to Solo","context.buffs.reset","use solo settings reset to solo inherit copy follow","Shown only while Party or Raid still has older separate choices. It drops them so one set of choices applies everywhere.")
add("buffs.spec",1,nil,"Different settings per spec","context.buffs.specCheck","spec specialization 2","Opens the controls for the setup you are editing. No setup, spec or values are changed.")
add("consumables.context",5,nil,"Solo / Party / Raid","context.consumables.buttons.solo","setup context inheritance","Opens the controls for the setup you are editing. No setup, spec or values are changed.")
add("consumables.solo",5,nil,"Reset to Solo","context.consumables.reset","use solo settings reset to solo inherit copy follow","Shown only while Party or Raid still has older separate choices. It drops them so one set of choices applies everywhere.")
add("consumables.spec",5,nil,"Different settings per spec","context.consumables.specCheck","spec specialization 2","Opens the controls for the setup you are editing. No setup, spec or values are changed.")
add("weapons.context",7,nil,"Solo / Party / Raid","context.weapons.buttons.solo","setup context inheritance","Opens the controls for the setup you are editing. No setup, spec or values are changed.")
add("weapons.solo",7,nil,"Reset to Solo","context.weapons.reset","use solo settings reset to solo inherit copy follow","Shown only while Party or Raid still has older separate choices. It drops them so one set of choices applies everywhere.")
add("weapons.spec",7,nil,"Different settings per spec","context.weapons.specCheck","spec specialization 2","Opens the controls for the setup you are editing. No setup, spec or values are changed.")
add("cons.setup",5,nil,"Item setups","consumablesSetup","solo group dungeon raid food flask elixir utility setup choices",nil,nil)
add("weap.setup-reset",7,nil,"Follow broader setups","weaponsSetupReset","reset inherit weapon setup",nil,nil)
add("cons.setup-reset",5,nil,"Follow broader setups","consumablesSetupReset","reset inherit consumable setup",nil,nil)
add("place.enable",16,nil,"Enable situational reminders","placeEnable","potion flask elixir food oil consumable trinket carrot argent dawn commission fear ward levitate class buff spell riding fishing pole swim belt automatic equip swap zone biome",nil,nil)
add("place.preset",16,nil,"Ready-made rules","placePreset","potion flask elixir food oil consumable protection trinket carrot argent dawn commission seal rune riding swim belt suggestion",nil,nil)
add("place.add",16,nil,"Add your own item","placeAddBox","custom item gear ring trinket cloak boots speed weapon shield relic rule drag bags zone biome dungeon",nil,nil)
add("place.useful",16,nil,"Useful here","placeUseful","curated items gear in bags equipped suggestions current location enemy creature day night catalog",nil,nil)
add("place.restore",16,nil,"Restore my usual gear","placeRestore","put back old trinket usual gear key",nil,nil)
add("place.sound",16,nil,"Play a sound","placeSoundOn","situational sound alert ding mute",nil,nil)
add("place.chat",16,nil,"Tell me about automatic changes","placeChat","chat message automatic gear",nil,nil)
add("place.reset",16,nil,"Reset position","placeWindowReset","situational window move default",nil,nil)
add("place.auto",16,nil,"Only when something is ready","placeWindowAuto","situational window hide empty actionable automatic",nil,nil)
add("place.window",16,nil,"Show the Situational window","placeWindow","window list equip gear here now compact",nil,nil)
add("look.buff.layout",8,"buff","Layout","finderVisual.size","buff reminder size opacity icon style")
add("look.buff.clickIconSize",8,"buff","Click icon size","finderVisual.manualConsumableSize","resize small consumable icons click mode detached size")
add("look.buff.text",8,"buff","Text","fontButton","buff reminder font names labels size outline color colour spacing visible position split above below left right side")
add("look.buff.effect",8,"buff","Effect","effectButton","buff reminder glow pulse color speed")
add("look.buff.position",8,"buff","Move reminders",nil,"buff reminder move position lock unlock strata top reset")
add("look.cards.style",8,"cards","Card","cards.cardFrame","cards placards card style frame class minimal plain slim wow classic forever size width height opacity background painted backgrounds spell artwork")
add("look.cards.color",8,"cards","Background","cards.cardColor","cards minimal background color colour custom tint panel")
add("look.cards.rows",8,"cards","Small cards","cards.cardRowFrame","cards small next queue align left center right above below large card only small style minimal match")
add("look.cards.text",8,"cards","Text","cards.cardFont","cards font text size outline")
add("look.cards.top",8,"cards","Keep above other windows","cards.cardOnTop","cards strata top")
add("look.cards.timer",8,"cards","Timer","cards.cardTimer","cards timer cooldown sweep swipe line countdown global cooldown")
add("look.cards.position",8,"cards","Move cards",nil,"cards move position animation motion reset")
add("look.style",8,nil,"Icons or cards","styleSwitch.cards","switch reminder style icons cards placards flair minimal")
add("look.camp.layout",8,"camp","Layout","finderVisual.campSize","camp reminder size opacity icon style")
add("look.camp.text",8,"camp","Text","campingTextFont","camp reminder font names labels size outline color colour spacing")
add("look.camp.effect",8,"camp","Effect","campingEffect","camp reminder glow pulse color speed")
add("look.camp.position",8,"camp","Move reminders",nil,"camp reminder move position strata top reset")
add("look.supply.layout",8,"supply","Layout","finderVisual.supplySize","supply reminder size opacity icon style")
add("look.supply.text",8,"supply","Text","supplyTextFont","supply reminder font names labels size outline color colour spacing")
add("look.supply.effect",8,"supply","Effect","supplyEffect","supply reminder glow pulse color speed")
add("look.supply.position",8,"supply","Move reminders",nil,"supply reminder move position strata top reset")
add("page.1",1,nil,"My buffs",nil,"page")
add("page.2",2,nil,"Groups",nil,"page")
add("page.3",3,nil,"Target",nil,"page")
add("page.4",4,nil,"Nearby",nil,"page")
add("page.5",5,nil,"Consumables",nil,"page")
add("page.6",6,nil,"Camping",nil,"page")
add("page.7",7,nil,"Weapons",nil,"page")
add("page.8",8,nil,"Customization",nil,"page")
add("page.9",9,nil,"Conveniences",nil,"page helpers extras everyday conveniences")
add("page.10",10,nil,"Profiles",nil,"page")
add("page.11",11,nil,"Diagnostics",nil,"page")
add("page.12",12,nil,"Patch notes",nil,"page")
add("page.13",13,nil,"Blacklist",nil,"page")
add("page.14",14,nil,"Cleanse",nil,"page")
add("page.15",15,nil,"Supplies",nil,"page")
add("page.16",16,nil,"Situational",nil,"page place gear trinket")
add("global.enable",1,nil,"Enable BuffTap","enable","enable disable all features","Controls every BuffTap feature. Untick individual buffs in My buffs to stop only their reminders.")
local domain={
 [1]="personal self buff class tracking",[2]="party raid group blessing",[3]="friendly target buff blessing",[4]="nearby players list",[5]="consumable food flask elixir utility",[6]="camp sleeping bag",[7]="weapon oil stone poison imbue",[8]="customization appearance look",[9]="helpers convenience",[10]="profiles settings",[11]="diagnostics debug report log",[12]="patch notes release",[13]="blacklist ignore block guild",[14]="cleanse dispel decurse",[15]="supplies stock ammo arrows bullets reagent",[16]="situational place zone biome gear trinket equip riding mount swimming dungeon"}
local aliases={
 ol="oil",ole="oil",huile="oil",aceite="oil",oleo="oil",town="resting",city="resting",inn="resting",
 ding="sound",chime="sound",ask="request",bigger="size",larger="size",tiny="size",small="size",
 boxes="grid",back="restore",dispel="cleanse",decurse="cleanse",oils="oil",dungeons="dungeon",raids="raid",
 names="names",specialization="spec",
 -- Russian (ruRU — folded lowercase, ё->е)
 ["еда"]="food",["фласка"]="flask",["настой"]="flask",["эликсир"]="elixir",["масло"]="oil",["яд"]="poison",
 ["звук"]="sound",["отдых"]="resting",["город"]="resting",["таверна"]="resting",["диспел"]="cleanse",
 ["чистка"]="cleanse",["очищение"]="cleanse",["рес"]="revive",["воскрешение"]="revive",["рядом"]="nearby",
 ["группа"]="group",["рейд"]="raid",["танк"]="tank",["хил"]="healer",["лекарь"]="healer",["спек"]="spec",
 ["таланты"]="spec",["запасы"]="stock",["припасы"]="stock",["лагерь"]="camp",["костер"]="camp",
 ["клавиша"]="key",["бинд"]="key",["размер"]="size",["спасибо"]="thank",["черный"]="blacklist",
 -- Simplified Chinese (zhCN)
 ["食物"]="food",["合剂"]="flask",["药剂"]="elixir",["武器油"]="oil",["磨刀石"]="stone",["毒"]="poison",["毒药"]="poison",
 ["驱散"]="cleanse",["净化"]="cleanse",["复活"]="revive",["战复"]="rebirth",["声音"]="sound",["音效"]="sound",
 ["休息"]="resting",["主城"]="resting",["旅馆"]="resting",["附近"]="nearby",["小队"]="party",["团队"]="raid",
 ["坦克"]="tank",["治疗"]="healer",["天赋"]="spec",["双天赋"]="spec",["补给"]="stock",["箭矢"]="ammo",
 ["营地"]="camp",["睡袋"]="camp",["快捷键"]="key",["按键"]="key",["大小"]="size",["感谢"]="thank",
 ["黑名单"]="blacklist",["祝福"]="blessing",["宠物"]="pet",["灵魂石"]="soulstone",["治疗石"]="healthstone",
 -- Traditional Chinese (zhTW)
 ["精煉"]="flask",["藥劑"]="elixir",["毒藥"]="poison",["驅散"]="cleanse",["淨化"]="cleanse",
 ["復活"]="revive",["戰復"]="rebirth",["聲音"]="sound",["隊伍"]="party",["團隊"]="raid",["治療"]="healer",
 ["天賦"]="spec",["雙天賦"]="spec",["補給"]="stock",["營地"]="camp",["睡袋"]="camp",["快捷鍵"]="key",
 ["按鍵"]="key",["感謝"]="thank",["黑名單"]="blacklist",["寵物"]="pet",["靈魂石"]="soulstone",["治療石"]="healthstone",
 -- Korean (koKR)
 ["음식"]="food",["영약"]="flask",["비약"]="elixir",["오일"]="oil",["숫돌"]="stone",
 ["독"]="poison",["해제"]="cleanse",["정화"]="cleanse",["부활"]="revive",["전투부활"]="rebirth",["소리"]="sound",
 ["효과음"]="sound",["휴식"]="resting",["대도시"]="resting",["여관"]="resting",["주변"]="nearby",
 ["파티"]="party",["공격대"]="raid",["공대"]="raid",["탱커"]="tank",["힐러"]="healer",["특성"]="spec",
 ["이중"]="spec",["보급품"]="stock",["화살"]="ammo",["야영"]="camp",["침낭"]="camp",["단축키"]="key",
 ["크기"]="size",["감사"]="thank",["차단"]="blacklist",["축복"]="blessing",["소환수"]="pet",["야수"]="pet",
 ["영혼석"]="soulstone",["생명석"]="healthstone",
 -- Italian (itIT — folded lowercase)
 ["cibo"]="food",["tonico"]="flask",["elisir"]="elixir",["olio"]="oil",["pietra"]="stone",["veleno"]="poison",
 ["purifica"]="cleanse",["dissolvi"]="cleanse",["resurrezione"]="revive",["rinascita"]="rebirth",["suono"]="sound",
 ["riposo"]="resting",["locanda"]="resting",["vicini"]="nearby",["gruppo"]="party",["incursione"]="raid",
 ["difensore"]="tank",["guaritore"]="healer",["specializzazione"]="spec",["scorte"]="stock",["frecce"]="ammo",
 ["accampamento"]="camp",["tasto"]="key",["dimensione"]="size",["grazie"]="thank",["benedizione"]="blessing",
 ["famiglio"]="pet",
}
local stop={a=true,an=true,the=true,["for"]=true,to=true,["in"]=true,my=true,i=true,how=true,can=true,only=true,stop=true,bring=true,show=true,buff=true,buffs=true,settings=true}
local folds={
 {"Ä","a"},{"ä","a"},{"Ö","o"},{"ö","o"},{"Ü","u"},{"ü","u"},{"ß","ss"},
 {"É","e"},{"é","e"},{"È","e"},{"è","e"},{"Ê","e"},{"ê","e"},{"Ë","e"},{"ë","e"},
 {"À","a"},{"à","a"},{"Â","a"},{"â","a"},{"Á","a"},{"á","a"},{"Ã","a"},{"ã","a"},{"Å","a"},{"å","a"},
 {"Ç","c"},{"ç","c"},{"Ì","i"},{"ì","i"},{"Î","i"},{"î","i"},{"Ï","i"},{"ï","i"},{"Í","i"},{"í","i"},
 {"Ò","o"},{"ò","o"},{"Ô","o"},{"ô","o"},{"Ó","o"},{"ó","o"},{"Õ","o"},{"õ","o"},
 {"Ù","u"},{"ù","u"},{"Û","u"},{"û","u"},{"Ú","u"},{"ú","u"},{"Ñ","n"},{"ñ","n"},
 -- Cyrillic uppercase -> lowercase (+ ё/Ё -> е so Russian searches match with or without ё)
 {"А","а"},{"Б","б"},{"В","в"},{"Г","г"},{"Д","д"},{"Е","е"},{"Ё","е"},{"ё","е"},{"Ж","ж"},{"З","з"},
 {"И","и"},{"Й","й"},{"К","к"},{"Л","л"},{"М","м"},{"Н","н"},{"О","о"},{"П","п"},{"Р","р"},{"С","с"},
 {"Т","т"},{"У","у"},{"Ф","ф"},{"Х","х"},{"Ц","ц"},{"Ч","ч"},{"Ш","ш"},{"Щ","щ"},{"Ъ","ъ"},{"Ы","ы"},
 {"Ь","ь"},{"Э","э"},{"Ю","ю"},{"Я","я"},
 -- CJK / full-width punctuation -> space
 {"，"," "},{"。"," "},{"："," "},{"；"," "},{"（"," "},{"）"," "},{"！"," "},{"？"," "},{"、"," "},
 {"《"," "},{"》"," "},{"「"," "},{"」"," "},{"【"," "},{"】"," "},{"·"," "},{"—"," "},
 {"’"," "},{"‘"," "},{"«"," "},{"»"," "},{"„"," "},{"“"," "},{"”"," "},{"…"," "},{"¿"," "},{"¡"," "},{"／"," "},
}
local function hasCJKOrHangul(token)
 for i=1,#token do if token:byte(i)>=224 then return true end end
 return false
end
local function asciiLower(c) return string.char(c:byte()+32) end
local function normalized(s)
 s=tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("|T.-|t","")
 if s:find("[\128-\255]") then
  for _,pair in ipairs(folds) do s=s:gsub(pair[1],pair[2]) end
 end
 -- Use explicit ASCII byte ranges so C-locale %p/%c/%s/lower never corrupt UTF-8 lead or continuation bytes.
 local text=s:gsub("[A-Z]",asciiLower):gsub("[^0-9a-z\128-\255]+"," ")
 return text:match("^ *(.-) *$")
end
function B:SearchFold(s) return normalized(s) end
local vocabularyCache={}
local function vocabulary()
 -- The English override keeps the client's small task vocabulary available.
 local locale=B.locale~="enUS" and B.locale or B.clientLocale
 if vocabularyCache[locale] then return vocabularyCache[locale] end
 local source=(B.SearchVocabulary or {})[locale]
 local entries={{text="do not",word="never"},{text="don t",word="never"}}
 if source then
  for canonical,variants in pairs(source.words) do
   for phrase in variants:gmatch("[^|]+") do entries[#entries+1]={text=normalized(phrase),word=canonical} end
  end
  for phrase in source.ignore:gmatch("[^|]+") do entries[#entries+1]={text=normalized(phrase),word=""} end
 end
 table.sort(entries,function(a,b) if #a.text~=#b.text then return #a.text>#b.text end; return a.text<b.text end)
 local value={entries=entries,segment=source and source.segment}
 vocabularyCache[locale]=value
 return value
end
local function queryTokens(needle)
 local vocab=vocabulary()
 local rest=needle
 local tokens,seen={},{}
 local strictOnly=false
 local function put(word)
  if word~="" and not stop[word] and not word:match("^%d+$") then
   word=aliases[word] or word
   if not seen[word] then tokens[#tokens+1]=word; seen[word]=true end
  end
 end
 while #rest>0 do
  rest=rest:gsub("^ +","")
  if #rest==0 then break end
  local match
  for _,entry in ipairs(vocab.entries) do
   if rest:sub(1,#entry.text)==entry.text and (vocab.segment or #rest==#entry.text or rest:sub(#entry.text+1,#entry.text+1)==" ") then match=entry; break end
  end
  if match then put(match.word); rest=rest:sub(#match.text+1)
  else
   local word=rest:match("^[^ ]+")
   put(word)
   if vocab.segment and word:find("[\128-\255]") then strictOnly=true end
   rest=rest:sub(#word+1)
  end
 end
 if seen.cleanse then
  for i,token in ipairs(tokens) do if token=="not" or token=="no" then tokens[i]="never" end end
 end
 if #tokens==0 then tokens={needle} end
 return tokens,strictOnly
end
local function hit(text,token)
 local allowSubstring=#token>=5 or hasCJKOrHangul(token)
 local found=(" "..text):find(" "..token,1,true) or (allowSubstring and text:find(token,1,true))
 if found then return found end
 -- English singular/plural alternatives; do not stem arbitrary UTF-8 words.
 if #token>4 and token:match("^[a-z]+s$") and token:sub(-2)~="ss" then
  local singular=token:sub(1,-2)
  return (" "..text):find(" "..singular,1,true)
 end
end
local nearbyRequirements={["nearby.buff"]="buffs",["nearby.rest"]="actions",["nearby.short"]="short",["nearby.rank"]="upgrades",["nearby.favor"]="buffs",["nearby.mana"]="actions",["nearby.pvp"]="actions"}
local groupCapRequirements={["groups.smart"]="pairs",["groups.threshold"]="pairs",["groups.pets"]="pets",["groups.ready"]="maintenance",["groups.role"]="roles",["groups.self"]="roles"}
local legacyContextCategory={["buffs.context"]="buffs",["buffs.solo"]="buffs",["consumables.context"]="consumables",["consumables.solo"]="consumables",["weapons.context"]="weapons",["weapons.solo"]="weapons",["buffs.reset"]="buffs",["consumables.reset"]="consumables",["weapons.reset"]="weapons"}
local function applicable(e)
 if not B:ModulePageOn(e.tab) then return false end
 if not B:ModuleOn("cleanse") and (e.id=="sound.cleanse" or e.id=="cleanse.enable" or e.id=="cleanse.who" or e.id=="cleanse.border" or e.id=="cleanse.revive" or e.id=="cleanse.order" or e.id=="cleanse.rebirth") then return false end
 if e.id=="sound.supply" and not B:ModuleOn("supplies") then return false end
 if not B:ModuleOn("consumables") and (e.id=="look.buff.clickIconSize" or e.id=="helpers.quick" or e.id=="helpers.discovery") then return false end
 if e.id=="sound.camp" and not B:ModuleOn("camping") then return false end
 if e.view=="combat" and not B:ModuleOn("combatcleanse") then return false end
 if not B:ModuleOn("nearby") and (e.id=="target.nearby" or e.id=="sound.friend" or e.id=="sound.social" or e.id:match("^binding%.nearby")) then return false end
 if e.tab==8 and e.view and not B:AppearanceViewShown(e.view) then return false end
 local class=A.Class("player")
 if e.tab==14 and not B:CanCleanseAnything() and not B:CanConfigureRevive() then return false end
 if (e.id=="cleanse.revive" or e.id=="cleanse.order") and not B:CanConfigureRevive() then return false end
 if e.id=="cleanse.order" and not B:CanCleanseAnything() then return false end
 if (e.tab==2 or e.tab==3) and not e.id:match("^page%.") and not B:HasTargetedGroupBuffs() then return false end
 if (e.id=="groups.pets" or e.id=="groups.ready" or e.id=="groups.self") and class=="PALADIN" then return false end
 local groupCap=groupCapRequirements[e.id]
 if groupCap and class~="PALADIN" and B.ClassGroupCapabilities then
  if not B:ClassGroupCapabilities()[groupCap] then return false end
 end
 local legacyCat=legacyContextCategory[e.id]
 if legacyCat and B.SituationLegacy and not B:SituationLegacy(legacyCat) then return false end
 if e.tab==1 and e.id:match("^buffs%.") and not B:HasPersonalReminderBuffs() then return false end
 local needed=nearbyRequirements[e.id]
 if needed and not B:NearbyCapabilities()[needed] then return false end
 if e.applies=="smartshift" then return class=="DRUID" or class=="SHAMAN" end
 if e.applies=="solosupport" then return B.SoloVersionSupported~=nil and B:SoloVersionSupported() end
 if e.applies=="reagents" then return B.ClassReagents[class]~=nil end
 if e.applies=="pet" then return class=="HUNTER" or class=="WARLOCK" end
 if e.applies=="treasure" then return B.helperWindow and B.helperWindow.treasure and B.helperWindow.treasure:IsShown() end
 return not e.applies or e.applies==class
end
local function resolve(path)
 if not path then return nil end
 local f=B.options
 if path=="groupRoleSelf" then
  for _,row in ipairs(f.assignRows or {}) do
   if row.def and row.def.key==f.selectedAssignment and row.roleSelf:IsShown() then return row.roleSelf end
  end
  return f.groupEachCard
 end
 local alternatives={targetNearbyOptions=f.targetNearbyOptions and f.targetNearbyOptions:IsShown() and f.targetNearbyOptions or f.targetHeaders,groupEachCard=f.groupEachCard or f.blessingCardB,groupEnable=f.groupEnable or f.blessingGroupEnable,smartGroup=f.smartGroup or f.blessingSmart,groupNeedSlider=f.groupNeedSlider or f.blessingThreshold,groupCasting=f.groupCasting or f.blessingCasting,assignmentListTitle=f.assignmentListTitle or f.blessingIntro,groupSharedTitle=f.groupSharedTitle or f.blessingIntro,roleGuess=f.roleGuess or f.blessingRoleGuess}
 if alternatives[path] then return alternatives[path] end
 local node=f
 local first=path:match("^[^.]+")
 if first=="helpers" then node=B.helperWindow; path=path:sub(9)
 elseif first=="context" then node=B.contextControls; path=path:sub(9) end
 for key in path:gmatch("[^.]+") do
  if not node then return nil end
  node=node[tonumber(key) or key]
 end
 return node
end
local function resultNote(e)
 if e.id=="helpers.restore" and not B:ModuleOn("camping") then return L("Restores dismissed reminders and stronger-buff alerts. Use Consumables to retry items and Supplies to restore stock alerts.") end
 local note=e.note and L(e.note) or L("Opens settings. Your choices stay unchanged.")
 local control=resolve(e.anchor)
 if control and control.IsEnabled and not control:IsEnabled() then note=L("Currently unavailable. Check the feature switch and requirements on this page.").." "..note end
 return note
end
local booleanValues={["weap.rest"]="weaponsPauseResting",["cons.rest"]="consumablesPauseResting",["cons.hideempty"]="consumableHideEmpty",["helpers.rest"]="pauseResting",["look.nearby.quiet"]="quietStatusText",["helpers.quick"]="helperQuick"}
local setupPillNames={everywhere="Solo",groups="Group",instances="Dungeons and raids",raids="Raids only"}
function B:SettingsResultValue(e)
 local key=booleanValues[e.id]
 local category=(e.id=="weap.location" or e.id=="weap.rest") and "weapons" or e.id:match("^cons%.") and "consumables"
 if key then
  local values=category and self:EditorSettings(category) or self.db
  return L("Current: %s",L(values[key]==true and "On" or "Off"))
 end
 if not category then return nil end
 if e.id~="weap.location" and e.id~="cons.setup" then
  local familyIndex=({["cons.food"]=1,["cons.flask"]=2,["cons.elixir"]=3,["cons.utility"]=4})[e.id]
  if not familyIndex then return nil end
 end
 local editScope=self:ItemEditScope(category)
 local activeScope=self:ActiveItemScope(category)
 local labelName=setupPillNames[editScope] or "Solo"
 if not self:SpecEnabled() and editScope==activeScope then
  return L("Current: %s",L(labelName))
 end
 if self:SpecEnabled() then
  return L("Editing %s: %s",L("Spec %d",self:EditSpec()),L(labelName))
 end
 return L("Current: %s",L(labelName))
end
local function visibleAnchor(e)
 local anchor=resolve(e.id=="groups.buff" and A.Class("player")=="PALADIN" and "blessingCardB" or e.anchor)
 if anchor and anchor.IsVisible and anchor:IsVisible() then return anchor end
 local f=B.options
 -- Conditional/dynamic controls deliberately fall back to their visible pane, never an invisible target.
 if e.tab==8 then return f.appearancePanes[e.view or f.appearanceView] end
 if e.tab==14 and e.view then return f.cleansePanes[e.view] end
 return f.pages[e.tab]
end
function B:SettingsDestinations() return registry end
function B:SettingsFinderLabels() return pages,views end
function B:SettingsDestinationAnchor(entry) return resolve(entry.anchor) end
function B:SettingsDestinationApplies(entry) return applicable(entry) end
-- Names that come from the game data are indexed from the data itself, so a new oil, food or spell is findable
-- without anyone typing it into the registry above. Both the English and the localized name are searchable.
local dataTermsCache
local function nameTerms(list)
 local out={}
 for _,name in ipairs(list) do out[#out+1]=name; out[#out+1]=L(name) end
 return table.concat(out," ")
end
local function buildDataTerms()
 local terms={}
 local function put(id,text) terms[id]=(terms[id] and terms[id].." " or "")..text end
 local weapons={}
 for _,choice in ipairs(B.WeaponChoices or {}) do weapons[#weapons+1]=choice.name end
 for _,choice in ipairs(B.CoatingChoices or {}) do weapons[#weapons+1]=choice.name end
 local weaponText=nameTerms(weapons)
 for _,id in ipairs({"weap.coating","weap.main","weap.off","sup.add","sup.stock"}) do put(id,weaponText) end
 -- Warlock stones and Mage scrolls are created or conjured, so those words lead to the main-hand choice.
 put("weap.main","create conjure make firestone spellstone stones warlock mage scroll imbue")
 put("weap.coating","create conjure make firestone spellstone auto automatic best")
 local byFamily={food={},flask={},elixir={},utility={}}
 local scrolls={}
 for _,family in ipairs(B.ConsumableFamilies or {}) do
  local group=family.key=="food" and "food" or family.key=="flask" and "flask" or tostring(family.key):match("^elixir") and "elixir" or "utility"
  for _,pickerGroup in ipairs(family.pickerGroups or {}) do
   if pickerGroup[1]~="scrolls" then byFamily.utility[#byFamily.utility+1]=pickerGroup[2] end
  end
  for _,item in ipairs(family.items or {}) do
   if item.name then local list=byFamily[group]; list[#list+1]=item.name end
   if family.key=="utility" and item.scrollRank then scrolls[#scrolls+1]=item.name end
  end
 end
 put("cons.scrolls",nameTerms(scrolls))
 for group,list in pairs(byFamily) do
  local text=nameTerms(list)
  put("cons."..group,text); put("sup.add",text); put("sup.stock",text)
 end
 local spells,tracking={},{}
 for _,buff in ipairs(B.Buffs or {}) do
  if buff.name then
   local list=buff.kind=="tracking" and tracking or spells
   list[#list+1]=buff.name
  end
 end
 local curated={}
 for _,preset in ipairs(B.PlacePresets or {}) do curated[#curated+1]=preset.name end
 for _,set in ipairs(B.PlaceCatalogSets or {}) do curated[#curated+1]=set.name end
 put("place.preset",nameTerms(curated))
 local spellText=nameTerms(spells)
 for _,id in ipairs({"buffs.list","groups.buff","requests.buffs","target.spells","groups.threshold","groups.smart"}) do put(id,spellText) end
 put("helpers.tracking",nameTerms(tracking))
 local camp={}
 for _,item in ipairs(B.CampingItems or {}) do if item.name then camp[#camp+1]=item.name end end
 if B.SleepingBag and B.SleepingBag.name then camp[#camp+1]=B.SleepingBag.name end
 local campText=nameTerms(camp).." campfire kit cooking fire"
 put("camp.tray",campText); put("camp.enable",campText); put("camp.benefit",campText)
 put("helpers.healthstone","create conjure make stone"); put("helpers.soulstone","create conjure make stone")
 return terms
end
local function dataTermsFor(id)
 if not dataTermsCache then dataTermsCache=buildDataTerms() end
 return dataTermsCache[id] or ""
end
function B:FindSettings(query)
 if not self.settingsIndex then
  self.settingsIndex={}
  for _,e in ipairs(registry) do
   local prefix=e.id:match("^([^.]+)")
   local section=prefix=="thanks" and "Solo thanks" or prefix=="requests" and "Buff requests"
     or e.id=="cons.scrolls" and "Utility" or (e.tab==9 and "Conveniences")
   local path=L(pages[e.tab])..(e.view and " > "..L(views[e.view] or e.view) or section and " > "..L(section) or "")
   local anchor=resolve(e.anchor); local help=anchor and anchor.searchTitle
   local groupedTerms=""
   for title,ids in pairs(helpGroups) do for _,id in ipairs(ids) do if id==e.id then groupedTerms=groupedTerms.." "..title.." "..L(title); break end end end
   local classTerms=""
   if e.id=="groups.paladin" or e.id=="groups.exceptions" or e.id=="target.blessings" then
    for _,token in ipairs({"WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID"}) do classTerms=classTerms.." "..token.." "..((LOCALIZED_CLASS_NAMES_MALE or {})[token] or token) end
   end
   self.settingsIndex[#self.settingsIndex+1]={entry=e,path=path,exact=normalized(e.title),localized=normalized(L(e.title)),label=normalized(e.title.." "..L(e.title).." "..(type(help)=="string" and help or "")),terms=normalized(e.terms.." "..((self.SearchIntentTerms or {})[e.id] or "").." "..classTerms.." "..groupedTerms.." "..dataTermsFor(e.id)),words=normalized((domain[e.tab] or "").." "..pages[e.tab].." "..path.." "..(e.view and L(views[e.view]) or ""))}
  end
 end
 local needle=normalized(query):match("^[ \t\r\n]*(.-)[ \t\r\n]*$")
 if #needle<2 then return {} end
 local tokens,strictOnly=queryTokens(needle)
 -- Plain spaces only: %s can match a byte inside a Korean letter and break the exact title.
 local exactNeedle=(" "..needle.." "):gsub("%f[^ ]%d+%f[ ]",""):gsub(" +"," "):match("^ *(.-) *$")
 local results={}
 for order,row in ipairs(self.settingsIndex) do
  if applicable(row.entry) then
   local score,ok=0,true
   local exact=row.exact==exactNeedle or row.localized==exactNeedle
   for _,token in ipairs(exact and {} or tokens) do
    local label=hit(row.label,token)
    local terms=hit(row.terms,token)
    local context=hit(row.words,token)
    if not label and not terms and not context then ok=false; break end
    score=score+(label and 12 or 0)+(terms and 6 or 0)+(context and 3 or 0)
   end
   if ok then
    if exact then score=score+10000 end
    if row.entry.id:match("^page%.") then score=score-2 end
    results[#results+1]={entry=row.entry,path=row.path,score=score,order=order}
   end
  end
 end
 table.sort(results,function(x,y) if x.score~=y.score then return x.score>y.score end; return x.order<y.order end)
 while #results>8 do table.remove(results) end
 if #results>0 or strictOnly then return results end
 -- Never drop negation in related-result fallback.
 for _,token in ipairs(tokens) do if token=="never" or token=="not" then return results end end
 -- Conservative fallback: only when the strict search found nothing. Needs at least two distinct
 -- query words and most of them present in one destination; it is bounded and always labelled.
 local distinct,seen={},{}
 for _,token in ipairs(tokens) do if not seen[token] and #token>=3 then seen[token]=true; distinct[#distinct+1]=token end end
 if #distinct<2 or #distinct>6 then return results end
 local need=math.max(2,math.ceil(#distinct*.6))
 for order,row in ipairs(self.settingsIndex) do
  if applicable(row.entry) and not row.entry.id:match("^page%.") then
   local matched,strong=0,false
   for _,token in ipairs(distinct) do
    local inLabel=hit(row.label,token)
    if inLabel or hit(row.terms,token) then matched=matched+1; if inLabel or #token>=5 then strong=true end end
   end
   if matched>=need and strong then results[#results+1]={entry=row.entry,path=row.path,score=matched,order=order,related=true} end
  end
 end
 table.sort(results,function(x,y) if x.score~=y.score then return x.score>y.score end; return x.order<y.order end)
 while #results>3 do table.remove(results) end
 return results
end
local function hideHighlight()
 local f=B.options
 if f and f.settingsHighlight then f.settingsHighlight:Hide(); f.settingsHighlight:SetParent(f) end
end
function B:ClearSettingsBack()
 local f=self.options; if not f then return end
 f.settingsBack=nil
 if f.settingsBackButton then f.settingsBackButton:Hide() end
 if f.settingsNoticePanel then f.settingsNoticePanel:Hide() end
end
-- Any in-page link to another page goes through here so the Back button appears, like a search result.
function B:LinkNavigate(go)
 local f=self.options
 if not f or not f.settingsBackButton or not f.settingsNotice then go(); return end
 local state={tab=f.activeTab,appearance=f.appearanceView,cleanse=self.cleanseView,helpers=self.buffsHelpersView}
 f.finderNavigating=true
 local ok,err=pcall(go)
 f.finderNavigating=nil
 if not ok then error(err,0) end
 if f.activeTab==state.tab and f.appearanceView==state.appearance and self.cleanseView==state.cleanse and self.buffsHelpersView==state.helpers then return end
 state.fromLink=true
 f.settingsBack=state; f.settingsNotice:SetText(""); if f.settingsNoticePanel then f.settingsNoticePanel:Hide() end; f.settingsBackButton:Show()
end
function B:ClearSettingsHighlight() hideHighlight() end
-- Called when building search fails: hide whatever was built and keep every page working.
function B:DisableSettingsFinder(err)
 self.settingsFinderFailed=true
 local f=self.options
 if f then
  for _,key in ipairs({"settingsSearch","settingsSearchHint","settingsResults","settingsBackButton","settingsNoticePanel"}) do
   local part=f[key]; if part and part.Hide then part:Hide() end
  end
  f.settingsSearch=nil
 end
 if not self.settingsFinderReported then
  self.settingsFinderReported=true
  self.Print(self:Text("Settings search is unavailable (please report): %s",tostring(err)))
 end
end
function B:CloseSettingsFinder(clear)
 local f=self.options; if not f or not f.settingsSearch or not f.settingsResults then return end
 f.settingsSearch:ClearFocus(); f.settingsResults:Hide()
 if f.activeSelector==f.settingsResults then f.activeSelector=nil end
 if clear then f.settingsSearch:SetText("") end
end
function B:OpenSettingsDestination(id)
 if A.Combat() or not self.options or not self.options:IsShown() then return false end
 local e
 for _,v in ipairs(registry) do if v.id==id then e=v; break end end
 -- Without search parts (build failed), shortcuts still open the right page.
 if self.settingsFinderFailed or not self.options.settingsNotice then
  if e and applicable(e) then self.options.selectTab(e.tab); return true end
  return false
 end
 if not e or not applicable(e) then return false end
 local f=self.options
 -- Preserve only view state for Back, never a settings/profile/setup snapshot to overwrite later.
 f.settingsBack={tab=f.activeTab,appearance=f.appearanceView,cleanse=self.cleanseView,helpers=self.buffsHelpersView}
 self:CloseSettingsFinder(false); hideHighlight()
 if e.tab==1 then self.buffsHelpersView=e.view=="helpers" or self:MyBuffsCompact(); self:UpdateContextControls() end
 if e.tab==4 and e.id~="nearby.guide" and self.db.nearbyGuideOpen then self.db.nearbyGuideOpen=false; if self.UpdateClassAwarePages then self:UpdateClassAwarePages() end end
 f.finderNavigating=true
 local ok,err=pcall(function()
  f.selectTab(e.tab)
  if e.tab==8 and e.view then self:SetAppearanceView(e.view) end
  if e.tab==14 and e.view then self:SetCleanseView(e.view) end
  if e.id=="cleanse.selficon" or e.id=="cleanse.preview" then self:SetCombatSection("self")
  elseif type(e.anchor)=="string" and e.anchor:find("^combatGridUI%.") and e.id~="cleanse.group" then self:SetCombatSection("grid") end
 end)
 f.finderNavigating=nil
 if not ok then self:ClearSettingsBack(); error(err,0) end
 local anchor=visibleAnchor(e)
 if anchor then
  local glow=f.settingsHighlight
  if not glow then
   glow=CreateFrame("Frame",nil,f,"BackdropTemplate"); glow:EnableMouse(false)
   glow:SetBackdrop({edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=2}); f.settingsHighlight=glow
  end
  local parent=anchor.GetFrameLevel and anchor or anchor:GetParent()
  glow:SetParent(parent); glow:ClearAllPoints(); glow:SetPoint("TOPLEFT",anchor,"TOPLEFT",-3,3); glow:SetPoint("BOTTOMRIGHT",anchor,"BOTTOMRIGHT",3,-3)
  glow:SetFrameLevel(parent:GetFrameLevel()+10); glow:SetBackdropBorderColor(unpack(T.accent)); glow:Show()
  f.settingsHighlightToken=(f.settingsHighlightToken or 0)+1; local token=f.settingsHighlightToken
  if C_Timer and C_Timer.After then C_Timer.After(2,function() if B.options==f and f.settingsHighlightToken==token then hideHighlight() end end) end
 end
 f.settingsNotice:SetText(resultNote(e)); f.settingsBackButton:Show()
 local control=resolve(e.anchor)
 local meaningful=e.note~=nil or (control and control.IsEnabled and not control:IsEnabled())
 local panel=f.settingsNoticePanel; panel:Hide()
 if meaningful and anchor then
  self:PlaceSettingsNotice(anchor)
 end
 f.settingsNoticeToken=(f.settingsNoticeToken or 0)+1; local noticeToken=f.settingsNoticeToken
 if panel:IsShown() and C_Timer and C_Timer.After then C_Timer.After(5,function() if B.options==f and f.settingsNoticeToken==noticeToken then f.settingsNoticePanel:Hide() end end) end
 return true
end
local function screenVertical(frame)
 local top,bottom=frame:GetTop(),frame:GetBottom()
 local scale=frame:GetEffectiveScale()
 if type(top)~="number" or type(bottom)~="number" then return nil end
 scale=type(scale)=="number" and scale or 1
 return top*scale,bottom*scale,scale
end
function B:PlaceSettingsNotice(anchor)
 local f=self.options; local panel=f.settingsNoticePanel
 local top,bottom=screenVertical(anchor)
 local ft,fb=screenVertical(f)
 if not top or not ft then panel:Hide(); return false end
 local lower=(top+bottom)/2<fb+(ft-fb)*.42
 panel:ClearAllPoints()
 panel:SetPoint(lower and "TOPLEFT" or "BOTTOMLEFT",f,lower and "TOPLEFT" or "BOTTOMLEFT",202,lower and -232 or 42)
 local pt,pb=screenVertical(panel)
 if not pt or (bottom<pt and top>pb) then panel:Hide(); return false end
 panel:Show(); return true
end
function B:BuildSettingsFinder()
 local f=self.options; local ui=self.refinedUI
 if f.settingsSearch then return end
 local box=CreateFrame("EditBox",nil,f,"InputBoxTemplate"); f.settingsSearch=box
 box:SetSize(154,24); box:SetPoint("TOPLEFT",22,-100); box:SetAutoFocus(false); box:SetMaxLetters(100); box:SetTextInsets(7,7,0,0); T.EditFocus(box)
 local hint=ui.label(box,"Search...",8,-6,"GameFontHighlightSmall",140); f.settingsSearchHint=hint
 -- The idle box needs to read as a field: a lighter outline and a hint that is not as dim as the sidebar labels.
 hint:SetTextColor(.74,.77,.82,1)
 local function outline() if box.SetBackdropBorderColor then box:SetBackdropBorderColor(1,1,1,.3) end end
 outline(); box:HookScript("OnEditFocusLost",outline); box:HookScript("OnShow",outline)
 local popup=CreateFrame("Frame",nil,f,"BackdropTemplate"); f.settingsResults=popup
 popup:SetPoint("TOPLEFT",202,-96); popup:SetSize(706,460); popup:SetFrameLevel(f:GetFrameLevel()+50); popup:EnableMouse(true)
 popup:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1}); T.Surface(popup,"menu")
 local title=ui.label(popup,"Find a setting",16,-14,T.fonts.Section,550); T.SectionTitle(title)
 ui.button(popup,"Close",612,-8,78,function() B:CloseSettingsFinder(false) end)
 local help=ui.label(popup,"Type a setting or task. Results open settings without changing them.",16,-42,"GameFontDisableSmall",670)
 popup.rows={}
 for i=1,8 do
  local row=ui.button(popup,"",12,-68-(i-1)*60,682,function() end); row:SetHeight(58)
  -- The client creates no FontString for a Button given empty text; never assume one exists.
  local rowText=row:GetFontString(); if rowText then rowText:Hide() end
  row.title=ui.label(row,"",10,-5,"GameFontHighlightSmall",656); row.title:SetWordWrap(false)
  row.path=ui.label(row,"",10,-23,"GameFontDisableSmall",656); row.path:SetWordWrap(false)
  row.note=ui.label(row,"",10,-39,"GameFontDisableSmall",656); row.note:SetWordWrap(false)
  row:SetScript("OnClick",function() if row.result then B:OpenSettingsDestination(row.result.entry.id) end end)
  row:HookScript("OnEnter",function() if row.result then T.Tooltip(row,L(row.result.entry.title),resultNote(row.result.entry)) end end)
  row:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  popup.rows[i]=row
 end
 popup.empty=ui.label(popup,"No matching setting. Try food, sound or resting.",18,-76,"GameFontDisableSmall",658)
 popup:SetScript("OnShow",function() popup:RegisterEvent("GLOBAL_MOUSE_DOWN") end)
 popup:SetScript("OnHide",function() popup:UnregisterEvent("GLOBAL_MOUSE_DOWN") end)
 popup:SetScript("OnEvent",function() if not popup:IsMouseOver() and not box:IsMouseOver() then B:CloseSettingsFinder(false) end end)
 popup:Hide()
 local back
 back=ui.button(f,"Back",20,-742,156,function()
  if A.Combat() or not f.settingsBack then return end
  local state=f.settingsBack; B:CloseSettingsFinder(true); hideHighlight()
  B.buffsHelpersView=state.helpers; B:UpdateContextControls(); f.selectTab(state.tab)
  if state.appearance then B:SetAppearanceView(state.appearance) end
  if state.cleanse then B:SetCleanseView(state.cleanse) end
  f.settingsNotice:SetText(""); f.settingsBack=nil; back:Hide()
 end); f.settingsBackButton=back; back:SetHeight(28); back:ClearAllPoints(); back:SetPoint("BOTTOMLEFT",f,"BOTTOMLEFT",16,82); back:SetWidth(164); T.Variant(back,"primary")
 -- Back sits in the empty spot at the bottom of the sidebar.
 -- A soft accent halo so the way back is easy to notice.
 local halo=CreateFrame("Frame",nil,back,"BackdropTemplate"); halo:SetPoint("TOPLEFT",-3,3); halo:SetPoint("BOTTOMRIGHT",3,-3); halo:SetFrameLevel(math.max(0,back:GetFrameLevel()-1)); halo:EnableMouse(false)
 halo:SetBackdrop({edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=3}); do local c=T.accent; halo:SetBackdropBorderColor(c[1],c[2],c[3],.35) end; T.Track(halo,"accentBorder"); back.halo=halo
 back:Hide()
 -- Bounded, click-through context note; the live gameplay footer remains untouched.
 local notice=CreateFrame("Frame",nil,f,"BackdropTemplate"); f.settingsNoticePanel=notice
 notice:SetPoint("BOTTOMLEFT",202,42); notice:SetSize(706,58); notice:SetFrameLevel(f:GetFrameLevel()+40); notice:EnableMouse(false)
 notice:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1}); T.Surface(notice,"menu")
 f.settingsNotice=ui.label(notice,"",14,-10,"GameFontHighlightSmall",678); notice:Hide()
 back:SetScript("OnEnter",function()
  if f.settingsBack and f.settingsBack.fromLink then T.Tooltip(back,L("Back"),L("Return to the page you came from."))
  else T.Tooltip(back,L("Search result"),f.settingsNotice:GetText()) end
 end)
 back:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
 local function render()
  hint:SetShown((box:GetText() or "")=="" and not box:HasFocus())
  if not box:HasFocus() or A.Combat() then popup:Hide(); return end
  local results=B:FindSettings(box:GetText()); popup.matches=results; popup.selected=1
  for i,row in ipairs(popup.rows) do
   row.result=results[i]; row:SetShown(results[i]~=nil)
   if results[i] then row.title:SetText(L(results[i].entry.title)); local value=B:SettingsResultValue(results[i].entry); row.path:SetText((results[i].related and L("Related settings").." · " or "")..results[i].path..(value and " · "..value or "")); row.note:SetText(resultNote(results[i].entry)); T.Navigation(row,i==1) end
  end
  popup.empty:SetText(#normalized(box:GetText())<2 and L("Type a setting or task. Results open settings without changing them.") or L("No matching setting. Try food, sound or resting."))
  popup.empty:SetShown(#results==0); popup:SetHeight(78+math.max(1,#results)*60)
  if f.activeSelector and f.activeSelector~=popup then f.activeSelector:Hide() end
  f.activeSelector=popup; popup:Show()
 end
 f.renderSettingsResults=render
 box:SetScript("OnTextChanged",render); box:SetScript("OnEditFocusGained",render)
 box:SetScript("OnEditFocusLost",function() hint:SetShown((box:GetText() or "")=="") end)
 box:SetScript("OnEscapePressed",function() B:CloseSettingsFinder(true) end)
 box:SetScript("OnEnterPressed",function() local item=popup.matches and popup.matches[popup.selected or 1]; if item then B:OpenSettingsDestination(item.entry.id) end end)
 local function move(delta)
  local count=popup.matches and #popup.matches or 0; if count==0 then return end
  popup.selected=((popup.selected or 1)-1+delta)%count+1
  for i,row in ipairs(popup.rows) do T.Navigation(row,i==popup.selected) end
 end
 box:SetScript("OnArrowPressed",function(_,key) if key=="UP" then move(-1) elseif key=="DOWN" then move(1) end end)
 box:SetScript("OnTabPressed",function() move(IsShiftKeyDown and IsShiftKeyDown() and -1 or 1) end)
 -- Reuse the options menu lifecycle; no global keyboard hook or perpetual update handler.
 local onHide=f:GetScript("OnHide")
 f:SetScript("OnHide",function(...) if onHide then onHide(...) end; B:CloseSettingsFinder(true); hideHighlight(); B:ClearSettingsBack() end)
end


-- Help coverage is explicit: an actual anchor/subtree, a documented group, or an exclusion.
helpGroups={
 ["When"]={"place.preset"},["Also remind me to use it"]={"place.add"},["Copy"]={"place.add"},["Except"]={"place.preset"},["Group"]={"place.preset"},["Slot"]={"place.preset"},["Wait"]={"place.preset"},["Keep these weapons"]={"place.preset"},["How"]={"place.preset"},["Afterward"]={"place.preset"},["Move down"]={"place.preset"},["Add my location"]={"place.preset"},["Move up"]={"place.preset"},
 ["Blessing priority order"]={"groups.paladin","target.blessings"},
 ["Custom blessing priorities"]={"groups.paladin","target.blessings"},
 ["Buff priority"]={"buffs.list","target.spells"},
 ["Move earlier"]={"buffs.list","groups.paladin","target.blessings","target.spells"},
 ["Move later"]={"buffs.list","groups.paladin","target.blessings","target.spells"},
 ["Add entries"]={"black.copy"},
 ["Add guild"]={"black.add"},
 ["Add player"]={"black.add"},
 ["Allow on friendly targets"]={"target.spells"},["Include in Nearby"]={"target.nearby"},
 ["Also on me"]={"groups.buff"},
 ["Always include me"]={"groups.self"},
 ["Buff recipient"]={"look.buff.text"},
 ["Buff requests"]={"requests.enable"},
 ["By class"]={"groups.buff"},
 ["Class helpers"]={"helpers.tracking"},
 ["Classes"]={"groups.buff"},
 ["Keybind"]={"cons.food","cons.flask","cons.elixir","cons.utility"}, ["Click"]={"cons.food","cons.flask","cons.elixir","cons.utility"},
 ["Desired stock"]={"sup.stock"},
 ["Effect color"]={"look.buff.effect","look.camp.effect","look.supply.effect"},
 ["Effect speed"]={"look.buff.effect","look.camp.effect","look.supply.effect"},
 ["Elixirs"]={"cons.elixir"},
 ["Flash once, then settle"]={"look.buff.effect"},
 ["Follow my minimap choice"]={"helpers.tracking"},
 ["Follow my role"]={"groups.self"},
 ["Group count"]={"look.buff.text"},
 ["Healers"]={"groups.buff"},
 ["Healers in this class"]={"groups.exceptions"},
 ["Hover choices"]={"helpers.quick"},
 ["Label color"]={"look.buff.text"},
 ["Maintain this consumable buff"]={"cons.food","cons.flask","cons.elixir","cons.utility"},
 ["Mark target role"]={"groups.role"},
 ["Override target refresh timing"]={"target.refresh"},
 ["Player exceptions"]={"groups.exceptions"},
 ["Ready-check supply summary"]={"sup.chat"},
 ["Remaining time"]={"look.buff.text"},
 ["Remember"]={"groups.exceptions"},
 ["Remind me to enable tracking"]={"helpers.tracking"},
 ["Reset thank-you message"]={"thanks.message"},
 ["Show reminder button"]={"look.buff.layout"},
 ["Skip me"]={"groups.self"},
 ["Soulstone target"]={"helpers.soulstone"},
 ["Everywhere"]={"sup.where"},
 ["Stop tracking"]={"sup.stock"},
 ["Tanks"]={"groups.buff"},
 ["Tanks in this class"]={"groups.exceptions"},
 ["Text outline"]={"look.buff.text"},
 ["Text size"]={"look.buff.text"},
 ["Urgency colour"]={"look.buff.effect"},
 ["Utility"]={"cons.utility"},
 ["Warn below"]={"sup.stock"},
}
helpExclusions={["Preview appearance"]="Non-casting visual preview lifecycle, reached through appearance settings.",["Close"]="Window lifecycle, not a configurable setting.",["Select all"]="Report text selection, reached through Diagnostics."}
function B:SettingsHelpCoverage()
 local anchors={}
 for _,e in ipairs(registry) do if e.anchor then local control=resolve(e.anchor); if control then anchors[control]=e.id end end end
 local known={}; for _,e in ipairs(registry) do known[e.id]=true end
 local missing={}; local count=0
 for control,title in pairs(self.optionHelpControls or {}) do
  count=count+1; local found=false; local node=control
  if control.searchCoverageId then found=known[control.searchCoverageId]==true end
  if type(control.searchCoverageExclusion)=="string" and control.searchCoverageExclusion~="" then found=true end
  for _=1,40 do
   if not node then break end
   if anchors[node] then found=true; break end
   node=node.GetParent and node:GetParent() or nil
  end
  if not found then
   for key,ids in pairs(helpGroups) do
    if title==key or title==L(key) then
     found=true
     for _,id in ipairs(ids) do local exists=false; for _,e in ipairs(registry) do if e.id==id then exists=true; break end end; if not exists then found=false end end
     break
    end
   end
  end
  if not found then for key,reason in pairs(helpExclusions) do if (title==key or title==L(key)) and reason~="" then found=true;break end end end
  if not found then missing[#missing+1]=title end
 end
 table.sort(missing); return missing,count
end

function B:OpenSettingsSearch(query)
 if A.Combat() then return false end
 self:Options()
 local f=self.options; if not f or not f:IsShown() then return false end
 if self.settingsFinderFailed or not f.settingsSearch or not f.renderSettingsResults then self.Print(self:Text("Settings search is unavailable. The settings window still works.")); return false end
 f.settingsSearch:SetText(type(query)=="string" and query:sub(1,100) or "")
 f.settingsSearch:SetFocus(); f.renderSettingsResults(); return true
end
