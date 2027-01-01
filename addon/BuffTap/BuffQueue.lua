-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
-- Opt-in queue of further pending buff spells, shown as smaller clickable icons below the
-- reminder. Each icon is its own secure button: prepared out of combat only, cleared by the
-- secure state driver in combat, and revalidated (identity, eligibility, need) on every click.
-- Icons never receive key bindings; your BuffTap binding stays on the main reminder.
local _,B=...
local A=B.API
local MAX_ICONS=4
local MAX_PASSES=12
local GAP=4
B.BuffQueueLimit=MAX_ICONS
-- The Cards stack has room for one more than the icon row.
local function room(self) return self.CardsOn and self:CardsOn() and MAX_ICONS+1 or MAX_ICONS end

function B:BuffQueueEnabled() return self.db and self.db.enabled==true and self.db.buffQueue==true end
function B:BuffQueueIconSize() return math.max(16,math.floor((A.Number(self.db.size) and self.db.size or 64)*0.55+.5)) end

local function isBuffSpell(action)
  return action and not action.manual and not action.nearby and not action.groupCast and not action.bgSelf
    and (action.source==nil or action.source=="spell") and action.secureType=="spell" and A.Number(action.id)
    and A.Text(action.key) and B:FindBuff(action.key)~=nil
end

-- Select state that the extra passes must not leave behind for status text, wakes or diagnostics.
local SAVED={"nextWakeDelay","rangeBlocked","rangeBlockedActions","rangeBlockedKeys","powerBlocked","manaFloorBlocked","manaBlocked","mainManaBlocked",
  "cooldownBlocked","dataPending","targetDataPending","buffDataUnavailable","ownershipUnavailable","pvpBlocked","deferredBlocked",
  "blessingClassList","diagnostics","captureDiagnostics"}

B.BuffQueueSaved=SAVED

local function exclude(self,action)
  local def=self:FindBuff(action.key); if not def then return false end
  local root=self:RootKey(def)
  if action.groupCast then
    -- A group spell covers more players than its target; leave its whole family to the main button.
    self.queueExcludeFamily[root]=true
    if def.kind=="blessing" then self.queueNoBlessings=true end
    return true
  end
  local guid=action.target=="player" and A.Call(UnitGUID,"player") or action.targetGUID
  if not A.Text(guid) then return false end
  self.queueExclude[root..":"..guid]=true
  if def.kind=="blessing" then self.queueBlessingGUIDs[guid]=true end
  return true
end

-- Runs the buff-only selection again with everything already shown excluded. One icon per buff
-- family; its count is how many further players need that buff. Out of combat only.
function B:CollectBuffQueue(main)
  local out={}; self.buffQueueMore=nil
  if A.Combat() or not self:BuffQueueEnabled() or not self.EngineSelect then return out end
  if self:ReminderPauseReason() or self:BGSelfMode() then return out end
  if main and main.nearby then return out end
  local saved={}; for _,k in ipairs(SAVED) do saved[k]=self[k] end
  self.queueExclude={}; self.queueExcludeFamily={}; self.queueBlessingGUIDs={}; self.queueNoBlessings=nil
  if main and main.key and self:FindBuff(main.key) and (main.source==nil or main.source=="spell") then exclude(self,main) end
  self.queuePass=true; self.queueReads={}; self.queueRecipients={}; self.queueSettled={}; self.captureDiagnostics=false
  local families={}; local passes=0; local lastRoot,more; local limit=room(self)
  local ok,err=pcall(function()
    for _=1,MAX_PASSES do
      passes=passes+1
      local action=self.EngineSelect(self)
      if not isBuffSpell(action) or not exclude(self,action) then lastRoot=nil; break end
      local def=self:FindBuff(action.key); local root=self:RootKey(def)
      local entry=families[root]
      if entry then entry.count=entry.count+1; lastRoot=root
      elseif #out<limit then entry={action=action,count=1}; families[root]=entry; out[#out+1]=entry; lastRoot=root
      else lastRoot=nil; more=true; break end
    end
  end)
  if passes>=MAX_PASSES and lastRoot and families[lastRoot] then families[lastRoot].atLeast=true end
  self.queuePass=nil; self.queueReads=nil; self.queueRecipients=nil; self.queueSettled=nil; self.queueExclude=nil; self.queueExcludeFamily=nil; self.queueBlessingGUIDs=nil; self.queueNoBlessings=nil
  for _,k in ipairs(SAVED) do self[k]=saved[k] end
  if not ok then self.buffQueueError=tostring(err); return {} end
  self.buffQueueMore=more
  return out
end

local SAFETY=[[
  if newstate == "blocked" then
    self:SetAttribute("type1", nil)
    self:SetAttribute("spell", nil)
    self:SetAttribute("unit", nil)
    self:Hide()
  end
]]

local function clear(button)
  if not button or A.Combat() then return end
  button:Hide()
  button:SetAttribute("type1",nil); button:SetAttribute("spell",nil); button:SetAttribute("unit",nil)
  button.action=nil
end

function B:ClearBuffQueue()
  if A.Combat() then return end
  for _,button in ipairs(self.queueButtons or {}) do clear(button) end
  self.buffQueue=nil; self.buffQueueShown=0; self.buffQueueMore=nil
end

-- Click-time check, mirroring the main reminder's spell path. Never swaps in another action.
function B:ValidateQueueClick(button)
  local action=button and button.action
  if A.Combat() or not action or not self:BuffQueueEnabled() then return false,"no queued action" end
  if self:SyncSituation() or not self:SituationActionCurrent(action) then return false,"setup changed before click" end
  local paused=self:ActionPauseReason(action); if paused then return false,paused end
  if self.HelperSuppressed and self:HelperSuppressed(action) then return false,"dismissed" end
  if button:GetAttribute("spell")~=action.id or button:GetAttribute("unit")~=action.target or button:GetAttribute("type1")~="spell" then return false,"secure payload changed" end
  if action.target~="player" and (not A.Text(action.targetGUID) or A.Call(UnitGUID,action.target)~=action.targetGUID) then return false,"target identity changed or unreadable" end
  local valid,why=self:Validate(action)
  if not valid then return false,why or "click validation failed" end
  local def=self:FindBuff(action.key)
  if not def then return false,"buff disabled before click" end
  local allowed=self:Enabled(def)
    or (action.blessingAssigned and def.kind=="blessing" and self:BlessingAssignmentsActive())
    or (action.quickTarget and (
      (def.kind=="blessing" and self.db.targetClassBlessings==true)
      or self:TargetBuffEnabled(def)
    ))
  if not allowed then return false,"buff disabled before click" end
  if not self:ClickRoleAllowed(action,def) then return false,"recipient role changed before click" end
  local auras=self:GetAuras(action.target,true,true)
  if not auras then return false,"action no longer verifiable" end
  if not self:BlessingActionAllowed(action) then return false,"blessing ownership changed before click" end
  local missing=self:Missing(def,action,auras,action.quickTarget and self:TargetRebuffSeconds(def) or nil)
  if not missing then return false,"action no longer missing" end
  return true
end

function B:CreateQueueButton(index)
  if A.Combat() then return nil end
  self.queueButtons=self.queueButtons or {}
  if self.queueButtons[index] then return self.queueButtons[index] end
  local ok,b=pcall(CreateFrame,"Button","BuffTapQueueButton"..index,UIParent,"SecureActionButtonTemplate,SecureHandlerStateTemplate")
  if not ok or not b then return nil end
  b:Hide(); self:SetGameplayLayer(b,"buff"); b:SetClampedToScreen(true)
  -- Up-only clicks need useOnKeyDown=false; otherwise the ActionButtonUseKeyDown CVar makes the
  -- secure template act on key-down only and the release click casts nothing.
  b:RegisterForClicks("LeftButtonUp"); b:SetAttribute("useOnKeyDown",false)
  b:SetAttribute("checkselfcast",false); b:SetAttribute("checkfocuscast",false); b:SetAttribute("checkmouseovercast",false)
  local driverOK,driverResult=false,nil
  if pcall(b.SetAttribute,b,"_onstate-safety",SAFETY) and type(RegisterStateDriver)=="function" then
    driverOK,driverResult=pcall(RegisterStateDriver,b,"safety","[combat][@player,dead][mounted][vehicleui][petbattle] blocked; ready")
  end
  if not driverOK or driverResult==false then
    pcall(b.Hide,b); self.buffQueueError="queue secure driver unavailable"; return nil
  end
  -- Rearm as soon as the driver reports ready after combat, death or a dismount.
  b:HookScript("OnAttributeChanged",function(_,key,value)
    if key=="state-safety" and value=="ready" and B.db and not A.Combat() then B:RequestRefresh("queue safety ready",0) end
  end)
  b.icon=b:CreateTexture(nil,"ARTWORK"); b.icon:SetAllPoints()
  b.count=b:CreateFontString(nil,"OVERLAY","GameFontNormalSmall"); b.count:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",-2,2)
  b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
  b:SetScript("OnEnter",function(s)
    local action=s.action
    if A.Combat() or not action or not GameTooltip then return end
    GameTooltip:SetOwner(s,"ANCHOR_RIGHT")
    if GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(action.id) else GameTooltip:SetText(action.name) end
    GameTooltip:AddLine(B:Text("Next: %s",action.targetName or action.target or "?"),0.4,1,0.8)
    if (s.queueCount or 1)>1 then GameTooltip:AddLine(B:Text(s.queueAtLeast and "At least %d players need this buff." or "%d players need this buff.",s.queueCount),0.85,0.85,0.85) end
    GameTooltip:AddLine(B:Text("Click to cast it now."),0.75,0.75,0.75,true)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  b:SetScript("OnMouseDown",function(s,button)
    if button=="LeftButton" then s.press=s.action or false end
  end)
  b:SetScript("PreClick",function(s,button)
    if A.Combat() or (button and button~="LeftButton") then return end
    local old,a=s.press,s.action; s.press=nil
    if old~=nil and (not old or not a or old.id~=a.id or old.key~=a.key or old.target~=a.target or old.targetGUID~=a.targetGUID) then
      clear(s); B:RequestRefresh("queue recipient changed",.05); return
    end
    local okClick,valid,why=pcall(B.ValidateQueueClick,B,s)
    if not okClick or not valid then
      clear(s)
      B.buffQueueReason=okClick and why or "click validation unavailable"
      B:RequestRefresh("queue click changed",0.05)
    else
      B:BeginHelperAttempt(s.action)
    end
  end)
  b:SetScript("PostClick",function(s,button)
    if A.Combat() or (button and button~="LeftButton") then return end
    local action=s.action
    if action then B:InvalidateAura(action.target) end
    B.dirty=true; B:RequestRefresh("queue post-click",0.12)
  end)
  self.queueButtons[index]=b
  return b
end

-- Height of the reminder labels below the main icon (same rule as the manual consumables row).
function B:ReminderLabelsBelow()
  local d=self.db
  if d.labelPosition=="left" or d.labelPosition=="right" then return 0 end
  local labels=d.labelPosition=="above" and 0 or (d.showTargetName and 1 or 0)
  if d.labelPosition=="below" and d.showBuffName then labels=labels+1 end
  return labels>0 and labels*math.max(10,d.labelSize or 10)+(d.labelGap or 5)+(labels-1)*2 or 0
end
-- Extra height the queue row takes below the reminder, so the consumables row can move down.
function B:BuffQueueOffset()
  if not self.buffQueueShown or self.buffQueueShown<1 then return 0 end
  return self:BuffQueueIconSize()+GAP+2
end

-- A short-lived copy of the promoted texture, never a moving button.
-- Only a confirmed main cast can promote a previously visible queued buff.
local function lift(self,main,idx,count)
  local frame=self.button
  local fx=frame.queueLift
  if not fx then
    local tex=frame:CreateTexture(nil,"OVERLAY",nil,2); tex:Hide()
    local group=tex:CreateAnimationGroup()
    local move=group:CreateAnimation("Translation")
    local grow=group:CreateAnimation("Scale")
    local fade=group:CreateAnimation("Alpha")
    for _,a in ipairs({move,grow,fade}) do a:SetDuration(.16) end
    grow:SetOrigin("CENTER",0,0); fade:SetFromAlpha(.72); fade:SetToAlpha(0)
    group:SetScript("OnFinished",function() tex:Hide() end)
    group:SetScript("OnStop",function() tex:Hide() end)
    frame:HookScript("OnHide",function() group:Stop(); tex:Hide() end)
    fx={tex=tex,group=group,move=move,grow=grow}; frame.queueLift=fx
  end
  local size=self:BuffQueueIconSize()
  local x=(idx-(count+1)*.5)*(size+GAP)
  local y=-self.db.size/2-self:ReminderLabelsBelow()-GAP-2-size/2
  fx.group:Stop(); fx.tex:ClearAllPoints(); fx.tex:SetPoint("CENTER",frame,"CENTER",x,y)
  fx.tex:SetSize(size,size); fx.tex:SetTexture(main.icon)
  local z=self.db.iconStyle=="modern" and .08 or 0
  fx.tex:SetTexCoord(z,1-z,z,1-z)
  fx.move:SetOffset(-x,-y); fx.grow:SetScale(self.db.size/size,self.db.size/size)
  fx.group:Play(); fx.tex:Show()
end
local function promote(self,main,hidden)
  local pending=self.iconLiftPending
  if not pending then return end
  self.iconLiftPending=nil
  if hidden or not isBuffSpell(main) or not main.icon or self:CardsOn() or self.nearbyQuietAction
    or not self:BuffQueueEnabled() or self.db.optionsReduceMotion or GetTime()-pending>.4 then return end
  for i=1,self.buffQueueShown or 0 do
    local b=self.queueButtons and self.queueButtons[i]
    local a=b and b:IsShown() and b.action
    if a and not a.nearby and not a.nearbyGroup and not main.nearbyGroup and a.key==main.key and a.id==main.id and a.targetGUID==main.targetGUID then
      local ok,err=pcall(lift,self,main,i,self.buffQueueShown)
      if not ok then self.iconLiftError=tostring(err) end
      return
    end
  end
end

function B:UpdateBuffQueue(main)
  if A.Combat() then return end
  local hidden=not self:ReminderShown() or not (self.button and self.button:IsShown()) or (self.SpecUnresolved and self:SpecUnresolved())
  promote(self,main,hidden)
  local entries=hidden and {} or self:CollectBuffQueue(main)
  self.buffQueue=entries; self.buffQueueShown=0; if hidden then self.buffQueueMore=nil end
  local size=self:BuffQueueIconSize()
  local total=#entries
  local width=total*size+(total-1)*GAP
  local y=self.db.y-self.db.size/2-self:ReminderLabelsBelow()-GAP-2-size/2
  for i=1,math.max(MAX_ICONS,total,#(self.queueButtons or {})) do
    local entry=entries[i]
    local b=(entry and self:CreateQueueButton(i)) or (self.queueButtons and self.queueButtons[i])
    if b then
      clear(b)
      if entry and b:GetAttribute("state-safety")=="ready" then
        local action=entry.action
        action.situationRevision=self.situationRevision or 0
        b:SetAttribute("spell",action.id); b:SetAttribute("unit",action.target); b:SetAttribute("type1","spell")
        if b:GetAttribute("spell")==action.id and b:GetAttribute("unit")==action.target and b:GetAttribute("type1")=="spell" then
          b.action=action; b.queueCount=entry.count; b.queueAtLeast=entry.atLeast
          b:SetSize(size,size); b:ClearAllPoints()
          b:SetPoint("CENTER",UIParent,"CENTER",self.db.x-width/2+size/2+(i-1)*(size+GAP),y)
          b:SetAlpha(A.Number(self.db.opacity) and self.db.opacity or 1)
          b.icon:SetTexture(action.icon)
          self:ApplyIconStyle(b,b.icon,self.db.iconStyle)
          local shade=(self:CardsOn() or self.db.iconStyle=="modern") and 1 or .86
          b.icon:SetVertexColor(shade,shade,shade)
          b.count:SetText((entry.count>1 or entry.atLeast) and (tostring(entry.count)..(entry.atLeast and "+" or "")) or "")
          b:Show(); self.buffQueueShown=self.buffQueueShown+1
        else clear(b) end
      end
    end
  end
end
