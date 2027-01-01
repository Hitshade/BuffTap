from test_bg_self import setup, paladin
from test_bufftap import test

HIDDEN=setup+'''local B=BuffTap; B.db.bgSelfRecovery=true; C_Secrets.ShouldSpellAuraBeSecret=function() return true end
B.events.scripts.OnEvent(nil,'PLAYER_DEAD'); refresh(); '''

test('BG manual Kings self-cast closes hidden recovery until a second death',paladin+"""
local B=BuffTap; B.db.bgSelfRecovery=true
C_Secrets.ShouldSpellAuraBeSecret=function() return true end
local function event(e,...) B.events.scripts.OnEvent(nil,e,...) end
event('PLAYER_DEAD'); event('PLAYER_ALIVE'); refresh(); assert(B.action.key=='bok')
event('UNIT_SPELLCAST_SENT','player','Tester','own',20217)
refresh(); assert(B.action.key=='bok')
event('UNIT_SPELLCAST_SUCCEEDED','player','own',20217)
advance(4); refresh(); assert(not B.action)
event('PLAYER_DEAD'); event('PLAYER_ALIVE'); refresh(); assert(B.action.key=='bok')
""")
test('BG targetable ranks and paired spells confirm only exact public self casts',HIDDEN+"""
GetUnitName=function() return 'Tester Sun' end
local function event(e,...) B.events.scripts.OnEvent(nil,e,...) end
local count=0
for _,b in ipairs(B.Buffs) do
 if b.kind=='single' or b.kind=='blessing' or (b.kind=='group' and b.singleKey) then
  playerClass=b.class
  local base=b.singleKey and B:FindBuff(b.singleKey) or b
  for _,id in ipairs(b.ranks) do
   event('PLAYER_DEAD')
   for _,other in ipairs({'Tester','Tester Moon','Tester Sun-Other','',{secret=true}}) do
    event('UNIT_SPELLCAST_SENT','player',other,'other',id)
    event('UNIT_SPELLCAST_SUCCEEDED','player','other',id)
    assert(B:BGSelfRecoveryMissing(base),b.key)
   end
   event('UNIT_SPELLCAST_SENT','player','Tester Sun','mine',id)
   event('UNIT_SPELLCAST_SUCCEEDED','player','mine',id)
   assert(not B:BGSelfRecoveryMissing(base),b.key)
   count=count+1
  end
 end
end
assert(count>60)
""")
for what,between in (
    ('wrong cast',"cast='another'"),('wrong spell','id=467'),
    ('stale','advance(9)'),('second death',"event('PLAYER_DEAD')"),
    ('failed',"event('UNIT_SPELLCAST_FAILED','player',cast,id)"),
    ('interrupted',"event('UNIT_SPELLCAST_INTERRUPTED','player',cast,id)"),
    ('cast on ally',"event('UNIT_SPELLCAST_SENT','player','Ally','other',id);cast='other'"),
    ('hidden cast ID',"cast={secret=true}")):
    test('BG manual self recovery rejects '+what,HIDDEN+"""
local function event(e,...) B.events.scripts.OnEvent(nil,e,...) end
local id,cast=B.action.id,'mine'
event('UNIT_SPELLCAST_SENT','player','Tester',cast,id)
"""+between+"""
event('UNIT_SPELLCAST_SUCCEEDED','player',cast,id)
assert(B:BGSelfRecoveryMissing(B:FindBuff('motw')))
""")
test('BG prepared self casts tolerate alternate recipients across targeted ranks',HIDDEN+"""
GetUnitName=function() return 'Tester Sun' end
GetRealmName=function() return 'Test Realm' end
local function event(e,...) B.events.scripts.OnEvent(nil,e,...) end
local count=0
for _,b in ipairs(B.Buffs) do
 if b.kind=='single' or b.kind=='blessing' or (b.kind=='group' and b.singleKey) then
  playerClass=b.class
  for _,id in ipairs(b.ranks) do
   for _,recipient in ipairs({'Tester','Tester Sun','Tester-Sun','player','Tester Sun-TestRealm','Tester Moon','Tester Sun-Other','Ally'}) do
    event('PLAYER_DEAD')
    B.buffCastAttempt={unit='player',id=id,guid=UnitGUID('player'),at=GetTime(),bgSelfKey=b.key}
    event('UNIT_SPELLCAST_SENT','player',recipient,'cast',id)
    B:ConfirmBGSelfCast('player',id,'cast')
    local other=recipient=='Tester Moon' or recipient=='Tester Sun-Other' or recipient=='Ally'
    assert(B:BGSelfRecoveryMissing(b)==other,b.key..' '..recipient)
   end
   count=count+1
  end
 end
end
assert(count>60)
""")
test('BG Kings clears after a real button press with abbreviated recipient',paladin+"""
local B=BuffTap
B.db.bgSelfRecovery=true
GetUnitName=function() return 'Tester Sun' end
C_Secrets.ShouldSpellAuraBeSecret=function() return true end
local function event(e,...) B.events.scripts.OnEvent(nil,e,...) end
event('PLAYER_DEAD'); event('PLAYER_ALIVE'); refresh(); assert(B.action.key=='bok')
B.button.scripts.PreClick(B.button,'LeftButton',true)
event('UNIT_SPELLCAST_SENT','player','Tester','press',20217)
event('UNIT_SPELLCAST_SUCCEEDED','player','press',20217)
advance(4); refresh(); assert(not B.action)
""")
test('BG manual ally cast cannot reuse an abandoned BuffTap press',HIDDEN+"""
local id=B.action.id
B.button.scripts.PreClick(B.button,'LeftButton',true)
B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SENT','player','Ally','other',id)
B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','other',id)
assert(B:BGSelfRecoveryMissing(B:FindBuff('motw')))
""")
test('BG player nil cannot override public unit aura at selection or click',paladin+"""
local active=false
C_UnitAuras.GetUnitAuraBySpellID=function(unit,id)
 assert(unit=='player')
 if active and id==20217 then return {duration=300,expirationTime=now+300} end
 return nil
end
refresh();assert(BuffTap.action.key=='bok')
active=true
BuffTap.button.scripts.PreClick(nil,'LeftButton',true); assert(not BuffTap.action)
refresh(); assert(not BuffTap.action)
active=false; refresh(); assert(BuffTap.action.key=='bok')
""")
test('BG secondary lookup covers every catalog rank and aura ID',setup+"""
local B=BuffTap
local active
C_UnitAuras.GetUnitAuraBySpellID=function(unit,id) assert(unit=='player'); if active==id then return {} end return nil end
for _,b in ipairs(B.Buffs) do
 if b.kind=='single' or b.kind=='blessing' or b.kind=='self' or b.kind=='seal' or b.kind=='aura' or b.kind=='aspect' or b.kind=='group' then
  playerClass=b.class
  for _,list in ipairs({b.ranks or {},b.auraIDs or {}}) do
   for _,id in ipairs(list) do
    active=id; local _,_,present=B:BGSelfAuras(b)
    assert(present,b.key..' '..id)
   end
  end
 end
end
""")
test('BG public player absence survives an unavailable optional lookup',setup+"""
local B=BuffTap
for _,secondary in ipairs({function() end,function() error('unavailable') end}) do
 C_UnitAuras.GetUnitAuraBySpellID=secondary
 refresh(); assert(B.action and B.action.key=='motw' and not B.action.bgRecovery)
 B.button.scripts.PreClick(B.button,'LeftButton',true)
 assert(B.action and B.action.key=='motw')
 local lookup=C_UnitAuras.GetPlayerAuraBySpellID
 C_UnitAuras.GetPlayerAuraBySpellID=nil
 refresh(); assert(not B.action and B.buffDataUnavailable)
 C_UnitAuras.GetPlayerAuraBySpellID=lookup
end
""")
test('BG protected or indeterminate primary reads never prove absence',setup+"""
local B=BuffTap
local function absent() return nil end
local function blocked() end
local function positive() return {} end
for _,pair in ipairs({{blocked,absent},{function() error('restricted') end,absent},{absent,function() return false end},{absent,function() return {secret=true} end}}) do
 C_UnitAuras.GetPlayerAuraBySpellID=pair[1]; C_UnitAuras.GetUnitAuraBySpellID=pair[2]
 refresh(); assert(not B.action and B.buffDataUnavailable)
end
C_UnitAuras.GetPlayerAuraBySpellID=blocked; C_UnitAuras.GetUnitAuraBySpellID=positive
local _,_,present=B:BGSelfAuras(B:FindBuff('motw')); assert(present)
local calls=0
C_Secrets.ShouldSpellAuraBeSecret=function() return true end
C_UnitAuras.GetUnitAuraBySpellID=function() calls=calls+1;return nil end
refresh();assert(not B.action and calls==0)
""")

test('BG a manual cast covers one family, not the rest of the queue',HIDDEN+"""
local id=B.action.id
B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SENT','player','Tester','mine',id)
B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','mine',id)
refresh(); assert(B.action.key=='thorns')
C_Secrets.ShouldSpellAuraBeSecret=function() return false end
playerAuras[id]={duration=1800,expirationTime=now+1700}
refresh(); assert(B.action.key=='thorns')
playerAuras[id]=nil
refresh(); assert(B.action.key=='motw' and not B.action.bgRecovery)
""")
test('BG second unidentified cast does not inherit a previous self press',HIDDEN+"""
local id=B.action.id
B.button.scripts.PreClick(B.button,'LeftButton',true)
B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SENT','player','Tester','first',id)
B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SENT','player','','second',id)
B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','second',id)
assert(B:BGSelfRecoveryMissing(B:FindBuff('motw')))
""")
test('BG secondary aura retains refresh timing and primary positives stay fast',setup+"""
local left=1700
C_UnitAuras.GetUnitAuraBySpellID=function(unit,id)
 if id==5232 then return {duration=1800,expirationTime=now+left} end
 if id==467 then return {} end
 return nil
end
refresh();assert(not BuffTap.action)
left=8;refresh();assert(BuffTap.action.key=='motw')
local queried=false
playerAuras[5232]={}
C_UnitAuras.GetUnitAuraBySpellID=function(unit,id) if id==5232 then queried=true end return nil end
BuffTap:BGSelfAuras(BuffTap:FindBuff('motw'));assert(not queried)
""")

test('BG recovery starts off and hidden auras remain unknown',setup+"local B=BuffTap; assert(not B.db.bgSelfRecovery); C_Secrets.ShouldSpellAuraBeSecret=function() return true end; B.events.scripts.OnEvent(nil,'PLAYER_DEAD'); refresh(); assert(not B.action)")
test('BG refusal with zero returned values never proves absence',setup+"C_UnitAuras.GetPlayerAuraBySpellID=function() end; refresh(); assert(not BuffTap.action and BuffTap.buffDataUnavailable)")
test('BG unit-specific lookup is a player-only fallback',setup+"C_UnitAuras.GetPlayerAuraBySpellID=nil; C_UnitAuras.GetUnitAuraBySpellID=function(unit) assert(unit=='player'); return nil end; refresh(); assert(BuffTap.action and BuffTap.action.bgSelf)")
test('BG public expiry can request refresh without reading hidden fields',setup+"playerAuras[5232]={duration=1800,expirationTime=GetTime()+10}; refresh(); assert(BuffTap.action and BuffTap.action.key=='motw' and not BuffTap.action.bgRecovery)")
test('BG public healthy expiry is left alone',setup+"playerAuras[5232]={duration=1800,expirationTime=GetTime()+1700}; playerAuras[467]={}; refresh(); assert(not BuffTap.action)")
test('BG hidden timing preserves known presence',setup+"playerAuras[5232]={duration={secret=true},expirationTime={secret=true}}; playerAuras[467]={}; refresh(); assert(not BuffTap.action)")
test('BG recovery needs a witnessed death in this match',setup+"BuffTap.db.bgSelfRecovery=true; C_Secrets.ShouldSpellAuraBeSecret=function() return true end; refresh(); assert(not BuffTap.action)")
test('BG recovery uses existing main icon and self-only payload',HIDDEN+"assert(B.action.bgRecovery and B.action.target=='player' and not B.action.groupCast); assert(B.button.attrs.unit=='player' and B.button.attrs.type1=='spell')")
test('BG recovery advances only after matching cast success',HIDDEN+"local id=B.action.id; B.button.scripts.PreClick(B.button,'LeftButton',true); B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SENT','player','Tester','cast-one',id); B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','cast-one',id); refresh(); assert(B.action and B.action.key=='thorns'); B.button.scripts.PreClick(B.button,'LeftButton',true); B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','cast-two',B.action.id); refresh(); assert(not B.action)")
test('BG success for somebody else does not consume recovery',HIDDEN+"local id=B.action.id; B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','external',id); refresh(); assert(B.action and B.action.key=='motw')")
test('BG failed cast keeps recovery available',HIDDEN+"local id=B.action.id; B.button.scripts.PreClick(B.button,'LeftButton',true); B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_FAILED','player','failed',id); B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','other',id); assert(B:BGSelfRecoveryMissing(B:FindBuff('motw')))")
test('BG mismatched cast identity cannot advance recovery',HIDDEN+"local id=B.action.id; B.button.scripts.PreClick(B.button,'LeftButton',true); B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SENT','player','Tester','expected',id); B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','wrong',id); assert(B:BGSelfRecoveryMissing(B:FindBuff('motw')))")
test('BG stale cast cannot advance recovery',HIDDEN+"local id=B.action.id; B.button.scripts.PreClick(B.button,'LeftButton',true); advance(9); B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','late',id); assert(B:BGSelfRecoveryMissing(B:FindBuff('motw')))")
test('BG readable buff supplied by another player overrides recovery',HIDDEN+"C_Secrets.ShouldSpellAuraBeSecret=function() return false end; playerAuras[5232]={}; playerAuras[467]={}; refresh(); assert(not B.action); C_Secrets.ShouldSpellAuraBeSecret=function() return true end; refresh(); assert(not B.action)")
test('BG second death resets previous completed checklist',HIDDEN+"B.bgSelfRecovery.covered.wild=true; B.events.scripts.OnEvent(nil,'PLAYER_DEAD'); assert(B:BGSelfRecoveryMissing(B:FindBuff('motw')))")
for reset in ["B.events.scripts.OnEvent(nil,'PLAYER_ENTERING_WORLD')", "B.events.scripts.OnEvent(nil,'ZONE_CHANGED_NEW_AREA')", "B.db.bgSelfRecovery=false", "local guid=UnitGUID; UnitGUID=function(u) return u=='player' and 'OtherPlayer' or guid(u) end"]:
    test('BG recovery cannot survive context or preference change '+reset,HIDDEN+reset+"; refresh(); assert(not (B.action and B.action.bgRecovery))")
test('BG click rejects disabled recovery before casting',HIDDEN+"B.db.bgSelfRecovery=false; B.button.scripts.PreClick(B.button,'LeftButton',true); assert(not B.action and not B.button.attrs.type1)")
test('BG combat disarms the recovered action',HIDDEN+"combat=true; safety('blocked'); B.events.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED'); assert(not B.action and not next(bindings))")
test('World death cannot arm BG recovery',setup+"local B=BuffTap; B.db.bgSelfRecovery=true; IsInInstance=function() return false,'none' end; B.events.scripts.OnEvent(nil,'PLAYER_DEAD'); assert(not B.bgSelfRecovery)")
test('BG recovery setting is placed in My buffs and saved in profiles',setup+"local B=BuffTap; B:Options(); assert(B.options.bgRecovery); B.db.bgSelfRecovery=true; B:CreateSettingsProfile('BG test',true); assert(B.db.bgSelfRecovery)")

for klass,spell_id,name,key in [('MAGE',6117,'Mage Armor','mage-armor'),('PRIEST',588,'Inner Fire','inner-fire'),('WARLOCK',706,'Demon Armor','demon-armor'),('SHAMAN',324,'Lightning Shield','lightning-shield'),('PALADIN',465,'Devotion Aura','devotion'),('HUNTER',13165,'Aspect of the Hawk','aspect-hawk')]:
    test('BG recovered personal buff for '+klass,setup+f"local B=BuffTap; playerClass='{klass}'; spells={{}}; book={{}}; spell({spell_id},'{name}'); B.bookDirty=true; B.db.bgSelfRecovery=true; C_Secrets.ShouldSpellAuraBeSecret=function() return true end; B.events.scripts.OnEvent(nil,'PLAYER_DEAD'); refresh(); assert(B.action and B.action.bgRecovery and B.action.key=='{key}' and B.action.target=='player')")
test('BG recovered mage armor does not cycle into another armor',setup+"local B=BuffTap; playerClass='MAGE'; spells={}; book={}; spell(6117,'Mage Armor'); spell(7302,'Frost Armor'); B.bookDirty=true; B.db.bgSelfRecovery=true; C_Secrets.ShouldSpellAuraBeSecret=function() return true end; B.events.scripts.OnEvent(nil,'PLAYER_DEAD'); refresh(); local id=B.action.id; B.button.scripts.PreClick(B.button,'LeftButton',true); B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','armor',id); refresh(); assert(not B.action)")
test('BG recovery dead player never prepares a cast',HIDDEN+"dead=true; refresh(); assert(not B.action)")
test('BG recovery continues to respect resting pause',HIDDEN+"B.db.pauseResting=true; IsResting=function() return true end; refresh(); assert(not B.action)")
test('BG recovery does not create a death record in arena or dungeon',setup+"local B=BuffTap; B.db.bgSelfRecovery=true; for _,kind in ipairs({'arena','party','raid'}) do IsInInstance=function() return true,kind end; B.events.scripts.OnEvent(nil,'PLAYER_DEAD'); assert(not B.bgSelfRecovery) end")
test('BG recovered blessing does not cycle through other blessings',setup+"local B=BuffTap; playerClass='PALADIN'; spells={}; book={}; spell(20217,'Blessing of Kings'); spell(19740,'Blessing of Might'); B.bookDirty=true; B.db.buffs.bok=true; B.db.buffs.bom=true; B.db.bgSelfRecovery=true; C_Secrets.ShouldSpellAuraBeSecret=function() return true end; B.events.scripts.OnEvent(nil,'PLAYER_DEAD'); refresh(); local id=B.action.id; B.button.scripts.PreClick(B.button,'LeftButton',true); B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','blessing',id); refresh(); assert(not B.action)")
test('BG secure payload is still disarmed when hidden status returns at click',setup+"local B=BuffTap; refresh(); assert(B.action); C_UnitAuras.GetPlayerAuraBySpellID=function() end; B.button.scripts.PreClick(B.button,'LeftButton',true); assert(not B.action)")
test('BG future public expiry schedules its own refresh',setup+"local B=BuffTap; playerAuras[5232]={duration=1800,expirationTime=GetTime()+100}; playerAuras[467]={}; refresh(); assert(not B.action); advance(56); assert(B.action and B.action.key=='motw' and not B.action.bgRecovery)")
test('BG recovery diagnostic marks uncertainty explicitly',HIDDEN+"local lines=table.concat(B:DiagnosticsLines(),'\\n'); assert(lines:find('BG self rebuff: enabled=true',1,true) and lines:find('current unverified=true',1,true))")
test('BG untargetable armor cast on normal action bar completes family',setup+"local B=BuffTap; playerClass='MAGE'; spells={}; book={}; spell(6117,'Mage Armor'); B.bookDirty=true; B.db.bgSelfRecovery=true; C_Secrets.ShouldSpellAuraBeSecret=function() return true end; B.events.scripts.OnEvent(nil,'PLAYER_DEAD'); refresh(); B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','manual-armor',6117); refresh(); assert(not B.action)")
test('BG altered secure recipient disarms recovered action',HIDDEN+"B.button.attrs.unit='party1'; B.button.scripts.PreClick(B.button,'LeftButton',true); assert(not B.action and not B.button.attrs.type1)")

test('BG recovery does not carry into another settings profile',HIDDEN+"local copy={}; for k,v in pairs(B.db) do copy[k]=v end; B.db=copy; refresh(); assert(not (B.action and B.action.bgRecovery))")
warrior=setup+"local B=BuffTap; playerClass='WARRIOR'; spells={}; book={}; spell(6673,'Battle Shout'); B:NormalizeGroupContexts(); B.db.bgSelfRecovery=true; C_Secrets.ShouldSpellAuraBeSecret=function() return true end; B.events.scripts.OnEvent(nil,'PLAYER_DEAD'); "
test('BG warrior recovery uses existing resource gate',warrior+"C_Spell.IsSpellUsable=function() return false,true end; refresh(); assert(not B.action and not B.manaWaitVisible and not B.button.attrs.type1)")
test('BG warrior recovery completes only after usable self cast',warrior+"refresh(); assert(B.action and B.action.key=='battle-shout' and B.action.bgRecovery); B.button.scripts.PreClick(B.button,'LeftButton',true); B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','shout',6673); refresh(); assert(not B.action)")

if __name__=='__main__':
    import test_bufftap as r
    print('BG_RECOVERY',len(r.tests),'PASS',len(r.failures),'FAIL')
    if r.failures: raise SystemExit(1)
