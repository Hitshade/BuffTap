from test_helpers import test

ready='''
BuffTap:ResetStats()
for _,b in ipairs(BuffTap.Buffs) do BuffTap.db.buffs[b.key]=false end
playerClass='WARLOCK'; spells={}; book={}; BuffTap.bookDirty=true
petExists=false; petDead=false; petID='Pet-one'; speed=0; vehicle=false
local exists=UnitExists
UnitExists=function(u) if u=='pet' then return petExists end return exists(u) end
UnitIsDeadOrGhost=function(u) if u=='pet' then return petDead end return dead end
local guid=UnitGUID
UnitGUID=function(u) if u=='pet' then return petID end return guid(u) end
UnitInVehicle=function() return vehicle end
GetUnitSpeed=function() return speed end
function event(e,...) BuffTap.events.scripts.OnEvent(nil,e,...) end
spell(688,'Summon Imp'); spell(697,'Summon Voidwalker'); spell(712,'Summon Succubus'); spell(713,'Summon Incubus'); spell(691,'Summon Felhunter')
BuffTap.db.helperPet=true; BuffTap.db.helperDemon=688
'''
stone=ready+'''
BuffTap.db.helperPet=false; BuffTap.db.helperHealthstone=true
spell(6201,'Create Healthstone'); stock(5512,6262); bags[5512]=0; bags[6265]=2
NUM_BAG_SLOTS=4; freeSlots=4; bagFamily=0; bagContents={}
C_Container={
 GetContainerNumSlots=function(b) return b==0 and 4 or 0 end,
 GetContainerNumFreeSlots=function(b) return freeSlots,bagFamily end,
 GetContainerItemID=function(b,s) return bagContents[s] end,
 GetContainerItemInfo=function(b,s) return bagContents[s] and {itemID=bagContents[s],stackCount=1} end,
}
'''
test('Readiness stays off with zero inventory or pet probes', '''
playerClass='WARLOCK'; for _,b in ipairs(BuffTap.Buffs) do BuffTap.db.buffs[b.key]=false end
local before=countCalls; local base=UnitExists
UnitExists=function(u) assert(u~='pet'); return base(u) end
for i=1,100 do BuffTap:Refresh() end
assert(not BuffTap.db.helperPet and not BuffTap.db.helperHealthstone and countCalls==before)
assert(not BuffTap.events.registered.UNIT_PET)
''')
test('Preferred demon prepares a spell and explicit player target',ready+'''
refresh(); assert(BuffTap.action.id==688 and BuffTap.action.source=='readiness')
assert(BuffTap.button.attrs.type1=='spell' and BuffTap.button.attrs.spell==688 and BuffTap.button.attrs.unit=='player' and not BuffTap.button.attrs.item)
''')
test('Any living demon satisfies regardless of preference',ready+"petExists=true; refresh(); assert(not BuffTap.action)")
test('Dead demon permits preferred replacement',ready+"petExists=true; petDead=true; refresh(); assert(BuffTap.action.id==688)")
test('No preference produces a manual unbound reminder',ready+"BuffTap.db.helperDemon=0; refresh(); assert(BuffTap.action.manual and not BuffTap.action.secureType and not BuffTap.button.attrs.type1 and not next(bindings)); BuffTap.button.scripts.OnEnter()")
test('Unlearned preference never silently selects another demon',ready+"spells[688].known=false; refresh(); assert(BuffTap.action.manual and BuffTap.db.helperDemon==688)")
test('Demonic Sacrifice suppresses summon and schedules expiry',ready+"aura('player',18791,'Sacrifice',60,7200); refresh(); assert(not BuffTap.action); advance(61); auras={}; refresh(); assert(BuffTap.action.id==688)")
test('Unreadable sacrifice aura does not arm a summon',ready+"C_UnitAuras.GetAuraDataByIndex=function() error('unreadable') end; refresh(); assert(not BuffTap.action and not BuffTap.lastError)")
test('Summons require shards except Imp',ready+"BuffTap.db.helperDemon=697; bags[6265]=0; refresh(); assert(not BuffTap.action); bags[6265]=1; event('BAG_UPDATE_DELAYED'); advance(.3); assert(BuffTap.action.id==697)")
test('Readiness rejects movement and resumes on stop',ready+"speed=4; refresh(); assert(not BuffTap.action); speed=0; event('PLAYER_STOPPED_MOVING'); advance(.1); assert(BuffTap.action.id==688); speed=3; event('PLAYER_STARTED_MOVING'); assert(not BuffTap.action and not next(bindings))")
test('Mounted vehicle casting and dead states suppress recovery',ready+'''
mounted=true; refresh(); assert(not BuffTap.action); mounted=false; vehicle=true; refresh(); assert(not BuffTap.action)
vehicle=false; UnitCastingInfo=function() return 'Casting' end; refresh(); assert(not BuffTap.action)
UnitCastingInfo=function() return nil end; dead=true; refresh(); assert(not BuffTap.action)
''')
test('Dismount grace ends once without polling',ready+"mounted=true; refresh(); mounted=false; event('PLAYER_MOUNT_DISPLAY_CHANGED'); advance(1); assert(not BuffTap.action); advance(1.2); assert(BuffTap.action.id==688); local before=BuffTap.stats.refreshes; advance(100); assert(BuffTap.stats.refreshes==before)")
test('Hunter absent pet never guesses call versus revive',ready+"playerClass='HUNTER'; spell(883,'Call Pet'); spell(982,'Revive Pet'); C_StableInfo={GetStablePetInfo=function() return {petNumber=7} end}; refresh(); assert(BuffTap.action.manual and not BuffTap.button.attrs.type1 and not next(bindings))")
test('Hunter without assigned pet stays silent',ready+"playerClass='HUNTER'; spell(883,'Call Pet'); C_StableInfo={GetStablePetInfo=function() return nil end}; refresh(); assert(not BuffTap.action)")
hunter_feed=ready+'''
playerClass='HUNTER'; petExists=true; mood=2
BuffTap.db.helperPet=false
spell(6991,'Feed Pet')
C_PetInfo={GetPetHappiness=function() return mood end}
local registeredUnits={}
BuffTap.events.RegisterUnitEvent=function(frame,event,unit)
  frame:RegisterEvent(event)
  registeredUnits[event]=unit
end
'''
test('Hunter feeding is independently opt-in and never arms an action',hunter_feed+'''
refresh()
assert(not BuffTap.action and not BuffTap.events.registered.UNIT_HAPPINESS)
BuffTap:HelperOptions()
local check=BuffTap.helperWindow.petFeedCheck
assert(check:IsShown() and not check:GetChecked())
check:SetChecked(true)
check.scripts.OnClick(check)
advance(.3)
assert(BuffTap.db.helperPetFeed and not BuffTap.db.helperPet)
assert(BuffTap.events.registered.UNIT_HAPPINESS and BuffTap.events.registered.UNIT_PET)
assert(registeredUnits.UNIT_HAPPINESS=='pet' and registeredUnits.UNIT_PET=='player')
assert(BuffTap.action.key=='petFeed' and BuffTap.action.manual)
assert(not BuffTap.button.attrs.type1 and not BuffTap.button.attrs.item and not next(bindings))
mood=3; event('UNIT_HAPPINESS','pet'); advance(.3); assert(not BuffTap.action)
mood=1; event('UNIT_HAPPINESS','pet'); advance(.3); assert(BuffTap.action.key=='petFeed')
check:SetChecked(false); check.scripts.OnClick(check); advance(.3)
assert(not BuffTap.action and not BuffTap.events.registered.UNIT_HAPPINESS)
''')
test('Feeding effect and pet changes refresh the manual reminder',hunter_feed+'''
BuffTap.db.helperPetFeed=true
refresh(); assert(BuffTap.action.key=='petFeed')
aura('pet',1539,'Feed Pet Effect',20,20)
event('UNIT_AURA','pet'); advance(.3); assert(not BuffTap.action)
auras.pet={}; event('UNIT_AURA','pet'); advance(.3); assert(BuffTap.action.key=='petFeed')
petExists=false; event('UNIT_PET','player'); advance(.3); assert(not BuffTap.action)
petExists=true; petDead=true; refresh(); assert(not BuffTap.action)
petDead=false; combat=true; refresh(); assert(not BuffTap.action)
combat=false; mood=nil; refresh(); assert(not BuffTap.action)
''')
local_feed=hunter_feed+'''
BuffTap.db.helperPetFeed=true
local edible=true
local bagFood=117
local foodBag=0
local locked=false
local cursorID
bags[117]=1
C_PetInfo.CanPetEatItem=function(id) return edible and id==117 end
C_Item.GetItemNameByID=function(id) if id==117 then return 'Tough Jerky' end end
C_Container={
 GetContainerNumSlots=function(bag) return bag==foodBag and 1 or 0 end,
 GetContainerItemID=function(bag,slot) if bag==foodBag and slot==1 then return bagFood end end,
 GetContainerItemInfo=function(bag,slot)
   if bag==foodBag and slot==1 and bagFood then return {itemID=bagFood,stackCount=bags[117],isLocked=locked} end
 end,
}
SpellIsTargeting=function() return false end
GetCursorInfo=function() if cursorID then return 'item',cursorID end end
ClearCursor=function() cursorID=nil end
local function pinFood()
 BuffTap:HelperOptions()
 cursorID=117
 BuffTap.helperWindow.petFeedFood.scripts.OnReceiveDrag()
 assert(BuffTap.db.petFeedFood==117 and cursorID==nil)
 refresh()
 return BuffTap.petFeedButton
end
'''
test('Pinned Hunter food arms a click-only spell targeted to the exact bag slot',local_feed+'''
refresh()
assert(BuffTap.action.manual and not BuffTap.petFeedButton)
local button=pinFood()
assert(button:IsShown() and button.attrs.type1=='spell' and button.attrs.spell==6991)
assert(button.attrs['target-bag1']==0 and button.attrs['target-slot1']==1 and not button.attrs.item)
assert(not BuffTap.button.attrs.type1 and not next(bindings))
BuffTap.button.scripts.PreClick(nil,'LeftButton',true)
assert(not BuffTap.button.attrs.type1 and button.attrs.spell==6991)
button.scripts.PreClick(button,'LeftButton',false)
assert(button.attrs.spell==6991)
button.scripts.PostClick(button,'LeftButton',false)
assert(not button.attrs.type1 and not button.attrs['target-bag1'] and BuffTap.petFeedConfirmation.guid==petID)
''')
test('Feeding right-click leaves a pre-existing item cursor untouched',local_feed+'''
local button=pinFood()
local targeting=true
SpellIsTargeting=function() return targeting end
BuffTap.db.helperDismiss=true
local before=#prints
button.scripts.PreClick(button,'RightButton',false)
assert(button.attrs['target-slot1']==1 and button.attrs['target-bag1']==0)
assert(not button.attrs['target-slot'] and not button.attrs['target-bag'])
assert(not button.attrs['target-slot2'] and not button.attrs['target-bag2'] and not button.attrs.type2)
button.scripts.PostClick(button,'RightButton',false)
assert(targeting and not BuffTap.petFeedConfirmation and #prints==before)
''')
test('Refused feeding asks to clear its cursor and retries after Escape',local_feed+'''
local button=pinFood()
local targeting=false
SpellIsTargeting=function() return targeting end
local before=#prints
button.scripts.PreClick(button,'LeftButton',false)
assert(button.attrs.type1=='spell')
targeting=true -- Native Feed Pet opened a cursor, then refused the item.
button.scripts.PostClick(button,'LeftButton',false)
assert(not button.attrs.type1 and not BuffTap.petFeedConfirmation)
assert(targeting and #prints==before+1 and prints[#prints]:find('Press Escape',1,true))
advance(.3)
button.scripts.PreClick(button,'LeftButton',false)
button.scripts.PostClick(button,'LeftButton',false)
assert(not button.attrs.type1 and #prints==before+1 and targeting)
targeting=false
advance(.3)
button.scripts.PreClick(button,'LeftButton',false)
assert(button.attrs.type1=='spell' and BuffTap.petFeedConfirmation)
''')
test('Moved food, changed pet, bad diet, and invalid drag never feed an alternative',local_feed+'''
local button=pinFood()
bagFood=999; button.scripts.PreClick(button,'LeftButton',false)
assert(not button.attrs.type1 and not button.attrs['target-slot1'])
bagFood=117; refresh(); assert(button.attrs.type1=='spell')
petID='another pet'; button.scripts.PreClick(button,'LeftButton',false)
assert(not button.attrs.type1)
refresh(); assert(button.attrs.type1=='spell')
edible=false; button.scripts.PreClick(button,'LeftButton',false); assert(not button.attrs.type1)
cursorID=999; BuffTap.helperWindow.petFeedFood.scripts.OnReceiveDrag()
assert(BuffTap.db.petFeedFood==117 and cursorID==999)
BuffTap.helperWindow.petFeedFood.scripts.OnClick(nil,'RightButton')
refresh(); assert(BuffTap.db.petFeedFood==0 and BuffTap.action.manual and not button.attrs.type1)
''')
test('Pet food button combat safety clears spell and both slot attributes',local_feed+'''
local button=pinFood()
local block=assert(loadstring("return function(self,newstate) "..button.attrs['_onstate-safety'].." end"))()
button.secure=true
combat=true; block(button,'blocked'); button.secure=false
button.scripts.PreClick(button,'LeftButton',false)
assert(not button.attrs.type1 and not button.attrs['target-bag1'] and not button.attrs['target-slot1'] and not button:IsShown())
''')
test('Saved pet food loads metadata without inspecting bags first',local_feed+'''
BuffTap.db.petFeedFood=117
local cached=false
local requested
C_Item.GetItemNameByID=function() return cached and 'Tough Jerky' or nil end
C_Item.RequestLoadItemDataByID=function(id) if id==117 then requested=id end end
BuffTap:HelperOptions(); refresh()
assert(requested==117 and not BuffTap.petFeedButton)
assert(BuffTap.helperWindow.petFeedFood:GetText()~='117')
cached=true; event('ITEM_DATA_LOAD_RESULT',117,true); advance(.4)
assert(BuffTap.petFeedButton.attrs.spell==6991)
assert(BuffTap.helperWindow.petFeedFood:GetText():find('Tough Jerky',1,true))
''')
test('Pet food accepts click-to-place and can use an extra carried bag',local_feed+'''
NUM_TOTAL_EQUIPPED_BAG_SLOTS=5
foodBag=5
BuffTap:HelperOptions()
cursorID=117
BuffTap.helperWindow.petFeedFood.scripts.OnClick(nil,'LeftButton')
refresh()
local button=BuffTap.petFeedButton
assert(cursorID==nil and button.attrs['target-bag1']==5)
locked=true; button.scripts.PreClick(button,'LeftButton',false); assert(not button.attrs.type1)
locked=false; event('ITEM_LOCK_CHANGED',5,1); advance(.3); assert(button.attrs.spell==6991)
bags[117]=0; refresh()
assert(not button.attrs.type1 and BuffTap.action.feedClickReason=='Out of stock')
''')
test('The pet food button only takes clicks when its card is in place',local_feed+'''
local B=BuffTap; B.db.petFeedFood=117; refresh(); local b=B.petFeedButton; assert(b and b:IsShown() and b.attrs.type1=='spell')
b.EnableMouse=function(s,v) s.mouse=v end; b.mouse=true; B.button.EnableMouse=function(s,v) s.mouse=v end
B.db.cardMotion='full'; B:SetReminderStyle('cards'); local _,moves=B:CardsState(); assert(#moves>0 and b.mouse==false and B.button.mouse==false)
B.db.cardMotion='off'; B:SyncCards(); assert(#moves==0 and b.mouse==true)
B:SetReminderStyle('icons'); assert(b.mouse==true)
''')
auto_feed=local_feed+'''
local level=60
local foods={[0]={117,3771,4599,8952,8957,8953},[6]={8952}}
local names={[117]='Tough Jerky',[3771]='Wild Hog Shank',[4599]='Cured Ham Steak',[8952]='Roasted Quail'}
local effects={[117]=433,[3771]=1127,[4599]=1129,[8952]=1131,[8957]=1249500,[8953]=1131}
UnitLevel=function(unit) return unit=='pet' and level or 60 end
C_PetInfo.CanPetEatItem=function(id) return id~=8953 end
C_Item.GetItemNameByID=function(id) return names[id] end
C_Item.GetItemSpell=function(id) return 'Food',effects[id] end
C_Container.GetContainerNumSlots=function(bag) return #(foods[bag] or {}) end
C_Container.GetContainerItemID=function(bag,slot) return (foods[bag] or {})[slot] end
C_Container.GetContainerItemInfo=function(bag,slot)
 local id=C_Container.GetContainerItemID(bag,slot)
 if id then return {itemID=id,stackCount=1,isLocked=false} end
end
local function enableAuto()
 BuffTap:HelperOptions()
 local check=BuffTap.helperWindow.petFeedAutoCheck
 assert(check:IsShown() and not check:GetChecked())
 check:SetChecked(true)
 check.scripts.OnClick(check)
 refresh()
 return BuffTap.petFeedButton
end
'''
test('Auto pet food is opt-in and picks the cheapest food with full benefit for the pet',auto_feed+'''
refresh(); assert(not BuffTap.petFeedButton and not BuffTap.db.petFeedAuto)
local button=enableAuto()
assert(registeredUnits.UNIT_LEVEL=='pet')
assert(button.foodID==8952 and button.foodName=='Roasted Quail' and button.attrs['target-slot1']==4)
level=35; event('UNIT_LEVEL','pet'); advance(.3)
assert(button.foodID==3771)
level=41; event('UNIT_LEVEL','pet'); advance(.3)
assert(button.foodID==4599)
level=25; event('UNIT_LEVEL','pet'); advance(.3)
assert(button.foodID==3771)
level=24; event('UNIT_LEVEL','pet'); advance(.3)
assert(not button.attrs.type1 and BuffTap.action.feedClickReason=='No suitable pet food in your bags.')
''')
stacks=auto_feed+'''
local stock,lockedSlot={},nil
C_Container.GetContainerItemInfo=function(bag,slot)
 local id=C_Container.GetContainerItemID(bag,slot)
 if id then return {itemID=id,stackCount=stock[slot] or 1,isLocked=slot==lockedSlot} end
end
'''
test('Auto pet food stops offering a tier once the pet outgrows its full benefit',auto_feed+'''
foods[0]={117}; level=10
local button=enableAuto(); assert(button.foodID==117)
level=11; event('UNIT_LEVEL','pet'); advance(.3)
assert(not button.attrs.type1 and BuffTap.action.feedClickReason=='No suitable pet food in your bags.')
''')
test('Auto and pinned pet food finish the smallest stack first',stacks+'''
foods[0]={8952,8952,8952}; stock={20,3,9}
local button=enableAuto(); assert(button.attrs['target-slot1']==2)
foods[0]={117,117}; stock={12,4}; bags[117]=16
BuffTap.db.petFeedFood=117; refresh()
assert(button.foodID==117 and not button.autoFood and button.attrs['target-slot1']==2)
''')
test('Auto pet food does not remember a scan with a locked slot or unready diet',stacks+'''
foods[0]={8952}; lockedSlot=1
enableAuto()
assert(not BuffTap.petFeedButton and BuffTap.action.feedClickReason=='Stock or item data unavailable')
lockedSlot=nil; refresh()
local button=BuffTap.petFeedButton; assert(button.foodID==8952)
local eats=C_PetInfo.CanPetEatItem
C_PetInfo.CanPetEatItem=function() return nil end
event('BAG_UPDATE_DELAYED'); advance(.4); assert(not button.attrs.type1)
C_PetInfo.CanPetEatItem=eats; refresh(); assert(button.foodID==8952 and button.attrs.type1=='spell')
''')
test('Auto pet food knows the newer Forever plain foods',auto_feed+'''
foods[0]={260627}; names[260627]='Savory Steak'; effects[260627]=1131
assert(enableAuto().foodID==260627)
''')
lone=ready+'''
playerClass='HUNTER'; spell(883,'Call Pet'); spell(982,'Revive Pet')
C_StableInfo={GetStablePetInfo=function() return {petNumber=7} end}
local wolf=false
IsPlayerSpell=function(id) return id==415370 and wolf end
'''
test('Lone Wolf keeps the missing pet reminder quiet and follows talent changes',lone+'''
refresh(); assert(BuffTap.action and BuffTap.action.key=='pet')
wolf=true; event('PLAYER_TALENT_UPDATE'); advance(1); assert(not BuffTap.action)
wolf=false; event('PLAYER_TALENT_UPDATE'); advance(1); assert(BuffTap.action.key=='pet')
spell(415370,'Lone Wolf'); refresh(); assert(not BuffTap.action)
''')
test('Lone Wolf still offers to revive a visible dead pet',lone+"wolf=true; petExists=true; petDead=true; refresh(); assert(BuffTap.action.id==982)")
test('The same-named helper aura is not treated as the Lone Wolf talent',lone+"IsPlayerSpell=function(id) return id==1310684 end; refresh(); assert(BuffTap.action.key=='pet')")
test('Auto pet food skips bank, buff food, wrong diet, and merchant IDs whose use spell changed',auto_feed+'''
local button=enableAuto()
foods[0]={8957,8953,8952}; effects[8952]=1249510
event('BAG_UPDATE_DELAYED'); advance(.4)
assert(not button.attrs.type1 and BuffTap.action.feedClickReason=='No suitable pet food in your bags.')
effects[8952]=1131; foods[0]={8957,8953}
event('BAG_UPDATE_DELAYED'); advance(.4)
assert(not button.attrs.type1)
''')
test('Auto pet food never replaces a pin and rejects a stale slot or buff spell at click',auto_feed+'''
local button=enableAuto()
foods[0][4]=8957
button.scripts.PreClick(button,'LeftButton',false)
assert(not button.attrs.type1 and not BuffTap.petFeedConfirmation)
foods[0][4]=8952; event('BAG_UPDATE_DELAYED'); advance(.4); assert(button.foodID==8952)
effects[8952]=1249510
button.scripts.PreClick(button,'LeftButton',false)
assert(not button.attrs.type1 and not BuffTap.petFeedConfirmation)
effects[8952]=1131
pinFood()
assert(button.foodID==117 and not button.autoFood)
bags[117]=0; refresh()
assert(not button.attrs.type1 and BuffTap.action.feedClickReason=='Out of stock')
BuffTap.helperWindow.petFeedFood.scripts.OnClick(nil,'RightButton')
refresh(); assert(button.foodID==8952 and button.autoFood)
''')
test('Auto pet food reconsiders a cached empty selection when metadata arrives',auto_feed+'''
local requested
effects[8952]=nil
C_Item.RequestLoadItemDataByID=function(id) requested=id end
enableAuto()
assert(requested==8952 and not BuffTap.petFeedButton)
effects[8952]=1131; event('ITEM_DATA_LOAD_RESULT',8952,true); advance(.4)
assert(BuffTap.petFeedButton.foodID==8952)
''')
test('Feeding confirmation accounts for delayed aura, interruption and failed casts',local_feed+'''
local button=pinFood()
button.scripts.PreClick(button,'LeftButton',false)
event('UNIT_SPELLCAST_SUCCEEDED','player','feed-one',6991)
button.scripts.PostClick(button,'LeftButton',false)
advance(4); assert(not BuffTap.action and BuffTap.petFeedConfirmation.succeeded)
aura('pet',1539,'Feed Pet Effect',20,20)
event('UNIT_AURA','pet'); advance(.4); assert(not BuffTap.action and not BuffTap.petFeedConfirmation)
auras.pet={}; event('UNIT_AURA','pet'); advance(.4); assert(button.attrs.spell==6991)
button.scripts.PreClick(button,'LeftButton',false)
button.scripts.PostClick(button,'LeftButton',false)
event('UNIT_SPELLCAST_FAILED','player','feed-two',6991)
advance(.4); assert(button.attrs.spell==6991 and not BuffTap.petFeedConfirmation)
button.scripts.PreClick(button,'LeftButton',false)
button.scripts.PostClick(button,'LeftButton',false)
event('UNIT_SPELLCAST_SUCCEEDED','player','feed-three',6991)
advance(19); assert(not BuffTap.action)
advance(1.5); assert(button.attrs.spell==6991)
''')
test('Feeding click rechecks hunger, aura, pet combat, range and spell usability',local_feed+'''
local button=pinFood()
mood=3; button.scripts.PreClick(button,'LeftButton',false); assert(not button.attrs.type1)
mood=2; refresh(); assert(button.attrs.spell==6991)
aura('pet',1539,'Feed Pet Effect',20,20)
button.scripts.PreClick(button,'LeftButton',false); assert(not button.attrs.type1)
auras.pet={}; event('UNIT_AURA','pet'); advance(.4); assert(button.attrs.spell==6991)
local petInCombat=true
UnitAffectingCombat=function(unit) return unit=='pet' and petInCombat end
button.scripts.PreClick(button,'LeftButton',false); assert(not button.attrs.type1)
petInCombat=false; event('UNIT_FLAGS','pet'); advance(.4); assert(button.attrs.spell==6991)
C_Spell.IsSpellInRange=function() return false end
button.scripts.PreClick(button,'LeftButton',false); assert(not button.attrs.type1)
C_Spell.IsSpellInRange=function() return nil end
refresh(); assert(button.attrs.spell==6991)
C_Spell.IsSpellUsable=function() return false end
button.scripts.PreClick(button,'LeftButton',false); assert(not button.attrs.type1)
''')
test('Movement keeps the existing pet feeding reminder without replaying its alert',local_feed+'''
local button=pinFood()
local alerts=0
BuffTap.ActionAlertEnabled=function() return true end
BuffTap.BuffAlertAllowed=function() return true end
BuffTap.ReminderSoundAllowed=function() return true end
BuffTap.PlayAlert=function() alerts=alerts+1; return true end
for i=1,4 do
 advance(6)
 event(i%2==0 and 'PLAYER_STARTED_MOVING' or 'PLAYER_STOPPED_MOVING')
 assert(BuffTap.action and button.attrs.spell==6991)
 advance(.4)
end
assert(alerts==0 and button.attrs.spell==6991)
''')
test('Unrelated events keep the pet feeding reminder without replaying its alert',local_feed+'''
local button=pinFood()
local alerts=0
BuffTap.ActionAlertEnabled=function() return true end
BuffTap.BuffAlertAllowed=function() return true end
BuffTap.ReminderSoundAllowed=function() return true end
BuffTap.PlayAlert=function() alerts=alerts+1; return true end
for _,e in ipairs({{'UNIT_HAPPINESS','pet'},{'UNIT_SPELLCAST_SUCCEEDED','player','cast-1',13165},{'UNIT_SPELLCAST_FAILED','player','cast-2',13165}}) do
 advance(6); event(unpack(e)); assert(BuffTap.action and button.attrs.spell==6991,e[1]); advance(.4)
end
assert(alerts==0 and button.attrs.spell==6991)
petID='another pet'; event('UNIT_PET','player'); assert(not button.attrs.type1)
''')
test('Every pet feeding click guard blocks the secure spell on its own',local_feed+'''
local button=pinFood()
local function blocked(name,on,off)
 refresh(); assert(button.attrs.type1=='spell',name..' setup')
 on(); button.scripts.PreClick(button,'LeftButton',false)
 assert(not button.attrs.type1 and not button.attrs['target-bag1'] and not BuffTap.petFeedConfirmation,name)
 off()
end
blocked('cursor',function() cursorID=4540 end,function() cursorID=nil end)
blocked('targeting',function() SpellIsTargeting=function() return true end end,function() SpellIsTargeting=function() return false end end)
blocked('modifier',function() IsModifierKeyDown=function() return true end end,function() IsModifierKeyDown=function() return false end end)
blocked('feed state',function() button.attrs['state-safety']='blocked' end,function() button.attrs['state-safety']='ready' end)
blocked('main state',function() BuffTap.button.attrs['state-safety']='blocked' end,function() BuffTap.button.attrs['state-safety']='ready' end)
blocked('edit mode',function() BuffTap.editModeActive=true end,function() BuffTap.editModeActive=nil end)
local pause,dismiss=BuffTap.ActionPauseReason,BuffTap.HelperSuppressed
blocked('paused',function() BuffTap.ActionPauseReason=function() return 'mounted' end end,function() BuffTap.ActionPauseReason=pause end)
blocked('dismissed',function() BuffTap.HelperSuppressed=function() return true end end,function() BuffTap.HelperSuppressed=dismiss end)
blocked('happy',function() mood=3 end,function() mood=1 end)
refresh(); assert(button.attrs.type1=='spell'); BuffTap.db.showReminder=false; refresh(); assert(not button.attrs.type1)
''')
test('Auto pet food rechecks its own switch at click time',auto_feed+'''
local button=enableAuto(); assert(button.foodID==8952)
BuffTap.db.petFeedAuto=false; button.scripts.PreClick(button,'LeftButton',false)
assert(not button.attrs.type1 and not BuffTap.petFeedConfirmation)
''')
test('Auto pet food waits for cheaper food to load, but not forever',auto_feed+'''
local cached={[8952]=true}
C_Item.IsItemDataCachedByID=function(id) return cached[id]==true end
C_Item.RequestLoadItemDataByID=function() end
level=30; foods[0]={3770,3771}; foods[6]=nil
names[3770]='Mutton Chop'; cached[3771]=true
local button=enableAuto()
assert(not (button and button.attrs.type1) and BuffTap.action.feedClickReason=='Stock or item data unavailable')
effects[3770]=435; cached[3770]=true; event('ITEM_DATA_LOAD_RESULT',3770,true); advance(.4)
assert(BuffTap.petFeedButton.foodID==3770)
effects[3770]=nil; cached[3770]=nil; BuffTap.itemRequestState[3770]={attempts=3,nextAt=0}
event('BAG_UPDATE_DELAYED'); advance(.4); assert(BuffTap.petFeedButton.foodID==3771)
''')
test('An unreadable bag slot cannot cache an empty Auto food scan',auto_feed+'''
local read=C_Container.GetContainerItemID
local broken=true
C_Container.GetContainerItemID=function(bag,slot)
 if broken and bag==0 and slot==4 then error('unreadable item ID') end
 return read(bag,slot)
end
enableAuto()
assert(not BuffTap.petFeedAutoChoice and BuffTap.action.feedClickReason=='Stock or item data unavailable')
broken=false
refresh()
assert(BuffTap.petFeedButton.foodID==8952)
''')
test('Invalid saved pet food is cleared on settings load',hunter_feed+'''
for _,id in ipairs({-10,117.75,2000001,'117'}) do
 BuffTap.db.petFeedFood=id
 BuffTap:InitDB()
 assert(BuffTap.db.petFeedFood==0)
end
''')
test('Hunter visible dead pet offers revive and cancels stale identity',ready+"playerClass='HUNTER'; spell(982,'Revive Pet'); petExists=true; petDead=true; refresh(); assert(BuffTap.action.id==982); petID='Different'; BuffTap.button.scripts.PreClick(nil,'LeftButton',true); assert(not BuffTap.action)")
test('Pet arriving before click cancels stale summon',ready+"refresh(); petExists=true; BuffTap.button.scripts.PreClick(nil,'LeftButton',true); assert(not BuffTap.action and not next(bindings))")
test('Foreign pet events do not schedule work',ready+"refresh(); local before=BuffTap.stats.refreshes; event('UNIT_PET','party1'); event('UNIT_FLAGS','target'); advance(1); assert(BuffTap.stats.refreshes==before)")
test('Disabling helper unregisters added events and cancels wake',ready+"refresh(); BuffTap:AfterReadinessClick(BuffTap.action,true); BuffTap.db.helperPet=false; refresh(); assert(not BuffTap.action and not BuffTap.events.registered.UNIT_PET and not BuffTap.readinessPending); advance(20); assert(not BuffTap.action)")
test('Spell failure releases pending without suppressing reminder',ready+"refresh(); BuffTap:AfterReadinessClick(BuffTap.action,true); event('UNIT_SPELLCAST_FAILED','player','cast',688); advance(.2); assert(not BuffTap.readinessPending and BuffTap.action.id==688)")
test('Success holds briefly and observed pet satisfies after settling',ready+"refresh(); BuffTap:AfterReadinessClick(BuffTap.action,true); event('UNIT_SPELLCAST_START','player','cast',688); event('UNIT_SPELLCAST_SUCCEEDED','player','cast',688); petExists=true; event('UNIT_PET','player'); advance(3); assert(not BuffTap.readinessPending and not BuffTap.action)")
test('Mismatched cast cannot release pending attempt',ready+"refresh(); BuffTap:AfterReadinessClick(BuffTap.action,true); event('UNIT_SPELLCAST_START','player','ours',688); event('UNIT_SPELLCAST_FAILED','player','other',688); assert(BuffTap.readinessPending); event('UNIT_SPELLCAST_INTERRUPTED','player','ours',688); assert(not BuffTap.readinessPending)")
test('Combat secure suspension remains authoritative',ready+"refresh(); combat=true; safety('blocked'); event('PLAYER_REGEN_DISABLED'); assert(not BuffTap.button.attrs.type1 and not next(bindings)); BuffTap:Refresh(); combat=false; safety('ready'); event('PLAYER_REGEN_ENABLED'); advance(.3); assert(BuffTap.action.id==688)")
test('Healthstone prepares creation never item consumption',stone+"refresh(); assert(BuffTap.action.id==6201 and BuffTap.action.key=='healthstone'); assert(BuffTap.button.attrs.type1=='spell' and not BuffTap.button.attrs.item)")
test('Any carried rank or improved stone satisfies',stone+"for _,id in ipairs({5512,19004,19005,5511,19006,19007,5509,19008,19009,5510,19010,19011,9421,19012,19013}) do bags[id]=1; BuffTap.readinessInventory=nil; refresh(); assert(not BuffTap.action,id); bags[id]=0 end")
test('Healthstone cooldown and unloaded item names do not imply absence',stone+"bags[19013]=1; C_Item.GetItemCooldown=function() error('must not check use cooldown') end; C_Item.GetItemInfo=function() return nil end; refresh(); assert(not BuffTap.action)")
test('Highest learned creation rank is selected',stone+"spell(11730,'Create Healthstone'); stock(9421,11732); bags[9421]=0; refresh(); assert(BuffTap.action.id==11730)")
test('Creation needs shard and a general bag slot',stone+"bags[6265]=0; refresh(); assert(not BuffTap.action); bags[6265]=1; freeSlots=0; BuffTap.readinessInventory=nil; refresh(); assert(not BuffTap.action); freeSlots=4; bagFamily=4; BuffTap.readinessInventory=nil; refresh(); assert(not BuffTap.action)")
test('Unreadable bag or count data fails closed',stone+"C_Item.GetItemCount=function() return nil end; refresh(); assert(not BuffTap.action)")
test('Unresolved occupied slot blocks creation',stone+"bagContents[1]=999; C_Container.GetContainerItemInfo=function() return nil end; refresh(); assert(not BuffTap.action)")
test('Container stone overrides stale zero counts',stone+"bagContents[1]=19013; refresh(); assert(not BuffTap.action)")
test('Empty or unavailable backpack data blocks creation',stone+"C_Container.GetContainerNumSlots=function() return 0 end; refresh(); assert(not BuffTap.action)")
test('Output metadata mismatch prevents unverified creation',stone+"items[5512].spell=999; refresh(); assert(not BuffTap.action)")
test('Loaded Healthstone output metadata resumes on matching event',stone+"items[5512].loaded=false; refresh(); assert(not BuffTap.action); items[5512].loaded=true; event('ITEM_DATA_LOAD_RESULT',5512,true); advance(.3); assert(BuffTap.action and BuffTap.action.id==6201)")
test('Carried stone arriving just before click cancels creation',stone+"refresh(); bags[5512]=1; BuffTap.button.scripts.PreClick(nil,'LeftButton',true); assert(not BuffTap.action and not BuffTap.button.attrs.type1)")
test('Full bags just before click cancel creation',stone+"refresh(); freeSlots=0; BuffTap.button.scripts.PreClick(nil,'LeftButton',true); assert(not BuffTap.action)")
test('Inventory is cached across ordinary aura refreshes',stone+"refresh(); local n=BuffTap.stats.readinessBagScans; for i=1,100 do refresh() end; assert(BuffTap.stats.readinessBagScans==n); event('BAG_UPDATE_DELAYED'); advance(.3); assert(BuffTap.stats.readinessBagScans==n+1)")
test('Healthstone works independently of global consumables toggle',stone+"assert(not BuffTap.db.consumablesEnabled); refresh(); bags[5512]=1; event('BAG_UPDATE_DELAYED'); advance(.3); assert(not BuffTap.action)")
test('Ready Healthstone is not blocked by missing demon preference',stone+"BuffTap.db.helperPet=true; BuffTap.db.helperDemon=0; refresh(); assert(BuffTap.action.key=='healthstone')")
test('Broken pet provider does not block Healthstone',stone+"BuffTap.db.helperPet=true; BuffTap.PetReadinessCandidate=function() error('fault') end; refresh(); assert(BuffTap.action.key=='healthstone' and not BuffTap.lastError)")
test('Ordinary buffs remain ahead of readiness',ready+"spell(687,'Demon Skin'); BuffTap.db.buffs['demon-skin']=true; refresh(); assert(BuffTap.action.id==687 and BuffTap.action.source~='readiness')")
test('Eating suppression also protects readiness',stone+"BuffTap.db.consumablesEnabled=true; BuffTap.db.consumableFamilies.food=true; aura('player',1248401,'Eating',15,30); refresh(); assert(not BuffTap.action)")
test('Helpers integrate explicit demon choice and retain settings',ready+"BuffTap:OpenClassHelpers(); local f=BuffTap.helperWindow; assert(f.readiness:GetParent()==BuffTap.options.helpersPane and f.readiness:IsShown()); assert(#f.demonMenu.rows==5); f.demonMenu.rows[2].scripts.OnClick(f.demonMenu.rows[2]); assert(BuffTap.db.helperDemon==697 and BuffTap.options.activeTab==1); assert(not f.demonMenu:IsShown())")
test('Hunter options hide Healthstones and demon choice',ready+"playerClass='HUNTER'; BuffTap:HelperOptions(); local f=BuffTap.helperWindow; assert(f.readiness:IsShown() and not f.stoneCheck:IsShown() and not f.demonChoice:IsShown())")
test('Other classes have no readiness options or scans',ready+"playerClass='DRUID'; BuffTap:HelperOptions(); assert(not BuffTap.helperWindow.readiness:IsShown()); local n=countCalls; refresh(); assert(countCalls==n and not BuffTap.events.registered.UNIT_PET)")
test('Generated client ranks fix missing seals and armor ownership',"""
local defs={}; for _,b in ipairs(BuffTap.Buffs) do defs[b.key]=b end
local function contains(t,id) for _,v in ipairs(t) do if v==id then return true end end end
assert(contains(defs['seal-righteousness'].ranks,20288))
assert(contains(defs['demon-armor'].ranks,706) and not contains(defs['demon-skin'].ranks,706))
assert(BuffTap.RankLevel[706]==20 and BuffTap.RankLevel[11735]==60)
assert(contains(defs.trueshot.ranks,1299346) and contains(defs['seal-fury'].ranks,20423))
assert(not contains(defs['lightning-shield'].ranks,26363))
""")
print('READINESS AND CATALOG REGRESSIONS COMPLETE')

test('Invalid demon preference is sanitized without altering profiles',ready+"BuffTap.db.helperDemon='688'; BuffTap.db.buffSeconds.motw=90; BuffTap.db.priorities.thorns=7; BuffTap.db.consumableChoices.food=6888; BuffTap:InitDB(); assert(BuffTap.db.helperDemon==0 and BuffTap.db.buffSeconds.motw==90 and BuffTap.db.priorities.thorns==7 and BuffTap.db.consumableChoices.food==6888)")
test('Dismiss and restore applies to readiness',ready+"refresh(); BuffTap:DismissHelper(BuffTap.action); advance(.2); assert(not BuffTap.action); BuffTap:RestoreHelpers(); advance(.2); assert(BuffTap.action.id==688)")
test('Unknown movement or vehicle APIs do not arm recovery',ready+"GetUnitSpeed=nil; refresh(); assert(not BuffTap.action); GetUnitSpeed=function() return 0 end; UnitInVehicle=nil; refresh(); assert(not BuffTap.action)")
test('Recovery still respects cooldown and power',ready+"spells[688].usable=false; refresh(); assert(not BuffTap.action); spells[688].usable=true; C_Spell.GetSpellCooldown=function() return {startTime=now,duration=2,isEnabled=true} end; refresh(); assert(not BuffTap.action)")
# 1.34.4: the paired release (secure action fires on key down only) is skipped by PreClick/PostClick.
# The guarantee is unchanged: the release enqueues nothing, and a second press finds no secure spell to cast.
test('Mouse release cannot enqueue a second readiness cast',ready+"refresh(); local a=BuffTap.action; BuffTap.button.scripts.PreClick(nil,'LeftButton',true); BuffTap.button.scripts.PostClick(nil,'LeftButton',true); local pending=BuffTap.readinessPending; assert(pending); BuffTap.button.scripts.PreClick(nil,'LeftButton',false); BuffTap.button.scripts.PostClick(nil,'LeftButton',false); assert(BuffTap.readinessPending==pending,'release changed pending'); BuffTap.button.scripts.PreClick(nil,'LeftButton',true); assert(BuffTap.readinessPending==pending and not BuffTap.action and BuffTap.button:GetAttribute('type1')==nil,'second press could cast'); refresh(); assert(not BuffTap.action,'action back while pending')")
test('Right click does not claim a readiness cast',ready+"refresh(); BuffTap.button.scripts.PostClick(nil,'RightButton',false); assert(not BuffTap.readinessPending)")
test('Failed creation never falls back to consuming the stone',stone+"refresh(); BuffTap:AfterReadinessClick(BuffTap.action,true); event('UNIT_SPELLCAST_FAILED','player','cast',6201); advance(.3); assert(BuffTap.action.id==6201 and BuffTap.button.attrs.type1=='spell' and not BuffTap.button.attrs.item)")
test('F07 castable readiness outranks optional food',ready+"stock(6888,1248377); consumables('food'); refresh(); assert(BuffTap.action.source=='readiness' and BuffTap.action.id==688,tostring(BuffTap.action and BuffTap.action.source))")
test('F07 manual-only notice cannot block castable food',ready+"playerClass='HUNTER'; spell(883,'Call Pet'); spell(982,'Revive Pet'); C_StableInfo={GetStablePetInfo=function() return {petNumber=7} end}; stock(6888,1248377); consumables('food'); refresh(); assert(BuffTap.action.itemID==6888)")
test('F07 manual notice still shows when nothing castable remains',ready+"playerClass='HUNTER'; spell(883,'Call Pet'); spell(982,'Revive Pet'); C_StableInfo={GetStablePetInfo=function() return {petNumber=7} end}; refresh(); assert(BuffTap.action.manual)")
stub="local B=BuffTap; local function man(k) return {key=k,source=k,manual=true,name=k,reason=k,id=0,texture=134400} end; local function cast(k) return {key=k,source=k,name=k,reason=k,id=1,texture=134400} end; B.HelperSuppressed=function() return false end; "
test('1.24.7 manual pet notice outranks a manual weapon notice',ready+stub+"B.SelectReadiness=function() return man('pet') end; B.SelectWeaponReminder=function() return man('weapon') end; local a=B:Select(); assert(a and a.source=='pet',tostring(a and a.source))")
test('1.24.7 manual weapon notice shows when the pet notice is gone',ready+stub+"B.SelectReadiness=function() return nil end; B.SelectWeaponReminder=function() return man('weapon') end; local a=B:Select(); assert(a and a.source=='weapon')")
test('1.24.7 castable weapon action beats a manual pet notice',ready+stub+"B.SelectReadiness=function() return man('pet') end; B.SelectWeaponReminder=function() return cast('weapon') end; local a=B:Select(); assert(a and a.source=='weapon' and not a.manual)")
test('1.24.7 castable readiness beats a manual weapon notice',ready+stub+"B.SelectReadiness=function() return cast('ready') end; B.SelectWeaponReminder=function() return man('weapon') end; local a=B:Select(); assert(a and a.source=='ready' and not a.manual)")

test('Mage conjures the highest learned missing mana gem and rechecks bags at click', stone+"""
local B=BuffTap
B.db.helperHealthstone=false
playerClass='MAGE'; B.readinessClassToken=nil
spells={}; book={}; B.bookDirty=true
spell(759,'Conjure Mana Agate'); spell(10054,'Conjure Mana Ruby')
B.db.helperManaGem=true
B:SyncReadiness(); refresh()
assert(B:ClassHelpersLabel()=='Class helpers')
assert(B.action and B.action.key=='manaGem' and B.action.id==10054 and B.button.attrs.type1=='spell')
bags[8008]=1
B.button.scripts.PreClick(B.button,'LeftButton',true)
assert(not B.action and not B.button.attrs.type1)
B:Options(); B:OpenClassHelpers()
assert(B.helperWindow.manaGemCheck:IsShown() and not B.helperWindow.petCheck:IsShown())
""")
test('Righteous Fury dungeon tank gate preserves opt-out and rechecks a stale click', """local B=BuffTap
playerClass='PALADIN'; spells={}; book={}
spell(25780,'Righteous Fury',10)
B.db.buffs['righteous-fury']=true
local kind,role='none','NONE'
IsInInstance=function() return kind~='none',kind end
UnitGroupRolesAssigned=function() return role end
refresh(); assert(B.action and B.action.key=='righteous-fury')
B.db.righteousFuryDungeonTank=true
refresh(); assert(not B.action)
kind='party'; refresh(); assert(not B.action)
role='TANK'; refresh(); assert(B.action and B.action.key=='righteous-fury')
role='DAMAGER'
B.button.scripts.PreClick(B.button,'LeftButton',true)
assert(B.button.attrs.type1~='spell')
role='TANK'; kind='raid'; refresh(); assert(not B.action)
""")
