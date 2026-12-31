"""1.37.2: the friendly target has its own buff order, set with arrows on the Target page."""
from test_bufftap import test

PRE = """
local B=BuffTap; B.db.friendlyTarget=true; B.db.targetBuffs={motw=true,thorns=true}
local function row(key) for i,r in ipairs(B.options.targetRows) do if r.shown~=false and r.def.key==key then return r,i end end end
local function first() B:InvalidateAura(); refresh(); return B.action and B.action.quickTarget and B.action.key end
"""
test('Target order follows My buffs until it is changed', PRE+"assert(first()=='motw'); B:Options(); B:MoveBuffPriority('thorns','motw'); assert(first()=='thorns' and next(B.db.targetPriorities)==nil)")
test('Target arrows change the target order and nothing else', PRE+"""
B:Options(); local r,i=row('thorns'); local list=B:ClassList(); local before={}; for n,b in ipairs(list) do before[n]=b.key end
while i>1 do r.up.scripts.OnClick(r.up); r,i=row('thorns') end
assert(first()=='thorns' and r.order.text.text=='1'); assert(next(B.db.priorities)==nil,'My buffs unchanged')
for n,b in ipairs(B:ClassList()) do assert(b.key==before[n]) end
aura('target',467,'Thorns'); assert(first()=='motw','then the next one'); auras={}
B.db.friendlyTarget=false; refresh(); assert(B.action.key=='motw' and not B.action.quickTarget,'your own order'); B.db.friendlyTarget=true
r.down.scripts.OnClick(r.down); assert(select(2,row('thorns'))==2)
""")
test('Target arrows stop at the ends and in combat', PRE+"""
B:Options(); local list=B:TargetAssignableBuffs(); local a,z=row(list[1].key),row(list[#list].key); a.up.scripts.OnClick(a.up); z.down.scripts.OnClick(z.down); assert(next(B.db.targetPriorities)==nil)
combat=true; assert(B:MoveTargetPriority('thorns','motw')==false and next(B.db.targetPriorities)==nil); combat=false
""")
test('Target order is checked on load, reset with the page and part of class profiles', PRE+"""
B.db.targetPriorities={thorns=1,motw='x',[3]=2}; B:InitDB(); assert(B.db.targetPriorities.thorns==1 and B.db.targetPriorities.motw==nil and B.db.targetPriorities[3]==nil and first()=='thorns')
B.db.targetPriorities=true; B:InitDB(); assert(type(B.db.targetPriorities)=='table' and first()=='motw')
B.db.targetPriorities={thorns=1}; B:Options(); local b=B.options.targetReset; b.scripts.OnClick(b); if next(B.db.targetPriorities) then b.scripts.OnClick(b) end; assert(next(B.db.targetPriorities)==nil)
""")
test('An override keeps its time when it is switched off and on', PRE+"""
B:Options(); local r=row('motw'); local function set(on) r.custom.checked=on; r.custom.GetChecked=function() return on end; r.custom.scripts.OnClick(r.custom); r=row('motw') end
set(true); assert(B.db.targetBuffSeconds.motw==B.db.targetSeconds); r.threshold:SetValue(720); assert(B.db.targetBuffSeconds.motw==720)
set(false); assert(B.db.targetBuffSeconds.motw==nil and B:TargetRebuffSeconds(B:FindBuff('motw'))==B.db.targetSeconds,'the default applies')
B:InitDB(); set(true); assert(B.db.targetBuffSeconds.motw==720 and next(B.db.targetBuffSecondsOff)==nil)
set(false); B.db.targetBuffSecondsOff.thorns='x'; B:InitDB(); assert(B.db.targetBuffSecondsOff.motw==720 and B.db.targetBuffSecondsOff.thorns==nil)
""")
test('Dragging an override does not rebuild the page under the cursor', PRE+"""
B.db.targetBuffSeconds={motw=300}; B:Options(); local r=row('motw'); local n=0; local options=B.Options; B.Options=function(...) n=n+1; return options(...) end
for v=330,900,30 do r.threshold:SetValue(v); advance(.05) end; advance(1); assert(n==0,n); assert(B.db.targetBuffSeconds.motw==900)
""")
from test_nearby import setup
test('The Nearby window follows the arrows of the Target page', setup+"""
local B=BuffTap; B.db.nearbyEnabled=true; B.db.nearbyBuffs={motw=true,thorns=true}; B:Options()
local function offers() refresh(); local p=B:NearbyCandidates(true)[1]; assert(p,'nobody nearby'); return p.actions[1].key,p.actions[2] and p.actions[2].key end
local a,b=offers(); assert(a=='motw' and b=='thorns',tostring(a)..tostring(b)); assert(B:MoveTargetPriority('thorns','motw')); a,b=offers(); assert(a=='thorns' and b=='motw',tostring(a)..tostring(b)); assert(next(B.db.priorities)==nil)
B.db.targetPriorities={}; a=offers(); assert(a=='motw','also when the setting changes elsewhere')
""")
