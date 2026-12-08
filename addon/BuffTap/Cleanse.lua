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
local ABOLISH_AURAS={[2893]=true,[552]=true}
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
function B:CleanseBuiltInAllowed() return globalTable(self,"cleanseBuiltInAllowed") end
function B:SetCleanseNever(name,blocked,icon)
  if not A.Text(name) then return end
  name=name:match("^%s*(.-)%s*$"); if name=="" then return end
  local key=name:lower()
  self:CleanseNeverList()[key]=blocked and name or nil
  if blocked and (A.Number(icon) or A.Text(icon)) then self:CleanseNeverIcons()[key]=icon
  elseif not blocked then self:CleanseNeverIcons()[key]=nil end
  self:RequestRefresh("never cleanse changed",0)
end
function B:SetCleanseBuiltInAllowed(id,allowed)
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
local function debuffs(unit)
  local out={}
  for i=1,40 do
    local name,icon,count,kind,duration,expires,spellId
    if C_UnitAuras and type(C_UnitAuras.GetAuraDataByIndex)=="function" then
      local ok,data=pcall(C_UnitAuras.GetAuraDataByIndex,unit,i,"HARMFUL")
      if not ok or type(data)~="table" or not A.Public(data) then break end
      name,icon,count,kind,duration,expires,spellId=data.name,data.icon,data.applications,data.dispelName,data.duration,data.expirationTime,data.spellId
    elseif type(UnitDebuff)=="function" then
      local ok,n,ic,c,k,d,e,_,_,_,id=pcall(UnitDebuff,unit,i)
      if not ok or not n then break end
      name,icon,count,kind,duration,expires,spellId=n,ic,c,k,d,e,id
    else break end
    if not A.Text(name) then break end
    out[#out+1]={name=name,icon=icon,stacks=A.Number(count) and count or 0,type=A.Text(kind) and kind or nil,
      duration=A.Number(duration) and duration or 0,expires=A.Number(expires) and expires or 0,spellId=A.Number(spellId) and spellId or nil}
  end
  return out
end
local function hasAbolish(unit)
  for i=1,40 do
    if C_UnitAuras and type(C_UnitAuras.GetAuraDataByIndex)=="function" then
      local ok,data=pcall(C_UnitAuras.GetAuraDataByIndex,unit,i,"HELPFUL")
      if not ok or type(data)~="table" or not A.Public(data) then return false end
      if A.Number(data.spellId) and ABOLISH_AURAS[data.spellId] then return true end
    elseif type(UnitBuff)=="function" then
      local ok,n,_,_,_,_,_,_,_,_,id=pcall(UnitBuff,unit,i)
      if not ok or not n then return false end
      if ABOLISH_AURAS[id] then return true end
    else return false end
  end
  return false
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
function B:CleanseSpellFor(debuff,sameType,abilities)
  local specs=abilities[debuff.type]; if not specs or not specs[1] then return nil end
  return specs[1][1],specs[1].abolish==true
end

local function usable(id)
  if A.SpellUsable(id)~=true then return false end
  local cd=A.Call(C_Spell and C_Spell.GetSpellCooldown,id)
  if type(cd)~="table" or not A.Public(cd.isEnabled) or cd.isEnabled~=true
    or not A.Number(cd.startTime) or not A.Number(cd.duration) or cd.startTime<0 or cd.duration<0
    or not A.Public(cd.isActive) or not A.Public(cd.isOnGCD) then return false end
  local active=cd.isActive==true or cd.duration>0 and cd.startTime+cd.duration>GetTime()
  -- Do not mistake a short ability cooldown for the GCD. Maintenance waits until it ends.
  if active then return false end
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
  local list=debuffs(unit)
  if #list==0 then return nil end
  local counts={}
  for _,d in ipairs(list) do if d.type then counts[d.type]=(counts[d.type] or 0)+1 end end
  local abolishRunning
  for _,d in ipairs(list) do
    local left=d.expires>0 and d.expires-GetTime() or math.huge
    if d.type and abilities[d.type] and self.db.cleanseTypes[d.type]~=false and left>0 and not neverOffer(self,d) then
      local id,abolish=self:CleanseSpellFor(d,counts[d.type],abilities)
      if id then
        -- Abolish already ticking on this player: let it work.
        if abolishRunning==nil then abolishRunning=hasAbolish(unit) end
        local abolishType=d.type=="Poison" or d.type=="Disease"
        if not (abolishRunning and abolishType and abilities[d.type][1].abolish) then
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
    source="cleanse",cleanse=true,dispelType=debuff.type,debuffName=debuff.name,debuffIcon=debuff.icon,debuffID=debuff.spellId,stacks=debuff.stacks,abolish=abolish,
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
  local d=self.db
  if not d or not d.enabled or d.cleanseEnabled~=true or A.Combat() then return nil,"cleanse off" end
  if A.Call(UnitIsDeadOrGhost,"player")~=false then return nil,"dead" end
  if self:ReminderPauseReason() then return nil,"paused" end
  if A.Call(UnitCastingInfo,"player")~=nil or A.Call(UnitChannelInfo,"player")~=nil then return nil,"casting" end
  local abilities=self:CleanseAbilities()
  if not next(abilities) then return nil,"no cleanse spells" end
  local action
  if d.cleanseSelf~=false then action=tryUnit(self,"player",abilities,nil,"self") end
  if not action and d.cleanseGroup~=false then
    for _,unit in ipairs(groupUnits()) do
      if not pvpUnsafe(self,unit) then action=tryUnit(self,unit,abilities,nil,"group"); if action then break end end
    end
  end
  if not action and d.cleanseTarget~=false and A.Call(UnitExists,"target")==true
    and A.Call(UnitIsUnit,"target","player")~=true and A.Call(UnitIsPlayer,"target")==true
    and A.Call(UnitCanAssist,"player","target")==true and A.Call(UnitInParty,"target")~=true and not A.Number(A.Call(UnitInRaid,"target"))
    and not pvpUnsafe(self,"target") and not (self.BlockReason and d.blacklistTargets~=false and self:BlockReason("target")) then
    action=tryUnit(self,"target",abilities,nil,"target")
  end
  if not action and d.cleanseNearby==true and d.nearbyEnabled and self.nearbyUnits then
    for unit in pairs(self.nearbyUnits) do
      if self:NearbyCleanseAllowed(unit) then action=tryUnit(self,unit,abilities,true,"nearby"); if action then break end end
    end
  end
  if action then action.selectedAt=GetTime(); return action,"cleanse" end
  return nil,"nothing to cleanse"
end

-- A Nearby player may be cleansed: still the same tracked player, friendly, not grouped, safe.
function B:NearbyCleanseAllowed(unit)
  local guid=self.nearbyUnits and self.nearbyUnits[unit]
  return guid~=nil and A.Call(UnitGUID,unit)==guid and A.Call(UnitIsPlayer,unit)==true and A.Call(UnitCanAssist,"player",unit)==true
    and not self:NearbyGroupMember(unit) and self:NearbyRecipientSafe(unit) and not (self.BlockReason and self:BlockReason(unit))
    and not pvpUnsafe(self,unit) and not (self.ManaFloorReached and self:ManaFloorReached())
end
-- The cleanse a Nearby player needs, if any. Shown first in their Nearby row, so a cleanse the
-- keybind would cast is always visible in the window (Nearby casts never show the main icon).
function B:NearbyCleanseAction(unit)
  local d=self.db
  if not d or not d.enabled or d.cleanseEnabled~=true or d.cleanseNearby~=true or not d.nearbyEnabled or A.Combat() then return nil end
  if A.Call(UnitIsDeadOrGhost,"player")~=false or self:NearbyPauseReason() then return nil end
  if not self:NearbyCleanseAllowed(unit) then return nil end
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
    return not pvpUnsafe(self,unit)
  elseif scope=="target" then
    return d.cleanseTarget~=false and unit=="target"
      and A.Call(UnitIsPlayer,unit)==true
      and A.Call(UnitCanAssist,"player",unit)==true
      and A.Call(UnitIsUnit,unit,"player")~=true
      and A.Call(UnitInParty,unit)~=true
      and not A.Number(A.Call(UnitInRaid,unit))
      and not pvpUnsafe(self,unit)
      and not (self.BlockReason and d.blacklistTargets~=false and self:BlockReason(unit))
  elseif scope=="nearby" then
    return d.cleanseNearby==true and d.nearbyEnabled==true and action.nearby==true
      and self:NearbyCleanseAllowed(unit) and not self:NearbyPauseReason()
  end
  return false
end
-- The same debuff as when the action was prepared. Two missing spell IDs are never proof of identity.
local function sameDebuffAsAction(d,action)
  if not d or d.type~=action.dispelType then return false end
  if A.Number(action.debuffID) then return A.Number(d.spellId)~=nil and d.spellId==action.debuffID end
  return A.Text(action.debuffName)~=nil and A.Text(d.name)~=nil and d.name==action.debuffName
end
-- Click-time check: same player, still in scope, the same debuff is still what would be offered
-- (type and Never-cleanse settings included), spell usable and not out of range.
function B:ValidateCleanse(action)
  local d=self.db
  if not action or not d or not d.enabled or A.Combat() or d.cleanseEnabled~=true or self:ReminderPauseReason() then return false end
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
  if not ok or not action then return nil end
  if source=="revive" then action.selectedAt=GetTime() end
  self.rangeBlocked=false; self.rangeBlockedActions={}; self.rangeBlockedKeys={}
  self.powerBlocked=false; self.manaFloorBlocked=nil; self.manaBlocked=false; self.cooldownBlocked=false
  self.dataPending=false; self.targetDataPending=false; self.pvpBlocked=false; self.nextWakeDelay=nil
  return action,source
end
-- A Nearby player's cleanse comes before their buffs in the row (rows show up to four).
local baseNearbyActions=B.NearbyActions
function B:NearbyActions(entry)
  local actions=baseNearbyActions(self,entry)
  local ok,cleanse=pcall(self.NearbyCleanseAction,self,entry and entry.unit)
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
-- A cleanse plays its own sound.
local basePlay=B.PlayAlert
function B:PlayAlert(kind,preview,previewSound,alertAction)
  if kind=="reminder" and not preview and not alertAction and self.action and self.action.source=="cleanse" then kind="cleanse" end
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
local function reviveTargetOk(self,unit)
  if A.Call(UnitExists,unit)~=true or A.Call(UnitIsPlayer,unit)~=true then return false end
  if A.Call(UnitIsDead,unit)~=true or A.Call(UnitIsGhost,unit)~=false then return false end
  if A.Call(UnitIsConnected,unit)~=true then return false end
  if incomingResurrection(unit)~=false then return false end
  if self.BlockReason and self:BlockReason(unit) then return false end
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
  if not reviveTargetOk(self,unit) or not usable(id) then return nil end
  local action=self:BuildReviveAction(unit,id,scope)
  if not action then return nil end
  if self:SpellRange(action)==false then
    self.reviveRangeBlocked=self.reviveRangeBlocked or {}
    if #self.reviveRangeBlocked<48 then self.reviveRangeBlocked[#self.reviveRangeBlocked+1]=action end
    return nil
  end
  return action
end
function B:SelectRevive()
  local d=self.db
  if not d or not d.enabled or d.reviveEnabled==false or A.Combat() then return nil end
  if A.Call(UnitIsDeadOrGhost,"player")~=false or self:ReminderPauseReason() then return nil end
  if A.Call(UnitCastingInfo,"player")~=nil or A.Call(UnitChannelInfo,"player")~=nil then return nil end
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
  local d=self.db
  if not action or not d or not d.enabled or A.Combat() or d.reviveEnabled==false or self:ReminderPauseReason() then return false end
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
  if not reviveTargetOk(self,action.target) or not usable(action.id) then return false end
  return self:SpellRange(action)~=false
end
-- Revive first by default; "Cleanse before resurrection" swaps the two. Both come before ordinary buffs.
function B:Select()
  self.reviveRangeBlocked=nil; self.cleanseRangeBlocked=nil
  local cleanseFirst=self.db and self.db.cleanseFirst==true
  local firstSelector,firstSource,secondSelector,secondSource
  if cleanseFirst then firstSelector,firstSource,secondSelector,secondSource=self.SelectCleanse,"cleanse",self.SelectRevive,"revive"
  else firstSelector,firstSource,secondSelector,secondSource=self.SelectRevive,"revive",self.SelectCleanse,"cleanse" end
  local action,source=maintenancePick(self,firstSelector,firstSource)
  if action then return action,source end
  action,source=maintenancePick(self,secondSelector,secondSource)
  if action then return action,source end
  local ordinary,why=baseSelect(self)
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
  f.cleanseEnable=ui.check(p,"Enable cleansing",0,0,function(c)
    if A.Combat() then return end
    B.db.cleanseEnabled=c:GetChecked()==true; B:RequestRefresh("cleanse toggled",0); B:UpdateCleansePage(); B:UpdateNavStatus()
  end)
  headerSwitch(f.cleanseEnable,p)
  local page=p
  f.cleansePanes={}; f.cleanseViewButtons={}
  for i,spec in ipairs({{"cleansing","Cleansing"},{"combat","Combat cleansing"}}) do
    local key=spec[1]
    local pane=CreateFrame("Frame",nil,page); pane:SetPoint("TOPLEFT",0,key=="cleansing" and -32 or 0); pane:SetSize(712,740); pane:Hide()
    f.cleansePanes[key]=pane
    local b=ui.flatButton(page,spec[2],186+(i-1)*174,-68,174,function() B:SetCleanseView(key) end)
    b.navStyle="underline"; f.cleanseViewButtons[key]=b
  end
  T.Rule(page,12,-95,692)
  p=f.cleansePanes.cleansing
  ui.card(p,12,-76,692,202)
  T.SectionTitle(ui.label(p,"What to remove",252,-90,"GameFontNormalSmall",430))
  f.cleanseScene=p:CreateTexture(nil,"ARTWORK")
  local okFaction,faction=pcall(UnitFactionGroup,"player")
  f.cleanseScene:SetTexture(T.media..((okFaction and faction=="Horde") and "CleanseSceneHorde" or "CleanseScene"))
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
    row.spell=ui.label(p,"",412,y-6,"GameFontDisableSmall",280)
    f.cleanseRows[i]=row
  end
  f.cleanseAbolishInfo=ui.label(p,"",252,-225,"GameFontDisableSmall",430)
  f.cleanseTiles[#f.cleanseTiles+1]=noTile(p,22,-262,672,30)
  f.cleanseBorder=ui.check(p,"Border colour by type",268,-250,function(c)
    B.db.cleanseBorder=c:GetChecked()==true; B:UpdateOverlay(); B:UpdateCleansePage()
  end)
  f.cleanseBorderSwatch=p:CreateTexture(nil,"ARTWORK"); f.cleanseBorderSwatch:SetSize(10,10)
  f.cleanseBorderSwatch:SetPoint("TOPLEFT",250,-257); f.cleanseBorderSwatch:SetColorTexture(.4,.42,.44,1)
  f.cleanseBorderGlow=p:CreateTexture(nil,"OVERLAY"); f.cleanseBorderGlow:SetSize(20,20)
  f.cleanseBorderGlow:SetPoint("CENTER",f.cleanseBorderSwatch,"CENTER")
  f.cleanseBorderGlow:SetTexture(T.media.."ModernSquareGlowSoft")
  section(ui,p,"Who",12,-294,692,72)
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
  f.cleanseSoundShortcut=ui.button(page,"Sound settings",566,-40,138,function() f.selectTab(tabs.Appearance); B:SetAppearanceView("binding") end); f.cleanseSoundShortcut:SetHeight(20)
  p=f.cleansePanes.cleansing
  -- Class applicability is separate from whether the spell has been learned.
  local class=A.Class("player"); local resurrectionApplies=class=="DRUID" or REVIVE[class or ""]~=nil
  f.cleanseRevivePane=CreateFrame("Frame",nil,p); f.cleanseRevivePane:SetPoint("TOPLEFT",0,0); f.cleanseRevivePane:SetSize(712,740)
  f.cleanseRevivePane:SetShown(resurrectionApplies); p=f.cleanseRevivePane
  -- Primary recipients first, secondary choices on their own row.
  section(ui,p,"Resurrection",12,-380,692,90)
  for _,col in ipairs({{22,190},{220,140},{368,140},{516,178}}) do noTile(p,col[1],-410,col[2],32) end
  noTile(p,22,-436,330,32)
  f.reviveEnable=ui.check(p,"Offer resurrection",30,-409,function(c)
    if A.Combat() then return end
    B.db.reviveEnabled=c:GetChecked()==true; B:RequestRefresh("revive toggled",0); B:UpdateCleansePage()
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
  local recovered=resurrectionApplies and 0 or 104
  f.cleanseNeverPane=CreateFrame("Frame",nil,p); f.cleanseNeverPane:SetPoint("TOPLEFT",0,recovered); f.cleanseNeverPane:SetSize(712,740)
  p=f.cleanseNeverPane
  section(ui,p,"Never cleanse (shared by all your characters)",12,-484,692,206+recovered)
  f.cleanseInput=ui.editbox(p,26,-522,260,false); f.cleanseInput:SetMaxLetters(80)
  local function add()
    local text=f.cleanseInput:GetText()
    if A.Text(text) then B:SetCleanseNever(text,true); f.cleanseInput:SetText(""); f.cleanseInput:ClearFocus(); B:UpdateCleansePage() end
  end
  f.cleanseInput:SetScript("OnEnterPressed",add)
  f.cleanseInput:SetScript("OnEscapePressed",function(s) s:ClearFocus() end)
  ui.button(p,"Add",298,-520,90,add)
  ui.label(p,"Type the debuff's name, or right-click a cleanse reminder to add it.",400,-526,"GameFontDisableSmall",290)
  f.cleanseScroll=CreateFrame("ScrollFrame",nil,p,"UIPanelScrollFrameTemplate")
  f.cleanseRestore=ui.button(p,"Restore built-in entries",486,-490,204,function()
    if A.Combat() then return end
    for id in pairs(B:CleanseBuiltInAllowed()) do B:SetCleanseBuiltInAllowed(id,false) end
    B:UpdateCleansePage()
  end)
  f.cleanseRestore:SetHeight(20)
  f.cleanseScroll:SetPoint("TOPLEFT",26,-554); f.cleanseScroll:SetSize(640,122+recovered)
  f.cleanseList=CreateFrame("Frame",nil,f.cleanseScroll); f.cleanseList:SetSize(640,122+recovered); f.cleanseScroll:SetScrollChild(f.cleanseList)
  f.cleanseListRows={}
  function f.cleanseRow(index)
    local row=f.cleanseListRows[index]; if row then return row end
    row=CreateFrame("Frame",nil,f.cleanseList); row:SetSize(640,28); row:SetPoint("TOPLEFT",0,-(index-1)*30)
    row.icon=row:CreateTexture(nil,"ARTWORK"); row.icon:SetSize(22,22); row.icon:SetPoint("LEFT",4,0); row.icon:SetTexCoord(.08,.92,.08,.92)
    row.text=ui.label(row,"",34,-7,"GameFontHighlight",330)
    row.note=ui.label(row,"",370,-8,"GameFontDisableSmall",160)
    row.remove=ui.button(row,"Remove",540,-2,96,function()
      if A.Combat() then return end
      if row.builtInID then B:SetCleanseBuiltInAllowed(row.builtInID,true)
      elseif row.name then B:SetCleanseNever(row.name,false) end
      B:UpdateCleansePage()
    end)
    f.cleanseListRows[index]=row; return row
  end
  self:SetCleanseView(self.cleanseView or "cleansing")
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
  local names={}
  for _,spec in ipairs(self:CleanseClassSpells(kind) or {}) do
    if known(spec[1]) then local name=spellInfo(spec[1]); if name then names[#names+1]=name end end
  end
  return names
end
function B:UpdateCleansePage()
  local f=self.options
  if not f or not f.cleanseEnable then return end
  local d=self.db
  f.cleanseEnable:SetChecked(d.cleanseEnabled==true)
  if f.reviveEnable then
    local class=A.Class("player")
    local can=self:CanRevive(); local druid=class=="DRUID"
    local supported=druid or REVIVE[class or ""]~=nil
    local normal=self:ReviveSpell(false)
    f.reviveEnable:SetChecked(supported and d.reviveEnabled==true); f.reviveEnable:SetEnabled(supported)
    f.reviveGroup:SetChecked(d.reviveGroup~=false); f.reviveGroup:SetEnabled(supported and d.reviveEnabled==true)
    f.reviveTarget:SetChecked(d.reviveTarget~=false); f.reviveTarget:SetEnabled(supported and d.reviveEnabled==true)
    -- One line only: the Rebirth switch and the note share a spot (GitHub issue #4).
    f.reviveRebirth:SetShown(druid); f.reviveRebirth:SetChecked(d.reviveRebirth==true); f.reviveRebirth:SetEnabled(druid)
    local note=""
    if not can then note=supported and self:Text("Not learned yet") or self:Text("Your class can't resurrect.")
    elseif not druid and normal then note=self:Text("Uses %s",(spellInfo(normal))) end
    f.reviveNote:SetText(note); f.reviveNote:SetShown(not druid)
    -- Only meaningful for a class that can both cleanse and resurrect; the saved choice is kept either way.
    local canCleanse=SPELLS[class or ""]~=nil
    f.cleanseFirst:SetShown(canCleanse and supported); f.cleanseFirst:SetChecked(d.cleanseFirst==true); f.cleanseFirst:SetEnabled(not A.Combat())
  end
  for _,row in ipairs(f.cleanseRows) do
    local classCan=self:CleanseClassSpells(row.kind)~=nil
    local names=classCan and knownNames(self,row.kind) or {}
    row.check:SetChecked(classCan and d.cleanseTypes[row.kind]~=false)
    row.check:SetEnabled(classCan)
    row.swatch:SetAlpha(classCan and 1 or .3)
    row.spell:SetText(not classCan and self:Text("Your class can't remove this") or #names==0 and self:Text("Not learned yet") or table.concat(names,", "))
  end
  if f.cleanseBorderGlow then
    local color=self.CleanseColors.Magic
    for _,kind in ipairs(TYPE_ORDER) do if self:CleanseClassSpells(kind) then color=self.CleanseColors[kind]; break end end
    f.cleanseBorderGlow:SetVertexColor(color[1],color[2],color[3],1)
    f.cleanseBorderGlow:SetShown(d.cleanseBorder==true)
  end
  local class=A.Class("player")
  f.cleanseAbolishInfo:SetShown(class=="DRUID" or class=="PRIEST")
  f.cleanseAbolishInfo:SetText(self:Text(class=="PRIEST" and "Uses Abolish Disease when learned; otherwise Cure Disease." or "Uses Abolish Poison when learned; otherwise Cure Poison."))
  for key,check in pairs(f.cleanseWho) do check:SetChecked(key=="cleanseNearby" and d[key]==true or key~="cleanseNearby" and d[key]~=false) end
  f.cleanseBorder:SetChecked(d.cleanseBorder~=false)
  -- Never list: built-in entries first (locked), then the shared list, by name.
  local entries={}; local allowed=self:CleanseBuiltInAllowed(); local icons=self:CleanseNeverIcons()
  local fallback="Interface\\Icons\\Spell_Holy_DispelMagic"
  local anyAllowed=false
  for id,entry in pairs(B.CleanseBuiltInNever) do
    if allowed[id] then anyAllowed=true
    else entries[#entries+1]={name=entry.name,builtInID=id,note=self:Text(entry.note),icon=A.Call(C_Spell and C_Spell.GetSpellTexture,id),sort="0"..entry.name:lower()} end
  end
  for key,name in pairs(self:CleanseNeverList()) do entries[#entries+1]={name=type(name)=="string" and name or key,note="",icon=icons[key],sort="1"..key} end
  table.sort(entries,function(a,b) return a.sort<b.sort end)
  for i,entry in ipairs(entries) do
    local row=f.cleanseRow(i); row.name=entry.name; row.builtInID=entry.builtInID
    row.icon:SetTexture((A.Number(entry.icon) or A.Text(entry.icon)) and entry.icon or fallback)
    row.text:SetText(entry.name); row.note:SetText(entry.note); row.remove:Show(); row:Show()
  end
  f.cleanseRestore:SetShown(anyAllowed)
  for i=#entries+1,#f.cleanseListRows do f.cleanseListRows[i]:Hide() end
  f.cleanseList:SetHeight(math.max(150,#entries*30))
end
