"""Lifecycle regressions from the independent review, with intended behavior asserted."""
from test_bufftap import test

test('Neon role priorities and skips persist across InitDB', '''
local B=BuffTap; playerClass='PALADIN'; B:InitDB()
B:SetBlessingRolePriority('TANK','WARRIOR',{'bok','bom'},'Party')
B:SetBlessingRoleChoice('HEALER','PRIEST','skip','Party')
B.db.blessingSelf={choice='bow',raidChoice='bos'}; B:InitDB()
assert(B.db.blessingRoleChoices.Party.TANK.WARRIOR=='priority')
assert(B.db.blessingRoleChoices.Party.HEALER.PRIEST=='skip')
assert(B.db.blessingSelf.choice=='bow' and not B.db.blessingSelf.raidChoice)
''')

for spell_id in [71,5487,9634,25780]:
    test(f'Neon tank inference uses modern readable aura {spell_id}', f'''
local B=BuffTap; B.db.roleGuess=true; aura('party1',{spell_id},'Tank form',600,600)
assert(B:UnitRole('party1')=='TANK'); combat=true; B.roleCache=nil
assert(B:UnitRole('party1')==nil)
''')

for cls,kind,own,other,cure in [('DRUID','Poison',2893,552,8946),('PRIEST','Disease',552,2893,528)]:
    test(f'Neon {cls} Abolish suppresses only its own dispel type', f'''
local B=BuffTap; playerClass='{cls}'; spells={{}}; book={{}}; auras={{}}
spell({own},'Abolish',26); spell({cure},'Cure',14); B:InitDB(); B.db.cleanseEnabled=true
local helpful={other}
C_UnitAuras.GetAuraDataByIndex=function(u,i,filter)
 if i~=1 then return end
 if filter=='HARMFUL' then return {{name='Affliction',dispelName='{kind}',spellId=999,duration=10,expirationTime=now+1}} end
 return {{name='Abolish',spellId=helpful,duration=20,expirationTime=now+15}}
end
assert(B:CleanseNeed('party1',B:CleanseAbilities()))
helpful={own}; assert(not B:CleanseNeed('party1',B:CleanseAbilities()))
''')

for cls in ['HUNTER','WARLOCK','PALADIN']:
    test(f'Neon core unghost event survives readiness toggles on {cls}', f'''
local B=BuffTap; playerClass='{cls}'; B:InitDB(); B.db.helperPet=true; B.db.helperOath=true; B:SyncReadiness()
B.db.helperPet=false; B.db.helperOath=false; B.db.helperSoulstone=false; B.db.helperHealthstone=false; B:SyncReadiness()
assert(B.events.registered.PLAYER_UNGHOST)
''')

test('Neon flash-once timers cannot mutate combat icon', '''
local B=BuffTap; B.db.effectStyle='pulse'; B.db.effectOnce=true; refresh()
local touched=false; B.button.glow.Show=function() if combat then touched=true end end
B.button.glow.Hide=function() if combat then touched=true end end
combat=true; safety('blocked'); B.events.scripts.OnEvent(B.events,'PLAYER_REGEN_DISABLED'); advance(4)
assert(not touched)
''')

test('Neon nearby binding has secure release and resumes after safety state', '''
local B=BuffTap; B:ApplyNearbyBinding(); local owner=B.nearbyBindingOwner
assert(owner and owner.protected and owner.driver)
bindings.F8='old'; combat=true; owner.secure=true
assert(loadstring('local self,newstate=...; '..owner.attrs['_onstate-safety']))(owner,'blocked')
assert(not bindings.F8); owner.secure=false; combat=false
B.nearbyBindingSignature='stale'; owner.scripts.OnAttributeChanged(owner,'state-safety','ready')
assert(not B.nearbyBindingSignature)
''')

test('Neon last-flask consumption restocks without false quarantine', '''
local B=BuffTap; consumables('flask'); stock(13510,17626); bags[13510]=1; refresh()
assert(B.action and B.action.itemID==13510); B:BeforeConsumableClick(B.action); bags[13510]=0; B:ObserveConsumableUse(17626)
assert(B.confirmedItems.flask.id==13510)
aura('player',17626,'Titans',7200,7200); B:InvalidateConsumables(); refresh(); assert(not B.confirmedItems.flask)
now=now+7300; auras.player={}; B:InvalidateAura('player'); bags[13510]=1; B:InvalidateConsumables(); refresh()
assert(B.action and B.action.itemID==13510); assert(not (B.effectPauses or {})[13510])
''')

test('Neon resting categories independently allow supported consumable', '''
local B=BuffTap; consumables('food'); stock(250071,1248401); B.db.consumablesInstanceOnly=false; B.db.consumableLocations.food='everywhere'
IsResting=function() return true end; B.db.pauseResting=true; B.db.consumablesPauseResting=false
refresh(); assert(B.action and B.action.source=='consumable',B.reason)
assert(not B:ActionPauseReason(B.action)); B.db.consumablesPauseResting=true
assert(B:ActionPauseReason(B.action)=='resting'); refresh(); assert(not B.action)
''')

test('Neon class filter first edit preserves other classes in both scopes', '''
local B=BuffTap; local def=B:FindBuff('thorns')
assert(B:TargetClassAllowed(def,'MAGE',false) and not B:TargetClassAllowed(def,'MAGE',true))
B:SetTargetClassAllowed(def,'WARRIOR',false)
assert(B:TargetClassAllowed(def,'MAGE',false) and not B:TargetClassAllowed(def,'MAGE',true))
assert(not B:TargetClassAllowed(def,'WARRIOR',false) and not B:TargetClassAllowed(def,'WARRIOR',true))
B:ResetTargetClasses(def); assert(B:TargetClassAllowed(def,'WARRIOR',true))
''')

test('Neon manual thanks retains different numeric buffs and missing spell ID', '''
local B=BuffTap; B.db.helperThanks=true; B.db.manualThanks=true; B.db.helperThanksOutsiders=true
IsInInstance=function() return false end; IsInGroup=function() return false end; IsInRaid=function() return false end
IsResting=function() return false end; UnitNameFromGUID=function() return 'Kind','Player' end
for _,a in ipairs({{spellId=1126,name='Mark'},{spellId=5232,name='Higher Mark'},{name='Unknown buff'}}) do a.casterGUID='Player-999'; B:OfferManualThanks(a) end
local e=B.manualThanksQueue['Player-999']; assert(e and e.buffs[1126]=='Mark' and e.buffs[5232]=='Higher Mark' and e.buffs['Unknown buff'])
''')

test('Neon combat diagnostics tolerate secret records and unavailable API', '''
local B=BuffTap; combat=true
C_UnitAuras.GetAuraDataByIndex=function(u,i) if i==1 then return setmetatable({secret=true},{__index=function() error('secret') end}) end end
assert(B:CombatProbeReading('test').casterSecret==1); C_UnitAuras=nil; assert(B:CombatProbeReading('test').auras==0)
''')

test('Neon group fallback cleanup and terminal error survive subsequent scroll', '''
local B=BuffTap; B.groupAttempt={id=21850,scope='gotw:raid',at=now,db=B.db,context='Party',recipients={}}
B:UseGroupSingles(B.groupAttempt,'test',60); assert(B:GroupFallbackBlocked({groupFallbackScope='gotw:raid'}))
B:CreateSettingsProfile('Clean',false); assert(not B:GroupFallbackBlocked({groupFallbackScope='gotw:raid'}))
SPELL_FAILED_LOWLEVEL='Target is too low level'; SPELL_FAILED_NOT_READY='Spell is not ready yet.'
B:BeginGroupAttempt({id=21850,groupCast=true,groupFallbackScope='gotw:raid',groupRecipients={}})
B:GroupFallbackEvent('UI_ERROR_MESSAGE',1,SPELL_FAILED_LOWLEVEL); B:GroupFallbackEvent('UNIT_SPELLCAST_FAILED','player','cast-1',21850)
B:GroupFallbackEvent('UI_ERROR_MESSAGE',1,SPELL_FAILED_NOT_READY); advance(1.1)
assert(B:GroupFallbackBlocked({groupFallbackScope='gotw:raid'}))
''')

test('Neon right-click preserves nearby cast-result state', '''
local B=BuffTap; B:CreateNearbyWindow(); B.nearbyResult={guid='Player-1'}; B.nearbyCastAttempt={id=1126}
local row=B.nearbyFrame.rows[1]; row.scripts.PreClick(row,'RightButton',true); row.scripts.PreClick(row,'RightButton',false)
assert(B.nearbyResult and B.nearbyCastAttempt)
''')

test('Neon nil aura instance is not indexed by return-favor scanner', '''
local B=BuffTap; B.db.nearbyEnabled=true; B.db.nearbyReturnFavor=true
C_UnitAuras.GetAuraDataByIndex=function(u,i) if i==1 then return {expirationTime=now+600,sourceUnit='party1'} end end
B:ScanFavors(); assert(not next(B.favorAuras))
''')

test('Neon healer Soulstone waits rather than silently switching to self', '''
local B=BuffTap; playerClass='WARLOCK'; B:InitDB(); B.db.soulstoneParty='healer'
UnitGroupRolesAssigned=function(u) return u=='party1' and 'HEALER' or 'DAMAGER' end
C_Item.IsItemInRange=function(id,u) return u=='player' end
assert(not B:SoulstoneTarget(16896,{'player','party1'})); assert(B:SoulstoneTarget(16896,{'player'})=='player')
''')

test('Neon BG raid settings use the raid context consistently', '''
local B=BuffTap; IsInRaid=function() return true end; IsInInstance=function() return true,'pvp' end; B:SyncSituation()
assert(B:ActiveGroupContext()=='Raid' and B:BlessingContext()=='Raid')
''')

test('Neon party chat reaches the instance group in a premade dungeon', '''
local B=BuffTap; LE_PARTY_CATEGORY_INSTANCE=2; LE_PARTY_CATEGORY_HOME=1; IsInGroup=function() return true end
IsInInstance=function() return true,'party' end; IsInRaid=function() return false end; UnitInParty=function() return true end
B.db.groupRequests=true; B.db.groupRequestPartyChat=true
assert(B:GroupRequestChannel({unit='party1',guid='Player-party1',class='DRUID'})=='INSTANCE_CHAT')
''')

test('Neon camp independently observes death and corpse revival', '''
local B=BuffTap; for _,e in ipairs({'PLAYER_DEAD','PLAYER_ALIVE','PLAYER_UNGHOST'}) do assert(B.campingEvents.registered[e]) end
''')

test('Neon unlearned Target recipient classes stay configurable', '''
local B=BuffTap; playerClass='PRIEST'; spells={}; book={}; B:InitDB(); B:Options()
local seen=false; for _,row in pairs(B.options.targetRows) do if row.def.key=='fearward' or row.def.name=='Fear Ward' then assert(row.classes:IsShown()); seen=true end end
assert(seen)
''')

test('Neon onboarding copy cancel does not silently apply defaults', '''
local B=BuffTap; B.db.welcomeSeen=false; B:ShowOnboarding(true); B:OnboardingCopyPage(); B:DismissOnboarding()
assert(not B.db.welcomeSeen); assert(B.onboarding.stage~='copy')
combat=true; B.onboarding.scripts.OnEvent(B.onboarding,'PLAYER_REGEN_DISABLED'); assert(not B.onboarding:IsShown())
''')

test('Neon searchable settings match class capabilities', '''
local B=BuffTap; playerClass='MAGE'; B:InitDB(); B:Options()
for _,r in ipairs(B:FindSettings('resurrection')) do assert(r.entry.id~='cleanse.revive') end
playerClass='SHAMAN'; B:InitDB(); B:Options()
for _,r in ipairs(B:FindSettings('pets')) do assert(r.entry.id~='groups.pets') end
''')

test('Neon reusable equipment is not consumable low stock', '''
local B=BuffTap; B.db.consumablesEnabled=true; B.db.consumableFamilies.utility=true; B.db.consumableFamilies['utility:13937']=true
B.db.suppliesEnabled=true; B:InitSupplies()
for _,e in ipairs(B:SupplyDefinitions()) do for _,id in ipairs(e.ids or {}) do assert(id~=13937 and id~=10030) end end
''')

test('Neon cross-class import preserves destination class tools', '''
local B=BuffTap; playerClass='WARRIOR'; B:InitDB(); local text=B:ExportSettings()
playerClass='PALADIN'; B:InitDB(); B:SetBlessingRolePriority('TANK','WARRIOR',{'bok','bom'},'Party')
B.db.combatCleanse=true; B.db.combatCleanseGroup=true; B.db.combatGrid={size=28}
assert(B:ImportSettings(text)); assert(B.db.blessingRolePriorities.Party.TANK.WARRIOR[1]=='bok')
assert(B.db.combatCleanse and B.db.combatCleanseGroup and B.db.combatGrid.size==28)
''')

test('Neon older same-class imports retire obsolete situation layers', '''
local B=BuffTap; B.db.situationSettings.party={buffs={seconds=90}}; local text=B:ExportSettings()
B.db.situationSettings.party={}; B:InitDB(); assert(B:ImportSettings(text)); assert(not B:SituationLegacy('buffs'))
''')

test('Neon slash choices address the active spec and clear aspect coverage', '''
local B=BuffTap; GetNumSpecGroups=function() return 2 end; C_SpecializationInfo={GetActiveSpecGroup=function() return 1 end}
B:SetSpecEnabled(true); B:SetSpecValue(1,'buffs','buffs',true,'motw')
SlashCmdList.BUFFTAP('disable motw'); assert(not B:Enabled(B:FindBuff('motw')))
SlashCmdList.BUFFTAP('priority motw 99'); assert(B:Preference('priorities').motw==99)
''')

test('Neon quick checklist resolves the parent and BG picker stays usable', '''
local B=BuffTap; GetNumSpecGroups=function() return 2 end; C_SpecializationInfo={GetActiveSpecGroup=function() return 1 end}
B:SetSpecEnabled(true); IsInInstance=function() return true,'pvp' end; B:SyncSituation(); B:Options()
B:ChooseConsumable(B:ConsumableFamily('food'),nil,'pvp'); assert(B.itemPicker)
IsInInstance=function() return false end; B:SyncSituation(); B.db.helperQuick=true
stock(9187,11334); stock(13452,17538); B:InvalidateConsumables()
local child=B:ElixirFamilyFor(9187); B:ShowQuickChoices({source='consumable',familyKey=child.key,itemID=9187})
assert(B.quickChoices.family.multi); local n=0; for _,r in ipairs(B.quickChoices.rows) do if r:IsShown() then n=n+1 end end; assert(n==2)
''')

test('Neon imported invalid spec timing and malformed blacklist are normalized', '''
local B=BuffTap; B.db.blockedPlayers={Jaina=true,['Arthas|bad']=true}; B:InitDB()
assert(B.db.blockedPlayers.jaina and not B.db.blockedPlayers.Jaina and not B.db.blockedPlayers['Arthas|bad'])
GetNumSpecGroups=function() return 2 end; C_SpecializationInfo={GetActiveSpecGroup=function() return 1 end}
B:SetSpecEnabled(true); B.db.situationSettings.spec[1]={buffs={seconds=120}}; B:InitDB(); B:SyncSituation()
assert(B:Preference('seconds')~=120)
''')

test('Neon UTF8 player names are removed from reports in C locale', '''
local B=BuffTap; os.setlocale('C'); UnitName=function() return 'Élodie' end
B:RememberReportName('Élodie'); B.reason='Ready for Élodie'; local text=B:ReportText('live',true)
assert(not text:find('Élodie',1,true)); B.db.enabled=false
assert(not table.concat(B:WhyNothingLines(),'\\n'):find('/bt on',1,true))
''')

test('Neon profile words do not become global player-name replacements', '''
local B=BuffTap; B.profileDB.GetCurrentProfile=function() return 'Default' end
local lines=B:SoloThanksDiagnostics(); B.reason='Default state ready'; local text=B:ReportText('live',true)
assert(text:find('Default state',1,true)); local context=B:ReportText('debug',true)
assert(not context:find('profile=Default',1,true))
''')

test('Neon known Paladin ownership blocks only that provider', '''
local B=BuffTap; playerClass='WARRIOR'; B:InitDB(); IsInGroup=function() return false end; IsInRaid=function() return false end
GetNumSubgroupMembers=function() return 0 end; UnitInParty=function() return false end; UnitInRaid=function() return nil end
UnitExists=function() return true end; B.db.nearbyEnabled=true; B.db.nearbyRequests=true; B.db.requestBuffs={bok=true,bom=true,bow=true}
aura('player',20217,'Kings'); local a=auras.player[1]; a.sourceUnit='nameplate1'
B.AuraCasterGUID=function() return 'Player-nameplate1' end
assert(not B:RequestableBuffs({unit='nameplate1',guid='Player-nameplate1',class='PALADIN'},'nearby'))
local list=B:RequestableBuffs({unit='nameplate2',guid='Player-nameplate2',class='PALADIN'},'nearby'); assert(list and #list==2)
local text=B:BuffRequestText(list); assert(text:find('Might',1,true) and not text:find('Wisdom',1,true))
a.expirationTime=GetTime()-1; B:InvalidateAura('player')
assert(B:RequestableBuffs({unit='nameplate1',guid='Player-nameplate1',class='PALADIN'},'nearby'))
a.sourceUnit=nil; B.AuraCasterGUID=function() return nil end; B:InvalidateAura('player')
assert(B:RequestableBuffs({unit='nameplate1',guid='Player-nameplate1',class='PALADIN'},'nearby'))
''')

test('Neon manual thanks restores its binding after secure state changes', '''
local B=BuffTap; B.db.helperThanks=true; B.db.manualThanks=true; B.db.helperThanksOutsiders=true; B.db.keys={'F7'}
IsInInstance=function() return false end; IsInGroup=function() return false end; IsInRaid=function() return false end
IsResting=function() return false end; UnitNameFromGUID=function() return 'Kind','Player' end; B.action=nil
B:OfferManualThanks({casterGUID='Player-999',spellId=1126,name='Mark'})
local owner=B.manualThanksBindingOwner; assert(bindings.F7=='BuffTapManualThanks:LeftButton')
owner:SetAttribute('state-safety','blocked'); assert(loadstring('local self,newstate=...; '..owner.attrs['_onstate-safety']))(owner,'blocked')
owner:SetAttribute('state-safety','ready'); B:UpdateManualThanks(); assert(bindings.F7=='BuffTapManualThanks:LeftButton')
''')

test('Neon import bounds reject oversized data and accept realistic large blacklist', '''
local B=BuffTap; B.db.blockedPlayers={}; for i=1,1500 do B.db.blockedPlayers['person'..i..' surname']=true end
local text=B:ExportSettings(); assert(#text>30000); assert(B:ImportSettings(text))
assert(not B:ImportSettings('BT1:'..string.rep('x',1048577)))
''')

test('Neon held mouse release cannot overwrite the initial item count', '''
local B=BuffTap; consumables('flask'); stock(13510,17626); bags[13510]=5; refresh()
local action=B.action; B:BeforeConsumableClick(action,true); bags[13510]=4; now=now+3
B:BeforeConsumableClick(action,false); assert(B.itemAttempts[13510].count==5)
B:ObserveConsumableUse(); assert(B.confirmedItems.flask.id==13510)
''')

test('Neon upgrading a migrated profile preserves its old local cleanse sound', '''
local B=BuffTap; rawset(B.db,'cleanseSound','harp'); B.profileDB.profile.cleanseSound=nil
B.profileLegacy=nil; B:ProfileSettings(B.db)
assert(B.profileDB.profile.cleanseSound=='harp' and rawget(B.db,'cleanseSound')==nil)
B:NormalizeAlerts(); assert(B.db.cleanseSound=='harp')
''')

test('Neon legacy class snapshots cannot reset newly copyable cleanse choices', '''
local B=BuffTap; local source=B.profileDB:GetCurrentProfile(); local character=B.profileDB.keys.char
B:SaveClassSetup(); B.profileDB.global.characterSetups[source][character].settings.cleanseEnabled=nil
B:CreateSettingsProfile('Destination',false); B.db.cleanseEnabled=false
assert(B:CopySettingsProfile(source,character)); assert(B.db.cleanseEnabled==false)
''')

for source,setting in [('consumable','consumablesPauseResting'),('weapon-reminder','weaponsPauseResting')]:
    test('Neon independent resting permission also governs '+source+' sounds', '''
local B=BuffTap; B.db.sound=true; B.db.pauseResting=true; IsResting=function() return true end
local action={source='''+repr(source)+''',key='review-item',target='player'}
B.db.'''+setting+'''=false; assert(B:PlayAlert('reminder',false,nil,action))
B.lastAlertSound=nil; B.db.'''+setting+'''=true; assert(not B:PlayAlert('reminder',false,nil,action))
''')

if __name__=='__main__':
    import test_bufftap as results
    print('NEON_REVIEW',len(results.tests),'PASS',len(results.failures),'FAIL')
    if results.failures: raise SystemExit(1)
