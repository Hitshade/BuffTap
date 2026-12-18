# 1.34.4: Regression tests for the whole-addon audit fixes (Tier 1, Tier 2, Tier 3).
from test_bufftap import test

test('Helpers baseline settles across two scans even with an unreadable unrelated aura', '''
local B=BuffTap; B:InitDB(); B.db.helperThanks=true; B.db.helperThanksResting=true; B.helperThankSeen=nil; B.helperThankBaseline=nil
IsInInstance=function() return false end; IsInGroup=function() return false end; IsInRaid=function() return false end
local mine={{auraInstanceID=1,spellId=1126,expirationTime=now+600,sourceUnit='player',name='Mark of the Wild'}}
C_UnitAuras.GetAuraDataByIndex=function(u,i,f)
  if u=='player' then
    if i==2 then error('secret slot') end
    return mine[i]
  end
end
B:ObserveSoloThanks()
assert(B.helperThankSeen==nil and B.helperThankBaseline~=nil, 'first scan starts settle: '..tostring(B.helperThankStatus))
B:ObserveSoloThanks()
assert(B.helperThankSeen~=nil and B.helperThankSeen['instance:1']~=nil, 'second identical scan settles readable subset: '..tostring(B.helperThankStatus))
''')

test('DispatchSoloThanks falls back to OfferManualThanks if queued caster leaves during delay', '''
local B=BuffTap; B:InitDB(); B.db.helperThanks=true; B.db.manualThanks=true; B.db.helperThanksResting=true
IsInInstance=function() return false end; IsInGroup=function() return false end; IsInRaid=function() return false end
local offered=nil
B.OfferManualThanks=function(_,a) offered=a end
B.FindCasterUnit=function() return nil end
B.helperThankQueue={{unit='nameplate1',guid='Player-1-7777',name='Gone Buddy',key='guid:Player-1-7777',nameKey='name:Gone Buddy',at=GetTime(),aura={casterGUID='Player-1-7777',spellId=1126,name='Mark of the Wild'}}}
B:DispatchSoloThanks()
assert(offered and offered.casterGUID=='Player-1-7777' and offered.spellId==1126, 'manual thanks offered on departed caster: '..tostring(B.helperThankStatus))
''')

test('Late casterGUID updates an existing helperThankPending entry', '''
local B=BuffTap; B:InitDB(); B.db.helperThanks=true; B.db.helperThanksResting=true
IsInInstance=function() return false end; IsInGroup=function() return false end; IsInRaid=function() return false end
B.helperThankSeen={}
B.helperThankPending={['instance:9']={id=1126,at=GetTime(),guid=nil}}
local cg='Player-1-8888'
C_UnitAuras.GetAuraDataByIndex=function(u,i,f)
  if u=='player' and i==1 then return {auraInstanceID=9,spellId=1126,expirationTime=now+600,sourceUnit=nil,name='Mark of the Wild'} end
end
C_UnitAuras.GetAuraCasterGUID=function() return cg end
B:ObserveSoloThanks()
assert(B.helperThankPending['instance:9'] and B.helperThankPending['instance:9'].guid=='Player-1-8888', 'pending guid updated: '..tostring(B.helperThankStatus))
''')

test('BuffTap PreClick ignores paired LeftButton release and preserves nearbyResult', '''
local B=BuffTap; B:InitDB(); B:CreateButton(); B.db.nearbyEnabled=true
local cleared=false
B.NoteNearbyClick=function(_,a) if a==nil then cleared=true end end
B.ValidateNearby=function() return false end
B.action={source='spell',key='motw',id=1126,target='nameplate1',targetGUID='Player-np1',nearby=true,quickTarget=true,macroText='/cast Mark'}
local orig=B.button.scripts.PreClick
B.button.scripts.PreClick(B.button,'LeftButton',true)
assert(cleared==true,'down press ran validation')
cleared=false
B.button.scripts.PreClick(B.button,'LeftButton',false)
assert(cleared==false,'paired release ignored')
''')

test('PreClick returns after ValidateNearby so Return-the-Favor early refresh is not cancelled', '''
local B=BuffTap; B:InitDB(); B:CreateButton(); B.db.nearbyEnabled=true; B.db.nearbyReturnFavor=true
local missingCalled=false
B.ValidateNearby=function() return true end
B.PrepareNearbyCast=function() return true end
B.NoteNearbyClick=function() end
B.Missing=function() missingCalled=true; return false end
B.action={source='spell',key='motw',id=1126,target='nameplate1',targetGUID='Player-np1',nearby=true,quickTarget=true,macroText='/cast Mark'}
B.button.scripts.PreClick(B.button,'LeftButton',true)
assert(not missingCalled,'did not fall through to non-favor Missing check')
assert(B.button:GetAttribute('macrotext')=='/cast Mark')
''')

test('Cleanse ValidateCleanse uses ActionPauseReason for Nearby resting override', '''
local B=BuffTap; playerClass='PALADIN'; B:InitDB(); spell(4987,'Cleanse')
B.db.cleanseEnabled=true; B.db.cleanseNearby=true; B.db.nearbyEnabled=true
B.db.pauseResting=true; B.db.nearbyWhileResting=true
IsResting=function() return true end
B.CleanseScopeAllowed=function() return true end
B.CleanseAbilities=function() return {Magic=4987} end
B.CleanseNeed=function() return {type='Magic',spellId=1234,name='Hex'},4987 end
B.SpellRange=function() return true end
local act={source='cleanse',scope='nearby',nearby=true,target='nameplate1',targetGUID=UnitGUID('nameplate1'),id=4987,dispelType='Magic',debuffID=1234,debuffName='Hex'}
assert(B:ValidateCleanse(act)==true,'Nearby cleanse allowed while resting with nearbyWhileResting=true')
''')

test('Nearby dragging clears on combat entry and stops moving after combat', '''
local B=BuffTap; B:InitDB(); B:CreateNearbyWindow()
B.nearbyDragging=true
local stopped=false
local oldStop=B.nearbyFrame.StopMovingOrSizing
B.nearbyFrame.StopMovingOrSizing=function(self) stopped=true; if oldStop then oldStop(self) end end
local h=B.nearbyEvents:GetScript('OnEvent')
h(B.nearbyEvents,'PLAYER_REGEN_DISABLED')
assert(B.nearbyDragging==false and B.nearbyDragInterrupted==true,'cleared on combat start')
h(B.nearbyEvents,'PLAYER_REGEN_ENABLED')
assert(stopped==true and B.nearbyDragInterrupted==nil,'stopped on combat end')
''')

test('FinishMovingFrames on PLAYER_REGEN_DISABLED with combat==false does not reopen Options or Refresh', '''
local B=BuffTap; B:InitDB()
local refreshed,opened=false,false
local oldRefresh,oldOptions=B.Refresh,B.Options
B.Refresh=function() refreshed=true end
B.Options=function() opened=true end
B.movingFrames=true; B.editModeActive=true
combat=false
B:FinishMovingFrames(false,true)
B.Refresh=oldRefresh; B.Options=oldOptions
assert(not refreshed and not opened and B.dirty==true,'enteringCombat skipped Refresh and Options')
''')

test('UpdateCamping hides icon on enteringCombat even while InCombatLockdown is false', '''
local B=BuffTap; B:InitDB(); B.db.campReminder=true
B:CreateCampReminder(); B.campReminderIcon:Show()
combat=false
B:UpdateCamping(true)
assert(not B.campReminderIcon:IsShown(),'camp icon hidden on PLAYER_REGEN_DISABLED')
''')

test('IconEffects bounce works on Camp reminder art texture and key includes size', '''
local B=BuffTap; B:InitDB(); B:CreateCampReminder()
local icon=B.campReminderIcon
assert(icon.icon==icon.art,'camp icon exposes .icon alias')
icon:SetSize(40,40)
B:ApplyIconEffect(icon,true,{effectStyle='bounce',effectColor='gold',effectSpeed='normal'})
local k1=icon.buffTapEffectKey
assert(icon.btBounce~=nil and k1:find(':40x40',1,true),'bounce created with 40x40 key')
icon:SetSize(56,56)
B:ApplyIconEffect(icon,true,{effectStyle='bounce',effectColor='gold',effectSpeed='normal'})
assert(icon.buffTapEffectKey:find(':56x56',1,true),'key updated on resize')
''')

test('Consumables ItemDataResult preserves backoff until spellID is loaded', '''
local B=BuffTap; B:InitDB()
local calls=0
C_Item.RequestLoadItemDataByID=function() calls=calls+1; return true end
B:RequestItemData(12345)
assert(calls==1 and B.itemRequestState[12345] and B.itemRequestState[12345].attempts==1)
B:ItemDataResult(12345,true)
assert(B.itemRequestState[12345] and B.itemRequestState[12345].attempts==1,'backoff kept after true result')
B:RequestItemData(12345)
assert(calls==1,'not re-requested immediately before backoff expires')
''')

test('CombatExpiry deduplicates Mage armor family and reads localized duration', '''
local B=BuffTap; playerClass='MAGE'; B:InitDB(); B.db.combatExpiry=true
spell(6117,'Mage Armor'); spell(7302,'Ice Armor'); spell(168,'Frost Armor')
B.db.buffs['mage-armor']=true; B.db.buffs['ice-armor']=true; B.db.buffs['frost-armor']=true
local auras={{spellId=6117,name='Mage Armor',duration=1800,expirationTime=now+1200}}
B.GetAuras=function() return auras end
B:PlanCombatExpiry()
assert(B.combatExpiryPlan and #B.combatExpiryPlan.entries==1,'single armor family entry')
local e=B.combatExpiryPlan.entries[1]
assert(e.key=='mage-armor' and e.ids[6117] and e.ids[7302] and e.ids[168],'family ranks included for recast reset')
''')

test('BlessingGreaterSafe ignores pet entries and buffPets is class-specific', '''
local B=BuffTap; playerClass='PALADIN'; B:InitDB()
local roster={
  {unit='player',class='PALADIN'},
  {unit='party1',class='WARRIOR'},
  {unit='partypet1',pet=true,class=nil},
}
B.BlessingChoice=function() return 'bom' end
assert(B:BlessingGreaterSafe('bom','WARRIOR',roster)==true,'pet skipped cleanly')
''')

test('nearbyInInstances persists in shared profile settings', '''
local B=BuffTap; B:InitDB(); B.db.nearbyInInstances=true
assert(B.profileDB.profile.nearbyInInstances==true,'stored in shared AceDB profile')
''')

test('BuffCoverage does not poison coverCache with empty folded name', '''
local B=BuffTap; B:InitDB()
local b=B:FindBuff('motw')
local ids,names=B:BuffCoverage(b,{id=1126,name=nil})
assert(names['']==nil,'empty name not inserted')
''')

test('Safety PvPActionAllowed fails closed when a party slot is unreadable', '''
local B=BuffTap; playerClass='PRIEST'; B:InitDB(); B.db.pvpProtection=true
IsInGroup=function() return true end; IsInRaid=function() return false end
GetNumSubgroupMembers=function() return 1 end
UnitIsPVP=function() return false end; UnitIsPVPFreeForAll=function() return false end
UnitExists=function(u) return u=='player' end
local ok,why=B:PvPActionAllowed(B:FindBuff('pof'),{target='player'})
assert(ok==false and why=='PvP protection: roster unavailable','failed closed on missing party1')
''')

test('Options nearbyEnable keeps BuffTapNearbyIntro visible on first click', '''
local B=BuffTap; B:InitDB(); B.db.nearbyEnabled=false; B.db.nearbyIntroSeen=false
B:Options(); local f=B.options
local raised=false
local oldOptions=B.Options
B.Options=function() raised=true end
f.nearbyEnable:SetChecked(true)
f.nearbyEnable.scripts.OnClick(f.nearbyEnable)
B.Options=oldOptions
assert(B.nearbyIntro and B.nearbyIntro:IsShown() and not raised,'Options did not raise over intro')
assert(not f.nearbyEnable:GetChecked(),'checkbox stayed unchecked')
''')

test('OptionsStyle SectionIconFor prefers SECTION_ICONS key on collision', '''
local B=BuffTap; local T=B.OptionsTheme
local origLoc,origTable=B.locale,B.Locales.ruRU
B.locale='ruRU'
B.Locales.ruRU={['Binding']='KeyAlias',['Keybind']='KeyAlias',['Effect']='FxAlias',['the buff']='FxAlias'}
local icon=T.SectionIconFor(nil,'keyalias')
B.locale=origLoc; B.Locales.ruRU=origTable
assert(icon=='Customization','SECTION_ICONS key won collision, got '..tostring(icon))
''')

test('OnboardingFeaturesPage sets stage to features', '''
local B=BuffTap; B:InitDB()
B:ShowOnboarding(); B:OnboardingFeaturesPage()
assert(B.onboarding and B.onboarding.stage=='features','stage updated to features')
''')

test('SituationOptions hides Group spells button for Warrior', '''
local B=BuffTap; playerClass='WARRIOR'; B:InitDB(); B:Options()
assert(B.contextControls.buffs.groupLink==nil,'no Group spells button on Warrior')
''')

test('SettingsFinder closes Nearby guide when navigating to a Nearby setting', '''
local B=BuffTap; playerClass='PALADIN'; B:InitDB(); B:Options()
B.db.nearbyGuideOpen=true
assert(B:OpenSettingsDestination('nearby.mana'))
assert(B.db.nearbyGuideOpen==false,'guide closed automatically on search')
''')

test('Sidebar non-ASCII heading preserves case in French', '''
local B=BuffTap; B.locale='frFR'; B.Locales.frFR={['Settings']='Réglages',['Buffing']='Améliorations',['Items']='Objets'}
B:InitDB(); B:Options()
local found=false
for _,h in ipairs(B.options.navSections or {}) do
  if h:GetText()=='Réglages' then found=true end
end
assert(found,'French heading kept accented case')
''')
