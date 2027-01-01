-- This Source Code Form is subject to the terms of the Mozilla Public
-- License, v. 2.0. See LICENSE-MPL-2.0.txt.
local _,B=...
local A=B.API
local function L(key,...) return B:Text(key,...) end

-- A small window that lists what the situational rules offer right now. It decides nothing itself: the ready rows are
-- the actions PlaceRules already worked out, and every click checks the rule, place and item again.
-- Its rows can use items, so the game does not allow changing them in combat. The window hides itself for the fight.
local WIDTH,HEADER,ROW,VISIBLE,MORE_ROWS,NOTICES,NOTICE_TIME=240,21,27,5,8,3,4
-- Width, row height, rows shown, scale and text follow the Nearby window's settings (see layoutWindow).
local FONT,SIZE,FLAGS,SCALE=nil,11,"",1
local function setFont(text,size)
  local ok,applied=pcall(text.SetFont,text,FONT or B:GameplayFontPath(),size,FLAGS)
  if not ok or applied==false then pcall(text.SetFont,text,B:GameplayFontPath(),size,FLAGS) end
end
local WAITING={worn=true,active=true,done=true,waiting=true,soon=true,cooldown=true,missing=true,unusable=true,
  unknown=true,yours=true,hands=true,paused=true,mounted=true,mybuffs=true,noweapons=true}

local function keyOf(action)
  return action.kind..":"..tostring(action.rule and action.rule.id or "slot")..":"..tostring(action.slot or "")
end
local function wornID(slot)
  local ok,id=pcall(GetInventoryItemID,"player",slot)
  return ok and A.Number(id) and id or nil
end
local function reduced(self) return self.db.optionsReduceMotion==true end
-- The game keeps the rows switched off in stealth, vehicles and pet battles, so nothing is offered there.
local function paused(self)
  if A.Call(IsMounted)~=true and self:Stealthed() then return true end
  local f=self.placeWindow
  return f and f.rows and f.rows[1]:GetAttribute("state-safety")=="blocked" or false
end

-- ---------- Sample list (test builds only) ----------
-- /bt here test fills the window with made-up entries that change by themselves. Nothing is saved, no row is ever
-- armed, and every click only explains that it is a sample.
local SAMPLE_NOTE="Sample list. Clicks do nothing. Type /bt here test again to stop."
local SAMPLE_READY={
  {id="s1",kind="wear",item=7052,slot=6,state="swimming",queued=true},
  {id="s2",kind="use",item=13457,place="raids",queued=true},
  -- Comes and goes, so something becomes ready and something finishes every few seconds.
  {id="s3",kind="wear",item=12846,slot=13,place="biome:forest",phases={[1]=true,[2]=true}},
  {id="s4",kind="use",item=13180,place="dungeons",phases={[2]=true,[3]=true,[0]=true}},
  {id="s5",kind="wear",item=15782,slot=16,place="all"},
  {id="s6",kind="wear",item=23206,slot=14,place="all",how="remind"},
  {id="s7",kind="wear",item=272440,slot=13,place="biome:city"},
  {id="s8",kind="wear",item=13243,slot=17,place="all"},
}
local SAMPLE_WAITING={
  {id="w1",item=277910,why="cooldown"},{id="w2",item=23081,why="missing"},{id="w3",item=18310,why="worn"},
}
local function sampleReady(self)
  local out,phase={},self.placeWindowSample.step%4
  for i,entry in ipairs(SAMPLE_READY) do
    if not entry.phases or entry.phases[phase] then
      local action={kind=entry.kind,item=entry.item,slot=entry.slot,sample=true,
        reason=entry.state and self:PlaceStateName(entry.state) or self:PlaceName(entry.place),
        rule={id=entry.id,how=entry.how or "icon",places={},items={entry.item},slot=entry.slot}}
      out[#out+1]={key=keyOf(action),action=action,queued=entry.queued==true,order=i}
    end
  end
  return out
end
local function sampleWaiting(self)
  local out={}
  for _,entry in ipairs(SAMPLE_WAITING) do
    local rule={id=entry.id,how="icon",items={entry.item},places={}}
    out[#out+1]={rule=rule,name=self:PlaceItemName(entry.item),icon=self:IconFor(entry.item),
      status=self:PlaceStatusText(rule,entry.why)}
  end
  return out
end
local function sampleTick(self)
  -- The Argent Dawn entry just finished, which is a good moment to show what an applied change looks like.
  if self.placeWindowSample.step%4==3 then self:NotePlaceApplied("%s is now on.",12846) end
  self:StartTimer("place-sample",4,function()
    if not B.placeWindowSample then return end
    if not A.Combat() then
      B.placeWindowSample.step=B.placeWindowSample.step+1
    end
    sampleTick(B); B:UpdatePlaceWindow()
  end)
end
-- Returns true when a sample list was showing.
function B:StopPlaceWindowSample()
  if not self.placeWindowSample then return false end
  self.placeWindowSample=nil; self:CancelTimer("place-sample"); self.placeWindowNotices=nil
  self.placeWindowOffset=0; self.placeWindowList=nil; self.placeWindowSeen=nil; self.placeWindowShown=nil
  return true
end
function B:TogglePlaceWindowSample()
  if not self:ModuleOn("situational") then self:FeatureOffMessage(); return end
  if A.Combat() then B.Print(L("The Situational window can be changed after combat.")); return end
  if self:StopPlaceWindowSample() then self:UpdatePlaceWindow(); return end
  if not self:GroupCheckSamplesAllowed() then B.Print(L("Samples are only available in test builds.")); return end
  self:StopPlaceEquip()
  self.placeWindowSample={step=0}
  self.placeWindowOffset=0; self.placeWindowList=nil; self.placeWindowSeen=nil; self.placeWindowShown=nil
  self:UpdatePlaceWindow(); sampleTick(self)
  B.Print(L(SAMPLE_NOTE))
end

-- ---------- What to show ----------
-- Ready actions that wait for a click and those on the main reminder, in the order of your rules.
function B:PlaceWindowReady()
  if paused(self) then return {} end
  if self.placeWindowSample then return sampleReady(self) end
  local order,out,seen={},{},{}
  for i,rule in ipairs(self.db.placeRules) do order[rule.id]=i end
  for _,list in ipairs({self.placeQueueDue or {},self.placeDue or {}}) do
    for _,action in ipairs(list) do
      local key=keyOf(action)
      if not seen[key] then
        seen[key]=true
        local queued=list==self.placeQueueDue and self:PlaceCanQueue(self:PlaceActionKey(action))
        out[#out+1]={key=key,action=action,queued=queued,
          order=action.rule and order[action.rule.id] or 1000+(action.slot or 0)}
      end
    end
  end
  table.sort(out,function(a,b) if a.order~=b.order then return a.order<b.order end return a.key<b.key end)
  return out
end
-- A few words on why this is offered: the matching place and, when the rule has one, the matching state.
function B:PlaceWindowReason(action,ctx)
  local rule=action.rule
  if action.kind=="back" or action.hands or not rule then return L("Put your usual item back") end
  local place
  for _,key in ipairs(rule.places or {}) do
    if key~="all" and ctx and self:PlaceMatches(key,ctx)==true then place=self:PlaceName(key); break end
  end
  local state=rule.state and rule.state~="any" and self:PlaceStateName(rule.state) or nil
  if state and place then return place.." \194\183 "..state end
  if state or place then return state or place end
  -- Only claim "Everywhere" when the rule says so.
  for _,key in ipairs(rule.places or {}) do if key=="all" then return self:PlaceName("all") end end
  return ""
end
-- Rules that are in place or held up, for the folded section.
function B:PlaceWindowWaiting(ready)
  if self.placeWindowSample then return sampleWaiting(self) end
  local busy,out={},{}
  for _,entry in ipairs(ready) do if entry.action.rule then busy[entry.action.rule.id]=true end end
  for _,rule in ipairs(self.db.placeRules) do
    local status=rule.enabled and self.placeStatus and self.placeStatus[rule.id]
    if status and WAITING[status] and not busy[rule.id] then
      local name,icon=self:PlaceRuleLook(rule)
      out[#out+1]={rule=rule,name=name,icon=icon,status=self:PlaceStatusText(rule,status)}
    end
  end
  return out
end

-- ---------- What the window speaks for ----------
-- Whether the window can really be clicked right now, for one effect or at all.
function B:PlaceWindowOffers(effect)
  local f=self.placeWindow
  if not f or not f:IsShown() or paused(self) then return false end
  for _,row in ipairs(f.rows) do
    if effect and row:IsShown() and row.action and row.action.effect==effect then
      return not row.unsafe and not row.refused and row:GetAttribute("state-safety")~="blocked"
    end
  end
  -- An effect without a visible row, such as one scrolled out of view, is not on offer. The usual reminder keeps it.
  if effect then return false end
  return not f.rows[1].unsafe
end
-- A short line for something that was applied without a click in this window.
function B:NotePlaceApplied(text,item,name)
  if not self:PlaceWindowWanted() then return end
  local list=self.placeWindowNotices or {}; self.placeWindowNotices=list
  list[#list+1]={text=L(text,name or self:PlaceItemName(item)),icon=item and self:IconFor(item),untilAt=GetTime()+NOTICE_TIME}
  while #list>NOTICES do table.remove(list,1) end
end
local function currentNotices(self,now)
  local out={}
  for _,notice in ipairs(self.placeWindowNotices or {}) do if notice.untilAt>now then out[#out+1]=notice end end
  self.placeWindowNotices=out[1] and out or nil
  return out
end
-- An entry your BuffTap key could take has left the list. Once its rule confirms it, that gets a line too.
local APPLIED={worn="%s is now on.",active="%s is active.",done="%s was used."}
local function followQueued(self,ready,now)
  local waiting=self.placeWindowQueued or {}
  local here={}
  for _,entry in ipairs(ready) do here[entry.key]=true end
  for _,old in ipairs(self.placeWindowList or {}) do
    if old.queued and old.action and not old.action.sample and not here[old.key] and not waiting[old.key] then
      waiting[old.key]={action=old.action,untilAt=now+6}
    end
  end
  for key,item in pairs(waiting) do
    local action=item.action
    local text
    if action.kind=="back" then text=wornID(action.slot)==action.item and "%s is back on."
    else text=APPLIED[action.rule and self.placeStatus and self.placeStatus[action.rule.id] or ""] end
    if text then self:NotePlaceApplied(text,action.item,action.name) end
    if text or here[key] or now>=item.untilAt then waiting[key]=nil end
  end
  self.placeWindowQueued=next(waiting) and waiting or nil
end

-- ---------- Equip ready gear ----------
-- An unreadable weapon counts as two-handed, the same careful answer the swap itself gives.
local function twoHander(id)
  local ok,_,_,_,loc=pcall(C_Item and C_Item.GetItemInfoInstant or error,id)
  return not ok or not A.Text(loc) or loc=="" or loc=="INVTYPE_2HWEAPON"
end
-- Which ready gear one press would put on, and what it would leave out and why. Ready entries arrive in rule order,
-- so when two clash over your hands the rule higher in your list wins.
function B:PlaceEquipPlan(ready)
  local plan,left,slots={}, {}, {}
  for _,entry in ipairs(ready or self:PlaceWindowReady()) do
    local action=entry.action
    if action.kind=="wear" and not action.hands then
      local why
      local slot=action.slot
      if action.rule.how=="remind" then why=L("Put it on yourself")
      elseif action.note=="unbound" then why=L("It may bind to you, so click its own row")
      elseif slots[slot] then why=L("A rule above comes first")
      elseif slot==16 and twoHander(action.item) and (slots[17] or wornID(17)) then why=L("Blocked by your other hand")
      elseif slot==17 and slots[16] and twoHander(slots[16].item) then why=L("Blocked by your other hand")
      elseif slot==17 and not slots[16] and wornID(16) and twoHander(wornID(16)) then why=L("Blocked by your other hand") end
      if why then left[#left+1]={action=action,why=why}
      else slots[slot]=action; plan[#plan+1]=action end
    end
  end
  -- The main hand goes first, so a one-hander frees the off hand before anything is put there.
  table.sort(plan,function(a,b) return a.slot<b.slot end)
  return plan,left
end
-- For the preview: gear that never became ready because another rule or your other hand is in the way, and weapons
-- waiting after fishing, which keep their own click.
function B:PlaceEquipLeftOut()
  local _,left=self:PlaceEquipPlan()
  local out={}
  for _,entry in ipairs(left) do out[#out+1]={item=entry.action.item,why=entry.why} end
  for _,entry in ipairs(self:PlaceWindowReady()) do
    if entry.action.kind=="wear" and entry.action.hands then
      out[#out+1]={item=entry.action.item,why=L("Click its own row")}
    end
  end
  if self.placeWindowSample then return out end
  for _,rule in ipairs(self.db.placeRules) do
    local status=rule.enabled and not rule.kind and self.placeStatus and self.placeStatus[rule.id]
    if status=="waiting" or status=="hands" then
      local _,item=self:PlaceRuleItem(rule)
      out[#out+1]={item=item or rule.items[1],why=self:PlaceStatusText(rule,status)}
    end
  end
  return out
end
local function names(self,list,from)
  local out={}
  for i=from,#list do out[#out+1]=self:PlaceItemName(list[i].item) end
  return table.concat(out,", ")
end
-- Pieces that changed after the click stay where they are, and one line says why.
local function tellLeftOut(self,batch)
  local out={}
  for _,entry in ipairs(batch.left) do
    if entry.line then B.Print(entry.line) else out[#out+1]=self:PlaceItemName(entry.item).." - "..entry.why end
  end
  if out[1] then B.Print(L("Left out:").." "..table.concat(out,", ")) end
end
-- The item ID alone proves nothing. The planned copy counts, and so does an identical one the game chose for our own
-- request, which is what the swap itself accepts.
local function isOn(batch,entry)
  if wornID(entry.slot)~=entry.item then return false end
  local guid=B.PlaceTools.copyID(nil,entry.slot)
  if not guid then return false elseif guid==entry.guid then return true end
  return batch.sent==true and entry.key~=nil
    and B.PlaceTools.fullKey(A.Call(GetInventoryItemLink,"player",entry.slot))==entry.key
end
-- On and settled, so the next swap may start.
local function arrived(self,batch,entry)
  return not (self.placePending and self.placePending[entry.slot]) and isOn(batch,entry)
end
function B:StopPlaceEquip(combat)
  local batch=self.placeBatch; if not batch then return end
  self.placeBatch=nil; self:CancelTimer("place-batch")
  -- The last piece may already be on, only not confirmed yet.
  local entry=batch.list[batch.index]
  local on=entry and isOn(batch,entry)
  local rest=names(self,batch.list,batch.index+(on and 1 or 0))
  if rest~="" then
    B.Print(L(combat and "Stopped because combat started. Still to equip: %s" or "Stopped. Still to equip: %s",rest))
  end
  tellLeftOut(self,batch)
  if not A.Combat() then self:UpdatePlaceWindow() end
end
-- Used when something else takes over your gear, so it says nothing.
function B:CancelPlaceEquip()
  if not self.placeBatch then return end
  self.placeBatch=nil; self:CancelTimer("place-batch")
end
function B:StartPlaceEquip()
  if self.placeWindowSample then B.Print(L(SAMPLE_NOTE)); return end
  if A.Combat() or self.placeBatch or self.placeRestoring then return end
  local plan=self:PlaceEquipPlan()
  if not plan[1] then self:UpdatePlaceWindow(); return end
  -- What the click allows is noted here: this rule, this slot and exactly this copy. Later changes don't widen it.
  local list={}
  for i,action in ipairs(plan) do
    local found=action.found or {}
    list[i]={kind="wear",rule=action.rule,slot=action.slot,item=action.item,guid=found.guid,key=B.PlaceTools.fullKey(found.link)}
  end
  self.placeBatch={list=list,index=1,left={},untilAt=GetTime()+5}
  self:StepPlaceEquip()
  if self.placeBatch then self:UpdatePlaceWindow() end
end
-- The planned copy as the rules stand now. Without one, the second value says why the piece is left out, or is nil
-- while the bags can't be read.
local function approved(self,entry,current)
  if current and current.rule.how=="remind" then return nil,L("Put it on yourself") end
  local found=entry.guid and B.PlaceTools.findInBags(entry.item,entry.guid)
  if not found then
    local _,complete=B.PlaceTools.carried()
    return nil,complete and L("Can't confirm it is the same item") or nil
  end
  if not current then
    local hands=self.placeStatus and self.placeStatus[entry.rule.id]=="hands"
    return nil,L(hands and "Blocked by your other hand" or "Not needed right now")
  end
  if not found.bound then return nil,L("It may bind to you, so click its own row") end
  if not entry.key or B.PlaceTools.fullKey(found.link)~=entry.key then return nil,L("Can't confirm it is the same item") end
  return found
end
-- One swap at a time. The next starts only after the last one is seen on your character.
function B:StepPlaceEquip()
  local batch=self.placeBatch; if not batch then return end
  if A.Combat() then return self:StopPlaceEquip(true) end
  if self.placeRestoring then return self:CancelPlaceEquip() end
  if paused(self) or self.editModeActive or not self:PlacesActive() then return self:StopPlaceEquip() end
  if A.Call(UnitIsDeadOrGhost,"player")==true or B.PlaceTools.surelyFlying() then return self:StopPlaceEquip() end
  local entry=batch.list[batch.index]
  if not entry then
    self.placeBatch=nil; self:CancelTimer("place-batch"); tellLeftOut(self,batch)
    self:QueuePlaces(.1); self:UpdatePlaceWindow()
    return
  end
  local function advance()
    batch.index=batch.index+1; batch.sent=nil; batch.untilAt=GetTime()+5
    return self:StepPlaceEquip()
  end
  if arrived(self,batch,entry) then return advance() end
  if GetTime()>=batch.untilAt then return self:StopPlaceEquip() end
  if not batch.sent then
    local memory=self:PlaceGearMemory()[entry.slot]
    local settling=self.placePending and self.placePending[entry.slot] or memory and memory.request
    -- Around a loading screen neither the rules nor what blocks a swap can be told, so the piece waits. A fight, death
    -- or a flight that is certain has stopped the batch above, and the time limit still counts.
    local now=GetTime()
    local loading=self.loadingUntil and now<self.loadingUntil or self.pauseUntil and now<self.pauseUntil or not self:PlaceContext()
    local blocked=not loading and self:PlaceSwapBlocked(entry.slot)
    if blocked and blocked~="locked" then return self:StopPlaceEquip() end
    if not settling and not blocked and not loading then
      local current=self:CurrentPlaceAction(entry,true)
      local found,why=approved(self,entry,current)
      if found then
        current.auto=false; current.found=found; current.window=true
        local ok,refused=self:PerformPlaceSwap(current)
        if ok then batch.sent=true
        elseif refused=="ambiguous" then
          -- Refused before anything was asked for, so the other slots can still go on.
          batch.left[#batch.left+1]={item=entry.item,
            line=L("BuffTap can't tell your copies of %s apart. Put the one you want on yourself.",found.link)}
          return advance()
        elseif refused~="locked" then return self:StopPlaceEquip() end
      elseif why then
        batch.left[#batch.left+1]={item=entry.item,why=why}
        return advance()
      end
    end
  end
  self:QueuePlaces(.2)
  self:StartTimer("place-batch",.3,function() B:StepPlaceEquip() end)
end

-- ---------- The window ----------
local function label(parent,x,y,size)
  local f=parent:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
  B:SetGameplayFont(f,size or 11,"")
  f:SetShadowColor(0,0,0,.95); f:SetShadowOffset(1,-1)
  f:SetPoint("TOPLEFT",x,y); f:SetJustifyH("LEFT"); f:SetWordWrap(false)
  return f
end
local function wash(parent,layer,r,g,b,a)
  local t=parent:CreateTexture(nil,layer or "BACKGROUND")
  t:SetColorTexture(r,g,b,a)
  return t
end
local function textButton(parent,width,height)
  local b=CreateFrame("Button",nil,parent); b:SetSize(width,height)
  b.bg=wash(b,"BACKGROUND",.10,.12,.15,.85); b.bg:SetAllPoints()
  b.hover=wash(b,"HIGHLIGHT",.75,.60,.25,.22); b.hover:SetAllPoints()
  b.text=label(b,4,-4,10); b.text:SetWidth(width-8); b.text:SetJustifyH("CENTER")
  return b
end
-- Longer translations get slightly smaller letters instead of being cut off.
local function setButtonText(button,text)
  if button.shownText==text then return end
  button.shownText=text
  local size=math.min(SIZE-1,12)
  setFont(button.text,size); button.text:SetText(text)
  local wide=button.text:GetStringWidth()
  if A.Number(wide) and wide>button:GetWidth()-8 then setFont(button.text,math.max(7,size-2)) end
end
local function alphaPulse(region,from,to,duration)
  if type(region.CreateAnimationGroup)~="function" then return nil end
  local group=region:CreateAnimationGroup(); if not group then return nil end
  local fade=group:CreateAnimation("Alpha")
  fade:SetFromAlpha(from); fade:SetToAlpha(to); fade:SetDuration(duration); fade:SetSmoothing("OUT")
  group.fade=fade
  return group
end
local pulses=setmetatable({},{__mode="k"})
-- A brief gold wash when something becomes ready or finishes. The texture is hidden the rest of the time.
local function flash(self,texture)
  if reduced(self) then return end
  local pulse=pulses[texture]
  if not pulse then
    pulse=alphaPulse(texture,.45,0,.9)
    if not pulse then return end
    pulses[texture]=pulse
    pulse:SetScript("OnFinished",function() texture:Hide() end)
    pulse:SetScript("OnStop",function() texture:Hide() end)
  end
  pulse:Stop(); texture:Show(); pulse:Play()
end
-- After scrolling the new rows fade in. Nothing slides, so what you see is always what a click on that spot takes.
local function settle(self,face)
  if reduced(self) or self.db.nearbyAnimate==false then return end
  face.settle=face.settle or alphaPulse(face,.35,1,.16)
  if face.settle then face.settle:Stop(); face.settle:Play() end
end
local function hovered(f)
  return f and type(f.IsMouseOver)=="function" and A.Call(f.IsMouseOver,f)==true
end
local function refreshSoon(self)
  self:StartTimer("place-window",.2,function() if not A.Combat() then B:UpdatePlaceWindow() end end)
end

local function rowTooltip(self,row)
  local action=row.action
  if A.Combat() or not GameTooltip or not action then return end
  GameTooltip:SetOwner(row,"ANCHOR_RIGHT")
  GameTooltip:SetText(self:PlaceActionTitle(action),1,.82,.1)
  local ok
  if action.kind=="spell" then
    ok=type(GameTooltip.SetSpellByID)=="function" and pcall(GameTooltip.SetSpellByID,GameTooltip,action.spell)
  elseif action.item then
    ok=type(GameTooltip.SetItemByID)=="function" and pcall(GameTooltip.SetItemByID,GameTooltip,action.item)
  end
  if not ok then GameTooltip:SetText(self:PlaceActionTitle(action),1,.82,.1) end
  GameTooltip:AddLine(row.reason or "",.62,.80,1,true)
  if action.note=="unbound" then GameTooltip:AddLine(L("Wearing it may bind it to you, so BuffTap waits for your click."),1,.8,.4,true)
  elseif action.note=="failed" then GameTooltip:AddLine(L("The automatic change did not work. Click to try again."),1,.8,.4,true) end
  local remind=action.kind~="back" and (action.rule.how=="remind" or row.unsafe or row.refused)
  local text
  if remind then text="Do it yourself. Right-click: hide until you leave."
  elseif action.kind=="spell" then text="Left-click: cast it. Right-click: hide until you leave."
  elseif action.kind=="use" then text="Left-click: use it. Right-click: hide until you leave."
  elseif action.kind=="back" then text="Left-click: put it back on. Right-click: hide."
  else text="Left-click: put it on. Right-click: hide until you leave." end
  if action.hands then text="Right-click: hide until you fish again." end
  if action.sample then text=SAMPLE_NOTE end
  GameTooltip:AddLine(L(text),.8,.8,.8,true)
  if row.queued then
    GameTooltip:AddLine(L(row.nextUp and "Your BuffTap key does this next." or "Your BuffTap key can do this too."),1,.82,0,true)
    local key=B.PlaceKeyName(self)
    if key then GameTooltip:AddLine(L("Your BuffTap key: %s",key),.8,.8,.8,true) end
  end
  GameTooltip:Show()
end

local function buildRow(self,f,index)
  local row=CreateFrame("Button","BuffTapSituationalRow"..index,f,
    "SecureActionButtonTemplate,SecureHandlerStateTemplate")
  row.secureUse=true
  row:SetSize(WIDTH,ROW-1); row:SetPoint("TOPLEFT",0,-(HEADER+2)-(index-1)*ROW)
  row:RegisterForClicks("LeftButtonUp","RightButtonUp")
  row:SetAttribute("useOnKeyDown",false)
  for _,key in ipairs({"checkselfcast","checkfocuscast","checkmouseovercast"}) do row:SetAttribute(key,false) end
  row:SetAttribute("_onstate-safety",self.PlaceButtonSafety)
  local ok,answer=false,nil
  if type(RegisterStateDriver)=="function" then
    ok,answer=pcall(RegisterStateDriver,row,"safety",self.PlaceButtonCondition)
  end
  row.unsafe=not ok or answer==false
  row.wash=wash(row,"BACKGROUND",.055,.075,.095,.55); row.wash:SetAllPoints()
  row.hover=wash(row,"HIGHLIGHT",.75,.60,.25,.17); row.hover:SetAllPoints()
  local face=CreateFrame("Frame",nil,row); row.face=face; face:SetAllPoints(row)
  row.accent=wash(face,"BORDER",1,.82,0,1); row.accent:SetPoint("TOPLEFT"); row.accent:SetPoint("BOTTOMLEFT")
  row.accent:SetWidth(2)
  local rim=wash(face,"BORDER",.84,.73,.53,.62)
  rim:SetSize(22,22); rim:SetPoint("LEFT",4,0)
  row.icon=face:CreateTexture(nil,"ARTWORK"); row.icon:SetSize(20,20); row.icon:SetPoint("LEFT",5,0)
  row.icon:SetTexCoord(.08,.92,.08,.92)
  row.name=label(face,31,-4); row.name:SetWidth(WIDTH-70)
  row.why=label(face,31,-16,9); row.why:SetWidth(WIDTH-70); row.why:SetTextColor(.76,.77,.84)
  row.keycap=CreateFrame("Frame",nil,face); row.keycap:SetSize(36,14); row.keycap:SetPoint("RIGHT",-3,0)
  row.keycap.bg=wash(row.keycap,"BACKGROUND",.16,.17,.19,.95); row.keycap.bg:SetAllPoints()
  row.keycap.text=label(row.keycap,4,-2,9)
  row.keycap.arrow=row.keycap:CreateTexture(nil,"ARTWORK"); row.keycap.arrow:SetSize(9,9)
  row.keycap.arrow:SetPoint("RIGHT",-3,0); row.keycap.arrow:SetTexture("Interface\\AddOns\\BuffTap\\Media\\UIChevron")
  row.flash=wash(row,"OVERLAY",1,.82,0,1); row.flash:SetAllPoints(); row.flash:Hide()
  -- Scrolling can put another rule on this same row before the mouse comes up.
  local presses={}
  row:HookScript("OnMouseDown",function(button,mouse)
    if mouse=="LeftButton" or mouse=="RightButton" then presses[mouse]=button.action or false end
  end)
  row:SetScript("PreClick",function(button,mouse)
    button.used=nil; B.placeClick=nil
    local pressed=presses[mouse]; presses[mouse]=nil
    button.cancelRelease=nil
    if A.Combat() then return end
    if pressed~=nil and not B:SamePlaceOffer(pressed,button.action) then
      button.cancelRelease=true
      if mouse=="LeftButton" then
        B:ArmPlaceButton(button,nil); B:HoldPlaceEffects(); B:QueuePlaces(.05)
      end
      return
    end
    if mouse~="LeftButton" or button.action and button.action.sample then return end
    local current=button.action and button:GetAttribute("state-safety")~="blocked"
      and B:CurrentPlaceAction(button.action)
    if current and B:PlaceButtonArmed(button,current) then
      button.used=current; B:OpenPlaceClick(current)
    elseif button.action and (button.action.kind=="use" or button.action.kind=="spell") then
      B:ArmPlaceButton(button,nil); B:HoldPlaceEffects(); B:QueuePlaces(.05)
    end
  end)
  row:SetScript("PostClick",function(button,mouse)
    B:ClosePlaceClick()
    if button.cancelRelease then button.cancelRelease=nil; return end
    local used=button.used; button.used=nil
    local action=button.action
    if A.Combat() or not action then return end
    if GameTooltip then GameTooltip:Hide() end
    if action.sample then B.Print(L(SAMPLE_NOTE)); return end
    if mouse=="RightButton" then B:HidePlaceAction(action)
    elseif used then B:PlaceUsed(used)
    elseif (action.kind=="wear" or action.kind=="back") and not B.placeBatch then B:PlaceClick(action,true) end
  end)
  row:SetScript("OnEnter",function() rowTooltip(B,row) end)
  row:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end; refreshSoon(B) end)
  row:EnableMouseWheel(true)
  row:SetScript("OnMouseWheel",function(_,delta) B:ScrollPlaceWindow(delta) end)
  -- Leaving stealth, a vehicle or a pet battle switches the row back on, so it is filled in again.
  row:HookScript("OnAttributeChanged",function(_,key,value)
    if key=="state-safety" and value=="ready" and index==1 and B.db and not A.Combat() then
      B:QueuePlaces(.05); refreshSoon(B)
    end
  end)
  row:Hide()
  return row
end

local function equipTooltip(self,button)
  if not GameTooltip then return end
  local plan,left=self:PlaceEquipPlan(),self:PlaceEquipLeftOut()
  GameTooltip:SetOwner(button,"ANCHOR_RIGHT"); GameTooltip:SetText(L("Equip ready gear"),1,.82,.1)
  if plan[1] then GameTooltip:AddLine(L("Will equip:"),.8,.8,.8) end
  for _,action in ipairs(plan) do GameTooltip:AddLine("  "..self:PlaceItemName(action.item),1,1,1) end
  if left[1] then GameTooltip:AddLine(L("Left out:"),.8,.8,.8) end
  for _,entry in ipairs(left) do
    GameTooltip:AddLine("  "..self:PlaceItemName(entry.item).." - "..entry.why,1,.6,.4)
  end
  if not plan[1] and not left[1] then GameTooltip:AddLine(L("Nothing to do here right now."),.8,.8,.8,true) end
  GameTooltip:Show()
end

function B:SavePlaceWindowPosition(f)
  local x,y=f:GetLeft(),f:GetTop()
  local px,py=UIParent:GetCenter()
  if A.Number(x) and A.Number(y) and A.Number(px) and A.Number(py) then
    -- Stored in screen units, so changing the scale keeps the top left corner where it is.
    local _,_,scale=self:NearbyLayout()
    self.db.placeWindowX=x*scale-px; self.db.placeWindowY=y*scale-py
  end
end
-- The placeholder shown while moving BuffTap's frames, with the same corner and size as the window.
function B:PlaceWindowMover(f)
  local width,rows,scale=self:NearbyLayout()
  f:SetScale(scale); f:SetSize(width,HEADER+2+rows*ROW)
  f:ClearAllPoints(); f:SetPoint("TOPLEFT",UIParent,"CENTER",self.db.placeWindowX/scale,self.db.placeWindowY/scale); f:Show()
end

function B:CreatePlaceWindow()
  if self.placeWindow or self.placeWindowFailed or A.Combat() then return self.placeWindow end
  if type(RegisterStateDriver)~="function" then return end
  local f=CreateFrame("Frame","BuffTapSituationalWindow",UIParent,"SecureHandlerStateTemplate")
  local hidden,answer=pcall(RegisterStateDriver,f,"visibility","[combat] hide")
  if not hidden or answer==false then self.placeWindowFailed=true; f:Hide(); return end
  self.placeWindow=f
  f:SetSize(WIDTH,HEADER+ROW); f:SetFrameStrata("LOW"); f:SetClampedToScreen(true); f:SetFrameLevel(120)
  f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart",function()
    if not A.Combat() and not self.db.placeWindowLocked then f.dragging=true; f:StartMoving() end
  end)
  f:SetScript("OnDragStop",function()
    if A.Combat() then f.dragInterrupted=f.dragInterrupted or f.dragging; f.dragging=nil; return end
    f.dragging=nil
    f:StopMovingOrSizing()
    if type(f.SetUserPlaced)=="function" then f:SetUserPlaced(false) end
    self:SavePlaceWindowPosition(f)
  end)
  f:EnableMouseWheel(true)
  f:SetScript("OnMouseWheel",function(_,delta) self:ScrollPlaceWindow(delta) end)
  f:SetScript("OnLeave",function() refreshSoon(self) end)

  -- One continuous panel behind the separate action rows and footer. Keep
  -- the draggable header independent so hiding it leaves no empty band.
  f.panel=wash(f,"BACKGROUND",.038,.05,.078,.5)
  f.panel:SetPoint("TOPLEFT",0,-HEADER); f.panel:SetPoint("BOTTOMRIGHT")
  f.header=wash(f,"BACKGROUND",.055,.07,.09,.85); f.header:SetPoint("TOPLEFT"); f.header:SetSize(WIDTH,HEADER)
  f.line=wash(f,"BORDER",.72,.58,.25,.80); f.line:SetPoint("TOPLEFT",0,-HEADER); f.line:SetSize(WIDTH,1)
  f.title=label(f,5,-5); f.title:SetWidth(WIDTH-100); f.title:SetTextColor(1,.84,.32)
  f.close=textButton(f,16,16); f.close:SetPoint("TOPLEFT",WIDTH-18,-2); f.close.text:SetText("x")
  f.close.bg:Hide(); f.close.text:SetTextColor(.78,.78,.75)
  f.close:SetScript("OnClick",function() self:SetPlaceWindowShown(false) end)
  f.lock=CreateFrame("Button",nil,f); f.lock:SetSize(14,16); f.lock:SetPoint("TOPLEFT",WIDTH-34,-2)
  f.lock.icon=f.lock:CreateTexture(nil,"ARTWORK"); f.lock.icon:SetSize(14,14); f.lock.icon:SetPoint("CENTER")
  f.lock:SetScript("OnClick",function()
    if A.Combat() then return end
    self.db.placeWindowLocked=not self.db.placeWindowLocked; self:UpdatePlaceWindow()
  end)
  f.rules=textButton(f,56,15); f.rules:SetPoint("TOPLEFT",WIDTH-92,-3); f.rules.text:SetPoint("TOPLEFT",2,-3)
  f.rules.text:SetWidth(52); f.rules.bg:Hide()
  f.rules:SetScript("OnClick",function() if not A.Combat() then self:ShowPlaceOptions() end end)

  f.rows={}
  f.empty=label(f,6,-(HEADER+8)); f.empty:SetWidth(WIDTH-12); f.empty:SetWordWrap(true); f.empty:SetTextColor(.70,.72,.74)
  f.track=wash(f,"ARTWORK",.5,.51,.49,.20); f.track:SetWidth(3)
  f.thumb=wash(f,"OVERLAY",.75,.60,.25,.85); f.thumb:SetWidth(3)

  f.equip=textButton(f,WIDTH/2-1,19)
  f.equip:SetScript("OnClick",function() self:StartPlaceEquip() end)
  f.equip:SetScript("OnEnter",function() equipTooltip(self,f.equip) end)
  f.equip:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end; refreshSoon(self) end)
  f.restore=textButton(f,WIDTH/2-1,19)
  f.restore:SetScript("OnClick",function()
    if A.Combat() then return end
    if self.placeWindowSample then B.Print(L(SAMPLE_NOTE)); return end
    self:RestoreUsualGear()
  end)
  f.more=textButton(f,WIDTH,16)
  f.more.flash=wash(f.more,"OVERLAY",1,.82,0,1); f.more.flash:SetAllPoints(); f.more.flash:Hide()
  f.more:SetScript("OnClick",function()
    if A.Combat() then return end
    self.db.placeWindowMore=not self.db.placeWindowMore; self:UpdatePlaceWindow()
  end)
  f.lines={}
  for i=1,MORE_ROWS do
    local line=CreateFrame("Frame",nil,f); line:SetSize(WIDTH,16)
    line.bg=wash(line,"BACKGROUND",.055,.075,.095,.40); line.bg:SetAllPoints()
    line.icon=line:CreateTexture(nil,"ARTWORK"); line.icon:SetSize(12,12); line.icon:SetPoint("LEFT",6,0)
    line.icon:SetTexCoord(.08,.92,.08,.92)
    line.text=label(line,22,-3,9); line.text:SetWidth(WIDTH-26); line.text:SetTextColor(.68,.70,.72)
    f.lines[i]=line
  end
  f.notices={}
  for i=1,NOTICES do
    local line=CreateFrame("Frame",nil,f); line:SetSize(WIDTH,20); line:Hide()
    line.bg=wash(line,"BACKGROUND",.055,.075,.095,.40); line.bg:SetAllPoints()
    line.icon=line:CreateTexture(nil,"ARTWORK"); line.icon:SetSize(14,14); line.icon:SetPoint("LEFT",6,0)
    line.icon:SetTexCoord(.08,.92,.08,.92)
    line.text=label(line,26,-5,10); line.text:SetWidth(WIDTH-30); line.text:SetTextColor(.55,.90,.55)
    line.flash=wash(line,"OVERLAY",1,.82,0,1); line.flash:SetAllPoints(); line.flash:Hide()
    f.notices[i]=line
  end
  -- The last line lists whatever did not fit.
  local last=f.lines[MORE_ROWS]
  last:SetScript("OnEnter",function()
    if not last.rest or not GameTooltip then return end
    GameTooltip:SetOwner(last,"ANCHOR_RIGHT"); GameTooltip:SetText(last.text:GetText() or "",1,.82,.1)
    for _,item in ipairs(last.rest) do GameTooltip:AddLine(item.name.." - "..item.status,.8,.8,.8) end
    GameTooltip:Show()
  end)
  last:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end; refreshSoon(self) end)
  for _,button in ipairs({f.close,f.lock,f.rules,f.restore,f.more}) do
    button:SetScript("OnLeave",function() refreshSoon(self) end)
  end
  -- The preview also explains why nothing can be put on, so it works while the button is greyed out.
  for _,button in ipairs({f.equip,f.restore}) do
    if type(button.SetMotionScriptsWhileDisabled)=="function" then button:SetMotionScriptsWhileDisabled(true) end
  end
  f:RegisterEvent("PLAYER_REGEN_DISABLED")
  f:RegisterEvent("PLAYER_REGEN_ENABLED")
  f:SetScript("OnEvent",function(_,event)
    if event=="PLAYER_REGEN_DISABLED" then
      -- Hiding a window mid-drag can swallow the release, so the drag is finished after the fight.
      if f.dragging then f.dragging=nil; f.dragInterrupted=true end
      self:StopPlaceEquip(true); return
    end
    if f.dragInterrupted and not A.Combat() then
      f.dragInterrupted=nil; f:StopMovingOrSizing()
      if type(f.SetUserPlaced)=="function" then f:SetUserPlaced(false) end
    end
    refreshSoon(self) -- without rules nothing else would bring the window back after a fight
  end)
  f:Hide()
  return f
end

-- Everything that depends on the Nearby window's Scale, Visible rows, Width and text settings.
local function layoutWindow(self,f)
  local width,rows,scale=self:NearbyLayout()
  local font,size,flags=self:NearbyFont()
  local key=table.concat({width,rows,scale,tostring(font),size,flags},":")
  if f.layoutKey==key then return end
  f.layoutKey=key; f.paintKey=nil; self.placeWindowShown=nil
  WIDTH,VISIBLE,SCALE,FONT,SIZE,FLAGS=width,rows,scale,font,size,flags
  local small=math.max(8,size-2)
  ROW=math.max(31,size+small+11)
  f:SetScale(scale); f:SetWidth(WIDTH)
  for i=#f.rows+1,VISIBLE do f.rows[i]=buildRow(self,f,i) end
  for i,row in ipairs(f.rows) do
    row:SetSize(WIDTH,ROW-1); row:ClearAllPoints(); row:SetPoint("TOPLEFT",0,-(HEADER+2)-(i-1)*ROW)
    row.name:SetWidth(WIDTH-70); setFont(row.name,size)
    row.why:SetWidth(WIDTH-70); setFont(row.why,small)
    row.why:ClearAllPoints(); row.why:SetPoint("TOPLEFT",31,-(size+5))
  end
  f.header:SetWidth(WIDTH); f.line:SetWidth(WIDTH)
  f.title:SetWidth(WIDTH-100); setFont(f.title,math.min(size,13))
  f.close:ClearAllPoints(); f.close:SetPoint("TOPLEFT",WIDTH-18,-2)
  f.lock:ClearAllPoints(); f.lock:SetPoint("TOPLEFT",WIDTH-34,-2)
  f.rules:ClearAllPoints(); f.rules:SetPoint("TOPLEFT",WIDTH-92,-3)
  f.empty:SetWidth(WIDTH-12); setFont(f.empty,size)
  for _,button in ipairs({f.equip,f.restore,f.more}) do
    button:SetWidth(button==f.more and WIDTH or WIDTH/2-1); button.text:SetWidth(button:GetWidth()-8)
  end
  for _,button in ipairs({f.rules,f.equip,f.restore,f.more}) do button.shownText=nil end
  for _,line in ipairs(f.lines) do line:SetWidth(WIDTH); line.text:SetWidth(WIDTH-26); setFont(line.text,math.min(small,12)) end
  for _,line in ipairs(f.notices) do line:SetWidth(WIDTH); line.text:SetWidth(WIDTH-30); setFont(line.text,math.min(small+1,13)) end
end
-- The hidden title bar works like Nearby's: it fades away until the mouse is over the window.
local function fadeHeader(self,f)
  local hide=self.db.nearbyHideHeader==true
  local shown=not hide or hovered(f)
  local line=shown or self.db.nearbyKeepLine~=false
  if f.headerShown~=shown or f.lineShown~=line then
    f.headerShown=shown; f.lineShown=line
    for _,part in ipairs({f.header,f.title,f.rules,f.lock,f.close}) do part:SetAlpha(shown and 1 or 0) end
    f.line:SetAlpha(line and 1 or 0)
  end
  if hide and not f.headerWatch then
    f.headerWatch=CreateFrame("Frame",nil,f); f.headerWatch.elapsed=0
    f.headerWatch:SetScript("OnUpdate",function(watch,elapsed)
      watch.elapsed=watch.elapsed+(elapsed or 0); if watch.elapsed<.1 then return end
      watch.elapsed=0; fadeHeader(B,f)
    end)
  end
  if f.headerWatch then f.headerWatch:SetShown(hide) end
end
-- Same colors and the same Background setting as the Nearby window, so the two look like a pair.
function B:PaintPlaceWindow()
  local f=self.placeWindow; if not f then return end
  local opacity=A.Number(self.db.nearbyOpacity) and self.db.nearbyOpacity or .5
  local r,g,b=.72,.58,.25
  if self.InterfaceAccent then r,g,b=self:InterfaceAccent() end
  local key=table.concat({opacity,r,g,b},":")
  if f.paintKey==key then return end
  f.paintKey=key
  f.panel:SetColorTexture(.038,.05,.078,opacity)
  f.header:SetColorTexture(.038,.05,.078,opacity)
  f.line:SetColorTexture(r,g,b,.58)
  for _,row in ipairs(f.rows) do row.wash:SetColorTexture(.095,.093,.112,opacity*.68) end
  for _,line in ipairs(f.notices) do line.bg:SetColorTexture(.055,.075,.095,opacity*.68) end
  for _,line in ipairs(f.lines) do line.bg:SetColorTexture(.055,.075,.095,opacity*.68) end
  for _,button in ipairs({f.equip,f.restore,f.more}) do button.bg:SetColorTexture(.055,.07,.09,opacity) end
end

function B:PlaceWindowWanted()
  if not self:ModuleOn("situational") then return false end
  local db=self.db
  if db and self.placeWindowSample then return not self.editModeActive end
  return db and db.enabled and db.placeEnabled==true and db.placeWindow==true and not self.editModeActive or false
end
-- While the mouse is over the window nothing already listed changes place. Finished entries stay as a greyed line
-- and new ones join at the end.
local function arrange(self,ready,freeze)
  local previous=self.placeWindowList
  if not freeze or not previous then return ready end
  local byKey,out={},{}
  for _,entry in ipairs(ready) do byKey[entry.key]=entry end
  for _,old in ipairs(previous) do
    local entry=byKey[old.key]
    out[#out+1]=entry or {key=old.key,gone=true,name=old.name,icon=old.icon,
      rule=old.rule or old.action and old.action.kind~="back" and old.action.rule and old.action.rule.id or nil}
    byKey[old.key]=nil
  end
  for _,entry in ipairs(ready) do if byKey[entry.key] then out[#out+1]=entry end end
  return out
end
local function mainAction(self)
  if self.placeWindowSample then return "wear:s1:6" end
  local action=self.action
  return action and action.source=="place" and action.place and keyOf(action.place) or nil
end
local function shortKey(self)
  local key=self.db.keys and self.db.keys[1] or self.placeWindowSample and "MOUSEWHEELUP"
  if not key then return nil end
  key=key:gsub("SHIFT%-","s-"):gsub("CTRL%-","c-"):gsub("ALT%-","a-")
  -- The wheel is spelled out and gets an arrow, see setKeycap.
  if key:find("MOUSEWHEEL",1,true) then return key end
  key=key:gsub("BUTTON","M"):gsub("NUMPAD","N")
  -- Whole letters only, because key names on some keyboards are not plain ASCII.
  local out,count="",0
  for letter in key:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
    count=count+1; if count>6 then break end
    out=out..letter
  end
  return out
end

-- The keycap is only as wide as its text needs, and the name keeps the rest of the row.
local function setKeycap(row,cap)
  local width=0
  if cap then
    local before,way=cap:match("^(.-)MOUSEWHEEL(%u+)$")
    local text=way and before..L("Wheel") or cap
    local pill=row.keycap
    pill.text:SetWidth(0); pill.text:SetText(text)
    local wide=pill.text:GetStringWidth()
    wide=math.min(A.Number(wide) and math.ceil(wide) or 30,56)
    pill.text:SetWidth(wide+1)
    pill.arrow:SetShown(way~=nil)
    if way then pill.arrow:SetTexCoord(0,1,way=="UP" and 1 or 0,way=="UP" and 0 or 1) end
    width=math.max(22,wide+8+(way and 10 or 0))
    pill:SetWidth(width)
  end
  row.keycap:SetShown(cap~=nil)
  row.name:SetWidth(WIDTH-36-width); row.why:SetWidth(WIDTH-36-width)
end
local function keyName(self)
  local key=self.db.keys and self.db.keys[1] or self.placeWindowSample and "MOUSEWHEELUP"
  if not key then return nil end
  local ok,name=false,nil
  if type(GetBindingText)=="function" then ok,name=pcall(GetBindingText,key) end
  return ok and A.Text(name) and name~="" and name or key
end
B.PlaceKeyName=keyName

local function fillRow(self,row,entry,ctx,nextKey,cap)
  if entry.gone then
    row.action=nil; row.queued=nil; row.nextUp=nil; row.reason=nil
    self:ArmPlaceButton(row,nil)
    row.icon:SetTexture(entry.icon); row.icon:SetDesaturated(true)
    -- It may be worn, used, hidden or simply no longer needed, so the rule's own status says which.
    local rule=entry.rule and self:PlaceRule(entry.rule)
    local status=rule and self.placeStatus and self.placeStatus[rule.id]
    local text=not rule and L("Done") or status=="due" and "" or status and self:PlaceStatusText(rule,status) or L("Not needed right now")
    row.name:SetText(entry.name); row.name:SetTextColor(.55,.56,.58); row.why:SetText(text)
    row.accent:Hide(); setKeycap(row,nil)
    row:Show(); return
  end
  local action=entry.action
  local name=self:PlaceActionTitle(action)
  local icon=action.kind=="spell" and action.icon or self:IconFor(action.item,nil,action.found and action.found.icon)
  entry.name,entry.icon=name,icon
  local same=row.action and keyOf(row.action)==entry.key and row.action.item==action.item
  row.action=action; row.queued=entry.queued or nil; row.nextUp=entry.key==nextKey or nil
  row.reason=action.sample and action.reason or self:PlaceWindowReason(action,ctx)
  -- An armed row is left alone while nothing about it changed.
  if action.sample then self:ArmPlaceButton(row,nil)
  elseif not same or not self:PlaceButtonArmed(row,action) then self:ArmPlaceButton(row,action) end
  row.icon:SetTexture(icon); row.icon:SetDesaturated(false)
  row.name:SetText(name); row.name:SetTextColor(1,1,1); row.why:SetText(row.reason)
  row.accent:SetShown(row.nextUp==true)
  setKeycap(row,entry.queued==true and cap or nil)
  row:Show()
end

-- Dim the label alone so disabled buttons do not punch holes in the panel.
local function gearButton(button,enabled,opacity)
  button:SetEnabled(enabled)
  if enabled then
    button.bg:SetColorTexture(.23,.18,.105,opacity)
    button.text:SetTextColor(1,.86,.53)
  else
    button.bg:SetColorTexture(.055,.07,.09,opacity)
    button.text:SetTextColor(.62,.61,.68)
  end
end
function B:UpdatePlaceWindow(combat)
  if not self:ModuleOn("situational") then return false end
  if A.Combat() or combat then return end
  local f=self.placeWindow
  if not self:PlaceWindowWanted() then
    if f then f:Hide() end
    self.placeWindowList=nil; self.placeWindowSeen=nil; self.placeWindowShown=nil
    return
  end
  f=f or self:CreatePlaceWindow()
  if not f or f.dragging then return end
  layoutWindow(self,f); fadeHeader(self,f); self:SetGameplayLayer(f,"nearby")
  local db=self.db
  local ready=self:PlaceWindowReady()
  local now=GetTime()
  followQueued(self,ready,now)
  local notices=currentNotices(self,now)
  local over=hovered(f)
  local list=arrange(self,ready,over)
  -- With nothing to do the window stays away, unless you chose to keep it on screen. Entries that finish under the
  -- mouse are still listed, so it never vanishes from under a click.
  -- Something applied for you shows briefly on its own.
  local idle=db.placeWindowAuto~=false and not list[1] and not self.placeWindowSample and not self.placeBatch
  -- Gear you put on from this window can be put back from it too, so then a small window with just that button stays.
  local restorable,kept=self:PlaceGearRestorable()
  local keep=idle and not paused(self) and kept
  if idle and not notices[1] and not keep then
    f:Hide()
    self.placeWindowList=nil; self.placeWindowSeen=nil; self.placeWindowShown=nil
    return
  end
  local ctx=self:PlaceContext()
  local nextKey,cap=mainAction(self),shortKey(self)
  self.placeWindowOffset=math.max(0,math.min(self.placeWindowOffset or 0,#list-VISIBLE))
  local offset=self.placeWindowOffset
  -- With the mouse over the window its layout holds still, so no new row or button can slide under a click.
  -- Anything new is shown as soon as the mouse leaves.
  local frozen=over and f:IsShown() and self.placeWindowShown~=nil
  local compact=idle or frozen and f.compact==true
  f.compact=compact
  local shown=frozen and math.min(self.placeWindowShown,#list) or math.min(VISIBLE,#list)
  self.placeWindowShown=shown
  self.placeWindowNext,self.placeWindowCap=nextKey,cap
  f:ClearAllPoints(); f:SetPoint("TOPLEFT",UIParent,"CENTER",db.placeWindowX/SCALE,db.placeWindowY/SCALE)
  f.title:SetText(L(self.placeWindowSample and "Sample list" or "Situational"))
  setButtonText(f.rules,L("Rules"))
  f.lock.icon:SetTexture("Interface\\AddOns\\BuffTap\\Media\\"..(db.placeWindowLocked and "UILock" or "UIUnlock"))
  if db.placeWindowLocked then f.lock.icon:SetVertexColor(1,.82,0,1) else f.lock.icon:SetVertexColor(.65,.65,.62,1) end
  self:PaintPlaceWindow()
  for i=1,#f.rows do
    local row,entry=f.rows[i],i<=shown and list[offset+i] or nil
    if entry then fillRow(self,row,entry,ctx,nextKey,cap)
    else row.action=nil; self:ArmPlaceButton(row,nil); row:Hide() end
  end
  -- Scrolling changes which effects these rows speak for, so the usual reminder looks again.
  local effects={}
  for _,row in ipairs(f.rows) do
    if row:IsShown() and row.action and row.action.effect then effects[#effects+1]=tostring(row.action.effect) end
  end
  table.sort(effects)
  local speaks=table.concat(effects,",")
  if speaks~=(self.placeWindowSpeaks or "") then self.placeWindowSpeaks=speaks; self:RequestRefresh("situational",0) end
  -- Flash what is newly ready. The first look after opening is not news.
  local seen,present=self.placeWindowSeen,{}
  for i,entry in ipairs(list) do
    if not entry.gone then
      local row=f.rows[i-offset]
      -- What the held layout has no room for yet stays news until it is shown.
      if not frozen or seen and seen[entry.key] or row and row:IsShown() then present[entry.key]=true end
      if seen and not seen[entry.key] and row and row:IsShown() then flash(self,row.flash) end
    end
  end
  local finished=false
  for key in pairs(seen or {}) do if not present[key] then finished=true end end
  self.placeWindowSeen=present; self.placeWindowList=list

  local y=HEADER+2+shown*ROW
  local hasRules=db.placeRules[1]~=nil
  f.empty:SetShown(shown==0 and not compact)
  if shown==0 and not compact then
    f.empty:SetText(L(hasRules and "Nothing to do here right now." or "No rules yet. Press Rules to add one."))
    local tall=f.empty:GetStringHeight()
    y=HEADER+14+math.max(12,A.Number(tall) and math.ceil(tall) or 12)
  end
  local scrolls=#list>VISIBLE
  f.track:SetShown(scrolls); f.thumb:SetShown(scrolls)
  if scrolls then
    local tall=VISIBLE*ROW-1
    local size=math.max(14,tall*VISIBLE/#list)
    local top=(tall-size)*offset/(#list-VISIBLE)
    f.track:ClearAllPoints(); f.track:SetPoint("TOPLEFT",f,"TOPLEFT",WIDTH+2,-(HEADER+2)); f.track:SetHeight(tall)
    f.thumb:ClearAllPoints(); f.thumb:SetPoint("TOPLEFT",f,"TOPLEFT",WIDTH+2,-(HEADER+2+top)); f.thumb:SetHeight(size)
  end

  local plan,left=self:PlaceEquipPlan(ready)
  local changed=self.placeWindowSample~=nil or restorable
  local footer=plan[1]~=nil or left[1]~=nil or changed
  if idle then footer=keep elseif frozen then footer=f.restore:IsShown()==true end
  if footer then
    f.equip:ClearAllPoints(); f.equip:SetPoint("TOPLEFT",0,-(y+1))
    setButtonText(f.equip,self.placeBatch and L("Equipping...") or L("Equip ready gear (%d)",#plan))
    gearButton(f.equip,plan[1]~=nil and not self.placeBatch,db.nearbyOpacity or .5)
    f.equip:SetShown(not compact)
    f.restore:ClearAllPoints(); f.restore:SetPoint("TOPLEFT",compact and 0 or WIDTH/2+1,-(y+1))
    f.restore:SetWidth(compact and WIDTH or WIDTH/2-1); f.restore.text:SetWidth(f.restore:GetWidth()-8)
    if f.restore.compact~=compact then f.restore.compact=compact; f.restore.shownText=nil end
    setButtonText(f.restore,L("Restore usual gear"))
    gearButton(f.restore,changed,db.nearbyOpacity or .5)
    f.restore:Show(); y=y+21
  else f.equip:Hide(); f.restore:Hide() end

  local waiting=compact and {} or self:PlaceWindowWaiting(ready)
  local open=db.placeWindowMore==true
  if waiting[1] or not compact and frozen and f.more:IsShown() then
    f.more:ClearAllPoints(); f.more:SetPoint("TOPLEFT",0,-(y+1))
    setButtonText(f.more,(open and "- " or "+ ")..L("Active and waiting (%d)",#waiting))
    f.more:Show(); y=y+18
    if finished then flash(self,f.more.flash) end
  else f.more:Hide() end
  for i,line in ipairs(f.lines) do
    local item=open and waiting[i] or nil
    if item then
      line:ClearAllPoints(); line:SetPoint("TOPLEFT",0,-y)
      local more=i==MORE_ROWS and #waiting>MORE_ROWS
      line.icon:SetTexture(item.icon); line.icon:SetShown(not more)
      line.rest=nil
      if i==MORE_ROWS then line:EnableMouse(more) end
      if more then
        line.rest={}
        for n=MORE_ROWS,#waiting do line.rest[#line.rest+1]=waiting[n] end
      end
      if more then line.text:SetText(L("And %d more",#waiting-MORE_ROWS+1))
      else line.text:SetText(item.name.." - "..item.status) end
      line:Show(); y=y+16
    else line:Hide() end
  end
  -- Applied changes go at the very bottom, so they never move anything you could be about to click.
  local expires
  for i,line in ipairs(f.notices) do
    local notice=notices[i]
    if notice then
      line:ClearAllPoints(); line:SetPoint("TOPLEFT",0,-y)
      line.icon:SetTexture(notice.icon); line.icon:SetShown(notice.icon~=nil); line.text:SetText(notice.text)
      line:Show(); y=y+20
      if not notice.flashed then notice.flashed=true; flash(self,line.flash) end
      expires=math.min(expires or notice.untilAt,notice.untilAt)
    else line:Hide() end
  end
  if expires then
    self:StartTimer("place-notice",math.max(.05,expires-now+.05),function() if not A.Combat() then B:UpdatePlaceWindow() end end)
  end
  f:SetHeight(y)
  if over then self:StartTimer("place-window",1,function() if not A.Combat() then B:UpdatePlaceWindow() end end) end
  local appearing=not f:IsShown()
  f:Show()
  if appearing and not reduced(self) then
    f.appear=f.appear or alphaPulse(f,0,1,.18)
    if f.appear then f.appear:Play() end
  end
end

function B:ScrollPlaceWindow(delta)
  if A.Combat() or not A.Number(delta) or delta==0 then return end
  local list=self.placeWindowList or {}
  local last=math.max(0,#list-VISIBLE)
  local before=self.placeWindowOffset or 0
  local offset=math.max(0,math.min(last,before-(delta>0 and 1 or -1)))
  if offset==before then return end
  if GameTooltip then GameTooltip:Hide() end
  self.placeWindowOffset=offset
  self:UpdatePlaceWindow()
  local f=self.placeWindow
  if f then for i=1,VISIBLE do settle(self,f.rows[i].face) end end
end

function B:SetPlaceWindowShown(shown)
  if not self:ModuleOn("situational") then self:FeatureOffMessage(); return end
  if A.Combat() then B.Print(L("The Situational window can be changed after combat.")); return end
  -- Closing a sample list goes back to your own, without touching the setting.
  if self:StopPlaceWindowSample() and not shown then self:UpdatePlaceWindow(); return end
  self.db.placeWindow=shown==true
  if shown and self.db.placeEnabled~=true then self.db.placeEnabled=true; self:SyncPlaces() end
  self.placeWindowOffset=0; self.placeWindowList=nil; self.placeWindowSeen=nil; self.placeWindowShown=nil
  if self:PlacesActive() then self:QueuePlaces(.05) end
  self:UpdatePlaceWindow()
  -- With nothing ready there is nothing to see, so say what happened.
  if shown and not (self.placeWindow and self.placeWindow:IsShown()) then
    B.Print(L("The Situational window is on. It appears when something is ready."))
  elseif not shown then B.Print(L("The Situational window is off. Type /bt here to turn it back on.")) end
  if self.options and self.options.placeWindow then self.options.placeWindow:SetChecked(self.db.placeWindow) end
end

local commit=B.Commit
function B:Commit(action,reason)
  local result=commit(self,action,reason)
  if A.Combat() or not self:PlaceWindowWanted() then return result end
  local f=self.placeWindow
  if not f then
    -- After a reload in combat the window could not be made until now.
    if not self.placeWindowFailed then self:UpdatePlaceWindow() end
  elseif f:IsShown() and (mainAction(self)~=self.placeWindowNext or shortKey(self)~=self.placeWindowCap) then
    self:UpdatePlaceWindow()
  end
  return result
end
local visualSetting=B.VisualSetting
function B:VisualSetting(key,...)
  local result=visualSetting(self,key,...)
  if type(key)=="string" and key:match("^nearby") then self:UpdatePlaceWindow() end
  return result
end
