# 1.37.1: small cards can have a style of their own, and Minimal ones match a painted large card.
from test_bufftap import test
from test_cards_1370 import STILL,START

ROWS=STILL+"""
local food={key='f',scene='Food',icon=1,title='Food',count='×20',upcoming=true}
local function mixed(large,small) B.db.cardFrame=large; B.db.cardRowFrame=small; B:NormalizeCards(); cards(); B.cardUpcoming={food}; B:SyncCards(); return live.main,live.rows[1] end
local function hex(r,g,b) return string.format('%02x%02x%02x',math.floor(r*255+.5),math.floor(g*255+.5),math.floor(b*255+.5)) end
"""

test('Small cards follow the large card unless they are given a style',ROWS+"""
assert(B.db.cardRowFrame=='same' and B.db.cardRowColor=='')
for _,key in ipairs(B.CardFrameOrder) do B.db.cardFrame=key; assert(B:CardFrame(nil,'Row')==B:CardFrame(nil,'Main') and B:CardTint('Row')==nil,key) end
local m,r=mixed('forever','same'); assert(not m.mini and not r.mini); m,r=mixed('minimal','same'); assert(m.mini and r.mini)
B.db.cardRowFrame='nonsense'; B:NormalizeCards(); assert(B.db.cardRowFrame=='same'); B.db.cardRowFrame=nil; B:NormalizeCards(); assert(B.db.cardRowFrame=='same')
""")
test('A painted large card can have Minimal small cards in its colors',ROWS+"""
for _,key in ipairs(B.CardFrameOrder) do if key~='minimal' and key~='class' then
 local m,r=mixed(key,'minimal'); assert(m and r and not m.mini and r.mini,key); local tint=B.CardTints[B.CardFrames[key][1]]
 assert(tint and hex(B:CardColor('Row'))==tint[1] and hex(B:CardAccent('Row'))==tint[2],key); assert(B:CardColor('Main')==nil)
end end
local m,r=mixed('warlock','minimal'); local fill; r.box.SetFill=function(_,...) fill=hex(...) end; B.db.cardFrame='druid'; refresh(); assert(fill==B.CardTints.Druid[1],tostring(fill)); assert(r.bar:IsShown())
mixed('class','minimal'); assert(hex(B:CardColor('Row'))==B.CardTints[B:CardFrame(nil,'Main')[1]][1])
""")
test('Minimal large with painted small cards works the other way round',ROWS+"""
local m,r=mixed('minimal','rogue'); assert(m.mini and not r.mini and B:CardTint('Row')==nil); assert(B:CardFrame(nil,'Row')[1]=='Rogue')
B.db.cardScale=.4; B.db.cardWidth=.5; B:NormalizeCards(); assert(B.db.cardScale==.6 and B.db.cardWidth==1,'painted small cards keep their detail'); mixed('minimal','minimal'); B.db.cardScale=.4; B:NormalizeCards(); assert(B.db.cardScale==.4)
""")
test('Each size keeps its own text look',ROWS+"""
local seen={}; local m,r=mixed('forever','minimal'); assert(B.db.cardOutline=='outline')
for c,name in pairs({[m]='m',[r]='r'}) do local set=c.title.SetFont; c.title.SetFont=function(x,p,s,f) seen[name]={p,f}; return set(x,p,s,f) end; c.wordKey=nil end
B:SyncCards(); assert(seen.m[2]=='OUTLINE' and seen.r[2]=='',tostring(seen.r[2])); assert(seen.r[1]==B:OptionsFontPath())
B.db.cardOutline='thick'; B:SyncCards(); assert(seen.m[2]=='THICKOUTLINE' and seen.r[2]=='THICKOUTLINE')
""")
test('Clicks stay under small cards of another style',ROWS+"""
local pairs_={{'bufftap','minimal'},{'minimal','rogue'}}
for _,p in ipairs(pairs_) do for _,side in ipairs({'left','center','right'}) do for _,large in ipairs({true,false}) do
 B.db.cardLarge=large; B.db.cardAlign=side; mixed(p[1],p[2]); local scale,n=B:CardScale(),0; local k=(B:CardFrame(nil,'Row').kinds or B.CardKinds).Row; local mw,mh=(k.w-k.bodyW)*k.unit,(k.h-k.bodyH)*k.unit -- the art has a clear margin around the card
 for _,c in ipairs(live.rows) do local b=c.entry.button; if b then n=n+1; local x,y=at(b)
  assert(b.mouse==true and math.abs(b.width-(c.width-mw)*scale)<.01 and math.abs(b.height-(c.height-mh)*scale)<.01 and math.abs(x-c.x)<.01 and math.abs(y-c.y)<.01,p[1]..side) end end
 assert(n>0,'something to click'); assert(math.abs(live.rows[1].height-k.h*k.unit)<.01)
end end end
""")
test('Small cards only use the small style',ROWS+"""
B.db.cardLarge=false; mixed('priest','minimal'); assert(live.main==nil and live.rows[1].mini and live.rows[1].entry.button==B.button); local x,y=at(B.button); assert(math.abs(B.button.height-live.rows[1].height*B:CardScale())<.01)
""")
test('A small card rises into a large one of another style',ROWS.replace("B.db.cardMotion='off'","B.db.cardMotion='full'")+"""
local function run(s) for i=1,s*50 do advance(.02); local f=B.cardDriver.scripts.OnUpdate; if f then f(B.cardDriver,.02) end end end
mixed('mage','minimal'); run(2); local r=live.rows[1]; local from=r.y; assert(#moves==0 and r.mini); r.key=live.main.key; live.main.key='used'; live.signature=nil; B.cardUpcoming={}; B:SyncCards()
local up,out; for _,m in ipairs(moves) do if m.card==live.main then up=m elseif m.card==r then out=m end end
assert(up and up.fy==from and up.gleam,'the painted card starts where the small one was'); assert(out and out.gone and out.words and out.y==up.y,'the small one rides along'); assert(not live.main.mini)
run(2); assert(#moves==0,'settled'); assert(live.main.a==B.db.cardOpacity and live.main:IsShown(),'fully drawn'); assert(B.button.mouse==true)
""")
test('The background color belongs to the Minimal cards on screen',ROWS+"""
local info; ColorPickerFrame={SetupColorPickerAndShow=function(s,i) info=i; s.swatchFunc=i.swatchFunc; s.hidden=nil end,GetColorRGB=function() return 0,.5,1 end,Hide=function(s) s.hidden=true end}
cards(); B.db.cardColor='445566'; B:Options(); B.options.selectTab(8); B:SetAppearanceView('cards'); local o=B.options.cards
assert(not o.cardColor:IsShown() and not o.cardHeight:IsShown() and B:CardColorKey()==nil); info=nil; B:OpenCardColor(); assert(info==nil,'nothing to color')
B:CardSetting('cardRowFrame','minimal'); assert(o.cardColor:IsShown() and o.cardHeight:IsShown() and o.cardScale:IsShown() and not o.miniScale:IsShown() and o.cardScenes:IsShown())
B:OpenCardColor(); info.swatchFunc(); assert(B.db.cardRowColor=='0080ff' and B.db.cardColor=='445566'); assert(hex(B:CardColor('Row'))=='0080ff'); info.cancelFunc(); assert(B.db.cardRowColor=='' and hex(B:CardColor('Row'))==B.CardTints.BuffTap[1])
B:OpenCardColor(); local old=info; B:CardSetting('cardRowFrame','same'); assert(ColorPickerFrame.hidden); old.swatchFunc(); assert(B.db.cardRowColor=='')
B:CardSetting('cardRowFrame','minimal'); B:CardSetting('cardRowColor','123456'); o.colorReset.scripts.OnClick(o.colorReset); assert(B.db.cardRowColor=='' and B.db.cardColor=='445566')
B:CardSetting('cardRowColor','123456'); B:CardSetting('cardFrame','minimal'); assert(hex(B:CardColor('Row'))=='445566','one Minimal look, one color'); assert(o.miniScale:IsShown() and not o.cardScenes:IsShown())
o.cardColor.scripts.OnEnter(o.cardColor); assert(o.cardRowFrame:GetText()=='Minimal')
""")
test('The new choices travel with profiles and reset with the look',ROWS+"""
local reset; local confirm=B.OptionsTheme.Confirm; B.OptionsTheme.Confirm=function(c) if c:GetText()==B:Text('Reset look & position') then reset=c end; return confirm(c) end
cards(); B.db.cardRowFrame='minimal'; B.db.cardRowColor='123456'; local text=B:ExportSettings(); B.db.cardRowFrame='same'; B.db.cardRowColor=''; assert(B:ImportSettings(text)); assert(B.db.cardRowFrame=='minimal' and B.db.cardRowColor=='123456')
B:Options(); assert(reset); reset.scripts.OnClick(reset); assert(B.db.cardRowFrame=='minimal','asks first'); reset.scripts.OnClick(reset); assert(B.db.cardRowFrame=='same' and B.db.cardRowColor=='')
""")
test('A one-style sample ignores the small card style',ROWS+"""
cards(); B.db.cardRowFrame='minimal'; local p=CreateFrame('Frame'); B:CardPreview(p,.9,'forever',2); assert(not p.cardPreview.rows[1].mini and not p.cardPreview.main.mini); B:CardPreview(p,.9,nil,2); assert(p.cardPreview.rows[1].mini and not p.cardPreview.main.mini)
""")

test('Only an all-Minimal stack changes the outline by itself',ROWS+"""
cards(); local d=B.db; B:CardSetting('cardRowFrame','rogue'); B:CardSetting('cardFrame','minimal'); assert(d.cardOutline=='outline','painted small cards keep theirs')
B:CardSetting('cardRowFrame','minimal'); assert(d.cardOutline=='none'); B:CardSetting('cardFrame','forever'); assert(d.cardOutline=='outline')
B:CardSetting('cardOutline','none'); B:CardSetting('cardFrame','druid'); B:CardSetting('cardRowFrame','same'); B:CardSetting('cardRowFrame','minimal'); assert(d.cardOutline=='none','a chosen none stays')
B:CardSetting('cardRowFrame','same'); B:CardSetting('cardOutline','outline'); B:CardSetting('cardFrame','minimal'); assert(d.cardOutline=='none'); B:CardSetting('cardFrame','bufftap'); assert(d.cardOutline=='outline')
""")
test('The matched border can always be seen, and the highlight goes further',ROWS+"""
local function lin(v) return v<=.04045 and v/12.92 or ((v+.055)/1.055)^2.4 end
local function lum(r,g,b) return .2126*lin(r)+.7152*lin(g)+.0722*lin(b) end
local function ratio(a,b) return (math.max(a,b)+.05)/(math.min(a,b)+.05) end
for key in pairs(B.CardFrames) do local tint=B.CardTints[B.CardFrames[key][1]]; if tint then for _,back in ipairs({'',tint[2],'757575','ffffff','000000'}) do
 B.db.cardRowColor=back; local _,r=mixed(key,'minimal'); local edge; r.box.SetBorder=function(_,...) edge={...} end; local x,y,z=B:CardColor('Row')
 local function seen() local a=edge[4]; return ratio(lum(x+(edge[1]-x)*a,y+(edge[2]-y)*a,z+(edge[3]-z)*a),lum(x,y,z)) end
 r.artKey=nil; B:SyncCards(); assert(edge and seen()>=3,key..back..':'..tostring(edge and seen())); local rest=seen(); local before=table.concat(edge,',')
 local b=r.entry.button; if b and b.scripts.OnEnter then b.scripts.OnEnter(b); assert(table.concat(edge,',')~=before and seen()>=rest-.01,key..back..' highlight '..seen()..' '..rest); b.scripts.OnLeave(b); assert(table.concat(edge,',')==before) end
 r.box.SetBorder=nil
end end end
""")
test('The default font is named for the cards on screen',ROWS+"""
local face=B:NearbyFonts('default')[1].name; local function named() B:UpdateCardOptions(); return B.options.cards.cardFont:GetText() end
cards(); B:Options(); B.options.selectTab(8); B:SetAppearanceView('cards'); assert(named()==face)
B:CardSetting('cardRowFrame','minimal'); assert(named()=='Style default'); B:CardSetting('cardLarge',false); assert(named()=='BuffTap'); B:CardSetting('cardRowFrame','rogue'); B:CardSetting('cardFrame','minimal'); assert(named()==face); B:CardSetting('cardLarge',true); assert(named()=='Style default')
""")
