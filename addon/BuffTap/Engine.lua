-- This Source Code Form is subject to the terms of the Mozilla Public
-- License, v. 2.0. If a copy of the MPL was not distributed with this
-- file, You can obtain one at https://mozilla.org/MPL/2.0/.

local _, B = ...
_G.BuffTap = B
B.version = "1.38.3"
B.API = {}
local A = B.API

-- Never branch on, concatenate, compare, or index with a secret value.
function A.Public(v) return not (issecretvalue and issecretvalue(v)) end
function A.Call(fn, ...)
  if type(fn) ~= "function" then return nil, "API unavailable" end
  local ok, value = pcall(fn, ...)
  if not ok then return nil, "API call failed: " .. (A.Public(value) and type(value)=="string" and value or "unreadable error") end
  if not A.Public(value) then return nil, "restricted value" end
  return value
end
-- Only a fully public, explicitly incremental empty update can be ignored.
local EMPTY_AURA_KEYS={"addedAuras","removedAuraInstanceIDs","updatedAuraInstanceIDs"}
function A.EmptyAuraUpdate(info)
  if not A.Public(info) or type(info)~="table" or not A.Public(info.isFullUpdate) or info.isFullUpdate~=false then return false end
  for _,key in ipairs(EMPTY_AURA_KEYS) do
    local value=info[key]
    if not A.Public(value) then return false end
    if value~=nil then
      if type(value)~="table" then return false end
      local first=next(value)
      if not A.Public(first) or first~=nil then return false end
    end
  end
  return true
end
function B:AuraCasterGUID(unit,aura)
  if not aura or not A.Number(aura.auraInstanceID) then return nil,"aura instance unavailable" end
  local guid,why=A.Call(C_UnitAuras and C_UnitAuras.GetAuraCasterGUID,unit,aura.auraInstanceID)
  if A.Text(guid) then return guid end
  return nil,why or "caster GUID unavailable"
end
function A.SpellUsable(id)
  if not C_Spell or type(C_Spell.IsSpellUsable)~="function" then return nil,"API unavailable" end
  local ok,usable,power=pcall(C_Spell.IsSpellUsable,id)
  if not ok then return nil,"spell usability unavailable" end
  if not A.Public(usable) then return nil,"restricted spell usability" end
  return usable,A.Public(power) and power==true or false
end
function A.Number(v) return A.Public(v) and type(v) == "number" and v==v and v>-math.huge and v<math.huge end
function A.Text(v) return A.Public(v) and type(v) == "string" and v ~= "" end
-- Icons: real item or spell art first; a question mark only while the client has not yet told us.
-- B.NoneIcon (a red cross) stands for "nothing chosen", so a question mark never means "none".
B.QuestionIcon = 134400
B.NoneIcon = "Interface\\Buttons\\UI-GroupLoot-Pass-Up"
function A.IconUsable(icon)
  if A.Number(icon) then return icon>0 and icon~=134400 end
  return A.Text(icon) and not icon:lower():find("inv_misc_questionmark",1,true) and true or false
end
-- The item's own icon (known to the client without the item being cached), then the spell icon.
function B:IconFor(itemID,spellID,fallback)
  local instant=(C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  if A.Number(itemID) and type(instant)=="function" then
    local ok,_,_,_,_,icon=pcall(instant,itemID)
    if ok and A.Public(icon) and A.IconUsable(icon) then return icon end
  end
  if A.Number(itemID) and C_Item and type(C_Item.GetItemIconByID)=="function" then
    local ok,icon=pcall(C_Item.GetItemIconByID,itemID)
    if ok and A.Public(icon) and A.IconUsable(icon) then return icon end
  end
  if A.Number(spellID) and C_Spell and type(C_Spell.GetSpellTexture)=="function" then
    local ok,icon=pcall(C_Spell.GetSpellTexture,spellID)
    if ok and A.Public(icon) and A.IconUsable(icon) then return icon end
  end
  if A.IconUsable(fallback) then return fallback end
  return B.QuestionIcon
end
function A.Class(unit)
  local ok,_,class=pcall(UnitClass,unit)
  if ok and A.Text(class) then return class end
end
-- Carried bags only. Forever can expose an extra equipped slot separately from NUM_BAG_SLOTS.
function A.CarriedBagIDs()
  local last=rawget(_G,"NUM_BAG_SLOTS")
  if not A.Number(last) or last<0 or last>5 or last%1~=0 then last=4 end
  local total=rawget(_G,"NUM_TOTAL_EQUIPPED_BAG_SLOTS")
  if A.Number(total) and total%1==0 and total>=0 and total<=5 then last=math.max(last,total) end
  local extra=type(Enum)=="table" and type(Enum.BagIndex)=="table" and Enum.BagIndex.ReagentBag
  if A.Number(extra) and extra%1==0 and extra>=0 and extra<=5 then last=math.max(last,extra) end
  local list={}; for bag=0,last do list[#list+1]=bag end
  return list
end
-- A character without mana (Warrior, Rogue) is told it lacks the mana for these, although using them costs none.
local NO_MANA_NEEDED={[9088]=true} -- Gift of Arthas
-- True or false, or nil when the game's answer can't be read.
function B:ItemUsable(id)
  local fn=C_Item and C_Item.IsUsableItem
  if type(fn)~="function" then return nil,"item usability API unavailable" end
  local ok,usable,noMana=pcall(fn,id)
  if not ok then return nil,"item usability API failed" end
  if not A.Public(usable) or type(usable)~="boolean" then return nil,"item usability unreadable" end
  if usable==false and NO_MANA_NEEDED[id] and A.Public(noMana) and noMana==true and A.Call(UnitPowerMax,"player",0)==0 then return true end
  return usable
end
function A.Combat() return not InCombatLockdown or InCombatLockdown() end
-- Forever is the "camelot" game type (project 18). Checked by game type, not version text, so it
-- keeps working after Forever patches past 1.60; the 16xxx interface number is the fallback.
function B:IsForever()
  -- Any one sign is enough, so a missing constant can never switch Forever's behaviour off.
  local project=rawget(_G,"WOW_PROJECT_ID")
  if A.Number(project) and project==(rawget(_G,"WOW_PROJECT_CAMELOT") or 18) then return true end
  local ok,version,_,_,toc=pcall(GetBuildInfo)
  if ok and A.Number(toc) and toc>=16000 and toc<17000 then return true end
  return ok and A.Text(version) and version:match("^1%.6%d%.")~=nil or false
end
local foldCache,foldCount={},0
local function fold(v)
  if not A.Text(v) then return "" end
  local cached=foldCache[v]
  if cached then return cached end
  cached=v:lower():gsub("%s*%b()$", "")
  if foldCount>=2000 then foldCache,foldCount={},0 end
  foldCache[v]=cached; foldCount=foldCount+1
  return cached
end
A.Fold=fold

-- Binding strings are literal API inputs. Preserve printable punctuation
-- from key capture while rejecting whitespace and control characters.
function B:NormalizeBindings(values)
  local keys,seen={},{}
  for i=1,8 do
    local key=values[i]
    if type(key)=="string" and #key>0 and #key<=64 and key:match("^[%w%p]+$") then
      key=key:upper()
      if not seen[key] then keys[#keys+1]=key; seen[key]=true end
    end
  end
  return keys
end

-- Gameplay overlays yield to ordinary panels unless explicitly raised.
function B:GameplayStrata(kind)
  local key=kind=="camp" and "campOnTop" or kind=="supply" and "supplyOnTop" or kind=="nearby" and "nearbyOnTop" or "reminderOnTop"
  return self.db and self.db[key]==true and "DIALOG" or "LOW"
end
function B:SetGameplayLayer(frame,kind)
  if not frame or A.Combat() then return end
  local strata=self:GameplayStrata(kind)
  if frame.buffTapStrata~=strata then frame:SetFrameStrata(strata); frame.buffTapStrata=strata end
end
function B:ApplyGameplayLayers()
  if A.Combat() or not self.db then return end
  self:SetGameplayLayer(self.button,"buff")
  self:SetGameplayLayer(self.manualThanksButton,"buff")
  self:SetGameplayLayer(self.manualConsumableHolder,"buff")
  self:SetGameplayLayer(self.combatExpiryFrame,"buff")
  for _,frame in ipairs(self.queueButtons or {}) do self:SetGameplayLayer(frame,"buff") end
  self:SetGameplayLayer(self.campReminderIcon,"camp")
  self:SetGameplayLayer(self.supplyBadge,"supply")
  self:SetGameplayLayer(self.nearbyFrame,"nearby")
  self:SetGameplayLayer(self.placeWindow,"nearby")
end

function B:InitDB()
  if type(BuffTapDB) ~= "table" then BuffTapDB = {modulesOff=self:PresetDisabled(2)} end
  self:InitModules(BuffTapDB)
  self.db = self:ProfileSettings(BuffTapDB)
  if self.SyncLanguagePreference then self:SyncLanguagePreference() end
  -- Only genuinely unpositioned new characters get the starter layout. Saved
  -- coordinates, copied profiles and completed onboarding are never migrated.
  local unpositioned=self.db.welcomeSeen~=true and self.db.onboardingVersion==nil
  for _,key in ipairs({"x","y","campX","campY","supplyX","supplyY","nearbyX","nearbyY"}) do
    if self.db[key]~=nil then unpositioned=false end
  end
  if unpositioned and self.ReminderDefaultPositions then
    for key,value in pairs(self:ReminderDefaultPositions() or {}) do self.db[key]=value end
  end
  local hadSeconds = type(self.db.seconds) == "number"
  local hadRebuffVersion = type(self.db.rebuffVersion) == "number"
  -- Migrate the short-lived 0.5.x overlay key names before defaults are applied.
  if type(self.db.showTimer)~="boolean" and type(self.db.showRemaining)=="boolean" then self.db.showTimer=self.db.showRemaining end
  if type(self.db.showGroupBadge)~="boolean" and type(self.db.showGroupIndicator)=="boolean" then self.db.showGroupBadge=self.db.showGroupIndicator end
  self.db.showRemaining=nil; self.db.showGroupIndicator=nil
  local defaults = {enabled=true, showReminder=true, size=64, manualConsumableSize=22, opacity=1, x=0, y=-180,
    seconds=45, rebuffVersion=1, sound=false, combatExpiry=false, bgSelfRecovery=false, buffQueue=false, reminderSound="cleanse", alertSoundVersion=0, supplySound="glass", campAlertSound="harp", cleanseSound="bell", socialSound="hello", nearbySocialAlert=false, nearbySocialFriends=true, nearbySocialGuild=true, cleanseEnabled=false, combatCleanse=false, combatCleanseGroup=false, combatGrid={fresh=true}, combatSelf={}, cleanseTypes={Magic=true,Curse=true,Poison=true,Disease=true}, cleanseSelf=true, cleanseGroup=true, cleanseTarget=true, cleanseNearby=false, cleansePreferAbolish=true, cleanseBorder=true, reviveEnabled=false, reviveGroup=true, reviveTarget=true, reviveRebirth=false, cleanseFirst=false, smartShift=false, soundChannel="Master", soundInterval=5, glow=true, pulse=false, group=self:DefaultGroupEnabled(), smartGroup=self:HasGroupSpellPairs(),
    nearbyRankUpgrades=false,
    groupNeed=3, blessingNeed=2, friendlyTarget=false, targetSeconds=300, keys={"MOUSEWHEELDOWN"}, buffs={}, priorities={}, buffSeconds={}, buffCharges={}, righteousFuryDungeonTank=false,
    pauseResting=false, targetClassBlessings=true, targetClasses={}, targetBlessingFallback=true, targetBlessingClasses={}, targetBlessingPriorities={}, targetPriorities={}, targetBuffSecondsOff={}, groupBlessingPriorities={}, blessingAssignments=false, blessingClasses={}, blessingGroupOverrides={}, buffGroups={}, buffClasses={}, buffGroupNeed={}, targetBuffs={}, nearbyBuffs={}, targetBuffSeconds={}, showBuffName=false, showTargetName=true, showTimer=false, showGroupBadge=true,
    pickerBagsOnly=true, consumableHideEmpty=false, supplyCustom={}, consumablesEnabled=false, consumableFamilies={}, consumableChoices={}, consumableSeconds={}, consumableModes={}, consumableAutoOrder={}, consumableAutoTypes={},
    suppliesEnabled=false, supplyHunter=false, supplyShards=false, supplyReagents=false, suppliesChat=false, suppliesSound=false, suppliesReadyCheck=false, supplySettings={},
    placeEnabled=false, placeRules={}, placeChat=true, placeSoundEnabled=false, placeSound="crystalchime",
    placeWindow=true, placeWindowAuto=true, placeWindowMore=false, placeWindowLocked=false, placeWindowX=-380, placeWindowY=120,
    weaponReminder=true, weaponMainHand=true, weaponOffHand=true,
    consumablesPauseResting=false, weaponsPauseResting=false, weaponLocation="everywhere", weaponSkipEmpty=false, helperTrackingFollow=true,
    weaponApply=false, weaponReplace=false, weaponChoices={}, weaponCoatings={}, weaponSeconds=60,
    nearbyEnabled=false, nearbyBuffing=true, nearbyShowAll=false, nearbyInvites=true, nearbyLocked=false, nearbyOnTop=false, nearbyInCombat=true, nearbyInInstances=false, reminderOnTop=false, campOnTop=false, supplyOnTop=false, nearbyFont="default", nearbyFontSize=0, nearbyFontOutline="none", nearbyShowLevel=false, nearbyMarkSocial=true, nearbyHideHeader=false, nearbyKeepLine=true, nearbyWhileResting=false, nearbyHoldShort=false, nearbyCastResult=true, nearbyAnimate=true, nearbyReturnFavor=true, nearbyKeys={}, nearbySeparateMacro=false, effectUrgency=false, effectOnce=false, nearbyManaFloor=0, consumablesInstanceOnly=false, buffPets=false, helperDismissMinutes=10, helperThankDelay=0, readyCheckTopUp=true, pauseNotes=true, blockIgnored=true, blacklistTargets=true, blacklistInInstances=true, blockedPlayers={}, blockedGuilds={}, nearbyX=240, nearbyY=0, pvpProtection=true, helperDismiss=true, helperBounce=false, helperTracking=false, helperTreasure=false, helperCoverage=false,
    helperDiscovery=false, manualThanks=false, thankMessage="Thank you for %s!", helperThanks=false, helperThankEmote="THANK", helperQuick=false, helperTracker=0, helperPet=false, helperPetFeed=false, petFeedAuto=false, petFeedFood=0, helperHealthstone=false, helperManaGem=false, helperSoulstone=false, helperOath=false, oathAssigned={}, soulstoneParty="healer", soulstoneRaid="remind", soulstoneAssigned="", soulstoneAssignedGUID="", helperDemon=0,
    raidGroups={true,true,true,true,true,true,true,true},
    buffRoles={}, buffSelf={}, buffRoleSelf={}, blessingRoleChoices={}, blessingRolePriorities={}, roleMarks={}, roleGuess=false, helperThanksResting=false, helperThanksOutsiders=false,
    nearbyRequests=false, groupRequests=false, groupRequestPartyChat=false, requestMessage="", requestBuffs={}, nearbyButtonSide="left",
    iconStyle="classic", campIconStyle="classic", labelPosition="split", showSwipe=false, showOutOfRange=false}
  -- 1.20.0: right-click dismiss is on for 10 minutes on new characters; existing ones keep their choice.
  local existingDismiss=type(self.db.helperDismiss)=="boolean" and self.db.helperDismissMinutes==nil
  -- 1.22.5: Nearby's "Buff while resting" works on its own. Existing characters that buffed in
  -- towns (Helpers resting pause off) keep doing so; new characters start paused in towns.
  local existingResting=type(self.db.pauseResting)=="boolean" and self.db.nearbyRestingRule==nil
  for k,v in pairs(defaults) do
    if type(self.db[k]) ~= type(v) then self.db[k] = v end
  end
  if existingDismiss then self.db.helperDismissMinutes=0 end
  if existingResting and self.db.pauseResting~=true then self.db.nearbyWhileResting=true end
  self.db.nearbyRestingRule=1
  -- 1.22.6: the animated Nearby list turns on once for everyone; turning it off afterwards sticks.
  if self.db.nearbyAnimateRule~=1 then self.db.nearbyAnimate=true; self.db.nearbyAnimateRule=1 end
  -- 1.27: Nearby stays open in combat by default (invites and join requests are useful in every class). One-time, so a later choice sticks.
  if self.db.nearbyInCombatRule~=1 then self.db.nearbyInCombat=true; self.db.nearbyInCombatRule=1 end
  -- Fresh values come from class capabilities. Never overwrite an existing choice,
  -- including old profiles predating the historical group-default migration.
  self.db.groupDefaultVersion=1
  -- 1.24.5: any tracking spell can be chosen (class tracking too, even before it is learned).
  -- Keep a sane spell ID; whether it can be offered is decided at runtime.
  local tracker=self.db.helperTracker
  if not A.Number(tracker) or tracker~=tracker or tracker<0 or tracker>2000000 or tracker%1~=0 then self.db.helperTracker=0 end
  local petFood=self.db.petFeedFood
  if not A.Number(petFood) or petFood<0 or petFood>2000000 or petFood%1~=0 then self.db.petFeedFood=0 end
  if self.db.soulstoneParty~="healer" and self.db.soulstoneParty~="self" and self.db.soulstoneParty~="assigned" then self.db.soulstoneParty="healer" end
  if self.db.soulstoneRaid~="remind" and self.db.soulstoneRaid~="assigned" then self.db.soulstoneRaid="remind" end
  if #self.db.soulstoneAssigned>64 then self.db.soulstoneAssigned="" end
  local assignedGUID=self.db.soulstoneAssignedGUID
  if not A.Text(assignedGUID) or #assignedGUID>128 or (assignedGUID~="" and (not assignedGUID:match("^Player%-") or assignedGUID:find("[%c|]"))) then
    self.db.soulstoneAssignedGUID=""
  end
  if self.db.soulstoneAssigned=="" then self.db.soulstoneAssignedGUID="" end
  local oath=self.db.oathAssigned
  if type(oath)~="table" or not A.Text(oath.guid) or #oath.guid>128 or not oath.guid:match("^Player%-") or oath.guid:find("[%c|]")
    or not A.Text(oath.name) or #oath.name>128 or oath.name:find("[%c|]") then self.db.oathAssigned={} end
  if not A.Number(self.db.helperDemon) or (self.db.helperDemon~=688 and self.db.helperDemon~=697 and self.db.helperDemon~=712 and self.db.helperDemon~=713 and self.db.helperDemon~=691) then self.db.helperDemon=0 end
  if self.NormalizeConvenience then self:NormalizeConvenience() end
  if self.NormalizeAlerts then self:NormalizeAlerts() end
  local wl=self.db.weaponLocation; if wl~="instances" and wl~="groups" and wl~="raids" then self.db.weaponLocation="everywhere" end
  if self.NormalizeCoatings then self:NormalizeCoatings() end
  if self.SyncBroker then self:SyncBroker() end
  self.db.salvationGroup=nil
  self:MigrateSalvation()
  if self.NormalizeBlessingAssignments then self:NormalizeBlessingAssignments() end
  if self.SyncReadiness then self:SyncReadiness() end
  -- Validate catalog keys without deleting preferences while class data is loading.
  local class=self.WeaponReminderClass and self:WeaponReminderClass()
  local rawClass=A.Call(function() local _,token=UnitClass("player"); return token end)
  for hand,key in pairs(self.db.weaponChoices) do
    local valid=false
    if (hand=="main" or hand=="off") and A.Text(key) then
      for _,choice in ipairs(self.WeaponChoices or {}) do
        if choice.key==key and (not A.Text(rawClass) or choice.class==class) then valid=true; break end
      end
    end
    if not valid then self.db.weaponChoices[hand]=nil end
  end
  if not A.Number(self.db.weaponSeconds) then self.db.weaponSeconds=60 end
  self.db.weaponSeconds=math.max(0,math.min(300,self.db.weaponSeconds))
  -- 0.3.0 carried an internal 8-second value but exposed no timing control.
  -- Move untouched installs to the new, more useful 45-second default.
  if not hadRebuffVersion then
    if not hadSeconds or self.db.seconds == 8 then self.db.seconds = 45 end
    self.db.rebuffVersion = 1
  end
  if type(self.db.raidGroups) ~= "table" then self.db.raidGroups = {true,true,true,true,true,true,true,true} end
  for i=1,8 do if type(self.db.raidGroups[i]) ~= "boolean" then self.db.raidGroups[i] = true end end
  for k,limits in pairs({size={24,160}, opacity={0,1}, x={-4000,4000}, y={-4000,4000}, seconds={15,180}, targetSeconds={30,1800}, groupNeed={1,5}, blessingNeed={1,5}}) do
    local v = self.db[k]
    if v ~= v then v = defaults[k] end
    self.db[k] = math.max(limits[1], math.min(limits[2], v))
  end
  if type(self.db.buffSeconds) ~= "table" then self.db.buffSeconds = {} end
  self.db.nearbyKeys=self:NormalizeBindings(type(self.db.nearbyKeys)=="table" and self.db.nearbyKeys or {})
  for _,key in ipairs({"blockedPlayers","blockedGuilds"}) do
    local raw=rawget(self.db,key) or self.db[key]
    local clean={}
    if type(raw)=="table" and raw~=defaults[key] then
      for name,value in pairs(raw) do
        if type(name)=="string" and value==true then
          local norm=name:gsub("[%c|]",""):match("^%s*(.-)%s*$"):lower()
          if norm~="" and #norm<=64 then clean[norm]=true end
        end
      end
    end
    self.db[key]=clean
  end
  if type(self.db.thankMessage)~="string" or self.db.thankMessage:find("[%c|]") or #self.db.thankMessage>180 then
    self.db.thankMessage=defaults.thankMessage
  end
  local floor=tonumber(self.db.nearbyManaFloor) or 0; self.db.nearbyManaFloor=math.max(0,math.min(50,math.floor(floor/5+.5)*5))
  local dismiss=tonumber(self.db.helperDismissMinutes) or 0; self.db.helperDismissMinutes=(dismiss==5 or dismiss==10 or dismiss==15 or dismiss==30) and dismiss or 0
  local delay=tonumber(self.db.helperThankDelay) or 0; self.db.helperThankDelay=(delay==2 or delay==5) and delay or 0
  local styles={none=true,soft=true,pulse=true,pixel=true,autocast=true,proc=true,shine=true,ripple=true,bounce=true,orbit=true}
  if self.db.effectStyle~=nil and not styles[self.db.effectStyle] then self.db.effectStyle=nil end
  for _,key in ipairs({"consumablesInstanceOnly","buffPets","effectUrgency","effectOnce"}) do if type(self.db[key])~="boolean" then self.db[key]=false end end
  for _,key in ipairs({"readyCheckTopUp","pauseNotes","blockIgnored","blacklistTargets","blacklistInInstances"}) do if type(self.db[key])~="boolean" then self.db[key]=true end end
  if type(self.db.buffGroups) ~= "table" then self.db.buffGroups = {} end
  if type(self.db.buffGroupNeed) ~= "table" then self.db.buffGroupNeed = {} end
  if type(self.db.targetBuffs) ~= "table" then self.db.targetBuffs = {} end
  if type(self.db.targetBuffSeconds) ~= "table" then self.db.targetBuffSeconds = {} end
  if type(self.db.targetClasses) ~= "table" then self.db.targetClasses = {} end
  -- Times of overrides that are switched off, so switching one on again brings its time back.
  if type(self.db.targetBuffSecondsOff) ~= "table" then self.db.targetBuffSecondsOff = {} end
  for key,value in pairs(self.db.targetBuffSecondsOff) do
    if type(key)~="string" or not A.Number(value) then self.db.targetBuffSecondsOff[key]=nil
    else self.db.targetBuffSecondsOff[key]=math.max(0,math.min(1800,math.floor(value/30+0.5)*30)) end
  end
  if type(self.db.targetPriorities) ~= "table" then self.db.targetPriorities = {} end
  for key,value in pairs(self.db.targetPriorities) do
    if type(key)~="string" or not A.Number(value) then self.db.targetPriorities[key]=nil
    else self.db.targetPriorities[key]=math.max(1,math.min(999,math.floor(value))) end
  end
  for key,map in pairs(self.db.targetClasses) do if type(key)~="string" or type(map)~="table" then self.db.targetClasses[key]=nil end end
  if type(self.db.consumableFamilies) ~= "table" then self.db.consumableFamilies = {} end
  if type(self.db.consumableLocations)~="table" then self.db.consumableLocations={} end
  for key,value in pairs(self.db.consumableLocations) do
    if not self:ConsumableFamily(key) or (value~="everywhere" and value~="instances" and value~="groups" and value~="raids") then self.db.consumableLocations[key]=nil end
  end
  if type(self.db.groupRequests)~="boolean" then self.db.groupRequests=false end
  if type(self.db.groupRequestPartyChat)~="boolean" then self.db.groupRequestPartyChat=false end
  if type(self.db.consumableModes)~="table" then self.db.consumableModes={} end
  for key,value in pairs(self.db.consumableModes) do
    local family=self.ConsumableFamily and self:ConsumableFamily(key)
    if not family or family.hidden or (value~="auto" and value~="manual") then self.db.consumableModes[key]=nil end
  end
  if type(self.db.consumableChoices) ~= "table" then self.db.consumableChoices = {} end
  -- Auto order: "list" is the default and is never stored; unknown families and values are dropped.
  if type(self.db.consumableAutoOrder)~="table" then self.db.consumableAutoOrder={} end
  for key,value in pairs(self.db.consumableAutoOrder) do
    local family=self.ConsumableFamily and self:ConsumableFamily(key)
    if not family or not (self.ConsumableAutoOrderApplies and self:ConsumableAutoOrderApplies(family)) or (value~="smallest" and value~="lowest") then
      self.db.consumableAutoOrder[key]=nil
    end
  end
  if type(self.db.consumableAutoTypes)~="table" then self.db.consumableAutoTypes={} end
  for key,value in pairs(self.db.consumableAutoTypes) do
    if value=="all" or not self:ConsumableAutoTypeAllowed(self:ConsumableFamily(key),value) then self.db.consumableAutoTypes[key]=nil end
  end
  -- Personal solo version policy: absent or invalid always means "follow Party settings".
  if self.db.soloGroupVersion~="group" and self.db.soloGroupVersion~="single" then self.db.soloGroupVersion=nil end
  if type(self.db.consumableSeconds) ~= "table" then self.db.consumableSeconds = {} end
  -- Removed in 1.0.0: inventory-only potion tracking. Preserve other choices.
  self.db.consumableFamilies["potion-stock"]=nil
  self.db.consumableChoices["potion-stock"]=nil
  self.db.consumableSeconds["potion-stock"]=nil
  for key,value in pairs(self.db.consumableFamilies) do if type(value)~="boolean" then self.db.consumableFamilies[key]=nil end end
  for key,value in pairs(self.db.consumableChoices) do if type(value)~="number" then self.db.consumableChoices[key]=nil end end
  for key,value in pairs(self.db.consumableSeconds) do
    if type(value)~="number" or value~=value then self.db.consumableSeconds[key]=nil
    else self.db.consumableSeconds[key]=math.max(30,math.min(1800,math.floor(value/30+0.5)*30)) end
  end
  self.consumableDirty=true
  if type(self.db.buffCharges)~="table" then self.db.buffCharges={} end
  for key,value in pairs(self.db.buffCharges) do
    if (key~="lightning-shield" and key~="water-shield") or not A.Number(value) then self.db.buffCharges[key]=nil
    else self.db.buffCharges[key]=math.max(0,math.min(2,math.floor(value))) end
  end
  for key,value in pairs(self.db.buffSeconds) do
    if type(value) ~= "number" or value ~= value then self.db.buffSeconds[key] = nil
    else self.db.buffSeconds[key] = math.max(0, math.min(600, value)) end
  end
  for key,value in pairs(self.db.buffGroupNeed) do
    if type(value) ~= "number" or value ~= value then self.db.buffGroupNeed[key] = nil
    else self.db.buffGroupNeed[key] = math.max(1, math.min(5, math.floor(value + 0.5))) end
  end
  if type(self.db.nearbyBuffs)~="table" then self.db.nearbyBuffs={} end
  for key,value in pairs(self.db.nearbyBuffs) do
    if type(key)~="string" or type(value)~="boolean" and value~="off" then self.db.nearbyBuffs[key]=nil end
  end
  for key,value in pairs(self.db.targetBuffs) do
    if type(value) ~= "boolean" then self.db.targetBuffs[key] = nil end
  end
  for key,value in pairs(self.db.targetBuffSeconds) do
    if type(value) ~= "number" or value ~= value then self.db.targetBuffSeconds[key] = nil
    else self.db.targetBuffSeconds[key] = math.max(0, math.min(1800, math.floor(value/30 + 0.5)*30)) end
  end
  self.db.keys=self:NormalizeBindings(self.db.keys)
  for key,value in pairs(self.db.priorities) do
    if not A.Number(value) then self.db.priorities[key]=nil
    else self.db.priorities[key]=math.max(1,math.min(999,math.floor(value))) end
  end
  for key,map in pairs(self.db.buffGroups) do
    if type(map)~="table" then self.db.buffGroups[key]=nil
    else for i=1,8 do if type(map[i])~="boolean" then map[i]=self.db.raidGroups[i] end end end
  end
  for key,map in pairs(self.db.buffClasses) do
    if type(map)~="table" then self.db.buffClasses[key]=nil
    else for class,value in pairs(map) do if type(value)~="boolean" then map[class]=nil end end end
  end
  self:NormalizeRoles()
  self.auraCache=self.auraCache or {}
  if self.InitSupplies then self:InitSupplies() end
  if self.InitPlaces then self:InitPlaces() end
  if self:ModuleOn('camping') then self:NormalizeCamping(); self:StartCampingEvents() end
  if self.NormalizeVisualOptions then self:NormalizeVisualOptions() end
  self:NormalizeSituations(); self:NormalizeItemSetups(); self:NormalizeGroupContexts(); self:SyncSituation()
end

function B:ResetStats()
  self.stats={refreshes=0,selects=0,auraScans=0,auraHits=0,rosterBuilds=0,rosterHits=0,
    resolveBuilds=0,resolveHits=0,rangeChecks=0,targetRetries=0,itemCountRefreshes=0,itemInfoLoads=0,consumableSelects=0,weaponReads=0,readinessBagScans=0}
end

function B:Supported(b)
  if b.kind == "weapon" or b.kind == "consumable" or b.kind == "tracking" or b.kind == "pet" then
    return false, b.kind .. " actions are not supported yet"
  end
  return true
end
function B:ClassList(settings)
  if not settings and self.classListPassActive and self.refreshClassList then return self.refreshClassList,self.refreshClassError end
  local ok,_,class = pcall(UnitClass, "player")
  if not ok or not A.Text(class) then return {}, "class unavailable" end
  local list = {}
  local logicalOrder = {}
  local nextOrder = 0
  for i,b in ipairs(self.Buffs) do
    if b.class == class then
      -- Group/single versions are one logical buff in the UI and share one priority.
      -- Number visible buff families from 1 instead of exposing their catalog index.
      local root = b.singleKey or b.key
      if not logicalOrder[root] then
        nextOrder = nextOrder + 1
        logicalOrder[root] = nextOrder
      end
      b.order = logicalOrder[root]
      b.catalogOrder = i
      list[#list+1] = b
    end
  end
  table.sort(list, function(a,b)
    local ax=a.singleKey or a.key; local bx=b.singleKey or b.key
    local priorities=settings and settings.priorities or self:Preference("priorities")
    local x,y = priorities[ax], priorities[bx]
    x = type(x)=="number" and x or a.order
    y = type(y)=="number" and y or b.order
    if x == y then return (a.catalogOrder or 0) < (b.catalogOrder or 0) end
    return x < y
  end)
  if not settings and self.classListPassActive then self.refreshClassList=list end
  return list
end
local buffByKey,buffByKeySource
function B:FindBuff(key)
  if buffByKeySource~=self.Buffs then
    buffByKey={}; buffByKeySource=self.Buffs
    for _,v in ipairs(self.Buffs or {}) do if v.key then buffByKey[v.key]=v end end
  end
  return key and buffByKey[key] or nil
end
function B:RebuffSeconds(b,settings)
  local key=b and (b.singleKey or b.key)
  local values=settings and settings.buffSeconds or self:Preference("buffSeconds")
  local value=key and values and values[key]
  if type(value)=="number" then return math.max(0,math.min(600,value)) end
  return settings and settings.seconds or self:Preference("seconds")
end
-- Buff lengths, so settings can show the timing that is really used. Seen durations are kept
-- account-wide; until a buff has been seen, common lengths stand in.
local KNOWN_DURATIONS={motw=1800,gotw=3600,thorns=600,ai=1800,ab=3600,fort=1800,pof=3600,spirit=1800,pos=3600,sp=600,posp=1200,["inner-fire"]=600,["mage-armor"]=1800,["ice-armor"]=1800,["frost-armor"]=1800,dampen=600,amplify=600}
-- Keyed by the aura's own name: a Mark of the Wild check can see a Gift of the Wild aura.
function B:NoteBuffDuration(name,duration)
  if not A.Text(name) or name=="" or not A.Number(duration) or duration<=0 then return end
  local value=math.floor(duration+.5)
  local seen=self.buffDurations; if not seen then seen={}; self.buffDurations=seen end
  if seen[name]==value then return end
  seen[name]=value
  local store=self.profileDB and self.profileDB.global
  if store then if type(store.buffDurations)~="table" then store.buffDurations={} end; store.buffDurations[name]=value end
end
function B:BuffDuration(b)
  if not b then return nil end
  local store=self.profileDB and self.profileDB.global and self.profileDB.global.buffDurations
  local mem=self.buffDurations
  local loc=b.ranks and b.ranks[1] and A.Call(C_Spell and C_Spell.GetSpellName,b.ranks[1])
  for _,key in ipairs({b.key,b.name,loc}) do
    if A.Text(key) then
      local seen=(mem and mem[key]) or (type(store)=="table" and store[key])
      if A.Number(seen) then return seen end
    end
  end
  return KNOWN_DURATIONS[b.key]
end
-- The timing a buff gets without its own setting: under 2 minutes, when it wears off; an hour
-- or more, at least 5 minutes early; otherwise the general default. Matches B:Missing.
function B:DefaultRebuffSeconds(b,base)
  if b and (b.noTimer or b.stance) then return 0 end
  local duration=self:BuffDuration(b)
  if duration and duration<120 then return 0 end
  if duration and duration>=2700 then return math.max(base or 0,300) end
  return base
end

-- Read native state on demand; events drive updates, with no location polling.
-- Optional per-category pause in cities and inns. Buff reminders are unaffected.
-- A dedicated Nearby key or macro keeps Nearby actions out of the main queue.
function B:NearbyOnMainKey()
  if not self:ModuleOn("nearby") then return false end
  return not self.db or (self.db.nearbySeparateMacro~=true and #(self.db.nearbyKeys or {})==0)
end
function B:InGroupInstance()
  local ok,inside,kind=pcall(IsInInstance)
  return ok and A.Public(inside) and A.Public(kind) and inside==true and (kind=="party" or kind=="raid") or false
end
function B:CategoryRestingPause(category,family)
  local key=category=="weapons" and "weaponsPauseResting" or category=="consumables" and "consumablesPauseResting"
  if key and self.db and self:Preference(key) and A.Call(IsResting)==true then return "paused while resting" end
  if category=="weapons" then return self:LocationPause(self:Preference("weaponLocation")) end
  if category=="consumables" and self.db then
    if family then return self:LocationPause(self:ConsumableLocation(family)) end
    if self.db.consumablesInstanceOnly==true then return self:LocationPause("instances") end
  end
end
-- Where a weapon or consumable reminder may appear: everywhere, dungeons and raids, any group, or raids only.
function B:LocationPause(where)
  if where=="instances" then if not self:InGroupInstance() then return "paused outside dungeons and raids" end
  elseif where=="groups" or where=="raids" then
    local situation=self.DetectSituation and self:DetectSituation() or "unknown"
    if situation=="unknown" then return nil end
    if where=="raids" and situation~="raid" then return "paused outside raids" end
    if where=="groups" and situation=="solo" then return "paused while solo" end
  end
end
function B:BasePauseReason()
  if self.loadingUntil and GetTime()<self.loadingUntil then return "loading" end
  if self.pauseUntil and GetTime()<self.pauseUntil then return "temporary pause" end
  if self.editModeActive then return "editing reminder" end
  if A.Call(IsMounted)==true then return "mounted" end
  if self:Stealthed() then return "stealthed" end
end
function B:ReminderPauseReason()
  local reason=self:BasePauseReason()
  if reason then return reason end
  if self.db and self.db.pauseResting and A.Call(IsResting)==true then return "resting" end
end
-- The pause that applies to one action: Nearby, Consumables and Weapons honor their own resting switches.
function B:ActionPauseReason(action)
  -- Recheck the master switch at the click boundary, including the brief
  -- interval before a scheduled settings refresh revokes the old payload.
  if not self.db or not self.db.enabled then return "disabled" end
  if action and action.nearby and self.NearbyPauseReason then return self:NearbyPauseReason() end
  if action and action.source=="place" then
    -- Situational rules bring their own places, and some are only for riding.
    local base=self:BasePauseReason(); return base~="mounted" and base or nil
  end
  if action and action.source=="consumable" then
    local base=self:BasePauseReason(); if base then return base end
    if self:Preference("consumablesPauseResting") and A.Call(IsResting)==true then return "resting" end
    return nil
  end
  if action and action.source=="weapon-reminder" then
    local base=self:BasePauseReason()
    if base and not (base=="stealthed" and self:StealthSafeAction(action)) then return base end
    if self:Preference("weaponsPauseResting") and A.Call(IsResting)==true then return "resting" end
    return nil
  end
  return self:ReminderPauseReason()
end
-- Stealth, Prowl, Shadowmeld and similar: most casts and item uses would break it.
function B:Stealthed()
  return type(IsStealthed)=="function" and A.Call(IsStealthed)==true
end
-- The one exception: applying a Rogue poison keeps Stealth (Patch 1.10.0; confirmed
-- on Forever by the owner, 2026-12-14). Oils, stones and every other action stay paused.
function B:StealthSafeAction(action)
  return type(action)=="table" and action.source=="weapon-reminder" and action.poison==true and action.coating~=true
end

function B:TargetBlessingChoice(entry)
  if not self.db.targetClassBlessings then return nil end
  local selected=self.db.targetBlessingClasses[entry.class]
  if selected=="skip" then return "skip" end
  if selected=="priority" then return self:OrderedBlessingChoice(entry,self.db.targetBlessingPriorities[entry.class],true) end
  local function eligible(def,automatic)
    if not def or def.kind~="blessing" or def.singleKey then return false end
    if entry.nearby then
      if not self:NearbyBuffOffered(def,not automatic) then return false end
    elseif automatic and not self:TargetBuffEnabled(def) then return false end
    if automatic and def.target then
      local matched=false
      for _,class in ipairs(def.target) do if class==entry.class then matched=true; break end end
      if not matched then return false end
    end
    return self:Supported(def)==true and self:Resolve(def,entry.unit)~=nil
  end
  -- Explicit preference comes first; remaining choices follow enabled priorities.
  local choices,seen={},{}
  local function add(def,automatic)
    if eligible(def,automatic) and not seen[def.key] then
      choices[#choices+1]=def; seen[def.key]=true
    end
  end
  if selected then
    local def=self:FindBuff(selected)
    if entry.nearby and def and not self:NearbyBuffOffered(def,true) and not self.db.targetBlessingFallback then return "skip" end
    add(def,false)
  end
  if not entry.class then return "skip" end
  for _,def in ipairs(self.blessingClassList or self:ClassList()) do add(def,true) end
  if not self.db.targetBlessingFallback then choices=choices[1] and {choices[1]} or {} end
  return self:PickBlessingPriority(entry,choices,true)
end

-- Static ID lookup avoids a catalog walk for every aura, recipient and choice.
function B:BlessingAuraFamily(aura)
  if not self.blessingAuraIDs then
    -- Ownership-only IDs verified in the Forever spell-name export. These are
    -- never offered for casting by the maintenance catalog.
    local ids={[1022]="tactical",[5599]="tactical",[10278]="tactical",[442948]="tactical",
      [1044]="tactical",[6940]="tactical",[20729]="tactical"}
    for _,def in ipairs(self.Buffs) do
      if def.kind=="blessing" then for _,id in ipairs(def.ranks or {}) do ids[id]=def.singleKey or def.key end end
    end
    self.blessingAuraIDs=ids
  end
  local family=A.Number(aura.spellId) and self.blessingAuraIDs[aura.spellId]
  if family then return family end
  if not A.Number(aura.spellId) and A.Text(aura.name) then
    for _,id in ipairs({1022,5599,10278,442948,1044,6940,20729}) do
      if fold(aura.name)==fold(A.Call(C_Spell and C_Spell.GetSpellName,id)) then return "tactical" end
    end
    for _,def in ipairs(self.Buffs) do
      if def.kind=="blessing" then
        if fold(aura.name)==fold(def.name) then return def.singleKey or def.key end
        for _,id in ipairs(def.ranks or {}) do
          if fold(aura.name)==fold(A.Call(C_Spell and C_Spell.GetSpellName,id)) then return def.singleKey or def.key end
        end
      end
    end
  end
end

-- Session-only protection for permissive, solo open-world Nearby blessing fallback.
-- This is cast memory, not proof of ownership for an unobserved blessing.
function B:NearbyBlessingMemoryScope(entry)
  if not self.db or not self.db.enabled or not self.db.nearbyEnabled or self.db.nearbyBuffing==false
    or self.db.targetBlessingFallback~=true or not entry or entry.nearby~=true or A.Combat()
    or not A.Text(entry.unit) or not entry.unit:match("^nameplate%d+$")
    or A.Call(IsInGroup)~=false or self:NearbyGroupMember(entry.unit) then return nil end
  if type(IsInInstance)~="function" then return nil end
  local ok,inside=pcall(IsInInstance)
  if not ok or not A.Public(inside) or inside~=false then return nil end
  local guid=A.Call(UnitGUID,entry.unit)
  if not A.Text(guid) or not guid:match("^Player%-") or not self.nearbyUnits or self.nearbyUnits[entry.unit]~=guid then return nil end
  return guid
end
function B:NearbyBlessingAttemptKey(action)
  local def=action and self:FindBuff(action.key)
  if not def or def.kind~="blessing" or def.singleKey or action.groupCast or action.nearby~=true or action.nearbyTarget then return nil end
  local guid=self:NearbyBlessingMemoryScope({unit=action.target,nearby=true})
  if guid and guid==action.targetGUID then return def.key end
end
function B:ObserveNearbyBlessingCast(event,unit,castGUID,id)
  if not self:ModuleOn("nearby") then return end
  if event=="PLAYER_ENTERING_WORLD" or event=="ZONE_CHANGED_NEW_AREA" then self.nearbyBlessings=nil; return end
  local attempt=self.buffCastAttempt
  if unit~="player" or not attempt or not attempt.nearbyBlessingKey or not A.Number(id) or id~=attempt.id then return end
  if event=="UNIT_SPELLCAST_SENT" and A.Text(castGUID) then attempt.nearbyBlessingCastGUID=castGUID
  elseif event=="UNIT_SPELLCAST_FAILED" or event=="UNIT_SPELLCAST_INTERRUPTED" then attempt.nearbyBlessingKey=nil end
end
function B:RememberNearbyBlessing(attempt,castGUID)
  if not attempt.nearbyBlessingKey or attempt.db~=self.db or attempt.playerGUID~=A.Call(UnitGUID,"player")
    or self:NearbyBlessingMemoryScope({unit=attempt.unit,nearby=true})~=attempt.guid then return end
  if attempt.nearbyBlessingCastGUID and (not A.Text(castGUID) or castGUID~=attempt.nearbyBlessingCastGUID) then return end
  local records=self.nearbyBlessings or {}; self.nearbyBlessings=records
  local now=GetTime(); local count,oldest,oldestAt=0,nil,math.huge
  for guid,record in pairs(records) do
    if record.expires<=now or record.db~=self.db or record.playerGUID~=attempt.playerGUID then records[guid]=nil
    else count=count+1; if record.at<oldestAt then oldest,oldestAt=guid,record.at end end
  end
  if not records[attempt.guid] and count>=64 then records[oldest]=nil end
  records[attempt.guid]={key=attempt.nearbyBlessingKey,at=now,expires=now+3600,settle=now+2,
    db=self.db,playerGUID=attempt.playerGUID}
  self.nearbyNeedCache={}; self.nearbySnapshot=nil
end
function B:RecallNearbyBlessing(guid,auras,uncertain)
  local records=self.nearbyBlessings; local record=records and records[guid]
  if not record then return nil end
  local now=GetTime()
  if record.db~=self.db or record.playerGUID~=A.Call(UnitGUID,"player") or record.expires<=now then records[guid]=nil; return nil end
  for _,aura in ipairs(auras) do
    if self:BlessingAuraFamily(aura)==record.key then
      -- A live, verified other owner overrides remembered evidence.
      if not uncertain[record.key] then records[guid]=nil; return nil end
      if A.Number(aura.expirationTime) and aura.expirationTime>0 then
        if aura.expirationTime<=now then records[guid]=nil; return nil end
        record.expires=math.min(record.expires,aura.expirationTime)
      end
      record.seen=true; return record.key
    end
  end
  if not record.seen and now<record.settle then
    self:ConsiderWake(record.settle-now); return "skip"
  end
  records[guid]=nil -- A complete, readable scan no longer contains the remembered effect.
end

function B:PickBlessingPriority(entry,choices,target)
  local auras,auraError=self:GetAuras(entry.unit,false,true)
  if not auras then
    if target then self.targetDataPending=true end
    self:AddDiag("blessings -> "..entry.unit..": aura scan unavailable ("..tostring(auraError or "unknown")..")")
    return "skip"
  end
  if auras.incomplete then
    if target then self.targetDataPending=true end
    self:AddDiag("blessings -> "..entry.unit..": aura identity unreadable; ownership cannot be established")
    return "skip"
  end
  local own,unknown,tactical=false,false,false
  local uncertain={}
  for _,aura in ipairs(auras) do
    local family=self:BlessingAuraFamily(aura)
    if family then
      local source=aura.sourceUnit
      local isOwn=source=="player" and true or (source and A.Call(UnitIsUnit,source,"player"))
      local resolved=isOwn==true or (isOwn==false and A.Call(UnitExists,source)==true)
      if not resolved then
        local caster=self:AuraCasterGUID(entry.unit,aura)
        local player=A.Call(UnitGUID,"player")
        if A.Text(caster) and caster:match("^Player%-") and A.Text(player) then
          isOwn=caster==player; resolved=true
          self:AddDiag("blessings -> "..entry.unit..": ownership verified by caster GUID ("..(isOwn and "yours" or "another caster")..")")
        end
      end
      if not resolved and A.Number(aura.auraInstanceID) then
        -- Forever AuraUtil documents PLAYER as player/pet/vehicle ownership.
        -- Ask about this exact aura; never infer ownership from a missing result.
        local filtered=aura.playerFiltered
        if type(filtered)~="boolean" then
          local query=C_UnitAuras and C_UnitAuras.IsAuraFilteredOutByInstanceID
          local absent=A.Call(query,entry.unit,aura.auraInstanceID,"HELPFUL")
          if absent==false then filtered=A.Call(query,entry.unit,aura.auraInstanceID,"HELPFUL|PLAYER") end
          if type(filtered)=="boolean" then aura.playerFiltered=filtered end
        end
        if type(filtered)=="boolean" then
          isOwn=not filtered; resolved=true
          self:AddDiag("blessings -> "..entry.unit..": ownership verified by aura filter ("..(isOwn and "yours" or "another caster")..")")
        end
      end
      if isOwn==true then
        if own and own~=family then return "skip" end
        own=family
      elseif not resolved then unknown=true; uncertain[family]=true; tactical=tactical or family=="tactical" end
    end
  end
  local nearbyGUID=target and self:NearbyBlessingMemoryScope(entry)
  if nearbyGUID and not tactical then
    if own then
      local records=self.nearbyBlessings
      if records and records[nearbyGUID] and records[nearbyGUID].key~=own then records[nearbyGUID]=nil end
    else own=self:RecallNearbyBlessing(nearbyGUID,auras,uncertain) end
  end
  -- Outside the narrowly scoped Nearby fallback, unknown ownership still blocks.
  if unknown and (not nearbyGUID or tactical) then
    self.ownershipUnavailable=true
    if target then self.targetDataPending=true end
    self:AddDiag("blessings -> "..entry.unit..": blessing caster unknown; replacement blocked")
    return "skip"
  end
  if nearbyGUID and unknown and not own then self:AddDiag("blessings -> "..entry.unit..": Nearby fallback allowed; existing blessing ownership unverified") end
  if own then
    self:AddDiag("blessings -> "..entry.unit..": own or remembered blessing "..own.." retained; other families blocked")
    for _,def in ipairs(choices) do
      if def.key==own then
        local action=self:Resolve(def,entry.unit)
        if action and self.HelperSuppressed and self:HelperSuppressed(action) then return "skip" end
        return own
      end
    end
    return "skip"
  end
  for _,def in ipairs(choices) do
    local action=self:Resolve(def,entry.unit)
    if action then
      local missing,_,_,_,wake=self:Missing(def,action,auras,target and self:TargetRebuffSeconds(def) or nil)
      self:ConsiderWake(wake)
      if missing and not (self.HelperSuppressed and self:HelperSuppressed(action)) then return def.key end
      if missing then self:AddDiag("blessings -> "..entry.unit..": "..def.key.." suppressed; evaluating next allowed priority (Restore reminders in Conveniences)") end
    end
  end
  self:AddDiag("blessings -> "..entry.unit..": no eligible missing blessing in selected priorities")
  return "skip"
end

function B:OrderedBlessingChoice(entry,order,target)
  if type(order)~="table" then return "skip" end
  local choices={}
  for _,key in ipairs(order) do
    local def=self:FindBuff(key)
    if def and def.kind=="blessing" and not def.singleKey
      and (not entry.nearby or self:NearbyBuffOffered(def,true))
      and self:Supported(def)==true and self:Resolve(def,entry.unit) then
      choices[#choices+1]=def
    end
  end
  if target and not self.db.targetBlessingFallback then choices=choices[1] and {choices[1]} or {} end
  return self:PickBlessingPriority(entry,choices,target)
end

function B:DefaultBlessingOrder(class,target,first)
  local order,seen={},{}
  if self:FindBuff(first) then order[1]=first; seen[first]=true end
  for _,def in ipairs(self.blessingClassList or self:ClassList()) do
    if def.kind=="blessing" and not def.singleKey and not seen[def.key]
      and (target and self:TargetBuffEnabled(def) or not target and self:Enabled(def)) then
      local allowed=not def.target
      for _,c in ipairs(def.target or {}) do if c==class then allowed=true end end
      if allowed then order[#order+1]=def.key; seen[def.key]=true end
    end
  end
  return order
end

-- Each spell has its own Nearby choice, separate from Target. Saved values:
--   true   offered to nearby players, even with Target off
--   false  kept out of the Nearby window completely, group members included
--   "off"  not offered to nearby players; group members keep following Groups. Set when Target is changed on a
--          spell whose Nearby choice was off and never touched, so that one click never moves the other choice.
--   nil    never touched: follows Target, as before there was a choice
-- This one is for group members, who otherwise follow the Groups rules.
function B:NearbyBuffAllowed(def)
  local key=self:RootKey(def)
  return key~=nil and (not self.db.nearbyBuffs or self.db.nearbyBuffs[key]~=false)
end
-- For players outside your group. chosen=true is a blessing you picked for that class, which counts without Target.
function B:NearbyBuffOffered(def,chosen)
  local key=self:RootKey(def)
  if not key then return false end
  local saved=self.db.nearbyBuffs and self.db.nearbyBuffs[key]
  if saved==nil then return chosen==true or self:TargetBuffEnabled(def) end
  return saved==true
end
function B:SetTargetBuffEnabled(def,enabled)
  local key=self:RootKey(def)
  if A.Combat() or not key then return end
  if self.db.nearbyBuffs[key]==nil then self.db.nearbyBuffs[key]=self:NearbyBuffOffered(def) or "off" end
  self.db.targetBuffs[key]=enabled==true
  self:InvalidateAura("target"); self:RequestRefresh("target buff toggle",0)
end

function B:SetNearbyBuffAllowed(def,allowed)
  local key=self:RootKey(def)
  if A.Combat() or not key then return end
  self.db.nearbyBuffs[key]=allowed==true
  self:InvalidateAura()
  self:RequestRefresh("nearby spell settings",0)
end

function B:TargetBuffEnabled(b)
  if b and b.kind=="blessing" and self.db.targetClassBlessings then return true end
  local key=self:RootKey(b)
  if not key then return false end
  local value=self.db.targetBuffs and self.db.targetBuffs[key]
  if b.classWide then return value==true end
  if type(value)=="boolean" then return value end
  -- Unset: everyday buffs are offered to friendly targets, situational ones (Dampen/Amplify Magic,
  -- Shadow Protection, Fear Ward, Water Breathing, Unending Breath...) stay opt-in.
  local root=self:FindBuff(key) or b
  return root.defaultOn==true
end

-- Which classes a friendly target or Nearby player may receive this buff on. A class the player set
-- always wins. Unset: buffs for mana users (Arcane Intellect, Divine Spirit) follow their class list
-- everywhere; other buffs follow it for Nearby players (as before) and go to any class you target
-- yourself. Blessings keep their own choices.
function B:TargetManaOnly(b)
  local root=b and (self:FindBuff(self:RootKey(b)) or b)
  if not root or type(root.target)~="table" then return false end
  for _,c in ipairs(root.target) do if c=="WARRIOR" or c=="ROGUE" then return false end end
  return true
end
function B:TargetClassAllowed(b,class,nearby)
  if not b or b.kind=="blessing" or not A.Text(class) then return true end
  local key=self:RootKey(b); local root=self:FindBuff(key) or b
  local map=key and self.db.targetClasses and self.db.targetClasses[key]
  if type(map)=="table" and type(map[class])=="boolean" then return map[class] end
  if type(root.target)~="table" then return true end
  if not nearby and not self:TargetManaOnly(b) then return true end
  for _,c in ipairs(root.target) do if c==class then return true end end
  return false
end
function B:SetTargetClassAllowed(b,class,allowed)
  if A.Combat() or not b or not A.Text(class) then return end
  local key=self:RootKey(b); if not key then return end
  local d=self.db
  -- Store only deliberate edits. Unedited classes retain each scope's established defaults.
  if not d.targetClasses[key] then d.targetClasses[key]={} end
  d.targetClasses[key][class]=allowed and true or false
  self:InvalidateAura(); self:RequestRefresh("target classes",0)
end
-- Short summary for the Target page button.
function B:TargetClassSummary(b)
  local key=self:RootKey(b); local map=key and self.db.targetClasses[key]
  if type(map)~="table" then
    if self:TargetManaOnly(b) then return self:Text("Mana users") end
    local root=self:FindBuff(key) or b
    return root.target and self:Text("Default") or self:Text("All")
  end
  local n=0; for _,c in ipairs(B.RecipientClasses) do if self:TargetClassAllowed(b,c,true) then n=n+1 end end
  if n==#B.RecipientClasses then return self:Text("All") end
  if n==0 then return self:Text("None") end
  return self:Text("%d classes",n)
end
function B:ResetTargetClasses(b)
  local key=b and self:RootKey(b); if not key or A.Combat() then return end
  self.db.targetClasses[key]=nil; self:InvalidateAura(); self:RequestRefresh("target classes",0)
end
function B:TargetRebuffSeconds(b)
  if b and b.kind=="blessing" and self.db.targetClassBlessings then return self.db.targetSeconds or 300 end
  local key=self:RootKey(b)
  local value=key and self.db.targetBuffSeconds and self.db.targetBuffSeconds[key]
  if type(value)=="number" then return math.max(0,math.min(1800,value)) end
  return self.db.targetSeconds or 300
end

-- The order for the friendly target and Nearby players. Buffs without a place of their own follow in the order of My buffs.
-- Always a new list when it differs, because the class list is shared.
function B:TargetOrder(list)
  local own=self.db.targetPriorities; if type(own)~="table" or not next(own) then return list end
  local out,place={},{}
  for i,b in ipairs(list) do
    local rank=own[self:RootKey(b)]; out[i]=b; place[b]=(A.Number(rank) and rank or 1000)*1000+i
  end
  table.sort(out,function(a,b) return place[a]<place[b] end)
  return out
end

function B:TargetAssignableBuffs()
  local out={}
  for _,b in ipairs(self:TargetOrder(self:ClassList())) do
    local supported=self:Supported(b)
    if supported and not b.singleKey and (b.kind=="single" or b.kind=="blessing") then out[#out+1]=b end
  end
  return out
end

function B:GroupNeed(b,context)
  local settings=self:GroupSettings(context,false)
  local key=self:RootKey(b)
  local value=key and settings.buffGroupNeed and settings.buffGroupNeed[key]
  if type(value)=="number" then return math.max(1,math.min(5,math.floor(value+0.5))) end
  if b and (b.kind=="blessing" or b.classWide) then return settings.blessingNeed or b.minNeed or 2 end
  return settings.groupNeed or (b and b.minNeed) or 3
end

function B:SetGroupNeed(b,value,context)
  local settings=self:GroupSettings(context or self:ActiveGroupContext(),true) or self.db
  local key=self:RootKey(b)
  if not key then return end
  local pair=b and b.groupKey and self:FindBuff(b.groupKey) or b
  local fallback=(pair and (pair.kind=="blessing" or pair.classWide)) and settings.blessingNeed or settings.groupNeed
  value=math.max(1,math.min(5,math.floor((tonumber(value) or fallback or 3)+0.5)))
  if value==(fallback or 3) then settings.buffGroupNeed[key]=nil else settings.buffGroupNeed[key]=value end
end

function B:NormalizeGroupNeeds(context)
  local settings=self:GroupSettings(context or self:ActiveGroupContext(),true) or self.db
  for key,value in pairs(settings.buffGroupNeed or {}) do
    local b=self:FindBuff(key)
    local pair=b and b.groupKey and self:FindBuff(b.groupKey) or b
    local fallback=(pair and (pair.kind=="blessing" or pair.classWide)) and settings.blessingNeed or settings.groupNeed
    if not b or value==(fallback or 3) then settings.buffGroupNeed[key]=nil end
  end
end

function B:RootKey(b)
  return b and (b.singleKey or b.key) or nil
end

function B:GroupSelected(b, group,context)
  local settings=self:GroupSettings(context,false)
  group=tonumber(group)
  if not group or group<1 or group>8 then return false end
  local key=self:RootKey(b)
  local map=key and settings.buffGroups and settings.buffGroups[key]
  if type(map)=="table" and type(map[group])=="boolean" then return map[group] end
  return settings.raidGroups and settings.raidGroups[group]==true
end

function B:EnsureBuffGroups(b,context)
  local settings=self:GroupSettings(context or self:ActiveGroupContext(),true) or self.db
  local key=self:RootKey(b)
  if not key then return nil end
  if type(settings.buffGroups[key])~="table" then
    local map={}
    for i=1,8 do map[i]=settings.raidGroups[i]==true end
    settings.buffGroups[key]=map
  end
  return settings.buffGroups[key]
end

function B:BuffGroupsDifferFromDefault(b,context)
  local settings=self:GroupSettings(context,false)
  local key=self:RootKey(b)
  local map=key and settings.buffGroups and settings.buffGroups[key]
  if type(map)~="table" then return false end
  for i=1,8 do
    if (map[i]==true) ~= (settings.raidGroups[i]==true) then return true end
  end
  return false
end

function B:NormalizeBuffGroups(b,context)
  local settings=self:GroupSettings(context or self:ActiveGroupContext(),true) or self.db
  local key=self:RootKey(b)
  if not key or not settings.buffGroups then return false end
  if type(settings.buffGroups[key])=="table" and not self:BuffGroupsDifferFromDefault(b,context) then
    settings.buffGroups[key]=nil
    return true
  end
  return false
end

function B:GroupAssignableBuffs()
  local out={}
  for _,b in ipairs(self:ClassList()) do
    local supported=self:Supported(b)
    if supported and not b.singleKey and self:BuffGroupCapabilities(b).assignable then
      out[#out+1]=b
    end
  end
  return out
end

function B:NormalizeAllBuffGroups(context)
  local settings=self:GroupSettings(context,false)
  for _,b in ipairs(self:GroupAssignableBuffs()) do self:NormalizeBuffGroups(b,context) end
end

function B:ReconcileRaidGroupColumn(group,context)
  local settings=self:GroupSettings(context or self:ActiveGroupContext(),true) or self.db
  group=tonumber(group)
  if not group or group<1 or group>8 then return end
  local buffs=self:GroupAssignableBuffs()
  if #buffs==0 then return end

  local first=self:GroupSelected(buffs[1],group,context)
  for i=2,#buffs do
    if self:GroupSelected(buffs[i],group,context) ~= first then
      return -- Mixed assignments: keep the current default unchanged.
    end
  end

  -- If every per-buff row now agrees, promote that common value to the default.
  settings.raidGroups[group]=first==true
  self:NormalizeAllBuffGroups(context)
end

function B:GroupColumnState(group,context)
  local settings=self:GroupSettings(context,false)
  local buffs=self:GroupAssignableBuffs()
  if #buffs==0 then return settings.raidGroups[group] and "on" or "off" end
  local first=self:GroupSelected(buffs[1],group,context)
  for i=2,#buffs do
    if self:GroupSelected(buffs[i],group,context) ~= first then return "mixed" end
  end
  return first and "on" or "off"
end

function B:SetRaidGroupColumn(group,value,context)
  local settings=self:GroupSettings(context or self:ActiveGroupContext(),true) or self.db
  group=tonumber(group)
  if not group or group<1 or group>8 then return end
  value=value==true
  settings.raidGroups[group]=value
  for _,b in ipairs(self:GroupAssignableBuffs()) do
    local key=self:RootKey(b)
    local map=key and settings.buffGroups[key]
    if type(map)=="table" then map[group]=value end
    self:NormalizeBuffGroups(b,context)
  end
end

function B:Enabled(b,settings)
  -- Group versions inherit the single-buff toggle so users manage one logical buff.
  if b.singleKey then
    local single=self:FindBuff(b.singleKey)
    if single then return self:Enabled(single,settings) end
  end
  local values=settings and settings.buffs or self:Preference("buffs")
  local v = values[b.key]
  if v ~= nil then return v == true end
  -- One blessing family at a time by default (one Paladin's blessings replace each other):
  -- Kings when it is known (talent), otherwise Might, which every Paladin learns early.
  if b.kind == "blessing" then
    if b.key=="bok" then return true end
    if b.key=="bom" then local kings=self:FindBuff("bok"); return not (kings and self:Resolve(kings,"player")) end
    return false
  end
  if b.key=="ice-armor" or b.key=="frost-armor" or b.key=="demon-skin" then return true end
  return b.defaultOn == true
end

function A.Known(id)
  return A.Call(C_SpellBook and C_SpellBook.IsSpellKnown, id,
    Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player) == true
end
function B:ScanBook()
  self.consumableCoverage=nil
  self.book = {}
  self.coverCache = {}
  self.resolveCache = {}
  self.rankChoiceCache = {}
  self.dataPending = false
  local S = C_SpellBook
  local n,err = A.Call(S and S.GetNumSpellBookSkillLines)
  if not A.Number(n) or n < 1 then self.bookIssue = err or "spellbook not ready"; return end
  local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
  if bank == nil then self.bookIssue = "Player spell bank unavailable"; return end
  self.bookIssue = nil
  for line=1,n do
    local info = A.Call(S.GetSpellBookSkillLineInfo, line)
    if type(info)=="table" and A.Number(info.itemIndexOffset) and A.Number(info.numSpellBookItems) then
      for slot=info.itemIndexOffset+1, info.itemIndexOffset+info.numSpellBookItems do
        local item = A.Call(S.GetSpellBookItemInfo, slot, bank)
        if type(item)=="table" and A.Number(item.spellID) and A.Known(item.spellID)
          and A.Public(item.isPassive) and not item.isPassive
          and A.Public(item.isOffSpec) and not item.isOffSpec then
          local name = A.Call(C_Spell and C_Spell.GetSpellName, item.spellID)
          if A.Text(name) then
            self.book[#self.book+1] = {id=item.spellID, name=name, slot=slot,
              rank=A.Text(item.subName) and item.subName or "",
              level=A.Call(S.GetSpellBookItemLevelLearned,slot,bank)}
          end
        end
      end
    else self.bookIssue = "incomplete spellbook scan" end
  end
end

-- Spell resolution is intentionally split in two: expensive spellbook/name/rank
-- discovery is cached until the book changes; per-target resolution only picks
-- the highest verified rank that target can receive.
function B:Candidates(b)
  self.resolveCache = self.resolveCache or {}
  local cached = self.resolveCache[b.key]
  if cached then return cached.list,cached.reason end

  local candidates,seen,names,ids = {},{},{[fold(b.name)]=true},{}
  local pending=false
  for order,id in ipairs(b.ranks or {}) do
    ids[id] = order
    local name = A.Call(C_Spell and C_Spell.GetSpellName,id)
    if A.Text(name) then names[fold(name)] = true end
  end
  local function add(id, entry)
    if seen[id] or not A.Known(id) then return end
    seen[id] = true
    local name = A.Call(C_Spell and C_Spell.GetSpellName,id)
    local icon = A.Call(C_Spell and C_Spell.GetSpellTexture,id)
    local iconValid=(A.Number(icon) and icon>0 and icon~=134400)
      or (A.Text(icon) and not icon:lower():find("inv_misc_questionmark",1,true))
    if not A.Text(name) or not iconValid then
      pending=true; self.dataPending=true
      self.requested=self.requested or {}
      if not self.requested[id] or GetTime()-self.requested[id]>5 then
        self.requested[id]=GetTime()
        A.Call(C_Spell and C_Spell.RequestLoadSpellData,id)
      end
      return
    end
    local passive = A.Call(C_Spell and C_Spell.IsSpellPassive,id)
    if passive ~= false then return end
    local level = entry and entry.level or A.Call(C_Spell and C_Spell.GetSpellLevelLearned,id)
    if not A.Number(level) or level < 1 then level = self.RankLevel[id] end
    local rank = entry and entry.rank or A.Call(C_Spell and C_Spell.GetSpellSubtext,id)
    candidates[#candidates+1] = {id=id, name=name, icon=icon, level=level,
      rank=A.Text(rank) and rank or "", slot=entry and entry.slot, order=ids[id]}
  end
  for _,entry in ipairs(self.book or {}) do
    if ids[entry.id] or names[fold(entry.name)] then add(entry.id,entry) end
  end
  for _,id in ipairs(b.ranks or {}) do add(id) end
  table.sort(candidates,function(a,c)
    local al,cl = a.level or 0,c.level or 0
    if al ~= cl then return al > cl end
    if a.order and c.order then return a.order < c.order end
    local ar,cr = tonumber(a.rank:match("(%d+)")),tonumber(c.rank:match("(%d+)"))
    if ar and cr and ar ~= cr then return ar > cr end
    return a.id < c.id
  end)
  local reason = #candidates==0 and "no known active spell with name and icon (or spell data not ready)" or nil
  -- Never cache an unresolved result while spell data is still loading; the
  -- scheduled retry must be able to see newly available name/icon data.
  if not pending then self.resolveCache[b.key]={list=candidates,reason=reason} end
  return candidates,reason
end

-- Known ordinary and paired group ranks use the ten-level recipient allowance.
-- Unusual unpaired effects retain their own existing policy.
-- Use catalog rank levels, not a potentially Level-Linked learning API value.
local recipientRankAllowance={motw=true,thorns=true,ai=true,dampen=true,amplify=true,
  fort=true,spirit=true,sp=true,bom=true,bow=true}
local function recipientMinimum(self,b,c)
  local level=self.RankLevel[c.id]
  if (recipientRankAllowance[b.key] or b.singleKey) and c.order and b.ranks[c.order]==c.id
    and A.Number(level) and level>=1 then
    return math.max(1,level-10)
  end
  -- Unknown/remapped ranks receive no inferred allowance.
  return c.level
end

function B:RighteousFuryAllowed(key)
  if key~="righteous-fury" or self.db.righteousFuryDungeonTank~=true then return true end
  local ok,inside,kind=pcall(IsInInstance)
  return ok and A.Public(inside) and A.Text(kind) and inside==true and kind=="party"
    and A.Call(UnitGroupRolesAssigned,"player")=="TANK"
end

function B:Resolve(b, unit)
  if not self:RighteousFuryAllowed(b.key) then return nil,"requires an assigned dungeon tank role" end
  local candidates,reason=self:Candidates(b)
  if not candidates or #candidates==0 then return nil,reason end
  self.rankChoiceCache=self.rankChoiceCache or {}
  local targetLevel=A.Call(UnitLevel,unit)
  local levelKey=unit=="player" and "player" or (A.Number(targetLevel) and tostring(targetLevel) or "unknown")
  local cacheKey=b.key..":"..levelKey
  local chosen=self.rankChoiceCache[cacheKey]
  if chosen==false then return nil,"no verified rank appropriate for target level" end
  if chosen then
    if self.stats then self.stats.resolveHits=(self.stats.resolveHits or 0)+1 end
  else
    if self.stats then self.stats.resolveBuilds=(self.stats.resolveBuilds or 0)+1 end
    for _,c in ipairs(candidates) do
      local minimum=recipientMinimum(self,b,c)
      if unit=="player" or (A.Number(targetLevel) and A.Number(minimum) and targetLevel>=minimum) then
        if #candidates>1 and not A.Number(c.level) and not c.order then
          return nil,"ambiguous rank ordering for remapped spell"
        end
        chosen=c; break
      end
    end
    if not chosen then self.rankChoiceCache[cacheKey]=false; return nil,"no verified rank appropriate for target level" end
    self.rankChoiceCache[cacheKey]=chosen
  end
  local action={id=chosen.id,name=chosen.name,icon=chosen.icon,level=chosen.level,rank=chosen.rank,slot=chosen.slot,order=chosen.order,
    key=b.key,target=unit,known=true,secureType="spell",valid=false}
  action.targetName=A.Call(UnitName,unit) or unit
  action.targetGUID=A.Call(UnitGUID,unit)
  return action
end

local function compactAura(data)
  if not A.Public(data) then return nil,"restricted aura record" end
  if type(data)~="table" then return nil,"unexpected aura shape" end
  local name,spellId,duration,expirationTime=data.name,data.spellId,data.duration,data.expirationTime
  local publicName=A.Text(name) and name or nil
  local publicID=A.Number(spellId) and spellId or nil
  if not publicName and not publicID then return nil,"aura identity unreadable" end
  return {sourceUnit=A.Text(data.sourceUnit) and data.sourceUnit or nil, name=publicName,spellId=publicID,
    applications=A.Number(data.applications) and data.applications>=0 and data.applications==math.floor(data.applications) and data.applications or nil,
    auraInstanceID=A.Number(data.auraInstanceID) and data.auraInstanceID or nil,
    icon=(A.Number(data.icon) or A.Text(data.icon)) and data.icon or nil,
    timingRestricted=not A.Public(duration) or not A.Public(expirationTime),
    duration=A.Number(duration) and duration or nil,expirationTime=A.Number(expirationTime) and expirationTime or nil}
end

-- A successful empty table is an EMPTY scan, never an error/unknown scan.
-- Prefer the batch API on Forever 1.60.1; fall back to indexed reads only if needed.
function A.Auras(unit)
  if A.Combat() then return nil,"combat: aura reading suspended" end
  if C_Secrets and C_Secrets.ShouldAurasBeSecret then
    local restricted,err=A.Call(C_Secrets.ShouldAurasBeSecret)
    if err or restricted~=false then return nil,"aura secrecy active or unreadable" end
  end
  if A.Call(UnitExists,unit) ~= true then return nil,"unit unavailable" end

  local U=C_UnitAuras
  if U and type(U.GetUnitAuras)=="function" then
    local data,err=A.Call(U.GetUnitAuras,unit,"HELPFUL",255)
    if err then return nil,err end
    if type(data)=="table" then
      if #data>=255 then return nil,"aura batch may be truncated" end
      local result={}
      for i=1,#data do
        local aura,why=compactAura(data[i])
        if aura then result[#result+1]=aura; if aura.timingRestricted then result.timingRestricted=true end
        else result.incomplete=true; result.error=why end
      end
      return result
    elseif data~=nil then return nil,"unexpected aura batch shape" end
  end

  local result={}
  for i=1,255 do
    local data,err=A.Call(U and U.GetAuraDataByIndex,unit,i,"HELPFUL")
    if err=="restricted value" then data={} elseif err then return nil,err end
    if data==nil then return result end
    local aura,why=compactAura(data)
    if aura then result[#result+1]=aura; if aura.timingRestricted then result.timingRestricted=true end
    else result.incomplete=true; result.error=why end
  end
  return nil,"aura scan did not terminate"
end

function B:InvalidateAura(unit)
  self.auraCache=self.auraCache or {}
  if unit then self.auraCache[unit]=nil else self.auraCache={} end
end

function B:GetAuras(unit,force,partial)
  self.auraCache=self.auraCache or {}
  local guid=A.Call(UnitGUID,unit)
  local now=GetTime()
  local fresh=self.buffAuraFresh
  if fresh and now<fresh.untilTime and fresh.unit==unit and fresh.guid==guid then force=true end
  local cached=not force and self.auraCache[unit] or nil
  local ttl=unit=="target" and 2 or 10
  if cached and A.Text(guid) and cached.guid==guid and now-(cached.at or 0)<=ttl then
    if self.stats then self.stats.auraHits=(self.stats.auraHits or 0)+1 end
    if not partial and (cached.auras.incomplete or cached.auras.timingRestricted) then return nil,cached.auras.error or "restricted aura value" end
    return cached.auras,cached.error
  end
  if self.stats then self.stats.auraScans=(self.stats.auraScans or 0)+1 end
  local auras,err=A.Auras(unit)
  if not auras or auras.incomplete then self.buffDataUnavailable=true end
  -- Cache successful scans only. Errors/restrictions are retried after the normal scheduler delay.
  if auras and not auras.incomplete and not auras.timingRestricted and A.Text(guid) then self.auraCache[unit]={guid=guid,at=now,auras=auras} end
  if auras and not partial and (auras.incomplete or auras.timingRestricted) then return nil,auras.error or "restricted aura value" end
  return auras,err
end

-- BG aura restrictions are per spell. Never infer absence from a refused lookup.
function B:BGSelfMode()
  if type(IsInInstance)~="function" then return false end
  local ok,inside,kind=pcall(IsInInstance)
  if not ok or not A.Public(inside) or not A.Public(kind) or inside~=true or kind~="pvp" then return false end
  if not C_Secrets or type(C_Secrets.ShouldAurasBeSecret)~="function" then return false end
  local restricted,err=A.Call(C_Secrets.ShouldAurasBeSecret)
  return err~=nil or restricted~=false
end

local function bgFamily(b)
  return b.kind=="blessing" and "blessing" or b.coverageFamily or b.key
end
-- Only a prepared player cast has independent evidence of the recipient.
-- A short name alone must never confirm an unrelated manual cast.
local function bgPreparedSelfName(recipient,full)
  if recipient=="player" then return true end
  if not A.Text(full) then return false end
  local realm=A.Call(GetNormalizedRealmName) or A.Call(GetRealmName)
  local function normalize(name)
    if A.Text(realm) then
      local base,suffix=name:match("^(.-)%-(.+)$")
      if suffix and suffix:gsub("%s",""):lower()==realm:gsub("%s",""):lower() then name=base end
    end
    return name:gsub("[%s%-]+"," "):lower()
  end
  local have,want=normalize(recipient),normalize(full)
  return have==want or have==want:match("^%S+")
end
function B:BGSelfRecoveryEvent(event,unit,castGUID,id,recipient)
  if event=="PLAYER_ENTERING_WORLD" or event=="ZONE_CHANGED_NEW_AREA" then self.bgSelfRecovery=nil
  elseif event=="PLAYER_DEAD" then
    self.bgSelfRecovery=nil
    local guid=A.Call(UnitGUID,"player")
    if self.buffCastAttempt then self.buffCastAttempt.bgSelfKey=nil end
    if self.db.bgSelfRecovery==true and self:BGSelfMode() and A.Text(guid) then
      self.bgSelfRecovery={guid=guid,db=self.db,covered={},at=GetTime()}
    end
  elseif unit=="player" and self.bgSelfRecovery then
    local state,attempt=self.bgSelfRecovery,self.buffCastAttempt
    if event=="UNIT_SPELLCAST_SENT" then
      state.sent=nil
      if not self.db.bgSelfRecovery or state.db~=self.db or not A.Number(id) then return end
      -- The target may have changed by SUCCEEDED. Use only the exact public
      -- recipient supplied at send time, never a first-name or target guess.
      local named=A.Text(recipient)
      local full=named and self:UnitFullName("player")
      local own=named and recipient==full
      if (own or (attempt and attempt.bgSelfKey and id==attempt.id and named and bgPreparedSelfName(recipient,full))) and A.Text(castGUID) then
        state.sent={id=id,cast=castGUID,at=GetTime()}
      end
      if attempt and attempt.bgSelfKey and id==attempt.id then
        if (named and not own and not bgPreparedSelfName(recipient,full)) or (attempt.bgCastGUID and A.Text(castGUID) and attempt.bgCastGUID~=castGUID) then
          attempt.bgSelfKey=nil
        elseif A.Text(castGUID) then attempt.bgCastGUID=castGUID end
      end
    elseif event=="UNIT_SPELLCAST_FAILED" or event=="UNIT_SPELLCAST_INTERRUPTED" then
      if state.sent and (not A.Text(castGUID) or state.sent.cast==castGUID) then state.sent=nil end
      if attempt then attempt.bgSelfKey=nil end
    end
  end
end
function B:BGSelfRecoveryMissing(b)
  local state=self.bgSelfRecovery
  return self.db.bgSelfRecovery==true and state and state.db==self.db and state.guid==A.Call(UnitGUID,"player")
    and not state.covered[bgFamily(b)] and true or false
end
function B:ConfirmBGSelfCast(unit,id,castGUID)
  local state,attempt=self.bgSelfRecovery,self.buffCastAttempt
  if unit~="player" or not state or state.db~=self.db or self.db.bgSelfRecovery~=true or not self:BGSelfMode()
    or state.guid~=A.Call(UnitGUID,"player") or not A.Number(id) then return end
  local sent=state.sent
  local own=sent and A.Text(castGUID) and sent.cast==castGUID and sent.id==id and GetTime()-sent.at<=8
  if sent and (own or GetTime()-sent.at>8) then state.sent=nil end
  -- Untargetable personal spells already prove self use. For targeted spells
  -- the matched SENT/SUCCEEDED pair also covers manual and group variants.
  local class=A.Class("player")
  for _,b in ipairs(self.Buffs) do
    local personal=b.kind=="self" or b.kind=="aura" or b.kind=="aspect" or b.kind=="seal" or b.key=="battle-shout"
    if b.class==class and (personal or (own and (b.kind=="single" or b.kind=="blessing" or b.kind=="group"))) then
      for _,spell in ipairs(b.ranks or {}) do
        if spell==id then
          state.covered[bgFamily(b)]=true
          if attempt and attempt.id==id then attempt.bgSelfKey=nil end
          return
        end
      end
    end
  end
  if not attempt or not attempt.bgSelfKey or attempt.unit~="player" or not A.Number(id) or id~=attempt.id
    or GetTime()-attempt.at>8 or attempt.guid~=state.guid or state.guid~=A.Call(UnitGUID,"player") then return end
  if attempt.bgCastGUID and (not A.Text(castGUID) or castGUID~=attempt.bgCastGUID) then return end
  local b=self:FindBuff(attempt.bgSelfKey)
  if b then state.covered[bgFamily(b)]=true end
  attempt.bgSelfKey=nil
end
-- Preserve the number of returned values: a refused query may return nothing,
-- while a readable absent aura returns one explicit nil.
local function bgRead(fn,...)
  local function result(...) return select("#",...),... end
  local function invoke(...) return result(fn(...)) end
  local ok,count,value=pcall(invoke,...)
  if not ok or count==0 then return nil,false end
  if not A.Public(value) then return nil,false,true end
  return value,true
end
function B:BGSelfAuras(b)
  if A.Combat() or not self:BGSelfMode() then return nil,"BG self check unavailable" end
  local lookup=C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
  local unitLookup=C_UnitAuras and C_UnitAuras.GetUnitAuraBySpellID
  local predicate=C_Secrets and C_Secrets.ShouldSpellAuraBeSecret
  if (type(lookup)~="function" and type(unitLookup)~="function") or type(predicate)~="function" then return nil,"spell-specific aura API unavailable" end
  local ids={}
  for _,other in ipairs(self.Buffs) do
    local sameCover=b.covers and other.covers==b.covers and (b.kind~="aspect" or other.key==b.key or self:Enabled(other))
    if other.key==b.key or sameCover
      or (b.kind=="blessing" and other.kind=="blessing") then
      for _,id in ipairs(other.ranks or {}) do ids[id]=true end
      for _,id in ipairs(other.auraIDs or {}) do ids[id]=true end
    end
  end
  local unknown=false
  for id in pairs(ids) do
    local secret,err=A.Call(predicate,id)
    if err or secret~=false then unknown=true
    else
      local aura,readable
      if type(lookup)=="function" then aura,readable=bgRead(lookup,id) end
      -- A public player nil with a clear secrecy predicate is evidence of
      -- absence. An unavailable optional lookup adds no evidence either way.
      -- A protected or malformed result still makes absence unsafe.
      if type(unitLookup)=="function" and type(aura)~="table" then
        local other,ok,protected=bgRead(unitLookup,"player",id)
        if type(other)=="table" or type(lookup)~="function" then
          aura,readable=other,ok
        elseif protected or other~=nil then readable=false end
      end
      if not readable then unknown=true
      elseif type(aura)=="table" then
        local state=self.bgSelfRecovery
        if state and state.db==self.db and state.guid==A.Call(UnitGUID,"player") then state.covered[bgFamily(b)]=true end
        local apps=A.Public(aura.applications) and A.Number(aura.applications) and aura.applications or nil
        -- Use public timing when supplied; hidden fields must never become zero-time gaps.
        if A.Number(aura.duration) and aura.duration>0 and A.Number(aura.expirationTime) and aura.expirationTime>GetTime() then
          return {{spellId=id,name=b.name,duration=aura.duration,expirationTime=aura.expirationTime,applications=apps}},nil,false
        end
        return {{spellId=id,name=b.name,duration=0,expirationTime=0,applications=apps}},nil,true
      elseif aura~=nil then unknown=true end
    end
  end
  if unknown then
    if self:BGSelfRecoveryMissing(b) then return {},nil,false,"after-death" end
    return nil,"self buff hidden or unreadable"
  end
  return {}
end

local bgSelfKinds={single=true,self=true,blessing=true,seal=true,aura=true}
local bgSelfAspects={["aspect-hawk"]=true,["aspect-monkey"]=true,["aspect-cheetah"]=true,["aspect-beast"]=true}
function B:SelectBGSelf()
  self:AddDiag("Battleground: self-only spell checks; hidden buffs are not treated as missing")
  local list,err=self:ClassList()
  if err then return nil,err end
  local unknown=false
  for _,b in ipairs(list) do
    if not b.singleKey and (bgSelfKinds[b.kind] or b.key=="battle-shout" or bgSelfAspects[b.key])
      and self:Enabled(b) and self:Supported(b) then
      local action=self:Resolve(b,"player")
      if action then
        local auras,why,present,recovery=self:BGSelfAuras(b)
        if auras and not present then
          local missing,_,_,_,wake=self:Missing(b,action,auras)
          self:ConsiderWake(wake)
          if missing and not (self.HelperSuppressed and self:HelperSuppressed(action)) then
            action.bgSelf=true; action.bgRecovery=recovery~=nil; action.needState="missing"
            action.reason=recovery and "Battleground rebuff after death: buff status unverified" or "Battleground self buff: verified missing"
            if self:Validate(action) then action.selectedAt=GetTime(); return action,"ready" end
          end
        elseif not auras then unknown=true; self:AddDiag(b.key.." -> player: "..tostring(why)) end
      end
    end
  end
  if self.manaBlocked then return nil,"Battleground self buffs: not enough mana" end
  if self.cooldownBlocked then return nil,"Battleground self buffs: waiting for cooldown" end
  if unknown then self.buffDataUnavailable=true; return nil,"Battleground self buffs: some buff information is hidden" end
  return nil,"Battleground self buffs: nothing actionable"
end

function B:BuffCoverage(b,action)
  self.coverCache=self.coverCache or {}
  local cacheKey=b.key .. ":" .. action.id
  local cached=self.coverCache[cacheKey]
  local ids,names
  if cached then ids,names=cached.ids,cached.names else
    ids,names = {[action.id]=true},{}
    local actionName=fold(action.name); if actionName~="" then names[actionName]=true end
    for _,id in ipairs(b.ranks or {}) do ids[id]=true end
    for _,id in ipairs(b.auraIDs or {}) do ids[id]=true end
    for _,name in ipairs(b.covers or {}) do
      -- Aspects replace each other. One you have not chosen as a reminder (Cheetah, Pack) does not
      -- count as the chosen aspect, so the reminder still appears while it is active.
      local other
      if b.kind=="aspect" and name~=b.name then
        for _,candidate in ipairs(self.Buffs) do if candidate.class==b.class and candidate.name==name then other=candidate; break end end
      end
      if not other or self:Enabled(other) then names[fold(name)]=true end
    end
    -- Localized coverage names are obtained from the catalog's related IDs.
    for _,other in ipairs(self.Buffs) do
      if names[fold(other.name)] then
        for _,id in ipairs(other.ranks or {}) do
          ids[id]=true
          local n = A.Call(C_Spell and C_Spell.GetSpellName,id)
          if A.Text(n) then names[fold(n)]=true end
        end
      end
    end
    self.coverCache[cacheKey]={ids=ids,names=names}
  end
  return ids,names
end

function B:ShieldChargeLimit(b,settings)
  if not b or (b.key~="lightning-shield" and b.key~="water-shield") then return 0 end
  local values=settings and settings.buffCharges or self:Preference("buffCharges")
  local value=type(values)=="table" and values[b.key]
  return A.Number(value) and math.max(0,math.min(2,math.floor(value))) or 0
end

-- Compare known ranks for personal buffs, instanced group buffs and opted-in Nearby buffs.
-- Single-rank effects, weapon coatings, and mutually exclusive different spells are never upgraded.
-- Paired group equivalents need a verified lower strength tier inside a PvE instance.
function B:BuffSupportsRankUpgrades(b) return b and recipientRankAllowance[b.key]==true or false end
local function ownOrUnknownOtherBlessing(self,unit,auras,family)
  local player=A.Call(UnitGUID,"player")
  for _,aura in ipairs(auras) do
    local other=self:BlessingAuraFamily(aura)
    if other and other~=family then
      local source=aura.sourceUnit
      local isOwn=source=="player" and true or (source and A.Call(UnitIsUnit,source,"player"))
      local resolved=isOwn==true or (isOwn==false and A.Call(UnitExists,source)==true)
      if not resolved then
        local caster=self:AuraCasterGUID(unit,aura)
        if A.Text(caster) and caster:match("^Player%-") and A.Text(player) then
          isOwn=caster==player; resolved=true
        end
      end
      if not resolved and A.Number(aura.auraInstanceID) then
        local query=C_UnitAuras and C_UnitAuras.IsAuraFilteredOutByInstanceID
        local absent=A.Call(query,unit,aura.auraInstanceID,"HELPFUL")
        if absent==false then
          local filtered=A.Call(query,unit,aura.auraInstanceID,"HELPFUL|PLAYER")
          if type(filtered)=="boolean" then isOwn=not filtered; resolved=true end
        end
      end
      if isOwn==true or not resolved then return true end
    end
  end
  return false
end
function B:HasLowerBuffRank(b,action,auras,ids,names,paired)
  if auras.incomplete or auras.timingRestricted then return false end
  local order={}; for index,id in ipairs(b.ranks or {}) do order[id]=index end
  local selected=order[action.id]; local selectedLevel=self.RankLevel[action.id]
  if not selected or not A.Number(selectedLevel) then return false end
  local found=false
  local now=GetTime()
  for _,aura in ipairs(auras) do
    if ids[aura.spellId] or (A.Text(aura.name) and names[fold(aura.name)]) then
      local current=order[aura.spellId]; local level=self.RankLevel[aura.spellId]
      local lower=current and current>selected
      if not current and paired then
        for _,id in ipairs(paired.ranks) do if id==aura.spellId then lower=true; break end end
      end
      local timed=A.Number(aura.duration) and aura.duration>0 and A.Number(aura.expirationTime) and aura.expirationTime>now
      local permanent=b.permanent==true and aura.duration==0 and aura.expirationTime==0
      if not lower or not A.Number(level) or level>=selectedLevel or not (timed or permanent) then return false end
      found=true
    end
  end
  return found
end

local function rankUpgrade(self,b,action,auras,ids,names)
  if b.singleKey or b.kind=="weapon" or b.kind=="tracking" or b.kind=="pet"
    or #(b.ranks or {})<2 or self:BGSelfMode() then return false end
  local external=b.kind=="single" or b.kind=="blessing"
  local personal=action.target=="player"
  -- Preserve the Nearby decision at the fresh click check.
  local nearby=recipientRankAllowance[b.key]==true and (self.nearbyRankUpgradeScan or (action.nearby and not action.nearbyTarget)) and self.db.nearbyRankUpgrades==true
  local group=external and A.Text(action.target) and (action.target:match("^party%d+$") or action.target:match("^raid%d+$"))
    and self:InGroupInstance()
  if not (personal or nearby or group) then return false end
  if group and b.kind=="blessing" and not self:BlessingAssignmentsActive()
    and ownOrUnknownOtherBlessing(self,action.target,auras,b.key) then return false end
  local paired=(group or (personal and b.groupKey and self:InGroupInstance())) and b.groupKey and self:FindBuff(b.groupKey)
  return self:HasLowerBuffRank(b,action,auras,ids,names,paired)
end

-- Rank order is authoritative within one spell. Compare training tiers only
-- between the catalog's explicitly paired single and group versions.
local function strongerBuffRank(self,b,castID,auraID)
  if auraID==castID then return false end
  local selected,observed
  for index,id in ipairs(b.ranks or {}) do
    if id==castID then selected=index end
    if id==auraID then observed=index end
  end
  if not selected then return false end
  if observed then return observed<selected end
  local pairKey=b.groupKey or b.singleKey
  local pair=pairKey and self:FindBuff(pairKey)
  if not pair then return false end
  if #(b.ranks or {})<2 and #(pair.ranks or {})<2 then return false end
  local castLevel,auraLevel=self.RankLevel[castID],self.RankLevel[auraID]
  if not A.Number(castLevel) or not A.Number(auraLevel) or auraLevel<=castLevel then return false end
  for _,id in ipairs(pair.ranks) do if id==auraID then return true end end
  return false
end

function B:IsPartyBuffRecipient(unit)
  return A.Text(unit) and (unit:match("^party%d+$") or unit:match("^raid%d+$"))~=nil
end

function B:Missing(b,action,auras,rebuffSeconds)
  -- Breath buffs and Aquatic Form are only worth a reminder while the breath timer runs.
  -- A friendly player you target yourself can still get one any time, for fun or before a swim.
  if b.underwater and not self.underwater and not (b.kind~="self" and action and action.target=="target") then return false,"not underwater",0,nil,nil end
  local ids,names=self:BuffCoverage(b,action)
  if rankUpgrade(self,b,action,auras,ids,names) then return true,"rank upgrade",0,nil,nil end

  local now=GetTime()
  local matched=false
  local anySafe=false
  local latestCrossing=nil
  local bestRemaining=nil
  local shownThreshold=0
  local chargeLimit=action.target=="player" and self:ShieldChargeLimit(b) or 0
  local protectRank=action.target=="player" or self:IsPartyBuffRecipient(action.target)
  local strongerUntil
  local lowCharges=false
  for _,a in ipairs(auras) do
    -- Only our own aura occupies our Paladin aura slot. A foreign copy
    -- of the requested aura still covers it. Keep ambiguous owners protected.
    local foreign=false
    if b.kind=="aura" and A.Text(a.sourceUnit) and A.Call(UnitIsUnit,a.sourceUnit,"player")==false and A.Number(a.spellId) then
      foreign=true
      for _,id in ipairs(b.ranks or {}) do if id==a.spellId then foreign=false; break end end
    end
    if not foreign and (ids[a.spellId] or (A.Text(a.name) and names[fold(a.name)])) then
      matched=true
      if not A.Number(a.expirationTime) or a.expirationTime==0 then
        return false,"present (no expiration)",0,nil,nil
      end
      if not A.Number(a.duration) or a.duration<=0 then
        return false,"present (duration unknown)",0,nil,nil
      end
      if self.NoteBuffDuration then self:NoteBuffDuration(a.name,a.duration) end
      local configured=type(rebuffSeconds)=="number" and rebuffSeconds or self:RebuffSeconds(b)
      -- Default timing follows the buff's real length: very short buffs wait until they wear off,
      -- hour-long buffs refresh 5 minutes early. A buff's own timing always wins.
      local custom=self:Preference("buffSeconds"); custom=type(custom)=="table" and type(custom[b.singleKey or b.key])=="number"
      if type(rebuffSeconds)=="number" then
        -- Friendly targets and Nearby players: their own refresh default, with the same short-buff rule.
        local targetCustom=self.db.targetBuffSeconds; targetCustom=type(targetCustom)=="table" and type(targetCustom[self:RootKey(b)])=="number"
        if not targetCustom and a.duration<120 then configured=0 end
      elseif not custom then
        if a.duration<120 then configured=0 elseif a.duration>=2700 then configured=math.max(configured,300) end
      end
      configured=self.EarlyTopUpSeconds and self:EarlyTopUpSeconds(configured,a.duration,b) or configured
      -- Short charge-style buffs such as Nature's Grasp only remind once they are gone.
      if b.noTimer then configured=0 end
      -- Return the favor (Nearby) refreshes once a quarter of their buff is gone; otherwise half.
      local threshold=math.min(a.duration*(self.favorScan and 0.75 or 0.5),configured)
      local remaining=math.max(0,a.expirationTime-now)
      shownThreshold=math.max(shownThreshold,threshold)
      bestRemaining=math.max(bestRemaining or 0,remaining)
      local ownShield=false
      if chargeLimit>0 then for _,id in ipairs(b.ranks or {}) do if id==a.spellId then ownShield=true; break end end end
      local chargeLow=ownShield and A.Number(a.applications) and a.applications>0 and a.applications<=chargeLimit
      if protectRank and remaining>0 and strongerBuffRank(self,b,action.id,a.spellId) then
        strongerUntil=math.max(strongerUntil or 0,remaining)
      end
      if chargeLow then lowCharges=true
      elseif remaining>threshold then
        anySafe=true
        local crossing=remaining-threshold
        -- Coverage is still safe while ANY equivalent matching aura remains above threshold.
        latestCrossing=math.max(latestCrossing or 0,crossing)
      end
    end
  end
  if strongerUntil then
    -- An expiring aura may still qualify for an equal or stronger group spell.
    local groupOnly=not anySafe and not auras.incomplete
    return false,"present (stronger rank)",shownThreshold,strongerUntil,anySafe and latestCrossing or strongerUntil,groupOnly
  end
  if anySafe then return false,"present",shownThreshold,bestRemaining,latestCrossing end
  if auras.incomplete then return false,"aura scan incomplete",0,nil,nil end
  if lowCharges then return true,"low charges",shownThreshold,bestRemaining,0 end
  if matched then return true,"expiring",shownThreshold,bestRemaining,0 end
  return true,"missing",0,nil,nil
end

function B:AddDiag(text)
  if not self.captureDiagnostics then return end
  self.diagnostics=self.diagnostics or {}
  if #self.diagnostics<80 then self.diagnostics[#self.diagnostics+1]=text end
end

function B:ConsiderWake(delay)
  if not A.Number(delay) or delay<=0 then return end
  delay=math.max(0.05,delay)
  if not self.nextWakeDelay or delay<self.nextWakeDelay then self.nextWakeDelay=delay end
end

-- Exact spell range is preferred. The spellbook form is a safe fallback for
-- clients/builds where spell-ID range returns nil. Nil means unknown, not false.
function B:SpellRange(action)
  if not action or action.target=="player" then return true,"self" end
  if self.stats then self.stats.rangeChecks=(self.stats.rangeChecks or 0)+1 end
  local value=A.Call(C_Spell and C_Spell.IsSpellInRange,action.id,action.target)
  if type(value)=="boolean" then return value,"spell" end
  local S=C_SpellBook
  local bank=Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
  if action.slot and bank~=nil and S and type(S.IsSpellBookItemInRange)=="function" then
    value=A.Call(S.IsSpellBookItemInRange,action.slot,bank,action.target)
    if type(value)=="boolean" then return value,"spellbook" end
  end
  return nil,"unknown"
end

function B:TargetEligible(action,checkRange)
  if not action then return false,"no action" end
  if action.quickTarget and (not action.nearby or action.nearbyTarget) and not action.blessingAssigned then
    local entry,why=self:FriendlyTargetEntry(action.target,false,true)
    if not entry then return false,why end
  end
  if self.PvPActionAllowed then
    local allowed,why=self:PvPActionAllowed(action)
    if not allowed then return false,why end
  end
  if A.Call(UnitExists,action.target) ~= true then return false,"target unavailable" end
  if A.Call(UnitIsDeadOrGhost,action.target) ~= false then return false,"target dead or unreadable" end
  if action.target~="player" then
    if not A.Text(action.targetGUID) or A.Call(UnitGUID,action.target)~=action.targetGUID then return false,"target identity changed or unreadable" end
    if A.Call(UnitIsConnected,action.target) ~= true then return false,"target disconnected" end
    if type(UnitIsVisible)=="function" and A.Call(UnitIsVisible,action.target) ~= true then return false,"target not visible" end
    if A.Call(UnitCanAssist,"player",action.target) ~= true then return false,"target not friendly" end
    if checkRange~=false then
      local inRange,source=self:SpellRange(action)
      action.rangeSource=source
      if inRange==false then return false,"target out of range" end
      if inRange~=true then return false,"target range unknown" end
    end
  end
  return true
end

function B:AddRangeBlocked(action)
  if action and action.nearbyTarget then return end
  -- Nearby players are probed with the same Validate as the reminder, but they are never the reminder's own target: an
  -- out-of-range stranger must not pause the reminder or show as a greyed notice. Nearby actions target a nameplate unit.
  if action and A.Text(action.target) and action.target:match("^nameplate%d+$") then return end
  self.rangeBlocked=true
  if not action then return end
  self.rangeBlockedActions=self.rangeBlockedActions or {}
  self.rangeBlockedKeys=self.rangeBlockedKeys or {}
  if #self.rangeBlockedActions>=48 then return end
  local key=tostring(action.id)..":"..tostring(action.target)
  if not self.rangeBlockedKeys[key] then
    self.rangeBlockedKeys[key]=true
    self.rangeBlockedActions[#self.rangeBlockedActions+1]=action
  end
end

-- isOnGCD is trustworthy only inside SPELL_UPDATE_COOLDOWN. Remember exact
-- public timing there, then require matching timing AND a fresh independent
-- cooldown check at every later validation (including PreClick).
function B:ObserveGlobalCooldown()
  self.gcdEvidence={}
  if not self.inCooldownEvent then return end
  local class=A.Class('player')
  local function observe(id)
    if not A.Known(id) then return end
    local cd=A.Call(C_Spell and C_Spell.GetSpellCooldown,id)
    if type(cd)=="table" and A.Public(cd.isOnGCD) and cd.isOnGCD==true
      and A.Public(cd.isEnabled) and cd.isEnabled==true
      and A.Number(cd.startTime) and A.Number(cd.duration) and cd.duration>0
      and cd.startTime+cd.duration>GetTime() then
      self.gcdEvidence[id]={start=cd.startTime,duration=cd.duration}
    end
  end
  -- The aura event may arrive after the cooldown event. Snapshot all known
  -- class ranks now so the newly uncovered next candidate has event evidence.
  for _,def in ipairs(self.Buffs) do
    if def.class==class and self:Supported(def) then
      for _,id in ipairs(def.ranks or {}) do
        observe(id)
      end
    end
  end
  local intent=self.smartShiftIntent
  -- The GCD event can precede both success confirmation and the form-exit
  -- event. Collect timing now; ValidateSmartShift still requires both before
  -- it can offer a return. Do not wait for another cooldown event to learn it.
  if intent and A.Number(intent.spellID) then observe(intent.spellID) end
end

function B:OnlyGlobalCooldown(action,cd)
  -- Shown as coming up: a cooldown this short is over before its turn. Every other check still applies.
  if action and action.projected then return A.Number(cd.startTime) and A.Number(cd.duration) and cd.duration<=(self.ProjectedCooldownFloor or 0) end
  if not action or (action.source~=nil and action.source~="spell" and action.source~="smartshift") then return false end
  if not A.Number(cd.startTime) or not A.Number(cd.duration) or cd.duration<=0 or cd.startTime+cd.duration<=GetTime() then return false end
  local evidence=self.gcdEvidence and self.gcdEvidence[action.id]
  if not evidence or evidence.start~=cd.startTime or evidence.duration~=cd.duration then return false end
  local duration=A.Call(C_Spell and C_Spell.GetSpellCooldownDuration,action.id,true)
  if not duration then return false end
  local ok,remaining=pcall(function() return duration:GetRemainingDuration() end)
  if not ok or not A.Number(remaining) or remaining~=0 then return false end
  action.gcdStart=cd.startTime; action.gcdDuration=cd.duration
  self:ConsiderWake(cd.startTime+cd.duration-GetTime())
  return true
end

-- Static reagent data explains an explicit unusable group spell, but it must
-- never veto a spell the live client says is usable. Forever's Reagent Economy
-- can waive vendor reagents while SpellReagents still lists the old cost.
local function groupReagentShortage(self,action)
  for _,reagent in ipairs(self.GroupReagents and self.GroupReagents[action.id] or {}) do
    local count=A.Call(C_Item and C_Item.GetItemCount,reagent[1],false,false,false,false)
    if A.Number(count) and count<reagent[2] then return true end
  end
  return false
end

function B:Validate(action)
  if action then action.gcdStart=nil; action.gcdDuration=nil end
  if not self:SituationActionCurrent(action) then return false,"setup changed before validation" end
  if self.CastRetryBlocked and self:CastRetryBlocked(action) then return false,"recipient temporarily skipped after cast failure" end
  local paused=self:ActionPauseReason(action); if paused then return false,paused end
  if action and action.source=="readiness" then
    local needed,why=self:ReadinessStillNeeded(action)
    if not needed then return false,why end
    if action.manual then action.valid=true; return true end
    -- Readiness items (Soulstone) are revalidated by the candidate itself:
    -- stock, item spell, cooldown, usability and target. Check the unit again.
    if action.secureType=="item" then
      local eligible,why=self:TargetEligible(action,false)
      if not eligible then return false,why end
      action.valid=true; return true
    end
  end
  if action and action.source=="consumable" then
    if type(self.ValidateConsumable)~="function" then return false,"consumable provider unavailable" end
    return self:ValidateConsumable(action,false)
  end
  if not action then return false,"no action" end
  if (action.nearby and not action.nearbyTarget) or action.nearbyGroup then
    local def=self:FindBuff(action.key)
    local offered
    if action.nearby then offered=self:NearbyBuffOffered(def,def and def.kind=="blessing")
    else offered=self:NearbyBuffAllowed(def) end
    if not offered then return false,"buff excluded from Nearby" end
  end
  if not self:RighteousFuryAllowed(action.key) then return false,"requires an assigned dungeon tank role" end
  if action.quickTarget and not action.blessingAssigned then
    local def=self:FindBuff(action.key)
    if def and def.kind~="blessing" and ((not action.nearby or action.nearbyTarget) and not self:TargetBuffEnabled(def)
      or not self:TargetClassAllowed(def,A.Class(action.target),action.nearby and not action.nearbyTarget)) then return false,"target buff settings changed" end
  end
  if not self:BlessingActionAllowed(action) then return false,"blessing assignment changed" end
  if not A.Known(action.id) then return false,"spell no longer known" end
  local eligible,why=self:TargetEligible(action,true)
  if not eligible then
    if why=="target out of range" or why=="target range unknown" then self:AddRangeBlocked(action) end
    return false,why
  end
  if self.SelfBuffAwaitingAura and self:SelfBuffAwaitingAura(action) then return false,"waiting for successful self buff aura" end

  -- Current client castability is authoritative. Forever's Reagent Economy can
  -- waive a static vendor-reagent requirement, so a live usable=true must not
  -- be overridden by the historical GroupReagents table.
  local usable,err=A.SpellUsable(action.id)
  action.usable=usable==true
  if not action.usable then
    -- Preserve resource failures ahead of reagent diagnostics.
    if err==true then
      self.powerBlocked=true
      self.manaBlocked=true
      -- Nearby shortages belong to its own list, even when it shares the binding.
      if not action.nearby and not (A.Text(action.target) and action.target:match("^nameplate%d+$")) then self.mainManaBlocked=true end
      self.manaWaitIcon=self.manaWaitIcon or action.icon
      return false,"not enough mana"
    end

    -- Only an explicit live refusal may be explained by a definite static
    -- reagent shortage. Unknown usability or unreadable stock stays generic.
    if usable==false and groupReagentShortage(self,action) then
      return false,"group reagent unavailable"
    end

    self.powerBlocked=true
    return false,type(err)=="string" and err or "spell not usable (power, form, reagent or requirements)"
  end
  local cd,cdwhy = A.Call(C_Spell and C_Spell.GetSpellCooldown,action.id)
  if type(cd)~="table" then return false,cdwhy or "cooldown data unavailable" end
  if not A.Public(cd.isEnabled) or cd.isEnabled~=true then
    self.cooldownBlocked=true; return false,"cooldown disabled or unreadable"
  end
  local timing=A.Number(cd.startTime) and A.Number(cd.duration)
  if A.Public(cd.isActive) and type(cd.isActive)=="boolean" then
    if cd.isActive and not self:OnlyGlobalCooldown(action,cd) then
      self.cooldownBlocked=true
      self:HoldReminderSound(action)
      if timing then self:ConsiderWake(cd.startTime+cd.duration-GetTime()) end -- Refresh adds the safety margin once.
      return false,"cooldown / global cooldown",timing and cd or nil
    end
  elseif not timing then
    self.cooldownBlocked=true; return false,"restricted cooldown"
  elseif cd.duration>0 and cd.startTime+cd.duration>GetTime() and not self:OnlyGlobalCooldown(action,cd) then
    self.cooldownBlocked=true
    self:HoldReminderSound(action)
    self:ConsiderWake(cd.startTime+cd.duration-GetTime())
    return false,"cooldown / global cooldown",cd
  end
  action.valid=true
  return true
end

function B:InvalidateRoster()
  self.rosterCache=nil
end

function B:Roster()
  local now=GetTime()
  if self:GroupPreference("group") and self.rosterCache and now-(self.rosterCache.at or 0)<=5 then
    if self.stats then self.stats.rosterHits=(self.stats.rosterHits or 0)+1 end
    return self.rosterCache.list
  end
  if self.stats then self.stats.rosterBuilds=(self.stats.rosterBuilds or 0)+1 end
  local playerClass=A.Call(function() local _,c=UnitClass("player"); return c end)
  local roster={{unit="player",group=1,class=A.Text(playerClass) and playerClass or nil,selected=true,rosterOrder=0}}
  if not self:GroupPreference("group") then
    if self.db and self.db.buffPets==true and A.Call(UnitExists,"pet")==true and A.Call(UnitIsDeadOrGhost,"pet")==false then
      roster[2]={unit="pet",group=1,pet=true,selected=true,rosterOrder=901}
    end
    return roster
  end
  local raid=A.Call(IsInRaid)==true
  if raid then
    local n=A.Call(GetNumGroupMembers) or 0
    if A.Number(n) then
      for i=1,math.min(n,40) do
        local unit="raid"..i
        if A.Call(UnitExists,unit)==true then
          local subgroup=0
          local info={pcall(GetRaidRosterInfo,i)}
          if info[1] and A.Number(info[4]) and info[4]>=1 and info[4]<=8 then subgroup=info[4] end
          if A.Call(UnitIsUnit,unit,"player")==true then
            roster[1].group=subgroup
          else
            local class=A.Call(function() local _,c=UnitClass(unit); return c end)
            roster[#roster+1]={unit=unit,group=subgroup,class=A.Text(class) and class or nil,selected=true,rosterOrder=i}
          end
        end
      end
    end
  else
    local n=A.Call(GetNumSubgroupMembers) or 0
    if A.Number(n) then
      for i=1,math.min(n,4) do
        local unit="party"..i
        if A.Call(UnitExists,unit)==true then
          local class=A.Call(function() local _,c=UnitClass(unit); return c end)
          roster[#roster+1]={unit=unit,group=1,class=A.Text(class) and class or nil,selected=true,rosterOrder=i}
        end
      end
    end
  end
  if self.db and self.db.buffPets==true then
    local count=#roster
    for i=1,count do
      local owner=roster[i].unit
      local pet=owner=="player" and "pet" or owner:gsub("^party","partypet"):gsub("^raid","raidpet")
      if pet~=owner and A.Call(UnitExists,pet)==true and A.Call(UnitIsDeadOrGhost,pet)==false then
        roster[#roster+1]={unit=pet,group=roster[i].group,pet=true,selected=true,rosterOrder=900+i}
      end
    end
  end
  self.rosterCache={at=now,list=roster}
  return roster
end

function B:FriendlyTargetEntry(unit,nearby,checkOnly)
  unit=unit or "target"
  if unit=="target" and self.NearbyTemporaryTarget and self:NearbyTemporaryTarget() then return nil,"temporary Nearby target" end
  if not (self.db and (nearby and self:ModuleOn("nearby") and self.db.nearbyEnabled or not nearby and self.db.friendlyTarget)) then return nil,"disabled" end
  if A.Call(UnitExists,unit) ~= true then return nil,"no target" end
  if A.Call(UnitIsUnit,unit,"player") == true then return nil,"self target" end
  if A.Call(UnitCanAssist,"player",unit) ~= true then return nil,"target not friendly" end
  if A.Call(UnitIsDeadOrGhost,unit) ~= false then return nil,"target dead or unreadable" end
  local blocked=self.BlockReason and (nearby or self.db.blacklistTargets~=false) and self:BlockReason(unit)
  if blocked then return nil,blocked end
  if self.ManaFloorReached and self:ManaFloorReached() then self.powerBlocked=true; self.manaFloorBlocked=true; return nil,"saving mana" end

  -- Prefer UnitIsPlayer when the client exposes it. Fall back to the stable
  -- Player- GUID prefix so this mode never starts buffing friendly NPCs/pets.
  local isPlayer
  if type(UnitIsPlayer)=="function" then isPlayer=A.Call(UnitIsPlayer,unit) end
  if isPlayer ~= true then
    local guid=A.Call(UnitGUID,unit)
    if not A.Text(guid) or not guid:match("^Player%-") then return nil,"target is not a player" end
  end

  local class=A.Class(unit)
  if not A.Text(class) then return nil,"target class unavailable" end
  if checkOnly then return true end
  return {unit=unit,group=0,class=class,selected=true,rosterOrder=-1,quickTarget=true,nearby=nearby==true}
end


-- Explicit assignments resolve BEFORE aura coverage; family priority never changes
-- a player's chosen blessing. Player exceptions belong to this session/group only.
B.BlessingFamilies={"bok","bom","bow"}
function B:MigrateSalvation()
  if self.db.salvationVersion==1 then return end
  -- Independent Salvation must not silently expand a former exclusive choice
  -- into an additional threat buff. Keep the previous values for review.
  local old={buff=self.db.buffs.bos,mass=self.db.buffs.gbos,classes={},targets={},groupOrders={},targetOrders={}}
  for _,pair in ipairs({{self.db.blessingClasses,old.classes},{self.db.targetBlessingClasses,old.targets}}) do
    for class,key in pairs(pair[1]) do if key=="bos" then pair[2][class]=key; pair[1][class]="skip" end end
  end
  for _,pair in ipairs({{self.db.groupBlessingPriorities,old.groupOrders},{self.db.targetBlessingPriorities,old.targetOrders}}) do
    for class,order in pairs(pair[1]) do
      if type(order)=="table" then
        local clean,backup,had={},{},false
        for i=1,5 do local key=order[i]; backup[i]=key; if key=="bos" then had=true elseif key then clean[#clean+1]=key end end
        if had then pair[2][class]=backup; pair[1][class]=clean end
      end
    end
  end
  if old.buff or old.mass or next(old.classes) or next(old.targets) or next(old.groupOrders) or next(old.targetOrders) then
    self.db.salvationMigration=old
  end
  self.db.buffs.bos=false; self.db.buffs.gbos=false
  self.db.salvationVersion=1
end
-- Party choices keep the established keys. Raid defaults are a separate copy,
-- so configuring a raid can never rewrite the next five-player party setup.
local function copyBlessingTable(value)
  if type(value)~="table" then return value end
  local out={}; for k,v in pairs(value) do out[k]=copyBlessingTable(v) end; return out
end
function B:BlessingContext()
  return A.Call(IsInRaid)==true and "Raid" or "Party"
end
function B:InitBlessingPlans()
  -- Preserve the effective party exclusion when separating it from raid G1.
  if type(self.db.blessingPartyExcluded)~="boolean" then self.db.blessingPartyExcluded=self.db.raidGroups[1]==false end
  if type(self.db.blessingRaidDefaults)~="table" then
    self.db.blessingRaidDefaults={classes=copyBlessingTable(self.db.blessingClasses),priorities=copyBlessingTable(self.db.groupBlessingPriorities)}
    -- Before this version a party used G1. Carry that effective party plan over.
    local g1=self.db.blessingGroupOverrides[1]
    if type(g1)=="table" and type(g1.classes)=="table" then
      for class,key in pairs(g1.classes) do
        self.db.blessingClasses[class]=key
        if type(g1.priorities)=="table" and type(g1.priorities[class])=="table" then self.db.groupBlessingPriorities[class]=copyBlessingTable(g1.priorities[class]) end
      end
    end
  end
  local raid=self.db.blessingRaidDefaults
  if type(raid.classes)~="table" then raid.classes={} end
  if type(raid.priorities)~="table" then raid.priorities={} end
  local families={}; for _,key in ipairs(self.BlessingFamilies) do families[key]=true end
  if self.db.blessingPartyMode~="same" then self.db.blessingPartyMode="class" end
  if not families[self.db.blessingPartyUniform] and self.db.blessingPartyUniform~="skip" then self.db.blessingPartyUniform=(self.db.blessingPartyUniform=="bol" or self.db.blessingPartyUniform=="gbol" or self.db.blessingPartyUniform=="bos" or self.db.blessingPartyUniform=="gbos") and "skip" or "bok" end
  if raid.mode~="same" then raid.mode="class" end
  if not families[raid.blessing] and raid.blessing~="skip" then raid.blessing=(raid.blessing=="bol" or raid.blessing=="gbol" or raid.blessing=="bos" or raid.blessing=="gbos") and "skip" or "bok" end
  for _,map in pairs(self.db.blessingGroupOverrides) do
    if type(map)=="table" then
      if map.mode~="same" and map.mode~="class" then
        map.mode=type(map.classes)=="table" and next(map.classes)~=nil and "class" or nil
      end
      if not families[map.blessing] and map.blessing~="skip" then map.blessing=(map.blessing=="bol" or map.blessing=="gbol" or map.blessing=="bos" or map.blessing=="gbos") and "skip" or "bok" end
    end
  end
  self.blessingPlansDB=self.db; self.blessingPlansRaid=raid
end
function B:EnsureBlessingPlans()
  if self.blessingPlansDB~=self.db or self.blessingPlansRaid~=self.db.blessingRaidDefaults or type(self.db.blessingRaidDefaults)~="table" then self:InitBlessingPlans() end
end
function B:BlessingPlan(context,scope)
  self:EnsureBlessingPlans()
  if context=="Party" then
    self.partyBlessingPlan=self.partyBlessingPlan or {}
    local plan=self.partyBlessingPlan
    plan.mode=self.db.blessingPartyMode; plan.blessing=self.db.blessingPartyUniform
    plan.classes=self.db.blessingClasses; plan.priorities=self.db.groupBlessingPriorities
    return plan
  end
  local override=scope and self.db.blessingGroupOverrides[scope]
  return type(override)=="table" and override.mode and override or self.db.blessingRaidDefaults
end
function B:GroupBlessingSettings(class,scope,effective,context)
  self:EnsureBlessingPlans()
  if context=="Party" then return self.db.blessingClasses[class],self.db.groupBlessingPriorities[class] end
  local map=self.db.blessingGroupOverrides[scope]
  if scope and scope>0 and type(map)=="table" then
    local choice=map.classes[class]
    if choice~=nil or not effective then return choice,map.priorities[class] end
  elseif scope and scope>0 and not effective then return nil,nil end
  local defaults=self.db.blessingRaidDefaults
  return defaults.classes[class],defaults.priorities[class]
end
function B:SetGroupBlessingSettings(class,scope,choice,order,setOrder,context)
  if A.Combat() or not A.Text(class) then return end
  if scope~=nil and (not A.Number(scope) or scope%1~=0 or scope<0 or scope>8) then return end
  self:InitBlessingPlans()
  local map
  if context=="Party" then map={classes=self.db.blessingClasses,priorities=self.db.groupBlessingPriorities}
  elseif scope and scope>0 then
    map=self.db.blessingGroupOverrides[scope]
    if not map then map={classes={},priorities={}}; self.db.blessingGroupOverrides[scope]=map end
    -- An older per-class override has always meant class mode.
    if not map.mode and self.db.blessingRaidDefaults.mode=="same" then map.mode="class" end
  else map=self.db.blessingRaidDefaults end
  if setOrder then map.priorities[class]=copyBlessingTable(order) else map.classes[class]=choice end
  if type(self.db.smartPreset)=="table" and type(self.db.smartPreset.managed)=="table" then
    self.db.smartPreset.managed[(context=="Raid" and "Raid" or "Party")..":blessing:"..class]=nil
  end
end
function B:SetBlessingPlanMode(context,scope,mode,blessing)
  if A.Combat() or (context~="Party" and context~="Raid") or (mode~="class" and mode~="same") then return false end
  if not A.Number(scope) or scope%1~=0 or scope<0 or scope>8 then return false end
  if blessing then local valid=false; for _,key in ipairs(self.BlessingFamilies) do if blessing==key then valid=true end end; if not valid then return false end end
  self:InitBlessingPlans()
  if context=="Party" then self.db.blessingPartyMode=mode; if blessing then self.db.blessingPartyUniform=blessing end
  else
    local map=self.db.blessingRaidDefaults
    if scope>0 then
      map=self.db.blessingGroupOverrides[scope]
      if not map then map={classes={},priorities={}}; self.db.blessingGroupOverrides[scope]=map end
      if not map.mode then map.blessing=self.db.blessingRaidDefaults.blessing end
    end
    map.mode=mode; if blessing then map.blessing=blessing end
  end
  self:GroupSettings(context,true).blessingAssignments=true
  self:InvalidateAura(); self:RequestRefresh("blessing plan mode",0); return true
end
function B:ResetBlessingScope(scope)
  if A.Combat() or not A.Number(scope) or scope%1~=0 or scope<1 or scope>8 then return false end
  self.db.blessingGroupOverrides[scope]=nil; self:InvalidateAura(); self:RequestRefresh("inherit raid defaults",0); return true
end
function B:CopyPartyBlessingsToRaid()
  if A.Combat() then return false end
  self:InitBlessingPlans()
  self.db.blessingRaidDefaults={classes=copyBlessingTable(self.db.blessingClasses),priorities=copyBlessingTable(self.db.groupBlessingPriorities),mode=self.db.blessingPartyMode,blessing=self.db.blessingPartyUniform}
  self:GroupSettings("Raid",true).blessingAssignments=self:GroupPreference("blessingAssignments","Party")
  self:InvalidateAura(); self:RequestRefresh("copy party blessings",0); return true
end
-- Your own exception is saved (you are always in your group); other players' stay session-only.
local function isSelf(guid) return A.Text(guid) and guid==A.Call(UnitGUID,"player") end
function B:GetBlessingPlayer(guid,context)
  local value=self.blessingPlayers and self.blessingPlayers[guid]
  if isSelf(guid) and type(self.db.blessingSelf)=="table" then value=self.db.blessingSelf end
  local saved=type(self.db.blessingSaved)=="table" and A.Text(guid) and self.db.blessingSaved[guid]
  if not value and type(saved)=="table" then value=saved end
  if not value then return nil end
  context=context or self:BlessingContext()
  -- Only a choice for this context counts: a Raid-only exception must not hide Party role choices.
  local choice
  if context=="Raid" then choice=value.raidChoice elseif context=="Party" then choice=value.choice end
  if choice==nil then return nil end
  return {choice=choice}
end
local retiredBlessings={bos=true,gbos=true,bol=true,gbol=true}
function B:NormalizeBlessingAssignments()
  local valid={skip=true,priority=true}; for _,key in ipairs(self.BlessingFamilies) do valid[key]=true end
  if type(self.db.blessingSelf)=="table" then
    local clean={}
    for _,context in ipairs({"choice","raidChoice"}) do
      local key=self.db.blessingSelf[context]
      if A.Text(key) and valid[key] then clean[context]=key end
    end
    self.db.blessingSelf=next(clean) and clean or nil
  else self.db.blessingSelf=nil end
  local classes={WARRIOR=true,PALADIN=true,HUNTER=true,ROGUE=true,PRIEST=true,SHAMAN=true,MAGE=true,WARLOCK=true,DRUID=true}
  local families={}; for _,key in ipairs(self.BlessingFamilies) do families[key]=true end
  if A.Call(function() local _,c=UnitClass("player"); return c end)=="PALADIN" or type(self.db.blessingRaidDefaults)=="table" then self:InitBlessingPlans() end
  local orders={self.db.targetBlessingPriorities,self.db.groupBlessingPriorities}
  local choices={self.db.blessingClasses,self.db.targetBlessingClasses}
  if type(self.db.blessingRaidDefaults)=="table" then orders[#orders+1]=self.db.blessingRaidDefaults.priorities; choices[#choices+1]=self.db.blessingRaidDefaults.classes end
  for scope,map in pairs(self.db.blessingGroupOverrides) do
    if not A.Number(scope) or scope%1~=0 or scope<1 or scope>8 or type(map)~="table" then self.db.blessingGroupOverrides[scope]=nil
    else
      if type(map.classes)~="table" then map.classes={} end
      if type(map.priorities)~="table" then map.priorities={} end
      orders[#orders+1]=map.priorities; choices[#choices+1]=map.classes
    end
  end
  for _,map in ipairs(orders) do
    for class,order in pairs(map) do
      if not classes[class] or type(order)~="table" then map[class]=nil
      else
        local clean,seen={},{}
        for i=1,5 do
          local key=order[i]
          if type(key)=="string" and families[key] and not seen[key] then clean[#clean+1]=key; seen[key]=true end
        end
        map[class]=clean
      end
    end
  end
  for _,map in ipairs(choices) do
    for class,key in pairs(map) do
      if classes[class] and retiredBlessings[key] then map[class]="skip"
      elseif not classes[class] or type(key)~="string" or not valid[key] then map[class]=nil end
    end
  end
  -- Remembered exceptions may arrive from an imported string: keep valid ones, cap the count,
  -- and never let a malformed or markup-bearing name reach the Groups editor.
  local saved=self.db.blessingSaved
  if type(saved)=="table" then
    local allowed={skip=true}; for key in pairs(families) do allowed[key]=true end
    local guids={}; for guid in pairs(saved) do if type(guid)=="string" then guids[#guids+1]=guid end end
    table.sort(guids)
    local cleaned,n={},0
    for _,guid in ipairs(guids) do
      local row=saved[guid]
      if n<200 and #guid<=128 and guid:match("^Player%-") and not guid:find("[%c|]") and type(row)=="table" and classes[row.class] then
        local choice=type(row.choice)=="string" and allowed[row.choice] and row.choice or nil
        local raidChoice=type(row.raidChoice)=="string" and allowed[row.raidChoice] and row.raidChoice or nil
        if choice or raidChoice then
          local name=row.name
          if not A.Text(name) or #name>128 or name:find("[%c|]") then name="?" end
          cleaned[guid]={choice=choice,raidChoice=raidChoice,name=name,class=row.class}; n=n+1
        end
      end
    end
    self.db.blessingSaved=next(cleaned) and cleaned or nil
  elseif saved~=nil then self.db.blessingSaved=nil end
end
function B:BlessingGroupNeed(def)
  if def and def.kind=="blessing" and self:BlessingAssignmentsActive() then return self:GroupPreference("blessingNeed") end
  return self:GroupNeed(def)
end
function B:BlessingLearned(key)
  local def=self:FindBuff(key)
  if def then for _,id in ipairs(def.ranks or {}) do if A.Known(id) then return true end end end
  return false
end
function B:BlessingAssignmentsActive()
  if not (self.db and self:GroupPreference("blessingAssignments") and self:GroupPreference("group")) then return false end
  local class=A.Call(function() local _,token=UnitClass("player"); return token end)
  if class~="PALADIN" then return false end
  local count=A.Call(GetNumSubgroupMembers)
  return A.Call(IsInRaid)==true or (A.Number(count) and count>0) or false
end
function B:BlessingGroupAllowed(entry)
  local context=self:BlessingContext()
  return entry and A.Number(entry.group) and ((context=="Party" and not self.db.blessingPartyExcluded)
    or (context=="Raid" and self:GroupPreference("raidGroups")[entry.group]==true))
end
function B:BlessingChoice(entry)
  if not self:BlessingAssignmentsActive() then return nil end
  if not self:BlessingGroupAllowed(entry) then return "skip" end
  local guid=A.Call(UnitGUID,entry.unit)
  local context=self:BlessingContext()
  local plan=self:BlessingPlan(context,entry.group)
  -- Uniform really means everyone: saved class and player choices are inactive.
  if plan.mode=="same" then return plan.blessing end
  local override=A.Text(guid) and self:GetBlessingPlayer(guid,context)
  -- A role choice (tank or healer of this class) sits between player exceptions and class choices.
  -- Different choices within one class make Greater Blessings unsafe for that class, so singles are used.
  if not override then
    local roleKey=self:BlessingRoleChoice(entry,context)
    if roleKey=="priority" then
      local byContext=self.db.blessingRolePriorities and self.db.blessingRolePriorities[context]
      local byRole=byContext and byContext[self:UnitRole(entry.unit)]
      local roleOrder=byRole and byRole[entry.class]
      if type(roleOrder)=="table" then return self:OrderedBlessingChoice(entry,roleOrder,false) end
    elseif roleKey then return roleKey end
  end
  local inherited,order=self:GroupBlessingSettings(entry.class,entry.group,true,context)
  local key=override and override.choice or inherited
  if key=="priority" then
    return self:OrderedBlessingChoice(entry,order,false)
  end
  if not key then
    -- Legacy fallback is deterministic: first enabled, class-allowed family.
    for _,def in ipairs(self.blessingClassList or self:ClassList()) do
      if def.kind=="blessing" and not def.singleKey and self:Enabled(def) and self:Resolve(def,entry.unit) and
        (entry.unit=="player" or (self:GroupSelected(def,entry.group) and self:GroupClassAllowed(def,entry.class))) then
        key=def.key; break
      end
    end
    key=key or "skip"
  end
  return key
end
function B:SetBlessingPlayer(entry,key,context)
  if A.Combat() then return end
  local guid=entry and A.Call(UnitGUID,entry.unit)
  if not A.Text(guid) then return end
  if key=="priority" then return end
  self.blessingPlayers=self.blessingPlayers or {}
  local saved=type(self.db.blessingSaved)=="table" and self.db.blessingSaved[guid]
  local value=self.blessingPlayers[guid] or (isSelf(guid) and type(self.db.blessingSelf)=="table" and self.db.blessingSelf) or (type(saved)=="table" and {choice=saved.choice,raidChoice=saved.raidChoice}) or {}
  if (context or self:BlessingContext())=="Raid" then value.raidChoice=key else value.choice=key end
  if not value.choice and not value.raidChoice then self.blessingPlayers[guid]=nil else self.blessingPlayers[guid]=value end
  if isSelf(guid) then self.db.blessingSelf=(value.choice or value.raidChoice) and {choice=value.choice,raidChoice=value.raidChoice} or nil end
  if type(saved)=="table" then
    if value.choice or value.raidChoice then saved.choice=value.choice; saved.raidChoice=value.raidChoice else self.db.blessingSaved[guid]=nil end
  end
  self:InvalidateAura(); self:RequestRefresh("blessing player choice",0)
end
-- Remembered exceptions: opt-in, per character, keyed by the other player's GUID (stable in Classic).
-- Full name with surname (A.Call keeps only the first return value).
function B.FullUnitName(unit)
  local ok,name,realm=pcall(UnitName,unit)
  if not ok or not A.Text(name) then return nil end
  return A.Text(realm) and realm~="" and name.." "..realm or name
end
-- Class-coloured full name. On WoW Forever UnitName's second value is the surname: "Mizi Moonweaver".
function B.ClassColoredName(unit,class)
  local ok,name,realm=pcall(UnitName,unit)
  if not ok or not A.Text(name) then return nil end
  if not A.Text(class) then local ok2,_,token=pcall(UnitClass,unit); class=ok2 and A.Text(token) and token or nil end
  local c=RAID_CLASS_COLORS and class and RAID_CLASS_COLORS[class]
  if A.Text(realm) and realm~="" then name=name.." "..realm end
  return c and string.format("|cff%02x%02x%02x%s|r",math.floor(c.r*255+0.5),math.floor(c.g*255+0.5),math.floor(c.b*255+0.5),name) or name
end
function B:IsBlessingRemembered(guid)
  return A.Text(guid) and type(self.db.blessingSaved)=="table" and type(self.db.blessingSaved[guid])=="table" or false
end
function B:SetBlessingRemember(entry,on)
  if A.Combat() then return end
  local guid=entry and A.Call(UnitGUID,entry.unit)
  if not A.Text(guid) or isSelf(guid) then return end
  local saved=type(self.db.blessingSaved)=="table" and self.db.blessingSaved or {}
  if on then
    local value=self.blessingPlayers and self.blessingPlayers[guid]
    if not value or not (value.choice or value.raidChoice) then return end
    local ok,_,class=pcall(UnitClass,entry.unit)
    saved[guid]={choice=value.choice,raidChoice=value.raidChoice,name=B.FullUnitName(entry.unit),class=(ok and A.Text(class) and class) or entry.class}
  else
    local old=saved[guid]
    if type(old)=="table" and (old.choice or old.raidChoice) then
      self.blessingPlayers=self.blessingPlayers or {}
      self.blessingPlayers[guid]={choice=old.choice,raidChoice=old.raidChoice}
    end
    saved[guid]=nil
  end
  self.db.blessingSaved=next(saved) and saved or nil
  self:InvalidateAura(); self:RequestRefresh("blessing remember",0)
end
function B:ForgetBlessingPlayer(guid)
  if A.Combat() or type(self.db.blessingSaved)~="table" then return end
  self.db.blessingSaved[guid]=nil
  if not next(self.db.blessingSaved) then self.db.blessingSaved=nil end
  self:InvalidateAura(); self:RequestRefresh("blessing forget",0)
end
function B:BlessingGreaterSafe(key,class,roster)
  for _,entry in ipairs(roster) do
    if not entry.pet then
      -- Unknown class cannot establish the full affected set safely.
      if not entry.class then return false end
      if entry.class==class and self:BlessingChoice(entry)~=key then return false end
    end
  end
  return true
end
function B:BlessingActionAllowed(action)
  if action and action.bgSelf then
    local b=self:FindBuff(action.key)
    return action.target=="player" and self:BGSelfMode() and b and self:Enabled(b)
  end
  local def=action and self:FindBuff(action.key)
  if not def or def.kind~="blessing" then return true end
  if action.quickTarget and not action.blessingAssigned then
    if not (action.nearby and self:ModuleOn("nearby") and self.db.nearbyEnabled or (not action.nearby or action.nearbyTarget) and self.db.friendlyTarget) then return false end
    local entry=self:FriendlyTargetEntry(action.target,action.nearby and not action.nearbyTarget)
    if not entry then return false end
    local selected=self.db.targetClassBlessings and self.db.targetBlessingClasses[entry.class]
    local explicit=selected and selected~="skip"
    local offered
    if action.nearby and not action.nearbyTarget then offered=self:NearbyBuffOffered(def,explicit) else offered=explicit or self:TargetBuffEnabled(def) end
    if not offered then return false end
    -- If a group assignment became active after preparation, force a fresh scan.
    if self:BlessingAssignmentsActive() then
      for _,member in ipairs(self:Roster()) do
        local guid=A.Call(UnitGUID,entry.unit)
        if A.Call(UnitIsUnit,member.unit,entry.unit)==true or (A.Text(guid) and A.Call(UnitGUID,member.unit)==guid) then return false end
      end
    end
    local choice=self:TargetBlessingChoice(entry)
    return choice==nil or choice==(def.singleKey or def.key)
  end
  if not self:BlessingAssignmentsActive() then
    if action.target=="player" and not action.quickTarget then
      local retained=self:PersonalBlessingChoice(true)
      if retained and retained~=(def.singleKey or def.key) then return false end
    end
    -- An explicit personal solo choice is not a Party cast, so Party exclusion does not apply to it.
    if action.soloVersion then return self.IsPersonallySolo~=nil and self:IsPersonallySolo() and A.Call(UnitIsUnit,action.target,"player")==true and not action.blessingAssigned end
    if not action.quickTarget and self.db.blessingPartyExcluded and self:BlessingContext()=="Party"
      and (action.groupCast or A.Call(UnitIsUnit,action.target,"player")~=true) then return false end
    return not action.blessingAssigned
  end
  local roster=self:Roster(); local target
  for _,entry in ipairs(roster) do
    if A.Call(UnitIsUnit,entry.unit,action.target)==true or (A.Text(action.targetGUID) and A.Call(UnitGUID,entry.unit)==action.targetGUID) then target=entry; break end
  end
  if not target then return not action.blessingAssigned end
  local key=def.singleKey or def.key
  if self:BlessingChoice(target)~=key then return false end
  return not action.groupCast or self:BlessingGreaterSafe(key,target.class,roster)
end

B.RecipientClasses={"WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID"}
function B:GroupClassAllowed(b,class,context)
  local root=self:FindBuff(self:RootKey(b)) or b
  local map=self:GroupPreference("buffClasses",context)[self:RootKey(b)]
  if type(map)=="table" and type(map[class])=="boolean" then return map[class] end
  if not root.target then return true end
  for _,c in ipairs(root.target) do if c==class then return true end end
  return false
end

-- ---------- Roles (tank / healer) ----------
-- Order: a mark the player set in BuffTap, the group role (role check or the member's own setting),
-- the raid Main Tank assignment, then (optional, off by default) a visible tanking stance or form.
-- Talent specs are never inspected.
-- "class": the recipient-class filter decides. "tank" / "healer": every player with that role, whatever the class.
B.RoleModes={class=true,tank=true,healer=true}
local TANK_AURAS={[71]=true,[5487]=true,[9634]=true,[25780]=true} -- Defensive Stance, Bear Form, Dire Bear Form, Righteous Fury
function B:NormalizeRoles()
  local d=self.db
  for key,mode in pairs(d.buffRoles) do if type(key)~="string" or not self.RoleModes[mode] or mode=="class" then d.buffRoles[key]=nil end end
  local marks={}; local count=0
  for guid,role in pairs(d.roleMarks) do
    if count<80 and A.Text(guid) and guid:match("^Player%-") and (role=="TANK" or role=="HEALER") then marks[guid]=role; count=count+1 end
  end
  d.roleMarks=marks
  local classes={}; for _,c in ipairs(self.RecipientClasses or {}) do classes[c]=true end
  local families={}; for _,k in ipairs(self.BlessingFamilies or {}) do families[k]=true end
  local validChoices={skip=true,priority=true}; for k in pairs(families) do validChoices[k]=true end
  local choices={}
  for _,context in ipairs({"Party","Raid"}) do
    local source=type(d.blessingRoleChoices)=="table" and type(d.blessingRoleChoices[context])=="table" and d.blessingRoleChoices[context] or {}
    choices[context]={}
    for _,role in ipairs({"TANK","HEALER"}) do
      choices[context][role]={}
      local map=type(source[role])=="table" and source[role] or {}
      for class,key in pairs(map) do
        if classes[class] and A.Text(key) and validChoices[key] then choices[context][role][class]=key end
      end
    end
  end
  d.blessingRoleChoices=choices
  local priorities={}
  for _,context in ipairs({"Party","Raid"}) do
    priorities[context]={}
    local source=type(d.blessingRolePriorities)=="table" and type(d.blessingRolePriorities[context])=="table" and d.blessingRolePriorities[context] or {}
    for _,role in ipairs({"TANK","HEALER"}) do
      priorities[context][role]={}
      for class,order in pairs(type(source[role])=="table" and source[role] or {}) do
        if classes[class] and type(order)=="table" then
          local clean,seen={},{}
          for _,key in ipairs(order) do
            if A.Text(key) and families[key] and not seen[key] then seen[key]=true; clean[#clean+1]=key end
          end
          if #clean>0 then priorities[context][role][class]=clean end
        end
      end
    end
  end
  d.blessingRolePriorities=priorities
  if type(d.roleGuess)~="boolean" then d.roleGuess=false end
end
function B:UnitRole(unit)
  if not A.Text(unit) or A.Call(UnitExists,unit)~=true then return nil end
  local now=GetTime(); self.roleCache=self.roleCache or {}
  if self.roleCacheTime~=now then self.roleCache={}; self.roleCacheTime=now end
  local cached=self.roleCache[unit]
  if cached~=nil then return cached or nil end
  local role
  local guid=A.Call(UnitGUID,unit)
  local mark=A.Text(guid) and self.db.roleMarks[guid]
  if mark then role=mark end
  if not role and type(UnitGroupRolesAssigned)=="function" then
    local assigned=A.Call(UnitGroupRolesAssigned,unit)
    if assigned=="TANK" or assigned=="HEALER" then role=assigned end
  end
  if not role and type(GetPartyAssignment)=="function" and A.Call(IsInRaid)==true and A.Call(GetPartyAssignment,"MAINTANK",unit) then role="TANK" end
  if not role and self.db.roleGuess and not A.Combat() then
    local auras=self:GetAuras(unit,false,true)
    if auras then
      for _,aura in ipairs(auras) do
        if A.Number(aura.spellId) and TANK_AURAS[aura.spellId] then role="TANK"; break end
      end
    end
  end
  self.roleCache[unit]=role or false
  return role
end
-- Cycles the current target's mark: Tank, Healer, none.
function B:CycleTargetRoleMark()
  if A.Combat() then return nil end
  local guid=A.Call(UnitGUID,"target")
  if not A.Text(guid) or not guid:match("^Player%-") or A.Call(UnitCanAssist,"player","target")~=true then return false end
  local current=self.db.roleMarks[guid]
  local nextRole=current==nil and "TANK" or current=="TANK" and "HEALER" or nil
  self.db.roleMarks[guid]=nextRole; self.roleCache=nil
  self:InvalidateAura(); self:RequestRefresh("role mark",0)
  return nextRole or "none",A.Call(UnitName,"target")
end
function B:BuffRoleMode(b,context)
  local map=self:GroupPreference("buffRoles",context)
  local mode=type(map)=="table" and map[self:RootKey(b)]
  return self.RoleModes[mode] and self:BuffSupportsRole(b,mode) and mode or "class"
end
-- Party/raid recipient check for one buff: by class (default), or by role regardless of class.
function B:GroupRecipientAllowed(b,entry,context)
  if not entry or entry.pet or not self:BuffGroupCapabilities(b).assignable then return false end
  local mode=self:BuffRoleMode(b,context)
  if mode=="class" then return self:GroupClassAllowed(b,entry.class,context) end
  local role=self:UnitRole(entry.unit)
  return (mode=="tank" and role=="TANK") or (mode=="healer" and role=="HEALER")
end
function B:BlessingRoleChoice(entry,context)
  if not entry or not entry.class then return nil end
  local role=self:UnitRole(entry.unit); if not role then return nil end
  local map=self.db.blessingRoleChoices[context or "Party"]; map=map and map[role]
  return map and map[entry.class] or nil
end
function B:SetBlessingRoleChoice(role,class,key,context)
  if A.Combat() or (role~="TANK" and role~="HEALER") or not A.Text(class) then return end
  context=context=="Raid" and "Raid" or "Party"
  local d=self.db; d.blessingRoleChoices[context]=d.blessingRoleChoices[context] or {}
  d.blessingRoleChoices[context][role]=d.blessingRoleChoices[context][role] or {}
  d.blessingRoleChoices[context][role][class]=(A.Text(key) and key~="none") and key or nil
  self:InvalidateAura(); self:RequestRefresh("role blessing",0)
end
function B:SetBlessingRolePriority(role,class,order,context)
  if A.Combat() or (role~="TANK" and role~="HEALER") or not A.Text(class) or type(order)~="table" then return end
  context=context=="Raid" and "Raid" or "Party"
  self.db.blessingRolePriorities[context]=self.db.blessingRolePriorities[context] or {}
  self.db.blessingRolePriorities[context][role]=self.db.blessingRolePriorities[context][role] or {}
  self.db.blessingRolePriorities[context][role][class]=copyBlessingTable(order)
  self:SetBlessingRoleChoice(role,class,"priority",context)
end

-- Personal maintenance only. Never override group plans, and never turn another
-- Paladin's blessing (or unknown ownership) into satisfaction of our own choice.
function B:PersonalBlessingChoice(force)
  if A.Class("player")~="PALADIN" or self:BlessingAssignmentsActive() then return nil end
  -- Legacy group casting also keeps its existing assignment/coverage behavior.
  if self:GroupPreference("group") and (A.Call(IsInGroup)~=false or A.Call(IsInRaid)~=false) then return nil end
  local auras=self:GetAuras("player",force,true)
  if not auras or auras.incomplete then return nil end
  local player=A.Call(UnitGUID,"player")
  local retained
  for _,aura in ipairs(auras) do
    local key=self:BlessingAuraFamily(aura)
    local def=key and self:FindBuff(key)
    if def and def.kind=="blessing" and not def.singleKey and self:Enabled(def)
      and A.Number(aura.expirationTime) and (aura.expirationTime==0 or aura.expirationTime>GetTime()) then
      local own=A.Text(aura.sourceUnit) and (aura.sourceUnit=="player" or A.Call(UnitIsUnit,aura.sourceUnit,"player")==true)
      if not own and A.Text(player) then
        local caster=self:AuraCasterGUID("player",aura)
        own=A.Text(caster) and caster==player
      end
      if not own and A.Number(aura.auraInstanceID) and C_UnitAuras and type(C_UnitAuras.IsAuraFilteredOutByInstanceID)=="function" then
        own=A.Call(C_UnitAuras.IsAuraFilteredOutByInstanceID,"player",aura.auraInstanceID,"HELPFUL|PLAYER")==false
      end
      if own and self:Supported(def) and self:Resolve(def,"player") then
        if retained and retained~=key then return nil end
        retained=key
      end
    end
  end
  return retained
end

function B:RecipientAllowed(b,entry)
  if self:IsBroadcastBuff(b) then return entry.unit=="player" and not entry.pet end
  if entry.pet then
    local cap=self:BuffGroupCapabilities(b)
    if b.kind~="single" or self.db.buffPets~=true or not cap.pet then return false end
    return cap.pet~="mana" or A.Call(UnitPowerType,entry.unit)==0
  end
  -- Explicit targets and personal maintenance are independent of group assignments.
  if b.kind=="blessing" and self:BlessingAssignmentsActive() and (not entry.quickTarget or entry.blessingAssigned) then
    return self:BlessingChoice(entry)==(b.singleKey or b.key)
  end
  if entry.quickTarget and b.kind=="blessing" then
    local choice=entry.targetBlessingChoice
    if choice==nil then choice=self:TargetBlessingChoice(entry) end
    return choice==nil or choice==(b.singleKey or b.key)
  end
  if entry.quickTarget then return self:TargetClassAllowed(b,entry.class,entry.nearby) end
  -- The passes for the next buffs ask the same about the same players several times in one go.
  local known=b.kind=="single" and self.queueRecipients
  if known then
    local byBuff=known[b]; if not byBuff then byBuff={}; known[b]=byBuff end
    local answer=byBuff[entry.unit]
    if answer==nil then
      if entry.unit=="player" then answer=self:SelfRecipientAllowed(b) else answer=self:GroupRecipientAllowed(b,entry) end
      answer=answer and true or false; byBuff[entry.unit]=answer
    end
    return answer
  end
  if entry.unit=="player" then
    if b.kind=="blessing" then
      local retained=self:PersonalBlessingChoice()
      if retained and retained~=(b.singleKey or b.key) then return false end
    end
    return self:SelfRecipientAllowed(b)
  end
  return self:GroupRecipientAllowed(b,entry)
end
function B:GroupRoleSelfChoice(b,context)
  local map=self:GroupPreference("buffRoleSelf",context)
  local choice=type(map)=="table" and map[self:RootKey(b)]
  if choice=="include" or choice=="skip" then return choice end
  return "role"
end

-- Personal reminders use "Also on me" unless an active group plan assigns this buff by role.
function B:SelfRecipientAllowed(b,context)
  if self:IsBroadcastBuff(b) then return true end
  if not context and A.Call(IsInGroup)~=true then return true end
  local mode=self:BuffRoleMode(b,context)
  if mode~="class" and self:GroupPreference("group",context) and (not context or A.Call(IsInGroup)==true) then
    local choice=self:GroupRoleSelfChoice(b,context)
    if choice~="role" then return choice=="include" end
    local role=self:UnitRole("player")
    return (mode=="tank" and role=="TANK") or (mode=="healer" and role=="HEALER")
  end
  local map=self:GroupPreference("buffSelf",context)
  return not (type(map)=="table" and map[self:RootKey(b)]==false)
end

-- Both reminder click paths must recheck role assignments without changing explicit targets.
function B:ClickRoleAllowed(action,def)
  if not def or action.quickTarget or action.nearby or self:BuffRoleMode(def)=="class" then return true end
  if self.roleCache then self.roleCache[action.target]=nil end
  if action.target=="player" then return self:SelfRecipientAllowed(def) end
  return self:GroupRecipientAllowed(def,{unit=action.target,class=A.Class(action.target)})
end

local function needSort(a,b)
  local am=a.reason=="missing" and 0 or 1
  local bm=b.reason=="missing" and 0 or 1
  if am~=bm then return am<bm end
  if am==1 then
    local ar=a.remaining or math.huge
    local br=b.remaining or math.huge
    if ar~=br then return ar<br end
  end
  return (a.entry.rosterOrder or 999)<(b.entry.rosterOrder or 999)
end

-- Queue passes (BuffQueue.lua) skip recipients already shown on the main button or an earlier queue icon.
function B:QueueExcluded(b,unit)
  if not self.queuePass then return false end
  local root=self:RootKey(b)
  if self.queueExcludeFamily and self.queueExcludeFamily[root] then return true end
  if b.kind=="blessing" and self.queueNoBlessings then return true end
  local guid=A.Call(UnitGUID,unit)
  -- An unreadable recipient can never be shown as a separate queued need.
  if not A.Text(guid) then return true end
  return self.queueExclude~=nil and self.queueExclude[root..":"..guid]==true
end
function B:ScanMissing(b,entries,scans,scanErrors,rebuffSeconds,includeGroupRefresh)
  local missing={}
  -- Passes for the next buffs start over each time. Who needed nothing before cannot need it now, because nothing
  -- happens in between and later passes only leave out more. Blessings depend on each other, so they are asked again.
  local settled=self.queueSettled and b.kind=="single" and rebuffSeconds==nil and not includeGroupRefresh and self.queueSettled
  if settled then settled[b]=settled[b] or {}; settled=settled[b] end
  for _,entry in ipairs(entries) do
    local before,unread=#missing,false
    if (not settled or entry.quickTarget or not settled[entry.unit]) and self:RecipientAllowed(b,entry) and not self:QueueExcluded(b,entry.unit) then
      local action,reason=self:Resolve(b,entry.unit)
      if action then
        -- Do cheap/static eligibility first. Exact spell range is checked only for
        -- actions that are actually missing/expiring, avoiding N-buffs x N-units range calls.
        local eligible,eligibleWhy=self:TargetEligible(action,false)
        if eligible then
          if not scans[entry.unit] and not scanErrors[entry.unit] then
            -- A queue runs several selections synchronously in one frame. Reuse only
            -- complete, still-current scans, never a forced post-cast or target read.
            local unit=entry.unit
            local reads=self.queueReads and not entry.quickTarget and unit~="target"
              and not (self.buffAuraFresh and self.buffAuraFresh.unit==unit) and self.queueReads
            local prior=reads and reads[unit]
            if prior and prior.at==GetTime() and prior.cache==self.auraCache[unit] and prior.cache.guid==action.targetGUID then
              scans[unit]=prior.cache.auras
            else
              scans[unit],scanErrors[unit]=self:GetAuras(unit,false,true)
              if reads then
                local cached=self.auraCache and self.auraCache[unit]
                reads[unit]=cached and cached.auras==scans[unit] and {at=GetTime(),cache=cached} or nil
              end
            end
          end
          if scans[entry.unit] then
            local isMissing,source,threshold,remaining,wake,groupOnly=self:Missing(b,action,scans[entry.unit],rebuffSeconds)
            self:ConsiderWake(wake)
            if (isMissing or (includeGroupRefresh and groupOnly)) and not (self.HelperSuppressed and self:HelperSuppressed(action)) then
              local reason=groupOnly and "expiring" or source
              action.needState=reason; action.remaining=remaining; action.threshold=threshold
              missing[#missing+1]={entry=entry,action=action,reason=reason,threshold=threshold,remaining=remaining,groupOnly=groupOnly}
            elseif not isMissing and self.captureDiagnostics and entry.unit~="player" and not entry.quickTarget then
              local detail=source=="present" and "matching buff already active" or source=="aura scan incomplete" and "buff information incomplete" or source
              self:AddDiag(b.key.." skipped "..entry.unit..": "..tostring(detail))
            elseif isMissing then
              self:AddDiag(b.key.." -> "..entry.unit..": "..self:HelperSuppressionReason(action).."; use Restore reminders in Conveniences")
            end
          else
            unread=true
            if entry.quickTarget then self.targetDataPending=true end
            if self.captureDiagnostics then self:AddDiag(b.key .. " -> " .. entry.unit .. ": " .. tostring(scanErrors[entry.unit])) end
          end
        else
          if self.captureDiagnostics then self:AddDiag(b.key .. " -> " .. entry.unit .. ": " .. (eligibleWhy or "ineligible")) end
        end
      else
        if self.captureDiagnostics then self:AddDiag(b.key .. " -> " .. entry.unit .. ": " .. (reason or "unresolved")) end
      end
    end
    if settled and not unread and not entry.quickTarget and #missing==before then settled[entry.unit]=true end
  end
  table.sort(missing,needSort)
  return missing
end

-- Broadcasts also reach covered recipients outside the missing bucket. Keep
-- explicit recipient policy and unknown effect state equivalent to singles.
local function groupRecipientSafe(self,b,entry,scans,scanErrors)
  if entry.pet then return true end
  local map=self:GroupPreference("buffClasses")[self:RootKey(b)]
  if type(map)=="table" and map[entry.class]==false then return false,"explicit class exclusion" end
  if entry.unit=="player" and not self:SelfRecipientAllowed(b) then return false,"self explicitly excluded" end
  if not self:GroupSelected(b,entry.group or 1) then return false,"subgroup explicitly excluded" end
  -- Automatic benefit defaults only decide who needs/counts. An incidental
  -- recipient does not veto a useful broad stat buff or require an aura scan.
  if not self:RecipientAllowed(b,entry) then return true end
  -- A known corpse cannot receive this buff; do not require a corpse aura scan.
  if A.Call(UnitIsDeadOrGhost,entry.unit)==true then return true end
  if not scans[entry.unit] and not scanErrors[entry.unit] then
    scans[entry.unit],scanErrors[entry.unit]=self:GetAuras(entry.unit,false,true)
  end
  local auras=scans[entry.unit]
  if not auras then return false,"buff information unavailable" end
  if auras.incomplete then
    local action=self:Resolve(b,entry.unit)
    local _,why
    if action then _,why=self:Missing(b,action,auras) end
    -- Preserve verified positive coverage even when an unrelated aura cannot
    -- be read. An incomplete scan cannot establish an absent/expiring effect.
    if not why or not why:find("^present") then return false,"buff information incomplete" end
  end
  return true
end

function B:SelectFriendlyTarget(quick,list,roster,blessingPlan,scans,scanErrors,rows)
  if quick and blessingPlan then
    local guid=A.Call(UnitGUID,quick.unit)
    for _,entry in ipairs(roster) do
      if A.Text(guid) and A.Call(UnitGUID,entry.unit)==guid then
        quick.group=entry.group; quick.blessingAssigned=true; break
      end
    end
  end
  if quick then
    if not quick.blessingAssigned then
      quick.targetBlessingChoice=self:TargetBlessingChoice(quick)
      self:AddDiag("friendly target blessing choice: "..tostring(quick.targetBlessingChoice or "follow buff settings"))
    else self:AddDiag("friendly target: group assignment overrides target priorities") end
    local quickLevel=A.Call(UnitLevel,quick.unit)
    if not A.Number(quickLevel) or quickLevel<1 then self.targetDataPending=true; self:AddDiag("friendly target: target level unavailable") end
    local quickGUID=self.queuePass and A.Call(UnitGUID,quick.unit)
    local blessingOwned=self.queuePass and A.Text(quickGUID) and self.queueBlessingGUIDs and self.queueBlessingGUIDs[quickGUID]==true or false
    for _,b in ipairs(self:TargetOrder(list)) do
      local supported,why=self:Supported(b)
      if (self:TargetBuffEnabled(b) or (blessingPlan and quick.blessingAssigned and b.kind=="blessing")) and supported and not b.singleKey and (b.kind=="single" or b.kind=="blessing")
        and not (b.kind=="blessing" and blessingOwned) and self:RecipientAllowed(b,quick) then
        local targetThreshold=self:TargetRebuffSeconds(b)
        local missing=self:ScanMissing(b,{quick},scans,scanErrors,targetThreshold)
        if #missing>0 then
          if b.kind=="blessing" then blessingOwned=true end
          local need=missing[1]
          local action=need.action
          action.blessingAssigned=quick.blessingAssigned and b.kind=="blessing" or nil
          action.reason="friendly target: "..tostring(need.reason)
          action.threshold=need.threshold; action.needState=need.reason; action.remaining=need.remaining
          action.quickTarget=true
          -- A selected player keeps Target rules but uses Nearby presentation and input.
          if rows then action.nearbyTarget=true; action.nearby=true end
          local valid,fail,blocked=self:Validate(action)
          if rows then
            local range=self:SpellRange(action)
            self.nearbyProbes["target:"..action.id]={action=action,range=range==nil and "unknown" or range}
            if fail=="not enough mana" then self.nearbyManaBlocked=true end
            action.ready=valid==true
            action.waiting=not valid and fail=="cooldown / global cooldown"
            action.rangeNotice=self.db.showOutOfRange and fail=="target out of range" or nil
            if (valid or action.waiting or action.rangeNotice) and not self:HelperSuppressed(action) then
              action.selectedAt=GetTime(); rows[#rows+1]=action
              if #rows>=4 then return end
            end
          else
            if blocked and self.cardScan and not self.queuePass then self:NoteWaitingCard(action,blocked,b) end
            if valid then action.selectedAt=GetTime(); return action,"ready" end
            self:AddDiag(b.key .. " -> target: " .. (fail or "not valid"))
          end
        elseif b.kind=="blessing" then
          -- Match the normal blessing pass: only a VERIFIED present higher-priority
          -- blessing owns this caster's blessing slot. An unreadable aura/resolve
          -- state must not silently suppress lower-priority choices.
          local current=self:Resolve(b,quick.unit)
          if current and scans[quick.unit] then
            local isMissing=self:Missing(b,current,scans[quick.unit],self:TargetRebuffSeconds(b))
            if not isMissing then blessingOwned=true end
          end
        end
      elseif self:Enabled(b) and not supported and b.kind~="weapon" then
        self:AddDiag(b.key .. ": " .. why)
      end
    end
  end
end

function B:Select()
  if self.stats then self.stats.selects=(self.stats.selects or 0)+1 end
  self.nextWakeDelay=nil
  self.rangeBlocked=false
  self.rangeBlockedActions={}
  self.rangeBlockedKeys={}
  self.powerBlocked=false; self.manaFloorBlocked=nil
  self.manaBlocked=false; self.mainManaBlocked=nil
  self.manaWaitIcon=nil
  self.cooldownBlocked=false
  self.dataPending=false
  self.targetDataPending=false
  self.buffDataUnavailable=false; self.ownershipUnavailable=false; self.pvpBlocked=false; self.deferredBlocked=false
  if self.captureDiagnostics then self.diagnostics={} end
  if not self.db.enabled then return nil,"disabled" end
  if A.Call(UnitIsDeadOrGhost,"player") ~= false then return nil,"dead / ghost / player unavailable" end
  local paused=self:ReminderPauseReason()
  local allowRestingExtras=paused=="resting" and (
    self.db.nearbyWhileResting==true
    or (self:Preference("consumablesEnabled") and not self:Preference("consumablesPauseResting"))
    or (self:Preference("weaponReminder") and not self:Preference("weaponsPauseResting"))
  )
  local stealthPoison=paused=="stealthed" and self:Preference("weaponReminder") and self:WeaponReminderClass()=="ROGUE"
    and type(self.SelectWeaponReminder)=="function"
  if paused and not allowRestingExtras and not stealthPoison then return nil,paused end
  local casting,castError=A.Call(UnitCastingInfo,"player")
  local channeling,channelError=A.Call(UnitChannelInfo,"player")
  if castError or channelError then return nil,"cast/channel state unreadable" end
  if casting ~= nil or channeling ~= nil then return nil,"casting / channeling" end
  if stealthPoison then
    -- Stealthed: only a missing Rogue poison is offered; everything else keeps the pause.
    if self:Preference("weaponsPauseResting") and A.Call(IsResting)==true then return nil,"resting" end
    local ok,action=pcall(self.SelectWeaponReminder,self)
    if ok and self:StealthSafeAction(action) and not (self.HelperSuppressed and self:HelperSuppressed(action)) then
      action.selectedAt=GetTime()
      return action,action.manual and "manual application required" or "weapon application ready"
    end
    return nil,paused
  end
  if not self:BGSelfMode() and self:Preference("consumablesEnabled") and self:Preference("consumableFamilies").food and self:ConsumableMode(self:ConsumableFamily("food"))=="auto" then
    local eatingAuras=self:GetAuras("player",false)
    for _,aura in ipairs(eatingAuras or {}) do
      if self.EatingSpellIDs and self.EatingSpellIDs[aura.spellId] then
        if A.Number(aura.expirationTime) and aura.expirationTime>GetTime() then self:ConsiderWake(aura.expirationTime-GetTime()+0.1) end
        return nil,"eating"
      end
    end
  end
  if paused=="resting" then
    -- Ordinary class buffs pause while resting; Consumables, Weapons and Nearby honor their own resting switches.
    if self:Preference("consumablesEnabled") and not self:Preference("consumablesPauseResting") and type(self.SelectConsumable)=="function" then
      local ok,action=pcall(self.SelectConsumable,self)
      if ok and action and not (self.HelperSuppressed and self:HelperSuppressed(action)) then return action,"consumable ready" end
    end
    local deferredWeapon
    if self:Preference("weaponReminder") and not self:Preference("weaponsPauseResting") and type(self.SelectWeaponReminder)=="function" then
      local ok,action=pcall(self.SelectWeaponReminder,self)
      if ok and action and not (self.HelperSuppressed and self:HelperSuppressed(action)) then
        action.selectedAt=GetTime()
        if not action.manual then return action,"weapon application ready" end
        deferredWeapon=action
      end
    end
    if self.db.nearbyWhileResting==true and self.SelectNearby and self:NearbyOnMainKey() then
      local nearby=self:SelectNearby()
      if nearby then return nearby,"nearby player" end
    end
    if deferredWeapon then return deferredWeapon,"manual application required" end
    return nil,paused
  end

  if self:BGSelfMode() then
    local bgAction,bgReason=self:SelectBGSelf()
    if bgAction then return bgAction,bgReason end
    -- Tracking reads the minimap list, not hidden auras, so it stays safe here.
    if self.TrackingAction and not A.Combat() then
      local tracking=self:TrackingAction()
      if tracking then tracking.selectedAt=GetTime(); return tracking,"tracking reminder" end
    end
    -- Keep aura-dependent readiness helpers out of the restricted path.
    if self.SelectReadiness then
      local stone=self:SelectReadiness("weaponstone")
      if stone then return stone,"class readiness" end
    end
    -- Weapon maintenance reads equipped weapons and their enchant data, not the aura list.
    if self:Preference("weaponReminder") and type(self.SelectWeaponReminder)=="function" then
      local ok,action,why=pcall(self.SelectWeaponReminder,self)
      if not ok then
        self.lastError="weapon reminder provider failed"
        return nil,"weapon reminder unavailable"
      end
      if action and not (self.HelperSuppressed and self:HelperSuppressed(action)) then
        action.selectedAt=GetTime()
        return action,action.manual and "manual application required" or "weapon application ready"
      end
      if why then self:AddDiag("weapon reminder: "..tostring(why)) end
    end
    return nil,bgReason
  end
  local list,err=self:ClassList()
  if err then return nil,err end
  self.blessingClassList=list
  local roster=self:Roster()
  local blessingPlan=self:BlessingAssignmentsActive()
  local groupCount=A.Call(GetNumSubgroupMembers)
  if A.Call(IsInRaid)==false and A.Number(groupCount) and groupCount==0 and self.blessingPlayers then
    -- Keep a solo player's planned group exception; other players remain session-only.
    local guid=A.Call(UnitGUID,"player")
    local own=A.Text(guid) and self.blessingPlayers[guid]
    self.blessingPlayers=own and {[guid]=own} or nil
  end
  local scans,scanErrors={},{}

  -- Optional quick-target pass. This intentionally uses only single-target buff
  -- families: clicking a friendly passerby should never fire a party/raid-wide
  -- spell or alter raid assignment behavior. With Nearby active a passerby
  -- leads that list instead of occupying the main reminder.
  local quick,quickWhy=self:FriendlyTargetEntry()
  if not quick and self.db.friendlyTarget then
    self:AddDiag("friendly target: "..tostring(quickWhy))
    if quickWhy=="target class unavailable" or quickWhy=="target dead or unreadable" then self.targetDataPending=true end
  end
  if quick and not (self.RouteTargetToNearby and self:RouteTargetToNearby()) then
    local chosen,reason=self:SelectFriendlyTarget(quick,list,roster,blessingPlan,scans,scanErrors)
    if chosen then return chosen,reason end
  end

  -- Single-target/self pass. Buff priority remains primary; within a buff a
  -- truly missing target outranks one that is only inside its rebuff window.
  local exclusive={}
  -- A queued blessing already owns that player's blessing slot for later queue passes.
  if self.queuePass and self.queueBlessingGUIDs then
    for _,entry in ipairs(roster) do
      local guid=A.Call(UnitGUID,entry.unit)
      if A.Text(guid) and self.queueBlessingGUIDs[guid] then exclusive["blessing:"..entry.unit]=true end
    end
  end
  for _,b in ipairs(list) do
    local supported,why=self:Supported(b)
    if (self:Enabled(b) or (blessingPlan and b.kind=="blessing")) and supported and not b.singleKey then
      local entries
      if b.kind=="single" or b.kind=="blessing" then entries=roster else entries={roster[1]} end

      local candidates={}
      for _,entry in ipairs(entries) do
        local assigned = (blessingPlan and b.kind=="blessing" and self:BlessingGroupAllowed(entry)) or entry.unit=="player" or self:GroupSelected(b,entry.group or 1)
        if b.kind=="blessing" and self.db.blessingPartyExcluded and self:BlessingContext()=="Party" and entry.unit~="player" then assigned=false end
        local group=b.kind=="blessing" and ("blessing:" .. entry.unit) or nil
        if assigned and self:RecipientAllowed(b,entry) and (not group or not exclusive[group]) then
          candidates[#candidates+1]=entry
        end
      end
      -- Count only verified, in-range group-rank recipients. Restrict Greater
      -- Blessings to a class whose assigned members all belong to this family.
      local groupDef=b.groupKey and self:FindBuff(b.groupKey)
      -- Personal solo policy (SoloPolicy.lua): only while genuinely ungrouped and only for this player.
      -- When it applies, Party enable/coverage/threshold are not consulted; otherwise nothing changes.
      local soloMode=groupDef and self.SoloVersionFor and self:SoloVersionFor(b) or nil
      local smartGroup=not soloMode and not self.queuePass and self:GroupPreference("group")
        and self:GroupPreference("smartGroup") and groupDef and (self:Enabled(groupDef) or (blessingPlan and b.kind=="blessing"))
      local missing=self:ScanMissing(b,candidates,scans,scanErrors,nil,smartGroup)
      if soloMode then
        self:AddDiag("solo version: policy="..soloMode.." buff="..b.key)
        if soloMode=="group" and not self.queuePass and self:Enabled(groupDef) then
          local ga,soloWhy=self:SoloGroupAction(b,groupDef,missing,scans)
          if ga then return ga,"ready" end
          self:NoteSoloVersion("single "..b.key..": "..tostring(soloWhy))
          self:AddDiag("solo version: "..groupDef.key.." not used -> "..tostring(soloWhy))
        end
      end
      local groupWhy,groupWhyByKey=nil,{}
      if smartGroup then
        self:AddDiag(groupDef.key.." candidates="..#missing.." threshold="..self:BlessingGroupNeed(groupDef).." scope="..tostring(self:GroupCastScope(groupDef)))
        local buckets={}
        for _,need in ipairs(missing) do
          local entry=need.entry
          local assigned=(blessingPlan and b.kind=="blessing" and self:BlessingChoice(entry)==b.key)
            or (not (blessingPlan and b.kind=="blessing") and self:GroupSelected(b,entry.group) and self:GroupRecipientAllowed(b,entry))
          -- Rank upgrades should not help trigger an automatic reagent cast.
          if assigned and need.reason~="rank upgrade" then
            local ga,rankWhy=self:Resolve(groupDef,entry.unit)
            local groupNeedsRefresh=ga and self:Missing(groupDef,ga,scans[entry.unit])
            if ga and groupNeedsRefresh then
              local reach=true
              if self:GroupCastScope(groupDef)=="raid" then
                reach,ga.areaRangeSource=self:GroupCastRecipientReach(entry.unit)
                self:AddDiag(groupDef.key.." coverage -> "..entry.unit..": "..ga.areaRangeSource)
                ga.target="player"; ga.targetGUID=A.Call(UnitGUID,"player"); ga.targetName=A.Call(UnitName,"player") or "player"
              end
              local eligible,why=true,nil
              -- Caster-centered casts validate once after counting; do not
              -- enumerate the entire outdoor PvP roster once per recipient.
              if self:GroupCastScope(groupDef)~="raid" then eligible,why=self:TargetEligible(ga,true) end
              if eligible and reach then
                local key=self:GroupCastScope(groupDef)=="raid" and "raid" or entry.class
                if key then
                  buckets[key]=buckets[key] or {}; buckets[key][#buckets[key]+1]={need=need,action=ga}
                end
              elseif why=="target out of range" or why=="target range unknown" then self:AddRangeBlocked(ga)
              elseif not reach then self:AddDiag(groupDef.key.." -> "..entry.unit..": outside area radius") end
            elseif not ga then self:AddDiag(groupDef.key.." -> "..entry.unit..": "..tostring(rankWhy)) end
          end
        end
        if next(buckets)==nil then groupWhy="no eligible recipients for the group spell" end
        local keys={}; for key in pairs(buckets) do keys[#keys+1]=key end; table.sort(keys)
        for _,key in ipairs(keys) do
          local bucket=buckets[key]; local required=self:BlessingGroupNeed(groupDef)
          local safe=#bucket>=required
          local blocked=not safe and (#bucket.." eligible, needs "..required) or nil
          self:AddDiag(groupDef.key.." scope="..tostring(key).." counted="..#bucket.." threshold="..self:BlessingGroupNeed(groupDef))
          -- A group cast would also hit recipients whose reminder was dismissed.
          for _,entry in ipairs(roster) do
            local affected=not entry.pet and (self:GroupCastScope(groupDef)=="raid" or entry.class==key)
            if affected and self.HelperSuppressed and self:HelperSuppressed({key=b.key,target=entry.unit,targetGUID=A.Call(UnitGUID,entry.unit)}) then safe=false end
            if affected and safe then
              local allowed,why=groupRecipientSafe(self,b,entry,scans,scanErrors)
              if not allowed then safe=false; blocked=entry.unit..": "..why; self:AddDiag(groupDef.key.." group blocked -> "..blocked) end
            end
          end
          if blessingPlan and b.kind=="blessing" and not self:BlessingGreaterSafe(b.key,key,roster) then safe=false end
          if b.kind=="blessing" then
            for _,entry in ipairs(roster) do
              if not entry.pet and not entry.class then safe=false
              elseif entry.class==key and (exclusive["blessing:"..entry.unit] or (not blessingPlan and (not self:GroupSelected(b,entry.group) or not self:GroupRecipientAllowed(b,entry)))) then safe=false end
            end
          end
          if b.kind~="blessing" and not b.classWide then
            for _,entry in ipairs(roster) do
              if not entry.pet and not self:GroupSelected(b,entry.group or 1) then safe=false end
            end
          end
          if not safe then local msg=blocked or "recipient assignment or reminder protection blocks the group spell"; groupWhyByKey[key]=msg; groupWhy=msg end
          if safe then
            local rankCounts,failedValidations={},{}
            for _,candidate in ipairs(bucket) do rankCounts[candidate.action.id]=(rankCounts[candidate.action.id] or 0)+1 end
            for _,candidate in ipairs(bucket) do
              local ga,need=candidate.action,candidate.need
              ga.groupFallbackScope=groupDef.key..":"..tostring(key)
              -- Different target levels can resolve different group ranks. Only
              -- recipients verified for this exact rank justify its reagent cost.
              local verified=rankCounts[ga.id] or 0
              local valid,fail
              if verified<required then
                local msg=verified.." eligible for this rank, needs "..required
                groupWhyByKey[key]=msg; groupWhy=msg
              elseif self.GroupFallbackBlocked and self:GroupFallbackBlocked(ga) then
                local msg="a recent group cast failed for this scope"
                groupWhyByKey[key]=msg; groupWhy=msg
              else
                local vkey=tostring(ga.id)..":"..tostring(ga.target)
                if failedValidations[vkey]~=nil and not self.captureDiagnostics then
                  valid,fail=false,failedValidations[vkey] or nil
                else
                  valid,fail=self:Validate(ga)
                  if not valid then failedValidations[vkey]=fail or false end
                end
                if fail then groupWhyByKey[key]=fail; groupWhy=fail end
              end
              if fail and self.captureDiagnostics then
                local usable,noPower=A.SpellUsable(ga.id)
                local stock={}
                for _,reagent in ipairs(self.GroupReagents[ga.id] or {}) do
                  local count=A.Call(C_Item and C_Item.GetItemCount,reagent[1],false,false,false,false)
                  stock[#stock+1]=tostring(reagent[1]).."="..(A.Number(count) and tostring(count) or "unknown")
                end
                self:AddDiag(groupDef.key.." spell="..ga.id.." skipped: "..fail.." | usable="..tostring(usable).." noPower="..tostring(noPower).." reagents="..table.concat(stock,","))
              end
              if valid then
                ga.reason=tostring(verified).." verified recipients need "..b.name
                ga.needState=need.reason; ga.remaining=need.remaining; ga.groupCast=true; ga.blessingAssigned=blessingPlan and b.kind=="blessing" or nil; ga.groupCount=verified
                ga.groupRecipients={}
                for _,other in ipairs(bucket) do
                  if other.action.id==ga.id then ga.groupRecipients[#ga.groupRecipients+1]=other.need.action end
                end
                ga.selectedAt=GetTime(); return ga,"ready"
              end
            end
          end
        end
      end
      for _,need in ipairs(missing) do
        local group=b.kind=="blessing" and ("blessing:" .. need.entry.unit) or nil
        if not need.groupOnly and (not group or not exclusive[group]) then
          if group then exclusive[group]=true end
          local action=need.action
          action.blessingAssigned=blessingPlan and b.kind=="blessing" or nil
          action.reason,action.threshold=need.reason,need.threshold
          action.needState,action.remaining=need.reason,need.remaining
          local valid,fail,blocked=self:Validate(action)
          if blocked and self.cardScan and not self.queuePass then self:NoteWaitingCard(action,blocked,b) end
          if valid then
            if self.captureDiagnostics and groupDef and not soloMode and not self.queuePass then
              local bucketKey=self:GroupCastScope(groupDef)=="raid" and "raid" or need.entry.class
              local detail=(bucketKey and groupWhyByKey[bucketKey]) or groupWhy
              if not detail and not self:GroupPreference("group") then detail="group buffing is off"
              elseif not detail and not self:GroupPreference("smartGroup") then detail="automatic group spells are off"
              elseif not detail then detail="group spell is disabled or unavailable" end
              self:AddDiag(b.key.." single cast -> "..need.entry.unit..": "..detail)
            end
            action.selectedAt=GetTime(); return action,"ready"
          end
          self:AddDiag(b.key .. " -> " .. need.entry.unit .. ": " .. (fail or "not valid"))
        end
      end

      -- A present higher-priority blessing still owns the blessing slot for that
      -- target; do not replace it with a lower-priority blessing family.
      if b.kind=="blessing" then
        for _,entry in ipairs(candidates) do
          local group="blessing:" .. entry.unit
          if not exclusive[group] then
            local action=self:Resolve(b,entry.unit)
            if action and scans[entry.unit] then
              local isMissing=self:Missing(b,action,scans[entry.unit])
              if not isMissing then exclusive[group]=true end
            end
          end
        end
      end
    elseif self:Enabled(b) and not supported and b.kind~="weapon" then self:AddDiag(b.key .. ": " .. why) end
  end

  -- Class readiness you can actually cast (pet recovery, Healthstone, Soulstone) comes before optional
  -- consumables. A manual-only notice has no cast, so it waits until everything castable was tried.
  -- Queue passes list buff spells only.
  if self.queuePass then return nil,"queue pass complete" end
  local deferredReadiness
  if self.SelectReadiness then
    local readiness=self:SelectReadiness()
    if readiness then
      if not readiness.manual then return readiness,"class readiness" end
      deferredReadiness=readiness
    end
  end

  -- Personal consumables are intentionally evaluated after class/group/target
  -- spell maintenance so food/flasks never block a more immediate class buff.
  if type(self.SelectConsumable)=="function" then
    local ok,action,why=pcall(self.SelectConsumable,self)
    if not ok then self.lastError="consumable provider failed"; return nil,"consumable provider unavailable" end
    if action then return action,"ready" end
    if self:Preference("consumablesEnabled") and why and why~="consumables disabled" then self:AddDiag("consumables: "..tostring(why)) end
  end

  if self.TrackingAction then
    local tracking=self:TrackingAction()
    if tracking then tracking.selectedAt=GetTime(); return tracking,"tracking reminder" end
  end

  -- Weapon applications and manual coating reminders follow ordinary buffs
  -- and consumables, so an informational alert cannot block a castable buff.
  local deferredWeapon
  if type(self.SelectWeaponReminder)=="function" then
    local ok,action,why=pcall(self.SelectWeaponReminder,self)
    if not ok then self.lastError="weapon reminder provider failed"; return nil,"weapon reminder unavailable" end
    if action and not (self.HelperSuppressed and self:HelperSuppressed(action)) then
      action.selectedAt=GetTime()
      if not action.manual then return action,"weapon application ready" end
      deferredWeapon=action
    end
    if self:Preference("weaponReminder") and why and why~="weapon coatings present" and why~="no learned coating ability" then
      self:AddDiag("weapon reminder: "..tostring(why))
    end
  end
  if self.SelectNearby and self:NearbyOnMainKey() then
    local nearby=self:SelectNearby()
    if nearby then return nearby,"nearby player" end
  end
  if deferredReadiness then return deferredReadiness,"manual class helper" end
  if deferredWeapon then return deferredWeapon,"manual application required" end
  if self.manaBlocked then return nil,"not enough mana" end
  if self.powerBlocked then return nil,"spell unavailable: form, reagents or requirements" end
  if self.cooldownBlocked then return nil,"waiting for cooldown" end
  if self.pvpBlocked then return nil,"PvP protection: recipient flagged or status unavailable" end
  if self.ownershipUnavailable then return nil,"Blessing ownership unavailable; replacement blocked" end
  if self.buffDataUnavailable then return nil,"Buff information unavailable or incomplete" end
  if self.targetDataPending then return nil,"Target information unavailable; waiting for data" end
  if self.deferredBlocked then return nil,"Temporary cast failure; automatic retry pending" end
  return nil,"nothing actionable"
end

-- The buff-only selection, before cleanse and SmartShift wrap it. Used by BuffQueue.lua.
B.EngineSelect=B.Select

-- A group reminder can become stale between display and the click (another
-- player buffs, a member dies/leaves, or assignment/threshold/range changes).
-- Re-run selection with fresh roster/auras only at the explicit group click.
-- Never swap in a different cast on that click: cancel, then refresh normally.
function B:RevalidateGroupAction(action)
  if A.Combat() or not action or not action.groupCast then return false end
  self:InvalidateRoster(); self:InvalidateAura()
  local fresh=self:Select()
  local valid=fresh and fresh.groupCast and fresh.id==action.id and fresh.key==action.key and
    fresh.target==action.target and fresh.targetGUID==action.targetGUID
  if valid then
    action.groupCount=fresh.groupCount; action.reason=fresh.reason
    action.groupRecipients=fresh.groupRecipients; action.groupFallbackScope=fresh.groupFallbackScope
  end
  return valid==true
end
