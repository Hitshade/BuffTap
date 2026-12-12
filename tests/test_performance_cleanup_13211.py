from test_bufftap import test


# 1. ItemSetups pass-scoped cache + saved-first short-circuit
test('ItemSetups pass cache eliminates redundant scope/spec API calls without hiding live reads', '''
playerClass='DRUID'
GetNumSpecGroups=function() return 2 end
local activeSpec=1
C_SpecializationInfo={GetActiveSpecGroup=function() return activeSpec end}
local specCalls,raidCalls,groupCalls=0,0,0
local oldSpec=C_SpecializationInfo.GetActiveSpecGroup
C_SpecializationInfo.GetActiveSpecGroup=function() specCalls=specCalls+1; return oldSpec() end
local oldRaid=IsInRaid
IsInRaid=function() raidCalls=raidCalls+1; return oldRaid() end
local oldGroup=IsInGroup
IsInGroup=function() groupCalls=groupCalls+1; return oldGroup() end

BuffTap:InitDB()
BuffTap:SetSpecEnabled(true)
BuffTap.db.consumablesEnabled=true
BuffTap.db.consumableFamilies.food=true
BuffTap.db.consumableFamilies.flask=true
-- No itemSetups configured: B:Preference must short-circuit with zero scope/spec API calls.
specCalls,raidCalls,groupCalls=0,0,0
assert(BuffTap:Preference('consumablesEnabled')==true)
assert(specCalls==0 and raidCalls==0 and groupCalls==0)

-- With itemSetups configured, a Refresh pass caches spec/matches across all family checks.
BuffTap.db.itemSetups={consumables={raids={consumablesEnabled=true,consumableFamilies={food=true,flask=true}}}}
specCalls,raidCalls,groupCalls=0,0,0
BuffTap:Refresh()
assert(not BuffTap.itemSetupPass and not BuffTap.itemSetupPassDepth,'pass state leaked')
assert(raidCalls<=4 and specCalls<=4, 'too many API calls inside pass: raid='..raidCalls..' spec='..specCalls)

-- Outside a pass, direct Preference() reads live API changes immediately.
IsInRaid=function() raidCalls=raidCalls+1; return true end
BuffTap.db.itemSetups.consumables.raids.consumablesEnabled=false
assert(BuffTap:Preference('consumablesEnabled')==false)
activeSpec=2
BuffTap.db.itemSetups.spec={ [2]={consumables={raids={consumablesEnabled=true}}} }
assert(BuffTap:Preference('consumablesEnabled')==true)
''')

test('ItemSetups pass cleans up cleanly if an error happens during Refresh', '''
local origApply=BuffTap.ApplyGameplayLayers
BuffTap.ApplyGameplayLayers=function() error('injected refresh error') end
local ok=pcall(function() BuffTap:Refresh() end)
BuffTap.ApplyGameplayLayers=origApply
assert(not ok)
assert(not BuffTap.itemSetupPass and not BuffTap.itemSetupPassDepth)
''')

test('Nested selector error during Refresh unwinds pass depth and reads subsequent group/spec changes live', '''
playerClass='DRUID'
GetNumSpecGroups=function() return 2 end
local activeSpec=1
C_SpecializationInfo={GetActiveSpecGroup=function() return activeSpec end}
local inGroup=true
IsInGroup=function() return inGroup end
IsInRaid=function() return false end
GetNumSubgroupMembers=function() return inGroup and 1 or 0 end
UnitExists=function(u) return u=='player' or (inGroup and u=='party1') end

BuffTap:InitDB()
BuffTap:SetSpecEnabled(true)
consumables('food')
BuffTap.db.itemSetups={consumables={groups={consumablesEnabled=true,consumableFamilies={food=true}}}}
aura('player',5232,'Mark of the Wild')
aura('player',467,'Thorns')

local origRebuild=BuffTap.RebuildConsumableCache
BuffTap.RebuildConsumableCache=function() error('injected selector failure inside nested pass') end
BuffTap:Refresh()
BuffTap.RebuildConsumableCache=origRebuild
assert(BuffTap.reason=='consumable provider unavailable', tostring(BuffTap.reason))
assert(BuffTap.itemSetupPass==nil and BuffTap.itemSetupPassDepth==nil, 'nested pass leaked: depth='..tostring(BuffTap.itemSetupPassDepth))

inGroup=false
assert(BuffTap:ActiveItemScope('consumables')=='everywhere', 'stale group scope remained cached')
inGroup=true; activeSpec=2
BuffTap.db.itemSetups.spec={[2]={consumables={groups={consumablesEnabled=false}}}}
assert(BuffTap:ActiveItemScope('consumables')=='groups' and BuffTap:Preference('consumablesEnabled')==false, 'live spec override ignored after recovery')
''')

test('Standalone SelectConsumable, SelectWeaponReminder, and ManualConsumableProjection unwind pass on error', '''
playerClass='DRUID'
local inGroup=true
IsInGroup=function() return inGroup end
IsInRaid=function() return false end
GetNumSubgroupMembers=function() return inGroup and 1 or 0 end
BuffTap:InitDB()
BuffTap.db.consumablesEnabled=true
BuffTap.db.weaponReminder=true
BuffTap.db.itemSetups={
  consumables={groups={consumablesEnabled=true,consumableFamilies={food=true}}},
  weapons={groups={weaponReminder=true}},
}

local origRebuild=BuffTap.RebuildConsumableCache
BuffTap.RebuildConsumableCache=function() error('consumable standalone error') end
local ok1=pcall(BuffTap.SelectConsumable,BuffTap)
BuffTap.RebuildConsumableCache=origRebuild
assert(not ok1 and BuffTap.itemSetupPass==nil and BuffTap.itemSetupPassDepth==nil)

local origImbue=BuffTap.SelectImbueReminder
BuffTap.SelectImbueReminder=function() error('weapon standalone error') end
local ok2=pcall(BuffTap.SelectWeaponReminder,BuffTap)
BuffTap.SelectImbueReminder=origImbue
assert(not ok2 and BuffTap.itemSetupPass==nil and BuffTap.itemSetupPassDepth==nil)

local origMode=BuffTap.ConsumableMode
BuffTap.ConsumableMode=function() error('manual projection standalone error') end
local ok3=pcall(BuffTap.ManualConsumableProjection,BuffTap)
BuffTap.ConsumableMode=origMode
assert(not ok3 and BuffTap.itemSetupPass==nil and BuffTap.itemSetupPassDepth==nil)

inGroup=false
assert(BuffTap:ActiveItemScope('consumables')=='everywhere' and BuffTap:ActiveItemScope('weapons')=='everywhere')
''')


# 2. CombatCleanseGrid event filtering
test('CombatCleanseGrid ignores unrelated NPC units and disabled state but responds to group units', '''
playerClass='PRIEST'
BuffTap.db.enabled=true; BuffTap.db.cleanseEnabled=true; BuffTap.db.combatCleanseGroup=false
local rev0=BuffTap.combatGridRosterRevision or 0
BuffTap.combatGridEvents.scripts.OnEvent(nil,'UNIT_NAME_UPDATE','nameplate9')
BuffTap.combatGridEvents.scripts.OnEvent(nil,'UNIT_FACTION','target')
BuffTap.combatGridEvents.scripts.OnEvent(nil,'UNIT_NAME_UPDATE','raid1')
assert((BuffTap.combatGridRosterRevision or 0)==rev0 and not BuffTap.timers['combat-grid-setup'])

BuffTap.db.combatCleanseGroup=true
BuffTap.combatGridEvents.scripts.OnEvent(nil,'UNIT_NAME_UPDATE','nameplate9')
BuffTap.combatGridEvents.scripts.OnEvent(nil,'UNIT_FACTION','mouseover')
assert((BuffTap.combatGridRosterRevision or 0)==rev0 and not BuffTap.timers['combat-grid-setup'])

BuffTap.combatGridEvents.scripts.OnEvent(nil,'UNIT_NAME_UPDATE','raid1')
assert((BuffTap.combatGridRosterRevision or 0)==rev0+1 and BuffTap.timers['combat-grid-setup'])
''')


# 3. ThanksDiagnostics empty-queue fast path
test('ThanksUnitEvent skips SoloThanksAllowed when queues are empty and still retries when pending', '''
BuffTap.db.helperThanks=true
BuffTap.helperThankPending={}
BuffTap.helperThankQueue={}
local calls=0
local orig=BuffTap.SoloThanksAllowed
BuffTap.SoloThanksAllowed=function(self,...) calls=calls+1; return orig(self,...) end
BuffTap.thanksUnitEvents.scripts.OnEvent(nil,'UPDATE_MOUSEOVER_UNIT')
BuffTap.thanksUnitEvents.scripts.OnEvent(nil,'NAME_PLATE_UNIT_ADDED','nameplate1')
BuffTap.thanksUnitEvents.scripts.OnEvent(nil,'NAME_PLATE_UNIT_REMOVED','nameplate1')
assert(calls==0, 'expected 0 SoloThanksAllowed calls when empty, got '..calls)

BuffTap.helperThankPending={k={guid='missing',at=now}}
BuffTap.thanksUnitEvents.scripts.OnEvent(nil,'UPDATE_MOUSEOVER_UNIT')
assert(calls==1)
BuffTap.helperThankPending=nil
''')


# 4. Engine raid Validate(ga) deduplication inside bucket loop
test('Engine deduplicates failed raid group-spell Validate calls while keeping fallback identical', '''
playerClass='DRUID'
spell(21850,'Gift of the Wild',60)
BuffTap.bookDirty=true
IsInRaid=function() return true end; IsInGroup=function() return true end
IsInInstance=function() return false,'none' end
GetNumGroupMembers=function() return 40 end; GetNumSubgroupMembers=function() return 4 end
local oldClass=UnitClass
UnitExists=function(u) return u=='player' or (type(u)=='string' and u:match('^raid%d+$')~=nil) end
UnitIsConnected=function() return true end; UnitIsDeadOrGhost=function() return false end
UnitIsVisible=function() return true end; UnitLevel=function() return 60 end
UnitGUID=function(u) return 'Player-0-'..tostring(u) end
UnitName=function(u) return 'Raider_'..tostring(u) end
UnitClass=function(u) if u=='player' then return oldClass(u) end return 'Warrior','WARRIOR' end
GetRaidRosterInfo=function(i) return 'Raider_raid'..i,0,1,60,'Warrior','WARRIOR','Zone',true,false end
UnitIsPVP=function() return false end
UnitDistanceSquared=function() return 100,true end
C_Spell.IsSpellUsable=function(id) if id==21850 then return false,true end return true,false end
BuffTap.db.group=true; BuffTap.db.smartGroup=true; BuffTap.db.groupNeed=3
aura('player',5232,'Mark of the Wild',1500,1800)
aura('player',467,'Thorns',500,600)

local validateGroup=0
local origValidate=BuffTap.Validate
BuffTap.Validate=function(self,action)
  if action and action.id==21850 then validateGroup=validateGroup+1 end
  return origValidate(self,action)
end
BuffTap:InvalidateAura(); BuffTap:Refresh()
assert(validateGroup==1, 'expected 1 group Validate call per bucket, got '..validateGroup)
assert(BuffTap.action and BuffTap.action.id==5232 and not BuffTap.action.groupCast, tostring(BuffTap.action and (BuffTap.action.key..':'..BuffTap.action.id..':'..tostring(BuffTap.action.groupCast)) or BuffTap.reason))
''')


# 5. Nearby narrowed CheckNearbyNeedSettings
test('Nearby CheckNearbyNeedSettings ignores unrelated keys and invalidates on target changes', '''
GetNumSubgroupMembers=function() return 0 end
local oldExists=UnitExists; UnitExists=function(u) return u=='nameplate1' or oldExists(u) end
local oldClass=UnitClass; UnitClass=function(u) if u=='nameplate1' then return 'Warrior','WARRIOR' end return oldClass(u) end
local oldName=UnitName; UnitName=function(u) return u=='nameplate1' and 'Ally1' or oldName(u) end
platesEnabled=true
C_CVar={GetCVarBool=function(n) return n=='nameplateShowFriendlyPlayers' end}
C_NamePlate={GetNamePlates=function() return {{GetUnit=function() return 'nameplate1' end}} end}
aura('player',5232,'Mark of the Wild'); aura('player',467,'Thorns')
BuffTap.db.nearbyEnabled=true; BuffTap:Refresh()
local beforeCache=BuffTap.nearbyNeedCache.nameplate1
assert(beforeCache)
BuffTap.db.supplySettings['custom:1234']={enabled=true,minimum=5,target=10}
BuffTap:CheckNearbyNeedSettings()
assert(BuffTap.nearbyNeedCache.nameplate1==beforeCache)
BuffTap.db.targetBuffs.motw=false
BuffTap:CheckNearbyNeedSettings()
assert(BuffTap.nearbyNeedCache.nameplate1==nil)
''')


# 6. Shared A.Fold and RegisterRefreshHook ordering
test('A.Fold is shared and RegisterRefreshHook preserves exact pass ordering', '''
assert(type(BuffTap.API.Fold)=='function' and type(BuffTap.RegisterRefreshHook)=='function')
assert(BuffTap.API.Fold('Mark of the Wild (Rank 7)')=='mark of the wild')
local events={}
local origUpdateNearby=BuffTap.UpdateNearbyWindow
BuffTap.UpdateNearbyWindow=function(self,...) events[#events+1]='nearby_after:'..tostring(self.classListPassActive); return origUpdateNearby(self,...) end
local origHelperDisp=BuffTap.UpdateCoverageDisplay
BuffTap.UpdateCoverageDisplay=function(self,...) events[#events+1]='helpers_pass:'..tostring(self.classListPassActive); return origHelperDisp(self,...) end
BuffTap:RegisterRefreshHook('after',function() events[#events+1]='tail_after' end)
BuffTap:Refresh()
local sawPass,sawNearby,sawTail=false,false,false
for i,v in ipairs(events) do
  if v=='helpers_pass:true' then sawPass=i end
  if v=='nearby_after:nil' then sawNearby=i end
  if v=='tail_after' then sawTail=i end
end
assert(sawPass and sawNearby and sawTail and sawPass<sawNearby and sawNearby<sawTail)
''')
