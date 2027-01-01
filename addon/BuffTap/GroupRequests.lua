-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
local _,B=...
local A=B.API

-- Nearby rows retain their nameplate token; prove current group membership by matching the roster GUID.
function B:GroupRequestRecipient(entry)
  if not entry or not A.Text(entry.guid) or not A.Text(entry.unit)
    or A.Call(UnitGUID,entry.unit)~=entry.guid or A.Class(entry.unit)~=entry.class then return false end
  local raid=A.Call(IsInRaid)
  if raid~=true and raid~=false or A.Call(IsInGroup)~=true then return false end
  local count=A.Call(raid and GetNumGroupMembers or GetNumSubgroupMembers)
  if not A.Number(count) or count%1~=0 or count<1 or count>(raid and 40 or 4) then return false end
  for i=1,count do
    local unit=(raid and "raid" or "party")..i
    if A.Call(UnitExists,unit)==true and A.Call(UnitGUID,unit)==entry.guid then
      return A.Class(unit)==entry.class and A.Call(UnitIsUnit,unit,"player")==false
        and A.Call(UnitIsConnected,unit)==true and A.Call(UnitIsDeadOrGhost,unit)==false
    end
  end
  return false
end

-- Party and raid members whose class buffs you are missing, read from the group roster.
-- Unlike Nearby rows this needs no friendly nameplates, so it also works in dungeons.
-- Class and level are only a hint: whether someone has learned a spell cannot be read.
local MAX_TOOLTIP_PROVIDERS=5
function B:GroupRequestProviders()
  local out={}
  if not self.db or not self.db.enabled or self.db.groupRequests~=true or A.Combat() then return out end
  local raid=A.Call(IsInRaid)
  if raid~=true and raid~=false or A.Call(IsInGroup)~=true then return out end
  local count=A.Call(raid and GetNumGroupMembers or GetNumSubgroupMembers)
  if not A.Number(count) or count%1~=0 or count<1 then return out end
  for i=1,math.min(count,raid and 40 or 4) do
    local unit=(raid and "raid" or "party")..i
    local guid,name,class=A.Call(UnitGUID,unit),A.Call(UnitName,unit),A.Class(unit)
    if A.Text(guid) and A.Text(name) and A.Text(class) and A.Call(UnitIsUnit,unit,"player")==false
      and not (self.BlockReason and self:BlockReason(unit)) then
      local entry={unit=unit,guid=guid,name=name,surname=self:NearbySurname(unit),class=class,actions={},order=0,roster=true,groupRequest=true}
      local list=self:RequestableBuffs(entry,"group")
      if list then out[#out+1]={entry=entry,buffs=list} end
    end
  end
  return out
end

-- Optional: in a five-player dungeon, ask in group chat instead of whispering.
function B:GroupRequestChannel(entry)
  if not self.db or self.db.groupRequestPartyChat~=true or not entry then return nil end
  if A.Call(IsInRaid)~=false or A.Call(IsInGroup)~=true then return nil end
  local inside,kind=false,nil
  pcall(function() inside,kind=IsInInstance() end)
  if not A.Public(inside) or not A.Public(kind) or inside~=true or kind~="party" then return nil end
  if not self:GroupRequestRecipient(entry) then return nil end
  local instance=LE_PARTY_CATEGORY_INSTANCE and A.Call(IsInGroup,LE_PARTY_CATEGORY_INSTANCE)
  if instance==true then return "INSTANCE_CHAT" end
  return "PARTY"
end

-- Tooltip lines for the main button and the minimap/Broker icon. Display only; never sends anything.
function B:AddGroupProviderLines(tooltip)
  if not tooltip or type(tooltip.AddLine)~="function" then return false end
  local providers=self:GroupRequestProviders()
  if #providers==0 then return false end
  tooltip:AddLine(self:Text("Your group may be able to buff you:"),1,.82,0,true)
  for i,provider in ipairs(providers) do
    if i>MAX_TOOLTIP_PROVIDERS then
      tooltip:AddLine(self:Text("...and %d more",#providers-MAX_TOOLTIP_PROVIDERS),.75,.75,.75); break
    end
    local names={}
    for _,def in ipairs(provider.buffs) do names[#names+1]=A.Call(C_Spell and C_Spell.GetSpellName,def.ranks[#def.ranks]) or def.name end
    local color=RAID_CLASS_COLORS and RAID_CLASS_COLORS[provider.entry.class]
    local r,g,b=1,1,1
    if color then r,g,b=color.r,color.g,color.b end
    tooltip:AddLine(provider.entry.name..": "..table.concat(names,", "),r,g,b,true)
  end
  if self:ModuleOn("nearby") and self.db.nearbyEnabled then
    tooltip:AddLine(self:Text("Ask them from the Nearby list. Learned spells cannot be checked."),.65,.65,.65,true)
  else
    tooltip:AddLine(self:Text("Learned spells cannot be checked."),.65,.65,.65,true)
  end
  return true
end

-- Nearby: add roster members you could ask, even without a visible nameplate.
local nearbyPlayers=B.NearbyPlayers
function B:NearbyPlayers()
  local out=nearbyPlayers(self)
  if not self:ModuleOn("nearby") or not self.db.enabled or not self.db.nearbyEnabled or A.Combat() then return out end
  if not self.db.nearbyShowAll and self.NearbyPauseReason and self:NearbyPauseReason() then return out end
  local seen={}
  for _,entry in ipairs(out) do seen[entry.guid]=true end
  for _,provider in ipairs(self:GroupRequestProviders()) do
    local entry=provider.entry
    if not seen[entry.guid] then
      seen[entry.guid]=true; entry.order=self.nearbyOrder and self.nearbyOrder[entry.guid] or 0
      out[#out+1]=entry
      self.nearbyCounts.total=self.nearbyCounts.total+1
    end
  end
  return out
end
