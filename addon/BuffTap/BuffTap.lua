-- This Source Code Form is subject to the terms of the Mozilla Public
-- License, v. 2.0. If a copy of the MPL was not distributed with this
-- file, You can obtain one at https://mozilla.org/MPL/2.0/.

local ADDON,B = ...
local A = B.API
local function L(key,...) return B:Text(key,...) end
-- The report window captures command output instead of printing it to chat.
local function say(s)
  if B.outputCapture then B.outputCapture[#B.outputCapture+1]=L(s); return end
  if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff59d6b2BuffTap|r " .. L(s)) end
end
-- One reset path for the settings window and /bt reset confirm: settings plus every derived cache.
function B:ResetEverything()
  if A.Combat() then return false end
  if self.EndNearbyPicker then self:EndNearbyPicker() end
  self:ResetCharacterSettings(); self:ClearHelperDismissals(); self.helperThankSeen=nil; self.bookDirty=true
  self.resolveCache=nil; self.rankChoiceCache=nil; self.coverCache=nil; self:InvalidateRoster(); self:InvalidateAura(); self.appearance=nil
  return true
end
B.Print = say

local function publicError(err)
  return A.Public(err) and type(err)=="string" and err or "unreadable error"
end

local function guarded(label,fn)
  local ok,err=pcall(fn)
  if not ok then
    B.lastError=tostring(label)..": "..publicError(err)
    B.dirty=true
  end
  return ok
end

function B:CancelTimer(slot)
  self.timers=self.timers or {}
  local timer=self.timers[slot]
  if timer and type(timer.Cancel)=="function" then pcall(timer.Cancel,timer) end
  self.timers[slot]=nil
end

function B:StartTimer(slot,delay,callback)
  self:CancelTimer(slot)
  if C_Timer and type(C_Timer.NewTimer)=="function" then
    local timer=C_Timer.NewTimer(delay,function() self.timers[slot]=nil; callback() end)
    self.timers[slot]=timer
  elseif C_Timer and type(C_Timer.After)=="function" then C_Timer.After(delay,callback)
  else error("timer API unavailable") end
end

local function shortTime(seconds)
  seconds=math.max(0,math.floor((tonumber(seconds) or 0)+0.5))
  if seconds<60 then return tostring(seconds).."s" end
  local m=math.floor(seconds/60); local s=seconds%60
  return s>0 and (tostring(m).."m"..tostring(s).."s") or (tostring(m).."m")
end

function B:ApplyReminderVisibility()
  local b=self.button
  if not b or A.Combat() then return end
  local visible=self:ReminderShown() and not self.nearbyQuietAction
  b:SetAlpha(visible and self.db.opacity or 0)
  b:EnableMouse(visible)
  if not visible and GameTooltip then GameTooltip:Hide() end
end

function B:UpdatePulse()
  if self.ApplyIconEffect then self:ApplyIconEffect(self.button,self.action~=nil and self:ReminderShown() and not self.nearbyQuietAction) end
end

-- One initial reminder can alert; explicit presses keep an ordinary class-buff
-- sequence quiet across action changes, GCDs and brief aura-settling gaps.
-- A pause restores normal alerts. Independent helpers retain their sounds.
function B:BuffQueueSoundAllowed(action)
  local ordinary=action and not action.manual and (not action.source or action.source=='spell')
  return not (ordinary and self.buffQueueQuietUntil and GetTime()<self.buffQueueQuietUntil)
end

function B:CancelOverlayTimer()
  self:CancelTimer("overlay")
  self.overlayToken=(self.overlayToken or 0)+1
end

function B:UpdateOverlay()
  if self.UpdateBroker then self:UpdateBroker() end
  local b=self.button
  if not b then return end
  self:CancelOverlayTimer()
  local action=self.action
  if not action then
    if b.swipe then b.swipe:Hide(); b.swipeKey=nil end
    if b.nameLabel then b.nameLabel:SetText("") end
    if b.label then b.label:SetText("") end
    if b.timerLabel then b.timerLabel:SetText("") end
    if b.groupLabel then b.groupLabel:SetText("") end
    return
  end
  if b.nameLabel then b.nameLabel:SetText(self.db.showBuffName and action.name or "") end
  local targetText=self.db.showTargetName and action.targetName or ""
  local prevHasRecipient=b.hasRecipientText
  local hasRecipient=targetText~=""
  if b.label then b.label:SetText(targetText) end
  if prevHasRecipient~=hasRecipient then
    b.hasRecipientText=hasRecipient
    if (self.db.labelPosition=="left" or self.db.labelPosition=="right") and self.ApplyReminderStyle then self:ApplyReminderStyle(b) end
  end
  if b.groupLabel then
    if action.manual then b.groupLabel:SetText("!")
    else b.groupLabel:SetText(self.db.showGroupBadge and action.groupCast and (action.groupCount and not action.soloVersion and ("×"..tostring(action.groupCount)) or "G") or "") end
  end
  if b.swipe then
    local threshold=A.Number(action.threshold) and action.threshold or nil
    if A.Number(action.gcdStart) and A.Number(action.gcdDuration) and action.gcdDuration>0 and action.gcdStart+action.gcdDuration>GetTime() then
      local key="gcd:"..tostring(action.gcdStart)..":"..tostring(action.gcdDuration)
      if b.swipe.SetReverse then b.swipe:SetReverse(false) end
      if b.swipeKey~=key then b.swipeKey=key; pcall(b.swipe.SetCooldown,b.swipe,action.gcdStart,action.gcdDuration) end
      b.swipe:Show()
    elseif self.db.showSwipe and action.needState=="expiring" and type(action.remaining)=="number" and threshold and threshold>0 and action.remaining<=threshold then
      if b.swipe.SetReverse then b.swipe:SetReverse(false) end
      if not action.selectedAt then action.selectedAt=GetTime() end
      local now=action.selectedAt
      local key=tostring(action.key)..":"..tostring(action.targetGUID)..":"..tostring(now)
      if b.swipeKey~=key then b.swipeKey=key; pcall(b.swipe.SetCooldown,b.swipe,now-(threshold-action.remaining),threshold) end
      b.swipe:Show()
    else b.swipe:Hide(); b.swipeKey=nil end
  end
  if b.timerLabel then
    if self.db.showTimer and action.needState=="expiring" and type(action.remaining)=="number" then
      local elapsed=math.max(0,GetTime()-(action.selectedAt or GetTime()))
      b.timerLabel:SetText(shortTime(math.max(0,action.remaining-elapsed)))
      local token=self.overlayToken
      if C_Timer and type(C_Timer.After)=="function" then
        pcall(B.StartTimer,B,"overlay",1,function()
          guarded("overlay timer",function()
            if token==B.overlayToken and B.action==action and not A.Combat() then B:UpdateOverlay() end
          end)
        end)
      end
    else b.timerLabel:SetText("") end
  end
end

-- Setup is retried out of combat until complete: an existing frame never proves a working safety driver.
function B:CreateButton()
  if A.Combat() or (self.button and self.buttonReady) then return end
  local b=self.button
  if not b then
    local okCreate,created=pcall(CreateFrame,"Button","BuffTapActionButton",UIParent,"SecureActionButtonTemplate,SecureHandlerStateTemplate")
    if not okCreate or not created then self.setupError="secure action button creation failed"; return end
    b=created; self.button=b
    b:Hide()
    self:SetGameplayLayer(b,"buff")
    b:SetClampedToScreen(true)
    b:RegisterForClicks("AnyDown","AnyUp")
    b:SetAttribute("useOnKeyDown",true)
    b:SetAttribute("shift-type2","") -- Shift + right-click never casts.
    b:SetAttribute("checkselfcast",false)
    b:SetAttribute("checkfocuscast",false)
    b:SetAttribute("checkmouseovercast",false)
    -- The safety driver flips on the client's next driver update, after this frame's events.
    -- Rearm as soon as it reports ready instead of waiting for an unrelated event.
    b:HookScript("OnAttributeChanged",function(_,key,value)
      if key=="state-safety" and value=="ready" and B.db and not A.Combat() then B:RequestRefresh("safety ready",0) end
    end)
  end
  if not b.safetyInstalled then self:InstallButtonSafety(b) end
  if not b.safetyInstalled then pcall(b.Hide,b); return end
  self.setupError=nil
  if not b.icon then self:BuildButtonVisuals(b) end
  self.buttonReady=true
end

function B:InstallButtonSafety(b)
  local snippet=[[
    if newstate == "blocked" then
      self:SetAttribute("type1", nil)
      self:SetAttribute("type2", nil)
      self:SetAttribute("spell", nil)
      self:SetAttribute("macrotext", nil)
      self:SetAttribute("item", nil)
      self:SetAttribute("unit", nil)
      self:SetAttribute("target-bag", nil)
      self:SetAttribute("target-slot", nil)
      self:SetAttribute("target-bag1", nil)
      self:SetAttribute("target-slot1", nil)
      self:ClearBindings()
      self:Hide()
    end
    -- No stale action is restored when combat ends. Lua must revalidate it.
  ]]
  if not pcall(b.SetAttribute,b,"_onstate-safety",snippet) then self.setupError="secure safety snippet unavailable"; return end
  if type(RegisterStateDriver)~="function" then self.setupError="secure state driver unavailable"; return end
  local ok,result=pcall(RegisterStateDriver,b,"safety","[combat][@player,dead][mounted][vehicleui][petbattle] blocked; ready")
  if not ok or result==false then self.setupError="secure state registration failed"; return end
  b.safetyInstalled=true
end

function B:CreateIconSwipe(b)
  local okSwipe,swipe=pcall(CreateFrame,"Cooldown",nil,b,"CooldownFrameTemplate")
  if okSwipe and swipe then
    b.swipe=swipe; swipe:SetAllPoints(b.icon); swipe:EnableMouse(false)
    -- The native cooldown still owns all timing. Keep its default if the API is missing.
    if type(swipe.SetSwipeTexture)=="function" and type(swipe.SetSwipeColor)=="function" then
      local applied,result=pcall(swipe.SetSwipeTexture,swipe,B.CardMedia.."IconClock.tga")
      if applied and result~=false then
        pcall(swipe.SetSwipeColor,swipe,1,.82,.42,1)
      end
    end
    if swipe.SetHideCountdownNumbers then swipe:SetHideCountdownNumbers(true) end
    if swipe.SetDrawEdge then swipe:SetDrawEdge(false) end
    if swipe.SetReverse then swipe:SetReverse(false) end
    swipe:Hide()
  end
end
function B:BuildButtonVisuals(b)
  b:HookScript("OnHide",function(frame) if not A.Combat() and B.StopIconEffect then B:StopIconEffect(frame) end end)
  b.icon=b:CreateTexture(nil,"ARTWORK"); b.icon:SetAllPoints()
  -- Optional clock sweep across the rebuff window. Display only; it never affects the secure action.
  self:CreateIconSwipe(b)
  b.glow=b:CreateTexture(nil,"OVERLAY"); b.glow:SetAllPoints()
  b.glow:SetTexture("Interface\\Buttons\\CheckButtonHilight"); b.glow:SetBlendMode("ADD")
  b.nameLabel=b:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
  b.nameLabel:SetPoint("BOTTOM",b,"TOP",0,5)
  b.label=b:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
  b.label:SetPoint("TOP",b,"BOTTOM",0,-5)
  b.timerLabel=b:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
  b.timerLabel:SetPoint("BOTTOM",b,"BOTTOM",0,3); b.timerLabel:SetJustifyH("CENTER")
  b.groupLabel=b:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
  b.groupLabel:SetPoint("TOPRIGHT",b,"TOPRIGHT",-3,-3); b.groupLabel:SetJustifyH("RIGHT"); b.groupLabel:SetTextColor(1,0.82,0.1)
  b.isLiveReminder=true
  b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")

  -- Pulse is a native UI animation when available: no Lua OnUpdate work.
  if b.glow and type(b.glow.CreateAnimationGroup)=="function" then
    local agOk,ag=pcall(b.glow.CreateAnimationGroup,b.glow)
    if agOk and ag and type(ag.CreateAnimation)=="function" then
      local ok1,a1=pcall(ag.CreateAnimation,ag,"Alpha")
      local ok2,a2=pcall(ag.CreateAnimation,ag,"Alpha")
      if ok1 and ok2 and a1 and a2 then
        pcall(a1.SetFromAlpha,a1,1); pcall(a1.SetToAlpha,a1,0.45); pcall(a1.SetDuration,a1,0.7); pcall(a1.SetOrder,a1,1)
        pcall(a2.SetFromAlpha,a2,0.45); pcall(a2.SetToAlpha,a2,1); pcall(a2.SetDuration,a2,0.7); pcall(a2.SetOrder,a2,2)
        if type(ag.SetLooping)=="function" then pcall(ag.SetLooping,ag,"REPEAT") end
        b.pulseAnimation=ag
      end
    end
  end

  b:SetScript("OnEnter",function()
    local action=B.action
    if B.manaWaitVisible and not A.Combat() and B:ReminderShown() and not B:ActionPauseReason(nil) and GameTooltip then
      GameTooltip:SetOwner(b,"ANCHOR_RIGHT"); GameTooltip:SetText(B.manaWaitTitle,1,.82,0.1)
      GameTooltip:AddLine(L("BuffTap will check again as your power recovers. No spell or item is armed while waiting."),.85,.85,.85,true)
      GameTooltip:Show(); return
    end
    local paused=B:ReminderPauseReason()
    if paused=="stealthed" and B:StealthSafeAction(action) then paused=nil end
    if action and action.source=="place" then paused=B:ActionPauseReason(action) end
    if not B:ReminderShown() or A.Combat() or paused or not action or not action.valid or not GameTooltip then return end
    GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
    if action.source=="smartshift" then
      if GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(action.id) else GameTooltip:SetText(action.name) end
      GameTooltip:AddLine(L("SmartShift: click or use your BuffTap binding to restore your previous form."),0.4,1,0.8,true)
      GameTooltip:AddLine(L("This return is silent and always requires your input."),0.75,0.75,0.75,true)
    elseif action.source=="place" then
      GameTooltip:SetText(action.name,1,0.82,0.1)
      GameTooltip:AddLine(L("Click or use your BuffTap binding to use it."),0.75,0.75,0.75,true)
    elseif action.source=="weapon-reminder" then
      GameTooltip:SetText(action.name,1,0.82,0.1)
      GameTooltip:AddLine(action.targetName,0.4,1,0.8)
      GameTooltip:AddLine(L(action.reason),0.85,0.85,0.85,true)
      GameTooltip:AddLine(action.manual and L("Manual reminder only; no binding is installed.") or L("Scroll or click to apply your preferred weapon buff."),0.75,0.75,0.75,true)
    elseif action.source=="readiness" then
      if action.secureType=="item" and GameTooltip.SetItemByID then GameTooltip:SetItemByID(action.itemID); GameTooltip:AddLine(action.targetName,0.4,1,0.8)
      elseif not action.manual and GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(action.id)
      else GameTooltip:SetText(action.name,1,0.82,0.1) end
      GameTooltip:AddLine(L(action.reason),0.85,0.85,0.85,true)
      if action.key=="petFeed" and action.feedClickReason then
        GameTooltip:AddLine(L(action.feedClickReason),1,.8,.3,true)
      end
      GameTooltip:AddLine(action.manual and L("Manual reminder only; no click action or key binding.") or action.secureType=="item" and L("Click or use your BuffTap binding to use it.") or L("Click or use your BuffTap binding to cast."),0.4,1,0.8,true)
    elseif action.source=="consumable" then
      GameTooltip:SetText(action.name,1,0.82,0.1)
      GameTooltip:AddLine(L("Personal consumable | item %s",tostring(action.itemID)),0.4,1,0.8)
      GameTooltip:AddLine(L("Reason: %s",tostring(action.reason or action.needState or "missing")),0.85,0.85,0.85)
    else
      if GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(action.id) else GameTooltip:SetText(action.name) end
      GameTooltip:AddLine(L("Target: %s (%s) | %s",tostring(action.targetName),tostring(action.target),tostring(action.reason)),0.4,1,0.8)
      GameTooltip:AddLine(L("Rank: %s | ID %s",action.rank~="" and action.rank or L("not exposed"),tostring(action.id)),1,1,1)
      if action.rangeSource then GameTooltip:AddLine(L("Range check: %s",tostring(action.rangeSource)),0.75,0.75,0.75) end
    end
    if action.source=="cleanse" then GameTooltip:AddLine(L("Shift + right-click: never offer to cleanse %s (undo on the Cleanse page).",action.debuffName or "?"),0.8,0.8,0.8,true)
    elseif action.source=="place" then GameTooltip:AddLine(L(action.place.hands and "Right-click: hide until you fish again." or "Right-click: hide until you leave."),0.8,0.8,0.8,true)
    elseif B:HelperEnabled("helperDismiss") then GameTooltip:AddLine(B:DismissHelpText(),0.8,0.8,0.8,true) end
    if B:HelperEnabled("helperQuick") and action.source=="consumable" then B:ShowQuickChoices(action) end
    local mute=B:BuffAlertMuteReason(action)
    if mute then GameTooltip:AddLine(mute,.85,.85,.85,true) end
    if B.AddGroupProviderLines then B:AddGroupProviderLines(GameTooltip) end
    GameTooltip:AddLine(table.concat(B.db.keys,", "),0.8,0.8,0.8)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)

  -- The game casts on the press of a key but on the release of a mouse button. Every press is checked, whatever it
  -- came from, and so is every mouse release. A release that is not known to be one casts nothing. Telling mouse and
  -- key apart otherwise only decides which of the two counts as the attempt.
  local mouse={}
  -- Press and release may straddle a refresh. Compare the cast, not table identity or label text.
  local function samePress(a,c)
    if not a or not c then return a==c end
    local x,y=a.place,c.place
    return a.source==c.source and a.key==c.key and a.id==c.id and a.manual==c.manual
      and a.targetGUID==c.targetGUID and a.target==c.target and a.debuffID==c.debuffID
      and a.debuffName==c.debuffName and a.itemToken==c.itemToken and a.itemID==c.itemID
      and a.slot==c.slot and a.weaponID==c.weaponID and a.equippedSlot==c.equippedSlot
      and ((not x and not y) or (x and y and B:SamePlaceOffer(x,y)))
  end
  b:HookScript("OnMouseDown",function(_,button) mouse[button]={at=GetTime(),action=B.action} end)
  b:HookScript("OnMouseUp",function(_,button) if mouse[button] then mouse[button].up=GetTime() end end)
  -- Re-entering after a release outside must not turn the next key-up into a mouse click.
  b:HookScript("OnEnter",function()
    for button,m in pairs(mouse) do
      if not m.up and A.Call(IsMouseButtonDown,button)==false then mouse[button]=nil end
    end
  end)
  -- Returns whether this press or release is the one that casts, and whether a release that does not count could
  -- still be a mouse button. "after" is for PostClick, when this press or release is over.
  local function clickPhase(button,down,after)
    button=button or "LeftButton"
    local m,now=mouse[button],GetTime()
    local free; if type(IsMouseButtonDown)=="function" then free=IsMouseButtonDown(button)==false end
    -- Over, or its release was never reported, for example because the button was hidden.
    if m and (m.up and m.up~=now or down~=false and not m.up and m.at~=now and free) then mouse[button]=nil; m=nil end
    local onRelease=b:GetAttribute("useOnKeyDown")==false
    if down==false then
      local over=A.Call(b.IsMouseOver,b)~=false
      -- After an intervening key press, require an actual mouse-up to
      -- credit a second attempt when both buttons are now up.
      if m and not m.up and free and (not over or m.interveningKey) then mouse[button]=nil; m=nil end
      local released=m~=nil and (m.up==now or not m.up and free==true)
      if after and released then mouse[button]=nil end
      return released or onRelease,over
    end
    local pressed=m~=nil and m.at==now and not m.seen
    if after and m then
      if not pressed and down==true then m.interveningKey=true end
      m.seen=true
    end
    return not pressed and not onRelease,true
  end
  local function modifier()
    for _,held in ipairs({IsShiftKeyDown or false,IsControlKeyDown or false,IsAltKeyDown or false}) do if type(held)=="function" and held() then return true end end
    return false
  end
  -- Never select a different action during PreClick. The displayed action is the action clicked.
  b:SetScript("PreClick",function(_,button,down)
    b.placePress=nil; B.placeClick=nil
    b.casting,b.rightCast,b.cancelRelease=nil,nil,nil
    local right=button=="RightButton"
    local m=down==false and mouse[button or "LeftButton"]
    if m and not A.Combat() and (right or button=="LeftButton") and clickPhase(button,down)
        and not samePress(m.action,B.action) then
      b.cancelRelease=true
      if right then
        b:SetAttribute("type2",nil)
      else
        b.heldType=b:GetAttribute("type1"); b:SetAttribute("type1",nil)
      end
      return
    end
    if right then
      -- A cleanse is cast with either button. What the press was for is kept until the release, because the
      -- next reminder can already be there by then.
      local cleanse=not A.Combat() and B.action and B.action.source=="cleanse" and B.action or nil
      if down~=false then
        b.neverPress,b.rightCleanse=nil,nil
        b.rightPress={key=not A.Combat() and B:HelperKey(B.action) or false}
        if not cleanse then return end
        if type(IsShiftKeyDown)=="function" and IsShiftKeyDown() then b.neverPress={cleanse.debuffName,cleanse.debuffIcon,cleanse.debuffID}; return end
        b.rightCleanse=true
      -- Only a press that started on a cleanse may cast one, and only without Shift, Ctrl or Alt.
      elseif not (cleanse and b.rightCleanse) or modifier() then
        if not A.Combat() and b:GetAttribute("type2")~=nil then b:SetAttribute("type2",nil) end
        return
      else b.rightCast=true end
    elseif button and button~="LeftButton" then return end
    local counts,maybe=clickPhase(button,down)
    local flag=right and "rightPressed" or "leftPressed"; local orphan
    if down==false and not counts then
      orphan=not b[flag]; b[flag]=nil
      if not orphan then
        if right and not maybe then return end -- Letting go of a key casts nothing.
        -- Almost certainly a key as well, with the cursor on the reminder. Checking it now would run into the cooldown
        -- of its own cast and empty the reminder, so nothing is armed until this release is over.
        if not right then
          if not A.Combat() then b.heldType=b:GetAttribute("type1"); if b.heldType~=nil then b:SetAttribute("type1",nil) end end
          return
        end
      end
    elseif down==true and counts then b[flag]=true end
    if B.manaWaitVisible then B:RequestRefresh("mana wait check",0); return end
    local ok=guarded("click validation",function()
    if A.Combat() then return end
    if B:SyncSituation() then B:Commit(nil,"setup changed before click"); B:RequestRefresh("setup changed",0); return end
    local action=B.action
    local paused=B:ActionPauseReason(action); if paused then B:Commit(nil,paused); return end
    if not action then return end
    if action.nearby and B.NearbyClickWaiting and B:NearbyClickWaiting(action) then
      B:Commit(nil,'Nearby waiting for cooldown'); B:RequestRefresh('nearby cooldown click',0); return
    end
    if B:HelperSuppressed(action) then B:Commit(nil,"dismissed"); return end
    if action.source=="place" then
      if not B:ValidatePlaceQueue(action) then B:Commit(nil,"situational rule changed"); B:QueuePlaces(.05); B:RequestRefresh("situational",.1) end
      return
    end
    if action.source=="smartshift" then
      if not B:ValidateSmartShift(action,true) then B:ClearSmartShift("restore changed before click"); B:Commit(nil,"SmartShift changed") end
      return
    end
    if action.source=="readiness" then
      if action.key=="healthstone" or action.key=="soulstone" or action.key=="weaponstone" or action.key=="manaGem" then B.readinessInventory=nil end -- explicit click: recheck carried stock/capacity
      if action.key=="soulstone" or action.key=="oath" then B:InvalidateAura() end -- fresh assigned-buff coverage
      if not B:Validate(action) then B:Commit(nil,"readiness changed before click") end
      return
    end
    if action.source=="tracking" then
      if not B:TrackingStillNeeded(action) or not B:Validate(action) then B:Commit(nil,"tracking changed") end
      return
    end
    if action.source=="weapon-reminder" then
      if not B:ValidateWeaponReminder(action) then B:Commit(nil,"weapon reminder no longer needed") end
      return
    end
    if action.source=="consumable" then
      local valid=B:ValidateConsumable(action,true,true)
      if valid and action.equippedSlot then
        valid=b:GetAttribute("type1")=="item" and b:GetAttribute("item")==action.itemToken and b:GetAttribute("unit")=="player"
      end
      if not valid then B:Commit(nil,"item click validation failed")
      -- A release without a press before it may still have used the item.
      elseif counts or orphan then B:BeforeConsumableClick(action,down) end
      return
    end
    if action.source=="cleanse" then
      -- Validate the recipient and the debuff first; a macro is only armed for a verified player.
      if not B:ValidateCleanse(action) then B:Commit(nil,"cleanse no longer needed"); B:RequestRefresh("cleanse changed",0); return end
      if action.nearby then
        if not B:PrepareNearbyCast(action) then B:Commit(nil,"nearby cleanse changed"); B:RequestRefresh("nearby cleanse changed",0); return end
        -- The macro can run even on a release without a matching down event.
        -- Guard its target on every validated phase, but only count one attempt.
        B:QuietNearbyTargets(action)
        B.button:SetAttribute("macrotext",action.macroText)
      end
      if action.nearby and counts and B.NoteNearbyResult then
        B.nearbyClickAt=GetTime(); B.nearbyClickError=nil; B:NoteNearbyResult(action)
        B.nearbyCastAttempt={id=action.id,unit=action.target,guid=action.targetGUID,at=GetTime()}
      end
      return
    end
    if action.nearby then
      if not B:ValidateNearby(action) or (not action.nearbyTarget and not B:PrepareNearbyCast(action)) then B:NoteNearbyClick(nil); B:Commit(nil,"nearby click changed"); B:RequestRefresh("nearby click changed",0); return end
      -- NoteNearbyClick already guards the target on counted presses.
      -- The secure macro is armed on release-only input as well.
      if counts then B:NoteNearbyClick(action) else B:QuietNearbyTargets(action) end
      if not action.nearbyTarget then B.button:SetAttribute("macrotext",action.macroText) end
      return
    end
    local valid=B:Validate(action)
    if not valid then B:Commit(nil,"click validation failed"); return end
    -- Resurrection was checked by ValidateRevive; it is not a catalogued buff.
    if action.source=="revive" then return end
    if action.groupCast and B.GroupReagents and B.GroupReagents[action.id] then
      if not B:RevalidateGroupAction(action) then
        B:Commit(nil,"group no longer needs this cast"); B:RequestRefresh("group click changed",0.05)
      end
      return
    end
    local def=B:FindBuff(action.key)
    if not B:ClickRoleAllowed(action,def) then
      B:Commit(nil,"recipient role changed before click"); B:RequestRefresh("recipient role changed",0); return
    end
    local auras,present
    if action.bgSelf then
      if B.button:GetAttribute("type1")~="spell" or B.button:GetAttribute("spell")~=action.id or B.button:GetAttribute("unit")~="player" then B:Commit(nil,"BG self payload changed"); return end
      if action.target~="player" or not def or not B:Enabled(def) then B:Commit(nil,"BG self settings changed"); return end
      local why
      auras,why,present=B:BGSelfAuras(def)
      if present then B:Commit(nil,"self buff now present"); return end
    else auras=B:GetAuras(action.target,true,true) end
    if not auras or not def then B:Commit(nil,"action no longer verifiable"); return end
    if not B:BlessingActionAllowed(action) then B:Commit(nil,"blessing ownership changed before click"); return end
    local missing=B:Missing(def,action,auras,action.quickTarget and B:TargetRebuffSeconds(def) or nil)
    if not missing then B:Commit(nil,"action no longer missing") end
    end)
    if not ok and not A.Combat() then B:Commit(nil,"click validation unavailable") end
    if ok and counts and not A.Combat() then
      B:BeginHelperAttempt(B.action)
      if B.action and not B.action.manual then b.casting=B.action end
    end
  end)
  b:SetScript("PostClick",function(_,button,down)
    B:ClosePlaceClick()
    if b.heldType~=nil and not A.Combat() then if b:GetAttribute("type1")==nil and B.action then b:SetAttribute("type1",b.heldType) end; b.heldType=nil end
    local right=button=="RightButton"; local rightCleanse,never=right and b.rightCleanse,b.neverPress
    local counts,maybe=clickPhase(button,down,true)
    local pressed,rightCast=b.rightPress,b.rightCast; local same=pressed~=nil and pressed.key==B:HelperKey(B.action)
    if right and not down then b.neverPress,b.rightCleanse,b.rightPress,b.rightCast=nil,nil,nil,nil end
    if right and not A.Combat() then
      if not down and B.action and B.action.source=="cleanse" and b:GetAttribute("type2")~=b:GetAttribute("type1") then b:SetAttribute("type2",b:GetAttribute("type1")) end
      if b.cancelRelease then b.cancelRelease=nil; return end
      if never then
        if not down and A.Text(never[1]) then
          B:SetCleanseNever(never[1],true,never[2],never[3]); say(L("%s is now on your Never cleanse list. To undo it, open Never cleanse on the Cleanse page.",never[1]))
          if B.action and B.action.source=="cleanse" then B:Commit(nil,"never cleanse") end
        end
        return
      end
      -- A right-click on a cleanse casts it or, when it was cancelled, does nothing. It never dismisses it.
      if rightCleanse then if not (B.action and B.action.source=="cleanse") or not down and not rightCast then return end
      elseif B.action and B.action.source=="cleanse" then return end
    end
    if b.cancelRelease then b.cancelRelease=nil; return end
    if not A.Combat() and button=="RightButton" and not down and same and not rightCleanse and B.action and B.action.source=="place" then B:HidePlaceAction(B.action.place); return end
    if not A.Combat() and button=="RightButton" and not down and same and not rightCleanse and B:HelperEnabled("helperDismiss") then B:DismissHelper(B.action); return end
    if A.Combat() or (button and button~="LeftButton" and not rightCleanse) then return end
    if down and not counts then return end
    local flag=right and "rightPostHandled" or "leftPostHandled"
    if down==false and not counts then
      local handled=b[flag]; b[flag]=nil
      if handled then
        -- Only looks whether an item left the bags; it is not another attempt.
        if maybe and B.action and B.action.source=="consumable" and B.AfterConsumableClick then B:AfterConsumableClick(B.action) end
        return
      end
    elseif down==true then b[flag]=true end
    local action=B.action; local used=counts or down
    local paused=B:ActionPauseReason(action); if paused then B:Commit(nil,paused); return end
    if action and action.source=="place" then if counts then B:RunPlaceQueue(action,down) end; return end
    if action then
      if action.source=="weapon-reminder" then B:AfterWeaponClick(action,used)
      elseif action.source=="readiness" then B:AfterReadinessClick(action,used)
      elseif action.source=="consumable" and B.AfterConsumableClick then B:AfterConsumableClick(action)
      elseif action.source~="weapon-reminder" then B:InvalidateAura(action.target) end
    end
    B.dirty=true
    B:RequestRefresh("post-click",action and action.source=="consumable" and 0.20 or 0.12)
  end)
end

-- When the only pending buffs are on players out of range, optionally show the first one greyed out.
-- It is display-only: no secure action and no key binding, exactly like other manual reminders.
function B:OutOfRangeDisplay()
  if self:ReminderPauseReason() then return nil end
  -- Right-click dismisses only the greyed notice for that player. The real reminder is untouched, so it returns
  -- on its own once they are back in range and still missing the buff.
  for _,blocked in ipairs(self.rangeBlockedActions or {}) do
    local display={manual=true,valid=true,outOfRange=true,source="range",key=blocked.key,id=blocked.id,target=blocked.target,targetGUID=blocked.targetGUID,
      icon=blocked.icon,name=blocked.name,targetName=(blocked.targetName or "").." ("..self:Text("out of range")..")",reason="target out of range"}
    if not self:HelperSuppressed(display) then return display end
  end
  return nil
end

-- Passive information on the existing reminder, without an action, override
-- binding, sound or polling. Power events already wake resource-blocked work.
function B:ShowManaWait()
  if A.Combat() or self.action or not self.db.enabled or self:ActionPauseReason(nil)
    or A.Call(UnitIsDeadOrGhost,'player')~=false or not self.mainManaBlocked then return end
  local b=self.button
  if not b or b:GetAttribute('state-safety')~='ready' or b:GetAttribute('type1')~=nil then return end
  local class=A.Class('player')
  -- Rage is earned by fighting, not passively replenished while travelling.
  if class=='WARRIOR' then return end
  local usesMana=class~='WARRIOR' and class~='ROGUE'
  local title=self:Text(usesMana and 'Waiting for mana' or 'Waiting for power')
  self.manaWaitVisible=true; self.manaWaitTitle=title
  b:SetSize(self.db.size,self.db.size); b:ClearAllPoints(); b:SetPoint('CENTER',UIParent,'CENTER',self.db.x,self.db.y)
  b.icon:SetTexture(self.manaWaitIcon or 'Interface\\Icons\\Spell_Nature_Sleep')
  b.icon:SetDesaturated(true); b.icon:SetVertexColor(.55,.55,.55)
  b.nameLabel:SetText(self.db.showBuffName and title or '')
  b.label:SetText(self.db.showTargetName and self:Text('Resumes when ready') or '')
  b.timerLabel:SetText(''); b.groupLabel:SetText('')
  if b.swipe then b.swipe:Hide(); b.swipeKey=nil end
  self:ApplyReminderVisibility(); self:UpdatePulse(); b:Show()
end

-- Sound history never owns the protected button. Keep an announcement only while
-- the same need is on screen or the current selection pass found it interrupted.
local function sameReminder(a,b)
  return a and b and a.key==b.key and a.source==b.source and a.id==b.id
    and a.itemID==b.itemID and a.slot==b.slot and a.target==b.target
    and a.targetGUID==b.targetGUID and a.petGUID==b.petGUID
end

function B:PlayMainReminder()
  local a=self.action
  if not a or a.cleanse or not a.key then return self:PlayAlert("reminder") end
  local heard=self.heardReminders
  if heard and sameReminder(heard[a.key],a) then return false end
  if not self:PlayAlert("reminder") then return false end
  self.heardReminders=heard or {}
  self.heardReminders[a.key]=a
  return true
end

function B:CancelBuffChime()
  if not self.pendingBuffChime then return end
  self.pendingBuffChime=nil
  self:CancelTimer("buff-chime")
end

-- Only audio waits for the shared sound interval. Never refresh the queue or
-- change the prepared action from a sound callback.
function B:TryBuffChime()
  local a=self.action
  if not a or a.nearby or self.nearbyQuietAction or a.manual or (a.source and a.source~="spell")
    or A.Combat() or not self.db.enabled or not self.button:IsShown()
    or not self:ActionAlertEnabled(a) or not self:BuffAlertAllowed(a)
    or not self:BuffQueueSoundAllowed(a) or (self.ReminderSoundAllowed and not self:ReminderSoundAllowed(a))
    or (self.heardReminders and sameReminder(self.heardReminders[a.key],a)) then return end
  local wait=math.max(self.lastSound or -100,self.lastAlertSound or -100)+(self.db.soundInterval or 5)-GetTime()
  if wait<=0 then
    self:CancelBuffChime()
    if self:PlayMainReminder() then self.lastSound=GetTime() end
    return
  end
  local pending={action=a}
  self.pendingBuffChime=pending
  self:StartTimer("buff-chime",math.max(.01,wait),function()
    if self.pendingBuffChime~=pending then return end
    self.pendingBuffChime=nil
    local current=self.action
    if not sameReminder(a,current) or current.nearby or self.nearbyQuietAction or A.Combat()
      or (a.targetGUID and a.targetGUID~=A.Call(UnitGUID,a.target)) then return end
    if self:CardsOn() then self:RetryVisibleCardAlert(current) else self:TryBuffChime() end
  end)
end

function B:HoldReminderSound(action)
  local heard=self.heardReminders
  if self.selectingSounds and heard and sameReminder(heard[action.key],action) then
    self.heldSounds=self.heldSounds or {}
    self.heldSounds[action.key]=true
  end
end

local function stillMissing(self,old)
  local def=self:FindBuff(old.key)
  local auras=def and self:GetAuras(old.target)
  return auras and self:Missing(def,old,auras)
end

local function finishSoundPass(self,action)
  local held=self.heldSounds
  self.selectingSounds=nil
  if not self.heardReminders then return end
  for key,old in pairs(self.heardReminders) do
    local keep=sameReminder(old,action) or (held and held[key])
    -- Nearby can win before personal spells are even scanned. Drop the memory
    -- as soon as coverage is observed, even if the Nearby row stays up.
    if not keep and action and action.nearby and not old.quickTarget and old.target~="target"
      and (not old.source or old.source=="spell") and A.Text(old.targetGUID)
      and old.targetGUID==A.Call(UnitGUID,old.target) then
      -- Audio bookkeeping must never interrupt secure button preparation.
      local ok,missing=pcall(stillMissing,self,old)
      keep=ok and missing
    end
    if not keep then self.heardReminders[key]=nil end
  end
  if held then for key in pairs(held) do held[key]=nil end end
end

function B:Commit(action,reason)
  if A.Combat() then self.dirty=true; return end
  self.cardWaiting=nil
  self.manaWaitVisible=nil; self.manaWaitTitle=nil
  local b=self.button
  if not b then return end
  if action and action.situationRevision==nil then action.situationRevision=self.situationRevision or 0 end
  self.nearbyQuietAction=action and action.nearby==true or false
  if action and action.source=="consumable" and not self:ValidateConsumable(action,false,true) then action=nil; reason="item changed before preparation" end
  if action and action.source=="weapon-reminder" and not self:ValidateWeaponReminder(action) then action=nil; reason="weapon reminder changed before display" end
  if action and action.source=="readiness" and not self:Validate(action) then action=nil; reason="readiness changed before preparation" end
  if self.ApplyReminderStyle then self:ApplyReminderStyle(b) end
  local previous=self.action
  if self.pendingBuffChime and (not sameReminder(self.pendingBuffChime.action,action) or action.nearby or action.manual) then
    self:CancelBuffChime()
  end
  if self.quickChoices then self.quickChoices:Hide() end
  local appearance=table.concat({tostring(self:ReminderShown()),tostring(self.nearbyQuietAction),self.db.size,self.db.opacity,self.db.x,self.db.y,tostring(self.db.glow),tostring(self.db.pulse),
    tostring(self.db.showBuffName),tostring(self.db.showTargetName),tostring(self.db.showTimer),tostring(self.db.showGroupBadge),table.concat(self.db.keys,",")},"|")
  local secureMatches=false
  if action and previous and action.id==previous.id and action.source==previous.source and action.target==previous.target and action.targetGUID==previous.targetGUID and action.slot==previous.slot and action.icon==previous.icon then
    if action.manual then
      secureMatches=action.key==previous.key and action.slot==previous.slot
        and b:GetAttribute("type1")==nil and b:GetAttribute("spell")==nil
        and b:GetAttribute("item")==nil and b:GetAttribute("unit")==nil
    elseif action.nearby and action.secureType=="macro" then
      secureMatches=b:GetAttribute("type1")=="macro" and b:GetAttribute("macrotext")==action.macroText
        and b:GetAttribute("spell")==nil and b:GetAttribute("unit")==nil
    elseif action.source=="place" then secureMatches=self:PlacePayloadMatches(action)
    elseif action.source=="readiness" and action.secureType=="item" then
      secureMatches=b:GetAttribute("type1")=="item" and b:GetAttribute("item")==action.itemToken and b:GetAttribute("unit")==action.target
    elseif action.source=="consumable" or (action.source=="weapon-reminder" and action.secureType=="item") then
      secureMatches=b:GetAttribute("type1")=="item" and b:GetAttribute("item")==action.itemToken
    else
      secureMatches=b:GetAttribute("type1")=="spell" and b:GetAttribute("spell")==action.id and b:GetAttribute("unit")==action.target
    end
  end
  if action and action.source=="weapon-reminder" and not action.manual then secureMatches=secureMatches and b:GetAttribute("target-slot")==action.slot end
  if b and action and b:GetAttribute("type2")~=(action.source=="cleanse" and b:GetAttribute("type1") or nil) then secureMatches=false end
  if secureMatches and self.appearance==appearance and b:GetAttribute("state-safety")=="ready" and (not self:ReminderShown() or b:IsShown()) then
    self.action=action; self.reason=reason
    if self.UpdatePetFeedClick then self:UpdatePetFeedClick(action) end
    self:UpdateOverlay(); self:UpdatePulse()
    if action.source=="place" and self.placeSoundOwed then self:PlaceQueueSound() end
    return
  end

  self.appearance=appearance
  self:CancelOverlayTimer()
  self:CancelRangeTimer()
  -- Clear the secure payload before doing anything else. Even if the binding API
  -- unexpectedly disappears/fails on a beta build, the stale click has no action.
  b:Hide()
  if self.ClearPetFeedClick then self:ClearPetFeedClick() end
  b:SetAttribute("type1",nil); b:SetAttribute("type2",nil); b:SetAttribute("macrotext",nil); b:SetAttribute("spell",nil); b:SetAttribute("item",nil); b:SetAttribute("unit",nil); b:SetAttribute("target-slot",nil)
  self.action=nil; self.reason=reason
  if not action and b.swipe then b.swipe:Hide(); b.swipeKey=nil end
  if self.UpdateBroker then self:UpdateBroker() end
  -- A binding cleanup failure keeps the payload cleared and is retried with backoff;
  -- it never becomes a session-long setup error.
  local cleared=type(ClearOverrideBindings)=="function" and pcall(ClearOverrideBindings,b)
  if not cleared then
    self.bindingError=type(ClearOverrideBindings)=="function" and "could not clear override bindings" or "override binding API unavailable"
    self.reason=self.bindingError
    self.bindingRetries=(self.bindingRetries or 0)+1
    if self.bindingRetries<=5 then self:ScheduleRefresh(math.min(16,2^(self.bindingRetries-1)),"binding cleanup retry") end
    return
  end
  self.bindingError=nil; self.bindingRetries=0
  if b.timerLabel then b.timerLabel:SetText("") end
  if b.groupLabel then b.groupLabel:SetText("") end
  self:UpdatePulse()
  if not action or not action.valid or self.setupError then return end
  -- Only a confirmed ready driver state may arm a protected action. The state hook rearms on ready.
  if b:GetAttribute("state-safety")~="ready" then self.reason="secure safety state not ready"; return end

  -- Manual alerts deliberately have no protected action and install no
  -- override bindings. Clicking the icon only revalidates the warning.
  if action.manual then
    b:SetSize(self.db.size,self.db.size)
    b:ClearAllPoints(); b:SetPoint("CENTER",UIParent,"CENTER",self.db.x,self.db.y)
    self:ApplyReminderVisibility(); b.icon:SetTexture(action.icon)
    local dim=action.outOfRange and .65 or 1; b.icon:SetDesaturated(action.outOfRange==true); b.icon:SetVertexColor(dim,dim,dim)
    b.nameLabel:SetText(self.db.showBuffName and action.name or "")
    b.label:SetText(self.db.showTargetName and action.targetName or "")
    self.action=action; self.reason=reason; b:Show()
    if self.UpdatePetFeedClick then self:UpdatePetFeedClick(action) end
    self:UpdateOverlay(); self:UpdatePulse()
    if self:ActionAlertEnabled(action) and self:BuffAlertAllowed(action) and action.source~="smartshift" and not action.nearby and not action.outOfRange and (not self.ReminderSoundAllowed or self:ReminderSoundAllowed(action)) and (not previous or previous.key~=action.key) and GetTime()-(self.lastSound or -100)>=(self.db.soundInterval or 5) then
      if self:PlayMainReminder() then self.lastSound=GetTime() end
    end
    return
  end

  if action.source=="weapon-reminder" then b:SetAttribute("target-slot",action.slot) end
  if action.nearby and action.secureType=="macro" then
    if not self:PrepareNearbyCast(action) then self.reason="nearby macro unavailable"; return end
    b:SetAttribute("macrotext",action.macroText); b:SetAttribute("type1","macro")
    if b:GetAttribute("macrotext")~=action.macroText or b:GetAttribute("type1")~="macro" then
      b:SetAttribute("type1",nil); b:SetAttribute("macrotext",nil); self.reason="nearby macro verification failed"; return
    end
  elseif action.source=="place" then
    if not self:ArmPlaceQueue(action) then self.reason="situational action verification failed"; return end
  elseif action.source=="readiness" and action.secureType=="item" then
    -- Item used on an explicit unit (Soulstone). Never relies on the current target.
    b:SetAttribute("item",action.itemToken)
    b:SetAttribute("unit",action.target)
    b:SetAttribute("type1","item")
    if b:GetAttribute("item")~=action.itemToken or b:GetAttribute("unit")~=action.target or b:GetAttribute("type1")~="item" then
      b:SetAttribute("type1",nil); b:SetAttribute("item",nil); b:SetAttribute("unit",nil); self.reason="secure item attribute verification failed"; return
    end
  elseif action.source=="consumable" or (action.source=="weapon-reminder" and action.secureType=="item") then
    -- Personal consumables (Juju Power, Crystal Force...) can target others: always aim them at yourself.
    local unit=action.source=="consumable" and action.target=="player" and "player" or nil
    b:SetAttribute("item",action.itemToken)
    b:SetAttribute("unit",unit)
    b:SetAttribute("type1","item")
    if b:GetAttribute("item")~=action.itemToken or b:GetAttribute("type1")~="item" or b:GetAttribute("unit")~=unit then
      b:SetAttribute("type1",nil); b:SetAttribute("item",nil); b:SetAttribute("unit",nil); self.reason="secure item attribute verification failed"; return
    end
  else
    b:SetAttribute("spell",action.id)
    b:SetAttribute("unit",action.target)
    b:SetAttribute("type1",action.secureType)
    if b:GetAttribute("spell")~=action.id or b:GetAttribute("unit")~=action.target or b:GetAttribute("type1")~="spell" then
      b:SetAttribute("type1",nil); self.reason="secure spell attribute verification failed"; return
    end
  end
  -- Either mouse button casts the cleanse that is shown.
  if action.source=="cleanse" then
    b:SetAttribute("type2",b:GetAttribute("type1"))
    if b:GetAttribute("type2")~=b:GetAttribute("type1") then b:SetAttribute("type2",nil) end
  end
  self.bindingErrors={}
  for _,key in ipairs(self.db.keys) do
    if type(key)=="string" and key~="" then
      local ok=pcall(SetOverrideBindingClick,b,true,key,"BuffTapActionButton","LeftButton")
      if not ok then self.bindingErrors[#self.bindingErrors+1]=key end
    end
  end
  b:SetSize(self.db.size,self.db.size)
  b:ClearAllPoints(); b:SetPoint("CENTER",UIParent,"CENTER",self.db.x,self.db.y)
  self:ApplyReminderVisibility()
  b.icon:SetTexture(action.icon); b.icon:SetDesaturated(false); b.icon:SetVertexColor(1,1,1)
  b.nameLabel:SetText(self.db.showBuffName and action.name or "")
  b.label:SetText(self.db.showTargetName and action.targetName or "")
  self.action=action
  b:Show()
  self:UpdateOverlay(); self:UpdatePulse()
  if action.source=="place" then self:PlaceQueueSound(); return end -- one sound per run, also when it has to wait
  if self:ActionAlertEnabled(action) and self:BuffAlertAllowed(action) and action.source~="smartshift" and not action.nearby and self:BuffQueueSoundAllowed(action) and (not self.ReminderSoundAllowed or self:ReminderSoundAllowed(action)) and (not previous or previous.key~=action.key or previous.target~=action.target) then
    if not action.source or action.source=="spell" then
      if self:CardsOn() then self:QueueCardAlert(action) else self:TryBuffChime() end
    elseif GetTime()-(self.lastSound or -100)>=(self.db.soundInterval or 5) and self:PlayMainReminder() then
      self.lastSound=GetTime()
    end
  end
end

-- ---------- Event-driven scheduling ----------
-- Forever timers are cancelled by purpose; tokens also guard older After-only clients.
function B:CancelRefreshTimer()
  self:CancelTimer("refresh")
  self.refreshToken=(self.refreshToken or 0)+1
  self.refreshDue=nil; self.refreshReason=nil; self.fallbackRefresh=nil
end

function B:ScheduleRefresh(delay,reason)
  if not self.db then return end
  if A.Combat() then self.dirty=true; self.pendingReason=reason or self.pendingReason; return end
  delay=math.max(0.03,tonumber(delay) or 0.05)
  local now=GetTime(); local due=now+delay
  if self.refreshDue and self.refreshDue<=due+0.02 then return end
  self:CancelRefreshTimer()
  local token=self.refreshToken
  self.refreshDue=due; self.refreshReason=reason
  if C_Timer and type(C_Timer.After)=="function" then
    local ok=pcall(B.StartTimer,B,"refresh",delay,function()
      guarded("refresh timer",function()
        if token~=B.refreshToken then return end
        B.refreshDue=nil; B.refreshReason=nil
        B:Refresh(false)
      end)
    end)
    if ok then return end
  end
  -- Compatibility fallback only. WoW Forever 1.60.1 has C_Timer.After.
  self.fallbackRefresh={token=token,remaining=delay}
end

function B:RequestRefresh(reason,delay)
  if not self.db then return end
  if A.Combat() then self.dirty=true; self.pendingReason=reason or self.pendingReason; return end
  self:ScheduleRefresh(delay or 0.05,reason)
end

-- Keep long threshold/cooldown wake-ups separate from short event debounces.
-- This prevents routine UNIT_AURA/roster events from abandoning and recreating
-- long C_Timer.After callbacks over and over.
function B:CancelWakeTimer()
  self:CancelTimer("wake")
  self.wakeToken=(self.wakeToken or 0)+1
  self.wakeDue=nil; self.wakeReason=nil
end

function B:ScheduleWake(delay,reason)
  if not self.db then return end
  if self.SyncReadiness then self:SyncReadiness() end
  if A.Combat() then self.dirty=true; return end
  delay=math.max(0.05,tonumber(delay) or 0.05)
  if not (C_Timer and type(C_Timer.After)=="function") then
    return self:ScheduleRefresh(delay,reason)
  end
  local due=GetTime()+delay
  -- An existing earlier wake is safe and cheaper to keep. If state changes,
  -- that earlier callback simply revalidates and schedules the next exact wake.
  if self.wakeDue and self.wakeDue<=due+0.05 then return end
  self.wakeToken=(self.wakeToken or 0)+1
  local token=self.wakeToken
  self.wakeDue=due; self.wakeReason=reason
  pcall(B.StartTimer,B,"wake",delay,function()
    guarded("wake timer",function()
      if token~=B.wakeToken then return end
      B.wakeDue=nil; B.wakeReason=nil
      if A.Combat() then B.dirty=true; return end
      B:Refresh(false)
    end)
  end)
end

-- Keep settling work bounded: two early checks and, only for incomplete data,
-- two later checks sharing one timer. Target changes invalidate every callback.
function B:ScheduleTargetSettling()
  for _,slot in ipairs({"target0.18","target0.65","targetLate"}) do self:CancelTimer(slot) end
  self.targetSettleToken=(self.targetSettleToken or 0)+1
  local token=self.targetSettleToken
  if not (self.db and self.db.friendlyTarget) or A.Combat() or not (C_Timer and type(C_Timer.After)=="function") then return end
  local function active()
    return token==B.targetSettleToken and not A.Combat() and B.db and B.db.enabled and B.db.friendlyTarget
  end
  local function late(step)
    if not active() or not B.targetDataPending then return end
    B:StartTimer("targetLate",step==1 and 1.35 or 3,function()
      guarded("target data retry",function()
        if not active() or not B.targetDataPending then return end
        if B.stats then B.stats.targetRetries=(B.stats.targetRetries or 0)+1 end
        B:InvalidateAura("target"); B:Refresh(false)
        if step==1 then late(2) end
      end)
    end)
  end
  for _,delay in ipairs({0.18,0.65}) do
    pcall(B.StartTimer,B,"target"..delay,delay,function()
      guarded("target settle",function()
        if not active() then return end
        if B.stats then B.stats.targetRetries=(B.stats.targetRetries or 0)+1 end
        B:InvalidateAura("target"); B:Refresh(false)
        if delay==0.65 then late(1) end
      end)
    end)
  end
end

function B:CancelRangeTimer()
  self:CancelTimer("range")
  self.rangeToken=(self.rangeToken or 0)+1
end

-- Range is the only relevant state without a dependable event. Keep it cheap:
-- one 1 Hz range/identity pass, never a full raid aura scan.
function B:ScheduleRangeHeartbeat(action)
  self:CancelRangeTimer()
  if A.Combat() or not (C_Timer and type(C_Timer.After)=="function") then return end
  local blocked = self.rangeBlockedActions
  if action and action.target=="player" and (type(blocked)~='table' or #blocked==0) then return end
  if not action and (type(blocked)~="table" or #blocked==0) then return end
  local token=self.rangeToken
  local ok=pcall(B.StartTimer,B,"range",1,function()
    guarded("range timer",function()
      if token~=B.rangeToken or A.Combat() then return end
      local current=B.rangeBlockedActions or blocked
      for _,candidate in ipairs(current or {}) do
        local eligible
        if candidate.source=='revive' then eligible=B:ValidateRevive(candidate)
        elseif candidate.source=='cleanse' then eligible=B:ValidateCleanse(candidate)
        else eligible=B:TargetEligible(candidate,true) end
        if eligible then B:RequestRefresh('out-of-range target returned',.03); return end
      end
      if action then
        if B.action~=action then return end
        local eligible,why
        if action.source=='revive' then eligible=B:ValidateRevive(action)
        elseif action.source=='cleanse' then eligible=B:ValidateCleanse(action)
        elseif action.target=='player' then eligible=true
        else eligible,why=B:TargetEligible(action,true) end
        if not eligible then B:RequestRefresh(why or "range/target changed",0.03); return end
        B:ScheduleRangeHeartbeat(action)
        return
      end
      B:ScheduleRangeHeartbeat(nil)
    end)
  end)
  if not ok then self:ScheduleRefresh(1,"range timer fallback") end
end

function B:ProfileRecord(startMs)
  if not startMs or not self.profileEnabled or type(debugprofilestop)~="function" then return end
  local ok,finish=pcall(debugprofilestop)
  if not ok or type(finish)~="number" then return end
  local ms=math.max(0,finish-startMs)
  local p=self.profileStats or {count=0,total=0,max=0,last=0}
  p.count=p.count+1; p.total=p.total+ms; p.last=ms; if ms>p.max then p.max=ms end
  self.profileStats=p
end

local refreshBeforeHooks,refreshPassHooks,refreshAfterHooks={},{},{}
function B:RegisterRefreshHook(phase,fn)
  if type(fn)~="function" then return end
  if phase=="before" then refreshBeforeHooks[#refreshBeforeHooks+1]=fn
  elseif phase=="pass" then refreshPassHooks[#refreshPassHooks+1]=fn
  elseif phase=="after" then refreshAfterHooks[#refreshAfterHooks+1]=fn end
end

local function runCoreRefresh(self,captureDiagnostics)
  if not self.db then return end
  if self.SyncReadiness then self:SyncReadiness() end
  if A.Combat() then self.dirty=true; self:SyncSituation(); return end
  self:SyncSituation()
  if self.stats then self.stats.refreshes=(self.stats.refreshes or 0)+1 end
  self:CancelRefreshTimer()
  local profileStart
  if self.profileEnabled and type(debugprofilestop)=="function" then
    local ok,value=pcall(debugprofilestop); if ok and type(value)=="number" then profileStart=value end
  end

  local createOK,createErr=pcall(self.CreateButton,self)
  if not createOK then self.setupError="button setup: "..publicError(createErr) end
  if self.setupError then
    self.reason=self.setupError; self.action=nil
    -- Incomplete setup is retried out of combat with backoff instead of disabling the session.
    self.setupRetries=(self.setupRetries or 0)+1
    if self.setupRetries<=5 then self:ScheduleRefresh(math.min(16,2^(self.setupRetries-1)),"button setup retry") end
    self:ProfileRecord(profileStart); return
  end
  self.setupRetries=0
  self:ApplyGameplayLayers()
  if self.bookDirty or not self.book then
    local bookOK,bookErr=pcall(self.ScanBook,self)
    if not bookOK then
      self.bookIssue="spellbook scan: "..publicError(bookErr); self.bookDirty=true
    else
      -- Keep retrying a partial/not-ready book until it completes.
      self.bookDirty=self.bookIssue~=nil
    end
  end
  self.captureDiagnostics=captureDiagnostics==true
  if self.captureDiagnostics then self.diagnostics={} end
  -- Only a main selection can supply display-only cooldown candidates.
  self.cardScan=self.BeginCardScan and self:BeginCardScan() or nil
  self.selectingSounds=true
  local ok,action,reason=pcall(self.Select,self)
  if ok and not action and reason=="casting / channeling" then
    self.selectingSounds=nil
  else finishSoundPass(self,ok and action or nil) end
  local waiting=self.cardScan
  self.cardScan=nil
  self.captureDiagnostics=false
  if not ok then
    self.lastError=publicError(action)
    action=nil; reason="selection error (see debug)"
  else self.lastError=nil end
  if ok and not action and self.db.showOutOfRange and self.rangeBlocked then action=self:OutOfRangeDisplay() end
  if ok and action and self.SpecUnresolved and self:SpecUnresolved() and self:SpecRoutedAction(action) then
    action=nil; reason="waiting for active spec"; self.dataPending=true
  end
  local commitOK,commitErr=pcall(self.Commit,self,action,reason)
  if ok and commitOK and not action then
    self:ShowManaWait()
    if type(waiting)=="table" and waiting[1] and self.reason=="waiting for cooldown" then self.cardWaiting=waiting end
  end
  if not commitOK then
    self.lastError="commit: "..publicError(commitErr)
    self.reason="secure update error (see diagnostics)"
    self.action=nil
    if self.button and not A.Combat() then
      if self.ClearPetFeedClick then pcall(self.ClearPetFeedClick,self) end
      pcall(self.button.Hide,self.button)
      pcall(self.button.SetAttribute,self.button,"type1",nil)
      pcall(self.button.SetAttribute,self.button,"type2",nil)
      pcall(self.button.SetAttribute,self.button,"spell",nil)
      pcall(self.button.SetAttribute,self.button,"macrotext",nil)
      pcall(self.button.SetAttribute,self.button,"item",nil)
      pcall(self.button.SetAttribute,self.button,"unit",nil)
      pcall(self.button.SetAttribute,self.button,"target-slot",nil)
      if type(ClearOverrideBindings)=="function" then pcall(ClearOverrideBindings,self.button) end
    end
  end
  self.dirty=false; self.pendingReason=nil
  -- Before manual consumables: their row moves down while the queue row is shown.
  if self.UpdateBuffQueue then
    local queueOK,queueErr=pcall(self.UpdateBuffQueue,self,self.action)
    if not queueOK then self.lastError="buff queue: "..publicError(queueErr); pcall(self.ClearBuffQueue,self) end
  end
  if self:ModuleOn("consumables") and self.UpdateManualConsumables then
    local manualOK,manualErr=pcall(self.UpdateManualConsumables,self)
    if not manualOK then
      self.lastError="manual consumables: "..publicError(manualErr)
      if self.DisarmManualConsumables then self:DisarmManualConsumables() end
    end
  end
  if self:ModuleOn("supplies") and self.SyncSupplies then self:SyncSupplies() end

  -- Exact wake-up for the next aura crossing a rebuff threshold or cooldown end.
  -- Long wakes live on their own timer channel so short event debounces do not churn them.
  if self.nextWakeDelay then self:ScheduleWake(self.nextWakeDelay+0.03,"scheduled threshold/cooldown")
  else self:CancelWakeTimer() end
  if self.bookIssue or self.dataPending then
    self.dataRetries=(self.dataRetries or 0)+1
    if self.dataRetries<=5 then self:ScheduleRefresh(math.min(16,2^(self.dataRetries-1)),"spell data/book retry") end
  else self.dataRetries=0 end
  if action and not action.manual then self:ScheduleRangeHeartbeat(action)
  elseif self.rangeBlocked then
    if C_Timer and type(C_Timer.After)=="function" then self:ScheduleRangeHeartbeat(nil)
    else self:ScheduleRefresh(1,"out-of-range recheck") end
  end
  self:ProfileRecord(profileStart)
end

local function runRefreshPass(self,captureDiagnostics)
  runCoreRefresh(self,captureDiagnostics)
  for _,fn in ipairs(refreshPassHooks) do fn(self,captureDiagnostics) end
end

function B:Refresh(captureDiagnostics)
  for _,fn in ipairs(refreshBeforeHooks) do fn(self,captureDiagnostics) end
  local priorPassDepth=self.itemSetupPassDepth or 0
  if self.BeginItemSetupPass then self:BeginItemSetupPass() end
  local okRefresh,result=pcall(runRefreshPass,self,captureDiagnostics)
  if not okRefresh and priorPassDepth==0 then
    self.itemSetupPassDepth=nil; self.itemSetupPass=nil
  elseif self.EndItemSetupPass then
    self:EndItemSetupPass()
  end
  self.classListPassActive=nil; self.refreshClassList=nil; self.nearbyNeedSettingsChecked=nil
  if not okRefresh then error(result,0) end
  for _,fn in ipairs(refreshAfterHooks) do fn(self,captureDiagnostics) end
  return result
end

-- Cleanse and resurrection are independent options: they watch their own targets and group
-- members without needing Target buffs or group buffing. Resurrection only counts for a class that can resurrect.
function B:WatchesMaintenanceTarget()
  local d=self.db
  if not d or not d.enabled then return false end
  if d.friendlyTarget==true then return true end
  if not self:ModuleOn("cleanse") then return false end
  if d.cleanseEnabled==true and d.cleanseTarget~=false then return true end
  return d.reviveEnabled~=false and d.reviveTarget~=false and self.CanRevive~=nil and self:CanRevive()==true
end
function B:WatchesMaintenanceGroup()
  local d=self.db
  if not d or not d.enabled then return false end
  if self:GroupPreference("group") or (self.ReadinessEnabled and self:ReadinessEnabled("soulstone")) then return true end
  if not self:ModuleOn("cleanse") then return false end
  if d.cleanseEnabled==true and d.cleanseGroup~=false then return true end
  return d.reviveEnabled~=false and d.reviveGroup~=false and self.CanRevive~=nil and self:CanRevive()==true
end
function B:IsWatchedUnit(unit)
  if not A.Public(unit) or type(unit)~="string" then return false end
  if self.db and self.db.nearbyEnabled and self.nearbyUnits and self.nearbyUnits[unit] then return true end
  if unit=="player" then return true end
  if self.db and (unit:match("^party%d+$") or unit:match("^raid%d+$")) and self:WatchesMaintenanceGroup() then return true end
  -- Pets, when pet buffing is on, so a dispelled or newly summoned pet is noticed straight away.
  if self.db and self.db.buffPets==true and (unit=="pet" or unit:match("^partypet%d$") or unit:match("^raidpet%d+$")) then return true end
  if unit=="target" and self.db and self:WatchesMaintenanceTarget() then
    return A.Call(UnitExists,"target")==true and A.Call(UnitCanAssist,"player","target")==true
  end
  return false
end

function B:DiagnosticsLines()
  local out={}
  out[#out+1]="State: " .. (A.Combat() and "combat / secure suspension" or (self.reason or "initializing"))
  local a=self.action
  if a then
    out[#out+1]="Next: "..tostring(a.name or "Unknown action").." -> "..tostring(a.targetName or a.target or "Unknown target").." ["..tostring(a.target or "unknown").."]"
    out[#out+1]="Reason: "..tostring(a.reason).." | range: "..tostring(a.rangeSource or "not checked")
  else out[#out+1]="Next: none" end
  out[#out+1]="Solo thanks: "..tostring(self.helperThankStatus or "not observed")
  if self.GroupFallbackSummary then out[#out+1]=self:GroupFallbackSummary() end
  if self.SoloVersionSummary then out[#out+1]=self:SoloVersionSummary() end
  if self.SoloThanksDiagnostics then for _,line in ipairs(self:SoloThanksDiagnostics()) do out[#out+1]=line end end
  out[#out+1]="Resting pause: "..tostring(self.db.pauseResting==true).." | resting read: "..tostring(A.Call(IsResting))
  if self.lastAlertInfo then
    local sound=self.lastAlertInfo
    out[#out+1]="Last sound: "..tostring(sound.kind).." | preview: "..tostring(sound.preview)
      ..(sound.scope and " | scope: "..sound.scope or "")
      .." | resting: "..tostring(sound.resting).." | pause enabled: "..tostring(sound.pauseResting)
      .." | age: "..string.format("%.1fs",math.max(0,GetTime()-sound.at))
  end
  if self.smartShiftIntent then
    local intent=self.smartShiftIntent
    out[#out+1]="SmartShift: buff "..(intent.verified and "confirmed" or "pending").." | form exit "..(intent.exited and "confirmed" or "pending").." | "..tostring(self.smartShiftStatus or "finishing class maintenance")
  end
  out[#out+1]="Setup: "..self:SituationSummary()
  out[#out+1]="PvP protection: "..(self.db and self.db.pvpProtection and "on" or "off")
  if self.buffDataUnavailable then out[#out+1]="Buff information unavailable or incomplete; missing coverage cannot be assumed." end
  if self.ownershipUnavailable then out[#out+1]="Blessing ownership unavailable; replacing your own blessing is prevented." end
  if self.db and self.trackingFollowPending then out[#out+1]="Tracking: updating the preference from the minimap." end
  if self.effectPauses and next(self.effectPauses) then out[#out+1]="Consumables: an effect was not detected; use Retry reminders." end
  if self.pvpBlocked then out[#out+1]="PvP protection blocked at least one recipient or group cast." end
  if self.deferredBlocked then out[#out+1]="A failed recipient is temporarily deferred; automatic retry is scheduled." end
  if self.refreshDue then out[#out+1]="Next event scan: "..string.format("%.1fs",math.max(0,self.refreshDue-GetTime())).." ("..tostring(self.refreshReason or "scheduled")..")" end
  if self.wakeDue then out[#out+1]="Next exact wake: "..string.format("%.1fs",math.max(0,self.wakeDue-GetTime())).." ("..tostring(self.wakeReason or "threshold/cooldown")..")" end
  out[#out+1]="C_Timer.After: "..tostring(C_Timer and type(C_Timer.After)=="function").." | spell range: "..tostring(C_Spell and type(C_Spell.IsSpellInRange)=="function")
  out[#out+1]="Consumables: "..(self.db and self:Preference("consumablesEnabled") and "on" or "off").." | item count: "..tostring(C_Item and type(C_Item.GetItemCount)=="function").." | secure item provider: "..tostring(type(self.SelectConsumable)=="function")
  out[#out+1]="Item setups: Weapons="..self:ActiveItemScope("weapons").." | Consumables="..self:ActiveItemScope("consumables")
  if self.WeaponReminderClass then out[#out+1]="Weapon reminder: "..self:WeaponReminderSummary()..(self:Preference("weaponApply") and " | scroll application enabled" or " | manual alerts") end
  if self.db and self:ModuleOn("camping") and self.CampingState then
    local camp=self:CampingState()
    out[#out+1]="Camp setup: "..(self.db.campReminder and "reminder on" or "reminder off").." | near="..tostring(camp.near).." | unreadable="..tostring(camp.unknown).." | snoozed="..tostring(self.campSnoozeSession or (self.campSnoozeUntil and self.campSnoozeUntil>GetTime()) or false)
    if self.campTrayError then out[#out+1]=self.campTrayError end
  end
  if self.db and not self:ModuleOn("camping") then out[#out+1]="Camping module off" end
  if self.db and self:ModuleOn("camping") and self.CampState then
    local camp=self:CampState()
    out[#out+1]="Camp Benefits: "..(camp.active and (camp.remaining and ("active ("..shortTime(camp.remaining)..")") or "active") or (camp.unknown and "unreadable" or "not active"))
    if camp.benefits and #camp.benefits>0 then
      local names={}; for _,benefit in ipairs(camp.benefits) do names[#names+1]=benefit.name end
      out[#out+1]="Camp additions granted: "..table.concat(names,", ")
    end
  end
  if self.ReadinessSummary then out[#out+1]=self:ReadinessSummary() end
  if self.lastError then out[#out+1]="Last protected error: "..self.lastError end
  for source,err in pairs(self.maintenanceErrors or {}) do out[#out+1]="Last "..source.." selection error: "..tostring(err) end
  if self.stats then
    local x=self.stats
    out[#out+1]=string.format("Work: refresh %d | select %d | aura API %d (cache %d) | roster %d (cache %d)",
      x.refreshes or 0,x.selects or 0,x.auraScans or 0,x.auraHits or 0,x.rosterBuilds or 0,x.rosterHits or 0)
    out[#out+1]=string.format("Spell work: rank builds %d | rank cache %d | range checks %d | target settle %d",
      x.resolveBuilds or 0,x.resolveHits or 0,x.rangeChecks or 0,x.targetRetries or 0)
    out[#out+1]=string.format("Item work: inventory rebuild %d | metadata requests %d | consumable selects %d | weapon reads %d",
      x.itemCountRefreshes or 0,x.itemInfoLoads or 0,x.consumableSelects or 0,x.weaponReads or 0)
  else
    out[#out+1]="Work counters: off"
  end
  if self.profileStats then
    local p=self.profileStats; local avg=p.count>0 and p.total/p.count or 0
    out[#out+1]=string.format("Profiler: %d scans | last %.3f ms | avg %.3f ms | max %.3f ms",p.count,p.last,avg,p.max)
  else out[#out+1]="Profiler: off" end
  return out
end

function B:Status(verbose)
  if verbose and self.db and not A.Combat() then self:Refresh(true) end
  say("v" .. self.version .. " | " .. (A.Combat() and "combat: disabled; refresh on exit" or self.reason or "initializing"))
  local function state(on) return L(on and "on" or "off") end
  say(L("Setup: %s",self:SituationSummary()))
  say(L("Binding: %s",#self.db.keys>0 and table.concat(self.db.keys,", ") or L("none")))
  say(L("Rebuff default: %s seconds",tostring(self:Preference("seconds"))))
  say(L("Friendly target buffing: %s | default target refresh: %s seconds",state(self.db.friendlyTarget),tostring(self.db.targetSeconds or 300)))
  say(L("PvP protection: %s",state(self.db.pvpProtection)))
  say(L("Consumables: %s",state(self:Preference("consumablesEnabled"))))
  if self:GroupPreference("group") then
    local groups={}
    for i=1,8 do
      local column=self.GroupColumnState and self:GroupColumnState(i) or (self:GroupPreference("raidGroups")[i] and "on" or "off")
      if column=="on" then groups[#groups+1]=tostring(i) elseif column=="mixed" then groups[#groups+1]=tostring(i).."*" end
    end
    say(L("Group buffing: on | groups: %s | * = mixed assignment",#groups>0 and table.concat(groups,",") or L("none")))
  else say(L("Group buffing: %s",state(false))) end
  local a=self.action
  if a and not A.Combat() then say(L("Next: %s",tostring(a.name).." -> "..tostring(a.targetName))) end
  -- The rest is for bug reports and stays in English.
  if verbose then
    local version,build,_,toc=GetBuildInfo()
    if a and not A.Combat() then say("Reason: "..tostring(a.reason).." | range="..tostring(a.rangeSource or "n/a")) end
    say("Solo thanks: "..tostring(self.helperThankStatus or "not observed"))
    if self.GroupFallbackSummary then say(self:GroupFallbackSummary()) end
    if self.SoloThanksDiagnostics then for _,line in ipairs(self:SoloThanksDiagnostics()) do say(line) end end
    say("PvP check: blocked="..tostring(self.pvpBlocked==true).." | aura data unavailable="..tostring(self.buffDataUnavailable==true).." | ownership unknown="..tostring(self.ownershipUnavailable==true).." | temporary retry="..tostring(self.deferredBlocked==true))
    say("Curated data build: "..tostring(self.ForeverDataBuild or "unknown"))
    say("Client: " .. tostring(version) .. " build " .. tostring(build) .. " interface " .. tostring(toc))
    say("APIs: book=" .. tostring(C_SpellBook and type(C_SpellBook.IsSpellKnown)=="function")
      .. ", auras=" .. tostring(C_UnitAuras and type(C_UnitAuras.GetAuraDataByIndex)=="function")
      .. ", spellRange=" .. tostring(C_Spell and type(C_Spell.IsSpellInRange)=="function")
      .. ", bookRange=" .. tostring(C_SpellBook and type(C_SpellBook.IsSpellBookItemInRange)=="function")
      .. ", casterGUID=" .. tostring(C_UnitAuras and type(C_UnitAuras.GetAuraCasterGUID)=="function")
      .. ", nameFromGUID=" .. tostring(type(UnitNameFromGUID)=="function")
      .. ", timer=" .. tostring(C_Timer and type(C_Timer.After)=="function")
      .. ", itemCount=" .. tostring(C_Item and type(C_Item.GetItemCount)=="function")
      .. ", itemUse=" .. tostring(C_Item and type(C_Item.IsUsableItem)=="function")
      .. ", secureDriver=" .. tostring(type(RegisterStateDriver)=="function"))
    if self.bookIssue then say("Book: " .. self.bookIssue) end
    if self.lastError then say("Last error: "..self.lastError) end
    for _,line in ipairs(self.diagnostics or {}) do say(line) end
    for _,key in ipairs(self.bindingErrors or {}) do say(L("Binding failed: %s",key)) end
    for _,key in ipairs(self.db.keys) do
      local actual=A.Call(GetBindingAction,key,false)
      say("Base binding " .. key .. ": " .. (A.Text(actual) and actual or "unavailable / unbound"))
      local failed=false
      for _,bad in ipairs(self.bindingErrors or {}) do if bad==key then failed=true; break end end
      if self.action and not self.action.manual and not failed then say("BuffTap secure override " .. key .. ": assigned (may be overridden by another addon)")
      elseif failed then say("BuffTap secure override " .. key .. ": failed")
      else say("BuffTap secure override " .. key .. ": inactive (no buff action)") end
    end
    for _,event in ipairs(self.unsupportedEvents or {}) do say("Unsupported event: " .. event) end
    if self.stats then
      local x=self.stats
      say(string.format("Work: refresh=%d select=%d auraAPI=%d auraCache=%d rosterBuild=%d rosterCache=%d rankBuild=%d rankCache=%d range=%d targetSettle=%d",
        x.refreshes or 0,x.selects or 0,x.auraScans or 0,x.auraHits or 0,x.rosterBuilds or 0,x.rosterHits or 0,x.resolveBuilds or 0,x.resolveHits or 0,x.rangeChecks or 0,x.targetRetries or 0))
      say(string.format("Item work: inventory=%d metadata=%d selections=%d weapon=%d readiness=%d",x.itemCountRefreshes or 0,x.itemInfoLoads or 0,x.consumableSelects or 0,x.weaponReads or 0,x.readinessBagScans or 0))
    end
    if self.profileStats then
      local p=self.profileStats; local avg=p.count>0 and p.total/p.count or 0
      say(string.format("Profiler: %d scans | last %.3f ms | avg %.3f ms | max %.3f ms",p.count,p.last,avg,p.max))
    end
  end
end

-- Channel completion is independent of class readiness subscriptions.
local channelWake=CreateFrame("Frame")
channelWake:RegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP")
channelWake:SetScript("OnEvent",function(_,_,unit)
  if unit=="player" and B.db and B.db.enabled and not A.Combat() then B:RequestRefresh("channel ended",.05) end
end)

-- ---------- Events ----------
local f=CreateFrame("Frame")
B.events=f
B.unsupportedEvents={}
local events={"ADDON_LOADED","PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED",
  "PLAYER_DEAD","PLAYER_ALIVE","PLAYER_UNGHOST","PLAYER_TARGET_CHANGED","UNIT_AURA","SPELLS_CHANGED",
  "PLAYER_TALENT_UPDATE","TRAIT_CONFIG_UPDATED","ACTIVE_TALENT_GROUP_CHANGED","PLAYER_SPECIALIZATION_CHANGED","GROUP_ROSTER_UPDATE","PLAYER_ROLES_ASSIGNED","ROLE_CHANGED_INFORM",
  "ZONE_CHANGED_NEW_AREA","PLAYER_LEVEL_UP","SPELL_DATA_LOAD_RESULT","SPELL_TEXT_UPDATE","UNIT_SPELLCAST_SUCCEEDED",
  "UNIT_SPELLCAST_FAILED","UNIT_SPELLCAST_INTERRUPTED","UNIT_SPELLCAST_SENT","SPELL_UPDATE_COOLDOWN","UNIT_POWER_UPDATE",
  "PLAYER_EQUIPMENT_CHANGED","WEAPON_ENCHANT_CHANGED","WEAPON_SLOT_CHANGED","PLAYER_MOUNT_DISPLAY_CHANGED","PLAYER_UPDATE_RESTING","UPDATE_STEALTH","UPDATE_SHAPESHIFT_FORM","UPDATE_BINDINGS",
  "BAG_UPDATE_DELAYED","ITEM_DATA_LOAD_RESULT","UI_ERROR_MESSAGE","MINIMAP_UPDATE_TRACKING","UNIT_CONNECTION",
  "UNIT_FLAGS","UNIT_HEALTH","INCOMING_RESURRECT_CHANGED","PVP_TIMER_UPDATE","ADDON_RESTRICTION_STATE_CHANGED","UNIT_AURA_BLOCKED","UNIT_AURA_BLOCK_LIST_CLEARED"}
local playerOnlyEvents={UNIT_POWER_UPDATE=true,UNIT_SPELLCAST_SUCCEEDED=true,UNIT_SPELLCAST_FAILED=true,UNIT_SPELLCAST_INTERRUPTED=true,UNIT_SPELLCAST_SENT=true}
for _,event in ipairs(events) do
  local registered=false
  if playerOnlyEvents[event] and type(f.RegisterUnitEvent)=="function" then
    local ok,result=pcall(f.RegisterUnitEvent,f,event,"player")
    registered=ok and result~=false
  end
  if not registered then
    local ok,result=pcall(f.RegisterEvent,f,event)
    registered=ok and result~=false
  end
  if not registered then B.unsupportedEvents[#B.unsupportedEvents+1]=event end
end

local bookEvents={SPELLS_CHANGED=true,PLAYER_LOGIN=true,PLAYER_ENTERING_WORLD=true,PLAYER_TALENT_UPDATE=true,
  SPELL_DATA_LOAD_RESULT=true,SPELL_TEXT_UPDATE=true,PLAYER_SPECIALIZATION_CHANGED=true,ACTIVE_TALENT_GROUP_CHANGED=true,PLAYER_LEVEL_UP=true}
local castEvents={UNIT_SPELLCAST_SUCCEEDED=true,UNIT_SPELLCAST_FAILED=true,UNIT_SPELLCAST_INTERRUPTED=true}

-- UNIT_FLAGS covers many flags (combat, mounts, AFK). Only a PvP change can alter
-- recipient safety, so storms of unrelated flag updates are dropped here.
-- An unreadable state always counts as a change, keeping the protection fail-closed.
function B:PvPStateChanged(event,unit)
  if event~="UNIT_FLAGS" or not A.Text(unit) then return true end
  local guid=A.Call(UnitGUID,unit)
  local pvp,ffa=A.Call(UnitIsPVP,unit),A.Call(UnitIsPVPFreeForAll,unit)
  if not A.Text(guid) or type(pvp)~="boolean" or type(ffa)~="boolean" then
    if self.pvpStates then self.pvpStates[unit]=nil end
    return true
  end
  if unit:match("^nameplate%d+$") then return true end
  self.pvpStates=self.pvpStates or {}
  local old=self.pvpStates[unit]
  if old and old.guid==guid and old.pvp==pvp and old.ffa==ffa then return false end
  if old then old.guid=guid; old.pvp=pvp; old.ffa=ffa else self.pvpStates[unit]={guid=guid,pvp=pvp,ffa=ffa} end
  return true
end

-- Cooldown pass kept outside the dispatcher so no closure is created per event.
-- The client's isOnGCD classification is event-scoped, so observation always runs
-- inside the event; a full refresh runs there only when GCD evidence matters.
-- Conservative: anything but a displayed spell whose own cooldown reads idle refreshes now,
-- so an action that just went on cooldown is disarmed within the event.
local function shownActionCooldownIdle()
  local a=B.action
  if not a or a.manual or not A.Number(a.id) or (a.source~=nil and a.source~="spell") then return false end
  local cd=A.Call(C_Spell and C_Spell.GetSpellCooldown,a.id)
  if type(cd)~="table" or not A.Number(cd.duration) or not A.Number(cd.startTime) then return false end
  return cd.duration==0 or cd.startTime+cd.duration<=GetTime()
end
local function cooldownPass(hadEvidence)
  B:ObserveGlobalCooldown()
  local hasEvidence=B.gcdEvidence and next(B.gcdEvidence)
  if B.cooldownBlocked or hasEvidence or hadEvidence or not shownActionCooldownIdle() then B:Refresh(false)
  else B:RequestRefresh("cooldown update",.1) end
end

local function handleEvent(_,event,arg,castGUID,spellID,extraSpellID)
  if event=="ADDON_LOADED" then if arg==ADDON then B:InitDB() end; if B.SyncEditMode then B:SyncEditMode() end; return end
  if not B.db then return end
  if event=="PLAYER_MOUNT_DISPLAY_CHANGED" and A.Combat() and B.combatExpiryActive then B:UpdateCombatExpiryFrame() end
  if event=="UNIT_SPELLCAST_SENT" then B:PlaceSent(spellID,extraSpellID)
  elseif event=="PLAYER_ENTERING_WORLD" or event=="ZONE_CHANGED_NEW_AREA" then B.placeBorderAt=GetTime() end
  if event=="UNIT_SPELLCAST_SENT" then
    -- SENT includes the recipient before cast GUID and spell ID.
    B:BGSelfRecoveryEvent(event,arg,spellID,extraSpellID,castGUID)
  else
    B:BGSelfRecoveryEvent(event,arg,castGUID,spellID)
  end
  B:ObserveNearbyBlessingCast(event,arg,event=="UNIT_SPELLCAST_SENT" and spellID or castGUID,event=="UNIT_SPELLCAST_SENT" and extraSpellID or spellID)
  if event=="PLAYER_DEAD" or event=="PLAYER_ALIVE" or event=="PLAYER_UNGHOST" then
    -- PLAYER_ALIVE also fires on release; corpse recovery wakes through PLAYER_UNGHOST.
    -- Do not depend on a separate aura event or retain pre-death coverage snapshots.
    B:InvalidateRoster(); B:InvalidateAura()
    B:CancelTimer("revive-early"); B:CancelTimer("revive-settle")
    if event~="PLAYER_DEAD" then
      for _,wake in ipairs({{slot="revive-early",delay=.25},{slot="revive-settle",delay=1}}) do
        B:StartTimer(wake.slot,wake.delay,function()
          B:InvalidateRoster(); B:InvalidateAura(); B:RequestRefresh("revival settled",0)
        end)
      end
    end
    B:RequestRefresh(event,.05)
  end
  if event=="UNIT_AURA" and A.Combat() then B.dirty=true; return end
  if event=="UNIT_AURA" and A.EmptyAuraUpdate(castGUID) then return end
  if event=="INCOMING_RESURRECT_CHANGED" then
    local d=B.db
    if B:ModuleOn("cleanse") and not A.Combat() and d.enabled and d.reviveEnabled==true and B.CanRevive and B:CanRevive() then B:RequestRefresh("incoming resurrection changed",.05) end
    return
  end
  if event=="UNIT_HEALTH" then
    -- Standalone resurrection: only a change of dead/alive for a group member or the target wakes a refresh.
    -- Resurrection is offered out of combat only and combat end rescans everyone, so
    -- in-combat health storms do no work at all.
    local d=B.db
    if not B:ModuleOn("cleanse") or A.Combat() or not d.enabled or d.reviveEnabled~=true then return end
    if type(arg)~="string" or not A.Public(arg) then return end
    local groupUnit=arg:match("^party[1-4]$") or arg:match("^raid%d+$")
    if not groupUnit and arg~="target" then return end
    if groupUnit and d.reviveGroup==false then return end
    if arg=="target" and d.reviveTarget==false then return end
    if A.Call(UnitExists,arg)~=true then return end
    local guid,dead,ghost=A.Call(UnitGUID,arg),A.Call(UnitIsDead,arg),A.Call(UnitIsGhost,arg)
    if not A.Text(guid) or type(dead)~="boolean" then return end
    B.reviveDeathStates=B.reviveDeathStates or {}
    local old=B.reviveDeathStates[arg]
    if old and old.guid==guid and old.dead==dead and old.ghost==ghost then return end
    if old then old.guid=guid; old.dead=dead; old.ghost=ghost else B.reviveDeathStates[arg]={guid=guid,dead=dead,ghost=ghost} end
    -- The spellbook check runs only on an actual change.
    if B.CanRevive and B:CanRevive() then B:RequestRefresh("resurrection state changed",.05) end
    return
  end
  if event=="UNIT_FLAGS" or event=="PVP_TIMER_UPDATE" then
    if B.db.pvpProtection and (event=="PVP_TIMER_UPDATE" or (A.Text(arg) and (arg=="player" or arg:match("^party%d+$") or arg:match("^raid%d+$"))) or B:IsWatchedUnit(arg)) and B:PvPStateChanged(event,arg) then B:InvalidateRoster(); B:RequestRefresh("PvP flags changed",0) end
    if A.Text(arg) and arg=="pet" and B.ReadinessEnabled and (B:ReadinessEnabled("pet") or B:ReadinessEnabled("petFeed")) then B:RequestRefresh("pet flags changed",.05) end
    -- A nearby player flagging or unflagging changes their PvP marker in the Nearby window.
    if B.db.pvpProtection and A.Text(arg) and arg:match("^nameplate%d+$") and B.nearbyUnits and B.nearbyUnits[arg] then
      B.nearbySnapshot=nil; if B.nearbyFrame and B.UpdateNearbyWindow then B:StartTimer("nearby-pvp",.2,function() if not A.Combat() then B:UpdateNearbyWindow() end end) end
    end
    return
  end
    if event=="PLAYER_REGEN_DISABLED" and B.SuspendItemDataRetries then B:SuspendItemDataRetries() end
  if event=="PLAYER_REGEN_ENABLED" and B.ResumeItemDataRetries then B:ResumeItemDataRetries() end
local itemRequested=event=="ITEM_DATA_LOAD_RESULT" and A.Number(arg) and ((B.itemRequests and B.itemRequests[arg]) or (B.itemRequestState and B.itemRequestState[arg]))
  if itemRequested and B.ItemDataResult then
    B:ItemDataResult(arg,castGUID)
    B.readinessInventory=nil -- Item completion also releases cached Healthstone metadata.
    B:PetFeedAutoItemDataChanged(arg)
    if arg==B.db.petFeedFood then
      if B.UpdatePetFeedFoodOption and not A.Combat() then B:UpdatePetFeedFoodOption() end
      if B:ReadinessEnabled("petFeed") then B:RequestRefresh("pet food metadata",.15) end
    end
  end
  if B.SuppliesEvent and B:SuppliesEvent(event,arg) then return end
  if B.ReadinessEvent then
    local ok,handled=pcall(B.ReadinessEvent,B,event,arg,castGUID,spellID)
    if not ok then B.readinessStatus="Class readiness event unavailable"
    elseif handled then return end
  end
  if B.SmartShiftEvent then B:SmartShiftEvent(event,arg,castGUID,spellID) end
  if event=="PLAYER_MOUNT_DISPLAY_CHANGED" or event=="PLAYER_UPDATE_RESTING" or event=="UPDATE_STEALTH" then
    if B.InvalidateSupplies then B:InvalidateSupplies(false) end
    if B.UpdateSupplyBadge then B:UpdateSupplyBadge() end
    if A.Combat() then B.dirty=true else B:Refresh(false) end
    return
  end
  if B.HelperEvent then B:HelperEvent(event,arg,castGUID,spellID) end
  if B.GroupFallbackEvent then B:GroupFallbackEvent(event,arg,castGUID,spellID,extraSpellID) end
  if event=="UNIT_SPELLCAST_SENT" then return end
  if event=="UI_ERROR_MESSAGE" then return end
  if event=="MINIMAP_UPDATE_TRACKING" then
    if not B:HelperEnabled("helperTracking") and not B:HelperEnabled("helperTreasure") then return end
    -- Follow mode: adopt the new choice first; its timer refreshes afterwards (no stale refresh before it).
    if B.QueueTrackingReconcile and B:QueueTrackingReconcile(.3) then return end
  end

  if event=="PLAYER_TARGET_CHANGED" then
    B:InvalidateAura("target")
    if not B:WatchesMaintenanceTarget() then return end
    if B:ModuleOn("nearby") and not A.Combat() then B:RememberNearbyCleanseTarget() end
    -- Clear the old target's secure action first. Then do an immediate scan for
    -- responsiveness and two tiny one-shot settling retries for beta/server lag.
    if not A.Combat() then
      -- An ordinary self or group spell never uses the target token. Clearing it here
      -- makes the same buff or cleanse sound new on every /targetexact and restore.
      local a=B.action
      local independent=a and not a.nearby and not a.quickTarget and a.target~="target"
        and (a.source=="cleanse" or a.source=="spell" or not a.source)
      if not independent then
        B:Commit(nil,"target changed")
      end
      B:Refresh(false)
      B:ScheduleTargetSettling()
    else
      B.targetSettleToken=(B.targetSettleToken or 0)+1
      B.dirty=true
    end
    return
  elseif event=="PLAYER_EQUIPMENT_CHANGED" then
    if B.InvalidateConsumables then B:InvalidateConsumables() end
    if B.RefreshInventoryWindows then B:RefreshInventoryWindows() end
  elseif event=="BAG_UPDATE_DELAYED" then
    if B.ObserveConsumableUse then B:ObserveConsumableUse() end
    if B.InvalidateConsumables then B:InvalidateConsumables() end
    if B.RefreshInventoryWindows then B:RefreshInventoryWindows() end
    if not B:Preference("consumablesEnabled") and not B:GroupPreference("group") and not B.powerBlocked and not (B.WeaponInventoryRelevant and B:WeaponInventoryRelevant()) then return end
  elseif event=="ITEM_DATA_LOAD_RESULT" then
    if not itemRequested then return end
    if B.InvalidateConsumables then B:InvalidateConsumables(arg) end
    if B.RefreshInventoryWindows then B:RefreshInventoryWindows() end
  elseif event=="UNIT_AURA" then
    if A.Text(arg) and arg=="player" and B:ModuleOn("nearby") and B.ScanFavors then B:ScanFavors() end
    if not B:IsWatchedUnit(arg) then return end
    B:InvalidateAura(arg)
  elseif event=="UNIT_CONNECTION" then
    if A.Text(arg) then B:InvalidateAura(arg) end
  elseif event=="GROUP_ROSTER_UPDATE" then
    B:SyncSituation(); B.reviveDeathStates=nil; B.pvpStates=nil
    local n=A.Call(GetNumSubgroupMembers)
    if A.Call(IsInRaid)==false and A.Number(n) and n==0 then B.blessingPlayers=nil end
    B:InvalidateRoster(); B:InvalidateAura()
    if B.UpdateGroupRosterOptions then B:UpdateGroupRosterOptions() end
  elseif event=="PLAYER_ENTERING_WORLD" or event=="ZONE_CHANGED_NEW_AREA" then
    B.reviveDeathStates=nil; B.pvpStates=nil; B.favorAuras=nil; B.favorAurasPrimed=nil
    B:InvalidateRoster(); B:InvalidateAura(); if B.InvalidateConsumables then B:InvalidateConsumables() end

  elseif event=="PLAYER_REGEN_ENABLED" then
    -- Auras may have changed while ordinary Lua scanning was suspended in combat.
    B:InvalidateAura()
  elseif event=="ADDON_RESTRICTION_STATE_CHANGED" or event=="UNIT_AURA_BLOCKED" or event=="UNIT_AURA_BLOCK_LIST_CLEARED" then
    -- Never reuse pre-restriction aura snapshots after the client's secrecy state changes.
    B:InvalidateAura()
  end
  if event=="SPELL_DATA_LOAD_RESULT" and (not A.Number(arg) or not (B.requested and B.requested[arg])) then return end
  -- Mana reserve: crossing the floor in either direction re-checks Nearby straight away
  -- (otherwise the list kept offering buffs after mana dropped below the reserve).
  if event=="UNIT_POWER_UPDATE" and A.Text(arg) and arg=="player" and B:ModuleOn("nearby") and B.ManaFloorReached and (tonumber(B.db.nearbyManaFloor) or 0)>0 then
    B.manaFloorAt=nil; local below=B:ManaFloorReached()
    if below~=B.manaFloorState then B.manaFloorState=below; B.nearbySnapshot=nil; B:RequestRefresh("mana reserve",.05); if B.nearbyFrame and B.UpdateNearbyWindow and not A.Combat() then B:UpdateNearbyWindow() end; return end
  end
  if event=="UNIT_POWER_UPDATE" and (not A.Text(arg) or arg~="player" or not B.powerBlocked) then return end
  if event=="SPELL_UPDATE_COOLDOWN" then
    local hadEvidence=B.gcdEvidence and next(B.gcdEvidence)
    B.gcdEvidence=nil
    if A.Combat() or not (B.cooldownBlocked or B.action or hadEvidence) then return end
    -- Run within the event: the client's isOnGCD classification is explicitly
    -- event-scoped. Always clear the scope, including when refresh fails.
    B.inCooldownEvent=true
    local ok,err=pcall(cooldownPass,hadEvidence and true or false)
    B.inCooldownEvent=nil
    if not ok then B.gcdEvidence=nil; error(err) end
    return
  end
  if castEvents[event] and arg~="player" then return end
  if event=="UNIT_SPELLCAST_SUCCEEDED" then B:ConfirmBGSelfCast(arg,spellID,castGUID); B:BuffCastSucceeded(arg,spellID,castGUID) end
  if event=="UNIT_SPELLCAST_SUCCEEDED" and B.ObserveConsumableUse then B:ObserveConsumableUse(spellID) end
  if event=="UNIT_SPELLCAST_SUCCEEDED" then B:PlaceCast(castGUID) end

  if event=="PLAYER_REGEN_DISABLED" then
    if B.button then B.button.leftPressed=nil; B.button.leftPostHandled=nil; B.button.rightPressed=nil; B.button.rightPostHandled=nil; B.button.rightCast=nil; B.button.neverPress=nil; B.button.rightCleanse=nil; if B.button.rightPress then B.button.rightPress.key=false end; B.button.casting=nil end
    B.manaWaitVisible=nil; B.manaWaitTitle=nil
    B.gcdEvidence=nil
    B.buffCastAttempt=nil; B.buffAuraFresh=nil
    for _,slot in ipairs({"buff-aura-early","buff-aura-settle","buff-aura-late"}) do B:CancelTimer(slot) end
    B.dirty=true; B.pendingReason="combat"
    B:CancelRefreshTimer(); B:CancelWakeTimer(); B:CancelRangeTimer(); B:CancelOverlayTimer(); B.targetSettleToken=(B.targetSettleToken or 0)+1
    for _,slot in ipairs({"target0.18","target0.65","targetLate","effect-once","effect-urgency"}) do B:CancelTimer(slot) end
    B.nearbyBindingSignature=nil; B.nearbyBoundRow=nil
    B.buffQueue=nil; B.buffQueueShown=0
    for _,qb in ipairs(B.queueButtons or {}) do qb.action=nil end
    -- Combat ends the ordinary buff sequence. Preserve other reminders'
    -- deduplication and both sound clocks, even for a very short fight.
    B:CancelBuffChime()
    for key,old in pairs(B.heardReminders or {}) do
      if not old.manual and (not old.source or old.source=="spell") then
        B.heardReminders[key]=nil
        if B.heldSounds then B.heldSounds[key]=nil end
      end
    end
    B.action=nil; B.reason="combat: suspended"
    if B.UpdateBroker then B:UpdateBroker() end
    if GameTooltip then GameTooltip:Hide() end
    return
  end

  if bookEvents[event] then B.blessingClassList=nil; B.dataRetries=0; B.bookDirty=true; B.rankChoiceCache={}; B.coverCache={} end
  if event=="UPDATE_BINDINGS" then B.appearance=nil end
  if event=="PLAYER_LOGIN" or event=="PLAYER_ENTERING_WORLD" then
    -- After login or a loading screen the client can briefly report no auras before the real
    -- list arrives. Stay quiet for a few seconds, then check once with settled data.
    B.confirmedItems=nil; B.confirmedChecks=nil
    B.loadingUntil=GetTime()+4
    B:StartTimer("loading-settle",4.05,function() B.loadingUntil=nil; B:InvalidateAura(); if B.QueueTrackingReconcile then B:QueueTrackingReconcile(.05) end; B:RequestRefresh("loading settled",0) end)
    if B.RegisterOptionsCategory then B:RegisterOptionsCategory() end
    -- SharedMedia may load after BuffTap; register our sounds once it exists.
    if B.RegisterSharedSounds then B:RegisterSharedSounds() end
    B:Refresh(false)
    if B.SyncEditMode then B:SyncEditMode() end
    if B.ScheduleWelcome then B:ScheduleWelcome() end
    return
  end
  if event=="PLAYER_REGEN_ENABLED" then
    if B.trackingFollowPending and B.FollowMinimapTracking then B:CancelTimer("tracking-follow"); B:FollowMinimapTracking(); B.trackingFollowPending=nil end
    B:Refresh(false); if B.ScheduleWelcome then B:ScheduleWelcome() end; return
  end
  B.dirty=true
  -- Raid-wide aura changes coalesce into a few passes per second; your own and your
  -- target's auras keep the short debounce for a responsive reminder.
  local delay=0.05
  if event=="UNIT_AURA" and arg~="player" and arg~="target" then delay=0.2 end
  B:RequestRefresh(event,delay)
end

f:SetScript("OnEvent",function(...)
  local ok,err=pcall(handleEvent,...)
  if not ok then
    B.lastError="event handler: "..publicError(err)
    B.dirty=true
    if B.db and not A.Combat() then pcall(B.ScheduleRefresh,B,0.25,"event error recovery") end
  end
end)

-- Buff pets watches pet summons and replacements on its own frame: the readiness helper
-- registers UNIT_PET for your own pet only, and only when its pet reminder is on.
local petRoster=CreateFrame("Frame")
B.petRosterEvents=petRoster
pcall(petRoster.RegisterEvent,petRoster,"UNIT_PET")
petRoster:SetScript("OnEvent",function(_,_,owner)
  local ok,err=pcall(function()
    if not B.db or B.db.buffPets~=true or not A.Text(owner) then return end
    if owner~="player" and not owner:match("^party[1-4]$") and not owner:match("^raid%d+$") then return end
    local pet=owner=="player" and "pet" or owner:gsub("^party","partypet"):gsub("^raid","raidpet")
    B:InvalidateRoster(); B:InvalidateAura(pet)
    if A.Combat() then B.dirty=true else B:RequestRefresh("pet changed",.1) end
  end)
  if not ok then B.lastError="pet roster: "..publicError(err) end
end)

-- Only installed on builds missing C_Timer.After. Forever 1.60.1 does not use it.
if not (C_Timer and type(C_Timer.After)=="function") then
  f:SetScript("OnUpdate",function(_,dt)
    local pending=B.fallbackRefresh
    if not pending or A.Combat() then return end
    pending.remaining=pending.remaining-dt
    if pending.remaining<=0 then
      B.fallbackRefresh=nil
      if pending.token==B.refreshToken then B.refreshDue=nil; B.refreshReason=nil; B:Refresh(false) end
    end
  end)
end

-- ---------- Slash commands ----------
SLASH_BUFFTAP1="/bufftap"
SLASH_BUFFTAP2="/bt"
-- Shown for anything BuffTap does not know: pages and windows, buffing, then looks and upkeep.
B.SlashHelp={
  "config | find | setup | new | check | checkup | nearby | supplies | supplycheck | camp | situational | here | gear | helpers | settings",
  "bind | unbind | toggle | enable | disable | priority | rebuff | target | targetrebuff | group | smartgroup | groups | groupneed | blessingneed | consumables",
  "position | size | opacity | sound | glow | pulse | language | restore | refresh | status | debug | profile | reset",
}
SlashCmdList.BUFFTAP=function(text)
  if not B.db then B:InitDB() end
  local cmd,arg=(text or ""):match("^%s*(%S*)%s*(.-)%s*$")
  cmd=cmd:lower()
  if cmd=="debug" or cmd=="status" then B:Status(cmd=="debug"); return end
  if cmd=="profile" then
    local v=arg:lower()
    if v=="on" then B.profileEnabled=true; B.profileStats=nil; B:ResetStats(); say("Refresh profiler enabled for this session.")
    elseif v=="off" then B.profileEnabled=false; B.profileStats=nil; B.stats=nil; say("Refresh profiler disabled.")
    elseif v=="reset" then B.profileStats=nil; if B.profileEnabled then B:ResetStats() else B.stats=nil end; say("Refresh profiler reset.")
    else say(L("Usage: %s","/bt profile on | off | reset")) end
    return
  end
  if A.Combat() then say("Settings and refresh are available after combat."); return end
  if cmd=="consumables" and not B:ModuleOn("consumables") then B:FeatureOffMessage(); return end
  if cmd=="" or cmd=="config" then B:Options(); return
  elseif cmd=="find" then B:OpenSettingsSearch(arg); return
  elseif cmd=="camp" then B:ToggleCampTray(); return
  elseif cmd=="setup" then B:RunInitialSetup(); return
  elseif cmd=="helpers" then B:HelperOptions(); return
  elseif cmd=="supplies" then B:ShowSuppliesOptions(); return
  elseif cmd=="new" then B:ShowFeatureIntro(true); return
  elseif cmd=="situational" then B:ShowPlaceOptions(); return
  elseif cmd=="gear" then B:RestoreUsualGear(); return
  elseif cmd=="here" and arg:lower()=="test" then B:TogglePlaceWindowSample(); return -- test builds only
  elseif cmd=="here" then B:SetPlaceWindowShown(not (B.db.placeEnabled==true and B.db.placeWindow==true)); return
  elseif cmd=="supplycheck" then B:ReportSupplies(); return
  elseif cmd=="restore" then B:RestoreHelpers(); return
  elseif cmd=="checkup" then B:ShowReport("checkup"); return
  elseif cmd=="check" or cmd=="groupcheck" then
    if not B:ModuleOn("groupcheck") then B:FeatureOffMessage(); return end
    -- Beta only: /bt check sample party|raid previews the quick strip without a group.
    local kind=arg:lower():match("^sample%s*(%a*)")
    if kind then B:PreviewGroupCheckStrip(kind) else B:ToggleGroupCheck() end
    return
  elseif cmd=="combatprobe" then B:ArmCombatProbe(); return
  elseif cmd=="settings" and B.OpenOptionsCategory then B:OpenOptionsCategory(); return
  elseif cmd=="bind" then
    if arg=="" then B:CaptureBinding(); return end
    local keys={}; for key in arg:upper():gmatch("[^,%s]+") do keys[#keys+1]=key end; B.db.keys=B:NormalizeBindings(keys)
  elseif cmd=="unbind" then B.db.keys={}
  elseif cmd=="reset" then
    -- Destructive: requires an explicit confirmation word, like the button in the settings window.
    if arg~="confirm" then say("This erases this character's BuffTap settings. Type /bt reset confirm to continue."); return end
    B:ResetEverything(); if B.options then B.options:Hide() end
  elseif cmd=="toggle" then B.db.enabled=not B.db.enabled; B:SyncPlaces()
  elseif cmd=="refresh" then B.bookDirty=true
  elseif cmd=="enable" or cmd=="disable" then
    local found=false
    for _,b in ipairs(B:ClassList()) do
      if b.key==arg then
        local root=b.singleKey or b.key
        local on=cmd=="enable"
        if B.ActiveSpec and B:ActiveSpec() and B:SpecRoutes("buffs","buffs",root) then
          B:SetSpecValue(B:ActiveSpec(),"buffs","buffs",on,root)
        elseif B.SetSituationValue then
          local sit=(B.situationCurrent=="party" or B.situationCurrent=="raid") and B:SituationValues(B.situationCurrent,"buffs") and B.situationCurrent or "solo"
          B:SetSituationValue(sit,"buffs","buffs",on,root)
        else B.db.buffs[root]=on; B.coverCache=nil; B.situationDirty=true end
        found=true; break
      end
    end
    if not found then say("Unknown buff key; /bt config lists available buffs."); return end
  elseif cmd=="priority" then
    local key,n=arg:match("^(%S+)%s+(%d+)$")
    if not key then say(L("Usage: %s","/bt priority motw 1")); return end
    local root
    for _,b in ipairs(B:ClassList()) do if b.key==key then root=b.singleKey or b.key; break end end
    if not root then say("Unknown buff key; /bt config lists available buffs."); return end
    local val=math.max(1,math.min(999,tonumber(n) or 1))
    if B.ActiveSpec and B:ActiveSpec() and B:SpecRoutes("buffs","priorities",root) then
      B:SetSpecValue(B:ActiveSpec(),"buffs","priorities",val,root)
    elseif B.SetSituationValue then
      local sit=(B.situationCurrent=="party" or B.situationCurrent=="raid") and B:SituationValues(B.situationCurrent,"buffs") and B.situationCurrent or "solo"
      B:SetSituationValue(sit,"buffs","priorities",val,root)
    else B.db.priorities[root]=val; B.situationDirty=true end
  elseif cmd=="position" then
    local x,y=arg:match("^([%-%.%d]+)%s+([%-%.%d]+)$")
    if not tonumber(x) or not tonumber(y) then say(L("Usage: %s","/bt position 0 -180")); return end
    -- Moves what is on screen: the card stack, or the main icon.
    if B:CardsOn() then B.db.cardX,B.db.cardY=tonumber(x),tonumber(y) else B.db.x,B.db.y=tonumber(x),tonumber(y) end
    B:InitDB()
  elseif cmd=="rebuff" then
    local buffKey,value=arg:match("^(%S+)%s+(%d+)$")
    if buffKey then
      value=tonumber(value); local def=B:FindBuff(buffKey)
      if not def or def.singleKey then say(L("Usage: %s","/bt rebuff 45 | /bt rebuff motw 60")); return end
      B.db.buffSeconds[buffKey]=math.max(0,math.min(600,value)); B:InitDB()
    elseif tonumber(arg) then B.db.seconds=tonumber(arg); B:InitDB()
    else say(L("Usage: %s","/bt rebuff 45 | /bt rebuff motw 60")); return end
  elseif cmd=="size" or cmd=="opacity" or cmd=="seconds" then
    if not tonumber(arg) then say("Specify a number."); return end
    B.db[cmd]=tonumber(arg); B:InitDB()
  elseif cmd=="groupneed" then
    local buffKey,value=arg:match("^(%S+)%s+(%d+)$")
    if buffKey then
      local def=B:FindBuff(buffKey); value=tonumber(value)
      if not def or not value then say(L("Usage: %s","/bt groupneed 3 | /bt groupneed motw 4")); return end
      B:SetGroupNeed(def,value)
    else
      local value=tonumber(arg); if not value then say("Specify 1 through 5 players."); return end
      B:GroupSettings(nil,true).groupNeed=math.max(1,math.min(5,math.floor(value+0.5))); B:NormalizeGroupNeeds(B:ActiveGroupContext()); B:InitDB()
    end
  elseif cmd=="blessingneed" then
    local value=tonumber(arg); if not value then say("Specify 1 through 5 players."); return end
    B:GroupSettings(nil,true).blessingNeed=math.max(1,math.min(5,math.floor(value+0.5))); B:NormalizeGroupNeeds(B:ActiveGroupContext()); B:InitDB()
  elseif cmd=="targetrebuff" then
    local buffKey,value=arg:match("^(%S+)%s+(%d+)$")
    if buffKey then
      local def=B:FindBuff(buffKey); value=tonumber(value)
      if not def or def.singleKey or not value then say(L("Usage: %s","/bt targetrebuff 300 | /bt targetrebuff motw 1800")); return end
      B.db.targetBuffSeconds[buffKey]=math.max(30,math.min(1800,math.floor(value/30+0.5)*30))
    else
      local value=tonumber(arg); if not value then say(L("Usage: %s","/bt targetrebuff 300 | /bt targetrebuff motw 1800")); return end
      B.db.targetSeconds=math.max(30,math.min(1800,math.floor(value/30+0.5)*30))
    end
    B:InitDB()
  elseif cmd=="groups" then
    local chosen={}
    if arg=="all" then for i=1,8 do chosen[i]=true end
    elseif arg=="none" then for i=1,8 do chosen[i]=false end
    else
      for n in arg:gmatch("%d+") do local i=tonumber(n); if i and i>=1 and i<=8 then chosen[i]=true end end
      if next(chosen)==nil then say(L("Usage: %s","/bt groups 1,2,3 | all | none")); return end
      for i=1,8 do if chosen[i]==nil then chosen[i]=false end end
    end
    for i=1,8 do B:SetRaidGroupColumn(i,chosen[i]==true) end
  elseif cmd=="sound" or cmd=="glow" or cmd=="pulse" or cmd=="group" or cmd=="smartgroup" or cmd=="target" or cmd=="consumables" then
    if arg~="on" and arg~="off" then say("Use on or off."); return end
    local on=arg=="on"
    local key=cmd=="smartgroup" and "smartGroup" or (cmd=="target" and "friendlyTarget" or (cmd=="consumables" and "consumablesEnabled" or cmd))
    if cmd=="consumables" then
      B:SetActiveConsumablesEnabled(on)
    else
      B.db[key]=on
    end
    -- Group settings live per Party/Raid setup once those exist; write the active one too.
    if (key=="group" or key=="smartGroup") and B.GroupSettings then
      local ctx=B:ActiveGroupContext()
      local gs=B:GroupSettings(ctx,true)
      if type(gs)=="table" then gs[key]=on end
      if key=="group" and on and ctx=="Party" and A.Class("player")=="PALADIN" then B.db.blessingPartyExcluded=false end
    end
    if cmd=="glow" or cmd=="pulse" then B.db.effectStyle=nil end
    if cmd=="consumables" and B.InvalidateConsumables then B:InvalidateConsumables() end
    B.situationDirty=true
  elseif cmd=="language" or cmd=="lang" then
    local lower=arg:lower()
    if arg=="" or lower=="status" then
      local T=B.OptionsTheme
      local reqFont=T and T.requestedLocaleFont or "unknown"
      local loaded=T and T.localeFontLoaded==true and "yes" or "no"
      say("Language: pref="..tostring(B:LanguagePreference()).." active="..tostring(B.locale).." client="..tostring(B.clientLocale).." font="..tostring(reqFont).." loaded="..loaded)
      if B.languageFontFallback then say(L("Saved language %s needs a font this client cannot load; using the game language.",B.languageFontFallback)) end
      say(L("Usage: %s","/bt language <auto|enUS|deDE|esES|frFR|itIT|ptBR|ruRU|zhCN|zhTW|koKR>"))
      return
    end
    local resolved=B.ResolveLanguageInput and B:ResolveLanguageInput(arg)
    local set,why
    if resolved then set,why=B:SetLanguagePreference(resolved) end
    if why=="font unavailable" then say("That language needs a font this game client cannot load. Language unchanged."); return end
    if not resolved or not set then
      say(L("Unknown language. Use: %s","auto, enUS, deDE, esES, frFR, itIT, ptBR, ruRU, zhCN, zhTW, koKR"))
      return
    end
    if B.options and B.options.languageChoice then B.options.languageChoice:SetText(B:LanguageLabel(resolved)) end
    say(L("Language preference set to %s. Type /reload to apply.",resolved))
    return
  else
    for _,line in ipairs(B.SlashHelp) do
      local visible=B:ModuleOn("camping") and line or line:gsub(" | camp | "," | ")
      if not B:ModuleOn("nearby") then visible=visible:gsub(" | nearby | "," | ") end
      if not B:ModuleOn("groupcheck") then visible=visible:gsub(" | check | "," | ") end
      if not B:ModuleOn("supplies") then visible=visible:gsub(" | supplies | supplycheck | "," | ") end
      if not B:ModuleOn("consumables") then visible=visible:gsub(" | consumables$","") end
      if not B:ModuleOn("situational") then visible=visible:gsub(" | situational | here | "," | ") end
      say(L("Commands: %s","/bt "..visible))
    end
    return
  end
  B.appearance=nil
  B:Refresh(false); B:Status(false)
end
