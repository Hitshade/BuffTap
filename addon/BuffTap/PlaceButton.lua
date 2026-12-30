-- This Source Code Form is subject to the terms of the Mozilla Public
-- License, v. 2.0. See LICENSE-MPL-2.0.txt.
local _,B=...
local A=B.API
local function L(key,...) return B:Text(key,...) end

-- What every clickable situational row shares: its wording, what it holds and when it lets go. Using an item or casting
-- is protected, so a row is filled in only outside combat, and emptied and hidden by the game when combat starts.
local SAFETY=[[
  if newstate == "blocked" then
    self:SetAttribute("type1",nil); self:SetAttribute("item",nil); self:SetAttribute("spell",nil)
    self:SetAttribute("unit",nil); self:SetAttribute("target-slot",nil)
    self:Hide()
  end
]]
local CONDITION="[combat][@player,dead][vehicleui][petbattle][stealth] blocked; ready"

function B:PlaceActionTitle(action)
  if action.kind=="spell" then return L("Cast %s",action.name) end
  local name=self:PlaceItemName(action.item)
  if action.kind=="use" then return action.weapon and L("Put %s on your weapon",name) or L("Use %s",name) end
  return (action.kind=="back" or action.hands) and L("Put %s back on",name) or L("Wear %s",name)
end
local function disarm(f)
  if A.Combat() then return end
  for _,key in ipairs({"type1","item","spell","unit","target-slot"}) do f:SetAttribute(key,nil) end
end
-- Puts exactly this action on a secure button, or leaves it empty.
function B:ArmPlaceButton(f,action)
  if A.Combat() then return end
  disarm(f); f.refused=nil
  if not action or action.kind~="use" and action.kind~="spell" then return end
  if action.rule.how=="remind" or f.unsafe then return end
  if f:GetAttribute("state-safety")=="blocked" then return end -- filled in again once the game allows it
  if action.kind=="spell" then
    f:SetAttribute("spell",action.spell); f:SetAttribute("unit","player"); f:SetAttribute("type1","spell")
  else
    f:SetAttribute("item","item:"..action.item)
    if action.weapon then f:SetAttribute("target-slot",16) else f:SetAttribute("unit","player") end
    f:SetAttribute("type1","item")
  end
  -- An action the button didn't take can't be clicked, so it must not hold anything back either.
  local item=action.kind=="use" and "item:"..action.item or nil
  local spell=action.kind=="spell" and action.spell or nil
  f.refused=not (f:GetAttribute("type1")==(spell and "spell" or "item")
    and f:GetAttribute("item")==item and f:GetAttribute("spell")==spell
    and f:GetAttribute("unit")==(not action.weapon and "player" or nil)
    and f:GetAttribute("target-slot")==(action.weapon and 16 or nil)) or nil
  if f.refused then disarm(f) end
end
-- The button must still hold exactly what is due now, and the rule must still allow a click.
function B:PlaceButtonArmed(f,current)
  if current.rule==nil or current.rule.how=="remind" then return false end
  if f:GetAttribute("unit")~=(not current.weapon and "player" or nil) then return false end
  if f:GetAttribute("target-slot")~=(current.weapon and 16 or nil) then return false end
  if current.kind=="spell" then
    return f:GetAttribute("type1")=="spell" and f:GetAttribute("spell")==current.spell and not f:GetAttribute("item")
  end
  return current.kind=="use" and f:GetAttribute("type1")=="item" and f:GetAttribute("item")=="item:"..current.item
    and not f:GetAttribute("spell")
end
B.PlaceButtonSafety,B.PlaceButtonCondition=SAFETY,CONDITION
-- The Situational window is the only place that shows what waits for a click. Its rows then speak for their effects.
function B:UpdatePlaceOffers(combat)
  self:UpdatePlaceWindow(combat)
  self:HoldPlaceEffects()
end
