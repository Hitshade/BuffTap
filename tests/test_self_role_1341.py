# 1.34.1: Tanks/Healers role mode applies to you too, in parties and raids (CurseForge report by Nangz).
from test_bufftap import test, tests
G="local B=BuffTap; B.db.group=true; B.db.buffs.motw=false; B.db.buffs.thorns=true; spell(467,'Thorns'); IsInGroup=function() return true end; B.roleCache=nil; "
TANKS="B:GroupSettings(nil,true).buffRoles={thorns='tank'}; "
# Party: party2 is the tank unless the test says otherwise.
P=G+TANKS+"B.db.roleMarks['Player-party2']='TANK'; "
# Raid: raid1 is you, raid2/raid3 are others; raid3 is the tank.
R=G+("IsInRaid=function() return true end; GetNumGroupMembers=function() return 3 end; "
     "UnitExists=function(u) return u=='player' or u=='raid1' or u=='raid2' or u=='raid3' end; "
     "UnitIsUnit=function(a,b) return a==b or (a=='raid1' and b=='player') or (a=='player' and b=='raid1') end; "
     "GetRaidRosterInfo=function(i) return 'n'..i,0,1,1 end; B.groupContextRaid=true; B.rosterCache=nil; ")+TANKS+"B.db.roleMarks['Player-raid3']='TANK'; "
def targets(): return "local function who() refresh(); return B.action and B.action.key=='thorns' and B.action.target or 'none' end; "
test('Party, Tanks, Also on me on, not the tank: Thorns skips you',P+targets()+"local t=who(); assert(t=='party2', t)")
test('Party, Tanks, Also on me off, you are the tank: you get Thorns',P+"B:GroupSettings(nil,true).buffSelf={thorns=false}; B.db.roleMarks['Player-party2']=nil; B.db.roleMarks['Player-player']='TANK'; B.roleCache=nil; "+targets()+"local t=who(); assert(t=='player', t)")
test('Party, Tanks, Also on me on, you are the tank: you get Thorns',P+"B.db.roleMarks['Player-party2']=nil; B.db.roleMarks['Player-player']='TANK'; B.roleCache=nil; "+targets()+"local t=who(); assert(t=='player', t)")
test('Party, Healers mode follows your own healer role',"local B=BuffTap; playerClass='MAGE'; spells={}; book={}; spell(604,'Dampen Magic'); B.db.buffs.dampen=true; B.db.group=true; IsInGroup=function() return true end; B:GroupSettings(nil,true).buffRoles={dampen='healer'}; local d=B:FindBuff('dampen'); assert(B:BuffRoleMode(d)=='healer','mode '..tostring(B:BuffRoleMode(d))); B.db.roleMarks['Player-player']='HEALER'; B.roleCache=nil; assert(B:SelfRecipientAllowed(d)==true,'healer'); B.db.roleMarks['Player-player']='TANK'; B.roleCache=nil; assert(B:SelfRecipientAllowed(d)==false,'tank')")
test('Raid, Tanks, not the tank: Thorns skips you and goes to the raid tank',R+targets()+"local t=who(); assert(t=='raid3', t)")
test('Raid, Tanks, Also on me off, you are the tank: you get Thorns',R+"B:GroupSettings(nil,true).buffSelf={thorns=false}; B.db.roleMarks['Player-raid3']=nil; B.db.roleMarks['Player-player']='TANK'; B.roleCache=nil; "+targets()+"local t=who(); assert(t=='player', t)")
test('Raid main tank assignment counts for you',R+"B.db.roleMarks['Player-raid3']=nil; GetPartyAssignment=function(kind,u) return kind=='MAINTANK' and u=='player' end; B.roleCache=nil; "+targets()+"local t=who(); assert(t=='player', t)")
test('By class mode still honours Also on me',G+"B:GroupSettings(nil,true).buffSelf={thorns=false}; B.db.roleMarks['Player-player']='TANK'; B.roleCache=nil; assert(B:SelfRecipientAllowed(B:FindBuff('thorns'))==false)")
test('Solo, Tanks mode still gives you Thorns',G+TANKS+"IsInGroup=function() return false end; GetNumSubgroupMembers=function() return 0 end; UnitExists=function(u) return u=='player' end; B.db.group=false; "+targets()+"local t=who(); assert(t=='player', t)")
test('Role lost before the click: no cast on you',P+"B.db.roleMarks['Player-party2']=nil; B.db.roleMarks['Player-player']='TANK'; B.roleCache=nil; refresh(); assert(B.action and B.action.target=='player','sel '..tostring(B.action and B.action.target)); B.db.roleMarks['Player-player']=nil; B.roleCache=nil; B.button.scripts.PreClick(B.button,'LeftButton',false); assert(not B.action or B.action.target~='player','still on you')")
test('Groups page hides Also on me in Tanks mode',P+"B:Options(); local f=B.options; f.selectedAssignment='thorns'; B:Options(); local row; for _,r in ipairs(f.assignRows or {}) do if r.def and r.def.key=='thorns' then row=r end end; assert(row,'row'); assert(not row.selfCheck:IsShown(),'shown in tanks mode'); B:GroupSettings(nil,true).buffRoles={}; B:Options(); assert(row.selfCheck:IsShown(),'hidden in class mode')")

test('With group buffing off, Thorns follows the saved personal choice while grouped', P+targets()+"""
local settings=B:GroupSettings(nil,true)
settings.group=false
assert(who()=='player')
settings.buffSelf={thorns=false}
B.db.roleMarks['Player-player']='TANK'; B.roleCache=nil
assert(who()=='none')
""")

test('Always include me adds the caster and still filters other Thorns recipients', P+targets()+"""
B:GroupSettings(nil,true).buffRoleSelf={thorns='include'}
assert(who()=='player')
B.button.scripts.PreClick(B.button,'LeftButton',false)
assert(B.action and B.action.target=='player')
aura('player',467,'Thorns'); B:InvalidateAura()
assert(who()=='party2')
""")

test('Skip me excludes the caster even when their role matches in a raid', R+targets()+"""
B.db.roleMarks['Player-player']='TANK'; B.roleCache=nil
B:GroupSettings('Raid',true).buffRoleSelf={thorns='skip'}
assert(who()=='raid3')
assert(B:GroupRoleSelfChoice(B:FindBuff('thorns'),'Party')=='role')
""")

test('The role self selector stores its choice through the normal Options controls', P+"""
B:Options(); B.options.selectedAssignment='thorns'; B:Options()
local row
for _,candidate in ipairs(B.options.assignRows) do if candidate.def and candidate.def.key=='thorns' then row=candidate end end
assert(row and row.roleSelf:IsShown() and not row.selfCheck:IsShown())
row.roleSelf.scripts.OnClick(row.roleSelf)
row.roleSelf.menu.rows[2].scripts.OnClick(row.roleSelf.menu.rows[2])
assert(B:GroupRoleSelfChoice(row.def,'Party')=='include')
B:GroupSettings('Party',true).group=false; B:Options()
assert(row.selfCheck:IsShown() and not row.roleSelf:IsShown())
""")

test('Secondary Thorns click clears its payload if the selected tank loses the role', P+"""
B.db.buffs.motw=true; B.db.buffQueue=true; refresh()
local q
for _,button in pairs(B.queueButtons) do if button.action and button.action.key=='thorns' then q=button; break end end
assert(q and q.action.target=='party2' and q:GetAttribute('spell')==467)
assert(B:UnitRole('party2')=='TANK'); B.db.roleMarks['Player-party2']=nil
q.scripts.PreClick(q,'LeftButton',false)
assert(q:GetAttribute('type1')==nil and not q:IsShown())
""")

test('Secondary Thorns click respects a newly set Skip me choice', P+"""
B.db.buffs.motw=true; B.db.buffQueue=true
B:GroupSettings('Party',true).buffRoleSelf={thorns='include'}; refresh()
local q
for _,button in pairs(B.queueButtons) do if button.action and button.action.key=='thorns' then q=button; break end end
assert(q and q.action.target=='player')
B:GroupSettings('Party',true).buffRoleSelf.thorns='skip'
q.scripts.PreClick(q,'LeftButton',false)
assert(q:GetAttribute('type1')==nil)
""")

test('Legacy group imports do not borrow a local On me choice', P+"""
B.db.buffRoleSelf={thorns='skip'}
assert(B:ImportSettings('BuffTap1:DRUID:{"class"={"groupContextSettings"={"Party"={"group"=T;};"Raid"={"group"=T;};};};"shared"={};}'))
local thorns=B:FindBuff('thorns')
assert(B:GroupRoleSelfChoice(thorns,'Party')=='role' and B:GroupRoleSelfChoice(thorns,'Raid')=='role')
""")

test('On me search finds the recipient setting and changing group view closes the dropdown', P+"""
B:GroupSettings('Raid',true).group=true; B:GroupSettings('Raid',true).buffRoles={thorns='tank'}
B:Options(); local f=B.options; f.selectTab(2); f.selectedAssignment='thorns'; B:Options()
local row
for _,candidate in ipairs(f.assignRows) do if candidate.def.key=='thorns' then row=candidate end end
assert(row and row.roleSelf:IsShown()); row.roleSelf.scripts.OnClick(row.roleSelf); assert(row.roleSelf.menu:IsShown())
f.groupRaid.scripts.OnClick(f.groupRaid); assert(row.roleSelf:IsShown() and not row.roleSelf.menu:IsShown())
for _,term in ipairs({'On me','Follow my role','Always include me','Skip me'}) do
  local found=false; for _,result in ipairs(B:FindSettings(term)) do if result.entry.id=='groups.self' then found=true end end
  assert(found,term)
end
""")
