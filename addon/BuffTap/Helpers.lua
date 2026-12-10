-- This Source Code Form is subject to the terms of the Mozilla Public
-- License, v. 2.0. If a copy of the MPL was not distributed with this
-- file, You can obtain one at https://mozilla.org/MPL/2.0/.
local _, B = ...
local A = B.API

-- Optional conveniences and verified cast-failure tracking.
function B:HelperEnabled(key) return self.db and self.db[key]==true end
function B:HelperKey(action)
  if not action then return nil end
  local def=action.key and self:FindBuff(action.key)
  local family=def and self:RootKey(def) or action.familyKey or action.key or action.id
  return tostring(action.source or "spell")..":"..tostring(family)
    ..":"..tostring(action.targetGUID or action.target or "player")
end
local function retryKey(action)
  if not action or action.manual or action.target=="player" or not A.Text(action.targetGUID)
    or not A.Number(action.id) or (action.source and action.source~="spell") then return end
  return action.targetGUID..":"..tostring(action.id)
end
-- An explicit retry (clicking a Nearby row that just failed) lifts the short retry delay.
function B:ClearCastRetry(action)
  local key=retryKey(action)
  if key and self.castRetry then self.castRetry[key]=nil end
end
function B:CastRetryKey(action) return retryKey(action) end
function B:CastRetryBlocked(action)
  local key=retryKey(action)
  local entry=key and self.castRetry and self.castRetry[key]
  if not entry then return false end
  -- Nearby asks whether a delayed player would otherwise be valid; never a real selection.
  if self.castRetryBypass==key or self.castRetryNeedScan then return false end
  local remaining=entry.untilTime-GetTime()
  if remaining<=0 then self.castRetry[key]=nil; return false end
  self.deferredBlocked=true
  self:ConsiderWake(remaining)
  self:AddDiag("Cast retry -> "..tostring(action.target)..": "..entry.reason.."; retry in "..math.ceil(remaining).." sec")
  return true
end
function B:CheckCastRetry()
  local attempt=self.castRetryAttempt
  if not attempt or A.Combat() or GetTime()-attempt.at>1 then self.castRetryAttempt=nil; return end
  if not attempt.failed or not attempt.reason then return end
  self.castRetryAttempt=nil
  if A.Call(UnitGUID,attempt.action.target)~=attempt.action.targetGUID then return end
  self.castRetry=self.castRetry or {}
  local count,oldest,expiry=0
  for key,entry in pairs(self.castRetry) do
    if entry.untilTime<=GetTime() then self.castRetry[key]=nil
    else
      count=count+1
      if not expiry or entry.untilTime<expiry then oldest,expiry=key,entry.untilTime end
    end
  end
  if count>=200 then self.castRetry[oldest]=nil end
  self.castRetry[attempt.key]={untilTime=GetTime()+10,reason=attempt.reason}
  self:RequestRefresh("recipient cast retry delay",0)
end
function B:CastRetryError(message)
  local attempt=self.castRetryAttempt
  if not attempt then return end
  if not A.Text(message) then self.castRetryAttempt=nil; return end
  for _,key in ipairs({"ERR_OUT_OF_RANGE","ERR_SPELL_OUT_OF_RANGE","SPELL_FAILED_OUT_OF_RANGE","SPELL_FAILED_LINE_OF_SIGHT"}) do
    local text=_G[key]
    if A.Text(text) and message==text then attempt.reason=key; self:CheckCastRetry(); return end
  end
  -- A caster-side or unrelated error must never penalize this recipient.
  self.castRetryAttempt=nil
end

function B:HelperSuppressed(action)
  if self:CastRetryBlocked(action) then return true end
  local dismissed=self.helperDismissed
  if not dismissed or next(dismissed)==nil then return false end
  local key=self:HelperKey(action)
  if not key or dismissed[key]==nil then return false end
  local untilTime=self.helperDismissUntil and self.helperDismissUntil[key]
  if untilTime and GetTime()>=untilTime then dismissed[key]=nil; self.helperDismissUntil[key]=nil; if self.helperDismissAt then self.helperDismissAt[key]=nil end; return false end
  return true
end
function B:HelperSuppressionReason(action)
  local key=self:HelperKey(action)
  local reason=key and self.helperDismissed and self.helperDismissed[key]
  if reason then
    local at=self.helperDismissAt and self.helperDismissAt[key]
    local expires=self.helperDismissUntil and self.helperDismissUntil[key]
    return tostring(reason).." | age="..(at and (math.floor(math.max(0,GetTime()-at)).."s") or "not recorded")
      .." | remaining="..(expires and (math.ceil(math.max(0,expires-GetTime())).."s") or "until zone change / Restore reminders")
  end
  local retry=self.castRetry and self.castRetry[retryKey(action)]
  if retry then return "cast retry: "..tostring(retry.reason).." | remaining="..math.ceil(math.max(0,retry.untilTime-GetTime())).."s" end
  return "suppression reason unavailable"
end
function B:DismissHelpText()
  local minutes=tonumber(self.db and self.db.helperDismissMinutes) or 0
  return minutes>0 and self:Text("Right-click: dismiss for %d min or until a zone change (restore in Conveniences).",minutes) or self:Text("Right-click: dismiss until zone change (restore in Conveniences).")
end

function B:DismissHelper(action,reason)
  if A.Combat() or not action then return end
  self.helperDismissed=self.helperDismissed or {}
  local key=self:HelperKey(action)
  self.helperDismissed[key]=reason or "dismissed"
  self.helperDismissAt=self.helperDismissAt or {}; self.helperDismissAt[key]=GetTime()
  -- A manual dismiss can last a set time instead of until the next zone change.
  local minutes=not reason and tonumber(self.db.helperDismissMinutes) or 0
  self.helperDismissUntil=self.helperDismissUntil or {}
  if minutes>0 then
    self.helperDismissUntil[key]=GetTime()+minutes*60
    self:StartTimer("dismiss-"..tostring(key),minutes*60+.1,function() B:RequestRefresh("dismiss ended",0) end)
  else self.helperDismissUntil[key]=nil end
  self:RequestRefresh("reminder dismissed",0)
end
function B:ClearHelperDismissals()
  for slot in pairs(self.timers or {}) do
    if type(slot)=="string" and slot:match("^dismiss%-") then self:CancelTimer(slot) end
  end
  self.helperDismissed={}; self.helperDismissUntil={}; self.helperDismissAt={}
end
function B:RestoreHelpers()
  self:ClearHelperDismissals(); self.helperAttempt=nil; self.castRetry={}; self.castRetryAttempt=nil
  self:RequestRefresh("restore reminders",0)
end
function B:RememberSelfBuffAttempt(action)
  if not action or action.manual or action.groupCast or action.target~='player'
    or (action.source and action.source~='spell') or not A.Number(action.id)
    or not A.Text(action.targetGUID) or A.Call(UnitGUID,'player')~=action.targetGUID then return end
  local now=GetTime(); self.selfBuffAttempts=self.selfBuffAttempts or {}
  local count=0; local oldest,oldestAt
  for id,entry in pairs(self.selfBuffAttempts) do
    if now-entry.at>3 then self.selfBuffAttempts[id]=nil
    else count=count+1; if not oldestAt or entry.at<oldestAt then oldest=id; oldestAt=entry.at end end
  end
  if count>=16 then self.selfBuffAttempts[oldest]=nil end
  self.selfBuffAttempts[action.id]={at=now,guid=action.targetGUID}
end

function B:ConfirmSelfBuffCast(unit,id)
  if unit~='player' or not A.Number(id) then return end
  local attempt=self.selfBuffAttempts and self.selfBuffAttempts[id]
  if not attempt or GetTime()-attempt.at>3 or A.Call(UnitGUID,'player')~=attempt.guid then return end
  self.selfBuffAttempts[id]=nil
  self.selfBuffSettling=self.selfBuffSettling or {}
  local count,oldest,oldestUntil=0
  for spell,entry in pairs(self.selfBuffSettling) do
    if entry.untilTime<=GetTime() then self.selfBuffSettling[spell]=nil
    else count=count+1; if not oldestUntil or entry.untilTime<oldestUntil then oldest=spell; oldestUntil=entry.untilTime end end
  end
  if count>=16 then self.selfBuffSettling[oldest]=nil end
  self.selfBuffSettling[id]={guid=attempt.guid,untilTime=GetTime()+.75}
  self:InvalidateAura('player')
  self.buffAuraFresh={unit='player',guid=attempt.guid,untilTime=GetTime()+3}
end

function B:SelfBuffAwaitingAura(action)
  if not action or action.groupCast or action.target~='player' or (action.source and action.source~='spell') then return false end
  local pending=self.selfBuffSettling and self.selfBuffSettling[action.id]
  if not pending then return false end
  local remaining=pending.untilTime-GetTime()
  if remaining<=0 or not A.Text(action.targetGUID) or pending.guid~=action.targetGUID then self.selfBuffSettling[action.id]=nil; return false end
  self:ConsiderWake(remaining)
  return true
end

function B:BeginHelperAttempt(action)
  if self.BeginGroupAttempt then self:BeginGroupAttempt(action) end
  if action and not action.manual and (not action.source or action.source=='spell') then self.buffQueueQuietUntil=GetTime()+4 end
  self:RememberSelfBuffAttempt(action)
  if self.SmartShiftBegin then self:SmartShiftBegin(action) end
  local key=retryKey(action)
  self.castRetryAttempt=key and {key=key,action=action,at=GetTime(),spellID=action.id} or nil
  self.buffCastAttempt=nil
  if action and not action.manual and (not action.source or action.source=="spell") and A.Number(action.id) and A.Text(action.targetGUID) then
    self.buffCastAttempt={id=action.id,unit=action.target,guid=action.targetGUID,at=GetTime(),bgSelfKey=action.bgSelf and action.key or nil,nearbyBlessingKey=self:NearbyBlessingAttemptKey(action),db=self.db,playerGUID=A.Call(UnitGUID,"player")}
    self.buffAuraFresh={unit=action.target,guid=action.targetGUID,untilTime=GetTime()+3}
  end
  self.helperAttempt=nil
  if not action or action.manual or (not action.nearby and not self:HelperEnabled("helperBounce")) then return end
  local id=action.id
  if action.itemID then
    local info=self.itemMeta and self.itemMeta[action.itemID]
    id=info and info.spellID
  end
  if A.Number(id) and id>0 then self.helperAttempt={action=action,spellID=id,at=GetTime()} end
end
function B:CheckHelperBounce()
  local attempt=self.helperAttempt
  -- The game's rejection comes back from the server, so allow for a slow reply: about one global cooldown.
  -- A later click starts its own attempt, so a stale one is never reused.
  if A.Combat() or not attempt or (not attempt.action.nearby and not self:HelperEnabled("helperBounce")) or GetTime()-attempt.at>1.5 then
    self.helperAttempt=nil; return
  end
  -- FAILED supplies the spell identity; UI_ERROR_MESSAGE supplies the reason.
  -- Neither event alone is enough. Accept either order, without polling.
  if attempt.failed and attempt.bounced then
    self.helperAttempt=nil
    self:DismissHelper(attempt.action,"stronger effect rejected this action")
  end
end
function B:HandleHelperError(message)
  self:CastRetryError(message)
  -- Another error in between (for example "not ready yet" from a repeated press) must not
  -- cancel the wait: only the matching failure plus the stronger-effect reason counts, and
  -- CheckHelperBounce drops the attempt once its window has passed.
  if not A.Text(message) or not A.Text(SPELL_FAILED_AURA_BOUNCED) or message~=SPELL_FAILED_AURA_BOUNCED then
    return
  end
  if self.helperAttempt then self.helperAttempt.bounced=true end
  self:CheckHelperBounce()
end
function B:HandleHelperFailure(spellID)
  local retry=self.castRetryAttempt
  if retry then
    if A.Number(spellID) and spellID==retry.spellID then retry.failed=true; self:CheckCastRetry()
    else self.castRetryAttempt=nil end
  end
  local attempt=self.helperAttempt
  if not attempt or not A.Number(spellID) or spellID~=attempt.spellID then
    self.helperAttempt=nil; return
  end
  attempt.failed=true
  self:CheckHelperBounce()
end

-- Only known, spell-backed gathering trackers are candidates. One explicit
-- preference prevents Herbs and Minerals from repeatedly replacing each other.
local gatheringIDs={[2383]=true,[2580]=true,[8388]=true,[43308]=true,[2481]=true}
-- Druid Track Humanoids only works in Cat Form, so it is only wanted there.
local function trackerUsable(id)
  if id~=5225 then return true end
  local ok,form=pcall(GetShapeshiftFormID)
  return ok and form==1
end
function B:GatheringTrackers(includeTreasure)
  local out={}
  local api=C_Minimap or {}
  local count=A.Call(api.GetNumTrackingTypes or GetNumTrackingTypes)
  if not A.Number(count) then return out end
  local getter=api.GetTrackingInfo or GetTrackingInfo
  if type(getter)~="function" then return out end
  for index=1,math.min(64,count) do
    local ok,info,texture,active,kind,_,spellID=pcall(getter,index)
    if ok and A.Public(info) then
      if type(info)~="table" then info={name=info,texture=texture,active=active,type=kind,spellID=spellID} end
      local id=info.spellID
      -- Any spell the game's own minimap tracking menu offers: class tracking (Hunter, Sense Undead...) and gathering.
      if A.Number(id) and (id~=2481 or includeTreasure) and A.Text(info.name)
        and A.Public(info.active) and A.Public(info.type) and info.type=="spell" and A.Known(id) then
        out[#out+1]={id=id,name=info.name,icon=A.Number(info.texture) and info.texture or B:IconFor(nil,id),
          active=info.active==true or info.active==1,gathering=gatheringIDs[id]==true}
      end
    end
  end
  return out
end
-- Every tracking this character could pick: its class tracking and gathering from the catalog, plus
-- anything else the game's tracking menu offers. Unlearned ones can be chosen ahead of time.
function B:TrackingChoices()
  local out,seen={},{}
  for _,e in ipairs(self:GatheringTrackers()) do e.learned=true; out[#out+1]=e; seen[e.id]=true end
  local ok,_,class=pcall(UnitClass,"player"); if not ok then class=nil end
  for _,b in ipairs(self.Buffs or {}) do
    if b.kind=="tracking" and (b.class==class or b.class=="ALL") then
      local known=false
      for _,id in ipairs(b.ranks or {}) do if seen[id] then known=true end end
      if not known then
        local id=b.ranks and b.ranks[#b.ranks]
        if A.Number(id) and id~=2481 then
          out[#out+1]={id=id,name=self:Text(b.name),icon=b.icon or B:IconFor(nil,id),active=false,learned=false,gathering=b.class=="ALL"}; seen[id]=true
        end
      end
    end
  end
  return out
end
-- One plain sentence about the chosen tracking, built when its tooltip opens (no timer, no events).
function B:TrackingStatusText()
  if not self.db then return self:Text("Tracking status unavailable.") end
  if not self:HelperEnabled("helperTracking") then return self:Text("Tracking reminders are turned off.") end
  if self.trackingFollowPending and self.db.helperTrackingFollow~=false then return self:Text("Following your latest minimap tracking choice.") end
  local chosen=self.db.helperTracker
  if not A.Number(chosen) or chosen==0 then return self:Text("Choose a tracking ability to maintain.") end
  for _,entry in ipairs(self:TrackingChoices()) do
    if entry.id==chosen then
      if entry.learned==false then return self:Text("%s is not learned yet.",entry.name) end
      if entry.active then return self:Text("%s is already active.",entry.name) end
      return self:Text("%s is off; BuffTap can remind you to restore it.",entry.name)
    end
  end
  return self:Text("Choose a tracking ability to maintain.")
end
-- Follow the minimap menu (default): a tracking the player switches on there becomes the one BuffTap keeps up.
-- Nothing active (death, loading, switched off) never clears the choice; Find Treasure stays separate.
function B:FollowMinimapTracking()
  if self.db.helperTrackingFollow==false or not self:HelperEnabled("helperTracking") or A.Combat() then return end
  for _,e in ipairs(self:GatheringTrackers()) do
    if e.active and e.id~=2481 then
      if self.db.helperTracker~=e.id then
        self.db.helperTracker=e.id; self:RequestRefresh("tracking followed",0)
        if self.options and self.options:IsShown() and self.UpdateHelperOptions then self:UpdateHelperOptions() end
      end
      return
    end
  end
end
-- While the minimap tracking settles, offer no main tracking action (a stale one could switch the player back).
-- Nothing is ever cast automatically; this only decides what the next click may do.
function B:QueueTrackingReconcile(delay)
  if not self.db or not self:HelperEnabled("helperTracking") or self.db.helperTrackingFollow==false then return false end
  self.trackingFollowPending=true
  if not A.Combat() and self.action and self.action.source=="tracking" and self.action.id~=2481 then self:Commit(nil,"tracking choice changing") end
  self:StartTimer("tracking-follow",delay or .3,function()
    if A.Combat() then return end -- finished on PLAYER_REGEN_ENABLED
    B:FollowMinimapTracking(); B.trackingFollowPending=nil
    B:RequestRefresh("tracking reconciled",0)
  end)
  return true
end
function B:TrackingAction()
  if not self:HelperEnabled("helperTracking") and not self:HelperEnabled("helperTreasure") then return end
  for _,entry in ipairs(self:GatheringTrackers(true)) do
    local wanted=entry.id==2481 and self:HelperEnabled("helperTreasure") or (entry.id~=2481 and self:HelperEnabled("helperTracking") and entry.id==self.db.helperTracker)
    if wanted and entry.id~=2481 and self.trackingFollowPending and self.db.helperTrackingFollow~=false then wanted=false end
    if wanted and not entry.active and trackerUsable(entry.id) then
      local action={source="tracking",id=entry.id,key="gathering-"..entry.id,name=entry.name,icon=entry.icon,
        target="player",targetGUID=A.Call(UnitGUID,"player"),targetName="Tracking",rank="",reason="selected tracker is off",secureType="spell"}
      if not self:HelperSuppressed(action) and self:Validate(action) then return action end
    end
  end
end
function B:TrackingStillNeeded(action)
  if action.id~=2481 and self.trackingFollowPending and self.db.helperTrackingFollow~=false then return false end
  if action.id==2481 then
    if not self:HelperEnabled("helperTreasure") then return false end
  elseif not self:HelperEnabled("helperTracking") or self.db.helperTracker~=action.id then return false end
  for _,entry in ipairs(self:GatheringTrackers(true)) do if entry.id==action.id then return not entry.active and trackerUsable(entry.id) end end
  return false
end

local coverageKeys={motw=true,ai=true,fort=true,spirit=true,sp=true,bom=true,bow=true,bok=true}
function B:CoverageDefinitions()
  local result={}
  for _,def in ipairs(self.Buffs) do if coverageKeys[def.key] then result[#result+1]=def end end
  return result
end
function B:CoverageLines()
  local lines={}
  if not self:HelperEnabled("helperCoverage") or A.Combat() then return lines end
  local raid=A.Call(IsInRaid)
  if raid~=false then return lines end -- initial scope is five-player parties
  local count=A.Call(GetNumSubgroupMembers)
  if not A.Number(count) or count<1 then return lines end
  local units={"player"}; local providers={}; local scans={}
  for i=1,math.min(count,4) do units[#units+1]="party"..i end
  for _,unit in ipairs(units) do
    if A.Call(UnitIsConnected,unit)==true and A.Call(UnitIsDeadOrGhost,unit)==false then
      scans[unit]=self:GetAuras(unit,false)
      if unit~="player" and type(UnitClass)=="function" then
        local ok,_,class=pcall(UnitClass,unit)
        if ok and A.Text(class) then providers[class]=A.Call(UnitName,unit) end
      end
    end
  end
  for _,def in ipairs(self:CoverageDefinitions()) do
    local provider=providers[def.class]
    if A.Text(provider) then
      local missing=0
      local probe={id=def.ranks[#def.ranks],name=A.Call(C_Spell and C_Spell.GetSpellName,def.ranks[#def.ranks]) or def.name}
      for _,unit in ipairs(units) do
        local eligible=true
        if def.target and type(UnitClass)=="function" then
          local ok,_,class=pcall(UnitClass,unit); eligible=false
          if ok and A.Text(class) then for _,allowed in ipairs(def.target) do if allowed==class then eligible=true end end end
        end
        local hasBlessing=false
        if def.kind=="blessing" and scans[unit] then
          for _,other in ipairs(self.Buffs) do
            if other.kind=="blessing" and not other.singleKey then
              if not self:Missing(other,{id=other.ranks[#other.ranks],name=other.name},scans[unit],0) then hasBlessing=true; break end
            end
          end
        end
        if eligible and not hasBlessing and scans[unit] and self:Missing(def,probe,scans[unit],0) then missing=missing+1 end
      end
      if missing>0 then lines[#lines+1]=def.name..": "..missing.." missing; possible provider: "..provider end
    end
  end
  return lines
end

-- Inventory discovery only reports unknown consumables. It never adds actions,
-- infers effect strength, or changes the verified item catalog.
function B:DiscoverConsumables()
  self.helperDiscoverDirty=false
  self.helperDiscoveries={}
  if not self:HelperEnabled("helperDiscovery") or A.Combat() then return end
  local container=C_Container
  if not container or type(container.GetContainerNumSlots)~="function" or type(container.GetContainerItemID)~="function" then
    self.helperDiscoveryStatus="Bag discovery API unavailable"; return
  end
  local known={}; for _,family in ipairs(self.ConsumableFamilies) do for _,item in ipairs(family.items or {}) do known[item.id]=true end end
  local seen={}; local pending=0
  local getter=C_Item and C_Item.GetItemInfo or GetItemInfo
  if type(getter)~="function" then self.helperDiscoveryStatus="Item information API unavailable"; return end
  for _,bag in ipairs(A.CarriedBagIDs()) do
    local slots=A.Call(container.GetContainerNumSlots,bag)
    for slot=1,A.Number(slots) and math.min(slots,200) or 0 do
      local id=A.Call(container.GetContainerItemID,bag,slot)
      if A.Number(id) and id>0 and not known[id] and not seen[id] then
        seen[id]=true
        local ok,name,_,_,_,_,itemType,_,_,_,_,_,classID=pcall(getter,id)
        if ok and A.Public(name) and type(name)=="table" then
          classID=name.classID; itemType=name.itemType; name=name.itemName or name.name
        end
        if ok and A.Text(name) then
          if (A.Number(classID) and classID==0) or (A.Text(itemType) and itemType==ITEM_CLASS_CONSUMABLE) then
            self.helperDiscoveries[#self.helperDiscoveries+1]={id=id,name=name}
          end
        else
          pending=pending+1
          self.helperDiscoveryPending=self.helperDiscoveryPending or {}
          if not self.helperDiscoveryPending[id] then
            self.helperDiscoveryPending[id]=true; self:ConsumableItemInfo(id)
          end
        end
      end
    end
  end
  table.sort(self.helperDiscoveries,function(a,b) return a.name<b.name end)
  self.helperDiscoveryStatus=#self.helperDiscoveries.." unknown consumables; "..pending.." awaiting item data. Informational only."
end

-- Directed reactions only; no persistent posture or looping animation commands.
local soloEmotes={
  {key="THANK",name="Thank"},{key="BOW",name="Bow"},{key="SALUTE",name="Salute"},
  {key="WAVE",name="Wave"},{key="CHEER",name="Cheer"},{key="APPLAUD",name="Applaud"},
  {key="SMILE",name="Smile"},{key="GRIN",name="Grin"},{key="HUG",name="Hug"},{key="KISS",name="Kiss"},
  {key="FART",name="Fart"},{key="BURP",name="Burp"},{key="RUDE",name="Rude"},{key="RASP",name="Rasp"},{key="MOCK",name="Mock"},{key="TAUNT",name="Taunt"},{key="TEASE",name="Tease"},{key="BONK",name="Bonk"},{key="POKE",name="Poke"},{key="TICKLE",name="Tickle"},{key="WINK",name="Wink"},{key="NOD",name="Nod"},{key="WELCOME",name="Welcome"},{key="CONGRATULATE",name="Congratulate"},{key="FLIRT",name="Flirt"},{key="LAUGH",name="Laugh"},{key="CHUCKLE",name="Chuckle"},{key="GIGGLE",name="Giggle"},{key="CACKLE",name="Cackle"},{key="GREET",name="Greet"},
}
function B:SoloThankEmotes()
  local localized={}
  local count=A.Number(MAXEMOTEINDEX) and math.min(MAXEMOTEINDEX,1000) or 0
  for i=1,count do
    local token,command=_G["EMOTE"..i.."_TOKEN"],_G["EMOTE"..i.."_CMD1"]
    if A.Text(token) and A.Text(command) then localized[token]=command:gsub("^/","") end
  end
  local out={}
  for _,entry in ipairs(soloEmotes) do
    out[#out+1]={key=entry.key,name=localized[entry.key] or self:Text(entry.name)}
  end
  return out
end
function B:SoloThankEmote()
  local choice=self.db and self.db.helperThankEmote
  for _,entry in ipairs(soloEmotes) do if choice==entry.key then return entry.key end end
  return "THANK"
end

function B:SoloThanksBlockReason()
  if not self:HelperEnabled("helperThanks") or not self.db.enabled then return "disabled" end
  if A.Combat() then return "combat" end
  local paused=self:ReminderPauseReason()
  -- Mounting pauses buff actions, not thanks. Resting remains an independent thanks choice.
  if paused and paused~="mounted" and not (paused=="resting" and self.db.helperThanksResting) then return paused end
  if self.db.helperThanksResting~=true and A.Call(IsResting)==true then return "resting" end
  if A.Call(IsInInstance)~=false then return "solo outdoor play required" end
  -- Grouped outdoors: only with "Thank players outside my group", and then only for casters outside the group.
  if (A.Call(IsInGroup)~=false or A.Call(IsInRaid)~=false) and self.db.helperThanksOutsiders~=true then return "solo outdoor play required" end
  if A.Call(UnitIsDeadOrGhost,"player")~=false then return "player dead or unavailable" end
  if type(IsStealthed)=="function" and A.Call(IsStealthed)~=false then return "stealthed or hiding state unavailable" end
  if type(UnitIsFeignDeath)=="function" and A.Call(UnitIsFeignDeath,"player")~=false then return "Feign Death or state unavailable" end
  if C_ChatInfo and type(C_ChatInfo.InChatMessagingLockdown)=="function" and A.Call(C_ChatInfo.InChatMessagingLockdown)~=false then return "chat is restricted" end
  local kind=Enum and Enum.AddOnRestrictionType and Enum.AddOnRestrictionType.Chat
  local inactive=Enum and Enum.AddOnRestrictionState and Enum.AddOnRestrictionState.Inactive
  if A.Number(kind) and A.Number(inactive) and C_RestrictedActions and type(C_RestrictedActions.GetAddOnRestrictionState)=="function"
    and A.Call(C_RestrictedActions.GetAddOnRestrictionState,kind)~=inactive then return "chat is restricted" end
end
function B:SoloThanksAllowed() return self:SoloThanksBlockReason()==nil end
function B:ScheduleThanksSettle()
  local knownPending=false
  for _,pending in pairs(self.helperThankPending or {}) do
    if A.Text(pending.guid) and GetTime()-pending.at<=10 then knownPending=true; break end
  end
  if self.helperThankRetryPending or (self.helperThankRetries or 0)>=(knownPending and 30 or 10) then return end
  self.helperThankRetries=(self.helperThankRetries or 0)+1
  self.helperThankRetryPending=true
  self:StartTimer("thanks-settle",knownPending and self.helperThankRetries>10 and .5 or .2,function()
    B.helperThankRetryPending=nil
    if B:SoloThanksAllowed() then B:ObserveSoloThanks() end
  end)
end
-- Is this caster in your party or raid? true = yes, false = no (or you are not grouped), nil = cannot be told.
-- Callers treat anything but false as "do not thank": an unreadable roster never produces a thank-you.
function B:ThanksInGroup(guid)
  local inGroup,inRaid=A.Call(IsInGroup),A.Call(IsInRaid)
  if type(inGroup)~="boolean" or type(inRaid)~="boolean" then return nil end
  if not inGroup and not inRaid then return false end
  if not A.Text(guid) then return nil end
  local countFn=inRaid and GetNumGroupMembers or GetNumSubgroupMembers
  local count=A.Call(countFn)
  if not A.Number(count) or count<1 or count>(inRaid and 40 or 4) or count~=math.floor(count) then return nil end
  local own=A.Call(UnitGUID,"player")
  if not A.Text(own) then return nil end
  if own==guid then return true end
  local unreadable=false
  for i=1,count do
    local unit=(inRaid and "raid" or "party")..i
    if A.Call(UnitExists,unit)~=true then unreadable=true
    else
      local id=A.Call(UnitGUID,unit)
      if not A.Text(id) then unreadable=true elseif id==guid then return true end
    end
  end
  -- Absence is trustworthy only while the roster is complete and unchanged.
  if unreadable or A.Call(IsInGroup)~=inGroup or A.Call(IsInRaid)~=inRaid or A.Call(countFn)~=count then return nil end
  return false
end

local function groupBlock(guid)
  local inside=B:ThanksInGroup(guid)
  if inside==true then return "caster is in your group" end
  if inside==nil then return "group membership unavailable" end
end
local function thankName(unit)
  local ok,name,second=pcall(UnitName,unit)
  if ok and A.Text(name) and name~="" and name~=(_G.UNKNOWNOBJECT or "Unknown") and A.Public(second) then
    if A.Text(second) and second~="" then
      name=name..(B:IsForever() and " " or "-")..second
    end
    return name
  end
  local full=A.Call(GetUnitName,unit,true)
  if A.Text(full) and full~="" and full~=(_G.UNKNOWNOBJECT or "Unknown") then return full end
end
local function ignoredProvider(unit,guid,name)
  local friends=C_FriendList
  if not friends then return false end
  if A.Text(guid) and A.Call(friends.IsIgnoredByGuid,guid)==true then return true end
  return (A.Text(unit) and A.Call(friends.IsIgnored,unit)==true)
    or (A.Text(name) and A.Call(friends.IsIgnored,name)==true) or false
end
local function thankRecipient(source)
  if not A.Text(source) or source=="" then return nil,"source unit missing or restricted",true end
  if source=="player" or A.Call(UnitIsUnit,source,"player")==true then return nil,nil,false end
  if A.Call(UnitExists,source)~=true then return nil,"caster unit unavailable: "..source,true end
  local player=A.Call(UnitIsPlayer,source)
  if player==false then return nil,nil,false end
  if player~=true then return nil,"caster player identity unavailable: "..source,true end
  local guid=A.Call(UnitGUID,source); guid=A.Text(guid) and guid or nil
  local own=A.Call(UnitGUID,"player")
  if guid and A.Text(own) and guid==own then return nil,nil,false end
  local name=thankName(source)
  if not name then return nil,"caster name unavailable: "..source,true end
  if name==thankName("player") then return nil,nil,false end
  if ignoredProvider(source,guid,name) then return nil,"provider is ignored",false end
  local blocked=groupBlock(guid); if blocked then return nil,blocked,false end
  return {unit=source,guid=guid,name=name,key=guid and ("guid:"..guid) or ("name:"..name),nameKey="name:"..name,identity="source unit"}
end
function B:FindCasterUnit(guid,spellID)
  local seen={}
  local lookup={guid=guid,at=GetTime(),spell=A.Number(spellID) and spellID or nil,native="unavailable",checked=0,readable=0,result="no live match"}
  self.thanksLookup=lookup
  local function found(unit,path) if unit then lookup.result=path; return unit end end
  local function match(unit)
    if not A.Text(unit) or seen[unit] then return end
    seen[unit]=true
    lookup.checked=lookup.checked+1
    local exists=A.Call(UnitExists,unit)==true
    local id=exists and A.Call(UnitGUID,unit) or nil
    if A.Text(id) then lookup.readable=lookup.readable+1 end
    if exists and id==guid then return unit end
  end
  local token=A.Call(UnitTokenFromGUID,guid); lookup.native=type(UnitTokenFromGUID)~="function" and "API unavailable" or A.Text(token) and "token returned" or "no readable token"
  local native=match(token)
  if native then return found(native,"native token") end
  for _,unit in ipairs({"player","target","mouseover","focus"}) do local unitFound=match(unit); if unitFound then return found(unitFound,"direct unit") end end
  local raid=A.Call(IsInRaid)==true
  local count=A.Call(raid and GetNumGroupMembers or GetNumSubgroupMembers)
  if A.Number(count) then
    for i=1,math.min(count,raid and 40 or 4) do
      local found=match((raid and "raid" or "party")..i); if found then lookup.result="group unit"; return found end
    end
  end
  local eventUnit=match(self.thanksEventUnit); if eventUnit then return found(eventUnit,"event unit") end
  for unit in pairs(self.nearbyUnits or {}) do local unitFound=match(unit); if unitFound then return found(unitFound,"tracked nearby unit") end end
  local plates=A.Call(C_NamePlate and C_NamePlate.GetNamePlates)
  if type(plates)=="table" then
    lookup.plates=#plates
    for i=1,math.min(40,#plates) do
      local unit=plates[i].namePlateUnitToken or A.Call(function() return plates[i]:GetUnit() end)
      local found=match(unit); if found then lookup.result="nameplate unit"; return found end
    end
  end
end
function B:ThanksAuraRecipient(aura,cache)
  local recipient,why,retry=thankRecipient(aura.sourceUnit)
  if recipient or not retry then return recipient,why,retry end
  local guid,err=self:AuraCasterGUID("player",aura)
  if not A.Text(guid) then
    return nil,why.."; "..tostring(err or "caster GUID unavailable"),true
  end
  local own=A.Call(UnitGUID,"player")
  if not A.Text(own) then return nil,"player GUID unavailable",true end
  if guid==own or not guid:match("^Player%-") then return nil,nil,false end
  if ignoredProvider(nil,guid) then return nil,"provider is ignored",false end
  local blocked=groupBlock(guid); if blocked then return nil,blocked,false end
  local found=cache[guid]
  if found==nil then found=self:FindCasterUnit(guid,aura.spellId) or false; cache[guid]=found end
  if found then
    local candidate,reason,again=thankRecipient(found)
    if candidate then candidate.identity="aura GUID / live unit" end
    return candidate,reason,again
  end
  -- Knowing a caster's name does not prove the emote API can resolve them.
  -- An unresolved name may produce the general emote instead of a directed one.
  return nil,"caster GUID readable; no live unit for a directed emote",true,guid
end
-- Read fresh helpful auras and capture the caster beside each slot. Casting
-- keeps its separate, stricter aura reader/cache and all existing safeguards.
function B:CaptureSoloThanksPayload(update)
  if type(update)~="table" or not A.Public(update) then return end
  local added=update.addedAuras
  if type(added)~="table" or not A.Public(added) then return end
  local hints={}
  for i,raw in ipairs(added) do
    if i>255 then break end
    if type(raw)=="table" and A.Public(raw) and A.Public(raw.isHelpful) and raw.isHelpful==true
      and A.Number(raw.spellId) and A.Number(raw.auraInstanceID) then
      local recipient=thankRecipient(raw.sourceUnit)
      if recipient and A.Text(recipient.guid) and recipient.guid:match("^Player%-") then
        hints[raw.auraInstanceID]={spell=raw.spellId,recipient=recipient}
      end
    end
  end
  return hints
end
function B:ReadSoloThanksAuras(hints)
  local read=C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
  if type(read)~="function" then return nil,"helpful aura API unavailable" end
  local out,empty,refused,casters={},false,0,{}
  for i=1,255 do
    local raw,err=A.Call(read,"player",i,"HELPFUL")
    if err or not A.Public(raw) then out.incomplete=true; refused=refused+1
    elseif raw==nil then
      empty=true
      if i>=40 then break end
    elseif type(raw)~="table" then out.incomplete=true
    else
      if empty then out.incomplete=true end
      local id=A.Number(raw.spellId) and raw.spellId or nil
      local instance=A.Number(raw.auraInstanceID) and raw.auraInstanceID or nil
      if id or instance then
        local recipient,why,retry,casterGUID=self:ThanksAuraRecipient(raw,casters)
        local hint=instance and hints and hints[instance]
        if not recipient and retry and hint and hint.spell==id then
          local captured=hint.recipient
          local current=thankRecipient(captured.unit)
          local actual=self:AuraCasterGUID("player",raw)
          if current and current.guid==captured.guid and current.name==captured.name
            and (not A.Text(actual) or actual==captured.guid) then
            recipient=current; recipient.identity="incoming aura event / live unit"
            why=nil; retry=nil; casterGUID=current.guid
            self:ThanksTrace("event caster captured")
          end
        end
        local identity=recipient and recipient.guid or casterGUID
        local lookup=self.thanksLookup
        out[#out+1]={name=A.Text(raw.name) and raw.name or nil,casterLookup=lookup and lookup.guid==identity and lookup or nil,spellId=id,auraInstanceID=instance,expirationTime=A.Number(raw.expirationTime) and raw.expirationTime or nil,
          recipient=recipient,casterReason=why,casterRetry=retry,casterGUID=recipient and recipient.guid or casterGUID}
      else out.incomplete=true end
    end
    if i==255 then out.incomplete=true end
  end
  if #out==0 and refused>=40 then return nil,"helpful aura reads restricted" end
  return out
end
function B:DispatchSoloThanks()
  self:CancelTimer("thanks-send")
  local blocked=self:SoloThanksBlockReason()
  if blocked then self.helperThankQueue={}; self.helperThankStatus="Paused: "..blocked; return end
  local now=GetTime()
  self.helperThankCooldowns=self.helperThankCooldowns or {}
  for guid,at in pairs(self.helperThankCooldowns) do if now-at>=60 then self.helperThankCooldowns[guid]=nil end end
  local queue=self.helperThankQueue or {}
  while #queue>0 do
    local candidate=queue[1]
    if now-candidate.at>10 or (self.helperThankCooldowns[candidate.key] or self.helperThankCooldowns[candidate.nameKey]) then self:ThanksTrace("queued thanks discarded",now-candidate.at>10 and "queue expired" or "provider cooldown"); table.remove(queue,1)
    else
      local wait=1-(now-(self.helperLastThank or -1000))
      -- Optional human-like pause: a random wait chosen once per thank, inside the 10 second window.
      local delay=tonumber(self.db.helperThankDelay) or 0
      if delay>0 then
        candidate.delay=candidate.delay or (delay==5 and math.random(30,60)/10 or math.random(10,30)/10)
        wait=math.max(wait,candidate.at+candidate.delay-now)
      end
      if wait>0 then self:StartTimer("thanks-send",wait,function() B:DispatchSoloThanks() end); return end
      table.remove(queue,1)
      if A.Text(candidate.unit) and A.Text(candidate.guid) and (A.Call(UnitExists,candidate.unit)~=true or A.Call(UnitGUID,candidate.unit)~=candidate.guid) then
        local replacement=self:FindCasterUnit(candidate.guid)
        if replacement and thankName(replacement)==candidate.name then candidate.unit=replacement end
      end
      local held=A.Text(candidate.unit) and A.Call(UnitExists,candidate.unit)==true
        and A.Call(UnitIsPlayer,candidate.unit)==true and thankName(candidate.unit)==candidate.name
        and (not candidate.guid or A.Call(UnitGUID,candidate.unit)==candidate.guid)
      if ignoredProvider(candidate.unit,candidate.guid,candidate.name) then
        self.helperThankStatus="Skipped thanks: provider is ignored"
      elseif groupBlock(candidate.guid) then
        self.helperThankStatus="Skipped thanks: "..groupBlock(candidate.guid)
      elseif held then
        if candidate.resolution then candidate.resolution.outcome="emote attempted" end
        local emote=C_ChatInfo and C_ChatInfo.PerformEmote or DoEmote
        if type(emote)~="function" then self.helperThankStatus="Emote API unavailable"; self.helperThankQueue={}; return end
        self.helperLastThank=now
        self:ThanksTrace("emote API attempted",(C_ChatInfo and C_ChatInfo.PerformEmote==emote) and "PerformEmote" or "DoEmote")
        local ok,result=pcall(emote,self:SoloThankEmote(),candidate.unit)
        if ok then
          self.helperThankCooldowns[candidate.key]=now; self.helperThankCooldowns[candidate.nameKey]=now
          -- Blizzard's chat parser treats true as restricted, despite the
          -- generated API documentation naming this return value success.
          if not A.Public(result) then self.helperThankStatus="Emote result restricted or unreadable; no retry"
          elseif result==true then self.helperThankStatus="Client restricted the emote; no retry"
          else
            if self.DropManualThanks and candidate.guid then self:DropManualThanks(candidate.guid) end
            self.helperThankStatus="Thank emote requested for "..candidate.name.." ("..candidate.identity..")"; if self.RememberReportName then self:RememberReportName(candidate.name) end end
        else self.helperThankStatus="Emote call failed; no retry" end
        if #queue>0 then self:StartTimer("thanks-send",1,function() B:DispatchSoloThanks() end) end
        return
      else
        if candidate.resolution then candidate.resolution.outcome="live identity lost before send" end
        self.helperThankStatus="Caster identity changed; no emote sent"
      end
    end
  end
end

function B:ObserveSoloThanks(baseline,update)
  if not self:SoloThanksAllowed() then
    self.helperThankSeen=nil; self.helperThankBaseline=nil; self.helperThankPending=nil; self.helperThankRetries=0
    self.helperThankRetryPending=nil; self.helperThankQueue={}; self:CancelTimer("thanks-send"); self:CancelTimer("thanks-settle")
    self.helperThankStatus="Paused: "..tostring(self:SoloThanksBlockReason() or "unavailable"); return
  end
  -- Gratitude needs readable identity, not the strict timing required for casting.
  local hints=self:CaptureSoloThanksPayload(update)
  local auras,scanError=self:ReadSoloThanksAuras(hints)
  if not auras then
    self.helperThankStatus="Aura scan unavailable: "..tostring(scanError).."; previous baseline preserved"
    self:ScheduleThanksSettle(); return
  end
  local old=self.helperThankSeen
  local current,candidates={},{}
  self.helperThankPending=self.helperThankPending or {}
  local unidentified,skipped=false,nil
  local pendingCaster=false
  for _,aura in ipairs(auras) do
    if A.Number(aura.spellId) or A.Number(aura.auraInstanceID) then
      local recipient=aura.recipient
      local key=A.Number(aura.auraInstanceID) and ("instance:"..aura.auraInstanceID) or ("spell:"..aura.spellId)
      local record={id=aura.spellId,guid=recipient and recipient.guid,name=recipient and recipient.name,expires=aura.expirationTime}
      current[key]=record
      local previous=old and old[key]
      if not previous and old and A.Number(aura.auraInstanceID) and A.Number(aura.spellId) then previous=old["spell:"..aura.spellId] end
      local changed=old and (not previous or previous.id~=record.id
        or (previous.guid and record.guid and previous.guid~=record.guid)
        or (previous.name and record.name and previous.name~=record.name)
        or (A.Number(previous.expires) and A.Number(record.expires) and previous.expires>0 and record.expires>previous.expires+1))
      local pending=self.helperThankPending[key]
      if pending and (pending.id~=record.id or GetTime()-pending.at>(A.Text(pending.guid) and 10 or 2)) then
        self:ThanksTrace("pending caster discarded",pending.id~=record.id and "buff changed" or (A.Text(pending.guid) and "10s window expired" or "2s window expired"))
        if pending.resolution then pending.resolution.outcome="window expired or buff changed" end
        self.helperThankPending[key]=nil; pending=nil
      end
      if changed or pending then
        self.thanksIncoming={at=GetTime(),spell=A.Number(aura.spellId) and aura.spellId or nil,instance=A.Number(aura.auraInstanceID) and aura.auraInstanceID or nil,known=A.Text(aura.casterGUID)==true,live=recipient~=nil}
        local resolution=self:RecordThanksResolution(aura,pending)
        if recipient then
          recipient.resolution=resolution
          candidates[#candidates+1]=recipient; self.helperThankPending[key]=nil
        else
          if aura.casterReason and not aura.casterRetry then skipped=aura.casterReason end
          if aura.casterReason and aura.casterRetry then
            unidentified=aura.casterReason.." (spell "..tostring(aura.spellId or "unreadable")..", instance "..tostring(aura.auraInstanceID or "unavailable")..")"
          end
          if aura.casterRetry then
            if self.OfferManualThanks then self:OfferManualThanks(aura) end
            self.helperThankPending[key]=pending or {id=record.id,at=GetTime(),guid=aura.casterGUID,resolution=resolution}; pendingCaster=true
          end
        end
      end
    end
  end
  if not old and auras.incomplete then self.helperThankStatus="Initial aura identities incomplete; settling"; self:ScheduleThanksSettle(); return end
  if not old and not baseline then
    local prior=self.helperThankBaseline
    local same=prior~=nil
    for key,value in pairs(current) do if not prior or not prior[key] or prior[key].id~=value.id or prior[key].expires~=value.expires then same=false end end
    for key in pairs(prior or {}) do if not current[key] then same=false end end
    self.helperThankBaseline=current
    if not same then self.helperThankStatus="Settling initial buff baseline"; self:ScheduleThanksSettle(); return end
  end
  -- Unreadable unrelated auras must not erase identities already observed.
  if auras.incomplete then for key,value in pairs(old or {}) do if not current[key] then current[key]=value end end end
  for key in pairs(self.helperThankPending) do if not current[key] then self.helperThankPending[key]=nil end end
  self.helperThankSeen=current; self.helperThankBaseline=nil
  if pendingCaster then self:ScheduleThanksSettle()
  else self.helperThankRetries=0; self.helperThankRetryPending=nil; self:CancelTimer("thanks-settle") end
  if baseline or not old then
    self.helperThankPending={}; self.helperThankRetries=0; self.helperThankRetryPending=nil; self:CancelTimer("thanks-settle")
    self.helperThankStatus="Baseline ready; waiting for an incoming buff"; return
  end
  if #candidates==0 then
    if unidentified then self.helperThankStatus="Incoming buff caster unavailable: "..unidentified
    elseif skipped then self.helperThankStatus="Skipped thanks: "..skipped end
    return
  end
  self.helperThankQueue=self.helperThankQueue or {}
  self.helperThankCooldowns=self.helperThankCooldowns or {}
  for index=#self.helperThankQueue,1,-1 do if GetTime()-self.helperThankQueue[index].at>10 then table.remove(self.helperThankQueue,index) end end
  for _,candidate in ipairs(candidates) do
    local queued=false
    for _,other in ipairs(self.helperThankQueue) do if other.key==candidate.key or other.name==candidate.name then queued=true; break end end
    local last=(self.helperThankCooldowns[candidate.key] or self.helperThankCooldowns[candidate.nameKey])
    if not queued and (not last or GetTime()-last>=60) and #self.helperThankQueue<20 then
      candidate.at=GetTime(); self.helperThankQueue[#self.helperThankQueue+1]=candidate
    end
  end
  self:DispatchSoloThanks()
end

function B:HelperEvent(event,arg,arg2,spellID)
  if event=="UNIT_AURA" and A.Text(arg) and arg=="player" and self:HelperEnabled("helperThanks") then
    self:ObserveSoloThanks(nil,arg2)
  elseif event=="PLAYER_REGEN_DISABLED" then
    self.buffQueueQuietUntil=nil
    self.selfBuffAttempts=nil; self.selfBuffSettling=nil
    self.helperThankQueue={}; self:CancelTimer("thanks-send")
    self.helperAttempt=nil; self.castRetryAttempt=nil; self.helperThankSeen=nil
    self.helperThankBaseline=nil; self.helperThankRetries=0; self.helperThankRetryPending=nil; self:CancelTimer("thanks-settle")
    if self.helperWindow then self.helperWindow:Hide() end
    if self.quickChoices then self.quickChoices:Hide() end
    if self.coverageFrame then self.coverageFrame:Hide() end
  elseif event=="PLAYER_ENTERING_WORLD" or event=="ZONE_CHANGED_NEW_AREA" then
    self.buffQueueQuietUntil=nil
    self.helperThankQueue={}; self:CancelTimer("thanks-send")
    self.helperThankBaseline=nil; self.helperThankPending=nil; self.helperThankRetries=0; self.helperThankRetryPending=nil; self:CancelTimer("thanks-settle")
    self:ClearHelperDismissals(); self.helperAttempt=nil; self.castRetry={}; self.castRetryAttempt=nil; self.helperThankSeen=nil; self.helperDiscoverDirty=true
  elseif event=="GROUP_ROSTER_UPDATE" then self.castRetry={}; self.castRetryAttempt=nil; self.helperThankSeen=nil; self.helperThankBaseline=nil; self.helperThankPending=nil; self.helperThankQueue={}; self:CancelTimer("thanks-send")
  elseif event=="UI_ERROR_MESSAGE" then self:HandleHelperError(arg2)
  elseif event=="UNIT_SPELLCAST_FAILED" and arg=="player" then self:HandleHelperFailure(spellID)
  elseif (event=="UNIT_SPELLCAST_SUCCEEDED" or event=="UNIT_SPELLCAST_INTERRUPTED") and arg=="player" then self.helperAttempt=nil; self.castRetryAttempt=nil
  elseif event=="BAG_UPDATE_DELAYED" or (event=="ITEM_DATA_LOAD_RESULT" and A.Number(arg) and self.helperDiscoveryPending and self.helperDiscoveryPending[arg]) then
    if event=="BAG_UPDATE_DELAYED" then self.helperDiscoveryPending={} end
    self.helperDiscoverDirty=true
    if self:HelperEnabled("helperDiscovery") and not A.Combat() then self:RequestRefresh("discovery inventory changed",0.15) end
  end
end

local originalRefresh=B.Refresh
function B:Refresh(...)
  originalRefresh(self,...)
  if A.Combat() or not self.db or not self.db.enabled then
    self.helperThankSeen=nil
    if self.coverageFrame then self.coverageFrame:Hide() end
    return
  end
  if self:HelperEnabled("helperDiscovery") and self.helperDiscoverDirty then self:DiscoverConsumables() end
  if self:HelperEnabled("helperThanks") and not self.helperThankSeen then self:ObserveSoloThanks() end
  if self.UpdateCoverageDisplay then self:UpdateCoverageDisplay() end
end

function B:RefreshBuffCastAuras(attempt)
  if A.Combat() or not self.db.enabled or not attempt or A.Call(UnitGUID,attempt.unit)~=attempt.guid then return end
  self:InvalidateAura(attempt.unit)
  self:RequestRefresh("buff cast aura update",.03)
end
function B:BuffCastSucceeded(unit,id,castGUID)
  self:ConfirmSelfBuffCast(unit,id)
  local attempt=self.buffCastAttempt
  if unit~="player" or not A.Number(id) or not attempt or id~=attempt.id or GetTime()-attempt.at>3 then return end
  if A.Call(UnitGUID,attempt.unit)~=attempt.guid then return end
  self:RememberNearbyBlessing(attempt,castGUID)
  self.buffCastAttempt=nil
  -- SmartShift observes its own original cast confirmation in the dispatcher;
  -- the general attempt here can already refer to a later queued buff.
  self.buffAuraFresh={unit=attempt.unit,guid=attempt.guid,untilTime=GetTime()+3}
  self:RefreshBuffCastAuras(attempt)
  for _,value in ipairs({{"buff-aura-early",.12},{"buff-aura-settle",.45},{"buff-aura-late",1.6}}) do
    self:StartTimer(value[1],value[2],function() B:RefreshBuffCastAuras(attempt) end)
  end
end
