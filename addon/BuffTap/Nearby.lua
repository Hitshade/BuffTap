-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
-- Nearby recipient source. The ordinary buff engine remains authoritative.
local _,B=...
local A=B.API
local MAX_UNITS,ROWS=40,5
local WIDTH,HEIGHT,ROW_HEIGHT=210,134,21
local targetChoice=B.TargetBlessingChoice
-- Forever's second UnitName return is the character's surname (not a realm).
function B:NearbySurname(unit)
  local ok,_,surname=pcall(UnitName,unit)
  if ok and A.Text(surname) and surname~="" and not surname:find("[%c|]") then return surname end
end
-- Buff requests default to what helps your class: Intellect and Spirit for mana users, Might and Wisdom
-- for the classes their catalog entries target, everything else for everyone. A saved choice always wins.
local MANA_USERS={MAGE=true,WARLOCK=true,PRIEST=true,SHAMAN=true,DRUID=true,PALADIN=true,HUNTER=true}
function B:RequestUseful(def,class)
  if not def or not class then return false end
  if def.target then for _,c in ipairs(def.target) do if c==class then return true end end; return false end
  if def.key=="ai" or def.key=="spirit" then return MANA_USERS[class]==true end
  -- Situational protection (raid shadow damage) is opt-in, not an everyday request.
  if def.key=="sp" then return false end
  return true
end
function B:RequestEnabled(def)
  local saved=self.db.requestBuffs[def.key]
  if saved~=nil then return saved==true end
  return self:RequestUseful(def,A.Class("player"))
end
function B:NearbyDisplayName(entry)
  local name=entry.name
  if self.db.nearbyFullNames~=false and entry.surname then name=entry.name.." "..entry.surname end
  if self.db.nearbyShowLevel==true and entry.unit then
    local level=A.Call(UnitLevel,entry.unit)
    if A.Number(level) then name="("..(level>0 and tostring(level) or "??")..") "..name end
  end
  return name
end
function B:TargetBlessingChoice(entry)
  if A.Class("player")~="PALADIN" then return nil end
  local choice=targetChoice(self,entry)
  if choice~=nil or not entry.nearby then return choice end
  local choices={}
  -- Without class-aware blessings the arrows on the Target page order the blessings too.
  local list=self:ClassList(); if not self.db.targetClassBlessings then list=self:TargetOrder(list) end
  for _,def in ipairs(list) do
    if def.kind=="blessing" and not def.singleKey and self:NearbyBuffOffered(def) then choices[#choices+1]=def end
  end
  if not self.db.targetBlessingFallback then choices=choices[1] and {choices[1]} or {} end
  return self:PickBlessingPriority(entry,choices,true)
end
local function plateSetting()
  for _,name in ipairs({"nameplateShowFriendlyPlayers","nameplateShowFriends"}) do
    local value=A.Call(C_CVar and C_CVar.GetCVar,name)
    if value==nil then value=A.Call(GetCVar,name) end
    if value==nil then value=A.Call(C_CVar and C_CVar.GetCVarBool or GetCVarBool,name) end
    if value==true or value==1 or value=="1" then return true,name end
    if value==false or value==0 or value=="0" then return false,name end
  end
  return nil,"unavailable"
end
local function platesOn() return plateSetting()==true end
-- For the Nearby introduction: true/false and the client setting name, or nil when unknown.
function B:FriendlyPlatesState() return plateSetting() end
-- Discover and validate by nameplate GUID; the secure macro targets by exact name.
function B:NearbyCastName(action)
  if not action or A.Call(UnitGUID,action.target)~=action.targetGUID then return nil,"recipient identity changed" end
  local full=type(GetUnitName)=="function"
  local name=A.Call(full and GetUnitName or UnitName,action.target,true)
  if not A.Text(name) or name=="" or name:find("[%c%[%];/|]")
    or name:match("^%s") or name:match("%s$") then return nil,"recipient name unavailable or unsafe" end
  -- Without the full-name API, a same-named player from another realm is ambiguous.
  if not full then
    for unit,guid in pairs(self.nearbyUnits or {}) do
      if guid~=action.targetGUID and A.Call(UnitName,unit)==name then return nil,"recipient name ambiguous" end
    end
  end
  return name
end
function B:NearbyMacro(action)
  if action and not self:NearbyRecipientSafe(action.target) then return nil,self.nearbySafetyReason end
  if not action or not A.Text(action.target) or not action.target:match("^nameplate%d+$")
    or not A.Text(action.name) or not A.Public(action.rank) then return nil,"unreadable cast text" end
  local recipient,nameError=self:NearbyCastName(action)
  if not recipient then return nil,nameError end
  local rank=action.rank or ""
  local text=action.name..(rank~="" and ("("..rank..")") or "")
  if text:find("[%c%[%];/|]") then return nil,"unsafe cast text" end
  local def=self:FindBuff(action.key)
  if not def then return nil,"buff unavailable" end
  if rank=="" and #self:Candidates(def)>1 then return nil,"exact rank text unavailable" end
  local resolver=C_Spell and C_Spell.GetSpellIDForSpellIdentifier
  if type(resolver)=="function" then
    local id=A.Call(resolver,text)
    if not A.Number(id) or id~=action.id then return nil,"exact rank text not verified" end
  end
  local exists=A.Call(UnitExists,"target")
  if type(exists)~="boolean" then return nil,"current target unreadable" end
  local same=false
  if exists then same=A.Call(UnitIsUnit,action.target,"target") end
  if type(same)~="boolean" then return nil,"current target identity unreadable" end
  local cast="/cast [help,nodead] "..text
  if same then return #cast<=255 and cast or nil end
  local macro="/cleartarget\n/targetexact "..recipient.."\n"..cast
    ..(exists and "\n/targetlasttarget" or "\n/cleartarget")
  if #macro>255 then return nil,"cast text too long" end
  return macro
end
function B:PrepareNearbyCast(action)
  local macro,why=self:NearbyMacro(action)
  self.nearbyCastError=why
  if not macro then return false end
  action.secureType="macro"; action.macroText=macro
  return true
end
-- A second click can arrive before the game finishes reporting the first
-- target switch. Keep the unexpired GUIDs without extending an older click.
function B:QuietNearbyTargets(action)
  self:RememberCleanseBeforeNearby()
  local now=GetTime()
  local cast=self.nearbyQuietCast
  local targets=cast and cast.targets or {}
  for guid,untilTime in pairs(targets) do if untilTime<=now then targets[guid]=nil end end
  local previous=A.Call(UnitGUID,"target")
  if A.Text(previous) then targets[previous]=now+5 end
  if A.Text(action.targetGUID) then targets[action.targetGUID]=now+5 end
  local exact=action.macroText and action.macroText:find("/targetexact ",1,true)
  -- More than one targetexact can be in flight. A delayed target event
  -- must not inherit another recipient's timeout or lose its provenance.
  local temporary=cast and cast.temporary or {}
  for guid,record in pairs(temporary) do
    if record.expires<=now then temporary[guid]=nil end
  end
  if exact and A.Text(action.targetGUID) then
    temporary[action.targetGUID]={expires=now+2}
  end
  self.nearbyQuietCast={targets=targets,recipient=action.targetGUID,previous=previous,untilTime=now+5,
    temporary=temporary}
  if self.NoteNearbyCardCast then self:NoteNearbyCardCast(action) end
end
-- A macro briefly selects its recipient. That target is not a manual choice.
-- Re-evaluate promptly if the game did not restore the original target.
function B:NearbyTemporaryTarget()
  local cast=self.nearbyQuietCast
  if not cast or not cast.temporary or not next(cast.temporary) then return false end
  if GetTime()>=cast.untilTime then cast.temporary=nil; return false end
  local guid=A.Call(UnitGUID,"target")
  local record=A.Text(guid) and cast.temporary[guid]
  if not record then return false end
  local now=GetTime()
  if record.expires<=now then cast.temporary[guid]=nil; return false end
  -- Start settling when the client first exposes this recipient. Repeated
  -- scans cannot extend it. A retained target becomes ordinary again.
  if not record.seen then record.seen=true; record.expires=now+.5 end
  local left=record.expires-now
  self:ConsiderWake(left)
  return true
end
function B:NoteNearbyClick(action)
  self.nearbyClickAt=GetTime(); self.nearbyClickError=nil
  self.nearbyCastAttempt=action and {id=action.id,unit=action.target,guid=action.targetGUID,at=GetTime()} or nil
  self:NoteNearbyResult(action)
  if action then
    self.buffCastAttempt={id=action.id,unit=action.target,guid=action.targetGUID,at=GetTime(),nearbyBlessingKey=self:NearbyBlessingAttemptKey(action),db=self.db,playerGUID=A.Call(UnitGUID,"player")}
    self.buffAuraFresh={unit=action.target,guid=action.targetGUID,untilTime=GetTime()+3}
    -- Covers the two early target retries and the bounded late retry chain.
    self:QuietNearbyTargets(action)
  end
  local castName=action and self:NearbyCastName(action)
  if castName then self:RememberReportName(castName) end
  self.nearbyLastClick=action and (tostring(action.id).." -> "..action.target.." ("..(castName or "name unavailable")..")") or "cancelled: evidence changed"
end
-- Cast result on the Nearby row (optional): green "done" or red with the game's reason for about
-- the global cooldown, then the row clears or comes back. Only a cast on that player in the next 2 seconds counts.
local GCD=1.5
-- Use the public short cooldown's absolute end, without display floors or an
-- invented 1.5-second cooldown when the timing is unavailable.
local function gcdEnds(id,at)
  local now=GetTime()
  local start,duration
  local info=A.Call(C_Spell and C_Spell.GetSpellCooldown,id)
  if type(info)=="table" then start,duration=info.startTime,info.duration
  else start,duration=A.Call(GetSpellCooldown,id) end
  if A.Number(start) and A.Number(duration) and duration>0 and duration<=GCD+.05 and start+duration>now then
    return start+duration
  end
  return now
end
-- Nearby casts use a target/restore macro. Do not repeatedly execute it during
-- an active cooldown; a later physical press can cast once ready. No timer casts.
function B:NearbyClickWaiting(action,ownPress)
  local now=GetTime()
  local attempt=self.nearbyCastAttempt
  if attempt and attempt~=ownPress and now==attempt.at then return true end -- duplicate input in the same frame only
  if not action or not A.Number(action.id) then return false end
  local cd=A.Call(C_Spell and C_Spell.GetSpellCooldown,action.id)
  if type(cd)~='table' then return false end -- the normal validator rejects unknown data
  local timing=A.Number(cd.startTime) and A.Number(cd.duration)
  -- Some cooldown flags omit the GCD. Public future timing must still block
  -- target/restore macros, which cannot safely queue across target changes.
  local active=(A.Public(cd.isActive) and cd.isActive==true)
    or (timing and cd.duration>0 and cd.startTime+cd.duration>now)
  if active then
    if timing then self:ConsiderWake(cd.startTime+cd.duration-now) end
    return true
  end
  return false
end
function B:NoteNearbyResult(action)
  self.nearbyResult=nil; self:CancelTimer("nearby-result"); self:CancelTimer("nearby-result-fail")
  if not action or self.db.nearbyCastResult==false or not A.Text(action.targetGUID) then return end
  local cleanse=action.source=="cleanse"
  local spell=action.spellName or A.Call(GetSpellInfo,action.id)
  local label=cleanse and action.debuffName or tostring(action.name or spell or ""):gsub("%s*%(.-%)$","")
  self.nearbyResult={guid=action.targetGUID,id=action.id,spell=spell,label=label,cleanse=cleanse,action=action,at=GetTime(),state="pending"}
  self:StartTimer("nearby-result",2,function()
    local r=B.nearbyResult
    if r and r.state=="pending" then B.nearbyResult=nil; if not A.Combat() then B:UpdateNearbyWindow() end end
  end)
end
function B:SetNearbyResult(state,reason)
  local r=self.nearbyResult
  if not r or (r.state~="pending" and not (state=='ok' and r.state=='fail')) or GetTime()-r.at>2 then return end
  r.state=state; r.reason=reason; r.untilTime=state=="ok" and gcdEnds(r.id,r.at) or GetTime()+GCD
  if state=='fail' then self.nearbyCastAttempt=nil end
  -- A buff you gave counts for Return the favor: their reply is not a new favor, and theirs is returned.
  if state=="ok" and A.Text(r.guid) then
    self.favorGiven=self.favorGiven or {}; self.favorGiven[r.guid]=GetTime()
    if self.favors then self.favors[r.guid]=nil end
  end
  self:CancelTimer("nearby-result")
  self:StartTimer("nearby-result",math.max(0,r.untilTime-GetTime()),function()
    B.nearbyResult=nil; B.nearbySnapshot=nil; if not A.Combat() then B:UpdateNearbyWindow() end
  end)
  if not A.Combat() and self.nearbyFrame then self:UpdateNearbyWindow() end
end
-- While a cast is pending or its result shows, the list holds still so the row doesn't move.
function B:NearbyResultActive()
  local r=self.nearbyResult
  if not r or self.db.nearbyCastResult==false then return false end
  if r.state=="pending" then return GetTime()-r.at<2 end
  return r.untilTime~=nil and GetTime()<r.untilTime
end
function B:NearbyResultFor(guid)
  local r=self.nearbyResult
  if r and r.state~="pending" and r.guid==guid and r.untilTime and GetTime()<r.untilTime and self.db.nearbyCastResult~=false then return r end
end
function B:NearbyResultSpell(spellID,allowFailed)
  local r=self.nearbyResult
  if not r or (r.state~="pending" and not (allowFailed and r.state=='fail')) or not A.Number(spellID)
    or GetTime()-r.at>2 or not r.action or not A.Text(r.guid) or A.Call(UnitGUID,r.action.target)~=r.guid then return false end
  return spellID==r.id
end
local function safeSetFont(fs,path,size,flags)
  local ok,applied=pcall(fs.SetFont,fs,path,size,flags or "")
  if not ok or applied==false then
    local fb=B:GameplayFontPath()
    local ok2,applied2=pcall(fs.SetFont,fs,fb,size,flags or "")
    if (not ok2 or applied2==false) and STANDARD_TEXT_FONT and fb~=STANDARD_TEXT_FONT then
      pcall(fs.SetFont,fs,STANDARD_TEXT_FONT,size,flags or "")
    end
  end
end
-- Fit the result text to the row: full text, shorter text, a smaller size, then a trailing "...".
local function fitText(fs,avail,list,path,size,flags)
  for _,s in ipairs({size,math.max(8,size-1),math.max(8,size-2)}) do
    safeSetFont(fs,path,s,flags)
    for _,t in ipairs(list) do
      fs:SetText(t); local w=fs:GetStringWidth()
      if not A.Number(w) or w<=avail then return t end
    end
  end
  local t=list[#list]
  while #t>1 do
    t=t:gsub("[%z\1-\127\194-\244][\128-\191]*$","")
    fs:SetText(t.."..."); local w=fs:GetStringWidth()
    if not A.Number(w) or w<=avail then return t.."..." end
  end
  return fs:GetText()
end
B.NearbyFitText=fitText
-- The row's own name, class icon, buff icons and tags hide while a result shows, so nothing
-- draws through the result whatever the frame layering.
local function rowParts(row)
  local parts={row.name,row.classIcon,row.classEdge,row.idle,row.cleanseTint,row.cleanseBar,row.marker,row.rail,row.tint}
  for _,group in ipairs({row.icons,row.iconEdges,row.tags}) do for _,part in ipairs(group or {}) do parts[#parts+1]=part end end
  return parts
end
local function dimRow(row,hidden)
  if not hidden and not row.resultHidden then return end
  row.resultHidden=hidden
  for _,part in ipairs(rowParts(row)) do if part and part.SetAlpha then part:SetAlpha(hidden and 0 or (type(rawget(part,"baseAlpha"))=="number" and part.baseAlpha or 1)) end end
end
-- A right-anchored shade drains away to reveal the confirmation left to right.
-- This updates only the short-lived visual, never selection or secure payloads.
local function updateResultSweep(swipe)
  local remaining=(swipe.untilTime-GetTime())/swipe.duration
  swipe:SetValue(math.max(0,math.min(1,remaining)))
  if remaining<=0 then swipe:Hide() end
end
function B:ShowNearbyRowResult(row,r)
  local o=row.result
  if not r then if o then o:Hide() end; dimRow(row,false); return end
  if not o then
    o=CreateFrame("Frame",nil,row); o:SetAllPoints(); o:SetFrameLevel((row:GetFrameLevel() or 1)+5)
    if o.EnableMouse then o:EnableMouse(false) end
    o.bg=o:CreateTexture(nil,"BACKGROUND"); o.bg:SetAllPoints()
    o.bar=o:CreateTexture(nil,"BORDER"); o.bar:SetPoint("TOPLEFT",0,0); o.bar:SetPoint("BOTTOMLEFT",0,0); o.bar:SetWidth(2)
    o.mark=o:CreateTexture(nil,"ARTWORK"); o.mark:SetSize(14,14); o.mark:SetPoint("LEFT",6,0)
    o.text=o:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); o.text:SetPoint("LEFT",o.mark,"RIGHT",5,0)
    o.text:SetJustifyH("LEFT"); o.text:SetWordWrap(false); o.text:SetShadowColor(0,0,0,.95); o.text:SetShadowOffset(1,-1)
    local created,swipe=pcall(CreateFrame,'StatusBar',nil,o)
    if created and swipe then
      o.gcdSwipe=swipe; swipe:SetAllPoints(o); swipe:EnableMouse(false)
      swipe:SetOrientation('HORIZONTAL'); swipe:SetReverseFill(true)
      swipe:SetStatusBarTexture('Interface\\Buttons\\WHITE8X8')
      swipe:SetStatusBarColor(0,0,0,.22); swipe:SetMinMaxValues(0,1)
      swipe:SetScript('OnHide',function(s) s:SetScript('OnUpdate',nil) end)
      swipe:Hide()
    end
    o:SetScript('OnHide',function(s) if s.gcdSwipe then s.gcdSwipe:Hide() end end)
    row.result=o
  end
  local ok=r.state=="ok"; local c=ok and {.27,.78,.43} or {.90,.31,.27}
  if o.gcdSwipe then
    if ok and A.Number(r.untilTime) and r.untilTime>r.at and r.untilTime>GetTime() then
      o.gcdSwipe.untilTime=r.untilTime; o.gcdSwipe.duration=r.untilTime-r.at
      o.gcdSwipe:Show(); o.gcdSwipe:SetScript('OnUpdate',updateResultSweep); updateResultSweep(o.gcdSwipe)
    else o.gcdSwipe:Hide() end
  end
  o.bg:SetColorTexture(c[1]*.18+.07,c[2]*.18+.07,c[3]*.18+.07,1); o.bar:SetColorTexture(c[1],c[2],c[3],1)
  o.mark:SetTexture(ok and "Interface\\RaidFrame\\ReadyCheck-Ready" or "Interface\\RaidFrame\\ReadyCheck-NotReady")
  local list
  if ok and r.cleanse then list={self:Text("Cleansed: %s",r.label),self:Text("Cleansed")}
  elseif ok then list={self:Text("%s: done",r.label),r.label}
  else
    local reason=A.Text(r.reason) and r.reason:gsub("[%.。]+$","") or nil
    list=reason and {self:Text("Failed: %s",reason),reason} or {self:Text("Failed")}
  end
  local path,size,flags=row.name:GetFont()
  if not path then path,size,flags=B:GameplayFontPath(),11,"" end
  local width=row:GetWidth(); if not A.Number(width) then width=WIDTH end
  local avail=math.max(40,width-6-14-5-6)
  o.text:SetWidth(avail); fitText(o.text,avail,list,path,size or 11,flags or "")
  o:SetFrameLevel((row:GetFrameLevel() or 1)+5)
  dimRow(row,true); o:Show()
end
-- While Nearby is paused (stealthed, mounted, resting), the first row is pinned to say so, in the
-- same style as the cast results. The rows below keep listing players for invites.
local PAUSE_TEXT={combat="Paused: in combat",stealthed="Paused: stealthed",mounted="Paused: mounted",resting="Paused: resting",mana="Paused: saving mana",manaLow="Not enough mana to buff."}
function B:NearbyPauseRowText(reason,browsing)
  local text=self:Text(PAUSE_TEXT[reason] or "Paused")
  if browsing then text=text..(text:sub(-1)=="." and " " or ". ")..self:Text("Invites still work.") end
  return text
end
function B:ShowNearbyPauseRow(f,reason,browsing)
  local o=f.pauseRow
  if not reason then if o then o:Hide() end; return end
  local row=f.rows[1]
  if not o then
    o=CreateFrame("Frame",nil,row:GetParent()); o:SetPoint("TOPLEFT",row,"TOPLEFT"); o:SetPoint("BOTTOMRIGHT",row,"BOTTOMRIGHT")
    if o.EnableMouse then o:EnableMouse(false) end
    o.bg=o:CreateTexture(nil,"BACKGROUND"); o.bg:SetAllPoints(); o.bg:SetColorTexture(.30,.27,.17,.92)
    o.bar=o:CreateTexture(nil,"BORDER"); o.bar:SetPoint("TOPLEFT",0,0); o.bar:SetPoint("BOTTOMLEFT",0,0); o.bar:SetWidth(2); o.bar:SetColorTexture(1,.75,.24,1)
    o.text=o:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); o.text:SetPoint("LEFT",8,0); o.text:SetPoint("RIGHT",-4,0)
    o.text:SetJustifyH("LEFT"); o.text:SetWordWrap(false); o.text:SetTextColor(1,.84,.47); o.text:SetShadowColor(0,0,0,.95); o.text:SetShadowOffset(1,-1)
    f.pauseRow=o
  end
  local path,size,flags=row.name:GetFont()
  if path then safeSetFont(o.text,path,size or 11,flags or "") end
  o:SetFrameLevel((row:GetFrameLevel() or 1)+6)
  local hidden=self.db.quietStatusText==true
  o.bg:SetShown(not hidden); o.bar:SetShown(not hidden); o.text:SetShown(not hidden)
  o:EnableMouse(hidden)
  o:SetScript("OnEnter",function() if hidden and GameTooltip then GameTooltip:SetOwner(o,"ANCHOR_RIGHT"); GameTooltip:SetText(B:NearbyPauseRowText(reason,browsing)); GameTooltip:Show() end end)
  o:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  o.reason=reason; o.text:SetText(self:NearbyPauseRowText(reason,browsing)); o:Show()
end
-- Names that appear in diagnostics text, so "Hide player names" can hide them later. Kept small.
function B:RememberReportName(name)
  if not A.Text(name) then return end
  self.reportNames=self.reportNames or {}
  if not self.reportNames[name] then
    local n=0; for _ in pairs(self.reportNames) do n=n+1 end
    if n>=50 then self.reportNames={} end
    self.reportNames[name]=true
  end
end
function B:ReminderSoundAllowed(action)
  if action and action.nearby then return false end
  local cast=self.nearbyQuietCast
  if not cast then return true end
  if GetTime()>=cast.untilTime then self.nearbyQuietCast=nil; return true end
  if action and (action.quickTarget or action.source=="cleanse") and action.target=="target" and A.Text(action.targetGUID)
    and (action.targetGUID==cast.recipient or action.targetGUID==cast.previous
      or (cast.targets and (cast.targets[action.targetGUID] or 0)>GetTime())) then return false end
  return true
end
function B:NearbyCastSucceeded(unit,id,castGUID)
  local attempt=self.nearbyCastAttempt
  if unit=='player' and A.Number(id) and attempt and id==attempt.id and GetTime()-attempt.at<2
    and A.Text(attempt.guid) and A.Call(UnitGUID,attempt.unit)==attempt.guid then
    self.favorGiven=self.favorGiven or {}; self.favorGiven[attempt.guid]=GetTime()
    if self.favors then self.favors[attempt.guid]=nil end
    self.nearbyCastUntil=gcdEnds(id,attempt.at); self.nearbyCastAttempt=nil
    self:StartTimer('nearby-cast-ready',math.max(0,self.nearbyCastUntil-GetTime()),function()
      B.nearbyCastUntil=nil; B.nearbySnapshot=nil; B.nearbyNeedCache={}; B:RequestRefresh('nearby cooldown ready',0)
      if not A.Combat() and B.nearbyFrame then B:UpdateNearbyWindow() end
    end)
  end
  self:BuffCastSucceeded(unit,id,castGUID)
end
local function nextAction(entry,readyOnly)
  if not entry then return end
  for _,action in ipairs(entry.actions) do if action.ready then return action end end
  if not readyOnly then return entry.actions[1] end
end
-- Group members' GUIDs, built once per frame: Nearby asks this several times per player per update.
local groupGuids,groupGuidsAt,groupGuidsUnsure={},-1,false
local function groupGuidSet()
  local now=GetTime()
  if groupGuidsAt==now then return groupGuids,groupGuidsUnsure end
  wipe(groupGuids); groupGuidsUnsure=false; groupGuidsAt=now
  local raid=A.Call(IsInRaid)==true
  local count=A.Call(raid and GetNumGroupMembers or GetNumSubgroupMembers)
  if not A.Number(count) then groupGuidsUnsure=true; return groupGuids,true end
  for i=1,math.min(count,raid and 40 or 4) do
    local member=A.Call(UnitGUID,(raid and "raid" or "party")..i)
    if A.Text(member) then groupGuids[member]=true else groupGuidsUnsure=true end
  end
  return groupGuids,groupGuidsUnsure
end
function B:NearbyGroupMember(unit)
  if A.Call(UnitIsUnit,unit,"player")==true then return true end
  if A.Call(UnitInParty,unit)==true or A.Number(A.Call(UnitInRaid,unit)) then return true end
  local set,unsure=groupGuidSet()
  local guid=A.Call(UnitGUID,unit)
  if not A.Text(guid) then return true end
  if set[guid] then return true end
  -- An unreadable roster entry could be this player: treat as group (safe side), as before.
  return unsure
end
function B:NearbyRecipientSafe(unit,explicit)
  local fighting=A.Call(UnitAffectingCombat,unit)
  -- Only an explicit, non-macro target can opt into helping a fighting player.
  if fighting~=false and not (explicit and unit=="target" and fighting==true and not self:NearbyTemporaryTarget()) then
    self.nearbySafetyReason="Recipient in combat or combat state unavailable"
    self:AddDiag("Nearby protection -> "..tostring(unit)..": "..self.nearbySafetyReason)
    return false,self.nearbySafetyReason
  end
  -- Same rule as group and target buffing: only while you are unflagged (or your flag is running out).
  -- On PvP realms everyone in a contested zone is flagged, and buffing them changes nothing for you.
  local inside,kind=false,nil
  pcall(function() inside,kind=IsInInstance() end)
  local strict=self.db.pvpProtection==true and A.Public(inside) and A.Public(kind) and inside==true and (kind=="pvp" or kind=="arena")
  if strict or self:PvPGuardActive() then
    local pvp,ffa=A.Call(UnitIsPVP,unit),A.Call(UnitIsPVPFreeForAll,unit)
    if pvp~=false or ffa~=false then
      self.pvpBlocked=true
      self.nearbySafetyReason="Recipient PvP flagged or flag state unavailable"
      self:AddDiag("Nearby protection -> "..tostring(unit)..": "..self.nearbySafetyReason)
      return false,self.nearbySafetyReason
    end
  end
  return true
end
function B:NearbyEntry(unit,checkOnly)
  if not self:NearbyRunning() or self.db.nearbyBuffing==false or not platesOn() or A.Combat() then return nil end
  if not A.Text(unit) or not unit:match("^nameplate%d+$") then return nil end
  if self:Stealthed() then return nil end
  local guid=A.Call(UnitGUID,unit)
  if not self.nearbyUnits or self.nearbyUnits[unit]~=guid then return nil end
  if self:NearbyGroupMember(unit) or not self:NearbyRecipientSafe(unit) then return nil end
  -- A manual selection has its own Target rules. Never duplicate it as a passerby.
  if self.db.friendlyTarget and A.Call(UnitIsUnit,unit,"target")==true then return nil end
  return self:FriendlyTargetEntry(unit,true,checkOnly)
end
local function fits(def,class)
  if (def.key=="ai" or def.key=="spirit") and (class=="WARRIOR" or class=="ROGUE") then return false end
  if not def.target then return true end
  for _,c in ipairs(def.target) do if c==class then return true end end
  return false
end
-- Compare preferences without allocating a new signature every scan. The copy
-- changes only when preferences do; it is never written to SavedVariables.
local NEARBY_NEED_KEYS={"buffs","priorities","seconds","buffSeconds","buffCharges","salvationVersion","soloGroupVersion","group","smartGroup","targetSeconds","targetBuffs","nearbyBuffs","targetPriorities","targetBuffSeconds","targetClasses","targetClassBlessings","targetBlessingFallback","targetBlessingClasses","targetBlessingPriorities","blessingSelf","blessingSaved","situationSettings","groupContextSettings"}
local function sameSettings(current,previous,depth)
  if type(current)~="table" or type(previous)~="table" then return current==previous end
  if depth>8 then return false end
  for key,value in pairs(current) do if not sameSettings(value,previous[key],depth+1) then return false end end
  for key in pairs(previous) do if current[key]==nil then return false end end
  return true
end
local function sameNeedSettings(db,previous)
  if type(db)~="table" or type(previous)~="table" then return false end
  if db.nearbyHoldShort~=previous.nearbyHoldShort then return false end
  for _,key in ipairs(NEARBY_NEED_KEYS) do
    if not sameSettings(rawget(db,key),previous[key],1) then return false end
  end
  return true
end
local function copySettings(current,seen)
  if type(current)~="table" then return current end
  if seen[current] then return seen[current] end
  local out={}; seen[current]=out
  for key,value in pairs(current) do out[key]=copySettings(value,seen) end
  return out
end
local function copyNeedSettings(db)
  local out,seen={nearbyHoldShort=db.nearbyHoldShort},{}
  for _,key in ipairs(NEARBY_NEED_KEYS) do out[key]=copySettings(rawget(db,key),seen) end
  return out
end
function B:CheckNearbyNeedSettings()
  if self.nearbyNeedSettingsChecked then return end
  if self.nearbyNeedBook~=self.resolveCache or not sameNeedSettings(self.db,self.nearbyNeedSettings) then
    self.nearbyNeedCache={}; self.nearbyNeedSettings=copyNeedSettings(self.db)
    self.nearbyNeedBook=self.resolveCache
  end
  if self.classListPassActive then self.nearbyNeedSettingsChecked=true end
end
function B:NearbyNeeds(entry,list)
  self:CheckNearbyNeedSettings()
  self.nearbyNeedCache=self.nearbyNeedCache or {}
  local now=GetTime()
  local guid,level=A.Call(UnitGUID,entry.unit),A.Call(UnitLevel,entry.unit)
  local favor=self:FavorActive(guid); entry.favor=favor or nil
  local auras=self:GetAuras(entry.unit,false,true)
  local reusable=auras and not auras.incomplete and not auras.timingRestricted
    and A.Text(guid) and A.Number(level) and level>0 and not self.captureDiagnostics
    and not self.bookIssue and not self.bookDirty
    and (not self.helperDismissed or not next(self.helperDismissed))
    and (not self.castRetry or not next(self.castRetry))
    and A.Call(UnitIsConnected,entry.unit)==true
    and (type(UnitIsVisible)~="function" or A.Call(UnitIsVisible,entry.unit)==true)
  local cached=self.nearbyNeedCache[entry.unit]
  if reusable and cached and cached.guid==guid and cached.class==entry.class and cached.level==level
    and cached.auras==auras and cached.favor==favor and cached.upgrades==self.db.nearbyRankUpgrades and now<cached.untilTime then
    if cached.wakeAt then self:ConsiderWake(cached.wakeAt-now) end
    return cached.needs
  end
  local priorWake=self.nextWakeDelay; self.nextWakeDelay=nil
  local needs={}
  entry.targetBlessingChoice=self:TargetBlessingChoice(entry)
  local selected=self.db.targetClassBlessings and self.db.targetBlessingClasses[entry.class]
  local explicit=selected and selected~="skip"
  local scans,errors={},{}
  local holdShort=self:NearbyHoldsShort()
  for _,def in ipairs(list) do
    if self:NearbyBuffOffered(def) and not def.singleKey and not (holdShort and def.short)
      and (def.kind=="single" or def.kind=="blessing") and self:Supported(def)
      and (explicit and def.kind=="blessing" or (def.kind=="blessing" and fits(def,entry.class)) or (def.kind~="blessing" and self:TargetClassAllowed(def,entry.class,true))) then
      -- Favor: refresh once a quarter of their buff is gone.
      self.favorScan=favor or nil
      self.nearbyRankUpgradeScan=true
      -- Need is about the recipient's buffs; a retry delay is applied afterwards in NearbyActions.
      self.castRetryNeedScan=true
      local ok,missing=pcall(self.ScanMissing,self,def,{entry},scans,errors,favor and 86400 or self:TargetRebuffSeconds(def))
      self.castRetryNeedScan=nil
      self.favorScan=nil
      self.nearbyRankUpgradeScan=nil
      if not ok then error(missing,0) end
      if missing[1] then needs[#needs+1]=missing[1] end
    end
  end
  local wake=self.nextWakeDelay
  if priorWake then self:ConsiderWake(priorWake) end
  if reusable and not self.ownershipUnavailable and not self.buffDataUnavailable and not self.dataPending then
    self.nearbyNeedCache[entry.unit]={guid=guid,class=entry.class,level=level,auras=auras,needs=needs,favor=favor,upgrades=self.db.nearbyRankUpgrades,
      untilTime=now+math.min(.5,wake or .5),wakeAt=wake and now+wake}
  else self.nearbyNeedCache[entry.unit]=nil end
  return needs
end
function B:NearbyActions(entry)
  local actions,deferred={},{}
  local list=self:ClassList()
  self.blessingClassList=list
  for _,need in ipairs(self:NearbyNeeds(entry,self:TargetOrder(list))) do
    local action=need.action
    action.quickTarget=true; action.nearby=true
    action.needState=need.reason; action.remaining=need.remaining; action.threshold=need.threshold
    action.reason="nearby player: "..need.reason
    -- Cached need decisions never bypass fresh recipient/range/power checks.
    local valid,why=self:Validate(action)
    if why=="not enough mana" then self.nearbyManaBlocked=true end
    action.ready=valid==true
    action.waiting=not valid and why=="cooldown / global cooldown"
    -- 1.30.15: after a range or line-of-sight failure the player stays listed (lower down) while their
    -- nameplate is still here and everything else checks out. Never ready: only a row click retries.
    action.deferred=nil
    if not valid and why=="recipient temporarily skipped after cast failure" and self.CastRetryKey
      and self.nearbyUnits and self.nearbyUnits[entry.unit]==action.targetGUID and A.Call(UnitGUID,entry.unit)==action.targetGUID then
      local previousBypass=self.castRetryBypass
      self.castRetryBypass=self:CastRetryKey(action)
      local ok,wouldBe=pcall(function() return self:Validate(action)==true and not self:HelperSuppressed(action) end)
      self.castRetryBypass=previousBypass
      if not ok then error(wouldBe,0) end
      if wouldBe and self:PrepareNearbyCast(action) and #deferred<4 then
        action.deferred=true; action.selectedAt=GetTime(); deferred[#deferred+1]=action
      end
    end
    self.nearbyProbes=self.nearbyProbes or {}
    local probeKey=entry.unit..":"..tostring(action.id)
    local range=self:SpellRange(action)
    self.nearbyProbes[probeKey]={action=action,range=range==nil and "unknown" or range}
    if not self:HelperSuppressed(action) and (valid or action.waiting) and self:PrepareNearbyCast(action) then
      action.selectedAt=GetTime(); actions[#actions+1]=action
      if #actions==4 then break end
    end
  end
  for _,action in ipairs(deferred) do if #actions<4 then actions[#actions+1]=action end end
  return actions
end
local invalidateAura=B.InvalidateAura
function B:InvalidateAura(unit)
  if self.nearbyNeedCache then
    if unit then self.nearbyNeedCache[unit]=nil else self.nearbyNeedCache={} end
  end
  return invalidateAura(self,unit)
end
-- Only transfer friendly passersby. Group members keep their assignments,
-- and a paused, disabled or invitations-only list must never swallow Target.
function B:RouteTargetToNearby()
  return self.db and self.db.enabled and self.db.friendlyTarget and self:NearbyRunning()
    and self.db.nearbyBuffing~=false and not A.Combat() and not self:NearbyPauseReason()
    and not self:NearbyGroupMember("target")
end
function B:SelectedNearbyEntry()
  if not self:RouteTargetToNearby() then return end
  local quick=self:FriendlyTargetEntry()
  if not quick or not self:NearbyRecipientSafe("target",true) then return end
  local guid,name=A.Call(UnitGUID,"target"),A.Call(UnitName,"target")
  if not A.Text(guid) or not A.Text(name) then return end
  local list,err=self:ClassList()
  if err then return end
  self.blessingClassList=list
  local actions={}
  self.nearbyProbes=self.nearbyProbes or {}
  self:SelectFriendlyTarget(quick,list,nil,false,{},{},actions)
  if #actions>0 then
    return {unit="target",guid=guid,name=name,surname=self:NearbySurname("target"),class=quick.class,
      actions=actions,order=-1,selectedTarget=true}
  end
end
function B:NearbyCandidates(force)
  if not force and self.nearbySnapshot then return self.nearbySnapshot end
  local out,seen={},{}
  self.nearbyProbes={}; self.nearbyCastError=nil; self.nearbySafetyReason=nil; self.nearbyManaBlocked=nil
  if not self.db or not self.db.enabled or not self.db.nearbyEnabled
    or A.Combat() or self:NearbyPauseReason() or A.Call(UnitIsDeadOrGhost,"player")~=false then return out end
  local target=self:SelectedNearbyEntry()
  if target then out[1]=target; seen[target.guid]=true end
  for unit,guid in pairs(platesOn() and self.nearbyUnits or {}) do
    local entry=self:NearbyEntry(unit)
    if entry and A.Text(guid) and not seen[guid] then
      seen[guid]=true
      local actions=self:NearbyActions(entry)
      local name=A.Call(UnitName,unit)
      if #actions>0 and A.Text(name) then
        out[#out+1]={unit=unit,guid=guid,name=name,surname=B:NearbySurname(unit),class=entry.class,actions=actions,order=self.nearbyOrder[guid] or 0,favor=entry.favor,
          social=self.NearbySocialKind and self:NearbySocialKind(unit,guid) or nil}
      end
    end
  end
  -- Players who need a cleanse come first, then anyone whose favor you can return.
  table.sort(out,function(a,b)
    local ad,bd=a.actions[1].deferred==true,b.actions[1].deferred==true
    if ad~=bd then return bd end
    local ac,bc=a.actions[1].source=="cleanse",b.actions[1].source=="cleanse"
    if ac~=bc then return ac end
    if a.selectedTarget~=b.selectedTarget then return a.selectedTarget==true end
    local af,bf=a.favor==true,b.favor==true
    if af~=bf then return af end
    -- Then friends and guild members.
    local as,bs=a.social~=nil,b.social~=nil
    if as~=bs then return as end
    if a.order==b.order then return a.guid<b.guid end return a.order<b.order
  end)
  self.nearbySnapshot=out
  return out
end
function B:NearbyGroupActions(unit)
  if self.db.nearbyBuffing==false or not self:GroupPreference("group") or self:NearbyPauseReason() or not self:NearbyRecipientSafe(unit) then return {} end
  local entry
  local guid=A.Call(UnitGUID,unit)
  for _,member in ipairs(self:Roster()) do
    if member.unit~="player" and A.Call(UnitGUID,member.unit)==guid then entry=member; break end
  end
  if not entry then return {} end
  local actions,scans,errors={},{},{}
  local plan=self:BlessingAssignmentsActive()
  local blessingOwned=false
  -- Blessings of group members follow the Groups page, everything else the Target page.
  local list=self:ClassList(); if A.Class("player")~="PALADIN" then list=self:TargetOrder(list) end
  for _,def in ipairs(list) do
    if not def.singleKey and (def.kind=="blessing" or def.kind=="single" and self:NearbyBuffAllowed(def))
      and (self:Enabled(def) or (plan and def.kind=="blessing")) and self:Supported(def)
      and ((plan and def.kind=="blessing" and self:BlessingGroupAllowed(entry)) or self:GroupSelected(def,entry.group))
      and self:RecipientAllowed(def,entry)
      and not (def.kind=="blessing" and self.db.blessingPartyExcluded and self:BlessingContext()=="Party")
      and not (def.kind=="blessing" and blessingOwned) then
      local missing=self:ScanMissing(def,{entry},scans,errors)
      if missing[1] then
        local need=missing[1]; local action=need.action
        action.blessingAssigned=plan and def.kind=="blessing" or nil
        if not (self.HelperSuppressed and self:HelperSuppressed(action)) then
          local valid,why=self:Validate(action)
          if why=="not enough mana" then self.nearbyManaBlocked=true end
          action.ready=valid==true; action.waiting=why=="cooldown / global cooldown"
          if valid or action.waiting then
            action.nearbyGroup=true; action.needState=need.reason; action.remaining=need.remaining; action.threshold=need.threshold
            if self:NearbyBuffAllowed(def) then actions[#actions+1]=action end
            if def.kind=="blessing" then blessingOwned=true end
          end
        elseif def.kind=="blessing" then
          blessingOwned=true
        end
      elseif def.kind=="blessing" and scans[entry.unit] then
        local current=self:Resolve(def,entry.unit)
        if current and not self:Missing(def,current,scans[entry.unit]) then blessingOwned=true end
      end
      if #actions==4 then break end
    end
  end
  return actions
end
-- The display can retain players without turning them into eligible buff targets.
-- Status marker for a stranger: blacklisted, or PvP flagged while you are not (buffing them
-- would flag you). An unreadable flag only matters while PvP protection is on.
function B:NearbyMarker(unit)
  if self.BlockReason and self:BlockReason(unit) then return "blocked" end
  if A.Call(UnitIsPVP,"player")==true and A.Call(IsPVPTimerRunning)==false then return nil end
  local pvp,ffa=A.Call(UnitIsPVP,unit),A.Call(UnitIsPVPFreeForAll,unit)
  if pvp==true or ffa==true then return "pvp" end
  if self.db.pvpProtection==true and (pvp==nil or ffa==nil) then return "pvp-unknown" end
end
-- Friend (character or Battle.net) or member of your guild. Information only: it changes nothing about buffing.
-- The kind is known whether or not the name tags are shown (the alert works without them).
function B:NearbySocialKind(unit,guid)
  if A.Text(guid) then
    if C_FriendList and A.Call(C_FriendList.IsFriend,guid)==true then return "friend" end
    if C_BattleNet and type(A.Call(C_BattleNet.GetAccountInfoByGUID,guid))=="table" then return "friend" end
  end
  if type(UnitIsInMyGuild)=="function" then
    if A.Call(UnitIsInMyGuild,unit)==true then return "guild" end
  else
    local mine,theirs=A.Call(GetGuildInfo,"player"),A.Call(GetGuildInfo,unit)
    if A.Text(mine) and mine~="" and mine==theirs then return "guild" end
  end
end
-- Name-field tags, right-aligned next to the buff column: {texture, r, g, b, alpha}.
local MARKERS={target={"NavTarget",1,.82,.25,1},pvp={"UIPvPFlag",.9,.36,.32,1},["pvp-unknown"]={"UIPvPFlag",.6,.6,.6,.55},blocked={"NavBlacklist",.95,.25,.22,1},
  friend={"UIFriend",.42,.72,1,1},guild={"UIGuild",.35,.9,.42,1},favor={"UIFavor",1,.82,0,1}}
B.NearbyTagStyles=MARKERS
-- Return the favor (optional, on by default): someone who buffed you in the last five minutes moves
-- up the Nearby list when they need one of your buffs, or theirs is at least a quarter gone. A buff that
-- answers one of yours does not count, and each player is bumped at most once per half hour.
local FAVOR_WINDOW,REPLY_WINDOW,BUMP_COOLDOWN=300,300,1800
local HISTORY_WINDOWS={favors=FAVOR_WINDOW,favorGiven=REPLY_WINDOW,favorBumped=BUMP_COOLDOWN,nearbyRequested=180,
  socialPresent=60,socialAlerted=3600,socialPending=30}
function B:PruneNearbyHistory()
  local now=GetTime()
  if self.nearbyHistoryPrunedAt and now-self.nearbyHistoryPrunedAt<60 then return end
  self.nearbyHistoryPrunedAt=now
  for field,window in pairs(HISTORY_WINDOWS) do
    for guid,at in pairs(self[field] or {}) do
      if not A.Number(at) or now-at>=window then self[field][guid]=nil end
    end
  end
  for guid,untilTime in pairs(self.socialPulse or {}) do
    if not A.Number(untilTime) or now>=untilTime then self.socialPulse[guid]=nil end
  end
end
function B:FavorActive(guid)
  if not self.db or self.db.nearbyReturnFavor==false or not A.Text(guid) then return false end
  local at=self.favors and self.favors[guid]
  return at and GetTime()-at<FAVOR_WINDOW or false
end
function B:NoteFavor(guid)
  self:PruneNearbyHistory()
  local now=GetTime()
  self.favors=self.favors or {}; self.favorGiven=self.favorGiven or {}; self.favorBumped=self.favorBumped or {}
  if self.favorGiven[guid] and now-self.favorGiven[guid]<REPLY_WINDOW then return end
  if self.favorBumped[guid] and now-self.favorBumped[guid]<BUMP_COOLDOWN then return end
  self.favors[guid]=now; self.favorBumped[guid]=now
  self.nearbySnapshot=nil; self.nearbyNeedCache=nil
  if self.RequestRefresh then self:RequestRefresh("favor",0) end
end
-- Watches your own buffs (out of combat) for new or refreshed ones cast by another player.
function B:ScanFavors()
  if not self:ModuleOn("nearby") then return nil end
  if not self.db or not self.db.nearbyEnabled or self.db.nearbyReturnFavor==false or A.Combat() or not self:NearbyCapabilities().buffs then return end
  if C_Secrets and type(C_Secrets.ShouldAurasBeSecret)=="function" and A.Call(C_Secrets.ShouldAurasBeSecret)~=false then return end
  if not (C_UnitAuras and type(C_UnitAuras.GetAuraDataByIndex)=="function") then return end
  self.favorAuras=self.favorAuras or {}
  local seen,primed,incomplete,empty={},self.favorAurasPrimed,false,false
  local own=A.Call(UnitGUID,"player")
  for i=1,255 do
    local ok,a=pcall(C_UnitAuras.GetAuraDataByIndex,"player",i,"HELPFUL")
    if not ok then incomplete=true
    elseif not A.Public(a) then incomplete=true
    elseif a==nil then
      empty=true
      if i>=40 then break end
    elseif type(a)~="table" then incomplete=true
    else
      if empty then incomplete=true end
      local id=a.auraInstanceID
      if A.Number(id) then
        local exp=A.Number(a.expirationTime) and a.expirationTime or true
        seen[id]=true
        local prev=self.favorAuras[id]
        local fresh=(prev==nil and primed) or (type(prev)=="number" and type(exp)=="number" and exp>prev+1)
        self.favorAuras[id]=exp
        if fresh then
          local src=a.sourceUnit
          local g
          if A.Public(src) and A.Text(src) then
            if src~="player" and A.Call(UnitIsPlayer,src)==true and A.Call(UnitIsUnit,src,"player")==false then
              g=A.Call(UnitGUID,src)
            end
          elseif self.AuraCasterGUID then
            local cg=self:AuraCasterGUID("player",a)
            if A.Text(cg) and cg:match("^Player%-") and A.Text(own) and cg~=own then g=cg end
          end
          if A.Text(g) and g:match("^Player%-") then self:NoteFavor(g) end
        end
      end
    end
  end
  if not incomplete then
    for id in pairs(self.favorAuras) do if not seen[id] then self.favorAuras[id]=nil end end
  end
  self.favorAurasPrimed=true
end
-- All players view while resting, mounted or stealthed: the list stays up for invites and requests,
-- while buffing itself stays paused (NearbyCandidates still returns nothing).
-- "Buff while resting": Nearby ignores the resting pause (other pauses still apply).
-- Nearby has its own resting rule ("Buff while resting", also the zZ title-bar button), whatever
-- the Helpers resting pause says about your own reminders.
function B:NearbyPauseReason()
  local reason=self:ReminderPauseReason()
  if reason=="resting" then reason=self:Stealthed() and "stealthed" or nil end
  if not reason and self:NearbyCapabilities().actions and self.db and self.db.nearbyWhileResting~=true and A.Call(IsResting)==true then return "resting" end
  -- Mana reserve: only when BuffTap can tell you are below it (never in cat or bear form).
  if not reason and self:NearbyCapabilities().actions and self.ManaFloorReached and self:ManaFloorReached() then return "mana" end
  return reason
end
-- "Hold back short buffs": in cities and inns, Nearby does not offer buffs of ten minutes or
-- less (for example Thorns); Forever blessings are not in this short-buff set.
function B:NearbyHoldsShort()
  return self.db and self.db.nearbyHoldShort==true and A.Call(IsResting)==true
end
function B:NearbyBrowsePause()
  if not self.db or not self.db.nearbyShowAll then return nil end
  local reason=self:NearbyPauseReason()
  if reason=="resting" or reason=="mounted" or reason=="stealthed" or reason=="mana" then return reason end
end
function B:NearbyPlayers()
  local buffs=self:NearbyCandidates()
  local out,seen,byGUID={},{},{}
  self.nearbyCounts={need=0,total=0,flagged=0,blocked=0}
  for _,entry in ipairs(buffs) do byGUID[entry.guid]=entry end
  if not self.db.enabled or not self.db.nearbyEnabled or A.Combat() then return out end
  if self:NearbyPauseReason() and not self:NearbyBrowsePause() then self:NoteSocialWhilePaused(); return out end
  local chosen=self:RouteTargetToNearby() and not self:NearbyTemporaryTarget() and A.Call(UnitGUID,"target")
  for unit,guid in pairs(platesOn() and self.nearbyUnits or {}) do
    if A.Text(guid) and not seen[guid] and A.Call(UnitGUID,unit)==guid
      and A.Call(UnitExists,unit)==true and A.Call(UnitCanAssist,"player",unit)==true
      and A.Call(UnitIsUnit,unit,"player")==false then
      local name=A.Call(UnitName,unit)
      local class=A.Class(unit)
      if A.Text(name) and A.Text(class) then
        seen[guid]=true; self.nearbyCounts.total=self.nearbyCounts.total+1
        local grouped=self:NearbyGroupMember(unit)
        local groupActions=grouped and self:NearbyGroupActions(unit) or {}
        local entry=byGUID[guid] or {unit=unit,guid=guid,name=name,surname=B:NearbySurname(unit),class=class,actions=groupActions,order=self.nearbyOrder[guid] or 0}
        if guid==chosen and not grouped then entry.selectedTarget=true end
        if entry.selectedTarget then entry.unit=unit end -- keep social controls on the plate
        entry.surname=entry.surname or B:NearbySurname(unit)
        entry.marker=not grouped and self:NearbyMarker(unit) or nil
        local socialKind=(self.db.nearbyMarkSocial~=false or self.db.nearbySocialAlert==true) and self:NearbySocialKind(unit,guid) or nil
        entry.social=self.db.nearbyMarkSocial~=false and socialKind or nil
        entry.socialKind=socialKind
        if socialKind and not grouped then self:NoteNearbySocial(entry) end
        if entry.marker=="blocked" then self.nearbyCounts.blocked=self.nearbyCounts.blocked+1
        elseif entry.marker and self.db.pvpProtection==true then self.nearbyCounts.flagged=self.nearbyCounts.flagged+1 end
        entry.groupRequest=grouped and self.db.groupRequests==true and self:RequestableBuffs(entry)~=nil or false
        entry.requestProvider=not grouped and self.db.nearbyRequests==true and entry.marker~="blocked" and self:RequestableBuffs(entry)~=nil or false
        local needs=#entry.actions>0
        if needs then self.nearbyCounts.need=self.nearbyCounts.need+1 end
        -- Invitations remain available even when combat excludes a player from automatic buffing.
        entry.combatInvite=not grouped and A.Call(UnitAffectingCombat,unit)==true and self:NearbyInviteName(entry)~=nil
        if needs or entry.combatInvite or entry.selectedTarget or entry.groupRequest or entry.requestProvider or (self.db.nearbyShowAll and not grouped) then out[#out+1]=entry end
      end
    end
  end
  for _,entry in ipairs(buffs) do
    if entry.selectedTarget and not seen[entry.guid] then
      out[#out+1]=entry
      self.nearbyCounts.total=self.nearbyCounts.total+1; self.nearbyCounts.need=self.nearbyCounts.need+1
    end
  end
  -- Players with nothing needed: friends and guild members first, so they stay in the visible rows.
  -- Tiers: needs a cleanse, needs a buff, then friends and guild members, then everyone else.
  local function tier(e) return e.actions[1] and e.actions[1].source=="cleanse" and 0 or e.selectedTarget and .25 or (#e.actions>0 and e.favor) and .5 or (#e.actions>0 and e.social~=nil) and .7 or #e.actions>0 and 1 or e.social~=nil and 2 or 3 end
  table.sort(out,function(a,b)
    local at,bt=tier(a),tier(b)
    if at~=bt then return at<bt end
    if #a.actions==0 and #b.actions==0 and a.requestProvider~=b.requestProvider then return a.requestProvider end
    if a.order==b.order then return a.guid<b.guid end return a.order<b.order
  end)
  return out
end
-- Friend or guildmate nearby (optional): a sound and a short row highlight the first time they
-- show up. Once per player per hour, at most one alert every 20 seconds, never in combat or
-- instances, and quiet for the first seconds after a loading screen so a guild hall doesn't chime.
local SOCIAL_COLORS={friend={.42,.72,1},guild={.35,.9,.42}}
function B:SettleSocialAlerts(seconds) self.socialReadyAt=GetTime()+(seconds or 8) end
function B:NoteNearbySocial(entry)
  self:PruneNearbyHistory()
  local d=self.db
  if d.nearbySocialAlert~=true or not A.Text(entry.guid) then return end
  local kind=entry.socialKind or entry.social
  if (kind=="friend" and d.nearbySocialFriends==false) or (kind=="guild" and d.nearbySocialGuild==false) then return end
  local now=GetTime()
  self.socialPresent=self.socialPresent or {}; self.socialAlerted=self.socialAlerted or {}
  local seen=self.socialPresent[entry.guid]; self.socialPresent[entry.guid]=now
  if seen and now-seen<60 then return end
  if self.socialReadyAt and now<self.socialReadyAt then self.socialAlerted[entry.guid]=now; return end
  if A.Combat() or A.Call(IsInInstance)==true then return end
  local last=self.socialAlerted[entry.guid]
  if last and now-last<3600 then return end
  if self.lastSocialAlert and now-self.lastSocialAlert<20 then return end
  -- The sound and glow wait until their row is actually on screen (the list holds still while hovered).
  self.socialAlerted[entry.guid]=now
  self.socialPending=self.socialPending or {}; self.socialPending[entry.guid]=now
end
-- Paused without a list (mounted, stealthed or resting, with the all-players view off): still notice friends.
function B:NoteSocialWhilePaused()
  if self.db.nearbySocialAlert~=true then return end
  for unit,guid in pairs(self.nearbyUnits or {}) do
    if A.Text(guid) and A.Call(UnitGUID,unit)==guid and A.Call(UnitIsUnit,unit,"player")==false and not self:NearbyGroupMember(unit) then
      local kind=self:NearbySocialKind(unit,guid)
      if kind then self:NoteNearbySocial({guid=guid,socialKind=kind}) end
    end
  end
end
local SOCIAL_GLOW=4
-- Called when a row is drawn: plays the friend sound and starts the glow the first time it is visible.
function B:FireNearbySocial(entry)
  local pending=entry and self.socialPending and self.socialPending[entry.guid]
  if not pending then return end
  self.socialPending[entry.guid]=nil
  local now=GetTime()
  if now-pending>30 or A.Combat() or (self.lastSocialAlert and now-self.lastSocialAlert<20) then return end
  self.lastSocialAlert=now
  self:PlayAlert("social")
  self.socialPulse=self.socialPulse or {}; self.socialPulse[entry.guid]=now+SOCIAL_GLOW
  self:StartTimer("nearby-social",SOCIAL_GLOW+.05,function() if not A.Combat() then B:UpdateNearbyWindow() end end)
end
function B:NearbySocialPulse(entry)
  local untilTime=entry and self.socialPulse and self.socialPulse[entry.guid]
  if untilTime then
    if GetTime()<untilTime then return SOCIAL_COLORS[entry.socialKind or entry.social],untilTime end
    self.socialPulse[entry.guid]=nil
  end
end
-- A gentle breathing glow that fades out, drawn at full row brightness.
local function socialGlow(row,color,untilTime)
  local fx=row.socialFx
  if not color then if fx then fx:Hide() end; row.socialFlash:Hide(); return end
  if not fx then
    fx=CreateFrame("Frame",nil,row); row.socialFx=fx
    fx:SetScript("OnUpdate",function(s)
      local left=(s.untilTime or 0)-GetTime()
      if left<=0 then s:Hide(); row.socialFlash:Hide(); return end
      local t=SOCIAL_GLOW-left
      row.socialFlash:SetAlpha((.55+.45*math.abs(math.cos(t*math.pi*.9)))*math.min(1,left/1.5))
    end)
  end
  row.socialFlash:SetColorTexture(color[1],color[2],color[3],.42); row.socialFlash:SetAlpha(1); row.socialFlash:Show()
  fx.untilTime=untilTime; fx:Show()
end
function B:SetNearbyView(showAll)
  if A.Combat() then return end
  if GameTooltip then GameTooltip:Hide() end
  self.db.nearbyShowAll=showAll==true
  self.nearbyDisplay=nil; self.nearbyHovered=nil; self.nearbyOffset=0
  self:UpdateNearbyWindow()
end
function B:NearbyInviteName(entry)
  if (A.Combat() and not self:NearbyKeepsCombat()) or not self.db.enabled or not self.db.nearbyEnabled
    or self.db.nearbyInvites==false or not entry or not platesOn() then return nil end
  local unit=entry.unit
  if not self.nearbyUnits or self.nearbyUnits[unit]~=entry.guid or A.Call(UnitGUID,unit)~=entry.guid
    or A.Call(UnitExists,unit)~=true or A.Call(UnitCanAssist,"player",unit)~=true
    or self:NearbyGroupMember(unit) then return nil end
  -- Request to join: the client's own invite logic decides (the same check as its right-click menu).
  -- UnitInAnyGroup is not reliable for players outside your group, so it is not used for this case.
  local displayed=A.Call(GetDisplayedInviteType,entry.guid)
  if displayed=="REQUEST_INVITE" or ((displayed==nil or displayed=="INVITE") and A.Call(IsInGroup)~=true and A.Call(UnitInAnyGroup,unit)==true) then
    if A.Call(IsInGroup)==true or not self:RequestInviteAPI() then return nil end
    return self:NearbyCastName({target=unit,targetGUID=entry.guid}),"REQUEST_INVITE"
  end
  if A.Call(UnitInAnyGroup,unit)==true then return nil end
  local raid=A.Call(IsInRaid)==true
  local count=A.Call(raid and GetNumGroupMembers or GetNumSubgroupMembers)
  if not A.Number(count) or count>=(raid and 40 or 4) then return nil end
  local mode=A.Call(GetDisplayedInviteType,entry.guid)
  if not A.Text(mode) then mode=nil end
  if mode~="INVITE" and mode~="SUGGEST_INVITE" then
    if type(GetDisplayedInviteType)=="function" then return nil end
    if (raid or count>0) and A.Call(UnitIsGroupLeader,"player")~=true
      and A.Call(UnitIsGroupAssistant,"player")~=true then return nil end
    mode="INVITE"
  end
  if type(C_PartyInfo and C_PartyInfo.InviteUnit)~="function" then return nil end
  local name=self:NearbyCastName({target=unit,targetGUID=entry.guid})
  return name,mode
end
-- ---------- Buff requests ----------
-- Offers a whisper to a nearby player outside your group whose class can provide a class buff you are
-- missing. Never automatic: each whisper is one click, with a per-player cooldown.
local REQUEST_COOLDOWN=180
-- Requestable buffs: the party coverage buffs plus Thorns. Thorns is not a coverage buff, but it lasts
-- ten minutes and melee players often ask a Druid for it outside cities. Catalog order is kept.
local REQUEST_EXTRA={thorns=true}
function B:RequestDefinitions()
  local keys={}
  for _,def in ipairs(self:CoverageDefinitions()) do keys[def.key]=true end
  local list={}
  for _,def in ipairs(self.Buffs) do if keys[def.key] or REQUEST_EXTRA[def.key] then list[#list+1]=def end end
  return list
end
function B:RequestableBuffs(entry,scope)
  local group=scope=="group" or (scope==nil and entry and self:NearbyGroupMember(entry.unit))
  if not self.db.enabled or A.Combat() or not entry or not A.Text(entry.class) then return nil end
  if group then
    if self.db.groupRequests~=true or not self:GroupRequestRecipient(entry) then return nil end
  elseif not self.db.nearbyRequests or not self.db.nearbyEnabled or self:NearbyGroupMember(entry.unit) then return nil end
  if A.Call(UnitIsUnit,entry.unit,"player")==true then return nil end
  local myClass=A.Class("player"); if not myClass or (not group and entry.class==myClass) then return nil end
  local scan=self:GetAuras("player",false); if not scan then return nil end
  if entry.class=="PALADIN" then
    for _,aura in ipairs(scan) do
      if self:BlessingAuraFamily(aura) and A.Number(aura.expirationTime)
        and (aura.expirationTime==0 or aura.expirationTime>GetTime()) then
        local caster=self:AuraCasterGUID("player",aura)
        local same=A.Text(aura.sourceUnit) and A.Call(UnitIsUnit,aura.sourceUnit,entry.unit)==true
        if same or (A.Text(caster) and A.Text(entry.guid) and caster==entry.guid) then return nil end
      end
    end
  end
  local list={}
  for _,def in ipairs(self:RequestDefinitions()) do
    if def.class==entry.class and self:RequestEnabled(def) then
      local eligible=true
      if def.target and self.db.requestBuffs[def.key]~=true then eligible=false; for _,class in ipairs(def.target) do if class==myClass then eligible=true end end end
      if eligible and self:Missing(def,{id=def.ranks[#def.ranks],name=def.name},scan,0) then
        list[#list+1]=def
      end
    end
  end
  return #list>0 and list or nil
end
local function truncateChat(text,limit)
  if #text<=limit then return text end
  -- If the next byte is a continuation, remove the partial final character.
  local last=limit
  local nextByte=text:byte(last+1)
  while nextByte and nextByte>=128 and nextByte<192 do
    last=last-1
    nextByte=text:byte(last+1)
  end
  return text:sub(1,last)
end
function B:BuffRequestText(list)
  local names={}; local blessing=false
  for _,def in ipairs(list) do
    if def.kind~="blessing" or not blessing then
      local english=self:ChatInEnglish()
      names[#names+1]=english and def.name or (A.Call(C_Spell and C_Spell.GetSpellName,def.ranks[#def.ranks]) or def.name)
      if def.kind=="blessing" then blessing=true end
    end
  end
  local joined=table.concat(names,", ")
  local template=A.Text(self.db.requestMessage) and self.db.requestMessage~="" and self.db.requestMessage or self:ChatText("Hi! Could I get %s, please? Thank you!")
  template=template:gsub("[|%c]","")
  local message
  if template:find("%%s") then message=template:gsub("%%s",function() return joined end,1) else message=template.." ("..joined..")" end
  return truncateChat(message,250)
end
function B:RequestBuffFrom(entry,scope)
  self:PruneNearbyHistory()
  if A.Combat() or not entry then return false end
  local list=self:RequestableBuffs(entry,scope); if not list or not A.Text(entry.guid) then return false end
  self.nearbyRequested=self.nearbyRequested or {}
  local at=self.nearbyRequested[entry.guid]; if at and GetTime()-at<REQUEST_COOLDOWN then return false end
  if C_ChatInfo and type(C_ChatInfo.InChatMessagingLockdown)=="function" and A.Call(C_ChatInfo.InChatMessagingLockdown)~=false then return false end
  local kind=Enum and Enum.AddOnRestrictionType and Enum.AddOnRestrictionType.Chat
  local inactive=Enum and Enum.AddOnRestrictionState and Enum.AddOnRestrictionState.Inactive
  local restriction=C_RestrictedActions and C_RestrictedActions.GetAddOnRestrictionState
  if A.Number(kind) and A.Number(inactive) and type(restriction)=="function" and A.Call(restriction,kind)~=inactive then return false end
  local name=self:NearbyCastName({target=entry.unit,targetGUID=entry.guid})
  local send=C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
  if not A.Text(name) or type(send)~="function" then return false end
  local channel=scope~="nearby" and self.GroupRequestChannel and self:GroupRequestChannel(entry) or nil
  local ok,result
  if channel then
    -- Group chat names the player, so the request still reaches the right person.
    local short=name -- Forever surnames are part of the name, not a realm suffix.
    ok,result=pcall(send,truncateChat(short..": "..self:BuffRequestText(list),255),channel)
  else ok,result=pcall(send,self:BuffRequestText(list),"WHISPER",nil,name) end
  if not ok or result==false then return false end
  self.nearbyRequested[entry.guid]=GetTime()
  self:UpdateNearbyWindow()
  return true
end
function B:RequestCooling(entry)
  local at=entry and self.nearbyRequested and self.nearbyRequested[entry.guid]
  return at and GetTime()-at<REQUEST_COOLDOWN or false
end

function B:RequestInviteAPI()
  local fn=C_PartyInfo and C_PartyInfo.RequestInviteFromUnit
  if type(fn)~="function" then fn=RequestInviteFromUnit end
  return type(fn)=="function" and fn or nil
end
function B:InviteNearby(entry)
  local name,mode=self:NearbyInviteName(entry)
  if not name then return false end
  self.nearbyInvited=self.nearbyInvited or {}
  local at=self.nearbyInvited[entry.guid]
  if at and GetTime()-at<10 then return false end
  -- Only a deliberate button click calls these APIs; never scans or timers.
  local ok,result
  if mode=="REQUEST_INVITE" then ok,result=pcall(self:RequestInviteAPI(),name)
  else ok,result=pcall(C_PartyInfo.InviteUnit,name) end
  if not ok or result==false then self.Print(self:Text("The group invitation could not be requested.")); return false end
  self.nearbyInvited[entry.guid]=GetTime(); self.nearbyLastInvite=mode..": "..name; self:RememberReportName(name)
  if A.Combat() then self:UpdateNearbyCombatList() else self:UpdateNearbyWindow() end
  return true
end
function B:SelectNearby()
  if not self:ModuleOn("nearby") then return nil end
  for _,entry in ipairs(self:NearbyCandidates()) do
    local action=nextAction(entry,true); if action then return action end
  end
end
function B:TrackNearby(unit)
  self:PruneNearbyHistory()
  if not A.Text(unit) or not unit:match("^nameplate%d+$") then return end
  if A.Call(UnitCanAssist,"player",unit)~=true then return end
  local guid=A.Call(UnitGUID,unit)
  if not A.Text(guid) or not guid:match("^Player%-") then return end
  local count=0; for _ in pairs(self.nearbyUnits) do count=count+1 end
  if not self.nearbyUnits[unit] and count>=MAX_UNITS then return end
  self.nearbyUnits[unit]=guid
  if not self.nearbyOrder[guid] then
    local total,oldest,serial=0
    for key,value in pairs(self.nearbyOrder) do
      total=total+1
      local active=false; for _,current in pairs(self.nearbyUnits) do if current==key then active=true; break end end
      if not active and (not serial or value<serial) then oldest,serial=key,value end
    end
    if total>=128 and oldest then self.nearbyOrder[oldest]=nil end
    self.nearbySerial=(self.nearbySerial or 0)+1; self.nearbyOrder[guid]=self.nearbySerial
  end
end
-- Dungeons and raids (1.34): the players around you are almost always your own group, which group
-- buffing already covers, so Nearby pauses there unless "Show in dungeons and raids" is on. Opening the
-- window yourself inside one still works until the next loading screen. Battlegrounds are unaffected.
-- Party and raid buff requests list your own group's buffers there, so they keep Nearby running.
function B:NearbyPausedHere()
  if not self.db or self.db.nearbyInInstances==true or self.db.groupRequests==true or self.nearbyInstanceOverride then return false end
  local inside,kind=false,nil
  pcall(function() inside,kind=IsInInstance() end)
  return inside==true and (kind=="party" or kind=="raid")
end
function B:NearbyRunning()
  if not self:ModuleOn("nearby") then return false end
  return self.db and self.db.nearbyEnabled==true and not self:NearbyPausedHere() or false
end
function B:SyncNearby()
  if not self:ModuleOn("nearby") then return nil end
  local enabled=self:NearbyRunning()
  if enabled==self.nearbyRegistered then return end
  self.nearbyRegistered=enabled
  self.nearbyDisplay=nil; self.nearbyHovered=nil; self:CancelTimer("nearby-display")
  self.buffCastAttempt=nil; self.buffAuraFresh=nil
  for _,slot in ipairs({"buff-aura-early","buff-aura-settle","buff-aura-late"}) do self:CancelTimer(slot) end
  self.nearbyNeedCache={}; self.nearbyNeedSettings=nil
  self.nearbyUnits={}; self.nearbyOrder={}; self.nearbySnapshot=nil; self.nearbyOffset=0; self.nearbyInvited={}; self.nearbyCounts={need=0,total=0}
  self:CancelTimer("nearby-settle"); self:CancelTimer("nearby-late")
  for _,event in ipairs({"NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED","CVAR_UPDATE","UI_ERROR_MESSAGE","UNIT_SPELLCAST_SUCCEEDED","UNIT_SPELLCAST_FAILED"}) do
    if enabled then pcall(self.nearbyEvents.RegisterEvent,self.nearbyEvents,event)
    else pcall(self.nearbyEvents.UnregisterEvent,self.nearbyEvents,event) end
  end
  if enabled and not A.Combat() then self:SeedNearby(); self:ScheduleNearbySettle(); if self.ScanFavors then self:ScanFavors() end end
end
function B:ScheduleNearbySettle()
  if A.Combat() or not self:NearbyRunning() then return end
  for _,value in ipairs({{"nearby-settle",.25},{"nearby-late",.9}}) do
    self:StartTimer(value[1],value[2],function()
      if not B.db.nearbyEnabled or A.Combat() then return end
      B:SeedNearby(); B.nearbySnapshot=nil; B:RequestRefresh("nearby data settled",.03)
    end)
  end
end
function B:SeedNearby(skipUnit)
  if not self.db.nearbyEnabled then return end
  local plates=A.Call(C_NamePlate and C_NamePlate.GetNamePlates)
  if type(plates)=="table" then
    for _,plate in ipairs(plates) do
      local unit=plate.namePlateUnitToken or A.Call(function() return plate:GetUnit() end)
      if unit~=skipUnit then self:TrackNearby(unit) end
    end
  end
end
function B:ValidateNearby(action)
  if action and action.nearbyTarget then
    if action.target~="target" or A.Call(UnitGUID,"target")~=action.targetGUID then return false end
    self:InvalidateAura("target")
    local fresh=nextAction(self:SelectedNearbyEntry(),true)
    return fresh and fresh.targetGUID==action.targetGUID and fresh.id==action.id and fresh.key==action.key
      and not self:HelperSuppressed(action) and self:Validate(action)==true
  end
  if action and action.nearbyGroup then
    if A.Combat() or not self.db.enabled or not self.db.nearbyEnabled
      or self.db.nearbyBuffing==false or not platesOn() or self:NearbyPauseReason() then return false end
    local unit
    for token,guid in pairs(self.nearbyUnits or {}) do if guid==action.targetGUID and A.Call(UnitGUID,token)==guid then unit=token; break end end
    if not unit or not self:NearbyGroupMember(unit) then return false end
    self:InvalidateAura(action.target)
    local fresh=nextAction({actions=self:NearbyGroupActions(unit)},true)
    local def=self:FindBuff(action.key)
    return fresh and fresh.id==action.id and fresh.targetGUID==action.targetGUID
      and not (self.HelperSuppressed and self:HelperSuppressed(action))
      and (not def or self:ClickRoleAllowed(action,def))
      and self:Validate(action)==true
  end
  if not action or A.Combat() or not self.db.enabled or not self.db.nearbyEnabled or self.db.nearbyBuffing==false
    or not platesOn() or self:NearbyPauseReason() then return false end
  local entry=self:NearbyEntry(action.target)
  if not entry or A.Call(UnitGUID,action.target)~=action.targetGUID then return false end
  self:InvalidateAura(action.target)
  local fresh=nextAction({actions=self:NearbyActions(entry)},true)
  return fresh and fresh.id==action.id and fresh.targetGUID==action.targetGUID
    and not self:HelperSuppressed(action) and self:Validate(action)==true
end

local function label(parent,text,x,y,font)
  local f=parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlightSmall")
  B:SetGameplayFont(f,11,"")
  f:SetShadowColor(0,0,0,.95); f:SetShadowOffset(1,-1)
  f:SetPoint("TOPLEFT",x,y); f:SetText(text); return f
end
local function wash(parent,layer,r,g,b,a)
  local t=parent:CreateTexture(nil,layer or "BACKGROUND")
  t:SetColorTexture(r,g,b,a); return t
end
local function hint(button,title,body)
  button:SetScript("OnEnter",function()
    GameTooltip:SetOwner(button,"ANCHOR_RIGHT"); GameTooltip:SetText(B:Text(title()))
    if body then GameTooltip:AddLine(B:Text(body),.8,.8,.8,true) end; GameTooltip:Show()
  end)
  button:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
-- The list is held still while the mouse is on a row. The game does not always send OnLeave when
-- the mouse sweeps off quickly or a row is hidden under it, which would leave the hold (and rows of
-- players who already left) on screen. Real client only: IsMouseOver answers a plain false there.
function B:NearbyMouseHoldIsStale()
  local f=self.nearbyFrame
  if not self.nearbyHovered or not f or not f.rows then return false end
  for _,row in ipairs(f.rows) do
    for _,part in ipairs({row,row.invite,row.request}) do
      if part and type(part.IsMouseOver)=="function" then
        local over=part:IsMouseOver()
        if over~=false then return false end
      else return false end
    end
  end
  return true
end
function B:NearbyDisplayList(list)
  local now,fresh,seen,out=GetTime(),{},{},{}
  if self:NearbyMouseHoldIsStale() then self.nearbyHovered=nil; if GameTooltip then GameTooltip:Hide() end end
  local frozen=self.nearbyHovered or self:NearbyResultActive()
  for _,entry in ipairs(list) do fresh[entry.guid]=entry end
  -- When each player came into range: the all-players view lists the newest arrivals first.
  local arrived=self.nearbyArrived or {}; self.nearbyArrived=arrived
  for guid in pairs(fresh) do if not arrived[guid] then arrived[guid]=now end end
  local pending,safetyRemoved
  for _,old in ipairs(self.nearbyDisplay or {}) do
    local entry=fresh[old.entry.guid]
    local missing=not entry and (old.missingAt or now)
    local delayed=false
    if not entry and self.CastRetryBlocked then
      for _,action in ipairs(old.entry.actions) do if self:CastRetryBlocked(action) then delayed=true; break end end
    end
    local safe
    if old.entry.selectedTarget then
      safe=entry~=nil and (not entry.selectedTarget or A.Call(UnitGUID,"target")==entry.guid)
      -- The exact-target macro can clear target before restoring it. A
      -- verified plate may hold its place, never its old spell payload.
      if not entry and frozen and (self:NearbyTemporaryTarget() or A.Call(UnitGUID,"target")==old.entry.guid
        or (self.nearbyQuietCast and now<self.nearbyQuietCast.untilTime and not A.Call(UnitGUID,"target"))) then
        safe=A.Call(UnitGUID,old.entry.unit)==old.entry.guid and A.Call(UnitCanAssist,"player",old.entry.unit)==true
      end
    elseif old.entry.roster then
      -- Group roster rows (no nameplate): kept only while the same member can still be asked.
      safe=A.Call(UnitGUID,old.entry.unit)==old.entry.guid and self:RequestableBuffs(old.entry,"group")~=nil
    else safe=A.Call(UnitGUID,old.entry.unit)==old.entry.guid and self.nearbyUnits[old.entry.unit]==old.entry.guid
      and A.Call(UnitCanAssist,"player",old.entry.unit)==true
      and (self.db.nearbyShowAll or (entry and entry.combatInvite) or (old.entry.groupRequest and self:RequestableBuffs(old.entry)~=nil) or ((not delayed or self:NearbyResultFor(old.entry.guid)) and self:NearbyRecipientSafe(old.entry.unit)))
      and not (self.db.nearbyShowAll and self:NearbyGroupMember(old.entry.unit) and not entry) end
    if not safe then
      safetyRemoved=true
      if self.nearbyHovered==old.entry.guid then self.nearbyHovered=nil; if GameTooltip then GameTooltip:Hide() end end
    elseif entry or frozen or (missing and now-missing<.65) then
      out[#out+1]={entry=entry or old.entry,fresh=entry~=nil,missingAt=missing}
      seen[old.entry.guid]=true
      if missing and now-missing<.65 then pending=math.min(pending or .65,.65-(now-missing)) end
    end
  end
  -- New players join at the bottom, even while the list is held under the mouse: nothing above moves.
  for _,entry in ipairs(list) do
    -- A target without a plate can join a full list. Displace only the
    -- last visible candidate, never a row being clicked.
    if entry.selectedTarget and not frozen and not seen[entry.guid] and #out>=MAX_UNITS then
      seen[table.remove(out).entry.guid]=nil
    end
    if not seen[entry.guid] and #out<MAX_UNITS then out[#out+1]={entry=entry,fresh=true}; seen[entry.guid]=true end
  end
  if not frozen and not self.db.nearbyShowAll and self.db.nearbyRequests then
    local rank={}; for i,entry in ipairs(list) do rank[entry.guid]=i end
    table.sort(out,function(a,b) return (rank[a.entry.guid] or 999)<(rank[b.entry.guid] or 999) end)
  end
  if not frozen and self.db.nearbyShowAll then
    table.sort(out,function(a,b)
      local an=a.fresh and #a.entry.actions>0 or false
      local bn=b.fresh and #b.entry.actions>0 or false
      if an~=bn then return an end
      local ac=an and a.entry.actions[1].source=="cleanse"
      local bc=bn and b.entry.actions[1].source=="cleanse"
      if ac~=bc then return ac end
      local af,bf=an and a.entry.favor==true,bn and b.entry.favor==true
      if af~=bf then return af end
      -- Friends and guild members come next, whether or not they need a buff. Among players with
      -- nothing needed, the newest arrival comes first, so newcomers always appear in the same place.
      local as,bs=(a.entry.socialKind or a.entry.social)~=nil,(b.entry.socialKind or b.entry.social)~=nil
      if as~=bs then return as end
      if not an and self.db.nearbyRequests and a.entry.requestProvider~=b.entry.requestProvider then return a.entry.requestProvider==true end
      if not an then
        local at,bt=arrived[a.entry.guid] or 0,arrived[b.entry.guid] or 0
        if at~=bt then return at>bt end
      end
      if a.entry.order~=b.entry.order then return a.entry.order<b.entry.order end
      return a.entry.guid<b.entry.guid
    end)
  end
  if not frozen then
    -- Promote in both list modes, without moving a hovered row or a cast result.
    local selected
    for i,item in ipairs(out) do
      if item.fresh and item.entry.selectedTarget then
        selected=item.entry.guid
        local pos=1
        while pos<i and out[pos].fresh and out[pos].entry.actions[1] and out[pos].entry.actions[1].source=="cleanse" do pos=pos+1 end
        table.remove(out,i); table.insert(out,pos,item); break
      end
    end
    if selected and selected~=self.nearbySelectedGUID then self.nearbyOffset=0 end
    self.nearbySelectedGUID=selected
    local ready,later={},{}
    for _,item in ipairs(out) do
      local first=item.fresh and item.entry.actions[1]
      if first and first.deferred then later[#later+1]=item else ready[#ready+1]=item end
    end
    if #later>0 then for _,item in ipairs(later) do ready[#ready+1]=item end; out=ready end
  end
  self.nearbyDisplay=out
  -- Players who left range count as new arrivals if they come back.
  for guid in pairs(arrived) do if not seen[guid] and not fresh[guid] then arrived[guid]=nil end end
  self:CancelTimer("nearby-display")
  if pending then self:StartTimer("nearby-display",math.max(.03,pending+.02),function() if not A.Combat() then B:UpdateNearbyWindow() end end) end
  return out
end
function B:SetNearbyRowPayload(row,action)
  if action and action.situationRevision==nil then action.situationRevision=self.situationRevision or 0 end
  local ready=action and action.ready~=false and row.nearbySafetyReady==true
  local macro=ready and action.macroText or nil
  local spell=ready and (action.nearbyGroup or action.nearbyTarget) and action.id or nil
  local unit=spell and action.target or nil
  local kind=macro and "macro" or spell and "spell" or nil
  if row:GetAttribute("type1")==kind and row:GetAttribute("macrotext")==macro
    and row:GetAttribute("spell")==spell and row:GetAttribute("unit")==unit then return end
  row:SetAttribute("type1",nil); row:SetAttribute("macrotext",macro); row:SetAttribute("spell",spell); row:SetAttribute("unit",unit)
  if kind then row:SetAttribute("type1",kind) end
end
local CLEAR_NEARBY_ACTION=[[
  self:SetAttribute("type1",nil); self:SetAttribute("macrotext",nil)
  self:SetAttribute("spell",nil); self:SetAttribute("unit",nil)
]]

local function prepareNearbyClick(self,button,action,down)
  self:SetNearbyRowPayload(button,nil)
  if not button.nearbySafetyReady then return end
  if self:NearbyClickWaiting(action) then return end
  local failed=self.nearbyResult
  if action and failed and failed.state=="fail" and failed.action==action then
    self:ClearCastRetry(action); self.nearbyNeedCache={}; self.nearbySnapshot=nil
  elseif action and action.deferred and A.Text(action.targetGUID)
    and self.nearbyUnits[action.target]==action.targetGUID and A.Call(UnitGUID,action.target)==action.targetGUID then
    self:ClearCastRetry(action); self.nearbyNeedCache={}; self.nearbySnapshot=nil
  end
  if self:SyncSituation() then self:NoteNearbyClick(nil); self:RequestRefresh("setup changed before nearby click",0); return end
  local ok,valid=pcall(self.ValidateNearby,self,action)
  if ok and valid then
    if not (action.nearbyGroup or action.nearbyTarget) and not self:PrepareNearbyCast(action) then self:NoteNearbyClick(nil); return end
    action.ready=true; action.deferred=nil -- just revalidated for this click
    self:NoteNearbyClick(action); self:SetNearbyRowPayload(button,action)
    if down~=false then self:BeginHelperAttempt(action) end
    return self.nearbyCastAttempt
  else self:NoteNearbyClick(nil); self:RequestRefresh("nearby click changed",0) end
end

-- Mouse casts can fire on release while key bindings fire on press. A row can
-- be reused in between. Recheck both the displayed choice and the live unit
-- without registering a second attempt or lifting another retry delay.
local function releaseNearbyClick(self,button,press)
  self:SetNearbyRowPayload(button,nil)
  local a,c=press.action,button.action
  if not press.attempt or not button.nearbySafetyReady or not a or not c
    or a.targetGUID~=c.targetGUID or a.target~=c.target or a.key~=c.key or a.id~=c.id
    or a.source~=c.source or a.debuffID~=c.debuffID or a.debuffName~=c.debuffName
    or a.nearbyTarget~=c.nearbyTarget or a.nearbyGroup~=c.nearbyGroup or a.situationRevision~=c.situationRevision
    or self:NearbyClickWaiting(c,press.attempt) or self:SyncSituation() then return end
  local ok,valid=pcall(self.ValidateNearby,self,c)
  if not ok or not valid or (not (c.nearbyGroup or c.nearbyTarget) and not self:PrepareNearbyCast(c)) then return end
  c.ready=true
  self:SetNearbyRowPayload(button,c)
  if not c.nearbyGroup then self:QuietNearbyTargets(c) end
  return true
end

function B:NearbyBindingRow()
  local f=self.nearbyFrame
  if not f or not f:IsShown() then return end
  for _,row in ipairs(f.rows or {}) do
    if row:IsShown() and row.entry and row.action and row.action.ready~=false then return row end
  end
end

function B:CreateNearbyMacroButton()
  if not self:ModuleOn("nearby") then return false end
  if A.Combat() then return end
  if self.nearbyMacroButton then return self.nearbyMacroButton end
  local button=_G.BuffTapNearbyActionButton
  if not button then
    if type(RegisterStateDriver)~="function" then return end
    button=A.Call(CreateFrame,"Button","BuffTapNearbyActionButton",UIParent,"SecureActionButtonTemplate,SecureHandlerStateTemplate")
    if not button then return end
    button:Hide()
    button:RegisterForClicks("LeftButtonDown"); button:SetAttribute("useOnKeyDown",true)
    button:SetAttribute("_onstate-nearbysafety",'if newstate=="blocked" then '..CLEAR_NEARBY_ACTION..' end')
  end
  local ok,result=pcall(RegisterStateDriver,button,"nearbysafety","[combat][@player,dead][mounted][vehicleui][petbattle] blocked; ready")
  if not ok or result==false then return end
  button:SetScript("PreClick",function(frame,mouse,down)
    if A.Combat() or mouse~="LeftButton" or down~=true then return end
    frame.nearbySafetyReady=frame:GetAttribute("state-nearbysafety")=="ready"
    local row=self.db.nearbySeparateMacro==true and self:NearbyBindingRow()
    if row and row.nearbySafetyReady then prepareNearbyClick(self,frame,row.action,down)
    else self:SetNearbyRowPayload(frame,nil) end
  end)
  button:SetScript("PostClick",function(frame,mouse,down)
    if A.Combat() or mouse~="LeftButton" or down~=true then return end
    if not frame:GetAttribute("type1") then return end
    self:SetNearbyRowPayload(frame,nil)
    self:InvalidateAura(); self:RequestRefresh("nearby cast",.15)
  end)
  self.nearbyMacroButton=button
  return button
end
-- Nearby is scaled, so its GetCenter and SetPoint offsets are in its own units while
-- UIParent's centre is in UI units. Save the offset in UI units and convert when anchoring,
-- otherwise a scaled window jumps away from where it was dropped.
local function relativeScale(f)
  local fs=type(f.GetEffectiveScale)=="function" and f:GetEffectiveScale() or 1
  local us=type(UIParent.GetEffectiveScale)=="function" and UIParent:GetEffectiveScale() or 1
  if not A.Number(fs) or not A.Number(us) or fs<=0 or us<=0 then return 1,1 end
  return fs/us,us
end
function B:NearbyCenterOffset(f)
  local x,y=f:GetCenter(); local px,py=UIParent:GetCenter()
  if not (A.Number(x) and A.Number(y) and A.Number(px) and A.Number(py)) then return end
  local r=relativeScale(f)
  return x*r-px,y*r-py
end
function B:PlaceNearbyFrame(f,x,y)
  local r=relativeScale(f)
  f:ClearAllPoints(); f:SetPoint("CENTER",UIParent,"CENTER",x/r,y/r)
end
function B:CreateNearbyWindow()
  if not self:ModuleOn("nearby") then return nil end
  if self.nearbyFrame or A.Combat() then return end
  if type(RegisterStateDriver)~="function" then self.nearbySetupError="Secure combat visibility is unavailable"; return end
  local f=CreateFrame("Frame","BuffTapNearbyWindow",UIParent,"SecureHandlerStateTemplate")
  self.nearbyFrame=f; f:SetSize(WIDTH+24,HEIGHT); f:SetFrameStrata("LOW"); f:SetClampedToScreen(true); f:SetFrameLevel(120)
  f:SetMovable(true); f:EnableMouse(false); f:RegisterForDrag("LeftButton")
  local c=CreateFrame("Frame",nil,f); f.content=c; c:SetSize(WIDTH,HEIGHT); c:SetPoint("TOPLEFT",24,0); c:EnableMouse(false)
  f.header=wash(c,"BACKGROUND",.055,.07,.09,.50); f.header:SetPoint("TOPLEFT"); f.header:SetWidth(WIDTH); f.header:SetHeight(21)
  f.line=wash(c,"BORDER",.72,.58,.25,.80); f.line:SetPoint("TOPLEFT",0,-21); f.line:SetWidth(WIDTH); f.line:SetHeight(1)
  f.title=label(c,B:Text("Nearby"),5,-5); f.title:SetTextColor(1,.84,.32); f.title:SetJustifyH("LEFT"); f.title:SetWordWrap(false)
  f.count=label(c,"0/0",69,-5); f.count:SetWidth(75); f.count:SetJustifyH("RIGHT"); f.count:SetTextColor(.82,.82,.79)
  f.lock=CreateFrame("Button",nil,c); f.lock:SetSize(12,15); f.lock:SetPoint("TOPLEFT",176,-3)
  -- Padlock: closed and gold when locked, open and grey when unlocked.
  f.lock.icon=f.lock:CreateTexture(nil,"ARTWORK"); f.lock.icon:SetSize(14,14); f.lock.icon:SetPoint("CENTER",0,0)
  f.lock:SetScript("OnClick",function() if not A.Combat() then self.db.nearbyLocked=not self.db.nearbyLocked; self:UpdateNearbyWindow() end end)
  hint(f.lock,function() return self.db.nearbyLocked and "Unlock position" or "Lock position" end,"Drag the header to move. Shift-left-click the minimap icon to toggle Nearby.")
  f.close=CreateFrame("Button",nil,c); f.close:SetSize(14,16); f.close:SetPoint("TOPLEFT",193,-3)
  f.close.text=label(f.close,"x",3,-1); f.close.text:SetTextColor(.78,.78,.75)
  f.close:SetScript("OnClick",function()
    if A.Combat() then return end
    self.db.nearbyEnabled=false; self.nearbyUserOpened=false; self:SyncNearby(); f:Hide(); self:RequestRefresh("nearby closed",0)
  end)
  hint(f.close,function() return "Disable Nearby" end,"Shift-left-click the minimap icon to enable it again.")
  f.countHelp=CreateFrame("Button",nil,c); f.countHelp:SetSize(79,18); f.countHelp:SetPoint("TOPLEFT",65,-2)
  f.countHelp:SetFrameLevel(f:GetFrameLevel()+3)
  hint(f.countHelp,function()
    local n=self.nearbyCounts or {need=0,total=0}
    return self:Text("%d players with buffs queued / %d tracked",n.need,n.total)
  end,"Counts detected players and group buff providers. Buff candidates appear first; group members may also appear for requests. Mouse wheel over this window scrolls the list.")
  f.allPlayers=CreateFrame("Button",nil,c)
  f.allPlayers:SetFrameLevel(f:GetFrameLevel()+3)
  f.allPlayers:SetSize(14,16); f.allPlayers:SetPoint("TOPLEFT",154,-3)
  f.allPlayers.parts={}
  -- Two round-headed figures, tinted grey (buff candidates only) or gold (all players).
  local people=f.allPlayers:CreateTexture(nil,"ARTWORK"); people:SetSize(15,15); people:SetPoint("CENTER",0,0)
  people:SetTexture("Interface\\AddOns\\BuffTap\\Media\\UIPeople"); people:SetVertexColor(.65,.65,.62,1)
  f.allPlayers.parts[1]=people
  f.allPlayers:SetScript("OnClick",function() self:SetNearbyView(not self.db.nearbyShowAll) end)
  -- zZ: Nearby buffing in cities and inns. Grey pauses there, gold buffs there.
  f.resting=CreateFrame("Button",nil,c); f.resting:SetFrameLevel(f:GetFrameLevel()+3)
  f.resting:SetSize(16,16); f.resting:SetPoint("TOPLEFT",136,-3)
  f.resting.icon=f.resting:CreateTexture(nil,"ARTWORK"); f.resting.icon:SetSize(15,15); f.resting.icon:SetPoint("CENTER",0,0)
  f.resting.icon:SetTexture("Interface\\AddOns\\BuffTap\\Media\\UISleep"); f.resting.icon:SetVertexColor(.65,.65,.62,1)
  f.resting:SetScript("OnClick",function()
    if A.Combat() then return end
    self.db.nearbyWhileResting=self.db.nearbyWhileResting~=true
    if GameTooltip then GameTooltip:Hide() end
    self.nearbySnapshot=nil; self:RequestRefresh("nearby resting",0); self:UpdateNearbyWindow()
    if self.options and self.options.nearbyWhileResting then self.options.nearbyWhileResting:SetChecked(self.db.nearbyWhileResting) end
  end)
  hint(f.resting,function() return self:Text(self.db.nearbyWhileResting and "Buffing in cities and inns" or "Paused in cities and inns") end,self:Text("Click to switch. Gold: Nearby buffs players in cities and inns. Grey: it pauses there. Your own reminders follow the Conveniences resting pause."))
  hint(f.allPlayers,function() return self.db.nearbyShowAll and "Show only players needing buffs" or "Show all nearby players" end,"Grey: only players who need your buffs. Gold: everyone nearby. Every listed player has an invite button.")
  f.status=label(c,"",6,-31); f.status:SetWidth(198); f.status:SetJustifyH("LEFT"); f.status:SetWordWrap(true)
  f.statusButton=CreateFrame("Button",nil,c); f.statusButton:SetPoint("TOPLEFT",4,-25); f.statusButton:SetSize(198,34)
  hint(f.statusButton,function() return self.nearbyStatusText or "Nearby buffing" end,"The Target page decides which spells strangers are offered. Friendly player nameplates must be enabled (Shift+V). Shift-click the minimap icon to toggle. You can invite players who are fighting. To buff one, select them with Target buffing enabled. PvP protection still applies.")
  f.statusButton:SetScript("OnClick",function() if not self.db.nearbyEnabled then self:ToggleNearby() end end)
  local function dragStart() if not A.Combat() and not self.db.nearbyLocked then self.nearbyDragging=true; f:StartMoving() end end
  local function dragStop()
    local wasDragging=self.nearbyDragging
    self.nearbyDragging=false
    if A.Combat() then if wasDragging then self.nearbyDragInterrupted=true end; return end
    f:StopMovingOrSizing()
    if type(f.SetUserPlaced)=="function" then f:SetUserPlaced(false) end
    local x,y=self:NearbyCenterOffset(f)
    if x then self.db.nearbyX=x; self.db.nearbyY=y end
    f.positionX=nil
    self:UpdateNearbyWindow()
  end
  f:SetScript("OnDragStart",dragStart); f:SetScript("OnDragStop",dragStop)
  f.dragHandle=CreateFrame("Frame",nil,c); f.dragHandle:SetSize(WIDTH-43,21); f.dragHandle:SetPoint("TOPLEFT")
  f.dragHandle:EnableMouse(true); f.dragHandle:RegisterForDrag("LeftButton")
  f.dragHandle:SetScript("OnDragStart",dragStart); f.dragHandle:SetScript("OnDragStop",dragStop)
  local function scrollPlayers(surface,delta)
    if not A.Number(delta) or delta==0 then return end
    if A.Combat() then
      if not f.keepsCombat then return end
      local step=delta>0 and math.ceil(delta) or math.floor(delta)
      self.nearbyOffset=math.max(0,(self.nearbyOffset or 0)-step); self:UpdateNearbyCombatList(); return
    end
    self.nearbyHovered=nil; GameTooltip:Hide()
    local step=delta>0 and math.ceil(delta) or math.floor(delta)
    self.nearbyOffset=math.max(0,math.min(math.max(0,#(self.nearbyDisplay or {})-ROWS),(self.nearbyOffset or 0)-step))
    self:UpdateNearbyWindow()
    if surface and surface.entry then self.nearbyHovered=surface.entry.guid end
  end
  local function wheelSurface(surface)
    surface:EnableMouseWheel(true); surface:SetScript("OnMouseWheel",scrollPlayers)
    if type(surface.SetPropagateMouseWheel)=="function" then surface:SetPropagateMouseWheel(false) end
  end
  wheelSurface(f)

  f.scroll=CreateFrame("Slider",nil,c); f.scroll:SetSize(4,103); f.scroll:SetPoint("TOPLEFT",205,-25)
  f.scroll:SetOrientation("VERTICAL"); f.scroll:SetValueStep(1); f.scroll:SetObeyStepOnDrag(true)
  f.scroll.track=wash(f.scroll,"BACKGROUND",.5,.51,.49,.16); f.scroll.track:SetAllPoints()
  f.scroll.thumb=wash(f.scroll,"ARTWORK",.67,.68,.65,.65); f.scroll.thumb:SetSize(4,22); f.scroll:SetThumbTexture(f.scroll.thumb)
  f.scroll:SetScript("OnValueChanged",function(_,value)
    if not A.Number(value) or (A.Combat() and not f.keepsCombat) then return end
    local offset=math.floor(value+.5)
    if self.nearbyOffset~=offset then self.nearbyOffset=offset; if A.Combat() then self:UpdateNearbyCombatList() else self:UpdateNearbyWindow() end end
  end)
  f.rows={}
  for i=1,MAX_UNITS do
    local row=CreateFrame("Button","BuffTapNearbyRow"..i,c,"SecureActionButtonTemplate,SecureHandlerStateTemplate")
    f.rows[i]=row; row:SetSize(WIDTH,20); row:SetPoint("TOPLEFT",0,-25-(i-1)*ROW_HEIGHT)
    row:RegisterForClicks("AnyDown","AnyUp"); row:SetAttribute("useOnKeyDown",true)
    -- Combat safety: clear the row's cast the moment combat starts, so the Nearby key (an
    -- override binding that can click a hidden button) can never cast a stale buff in combat.
    row:SetAttribute("_onstate-nearbysafety",'if newstate=="blocked" then '..CLEAR_NEARBY_ACTION..' end')
    local stateOK,stateResult=pcall(RegisterStateDriver,row,"nearbysafety","[combat] blocked; ready")
    row.nearbySafetyReady=stateOK and stateResult~=false
    if not row.nearbySafetyReady then self.nearbySetupError="Secure Nearby row safety unavailable" end
    row.wash=wash(row,"BACKGROUND",.055,.075,.095,.34); row.wash:SetAllPoints()
    row.hover=wash(row,"HIGHLIGHT",.75,.60,.25,.17); row.hover:SetAllPoints()
    row.marker=wash(row,"BACKGROUND",1,1,1,1); row.marker:SetPoint("TOPLEFT"); row.marker:Hide()
    -- Paint only. No extra mouse surfaces, row padding or movement.
    row.rail=wash(row,"BORDER",1,.81,.32,.85)
    row.rail:SetPoint("TOPLEFT"); row.rail:SetPoint("BOTTOMLEFT"); row.rail:SetWidth(2)
    row.tint=wash(row,"BACKGROUND",1,1,1,1); row.tint:SetAllPoints()
    -- A player who needs a cleanse: faint tint and a bar on the left, in the debuff's colour.
    row.cleanseTint=wash(row,"BACKGROUND",.6,0,1,.15); row.cleanseTint:SetAllPoints(); row.cleanseTint:Hide()
    row.socialFlash=wash(row,"BACKGROUND",.42,.72,1,.22); row.socialFlash:SetAllPoints(); row.socialFlash:Hide()
    row.cleanseBar=wash(row,"BORDER",.6,0,1,1); row.cleanseBar:SetPoint("TOPLEFT",0,0); row.cleanseBar:SetPoint("BOTTOMLEFT",0,0); row.cleanseBar:SetWidth(2); row.cleanseBar:Hide()
    row.classEdge=wash(row,"BORDER",.55,.47,.30,.70); row.classEdge:SetSize(16,16); row.classEdge:SetPoint("LEFT",4,0)
    row.classIcon=row:CreateTexture(nil,"ARTWORK"); row.classIcon:SetSize(14,14); row.classIcon:SetPoint("LEFT",5,0)
    row.name=label(row,"",26,-4); row.name:SetWidth(132); row.name:SetJustifyH("LEFT"); row.name:SetWordWrap(false)
    -- "Nothing needed" dash, centred in the first buff slot like the icons.
    row.idle=row:CreateTexture(nil,"ARTWORK"); row.idle:SetTexture("Interface\\AddOns\\BuffTap\\Media\\UIDash"); row.idle:SetSize(10,10); row.idle:SetVertexColor(.55,.62,.59); row.idle:Hide()
    row.invite=CreateFrame("Button",nil,row)
    row.invite:SetSize(20,20); row.invite:SetPoint("RIGHT",row,"LEFT",-4,0)
    row.invite.bg=wash(row.invite,"BACKGROUND",.055,.075,.095,.65); row.invite.bg:SetAllPoints()
    row.invite.hover=wash(row.invite,"HIGHLIGHT",.75,.60,.25,.25); row.invite.hover:SetAllPoints()
    row.invite.text=label(row.invite,"+",0,0); row.invite.text:ClearAllPoints(); row.invite.text:SetAllPoints(row.invite); row.invite.text:SetJustifyH("CENTER"); row.invite.text:SetJustifyV("MIDDLE"); row.invite.text:SetWordWrap(false); row.invite.text:SetTextColor(1,.82,0)
    -- Smooth icons (white art, tinted): a gold plus to invite and a blue arrow to ask to join.
    row.invite.plus=row.invite:CreateTexture(nil,"OVERLAY"); row.invite.plus:SetTexture("Interface\\AddOns\\BuffTap\\Media\\UIInvitePlus")
    row.invite.plus:SetSize(16,16); row.invite.plus:SetPoint("CENTER",row.invite,"CENTER",0,0); row.invite.plus:SetVertexColor(1,.82,0)
    row.invite.arrow=row.invite:CreateTexture(nil,"OVERLAY"); row.invite.arrow:SetTexture("Interface\\AddOns\\BuffTap\\Media\\UIJoinArrow")
    row.invite.arrow:SetSize(16,16); row.invite.arrow:SetPoint("CENTER",row.invite,"CENTER",0,0); row.invite.arrow:SetVertexColor(.35,.75,1)
    row.invite:RegisterForClicks("LeftButtonUp")
    row.invite:SetScript("OnClick",function() self:InviteNearby(row.entry) end)
    -- Buff request: shows the buff's own icon so it reads differently from the invite "+".
    row.request=CreateFrame("Button",nil,row); row.request:SetSize(20,20); row.request:Hide()
    row.request.bg=wash(row.request,"BACKGROUND",.40,.82,.90,.55); row.request.bg:SetAllPoints()
    row.request.icon=row.request:CreateTexture(nil,"ARTWORK"); row.request.icon:SetPoint("TOPLEFT",1,-1); row.request.icon:SetPoint("BOTTOMRIGHT",-1,1); row.request.icon:SetTexCoord(.08,.92,.08,.92)
    row.request.hover=wash(row.request,"HIGHLIGHT",1,1,1,.18); row.request.hover:SetAllPoints()
    row.request:RegisterForClicks("LeftButtonUp")
    row.request:SetScript("OnClick",function() self:RequestBuffFrom(row.entry) end)
    row.request:SetScript("OnEnter",function()
      if not row.entry then return end
      self.nearbyHovered=row.entry.guid
      local list=self:RequestableBuffs(row.entry)
      GameTooltip:SetOwner(row.request,"ANCHOR_RIGHT")
      GameTooltip:SetText(B:Text("Ask %s for a buff",row.entry.name),1,1,1)
      if list then GameTooltip:AddLine(self:BuffRequestText(list),.80,.82,.86,true) end
      GameTooltip:AddLine(self:RequestCooling(row.entry) and B:Text("Request sent. You can ask this player again in a few minutes.") or (self.GroupRequestChannel and self:GroupRequestChannel(row.entry)) and B:Text("Click to ask in group chat. Nothing is sent automatically.") or B:Text("Click to whisper this request. Nothing is sent automatically."),.55,.58,.64,true)
      GameTooltip:Show()
    end)
    row.request:SetScript("OnLeave",function()
      self.nearbyHovered=nil; GameTooltip:Hide()
      self:CancelTimer("nearby-display")
      self:StartTimer("nearby-display",.1,function() if not A.Combat() then B:UpdateNearbyWindow() end end)
    end)
    row.invite:SetScript("OnEnter",function()
      if not row.entry then return end
      self.nearbyHovered=row.entry.guid
      local _,mode=self:NearbyInviteName(row.entry)
      GameTooltip:SetOwner(row.invite,"ANCHOR_RIGHT")
      if mode=="REQUEST_INVITE" then
        GameTooltip:SetText(B:Text("Request to join %s's group",row.entry.name))
        GameTooltip:AddLine(B:Text("Click to ask to join this player's group. The group leader decides."),.80,.82,.86,true); GameTooltip:Show(); return
      end
      GameTooltip:SetText(self:Text(mode=="SUGGEST_INVITE" and "Suggest party invite: %s" or "Send party invite to %s",row.entry.name))
      local at=self.nearbyInvited and self.nearbyInvited[row.entry.guid]
      GameTooltip:AddLine(self:Text(at and GetTime()-at<10 and "Party invite or suggestion sent. Waiting briefly before allowing another." or mode=="SUGGEST_INVITE" and "Click to suggest this player to your group leader." or "Click to send this player a party invite."),.8,.8,.8,true); GameTooltip:Show()
    end)
    row.invite:SetScript("OnLeave",function()
      self.nearbyHovered=nil; GameTooltip:Hide()
      self:CancelTimer("nearby-display")
      self:StartTimer("nearby-display",.1,function() if not A.Combat() then B:UpdateNearbyWindow() end end)
    end)
    -- Tags at the right end of the name field, next to the buffs: PvP flag or blacklist mark,
    -- then friend or guild. The buff column stays free for the buff itself.
    row.tags={}
    for j=1,3 do local tag=row:CreateTexture(nil,"ARTWORK"); tag:SetSize(12,12); tag:Hide(); row.tags[j]=tag end
    row.icons={}; row.iconEdges={}
    for j=1,4 do
      local icon=row:CreateTexture(nil,"ARTWORK"); icon:SetSize(14,14); icon:SetTexCoord(.07,.93,.07,.93); row.icons[j]=icon
      local edge=wash(row,"BORDER",.55,.47,.30,.70); edge:SetSize(16,16); row.iconEdges[j]=edge
    end
    row:SetScript("PreClick",function(button,mouse,down)
      if A.Combat() or mouse~="LeftButton" then return end
      local press=button.nearbyPressed; button.nearbyPressed=nil
      if down==false and press then
        if not releaseNearbyClick(self,button,press) then self:RequestRefresh("nearby release changed",0) end
        return
      end
      if down==true then button.nearbyPressed={action=button.action} end
      local attempt=prepareNearbyClick(self,button,button.action,down)
      if button.nearbyPressed then button.nearbyPressed.attempt=attempt end
    end)
    row:SetScript("PostClick",function(_,mouse,down)
      if not A.Combat() and mouse=="LeftButton" and down~=false then self:InvalidateAura(); self:RequestRefresh("nearby cast",.15) end
      if not A.Combat() and mouse=="RightButton" and down==false and row.entry and self.ShowNearbyMenu then self:ShowNearbyMenu(row) end
    end)
    row:SetScript("OnEnter",function(button)
      if not button.entry then return end
      self.nearbyHovered=button.entry.guid
      GameTooltip:SetOwner(button,"ANCHOR_RIGHT"); GameTooltip:SetText(button.entry.name)
      if A.Combat() then GameTooltip:AddLine(self:Text("In combat. Buffs wait until combat ends; invites still work."),1,.55,.25,true)
      elseif button.action then for _,action in ipairs(button.entry.actions) do GameTooltip:AddLine(action.name,1,1,1) end
      elseif not button.entry.marker then GameTooltip:AddLine(self:Text("No buff queued. Buffs may be covered, excluded, or unavailable."),.7,.7,.7,true) end
      if button.entry.social=="friend" then GameTooltip:AddLine(self:Text("On your friends list."),.42,.72,1,true)
      elseif button.entry.social=="guild" then GameTooltip:AddLine(self:Text("In your guild."),.35,.9,.42,true) end
      if button.entry.marker=="pvp" and self.db.pvpProtection~=true then GameTooltip:AddLine(self:Text("PvP flagged. Buffing them will flag you too."),1,.45,.4,true)
      elseif button.entry.marker=="pvp" then GameTooltip:AddLine(self:Text("PvP flagged. Buffing them would flag you, so PvP protection skips them."),1,.45,.4,true)
      elseif button.entry.marker=="pvp-unknown" then GameTooltip:AddLine(self:Text("PvP status unknown, so PvP protection skips them."),.75,.75,.75,true)
      elseif button.entry.marker=="blocked" and not (button.action and button.action.nearbyTarget) then GameTooltip:AddLine(self:Text("Blacklisted. BuffTap offers no buffs or invites."),1,.4,.35,true) end
      if button.action and button.action.deferred then GameTooltip:AddLine(self:Text("Out of range or sight a moment ago. Click to try again once you can see them."),.8,.8,.7,true)
      elseif button.action and button.action.rangeNotice then GameTooltip:AddLine(self:Text("A buff is due, but that player is out of range."),.8,.8,.7,true)
      elseif button.action and not button.action.ready then GameTooltip:AddLine(self:Text("Waiting for cooldown."),.8,.8,.7)
      elseif button.action and button.action.source=="cleanse" then GameTooltip:AddLine(self:Text("Click: cleanse %s",button.action.debuffName or ""),1,.82,0)
      elseif button.action then GameTooltip:AddLine(self:Text("Click: next appropriate buff"),1,.82,0) end
      if not A.Combat() then
        GameTooltip:AddLine(self:Text("Right-click: whisper, invite, ignore or blacklist"),.7,.7,.7,true)
        GameTooltip:AddLine(self:Text("Mouse wheel: scroll players"),.7,.7,.7,true)
      end
      GameTooltip:Show()
    end)
    row:SetScript("OnLeave",function()
      self.nearbyHovered=nil; GameTooltip:Hide()
      self:CancelTimer("nearby-display")
      self:StartTimer("nearby-display",.1,function() if not A.Combat() then B:UpdateNearbyWindow() end end)
    end)
  end
  -- Child buttons consume wheel input too, instead of casting or zooming behind the list.
  for _,surface in ipairs({c,f.dragHandle,f.statusButton,f.countHelp,f.allPlayers,f.lock,f.close,f.scroll}) do wheelSurface(surface) end
  for _,row in ipairs(f.rows) do wheelSurface(row); wheelSurface(row.invite); wheelSurface(row.request) end
  local ok,result=pcall(RegisterStateDriver,f,"visibility","[combat] hide")
  if not ok or result==false then self.nearbySetupError="Secure combat visibility failed"; f:Hide(); return end
  f.keepsCombat=false
  f:Hide()
end
-- Keep open in combat (off by default). Off: the secure driver hides the window when combat
-- starts. On: the driver is removed, so the window stays where it was. Changed only out of combat.
-- Row casts are still cleared by each row's own combat driver either way.
function B:NearbyKeepsCombat()
  return self.db and self.db.nearbyInCombat==true or false
end
function B:ApplyNearbyCombatVisibility(f)
  if not f or A.Combat() then return end
  local keep=self:NearbyKeepsCombat()
  if f.keepsCombat==keep then return end
  if keep then
    if type(UnregisterStateDriver)~="function" then return end
    if pcall(UnregisterStateDriver,f,"visibility") then f.keepsCombat=true end
  else
    local ok,result=pcall(RegisterStateDriver,f,"visibility","[combat] hide")
    if ok and result~=false then f.keepsCombat=false end
  end
end
-- Players for the in-combat list: everyone tracked outside your group, friends and guild first,
-- then arrival order. No aura reads (buffs are hidden in combat) and no actions.
function B:NearbyCombatPlayers()
  local out,seen={},{}
  if not self.db.enabled or not self.db.nearbyEnabled or not platesOn() then return out end
  for unit,guid in pairs(self.nearbyUnits or {}) do
    if A.Text(guid) and not seen[guid] and A.Call(UnitGUID,unit)==guid and A.Call(UnitExists,unit)==true
      and A.Call(UnitCanAssist,"player",unit)==true and A.Call(UnitIsUnit,unit,"player")==false and not self:NearbyGroupMember(unit) then
      local name,class=A.Call(UnitName,unit),A.Class(unit)
      if A.Text(name) and A.Text(class) then
        seen[guid]=true
        out[#out+1]={unit=unit,guid=guid,name=name,surname=self:NearbySurname(unit),class=class,actions={},order=self.nearbyOrder[guid] or 0,
          marker=self:NearbyMarker(unit),social=self.db.nearbyMarkSocial~=false and self:NearbySocialKind(unit,guid) or nil}
      end
    end
  end
  table.sort(out,function(a,b)
    local at,bt=a.social and 0 or 1,b.social and 0 or 1
    if at~=bt then return at<bt end
    if a.order==b.order then return a.guid<b.guid end return a.order<b.order
  end)
  return out
end
-- A visible slot with no player. Kept shown (out of combat, with Keep open in combat on) so the
-- same rows can be refilled during combat, when the game does not allow showing or hiding them.
local function stopMotion(row)
  if row.motion and row.motion.ag and row.motion.ag:IsPlaying() then row.motion.ag:Stop() end
end
local function fadeAcross(texture,r,g,b,a)
  if texture.fadeR==r and texture.fadeG==g and texture.fadeB==b and texture.fadeA==a then return end
  if type(CreateColor)=="function" and type(texture.SetGradient)=="function" then
    texture:SetGradient("HORIZONTAL",CreateColor(r,g,b,a),CreateColor(r,g,b,0))
  else texture:SetVertexColor(r,g,b,a*.5) end
  texture.fadeR,texture.fadeG,texture.fadeB,texture.fadeA=r,g,b,a
end
local function paintRecipient(row,class,lead,cleanse,opacity)
  local d=B.db
  if lead and not cleanse and d.nearbyHighlight==false then lead=false end
  local active=lead and opacity>0 or false
  local stripe=class~=nil and d.nearbyClassStripes~=false and not lead and not cleanse and opacity>0
  row.marker:SetShown(active)
  row.rail:SetShown(stripe); row.tint:SetShown(stripe)
  if active then
    -- Keep the spell icons clear. Dispel rows retain their own type color.
    local r,g,b=101/255,207/255,1
    if cleanse then
      r,g,b=cleanse[1],cleanse[2],cleanse[3]
    elseif d.nearbyHighlightMode=="class" then
      local c=RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
      if c then r,g,b=c.r,c.g,c.b end
    elseif d.nearbyHighlightMode=="accent" then
      r,g,b=B:InterfaceAccent()
    elseif d.nearbyHighlightMode=="custom" then
      local hex=d.nearbyHighlightColor
      r,g,b=tonumber(hex:sub(1,2),16)/255,tonumber(hex:sub(3,4),16)/255,tonumber(hex:sub(5,6),16)/255
    end
    fadeAcross(row.marker,r,g,b,cleanse and opacity*.20 or (d.nearbyHighlightStrength or .45)*math.min(1,opacity*2))
  elseif stripe then
    local color=RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    local r,g,b=1,.81,.32
    if color then r,g,b=color.r,color.g,color.b end
    row.rail:SetColorTexture(r,g,b,math.min(1,opacity*1.35))
    fadeAcross(row.tint,r,g,b,opacity*.10)
  end
end
local function blankRow(row)
  paintRecipient(row)
  stopMotion(row)
  row.entry=nil; row.action=nil; row.style=nil; row.blank=true
  row.name:SetText(""); row.classIcon:Hide(); row.classEdge:Hide(); row.idle:Hide(); row.marker:Hide()
  row.cleanseTint:Hide(); row.cleanseBar:Hide(); row.invite:Hide(); row.request:Hide(); row.socialFlash:Hide()
  if row.socialFx then row.socialFx:Hide() end
  for j,icon in ipairs(row.icons) do icon:Hide(); row.iconEdges[j]:Hide() end
  for _,tag in ipairs(row.tags) do tag:Hide() end
  row.wash:SetAlpha(0); row.hover:SetAlpha(0)
end
local function unblankRow(row)
  if not row.blank then return end
  row.blank=nil; row.style=nil; row.classEdge:Show(); row.wash:SetAlpha(1); row.hover:SetAlpha(1)
end
-- In combat: the same rows show who is nearby now, under the usual pause banner. Only text,
-- textures and the invite buttons change; secure rows are never shown, hidden, moved or armed,
-- and each row's own combat driver keeps its cast cleared.
function B:UpdateNearbyCombatList()
  local f=self.nearbyFrame
  if not f or not f.keepsCombat or not self:NearbyKeepsCombat() or not f:IsShown() then return end
  local list=self:NearbyCombatPlayers()
  self.nearbyResult=nil; self.nearbyDisplay=nil; f.combatDressed=true
  self:ShowNearbyPauseRow(f,"combat",true)
  local pin=1; local shown=ROWS-pin
  self.nearbyOffset=math.max(0,math.min(self.nearbyOffset or 0,math.max(0,#list-shown)))
  f.scroll:SetMinMaxValues(0,math.max(0,#list-shown)); f.scroll:SetValue(self.nearbyOffset); f.scroll:SetShown(#list>shown)
  f.count:SetText("0/"..#list)
  f.status:Hide(); f.statusButton:Hide()
  for i,row in ipairs(f.rows) do
    if i<=ROWS and row:IsShown() then
      local entry=i>pin and list[i-pin+self.nearbyOffset] or nil
      row.combatDressed=true
      self:ShowNearbyRowResult(row,nil)
      if entry then
        unblankRow(row)
        row.entry=entry; row.action=nil; row.style=nil
        row.name:SetText(self:NearbyDisplayName(entry))
        local coords=CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[entry.class]
        row.classIcon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
        if coords then row.classIcon:SetTexCoord(unpack(coords)); row.classIcon:Show() else row.classIcon:Hide() end
        local color=RAID_CLASS_COLORS and RAID_CLASS_COLORS[entry.class]
        if color then row.name:SetTextColor(color.r,color.g,color.b) else row.name:SetTextColor(1,1,1) end
        local tagged={}
        if MARKERS[entry.marker or ""] then tagged[#tagged+1]=MARKERS[entry.marker] end
        if MARKERS[entry.social or ""] then tagged[#tagged+1]=MARKERS[entry.social] end
        for j,tag in ipairs(row.tags) do
          local style=tagged[#tagged+1-j]
          tag:ClearAllPoints()
          if style then
            tag:SetPoint("RIGHT",row,"RIGHT",-8-18-2-(j-1)*14,0)
            tag:SetTexture("Interface\\AddOns\\BuffTap\\Media\\"..style[1]); tag:SetVertexColor(style[2],style[3],style[4]); tag:SetAlpha(style[5]); tag.baseAlpha=style[5]; tag:Show()
          else tag:Hide() end
        end
        row.name:SetWidth(WIDTH-26-12-18-#tagged*14)
        for j,icon in ipairs(row.icons) do icon:Hide(); row.iconEdges[j]:Hide() end
        row.idle:Hide(); row.cleanseTint:Hide(); row.cleanseBar:Hide(); row.marker:Hide(); row.request:Hide()
        paintRecipient(row,entry.class,false,false,self.db.nearbyOpacity)
        local name,mode=self:NearbyInviteName(entry)
        local invited=self.nearbyInvited and self.nearbyInvited[entry.guid] and GetTime()-self.nearbyInvited[entry.guid]<10
        local request=mode=="REQUEST_INVITE"
        local plus=not invited and mode~="SUGGEST_INVITE" and not request
        local join=request and not invited
        row.invite.text:SetText(invited and "..." or mode=="SUGGEST_INVITE" and ">" or "+")
        row.invite.plus:SetShown(plus); row.invite.arrow:SetShown(join); row.invite.text:SetShown(not plus and not join)
        row.invite:SetShown(name~=nil and entry.marker~="blocked")
        row:SetAlpha(.60)
      else blankRow(row) end
    end
  end
end
-- Optional hidden title bar: the header fades out until the mouse is over the window, so it
-- can still be dragged and its buttons used. The hairline can stay. Polls the mouse only
-- while the option is on and the window is shown, ten times a second.
function B:NearbyHeaderParts(f)
  return {f.header,f.title,f.count,f.lock,f.close,f.allPlayers,f.resting,f.countHelp}
end
function B:UpdateNearbyHeaderFade(force)
  local f=self.nearbyFrame; if not f then return end
  local hide=self.db.nearbyHideHeader==true
  local shown=not hide or f:IsMouseOver(4,-4,-4,4)
  if force or f.headerShown~=shown then
    f.headerShown=shown
    for _,part in ipairs(self:NearbyHeaderParts(f)) do if part then part:SetAlpha(shown and 1 or 0) end end
    if f.line then f.line:SetAlpha((shown or self.db.nearbyKeepLine~=false) and 1 or 0) end
  end
  if not f.headerWatch then
    f.headerWatch=CreateFrame("Frame",nil,f); f.headerWatch.elapsed=0
    f.headerWatch:SetScript("OnUpdate",function(w,elapsed)
      w.elapsed=w.elapsed+(elapsed or 0); if w.elapsed<.1 then return end; w.elapsed=0
      B:UpdateNearbyHeaderFade()
    end)
  end
  f.headerWatch:SetShown(hide)
end
-- Animated list (optional): rows that change place glide from their old slot, and new players
-- fade in where they belong. Only the drawing moves; each clickable row stays anchored in its slot, so a click
-- always lands on the player now shown there. Never in combat, never while scrolling.
local GLIDE=.32
local function rowMotion(row)
  if row.motion then return row.motion end
  if type(row.CreateAnimationGroup)~="function" then return nil end
  local ag=row:CreateAnimationGroup(); if not ag then return nil end
  local jump=ag:CreateAnimation("Translation"); jump:SetOrder(1); jump:SetDuration(0)
  local glide=ag:CreateAnimation("Translation"); glide:SetOrder(2); glide:SetDuration(GLIDE); glide:SetSmoothing("IN_OUT")
  local fade=ag:CreateAnimation("Alpha"); fade:SetOrder(2); fade:SetDuration(GLIDE)
  row.motion={ag=ag,jump=jump,glide=glide,fade=fade}
  return row.motion
end
local function playMotion(row,dx,dy,fadeIn)
  local m=rowMotion(row); if not m then return end
  -- A row already gliding finishes its move rather than snapping back and starting over.
  if m.ag:IsPlaying() then return end
  m.jump:SetOffset(dx,dy); m.glide:SetOffset(-dx,-dy)
  local a=row:GetAlpha() or 1
  m.fade:SetFromAlpha(fadeIn and 0 or a); m.fade:SetToAlpha(a)
  -- Newcomers fade in where they belong while the others glide to make room (no delay, so they
  -- never flash at full brightness first).
  m.ag:Play()
end
function B:AnimateNearbyRows(f,shown)
  local now={}
  for i=1,shown do local row=f.rows[i]; local e=row and row:IsShown() and row.entry; if e and e.guid then now[e.guid]=i end end
  local prev,offset=self.nearbyRowSlots,self.nearbyOffset or 0
  local enabled=self.db.nearbyAnimate==true and not self.db.optionsReduceMotion and not A.Combat()
  local moved,added=0,0
  if enabled and prev and self.nearbyRowSlotsOffset==offset and next(prev) then
    for guid,i in pairs(now) do
      local old=prev[guid]
      -- Only downward moves glide (the list making room for someone); gaps close instantly, so all
      -- visible motion flows the same way.
      if old and i>old then playMotion(f.rows[i],0,(i-old)*ROW_HEIGHT,false); moved=moved+1
      elseif not old then playMotion(f.rows[i],0,0,true); added=added+1 end
    end
  end
  self.nearbyRowSlots=now; self.nearbyRowSlotsOffset=offset
  self.nearbyMotion={moved=moved,added=added}
end
function B:UpdateNearbyWindow()
  if not self:ModuleOn("nearby") then return nil end
  if A.Combat() or self.nearbyDragging then return end
  if not self.db.nearbyEnabled and not self.nearbyUserOpened then
    if self.nearbyFrame then self.nearbyFrame:Hide() end; return
  end
  if self.db.nearbyEnabled and self:NearbyPausedHere() then
    if self.nearbyFrame then self.nearbyFrame:Hide() end; return
  end
  ROW_HEIGHT=self:NearbyRowHeight()
  local width,rows,scale=self:NearbyLayout(); WIDTH,ROWS,HEIGHT=width,rows,29+rows*ROW_HEIGHT
  self:CreateNearbyWindow()
  local f=self.nearbyFrame; if not f or self.nearbySetupError then return end
  self:ApplyNearbyCombatVisibility(f)
  if f.combatDressed then
    -- Rows refilled in combat: forget their cached look so the normal list redraws them fully.
    f.combatDressed=nil; self.nearbyOffset=0
    for _,row in ipairs(f.rows) do if row.combatDressed then row.combatDressed=nil; row.style=nil end end
  end
  local right=self.db.nearbyButtonSide=="right"
  -- A glanceable list belongs under Blizzard's panels (professions, bags); players can keep it on top.
  self:SetGameplayLayer(f,"nearby")
  local fontPath,fontSize,fontFlags=self:NearbyFont()
  local layoutKey=table.concat({WIDTH,ROWS,scale,self.db.nearbyOpacity,right and "R" or "L",fontPath,fontSize,fontFlags},":")
  if f.layoutKey~=layoutKey then
    f.layoutKey=layoutKey; f:SetSize(WIDTH+24,HEIGHT); f:SetScale(scale); f.content:SetSize(WIDTH,HEIGHT)
    -- Invite and request buttons sit in a 24px gutter on the chosen side of the list.
    f.content:ClearAllPoints(); f.content:SetPoint("TOPLEFT",right and 0 or 24,0)
    for _,row in ipairs(f.rows) do row.invite:ClearAllPoints(); if right then row.invite:SetPoint("LEFT",row,"RIGHT",4,0) else row.invite:SetPoint("RIGHT",row,"LEFT",-4,0) end end
    f.header:SetWidth(WIDTH); f.header:SetColorTexture(.045,.06,.085,self.db.nearbyOpacity*(1.4-.4*self.db.nearbyOpacity))
    -- The title and counter share the list's font and outline; their size stops at 13 px to fit the header.
    for _,text in ipairs({f.title,f.count}) do
      local size=math.min(fontSize,13)
      safeSetFont(text,fontPath,size,fontFlags)
    end
    f.line:SetWidth(WIDTH); f.dragHandle:SetWidth(WIDTH-43)
    f.lock:ClearAllPoints(); f.lock:SetPoint("TOPLEFT",WIDTH-34,-3)
    f.close:ClearAllPoints(); f.close:SetPoint("TOPLEFT",WIDTH-17,-3)
    f.allPlayers:ClearAllPoints(); f.allPlayers:SetPoint("TOPLEFT",WIDTH-56,-3)
    f.resting:ClearAllPoints(); f.resting:SetPoint("TOPLEFT",WIDTH-75,-3)
    f.title:SetWidth(WIDTH-126); f.count:SetWidth(WIDTH-150); f.countHelp:SetWidth(WIDTH-146)
    f.status:SetWidth(WIDTH-12); f.statusButton:SetWidth(WIDTH-12)
    f.scroll:ClearAllPoints(); f.scroll:SetPoint("TOPLEFT",WIDTH-5,-25); f.scroll:SetHeight(ROWS*ROW_HEIGHT-2)
    for i,row in ipairs(f.rows) do
      row:SetSize(WIDTH,ROW_HEIGHT-1); row:ClearAllPoints(); row:SetPoint("TOPLEFT",0,-25-(i-1)*ROW_HEIGHT)
      row.wash:SetColorTexture(.045,.06,.085,self.db.nearbyOpacity*.88); row.idle:ClearAllPoints(); row.idle:SetPoint("CENTER",row,"RIGHT",-16,0); row.style=nil
      if not row.name:SetFont(fontPath,fontSize,fontFlags) then row.name:SetFont(B:GameplayFontPath(),fontSize,fontFlags) end
      row.name:ClearAllPoints(); row.name:SetPoint("LEFT",26,0)
    end
  end
  -- The header hairline follows the accent colour chosen under Customization > Interface.
  if self.InterfaceAccent then local r,g,b=self:InterfaceAccent(); f.line:SetColorTexture(r,g,b,.80) end
  local list=self:NearbyPlayers()
  local rosterRequests=self.db.groupRequests==true and A.Call(IsInGroup)==true
  if not self.db.enabled or not self.db.nearbyEnabled or (not platesOn() and not rosterRequests and #list==0) or (self:NearbyPauseReason() and not self:NearbyBrowsePause()) then self.nearbyDisplay=nil end
  local display=self:NearbyDisplayList(list)
  local x,y=self.db.nearbyX,self.db.nearbyY
  x=A.Number(x) and x or 240; y=A.Number(y) and y or 0
  if f.positionX~=x or f.positionY~=y or f.positionScale~=scale then self:PlaceNearbyFrame(f,x,y); f.positionX=x; f.positionY=y; f.positionScale=scale end
  local counts=self.nearbyCounts or {need=0,total=0}
  -- In the buff-only view, note players left out for PvP or the blacklist.
  local note=""
  if not self.db.nearbyShowAll then
    local media="Interface\\AddOns\\BuffTap\\Media\\"
    if (counts.flagged or 0)>0 then note=note.." |T"..media.."UIPvPFlag:12:12:0:0:64:64:0:64:0:64:230:92:82|t"..counts.flagged end
    if (counts.blocked or 0)>0 then note=note.." |T"..media.."NavBlacklist:12:12:0:0:64:64:0:64:0:64:242:64:56|t"..counts.blocked end
  end
  -- Paused (stealthed, mounted, resting): the first row says so and the list starts one row lower.
  local browse=self:NearbyBrowsePause()
  local paused=self.db.enabled and self.db.nearbyEnabled and platesOn() and self:NearbyPauseReason() or nil
  if not paused and self.db.enabled and self.db.nearbyEnabled and platesOn() and self.nearbyManaBlocked then
    -- A spell-cost shortage is display-only: keep scanning on mana recovery,
    -- and do not call the whole list paused if another action is still ready.
    local ready=false
    for _,entry in ipairs(list) do if nextAction(entry,true) then ready=true; break end end
    if not ready then paused="manaLow"; browse=self.db.nearbyShowAll and "manaLow" or nil end
  end
  if not PAUSE_TEXT[paused or ""] then paused=nil end
  local pin=paused and 1 or 0
  if f.keepsCombat and not f.pauseRow then self:ShowNearbyPauseRow(f,"combat",true) end
  self:ShowNearbyPauseRow(f,paused,browse~=nil)
  f.title:SetText(B:Text("Nearby"))
  f.count:SetText(counts.need.."/"..counts.total..note)
  f.resting:SetShown(self:NearbyCapabilities().actions)
  if self.db.nearbyWhileResting then f.resting.icon:SetVertexColor(1,.82,0,1) else f.resting.icon:SetVertexColor(.65,.65,.62,1) end
  f.lock.icon:SetTexture(self.db.nearbyLocked and "Interface\\AddOns\\BuffTap\\Media\\UILock" or "Interface\\AddOns\\BuffTap\\Media\\UIUnlock")
  if self.db.nearbyLocked then f.lock.icon:SetVertexColor(1,.82,0,1) else f.lock.icon:SetVertexColor(.65,.65,.62,1) end
  if f.allPlayers.showAll~=self.db.nearbyShowAll then
    f.allPlayers.showAll=self.db.nearbyShowAll
    for _,t in ipairs(f.allPlayers.parts) do
      if self.db.nearbyShowAll then t:SetVertexColor(1,.82,0,1) else t:SetVertexColor(.65,.65,.62,1) end
    end
  end
  for guid,at in pairs(self.nearbyInvited or {}) do
    if GetTime()-at>=10 then self.nearbyInvited[guid]=nil end
  end
  f:EnableMouseWheel(true)
  local shown=ROWS-pin
  self.nearbyOffset=math.max(0,math.min(self.nearbyOffset or 0,math.max(0,#display-shown)))
  f.scroll:SetMinMaxValues(0,math.max(0,#display-shown)); f.scroll:SetValue(self.nearbyOffset); f.scroll:SetShown(#display>shown)
  -- Follow the first ready player in the visible Nearby list even when
  -- the main button is busy, or Nearby has its own key or action-bar slot.
  local highlighted=false
  for i,row in ipairs(f.rows) do
    local item=i<=ROWS and i>pin and display[i-pin+self.nearbyOffset] or nil; local entry=item and item.entry
    -- A failed cast keeps its action so the row can be clicked again straight away.
    local result=entry and self:NearbyResultFor(entry.guid)
    row.entry=entry; row.action=item and item.fresh and nextAction(entry) or (result and result.state=="fail" and result.action) or nil
    self:SetNearbyRowPayload(row,row.action)
    if entry then
      unblankRow(row)
      local parts={entry.guid,self:NearbyDisplayName(entry),entry.class,tostring(entry.marker),tostring(entry.social),tostring(entry.favor and #entry.actions>0),tostring(entry.selectedTarget)}
      for _,action in ipairs(entry.actions) do parts[#parts+1]=tostring(action.id)..":"..tostring(action.icon)..":"..tostring(action.dispelType)..":"..tostring(action.rangeNotice) end
      local style=table.concat(parts,"|")
      if row.style~=style then
        row.style=style; row.name:SetText(self:NearbyDisplayName(entry))
        local coords=CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[entry.class]
        row.classIcon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
        if coords then row.classIcon:SetTexCoord(unpack(coords)); row.classIcon:Show() else row.classIcon:Hide() end
        local color=RAID_CLASS_COLORS and RAID_CLASS_COLORS[entry.class]
        if color then row.name:SetTextColor(color.r,color.g,color.b) else row.name:SetTextColor(1,1,1) end
        local count=math.min(4,#entry.actions); local slots=math.max(1,count)
        local tagged={}
        if entry.selectedTarget then tagged[1]=MARKERS.target end
        if MARKERS[entry.marker or ""] then tagged[#tagged+1]=MARKERS[entry.marker] end
        if MARKERS[entry.social or ""] then tagged[#tagged+1]=MARKERS[entry.social] end
        if entry.favor and #entry.actions>0 then tagged[#tagged+1]=MARKERS.favor end
        for j,tag in ipairs(row.tags) do
          local style=tagged[#tagged+1-j]
          tag:ClearAllPoints()
          if style then
            tag:SetPoint("RIGHT",row,"RIGHT",-8-slots*18-2-(j-1)*14,0)
            tag:SetTexture("Interface\\AddOns\\BuffTap\\Media\\"..style[1]); tag:SetVertexColor(style[2],style[3],style[4]); tag:SetAlpha(style[5]); tag.baseAlpha=style[5]; tag:Show()
          else tag:Hide() end
        end
        local textEnd=12+slots*18+#tagged*14
        row.name:SetWidth(WIDTH-26-textEnd)
        row.marker:ClearAllPoints(); row.marker:SetPoint("TOPLEFT"); row.marker:SetPoint("BOTTOMRIGHT",row,"BOTTOMRIGHT",-textEnd,0)
        for j,icon in ipairs(row.icons) do
          local action=entry.actions[j]; local edge=row.iconEdges[j]
          icon:ClearAllPoints(); edge:ClearAllPoints()
          local offset=-(count-j)*18-8
          edge:SetPoint("RIGHT",offset,0); icon:SetPoint("RIGHT",offset-1,0)
          icon:SetTexture(action and (action.icon or 134400)); icon:SetDesaturated(action and action.rangeNotice==true or false); icon:SetShown(action~=nil); edge:SetShown(action~=nil)
          local tint=action and action.source=="cleanse" and B.CleanseColors and B.CleanseColors[action.dispelType]
          if tint then edge:SetColorTexture(tint[1],tint[2],tint[3],1) else edge:SetColorTexture(.93,.74,.40,.78) end
        end
      end
      local first=item.fresh and entry.actions[1]
      local tint=first and first.source=="cleanse" and B.CleanseColors and B.CleanseColors[first.dispelType]
      if tint then
        row.cleanseTint:SetColorTexture(tint[1],tint[2],tint[3],.15); row.cleanseBar:SetColorTexture(tint[1],tint[2],tint[3],1)
      end
      row.cleanseTint:SetShown(tint and true or false); row.cleanseBar:SetShown(tint and true or false)
      if i<=ROWS then self:FireNearbySocial(entry) end
      local pulse,pulseUntil=self:NearbySocialPulse(entry)
      socialGlow(row,pulse,pulseUntil)
      row:SetAlpha(pulse and 1 or row.action and (row.action.ready and 1 or .72) or (self.db.nearbyShowAll and .60 or .40))
      row.idle:SetShown((self.db.nearbyShowAll or entry.selectedTarget==true) and not row.action and #entry.actions==0)
      local invited=self.nearbyInvited and self.nearbyInvited[entry.guid]
      local inviteName,inviteMode=self:NearbyInviteName(entry)
      local request=inviteMode=="REQUEST_INVITE"
      row.invite.text:SetText(invited and "..." or inviteMode=="SUGGEST_INVITE" and ">" or "+")
      row.invite.text:SetTextColor(1,1,1)
      local plus=not invited and inviteMode~="SUGGEST_INVITE" and not request
      local join=request and not invited
      row.invite.plus:SetShown(plus); row.invite.arrow:SetShown(join); row.invite.text:SetShown(not plus and not join)
      row.invite:SetShown(item.fresh and inviteName~=nil and entry.marker~="blocked")
      local requests=item.fresh and entry.marker~="blocked" and self:RequestableBuffs(entry)
      row.request:ClearAllPoints()
      if right then
        if row.invite:IsShown() then row.request:SetPoint("LEFT",row.invite,"RIGHT",2,0) else row.request:SetPoint("LEFT",row,"RIGHT",4,0) end
      elseif row.invite:IsShown() then row.request:SetPoint("RIGHT",row.invite,"LEFT",-2,0) else row.request:SetPoint("RIGHT",row,"LEFT",-4,0) end
      if requests then row.request.icon:SetTexture(requests[1].icon); row.request:SetAlpha(self:RequestCooling(entry) and .45 or 1) end
      row.request:SetShown(type(requests)=="table")
      local lead=not highlighted and item.fresh and row.action and row.action.ready==true or false
      if lead then highlighted=true end
      paintRecipient(row,entry.class,lead,tint,self.db.nearbyOpacity)
      self:ShowNearbyRowResult(row,self:NearbyResultFor(entry.guid))
      if not row:IsShown() then row:Show() end
    elseif i<=ROWS and f.keepsCombat then
      -- Keep open in combat: the slot stays shown but blank, ready to be refilled in combat.
      if row.result then row.result:Hide() end; dimRow(row,false); blankRow(row); row:SetAlpha(1)
      if not row:IsShown() then row:Show() end
    else row.style=nil; row.invite:Hide(); row.request:Hide(); row.idle:Hide(); row.cleanseTint:Hide(); row.cleanseBar:Hide(); row.socialFlash:Hide(); if row.socialFx then row.socialFx:Hide() end; if row.result then row.result:Hide() end; dimRow(row,false); for _,tag in ipairs(row.tags) do tag:Hide() end; stopMotion(row); row:SetAlpha(1); if row:IsShown() then row:Hide() end end
  end
  self:AnimateNearbyRows(f,ROWS)
  -- Friends who will not get a visible row (not listed in this view, paused, or scrolled out of
  -- sight) still get the sound now. While the list is held under the mouse, wait for it to update.
  if self.socialPending and next(self.socialPending) and not (self.nearbyHovered or self:NearbyResultActive()) then
    for guid in pairs(self.socialPending) do self:FireNearbySocial({guid=guid}) end
  end
  local status
  if not self.db.enabled then status="BuffTap is disabled."
  elseif not self.db.nearbyEnabled then status="Nearby is off. Click here to enable."
  elseif rosterRequests and not platesOn() then status="No group buffs to request."
  elseif plateSetting()==nil then status="Friendly nameplate setting unavailable."
  elseif not platesOn() then status="Enable friendly nameplates (Shift+V)."
  elseif self:NearbyPauseReason() then status=PAUSE_TEXT[self:NearbyPauseReason()] or "Paused"
  elseif self.db.nearbyShowAll then status="No nearby players detected."
  elseif self.db.nearbyBuffing==false then status="Nearby buffing is off."
  elseif #self:TargetAssignableBuffs()==0 then status="No supported buffs for nearby players."
  elseif #list==0 and self.manaBlocked then status="Not enough mana to buff."
  elseif #list==0 and self.powerBlocked then status="Buff unavailable: check form, reagents or requirements."
  elseif #list==0 and self.nearbyCastError then status=self:Text("Cast unavailable: %s",self:Text(self.nearbyCastError))
  elseif #list==0 and self.nearbySafetyReason then status=self.nearbySafetyReason
  elseif #list==0 and (self.buffDataUnavailable or self.ownershipUnavailable) then status="Buff data unavailable."
  else status="No nearby buffs needed." end
  local quiet=#display==0 and pin==0
  self.nearbyStatusText=self:Text(status); f.status:SetText(self.nearbyStatusText); f.status:SetShown(quiet and not self.db.quietStatusText); f.statusButton:SetShown(quiet)
  -- Blank slots stay shown with Keep open in combat; keep the status message clickable above them.
  if f.keepsCombat then f.statusButton:SetFrameLevel((f.rows[1]:GetFrameLevel() or 1)+3) end
  if self.db.nearbyEnabled and not platesOn() then f.status:SetTextColor(1,.55,.25) else f.status:SetTextColor(.75,.75,.72) end
  self:UpdateNearbyHeaderFade(true)
  if not f:IsShown() then f:Show() end
end

function B:ToggleNearby()
  if not self:ModuleOn("nearby") then self:FeatureOffMessage(); return end
  if A.Combat() then self.Print(self:Text("Nearby mode can be changed after combat.")); return end
  -- The first time Nearby is turned on, explain it and offer invites and requests first.
  if not self.db.nearbyEnabled and not self.db.nearbyIntroSeen and self.ShowNearbyIntro then self:ShowNearbyIntro(true); return end
  self.db.nearbyEnabled=not self.db.nearbyEnabled
  self.nearbyUserOpened=self.db.nearbyEnabled
  if self.db.nearbyEnabled and self:NearbyPausedHere() then self.nearbyInstanceOverride=true end
  self:SyncNearby(); self.nearbySnapshot=nil; self:RequestRefresh("nearby shortcut",0)
  self:UpdateNearbyWindow()
end
function B:ShowNearbySetup()
  if not self:ModuleOn("nearby") then self:FeatureOffMessage(); return end
  if A.Combat() then return end
  if self:NearbyPausedHere() then self.nearbyInstanceOverride=true end
  self.nearbyUserOpened=true; self:SyncNearby(); self.nearbySnapshot=nil; self:UpdateNearbyWindow()
end

function B:StartNearbyEvents()
  local frame=CreateFrame("Frame")
  B.nearbyEvents=frame
  for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED"}) do frame:RegisterEvent(event) end
  frame:SetScript("OnEvent",function(_,event,unit,message,spellID)
    if not B.db then return end
    if event=="PLAYER_REGEN_DISABLED" then
      if B.nearbyDragging then B.nearbyDragging=false; B.nearbyDragInterrupted=true end
      B.nearbyCastAttempt=nil; B.nearbyCastUntil=nil; B:CancelTimer('nearby-cast-ready')
      B.nearbySnapshot=nil
      for _,slot in ipairs({"nearby-range","nearby-settle","nearby-late","nearby-display","buff-aura-early","buff-aura-settle","buff-aura-late"}) do B:CancelTimer(slot) end
      if B:NearbyKeepsCombat() then
        B:UpdateNearbyCombatList()
        -- Once more after lockdown begins, in case another handler redrew the list first.
        B:StartTimer("nearby-combat",.2,function() if A.Combat() then B:UpdateNearbyCombatList() end end)
      end
      return
    end
    if event=="PLAYER_ENTERING_WORLD" then B.nearbyInstanceOverride=nil end
    if event=="PLAYER_REGEN_ENABLED" and B.nearbyDragInterrupted and B.nearbyFrame then
      B.nearbyDragInterrupted=nil; B.nearbyFrame:StopMovingOrSizing()
    end
    B:SyncNearby()
    if not B:NearbyRunning() then
      if B.db.nearbyEnabled and B.nearbyFrame and not A.Combat() then B.nearbyFrame:Hide() end
      return
    end
    if event=="UNIT_SPELLCAST_SUCCEEDED" then
      if A.Text(unit) and unit=="player" and B:NearbyResultSpell(spellID,true) then B:CancelTimer('nearby-result-fail'); B:SetNearbyResult("ok") end
      B:NearbyCastSucceeded(unit,spellID,message); return
    elseif event=="UNIT_SPELLCAST_FAILED" then
      if A.Text(unit) and unit=='player' and B.nearbyCastAttempt and A.Number(spellID) and B.nearbyCastAttempt.id==spellID then B.nearbyCastAttempt=nil end
      -- The game's reason usually arrives as a UI error just before or after; wait a moment for it.
      if A.Text(unit) and unit=="player" and B:NearbyResultSpell(spellID) then
        local failed=B.nearbyResult; failed.failed=true
        B:StartTimer("nearby-result-fail",.1,function()
          if B.nearbyResult==failed and failed.failed then B:SetNearbyResult("fail",B.nearbyClickError) end
        end)
      end
      return
    elseif event=="UI_ERROR_MESSAGE" then
      if B.nearbyClickAt and GetTime()-B.nearbyClickAt<1 and A.Text(message) then
        -- The game's distance errors are long ("You must be closer...") and get cut off in the row.
        local far={ERR_OUT_OF_RANGE,ERR_SPELL_OUT_OF_RANGE,SPELL_FAILED_OUT_OF_RANGE,ERR_USE_TOO_FAR,ERR_TOO_FAR_TO_INTERACT,ERR_BADATTACKPOS,ERR_UNIT_TOO_FAR}
        for _,text in pairs(far) do if A.Text(text) and message==text then message=B:Text("Out of range"); break end end
        if B.clientLocale=="enUS" and message:lower():find("closer",1,true) then message=B:Text("Out of range") end
        B.nearbyClickError=message
        -- A global UI error has no spell or recipient identity. Keep its reason,
        -- but do not label this row failed without its matching spell failure.
        if B.nearbyResult and B.nearbyResult.state=="pending" and B.nearbyResult.failed then B:SetNearbyResult("fail",message) end
      end
      return
    elseif event=="NAME_PLATE_UNIT_ADDED" then B:TrackNearby(unit); B:ScheduleNearbySettle()
      if A.Combat() then B:UpdateNearbyCombatList() end
    elseif event=="NAME_PLATE_UNIT_REMOVED" and A.Text(unit) then
      B.nearbyUnits[unit]=nil; B:InvalidateAura(unit)
      if not A.Combat() then B:SeedNearby(unit) else B:UpdateNearbyCombatList() end
      -- Preserve arrival order through short nameplate hide/show cycles.
    elseif event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" then
      if event=="PLAYER_REGEN_ENABLED" and B.nearbyDragInterrupted and B.nearbyFrame then
        B.nearbyDragInterrupted=nil; B.nearbyFrame:StopMovingOrSizing()
      end
      if event=="PLAYER_ENTERING_WORLD" then B:SettleSocialAlerts(); if B.ScanFavors and not A.Combat() then B:ScanFavors() end end
      B.nearbyNeedCache={}; B.nearbyUnits={}; B.nearbyOrder={}; if not A.Combat() then B:SeedNearby() end
      B:ScheduleNearbySettle()
    elseif event=="CVAR_UPDATE" then
      if not A.Text(unit) or (unit:lower()~="nameplateshowfriends" and unit:lower()~="nameplateshowfriendlyplayers") then return end
      if not A.Combat() then B:SeedNearby(); B:ScheduleNearbySettle() end
      if B.options and B.UpdateNavStatus then B:UpdateNavStatus() end
    end
    B.nearbySnapshot=nil; B:RequestRefresh("nearby players changed",.12)
  end)
end
function B:WatchNearbyRange()
  if not self:ModuleOn("nearby") then return nil end
  self:CancelTimer("nearby-range")
  local selected=self:RouteTargetToNearby() and A.Call(UnitCanAssist,"player","target")==true
  if not self.db.nearbyEnabled or not self.db.enabled or A.Combat()
    or self:NearbyPauseReason() or (not selected and (not platesOn() or not next(self.nearbyUnits or {}))) then return end
  local safety={}
  local function state(unit)
    return tostring(A.Call(UnitAffectingCombat,unit))..":"..tostring(A.Call(UnitIsPVP,unit))..":"..tostring(A.Call(UnitIsPVPFreeForAll,unit))
  end
  if selected then safety.target=state("target") end
  for unit in pairs(self.nearbyUnits or {}) do safety[unit]=state(unit) end
  self:StartTimer("nearby-range",1,function()
    if A.Combat() or not B.db.nearbyEnabled then return end
    for unit,previous in pairs(safety) do
      if state(unit)~=previous then
        B.nearbySnapshot=nil; B:RequestRefresh("nearby recipient safety changed",.05); return
      end
    end
    for _,probe in pairs(B.nearbyProbes or {}) do
      local unit=probe.action.target
      local range=B:SpellRange(probe.action); range=range==nil and "unknown" or range
      if range~=probe.range or A.Call(UnitGUID,unit)~=probe.action.targetGUID then
        B.nearbySnapshot=nil; B:InvalidateAura(unit); B:RequestRefresh("nearby range changed",.05); return
      end
    end
    B:WatchNearbyRange()
  end)
end
B:RegisterRefreshHook("before",function(self)
  if self.db and self:ModuleOn("nearby") then self:SyncNearby() end
  self.classListPassActive=true; self.refreshClassList=nil; self.nearbyNeedSettingsChecked=nil
  self.nearbySnapshot=nil
end)
B:RegisterRefreshHook("after",function(self)
  if self.db and self:ModuleOn("nearby") and not A.Combat() then
    -- One class list and one set of abilities serve the whole redraw.
    self.classListPassActive=true; self.refreshClassList=nil
    local ok,err=pcall(self.UpdateNearbyWindow,self)
    self.classListPassActive=nil; self.refreshClassList=nil; self.nearbyNeedSettingsChecked=nil
    if not ok then self.nearbySetupError="Nearby window unavailable"; self:AddDiag(self.nearbySetupError) end
    self:WatchNearbyRange()
    if self.db.nearbyEnabled and self.nextWakeDelay then self:ScheduleWake(self.nextWakeDelay+.03,"nearby threshold/retry") end
  end
end)
local validate=B.Validate
function B:Validate(action)
  if action and action.nearby and not action.nearbyTarget and not self:NearbyEntry(action.target,true) then return false,"nearby player no longer eligible" end
  return validate(self,action)
end
local slash=SlashCmdList.BUFFTAP
SlashCmdList.BUFFTAP=function(text)
  if (text or ""):match("^%s*nearby%s*$") then B:ShowNearbySetup(); return end
  return slash(text)
end
function B:NearbyDiagnosticsLines()
  if not self:ModuleOn("nearby") then return {"Nearby module off"} end
  local tracked=0; local plates,setting=plateSetting()
  for _ in pairs(self.nearbyUnits or {}) do tracked=tracked+1 end
  local counts=self.nearbyCounts or {need=0,total=0}
  local out={
    "Nearby: "..(self.db.nearbyEnabled and "on" or "off").." | view: "..(self.db.nearbyShowAll and "all players" or "buffs only").." | buffing: "..(self.db.nearbyBuffing~=false and "on" or "off").." | in combat: "..(self:NearbyKeepsCombat() and "open, invites only" or "hidden"),
    "Nearby players: "..counts.need.." queued / "..counts.total.." detected | tracked: "..tracked.."/40",
    "Nearby nameplates: "..tostring(plates).." ("..setting..")",
    "Nearby casting: exact-name/cast/restore | notifications: quiet",
    "Mana reserve: "..tostring(self.db.nearbyManaFloor or 0).."% | mana read: "..tostring(self.manaReading or "not checked").." | saving: "..tostring(self.manaFloorSaving==true),
  }
  if self.nearbyLastClick then out[#out+1]="Nearby last click: "..self.nearbyLastClick end
  if self.nearbyClickError then out[#out+1]="Nearby client error: "..self.nearbyClickError end
  if self.nearbyLastInvite then out[#out+1]="Nearby last invitation: "..self.nearbyLastInvite end
  if self.nearbyCastError then out[#out+1]="Nearby cast: "..self.nearbyCastError end
  if self.nearbySetupError then out[#out+1]=self.nearbySetupError end
  return out
end
local diagnostics=B.DiagnosticsLines
function B:DiagnosticsLines()
  local out=diagnostics(self)
  local state=self.bgSelfRecovery; local count=0
  for _ in pairs(state and state.covered or {}) do count=count+1 end
  out[#out+1]="BG self rebuff: enabled="..tostring(self.db.bgSelfRecovery==true).." | death recorded="..tostring(state~=nil).." | covered families="..count.." | current unverified="..tostring(self.action and self.action.bgRecovery==true or false)
  local cost=self.CardMagicCostLine and self:CardMagicCostLine(); if cost then out[#out+1]=cost end
  if self.cardMagicError or self.cardMagicMaskError then out[#out+1]="Cast animation: "..tostring(self.cardMagicError or self.cardMagicMaskError) end
  for _,line in ipairs(self:NearbyDiagnosticsLines()) do out[#out+1]=line end
  return out
end
local status=B.Status
function B:Status(verbose)
  status(self,verbose)
  if verbose and DEFAULT_CHAT_FRAME then
    for _,line in ipairs(self:NearbyDiagnosticsLines()) do if self.outputCapture then self.outputCapture[#self.outputCapture+1]=line else DEFAULT_CHAT_FRAME:AddMessage("BuffTap "..line) end end
  end
end
