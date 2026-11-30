"""Current Forever food facts, independently captured from build 71139."""
import json
from pathlib import Path
from test_bufftap import test

facts = json.loads(Path(__file__).with_name('food_mapping_71139.json').read_text())
old_order = '{' + ','.join(map(str, facts['previous_auto_order'])) + '}'
test('71139 additions preserve every established Auto preference', f"""
local expected={old_order}; local items=BuffTap:ConsumableFamily('food').items
for i,id in ipairs(expected) do assert(items[i].id==id) end
""")
for row in facts['items']:
    item, use, buff = row['id'], row['use'], row['auras'][0]
    setup = f"local B=BuffTap; stock({item},{use}); consumables('food'); "
    test(f"71139 food {item} validates and prepares the selected item", setup + f"""
local food=B:ConsumableFamily('food'); local found
for _,v in ipairs(food.items) do if v.id=={item} then found=v end end
assert(found and found.useSpell=={use} and found.auraIDs[1]=={buff})
B:SetConsumableChoice(food,{item}); refresh()
assert(B.action and B.action.itemID=={item})
B.button.scripts.PreClick(nil,'LeftButton',true)
assert(B.button.attrs.item=='item:{item}' and B.button.attrs.type1=='item')
""")
    test(f"71139 food {item} stops while buffed", setup + f"""
aura('player',{buff},'Localized lasting food effect',800,900)
B:InvalidateAura('player'); refresh()
assert(not (B.action and B.action.familyKey=='food'))
""")
    test(f"71139 food {item} stops while eating", setup + f"""
aura('player',{use},'Localized eating effect',20,24)
B:InvalidateAura('player'); refresh()
assert(not (B.action and B.action.familyKey=='food'))
""")

for item, stale in ((3663,1248377),(5527,5006)):
    test(f"71139 food {item} rejects a stale live use spell", f"""
local B=BuffTap; stock({item},{stale}); consumables('food'); refresh()
B.button.scripts.PreClick(nil,'LeftButton',true)
assert(not (B.action and B.action.familyKey=='food'))
assert(not B.button.attrs.type1)
""")

test('71139 food catalog has unique IDs and preserves seasonal recognition', """
local food=BuffTap:ConsumableFamily('food'); local seen={}; local count=0
for _,v in ipairs(food.items) do
 assert(not seen[v.id]); seen[v.id]=v; count=count+1
end
assert(count==127)
assert(seen[20516].auraIDs[1]==24870 and seen[21254].auraIDs[1]==24870)
assert(not seen[12217] and not seen[20709] and not seen[6657] and not seen[287416])
""")
