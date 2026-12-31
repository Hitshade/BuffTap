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
assert(not B:ValidateCleanse(a)); refresh()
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
