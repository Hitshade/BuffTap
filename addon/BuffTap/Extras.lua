-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
-- See LICENSE-MPL-2.0.txt.
-- 1.20.0 additions: blacklist, mana floor, ready check and group top-ups, breath timer,
-- pause notes, the copyable report window and the export/import window.
local _,B=...
local A=B.API
local function L(key,...) return B:Text(key,...) end

-- Choice lists for the new selectors.
function B:DismissChoices() return {{key=0,name=L("Until zone change")},{key=5,name=L("%d min",5)},{key=10,name=L("%d min",10)},{key=15,name=L("%d min",15)},{key=30,name=L("%d min",30)}} end
function B:ThankDelayChoices() return {{key=0,name=L("No delay")},{key=2,name=L("1 to 3 sec")},{key=5,name=L("3 to 6 sec")}} end
function B:ChoiceName(list,key) for _,c in ipairs(list) do if c.key==key then return c.name end end; return list[1] and list[1].name or "" end

-- Blacklist ---------------------------------------------------------------
local function lower(text) return type(text)=="string" and text:match("^%s*(.-)%s*$"):lower() or "" end
-- Full name (on Forever: first name and surname), so one "Bob" is never mistaken for another.
function B:UnitFullName(unit)
  local name=type(GetUnitName)=="function" and A.Call(GetUnitName,unit,true) or nil
  if not A.Text(name) or name=="" then
    local ok,first,second=pcall(UnitName,unit)
    if ok and A.Text(first) and first~="" then
      if A.Public(second) and A.Text(second) and second~="" and (not self.IsForever or self:IsForever()) then
        local sep=(Constants and Constants.CharacterNameSeparatorConsts and Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR) or " "
        name=first..(A.Text(sep) and sep or " ")..second
      else
        name=first
      end
    end
  end
  if A.Text(name) and name~="" then return name end
end
-- List scope is independent of profile-specific blacklist rules and settings copies.
local function mergeNames(target,source)
  local added=0
  for name,value in pairs(type(source)=="table" and source or {}) do
    if type(name)=="string" and value==true then
      local key=lower(name)
      if key~="" and #key<=64 and not key:find("[%c|]") and target[key]~=true then target[key]=true; added=added+1 end
    end
  end
  return added
end
function B:AccountBlacklist()
  local global=self.profileDB and self.profileDB.global
  if not global then return nil end
  if type(global.accountBlacklist)~="table" then global.accountBlacklist={version=1,enabled=false,players={},guilds={}} end
  local root=global.accountBlacklist
  if self.normalizedAccountBlacklist~=root then
    local players,guilds={},{}; mergeNames(players,root.players); mergeNames(guilds,root.guilds)
    root.players=players; root.guilds=guilds; root.enabled=root.enabled==true; root.version=1
    self.normalizedAccountBlacklist=root
  end
  return root
end
function B:BlacklistAccountWide()
  local root=self.profileDB and self.profileDB.global.accountBlacklist
  return type(root)=="table" and root.enabled==true
end
function B:BlacklistStore(kind)
  if self:BlacklistAccountWide() then local root=self:AccountBlacklist(); return kind=="guild" and root.guilds or root.players end
  local list=self.db and self.db[kind=="guild" and "blockedGuilds" or "blockedPlayers"]
  return type(list)=="table" and list or {}
end
function B:SetBlacklistAccountWide(enabled)
  if A.Combat() or not self.db then return false end
  local root=self:AccountBlacklist(); if not root then return false end
  if enabled==true then
    mergeNames(root.players,self.db.blockedPlayers); mergeNames(root.guilds,self.db.blockedGuilds)
  end
  root.enabled=enabled==true
  if self.options then self.options.blackCopyNotice=nil end
  self:ApplyBlacklist(); return true
end
function B:MergeBlacklist(kind,source,defer)
  if A.Combat() or not self.db then return false,0 end
  local added=mergeNames(self:BlacklistStore(kind),source)
  self.nearbySnapshot=nil
  if not defer then self:ApplyBlacklist() end
  return true,added
end
function B:CopyBlacklistFromProfile(name)
  if A.Combat() or not self.profileDB or name==self.profileDB:GetCurrentProfile() then return false,0 end
  local source=type(name)=="string" and self.profileDB.sv.profiles[name]
  if type(source)~="table" then return false,0 end
  local count=mergeNames(self:BlacklistStore("player"),source.blockedPlayers)+mergeNames(self:BlacklistStore("guild"),source.blockedGuilds)
  self:ApplyBlacklist(); return true,count
end
function B:BlockReason(unit)
  local d=self.db
  if not d or not A.Text(unit) then return nil end
  local blockedPlayers,blockedGuilds=self:BlacklistStore("player"),self:BlacklistStore("guild")
  if d.blacklistInInstances==false and self:InGroupInstance() then return nil end
  local name=A.Call(UnitName,unit)
  if A.Text(name) and name~="" then
    -- A full-name entry matches that player only; a first-name-only entry (typed by hand) matches anyone with that first name.
    local full=self:UnitFullName(unit)
    if ((full and blockedPlayers[full:lower()]) or blockedPlayers[name:lower()]) then return "blacklisted player" end
    if d.blockIgnored~=false then
      local ignored
      local guid=A.Call(UnitGUID,unit)
      if A.Text(guid) and C_FriendList and type(C_FriendList.IsIgnoredByGuid)=="function" then
        ignored=A.Call(C_FriendList.IsIgnoredByGuid,guid)
      end
      if ignored~=true and C_FriendList and type(C_FriendList.IsIgnored)=="function" then
        ignored=(full and A.Call(C_FriendList.IsIgnored,full)==true) or A.Call(C_FriendList.IsIgnored,name)
      elseif ignored~=true and type(IsIgnored)=="function" then
        ignored=(full and A.Call(IsIgnored,full)==true) or A.Call(IsIgnored,name)
      end
      if ignored==true then return "on your ignore list" end
    end
  end
  if next(blockedGuilds) then
    local guild=A.Call(GetGuildInfo,unit)
    if A.Text(guild) and guild~="" and blockedGuilds[guild:lower()] then return "blacklisted guild" end
  end
end
function B:SetBlocked(kind,name,blocked)
  if A.Combat() or not self.db then return false end
  local key=lower(name); if key=="" or key:find("[%c|]") or #key>64 then return false end
  local list=self:BlacklistStore(kind)
  list[key]=blocked and true or nil
  self:ApplyBlacklist(); return true
end
-- Drop newly blocked players from Nearby straight away.
function B:ApplyBlacklist()
  -- Blocked players stay listed (marked with a red crossed circle) but are never offered anything.
  self.nearbySnapshot=nil
  if self.nearbyFrame and self.UpdateNearbyWindow then self:UpdateNearbyWindow() end
  self:RequestRefresh("blacklist changed",0)
  if self.options and self.options:IsShown() and self.options.activeTab==13 then self:UpdateBlacklistPage() end
end

-- Mana floor: buffing and cleansing players outside your group waits until mana is back above
-- the floor (plus a 5% margin once saving, so it doesn't flicker on and off).
-- WoW Forever can hide your current mana from addons while your maximum stays readable. Then your
-- own spells are the ruler: the game still says which ranks you can afford right now, and their
-- costs bracket your mana.
local MANA=(Enum and Enum.PowerType and Enum.PowerType.Mana) or 0
function B:ManaRuler()
  if self.manaRuler and self.manaRulerBook==self.book then return self.manaRuler end
  local list,seen={},{}
  for _,entry in ipairs(self.book or {}) do
    if not seen[entry.id] then
      seen[entry.id]=true
      local costs=A.Call(C_Spell and C_Spell.GetSpellPowerCost,entry.id)
      if type(costs)=="table" then
        for _,c in ipairs(costs) do
          if type(c)=="table" and A.Public(c.type) and c.type==MANA and A.Number(c.cost) and c.cost>0 then
            list[#list+1]={id=entry.id,cost=c.cost}; break
          end
        end
      end
    end
  end
  table.sort(list,function(a,b) return a.cost<b.cost end)
  self.manaRuler=list; self.manaRulerBook=self.book
  return list
end
-- Your current mana as low,high,how: exact when readable, else bounds from what you can afford
-- (high nil when every ranked spell is affordable). nil when neither is available.
function B:ManaBounds()
  local mana=A.Call(UnitPower,"player",MANA)
  if A.Number(mana) then return mana,mana,"exact" end
  local usable=C_Spell and C_Spell.IsSpellUsable
  if type(usable)~="function" then return nil end
  local low,high,seen=0,nil,false
  for _,spell in ipairs(self:ManaRuler()) do
    local ok,u,noMana=pcall(usable,spell.id)
    if ok and A.Public(u) and A.Public(noMana) then
      if u==true then seen=true; if spell.cost>low then low=spell.cost end
      elseif noMana==true then seen=true; if not high or spell.cost<high then high=spell.cost end end
    end
  end
  if not seen then return nil end
  if high and low>=high then low=0 end
  return low,high,"estimate"
end
function B:ManaFloorReached()
  local floor=self.db and tonumber(self.db.nearbyManaFloor) or 0
  if floor<=0 then self.manaFloorSaving=nil; self.manaReading=nil; return false end
  local now=GetTime()
  if self.manaFloorAt==now and self.manaFloorCached~=nil then return self.manaFloorCached end
  local max=A.Call(UnitPowerMax,"player",MANA)
  local below=false
  if A.Number(max) and max>0 then
    local low,high,how=self:ManaBounds()
    local limit=(self.manaFloorSaving and math.min(100,floor+5) or floor)/100*max
    if not low then self.manaReading="unreadable"
    elseif how=="exact" then below=low<limit; self.manaReading="exact "..math.floor(low/max*100+.5).."%"
    else
      -- Can't afford a spell costing no more than the limit: below. Can afford one costing at
      -- least the limit: above. Otherwise the middle of what is known decides.
      if high and high<=limit then below=true
      elseif low>=limit then below=false
      elseif high then below=(low+high)/2<limit
      else below=false end
      self.manaReading="estimate "..math.floor(low/max*100+.5).."%"..(high and ("-"..math.floor(high/max*100+.5).."%") or "+")
    end
  else self.manaReading="maximum mana unreadable" end
  self.manaFloorSaving=below or nil
  self.manaFloorAt=now; self.manaFloorCached=below
  return below
end

-- Ready checks and long buffs in dungeons top up earlier.
function B:EarlyTopUpSeconds(configured,duration,b)
  -- Utility spells retain their configured timing, without hidden ready-check top-ups.
  if b and self:BuffGroupCapabilities(b).utility then return configured end
  if not A.Number(duration) or duration<=0 then return configured end
  if self.readyCheckUntil and self.db.readyCheckTopUp~=false and GetTime()<self.readyCheckUntil then
    configured=math.max(configured,math.min(300,duration*0.5))
  end
  if duration>=1200 and self:InGroupInstance() then configured=math.max(configured,math.min(300,duration*0.1)) end
  return configured
end

-- Events: ready check, breath timer, zone changes for pause notes.
local events=CreateFrame("Frame")
for _,event in ipairs({"READY_CHECK","READY_CHECK_FINISHED","MIRROR_TIMER_START","MIRROR_TIMER_STOP","ZONE_CHANGED_NEW_AREA","PLAYER_ENTERING_WORLD"}) do pcall(events.RegisterEvent,events,event) end
events:SetScript("OnEvent",function(_,event,timer)
  if not B.db then return end
  if event=="READY_CHECK" then
    if B.db.readyCheckTopUp==false then return end
    B.readyCheckUntil=GetTime()+40; B:InvalidateAura(); B:RequestRefresh("ready check",0)
    B:StartTimer("ready-check-topup",40.1,function() B.readyCheckUntil=nil; B:RequestRefresh("ready check ended",0) end)
  elseif event=="READY_CHECK_FINISHED" then
    if B.readyCheckUntil then B.readyCheckUntil=GetTime()+5; B:StartTimer("ready-check-topup",5.1,function() B.readyCheckUntil=nil; B:RequestRefresh("ready check ended",0) end) end
  elseif event=="MIRROR_TIMER_START" or event=="MIRROR_TIMER_STOP" then
    if timer=="BREATH" then B.underwater=event=="MIRROR_TIMER_START"; B:RequestRefresh("breath timer",0) end
  elseif event=="ZONE_CHANGED_NEW_AREA" then B.pauseNoteShown=nil
  elseif event=="PLAYER_ENTERING_WORLD" then
    -- After a /reload while underwater no START event comes: read the running timers instead.
    local under=false
    for i=1,(MIRRORTIMER_NUMTIMERS or 3) do
      local name=A.Call(GetMirrorTimerInfo,i)
      if name=="BREATH" then under=true end
    end
    B.underwater=under
  end
end)

-- Pause notes: say once per zone why reminders went quiet when it is not obvious.
B:RegisterRefreshHook("after",function(self)
  if self.db and self.db.pauseNotes~=false and self.db.enabled and self.buffDataUnavailable and not self.pauseNoteShown and not A.Combat() then
    self.pauseNoteShown=true
    self.Print(L("Reminders are paused here because the game is not sharing buff information. They resume when it does. Turn this note off under Diagnostics."))
  end
end)

-- Shared text window --------------------------------------------------------
local T=B.OptionsTheme
local function textWindow(name,title)
  local f=CreateFrame("Frame",name,UIParent,"BackdropTemplate")
  f:SetSize(560,420); f:SetPoint("CENTER"); f:SetFrameStrata("FULLSCREEN_DIALOG"); f:SetToplevel(true); f:SetClampedToScreen(true)
  f:EnableMouse(true); f:SetMovable(true); f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart",function(s) s:StartMoving() end); f:SetScript("OnDragStop",function(s) s:StopMovingOrSizing() end)
  -- Same window, title, close glyph, card and scroll bar styling as the settings window.
  T.Surface(f,"window"); T.Shadow(f,18,.55)
  f.title=f:CreateFontString(nil,"OVERLAY"); f.title:SetFontObject(T.fonts and T.fonts.Title or GameFontNormalLarge); f.title:SetPoint("TOPLEFT",18,-16); f.title:SetText(L(title))
  local close=CreateFrame("Button",nil,f,"BackdropTemplate"); close:SetSize(26,26); close:SetPoint("TOPRIGHT",-10,-10)
  T.Variant(close,"danger"); close.glyph=close:CreateTexture(nil,"ARTWORK"); close.glyph:SetPoint("CENTER"); T.Glyph(close.glyph,"close",14,.80,.82,.86)
  close:SetScript("OnClick",function() f:Hide() end)
  local card=CreateFrame("Frame",nil,f,"BackdropTemplate"); card:SetPoint("TOPLEFT",14,-72); card:SetPoint("BOTTOMRIGHT",-14,52); T.Surface(card,"card")
  local scroll=CreateFrame("ScrollFrame",nil,card,"UIPanelScrollFrameTemplate"); scroll:SetPoint("TOPLEFT",10,-8); scroll:SetPoint("BOTTOMRIGHT",-30,8)
  if T.ScrollBar then T.ScrollBar(scroll) end
  if T.SmoothWheel then T.SmoothWheel(scroll,36) end
  local box=CreateFrame("EditBox",nil,scroll); box:SetMultiLine(true); box:SetAutoFocus(false); box:SetFontObject(GameFontHighlightSmall)
  box:SetWidth(480); box:SetMaxLetters(0); box:SetScript("OnEscapePressed",function(s) s:ClearFocus() end)
  scroll:SetScrollChild(box); f.box=box; f.scroll=scroll
  f:SetScript("OnEvent",function(s) s:Hide() end); f:RegisterEvent("PLAYER_REGEN_DISABLED")
  if name then UISpecialFrames[#UISpecialFrames+1]=name end
  return f
end
local function button(parent,text,x,y,width,onClick,anchor,variant)
  local b=CreateFrame("Button",nil,parent,"BackdropTemplate"); b:SetSize(width,28); b:SetPoint(anchor or "TOPLEFT",x,y); b:SetText(L(text))
  T.Variant(b,variant)
  b:SetScript("OnClick",function() if not A.Combat() then onClick() end end)
  return b
end
local function setText(f,text) f.box:SetText(text or ""); f.box:HighlightText(); f.box:SetFocus(); if f.scroll.SetVerticalScroll then f.scroll:SetVerticalScroll(0) end end

-- Report window: runs the debug commands and collects their output for copying.
local function names()
  local found={}
  -- First names and surnames (Forever), so "Hide player names" also hides surnames.
  local function add(unit)
    local ok,n,surname=pcall(UnitName,unit)
    if ok and A.Text(n) and #n>1 then found[n]=true end
    if ok and A.Text(surname) and #surname>1 then found[surname]=true end
  end
  add("player"); add("target"); add("pet")
  -- Players named in BuffTap's own status lines (last Nearby click, invitations, thanks) may have
  -- walked away since; hide them too.
  for name in pairs(B.reportNames or {}) do
    for part in tostring(name):gmatch("[^%s%-]+") do if #part>1 then found[part]=true end end
  end
  -- Saved remembered players (Soulstone, Oath) may be absent from the group; hide them too.
  local function addSaved(value)
    if type(value)~="string" or value=="" or #value>128 or value:find("[%c|]") then return end
    found[value]=true
    for part in value:gmatch("[^%s%-]+") do if #part>1 then found[part]=true end end
  end
  if B.db then
    addSaved(B.db.soulstoneAssigned)
    if type(B.db.oathAssigned)=="table" then addSaved(B.db.oathAssigned.name) else addSaved(B.db.oathAssigned) end
  end
  for i=1,4 do add("party"..i) end
  for i=1,40 do add("raid"..i); add("nameplate"..i) end
  local list={}; for n in pairs(found) do list[#list+1]=n end
  table.sort(list,function(a,b) return #a>#b end)
  return list
end
function B:CaptureOutput(run)
  self.outputCapture={}
  local ok,err=pcall(run)
  local lines=self.outputCapture; self.outputCapture=nil
  if not ok then lines[#lines+1]="Error: "..tostring(err) end
  return lines
end
-- Explicit snapshot only. No subscriptions, predictions, casts or preference writes.
function B:BuffInspectorLines()
  local out={"Your active buffs (read-only snapshot). Coverage lists recognition, not stacking compatibility."}
  if A.Combat() then out[#out+1]="Unavailable in combat; no stored buff snapshot is shown."; return out end
  local auras=self:GetAuras("player",true,true)
  if not auras then out[#out+1]="Buff information unavailable; nothing inferred."; return out end
  if auras.incomplete or auras.timingRestricted then out[#out+1]="Partial information: unreadable effects or timing are omitted/marked unknown." end
  local class=A.Class("player")
  local sets={}
  for _,def in ipairs(self.Buffs or {}) do
    if (def.class==class or def.class=="ALL") and not def.singleKey then
      local id=def.ranks and def.ranks[1]
      if id then
        local name=A.Call(C_Spell and C_Spell.GetSpellName,id)
        local ids,names=self:BuffCoverage(def,{id=id,name=A.Text(name) and name or def.name})
        sets[#sets+1]={ids=ids,names=names,label=def.name..(self:Enabled(def) and " [on]" or " [off]")}
      end
    end
  end
  for _,family in ipairs(self.ConsumableFamilies or {}) do
    if not family.multi and self:ConsumableFamilySelected(family) then
      local ids,names=self:ConsumableCoverage(family)
      sets[#sets+1]={ids=ids,names=names,label=(family.parent and (family.parent.name..": ") or "")..family.name..
        (self:ConsumableFamilyEnabled(family) and " [on]" or " [off]")}
    end
  end
  for _,aura in ipairs(auras) do
    local name=A.Text(aura.name) and aura.name or "Unknown name"
    local matches={}
    local normalized=name:lower():gsub("%s*%b()$","")
    for _,set in ipairs(sets) do
      if (aura.spellId and set.ids[aura.spellId]) or set.names[normalized] then matches[#matches+1]=set.label end
    end
    local rank=aura.spellId and A.Call(C_Spell and C_Spell.GetSpellSubtext,aura.spellId)
    local caster=A.Text(aura.sourceUnit) and aura.sourceUnit or nil
    if caster and caster~="player" and caster~="pet" and not caster:match("^party%d+$") and not caster:match("^raid%d+$") then caster="other unit" end
    local remaining=A.Number(aura.expirationTime) and (aura.expirationTime==0 and "no expiration" or string.format("%.0fs",math.max(0,aura.expirationTime-GetTime()))) or "unknown"
    out[#out+1]=name.." | spell "..tostring(aura.spellId or "unknown").." | "..(A.Text(rank) and rank~="" and rank or "rank unavailable")..
      " | caster "..(caster or "unknown").." | stacks/charges "..tostring(aura.applications or "unknown").." | remaining "..remaining
    out[#out+1]="  Recognized by: "..(#matches>0 and table.concat(matches,", ") or "no class-buff or selected-consumable match")
  end
  if #auras==0 then out[#out+1]="No readable helpful buffs." end
  return out
end

-- "Why nothing is showing": the first answer a player needs when no reminder appears.
-- Reads only state BuffTap already holds; it casts nothing and changes no setting.
local WHY_REASONS={
  ["disabled"]="BuffTap is switched off (window header or /bt toggle).",
  ["loading"]="BuffTap is still settling after a load or zone change; it clears in a few seconds.",
  ["temporary pause"]="Reminders are temporarily paused. Resume them from the minimap menu.",
  ["editing reminder"]="The reminder is being moved; it returns when editing ends.",
  ["mounted"]="You are mounted, and reminders pause while mounted.",
  ["resting"]="You are resting in a city or inn, and reminders pause there (Nearby can still offer buffs if Buff while resting is on).",
  ["stealthed"]="You are stealthed; any cast would break it.",
  ["dead / ghost / player unavailable"]="You are dead, a ghost, or the game is not reporting your character.",
  ["casting / channeling"]="You are casting or channeling right now.",
  ["eating"]="You are eating or drinking; reminders wait until it ends.",
  ["nothing actionable"]="Every buff you track is up, or nothing you track applies right now. This is the normal quiet state.",
  ["not enough mana"]="A buff is due, but you do not have the mana for it.",
  ["waiting for cooldown"]="A buff is due, but its spell is on cooldown.",
}
function B:WhyNothingLines()
  local out={}
  local function line(text) out[#out+1]=text end
  local function row(ok,good,bad) line((ok and "OK     " or "CHECK  ")..(ok and good or bad)) end
  local db=self.db
  if not db then return {"Settings are not loaded yet."} end
  local inCombat=A.Combat()==true
  local reason=self.reason
  if inCombat then
    line("Right now: you are in combat. BuffTap reads nothing and changes nothing until combat ends.")
  elseif self.action then
    line("Right now: a reminder is available ("..tostring(self.action.name or "unknown")..").")
    if not self:ReminderShown() then line("But the reminder icon is hidden: turn on Show icon under Customization.") end
  else
    local why=WHY_REASONS[tostring(reason)]
    line("Right now: "..(why or ("no reminder. Last reason: "..tostring(reason or "none yet")..".")))
  end
  line("")
  row(db.enabled==true,"BuffTap is on.","BuffTap is switched off. Turn it on in the window header or with /bt toggle.")
  row(self:ReminderShown(),"The reminder icon is allowed to show.","Show icon is off under Customization, so an available reminder stays hidden.")
  local pause=self:ReminderPauseReason()
  row(not pause,"No pause is active.","Paused: "..tostring(pause)..".")
  row(A.Call(UnitIsDeadOrGhost,"player")==false,"Your character is alive.","Your character is dead, a ghost, or unreadable.")
  row(not self.setupError,"Reminder button is set up.","Setup problem: "..tostring(self.setupError))
  row(not self.bookIssue,"Spellbook read is complete.","Spellbook is not fully read yet: "..tostring(self.bookIssue))
  row(not self.buffDataUnavailable,"The game is sharing buff information.","The game is not sharing buff information here, so missing buffs cannot be assumed.")
  row(not self.ownershipUnavailable,"Blessing ownership is readable.","Blessing ownership is unreadable, so replacing your own blessing is blocked.")
  row(not self.pvpBlocked,"PvP protection is not blocking anyone.","PvP protection blocked a flagged or unknown-status recipient.")
  row(not self.deferredBlocked,"No recipient is waiting on a retry.","A recipient failed recently; BuffTap retries automatically.")
  row(not self.manaBlocked,"Mana is not blocking a buff.","A buff is due but mana is too low.")
  row(not self.cooldownBlocked,"No buff is waiting on a cooldown.","A buff is due but its spell is on cooldown.")
  row(not self.lastError,"No error recorded.","Last error: "..tostring(self.lastError))
  for source,err in pairs(self.maintenanceErrors or {}) do row(false,"","Last "..source.." selection error: "..tostring(err)) end
  local okList,list=pcall(self.ClassList,self)
  local count=okList and type(list)=="table" and #list or 0
  row(count>0,count.." buffs exist for your class.","No class buffs are loaded for your class yet.")
  local group=A.Call(IsInRaid)==true and "raid" or A.Call(IsInGroup)==true and "party" or "solo"
  line("INFO   Grouping: "..group.." | group casts "..(db.group==false and "off" or "on").." | Nearby "..(db.nearbyEnabled and "on" or "off").." | friendly target "..(db.friendlyTarget and "on" or "off"))
  return out
end

-- Full check-up: every report BuffTap has, in one box, so a bug report needs one copy.
function B:CheckupLines()
  local out={}
  local function add(title,lines)
    out[#out+1]=""; out[#out+1]="== "..title.." =="
    for _,line in ipairs(lines or {}) do out[#out+1]=tostring(line) end
  end
  local okBuild,build,_,_,interface=pcall(GetBuildInfo)
  if not okBuild then build,interface=nil,nil end
  local class=A.Class("player")
  local okInstance,inInstance,instanceType=pcall(IsInInstance)
  if not okInstance or not A.Public(inInstance) or not A.Public(instanceType) then inInstance,instanceType=nil,nil end
  local group=A.Call(IsInRaid)==true and "raid" or A.Call(IsInGroup)==true and "party" or "solo"
  add("Game",{"Client "..tostring(build).." ("..tostring(interface)..") | locale "..tostring(A.Call(GetLocale)),
    "Class "..tostring(class).." | level "..tostring(A.Call(UnitLevel,"player")).." | "..group
      .." | instance "..tostring(inInstance==true and instanceType or "none").." | resting "..tostring(A.Call(IsResting)==true)
      .." | combat "..tostring(A.Combat()==true),
    "Friendly nameplates "..tostring(self.FriendlyPlatesState and self:FriendlyPlatesState())})
  local function safe(fn) local ok,lines=pcall(fn); if ok then return lines end; return {"(unavailable: "..tostring(lines)..")"} end
  if not A.Combat() then pcall(self.Refresh,self,true) end
  add("Why nothing is showing",safe(function() return self:WhyNothingLines() end))
  add("Diagnostics",safe(function() return self:DiagnosticsLines() end))
  add("Active buffs",safe(function() return self:BuffInspectorLines() end))
  add("Debug",safe(function() return self:CaptureOutput(function() B:Status(true) end) end))
  add("Nearby",safe(function() return self:NearbyDiagnosticsLines() end))
  add("Talents and spec",safe(function() return self:SpecProbeLines() end))
  add("Maintenance and carried bags",safe(function() return self:MaintenanceProbeLines() end))
  add("Combat cleansing",safe(function() return self:CombatCleanseProbeLines() end))
  add("Supplies",safe(function() return self:CaptureOutput(function() B:ReportSupplies() end) end))
  add("Settings (import string, without your blacklist)",safe(function()
    local count=function(t) local n=0; for _ in pairs(t or {}) do n=n+1 end; return n end
    return {"Blacklist: "..count(self:BlacklistStore("player")).." players, "..count(self:BlacklistStore("guild")).." guilds (names left out)",self:ExportSettings(true)}
  end))
  return out
end
function B:ReportText(kind,hideNames)
  local lines
  if kind=="checkup" then lines=self:CheckupLines()
  elseif kind=="status" then lines=self:CaptureOutput(function() B:Status(false) end)
  elseif kind=="debug" then lines=self:CaptureOutput(function() B:Status(true) end)
  elseif kind=="supplies" then lines=self:CaptureOutput(function() B:ReportSupplies() end)
  elseif kind=="nearby" then lines=self:NearbyDiagnosticsLines()
  elseif kind=="buffs" then lines=self:BuffInspectorLines()
  elseif kind=="why" then lines=self:WhyNothingLines()
  elseif kind=="live" then lines=self:DiagnosticsLines()
  else
    if not A.Combat() then self:Refresh(true) end
    lines=self:DiagnosticsLines()
  end
  local text="BuffTap "..tostring(self.version).." | "..L(kind=="checkup" and "Full check-up" or kind=="status" and "Status" or kind=="debug" and "Debug" or kind=="supplies" and "Supplies" or kind=="nearby" and "Nearby" or kind=="buffs" and "Active buffs" or kind=="why" and "Why nothing is showing" or "Diagnostics").."\n"..table.concat(lines or {},"\n")
  text=text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
  if hideNames then
    -- Redact profile name in place so common words like "Default" or "Raid" never corrupt the whole report.
    text=text:gsub("(| profile=)([^\r\n]+)","%1Profile1")
    -- UTF-8/C-locale safe word boundaries: non-ASCII bytes (>= 0x80) are outside %w in C locale,
    -- whereas %s/%p/%c are strictly ASCII delimiters.
    for i,n in ipairs(names()) do
      local escaped=n:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]","%%%0")
      text=text:gsub("%f[^%s%p%c]"..escaped.."%f[%s%p%c]","Player"..i)
    end
  end
  return text
end
function B:ShowReport(kind)
  if A.Combat() then self.Print(L("Settings are available after combat.")); return end
  self:Options(); if self.options and self.options.selectTab then self.options.selectTab(11) end
  self:ShowDiagnosticsReport(kind or "diagnostics")
end
-- Diagnostics page: Select all marks everything for Ctrl+C.
function B:SelectDiagnosticsText()
  local f=self.options; if not f then return end
  local text=f.discoveryScroll and f.discoveryScroll:IsShown() and f.discoveryReport or f.diagText
  if text then text:SetFocus(); text:HighlightText(); text.allMarked=true end
end
-- Every captured report opens the same way. Nothing is marked, so a few lines can be picked with the mouse.
function B:ShowCapturedText(text)
  local f=self.options; local report=f.discoveryReport
  report:ClearFocus(); report.snapshotText=text; report:SetText(text)
  if f.resizeDiscoveryReport then f.resizeDiscoveryReport() end
  f.diagText:Hide(); f.diagScroll:Hide(); f.discoveryScroll:Show(); f.discoveryScroll:SetVerticalScroll(0)
  report:HighlightText(0,0); report:SetCursorPosition(0); report.allMarked=nil
end

function B:ShowDiagnosticsReport(kind)
  local f=self.options; if A.Combat() or not f or not f.discoveryReport then return end
  self:ShowCapturedText(self:ReportText(kind,self.reportHideNames~=false))
end

-- Export and import window.
function B:ShowSettingsTransfer(mode)
  if A.Combat() then self.Print(L("Settings are available after combat.")); return end
  if not self.transferWindow then
    local f=textWindow("BuffTapTransfer","Export settings"); self.transferWindow=f
    f.hint=f:CreateFontString(nil,"OVERLAY","GameFontDisableSmall"); f.hint:SetPoint("TOPLEFT",18,-46); f.hint:SetWidth(520); f.hint:SetJustifyH("LEFT")
    f.status=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); f.status:SetPoint("BOTTOMLEFT",18,22); f.status:SetWidth(330); f.status:SetJustifyH("LEFT")
    f.import=button(f,"Import",-126,14,110,function()
      local ok,msg=B:ImportSettings(f.box:GetText())
      f.status:SetText(msg); if ok then B.Print(msg); if B.options and B.options:IsShown() then B:Options() end end
    end,"BOTTOMRIGHT")
    button(f,"Close",-16,14,90,function() f:Hide() end,"BOTTOMRIGHT")
  end
  local f=self.transferWindow
  self:HideOptionsPopups(); f.status:SetText("")
  if mode=="import" then
    f.title:SetText(L("Import settings")); f.hint:SetText(L("Paste a BuffTap settings string, then press Import. Buff settings only import onto the same class."))
    f.import:Show(); f:Show(); f:Raise(); f.box:SetText(""); f.box:SetFocus()
  else
    f.title:SetText(L("Export settings")); f.hint:SetText(L("Press Ctrl+C to copy. The string holds this profile's settings and this class's buff setup."))
    f.import:Hide(); f:Show(); f:Raise(); setText(f,self:ExportSettings())
  end
end

-- Move BuffTap frames: the same movers Blizzard's Edit Mode shows, without opening Edit Mode
-- (an addon opening Edit Mode can cause blocked-action errors later), plus a Done bar.
function B:MoveAllFrames(returnView)
  if A.Combat() then self.Print(L("Settings are available after combat.")); return end
  if not self.movingFrames then
    local snapshot={db=self.db,profile=self.profileDB and self.profileDB.profile,values={}}
    for _,key in ipairs({"x","y","nearbyX","nearbyY","campX","campY","supplyX","supplyY","placeWindowX","placeWindowY","manualConsumablesX","manualConsumablesY","cardX","cardY"}) do
      snapshot.values[key]={value=self.db[key]}
    end
    if self.CombatGridSettings then
      -- What is saved, not where it ends up: a place that was never chosen stays that way after Cancel.
      local g=type(self.db.combatGrid)=="table" and self.db.combatGrid or {}; snapshot.combatGrid={x=g.x,y=g.y,follow=g.follow}
    end
    local own=type(self.db.combatSelf)=="table" and self.db.combatSelf or {}; snapshot.combatSelf={x=own.x,y=own.y}
    self.movePositionSnapshot=snapshot
  end
  local bar=self.moveDoneBar
  if not bar then
    bar=CreateFrame("Frame","BuffTapMoveDone",UIParent,"BackdropTemplate"); self.moveDoneBar=bar
    bar:SetSize(380,80); bar:SetPoint("TOP",UIParent,"TOP",0,-120); bar:SetFrameStrata("FULLSCREEN_DIALOG")
    T.Surface(bar,"window"); T.Shadow(bar,14,.5)
    local text=bar:CreateFontString(nil,"OVERLAY","GameFontHighlight"); text:SetPoint("TOP",0,-12); text:SetText(L("Drag BuffTap's frames, then press Done."))
    local done=CreateFrame("Button",nil,bar,"BackdropTemplate"); done:SetSize(140,28); done:SetPoint("BOTTOMLEFT",40,10); done:SetText(L("Done")); T.Variant(done,"primary")
    done:SetScript("OnClick",function() B:FinishMovingFrames() end)
    local cancel=CreateFrame("Button",nil,bar,"BackdropTemplate"); cancel:SetSize(140,28); cancel:SetPoint("BOTTOMRIGHT",-40,10); cancel:SetText(L("Cancel")); T.Variant(cancel,"secondary")
    cancel:SetScript("OnClick",function() B:FinishMovingFrames(true) end)
    bar.done=done; bar.cancel=cancel
    bar:SetScript("OnEvent",function() B:FinishMovingFrames(false,true) end); bar:RegisterEvent("PLAYER_REGEN_DISABLED")
  end
  self.moveReturnView=returnView or "binding"
  self.movingFrames=true; self:SetEditModeActive(true); bar:Show()
end
function B:FinishMovingFrames(cancel,enteringCombat)
  if cancel and (enteringCombat or A.Combat()) then return false end
  if self.moveDoneBar then self.moveDoneBar:Hide() end
  if not self.movingFrames then return end
  self.movingFrames=nil; self:SetEditModeActive(false,enteringCombat)
  local snapshot=self.movePositionSnapshot; self.movePositionSnapshot=nil
  if cancel and snapshot and snapshot.db==self.db and snapshot.profile==(self.profileDB and self.profileDB.profile) then
    for key,saved in pairs(snapshot.values) do self.db[key]=saved.value end
    if type(self.db.combatSelf)=="table" then self.db.combatSelf.x=snapshot.combatSelf.x; self.db.combatSelf.y=snapshot.combatSelf.y end
    if snapshot.combatGrid then
      self.db.combatGrid=self.db.combatGrid or {}
      for _,key in ipairs({"x","y","follow"}) do self.db.combatGrid[key]=snapshot.combatGrid[key] end
      if self.ScheduleCombatGridSync then self:ScheduleCombatGridSync() end
    end
    self.appearance=nil; self:Refresh(false)
    if self.UpdateNearbyWindow then self:UpdateNearbyWindow() end
    if self.UpdateCamping then self:UpdateCamping() end
    if self.UpdateSupplyBadge then self:UpdateSupplyBadge() end
    if self.UpdatePlaceOffers then self:UpdatePlaceOffers() end
  end
  if not enteringCombat and not A.Combat() then
    self:Options()
    if self.moveReturnView=="cleanse-combat" then
      if self.options and self.options.selectTab then self.options.selectTab(14) end
      self:SetCleanseView("combat")
    elseif self.moveReturnView=="place" then self:ShowPlaceOptions()
    else
      if self.options and self.options.selectTab then self.options.selectTab(8) end
      if self.SetAppearanceView then self:SetAppearanceView(self.moveReturnView or "binding") end
    end
  end
end

local NEARBY_BIND_SAFETY=[[if newstate == "blocked" then self:ClearBindings() end]]
local NEARBY_BIND_DRIVER="[combat][@player,dead][mounted][vehicleui][petbattle] blocked; ready"

-- Optional Nearby key: bound to the row holding the first ready buff, so it uses the row's own checks.
function B:ApplyNearbyBinding()
  if not self:ModuleOn("nearby") then return end
  if A.Combat() or type(ClearOverrideBindings)~="function" then return end
  local owner=self.nearbyBindingOwner
  if not owner then
    local ok,frame=pcall(CreateFrame,"Frame",nil,UIParent,"SecureHandlerStateTemplate")
    if not ok or not frame then return end
    if not pcall(frame.SetAttribute,frame,"_onstate-safety",NEARBY_BIND_SAFETY)
      or type(RegisterStateDriver)~="function"
      or not pcall(RegisterStateDriver,frame,"safety",NEARBY_BIND_DRIVER) then
      return
    end
    owner=frame; self.nearbyBindingOwner=owner
    owner:HookScript("OnAttributeChanged",function(_,key)
      if key=="state-safety" then
        B.nearbyBindingSignature=nil; B.nearbyBoundRow=nil
        if not A.Combat() then B:RequestRefresh("nearby binding safety",0) end
      end
    end)
  end
  if owner:GetAttribute("state-safety")~="ready" then
    self.nearbyBindingSignature=nil; self.nearbyBoundRow=nil
    pcall(ClearOverrideBindings,owner)
    return
  end
  local keys=self.db and self.db.nearbyKeys or {}
  local target=#keys>0 and self:NearbyBindingRow() or nil
  local signature=target and (target:GetName() or "").."|"..table.concat(keys,",") or ""
  if signature==(self.nearbyBindingSignature or "") then return end
  self.nearbyBindingSignature=signature; self.nearbyBoundRow=target
  pcall(ClearOverrideBindings,owner)
  if target and target:GetName() then
    for _,key in ipairs(keys) do pcall(SetOverrideBindingClick,owner,true,key,target:GetName(),"LeftButton") end
  end
end
local updateNearby=B.UpdateNearbyWindow
function B:UpdateNearbyWindow(...)
  if not self:ModuleOn("nearby") then return end
  local a,b,c=updateNearby(self,...)
  if self.db.nearbySeparateMacro==true and not self.nearbyMacroButton then self:CreateNearbyMacroButton() end
  self:ApplyNearbyBinding()
  return a,b,c
end

-- Right-click menu on a Nearby name.
local function whisper(name) local send=ChatFrameUtil and ChatFrameUtil.SendTell or ChatFrame_SendTell; if type(send)=="function" then pcall(send,name) end end
local function invite(name)
  if C_PartyInfo and type(C_PartyInfo.InviteUnit)=="function" then pcall(C_PartyInfo.InviteUnit,name)
  elseif type(InviteUnit)=="function" then pcall(InviteUnit,name) end
end
local function ignore(name)
  if C_FriendList and type(C_FriendList.AddIgnore)=="function" then pcall(C_FriendList.AddIgnore,name)
  elseif type(AddIgnore)=="function" then pcall(AddIgnore,name) end
end
function B:ShowNearbyMenu(row)
  local entry=row and row.entry; if A.Combat() or not entry or not A.Text(entry.name) then return end
  local name=(entry.unit and A.Call(UnitGUID,entry.unit)==entry.guid and self:UnitFullName(entry.unit)) or entry.name
  local guild=entry.unit and A.Call(GetGuildInfo,entry.unit)
  if not A.Text(guild) or guild=="" then guild=nil end
  local m=self.nearbyMenu
  if not m then
    m=CreateFrame("Frame","BuffTapNearbyMenu",UIParent,"BackdropTemplate"); self.nearbyMenu=m
    m:SetFrameStrata("FULLSCREEN_DIALOG"); m:SetClampedToScreen(true); m:EnableMouse(true); m:SetWidth(190)
    T.Surface(m,"menu")
    m.title=m:CreateFontString(nil,"OVERLAY","GameFontNormal"); m.title:SetPoint("TOPLEFT",10,-8); m.title:SetWidth(170); m.title:SetJustifyH("LEFT"); m.title:SetWordWrap(false)
    m.items={}
    m:SetScript("OnEvent",function(s) s:Hide() end); m:RegisterEvent("PLAYER_REGEN_DISABLED")
    UISpecialFrames[#UISpecialFrames+1]="BuffTapNearbyMenu"
  end
  local items={
    {L("Whisper"),function() whisper(name) end},
    {L("Invite to group"),function() invite(name) end},
    {L("Add to ignore list"),function() ignore(name); B:ApplyBlacklist() end},
  }
  -- Already listed: offer the way back instead.
  local players=B:BlacklistStore("player")
  local listedKey=(players[name:lower()] and name) or (players[entry.name:lower()] and entry.name)
  items[#items+1]=listedKey and {L("Remove from blacklist"),function() B:SetBlocked("player",listedKey,false) end} or {L("Blacklist player"),function() B:SetBlocked("player",name,true) end}
  if guild then
    local guildListed=B:BlacklistStore("guild")[guild:lower()]
    items[#items+1]=guildListed and {L("Remove guild from blacklist: %s",guild),function() B:SetBlocked("guild",guild,false) end} or {L("Blacklist guild: %s",guild),function() B:SetBlocked("guild",guild,true) end}
  end
  items[#items+1]={L("Cancel"),function() end}
  for i,spec in ipairs(items) do
    local b=m.items[i]
    if not b then
      b=CreateFrame("Button",nil,m); b:SetSize(178,22); b:SetPoint("TOPLEFT",6,-28-(i-1)*22); m.items[i]=b
      b.hl=b:CreateTexture(nil,"HIGHLIGHT"); b.hl:SetAllPoints(); b.hl:SetColorTexture(.75,.60,.25,.18)
      b.text=b:CreateFontString(nil,"OVERLAY","GameFontHighlight"); b.text:SetPoint("LEFT",6,0); b.text:SetWidth(166); b.text:SetJustifyH("LEFT"); b.text:SetWordWrap(false)
    end
    b.text:SetText(spec[1]); b:SetScript("OnClick",function() m:Hide(); if not A.Combat() then spec[2]() end end); b:Show()
  end
  for i=#items+1,#m.items do m.items[i]:Hide() end
  m.title:SetText(name); m:SetHeight(34+#items*22)
  m:ClearAllPoints()
  local x,y; if type(GetCursorPosition)=="function" then x,y=GetCursorPosition() end
  local scale=UIParent:GetEffectiveScale()
  if A.Number(x) and A.Number(y) and A.Number(scale) and scale>0 then m:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",x/scale,y/scale) else m:SetPoint("CENTER") end
  m:Show(); m:Raise()
end

-- Blacklist page in the options window.
function B:UpdateBlacklistPage()
  local f=self.options; if not f or not f.blackLists then return end
  self:UpdateBlacklistTarget()
  f.blackIgnored:SetChecked(self.db.blockIgnored~=false); f.blackTargets:SetChecked(self.db.blacklistTargets~=false); f.blackInstances:SetChecked(self.db.blacklistInInstances==false)
  if f.blackShared then
    f.blackShared:SetChecked(self:BlacklistAccountWide())
    local profiles=self.profileDB.sv.profiles
    if f.blackCopySource==self.profileDB:GetCurrentProfile() or type(profiles[f.blackCopySource])~="table" then f.blackCopySource=nil end
    f.blackSource:SetText(f.blackCopySource and self:ProfileLabel(f.blackCopySource) or L("Copy from profile..."))
    f.blackCopy:SetEnabled(f.blackCopySource~=nil and not A.Combat())
    f.blackScopeHint:SetText(f.blackCopyNotice or L(self:BlacklistAccountWide() and "Shared across your characters. Each profile's original list is kept." or "Using this profile's list. Copy adds entries without replacing your blacklist."))
  end
  for _,list in ipairs(f.blackLists) do
    local names={}
    for name in pairs(self:BlacklistStore(list.kind)) do names[#names+1]=name end
    table.sort(names)
    list.title:SetText(L(list.kind=="guild" and "Guilds (%d)" or "Players (%d)",#names)); B.OptionsTheme.SectionTitle(list.title)
    for i,name in ipairs(names) do local row=f.blackRow(list,i); row.name=name; row.text:SetText(name); row:Show() end
    for i=#names+1,#list.rows do list.rows[i].name=nil; list.rows[i]:Hide() end
    list.child:SetHeight(math.max(list.scroll:GetHeight(),#names*32)); list.empty:SetShown(#names==0)
  end
end
-- Who the Block buttons would act on: the player you have targeted now.
function B:UpdateBlacklistTarget()
  local f=self.options; if not f or not f.blackTargetLabel then return end
  local name=self:UnitFullName("target") or A.Call(UnitName,"target")
  local player=A.Call(UnitIsPlayer,"target")==true and A.Text(name)
  local guild=player and A.Call(GetGuildInfo,"target") or nil
  guild=A.Text(guild) and guild~="" and guild or nil
  local text,muted
  if player then text=guild and (name.."  <"..guild..">") or name
  elseif A.Text(name) then text=L("%s is not a player",name); muted=true
  else text=L("No target selected"); muted=true end
  f.blackTargetLabel:SetText(text)
  local color=muted and B.OptionsTheme.muted or B.OptionsTheme.text
  if color then f.blackTargetLabel:SetTextColor(color[1],color[2],color[3]) end
  if f.blackTarget then f.blackTarget:SetEnabled(player and true or false) end
  if f.blackTargetGuild then f.blackTargetGuild:SetEnabled(guild~=nil) end
end
function B:ShowBlacklist()
  if A.Combat() then self.Print(L("Settings are available after combat.")); return end
  self:Options(); if self.options and self.options.selectTab then self.options.selectTab(13) end
end

-- Combat probe: /bt combatprobe records, during the next fight, whether Forever still lets
-- addons read who cast your buffs and send emotes. Results print once combat ends. Nothing is cast or sent.
local function secretFlag(v) if issecretvalue then local ok,r=pcall(issecretvalue,v); return ok and r==true end; return false end
function B:CombatProbeReading(label)
  local r={label=label,combat=InCombatLockdown and InCombatLockdown() or false}
  local ok,lock=pcall(function() return C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() end)
  r.chatLock=ok and (secretFlag(lock) and "secret" or tostring(lock)) or "error"
  local kind=Enum and Enum.AddOnRestrictionType and Enum.AddOnRestrictionType.Chat
  local ok2,state=pcall(function() return C_RestrictedActions and C_RestrictedActions.GetAddOnRestrictionState and C_RestrictedActions.GetAddOnRestrictionState(kind) end)
  r.chatState=ok2 and (secretFlag(state) and "secret" or tostring(state)) or "error"
  r.auras,r.other,r.casterSecret,r.expirySecret,r.nameSecret=0,0,0,0,0
  local getAura=C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
  if type(getAura)=="function" then
    for i=1,40 do
      local ok3,a=pcall(getAura,"player",i,"HELPFUL")
      if not ok3 then break end
      if secretFlag(a) then
        r.auras=r.auras+1; r.casterSecret=r.casterSecret+1; r.expirySecret=r.expirySecret+1
      elseif type(a)~="table" then
        break
      else
        r.auras=r.auras+1
        local okSrc,src=pcall(function() return a.sourceUnit end)
        if not okSrc or secretFlag(src) then r.casterSecret=r.casterSecret+1
        elseif type(src)=="string" and src~="player" then
          r.other=r.other+1
          local ok4,name=pcall(UnitName,src); if not ok4 or secretFlag(name) then r.nameSecret=r.nameSecret+1 end
        end
        local okExp,exp=pcall(function() return a.expirationTime end)
        if not okExp or secretFlag(exp) then r.expirySecret=r.expirySecret+1 end
      end
    end
  end
  return r
end
function B:ArmCombatProbe()
  self.combatProbe={armed=true,readings={}}
  self.Print(self:Text("Combat probe armed. Get into a fight (ideally with a buff from another player on you); results print when combat ends."))
  if not self.combatProbeFrame then
    local f=CreateFrame("Frame"); self.combatProbeFrame=f
    f:RegisterEvent("PLAYER_REGEN_DISABLED"); f:RegisterEvent("PLAYER_REGEN_ENABLED"); f:RegisterUnitEvent("UNIT_AURA","player")
    f:SetScript("OnEvent",function(_,event)
      local p=B.combatProbe; if not p or not p.armed then return end
      local function record(tag)
        local ok,r=pcall(B.CombatProbeReading,B,tag)
        if ok then p.readings[#p.readings+1]=r else p.error="restricted reading unavailable" end
      end
      if event=="PLAYER_REGEN_DISABLED" then
        p.inFight=true
        C_Timer.After(1,function() if p.inFight then record("1s into combat") end end)
      elseif event=="UNIT_AURA" and p.inFight and #p.readings<4 then
        record("buff change in combat")
      elseif event=="PLAYER_REGEN_ENABLED" and p.inFight then
        p.armed=false; p.inFight=false
        B.Print(B:Text("Combat probe results:"))
        for _,r in ipairs(p.readings) do
          B.Print(("%s: combat=%s chatLock=%s chatState=%s auras=%d fromOthers=%d casterHidden=%d expiryHidden=%d nameHidden=%d"):format(
            r.label,tostring(r.combat),r.chatLock,r.chatState,r.auras,r.other,r.casterSecret,r.expirySecret,r.nameSecret))
        end
        if #p.readings==0 then B.Print(B:Text("No readings were taken.")) end
      end
    end)
  end
end

