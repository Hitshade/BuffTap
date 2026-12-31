from test_bufftap import test, tests, failures

PARTY_SETUP = """
local B=BuffTap
IsInGroup=function() return true end
IsInInstance=function() return true,'party' end
UnitLevel=function() return 60 end
B.db.groupContextSettings=nil
"""

# 1.34.15 Batch A: 1.34.11-1.34.14 fixes + core gameplay/safety bugs
test('1.34.15: Weaker group spell does not count expiring stronger single-rank party auras', PARTY_SETUP + '''
playerClass='PRIEST'; spells={}; book={}
spell(10938,'Power Word: Fortitude',60) -- PW:F R6
spell(21562,'Prayer of Fortitude',48)   -- PoF R1 (weaker than R6!)
bags[17028]=10 -- Holy Candle
B.db.group=true; B.db.smartGroup=true; B.db.groupNeed=2
B.db.buffs={fort=true,pof=true}
aura('player',10938,'Power Word: Fortitude',1800,1800)
aura('party1',10938,'Power Word: Fortitude',20,1800)
aura('party2',10938,'Power Word: Fortitude',20,1800)
refresh()
assert(B.action and B.action.id==10938 and not B.action.groupCast, 'expected single R6 (10938), got '..tostring(B.action and B.action.id))
''')

test('1.34.15: Single Blessing of Kings refreshes expiring Greater Blessing of Kings', PARTY_SETUP + '''
playerClass='PALADIN'; spells={}; book={}
spell(20217,'Blessing of Kings',20)
spell(25898,'Greater Blessing of Kings',60)
bags[21177]=0 -- Out of Symbol of Kings so single BoK must refresh
B.db.group=true; B.db.smartGroup=true; B.db.buffs={bok=true,gbok=true}
aura('player',25898,'Greater Blessing of Kings',1800,1800)
aura('party1',25898,'Greater Blessing of Kings',20,1800)
aura('party2',25898,'Greater Blessing of Kings',1800,1800)
refresh()
assert(B.action and B.action.id==20217 and B.action.target=='party1', 'expected BoK 20217 on party1, got '..tostring(B.action and B.action.id))
''')

test('1.34.15: Stronger-rank Missing schedules wake at threshold crossing for matching group spell', PARTY_SETUP + '''
playerClass='PRIEST'; spells={}; book={}
spell(10937,'Power Word: Fortitude',48) -- PW:F R5 (weaker single)
spell(21564,'Prayer of Fortitude',60)   -- PoF R2 (matching L60 group)
bags[17029]=10 -- Sacred Candle
B.db.group=true; B.db.smartGroup=true; B.db.groupNeed=2; B.db.seconds=300
B.db.buffs={fort=true,pof=true}
aura('player',21564,'Prayer of Fortitude',3600,3600)
aura('party1',21564,'Prayer of Fortitude',310,3600)
aura('party2',21564,'Prayer of Fortitude',310,3600)
refresh()
assert(not B.action, 'still above 300s threshold')
advance(12)
assert(B.action and B.action.id==21564 and B.action.groupCast, 'expected PoF R2 wake after crossing 300s threshold')
''')

test('1.34.15: Mage familiar scroll 5s confirmation window handles 3.2s summon completion', '''
local B=BuffTap
playerClass='MAGE'; UnitLevel=function() return 60 end
for _,b in ipairs(B.Buffs) do B.db.buffs[b.key]=false end
B.db.consumablesEnabled=true
B.db.consumableFamilies.utility=true
B.db.consumableFamilies['utility:277493']=true
stock(277493,1302303)
refresh()
assert(B.action and B.action.itemID==277493)
B.button.scripts.PreClick(nil,'LeftButton',true)
B.button.scripts.PostClick(nil,'LeftButton',true)
advance(3.2)
bags[277493]=4
B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','cast-fam',1302303)
assert(B.confirmedItems and B.confirmedItems['utility:277493'], 'familiar cast at 3.2s must confirm within 5s window')
''')

test('1.34.15: Mage SyncReadiness preserves readinessPending when only mana gem is enabled', '''
local B=BuffTap
playerClass='MAGE'; spells={}; book={}
spell(759,'Conjure Mana Agate',28)
B.db.helperManaGem=true
B.readinessPending={key='manaGem',untilAt=now+8}
B.readinessRegistration=nil
B:SyncReadiness()
assert(B.readinessPending and B.readinessPending.key=='manaGem', 'SyncReadiness must not wipe Mage readinessPending')
''')

test('1.34.15: Dismissing Resurrection reminder hides it instead of creating a zombie reminder', '''
local B=BuffTap
playerClass='PRIEST'; spells={}; book={}
spell(2006,'Resurrection',10)
B.db.reviveEnabled=true; B.db.helperDismiss=true; B.db.helperDismissMinutes=10
UnitIsDead=function(u) return u=='party1' end
UnitIsGhost=function() return false end
refresh()
assert(B.action and B.action.source=='revive' and B.action.target=='party1')
B.button.scripts.PreClick(B.button,'RightButton',false)
B.button.scripts.PreClick(B.button,'RightButton',true); B.button.scripts.PostClick(B.button,'RightButton',true)
B.button.scripts.PostClick(B.button,'RightButton',false)
advance(0.1)
assert(not B.action or B.action.source~='revive', 'dismissed resurrection must not stay selected')
''')

test('1.34.15: PVP_TIMER_UPDATE disarms PvP-unsafe group action immediately', PARTY_SETUP + '''
IsInInstance=function() return false,'none' end
B.db.pvpProtection=true; B.db.group=true; B.db.buffs.thorns=false
local timerRunning=false
UnitIsPVP=function(u) return u=='player' or u=='party1' end
IsPVPTimerRunning=function() return timerRunning end
aura('player',5232,'Mark of the Wild'); aura('party2',5232,'Mark of the Wild')
refresh()
assert(B.action and B.action.target=='party1', 'armed while player permanently PvP-flagged')
timerRunning=true
B.events.scripts.OnEvent(nil,'PVP_TIMER_UPDATE')
advance(0.05)
assert(not B.action, 'PVP_TIMER_UPDATE must trigger refresh and block flagged party1 while unflag timer runs')
''')

test('1.34.15: Combat safety on soulMenu, resetConfirm, and CombatCleanse PLAYER_REGEN_DISABLED', '''
local B=BuffTap
playerClass='WARLOCK'; B:Options()
local f=B.options
local hw=B.helperWindow
assert(hw and hw.soulMenu and f.resetConfirm)
hw.soulMenu:Show()
f.resetConfirm:Show()
combat=true
hw.soulMenu.scripts.OnKeyDown(hw.soulMenu,'A')
hw.soulMenu.scripts.OnShow(hw.soulMenu)
f.resetConfirm.scripts.OnKeyDown(f.resetConfirm,'A')
f.resetConfirm.scripts.OnShow(f.resetConfirm)
combat=false
local syncCalls=0
local origSync=B.SyncCombatCleanse
B.SyncCombatCleanse=function(...) syncCalls=syncCalls+1; return origSync(...) end
B.combatCleanseEvents.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED')
assert(syncCalls==0, 'CombatCleanse must not run SyncCombatCleanse on PLAYER_REGEN_DISABLED')
''')

# 1.34.15 Batch B: ItemSetups BG, Supplies auto-coating & minLevel & resting, CombatExpiry Battle Shout, NearbyGroupActions, Profiles
test('1.34.15: ItemSetups does not activate Raids setup inside Battlegrounds', '''
local B=BuffTap
equipWeapon(16,19019)
stock(20749,25122)
B.db.weaponReminder=false
B.itemEditScopes={weapons='raids'}
B:SetEditorPreference('weaponReminder',true)
B:EditorSettings('weapons').weaponCoatings.main='brilliant-wizard-oil'
IsInRaid=function() return true end
IsInInstance=function() return true,'pvp' end
B:ClearItemSetupPass()
assert(B:Preference('weaponReminder')==false, 'raid item setup must not activate in battlegrounds')
IsInInstance=function() return true,'raid' end
B:ClearItemSetupPass()
assert(B:Preference('weaponReminder')==true, 'raid item setup activates in actual raids')
''')

test('1.34.15: Supplies enforces minLevel so over-level items report unusable', '''
local B=BuffTap
equipWeapon(16,19019)
B.db.suppliesEnabled=true; B.db.weaponReminder=true
B.db.weaponCoatings.main='brilliant-wizard-oil'
items[20749]={name='Brilliant Wizard Oil',icon=134727,spell=25122,minLevel=45}
bags[20749]=10
B.supplyInventoryReady=true; B:InvalidateSupplies(true)
local entries=B:SyncSupplies(true)
local found
for _,e in ipairs(entries) do if e.key=='coating:brilliant-wizard-oil' then found=e end end
assert(found and found.count==10 and found.state=='ok', 'expected count 10 at L60')
UnitLevel=function() return 35 end
B:InvalidateSupplies(true); entries=B:SyncSupplies(true)
for _,e in ipairs(entries) do if e.key=='coating:brilliant-wizard-oil' then found=e end end
assert(found and found.count==0 and found.state=='unusable', 'over-level oils must report unusable in Supplies')
''')

test('1.34.15: Supplies alerts and Ready Check fire while resting in town with pauseResting enabled', '''
local B=BuffTap
B.db.suppliesEnabled=true; B.db.suppliesChat=true; B.db.suppliesReadyCheck=true
B.db.pauseResting=true
IsResting=function() return true end
B.db.supplyCustom={17020}
items[17020]={name='Arcane Powder',icon=133848}; bags[17020]=0
B.supplyInventoryReady=true; B:InvalidateSupplies(true)
prints={}
B:SyncSupplies(false)
local warned=false
for _,line in ipairs(prints) do if line:find('Low supplies',1,true) then warned=true end end
assert(warned, 'Supplies low-stock chat alert must fire while resting in town')
prints={}
B:SuppliesEvent('READY_CHECK')
local reported=false
for _,line in ipairs(prints) do if line:find('Supply check:',1,true) then reported=true end end
assert(reported, 'Supplies ready check report must fire while resting in town')
''')

test('1.34.15: CombatExpiry tracks Warrior Battle Shout and updates expiresAt on in-combat recast', '''
local B=BuffTap
playerClass='WARRIOR'; spells={}; book={}
spell(6673,'Battle Shout',1)
B.db.combatExpiry=true; B.db.buffs['battle-shout']=true
aura('player',6673,'Battle Shout',25,120)
B:PlanCombatExpiry()
assert(B.combatExpiryPlan and #B.combatExpiryPlan.entries==1 and B.combatExpiryPlan.entries[1].key=='battle-shout')
combat=true
B:StartCombatExpiry()
advance(10)
B:CombatExpiryCast(6673)
assert(B.combatExpiryPlan.entries[1].expiresAt>now+100, 'in-combat recast must refresh planned.expiresAt')
''')

test('1.34.15: Blank new profile and profile reset keep nearbyWhileResting false', '''
local B=BuffTap
B.db.pauseResting=false
B:CreateSettingsProfile('FreshBlank',false)
assert(B.db.nearbyWhileResting==false, 'new blank profile must start with nearbyWhileResting==false')
B.db.nearbyWhileResting=true; B.db.pauseResting=false
B:ResetSettingsProfile()
assert(B.db.nearbyWhileResting==false, 'reset profile must revert nearbyWhileResting to false')
''')

test('1.34.15: Blacklist Block target preserves Forever surname and GroupCheck toggle keeps closed Settings closed', '''
local B=BuffTap
UnitName=function(u) if u=='target' then return 'Bob','Moonweaver' end; return 'Tester' end
B:Options(); B.options:Hide()
B.options.blackTarget.scripts.OnClick()
assert(B:BlacklistStore('player')['bob moonweaver'], 'Block target must record full Forever name with surname')
assert(not B.options:IsShown())
B:OpenGroupCheck('party')
local toggle=B.coverageFrame.toggles[1]
toggle:SetChecked(false); toggle.scripts.OnClick(toggle)
assert(not B.options:IsShown(), 'GroupCheck toggle must not reopen closed Settings window')
''')

test('1.34.15: Late item spellID schedules backoff timer instead of stalling forever', '''
local B=BuffTap
local calls=0
local hasSpell=false
C_Item.RequestLoadItemDataByID=function() calls=calls+1; return true end
C_Item.GetItemInfo=function(id) return 'Late Scroll','item:'..id,1,1,1,'Consumable','',20,'',134939 end
C_Item.GetItemSpell=function(id) if hasSpell then return 'Scroll',8115 end; return nil,nil end
B:ConsumableItemInfo(3012)
assert(calls==1)
B.events.scripts.OnEvent(nil,'ITEM_DATA_LOAD_RESULT',3012,true)
assert(not B.timers['item-data:3012'])
B.itemMeta[3012]=nil
B:ConsumableItemInfo(3012)
assert(calls==1 and B.timers['item-data:3012'], 'backoff timer must be re-scheduled for remaining window')
hasSpell=true
advance(10.5)
assert(calls==2)
''')

test('1.34.15: CaptureBinding nearby title, Consumable Picker scope labels, and 1.34.12 SettingsFinder entries', '''
local B=BuffTap
playerClass='PALADIN'; B:Options()
B:CaptureBinding('nearby')
assert(B.capture.hint:GetText():find(B:Text('Set Nearby key'),1,true), 'Nearby capture must display Set Nearby key')
B.capture:Hide()
B.itemEditScopes={consumables='raids'}
B:ChooseConsumable(B:ConsumableFamily('food'))
assert(B.itemPicker.title:GetText():find(B:Text('Raids only'),1,true), 'Picker title must show Raids only scope')
B.itemPicker:Hide()
local hits=B:FindSettings('dungeon tank')
local foundTank=false
for _,h in ipairs(hits or {}) do if h.entry and h.entry.id=='buffs.dungeonTank' then foundTank=true end end
assert(foundTank, 'SettingsFinder must find Only as dungeon tank for Paladin')
local labelHits=B:FindSettings('left side labels')
local foundText=false
for _,h in ipairs(labelHits or {}) do if h.entry and h.entry.id=='look.buff.text' then foundText=true end end
assert(foundText, 'SettingsFinder must find Text / label position for side labels')
''')

test('1.34.15: NearbyGroupActions respects Paladin Blessing Assignments and role filters', PARTY_SETUP + '''
playerClass='PALADIN'; spells={}; book={}
spell(19740,'Blessing of Might',4); spell(19742,'Blessing of Wisdom',14)
B:InitDB()
B.db.group=true; B.db.nearbyEnabled=true; B.db.nearbyBuffing=true
B.db.buffs={bom=true,bow=true}
B:SetBlessingPlanMode('Party',0,'class')
B:SetGroupBlessingSettings('MAGE','bow','fixed',nil,false,'Party')
UnitClass=function(u) if u=='party1' then return 'Mage','MAGE' end; return 'Paladin','PALADIN' end
UnitGUID=function(u) if u=='nameplate1' then return 'Player-party1' end; return 'Player-'..u end
local actions=B:NearbyGroupActions('nameplate1')
assert(#actions==1 and actions[1].id==19742, 'Mage assigned Wisdom must only receive Wisdom in NearbyGroupActions')
''')

test('1.34.15: IconEffects keeps effect-urgency timer armed for expiring buff', '''
local B=BuffTap
B.db.effectStyle='soft'; B.db.effectUrgency=true; B.db.seconds=300
aura('player',5232,'Mark of the Wild',260,1800)
refresh()
assert(B.action and B.action.needState=='expiring')
assert(B.timers and B.timers['effect-urgency'], 'effect-urgency timer must stay armed after ApplyIconEffect')
''')

test('1.34.15: Situations per-spec default reset reverts base override and ImportSettings clears absent nil-default keys', '''
local B=BuffTap
B.db.buffs.thorns=false
B.GetNumTalentGroups=function() return 2 end
GetNumTalentGroups=function() return 2 end
GetActiveTalentGroup=function() return 1 end
B.db.situationSettings=B.db.situationSettings or {}
B.db.situationSettings.specEnabled={buffs=true}
B:SetSpecValue(1,'buffs','buffs',nil,'thorns')
local preview=B:SituationPreview('solo','buffs',1)
assert(preview.buffs.thorns==nil, 'per-spec default reset must revert base override to nil')
-- ImportSettings clears absent nil-default keys like effectStyle and soloGroupVersion
B.db.effectStyle='orbit'; B.db.soloGroupVersion='group'
local exported=B:ExportSettings(false)
B.db.effectStyle=nil; B.db.soloGroupVersion=nil
local cleanExport=B:ExportSettings(false)
B.db.effectStyle='orbit'; B.db.soloGroupVersion='group'
local ok=B:ImportSettings(cleanExport)
assert(ok and B.db.effectStyle==nil and B.db.soloGroupVersion==nil, 'ImportSettings must clear absent nil-default keys')
assert(B:ImportSettings(exported) and B.db.effectStyle=='orbit' and B.db.soloGroupVersion=='group')
''')


test('1.34.15: Cached TOC loader preserves the native addon name', """
local B=BuffTap
local calls=0
B.InitDB=function() calls=calls+1 end
B.events.scripts.OnEvent(nil,'ADDON_LOADED','OtherAddon')
assert(calls==0)
B.events.scripts.OnEvent(nil,'ADDON_LOADED','BuffTap')
assert(calls==1)
""")

TALENT_CHECK_SETUP = PARTY_SETUP + """
B.db.helperCoverage=true; B.db.groupCheckAuto='all'
B.db.groupCheckChecks={food=false,flask=false,elixirs=false}
UnitClass=function(u)
  local class=u=='party2' and 'PRIEST' or 'DRUID'
  return class,class
end
aura('party1',14752,'Divine Spirit')
"""

test('1.34.15: Losing the last observed Divine Spirit updates strip and Details', TALENT_CHECK_SETUP + """
B:UpdateGroupCheckStrip(true)
local strip=B.groupCheckStrip
assert(strip:IsShown() and strip.context.providers.spiritSeen)
auras.party1={}
strip.scripts.OnEvent(strip,'UNIT_AURA','party1')
advance(.65)
assert(strip:IsShown() and not strip.context.providers.spiritSeen)
for _,chip in ipairs(strip.chips) do
  assert(not chip:IsShown() or chip.gap.column.key~='spirit')
end
aura('party1',14752,'Divine Spirit')
B:OpenGroupCheck()
local details=B.coverageFrame
assert(details:IsShown() and details.context.providers.spiritSeen)
auras.party1={}
details.scripts.OnEvent(details,'UNIT_AURA','party1')
advance(.65)
assert(details:IsShown() and not details.context.providers.spiritSeen)
""")

test('1.34.15: Quick-strip aura updates keep the periodic full poll scheduled', TALENT_CHECK_SETUP + """
B:UpdateGroupCheckStrip(true)
local strip=B.groupCheckStrip
local slot='group-check-strip-poll'
local initialPoll=B.timers[slot]
assert(initialPoll and strip:IsShown())
for i=1,3 do
  strip.scripts.OnEvent(strip,'UNIT_AURA','party2')
  advance(.6)
  assert(B.timers[slot]==initialPoll)
end
advance(1.3)
assert(B.timers[slot] and B.timers[slot]~=initialPoll)
""")

MAINTENANCE_COOLDOWN = """
local B=BuffTap
local originalCooldown=C_Spell.GetSpellCooldown
local started=now
C_Spell.GetSpellCooldown=function(id)
  if id==maintenanceID and now<started+2 then
    return {startTime=started,duration=2,isEnabled=true,isActive=true}
  end
  return originalCooldown(id)
end
refresh()
assert(B.cooldownBlocked and B.nextWakeDelay and B.nextWakeDelay<2.1)
"""

test('1.34.15: An ordinary buff reminder preserves the cleanse cooldown wake', """
local maintenanceID=2782
spell(maintenanceID,'Remove Curse')
BuffTap.db.cleanseEnabled=true
local getAura=C_UnitAuras.GetAuraDataByIndex
C_UnitAuras.GetAuraDataByIndex=function(unit,index,filter)
  if unit=='player' and filter=='HARMFUL' then
    if index==1 then return {spellId=8552,name='Curse of Weakness',dispelName='Curse',duration=30,expirationTime=now+30} end
    return nil
  end
  return getAura(unit,index,filter)
end
""" + MAINTENANCE_COOLDOWN + """
assert(B.action and B.action.source~='cleanse')
advance(2.25)
assert(B.action and B.action.source=='cleanse')
""")

test('1.34.15: A resurrection reminder wakes when its cooldown ends with no cast event', """
local maintenanceID=2006
playerClass='PRIEST'; spells={}; book={}
spell(maintenanceID,'Resurrection',10)
BuffTap.db.reviveEnabled=true
UnitIsDead=function(unit) return unit=='party1' end
UnitIsGhost=function() return false end
""" + MAINTENANCE_COOLDOWN + """
assert(not B.action)
advance(2.25)
assert(B.action and B.action.source=='revive' and B.action.target=='party1')
""")

if __name__ == '__main__':
    print('AUDIT_13415', len(tests), 'PASS', len(failures), 'FAIL')
    if failures:
        raise SystemExit(1)
