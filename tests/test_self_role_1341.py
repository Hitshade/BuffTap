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
