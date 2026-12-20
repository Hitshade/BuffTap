from test_bufftap import test

BASE="""local B=BuffTap
stock(13937,18264); stock(10030,12022); stock(275730,1297774)
bags[13937]=0; bags[10030]=0
consumables('utility'); UnitInVehicle=function() return false end
local worn={[16]=13937,[1]=10030}; GetInventoryItemID=function(_,slot) return worn[slot] end
GetInventoryItemCooldown=function(_,slot) return 0,0,1 end
local function enable(id) B.db.consumableFamilies['utility:'..id]=true end
local function active(id) aura('player',id,'Localized equipment effect',800,900); B:InvalidateAura('player') end
"""

test('Equipment Utility entries are independently off by default',BASE+"""
refresh(); assert(not (B.action and B.EquipmentBuffItems[B.action.itemID]))
assert(not B:ElixirTicked(B:ElixirFamilyFor(13937)) and not B:ElixirTicked(B:ElixirFamilyFor(10030)))
enable(13937); enable(10030); enable(275730)
for _,id in ipairs({13937,10030,275730}) do assert(B:ElixirTicked(B:ElixirFamilyFor(id))) end
""")
test('Censer and both equipment buffs progress independently through the regular binding',BASE+"""
enable(13937); enable(10030); enable(275730); refresh()
assert(B.action.itemID==13937); B.button.scripts.PreClick(nil,'LeftButton',true)
assert(B.button.attrs.item=='16' and B.button.attrs.type1=='item')
active(18264); refresh(); assert(B.action.itemID==10030)
active(12022); refresh(); assert(B.action.itemID==275730)
active(1297774); refresh(); assert(not B.action)
""")
for item,use,slot in ((13937,18264,16),(10030,12022,1)):
 test(f'Equipment {item} cannot be used from bags',BASE+f"""
enable({item}); worn[{slot}]=nil; refresh(); assert(not B.action)
assert(B:ConsumableChecklistExplanation(B:ConsumableFamily('utility')):find('not equipped',1,true))
""")
 test(f'Equipment {item} validates a swap at PreClick without a bag event',BASE+f"""
enable({item}); refresh(); assert(B.action.itemID=={item})
worn[{slot}]=99999; B.button.scripts.PreClick(nil,'LeftButton',true)
assert(not B.button.attrs.type1 and not B.action)
""")
 test(f'Equipment {item} uses occupied slot even if bag count excludes equipped items',BASE+f"""
enable({item}); bags[{item}]=0; B:InvalidateConsumables(); refresh()
assert(B.action and B.action.itemID=={item})
""")
 test(f'Equipment {item} slot cooldown schedules a wake and never blocks Censer',BASE+f"""
enable({item}); enable(275730)
GetInventoryItemCooldown=function() return now,60,1 end
refresh(); assert(B.action.itemID==275730)
active(1297774); refresh(); assert(not B.action)
GetInventoryItemCooldown=function() return 0,0,1 end
advance(61); assert(B.action and B.action.itemID=={item})
""")
 test(f'Equipment {item} missing cooldown API fails closed',BASE+f"""
enable({item}); GetInventoryItemCooldown=nil; refresh(); assert(not B.action)
""")
 test(f'Equipment {item} event discovers equip without needing bags to change',BASE+f"""
enable({item}); worn[{slot}]=nil; bags[{item}]=0; B:InvalidateConsumables(); refresh(); assert(not B.action)
worn[{slot}]={item}; B.events.scripts.OnEvent(nil,'PLAYER_EQUIPMENT_CHANGED',{slot}); advance(.3)
assert(B.action and B.action.itemID=={item})
""")
test('Equipment manual icons coexist with Censer and validate gear swaps',BASE+"""
enable(13937); enable(10030); enable(275730); B.db.consumableModes.utility='manual'; refresh()
local count=0; local staff
for _,button in ipairs(B.manualConsumableButtons or {}) do
 if button.action then count=count+1; if button.action.itemID==13937 then staff=button end end
end
assert(count==3 and staff,'armed='..count..' staff='..tostring(staff)..' error='..tostring(B.lastError))
worn[16]=99999; staff.scripts.PreClick(staff,'LeftButton',false); assert(not staff.attrs.type1)
""")
test('Unequipped equipment is absent from manual strip but Censer remains',BASE+"""
enable(13937); enable(275730); worn[16]=nil; B.db.consumableModes.utility='manual'; refresh()
assert(#B.manualConsumableEntries==1 and B.manualConsumableEntries[1].item.id==275730)
""")
test('Nonconsumed equipment use confirms via use event and observed aura',BASE+"""
enable(13937); refresh(); B.button.scripts.PreClick(nil,'LeftButton',true)
active(18264); B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','staff-use',18264); advance(.3)
assert(not B.action and not (B.effectPauses and B.effectPauses[13937]))
assert(bags[13937]==0)
""")
test('Unreadable equipment identity and disabled slot cooldown cannot arm',BASE+"""
enable(13937); GetInventoryItemID=function() error('unreadable') end
refresh(); assert(not B.action)
GetInventoryItemID=function(_,slot) return worn[slot] end
GetInventoryItemCooldown=function() return 0,0,0 end
refresh(); assert(not B.action)
""")
test('Changed use metadata rejects equipment without suppressing Censer',BASE+"""
enable(13937); enable(275730); items[13937].spell=99999; B:InvalidateConsumables(13937)
refresh(); assert(B.action.itemID==275730 and B.itemQuarantine[13937])
""")
test('A failed equipment effect pauses only its own checklist entry',BASE+"""
enable(13937); refresh(); B.button.scripts.PreClick(nil,'LeftButton',true)
B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','staff-use',18264)
advance(12); refresh(); assert(B.effectPauses and B.effectPauses[13937])
enable(275730); refresh(); assert(B.action and B.action.itemID==275730)
""")
test('A spare hat never changes the slot payload on main or manual buttons',BASE+"""
bags[10030]=1; enable(10030); refresh()
assert(B.action.itemID==10030 and B.button.attrs.item=='1')
B.button.scripts.PreClick(nil,'LeftButton',true); assert(B.button.attrs.item=='1')
advance(3.1)
B.db.consumableModes.utility='manual'; refresh()
local hat
for _,b in ipairs(B.manualConsumableButtons or {}) do if b.action and b.action.itemID==10030 then hat=b end end
assert(hat and hat.attrs.item=='1' and hat.count.text=='')
hat.scripts.PreClick(hat,'LeftButton',false); assert(hat.attrs.item=='1')
""")
test('Equip cooldown expires into a slot action without an extra bag event',BASE+"""
enable(13937); local at=now
GetInventoryItemCooldown=function() return at,30,1 end
refresh(); assert(not B.action); advance(31)
assert(B.action and B.button.attrs.item=='16')
""")
test('Forged by-ID payload is rejected even when gear remains equipped',BASE+"""
enable(13937); refresh(); B.action.itemToken='item:13937'
B.button.scripts.PreClick(nil,'LeftButton',true); assert(not B.action and not B.button.attrs.type1)
""")
test('Main input rejects a changed secure slot payload',BASE+"""
enable(10030); refresh(); B.button.attrs.item='item:10030'
B.button.scripts.PreClick(nil,'LeftButton',true); assert(not B.action and not B.button.attrs.type1)
""")
test('Equipment stock wording and manual tooltip never claim bag stock',BASE+"""
enable(10030); B.db.consumableModes.utility='manual'; refresh()
local b=B.manualConsumableButtons[1]; assert(b.action and b.count.text=='')
local lines={}; GameTooltip.AddLine=function(_,s) lines[#lines+1]=s end
b.scripts.OnEnter(b); local text=table.concat(lines,' ')
assert(text:find('Equipped',1,true) and not text:find('in bags',1,true))
worn[1]=nil; assert(B:ConsumableStockLabel(B.EquipmentBuffItems[10030],1)=='not equipped')
""")
test('Utility row separates gear availability from Censer bag stock',BASE+"""
enable(13937); enable(10030); enable(275730); B:Options()
local row
for _,r in ipairs(B.options.consumableRows) do if r.family.key=='utility' then row=r end end
assert(row and row.choice.text:find('5 in bags',1,true) and row.choice.text:find('Equipped: 2',1,true),tostring(row and row.choice.text))
B:ChooseConsumable(row.family,row.prev)
local equipment
for _,r in ipairs(B.itemPicker.rows) do
  local header=r.categoryHeader
  if header:IsShown() and header.categoryKey=='equipment' then equipment=header; break end
end
assert(equipment,'Equipment category is available')
equipment:GetScript('OnClick')(equipment)
local found=0
for _,r in ipairs(B.itemPicker.rows) do
  if r.itemID==13937 or r.itemID==10030 then found=found+1; assert(r.stock.text=='Equipped') end
end
assert(found==2,'Both equipped items show their equipment status')
""")

