-- This Source Code Form is subject to the terms of the Mozilla Public
-- License, v. 2.0. See LICENSE-MPL-2.0.txt.
local _,B=...
local A=B.API
local function L(key,...) return B:Text(key,...) end

-- Situational rules: gear to wear and things to use, by place. Out of combat only, never through the BuffTap key, wheel or macro.
-- With the page off, or with no enabled rule and nothing to put back, no event is registered and no timer runs.
-- Automatic changes wait PLACE_DELAY after a border so a short crossing swaps nothing. Reminders only wait SHOW_DELAY.
local PLACE_DELAY,SHOW_DELAY,STATE_DELAY,RETRY,MAX_RULES,MAX_ITEMS,MAX_PLACES=10,2,1.5,1,60,20,60
local LATE=60 -- how long a swap that seemed to fail may still arrive
local TWO_SLOTS={[11]=12,[12]=11,[13]=14,[14]=13}
local EQUIP_SLOTS={INVTYPE_HEAD={1},INVTYPE_NECK={2},INVTYPE_SHOULDER={3},INVTYPE_BODY={4},INVTYPE_CHEST={5},INVTYPE_ROBE={5},INVTYPE_WAIST={6},
  INVTYPE_LEGS={7},INVTYPE_FEET={8},INVTYPE_WRIST={9},INVTYPE_HAND={10},INVTYPE_FINGER={11,12},INVTYPE_TRINKET={13,14},INVTYPE_CLOAK={15},INVTYPE_TABARD={19},
  INVTYPE_WEAPON={16},INVTYPE_WEAPONMAINHAND={16},INVTYPE_2HWEAPON={16},INVTYPE_WEAPONOFFHAND={17},INVTYPE_HOLDABLE={17},INVTYPE_SHIELD={17},
  INVTYPE_RANGED={18},INVTYPE_RANGEDRIGHT={18},INVTYPE_THROWN={18},INVTYPE_RELIC={18}}
local GEAR_SLOTS={}; for _,slots in pairs(EQUIP_SLOTS) do for _,slot in ipairs(slots) do GEAR_SLOTS[slot]=true end end
local STATES={any=true,foot=true,riding=true,swimming=true,underwater=true,day=true,night=true}
local GROUPS={any=true,alone=true,group=true,raid=true}
local setQueue -- defined with the alerts below
local HOWS={icon=true,queue=true,auto=true,remind=true}
local AFTERS={auto=true,remind=true,leave=true}
local function has(list,id) for _,v in ipairs(list) do if v==id then return true end end return false end
-- True or false, or nil when the game's answer can't be read. An API that doesn't exist counts as false.
local function flag(fn,...)
  if type(fn)~="function" then return false end
  local ok,v=pcall(fn,...)
  if not ok or not A.Public(v) or v==nil then return nil end
  return v~=false and v~=0
end

-- ---------- Settings ----------
local function store()
  if type(BuffTapDB)~="table" then BuffTapDB={} end
  if type(BuffTapDB.placeGear)~="table" then BuffTapDB.placeGear={} end
  return BuffTapDB.placeGear
end
-- What each slot held before BuffTap changed it. Written before the change is asked for, so a reload or
-- switching the page off halfway never loses it. Per character, never exported or shared by a profile.
function B:PlaceGearMemory() return store() end

-- The class buff a rule names: a My buffs entry, or one only this page knows. Then the page's own entry.
function B:PlaceSpell(key)
  if type(key)~="string" then return nil end
  for _,entry in ipairs(self.PlaceSpells) do
    if entry.key==key then return entry.buff and self:FindBuff(entry.buff) or entry,entry end
  end
end
local function whole(v,low,high) return A.Number(v) and v%1==0 and v>=low and v<=high end
-- An exact spot is saved as "at:Zone>Area". The ">" between the two names is the only plain one. Inside a name, ">" and
-- "%" are written as codes, so two places never share a key.
local MAX_KEY=240
local function code(name) return (name:gsub("%%","%%25"):gsub(">","%%3E")) end
local function decode(name) return (name:gsub("%%3E",">"):gsub("%%25","%%")) end
local function spotValue(zone,sub) return code(zone)..">"..code(sub) end
local function spotNames(value)
  local zone,sub=value:match("^([^>]+)>([^>]+)$")
  if zone and not value:gsub("%%25",""):gsub("%%3E",""):find("%",1,true) then return decode(zone),decode(sub) end
end
-- Earlier betas saved "spot:Zone>Area", at first as plain names and then with codes. Gives the two names, or nothing when
-- the key could mean two different places.
local function oldSpot(value)
  local zone,sub=value:match("^([^>]+)>([^>]+)$")
  if zone and not (spotNames(value) and value:find("%",1,true)) then return zone,sub end
end
local function currentKey(key)
  local value=type(key)=="string" and key:match("^spot:(.+)$"); local zone,sub
  if value then zone,sub=oldSpot(value) end
  local new=zone and "at:"..spotValue(zone,sub)
  return new and #new<=MAX_KEY and new or key
end
local function validPlace(key)
  return type(key)=="string" and #key<=MAX_KEY and (key=="all" or key=="dungeons" or key=="raids" or key=="battlegrounds" or key=="rest" or key:match("^spot:.+>.+$") or key:match("^at:") and spotNames(key:sub(4)) or key:match("^zone:%d+$") or key:match("^map:%d+$")
    or key:match("^map:%d+:.+$") or key:match("^biome:%l+$") or key:match("^name:.+$")) and true or false
end
-- Rules can come from a shared setup, so only known fields with sensible values are kept.
local function cleanRule(rule)
  if type(rule)~="table" then return nil end
  local use,fishing=rule.kind=="use",rule.kind=="fishing"
  if rule.kind=="spell" then
    if not B:PlaceSpell(rule.spell) then return nil end
    use=true
  end
  -- A limit that can't be read must not quietly widen the rule, so the rule is switched off instead.
  local lost=rule.state~=nil and not STATES[rule.state] or rule.group~=nil and not GROUPS[rule.group] or rule.except~=nil and type(rule.except)~="table"
  local listed,all=0,0
  for _,key in ipairs(type(rule.except)=="table" and rule.except or {}) do listed=listed+1; if key=="all" or not validPlace(key) then lost=true end end
  for _ in pairs(type(rule.except)=="table" and rule.except or {}) do all=all+1 end
  if all~=listed or listed>MAX_PLACES then lost=true end -- a gap or an overlong list would lose exceptions
  local out={kind=(use or fishing) and rule.kind or nil,spell=rule.kind=="spell" and rule.spell or nil,items={},places={},id=whole(rule.id,1,1e9) and rule.id or nil,enabled=rule.enabled~=false and not lost}
  for _,id in ipairs(type(rule.items)=="table" and rule.items or {}) do
    if whole(id,1,1e8) and #out.items<(use and 1 or MAX_ITEMS) and not has(out.items,id) then out.items[#out.items+1]=id end
  end
  for _,key in ipairs(type(rule.places)=="table" and rule.places or {}) do
    key=currentKey(key)
    if validPlace(key) and #out.places<MAX_PLACES and not has(out.places,key) then out.places[#out.places+1]=key end
  end
  for _,key in ipairs(type(rule.except)=="table" and rule.except or {}) do
    key=currentKey(key)
    if key~="all" and validPlace(key) and #(out.except or {})<MAX_PLACES and not has(out.except or {},key) then out.except=out.except or {}; out.except[#out.except+1]=key end
  end
  if out.spell or fishing then out.items={} elseif not out.items[1] then return nil end
  -- Whether an item goes on the weapon comes from the item, never from the saved rule.
  if use then local known=not out.spell and B:PlaceUseInfo(out.items[1]); out.slot=known and known.weapon and 16 or nil
  elseif fishing then out.wait=B:PlaceWait(rule.wait)
  elseif GEAR_SLOTS[rule.slot] then out.slot=rule.slot else return nil end
  out.use=not use and not fishing and rule.use==true or nil -- worn gear with an effect to click
  out.state=STATES[rule.state] and rule.state or "any"
  out.group=GROUPS[rule.group] and rule.group or "any"
  out.how=HOWS[rule.how] and not (use and rule.how=="auto") and rule.how or "icon"
  if not use and not fishing then out.after=AFTERS[rule.after] and rule.after or out.how=="auto" and "auto" or "remind" end
  return out
end
function B:InitPlaces()
  local db=self.db
  if type(db.placeRules)~="table" then db.placeRules={} end
  for slot,mem in pairs(store()) do
    if not GEAR_SLOTS[slot] or type(mem)~="table" or not A.Text(mem.usual) or not A.Number(mem.item) then store()[slot]=nil
    else
      mem.queue=mem.queue==true or nil; mem.tries=nil; mem.hidden=mem.hidden==true or nil; mem.window=mem.window==true or nil; mem.told=mem.told==true or nil
      if not A.Number(mem.rule) then mem.rule=nil end
      if not AFTERS[mem.after] then mem.after="remind" end
      if not A.Text(mem.guid) then mem.guid=nil end
      if not A.Text(mem.usualGUID) then mem.usualGUID=nil end
      local function bad(p) return type(p)~="table" or not whole(p.item,1,1e8) or not A.Text(p.guid) or not A.Text(p.link)
        or not A.Number(p.untilAt) or p.kind~="wear" and p.kind~="back" end
      if mem.request and bad(mem.request) then mem.request=nil end
      if type(mem.late)~="table" then mem.late=nil end
      for key,p in pairs(mem.late or {}) do if bad(p) then mem.late[key]=nil end end
      -- Old interrupted swaps recorded only an item ID for what was worn first.
      if mem.prevItem or mem.sent then mem.guid=nil end
    end
  end
  local seen,clean={},{}
  for _,rule in ipairs(db.placeRules) do
    local good=#clean<MAX_RULES and cleanRule(rule)
    if good then
      if good.id and seen[good.id] then good.id=nil end
      if good.id then seen[good.id]=true end
      clean[#clean+1]=good
    end
  end
  db.placeRules=clean
  self.placeVisits=nil
  for _,rule in ipairs(clean) do rule.id=rule.id or self:NextPlaceRuleID() end
  for axis,default in pairs({placeWindowX=-380,placeWindowY=120}) do
    local at=A.Number(db[axis]) and db[axis] or default
    db[axis]=math.max(-4000,math.min(4000,at))
  end
  self:SyncPlaces()
end
function B:NextPlaceRuleID()
  local top=0
  for _,rule in ipairs(self.db.placeRules) do if type(rule)=="table" and A.Number(rule.id) then top=math.max(top,rule.id) end end
  for _,mem in pairs(store()) do if type(mem)=="table" and A.Number(mem.rule) then top=math.max(top,mem.rule) end end
  self.placeRuleTop=math.max(self.placeRuleTop or 0,top)+1
  return self.placeRuleTop
end
function B:PlaceRule(id)
  for index,rule in ipairs(self.db.placeRules) do if rule.id==id then return rule,index end end
end

-- ---------- Where am I now ----------
-- Zone names are kept once read, so a rule can still tell it is over when the game can't name its zones later.
local function savedNames()
  local g=B.profileDB and B.profileDB.global; if not g then return {} end
  local locale=A.Call(GetLocale) or "?"
  if type(g.placeNames)~="table" or g.placeNames.locale~=locale or type(g.placeNames.names)~="table" then g.placeNames={locale=locale,names={}} end
  return g.placeNames.names
end
local function areaName(id)
  B.placeAreaNames=B.placeAreaNames or {}
  local name=B.placeAreaNames[id]
  if name==nil then
    name=A.Call(C_Map and C_Map.GetAreaInfo,id)
    if A.Text(name) then B.placeAreaNames[id]=name; local names=savedNames(); if names[id]~=name then names[id]=name end
    else name=savedNames()[id]; name=A.Text(name) and name or nil end
  end
  return name
end
-- True when this zone's name belongs to a place on the list. Then a name that can't be read is some other place.
local function zoneKnown(zone)
  for _,id in ipairs(B.PlaceZones) do if areaName(id)==zone then return true end end
  for _,entry in ipairs(B.PlaceInstances) do if areaName(entry.area)==zone then return true end end
  return false
end
-- Returns the landscapes here, then the ones that can't be ruled out yet because a name is missing.
function B:PlaceBiomesAt(zone,sub)
  local found,unsure,known={},{},zoneKnown(zone)
  local function isZone(id) local name=areaName(id); if name then return name==zone elseif known then return false end end
  for _,biome in ipairs(self.PlaceBiomes) do
    local hit,maybe=false,false
    for _,id in ipairs(biome.zones) do local match=isZone(id); if match then hit=true; break elseif match==nil then maybe=true end end
    if not hit and A.Text(sub) then
      for _,pair in ipairs(biome.subzones) do
        local match,name=isZone(pair[2]),areaName(pair[1])
        if match and name==sub then hit=true; break elseif match~=false and (not name or name==sub) then maybe=true end
      end
    end
    if hit then found[biome.key]=true elseif maybe then unsure[biome.key]=true end
  end
  return found,unsure
end
-- Nil means the place could not be read, and nothing changes until it can.
function B:PlaceContext()
  local zone=A.Call(GetRealZoneText)
  if not A.Text(zone) then return nil end
  local sub
  if type(GetSubZoneText)=="function" then
    sub=A.Call(GetSubZoneText); if type(sub)~="string" then return nil end
    if sub=="" then sub=nil end
  end
  local ok,_,kind,_,_,_,_,_,map=pcall(GetInstanceInfo)
  if not ok or not A.Text(kind) or kind~="none" and not A.Number(map) then return nil end
  local cached=self.placeBiomeCache
  if not cached or cached.zone~=zone or cached.sub~=sub or cached.untilAt and GetTime()>=cached.untilAt then
    local biomes,unsure=self:PlaceBiomesAt(zone,sub)
    -- Some area names were not readable yet, so the answer is only trusted for a moment.
    cached={zone=zone,sub=sub,biomes=biomes,unsure=unsure,untilAt=next(unsure) and GetTime()+10 or nil}; self.placeBiomeCache=cached
  end
  -- These three are nil when unreadable, and a rule that depends on them then stays as it is.
  local mounted,raid=flag(IsMounted),flag(IsInRaid)
  local members=A.Call(GetNumSubgroupMembers)
  local swimming,submerged,group=false,false,raid
  if mounted~=true then swimming=flag(IsSwimming); submerged=flag(IsSubmerged) end
  if raid==false then group=nil; if A.Number(members) then group=members>0 end end
  return {zone=zone,sub=sub,kind=kind,map=A.Number(map) and map or nil,biomes=cached.biomes,unsure=cached.unsure,mounted=mounted,swimming=swimming,submerged=submerged,resting=flag(IsResting),raid=raid,group=group}
end
-- Nil means the game would not say.
function B:PlaceMatches(key,ctx)
  if key=="all" then return true end
  if key=="rest" then return ctx.resting end
  if key=="battlegrounds" then return ctx.kind=="pvp" end
  if key=="dungeons" then return ctx.kind=="party" end
  if key=="raids" then return ctx.kind=="raid" end
  local kind,value=key:match("^(%l+):(.+)$")
  if kind=="map" then return ctx.kind~="none" and ctx.map==tonumber(value:match("^%d+")) end
  if kind=="biome" then if ctx.biomes[value] then return true elseif ctx.unsure[value] then return nil end; return false end
  if kind=="zone" then
    local name=areaName(tonumber(value)); if name then return name==ctx.zone end
    if ctx.kind~="none" or zoneKnown(ctx.zone) then return false end
    return nil
  end
  if kind=="at" then return ctx.sub~=nil and value==spotValue(ctx.zone,ctx.sub) end
  if kind=="spot" then
    if ctx.sub==nil then return false end
    local plain=value==ctx.zone..">"..ctx.sub
    if oldSpot(value) then return plain end
    -- It may mean this place or another one. Nothing starts on a guess until the place is chosen again.
    if plain or value==spotValue(ctx.zone,ctx.sub) then return nil end
    return false
  end
  if kind=="name" then return value==ctx.zone or value==ctx.sub end
  return false
end
function B:PlaceName(key)
  if key=="rest" then return L("In a city or inn") elseif key=="battlegrounds" then return L("All battlegrounds") end
  if key=="all" then return L("Everywhere") elseif key=="dungeons" then return L("All dungeons") elseif key=="raids" then return L("All raids") end
  local kind,value=tostring(key):match("^(%l+):(.+)$")
  if kind=="biome" then for _,biome in ipairs(self.PlaceBiomes) do if biome.key==value then return L(biome.name) end end end
  if kind=="zone" then return areaName(tonumber(value)) or L("Unknown place") end
  if kind=="map" then
    for _,entry in ipairs(self.PlaceInstances) do if entry.id==tonumber(value) then return areaName(entry.area) or entry.name end end
    return value:match("^%d+:(.+)$") or L("Unknown place")
  end
  if kind=="at" then local zone,sub=spotNames(value); if sub then return sub.." ("..zone..")" end end
  if kind=="spot" then local zone,sub=value:match("^(.-)>(.+)$"); if sub then return sub.." ("..zone..")" end end
  return kind=="name" and value or L("Unknown place")
end
-- The most exact key for where you stand now. An instance that isn't listed keeps its map ID and its name.
function B:PlaceHereKey()
  local ctx=self:PlaceContext(); if not ctx then return nil end
  if ctx.kind~="none" then
    for _,entry in ipairs(self.PlaceInstances) do if entry.id==ctx.map then return "map:"..ctx.map end end
    return ctx.map>0 and "map:"..ctx.map..":"..ctx.zone or "name:"..ctx.zone
  end
  for _,id in ipairs(self.PlaceZones) do if areaName(id)==ctx.zone then return "zone:"..id end end
  return "name:"..ctx.zone
end
-- Nil means it can't be told right now.
-- The exact spot, like one town or cave, when the game names one.
function B:PlaceSpotKey()
  local ctx=self:PlaceContext()
  return ctx and ctx.sub and ctx.sub~=ctx.zone and "at:"..spotValue(ctx.zone,ctx.sub) or nil
end
-- True, false, or nil when that depends on something the game would not say.
local function anyPlace(self,list,ctx)
  local result=false
  for _,key in ipairs(list or {}) do
    local match=self:PlaceMatches(key,ctx)
    if match then return true elseif match==nil then result=nil end
  end
  return result
end
local function stateMatches(rule,ctx)
  local state,group=true,true
  if rule.state=="riding" then state=ctx.mounted elseif rule.state=="swimming" then state=ctx.swimming elseif rule.state=="underwater" then state=ctx.submerged
  elseif rule.state=="day" or rule.state=="night" then
    if not ctx.dayRead then
      ctx.dayRead=true
      local day=A.Call(C_DateAndTime and C_DateAndTime.IsDayTime)
      if type(day)=="boolean" then ctx.day=day end
    end
    if ctx.day==nil then state=nil else state=ctx.day==(rule.state=="day") end
  elseif rule.state=="foot" then
    if ctx.mounted or ctx.swimming then state=false elseif ctx.mounted==nil or ctx.swimming==nil then state=nil end
  end
  if rule.group=="raid" then group=ctx.raid elseif rule.group=="group" then group=ctx.group
  elseif rule.group=="alone" then if ctx.group==nil then group=nil else group=not ctx.group end end
  if state==false or group==false then return false end
  if state==nil or group==nil then return nil end
  return true
end
-- A flight path takes your controls away; an ordinary mount never does.
local function flying()
  local taxi=flag(UnitOnTaxi,"player")
  if taxi and flag(HasFullControl)==true then return false end
  return taxi
end
-- Only when both answers are readable and agree.
local function surelyFlying() return flag(UnitOnTaxi,"player")==true and flag(HasFullControl)==false end

-- ---------- Items ----------
function B:PlaceItemSlots(id)
  if not C_Item or type(C_Item.GetItemInfoInstant)~="function" then return nil end
  local ok,_,_,_,loc=pcall(C_Item.GetItemInfoInstant,id)
  return ok and A.Text(loc) and EQUIP_SLOTS[loc] or nil
end
function B:PlaceSpellName(key)
  local def=self:PlaceSpell(key); if not def then return "" end
  local name=A.Call(C_Spell and C_Spell.GetSpellName,def.ranks[1])
  return A.Text(name) and name or def.name
end
-- Name, icon and what a tooltip can show for a rule. item is the one in use, if known.
function B:PlaceRuleLook(rule,item)
  if rule.kind=="fishing" then return L("Weapons after fishing"),136245 end
  if rule.kind=="spell" then
    local def=self:PlaceSpell(rule.spell); local best=self:Resolve(def,"player")
    return self:PlaceSpellName(rule.spell),best and best.icon or def.icon,nil,best and best.id or def.ranks[#def.ranks]
  end
  item=item or rule.items[1]
  return self:PlaceItemName(item),self:IconFor(item),item
end
function B:PlaceItemName(id,fallback)
  local name=A.Call(C_Item and C_Item.GetItemInfo,id)
  if A.Text(name) then return name end
  self.placeItemsAsked=self.placeItemsAsked or {}
  if not self.placeItemsAsked[id] and C_Item and C_Item.RequestLoadItemDataByID then self.placeItemsAsked[id]=true; pcall(C_Item.RequestLoadItemDataByID,id) end
  if fallback then return fallback end
  local known=self:PlaceUseInfo(id); if known and known.name then return known.name end
  for _,preset in ipairs(self.PlacePresets) do if #preset.items==1 and preset.items[1]==id then return preset.name end end
  return L("Item %s",tostring(id))
end
-- Enchant, gems and suffix tell two copies apart; the later link fields change with your level.
local function linkKey(link)
  local fields=A.Text(link) and link:match("item:([%-%d:]+)")
  if not fields then return nil end
  local out={}
  for value in (fields..":"):gmatch("([^:]*):") do out[#out+1]=value=="" and "0" or value; if #out==7 then break end end
  return table.concat(out,":"),tonumber(out[1])
end
-- Everything in the link except your level and talents, which change by themselves.
local function fullKey(link)
  local fields=A.Text(link) and link:match("item:([%-%d:]+)")
  if not fields then return nil end
  local out,i={},0
  for value in (fields..":"):gmatch("([^:]*):") do i=i+1; if i~=9 and i~=10 then out[#out+1]=value=="" and "0" or value end end
  while out[#out]=="0" do out[#out]=nil end
  return table.concat(out,":")
end
local function wornID(slot) local id=A.Call(GetInventoryItemID,"player",slot); return A.Number(id) and id or nil end
-- An ItemLocation is the documented input to GetItemGUID on Forever.
local function locate(bag,slot)
  local location
  if ItemLocation then
    if bag then location=A.Call(ItemLocation.CreateFromBagAndSlot,ItemLocation,bag,slot)
    else location=A.Call(ItemLocation.CreateFromEquipmentSlot,ItemLocation,slot) end
  else
    location=bag and {bagID=bag,slotIndex=slot} or {equipmentSlotIndex=slot}
  end
  return location
end
local function copyID(bag,slot)
  local fn=C_Item and C_Item.GetItemGUID; if type(fn)~="function" then return nil end
  local location=locate(bag,slot)
  local guid=location and A.Call(fn,location)
  return A.Text(guid) and guid or nil
end
-- True only when every reading says the slot is empty, and still does a second later. Gear can read as missing while loading.
local function emptySlot(self,slot,now)
  self.placeEmpty=self.placeEmpty or {}
  local empty=true
  for _,fn in ipairs({GetInventoryItemID or false,GetInventoryItemLink or false}) do
    local ok,value=pcall(fn or error,"player",slot)
    if not ok or not A.Public(value) or value~=nil then empty=false end
  end
  if empty and C_Item and type(C_Item.DoesItemExist)=="function" then
    local ok,exists=pcall(C_Item.DoesItemExist,locate(nil,slot)); if not ok or not A.Public(exists) or exists~=false then empty=false end
  end
  if not empty then self.placeEmpty[slot]=nil; return false end
  self.placeEmpty[slot]=self.placeEmpty[slot] or now
  return now>=self.placeEmpty[slot]+1
end
-- Nil is uncertainty. The same item ID is not proof of ownership.
local function ownCopy(mem,slot,worn)
  if not mem or not worn then return nil end
  if mem.item~=worn then return false end
  if not mem.guid then return nil end
  local guid=copyID(nil,slot)
  if guid then return guid==mem.guid end
end
local function bagItem(bag,slot)
  local info,err=A.Call(C_Container and C_Container.GetContainerItemInfo,bag,slot)
  if type(info)~="table" or not A.Number(info.itemID) then return nil,info~=nil or err~=nil end
  return {bag=bag,slot=slot,id=info.itemID,link=A.Text(info.hyperlink) and info.hyperlink or nil,bound=A.Public(info.isBound) and info.isBound==true,
    locked=not (A.Public(info.isLocked) and info.isLocked==false),icon=info.iconFileID}
end
-- Bags are read once and kept until a bag or gear event while watching. The second value is false when a slot was unreadable.
local function carried()
  local kept=B.placeBags
  if kept and B.placeWatching then return kept.items,kept.complete end
  local items,complete={},true
  for _,bag in ipairs(A.CarriedBagIDs()) do
    local slots=A.Call(C_Container and C_Container.GetContainerNumSlots,bag)
    if not A.Number(slots) then complete=false end
    for slot=1,A.Number(slots) and slots or 0 do
      local found,unreadable=bagItem(bag,slot)
      if found then local list=items[found.id]; if list then list[#list+1]=found else items[found.id]={found} end elseif unreadable then complete=false end
    end
  end
  if complete then B.placeBags={items=items,complete=true} end
  return items,complete
end
-- A requested identity never falls back to another copy with the same link.
-- "items" is an optional reading of the bags the caller already has.
local function findInBags(id,guid,items)
  local first
  local list=(items or carried())[id] or {}
  for i,found in ipairs(list) do
    local actual=copyID(found.bag,found.slot)
    -- A displayed offer may still refer to this record. Never rewrite its identity
    -- when the bag slot changes between two reads.
    if not found.guid then
      found.guid=actual -- not offered until a GUID is known
    elseif found.guid~=actual then
      local fresh=bagItem(found.bag,found.slot)
      if not fresh or fresh.id~=id then B.placeBags=nil; return nil end
      fresh.guid=actual; list[i]=fresh; found=fresh
    end
    if guid then
      if actual==guid then return found end
    else
      if found.bound and found.guid then return found end
      if not first or not first.guid then first=found end
    end
  end
  return first
end
local function itemCount(id)
  local count=A.Call(C_Item and C_Item.GetItemCount,id,false,false,false,false)
  return A.Number(count) and count or nil
end
B.PlaceTools={surelyFlying=surelyFlying,wornID=wornID,copyID=copyID,linkKey=linkKey,fullKey=fullKey,findInBags=findInBags,carried=carried,emptySlot=emptySlot}
-- "here", "other" (the paired ring or trinket slot), "bags" with the item to wear, or nil.
function B:PlaceRuleItem(rule)
  if rule.kind=="spell" or rule.kind=="fishing" then return nil end
  if rule.kind=="use" then local count=itemCount(rule.items[1]); return count and count>0 and "bags" or nil,rule.items[1] end
  local here=wornID(rule.slot); if here and has(rule.items,here) then return "here",here end
  local pair=TWO_SLOTS[rule.slot] and wornID(TWO_SLOTS[rule.slot])
  if pair and has(rule.items,pair) then return "other",pair end
  for _,id in ipairs(rule.items) do local found=findInBags(id); if found then return "bags",id,found end end
end
-- Prefer a passive item in a filled slot so the original can be restored.
local function equipLoc(id)
  if not C_Item or type(C_Item.GetItemInfoInstant)~="function" then return nil end
  local ok,_,_,_,loc=pcall(C_Item.GetItemInfoInstant,id)
  return ok and A.Text(loc) and loc or nil
end
-- A two-handed weapon and an off-hand push each other out, and BuffTap only looks after one slot per rule.
local function handConflict(slot,id)
  if slot==16 and equipLoc(id)=="INVTYPE_2HWEAPON" then
    local ok,other=pcall(GetInventoryItemID,"player",17); return not ok or not A.Public(other) or other~=nil
  elseif slot==17 then
    local ok,main=pcall(GetInventoryItemID,"player",16); if not ok or not A.Public(main) then return true end
    if main==nil then return false end
    local loc=equipLoc(main); return loc==nil or loc=="INVTYPE_2HWEAPON"
  end
  return false
end
-- The effect of worn gear, like boots you click for speed.
function B:PlaceGearSpell(id)
  local ok,name=pcall(C_Item and C_Item.GetItemSpell or error,id)
  return ok and A.Text(name) and name or nil
end
function B:PlaceDefaultSlot(slots)
  local occupied
  for i=#slots,1,-1 do
    local slot=slots[i]
    local id=wornID(slot)
    if not id then return slot else
      occupied=occupied or slot
      if not A.Text(A.Call(C_Item and C_Item.GetItemSpell,id)) then return slot end
    end
  end
  return occupied or slots[#slots]
end
-- Two addons moving the same trinket would fight each other.
function B:PlaceRidingAddon()
  if self.placeRidingAddon==nil then
    self.placeRidingAddon=false
    local api=C_AddOns or {}
    local count=A.Call(api.GetNumAddOns)
    for i=1,A.Number(count) and count or 0 do
      local name=A.Call(api.GetAddOnInfo,i)
      if A.Text(name) and name:lower():find("carrot",1,true) and A.Call(api.IsAddOnLoaded,name)==true then self.placeRidingAddon=name; break end
    end
  end
  return self.placeRidingAddon or nil
end


-- ---------- Things to use ----------
-- What BuffTap already knows about a consumable: its catalog family, or one of the ready-made rules.
function B:PlaceUseInfo(id)
  if not self.placeUses then
    local uses={}; self.placeUses=uses
    for _,family in ipairs(self.ConsumableFamilies or {}) do
      for _,item in ipairs(family.items or {}) do
        if not item.equippedSlot then uses[item.id]={name=item.name,family=family,item=item,group=family.name} end
      end
      for _,child in ipairs(family.children or {}) do for _,item in ipairs(child.items or {}) do if uses[item.id] and child.items[1].id==item.id then uses[item.id].family=child end end end
    end
    for _,list in ipairs({self.WeaponChoices or {},self.CoatingChoices or {}}) do
      for _,choice in ipairs(list) do for _,pair in ipairs(type(choice.items)=="table" and choice.items or {}) do
        local item=type(pair)=="table" and pair[1]; if A.Number(item) and not uses[item] then uses[item]={weapon=true,imbue=list==self.WeaponChoices and not choice.coating or nil,choice=choice} end
      end end
    end
    for _,preset in ipairs(self.PlacePresets) do
      if preset.kind=="use" and not uses[preset.items[1]] then uses[preset.items[1]]={name=preset.name,aura=preset.aura,food=preset.food,weapon=preset.weapon,choice=preset.fits,same=preset.same}
      elseif preset.kind=="use" then uses[preset.items[1]].same=preset.same end
    end
  end
  return self.placeUses[id]
end
-- One reading of your own buffs serves a whole pass over the rules.
local function ownAuras(self)
  local kept=self.placeAuraPass
  if not kept then kept={list=self:GetAuras("player",true)}; if self.placePassing then self.placeAuraPass=kept end end
  return kept.list
end
-- True when the effect is missing, false when it is active, nil when that can't be read. Then seconds until it is worth another look.
local DAWN_ENCHANTS={[2684]=23122,[2685]=23123}
function B:PlaceUseMissing(rule,id,now)
  if self:BGSelfMode() then return nil end
  local known=self:PlaceUseInfo(id) or {}
  if rule.slot==16 then
    -- Most poisons, imbue scrolls and Warlock stones have a place on the weapon apart from oils and sharpening stones.
    local before,state=self.nextWakeDelay
    if known.imbue then state=self:WeaponCoatingState(16,true) else state=self:TemporaryCoatingState(16) end
    self.nextWakeDelay=before -- this page keeps its own time
    if not state.known or known.imbue and state.unknownTemporary and not state.hasEnchant then return nil end
    if not state.hasEnchant then return true end
    -- The rule's own effect may be renewed in its last minute, like other buffs. Anything else runs out first.
    for _,entry in ipairs(state.entries or {}) do
      if (known.choice and known.choice.key and entry.key==known.choice.key or DAWN_ENCHANTS[entry.id]==id) and A.Number(entry.remaining) then
        if entry.remaining<=60 then return true end
        return false,entry.remaining-60+.05
      end
    end
    return false,state.remaining
  end
  local auras=ownAuras(self); if not auras then return nil end
  local food=known.food
  if known.family then
    food=known.family.key=="food"
    local missing,_,_,_,wake=self:ConsumableFamilyState(known.family,auras)
    if missing~=true then return missing,wake end
  end
  if food then
    for _,aura in ipairs(auras) do if self.EatingSpellIDs and self.EatingSpellIDs[aura.spellId] then return false,2 end end
  end
  if known.family then return true end
  if food then
    -- Any other food buff is left alone, as on the Consumables page.
    for _,family in ipairs(self.ConsumableFamilies) do if family.key=="food" then local missing,_,_,_,wake=self:ConsumableFamilyState(family,auras); if missing==false then return false,wake end end end
  end
  local _,spell; if not known.aura and C_Item and type(C_Item.GetItemSpell)=="function" then local ok,_,found=pcall(C_Item.GetItemSpell,id); if ok and A.Number(found) then spell=found end end
  spell=known.aura or spell
  -- A weaker or stronger version of the same effect is left alone too.
  local same=known.same and self.PlaceEffects[known.same] or {}
  for _,aura in ipairs(auras) do
    if spell and aura.spellId==spell or has(same,aura.spellId) then
      local left=A.Number(aura.expirationTime) and aura.expirationTime>0 and aura.expirationTime-now
      if not left then return false end
      -- Short effects run out before another is offered.
      local length=A.Number(aura.duration) and aura.duration or 0
      local early=length<120 and 0 or math.min(60,length/2)
      if left>early then return false,left-early end
    end
  end
  return true
end
local ANY_WEAPON={subclasses=0,invTypes=0} -- poisons name no weapon type
-- "due", or why not, then seconds until the next look.
function B:PlaceUseState(rule,v,now)
  local id=rule.items[1]
  if rule.slot==16 then
    local known=self:PlaceUseInfo(id); local choice=known and known.choice
    if choice and choice.class and choice.class~="ALL" and choice.class~=A.Class("player") then return "class" end
    -- Without a weapon, or with a fishing pole, there is nothing to look at until the weapon changes.
    local weapon=self:EquippedBuffWeapon(16)
    if weapon==nil then return "unknown",5 elseif not weapon then return "unusable" end
  end
  local missing,again=self:PlaceUseMissing(rule,id,now)
  if missing==nil then return "unknown",5 end
  if missing==false then v.used=nil; v.done=nil; v.cast=nil; v.blind=nil; v.blindUntil=nil; return "active",again end
  if rule.slot==16 then
    local known=self:PlaceUseInfo(id)
    if known and known.choice then
      local choice=known.choice
      local fits=self:CoatingWeaponMatches(16,(choice.subclasses or choice.invTypes) and choice or ANY_WEAPON)
      if fits==nil then return "unknown",5 elseif not fits then return "unusable" end
    end
  end
  local count=rule.gear and 1 or itemCount(id); if not count then return "unknown",5 end
  local start,duration
  local ok,a,b=pcall(C_Item and C_Item.GetItemCooldown or error,id)
  if ok and A.Number(a) and A.Number(b) then start,duration=a,b end
  local cooling=start and duration>1.5 and start+duration-now or 0
  if v.used then
    if not v.cast and now<v.used.at+2 then return "using",v.used.at+2-now end
    if not v.cast and now<v.used.at+15 and self:PlaceCasting() then return "using",1 end
    -- Used, but it leaves no buff BuffTap can see. Once per visit is enough.
    -- A cooldown alone proves nothing: many items share one.
    if count<v.used.count then v.done=true end
    -- Nothing shows whether the click worked. The first time it is simply offered again, then with longer pauses.
    if v.done or v.cast or cooling>0 then v.blind=nil; v.blindUntil=nil
    else v.blind=(v.blind or 0)+1; v.blindUntil=v.blind>1 and now+math.min(60,10*2^(v.blind-2)) or nil end
    v.used=nil
  end
  -- Worn gear isn't used up, so its cooldown decides when it is offered again.
  if (v.done or v.cast) and not rule.gear then return "done" end
  if count<1 then return "missing" end
  if v.blindUntil and now<v.blindUntil then return "soon",v.blindUntil-now+.05 end
  if not start then return "unknown",5 end
  if cooling>0 then return "cooldown",cooling+.1 end
  local info,level={pcall(C_Item.GetItemInfo,id)},A.Call(UnitLevel,"player")
  if info[1] and A.Number(info[6]) and A.Number(level) and level<info[6] then return "unusable" end
  local usable=self:ItemUsable(id)
  if usable==nil then return "unknown",5 elseif not usable then return "unusable",5 end
  return "due"
end

-- ---------- Class buffs to cast on yourself ----------
-- "due", or why not, seconds until the next look, then the known rank to cast.
function B:PlaceSpellState(rule,v,now)
  local def,entry=self:PlaceSpell(rule.spell)
  if not def then return "unknown" end
  if def.class~=A.Class("player") then return "class" end
  if entry.buff and self:Enabled(def) then return "mybuffs" end
  local action=self:Resolve(def,"player")
  if not action then
    for _,id in ipairs(def.ranks) do if A.Known(id) then return "unknown",5 end end
    return "unlearned"
  end
  if self:BGSelfMode() then return "unknown",5 end
  local auras=ownAuras(self); if not auras then return "unknown",5 end
  local ids,names=self:BuffCoverage(def,action)
  local same=entry.same and self.PlaceEffects[entry.same] or {}
  local left -- longest time left among matching buffs; false once one never ends
  local early=0
  for _,aura in ipairs(auras) do
    if ids[aura.spellId] or has(same,aura.spellId) or A.Text(aura.name) and names[aura.name:lower()] then
      if not A.Number(aura.expirationTime) or aura.expirationTime<=0 then return "active" end
      local rest=aura.expirationTime-now
      if not left or rest>left then
        left=rest
        -- Short buffs are renewed once they end, longer ones up to a minute before.
        local length=A.Number(aura.duration) and aura.duration or 0
        early=length<120 and 0 or math.min(60,length/2)
      end
    end
  end
  if left and left>early then v.used=nil; return "active",left-early+.05 end
  if auras.incomplete then return "unknown",5 end
  if v.used then
    if now<v.used.at+2 then return "using",v.used.at+2-now end
    v.used=nil
  end
  -- A mounted cast would dismount you, so this waits.
  local mounted=flag(IsMounted)
  if mounted==nil then return "unknown",5 elseif mounted then return "mounted" end
  local cd=A.Call(C_Spell and C_Spell.GetSpellCooldown,action.id)
  if type(cd)~="table" or not A.Public(cd.isEnabled) or cd.isEnabled~=true then return "unknown",5 end
  if not (A.Public(cd.isActive) and cd.isActive==false) then
    if not A.Number(cd.startTime) or not A.Number(cd.duration) then return "unknown",5 end
    -- The global cooldown is too short to matter.
    local cooling=cd.duration>1.5 and cd.startTime+cd.duration-now or 0
    if cooling>0 then return left and left>0 and "active" or "cooldown",cooling+.1 end
  end
  local usable=A.SpellUsable(action.id)
  if usable==nil then return "unknown",5 elseif not usable then return "unusable",5 end
  return "due",left and left>0 and left+.1 or nil,action
end

-- ---------- Adding and editing ----------
local PHYSICAL={WARRIOR=true,ROGUE=true,HUNTER=true}
-- Which heading a tracked consumable belongs under.
local UTILITY={scrolls="Scrolls",juju="Juju",zanza="Zanza",blasted="Blasted Lands",alcohol="Alcohol",familiars="Familiar scrolls"}
local function consumableGroup(family,item)
  if family.key=="food" then return "Food" elseif family.key=="flask" then return "Flasks" elseif family.key=="utility" then return UTILITY[item.pickerGroup] or "Other" end
  if family.key~="ferocity" and not (family.parent and family.parent.key=="ferocity") then return "Other" end
  local is={}; for _,key in ipairs(item.displayCategories or {}) do is[key]=true end
  if is.strength or is.agility or is["attack-power"] then return "Elixirs: attack" end
  local note=tostring(item.note or ""):lower()
  if is["spell-power"] or is.healing or is.intellect or is.spirit or note:find("mana",1,true) or note:find("holy damage",1,true) then return "Elixirs: spells and healing" end
  return "Elixirs: health and defense"
end
local function dawnExalted()
  local reputation=A.Call(C_Reputation and C_Reputation.GetFactionDataByID,529)
  return type(reputation)=="table" and A.Number(reputation.reaction) and reputation.reaction>=8
end

local function targetCreatureType()
  if A.Call(UnitCanAttack,"player","target")~=true or A.Call(UnitIsPlayer,"target")~=false
     or A.Call(UnitIsDeadOrGhost,"target")~=false or type(UnitCreatureType)~="function" then return end
  local ok,name,id=pcall(UnitCreatureType,"target")
  if ok and A.Number(id) then return id,A.Text(name) and name or nil end
end

function B:PlacePresetChoices(usefulOnly)
  local out,used={},{}
  local class,spells=A.Class("player"),{}
  local ctx=usefulOnly and self:PlaceContext()
  if usefulOnly and not ctx then return out end
  local enemy,enemyName
  if usefulOnly then enemy,enemyName=targetCreatureType() end
  local playerLevel=usefulOnly and A.Call(UnitLevel,"player")
  local exalted=dawnExalted()
  for _,rule in ipairs(self.db.placeRules) do if rule.spell then spells[rule.spell]=true end; for _,id in ipairs(rule.items) do used[id]=true end end
  if not usefulOnly then
    for i,entry in ipairs(self.PlaceSpells) do
      local def=self:PlaceSpell(entry.key)
      if def.class==class and not spells[entry.key] then
        local best=self:Resolve(def,"player")
        out[#out+1]={key="spell:"..entry.key,preset={kind="spell",spell=entry.key,places=entry.places,state=entry.state},order=i,class=true,items={},carried=false,
          section="Class buffs",source=best and "Class buff" or "Not learned yet",name=self:PlaceSpellName(entry.key)..(best and "" or " \194\183 "..L("Not learned yet")),icon=best and best.icon or def.icon,tipSpell=best and best.id or def.ranks[#def.ranks]}
      end
    end
    local fishing; for _,rule in ipairs(self.db.placeRules) do if rule.kind=="fishing" then fishing=true end end
    if not fishing then
      out[#out+1]={key="fishing",preset={kind="fishing",places={"all"},state="any"},order=0,items={},carried=false,
        section="Riding, swimming and travel",source="Riding, swimming and travel",name=L("Weapons after fishing"),icon=136245}
    end
  end
  local function add(entry,items,name,slots,level)
    local owned,carriedID,worn=false,nil,false
    for _,id in ipairs(items) do
      if used[id] then return end
      local equipped=false
      for _,slot in ipairs(slots or {}) do if wornID(slot)==id then equipped=true end end
      local count=itemCount(id)
      if equipped or count and count>0 then
        owned=true
        if not carriedID then carriedID=id; worn=equipped end
      end
    end
    if usefulOnly and not owned then return end
    if usefulOnly and A.Number(playerLevel) then
      local ok,_,_,_,_,required=pcall(C_Item and C_Item.GetItemInfo or error,carriedID)
      if ok and A.Number(required) and required>playerLevel then return end
    end
    entry.items=items; entry.tipItem=carriedID or items[1]; entry.carried=owned
    entry.section=owned and "You have this" or entry.group or "Other"
    entry.source=entry.section; entry.icon=self:IconFor(entry.tipItem,nil,entry.icon)
    entry.inventory=owned and (worn and "Equipped" or "In your bags") or nil
    entry.name=#items>1 and L(name) or self:PlaceItemName(items[1],name)
    entry.searchTerms=name..(entry.hint and " "..entry.hint.." "..L(entry.hint) or "")
    if level then entry.name=entry.name.." ("..level..")" end
    out[#out+1]=entry; if #items==1 then used[items[1]]=true end
  end
  for i,preset in ipairs(self.PlacePresets) do
    local items=preset.items
    local dawn=preset.key=="argent"
    if dawn and PHYSICAL[class] then items={13209,19812,12846} end
    if not preset.class or preset.class[class] then
      local hint=dawn and (exalted and "Exalted with Argent Dawn. Upgraded trinkets still have combat bonuses." or "Collect Scourgestones") or preset.hint
      local where
      if usefulOnly and not (dawn and exalted) then
        for _,key in ipairs(preset.places) do if self:PlaceMatches(key,ctx)==true then where=key; break end end
        if where and stateMatches(preset,ctx)~=true then where=nil end
      end
      local target=usefulOnly and enemy and has(preset.enemies or {},enemy)
      if not usefulOnly or where or target then
        local reason=target and enemyName and L("Target: %s",enemyName) or target and L("Matches your current target")
        if not reason and where and where~="all" then reason=self:PlaceName(where) end
        add({key=preset.key,preset=preset,order=i,icon=preset.icon,group=preset.group,hint=hint,reason=reason},items,preset.name,preset.slots,preset.level)
      end
    end
  end
  for i,set in ipairs(self.PlaceCatalogSets) do
    local worn,owned=0,0
    for _,id in ipairs(set.items) do
      local on=false
      for _,slot in ipairs(self:PlaceItemSlots(id) or {}) do if wornID(slot)==id then on=true; break end end
      local count=itemCount(id)
      if on then worn=worn+1 end
      if on or count and count>0 then owned=owned+1 end
    end
    if not usefulOnly or worn>=set.minimum and stateMatches(set,ctx)==true then
      out[#out+1]={key="set:"..i,name=L(set.name),items=set.items,tipItem=set.items[1],icon=self:IconFor(set.items[1]),
        order=i,section=set.group,source=set.group,carried=owned>0,catalogOnly=true,hint=set.hint,
        setProgress=L("%d worn, %d owned. The bonus needs %d pieces worn.",worn,owned,set.minimum)}
    end
  end
  if not usefulOnly then
    -- Everything else BuffTap can track, ready to be given a place.
    for _,family in ipairs(self.ConsumableFamilies or {}) do
      for _,item in ipairs(family.items or {}) do
        if not item.equippedSlot and self:ConsumableItemClassEligible(item) then
          add({key="item:"..item.id,preset={kind="use",places={},state="any"},order=1000,group=consumableGroup(family,item)},{item.id},item.name)
        end
      end
    end
    for _,list in ipairs({self.CoatingChoices or {},self.WeaponChoices or {}}) do
      for _,choice in ipairs(list) do
        if choice.class=="ALL" or choice.class==class then
          for rank,pair in ipairs(type(choice.items)=="table" and choice.items or {}) do
            add({key="item:"..pair[1],preset={kind="use",places={},state="any"},order=1000+rank,group="Weapon buffs"},{pair[1]},choice.name)
          end
        end
      end
    end
  end
  local place={}; for i,name in ipairs(self.PlaceGroups) do place[name]=i end
  -- Your class's few buffs come first, then what you carry.
  table.sort(out,function(a,b)
    if a.class~=b.class then return a.class==true end
    if a.carried~=b.carried then return a.carried end
    if place[a.section]~=place[b.section] then return (place[a.section] or 99)<(place[b.section] or 99) end
    if a.order~=b.order then return a.order<b.order end
    if a.name~=b.name then return a.name<b.name end
    return (a.items[1] or 0)<(b.items[1] or 0)
  end)
  return out
end
local function newRule(self,preset,items,slots)
  if #self.db.placeRules>=MAX_RULES then return nil,L("You have reached the limit of %d rules.",MAX_RULES) end
  local use=preset.kind=="use"
  local known=use and self:PlaceUseInfo(items[1])
  local rule=cleanRule({kind=preset.kind,spell=preset.spell,items=items,places=preset.places,state=preset.state,how=preset.how or "icon",use=preset.use,after="remind",slot=use and known and known.weapon and 16 or not preset.kind and self:PlaceDefaultSlot(slots) or nil})
  if not rule then return nil end
  rule.id=self:NextPlaceRuleID()
  self.db.placeRules[#self.db.placeRules+1]=rule
  self:PlaceRulesChanged(rule.id)
  return rule
end
function B:AddPlacePreset(key,first,usefulOnly)
  if A.Combat() then return nil end
  for _,choice in ipairs(self:PlacePresetChoices(usefulOnly)) do
    if choice.key==key and choice.preset then
      local items={first}; for _,id in ipairs(choice.items) do if id~=first then items[#items+1]=id end end
      return newRule(self,choice.preset,items,choice.preset.slots)
    end
  end
end
function B:AddPlaceItem(id)
  if A.Combat() or not A.Number(id) then return nil end
  for _,rule in ipairs(self.db.placeRules) do if has(rule.items,id) then return rule,L("That item already has a rule.") end end
  for _,choice in ipairs(self:PlacePresetChoices()) do if choice.preset and has(choice.items,id) then return self:AddPlacePreset(choice.key,id) end end
  local slots,here=self:PlaceItemSlots(id),{self:PlaceHereKey()}
  if slots then
    local rule,full=newRule(self,{places=here},{id},slots)
    -- Trinkets and boots with an effect are usually worn for it.
    if rule and self:PlaceGearSpell(id) then rule.use=true end
    return rule,full
  end
  local ok,_,_,_,loc,_,class=pcall(C_Item.GetItemInfoInstant,id)
  local spellOK,spell=pcall(C_Item.GetItemSpell or error,id)
  local wearable=not ok or A.Text(loc) and loc~="INVTYPE_NON_EQUIP" and loc~="INVTYPE_NON_EQUIP_IGNORE"
  if not wearable and (self:PlaceUseInfo(id) or class==0 or spellOK and A.Text(spell)) then return newRule(self,{kind="use",places=here},{id}) end
  if not wearable and type(C_Item.IsItemDataCachedByID)=="function" and A.Call(C_Item.IsItemDataCachedByID,id)==false then
    A.Call(C_Item.RequestLoadItemDataByID,id); return nil,L("That item is still loading. Try again in a moment.")
  end
  return nil,L("That item can't have a rule. Choose something you can wear or use.")
end
function B:RemovePlaceRule(id)
  local _,index=self:PlaceRule(id); if not index or A.Combat() then return end
  for _,mem in pairs(store()) do if mem.rule==id then mem.after=self.db.placeRules[index].after or mem.after end end
  table.remove(self.db.placeRules,index); self:PlaceRulesChanged(id,true)
end
-- Rules of your other characters, which can be copied where they fit this class.
function B:PlaceRuleSources()
  local out,best={},{}
  local keys=self.profileDB and self.profileDB.sv and self.profileDB.sv.profileKeys; keys=type(keys)=="table" and keys or {}
  local setups=self.profileDB and self.profileDB.global.characterSetups; local me=self.profileDB and self.profileDB.keys.char
  local current=self.profileDB and self.profileDB:GetCurrentProfile()
  for profile,list in pairs(type(setups)=="table" and setups or {}) do
    for char,entry in pairs(type(list)=="table" and list or {}) do
      -- A character can have a setup under several profiles. Only the one it uses now counts, even without rules in it.
      if type(char)=="string" and char~=me and type(entry)=="table" and type(entry.settings)=="table" and (keys[char]==nil or keys[char]==profile) then
        local rules=entry.settings.placeRules; local rank=profile==current and 1 or 0; local had=best[char]
        if not had or rank>had.rank or rank==had.rank and tostring(profile)<had.profile then
          best[char]={char=char,name=char:match("^(.-) %- ") or char,class=entry.class,rules=type(rules)=="table" and rules or {},rank=rank,profile=tostring(profile)}
        end
      end
    end
  end
  for _,entry in pairs(best) do if entry.rules[1] then out[#out+1]=entry end end
  table.sort(out,function(a,b) return a.char<b.char end)
  return out
end
local function signature(rule)
  local function list(t) local copy={}; for i,v in ipairs(t or {}) do copy[i]=tostring(v) end; table.sort(copy); return table.concat(copy,",") end
  return table.concat({rule.kind or "gear",tostring(rule.spell),list(rule.items),list(rule.places),list(rule.except),rule.state,rule.group,tostring(rule.slot)},"|")
end
local function fitsClass(self,rule)
  local class=A.Class("player")
  if rule.kind=="spell" then local def=self:PlaceSpell(rule.spell); return def~=nil and def.class==class end
  if rule.kind~="use" then return true end
  local known=self:PlaceUseInfo(rule.items[1]) or {}
  if known.choice and known.choice.class and known.choice.class~="ALL" and known.choice.class~=class then return false end
  return not known.item or self:ConsumableItemClassEligible(known.item)~=false
end
function B:CopyPlaceRulesFrom(char)
  if A.Combat() then return 0 end
  local have,fishing,copied={},false,0
  for _,rule in ipairs(self.db.placeRules) do have[signature(rule)]=true; fishing=fishing or rule.kind=="fishing" end
  for _,source in ipairs(self:PlaceRuleSources()) do
    if source.char==char then
      for _,saved in ipairs(source.rules) do
        local rule=#self.db.placeRules<MAX_RULES and cleanRule(saved)
        if rule and not have[signature(rule)] and fitsClass(self,rule) and not (fishing and rule.kind=="fishing") then
          have[signature(rule)]=true; fishing=fishing or rule.kind=="fishing"
          rule.id=self:NextPlaceRuleID(); self.db.placeRules[#self.db.placeRules+1]=rule; copied=copied+1
          self.placeVisits=self.placeVisits or {}; self.placeVisits[rule.id]={quick=true}
        end
      end
    end
  end
  if copied>0 then self:SyncPlaces() end
  return copied
end
-- The same item under other conditions: "riding" and "on foot in Winterspring" are two rules.
function B:CopyPlaceRule(id)
  local rule,index=self:PlaceRule(id); if not index or A.Combat() then return nil end
  if #self.db.placeRules>=MAX_RULES then return nil,L("You have reached the limit of %d rules.",MAX_RULES) end
  local copy=cleanRule(rule); if not copy then return nil end
  copy.id=self:NextPlaceRuleID()
  table.insert(self.db.placeRules,index+1,copy); self:PlaceRulesChanged(copy.id)
  return copy
end
function B:MovePlaceRule(id)
  local rule,index=self:PlaceRule(id); if not index or index<2 or A.Combat() then return end
  table.remove(self.db.placeRules,index); table.insert(self.db.placeRules,index-1,rule); self:PlaceRulesChanged(id)
end
function B:TogglePlaceExcept(rule,key)
  if key=="all" then return end
  local list=rule.except or {}; local found
  for i=#list,1,-1 do if list[i]==key then table.remove(list,i); found=true end end
  if not found then
    if #list>=MAX_PLACES then B.Print(L("Except: %s",MAX_PLACES.."/"..MAX_PLACES)); return end
    list[#list+1]=key
    -- An exception on its own means everywhere else.
    if not rule.places[1] then rule.places={"all"} end
  end
  rule.except=list[1] and list or nil
  self:PlaceRulesChanged(rule.id)
end
function B:TogglePlace(rule,key)
  if key=="all" then rule.places=has(rule.places,"all") and {} or {"all"}
  else
    local found
    for i=#rule.places,1,-1 do if rule.places[i]==key then table.remove(rule.places,i); found=true elseif rule.places[i]=="all" then table.remove(rule.places,i) end end
    if not found then
      if #rule.places>=MAX_PLACES then B.Print(L("Places: %s",MAX_PLACES.."/"..MAX_PLACES)); return end
      rule.places[#rule.places+1]=key
    end
  end
  self:PlaceRulesChanged(rule.id)
end
-- An edited rule starts again without the wait used when crossing a border. A slot you changed yourself
-- stays yours until you leave, unless fresh is set (the rule was switched on again).
function B:PlaceRulesChanged(id,fresh)
  self.placeVisits=self.placeVisits or {}
  if id then
    local old=self.placeVisits[id]; local manual=not fresh and old and old.manual or nil
    self.placeVisits[id]={quick=true,manual=manual,keep=manual}
    self:PlaceFishingEdited(id)
  end
  self:SyncPlaces()
end

-- ---------- Watching ----------
local EVENTS={"PLAYER_ENTERING_WORLD","PLAYER_UPDATE_RESTING","ZONE_CHANGED","ZONE_CHANGED_INDOORS","ZONE_CHANGED_NEW_AREA","PLAYER_MOUNT_DISPLAY_CHANGED","PLAYER_EQUIPMENT_CHANGED",
  "WEAPON_ENCHANT_CHANGED","WEAPON_SLOT_CHANGED","BAG_UPDATE_DELAYED","GROUP_ROSTER_UPDATE","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED","PLAYER_DEAD","PLAYER_ALIVE","PLAYER_UNGHOST","UPDATE_STEALTH","PLAYER_CONTROL_GAINED","SPELLS_CHANGED"}
-- A cast or channel pauses what a rule can offer. The end of a channel has no other event.
local CAST_EVENTS={"UNIT_SPELLCAST_START","UNIT_SPELLCAST_STOP","UNIT_SPELLCAST_CHANNEL_START","UNIT_SPELLCAST_CHANNEL_STOP"}
local BAG_EVENTS={PLAYER_ENTERING_WORLD=true,BAG_UPDATE_DELAYED=true,PLAYER_EQUIPMENT_CHANGED=true,PLAYER_REGEN_ENABLED=true}
function B:PlacesActive()
  if not self:ModuleOn("situational") then return false end
  local db=self.db
  if not db or not db.enabled or db.placeEnabled~=true then return false end
  if next(store()) then return true end
  for _,rule in ipairs(db.placeRules) do if rule.enabled then return true end end
  return false
end
function B:SyncPlaces()
  self:PlaceFishingRules()
  self.placeBags=nil; self.placeArmFailed=nil; self.placeMountFailed=nil
  -- Nothing stays clickable on old settings. The next check fills the window again.
  if self.placeQueueDue then setQueue(self,nil) end
  if self.placeDue then self.placeDue=nil; self:UpdatePlaceOffers() end
  if not self:PlacesActive() then
    if self.CancelPlaceEquip then self:CancelPlaceEquip() end
    if self.placeWatching then
      for _,event in ipairs(EVENTS) do pcall(self.placeEvents.UnregisterEvent,self.placeEvents,event) end
      if self.placeAuraEvent then self.placeAuraEvent=nil; pcall(self.placeEvents.UnregisterEvent,self.placeEvents,"UNIT_AURA") end
      if self.placeDayEvent then self.placeDayEvent=nil; pcall(self.placeEvents.UnregisterEvent,self.placeEvents,"DIEL_CYCLE_CHANGED") end
    end
    for _,event in ipairs(self.placeEvents and CAST_EVENTS or {}) do pcall(self.placeEvents.UnregisterEvent,self.placeEvents,event) end
    self.placeZone=nil; self.placeZoneAt=nil; self.placeQueueBusy=nil
    self.placeFishing=nil; self.placeHandsSeen=nil; self.placeHandsGo=nil
    self.placeWatching=false; self.placeVisits=nil; self.placePending=nil; self.placeReadyAt=nil; self.placeDue=nil; self.placeStatus=nil; self.placeEmpty=nil; self.placeUsing=nil; self.placeHeld=nil; self.placeNews=nil; self.placeAlerted=nil; setQueue(self,nil); self:SetPlaceOwned({})
    self:CancelTimer("places"); if self.UpdatePlaceOffers then self:UpdatePlaceOffers() end
    return
  end
  if not self.placeWatching then
    if not self.placeEvents then
      self.placeEvents=CreateFrame("Frame")
      self.placeEvents:SetScript("OnEvent",function(_,event,unit,cast,spell)
        if event:find("^UNIT_") and unit~=nil and unit~="player" then return end
        if BAG_EVENTS[event] then B.placeBags=nil end
        if event=="PLAYER_ENTERING_WORLD" then B.placeReadyAt=GetTime()+3 end
        if event=="PLAYER_REGEN_DISABLED" then B:CancelTimer("places"); B.placeDue=nil; B.placeQueueDue=nil; B.placeQueueKey=nil; B:PlaceFishingFight(); B:UpdatePlaceOffers(true); return end
        if A.Combat() then return end
        if event:find("^UNIT_SPELLCAST_CHANNEL") then B:PlaceFished(event=="UNIT_SPELLCAST_CHANNEL_START",spell,cast) end
        if event:find("^UNIT_SPELLCAST") then
          if next(B.placeOwned or {}) or B.placeDue or B.placeQueueDue then B:RequestRefresh("situational cast",.05) end
          return
        end
        -- The new zone's name can arrive after its event, so look twice more.
        if event:find("^ZONE") then B.placeRecheckAt=GetTime()+3; B.placeRecheckLast=GetTime()+8 end
        B:QueuePlaces(event=="PLAYER_ENTERING_WORLD" and 3 or event=="UNIT_AURA" and .5 or .2)
      end)
    end
    for _,event in ipairs(EVENTS) do pcall(self.placeEvents.RegisterEvent,self.placeEvents,event) end
    for _,event in ipairs(CAST_EVENTS) do
      -- Without the player-only version, listen to everyone and ignore the others.
      local ok,answer=pcall(self.placeEvents.RegisterUnitEvent,self.placeEvents,event,"player")
      if not ok or answer==false then pcall(self.placeEvents.RegisterEvent,self.placeEvents,event) end
    end
    self.placeWatching=true; self.placeReadyAt=GetTime()+3
  end
  local uses=false
  for _,rule in ipairs(self.db.placeRules) do if rule.enabled and (rule.kind=="use" or rule.kind=="spell") then uses=true end end
  if uses~=(self.placeAuraEvent==true) then
    self.placeAuraEvent=uses or nil
    if uses then pcall(self.placeEvents.RegisterUnitEvent,self.placeEvents,"UNIT_AURA","player") else pcall(self.placeEvents.UnregisterEvent,self.placeEvents,"UNIT_AURA") end
  end
  local day=false
  for _,rule in ipairs(self.db.placeRules) do
    if rule.enabled and (rule.state=="day" or rule.state=="night") then day=true; break end
  end
  if day~=(self.placeDayEvent==true) then
    self.placeDayEvent=day or nil
    if day then pcall(self.placeEvents.RegisterEvent,self.placeEvents,"DIEL_CYCLE_CHANGED")
    else pcall(self.placeEvents.UnregisterEvent,self.placeEvents,"DIEL_CYCLE_CHANGED") end
  end
  self:QueuePlaces(.1)
end
function B:QueuePlaces(delay)
  if not self.placeWatching or A.Combat() then return end
  -- A burst of events must not keep pushing the check back.
  local due=GetTime()+delay
  if self.timers and self.timers.places and self.placeCheckAt and self.placeCheckAt<=due then return end
  self.placeCheckAt=due
  self:StartTimer("places",delay,function() B.placeCheckAt=nil; B:EvaluatePlaces() end)
end
-- While a Situational rule offers a flask, food or weapon oil, the Consumables and Weapons pages leave it to that rule.
-- Elixirs and other effects of one line replace each other, so a rule for one of them speaks for the whole line.
function B:PlaceEffectKey(family)
  local item=family and family.items and family.items[1]
  if family and family.line and family.parent and item then return family.parent.key..":line:"..family.line end
  return family and family.key
end
-- Some items replace each other across lines, like a Scroll of Agility and an agility elixir.
function B:PlaceClash(a,b)
  if a==b then return false end
  local one,two=self:PlaceUseInfo(a),self:PlaceUseInfo(b)
  local function over(x,y)
    local blocked=x and x.family and x.family.blockedAuraIDs
    for _,aura in ipairs(blocked and y and y.item and y.item.auraIDs or {}) do if blocked[aura] then return true end end
    return false
  end
  return over(one,two) or over(two,one)
end
-- Whether a Situational rule speaks for this everyday consumable right now.
function B:PlaceHolds(family)
  if not self:ModuleOn("situational") then return false end
  if self:PlaceOwns(self:PlaceEffectKey(family)) then return true end
  local item=family and family.items and family.items[1]
  for id,effect in pairs(item and self.placeSpoken or {}) do if self:PlaceClash(item.id,id) and self:PlaceOwns(effect) then return true end end
  return false
end
-- True means the effect is up or was just used. "window" and "queue" are offers, and an offer only counts while
-- it can really be clicked. Both are looked at again on every click, so two reminders never use the same effect.
function B:PlaceOwns(effect)
  if not self:ModuleOn("situational") then return false end
  local owned=self.placeOwned and self.placeOwned[effect]
  if not owned then return false elseif owned==true then return true end
  if self:PlaceCasting() or self:ActionPauseReason({source="place"}) or A.Call(UnitIsDeadOrGhost,"player")~=false then return false end
  if owned=="window" then return self:PlaceWindowOffers(effect) end
  for _,action in ipairs(self.placeQueueDue or {}) do
    if action.effect==effect and self:PlaceCanQueue(self:PlaceActionKey(action)) then return true end
  end
  return false
end
-- Just after a click the row is gone, but the effect is still on its way, so the main reminder waits for that too.
function B:HoldPlaceEffects()
  local owned={}
  for key in pairs(self.placeUsing or {}) do owned[key]=true end
  if self:PlaceWindowWanted() and not self.placeWindowSample then
    for _,action in ipairs(self.placeDue or {}) do
      if action.kind=="use" and action.effect and action.rule.how~="remind" and not owned[action.effect] then owned[action.effect]="window" end
    end
  end
  for key in pairs(self.placeHeld or {}) do owned[key]=true end
  for _,action in ipairs(self.placeQueueDue or {}) do if action.effect then owned[action.effect]=owned[action.effect] or "queue" end end
  self:SetPlaceOwned(owned)
end
function B:SetPlaceOwned(owned)
  local old=self.placeOwned or {}; local changed=false
  for key in pairs(old) do if not owned[key] then changed=true end end
  for key,how in pairs(owned) do if old[key]~=how then changed=true end end
  self.placeOwned=owned
  if changed then self:RequestRefresh("situational",0) end
end
-- True while you cast or channel, and when that can't be read.
function B:PlaceCasting()
  for _,fn in ipairs({UnitCastingInfo or false,UnitChannelInfo or false}) do
    if fn then local ok,name=pcall(fn,"player"); if not ok or not A.Public(name) or name~=nil then return true end end
  end
  return false
end
-- Why gear can't be changed right now, or nil. An answer that can't be read counts as a reason.
function B:PlaceSwapBlocked(slot)
  if A.Combat() then return "combat" end
  if A.Call(UnitIsDeadOrGhost,"player")~=false then return "dead" end
  if flying()~=false then return "flying" end
  if self:PlaceCasting() then return "casting" end
  if type(GetCursorInfo)=="function" then local ok,kind=pcall(GetCursorInfo); if not ok or not A.Public(kind) or kind~=nil then return "cursor" end end
  if slot and flag(IsInventoryItemLocked,slot)~=false then return "locked" end
end

local function visitFor(self,rule,ctx,now)
  local v=self.placeVisits[rule.id]
  if not v then v={}; self.placeVisits[rule.id]=v end
  local placeOK=anyPlace(self,rule.places,ctx)
  if placeOK~=false then
    local out=anyPlace(self,rule.except,ctx)
    if out then placeOK=false elseif out==nil then placeOK=nil end
  end
  local stateOK=stateMatches(rule,ctx)
  if placeOK==nil then
    if stateOK~=false then v.unsure=true; return v end
    placeOK=false
  end
  v.here=placeOK
  if placeOK then v.placeAt=v.placeAt or now else v.placeAt=nil end
  -- An unreadable state keeps the visit, so nothing is put back, but nothing new starts either.
  v.unsure=placeOK and stateOK==nil or nil
  if v.unsure then return v end
  if placeOK and stateOK then
    if not v.on then
      -- Back within the wait: carry on where it left off.
      local back=v.offAt and now<v.offAt+(v.grace or 0)
      if not back then
        if not v.keep then v.manual=nil end
        v.hidden=nil; v.worn=nil; v.alertAt=nil; v.tries=nil; v.used=nil; v.done=nil; v.cast=nil
      end
      local wait=has(rule.places,"all") and not rule.except and 0 or rule.how=="auto" and PLACE_DELAY or SHOW_DELAY
      -- A new or edited rule starts at once, but Automatic still waits out the time since you entered the zone.
      if v.quick then
        local since=self.placeZoneAt or 0
        for _,key in ipairs(rule.places) do if key:match("^at:") or key:match("^spot:") or key:match("^name:") then since=math.max(since,self.placeSubAt or 0) end end
        v.ready=rule.how=="auto" and wait>0 and math.max(now,since+wait) or now
      else v.ready=back and v.ready and v.ready<=v.offAt and now or math.max(v.placeAt+wait,now+STATE_DELAY) end
      v.on=true; v.offAt=nil; v.quick=nil; v.keep=nil
    end
  elseif v.on then
    v.on=nil; v.offAt=now; v.grace=placeOK and STATE_DELAY or PLACE_DELAY
  else v.quick=nil end
  return v
end
-- The rule that put this item on still applies, or stopped only a moment ago.
local function holding(self,mem,now)
  local v=mem.rule and self.placeVisits[mem.rule]
  return v and (v.unsure or v.on or v.offAt and now<v.offAt+(v.grace or 0)) and true or false
end
-- What to do about an item whose rule is over.
local function backAction(self,memory,slot,mem)
  local rule=mem.rule and self:PlaceRule(mem.rule)
  if rule and (rule.slot~=slot or not has(rule.items,mem.item)) then rule=nil end
  local after=rule and rule.after or mem.after
  if after=="leave" then memory[slot]=nil; return end
  if not mem.usualGUID then return end
  local _,id=linkKey(mem.usual)
  local usual=findInBags(id,mem.usualGUID)
  if not usual then
    local _,complete=carried()
    if TWO_SLOTS[slot] and copyID(nil,TWO_SLOTS[slot])==mem.usualGUID then memory[slot]=nil
    elseif complete and not mem.told then mem.told=true; B.Print(L("Your usual item, %s, is not in your bags, so nothing was put back.",mem.usual)) end
    return
  end
  if handConflict(slot,id) then
    if not mem.handBlocked then B.Print(L("Blocked by your other hand")) end
    mem.handBlocked=true
    return
  end
  mem.handBlocked=nil
  mem.told=nil
  local auto=after~="remind" and (mem.tries or 0)<3
  if auto or not mem.hidden then return {kind="back",queue=rule and rule.how=="queue" or not rule and mem.queue or nil,rule=rule,slot=slot,item=id,found=usual,auto=auto,note=after~="remind" and not auto and "failed" or nil} end
end

-- An answer the game can't give is asked for every 3 seconds at first, then up to every 30. Moving asks at once.
local function unsureWait(v,now) return math.max(3,math.min(30,(now-v.unsureAt)/2)) end
-- Decides what is due. Returns the list and how soon to look again.
function B:PlaceActions(ctx,now)
  self.placeAuraPass=nil; self.placePassing=true
  local ok,due,wake=pcall(self.PlaceActionList,self,ctx,now)
  self.placeAuraPass=nil; self.placePassing=nil
  if not ok then error(due,0) end
  return due,wake
end
-- With the Situational window switched off nobody can click a rule meant for it, so it doesn't stand in the way of one
-- that works without the window. A window that is only scrolled or hidden for now still counts.
function B:PlaceNeedsWindow(rule) return self.db.placeWindow~=true and rule.how~="queue" and rule.how~="auto" end
function B:PlaceActionList(ctx,now)
  local memory,due,wake=store(),{},nil
  local function look(at) local d=math.max(.05,at-now); if not wake or d<wake then wake=d end end
  local slots,seen,taken={},{},{}
  local function slotOf(slot) if slot and not seen[slot] then seen[slot]=true; slots[#slots+1]=slot end end
  self.placeStatus={}; self.placeQueueBusy=nil
  for _,rule in ipairs(self.db.placeRules) do
    if rule.enabled then
      if not rule.kind then slotOf(rule.slot) end
      local v=visitFor(self,rule,ctx,now)
      if not rule.places[1] then self.placeStatus[rule.id]="noplace" end
      if v.unsure then v.unsureAt=v.unsureAt or now; self.placeStatus[rule.id]="unknown"; look(now+unsureWait(v,now)) else v.unsureAt=nil end
      if v.on and now<v.ready then look(v.ready) elseif v.offAt and now<v.offAt+v.grace then look(v.offAt+v.grace) end
    else self.placeVisits[rule.id]=nil end
  end
  for slot in pairs(memory) do slotOf(slot) end
  table.sort(slots)
  for _,slot in ipairs(slots) do
    local mem,worn=memory[slot],wornID(slot)
    if self.placePending and self.placePending[slot] or mem and mem.request then look(now+(mem and mem.request and now>=mem.request.untilAt and 2 or .3))
    else
      local mine=ownCopy(mem,slot,worn)
      for _,old in pairs(mem and mem.late or {}) do look(old.untilAt+.05) end
      local winner,where,item,found,hold,aside
      for _,rule in ipairs(self.db.placeRules) do
        if rule.enabled and rule.slot==slot and not rule.kind then
          local v=self.placeVisits[rule.id]
          if v.unsure then
            self.placeStatus[rule.id]="unknown"
            if not winner and mine and mem.rule==rule.id then hold=true end
          elseif v.on and now>=v.ready then
            if winner or hold then self.placeStatus[rule.id]="waiting"
            else
              local w,id,bag=self:PlaceRuleItem(rule)
              if w=="bags" and taken[bag.bag..":"..bag.slot] then self.placeStatus[rule.id]="waiting"
              elseif w=="bags" and not v.manual and not v.worn and not (mem and mem.rule==rule.id)
                and (self:PlaceNeedsWindow(rule) or self.db.placeWindow~=true and rule.how=="auto" and (not bag.bound or (v.tries or 0)>=3)) then
                -- Only the first of these is kept, for when nothing usable follows.
                self.placeStatus[rule.id]=aside and "waiting" or "due"; aside=aside or {rule,w,id,bag}
              elseif w then winner,where,item,found=rule,w,id,bag; self.placeStatus[rule.id]=w=="bags" and "due" or "worn"
              else self.placeStatus[rule.id]="missing" end
            end
          else
            if v.on then self.placeStatus[rule.id]="soon" end
            -- Within a wait, or after a reload in the same place, the item simply stays on.
            if not winner and mine and mem.rule==rule.id and holding(self,mem,now) then hold=true end
          end
        end
      end
      local unseen=aside~=nil and not winner and not hold
      if unseen then winner,where,item,found=aside[1],aside[2],aside[3],aside[4] end
      local visit=winner and self.placeVisits[winner.id]
      -- You changed the slot yourself: your choice stands until this rule stops applying, and the usual item
      -- stays known for as long as the rule does, in case the rule's own item goes back on.
      if visit and visit.worn and where=="bags" then visit.manual=true; visit.worn=nil end
      if mem and mine==false then
        if visit then visit.manual=true end
        if not holding(self,mem,now) then memory[slot]=nil; mem=nil end
      end
      local wear
      if visit and visit.manual then self.placeStatus[winner.id]="yours"
      elseif winner and (where=="here" or where=="other") then visit.worn=true
      elseif winner and where=="bags" then
        local empty=not mem and emptySlot(self,slot,now)
        if not mem and not worn and not empty then look(now+1) end
        if not found.guid or not empty and (not worn or not copyID(nil,slot)) or mem and (mine~=true or not mem.usualGUID) then
          self.placeStatus[winner.id]="unknown"
        elseif handConflict(slot,item) then self.placeStatus[winner.id]="hands"; look(now+5)
        else
          local auto,note=winner.how=="auto",nil
          if auto and winner.state=="riding" and self:PlaceRidingAddon() then self.placeStatus[winner.id]="paused"
          else
            if not found.bound then auto=false; note="unbound" elseif auto and (visit.tries or 0)>=3 then auto=false; note="failed" end
            if auto or not visit.hidden then wear={kind="wear",queue=winner.how=="queue" or nil,rule=winner,slot=slot,item=item,found=found,auto=auto,note=note,unseen=unseen or nil} end
          end
        end
      end
      local back
      if mem and mine and mem.guid~=mem.usualGUID and not hold and not (wear and wear.auto)
        and not (winner and where=="here") and not holding(self,mem,now) then back=backAction(self,memory,slot,mem) end
      -- What nobody can click neither hides your usual item from the BuffTap key nor holds on to a copy in your bags.
      local action=back and (back.auto or not wear or wear.unseen) and back or wear
      if action then due[#due+1]=action; if action.found and not action.unseen then taken[action.found.bag..":"..action.found.slot]=true end end
    end
  end
  local weapons=self:PlaceFishingAction(ctx,now,look,due)
  if weapons then due[#due+1]=weapons; taken[weapons.found.bag..":"..weapons.found.slot]=true end
  self:CheckPlaceMount(look)
  self.placeRouteWas=self:PlaceRouteOpen()
  for _,failed in pairs(self.placeArmFailed or {}) do
    if now<failed.untilAt then look(failed.untilAt+.05) elseif not failed.over then failed.over=true; self:RequestRefresh("situational",0) end
  end
  local function effectOf(rule)
    if rule.kind=="spell" then
      -- Spells that replace each other, like Dampen and Amplify Magic, share one turn: the higher rule wins.
      local def,entry=self:PlaceSpell(rule.spell)
      return entry and entry.same or "spell:"..(def and def.coverageFamily or rule.spell)
    elseif rule.kind=="use" then
      local known=self:PlaceUseInfo(rule.items[1])
      return rule.slot==16 and (known and known.imbue and "weapon-imbue" or "weapon-coating") or known and (known.food and "food" or known.same or self:PlaceEffectKey(known.family)) or rule.items[1]
    end
  end
  -- A use that is still settling keeps its turn, even when a higher rule for the same effect comes back meanwhile.
  local settling={}
  for _,rule in ipairs(self.db.placeRules) do
    local v=rule.enabled and rule.kind and self.placeVisits[rule.id]
    if v and v.used and not v.cast and now<v.used.at+2 then settling[effectOf(rule)]={rule=rule,untilAt=v.used.at+2} end
  end
  local claimed,hints,using,spoken={},{},{},{}
  self.placeUsing=using; self.placeSpoken=spoken
  local function clashes(id) for other in pairs(spoken) do if self:PlaceClash(id,other) then return true end end return false end
  -- What a rule keeps up right now. Your everyday settings leave these alone until the rule ends.
  local held={}; self.placeHeld=held
  local function offer(effect,rule,v,status,action)
    local item=rule.kind=="use" and rule.items[1]
    if status=="active" or status=="using" then claimed[effect]=true; if item then spoken[item]=effect end end
    if status=="using" and rule.how~="remind" then using[effect]=true end
    if status=="using" and rule.how=="queue" then self.placeQueueBusy=true end
    if status=="active" and rule.how~="remind" and not v.hidden then held[effect]=true end
    if status~="due" or v.hidden then return end
    local other=settling[effect]
    if other and other.rule~=rule then self.placeStatus[rule.id]="waiting"; look(other.untilAt+.05); return end
    -- When the main button can't take this rule, a lower one in the window gets the turn instead.
    if rule.how=="queue" and not self:PlaceCanQueue(self:PlaceActionKey(action)) then self.placeStatus[rule.id]="unknown"; return end
    if rule.how=="remind" or self:PlaceNeedsWindow(rule) then hints[#hints+1]={effect=effect,action=action}
    else claimed[effect]=true; if item then spoken[item]=effect end; action.queue=rule.how=="queue" or nil; due[#due+1]=action end
  end
  for _,rule in ipairs(self.db.placeRules) do
    if rule.enabled and rule.kind=="use" then
      local v,id=self.placeVisits[rule.id],rule.items[1]
      if v.on and v.unsure then self.placeStatus[rule.id]="unknown"
      elseif v.on and now<v.ready then self.placeStatus[rule.id]="soon"
      elseif v.on then
        local effect=effectOf(rule)
        if claimed[effect] or clashes(id) then self.placeStatus[rule.id]="waiting"
        else
          local status,again=self:PlaceUseState(rule,v,now)
          self.placeStatus[rule.id]=status
          if again then look(now+again) end
          offer(effect,rule,v,status,{kind="use",rule=rule,item=id,weapon=rule.slot==16,count=status=="due" and itemCount(id) or nil,effect=effect})
        end
      end
    elseif rule.enabled and not rule.kind and rule.use and self.placeStatus[rule.id]=="worn" then
      local v,id=self.placeVisits[rule.id],wornID(rule.slot)
      if id and has(rule.items,id) and self:PlaceGearSpell(id) and not claimed[id] then
        local mounted=flag(IsMounted)
        if mounted==nil or mounted and rule.state~="riding" then self.placeStatus[rule.id]=mounted and "mounted" or "unknown"; look(now+2)
        else
          local status,again=self:PlaceUseState({gear=true,items={id}},v,now)
          self.placeStatus[rule.id]=status=="due" and "usable" or status
          if again then look(now+again) end
          offer(id,rule,v,status,{kind="use",rule=rule,item=id,effect=id,gear=true})
        end
      end
    elseif rule.enabled and rule.kind=="spell" then
      local v=self.placeVisits[rule.id]
      local effect=effectOf(rule)
      if v.on and v.unsure then self.placeStatus[rule.id]="unknown"; look(now+2)
      elseif v.on and now<v.ready then self.placeStatus[rule.id]="soon"
      elseif v.on and claimed[effect] then self.placeStatus[rule.id]="waiting"
      elseif v.on then
        local status,again,spell=self:PlaceSpellState(rule,v,now)
        self.placeStatus[rule.id]=status
        if again then look(now+again) end
        offer(effect,rule,v,status,spell and {kind="spell",rule=rule,spell=spell.id,name=spell.name,icon=spell.icon})
      end
    end
  end
  for _,hint in ipairs(hints) do
    if not claimed[hint.effect] then
      claimed[hint.effect]=true
      due[#due+1]=hint.action
    end
  end
  return due,wake
end

local function sameCopy(a,b)
  return a and b and a.guid and a.guid==b.guid and a.bound==b.bound
    and (a.link==b.link or fullKey(a.link)==fullKey(b.link))
end
local function sameRule(a,b)
  return a.kind==b.kind and a.slot==b.slot and a.item==b.item and a.spell==b.spell
    and a.weapon==b.weapon and (a.rule and a.rule.id)==(b.rule and b.rule.id)
end
function B:SamePlaceOffer(a,b)
  return a and b and sameRule(a,b) and a.sample==b.sample
    and (a.sample or a.kind~="wear" and a.kind~="back" or sameCopy(a.found,b.found))
end

-- Equipping needs no click on Forever (checked live), but it is still refused in combat.
function B:PerformPlaceSwap(action)
  local slot,now=action.slot,GetTime()
  local why=self:PlaceSwapBlocked(slot)
  if why then return false,why end
  if not C_Item or type(C_Item.EquipItemByName)~="function" then return false,"unavailable" end
  self.placePending=self.placePending or {}
  if next(self.placePending) then return false,"locked" end
  local found=action.found and bagItem(action.found.bag,action.found.slot)
  local guid=found and copyID(found.bag,found.slot)
  if found then found.guid=guid end
  local key=found and linkKey(found.link)
  if not key or not sameCopy(action.found,found) or found.id~=action.item then self.placeBags=nil; return false,"moved" end
  if found.locked then return false,"locked" end
  if action.auto and action.kind=="wear" and not action.hands and not found.bound then return false,"unbound" end
  if handConflict(slot,found.id) then return false,"hands" end
  -- EquipItemByName takes a link, not a bag location. Copies with exactly the same link and binding are
  -- interchangeable. Anything closer than that to telling them apart is left to you.
  self.placeBags=nil
  local items,complete=carried()
  if not complete then return false,"unreadable" end
  local full=fullKey(found.link)
  for _,other in ipairs(items[found.id] or {}) do
    if other.bag~=found.bag or other.slot~=found.slot then
      if not other.link then return false,"unreadable" end
      if linkKey(other.link)==key and (fullKey(other.link)~=full or other.bound~=found.bound) then return false,"ambiguous" end
    end
  end
  local pair=TWO_SLOTS[slot] or action.hands and slot==17 and 16
  if pair and wornID(pair)==found.id then
    local other=A.Call(GetInventoryItemLink,"player",pair)
    if not linkKey(other) then return false,"unreadable" end
    if linkKey(other)==key and fullKey(other)~=full then return false,"ambiguous" end
  end
  if action.hands then
    -- What both hands held is already remembered, so the pole is never taken for something to put back.
    if slot==16 then self:PlaceHandsStarted(action.rule) end
    self.placePending[slot]={kind="back",item=found.id,guid=guid,key=full,link=found.link,rule=action.rule and action.rule.id,auto=action.auto and not action.quiet,untilAt=now+3}
    pcall(C_Item.EquipItemByName,found.link,slot)
    self.placeBags=nil; self:QueuePlaces(.3)
    return true
  end
  local memory=store(); local mem=memory[slot]
  local before,link=wornID(slot),A.Call(GetInventoryItemLink,"player",slot)
  local request={kind=action.kind,item=found.id,guid=guid,key=full,link=found.link,rule=action.rule and action.rule.id,
    after=action.rule and action.rule.after,queue=action.rule and action.rule.how=="queue" or nil,window=action.window==true or nil,auto=action.auto,untilAt=now+3}
  if action.kind=="wear" and not has(self:PlaceItemSlots(action.item) or {},slot) then return false,"slot" end
  if action.kind=="wear" and not mem and emptySlot(self,slot,now) then
    self.placePending[slot]=request
  else
    local beforeGUID=copyID(nil,slot)
    local restoreEmpty=action.kind=="back" and action.explicitRestore and self.placeRestoring and mem and
      not before and not link and not beforeGUID and mem.usualGUID and guid==mem.usualGUID and emptySlot(self,slot,now)
    if not restoreEmpty then
      if not before or not linkKey(link) or not beforeGUID then return false,"unreadable" end
      if mem and (mem.guid~=beforeGUID or not mem.usualGUID) then return false,"unreadable" end
    end
    if mem and mem.request then return false,"locked" end
    if action.kind=="back" then
      if not mem or guid~=mem.usualGUID then return false,"moved" end
    elseif not mem then
      mem={usual=link,usualGUID=beforeGUID,item=before,guid=beforeGUID,after=action.rule.after}
      memory[slot]=mem
    end
    -- The original and the request are saved before anything moves.
    if mem.late then mem.late[guid]=nil end
    mem.request=request; self.placePending[slot]=true
  end
  pcall(C_Item.EquipItemByName,found.link,slot)
  self.placeBags=nil
  self:QueuePlaces(.3)
  return true
end
-- Did this swap arrive? The copy asked for counts, and so does one with exactly the same link.
local function landed(p,slot,worn,guid)
  return worn==p.item and guid~=nil and (guid==p.guid or p.key~=nil and fullKey(A.Call(GetInventoryItemLink,"player",slot))==p.key)
end
local function announce(p)
  if p.auto and B.NotePlaceApplied then B:NotePlaceApplied(p.kind=="back" and "%s is back on." or "%s is now on.",p.item) end
  if not p.auto or B.db.placeChat==false then return end
  local news=B.placeNews or {}; B.placeNews=news
  local list=news[p.kind] or {}; news[p.kind]=list; list[#list+1]=p.link
end
-- Several automatic changes in a row make one chat line, once the last one is done.
local function tellNews(self)
  local news=self.placeNews; if not news then return end
  self.placeNews=nil
  for _,kind in ipairs({"back","wear"}) do
    local list=news[kind]
    if list and #list>1 then B.Print(L(kind=="back" and "Back on: %s" or "Now on: %s",table.concat(list,", ")))
    elseif list then B.Print(L(kind=="back" and "%s is back on." or "%s is now on.",list[1])) end
  end
end
-- One sound when reminders start to show. Whatever joins or follows in the same run stays silent, like the main queue.
-- True asks for a sound. The run only begins once that sound really played, so a suppressed one can't silence the next.
local function startsRun(self,channel,list,now,played)
  -- The window and the main reminder share one run, so a mixed set of rules still sounds once.
  local run=self.placeAlerted
  local start=not run or run.quietAt and now-run.quietAt>=3
  run=run or {marks={},on={}}
  local fresh,seen=false,{}
  for _,action in ipairs(list) do
    local v=action.rule and self.placeVisits and self.placeVisits[action.rule.id]; local key=action.kind..":"..tostring(action.slot)
    if action.kind=="back" then v=nil end
    local at; if v then at=v.alertAt else at=run.marks[key] end
    -- Short effects come back often. They only sound again after five quiet minutes.
    if not at or now-at>300 then fresh=true end
    seen[#seen+1]=function() if v then v.alertAt=now else run.marks[key]=now end end
  end
  if start and fresh and not played then return true end
  self.placeAlerted=run; run.quietAt=nil; run.on[channel]=true
  for _,mark in ipairs(seen) do mark() end
  return false
end
local function quiet(self,channel,now)
  local run=self.placeAlerted; if not run then return end
  run.on[channel]=nil; if not next(run.on) then run.quietAt=run.quietAt or now end
end
-- How long the pause between sounds still lasts.
local function soundWait(self,last,now) return (last or -100)+(self.db.soundInterval or 5)-now end
local function alertPlaces(self,shown,now)
  local visible=not self.placeWindowSample and self:PlaceWindowOffers()
  if not shown[1] or not visible then quiet(self,"icon",now)
  -- Only a surface that may sound starts the run, or it would silence the other one.
  elseif self.db.placeSoundEnabled==true and startsRun(self,"icon",shown,now) then
    local wait=soundWait(self,self.lastAlertSound,now)
    if wait>0 then self:StartTimer("place-icon-sound",wait+.05,function() B:QueuePlaces(.03) end)
    elseif self:PlayAlert("place") then startsRun(self,"icon",shown,now,true) end
  end
end
function B:PlaceQueueAlert(played) return startsRun(self,"queue",self.placeQueueDue or {},GetTime(),played) end
function B:PlaceQueueUnseen() self.placeSoundOwed=nil; self:CancelTimer("place-sound"); quiet(self,"queue",GetTime()) end
-- The sound for a rule on the main reminder. If another sound was just played, it follows once the pause is over, as long
-- as the reminder is still there and nothing else sounded for it.
function B:PlaceQueueSound()
  local action=self.action; self.placeSoundOwed=nil; self:CancelTimer("place-sound")
  if A.Combat() or not action or action.source~="place" or not self:ActionAlertEnabled(action) or not self:BuffAlertAllowed(action)
    or self.ReminderSoundAllowed and not self:ReminderSoundAllowed(action) or not self:PlaceQueueAlert() then return end
  local now=GetTime(); local wait=math.max(soundWait(self,self.lastSound,now),soundWait(self,self.lastAlertSound,now))
  if wait>0 then
    self.placeSoundOwed=true
    self:StartTimer("place-sound",wait+.05,function()
      if not B.placeSoundOwed then return end
      B.placeSoundOwed=nil
      if not A.Combat() and B.action and B.action.source=="place" and B.button:GetAttribute("state-safety")=="ready" and B:Validate(B.action) then B:PlaceQueueSound() end
    end)
  elseif self:PlayAlert("reminder") then self.lastSound=now; self:PlaceQueueAlert(true) end
end
-- What the main reminder should offer. It only looks again when that changes.
function setQueue(self,list)
  local first=list and list[1]
  local old=self.placeQueueDue and self.placeQueueDue[1]
  local key=first and table.concat({first.kind,tostring(first.item or first.spell),tostring(first.slot),tostring(first.rule and first.rule.id)},":") or nil
  self.placeQueueDue=first and list or nil
  if key~=self.placeQueueKey or first and not self:SamePlaceOffer(old,first) then
    self.placeQueueKey=key; self:RequestRefresh("situational",0)
  end
end
local function settlePending(self,now)
  local memory,pending=store(),self.placePending or {}
  local function fresh(slot) for _,rule in ipairs(self.db.placeRules) do local v=rule.slot==slot and self.placeVisits and self.placeVisits[rule.id]; if v then v.worn=nil end end end
  local function tried(target) if target then target.tries=(target.tries or 0)+1 end end
  for slot,mem in pairs(memory) do
    local worn,guid,p=wornID(slot),copyID(nil,slot),mem.request
    local hit
    if guid and guid~=mem.guid then
      if p and landed(p,slot,worn,guid) then hit=p
      else for _,old in pairs(mem.late or {}) do if old.guid==guid and old.item==worn then hit=old end end end
    end
    if hit then
      pending[slot]=nil; fresh(slot); mem.request=nil; mem.tries=nil
      if mem.late then mem.late[hit.guid]=nil end
      mem.item=worn; mem.guid=guid
      if hit.kind=="back" then mem.usualGUID=guid; mem.rule=nil else mem.rule=hit.rule; mem.after=hit.after; mem.queue=hit.queue; mem.window=hit.window==true or nil end
      announce(hit)
    elseif p and (now>=p.untilAt or p.untilAt>now+10) and guid then
      -- The slot can be read and nothing arrived, so another item may have its turn. A late arrival is still
      -- recognized for a minute. After that, putting the item on is your own doing.
      pending[slot]=nil; mem.request=nil
      p.untilAt=now+LATE; mem.late=mem.late or {}; mem.late[p.guid]=p
      if p.kind=="back" then tried(mem) else tried(self.placeVisits and self.placeVisits[p.rule]) end
    end
    for key,old in pairs(mem.late or {}) do if now>=old.untilAt or old.untilAt>now+LATE+1 then mem.late[key]=nil end end
    if mem.late and not next(mem.late) then mem.late=nil end
    -- Your usual item is the one being worn, so there is nothing left to put back.
    if not mem.request and not mem.late and mem.guid and mem.guid==mem.usualGUID then memory[slot]=nil end
  end
  -- Swaps into an empty slot have nothing to put back and are only followed until they arrive.
  for slot,p in pairs(pending) do
    if type(p)=="table" then
      if landed(p,slot,wornID(slot),copyID(nil,slot)) then pending[slot]=nil; fresh(slot); announce(p)
      elseif now>=p.untilAt then pending[slot]=nil; tried(self.placeVisits and self.placeVisits[p.rule]) end
    end
  end
end

function B:EvaluatePlaces()
  if not self.placeWatching or A.Combat() then return end
  self.placeVisits=self.placeVisits or {}
  local now=GetTime()
  local function wait(delay) self.placeQueueBusy=nil; self.placeQueueWaiting=nil; quiet(self,"icon",now); quiet(self,"queue",now); setQueue(self,nil); self.placeDue=nil; self.placeUsing=nil; self.placeHeld=nil; self:SetPlaceOwned({}); self:UpdatePlaceOffers(); self:QueuePlaces(delay) end
  if now<(self.placeReadyAt or 0) then return wait(self.placeReadyAt-now+.05) end
  if self.loadingUntil and now<self.loadingUntil then return wait(self.loadingUntil-now+.05) end
  if self.pauseUntil and now<self.pauseUntil then return wait(math.min(30,self.pauseUntil-now+.05)) end
  if flying()==true then return wait(3) end
  if A.Call(UnitIsDeadOrGhost,"player")~=false then return wait(5) end
  local bag=A.Call(C_Container and C_Container.GetContainerNumSlots,0)
  local ctx=self:PlaceContext()
  if not ctx or not A.Number(bag) or bag<=0 then return wait(2) end
  local at=ctx.zone..":"..tostring(ctx.map)
  if self.placeZone~=at then self.placeZoneAt=self.placeZone and now or self.placeBorderAt; self.placeZone=at; self.placeSub=nil end
  local sub=ctx.sub or ""
  if self.placeSub~=sub then self.placeSubAt=self.placeSub and now or self.placeZoneAt; self.placeSub=sub end
  settlePending(self,now)
  local wasBusy=self.placeQueueWaiting
  local due,wake=self:PlaceActions(ctx,now)
  self.placeQueueWaiting=self.placeQueueBusy
  if wasBusy~=self.placeQueueBusy then self:RequestRefresh("situational",0) end
  local shown,queued,busy={},{},self.placePending and next(self.placePending)~=nil
  for _,action in ipairs(due) do
    if not action.auto then local list=action.queue and queued or shown; list[#list+1]=action
    elseif busy then wake=math.min(wake or .3,.3)
    else
      local ok,why=self:PerformPlaceSwap(action)
      if ok then busy=true
      elseif why=="ambiguous" and action.hands then
        -- From here it waits for a click, which says what is wrong.
        local v=self.placeVisits[action.rule.id]; if v then v.tries=3 end
        wake=.05
      elseif why=="ambiguous" then
        if action.rule then self.placeStatus[action.rule.id]="unknown" end
        local mem=action.kind=="back" and store()[action.slot]
        if mem and not mem.mixed then mem.mixed=true; B.Print(L("BuffTap can't tell your copies of %s apart. Put the one you want on yourself.",mem.usual)) end
      else wake=math.min(wake or RETRY,RETRY) end
    end
  end
  self.placeDue=shown[1] and shown or nil
  if not queued[1] and not self.placeQueueBusy then quiet(self,"queue",now) end
  setQueue(self,queued)
  self:UpdatePlaceOffers()
  local hold=self.placeNews and self:PlaceHandsNews(now) -- both hands make one line
  if hold then wake=math.min(wake or hold,hold) elseif not busy then tellNews(self) end
  alertPlaces(self,shown,now)
  if self.placeRecheckAt then
    if self.placeRecheckAt>now then wake=math.min(wake or 3,self.placeRecheckAt-now+.05)
    else
      self.placeRecheckAt=self.placeRecheckLast; self.placeRecheckLast=nil
      if self.placeRecheckAt then wake=math.min(wake or 5,math.max(.05,self.placeRecheckAt-now+.05)) end
    end
  end
  -- Nothing announces that you started or stopped swimming.
  for _,rule in ipairs(self.db.placeRules) do
    local v=self.placeVisits[rule.id]
    if rule.enabled and (rule.state=="swimming" or rule.state=="underwater" or rule.state=="foot") and v and v.here then wake=math.min(wake or 1,1); break end
  end
  if wake then self:QueuePlaces(wake) end
  if self.options and self.options:IsShown() and self.UpdatePlacePage then self:UpdatePlacePage(true) end
  if not self:PlacesActive() then self:SyncPlaces() end
end

-- ---------- Clicks and the restore key ----------
-- A row can be a moment old, so what it offers is worked out again before anything moves. Returns the current action.
function B:CurrentPlaceAction(action,batch)
  if A.Combat() or not action or not self.placeWatching or not self:PlacesActive() or self.editModeActive then return nil end
  if A.Call(IsMounted)~=true and self:Stealthed() then return nil end
  if flying()~=false or A.Call(UnitIsDeadOrGhost,"player")~=false then return nil end
  if self.pauseUntil and GetTime()<self.pauseUntil or self.loadingUntil and GetTime()<self.loadingUntil then return nil end
  if (action.kind=="use" or action.kind=="spell") and self:PlaceCasting() then return nil end
  local ctx=self:PlaceContext(); if not ctx then return nil end
  self.placeBags=nil
  for _,now in ipairs((self:PlaceActions(ctx,GetTime()))) do
    -- Equip all checks its own saved copy by GUID even if a twin is now first in the bags.
    if batch and sameRule(now,action) or self:SamePlaceOffer(now,action) then return now end
  end
end
-- "window" marks a click on a row of the Situational window.
function B:PlaceClick(action,window)
  if A.Combat() or not action or action.kind=="use" or action.kind=="spell" or action.kind=="wear" and action.rule.how=="remind" then return end
  local current=self:CurrentPlaceAction(action)
  if not current then self:EvaluatePlaces(); return end
  current.auto=false; current.window=window==true or nil
  local ok,why=self:PerformPlaceSwap(current)
  if ok then if current.queue then setQueue(self,nil) end; self.placeDue=nil; self:UpdatePlaceOffers()
  elseif why=="ambiguous" then B.Print(L("BuffTap can't tell your copies of %s apart. Put the one you want on yourself.",current.found.link))
  elseif why~="locked" then B.Print(L("Your gear can't be changed right now. Try again in a moment.")) end
end
-- Called after a click on a consumable or class buff. Whether it was really used shows in its buff, count or cooldown.
-- One click from just before the item is used until just after. A cast sent in between is the click's own. Its cast ID
-- is the only thing that later proves it succeeded, because other casts can share the spell.
local function itemSpell(id)
  local good,_,spell=pcall(C_Item and C_Item.GetItemSpell or error,id)
  return good and A.Number(spell) and spell or nil
end
function B:OpenPlaceClick(action)
  self.placeClick=action.kind=="use" and {open=true,at=GetTime(),rule=action.rule.id,item=action.item,spell=itemSpell(action.item)} or nil
end
function B:ClosePlaceClick() if self.placeClick then self.placeClick.open=nil end end
function B:PlaceUsed(action)
  local click=self.placeClick; self.placeClick=nil
  local v=self.placeVisits and self.placeVisits[action.rule.id]; if not v then return end
  if action.kind=="spell" then v.used={at=GetTime()}; self:EvaluatePlaces(); return end
  v.cast=nil; v.used={at=GetTime(),count=action.count or 0}
  if click and click.rule==action.rule.id and click.item==action.item then v.used.cast=click.cast; v.cast=click.done end
  self:EvaluatePlaces()
end
function B:PlaceSent(cast,spell)
  local click=self.placeClick
  if click and click.open and click.at==GetTime() and not click.cast and A.Text(cast) and A.Number(spell) and spell==click.spell then click.cast=cast end
end
-- Without a cast ID, only a smaller stack or the effect itself shows that an item was used.
function B:PlaceCast(cast)
  if not A.Text(cast) then return end
  local click=self.placeClick
  if click and click.cast==cast then click.done=true end
  for _,v in pairs(self.placeVisits or {}) do
    if v.used and v.used.cast==cast and not v.cast then v.cast=true; self:QueuePlaces(.5) end
  end
end
function B:HidePlaceAction(action)
  if not action then return end
  if action.hands then self:HidePlaceHands(action.slot)
  elseif action.kind=="back" then local mem=store()[action.slot]; if mem then mem.hidden=true end
  else local v=self.placeVisits and self.placeVisits[action.rule.id]; if v then v.hidden=true end end
  self:EvaluatePlaces()
end
-- Whether there is anything a restore could put back now. The second answer counts only what you put on from the
-- Situational window, plus an off-hand still to follow after fishing. Automatic and BuffTap key changes don't hold it open.
-- The bags are read at most once, even when part of them can't be read and nothing is kept.
function B:PlaceGearRestorable()
  local any,kept=false,false
  local items,complete
  for slot,mem in pairs(store()) do
    local can=mem.request~=nil
    if not can and mem.usualGUID and mem.guid~=mem.usualGUID and ownCopy(mem,slot,wornID(slot))~=false then
      if not items then items,complete=carried() end
      local _,id=linkKey(mem.usual)
      can=not complete or findInBags(id,mem.usualGUID,items)~=nil
    end
    if can then
      any=true
      if not mem.hidden and (mem.window or mem.request and mem.request.window) then kept=true end
    end
  end
  if self:PlaceHandsRestorable() then any=true; kept=kept or self:PlaceHandsPending() end
  return any,kept
end
-- Puts back everything BuffTap changed, even with the page off or a reminder hidden.
function B:RestoreUsualGear()
  if not self.db then return end
  if A.Combat() then B.Print(L("Gear can't be changed in combat.")); return end
  if self.CancelPlaceEquip then self:CancelPlaceEquip() end
  self.placeBags=nil
  local slots={}; for slot in pairs(store()) do slots[#slots+1]=slot end; table.sort(slots)
  self.placeRestoring=true
  self:ContinueRestore({slots=slots,sent={},untilAt=GetTime()+3+4*#slots+(self:PlaceHandsRestorable() and 9 or 0)})
end
-- The game confirms a swap a moment later, so several slots take several steps.
function B:ContinueRestore(run)
  if not self.db then return end
  self.placeVisits=self.placeVisits or {}
  local memory,rest=store(),{}
  settlePending(self,GetTime())
  for _,slot in ipairs(run.slots) do
    local mem=memory[slot]
    if mem then
      local mine=ownCopy(mem,slot,wornID(slot)); local _,id=linkKey(mem.usual)
      if A.Combat() then run.failed=true
      elseif mem.request then rest[#rest+1]=slot
      elseif mine==nil and not (mem.usualGUID and emptySlot(self,slot,GetTime())) then
        if mem.usualGUID and self.placeEmpty[slot] then rest[#rest+1]=slot else run.failed=true end
      elseif mine==false then
        memory[slot]=nil
        if copyID(nil,slot)~=mem.usualGUID then run.left=true end
      elseif mem.guid==mem.usualGUID then -- already on; settlePending drops the record once nothing can still arrive
      elseif not mem.usualGUID or (run.sent[slot] or 0)>=2 then run.failed=true
      else
        local usual=findInBags(id,mem.usualGUID)
        if not usual then run.told=true; mem.told=true; B.Print(L("Your usual item, %s, is not in your bags, so nothing was put back.",mem.usual))
        else
          local ok,why=self:PerformPlaceSwap({kind="back",slot=slot,item=id,found=usual,auto=false,explicitRestore=true})
          if ok then
            run.moved=true; run.sent[slot]=(run.sent[slot] or 0)+1
            for _,rule in ipairs(self.db.placeRules) do
              local v=rule.slot==slot and self.placeVisits[rule.id]; if v then v.manual=true end
            end
            settlePending(self,GetTime())
            if memory[slot] then rest[#rest+1]=slot end
          elseif why=="hands" then run.told=true; B.Print(L("Blocked by your other hand"))
          elseif why=="locked" then rest[#rest+1]=slot
          elseif why=="ambiguous" then run.told=true; B.Print(L("BuffTap can't tell your copies of %s apart. Put the one you want on yourself.",mem.usual))
          else run.failed=true end
        end
      end
    end
  end
  run.slots=rest
  local hands=self:RestoreHands(run)
  if (rest[1] or hands) and GetTime()<run.untilAt then self:StartTimer("places-restore",.3,function() B:ContinueRestore(run) end); return end
  self.placeRestoring=nil; self:QueuePlaces(.1)
  if rest[1] or hands or run.failed then B.Print(L("Your gear can't be changed right now. Try again in a moment."))
  elseif run.left then B.Print(L("You changed that gear yourself, so it was left alone."))
  elseif not run.moved and not run.told then B.Print(L("You are already wearing your usual gear.")) end
  if not self.placeWatching then self.placeVisits=nil; self.placePending=nil end
  if self.UpdatePlacePage then self:UpdatePlacePage() end
end
BINDING_HEADER_BUFFTAP="BuffTap"
BINDING_NAME_BUFFTAP_RESTOREGEAR=L("Restore my usual gear")
