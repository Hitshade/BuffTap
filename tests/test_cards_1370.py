# Cards reminder style: one switch, cards that only draw, and icons that come back unchanged.
import re,struct
from test_bufftap import test,ADDON

test('Binding coordinates and minimap preview follow the active reminder style',"""
local B=BuffTap
B.db.reminderStyle='cards'; B.db.cardX=120; B.db.cardY=145; B.db.x=-100; B.db.y=-150
B:Options(); B.options.selectTab(8); B:SetAppearanceView('binding')
local x,y=B.options.xEdit,B.options.yEdit
assert(x:GetText()=='120' and y:GetText()=='145')
x:SetText('51'); x.scripts.OnEnterPressed(x); y:SetText('67'); y.scripts.OnEnterPressed(y)
assert(B.db.x==-100 and B.db.y==-150 and B.db.cardX==51 and B.db.cardY==67)
B:PreviewAppearance(); local p=B.appearancePreview; assert(p:IsShown() and p.cardPreview)
p.scripts.OnMouseDown(p); assert(not p:IsShown())
B:SetReminderStyle('icons'); B:SetAppearanceView('binding'); B:PreviewAppearance()
assert(x:GetText()=='-100' and y:GetText()=='-150' and B.appearancePreview.icon and not p:IsShown())
""")

START=r"""
local B=BuffTap; local moved={}
-- Records where things are put, and refuses text on a font string without a font, like the game does.
local function record(f)
 if rawget(f,'recorded') then return f end; rawset(f,'recorded',true)
 local point=f.SetPoint; f.SetPoint=function(s,...) moved[s]={...}; return point(s,...) end
 local strings=f.CreateFontString
 f.CreateFontString=function(s,name,layer,template) local v=strings(s,name,layer,template)
  if not template then v.SetFontObject=function(x,o) x.font=o end
   v.SetFont=function(x,p,size,flags) x.font=p; x.fontSize=size; return true end
   v.SetAlpha=function(x,a) x.alpha=a end
   v.SetText=function(x,t) assert(rawget(x,'font'),'text set before a font'); x.text=t end
   v.GetStringWidth=function(x) return #tostring(rawget(x,'text') or '')*(rawget(x,'fontSize') or 10)*.55 end
  end
  return v end
 f.EnableMouse=function(s,v) s.mouse=v end; f.SetAlpha=function(s,a) s.alpha=a end; f.SetScale=function(s,v) s.scaled=v end
 return f
end
local create=CreateFrame; CreateFrame=function(...) return record(create(...)) end
record(B.button)
local live,moves,pool=B:CardsState()
local function cards() B:SetReminderStyle('cards') end
local function at(f) local p=moved[f]; return p[4],p[5] end
local function snapshot(f) local x,y=at(f); return table.concat({f.width,f.height,x,y,f.alpha or 1},'|') end
"""
# Moves finish at once unless a test is about motion.
import ast
from pathlib import Path as _P
# The weapon fixture, read without running that module's own tests.
MODERN=next(ast.literal_eval(n.value) for n in ast.parse((_P(__file__).parent/'test_weapons.py').read_text(encoding='utf-8')).body if isinstance(n,ast.Assign) and getattr(n.targets[0],'id','')=='modern')
STILL=START+"B.db.cardMotion='off'\n"

test('Cards are off by default and icons stay as they were',STILL+"assert(B.db.reminderStyle=='icons' and not B:CardsOn()); refresh(); assert(B.button:IsShown() and live.main==nil and B.db.cardX==nil); assert(B:BuffQueueEnabled()==false)")

test('Cards draw the main reminder and lay the real button invisibly under it',STILL+"""
cards(); local c=live.main; assert(c and c:IsShown() and c.title.text=='Mark of the Wild',c and c.title.text)
assert(B.button:IsShown() and B.button.alpha==0,'button hidden from view only'); assert(B.button.attrs.type1=='spell','payload'); assert(bindings.MOUSEWHEELDOWN,'binding')
local w,h=B:CardFootprint(); assert(B.button.width==w and B.button.height==h and w>300 and h<70,w..'x'..h)
local x,y=at(B.button); assert(x==B.db.x and y==B.db.y,x..','..y); local cx,cy=at(c); assert(math.abs(cx*c.scaled-x)<.01 and math.abs(cy*c.scaled-y)<.01,cx..','..cy)
""")

test('Switching to Cards and back restores every icon setting, size and place',STILL+"""
B.db.size=70; B.db.x=33; B.db.y=-90; B.db.opacity=.8; B.db.buffQueue=false; B.appearance=nil; refresh()
local before=snapshot(B.button); local saved={}; for k,v in pairs(B.db) do if type(v)~='table' then saved[k]=v end end
cards(); assert(snapshot(B.button)~=before); B.db.cardX=200; B.db.cardY=10; refresh(); assert(at(B.button)==200)
assert(B:SetReminderStyle('icons')); assert(snapshot(B.button)==before,snapshot(B.button)..' was '..before); assert(live.main==nil and #live.rows==0)
for k,v in pairs(saved) do assert(B.db[k]==v,k) end
cards(); assert(B.db.cardX==200,'card place is kept too')
""")

test('The switch is refused in combat',STILL+"combat=true; assert(B:SetReminderStyle('cards')==false and B.db.reminderStyle=='icons'); combat=false")

test('Both styles choose the same action, payload and binding',STILL+"""
local function state() refresh(); local a=B.button.attrs; return table.concat({tostring(B.action.key),tostring(a.type1),tostring(a.spell),tostring(a.unit),tostring(bindings.MOUSEWHEELDOWN)},'|') end
local icons=state(); cards(); assert(state()==icons); B.db.cardRows=0; assert(state()==icons); B.db.cardRows=5; assert(state()==icons)
""")

test('What is next lines up as small cards even with the icon queue off, and every click still checks',STILL+"""
B.db.buffQueue=false; cards(); assert(#live.rows>=1,'rows'); local q=B.queueButtons[1]; assert(q:IsShown() and q.alpha==0 and q.action)
assert(live.rows[1].title.text==q.action.name); local mx,my=at(B.button); local x,y=at(q); assert(x==mx and y<my-30,y); assert(q.width>150 and q.height<40)
assert(live.main.key~=live.rows[1].key); assert(B:ValidateQueueClick(q)); assert(B.db.buffQueue==false)
B.db.cardAlign='left'; B.db.cardGrow='above'; refresh(); x,y=at(q); assert(x<mx and y>my)
B.db.cardRows=0; refresh(); assert(#live.rows==0 and not q:IsShown())
""")

test('Rows past the limit are counted and cannot be clicked',STILL+"""
UnitInVehicle=function() return false end; B.db.consumablesEnabled=true
for _,key in ipairs({'food','flask'}) do local f=B:ConsumableFamily(key); B.db.consumableFamilies[key]=true; B.db.consumableModes[key]='manual'; stock(f.items[1].id,f.items[1].useSpell) end
cards(); B.db.cardRows=1; B:InvalidateConsumables(); refresh(); assert(#live.rows==1 and live.more and live.more:IsShown(),'more')
local off=0; for _,b in ipairs(B.manualConsumableButtons) do if b.entry and b.mouse==false then off=off+1 end end; assert(off>=1,'no mouse without a card'); assert(#live.more.names>=1)
local text=live.more.text.text; B:SyncCards(); B:SyncCards(); assert(live.more.text.text==text,'count is stable')
B.db.cardRows=5; refresh(); local food; for _,c in ipairs(live.rows) do if c.key=='click:food' then food=c end end; assert(food and food.count.text=='×5',food and food.count.text)
for _,b in ipairs(B.manualConsumableButtons) do if b.entry then assert(b.width>150 and b.attrs.type1=='item' and b.attrs.unit=='player') end end
B:SetReminderStyle('icons'); for _,b in ipairs(B.manualConsumableButtons) do if b.entry then assert(b.width==22) end end
""")

test('Small cards share one text size',STILL+"""
UnitInVehicle=function() return false end; B.db.consumablesEnabled=true
for _,key in ipairs({'food','flask'}) do local f=B:ConsumableFamily(key); B.db.consumableFamilies[key]=true; B.db.consumableModes[key]='manual'; stock(f.items[1].id,f.items[1].useSpell) end
items[B:ConsumableFamily('flask').items[1].id].name='A flask with a remarkably long name indeed'
cards(); B.db.cardRows=5; B:InvalidateConsumables(); refresh(); assert(#live.rows>=3,#live.rows)
local size=live.rows[1].title.fontSize; for _,c in ipairs(live.rows) do assert(c.title.fontSize==size) end; assert(size<11 and size>=8,size)
""")

test('Combat hides the cards without touching a protected frame',STILL+"""
cards(); assert(live.main); combat=true; safety('blocked'); B.events.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED'); B.cardEvents.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED')
assert(live.main==nil and #live.rows==0); B:Refresh(); B:StaleCards(); advance(2); assert(live.main==nil)
combat=false; safety('ready'); B.events.scripts.OnEvent(nil,'PLAYER_REGEN_ENABLED'); B.cardEvents.scripts.OnEvent(nil,'PLAYER_REGEN_ENABLED'); advance(2); assert(live.main and live.main:IsShown())
""")

test('A button hidden by the game takes its card along on the next frame',STILL+"""
cards(); assert(live.main); local c=live.main; B.button:Hide(); assert(live.main==c,'no flicker inside the frame'); advance(.01); assert(live.main==nil and not c:IsShown())
refresh(); assert(live.main)
""")

test('Card art is never tied to a protected frame',STILL+"""
cards(); local n=0
local function check(c) n=n+1; assert(not c.protected and c:GetParent()==UIParent and moved[c][2]==UIParent) end
check(live.main); for _,c in ipairs(live.rows) do check(c) end; assert(n>=2)
assert(moved[B.button][2]==UIParent); for _,b in ipairs(B.queueButtons) do assert(moved[b][2]==UIParent) end
""")

test('Expiry warning becomes a card in combat',STILL+"""
local E=B.combatExpiryEvents.scripts.OnEvent; B.db.combatExpiry=true; aura('player',5232,'Mark of the Wild',50,1800); aura('player',467,'Thorns',500,600); cards(); refresh()
combat=true; safety('blocked'); B.events.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED'); E(nil,'PLAYER_REGEN_DISABLED'); B.cardEvents.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED')
advance(41); assert(B.combatExpiryFrame:IsShown() and B.combatExpiryFrame.alpha==0); assert(live.main and live.main.title.text=='Mark of the Wild' and live.main.count.text:find('s'))
combat=false; safety('ready'); E(nil,'PLAYER_REGEN_ENABLED'); B.events.scripts.OnEvent(nil,'PLAYER_REGEN_ENABLED'); refresh(); assert(live.expiry==nil)
""")

test('The stack stays on screen as a whole',STILL+"""
cards(); B.db.cardX=5000; B.db.cardY=-5000; refresh(); local w=B:CardFootprint(); local x,y=at(B.button); assert(math.abs(x+w/2-960)<.01,x)
local _,ly=at(B.queueButtons[#live.rows]); assert(ly>-540 and y>ly)
""")

test('Move reminders shows one handle for the stack and never moves the icons',STILL+"""
B.db.x=10; B.db.y=20; cards(); B:MoveAllFrames('cards'); assert(B.editAnchor:IsShown() and not (B.editCamp and B.editCamp:IsShown()) and not (B.editSupply and B.editSupply:IsShown()))
assert(live.main==nil); B.editAnchor.GetCenter=function() return 560,520 end; B.editAnchor.savePosition(B.editAnchor); assert(B.db.cardX==60 and B.db.cardY==20 and B.db.x==10 and B.db.y==20)
B:FinishMovingFrames(true); assert(B.db.cardX==10,'cancel puts the stack back')
B:SetReminderStyle('icons'); B:SetEditModeActive(true); assert(B.editCamp:IsShown() and B.editSupply:IsShown()); B:SetEditModeActive(false)
""")

test('One switch swaps the Customization tabs, search results and links',STILL+"""
B:Options(); local f=B.options; f.selectTab(8); local function tab(k) return f.appearanceTabs[k]:IsShown() end
assert(tab('buff') and tab('camp') and tab('supply') and not tab('cards')); B:SetAppearanceView('cards'); assert(f.appearanceView=='buff')
f.styleSwitch.cards.scripts.OnClick(f.styleSwitch.cards); assert(B:CardsOn() and f.appearanceView=='cards' and tab('cards') and not tab('buff') and not tab('camp') and tab('nearby') and tab('binding'))
B:SetAppearanceView('camp'); assert(f.appearanceView=='cards'); f.cards.cardScale:SetValue(120); assert(math.abs(B.db.cardScale-1.2)<.001)
for _,e in ipairs(B:SettingsDestinations()) do if e.id=='look.buff.text' then assert(not B:SettingsDestinationApplies(e)) elseif e.id=='look.cards.text' then assert(B:SettingsDestinationApplies(e)) end end
f.styleSwitch.icons.scripts.OnClick(f.styleSwitch.icons); assert(not B:CardsOn() and f.appearanceView=='buff' and tab('buff') and not tab('cards'))
""")

test('Camp and supply reminders join the stack and get their own places back',STILL+"""
B.db.suppliesEnabled=true; B.db.supplyReminder=true; B.SyncSupplies=function() end; B.db.campX=70; B.db.campY=80; B.db.supplyX=-70; B.db.supplyY=60; B.campPreviewUntil=GetTime()+500; B.supplyPreviewUntil=GetTime()+500; B:UpdateCamping(); B:UpdateSupplyBadge()
local camp,supply=B.campReminderIcon,B.supplyBadge; assert(camp and camp:IsShown(),'camp'); assert(supply and supply:IsShown(),'supply'); local a,b=snapshot(camp),snapshot(supply); B.db.cardRows=5; cards()
local keys={}; for _,c in ipairs(live.rows) do keys[c.key]=c end; assert(keys.camp and keys.supply,'camp and supply cards'); assert(camp.alpha==0 and supply.alpha==0 and camp.width>150,tostring(camp.alpha)..' '..tostring(supply.alpha)..' '..camp.width)
camp.scripts.OnDragStart(camp); assert(not rawget(camp,'dragging')); B:UpdateCamping(); assert(camp.alpha==0,'an update never shows the icon'); advance(.01); assert(camp.width>150)
B:SetReminderStyle('icons'); assert(snapshot(camp)==a,snapshot(camp)); assert(snapshot(supply)==b,snapshot(supply))
""")

test('Loading a profile with the other style cleans up by itself',STILL+"""
B.appearance=nil; refresh(); local before=snapshot(B.button); cards(); assert(live.main); B.db.reminderStyle='icons'; refresh(); assert(live.main==nil and #live.rows==0 and snapshot(B.button)==before)
B.db.reminderStyle='cards'; refresh(); assert(live.main and B.button.alpha==0)
""")

test('Bad saved card settings are repaired',STILL+"B.db.cardScale='x'; B.db.cardRows=99; B.db.cardFrame='nope'; B.db.cardAlign=3; B.db.reminderStyle=7; B.db.cardX=0/0; B:NormalizeVisualOptions(); assert(B.db.cardScale==.9 and B.db.cardRows==5 and B.db.cardFrame=='bufftap' and B.db.cardAlign=='center' and B.db.reminderStyle=='icons' and B.db.cardX==nil)")

test('Every kind of reminder has a background and My class follows the class',STILL+"""
local valid={}; for _,s in ipairs(B.CardScenes) do valid[s]=true end
for _,a in ipairs({{},{source='spell'},{groupCast=true},{quickTarget=true},{nearby=true},{source='consumable',familyKey='food'},{source='consumable',familyKey='food:250071'},{source='consumable',familyKey='flask'},{source='consumable',familyKey='elixir:1'},{source='weapon-reminder'},{source='cleanse'},{source='revive'},{source='place'},{source='readiness'},{source='tracking'},{source='smartshift'}}) do assert(valid[B:CardScene(a)],tostring(a.source)) end
assert(B:CardScene({source='consumable',familyKey='food:1'})=='Food' and B:CardScene({source='consumable',familyKey='flask'})=='Flask')
B.db.cardFrame='class'; assert(B:CardFrame()[1]=='Druid'); playerClass='MAGE'; assert(B:CardFrame()[1]=='Mage')
""")

# The cast animation has its own tests; this is the exit of a client that cannot draw it.
test('Motion runs only while cards move and a confirmed cast flashes',START+"""
B.PlayCardMagic=function() return false end
cards(); assert(#moves>0 and live.main.alpha<1); local driver=B.cardDriver; local function go(t) for _=1,t/.02 do if driver.scripts.OnUpdate then driver.scripts.OnUpdate(driver,.02) end end end
go(1); assert(#moves==0 and driver.scripts.OnUpdate==nil and live.main.alpha==1); local first,row=live.main,live.rows[1]; local key=row.key
B.cardEvents.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','cast-1',B.action.id); aura('player',5232,'Mark of the Wild',1800,1800); refresh(); assert(live.main~=first and live.main.key==key and #moves>=2,'the next card grows into the large one')
local flashing; for _,m in ipairs(moves) do if m.card==first then flashing=m.flash end end; assert(flashing)
B:SyncCards(); assert(#moves>=2,'an unchanged refresh does not cut a move short'); go(1); assert(#moves==0 and not first:IsShown())
B.db.optionsReduceMotion=true; assert(B:CardMotion()=='subtle')
""")

INTRO=STILL+"local g=B.profileDB.global; IsInInstance=function() return false end; B.db.welcomeSeen=true; B.db.onboardingVersion=B.OnboardingVersion or 1; B.OnboardingPending=function() return false end; g.cardIntroSeen=nil; g.placeIntroSeen=nil; "
test('The Cards popup shows once, explains the choice and uses cards on request',INTRO+"""
assert(B:CardIntroPending() and not B:PlaceIntroPending(),'one announcement at a time'); B:ShowCardIntro(); local f=B.cardIntro; assert(f:IsShown() and f.body:GetText():find('popular demand') and f.body:GetText():find("aren't going anywhere"))
assert(#f.previews==4 and f.previews[2].cardPreview.main:IsShown()); f.keep.scripts.OnClick(f.keep); assert(g.cardIntroSeen and not B:CardsOn() and not B:CardIntroPending()); assert(not B:PlaceIntroPending(),'not two in one session')
B:ShowCardIntro(true); f.use.scripts.OnClick(f.use); assert(B:CardsOn() and B.options:IsShown() and B.options.appearanceView=='cards')
""")
test('A fight closes the Cards popup without counting as an answer',INTRO+"B:ShowCardIntro(); local f=B.cardIntro; f.scripts.OnEvent(f); assert(not f:IsShown() and not g.cardIntroSeen and B:CardIntroPending())")
test('A new install is not shown the Cards popup',STILL+"local g=B.profileDB.global; g.cardIntroSeen=nil; g.patchNotesSeen=nil; g.characterSetups=nil; B.OnboardingPending=function() return true end; B.profileDB.sv.profileKeys={me='x'}; assert(not B:CardIntroPending() and g.cardIntroSeen)")

# What comes next, and the timer on the large card.
NEXT=STILL+"""
UnitInVehicle=function() return false end; B.db.cardRows=5; B.db.consumablesEnabled=true
local function carry(key) B.db.consumableFamilies[key]=true; local f=B:ConsumableFamily(key); stock(f.items[1].id,f.items[1].useSpell); return f end
local function row(key) for i,c in ipairs(live.rows) do if c.key:find(key,1,true) then return c,i end end end
"""
test('Upcoming food and flask show under a missing buff without touching the choice',NEXT+"""
carry('food'); carry('flask'); B:InvalidateConsumables(); refresh(); local action=B.action.key; local wake=B.nextWakeDelay; cards()
assert(B.action.key==action and action~='consumable:food'); local food,flask=row('consumable:food'),row('consumable:flask'); assert(food and flask,tostring(B.cardUpcomingError))
assert(food.count.text:find('×') and food.entry.scene=='Food' and flask.entry.scene=='Flask'); assert(food.entry.button==nil and food.mouse~=true)
assert(not B.confirmedItems or not next(B.confirmedItems)); assert(not B.itemAttempts or not next(B.itemAttempts)); assert(B.button.attrs.type1=='spell' and B.button.attrs.item==nil)
B.db.cardRows=0; refresh(); assert(#B.cardUpcoming==0 and B.action.key==action)
""")
test('Upcoming items leave when used up, already active, dismissed or set to Click',NEXT+"""
local f=carry('food'); B:InvalidateConsumables(); cards(); assert(row('consumable:food'))
local id=f.items[1].id; bags[id]=0; B:InvalidateConsumables(); refresh(); assert(not row('consumable:food'),'none left'); stock(id,f.items[1].useSpell); B:InvalidateConsumables(); refresh(); assert(row('consumable:food'))
local held=B.HelperSuppressed; B.HelperSuppressed=function(self,a) return a.source=='consumable' or held(self,a) end; refresh(); assert(not row('consumable:food'),'dismissed'); B.HelperSuppressed=held
B.db.consumableModes.food='manual'; B:InvalidateConsumables(); refresh(); assert(not row('consumable:consumable') and row('click:food'),'the clickable card replaces it')
""")
test('An upcoming card becomes the large card when its turn comes',NEXT+"""
carry('food'); B:InvalidateConsumables(); cards(); local key=row('consumable:food').key; B.db.buffs={}; B.Enabled=function() return false end; refresh()
assert(B.action and B.action.source=='consumable',tostring(B.reason)); assert(live.main.key==key and not row('consumable:food'))
""")
test('Clickable cards keep their places before upcoming ones',NEXT+"""
carry('food'); carry('flask'); B:InvalidateConsumables(); B.db.cardRows=1; cards(); assert(#live.rows==1 and live.rows[1].entry.button,'a buff you can click'); assert(live.more:IsShown())
""")
test('A failing helper adds no cards and changes nothing',NEXT+"""
carry('food'); B:InvalidateConsumables(); cards(); local key=B.action.key; B.ConsumablesUpcoming=function(self) self.cooldownBlocked='broken'; error('boom') end
B.WeaponsUpcoming=function() error('boom') end; refresh(); assert(B.action.key==key and live.main and not row('consumable:food') and B.cooldownBlocked~='broken' and B.cardUpcomingError)
""")
test('A real oil shows as upcoming with the choice and click payload left alone',NEXT+"""
Enum.WeaponSlot={MainHand=0,OffHand=1}; Enum.ItemEnchantType={None=0,Permanent=1,Temporary=2,Imbue=3}; local worn={}; C_Item.GetWeaponEnchantInfo=function(slot) return slot==0 and worn or {} end
B.db.weaponReminder=true; B.db.weaponApply=true; B.db.weaponCoatings.main='wizard-oil'; equipWeapon(16,9001); stock(20750,25121); cards()
local c=row('coating-main'); assert(c and c.entry.scene=='Weapon' and c.entry.upcoming,tostring(B.cardUpcomingError)); assert(B.action.source~='weapon-reminder' and B.button.attrs.type1=='spell' and B.button.attrs['target-slot']==nil); local key=c.key
worn[1]={hasEnchant=true,enchantType=2,enchantID=2627,timeLeft=3600000}; refresh(); assert(not row('coating-main'),'already on the weapon'); worn[1]=nil
B.Enabled=function() return false end; refresh(); assert(B.action.source=='weapon-reminder' and live.main.key==key,'same card, now large')
""")
test('An upcoming item passes the checks of the real reminder first',NEXT+"""
local f=carry('food'); local id=f.items[1].id; B:InvalidateConsumables(); cards(); local function shown() B:InvalidateConsumables(); refresh(); return row('consumable:food')~=nil end; assert(shown())
local old=items[id].usable; items[id].usable=false; assert(not shown(),'cannot be used here'); items[id].usable=old; assert(shown())
local cd=C_Item.GetItemCooldown; C_Item.GetItemCooldown=function(i) if i==id then return GetTime()-1,60,true end; return cd(i) end; assert(not shown(),'on cooldown')
C_Item.GetItemCooldown=function(i) if i==id then return GetTime()-.2,1.5,true end; return cd(i) end; assert(shown(),'the global cooldown does not make it blink'); C_Item.GetItemCooldown=cd
B.confirmedItems={food={id=id,at=GetTime()}}; assert(not shown() and B.confirmedItems.food and not (B.effectPauses and B.effectPauses[id]),'just used, and the record is untouched'); B.confirmedItems={}
B.effectPauses={[id]=true}; assert(not shown(),'paused until retried'); B.effectPauses={}
local real=items[id].spell; items[id].spell=1; B.itemMeta={}; assert(not shown() and not (B.itemQuarantine and B.itemQuarantine[id]),'changed item, nothing written'); items[id].spell=real; B.itemMeta={}; assert(shown())
""")
test('What is shown as upcoming is what the reminder then offers',NEXT+"""
carry('food'); carry('flask'); B:InvalidateConsumables(); cards(); local n=#B.cardUpcoming; assert(n>=2); local want=B.cardUpcoming[1].key; B.Enabled=function() return false end; refresh()
assert(live.main.key==want and #B.cardUpcoming==n-1)
""")
test('Both hands due show as two upcoming cards',NEXT+"""
B.WeaponsUpcoming=function() return {{source='weapon-reminder',key='coating-main',slot=16,target='player',name='Stone',targetName='Main hand',icon=1},{source='weapon-reminder',key='coating-off',slot=17,target='player',name='Stone',targetName='Off hand',icon=1}} end
cards(); local a,b=row('coating-main'),row('coating-off'); assert(a and b and a.count.text=='Main hand' and b.count.text=='Off hand' and a.entry.scene=='Weapon')
""")
test('The line counts down to the left for the global cooldown and a rebuff and can be changed',STILL+"""
cards(); local c=live.main; assert(c.timing==nil); advance(1); local a=B.action; a.gcdStart=GetTime()-.5; a.gcdDuration=1.5; B:SyncCards(); assert(c.timing and not c.timing.drain and c.line:IsShown() and c.line.alpha==0 and c.sweep:IsShown(),'eased in')
local left=c.line.bar.width/c.line.room; assert(math.abs(left-2/3)<.01,left); advance(.2); c.line.scripts.OnUpdate(c.line,.2); assert(c.line.alpha==1)
B.db.cardTimer='line'; B:SyncCards(); assert(c.line.alpha==1 and not c.sweep:IsShown()); B.db.cardTimer='icon'; B:SyncCards(); assert(c.line.alpha==0 and c.sweep:IsShown())
B.db.cardTimer='off'; B:SyncCards(); assert(c.timing==nil and not c.line:IsShown() and not c.sweep:IsShown()); B.db.cardTimer='both'
a.gcdStart=nil; a.gcdDuration=nil; a.needState='expiring'; a.threshold=60; a.remaining=45; a.selectedAt=GetTime(); B:SyncCards(); assert(c.timing.drain and math.abs(c.line.bar.width/c.line.room-.75)<.01)
a.selectedAt=GetTime()-50; c.line.scripts.OnUpdate(c.line,.1); B:SyncCards(); assert(c.timing==nil and not c.line:IsShown(),'ends by itself')
B.db.cardTimer='x'; B:NormalizeCards(); assert(B.db.cardTimer=='both')
""")

test('The timer waits until the large card is in place',START+"""
local drive=B.cardDriver; local function go(t) for _=1,t/.02 do if drive.scripts.OnUpdate then drive.scripts.OnUpdate(drive,.02) end end end
cards(); B.action.gcdStart=GetTime(); B.action.gcdDuration=1.5; B:SyncCards(); local c=live.main; assert(c.moving and not c.timing and not (c.line and c.line:IsShown()))
B:SyncCards(); assert(not c.timing,'still moving'); go(1); assert(not c.moving and c.timing and c.line:IsShown() and c.sweep:IsShown())
aura('player',5232,'Mark of the Wild',1800,1800); refresh(); assert(live.main~=c and not c.timing and not c.line:IsShown() and not c.sweep:IsShown(),'a leaving card drops it at once')
""")
test('The sweep turns like any game cooldown and the line runs from the crest',STILL+"""
cards(); local a=B.action; a.gcdStart=GetTime(); a.gcdDuration=1.5; B:SyncCards(); local s=live.main.sweep; local way; s.SetReverse=function(_,v) way=v end; B:SyncCards(); assert(way==false); local bar=live.main.line.bar; local from; bar.SetPoint=function(_,p) from=p end; B:SyncCards(); assert(from=='LEFT')
a.gcdStart=nil; a.gcdDuration=nil; a.needState='expiring'; a.threshold=60; a.remaining=45; a.selectedAt=GetTime(); way=nil; B:SyncCards(); assert(way==false,'also for a buff running out')
""")

# Findings of the three beta5 reviews.
GO="local driver=B.cardDriver; local function go(t) for _=1,t/.02 do if driver.scripts.OnUpdate then driver.scripts.OnUpdate(driver,.02) end end end\n"
test('No button takes a click while its card is moving, and key presses keep working',START+GO+"""
cards(); assert(#moves>0 and B.button.mouse==false and B.queueButtons[1].mouse==false,'moving in'); assert(B.button.attrs.type1=='spell' and bindings.MOUSEWHEELDOWN)
go(1); assert(#moves==0 and B.button.mouse==true and B.queueButtons[1].mouse==true,'settled'); refresh(); assert(B.button.mouse==true)
aura('player',5232,'Mark of the Wild',1800,1800); refresh(); assert(#moves>0 and B.button.mouse==false); go(.1); assert(B.button.mouse==false); go(1); assert(B.button.mouse==true)
B.db.cardMotion='off'; aura('player',5232,'Mark of the Wild',1,1800); B:InvalidateAura('player'); refresh(); assert(B.button.mouse==true,'nothing moves, nothing waits')
""")
test('A fight in the middle of a move leaves nothing unclickable afterwards',START+GO+"""
cards(); go(.1); assert(#moves>0); combat=true; B.cardEvents.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED'); go(1); assert(#moves==0 and live.main==nil and B.button.mouse==false)
combat=false; B.cardEvents.scripts.OnEvent(nil,'PLAYER_REGEN_ENABLED'); advance(.1); go(1); assert(live.main and B.button.mouse==true)
aura('player',5232,'Mark of the Wild',1800,1800); refresh(); assert(B.button.mouse==false); B:SetReminderStyle('icons'); assert(B.button.mouse==true,'icons are clickable at once')
""")
test('A hidden or replaced large card leaves no invisible button behind',STILL+"""
cards(); local a=B.action; B.action=nil; B:SyncCards(); assert(live.main==nil and B.button.mouse==false); B.action=a; B:SyncCards(); assert(live.main and B.button.mouse==true)
B.db.showReminder=false; B.appearance=nil; refresh(); assert(live.main and B.button.mouse==true,'hiding the icon never hides a card'); B:SetReminderStyle('icons'); assert(B.button.alpha==0 and B.db.showReminder==false,'and still hides the icon')
""")
test('Turning animation off ends a move at once',START+"cards(); assert(#moves>0); B.db.cardMotion='off'; B:SyncCards(); assert(#moves==0 and live.main.alpha==1 and B.button.mouse==true)")
test('Keep above other windows reaches the cards already on screen',STILL+"""
cards(); local set={}; for _,c in ipairs({live.main,unpack(live.rows)}) do c.SetFrameStrata=function(s,v) set[s]=v end end
B.db.cardOnTop=true; B:ApplyGameplayLayers(); refresh(); for _,c in ipairs({live.main,unpack(live.rows)}) do assert(set[c]=='DIALOG') end
B.db.cardOnTop=false; refresh(); assert(set[live.main]=='LOW')
""")
test('Combat cleansing keeps its own layer in either style',STILL+"""
B.db.reminderOnTop=true; assert(B:GameplayStrata('cleanse')=='DIALOG'); cards(); assert(B:GameplayStrata('cleanse')=='DIALOG' and B:GameplayStrata('buff')=='LOW')
B.db.reminderOnTop=false; B.db.cardOnTop=true; assert(B:GameplayStrata('cleanse')=='LOW' and B:GameplayStrata('buff')=='DIALOG')
""")
test('Without the large card the current reminder leads the small ones',NEXT+"""
carry('food'); B:InvalidateConsumables(); cards(); local key,n=live.main.key,#live.rows; local lx,ly=at(B.button); B:CardSetting('cardLarge',false); refresh()
local c=live.rows[1]; assert(live.main==nil and c.key==key and c.kind=='Row' and #live.rows>=2 and row('consumable:food'),'first small card'); assert(B.button.mouse==true and B.button.attrs.type1=='spell')
local w,h=B:CardFootprint(); assert(B.button.width==w and B.button.height==h); local x,y=at(B.button); assert(x==B.db.cardX and y==B.db.cardY and c.x==x and c.y==y,'at the place of the stack')
advance(1); local a=B.action; a.gcdStart=GetTime()-.5; a.gcdDuration=1.5; B:SyncCards(); assert(c.timing and c.line:IsShown() and c.sweep:IsShown() and live.rows[2].timing==nil,'timer on the first')
a.target='party1'; a.targetName='Anna'; a.targetGUID='Player-1'; B:SyncCards(); assert(live.rows[1].count.text:find('Anna'),live.rows[1].count.text)
B.db.cardRows=0; refresh(); assert(#live.rows==1,'never a reminder without a card'); B:CardPreview(CreateFrame('Frame'),.9,nil,2); B:CardSetting('cardLarge',true); refresh(); assert(live.main and live.main.key:find('Player-1',1,true)==nil and live.main.entry.button==B.button and live.main.entry.title==B.action.name and B.button.width>w)
""")
test('Small cards only: the card just used leaves first and the next takes its place',START+"""
B.db.cardMotion='full'; B.db.cardLarge=false; cards(); local d=B.cardDriver; local function go() for _=1,60 do if d.scripts.OnUpdate then d.scripts.OnUpdate(d,.02) end end end; go()
local c,n=live.rows[1],live.rows[2]; assert(c and n); B.cardEvents.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','x',c.entry.cast); assert(c.castAt); aura('player',5232,'Mark of the Wild',1800,1800); refresh(); assert(#moves>0 and B.button.mouse==false)
local out,up; for _,m in ipairs(moves) do if m.card==c then out=m elseif m.card==n then up=m end end; assert(out and out.gone and out.flash and up and up.delay>out.delay,'used card first'); go()
assert(live.rows[1]==n and live.lead==n and not c:IsShown() and n.y==B.db.cardY and B.button.mouse==true)
""")
test('Buffs come before camp and supplies, and the rest is listed under the count',NEXT+"""
B.db.suppliesEnabled=true; B.db.supplyReminder=true; B.SyncSupplies=function() end; B.supplyPreviewUntil=GetTime()+500; B.db.cardRows=1; cards(); B:UpdateSupplyBadge(); refresh()
assert(live.rows[1].entry.button==B.queueButtons[1] and live.more:IsShown() and #live.more.names==1); assert(B.supplyBadge:IsShown() and B.supplyBadge.mouse==false)
B.db.cardRows=5; refresh(); assert(row('supply') and B.supplyBadge.mouse==true)
""")
test('The position command moves what is on screen',STILL+"""
local x,y=B.db.x,B.db.y; cards(); SlashCmdList.BUFFTAP('position 150 20'); advance(1); refresh(); assert(at(B.button)==150 and B.db.cardX==150 and B.db.x==x and B.db.y==y)
B:SetReminderStyle('icons'); SlashCmdList.BUFFTAP('position 40 30'); assert(B.db.x==40 and B.db.cardX==150)
""")
test('A drag that Cards refused never saves an icon place',STILL+"""
B.db.suppliesEnabled=true; B.db.supplyReminder=true; B.SyncSupplies=function() end; B.db.campX=70; B.db.campY=80; B.db.supplyX=-70; B.db.supplyY=60; B.campPreviewUntil=GetTime()+500; B.supplyPreviewUntil=GetTime()+500; B:UpdateCamping(); B:UpdateSupplyBadge(); cards()
for _,f in ipairs({B.campReminderIcon,B.supplyBadge}) do f.GetCenter=function() return 900,900 end; f.scripts.OnDragStart(f); f.scripts.OnDragStop(f) end
assert(B.db.campX==70 and B.db.campY==80 and B.db.supplyX==-70 and B.db.supplyY==60)
""")
test('The introduction waits for a fight to end',START+"""
B.db.enabled=true; B.profileDB.global.cardIntroSeen=nil; B.OnboardingPending=function() return false end; B.options=nil; combat=true; B:ShowCardIntro(); assert(not (B.cardIntro and B.cardIntro:IsShown()) and B.timers['card-intro']); combat=false
""")
test('A worn item shows no stock count',NEXT+"""
B.ConsumablesUpcoming=function() return {{source='consumable',key='consumable:x',familyKey='x',target='player',name='Hat',icon=1,stock=1,equippedSlot=1}} end; cards(); assert(row('consumable:x').count.text=='')
""")
test('Only the right cast makes a card flash',START+GO+"""
cards(); go(1); B.cardEvents.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','cast-1',8690); aura('player',5232,'Mark of the Wild',1800,1800); refresh(); assert(#moves>0); for _,m in ipairs(moves) do assert(not m.flash) end
""")
test('A countdown rewrites its text and leaves the art alone',STILL+"""
cards(); local a=B.action; a.needState='expiring'; a.threshold=60; a.remaining=45; a.selectedAt=GetTime(); B:SyncCards(); local c,n=live.main,0
for _,part in ipairs({c.art,c.glow,c.shine,c.shadow,{c.scene,c.icon,c.fade}}) do for _,x in ipairs(part) do x.SetTexture=function() n=n+1 end end end
local old=c.count.text; a.selectedAt=GetTime()-3; B:SyncCards(); assert(c.count.text~=old and n==0,n)
""")
test('An unchanged stack measures no text again',STILL+"cards(); refresh(); local n=0; local get=live.rows[1].title.GetStringWidth; local create=B.FontPathForKey; local set=0; for _,c in ipairs(live.rows) do c.title.SetFont=function() set=set+1 end end; B:SyncCards(); assert(set==0)")
test('A card lights up under the mouse',STILL+"""
cards(); local b=B.button; local lit; live.main.glow[1].SetAlpha=function(_,a) lit=a end; b.scripts.OnEnter(b); assert(lit and lit>0); b.scripts.OnLeave(b); assert(lit==0)
""")
test('Upcoming weapon buffs pass every check of the real reminder',STILL+"""
local spell={secureType='spell',id=8024}; B.WeaponChoiceState=function() return {modern=true,icon=1} end; B.WeaponNeed=function() return true,'missing' end; B.WeaponChoiceSource=function() return spell end
local ok=true; local real=B.Validate; B.Validate=function(self,a) assert(a.projected,'marked as coming up'); return ok end
local choice={key='test',class='SHAMAN',name='Imbue'}; local hand={slot=16,key='main',choice=choice,upcoming=true}; B.WeaponPreference=function() return choice end
assert(B:WeaponActionFor(hand)); ok=false; assert(not B:WeaponActionFor(hand),'a refusal is final, whatever the cooldown says')
assert(B:OnlyGlobalCooldown({projected=true},{startTime=GetTime(),duration=1.5}) and not B:OnlyGlobalCooldown({projected=true},{startTime=GetTime(),duration=8}))
""")
test('Rogue poisons can be upcoming in stealth, and weapon buffs in battlegrounds',NEXT+"""
carry('food'); B:InvalidateConsumables(); cards(); local list={{source='weapon-reminder',key='weapon-off',slot=17,target='player',name='Poison',poison=true,icon=1},{source='weapon-reminder',key='coating-main',slot=16,target='player',name='Oil',icon=1}}
B.WeaponsUpcoming=function() return list end; B.StealthSafeAction=function(_,a) return a and a.poison==true end; local main={source='weapon-reminder',poison=true,target='player',key='weapon-main',slot=16}
B.BasePauseReason=function() return 'stealthed' end; local out=B:CollectUpcoming(main); assert(#out==1 and out[1].title=='Poison',#out)
B.BasePauseReason=function() end; B.BGSelfMode=function() return true end; out=B:CollectUpcoming(main); assert(#out==2 and out[1].title=='Poison' and out[2].title=='Oil',#out)
""")
test('A finished item use stops blocking its upcoming card, and waiting is scheduled',NEXT+"""
local f=carry('food'); local id=f.items[1].id; B:InvalidateConsumables(); cards(); assert(row('consumable:food')); B.confirmedItems={food={id=id,at=GetTime()-31}}; B.PruneConfirmedConsumables=function() end
B:InvalidateConsumables(); refresh(); assert(row('consumable:food'),'an old record no longer counts')
B.weaponPending={untilTime=GetTime()+4}; B.db.weaponReminder=true; B.nextWakeDelay=nil; B:WeaponsUpcoming(); assert(B.nextWakeDelay and B.nextWakeDelay<4.1)
""")
test('Item data still loading is looked at again',NEXT+"cards(); B.WeaponsUpcoming=function(self) self.dataPending=true; return {} end; B.dataPending=false; B:CollectUpcoming(B.action); assert(B.dataPending==true)")
test('The count stays on screen and a small screen shows fewer cards',STILL+"""
B.db.suppliesEnabled=true; B.db.supplyReminder=true; B.SyncSupplies=function() end; B.supplyPreviewUntil=GetTime()+500; B.db.cardRows=0; cards(); B:UpdateSupplyBadge(); B.db.cardY=-5000; refresh(); assert(live.more:IsShown()); local _,y=at(live.more); assert(y-8>=-540,y); B.db.cardGrow='above'; B.db.cardY=5000; refresh(); _,y=at(live.more); assert(y+8<=540,y)
B.db.cardGrow='below'; B.db.cardRows=5; UIParent.GetHeight=function() return 100 end; refresh(); assert(live.main and #live.rows==0 and live.more:IsShown())
""")
test('A fifth kind of buff gets a card and a sixth is counted',STILL+"""
local defs,n={},7; for i=1,n do defs[i]={key='fake'..i,name='Fake '..i} end; local find=B.FindBuff; B.FindBuff=function(self,k) for _,d in ipairs(defs) do if d.key==k then return d end end; return find(self,k) end
local root=B.RootKey; B.RootKey=function(self,d) return d.key and d.key:find('^fake') and d.key or root(self,d) end
B.EngineSelect=function(self) for i,d in ipairs(defs) do local used; for k in pairs(self.queueExclude or {}) do if k:find(d.key..':',1,true) then used=true end end; if not used then return {key=d.key,id=100+i,secureType='spell',target='player',name=d.name} end end end
cards(); local out=B:CollectBuffQueue(nil); assert(#out==5 and B.buffQueueMore,#out); n=5; for i=6,7 do defs[i]=nil end; out=B:CollectBuffQueue(nil); assert(#out==5 and not B.buffQueueMore)
B:SetReminderStyle('icons'); B.db.buffQueue=true; assert(#B:CollectBuffQueue(nil)==4)
""")
test('A font that is not installed is named on the Cards page',STILL+"cards(); B.db.cardFont='lsm:Gone'; B:Options(); B.options.selectTab(8); B:SetAppearanceView('cards'); local t=B.options.cards.cardFont:GetText(); assert(t and t:find('Gone'),t)")

MINI=STILL+"B:SetReminderStyle('cards'); B:CardSetting('cardFrame','minimal'); refresh();\n"
test('Minimal draws the settings window look and no art',MINI+"""
local c=live.main; assert(c.mini and c.box and c.bar:IsShown()); for _,r in ipairs({c.shadow,c.glow,c.art,c.shine}) do for i=1,3 do assert(not r[i]:IsShown()) end end; assert(not c.scene:IsShown() and not c.fade:IsShown())
assert(B.db.cardOutline=='none'); for _,r in ipairs(live.rows) do assert(r.mini and not r.bar:IsShown()) end
B:CardSetting('cardFrame','druid'); refresh(); local d=live.main; assert(not d.mini and not d.box.fill.mid:IsShown() and not d.bar:IsShown() and d.art[1]:IsShown() and d.scene:IsShown()); assert(B.db.cardOutline=='outline')
B:CardSetting('cardOutline','thick'); B:CardSetting('cardFrame','minimal'); assert(B.db.cardOutline=='thick','a chosen outline stays')
""")
test('Minimal goes smaller, narrower and slimmer, painted cards stop where they lose detail',MINI+"""
B:CardSetting('cardScale',.4); B:CardSetting('cardWidth',.5); B:CardSetting('cardHeight',.7); refresh(); assert(B.db.cardScale==.4 and B.db.cardWidth==.5)
local w,h=B:CardFootprint(); assert(B.button.width==w and B.button.height==h and w<80 and h<14,w..'x'..h)
for _,part in ipairs({B.CardFrames.minimal.kinds.Main,B.CardFrames.minimal.kinds.Row}) do assert(part.text<part.bodyW-60+40) end
B:CardSetting('cardFrame','bufftap'); assert(B.db.cardScale==.6 and B.db.cardWidth==1)
""")
test('Changing between Minimal and painted cards lays the whole stack out again',NEXT+"""
carry('food'); B:InvalidateConsumables(); cards(); local before=live.rows[1].y; B:CardSetting('cardFrame','minimal'); refresh(); local after=live.rows[1].y; assert(after>before,'closer together'); B:CardSetting('cardHeight',1.4); refresh(); assert(live.rows[1].y<after)
local _,y=at(live.rows[1]); for _,r in ipairs(live.rows) do if r.entry.button then local _,by=at(r.entry.button); assert(math.abs(by-select(2,at(r))*r.scaled)<.01) end end
""")
test('Minimal counts down on a flat line and lights its outline',MINI+"""
local a=B.action; a.gcdStart=GetTime()-.5; a.gcdDuration=1.5; B:SyncCards(); local c=live.main; assert(c.line.flat and math.abs(c.line.bar.width/c.line.room-2/3)<.01)
local seen; c.box.SetBorder=function(_,r,g,b,al) seen=al end; B.button.scripts.OnEnter(B.button); assert(seen>.5); B.button.scripts.OnLeave(B.button); assert(seen<.2)
B:CardSetting('cardFrame','rogue'); B:SyncCards(); assert(live.main.line.flat==false)
""")
test('The Cards page offers the Minimal sizes only for Minimal',STILL+"""
cards(); B:Options(); B.options.selectTab(8); B:SetAppearanceView('cards'); local o=B.options.cards; assert(o.cardScale:IsShown() and o.cardScenes:IsShown() and not o.miniScale:IsShown() and not o.cardHeight:IsShown())
B:CardSetting('cardFrame','minimal'); assert(not o.cardScale:IsShown() and not o.cardWidth:IsShown() and not o.cardScenes:IsShown() and o.miniScale:IsShown() and o.miniWidth:IsShown() and o.cardHeight:IsShown())
assert(o.cardFont:GetText():find('BuffTap')); assert(o.preview.cardPreview.main.mini)
""")
test('The introduction shows your own class and Minimal, whatever you play',STILL+"""
for _,class in ipairs({'WARLOCK','PRIEST','WARRIOR'}) do local token=class; UnitClass=function() return token,token end
B:ShowCardIntro(true); local p=B.cardIntro.previews; assert(#p==4 and p[3].frameKey=='class' and p[4].frameKey=='minimal'); assert(p[4].cardPreview.main.mini and not p[3].cardPreview.main.mini)
assert(p[3].cardPreview.main.artKey:lower():find('^'..class:lower()),p[3].cardPreview.main.artKey); B.cardIntro:Hide() end
""")

test('The card just used gets no cooldown before it leaves, a waiting one does',STILL+"""
cards(); advance(5); local c=live.main; local a=B.action; a.gcdStart=GetTime(); a.gcdDuration=1.5; B:SyncCards(); assert(c.timing==nil and not (c.line and c.line:IsShown()),'not on the card in use')
B.cardEvents.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','cast-1',a.id); advance(.5); B:SyncCards(); assert(c.timing==nil,'its own cast never times it')
c.castAt=nil; B:SyncCards(); assert(c.timing and c.line:IsShown(),'another spell was cast, so this one waits')
B:HideCards(); B:SyncCards(); assert(live.main.timing,'a new card shows the wait at once')
""")
test('A rebuff keeps its own countdown while it is being cast',STILL+"""
cards(); advance(5); local a=B.action; a.needState='expiring'; a.threshold=60; a.remaining=45; a.selectedAt=GetTime(); B:SyncCards(); local c=live.main; assert(c.timing.drain)
a.gcdStart=GetTime(); a.gcdDuration=1.5; B:SyncCards(); assert(c.timing and c.timing.drain)
""")
test('Cards move up as one, never change size and never show a name twice',START+"""
B.db.cardMotion='full'; cards(); local d=B.cardDriver; for _=1,60 do if d.scripts.OnUpdate then d.scripts.OnUpdate(d,.02) end end
local scale=B.db.cardScale; aura('player',5232,'Mark of the Wild',1800,1800); refresh(); assert(#moves>0); local delay; local rising,checked=0,0; for _,m in ipairs(moves) do if m.words then rising=rising+1 end end; assert(rising==1)
for _,m in ipairs(moves) do assert(m.s==scale and m.fs==scale,'same size'); if m.card==live.main then delay=m.delay end end
for _,m in ipairs(moves) do for _,r in ipairs(live.rows) do if m.card==r and m.fa>0 then assert(m.delay==delay) end end end
for _=1,60 do if d.scripts.OnUpdate then for _,m in ipairs(moves) do if m.words and (rawget(m.card.title,'alpha') or 1)>.05 then checked=checked+1; assert(live.main.a<.35,live.main.a) end end; d.scripts.OnUpdate(d,.01) end end
assert(#moves==0 and checked>0)
""")

# Second beta6 review.
CAMP="B.db.cardRows=5; B.db.campX=400; B.db.campY=300; B.campPreviewUntil=GetTime()+500; B:UpdateCamping(); cards(); local f=B.campReminderIcon; "
test('A reminder that updates on its own never leaves its click area behind',STILL+CAMP+"""
assert(f.mouse==true and f.alpha==0); local x,y=at(f); assert(x~=400 or y~=300); B:UpdateCamping(); local ax,ay=at(f); assert(ax==x and ay==y and f.mouse==true and f.alpha==0,ax..','..ay)
""")
test('Waking the main button mid-move does not make it clickable',START+"""
B.db.cardMotion='full'; cards(); assert(#moves>0 and B.button.mouse==false); B:RequestRefresh('x',0); B:ApplyReminderVisibility(); B:UpdateCamping(); assert(#moves>0 and B.button.mouse==false)
""")
test('A failed draw leaves nothing to click',STILL+"""
cards(); assert(B.button.mouse); local old=B.CardFrame; B.CardFrame=function() error('injected') end; assert(not pcall(B.SyncCards,B)); B.CardFrame=old; assert(B.button.mouse==false); B:SyncCards(); assert(B.button.mouse==true)
""")
test('Constant changes never keep clicks away for more than a moment',START+"""
B.db.cardMotion='full'; cards(); local d=B.cardDriver; local off,worst=0,0
for i=1,60 do B.action.key='churn'..i; B:SyncCards(); for _=1,2 do advance(.05); if d.scripts.OnUpdate then d.scripts.OnUpdate(d,.05) end; if B.button.mouse then off=0 else off=off+.05; worst=math.max(worst,off) end end end
assert(worst<=.75,worst); for _=1,30 do advance(.1); if d.scripts.OnUpdate then d.scripts.OnUpdate(d,.1) end end
B.action.key='calm'; B:SyncCards(); assert(#moves>0,'animates again once it is calm')
""")
test('A new screen size or a font that arrives late redraws the words',STILL+"""
local path='Old.ttf'; B.FontPathForKey=function() return path end; cards(); local c=live.main; assert(c.title.font=='Old.ttf'); path='New.ttf'; B:SyncCards(); assert(c.title.font=='New.ttf')
local calls=0; local set=c.title.SetFont; c.title.SetFont=function(s,...) calls=calls+1; return set(s,...) end; B:SyncCards(); assert(calls==0,'unchanged words are left alone')
B.cardEvents.scripts.OnEvent(nil,'DISPLAY_SIZE_CHANGED'); advance(.01); B:SyncCards(); assert(live.main==c and calls>0)
""")
SMALL="B.db.cardFrame='minimal'; B.db.cardScale=.4; B.db.cardWidth=.5; B.db.cardHeight=.7; GetPhysicalScreenSize=function() return 1366,768 end; UIParent.GetEffectiveScale=function() return 1 end; "
test('Minimal corners never overlap at the smallest size',STILL+SMALL+"""
cards(); local n=0; for _,c in ipairs({live.main,live.rows[1]}) do n=n+1; for _,set in ipairs({c.box.fill,c.box.ring}) do assert(set.TL.height>0 and set.TL.height*2<=c.height and set.TL.width*2<=c.width,set.TL.height..'/'..c.height) end end; assert(n==2)
""")
test('Two lines on a slim card never touch',STILL+"""
B.db.cardFrame='minimal'; B.db.cardHeight=.7; B.db.cardTextScale=1.3; cards(); local c=live.main; B.action.targetName='Player'; B:SyncCards(); local k=B:CardFrame().kinds.Main; assert(c.sub.text~='' and (c.title.height+c.sub.height)/2<=k.subY-k.titleY+.001,c.title.fontSize..','..c.sub.fontSize)
""")
test('Cards and click areas shrink together on a small screen',STILL+"""
UIParent.GetWidth=function() return 640 end; UIParent.GetHeight=function() return 400 end; B.db.cardScale=1.8; B.db.cardWidth=1.8; cards(); local w,h,s=B:CardFootprint(); assert(w<=640 and s<1.8,w); assert(B.button.width==w and B.button.height==h); local x=at(B.button); assert(math.abs(x)+w/2<=320.01); assert(B.db.cardScale==1.8,'the choice is kept')
""")
test('A failed sample never changes the style of real cards',STILL+"""
cards(); local old=B.CardFrame; B.CardFrame=function() error('injected') end; assert(not pcall(B.CardFootprint,B,'minimal')); assert(B.cardFrameOverride==nil); B.cardFrameOverride='forever'; pcall(B.CardPreview,B,CreateFrame('Frame'),.9,'minimal',0); assert(B.cardFrameOverride=='forever'); B.cardFrameOverride=nil; B.CardFrame=old
""")
test('A chosen game font that is gone is named in the list',STILL+"""
UNIT_NAME_FONT=nil; local hit; for _,c in ipairs(B:NearbyFonts('names')) do if c.key=='names' then hit=c end end; assert(hit and hit.missing and hit.name:find('Unit%-name')); DAMAGE_TEXT_FONT=nil; hit=nil; for _,c in ipairs(B:NearbyFonts('numbers')) do if c.key=='numbers' then hit=c end end; assert(hit and hit.missing)
""")
test('The +N label fades in and out',START+"""
B.db.cardMotion='full'; B.db.cardRows=1; cards(); B.cardUpcoming={{key='one',scene='Buff',icon=1,title='One'},{key='two',scene='Buff',icon=1,title='Two'}}; B:SyncCards()
local m=live.more; assert(m and m:IsShown() and m.to==1); local function run(n) for _=1,n do if m.scripts.OnUpdate then m.scripts.OnUpdate(m,.02) end end end
assert(m.alpha==0,'starts unseen'); run(3); assert(m.alpha>0 and m.alpha<1,m.alpha); run(20); assert(m.alpha==1 and not m.scripts.OnUpdate)
B.cardUpcoming={}; B.db.cardRows=5; B:SyncCards(); assert(m.to==0); run(3); assert(m:IsShown() and m.alpha<1); B.db.cardMotion='off'; B:SyncCards(); assert(not m:IsShown() and not m.scripts.OnUpdate,'off means off')
""")

# Third review (beta7).
test('A button given something new takes no click until its card says so',STILL+"""
cards(); B:Commit(nil,'test'); B.manaWaitVisible=nil; B.ManualThanksAllowed=function() return true end
B.manualThanksQueue={a={guid='a',name='Alice',at=GetTime()-2},b={guid='b',name='Bob',at=GetTime()-1}}; B:UpdateManualThanks(); B:SyncCards()
local f=B.manualThanksButton; assert(live.main.key=='thanks:a' and f.mouse==true); B:DropManualThanks('a'); assert(f.entry.guid=='b' and live.main.key=='thanks:a' and f.mouse==false); B:SyncCards(); assert(live.main.key=='thanks:b' and f.mouse==true)
""")
test('A reminder set to be quiet keeps its mouse off',STILL+"""
cards(); assert(B.button.mouse); B.nearbyQuietAction=true; B:ApplyReminderVisibility(); assert(B.button.mouse==false); B.nearbyQuietAction=nil; B:SyncCards(); assert(B.button.mouse==true)
""")
test('A failed draw leaves no card behind and the next one is right',STILL+"""
cards(); local c=live.main; local set=c.title.SetText; B.action.name='New name'; c.title.SetText=function() error('injected') end; assert(not pcall(B.SyncCards,B)); assert(not c:IsShown() and B.button.mouse==false)
c.title.SetText=set; B:SyncCards(); assert(live.main.title.text=='New name' and B.button.mouse==true)
B.db.cardRows=0; B:SyncCards(); B.db.cardRows=5; B.cardUpcoming={{key='one',scene='Buff',icon=1,title='First'},{key='two',scene='Buff',icon=1,title='Second'}}
local made={}; local make=CreateFrame; CreateFrame=function(...) local f=make(...); made[#made+1]=f; local strings=f.CreateFontString; f.CreateFontString=function(s,...) local v=strings(s,...); local put=v.SetText; v.SetText=function(x,t) if t=='Second' and rawget(f,'kind')=='Row' then error('injected') end; return put(x,t) end; return v end; return f end
assert(not pcall(B.SyncCards,B)); for _,f in ipairs(made) do if rawget(f,'kind') then assert(not f:IsShown(),'nothing left on screen') end end; CreateFrame=make
B.cardUpcoming={{key='one',scene='Buff',icon=1,title='First'}}; B:SyncCards(); local shown=0; for _,f in ipairs(made) do if rawget(f,'kind')=='Row' and f:IsShown() then shown=shown+1 end end; assert(shown<=#live.rows and #live.rows>0)
""")
test('A font the game refuses at first is used once it is ready',STILL+"""
local ready,tries=false,0; B.FontPathForKey=function() return 'Late.ttf' end; local make=CreateFrame
CreateFrame=function(...) local f=make(...); local strings=f.CreateFontString; f.CreateFontString=function(s,...) local v=strings(s,...); local set=v.SetFont; v.SetFont=function(x,p,...) if p=='Late.ttf' and not ready then tries=tries+1; return false end; return set(x,p,...) end; return v end; return f end
cards(); local c=live.main; assert(c.title.font~='Late.ttf' and c.title.text); local n=tries; for _=1,5 do B:SyncCards() end; assert(tries==n,'not asked again on every refresh'); ready=true; advance(6); B:SyncCards(); assert(live.main.title.font=='Late.ttf')
""")
test('The band of light stops when animation is turned off',START+"""
CreateColor=function() return {} end; local make=CreateFrame; CreateFrame=function(...) local f=make(...); f.SetClipsChildren=function() end; return f end
B.db.cardMotion='full'; cards(); local d=B.cardDriver; local function go() for _=1,60 do if d.scripts.OnUpdate then d.scripts.OnUpdate(d,.02) end end end; go(); aura('player',5232,'Mark of the Wild',1800,1800); refresh(); go()
local c=live.main; assert(c.gleam and c.gleam:IsShown()); B.db.cardMotion='off'; B:SyncCards(); assert(not c.gleam:IsShown())
""")
test('The move handle follows a new screen size and cancel saves no place',STILL+"""
B.db.cardScale=1.8; B.db.cardWidth=1.8; cards(); B.db.combatGrid={fresh=true}; B:MoveAllFrames(); local f=B.editAnchor; local w=f.width
UIParent.GetWidth=function() return 640 end; UIParent.GetHeight=function() return 400 end; B.cardEvents.scripts.OnEvent(nil,'DISPLAY_SIZE_CHANGED'); assert(f.width<w and f.width<=640,f.width); B:FinishMovingFrames(true)
assert(B.db.combatGrid.fresh==true and B.db.combatGrid.x==nil and B.db.combatGrid.y==nil)
""")
test('Minimal takes any background color and keeps its words readable',STILL+"""
B.db.cardFrame='minimal'; cards(); local c=live.main; local fill,ink; c.box.SetFill=function(_,r,g,b) fill=r end; c.title.SetTextColor=function(_,r) ink=r end
B:CardSetting('cardColor','ffffff'); refresh(); assert(fill==1 and ink<.2,'dark words on white'); B:CardSetting('cardColor','200000'); refresh(); assert(math.abs(fill-32/255)<.001 and ink==1); B:CardSetting('cardColor',''); refresh(); assert(fill==B.OptionsTheme.window[1])
B.db.cardColor='nonsense'; B:NormalizeCards(); assert(B.db.cardColor=='')
local info; ColorPickerFrame={SetupColorPickerAndShow=function(_,i) info=i end,GetColorRGB=function() return 0,.5,1 end}; B:Options(); B.options.selectTab(8); B:SetAppearanceView('cards'); local o=B.options.cards; assert(o.cardColor:IsShown())
B:OpenCardColor(); assert(math.max(info.r,info.g,info.b)>=.5,'never starts nearly black'); assert(B.db.cardColor=='0080ff',B.db.cardColor); B:CardSetting('cardColor',''); B:OpenCardColor(); info.swatchFunc(); info.cancelFunc(); assert(B.db.cardColor==''); B:CardSetting('cardFrame','bufftap'); assert(not o.cardColor:IsShown() and not o.colorReset:IsShown())
""")

# Fourth review (beta8).
test('Small cards that keep shifting are clickable again within a moment',START+"""
B.db.cardMotion='full'; cards(); local d=B.cardDriver; local function run(n) for _=1,n do advance(.02); if d.scripts.OnUpdate then d.scripts.OnUpdate(d,.02) end end end; run(60); assert(#live.rows>0 and B.button.mouse)
local off,worst=0,0; for i=1,40 do B.db.cardX=i*5; B:SyncCards(); for _=1,3 do run(1); if B.button.mouse then off=0 else off=off+.02; worst=math.max(worst,off) end end end
assert(worst<=.7,worst); assert(#moves==0 and B.button.mouse and B.queueButtons[1].mouse)
""")
test('Small cards only: a weapon buff says which hand it is for',START+MODERN+"""
local B=BuffTap; B.db.weaponChoices.off='instant-poison'; B.db.cardMotion='off'; B.db.cardLarge=false; refresh(); cards(); assert(B.action.slot==16 and live.lead.count.text:find('Main'),live.lead.count.text)
coating(0,323,3600); refresh(); B:SyncCards(); assert(B.action.slot==17 and live.lead.count.text:find('Off') and B.button.mouse,live.lead.count.text)
""")
test('A panel that cannot be built leaves nothing on screen and recovers',STILL+"""
cards(); local T=B.OptionsTheme; local make=T.NewBox; T.NewBox=function() error('injected') end; B.db.cardFrame='minimal'
for _=1,2 do assert(not pcall(B.SyncCards,B)); assert(live.main==nil and #live.rows==0 and live.signature==nil and B.button.mouse==false) end
T.NewBox=make; B:SyncCards(); assert(live.main:IsShown() and live.main.mini and live.main.box and B.button.mouse==true); B.db.cardFrame='bufftap'; B:SyncCards(); assert(not live.main.mini and live.main:IsShown())
local bad=live.main; bad.title.SetAlpha=function() error('broken card') end; local frame=B.CardFrame; B.CardFrame=function() error('injected') end; local ok,why=pcall(B.SyncCards,B); B.CardFrame=frame; assert(not ok and tostring(why):find('injected'),'the first error is the one reported'); assert(live.main==nil and not bad:IsShown() and B.button.mouse==false)
B:SyncCards(); assert(live.main~=bad and live.main:IsShown() and B.button.mouse==true)
""")
test('The move handle takes its new size when a drag ends',STILL+"""
B.db.cardScale=1.8; B.db.cardWidth=1.8; cards(); B:MoveAllFrames(); local f=B.editAnchor; local w=f.width; f.StartMoving=function() end; f.StopMovingOrSizing=function() end; f.GetCenter=function() return 500,400 end; UIParent.GetCenter=function() return 480,390 end
f.scripts.OnDragStart(f); UIParent.GetWidth=function() return 640 end; UIParent.GetHeight=function() return 400 end; B.cardEvents.scripts.OnEvent(nil,'DISPLAY_SIZE_CHANGED'); assert(f.width==w,'left alone while dragging')
f.scripts.OnDragStop(f); assert(f.width<w and f.width<=640,f.width); assert(B.db.cardX==20 and B.db.cardY==10); local p=moved[f]; assert(p[1]=='CENTER' and p[4]==20 and p[5]==10,'still where it was dropped')
""")
PICK=STILL+"""
local shown,rgb={},{0,.5,1}; ColorPickerFrame={Hide=function(f) f.hidden=true end,SetupColorPickerAndShow=function(f,i) shown=i; f.swatchFunc=i.swatchFunc; f.hidden=nil end,GetColorRGB=function() return unpack(rgb) end}
B.db.cardFrame='minimal'; B.db.cardColor='112233'; cards()
"""
test('An open color picker never touches another profile or style',PICK+"""
B:OpenCardColor(); local old=shown; assert(B.db.cardColor=='112233','opening changes nothing'); assert(B:CreateSettingsProfile('Other')); assert(ColorPickerFrame.hidden,'closed'); B.db.cardColor='abcdef'; old.swatchFunc(); assert(B.db.cardColor=='abcdef'); old.cancelFunc(); assert(B.db.cardColor=='abcdef')
B:SetReminderStyle('cards'); B.db.cardFrame='minimal'; B:OpenCardColor(); old=shown; B:CardSetting('cardFrame','bufftap'); old.swatchFunc(); assert(B.db.cardColor=='abcdef' and ColorPickerFrame.hidden)
B:CardSetting('cardFrame','minimal'); B:OpenCardColor(); ColorPickerFrame.swatchFunc=function() end; B:SetReminderStyle('icons'); assert(not ColorPickerFrame.hidden,'a picker used by something else stays open')
""")
test('Cancel in combat still brings the old color back, and odd values are clamped',PICK+"""
B:OpenCardColor(); shown.swatchFunc(); assert(B.db.cardColor=='0080ff'); inCombat=true; combat=true; B.API.Combat=function() return true end; rgb={1,0,0}; shown.swatchFunc(); assert(B.db.cardColor=='0080ff'); shown.cancelFunc(); assert(B.db.cardColor=='112233',B.db.cardColor)
B.API.Combat=function() return false end; B:OpenCardColor(); rgb={1.5,-.2,.5}; shown.swatchFunc(); assert(B.db.cardColor=='ff0080',B.db.cardColor)
""")
test('Everything on a Minimal card stands out from any background',STILL+"""
local function lin(v) return v<=.04045 and v/12.92 or ((v+.055)/1.055)^2.4 end
local function lum(c) return .2126*lin(c[1])+.7152*lin(c[2])+.0722*lin(c[3]) end
local function ratio(a,b) a,b=lum(a),lum(b); return (math.max(a,b)+.05)/(math.min(a,b)+.05) end
B.db.cardFrame='minimal'; cards(); local a=B.action; a.groupCast=true; a.groupCount=5; a.gcdStart=GetTime(); a.gcdDuration=1.5; B.cardUpcoming={{key='a',scene='Buff',icon=1,title='A'},{key='b',scene='Buff',icon=1,title='B'}}; B.db.cardRows=1; B:SyncCards()
local c,seen=live.main,{}; local function spy(o,name,method) o[method]=function(_,...) seen[name]={...} end end
spy(c.title,'title','SetTextColor'); spy(c.sub,'sub','SetTextColor'); spy(c.count,'count','SetTextColor'); spy(c.bar,'bar','SetVertexColor'); spy(c.line.bar,'line','SetVertexColor'); spy(live.more.text,'more','SetTextColor'); spy(c.box,'fill','SetFill'); spy(c.box,'ring','SetBorder')
B.db.optionsAccentMode='custom'
for _,hex in ipairs({'000001','ffffff','8b8b8b','757575','777777','ff0000','00ff00','0000ff','ffd860','336699','75c8da'}) do
 B.db.cardColor=hex; B.db.optionsAccentColor=hex; B:SyncCards(); local fill=seen.fill
 for _,k in ipairs({'title','sub','count','line'}) do assert(ratio(seen[k],fill)>=4.5,hex..' '..k..' '..ratio(seen[k],fill)) end; assert(ratio(seen.bar,fill)>=3,hex..' bar')
 B.button.scripts.OnEnter(B.button); local r,mix=seen.ring,{}; for i=1,3 do mix[i]=r[i]*r[4]+fill[i]*(1-r[4]) end; assert(ratio(mix,fill)>=3,hex..' highlight '..ratio(mix,fill)); B.button.scripts.OnLeave(B.button)
 B.cardUpcoming[#B.cardUpcoming+1]={key=hex,scene='Buff',icon=1,title=hex}; B:SyncCards(); assert(ratio(seen.more,{0,0,0})>=4.5,hex..' label')
end
""")

# Final review (beta9).
test('A refused import or an unchanged style leaves the color picker open',PICK+"""
B:OpenCardColor(); shown.swatchFunc(); assert(B.db.cardColor=='0080ff'); assert(B:ImportSettings('nonsense')==false); assert(B:SetReminderStyle('cards')==true and B:SetReminderStyle('other')==false); B:CardSetting('cardFrame','minimal')
assert(not ColorPickerFrame.hidden); shown.cancelFunc(); assert(B.db.cardColor=='112233','cancel still works')
local text=B:ExportSettings(); B:OpenCardColor(); local old=shown; assert(B:ImportSettings(text)); assert(ColorPickerFrame.hidden,'a real import closes it'); local now=B.db.cardColor; old.swatchFunc(); assert(B.db.cardColor==now)
B:OpenCardColor(); old=shown; B:ResetEverything(); assert(ColorPickerFrame.hidden); now=B.db.cardColor; old.cancelFunc(); assert(B.db.cardColor==now)
""")
test('An error while cleaning up never replaces the first one',STILL+"""
cards(); local c=live.main; c.title.SetText=function() error('first') end; c.Hide=function() error('second') end; B.action.name='New name'; local ok,why=pcall(B.SyncCards,B); assert(not ok and tostring(why):find('first'),why); assert(B.button.mouse==false and live.main==nil)
B:SyncCards(); assert(live.main~=c and live.main.title.text=='New name' and B.button.mouse==true)
""")

test('Every ordinary class buff has a painting, without changing item or Nearby scenes',STILL+"""
local art,total={},0
for _,b in ipairs(B.Buffs) do
 if b.kind~='weapon' and b.kind~='pet' and b.kind~='tracking' then
  local scene=B:CardScene({key=b.key,source='spell',groupCast=b.kind=='group'})
  assert(scene:find('^Spell%-'),b.key); art[scene]=true; total=total+1
 end
end
local n=0; for k in pairs(art) do n=n+1 end; assert(total==60 and n==52,total..'/'..n)
assert(B:CardScene({key='fort',nearby=true})=='Nearby')
assert(B:CardScene({key='pof',groupCast=true})=='Spell-fort')
assert(B:CardScene({key='motw',source='consumable',familyKey='food'})=='Food')
assert(B:CardScene({key='thorns',source='weapon-reminder'})=='Weapon')
""")
test('Minimal paintings are opt-in and always keep the real icon through style changes',STILL+"""
cards(); local icon=B.action.icon; assert(icon and live.main.icon.texture==icon)
assert(live.main.scene.texture:find('SceneSpell-motw.tga',1,true))
B:CardSetting('cardFrame','minimal'); refresh()
assert(not B.db.cardMinimalScenes and not live.main.scene:IsShown() and live.main.icon.texture==icon)
B:CardSetting('cardMinimalScenes',true); refresh()
assert(live.main.scene:IsShown() and live.main.scene.texture:find('SceneSpell-motw.tga',1,true))
assert(live.main.icon.texture==icon and B.button.attrs.type1=='spell')
B:CardSetting('cardMinimalScenes',false); refresh()
assert(not live.main.scene:IsShown() and not live.main.panelScene and live.main.icon.texture==icon)
B:CardSetting('cardFrame','forever'); refresh()
assert(live.main.scene:IsShown() and live.main.icon.texture==icon and B.db.cardScenes)
""")
test('Painted Minimal keeps the active small card bright and softens only the queue',STILL+"""
B.db.cardFrame='minimal'; B.db.cardMinimalScenes=true; B.db.cardLarge=false
cards(); B.cardUpcoming={{key='two',scene='Spell-thorns',icon=136104,title='Thorns'}}; B:SyncCards()
local first,second=live.rows[1],live.rows[2]; assert(first.entry.primary and not second.entry.primary)
local bright,soft
first.scene.SetAlpha=function(_,v) bright=v end; second.scene.SetAlpha=function(_,v) soft=v end
first.artKey=nil; second.artKey=nil; B:SyncCards()
assert(bright==.8 and soft==bright*.7 and second.icon.texture==136104)
for _,row in ipairs({first,second}) do
 assert(row.fade:IsShown() and row.fade.texture:find('FxFade.tga',1,true))
 assert(not row.panelScene,'unavailable masks use the rounded fallback')
 local l,r
 row.scene.SetPoint=function(_,point,_,_,x,y) if point=='TOPLEFT' then l={x,y} else r={x,y} end end
 row.artKey=nil; B:SyncCards()
 assert(l[1]<12 and r[1]>190,'paint behind the icon even on the fallback')
end
B:Options(); B.options.selectTab(8); B:SetAppearanceView('cards')
local o=B.options.cards; assert(o.cardMinimalScenes:IsShown() and o.cardMinimalScenes:GetChecked())
B:CardSetting('cardFrame','forever'); B:CardSetting('cardRowFrame','minimal')
assert(o.cardMinimalScenes:IsShown() and o.cardScenes:IsShown())
B:CardSetting('cardMinimalScenes',false); assert(B.db.cardScenes and not B.db.cardMinimalScenes)
""")
def art_files_exist():
    data=(ADDON/'CardData.lua').read_text(encoding='utf-8'); folder=ADDON/'Media/Cards'
    frames=re.findall(r'^  \w+=\{"(\w+)",',data,re.M); scenes=re.findall(r'"(\w+)"',re.search(r'B\.CardScenes=\{(.*?)\}',data).group(1))
    assert len(frames)==12 and len(scenes)==16,(len(frames),len(scenes))
    want={n+k+h:((1024,256) if k=='Main' else (512,128)) for n in frames for k in ('Main','Row') for h in ('','Half')}
    want={n:((w//2,h//2) if n.endswith('Half') else (w,h)) for n,(w,h) in want.items()}
    want.update({'Scene'+s:(512,128) for s in scenes}); want.update({'Fx'+n:None for n in ('ShadowMain','ShadowRow','GlowMain','GlowRow','Fade','Timer')})
    spells=set(re.findall(r'"(Spell-[a-z-]+)"',data))
    assert len(spells)==52 and {f.stem[5:] for f in folder.glob('SceneSpell-*.tga')}==spells
    want.update({'Scene'+s:(512,128) for s in spells})
    for name,size in want.items():
        head=(folder/(name+'.tga')).read_bytes()[:18]; got=struct.unpack('<HH',head[12:16])
        assert size is None or got==size,(name,got,size)
art_files_exist(); print('PASS card art files')
