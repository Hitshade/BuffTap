-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
-- Cleanse: offer the right removal spell for a poison, curse, disease or magic effect on you,
-- your group, your friendly target or (optionally) Nearby players. Out of combat only, like
-- buffs: BuffTap prepares the spell and the player still clicks or presses the key.
-- A due cleanse comes before buffs.
local _,B=...
local A=B.API
local L=function(...) return B:Text(...) end

B.CleanseTypes={"Magic","Curse","Poison","Disease"}
B.CleanseColors={Magic={.2,.6,1},Curse={.6,0,1},Poison={0,.6,0},Disease={.6,.4,0}}

-- Removal spells by class and type, best first. "abolish" entries remove over time.
local SPELLS={
  DRUID={Curse={{2782}},Poison={{2893,abolish=true},{8946}}},
  MAGE={Curse={{475}}},
  PRIEST={Magic={{988},{527}},Disease={{552,abolish=true},{528}}},
  PALADIN={Poison={{4987},{1152}},Disease={{4987},{1152}},Magic={{4987}}},
  SHAMAN={Poison={{526}},Disease={{2870}}},
}
local ABOLISH_AURAS={[2893]="Poison",[552]="Disease"}
-- Debuffs never offered: removing them hurts, or they are part of an encounter.
B.CleanseBuiltInNever={
  [28169]={name="Mutating Injection",note="Built in: explodes when removed"},
}

local function known(id)
  return A.Known(id) or A.Call(IsPlayerSpell,id)==true
end
local function spellInfo(id)
  local name=A.Call(C_Spell and C_Spell.GetSpellName,id)
  if not A.Text(name) then local ok,n=pcall(GetSpellInfo,id); name=ok and A.Text(n) and n or nil end
  if not name then return nil end
  return name,A.Call(C_Spell and C_Spell.GetSpellTexture,id)
end

-- Which types this character can remove right now, with the spells for each.
function B:CleanseAbilities()
  local class=A.Class("player"); local out={}
  for type,list in pairs(SPELLS[class] or {}) do
    for _,spec in ipairs(list) do
      if known(spec[1]) then out[type]=out[type] or {}; out[type][#out[type]+1]=spec end
    end
  end
  return out
end
-- Every dispel type a removal spell can take off the recipient (Cleanse and Purify cover several).
function B:CleanseRemovalTypes(id)
  local out={}
  for kind,list in pairs(SPELLS[A.Class("player")] or {}) do
    for _,spec in ipairs(list) do if spec[1]==id then out[kind]=true end end
  end
  return out
end
function B:CleanseClassSpells(type)
  return SPELLS[A.Class("player")] and SPELLS[A.Class("player")][type]
end
function B:CanCleanseAnything()
  return SPELLS[A.Class("player")]~=nil
end

-- Never-cleanse list shared by every character (account-wide).
function B:CleanseNeverList()
  local global=self.profileDB and self.profileDB.global
  if not global then self.cleanseNeverSession=self.cleanseNeverSession or {}; return self.cleanseNeverSession end
  if type(global.cleanseNever)~="table" then global.cleanseNever={} end
  return global.cleanseNever
end
-- Icons for list entries (remembered when a debuff is added from a reminder) and built-in
-- entries the player chose to allow anyway. Both account-wide, like the list.
local function globalTable(self,key)
  local global=self.profileDB and self.profileDB.global
  if not global then self.cleanseSession=self.cleanseSession or {}; self.cleanseSession[key]=self.cleanseSession[key] or {}; return self.cleanseSession[key] end
  if type(global[key])~="table" then global[key]={} end
  return global[key]
end
function B:CleanseNeverIcons() return globalTable(self,"cleanseNeverIcons") end
function B:CleanseNeverIDs() return globalTable(self,"cleanseNeverIDs") end
function B:CleanseBuiltInAllowed() return globalTable(self,"cleanseBuiltInAllowed") end
function B:SetCleanseNever(name,blocked,icon,id)
  if A.Combat() then return end
  if not A.Text(name) then return end
  name=name:match("^%s*(.-)%s*$"); if name=="" then return end
  local key=name:lower()
  -- Leftovers from a damaged or edited profile must not attach themselves to a new entry.
  if blocked and self:CleanseNeverList()[key]==nil then self:CleanseNeverIcons()[key]=nil; self:CleanseNeverIDs()[key]=nil end
  self:CleanseNeverList()[key]=blocked and name or nil
  if blocked and (A.Number(icon) or A.Text(icon)) then self:CleanseNeverIcons()[key]=icon
  elseif not blocked then self:CleanseNeverIcons()[key]=nil end
  -- The spell is only kept to show the game's description in the list. Matching is still by name.
  if blocked and A.Number(id) then self:CleanseNeverIDs()[key]=id
  elseif not blocked then self:CleanseNeverIDs()[key]=nil end
  self:RequestRefresh("never cleanse changed",0)
end
-- Everything the player added. Built-in entries stay as they are.
function B:ClearCleanseNever()
  if A.Combat() then return end
  for _,list in ipairs({self:CleanseNeverList(),self:CleanseNeverIcons(),self:CleanseNeverIDs()}) do for key in pairs(list) do list[key]=nil end end
  self:RequestRefresh("never cleanse changed",0)
end
function B:SetCleanseBuiltInAllowed(id,allowed)
  if A.Combat() then return end
  if not B.CleanseBuiltInNever[id] then return end
  self:CleanseBuiltInAllowed()[id]=allowed and true or nil
  self:RequestRefresh("never cleanse changed",0)
end
local function neverOffer(self,debuff)
  if debuff.spellId and B.CleanseBuiltInNever[debuff.spellId] and not self:CleanseBuiltInAllowed()[debuff.spellId] then return true end
  local list=self:CleanseNeverList()
  return debuff.name and list[debuff.name:lower()]~=nil
end

-- Debuffs on a unit, with dispel type, stacks and time left.
-- An unreadable record marks the list incomplete: a hidden protected debuff could be behind it.
local function debuffs(unit)
  if C_Secrets and type(C_Secrets.ShouldAurasBeSecret)=="function" and A.Call(C_Secrets.ShouldAurasBeSecret)~=false then return {} end
  local out={}
  for i=1,40 do
    local name,icon,count,kind,duration,expires,spellId,instance
    if C_UnitAuras and type(C_UnitAuras.GetAuraDataByIndex)=="function" then
      local ok,data=pcall(C_UnitAuras.GetAuraDataByIndex,unit,i,"HARMFUL")
      if not ok or not A.Public(data) then out.incomplete=true; break end
      if data==nil then break end
      if type(data)~="table" then out.incomplete=true; break end
      instance=A.Number(data.auraInstanceID) and data.auraInstanceID>0 and data.auraInstanceID or nil
      name,icon,count,kind,duration,expires,spellId=data.name,data.icon,data.applications,data.dispelName,data.duration,data.expirationTime,data.spellId
    elseif type(UnitDebuff)=="function" then
      local ok,n,ic,c,k,d,e,_,_,_,id=pcall(UnitDebuff,unit,i)
      if not ok or not A.Public(n) then out.incomplete=true; break end
      if n==nil then break end
      name,icon,count,kind,duration,expires,spellId=n,ic,c,k,d,e,id
    else break end
    -- A restricted type or spell ID could conceal an aura protected by Never cleanse.
    -- A public nil type is valid for an effect with no dispel category.
    if not A.Text(name) or not A.Public(kind) or not A.Public(spellId) then out.incomplete=true; break end
    out[#out+1]={name=name,icon=(A.Number(icon) or A.Text(icon)) and icon or nil,stacks=A.Number(count) and count or 0,type=A.Text(kind) and kind or nil,
      instance=instance,duration=A.Number(duration) and duration or 0,expires=A.Number(expires) and expires or 0,spellId=A.Number(spellId) and spellId or nil}
  end
  return out
end
local function activeAbolish(unit)
  if C_Secrets and type(C_Secrets.ShouldAurasBeSecret)=="function" and A.Call(C_Secrets.ShouldAurasBeSecret)~=false then return nil end
  local active={}
  for i=1,255 do
    if C_UnitAuras and type(C_UnitAuras.GetAuraDataByIndex)=="function" then
      local ok,data=pcall(C_UnitAuras.GetAuraDataByIndex,unit,i,"HELPFUL")
      if not ok then return nil end
      if not A.Public(data) then return nil end
      if data==nil then break end
      if type(data)~="table" then return nil end
      if not A.Public(data.spellId) then return nil end
      local kind=A.Number(data.spellId) and ABOLISH_AURAS[data.spellId]
      if kind then active[kind]=true end
    elseif type(UnitBuff)=="function" then
      local ok,n,_,_,_,_,_,_,_,_,id=pcall(UnitBuff,unit,i)
      if not ok then return nil end
      if not A.Public(n) or not A.Public(id) then return nil end
      if n==nil then break end
      local kind=A.Number(id) and ABOLISH_AURAS[id]
      if kind then active[kind]=true end
    else break end
  end
  return active
end
B.CleanseDebuffs=debuffs

local function pvpUnsafe(self,unit)
  if unit=="player" or not self.PvPGuardActive or not self:PvPGuardActive() then return false end
  local pvp,ffa=A.Call(UnitIsPVP,unit),A.Call(UnitIsPVPFreeForAll,unit)
  return pvp~=false or ffa~=false
end

-- Abolish has the same base cost as its Cure counterpart in Forever and
-- includes an immediate removal. The abilities list contains learned spells;
-- use Cure only when Abolish has not been learned. Keep the old argument for
-- compatibility with callers; stacks/duration no longer affect this choice.
-- The best removal spell that cannot also take off a protected ("Never cleanse") debuff:
-- the client chooses which effect a cast removes, so the spell, not the aura, is vetoed.
function B:CleanseSpellFor(debuff,sameType,abilities,protected)
  local specs=abilities[debuff.type]; if not specs or not specs[1] then return nil end
  for _,spec in ipairs(specs) do
    local safe=true
    if protected and next(protected) then
      for kind in pairs(self:CleanseRemovalTypes(spec[1])) do if protected[kind] then safe=false; break end end
    end
    if safe then return spec[1],spec.abolish==true end
  end
  return nil
end

local function usable(id)
  if A.SpellUsable(id)~=true then return false end
  local cd=A.Call(C_Spell and C_Spell.GetSpellCooldown,id)
  if type(cd)~="table" or not A.Public(cd.isEnabled) or cd.isEnabled~=true
    or not A.Number(cd.startTime) or not A.Number(cd.duration) or cd.startTime<0 or cd.duration<0
    or not A.Public(cd.isActive) or not A.Public(cd.isOnGCD) then return false end
  local active=cd.isActive==true or cd.duration>0 and cd.startTime+cd.duration>GetTime()
  -- Do not mistake a short ability cooldown for the GCD. Maintenance waits until it ends.
  if active then
    B.cooldownBlocked=true
    if cd.duration>0 and cd.startTime+cd.duration>GetTime() then B:ConsiderWake(cd.startTime+cd.duration-GetTime()+.03) end
    return false
  end
  return cd.isActive==nil or cd.isActive==false
end

-- On-demand only: records the actual client response without relaxing action eligibility.
function B:MaintenanceProbeLines()
  local lines={}; local ids={}; local seen={}
  for _,list in pairs(self:CleanseAbilities()) do
    for _,entry in ipairs(list) do if not seen[entry[1]] then ids[#ids+1]=entry[1]; seen[entry[1]]=true end end
  end
  for _,rebirth in ipairs({false,true}) do
    local id=self:ReviveSpell(rebirth)
    if id and not seen[id] then ids[#ids+1]=id; seen[id]=true end
  end
  table.sort(ids)
  local function public(v)
    if not A.Public(v) then return "restricted" end
    if A.Number(v) or type(v)=="boolean" then return tostring(v) end
    return v==nil and "nil" or type(v)
  end
  if A.Combat() then
    lines[#lines+1]="Maintenance: checked after combat; no aura or cooldown probe performed."
  else
    for _,id in ipairs(ids) do
      local state=A.SpellUsable(id)
      local cd,err=A.Call(C_Spell and C_Spell.GetSpellCooldown,id)
      local detail=type(cd)=="table" and A.Public(cd) and
        ("enabled="..public(cd.isEnabled)..", start="..public(cd.startTime)..", duration="..public(cd.duration)..", active="..public(cd.isActive)..", GCD="..public(cd.isOnGCD))
        or (err and "call failed" or public(cd))
      lines[#lines+1]="Spell "..id..": usable="..public(state).." | cooldown="..detail.." | maintenance ready="..tostring(usable(id))
    end
    if #ids==0 then lines[#lines+1]="No learned cleanse or resurrection spells to probe." end
  end
  local bags={}
  for _,bag in ipairs(A.CarriedBagIDs()) do
    local count=A.Call(C_Container and C_Container.GetContainerNumSlots,bag)
    bags[#bags+1]=bag..":"..public(count)
  end
  lines[#lines+1]="Carried bag slots (bag:slots): "..table.concat(bags,", ")
  return lines
end

-- First thing to remove on one unit, or nil.
function B:CleanseNeed(unit,abilities)
  if A.Call(UnitExists,unit)~=true or A.Call(UnitIsDeadOrGhost,unit)~=false then return nil end
  if unit~="player" then
    if A.Call(UnitIsConnected,unit)~=true then return nil end
    if type(UnitIsVisible)=="function" and A.Call(UnitIsVisible,unit)~=true then return nil end
  end
  local list=debuffs(unit)
  if list.incomplete then self.cleanseIncomplete=unit; return nil end
  if #list==0 then return nil end
  local counts,protected={},{}
  for _,d in ipairs(list) do
    if d.type then counts[d.type]=(counts[d.type] or 0)+1 end
    -- Removal spells only take off typed effects, so an untyped protected debuff is never at risk.
    if d.type and neverOffer(self,d) then protected[d.type]=true end
  end
  local abolishChecked,abolishRunning=false,nil
  for _,d in ipairs(list) do
    local left=d.expires>0 and d.expires-GetTime() or math.huge
    if d.type and abilities[d.type] and self.db.cleanseTypes[d.type]~=false and left>0 and not neverOffer(self,d) then
      local id,abolish=self:CleanseSpellFor(d,counts[d.type],abilities,protected)
      if id and usable(id) then
        local abolishType=d.type=="Poison" or d.type=="Disease"
        if abolishType and abilities[d.type][1].abolish then
          if not abolishChecked then abolishChecked=true; abolishRunning=activeAbolish(unit) end
          -- Fail closed if helpful auras are restricted/unreadable, or skip when matching Abolish is already ticking.
          if abolishRunning and not abolishRunning[d.type] then
            return d,id,abolish
          end
        else
          return d,id,abolish
        end
      end
    end
  end
end

local function groupUnits()
  local units={}
  if A.Call(IsInRaid)==true then
    local n=A.Call(GetNumGroupMembers) or 0
    for i=1,math.min(n,40) do local u="raid"..i; if A.Call(UnitIsUnit,u,"player")~=true then units[#units+1]=u end end
  else
    local n=A.Call(GetNumSubgroupMembers) or 0
    for i=1,math.min(n,4) do units[#units+1]="party"..i end
  end
  return units
end

function B:BuildCleanseAction(unit,debuff,id,abolish,nearby)
  local name,icon=spellInfo(id)
  if not name then return nil end
  -- An external action needs one readable player ID; nil never counts as the same player.
  local guid=A.Call(UnitGUID,unit)
  if not A.Text(guid) then return nil end
  local action={id=id,spellName=name,icon=icon or debuff.icon,target=unit,known=true,secureType="spell",valid=true,
    source="cleanse",cleanse=true,dispelType=debuff.type,debuffName=debuff.name,debuffIcon=debuff.icon,debuffID=debuff.spellId,debuffInstance=debuff.instance,debuffExpires=debuff.expires,stacks=debuff.stacks,abolish=abolish,
    key="cleanse:"..debuff.type..":"..tostring(debuff.spellId or debuff.name)}
  action.name=L("Cleanse: %s",debuff.name)..(debuff.stacks>=2 and " ("..debuff.stacks..")" or "")
  action.targetName=A.Call(UnitName,unit) or unit
  action.targetGUID=guid
  action.reason="cleanse: "..debuff.type.." on "..tostring(unit)
  if nearby then action.nearby=true; action.quickTarget=true end
  return action
end

local function tryUnit(self,unit,abilities,nearby,scope)
  local debuff,id,abolish=self:CleanseNeed(unit,abilities)
  if not debuff then return nil end
  if not usable(id) then return nil end
  local action=self:BuildCleanseAction(unit,debuff,id,abolish,nearby)
  if not action then return nil end
  action.scope=scope
  if self.HelperSuppressed and self:HelperSuppressed(action) then return nil end
  local inRange=self:SpellRange(action)
  if inRange==false then
    if not nearby then
      self.cleanseRangeBlocked=self.cleanseRangeBlocked or {}
      if #self.cleanseRangeBlocked<48 then self.cleanseRangeBlocked[#self.cleanseRangeBlocked+1]=action end
    end
    return nil
  end
  if nearby and not self:PrepareNearbyCast(action) then return nil end
  return action
end

function B:SelectCleanse()
  if not self:ModuleOn("cleanse") then return nil end
  local d=self.db
  if not d or not d.enabled or d.cleanseEnabled~=true or A.Combat() then return nil,"cleanse off" end
  if A.Call(UnitIsDeadOrGhost,"player")~=false then return nil,"dead" end
  if self:ReminderPauseReason() then return nil,"paused" end
  local casting,castErr=A.Call(UnitCastingInfo,"player")
  local channeling,chanErr=A.Call(UnitChannelInfo,"player")
  if castErr or casting~=nil or chanErr or channeling~=nil then return nil,"casting" end
  local abilities=self:CleanseAbilities()
  if not next(abilities) then return nil,"no cleanse spells" end
  local action
  if d.cleanseSelf~=false then action=tryUnit(self,"player",abilities,nil,"self") end
  if not action and d.cleanseGroup~=false then
    for _,unit in ipairs(groupUnits()) do
      if A.Call(UnitCanAssist,"player",unit)==true and not pvpUnsafe(self,unit) then
        action=tryUnit(self,unit,abilities,nil,"group"); if action then break end
      end
    end
  end
  if not action and d.cleanseTarget~=false and A.Call(UnitExists,"target")==true and not self:NearbyTemporaryTarget()
    and A.Call(UnitIsUnit,"target","player")~=true and A.Call(UnitIsPlayer,"target")==true
    and A.Call(UnitCanAssist,"player","target")==true and A.Call(UnitInParty,"target")~=true and not A.Number(A.Call(UnitInRaid,"target"))
    and not pvpUnsafe(self,"target") and not (self.BlockReason and d.blacklistTargets~=false and self:BlockReason("target")) then
    action=tryUnit(self,"target",abilities,nil,"target")
  end
  if not action and d.cleanseNearby==true and d.nearbyEnabled and d.nearbyBuffing~=false and (not self.NearbyOnMainKey or self:NearbyOnMainKey()) and (not self.NearbyRunning or self:NearbyRunning()) and not self:NearbyPauseReason() and self.nearbyUnits then
    for unit in pairs(self.nearbyUnits) do
      if self:NearbyCleanseAllowed(unit) then action=tryUnit(self,unit,abilities,true,"nearby"); if action then break end end
    end
  end
  if action then action.selectedAt=GetTime(); return action,"cleanse" end
  return nil,"nothing to cleanse"
end

-- A Nearby player may be cleansed: still the same tracked player, friendly, not grouped, safe.
function B:NearbyCleanseAllowed(unit,checkedEntry)
  if not self:ModuleOn("cleanse") then return false end
  -- Match the row's eligibility even when the shared key scans for cleanses first.
  -- In particular, Target mode owns a selected nameplate and hidden plates cannot cast.
  -- NearbyActions already has a fresh entry for each row. The shared key and
  -- click validation must always check from scratch.
  local eligible=checkedEntry and checkedEntry.nearby and checkedEntry.unit==unit or self:NearbyEntry(unit,true)
  return eligible==true and A.Call(UnitIsPlayer,unit)==true and not pvpUnsafe(self,unit)
end
-- The cleanse a Nearby player needs, if any. Shown first in their Nearby row, so a cleanse the
-- keybind would cast is always visible in the window (Nearby casts never show the main icon).
function B:NearbyCleanseAction(unit,checkedEntry)
  if not self:ModuleOn("cleanse") then return nil end
  local d=self.db
  if not self:ModuleOn("nearby") or not d or not d.enabled or d.cleanseEnabled~=true or d.cleanseNearby~=true or not d.nearbyEnabled or A.Combat() then return nil end
  if A.Call(UnitIsDeadOrGhost,"player")~=false or self:NearbyPauseReason() then return nil end
  if not self:NearbyCleanseAllowed(unit,checkedEntry) then return nil end
  local abilities=self:CleanseAbilities()
  if not next(abilities) then return nil end
  local action=tryUnit(self,unit,abilities,true,"nearby")
  if action then action.ready=true; action.needState="debuff"; action.selectedAt=GetTime() end
  return action
end

-- Does the recipient still fall inside the scope this action was prepared for?
function B:CleanseScopeAllowed(action)
  local d=self.db
  local unit=action.target
  if type(unit)~="string" or A.Call(UnitExists,unit)~=true or A.Call(UnitIsDeadOrGhost,unit)~=false then return false end
  local scope=action.scope
  if scope=="self" then
    return d.cleanseSelf~=false and unit=="player"
  elseif scope=="group" then
    if d.cleanseGroup==false or not (unit:match("^party[1-4]$") or unit:match("^raid%d+$")) then return false end
    return A.Call(UnitCanAssist,"player",unit)==true and not pvpUnsafe(self,unit)
  elseif scope=="target" then
    return d.cleanseTarget~=false and unit=="target" and not self:NearbyTemporaryTarget()
      and A.Call(UnitIsPlayer,unit)==true
      and A.Call(UnitCanAssist,"player",unit)==true
      and A.Call(UnitIsUnit,unit,"player")~=true
      and A.Call(UnitInParty,unit)~=true
      and not A.Number(A.Call(UnitInRaid,unit))
      and not pvpUnsafe(self,unit)
      and not (self.BlockReason and d.blacklistTargets~=false and self:BlockReason(unit))
  elseif scope=="nearby" then
    return self:ModuleOn("nearby") and d.cleanseNearby==true and d.nearbyEnabled==true and action.nearby==true
      and self:NearbyCleanseAllowed(unit) and not self:NearbyPauseReason()
  end
  return false
end
-- The same debuff as when the action was prepared. Two missing spell IDs are never proof of identity.
local function sameDebuffAsAction(d,action)
  if not d or d.type~=action.dispelType then return false end
  if A.Number(action.debuffID) then return A.Number(d.spellId) and d.spellId==action.debuffID end
  return A.Text(action.debuffName) and A.Text(d.name) and d.name==action.debuffName
end
-- Click-time check: same player, still in scope, the same debuff is still what would be offered
-- (type and Never-cleanse settings included), spell usable and not out of range.
function B:ValidateCleanse(action)
  if not self:ModuleOn("cleanse") then return false end
  local d=self.db
  if not action or not d or not d.enabled or A.Combat() or d.cleanseEnabled~=true or self:ActionPauseReason(action) then return false end
  if not A.Text(action.targetGUID) or A.Call(UnitGUID,action.target)~=action.targetGUID then return false end
  if not self:CleanseScopeAllowed(action) then return false end
  local abilities=self:CleanseAbilities()
  if d.cleanseTypes[action.dispelType]==false or not abilities[action.dispelType] then return false end
  local current,id=self:CleanseNeed(action.target,abilities)
  if not sameDebuffAsAction(current,action) or id~=action.id then return false end
  if not usable(action.id) then return false end
  return self:SpellRange(action)~=false
end

-- Cleanses come before buffs.
local baseSelect=B.Select
-- One maintenance pick (cleanse or revive). Clears what the buff pass would have reported,
-- so status text doesn't show stale reasons.
local function maintenancePick(self,selector,source)
  local ok,action=pcall(selector,self)
  -- Keep the feature fail-closed, but never silently: diagnostics show what broke.
  if not ok then self.maintenanceErrors=self.maintenanceErrors or {}; self.maintenanceErrors[source]=(A.Public(action) and type(action)=="string" and action or "unreadable error"); return nil end
  if self.maintenanceErrors then self.maintenanceErrors[source]=nil end
  if not action then return nil end
  if source=="revive" then action.selectedAt=GetTime() end
  self.rangeBlocked=false; self.rangeBlockedActions={}; self.rangeBlockedKeys={}
  self.powerBlocked=false; self.manaFloorBlocked=nil; self.manaBlocked=false
  self.dataPending=false; self.targetDataPending=false; self.pvpBlocked=false
  return action,source
end
-- A Nearby player's cleanse comes before their buffs in the row (rows show up to four).
local baseNearbyActions=B.NearbyActions
function B:NearbyActions(entry)
  local actions=baseNearbyActions(self,entry)
  if not self:ModuleOn("cleanse") then return actions end
  local ok,cleanse=pcall(self.NearbyCleanseAction,self,entry and entry.unit,entry)
  if ok and cleanse and not (self.HelperSuppressed and self:HelperSuppressed(cleanse)) then
    table.insert(actions,1,cleanse); actions[5]=nil
  end
  return actions
end
-- Nearby players are cast on by a short targeting macro, as for buffs. Cleanse spells have one rank.
local basePrepare=B.PrepareNearbyCast
function B:PrepareNearbyCast(action)
  if not action or action.source~="cleanse" then return basePrepare(self,action) end
  self.nearbyCastError=nil
  if not self:NearbyRecipientSafe(action.target) then self.nearbyCastError=self.nearbySafetyReason; return false end
  if not A.Text(action.target) or not action.target:match("^nameplate%d+$") or not A.Text(action.spellName) then return false end
  if action.spellName:find("[%c%[%];/|]") then return false end
  local recipient=self:NearbyCastName(action)
  if not recipient then return false end
  local exists=A.Call(UnitExists,"target")
  if type(exists)~="boolean" then return false end
  local same=exists and A.Call(UnitIsUnit,action.target,"target")==true
  local cast="/cast [help,nodead] "..action.spellName
  local macro=same and cast or "/cleartarget\n/targetexact "..recipient.."\n"..cast..(exists and "\n/targetlasttarget" or "\n/cleartarget")
  if #macro>255 then return false end
  action.secureType="macro"; action.macroText=macro
  return true
end
local baseValidate=B.Validate
function B:Validate(action)
  if action and action.source=="cleanse" then return self:ValidateCleanse(action) end
  return baseValidate(self,action)
end
local function sameCleanse(a,b)
  if not a or not b or not a.cleanse or not b.cleanse or not a.targetGUID
    or a.targetGUID~=b.targetGUID or a.key~=b.key or a.stacks~=b.stacks
    or a.debuffExpires~=b.debuffExpires then return false end
  if (a.debuffExpires or 0)>0 and a.debuffExpires<=GetTime() then return false end
  if a.debuffInstance or b.debuffInstance then return a.debuffInstance==b.debuffInstance end
  -- Legacy clients have no instance ID. Don't infer identity from a spell alone.
  return (a.debuffExpires or 0)>GetTime()
end

-- Only remember an already announced self/group need across a Nearby press.
-- The normal cooldown and eligibility checks still run, including for the same spell.
function B:RememberCleanseBeforeNearby()
  if not self:ModuleOn("cleanse") then return nil end
  local current=self.action
  local prior=self.nearbyCleanseResume
  if current and current.cleanse and (current.scope=="self" or current.scope=="group") then
    self.nearbyCleanseResume=nil
    if not current.debuffInstance and sameCleanse(current,self.lastSoundedCleanse) then
      self.nearbyCleanseResume={action=current,untilTime=GetTime()+3}
    end
  elseif prior and prior.untilTime>GetTime() then
    -- Another press during the cooldown while the legacy reminder is hidden.
    prior.untilTime=GetTime()+3
  end
end

-- Target may take over a visible Nearby row before the user clicks. Remember
-- that exact offer before the target change clears the action and rebuilds rows.
function B:RememberNearbyCleanseTarget()
  if not self:ModuleOn("cleanse") then return nil end
  self.nearbyCleanseTarget=nil
  local d=self.db
  if not d or not d.cleanseEnabled or not d.cleanseTarget or not d.cleanseNearby or not d.nearbyEnabled then return end
  local guid=A.Call(UnitGUID,"target")
  if not A.Text(guid) then return end
  local function matches(a)
    return a and a.nearby and a.cleanse and a.targetGUID==guid and A.Call(UnitGUID,a.target)==guid
  end
  local action=self.action
  if not matches(action) then
    action=nil
    local f=self.nearbyFrame
    if f and f.rows and f:IsShown() then
      for _,row in ipairs(f.rows) do
        if row:IsShown() and matches(row.action) then action=row.action; break end
      end
    end
  end
  if action then self.nearbyCleanseTarget={action=action,untilTime=GetTime()+3} end
end

local function returningCleanse(self,a)
  local target=a.scope=="target"
  local field=target and "nearbyCleanseTarget" or "nearbyCleanseResume"
  local pending=self[field]
  if not pending then return false end
  if GetTime()>=pending.untilTime or not sameCleanse(a,pending.action)
    or (not target and a.scope~=pending.action.scope) then
    self[field]=nil
    return false
  end
  return true
end

-- Keep the last state of each recent instance, so alternating cleanses do
-- not replay one another. A changed stack count or duration replaces that state.
local function knownCleanse(self,a,remember)
  if not a.debuffInstance then return false end
  local recent=self.heardCleanses
  if not recent then recent={}; self.heardCleanses=recent end
  for i,old in ipairs(recent) do
    if old.targetGUID==a.targetGUID and old.debuffInstance==a.debuffInstance then
      if sameCleanse(a,old) then return true end
      table.remove(recent,i)
      break
    end
  end
  if remember then
    if #recent>=40 then table.remove(recent,1) end
    recent[#recent+1]=a
  end
  return false
end

-- A cleanse plays its own sound.
local basePlay=B.PlayAlert
function B:PlayAlert(kind,preview,previewSound,alertAction)
  if kind=="reminder" and not preview and not alertAction and self.action and self.action.source=="cleanse" then kind="cleanse" end
  local a=alertAction or self.action
  if not preview and kind=="cleanse" and a and a.cleanse then
    if a.nearby or knownCleanse(self,a,false) then return false end
    if returningCleanse(self,a) then knownCleanse(self,a,true); return false end
    local played=basePlay(self,kind,preview,previewSound,alertAction)
    if played then self.lastSoundedCleanse=a; knownCleanse(self,a,true) end
    return played
  end
  return basePlay(self,kind,preview,previewSound,alertAction)
end
-- Border in the debuff type's colour around a cleanse reminder.
local baseOverlay=B.UpdateOverlay
function B:UpdateOverlay(...)
  local result=baseOverlay(self,...)
  local b=self.button
  if b then
    local a=self.action
    local color=a and a.source=="cleanse" and self.db.cleanseBorder~=false and B.CleanseColors[a.dispelType]
    if color then
      if not b.cleanseEdge then
        b.cleanseEdge=b:CreateTexture(nil,"BACKGROUND",nil,-7)
        b.cleanseEdge:SetPoint("TOPLEFT",-3,3); b.cleanseEdge:SetPoint("BOTTOMRIGHT",3,-3)
      end
      b.cleanseEdge:SetColorTexture(color[1],color[2],color[3],1); b.cleanseEdge:Show()
    elseif b.cleanseEdge then b.cleanseEdge:Hide() end
  end
  return result
end

-- Resurrection: dead (not released) group members, then a dead friendly player you target. Out of
-- combat, never someone who already has a resurrection coming. Rebirth only when turned on.
-- Nearby can't offer it: dead players have no nameplate on Forever.
local REVIVE={
  -- Forever's normal Druid resurrection; independent of the optional Rebirth.
  DRUID={437138,1237948,1237949,1237950,1237951},
  PRIEST={2006,2010,10880,10881,20770},
  PALADIN={7328,10322,10324,20772,20773},
  SHAMAN={2008,20609,20610,20776,20777},
}
local REBIRTH={20484,20739,20742,20747,20748}
function B:ReviveSpell(rebirth)
  local list=rebirth and REBIRTH or REVIVE[A.Class("player") or ""]
  if not list then return nil end
  for i=#list,1,-1 do if A.Known(list[i]) then return list[i] end end
end
function B:CanRevive()
  return self:ReviveSpell(false)~=nil or (A.Class("player")=="DRUID" and self:ReviveSpell(true)~=nil)
end
function B:CanConfigureRevive()
  return REVIVE[A.Class("player") or ""]~=nil
end
-- True/false when the game answers; nil from a SUCCESSFUL call means no resurrection is incoming.
-- A failed or secret read stays unknown (returns nil) and keeps blocking the offer.
local function incomingResurrection(unit)
  if type(UnitHasIncomingResurrection)~="function" then return false end
  local ok,incoming=pcall(UnitHasIncomingResurrection,unit)
  if not ok or not A.Public(incoming) then return nil end
  if incoming==true then return true end
  if incoming==false or incoming==nil then return false end
  return nil
end
local function reviveTargetOk(self,unit,scope)
  if A.Call(UnitExists,unit)~=true or A.Call(UnitIsPlayer,unit)~=true then return false end
  -- An enemy or unreadable relationship never occupies the reminder, even when range is unknown.
  if A.Call(UnitCanAssist,"player",unit)~=true then return false end
  if A.Call(UnitIsDead,unit)~=true or A.Call(UnitIsGhost,unit)~=false then return false end
  if A.Call(UnitIsConnected,unit)~=true then return false end
  if type(UnitIsVisible)=="function" and A.Call(UnitIsVisible,unit)~=true then return false end
  if incomingResurrection(unit)~=false then return false end
  local checkBlock=scope~="target" or (self.db and self.db.blacklistTargets~=false)
  if checkBlock and self.BlockReason and self:BlockReason(unit) then return false end
  return not pvpUnsafe(self,unit)
end
function B:BuildReviveAction(unit,id,scope)
  local name,icon=spellInfo(id)
  if not name then return nil end
  local guid=A.Call(UnitGUID,unit)
  if not A.Text(guid) then return nil end
  local who=A.Call(UnitName,unit) or unit
  local action={id=id,spellName=name,icon=icon,target=unit,known=true,secureType="spell",valid=true,source="revive",
    key="revive:"..guid,name=name,targetName=who,targetGUID=guid,scope=scope,
    reason="revive: "..tostring(unit)}
  return action
end
local function tryRevive(self,unit,id,scope)
  if not reviveTargetOk(self,unit,scope) or not usable(id) then return nil end
  local action=self:BuildReviveAction(unit,id,scope)
  if not action then return nil end
  if self.HelperSuppressed and self:HelperSuppressed(action) then return nil end
  if self:SpellRange(action)==false then
    self.reviveRangeBlocked=self.reviveRangeBlocked or {}
    if #self.reviveRangeBlocked<48 then self.reviveRangeBlocked[#self.reviveRangeBlocked+1]=action end
    return nil
  end
  return action
end
function B:SelectRevive()
  if not self:ModuleOn("cleanse") then return nil end
  local d=self.db
  if not d or not d.enabled or d.reviveEnabled~=true or A.Combat() then return nil end
  if A.Call(UnitIsDeadOrGhost,"player")~=false or self:ReminderPauseReason() then return nil end
  local casting,castErr=A.Call(UnitCastingInfo,"player")
  local channeling,chanErr=A.Call(UnitChannelInfo,"player")
  if castErr or casting~=nil or chanErr or channeling~=nil then return nil end
  local ids={}
  local normal=self:ReviveSpell(false); if normal then ids[#ids+1]=normal end
  if d.reviveRebirth==true and A.Class("player")=="DRUID" then local r=self:ReviveSpell(true); if r then ids[#ids+1]=r end end
  if #ids==0 then return nil end
  for _,id in ipairs(ids) do
    if d.reviveGroup~=false then
      for _,unit in ipairs(groupUnits()) do local a=tryRevive(self,unit,id,"group"); if a then return a end end
    end
    if d.reviveTarget~=false and A.Call(UnitInParty,"target")~=true and not A.Number(A.Call(UnitInRaid,"target"))
      and A.Call(UnitIsUnit,"target","player")~=true then
      local a=tryRevive(self,"target",id,"target"); if a then return a end
    end
  end
end
function B:ValidateRevive(action)
  if not self:ModuleOn("cleanse") then return false end
  local d=self.db
  if not action or not d or not d.enabled or A.Combat() or d.reviveEnabled~=true or self:ReminderPauseReason() then return false end
  if self.HelperSuppressed and self:HelperSuppressed(action) then return false end
  if not A.Text(action.targetGUID) or type(action.target)~="string" or A.Call(UnitGUID,action.target)~=action.targetGUID then return false end
  if action.scope=="group" then
    if d.reviveGroup==false or not (action.target:match("^party[1-4]$") or action.target:match("^raid%d+$")) then return false end
  elseif action.scope=="target" then
    if d.reviveTarget==false or action.target~="target" or A.Call(UnitIsUnit,"target","player")==true
      or A.Call(UnitInParty,"target")==true or A.Number(A.Call(UnitInRaid,"target")) then return false end
  else return false end
  local normal=self:ReviveSpell(false)
  local rebirth=(d.reviveRebirth==true and A.Class("player")=="DRUID") and self:ReviveSpell(true) or nil
  if not A.Number(action.id) or (action.id~=normal and action.id~=rebirth) then return false end
  if not reviveTargetOk(self,action.target,action.scope) or not usable(action.id) then return false end
  return self:SpellRange(action)~=false
end
-- Revive first by default; "Cleanse before resurrection" swaps the two. Both come before ordinary buffs.
function B:Select()
  self.reviveRangeBlocked=nil; self.cleanseRangeBlocked=nil
  if not self:ModuleOn("cleanse") then return baseSelect(self) end
  self.nextWakeDelay=nil; self.cooldownBlocked=false
  local cleanseFirst=self.db and self.db.cleanseFirst==true
  local firstSelector,firstSource,secondSelector,secondSource
  if cleanseFirst then firstSelector,firstSource,secondSelector,secondSource=self.SelectCleanse,"cleanse",self.SelectRevive,"revive"
  else firstSelector,firstSource,secondSelector,secondSource=self.SelectRevive,"revive",self.SelectCleanse,"cleanse" end
  local action,source=maintenancePick(self,firstSelector,firstSource)
  if action then return action,source end
  action,source=maintenancePick(self,secondSelector,secondSource)
  if action then return action,source end
  local maintenanceWake,maintenanceBlocked=self.nextWakeDelay,self.cooldownBlocked
  local ordinary,why=baseSelect(self)
  self:ConsiderWake(maintenanceWake)
  self.cooldownBlocked=self.cooldownBlocked or maintenanceBlocked
  for _,candidate in ipairs(self.reviveRangeBlocked or {}) do self:AddRangeBlocked(candidate) end
  for _,candidate in ipairs(self.cleanseRangeBlocked or {}) do self:AddRangeBlocked(candidate) end
  return ordinary,why
end
local reviveBaseValidate=B.Validate
function B:Validate(action)
  if action and action.source=="revive" then return self:ValidateRevive(action) end
  return reviveBaseValidate(self,action)
end

-- Options: the Cleanse page (after My buffs). Built from the shared options helpers.
local function noTile() return setmetatable({edges={}},{__index=function() return function() end end}) end
local TYPE_ORDER={"Poison","Curse","Disease","Magic"}
function B:BuildCleansePage(ui,tabs,headerSwitch,section)
  local f=self.options; local T=B.OptionsTheme; local p=f.pages[tabs.Cleanse]
  if not p then return end
  if self:ModuleOn("cleanse") then
    f.cleanseEnable=ui.check(p,"Out-of-combat cleanse",0,0,function(c)
      if A.Combat() then return end
      B.db.cleanseEnabled=c:GetChecked()==true; B:RequestRefresh("cleanse toggled",0); B:UpdateCleansePage(); B:UpdateNavStatus()
    end)
    headerSwitch(f.cleanseEnable,p)
  end
  local page=p
  f.cleansePanes={}; f.cleanseViewButtons={}
  local views={{"cleansing",self:ModuleOn("cleanse") and "Cleansing" or "What to remove"}}
  if self:ModuleOn("combatcleanse") then views[2]={"combat","Combat cleansing"} end
  for i,spec in ipairs(views) do
    local key=spec[1]
    local pane=CreateFrame("Frame",nil,page); pane:SetPoint("TOPLEFT",0,key=="cleansing" and views[2] and -32 or -4); pane:SetSize(712,740); pane:Hide()
    f.cleansePanes[key]=pane
    -- Outlined segments, the same look as Party / Raid on Groups.
    local b=ui.flatButton(page,spec[2],i==1 and 12 or (self:ModuleOn("cleanse") and 120 or 222),-72,i==1 and (self:ModuleOn("cleanse") and 98 or 200) or 148,function() B:SetCleanseView(key) end); b:SetHeight(26)
    b.navStyle="segment"; f.cleanseViewButtons[key]=b; if not views[2] then b:Hide() end
  end
  p=f.cleansePanes.cleansing
  local regular=self:ModuleOn("cleanse")
  f.cleanseWhatCard=ui.card(p,12,-76,692,202)
  f.cleanseWhatTitle=ui.label(p,"What to remove",252,-90,T.fonts.Section,430); T.SectionTitle(f.cleanseWhatTitle)
  f.cleanseScene=p:CreateTexture(nil,"ARTWORK")
  local okFaction,faction=pcall(UnitFactionGroup,"player")
  f.cleanseScene:SetTexture(T.media..((okFaction and faction=="Horde") and "BannerCleanseHorde" or "BannerCleanse"))
  f.cleanseScene:SetSize(215,200); f.cleanseScene:SetPoint("TOPLEFT",13,-77)
  f.cleanseScene:SetTexCoord(0,430/512,0,400/512); f.cleanseScene.optionsDecoration=true
  f.cleanseSceneEdge=p:CreateTexture(nil,"OVERLAY"); f.cleanseSceneEdge:SetColorTexture(unpack(T.rule))
  f.cleanseSceneEdge:SetSize(1,200); f.cleanseSceneEdge:SetPoint("TOPLEFT",228,-77); f.cleanseSceneEdge.optionsDecoration=true; T.Track(f.cleanseSceneEdge,"rule")
  f.cleanseTypesAnchor=CreateFrame("Frame",nil,p); f.cleanseTypesAnchor:SetPoint("TOPLEFT",246,-104); f.cleanseTypesAnchor:SetSize(446,112); f.cleanseTypesAnchor:EnableMouse(false)
  f.cleanseRows={}
  f.cleanseTiles={}
  for i,kind in ipairs(TYPE_ORDER) do
    local y=-108-(i-1)*28
    f.cleanseTiles[#f.cleanseTiles+1]=noTile(p,22,y+3,672,30)
    local swatch=p:CreateTexture(nil,"ARTWORK"); swatch:SetSize(10,10); swatch:SetPoint("TOPLEFT",250,y-7)
    local c=B.CleanseColors[kind]; swatch:SetColorTexture(c[1],c[2],c[3],1)
    local row={kind=kind,swatch=swatch}
    row.check=ui.check(p,kind,268,y,function(s)
      if A.Combat() then return end
      B.db.cleanseTypes[kind]=s:GetChecked()==true; B:RequestRefresh("cleanse types",0)
    end)
    row.check:HookScript("OnEnter",function(s) if row.spell and row.spell.GetText then T.Tooltip(s,B:Text(kind),row.spell:GetText()) end end)
    row.check:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
    row.spell=ui.label(p,"",412,y-6,"GameFontDisableSmall",280)
    f.cleanseRows[i]=row
  end
  f.cleanseAbolishInfo=ui.label(p,"",252,-225,"GameFontDisableSmall",430)
  f.cleanseUnavailable=ui.label(p,"",252,-225,"GameFontDisableSmall",430)
  f.cleanseTiles[#f.cleanseTiles+1]=noTile(p,22,-262,672,30)
  f.cleanseBorder=ui.check(p,"Border colour by type",268,-250,function(c)
    B.db.cleanseBorder=c:GetChecked()==true; B:UpdateOverlay(); B:UpdateCleansePage()
  end)
  f.cleanseBorderSwatch=p:CreateTexture(nil,"ARTWORK"); f.cleanseBorderSwatch:SetSize(10,10)
  f.cleanseBorderSwatch:SetPoint("TOPLEFT",250,-257); f.cleanseBorderSwatch:SetColorTexture(.4,.42,.44,1)
  f.cleanseBorderGlow=p:CreateTexture(nil,"OVERLAY"); f.cleanseBorderGlow:SetSize(20,20)
  f.cleanseBorderGlow:SetPoint("CENTER",f.cleanseBorderSwatch,"CENTER")
  f.cleanseBorderGlow:SetTexture(T.media.."ModernSquareGlowSoft")
  if self:ModuleOn("cleanse") then
    f.cleanseWhoCard=section(ui,p,"On who",12,-294,692,94)
    local who={{"cleanseSelf","You",30,190},{"cleanseGroup","Your group",228,140},{"cleanseTarget","Your target",376,140},{"cleanseNearby","Nearby players",524,178}}
    f.cleanseWho={}
    for _,entry in ipairs(who) do
      local key=entry[1]
      noTile(p,entry[3]-8,-319,entry[4],32)
      f.cleanseWho[key]=ui.check(p,entry[2],entry[3],-330,function(c)
        if A.Combat() then return end
        B.db[key]=c:GetChecked()==true; B:RequestRefresh("cleanse who",0)
      end)
    end
    f.cleanseWho.cleanseNearby:HookScript("OnEnter",function(s) T.Tooltip(s,B:Text("Nearby players"),B:Text("Also offer to cleanse players in the Nearby list. Uses the same safety rules as Nearby buffing.")) end)
    f.cleanseWho.cleanseNearby:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
    -- The cleanse sound lives with the other sounds under Customization > Binding & sound.
    f.cleanseSoundShortcut=ui.button(page,"Sound settings",566,-37,138,function() B:LinkNavigate(function() f.selectTab(tabs.Appearance); B:SetAppearanceView("binding") end) end); f.cleanseSoundShortcut:SetHeight(20)
    p=f.cleansePanes.cleansing
    -- Class applicability is separate from whether the spell has been learned.
    local class=A.Class("player"); local resurrectionApplies=class=="DRUID" or REVIVE[class or ""]~=nil
    f.cleanseRevivePane=CreateFrame("Frame",nil,p); f.cleanseRevivePane:SetPoint("TOPLEFT",0,0); f.cleanseRevivePane:SetSize(712,740)
    f.cleanseRevivePane:SetShown(resurrectionApplies); p=f.cleanseRevivePane
    -- Primary recipients first, secondary choices on their own row.
    f.reviveCard=section(ui,p,"Resurrection",12,-400,692,132)
    for _,col in ipairs({{22,190},{220,140},{368,140},{516,178}}) do noTile(p,col[1],-410,col[2],32) end
    noTile(p,22,-436,330,32)
    f.reviveEnable=ui.check(p,"Offer resurrection",30,-409,function(c)
      if A.Combat() then return end
      B.db.reviveEnabled=c:GetChecked()==true; B:RequestRefresh("revive toggled",0); B:UpdateCleansePage(); B:UpdateNavStatus()
    end)
    f.reviveEnable:HookScript("OnEnter",function(s) T.Tooltip(s,B:Text("Offer resurrection"),B:Text("Out of combat, puts your resurrection spell on the reminder for a dead group member, or a dead player you target. Never for someone who has released their spirit or already has a resurrection coming. Dead players have no nameplate, so Nearby can't offer it: target their corpse instead.")) end)
    f.reviveEnable:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
    f.reviveGroup=ui.check(p,"Your group",228,-409,function(c) if A.Combat() then return end; B.db.reviveGroup=c:GetChecked()==true; B:RequestRefresh("revive who",0) end)
    f.reviveTarget=ui.check(p,"Your target",376,-409,function(c) if A.Combat() then return end; B.db.reviveTarget=c:GetChecked()==true; B:RequestRefresh("revive who",0) end)
    f.reviveRebirth=ui.check(p,"Also use Rebirth",376,-441,function(c) if A.Combat() then return end; B.db.reviveRebirth=c:GetChecked()==true; B:RequestRefresh("revive rebirth",0) end)
    f.reviveRebirth:HookScript("OnEnter",function(s) T.Tooltip(s,B:Text("Also use Rebirth"),B:Text("Rebirth has a long cooldown, so it is off unless you turn it on. When on, it is offered out of combat like any resurrection.")) end)
    f.reviveRebirth:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
    f.reviveNote=ui.label(p,"",524,-416,"GameFontDisableSmall",160)
    f.cleanseFirst=ui.check(p,"Cleanse before resurrection",30,-441,function(c) if A.Combat() then return end; B.db.cleanseFirst=c:GetChecked()==true; B:RequestRefresh("cleanse/revive order",0) end)
    f.cleanseFirst:HookScript("OnEnter",function(s) T.Tooltip(s,B:Text("Cleanse before resurrection"),B:Text("When both are needed after a fight, offer a cleanse first. Leave off to offer resurrection first.")) end)
    f.cleanseFirst:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
    p=f.cleansePanes.cleansing
  end
  -- 1.32: the never-cleanse list lives in its own floating window, with room for a proper list.
  local pop=CreateFrame("Frame","BuffTapCleanseNever",f,"BackdropTemplate"); f.cleanseNeverPane=pop
  pop:SetSize(560,470); pop:SetPoint("CENTER"); pop:SetFrameStrata("DIALOG"); pop:SetFrameLevel(f:GetFrameLevel()+80); pop:SetClampedToScreen(true); pop:EnableMouse(true)
  pop:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
  pop:SetBackdropColor(unpack(T.menu)); pop:SetBackdropBorderColor(unpack(T.border)); T.Popup(pop,f); pop:Hide()
  local popTitle=ui.label(pop,"Never cleanse",18,-18,"GameFontNormalLarge",420)
  ui.label(pop,"Shared by all your characters",18,-46,"GameFontDisableSmall",420)
  ui.button(pop,"Close",442,-16,100,function() pop:Hide() end)
  f.cleanseInput=ui.editbox(pop,18,-82,372,false); f.cleanseInput:SetMaxLetters(80)
  local function add()
    if A.Combat() then return end
    local text=f.cleanseInput:GetText()
    if A.Text(text) then B:SetCleanseNever(text,true); f.cleanseInput:SetText(""); f.cleanseInput:ClearFocus(); B:UpdateCleansePage() end
  end
  f.cleanseInput:SetScript("OnEnterPressed",add)
  f.cleanseInput:SetScript("OnEscapePressed",function(s) s:ClearFocus() end)
  ui.button(pop,"Add",402,-80,90,add)
  ui.label(pop,"Type the debuff's name, or Shift + right-click a cleanse reminder to add it.",18,-118,"GameFontDisableSmall",520)
  f.cleanseScroll=CreateFrame("ScrollFrame",nil,pop,"UIPanelScrollFrameTemplate"); T.SmoothWheel(f.cleanseScroll,36)
  f.cleanseRestore=ui.button(pop,"Restore built-in entries",18,-432,204,function()
    if A.Combat() then return end
    for id in pairs(B:CleanseBuiltInAllowed()) do B:SetCleanseBuiltInAllowed(id,false) end
    B:UpdateCleansePage()
  end)
  f.cleanseRestore:SetHeight(24)
  f.cleanseClear=T.Confirm(ui.button(pop,"Remove all of mine",338,-432,204,function()
    if A.Combat() then return end
    B:ClearCleanseNever(); B:UpdateCleansePage()
  end))
  f.cleanseClear:SetHeight(24)
  f.cleanseScroll:SetPoint("TOPLEFT",18,-146); f.cleanseScroll:SetSize(500,272)
  f.cleanseList=CreateFrame("Frame",nil,f.cleanseScroll); f.cleanseList:SetSize(500,272); f.cleanseScroll:SetScrollChild(f.cleanseList)
  f.cleanseListRows={}
  function f.cleanseRow(index)
    local row=f.cleanseListRows[index]; if row then return row end
    row=CreateFrame("Frame",nil,f.cleanseList); row:SetSize(500,34); row:SetPoint("TOPLEFT",0,-(index-1)*38)
    row.icon=row:CreateTexture(nil,"ARTWORK"); row.icon:SetSize(24,24); row.icon:SetPoint("LEFT",4,0); row.icon:SetTexCoord(.08,.92,.08,.92)
    row.text=ui.label(row,"",38,-9,"GameFontHighlight",230)
    row.note=ui.label(row,"",276,-8,"GameFontDisableSmall",120)
    -- What the game says about this debuff, when BuffTap knows which one it is.
    row:EnableMouse(true)
    row:SetScript("OnEnter",function()
      if not GameTooltip or not row.name then return end
      GameTooltip:SetOwner(row,"ANCHOR_RIGHT")
      if not (row.spellID and GameTooltip.SetSpellByID and pcall(GameTooltip.SetSpellByID,GameTooltip,row.spellID)) then GameTooltip:SetText(row.name,1,.82,.1) end
      if row.note:GetText()~="" then GameTooltip:AddLine(row.note:GetText(),.85,.85,.85,true) end
      GameTooltip:Show()
    end)
    row:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
    row.remove=ui.button(row,"Remove",404,-4,90,function()
      if A.Combat() then return end
      if row.builtInID then B:SetCleanseBuiltInAllowed(row.builtInID,true)
      elseif row.name then B:SetCleanseNever(row.name,false) end
      B:UpdateCleansePage()
    end)
    f.cleanseListRows[index]=row; return row
  end
  page:HookScript("OnHide",function() pop:Hide() end)
  f.cleanseNeverButton=ui.button(f.cleansePanes.cleansing,"Never cleanse",0,0,190,function() pop:SetShown(not pop:IsShown()) end)
  f.cleanseNeverButton:SetHeight(24)
  ui.help(f.cleanseNeverButton,B:Text("Never cleanse"),B:Text("Debuffs BuffTap should never offer to cleanse, such as ones that hurt you when removed. The list is shared by all your characters. Opens a window where you can add or remove entries."))
  -- 1.32 layout (approved mockup): a slim art band, chips for what to remove and who, one row per resurrection
  -- switch with a quiet value on the right. The never-cleanse list opens in its own window.
  local pane=f.cleansePanes.cleansing
  f.cleanseArtCard=ui.card(pane,12,-76,692,120)
  f.cleanseScene:SetTexture(T.media..((okFaction and faction=="Horde") and "BannerCleanseHorde" or "BannerCleanse"))
  f.cleanseScene:ClearAllPoints(); f.cleanseScene:SetPoint("TOPLEFT",13,-77); f.cleanseScene:SetSize(690,118)
  f.cleanseScene:SetTexCoord(0,1,0,175/256)
  if f.cleanseSceneEdge then f.cleanseSceneEdge:Hide() end
  T.CardShown(f.cleanseWhatCard,true)
  if f.cleanseRevivePane then
    f.reviveValue=ui.label(f.cleanseRevivePane,"",430,0,"GameFontDisableSmall",260); f.reviveValue:SetJustifyH("RIGHT"); f.reviveValue:SetWordWrap(false)
  end
  f.cleanseRules={}
  -- The revive and never panes sit at the cleansing pane's top-left, so parent-relative points line up.
  local function at(o,x,y) if o then o:ClearAllPoints(); o:SetPoint("TOPLEFT",x,y) end end
  f.cleanseTileObjs={}
  local function tileFor(ctrl,parent,x,y,w,title,swatch)
    local obj=f.cleanseTileObjs[ctrl]
    if not obj then
      obj={tile=T.Tile(parent,x,y,w,40),label=ui.label(parent,"",x+14,y-12,"GameFontHighlight",w-70)}
      f.cleanseTileObjs[ctrl]=obj
      if ctrl.Text then ctrl.Text:Hide() end
      ctrl:SetHitRectInsets(0,0,0,0)
    end
    obj.tile:ClearAllPoints(); obj.tile:SetPoint("TOPLEFT",x,y); obj.tile:SetSize(w,40); T.CardShown(obj.tile,true)
    local lx=swatch and x+34 or x+14
    obj.label:ClearAllPoints(); obj.label:SetPoint("TOPLEFT",lx,y-12); obj.label:SetWidth(w-(lx-x)-52); obj.label:SetText(title or ""); obj.label:Show()
    if swatch then swatch:ClearAllPoints(); swatch:SetPoint("TOPLEFT",x+14,y-15); swatch:Show() end
    at(ctrl,x+w-46,y-8); ctrl:Show()
  end
  local function tileHide(ctrl) local o=f.cleanseTileObjs[ctrl]; if o then T.CardShown(o.tile,false); o.label:Hide() end; if ctrl then ctrl:Hide() end end
  local function textOf(ctrl) return ctrl.Text and ctrl.Text.GetText and ctrl.Text:GetText() or "" end
  function f.layoutCleanse()
    local y=-206
    local function at2(c,title,top) at(c,12,top); if c.edges then T.CardShown(c,true) end; local tx=title.sectionIcon and 50 or 28; at(title,tx,top-16); title:SetWidth(690-tx) end
    -- What to remove: one tile per type your class can remove, then the border colour. Same recipe as Camping.
    local top=y; at2(f.cleanseWhatCard,f.cleanseWhatTitle,top)
    local items={}
    for _,row in ipairs(f.cleanseRows) do
      if row.classCan then items[#items+1]={ctrl=row.check,swatch=row.swatch,title=textOf(row.check)} else tileHide(row.check); row.swatch:Hide() end
      row.spell:Hide()
    end
    if self:ModuleOn("cleanse") then
      items[#items+1]={ctrl=f.cleanseBorder,swatch=f.cleanseBorderSwatch,title=textOf(f.cleanseBorder)}
    end
    items[#items+1]={never=true}
    for i,item in ipairs(items) do
      local ix,iy=28+((i-1)%2)*334,top-40-math.floor((i-1)/2)*46
      if item.never then at(f.cleanseNeverButton,ix,iy); f.cleanseNeverButton:SetSize(326,40)
      else tileFor(item.ctrl,f.cleansePanes.cleansing,ix,iy,326,item.title,item.swatch) end
    end
    y=top-40-math.ceil(#items/2)*46+6
    f.cleanseUnavailable:SetShown((f.cleanseUnavailable:GetText() or "")~="")
    local noted=false
    for _,note in ipairs({f.cleanseUnavailable,f.cleanseAbolishInfo}) do
      if (note:GetText() or "")~="" and note:IsShown() then
        if not noted then y=y-8; noted=true end
        at(note,28,y-2); note:SetWidth(640); note:SetWordWrap(false); y=y-20
      end
    end
    f.cleanseTypesAnchor:SetParent(f.cleansePanes.cleansing)
    f.cleanseTypesAnchor:ClearAllPoints(); f.cleanseTypesAnchor:SetPoint("TOPLEFT",12,top)
    f.cleanseTypesAnchor:SetSize(692,top-y+4)
    f.cleanseWhatCard:SetHeight(top-y+4); y=y-4-10
    if not regular then
      f.cleanseBorder:Hide(); f.cleanseBorderSwatch:Hide(); f.cleanseBorderGlow:Hide()
    end
    -- On who.
    if f.cleanseWhoCard then
      top=y; at2(f.cleanseWhoCard,f.cleanseWhoCard.sectionTitle,top)
      for i,key in ipairs({"cleanseSelf","cleanseGroup","cleanseTarget","cleanseNearby"}) do
        local c=f.cleanseWho[key]
        if key=="cleanseNearby" and not self:ModuleOn("nearby") then c:Hide()
        else
          local wide=key=="cleanseTarget" and not self:ModuleOn("nearby")
          tileFor(c,f.cleansePanes.cleansing,28+((i-1)%2)*334,top-40-math.floor((i-1)/2)*46,wide and 660 or 326,textOf(c))
        end
      end
      f.cleanseWhoCard:SetHeight(40+2*46+0); y=top-(40+2*46)-10
    end
    -- Resurrection.
    if f.cleanseRevivePane and f.cleanseRevivePane:IsShown() then
      local rp=f.cleanseRevivePane
      top=y; at(f.reviveCard,12,top); at(f.reviveCard.sectionTitle,50,top-16); f.reviveCard.sectionTitle:SetWidth(640)
      local first=f.cleanseFirst.allowed
      tileFor(f.reviveEnable,rp,28,top-40,first and 326 or 664,textOf(f.reviveEnable))
      if first then tileFor(f.cleanseFirst,rp,362,top-40,326,textOf(f.cleanseFirst)) else tileHide(f.cleanseFirst) end
      local rebirth=f.reviveRebirth.allowed
      -- Three tiles share the same 660 px as the rows above, so every right edge lines up.
      local w=rebirth and 215 or 326
      tileFor(f.reviveGroup,rp,28,top-86,w,textOf(f.reviveGroup)); tileFor(f.reviveTarget,rp,rebirth and 251 or 362,top-86,w,textOf(f.reviveTarget))
      if rebirth then tileFor(f.reviveRebirth,rp,474,top-86,214,textOf(f.reviveRebirth)) else tileHide(f.reviveRebirth) end
      if f.reviveValue then f.reviveValue:Hide() end
      f.reviveNote:Hide()
      f.reviveCard:SetHeight(40+2*46); y=top-(40+2*46)-10
    end
    f.cleanseNeverPane:SetShown(f.cleanseNeverPane:IsShown())
    if T.LayoutSectionRules then T.LayoutSectionRules() end
  end
  f.layoutCleanse(true)
  self:SetCleanseView(self.cleanseView or (self:ModuleOn("cleanse") and "cleansing" or "combat"))
end

function B:SetCleanseView(key)
  local f=self.options
  if not f or not f.cleansePanes then return end
  if not f.cleansePanes[key] then key="cleansing" end
  self.cleanseView=key
  for name,pane in pairs(f.cleansePanes) do
    pane:SetShown(name==key)
    local b=f.cleanseViewButtons[name]; b.selected=name==key
    B.OptionsTheme.Navigation(b,name==key)
  end
end

local function knownNames(self,kind)
  local names={}; local seen={}
  for _,spec in ipairs(self:CleanseClassSpells(kind) or {}) do
    -- Ranks share a name: list each spell once.
    if known(spec[1]) then local name=spellInfo(spec[1]); if name and not seen[name] then seen[name]=true; names[#names+1]=name end end
  end
  return names
end
function B:UpdateCleansePage()
  local f=self.options
  if not f or not f.cleansePanes then return end
  local d=self.db
  if f.cleanseEnable then f.cleanseEnable:SetChecked(d.cleanseEnabled==true) end
  if f.reviveEnable then
    local class=A.Class("player")
    local can=self:CanRevive(); local druid=class=="DRUID"
    local supported=druid or REVIVE[class or ""]~=nil
    local normal=self:ReviveSpell(false)
    f.reviveEnable:SetChecked(supported and d.reviveEnabled==true); f.reviveEnable:SetEnabled(supported)
    f.reviveGroup:SetChecked(d.reviveGroup~=false); f.reviveGroup:SetEnabled(supported and d.reviveEnabled==true)
    f.reviveTarget:SetChecked(d.reviveTarget~=false); f.reviveTarget:SetEnabled(supported and d.reviveEnabled==true)
    -- One line only: the Rebirth switch and the note share a spot (GitHub issue #4).
    f.reviveRebirth:SetShown(druid); f.reviveRebirth:SetChecked(d.reviveRebirth==true); f.reviveRebirth:SetEnabled(druid and d.reviveEnabled~=false)
    local note=""
    if not can then note=supported and self:Text("Not learned yet") or self:Text("Your class can't resurrect.")
    elseif not druid and normal then note=self:Text("Uses %s",(spellInfo(normal))) end
    f.reviveNote:SetText(note); f.reviveNote:SetShown(not druid)
    -- Only meaningful for a class that can both cleanse and resurrect; the saved choice is kept either way.
    local canCleanse=SPELLS[class or ""]~=nil
    f.cleanseFirst.allowed=canCleanse and supported; f.reviveRebirth.allowed=druid
    if f.reviveValue then
      local g,t=d.reviveGroup~=false,d.reviveTarget~=false
      f.reviveValue:SetText(not can and note or self:Text(g and t and "Group and target" or g and "Group only" or t and "Target only" or "Nobody chosen"))
    end
    f.cleanseFirst:SetShown(canCleanse and supported); f.cleanseFirst:SetChecked(d.cleanseFirst==true); f.cleanseFirst:SetEnabled(not A.Combat())
  end
  -- 1.32: only the types your class can remove get a row; the rest are named once on a quiet line below them.
  local shown,unavailable=0,{}
  for _,row in ipairs(f.cleanseRows) do
    local classCan=self:CleanseClassSpells(row.kind)~=nil
    local names=classCan and knownNames(self,row.kind) or {}
    row.check:SetChecked(classCan and d.cleanseTypes[row.kind]~=false)
    row.check:SetEnabled(classCan)
    row.spell:SetText(#names==0 and self:Text("Not learned yet") or table.concat(names,", "))
    row.classCan=classCan
    if classCan then shown=shown+1 else unavailable[#unavailable+1]=self:Text(row.kind) end
  end
  if f.cleanseUnavailable then
    f.cleanseUnavailable:SetText(#unavailable>0 and self:Text("Your class can't remove: %s",table.concat(unavailable,", ")) or "")
  end
  for _,tile in ipairs(f.cleanseTiles or {}) do if tile.Hide then tile:Hide() end end
  do -- the Abolish note is read by the layout, so set it first
    local who=A.Class("player")
    f.cleanseAbolishInfo:SetShown(who=="DRUID" or who=="PRIEST")
    f.cleanseAbolishInfo:SetText(self:Text(who=="PRIEST" and "Uses Abolish Disease when learned; otherwise Cure Disease." or "Uses Abolish Poison when learned; otherwise Cure Poison."))
  end
  if f.layoutCleanse then f.layoutCleanse(true) end
  if f.cleanseBorderGlow then
    local color=self.CleanseColors.Magic
    for _,kind in ipairs(TYPE_ORDER) do if self:CleanseClassSpells(kind) then color=self.CleanseColors[kind]; break end end
    f.cleanseBorderGlow:SetVertexColor(color[1],color[2],color[3],1)
    f.cleanseBorderGlow:SetShown(self:ModuleOn("cleanse") and d.cleanseBorder==true)
  end
  for key,check in pairs(f.cleanseWho or {}) do check:SetChecked(key=="cleanseNearby" and d[key]==true or key~="cleanseNearby" and d[key]~=false) end
  f.cleanseBorder:SetChecked(d.cleanseBorder~=false)
  -- Never list: built-in entries first (locked), then the shared list, by name.
  local entries={}; local allowed=self:CleanseBuiltInAllowed(); local icons,ids=self:CleanseNeverIcons(),self:CleanseNeverIDs(); local mine=false
  local fallback="Interface\\Icons\\Spell_Holy_DispelMagic"
  local anyAllowed=false
  for id,entry in pairs(B.CleanseBuiltInNever) do
    if allowed[id] then anyAllowed=true
    else entries[#entries+1]={name=entry.name,builtInID=id,note=self:Text(entry.note),icon=A.Call(C_Spell and C_Spell.GetSpellTexture,id),sort="0"..entry.name:lower()} end
  end
  for key,name in pairs(self:CleanseNeverList()) do mine=true; entries[#entries+1]={name=type(name)=="string" and name or key,note=self:Text("Added by you"),spellID=A.Number(ids[key]) and ids[key] or nil,icon=icons[key],sort="1"..key} end
  table.sort(entries,function(a,b) return a.sort<b.sort end)
  for i,entry in ipairs(entries) do
    local row=f.cleanseRow(i); row.name=entry.name; row.builtInID=entry.builtInID; row.spellID=entry.builtInID or entry.spellID
    row.icon:SetTexture((A.Number(entry.icon) or A.Text(entry.icon)) and entry.icon or fallback)
    row.text:SetText(entry.name); row.note:SetText(entry.note); row.remove:Show(); row:Show()
  end
  f.cleanseRestore:SetShown(anyAllowed); f.cleanseClear:SetShown(mine)
  f.cleanseNeverButton:SetText(self:Text("Never cleanse")..(#entries>0 and (" ("..#entries..")") or ""))
  for i=#entries+1,#f.cleanseListRows do f.cleanseListRows[i]:Hide() end
  f.cleanseList:SetHeight(math.max(272,#entries*38))
end
