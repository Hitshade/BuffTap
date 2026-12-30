-- This Source Code Form is subject to the terms of the Mozilla Public
-- License, v. 2.0. See LICENSE-MPL-2.0.txt.
local _,B=...
local A=B.API

-- Situational rules set to "Use my BuffTap reminder" are offered on the main reminder, so the normal key, wheel or
-- macro runs them. Using an item or casting is armed on the secure button like any other action. Changing gear is not
-- protected, so for gear the button stays empty and the press itself makes the change.

local MOUNTED_OK="[combat][@player,dead][vehicleui][petbattle] blocked; ready"
local NORMAL="[combat][@player,dead][mounted][vehicleui][petbattle] blocked; ready"
-- The main button is shut off while riding. That is lifted only while a situational action is on it.
local function allowMounted(self,allow)
  local b=self.button
  if not b or not b.safetyInstalled or A.Combat() or (b.mountedAllowed or false)==allow then return true end
  local ok,result=pcall(RegisterStateDriver,b,"safety",allow and MOUNTED_OK or NORMAL)
  if ok and result~=false then
    b.mountedAllowed=allow or nil; b.mountedAt=allow and GetTime() or nil; self.placeDriverTries=nil
    if allow then self:QueuePlaces(1.05) end -- see whether the button really opened
    return true
  end
  -- Which rule is active is not known now, so nothing is armed until one is confirmed.
  b.mountedAllowed="unknown"
  self.placeDriverTries=math.min(5,(self.placeDriverTries or 0)+1)
  if allow then self.placeMountFailed=self:PlaceBackoff(self.placeMountFailed) end
  return false
end
-- A failed step is tried again after 10 seconds, then less often, up to a minute.
function B:PlaceBackoff(last)
  local tries=math.min(4,(last and last.tries or 0)+1)
  return {tries=tries,untilAt=GetTime()+math.min(60,10*2^(tries-1))}
end
function B:PlaceActionKey(place) return place.kind..":"..tostring(place.rule and place.rule.id or "slot"..tostring(place.slot)) end
-- True while the main button may be able to run rules at all.
function B:PlaceRouteOpen()
  local b=self.button
  if not b or self.setupError or self.bindingError or b.mountedAllowed=="unknown" then return false end
  local ready=b:GetAttribute("state-safety")=="ready"
  if A.Call(IsMounted)~=true then return ready end
  if self.placeMountFailed and GetTime()<self.placeMountFailed.untilAt then return false end
  -- Riding blocks the button until a rule is put on it, so that alone does not count. Once riding is allowed and the
  -- game has had a second to notice, a blocked button is blocked for some other reason, like a vehicle.
  return b.mountedAllowed~=true or ready or GetTime()<(b.mountedAt or 0)+1
end
-- Keeps track of whether the button really opened while riding. "look" asks for another check at that time.
function B:CheckPlaceMount(look)
  local b,now=self.button,GetTime()
  if A.Call(IsMounted)~=true then self.placeMountFailed=nil; return end
  if b and b.mountedAllowed==true then
    if b:GetAttribute("state-safety")=="ready" then self.placeMountFailed=nil
    elseif now<(b.mountedAt or 0)+1 then look(b.mountedAt+1.05)
    elseif not self.placeMountFailed or now>=self.placeMountFailed.untilAt then self.placeMountFailed=self:PlaceBackoff(self.placeMountFailed) end
  end
  local failed=self.placeMountFailed
  if failed and now<failed.untilAt then look(failed.untilAt+.05)
  elseif failed and not failed.over then failed.over=true; self:RequestRefresh("situational",0) end
end
-- The same question for one rule, whose own item or spell may have failed to go on the button.
function B:PlaceCanQueue(key)
  local failed=self.placeArmFailed and self.placeArmFailed[key]
  return not (failed and GetTime()<failed.untilAt) and self:PlaceRouteOpen()
end
local commit=B.Commit
local function send(self,action,...)
  if not allowMounted(self,action~=nil and action.source=="place" and A.Call(IsMounted)==true) then
    commit(self,nil,"secure state registration failed")
    self:ScheduleRefresh(2^self.placeDriverTries,"secure state retry")
    return
  end
  local result=commit(self,action,...)
  if action and action.source=="place" and not A.Combat() then
    local key=self:PlaceActionKey(action.place)
    if self.action==action then if self.placeArmFailed then self.placeArmFailed[key]=nil end
    elseif self.reason=="situational action verification failed" then
      -- Everything else gets its turn while this one can't go on the button.
      self.placeArmFailed=self.placeArmFailed or {}
      self.placeArmFailed[key]=self:PlaceBackoff(self.placeArmFailed[key])
      self:RequestRefresh("situational",0); self:QueuePlaces(.05)
    end
  end
  return result
end
function B:Commit(action,...)
  local result=send(self,action,...)
  -- The separate icon takes over while the main button can't run rules, and hands them back afterwards.
  -- While something else, or nothing, is on the main reminder, its rules are not what you hear or see.
  if self.placeWatching and not (self.action and self.action.source=="place") then self:PlaceQueueUnseen() end
  if self.placeWatching and not A.Combat() and self.placeRouteWas~=self:PlaceRouteOpen() then self:QueuePlaces(.05) end
  return result
end

local function wanted(action)
  local place=action.place
  if place.kind=="spell" then return "spell",place.spell,nil,"player",nil end
  if place.kind=="use" then return "item",nil,"item:"..place.item,not place.weapon and "player" or nil,place.weapon and 16 or nil end
end
function B:PlacePayloadMatches(action)
  local b=self.button; local kind,spell,item,unit,slot=wanted(action)
  return b:GetAttribute("type1")==kind and b:GetAttribute("spell")==spell and b:GetAttribute("item")==item
    and b:GetAttribute("unit")==unit and b:GetAttribute("target-slot")==slot and b:GetAttribute("macrotext")==nil
    and b:GetAttribute("target-bag")==nil and b:GetAttribute("target-bag1")==nil and b:GetAttribute("target-slot1")==nil
end
function B:ArmPlaceQueue(action)
  local b=self.button; local kind,spell,item,unit,slot=wanted(action)
  b:SetAttribute("spell",spell); b:SetAttribute("item",item); b:SetAttribute("unit",unit); b:SetAttribute("target-slot",slot); b:SetAttribute("type1",kind)
  if self:PlacePayloadMatches(action) then return true end
  for _,key in ipairs({"type1","spell","item","unit","target-slot"}) do b:SetAttribute(key,nil) end
  return false
end
-- The reminder can be a moment old, so the rule, place and item are checked again on the press itself.
function B:ValidatePlaceQueue(action)
  self.button.placePress=nil
  -- Gear leaves the button empty, which is also how a blocked button looks, so the state is checked by name.
  if self.button:GetAttribute("state-safety")~="ready" or self:PlaceCasting() then return false end
  local current=self:CurrentPlaceAction(action.place)
  if not current or not current.queue or self.placeQueueBusy or not self:PlacePayloadMatches(action) then return false end
  self.button.placePress={action=action,current=current}
  self:OpenPlaceClick(current)
  return true
end
function B:RunPlaceQueue(action,down)
  if down==true and self.button:GetAttribute("useOnKeyDown")==false then return end -- the release does it
  local press=self.button.placePress; self.button.placePress=nil
  if not press or press.action~=action or self.button:GetAttribute("state-safety")~="ready" then return end
  local current=press.current
  if current.kind=="use" or current.kind=="spell" then self:PlaceUsed(current) else self:PlaceClick(current) end
  self:RequestRefresh("post-click",.12)
end

local function placeAction(self)
  local place
  for _,p in ipairs(self.placeQueueDue or {}) do if self:PlaceCanQueue(self:PlaceActionKey(p)) then place=p; break end end
  -- While mounted or resting the normal checks stop before they look for a cast, so it is checked here.
  if not place or self:PlaceCasting() or self:ActionPauseReason({source="place"}) or A.Call(UnitIsDeadOrGhost,"player")~=false then return nil end
  local weapon=place.kind=="use" and place.weapon and 16 or nil
  return {source="place",place=place,key="place:"..self:PlaceActionKey(place),
    id=place.spell or place.item,slot=place.slot or weapon,name=self:PlaceActionTitle(place),
    icon=place.kind=="spell" and place.icon or self:IconFor(place.item,nil,place.found and place.found.icon),
    target="player",targetGUID=A.Call(UnitGUID,"player"),targetName="",secureType=place.kind=="spell" and "spell" or place.kind=="use" and "item" or "gear",
    valid=true,reason="situational rule"}
end
local WAIT={["casting / channeling"]=true,["cast/channel state unreadable"]=true,eating=true,disabled=true,["waiting to restore previous form"]=true}
-- Class buffs, cleanses and resurrections come first. Situational rules come before consumables, weapons, helpers and Nearby.
local baseSelect=B.Select
function B:Select()
  local action,reason=baseSelect(self)
  local optional=action and (action.manual or action.nearby or action.source=="consumable" or action.source=="tracking"
    or action.source=="weapon-reminder" or action.source=="readiness")
  if action and not optional or not action and WAIT[reason] then return action,reason end
  -- One use at a time: nothing else is offered until the last one is settled, so a fast wheel can't use two.
  if self.placeQueueBusy then return nil,"situational item in use" end
  local place=placeAction(self)
  if place then return place,"situational rule ready" end
  return action,reason
end
local baseValidate=B.Validate
function B:Validate(action)
  if action and action.source=="place" then
    local paused=self:ActionPauseReason(action); if paused then return false,paused end
    return self:CurrentPlaceAction(action.place)~=nil,"situational rule changed"
  end
  return baseValidate(self,action)
end
