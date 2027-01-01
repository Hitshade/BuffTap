-- This Source Code Form is subject to the terms of the Mozilla Public
-- License, v. 2.0. See LICENSE-MPL-2.0.txt.
local _,B=...
local A=B.API
local function L(key,...) return B:Text(key,...) end

-- Informational only. This module never prepares casts, changes bindings,
-- buys items, or reads bank/alt stock. Counts are refreshed on inventory events.
local function enabled(B)
  return B:ModuleOn("supplies") and B.db and B.db.enabled and B.db.suppliesEnabled
end

local function updateSupplyView(self)
  self:SyncSupplies()
  if self.options and self.options:IsShown() and not A.Combat() then self:UpdateSupplyOptions() end
end

local function queueSupplyUpdate(self)
  if not A.Combat() then self:StartTimer("supplies-update",.25,function() updateSupplyView(self) end) end
end

function B:InitSupplies()
  local db=self.db
  local valid={}
  for _,choice in ipairs(self.WeaponChoices or {}) do
    if choice.class=="ROGUE" or B:ItemImbueClass(choice.class) then valid[(B:ItemImbueClass(choice.class) and "imbue:" or "poison:")..choice.key]=true end
  end
  for _,choice in ipairs(self.CoatingChoices or {}) do valid["coating:"..choice.key]=true end
  for _,family in ipairs(self.ConsumableFamilies or {}) do valid["consumable:"..family.key]=true end
  valid["auto:ammo"]=true; valid["auto:petfood"]=true; valid["auto:shards"]=true
  for _,roles in pairs(self.ClassReagents) do
    for _,role in ipairs(roles) do
      valid["reagent:"..role.key]=true -- Preserve candidate-era settings until the spellbook can identify their item.
      for _,rank in ipairs(role.ranks) do valid["reagent:"..rank[2]]=true end
    end
  end
  self.reagentRetries=nil
  self:CancelTimer("supplies-reagents")
  if type(db.supplyCustom)~="table" then db.supplyCustom={} end
  for i=#db.supplyCustom,1,-1 do if not A.Number(db.supplyCustom[i]) then table.remove(db.supplyCustom,i) end end
  for _,id in ipairs(db.supplyCustom) do valid["custom:"..id]=true end
  for key,settings in pairs(db.supplySettings) do
    if not valid[key] or type(settings)~="table" then db.supplySettings[key]=nil
    else
      if type(settings.enabled)~="boolean" then settings.enabled=true end
      -- Ammo, pet food and shards run out in the field, so those rows start on.
      if type(settings.anywhere)~="boolean" then settings.anywhere=key:match("^auto:")~=nil end
      if not A.Number(settings.minimum) then settings.minimum=2 end
      if not A.Number(settings.target) then settings.target=5 end
      settings.minimum=math.max(1,math.min(9999,math.floor(settings.minimum)))
      settings.target=math.max(settings.minimum,math.min(9999,math.floor(settings.target)))
    end
  end
  self:InvalidateSupplies(true)
  if not enabled(self) then
    self.supplyWarnings={}; self.supplyEpisodes={}; self.supplySnoozeUntil=nil
    self:CancelTimer("supplies-settle"); self:CancelTimer("supplies-update"); self:CancelTimer("supplies-snooze")
    self.supplySettling=false; self.supplyInventoryReady=false
    if self.supplyBadge then self.supplyBadge:Hide() end
  elseif not self.supplyInventoryReady and not self.supplySettling then self:SettleSupplyInventory() end
  if self.events then
    if enabled(self) and db.suppliesReadyCheck then pcall(self.events.RegisterEvent,self.events,"READY_CHECK")
    else pcall(self.events.UnregisterEvent,self.events,"READY_CHECK"); self.supplyReadyCheckAt=nil end
  end
end

function B:InvalidateSupplies(inventory)
  if not self:ModuleOn("supplies") then return end
  self.supplyDirty=true
  if inventory then self.supplyCounts={} end
end

function B:SettleSupplyInventory()
  if not enabled(self) then return end
  self.supplyInventoryReady=false; self.supplySettling=true
  self.supplyEntries=nil; self.supplyWarnings={}; self:UpdateSupplyBadge()
  self:StartTimer("supplies-settle",2,function()
    B.supplySettling=false
    if not enabled(B) then return end
    local slots=A.Call(C_Container and C_Container.GetContainerNumSlots,0)
    B.supplyInventoryReady=A.Number(slots) and slots>0
    B:InvalidateSupplies(true)
    B:SyncSupplies()
    if B.options and B.options:IsShown() and not A.Combat() then B:UpdateSupplyOptions() end
  end)
end

function B:SupplySettings(entry)
  local settings=self.db.supplySettings[entry.key]
  if not settings then
    local minimum=entry.minimum or entry.kind=="poison" and 5 or (entry.family and entry.family.key=="food" and 5 or 2)
    -- Reagents are bought in towns, so only what runs out in the field starts on everywhere.
    settings={enabled=entry.startOff~=true,minimum=minimum,target=entry.want or minimum*4,anywhere=entry.kind=="auto" and not entry.reagent}
    self.db.supplySettings[entry.key]=settings
  end
  return settings
end

-- Vendor reagents of the seven classes that use them. Ranks run from highest to
-- lowest as {spell,item}; include lower-rank items when group casting can select them. "covered"
-- marks what the Reagent Economy perk pays for (its class spell masks, build 71619).
local REAGENT_ECONOMY=1225503
B.ClassReagents={
  MAGE={
    {key="brilliance",covered=true,minimum=5,want=20,ranks={{23028,17020}}},
    {key="teleport",covered=true,off=true,minimum=2,want=10,ranks={{3561,17031},{3562,17031},{3563,17031},{3565,17031},{3566,17031},{3567,17031},{1297659,17031}}},
    {key="portal",covered=true,off=true,minimum=2,want=10,ranks={{10059,17032},{11416,17032},{11417,17032},{11418,17032},{11419,17032},{11420,17032}}},
    {key="slowfall",off=true,minimum=5,want=20,ranks={{130,17056}}},
  },
  PRIEST={
    {key="fortitude",covered=true,lowerRanks=true,minimum=5,want=20,ranks={{21564,17029},{21562,17028}}},
    {key="prayers",covered=true,minimum=5,want=20,ranks={{27681,17029},{27683,17029}}},
    {key="levitate",off=true,minimum=5,want=20,ranks={{1706,17056}}},
  },
  DRUID={
    {key="wild",covered=true,lowerRanks=true,minimum=5,want=20,ranks={{21850,17026},{21849,17021}}},
    {key="rebirth",covered=true,minimum=3,want=10,ranks={{20748,17038},{20747,17037},{20742,17036},{20739,17035},{20484,17034}}},
  },
  PALADIN={
    {key="blessings",covered=true,minimum=20,want=100,ranks={{25898,21177},{25916,21177},{25918,21177},{25894,21177},{25782,21177}}},
    {key="intervention",covered=true,off=true,minimum=1,want=5,ranks={{19752,17033}}},
  },
  SHAMAN={
    {key="ankh",covered=true,minimum=2,want=5,ranks={{20608,17030}}},
    {key="waterbreathing",off=true,minimum=5,want=20,ranks={{131,17057}}},
    {key="waterwalking",off=true,minimum=5,want=20,ranks={{546,17058}}},
  },
  WARLOCK={
    {key="inferno",covered=true,off=true,minimum=1,want=5,ranks={{1122,5565}}},
    {key="doom",covered=true,off=true,minimum=1,want=5,ranks={{18540,16583}}},
  },
  ROGUE={
    {key="vanish",covered=true,minimum=5,want=20,ranks={{1857,5140},{1856,5140}}},
    {key="blind",off=true,minimum=5,want=20,ranks={{2094,5530}}},
  },
}

function B:HasClassReagents()
  return self.ReadinessClass~=nil and self.ClassReagents[self:ReadinessClass() or ""]~=nil
end

-- true: active, false: not active, nil: the client did not say.
function B:ReagentEconomyActive()
  local bank=Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
  local known=A.Call(C_SpellBook and C_SpellBook.IsSpellKnown,REAGENT_ECONOMY,bank)
  if known==true then return true end
  local own=A.Call(IsPlayerSpell,REAGENT_ECONOMY)
  if own==true then return true end
  if known==false or own==false then return false end
end

local function retryReagents(self)
  if A.Combat() or self.timers and self.timers["supplies-reagents"] then return end
  local attempts=self.reagentRetries or 0
  if attempts>=3 then return end
  self.reagentRetries=attempts+1
  self:StartTimer("supplies-reagents",.5,function()
    if not self.db.enabled or self.db.supplyReagents~=true or A.Combat() then return end
    self:InvalidateSupplies(false)
    updateSupplyView(self)
  end)
end

function B:ReagentSupplies()
  if self.db.supplyReagents~=true or not self:HasClassReagents() then return {} end
  local book=C_SpellBook
  local lines=A.Call(book and book.GetNumSpellBookSkillLines)
  local bank=Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
  if not A.Number(lines) or lines<1 or bank==nil then retryReagents(self); return {} end
  local entries,byItem,custom={},{},{}
  local perk=self:ReagentEconomyActive()
  local perkName=perk and A.Call(C_Spell and C_Spell.GetSpellName,REAGENT_ECONOMY)
  local unresolved=perk==nil
  local settings=self.db.supplySettings
  for _,id in ipairs(self.db.supplyCustom or {}) do custom[id]=true end
  for _,role in ipairs(self.ClassReagents[self:ReadinessClass()]) do
    local legacyKey="reagent:"..role.key
    local firstKnown,rankUnknown
    for _,rank in ipairs(role.ranks) do
      local spellID,item=rank[1],rank[2]
      local known=A.Call(book.IsSpellKnown,spellID,bank)
      if known==nil then
        unresolved=true
        if not firstKnown then rankUnknown=true end
      elseif known then
        firstKnown=firstKnown or item
        if (item==firstKnown or role.lowerRanks) and not custom[item] and not (rankUnknown and settings[legacyKey]) then
          local entry=byItem[item]
          if not entry then
            local name=A.Call(C_Item and C_Item.GetItemNameByID,item)
            if not A.Text(name) then self:RequestItemData(item); name="Item "..item end
            entry={key="reagent:"..item,name=name,kind="auto",plain=true,reagent=true,switch="reagents",ids={item},effects={},spells={},
              icon=self:IconFor(item),minimum=role.minimum,want=role.want,startOff=role.off==true,
              waived=role.covered==true and perk==true,unreadable=role.covered==true and perk==nil}
            byItem[item]=entry; entries[#entries+1]=entry
          end
          local spell=A.Call(C_Spell and C_Spell.GetSpellName,spellID)
          if A.Text(spell) and not entry.spells[spell] then entry.spells[spell]=true; entry.spells[#entry.spells+1]=spell end
        end
      end
    end
    if firstKnown and not rankUnknown and settings[legacyKey] then
      local key="reagent:"..firstKnown
      settings[key]=settings[key] or settings[legacyKey]
      settings[legacyKey]=nil
    end
  end
  for _,entry in ipairs(entries) do
    entry.detail=L("Used by: %s.",table.concat(entry.spells,", "))
    if entry.waived then entry.detail=entry.detail.."\n"..L("Not needed with %s.",A.Text(perkName) and perkName or "Reagent Economy") end
  end
  if unresolved then retryReagents(self)
  else self.reagentRetries=nil; self:CancelTimer("supplies-reagents") end
  return entries
end

-- Hunter ammo and pet food that follow what is in use. Settings are kept per
-- role, so a new arrow type or pet keeps the same warning level.
local AMMO_SLOT,RANGED_SLOT=0,18
local ammoWeapons={[2]=true,[3]=true,[18]=true} -- bows, guns, crossbows
function B:EquippedAmmo()
  local ranged=A.Call(GetInventoryItemID,"player",RANGED_SLOT)
  local fn=C_Item and C_Item.GetItemInfoInstant
  local ok,_,_,_,_,_,class,subclass
  if A.Number(ranged) and type(fn)=="function" then ok,_,_,_,_,_,class,subclass=pcall(fn,ranged) end
  if not ok or not A.Number(class) or class~=2 or not A.Number(subclass) or not ammoWeapons[subclass] then
    self.supplyLastAmmo=nil; return nil
  end
  local id=A.Call(GetInventoryItemID,"player",AMMO_SLOT)
  local last=self.supplyLastAmmo
  if A.Number(id) and id>0 then self.supplyLastAmmo={ranged=ranged,id=id}; return id end
  -- Firing the last shot can empty the slot. Keep warning about that ammo.
  if last and last.ranged==ranged then return last.id end
  self.supplyLastAmmo=nil
end

function B:HunterSupplies()
  if self.db.supplyHunter~=true or not self.ReadinessClass or self:ReadinessClass()~="HUNTER" then return {} end
  local entries,custom={},{}
  -- An item the player tracks by hand keeps its own row and warning level.
  for _,id in ipairs(self.db.supplyCustom or {}) do custom[id]=true end
  local function named(id)
    local name=A.Call(C_Item and C_Item.GetItemNameByID,id)
    if A.Text(name) then return name end
    self:RequestItemData(id)
    return "Item "..id
  end
  local ammo=self:EquippedAmmo()
  if ammo and not custom[ammo] then
    entries[#entries+1]={key="auto:ammo",name=named(ammo),kind="auto",plain=true,ids={ammo},effects={},icon=self:IconFor(ammo),
      minimum=200,want=1000,detail="Follows the ammo you have equipped."}
  end
  local ids,pinned,unreadable=self:PetFoodSupply()
  if ids and not (pinned and custom[pinned]) then
    local shown=pinned or ids[1]
    entries[#entries+1]={key="auto:petfood",name=pinned and named(pinned) or L("Pet food"),kind="auto",plain=true,ids=ids,effects={},
      icon=shown and self:IconFor(shown) or A.Call(C_Spell and C_Spell.GetSpellTexture,6991),unreadable=unreadable,
      minimum=5,want=20,detail="Counts the food BuffTap can feed your current pet."}
  end
  return entries
end

-- Demon and stone reminders pause without a Soul Shard, so warn before that.
local SOUL_SHARD=6265
function B:WarlockSupplies()
  if self.db.supplyShards~=true or not self.ReadinessClass or self:ReadinessClass()~="WARLOCK" then return {} end
  for _,id in ipairs(self.db.supplyCustom or {}) do if id==SOUL_SHARD then return {} end end
  local name=A.Call(C_Item and C_Item.GetItemNameByID,SOUL_SHARD)
  if not A.Text(name) then self:RequestItemData(SOUL_SHARD); name="Item "..SOUL_SHARD end
  return {{key="auto:shards",name=name,kind="auto",plain=true,ids={SOUL_SHARD},effects={},icon=self:IconFor(SOUL_SHARD),
    minimum=3,want=10,switch="shards",detail="Counts the Soul Shards you carry. Most demon and stone reminders pause at zero."}}
end

function B:PetSupplyChanged()
  if not enabled(self) or self.db.supplyHunter~=true then return end
  self:InvalidateSupplies(false)
  if A.Combat() then return end
  self:StartTimer("supplies-update",0.25,function()
    B:SyncSupplies()
    if B.options and B.options:IsShown() and not A.Combat() then B:UpdateSupplyOptions() end
  end)
end

function B:SupplyDefinitions()
  if not self:ModuleOn("supplies") then return {} end
  local entries,seen={},{}
  if self.BeginItemSetupPass then self:BeginItemSetupPass() end
  local ok,err=pcall(function()
  if self:Preference("weaponReminder") and (self:WeaponReminderClass()=="ROGUE" or self:ItemImbueClass(self:WeaponReminderClass())) then
    for _,hand in ipairs({"main","off"}) do
      local active=hand=="main" and self:Preference("weaponMainHand") or hand=="off" and self:Preference("weaponOffHand")
      if self:ItemImbueClass(self:WeaponReminderClass()) and hand=="off" then active=false end
      local choice=active and self:WeaponPreference(hand)
      local slot=hand=="main" and 16 or 17
      -- Use equipment identity only; stock checks need no enchant/aura scans.
      local weapon=self:EquippedBuffWeapon(slot)==true
      if choice and weapon and (not self:ItemImbueClass(choice.class) or self:CoatingWeaponMatches(slot,choice)==true) and not seen[choice.key] then
        local ids,effects={},{}; for _,pair in ipairs(choice.items) do ids[#ids+1]=pair[1]; effects[pair[1]]=pair[2] end
        entries[#entries+1]={key=(self:ItemImbueClass(choice.class) and "imbue:" or "poison:")..choice.key,name=choice.name,kind=self:ItemImbueClass(choice.class) and "imbue" or "poison",ids=ids,effects=effects,
          icon=(self:ItemImbueClass(choice.class) and (A.Call(C_Spell and C_Spell.GetSpellTexture,choice.ranks[1]) or self:WeaponChoiceIcon(choice))) or "Interface\\Icons\\Ability_Poisons",detail=choice.class=="WARLOCK" and "Selected Warlock stone stock for the compatible main-hand weapon." or choice.class=="MAGE" and "Selected Mage scroll stock for the compatible main-hand weapon." or "Usable ranks combined; the same poison selected for both hands is counted once."}
        seen[choice.key]=true
      end
    end
  end
  if self:Preference("weaponReminder") then
    for _,hand in ipairs({"main","off"}) do
      local choice=self:CoatingPreference(hand)
      local slot=hand=="main" and 16 or 17
      local active=self:Preference(hand=="main" and "weaponMainHand" or "weaponOffHand")~=false
      if active and choice and self:CoatingWeaponMatches(slot,choice)==true and not seen[choice.key] then
        local ids,effects={},{}
        for _,pair in ipairs(choice.items) do ids[#ids+1]=pair[1]; effects[pair[1]]=pair[2] end
        entries[#entries+1]={key="coating:"..choice.key,name=choice.name,kind="coating",ids=ids,effects=effects,uses=choice.uses,icon=self:WeaponChoiceIcon(choice),
          detail="Remaining applications; shared hand choices count once. Compatible carried ranks are combined."}
        seen[choice.key]=true
      end
    end
  end
  for _,family in ipairs(self.ConsumableFamilies or {}) do
    if not family.multi and self:ConsumableFamilyEnabled(family) then
      local chosen=self:ConsumableChoiceID(family)
      if chosen or not family.explicitChoice then
        local ids,effects={},{}; local name=family.name; local icon
        for _,item in ipairs(family.items or {}) do
          if not item.equippedSlot and ((chosen and chosen==item.id) or (not chosen and self:ConsumableAutoTypeMatches(family,item))) then
            ids[#ids+1]=item.id
            effects[item.id]=item.useSpell
            if chosen then name=item.name or name; icon=item.icon end
          end
        end
        if #ids>0 then
          local info=self:ConsumableItemInfo(chosen or ids[1])
          if info and info.texture then icon=info.texture end
          if chosen and info and info.loaded then name=info.name end
          entries[#entries+1]={key="consumable:"..family.key,name=name,kind="consumable",family=family,
            ids=ids,effects=effects,icon=icon or self:IconFor(chosen or ids[1],nil,family.icon),
            detail=family.parent and "Each ticked elixir is tracked on its own." or chosen and "Only your selected item counts. Its preference stays saved when out of stock." or
              "Auto: usable supported items in this family are combined. Explicit choices count only the chosen item."}
        end
      end
    end
  end
  for i,entry in ipairs(self:ReagentSupplies()) do table.insert(entries,i,entry) end
  for i,entry in ipairs(self:HunterSupplies()) do table.insert(entries,i,entry) end
  for i,entry in ipairs(self:WarlockSupplies()) do table.insert(entries,i,entry) end
  for _,id in ipairs(self.db.supplyCustom or {}) do
    if not seen["custom:"..id] then
      seen["custom:"..id]=true
      local name=A.Call(C_Item and C_Item.GetItemNameByID,id)
      local icon=self:IconFor(id)
      if not A.Text(name) then self:RequestItemData(id) end
      -- Your own items go first, so a newly added one is always in view.
      table.insert(entries,1,{key="custom:"..id,name=A.Text(name) and name or ("Item "..id),kind="custom",ids={id},effects={},
        icon=icon,itemID=id,detail="Your own tracked item. Stock warning only; BuffTap never uses it."})
    end
  end
  end)
  if self.EndItemSetupPass then self:EndItemSetupPass() end
  if not ok then error(err,0) end
  return entries
end

-- Any item the player chooses to watch (crafting materials, reagents, ammo...). Stock warning only.
function B:SupplyItemID(text)
  if A.Number(text) then return math.floor(text) end
  if not A.Text(text) then return nil end
  text=text:gsub("^%s+",""):gsub("%s+$","")
  local id=tonumber(text:match("item:(%d+)") or text:match("^(%d+)$"))
  if id then return id end
  if text=="" then return nil end
  local getInfo=(C_Item and C_Item.GetItemInfo) or GetItemInfo
  local ok,_,link=pcall(getInfo or error,text)
  if not ok then return nil end
  return A.Text(link) and tonumber(link:match("item:(%d+)")) or nil
end

function B:AddSupplyItem(text)
  local id=self:SupplyItemID(text)
  if not id then return false,L("Item not found. Shift-click or drag it from your bags.") end
  local list=self.db.supplyCustom
  for _,existing in ipairs(list) do if existing==id then return false,L("Already tracked.") end end
  list[#list+1]=id
  self.db.supplySettings["custom:"..id]=nil
  self:InitSupplies(); self:InvalidateSupplies(true)
  return true
end

function B:RemoveSupplyItem(id)
  local list=self.db.supplyCustom or {}
  for i=#list,1,-1 do if list[i]==id then table.remove(list,i) end end
  self.db.supplySettings["custom:"..id]=nil
  self:InvalidateSupplies(true)
end

function B:SupplyCount(itemID,uses)
  self.supplyCounts=self.supplyCounts or {}
  local cacheKey=uses and "uses:"..itemID or itemID
  local cached=self.supplyCounts[cacheKey]
  if cached~=nil then return cached~=false and cached or nil end
  local count
  local cache=self.consumableCache
  if not uses and cache and not self.consumableDirty and cache.counts then count=cache.counts[itemID] end
  if not A.Number(count) then count=A.Call(C_Item and C_Item.GetItemCount,itemID,false,uses==true,false,false) end
  if not A.Number(count) or count<0 then self.supplyCounts[cacheKey]=false; return nil end
  count=math.floor(count)
  self.supplyCounts[cacheKey]=count
  return count
end

function B:SupplyEntryState(entry)
  entry.count=0; entry.carried=0
  local unknown,unknownCount=entry.unreadable==true,entry.unreadable==true
  if not self.supplyInventoryReady then entry.state="loading"; entry.count=nil; entry.carried=nil; return end
  for _,itemID in ipairs(entry.ids) do
    local count=self:SupplyCount(itemID,entry.uses)
    if count==nil then unknown=true; unknownCount=true
    else
      entry.carried=entry.carried+count
      if entry.kind=="custom" or entry.plain then entry.count=entry.count+count
      elseif count>0 then
        local info=self:ConsumableItemInfo(itemID)
        local usable=self:ItemUsable(itemID)
        if not info or not info.loaded or not A.Number(info.spellID) then
          unknown=true; self:RequestItemData(itemID)
        elseif info.spellID~=entry.effects[itemID] then entry.mappingMismatch=true
        elseif usable==true then
          local level=A.Call(UnitLevel,"player")
          if not A.Number(info.minLevel) or not A.Number(level) then unknown=true
          elseif level>=info.minLevel then entry.count=entry.count+count end
        elseif usable~=false then unknown=true end
        if info and info.texture then entry.icon=info.texture end
        if #entry.ids==1 and info and info.loaded then entry.name=info.name end
      end
    end
  end
  -- Reagent Economy pays for this one, so an empty bag is fine.
  if entry.waived then
    entry.state="waived"; entry.shortfall=0
    if unknown then entry.count=nil; entry.carried=nil end
    return
  end
  -- Partial or restricted results cannot certify an empty or low inventory.
  if unknown then entry.state="unknown"; entry.count=nil; if unknownCount then entry.carried=nil end; return end
  if entry.carried==0 then entry.state="empty"
  elseif entry.count==0 then entry.state="unusable"
  elseif entry.count<entry.settings.minimum then entry.state="low"
  else entry.state="ok" end
  entry.shortfall=math.max(0,entry.settings.target-entry.count)
end

function B:SupplyWarningText(entry)
  if entry.state=="unusable" then return L("%s: %d carried, none usable",L(entry.name),entry.carried) end
  local stock=tostring(entry.count).."/"..entry.settings.target
  return L(entry.name)..": "..(entry.uses and L("%s uses",stock) or stock)
end

-- The Supplies list is always shown, even with warnings off, so tracked items can be seen and removed.
function B:SupplyDisplayEntries()
  if not self:ModuleOn("supplies") then return {} end
  if enabled(self) then return self:SyncSupplies() end
  if not (self.db and self.db.enabled) then return {} end
  local slots=A.Call(C_Container and C_Container.GetContainerNumSlots,0)
  local ready=self.supplyInventoryReady
  self.supplyInventoryReady=A.Number(slots) and slots>0
  local entries=self:SupplyDefinitions()
  for _,entry in ipairs(entries) do entry.settings=self:SupplySettings(entry); self:SupplyEntryState(entry) end
  self.supplyInventoryReady=ready
  return entries
end

function B:SupplySnoozed()
  return self.supplySnoozeUntil and self.supplySnoozeUntil>GetTime()
end

function B:SyncSupplies(silent)
  if not enabled(self) then
    if self.supplyBadge then self.supplyBadge:Hide() end
    return {}
  end
  if A.Combat() then self.supplyDirty=true; return self.supplyEntries or {} end
  if not self.supplyDirty and self.supplyEntries then self:UpdateSupplyBadge(); return self.supplyEntries end
  local entries=self:SupplyDefinitions()
  self.supplyTrackedIDs={}
  for _,entry in ipairs(entries) do for _,id in ipairs(entry.ids) do self.supplyTrackedIDs[id]=true end end
  local warnings,newWarnings,retained={},{},{}
  self.supplyEpisodes=self.supplyEpisodes or {}
  for _,entry in ipairs(entries) do
    entry.settings=self:SupplySettings(entry)
    self:SupplyEntryState(entry)
    local low=entry.state=="empty" or entry.state=="unusable" or entry.state=="low"
    if entry.settings.enabled and low then
      warnings[#warnings+1]=entry
      retained[entry.key]=self.supplyEpisodes[entry.key] or false
      local supplyPause=self.ReminderPauseReason and self:ReminderPauseReason()
      if supplyPause=="resting" then supplyPause=nil end
      if not retained[entry.key] and not self:SupplySnoozed() and not supplyPause then
        newWarnings[#newWarnings+1]=entry
        retained[entry.key]=true
      end
    elseif entry.settings.enabled and (entry.state=="loading" or entry.state=="unknown") then
      retained[entry.key]=self.supplyEpisodes[entry.key]
    end
  end
  -- A weapon change can temporarily remove a tracked coating from the list.
  -- Recheck the stock before retaining an already announced episode.
  local absent={}
  local function remember(old)
    if self.supplyEpisodes[old.key] and retained[old.key]==nil and
       (old.kind=="coating" or old.kind=="poison" or old.kind=="imbue") then
      local settings=self.db.supplySettings and self.db.supplySettings[old.key]
      if settings and settings.enabled then
        old.settings=settings
        self:SupplyEntryState(old)
        if old.state=="low" or old.state=="empty" or old.state=="unusable" then
          retained[old.key]=true; absent[old.key]=old
          for _,id in ipairs(old.ids) do self.supplyTrackedIDs[id]=true end
        end
      end
    end
  end
  for _,old in ipairs(self.supplyEntries or {}) do remember(old) end
  for _,old in pairs(self.absentSupplyRows or {}) do remember(old) end
  self.absentSupplyRows=next(absent) and absent or nil
  self.supplyEpisodes=retained; self.supplyEntries=entries; self.supplyWarnings=warnings; self.supplyDirty=false
  if #newWarnings>0 and not silent then
    if self.db.suppliesChat then
      local parts={}; for _,entry in ipairs(newWarnings) do parts[#parts+1]=self:SupplyWarningText(entry) end
      self.Print(self:Text("Low supplies: %s",table.concat(parts,"; ")))
    end
    if self.db.suppliesSound then self:PlayAlert("supply") end
  end
  self:UpdateSupplyBadge()
  return entries
end

-- Supplies reminder: a companion icon styled like the buff reminder, moved and customized on its own.
-- By default it shows while resting (city or inn), where you can restock, and elsewhere for items marked Everywhere.
local SUPPLY_COLORS={gold=true,cyan=true,green=true,red=true,white=true}
local SUPPLY_OUTLINES={none=true,outline=true,thick=true}
local SUPPLY_STYLES={none=true,soft=true,pulse=true,pixel=true,autocast=true,proc=true,shine=true,ripple=true,bounce=true,orbit=true}
local SUPPLY_SPEEDS={slow=true,normal=true,fast=true}
function B:NormalizeSupplyReminder()
  local d=self.db
  if type(d.supplyReminder)~="boolean" then d.supplyReminder=true end
  if type(d.supplyAnywhere)~="boolean" then d.supplyAnywhere=false end
  if type(d.supplyShowName)~="boolean" then d.supplyShowName=true end
  if type(d.supplyShowCount)~="boolean" then d.supplyShowCount=true end
  d.supplySize=A.Number(d.supplySize) and math.max(24,math.min(96,math.floor(d.supplySize))) or 40
  d.supplyOpacity=A.Number(d.supplyOpacity) and math.max(.25,math.min(1,d.supplyOpacity)) or 1
  d.supplyTextSize=A.Number(d.supplyTextSize) and (d.supplyTextSize==0 and 0 or math.max(8,math.min(20,math.floor(d.supplyTextSize)))) or 0
  d.supplyTextGap=A.Number(d.supplyTextGap) and math.max(0,math.min(20,math.floor(d.supplyTextGap))) or 4
  d.supplyTextFont=self.NormalizeTextFontKey and self:NormalizeTextFontKey(d.supplyTextFont) or d.supplyTextFont or "default"
  if not SUPPLY_COLORS[d.supplyTextColor] then d.supplyTextColor="white" end
  if d.supplyTextOutline=="default" and self.GameTextOutline then d.supplyTextOutline=self:GameTextOutline() end
  if not SUPPLY_OUTLINES[d.supplyTextOutline] then d.supplyTextOutline="outline" end
  if not SUPPLY_STYLES[d.supplyEffectStyle] then d.supplyEffectStyle="soft" end
  if not SUPPLY_COLORS[d.supplyEffectColor] then d.supplyEffectColor="gold" end
  if not SUPPLY_SPEEDS[d.supplyEffectSpeed] then d.supplyEffectSpeed="normal" end
  if d.supplyIconStyle~="modern" then d.supplyIconStyle="classic" end
  if not A.Number(d.supplyX) or not A.Number(d.supplyY) then
    local defaults=self.ReminderDefaultPositions and self:ReminderDefaultPositions()
    d.supplyX=defaults and defaults.supplyX or (A.Number(d.x) and d.x or 0)+(A.Number(d.size) and d.size or 48)/2+44
    d.supplyY=defaults and defaults.supplyY or (A.Number(d.y) and d.y or 0)
  end
  d.supplyX=math.max(-4000,math.min(4000,d.supplyX)); d.supplyY=math.max(-4000,math.min(4000,d.supplyY))
end

-- Warnings the reminder icon may show here: all of them while resting or with
-- Outside towns on, otherwise only the items marked Everywhere.
function B:SupplyVisibleWarnings()
  local warnings=self.supplyWarnings or {}
  if self.db.supplyAnywhere or A.Call(IsResting)==true then return warnings end
  local visible={}
  for _,entry in ipairs(warnings) do
    if entry.settings and entry.settings.anywhere==true then visible[#visible+1]=entry end
  end
  return visible
end

function B:SupplyLabelText(preview,iconOnly,warnings)
  local d=self.db; local visible=warnings or self:SupplyVisibleWarnings(); local first=preview or visible[1]
  if not first then return "" end
  local lines={}
  if d.supplyShowName then lines[#lines+1]=L(first.name or "") end
  if d.supplyShowCount then
    local count=first.count~=nil and tostring(first.count) or "?"
    local want=first.settings and first.settings.target
    if iconOnly and d.supplyTextColor=="white" and first.count~=nil then
      count=(first.count==0 and "|cffff9975" or "|cffffcf77")..count.."|r"
    end
    lines[#lines+1]=want and (count.." / "..want) or count
  end
  local more=#visible-1
  if not iconOnly and not preview and more>0 then lines[#lines+1]="+"..more end
  return table.concat(lines,"\n")
end

function B:PaintSupplyLabel(f,sample,warnings)
  local d=self.db
  local label=self:SupplyLabelText(sample,true,warnings)
  self:FinishHelperIcon(f,label,d.supplyTextGap)
  local extra=warnings and #warnings-1 or 0
  if extra>0 and not f.extraCount then
    local count=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    count:SetPoint("CENTER",f,"TOPRIGHT",-2,-3); count:SetTextColor(1,.84,.54)
    local plate=f:CreateTexture(nil,"OVERLAY",nil,-1)
    plate:SetPoint("TOPLEFT",count,"TOPLEFT",-3,2); plate:SetPoint("BOTTOMRIGHT",count,"BOTTOMRIGHT",3,-2)
    plate:SetColorTexture(.04,.06,.09,.96)
    f.extraCount=count; f.extraPlate=plate
  end
  if f.extraCount then
    if extra>0 then f.extraCount:SetText("+"..extra) end
    f.extraCount:SetShown(extra>0); f.extraPlate:SetShown(extra>0)
  end
end

function B:CreateSupplyBadge()
  if self.supplyBadge or A.Combat() then return end
  local f=CreateFrame("Button","BuffTapSupplyReminder",UIParent,"BackdropTemplate")
  self.supplyBadge=f
  f:SetSize(40,40); self:SetGameplayLayer(f,"supply"); f:SetClampedToScreen(true); f:SetMovable(true)
  f:RegisterForDrag("LeftButton"); f:RegisterForClicks("LeftButtonUp","RightButtonUp")
  f.icon=f:CreateTexture(nil,"ARTWORK"); f.art=f.icon
  f.glow=f:CreateTexture(nil,"OVERLAY"); f.glow:SetAllPoints(); f.glow:SetTexture("Interface\\Buttons\\CheckButtonHilight"); f.glow:SetBlendMode("ADD")
  -- Same pulse as the camping reminder, so the Pulse effect animates on the live icon too.
  if type(f.glow.CreateAnimationGroup)=="function" then
    local ag=f.glow:CreateAnimationGroup()
    if ag then
      local first=ag:CreateAnimation("Alpha"); first:SetFromAlpha(1); first:SetToAlpha(.45); first:SetDuration(.7); first:SetOrder(1)
      local second=ag:CreateAnimation("Alpha"); second:SetFromAlpha(.45); second:SetToAlpha(1); second:SetDuration(.7); second:SetOrder(2)
      ag:SetLooping("REPEAT"); f.pulseAnimation=ag
    end
  end
  f.time=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); f.count=f.time
  f:SetScript("OnHide",function(s) if B.StopIconEffect then B:StopIconEffect(s) end end)
  f:SetScript("OnDragStart",function(s) if not A.Combat() and not B:CardsOn() then s.dragged=true; s.dragging=true; s:StartMoving() end end)
  f:SetScript("OnDragStop",function(s)
    if not s.dragging then return end
    s:StopMovingOrSizing(); s.dragging=nil
    local x,y=s:GetCenter(); local px,py=UIParent:GetCenter()
    if A.Number(x) and A.Number(y) and A.Number(px) and A.Number(py) then B.db.supplyX=x-px; B.db.supplyY=y-py end
    B:UpdateSupplyBadge()
  end)
  f:SetScript("OnClick",function(s,button)
    if s.dragged then s.dragged=nil; return end
    if A.Combat() then return end
    if button=="RightButton" then B:SnoozeSupplies() else B:ShowSuppliesOptions() end
  end)
  f:SetScript("OnEnter",function(s)
    if A.Combat() or not GameTooltip then return end
    GameTooltip:SetOwner(s,"ANCHOR_RIGHT"); GameTooltip:SetText(L("Low supplies"),1,0.82,0.1)
    for _,entry in ipairs(B:SupplyVisibleWarnings()) do GameTooltip:AddLine(B:SupplyWarningText(entry),1,0.8,0.4,true) end
    GameTooltip:AddLine(L(B:CardsOn() and "Left-click: Supplies options. Right-click: snooze for 10 minutes." or "Left-click: Supplies options. Right-click: snooze for 10 minutes. Drag to move."),0.8,0.8,0.8,true)
    GameTooltip:Show()
  end)
  f:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  f:Hide()
end

function B:StyleSupplyLabel(fs,frame)
  local d=self.db
  self.supplyTextSettings=self.supplyTextSettings or {}
  local t=self.supplyTextSettings
  t.labelFont=d.supplyTextFont; t.labelColor=d.supplyTextColor; t.labelOutline=d.supplyTextOutline; t.labelSize=d.supplyTextSize
  if self.ApplyLabelStyle then self:ApplyLabelStyle(fs,t,"GameFontHighlightSmall") end
  fs:ClearAllPoints(); fs:SetPoint("TOP",frame,"BOTTOM",0,-d.supplyTextGap)
  fs:SetWidth(180); fs:SetJustifyH("CENTER"); fs:SetWordWrap(true)
end

function B:StyleSupplyBadge(f)
  self:SetGameplayLayer(f,"supply")
  local d=self.db
  -- Its own frame style, text and glow, set under Customization > Supplies.
  local style=d.supplyIconStyle=="modern" and "modern" or "classic"
  f.icon:ClearAllPoints()
  -- Use the same art bounds and shared border/glow styling as Buff and previews.
  f:SetBackdrop(nil); f.icon:SetAllPoints(f)
  if self.ApplyIconStyle then self:ApplyIconStyle(f,f.icon,style) end
  self:StyleSupplyLabel(f.time,f)
end

function B:SupplyPreviewing()
  return self.supplyPreviewUntil and self.supplyPreviewUntil>GetTime() or false
end

function B:UpdateSupplyBadge()
  if not self:ModuleOn("supplies") then return end
  if not self.db then return end
  self:NormalizeSupplyReminder()
  local d=self.db
  local f=self.supplyBadge
  if f and f.dragging then return end
  local warnings=self:SupplyVisibleWarnings()
  local preview=not A.Combat() and self:SupplyPreviewing()
  -- Mounted or stealthed pauses still hide it; the resting pause does not, since towns are where it belongs.
  local pause=self.ReminderPauseReason and self:ReminderPauseReason()
  if pause=="resting" then pause=nil end
  local show=preview or (enabled(self) and d.supplyReminder and not pause and not A.Combat() and not self:SupplySnoozed() and
    A.Call(UnitIsDeadOrGhost,"player")==false and #warnings>0)
  if not show then if f then f:Hide() end; return end
  self:CreateSupplyBadge(); f=self.supplyBadge
  if not f then return end
  local sample=not warnings[1] and {name=L("Your item"),count=2,settings={target=8},icon="Interface\\Icons\\INV_Crate_01"} or nil
  self:StyleSupplyBadge(f)
  f:ClearAllPoints(); f:SetPoint("CENTER",UIParent,"CENTER",d.supplyX,d.supplyY)
  f:SetSize(d.supplySize,d.supplySize); f:SetAlpha(d.supplyOpacity)
  f.icon:SetTexture((warnings[1] and warnings[1].icon) or (sample and sample.icon) or B.QuestionIcon)
  self:PaintSupplyLabel(f,sample,warnings)
  if self.ApplyIconEffect then
    self.supplyEffectSettings=self.supplyEffectSettings or {}
    local e=self.supplyEffectSettings; e.effectStyle=d.supplyEffectStyle; e.effectColor=d.supplyEffectColor; e.effectSpeed=d.supplyEffectSpeed
    self:ApplyIconEffect(f,true,e)
  end
  f:Show()
end

function B:SnoozeSupplies()
  if A.Combat() or not enabled(self) then return end
  self.supplySnoozeUntil=GetTime()+600; self:UpdateSupplyBadge()
  self:StartTimer("supplies-snooze",600,function()
    B.supplySnoozeUntil=nil; B:InvalidateSupplies(false); B:SyncSupplies()
  end)
  if self.options and self.options:IsShown() then self:UpdateSupplyOptions() end
end

function B:RestoreSupplies()
  self.supplySnoozeUntil=nil; self:CancelTimer("supplies-snooze")
  self:InvalidateSupplies(false); self:SyncSupplies()
  if self.options and self.options:IsShown() and not A.Combat() then self:UpdateSupplyOptions() end
end

function B:ReportSupplies()
  if not self:ModuleOn("supplies") then return self:FeatureOffMessage() end
  if not enabled(self) then self.Print(self:Text("Enable supply warnings on the Supplies page first.")); return end
  if A.Combat() then self.supplyReadyCheckAt=GetTime(); return end
  if not self.supplyInventoryReady and not self.supplySettling then self:SettleSupplyInventory() end
  self:InvalidateSupplies(true)
  local entries=self:SyncSupplies(true); local parts={}; local unknown=false; local tracked=0
  for _,entry in ipairs(entries) do
    if entry.settings.enabled then
      tracked=tracked+1
      if entry.state=="loading" or entry.state=="unknown" then unknown=true
      elseif entry.state~="ok" and entry.state~="waived" then parts[#parts+1]=self:SupplyWarningText(entry) end
    end
  end
  if #parts>0 then self.Print(self:Text("Supply check: %s",table.concat(parts,"; ")..(unknown and self:Text("; other stock is not readable yet") or "")))
  elseif unknown then self.Print(self:Text("Supply check: inventory is not ready or readable yet."))
  elseif tracked==0 then self.Print(self:Text("Supply check: no enabled poisons or buff consumables selected."))
  else self.Print(self:Text("Supply check: tracked supplies meet their warning minimums.")) end
end

local reagentEvents={PLAYER_TALENT_UPDATE=true,TRAIT_CONFIG_UPDATED=true,ACTIVE_TALENT_GROUP_CHANGED=true,PLAYER_SPECIALIZATION_CHANGED=true}
function B:SuppliesEvent(event,itemID)
  if not self:ModuleOn("supplies") then return false end
  if event=="READY_CHECK" then
    local supplyPause=self.ReminderPauseReason and self:ReminderPauseReason()
    if supplyPause=="resting" then supplyPause=nil end
    if enabled(self) and self.db.suppliesReadyCheck and not supplyPause then self:ReportSupplies() end
    return true
  end
  if event=="SPELLS_CHANGED" or event=="PLAYER_LOGIN" or event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" then
    self.reagentRetries=nil
    self:CancelTimer("supplies-reagents")
  elseif reagentEvents[event] then
    local playerSpec=event~="PLAYER_SPECIALIZATION_CHANGED" or itemID==nil or (A.Text(itemID) and itemID=="player")
    if playerSpec and self.db.enabled and self.db.supplyReagents==true and self:HasClassReagents() then
      self.reagentRetries=nil
      self:CancelTimer("supplies-reagents")
      self:InvalidateSupplies(false)
      if enabled(self) or self.options and self.options:IsShown() then queueSupplyUpdate(self) end
    end
    if event=="TRAIT_CONFIG_UPDATED" then return true end
  elseif event=="PLAYER_REGEN_DISABLED" then
    self:CancelTimer("supplies-reagents")
  end
  if not enabled(self) then
    -- Warnings off: no alert work, but keep the visible Supplies list's counts fresh.
    if event=="BAG_UPDATE_DELAYED" or event=="ITEM_DATA_LOAD_RESULT" or event=="PLAYER_EQUIPMENT_CHANGED" or event=="SPELLS_CHANGED" then
      self:InvalidateSupplies(true)
      if not A.Combat() and self.options and self.options:IsShown() then
        self:StartTimer("supplies-update",0.25,function() if B.options and B.options:IsShown() and not A.Combat() then B:UpdateSupplyOptions() end end)
      end
    end
    return false
  end
  if event=="ITEM_DATA_LOAD_RESULT" and not (A.Number(itemID) and self.supplyTrackedIDs and self.supplyTrackedIDs[itemID]) then return false end
  if event=="PLAYER_REGEN_DISABLED" then
    self:CancelTimer("supplies-update"); if self.supplyBadge then if self.supplyBadge.dragging then self.supplyBadge:StopMovingOrSizing(); self.supplyBadge.dragging=nil end; self.supplyBadge:Hide() end
    return false
  elseif event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_LOGIN" then
    self:InvalidateSupplies(true); self:SettleSupplyInventory(); return false
  elseif event=="PLAYER_REGEN_ENABLED" then
    self:InvalidateSupplies(true)
    local pending=self.supplyReadyCheckAt; self.supplyReadyCheckAt=nil
    local supplyPause=self.ReminderPauseReason and self:ReminderPauseReason()
    if supplyPause=="resting" then supplyPause=nil end
    if pending and GetTime()-pending<=30 and not supplyPause then self:ReportSupplies() else self:SyncSupplies() end
    return false
  end
  local inventory=event=="BAG_UPDATE_DELAYED" or event=="ITEM_DATA_LOAD_RESULT"
  if inventory or event=="SPELLS_CHANGED" or event=="PLAYER_LEVEL_UP" or event=="PLAYER_EQUIPMENT_CHANGED" or event=="PLAYER_ALIVE" then
    self:InvalidateSupplies(inventory or event=="PLAYER_LEVEL_UP")
    if event=="BAG_UPDATE_DELAYED" and not self.supplyInventoryReady and not self.supplySettling then self:SettleSupplyInventory() end
    queueSupplyUpdate(self)
  elseif event=="PLAYER_DEAD" or event=="PLAYER_UPDATE_RESTING" then self:UpdateSupplyBadge() end
  return false
end
