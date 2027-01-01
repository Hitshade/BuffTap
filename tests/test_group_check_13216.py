from test_bufftap import test,ROOT
RECORD=(ROOT/'tests/nearby_preview_record.lua').read_text(encoding='utf-8-sig')

PARTY = """
local B=BuffTap
B.db.helperCoverage=true
IsInGroup=function() return true end
IsInInstance=function() return true,'party' end
UnitName=function(u) return u=='player' and 'Tester' or u=='party1' and 'Mira' or 'Lyra','Vale' end
UnitClass=function(u)
  local class=u=='party1' and 'MAGE' or u=='party2' and 'PRIEST' or 'DRUID'
  return class,class
end
local function noConsumables() B.db.groupCheckChecks={food=false,flask=false,elixirs=false} end
local function gapKeys(p) local t={} for _,g in ipairs(p.missing) do t[g.key]=true end return t end
"""

RAID = PARTY + """
IsInRaid=function() return true end
GetNumGroupMembers=function() return 3 end
GetRaidRosterInfo=function(i) return 'Name',0,i==3 and 2 or 1 end
UnitExists=function() return true end
"""

test('Raid details refresh the correct raid row on a player-only aura event', RAID+"""
noConsumables()
UnitGUID=function(u) return u=='player' and 'raid1' or u end
UnitClass=function() return 'Priest','PRIEST' end
B:OpenGroupCheck(); local f=B.coverageFrame
assert(gapKeys(f.players[1]).fort)
aura('raid1',10938,'Power Word: Fortitude'); f.dirty.player=true; B:RefreshGroupCheckDirty()
assert(not gapKeys(f.players[1]).fort and gapKeys(f.players[2]).fort)
""")

test('Max-level raid expects full Fortitude and reports low rank separately from missing', RAID+"""
noConsumables()
IsInInstance=function() return true,'raid' end
UnitClass=function(u) return 'Priest','PRIEST' end
UnitLevel=function() return 60 end
B.db.chatLanguage='enUS'
aura('raid1',1243,'Power Word: Fortitude')
aura('raid2',21564,'Prayer of Fortitude')
local _,players,ctx=B:ReadGroupCheck()
assert(players[1].lowRank.fort and gapKeys(players[1]).fort)
assert(not gapKeys(players[2]).fort and gapKeys(players[3]).fort and not players[3].lowRank)
local lines=table.concat(B:GroupCheckReportLines(players,ctx),'\\n')
assert(lines:find('[BuffTap] Low rank Power Word: Fortitude: Lyra',1,true),lines)
assert(lines:find('[BuffTap] Missing Power Word: Fortitude: Lyra Vale',1,true),lines)
B:OpenGroupCheck()
local frame=B.coverageFrame
assert(frame.players[1].lowRank.fort)
aura('raid1',10938,'Power Word: Fortitude'); frame.dirty.raid1=true; B:RefreshGroupCheckDirty()
assert(not gapKeys(frame.players[1]).fort)
auras.raid1={}; aura('raid1',21562,'Prayer of Fortitude')
_,players,ctx=B:ReadGroupCheck(); assert(players[1].lowRank.fort)
""")

test('Dungeon checks use a verified group rank and respect a low-level recipient', PARTY+"""
noConsumables()
UnitLevel=function(u) return u=='party1' and 5 or 60 end
aura('player',1243,'Power Word: Fortitude'); aura('party1',1243,'Power Word: Fortitude')
local _,players=B:ReadGroupCheck(); assert(not players[1].lowRank)
aura('party2',21564,'Prayer of Fortitude'); auras.party2[1].sourceUnit='party2'
_,players=B:ReadGroupCheck(); assert(players[1].lowRank.fort and not gapKeys(players[2]).fort)
IsInInstance=function() return false,'none' end
_,players=B:ReadGroupCheck(); assert(not players[1].lowRank and not gapKeys(players[1]).fort)
""")

test('Blessing details follow the outgoing message language rather than the options language', PARTY+"""
B.db.chatLanguage='enUS'
local players={{name='Cora',missing={{key='blessing'}},blessings={need=2,have=0,missing={'wisdom','kings'}}}}
local context={columns={{key='blessing',name=B:Text('Blessings'),chatName='Blessings'}}}
assert(B:GroupCheckReportLines(players,context)[1]=='[BuffTap] Missing Blessings: Cora (Wisdom, Kings)')
assert(B.GroupCheckBlessingMissingText(players[1].blessings)=='Sagesse, Rois')
players[1].blessings.have=1
assert(B:GroupCheckReportLines(players,context)[1]=='[BuffTap] Missing Blessings: Cora (1 of Wisdom/Kings)')
""",locale='frFR')

test('Dead Priests still count toward group buffs without claiming their own auras were checked', PARTY+"""
UnitClass=function(u) return 'Priest',u=='party2' and 'MAGE' or 'PRIEST' end
UnitLevel=function() return 60 end
local offline=false; UnitIsDeadOrGhost=function(u) return u~='party2' end
UnitIsConnected=function(u) return u=='party2' or not offline end
local _,players,ctx=B:ReadGroupCheck()
assert(players[1].state=='Dead' and #players[1].missing==0 and players[2].state=='Dead')
assert(gapKeys(players[3]).fort and not players[3].eligible.spirit)
spell(14752,'Divine Spirit')
_,players,ctx=B:ReadGroupCheck()
assert(ctx.providers.spiritSeen and gapKeys(players[3]).spirit)
local n=0; for _,entry in ipairs(ctx.tracked) do if entry.def.key=='spirit' then n=n+1 end end; assert(n==1)
offline=true; _,players,ctx=B:ReadGroupCheck()
assert(players[1].state=='Offline' and not players[3].eligible.fort and not players[3].eligible.spirit)
""")

test('Open Group check refreshes range and life status without aura or roster events', PARTY + """
noConsumables()
local visible,dead=false,false
UnitIsVisible=function(unit) return unit~='party1' or visible end
UnitIsDeadOrGhost=function(unit) return unit=='party1' and dead end
B:OpenGroupCheck()
local f=B.coverageFrame
assert(f.players[2].state=='Out of range' and not gapKeys(f.players[1]).ai)
visible=true; advance(1.1)
assert(f.players[2].state==nil and gapKeys(f.players[1]).ai)
dead=true; advance(1.1)
assert(f.players[2].state=='Dead' and #f.players[2].missing==0 and gapKeys(f.players[1]).ai)
dead=false; advance(1.1)
assert(f.players[2].state==nil and gapKeys(f.players[1]).ai)
visible=false
f.scripts.OnEvent(f,'UNIT_AURA','party1')
advance(.6)
assert(f.players[2].state=='Out of range' and #f.players[2].missing==0)
f:Hide()
assert(not B.timers['group-check-availability'])
""")

test('Raid coverage distinguishes unavailable subgroups and checks that do not apply', RAID + """
noConsumables()
UnitClass=function(unit)
  local class=unit=='raid1' and 'MAGE' or unit=='raid2' and 'MAGE' or 'WARRIOR'
  return class,class
end
aura('raid1',1459,'Arcane Intellect')
local hidden={raid2=true,raid3=true}
UnitIsVisible=function(unit) return not hidden[unit] end
B:OpenGroupCheck()
local f=B.coverageFrame
assert(f.cells[1].count:GetText()==B:Text('Unavailable'))
assert(f.cells[2].count:GetText()==B:Text('Unavailable'))
f.cells[2].scripts.OnClick(f.cells[2])
assert(f.everyone:GetText()==B:Text('%d unavailable'):format(1))
f.cells[1].scripts.OnClick(f.cells[1])
assert(f.everyone:GetText()==B:Text('%d unavailable'):format(1))
hidden.raid2=false; hidden.raid3=false
aura('raid2',1459,'Arcane Intellect')
B:RefreshGroupCheck()
assert(f.cells[1].count:GetText()==B:Text('OK'))
f.cells[2].scripts.OnClick(f.cells[2])
assert(f.everyone:GetText()==B:Text('No applicable checks'))
assert(f.cells[2].count:GetText()~=B:Text('OK'))
""")

test('Group check works independently of group casting and recognizes group-rank effects', PARTY + """
B.db.group=false; noConsumables(); B.db.groupCheckAuto='all'
aura('player',23028,'Arcane Brilliance'); aura('player',21562,'Prayer of Fortitude')
aura('player',21850,'Gift of the Wild'); aura('player',976,'Shadow Protection')
local mode,players=B:ReadGroupCheck()
assert(mode=='party' and #players==3)
assert(#players[1].missing==0 and #players[1].active==4)
assert(#players[2].missing==3 and players[2].name=='Mira Vale')
-- 1.34: automatic opening is the quick strip, after a settle delay, and never the full window.
B:GroupCheckRosterChanged(); assert(not (B.groupCheckStrip and B.groupCheckStrip:IsShown()))
advance(4.1); local s=B.groupCheckStrip
assert(s and s:IsShown() and not (B.coverageFrame and B.coverageFrame:IsShown()))
s.scripts.OnEvent(nil,'UNIT_AURA','party2')
advance(.6); assert(#s.players==3)
""")

test('Parties do not open automatically unless parties are chosen', PARTY + """
B.db.groupCheckAuto='raid'
B:GroupCheckRosterChanged(); advance(4.1); assert(not (B.groupCheckStrip and B.groupCheckStrip:IsShown()))
B.db.groupCheckAuto='all'; B:GroupCheckRosterChanged(); advance(4.1)
assert(B.groupCheckStrip:IsShown() and not (B.coverageFrame and B.coverageFrame:IsShown()))
""")

test('Out of range, offline, dead and unreadable members produce no missing claims', PARTY + """
UnitIsVisible=function(u) return u~='party1' end
UnitIsDeadOrGhost=function(u) return u=='party2' end
local _,players=B:ReadGroupCheck()
assert(players[2].state=='Out of range' and #players[2].missing==0)
assert(players[3].state=='Dead' and #players[3].missing==0)
UnitIsConnected=function(u) return u~='party1' end
C_UnitAuras.GetAuraDataByIndex=function() error('restricted') end
_,players=B:ReadGroupCheck()
assert(players[2].state=='Offline' and players[1].state=='Unreadable' and #players[1].missing==0)
""")

test('Visible effects survive a partial scan but missing checks remain unreadable', PARTY + """
C_UnitAuras.GetUnitAuras=function()
  return {{spellId=976,name='Shadow Protection',icon=136121},{secret=true}}
end
local _,players=B:ReadGroupCheck()
assert(players[1].state=='Unreadable' and #players[1].missing==0)
assert(players[1].active[1].icon==136121)
""")

test('A greater blessing satisfies coverage without requiring Kings', PARTY + """
noConsumables()
UnitLevel=function() return 60 end
UnitClass=function(u) local c=u=='player' and 'PALADIN' or 'WARRIOR'; return c,c end
for _,u in ipairs({'player','party1','party2'}) do aura(u,25782,'Greater Blessing of Might') end
local _,players=B:ReadGroupCheck()
for _,p in ipairs(players) do assert(#p.missing==0 and #p.active==1 and p.blessings.have==1 and p.blessings.need==1) end
""")

test('Blessings: only Might, Wisdom and Kings count, one per paladin, named when missing', PARTY + """
noConsumables()
UnitLevel=function() return 60 end
UnitClass=function(u) local c=u=='party2' and 'WARRIOR' or 'PALADIN'; return c,c end
-- Two paladins, no Kings seen: a paladin can use Might and Wisdom (need 2), a warrior only Might (need 1).
-- Light and Salvation are not blessings in Forever and never count.
aura('player',19979,'Blessing of Light'); aura('player',25782,'Greater Blessing of Might')
aura('party1',1038,'Salvation'); aura('party1',25782,'Greater Blessing of Might')
aura('party2',25890,'Greater Blessing of Light')
local _,players,ctx=B:ReadGroupCheck()
assert(ctx.providers.paladins==2 and not ctx.providers.kingsSeen)
-- Class buffs (with Blessings) are always checked; an old saved "off" is ignored.
B.db.groupCheckChecks.buffs=false; local _,on=B:ReadGroupCheck(); assert(gapKeys(on[2]).blessing); B.db.groupCheckChecks.buffs=nil
assert(gapKeys(players[1]).blessing and players[1].blessings.have==1 and players[1].blessings.need==2,'Light is not a blessing')
assert(gapKeys(players[2]).blessing and players[2].blessings.have==1,'Salvation is not a blessing')
assert(gapKeys(players[3]).blessing and players[3].blessings.need==1 and players[3].blessings.have==0)
local lines=B:GroupCheckReportLines(players,ctx)
assert(lines[1]:find('Mira (Wisdom)',1,true) and lines[1]:find('Lyra (Might)',1,true), lines[1])
-- Kings seen on anyone raises what everyone should carry, after one re-read.
aura('party2',20217,'Blessing of Kings')
_,players,ctx=B:ReadGroupCheck()
assert(ctx.providers.kingsSeen and players[3].blessings.have==1 and players[3].blessings.need==2)
assert(B.GroupCheckBlessingMissingText(players[3].blessings)=='Might')
assert(B.GroupCheckBlessingMissingText(players[1].blessings)==B:Text('%d of %s'):format(1,'Wisdom/Kings'))
""")

test('Blessings that do not suit the class do not count', PARTY + """
noConsumables()
UnitLevel=function() return 60 end
UnitClass=function(u) local c=u=='party2' and 'MAGE' or 'PALADIN'; return c,c end
aura('player',20217,'Blessing of Kings')
-- Might is wasted on a mage: Might plus Wisdom is still one of the two blessings a mage should carry.
aura('party2',25782,'Greater Blessing of Might'); aura('party2',25894,'Greater Blessing of Wisdom')
local _,players=B:ReadGroupCheck()
local b=players[3].blessings
assert(b.need==2 and b.have==1 and gapKeys(players[3]).blessing)
assert(B.GroupCheckBlessingMissingText(b)=='Kings')
""")

test('Check pills choose which gaps are reported', PARTY + """
local _,players=B:ReadGroupCheck()
local k=gapKeys(players[2]); assert(k.food and k.elixir and not k.flask and k.fort)
B:SetGroupCheckCheck('buffs',false); B:SetGroupCheckCheck('flask',true); B:SetGroupCheckCheck('food',false)
_,players=B:ReadGroupCheck()
-- 1.34: only consumables are optional; class buffs stay checked.
k=gapKeys(players[2]); assert(k.flask and k.elixir and not k.food and k.fort)
assert(B.db.groupCheckChecks.flask==true and B:GroupCheckChecks().buffs==true and B.db.groupCheckChecks.buffs==nil)
""")

test('Any supported elixir counts, not only Elixir of Ferocity', PARTY + """
local family=B.ElixirFamilies[1]; assert(family and family.auraSpellIDs and family.auraSpellIDs[1])
aura('player',family.auraSpellIDs[1],'Localized elixir')
local _,players=B:ReadGroupCheck()
assert(not gapKeys(players[1]).elixir and gapKeys(players[2]).elixir)
""")

test('Readable food and flask use the effect catalog', PARTY + """
B:SetGroupCheckCheck('flask',true)
aura('player',1249520,'Localized food'); aura('player',17628,'Localized flask')
local _,players=B:ReadGroupCheck()
local k=gapKeys(players[1]); assert(not k.food and not k.flask and k.elixir)
""")

test('Solo Group check page opens only the embedded sample', """
local B=BuffTap
B.version='1.34.0' -- stable builds; betas open the sample party instead
GetNumSubgroupMembers=function() return 0 end
prints={}
B:Options()
local p=B.options.checkPage
B.options.selectTab(18)
B.ReportGroupCheck=function() error('sample sent a report') end
p.groupCheckOpen.scripts.OnClick()
assert(not B.coverageFrame and not B.groupCheckStrip and p.detail and p.sample.shown)
local s=p.sample
assert(s~=B.coverageFrame and s.mode=='raid' and s.sectionBuffs.shown)
assert(s.buffRows[1].column.key=='fort' and s.buffRows[1].listText=='Kest G1, Mira G1, Lyra G2')
assert(not s.buffRows[1].scripts.OnClick and not s.report and not p.examples[1].shown)
p.quick.scripts.OnClick()
assert(not p.detail and not p.sample.shown and p.examples[1].shown and p.missing.shown)
p.details.scripts.OnClick()
assert(p.detail and not p.missing.shown and not B.coverageFrame)
for i,key in ipairs({'food','flask','elixirs'}) do
 for _,on in ipairs({true,false}) do
  p[key]:SetChecked(on); p[key].scripts.OnClick(p[key])
  local found=false
  for _,row in ipairs(s.buffRows) do if row.shown and row.column.check==key then found=true end end
  assert(B:GroupCheckChecks()[key]==on and found==on)
  p.quick.scripts.OnClick()
  assert(p.examples[i+2].shown==on and not s.shown)
  p.details.scripts.OnClick()
 end
end
assert(s.buffRows[1].shown and s.buffRows[2].shown and not s.sectionConsumables.shown and not B.coverageFrame)
assert(not p.classes:IsEnabled() and p.classes:GetChecked())
""")

test('Party view shows one row per member with observed aura icons', PARTY + """
aura('player',1126,'Mark of the Wild')
B:OpenGroupCheck()
local f=B.coverageFrame
assert(f.rows[3].shown and not f.rows[4].shown and f.headActive.shown and not f.buffRows[1].shown)
assert(f.rows[1].name:GetText()==f.players[1].name and f.rows[1].activeIcons[1].shown)
assert(not f.cells[1].shown and not f.raidLabel.shown)
""")

test('No provider, no check: buffs nobody present can cast are never missing', PARTY + """
noConsumables()
UnitClass=function(u) local class=u=='player' and 'WARRIOR' or 'ROGUE'; return class,class end
local _,players,ctx=B:ReadGroupCheck()
for _,p in ipairs(players) do assert(#p.missing==0) end
assert(#B:GroupCheckVisibleColumns(players,ctx)==0)
assert(B:UpdateGroupCheckStrip(true)==nil)
B:OpenGroupCheck(); assert(B.coverageFrame.footer:GetText()=='No applicable checks')
-- An out-of-range mage provides nothing either.
UnitClass=function(u) local class=u=='party1' and 'MAGE' or 'WARRIOR'; return class,class end
UnitLevel=function() return 60 end
UnitIsVisible=function(u) return u~='party1' end
_,players,ctx=B:ReadGroupCheck()
for _,p in ipairs(players) do assert(#p.missing==0) end
UnitIsVisible=function() return true end
_,players,ctx=B:ReadGroupCheck()
local visible=B:GroupCheckVisibleColumns(players,ctx)
assert(#visible==1 and visible[1].column.key=='ai' and visible[1].total==1)
""")

test('Consumables are only checked inside dungeons and raids unless set to everywhere', PARTY + """
IsInInstance=function() return false,'none' end
local _,players=B:ReadGroupCheck()
for _,p in ipairs(players) do local k=gapKeys(p); assert(not k.food and not k.elixir) end
B.db.groupCheckConsumablesEverywhere=true
_,players=B:ReadGroupCheck()
assert(gapKeys(players[2]).food and gapKeys(players[2]).elixir)
""")

test('Report names use first names unless two players share one', PARTY + """
noConsumables()
UnitName=function(u) if u=='player' then return 'Tester','Oak' end return u=='party1' and 'Mira' or 'Mira',u=='party1' and 'Vale' or 'Stone' end
local _,players,ctx=B:ReadGroupCheck()
local lines=B:GroupCheckReportLines(players,ctx)
local all=table.concat(lines,' | ')
assert(all:find('Mira Vale',1,true) and all:find('Mira Stone',1,true))
assert(lines[1]:find(B:ChatText('[BuffTap] Missing %s: %s'):sub(1,10),1,true)==1)
UnitName=function(u) if u=='player' then return 'Tester','Oak' end return u=='party1' and 'Mira' or 'Lyra','Vale' end
_,players,ctx=B:ReadGroupCheck()
all=table.concat(B:GroupCheckReportLines(players,ctx),' | ')
assert(all:find('Mira',1,true) and not all:find('Vale',1,true))
""")

LAYOUT_RAID = RAID + """
GetNumGroupMembers=function() return 40 end
GetRaidRosterInfo=function(i) return 'Name',0,math.ceil(i/5) end
local names={[7]='Lyra Ember',[18]='Reed Hollow',[21]='Hale Briar',[39]='Delia Ford'}
UnitName=function(unit)
  local i=tonumber(unit:match('raid(%d+)'))
  return names[i] or ('Member'..(i or 0))
end
local classes={'WARRIOR','ROGUE','PALADIN','PRIEST','DRUID','WARRIOR','ROGUE','ROGUE','WARRIOR','PALADIN',
  'ROGUE','ROGUE','HUNTER','HUNTER','DRUID','HUNTER','HUNTER','HUNTER','PALADIN','WARRIOR',
  'MAGE','MAGE','MAGE','MAGE','PALADIN','WARLOCK','WARLOCK','PRIEST','MAGE','WARLOCK',
  'PRIEST','PRIEST','DRUID','PALADIN','PRIEST','PRIEST','DRUID','PALADIN','MAGE','WARLOCK'}
UnitClass=function(unit)
  local c=classes[tonumber(unit:match('raid(%d+)')) or 1]
  return c,c
end
UnitLevel=function() return 60 end
UnitIsVisible=function(unit) return unit~='raid21' and unit~='raid39' end
B.db.groupCheckChecks={flask=true}
for i=1,40 do
  local unit='raid'..i
  if i~=7 and i~=18 and i~=34 then aura(unit,21564,'Prayer of Fortitude') end
  if i%2==0 then aura(unit,17628,'Flask of Supreme Power') end
end
aura('raid13',19506,'Trueshot Aura')
aura('raid22',27681,'Prayer of Spirit')
aura('raid37',24907,'Moonkin Aura')
"""

test('Raid view lists who is missing each check, alphabetical with icons', RECORD+LAYOUT_RAID+"""
B:OpenGroupCheck(); local f=B.coverageFrame
assert(f.mode=='raid' and not f.coverage)
assert(f.headCount.shown and f.headCount:GetText()==B:Text('Missing') and f.headWho.shown)
local rows={}
for _,row in ipairs(f.buffRows) do if row.shown then rows[#rows+1]=row end end
assert(#rows>=6)
-- Class buffs first, then consumables, each alphabetical; every row has an icon and a count.
local seenConsumable=false
for i,row in ipairs(rows) do
  assert(row.icon.texture~=nil and tonumber(row.count:GetText())>0)
  if row.column.consumable then seenConsumable=true else assert(not seenConsumable,'buffs before consumables') end
  if i>1 and (rows[i-1].column.consumable==true)==(row.column.consumable==true) then assert(rows[i-1].column.name<row.column.name,'alphabetical') end
end
assert(f.sectionBuffs.shown and f.sectionConsumables.shown)
local function top(widget) return select(5,widget:GetPoint(1)) end
assert(top(f.cells[1])>top(f.sectionBuffs) and top(f.sectionBuffs)>top(rows[1]))
for _,r in ipairs(rows) do
 assert(r.fill.checkCategory==(r.column.consumable and 'item' or 'buff'))
end
local fort,spirit,flask
for _,row in ipairs(rows) do
  if row.column.key=='fort' then fort=row elseif row.column.key=='spirit' then spirit=row elseif row.column.key=='flask' then flask=row end
end
assert(fort and fort.listText:find('Lyra',1,true) and fort.listText:find('G2',1,true) and not fort.listText:find('Ember',1,true))
assert(spirit,'Divine Spirit row in the mocked raid')
-- Long lists collapse until clicked, and collapse again on a second click.
assert(flask and flask.collapsed)
flask.scripts.OnClick(flask); assert(not flask.collapsed and flask.listText:find('G1',1,true))
-- Expanded names sit in fixed columns: every line starts at the same x and columns repeat.
local xs={}
for i,piece in ipairs(flask.pieces) do if piece.shown then local p=piece.__draw.points[#piece.__draw.points]; xs[i]=p[4] end end
local cols=0; for i=2,#xs do if xs[i]==xs[1] then cols=i-1; break end end
assert(cols>=2,'names wrap onto aligned columns')
for i=1,#xs do assert(xs[i]==xs[((i-1)%cols)+1],'column '..i..' aligned') end
-- The same columns in every row: Fortitude's names sit exactly over the Flask columns.
for i,piece in ipairs(fort.pieces) do if piece.shown then local p=piece.__draw.points[#piece.__draw.points]; assert(p[4]==xs[i],'row columns shared') end end
-- Group tags have their own sub-column: every tag in a column shares one x, across rows too.
local tagX={}
for _,row in ipairs({flask,fort}) do for i,piece in ipairs(row.pieces) do if piece.shown then
  local p=piece.tag.__draw.points[#piece.tag.__draw.points]; local c=((i-1)%cols)+1
  assert(piece.tag:GetText():match('^G%d$'))
  if tagX[c] then assert(tagX[c]==p[4],'tag column '..c..' aligned') else tagX[c]=p[4] end
end end end
flask.scripts.OnClick(flask); assert(flask.collapsed)
-- Group cells narrow the rows to that group; the tooltip lists its members.
local cell=f.cells[2]; cell.scripts.OnClick(cell); assert(f.groupFilter==2)
assert(cell.count:GetText():find(B:Text('%d missing'):gsub('%%d',''),1,true))
fort=nil; for _,row in ipairs(f.buffRows) do if row.shown and row.column.key=='fort' then fort=row end end
assert(fort and not fort.listText:find('Reed',1,true) and fort.listText:find('Lyra',1,true))
B:GroupCheckCellTooltip(cell)
cell.scripts.OnClick(cell); assert(f.groupFilter==nil)
-- Group boxes: the count fits, and the aura warning shortens only when it cannot fit beside the icons.
for _,c in ipairs(f.cells) do if c.shown and c.count:GetText()~='' then assert(c.count:GetStringWidth()<=72) end end
-- 1.34: group boxes show only the auras a group has; missing auras are not flagged.
for _,c in ipairs(f.cells) do if c.shown then assert((c.strip.warning:GetText() or '')=='' and #(c.warnings or {})==0) end end
-- Unavailable players are named once in the footer.
assert(f.footer:GetText():find('Hale',1,true) and f.footer:GetText():find('Delia',1,true))
-- Raid-wide effects (Battle Shout, Trueshot, Moonkin) sit on one line; group boxes keep group-only effects.
local keys={}
for _,icon in ipairs(f.raidStrip.icons) do if icon.shown and icon.effect then keys[icon.effect.name]=true end end
assert(f.raidLabel.shown and keys['Battle Shout'] and keys['Trueshot Aura'] and keys['Moonkin Aura'] and not keys['Paladin aura'])
for _,c in ipairs(f.cells) do for _,icon in ipairs(c.strip.icons) do
  assert(not (icon.shown and icon.effect and (icon.effect.name=='Trueshot Aura' or icon.effect.name=='Battle Shout')),'raid-wide effect in a group box')
end end
-- Blessing gaps show how many each player has of how many they should.
local bless; for _,row in ipairs(f.buffRows) do if row.shown and row.column.key=='blessing' then bless=row end end
assert(bless and bless.pieces[1]:GetText():find('%d/%d'))
assert(f:GetHeight()<=480)
""")

test('Complete checks collapse into one Everyone has line', RECORD+LAYOUT_RAID+"""
UnitIsVisible=function() return true end
B:OpenGroupCheck(); local f=B.coverageFrame
for _,entry in ipairs(f.players) do if entry.state==nil then
  local keep={}; for _,gap in ipairs(entry.missing) do if gap.key~='motw' then keep[#keep+1]=gap end end; entry.missing=keep
end end
B:DrawGroupCheck()
for _,row in ipairs(f.buffRows) do assert(not (row.shown and row.column.key=='motw')) end
-- Real icon textures beside each name, never inline icon markup.
assert(f.everyone.shown and not f.everyone:GetText():find('|T',1,true))
local found=false
for _,item in ipairs(f.everyoneItems or {}) do if item.name.shown then assert(item.icon.shown and item.icon.texture); if item.name:GetText()=='Mark of the Wild' then found=true end end end
assert(found)
""")

test('Divine Spirit is only checked once a priest is known to have it, and only on mana users', PARTY + """
noConsumables()
UnitLevel=function() return 60 end
UnitClass=function(u) local class=u=='player' and 'WARRIOR' or u=='party1' and 'PRIEST' or 'MAGE'; return class,class end
local _,players,ctx=B:ReadGroupCheck()
for _,p in ipairs(players) do assert(not p.eligible.spirit) end
aura('party1',27681,'Prayer of Spirit')
_,players,ctx=B:ReadGroupCheck()
assert(ctx.providers.spiritSeen)
assert(not players[1].eligible.spirit,'warriors do not need Spirit')
local k={}; for _,g in ipairs(players[3].missing) do k[g.key]=true end
assert(players[3].eligible.spirit and k.spirit,'the mage is missing Divine Spirit')
assert(not players[2].missing[1] or players[2].missing[1].key~='spirit')
""")

test('Party effects come from makeup, talent effects only when seen', RAID + """
GetNumGroupMembers=function() return 4 end
GetRaidRosterInfo=function(i) return 'Name',0,i<=2 and 1 or 2 end
UnitClass=function(u)
  local class=({raid1='WARRIOR',raid2='HUNTER',raid3='PALADIN',raid4='PRIEST'})[u] or 'MAGE'
  return class,class
end
aura('raid2',19506,'Trueshot Aura')
local _,players,ctx=B:ReadGroupCheck()
local g1={players[1],players[2]}; local g2={players[3],players[4]}
local e1,w1=B:GroupCheckPartyStrip(g1,ctx)
local keys={}; for _,e in ipairs(e1) do keys[e.effect.key]=e.confirmed end
assert(keys.shout==false and keys.trueshot==true and #w1==0)
local e2=B:GroupCheckPartyStrip(g2,ctx)
keys={}; for _,e in ipairs(e2) do keys[e.effect.key]=true end
assert(keys.paladin and not keys.embrace and not keys.shout)
""")

test('Explicit party report rechecks the group and excludes unreadable members', PARTY + """
noConsumables()
local sent={}
SendChatMessage=function(message,channel) sent[#sent+1]={message,channel} end
local original=C_UnitAuras.GetAuraDataByIndex
C_UnitAuras.GetAuraDataByIndex=function(unit,...)
  if unit=='party2' then error('restricted') end
  return original(unit,...)
end
B:OpenGroupCheck(); assert(#sent==0)
aura('party1',1459,'Arcane Intellect')
assert(B:ReportGroupCheck() and #sent==3 and sent[1][2]=='PARTY')
local all=''; for _,e in ipairs(sent) do all=all..e[1]..' | ' end
assert(all:find('Mira',1,true) and not all:find('Vale',1,true) and not all:find('Lyra',1,true))
assert(sent[1][1]:find('[BuffTap] Missing',1,true)==1)
assert(not B:ReportGroupCheck() and #sent==3)
combat=true; advance(11); assert(not B:ReportGroupCheck() and #sent==3)
""")

test('Reports group players by missing effect and stay within chat limits', RAID + """
GetNumGroupMembers=function() return 40 end
GetRaidRosterInfo=function(i) return 'Name',0,math.ceil(i/5) end
UnitName=function(u) return 'Player'..(u:match('%d+') or '0'),'Longsurname' end
local sent={}
SendChatMessage=function(message,channel) sent[#sent+1]={message,channel} end
B:OpenGroupCheck()
local f=B.coverageFrame
assert(f.mode=='raid' and f.players[40].group==8)
assert(B:ReportGroupCheck() and #sent>0 and #sent<=9 and sent[1][2]=='RAID')
assert(sent[1][1]:find('[BuffTap]',1,true)==1 and not sent[1][1]:find('Longsurname',1,true))
for _,entry in ipairs(sent) do assert(#entry[1]<=245) end
""")

test('Aura changes re-read only the changed player', RAID + """
B:OpenGroupCheck(); local f=B.coverageFrame
local reads=0; local original=B.ReadGroupCheckPlayer
B.ReadGroupCheckPlayer=function(self,player,...) reads=reads+1; return original(self,player,...) end
f.scripts.OnEvent(nil,'UNIT_AURA','raid2'); f.scripts.OnEvent(nil,'UNIT_AURA','raid2')
advance(.6); assert(reads==1)
""")

test('Group check closes when combat starts and stays closed', RAID + """
B:OpenGroupCheck(); local f=B.coverageFrame; assert(f:IsShown())
combat=true; B:RefreshGroupCheck(); assert(not f:IsShown())
assert(not B:OpenGroupCheck() and not f:IsShown())
""")

test('Ready check opens only for leaders and assists when opted in', RAID + """
B.db.helperCoverage=false
local events=B.groupCheckEvents
local function strip() return B.groupCheckStrip and B.groupCheckStrip:IsShown() end
events.scripts.OnEvent(nil,'READY_CHECK'); assert(not strip())
B.db.groupCheckReadyCheck=true
UnitIsGroupLeader=function() return false end; UnitIsGroupAssistant=function() return false end
events.scripts.OnEvent(nil,'READY_CHECK'); assert(not strip())
UnitIsGroupAssistant=function() return true end
-- 1.34: a ready check shows the quick strip (even with automatic display off), never the full window.
events.scripts.OnEvent(nil,'READY_CHECK'); assert(strip() and not (B.coverageFrame and B.coverageFrame:IsShown()))
B.groupCheckStrip:Hide()
IsInRaid=function() return false end; GetNumSubgroupMembers=function() return 2 end
events.scripts.OnEvent(nil,'READY_CHECK'); assert(not strip())
UnitIsGroupLeader=function() return true end
events.scripts.OnEvent(nil,'READY_CHECK'); assert(strip())
""")

test('Slash command and Ctrl-click toggle Group check', PARTY + """
SlashCmdList.BUFFTAP('check'); assert(B.coverageFrame:IsShown())
SlashCmdList.BUFFTAP('check'); assert(not B.coverageFrame:IsShown())
IsControlKeyDown=function() return true end
B:SyncBroker(); B.minimapObject.OnClick(nil,'LeftButton')
assert(B.coverageFrame:IsShown() and not (B.options and B.options.shown))
B.minimapObject.OnClick(nil,'LeftButton'); assert(not B.coverageFrame:IsShown())
combat=true; prints={}; assert(not B:ToggleGroupCheck() and not B.coverageFrame:IsShown())
""")

test('Group check page fits the options panel and drives the settings', RECORD+"""
local B=BuffTap
B:Options(); local f=B.options.checkPage
assert(f==B.options.pages[18] and not B.helperWindow.groupCheckOpen)
local function y(o) local p=o.__draw.points[#o.__draw.points]; return p[3] end
local function bottom(c) return y(c)-c.__draw.h end
assert(y(f.stripCard)==bottom(f.filters)-12 and y(f.preview)==bottom(f.autoCard)-12)
assert(bottom(f.preview)>=-790 and f.preview.__draw.w==692)
for _,c in ipairs({f.stripEnabled,f.groupCheckAuto,f.groupCheckReady,B.options.groupCheckEverywhere}) do
  assert(y(c)<=y(f.stripCard) and y(c)-24>=bottom(f.stripCard))
end
assert(not f.groupCheckAuto:IsEnabled())
f.stripEnabled:SetChecked(true); f.stripEnabled.scripts.OnClick(f.stripEnabled)
assert(B.db.helperCoverage and f.groupCheckAuto:IsEnabled())
f.groupCheckReady:SetChecked(true); f.groupCheckReady.scripts.OnClick(f.groupCheckReady); assert(B.db.groupCheckReadyCheck==true)
-- Checks are toggled in the window; the rows and report follow at once.
B:OpenGroupCheck(); local w=B.coverageFrame
-- 1.34: three labelled checkboxes, consumables only; class buffs and auras are always checked.
assert(#w.toggles==3 and w.toggles[1].groupCheckKey=='food' and w.toggles[1]:GetChecked())
local flask=w.toggles[2]; assert(flask.groupCheckKey=='flask' and not flask:GetChecked())
flask:SetChecked(true); flask.scripts.OnClick(flask); assert(B:GroupCheckChecks().flask==true and w.toggles[2]:GetChecked())
local elixirs=w.toggles[3]; elixirs:SetChecked(false); elixirs.scripts.OnClick(elixirs); assert(B:GroupCheckChecks().elixirs==false and not w.toggles[3]:GetChecked())
for _,item in ipairs(w.visible or {}) do assert(item.column.key~='elixir') end
local last=w.toggles[3].__draw.points[#w.toggles[3].__draw.points]; assert(last[2]+20+60<=592-12)
B.db.groupCheckX,B.db.groupCheckY=100,50; f.groupCheckReset.scripts.OnClick(); assert(B.db.groupCheckX==nil and B.db.groupCheckY==nil)
""")

test('Raid summary counts distinct players and a reused row changes color family', RECORD+LAYOUT_RAID+"""
local gradients=0
CreateColor=function(...) return {...} end
B:OpenGroupCheck()
local f=B.coverageFrame
local r=f.buffRows[1]
r.fill.SetGradient=function(_,axis,l,h) assert(axis=='HORIZONTAL'); gradients=gradients+1 end
local fort={key='fort',name='Fortitude',icon=135987}
local food={key='food',name='Food',icon=1,consumable=true}
local p={{name='Mira',class='DRUID',group=1,eligible={fort=true,food=true},missing={fort,food}},
         {name='Finn',class='HUNTER',group=2,eligible={fort=true,food=true},missing={}}}
local ctx={columns={fort,food}}
B:RenderGroupCheck('raid',p,ctx)
assert(f.footer:GetText()==B:Text('%d of %d players with gaps'):format(1,2))
assert(r.fill.checkCategory=='buff')
p[1].missing={food}; B:RenderGroupCheck('raid',p,ctx)
assert(r.fill.checkCategory=='item' and gradients>0)
local before=gradients; B:DrawGroupCheck(); assert(gradients==before)
""")

test('Mark cannot satisfy a food check',PARTY+"B:SetGroupCheckCheck('food',true); aura('party2',1126,'Mark of the Wild'); local _,pl=B:ReadGroupCheck(); assert(gapKeys(pl[3]).food)")
