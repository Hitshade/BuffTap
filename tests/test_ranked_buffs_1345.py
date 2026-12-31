from test_bufftap import test

PARTY = """
local B=BuffTap
B.db.helperCoverage=true
IsInGroup=function() return true end
IsInInstance=function() return true,'party' end
UnitName=function(u) return u=='player' and 'Tester' or u=='party1' and 'Mira' or 'Lyra','Vale' end
UnitLevel=function() return 60 end
local function noConsumables() B.db.groupCheckChecks={food=false,flask=false,elixirs=false} end
local function gapKeys(p) local t={} for _,g in ipairs(p.missing) do t[g.key]=true end return t end
"""

RAID = PARTY + """
IsInRaid=function() return true end
IsInInstance=function() return true,'raid' end
GetNumGroupMembers=function() return 3 end
GetRaidRosterInfo=function(i) return 'Name',0,i==3 and 2 or 1 end
UnitExists=function() return true end
"""

test('Self-only ranked buffs across classes upgrade a proven lower rank', """
local cases={
  {'PRIEST','inner-fire',588,10952,'Inner Fire',false},
  {'MAGE','mage-armor',6117,22783,'Mage Armor',false},
  {'MAGE','ice-armor',7302,10220,'Ice Armor',false},
  {'WARLOCK','demon-armor',706,11735,'Demon Armor',false},
  {'SHAMAN','lightning-shield',324,10432,'Lightning Shield',false},
  {'WARRIOR','battle-shout',6673,11551,'Battle Shout',false},
  {'HUNTER','aspect-hawk',13165,14322,'Aspect of the Hawk',true},
  {'HUNTER','trueshot',19506,20906,'Trueshot Aura',true},
  {'PALADIN','devotion',465,10293,'Devotion Aura',true},
  {'PALADIN','seal-righteousness',20287,20293,'Seal of Righteousness',false},
  {'PALADIN','bom',19740,19838,'Blessing of Might',false},
  {'PALADIN','bow',19742,19854,'Blessing of Wisdom',false},
  {'WARLOCK','detect-invis',132,11743,'Detect Invisibility',false},
}
for _,c in ipairs(cases) do
  playerClass=c[1]; spells={}; book={}; auras.player={}
  BuffTap.db.buffs={[c[2]]=true}
  spell(c[3],c[5],BuffTap.RankLevel[c[3]]); spell(c[4],c[5],BuffTap.RankLevel[c[4]])
  if c[6] then
    auras.player={{spellId=c[3],name=c[5],duration=0,expirationTime=0,sourceUnit='player'}}
  else
    aura('player',c[3],c[5])
  end
  refresh()
  assert(BuffTap.action and BuffTap.action.id==c[4] and BuffTap.action.needState=='rank upgrade', c[2]..' low')
  if c[6] then
    auras.player={{spellId=c[4],name=c[5],duration=0,expirationTime=0,sourceUnit='player'}}
  else
    auras.player={}; aura('player',c[4],c[5])
  end
  refresh()
  assert(not BuffTap.action, c[2]..' max')
end
""")

test('Mutually exclusive spells and equal-tier starter ranks are never overwritten', """
-- Water Shield vs Lightning Shield
playerClass='SHAMAN'; spells={}; book={}; BuffTap.db.buffs={['lightning-shield']=true}
spell(324,'Lightning Shield',8); spell(10432,'Lightning Shield',56)
aura('player',408510,'Water Shield')
refresh(); assert(not BuffTap.action,'Water Shield preserved')
-- Ice Armor vs Mage Armor
playerClass='MAGE'; spells={}; book={}; BuffTap.db.buffs={['mage-armor']=true}
spell(6117,'Mage Armor',34); spell(22783,'Mage Armor',58)
auras.player={}; aura('player',7302,'Ice Armor')
refresh(); assert(not BuffTap.action,'Ice Armor preserved')
-- Concentration Aura vs Devotion Aura
playerClass='PALADIN'; spells={}; book={}; BuffTap.db.buffs={devotion=true}
spell(465,'Devotion Aura',1); spell(10293,'Devotion Aura',60)
auras.player={{spellId=19746,name='Concentration Aura',duration=0,expirationTime=0,sourceUnit='player'},
  {spellId=465,name='Devotion Aura',duration=0,expirationTime=0,sourceUnit='party1'}}
refresh(); assert(not BuffTap.action,'Concentration Aura preserved')
-- Seal of Righteousness starter L1 20154 vs L1 21084 never loops
BuffTap.db.buffs={['seal-righteousness']=true}; spells={}; book={}
spell(21084,'Seal of Righteousness',1)
auras.player={}; aura('player',20154,'Seal of Righteousness')
refresh(); assert(not BuffTap.action,'Equal-level L1 seal never loops')
-- Blessing of Kings (20217) vs Greater Blessing of Kings (25898): identical +10% strength
BuffTap.db.buffs={bok=true,gbok=true}; spells={}; book={}
spell(20217,'Blessing of Kings',20); spell(25898,'Greater Blessing of Kings',60)
IsInInstance=function() return true,'raid' end
auras.player={}; aura('player',20217,'Blessing of Kings')
refresh(); assert(not BuffTap.action,'Kings never low-rank vs Greater Kings')
""")

test('Lightning Shield preserves charge threshold alongside rank upgrades', """
playerClass='SHAMAN'; spells={}; book={}
BuffTap.db.buffs={['lightning-shield']=true}; BuffTap.db.buffCharges={['lightning-shield']=1}
spell(324,'Lightning Shield',8); spell(10432,'Lightning Shield',56)
auras.player={}; aura('player',324,'Lightning Shield'); auras.player[1].applications=3
refresh(); assert(BuffTap.action and BuffTap.action.id==10432 and BuffTap.action.needState=='rank upgrade')
auras.player={}; aura('player',10432,'Lightning Shield'); auras.player[1].applications=3
refresh(); assert(not BuffTap.action)
auras.player[1].applications=1
refresh(); assert(BuffTap.action and BuffTap.action.id==10432 and BuffTap.action.needState=='low charges')
""")

test('Solo group version policy does not spend a reagent on a rank-only upgrade', """
playerClass='PALADIN'; spells={}; book={}
BuffTap.db.soloGroupVersion='group'; BuffTap.db.buffs={bom=true,gbom=true}
spell(19740,'Blessing of Might',4); spell(19838,'Blessing of Might',52); spell(25782,'Greater Blessing of Might',52)
IsInGroup=function() return false end; IsInRaid=function() return false end; GetNumSubgroupMembers=function() return 0 end
auras.player={}; aura('player',19740,'Blessing of Might')
refresh()
assert(BuffTap.action and BuffTap.action.id==19838 and not BuffTap.action.groupCast and BuffTap.action.needState=='rank upgrade')
""")

test('Preferred solo Prayer upgrades lower Fortitude when no comparable single rank is learned', """
local B=BuffTap
playerClass='PRIEST'; spells={}; book={}; B.db.soloGroupVersion='group'; B.db.buffs={fort=true,pof=true}
IsInGroup=function() return false end; IsInRaid=function() return false end; GetNumSubgroupMembers=function() return 0 end
spell(1243,'Power Word: Fortitude',1); spell(21564,'Prayer of Fortitude',60)
aura('player',1243,'Power Word: Fortitude'); refresh()
assert(B.action and B.action.id==21564 and B.action.groupCast and B.action.needState=='rank upgrade')
aura('player',10938,'Power Word: Fortitude')
B.button.scripts.PreClick(nil,'LeftButton',true)
assert(not B.action and not B.button.attrs.spell)
B.db.soloGroupVersion='single'; auras.player={}; aura('player',1243,'Power Word: Fortitude')
refresh(); assert(not B.action)
""")

test('Instanced Paladin Blessing reminders respect Might/Wisdom equivalence, AQ20 ranks, ownership and reagent threshold', """
playerClass='PALADIN'; spells={}; book={}
UnitLevel=function() return 60 end
UnitClass=function(u) return u=='player' and 'Paladin' or 'Warrior', u=='player' and 'PALADIN' or 'WARRIOR' end
BuffTap.db.group=true; BuffTap.db.smartGroup=true; BuffTap.db.blessingAssignments=true; BuffTap.db.blessingNeed=2
BuffTap.db.blessingPartyMode='same'; BuffTap.db.blessingPartyUniform='bom'
BuffTap.db.buffs={bom=true,gbom=true,bow=true,gbow=true,bok=false,devotion=false}
spell(19740,'Blessing of Might',4); spell(19838,'Blessing of Might',52); spell(25782,'Greater Blessing of Might',52)
-- Outside instance: lower rank on party1/party2 is NOT upgraded
IsInInstance=function() return false,'none' end
aura('player',19838,'Blessing of Might'); aura('party1',19740,'Blessing of Might'); aura('party2',19740,'Blessing of Might')
refresh(); assert(not BuffTap.action,'No group rank upgrade outside instance')
-- Inside dungeon: offers FREE single-target bom R6 (19838), NOT reagent Greater Might (25782)!
IsInInstance=function() return true,'party' end
refresh()
assert(BuffTap.action and BuffTap.action.id==19838 and not BuffTap.action.groupCast and BuffTap.action.target=='party1' and BuffTap.action.needState=='rank upgrade')
-- Equal-strength Greater Might R1 (25782, L52) satisfies R6 Might (19838, L52)
auras.party1={}; aura('party1',25782,'Greater Blessing of Might')
auras.party2={}; aura('party2',25916,'Greater Blessing of Might')
refresh(); assert(not BuffTap.action,'Equal or stronger Greater Might satisfies R6 Might')
-- Once Paladin learns AQ20 Might R7 (25291, L60), Greater Might R1 (25782, L52) upgrades on party1 while R2 (25916, L60) stays covered
spell(25291,'Blessing of Might',60); aura('player',25291,'Blessing of Might')
refresh()
assert(BuffTap.action and BuffTap.action.id==25291 and BuffTap.action.target=='party1' and BuffTap.action.needState=='rank upgrade')
-- Click-time revalidation cancels if another Paladin supplies Might R7 / Greater Might R2 before click
auras.party1={}; aura('party1',25916,'Greater Blessing of Might')
BuffTap.button.scripts.PreClick(nil,'LeftButton',true)
assert(not BuffTap.action and not BuffTap.button.attrs.spell,'PreClick cancels after coverage improves')
""")

test('Legacy non-assignment Paladin does not overwrite own other blessing when upgrading another Paladins low rank', """
playerClass='PALADIN'; spells={}; book={}
UnitLevel=function() return 60 end
UnitClass=function(u) return 'Paladin','PALADIN' end
IsInInstance=function() return true,'party' end
BuffTap.db.group=true; BuffTap.db.blessingAssignments=false
BuffTap.db.buffs={bom=true,bow=true,bok=false,devotion=false}
spell(19838,'Blessing of Might',52); spell(19854,'Blessing of Wisdom',54)
aura('player',19838,'Blessing of Might')
-- party1 has YOUR Wisdom (19854) AND another Paladin's low-rank Might (19740)
auras.party1={
  {spellId=19740,name='Blessing of Might',duration=3600,expirationTime=now+3000,sourceUnit='party2'},
  {spellId=19854,name='Blessing of Wisdom',duration=3600,expirationTime=now+3000,sourceUnit='player'},
}
aura('party2',19838,'Blessing of Might')
refresh(); assert(not BuffTap.action,'Own Wisdom on party1 blocks upgrading another Paladins Might')
""")

test('BuffQueue click-time validation cancels a rank upgrade if coverage improves before click', """
playerClass='PRIEST'; spells={}; book={}
UnitLevel=function() return 60 end
IsInInstance=function() return true,'party' end
BuffTap.db.group=true; BuffTap.db.buffQueue=true; BuffTap.db.buffs={fort=true,spirit=false,['inner-fire']=false}
spell(1243,'Power Word: Fortitude',1); spell(10938,'Power Word: Fortitude',60)
aura('player',1243,'Power Word: Fortitude')
aura('party1',1243,'Power Word: Fortitude')
aura('party2',10938,'Power Word: Fortitude')
refresh()
assert(BuffTap.action and BuffTap.action.target=='player')
assert(BuffTap.queueButtons and BuffTap.queueButtons[1] and BuffTap.queueButtons[1].action and BuffTap.queueButtons[1].action.target=='party1')
-- Another Priest upgrades party1 before queue button click
auras.party1={}; aura('party1',21564,'Prayer of Fortitude')
local ok=BuffTap:ValidateQueueClick(BuffTap.queueButtons[1])
assert(not ok,'Queue click cancels once Prayer of Fortitude R2 covers party1')
""")

test('Group check level-60 raid expects trained Might and Wisdom ranks, not AQ20 books unless verified', RAID + """
noConsumables()
B.db.chatLanguage='enUS'
UnitClass=function(u)
  local class=u=='raid1' and 'PALADIN' or u=='raid2' and 'WARRIOR' or 'MAGE'
  return class,class
end
UnitLevel=function() return 60 end
-- raid1 (Paladin) has trained Greater Wisdom R1 (25894, L54), raid2 (Warrior) has trained Greater Might R1 (25782, L52), raid3 (Mage) has trained Wisdom R5 (19854, L54)
aura('raid1',25894,'Greater Blessing of Wisdom')
aura('raid2',25782,'Greater Blessing of Might')
aura('raid3',19854,'Blessing of Wisdom')
local _,players,ctx=B:ReadGroupCheck()
assert(not players[1].lowRank and not players[2].lowRank and not players[3].lowRank,'Trained L52 Might and L54 Wisdom satisfy L60 raid without AQ20 books')
-- Now raid2 only has Might R5 (19837, L42) and raid3 only has Wisdom R4 (19853, L44)
auras.raid2={}; aura('raid2',19837,'Blessing of Might')
auras.raid3={}; aura('raid3',19853,'Blessing of Wisdom')
_,players,ctx=B:ReadGroupCheck()
assert(players[2].lowRank and players[2].lowRank.blessing[1]=='might')
assert(players[3].lowRank and players[3].lowRank.blessing[1]=='wisdom')
local lines=table.concat(B:GroupCheckReportLines(players,ctx),'\\n')
assert(lines:find('[BuffTap] Low rank Blessings:',1,true),lines)
assert(lines:find('(Might)',1,true) and lines:find('(Wisdom)',1,true),lines)
-- Now raid1 casts AQ20 Greater Might R2 (25916, L60) with readable sourceUnit -> raid2 with trained L52 Greater Might R1 (25782) IS now low rank!
auras.raid1={}; aura('raid1',25916,'Greater Blessing of Might'); auras.raid1[1].sourceUnit='raid1'
auras.raid2={}; aura('raid2',25782,'Greater Blessing of Might')
auras.raid3={}; aura('raid3',19854,'Blessing of Wisdom')
_,players,ctx=B:ReadGroupCheck()
assert(players[2].lowRank and players[2].lowRank.blessing[1]=='might','Verified AQ20 Might R2 makes L52 Might low rank')
assert(not players[3].lowRank,'Unverified AQ20 Wisdom still satisfied by trained L54 Wisdom')
""")

test('Group check Blessings respect class suitability, Kings equivalence, mixed levels, and dual missing+low-rank gaps', RAID + """
noConsumables()
B.db.chatLanguage='enUS'
UnitName=function(u) return u=='raid1' and 'Alder' or u=='raid2' and 'Mira' or 'Lyra','Vale' end
UnitClass=function(u)
  local class=u=='raid1' and 'PALADIN' or u=='raid2' and 'PALADIN' or 'WARRIOR'
  return class,class
end
UnitLevel=function(u) return u=='raid3' and 35 or 60 end
-- 2 Paladins + Kings seen -> raid3 (L35 Warrior) needs 2 blessings (Might + Kings)
aura('raid1',20217,'Blessing of Kings'); auras.raid1[1].sourceUnit='raid1'; aura('raid1',19854,'Blessing of Wisdom')
aura('raid2',25898,'Greater Blessing of Kings'); aura('raid2',19854,'Blessing of Wisdom')
-- L35 Warrior has Might R5 (19837, L42) which is max compatible (52 > 35+10=45), and Kings (20217)
aura('raid3',19837,'Blessing of Might'); aura('raid3',20217,'Blessing of Kings')
local _,players,ctx=B:ReadGroupCheck()
assert(not players[1].lowRank,'Kings 20217 is never low rank vs Greater Kings 25898')
assert(not players[3].lowRank and not gapKeys(players[3]).blessing,'L35 Warrior satisfied by Might R5 L42 + Kings')
-- Raise Warrior to L60, remove Kings, drop Might to R1 (19740): BOTH missing Kings AND low-rank Might!
UnitLevel=function() return 60 end
auras.raid3={}; aura('raid3',19740,'Blessing of Might')
B:OpenGroupCheck()
local f=B.coverageFrame
local w=f.players[3]
assert(gapKeys(w).blessing and w.blessings.have==1 and w.blessings.need==2)
assert(w.lowRank and w.lowRank.blessing[1]=='might')
local lines=table.concat(B:GroupCheckReportLines(f.players,f.context),'\\n')
assert(lines:find('[BuffTap] Missing Blessings: Lyra (Kings)',1,true),lines)
assert(lines:find('[BuffTap] Low rank Blessings: Lyra (Might)',1,true),lines)
-- Dirty refresh after Warrior gets Might R6 (19838): clears low-rank while KEEPING missing Kings!
auras.raid3={}; aura('raid3',19838,'Blessing of Might'); f.dirty.raid3=true; B:RefreshGroupCheckDirty()
assert(not f.players[3].lowRank and gapKeys(f.players[3]).blessing and f.players[3].blessings.have==1)
-- Unsuitable blessing check: Mage with Might R1 is NEVER flagged low-rank for Might!
UnitClass=function(u) return u=='raid1' and 'PALADIN' or 'MAGE', u=='raid1' and 'PALADIN' or 'MAGE' end
auras.raid2={}; aura('raid2',19740,'Blessing of Might'); aura('raid2',19854,'Blessing of Wisdom')
_,players,ctx=B:ReadGroupCheck()
assert(not players[2].lowRank,'Mage with Might R1 is not flagged low-rank for unsuitable Might')
""")

test('Group check dungeon Blessings require verified rank evidence and ignore unknown blessing IDs', PARTY + """
noConsumables()
UnitClass=function(u) return u=='party2' and 'PALADIN' or 'WARRIOR', u=='party2' and 'PALADIN' or 'WARRIOR' end
aura('player',19740,'Blessing of Might'); aura('party1',19740,'Blessing of Might')
-- No Paladin rank seen yet in dungeon -> no unverified low-rank claim
local _,players=B:ReadGroupCheck()
assert(not players[1].lowRank and not players[2].lowRank)
-- Paladin casts Might R6 (19838) with readable sourceUnit -> now player is flagged low rank!
aura('party2',19838,'Blessing of Might'); auras.party2[1].sourceUnit='party2'
_,players=B:ReadGroupCheck()
assert(players[1].lowRank and players[1].lowRank.blessing[1]=='might')
-- Unknown spell ID with matching name is treated as unverified, never low rank
auras.player={}; aura('player',999999,'Blessing of Might')
_,players=B:ReadGroupCheck()
assert(not players[1].lowRank)
""")

test('Group check party effects report verifiable low ranks without flagging absent auras', RAID + """
noConsumables()
UnitClass=function(u)
  local class=u=='raid1' and 'WARRIOR' or u=='raid2' and 'HUNTER' or 'PALADIN'
  return class,class
end
UnitLevel=function(u) return u=='raid2' and 40 or 60 end
-- Battle Shout R1 (6673) with L60 raid Warrior -> lowRank on strip icon, #warnings==0, no missing column!
aura('raid1',6673,'Battle Shout')
-- Trueshot R3 (19506) cast by L40 Hunter -> NOT falsely flagged!
aura('raid2',19506,'Trueshot Aura'); auras.raid2[1].sourceUnit='raid2'
-- Devotion Aura R1 (465) in L60 Paladin subgroup -> lowRank on paladin strip icon!
aura('raid3',465,'Devotion Aura'); auras.raid3[1].sourceUnit='raid3'
local _,players,ctx=B:ReadGroupCheck()
local eRaid,wRaid=B:GroupCheckPartyStrip(players,ctx,'raid')
assert(#wRaid==0)
local byKey={}; for _,item in ipairs(eRaid) do byKey[item.effect.key]=item end
assert(byKey.shout and byKey.shout.confirmed and byKey.shout.lowRank,'L1 Battle Shout low rank in L60 raid')
assert(byKey.trueshot and byKey.trueshot.confirmed and not byKey.trueshot.lowRank,'L40 Hunter Trueshot not falsely low rank')
assert(gapKeys(players[1]).shout and not gapKeys(players[2]).shout)
local lines=table.concat(B:GroupCheckReportLines(players,ctx),'\\n')
assert(lines:find('[BuffTap] Low rank Battle Shout:',1,true),lines)
assert(not lines:find('[BuffTap] Missing Battle Shout:',1,true),lines)
local eG2=B:GroupCheckPartyStrip({players[3]},ctx,'party')
local pItem; for _,item in ipairs(eG2) do if item.effect.key=='paladin' then pItem=item end end
assert(pItem and pItem.confirmed and pItem.lowRank,'L1 Devotion Aura low rank with L60 Paladin')
-- Concentration Aura (single-rank) is never flagged low rank; trained Battle Shout R6 (11551, L52) is covered!
auras.raid1={}; aura('raid1',11551,'Battle Shout')
auras.raid3={}; aura('raid3',19746,'Concentration Aura'); auras.raid3[1].sourceUnit='raid3'
_,players,ctx=B:ReadGroupCheck()
eRaid=B:GroupCheckPartyStrip(players,ctx,'raid')
for _,item in ipairs(eRaid) do if item.effect.key=='shout' then assert(not item.lowRank,'Trained R6 Shout covered without AQ20 book') end end
eG2=B:GroupCheckPartyStrip({players[3]},ctx,'party')
for _,item in ipairs(eG2) do if item.effect.key=='paladin' then assert(not item.lowRank,'Concentration Aura never low rank') end end
-- L60 Hunter casting Trueshot R3 (19506) IS flagged low rank in raid!
UnitLevel=function() return 60 end
_,players,ctx=B:ReadGroupCheck()
eRaid=B:GroupCheckPartyStrip(players,ctx,'raid')
for _,item in ipairs(eRaid) do if item.effect.key=='trueshot' then assert(item.lowRank,'L60 Hunter casting R3 Trueshot is low rank') end end
""")

test('Group check strip tooltip, window row and localized outgoing chat report handle low-rank Blessings', RAID + """
noConsumables()
assert(B:SetChatLanguagePreference('enUS'))
UnitName=function(u) return u=='raid1' and 'Alder' or u=='raid2' and 'Mira' or 'Lyra','Vale' end
UnitClass=function(u) return u=='raid1' and 'PALADIN' or 'WARRIOR', u=='raid1' and 'PALADIN' or 'WARRIOR' end
UnitLevel=function() return 60 end
aura('raid1',19854,'Blessing of Wisdom')
aura('raid2',19838,'Blessing of Might')
aura('raid3',19740,'Blessing of Might')
local _,players,ctx=B:ReadGroupCheck()
local lines=B:GroupCheckReportLines(players,ctx)
assert(lines[1]=='[BuffTap] Low rank Blessings: Lyra (Might)', tostring(lines[1]))
-- With chat language set to addon language (frFR), outgoing report uses French blessings and low-rank wording
assert(B:SetChatLanguagePreference('addon'))
_,players,ctx=B:ReadGroupCheck()
lines=B:GroupCheckReportLines(players,ctx)
assert(lines[1]=='[BuffTap] Bénédictions de rang inférieur : Lyra (Puissance)', tostring(lines[1]))
-- Window row and strip chip reflect low-rank blessing in UI locale and clear once upgraded
B:OpenGroupCheck(); B:UpdateGroupCheckStrip()
local f=B.coverageFrame
assert(f.headCount:GetText()==B:Text('Gaps'))
local rowText=f.buffRows[1] and f.buffRows[1].listText or ''
assert(rowText:find('Lyra',1,true) and rowText:find(B:Text('Low rank: %s'):format(B:Text('Might')),1,true), rowText)
auras.raid3={}; aura('raid3',25782,'Greater Blessing of Might'); f.dirty.raid3=true; B:RefreshGroupCheckDirty()
assert(not f.players[3].lowRank and #f.players[3].missing==0)
""", locale='frFR')

test('Blood Pact only flags a lower rank when a stronger rank is seen in the same subgroup', RAID + """
noConsumables()
UnitClass=function(u) return 'Warlock','WARLOCK' end
UnitLevel=function() return 60 end
aura('raid1',6307,'Blood Pact')
local _,players,ctx=B:ReadGroupCheck()
local e=B:GroupCheckPartyStrip({players[1]},ctx,'party')
for _,item in ipairs(e) do if item.effect.key=='pact' then assert(not item.lowRank,'No unverified Blood Pact low rank') end end
aura('raid3',11767,'Blood Pact')
_,players,ctx=B:ReadGroupCheck()
assert(not players[1].partyLowRank,'Other raid subgroup cannot supply Blood Pact')
aura('raid2',11767,'Blood Pact')
_,players,ctx=B:ReadGroupCheck()
e=B:GroupCheckPartyStrip({players[1]},ctx,'party')
local found=false
for _,item in ipairs(e) do if item.effect.key=='pact' then found=true; assert(item.lowRank,'Verified stronger Blood Pact marks R1 low rank') end end
assert(found)
""")

test('Paladin aura rank evidence stays within its own subgroup', RAID + """
noConsumables()
UnitClass=function() return 'Paladin','PALADIN' end
UnitLevel=function(u) return u=='raid3' and 20 or 60 end
aura('raid1',10293,'Devotion Aura'); auras.raid1[1].sourceUnit='raid1'
aura('raid3',465,'Devotion Aura'); auras.raid3[1].sourceUnit='raid3'
local _,players=B:ReadGroupCheck()
assert(not players[3].partyLowRank)
""")

test('A rank-only party gap prevents an everyone-covered ready check and clears after an upgrade', RAID + """
noConsumables()
UnitClass=function() return 'Warrior','WARRIOR' end
UnitIsGroupLeader=function() return true end
B.db.groupCheckReadyCheck=true
aura('raid1',6673,'Battle Shout')
assert(B:GroupCheckReadyCheck()==true)
local strip=B.groupCheckStrip
assert(strip and strip:IsShown() and strip.chips[1].gap.column.key=='shout')
auras.raid1={}; aura('raid1',11551,'Battle Shout')
assert(B:UpdateGroupCheckStrip(true)==false and strip.coveredShown)
-- A later read with no active effect must not inherit the previous all-clear.
auras.raid1={}
assert(B:UpdateGroupCheckStrip(true)==nil and not strip:IsShown())
""")

test('Losing the only rank-only effect is not evidence of an upgrade', RAID + """
noConsumables()
UnitClass=function() return 'Warrior','WARRIOR' end
aura('raid1',6673,'Battle Shout')
assert(B:UpdateGroupCheckStrip(true)==true)
auras.raid1={}
assert(B:UpdateGroupCheckStrip(true)==nil and not B.groupCheckStrip:IsShown())
""")

test('A max-level priest must be verified to have Divine Spirit before seeding trained ranks', RAID + """
noConsumables()
UnitClass=function(u) local c=u=='raid3' and 'MAGE' or 'PRIEST'; return c,c end
UnitLevel=function(u) return u=='raid2' and 30 or 60 end
for i=1,3 do
  local unit='raid'..i
  aura(unit,10938,'Power Word: Fortitude')
  aura(unit,14752,'Divine Spirit'); auras[unit][2].sourceUnit='raid2'
end
local _,players,ctx=B:ReadGroupCheck()
assert(ctx.providers.spiritSeen and not gapKeys(players[3]).spirit)
auras.raid1[2].sourceUnit='raid1'
_,players=B:ReadGroupCheck()
assert(players[3].lowRank and players[3].lowRank.spirit)
""")

test('Missed training, unknown aura IDs, incomplete scans and BG self mode never trigger false rank upgrades', """
playerClass='PALADIN'; spells={}; book={}
UnitLevel=function() return 60 end
BuffTap.db.buffs={bom=true,devotion=false}
spell(19740,'Blessing of Might',4); spell(19834,'Blessing of Might',12)
-- Missed training: only knows R2 (L12), active R2 or R3 is never upgraded
auras.player={}; aura('player',19834,'Blessing of Might')
refresh(); assert(not BuffTap.action,'Equal known R2 never upgrades')
auras.player={}; aura('player',19835,'Blessing of Might')
refresh(); assert(not BuffTap.action,'Higher R3 never downgraded')
-- Unknown spell ID with matching name never triggers rank upgrade
auras.player={}; aura('player',999999,'Blessing of Might')
refresh(); assert(not BuffTap.action,'Unknown ID never triggers rank upgrade')
-- Incomplete aura batch fails closed
auras.player={}; aura('player',19740,'Blessing of Might')
local old=C_UnitAuras.GetAuraDataByIndex
C_UnitAuras.GetAuraDataByIndex=function(u,i,f) if u=='player' and i==2 then return {secret=true} end; return old(u,i,f) end
refresh(); assert(not BuffTap.action,'Incomplete aura scan blocks rank upgrade')
""")

test('Blood Pact outgoing chat follows English preference on a non-English client', RAID + """
noConsumables()
UnitName=function(u) return u=='raid1' and 'Alder' or u=='raid2' and 'Mira' or 'Lyra','Vale' end
UnitClass=function() return 'Warlock','WARLOCK' end
local oldName=C_Spell.GetSpellName
C_Spell.GetSpellName=function(id) if id==6307 then return 'Pacte de sang' end; return oldName(id) end
aura('raid1',6307,'Pacte de sang'); aura('raid2',11767,'Pacte de sang')
assert(B:SetChatLanguagePreference('enUS'))
local _,players,ctx=B:ReadGroupCheck()
local lines=B:GroupCheckReportLines(players,ctx)
assert(lines[1]=='[BuffTap] Low rank Blood Pact: Alder', tostring(lines[1]))
assert(B:SetChatLanguagePreference('addon'))
_,players,ctx=B:ReadGroupCheck()
lines=B:GroupCheckReportLines(players,ctx)
assert(lines[1]=='[BuffTap] Pacte de sang de rang inférieur : Alder', tostring(lines[1]))
""", locale='frFR')

test('Strip label, raid group cells, and party view header switch from Missing to Gaps for rank-only gaps', RAID + """
noConsumables()
UnitClass=function() return 'Warrior','WARRIOR' end
-- Rank-only low Battle Shout in raid: strip says Gaps and raid cell says '1 gaps' (not '1 missing')
aura('raid1',6673,'Battle Shout')
B:UpdateGroupCheckStrip(true)
local strip=B.groupCheckStrip
assert(strip and strip:IsShown() and strip.label:GetText()==B:Text('Gaps'), tostring(strip and strip.label:GetText()))
assert(#strip.chips==13,'strip has capacity for all 12 gap columns plus Not checked')
B:OpenGroupCheck()
local f=B.coverageFrame
assert(f.cells[1].count:GetText()==B:Text('%d gaps'):format(1), tostring(f.cells[1].count:GetText()))
-- Party view with only missing Fortitude says Missing; with low-rank Fortitude says Gaps
IsInRaid=function() return false end; IsInInstance=function() return true,'party' end
UnitClass=function(u) return u=='player' and 'PRIEST' or 'WARRIOR', u=='player' and 'PRIEST' or 'WARRIOR' end
spell(10938,'Power Word: Fortitude',60)
auras.player={}; auras.party1={}; auras.party2={}
B:RefreshGroupCheck()
assert(f.headMissing:GetText()==B:Text('Missing'), tostring(f.headMissing:GetText()))
aura('player',10938,'Power Word: Fortitude'); aura('party1',1243,'Power Word: Fortitude'); aura('party2',10938,'Power Word: Fortitude')
B:RefreshGroupCheck()
assert(f.headMissing:GetText()==B:Text('Gaps'), tostring(f.headMissing:GetText()))
""")

test('Solo group preference upgrades with a strictly stronger group spell, revalidates on click, and handles missing single rank', """
playerClass='PRIEST'; spells={}; book={}
BuffTap.db.soloGroupVersion='group'; BuffTap.db.buffs={fort=true,pof=true,['inner-fire']=false,spirit=false}
IsInGroup=function() return false end; IsInRaid=function() return false end; GetNumSubgroupMembers=function() return 0 end
-- Learned Fort R5 (L48) + stronger Prayer R2 (L60): solo preference upgrades active Fort R5 with Prayer R2
spell(10937,'Power Word: Fortitude',48); spell(21564,'Prayer of Fortitude',60)
auras.player={}; aura('player',10937,'Power Word: Fortitude')
refresh()
assert(BuffTap.action and BuffTap.action.id==21564 and BuffTap.action.soloVersion and BuffTap.action.needState=='rank upgrade')
-- Click-time revalidation cancels if covered by Fort R6 before click
auras.player={}; aura('player',10938,'Power Word: Fortitude')
BuffTap.button.scripts.PreClick(nil,'LeftButton',true)
assert(not BuffTap.action and not BuffTap.button.attrs.spell,'Solo group upgrade cancels when covered before click')
-- Once Fort R6 (L60) is also known (equal tier), free single-target Fort R6 wins over reagent Prayer R2
spell(10938,'Power Word: Fortitude',60)
auras.player={}; aura('player',10937,'Power Word: Fortitude')
refresh()
assert(BuffTap.action and BuffTap.action.id==10938 and not BuffTap.action.groupCast and BuffTap.action.needState=='rank upgrade')
-- Even if no single-target Fortitude rank is known, SoloGroupAction reads player auras and upgrades Fort R5 via Prayer R2
spells={}; book={}; spell(21564,'Prayer of Fortitude',60)
BuffTap.resolveCache=nil; BuffTap.rankChoiceCache=nil
auras.player={}; aura('player',10937,'Power Word: Fortitude')
refresh()
assert(BuffTap.action and BuffTap.action.id==21564 and BuffTap.action.soloVersion and BuffTap.action.needState=='rank upgrade')
""")

STRONGER_PARTY = """
local B=BuffTap
playerClass='PRIEST'; spells={}; book={}
UnitLevel=function() return 60 end
IsInInstance=function() return true,'party' end
B.db.group=true; B.db.smartGroup=false; B.db.buffs={fort=true}
spell(10937,'Power Word: Fortitude',48)
for _,unit in ipairs({'player','party1','party2'}) do
  aura(unit,10938,'Power Word: Fortitude',900,1800)
end
"""

test('Stronger party aura defers a weaker reminder until expiration', STRONGER_PARTY + """
auras.party1={}
aura('party1',10938,'Power Word: Fortitude',10,1800)
refresh(); assert(not B.action)
advance(10.3)
assert(B.action and B.action.target=='party1' and B.action.id==10937)
""")

test('Paired stronger Prayer can be removed early and equal rank keeps its refresh', STRONGER_PARTY + """
auras.party1={}
aura('party1',21564,'Prayer of Fortitude',10,3600)
refresh(); assert(not B.action)
auras.party1={}
B.events.scripts.OnEvent(nil,'UNIT_AURA','party1')
advance(.3)
assert(B.action and B.action.target=='party1')
aura('party1',10937,'Power Word: Fortitude',10,1800)
refresh(); assert(B.action and B.action.target=='party1' and B.action.needState=='expiring')
""")

test('Unreadable stronger party rejection retries that spell without the optional helper', STRONGER_PARTY + """
assert(not B.db.helperBounce)
refresh()
auras.party1={}; auras.party2={}
refresh(); assert(B.action and B.action.target=='party1')
local action=B.action
B.button.scripts.PreClick(nil,'LeftButton',true)
assert(B.button.attrs.spell==action.id)
local event=B.events.scripts.OnEvent
SPELL_FAILED_AURA_BOUNCED='Stronger effect'
event(nil,'UI_ERROR_MESSAGE',1,SPELL_FAILED_AURA_BOUNCED)
assert(not B:CastRetryBlocked(action))
event(nil,'UNIT_SPELLCAST_FAILED','player','cast',action.id)
advance(.3)
assert(B:CastRetryBlocked(action) and B.action and B.action.target=='party2')
assert(not B:CastRetryBlocked({id=1243,target='party1',targetGUID=action.targetGUID}))
advance(10.3)
assert(not B:CastRetryBlocked(action) and B.action and B.action.target=='party1')
""")

test('Stronger aura discovered after a party rejection resumes as soon as it disappears', STRONGER_PARTY + """
auras.party1={}
refresh(); assert(B.action and B.action.target=='party1')
local action=B.action
B.button.scripts.PreClick(nil,'LeftButton',true)
aura('party1',10938,'Power Word: Fortitude',90,1800)
local event=B.events.scripts.OnEvent
SPELL_FAILED_AURA_BOUNCED='Stronger effect'
event(nil,'UNIT_SPELLCAST_FAILED','player','cast',action.id)
event(nil,'UI_ERROR_MESSAGE',1,SPELL_FAILED_AURA_BOUNCED)
advance(.3)
assert(not B.action and not B:CastRetryBlocked(action))
auras.party1={}
event(nil,'UNIT_AURA','party1')
advance(.3)
assert(B.action and B.action.target=='party1')
""")

test('An expiring stronger party buff can count only for a group spell that matches it', STRONGER_PARTY + """
B.db.smartGroup=true; B.db.groupNeed=2; B.db.buffs.pof=true
spell(21562,'Prayer of Fortitude',48); bags[17028]=20
auras.party1={}; auras.party2={}
aura('party1',10938,'Power Word: Fortitude',20,1800)
aura('party2',10938,'Power Word: Fortitude',20,1800)
refresh(); assert(not B.action,'Weaker Prayer and weaker singles both wait')
spell(21564,'Prayer of Fortitude',60)
refresh()
assert(B.action and B.action.groupCast and B.action.id==21564 and B.action.groupCount==2,'Matching Prayer can refresh both')
""")
