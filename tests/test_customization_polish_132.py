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
