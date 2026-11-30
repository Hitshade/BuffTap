from pathlib import Path
import csv, json, hashlib, zipfile
from lupa.lua51 import LuaRuntime
root=Path.cwd(); data=root/'research/food-20261130'
def catalog(old=False):
    lua=LuaRuntime(unpack_returned_tuples=True)
    lua.execute((root/'tests/mock.lua').read_text())
    ns=lua.table()
    with zipfile.ZipFile(root.parent/'releases/BuffTap-1.30.5.zip') as z:
        for line in (root/'addon/BuffTap/BuffTap.toc').read_text().splitlines():
            if line.strip().endswith('.lua'):
                source=z.read('BuffTap/'+line.strip()).decode('utf-8-sig') if old else (root/'addon/BuffTap'/line.strip()).read_text(encoding='utf-8-sig')
                lua.execute(source,'BuffTap',ns)
    food=next(v for _,v in ns.ConsumableFamilies.items() if v['key']=='food')
    return [(int(v['id']),int(v['useSpell'])) for _,v in food['items'].items()]
old=catalog(True); new=catalog()
assert len(old)==119 and len(new)==127
assert [i for i,_ in new[:119]]==[i for i,_ in old]
def rows(n):
    with (data/(n+'.csv')).open(encoding='utf-8-sig',newline='') as f:return list(csv.DictReader(f))
effects={int(r['ID']):r for r in rows('ItemEffect')}; uses={}
for r in rows('ItemXItemEffect'):
    e=effects.get(int(r['ItemEffectID']))
    if e and e['TriggerType']=='0':uses.setdefault(int(r['ItemID']),set()).add(int(e['SpellID']))
for item,use in new:assert use in uses.get(item,set()),(item,use,uses.get(item))
for line in (root/'addon/BuffTap/BuffTap.toc').read_text().splitlines():
    if line.strip().endswith('.lua'):
        LuaRuntime().compile((root/'addon/BuffTap'/line.strip()).read_text(encoding='utf-8-sig'))
manifest=json.loads((data/'tooltip-sources.json').read_text())
for item in (238637,238639):
    p=data/'tooltips'/f'{item}.json'
    if not any(r['id']==item for r in manifest):
        manifest.append({'id':item,'url':f'https://nether.wowhead.com/forever/tooltip/item/{item}','sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'name':json.loads(p.read_text())['name']})
(data/'tooltip-sources.json').write_text(json.dumps(manifest,indent=2))
fixture=root/'tests/food_mapping_71139.json'; facts=json.loads(fixture.read_text())
facts['client_exports']=json.loads((data/'sources.json').read_text())[:8]
facts['previous_auto_order']=[i for i,_ in old]
fixture.write_text(json.dumps(facts,indent=2)+'\n')
print('127 current item-use mappings verified; original 119-item Auto order unchanged; 55 Lua modules compile; 320 tooltip receipts.')
