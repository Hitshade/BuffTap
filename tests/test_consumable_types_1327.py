"""Food/Flask purpose filters with stock ordering, scenarios, specs and real action validation."""
from test_bufftap import test, tests, ROOT
BASE="""
local B=BuffTap; consumables('food'); local food=B:ConsumableFamily('food'); local flask=B:ConsumableFamily('flask')
B.db.consumableLocations.flask='everywhere'
local function put(id,count,level)
 for _,f in ipairs({food,flask}) do for _,item in ipairs(f.items) do if item.id==id then stock(id,item.useSpell); bags[id]=count; items[id].minLevel=level or 1; return item end end end
 error('not a supported test item '..id)
end
local function item(id) for _,f in ipairs({food,flask}) do for _,v in ipairs(f.items) do if v.id==id then return v end end end end
"""
def t(name,code): test(name,BASE+code)

t('Any type is the unchanged default and does not create preferences',"""
put(250067,5); put(250071,1); B:InvalidateConsumables()
assert(B:ConsumableAutoType(food)=='all' and next(B.db.consumableAutoTypes)==nil)
assert(B:OrderedConsumableItems(food)==food.items); refresh(); assert(B.action.itemID==250067)
""")
t('Strength plus lowest stock never chooses lower-stock Intellect food',"""
put(250067,1); put(250071,9); put(724,2)
assert(B:SetConsumableAutoType(food,'strength')); B:SetConsumableAutoOrder(food,'smallest'); refresh()
assert(B.action.itemID==724); assert(B:PreferredConsumableItem(food).id==724)
""")
t('Lowest level ordering stays inside the chosen food type',"""
put(250067,1,1); put(250071,9,40); put(724,4,10)
B:SetConsumableAutoType(food,'strength'); B:SetConsumableAutoOrder(food,'lowest'); refresh(); assert(B.action.itemID==724)
""")
t('No matching food does not silently switch to another stat',"""
put(250067,2); B:SetConsumableAutoType(food,'strength'); refresh()
assert(not B.action and not B:PreferredConsumableItem(food))
""")
t('Known over-level matching food is skipped for usable matching food',"""
put(250071,1,99); put(724,7,1); put(250067,1,1)
B:SetConsumableAutoType(food,'strength'); B:SetConsumableAutoOrder(food,'smallest'); refresh(); assert(B.action.itemID==724)
""")
t('Explicit item wins over an Auto type even when another type is carried',"""
put(250067,2); put(250071,3); B:SetConsumableAutoType(food,'strength'); B:SetConsumableChoice(food,250067); refresh()
assert(B.action.itemID==250067 and B:PreferredConsumableItem(food).id==250067)
B:SetConsumableChoice(food,nil); refresh(); assert(B.action.itemID==250071)
""")
t('An existing Intellect food is preserved while Strength Auto is selected',"""
put(250071,3); B:SetConsumableAutoType(food,'strength')
aura('player',1248421,'Well Fed',800,900); refresh(); assert(not B.action)
""")
t('Manual click icons follow type and stock order without wrong-stat fallback',"""
put(250067,1); put(250071,8); put(724,2)
B:SetConsumableAutoType(food,'strength'); B:SetConsumableAutoOrder(food,'smallest'); B.db.consumableModes.food='manual'
local rows=B:ManualConsumableProjection(B:GetAuras('player',false),B:RebuildConsumableCache(true))
assert(#rows==1 and rows[1].item.id==724,'manual rows '..#rows..' item '..tostring(rows[1] and rows[1].item.id))
B.db.consumableAutoTypes.food='healing'; B:InvalidateConsumables()
rows=B:ManualConsumableProjection(B:GetAuras('player',false),B:RebuildConsumableCache(true))
for _,row in ipairs(rows) do assert(B:ConsumableAutoTypeMatches(food,row.item) and row.count==0) end
B.db.consumableHideEmpty=true
rows=B:ManualConsumableProjection(B:GetAuras('player',false),B:RebuildConsumableCache(true)); assert(#rows==0)
""")
t('PreClick rejects a formerly valid item after a direct type change',"""
put(250071,4); put(250067,2); B:SetConsumableAutoType(food,'strength'); refresh(); assert(B.action.itemID==250071)
B.db.consumableAutoTypes.food='intellect'; B.button.scripts.PreClick(nil,'LeftButton',true)
assert(not B.action and not B.button.attrs.item and not next(bindings))
""")
t('Mana flask excludes carried spell power and Natural flasks',"""
B.db.consumableFamilies.food=false; consumables('flask'); put(13512,1); put(13511,4); put(274273,1)
B:SetConsumableAutoType(flask,'mana'); B:SetConsumableAutoOrder(flask,'smallest'); refresh(); assert(B.action.itemID==13511)
""")
t('Natural flask Stamina group preserves lowest-stock selection',"""
B.db.consumableFamilies.food=false; consumables('flask'); put(274273,8); put(274274,2); put(13510,1)
B:SetConsumableAutoType(flask,'stamina'); B:SetConsumableAutoOrder(flask,'smallest'); refresh(); assert(B.action.itemID==274274)
assert(not B:ConsumableAutoTypeAllowed(flask,'hit') and not B:ConsumableAutoTypeAllowed(flask,'critical'))
""")
t('Existing flask of another type is retained',"""
B.db.consumableFamilies.food=false; consumables('flask'); put(13511,4); B:SetConsumableAutoType(flask,'mana')
aura('player',17628,'Supreme Power',6000,7200); refresh(); assert(not B.action)
""")
t('Supplies counts only the selected food type and explicit items still override it',"""
put(250071,9); put(724,2); put(250067,1); B:SetConsumableAutoType(food,'strength')
B.db.suppliesEnabled=true; B.supplyInventoryReady=true; B:InvalidateSupplies(true); local rows=B:SyncSupplies(true)
local row; for _,v in ipairs(rows) do if v.key=='consumable:food' then row=v end end
assert(row and row.count==11,row and row.count or 'missing food row')
B:SetConsumableChoice(food,250067); rows=B:SyncSupplies(true)
for _,v in ipairs(rows) do if v.key=='consumable:food' then assert(v.count==1 and #v.ids==1 and v.ids[1]==250067) end end
""")
SCOPE="""
context='solo'; inside=false; active=1
IsInRaid=function() return context=='raid' end
IsInGroup=function() return context~='solo' end
IsInInstance=function() return inside,inside and 'party' or 'none' end
GetNumSpecGroups=function() return 2 end
C_SpecializationInfo={GetActiveSpecGroup=function() return active end}
local function edit(scope,spec) B.itemEditScopes={consumables=scope}; B.editSpec=spec end
B:SyncSituation()
"""
t('Food types and stock order follow all four scenario setups',SCOPE+"""
put(250067,1); put(250071,9); put(724,2); put(250069,3); put(13933,3)
B:SetConsumableAutoType(food,'intellect')
edit('groups'); B:SetConsumableAutoType(food,'strength'); B:SetConsumableAutoOrder(food,'smallest')
edit('instances'); B:SetConsumableAutoType(food,'agility')
edit('raids'); B:SetConsumableAutoType(food,'spell-power')
refresh(); assert(B.action.itemID==250067)
context='party'; refresh(); assert(B.action.itemID==724)
inside=true; refresh(); assert(B.action.itemID==250069)
context='raid'; refresh(); assert(B.action.itemID==13933)
""")
t('Spec baselines and scenario types remain isolated',SCOPE+"""
B:SetSpecEnabled(true); edit('everywhere',1); B:SetConsumableAutoType(food,'strength')
edit('everywhere',2); B:SetConsumableAutoType(food,'intellect')
edit('groups',1); B:SetConsumableAutoType(food,'agility')
edit('groups',2); B:SetConsumableAutoType(food,'spell-power')
active=1; B:SyncSituation(); assert(B:ConsumableAutoType(food)=='strength')
active=2; B:SyncSituation(); assert(B:ConsumableAutoType(food)=='intellect')
context='party'; B:SyncSituation(); assert(B:ConsumableAutoType(food)=='spell-power')
active=1; B:SyncSituation(); assert(B:ConsumableAutoType(food)=='agility')
""")
t('Any type can explicitly override a specific baseline for Spec 2 and survives reload',SCOPE+"""
B:SetConsumableAutoType(food,'strength'); B:SetSpecEnabled(true); edit('everywhere',2); B:SetConsumableAutoType(food,'all')
active=2; B:InitDB(); assert(B:ConsumableAutoType(food)=='all')
active=1; B:SyncSituation(); assert(B:ConsumableAutoType(food)=='strength')
""")
t('Type settings survive profile export import with spec and scenario choices',SCOPE+"""
B:SetConsumableAutoType(food,'strength'); B:SetSpecEnabled(true); edit('instances',2); B:SetConsumableAutoType(food,'critical')
local encoded=B:ExportSettings(); B.db.consumableAutoTypes={}; B.db.itemSetups={}; assert(B:ImportSettings(encoded)); B:InitDB()
active=2; inside=true; B:SyncSituation(); assert(B:ConsumableAutoType(food)=='critical')
active=1; inside=false; B:SyncSituation(); assert(B:ConsumableAutoType(food)=='strength')
""")
t('Invalid type and family settings are sanitized without changing selected items',"""
B.db.consumableAutoTypes={food='bogus',flask='critical',utility='mana',other='strength'}
B:InitDB(); assert(next(B.db.consumableAutoTypes)==nil)
assert(not B:SetConsumableAutoType(flask,'strength') and not B:SetConsumableAutoType(B:ConsumableFamily('utility'),'mana'))
""")
t('Picker shows Auto type for Food and Flask and disables it for a pinned item',"""
put(250071,3); B:SetConsumableAutoType(food,'strength'); B:Options(); B:ChooseConsumable(food)
local f=B.itemPicker; assert(f.category:GetText()=='Auto type: Strength' and f.category:IsEnabled())
for _,row in ipairs(f.rows) do if row:IsShown() then assert(B:ConsumableAutoTypeMatches(food,item(row.itemID))) end end
B:SetConsumableChoice(food,250071); B:UpdateConsumablePicker(); assert(not f.category:IsEnabled())
B:SetConsumableChoice(food,nil); B:UpdateConsumablePicker(); assert(f.category:IsEnabled())
B:ChooseConsumable(flask); assert(f.category:GetText()=='Auto type: Any type' and f.category:IsShown())
B:ChooseConsumable(B:ConsumableFamily('ferocity')); assert(f.category:GetText():find('Category:',1,true))
""")
t('All audited Food and Flask items have curated effect tags; hybrid foods keep each benefit',"""
local n=0
for _,fam in ipairs({food,flask}) do for _,v in ipairs(fam.items) do assert(next(B.ConsumableTypesByItem[v.id]),v.name); n=n+1 end end
assert(n==135)
for _,v in ipairs(food.items) do
 if v.name=='Sunrise Omelette' then local tags=B.ConsumableTypesByItem[v.id]; assert(tags.healing and tags['spell-power'] and tags.stamina) end
end
""")
for loc in ('deDE','esES','frFR','ptBR','ruRU','zhCN','zhTW','koKR','itIT'):
 test('Auto type selector is translated in '+loc,"assert(BuffTap:Text('Auto type: %s','X')~='Auto type: X'); assert(BuffTap:Text('Any type')~='Any type')",loc)
print('FOOD/FLASK TYPE CHECKS COMPLETE')
