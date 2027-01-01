from test_bufftap import test, tests
from gameplay import Sim, play, T, STRICT

for seed in (1383, 87):
    actions, casts, refreshes = play(seed,120)
    assert casts>0 and refreshes>0 and 5232 in actions
    tests.append(f'Cold login, auras, hardware presses, combat, mount and gear changes, seed {seed}')

s=Sim(pre=STRICT)
s.x('assert(not pcall(function() B.button:SetAlhpa(1) end))')
tests.append('Unmodelled frame call rejected')
s=Sim(pre=(T/'glow_pools.lua').read_text(encoding='utf8'))
s.x('''
assert(not ObjectPoolMixin and LibStub("LibCustomGlow-1.0",true))
local f=fix(CreateFrame("Button")); f.glow=f:CreateTexture()
for _,mode in ipairs({"pixel","autocast","proc"}) do
 B:ApplyIconEffect(f,true,{effectStyle=mode})
 assert(f.buffTapEffect==mode,mode)
 B:StopIconEffect(f)
end
''')
tests.append('Bundled glow on the pool API without ObjectPoolMixin')
test('Invalid nested plans leave the current setup intact','''
local B=BuffTap
local size=B.db.size
for _,plan in ipairs({'"itemSetups"={"weapons"=7;};','"groupContextSettings"={"Raid"=7;};','"itemSetups"={"spec"={[1]=4;};};'}) do
 assert(not B:ImportSettings('BuffTap1:DRUID:{"shared"={"size"=74;};"class"={'..plan..'};}'))
 assert(B.db.size==size)
 refresh(); assert(B.action)
end
''')
test('Explicit default survives a full profile round trip','''
local B=BuffTap
B.db.supplySize=nil
local export=B:ExportSettings()
B.db.supplySize=99
assert(B:ImportSettings(export))
assert(B.db.supplySize~=99)
''')

s=Sim(cls='PALADIN')
s.x('''
spells={}; book={}; spell(465,'Devotion Aura',1)
auras.player={{spellId=7294,name='Retribution Aura',duration=0,expirationTime=0,sourceUnit='party1'}}
B:ScanBook(); refresh(); assert(B.action and B.action.id==465)
auras.player[1].sourceUnit=nil; refresh(); assert(not B.action or B.action.id~=465)
''')
tests.append('Foreign aura with readable owner and unknown owner')
s=Sim(cls='DRUID',saved='nil')
s.tick(5)
s.x('''
assert(B.onboarding:IsShown())
B:Options(); B.db.sound=false; B.db.pauseResting=false; B.db.friendlyTarget=true
B.onboarding.scripts.OnKeyDown(B.onboarding,'ESCAPE')
assert(not B.db.sound and not B.db.pauseResting and B.db.friendlyTarget)
''')
tests.append('Closing onboarding preserves settings chosen while it was open')
