-- This Source Code Form is subject to the terms of the Mozilla Public
-- License, v. 2.0. See LICENSE-MPL-2.0.txt.
-- Originally curated from 1.60.1.70009; item-to-use mappings reviewed against 1.60.1.71091 client tables.
-- Food mappings additionally rechecked against 1.60.1.71139 and current Forever tooltips.
-- Runtime metadata must still match before a secure action is offered.
local _,B=...

-- Curated Forever maintenance consumables. This is intentionally small and
-- whitelist-only: unknown consumables never become secure actions.
B.ForeverDataBuild = "1.60.1.71091"
B.CampBenefitsSpellID = 1229741
-- Exact hidden auras used by Forever's Camp Benefits tooltip. These are
-- recognition-only; similar stats do not suppress class-buff reminders.
B.CampAdditions = {
  {key="tent",name="Camp Tent",auraID=1229451},
  {key="mana-well",name="Mana Well",auraID=1230587},
  {key="sharpening-wheel",name="Sharpening Wheel",auraID=1230172},
  {key="enchanted-lute",name="Enchanted Lute",auraID=1230653},
  {key="first-aid",name="First Aid Kit",auraID=1230124},
  {key="fish-bowl",name="Fish Bowl",auraID=1230098},
  {key="incense",name="Incense Candle",auraID=1229513},
  {key="lodestone",name="Lodestone",auraID=1230164},
  {key="chair",name="Camp Chair",auraID=1229519},
  {key="banner",name="Faction Banner",auraID=1229718},
}
B.ConsumableFamilies = {
  {
    key="food", name="Food", defaultOn=false, defaultSeconds=60, pendingSeconds=14,
    -- Any recognized Well Fed effect satisfies the family. This conservative
    -- rule avoids replacing another food buff just because it is not our chosen food.
    auraNames={"Well Fed"}, localizedAuraSpellIDs={19705,24799,1248421,1248422}, includeItemSpell=false,
    items={
      {id=250071,useSpell=1248401,auraIDs={1248422},name="Steaming Stag Steak",note="20 Strength / 15 min"},
      {id=250067,useSpell=1248400,auraIDs={1248421},name="Bat Hachee",note="20 Intellect / 15 min"},
    },
  },
  {
    key="flask", name="Flask", defaultOn=false, defaultSeconds=300, pendingSeconds=2,
    -- All nine current Forever flask names satisfy this family, including
    -- Petrification (recognized but not offered as a maintenance choice).
    auraSpellIDs={17626,17627,17628,17629,17624,1293740,1293741,1293742,1293743},
    auraNames={"Flask of Distilled Wisdom","Flask of Natural Accuracy","Flask of Natural Aggression",
      "Flask of Natural Precision","Flask of Natural Swiftness","Flask of Supreme Power",
      "Flask of Petrification","Flask of the Titans","Flask of Chromatic Resistance"},
    items={
      {id=274273,useSpell=1293740,auraIDs={1293740},name="Flask of Natural Accuracy",note="30 Stamina for 2 hours; adds 2% Hit Chance only in Mount Hyjal, Hyjal Summit and Barrow Deeps."},
      {id=274274,useSpell=1293741,auraIDs={1293741},name="Flask of Natural Aggression",note="30 Stamina for 2 hours; adds 2% Critical Strike Chance only in Mount Hyjal, Hyjal Summit and Barrow Deeps."},
      {id=274275,useSpell=1293742,auraIDs={1293742},name="Flask of Natural Precision",note="30 Stamina for 2 hours; adds 2% reduced chance to be dodged or parried only in Mount Hyjal, Hyjal Summit and Barrow Deeps."},
      {id=274276,useSpell=1293743,auraIDs={1293743},name="Flask of Natural Swiftness",note="30 Stamina for 2 hours; adds 2% Haste only in Mount Hyjal, Hyjal Summit and Barrow Deeps."},
      {id=13510,useSpell=17626,auraIDs={17626},name="Flask of the Titans",note="1200 maximum health for 2 hours. Persists through death."},
      {id=13511,useSpell=17627,auraIDs={17627},name="Flask of Distilled Wisdom",note="2000 maximum mana for 2 hours. Persists through death."},
      {id=13512,useSpell=17628,auraIDs={17628},name="Flask of Supreme Power",note="150 spell damage for 2 hours. Persists through death."},
      {id=13513,useSpell=17629,auraIDs={17629},name="Flask of Chromatic Resistance",note="25 resistance to all schools of magic for 2 hours. Persists through death."},
    },
  },
  {
    key="ferocity", name="Elixir of Ferocity", defaultOn=false, defaultSeconds=60, pendingSeconds=2,
    auraNames={"Elixir of Ferocity"},
    items={{id=250350,useSpell=1250985,auraIDs={1250985},name="Elixir of Ferocity",note="18 Strength & Agility / 1 hour"}},
  },
}

B.SOUNDKIT_REMIND = 12867 -- ALARM_CLOCK_WARNING_2, safe on Forever (no PlaySoundFile ogg paths)


local food,elixir
for _,family in ipairs(B.ConsumableFamilies) do
  if family.key=="food" then food=family elseif family.key=="ferocity" then elixir=family end
end
food.items={
  {id=250067,useSpell=1248400,auraIDs={1248421},name="Bat Hachee",note="20 Intellect for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=250071,useSpell=1248401,auraIDs={1248422},name="Steaming Stag Steak",note="20 Strength for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=724,useSpell=1248384,auraIDs={1248422},name="Goretusk Liver Pie",note="3 Strength for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=787,useSpell=1249503,auraIDs={1249519},name="Slitherskin Mackerel",note="6 Attack Power for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=1017,useSpell=1248387,auraIDs={1248420},name="Seasoned Wolf Kabob",note="5 Agility for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=1082,useSpell=1248383,auraIDs={1248421},name="Redridge Goulash",note="3 Intellect for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=2680,useSpell=1248378,auraIDs={1248420},name="Spiced Wolf Meat",note="1 Agility for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=2681,useSpell=1248380,auraIDs={1248422},name="Roasted Boar Meat",note="1 Strength for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=2682,useSpell=1248379,auraIDs={1248421},name="Cooked Crab Claw",note="1 Intellect for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=2683,useSpell=1248383,auraIDs={1248421},name="Crab Cake",note="3 Intellect for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=2684,useSpell=1248382,auraIDs={1248420},name="Coyote Steak",note="3 Agility for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=2685,useSpell=1248389,auraIDs={1248422},name="Succulent Pork Ribs",note="5 Strength for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=2687,useSpell=1248384,auraIDs={1248422},name="Dry Pork Ribs",note="3 Strength for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=2888,useSpell=1248380,auraIDs={1248422},name="Beer Basted Boar Ribs",note="1 Strength for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=3220,useSpell=1248384,auraIDs={1248422},name="Blood Sausage",note="3 Strength for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=3662,useSpell=1248382,auraIDs={1248420},name="Crocolisk Steak",note="3 Agility for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=3663,useSpell=1248381,auraIDs={1248406},name="Murloc Fin Soup",note="3 Stamina for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=3664,useSpell=1248387,auraIDs={1248420},name="Crocolisk Gumbo",note="5 Agility for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=3665,useSpell=1248386,auraIDs={1248406},name="Curiously Tasty Omelet",note="5 Stamina for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=3666,useSpell=1248386,auraIDs={1248406},name="Gooey Spider Cake",note="5 Stamina for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=3726,useSpell=1248384,auraIDs={1248422},name="Big Bear Steak",note="3 Strength for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=3727,useSpell=1248387,auraIDs={1248420},name="Hot Lion Chops",note="5 Agility for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=3728,useSpell=1248391,auraIDs={1248420},name="Tasty Lion Steak",note="10 Agility for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=3729,useSpell=1248386,auraIDs={1248406},name="Soothing Turtle Bisque",note="5 Stamina for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=4457,useSpell=1248392,auraIDs={1248421},name="Barbecued Buzzard Wing",note="10 Intellect for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=4592,useSpell=1249506,auraIDs={1249519},name="Longjaw Mud Snapper",note="10 Attack Power for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=4593,useSpell=1249508,auraIDs={1249521},name="Bristle Whisker Catfish",note="8 Fishing Skill for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=4594,useSpell=1249511,auraIDs={1249521},name="Rockscale Cod",note="12 Fishing Skill for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=5095,useSpell=1249501,auraIDs={1249520},name="Rainbow Fin Albacore",note="1 Spell Damage for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=5472,useSpell=1248377,auraIDs={1248406},name="Kaldorei Spider Kabob",note="1 Stamina for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=5474,useSpell=1248377,auraIDs={1248406},name="Roasted Kodo Meat",note="1 Stamina for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=5476,useSpell=1249505,auraIDs={1249521},name="Fillet of Frenzy",note="5 Fishing Skill for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=5477,useSpell=1248379,auraIDs={1248421},name="Strider Stew",note="1 Intellect for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=5479,useSpell=1248381,auraIDs={1248406},name="Crispy Lizard Tail",note="3 Stamina for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=5480,useSpell=1248389,auraIDs={1248422},name="Lean Venison",note="5 Strength for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=6038,useSpell=1248390,auraIDs={1248406},name="Giant Clam Scorcho",note="10 Stamina for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=6290,useSpell=1249500,auraIDs={1249519},name="Brilliant Smallfish",note="2 Attack Power for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=6316,useSpell=1249502,auraIDs={1249521},name="Loch Frenzy Delight",note="3 Fishing Skill for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=6887,useSpell=1249513,auraIDs={1249520},name="Spotted Yellowtail",note="22 Spell Damage for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=6888,useSpell=1248377,auraIDs={1248406},name="Herb Baked Egg",note="1 Stamina for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=6890,useSpell=1248380,auraIDs={1248422},name="Smoked Bear Meat",note="1 Strength for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=8364,useSpell=1249509,auraIDs={1249519},name="Mithril Head Trout",note="20 Attack Power for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=8957,useSpell=1249514,auraIDs={1249521},name="Spinefin Halibut",note="18 Fishing Skill for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=12209,useSpell=1248387,auraIDs={1248420},name="Lean Wolf Steak",note="5 Agility for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=12210,useSpell=1248388,auraIDs={1248421},name="Roast Raptor",note="5 Intellect for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=12212,useSpell=1248395,auraIDs={1248420},name="Jungle Stew",note="15 Agility for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=12213,useSpell=1248381,auraIDs={1248406},name="Carrion Surprise",note="3 Stamina for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=12214,useSpell=1248386,auraIDs={1248406},name="Mystery Stew",note="5 Stamina for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=12215,useSpell=1248390,auraIDs={1248406},name="Heavy Kodo Stew",note="10 Stamina for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=12216,useSpell=1248392,auraIDs={1248421},name="Spiced Chili Crab",note="10 Intellect for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=12218,useSpell=1248394,auraIDs={1248406},name="Monster Omelet",note="15 Stamina for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=12224,useSpell=1248379,auraIDs={1248421},name="Crispy Bat Wing",note="1 Intellect for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=13851,useSpell=1248391,auraIDs={1248420},name="Hot Wolf Ribs",note="10 Agility for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=13927,useSpell=1249512,auraIDs={1249519},name="Cooked Glossy Mightfish",note="30 Attack Power for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=13928,useSpell=1249522,auraIDs={1249523},name="Grilled Squid",note="1% Critical Strike chance for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=287974,useSpell=1249522,auraIDs={1249523},name="Grilled Squid",note="1% Critical Strike chance for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=13929,useSpell=1249522,auraIDs={1249523},name="Hot Smoked Bass",note="1% Critical Strike chance for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=13930,useSpell=1249514,auraIDs={1249521},name="Filet of Redgill",note="18 Fishing Skill for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=13931,useSpell=1249513,auraIDs={1249520},name="Nightfin Soup",note="22 Spell Damage for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=13932,useSpell=1249515,auraIDs={1249519},name="Poached Sunscale Salmon",note="40 Attack Power for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=13933,useSpell=1249516,auraIDs={1249520},name="Lobster Stew",note="28 Spell Damage for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=13934,useSpell=1249515,auraIDs={1249519},name="Mightfish Steak",note="40 Attack Power for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=13935,useSpell=1249516,auraIDs={1249520},name="Baked Salmon",note="28 Spell Damage for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=17222,useSpell=1248394,auraIDs={1248406},name="Spider Sausage",note="15 Stamina for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=18045,useSpell=1248395,auraIDs={1248420},name="Tender Wolf Steak",note="15 Agility for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=287973,useSpell=1248395,auraIDs={1248420},name="Tender Wolf Steak",note="15 Agility for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=18254,useSpell=1248396,auraIDs={1248421},name="Runn Tum Tuber Surprise",note="15 Intellect for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=20074,useSpell=1248391,auraIDs={1248420},name="Heavy Crocolisk Stew",note="10 Agility for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=20452,useSpell=1248401,auraIDs={1248422},name="Smoked Desert Dumplings",note="20 Strength for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=21072,useSpell=1249504,auraIDs={1249520},name="Smoked Sagefish",note="4 Spell Damage for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=21217,useSpell=1249507,auraIDs={1249520},name="Sagefish Delight",note="7 Spell Damage for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=249865,useSpell=1249920,auraIDs={1249927},name="Peace Tea",note="2 Healing Power for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=249866,useSpell=1249921,auraIDs={1249927},name="Royal Tea",note="7 Healing Power for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=249867,useSpell=1249922,auraIDs={1249927},name="Root Tea",note="11 Healing Power for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=249868,useSpell=1249923,auraIDs={1249927},name="Triage Tea",note="22 Healing Power for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=249869,useSpell=1249924,auraIDs={1249927},name="Sunny Tea",note="33 Healing Power for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=249870,useSpell=1249925,auraIDs={1249927},name="Sage's Tea",note="44 Healing Power for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=249871,useSpell=1249914,auraIDs={1249926},name="Venomous Smoothie",note="1 Spirit for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=249872,useSpell=1249915,auraIDs={1249926},name="Slimy Smoothie",note="3 Spirit for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=249873,useSpell=1249916,auraIDs={1249926},name="Mrrggl Smrrthle",note="5 Spirit for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=249874,useSpell=1249917,auraIDs={1249926},name="Calcified Smoothie",note="10 Spirit for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=249875,useSpell=1249918,auraIDs={1249926},name="Spicy Smoothie",note="15 Spirit for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=249876,useSpell=1249919,auraIDs={1249926},name="Wicked Smoothie",note="20 Spirit for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=250065,useSpell=1248397,auraIDs={1248422},name="Savory Stag Sliders",note="15 Strength for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=250066,useSpell=1248400,auraIDs={1248421},name="Soaring Pamplona",note="20 Intellect for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=250068,useSpell=1248398,auraIDs={1248406},name="Savory Turtle Stew",note="20 Stamina for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=250069,useSpell=1248399,auraIDs={1248420},name="Flank au Poivre",note="20 Agility for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=250070,useSpell=1248401,auraIDs={1248422},name="Bear Bruscitti",note="20 Strength for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=250072,useSpell=1248399,auraIDs={1248420},name="Swiftstrike Steak",note="20 Agility for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=250073,useSpell=1248392,auraIDs={1248421},name="Raging Raptor Ribs",note="10 Intellect for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=250074,useSpell=1248393,auraIDs={1248422},name="Bear Brisket",note="10 Strength for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=250075,useSpell=1248400,auraIDs={1248421},name="Prehistoric Pulled Raptor",note="20 Intellect for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=250076,useSpell=1248396,auraIDs={1248421},name="Raptor Rouladen",note="15 Intellect for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=250077,useSpell=1248383,auraIDs={1248421},name="Twice-Spiced Raptor Slice",note="3 Intellect for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=250078,useSpell=1248390,auraIDs={1248406},name="Giant Scrambled Eggs",note="10 Stamina for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=250079,useSpell=1248379,auraIDs={1248421},name="Tasty Raptor Bites",note="1 Intellect for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=250080,useSpell=1248381,auraIDs={1248406},name="Breakfast Omelette",note="3 Stamina for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=263509,useSpell=1248377,auraIDs={1248406},name="Skywall Souffle",note="1 Stamina for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=263512,useSpell=1248379,auraIDs={1248421},name="Pincer Bites",note="1 Intellect for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=268912,useSpell=1248381,auraIDs={1248406},name="Expiring Crab Cake",note="3 Stamina for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=268913,useSpell=1248381,auraIDs={1248406},name="Expiring Crocolisk Steak",note="3 Stamina for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=274971,useSpell=1249510,auraIDs={1249520},name="Briny Seafood Stew",note="14 Spell Damage for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=274976,useSpell=1248393,auraIDs={1248422},name="Plain Ol' Paletusk",note="10 Strength for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=286152,useSpell=1319311,auraIDs={1319310},name="Plated Armorfish",note="150 Armor for 15 min. Additionally, experience gained from kills is increased by 5%."},
}
-- Ordinary/seasonal legacy meals and zone/skill foods were omitted from the
-- reworked-stat-food list. Append to preserve existing Auto preference order.
local supplementalFood={
  {id=5527,useSpell=1248386,auraIDs={1248406},name="Goblin Deviled Clams",note="5 Stamina for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=16971,useSpell=10256,auraIDs={19710},name="Clamlette Surprise",note="12 Stamina and Spirit for 15 min."},
  {id=21023,useSpell=25660,auraIDs={25661},name="Dirge's Kickin' Chimaerok Chops",note="25 Stamina for 15 min."},
  {id=733,useSpell=1248687,auraIDs={1248688},name="Westfall Stew",note="15% movement speed while in Westfall for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=10841,useSpell=1249906,auraIDs={1249907},name="Goldthorn Tea",note="15 Herbalism skill for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=267341,useSpell=1294006,auraIDs={1294007},name="Sweetpaw Jam",note="15% movement speed while in Hyjal for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=206177,useSpell=5004,auraIDs={19705},name="Pine Nut Butter",note="2 Stamina and Spirit for 15 min."},
  {id=11584,useSpell=5004,auraIDs={19705},name="Cactus Apple Surprise",note="2 Stamina and Spirit for 15 min."},
  {id=7806,useSpell=5004,auraIDs={19705},name="Lollipop",note="2 Stamina and Spirit for 15 min."},
  {id=7807,useSpell=5004,auraIDs={19705},name="Candy Bar",note="2 Stamina and Spirit for 15 min."},
  {id=7808,useSpell=5004,auraIDs={19705},name="Chocolate Square",note="2 Stamina and Spirit for 15 min."},
  {id=17197,useSpell=5004,auraIDs={19705},name="Gingerbread Cookie",note="2 Stamina and Spirit for 15 min."},
  {id=17198,useSpell=21149,auraIDs={19705},name="Egg Nog",note="2 Stamina and Spirit for 15 min. Also an alcoholic drink."},
  {id=20516,useSpell=24869,auraIDs={24870},name="Bobbing Apple",note="Stamina and Spirit for 15 min; the effect varies with level."},
  {id=21254,useSpell=24869,auraIDs={24870},name="Winter Veil Cookie",note="Stamina and Spirit for 15 min; the effect varies with level."},
}
for _,item in ipairs(supplementalFood) do food.items[#food.items+1]=item end
-- Appended after prior choices to retain established Auto preference order.
local reviewedFood={
  {id=5525,useSpell=1248377,auraIDs={1248406},name="Boiled Clams",note="1 Stamina for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=5526,useSpell=1248381,auraIDs={1248406},name="Clam Chowder",note="3 Stamina for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=16766,useSpell=1248394,auraIDs={1248406},name="Undermine Clam Chowder",note="15 Stamina for 15 min. Additionally, experience gained from kills is increased by 5%."},
  {id=13810,useSpell=18124,auraIDs={18125},name="Blessed Sunfruit",note="10 Strength for 10 min."},
  {id=238637,useSpell=1225769,auraIDs={1225778},name="Prowler Steak",note="25 Strength and 10 Stamina for 15 min."},
  {id=238638,useSpell=1225771,auraIDs={1225779},name="Filet o' Flank",note="25 Agility and 10 Stamina for 15 min."},
  {id=238639,useSpell=1225772,auraIDs={1225780},name="Sunrise Omelette",note="25 Spell Damage, 55 Healing Power, and 10 Stamina for 15 min."},
  {id=250081,useSpell=1248398,auraIDs={1248406},name="Clam Linguine",note="20 Stamina for 15 min. Additionally, experience gained from kills is increased by 5%."},
}
for _,item in ipairs(reviewedFood) do food.items[#food.items+1]=item end
food.auraSpellIDs={18125,1225778,1225779,1225780,19705,19708,19710,24870,25661,1248688,1249907,1294007,1248406,1248420,1248421,1248422,1249519,1249520,1249521,1249523,1249926,1249927,1319310}
B.EatingSpellIDs={[430]=true,[431]=true,[432]=true,[433]=true,[434]=true,[435]=true,[1127]=true,[1129]=true,[1131]=true,[1133]=true,[1135]=true,[1137]=true,[1248377]=true,[1248378]=true,[1248379]=true,[1248380]=true,[1248381]=true,[1248382]=true,[1248383]=true,[1248384]=true,[1248386]=true,[1248387]=true,[1248388]=true,[1248389]=true,[1248390]=true,[1248391]=true,[1248392]=true,[1248393]=true,[1248394]=true,[1248395]=true,[1248396]=true,[1248397]=true,[1248398]=true,[1248399]=true,[1248400]=true,[1248401]=true,[1249500]=true,[1249501]=true,[1249502]=true,[1249503]=true,[1249504]=true,[1249505]=true,[1249506]=true,[1249507]=true,[1249508]=true,[1249509]=true,[1249510]=true,[1249511]=true,[1249512]=true,[1249513]=true,[1249514]=true,[1249515]=true,[1249516]=true,[1249522]=true,[1249914]=true,[1249915]=true,[1249916]=true,[1249917]=true,[1249918]=true,[1249919]=true,[1249920]=true,[1249921]=true,[1249922]=true,[1249923]=true,[1249924]=true,[1249925]=true,[1319311]=true}
-- One conservative user-selected elixir reminder; not a stacking-rule claim.
for _,item in ipairs(supplementalFood) do B.EatingSpellIDs[item.useSpell]=true end
for _,item in ipairs(reviewedFood) do B.EatingSpellIDs[item.useSpell]=true end
-- Keep the saved key so existing Ferocity opt-ins/preferences survive.
elixir.name="Elixir (selected)"
elixir.explicitChoice=true
elixir.defaultChoice=250350
elixir.protectPresent=true
elixir.auraNames={}
elixir.items={
  {id=250350,useSpell=1250985,auraIDs={1250985},name="Elixir of Ferocity",note="Drink to increase your Strength and Agility by 18. Lasts for 1 hour. (3 Sec Cooldown)"},
  {id=9155,useSpell=11390,auraIDs={11390},name="Arcane Elixir",note="Increases spell damage by up to 20 for 1 hour. (3 Sec Cooldown)"},
  {id=22192,useSpell=27653,auraIDs={27653},name="Bloodkelp Elixir of Dodging",note="Increases chance to dodge by 3% for 30 min."},
  {id=22193,useSpell=27652,auraIDs={27652},name="Bloodkelp Elixir of Resistance",note="Increases all magical resistances by 15 for 30 min."},
  {id=250332,useSpell=1250925,auraIDs={1250925},name="Cleric's Elixir",note="Drink to increase healing done by spells and effects by up to 30. Lasts 1 hour. (3 Sec Cooldown)"},
  {id=8949,useSpell=11328,auraIDs={11328},name="Elixir of Agility",note="Increases Agility by 15 for 1 hour. (3 Sec Cooldown)"},
  {id=13453,useSpell=17537,auraIDs={17537},name="Elixir of Brute Force",note="Increases Strength and Stamina by 18 for 1 hour. (3 Sec Cooldown)"},
  {id=250328,useSpell=1250918,auraIDs={1250918},name="Elixir of Cunning",note="Drink to gain 25 Agility and Intellect for 1 hour. (3 Sec Cooldown)"},
  {id=8951,useSpell=11349,auraIDs={11349},name="Elixir of Defense",note="Increases armor by 250 for 1 hour. (3 Sec Cooldown)"},
  {id=6373,useSpell=7844,auraIDs={7844},name="Elixir of Fire Power",note="Increases spell fire damage by up to 10 for 1 hour. (3 Sec Cooldown)"},
  {id=250334,useSpell=1250928,auraIDs={1250928},name="Elixir of Fortitude",note="Drink to increase your maximum health by 200. Lasts for 1 hour. (3 Sec Cooldown)"},
  {id=17708,useSpell=21920,auraIDs={21920},name="Elixir of Frost Power",note="Increases spell frost damage by up to 15 for 1 hour. (3 Sec Cooldown)"},
  {id=9187,useSpell=11334,auraIDs={11334},name="Elixir of Greater Agility",note="Increases Agility by 25 for 1 hour. (3 Sec Cooldown)"},
  {id=13445,useSpell=11348,auraIDs={11348},name="Elixir of Greater Defense",note="Increases armor by 450 for 1 hour. (3 Sec Cooldown)"},
  {id=250335,useSpell=1250931,auraIDs={1250931},name="Elixir of Greater Fortitude",note="Drink to increase your maximum health by 400. Lasts for 1 hour. (3 Sec Cooldown)"},
  {id=9179,useSpell=11396,auraIDs={11396},name="Elixir of Greater Intellect",note="Increases Intellect by 25 for 1 hour. (3 Sec Cooldown)"},
  {id=250347,useSpell=1250979,auraIDs={1250979},name="Elixir of Greater Spirit",note="Drink to increase your Spirit by 18. Lasts for 1 hour. (3 Sec Cooldown)"},
  {id=9206,useSpell=11405,auraIDs={11405},name="Elixir of Greater Strength",note="Increases your Strength by 25 for 1 hour. (3 Sec Cooldown)"},
  {id=21546,useSpell=1310077,auraIDs={1310077},name="Elixir of Holy Power",note="Increases spell Holy damage by up to 40 for 1 hour. (3 Sec Cooldown)"},
  {id=250354,useSpell=1250989,auraIDs={1250989},name="Elixir of Intellect",note="Drink to increase your Intellect by 10. Lasts for 1 hour. (3 Sec Cooldown)"},
  {id=3390,useSpell=3160,auraIDs={3160},name="Elixir of Lesser Agility",note="Increases Agility by 8 for 1 hour. (3 Sec Cooldown)"},
  {id=3389,useSpell=3220,auraIDs={3220},name="Elixir of Lesser Defense",note="Increases armor by 150 for 1 hour. (3 Sec Cooldown)"},
  {id=3825,useSpell=3593,auraIDs={3593},name="Elixir of Lesser Fortitude",note="Increases the player's maximum health by 120 for 1 hour. (3 Sec Cooldown)"},
  {id=250353,useSpell=1250988,auraIDs={1250988},name="Elixir of Lesser Intellect",note="Drink to increase your Intellect by 6. Lasts for 1 hour. (3 Sec Cooldown)"},
  {id=250345,useSpell=1250976,auraIDs={1250976},name="Elixir of Lesser Spirit",note="Drink to increase your Spirit by 6. Lasts for 1 hour. (3 Sec Cooldown)"},
  {id=2457,useSpell=2374,auraIDs={2374},name="Elixir of Minor Agility",note="Increases Agility by 4 for 1 hour. (3 Sec Cooldown)"},
  {id=5997,useSpell=673,auraIDs={673},name="Elixir of Minor Defense",note="Increases armor by 50 for 1 hour. (3 Sec Cooldown)"},
  {id=247755,useSpell=1245249,auraIDs={1245249},name="Elixir of Minor Force",note="Increases Physical damage by 1 for 1 hour. (3 Sec Cooldown)"},
  {id=2458,useSpell=2378,auraIDs={2378},name="Elixir of Minor Fortitude",note="Increases the player's maximum health by 27 for 1 hour. (3 Sec Cooldown)"},
  {id=250344,useSpell=1250974,auraIDs={1250974},name="Elixir of Minor Spirit",note="Drink to increase your Spirit by 3. Lasts for 1 hour. (3 Sec Cooldown)"},
  {id=2454,useSpell=2367,auraIDs={2367},name="Elixir of Minor Strength",note="Increases Strength by 4 for 1 hour. (3 Sec Cooldown)"},
  {id=250343,useSpell=1250972,auraIDs={1250972},name="Elixir of Nature Power",note="Drink to increase nature spell damage by up to 40. Lasts for 1 hour. (3 Sec Cooldown)"},
  {id=3391,useSpell=3164,auraIDs={3164},name="Elixir of Ogre Strength",note="Increases Strength by 8 for 1 hour. (3 Sec Cooldown)"},
  {id=250338,useSpell=1250941,auraIDs={1250941},name="Elixir of Sages",note="Drink to increase your Spirit by 25 and chance to critically hit by 2%. Lasts for 1 hour. (3 Sec Cooldown)"},
  {id=9264,useSpell=11474,auraIDs={11474},name="Elixir of Shadow Power",note="Increases spell shadow damage by up to 40 for 1 hour. (3 Sec Cooldown)"},
  {id=250346,useSpell=1250978,auraIDs={1250978},name="Elixir of Spirit",note="Drink to increase your Spirit by 10. Lasts for 1 hour. (3 Sec Cooldown)"},
  {id=250349,useSpell=1250984,auraIDs={1250984},name="Elixir of Strength",note="Drink to increase your Strength by 10. Lasts for 1 hour. (3 Sec Cooldown)"},
  {id=250336,useSpell=1250932,auraIDs={1250932},name="Elixir of Wicked Regeneration",note="Drink to restore 9 health and 10 mana every 5 sec. Lasts for 1 hour. (3 Sec Cooldown)"},
  {id=3383,useSpell=3166,auraIDs={3166},name="Elixir of Wisdom",note="Increases Intellect by 3 for 1 hour. (3 Sec Cooldown)"},
  {id=250351,useSpell=1250986,auraIDs={1250986},name="Elixir of the Grizzly",note="Drink to increase your Strength by 25 and chance to critically hit by 2%. Lasts for 1 hour. (3 Sec Cooldown)"},
  {id=13452,useSpell=17538,auraIDs={17538},name="Elixir of the Mongoose",note="Increases Agility by 25 and chance to get a critical hit by 2%. Lasts for 1 hour. (3 Sec Cooldown)"},
  {id=250337,useSpell=1250940,auraIDs={1250940},name="Elixir of the Owl",note="Drink to increase your Intellect by 25 and chance to critically hit by 2%. Lasts for 1 hour. (3 Sec Cooldown)"},
  {id=250329,useSpell=1250920,auraIDs={1250920},name="Elixir of the Phalanx",note="Drink to gain 400 maximum health and 500 armor for 1 hour. (3 Sec Cooldown)"},
  {id=13447,useSpell=17535,auraIDs={17535},name="Elixir of the Sages",note="Increases Intellect and Spirit by 18 for 1 hour. (3 Sec Cooldown)"},
  {id=250348,useSpell=1250981,auraIDs={1250981},name="Elixir of the Whale",note="Drink to increase your Spirit by 25 and chance to critically hit by 2%. Lasts for 1 hour. (3 Sec Cooldown)"},
  {id=13454,useSpell=17539,auraIDs={17539},name="Greater Arcane Elixir",note="Increases spell damage by up to 35 for 1 hour. (3 Sec Cooldown)"},
  {id=250333,useSpell=1250926,auraIDs={1250926},name="Greater Cleric's Elixir",note="Drink to increase healing done by spells and effects by up to 40. Lasts 1 hour. (3 Sec Cooldown)"},
  {id=250341,useSpell=1250948,auraIDs={1250948},name="Greater Mageblood Elixir",note="Drink to regenerate 20 mana every 5 seconds. Lasts for 1 hour. (3 Sec Cooldown)"},
  {id=250342,useSpell=1250971,auraIDs={1250971},name="Lesser Arcane Elixir",note="Drink to increase spell damage by up to 15. Lasts for 1 hour. (3 Sec Cooldown)"},
  {id=250331,useSpell=1250924,auraIDs={1250924},name="Lesser Cleric's Elixir",note="Drink to increase healing done by spells and effects by up to 20. Lasts 1 hour. (3 Sec Cooldown)"},
  {id=250340,useSpell=1250944,auraIDs={1250944},name="Lesser Mageblood Elixir",note="Drink to regenerate 6 mana every 5 seconds. Lasts for 1 hour. (3 Sec Cooldown)"},
  {id=3388,useSpell=3222,auraIDs={3222},name="Lesser Troll's Blood Elixir",note="Regenerate 6 health every 5 sec for 1 hour. (3 Sec Cooldown)"},
  {id=20007,useSpell=24363,auraIDs={24363},name="Mageblood Elixir",note="Regenerate 12 mana per 5 sec for 1 hour. (3 Sec Cooldown)"},
  {id=20004,useSpell=24361,auraIDs={24361},name="Major Troll's Blood Elixir",note="Regenerate 20 health every 5 sec for 1 hour. (3 Sec Cooldown)"},
  {id=247754,useSpell=1245244,auraIDs={1245244},name="Minor Arcane Elixir",note="Increases spell damage by up to 5 for 1 hour. (3 Sec Cooldown)"},
  {id=250330,useSpell=1250922,auraIDs={1250922},name="Minor Cleric's Elixir",note="Drink to increase healing done by spells and effects by up to 10. Lasts 1 hour. (3 Sec Cooldown)"},
  {id=250339,useSpell=1250942,auraIDs={1250942},name="Minor Mageblood Elixir",note="Drink to regenerate 3 mana every 5 seconds. Lasts for 1 hour. (3 Sec Cooldown)"},
  {id=3382,useSpell=3219,auraIDs={3219},name="Minor Troll's Blood Elixir",note="Regenerate 2 health every 5 sec for 1 hour. (3 Sec Cooldown)"},
  {id=3826,useSpell=3223,auraIDs={3223},name="Troll's Blood Elixir",note="Regenerate 12 health every 5 sec for 1 hour. (3 Sec Cooldown)"},
}
-- Recognize other verified elixirs without offering utility/legacy choices.
elixir.auraSpellIDs={673,2367,2374,2378,3160,3164,3166,3219,3220,3222,3223,3593,7844,8212,11328,11334,11348,11349,11390,11396,11405,11474,16589,17535,17537,17538,17539,21920,24361,24363,27652,27653,417627,426606,426612,439959,1245244,1245249,1250918,1250920,1250922,1250924,1250925,1250926,1250928,1250931,1250932,1250940,1250941,1250942,1250944,1250948,1250971,1250972,1250974,1250976,1250978,1250979,1250981,1250984,1250985,1250986,1250988,1250989,1310077}

-- Elixirs stack on Forever (no battle/guardian slots), so the Elixirs row is a checklist:
-- each ticked elixir becomes its own hidden family with its own reminder. Elixirs of the same
-- line replace each other, so a ticked elixir is also satisfied by any elixir from its line.
elixir.name="Elixirs"
elixir.multi=true
elixir.protectPresent=nil
-- Source-backed presentation metadata. It is derived once from this curated static
-- file, never from runtime tooltip text, and has no gameplay meaning.
local function displayMetadata(item,kind)
  local note=tostring(item.note or ""); local lower=note:lower(); local categories={}
  local function add(key) for _,old in ipairs(categories) do if old==key then return end end; categories[#categories+1]=key end
  if lower:find("stamina",1,true) or lower:find("maximum health",1,true) then add(kind=="food" and "stamina" or "health") end
  if lower:find("strength",1,true) then add("strength") end
  if lower:find("agility",1,true) then add("agility") end
  if lower:find("intellect",1,true) then add("intellect") end
  if lower:find("spirit",1,true) then add("spirit") end
  if lower:find("attack power",1,true) or lower:find("physical damage",1,true) then add("attack-power") end
  if lower:find("spell damage",1,true) or lower:find("spell fire",1,true) or lower:find("spell frost",1,true) or lower:find("spell shadow",1,true) or lower:find("nature spell",1,true) or lower:find("spell holy",1,true) then add("spell-power") end
  if lower:find("healing",1,true) then add("healing") end
  if lower:find("armor",1,true) or lower:find("defense",1,true) or lower:find("dodge",1,true) then add("armor") end
  if lower:find("resistance",1,true) then add("resistance") end
  if lower:find("regener",1,true) or lower:find(" mana per ",1,true) or (lower:find("restore",1,true) and lower:find("every",1,true)) then add("regeneration") end
  if #categories==0 then add("other") end
  if #categories>1 and kind=="elixir" then add("hybrid") end
  item.displayCategories=categories
  item.benefitShort=(note:match("^(.-)[%.;]") or note):gsub("Additionally,.*$",""):gsub("%s+$","")
end
for _,item in ipairs(food.items or {}) do displayMetadata(item,"food") end
for _,family in ipairs(B.ConsumableFamilies) do if family.key=="flask" then for _,item in ipairs(family.items) do displayMetadata(item,"flask") end end end
for _,item in ipairs(elixir.items or {}) do displayMetadata(item,"elixir") end
local ELIXIR_LINES={
  agility={2457,3390,8949,9187,13452}, strength={2454,3391,9206,250349}, fortitude={2458,3825,250334,250335},
  troll={3382,3388,3826,20004}, defense={5997,3389,8951,13445}, intellect={3383,250353,250354,9179},
  spirit={250344,250345,250346,250347}, mageblood={250339,250340,20007,250341}, cleric={250330,250331,250332,250333},
  arcane={247754,250342,9155,13454}}
B.ChecklistChildren={}
-- Turns a family into a checklist: one hidden family per item, each with its own reminder.
function B.MakeChecklist(parent,prefix,lines,sharedLines)
  local lineOf,byID={},{}
  for line,ids in pairs(lines) do for _,id in ipairs(ids) do lineOf[id]=line end end
  for _,item in ipairs(parent.items) do byID[item.id]=item; item.line=lineOf[item.id] end
  parent.children={}
  for _,item in ipairs(parent.items) do
    local covers={}
    for _,id in ipairs(item.line and not item.blockedAuraIDs and lines[item.line] or {item.id}) do
      for _,aura in ipairs(byID[id] and byID[id].auraIDs or {}) do covers[#covers+1]=aura end
    end
    -- Shared lines (Magical Awareness): any carried source item can refresh the one buff.
    local sources={item}
    if item.line and sharedLines and sharedLines[item.line] then
      sources={item}
      for _,id in ipairs(lines[item.line]) do if id~=item.id and byID[id] then sources[#sources+1]=byID[id] end end
    end
    local child={key=prefix..item.id,name=item.name,hidden=true,parent=parent,thresholdKey=parent.key,
      defaultSeconds=parent.defaultSeconds,pendingSeconds=item.pendingSeconds or 2,auraSpellIDs=covers,items=sources,line=item.line,
      blockedAuraIDs=item.blockedAuraIDs,protectPresent=item.protectPresent}
    parent.children[#parent.children+1]=child
    B.ChecklistChildren[#B.ChecklistChildren+1]=child
    B.ConsumableFamilies[#B.ConsumableFamilies+1]=child
  end
  return parent.children
end
B.ElixirFamilies=B.MakeChecklist(elixir,"elixir:",ELIXIR_LINES)

-- Current 1.60.1.70888 ItemEffect/SpellEffect mappings, cross-checked against
-- Forever item tooltips. One optional utility choice; existing effects are kept.
B.ConsumableFamilies[#B.ConsumableFamilies+1]={
  key="utility",name="Utility (selected)",defaultOn=false,defaultSeconds=60,pendingSeconds=2,
  protectPresent=true,auraNames={"Firewater","Gift of Arthas","Dragonbreath Chili"},
  items={
    {id=246948,useSpell=17038,auraIDs={17038},name="Distilled Firewater",note="35 melee attack power and increased size for 30 min."},
    {id=12820,useSpell=17038,auraIDs={17038},name="Winterfall Firewater",note="35 melee attack power and increased size for 30 min. Shares the Firewater effect."},
    {id=12217,useSpell=15852,auraIDs={15852},name="Dragonbreath Chili",note="Occasional fire damage when striking enemies in melee for 10 min."},
    {id=9088,useSpell=11371,auraIDs={11371},name="Gift of Arthas",note="10 Shadow resistance and a reactive disease effect for 30 min."},
  },
}

-- Utility effects stack too (the two Firewaters share one effect), so Utility is a checklist as well.
do
  local utility=B.ConsumableFamilies[#B.ConsumableFamilies]
  if utility and utility.key=="utility" then
    utility.name="Utility"; utility.multi=true; utility.protectPresent=nil
    utility.pickerGroups={
      {"familiars","Familiar scrolls"},{"scrolls","Scrolls"},{"alcohol","Alcohol"},{"juju","Juju"},{"blasted","Blasted Lands"},
      {"zanza","Zanza"},{"equipment","Equipment"},{"other","Other"},
    }
    -- Special buffs (Forever 1.60.1 item On Use spells). The buff is expected to match the use spell;
    -- if it does not appear after a use, BuffTap pauses that reminder instead of trying again.
    -- Left out on purpose: short combat items (Juju Flurry/Escape, Petrification, Predatory Senses),
    -- Crystal Spire (can land on someone else) and zone-only Winterspring Shrouding.
    local extra={
      {id=13937,useSpell=18264,equippedSlot=16,name="Headmaster's Charge",note="Party Intellect buff for 15 min. Must be equipped; no automatic gear swapping."},
      {id=10030,useSpell=12022,equippedSlot=1,name="Admiral's Hat",note="Party Stamina buff for 10 min. Must be equipped; no automatic gear swapping."},
      {id=281371,useSpell=1297774,name="Elemental Attractor",note="Magical Awareness for 2 hours. Either source counts."},
      {id=275730,useSpell=1297774,name="Arcane Censer",note="Magical Awareness for 2 hours. Either source counts."},
      {id=20079,useSpell=24382,name="Spirit of Zanza",note="+50 Stamina and Spirit for 2 hours. Only one Zanza at a time."},
      {id=20080,useSpell=24417,name="Sheen of Zanza",note="3% spell reflect for 2 hours. Only one Zanza at a time."},
      {id=20081,useSpell=24383,name="Swiftness of Zanza",note="+20% run speed for 2 hours. Only one Zanza at a time."},
      {id=12451,useSpell=16323,name="Juju Power",note="+30 Strength for 30 min."},
      {id=12460,useSpell=16329,name="Juju Might",note="+40 Attack Power for 10 min."},
      {id=12458,useSpell=16327,name="Juju Guile",note="+30 Intellect for 30 min."},
      {id=12455,useSpell=16326,name="Juju Ember",note="+15 Fire Resistance for 10 min."},
      {id=12457,useSpell=16325,name="Juju Chill",note="+15 Frost Resistance for 10 min."},
      {id=8410,useSpell=10667,name="R.O.I.D.S.",note="+25 Strength for 1 hour."},
      {id=8411,useSpell=10668,name="Lung Juice Cocktail",note="+25 Stamina for 1 hour."},
      {id=8412,useSpell=10669,name="Ground Scorpok Assay",note="+25 Agility for 1 hour."},
      {id=8423,useSpell=10692,name="Cerebral Cortex Compound",note="+25 Intellect for 1 hour."},
      {id=8424,useSpell=10693,name="Gizzard Gum",note="+25 Spirit for 1 hour."},
      {id=11563,useSpell=15231,name="Crystal Force",note="+30 Spirit for 30 min."},
      {id=11564,useSpell=15233,name="Crystal Ward",note="+200 Armor for 30 min."},
      {id=18269,useSpell=22789,name="Gordok Green Grog",note="+10 Stamina for 15 min."},
      {id=18284,useSpell=22790,name="Kreeg's Stout Beatdown",note="+25 Spirit but -5 Intellect for 15 min."},
      {id=20709,useSpell=25037,name="Rumsey Rum Light",note="+5 Stamina for 15 min.",explicitChoice=true},
      {id=287972,useSpell=25722,name="Rumsey Rum Dark",note="+10 Stamina for 15 min.",explicitChoice=true},
      {id=21151,useSpell=25804,name="Rumsey Rum Black Label",note="+15 Stamina for 15 min.",explicitChoice=true},
    }
    local alcohol={18269,18284,20709,287972,21151}
    local pickerItems={
      alcohol=alcohol,juju={12451,12460,12458,12455,12457},blasted={8410,8411,8412,8423,8424},
      zanza={20079,20080,20081},
    }
    local pickerGroupByID={}
    for group,ids in pairs(pickerItems) do for _,id in ipairs(ids) do pickerGroupByID[id]=group end end
    -- These groups have one active effect at a time. Recognize the quest
    -- reward Rumsey Rum aura (20875) even though that item is not selectable.
    local exclusiveAuras={
      alcohol={22789,22790,25804,20875,25037,25722},
      blasted={10667,10668,10669,10692,10693},
    }
    B.EquipmentBuffItems={}
    for _,item in ipairs(extra) do
      item.auraIDs={item.useSpell}; utility.items[#utility.items+1]=item
      item.pickerGroup=item.equippedSlot and "equipment" or pickerGroupByID[item.id]
      local conflicts=exclusiveAuras[item.pickerGroup]
      if conflicts then
        item.blockedAuraIDs={}
        for _,spellID in ipairs(conflicts) do
          if spellID~=item.useSpell then item.blockedAuraIDs[spellID]=true end
        end
      end
      if item.equippedSlot then B.EquipmentBuffItems[item.id]=item end
    end
    -- Forever 1.60.1.71091 ItemXItemEffect, ItemEffect, and SpellEffect. All
    -- four ranks of each stat apply a 30-minute aura. The same-stat elixir
    -- exclusions are explicit so max-health potions and Well Fed stay separate.
    local scrolls={
      {name="Agility",line="agility",ranks={{3012,8115,5},{1477,8116,9},{4425,8117,13},{10309,12174,17}},
        extraElixirs={250328,250350}},
      {name="Intellect",line="intellect",ranks={{955,8096,4},{2290,8097,8},{4419,8098,12},{10308,12176,16}},
        extraElixirs={250328,250337,13447},buff="intellect",otherAuras={16327}},
      {name="Protection",stat="Armor",line="defense",ranks={{3013,8091,60},{1478,8094,120},{4421,8095,180},{10305,12175,240}},
        extraElixirs={250329}},
      {name="Spirit",line="spirit",ranks={{1181,8112,3},{1712,8113,7},{4424,8114,11},{10306,12177,15}},
        extraElixirs={250338,13447,250348},buff="spirit"},
      {name="Stamina",line="stamina",ranks={{1180,8099,4},{1711,8100,8},{4422,8101,12},{10307,12178,16}},
        extraElixirs={13453},buff="fortitude"},
      {name="Strength",line="strength",ranks={{954,8118,5},{2289,8119,9},{4426,8120,13},{10310,12179,17}},
        extraElixirs={13453,250350,250351},otherAuras={16323}},
    }
    local utilityLines={firewater={246948,12820},magical_awareness={281371,275730},
      zanza=pickerItems.zanza,alcohol=alcohol,blasted=pickerItems.blasted}
    for group,scroll in ipairs(scrolls) do
      local conflictingItems={}
      for _,id in ipairs(ELIXIR_LINES[scroll.line] or {}) do conflictingItems[id]=true end
      for _,id in ipairs(scroll.extraElixirs) do conflictingItems[id]=true end
      local conflicts={}
      for _,item in ipairs(elixir.items) do
        if conflictingItems[item.id] then
          for _,spellID in ipairs(item.auraIDs) do conflicts[spellID]=true end
        end
      end
      for _,spellID in ipairs(scroll.otherAuras or {}) do conflicts[spellID]=true end
      if scroll.buff then
        for _,buff in ipairs(B.Buffs) do
          if buff.coverageFamily==scroll.buff then
            for _,spellID in ipairs(buff.ranks) do conflicts[spellID]=true end
          end
        end
      end
      local line={}
      utilityLines["scroll-"..scroll.line]=line
      for rank,data in ipairs(scroll.ranks) do
        local id,spellID,amount=unpack(data)
        local blockers={}
        for auraID in pairs(conflicts) do blockers[auraID]=true end
        for stronger=rank+1,#scroll.ranks do blockers[scroll.ranks[stronger][2]]=true end
        local name="Scroll of "..scroll.name..({""," II"," III"," IV"})[rank]
        local note=("+%d %s for 30 min."):format(amount,scroll.stat or scroll.name)
        utility.items[#utility.items+1]={id=id,useSpell=spellID,auraIDs={spellID},name=name,note=note,
          scrollGroup=group,scrollRank=rank,pickerGroup="scrolls",blockedAuraIDs=blockers}
        line[#line+1]=id
      end
    end
    -- Forever item use spells also apply the matching one-hour familiar auras.
    local familiars={{275069,1296202,"Rat",2},{277483,1302285,"Frog",6},{277493,1302303,"Cat",12}}
    utilityLines.familiar={}
    for rank,data in ipairs(familiars) do
      local id,spellID,animal,intellect=unpack(data)
      local blockers={}
      for _,other in ipairs(familiars) do
        if other[2]~=spellID then blockers[other[2]]=true end
      end
      utility.items[#utility.items+1]={id=id,useSpell=spellID,auraIDs={spellID},
        name="Scroll of "..animal.." Familiar",note=("+%d Intellect for 1 hour."):format(intellect),
        pickerGroup="familiars",scrollGroup=#scrolls+1,scrollRank=rank,requiredClass="MAGE",
        blockedAuraIDs=blockers,protectPresent=true,pendingSeconds=5}
      utilityLines.familiar[#utilityLines.familiar+1]=id
    end
    for _,item in ipairs(utility.items) do displayMetadata(item,"utility") end
    B.UtilityFamilies=B.MakeChecklist(utility,"utility:",utilityLines,{magical_awareness=true})
  end
end
