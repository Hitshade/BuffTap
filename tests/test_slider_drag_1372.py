"""1.37.2: sliders do not fight the cursor while a time past two minutes snaps to whole minutes."""
from test_bufftap import test

PRE="""
local B=BuffTap; B.db.friendlyTarget=true; B.db.targetBuffs={motw=true}; B.db.targetBuffSeconds={motw=300}; B:Options()
local r; for _,x in ipairs(B.options.targetRows) do if x.def.key=='motw' then r=x end end
local s,down=r.threshold,true; local t=s.visualTrack; IsMouseButtonDown=function() return down end
local moved=0; local set=t.SetValue; t.SetValue=function(...) moved=moved+1; return set(...) end
local function cursor(v) t.GetValue=function() return v end; t.scripts.OnValueChanged(t,v) end
"""
test('A dragged thumb is left alone and the value stays put',PRE+"""
t.scripts.OnMouseDown(t,'LeftButton'); moved=0
for _=1,20 do cursor(330) end; assert(moved==0,'the thumb belongs to the cursor'); assert(B.db.targetBuffSeconds.motw==360)
local seen={}; local text=s.valueEdit.SetText; s.valueEdit.SetText=function(e,v,...) seen[tostring(v)]=true; return text(e,v,...) end
for _=1,20 do cursor(330) end; local n=0; for _ in pairs(seen) do n=n+1 end; assert(n<=1,'one number for one place')
cursor(570); assert(B.db.targetBuffSeconds.motw==600 and moved==0)
down=false; t.scripts.OnMouseUp(t,'LeftButton'); assert(moved>0 and not t.dragging,'it settles when released')
""")
test('A lost release does not leave the slider stuck',PRE+"""
t.scripts.OnMouseDown(t,'LeftButton'); down=false; moved=0; s:SetValue(900); assert(moved>0 and not t.dragging)
t.scripts.OnMouseDown(t,'LeftButton'); t.scripts.OnHide(t); assert(not t.dragging)
""")
test('The track does not move when the unit changes',PRE+"""
local at={}; local point=t.SetPoint; t.SetPoint=function(self,a,x,...) if a=='LEFT' then at[x]=true end; return point(self,a,x,...) end
for _,v in ipairs({30,90,120,300,1800,30}) do s:SetValue(v) end; s:SetUnit('sec'); local n=0; for _ in pairs(at) do n=n+1 end; assert(n==1,n)
""")
