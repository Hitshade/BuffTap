-- This Source Code Form is subject to the terms of the Mozilla Public
-- License, v. 2.0. See LICENSE-MPL-2.0.txt.
local _,B=...
local A=B.API
local function L(key,...) return B:Text(key,...) end

-- One small icon for situational reminders. No binding, wheel or macro is ever attached to it.
-- Changing gear is not protected, so gear uses an ordinary button. Using an item or casting is, so that has a secure
-- twin in the same spot: filled in only outside combat, and emptied and hidden by the game when combat starts.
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
local function tooltip(s)
  if A.Combat() or not GameTooltip or not s.action then return end
  local action=s.action
  GameTooltip:SetOwner(s,"ANCHOR_RIGHT"); GameTooltip:SetText(B:PlaceActionTitle(action),1,0.82,0.1)
  for i=2,#(B.placeDue or {}) do GameTooltip:AddLine(L("Next: %s",B:PlaceActionTitle(B.placeDue[i])),0.8,0.82,0.86,true) end
  if action.note=="unbound" then GameTooltip:AddLine(L("Wearing it may bind it to you, so BuffTap waits for your click."),1,0.8,0.4,true)
  elseif action.note=="failed" then GameTooltip:AddLine(L("The automatic change did not work. Click to try again."),1,0.8,0.4,true) end
  local remind=action.kind~="back" and (action.rule.how=="remind" or s.unsafe or s.refused)
  local text
  if action.kind=="spell" then text=remind and "Cast it yourself. Right-click: hide until you leave. Drag to move." or "Left-click: cast it. Right-click: hide until you leave. Drag to move."
  elseif action.kind=="use" then text=remind and "Use it yourself. Right-click: hide until you leave. Drag to move." or "Left-click: use it. Right-click: hide until you leave. Drag to move."
  elseif action.hands then text=remind and "Put your weapons back on yourself. Right-click: hide until you fish again. Drag to move." or "Left-click: put your weapons back on. Right-click: hide until you fish again. Drag to move."
  elseif action.kind=="back" then text="Left-click: put it back on. Right-click: hide. Drag to move."
  else text=remind and "Put it on yourself. Right-click: hide until you leave. Drag to move." or "Left-click: put it on. Right-click: hide until you leave. Drag to move." end
  GameTooltip:AddLine(L(text),0.8,0.8,0.8,true)
  GameTooltip:Show()
end
local function build(name,secure)
  local f=CreateFrame("Button",name,UIParent,secure and "SecureActionButtonTemplate,SecureHandlerStateTemplate,BackdropTemplate" or "BackdropTemplate")
  f:Hide(); f.secureUse=secure
  f:SetSize(40,40); B:SetGameplayLayer(f,"place"); f:SetClampedToScreen(true); f:SetMovable(true)
  f:RegisterForDrag("LeftButton"); f:RegisterForClicks("LeftButtonUp","RightButtonUp")
  f.icon=f:CreateTexture(nil,"ARTWORK"); f.icon:SetAllPoints(f); f.art=f.icon
  f.count=f:CreateFontString(nil,"OVERLAY","NumberFontNormal"); f.count:SetPoint("BOTTOMRIGHT",-2,2)
  f.label=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); f.label:SetPoint("TOP",f,"BOTTOM",0,-4)
  f.label:SetWidth(180); f.label:SetJustifyH("CENTER"); f.label:SetWordWrap(true)
  f:SetScript("OnDragStart",function(s)
    if A.Combat() then return end
    -- Letting go after a drag must never use the item.
    if secure then disarm(s) end
    B:HoldPlaceEffects() -- only what this icon offers is let go
    s.dragged=true; s.dragging=true; s:StartMoving()
  end)
  f:SetScript("OnDragStop",function(s)
    if secure and A.Combat() then s.dragging=nil; return end
    s:StopMovingOrSizing(); s.dragging=nil
    local x,y=s:GetCenter(); local px,py=UIParent:GetCenter()
    if A.Number(x) and A.Number(y) and A.Number(px) and A.Number(py) then B.db.placeX=x-px; B.db.placeY=y-py end
    if secure then B:QueuePlaces(.2) else B:UpdatePlaceIcon() end
  end)
  f:SetScript("OnMouseDown",function(s) if not s.dragging then s.dragged=nil end end)
  if secure then
    f:SetAttribute("useOnKeyDown",false)
    for _,key in ipairs({"checkselfcast","checkfocuscast","checkmouseovercast"}) do f:SetAttribute(key,false) end
    f:SetAttribute("_onstate-safety",SAFETY)
    -- Without the driver nothing would clear the button in combat, so it then only reminds.
    local ok,answer=false,nil
    if type(RegisterStateDriver)=="function" then ok,answer=pcall(RegisterStateDriver,f,"safety",CONDITION) end
    f.unsafe=not ok or answer==false
    -- The icon can be a moment old, so the rule, the place and the item are checked again on the click itself.
    f:SetScript("PreClick",function(s,button)
      s.used=nil; B.placeClick=nil
      if A.Combat() or button~="LeftButton" then return end
      local current=not s.dragged and s.action and s:GetAttribute("state-safety")~="blocked" and B:CurrentPlaceAction(s.action)
      -- The button must still hold exactly what is due now, and the rule must still allow a click.
      local armed=current and current.rule.how~="remind" and s:GetAttribute("unit")==(not current.weapon and "player" or nil)
        and s:GetAttribute("target-slot")==((current.weapon and 16) or nil) and
        (current.kind=="spell" and s:GetAttribute("type1")=="spell" and s:GetAttribute("spell")==current.spell and not s:GetAttribute("item")
        or current.kind=="use" and s:GetAttribute("type1")=="item" and s:GetAttribute("item")=="item:"..current.item and not s:GetAttribute("spell"))
      if armed then s.used=current; B:OpenPlaceClick(current) else disarm(s); B:HoldPlaceEffects(); B:QueuePlaces(.05) end
    end)
    f:SetScript("PostClick",function(s,button)
      B:ClosePlaceClick()
      local used=s.used; s.used=nil
      if s.dragged then s.dragged=nil; return end
      if A.Combat() or not s.action then return end
      if GameTooltip then GameTooltip:Hide() end
      if button=="RightButton" then B:HidePlaceAction(s.action) elseif used then B:PlaceUsed(used) end
    end)
  else
    f:SetScript("OnClick",function(s,button)
      if s.dragged then s.dragged=nil; return end
      if A.Combat() or not s.action then return end
      if GameTooltip then GameTooltip:Hide() end
      if button=="RightButton" then B:HidePlaceAction(s.action) else B:PlaceClick(s.action) end
    end)
  end
  if secure then f:HookScript("OnHide",function() B:HoldPlaceEffects() end) end
  f:SetScript("OnEnter",tooltip)
  f:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  return f
end
function B:UpdatePlaceIcon(combat)
  local d=self.db; local due=self.placeDue; local action=due and due[1]
  local locked=A.Combat()
  local secure=action and (action.kind=="use" or action.kind=="spell") or false
  local show=action and not combat and not locked and d.enabled and d.placeEnabled==true and not self.editModeActive
    and (A.Call(IsMounted)==true or not self:Stealthed()) -- nobody rides in stealth, whatever the game reports
  for _,f in ipairs({self.placeIcon or false,self.placeUseIcon or false}) do
    -- In combat the game itself has already emptied and hidden the secure one.
    if f and not (locked and f.secureUse) then
      if f.dragging and show then self:HoldPlaceEffects(); return end
      if f.dragging then f:StopMovingOrSizing(); f.dragging=nil; f.dragged=nil end
      if not show or secure~=(f.secureUse==true) then
        if f.secureUse then disarm(f); f.refused=nil end
        f.action=nil; f:Hide()
      end
    end
  end
  if not show then self:HoldPlaceEffects(); return end
  local f
  if secure then self.placeUseIcon=self.placeUseIcon or build("BuffTapSituationalUse",true); f=self.placeUseIcon
  else self.placeIcon=self.placeIcon or build("BuffTapSituationalReminder"); f=self.placeIcon end
  self:SetGameplayLayer(f,"place")
  if self.ApplyIconStyle then self:ApplyIconStyle(f,f.icon,d.iconStyle=="modern" and "modern" or "classic") end
  f.action=action
  f:ClearAllPoints(); f:SetPoint("CENTER",UIParent,"CENTER",d.placeX,d.placeY); f:SetSize(d.placeSize,d.placeSize)
  f:SetAlpha(A.Number(d.opacity) and d.opacity or 1)
  f.icon:SetTexture(action.kind=="spell" and action.icon or self:IconFor(action.item,nil,action.found and action.found.icon))
  f.count:SetText(#due>1 and tostring(#due) or ""); f.count:SetShown(#due>1)
  f.label:SetText(d.placeShowName and self:PlaceActionTitle(action) or ""); f.label:SetShown(d.placeShowName==true)
  if f.secureUse then
    disarm(f)
    if action.rule.how~="remind" and not f.unsafe and action.kind=="spell" then
      f:SetAttribute("spell",action.spell); f:SetAttribute("unit","player"); f:SetAttribute("type1","spell")
    elseif action.rule.how~="remind" and not f.unsafe then
      f:SetAttribute("item","item:"..action.item)
      if action.weapon then f:SetAttribute("target-slot",16) else f:SetAttribute("unit","player") end
      f:SetAttribute("type1","item")
    end
    -- An action the button didn't take can't be clicked, so it must not hold anything back either.
    local item,spell=action.kind=="use" and "item:"..action.item or nil,action.kind=="spell" and action.spell or nil
    f.refused=action.rule.how~="remind" and not f.unsafe and not (f:GetAttribute("type1")==(spell and "spell" or "item") and f:GetAttribute("item")==item and f:GetAttribute("spell")==spell
      and f:GetAttribute("unit")==(not action.weapon and "player" or nil) and f:GetAttribute("target-slot")==(action.weapon and 16 or nil)) or nil
    if f.refused then disarm(f) end
  end
  f:Show()
  local effect=action.kind=="use" and action.effect
  local armed=f.secureUse and f:IsShown() and f:GetAttribute("type1")=="item" and f:GetAttribute("state-safety")~="blocked"
  -- Everything still waiting behind this icon counts too, so the main reminder doesn't offer another flask first.
  local waiting={}
  local broken=self.placeUseIcon and (self.placeUseIcon.unsafe or f.secureUse and (f.refused or f:GetAttribute("state-safety")=="blocked"))
  if not broken then for _,other in ipairs(due) do if other~=action and other.kind=="use" and other.effect and other.rule.how~="remind" then waiting[#waiting+1]=other.effect end end end
  -- What waits behind a gear icon needs the clickable one, so its safety is known before it speaks for anything.
  if waiting[1] and not self.placeUseIcon then self.placeUseIcon=build("BuffTapSituationalUse",true) end
  self:HoldPlaceEffects(armed and effect or nil,waiting)
end
