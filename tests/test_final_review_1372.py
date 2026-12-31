"""1.37.2: fixes from the full review: sliders, chat replies, repeated lookups and unused files."""
import re
from pathlib import Path
from test_bufftap import test

ADDON = Path(__file__).resolve().parent.parent / 'addon' / 'BuffTap'

test('A number typed but not entered does not come back after a drag', """
local B=BuffTap; B.db.friendlyTarget=true; B.db.targetBuffs={motw=true}; B.db.targetBuffSeconds={motw=300}; B:Options()
local r; for _,x in ipairs(B.options.targetRows) do if x.def.key=='motw' then r=x end end
local s=r.threshold; local t,e=s.visualTrack,s.valueEdit; local focus=true
e.HasFocus=function() return focus end; e.ClearFocus=function() if focus then focus=false; e.scripts.OnEditFocusLost(e) end end
IsMouseButtonDown=function() return true end; e:SetText('7'); e.scripts.OnTextChanged(e,true)
t.scripts.OnMouseDown(t,'RightButton'); assert(focus and e.unsaved,'only the left button drags')
t.scripts.OnMouseDown(t,'LeftButton'); assert(not focus and e:GetText()=='5','the field shows the slider again')
t.GetValue=function() return 900 end; t.scripts.OnValueChanged(t,900); t.scripts.OnMouseUp(t,'LeftButton')
assert(B.db.targetBuffSeconds.motw==900 and e:GetText()=='15'); e.scripts.OnEnterPressed(e); assert(B.db.targetBuffSeconds.motw==900)
""")

SAY = """
local B=BuffTap; local lines={}; DEFAULT_CHAT_FRAME={AddMessage=function(_,m) lines[#lines+1]=m end}
local function run(c) lines={}; SlashCmdList.BUFFTAP(c); return table.concat(lines,'\\n') end
"""
test('Unknown commands list every command', SAY + "local out=run('nosuchcommand'); for _,line in ipairs(B.SlashHelp) do assert(out:find(line,1,true),line) end")

def commands():
    code = (ADDON / 'BuffTap.lua').read_text(encoding='utf-8')
    code = code[code.index('SlashCmdList.BUFFTAP=function(text)'):]
    # seconds is the old name of rebuff, lang and groupcheck are short forms, combatprobe is for bug reports.
    found = set(re.findall(r'cmd=="([a-z]+)"', code)) - {'seconds', 'lang', 'groupcheck', 'combatprobe'}
    return sorted(found | {'nearby'})
names = commands()
assert len(names) > 40, names
test('The command list names every command and no other', """
local listed={}; for _,line in ipairs(BuffTap.SlashHelp) do for w in line:gmatch('%a+') do assert(not listed[w],w); listed[w]=true end end
local want={""" + ','.join("'%s'" % n for n in names) + """}
for _,w in ipairs(want) do assert(listed[w],'missing '..w); listed[w]=nil end; assert(next(listed)==nil,tostring(next(listed)))
""")

for loc in ('deDE', 'esES', 'frFR', 'itIT', 'ptBR', 'ruRU', 'koKR', 'zhCN', 'zhTW'):
    test('Chat replies follow the language: ' + loc, SAY + """
B.db.group=true; assert(B.locale=='"""+loc+"""',tostring(B.locale))
local out=run('status'); for _,english in ipairs({'Setup: ','Binding: ','Rebuff default','Friendly target buffing','PvP protection:','Group buffing'}) do assert(not out:find(english,1,true),english) end
for _,c in ipairs({'nosuchcommand','position x','priority','groups x','profile x','language xx'}) do
  out=run(c); assert(out~='',c); for _,english in ipairs({'Usage:','Commands:','Unknown language'}) do assert(not out:find(english,1,true),c..' '..out) end
end
""", locale=loc)
test('Status keeps its English wording and debug keeps the technical lines', SAY + """
local out=run('status'); for _,part in ipairs({'Setup: Now using: ','Rebuff default: ','PvP protection: o','Group buffing: off','Next: Mark of the Wild -> '}) do assert(out:find(part,1,true),part..' | '..out) end
assert(not out:find('ownership unknown',1,true)); out=run('debug'); for _,part in ipairs({'ownership unknown','Reason: ','Solo thanks: ','Client: ','Curated data build: '}) do assert(out:find(part,1,true),part) end
""")

# The lookup for the next cards remembers settled answers. It must find exactly what a full search finds.
QUEUE = """
local B=BuffTap; raid=true; IsInRaid=function() return true end; GetNumGroupMembers=function() return 24 end
UnitExists=function(u) return u=='player' or u=='target' or (tonumber(u:match('^raid(%d+)$')) or 99)<=24 end
UnitName=function(u) return u=='player' and 'Tester' or 'Ally'..u end
UnitGUID=function(u) return 'Player-'..(u=='raid1' and 'player' or u) end; UnitIsUnit=function(a,b) return UnitGUID(a)==UnitGUID(b) end
local CL={'WARRIOR','MAGE','PRIEST','ROGUE','DRUID','PALADIN'}; UnitClass=function(u) local n=tonumber(u:match('%d+')); if u=='player' or n==1 then return 'Class',playerClass or 'DRUID' end; return 'Class',CL[(n or 1)%6+1] end
GetRaidRosterInfo=function(i) return 'Member',0,math.floor((i-1)/5)+1 end
B.db.group=true; B.db.buffQueue=true; B:InvalidateRoster()
local seed=7; local function rnd(n) seed=(seed*16807)%2147483647; return math.floor(seed/2147483647*n)+1 end
local function shape(list) local out={}; for i,e in ipairs(list) do out[i]=e.action.key..'>'..e.action.target..'='..e.action.id..'x'..e.count..tostring(e.atLeast) end; return table.concat(out,' ') end
local engine=B.EngineSelect; local full,passes=false,0
B.EngineSelect=function(self,...) passes=passes+1; if full then self.queueReads=nil; self.queueSettled=nil; self.queueRecipients=nil end; return engine(self,...) end
"""
RANDOM = """
local seen,longest={},0
for round=1,60 do
  auras={}; for i=0,24 do local u=i==0 and 'player' or 'raid'..i; auras[u]={}; for _,s in ipairs(SPELLS) do local r=rnd(4); if r<4 then table.insert(auras[u],{spellId=s[1],name=s[2],duration=1800,expirationTime=now+(r==1 and 5 or 1700),sourceUnit='player',isHelpful=true}) end end end
  local dead='raid'..rnd(24); UnitIsConnected=function(u) return u~=dead end; local pvp='raid'..rnd(24); UnitIsPVP=function(u) return u==pvp end; B.db.pvpProtection=round%2==0
  B:InvalidateAura(); refresh(); local main=B.action
  full=false; local a=shape(B:CollectBuffQueue(main)); local wake,range=B.nextWakeDelay,B.rangeBlocked; full=true; local b=shape(B:CollectBuffQueue(main)); full=false
  assert(a==b,round..'\\n'..a..'\\n'..b); assert(B.nextWakeDelay==wake and B.rangeBlocked==range and B.queueReads==nil and B.queueSettled==nil and B.queueRecipients==nil)
  seen[a]=true; longest=math.max(longest,#a)
end
local n=0; for _ in pairs(seen) do n=n+1 end; assert(n>10 and longest>20,'the rounds must differ: '..n..' '..longest)
"""
test('Next cards are the same as with a full search: Druid', QUEUE + "local SPELLS={{5232,'Mark of the Wild'},{467,'Thorns'}}; B.db.buffClasses={}" + RANDOM)
test('Next cards are the same as with a full search: Priest', """playerClass='PRIEST'; spells={}; book={}; spell(1243,'Power Word: Fortitude',1); spell(14752,'Divine Spirit',30); spell(976,'Shadow Protection',30); UnitLevel=function() return 60 end
""" + QUEUE + "B.db.buffs={fort=true,spirit=true,sp=true}; local SPELLS={{1243,'Power Word: Fortitude'},{14752,'Divine Spirit'},{976,'Shadow Protection'}}" + RANDOM)
test('An unreadable player is asked again in the next pass', QUEUE + """
B:InvalidateAura(); refresh(); local main=B.action; local marks={}
B.EngineSelect=function(self,...) local r=engine(self,...); for b,units in pairs(self.queueSettled or {}) do for u in pairs(units) do marks[u]=true end end; return r end
local get=B.GetAuras; B.GetAuras=function(self,u,...) if u=='raid5' then return nil,'aura scan incomplete' end; return get(self,u,...) end
B:CollectBuffQueue(main); assert(not marks.raid5)
""")

test('A changed item setup is used at once inside a refresh', """
local B=BuffTap; IsInRaid=function() return true end; IsInGroup=function() return true end; B.DetectSituation=function() return 'raid' end
B.db.itemSetups={spec={},consumables={raids={consumablesEnabled=true,consumableFamilies={food=true}}}}
B:BeginItemSetupPass(); assert(B:Preference('consumablesEnabled')==true and B:Preference('consumableFamilies').food==true)
B:SetActiveConsumablesEnabled(false); assert(B:Preference('consumablesEnabled')==false); B:EndItemSetupPass(); assert(B.itemSetupPass==nil and B:Preference('consumablesEnabled')==false)
""")
test('Nearby abilities are only remembered during one redraw', """
local B=BuffTap; B.db.nearbyEnabled=true; refresh(); assert(not B.classListPassActive and not B.refreshClassList and not B.nearbyNeedSettingsChecked)
local a=B:NearbyCapabilities(); assert(a.actions==true and a~=B:NearbyCapabilities(),'fresh outside a redraw')
B.UpdateNearbyWindow=function() error('broken') end; refresh(); assert(not B.classListPassActive and not B.refreshClassList)
playerClass='WARRIOR'; B:InvalidateSituationState(); assert(B:NearbyCapabilities().buffs==false and B:ClassGroupCapabilities().targeted==false)
""")
test('Hidden rows without an order or category do nothing', """
local B=BuffTap; playerClass='PALADIN'; spells={}; book={}
spell(20217,'Blessing of Kings',20); spell(19740,'Blessing of Might',4)
B.db.group=true; B.db.blessingAssignments=true; B.db.blessingClasses={WARRIOR='bom'}; refresh()
B:Options(); local f=B.options; local pick=f.blessingRows[1].pick; pick.scripts.OnClick(pick)
local menu=f.blessingMenu; local row=menu.priorityRows[1]; assert(row and row.toggle and row.down and row.up)
local owner=menu.owner; local writes=0; owner.saveOrder=function() writes=writes+1 end
row.toggle.scripts.OnClick(row.toggle); assert(writes==1); menu.owner=nil
for _,button in ipairs({row.toggle,row.up,row.down}) do button.scripts.OnClick(button) end
assert(writes==1)
B:ChooseConsumable(B:ConsumableFamily('food')); local head=B.itemPicker.rows[1].categoryHeader
head.categoryKey=nil; head.scripts.OnClick(head)
""")

test('Empty and unknown imports leave the current effect alone', """
local B=BuffTap; B.db.effectStyle='bounce'
for _,data in ipairs({'{"shared"={};}','{"shared"={"mystery"=T;};}'}) do
 assert(not B:ImportSettings('BuffTap1:DRUID:'..data)); assert(B.db.effectStyle=='bounce')
end
""")
test('A large blacklist round trips without lifting unrelated table limits', """
local B=BuffTap; local t={}; for i=1,2001 do t['bob '..i]=true end
local ok,n=B:MergeBlacklist('player',t,true); assert(ok and n==2001)
local s=B:ExportSettings(); local list=B:BlacklistStore('player'); list['bob 2001']=nil
assert(B:ImportSettings(s)); assert(B:BlacklistStore('player')['bob 2001'])
assert(not B:ImportSettings((s:gsub('"blockedPlayers"','"unknown"'))))
""")

def used_media():
    code = ''.join(p.read_text(encoding='utf-8') for p in ADDON.rglob('*.lua'))
    for name in ('ModernSquareGlowStrong', 'FxInset', 'FxIconMask'):
        assert name not in code and not list(ADDON.rglob(name + '.tga')), name
    for radius in (4, 5, 6, 8, 10):
        assert (ADDON / 'Media' / f'UIRing{radius}.tga').exists(), radius
used_media()

for mode in ('normal','missing','unreadable','zero'):
 test("Raid PvP protection: "+mode,"""
local B=BuffTap; playerClass='PALADIN'; spells={}; book={}; spell(465,'Devotion Aura',1)
UnitExists=function(u) return u=='player' or u=='raid1' or u=='raid2' or u=='raid3' end
local mode='"""+mode+"""'; IsInRaid=function() return true end; IsInGroup=function() return true end
GetNumGroupMembers=function() return mode=='zero' and 0 or 3 end
GetRaidRosterInfo=function(i) return 'User',0,i==1 and 1 or 2 end
UnitIsUnit=function(a,b) if a==b then return true end; if mode=='unreadable' then return nil end; return mode=='normal' and (a=='raid2' and b=='player' or a=='player' and b=='raid2') end
UnitGUID=function(u) return u=='raid2' and mode~='missing' and 'Player-player' or 'Player-'..u end
UnitIsPVP=function(u) return u=='raid3' end; UnitIsPVPFreeForAll=function() return false end
B:InitDB(); B.db.pvpProtection=true; B.db.buffs.devotion=true; B:ScanBook(); B:InvalidateRoster(); B:InvalidateAura();refresh()
local ok,why=B:PvPActionAllowed({target='player',key='devotion'})
assert(not ok and not B.action and not B.lastError,mode); if mode=='unreadable' then UnitIsPVP=function() return false end; B:InvalidateRoster(); refresh(); assert(B:PvPActionAllowed({target='player',key='devotion'})) end
""")

test('Repeated queue passes reuse complete reads only within one collection',QUEUE+"""
B:InvalidateAura(); refresh(); local main=B.action; local orig=B.GetAuras; local n=0
B.GetAuras=function(...) n=n+1;return orig(...) end
local result=B:CollectBuffQueue(main);local reads=n;n=0;full=true;local ref=B:CollectBuffQueue(main)
assert(shape(result)==shape(ref) and reads<n,reads..' vs '..n)
""")
