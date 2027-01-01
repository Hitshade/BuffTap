from test_bufftap import test
from test_places import GEAR, QUEUE

SETUP=GEAR+'''
function open() B.db.placeWindowAuto=false; B:SetPlaceWindowShown(true); return assert(B.placeWindow,'window') end
function row(i) return B.placeWindow.rows[i] end
function tap(r,button) button=button or 'LeftButton'
 r.scripts.PreClick(r,button)
 local used=button=='LeftButton' and r.attrs.type1=='item' and r.attrs.item
 r.scripts.PostClick(r,button); return used end
function said(text) for _,line in ipairs(prints) do if tostring(line):find(text,1,true) then return true end end end
function text(o) return o.text or (o.GetText and o:GetText()) end
'''
def t(name,code): test('Situational window: '+name,SETUP+code)

t('creates nothing until Situational is on','''
assert(B.db.placeWindow==true and B.db.placeEnabled==false and B.placeWindow==nil)
go('Eastern Plaguelands'); advance(5); assert(B.placeWindow==nil)
''')
t('lists a ready swap with its reason and a click wears it','''
on('argent'); open(); go('Eastern Plaguelands'); advance(5)
local f=B.placeWindow; assert(f.shown and row(1).shown and row(1).action.item==12846)
assert(row(1).reason and row(1).reason~='')
assert(row(1).attrs.type1==nil,'gear rows hold no secure action')
tap(row(1)); advance(1); assert(worn(14)==12846)
''')
t('a click after the rule stopped applying changes nothing','''
on('argent'); open(); go('Eastern Plaguelands'); advance(5); local r=row(1)
zone='Stormwind City'; tap(r); assert(worn(14)==501 and #equips==0)
''')
t('a held row cannot authorize a newly displayed copy, even after a bag event','''
pack[1]=LINK(7052,77); gear[6]=LINK(600); on('swimbelt'); open(); swimming=true; advance(6)
local r=row(1); assert(r.action.found.bound)
r.scripts.OnMouseDown(r,'LeftButton')
pack[1]=LINK(7052); unbound[7052]=true; fire('BAG_UPDATE_DELAYED'); advance(2)
assert(r.action and not r.action.found.bound); tap(r)
assert(#equips==0 and worn(6)==600)
r.scripts.OnMouseDown(r,'LeftButton'); tap(r); assert(#equips==1 and worn(6)==7052)
''')
t('an old offer rejects binding changes even before the bags refresh','''
on('argent'); open(); go('Eastern Plaguelands'); advance(5)
local a=assert(row(1).action); assert(a.found.bound)
unbound[12846]=true; B:PlaceClick(a,true); assert(#equips==0 and worn(14)==501)
''')
t('a queued offer rejects a different GUID with identical link and binding','''
local original,copy=C_Item.GetItemGUID,'A'
C_Item.GetItemGUID=function(loc) if loc.slotIndex==1 and not loc.equipmentSlotIndex then return copy end return original(loc) end
on('argent','queue'); open(); go('Eastern Plaguelands'); advance(5)
local old=assert(row(1).action); assert(old.found.guid=='A' and old.queue)
copy='B'; B:PlaceRuleItem(old.rule); assert(old.found.guid=='A','a cache lookup rewrote the old offer')
assert(not B:ValidatePlaceQueue({source='place',place=old}) and not B.button.placePress)
assert(not B:CurrentPlaceAction(old)); B:PlaceClick(old); assert(#equips==0)
''')
t('the main reminder releases only the gear copy that was pressed',QUEUE+'''
on('argent','queue'); go('Eastern Plaguelands'); advance(5)
local b=B.button; local old=assert(main()); b.scripts.OnMouseDown(b,'LeftButton')
pack[1]=LINK(12846,977); fire('BAG_UPDATE_DELAYED'); advance(2)
assert(main() and main().found.guid~=old.found.guid)
b.scripts.OnMouseUp(b,'LeftButton'); b.scripts.PreClick(b,'LeftButton',false)
b.scripts.PostClick(b,'LeftButton',false); assert(#equips==0 and worn(14)==501)
advance(1); press(); assert(#equips==1 and gear[14]==LINK(12846,977))
''')
t('moving the offered copy to another bag slot still works','''
on('argent'); open(); go('Eastern Plaguelands'); advance(5)
local r=row(1); r.scripts.OnMouseDown(r,'LeftButton')
pack[7]=pack[1]; pack[1]=nil; tap(r); assert(worn(14)==12846)
''')
t('scrolling while holding a row never uses or hides its replacement','''
B.db.placeEnabled=true; open()
local list={}
for i=1,7 do list[i]={kind='use',item=900000+i,rule={id=i,how='icon',places={'all'},state='any',items={900000+i}}} end
B.placeDue=list; B.placeQueueDue=nil; B:UpdatePlaceWindow()
B.placeWindow.IsMouseOver=function() return true end
local used,hidden
B.CurrentPlaceAction=function(_,a) return a end
B.PlaceUsed=function(_,a) used=a end
B.HidePlaceAction=function(_,a) hidden=a end
local r=row(1); assert(r.attrs.item=='item:900001')
r.scripts.OnMouseDown(r,'LeftButton'); r.scripts.OnMouseWheel(r,-1)
assert(r.attrs.item=='item:900002'); assert(not tap(r) and not used and not r.attrs.type1)
r.scripts.OnMouseDown(r,'RightButton'); r.scripts.OnMouseWheel(r,-1)
assert(r.attrs.item=='item:900003'); tap(r,'RightButton'); assert(not hidden)
r.scripts.OnMouseDown(r,'LeftButton'); B:UpdatePlaceWindow()
assert(tap(r)=='item:900003' and used==list[3])
''')
t('place and exception selectors refuse excess entries without breaking a reload','''
local rule=on('swimbelt'); rule.places={}
for i=1,60 do B:TogglePlace(rule,'zone:'..i); B:TogglePlaceExcept(rule,'map:'..i) end
local count=#prints
B:TogglePlace(rule,'zone:61'); B:TogglePlaceExcept(rule,'map:61')
assert(#rule.places==60 and #rule.except==60 and #prints==count+2)
B:TogglePlace(rule,'zone:3'); B:TogglePlaceExcept(rule,'map:3')
B:TogglePlace(rule,'zone:61'); B:TogglePlaceExcept(rule,'map:61')
B:InitPlaces(); local r=B:PlaceRule(rule.id)
assert(r.enabled and #r.places==60 and #r.except==60 and r.places[60]=='zone:61' and r.except[60]=='map:61')
''')
t('combat disarms rows and leaves them alone','''
on('argent'); open(); go('Eastern Plaguelands'); advance(5)
combat=true; fire('PLAYER_REGEN_DISABLED'); local before=#equips
B:UpdatePlaceWindow(); B:SetPlaceWindowShown(false); B:ScrollPlaceWindow(-1); tap(row(1)); assert(#equips==before and B.db.placeWindow==true)
''')
t('right click hides the row for this visit','''
on('argent'); open(); go('Eastern Plaguelands'); advance(5)
tap(row(1),'RightButton'); advance(1); assert(not row(1).shown and worn(14)==501)
''')
t('equip all puts on each ready piece, one confirmed swap at a time','''
pack[2]=link(7052); on('argent'); on('swimbelt'); open(); go('Eastern Plaguelands'); swimming=true; fire('ZONE_CHANGED'); advance(5)
local plan=B:PlaceEquipPlan(); assert(#plan==2,#plan); assert(plan[1].slot<plan[2].slot)
B:StartPlaceEquip(); advance(3); assert(worn(14)==12846 and worn(6)==7052 and B.placeBatch==nil)
''')
t('equip all stops and says what is left when combat starts','''
pack[2]=link(7052); on('argent'); on('swimbelt'); open(); go('Eastern Plaguelands'); swimming=true; fire('ZONE_CHANGED'); advance(5)
refuse=true; B:StartPlaceEquip(); assert(B.placeBatch and #equips==1)
combat=true; local f=B.placeWindow; f.scripts.OnEvent(f,'PLAYER_REGEN_DISABLED')
assert(B.placeBatch==nil and said('combat') and said('Item 12846'))
advance(5); assert(#equips==1)
''')
t('equip all gives up on a swap that never arrives','''
pack[2]=link(7052); on('argent'); on('swimbelt'); open(); go('Eastern Plaguelands'); swimming=true; fire('ZONE_CHANGED'); advance(5)
refuse=true; B:StartPlaceEquip(); advance(8); assert(B.placeBatch==nil and said('Still to equip'))
''')
t('restore stays available after a swap and puts the usual item back','''
on('argent'); open(); go('Eastern Plaguelands'); advance(5); tap(row(1)); advance(1)
local f=B.placeWindow; assert(f.restore.shown); f.restore.scripts.OnClick(f.restore); advance(2); assert(worn(14)==501)
''')
t('entries keep their place while the mouse is over the window','''
pack[2]=link(7052); on('argent'); on('swimbelt'); open(); go('Eastern Plaguelands'); swimming=true; fire('ZONE_CHANGED'); advance(5)
local first,second=row(1).action.item,row(2).action.item
B.placeWindow.IsMouseOver=function() return true end
tap(row(1)); advance(1)
assert(row(1).shown and row(1).action==nil,'finished row stays as a blank line')
assert(row(2).action and row(2).action.item==second,'the other row did not move')
B.placeWindow.IsMouseOver=function() return false end; B:UpdatePlaceWindow()
assert(row(1).action.item==second and not row(2).shown)
''')
t('scrolls past five rows by whole rows','''
B.db.placeEnabled=true; open()
local list={}; for i=1,7 do list[i]={kind='wear',slot=i,item=12846,rule={id=i,how='icon',places={'all'},state='any',items={12846}}} end
B.placeDue=list; B.placeQueueDue=nil; B:UpdatePlaceWindow()
assert(row(5).shown and row(1).action.slot==1 and B.placeWindow.track.shown)
B:ScrollPlaceWindow(-1); assert(row(1).action.slot==2)
B:ScrollPlaceWindow(-9); B:ScrollPlaceWindow(-1); B:ScrollPlaceWindow(-1); assert(row(5).action.slot==7)
''')
t('the slash command opens and closes it','''
B.db.placeWindowAuto=false; SlashCmdList.BUFFTAP('here'); assert(B.db.placeWindow and B.db.placeEnabled and B.placeWindow.shown)
SlashCmdList.BUFFTAP('here'); assert(B.db.placeWindow==false and not B.placeWindow.shown)
''')
t('equip preview gives a contested hand to the higher rule','''
LOC[900]='INVTYPE_2HWEAPON'; LOC[901]='INVTYPE_SHIELD'; LOC[902]='INVTYPE_WEAPONMAINHAND'
local function e(id,slot,item,how) return {key=tostring(id),action={kind='wear',slot=slot,item=item,rule={id=id,how=how or 'icon'}}} end
local plan,left=B:PlaceEquipPlan({e(1,16,900),e(2,17,901)}); assert(#plan==1 and plan[1].item==900 and #left==1 and left[1].action.item==901)
plan,left=B:PlaceEquipPlan({e(1,17,901),e(2,16,900)}); assert(#plan==1 and plan[1].item==901 and left[1].action.item==900)
plan,left=B:PlaceEquipPlan({e(1,17,901),e(2,16,902)}); assert(#plan==2 and plan[1].slot==16 and #left==0)
gear[17]=link(901); plan,left=B:PlaceEquipPlan({e(1,16,900)}); assert(#plan==0 and #left==1,'an occupied off hand blocks a two-hander')
plan,left=B:PlaceEquipPlan({e(1,6,7052,'remind')}); assert(#plan==0 and #left==1)
''')
t('rows on the main binding carry its key and the next one is marked','''
B.db.keys={'CTRL-F'}; on('argent','queue'); open(); go('Eastern Plaguelands'); advance(5)
assert(row(1).queued and row(1).keycap.shown and text(row(1).keycap.text)=='c-F')
''')
t('comes back after combat even without rules','''
open(); local f=B.placeWindow; f.shown=false; f.scripts.OnEvent(f,'PLAYER_REGEN_ENABLED'); advance(1); assert(f.shown)
''')
t('verified creature gear is suggested only against a matching target and for its class','''
pack[2]=link(23206); pack[3]=link(23081); LOC[23206]='INVTYPE_TRINKET'; LOC[23081]='INVTYPE_HAND'
local creature=1
function UnitCanAttack() return true end
function UnitIsPlayer() return false end
function UnitCreatureType() return 'Kind',creature end
local function offered(id) for _,c in ipairs(B:PlacePresetChoices(true)) do for _,i in ipairs(c.items) do if i==id then return c end end end end
assert(not offered(23206)); creature=6; local c=offered(23206); assert(c and #c.preset.places==0 and c.preset.how=='remind')
assert(not offered(23081) or ({ROGUE=true,DRUID=true})[select(2,UnitClass('player'))])
assert(#B.db.placeRules==0,'looking never adds a rule')
''')
t('no gear item appears in two entries','''
local seen={}; for _,p in ipairs(B.PlacePresets) do for _,id in ipairs(p.items) do assert(not seen[id],id); seen[id]=true end end
''')
t('settings travel with the look and Reset position covers the window','''
B.db.placeWindowX=50; B.db.placeWindowY=60; B:ResetReminderPosition('place'); assert(B.db.placeWindowX==-380 and B.db.placeWindowY==120)
''')
t('a hidden row under the mouse does not claim to be done','''
on('argent'); open(); go('Eastern Plaguelands'); advance(5)
B.placeWindow.IsMouseOver=function() return true end; tap(row(1),'RightButton'); advance(1)
assert(row(1).shown and row(1).action==nil and text(row(1).why)~='Done',text(row(1).why))
''')
TWO='''pack[2]=LINK(7052); on('argent'); on('swimbelt'); open(); go('Eastern Plaguelands'); swimming=true; fire('ZONE_CHANGED'); advance(5)
'''
t('nothing new slides under the mouse; it appears after the mouse leaves','''
on('argent'); open(); go('Eastern Plaguelands'); advance(5)
local f=B.placeWindow; local over=true; f.IsMouseOver=function() return over end
assert(row(1).shown and not row(2).shown and f.equip.shown)
local extra={kind='use',item=13457,rule={id=99,how='icon',places={'all'},state='any',items={13457}}}
B.placeDue[#B.placeDue+1]=extra; B:UpdatePlaceWindow()
assert(not row(2).shown and row(2).attrs.type1==nil,'no armed row under the mouse')
over=false; B:UpdatePlaceWindow(); assert(row(2).shown and row(2).attrs.type1=='item')
''')
t('combat during a drag does not lose the window','''
open(); local f=B.placeWindow; f.scripts.OnDragStart(f); assert(f.dragging)
combat=true; f.scripts.OnEvent(f,'PLAYER_REGEN_DISABLED'); f.shown=false; combat=false
f.scripts.OnEvent(f,'PLAYER_REGEN_ENABLED'); advance(1); assert(f.shown and not f.dragging and not f.dragInterrupted)
''')
t('stealth offers and arms nothing','''
on('argent'); open(); go('Eastern Plaguelands'); advance(5); assert(row(1).shown)
B.Stealthed=function() return true end; B:UpdatePlaceWindow(); assert(not row(1).shown)
B:StartPlaceEquip(); assert(not B.placeBatch and #equips==0)
local r=row(1); r.attrs['state-safety']='blocked'
B:ArmPlaceButton(r,{kind='use',item=13457,rule={how='icon'}}); assert(r.attrs.type1==nil)
''')
t('any restore cancels a running equip',TWO+'''
refuse=true; B:StartPlaceEquip(); assert(B.placeBatch); B:RestoreUsualGear(); assert(not B.placeBatch)
''')
t('a piece no longer needed is skipped, not waited for',TWO+'''
assert(B:PlaceEquipPlan()[1].item==7052)
swimming=false; B:StartPlaceEquip(); advance(2); assert(worn(14)==12846 and worn(6)~=7052 and not B.placeBatch)
''')
t('rebinding and unbinding refresh the keycap','''
B.db.keys={'MOUSEWHEELUP'}; on('argent','queue'); open(); go('Eastern Plaguelands'); advance(5); assert(text(row(1).keycap.text)=='Wheel' and row(1).keycap.arrow.shown)
local narrow=row(1).name:GetWidth(); B.db.keys={'SHIFT-MOUSEWHEELDOWN'}; B:Commit(B.action,'test'); assert(text(row(1).keycap.text)=='s-Wheel' and row(1).name:GetWidth()<narrow)
B.db.keys={'CTRL-F'}; B:Commit(B.action,'test'); assert(text(row(1).keycap.text)=='c-F' and not row(1).keycap.arrow.shown)
B.db.keys={}; B:Commit(B.action,'test'); assert(not row(1).keycap.shown)
B.db.keys={'NUMPAD7'}; B:Commit(B.action,'test'); assert(text(row(1).keycap.text)=='N7')
''')
t('the preview says why a waiting rule is left out','''
pack[2]=LINK(500); on('argent'); open(); go('Eastern Plaguelands'); advance(5)
local r=B.db.placeRules[1]; B.db.placeRules[2]={id=77,enabled=true,slot=r.slot,items={500},places={'all'},how='icon',state='any'}
B.placeStatus[77]='waiting'; local left=B:PlaceEquipLeftOut(); assert(#left==1 and left[1].item==500 and left[1].why~='')
''')
t('more than eight waiting rules are still readable','''
B.db.placeEnabled=true; open(); B.db.placeWindowMore=true; B.placeStatus={}
for i=1,11 do B.db.placeRules[i]={id=i,enabled=true,slot=13,items={500+i},places={'all'},how='icon',state='any'}; B.placeStatus[i]='missing' end
B:UpdatePlaceWindow(); local last=B.placeWindow.lines[8]; assert(last.shown and #last.rest==4 and last.icon.shown==false)
''')
t('the sample list shows a full window and no click does anything','''
B.version='1.0.0-beta1'; local rules=#B.db.placeRules; SlashCmdList.BUFFTAP('here test'); local f=B.placeWindow
assert(f.shown and row(5).shown and f.track.shown and f.equip.shown and f.more.shown)
assert(row(1).accent.shown and row(1).keycap.shown and text(row(1).why)~='')
for i=1,5 do assert(row(i).attrs.type1==nil,'sample rows are never armed'); assert(not tap(row(i))); tap(row(i),'RightButton') end
f.equip.scripts.OnClick(f.equip); f.restore.scripts.OnClick(f.restore); f.equip.scripts.OnEnter(f.equip); row(1).scripts.OnEnter(row(1))
advance(3); assert(#equips==0 and not B.placeBatch and not B.placeRestoring and #B.db.placeRules==rules)
assert(B.db.placeWindow==true and B.db.placeEnabled==false,'settings untouched')
SlashCmdList.BUFFTAP('here test'); assert(not f.shown and not B.placeWindowSample)
''')
t('sample entries come and go but hold still under the mouse','''
B.version='1.0.0-beta1'; B:TogglePlaceWindowSample(); local f=B.placeWindow
local function key() local out={} for i=1,5 do out[i]=row(i).action and row(i).action.item or 'gone' end return table.concat(out,',') end
local first=key(); advance(4.5); assert(key()~=first,'the list changes')
f.IsMouseOver=function() return true end; local before=key(); local tall=f.height; advance(9)
for i=1,5 do local was=before:gsub('^'..('[^,]*,'):rep(i-1),''):match('^[^,]*'); local now=row(i).action and tostring(row(i).action.item) or 'gone'; assert(now==was or now=='gone',i) end
''')
t('closing the sample returns to your own list; public builds have none','''
B.version='1.0.0-beta1'; on('argent'); open(); go('Eastern Plaguelands'); advance(5); B:TogglePlaceWindowSample(); assert(not row(1).action or row(1).action.sample)
B.placeWindow.close.scripts.OnClick(B.placeWindow.close); assert(B.db.placeWindow and B.placeWindow.shown and row(1).action.item==12846 and not row(1).action.sample)
B.version='1.0.0'; SlashCmdList.BUFFTAP('here test'); assert(not B.placeWindowSample and said('test builds'))
''')
t('backgrounds follow the Nearby window setting','''
local f=open(); local seen={}
for name,texture in pairs({header=f.header,row=row(1).wash,button=f.equip.bg}) do texture.SetColorTexture=function(_,r,g,b,a) seen[name]=a end end
B:VisualSetting('nearbyOpacity',.3)
assert(seen.header==.3 and seen.button==.3 and math.abs(seen.row-.3*.68)<1e-9)
''')
t('by default it only appears while something is ready','''
assert(B.db.placeWindowAuto==true); on('argent'); B:SetPlaceWindowShown(true); assert(said('appears when something is ready'))
local f=B.placeWindow; assert(not f or not f.shown); go('Eastern Plaguelands'); advance(5); f=B.placeWindow; assert(f.shown and row(1).shown)
local over=true; f.IsMouseOver=function() return over end; tap(row(1)); advance(1); assert(worn(14)==12846 and f.shown,'stays under the mouse')
over=false; advance(2); assert(f.shown and not row(1).shown and f.restore.shown and not f.equip.shown and not f.more.shown,'only the way back stays')
f.restore.scripts.OnClick(f.restore); advance(4); assert(worn(14)==501 and not f.shown,'goes away when done')
B.db.placeWindowAuto=false; B:UpdatePlaceWindow(); assert(f.shown and f.empty.shown)
''')
t('the sample list ignores the hide option','''
B.version='1.0.0-beta1'; B:TogglePlaceWindowSample(); assert(B.db.placeWindowAuto and B.placeWindow.shown)
B:TogglePlaceWindowSample(); assert(not B.placeWindow.shown)
''')
t('click rules show in the window without setting anything up','''
assert(B.db.placeWindow==true and B.placeWindow==nil); on('argent'); go('Eastern Plaguelands'); advance(5)
assert(B.placeWindow.shown and row(1).shown and not B.placeIcon and not B.placeUseIcon)
B:SetPlaceWindowShown(false); advance(1); assert(not B.placeWindow.shown)
''')
t('the here command turns Situational on before it turns the window off','''
assert(B.db.placeEnabled==false); SlashCmdList.BUFFTAP('here'); assert(B.db.placeEnabled and B.db.placeWindow)
SlashCmdList.BUFFTAP('here'); assert(not B.db.placeWindow)
''')
t('Move reminders shows a placeholder where the window sits','''
B.db.placeWindowX=-200; B.db.placeWindowY=90; on('argent'); go('Eastern Plaguelands'); advance(5); assert(B.placeWindow.shown)
B:MoveAllFrames('place'); assert(B.editPlace.shown and not B.placeWindow.shown)
local width,rows=B:NearbyLayout(); assert(B.editPlace:GetWidth()==width)
B.db.placeWindowX=50; B:FinishMovingFrames(true); assert(B.db.placeWindowX==-200 and not B.editPlace.shown); advance(1); assert(B.placeWindow.shown)
''')
t('window rows speak for their effect only while they can be clicked','''
local f=open(); B.placeDue={{kind='use',item=13457,effect='probe',rule={id=99,how='icon',places={'all'},state='any',items={13457}}}}
B:UpdatePlaceOffers(); assert(B:PlaceOwns('probe'))
row(1).attrs['state-safety']='blocked'; assert(not B:PlaceOwns('probe')); row(1).attrs['state-safety']='ready'
f:Hide(); assert(not B:PlaceOwns('probe'))
''')
t('an automatic swap shows a short line and the window leaves again','''
B:SetPlaceWindowShown(true); on('argent','auto'); go('Eastern Plaguelands'); advance(4)
local hits,shown=0,nil
for i=1,40 do if B.placeWindow and B.placeWindow.notices[1].shown and B.placeWindow.shown then hits=hits+1; shown=text(B.placeWindow.notices[1].text) end advance(.25) end
assert(worn(14)==12846,'swapped'); assert(hits>0 and shown:find('12846',1,true),tostring(shown)); assert(hits<=20,'brief '..hits)
assert(not B.placeWindow.shown and not B.placeWindow.equip.shown)
''')
t('an item applied by the BuffTap key gets a line once it is confirmed','''
on('argent','queue'); B:SetPlaceWindowShown(true); go('Eastern Plaguelands'); advance(5); assert(row(1).queued)
B:PlaceClick(row(1).action); advance(1); assert(worn(14)==12846)
assert(B.placeWindow.shown and B.placeWindow.notices[1].shown); advance(6); assert(not B.placeWindow.shown)
''')
t('the look follows the Nearby window settings','''
B.version='1.0.0-beta1'; local f=open(); B:TogglePlaceWindowSample(); assert(row(5).shown and not row(6))
B:VisualSetting('nearbyRows',7); assert(row(7) and row(6).shown and row(6).attrs.type1==nil)
B:VisualSetting('nearbyRows',3); assert(row(3).shown and not row(4).shown and f.track.shown)
B:VisualSetting('nearbyWidth',300); assert(row(1):GetWidth()==300 and f.more:GetWidth()==300)
B:VisualSetting('nearbyFontSize',16); assert(row(1):GetHeight()>=36,row(1):GetHeight())
B.db.nearbyHideHeader=true; B.db.nearbyKeepLine=false; B:UpdatePlaceWindow(); assert(f.headerShown==false and f.lineShown==false)
f.IsMouseOver=function() return true end; B:UpdatePlaceWindow(); assert(f.headerShown and f.lineShown)
''')
t('changing the scale keeps the corner in place','''
local f=open(); B.db.placeWindowX=-200; B.db.placeWindowY=100; local x,y
local set=f.SetPoint; f.SetPoint=function(self,p,rel,rp,px,py) x,y=px,py; return set(self,p,rel,rp,px,py) end
B:VisualSetting('nearbyScale',1.25); assert(x==-160 and y==80)
local px,py=UIParent:GetCenter(); f.GetLeft=function() return (px-200)/1.25 end; f.GetTop=function() return (py+100)/1.25 end
B:SavePlaceWindowPosition(f); assert(math.abs(B.db.placeWindowX+200)<1e-6 and math.abs(B.db.placeWindowY-100)<1e-6)
''')
t('an effect scrolled out of view goes back to the usual reminder','''
B.db.placeEnabled=true; open()
local list={}; for i=1,6 do list[i]={kind='wear',slot=i,item=12846,rule={id=i,how='icon',places={'all'},state='any',items={12846}}} end
list[7]={kind='use',slot=7,item=13457,effect='food',rule={id=7,how='icon',places={'all'},state='any',items={13457}}}
B.placeDue=list; B.placeQueueDue=nil; B:UpdatePlaceOffers()
assert(B.placeOwned.food=='window' and not B:PlaceWindowOffers('food') and not B:PlaceOwns('food'),'not visible, so not held back')
assert(B:PlaceWindowOffers(),'the window itself still counts as visible')
local refreshes,old=0,B.RequestRefresh
function B:RequestRefresh(why,...) if why=='situational' then refreshes=refreshes+1 end return old(self,why,...) end
B:ScrollPlaceWindow(-1); assert(refreshes==0,'nothing changed hands yet')
B:ScrollPlaceWindow(-1); assert(B:PlaceWindowOffers('food') and B:PlaceOwns('food') and refreshes==1)
B:ScrollPlaceWindow(1); assert(not B:PlaceOwns('food') and refreshes==2)
''')
t('a reload during combat builds the window once the fight ends','''
on('argent'); go('Eastern Plaguelands'); combat=true; fire('PLAYER_REGEN_DISABLED')
B:SyncPlaces(); advance(5); assert(B.placeWindow==nil or not B.placeWindow.shown,'nothing is built in combat')
combat=false; fire('PLAYER_REGEN_ENABLED'); advance(5); assert(B.placeWindow and B.placeWindow.shown and row(1).action.item==12846)
''')

# ---------- Independent review of beta12 ----------
REVIEW='''
function rule(id,data) local r={id=id,enabled=true,places={'all'},state='any',group='any',how='icon'}
 for k,v in pairs(data) do r[k]=v end; if not r.kind then r.after=r.after or 'remind' end
 B.db.placeEnabled=true; B.db.placeRules[#B.db.placeRules+1]=r; B:SyncPlaces(); return r end
function sent(id) local n=0; for _,e in ipairs(equips) do if tonumber(tostring(e[1]):match('item:(%d+)'))==id then n=n+1 end end return n end
-- Two pieces ready: the belt goes first, the trinket second.
function two() pack[2]=LINK(7052); gear[6]=LINK(600); on('argent'); on('swimbelt'); B.db.placeWindowAuto=false; B:SetPlaceWindowShown(true)
 go('Eastern Plaguelands'); swimming=true; fire('ZONE_CHANGED'); advance(5); assert(#B:PlaceEquipPlan()==2,#B:PlaceEquipPlan()) end
function trinketRule() for _,r in ipairs(B.db.placeRules) do if r.slot==14 or r.slot==13 then return r end end end
function away() B.placeWindow.IsMouseOver=function() return false end; B:UpdatePlaceWindow() end
'''
def review(name,code): t('beta12 review: '+name,REVIEW+code)

review('scrolling never shows one item over the click area of another','''
B:VisualSetting('nearbyRows',2); B.db.optionsReduceMotion=false; B.db.nearbyAnimate=true
local ids={13457,6372,9088}; for i,id in ipairs(ids) do COUNT[id]=3; rule(i,{kind='use',items={id}}) end
B:SetPlaceWindowShown(true); advance(5); assert(row(1).shown and row(2).shown and not row(3),'two rows')
local moved,late=0,{}
for i=1,2 do row(i).face.CreateAnimationGroup=function()
 local g={}; function g:CreateAnimation(kind) if kind=='Translation' then moved=moved+1 end
  return setmetatable({},{__index=function() return function() end end}) end
 function g:SetScript(_,fn) late[#late+1]=fn end; function g:IsPlaying() return true end; function g:Stop() end; function g:Play() end
 return g end end
local function agree() for i=1,2 do local r=row(i); assert(r.action and r.attrs.item=='item:'..r.action.item,'armed for what it lists')
 assert(text(r.name)==B:PlaceActionTitle(r.action),'art says the same') end end
agree(); assert(row(2).action.item==ids[2])
B:ScrollPlaceWindow(-1); agree(); assert(row(2).action.item==ids[3]); assert(moved==0,'the art slid away from its click area')
B:ScrollPlaceWindow(1); B:ScrollPlaceWindow(-1); agree(); assert(moved==0)
assert(tap(row(2))=='item:'..ids[3],'a click right after scrolling takes the visible item')
advance(3); B:ScrollPlaceWindow(1); tap(row(1),'RightButton'); advance(.5)
assert(B.placeVisits[1].hidden and not B.placeVisits[2].hidden,'right click hides the visible one')
combat=true; fire('PLAYER_REGEN_DISABLED'); for i=1,2 do row(i).attrs.type1=nil end
for _,fn in ipairs(late) do fn() end; assert(row(1).attrs.type1==nil and row(2).attrs.type1==nil,'nothing is armed late')
''')
review('a gear row clicked right after scrolling wears the visible piece','''
B:VisualSetting('nearbyRows',2); pack[3]=LINK(11122); rule(90,{slot=13,items={11122}}); two=nil; pack[2]=LINK(7052); gear[6]=LINK(600); on('argent'); on('swimbelt')
B:SetPlaceWindowShown(true); go('Eastern Plaguelands'); swimming=true; fire('ZONE_CHANGED'); advance(5); assert(row(2).shown and not row(3) and B.placeWindow.track.shown)
local first=row(1).action.item; B:ScrollPlaceWindow(-1); assert(row(1).action.item~=first); local id=row(1).action.item; tap(row(1)); advance(1); assert(sent(id)==1 and #equips==1)
''')
review('a rule switched to Remind only stops its own step','''
two(); B:StartPlaceEquip(); assert(sent(7052)==1 and sent(12846)==0); trinketRule().how='remind'; advance(6)
assert(worn(6)==7052 and sent(12846)==0 and worn(14)==501 and not B.placeBatch,'not authorized any more')
assert(said('Item 12846') and said('Put it on yourself'))
''')
review('another copy of the same item is not a stand-in','''
two(); B:StartPlaceEquip(); pack[1]=LINK(12846,911); fire('BAG_UPDATE_DELAYED'); advance(6)
assert(worn(6)==7052 and sent(12846)==0 and not B.placeBatch); assert(said('Item 12846') and said("Can't confirm"))
''')
review('the same copy still goes on after moving to another bag slot, ahead of a twin ID','''
two(); B:StartPlaceEquip(); pack[9]=pack[1]; pack[1]=nil; fire('BAG_UPDATE_DELAYED'); advance(3)
assert(worn(14)==12846 and sent(12846)==1 and not B.placeBatch)
''')
review('a foreign copy that turns up in the slot does not count as done','''
two(); B:StartPlaceEquip(); advance(.31); refuse=true
for i=1,20 do if sent(12846)==0 then advance(.1) end end; assert(sent(12846)==1)
gear[14]=LINK(12846,911); fire('PLAYER_EQUIPMENT_CHANGED'); advance(1); assert(B.placeBatch,'still waiting for the copy it asked for')
advance(8); assert(not B.placeBatch and said('Item 12846'))
''')
review('an unreadable identity leaves the piece alone','''
two(); B:StartPlaceEquip(); local id=C_Item.GetItemGUID
C_Item.GetItemGUID=function(l) if not l.equipmentSlotIndex and l.slotIndex==1 then return nil end return id(l) end
fire('BAG_UPDATE_DELAYED'); advance(8); assert(sent(12846)==0 and not B.placeBatch and said('Item 12846'))
''')
review('restoring while a step settles still brings back the original','''
two(); local swap=C_Item.EquipItemByName; local held
C_Item.EquipItemByName=function(...) if not held then held={...}; equips[#equips+1]=held else swap(...) end end
B:StartPlaceEquip(); assert(B.placeBatch and B:PlaceGearMemory()[6].request); B:RestoreUsualGear(); assert(not B.placeBatch)
swap(unpack(held)); advance(8); assert(worn(6)==600 and worn(14)==501 and sent(12846)==0 and not B:PlaceGearMemory()[6])
''')
review('with the window off a lower BuffTap key rule gets the effect','''
for _,def in ipairs(B.Buffs) do B.db.buffs[def.key]=false end; B.button.attrs['state-safety']='ready'; COUNT[13457]=3; local a=rule(1,{kind='use',items={13457}}); local b=rule(2,{kind='use',items={13457},how='queue'})
B:SetPlaceWindowShown(true); advance(5); assert(B.placeStatus[1]=='due' and B.placeStatus[2]=='waiting' and not B.placeQueueDue)
SlashCmdList.BUFFTAP('here'); assert(B.db.placeWindow==false and B.db.placeEnabled); advance(1)
assert(B.placeStatus[2]=='due' and B.placeQueueDue and B.placeQueueDue[1].rule==b,'the key rule gets its turn'); assert(B.placeStatus[1]=='due')
advance(2); B:Refresh(); assert(B.action,tostring(B.reason)); assert(B.action.source=='place' and B.action.place.rule==b,'on the main reminder')
SlashCmdList.BUFFTAP('here'); advance(1); assert(B.placeStatus[1]=='due' and B.placeStatus[2]=='waiting' and not B.placeQueueDue and row(1).action.rule==a)
buff(17543,3000); SlashCmdList.BUFFTAP('here'); advance(1); assert(not B.placeQueueDue and B.placeStatus[1]=='active','an active effect is no gap')
''')
review('with the window off a lower BuffTap key rule gets the gear slot','''
gear[13]=nil; pack[3]=LINK(13209); local a=rule(1,{slot=14,items={12846}}); local b=rule(2,{slot=14,items={13209},how='queue'})
B:SetPlaceWindowShown(true); advance(5); assert(B.placeStatus[1]=='due' and B.placeStatus[2]=='waiting' and not B.placeQueueDue)
B:SetPlaceWindowShown(false); advance(1); assert(B.placeStatus[2]=='due' and B.placeQueueDue and B.placeQueueDue[1].rule==b)
B:SetPlaceWindowShown(true); advance(1); assert(B.placeStatus[1]=='due' and B.placeStatus[2]=='waiting' and not B.placeQueueDue)
tap(row(1)); advance(1); assert(worn(14)==12846); B:SetPlaceWindowShown(false); advance(1)
assert(B.placeStatus[1]=='worn' and not B.placeQueueDue,'gear already on keeps its slot')
''')
review('gear that may bind is left out of the batch and keeps its own row','''
unbound[12846]=true; two=nil; pack[2]=LINK(7052); gear[6]=LINK(600); on('argent'); on('swimbelt'); B.db.placeWindowAuto=false; B:SetPlaceWindowShown(true)
go('Eastern Plaguelands'); swimming=true; fire('ZONE_CHANGED'); advance(5)
local plan,left=B:PlaceEquipPlan(); assert(#plan==1 and plan[1].item==7052 and #left==1 and left[1].action.item==12846 and left[1].why:find('bind'))
local lines={}; local add=GameTooltip.AddLine; GameTooltip.AddLine=function(s,l,...) lines[#lines+1]=l; return add and add(s,l,...) end
B.placeWindow.equip.scripts.OnEnter(B.placeWindow.equip); GameTooltip.AddLine=add; local all=table.concat(lines,'|'); assert(all:find('Item 12846 %- .*bind'),all)
B:StartPlaceEquip(); advance(3); assert(worn(6)==7052 and sent(12846)==0)
B:UpdatePlaceWindow(); local r; for i=1,5 do if row(i).action and row(i).action.item==12846 then r=row(i) end end
assert(r,'still offered on its own'); tap(r); advance(1); assert(sent(12846)==1)
''')
review('a piece that turns out to be unbound after the click is not equipped','''
two(); B:StartPlaceEquip(); unbound[12846]=true; fire('BAG_UPDATE_DELAYED'); advance(6)
assert(worn(6)==7052 and sent(12846)==0 and not B.placeBatch and said('bind'))
''')
review('nothing is sent when every piece may bind','''
unbound[12846]=true; on('argent'); open(); go('Eastern Plaguelands'); advance(5); assert(#B:PlaceEquipPlan()==0)
B.placeWindow.equip.scripts.OnClick(B.placeWindow.equip); advance(2); assert(#equips==0 and not B.placeBatch and B.placeWindow.equip.shown)
''')
review('Restore usual gear stays after the last piece and leaves once used','''
on('argent'); B:SetPlaceWindowShown(true); go('Eastern Plaguelands'); advance(5); assert(B.db.placeWindowAuto and B.placeWindow.shown)
B:StartPlaceEquip(); advance(4); away(); advance(3); assert(worn(14)==12846)
local f=B.placeWindow; assert(f.shown and f.restore.shown and f.restore.enabled~=false,'reachable'); assert(not row(1).shown and not f.empty.shown)
f.restore.scripts.OnClick(f.restore); advance(4); assert(gear[14]==LINK(501,77),'the exact original'); assert(not next(B:PlaceGearMemory()) and not f.shown)
''')
review('closing the window beats a pending restore, and a refused restore keeps its record','''
on('argent'); B:SetPlaceWindowShown(true); go('Eastern Plaguelands'); advance(5); B:StartPlaceEquip(); advance(4); assert(B.placeWindow.shown)
refuse=true; B.placeWindow.restore.scripts.OnClick(B.placeWindow.restore); advance(20); assert(B:PlaceGearMemory()[14] and B:PlaceGearMemory()[14].usualGUID=='copy:'..LINK(501,77))
B.placeWindow.close.scripts.OnClick(B.placeWindow.close); advance(3); assert(not B.placeWindow.shown and B:PlaceGearMemory()[14])
refuse=false; B:RestoreUsualGear(); advance(4); assert(gear[14]==LINK(501,77))
''')
review('gear changed by a rule or the BuffTap key does not hold the window open','''
on('argent','auto'); B:SetPlaceWindowShown(true); go('Eastern Plaguelands'); advance(20)
assert(worn(14)==12846 and (B:PlaceGearRestorable()) and not select(2,B:PlaceGearRestorable()) and not B.placeWindow.shown)
''')
review('the restore-only window holds still under the mouse and returns after a reload','''
on('argent'); B:SetPlaceWindowShown(true); go('Eastern Plaguelands'); advance(5); B:StartPlaceEquip(); advance(4); assert(B.placeWindow.shown)
local f=B.placeWindow; f.IsMouseOver=function() return true end; COUNT[13457]=3; rule(50,{kind='use',items={13457}}); advance(3)
assert(f.restore.shown and not f.equip.shown and not f.empty.shown and not row(1).shown,'layout unchanged')
f.IsMouseOver=function() return false end; B:UpdatePlaceWindow(); assert(row(1).shown and f.equip.shown and f.restore.shown)
B.db.placeRules[2].enabled=false; B:InitPlaces(); advance(5); assert(f.shown and f.restore.shown and not row(1).shown,'the saved record is enough')
''')
review('a usual item left in the bank does not hold the window open','''
on('argent'); B:SetPlaceWindowShown(true); go('Eastern Plaguelands'); advance(5); B:StartPlaceEquip(); advance(4); assert(B.placeWindow.shown)
for i=1,16 do if pack[i]==LINK(501,77) then pack[i]=nil end end; fire('BAG_UPDATE_DELAYED'); advance(3); assert(not B.placeWindow.shown and B:PlaceGearMemory()[14])
''')
review('no window is held open or batch started in stealth','''
on('argent'); B:SetPlaceWindowShown(true); go('Eastern Plaguelands'); advance(5); B:StartPlaceEquip(); advance(4); assert(B.placeWindow.shown)
B.Stealthed=function() return true end; B:UpdatePlaceWindow(); assert(not B.placeWindow.shown)
''')
review('a loading screen between two steps delays the next one','''
two(); B:StartPlaceEquip(); B.loadingUntil=now+3; advance(2.5); assert(B.placeBatch and sent(12846)==0 and #prints==0)
advance(4); assert(worn(14)==12846 and not B.placeBatch and not said('Not needed'))
''')

# ---------- Independent verification of beta13 ----------
V13=REVIEW+'''
for _,def in ipairs(B.Buffs) do B.db.buffs[def.key]=false end; B.button.attrs['state-safety']='ready'
function queued() return B.placeQueueDue and B.placeQueueDue[1] end
function window(v) B:SetPlaceWindowShown(v); advance(1.5) end
-- Belt, first trinket slot and second trinket slot, all ready for one batch.
function three() pack[2]=LINK(7052); gear[6]=LINK(600); pack[3]=LINK(11122); rule(1,{slot=6,items={7052}}); rule(2,{slot=13,items={11122}}); rule(3,{slot=14,items={12846}})
 B.db.placeWindowAuto=false; B:SetPlaceWindowShown(true); advance(5); assert(#B:PlaceEquipPlan()==3,#B:PlaceEquipPlan()) end
-- The same item with the same enchant, told apart only by a later part of its link.
function twin(id) return (LINK(id):gsub(':0:60|',':5:60|')) end
function reads() local n,old=0,C_Container.GetContainerNumSlots; C_Container.GetContainerNumSlots=function(bag) if bag==0 then n=n+1 end return old(bag) end; return function() local x=n; n=0; return x end end
'''
def verify(name,code): t('beta13 verification: '+name,V13+code)

for how in ('queue','auto'):
    verify('two hidden click rules do not block a third rule set to '+how,f'''
pack[2]=LINK(13209); pack[3]=LINK(11122); rule(1,{{slot=14,items={{12846}}}}); rule(2,{{slot=14,items={{13209}}}}); local c=rule(3,{{slot=14,items={{11122}},how='{how}'}})
B:SetPlaceWindowShown(true); advance(5); assert(B.placeStatus[1]=='due' and B.placeStatus[3]=='waiting' and not queued() and #equips==0)
window(false); if '{how}'=='queue' then assert(queued() and queued().rule==c,'on the key'); advance(1); assert(B.action and B.action.source=='place' and B.action.place.rule==c)
 window(true); assert(not queued() and B.placeStatus[3]=='waiting' and row(1).action.rule.id==1)
else advance(10); assert(worn(14)==11122 and #equips==1) end
''')
verify('a hidden rule does not reserve the only copy for its slot','''
rule(1,{slot=13,items={12846}}); local b=rule(2,{slot=14,items={12846},how='queue'}); B:SetPlaceWindowShown(true); advance(5)
assert(B.placeStatus[1]=='due' and B.placeStatus[2]=='waiting' and not queued()); window(false)
assert(queued() and queued().rule==b and #B.placeQueueDue==1); B:PlaceClick(queued()); advance(5); assert(worn(14)==12846 and worn(13)==500 and #equips==1)
''')
verify('a hidden rule does not mask your usual item on the BuffTap key','''
local r=on('argent','queue','remind'); B:SetPlaceWindowShown(false); go('Eastern Plaguelands'); advance(5); B:PlaceClick(queued()); advance(2); assert(worn(14)==12846)
go('Stormwind City'); advance(60); assert(queued() and queued().kind=='back','return is offered')
pack[4]=LINK(11122); rule(50,{slot=14,items={11122}}); advance(5); assert(queued() and queued().kind=='back','still offered')
advance(1); assert(B.action and B.action.source=='place' and B.action.place.kind=='back'); B:PlaceClick(B.action.place); advance(3)
assert(gear[14]==LINK(501,77) and sent(11122)==0 and not B:PlaceGearMemory()[14])
''')
verify('same-effect routing, the everyday reminder and active auras still behave','''
COUNT[13457]=3; rule(1,{kind='use',items={13457}}); rule(2,{kind='use',items={13457}}); local c=rule(3,{kind='use',items={13457},how='queue'})
window(false); advance(4); assert(queued() and queued().rule==c and #B.placeQueueDue==1); buff(17543,3000); advance(3); assert(not queued() and B.placeStatus[1]=='active')
''')
verify('an ambiguous piece is named and the next independent piece still goes on','''
three(); B:StartPlaceEquip(); assert(sent(7052)==1); pack[5]=twin(11122); fire('BAG_UPDATE_DELAYED'); advance(8)
assert(sent(11122)==0 and worn(13)==500 and worn(6)==7052 and not B.placeBatch); assert(worn(14)==12846,'independent piece'); assert(said("can't tell your copies of") and said('Item 11122'))
assert(not said('Still to equip'))
''')
verify('combat still stops everything after an ambiguous piece','''
three(); B:StartPlaceEquip(); pack[5]=twin(11122); combat=true; B.placeWindow.scripts.OnEvent(B.placeWindow,'PLAYER_REGEN_DISABLED'); advance(8)
assert(#equips==1 and not B.placeBatch and said('combat started')); combat=false; advance(5); assert(#equips==1)
''')
verify('an off hand that became impossible says so','''
LOC[900]='INVTYPE_2HWEAPON'; LOC[901]='INVTYPE_SHIELD'; gear[16]=LINK(700); gear[17]=LINK(910); LOC[910]='INVTYPE_SHIELD'; gear[6]=LINK(600); pack[2]=LINK(7052); pack[3]=LINK(901)
rule(1,{slot=6,items={7052}}); rule(2,{slot=17,items={901}}); B:SetPlaceWindowShown(true); advance(5); assert(#B:PlaceEquipPlan()==2)
B:StartPlaceEquip(); gear[16]=LINK(900); advance(8); assert(sent(901)==0 and said('Blocked by your other hand'))
''')
verify('an unreadable state during loading waits, a confirmed one stops','''
two(); B:StartPlaceEquip(); local dead=UnitIsDeadOrGhost; UnitIsDeadOrGhost=function() return nil end; B.loadingUntil=now+2; advance(1.5)
assert(B.placeBatch and sent(12846)==0 and #prints==0,'waits'); UnitIsDeadOrGhost=dead; advance(4); assert(worn(14)==12846 and not B.placeBatch)
''')
verify('loading keeps the five second limit and death stops at once','''
two(); B:StartPlaceEquip(); B.loadingUntil=now+30; advance(8); assert(not B.placeBatch and sent(12846)==0 and said('Still to equip'))
''')
verify('death during loading stops at once','''
two(); B:StartPlaceEquip(); UnitIsDeadOrGhost=function() return true end; B.loadingUntil=now+30; advance(1.5); assert(not B.placeBatch and sent(12846)==0 and said('Still to equip'))
''')
verify('one window update reads incomplete bags at most once','''
on('argent'); B:SetPlaceWindowShown(true); go('Eastern Plaguelands'); advance(5); B:StartPlaceEquip(); advance(4); assert(B.placeWindow.shown and not row(1).shown)
local at; for i=1,16 do if pack[i]==LINK(501,77) then at=i end end; local usual=pack[at]
local count=reads(); B:PlaceGearRestorable(); count(); B:UpdatePlaceWindow(); assert(count()==0,'a complete cache is reused')
pack[at]=nil; local slots=C_Container.GetContainerNumSlots; local blind=true; C_Container.GetContainerNumSlots=function(bag) if bag==1 and blind then return nil end return slots(bag) end
fire('BAG_UPDATE_DELAYED'); count(); B:UpdatePlaceWindow(); local n=count(); assert(n==1,'reads '..n); assert(B.placeWindow.shown,'unknown is not gone')
blind=false; pack[at]=usual; fire('BAG_UPDATE_DELAYED'); advance(1); assert(B.placeWindow.shown); B.placeWindow.restore.scripts.OnClick(B.placeWindow.restore); advance(4); assert(gear[14]==LINK(501,77) and not B.placeWindow.shown)
''')
verify('a flight flag with full control does not stop the batch','''
three(); taxi=true; HasFullControl=function() return true end; assert(B:PlaceSwapBlocked(6)==nil)
B:StartPlaceEquip(); advance(8); assert(worn(6)==7052 and worn(13)==11122 and worn(14)==12846 and not B.placeBatch and #prints==0)
''')
verify('a real flight stops at once while loading and an unreadable one waits','''
two(); HasFullControl=function() return true end; B:StartPlaceEquip(); assert(#equips==1); B.loadingUntil=now+30; taxi=true; HasFullControl=function() return nil end
advance(1.5); assert(B.placeBatch and #equips==1,'unreadable waits'); HasFullControl=function() return false end; advance(.7)
assert(not B.placeBatch and #equips==1 and said('Still to equip'))
''')
# One piece lands under another ID just before a fight.
LANDED='''
three(); local id=C_Item.GetItemGUID; C_Item.GetItemGUID=function(l) if l.equipmentSlotIndex==6 and FAKE then return FAKE end return id(l) end
local swap=C_Item.EquipItemByName; C_Item.EquipItemByName=function(what,slot) equips[#equips+1]={what,slot}; if slot==6 then FAKE='another'; pack[2]=gear[6]; gear[6]=LANDS or what end end
function stopped() combat=true; B.placeWindow.scripts.OnEvent(B.placeWindow,'PLAYER_REGEN_DISABLED')
 for _,line in ipairs(prints) do if tostring(line):find('Still to equip',1,true) then return tostring(line) end end end
'''
verify('an identical copy that is already on is not listed when a fight starts',LANDED+'''
B:StartPlaceEquip(); local line=stopped(); assert(line:find('Item 11122') and line:find('Item 12846') and not line:find('Item 7052'),line); assert(#equips==1)
assert(B:PlaceGearMemory()[6] and B:PlaceGearMemory()[6].usualGUID=='copy:'..LINK(600))
''')
verify('a different or unreadable copy is still listed when a fight starts',LANDED+'''
LANDS=LINK(7052,911); B:StartPlaceEquip(); local line=stopped(); assert(line:find('Item 7052') and line:find('Item 11122'),line)
''')

t('gear emphasis follows availability and panel respects transparent backgrounds','''
on('argent'); local f=open(); go('Eastern Plaguelands'); advance(5)
local equip,restore,alpha
f.equip.text.SetTextColor=function(_,r,g,b) equip=r end
f.restore.text.SetTextColor=function(_,r,g,b) restore=r end
f.panel.SetColorTexture=function(_,r,g,b,a) alpha=a end
B:VisualSetting('nearbyOpacity',0); B:UpdatePlaceWindow()
assert(alpha==0 and equip==1 and restore<1)
assert(row(1):GetHeight()>=30 and f.equip.enabled~=false and not f.restore.enabled)
tap(row(1)); advance(3); B:UpdatePlaceWindow()
assert(restore==1 and f.restore.shown and f.restore.enabled~=false)
''')
