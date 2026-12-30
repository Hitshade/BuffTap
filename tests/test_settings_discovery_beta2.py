# 1.31.1-beta2 settings discovery. Mocked game API only; no native WoW validation.
from test_bufftap import test, tests, failures

start=len(tests)
def top(cls,query,expected,n=3,extra=""):
    test(f"Discovery {cls} '{query}' -> {expected}",f"playerClass='{cls}'; local B=BuffTap; B:InitDB(); {extra} B:Options(); local rows=B:FindSettings({query!r}); local ok=false; for i=1,math.min({n},#rows) do if rows[i].entry.id=={expected!r} then ok=true end end; assert(ok,#rows>0 and rows[1].entry.id or 'none')")
def none(cls,query):
    test(f"Discovery {cls} '{query}' finds nothing",f"playerClass='{cls}'; local B=BuffTap; B:InitDB(); B:Options(); local rows=B:FindSettings({query!r}); assert(#rows==0,rows[1] and rows[1].entry.id)")
SOLO={'MAGE':['arcane brilliance solo','solo group spells','buff just me group version','use single target version alone'],
      'DRUID':['gift of the wild solo','solo group spells','solo group version'],
      'PRIEST':['prayer of fortitude alone','solo group spells','single target version solo'],
      'PALADIN':['greater blessing of kings solo','solo group spells','greater kings alone']}
for cls,queries in SOLO.items():
    for q in queries: top(cls,q,'buffs.solo-version',3)
for cls in ('WARRIOR','ROGUE','HUNTER','WARLOCK','SHAMAN'):
    test(f'Solo group spells hidden for {cls}',f"playerClass='{cls}'; local B=BuffTap; B:InitDB(); B:Options(); for _,r in ipairs(B:FindSettings('solo group spells')) do assert(r.entry.id~='buffs.solo-version') end; assert(not B:OpenSettingsDestination('buffs.solo-version'))")
# group spell names reach the Party/Raid group version settings too
for cls,q in (('MAGE','arcane brilliance'),('DRUID','gift of the wild'),('PRIEST','prayer of fortitude')):
    top(cls,q,'groups.smart',4)
top('PALADIN','greater blessing kings','groups.greater',4)
# stock/blacklist/quiet nearby vocabulary
top('MAGE','lowest stock food','cons.food',3); top('MAGE','lowest stock flask','cons.flask',3)
top('MAGE','smallest stack first','cons.food',3)
top('MAGE','copy blocked players','black.copy',3); top('MAGE','share blocked players','black.share',3)
top('MAGE','blocked target manual','black.target',3)
top('MAGE','quiet nearby text','look.nearby.quiet',3); top('MAGE','empty nearby message','look.nearby.quiet',3)
# unrelated / nonexistent never return, even with the related fallback
for q in ('pizza oven galaxy','shopping list personal buffs','master switch for all personal buffs','weather forecast tomorrow','xyz qwerty'):
    none('MAGE',q)
test('Nonexistent raid grid gives no strict match, only labelled related settings',"playerClass='MAGE'; local B=BuffTap; B:InitDB(); B:Options(); local rows=B:FindSettings('raid grid layout'); assert(#rows<=3); for _,r in ipairs(rows) do assert(r.related==true) end")
test('Related fallback is labelled, bounded and only after a strict miss',"playerClass='MAGE'; local B=BuffTap; B:InitDB(); B:Options(); local strict=B:FindSettings('food'); assert(#strict>0 and not strict[1].related); local rows=B:FindSettings('food hamster'); assert(#rows<=3); for _,r in ipairs(rows) do assert(r.related==true) end; local rows2=B:FindSettings('stack lowest hamster'); assert(#rows2<=3); for _,r in ipairs(rows2) do assert(r.related==true) end")
test('Related fallback needs two real words',"playerClass='MAGE'; local B=BuffTap; B:InitDB(); B:Options(); assert(#B:FindSettings('hamster')==0)")
test('Search never mutates settings and opening the solo destination preserves them',"playerClass='MAGE'; local B=BuffTap; B:InitDB(); B:Options(); B.options:Show(); local before=B:ExportSettings(); B:FindSettings('solo group spells'); B:FindSettings('food hamster'); assert(B:OpenSettingsDestination('buffs.solo-version')); assert(B:ExportSettings()==before)")
test('Solo destination anchors to the real opener when visible',"playerClass='MAGE'; local B=BuffTap; B:InitDB(); B:Options(); local e; for _,v in ipairs(B:SettingsDestinations()) do if v.id=='buffs.solo-version' then e=v end end; assert(e and e.anchor=='context.buffs.groupSpell'); assert(B:SettingsDestinationAnchor(e)==B.contextControls.buffs.groupSpell)")
test('Index is built lazily and locally',"local B=BuffTap; assert(B.settingsIndex==nil); B:Options(); assert(B.settingsIndex==nil); B:FindSettings('food'); assert(B.settingsIndex~=nil)")
print('DISCOVERY_CASES',len(tests)-start)
