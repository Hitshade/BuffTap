from test_bufftap import test

# 1.31.0-beta6: Auto order for Food and Flask. List order stays the default; Smallest stack and
# Lowest level only reorder Auto picks; a chosen item always wins; checklists are untouched.
FOOD = '''
local B=BuffTap; consumables('food'); local fam=B:ConsumableFamily('food')
local a,b,c=fam.items[1],fam.items[2],fam.items[3]
local function put(item,n,lvl) stock(item.id,item.useSpell); bags[item.id]=n; items[item.id].minLevel=lvl end
'''
def t(name, body): test(name, FOOD + body)

t('Default Auto order is list order and is not stored', '''
put(a,20,1); put(b,2,1); put(c,9,1); B:InvalidateConsumables()
assert(B:ConsumableAutoOrder(fam)=='list' and next(B.db.consumableAutoOrder)==nil)
refresh(); assert(B.action and B.action.itemID==a.id,'first carried in list order')
assert(B:PreferredConsumableItem(fam).id==a.id)
''')
t('Lowest stock first uses the smallest carried stack', '''
put(a,20,1); put(b,2,1); put(c,9,1); B:InvalidateConsumables()
B:SetConsumableAutoOrder(fam,'smallest'); assert(B.db.consumableAutoOrder.food=='smallest')
refresh(); assert(B.action and B.action.itemID==b.id,'smallest stack picked')
assert(B:PreferredConsumableItem(fam).id==b.id,'label matches the action')
''')
t('Smallest stack ties keep list order', '''
put(a,4,1); put(b,4,1); put(c,9,1); B:InvalidateConsumables(); B:SetConsumableAutoOrder(fam,'smallest') -- same stack, same level
refresh(); assert(B.action.itemID==a.id)
''')
t('Smallest stack ties go to the lower level', '''
put(a,4,40); put(b,4,25); put(c,9,1); B:InvalidateConsumables(); B:SetConsumableAutoOrder(fam,'smallest')
refresh(); assert(B.action.itemID==b.id,'equal stacks: lower level wins')
assert(B:PreferredConsumableItem(fam).id==b.id)
''')
t('Lowest level first uses the lowest level carried item', '''
put(a,5,45); put(b,5,30); put(c,1,55); B:InvalidateConsumables(); B:SetConsumableAutoOrder(fam,'lowest')
refresh(); assert(B.action and B.action.itemID==b.id,'lowest level picked')
assert(B:PreferredConsumableItem(fam).id==b.id)
''')
t('Lowest level ties prefer the smaller stack', '''
put(a,9,30); put(b,3,30); B:InvalidateConsumables(); B:SetConsumableAutoOrder(fam,'lowest')
refresh(); assert(B.action.itemID==b.id)
''')
t('Items above the player level are still skipped', '''
put(a,1,70); put(b,8,40); B:InvalidateConsumables(); B:SetConsumableAutoOrder(fam,'smallest')
refresh(); assert(B.action and B.action.itemID==b.id,'level 70 food skipped at 60')
''')
t('A chosen item always wins over Auto order', '''
put(a,20,1); put(b,2,1); B:InvalidateConsumables(); B:SetConsumableAutoOrder(fam,'smallest'); B:SetConsumableChoice(fam,a.id)
refresh(); assert(B.action.itemID==a.id)
''')
t('Manual mode shows the same item Auto order would use', '''
put(a,20,1); put(b,2,1); B:InvalidateConsumables(); B:SetConsumableAutoOrder(fam,'smallest')
B.db.consumableModes.food='manual'; refresh()
local entries=B:ManualConsumableProjection(B:GetAuras('player',false),B:RebuildConsumableCache(true))
assert(entries[1] and entries[1].item.id==b.id,'manual icon follows Auto order')
''')
t('Food status warns for non-list Auto order', '''
put(a,20,1); B:InvalidateConsumables()
local _,text=B:FoodPreferenceStatus(); assert(text:find('First usable',1,true))
B:SetConsumableAutoOrder(fam,'smallest'); _,text=B:FoodPreferenceStatus(); assert(text:find('weaker',1,true))
B:SetConsumableAutoOrder(fam,'lowest'); _,text=B:FoodPreferenceStatus(); assert(text:find('weaker',1,true))
B:SetConsumableAutoOrder(fam,'list'); assert(B.db.consumableAutoOrder.food==nil)
''')

test('Auto order does not apply to checklists', '''
local B=BuffTap
for _,key in ipairs({'utility'}) do local fam=B:ConsumableFamily(key); assert(not B:ConsumableAutoOrderApplies(fam)); B:SetConsumableAutoOrder(fam,'smallest'); assert(B.db.consumableAutoOrder[key]==nil) end
for _,child in ipairs(B.ElixirFamilies) do assert(not B:ConsumableAutoOrderApplies(child)) end
assert(B:ConsumableAutoOrderApplies(B:ConsumableFamily('food')) and B:ConsumableAutoOrderApplies(B:ConsumableFamily('flask')))
''')
test('Saved Auto order is cleaned on load', '''
local B=BuffTap; B.db.consumableAutoOrder={food='lowest',flask='bogus',utility='smallest',nope='smallest'}; B:InitDB()
assert(B.db.consumableAutoOrder.food=='lowest' and B.db.consumableAutoOrder.flask==nil and B.db.consumableAutoOrder.utility==nil and B.db.consumableAutoOrder.nope==nil)
B.db.consumableAutoOrder='x'; B:InitDB(); assert(type(B.db.consumableAutoOrder)=='table')
''')
test('Item chooser shows Auto order for Food and Flask only', '''
local B=BuffTap; consumables('food'); B:Options()
B:ChooseConsumable(B:ConsumableFamily('food')); local f=B.itemPicker
assert(f.autoOrder.shown and f.autoOrder:GetText():find('List order',1,true))
B:SetConsumableAutoOrder(B:ConsumableFamily('food'),'lowest'); B:UpdateConsumablePicker()
assert(f.autoOrder:GetText():find('Lowest level first',1,true) and f.auto:GetText():find('lowest level',1,true))
B:ChooseConsumable(B:ConsumableFamily('flask')); assert(f.autoOrder.shown)
B:ChooseConsumable(B:ConsumableFamily('utility')); assert(not f.autoOrder.shown)
''')
KEYS = ['Auto order: %s','List order','Lowest stock first','Lowest level first','Auto - lowest stock first','Auto - lowest level first','Auto order','Auto order can use a weaker item before a better one.']
for loc in ('deDE','esES','frFR','ptBR'):
    checks = ' '.join("assert(BuffTap:Text(%r)~=%r,%r)" % (k,k,loc+' '+k) for k in KEYS)
    test('Auto order text is translated in '+loc, checks, loc)


t('Auto preview skips known over-level leftovers', "put(a,1,70); put(b,8,40); B:InvalidateConsumables(); B:SetConsumableAutoOrder(fam,'smallest'); refresh(); assert(B.action.itemID==b.id); assert(B:PreferredConsumableItem(fam).id==b.id); B.db.consumableModes.food='manual'; local entries=B:ManualConsumableProjection(B:GetAuras('player',false),B:RebuildConsumableCache(true)); assert(entries[1].item.id==b.id)")

t('Explicit unavailable preference stays visible instead of silently substituting', "put(a,1,70); put(b,8,40); B:InvalidateConsumables(); B:SetConsumableAutoOrder(fam,'smallest'); B:SetConsumableChoice(fam,a.id); refresh(); assert(not B.action); assert(B:PreferredConsumableItem(fam).id==a.id)")
