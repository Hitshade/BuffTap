from test_bufftap import test, tests
from test_nearby import setup
from test_cleanse import S

N0=setup+S+("local B=BuffTap; B.db.cleanseNearby=true; B.db.sound=true; "
 "played=nil; PlaySoundFile=function(f) played=f; return true end; PlaySound=function(k) played=k; return true end; ")
N=N0+"aura('nameplate1',5232,'Mark of the Wild'); aura('nameplate1',467,'Thorns'); "

test('A Nearby cleanse shows in the Nearby window with its spell icon',N+"debuff('nameplate1',8552,'Curse of Weakness','Curse',60); refresh(); local r=B.nearbyFrame.rows[1]; assert(r.shown and r.action and r.action.source=='cleanse' and r.action.id==2782); assert(r.icons[1].shown and r.icons[1].texture==r.action.icon); assert(r.attrs.type1=='macro' and r.attrs.macrotext:find('Remove Curse',1,true))")
test('Nearby cleanses are silent and keep the main icon hidden',N+"debuff('nameplate1',8552,'Curse of Weakness','Curse',60); refresh(); assert(B.action and B.action.source=='cleanse' and B.action.nearby); assert(B.nearbyQuietAction==true and played==nil)")
test('The keybind cleanse is marked on its Nearby row',N+"debuff('nameplate1',8552,'Curse of Weakness','Curse',60); refresh(); assert(B.nearbyFrame.rows[1].marker.shown)")
test('The cleanse icon edge uses the debuff colour',N+"local e=B.nearbyFrame.rows[1].iconEdges[1]; local col; e.SetColorTexture=function(_,r,g,b) col={r,g,b} end; debuff('nameplate1',8552,'Curse of Weakness','Curse',60); refresh(); local c=B.CleanseColors.Curse; assert(col and col[1]==c[1] and col[2]==c[2] and col[3]==c[3])")
test("A cleanse comes before that player's buffs",N0+"debuff('nameplate1',8552,'Curse of Weakness','Curse',60); refresh(); local acts=B.nearbyFrame.rows[1].entry.actions; assert(acts[1].source=='cleanse' and acts[2] and acts[2].source~='cleanse')")
test('Nearby cleanse stays off unless turned on',N+"B.db.cleanseNearby=false; debuff('nameplate1',8552,'Curse of Weakness','Curse',60); refresh(); assert(not (B.action and B.action.source=='cleanse')); assert(#B:NearbyCandidates(true)==0)")
test('Row click cleanses and refuses a cleansed debuff',N+"debuff('nameplate1',8552,'Curse of Weakness','Curse',60); refresh(); local r=B.nearbyFrame.rows[1]; assert(B:ValidateNearby(r.action)); debuffs.nameplate1={}; B:InvalidateAura('nameplate1'); assert(not B:ValidateNearby(r.action))")

# A click can span a fresh display pass, a new recipient, or a loss of eligibility.
row_press=N+"""
debuff('nameplate1',8552,'Curse of Weakness','Curse',60); refresh()
local r=B.nearbyFrame.rows[1]; local original=r.action
r.scripts.PreClick(r,'LeftButton',true); assert(r.attrs.type1=='macro')
local function release() r.scripts.PreClick(r,'LeftButton',false) end
"""
test('Nearby release keeps a verified same-frame click and records one attempt',row_press+"""
local attempt=B.nearbyCastAttempt; release()
assert(r.attrs.type1=='macro' and B.nearbyCastAttempt==attempt)
""")
test('Nearby release refuses a recycled row with another player and the same curse',row_press+"""
B:TrackNearby('nameplate2'); debuff('nameplate2',8552,'Curse of Weakness','Curse',60)
B.nearbyUnits.nameplate1=nil; now=now+.16; refresh()
assert(r.action and r.action.id==original.id and r.action.targetGUID~=original.targetGUID)
release(); assert(not r.attrs.type1 and not r.attrs.macrotext)
""")
test('Nearby mouse release refuses a curse that has gone away',row_press+"""
debuffs.nameplate1={}; now=now+.06; release(); assert(not r.attrs.type1 and not r.attrs.macrotext)
""")
test('Nearby mouse release refuses a player who entered combat',row_press+"""
UnitAffectingCombat=function(u) return u=='nameplate1' end
release(); assert(not r.attrs.type1 and not r.attrs.macrotext)
""")
test('An excluded selected player cannot leave a hidden main key cleanse',N+"""
B.db.friendlyTarget=true; B.db.cleanseTarget=false
debuff('nameplate1',8552,'Curse of Weakness','Curse',60); refresh()
local a=assert(B.action); assert(a.nearby)
local old=UnitGUID; UnitGUID=function(u) return old(u=='target' and 'nameplate1' or u) end
UnitIsUnit=function(x,y) return UnitGUID(x)==UnitGUID(y) end
assert(not B:ValidateCleanse(a))
-- The selected unit and the plate have the same existing buffs.
auras.target=auras.nameplate1; B:InvalidateAura('target'); refresh()
assert(not (B.action and B.action.nearby) and not B.button.attrs.macrotext)
""")
test('Disabled friendly plates disarm a previously tracked cleanse',N+"""
debuff('nameplate1',8552,'Curse of Weakness','Curse',60); refresh()
local a=assert(B.action); platesEnabled=false; assert(not B:ValidateCleanse(a))
refresh(); assert(not B.action and not B.button.attrs.macrotext)
""")
test('Target changes never repeat the same self cleanse, new needs still sound',N+"""
local n=0; PlaySoundFile=function() n=n+1; return true end
B.lastSound=nil; B.lastAlertSound=nil; B.db.cleanseSoundEnabled=true
debuff('player',8552,'Curse of Weakness','Curse',60); refresh()
assert(n==1 and B.lastAlertInfo.scope=='self')
now=now+7; B.events.scripts.OnEvent(nil,'PLAYER_TARGET_CHANGED'); assert(n==1)
debuffs.player={}; B:InvalidateAura('player'); refresh()
debuff('player',8552,'Curse of Weakness','Curse',60); refresh(); assert(n==2)
assert(table.concat(B:DiagnosticsLines(),' '):find('scope: self',1,true))
""")
test('Nearby silence survives two rapid casts without muting an unrelated target or extending the first',N+"""
B:QuietNearbyTargets({targetGUID='Player-A'}); now=now+2; B:QuietNearbyTargets({targetGUID='Player-B'})
local function allowed(guid) return B:ReminderSoundAllowed({target='target',source='cleanse',targetGUID=guid}) end
assert(not allowed('Player-A') and not allowed('Player-B') and allowed('Player-C'))
now=now+3.1; assert(allowed('Player-A') and not allowed('Player-B'))
""")

# Replay the secure macro's transient target selection with full Cards animation enabled.
from test_card_magic_1372 import MAGIC
nearby_magic=setup+S+MAGIC+"""
playerClass='PRIEST'; spells={}; book={}
spell(1243,'Power Word: Fortitude',1); spell(527,'Dispel Magic',18)
aura('player',1243,'Power Word: Fortitude')
B.db.cleanseEnabled=true; B.db.cleanseTarget=true; B.db.cleanseNearby=true
B.db.cleanseSoundEnabled=true; B.db.sound=true; B.db.friendlyTarget=true
local oldExists,oldGUID,oldName=UnitExists,UnitGUID,UnitName
local selected=false
UnitExists=function(u) if u=='target' then return selected end return oldExists(u) end
UnitGUID=function(u) if u=='target' then if selected then return oldGUID('nameplate1') end return nil end return oldGUID(u) end
UnitName=function(u) return oldName(u=='target' and selected and 'nameplate1' or u) end
UnitIsUnit=function(a,b) return UnitGUID(a)==UnitGUID(b) end
local sounds=0; PlaySoundFile=function() sounds=sounds+1; return true end; PlaySound=PlaySoundFile
B:ScanBook(); B:InvalidateSituationState(); B.lastSound=nil; B.lastAlertInfo=nil; B.lastAlertSound=nil
"""
for mode in ('row','key','main','macro'):
 for spell in (1243,527):
  test('Nearby stays silent and card-free '+mode+' '+str(spell),nearby_magic+f"local mode='{mode}'; local id={spell}"+"""
if id==527 then debuff('nameplate1',10011,'Test magic','Magic',60) end
if mode=='key' then B.db.nearbyKeys={'F8'} elseif mode=='macro' then B.db.nearbySeparateMacro=true end
cards(); refresh(); run(.5)
local r=assert(B:NearbyBindingRow())
local b=mode=='main' and B.button or mode=='macro' and B:CreateNearbyMacroButton() or r
if mode=='main' then assert(B.action and B.action.nearby and B.action.id==id) end
if mode=='key' then assert(B.nearbyBoundRow==r) end
assert(r.action.id==id and not live.main and sounds==0)
b.scripts.PreClick(b,'LeftButton',true)
assert(b.attrs.type1=='macro' and b.attrs.macrotext:find('/targetexact ',1,true))
b.scripts.PostClick(b,'LeftButton',true)
if mode=='row' then now=now+.06; b.scripts.PreClick(b,'LeftButton',false); assert(b.attrs.type1=='macro') end
selected=true; debuffs.target=debuffs.nameplate1; B:InvalidateAura()
B.events.scripts.OnEvent(nil,'PLAYER_TARGET_CHANGED'); refresh()
assert(not live.main and sounds==0)
local g=sent(id,UnitName('nameplate1')); landed(g,id)
selected=false; debuffs.nameplate1={}; debuffs.target={}
aura('nameplate1',1243,'Power Word: Fortitude'); B:InvalidateAura()
B.events.scripts.OnEvent(nil,'PLAYER_TARGET_CHANGED'); refresh(); run(.7)
assert(not live.main and not B:CardMagicRunning() and sounds==0)
""")

# The game can clear the current cleanse during the global cooldown even when
# the secure macro restored our target immediately.
replay_cleanse = """
if need=='party1' then GetNumSubgroupMembers=function() return 1 end end
local unit=need=='self' and 'player' or need
debuff(unit,10012,'Other magic','Magic',60)
local aura=debuffs[unit][1]
if change~='legacy' and change~='chain' and change~='lateLegacy' then aura.auraInstanceID=301 end
if change=='muted' then B.db.cleanseSoundEnabled=false end
debuff('nameplate1',10011,'Test magic','Magic',60)
refresh();run(.5);now=now+8
local n=sounds
assert(n==(change=='muted' and 0 or 1))
B.db.cleanseSoundEnabled=true
local r=B.nearbyFrame.rows[1]
assert(r.action and r.action.id==527)
r.scripts.PreClick(r,'LeftButton',true)
assert(r.attrs.type1=='macro')
r.scripts.PostClick(r,'LeftButton',true)
selected=true; debuffs.target=debuffs.nameplate1; B:InvalidateAura()
B.events.scripts.OnEvent(nil,'PLAYER_TARGET_CHANGED');refresh()
local start=now;local cd=C_Spell.GetSpellCooldown
C_Spell.GetSpellCooldown=function(id) if id==527 and GetTime()<start+1.5 then return {startTime=start,duration=1.5,isEnabled=true,isActive=true,isOnGCD=true} end return cd(id) end
local g=sent(527,UnitName('nameplate1')); landed(g,527)
selected=false;debuffs.nameplate1={};debuffs.target={};B:InvalidateAura()
B.events.scripts.OnEvent(nil,'PLAYER_TARGET_CHANGED');refresh();run(.7)
if change=='chain' then
 for i=1,2 do now=now+1.3; B:QuietNearbyTargets({targetGUID="Player-Next"..i}) end
elseif change=='late' or change=='lateLegacy' then now=now+3
elseif change=='stacks' then aura.applications=3
elseif change=='instance' then aura.auraInstanceID=302
elseif change=='spell' then aura.spellId=10013
elseif change=='expiry' then aura.expirationTime=aura.expirationTime+10
elseif change=='recipient' then
 local guid=UnitGUID; UnitGUID=function(u) if u==unit then return 'Player-New' end return guid(u) end
end
B:InvalidateAura(); now=now+1.1;refresh();run(.2)
assert(B.action and B.action.target==unit and B.action.source=='cleanse')
local repeatExpected=change~='same' and change~='legacy' and change~='late' and change~='chain'
assert(sounds==n+(repeatExpected and 1 or 0),'unexpected replay count '..sounds)
"""
handoff_cleanse = """
if separate then B.db.nearbyKeys={'F8'} end
debuff('nameplate1',10011,'Test magic','Magic',60)
if mode=='manual' then selected=true; debuffs.target=debuffs.nameplate1 end
refresh(); run(.5)
if mode~='manual' then
 assert(sounds==0 and B.nearbyFrame.rows[1].action.id==527)
 selected=true; debuffs.target=debuffs.nameplate1
 if mode=='different' then debuffs.target={}; debuff('target',10013,'Other','Magic',60) end
 B:InvalidateAura(); B.events.scripts.OnEvent(nil,'PLAYER_TARGET_CHANGED');refresh();run(.2)
end
assert(B.action and B.action.scope=='target' and B.action.id==527)
assert(sounds==(mode=='same' and 0 or 1),'target sounds '..sounds)
"""
for display in ('cards','icons'):
 base=nearby_magic+("cards(); " if display=='cards' else "B.db.reminderStyle='icons'; ")
 for unit in ('self','party1'):
  for change in ('same','legacy','instance','spell','expiry','muted','recipient','late','stacks','lateLegacy','chain'):
   if change=='recipient' and unit=='self': continue
   test(f'Nearby cooldown cleanse {display} {unit} {change}',base+f"local need='{unit}';local change='{change}';"+replay_cleanse)
 for mode in ('same','different','manual'):
  for separate in ('true','false'):
   test(f'Nearby cleanse to Target {display} {mode} separate {separate}',base+f"local mode='{mode}';local separate={separate};"+handoff_cleanse)

test('Release-only Nearby cleanse protects the temporary target without crediting a cast',N+"""
debuff('nameplate1',8552,'Curse of Weakness','Curse',60)
B:SetReminderStyle('cards');refresh()
local b=B.button;local a=B.action
assert(a.nearby and a.source=='cleanse')
b.scripts.PreClick(b,'LeftButton',false)
assert(b.attrs.type1=='macro' and not B.nearbyCastAttempt and not B.nearbyResult)
local old=UnitGUID;UnitGUID=function(u) if u=='target' then return a.targetGUID end return old(u) end
assert(B:NearbyTemporaryTarget())
assert(not B:ReminderSoundAllowed({source='cleanse',target='target',targetGUID=a.targetGUID}))
""")

test('Nearby cleanse stripe and fade keep the dispel color',N+"""
debuff('nameplate1',8552,'Curse of Weakness','Curse',60); refresh()
local r=B.nearbyFrame.rows[1]
assert(r.cleanseBar.shown and not r.rail.shown and not r.tint.shown and r.marker.fadeR==B.CleanseColors.Curse[1])
assert(r.marker.shown and r.action.source=='cleanse')
B.db.nearbyHighlight=false; B.db.nearbyClassStripes=false; B.db.nearbyHighlightStrength=.75; refresh()
assert(r.cleanseBar.shown and r.marker.shown and r.marker.fadeR==B.CleanseColors.Curse[1] and r.marker.fadeA==B.db.nearbyOpacity*.20)
""")
