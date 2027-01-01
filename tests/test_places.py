import re
from test_bufftap import test,ROOT
RECORD=(ROOT/'tests/nearby_preview_record.lua').read_text(encoding='utf-8-sig')

GEAR='''
local B=BuffTap
NAMES={[28]='Western Plaguelands',[139]='Eastern Plaguelands',[1519]='Stormwind City',[12]='Elwynn Forest',[2017]='Stratholme',[618]='Winterspring',[616]='Mount Hyjal',[17065]='Gilneas'}
C_Map={GetAreaInfo=function(id) return NAMES[id] or ('Area '..id) end}
zone='Stormwind City'; sub=''; kind='none'; map=0; swimming=false; taxi=false; raid=false; members=0; casting=nil; cursor=nil; locked={}
function GetRealZoneText() return zone end
function GetSubZoneText() return sub end
function GetInstanceInfo() return zone,kind,0,'',5,0,false,map end
function IsSwimming() return swimming end
function UnitOnTaxi() return taxi end
function IsInRaid() return raid end
function GetNumSubgroupMembers() return members end
function UnitCastingInfo() return casting end
function GetCursorInfo() return cursor end
function IsInventoryItemLocked(slot) return locked[slot]==true end
LOC={[12846]='INVTYPE_TRINKET',[13209]='INVTYPE_TRINKET',[19812]='INVTYPE_TRINKET',[11122]='INVTYPE_TRINKET',[500]='INVTYPE_TRINKET',[501]='INVTYPE_TRINKET',[7052]='INVTYPE_WAIST',[600]='INVTYPE_WAIST',[700]='INVTYPE_WEAPON',[21565]='INVTYPE_TRINKET'}
gear={}; pack={}; unbound={}; equips={}; useSpell={}; refuse=false; aura={}
local function link(id,ench) return '|cffffffff|Hitem:'..id..':'..(ench or 0)..':0:0:0:0:0:0:60|h[Item '..id..']|h|r' end
function LINK(id,ench) return link(id,ench) end
function GetInventoryItemID(_,slot) return gear[slot] and tonumber(gear[slot]:match('item:(%d+)')) end
function GetInventoryItemLink(_,slot) return gear[slot] end
C_Item.GetItemGUID=function(location)
 local l=location.equipmentSlotIndex and gear[location.equipmentSlotIndex] or not location.equipmentSlotIndex and pack[location.slotIndex]
 return l and ('copy:'..l) or nil
end
C_Container.GetContainerNumSlots=function(bag) return bag==0 and 16 or 0 end
C_Container.GetContainerItemInfo=function(bag,slot) local l=bag==0 and pack[slot]; if l then local id=tonumber(l:match('item:(%d+)')); return {itemID=id,hyperlink=l,isBound=not unbound[id],isLocked=false,iconFileID=1} end end
CLASS={[6372]=0,[13457]=0,[23123]=0,[9088]=0,[800]=0}
C_Item.GetItemInfoInstant=function(id) return id,'Armor','',LOC[id] or '',1,CLASS[id] or 4,0 end
COUNT={}; cd={}; usable={}; nomana={}
C_Item.GetItemCount=function(id) local n=COUNT[id] or 0; for i=1,16 do if pack[i] and tonumber(pack[i]:match('item:(%d+)'))==id then n=n+1 end end; return n end
C_Item.GetItemCooldown=function(id) local c=cd[id]; return c and c[1] or 0,c and c[2] or 0,1 end
C_Item.IsUsableItem=function(id) return usable[id]~=false,nomana[id]==true end
C_Item.GetItemInfo=function(id) return 'Item '..id end
C_Item.GetItemSpell=function(id) return useSpell[id] end
C_Item.EquipItemByName=function(what,slot)
 assert(not combat,'equip in combat'); equips[#equips+1]={what,slot}
 if refuse then return end
 local id=type(what)=='number' and what or tonumber(what:match('item:(%d+)'))
 for i=1,16 do if pack[i] and (pack[i]==what or type(what)=='number' and tonumber(pack[i]:match('item:(%d+)'))==id) then pack[i],gear[slot]=gear[slot],pack[i]; fire('PLAYER_EQUIPMENT_CHANGED'); return end end
end
function fire(event) if B.placeEvents and (B.placeEvents.registered[event] or event=='UNIT_AURA' and B.placeAuraEvent) then B.placeEvents.scripts.OnEvent(B.placeEvents,event) end end
function on(preset,how,after) B.db.placeEnabled=true; local r=assert(B:AddPlacePreset(preset)); r.how=how or 'icon'; r.after=after or (how=='auto' and 'auto' or 'remind'); B:PlaceRulesChanged(r.id); return r end
function go(z,k,m) zone=z; kind=k or 'none'; map=m or 0; fire('ZONE_CHANGED_NEW_AREA') end
function mount(v) mounted=v; fire('PLAYER_MOUNT_DISPLAY_CHANGED') end
-- The window row for the first rule that waits for your own click.
function use() local f,due=B.placeWindow,B.placeDue and B.placeDue[1]; if not f or not f.shown or not due then return nil end
 for _,r in ipairs(f.rows) do if r.shown and r.action==due then return r end end end
function icon() local f=use(); return f and f.action or nil end
function click(button) button=button or 'LeftButton'; local f=assert(use(),'no row'); f.scripts.PreClick(f,button)
 local used=button=='LeftButton' and f.attrs.type1=='item' and f.attrs.item; f.scripts.PostClick(f,button); return used end
function buff(id,left) auras.player=auras.player or {}; table.insert(auras.player,{spellId=id,name='Buff '..id,duration=3600,expirationTime=left and now+left or 0,sourceUnit='player'}); B:InvalidateAura('player'); fire('UNIT_AURA') end
function worn(slot) return GetInventoryItemID('player',slot) end
gear[13]=link(500); gear[14]=link(501,77); pack[1]=link(12846)
'''
def t(name,code,**k): test('Situational: '+name,GEAR+code,**k)

t('off by default, no event, timer or gear call','''
assert(B.db.placeEnabled==false and #B.db.placeRules==0 and not B.placeWatching and not B.placeEvents and liveTimers()==0 and #equips==0)
''')
t('enabled without rules still watches nothing','''
B.db.placeEnabled=true; B:SyncPlaces(); assert(not B.placeWatching and liveTimers()==0)
''')
t('icon shows two seconds after arriving, one click wears it, leaving reminds','''
local r=on('argent'); advance(5); assert(not icon() and worn(14)==501)
go('Eastern Plaguelands'); advance(1.5); assert(not icon(),'too early'); advance(1)
local a=icon(); assert(a and a.kind=='wear' and a.item==12846 and #equips==0)
click(); advance(1); assert(worn(14)==12846 and not icon()); assert(B:PlaceGearMemory()[14].usual==LINK(501,77))
go('Stormwind City'); advance(8); assert(not icon()); advance(4); a=icon(); assert(a and a.kind=='back' and a.item==501)
click(); advance(1); assert(gear[14]==LINK(501,77) and not icon() and not next(B:PlaceGearMemory()))
''')
t('automatic equips and restores the exact enchanted copy with a chat line each way','''
on('argent','auto'); pack[5]=LINK(501,1)
go('Western Plaguelands'); advance(14); assert(worn(14)==12846 and #prints==1)
go('Stormwind City'); advance(13); assert(gear[14]==LINK(501,77) and #prints==2 and #equips==2)
advance(60); assert(#equips==2)
''')
t('crossing a border briefly changes nothing','''
on('argent','auto'); advance(4); go('Eastern Plaguelands'); advance(6); go('Stormwind City'); advance(30); assert(#equips==0)
go('Eastern Plaguelands'); advance(12); assert(#equips==1); go('Stormwind City'); advance(5); go('Western Plaguelands'); advance(30); assert(#equips==1 and worn(14)==12846)
''')
t('carrot follows mounting and never counts a flight path','''
pack[1]=LINK(11122); on('carrot','auto'); advance(4); assert(#equips==0)
mount(true); advance(1); assert(#equips==0); advance(1.5); assert(worn(14)==11122)
mount(false); advance(2.5); assert(worn(14)==501)
taxi=true; mount(true); advance(20); assert(#equips==2); taxi=false; mount(false); advance(10); assert(#equips==2)
''')
t('carrot reminder shows only while mounted and hides for that ride','''
pack[1]=LINK(11122); on('carrot'); advance(4); assert(not icon()); mount(true); advance(2.5); assert(icon())
click('RightButton'); assert(not icon()); advance(20); assert(not icon())
mount(false); advance(3); mount(true); advance(2.5); assert(icon()); mount(false); advance(2.5); assert(not icon() and #equips==0)
''')
t('combat hides the icon and holds automatic swaps until it ends','''
on('argent'); advance(4); go('Eastern Plaguelands'); advance(12); assert(icon())
combat=true; fire('PLAYER_REGEN_DISABLED'); assert(not icon() and liveTimers()==0); fire('ZONE_CHANGED'); advance(10); assert(#equips==0)
B.db.placeRules[1].how='auto'; combat=false; fire('PLAYER_REGEN_ENABLED'); advance(1); assert(worn(14)==12846)
''')
t('casting, cursor, locked slot and death all make automatic wait','''
on('argent','auto'); go('Eastern Plaguelands'); casting='Hearthstone'; advance(16); assert(#equips==0)
casting=nil; cursor='item'; advance(3); assert(#equips==0); cursor=nil; locked[14]=true; advance(3); assert(#equips==0)
locked={}; dead=true; advance(8); assert(#equips==0); dead=false; fire('PLAYER_ALIVE'); advance(2); assert(worn(14)==12846)
''')
t('an item that is not soulbound is never put on automatically','''
unbound[12846]=true; on('argent','auto'); go('Eastern Plaguelands'); advance(20); assert(#equips==0)
local a=icon(); assert(a and a.note=='unbound'); click(); advance(1); assert(worn(14)==12846)
''')
t('a failing automatic swap stops after three tries and offers a click','''
refuse=true; on('argent','auto'); go('Eastern Plaguelands'); advance(60); assert(#equips==3,#equips); assert(icon().note=='failed')
refuse=false; click(); advance(1); assert(worn(14)==12846)
''')
t('your own change to the slot wins until you leave','''
on('argent','auto'); go('Eastern Plaguelands'); advance(14); assert(worn(14)==12846)
pack[1],gear[14]=gear[14],LINK(500,5); fire('PLAYER_EQUIPMENT_CHANGED'); advance(30); assert(worn(14)==500 and #equips==1 and not icon() and B:PlaceGearMemory()[14].usual==LINK(501,77))
B:PlaceRulesChanged(B.db.placeRules[1].id); advance(15); assert(worn(14)==500 and #equips==1,'an edit took the slot back')
go('Stormwind City'); advance(15); assert(worn(14)==500 and not next(B:PlaceGearMemory())); go('Eastern Plaguelands'); advance(15); assert(worn(14)==12846)
''')
t('usual gear survives a rule taking over from another','''
pack[2]=LINK(11122); on('argent','auto'); local c=on('carrot','auto'); B:MovePlaceRule(c.id)
go('Eastern Plaguelands'); advance(14); assert(worn(14)==12846)
mount(true); advance(3); assert(worn(14)==11122 and B:PlaceGearMemory()[14].usual==LINK(501,77))
mount(false); advance(3); assert(worn(14)==12846); go('Stormwind City'); advance(13); assert(gear[14]==LINK(501,77))
''')
t('the higher rule keeps the slot','''
pack[2]=LINK(11122); on('argent','auto'); local c=on('carrot','auto'); go('Eastern Plaguelands'); mount(true); advance(20)
assert(worn(14)==12846 and B.placeStatus[c.id]=='waiting')
''')
t('a usual item that is gone is reported once and nothing is guessed','''
on('argent','auto'); go('Eastern Plaguelands'); advance(14); pack[1]=nil; local before=#prints
go('Stormwind City'); advance(60); assert(worn(14)==12846 and #prints==before+1 and #equips==1)
pack[3]=LINK(501,77); fire('BAG_UPDATE_DELAYED'); advance(2); assert(worn(14)==501)
''')
t('leave it on forgets the old item','''
on('argent','auto','leave'); go('Eastern Plaguelands'); advance(14); go('Stormwind City'); advance(20); assert(worn(14)==12846 and #equips==1 and not next(B:PlaceGearMemory()))
''')
t('memory survives a reload and the item goes back afterwards','''
on('argent','auto'); go('Eastern Plaguelands'); advance(14)
B.placeVisits=nil; B.placePending=nil; B.placeWatching=false; zone='Stormwind City'; B:InitDB(); advance(4); assert(gear[14]==LINK(501,77))
''')
t('a reload in the same place leaves the item on','''
on('argent','auto'); go('Eastern Plaguelands'); advance(14); B.placeVisits=nil; B.placeWatching=false; B:InitDB(); advance(30); assert(worn(14)==12846 and #equips==1)
go('Stormwind City'); advance(13); assert(gear[14]==LINK(501,77))
''')
t('an empty gear read at login does not lose the memory','''
on('argent','auto'); go('Eastern Plaguelands'); advance(14); local keep=gear[14]; gear[14]=nil
B.placeVisits=nil; B.placeWatching=false; B:InitDB(); advance(4); assert(B:PlaceGearMemory()[14]); gear[14]=keep
''')
t('removing a rule while its item is worn puts the usual item back','''
local r=on('argent','auto'); go('Eastern Plaguelands'); advance(14); B:RemovePlaceRule(r.id); advance(2); assert(gear[14]==LINK(501,77))
''')
t('restore command works with the page off and stays restored','''
on('argent','auto'); go('Eastern Plaguelands'); advance(14); SlashCmdList.BUFFTAP('gear'); advance(20); assert(worn(14)==501 and #equips==2)
go('Stormwind City'); advance(12); go('Eastern Plaguelands'); advance(14); assert(worn(14)==12846)
B.db.placeEnabled=false; B:SyncPlaces(); assert(not B.placeWatching); advance(20); assert(worn(14)==12846)
B:RestoreUsualGear(); advance(2); assert(worn(14)==501 and not next(B:PlaceGearMemory()) and liveTimers()==0)
B:RestoreUsualGear(); assert(prints[#prints]:find('already'))
combat=true; B:RestoreUsualGear(); assert(prints[#prints]:find('combat'))
''')
t('unreadable location stays quiet','''
on('argent','auto'); zone=nil; advance(30); assert(#equips==0 and not icon()); zone={secret=true}; advance(10); assert(#equips==0)
''')
t('remind only never equips','''
on('argent','remind'); go('Eastern Plaguelands'); advance(14); assert(icon()); click(); advance(2); assert(#equips==0)
''')
t('missing item shows no icon','''
pack[1]=nil; local r=on('argent'); go('Eastern Plaguelands'); advance(14); assert(not icon() and B.placeStatus[r.id]=='missing')
''')
t('an Argent Dawn trinket in the other slot satisfies the rule','''
gear[13]=LINK(13209); on('argent','auto').slot=14; go('Eastern Plaguelands'); advance(20); assert(#equips==0 and not icon())
''')
t('swimming is polled only while such a rule is on','''
pack[1]=LINK(7052); gear[6]=LINK(600); on('swimbelt','auto'); advance(4); swimming=true; advance(4); assert(worn(6)==7052)
swimming=false; advance(4); assert(worn(6)==600)
''')
t('biomes come from zone names in any language and subzones need their parent','''
NAMES[35]='Booty Bay'; NAMES[33]='Stranglethorn Vale'; NAMES[139]='Ostliche Pestlaender'; go(NAMES[139]); local c=B:PlaceContext(); assert(c.biomes.haunted and c.biomes.wasteland and c.biomes.forest and not c.biomes.snowy)
zone='Stranglethorn Vale'; sub='Booty Bay'; assert(B:PlaceContext().biomes.city)
zone='Elwynn Forest'; assert(not B:PlaceContext().biomes.city)
''')
t('instances match by map, and dungeon and raid groups match by type','''
go('Stratholme','party',329); local c=B:PlaceContext()
assert(B:PlaceMatches('map:329',c) and B:PlaceMatches('dungeons',c) and not B:PlaceMatches('raids',c) and not B:PlaceMatches('zone:139',c)); assert(B:PlaceHereKey()=='map:329')
go('Eastern Plaguelands'); assert(B:PlaceHereKey()=='zone:139')
''')
t('group choice limits a rule','''
local r=on('argent'); r.group='raid'; go('Eastern Plaguelands'); advance(20); assert(not icon()); raid=true; fire('GROUP_ROSTER_UPDATE'); advance(3); assert(icon())
''')
t('default slot avoids a trinket with a use effect','''
useSpell[501]='Zap'; assert(on('argent').slot==13)
''')
t('a loaded carrot addon pauses riding rules','''
C_AddOns={GetNumAddOns=function() return 1 end,GetAddOnInfo=function() return 'AutoCarrotForever' end,IsAddOnLoaded=function() return true end}; B.placeRidingAddon=nil
pack[1]=LINK(11122); local r=on('carrot','auto'); mount(true); advance(10); assert(#equips==0 and B.placeStatus[r.id]=='paused')
''')
t('own items: gear is accepted, weapons and duplicates are not','''
B.db.placeEnabled=true; local r=B:AddPlaceItem(600); assert(r and r.slot==6 and r.places[1]=='zone:1519')
LOC[700]='INVTYPE_AMMO'; local none,why=B:AddPlaceItem(700); assert(not none and why); local same,again=B:AddPlaceItem(600); assert(same==r and again and #B.db.placeRules==1)
assert(B:AddPlaceItem(11122).state=='riding')
''')
t('ready-made rules are listed before you own the item, carried ones first','''
local function find(id) for _,c in ipairs(B:PlacePresetChoices()) do if c.items[1]==id then return c end end end
assert(find(21565) and not find(21565).carried and find(6372) and find(274273)); pack[4]=LINK(21565); assert(find(21565).carried)
local list=B:PlacePresetChoices(); assert(list[1].carried and list[2].carried and not list[3].carried and #list>200); B:AddPlaceItem(21565); assert(not find(21565) and B.db.placeRules[1].places[1]=='biome:forest')
''')
t('damaged and imported rules are cleaned','''
B.db.placeRules={'x',{items={'a'}},{items={12846},slot=99},{items={12846},places={'zone:139','rm -rf',5},slot=14,how='boom',state=3,after='?'}}; B:InitDB()
local r=B.db.placeRules; assert(#r==1 and #r[1].places==1 and r[1].how=='icon' and r[1].state=='any' and r[1].after=='remind' and r[1].id)
''')
t('rules travel with an export but remembered gear never does','''
on('argent','auto'); go('Eastern Plaguelands'); advance(14); local text=B:ExportSettings()
assert(text:find('placeRules',1,true) and not text:find('placeGear',1,true) and not text:find('item:501',1,true))
''')
t('the BuffTap action never carries a situational item','''
on('argent'); go('Eastern Plaguelands'); advance(14); refresh(); assert(icon()); assert(not B.action or B.action.itemID~=12846); assert(B.button.attrs.item~='item:12846')
assert(not use().attrs.type1 and not use().attrs.item and not use().attrs.spell)
''')
t('the usual item is saved before the change is asked for','''
local real,seen=C_Item.EquipItemByName; C_Item.EquipItemByName=function(...) seen=B:PlaceGearMemory()[14] and B:PlaceGearMemory()[14].usual; return real(...) end
on('argent','auto'); go('Eastern Plaguelands'); advance(14); assert(seen==LINK(501,77))
''')
t('a reload and an unconfirmed change both keep the usual item','''
refuse=true; on('argent','auto'); go('Eastern Plaguelands'); while #equips==0 do advance(.5) end
assert(B:PlaceGearMemory()[14]); B.placeVisits=nil; B.placePending=nil; B.placeWatching=false; pack[1],gear[14]=gear[14],pack[1]; zone='Stormwind City'; refuse=false; B:InitDB(); advance(8); assert(gear[14]==LINK(501,77))
refuse=true; B.placeVisits={}; go('Eastern Plaguelands'); advance(20); assert(worn(14)==501 and B:PlaceGearMemory()[14].usual==LINK(501,77)); advance(120); assert(not next(B:PlaceGearMemory()),'nothing left to wait for')
''')
t('switching the page off in the middle of a change still allows a restore','''
on('argent','auto'); go('Eastern Plaguelands'); while #equips==0 do advance(.5) end
B.db.placeEnabled=false; B:SyncPlaces(); assert(B:PlaceGearMemory()[14]); B:RestoreUsualGear(); advance(2); assert(gear[14]==LINK(501,77) and not next(B:PlaceGearMemory()))
''')
t('another copy of the usual item is never put back instead','''
on('argent','auto'); go('Eastern Plaguelands'); advance(14); pack[1]=LINK(501,5); go('Stormwind City'); advance(40)
assert(worn(14)==12846 and #equips==1 and B:PlaceGearMemory()[14]); B:RestoreUsualGear(); advance(2); assert(worn(14)==12846)
''')
t('a settings reset keeps what still has to go back','''
on('argent','auto'); go('Eastern Plaguelands'); advance(14); B:ResetCharacterSettings(); assert(B:PlaceGearMemory()[14].usual==LINK(501,77) and not B.placeWatching); B:RestoreUsualGear(); advance(2); assert(gear[14]==LINK(501,77))
''')
t('the restore key leaves gear you changed yourself','''
on('argent','auto'); go('Eastern Plaguelands'); advance(14); pack[1],gear[14]=gear[14],LINK(500,5); B:RestoreUsualGear(); advance(2); assert(gear[14]==LINK(500,5) and #equips==1 and prints[#prints]:find('yourself'))
''')
t('a dismissed second rule does not strand the first rule item','''
pack[2]=LINK(11122); on('argent','auto'); on('carrot'); go('Eastern Plaguelands'); mount(true); advance(14); assert(worn(14)==12846)
go('Stormwind City'); advance(12); assert(gear[14]==LINK(501,77) and icon().item==11122); click('RightButton'); advance(12); assert(not icon() and #equips==2)
''')
t('a click on an outdated icon changes nothing','''
on('argent'); go('Eastern Plaguelands'); advance(4); assert(icon()); zone='Stormwind City'; click(); advance(1); assert(#equips==0 and not icon())
go('Eastern Plaguelands'); advance(4); B.db.placeRules[1].enabled=false; click(); advance(1); assert(#equips==0)
''')
t('unreadable answers pause instead of counting as no','''
local secret={secret=true}; pack[1]=LINK(11122); on('carrot','auto'); mount(true); advance(4); assert(worn(14)==11122)
IsMounted=function() return secret end; advance(20); assert(#equips==1); IsMounted=function() return false end; fire('PLAYER_MOUNT_DISPLAY_CHANGED'); advance(3); assert(gear[14]==LINK(501,77))
IsMounted=function() return true end; UnitOnTaxi=function() return secret end; fire('PLAYER_MOUNT_DISPLAY_CHANGED'); advance(10); assert(#equips==2)
UnitOnTaxi=function() return false end; IsInventoryItemLocked=function() return secret end; advance(10); assert(#equips==2)
''')
t('a taxi answer while you still have control is ignored','''
HasFullControl=function() return true end; on('argent'); advance(4); taxi=true; mounted=true; go('Eastern Plaguelands'); advance(3); assert(icon())
HasFullControl=function() return false end; fire('PLAYER_CONTROL_GAINED'); advance(1); assert(not icon())
''')
t('an empty slot is filled and then left alone because there is nothing to put back','''
gear[14]=nil; on('argent','auto').slot=14; go('Eastern Plaguelands'); advance(14); assert(worn(14)==12846 and #equips==1 and not next(B:PlaceGearMemory())); go('Stormwind City'); advance(20); assert(worn(14)==12846 and #equips==1)
''')
t('a slot that only reads as empty for a moment is not treated as empty','''
on('argent'); local real=GetInventoryItemID; GetInventoryItemID=function(u,s) if s~=14 then return real(u,s) end end; go('Eastern Plaguelands'); advance(8); assert(#equips==0 and not icon())
local link=GetInventoryItemLink; GetInventoryItemLink=function(u,s) if s~=14 then return link(u,s) end end; C_Item.DoesItemExist=function() return true end; advance(8); assert(#equips==0 and not icon())
''')
t('one carried item is never promised to two rules','''
pack[1]=LINK(12846); on('argent','auto').slot=13; local r=on('carrot','auto'); r.items={12846}; r.state='any'; r.slot=14; go('Eastern Plaguelands'); advance(20)
assert(#equips==1 and worn(13)==12846 and worn(14)==501)
''')
t('gear reminders appear while riding into a zone and stay until you act','''
on('argent'); advance(4); mount(true); advance(3); go('Eastern Plaguelands'); advance(3); assert(icon(),'hidden while riding'); advance(60); assert(icon())
combat=true; fire('PLAYER_REGEN_DISABLED'); combat=false; fire('PLAYER_REGEN_ENABLED'); advance(1); assert(icon(),'lost after a fight while riding')
''')
t('a zone name that arrives after its event is still noticed while riding','''
on('argent'); mount(true); advance(5); fire('ZONE_CHANGED_NEW_AREA'); advance(1); zone='Eastern Plaguelands'; advance(6); assert(icon())
''')
t('every ready-made gear rule keeps its settings and shows its icon when eligible','''
local n=0; local submerged,daytime=false,false
C_DateAndTime={IsDayTime=function() return daytime end}; IsSubmerged=function() return submerged end
for _,p in ipairs(B.PlacePresets) do if p.kind~='use' then
 if p.class then playerClass=next(p.class) else playerClass='DRUID' end
 n=n+1; local id=p.items[1]; B.db.placeRules={}; LOC[id]=p.slots[1]==13 and 'INVTYPE_TRINKET' or p.slots[1]==11 and 'INVTYPE_FINGER' or p.slots[1]==2 and 'INVTYPE_NECK' or p.slots[1]==8 and 'INVTYPE_FEET' or 'INVTYPE_HAND'
 for _,slot in ipairs(p.slots) do gear[slot]=gear[slot] or LINK(650+slot) end
 if p.slots[1]==17 then gear[16]=LINK(666); LOC[666]='INVTYPE_WEAPONMAINHAND' end
 pack={LINK(id)}; B.db.placeEnabled=true; local r=assert(B:AddPlaceItem(id),p.name); assert(r.state==p.state and r.places[1]==p.places[1]); r.places={'all'}; swimming=p.state=='swimming'; submerged=p.state=='underwater'; daytime=p.state=='day'
 B:PlaceRulesChanged(r.id); mount(p.state=='riding'); advance(4); assert(icon() and icon().item==id,p.name)
end end; assert(n>30)
''')
t('bags are read only when they change','''
pack[1]=LINK(7052); gear[6]=LINK(600); on('swimbelt'); swimming=true; advance(6); assert(icon()); local reads=0; local real=C_Container.GetContainerItemInfo; C_Container.GetContainerItemInfo=function(...) reads=reads+1; return real(...) end
advance(30); assert(reads==0,reads); fire('BAG_UPDATE_DELAYED'); advance(2); assert(reads>0)
''')
t('a swimming rule somewhere else is not polled','''
local r=on('swimbelt'); r.places={'zone:139'}; B:PlaceRulesChanged(r.id); advance(10); assert(liveTimers()==0,liveTimers())
''')
t('instance names are unique and an unlisted one keeps its map','''
local seen={}; C_Map.GetAreaInfo=function() return nil end; for _,e in ipairs(B.PlaceInstances) do assert(not seen[e.id] and e.area~=206 and e.area~=16619 and not seen[e.name]); seen[e.id]=true; seen[e.name]=true end
go('New Cave','party',4321); local key=B:PlaceHereKey(); assert(key=='map:4321:New Cave' and B:PlaceName(key)=='New Cave' and B:PlaceMatches(key,B:PlaceContext())); assert(B:PlaceName('map:999')=='Unknown place')
on('argent').places={key}; B:InitDB(); assert(B.db.placeRules[1].places[1]==key)
''')
MOVE='''
B.Options=function() B.options=B.options or {selectTab=function(n) tab=n end,IsShown=function() return false end,Hide=function() end} end
'''
t('Move reminders always offers the situational handle and hides the live icon',MOVE+'''
B:MoveAllFrames('place'); assert(B.editPlace.shown and B.db.placeEnabled==false); B:FinishMovingFrames(); assert(tab==16 and not B.editPlace.shown)
on('argent'); go('Eastern Plaguelands'); advance(4); assert(icon()); local x=B.db.placeWindowX
B:MoveAllFrames('place'); assert(B.editPlace.shown and not icon()); B.db.placeWindowX=x+50; B:FinishMovingFrames(true); assert(B.db.placeWindowX==x and icon())
B.db.placeWindowX=999; assert(B:ResetReminderPosition('place') and B.db.placeWindowX~=999)
''')
t('the first beta position moves clear of the main icon once','''
local d=B.db; d.placeWindowX='x'; d.placeWindowY=9999; B:InitPlaces(); assert(d.placeWindowX==-380 and d.placeWindowY==4000); d.placeWindowX=12; d.placeWindowY=34; B:InitPlaces(); assert(d.placeWindowX==12 and d.placeWindowY==34)
''')
POTION="B.db.placeEnabled=true; COUNT[13457]=2; local r=B:AddPlaceItem(13457); r.places={'map:409'}; B:PlaceRulesChanged(r.id); advance(4);\n"
t('a potion remains usable when everyday item features are off', '''
B.sessionModules={weapons=false,consumables=false,supplies=false}
''' + POTION + '''
go('Molten Core','raid',409); advance(3)
assert(icon() and click()=='item:13457')
''')
t('a potion waits for its place, one click uses it, and it goes once the buff is on',POTION+'''
assert(r.kind=='use' and r.how=='icon'); advance(5); assert(not icon()); go('Molten Core','raid',409); advance(3); local a=icon(); assert(a and a.kind=='use' and use().protected)
assert(use().attrs.unit=='player' and click()=='item:13457' and not icon()); COUNT[13457]=1; buff(17543,3600); advance(3); assert(not icon() and B.placeStatus[r.id]=='active')
auras.player={}; B:InvalidateAura('player'); fire('UNIT_AURA'); advance(1); assert(icon()); assert(#equips==0)
''')
t('combat empties and hides the item button without Lua touching it',POTION+'''
go('Molten Core','raid',409); advance(3); local f=use(); assert(f.shown and f.driver:find('%[combat%]'))
combat=true; fire('PLAYER_REGEN_DISABLED'); f.secure=true; assert(loadstring('local self,newstate=...; '..f.attrs['_onstate-safety']))(f,'blocked'); f.secure=false; assert(not f.shown and not f.attrs.type1 and not f.attrs.item)
B:UpdatePlaceOffers(); combat=false; fire('PLAYER_REGEN_ENABLED'); advance(1); assert(icon() and f.attrs.item=='item:13457')
''')
t('an outdated item button is emptied by the click itself',POTION+'''
go('Molten Core','raid',409); advance(3); zone='Stormwind City'; kind='none'; map=0; assert(not click())
''')
t('right-click hides an item until you leave, and remind only never arms it',POTION+'''
go('Molten Core','raid',409); advance(3); assert(not click('RightButton') and not icon()); advance(30); assert(not icon()); go('Stormwind City'); advance(12); go('Molten Core','raid',409); advance(3); assert(icon())
r.how='remind'; B:PlaceRulesChanged(r.id); advance(3); assert(icon() and not use().attrs.type1 and not click())
''')
t('an item with no visible buff counts as used once per visit','''
B.db.placeEnabled=true; COUNT[800]=3; CLASS[800]=0; local r=B:AddPlaceItem(800); advance(4); assert(icon()); click(); COUNT[800]=2; advance(30); assert(not icon() and B.placeStatus[r.id]=='done')
''')
t('a click that did nothing brings the reminder back','''
B.db.placeEnabled=true; COUNT[800]=3; B:AddPlaceItem(800); advance(4); click(); assert(not icon()); advance(4); assert(icon())
''')
t('none left, on cooldown, unusable or unreadable stays quiet',POTION+'''
go('Molten Core','raid',409); advance(3); COUNT[13457]=0; fire('BAG_UPDATE_DELAYED'); advance(1); assert(not icon() and B.placeStatus[r.id]=='missing')
COUNT[13457]=1; cd[13457]={now,30}; fire('BAG_UPDATE_DELAYED'); advance(1); assert(not icon() and B.placeStatus[r.id]=='cooldown'); advance(32); assert(icon())
usable[13457]=false; advance(1); fire('BAG_UPDATE_DELAYED'); advance(1); assert(B.placeStatus[r.id]=='unusable'); usable[13457]=nil
C_UnitAuras.GetAuraDataByIndex=function() error('restricted') end; B:InvalidateAura('player'); fire('UNIT_AURA'); advance(1); assert(not icon() and B.placeStatus[r.id]=='unknown')
''')
t('a weapon oil goes on the main hand and reads the weapon','''
B.db.placeEnabled=true; gear[16]=LINK(700); CLASS[700]=2; COUNT[23123]=1; local coated=false; B.TemporaryCoatingState=function() return {known=true,hasEnchant=coated,remaining=coated and 900 or nil} end
local r=B:AddPlaceItem(23123); advance(4); assert(r.slot==16 and r.places[1]=='zone:28'); go('Western Plaguelands'); advance(3); assert(icon().weapon and use().attrs['target-slot']==16 and not use().attrs.unit)
click(); coated=true; advance(3); assert(not icon() and B.placeStatus[r.id]=='active')
''')
t('items can never be automatic and never reach the BuffTap action','''
B.db.placeRules={{kind='use',items={13457},places={'all'},how='auto'}}; B.db.placeEnabled=true; COUNT[13457]=1; B:InitDB(); assert(B.db.placeRules[1].how=='icon'); advance(6); refresh(); assert(icon()); assert(B.button.attrs.item~='item:13457' and (not B.action or B.action.itemID~=13457))
for _,v in pairs(bindings) do assert(not tostring(v):find('Situational')) end
''')
t('Everywhere can be unticked and an empty rule says so','''
local r=on('carrot'); advance(4); B:TogglePlace(r,'all'); advance(4); assert(#r.places==0 and B.placeStatus[r.id]=='noplace'); B:TogglePlace(r,'all'); assert(r.places[1]=='all')
''')
t('all places a ready-made rule names exist','''
for _,p in ipairs(B.PlacePresets) do for _,key in ipairs(p.places) do assert(B:PlaceName(key)~='Unknown place',p.name..key) end; assert(#p.items>0 and p.name) end
''')
t('a class without mana can use an item reported as lacking mana, a caster cannot','''
usable[9088]=false; nomana[9088]=true; local max=0; UnitPowerMax=function(_,kind) assert(kind==0); return max end
assert(B:ItemUsable(9088)==true); usable[9089]=false; nomana[9089]=true; assert(B:ItemUsable(9089)==false,'only the item known to cost nothing'); max=2000; assert(B:ItemUsable(9088)==false); max={secret=true}; assert(B:ItemUsable(9088)==false)
max=0; nomana[9088]=false; assert(B:ItemUsable(9088)==false); C_Item.IsUsableItem=function() return {secret=true} end; assert(B:ItemUsable(9088)==nil)
''')
WARD="playerClass='PRIEST'; spells={}; book={}; spell(6346,'Fear Ward',20); B:ScanBook(); SCD={}; C_Spell.GetSpellCooldown=function(id) local c=SCD[id]; return {startTime=c and c[1] or 0,duration=c and c[2] or 0,isEnabled=true} end\nB.db.placeEnabled=true; local r=assert(B:AddPlacePreset('spell:fear-ward')); advance(4); local f\n"
t('Fear Ward waits for its raid, one click casts it on yourself, and it returns when it is gone',WARD+"""
assert(r.kind=='spell' and r.spell=='fear-ward' and r.how=='icon' and not r.slot and not icon()); go("Onyxia's Lair",'raid',249); advance(3); f=use(); local a=icon()
assert(a and a.kind=='spell' and f.attrs.type1=='spell' and f.attrs.spell==6346 and f.attrs.unit=='player' and not f.attrs.item)
click(); assert(not icon()); SCD[6346]={now,180}; auras.player={{spellId=6346,name='Fear Ward',duration=180,expirationTime=now+180,sourceUnit='player'}}; B:InvalidateAura('player'); fire('UNIT_AURA'); advance(3); assert(not icon() and B.placeStatus[r.id]=='active')
auras.player={}; B:InvalidateAura('player'); fire('UNIT_AURA'); advance(1); assert(not icon() and B.placeStatus[r.id]=='cooldown'); advance(180); assert(icon(),'back after the cooldown')
go('Stormwind City'); advance(12); assert(not icon())
""")
t('a class buff stays quiet when My buffs has it, and wakes when that is switched off',WARD+"""
go("Onyxia's Lair",'raid',249); advance(3); assert(icon()); B.db.buffs['fear-ward']=true; B:QueuePlaces(.1); advance(1); assert(not icon() and B.placeStatus[r.id]=='mybuffs')
B.db.buffs['fear-ward']=false; B:QueuePlaces(.1); advance(1); assert(icon()); B.db.buffs['fear-ward']=true; assert(not click(),'the click checks again')
""")
t('a class buff can be set up before it is learned and starts once it is',"playerClass='PRIEST'; spells={}; book={}; B:ScanBook(); B.db.placeEnabled=true\n"+"""
local seen; for _,c in ipairs(B:PlacePresetChoices()) do if c.key=='spell:fear-ward' then seen=c end; assert(c.key~='spell:fire-ward') end; assert(seen.source=='Not learned yet' and seen.tipSpell==6346)
local r=B:AddPlacePreset('spell:fear-ward'); go("Onyxia's Lair",'raid',249); advance(6); assert(not icon() and B.placeStatus[r.id]=='unlearned')
spell(6346,'Fear Ward',20); B:ScanBook(); fire('SPELLS_CHANGED'); advance(1); assert(icon())
""")
t('the highest known rank is cast and a short ward waits until it ends',"playerClass='MAGE'; spells={}; book={}; spell(543,'Fire Ward',20); spell(8457,'Fire Ward',30); B:ScanBook(); B.db.placeEnabled=true\n"+"""
local r=B:AddPlacePreset('spell:fire-ward'); assert(#r.places==0); B:TogglePlace(r,'map:409'); go('Molten Core','raid',409); advance(6); assert(icon().spell==8457)
auras.player={{spellId=8457,name='Fire Ward',duration=30,expirationTime=now+30}}; B:InvalidateAura('player'); fire('UNIT_AURA'); advance(1); assert(not icon()); advance(25); assert(not icon()); auras.player={}; B:InvalidateAura('player'); advance(5); assert(icon())
""")
t('class buffs wait while mounted, unusable, unreadable or on a different class',WARD+"""
go("Onyxia's Lair",'raid',249); advance(3); mount(true); advance(1); assert(not icon() and B.placeStatus[r.id]=='mounted'); mount(false); advance(1); assert(icon())
spells[6346].usable=false; B:QueuePlaces(.1); advance(1); assert(not icon() and B.placeStatus[r.id]=='unusable'); spells[6346].usable=true
C_Spell.GetSpellCooldown=function() return {startTime={secret=true},duration=1,isEnabled=true} end; advance(6); assert(not icon() and B.placeStatus[r.id]=='unknown')
playerClass='MAGE'; B:QueuePlaces(.1); advance(1); assert(B.placeStatus[r.id]=='class')
""")
t('combat empties the spell from the button, remind only never arms it, right-click hides it',WARD+"""
go("Onyxia's Lair",'raid',249); advance(3); f=use(); combat=true; fire('PLAYER_REGEN_DISABLED'); f.secure=true; assert(loadstring('local self,newstate=...; '..f.attrs['_onstate-safety']))(f,'blocked'); f.secure=false; assert(not f.attrs.spell and not f.attrs.type1 and not f.shown)
combat=false; fire('PLAYER_REGEN_ENABLED'); advance(1); assert(f.attrs.spell==6346); r.how='remind'; B:PlaceRulesChanged(r.id); advance(3); assert(icon() and not f.attrs.spell and not f.attrs.type1)
click('RightButton'); assert(not icon()); advance(30); assert(not icon())
""")
t('an item and a class buff share one button without mixing',WARD+"""
COUNT[13457]=1; local p=B:AddPlaceItem(13457); p.places={'map:249'}; B:PlaceRulesChanged(p.id); go("Onyxia's Lair",'raid',249); advance(3); f=use(); assert(f.attrs.type1=='spell','the higher rule first'); B:MovePlaceRule(p.id); advance(3)
assert(#B.placeDue==2 and f.attrs.type1=='item' and not f.attrs.spell); click(); COUNT[13457]=0; buff(17543,3600); advance(3); assert(f.attrs.type1=='spell' and not f.attrs.item)
""")
t('shared or broken class buff rules are cleaned','''
B.db.placeRules={{kind='spell',spell='fear-ward',items={5},places={'all'},how='auto',slot=13},{kind='spell',spell='nonsense',items={5},places={'all'}},{kind='spell',places={'all'}}}; B:InitDB()
local r=B.db.placeRules; assert(#r==1 and r[1].how=='icon' and #r[1].items==0 and not r[1].slot and not r[1].after)
''')
t('every class buff has a real place, known ranks and one owner','''
local seen={}; for _,e in ipairs(B.PlaceSpells) do assert(not seen[e.key]); seen[e.key]=true; local d,entry=B:PlaceSpell(e.key); assert(d and entry==e and d.class and d.name and #d.ranks>0 and d.icon); for _,key in ipairs(e.places) do assert(B:PlaceName(key)~='Unknown place') end
 if not e.buff then for _,b in ipairs(B.Buffs) do assert(b.name~=e.name,'already in My buffs: '..e.name) end end end
''')
GUIDS="COPY={[LINK(12846)]='A',[LINK(12846,9)]='B',[LINK(501,77)]='U'}; C_Item.GetItemGUID=function(at) local l; if at.equipmentSlotIndex then l=gear[at.equipmentSlotIndex] else l=pack[at.slotIndex] end; return l and COPY[l] end\n"
t('a slot that cannot be read during a change never loses the usual item','''
on('argent','auto'); go('Eastern Plaguelands'); while #equips==0 do advance(.5) end; local real=GetInventoryItemID; GetInventoryItemID=function(u,s) if s~=14 then return real(u,s) end end
advance(20); assert(B:PlaceGearMemory()[14].usual==LINK(501,77)); GetInventoryItemID=real; go('Stormwind City'); advance(15); assert(gear[14]==LINK(501,77),'not restored')
''')
t('a change that lands after the wait still remembers the usual item','''
refuse=true; on('argent','auto'); go('Eastern Plaguelands'); while #equips==0 do advance(.5) end; advance(3.5); pack[1],gear[14]=gear[14],pack[1]; refuse=false; fire('PLAYER_EQUIPMENT_CHANGED'); advance(3); assert(B:PlaceGearMemory()[14].usual==LINK(501,77)); go('Stormwind City'); advance(15); assert(gear[14]==LINK(501,77))
''')
t('a second copy put on by hand is left alone by the restore key',GUIDS+'''
on('argent','auto'); go('Eastern Plaguelands'); advance(14); assert(worn(14)==12846 and B:PlaceGearMemory()[14].guid=='A' and B:PlaceGearMemory()[14].usualGUID=='U')
B.db.placeEnabled=false; B:SyncPlaces(); gear[14]=LINK(12846,9); local n=#equips; B:RestoreUsualGear(); advance(2); assert(#equips==n and gear[14]==LINK(12846,9))
''')
t('the usual item is still found after it was enchanted in your bags',GUIDS+'''
on('argent','auto'); go('Eastern Plaguelands'); advance(14); for i=1,16 do if pack[i]==LINK(501,77) then pack[i]=LINK(501,88) end end; COPY[LINK(501,88)]='U'; fire('BAG_UPDATE_DELAYED'); go('Stormwind City'); advance(15); assert(gear[14]==LINK(501,88) and not next(B:PlaceGearMemory()))
''')
t('a click after switching to Remind only, BuffTap off or taking a flight does nothing',WARD+'''
go("Onyxia's Lair",'raid',249); advance(3); assert(icon()); r.how='remind'; assert(not use().attrs.type1 or (function() local f=use(); f.scripts.PreClick(f,'LeftButton'); return not f.attrs.type1 and not f.attrs.spell end)()); r.how='icon'; B:PlaceRulesChanged(r.id); assert(not icon(),'old icon stays until the next check'); advance(1); assert(icon())
local f=use(); taxi=true; f.scripts.PreClick(f,'LeftButton'); assert(not f.attrs.type1); taxi=false; advance(1); assert(icon() and f.attrs.type1)
B.db.enabled=false; f.scripts.PreClick(f,'LeftButton'); assert(not f.attrs.type1); B:SyncPlaces(); assert(not icon() and not B.placeWatching); B.db.enabled=true; B:SyncPlaces(); advance(8); assert(icon())
''')
t('an unreadable state keeps what is worn but starts nothing','''
local r=on('argent'); r.state='foot'; B:PlaceRulesChanged(r.id); go('Eastern Plaguelands'); mounted=false; advance(5); assert(icon()); IsSwimming=function() return nil end; advance(3); assert(not icon() and B.placeStatus[r.id]=='unknown' and #equips==0)
IsSwimming=function() return false end; advance(3); assert(icon()); click(); advance(1); IsSwimming=function() return nil end; advance(30); assert(worn(14)==12846 and not icon())
''')
t('a lesser potion is not offered over a greater one of the same kind','''
B.db.placeEnabled=true; COUNT[6049]=1; COUNT[13457]=1; local a=B:AddPlaceItem(6049); local b=B:AddPlaceItem(13457); a.places={'all'}; b.places={'all'}; B:PlaceRulesChanged(a.id); advance(5); assert(#B.placeDue==1 and B.placeStatus[b.id]=='waiting')
buff(17543,3600); advance(1); assert(not icon() and B.placeStatus[a.id]=='active')
''')
t('a short potion waits until it runs out','''
B.db.placeEnabled=true; COUNT[6372]=2; swimming=true; local r=B:AddPlaceItem(6372); advance(5); assert(icon()); auras.player={{spellId=7840,name='Swim Speed',duration=20,expirationTime=now+20}}; B:InvalidateAura('player'); fire('UNIT_AURA'); advance(15); assert(not icon() and B.placeStatus[r.id]=='active'); auras.player={}; B:InvalidateAura('player'); advance(8); assert(icon())
''')
t('an item with no buff is done only when it was really used','''
B.db.placeEnabled=true; COUNT[800]=3; C_Item.GetItemSpell=function(id) if id==800 then return 'Use',4242 end; return useSpell[id] end; local r=B:AddPlaceItem(800); advance(4); assert(icon())
COUNT[800]=5; click(); cd[800]={now,30}; advance(3); assert(B.placeStatus[r.id]=='cooldown','a shared cooldown is not a use'); advance(31); assert(icon()); click(); B:PlaceCast('other'); advance(3); assert(icon()); do local f=use(); f.scripts.PreClick(f,'LeftButton'); B:PlaceSent('mine',4242); f.scripts.PostClick(f,'LeftButton') end; B:PlaceCast('mine'); advance(3); assert(not icon() and B.placeStatus[r.id]=='done')
''')
t('an imported potion rule cannot claim the weapon slot','''
B.db.placeRules={{kind='use',items={13457},places={'all'},slot=16},{kind='use',items={23123},places={'all'}}}; B:InitDB(); assert(not B.db.placeRules[1].slot and B.db.placeRules[2].slot==16)
''')
t('Dampen and Amplify Magic share one turn, and a doubled rule shows once',"playerClass='MAGE'; spells={}; book={}; spell(604,'Dampen Magic',12); spell(1008,'Amplify Magic',18); B:ScanBook(); B.db.placeEnabled=true\n"+'''
local a=B:AddPlacePreset('spell:dampen-magic'); local b=B:AddPlacePreset('spell:amplify-magic'); a.places={'all'}; b.places={'all'}; B:PlaceRulesChanged(a.id); advance(5); assert(#B.placeDue==1 and icon().spell==604 and B.placeStatus[b.id]=='waiting')
B.db.placeRules={{kind='spell',spell='amplify-magic',places={'all'}},{kind='spell',spell='amplify-magic',places={'all'}}}; B:InitDB(); advance(5); assert(#B.placeDue==1)
''')
t('a flask offered here is left out of the main reminder until it is hidden','''
B.db.placeEnabled=true; COUNT[13510]=1; local r=B:AddPlaceItem(13510); r.places={'all'}; B:PlaceRulesChanged(r.id); advance(5); assert(icon() and B:PlaceOwns('flask')); click('RightButton'); assert(not B:PlaceOwns('flask')); B.db.placeEnabled=false; B:SyncPlaces(); assert(not B:PlaceOwns('flask'))
''')
t('a flask set to Remind only stays in the main reminder','''
B.db.placeEnabled=true; COUNT[13510]=1; local r=B:AddPlaceItem(13510); r.places={'all'}; r.how='remind'; B:PlaceRulesChanged(r.id); advance(5); assert(icon() and not B:PlaceOwns('flask'))
''')
t('a water breathing potion and spell share one turn in the order you set',"playerClass='SHAMAN'; spells={}; book={}; spell(131,'Water Breathing',22); B:ScanBook(); B.db.placeEnabled=true; swimming=true; COUNT[5996]=1\n"+'''
local a=B:AddPlacePreset('spell:water-breathing'); local b=B:AddPlaceItem(5996); a.places={'all'}; b.places={'all'}; B:PlaceRulesChanged(a.id); advance(5); assert(#B.placeDue==1 and icon().kind=='spell' and B.placeStatus[b.id]=='waiting')
B:MovePlaceRule(b.id,-1); advance(5); assert(#B.placeDue==1 and icon().kind=='use'); buff(7178,1800); advance(1); assert(not icon() and B.placeStatus[a.id]=='waiting' and B.placeStatus[b.id]=='active')
''')
t('without its combat safety the button only reminds',"RegisterStateDriver=function(_,state) return state~='safety' end\n"+WARD+'''
go("Onyxia's Lair",'raid',249); advance(3); assert(icon() and use().unsafe and not use().attrs.type1 and not use().attrs.spell)
''')
t('biomes are read again when area names arrive late','''
local real=C_Map.GetAreaInfo; C_Map.GetAreaInfo=function() end; B.placeAreaNames=nil; B.placeBiomeCache=nil; zone='Winterspring'; assert(not B:PlaceContext().biomes.snowy); C_Map.GetAreaInfo=real; advance(11); assert(B:PlaceContext().biomes.snowy)
''')
PAGE='''
pack[1]=LINK(12846); B.db.placeEnabled=true; B:AddPlacePreset('argent'); B:AddPlacePreset('carrot'); B:ShowPlaceOptions(); local f=B.options
'''
t('Remove confirmation belongs only to the selected rule',PAGE+'''
local first,second=B.db.placeRules[1].id,B.db.placeRules[2].id
local function pick(i) local row=f.placeRows[i]; row.scripts.OnClick(row) end
local button=f.placeRemove
pick(1); button.scripts.OnClick(button); assert(button.confirmArmed)
pick(2); assert(not button.confirmArmed)
button.scripts.OnClick(button); assert(B:PlaceRule(first) and B:PlaceRule(second))
button.scripts.OnClick(button); assert(B:PlaceRule(first) and not B:PlaceRule(second))
''')
t('useful here says how much fits and when nothing does',PAGE+'''
go('Elwynn Forest','none',0); B:UpdatePlacePage(); assert(f.placeUseful:GetText()=='Nothing extra fits right now' and not f.placeUseful:IsEnabled())
B.db.placeRules={}; go('Eastern Plaguelands'); f.placeList.scripts.OnUpdate(f.placeList,2.1); assert(f.placeUseful:GetText()=='Suggestions: 1' and f.placeUseful:IsEnabled())
''')
test('Situational: a long rule list ends above Useful here',RECORD+GEAR+PAGE+'''
for i=1,12 do B:AddPlaceItem(500+i) end; B:UpdatePlacePage()
local p=f.placeScroll.__draw.points[#f.placeScroll.__draw.points]; assert(p[1]=='BOTTOMRIGHT' and p[#p]>=92,'list runs under the section')
''')
for loc in ('enUS','deDE','ruRU','zhCN'):
    test('Situational: page builds, lists rules and edits them '+loc,RECORD+GEAR+PAGE+'''
assert(f.activeTab==16 and f.pages[16].shown and f.placeRows[1].shown and f.placeRows[2].shown and f.placeEditor.shown)
assert(f.placeRows[1].name:GetText()=='Item 12846')
f.placeRows[2].scripts.OnClick(f.placeRows[2]); assert(f.placeSelected==B.db.placeRules[2].id)
local function choose(control,index) control.scripts.OnClick(control); local row=control.menu.rows[index]; row.scripts.OnClick(row) end
choose(f.placeHow,2); assert(B.db.placeRules[2].how=='queue' and f.placeNote:GetText()~=''); choose(f.placeHow,3); assert(B.db.placeRules[2].how=='auto' and B.db.placeRules[2].after=='auto')
choose(f.placeHow,1); assert(B.db.placeRules[2].how=='icon' and B.db.placeRules[2].after=='remind')
choose(f.placeState,3); assert(B.db.placeRules[2].state=='swimming'); choose(f.placeSlot,1); assert(B.db.placeRules[2].slot==13)
choose(f.placeWhere,4); assert(B.db.placeRules[2].places[1]=='dungeons' and #B.db.placeRules[2].places==1)
f.placeUseHere.scripts.OnClick(f.placeUseHere); assert(B.db.placeRules[2].places[2]=='zone:1519')
f.placeRows[2].scripts.OnClick(f.placeRows[2]); f.placeUp.scripts.OnClick(f.placeUp); assert(B.db.placeRules[1].items[1]==11122)
local kind=GetCursorInfo; ClearCursor=function() end; GetCursorInfo=function() return 'item',600 end; f.placeDrop(); GetCursorInfo=kind; assert(#B.db.placeRules==3)
C_Item.GetItemInfoInstant=function(id) if type(id)=='number' then return id,'Armor','',LOC[id] or '',1 end end; f.placeAddItem('nonsense item'); assert(#B.db.placeRules==3)
f.placeRemove.scripts.OnClick(f.placeRemove); f.placeRemove.scripts.OnClick(f.placeRemove); assert(#B.db.placeRules==2)
COUNT[13457]=1; f.placeAddItem('13457'); local use=B.db.placeRules[3]; assert(use.kind=='use' and f.placeSelected==use.id and not f.placeAfter.enabled); f.placeHow.scripts.OnClick(f.placeHow); assert(f.placeHow.menu.rows[2].choice=='queue' and f.placeHow.menu.rows[3].choice=='remind' and not (f.placeHow.menu.rows[4] and f.placeHow.menu.rows[4].shown))
f.placePreset.scripts.OnClick(f.placePreset); assert(#B:PlacePresetChoices()>200)
local tip; GameTooltip.SetItemByID=function(_,id) tip='item'..id end; GameTooltip.SetSpellByID=function(_,id) tip='spell'..id end; GameTooltip.AddLine=function() end
local menu=f.placePreset.menu; local shown=0; for _,row in ipairs(menu.rows) do if row.shown then shown=shown+1; assert(row.entry.header or row.entry.section=='Class buffs' or row.entry.section=='You have this') end end; assert(shown<60)
local gearHead; for _,row in ipairs(menu.rows) do if row.shown and row.entry.header=='Gear for certain places' then gearHead=row end end; gearHead.scripts.OnClick(gearHead); assert(menu.shown)
local item,known; for _,row in ipairs(f.placePreset.menu.rows) do if row.shown and row.entry.tipItem and not item then item=row end end
item.scripts.OnEnter(item); assert(tip=='item'..item.entry.tipItem,'dropdown tooltip'); f.placeRows[1].scripts.OnEnter(f.placeRows[1]); assert(tip and tip:find('^item'))
playerClass='PRIEST'; B:UpdatePlacePage(); f.placePreset.scripts.OnClick(f.placePreset); f.placePreset.scripts.OnClick(f.placePreset); local head=f.placePreset.menu.rows[1]; assert(head.entry.header=='Class buffs'); local first=f.placePreset.menu.rows[2]; assert(first.entry.key=='spell:fear-ward'); first.scripts.OnEnter(first); assert(tip=='spell6346')
first.scripts.OnClick(first); local r=B.db.placeRules[#B.db.placeRules]; assert(r.spell=='fear-ward' and f.placeSelected==r.id and not f.placeAfter.enabled and not f.placeSlot.enabled and f.placeNote:GetText()~=''); local row=f.placeRows[#B.db.placeRules]; row.scripts.OnEnter(row); assert(tip=='spell6346' and row.name:GetText()~='')
''',locale=loc)
test('Situational: page controls stay inside the page',RECORD+GEAR+PAGE+'''
for _,c in ipairs({f.placeMove,f.placeWindow,f.placeChat,f.placeWindowAuto,f.placeWindowReset,f.placeSoundOn,f.placeSoundPreview}) do local p=c.__draw.points[#c.__draw.points]; local y=type(p[3])=='number' and p[3] or p[5]; assert(-y+26<=798,'below the page') end
''')
test('Situational: a food offered there holds back the main reminder until it is done',"""local B=BuffTap; stock(250071,1248401); consumables('food')
refresh(); assert(B.action and B.action.familyKey=='food'); B:SetPlaceOwned({food=true}); refresh(); assert(not B.action or B.action.familyKey~='food'); assert(not B:SelectConsumable())
B:SetPlaceOwned({flask=true}); refresh(); assert(B.action and B.action.familyKey=='food'); B:SetPlaceOwned({food=true}); B:SetPlaceOwned({}); refresh(); assert(B.action and B.action.familyKey=='food')
local got,why=B:WeaponActionFor({slot=16,key='main'}); B:SetPlaceOwned({['weapon-imbue']=true}); got,why=B:WeaponActionFor({slot=16,key='main'}); assert(not got and why=='handled by a Situational rule'); got,why=B:WeaponActionFor({slot=16,key='main',coating=true}); assert(why~='handled by a Situational rule'); B:SetPlaceOwned({['weapon-coating']=true}); got,why=B:WeaponActionFor({slot=16,key='main',coating=true}); assert(not got and why=='handled by a Situational rule'); got,why=B:WeaponActionFor({slot=16,key='main'}); assert(why~='handled by a Situational rule'); got,why=B:WeaponActionFor({slot=17,key='off'}); assert(why~='handled by a Situational rule')
""")
t('very late wear retains original after leaving and after reinitialization','''
refuse=true; on('argent'); go('Eastern Plaguelands'); advance(14); click()
go('Stormwind City'); advance(20); local late=B:PlaceGearMemory()[14].late; assert(late and select(2,next(late)).item==12846)
B.placeVisits=nil; B.placePending=nil; B.placeWatching=false; B:InitDB(); advance(10)
pack[1],gear[14]=gear[14],pack[1]; refuse=false; fire('PLAYER_EQUIPMENT_CHANGED'); advance(2)
assert(icon() and icon().kind=='back'); click(); advance(2); assert(gear[14]==LINK(501,77) and not B:PlaceGearMemory()[14])
''')
t('late second wear still restores the pre-chain copy','''
pack[2]=LINK(11122); on('argent','auto'); local c=on('carrot','auto'); B:MovePlaceRule(c.id,-1)
go('Eastern Plaguelands'); advance(14); assert(worn(14)==12846)
refuse=true; mount(true); advance(2); assert(B:PlaceGearMemory()[14].request.item==11122)
mount(false); go('Stormwind City'); advance(17); assert(worn(14)==12846 and B:PlaceGearMemory()[14].usual==LINK(501,77))
pack[2],gear[14]=gear[14],pack[2]; refuse=false; fire('PLAYER_EQUIPMENT_CHANGED'); advance(2)
assert(gear[14]==LINK(501,77) and not B:PlaceGearMemory()[14])
''')
t('managed gear uses the ItemLocation constructor and treats identical copies as interchangeable','''
local raw=C_Item.GetItemGUID
ItemLocation={CreateFromBagAndSlot=function(_,bag,slot) return {bagID=bag,slotIndex=slot,constructed=true} end,
 CreateFromEquipmentSlot=function(_,slot) return {equipmentSlotIndex=slot,constructed=true} end}
C_Item.GetItemGUID=function(location) assert(location.constructed); return raw(location) end
pack[2]=LINK(12846); on('argent','auto'); go('Eastern Plaguelands'); advance(14); assert(worn(14)==12846 and #equips==1)
''')
t('readable different GUID never restores even when the original link matches',GUIDS+'''
on('argent','auto'); go('Eastern Plaguelands'); advance(14)
COPY[LINK(501,77)]='substitute'; go('Stormwind City'); advance(18)
assert(worn(14)==12846 and #equips==1 and B:PlaceGearMemory()[14].usualGUID=='U')
pack[1]=nil; gear[13]=LINK(501,77); fire('BAG_UPDATE_DELAYED'); advance(2)
assert(B:PlaceGearMemory()[14] and worn(14)==12846); B:RestoreUsualGear(); assert(#equips==1)
''')
t('an identical copy of the usual item is accepted when it is the one that arrives',GUIDS+'''
on('argent','auto'); go('Eastern Plaguelands'); advance(14)
local equip=C_Item.EquipItemByName
C_Item.EquipItemByName=function(link,slot) equip(link,slot); if link==LINK(501,77) then COPY[link]='substitute' end end
go('Stormwind City'); advance(18)
assert(gear[14]==LINK(501,77) and #equips==2 and not next(B:PlaceGearMemory()))
''')
t('manual same-ID copy stays on with readable or missing GUIDs',GUIDS+'''
on('argent','auto'); go('Eastern Plaguelands'); advance(14)
gear[14]=LINK(12846,9); fire('PLAYER_EQUIPMENT_CHANGED'); advance(2)
assert(B:PlaceGearMemory()[14].guid=='A')
B.db.placeEnabled=false; B:SyncPlaces()
local source=C_Item.GetItemGUID; C_Item.GetItemGUID=function() end
B:RestoreUsualGear(); assert(#equips==1 and gear[14]==LINK(12846,9) and B:PlaceGearMemory()[14])
C_Item.GetItemGUID=source; B:RestoreUsualGear(); assert(#equips==1 and gear[14]==LINK(12846,9))
''')
t('legacy gear memory cannot authorize an equip',GUIDS+'''
B.db.placeEnabled=false; B:PlaceGearMemory()[14]={usual=LINK(501,77),item=12846,after='auto'}
gear[14]=LINK(12846,9); pack[1]=LINK(501,77); B:RestoreUsualGear()
assert(#equips==0 and gear[14]==LINK(12846,9) and B:PlaceGearMemory()[14])
''')
t('a flask rule takes over even while a gear icon is in front of it','''
local r=on('argent'); COUNT[13510]=1; local p=B:AddPlaceItem(13510); p.places={'all'}; B:PlaceRulesChanged(p.id)
go('Eastern Plaguelands'); advance(8); assert(icon().kind=='wear' and B:PlaceOwns('flask'))
click('RightButton'); assert(icon().item==13510 and B:PlaceOwns('flask'))
B.Stealthed=function() return true end; fire('UPDATE_STEALTH'); advance(1); assert(not icon() and not B:PlaceOwns('flask'))
B.Stealthed=function() return false end; fire('UPDATE_STEALTH'); advance(1); assert(B:PlaceOwns('flask'))
combat=true; fire('PLAYER_REGEN_DISABLED'); assert(not B:PlaceOwns('flask'))
''')
t('driver failure preserves the main flask reminder',"RegisterStateDriver=function(_,state) return state~='safety' end\n"+'''
B.db.placeEnabled=true; COUNT[13510]=1; local r=B:AddPlaceItem(13510); r.places={'all'}; B:PlaceRulesChanged(r.id); advance(5)
assert(icon() and not use().attrs.type1 and not B:PlaceOwns('flask'))
''')
t('a cooling or dismissed effect does not block a usable alternative','''
playerClass='SHAMAN'; spells={}; book={}; spell(131,'Water Breathing',22); B:ScanBook()
local stamp=now; C_Spell.GetSpellCooldown=function() return {startTime=stamp,duration=300,isEnabled=true} end
B.db.buffs['water-breathing']=false; B.db.placeEnabled=true; swimming=true; COUNT[5996]=1; COUNT[18294]=1
local a=B:AddPlacePreset('spell:water-breathing'); local b=B:AddPlaceItem(5996); local c=B:AddPlaceItem(18294)
advance(5); assert(B.placeStatus[a.id]=='cooldown' and icon().item==5996)
click('RightButton'); assert(icon().item==18294)
''')
t('manual main-hand weapon reminder yields but the off hand stays independent','''
B.db.weaponReminder=true; B.db.weaponApply=false; B.db.weaponMainHand=true; B.db.weaponOffHand=true
B.WeaponReminderClass=function() return 'ROGUE' end; B.WeaponReminderAvailable=function() return true end
B.WeaponCoatingState=function() return {known=true,weapon=true,hasEnchant=false} end
local normal=B:SelectImbueReminder(); assert(normal.manual and normal.slot==16)
B:SetPlaceOwned({['weapon-coating']=true}); assert(B:SelectImbueReminder().slot==16); B:SetPlaceOwned({['weapon-imbue']=true}); local alternative=B:SelectImbueReminder()
assert(alternative and alternative.manual and alternative.slot==17 and not B:ValidateWeaponReminder(normal))
''')
LATE="""
do local queue,tick,real={},advance,C_Item.EquipItemByName
 C_Item.EquipItemByName=function(what,slot) if refuse then equips[#equips+1]={what,slot}; return end queue[#queue+1]={now+.5,what,slot} end
 advance=function(s) local stop=now+s; while now<stop-.0001 do tick(math.min(.25,stop-now)); for i=#queue,1,-1 do if now>=queue[i][1] then local q=table.remove(queue,i); if not combat then real(q[2],q[3]) end end end end end
end
"""
t('late swaps: a declined swap frees the slot for another item',LATE+'''
unbound[12846]=true; on('argent'); go('Eastern Plaguelands'); advance(5); refuse=true; click(); advance(5); refuse=false; assert(icon() and icon().item==12846,'offered again'); go('Stormwind City'); advance(12)
pack[2]=LINK(11122); on('carrot'); mount(true); advance(5); assert(icon() and icon().item==11122); click(); advance(2); assert(worn(14)==11122 and B:PlaceGearMemory()[14].usual==LINK(501,77)); mount(false); advance(3); click(); advance(2); assert(gear[14]==LINK(501,77) and not B:PlaceGearMemory()[14] or B:PlaceGearMemory()[14].late); advance(120); assert(not next(B:PlaceGearMemory()))
''')
t('late swaps: putting the declined item on yourself later is your own choice',LATE+'''
on('argent'); go('Eastern Plaguelands'); advance(5); refuse=true; click(); advance(5); refuse=false; go('Stormwind City'); advance(100); pack[1],gear[14]=gear[14],pack[1]; fire('PLAYER_EQUIPMENT_CHANGED'); advance(5); assert(worn(14)==12846 and not icon() and not next(B:PlaceGearMemory()))
''')
for state in ('page on','page off'):
    t('late swaps: one press of the restore key puts back every slot, '+state,LATE+'''
gear[6]=LINK(600); pack[2]=LINK(7052); on('argent'); on('swimbelt'); swimming=true; go('Eastern Plaguelands'); advance(5); click(); advance(2); click(); advance(2); assert(worn(14)==12846 and worn(6)==7052)
'''+('' if state=='page on' else 'B.db.placeEnabled=false; B:SyncPlaces()\n')+'''local n=#prints; B:RestoreUsualGear(); advance(4); assert(gear[14]==LINK(501,77) and worn(6)==600 and not next(B:PlaceGearMemory())); assert(#prints==n,'no error message')
''')
t('late swaps: a restore stopped by combat says so and keeps the rest',LATE+'''
gear[6]=LINK(600); pack[2]=LINK(7052); on('argent'); on('swimbelt'); swimming=true; go('Eastern Plaguelands'); advance(5); click(); advance(2); click(); advance(2)
B.db.placeEnabled=false; B:SyncPlaces(); B:RestoreUsualGear(); advance(.6); C_Item.EquipItemByName=function() error('swap in combat') end; combat=true; advance(3); assert(next(B:PlaceGearMemory()) and liveTimers()==0 and prints[#prints]:find("can't be changed"))
''')
t('late swaps: two identical usual trinkets come back',LATE+'''
gear[13]=LINK(501,77); on('argent','auto'); go('Eastern Plaguelands'); advance(14); assert(worn(14)==12846); go('Stormwind City'); advance(15); assert(gear[14]==LINK(501,77) and gear[13]==LINK(501,77) and not next(B:PlaceGearMemory()))
''')
t('late swaps: copies that differ in a way BuffTap cannot choose between are explained once',LATE+'''
local long='|cffffffff|Hitem:12846:0:0:0:0:0:0:7:60|h[Item 12846]|h|r'; pack[2]=long; on('argent'); go('Eastern Plaguelands'); advance(5); click(); advance(2); assert(#equips==0 and worn(14)==501 and prints[#prints]:find('apart'))
pack[2]='|cffffffff|Hitem:12846:0:0:0:0:0:0:0:59|h[Item 12846]|h|r'; fire('BAG_UPDATE_DELAYED'); advance(2); click(); advance(2); assert(worn(14)==12846,'only the level differs')
''')
t('late swaps: a rule that wants the item you normally wear needs no restore',LATE+'''
gear[14]=LINK(12846); pack[1]=LINK(11122); on('argent','auto'); local c=on('carrot','auto'); B:MovePlaceRule(c.id); mount(true); advance(5); assert(worn(14)==11122); go('Eastern Plaguelands'); advance(14); mount(false); advance(14); assert(worn(14)==12846 and not next(B:PlaceGearMemory()))
local n=#prints; go('Stormwind City'); advance(15); assert(worn(14)==12846 and #prints==n)
''')
t('late swaps: a new rule prefers an empty slot, and a refused swap into it can be tried again',LATE+'''
gear[14]=nil; local r=on('argent'); assert(r.slot==14); go('Eastern Plaguelands'); advance(5); refuse=true; click(); advance(5); refuse=false; assert(icon()); click(); advance(2); assert(worn(14)==12846 and worn(13)==500 and not next(B:PlaceGearMemory()))
''')
t('after a click the main reminder waits until the effect had time to show','''
B.db.placeEnabled=true; COUNT[13510]=1; local r=B:AddPlaceItem(13510); r.places={'all'}; B:PlaceRulesChanged(r.id); advance(5); assert(B:PlaceOwns('flask')); click(); assert(not icon() and B.placeStatus[r.id]=='using' and B:PlaceOwns('flask')); COUNT[13510]=0; advance(3); assert(not B:PlaceOwns('flask'))
''')
UNKNOWN="""B.db.placeEnabled=true; LOC[900]='INVTYPE_FEET'; gear[8]=LINK(601); LOC[601]='INVTYPE_FEET'; pack[2]=LINK(900)
"""
t('unknown boots dragged from the bags work with their own conditions',UNKNOWN+'''
GetCursorInfo=function() return 'item',900 end; ClearCursor=function() GetCursorInfo=function() end end; B:ShowPlaceOptions(); assert(B.options.placeDrop()); local r=B.db.placeRules[1]; assert(r.items[1]==900 and r.slot==8 and not r.use)
r.places={'all'}; r.state='foot'; r.how='auto'; r.after='auto'; B:PlaceRulesChanged(r.id); advance(5); assert(worn(8)==900); mount(true); advance(15); assert(worn(8)==601); mount(false); advance(5); assert(worn(8)==900)
''')
t('boots with an effect are worn, then offered whenever the effect is ready',UNKNOWN+'''
C_Item.GetItemSpell=function(id) if id==900 then return 'Zoom',4300 end return useSpell[id] end
local r=B:AddPlaceItem(900); assert(r.use); r.places={'all'}; r.state='foot'; B:PlaceRulesChanged(r.id); advance(5); assert(icon().kind=='wear'); click(); advance(3); assert(worn(8)==900 and icon().kind=='use' and icon().item==900 and B.placeStatus[r.id]=='usable')
assert(click()=='item:900'); cd[900]={now,60}; buff(4300,10); auras.player[#auras.player].duration=10; advance(3); assert(not icon() and B.placeStatus[r.id]=='active'); auras.player={}; advance(10); assert(B.placeStatus[r.id]=='cooldown' and not icon()); advance(60); assert(icon() and icon().kind=='use','ready again')
mount(true); advance(1); assert(not icon() or icon().kind~='use'); mount(false); advance(5); r.use=nil; B:PlaceRulesChanged(r.id); advance(3); assert(not icon() and worn(8)==900)
''')
t('one item can have several rules',UNKNOWN+'''
local r=B:AddPlaceItem(900); r.places={'all'}; r.state='swimming'; r.how='auto'; r.after='auto'; local c=B:CopyPlaceRule(r.id); assert(c.id~=r.id and c~=r and c.items[1]==900 and B.db.placeRules[2]==c); c.state='foot'; c.places={'zone:139'}; assert(r.places[1]=='all')
swimming=true; B:PlaceRulesChanged(c.id); advance(5); assert(worn(8)==900); swimming=false; advance(15); assert(worn(8)==601)
for i=#B.db.placeRules+1,60 do assert(B:CopyPlaceRule(r.id)) end; local none,why=B:CopyPlaceRule(r.id); assert(not none and why)
''')
t('weapons, off-hands and relics can have rules without pushing out the other hand','''
B.db.placeEnabled=true; LOC[701]='INVTYPE_2HWEAPON'; LOC[702]='INVTYPE_SHIELD'; LOC[703]='INVTYPE_RELIC'; LOC[704]='INVTYPE_WEAPON'; LOC[705]='INVTYPE_RELIC'; LOC[706]='INVTYPE_HOLDABLE'
gear[16]=LINK(704); gear[17]=LINK(702); gear[18]=LINK(705); pack[2]=LINK(701); pack[3]=LINK(703); pack[4]=LINK(700); pack[5]=LINK(706)
local function rule(id) local r=B:AddPlaceItem(id); r.places={'all'}; r.how='auto'; r.after='auto'; B:PlaceRulesChanged(r.id); return r end
local two=rule(701); advance(5); assert(B.placeStatus[two.id]=='hands' and worn(16)==704 and worn(17)==702); B:RemovePlaceRule(two.id)
local one,relic=rule(700),rule(703); advance(8); assert(worn(16)==700 and worn(18)==703 and worn(17)==702); B:RemovePlaceRule(one.id); B:RemovePlaceRule(relic.id); B:RestoreUsualGear(); advance(8); assert(worn(16)==704 and worn(18)==705)
gear[17]=nil; gear[16]=LINK(701); pack[2]=nil; local off=rule(706); advance(5); assert(B.placeStatus[off.id]=='hands' and worn(16)==701 and not worn(17))
''')
t('an item the game has not loaded yet is asked for instead of refused for good','''
local asked; C_Item.IsItemDataCachedByID=function() return false end; C_Item.RequestLoadItemDataByID=function(id) asked=id end; local none,why=B:AddPlaceItem(990); assert(not none and asked==990 and why:find('loading'))
C_Item.IsItemDataCachedByID=function() return true end; none,why=B:AddPlaceItem(990); assert(not none and why:find('wear or use')); C_Item.GetItemSpell=function(id) if id==990 then return 'Odd',4400 end end; assert(B:AddPlaceItem(990).kind=='use')
''')
t('the editor shows the icon of the rule being edited','''
pack[1]=LINK(12846); B.db.placeEnabled=true; local a=B:AddPlacePreset('argent'); local c=B:AddPlacePreset('carrot'); B:ShowPlaceOptions(); local f=B.options
for i,r in ipairs({a,c}) do f.placeSelected=r.id; B:UpdatePlacePage(); local name,art=B:PlaceRuleLook(r,(select(2,B:PlaceRuleItem(r)))); assert(art and f.placeEditIcon.icon.texture==art and f.placeEditTitle.text==name) end
''')
t('places: a named spot, resting, all battlegrounds and exceptions','''
local r=on('argent'); sub="Light's Hope Chapel"; zone='Eastern Plaguelands'; GetSubZoneText=function() return sub or '' end; local spot=B:PlaceSpotKey(); assert(spot=="at:Eastern Plaguelands>Light's Hope Chapel" and B:PlaceName(spot)=="Light's Hope Chapel (Eastern Plaguelands)")
r.places={spot}; B:PlaceRulesChanged(r.id); advance(6); assert(icon()); sub='Corin\\'s Crossing'; fire('ZONE_CHANGED'); advance(12); assert(not icon())
resting=true; IsResting=function() return resting end; r.places={'rest'}; B:PlaceRulesChanged(r.id); advance(5); assert(icon()); resting=false; fire('PLAYER_UPDATE_RESTING'); advance(12); assert(not icon())
r.places={'zone:139'}; B:TogglePlaceExcept(r,'rest'); advance(5); assert(icon()); resting=true; fire('PLAYER_UPDATE_RESTING'); advance(12); assert(not icon()); B:TogglePlaceExcept(r,'rest'); assert(r.except==nil); advance(5); assert(icon())
r.places={}; B:TogglePlaceExcept(r,'zone:139'); assert(r.places[1]=='all'); advance(5); assert(not icon()); go('Stormwind City'); advance(12); assert(icon()); B:TogglePlaceExcept(r,'all'); assert(#r.except==1)
local ctx=B:PlaceContext(); ctx.kind='pvp'; assert(B:PlaceMatches('battlegrounds',ctx) and not B:PlaceMatches('dungeons',ctx))
''')
t('places: an unreadable resting state starts nothing and keeps what is worn','''
IsResting=function() return resting end; resting=nil; local r=on('argent','auto'); r.after='auto'; r.places={'all'}; r.except={'rest'}; B:PlaceRulesChanged(r.id); advance(15); assert(#equips==0 and B.placeStatus[r.id]=='unknown')
local function rest(v) resting=v; fire('PLAYER_UPDATE_RESTING') end; rest(false); advance(20); assert(worn(14)==12846); rest(nil); advance(30); assert(worn(14)==12846 and #equips==1); rest(true); advance(20); assert(worn(14)==501)
''')
t('underwater is not the same as swimming','''
under=false; IsSubmerged=function() return under end; swimming=true; local r=on('argent'); r.places={'all'}; r.state='underwater'; B:PlaceRulesChanged(r.id); advance(5); assert(not icon()); under=true; advance(4); assert(icon()); under=false; advance(5); assert(not icon())
''')
t('exceptions and new places survive cleaning, copies and exports','''
local r=on('argent'); r.places={'spot:A>B','battlegrounds','rest','spot:bad'}; r.except={'all','rest','rm',5,'rest'}; r.state='underwater'; B:InitDB(); r=B.db.placeRules[1]; assert(#r.places==3 and #r.except==1 and r.except[1]=='rest' and r.state=='underwater'); local c=B:CopyPlaceRule(r.id); assert(c.except[1]=='rest' and c.except~=r.except); assert(B:ExportSettings():find('except',1,true))
''')
FOUR="""B.db.placeEnabled=true; local OLD={[6]=600,[8]=601,[10]=602,[15]=603}; local NEW={[6]=902,[8]=901,[10]=903,[15]=904}; local KIND={[6]='INVTYPE_WAIST',[8]='INVTYPE_FEET',[10]='INVTYPE_HAND',[15]='INVTYPE_CLOAK'}
for i,s in ipairs({6,8,10,15}) do LOC[OLD[s]]=KIND[s]; LOC[NEW[s]]=KIND[s]; gear[s]=LINK(OLD[s]); pack[i+1]=LINK(NEW[s]) end
local function rules(how,after) for _,s in ipairs({6,8,10,15}) do local r=B:AddPlaceItem(NEW[s]); r.places={'zone:139'}; r.how=how; r.after=after; B:PlaceRulesChanged(r.id) end end
local function all(want) for _,s in ipairs({6,8,10,15}) do assert(worn(s)==want[s],s..' is '..tostring(worn(s))) end end
local sounds=0; local play=B.PlayAlert; B.PlayAlert=function(self,kind,...) if kind=='place' then sounds=sounds+1 end return play(self,kind,...) end; B.db.placeSoundEnabled=true
"""
t('late swaps: four automatic changes go on and come back with one chat line each way',LATE+FOUR+'''
rules('auto','auto'); local n=#prints; go('Eastern Plaguelands'); advance(20); all(NEW); assert(#prints==n+1 and prints[#prints]:find('Now on')); go('Stormwind City'); advance(20); all(OLD); assert(#prints==n+2 and prints[#prints]:find('Back on') and not next(B:PlaceGearMemory()) and sounds==0)
''')
t('late swaps: a queue of four shows one icon at a time and sounds once each way',LATE+FOUR+'''
rules('icon','remind'); go('Eastern Plaguelands'); advance(5); assert(sounds==1 and #B.placeDue==4)
for i=1,4 do assert(icon()); click(); advance(1.5) end; all(NEW); assert(sounds==1 and not icon()); go('Stormwind City'); advance(13); assert(sounds==2 and icon().kind=='back'); for i=1,4 do click(); advance(1.5) end; all(OLD); assert(sounds==2 and not next(B:PlaceGearMemory()))
go('Eastern Plaguelands'); advance(5); assert(sounds==3,'a new visit may sound again')
''')
t('late swaps: a rule removed or switched off mid-queue still gives its item back',LATE+FOUR+'''
rules('auto','auto'); go('Eastern Plaguelands'); advance(20); all(NEW); B:RemovePlaceRule(B.db.placeRules[2].id); B.db.placeRules[1].enabled=false; B:PlaceRulesChanged(B.db.placeRules[1].id,false); advance(20); assert(worn(8)==601 and worn(6)==600 and worn(10)==903 and worn(15)==904)
''')
t('the situational sound has its own switch and still plays while riding','''
local played=0; PlaySoundFile=function() played=played+1; return true end; IsResting=function() return false end; B.db.sound=false; pack[2]=LINK(11122); on('carrot'); mount(true); advance(5); assert(icon() and played==0)
mount(false); advance(15); B.db.placeSoundEnabled=true; mount(true); advance(5); assert(icon() and played==1); advance(30); assert(played==1); B:HidePlaceAction(icon()); advance(5); assert(played==1)
assert(B:PlayAlert('place',true) and played==2)
''')
t('the page offers the current spot, exceptions and sounds','''
GetSubZoneText=function() return "Light's Hope Chapel" end; zone='Eastern Plaguelands'; B.db.placeEnabled=true; local r=B:AddPlacePreset('carrot'); B:ShowPlaceOptions(); local f=B.options
local function pickKey(control,key) for _,c in ipairs(control.getChoices and control.getChoices() or {}) do if c.key==key then return c end end end
assert(f.placeExcept and f.placeSoundOn and f.placeSoundButton.text~=''); B:TogglePlaceExcept(r,B:PlaceSpotKey()); B:UpdatePlacePage(); assert(f.placeNameRows[2].except and f.placeNameRows[2].text.text:find('Hope Chapel',1,true) and f.placeExcept.text==B:Text('Add an exception') and B:PlaceSummary(r):find('Except',1,true))
''')
QUEUE="""
function main() return B.action and B.action.source=='place' and B.action.place or nil end
function press() local b=B.button; b.scripts.PreClick(nil,'LeftButton',true); local out=b.attrs.item or b.attrs.spell; b.scripts.PostClick(nil,'LeftButton',true); b.scripts.PreClick(nil,'LeftButton',false); b.scripts.PostClick(nil,'LeftButton',false); return out end
for _,def in ipairs(B.Buffs) do B.db.buffs[def.key]=false end; B.db.keys={'MOUSEWHEELDOWN'}; safety('ready')
"""
t('main reminder: gear is worn and put back with the normal key',LATE+QUEUE+'''
local r=on('argent','queue'); go('Eastern Plaguelands'); advance(5); assert(main() and main().kind=='wear' and not icon() and bindings.MOUSEWHEELDOWN and not B.button.attrs.type1); press(); advance(2); assert(worn(14)==12846 and #equips==1 and not main())
go('Stormwind City'); advance(13); assert(main() and main().kind=='back'); press(); advance(2); assert(gear[14]==LINK(501,77) and not main() and not next(B:PlaceGearMemory()))
''')
t('main reminder: works while riding, and ordinary buffs stay blocked there',LATE+QUEUE+'''
local cond; local reg=RegisterStateDriver; RegisterStateDriver=function(f,s,c) if f==B.button then cond=c end; return reg(f,s,c) end
pack[2]=LINK(11122); on('carrot','queue'); mount(true); safety('blocked'); advance(5); assert(cond and not cond:find('mounted')); safety('ready'); advance(1); assert(main() and main().item==11122); press(); advance(2); assert(worn(14)==11122)
assert(cond:find('mounted'),'blocked again once nothing is due'); mount(false); safety('ready'); advance(5); assert(main() and main().kind=='back')
''')
t('main reminder: an item is armed exactly, used once and rechecked on the press',QUEUE+'''
B.db.placeEnabled=true; COUNT[13457]=2; local r=B:AddPlaceItem(13457); r.how='queue'; r.places={'all'}; B:PlaceRulesChanged(r.id); advance(5)
local a=B.button.attrs; assert(main() and a.type1=='item' and a.item=='item:13457' and a.unit=='player'); r.places={'zone:139'}; assert(press()==nil,'no longer due'); assert(not B.action)
r.places={'all'}; B:PlaceRulesChanged(r.id); advance(5); assert(press()=='item:13457' and B.placeStatus[r.id]=='using'); COUNT[13457]=1; advance(3); assert(not main())
combat=true; safety('blocked'); B.events.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED'); assert(not a.item)
''')
t('main reminder: right-click hides a situational action until you leave',QUEUE+'''
on('argent','queue'); go('Eastern Plaguelands'); advance(5); assert(main()); B.button.scripts.PreClick(nil,'RightButton',true); B.button.scripts.PostClick(nil,'RightButton',true); B.button.scripts.PostClick(nil,'RightButton',false); advance(2); assert(not main()); go('Stormwind City'); advance(13); go('Eastern Plaguelands'); advance(5); assert(main())
''')
t('main reminder: class buffs come first and consumables wait',QUEUE+'''
on('argent','queue'); local base=B.button; B.db.buffs.motw=true; go('Eastern Plaguelands'); advance(5); refresh(); assert(B.action and B.action.source~='place'); B.db.buffs.motw=false; refresh(); assert(main())
''')
t('late swaps: a main reminder queue of four sounds once each way',LATE+QUEUE+FOUR+'''
local rings=0; local now=B.PlayAlert; B.PlayAlert=function(self,kind,...) if kind=='reminder' then rings=rings+1 end; return now(self,kind,...) end; B.db.sound=true; B.db.placeSoundEnabled=false
rules('queue','remind'); go('Eastern Plaguelands'); advance(5); assert(rings==1 and main()); for i=1,4 do assert(main(),i); press(); advance(6) end; all(NEW); assert(rings==1 and not main())
go('Stormwind City'); advance(13); assert(rings==2); for i=1,4 do press(); advance(6) end; all(OLD); assert(rings==2 and not next(B:PlaceGearMemory()))
''')
INTRO="""B.db.placeEnabled=false; B.db.placeRules={}; B.db.welcomeSeen=true; local g=B.profileDB.global; g.featureIntroSeen=true; g.cardIntroSeen=true; g.placeIntroSeen=nil; IsInInstance=function() return inside or false,inside and 'party' or 'none' end
local function up() return B.placeIntro~=nil and B.placeIntro.shown==true end
"""
t('pop-up: existing players see it once and Not now keeps it closed',INTRO+'''
B:ScheduleWelcome(); advance(9); assert(up() and not g.placeIntroSeen); B.placeIntro.later.scripts.OnClick(B.placeIntro.later); assert(not up() and g.placeIntroSeen); B:ScheduleWelcome(); advance(9); assert(not up() and not B.db.placeEnabled)
B:ShowPlaceIntro(true); assert(up(),'the command can show it again')
''')
t('pop-up: Show me opens the page without turning anything on',INTRO+'''
B:ScheduleWelcome(); advance(9); B.placeIntro.show.scripts.OnClick(B.placeIntro.show); assert(not up() and g.placeIntroSeen and B.options.activeTab==16 and not B.db.placeEnabled and #B.db.placeRules==0)
''')
t('pop-up: waits outside dungeons and comes back after a fight',INTRO+'''
inside=true; B:ScheduleWelcome(); advance(9); assert(not up() and not g.placeIntroSeen); inside=nil; B:ScheduleWelcome(); advance(9); assert(up())
B.placeIntro.scripts.OnEvent(B.placeIntro,'PLAYER_REGEN_DISABLED'); assert(not up() and not g.placeIntroSeen); B:ScheduleWelcome(); advance(9); assert(up())
''')
t('pop-up: skipped for new installs and for people already using the page',INTRO+'''
B.db.welcomeSeen=false; B.db.onboardingVersion=nil; B.profileDB.sv.profileKeys={me='x'}; assert(not B:PlaceIntroPending() and g.placeIntroSeen)
g.placeIntroSeen=nil; B.profileDB.sv.profileKeys={me='x',other='y'}; assert(not B:PlaceIntroPending() and not g.placeIntroSeen,'a new character on an old account'); B.db.welcomeSeen=true; assert(B:PlaceIntroPending())
B:AddPlacePreset('argent'); assert(not B:PlaceIntroPending() and g.placeIntroSeen)
''')
t('page: the editor shows only the parts a rule uses',PAGE+'''
f.placeRows[1].scripts.OnClick(f.placeRows[1]); assert(f.placeAfter.shown and f.placeSlot.shown and f.placeAfterTitle.shown and f.placeExcept:GetText()~='')
COUNT[13457]=1; f.placeAddItem('13457'); assert(not f.placeAfter.shown and not f.placeSlot.shown and not f.placeAfterTitle.shown)
f.placeRows[1].scripts.OnClick(f.placeRows[1]); assert(f.placeAfter.shown and f.placeSlot.shown)
local r=B.db.placeRules[1]; r.enabled=false; B:UpdatePlacePage(); assert(f.placeRows[1].status:GetText()==B:Text('Off')); r.enabled=true; r.places={'zone:2597'}; B:PlaceRulesChanged(r.id); advance(3); B:UpdatePlacePage(); assert(f.placeRows[1].status:GetText()~='')
''')
t('page: the rules table keeps its size and scrolls',PAGE+'''
local w=f.placeList:GetHeight(); for i=1,6 do assert(B:CopyPlaceRule(B.db.placeRules[1].id)) end; B:UpdatePlacePage(); assert(f.placeList:GetHeight()==w and f.placeChild:GetHeight()==8*44 and f.placeRows[8].shown)
''')
t('page: places are listed one by one and can be removed',PAGE+'''
f.placeRows[1].scripts.OnClick(f.placeRows[1]); local r=B:PlaceRule(f.placeSelected); r.except=nil; local n=#r.places; local gone=r.places[1]; assert(n>1 and f.placeNameRows[n].shown and f.placeNameRows[1].key==gone)
f.placeNameRows[1].remove.scripts.OnClick(f.placeNameRows[1].remove); assert(#r.places==n-1 and r.places[1]~=gone and not f.placeNameRows[n].shown)
B:TogglePlaceExcept(r,'rest'); B:UpdatePlacePage(); assert(f.placeNameRows[n].except); f.placeNameRows[n].remove.scripts.OnClick(f.placeNameRows[n].remove); assert(not r.except and #r.places==n-1)
for _=1,n-1 do f.placeNameRows[1].remove.scripts.OnClick(f.placeNameRows[1].remove) end; assert(#r.places==0 and f.placeNameRows[1].text.text==B:Text('No place chosen yet') and not f.placeNameRows[1].remove.shown)
''')
t('page: the selected rule moves up and down',PAGE+'''
local a,b=B.db.placeRules[1].id,B.db.placeRules[2].id; f.placeRows[1].scripts.OnClick(f.placeRows[1]); f.placeDown.scripts.OnClick(f.placeDown); assert(B.db.placeRules[1].id==b and B.db.placeRules[2].id==a and f.placeSelected==a)
f.placeUp.scripts.OnClick(f.placeUp); assert(B.db.placeRules[1].id==a)
''')
t('page: an item held over either half can be dropped to make a rule',PAGE+'''
local held=11122; local old=GetCursorInfo; GetCursorInfo=function() if held then return 'item',held end end; ClearCursor=function() held=nil end; LOC[702]='INVTYPE_FEET'; LOC[701]='INVTYPE_FEET'; LOC[703]='INVTYPE_FEET'
local n=#B.db.placeRules; held=nil; f.placeShowTarget(); assert(not f.placeTarget:IsShown()); held=703; f.placeShowTarget(); assert(f.placeTarget:IsShown()); f.placeTarget.scripts.OnReceiveDrag(f.placeTarget); assert(#B.db.placeRules==n+1 and B:PlaceRule(f.placeSelected).items[1]==703)
f.placeTarget.scripts.OnMouseUp(f.placeTarget); assert(#B.db.placeRules==n+1); f.placeShowTarget(); assert(not f.placeTarget:IsShown())
held=701; f.placePanel.scripts.OnReceiveDrag(f.placePanel); assert(#B.db.placeRules==n+2 and not held)
held=702; InCombatLockdown=function() return true end; f.placeShowTarget(); assert(not f.placeTarget:IsShown() and not f.placeDrop() and held==702); InCombatLockdown=function() return false end; GetCursorInfo=old
''')
t('a rule for one elixir speaks for its whole line in Consumables','''
B.db.placeEnabled=true; COUNT[9187]=1; COUNT[13452]=1; local r=B:AddPlaceItem(9187); r.places={'all'}; B:PlaceRulesChanged(r.id); advance(5)
local other=B:ConsumableFamily('elixir:13452'); local far=B:ConsumableFamily('elixir:9155'); assert(icon().item==9187 and B:PlaceOwns(B:PlaceEffectKey(other)) and not B:PlaceOwns(B:PlaceEffectKey(far)))
r.enabled=false; B:PlaceRulesChanged(r.id); advance(5); assert(not B:PlaceOwns(B:PlaceEffectKey(other)))
''')
t('without the item, your everyday Consumables settings carry on','''
B.db.placeEnabled=true; COUNT[13510]=0; local r=B:AddPlaceItem(13510); r.places={'all'}; B:PlaceRulesChanged(r.id); advance(5); assert(B.placeStatus[r.id]=='missing' and not B:PlaceOwns('flask'))
''')
t('the ready-made list covers every consumable and weapon buff under a known heading','''
local groups,seen={},{}; for _,g in ipairs(B.PlaceGroups) do groups[g]=true end
local last,order=0,{}; for i,g in ipairs(B.PlaceGroups) do order[g]=i end
for _,c in ipairs(B:PlacePresetChoices()) do assert(groups[c.section],tostring(c.section)); for _,id in ipairs(c.items) do seen[id]=c.section end end
for _,f in ipairs(B.ConsumableFamilies) do for _,item in ipairs(f.items) do assert(item.equippedSlot or not B:ConsumableItemClassEligible(item) or seen[item.id],item.name) end end
for _,c in ipairs(B.CoatingChoices) do for _,pair in ipairs(c.items) do assert(seen[pair[1]]=='Weapon buffs' ,c.name) end end
assert(seen[13452]=='Elixirs: attack' and seen[13454]=='Elixirs: spells and healing' and seen[13445]=='Elixirs: health and defense' and seen[20007]=='Elixirs: spells and healing' and seen[20004]=='Elixirs: health and defense' and seen[21546]=='Elixirs: spells and healing')
assert(seen[13455]=='Other potions' and seen[13460]=='Protection potions' and seen[8827]=='Riding, swimming and travel' and seen[13510]=='Flasks' and seen[274273]=='Flasks' and seen[23123]=='Weapon buffs')
COUNT[20749]=1; local r=B:AddPlaceItem(20749); assert(r.kind=='use' and r.slot==16)
''')

t('main reminder: a failed safety change recovers by itself',LATE+QUEUE+'''
local reg,fail=RegisterStateDriver,false; RegisterStateDriver=function(f,...) if f==B.button and fail then return false end; return reg(f,...) end
pack[2]=LINK(11122); local r=on('carrot','queue','leave'); mount(true); advance(5); safety('ready'); advance(1); assert(main()); fail=true; press(); advance(2); assert(worn(14)==11122 and not B.action and not B.setupError and B.button.mountedAllowed=='unknown')
mount(false); r.enabled=false; B:PlaceRulesChanged(r.id); B.db.buffs.motw=true; refresh(); assert(not B.action,'nothing armed while unsure'); fail=false; advance(40); assert(B.action and B.action.source~='place' and not B.button.mountedAllowed)
''')
t('main reminder: a failed mounted allowance arms nothing',LATE+QUEUE+'''
local reg=RegisterStateDriver; RegisterStateDriver=function(f,s,c) if f==B.button and not c:find('mounted') then return false end; return reg(f,s,c) end
pack[2]=LINK(11122); on('carrot','queue'); mount(true); advance(6); assert(not main() and not B.setupError); mount(false); advance(40); assert(not B.button.mountedAllowed)
''')
t('main reminder: nothing is offered or used during a cast while mounted',QUEUE+'''
B.db.placeEnabled=true; COUNT[13457]=2; local r=B:AddPlaceItem(13457); r.how='queue'; r.places={'all'}; r.state='riding'; B:PlaceRulesChanged(r.id); mount(true); advance(5); safety('ready'); advance(1); assert(main())
casting='Hearthstone'; assert(press()==nil and not B.action); refresh(); assert(not main()); casting=nil; refresh(); assert(main() and press()=='item:13457')
''')
t('main reminder: a fast wheel uses one item at a time',QUEUE+'''
B.db.placeEnabled=true; COUNT[13457]=2; COUNT[13459]=2; for _,id in ipairs({13457,13459}) do local r=B:AddPlaceItem(id); r.how='queue'; r.places={'all'}; B:PlaceRulesChanged(r.id) end; advance(5)
local first=press(); assert(first); advance(.25); assert(not main() and press()==nil); advance(.5); assert(press()==nil); COUNT[13457]=1; advance(4); local second=press(); assert(second and second~=first)
''')
t('main reminder: gear needs a ready button and one press runs once',LATE+QUEUE+'''
on('argent','queue'); go('Eastern Plaguelands'); advance(5); local b=B.button; assert(main()); b.attrs['state-safety']='blocked'; press(); advance(1); assert(#equips==0)
b.attrs['state-safety']='ready'; refresh(); assert(main()); b.scripts.PreClick(nil,'LeftButton',true); b.attrs['state-safety']='blocked'; b.scripts.PostClick(nil,'LeftButton',true); assert(#equips==0); b.leftPressed=nil; b.leftPostHandled=nil
b.attrs['state-safety']='ready'; refresh(); press(); b.scripts.PostClick(nil,'LeftButton',true); advance(1); assert(#equips==1 and worn(14)==12846)
''')
t('a place name that goes missing changes nothing that is worn','''
on('argent','auto'); go('Eastern Plaguelands'); advance(14); assert(worn(14)==12846); local real=C_Map.GetAreaInfo; C_Map.GetAreaInfo=function(id) if id~=139 then return real(id) end end; B.placeAreaNames=nil; B.placeBiomeCache=nil
fire('ZONE_CHANGED'); advance(30); assert(worn(14)==12846); C_Map.GetAreaInfo=real; advance(5); go('Stormwind City'); advance(16); assert(worn(14)==501)
''')
t('an exception that cannot be read keeps the rule from starting','''
local real=C_Map.GetAreaInfo; C_Map.GetAreaInfo=function(id) if id~=139 then return real(id) end end; B.placeAreaNames=nil; local r=on('argent','auto'); r.places={'all'}; r.except={'zone:139'}; B:PlaceRulesChanged(r.id)
go('Eastern Plaguelands'); advance(20); assert(#equips==0 and B.placeStatus[r.id]=='unknown'); go('Elwynn Forest'); advance(20); assert(#equips==1,'a zone known by its own name is not the missing one')
''')
t('a landscape rule wakes up when the names arrive late','''
local real=C_Map.GetAreaInfo; C_Map.GetAreaInfo=function() end; B.placeAreaNames=nil; B.placeBiomeCache=nil; local r=on('argent'); r.places={'biome:snowy'}; B:PlaceRulesChanged(r.id); go('Winterspring'); advance(13); assert(not icon()); C_Map.GetAreaInfo=real; advance(18); assert(icon())
''')
t('Automatic waits after a border even for a rule made just now','''
on('carrot'); go('Elwynn Forest'); advance(5); go('Eastern Plaguelands'); advance(1); on('argent','auto'); advance(5); assert(#equips==0); advance(6); assert(#equips==1)
local r=B:PlaceRule(B.db.placeRules[#B.db.placeRules].id); assert(r)
''')
t('spots with odd names stay apart and broken limits switch a rule off','''
zone='A>B'; sub='C'; local one=B:PlaceSpotKey(); zone='A'; sub='B>C'; local two=B:PlaceSpotKey(); assert(one~=two and B:PlaceMatches(two,B:PlaceContext()) and not B:PlaceMatches(one,B:PlaceContext()))
B.db.placeRules={{items={12846},slot=13,places={'all'},state='flying'},{items={12846},slot=13,places={'all'},except={'bogus'}},{items={12846},slot=13,places={'all'},state='foot',except={'rest'}}}; B:InitDB()
local r=B.db.placeRules; assert(#r==3 and not r[1].enabled and not r[2].enabled and r[3].enabled)
''')
t('one sound for rules split between the icon and the main reminder',QUEUE+'''
local rings=0; B.db.sound=true; B.db.placeSoundEnabled=true; local play=B.PlayAlert; B.PlayAlert=function(self,kind,...) if kind=='place' or kind=='reminder' then rings=rings+1 end; return play(self,kind,...) end
COUNT[13457]=2; on('argent','queue'); local r=B:AddPlaceItem(13457); r.places={'zone:139'}; B:PlaceRulesChanged(r.id); go('Eastern Plaguelands'); advance(8); assert(main() and icon() and rings==1,rings)
''')
t('with the Situational sound off the main reminder still sounds',QUEUE+'''
local rings=0; B.db.sound=true; B.db.placeSoundEnabled=false; local play=B.PlayAlert; B.PlayAlert=function(self,kind,...) if kind=='reminder' then rings=rings+1 end; return play(self,kind,...) end
COUNT[13457]=2; on('argent','queue'); local r=B:AddPlaceItem(13457); r.places={'zone:139'}; B:PlaceRulesChanged(r.id); go('Eastern Plaguelands'); advance(8); assert(rings==1)
''')
t('everyday reminders do not wait for a main button that cannot run the rule',QUEUE+'''
B.db.placeEnabled=true; COUNT[13510]=2; local r=B:AddPlaceItem(13510); r.how='queue'; r.places={'all'}; B:PlaceRulesChanged(r.id); advance(5); assert(main() and B:PlaceOwns('flask')); B.button.attrs['state-safety']='blocked'; assert(not B:PlaceOwns('flask'))
B.button.attrs['state-safety']='ready'; assert(B:PlaceOwns('flask')); local arm=B.ArmPlaceQueue; B.ArmPlaceQueue=function() return false end; B.action=nil; refresh(); assert(not main() and not B:PlaceOwns('flask')); B.ArmPlaceQueue=arm; advance(12); assert(main() and B:PlaceOwns('flask'))
''')
t('a dismissed rule leaves its effect to your everyday settings','''
B.db.placeEnabled=true; COUNT[13510]=2; local r=B:AddPlaceItem(13510); r.places={'all'}; B:PlaceRulesChanged(r.id); advance(5); assert(B:PlaceOwns('flask')); B:HidePlaceAction(icon()); assert(not B:PlaceOwns('flask')); buff(17626,3600); advance(2); assert(B.placeStatus[r.id]=='active' and not B:PlaceOwns('flask'))
''')
t('a shared cooldown never counts as a use','''
B.db.placeEnabled=true; COUNT[800]=3; local r=assert(B:AddPlaceItem(800)); r.places={'all'}; B:PlaceRulesChanged(r.id); advance(5); assert(icon()); click(); cd[800]={now,30}; advance(3); assert(B.placeStatus[r.id]=='cooldown'); cd[800]=nil; advance(31); assert(icon(),'offered again')
''')
t('the undead weapon items check the weapon in your main hand','''
local class,subclass,loc=2,10,'INVTYPE_2HWEAPON'; local old=C_Item.GetItemInfoInstant; C_Item.GetItemInfoInstant=function(id) if id==700 then return id,'Weapon','',loc,1,class,subclass end; return old(id) end; gear[16]=LINK(700)
B.TemporaryCoatingState=function() return {known=true,hasEnchant=false} end; B.db.placeEnabled=true; COUNT[23122]=1; COUNT[23123]=1; local stone=B:AddPlaceItem(23122); stone.places={'all'}; B:PlaceRulesChanged(stone.id); advance(5); local staff=B.placeStatus[stone.id]
subclass=7; B:PlaceRulesChanged(stone.id); advance(5); assert(B.placeStatus[stone.id]=='due','sword '..tostring(B.placeStatus[stone.id])); subclass=19; loc='INVTYPE_RANGEDRIGHT'; B:PlaceRulesChanged(stone.id); advance(5); assert(B.placeStatus[stone.id]=='unusable','wand')
stone.enabled=false; local oil=B:AddPlaceItem(23123); oil.places={'all'}; subclass=10; loc='INVTYPE_2HWEAPON'; B:PlaceRulesChanged(oil.id); advance(5); assert(B.placeStatus[oil.id]=='due')
''')
t('pop-up: waits for open windows and skips people with rules on another character',INTRO+'''
B:Options(); B:ScheduleWelcome(); advance(9); assert(not up() and not g.placeIntroSeen); B.options:Hide(); advance(16); assert(up()); B.placeIntro:Hide(); g.placeIntroSeen=nil
g.characterSetups={Other={['Alt - Realm']={class='MAGE',settings={placeRules={{items={1}}}}}}}; assert(not B:PlaceIntroPending() and g.placeIntroSeen)
''')
t('page: the drop area goes away with the page and after a drop',PAGE+'''
local held=11122; GetCursorInfo=function() if held then return 'item',held end end; ClearCursor=function() held=nil end; f.placeShowTarget(); assert(f.placeTarget:IsShown()); f.placeDrop(); assert(not f.placeTarget:IsShown()); held=11122; f.placeShowTarget(); f.placeList.scripts.OnHide(f.placeList); assert(not f.placeTarget:IsShown())
f.placeWhere.scripts.OnClick(f.placeWhere); local heads=0; for _,row in ipairs(f.placeWhere.menu.rows) do if row.shown and row.entry.header then heads=heads+1 end end; assert(heads>=4,'place headings')
''')

FIRE='''B.db.placeEnabled=true; COUNT[13457]=2; COUNT[6049]=2; COUNT[13459]=2; local arm=B.ArmPlaceQueue; local broken; B.ArmPlaceQueue=function(self,a) if broken and a.place.item==broken then return false end; return arm(self,a) end
local function rule(id,how) local r=B:AddPlaceItem(id); r.how=how; r.places={'all'}; B:PlaceRulesChanged(r.id); return r end
'''
t('fallback: the separate icon takes over while the main button refuses a rule, then hands it back',QUEUE+FIRE+'''
broken=13457; local high,low=rule(13457,'queue'),rule(6049,'icon'); advance(6); assert(not main() and icon() and icon().item==6049 and B.placeStatus[low.id]=='due'); assert(click()=='item:6049','usable, not just shown')
COUNT[6049]=1; advance(3); broken=nil; advance(70); assert(main() and main().item==13457 and not icon() and B.placeStatus[low.id]=='waiting'); assert(press()=='item:13457')
''')
t('fallback: unrelated rules behind a refused one still get their turn',QUEUE+FIRE+'''
broken=13457; rule(13457,'queue'); local other=rule(13459,'queue'); advance(6); assert(main() and main().item==13459 and press()=='item:13459'); COUNT[13459]=1; advance(4); broken=nil; advance(70); assert(main() and main().item==13457)
''')
t('fallback: a refused gear rule does not hold up a potion behind it',LATE+QUEUE+FIRE+'''
local a2=B.ArmPlaceQueue; local gearBroken=true; B.ArmPlaceQueue=function(self,a) if gearBroken and a.place.kind=='wear' then return false end; return a2(self,a) end
on('argent','queue'); rule(13457,'queue'); go('Eastern Plaguelands'); advance(6); assert(main() and main().item==13457); gearBroken=false; advance(70); assert(main() and main().kind=='wear')
''')
t('fallback: a main button that is shut off gives its rules away and gets them back',QUEUE+FIRE+'''
local high,low=rule(13457,'queue'),rule(6049,'icon'); advance(5); assert(main() and not icon()); safety('blocked'); B.action=nil; fire('BAG_UPDATE_DELAYED'); advance(1); assert(icon() and icon().item==6049)
safety('ready'); B.button.scripts.OnAttributeChanged(B.button,'state-safety','ready'); advance(2); assert(main() and main().item==13457 and not icon())
''')
t('fallback: refusals are retried less and less often',QUEUE+FIRE+'''
broken=13457; local tries=0; local inner=B.ArmPlaceQueue; B.ArmPlaceQueue=function(self,a) tries=tries+1; return inner(self,a) end; rule(13457,'queue'); advance(300); assert(tries>=4 and tries<=9,tries)
''')
t('fallback: a use that is settling keeps its turn when the higher rule comes back',QUEUE+FIRE+'''
broken=13457; local high,low=rule(13457,'queue'),rule(6049,'icon'); advance(6); assert(icon()); click(); broken=nil; B.placeArmFailed=nil; B:EvaluatePlaces(); refresh(); assert(not main() and not icon() and B.placeStatus[low.id]=='using' and B.placeStatus[high.id]=='waiting'); COUNT[6049]=1; advance(4); assert(main() and main().item==13457)
''')
FLASK='''B.db.placeEnabled=true; COUNT[13510]=2; local r=B:AddPlaceItem(13510); r.places={'all'}; B:PlaceRulesChanged(r.id)
'''
for how in ('icon','queue'):
    t('ownership: a cast or channel releases an offer but not a use, '+how,QUEUE+FLASK+"r.how='"+how+"'; B:PlaceRulesChanged(r.id); "+'''advance(5); assert(B:PlaceOwns('flask')); casting='Hearthstone'; assert(not B:PlaceOwns('flask')); casting=nil; assert(B:PlaceOwns('flask'))
local channel; UnitChannelInfo=function() return channel end; channel='Fishing'; assert(not B:PlaceOwns('flask')); channel=nil
if r.how=='queue' then press() else click() end; assert(B.placeStatus[r.id]=='using' and B:PlaceOwns('flask')); casting='Hearthstone'; assert(B:PlaceOwns('flask'),'still settling'); casting=nil
''')
t('ownership: the main reminder comes back when a channel ends',QUEUE+FLASK+'''
r.how='queue'; B:PlaceRulesChanged(r.id); advance(5); assert(main()); local channel='Fishing'; UnitChannelInfo=function() return channel end
B.placeEvents.scripts.OnEvent(B.placeEvents,'UNIT_SPELLCAST_CHANNEL_START','player'); advance(.2); assert(not main()); channel=nil; B.placeEvents.scripts.OnEvent(B.placeEvents,'UNIT_SPELLCAST_CHANNEL_STOP','player'); advance(.2); assert(main() and B:PlaceOwns('flask'))
''')
t('ownership: moving a rule between the two reminders never leaves both offering',QUEUE+FLASK+'''
advance(5); assert(icon() and not main() and B:PlaceOwns('flask')); r.how='queue'; B:PlaceRulesChanged(r.id); advance(2); assert(main() and not icon() and B:PlaceOwns('flask')); r.how='icon'; B:PlaceRulesChanged(r.id); advance(2); assert(icon() and not main() and B:PlaceOwns('flask'))
r.how='remind'; B:PlaceRulesChanged(r.id); advance(2); assert(icon() and not B:PlaceOwns('flask')); r.enabled=false; B:PlaceRulesChanged(r.id); advance(2); assert(not B:PlaceOwns('flask'))
''')
t('with no window to show, a click rule holds nothing back',"RegisterStateDriver=function() return false end\n"+'''
B.db.placeEnabled=true; COUNT[13510]=1; local r=B:AddPlaceItem(13510); r.places={'all'}; B:PlaceRulesChanged(r.id); advance(5)
assert(not B.placeWindow and not B:PlaceOwns('flask'))
''')
t('ownership: a blocked window releases what it shows and what waits behind it',QUEUE+FLASK+'''
local function block(v) for _,x in ipairs(B.placeWindow.rows) do x.attrs['state-safety']=v end end
on('argent'); go('Eastern Plaguelands'); advance(5); assert(icon().kind=='wear' and use() and B:PlaceOwns('flask')); block('blocked'); assert(not B:PlaceOwns('flask')); block('ready'); click('RightButton'); assert(icon().item==13510 and B:PlaceOwns('flask'))
block('blocked'); assert(not B:PlaceOwns('flask'))
''')
t('ownership: the everyday click icon waits for a rule and carries on without it',QUEUE+FLASK+'''
B.db.consumablesEnabled=true; B.db.consumableFamilies.flask=true; B.db.consumableModes=B.db.consumableModes or {}; B.db.consumableModes.flask='manual'; B:InvalidateConsumables(); advance(5); refresh()
local function everyday() local e=B:ManualConsumableProjection(B:GetAuras('player',false),B:RebuildConsumableCache(false)); for _,x in ipairs(e) do if x.family.key=='flask' then return true end end; return false end
local fam=B:ConsumableFamily('flask'); local _,why=B:ResolveConsumable(fam,true,true); assert(icon() and not everyday() and tostring(why):find('Situational')); casting='Hearthstone'; assert(everyday()); casting=nil; assert(not everyday())
B:HidePlaceAction(icon()); assert(everyday(),'dismissed'); r.how='queue'; r.enabled=true; B:PlaceRulesChanged(r.id,true); B.placeVisits[r.id].hidden=nil; advance(4); assert(main() and not everyday())
B.button.attrs['state-safety']='blocked'; assert(everyday(),'blocked driver'); B.button.attrs['state-safety']='ready'; B.ArmPlaceQueue=function() return false end; B:Commit(nil,'test'); refresh(); advance(1); assert(not main() and everyday(),'failed arming')
''')

t('fine-tuning: the empty page and the announcement say everyday pages are enough',"""
B:ShowPlaceOptions(); B:UpdatePlacePage(); local f=B.options
assert(f.placeBlank:IsShown() and f.placeBlank:GetText():find('fine%-tuning') and f.placeBlank:GetText():find('comes before your everyday reminder'))
B:ShowPlaceIntro(true); assert(B.placeIntro.foot:GetText():find('optional fine%-tuning')); COUNT[13510]=1; B.db.placeEnabled=true; B:AddPlaceItem(13510); B:UpdatePlacePage(); assert(not f.placeBlank:IsShown())
""")

EVERYDAY="""B.db.consumablesEnabled=true; B.db.consumableFamilies.flask=true; B.db.consumableModes=B.db.consumableModes or {}; B.db.consumableModes.flask='manual'; B:InvalidateConsumables()
local function everyday() for _,x in ipairs(B:ManualConsumableProjection(B:GetAuras('player',false),B:RebuildConsumableCache(false))) do if x.family.key=='flask' then return true end end; return false end
"""
t('drag: a rejected click on one icon keeps the other holds',QUEUE+FLASK+EVERYDAY+"""
r.how='queue'; B:PlaceRulesChanged(r.id); COUNT[13457]=2; local p=B:AddPlaceItem(13457); p.places={'all'}; B:PlaceRulesChanged(p.id); advance(5); refresh(); local f=use(); f.attrs.item='item:1'; f.scripts.PreClick(f,'LeftButton'); assert(not f.attrs.type1 and B:PlaceOwns('flask') and not everyday())
""")
t('ownership: stealth and death let go at once',QUEUE+FLASK+"""
advance(5); assert(icon() and B:PlaceOwns('flask')); local old=IsStealthed; IsStealthed=function() return true end; assert(not B:PlaceOwns('flask')); IsStealthed=old; assert(B:PlaceOwns('flask')); UnitIsDeadOrGhost=function() return true end; assert(not B:PlaceOwns('flask'))
""")
t('ownership: a row that refuses its item lets go of its effect and leaves the other rows alone',QUEUE+FLASK+"""
COUNT[13457]=2; local p=B:AddPlaceItem(13457); p.places={'all'}; B:PlaceRulesChanged(p.id); advance(5); local f=use(); assert(icon().item==13510 and B:PlaceOwns('flask') and B:PlaceOwns(B.placeDue[2].effect))
local set,no=f.SetAttribute,true; f.SetAttribute=function(s,k,v) if no and k=='item' and v then return end; return set(s,k,v) end; B:ArmPlaceButton(f,nil); B:EvaluatePlaces(); assert(f.refused and not f.attrs.type1,'refused'); assert(not B:PlaceOwns('flask'),'lets go'); assert(B:PlaceOwns(B.placeDue[2].effect),'other row')
no=false; B:EvaluatePlaces(); assert(not f.refused and f.attrs.item=='item:13510' and B:PlaceOwns('flask'))
""")
t('riding: a button that stays blocked after riding was allowed gives its rules away for a while',QUEUE+FIRE+"""
local relaxed=0; local reg=RegisterStateDriver; RegisterStateDriver=function(f,s,c) if f==B.button and not c:find('mounted') then relaxed=relaxed+1; local out=reg(f,s,c); f.attrs['state-safety']='blocked'; return out end; return reg(f,s,c) end
local high,low=rule(13457,'queue'),rule(6049,'icon'); for _,r in ipairs({high,low}) do r.state='riding'; B:PlaceRulesChanged(r.id) end
mount(true); safety('blocked'); advance(9); assert(relaxed>=1 and not main() and icon() and icon().item==6049,'the icon takes over'); advance(120); assert(relaxed<=7,relaxed)
RegisterStateDriver=function(f,s,c) local out=reg(f,s,c); if f==B.button then f.attrs['state-safety']=c:find('mounted') and 'blocked' or 'ready' end; return out end; advance(62); B.button.scripts.OnAttributeChanged(B.button,'state-safety','ready'); advance(2); assert(main() and main().item==13457 and not icon(),'and hands them back')
""")
t('casting: events for everyone are used when the player-only ones are refused, and others are ignored',"""
local seen={}; local make=CreateFrame; CreateFrame=function(...) local f=make(...); local re=f.RegisterEvent; f.RegisterUnitEvent=function(s,e) return false end; f.RegisterEvent=function(s,e) seen[e]=true; return re(s,e) end; return f end
B.db.placeEnabled=true; COUNT[13510]=2; local r=B:AddPlaceItem(13510); r.places={'all'}; B:PlaceRulesChanged(r.id); assert(seen.UNIT_SPELLCAST_CHANNEL_STOP); CreateFrame=make; advance(5)
local asked=0; local rq=B.RequestRefresh; B.RequestRefresh=function(s,why,...) if why=='situational cast' then asked=asked+1 end; return rq(s,why,...) end; local h=B.placeEvents.scripts.OnEvent; h(B.placeEvents,'UNIT_SPELLCAST_CHANNEL_STOP','target'); assert(asked==0); h(B.placeEvents,'UNIT_SPELLCAST_CHANNEL_STOP','player'); assert(asked==1)
""")

t('starting places: protection potions begin with raids that suit them and stay editable',"""
B.db.placeEnabled=true; local function made(id) COUNT[id]=1; local r=B:AddPlaceItem(id); return table.concat(r.places,','),r end
for id,want in pairs({[6049]='map:249,map:409,map:469',[13457]='map:249,map:409,map:469',[6050]='map:3052,map:533',[13456]='map:3052,map:533',[6052]='map:2981,map:531',[13458]='map:2981,map:531',[6048]='map:2981,map:533',[13459]='map:2981,map:533',[13461]='map:3052',[13460]='',[9224]='',[9036]=''}) do local got=made(id); assert(got==want,id..' '..got) end
local instances={}; for _,i in ipairs(B.PlaceInstances) do instances['map:'..i.id]=true end; for _,preset in ipairs(B.PlacePresets) do for _,key in ipairs(preset.places) do assert(not key:find('^map:') or instances[key],key) end end
local first=B.db.placeRules[1]; for _,r in ipairs(B.db.placeRules) do if r.items[1]==13457 then first=r end end; B:TogglePlace(first,'map:409'); assert(table.concat(first.places,',')=='map:249,map:469')
for _,p in ipairs(B.PlacePresets) do if p.items[1]==13457 or p.items[1]==6049 then assert(#p.places==3,'the ready-made rule itself is unchanged') end end
""")
t('starting places: a fire potion is offered in Onyxia and not outside',"""
B.db.placeEnabled=true; COUNT[13457]=1; B:AddPlacePreset('item:13457'); go('Stormwind City'); advance(8); assert(not icon()); go("Onyxia's Lair",'raid',249); advance(8); assert(icon() and icon().item==13457)
""")

t('Useful here only lists carried and equipped matches and never creates rules on open',"""
local function found(key) for _,choice in ipairs(B:PlacePresetChoices(true)) do if choice.key==key then return choice end end end
pack[1],pack[2]=LINK(12846),LINK(11122); LOC[286646]='INVTYPE_TRINKET'; gear[13]=LINK(286646)
go('Western Plaguelands')
assert(found('argent').tipItem==12846 and not found('carrot') and not found('item:286646'))
IsSubmerged=function() return true end; assert(found('item:286646').inventory=='Equipped')
assert(not found('item:9452')); assert(#B.db.placeRules==0 and not B.placeWatching)
go('Stormwind City'); assert(not B:AddPlacePreset('argent',nil,true))
mount(true); local r=assert(B:AddPlacePreset('carrot',nil,true)); assert(r.how=='icon' and r.after=='remind' and #equips==0)
""")

t('Creature suggestions need a readable hostile NPC and leave place selection to the player',"""
COUNT[250955]=2; COUNT[250954]=2
local function match(key) for _,v in ipairs(B:PlacePresetChoices(true)) do if v.key==key then return v end end end
UnitCreatureType=function() return 'Bête',1 end
UnitCanAttack=function() return true end; UnitIsPlayer=function() return false end
assert(match('item:250955').reason and not match('item:250954'))
UnitCreatureType=function() return 'Bête',{secret=true} end; assert(not match('item:250955'))
UnitCreatureType=function() return 'Bête',1 end; UnitIsPlayer=function() return true end; assert(not match('item:250955'))
UnitIsPlayer=function() return false end
local r=assert(B:AddPlacePreset('item:250955',nil,true)); assert(#r.places==0 and r.how=='icon')
""")

t('Day and night use the game signal and clear offers when it becomes unreadable',"""
local day=true; C_DateAndTime={IsDayTime=function() return day end}; playerClass='PALADIN'
LOC[278545]='INVTYPE_WRIST'; pack[1]=LINK(278545); gear[9]=LINK(650)
B.db.placeEnabled=true; local r=assert(B:AddPlacePreset('item:278545'))
assert(r.state=='day' and r.how=='remind' and B.placeDayEvent)
advance(6); assert(icon() and icon().item==278545)
day=false; fire('DIEL_CYCLE_CHANGED'); advance(4); assert(not icon())
day=true; fire('DIEL_CYCLE_CHANGED'); advance(4); assert(icon() and #equips==0)
day={secret=true}; fire('DIEL_CYCLE_CHANGED'); advance(4); assert(not icon())
B:RemovePlaceRule(r.id); assert(not B.placeDayEvent and not B.placeEvents.registered.DIEL_CYCLE_CHANGED)
""")

t('Argent Dawn Exalted guidance leaves existing trinket rules available',"""
go('Western Plaguelands'); pack[1]=LINK(12846)
local reaction=7; C_Reputation={GetFactionDataByID=function(id) assert(id==529); return {reaction=reaction} end}
assert(B:PlacePresetChoices(true)[1].key=='argent')
reaction=8; assert(#B:PlacePresetChoices(true)==0)
local r=assert(B:AddPlacePreset('argent')); assert(r.items[3]==12846 and #r.places==4)
""")

t('Holy Water is a manual nudge and the Eskhandar set entry cannot change your gear',"""
CLASS[13180]=0; COUNT[13180]=2
local r=assert(B:AddPlacePreset('item:13180')); assert(r.kind=='use' and r.how=='remind' and r.places[1]=='map:329')
local set; for _,entry in ipairs(B:PlacePresetChoices()) do if entry.key=='set:1' then set=entry end end
assert(set.catalogOnly and set.setProgress and not B:AddPlacePreset(set.key) and #equips==0)
""")

t('Set is a night suggestion only when enough pieces are actually equipped',"""
local day=false; C_DateAndTime={IsDayTime=function() return day end}
LOC[18202]='INVTYPE_WEAPONOFFHAND'; LOC[18203]='INVTYPE_WEAPONMAINHAND'; LOC[18204]='INVTYPE_CLOAK'; LOC[18205]='INVTYPE_NECK'
gear[16],gear[17],pack[2]=LINK(18203),LINK(18202),LINK(18204)
local function found() for _,entry in ipairs(B:PlacePresetChoices(true)) do if entry.key=='set:1' then return entry end end end
assert(not found())
gear[15],pack[2]=pack[2],nil
assert(found().catalogOnly and not B:AddPlacePreset('set:1',nil,true))
day=true; assert(not found())
""")

t('Useful here UI adds a matching rule and opens it for editing',"""
go('Western Plaguelands'); pack[1]=LINK(12846)
B:ShowPlaceOptions(); local f=B.options; f.placeUseful.scripts.OnClick(f.placeUseful)
local row=f.placeUseful.menu.rows[1]; assert(row.choice=='argent' and #B.db.placeRules==0)
row.scripts.OnClick(row)
assert(#B.db.placeRules==1 and f.placeSelected==B.db.placeRules[1].id and not B.db.placeEnabled)
""")

if __name__=='__main__':
    from test_bufftap import tests,failures
    print('PLACES',len(tests),len(failures))
