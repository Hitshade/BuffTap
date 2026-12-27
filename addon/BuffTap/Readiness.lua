-- This Source Code Form is subject to the terms of the Mozilla Public
-- License, v. 2.0. See LICENSE-MPL-2.0.txt.
local _,B=...
local A=B.API

-- Independently checked against Forever 1.60.1.70009 client records.
-- Healthstones are possession checks only. Soulstones may be explicitly used
-- on a verified unit; weapon stones are applied by the weapon provider.
local demons={688,697,712,713,691}
local shardSpells={[697]=true,[712]=true,[713]=true,[691]=true,
  [6201]=true,[6202]=true,[5699]=true,[11729]=true,[11730]=true,
  [693]=true,[20752]=true,[20755]=true,[20756]=true,[20757]=true,
  [6366]=true,[17951]=true,[17952]=true,[17953]=true,[2362]=true,[17727]=true,[17728]=true}
local stones={
  [5512]=6262,[19004]=23468,[19005]=23469,
  [5511]=6263,[19006]=23470,[19007]=23471,
  [5509]=5720,[19008]=23472,[19009]=23473,
  [5510]=5723,[19010]=23474,[19011]=23475,
  [9421]=11732,[19012]=23476,[19013]=23477,
}
local creation={{6201,5512},{6202,5511},{5699,5509},{11729,5510},{11730,9421}}
-- Soulstones (Forever 1.60.1.70124): item -> its use spell, which is also the
-- Soulstone Resurrection aura (3s cast, 30 yd). Highest rank first.
local soulstones={[16896]=20765,[16895]=20764,[16893]=20763,[16892]=20762,[5232]=20707}
local soulstoneOrder={16896,16895,16893,16892,5232}
local soulCreation={{693,5232},{20752,16892},{20755,16893},{20756,16895},{20757,16896}}
local soulAuras={[20707]=true,[20762]=true,[20763]=true,[20764]=true,[20765]=true}
-- Weapon stones: creation spell -> created item, lowest rank first. The item's
-- use spell comes from the matching B.WeaponChoices entry.
local stoneCreation={
  ["warlock-firestone"]={{6366,1254},{17951,13699},{17952,13700},{17953,13701}},
  ["warlock-spellstone"]={{2362,5522},{17727,13602},{17728,13603}},
}
local weaponStoneItems={}
for _,ranks in pairs(stoneCreation) do for _,entry in ipairs(ranks) do weaponStoneItems[entry[2]]=true end end
-- Forever Demonic Pact permits a different demon, but the sacrificed family
-- still cancels its effect. Succubus and Incubus share that family.
local sacrifice={
  [18789]={[688]=true},[18790]={[691]=true},
  [18791]={[712]=true,[713]=true},[18792]={[697]=true},
}
local demonIDs={}; for _,id in ipairs(demons) do demonIDs[id]=true end
local DEMONIC_PACT=425464 -- verified Forever talent; not the unrelated wrapper record
local commonEvents={"UNIT_SPELLCAST_START","UNIT_SPELLCAST_STOP","UNIT_SPELLCAST_DELAYED",
  "UNIT_SPELLCAST_CHANNEL_START","UNIT_SPELLCAST_CHANNEL_STOP","UNIT_ENTERED_VEHICLE","UNIT_EXITED_VEHICLE",
  "PLAYER_STARTED_MOVING","PLAYER_STOPPED_MOVING"} -- PLAYER_UNGHOST is owned globally by BuffTap.lua
local petEvents={"UNIT_PET","UNIT_FLAGS","PET_INFO_UPDATE","PET_STABLE_UPDATE"}
local extraEvents={}
for _,events in ipairs({commonEvents,petEvents}) do for _,e in ipairs(events) do extraEvents[e]=true end end
local SETTLE=2 -- bounded transition allowance; validate this duration in the live client

function B:ReadinessClass()
  if self.readinessClassToken then return self.readinessClassToken end
  local ok,_,class=pcall(UnitClass,"player")
  if ok and A.Text(class) then self.readinessClassToken=class; return class end
  return nil
end
function B:ReadinessEnabled(key)
  local db=self.db
  if not db or not db.enabled then return false end
  if key=="pet" then
    if db.helperPet~=true then return false end
    local class=self:ReadinessClass()
    return class=="HUNTER" or class=="WARLOCK"
  elseif key=="manaGem" then
    return db.helperManaGem==true and self:ReadinessClass()=="MAGE"
  elseif key=="healthstone" then
    if db.helperHealthstone~=true then return false end
    return self:ReadinessClass()=="WARLOCK"
  elseif key=="soulstone" then
    if db.helperSoulstone~=true then return false end
    return self:ReadinessClass()=="WARLOCK"
  elseif key=="oath" then
    return db.helperOath==true and self:ReadinessClass()=="PALADIN"
  elseif key=="weaponstone" then
    -- Implied by choosing Firestone/Spellstone for the main hand.
    -- Preferences are class-filtered, so a Warlock stone implies a Warlock.
    if not self:Preference("weaponReminder") or self:Preference("weaponApply")~=true or self:Preference("weaponMainHand")==false then return false end
    local choice=self.WeaponPreference and self:WeaponPreference("main")
    return choice~=nil and choice.class=="WARLOCK" and stoneCreation[choice.key]~=nil
  end
  return false
end
function B:AnyReadinessEnabled()
  return self:ReadinessEnabled("pet") or self:ReadinessEnabled("healthstone") or self:ReadinessEnabled("soulstone") or self:ReadinessEnabled("weaponstone") or self:ReadinessEnabled("oath") or self:ReadinessEnabled("manaGem")
end
-- List every class demon so Warlocks can configure ahead; mark unlearned ones clearly.
function B:ReadinessDemons(knownOnly)
  local result={}
  if self:ReadinessClass()~="WARLOCK" then return result end
  for _,id in ipairs(demons) do
    local isKnown=A.Known(id)
    if not knownOnly or isKnown then
      local name=A.Call(C_Spell and C_Spell.GetSpellName,id)
      local icon=A.Call(C_Spell and C_Spell.GetSpellTexture,id)
      if A.Text(name) then result[#result+1]={id=id,name=name,icon=icon or 136218,known=isKnown} end
    end
  end
  return result
end

function B:CancelReadinessWake()
  self:CancelTimer("readiness")
  self.readinessWakeToken=(self.readinessWakeToken or 0)+1
  self.readinessWakeAt=nil
end
function B:ScheduleReadinessWake()
  local due=self.readinessSettleUntil
  local pending=self.readinessPending
  if pending and (not due or pending.untilAt<due) then due=pending.untilAt end
  if not due then self:CancelReadinessWake(); return end
  if A.Combat() then self:CancelReadinessWake(); return end
  if self.readinessWakeAt==due then return end
  self:CancelReadinessWake()
  local token=self.readinessWakeToken; self.readinessWakeAt=due
  local ok=pcall(self.StartTimer,self,"readiness",math.max(.05,due-GetTime()+.02),function()
    if token~=self.readinessWakeToken then return end
    self.readinessWakeAt=nil
    if self:AnyReadinessEnabled() then
      self:ExpireReadiness(); self:RequestRefresh("readiness transition",0)
    end
  end)
  if not ok then self.readinessWakeAt=nil end
end
function B:ExpireReadiness()
  local now=GetTime()
  if self.readinessSettleUntil and now>=self.readinessSettleUntil then self.readinessSettleUntil=nil end
  if self.readinessPending and now>=self.readinessPending.untilAt then self.readinessPending=nil end
  self:ScheduleReadinessWake()
end
function B:SyncReadiness()
  local pets=self:ReadinessEnabled("pet"); local hs=self:ReadinessEnabled("healthstone") or self:ReadinessEnabled("soulstone") or self:ReadinessEnabled("weaponstone")
  local state=tostring(pets)..":"..tostring(self:ReadinessEnabled("healthstone"))..":"..tostring(self:ReadinessEnabled("soulstone"))..":"..tostring(self:ReadinessEnabled("weaponstone"))
  local oath=self:ReadinessEnabled("oath"); local manaGem=self:ReadinessEnabled("manaGem")
  state=state..":"..tostring(oath)..":"..tostring(manaGem)
  if state==self.readinessRegistration then return end
  self.readinessRegistration=state
  local wanted={}
  if pets or hs or oath or manaGem then for _,e in ipairs(commonEvents) do wanted[e]=true end end
  if pets then for _,e in ipairs(petEvents) do wanted[e]=true end end
  self.readinessEvents=self.readinessEvents or {}
  for e in pairs(extraEvents) do
    if e~="UNIT_FLAGS" then -- Owned globally by PvP protection; retain pet notifications too.
    if wanted[e] and not self.readinessEvents[e] then
      local registered=false
      if e:sub(1,5)=="UNIT_" and type(self.events.RegisterUnitEvent)=="function" then
        local ok,result=pcall(self.events.RegisterUnitEvent,self.events,e,e=="UNIT_FLAGS" and "pet" or "player")
        registered=ok and result~=false
      end
      if not registered then
        local ok,result=pcall(self.events.RegisterEvent,self.events,e)
        registered=ok and result~=false
      end
      self.readinessEvents[e]=registered or nil
    elseif not wanted[e] and self.readinessEvents[e] then
      pcall(self.events.UnregisterEvent,self.events,e); self.readinessEvents[e]=nil
    end
  end
  end
  self.readinessInventory=nil
  if not pets then self.readinessSettleUntil=nil end
  if self.readinessPending and not self:ReadinessEnabled(self.readinessPending.key) then self.readinessPending=nil end
  if not pets and not hs and not oath and not manaGem then
    self.readinessStatus=nil; self.readinessPending=nil; self.readinessMounted=nil
    self:CancelReadinessWake()
  else
    self.readinessMounted=A.Call(IsMounted)
    self:ExpireReadiness()
  end
end

function B:ReadinessContext()
  if not self.db.enabled or A.Combat() then return false,"disabled / combat" end
  if A.Call(UnitIsDeadOrGhost,"player")~=false then return false,"player dead or unreadable" end
  if A.Call(IsMounted)~=false or A.Call(UnitInVehicle,"player")~=false then return false,"mounted, vehicle or state unreadable" end
  local cast,err=A.Call(UnitCastingInfo,"player"); local channel,cerr=A.Call(UnitChannelInfo,"player")
  if err or cerr or cast~=nil or channel~=nil then return false,"casting / channeling or state unreadable" end
  if self:Preference("consumablesEnabled") and self:Preference("consumableFamilies").food and self:ConsumableMode(self:ConsumableFamily("food"))=="auto" then
    local auras=self:GetAuras("player",false)
    if not auras or self:BGSelfMode() then return false,"eating state unreadable" end
    for _,aura in ipairs(auras) do if self.EatingSpellIDs[aura.spellId] then return false,"eating" end end
  end
  return true
end
local function action(key,id,name,icon,reason,manual)
  return {source="readiness",key=key,id=id or 0,name=name,icon=icon or 134400,
    target="player",targetGUID=A.Call(UnitGUID,"player"),targetName=manual and "Manual recovery" or "Class readiness",
    reason=reason,manual=manual or nil,valid=manual or nil,secureType=not manual and "spell" or nil,rank=""}
end
function B:ReadinessSpell(key,id,reason)
  if not A.Known(id) then return nil,"recovery spell not learned" end
  local name=A.Call(C_Spell and C_Spell.GetSpellName,id)
  local icon=A.Call(C_Spell and C_Spell.GetSpellTexture,id)
  if not A.Text(name) then return nil,"recovery spell data unavailable" end
  return action(key,id,name,icon,reason)
end
function B:PetReadinessCandidate()
  if not self:ReadinessEnabled("pet") then return nil,"pet helper off" end
  if self.readinessSettleUntil then return nil,"waiting for pet transition" end
  local exists=A.Call(UnitExists,"pet")
  if type(exists)~="boolean" then return nil,"pet presence unreadable" end
  local dead
  if exists then
    dead=A.Call(UnitIsDeadOrGhost,"pet")
    if type(dead)~="boolean" then return nil,"pet life state unreadable" end
    if not dead then return nil,"living pet present" end
  end
  if self:ReadinessClass()=="HUNTER" then
    if exists and dead then
      local guid=A.Call(UnitGUID,"pet")
      if not A.Text(guid) then return nil,"dead pet identity unreadable" end
      local result,why=self:ReadinessSpell("pet",982,"revive your dead pet")
      if result then result.petGUID=guid end
      return result,why
    end
    -- Stable records establish an assigned pet, not its absent life state.
    -- Never infer Call versus Revive from UnitExists(false) or a stale pet record.
    local assigned=A.Call(C_StableInfo and C_StableInfo.GetStablePetInfo,1)
    if type(assigned)~="table" or not A.Number(assigned.petNumber) or assigned.petNumber<=0 then
      return nil,"no verified current Hunter pet; call/revive manually"
    end
    if not A.Known(883) and not A.Known(982) then return nil,"pet recovery not learned" end
    return action("pet",0,"Pet missing",A.Call(C_Spell and C_Spell.GetSpellTexture,883),
      "Call or revive your pet manually; its absent life state is not verifiable.",true)
  end
  local auras=self:GetAuras("player",false)
  if not auras then return nil,"intentional petless state unreadable" end
  local id=self.db.helperDemon
  local pact=A.Known(DEMONIC_PACT) or A.Call(IsPlayerSpell,DEMONIC_PACT)==true
  for _,aura in ipairs(auras) do
    if A.Number(aura.spellId) and sacrifice[aura.spellId] then
      if not pact or not demonIDs[id] or not A.Known(id) or sacrifice[aura.spellId][id] then
        if A.Number(aura.expirationTime) and aura.expirationTime>GetTime() then self:ConsiderWake(aura.expirationTime-GetTime()+.1) end
        return nil,"Demonic Sacrifice active"
      end
    end
  end
  for _,entry in ipairs(self:ReadinessDemons(true)) do
    if entry.id==id then return self:ReadinessSpell("pet",id,"summon your preferred demon while no living pet is present") end
  end
  return action("pet",0,"Choose a demon",136218,
    "Select a learned summon under Class helpers in My buffs. Any living demon satisfies this reminder.",true)
end

-- Counts do not depend on item names, cooldowns, bank stock or use charges.
-- Cache once per inventory event; recheck once more on an explicit click.
-- cache.itemID is the first carried entry of order (or of the container scan).
local function stoneInventory(self,family,set,order,label)
  self.readinessInventory=self.readinessInventory or {}
  if self.readinessInventory[family] then return self.readinessInventory[family] end
  local cache={}; self.readinessInventory[family]=cache
  if self.stats then self.stats.readinessBagScans=(self.stats.readinessBagScans or 0)+1 end
  local unknown=false
  for _,id in ipairs(order) do
    local count=A.Call(C_Item and C_Item.GetItemCount,id,false,false,false,false)
    if not A.Number(count) or count<0 then unknown=true
    elseif count>0 then cache.hasStone=true; cache.itemID=id; return cache end
  end
  if unknown then cache.reason=label.." counts unreadable"; return cache end
  local C=C_Container
  if not C or type(C.GetContainerNumSlots)~="function" or type(C.GetContainerItemID)~="function"
    or type(C.GetContainerItemInfo)~="function" or type(C.GetContainerNumFreeSlots)~="function" then
    cache.reason="bag readiness API unavailable"; return cache
  end
  local capacity=false; local capacityUnknown=false
  for _,bag in ipairs(A.CarriedBagIDs()) do
    local slots=A.Call(C.GetContainerNumSlots,bag)
    if not A.Number(slots) or slots<0 or slots>200 or (bag==0 and slots==0) then
      cache.reason="bag contents not ready"; return cache
    end
    if slots>0 then
      local ok,free,family=pcall(C.GetContainerNumFreeSlots,bag)
      if not ok or not A.Number(free) or free<0 or not A.Number(family) then capacityUnknown=true
      elseif family==0 and free>0 then capacity=true end
    end
    for slot=1,slots do
      local id,ierr=A.Call(C.GetContainerItemID,bag,slot)
      local info,err=A.Call(C.GetContainerItemInfo,bag,slot)
      if ierr or err or (id~=nil and not A.Number(id)) or (info~=nil and type(info)~="table") then
        cache.reason="carried item data unreadable"; return cache
      end
      if id~=nil or info~=nil then
        if not A.Number(id) or not info or not A.Number(info.itemID) or info.itemID~=id
          or not A.Number(info.stackCount) or info.stackCount<1 then
          cache.reason="waiting for carried item data"; return cache
        end
        if set[id] then cache.hasStone=true; cache.itemID=id; return cache end
      end
    end
  end
  cache.hasStone=false
  if capacity then cache.capacity=true
  elseif not capacityUnknown then cache.capacity=false end
  cache.reason=capacity and "no carried "..label or (capacityUnknown and "bag capacity unreadable" or "no free general-bag slot")
  return cache
end
local stoneOrder={}
for id in pairs(stones) do stoneOrder[#stoneOrder+1]=id end
table.sort(stoneOrder)
function B:HealthstoneInventory() return stoneInventory(self,"healthstone",stones,stoneOrder,"Healthstone") end
function B:SoulstoneInventory() return stoneInventory(self,"soulstone",soulstones,soulstoneOrder,"Soulstone") end
function B:WeaponStoneInventory(choice)
  local set,order={},{}
  for _,pair in ipairs(choice.items) do set[pair[1]]=pair[2]; order[#order+1]=pair[1] end
  return stoneInventory(self,choice.key,set,order,choice.name)
end
-- Highest learned conjuration first. Maintain only that gem.
local manaGems={
  {spell=10054,item=8008}, -- Ruby
  {spell=10053,item=8007}, -- Citrine
  {spell=3552,item=5513}, -- Jade
  {spell=759,item=5514}, -- Agate
}
function B:ManaGemCandidate()
  for _,gem in ipairs(manaGems) do
    if A.Known(gem.spell) then
      local inventory=stoneInventory(self,"manaGem:"..gem.item,{[gem.item]=true},{gem.item},"mana gem")
      if inventory.hasStone~=false or inventory.capacity~=true then
        return nil,inventory.hasStone and "mana gem already carried" or inventory.reason
      end
      return self:ReadinessSpell("manaGem",gem.spell,"Conjure a mana gem")
    end
  end
  return nil,"no mana gem spell learned"
end

function B:HealthstoneCandidate()
  if not self:ReadinessEnabled("healthstone") then return nil,"Healthstone helper off" end
  local inventory=self:HealthstoneInventory()
  if inventory.hasStone~=false then return nil,inventory.hasStone and "Healthstone already carried" or inventory.reason end
  if inventory.capacity~=true then return nil,inventory.reason end
  for i=#creation,1,-1 do
    local entry=creation[i]
    if A.Known(entry[1]) then
      local info=self:ConsumableItemInfo(entry[2])
      if not info.loaded or info.spellID~=stones[entry[2]] then return nil,"Healthstone output metadata unavailable or changed" end
      return self:ReadinessSpell("healthstone",entry[1],"create a personal Healthstone; this button never consumes one")
    end
  end
  return nil,"Create Healthstone not learned"
end

-- Units checked for an existing Soulstone: you, then party or raid members.
local function soulstoneUnits()
  local units={"player"}
  local raid=A.Call(IsInRaid)
  if raid~=true and raid~=false then return nil,"group state unreadable" end
  if raid then
    local n=A.Call(GetNumGroupMembers)
    if not A.Number(n) or n<1 or n>40 or n~=math.floor(n) then return nil,"raid roster unreadable" end
    for i=1,n do
      local unit="raid"..i
      if A.Call(UnitExists,unit)~=true then return nil,"raid roster incomplete" end
      local selfUnit=A.Call(UnitIsUnit,unit,"player")
      if selfUnit~=true and selfUnit~=false then return nil,"raid identity unreadable" end
      if not selfUnit then units[#units+1]=unit end
    end
  else
    local n=A.Call(GetNumSubgroupMembers)
    if not A.Number(n) or n<0 or n>4 or n~=math.floor(n) then return nil,"party roster unreadable" end
    for i=1,n do
      local unit="party"..i
      if A.Call(UnitExists,unit)~=true then return nil,"party roster incomplete" end
      units[#units+1]=unit
    end
  end
  return units
end
local function itemInRange(itemID,unit)
  local fn=(C_Item and C_Item.IsItemInRange) or IsItemInRange
  local value=A.Call(fn,itemID,unit)
  if value==true or value==1 then return true end
  if value==false or value==0 then return false end
  return nil
end
local function unitRole(unit)
  if type(UnitGroupRolesAssigned)~="function" then return nil end
  local role=A.Call(UnitGroupRolesAssigned,unit)
  return A.Text(role) and role~="NONE" and role or nil
end
-- Party only. First member with the Healer group role (group order). Class is
-- never used: without a Healer role, assign a player or the stone goes to you.
-- Only verified, visible, in-range living players qualify.
local function stoneEligible(unit,itemID)
  return A.Call(UnitIsPlayer,unit)==true and A.Call(UnitIsConnected,unit)==true
    and A.Call(UnitIsDeadOrGhost,unit)==false and A.Call(UnitCanAssist,"player",unit)==true
    and (type(UnitIsVisible)~="function" or A.Call(UnitIsVisible,unit)==true)
    and itemInRange(itemID,unit)==true
end
function B:SoulstoneHealer(itemID,units)
  local found=false
  for _,unit in ipairs(units) do
    if unit~="player" and unitRole(unit)=="HEALER" then
      found=true
      if stoneEligible(unit,itemID) then return unit,true end
    end
  end
  return nil,found
end
-- Forever's second UnitName return is a surname, not a realm. Use the client
-- separator for regional names; retain Name-Realm on clients without that system.
local function unitFullName(unit)
  local ok,name,realm=pcall(UnitName,unit)
  if not ok or not A.Text(name) then return nil end
  if type(RegionalUniqueNamesEnabled)=="function" then
    local regional=A.Call(RegionalUniqueNamesEnabled)
    if regional~=true and regional~=false then return nil end
    if regional then
      if not A.Text(realm) or realm=="" then return nil end
      local separator=Constants and Constants.CharacterNameSeparatorConsts and Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR
      if not A.Text(separator) then return nil end
      return name..separator..realm,nil
    end
  end
  return name,(A.Text(realm) and realm~="" and realm or nil)
end
local function validAssignedPlayerGUID(value)
  return A.Text(value) and #value<=128 and value:match("^Player%-")~=nil and not value:find("[%c|]")
end
function B:SoulstoneAssignedUnit(itemID,units)
  local wanted=self.db.soulstoneAssigned
  local guid=self.db.soulstoneAssignedGUID
  if validAssignedPlayerGUID(guid) then
    -- Exact identity wins: never fall back to a same-named different player.
    for _,unit in ipairs(units) do
      if unit~="player" and A.Call(UnitGUID,unit)==guid then
        if stoneEligible(unit,itemID) then return unit end
        return nil,self:Text("%s is dead, offline or out of range",(A.Text(wanted) and wanted~="" and wanted or self:Text("assigned player")))
      end
    end
    return nil,self:Text("%s is not in your group",(A.Text(wanted) and wanted~="" and wanted or self:Text("assigned player")))
  end
  if not A.Text(wanted) or wanted=="" then return nil,self:Text("no assigned player") end
  local wantName,wantRealm=wanted:lower():match("^([^%-]+)%-?(.*)$")
  local matched
  for _,unit in ipairs(units) do
    if unit~="player" then
      local name,realm=unitFullName(unit)
      if name and name:lower()==wantName and (wantRealm=="" or (realm or ""):lower()==wantRealm) then
        if matched then return nil,self:Text("assigned player name is ambiguous") end
        matched=unit
      end
    end
  end
  if matched then
    if stoneEligible(matched,itemID) then return matched end
    return nil,self:Text("%s is dead, offline or out of range",wanted)
  end
  return nil,self:Text("%s is not in your group",wanted)
end
function B:SetSoulstoneAssignedFromTarget()
  if A.Call(UnitExists,"target")~=true or A.Call(UnitIsPlayer,"target")~=true or A.Call(UnitCanAssist,"player","target")~=true
    or A.Call(UnitIsUnit,"target","player")==true then return false end
  if A.Combat() then return false end
  local guid=A.Call(UnitGUID,"target")
  if not validAssignedPlayerGUID(guid) then return false end
  -- Display text only; a GUID-backed assignment never resolves through this string.
  local name,realm=unitFullName("target")
  local display
  if name then display=realm and (name.."-"..realm) or name
  else
    local ok,first,surname=pcall(UnitName,"target")
    if not ok or not A.Text(first) or first=="" then return false end
    display=(A.Text(surname) and surname~="") and (first.." "..surname) or first
  end
  if #display>64 or display:find("[%c|]") then return false end
  self.db.soulstoneAssigned=display
  self.db.soulstoneAssignedGUID=guid
  return true
end
-- Party: Healer (default; falls back to you), Me, or Assigned player. An assigned
-- player never falls back: when they are unavailable no target is returned, with the reason.
function B:SoulstoneTarget(itemID,units)
  local mode=self.db.soulstoneParty
  if mode=="self" then return "player" end
  if mode=="assigned" then return self:SoulstoneAssignedUnit(itemID,units) end
  local healer,found=self:SoulstoneHealer(itemID,units)
  if healer then return healer end
  if found then return nil,self:Text("%s is dead, offline or out of range",self:Text("Healer")) end
  return "player"
end
-- mineOnly (raids): only a Soulstone you cast counts; other Warlocks keep their own.
function B:SoulstoneCoverage(units,mineOnly)
  for _,unit in ipairs(units) do
    local auras=self:GetAuras(unit,false)
    if not auras then return nil,(unit=="player" and "your" or unit).." auras unreadable" end
    for _,aura in ipairs(auras) do
      if A.Number(aura.spellId) and soulAuras[aura.spellId] then
        local mine=true
        if mineOnly then
          if A.Text(aura.sourceUnit) then
            mine=A.Call(UnitIsUnit,aura.sourceUnit,"player")
            if (mine~=true and mine~=false) or (mine==false and A.Call(UnitExists,aura.sourceUnit)~=true) then
              return nil,"Soulstone ownership unreadable"
            end
          else
            -- No caster unit on the aura: fall back to the caster GUID, failing closed if either GUID is unreadable.
            local owner=self.AuraCasterGUID and self:AuraCasterGUID(unit,aura)
            local own=A.Call(UnitGUID,"player")
            if not A.Text(owner) or not A.Text(own) then return nil,"Soulstone ownership unreadable" end
            mine=(owner==own)
          end
        end
        if mine then
          if A.Number(aura.expirationTime) and aura.expirationTime>GetTime() then self:ConsiderWake(aura.expirationTime-GetTime()+.1) end
          return true,"Soulstone active on "..(A.Call(UnitName,unit) or unit)
        end
      end
    end
  end
  return false
end
function B:SoulstoneCandidate()
  if not self:ReadinessEnabled("soulstone") then return nil,"Soulstone helper off" end
  local units,rosterReason=soulstoneUnits()
  if not units then return nil,rosterReason end
  local raid=A.Call(IsInRaid)==true
  local covered,why=self:SoulstoneCoverage(units,raid)
  if covered~=false then return nil,why end
  local inventory=self:SoulstoneInventory()
  if inventory.hasStone==nil then return nil,inventory.reason end
  if inventory.hasStone==false then
    if inventory.capacity~=true then return nil,inventory.reason end
    for i=#soulCreation,1,-1 do
      local entry=soulCreation[i]
      if A.Known(entry[1]) then
        local info=self:ConsumableItemInfo(entry[2])
        if not info.loaded or info.spellID~=soulstones[entry[2]] then return nil,"Soulstone output metadata unavailable or changed" end
        return self:ReadinessSpell("soulstone",entry[1],"create a Soulstone; BuffTap then offers to place it")
      end
    end
    return nil,"Create Soulstone not learned"
  end
  local itemID=inventory.itemID
  local info=self:ConsumableItemInfo(itemID)
  if not info.loaded or info.spellID~=soulstones[itemID] then return nil,"Soulstone item metadata unavailable or changed" end
  local fn=C_Item and C_Item.GetItemCooldown
  if type(fn)~="function" then return nil,"Soulstone cooldown API unavailable" end
  local ok,start,duration,enabled=pcall(fn,itemID)
  if not ok or not A.Number(start) or not A.Number(duration) or not A.Public(enabled) or (enabled~=true and enabled~=1) then return nil,"Soulstone cooldown unreadable" end
  if duration>0 and start+duration>GetTime() then self:ConsiderWake(start+duration-GetTime()+.05); return nil,"Soulstone on cooldown" end
  if A.Call(C_Item and C_Item.IsUsableItem,itemID)~=true then return nil,"Soulstone not usable" end
  local target
  if raid then
    -- Raids assign Soulstones deliberately: only an assigned player, never a guess.
    local why
    if self.db.soulstoneRaid=="assigned" then target,why=self:SoulstoneAssignedUnit(itemID,units) end
    if not target then
      local result=action("soulstone",0,self:Text("Soulstone not placed"),info.texture,
        why and self:Text("Raid: place your Soulstone on your assigned target (%s).",why) or self:Text("Raid: place your Soulstone on your assigned target."),true)
      result.targetName="Soulstone • raid"
      return result
    end
  else
    local why
    target,why=self:SoulstoneTarget(itemID,units)
    if not target then
      local result=action("soulstone",0,self:Text("Soulstone not placed"),info.texture,
        self:Text("Your assigned Soulstone player is unavailable (%s). BuffTap will not use it on someone else.",tostring(why or self:Text("not eligible"))),true)
      result.targetName="Soulstone • assigned"
      return result
    end
  end
  local name=A.Call(UnitName,target) or target
  local result=action("soulstone",soulstones[itemID],info.name,info.texture,"place a Soulstone on "..(target=="player" and "yourself" or name))
  result.secureType="item"; result.itemID=itemID; result.itemToken="item:"..itemID
  result.target=target; result.targetGUID=A.Call(UnitGUID,target)
  result.targetName=target=="player" and "Soulstone • self" or "Soulstone • "..name
  return result
end
-- Create the preferred Firestone/Spellstone when the main hand needs it and
-- none is carried. Applying the created stone stays with the weapon reminder.
function B:WeaponStoneCandidate()
  if not self:ReadinessEnabled("weaponstone") then return nil,"no Warlock stone preference" end
  local choice=self:WeaponPreference("main")
  if self:CoatingWeaponMatches(16,choice)~=true then return nil,"main-hand weapon cannot take "..choice.name end
  local state=self:WeaponCoatingState(16)
  if state.unknownImbue then return nil,"unrecognized imbue active" end
  if not self:WeaponNeed(state,choice) then return nil,choice.name.." not needed" end
  local inventory=self:WeaponStoneInventory(choice)
  if inventory.hasStone~=false then return nil,inventory.hasStone and choice.name.." carried" or inventory.reason end
  if inventory.capacity~=true then return nil,inventory.reason end
  local spellFor={}
  for _,pair in ipairs(choice.items) do spellFor[pair[1]]=pair[2] end
  local ranks=stoneCreation[choice.key]
  for i=#ranks,1,-1 do
    local entry=ranks[i]
    if A.Known(entry[1]) then
      local info=self:ConsumableItemInfo(entry[2])
      if not info.loaded or info.spellID~=spellFor[entry[2]] then return nil,choice.name.." output metadata unavailable or changed" end
      return self:ReadinessSpell("weaponstone",entry[1],"create a "..choice.name.."; BuffTap then offers to apply it")
    end
  end
  return nil,"Create "..choice.name.." not learned"
end
-- Oath is maintained on exactly one explicitly assigned GUID, never a group loop.
local OATH=1328548
function B:SetOathAssignedFromTarget()
  return self:SetOathAssigned("target")
end
function B:SetOathAssigned(unit)
  if A.Combat() or self:ReadinessClass()~="PALADIN" then return false end
  if unit~="player" then
    if unit~="target" or A.Call(UnitExists,unit)~=true or A.Call(UnitIsPlayer,unit)~=true
      or A.Call(UnitCanAssist,"player",unit)~=true then return false end
  end
  local guid=A.Call(UnitGUID,unit)
  local name=A.Call(GetUnitName,unit,true) or A.Call(UnitName,unit)
  if not validAssignedPlayerGUID(guid) or not A.Text(name) or #name>128 or name:find("[%c|]") then return false end
  self.db.oathAssigned={guid=guid,name=name}; self.readinessPending=nil
  self:InvalidateAura(); self:RequestRefresh("Oath assignment",0); return true
end
function B:OathAssignedUnit()
  local wanted=self.db.oathAssigned
  if type(wanted)~="table" or not validAssignedPlayerGUID(wanted.guid) then return nil,"no Oath recipient assigned" end
  if A.Call(UnitGUID,"player")==wanted.guid then return "player" end
  local units,why=soulstoneUnits()
  if not units then return nil,why end
  for i=2,#units do
    local unit=units[i]
    if A.Call(UnitGUID,unit)==wanted.guid then return unit end
  end
  return nil,"assigned Oath recipient is not in your group"
end
function B:OathCandidate()
  if not self:ReadinessEnabled("oath") then return nil,"Oath helper off" end
  if not A.Known(OATH) or A.Call(C_Spell and C_Spell.IsSpellPassive,OATH)~=false then return nil,"Oath of Light not learned" end
  local target,why=self:OathAssignedUnit()
  if not target then return nil,why end
  local mine=A.Call(UnitGUID,"player")
  if not A.Text(mine) then return nil,"your identity is unreadable" end
  local auras,err=self:GetAuras(target,false)
  if not auras then return nil,err or "Oath recipient auras unreadable" end
  for _,aura in ipairs(auras) do
    if aura.spellId==OATH then
      local owner=A.Text(aura.sourceUnit) and A.Call(UnitGUID,aura.sourceUnit) or nil
      if not A.Text(owner) then owner=self:AuraCasterGUID(target,aura) end
      if not A.Text(owner) then return nil,"Oath ownership unreadable" end
      -- Preserve another paladin's Oath until coexistence is verified in-game.
      if owner~=mine then return nil,"another paladin's Oath is active; preserved" end
      if not A.Number(aura.expirationTime) or aura.expirationTime==0 then return nil,"your Oath is active" end
      local remaining=aura.expirationTime-GetTime()
      if remaining>30 then self:ConsiderWake(remaining-30); return nil,"your Oath is active" end
    end
  end
  local result,reason=self:ReadinessSpell("oath",OATH,"maintain Oath of Light on your assigned recipient")
  if not result then return nil,reason end
  result.target=target; result.targetGUID=A.Call(UnitGUID,target)
  result.targetName=A.Call(UnitName,target) or self.db.oathAssigned.name
  return result
end
local watchedUnit=B.IsWatchedUnit
function B:IsWatchedUnit(unit)
  local wanted=self.db and self.db.oathAssigned
  if self:ReadinessEnabled("oath") and A.Text(unit) and type(wanted)=="table" and A.Text(wanted.guid)
    and A.Call(UnitGUID,unit)==wanted.guid then return true end
  return watchedUnit(self,unit)
end

function B:ReadinessCandidate(key)
  if not self:ReadinessEnabled(key) then return nil,"helper off" end
  self:ExpireReadiness()
  local allowed,why=self:ReadinessContext()
  if not allowed then return nil,why end
  if self.readinessPending and self.readinessPending.key==key then return nil,"waiting for readiness cast/inventory update" end
  if key=="oath" then return self:OathCandidate() end
  if key=="pet" then return self:PetReadinessCandidate() end
  if key=="healthstone" then return self:HealthstoneCandidate() end
  if key=="manaGem" then return self:ManaGemCandidate() end
  if key=="soulstone" then return self:SoulstoneCandidate() end
  if key=="weaponstone" then
    if self:BGSelfMode() then
      local pause=self:CategoryRestingPause("weapons")
      if pause then return nil,pause end
    end
    return self:WeaponStoneCandidate()
  end
  return nil,"unknown readiness family"
end
function B:ReadinessStillNeeded(previous)
  local current,why=self:ReadinessCandidate(previous.key)
  if not current then return false,why end
  if current.id~=previous.id or current.manual~=previous.manual or current.petGUID~=previous.petGUID
    or current.itemID~=previous.itemID or current.target~=previous.target or current.targetGUID~=previous.targetGUID then return false,"readiness choice changed" end
  if self:HelperSuppressed(previous) then return false,"readiness dismissed" end
  if current.manual then return true end
  if previous.key=="oath" then return true end
  -- All supported recovery/creation spells are cast-time spells. Never arm them
  -- while moving or when movement/resource state cannot be checked.
  local speed=A.Call(GetUnitSpeed,"player")
  if not A.Number(speed) or speed~=0 then return false,"moving or movement unreadable" end
  if shardSpells[current.id] then
    local shards=A.Call(C_Item and C_Item.GetItemCount,6265,false,false,false,false)
    if not A.Number(shards) or shards<1 then self.powerBlocked=true; return false,"Soul Shard unavailable" end
  end
  return true
end
local readinessOrder={"pet","healthstone","soulstone","weaponstone","oath","manaGem"}
function B:SelectReadiness(onlyKey)
  local manual
  for _,key in ipairs(onlyKey and {onlyKey} or readinessOrder) do
    if self:ReadinessEnabled(key) then
      local ok,result,why=pcall(function()
        local candidate,reason=self:ReadinessCandidate(key)
        if candidate and not self:HelperSuppressed(candidate) then
          local valid,fail=self:Validate(candidate)
          if valid then return candidate end
          reason=fail
        end
        return nil,reason
      end)
      if not ok then result=nil; why="readiness API unavailable" end
      self.readinessStatus=key..": "..(why or (result and result.reason) or "dismissed")
      self:AddDiag(self.readinessStatus)
      if result then
        result.selectedAt=GetTime()
        if not result.manual then return result end
        manual=manual or result
      end
    end
  end
  return manual
end

function B:AfterReadinessClick(action,down)
  if down==false or action.manual or not self:ReadinessEnabled(action.key) then return end
  if self.readinessPending then return end
  self.readinessPending={key=action.key,id=action.id,untilAt=GetTime()+1}
  self:ScheduleReadinessWake()
end
function B:ReadinessEvent(event,unit,castGUID,spellID)
  local pets=self:ReadinessEnabled("pet"); local hs=self:ReadinessEnabled("healthstone") or self:ReadinessEnabled("soulstone") or self:ReadinessEnabled("weaponstone")
  if not pets and not hs and not self:ReadinessEnabled("oath") and not self:ReadinessEnabled("manaGem") then return extraEvents[event] end
  if event=="PLAYER_REGEN_DISABLED" then self.readinessPending=nil; self:CancelReadinessWake(); return end
  if event=="PLAYER_REGEN_ENABLED" then self:ExpireReadiness() end
  if event=="PLAYER_ENTERING_WORLD" or event=="ZONE_CHANGED_NEW_AREA" then
    self.readinessInventory=nil; self.readinessPending=nil
    if pets and not self.readinessSettleUntil then self.readinessSettleUntil=GetTime()+SETTLE end
    self.readinessMounted=A.Call(IsMounted); self:ScheduleReadinessWake()
  elseif event=="PLAYER_MOUNT_DISPLAY_CHANGED" then
    local mounted=A.Call(IsMounted)
    if pets and mounted==false and self.readinessMounted==true then self.readinessSettleUntil=GetTime()+SETTLE end
    self.readinessMounted=mounted; self:ScheduleReadinessWake()
  elseif event=="BAG_UPDATE_DELAYED" then
    self.readinessInventory=nil
    if not A.Combat() then self:RequestRefresh("readiness inventory",.15) end
  elseif event=="ITEM_DATA_LOAD_RESULT" then
    if hs and A.Number(unit) and (stones[unit] or soulstones[unit] or weaponStoneItems[unit]) and self.itemRequests and self.itemRequests[unit] then
      self.readinessInventory=nil
      if not A.Combat() then self:RequestRefresh("readiness item metadata",.15) end
    end
  end
  if event=="UNIT_PET" and unit~="player" then return true end
  if event=="UNIT_FLAGS" and unit~="pet" then return true end
  if (event=="UNIT_ENTERED_VEHICLE" or event=="UNIT_EXITED_VEHICLE") and unit~="player" then return true end
  if event=="UNIT_EXITED_VEHICLE" or event=="PLAYER_UNGHOST" then
    if pets then self.readinessSettleUntil=GetTime()+SETTLE; self:ScheduleReadinessWake() end
  end
  local castEvent=event:match("^UNIT_SPELLCAST_")
  if castEvent and unit~="player" then return extraEvents[event] end
  local pending=self.readinessPending
  if castEvent and pending and A.Number(spellID) and spellID==pending.id then
    local same=not pending.castGUID or (A.Text(castGUID) and castGUID==pending.castGUID)
    if same then
      if event=="UNIT_SPELLCAST_START" or event=="UNIT_SPELLCAST_DELAYED" then
        if A.Text(castGUID) then pending.castGUID=castGUID end
        -- A bounded fallback covers the verified 3s creation / 10s summon cast.
        pending.untilAt=GetTime()+15
      elseif event=="UNIT_SPELLCAST_SUCCEEDED" then
        pending.untilAt=GetTime()+SETTLE; pending.succeeded=true; self.readinessInventory=nil
      elseif event=="UNIT_SPELLCAST_FAILED" or event=="UNIT_SPELLCAST_INTERRUPTED" then self.readinessPending=nil end
      self:ScheduleReadinessWake()
    end
  end
  if extraEvents[event] then
    if not A.Combat() then
      -- Clear stale prepared spells immediately for start/movement/pet events.
      if self.action and self.action.source=="readiness" then self:Commit(nil,"readiness state changed") end
      self:RequestRefresh("class readiness event",.05)
    end
    return true
  end
end
function B:ReadinessSummary()
  if not self:AnyReadinessEnabled() then return "Class readiness: off" end
  return "Class readiness: "..(self.readinessStatus or "enabled; ordinary buffs take priority")
end
