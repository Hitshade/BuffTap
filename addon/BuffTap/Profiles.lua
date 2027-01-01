-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
local _,B=...
local A=B.API
-- An explicit allowlist prevents new buff/class options from becoming shared by accident.
local shared={reminderStyle=true,cardFrame=true,cardScenes=true,cardMinimalScenes=true,cardScale=true,cardWidth=true,cardHeight=true,cardOpacity=true,cardAlign=true,cardGrow=true,cardRows=true,cardFont=true,cardTextScale=true,cardOutline=true,cardMotion=true,cardTimer=true,cardOnTop=true,cardLarge=true,cardColor=true,cardRowFrame=true,cardRowColor=true,cardX=true,cardY=true,
  nearbyAnimateRule=true,nearbyRestingRule=true,quietStatusText=true,nearbyInCombat=true,nearbyInCombatRule=true,manualThanks=true,thankMessage=true,reminderOnTop=true,campOnTop=true,supplyOnTop=true,iconStyle=true,campIconStyle=true,labelPosition=true,showSwipe=true,showOutOfRange=true,optionsPatchDot=true,optionsScale=true,optionsAccentMode=true,optionsAccentColor=true,optionsReduceMotion=true,nearbyScale=true,nearbyRows=true,nearbyWidth=true,nearbyNameVersion=true,nearbyFullNames=true,nearbyOpacity=true,nearbyClassStripes=true,nearbyHighlight=true,nearbyHighlightMode=true,nearbyHighlightColor=true,nearbyHighlightStrength=true,labelSize=true,labelOutline=true,labelGap=true,campTextFont=true,campTextColor=true,campTextSize=true,campTextOutline=true,campTextGap=true,campShowCountdown=true,campShowStacks=true,effectStyle=true,effectColor=true,effectSpeed=true,effectUrgency=true,effectOnce=true,campReminder=true,campSize=true,campOpacity=true,campEffectStyle=true,campEffectColor=true,campEffectSpeed=true,campWarningVersion=true,campTrackBenefits=true,campTrackBag=true,campSound=true,campAnywhere=true,campWarning=true,campX=true,campY=true,nearbyEnabled=true,nearbyBuffing=true,nearbyShowAll=true,nearbyInvites=true,nearbyLocked=true,nearbyOnTop=true,nearbyFont=true,nearbyFontSize=true,nearbyFontOutline=true,nearbyShowLevel=true,nearbyMarkSocial=true,nearbyHideHeader=true,nearbyKeepLine=true,nearbyWhileResting=true,nearbyHoldShort=true,nearbyCastResult=true,nearbyAnimate=true,nearbyReturnFavor=true,nearbySocialAlert=true,nearbySocialFriends=true,nearbySocialGuild=true,socialSound=true,cleanseSound=true,cleanseSoundEnabled=true,socialSoundEnabled=true,nearbyKeys=true,nearbySeparateMacro=true,nearbyManaFloor=true,blockedPlayers=true,blockedGuilds=true,blockIgnored=true,blacklistTargets=true,blacklistInInstances=true,helperDismissMinutes=true,helperThankDelay=true,readyCheckTopUp=true,pauseNotes=true,nearbyX=true,nearbyY=true,showReminder=true,keys=true,size=true,opacity=true,x=true,y=true,glow=true,pulse=true,
  nearbyRankUpgrades=true,nearbyInInstances=true,
  showBuffName=true,showTargetName=true,showTimer=true,showGroupBadge=true,labelFont=true,labelColor=true,
  manualConsumableSize=true,manualConsumablesDetached=true,manualConsumablesX=true,manualConsumablesY=true,
  sound=true,combatExpiry=true,bgSelfRecovery=true,buffQueue=true,reminderSound=true,alertSoundVersion=true,campAlertSound=true,supplySound=true,placeSound=true,soundChannel=true,soundInterval=true,
  pvpProtection=true,pauseResting=true,helperDismiss=true,helperBounce=true,helperThanks=true,helperThankEmote=true,helperThanksResting=true,helperThanksOutsiders=true,nearbyRequests=true,groupRequests=true,groupRequestPartyChat=true,nearbyButtonSide=true,requestMessage=true,requestBuffs=true,
  helperQuick=true,helperDiscovery=true,minimap=true,brokerEnabled=true,
  -- Supplies reminder look and position (shared like the camping reminder's).
  supplySize=true,supplyOpacity=true,supplyX=true,supplyY=true,supplyShowName=true,supplyShowCount=true,supplyTextFont=true,
  supplyTextColor=true,supplyTextOutline=true,supplyTextSize=true,supplyTextGap=true,supplyIconStyle=true,
  supplyEffectStyle=true,supplyEffectColor=true,supplyEffectSpeed=true,
  placeWindow=true,placeWindowAuto=true,placeWindowMore=true,placeWindowLocked=true,placeWindowX=true,placeWindowY=true,
  placeX=true,placeY=true,placeSize=true,placeShowName=true,placeSoundEnabled=true,
  groupCheckX=true,groupCheckY=true,groupCheckStripX=true,groupCheckStripY=true}
local classKeys={"groupContextSettings","situationSettings","seconds","rebuffVersion","buffs","priorities","buffSeconds","buffCharges","righteousFuryDungeonTank","buffAlerts","group","smartGroup","groupNeed","blessingNeed",
  "salvationVersion","salvationMigration","friendlyTarget","targetSeconds","targetClassBlessings","targetBlessingFallback","targetBlessingClasses","targetBlessingPriorities","targetPriorities",
  "blessingGroupOverrides","blessingRaidDefaults","blessingPartyMode","blessingPartyUniform","blessingPartyExcluded","groupBlessingPriorities","blessingAssignments","blessingClasses","buffGroups","buffClasses","buffGroupNeed","buffRoles","buffSelf","buffRoleSelf","blessingRoleChoices","blessingRolePriorities","roleMarks","roleGuess","targetBuffs","nearbyBuffs","targetBuffSeconds","targetBuffSecondsOff","targetClasses","raidGroups",
  "blessingSelf","blessingSaved","consumablesEnabled","consumableFamilies","consumableChoices","consumableSeconds","consumableModes","consumableAutoOrder","consumableAutoTypes","soloGroupVersion","supplyCustom","supplyReminder","supplyAnywhere","pickerBagsOnly","consumableHideEmpty","suppliesEnabled","supplyHunter","supplyShards","supplyReagents","suppliesChat","suppliesSound","suppliesReadyCheck","supplySettings","placeEnabled","placeRules","placeChat",
  "itemSetups","itemLocationsMigrated","weaponLocation","weaponReminder","weaponMainHand","weaponOffHand","weaponApply","weaponReplace","weaponSkipEmpty","helperTrackingFollow","weaponChoices","weaponCoatings","weaponSeconds","weaponsPauseResting","consumablesPauseResting","consumablesInstanceOnly","consumableLocations","buffPets",
  "helperTracking","helperTreasure","helperTracker","helperCoverage","groupCheckAuto","groupCheckReadyCheck","groupCheckChecks","groupCheckConsumablesEverywhere","helperPet","helperPetFeed","petFeedAuto","petFeedFood","helperHealthstone","helperManaGem","helperSoulstone","helperOath","oathAssigned","helperDemon","soulstoneParty","soulstoneRaid","soulstoneAssigned","soulstoneAssignedGUID","cleanseEnabled","cleanseTypes","cleanseSelf","cleanseGroup","cleanseTarget","cleanseNearby","cleansePreferAbolish","cleanseBorder","reviveEnabled","reviveGroup","reviveTarget","reviveRebirth","cleanseFirst","combatCleanse","combatCleanseGroup","combatGrid","combatSelf","smartShift","smartPreset"}
local function clone(value,seen,depth)
  local t=type(value)
  if t=="string" or t=="boolean" or (t=="number" and A.Number(value)) then return value end
  if t~="table" or (depth or 0)>12 then return nil end
  seen=seen or {}; if seen[value] then return nil end; seen[value]=true
  local out={}; for k,v in pairs(value) do
    if type(k)=="string" or (type(k)=="number" and A.Number(k)) then out[k]=clone(v,seen,(depth or 0)+1) end
  end
  seen[value]=nil; return out
end
local classes={WARRIOR=true,PALADIN=true,HUNTER=true,ROGUE=true,PRIEST=true,SHAMAN=true,MAGE=true,WARLOCK=true,DRUID=true}
local function token()
  local c=A.Call(function() local _,value=UnitClass("player"); return value end)
  return A.Text(c) and classes[c] and c or nil
end
local function cleanName(name)
  if type(name)~="string" then return nil end
  name=name:match("^%s*(.-)%s*$")
  if name=="" or name:find("[%c|]") or strlenutf8(name)>50 then return nil end
  return name
end
-- A profile shown in its class colour with the class in brackets, when every character on it shares one class.
function B:ProfileLabel(name)
  if type(name)~="string" then return name end
  local setups=self.profileDB and type(self.profileDB.global.characterSetups)=="table" and self.profileDB.global.characterSetups[name]
  local class
  if type(setups)=="table" then
    for _,v in pairs(setups) do
      if type(v)=="table" and classes[v.class] then
        if class and class~=v.class then return name end
        class=v.class
      end
    end
  end
  if not class then return name end
  local color=RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
  local hex=color and (color.colorStr or (type(color.GenerateHexColor)=="function" and color:GenerateHexColor()))
  local className=LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class] or class:sub(1,1)..class:sub(2):lower()
  return (type(hex)=="string" and ("|c"..hex..name.."|r") or name).." ("..className..")"
end
function B:ProfileNames()
  local out={}; if not self.profileDB then return out end
  for _,name in ipairs(self.profileDB:GetProfiles()) do if cleanName(name) then out[#out+1]=name end end
  table.sort(out); return out
end
function B:ProfileUsers(name)
  local n=0; for _,v in pairs(self.profileDB.sv.profileKeys) do if v==name then n=n+1 end end; return n
end
function B:ProfileSettings(legacy)
  if not self.profileDB then
    if type(BuffTapProfiles)~="table" then BuffTapProfiles={} end
    local sv=BuffTapProfiles
    for _,key in ipairs({"profiles","profileKeys","global"}) do if type(sv[key])~="table" then sv[key]={} end end
    for name,values in pairs(sv.profiles) do if not cleanName(name) or type(values)~="table" then sv.profiles[name]=nil end end
    for char,name in pairs(sv.profileKeys) do if type(char)~="string" or not cleanName(name) then sv.profileKeys[char]=nil end end
    local existing={}; for name in pairs(sv.profiles) do existing[name]=true end
    self.profileDB=LibStub("AceDB-3.0"):New("BuffTapProfiles")
    self.profileDB.RegisterCallback(self,"OnDatabaseShutdown","SaveClassSetup")
    self.profileNeedsRecovery=not existing[self.profileDB:GetCurrentProfile()]
  end
  local db=self.profileDB
  if self.profileLegacy~=legacy then
    local backup=rawget(legacy,"profileMigrationBackup")
    if rawget(legacy,"profilesMigrated")==1 and self.profileNeedsRecovery and type(backup)=="table" then
      for key in pairs(shared) do db.profile[key]=clone(backup[key]) end
    end
    self.profileNeedsRecovery=nil
    local alreadyMigrated=rawget(legacy,"profilesMigrated")==1
    if not alreadyMigrated then
      -- A newly visited character keeps an independent profile on upgrade.
      local own=db.keys.char
      local name=cleanName(own) or "Character settings"
      if db:GetCurrentProfile()~=name or self:ProfileUsers(name)>1 or next(db.profile) then
        local base=name; local i=2
        while db.sv.profiles[name] do name=base:sub(1,40).." ("..i..")"; i=i+1 end
      end
      db:SetProfile(name)
      backup={}; for key in pairs(shared) do backup[key]=clone(rawget(legacy,key)); db.profile[key]=clone(rawget(legacy,key)) end
      -- Retain old overlay migration support before Engine applies its defaults.
      if backup.showTimer==nil then db.profile.showTimer=clone(rawget(legacy,"showRemaining")) end
      if backup.showGroupBadge==nil then db.profile.showGroupBadge=clone(rawget(legacy,"showGroupIndicator")) end
      rawset(legacy,"profileMigrationBackup",backup); rawset(legacy,"profilesMigrated",1)
    end
    -- Cleanse sound was character-local before joining the other profile sounds.
    -- Preserve that choice on an already-migrated character before removing the raw field.
    if db.profile.cleanseSound==nil and A.Text(rawget(legacy,"cleanseSound")) then
      db.profile.cleanseSound=clone(rawget(legacy,"cleanseSound"))
    end
    if db.profile.nearbyInInstances==nil and type(rawget(legacy,"nearbyInInstances"))=="boolean" then
      db.profile.nearbyInInstances=rawget(legacy,"nearbyInInstances")
    end
    -- The Situational icon's name and sound switches were character-local in test versions.
    for _,key in ipairs({"placeShowName","placeSoundEnabled"}) do
      if db.profile[key]==nil and type(rawget(legacy,key))=="boolean" then db.profile[key]=rawget(legacy,key) end
    end
    -- Existing AceDB values already reflect the old character-local migrations.
    for _,profile in pairs(db.sv.profiles) do
      if type(profile)=="table" and profile~=db.profile then
        if profile.nearbyAnimateRule==nil and type(profile.nearbyAnimate)=="boolean" then profile.nearbyAnimateRule=1 end
        if profile.nearbyRestingRule==nil and type(profile.nearbyWhileResting)=="boolean" then profile.nearbyRestingRule=1 end
      end
    end
    if alreadyMigrated then
      if db.profile.nearbyAnimateRule==nil and (rawget(legacy,"nearbyAnimateRule")==1 or type(db.profile.nearbyAnimate)=="boolean") then db.profile.nearbyAnimateRule=1 end
      if db.profile.nearbyRestingRule==nil and (rawget(legacy,"nearbyRestingRule")==1 or type(db.profile.nearbyWhileResting)=="boolean") then db.profile.nearbyRestingRule=1 end
    end
    -- Remove shared raw fields so every subsequent write reaches AceDB.
    for key in pairs(shared) do rawset(legacy,key,nil) end
    setmetatable(legacy,{__index=function(_,key) if shared[key] then return db.profile[key] end end,
      __newindex=function(t,key,value) if shared[key] then db.profile[key]=value else rawset(t,key,value) end end})
    self.profileLegacy=legacy
  end
  return legacy
end
function B:SaveClassSetup()
  if not self.profileDB or not self.db or not A.Text(token()) then return end
  local global=self.profileDB.global
  if type(global.characterSetups)~="table" then global.characterSetups={} end
  local values={}; for _,key in ipairs(classKeys) do values[key]=clone(self.db[key]) end
  local profile=self.profileDB:GetCurrentProfile()
  if type(global.characterSetups[profile])~="table" then global.characterSetups[profile]={} end
  global.characterSetups[profile][self.profileDB.keys.char]={class=token(),profile=profile,settings=values}
end
function B:ClassCopySources(profile)
  local list={}; local class=token(); if not self.profileDB or not class then return list end
  local all=self.profileDB.global.characterSetups
  local setups=type(all)=="table" and all[profile]
  if type(setups)=="table" then for name,v in pairs(setups) do
    if type(name)=="string" and type(v)=="table" and v.class==class and v.profile==profile and type(v.settings)=="table" then list[#list+1]=name end
  end end
  table.sort(list); return list
end
function B:FinishProfileChange()
  self.profileEpoch=(self.profileEpoch or 0)+1
  if self.EndNearbyPicker then self:EndNearbyPicker() end
  self.itemAttempt=nil; self.itemAttempts=nil
  self.consumablePending=nil; self.confirmedItems=nil; self.confirmedChecks=nil; self.effectPauses=nil
  self.groupAttempt=nil; self.groupFallbacks={}; self:CancelTimer("group-outcome")
  self.castRetry={}; self.castRetryAttempt=nil
  self.nearbyResult=nil; self.nearbyCastAttempt=nil; self.nearbyBindingSignature=nil; self.nearbyBoundRow=nil
  self.manualThanksQueue={}; if self.HideManualThanks then self:HideManualThanks() end
  self.bgSelfRecovery=nil; self.editSpec=nil
  self:CancelTimer("tracking-follow"); self.trackingFollowPending=nil
  self:CancelTimer("combat-grid-setup"); self.combatGridSyncPending=nil
  if self.ClearSmartShift then self:ClearSmartShift("profile changed") end
  self.campPreviewUntil=nil
  if self.ClearAppearanceEdits then self:ClearAppearanceEdits() end
  self.helperThankSeen=nil; self.helperThankBaseline=nil; self.helperThankPending=nil; self.helperThankQueue={}
  self.helperThankRetries=0; self.helperThankRetryPending=nil; self:CancelTimer("thanks-send"); self:CancelTimer("thanks-settle")
  self:InitDB(); self.appearance=nil; self.rankChoiceCache=nil; self.resolveCache=nil; self.coverCache=nil; self.blessingClassList=nil
  self:InvalidateAura(); self:InvalidateRoster()
  if self.InvalidateConsumables then self:InvalidateConsumables() end
  if self.InvalidateSupplies then self:InvalidateSupplies(false) end
  -- Rebuild secure bindings immediately while these operations are out of combat.
  self:Refresh(); self:SaveClassSetup()
  if self.UpdateCamping then self:UpdateCamping() end
end
function B:SelectSettingsProfile(name)
  if A.Combat() or not cleanName(name) or not self.profileDB.sv.profiles[name] then return false end
  self:SaveClassSetup(); self.profileDB:SetProfile(name); self:FinishProfileChange(); return true
end
function B:CreateSettingsProfile(name,copyCurrent)
  name=cleanName(name)
  if A.Combat() or not name or self.profileDB.sv.profiles[name] then return false end
  self:SaveClassSetup(); local previous=self.profileDB:GetCurrentProfile()
  self.profileDB:SetProfile(name)
  if copyCurrent then self.profileDB:CopyProfile(previous) end
  self:FinishProfileChange(); return true
end
local preserveIfAbsent={placeEnabled=true,placeRules=true,placeChat=true,cleanseEnabled=true,cleanseTypes=true,cleanseSelf=true,cleanseGroup=true,cleanseTarget=true,
  cleanseNearby=true,cleansePreferAbolish=true,cleanseBorder=true,reviveEnabled=true,reviveGroup=true,reviveTarget=true,reviveRebirth=true}
function B:CopySettingsProfile(source,character)
  if A.Combat() or not cleanName(source) or source==self.profileDB:GetCurrentProfile() or type(self.profileDB.sv.profiles[source])~="table" then return false end
  local values
  if character then
    local class=token(); if not class then return false end
    local all=self.profileDB.global.characterSetups
    local setups=type(all)=="table" and all[source]
    local entry=type(setups)=="table" and setups[character]
    -- Check again here, not just in the options UI. No cross-class imports.
    if type(entry)~="table" or entry.class~=class or entry.profile~=source or type(entry.settings)~="table" then return false end
    values=entry.settings
  end
  self.profileDB:CopyProfile(source)
  if values then
    for _,key in ipairs(classKeys) do
      -- Older snapshots never recorded these fields. Absence is not a request to reset them.
      if values[key]~=nil or not preserveIfAbsent[key] then self.db[key]=clone(values[key]) end
    end
    if values.situationSettings~=nil then self.db.situationsRetired=nil end
  end
  self:FinishProfileChange(); return true
end
function B:ResetSettingsProfile()
  if A.Combat() then return false end
  self.profileDB:ResetProfile(); self:FinishProfileChange(); return true
end
function B:RenameSettingsProfile(name)
  name=cleanName(name)
  if A.Combat() or not name or self.profileDB.sv.profiles[name] then return false end
  local db=self.profileDB; local old=db:GetCurrentProfile(); self:SaveClassSetup()
  db.sv.profiles[name]=clone(db.profile)
  for char,profile in pairs(db.sv.profileKeys) do if profile==old then db.sv.profileKeys[char]=name end end
  local setups=db.global.characterSetups
  if type(setups)=="table" and type(setups[old])=="table" then
    setups[name]=setups[old]; setups[old]=nil
    for _,entry in pairs(setups[name]) do if type(entry)=="table" then entry.profile=name end end
  end
  db:SetProfile(name); db:DeleteProfile(old); self:FinishProfileChange(); return true
end
-- Any profile except the active one can be deleted. Characters still pointing at it (including
-- deleted characters) are released and go back to their own character profile at their next login.
function B:DeleteSettingsProfile(name)
  if A.Combat() or not cleanName(name) or not self.profileDB.sv.profiles[name] or name==self.profileDB:GetCurrentProfile() then return false end
  local keys=self.profileDB.sv.profileKeys
  for char,profile in pairs(keys) do if profile==name then keys[char]=nil end end
  self.profileDB:DeleteProfile(name,true)
  local setups=self.profileDB.global.characterSetups; if type(setups)=="table" then setups[name]=nil end
  return true
end
-- Reset-all stays local: detach this character instead of resetting a shared profile.
function B:ResetCharacterSettings()
  if A.Combat() then return false end
  self:SaveClassSetup()
  -- A profile only this character uses is reset in place. Detaching it would leave the old
  -- profile behind with no users and add another "Name (2)" entry on every reset.
  local db=self.profileDB
  local current=db and db:GetCurrentProfile()
  local own=current~=nil and self:ProfileUsers(current)<=1
  -- What BuffTap still has to put back on is not a setting, so a reset keeps it.
  local gear=type(BuffTapDB)=="table" and BuffTapDB.placeGear or nil
  local hands=type(BuffTapDB)=="table" and BuffTapDB.placeHands or nil
  local modules=BuffTapDB.modulesOff
  BuffTapDB=own and {profilesMigrated=1} or {}
  BuffTapDB.modulesOff=modules
  BuffTapDB.placeGear=gear; BuffTapDB.placeHands=hands
  self.blessingPlayers=nil
  if own then db:ResetProfile() end
  self:InitDB(); self:FinishProfileChange(); return true
end

-- Export and import: a plain text string with the shared settings and this class's setup.
-- Import parses the text itself (never loadstring) and accepts only strings, numbers, booleans and tables.
local function encode(value,out,depth)
  local t=type(value)
  if t=="string" then out[#out+1]='"'..value:gsub('[%c"\\]',function(c) return string.format("\\%03d",c:byte()) end)..'"'
  elseif t=="number" then out[#out+1]=string.format("%.10g",value)
  elseif t=="boolean" then out[#out+1]=value and "T" or "F"
  elseif t=="table" and depth<12 then
    out[#out+1]="{"
    local keys={}; for k in pairs(value) do if type(k)=="string" or type(k)=="number" then keys[#keys+1]=k end end
    table.sort(keys,function(a,b) if type(a)~=type(b) then return type(a)=="number" end; return a<b end)
    for _,k in ipairs(keys) do encode(k,out,depth+1); out[#out+1]="="; encode(value[k],out,depth+1); out[#out+1]=";" end
    out[#out+1]="}"
  else out[#out+1]="F" end
end
local MAX_IMPORT_BYTES=1048576
local MAX_IMPORT_NODES=100000
local function decode(text)
  if type(text)~="string" or #text==0 or #text>MAX_IMPORT_BYTES then return nil end
  local pos,nodes=1,0
  local value
  local function fail() error("bad",0) end
  function value(depth,section)
    nodes=nodes+1
    if depth>12 or nodes>MAX_IMPORT_NODES then fail() end
    local c=text:sub(pos,pos)
    if c=='"' then
      local close=pos+1; local parts={}
      while true do
        local ch=text:sub(close,close)
        if ch=="" then fail() elseif ch=='"' then break
        elseif ch=="\\" then local code=tonumber(text:sub(close+1,close+3)); if not code or code>255 then fail() end; parts[#parts+1]=string.char(code); close=close+4
        else parts[#parts+1]=ch; close=close+1 end
      end
      pos=close+1; return table.concat(parts)
    elseif c=="T" then pos=pos+1; return true
    elseif c=="F" then pos=pos+1; return false
    elseif c=="{" then
      pos=pos+1; local t={}; local count=0
      while text:sub(pos,pos)~="}" do
        local k=value(depth+1); if type(k)~="string" and type(k)~="number" then fail() end
        if text:sub(pos,pos)~="=" then fail() end; pos=pos+1
        local child=depth==0 and k=="shared" and "shared" or section=="shared" and (k=="blockedGuilds" or k=="blockedPlayers") and "blacklist" or nil
        t[k]=value(depth+1,child)
        if text:sub(pos,pos)~=";" then fail() end; pos=pos+1
        count=count+1; if count>2000 and section~="blacklist" then fail() end
      end
      pos=pos+1; return t
    else
      local num=text:match("^%-?[%d%.]+[eE]?[%-+]?%d*",pos); local n=num and tonumber(num)
      if not n or n~=n or n==math.huge or n==-math.huge then fail() end
      pos=pos+#num; return n
    end
  end
  local ok,result=pcall(value,0)
  if not ok or pos<=#text then return nil end
  return result
end
-- private=true (Full check-up): leave out the names on your blacklist, which a public bug report shouldn't carry.
local PRIVATE={blockedPlayers=true,blockedGuilds=true}
local privateClassKeys={blessingSaved=true,oathAssigned=true,soulstoneAssigned=true,soulstoneAssignedGUID=true,roleMarks=true}
function B:ExportSettings(private)
  local data={shared={},class={}}
  for key in pairs(shared) do if not (private and PRIVATE[key]) then data.shared[key]=clone(PRIVATE[key] and self:BlacklistStore(key=="blockedGuilds" and "guild" or "player") or self.db[key]) end end
  -- Remembered blessing exceptions name other players: kept in full exports, left out of shared reports.
  -- Settings that name other players stay in full exports but are left out of shared reports.
  for _,key in ipairs(classKeys) do if not (private and privateClassKeys[key]) then data.class[key]=clone(self.db[key]) end end
  -- Older and privacy-filtered exports can omit fields intentionally. Only a full
  -- export can explicitly request the implicit default on the destination.
  if not private then
    data.unsetShared={}; data.unsetClass={}
    for key in pairs(shared) do if not PRIVATE[key] and data.shared[key]==nil then data.unsetShared[key]=true end end
    for _,key in ipairs(classKeys) do if data.class[key]==nil then data.unsetClass[key]=true end end
  end
  local out={}; encode(data,out,0)
  return "BuffTap1:"..tostring(token() or "NONE")..":"..table.concat(out)
end
-- Settings tied to one class's spells. Everything else in the class setup applies to any class.
local classSpellKeys={soloGroupVersion=true,blessingSelf=true,blessingSaved=true,buffs=true,priorities=true,buffSeconds=true,buffCharges=true,righteousFuryDungeonTank=true,buffAlerts=true,salvationVersion=true,salvationMigration=true,targetClassBlessings=true,
  targetBlessingFallback=true,targetBlessingClasses=true,targetBlessingPriorities=true,targetPriorities=true,blessingGroupOverrides=true,blessingRaidDefaults=true,
  blessingPartyMode=true,blessingPartyUniform=true,blessingPartyExcluded=true,groupBlessingPriorities=true,blessingAssignments=true,
  blessingClasses=true,buffGroups=true,buffClasses=true,buffGroupNeed=true,buffRoles=true,buffSelf=true,buffRoleSelf=true,blessingRoleChoices=true,blessingRolePriorities=true,targetBuffs=true,nearbyBuffs=true,
  targetBuffSeconds=true,targetBuffSecondsOff=true,targetClasses=true,groupContextSettings=true,situationSettings=true,itemSetups=true,itemLocationsMigrated=true,weaponChoices=true,weaponCoatings=true,helperPet=true,
  helperHealthstone=true,helperPetFeed=true,petFeedAuto=true,petFeedFood=true,supplyHunter=true,supplyShards=true,supplyReagents=true,helperManaGem=true,helperSoulstone=true,helperOath=true,oathAssigned=true,helperDemon=true,helperTracker=true,soulstoneParty=true,soulstoneRaid=true,soulstoneAssigned=true,soulstoneAssignedGUID=true,
  cleanseEnabled=true,cleanseTypes=true,cleanseSelf=true,cleanseGroup=true,cleanseTarget=true,cleanseNearby=true,cleansePreferAbolish=true,cleanseBorder=true,cleanseFirst=true,
  reviveEnabled=true,reviveGroup=true,reviveTarget=true,reviveRebirth=true,
  combatCleanse=true,combatCleanseGroup=true,combatGrid=true,combatSelf=true,smartShift=true,smartPreset=true,buffPets=true}
-- Reject malformed containers even in inactive specs and raid plans. Those
-- may not be read by the refresh that immediately follows import.
local function validPlans(c)
  if c==nil then return true end
  if type(c)~="table" then return false end
  for _,key in ipairs({"itemSetups","groupContextSettings","situationSettings","placeRules","supplySettings"}) do
    if c[key]~=nil and type(c[key])~="table" then return false end
  end
  for _,rule in pairs(c.placeRules or {}) do if type(rule)~="table" then return false end end
  local function valid(t)
    if type(t)~="table" then return false end
    for _,key in ipairs({"Party","Raid","party","raid","weapons","consumables"}) do
      if t[key]~=nil and type(t[key])~="table" then return false end
    end
    return true
  end
  for _,t in ipairs({c.itemSetups or {},c.groupContextSettings or {},c.situationSettings or {}}) do
    if not valid(t) or (t.spec~=nil and type(t.spec)~="table") then return false end
    for i=1,2 do if t.spec and t.spec[i]~=nil and not valid(t.spec[i]) then return false end end
  end
  return true
end
function B:ImportSettings(text)
  if A.Combat() or not self.db then return false,self:Text("Not available in combat.") end
  text=type(text)=="string" and text:gsub("[\r\n]",""):match("^%s*(.-)%s*$") or ""
  local class,body=text:match("^BuffTap1:(%u+):(.+)$")
  local data=body and decode(body)
  if type(data)~="table" or type(data.shared)~="table" then return false,self:Text("This is not a BuffTap settings string.") end
  -- Do not run migrations for an empty or entirely unrecognized import.
  local applicable=false
  for key in pairs(shared) do if data.shared[key]~=nil then applicable=true; break end end
  if not applicable and type(data.class)=="table" then
    for _,key in ipairs(classKeys) do
      if data.class[key]~=nil and (class==token() or not classSpellKeys[key]) then applicable=true; break end
    end
  end
  if not applicable or not validPlans(data.class) then return false,self:Text("This is not a BuffTap settings string.") end
  local snapshots={}
  local function capture(t) if t then snapshots[t]=clone(t) end end
  capture(self.db)
  if self.profileDB then capture(self.profileDB.profile); capture(self.profileDB.global) end
  local ok=pcall(function()
  for key in pairs(shared) do
    if type(data.unsetShared)=="table" and data.unsetShared[key]==true and not PRIVATE[key] and data.shared[key]==nil then self.db[key]=nil end
  end
  for key in pairs(shared) do if data.shared[key]~=nil then
    if PRIVATE[key] and self:BlacklistAccountWide() then self:MergeBlacklist(key=="blockedGuilds" and "guild" or "player",data.shared[key],true)
    else self.db[key]=clone(data.shared[key]) end
  end end
  if data.shared.effectStyle==nil then self.db.effectStyle=nil end
  local sameClass=class==token()
  if type(data.class)=="table" then
    if sameClass then
      for _,optKey in ipairs({"soloGroupVersion","blessingSelf","blessingSaved","smartPreset"}) do
        if data.class[optKey]==nil then self.db[optKey]=nil end
      end
      if data.class.itemLocationsMigrated==nil and data.class.itemSetups==nil then
        self.db.itemLocationsMigrated=nil; self.db.itemSetups=nil
      end
    end
    if sameClass and type(data.unsetClass)=="table" then
      for _,key in ipairs(classKeys) do
        if data.unsetClass[key]==true and data.class[key]==nil then self.db[key]=nil end
      end
    end
    -- Old group plans had no role-based self choice. Do not inherit the destination's fallback.
    if sameClass and data.class.buffRoleSelf==nil and type(data.class.groupContextSettings)=="table" then self.db.buffRoleSelf={} end
    for _,key in ipairs(classKeys) do
      if data.class[key]~=nil and (sameClass or not classSpellKeys[key]) then
        if key=="supplySettings" and not sameClass and type(data.class[key])=="table" then
          -- Supplies mix class items (poisons, stones) with shared ones: from another class,
          -- only consumables, coatings and custom items come over; class items stay.
          if type(self.db.supplySettings)~="table" then self.db.supplySettings={} end
          for k,v in pairs(data.class[key]) do
            if type(k)=="string" and (k:match("^consumable:") or k:match("^coating:") or k:match("^custom:")) then self.db.supplySettings[k]=clone(v) end
          end
        else self.db[key]=clone(data.class[key]) end
      end
    end
    -- An older export has the Soulstone name but no player ID: never keep a stale ID beside a new name.
    if sameClass and data.class.soulstoneAssigned~=nil and data.class.soulstoneAssignedGUID==nil then self.db.soulstoneAssignedGUID="" end
    -- Retire any pre-1.32 Party/Raid situation overrides carried inside an imported same-class setup.
    if sameClass and data.class.situationSettings~=nil then self.db.situationsRetired=nil end
    -- Re-run Salvation retirement if an older Paladin export predates salvationVersion.
    if sameClass and data.class.salvationVersion==nil then self.db.salvationVersion=nil end
  end
  self:FinishProfileChange()
  end)
  if not ok then
    for t,old in pairs(snapshots) do
      for k in pairs(t) do rawset(t,k,nil) end
      for k,v in pairs(old) do rawset(t,k,v) end
    end
    pcall(self.FinishProfileChange,self)
    return false,self:Text("This is not a BuffTap settings string.")
  end
  if class==token() then return true,self:Text("Imported settings.") end
  local name=LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class] or class
  return true,self:Text("Imported settings from a %s. Buff choices, blessings and class tools were skipped because they belong to that class's spells.",name)
end
