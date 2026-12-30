-- This Source Code Form is subject to the terms of the Mozilla Public
-- License, v. 2.0. See LICENSE-MPL-2.0.txt.
local _,B=...

-- Ready-made situational rules. Every one is offered whether or not you own the item yet.
-- Effects checked against the Forever 1.60.1.71619 item and spell tables. Names are English fallbacks.
local RINGS,TRINKETS={11,12},{13,14}
local DAWN={"zone:28","zone:139","map:329","map:289"}
local HYJAL={"zone:616","map:2981","map:3052"}
local TRAVEL,ON_USE="Riding, swimming and travel","Gear you use"
local ENEMY,TIME,SETS="Gear against creatures","Day and night","Gear sets"
B.PlacePresets={
  {key="argent",name="Argent Dawn trinket",items={19812,13209,12846},places=DAWN,slots=TRINKETS,icon=133440},
  -- Riding and swimming.
  {key="carrot",name="Carrot on a Stick",items={11122},places={"all"},state="riding",slots=TRINKETS,icon=134010},
  {name="The Desert Rose",items={274648},places={"biome:desert"},state="riding",slots=TRINKETS},
  {name="Wintersaber Hide Lined Gloves",items={284266},places={"zone:618"},state="riding",slots={10}},
  {name="Outrider's Gloves",items={287010},places={"all"},state="riding",slots={10}},
  {name="Xorothian Footwraps",items={282631},places={"all"},state="riding",slots={8}},
  {key="swimbelt",name="Azure Silk Belt",items={7052},places={"all"},state="swimming",slots={6},icon=132492},
  {name="Cloak of Hermitic Bliss",items={273084},places={"all"},state="swimming",slots={15}},
  {name="Deepdive Helmet",items={10506},places={"all"},state="swimming",slots={1},icon=133149},
  {name="Band of Icy Depths",items={21526},places={"all"},state="swimming",slots=RINGS,icon=133345},
  -- Faster movement in named places.
  {name="Silverlaine's Family Seal",items={6321},places={"zone:85","zone:130","map:33"},slots=RINGS},
  {name="Agamaggan's Clutch",items={6693},places={"zone:17","zone:400","map:47","map:129"},slots=RINGS},
  {name="Nightskulker Ring",items={273820},places={"zone:10"},slots=RINGS},
  {name="Swamp Roamer's Band",items={285089},places={"zone:15","zone:8"},slots=RINGS},
  {name="Rusthowl's Worn Collar",items={281598},places={"zone:616"},slots={2}},
  -- Trinkets with a biome bonus. Trinkets that must be used for theirs are left for you to add.
  {name="Briarwood Reed",items={12930},places={"biome:marsh"},slots=TRINKETS},
  {name="Wastewanderer Rations",items={277950},places={"biome:wasteland"},slots=TRINKETS},
  {name="Uther's Strength",items={11302},places={"biome:wasteland","biome:haunted"},slots=TRINKETS},
  {name="Darkmoon Card: Heroism",items={19287},places={"biome:city"},slots=TRINKETS},
  {name="Royal Seal of Eldre'Thalas",items={18470},places={"biome:forest"},slots=TRINKETS},
  {name="Royal Seal of Eldre'Thalas",items={18469},places={"biome:cavern"},slots=TRINKETS},
  {name="Royal Seal of Eldre'Thalas",items={18472},places={"biome:haunted"},slots=TRINKETS},
  -- Weapon choices default to a visual nudge; existing hand conflict and restoration guards still apply.
  {name="Hydrocane",items={9452},places={"all"},state="underwater",slots={16},how="remind",hint="Longer underwater breath"},
  {name="Spry Boots",items={18411},places={"all"},state="swimming",slots={8},hint="Swim speed"},
  {name="Hyjal Postal Clasp",items={260308},places={"all"},state="swimming",slots=TRINKETS,hint="Swim speed"},
  {name="Gill's Gills",items={286646},places={"all"},state="underwater",slots=TRINKETS,hint="Longer underwater breath"},
  {name="Deep Flora Bindings",items={286998},places={"all"},state="underwater",slots={9},hint="Longer underwater breath"},
  {name="Stillwater Striders",items={278930},places={"all"},state="swimming",slots={8},hint="Extra critical strike chance in water"},
  {name="Hook of the Master Angler",items={19979},places={"all"},state="swimming",slots=TRINKETS,use=true,group=ON_USE,hint="Use while swimming for speed and breathing"},
  {name="Luffa",items={19141},places={"all"},state="swimming",slots=TRINKETS,use=true,how="remind",group=ON_USE,hint="Extra cleansing in water"},
  {name="Surfer Shoes",items={276274},places={},slots={8},use=true,group=ON_USE,hint="Use for water walking"},
  {name="Deep-Sea Waders",items={259890},places={},slots={8},use=true,group=ON_USE,hint="Use for water walking"},
  {name="Staff of Westfall",items={2042},places={"zone:12","zone:40","zone:44","map:36"},slots={16},how="remind",group=TRAVEL,hint="Movement speed"},
  {name="Forsaken Greataxe",items={251533},places={"zone:130","zone:267"},slots={16},how="remind",group=TRAVEL,hint="Movement speed"},
  {name="Gnarled Necromancer's Staff",items={251534},places={"zone:130","zone:267"},slots={16},how="remind",group=TRAVEL,hint="Movement speed"},
  {name="Predaceous Band",items={287043},places={"biome:forest"},slots=RINGS,hint="Movement speed",enemies={1}},
  {name="Grovewalker Treads",items={278211},places={"biome:forest"},slots={8},hint="Movement speed"},
  {name="Foreststalker Treads",items={278480},places={"biome:forest"},slots={8},class={ROGUE=true,DRUID=true},how="remind",hint="Stronger stealth"},
  {name="Froststride Sabatons",items={278316},places={"biome:snowy"},slots={8},class={WARRIOR=true,PALADIN=true},hint="Movement speed"},
  {name="Golden Banana",items={270226},places={"biome:forest"},slots=TRINKETS,use=true,group=ON_USE,hint="Stronger and longer attribute boost"},
  {name="Mirage Mirror",items={277844},places={"biome:desert"},slots=TRINKETS,use=true,group=ON_USE,hint="Extra speed and invisibility out of combat"},
  {name="Frozen Heart of the Mountain",items={249469},places={"biome:snowy"},slots=TRINKETS,use=true,group=ON_USE,hint="Stronger Frost and Shadow spell damage boost"},
  {name="Molten Heart of the Mountain",items={249470},places={},slots=TRINKETS,use=true,group=ON_USE,hint="Stronger attack power boost in volcanic areas"},
  {name="Toy Soldier",items={274386},places={"biome:city"},slots=TRINKETS,use=true,group=ON_USE,hint="Stronger dodge boost"},
  {name="Everlook Delivery Bot",items={274760},places={"biome:snowy"},slots=TRINKETS,use=true,how="remind",group=ON_USE,hint="Fewer attacks needed in snowy areas"},
  {name="Gharalis' Nightmare",items={278504},places={},slots={2},group=ENEMY,how="remind",enemies={6},hint="Bonus against Undead"},
  {name="Bands of the Abyss",items={278435},places={},slots={9},group=ENEMY,how="remind",enemies={6},hint="Bonus against Undead"},
  {name="Footwraps of the Fallen Watch",items={278254},places={},slots={8},group=ENEMY,how="remind",enemies={6},hint="Bonus against Undead"},
  {name="Abysswalker Greathammer",items={280206},places={},slots={16},group=ENEMY,how="remind",enemies={3,6},hint="Bonus against Demons and Undead"},
  {name="Godhunter Grips",items={278390},places={},slots={10},group=ENEMY,how="remind",enemies={1},hint="Bonus against Beasts"},
  {name="The Tangleclaw",items={278668},places={},slots={16},group=ENEMY,how="remind",enemies={1},hint="Bonus against Beasts"},
  -- Checked one by one against Forever item tooltips, because the public tables leave out most of these effects.
  {name="Mark of the Champion",items={23206},places={},slots=TRINKETS,group=ENEMY,how="remind",enemies={3,6},hint="Attack Power against Demons and Undead"},
  {name="Mark of the Champion",items={23207},places={},slots=TRINKETS,group=ENEMY,how="remind",enemies={3,6},hint="Spell damage against Demons and Undead"},
  {name="Gauntlets of Undead Slaying",items={23078},places={},slots={10},group=ENEMY,how="remind",enemies={6},class={WARRIOR=true,PALADIN=true},hint="Bonus against Undead"},
  {name="Handguards of Undead Slaying",items={23082},places={},slots={10},group=ENEMY,how="remind",enemies={6},class={HUNTER=true,SHAMAN=true},hint="Bonus against Undead"},
  {name="Handwraps of Undead Slaying",items={23081},places={},slots={10},group=ENEMY,how="remind",enemies={6},class={ROGUE=true,DRUID=true},hint="Bonus against Undead"},
  {name="Gloves of Undead Cleansing",items={23084},places={},slots={10},group=ENEMY,how="remind",enemies={6},class={PRIEST=true,MAGE=true,WARLOCK=true,DRUID=true,SHAMAN=true,PALADIN=true},hint="Bonus against Undead"},
  {name="Tenets of the Silver Hand",items={249397},places={},slots={18},group=ENEMY,how="remind",enemies={6},class={PALADIN=true},hint="Bonus against Undead"},
  {name="Argent Avenger",items={13246},places={},slots={16},group=ENEMY,how="remind",enemies={6},hint="Bonus against Undead"},
  {name="Argent Defender",items={13243},places={},slots={17},group=ENEMY,how="remind",enemies={6},class={WARRIOR=true,PALADIN=true,SHAMAN=true},hint="Bonus against Undead"},
  {name="Fiendish Machete",items={18310},places={},slots={16},group=ENEMY,how="remind",enemies={4},hint="Bonus against Elementals"},
  {name="Pip's Skinner",items={12709},places={},slots={16},group=ENEMY,how="remind",enemies={1},hint="Bonus against Beasts"},
  {name="Beastsmasher",items={11906},places={},slots={16},group=ENEMY,how="remind",enemies={1},hint="Bonus against Beasts"},
  {name="Beastslayer",items={11907},places={},slots={16},group=ENEMY,how="remind",enemies={1},hint="Bonus against Beasts"},
  {name="Beaststalker Blade",items={15782},places={},slots={16},group=ENEMY,how="remind",enemies={1},hint="Bonus against Beasts"},
  {name="Beasthunter Dagger",items={15783},places={},slots={16},group=ENEMY,how="remind",enemies={1},hint="Bonus against Beasts"},
  {name="Lichbane",items={275347},places={},slots=TRINKETS,group=ENEMY,use=true,how="remind",enemies={6},hint="Use to stun an Undead target"},
  {name="Thaelemaches' Talisman",items={276337},places={},slots=TRINKETS,group=ENEMY,use=true,how="remind",enemies={3},hint="Use to frighten nearby Demons"},
  {name="Infernal Lasso",items={219345},places={},slots=TRINKETS,group=ENEMY,use=true,how="remind",enemies={1,3},hint="Use to root Demons and Beasts"},
  {name="Defender's Grip Stabilizer",items={272440},places={"biome:city"},slots=TRINKETS,group=ON_USE,use=true,how="remind",hint="Stronger block boost"},
  {name="Mysticbloom Seed",items={277910},places={"biome:forest"},slots=TRINKETS,group=ON_USE,use=true,how="remind",hint="Use for extra Stamina"},
  {name="Theka's Last Breath",items={274641},places={},slots=TRINKETS,group=ENEMY,use=true,how="remind",hint="Extra effect against Qiraji and silithid"},
  {name="Dawnbloom Bracers",items={278545},places={"all"},state="day",slots={9},group=TIME,class={PALADIN=true,WARRIOR=true},how="remind",hint="Stronger healing and spell damage during the day"},
  {name="Moongazer's Wand",items={284193},places={"all"},state="night",slots={18},group=TIME,class={MAGE=true,PRIEST=true,WARLOCK=true},how="remind",hint="Extra Intellect at night"},
}

-- A set bonus is shown as one catalog entry. Each piece still requires its own rule or manual swap.
B.PlaceCatalogSets={
  {name="Spirit of Eskhandar",group=SETS,items={18202,18203,18204,18205},minimum=3,state="night",hint="Stronger critical strike set bonus at night"},
}
for _,pair in ipairs({{19120,"Rune of the Guard Captain"},{270225,"Jewel of the Guard Captain"},{270275,"Cleansed Vilebranch Medallion"},{270276,"Cleansed Vilebranch Icon"},
  {21565,"Rune of Perfection",40},{21566,"Rune of Perfection",20},{21567,"Rune of Duty",40},{21568,"Rune of Duty",20},
  {271903,"Enriched Seal",48},{271905,"Enriched Seal",33},{271906,"Volunteer's Lucky Seal",48},{271904,"Volunteer's Lucky Seal",33},
  {272061,"Darkspear Voodoo Seal",48},{272059,"Darkspear Voodoo Seal",33},{272060,"Relentless Raider's Seal",48},{272062,"Relentless Raider's Seal",33}}) do
  B.PlacePresets[#B.PlacePresets+1]={name=pair[2],level=pair[3],items={pair[1]},places={"biome:forest"},slots=TRINKETS}
end
-- Buffs that do the same job. While one is up, the others are not offered.
B.PlaceEffects={holy={7245,17545},stone={4941,17540},magic={2380,11364},walk={546,11319},dawn={30088,30089,30090},fire={7233,17543},frost={7239,17544},shadow={7242,17548},nature={7254,17546},breath={7178,22807,5697,131}}
-- Things you use. "aura" is the buff that shows it is active; "weapon" goes on the main hand.
-- No places means the effect depends on the enemies you meet, so you choose where.
-- Protection potions start with the raids known for that kind of damage. Onyxia's Lair, Hyjal Summit and Barrow Deeps
-- come from Forever raid guides. Molten Core, Blackwing Lair, Ahn'Qiraj and Naxxramas follow Classic, as they aren't open yet.
local FIRE,FROST={"map:249","map:409","map:469"},{"map:3052","map:533"}
local NATURE,SHADOW,ARCANE={"map:2981","map:531"},{"map:2981","map:533"},{"map:3052"}
for _,use in ipairs({
  {274273,"Flask of Natural Accuracy",HYJAL},{274274,"Flask of Natural Aggression",HYJAL},{274275,"Flask of Natural Precision",HYJAL},{274276,"Flask of Natural Swiftness",HYJAL},
  {733,"Westfall Stew",{"zone:40"},aura=1248688,food=true},{267341,"Sweetpaw Jam",{"zone:616"},aura=1294007,food=true},
  {281234,"Potion of Winterspring Shrouding",{"zone:618"},aura=1310655},
  {23123,"Blessed Wizard Oil",DAWN,weapon=true,fits={subclasses=0,invTypes=6430720}},{23122,"Consecrated Sharpening Stone",DAWN,weapon=true,fits={subclasses=1097203,invTypes=0}},
  {6372,"Swim Speed Potion",{"all"},state="swimming",aura=7840},{5996,"Draught of Water Breathing",{"all"},state="swimming",aura=7178,same="breath"},
  {18294,"Draught of Greater Water Breathing",{"all"},state="swimming",aura=22807,same="breath"},
  {271871,"Gift of Galloping",state="riding",aura=1289654},
  {9224,"Potion of Demon Slaying",aura=11406,enemies={3},hint="Bonus against Demons"},{250954,"Potion of Elemental Purging",aura=1252558,enemies={4},hint="Bonus against Elementals"},
  {13180,"Stratholme Holy Water",{"map:329"},enemies={6},how="remind",group="Other potions",hint="Area damage against Undead"},
  {6048,"Shadow Protection Potion",SHADOW,aura=7242,same="shadow"},{6049,"Fire Protection Potion",FIRE,aura=7233,same="fire"},{6050,"Frost Protection Potion",FROST,aura=7239,same="frost"},
  {6051,"Holy Protection Potion",aura=7245,same="holy"},{13460,"Greater Holy Protection Potion",aura=17545,same="holy"},{6052,"Nature Protection Potion",NATURE,aura=7254,same="nature"},
  {13456,"Greater Frost Protection Potion",FROST,aura=17544,same="frost"},{13457,"Greater Fire Protection Potion",FIRE,aura=17543,same="fire"},{13458,"Greater Nature Protection Potion",NATURE,aura=17546,same="nature"},
  {13459,"Greater Shadow Protection Potion",SHADOW,aura=17548,same="shadow"},{13461,"Greater Arcane Protection Potion",ARCANE,aura=17549},
  {3384,"Minor Magic Resistance Potion",aura=2380,same="magic"},{9036,"Magic Resistance Potion",aura=11364,same="magic"},
  {4623,"Lesser Stoneshield Potion",aura=4941,same="stone",group="Other potions"},{13455,"Greater Stoneshield Potion",aura=17540,same="stone",group="Other potions"},
  {250955,"Potion of Beast Slaying",aura=1252559,group="Other potions",enemies={1},hint="Bonus against Beasts"},{250327,"Potion of Predatory Senses",aura=1250889,group="Other potions"},
  {8827,"Draught of Water Walking",aura=11319,same="walk",group="Riding, swimming and travel"},
  {10592,"Catseye Draught",aura=12608,group="Other potions"},{9233,"Draught of Detect Demon",aura=11407,group="Other potions"},{9154,"Draught of Detect Undead",aura=11389,group="Other potions"},
  {3828,"Draught of Detect Lesser Invisibility",aura=6512,group="Other potions"},{6662,"Elixir of Giant Growth",aura=8212,group="Other potions"},
  {23194,"Lesser Mark of the Dawn",aura=30088,same="dawn",group="Other"},{23195,"Mark of the Dawn",aura=30089,same="dawn",group="Other"},{23196,"Greater Mark of the Dawn",aura=30090,same="dawn",group="Other"},
}) do
  B.PlacePresets[#B.PlacePresets+1]={kind="use",fits=use.fits,group=use.group or use.food and "Food" or use.weapon and "Weapon buffs" or use.state and "Riding, swimming and travel" or use[2]:find("^Flask") and "Flasks" or use[2]:find("Slaying") and "Other potions" or use[2]:find("Purging") and "Other potions" or use[2]:find("Shrouding") and "Other potions" or "Protection potions",name=use[2],items={use[1]},places=use[3] or {},state=use.state,aura=use.aura,food=use.food,weapon=use.weapon,same=use.same,how=use.how,hint=use.hint,enemies=use.enemies}
end
-- Headings of the ready-made list, in this order.
B.PlaceGroups={"Class buffs","You have this",TRAVEL,"Gear for certain places",ON_USE,ENEMY,TIME,SETS,"Protection potions","Other potions","Flasks","Food",
  "Elixirs: attack","Elixirs: spells and healing","Elixirs: health and defense","Weapon buffs","Scrolls","Juju","Zanza","Blasted Lands","Alcohol","Familiar scrolls","Other"}
for _,preset in ipairs(B.PlacePresets) do
  preset.group=preset.group or preset.state and "Riding, swimming and travel" or "Gear for certain places"
  preset.key=preset.key or "item:"..preset.items[1]; preset.state=preset.state or "any"
end

-- Class buffs worth having only in some places. Your class's list is offered before you learn a spell.
-- buff names a My buffs entry: when that one is switched on, the situational rule stays quiet.
-- Ranks, levels and lengths checked against the Forever 1.60.1.71619 spell tables.
B.PlaceSpells={
  {key="fear-ward",buff="fear-ward",places={"map:249","map:2981"}},
  {key="shadow-protection",buff="sp",places={"map:329","map:289"}},
  {key="levitate",class="PRIEST",name="Levitate",ranks={1706},icon=135928},
  {key="fire-ward",class="MAGE",name="Fire Ward",ranks={10225,10223,8458,8457,543},icon=135806,brief=30},
  {key="frost-ward",class="MAGE",name="Frost Ward",ranks={28609,10177,8462,8461,6143},icon=135850,brief=30},
  {key="ice-barrier",class="MAGE",name="Ice Barrier",ranks={13033,13032,13031,11426},icon=135988,brief=60},
  {key="mana-shield",class="MAGE",name="Mana Shield",ranks={10193,10192,10191,8495,8494,1463},icon=136153,brief=60},
  {key="slow-fall",class="MAGE",name="Slow Fall",ranks={130},icon=135992,brief=30},
  {key="dampen-magic",buff="dampen"},
  {key="amplify-magic",buff="amplify"},
  {key="shadow-ward",class="WARLOCK",name="Shadow Ward",ranks={28610,11740,11739,6229},icon=136121,brief=30},
  {key="unending-breath",buff="unending-breath",same="breath",places={"all"},state="swimming"},
  {key="detect-invisibility",buff="detect-invis"},
  {key="water-breathing",buff="water-breathing",same="breath",places={"all"},state="swimming"},
  {key="water-walking",buff="water-walking"},
}
for _,entry in ipairs(B.PlaceSpells) do entry.kind="self"; entry.places=entry.places or {}; entry.state=entry.state or "any" end
