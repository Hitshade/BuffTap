"""Independent item setups and option geometry; mocked Lua 5.1 only."""
from test_bufftap import test, tests, ROOT
RECORD=(ROOT/'tests/nearby_preview_record.lua').read_text(encoding='utf-8-sig')
setup="""
local B=BuffTap; context='solo'; inside=false; active=1
IsInRaid=function() return context=='raid' end
IsInGroup=function() return context~='solo' end
IsInInstance=function() return inside,inside and (context=='raid' and 'raid' or 'party') or 'none' end
GetNumSpecGroups=function() return 2 end
C_SpecializationInfo=C_SpecializationInfo or {}; C_SpecializationInfo.GetActiveSpecGroup=function() return active end
B:SyncSituation()
function edit(category,scope) B.itemEditScopes=B.itemEditScopes or {}; B.itemEditScopes[category]=scope; return B:EditorSettings(category) end
"""
def case(name,code): test(name,setup+code)
case('Scenario views do not create settings or change active selections',"""
local before=B.db.itemSetups; local n=B.situationRevision
for _,cat in ipairs({'weapons','consumables'}) do
 for _,scope in ipairs({'everywhere','groups','instances','raids'}) do edit(cat,scope); assert(not B:ItemSetupCustomized(cat)) end
end
assert(B.db.itemSetups==before and B.situationRevision==n)
""")
case('Weapon setups choose the most specific matching configured scenario',"""
B.db.weaponSeconds=60
edit('weapons','groups').weaponSeconds=90
edit('weapons','instances').weaponSeconds=120
edit('weapons','raids').weaponSeconds=150
assert(B:Preference('weaponSeconds')==60)
context='party'; assert(B:Preference('weaponSeconds')==90)
inside=true; assert(B:Preference('weaponSeconds')==120)
context='raid'; assert(B:Preference('weaponSeconds')==150)
inside=false; assert(B:Preference('weaponSeconds')==150)
context='solo'; assert(B:Preference('weaponSeconds')==60)
""")
case('Unset scenarios fall through and first edits freeze independent full choices',"""
B.db.weaponSeconds=60; B.db.weaponCoatings={main='wizard-oil'}
edit('weapons','groups').weaponSeconds=90
B.db.weaponCoatings.main='frost-oil'; context='party'; inside=true
assert(B:Preference('weaponCoatings').main=='wizard-oil' and B:Preference('weaponSeconds')==90)
edit('weapons','instances').weaponCoatings.main=nil
assert(not B:Preference('weaponCoatings').main and B.db.weaponCoatings.main=='frost-oil')
assert(B.db.itemSetups.weapons.groups.weaponCoatings.main=='wizard-oil')
""")
case('Consumable selections, multi-checklists and rules are independent by scope',"""
local e=edit('consumables','groups'); e.consumablesEnabled=true; e.consumableChoices.food=6888; e.consumableFamilies.food=true; e.consumableAutoOrder.food='smallest'; e.consumablesPauseResting=true
context='party'
assert(B:Preference('consumablesEnabled') and B:Preference('consumableChoices').food==6888 and B:Preference('consumablesPauseResting'))
assert(B:ConsumableAutoOrder(B:ConsumableFamily('food'))=='smallest')
local inst=edit('consumables','instances'); inst.consumableChoices.food=nil; inst.consumableFamilies.food=false
inside=true; assert(not B:Preference('consumableChoices').food and not B:Preference('consumableFamilies').food)
inside=false; assert(B:Preference('consumableChoices').food==6888)
assert(not B.db.consumableChoices.food and not B.db.consumablesPauseResting)
""")
case('Per-spec scenario edits, resets and disabled spec mode preserve shared choices',"""
edit('weapons','groups').weaponSeconds=90
assert(B:SetSpecEnabled(true)); B.editSpec=1; edit('weapons','groups').weaponSeconds=120
B.editSpec=2; assert(edit('weapons','groups').weaponSeconds==90); edit('weapons','groups').weaponSeconds=150
context='party'; B:SyncSituation(); assert(B:Preference('weaponSeconds')==120)
active=2; B:SyncSituation(); assert(B:Preference('weaponSeconds')==150)
B.Options=function() end; B:ResetItemSetup('weapons'); assert(B:Preference('weaponSeconds')==B.db.weaponSeconds)
active=1; B:SyncSituation(); assert(B:Preference('weaponSeconds')==120)
B:SetSpecEnabled(false); assert(B:Preference('weaponSeconds')==90)
""")
case('Instance-only transition invalidates prepared state while party stays unchanged',"""
context='party'; B:SyncSituation(); local n=B.situationRevision; inside=true; assert(B:SyncSituation()); assert(B.situationRevision>n)
""")
case('Snapshot normalization and same-class export preserve explicit None and Auto',"""
playerClass='WARRIOR'; B:InitDB(); edit('weapons','groups').weaponCoatings.main='auto-melee'; edit('weapons','instances').weaponCoatings.main=nil
edit('consumables','groups').consumableChoices.food=6888
local encoded=B:ExportSettings(); B.db.itemSetups={}; assert(B:ImportSettings(encoded)); B:InitDB()
context='party'; inside=false; assert(B:Preference('weaponCoatings').main=='auto-melee' and B:Preference('consumableChoices').food==6888)
inside=true; assert(not B:Preference('weaponCoatings').main)
""")
case('Malformed or foreign-class weapon setup values are rejected',"""
playerClass='WARRIOR'; B.db.itemSetups={weapons={groups={weaponChoices={main='flametongue'},weaponSeconds=99999,weaponCoatings={main='bad'}}}}
B:NormalizeItemSetups(); context='party'; assert(not B:Preference('weaponChoices').main and not B:Preference('weaponCoatings').main and B:Preference('weaponSeconds')==300)
""")
case('Quick consumable choice changes active setup without changing the editor selection',"""
edit('consumables','groups').consumableChoices.food=6888; context='party'
edit('consumables','raids'); B:SetActiveConsumableChoice(B:ConsumableFamily('food'),12210)
assert(B:ItemEditScope('consumables')=='raids' and B.db.itemSetups.consumables.groups.consumableChoices.food==12210)
assert(not B.db.consumableChoices.food and not B.db.itemSetups.consumables.raids)
""")
case('Joining a group invalidates a previously prepared oil at PreClick',"""
playerClass='WARRIOR'; B:InitDB(); Enum.WeaponSlot={MainHand=0,OffHand=1}; Enum.ItemEnchantType={None=0,Permanent=1,Temporary=2,Imbue=3}
C_Item.GetWeaponEnchantInfo=function() return {} end; equipWeapon(16,9001); stock(20750,25121); stock(3829,3595)
B.db.weaponReminder=true; B.db.weaponApply=true; B.db.weaponCoatings.main='wizard-oil'
edit('weapons','groups').weaponCoatings.main='frost-oil'; context='solo'; refresh(); assert(B.action and B.action.itemID==20750)
context='party'; B.button.scripts.PreClick(nil,'LeftButton',true); assert(not B.action and not B.button.attrs.item and not next(bindings))
""")
case('Scope replacement and application flags cannot bypass coating protections',"""
playerClass='WARRIOR'; B:InitDB(); Enum.WeaponSlot={MainHand=0,OffHand=1}; Enum.ItemEnchantType={None=0,Permanent=1,Temporary=2,Imbue=3}
C_Item.GetWeaponEnchantInfo=function() return {{hasEnchant=true,enchantType=2,enchantID=9999,timeLeft=3600000}} end
 equipWeapon(16,9001); stock(20750,25121); local e=edit('weapons','groups'); e.weaponCoatings.main='wizard-oil'; e.weaponReplace=true; e.weaponApply=true; e.weaponReminder=true
context='party'; refresh(); assert(not B.action or B.action.manual); assert(not B.button.attrs.item and not next(bindings))
""")
case('Consumable chooser reads and edits the selected scenario rather than Everywhere',"""
stock(6888,1248377); B:Options(); edit('consumables','groups').consumableChoices.food=6888
B:ChooseConsumable(B:ConsumableFamily('food'),'solo'); local f=B.itemPicker
assert(f.summary.text:find('6888',1,true),f.summary.text)
f.auto.scripts.OnClick(f.auto); assert(not B:EditorSettings('consumables').consumableChoices.food and not B.db.consumableChoices.food)
""")
for cls in ('SHAMAN','ROGUE','WARRIOR','HUNTER','DRUID','PALADIN','MAGE','PRIEST','WARLOCK'):
 test('Item setup rows and contained off-hand switch '+cls,RECORD+setup+"playerClass="+repr(cls)+"; B:InitDB(); B:Options(); local f=B.options; "+"""
 for _,cat in ipairs({'weapons','consumables'}) do
  local g=B.contextControls[cat]; assert(g.setupRow and g.setupButtons and g.setupReset)
  for _,k in ipairs({'everywhere','groups','instances','raids'}) do
   assert(g.setupButtons[k] and g.setupButtons[k]:IsShown() and g.setupButtons[k].navStyle=='segment',cat..' '..k)
  end
  assert(g.setupRow:GetParent()==g.specCheck:GetParent())
  assert(g.setupRow:GetPoint(1)=='TOPLEFT')
  B:SetSpecEnabled(true); B:Options(); assert(g.specButtons[1]:IsShown() and g.specButtons[2]:IsShown())
 end
 assert(f.weaponLocation==nil and f.consumableRows[1].location==nil)
 if f.weaponOff:IsShown() then
  local card=playerClass=='ROGUE' and f.weaponClassCard or f.coatingCard
  local function y(o) local p=o.__draw.points[1]; return p[#p] end
  assert(y(f.weaponOff)<=y(card)-28,'off-hand overlaps heading')
  assert(y(f.weaponOff)-(f.weaponOff.__draw.h or 24)>=y(card)-card.__draw.h+6,'off-hand falls below card')
  if playerClass~='ROGUE' then assert(not f.coatingHandLabels.off:IsShown(),'duplicate off-hand label') end
 end
 """)
test('Both item footers fit the taller window with the scenario and spec rows',RECORD+setup+"""
playerClass='ROGUE'; B:InitDB(); B:SetSpecEnabled(true); B:Options(); local f=B.options
local function y(o) local p=o.__draw.points[1]; return p[#p] end
local canvasTop=y(f.pages[5].refinedCanvas); local bodyTop=y(f.consumableBody)
local footerBottom=canvasTop+bodyTop+y(f.consumeRetry)-(f.consumeRetry.__draw.h or 26)
assert(footerBottom>=-(936-98-40)+8,'consumable footer beyond content: '..footerBottom)
local weaponBottom=y(f.pages[7].refinedCanvas)+y(f.weaponContent)+y(f.weaponRetry)-(f.weaponRetry.__draw.h or 26)
assert(weaponBottom>=-(936-98-40)+8,'weapon footer beyond content: '..weaponBottom)
assert(f.statusText.__draw.points[1][#f.statusText.__draw.points[1]]==-915,'footer status sits at bottom of 936px window')
""")
case('Legacy per-family Where choices migrate once into segmented setup tabs',"""
B.db.itemLocationsMigrated=nil; B.db.itemSetups=nil
B.db.consumablesEnabled=true
B.db.consumableFamilies={ferocity=true,utility=true}
B.db.consumableLocations={ferocity='instances',utility='everywhere'}
B:InitDB()
assert(B.db.itemLocationsMigrated==1 and not next(B.db.consumableLocations))
context='solo'; inside=false; B:SyncSituation()
assert(B:Preference('consumableFamilies').utility==true and not B:Preference('consumableFamilies').ferocity)
context='party'; inside=false; B:SyncSituation()
assert(B:Preference('consumableFamilies').utility==true and not B:Preference('consumableFamilies').ferocity)
inside=true; B:SyncSituation()
assert(B:Preference('consumableFamilies').utility==true and B:Preference('consumableFamilies').ferocity==true)
context='raid'; inside=true; B:SyncSituation()
assert(B:Preference('consumableFamilies').utility==true and B:Preference('consumableFamilies').ferocity==true)
""")
case('Resting footer distinguishes class-buff pause when weapons or consumables stay active',"""
B.action=nil; B.reason='resting'; B.db.enabled=true
B.db.weaponReminder=true; B.db.weaponsPauseResting=false
assert(B:FriendlyStatus()=='Class buffs pause in cities and inns.')
B.db.weaponsPauseResting=true; B.db.consumablesEnabled=false; B.db.nearbyEnabled=false
assert(B:FriendlyStatus()=='Reminders pause in cities and inns.')
""")
case('Migration reads real per-spec roots and preserves inherited choices',"""
B:SetSpecEnabled(true); B:SetEditSpec(2)
B.db.weaponCoatings.main='wizard-oil'; B.db.weaponReminder=true
B:SetSituationValue('solo','weapons','weaponLocation','instances')
B.db.itemLocationsMigrated=nil; B:InitDB()
assert(B.db.situationSettings.spec[2].weapons.weaponLocation=='everywhere')
active=2; context='solo'; inside=false; B:SyncSituation(); assert(B:Preference('weaponReminder')==false)
inside=true; B:SyncSituation(); assert(B:Preference('weaponReminder')==true and B:Preference('weaponCoatings').main=='wizard-oil')
active=1; inside=false; B:SyncSituation(); assert(B:Preference('weaponReminder')==true)
""")
case('Location migration retains selected elixir checklist children and per-spec choices',"""
B:SetSpecEnabled(true); B:SetEditSpec(2)
local parent=B:ConsumableFamily('ferocity'); local child=parent.children[1]
B:SetSituationValue('solo','consumables','consumableFamilies',true,parent.key)
B:SetSituationValue('solo','consumables','consumableFamilies',true,child.key)
B:SetSituationValue('solo','consumables','consumableLocations','instances',parent.key)
B.db.itemLocationsMigrated=nil; B:InitDB(); active=2; context='party'; inside=true; B:SyncSituation()
assert(B:Preference('consumableFamilies')[parent.key] and B:Preference('consumableFamilies')[child.key])
inside=false; B:SyncSituation(); assert(B:Preference('consumableFamilies')[parent.key]==false)
""")
case('Migration does not re-enable a globally restricted family disabled for one spec',"""
B.db.consumableFamilies.food=true; B.db.consumableLocations.food='instances'
B:SetSpecEnabled(true); B:SetEditSpec(2)
B:SetSituationValue('solo','consumables','consumableFamilies',false,'food')
B.db.itemLocationsMigrated=nil; B:InitDB(); context='party'; inside=true
active=1; B:SyncSituation(); assert(B:Preference('consumableFamilies').food==true)
active=2; B:SyncSituation(); assert(B:Preference('consumableFamilies').food==false)
""")
print('ITEM SETUP TESTS COMPLETE')

test('Consumable baseline order and choice stay with the edited spec', setup+'''
B:SetSpecEnabled(true); B:SetEditSpec(2)
local f=B:ConsumableFamily('food')
B:SetConsumableAutoOrder(f,'smallest'); B:SetConsumableChoice(f,6888)
assert(B:SpecValues(2,'consumables').consumableAutoOrder.food=='smallest')
assert(B:SpecValues(2,'consumables').consumableChoices.food==6888)
assert(B.db.consumableChoices.food==nil and B.db.consumableAutoOrder.food==nil)
''')

case('Consumables slash switch uses the active scenario and spec', '''
edit('consumables','groups').consumablesEnabled=true
B:SetSpecEnabled(true); B:SetEditSpec(2)
edit('consumables','raids').consumablesEnabled=true
context='party'; B:SyncSituation()
SlashCmdList.BUFFTAP('consumables off')
assert(B:ItemEditScope('consumables')=='raids' and B:EditSpec()==2)
assert(B.db.itemSetups.spec[1].consumables.groups.consumablesEnabled==false)
assert(B.db.itemSetups.consumables.groups.consumablesEnabled==true)
assert(B.db.itemSetups.spec[2].consumables.raids.consumablesEnabled==true)
''')
