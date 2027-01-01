# 1.34.0: Group check quick strip (missing-only bar for automatic display), right-click to stop
# checking a consumable, ready-check summary and beta-only samples.
from test_bufftap import test,ROOT
RECORD=(ROOT/'tests/nearby_preview_record.lua').read_text(encoding='utf-8-sig')

PARTY = """
local B=BuffTap
B.db.helperCoverage=true; B.db.groupCheckAuto='all'
IsInGroup=function() return true end
IsInInstance=function() return true,'party' end
UnitName=function(u) return u=='player' and 'Tester' or u=='party1' and 'Mira' or 'Lyra','Vale' end
UnitClass=function(u)
  local class=u=='party1' and 'MAGE' or u=='party2' and 'PRIEST' or 'DRUID'
  return class,class
end
local function noConsumables() B.db.groupCheckChecks={food=false,flask=false,elixirs=false} end
local function strip() return B.groupCheckStrip and B.groupCheckStrip:IsShown() end
local function chipKeys()
  local t={}
  for _,chip in ipairs(B.groupCheckStrip.chips) do if chip:IsShown() then t[chip.gap.column.key]=chip end end
  return t
end
local function coverAll()
  for _,u in ipairs({'player','party1','party2'}) do
    aura(u,21562,'Prayer of Fortitude'); aura(u,21850,'Gift of the Wild'); aura(u,23028,'Arcane Brilliance')
  end
end
"""

test('Strip waits for the group to settle, shows only gaps and never the full window', PARTY + """
noConsumables()
B:GroupCheckRosterChanged()
advance(3.9); assert(not strip(),'settle delay')
advance(.3); assert(strip() and not (B.coverageFrame and B.coverageFrame:IsShown()))
local k=chipKeys(); assert(k.fort and k.ai and k.motw and not k.food)
assert(k.fort.wash.checkCategory=='buff' and k.fort.wash.shown)
assert(B.groupCheckStrip.report:GetText()==B:Text('Report to party'))
""")

test('Strip never appears when everyone readable is covered', PARTY + """
noConsumables(); coverAll()
B:GroupCheckRosterChanged(); advance(4.1); assert(not strip())
""")

test('Strip says everyone covered, then hides once the last gap is filled', PARTY + """
noConsumables()
B:GroupCheckRosterChanged(); advance(4.1); assert(strip())
coverAll(); advance(3.1)
local s=B.groupCheckStrip
assert(strip() and s.covered:IsShown() and not s.report:IsShown())
advance(2.1); assert(not strip())
""")

test('Quick strip stays on one row with all chips and buttons inside the available width', RECORD + PARTY + """
B.db.groupCheckChecks={food=true,flask=true,elixirs=true}
local ctx=B:GroupCheckContext()
local player={name='Alder',group=1,missing=ctx.columns,lowRank={shout=true}}
local gaps=B:GroupCheckGaps({player},ctx)
gaps[#gaps+1]={unchecked=true,column={name=B:Text('Not checked')},entries={player}}
assert(#gaps==13)
local s=B:BuildGroupCheckStrip()
local setScale=s.content.SetScale
s.content.SetScale=function(content,scale) content.layoutScale=scale; setScale(content,scale) end
local function draw(viewport,visibleGaps)
  UIParent:SetSize(viewport,768)
  B:DrawGroupCheckStrip('raid',{player},ctx,visibleGaps or gaps)
  return B.groupCheckStrip
end
local function checkBounds(s,count)
  assert(s:GetWidth()<=math.min(840,UIParent:GetWidth()-16))
  local controls={s.label}
  for i=1,count do controls[#controls+1]=s.chips[i] end
  for _,control in ipairs({s.report,s.details,s.close}) do controls[#controls+1]=control end
  local right=0
  for _,control in ipairs(controls) do
    local point,parent,anchor,x,y=control:GetPoint()
    assert(control.__draw.visible and point=='LEFT' and parent==s.content and anchor=='LEFT' and y==0)
    assert(x>=right and (x+control:GetWidth())*s.content.layoutScale<=s:GetWidth()+.01)
    right=x+control:GetWidth()
  end
end
draw(1920); checkBounds(s,13); assert(s:GetHeight()<=32 and not s.chips[1].label.__draw.visible)
local wideWidth,wideHeight=s:GetWidth(),s:GetHeight()
s=draw(1024); checkBounds(s,13); assert(s:GetWidth()==wideWidth and s:GetHeight()==wideHeight)
local _,_,_,_,reportY=s.report:GetPoint()
local _,_,_,_,detailsY=s.details:GetPoint()
local _,_,_,_,closeY=s.close:GetPoint()
assert(reportY==detailsY and detailsY==closeY,'keep the action buttons together')
s=draw(640); checkBounds(s,13); assert(s.content.layoutScale<1 and not s.chips[13].label.__draw.visible)
s=draw(1280,{gaps[1],gaps[2],gaps[3]}); checkBounds(s,3)
assert(s:GetHeight()==32 and s.chips[1].label.__draw.visible and not s.chips[4]:IsShown())
local shortWidth=s:GetWidth()
s=draw(1920,{gaps[1],gaps[2],gaps[3]}); checkBounds(s,3); assert(s:GetHeight()==32 and s:GetWidth()==shortWidth)
s=draw(640,{gaps[1],gaps[2],gaps[3]}); checkBounds(s,3); assert(s:GetHeight()==32 and s:GetWidth()==shortWidth)
s=draw(1920); checkBounds(s,13); assert(s:GetWidth()==wideWidth and s:GetHeight()==wideHeight)
draw(640); noConsumables(); coverAll()
assert(B:UpdateGroupCheckStrip(true)==false and s.covered:IsShown() and s:GetHeight()==32 and s.content.layoutScale==1)
""",locale='deDE')

test('Raid preview shows compact chips, party retains labels, and the Blessings chip uses Kings', RECORD + PARTY + """
UIParent:SetSize(1600,900)
B.version='1.34.5-beta7'
B.db.groupCheckChecks={food=true,flask=true,elixirs=true}
assert(B:PreviewGroupCheckStrip('raid'))
local s=B.groupCheckStrip
local function row(control) return select(5,control:GetPoint()) end
assert(row(s.chips[1])==row(s.report) and row(s.details)==row(s.report) and row(s.close)==row(s.report))
local blessings
for _,chip in ipairs(s.chips) do
  if chip:IsShown() then
    assert(not chip.label.__draw.visible and row(chip)==row(s.report))
    if chip.gap.column.key=='blessing' then blessings=chip end
  end
end
assert(blessings and blessings.icon.texture==B:FindBuff('bok').icon and s:GetWidth()<=840)
B.db.groupCheckChecks.elixirs=false
assert(B:PreviewGroupCheckStrip('party'))
assert(s:GetHeight()==32 and row(s.chips[1])==row(s.report) and s.chips[1].label.__draw.visible)
""")

test('Unreadable and out-of-range players never make the strip appear', PARTY + """
noConsumables(); aura('player',21562,'Prayer of Fortitude'); aura('player',21850,'Gift of the Wild'); aura('player',23028,'Arcane Brilliance')
UnitIsVisible=function(u) return u=='player' end
B:GroupCheckRosterChanged(); advance(4.1); assert(not strip())
""")

test('Right-click on a consumable stops checking it; class buffs cannot be switched off', PARTY + """
B:GroupCheckRosterChanged(); advance(4.1)
local k=chipKeys(); assert(k.food and k.elixir and k.fort)
k.fort.scripts.OnClick(k.fort,'RightButton'); assert(B:GroupCheckChecks().buffs==true and chipKeys().fort)
local before=#prints
k.food.scripts.OnClick(k.food,'RightButton')
assert(B.db.groupCheckChecks.food==false and not chipKeys().food and chipKeys().elixir)
assert(#prints>before and prints[#prints]:find('Food',1,true))
-- Left-click does nothing to the setting.
k=chipKeys(); k.elixir.scripts.OnClick(k.elixir,'LeftButton'); assert(B.db.groupCheckChecks.elixirs~=false)
""")

test('Hover lists who is missing it and offers right-click only for consumables', PARTY + """
B:GroupCheckRosterChanged(); advance(4.1)
local lines={}
local add=GameTooltip.AddLine; GameTooltip.AddLine=function(_,t) lines[#lines+1]=t end
local k=chipKeys()
k.ai.scripts.OnEnter(k.ai)
local all=table.concat(lines,'|'); assert(all:find('Mira',1,true) and not all:find('Right',1,true))
assert(k.food.wash.checkCategory=='item' and k.food.wash.shown)
lines={}; k.food.scripts.OnEnter(k.food)
assert(table.concat(lines,'|'):find('Right-click',1,true))
GameTooltip.AddLine=add
""")

test('Close hides the strip until the group changes', PARTY + """
noConsumables()
B:GroupCheckRosterChanged(); advance(4.1)
B.groupCheckStrip.close.scripts.OnClick(B.groupCheckStrip.close); assert(not strip())
B:GroupCheckRosterChanged(); advance(4.1); assert(not strip(),'same group stays hidden')
GetNumSubgroupMembers=function() return 3 end; UnitExists=function() return true end
B:GroupCheckRosterChanged(); advance(4.1); assert(strip(),'new member brings it back')
""")

test('Details replaces the quick strip and closing Details brings it back when gaps remain', PARTY + """
noConsumables()
B:GroupCheckRosterChanged(); advance(4.1)
B.groupCheckStrip.details.scripts.OnClick(B.groupCheckStrip.details)
assert(B.coverageFrame:IsShown() and not strip())
B:GroupCheckRosterChanged(); advance(4.1); assert(not strip(),'no strip while the window is open')
B.coverageFrame.close.scripts.OnClick(B.coverageFrame.close)
assert(strip() and not B.coverageFrame:IsShown() and chipKeys().fort)
B.groupCheckStrip.close.scripts.OnClick(B.groupCheckStrip.close)
assert(not strip() and B.groupCheckDismissed)
""")

test('Closing Details only returns to fresh confirmed gaps', PARTY + """
noConsumables()
B:GroupCheckRosterChanged(); advance(4.1)
B.groupCheckStrip.details.scripts.OnClick(B.groupCheckStrip.details)
coverAll(); UnitIsVisible=function(u) return u~='party2' end
B.coverageFrame.close.scripts.OnClick(B.coverageFrame.close)
assert(not strip() and not B.coverageFrame:IsShown())
UnitIsVisible=function() return true end
auras.party1={}; B:InvalidateAura()
B:UpdateGroupCheckStrip(); assert(strip())
B.groupCheckStrip.details.scripts.OnClick(B.groupCheckStrip.details)
coverAll()
B:ToggleGroupCheck()
assert(not strip() and not B.coverageFrame:IsShown())
""")

test('Details returns a manually opened ready-check strip even with auto display off', PARTY + """
noConsumables(); B.db.helperCoverage=false
B.db.groupCheckReadyCheck=true; UnitIsGroupLeader=function() return true end
B.groupCheckEvents.scripts.OnEvent(nil,'READY_CHECK'); assert(strip())
B.groupCheckStrip.details.scripts.OnClick(B.groupCheckStrip.details)
assert(B.coverageFrame:IsShown() and not strip())
B:ToggleGroupCheck(); assert(strip() and B.groupCheckStrip.forced)
B.groupCheckStrip.details.scripts.OnClick(B.groupCheckStrip.details)
coverAll(); B.coverageFrame.close.scripts.OnClick(B.coverageFrame.close)
assert(not strip())
""")

test('Strip report posts to party chat, once per ten seconds', PARTY + """
noConsumables()
local sent={}
SendChatMessage=function(message,channel) sent[#sent+1]={message,channel} end
B:GroupCheckRosterChanged(); advance(4.1)
B.groupCheckStrip.report.scripts.OnClick(B.groupCheckStrip.report)
assert(#sent==3 and sent[1][2]=='PARTY' and sent[1][1]:find('[BuffTap] Missing',1,true)==1)
B.groupCheckStrip.report.scripts.OnClick(B.groupCheckStrip.report); assert(#sent==3)
""")

test('Combat hides the strip and it returns after combat', PARTY + """
noConsumables()
B:GroupCheckRosterChanged(); advance(4.1); assert(strip())
combat=true; B.groupCheckEvents.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED'); assert(not strip())
combat=false; B.groupCheckEvents.scripts.OnEvent(nil,'PLAYER_REGEN_ENABLED'); advance(4.1); assert(strip())
""")

test('Strip respects the automatic setting and raids-only choice', PARTY + """
noConsumables()
B.db.helperCoverage=false; B:GroupCheckRosterChanged(); advance(4.1); assert(not strip())
B.db.helperCoverage=true; B.db.groupCheckAuto='raid'; B:GroupCheckRosterChanged(); advance(4.1); assert(not strip())
""")

test('Ready check with nothing missing prints one line instead of opening anything', PARTY + """
noConsumables(); coverAll()
B.db.groupCheckReadyCheck=true; UnitIsGroupLeader=function() return true end
local before=#prints
B.groupCheckEvents.scripts.OnEvent(nil,'READY_CHECK')
assert(not strip() and not (B.coverageFrame and B.coverageFrame:IsShown()))
assert(#prints==before+1 and prints[#prints]:find('3 of 3',1,true))
""")

test('Ready check shows the strip even with automatic display off', PARTY + """
noConsumables(); B.db.helperCoverage=false
B.db.groupCheckReadyCheck=true; UnitIsGroupLeader=function() return true end
B.groupCheckEvents.scripts.OnEvent(nil,'READY_CHECK'); assert(strip())
advance(3.1); assert(strip(),'stays while gaps remain')
""")

test('Samples are beta only: strip and window previews print locally', PARTY + """
IsInGroup=function() return false end; GetNumSubgroupMembers=function() return 0 end
local sent={}
SendChatMessage=function(message,channel) sent[#sent+1]={message,channel} end
B.version='1.34.0'
assert(not B:PreviewGroupCheckStrip('raid') and not strip())
assert(not B:OpenGroupCheck() and not (B.coverageFrame and B.coverageFrame:IsShown()))
B.version='1.34.0-beta1'
assert(B:PreviewGroupCheckStrip('raid') and strip() and B.groupCheckStrip.preview=='raid')
assert(B.groupCheckStrip.report:GetText()==B:Text('Preview report'))
local before=#prints
B.groupCheckStrip.report.scripts.OnClick(B.groupCheckStrip.report)
assert(#sent==0 and #prints>before and prints[before+1]:find(B:Text('Preview, not sent:'),1,true))
-- Details from a sample strip opens the same sample in the full window.
B.groupCheckStrip.details.scripts.OnClick(B.groupCheckStrip.details)
local f=B.coverageFrame; assert(f:IsShown() and f.preview=='raid' and #f.players==40 and not strip())
assert(f.samples.party:IsShown() and f.samples.raid:IsShown())
f.samples.party.scripts.OnClick(f.samples.party); assert(f.preview=='party' and #f.players==5)
f.close.scripts.OnClick(f.close)
assert(strip() and B.groupCheckStrip.preview=='party' and not f:IsShown())
-- The sample strip is not replaced by real checks.
B:UpdateCoverageDisplay(true); advance(4.1); assert(strip() and B.groupCheckStrip.preview=='party')
""")

test('/bt check sample raid previews the strip in a beta', PARTY + """
B.version='1.34.0-beta1'
SlashCmdList.BUFFTAP('check sample raid'); assert(strip() and B.groupCheckStrip.preview=='raid')
B.groupCheckStrip:Hide()
SlashCmdList.BUFFTAP('check'); assert(B.coverageFrame:IsShown() and not strip())
""")

test('Full window says everyone is covered only when every player was checked', PARTY + """
noConsumables(); coverAll()
B:OpenGroupCheck(); local f=B.coverageFrame
assert(f.status:IsShown() and f.status:GetText()==B:Text('Everyone is covered.') and f.statusKind=='covered')
assert(f.footer:GetText()==B:Text('Everyone is covered.'))
UnitIsVisible=function(u) return u~='party2' end
B:RefreshGroupCheck()
local text=f.status:GetText()
assert(f.statusKind=='unchecked' and text:find(B:Text('No gaps found, but not everyone could be checked.'),1,true) and text:find('Lyra',1,true))
assert(text~=B:Text('Everyone is covered.') and f.footer:GetText()~=B:Text('Everyone is covered.'))
""")

test('Window names unchecked players even when others have gaps', PARTY + """
noConsumables()
UnitIsVisible=function(u) return u~='party2' end
B:OpenGroupCheck(); local f=B.coverageFrame
assert(f.statusKind=='unchecked' and f.status:GetText():find('Lyra',1,true) and not f.status:GetText():find(B:Text('No gaps found'),1,true))
""")

test('Strip never claims covered while someone could not be checked', PARTY + """
noConsumables()
B:GroupCheckRosterChanged(); advance(4.1); assert(strip())
coverAll(); UnitIsVisible=function(u) return u~='party2' end
advance(3.1); advance(2.1)
local s=B.groupCheckStrip
assert(strip(),'a'); assert(not s.covered:IsShown(),'b'); assert(s.label:GetText()==B:Text('No gaps found'),'c '..tostring(s.label:GetText()))
local k=chipKeys(); assert(k.unchecked and k.unchecked.count:GetText()=='1' and not s.report:IsEnabled())
local lines={}; local add=GameTooltip.AddLine; GameTooltip.AddLine=function(_,t) lines[#lines+1]=t end
k.unchecked.scripts.OnEnter(k.unchecked); GameTooltip.AddLine=add
assert(table.concat(lines,'|'):find('Lyra',1,true))
k.unchecked.scripts.OnClick(k.unchecked,'RightButton'); assert(B:GroupCheckChecks().food~=nil)
-- Once everyone can be checked and is covered, it says so and hides.
UnitIsVisible=function() return true end; advance(1)
assert(strip(),'still shown'); assert(s.covered:IsShown(),'covered text '..tostring(s.label:GetText())..' '..tostring(#(s.players or {}))); advance(2.1); assert(not strip())
""")

test('Ready check never reports covered while someone could not be checked', PARTY + """
noConsumables(); coverAll()
UnitIsVisible=function(u) return u~='party2' end
B.db.groupCheckReadyCheck=true; UnitIsGroupLeader=function() return true end
local before=#prints
B.groupCheckEvents.scripts.OnEvent(nil,'READY_CHECK')
assert(strip() and chipKeys().unchecked and #prints==before)
""")

test('Raid tooltips list missing players by subgroup, one line per group', PARTY + """
B.version='1.34.0-beta4'; B:SetGroupCheckCheck('flask',true)
B:PreviewGroupCheckStrip('raid')
local lines={}; local add=GameTooltip.AddLine; GameTooltip.AddLine=function(_,t) lines[#lines+1]=t end
local k=chipKeys(); k.flask.scripts.OnEnter(k.flask); GameTooltip.AddLine=add
local groupLines=0
for _,t in ipairs(lines) do if t:find('G%d|r') then groupLines=groupLines+1 end end
assert(groupLines>0 and groupLines<=8 and #k.flask.gap.entries>groupLines, table.concat(lines,' / '))
""")

test('Strip reopens where it was moved, and Reset position puts it back', RECORD + PARTY + """
noConsumables()
B.db.groupCheckStripX,B.db.groupCheckStripY=-300,120
B:GroupCheckRosterChanged(); advance(4.1)
local s=B.groupCheckStrip
local function point() local p=s.__draw.points[#s.__draw.points]; return p[#p-1],p[#p] end
local x,y=point(); assert(x==-300 and y==120, tostring(x)..','..tostring(y))
s:Hide(); B:GroupCheckRosterChanged(); advance(4.1)
x,y=point(); assert(x==-300 and y==120,'same place after reappearing')
B:ResetGroupCheckPosition()
assert(B.db.groupCheckStripX==nil and B.db.groupCheckStripY==nil)
x,y=point(); assert(x==0 and y==250)
""")

test('Strip comes back by itself when a buff drops later, with no group or zone change', PARTY + """
noConsumables(); coverAll()
B:GroupCheckRosterChanged(); advance(4.1); assert(not strip())
-- Someone's buffs wear off while the group stands around: no roster, zone or combat event.
auras.party1=nil; B:InvalidateAura('party1')
advance(10.1); assert(strip() and chipKeys().fort, 'idle check brings the strip back')
-- Dismissed stays dismissed until the group changes.
B.groupCheckStrip.close.scripts.OnClick(B.groupCheckStrip.close)
advance(20.2); assert(not strip())
-- In combat nothing appears.
B.groupCheckDismissed=nil; combat=true; advance(20.2); assert(not strip())
""")

test('Ordinary refresh passes cost no roster calls while Group check is closed', PARTY + """
local calls=0
local old=IsInRaid; IsInRaid=function() calls=calls+1; return old() end
B:UpdateCoverageDisplay(); assert(calls==0)
IsInRaid=old
""")

test('Closing live Group check dismisses the strip, and closing a preview does not', PARTY+"""
assert(B:OpenGroupCheck()); local f=B.coverageFrame
f.close.scripts.OnClick(f.close); B:GroupCheckRosterChanged(); advance(4.2)
assert(B.groupCheckDismissed and B.groupCheckDismissedRoster==B:GroupCheckRosterSignature() and not strip())
B.groupCheckDismissed=nil; B.groupCheckDismissedRoster=nil; B.version='1.34.3-beta2'
assert(B:OpenGroupCheck('party')); f.close.scripts.OnClick(f.close)
assert(not B.groupCheckDismissed)
""")

test('Group check everywhere updates outdoors immediately and disabling hides the strip', PARTY+"""
IsInInstance=function() return false,'none' end
B:Options(); local c=B.options.groupCheckEverywhere
B:UpdateGroupCheckStrip(); assert(strip() and not chipKeys().food)
c:SetChecked(true); c.scripts.OnClick(c); assert(strip() and chipKeys().food)
c:SetChecked(false); c.scripts.OnClick(c); assert(not chipKeys().food)
B:ScheduleGroupCheckStrip(); B.db.enabled=false; refresh()
assert(not strip() and not B.timers['group-check-strip'] and not B.timers['group-check-idle'])
B.db.enabled=true; refresh(); advance(4.2); assert(strip())
""")
