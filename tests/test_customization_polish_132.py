from test_bufftap import test, ROOT
RECORD=(ROOT/'tests/nearby_preview_record.lua').read_text(encoding='utf-8-sig')
# 1.32 b9t: the Customization panes keep their last control inside its card and the page tidy.
test('Reminder Effect cards keep their last control inside the card',RECORD+"""
local B=BuffTap; B:Options(); local f=B.options
local function bottom(c) return -c.__draw.points[1][3]+c:GetHeight() end
-- Buff Effect card: y -436, height 190, so it ends at 626.
assert(bottom(f.effectOnce)<=620 and f.effectOnce.__draw.points[1][3]<=-580)
-- Camping and Supplies Effect cards: y -318, height 146, so they end at 464.
for _,c in ipairs({f.campingSpeed,f.supplySpeed}) do assert(bottom(c)<=454) end
for _,c in ipairs({f.campingEffect,f.supplyEffect}) do assert(c.__draw.points[1][3]<=-352) end
-- The Text card ends level with the Effect card on Camping and Supplies.
for _,c in ipairs({f.campingTextColor,f.supplyTextColor}) do assert(bottom(c)<=454) end
""")
test('Camping and Supplies share one action row across both columns',RECORD+"""
local B=BuffTap; B:Options(); local f=B.options
assert(f.overlayLayers.campOnTop.__draw.points[1][2]==458 and f.overlayLayers.supplyOnTop.__draw.points[1][2]==458)
assert(f.overlayLayers.campOnTop.__draw.points[1][3]>=-498 and f.overlayLayers.campOnTop.__draw.points[1][3]<=-495)
assert(B.optionsPreviews.camp:GetHeight()==200 and B.optionsPreviews.supply:GetHeight()==200)
""")
test('Reset all settings sits on Diagnostics beside Run initial setup',RECORD+"""
local B=BuffTap; B:Options(); local f=B.options
assert(f.resetAllButton:GetParent()==f.classSetup:GetParent())
assert(f.resetAllButton.__draw.points[1][3]==f.classSetup.__draw.points[1][3])
assert(f.resetConfirm:GetParent()==f.classSetup:GetParent() and not f.resetConfirm.shown)
""")
test('Custom colour controls show only for the Custom accent',RECORD+"""
local B=BuffTap; B:Options(); local f=B.options
B.db.optionsAccentMode='class'; B:UpdateRefinedOptions()
assert(not f.accentHex:IsShown() and not f.accentPick:IsShown() and f.accentSwatchText:GetText():match('^#%x%x%x%x%x%x$'))
B.db.optionsAccentMode='custom'; B:UpdateRefinedOptions()
assert(f.accentHex:IsShown() and f.accentPick:IsShown() and f.accentSwatchText:GetText():find('Active accent',1,true))
""")
test('Patch notes list ends above the recent-updates note',RECORD+"""
local B=BuffTap; B:Options(); local f=B.options
assert(f.patchScroll and f.patchNote)
local point,relative,anchor,_,gap=f.patchScroll:GetPoint(2)
assert(point=='BOTTOMRIGHT' and relative==f.patchNote and anchor=='TOPRIGHT' and gap>=12)
""")
test('Reminder side placement anchors visible labels and clears the space below', """local B=BuffTap
local b=B.button
b.nameLabel.SetPoint=function(_,...) b.namePoint={...} end
b.label.SetPoint=function(_,...) b.recipientPoint={...} end
B.db.showBuffName=true; B.db.showTargetName=true
for _,position in ipairs({'left','right'}) do
  B.db.labelPosition=position; B:ApplyReminderStyle(b)
  local point=position=='left' and 'RIGHT' or 'LEFT'
  local edge=position=='left' and 'LEFT' or 'RIGHT'
  assert(b.namePoint[1]=='BOTTOM'..point and b.namePoint[3]==edge and b.namePoint[5]==2)
  assert(b.recipientPoint[1]=='TOP'..point and b.recipientPoint[3]==edge and b.recipientPoint[5]==-2)
  assert(B:ReminderLabelsBelow()==0)
end
B.db.labelPosition='right'; B.db.showBuffName=false; B:ApplyReminderStyle(b)
assert(b.recipientPoint[1]=='LEFT' and b.recipientPoint[3]=='RIGHT' and b.recipientPoint[5]==0)
B.db.labelPosition='split'; B:ApplyReminderStyle(b)
assert(b.recipientPoint[1]=='TOP' and B:ReminderLabelsBelow()>0)
""")
test('Recipient-only side previews mirror equal gaps and fit the visible text',RECORD+"""local B=BuffTap; B:Options()
B.options.activeTab=8; B.options.appearanceView='buff'; B.options:Show()
B.db.showBuffName=false; B.db.showTargetName=true; B.db.labelGap=5
local preview=B.optionsPreviews.buff
local icon=preview.icon
for _,position in ipairs({'left','right'}) do
  B.db.labelPosition=position; B:UpdateOptionsPreviews()
  local width=icon.recipient.__draw.w
  local _,_,_,x=icon:GetPoint(1)
  local _,relative,edge,gap,y=icon.recipient:GetPoint(1)
  assert(width==math.ceil(icon.recipient:GetStringWidth())+2)
  assert(relative==icon and y==0)
  local left=position=='left'
  assert(edge==(left and 'LEFT' or 'RIGHT') and gap==(left and -5 or 5))
  assert(x==(width+5)/2*(left and 1 or -1))
end
""")

DEMO="""
local B=BuffTap; B:Options(); B.options.selectTab(8); B:SetAppearanceView('buff')
local d=B.db; d.showReminder=true; d.showSwipe=true; d.showTimer=true
d.effectStyle='pulse'; d.effectSpeed='normal'; d.effectOnce=true; d.effectUrgency=true
local action=B.action; local key=B.button.buffTapEffectKey; local once=B.timers['effect-once']; local alert=B.timers['effect-urgency']
B:UpdateOptionsPreviews(); local i=B.optionsPreviews.buff.icon; local tick=i.scripts.OnUpdate
"""
test('Preview loops swipe, urgency and settle without touching live timers',DEMO+"""
assert(i.timer.text=='8s' and i.swipe.shown and not i.demoSettled)
tick(i,3); assert(i.demoSettled and not i.demoUrgency and i.timer.text=='5s')
tick(i,1); assert(i.demoUrgency=='amber' and i.buffTapEffectKey:find('amber'))
tick(i,4); assert(i.demoUrgency=='red' and not i.swipe.shown)
tick(i,2); assert(not i.demoSettled and not i.demoUrgency and i.swipe.shown and i.timer.text=='8s')
assert(key==B.button.buffTapEffectKey and B.action==action and once==B.timers['effect-once'] and alert==B.timers['effect-urgency'])
""")
test('Preview restarts on effect edits and shuts down when hidden',DEMO+"""
tick(i,6); B:UpdateOptionsPreviews(); assert(i.timer.text=='2s')
d.showSwipe=false; d.effectStyle='shine'; d.effectSpeed='fast'; d.effectUrgency=false; B:UpdateOptionsPreviews()
assert(i.timer.text=='8s' and not i.swipe.shown and i.buffTapEffectKey:find('shine'))
tick(i,2); assert(i.demoSettled); tick(i,6); assert(not i.buffTapEffectKey:find('red'))
d.optionsReduceMotion=true; B:UpdateOptionsPreviews(); assert(i.buffTapEffectKey:find('soft'))
d.showReminder=false; B:UpdateOptionsPreviews(); assert(not i.scripts.OnUpdate and not i.glow.shown)
""")
test('Camping countdown and Supplies glow follow the selected pane only',DEMO+"""
d.campTrackBenefits=true; d.campShowCountdown=true; d.campEffectStyle='pulse'; d.supplyEffectStyle='soft'
B:SetAppearanceView('camp'); local c=B.optionsPreviews.camp.icon
assert(not i.scripts.OnUpdate and not i.swipe.shown and c.time.text:find('45'))
c.scripts.OnUpdate(c,1); assert(c.time.text:find('44') and c.buffTapEffectKey:find('pulse'))
B:SetAppearanceView('supply'); local s=B.optionsPreviews.supply.icon
assert(not c.scripts.OnUpdate and not c.glow.shown and s.buffTapEffectKey:find('soft'))
B:StopOptionsPreviews(); assert(not s.glow.shown)
""")
