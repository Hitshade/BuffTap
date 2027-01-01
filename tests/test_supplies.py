from test_weapons import test as _base_test
# The Supplies reminder shows only while resting by default; these tests check its behaviour in town.
def test(name,code,*a,**k): return _base_test(name,'IsResting=function() return true end\n'+code,*a,**k)
from test_bufftap import tests, ROOT

flask = '''
stock(13510,17626); consumables('flask'); BuffTap.db.consumableChoices.flask=13510
BuffTap.db.suppliesEnabled=true; BuffTap:InitDB(); advance(2.1)
function bagEvent() BuffTap.events.scripts.OnEvent(nil,'BAG_UPDATE_DELAYED'); advance(.3) end
'''
poisons = '''
playerClass='ROGUE'; spells={}; book={}; spell(8679,'Instant Poison')
equipWeapon(16,9001); equipWeapon(17,9002)
stock(6947,8679); stock(6949,8686); bags[6947]=2; bags[6949]=3
BuffTap.db.weaponChoices.main='instant-poison'; BuffTap.db.weaponChoices.off='instant-poison'
BuffTap.db.suppliesEnabled=true; BuffTap:InitDB(); advance(2.1)
function bagEvent() BuffTap.events.scripts.OnEvent(nil,'BAG_UPDATE_DELAYED'); advance(.3) end
'''

test('Supplies default off add no inventory calls timers or ready-check event', '''
assert(not BuffTap.db.suppliesEnabled and not BuffTap.db.suppliesChat and not BuffTap.db.suppliesSound and not BuffTap.db.suppliesReadyCheck)
assert(not BuffTap.events.registered.READY_CHECK and countCalls==0 and liveTimers()==0)
''')
test('Login inventory settling never reports a false empty bag', '''
stock(13510,17626); consumables('flask'); BuffTap.db.consumableChoices.flask=13510; bags[13510]=0
BuffTap.db.suppliesEnabled=true; BuffTap.db.suppliesChat=true; BuffTap:InitDB(); BuffTap:SyncSupplies()
assert(BuffTap.supplyEntries[1].state=='loading' and #prints==0 and not BuffTap.supplyBadge)
advance(1); bags[13510]=5; BuffTap.events.scripts.OnEvent(nil,'BAG_UPDATE_DELAYED'); advance(1.1)
assert(BuffTap.supplyEntries[1].state=='ok' and #prints==0)
''')
test('Supplies combine usable poison ranks and deduplicate both hands', poisons+'''
assert(#BuffTap.supplyEntries==1 and BuffTap.supplyEntries[1].count==5)
assert(BuffTap.supplyEntries[1].settings.minimum==5 and not BuffTap.supplyBadge)
''')
test('Unsupported poison rank is not counted as usable stock', poisons+'''
items[6949].usable=false; bagEvent()
assert(BuffTap.supplyEntries[1].count==2 and BuffTap.supplyEntries[1].carried==5 and BuffTap.supplyEntries[1].state=='low')
''')
test('Carried unusable poison is distinguished from empty bags', poisons+'''
items[6947].usable=false; items[6949].usable=false; bagEvent()
assert(BuffTap.supplyEntries[1].state=='unusable' and BuffTap.supplyEntries[1].carried==5)
local _,why=BuffTap:WeaponChoiceSource(BuffTap:WeaponChoice('instant-poison')); assert(why:find('carried') and not why:find('out of stock'))
''')
test('Unknown poison inventory is not described as out of stock', poisons+'''
C_Item.GetItemCount=function() return nil end
local _,why=BuffTap:WeaponChoiceSource(BuffTap:WeaponChoice('instant-poison')); assert(why:find('unavailable'))
bagEvent(); assert(BuffTap.supplyEntries[1].state=='unknown' and BuffTap.supplyEntries[1].carried==nil and #BuffTap.supplyWarnings==0)
''')
test('Selected food stock excludes all alternative foods', '''
stock(6888,1248377); stock(2680,1248378); consumables('food'); BuffTap.db.consumableChoices.food=6888
bags[6888]=1; bags[2680]=50; BuffTap.db.suppliesEnabled=true; BuffTap:InitDB(); advance(2.1)
assert(#BuffTap.supplyEntries==1 and BuffTap.supplyEntries[1].count==1 and BuffTap.supplyEntries[1].state=='low')
''')
test('Auto food stock combines usable supported food without changing preference', '''
stock(6888,1248377); stock(2680,1248378); consumables('food'); bags[6888]=2; bags[2680]=3
BuffTap.db.suppliesEnabled=true; BuffTap:InitDB(); advance(2.1)
assert(BuffTap.supplyEntries[1].count==5 and not BuffTap:ConsumableChoiceID(BuffTap:ConsumableFamily('food')))
''')
test('Enabled supply report ignores inactive consumable families', flask+'''
stock(6888,1248377); BuffTap:InvalidateSupplies(true); BuffTap:SyncSupplies(); assert(#BuffTap.supplyEntries==1)
BuffTap.db.consumablesEnabled=false; BuffTap:InitDB(); BuffTap:SyncSupplies(); assert(#BuffTap.supplyEntries==0)
''')
test('Supply tracking respects an existing elixir default without changing it', '''
BuffTap.db.consumablesEnabled=true; BuffTap.db.consumableFamilies.ferocity=true; BuffTap.db.suppliesEnabled=true
BuffTap:InitDB(); advance(2.1); assert(#BuffTap.supplyEntries==1 and #BuffTap.supplyEntries[1].ids==1 and BuffTap.supplyEntries[1].ids[1]==250350 and not BuffTap.db.consumableChoices.ferocity)
''')
test('Stock badge remains useful with an empty cast queue', 'IsResting=function() return true end\n'+flask+'''
aura('player',17626,'Flask of the Titans'); bags[13510]=0; bagEvent()
assert(not BuffTap.action and BuffTap.supplyBadge.shown and not next(bindings))
assert(BuffTap.supplyBadge.parent==UIParent and not BuffTap.supplyBadge.protected)
''')
test('Supply warning never replaces an available class spell', '''
IsResting=function() return true end; stock(13510,17626); BuffTap.db.consumablesEnabled=true; BuffTap.db.consumableFamilies.flask=true
BuffTap.db.consumableChoices.flask=13510; bags[13510]=0; BuffTap.db.suppliesEnabled=true; BuffTap:InitDB(); advance(2.1); refresh()
assert(BuffTap.action.id==5232 and not BuffTap.action.manual and BuffTap.supplyBadge.shown)
''')
test('Chat alerts occur once per low-stock episode', flask+'''
BuffTap.db.suppliesChat=true; bags[13510]=1; bagEvent(); local n=#prints; assert(n==1)
for i=1,20 do bagEvent() end; assert(#prints==n)
bags[13510]=5; bagEvent(); bags[13510]=1; bagEvent(); assert(#prints==n+1)
''')
test('Sound is optional and fires once per low-stock episode', flask+'''
local sounds=0; PlaySound=function() sounds=sounds+1 end
bags[13510]=1; bagEvent(); assert(sounds==0)
bags[13510]=5; bagEvent(); BuffTap.db.suppliesSound=true; bags[13510]=1; bagEvent(); bagEvent(); assert(sounds==1)
''')
test('Snooze hides alerts and restores badge with one timer', flask+'''
bags[13510]=1; bagEvent(); assert(BuffTap.supplyBadge.shown)
BuffTap:SnoozeSupplies(); assert(not BuffTap.supplyBadge.shown and BuffTap:SupplySnoozed())
advance(600.1); assert(BuffTap.supplyBadge.shown and not BuffTap:SupplySnoozed())
''')
test('Restore alerts cancels snooze immediately', flask+'''
bags[13510]=0; bagEvent(); BuffTap:SnoozeSupplies(); BuffTap:RestoreSupplies()
assert(BuffTap.supplyBadge.shown and not BuffTap.timers['supplies-snooze'])
''')
test('Unchecked supply does not show a badge or shortage report', flask+'''
local settings=BuffTap.supplyEntries[1].settings; settings.enabled=false; bags[13510]=0; bagEvent()
assert(#BuffTap.supplyWarnings==0); BuffTap:ReportSupplies(); assert(prints[#prints]:find('no enabled'))
''')
test('Bag events coalesce into one supply rebuild', flask+'''
local calls=0; local original=BuffTap.SupplyDefinitions
BuffTap.SupplyDefinitions=function(self) calls=calls+1; return original(self) end
for i=1,100 do BuffTap.events.scripts.OnEvent(nil,'BAG_UPDATE_DELAYED') end
advance(.3); assert(calls==1)
''')
test('Ordinary aura refreshes never rescan supply inventory', flask+'''
aura('player',17626,'Flask of the Titans'); refresh()
local before=countCalls; for i=1,100 do BuffTap:Refresh() end; assert(countCalls==before)
''')
test('Unrelated item data events do not schedule supply work', flask+'''
BuffTap.supplyDirty=false; BuffTap.events.scripts.OnEvent(nil,'ITEM_DATA_LOAD_RESULT',999999,true)
assert(not BuffTap.supplyDirty and not BuffTap.timers['supplies-update'])
''')
test('Unreadable count does not warn or erase an existing episode', flask+'''
bags[13510]=1; BuffTap.db.suppliesChat=true; bagEvent(); local n=#prints
local count=C_Item.GetItemCount; C_Item.GetItemCount=function() return {secret=true} end; bagEvent()
assert(BuffTap.supplyEntries[1].state=='unknown' and #prints==n and #BuffTap.supplyWarnings==0)
C_Item.GetItemCount=count; bagEvent(); assert(#prints==n)
''')
test('Missing metadata is loading information rather than unusable stock', flask+'''
items[13510].loaded=false; BuffTap.itemMeta={}; bagEvent()
assert(BuffTap.supplyEntries[1].state=='unknown' and #BuffTap.supplyWarnings==0)
items[13510].loaded=true; BuffTap.events.scripts.OnEvent(nil,'ITEM_DATA_LOAD_RESULT',13510,true); advance(.3)
assert(BuffTap.supplyEntries[1].state=='ok')
''')
test('Missing usability information cannot certify a shortage', poisons+'''
C_Item.IsUsableItem=function() return nil end; bagEvent()
assert(BuffTap.supplyEntries[1].state=='unknown' and #BuffTap.supplyWarnings==0)
''')
test('Combat bag events defer supply reads and hide indicator', flask+'''
bags[13510]=0; bagEvent(); local before=countCalls
combat=true; safety('blocked'); BuffTap.events.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED')
BuffTap.events.scripts.OnEvent(nil,'BAG_UPDATE_DELAYED'); advance(1)
assert(countCalls==before and not BuffTap.supplyBadge.shown)
combat=false; safety('ready'); BuffTap.events.scripts.OnEvent(nil,'PLAYER_REGEN_ENABLED')
assert(BuffTap.supplyBadge.shown)
''')
test('Ready-check summary is opt-in and private', flask+'''
assert(not BuffTap.events.registered.READY_CHECK); BuffTap.db.suppliesReadyCheck=true; BuffTap:InitDB()
assert(BuffTap.events.registered.READY_CHECK); bags[13510]=0
BuffTap.events.scripts.OnEvent(nil,'READY_CHECK','party1'); assert(prints[#prints]:find('Supply check:') and prints[#prints]:find('0/'))
assert(not SendChatMessage)
''')
test('Healthy ready-check report specifies stock minimums only', flask+'''
BuffTap:ReportSupplies(); assert(prints[#prints]:find('warning minimums'))
''')
test('Ready check during inventory loading never reports empty stock', '''
stock(13510,17626); consumables('flask'); BuffTap.db.suppliesEnabled=true; BuffTap:InitDB(); BuffTap:ReportSupplies()
assert(prints[#prints]:find('not ready or readable'))
''')
test('Combat ready check is deferred without bag or aura reads', flask+'''
BuffTap.db.suppliesReadyCheck=true; BuffTap:InitDB(); bags[13510]=0
combat=true; safety('blocked'); BuffTap.events.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED'); local before=countCalls
BuffTap.events.scripts.OnEvent(nil,'READY_CHECK','party1'); assert(countCalls==before and BuffTap.supplyReadyCheckAt)
combat=false; safety('ready'); BuffTap.events.scripts.OnEvent(nil,'PLAYER_REGEN_ENABLED'); assert(prints[#prints]:find('Supply check:'))
''')
test('Expired combat ready check is not reported after a long fight', flask+'''
BuffTap.db.suppliesReadyCheck=true; BuffTap:InitDB(); combat=true; safety('blocked'); BuffTap.events.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED')
BuffTap.events.scripts.OnEvent(nil,'READY_CHECK'); advance(31); local n=#prints
combat=false; safety('ready'); BuffTap.events.scripts.OnEvent(nil,'PLAYER_REGEN_ENABLED'); assert(#prints==n and not BuffTap.supplyReadyCheckAt)
''')
test('Turning supply warnings off cancels timers and ready-check registration', flask+'''
bags[13510]=0; bagEvent(); BuffTap.db.suppliesReadyCheck=true; BuffTap:InitDB(); BuffTap:SnoozeSupplies()
BuffTap.db.suppliesEnabled=false; BuffTap:InitDB()
assert(not BuffTap.events.registered.READY_CHECK and not BuffTap.timers['supplies-snooze'] and not BuffTap.supplyBadge.shown)
''')
test('Supply settings sanitize malformed values and obsolete keys', '''
BuffTapDB.supplySettings={junk={},['consumable:flask']={minimum=0/0,target=-20,enabled='bad'},['poison:instant-poison']={minimum=9999,target=1}}
BuffTap:InitDB(); assert(not BuffTap.db.supplySettings.junk)
assert(BuffTap.db.supplySettings['consumable:flask'].minimum==2 and BuffTap.db.supplySettings['consumable:flask'].target==2)
assert(BuffTap.db.supplySettings['poison:instant-poison'].minimum==9999 and BuffTap.db.supplySettings['poison:instant-poison'].target==9999)
''')
test('Supplies view is integrated and preserves all eight main tabs', flask+'''
BuffTap:ShowSuppliesOptions(); local f=BuffTap.options
assert(#f.pages==18 and f.activeTab==15 and f.pages[15].shown and f.supplyBody.shown and not f.pages[5].shown)
assert(f.supplyRows[1].shown and not f.supplyRows[2].shown and f.supplyRows[1].icon.texture==12345)
f.selectTab(5); assert(f.pages[5].shown and f.consumableBody.shown and not f.pages[15].shown)
''')
test('Supply threshold edits save clamped values without changing cast choices', flask+'''
BuffTap:ShowSuppliesOptions(); local row=BuffTap.options.supplyRows[1]
row.minimum:SetText('12'); row.minimum.scripts.OnEnterPressed(row.minimum)
assert(BuffTap.db.supplySettings['consumable:flask'].minimum==12 and BuffTap.db.supplySettings['consumable:flask'].target==12)
row.target:SetText('9999'); row.target.scripts.OnEnterPressed(row.target)
assert(BuffTap.db.supplySettings['consumable:flask'].target==9999 and BuffTap.db.consumableChoices.flask==13510)
''')
test('Supply focus loss saves edits and Escape cancels them', flask+'''
BuffTap:ShowSuppliesOptions(); local row=BuffTap.options.supplyRows[1]
local edit=row.minimum
edit:SetText('13'); edit.scripts.OnTextChanged(edit,true); edit.scripts.OnEditFocusLost(edit)
assert(row.entry.settings.minimum==13 and row.entry.settings.target==13)
edit:SetText('20'); edit.scripts.OnTextChanged(edit,true); edit.scripts.OnEscapePressed(edit)
edit.scripts.OnEditFocusLost(edit)
assert(row.entry.settings.minimum==13 and edit:GetText()=='13')
''')
test('Supply badge clicks open integrated options or snooze', flask+'''
bags[13510]=0; bagEvent(); local badge=BuffTap.supplyBadge
badge.scripts.OnClick(badge,'LeftButton'); assert(BuffTap.options.activeTab==15 and BuffTap.options.supplyBody.shown)
badge.scripts.OnClick(badge,'RightButton'); assert(BuffTap:SupplySnoozed())
''')
test('Supply view makes no configuration changes while in combat', flask+'''
BuffTap:ShowSuppliesOptions(); local row=BuffTap.options.supplyRows[1]; local minimum=row.entry.settings.minimum
combat=true; row.minimum:SetText('15'); row.minimum.scripts.OnEnterPressed(row.minimum); assert(row.entry.settings.minimum==minimum)
''')
test('Shield and fishing pole offhands do not create supply requirements', poisons+'''
BuffTap.db.weaponMainHand=false; equipShield(17,9002); BuffTap:InitDB(); BuffTap:SyncSupplies(); assert(#BuffTap.supplyEntries==0)
C_Item.GetItemInfoInstant=function() return 9002,'Weapon','Fishing Poles','INVTYPE_2HWEAPON',12345,2,20 end
BuffTap:InvalidateSupplies(false); BuffTap:SyncSupplies(); assert(#BuffTap.supplyEntries==0)
''')

# Reagent-saving selection/click checks cover each supported group spell family.
families = [
    ('DRUID', 1126, 'Mark of the Wild', 21849, 'Gift of the Wild', 'motw', 17021),
    ('MAGE', 1459, 'Arcane Intellect', 23028, 'Arcane Brilliance', 'ai', 17020),
    ('PRIEST', 1243, 'Power Word: Fortitude', 21562, 'Prayer of Fortitude', 'fort', 17028),
    ('PRIEST', 14752, 'Divine Spirit', 27681, 'Prayer of Spirit', 'spirit', 17029),
    ('PRIEST', 976, 'Shadow Protection', 27683, 'Prayer of Shadow Protection', 'sp', 17029),
    ('PALADIN', 20217, 'Blessing of Kings', 25898, 'Greater Blessing of Kings', 'bok', 21177),
    ('PALADIN', 19740, 'Blessing of Might', 25782, 'Greater Blessing of Might', 'bom', 21177),
    ('PALADIN', 19742, 'Blessing of Wisdom', 25894, 'Greater Blessing of Wisdom', 'bow', 21177),
]
for class_, single, name, group, group_name, key, reagent in families:
    setup = f'''
playerClass='{class_}'; spells={{}}; book={{}}; UnitLevel=function() return 60 end
for _,b in ipairs(BuffTap.Buffs) do BuffTap.db.buffs[b.key]=false end
spell({single},'{name}'); spell({group},'{group_name}'); bags[{reagent}]=20
BuffTap.db.buffs['{key}']=true; BuffTap.db.salvationGroup=('{key}'=='bos'); BuffTap.db.group=true; BuffTap.db.groupNeed=3; BuffTap.db.blessingNeed=3
refresh(); assert(BuffTap.action.id=={group} and BuffTap.action.groupCount==3)
'''
    test(f'{group_name}: one late recipient gets a single buff, not a reagent cast', setup+f'''
aura('player',{group},'{group_name}',500); aura('party1',{group},'{group_name}',500); refresh()
assert(BuffTap.action.id=={single} and BuffTap.action.target=='party2' and not BuffTap.action.groupCast)
''')
    test(f'{group_name}: fresh click recount cancels stale group cast', setup+f'''
aura('party1',{group},'{group_name}',500)
BuffTap.button.scripts.PreClick(nil,'LeftButton',true)
assert(not BuffTap.action and not BuffTap.button.attrs.spell and not next(bindings))
advance(.1); assert(BuffTap.action.id=={single} and not BuffTap.action.groupCast)
''')
    test(f'{group_name}: unchanged valid group click remains castable', setup+f'''
BuffTap.button.scripts.PreClick(nil,'LeftButton',true); assert(BuffTap.action.id=={group} and BuffTap.button.attrs.spell=={group})
''')
    test(f'{group_name}: healthy greater coverage prevents short-single refreshes', setup+f'''
for _,u in ipairs({{'player','party1','party2'}}) do aura(u,{single},'{name}',20); aura(u,{group},'{group_name}',500) end
refresh(); assert(not BuffTap.action)
''')
    test(f'{group_name}: group expiry inside the configured window remains actionable', setup+f'''
for _,u in ipairs({{'player','party1','party2'}}) do aura(u,{group},'{group_name}',20) end
refresh(); assert(BuffTap.action.id=={group} and BuffTap.action.needState=='expiring')
''')

test('Arcane Brilliance selects and remains clickable for a mixed-level party', '''
playerClass='MAGE'; spells={}; book={}
spell(1459,'Arcane Intellect',1); spell(23028,'Arcane Brilliance',56)
UnitLevel=function(u) return u=='player' and 60 or 46 end
BuffTap.db.group=true; BuffTap.db.groupNeed=3; bags[17020]=1
refresh()
assert(BuffTap.action and BuffTap.action.id==23028 and BuffTap.action.groupCount==3)
BuffTap.button.scripts.PreClick(nil,'LeftButton',true)
assert(BuffTap.action and BuffTap.button.attrs.spell==23028)
''')

test('Group ranks count mixed-level recipients without a learning-level gate', '''
spell(21849,'Gift of the Wild',50); spell(21850,'Gift of the Wild',60)
UnitLevel=function(u) return u=='party1' and 55 or 60 end
BuffTap.db.group=true; BuffTap.db.groupNeed=3; refresh()
assert(BuffTap.action.id==21850 and BuffTap.action.groupCount==3)
''')
test('Same-rank subgroup still qualifies in a mixed-level party', '''
spell(21849,'Gift of the Wild',50); spell(21850,'Gift of the Wild',60)
UnitLevel=function(u) return u=='party1' and 55 or 60 end
BuffTap.db.group=true; BuffTap.db.groupNeed=2; refresh()
assert(BuffTap.action.id==21850 and BuffTap.action.groupCount==3)
''')
test('Group click cancels if a second recipient moves out of range', '''
spell(21849,'Gift of the Wild',50); UnitLevel=function() return 60 end; BuffTap.db.group=true; refresh()
UnitDistanceSquared=function(u) return u=='party2' and 10201 or 100,true end
BuffTap.button.scripts.PreClick(nil,'LeftButton',true); assert(not BuffTap.action and not BuffTap.button.attrs.spell)
''')
test('Group click cancels when assignments change after display', '''
spell(21849,'Gift of the Wild',50); UnitLevel=function() return 60 end; BuffTap.db.group=true; refresh()
BuffTap.db.buffClasses.motw={DRUID=false}
BuffTap.button.scripts.PreClick(nil,'LeftButton',true); assert(not BuffTap.action and not BuffTap.button.attrs.spell)
''')
test('Group click fails closed when another recipient aura is unreadable', '''
spell(21849,'Gift of the Wild',50); UnitLevel=function() return 60 end; BuffTap.db.group=true; refresh()
local fn=C_UnitAuras.GetAuraDataByIndex; C_UnitAuras.GetAuraDataByIndex=function(u,i) if u=='party2' then error('restricted') end return fn(u,i) end
BuffTap.button.scripts.PreClick(nil,'LeftButton',true); assert(not BuffTap.action and not BuffTap.button.attrs.spell)
''')
test('No new inventory polling or aura scans while supply snapshot is idle', flask+'''
local before=countCalls; local scans=BuffTap.stats and BuffTap.stats.auraScans
for i=1,500 do BuffTap:SyncSupplies() end
assert(countCalls==before and (not scans or BuffTap.stats.auraScans==scans))
''')
test('Changed consumable effect is excluded from usable supply stock', flask+'''
items[13510].spell=999999; BuffTap.itemMeta={}; bagEvent()
assert(BuffTap.supplyEntries[1].count==0 and BuffTap.supplyEntries[1].state=='unusable' and BuffTap.supplyEntries[1].mappingMismatch)
''')
test('Incomplete item spell data never triggers a low-stock warning', flask+'''
items[13510].spell=nil; BuffTap.itemMeta={}; bagEvent()
assert(BuffTap.supplyEntries[1].state=='unknown' and #BuffTap.supplyWarnings==0 and BuffTap.itemRequests[13510])
''')
test('Ready check does not duplicate a newly detected private stock alert', flask+'''
BuffTap.db.suppliesChat=true; bags[13510]=0; local before=#prints; BuffTap:ReportSupplies()
assert(#prints==before+1 and prints[#prints]:find('Supply check:'))
''')
test('Live usable group spell accepts waived reagents without a talent subsystem', '''
spell(21849,'Gift of the Wild',50); UnitLevel=function() return 60 end; BuffTap.db.group=true; bags[17021]=0
C_Spell.IsSpellUsable=function() return true,false end
refresh(); assert(BuffTap.action and BuffTap.action.groupCast)
assert(not BuffTap.ReagentWaiverAuras and not BuffTap.RecoveryReagents)
''')
test('Uninitialized backpack slots prevent false zero-stock warnings', '''
stock(13510,17626); consumables('flask'); bags[13510]=0; C_Container.GetContainerNumSlots=function() return 0 end
BuffTap.db.suppliesEnabled=true; BuffTap.db.suppliesChat=true; BuffTap:InitDB(); advance(2.1)
assert(not BuffTap.supplyInventoryReady and #prints==0 and #BuffTap.supplyWarnings==0)
bags[13510]=5; C_Container.GetContainerNumSlots=function() return 16 end
BuffTap.events.scripts.OnEvent(nil,'BAG_UPDATE_DELAYED'); advance(2.1)
assert(BuffTap.supplyInventoryReady and BuffTap.supplyEntries[1].state=='ok' and #prints==0)
''')
test('Unavailable bag capacity API leaves stock loading without retry polling', '''
stock(13510,17626); consumables('flask'); BuffTap.db.suppliesEnabled=true; C_Container=nil
BuffTap:InitDB(); advance(2.1); assert(not BuffTap.supplyInventoryReady and #BuffTap.supplyWarnings==0)
local before=countCalls; advance(60); assert(countCalls==before and not BuffTap.timers['supplies-settle'])
''')


test('Supply choice setter refreshes preferences without recounting stock', flask+'''
stock(13512,17628); bags[13512]=9; bagEvent()
local before=countCalls; BuffTap:SetConsumableChoice(BuffTap:ConsumableFamily('flask'),13512); BuffTap:SyncSupplies()
assert(BuffTap.supplyEntries[1].ids[1]==13512 and BuffTap.supplyEntries[1].count==9 and countCalls==before)
''')
test('Main item picker refreshes tracked supply immediately', flask+'''
stock(13512,17628); bags[13512]=9; bagEvent(); BuffTap:Options(); BuffTap:ChooseConsumable(BuffTap:ConsumableFamily('flask'))
local row=BuffTap.itemPicker.rows[1]; row.itemID=13512; row.scripts.OnClick(row)
assert(BuffTap.supplyEntries[1].ids[1]==13512 and BuffTap.supplyEntries[1].count==9)
''')
test('Quick item chooser refreshes tracked supply', flask+'''
stock(13512,17628); bags[13512]=9; bagEvent(); BuffTap:Refresh(); BuffTap.db.helperQuick=true; BuffTap:ShowQuickChoices(BuffTap.action)
local row=BuffTap.quickChoices.rows[1]; row.itemID=13512; row.scripts.OnClick(row); advance(.1)
assert(BuffTap.supplyEntries[1].ids[1]==13512)
''')
test('Quick item choice belongs to the spec you are in', flask+'''
GetNumSpecGroups=function() return 2 end; C_SpecializationInfo=C_SpecializationInfo or {}; C_SpecializationInfo.GetActiveSpecGroup=function() return 1 end
stock(13512,17628); bags[13512]=9; bagEvent(); BuffTap:Refresh(); BuffTap:SetSpecEnabled(true); BuffTap:SetEditSpec(2); BuffTap.db.helperQuick=true; BuffTap:ShowQuickChoices(BuffTap.action)
local row=BuffTap.quickChoices.rows[1]; row.itemID=13512; row.scripts.OnClick(row)
local one=BuffTap:SpecValues(1,'consumables'); assert(one and one.consumableChoices and one.consumableChoices.flask==13512)
local two=BuffTap:SpecValues(2,'consumables'); assert(not (two and two.consumableChoices and two.consumableChoices.flask==13512))
assert(BuffTap.db.consumableChoices.flask~=13512)
''')
test('Consumable master options removes disabled supply warnings', flask+'''
bags[13510]=0; bagEvent(); assert(#BuffTap.supplyWarnings==1); BuffTap:Options()
local c=BuffTap.options.consumablesEnable; c:SetChecked(false); c.scripts.OnClick(c)
assert(#BuffTap.supplyEntries==0 and #BuffTap.supplyWarnings==0 and not BuffTap.supplyBadge.shown)
''')
test('Consumable family options removes disabled supply', flask+'''
BuffTap:Options(); local c=BuffTap.options.consumableRows[2].enable; c:SetChecked(false); c.scripts.OnClick(c)
assert(#BuffTap.supplyEntries==0)
''')
test('Consumables slash toggle refreshes stock definitions', flask+'''
SlashCmdList.BUFFTAP('consumables off'); assert(#BuffTap.supplyEntries==0)
SlashCmdList.BUFFTAP('consumables on'); assert(#BuffTap.supplyEntries==1)
''')
test('Weapon picker refreshes and deduplicates new poison preferences', poisons+'''
stock(2892,2823); bags[2892]=8; bagEvent(); BuffTap:Options()
local rows=BuffTap.options.weaponPickers.main.menu.rows
for _,r in ipairs(rows) do if r.choice=='deadly-poison' then r.scripts.OnClick(r); break end end
assert(#BuffTap.supplyEntries==2 and BuffTap.supplyEntries[1].key=='poison:deadly-poison')
for _,r in ipairs(rows) do if r.choice==nil then r.scripts.OnClick(r); break end end
assert(#BuffTap.supplyEntries==1 and BuffTap.supplyEntries[1].key=='poison:instant-poison')
''')

print(f'ALL {len(tests)} SCENARIOS PASSED')
(ROOT/'tests/last-run-1.3.0.txt').write_text('\n'.join('PASS '+name for name in tests)+
    f'\n\n{len(tests)} scenarios passed under Lua 5.1. Mocked APIs; no in-client cast or visual verification.\n')
test('Supplies page has its own header and light (1.24.4)',"""local B=BuffTap; B:Options(); local f=B.options
local p=f.pages[15]; assert(p.headerIcon,'header icon')
B.db.consumablesEnabled=false; B.db.suppliesEnabled=true; assert(B:NavStatus(5)==false and B:NavStatus(15)==true)
assert(f.supplyEnable:GetParent()~=f.pages[5],'supply switch not on Consumables')""")
test('Supplies page Customize look opens the Supplies look',"""local B=BuffTap; B:Options(); local f=B.options; local b=f.pages[15].customizeLook
assert(b,'button'); b.scripts.OnClick(b); assert(f.activeTab==8 and f.appearanceView=='supply',tostring(f.appearanceView))""")
test('Supplies explain disabled removal for selections and keep custom removal enabled', flask+'''
local B=BuffTap
stock(99991,123); assert(B:AddSupplyItem(99991))
B:Options(); B:UpdateSupplyOptions()
local custom=B.options.supplyRows[1]
local selected=B.options.supplyRows[2]
assert(custom.entry.kind=='custom' and custom.remove.enabled and not custom.removeHelp:IsShown())
assert(selected.entry.kind=='consumable' and selected.remove:IsShown() and not selected.remove.enabled and selected.removeHelp:IsShown())
local tip
local originalTooltip=B.OptionsTheme.Tooltip
B.OptionsTheme.Tooltip=function(_,_,body) tip=body end
selected.removeHelp.scripts.OnEnter(selected.removeHelp)
B.OptionsTheme.Tooltip=originalTooltip
assert(tip=='Change your Consumables selection to remove this row.')
''')

# Hunter ammo and pet food that follow what is in use.
hunter='''
playerClass='HUNTER'; BuffTap.readinessClassToken=nil
spell(6991,'Feed Pet')
local gear={[18]=2504,[0]=2512}
local weapon={[2504]={2,2},[2508]={2,3},[2947]={2,16}}
local names={[2504]='Worn Shortbow',[2512]='Rough Arrow',[2515]='Sharp Arrow',[2516]='Light Shot',[8952]='Roasted Quail',[3771]='Wild Hog Shank',[4599]='Cured Ham Steak',[117]='Tough Jerky'}
local effects={[8952]=1131,[4599]=1129,[3771]=1127,[117]=433}
local contents={8952,4599}
local eats=true
petExists=true
UnitExists=function(unit) return unit=='player' or unit=='pet' and petExists end
GetInventoryItemID=function(unit,slot) return gear[slot] end
C_Item.GetItemInfoInstant=function(id) local w=weapon[id]; return id,'','','',134400,w and w[1] or 0,w and w[2] or 0 end
C_Item.GetItemNameByID=function(id) return names[id] end
C_Item.GetItemSpell=function(id) return 'Food',effects[id] end
UnitLevel=function() return 50 end
C_PetInfo={GetPetHappiness=function() return 3 end,CanPetEatItem=function() return eats end}
C_Container.GetContainerNumSlots=function(bag) return bag==0 and 16 or 0 end
C_Container.GetContainerItemID=function(bag,slot) return bag==0 and contents[slot] or nil end
bags[2512]=600; bags[2515]=50; bags[2516]=400; bags[8952]=2; bags[4599]=4; bags[117]=9
BuffTap.db.supplyHunter=true; BuffTap.db.suppliesEnabled=true
BuffTap.db.helperPetFeed=true; BuffTap.db.petFeedAuto=true
BuffTap:InitDB(); BuffTap:SyncReadiness(); advance(2.1)
local function fire(...) BuffTap.events.scripts.OnEvent(nil,...); advance(.4) end
local function row(key) for _,e in ipairs(BuffTap.supplyEntries) do if e.key==key then return e end end end
'''
test('Hunter stock tracking is opt-in and adds nothing for other classes',hunter+'''
assert(row('auto:ammo') and row('auto:petfood'))
BuffTap.db.supplyHunter=false; BuffTap:InvalidateSupplies(true); BuffTap:SyncSupplies()
assert(#BuffTap.supplyEntries==0)
BuffTap.db.supplyHunter=true; playerClass='MAGE'; BuffTap.readinessClassToken=nil
BuffTap:InvalidateSupplies(true); BuffTap:SyncSupplies(); assert(#BuffTap.supplyEntries==0)
''')
test('Hunter stock tracking never turns on supply warnings or alerts by itself',hunter+'''
BuffTap.db.suppliesEnabled=false; BuffTap.db.suppliesChat=true; BuffTap.db.suppliesSound=true
BuffTap:InitDB(); BuffTap:ShowSuppliesOptions()
local f=BuffTap.options; local before=#prints
for _,on in ipairs({false,true}) do f.supplyHunter:SetChecked(on); f.supplyHunter.scripts.OnClick(f.supplyHunter) end
gear[0]=2515; contents={}; fire('PLAYER_EQUIPMENT_CHANGED',0); fire('BAG_UPDATE_DELAYED'); fire('UNIT_PET','player'); advance(3)
assert(BuffTap.db.supplyHunter and not BuffTap.db.suppliesEnabled and not f.supplyEnable:GetChecked())
assert(#prints==before and #BuffTap.supplyWarnings==0 and not (BuffTap.supplyBadge and BuffTap.supplyBadge:IsShown()))
''')
test('Pet and tracking points hunters to Supplies without changing settings','''
playerClass='HUNTER'; BuffTap.readinessClassToken=nil; BuffTap:HelperOptions()
local h=BuffTap.helperWindow; assert(h.supplyPointer:IsShown() and h.supplyPointerButton:IsShown() and not h.stonePointer:IsShown())
h.supplyPointerButton.scripts.OnClick(h.supplyPointerButton)
assert(BuffTap.options.pages[15].shown and not BuffTap.db.suppliesEnabled and not BuffTap.db.supplyHunter)
playerClass='WARLOCK'; BuffTap.readinessClassToken=nil; BuffTap:UpdateHelperOptions()
assert(not h.supplyPointer:IsShown() and not h.supplyPointerButton:IsShown() and h.stonePointer:IsShown())
''')
test('Hunter ammo stock follows the equipped ammo and keeps its warning level',hunter+'''
local ammo=row('auto:ammo')
assert(ammo.name=='Rough Arrow' and ammo.count==600 and ammo.state=='ok' and ammo.settings.minimum==200 and ammo.settings.target==1000)
ammo.settings.minimum=300
gear[0]=2515; fire('PLAYER_EQUIPMENT_CHANGED',0)
ammo=row('auto:ammo')
assert(ammo.name=='Sharp Arrow' and ammo.count==50 and ammo.state=='low' and ammo.settings.minimum==300)
assert(#BuffTap.db.supplyCustom==0)
BuffTap:InitDB(); assert(BuffTap.db.supplySettings['auto:ammo'].minimum==300)
''')
test('Hunter ammo still warns when the last shot empties the slot',hunter+'''
gear[0]=nil; bags[2512]=0; fire('BAG_UPDATE_DELAYED')
assert(row('auto:ammo').state=='empty' and row('auto:ammo').name=='Rough Arrow')
gear[18]=2508; fire('PLAYER_EQUIPMENT_CHANGED',18); assert(not row('auto:ammo'))
gear[0]=2516; fire('PLAYER_EQUIPMENT_CHANGED',0); assert(row('auto:ammo').count==400)
gear[18]=2947; fire('PLAYER_EQUIPMENT_CHANGED',18); assert(not row('auto:ammo'),'thrown weapons use no ammo')
''')
test('Hunter stock tracking leaves hand-tracked items to their own row',hunter+'''
BuffTap:AddSupplyItem(2512); BuffTap.db.petFeedFood=8952; BuffTap:AddSupplyItem(8952); BuffTap:SyncSupplies()
assert(row('custom:2512') and row('custom:8952') and not row('auto:ammo') and not row('auto:petfood'))
BuffTap:RemoveSupplyItem(2512); BuffTap:SyncSupplies(); assert(row('auto:ammo'))
''')
test('Hunter pet food stock counts what Auto can feed and follows a pin',hunter+'''
local food=row('auto:petfood')
assert(food.count==6 and food.state=='ok' and food.settings.minimum==5 and food.settings.target==20)
contents={117}; fire('BAG_UPDATE_DELAYED'); food=row('auto:petfood')
assert(food.count==0 and food.state=='empty','outgrown food is not stock')
BuffTap.db.petFeedFood=8952; bags[8952]=2; fire('BAG_UPDATE_DELAYED'); food=row('auto:petfood')
assert(food.name=='Roasted Quail' and food.count==2 and food.state=='low')
BuffTap.db.helperPetFeed=false; BuffTap:SyncReadiness(); fire('BAG_UPDATE_DELAYED'); assert(not row('auto:petfood'))
''')
test('Hunter pet food stock never warns without a readable pet and recovers with it',hunter+'''
petExists=false; fire('UNIT_PET','player')
assert(row('auto:petfood').state=='unknown' and #BuffTap.supplyWarnings==0)
IsPlayerSpell=function(id) return id==415370 end
BuffTap:InvalidateSupplies(true); BuffTap:SyncSupplies(); assert(not row('auto:petfood'),'petless Lone Wolf needs no food row')
petExists=true; fire('UNIT_PET','player'); assert(row('auto:petfood').state=='ok')
eats=nil; fire('BAG_UPDATE_DELAYED'); assert(row('auto:petfood').state=='unknown' and #BuffTap.supplyWarnings==0)
''')
test('Unreadable pet food slot IDs are unknown and never warn',hunter+'''
local get=C_Container.GetContainerItemID
local broken=true
C_Container.GetContainerItemID=function(bag,slot)
 if broken and bag==0 and contents[slot] then error('unreadable slot') end
 return get(bag,slot)
end
BuffTap.db.suppliesChat=true; BuffTap.db.suppliesSound=true
local before=#prints
fire('BAG_UPDATE_DELAYED')
assert(row('auto:petfood').state=='unknown' and #BuffTap.supplyWarnings==0 and #prints==before)
broken=false; fire('BAG_UPDATE_DELAYED')
assert(row('auto:petfood').state=='ok' and row('auto:petfood').count==6)
contents={}; fire('BAG_UPDATE_DELAYED')
assert(row('auto:petfood').state=='empty' and #prints==before+1)
''')
test('Hunter pet food stock updates when item data arrives',hunter+'''
effects[8952]=nil; effects[4599]=nil; fire('BAG_UPDATE_DELAYED'); assert(row('auto:petfood').state=='unknown')
effects[8952]=1131; effects[4599]=1129; fire('ITEM_DATA_LOAD_RESULT',8952,true); advance(.4)
assert(row('auto:petfood').count==6)
''')
test('Hunter stock switch appears on Supplies and rows cannot be removed by accident',hunter+'''
BuffTap:ShowSuppliesOptions(); local f=BuffTap.options
assert(f.supplyHunter:IsShown() and f.supplyHunter:GetChecked())
assert(f.supplyRows[1].entry.key=='auto:ammo' and f.supplyRows[1].removeHelp:IsShown())
f.supplyHunter:SetChecked(false); f.supplyHunter.scripts.OnClick(f.supplyHunter)
assert(not BuffTap.db.supplyHunter and not f.supplyRows[1]:IsShown())
''')
test('Hunter stock switch is hidden for other classes',"BuffTap:ShowSuppliesOptions(); assert(not BuffTap.options.supplyHunter:IsShown())")
test('Changing pet food settings clears its old stock warning at once',hunter+'''
local function low() for _,e in ipairs(BuffTap.supplyWarnings or {}) do if e.key=='auto:petfood' then return true end end end
contents={}; bags[117]=0; BuffTap.db.petFeedFood=117; fire('BAG_UPDATE_DELAYED'); assert(low())
BuffTap:HelperOptions(); local w=BuffTap.helperWindow
contents={8952}; bags[8952]=50; BuffTap.supplyCounts={}
w.petFeedFood.scripts.OnClick(nil,'RightButton'); advance(1); assert(not low())
BuffTap.db.petFeedFood=117; fire('BAG_UPDATE_DELAYED'); assert(low())
w.petFeedCheck:SetChecked(false); w.petFeedCheck.scripts.OnClick(w.petFeedCheck); advance(1); assert(not low())
''')
test('Pet food settings never switch on supply warnings',hunter+'''
BuffTap.db.suppliesEnabled=false; BuffTap.db.suppliesChat=true; BuffTap.supplyWarnings={}; contents={}
BuffTap:HelperOptions(); local w=BuffTap.helperWindow; local before=#prints
for _,v in ipairs({false,true}) do w.petFeedAutoCheck:SetChecked(v); w.petFeedAutoCheck.scripts.OnClick(w.petFeedAutoCheck); advance(1) end
assert(BuffTap.db.suppliesEnabled==false and #BuffTap.supplyWarnings==0 and #prints==before)
''')
test('Automatic stock switches travel with a same-class import but never to another class',hunter+'''
BuffTap.db.suppliesEnabled=false; local text=BuffTap:ExportSettings()
BuffTap.db.supplyHunter=false; assert(BuffTap:ImportSettings(text))
assert(BuffTap.db.supplyHunter==true and BuffTap.db.suppliesEnabled==false)
BuffTap.db.supplyHunter=false; playerClass='MAGE'; BuffTap.readinessClassToken=nil
assert(BuffTap:ImportSettings(text) and BuffTap.db.supplyHunter==false)
''')
shards='''
playerClass='WARLOCK'; BuffTap.readinessClassToken=nil
C_Item.GetItemNameByID=function(id) if id==6265 then return 'Soul Shard' end end
bags[6265]=4; BuffTap.db.supplyShards=true; BuffTap.db.suppliesEnabled=true; BuffTap.db.suppliesChat=true
BuffTap:InitDB(); advance(2.1)
local function fire(...) BuffTap.events.scripts.OnEvent(nil,...); advance(.4) end
local function row(key) for _,e in ipairs(BuffTap.supplyEntries or {}) do if e.key==key then return e end end end
'''
test('Soul Shard stock warns once when low and keeps its own warning level',shards+'''
local e=row('auto:shards'); assert(e.name=='Soul Shard' and e.count==4 and e.state=='ok' and e.settings.minimum==3 and e.settings.target==10 and #prints==0)
bags[6265]=2; fire('BAG_UPDATE_DELAYED'); assert(row('auto:shards').state=='low' and #prints==1)
bags[6265]=0; fire('BAG_UPDATE_DELAYED'); assert(row('auto:shards').state=='empty' and #prints==1)
row('auto:shards').settings.minimum=6; BuffTap:InitDB(); assert(BuffTap.db.supplySettings['auto:shards'].minimum==6)
''')
test('Soul Shard tracking is off by default, Warlock-only and defers to a hand-tracked row',shards+'''
BuffTap:AddSupplyItem(6265); BuffTap:SyncSupplies(); assert(row('custom:6265') and not row('auto:shards'))
BuffTap:RemoveSupplyItem(6265); BuffTap:SyncSupplies(); assert(row('auto:shards'))
BuffTap.db.supplyShards=false; fire('BAG_UPDATE_DELAYED'); assert(#BuffTap.supplyEntries==0)
BuffTap.db.supplyShards=nil; BuffTap:InitDB(); assert(BuffTap.db.supplyShards==false)
BuffTap.db.supplyShards=true; playerClass='MAGE'; BuffTap.readinessClassToken=nil; fire('BAG_UPDATE_DELAYED'); assert(#BuffTap.supplyEntries==0)
''')
test('Soul Shard switch never turns on supply warnings by itself',shards+'''
BuffTap.db.suppliesEnabled=false; BuffTap.db.supplyShards=false; BuffTap:InitDB(); BuffTap:ShowSuppliesOptions()
local f=BuffTap.options; assert(f.supplyShards:IsShown() and not f.supplyShards:GetChecked() and not f.supplyHunter:IsShown())
f.supplyShards:SetChecked(true); f.supplyShards.scripts.OnClick(f.supplyShards)
assert(f.supplyRows[1].entry.key=='auto:shards' and f.supplyRows[1].removeHelp:IsShown())
bags[6265]=0; fire('BAG_UPDATE_DELAYED'); advance(3)
assert(BuffTap.db.supplyShards and not BuffTap.db.suppliesEnabled and #prints==0 and #BuffTap.supplyWarnings==0 and not (BuffTap.supplyBadge and BuffTap.supplyBadge:IsShown()))
''')
reagents='''
names={[17020]='Arcane Powder',[17031]='Rune of Teleportation',[17056]='Light Feather',[17028]='Holy Candle',[17029]='Sacred Candle',[17038]='Ironwood Seed',[17034]='Maple Seed',[5565]='Infernal Stone',[6265]='Soul Shard'}
C_Item.GetItemNameByID=function(id) return names[id] end
function class(c) playerClass=c; BuffTap.readinessClassToken=nil end
function perk(on) spell(1225503,'Reagent Economy'); spells[1225503].known=on end
local function fire(...) BuffTap.events.scripts.OnEvent(nil,...); advance(.4) end
local function row(key) for _,e in ipairs(BuffTap.supplyEntries or {}) do if e.key==key then return e end end end
class('MAGE'); spell(23028,'Arcane Brilliance'); spell(3561,'Teleport: Stormwind'); spell(130,'Slow Fall')
BuffTap.db.supplyReagents=true; BuffTap.db.suppliesEnabled=true; BuffTap.db.suppliesChat=true
bags[17020]=9; bags[17031]=0; bags[17056]=0; BuffTap:InitDB(); advance(2.1)
'''
test('Class reagents follow known spells and only the common ones start on',reagents+'''
local p=row('reagent:17020'); assert(p.name=='Arcane Powder' and p.state=='ok' and p.settings.enabled and p.settings.minimum==5 and p.settings.target==20 and not p.settings.anywhere)
assert(p.detail:find('Arcane Brilliance',1,true)); assert(not row('reagent:17032'))
assert(row('reagent:17031').settings.enabled==false and row('reagent:17056').settings.enabled==false and #prints==0)
bags[17020]=4; fire('BAG_UPDATE_DELAYED'); assert(p and row('reagent:17020').state=='low' and #prints==1)
row('reagent:17020').settings.minimum=7; BuffTap:InitDB(); assert(BuffTap.db.supplySettings['reagent:17020'].minimum==7)
''')
test('Reagent Economy quiets covered reagents only and warnings return without it',reagents+'''
perk(true); bags[17020]=0; row('reagent:17056').settings.enabled=true; fire('SPELLS_CHANGED')
assert(row('reagent:17020').state=='waived' and row('reagent:17056').state=='empty' and #BuffTap.supplyWarnings==1)
local before=#prints; row('reagent:17056').settings.enabled=false; BuffTap:ReportSupplies(); assert(prints[#prints]:find('meet their warning',1,true))
perk(false); fire('SPELLS_CHANGED'); assert(row('reagent:17020').state=='empty' and #BuffTap.supplyWarnings==1)
''')
test('An unreadable Reagent Economy state never warns',reagents+'''
bags[17020]=0; local known=C_SpellBook.IsSpellKnown; C_SpellBook.IsSpellKnown=function(id,...) if id==1225503 then return nil end return known(id,...) end
IsPlayerSpell=nil; fire('BAG_UPDATE_DELAYED'); assert(row('reagent:17020').state=='unknown' and #BuffTap.supplyWarnings==0 and #prints==0)
''')
test('Reagent rows track separate rank items and keep shared item settings stable',reagents+'''
class('PRIEST'); spell(21562,'Prayer of Fortitude'); spell(27683,'Prayer of Shadow Protection'); fire('SPELLS_CHANGED')
assert(row('reagent:17028').ids[1]==17028 and row('reagent:17029').ids[1]==17029)
row('reagent:17029').settings.enabled=false
spell(21564,'Prayer of Fortitude'); fire('SPELLS_CHANGED')
local f=row('reagent:17029')
assert(row('reagent:17028') and not f.settings.enabled and f.detail:find('Shadow Protection',1,true))
assert(f.detail:find('Prayer of Fortitude',1,true))
local candles=0
for _,entry in ipairs(BuffTap.supplyEntries) do if entry.ids[1]==17029 then candles=candles+1 end end
assert(candles==1)
class('DRUID'); spell(20484,'Rebirth'); spell(20748,'Rebirth'); spell(21849,'Gift of the Wild'); spell(21850,'Gift of the Wild')
perk(true); fire('TRAIT_CONFIG_UPDATED',42)
for _,id in ipairs({17038,17021,17026}) do assert(row('reagent:'..id).state=='waived') end
assert(not row('reagent:17034')) -- Rebirth uses only its highest known rank.
''')
test('Legacy reagent thresholds follow the original known item',reagents+'''
class('PRIEST'); spell(21562,'Prayer of Fortitude'); spell(27683,'Prayer of Shadow Protection')
BuffTap.db.supplySettings['reagent:fortitude']={enabled=false,minimum=7,target=10,anywhere=true}
BuffTap.db.supplySettings['reagent:prayers']={enabled=true,minimum=9,target=20,anywhere=false}
local known=C_SpellBook.IsSpellKnown
C_SpellBook.IsSpellKnown=function(id,...) if id==21564 then return nil end return known(id,...) end
BuffTap:InitDB(); fire('SPELLS_CHANGED')
assert(not row('reagent:17028') and BuffTap.db.supplySettings['reagent:fortitude'].minimum==7)
C_SpellBook.IsSpellKnown=known
BuffTap:InitDB(); fire('SPELLS_CHANGED')
assert(not row('reagent:17028').settings.enabled and row('reagent:17028').settings.minimum==7 and row('reagent:17028').settings.anywhere)
assert(row('reagent:17029').settings.minimum==9)
assert(not BuffTap.db.supplySettings['reagent:fortitude'] and not BuffTap.db.supplySettings['reagent:prayers'])
spell(21564,'Prayer of Fortitude'); fire('SPELLS_CHANGED')
assert(row('reagent:17029').settings.minimum==9 and row('reagent:17028').settings.minimum==7)
''')
test('A committed trait change or player spec change refreshes reagent warnings without bag activity',reagents+'''
assert(BuffTap.events.registered.TRAIT_CONFIG_UPDATED)
bags[17020]=0; fire('BAG_UPDATE_DELAYED'); assert(row('reagent:17020').state=='empty')
perk(true); fire('TRAIT_CONFIG_UPDATED',42)
assert(row('reagent:17020').state=='waived' and #BuffTap.supplyWarnings==0)
perk(false); fire('PLAYER_SPECIALIZATION_CHANGED','party1')
assert(row('reagent:17020').state=='waived')
fire('PLAYER_SPECIALIZATION_CHANGED','player')
assert(row('reagent:17020').state=='empty' and #BuffTap.supplyWarnings==1)
''')
test('Cold reagent spellbook retries until readable and stops after the bounded attempts',reagents+'''
local lines=0
C_SpellBook.GetNumSpellBookSkillLines=function() return lines end
perk(true); bags[17020]=0; fire('PLAYER_TALENT_UPDATE')
assert(not row('reagent:17020') and #BuffTap.supplyWarnings==0 and #prints==0)
lines=1; advance(.6)
assert(row('reagent:17020').state=='waived' and not BuffTap.timers['supplies-reagents'])
lines=0; fire('TRAIT_CONFIG_UPDATED',42); advance(3)
assert(not row('reagent:17020') and #prints==0 and BuffTap.reagentRetries==3 and not BuffTap.timers['supplies-reagents'])
''')
test('Class reagents are off by default, defer to hand-tracked rows and never cross classes',reagents+'''
BuffTap:AddSupplyItem(17020); BuffTap:SyncSupplies(); assert(row('custom:17020') and not row('reagent:17020'))
BuffTap:RemoveSupplyItem(17020); BuffTap:SyncSupplies(); assert(row('reagent:17020'))
for _,c in ipairs({'HUNTER','WARRIOR'}) do class(c); fire('SPELLS_CHANGED'); assert(#BuffTap.supplyEntries==0 and not BuffTap:HasClassReagents()) end
class('MAGE'); local text=BuffTap:ExportSettings(); BuffTap.db.supplyReagents=false; class('PRIEST'); assert(BuffTap:ImportSettings(text) and BuffTap.db.supplyReagents==false)
BuffTap.db.supplyReagents=nil; BuffTap:InitDB(); assert(BuffTap.db.supplyReagents==false)
''')
test('Class reagent switch never turns on supply warnings',reagents+'''
BuffTap.db.suppliesEnabled=false; BuffTap.db.supplyReagents=false; BuffTap:InitDB(); bags[17020]=0; BuffTap:ShowSuppliesOptions()
local f=BuffTap.options; assert(f.supplyReagents:IsShown() and not f.supplyReagents:GetChecked() and not f.supplyShards:IsShown())
f.supplyReagents:SetChecked(true); f.supplyReagents.scripts.OnClick(f.supplyReagents)
assert(f.supplyRows[1].entry.key=='reagent:17020' and f.supplyRows[1].removeHelp:IsShown())
perk(true); fire('TRAIT_CONFIG_UPDATED',42); assert(f.supplyRows[1].state.text=='Not needed')
fire('BAG_UPDATE_DELAYED'); advance(3)
assert(not BuffTap.db.suppliesEnabled and #prints==0 and #BuffTap.supplyWarnings==0 and not (BuffTap.supplyBadge and BuffTap.supplyBadge:IsShown()))
''')
test('Warlocks get both stock switches without overlap',reagents+'''
class('WARLOCK'); spell(1122,'Inferno'); BuffTap.db.supplyShards=true; bags[6265]=5; fire('SPELLS_CHANGED')
assert(BuffTap.supplyEntries[1].key=='auto:shards' and row('reagent:5565').settings.enabled==false)
BuffTap:ShowSuppliesOptions(); local f=BuffTap.options; assert(f.supplyShards:IsShown() and f.supplyReagents:IsShown())
local function y(box) local at; box.SetPoint=function(_,_,_,v) at=v end; return function() return at end end
local r=y(f.supplyReagents); BuffTap:UpdateSupplyOptions(); local low=r()
class('MAGE'); BuffTap:UpdateSupplyOptions(); assert(r()-low>=26,tostring(low)..' '..tostring(r())); assert(not f.supplyShards:IsShown())
''')
test('Items marked Everywhere remind outside towns while the rest wait for one',shards+'''
local resting=false; IsResting=function() return resting end
names=C_Item.GetItemNameByID; C_Item.GetItemNameByID=function(id) return id==2589 and 'Linen Cloth' or names(id) end
bags[6265]=1; bags[2589]=0; BuffTap:AddSupplyItem(2589); fire('BAG_UPDATE_DELAYED')
local s,l=row('auto:shards').settings,row('custom:2589').settings
assert(s.anywhere==true and l.anywhere==false and #BuffTap.supplyWarnings==2)
assert(BuffTap.supplyBadge:IsShown() and BuffTap:SupplyLabelText():find('Soul Shard',1,true) and not BuffTap:SupplyLabelText():find('+',1,true))
s.anywhere=false; BuffTap:UpdateSupplyBadge(); assert(not BuffTap.supplyBadge:IsShown())
resting=true; fire('PLAYER_UPDATE_RESTING'); assert(BuffTap.supplyBadge:IsShown() and BuffTap:SupplyLabelText():find('+1',1,true))
resting=false; fire('PLAYER_UPDATE_RESTING'); assert(not BuffTap.supplyBadge:IsShown())
BuffTap.db.supplyAnywhere=true; BuffTap:UpdateSupplyBadge(); assert(BuffTap.supplyBadge:IsShown() and #BuffTap:SupplyVisibleWarnings()==2)
''')
test('Everywhere never overrides disabled warnings, snooze or a hidden icon',shards+'''
IsResting=function() return false end
bags[6265]=1; fire('BAG_UPDATE_DELAYED'); assert(BuffTap.supplyBadge:IsShown())
BuffTap:SnoozeSupplies(); assert(not BuffTap.supplyBadge:IsShown()); BuffTap:RestoreSupplies(); assert(BuffTap.supplyBadge:IsShown())
BuffTap.db.supplyReminder=false; BuffTap:UpdateSupplyBadge(); assert(not BuffTap.supplyBadge:IsShown())
BuffTap.db.supplyReminder=true; BuffTap.db.suppliesEnabled=false; BuffTap:InitDB(); fire('BAG_UPDATE_DELAYED'); assert(not BuffTap.supplyBadge:IsShown())
''')
test('Everywhere defaults are filled in for rows saved by earlier versions',shards+'''
BuffTap:AddSupplyItem(2589); BuffTap:SyncSupplies()
BuffTap.db.supplySettings['auto:shards'].anywhere=nil; BuffTap.db.supplySettings['custom:2589'].anywhere=nil; BuffTap:InitDB()
assert(BuffTap.db.supplySettings['auto:shards'].anywhere==true and BuffTap.db.supplySettings['custom:2589'].anywhere==false)
''')
test('Everywhere box saves per item and Outside towns shows it ticked and locked',shards+'''
BuffTap:ShowSuppliesOptions(); local f=BuffTap.options; local r=f.supplyRows[1]
assert(r.everywhere:GetChecked() and r.everywhere:IsEnabled())
r.everywhere:SetChecked(false); r.everywhere.scripts.OnClick(r.everywhere); assert(r.entry.settings.anywhere==false)
f.supplyAnywhereCheck:SetChecked(true); f.supplyAnywhereCheck.scripts.OnClick(f.supplyAnywhereCheck)
assert(r.everywhere:GetChecked() and not r.everywhere:IsEnabled() and r.entry.settings.anywhere==false)
f.supplyAnywhereCheck:SetChecked(false); f.supplyAnywhereCheck.scripts.OnClick(f.supplyAnywhereCheck)
assert(not r.everywhere:GetChecked() and r.everywhere:IsEnabled())
''')
test('An open supply row tooltip follows the settled count',shards+'''
BuffTap:ShowSuppliesOptions(); local r=BuffTap.options.supplyRows[1]; local body
local original=BuffTap.OptionsTheme.Tooltip; BuffTap.OptionsTheme.Tooltip=function(_,_,text) body=text end
GameTooltip.IsOwned=function(_,frame) return frame==r end
bags[6265]=7; fire('BAG_UPDATE_DELAYED'); BuffTap.OptionsTheme.Tooltip=original
assert(body and body:find('Carried: 7',1,true),tostring(body))
''')

test('Supply corner count resets and custom text colours survive',"""
local B=BuffTap; B:NormalizeSupplyReminder(); B:CreateSupplyBadge(); local f=B.supplyBadge; B:StyleSupplyBadge(f)
local w={{name='Food',count=0,settings={target=10}},{name='Water'}}
B:PaintSupplyLabel(f,nil,w)
assert(not f.helperRim and f.extraCount.shown and f.extraCount.text=='+1' and not f.time.text:find('+',1,true) and f.time.text:find('|cffff9975',1,true))
table.remove(w); B.db.supplyIconStyle='modern'; B.db.supplyTextColor='cyan'; B:StyleSupplyBadge(f); B:PaintSupplyLabel(f,nil,w)
assert(not f.extraPlate.shown and not f.helperRim and f.time.text:find('0 / 10',1,true))
B.db.supplyShowName=false; B.db.supplyShowCount=false; B:PaintSupplyLabel(f,nil,w); assert(not f.helperShade.shown)
""")
