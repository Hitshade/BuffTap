from test_places import GEAR
from test_bufftap import test
FISH=GEAR+r'''
local info=C_Item.GetItemInfoInstant
C_Item.GetItemInfoInstant=function(id) if id==6256 then return id,'Weapon','','INVTYPE_2HWEAPON',1,2,20 end; if id==800 or id==801 then return id,'Weapon','','INVTYPE_WEAPON',1,2,7 end; if id==802 then return id,'Armor','','INVTYPE_SHIELD',1,4,6 end; if id==803 then return id,'Weapon','','INVTYPE_2HWEAPON',1,2,8 end; return info(id) end
channel=nil; function UnitChannelInfo() return channel end
gear[16]=LINK(800,5); gear[17]=LINK(802)
function setup(how,wait) B.db.placeEnabled=true; local r=assert(B:AddPlacePreset('fishing')); r.how=how or 'icon'; r.wait=wait or 60; B:PlaceRulesChanged(r.id); advance(8); return r end
-- A pole pushes both hands into the bags, one step at a time.
function pole() pack[6]=gear[17]; gear[17]=nil; fire('PLAYER_EQUIPMENT_CHANGED'); advance(.3); pack[7]=gear[16]; gear[16]=LINK(6256); fire('PLAYER_EQUIPMENT_CHANGED'); advance(1) end
function cast(n) channel='Fishing'; B.placeEvents.scripts.OnEvent(B.placeEvents,'UNIT_SPELLCAST_CHANNEL_START','player','c',7620); advance(n or 10); channel=nil; B.placeEvents.scripts.OnEvent(B.placeEvents,'UNIT_SPELLCAST_CHANNEL_STOP','player','c',7620); advance(.3) end
function reload() B.placeFishing=nil; B.placeHandsSeen=nil; B.placeHandsGo=nil; B.placeVisits=nil; B.placePending=nil; B.placeDue=nil; B.placeReadyAt=GetTime()+3; B:InitPlaces() end
function half(how) local r=setup(how); pole(); cast(); if how=='auto' then advance(55) else advance(62); click() end; for i=1,120 do if worn(16)~=800 then advance(.1) end end; assert(worn(16)==800 and not worn(17)); return r end
function both() return worn(16)==800 and worn(17)==802 end
'''
def t(name,code,**k): test('Fishing: '+name,FISH+code,**k)

t('one click puts both hands back after a minute without a cast','''
setup(); pole(); advance(120); assert(not icon(),'never cast'); cast(); advance(40); assert(not icon()); cast(); advance(55); assert(not icon(),'the wait restarts with each cast'); advance(6)
local a=icon(); assert(a and a.hands and a.item==800 and B:PlaceActionTitle(a):find('back on')); assert(#equips==0); click(); advance(4)
assert(both() and #equips==2 and not icon() and #prints==0); assert(not next(B:PlaceGearMemory())); advance(60); assert(#equips==2)
''')
t('the chosen wait is used and a shared setup keeps only known waits','''
local r=setup('icon',300); pole(); cast(); advance(200); assert(not icon()); advance(101); assert(icon())
r.wait=7; r.items={5}; B:InitPlaces(); r=B.db.placeRules[1]; assert(r.kind=='fishing' and r.wait==60 and #r.items==0 and r.slot==nil and r.after==nil)
''')
for name,code in (('mounting up','mount(true)'),('leaving the zone',"go('Elwynn Forest')"),('finishing a fight',"combat=true; fire('PLAYER_REGEN_DISABLED'); assert(not icon()); combat=false; fire('PLAYER_REGEN_ENABLED')")):
    t(name+' skips the wait',f"setup(); pole(); cast(); advance(5); assert(not icon()); {code}; advance(1); assert(icon()); click(); advance(4); assert(both())")
t('automatic swaps both hands without a click and says so once','''
setup('auto'); pole(); cast(); advance(68); assert(both() and #equips==2 and #prints==1,#prints)
''')
t('a two-handed weapon comes back alone','''
gear[16]=LINK(803); gear[17]=nil; setup(); pole(); cast(); advance(62); click(); advance(4); assert(worn(16)==803 and worn(17)==nil and #equips==1)
''')
t('two copies of one weapon go back to both hands','''
gear[17]=LINK(800,5); setup(); pole(); cast(); advance(62); click(); advance(4); assert(worn(16)==800 and worn(17)==800 and #equips==2)
''')
t('a fight between the two hands finishes the job afterwards','''
setup(); pole(); cast(); advance(62); click(); combat=true; fire('PLAYER_REGEN_DISABLED'); advance(20); assert(worn(16)==800 and not worn(17))
combat=false; fire('PLAYER_REGEN_ENABLED'); advance(4); assert(both())
''')
t('hiding lasts until the next cast and remind only never swaps','''
local r=setup(); pole(); cast(); advance(62); click('RightButton'); advance(100); assert(not icon()); cast(); advance(62); assert(icon())
r.how='remind'; B:PlaceRulesChanged(r.id); advance(1); assert(icon()); click(); advance(4); assert(#equips==0)
''')
t('weapons not known, sold or left off are never guessed','''
gear[16]=LINK(6256); gear[17]=nil; local r=setup(); cast(); advance(70); assert(not icon() and B.placeStatus[r.id]=='noweapons')
gear[16]=LINK(800); fire('PLAYER_EQUIPMENT_CHANGED'); advance(3); assert(B:PlaceHands().main.item==800 and not B:PlaceHands().off); gear[16]=LINK(6256); fire('PLAYER_EQUIPMENT_CHANGED'); cast(); advance(70); assert(not icon() and B.placeStatus[r.id]=='missing')
''')
t('taking the off-hand off yourself is respected','''
setup(); pack[8]=gear[17]; gear[17]=nil; fire('PLAYER_EQUIPMENT_CHANGED'); advance(30); assert(#equips==0 and not B:PlaceHands().off)
''')
t('a refused swap stops after three tries and waits for a click','''
setup('auto'); pole(); cast(); refuse=true; advance(90); assert(#equips==3,#equips); local a=icon(); assert(a and a.note=='failed'); refuse=false; click(); advance(4); assert(both())
''')
t('a reload with the pole on still brings the weapons back','''
setup(); pole(); cast(); reload(); advance(66); assert(icon()); click(); advance(4); assert(both())
''')
t('on the main reminder the press puts both hands back','''
setup('queue'); pole(); cast(); advance(62); assert(not icon() and B.placeQueueDue and B.placeQueueDue[1].hands); B:PlaceClick(B.placeQueueDue[1]); advance(4); assert(both())
''')
t('without the rule nothing is remembered and a profile reset keeps what is','''
on('argent'); advance(8); assert(not next(B:PlaceHands())); B.db.placeRules={}; setup(); assert(B:PlaceHands().main.item==800); assert(#equips==0); assert(B:ResetCharacterSettings()~=false); assert(B:PlaceHands().main.item==800 and B:PlaceHands().off.item==802)
''')

t('the page shows Wait only for this rule and keeps your location out of the conditions','''
B:Options(); local f=B.options; f.selectTab(16); local r=setup(); f.placeSelected=r.id; B:UpdatePlacePage()
assert(f.placeWait.shown~=false and f.placeWait:GetText()=='1 minute' and f.placeAfter.shown==false and f.placeSlot.shown==false)
local other=on('argent'); f.placeSelected=other.id; B:UpdatePlacePage(); assert(f.placeWait.shown==false and f.placeSlot.shown~=false)
for _,c in ipairs(B:PlacePresetChoices()) do assert(c.key~='fishing') end
assert(f.placeHere:GetText():find('Stormwind City',1,true))
''')

t('two identical weapons fill both hands whichever copy the game picks first',"""
local function copy(n) return (LINK(800,5):gsub(':60|h',':'..n..'|h')) end
gear[16]=copy(60); gear[17]=copy(61); setup(); pole(); cast(); advance(62)
C_Item.EquipItemByName=function(what,slot) equips[#equips+1]=slot; for i=1,16 do if pack[i] and pack[i]:find('item:800:') then pack[i],gear[slot]=gear[slot],pack[i]; fire('PLAYER_EQUIPMENT_CHANGED'); return end end end
click(); advance(5); assert(worn(16)==800 and worn(17)==800 and gear[16]~=gear[17] and #equips==2,#equips)
""")
t('switching the rule off halfway keeps the shield and asks before it goes on',"""
local r=setup(); pole(); cast(); advance(62); click(); advance(.4); assert(worn(16)==800 and not worn(17)); r.enabled=false; B:PlaceRulesChanged(r.id); advance(20)
assert(not worn(17) and B:PlaceHands().off.item==802 and B:PlaceHands().back); r.enabled=true; B:PlaceRulesChanged(r.id); advance(6)
assert(#equips==1); local a=icon(); assert(a and a.slot==17 and a.item==802); click(); advance(2); assert(both() and not B:PlaceHands().back)
""")
t('a reload halfway lets the same Automatic rule finish and no other',"""
local r=setup('auto'); pole(); cast(); advance(58); for i=1,60 do if worn(16)~=800 then advance(.1) end end; assert(worn(16)==800 and not worn(17)); B.db.placeEnabled=false; B:SyncPlaces(); B.db.placeEnabled=true; B:SyncPlaces(); advance(6); assert(both())
gear[17],pack[9]=nil,gear[17]; B:PlaceHands().back={terms='99'}; fire('PLAYER_EQUIPMENT_CHANGED'); advance(8); assert(not worn(17) and icon() and icon().slot==17)
""")
t('an off-hand that is refused three times stays known and can be clicked',"""
setup(); pole(); cast(); advance(62); click(); advance(.4); refuse=true; advance(40); assert(worn(16)==800 and #equips==4,#equips)
assert(B:PlaceHands().off.item==802 and icon() and icon().slot==17 and icon().note=='failed'); refuse=false; click(); advance(2); assert(both())
""")
t('hiding a waiting off-hand gives it up',"""
local r=setup(); pole(); cast(); advance(62); click(); advance(.4); refuse=true; advance(40); click('RightButton'); advance(30); refuse=false; assert(not icon() and not worn(17) and #equips==4 and not B:PlaceHands().back)
""")
t('a hand that cannot be read is never taken for empty',"""
setup(); local real=GetInventoryItemID; GetInventoryItemID=function(u,slot) if slot==17 then return nil end; return real(u,slot) end; fire('PLAYER_EQUIPMENT_CHANGED'); advance(20)
assert(B:PlaceHands().off.item==802); GetInventoryItemID=real; pole(); cast(); advance(62); click(); advance(4); assert(both())
""")
t('a slow pole swap does not forget the shield',"""
setup(); pack[6]=gear[17]; gear[17]=nil; fire('PLAYER_EQUIPMENT_CHANGED'); advance(5); pack[7]=gear[16]; gear[16]=LINK(6256); fire('PLAYER_EQUIPMENT_CHANGED'); cast(); advance(62); click(); advance(4); assert(both())
""")
t('other channels and an old cast do not count as fishing',"""
local r=setup(); pole(); channel='Evocation'; local h=B.placeEvents.scripts.OnEvent; h(B.placeEvents,'UNIT_SPELLCAST_CHANNEL_START','player','c',12051); advance(3); channel=nil; h(B.placeEvents,'UNIT_SPELLCAST_CHANNEL_STOP','player','c',12051); advance(90); assert(not icon())
cast(); r.enabled=false; B:PlaceRulesChanged(r.id); gear[16],pack[7]=pack[7],gear[16]; gear[17],pack[6]=pack[6],nil; r.enabled=true; B:PlaceRulesChanged(r.id); advance(5); pole(); advance(100); assert(not icon() and #equips==0)
""")
t('a dismissal survives leaving the place and coming back',"""
local r=setup(); r.places={'zone:1519'}; B:PlaceRulesChanged(r.id); pole(); cast(); advance(64); assert(icon()); click('RightButton'); go('Elwynn Forest'); advance(40); go('Stormwind City'); advance(40); assert(not icon()); cast(); advance(64); assert(icon())
""")
t('the restore command brings both hands back, and finishes a stalled off-hand',"""
setup(); pole(); cast(); advance(62); assert(B:PlaceHandsRestorable()); B:RestoreUsualGear(); advance(6); assert(both() and #equips==2 and #prints==0,#prints); advance(5); assert(not B:PlaceHandsRestorable())
pole(); cast(); advance(62); click(); advance(.4); refuse=true; advance(40); refuse=false; B:RestoreUsualGear(); advance(6); assert(both())
B:RestoreUsualGear(); assert(#prints>=1)
""")
t('a gear rule that is due for the main hand goes first',"""
local r=setup(); pole(); cast(); advance(62); assert(icon().hands); pack[10]=LINK(801); local w=B:AddPlaceItem(801); w.places={'all'}; B:PlaceRulesChanged(w.id); advance(2); assert(icon().item==801 and B.placeStatus[r.id]=='waiting')
""")
t('Consumables points to Situational',"""
B:Options(); local f=B.options; f.selectTab(5); assert(f.placePointer:GetText():find('Situational',1,true)); f.placePointerButton.scripts.OnClick(f.placePointerButton); advance(.1); assert(f.activeTab==16 and not B.db.placeEnabled)
""")

# ---- beta19 reviews ----
t('a refused off-hand does not go on after a switch to Remind only',"""
local r=half(); refuse=true; advance(40); assert(#equips==4 and icon() and icon().note=='failed'); refuse=false
r.how='remind'; B:PlaceRulesChanged(r.id); advance(30); assert(#equips==4 and not worn(17),#equips); click(); advance(3); assert(#equips==4)
assert(B:PlaceHands().off.item==802); B:RestoreUsualGear(); advance(6); assert(both())
""")
t('a refused off-hand waits for a click even with the old setting and another edit',"""
local r=half(); refuse=true; advance(40); refuse=false; r.wait=30; B:PlaceRulesChanged(r.id); advance(20); assert(#equips==4 and not worn(17)); click(); advance(3); assert(both())
""")
t('a missing off-hand that comes back later needs a new click',"""
local r=setup(); pole(); cast(); advance(62); local e=C_Item.EquipItemByName; local bank
C_Item.EquipItemByName=function(w,s) e(w,s); if not bank then for i=1,16 do if pack[i] and pack[i]:find('item:802:') then bank=pack[i]; pack[i]=nil end end end end
click(); advance(5); assert(worn(16)==800 and bank and not worn(17) and not icon()); assert(B.placeStatus[r.id]=='missing' and not B.placeHandsGo)
advance(300); pack[12]=bank; fire('BAG_UPDATE_DELAYED'); advance(10); assert(#equips==1 and not worn(17),#equips); assert(icon() and icon().slot==17); click(); advance(3); assert(both())
""")
t('a missing off-hand never goes on by itself under Remind only',"""
local r=half(); local bank; for i=1,16 do if pack[i] and pack[i]:find('item:802:') then bank=pack[i]; pack[i]=nil end end; fire('BAG_UPDATE_DELAYED'); advance(5); local n=#equips
r.how='remind'; B:PlaceRulesChanged(r.id); advance(5); pack[12]=bank; fire('BAG_UPDATE_DELAYED'); advance(20); assert(#equips==n and not worn(17)); B:RestoreUsualGear(); advance(6); assert(both())
""")
t('an unreadable bag pauses the off-hand instead of giving up',"""
half(); local real=C_Item.GetItemGUID; C_Item.GetItemGUID=function(l) if not l.equipmentSlotIndex then return nil end; return real(l) end
fire('BAG_UPDATE_DELAYED'); advance(6); local n=#equips; assert(not worn(17) and B.placeHandsGo); C_Item.GetItemGUID=real; fire('BAG_UPDATE_DELAYED'); advance(4); assert(both(),n)
""")
t('one click still finishes after a long fight',"""
half(); combat=true; fire('PLAYER_REGEN_DISABLED'); advance(400); combat=false; fire('PLAYER_REGEN_ENABLED'); advance(4); assert(both() and #equips==2)
""")
t('a reload between the hands asks again in click mode and Automatic finishes',"""
half(); reload(); advance(10); assert(#equips==1 and not worn(17) and icon() and icon().slot==17); click(); advance(3); assert(both())
""")
t('Automatic resumes a returned off-hand only while it is still Automatic',"""
local r=half('auto'); reload(); advance(8); assert(both())
""")
t('another rule never inherits the click',"""
local r=half(); r.enabled=false; B:PlaceRulesChanged(r.id); local o=assert(B:CopyPlaceRule(r.id)); o.enabled=true; B:PlaceRulesChanged(o.id); advance(20); assert(#equips==1 and not worn(17) and icon() and icon().rule.id==o.id)
""")
t('a different main hand or off-hand of your own ends the recovery',"""
half(); refuse=true; advance(40); refuse=false; gear[17]=LINK(804); fire('PLAYER_EQUIPMENT_CHANGED'); advance(10); assert(not B:PlaceHands().back and not icon() and worn(17)==804 and #equips==4)
""")
t('a cast with one pole says nothing about another',"""
local r=setup('auto'); pole(); cast(); gear[16]=LINK(6256,9); fire('PLAYER_EQUIPMENT_CHANGED'); advance(70); assert(#equips==0 and worn(16)==6256); mount(true); advance(5); assert(#equips==0); mount(false)
cast(); advance(70); assert(both())
""")
t('fishing seen before the rule or the page went off no longer counts',"""
local r=setup('auto'); local function weapons() gear[16],pack[7]=pack[7],gear[16]; gear[17],pack[6]=pack[6],nil; fire('PLAYER_EQUIPMENT_CHANGED') end
pole(); cast(); r.enabled=false; B:PlaceRulesChanged(r.id); weapons(); advance(200); pole(); r.enabled=true; B:PlaceRulesChanged(r.id); advance(100); assert(#equips==0 and worn(16)==6256)
cast(); B.db.placeEnabled=false; B:SyncPlaces(); B.db.placeEnabled=true; B:SyncPlaces(); advance(100); assert(#equips==0); cast(); advance(70); assert(both())
""")
t('a pole that cannot be identified waits, and Fishing is known without its name',"""
setup('auto'); pole(); cast(); local real=C_Item.GetItemGUID; C_Item.GetItemGUID=function(l) if l.equipmentSlotIndex==16 then return nil end; return real(l) end; advance(90); assert(#equips==0); C_Item.GetItemGUID=real; advance(5); assert(both())
local names=C_Spell.GetSpellName; C_Spell.GetSpellName=function(id) if id==7620 then return nil end; return names(id) end; pole(); cast(); advance(70); assert(both())
""")
t('the chat line about a trinket is not held up by a missing off-hand or a refused weapon',"""
half(); for i=1,16 do if pack[i] and pack[i]:find('item:802:') then pack[i]=nil end end; fire('BAG_UPDATE_DELAYED'); advance(10); local r=on('argent'); r.how='auto'; B:PlaceRulesChanged(r.id); prints={}; go('Eastern Plaguelands'); advance(20); assert(worn(14)==12846 or worn(13)==12846); assert(#prints==1,#prints)
""")
t('editing another rule leaves a dismissed reminder alone',"""
setup(); pole(); cast(); advance(62); assert(icon()); click('RightButton'); local r=on('argent'); advance(5); assert(not icon()); r.places={'zone:139'}; B:PlaceRulesChanged(r.id); advance(5); assert(not icon()); cast(); advance(62); assert(icon() and icon().hands)
""")
t('one restore brings back a trinket and both weapons',"""
gear[14]=LINK(500); local r=on('argent'); r.slot=14; r.how='auto'; r.after='leave'; r.after='remind'; B:PlaceRulesChanged(r.id); setup(); go('Eastern Plaguelands'); advance(25); assert(worn(14)==12846,worn(14)); pole(); cast(); advance(3); B:RestoreUsualGear(); advance(12); assert(both() and worn(14)==500)
""")

# ---- beta20 review ----
EVENT="""
local function h(...) return B.placeEvents.scripts.OnEvent(...) end; function line(...) h(...) end
function start(c,s) channel='Fishing'; h(B.placeEvents,'UNIT_SPELLCAST_CHANNEL_START','player',c,s or 7620) end
function stop(c,s) channel=nil; h(B.placeEvents,'UNIT_SPELLCAST_CHANNEL_STOP','player',c,s or 7620) end
function other() gear[16]=LINK(6256,9); fire('PLAYER_EQUIPMENT_CHANGED') end
"""
t('the end of a cast after another pole went on proves nothing',EVENT+"""
setup('auto'); pole(); start('one'); advance(5); other(); stop('one'); advance(75); assert(#equips==0 and worn(16)==6256,#equips); start('two'); advance(5); stop('two'); advance(70); assert(both())
""")
t('the same holds without a cast ID and with a click rule',EVENT+"""
setup(); pole(); start(); advance(5); other(); stop(); advance(75); assert(not icon() and not B:PlaceHands().fished)
""")
t('the end of a cast alone, or of another spell, proves nothing',EVENT+"""
setup('auto'); pole(); stop('one'); advance(75); assert(#equips==0); stop(); advance(75); assert(#equips==0); start('one'); advance(30); stop('one',12051); assert(B.placeFishing.casting)
""")
t('a late end of an earlier cast does not shorten the newer one',EVENT+"""
setup('icon',30); pole(); start('one'); advance(5); start('two'); stop('one'); channel='Fishing'; assert(B.placeFishing.casting); advance(25); stop('two'); advance(26); assert(not icon()); advance(6); assert(icon())
""")
t('without cast IDs a line still out keeps its own end',EVENT+"""
setup('icon',30); pole(); start(); advance(5); start(); line(B.placeEvents,'UNIT_SPELLCAST_CHANNEL_STOP','player',nil,7620); assert(B.placeFishing.casting); advance(28); stop(); advance(26); assert(not icon()); advance(6); assert(icon())
""")
t('a reload during and after a cast keeps the same pole',EVENT+"""
setup('icon',30); pole(); start('one'); advance(3); reload(); stop('one'); advance(40); assert(icon()); click(); advance(4); assert(both())
""")
t('an imported setup with a changed rule does not finish the old click',"""
local r=setup('icon',120); local text=B:ExportSettings(); r.wait=60; B:PlaceRulesChanged(r.id); pole(); cast(); advance(62); click(); advance(.4); assert(worn(16)==800 and not worn(17) and #equips==1)
assert(B:ImportSettings(text)); assert(B.db.placeRules[1].wait==120 and B.db.placeRules[1].id==r.id); advance(20); assert(#equips==1 and not worn(17),#equips); assert(icon() and icon().slot==17); click(); advance(3); assert(both())
""")
t('an imported Automatic rule with the same number asks first',"""
local r=setup('auto'); local text=B:ExportSettings(); r.how='icon'; B:PlaceRulesChanged(r.id); pole(); cast(); advance(62); click(); advance(.4); assert(B:ImportSettings(text)); assert(B.db.placeRules[1].how=='auto'); advance(20); assert(#equips==1 and not worn(17)); B:RestoreUsualGear(); advance(6); assert(both())
""")
t('a copied same-class setup with another rule does not finish the old click',"""
local r=setup(); pole(); cast(); advance(62); click(); advance(.4); local db=B.profileDB; db.sv.profiles.Alt={}; db.global.characterSetups=db.global.characterSetups or {}; db.global.characterSetups.Alt={Twin={class=playerClass or select(2,UnitClass('player')),profile='Alt',settings={placeEnabled=true,placeRules={{id=r.id,kind='fishing',how='icon',wait=30,places={'all'},enabled=true}}}}}
assert(B:CopySettingsProfile('Alt','Twin')); assert(B.db.placeRules[1].wait==30); advance(20); assert(#equips==1 and not worn(17),#equips); assert(B:PlaceHands().off.item==802); B.db.placeRules={}; B.db.placeEnabled=false; B:SyncPlaces(); B:RestoreUsualGear(); advance(6); assert(both())
""")
t('switching the general profile lets the same rule finish',"""
setup(); pole(); cast(); advance(62); click(); advance(.4); assert(B:CreateSettingsProfile('Fresh',false)); advance(5); assert(both() and #equips==2)
""")
t('a main hand that arrives late is still followed by the off-hand',"""
local r=setup(); pole(); cast(); advance(62); refuse=true; click(); advance(12); refuse=false; gear[16],pack[7]=pack[7],gear[16]; fire('PLAYER_EQUIPMENT_CHANGED'); advance(4); assert(both(),#equips)
""")

# ---- beta21 review ----
AUTO="local r=setup('auto',60); local one=B:ExportSettings(); r.wait=120; B:PlaceRulesChanged(r.id); local two=B:ExportSettings(); r.wait=60; B:PlaceRulesChanged(r.id); advance(5); pole(); cast(); advance(55); for i=1,120 do if worn(16)~=800 then advance(.1) end end; assert(worn(16)==800 and not worn(17))\n"
t('an import that changed the rule ends its permission for good',AUTO+"""
assert(B:ImportSettings(two)); advance(5); assert(not worn(17)); assert(B:ImportSettings(one)); advance(30); assert(not worn(17) and #equips==1,#equips); assert(B:PlaceHands().off.item==802 and B:PlaceHands().back); click(); advance(4); assert(both())
""")
t('two imports in a row without a look in between do not bring it back',AUTO+"""
assert(B:ImportSettings(two)); assert(B:ImportSettings(one)); advance(30); assert(not worn(17) and #equips==1); B:RestoreUsualGear(); advance(6); assert(both())
""")
t('a click does not come back either',"""
local r=setup('icon',60); local one=B:ExportSettings(); r.wait=120; B:PlaceRulesChanged(r.id); local two=B:ExportSettings(); r.wait=60; B:PlaceRulesChanged(r.id); pole(); cast(); advance(62); click(); advance(.4); assert(worn(16)==800 and not worn(17))
assert(B:ImportSettings(two)); assert(B:ImportSettings(one)); advance(30); assert(not worn(17) and #equips==1)
""")
t('the same goes for copied same-class setups',AUTO+"""
local db=B.profileDB; local class=select(2,UnitClass('player')); db.global.characterSetups=db.global.characterSetups or {}
for name,wait in pairs({Alt=120,Old=60}) do db.sv.profiles[name]={}; db.global.characterSetups[name]={Twin={class=class,profile=name,settings={placeEnabled=true,placeRules={{id=r.id,kind='fishing',how='auto',wait=wait,places={'all'},enabled=true}}}}} end
assert(B:CopySettingsProfile('Alt','Twin')); assert(B:CopySettingsProfile('Old','Twin')); assert(B.db.placeRules[1].wait==60); advance(30); assert(not worn(17) and #equips==1); click(); advance(4); assert(both())
""")
t('an import with the same rule lets the swap finish, and a new cast works after a revoked one',AUTO+"""
assert(B:ImportSettings(one)); advance(6); assert(both() and #equips==2); pole(); cast(); advance(55); for i=1,120 do if worn(16)~=800 then advance(.1) end end
assert(B:ImportSettings(two)); assert(B:ImportSettings(one)); advance(5); assert(not worn(17)); click(); advance(4); assert(both()); advance(5); pole(); cast(); advance(70); assert(both())
""")
t('a missing off-hand can be given up',"""
local r=half(); pack={}; advance(70); assert(B:PlaceHandsPending() and B.placeStatus[r.id]=='missing'); B:Options(); B.options.selectTab(16); B:UpdatePlacePage(); local f=B.options; assert(f.placeKeep.shown~=false)
f.placeKeep.scripts.OnClick(f.placeKeep); assert(not B:PlaceHandsPending() and B:PlaceHands().main.item==800 and not B:PlaceHands().off and f.placeKeep.shown==false); advance(5); pack[9]=LINK(802); fire('BAG_UPDATE_DELAYED'); advance(20); assert(not worn(17) and #equips==1)
""")
t('giving up is not offered while nothing is missing',"""
local r=setup(); B:Options(); B.options.selectTab(16); B:UpdatePlacePage(); assert(B.options.placeKeep.shown==false and not B:KeepTheseHands()); pole(); assert(not B:KeepTheseHands())
""")

# ---- beta22 review ----
t('a shield that can not be read is never forgotten',"""
local r=half(); pack={}; gear[17]=LINK(802); local real=C_Item.GetItemGUID; local hide=true; C_Item.GetItemGUID=function(loc,...) if hide and type(loc)=='table' and (loc.slot or loc.equipmentSlotIndex)==17 then return nil end; return real(loc,...) end
assert(worn(17)==802 and B:PlaceHandsPending() and B:KeepTheseHands()==false); assert(B:PlaceHands().back and B:PlaceHands().off.item==802); hide=false; pole(); cast(); advance(62); click(); advance(6); assert(both(),tostring(worn(16))..' '..tostring(worn(17)))
""")
t('a readable new shield becomes the usual one',"""
local r=half(); pack={}; gear[17]=LINK(803); assert(B:PlaceHandsPending() and B:KeepTheseHands()); assert(B:PlaceHands().off.item==803 and not B:PlaceHands().back)
""")
t('an empty off-hand has to be certain, and combat changes nothing',"""
local r=half(); pack={}; combat=true; assert(not B:KeepTheseHands() and B:PlaceHands().back); combat=false; B.placeEmpty={}; assert(not B:KeepTheseHands() and B:PlaceHands().back and B:PlaceHands().off); advance(1.5); assert(B:KeepTheseHands() and not B:PlaceHands().off and not B:PlaceHands().back)
""")
t('an off-hand still to follow keeps a way back in the window','''
B.db.placeWindowAuto=true; local r=half('icon'); r.enabled=false; B:PlaceRulesChanged(r.id); local other=on('argent'); advance(6)
assert(B:PlaceHandsPending() and select(2,B:PlaceGearRestorable())); assert(B.placeWindow.shown and B.placeWindow.restore.shown)
B.placeWindow.restore.scripts.OnClick(B.placeWindow.restore); advance(6); assert(both() and not select(2,B:PlaceGearRestorable()) and not B.placeWindow.shown)
''')
t('with the window off a click rule does not block weapons on the BuffTap key','''
local a=setup('icon'); local b={}; for k,v in pairs(a) do b[k]=v end; b.id=77; b.how='queue'; B.db.placeRules[2]=b; B:PlaceRulesChanged(77)
pole(); cast(); advance(62); assert(not B.placeQueueDue and B.placeStatus[77]=='waiting'); B:SetPlaceWindowShown(false); advance(1)
assert(B.placeQueueDue and B.placeQueueDue[1].rule==b and B.placeQueueDue[1].hands); B:SetPlaceWindowShown(true); advance(1); assert(not B.placeQueueDue)
''')

t('with the window off an Automatic rule that gave up lets the BuffTap key finish','''
B:SetPlaceWindowShown(true); local a=setup('auto'); local b={}; for k,v in pairs(a) do b[k]=v end; b.id=77; b.how='queue'; B.db.placeRules[2]=b; B:PlaceRulesChanged(77)
refuse=true; pole(); cast(); advance(120); assert((B.placeVisits[a.id].tries or 0)>=3 and B.placeStatus[77]=='waiting' and not B.placeQueueDue)
B:SetPlaceWindowShown(false); advance(1); assert(B.placeQueueDue and B.placeQueueDue[1].rule==b,'the key takes over'); refuse=false
B:PlaceClick(B.placeQueueDue[1]); advance(6); assert(both() and not B:PlaceHandsPending(),'and the off hand follows')
''')
t('with the window off an off hand begun on the key stays with its rule after a reload','''
B:SetPlaceWindowShown(true); local a=setup('auto'); local b={}; for k,v in pairs(a) do b[k]=v end; b.id=77; b.how='queue'; B.db.placeRules[2]=b; B:PlaceRulesChanged(77)
refuse=true; pole(); cast(); advance(120); B:SetPlaceWindowShown(false); advance(1); refuse=false; B:PlaceClick(B.placeQueueDue[1])
for i=1,60 do if worn(16)~=800 then advance(.1) end end; assert(worn(16)==800 and not worn(17)); reload(); advance(6)
assert(B.placeQueueDue and B.placeQueueDue[1].rule.id==77 and B.placeQueueDue[1].slot==17); B:PlaceClick(B.placeQueueDue[1]); advance(4); assert(both())
''')
t('an Automatic follow-up under way keeps going with the window off','''
half('auto'); B:SetPlaceWindowShown(false); advance(6); assert(both())
''')
