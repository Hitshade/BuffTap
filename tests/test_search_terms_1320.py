# 1.32 settings search: names from the game data are searchable. Mocked game API only.
from test_bufftap import test, tests, failures

def top(cls,query,expected,n=3):
    test(f"Search {cls} '{query}' -> {expected}",f"playerClass='{cls}'; local B=BuffTap; B:InitDB(); B:Options(); local rows=B:FindSettings({query!r}); local ok=false; for i=1,math.min({n},#rows) do if rows[i].entry.id=={expected!r} then ok=true end end; assert(ok,#rows>0 and rows[1].entry.id or 'none')")

# The reported gap: Warlock stones.
for q in ('firestone','create firestone','spellstone','create spellstones','create firestone spellstone'):
    top('WARLOCK',q,'weap.main',3)
top('WARLOCK','create healthstone','helpers.healthstone',3)
top('WARLOCK','create soulstone','helpers.soulstone',3)
top('MAGE','imbue scroll','weap.main',4)

# Every weapon oil, stone, poison and imbue name leads somewhere.
test('Every weapon choice name is searchable',"""playerClass='MAGE'; local B=BuffTap; B:InitDB(); B:Options()
local missing={}
for _,list in ipairs({B.WeaponChoices or {},B.CoatingChoices or {}}) do
 for _,c in ipairs(list) do if #B:FindSettings(c.name)==0 then missing[#missing+1]=c.name end end
end
assert(#missing==0,table.concat(missing,', '))""")

# Every food, flask, elixir and utility item leads to its Consumables row.
test('Every consumable item name is searchable',"""playerClass='MAGE'; local B=BuffTap; B:InitDB(); B:Options()
local missing={}
for _,family in ipairs(B.ConsumableFamilies or {}) do
 for _,item in ipairs(family.items or {}) do if item.name and #B:FindSettings(item.name)==0 then missing[#missing+1]=item.name end end
end
assert(#missing==0,#missing..' missing, first: '..tostring(missing[1]))""")

# Every buff and tracking spell, tested as the class that has it.
for cls in ('WARRIOR','PALADIN','HUNTER','ROGUE','PRIEST','SHAMAN','MAGE','WARLOCK','DRUID'):
    test(f'Every {cls} spell name is searchable',f"""playerClass='{cls}'; local B=BuffTap; B:InitDB(); B:Options()
local missing={{}}
for _,buff in ipairs(B.Buffs or {{}}) do
 if buff.class=='{cls}' and buff.name and #B:FindSettings(buff.name)==0 then missing[#missing+1]=buff.name end
end
assert(#missing==0,table.concat(missing,', '))""")

# Camping kits and the sleeping bag.
test('Camping item names are searchable',"""playerClass='MAGE'; local B=BuffTap; B:InitDB(); B:Options()
assert(#B:FindSettings('Basic Campfire Kit')>0 and #B:FindSettings(B.SleepingBag.name)>0)""")

# Headings and controls added in the 1.32 redesign.
top('PALADIN','recipient filters','groups.filters',2)
top('PALADIN','copy party assignments','groups.copy',2)
top('PALADIN','buff this group','groups.group',3)
top('DRUID','also use rebirth','cleanse.rebirth',2)
top('MAGE','thank-yous','thanks.heading',2)
top('MAGE','everyday helpers','helpers.heading',2)
top('SHAMAN','refresh at charges','buffs.charges',2)
top('MAGE','visible rows','look.nearby.size',3)

from test_bufftap import ROOT
_RECORD=(ROOT/'tests/nearby_preview_record.lua').read_text(encoding='utf-8-sig')
for _cls,_shown in (('WARLOCK',True),('HUNTER',False)):
    test('Class helpers stone pointer '+_cls,_RECORD+"playerClass='"+_cls+"'; BuffTap:Options(); local hp=BuffTap.helperWindow; local g=BuffTap.contextControls.buffs; g.helpers.scripts.OnClick(g.helpers); assert(hp.stonePointer~=nil and hp.stonePointer:IsShown()==%s and hp.stonePointerButton:IsShown()==%s)" % (str(_shown).lower(),str(_shown).lower()))

test('Open Weapons link on Class helpers switches to the Weapons page',_RECORD+"playerClass='WARLOCK'; BuffTap:Options(); local hp=BuffTap.helperWindow; local g=BuffTap.contextControls.buffs; g.helpers.scripts.OnClick(g.helpers); hp.stonePointerButton.scripts.OnClick(hp.stonePointerButton); assert(BuffTap.options.pages[7].shown==true)")
