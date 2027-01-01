-- This Source Code Form is subject to the terms of the Mozilla Public
-- License, v. 2.0. If a copy of the MPL was not distributed with this
-- file, You can obtain one at https://mozilla.org/MPL/2.0/.

local _,B=...
local A=B.API
-- Player-facing text is translated; diagnostics and reports keep English.
local function say(self,localized,key,...)
  if localized then return self:Text(key,...) end
  if select("#",...)>0 then return string.format(key,...) end
  return key
end

local HANDS={
  {slot=16,key="main",label="Main hand"},
  {slot=17,key="off",label="Off hand"},
}

local function playerClass()
  local ok,_,class=pcall(UnitClass,"player")
  return ok and A.Text(class) and class or nil
end

local function equippedWeapon(slot)
  local itemID=A.Call(GetInventoryItemID,"player",slot)
  if itemID==nil or itemID==0 then return false end
  if not A.Number(itemID) then return nil,"equipped item unreadable" end
  local getInfo=(C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  if type(getInfo)~="function" then return nil,"item class API unavailable" end
  local ok,_,_,_,equipLoc,_,classID,subclassID=pcall(getInfo,itemID)
  if not ok or not A.Public(equipLoc) or not A.Public(classID) then return nil,"item class unreadable" end
  if not A.Public(subclassID) then return nil,"weapon subclass unreadable" end
  if subclassID==20 then return false end -- fishing poles are not combat weapons
  if A.Number(classID) then return classID==2 end
  if A.Text(equipLoc) then
    return equipLoc=="INVTYPE_WEAPON" or equipLoc=="INVTYPE_2HWEAPON"
      or equipLoc=="INVTYPE_WEAPONMAINHAND" or equipLoc=="INVTYPE_WEAPONOFFHAND"
  end
  return nil,"item class unavailable"
end

function B:EquippedBuffWeapon(slot) return equippedWeapon(slot) end

local function paperDollEnchant(slot)
  local fn=C_PaperDollInfo and C_PaperDollInfo.GetTemporaryEnchantmentInfo
  if type(fn)~="function" then return nil,"temporary enchant API unavailable" end
  local ok,info=pcall(fn,slot)
  if not ok or not A.Public(info) then return nil,"temporary enchant unreadable" end
  if info==nil then return {known=true,hasEnchant=false} end
  if type(info)~="table" then return nil,"unexpected temporary enchant data" end
  local id,remaining,charges,hasExpiration=info.enchantID,info.remainingTimeMs,info.chargesRemaining,info.hasExpirationTime
  if not A.Public(id) or not A.Public(remaining) or not A.Public(charges) or not A.Public(hasExpiration) then
    return nil,"restricted temporary enchant data"
  end
  local active=true
  if hasExpiration==true and A.Number(remaining) and remaining<=0 then active=false end
  return {known=true,hasEnchant=active,enchantID=A.Number(id) and id or nil,
    remaining=A.Number(remaining) and math.max(0,remaining/1000) or nil,
    charges=A.Number(charges) and charges or nil}
end

-- Generated facts from Forever client DB2 exports; independent of reference addon code.
B.WeaponChoices={
  {key="windfury",class="SHAMAN",name="Windfury Weapon",ranks={16362,10486,8235,8232},enchants={283,284,525,1669},items={}},
  {key="flametongue",class="SHAMAN",name="Flametongue Weapon",ranks={16342,16341,16339,8030,8027,8024},enchants={4,5,3,1665,1666,523},items={}},
  {key="frostbrand",class="SHAMAN",name="Frostbrand Weapon",ranks={16356,16355,10456,8038,8033},enchants={12,2,524,1668,1667},items={}},
  {key="rockbiter",class="SHAMAN",name="Rockbiter Weapon",ranks={16316,16315,16314,10399,8019,8018,8017},enchants={6,29,1,503,683,1663,1664},items={}},
  {key="instant-poison",class="ROGUE",name="Instant Poison",ranks={11340,11339,11338,8688,8686,8679},enchants={325,323,324,625,623,624},items={{8928,11340},{8927,11339},{8926,11338},{6950,8688},{6949,8686},{6947,8679}}},
  {key="deadly-poison",class="ROGUE",name="Deadly Poison",ranks={25351,11356,11355,2824,2823},enchants={7,8,627,626,2630},items={{20844,25351},{8985,11356},{8984,11355},{2893,2824},{2892,2823}}},
  {key="crippling-poison",class="ROGUE",name="Crippling Poison",ranks={11202,3408},enchants={603,22},items={{3776,11202},{3775,3408}}},
  {key="mind-poison",class="ROGUE",name="Mind-numbing Poison",ranks={11399,8693,5761},enchants={35,23,643},items={{9186,11399},{6951,8693},{5237,5761}}},
  {key="wound-poison",class="ROGUE",name="Wound Poison",ranks={13227,13226,13225,13219},enchants={704,705,706,703},items={{10922,13227},{10921,13226},{10920,13225},{10918,13219}}},
  -- These four go where oils and stones go (spell effect 54). The poisons above are imbues (effect 360).
  {key="atrophic-poison",class="ROGUE",coating=true,name="Atrophic Poison",ranks={439465},enchants={7256},items={{217347,439465}}},
  {key="numbing-poison",class="ROGUE",coating=true,name="Numbing Poison",ranks={439464},enchants={7255},items={{217346,439464}}},
  {key="sebacious-poison",class="ROGUE",coating=true,name="Sebacious Poison",ranks={439462},enchants={7254},items={{217345,439462}}},
  {key="occult-poison",class="ROGUE",coating=true,name="Occult Poison",ranks={1214171,458821},enchants={7651,7542},items={{234444,1214171},{226374,458821}}},
}

-- Verified Mage scrolls: research/mage-and-coating-review-1.7.0/mage-scroll-candidates.json.
-- Spellbreak is intentionally excluded because its live tooltip mapping is ambiguous.
for _,choice in ipairs({
  {key="mage-imbue-lesser-flame",class="MAGE",name="Scroll of Imbue Lesser Flame",ranks={1295720},enchants={8700},items={{274947,1295720}},subclasses=1024,invTypes=0},
  {key="mage-imbue-chillknife",class="MAGE",name="Scroll of Imbue Chillknife",ranks={1296225},enchants={8698},items={{275067,1296225}},subclasses=32768,invTypes=0},
  {key="mage-imbue-frost",class="MAGE",name="Scroll of Imbue Frost",ranks={1302283},enchants={8709},items={{277485,1302283}},subclasses=1024,invTypes=0},
  {key="mage-imbue-striking",class="MAGE",name="Scroll of Imbue Striking",ranks={1302217},enchants={8708},items={{277486,1302217}},subclasses=1024,invTypes=0},
  {key="mage-imbue-baleflame",class="MAGE",name="Scroll of Imbue Baleflame",ranks={1302219},enchants={8706},items={{277487,1302219}},subclasses=1024,invTypes=0},
  {key="mage-imbue-iceknife",class="MAGE",name="Scroll of Imbue Iceknife",ranks={1302284},enchants={8710},items={{277488,1302284}},subclasses=32768,invTypes=0},
  {key="mage-imbue-spark",class="MAGE",name="Scroll of Imbue Spark",ranks={1302227},enchants={8707},items={{277489,1302227}},subclasses=128,invTypes=0},
  {key="mage-imbue-accuracy",class="MAGE",name="Scroll of Imbue Accuracy",ranks={1302306},enchants={8711},items={{277494,1302306}},subclasses=1024,invTypes=0},
  {key="mage-imbue-quickening",class="MAGE",name="Scroll of Imbue Quickening",ranks={1302307},enchants={8712},items={{277495,1302307}},subclasses=1024,invTypes=0},
  {key="mage-imbue-balefrost",class="MAGE",name="Scroll of Imbue Balefrost",ranks={1302305},enchants={8714},items={{277496,1302305}},subclasses=1024,invTypes=0},
  {key="mage-imbue-flame",class="MAGE",name="Scroll of Imbue Flame",ranks={1302304},enchants={8713},items={{277497,1302304}},subclasses=1024,invTypes=0},
  {key="mage-imbue-manablade",class="MAGE",name="Scroll of Imbue Manablade",ranks={1302308},enchants={8715},items={{277498,1302308}},subclasses=32768,invTypes=0},
  {key="mage-imbue-greater-flame",class="MAGE",name="Scroll of Imbue Greater Flame",ranks={1302311},enchants={8716},items={{277500,1302311}},subclasses=1024,invTypes=0},
  {key="mage-imbue-greater-frost",class="MAGE",name="Scroll of Imbue Greater Frost",ranks={1302312},enchants={8717},items={{277501,1302312}},subclasses=1024,invTypes=0},
  {key="mage-imbue-precision",class="MAGE",name="Scroll of Imbue Precision",ranks={1302310},enchants={8718},items={{277502,1302310}},subclasses=1024,invTypes=0},
}) do B.WeaponChoices[#B.WeaponChoices+1]=choice end

-- Warlock stones: Forever 1.60.1.70124 client records. Effect 360 (imbue), so
-- they share the Imbue category with Mage scrolls. "Use on: a one-handed,
-- two-handed or main-hand weapon": any subclass, INVTYPE 13/17/21, main hand.
local stoneSlots=2^13+2^17+2^21
for _,choice in ipairs({
  {key="warlock-firestone",class="WARLOCK",name="Firestone",ranks={17949,17947,17945,758},enchants={1825,1824,1823,1803},
    items={{13701,17949},{13700,17947},{13699,17945},{1254,758}},subclasses=0,invTypes=stoneSlots},
  {key="warlock-spellstone",class="WARLOCK",name="Spellstone",ranks={1237159,1237156,1237152},enchants={8061,8060,8059},
    items={{13603,1237159},{13602,1237156},{5522,1237152}},subclasses=0,invTypes=stoneSlots},
}) do B.WeaponChoices[#B.WeaponChoices+1]=choice end

-- Classes whose weapon buffs are carried main-hand items with a saved preference.
local itemImbueClasses={MAGE=true,WARLOCK=true}
function B:ItemImbueClass(class) return class~=nil and itemImbueClasses[class]==true end

-- Read all weapon-enchant categories. Inventory slots (16/17) are NOT the
-- WeaponSlot enum values (0/1). Permanent enchants never satisfy a reminder.
-- imbueOnly leaves out poisons that go where oils and stones go; they say nothing about the imbue.
local function modernEnchant(slot,imbueOnly)
  if not (C_Item and type(C_Item.GetWeaponEnchantInfo)=="function") then return nil end
  local enums=Enum and Enum.WeaponSlot
  local weaponSlot=enums and (slot==16 and enums.MainHand or enums.OffHand)
  if not A.Number(weaponSlot) then return {known=false,reason="weapon slot enum unavailable"} end
  local list,why=A.Call(C_Item.GetWeaponEnchantInfo,weaponSlot)
  if type(list)~="table" then return {known=false,reason=why or "weapon enchant list unavailable"} end
  local types=Enum and Enum.ItemEnchantType
  if not types or not A.Number(types.Imbue) or not A.Number(types.Temporary) then
    return {known=false,reason="weapon enchant types unavailable"}
  end
  local class=playerClass()
  local state={known=true,hasEnchant=false,modern=true,entries={}}
  for _,info in pairs(list) do
    if not A.Public(info) or type(info)~="table" or not A.Public(info.hasEnchant) or not A.Public(info.enchantType) then
      return {known=false,reason="restricted weapon enchant data"}
    end
    local relevant=info.enchantType==types.Imbue or (class=="ROGUE" and info.enchantType==types.Temporary)
    if relevant and info.hasEnchant==true then
      if not A.Number(info.enchantID) or not A.Number(info.timeLeft) then
        return {known=false,reason="weapon enchant identity or timer unreadable"}
      end
      if info.timeLeft>0 then
        local key,skip
        for _,choice in ipairs(B.WeaponChoices) do
          if choice.class==class then
            for _,id in ipairs(choice.enchants) do if id==info.enchantID then key=choice.key; skip=imbueOnly and choice.coating; break end end
          end
          if key then break end
        end
        -- Rogue oils/stones are a different family; unknown temporary effects
        -- are retained conservatively, while recognized poisons are actionable.
        if skip then -- known, and in the other slot
        elseif class=="SHAMAN" or itemImbueClasses[class] or key then
          if (class=="SHAMAN" or itemImbueClasses[class]) and not key then state.unknownImbue=true end
          local entry={key=key,id=info.enchantID,remaining=info.timeLeft/1000}
          state.entries[#state.entries+1]=entry
          state.hasEnchant=true; state.enchantID=entry.id
          state.remaining=state.remaining and math.min(state.remaining,entry.remaining) or entry.remaining
        elseif class=="ROGUE" then
          -- Consecrated Sharpening Stone and Blessed Wizard Oil are only offered on the Situational page.
          local recognized=info.enchantID==2684 or info.enchantID==2685
          for _,coating in ipairs(B.CoatingChoices or {}) do
            for _,id in ipairs(coating.enchants) do if id==info.enchantID then recognized=true; break end end
          end
          state.unknownTemporary=state.unknownTemporary or not recognized
        end
      end
    end
  end
  return state
end


function B:WeaponReminderClass()
  local class=playerClass()
  if class=="ROGUE" or class=="SHAMAN" or itemImbueClasses[class] then return class end
end

function B:WeaponReminderAvailable()
  local class=self:WeaponReminderClass()
  if not class then return false end
  if itemImbueClasses[class] then return self:WeaponPreference("main")~=nil end
  if class=="ROGUE" then
    -- Forever's newer poisons are item-use effects, not learned spellbook entries.
    -- An explicitly selected carried item is sufficient to make the feature available.
    for _,hand in ipairs({"main","off"}) do
      local choice=self:Preference(hand=="main" and "weaponMainHand" or "weaponOffHand")~=false and self:WeaponPreference(hand)
      if choice then
        local source,_,empty=self:WeaponChoiceSource(choice)
        if source or (empty and self:WeaponChoiceLevelEligible(choice)==true) then return true end
      end
    end
  end
  -- Do not warn characters that have not learned any supported poison/imbue.
  for _,def in ipairs(self.Buffs or {}) do
    if def.class==class and def.kind=="weapon" then
      for _,id in ipairs(def.ranks or {}) do if A.Known(id) then return true end end
    end
  end
  return false
end

function B:WeaponCoatingState(slot,imbueOnly)
  local isWeapon,why=equippedWeapon(slot)
  if isWeapon~=true then return {known=isWeapon==false,weapon=false,reason=why} end
  local enchant=modernEnchant(slot,imbueOnly)
  local err
  if not enchant then enchant,err=paperDollEnchant(slot) end
  if not enchant then return {known=false,weapon=true,reason=err} end
  if enchant.remaining and enchant.remaining>0 then
    local threshold=self:Preference("weaponApply") and self:Preference("weaponSeconds") or 0
    self:ConsiderWake(enchant.remaining>threshold and enchant.remaining-threshold or enchant.remaining)
  end
  enchant.weapon=true
  enchant.slot=slot
  enchant.icon=A.Call(GetInventoryItemTexture,"player",slot)
  if self.stats then self.stats.weaponReads=(self.stats.weaponReads or 0)+1 end
  return enchant
end

local function selectManualReminder(self)
  if not (self.db and self:Preference("weaponReminder")) then return nil,"weapon reminders disabled" end
  local class=self:WeaponReminderClass()
  if not class or itemImbueClasses[class] or not self:WeaponReminderAvailable() then return nil,"no learned coating ability" end
  local enabled={main=self:Preference("weaponMainHand")~=false,off=class=="ROGUE" and self:Preference("weaponOffHand")~=false}
  local unreadableReason
  for _,hand in ipairs(HANDS) do
    if enabled[hand.key] and not (hand.slot==16 and self:PlaceOwns("weapon-imbue")) then
      local state=self:WeaponCoatingState(hand.slot)
      if state.known and state.weapon and not state.hasEnchant then
        local poison=class=="ROGUE"
        local action={source="weapon-reminder",manual=true,valid=true,key="weapon-"..hand.key,
          name=self:Text(poison and "Poison missing" or "Weapon coating missing"),
          icon=(A.Number(state.icon) or A.Text(state.icon)) and state.icon or (poison and "Interface\\Icons\\Ability_Poisons" or 136026),
          target="manual",targetName=self:Text("%s • manual",self:Text(hand.label)),slot=hand.slot,needState="missing",
          -- A whole-sentence key: the tooltip translates it, diagnostics keep English.
          reason=(poison and "Apply a poison manually to your " or "Apply a weapon coating manually to your ")..(hand.key=="main" and "main hand." or "off hand."),
          poison=poison or nil}
        if not (self.HelperSuppressed and self:HelperSuppressed(action)) then return action end
      elseif not state.known and state.weapon then
        -- One restricted hand must not hide a definite missing coating on the
        -- other hand. Preserve the diagnostic and finish checking both slots.
        unreadableReason=unreadableReason or state.reason or "weapon enchant state unavailable"
      end
    end
  end
  return nil,unreadableReason or "weapon coatings present"
end

local function validateManualReminder(self,action)
  if not (action and action.manual and action.source=="weapon-reminder" and action.slot) then return false end
  if not (self.db and self:Preference("weaponReminder") and self:WeaponReminderAvailable()) then return false end
  if action.slot==17 and self:WeaponReminderClass()~="ROGUE" then return false end
  if action.slot==16 and (self:Preference("weaponMainHand")==false or self:PlaceOwns("weapon-imbue")) then return false end
  if action.slot==17 and self:Preference("weaponOffHand")==false then return false end
  local state=self:WeaponCoatingState(action.slot)
  return state.known and state.weapon and not state.hasEnchant
end

function B:ImbueReminderSummary(localized)
  if not self:WeaponReminderClass() then return say(self,localized,"not applicable") end
  if not (self.db and self:Preference("weaponReminder")) then return say(self,localized,"disabled") end
  if not self:Preference("weaponApply") and not self:WeaponReminderAvailable() then return say(self,localized,"waiting for a learned poison or imbue") end
  local parts={}
  for _,hand in ipairs(HANDS) do
    local enabled=hand.key=="main" and self:Preference("weaponMainHand")~=false or hand.key=="off" and self:WeaponReminderClass()=="ROGUE" and self:Preference("weaponOffHand")~=false
    if enabled then
      local choice=self:Preference("weaponApply") and self:WeaponPreference(hand.key)
      local state=self:WeaponChoiceState(hand,choice or nil)
      local label=say(self,localized,hand.label)
      if state.known and not state.weapon then parts[#parts+1]=say(self,localized,"%s: no weapon",label)
      elseif state.known then parts[#parts+1]=say(self,localized,state.hasEnchant and "%s: coated" or "%s: missing",label)
      else parts[#parts+1]=say(self,localized,"%s: unavailable",label) end
    end
  end
  return #parts>0 and table.concat(parts," | ") or say(self,localized,"no hands selected")
end

function B:WeaponChoice(key)
  local class=self:WeaponReminderClass()
  for _,choice in ipairs(self.WeaponChoices) do if choice.key==key and choice.class==class then return choice end end
end

function B:WeaponPreference(hand,settings)
  return self:WeaponChoice((settings and settings.weaponChoices or self:Preference("weaponChoices"))[hand])
end

-- Icon for a weapon buff even when none are carried: the item's own icon (known to the client
-- without the item being cached), then the spell icon. Nil only when neither is available.
function B:WeaponChoiceIcon(choice)
  if not choice then return nil end
  local instant=(C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  for i=#(choice.items or {}),1,-1 do
    local id=choice.items[i][1]
    if type(instant)=="function" then
      local ok,_,_,_,_,icon=pcall(instant,id)
      if ok and A.Public(icon) and (A.Number(icon) or A.Text(icon)) and icon~=134400 then return icon end
    end
  end
  for i=#(choice.ranks or {}),1,-1 do
    local icon=A.Call(C_Spell and C_Spell.GetSpellTexture,choice.ranks[i])
    if (A.Number(icon) or A.Text(icon)) and icon~=134400 then return icon end
  end
end
-- A saved unavailable preference is configurable, but must not become an impossible alert.
function B:WeaponChoiceLevelEligible(choice)
  local level=A.Call(UnitLevel,"player")
  if not A.Number(level) or level<1 then return nil,"Player level is unavailable." end
  local fn=C_Item and C_Item.GetItemInfo
  if type(fn)~="function" then return nil,"Weapon consumable level data is unavailable." end
  local unknown=false
  for _,pair in ipairs(choice.items or {}) do
    local ok,name,_,_,_,minLevel=pcall(fn,pair[1])
    if ok and A.Text(name) and A.Number(minLevel) and minLevel>=0 then
      if level>=minLevel then return true end
    else unknown=true; self:RequestItemData(pair[1]) end
  end
  if unknown then return nil,"Weapon consumable level data is loading." end
  return false,"Player is below the preferred weapon consumable's required level."
end
function B:WeaponChoiceSource(choice)
  if not choice then return nil,"Choose a weapon buff in Weapons options." end
  if choice.class=="SHAMAN" then
    for _,id in ipairs(choice.ranks) do
      if A.Known(id) then
        local name=A.Call(C_Spell and C_Spell.GetSpellName,id)
        local icon=A.Call(C_Spell and C_Spell.GetSpellTexture,id)
        if A.Text(name) then
          return {id=id,name=name,icon=(A.Number(icon) or A.Text(icon)) and icon or 136026,secureType="spell"}
        end
      end
    end
    return nil,"Preferred imbue not learned."
  end
  -- Only catalogued weapon consumable IDs can become item actions. Highest
  -- carried usable rank wins; preferences remain saved when stock runs out.
  local carried,unknown=0,false
  for _,pair in ipairs(choice.items) do
    local id=pair[1]
    local count=A.Call(C_Item and C_Item.GetItemCount,id,false,choice.uses==true,false,false)
    if A.Number(count) then carried=carried+math.max(0,count) else unknown=true end
    local usable=count and A.Number(count) and count>0 and B:ItemUsable(id)
    if A.Number(count) and count>0 and usable~=true and usable~=false then unknown=true end
    if A.Number(count) and count>0 and usable==true then
      local spellFn=C_Item and C_Item.GetItemSpell
      if type(spellFn)~="function" then return nil,"Weapon consumable spell API unavailable." end
      local spellOK,spellName,spellID=pcall(spellFn,id)
      if spellOK and A.Public(spellID) and A.Public(spellName) and spellID==nil and spellName==nil then
        self:RequestItemData(id)
        return nil,"Preferred weapon consumable item data is loading.",nil,"loading"
      end
      if not spellOK or not A.Number(spellID) or spellID~=pair[2] then
        return nil,"Weapon consumable effect differs from the supported catalog."
      end
      local fn=C_Item and C_Item.GetItemInfo
      if type(fn)=="function" then
        local ok,name,link,quality,itemLevel,minLevel,itemType,itemSubType,stackCount,equipLoc,icon=pcall(fn,id)
        if ok and A.Text(name) and (A.Text(icon) or A.Number(icon)) and icon~=0 and icon~=134400 then
          if self.itemRequestState then self.itemRequestState[id]=nil end
          local level=A.Call(UnitLevel,"player")
          if not A.Number(minLevel) or not A.Number(level) then return nil,"Weapon consumable level data is unavailable.",nil,"unknown" end
          if level>=minLevel then return {id=pair[2],itemID=id,itemToken="item:"..id,name=name,icon=icon,count=count,secureType="item"} end
        else
          self:RequestItemData(id)
          return nil,"Preferred weapon consumable item data is loading.",nil,"loading"
        end
      end
    end
  end
  if unknown then return nil,"Preferred weapon consumable inventory or usability data is unavailable." end
  if carried>0 then return nil,"Preferred weapon consumable is carried, but no carried rank is usable.",nil,"unusable" end
  return nil,"Preferred weapon consumable is out of stock.",true
end

function B:WeaponNeed(state,choice)
  if not state.known or not state.weapon then return false end
  local threshold=self:Preference("weaponSeconds") or 60
  if state.remaining and state.remaining>threshold then self:ConsiderWake(state.remaining-threshold) end
  if not state.hasEnchant then return true,"missing" end
  if not choice or not state.modern then return false end
  for _,entry in ipairs(state.entries or {}) do
    local same=entry.key==choice.key
    if not same and choice.autoMembers and entry.key then
      for _,key in ipairs(choice.autoMembers) do if key==entry.key then same=true; break end end
    end
    if same then
      return entry.remaining<=threshold,"expiring",entry.remaining
    end
  end
  -- Automatic choices never replace an existing coating.
  if choice.autoKey then return false end
  -- A different effect is only replaced after explicit permission in options.
  return self:Preference("weaponReplace")==true,"different"
end

-- Reads the slot this choice really uses. Four Rogue poisons share the slot of oils and sharpening stones.
function B:WeaponChoiceState(hand,choice)
  if hand.coating or choice and choice.coating then return self:TemporaryCoatingState(hand.slot) end
  return self:WeaponCoatingState(hand.slot,choice~=nil)
end
function B:WeaponActionFor(hand)
  local choice=hand.choice or (hand.coating and self:CoatingPreference(hand.key) or self:WeaponPreference(hand.key))
  if hand.slot==16 and self:PlaceOwns((hand.coating or choice and choice.coating) and "weapon-coating" or "weapon-imbue") then return nil,"handled by a Situational rule" end
  if hand.coating and not choice then return nil end
  if hand.coating and self:CoatingWeaponMatches(hand.slot,choice)~=true then return nil,"Selected coating does not match this weapon." end
  -- An oil or stone chosen for this hand always comes before a poison that uses the same slot, so the two never take turns.
  if choice and choice.coating and not hand.coating then
    local oil=self:CoatingPreference(hand.key)
    if oil and self:CoatingWeaponMatches(hand.slot,oil)~=false then return nil,"your oil or stone uses the same slot" end
  end
  local state=self:WeaponChoiceState(hand,choice)
  local needed,need,remaining=self:WeaponNeed(state,choice)
  if not needed then return nil,state.reason end
  if choice and itemImbueClasses[choice.class] and (hand.slot~=16 or self:CoatingWeaponMatches(hand.slot,choice)~=true) then return nil,(choice.class=="MAGE" and "Mage scroll" or choice.name).." does not match the equipped main-hand weapon." end
  local source,why,empty,sourceState=self:WeaponChoiceSource(choice)
  if sourceState=="unusable" then return nil,why end
  if sourceState=="loading" then self.dataPending=true; return nil,why end
  if not source and choice and (hand.coating or choice.class=="ROGUE" or itemImbueClasses[choice.class]) then
    local eligible,reason=self:WeaponChoiceLevelEligible(choice)
    if eligible~=true then return nil,reason end
  end
  -- While BuffTap can offer to create the stone, that reminder speaks for it. It pauses while moving,
  -- casting, low on mana or with full bags; an out-of-stock icon must not take its place.
  if empty and not hand.coating and choice and choice.class=="WARLOCK" and self:CanCreateWeaponStone(choice) then
    return nil,choice.name.." is created by its own reminder"
  end
  -- A Warlock stone cannot be made without a Soul Shard, so an empty-stock icon has nothing to offer (Optix).
  -- An unreadable count keeps the reminder.
  if empty and not hand.coating and choice and choice.class=="WARLOCK"
    and A.Call(C_Item and C_Item.GetItemCount,6265,false,false,false,false)==0 then return nil,"no Soul Shard to create "..choice.name end
  -- Optional: no reminder for oils, stones or poisons you have none of, like buff food (noci__).
  -- Oils, stones and Rogue poisons only; Mage scrolls and Warlock stones keep theirs.
  if empty and self:Preference("weaponSkipEmpty") and (hand.coating or (choice and choice.class=="ROGUE")) then return nil,"out of stock; reminder skipped" end
  local action={source="weapon-reminder",valid=true,key=(hand.coating and "coating-" or "weapon-")..hand.key,slot=hand.slot,coating=hand.coating,
    target="player",targetName=self:Text(hand.label or (hand.slot==16 and "Main hand" or "Off hand")),name=choice and choice.name or self:Text("Weapon buff missing"),
    icon=state.icon or 136026,needState=need,remaining=remaining,preference=choice and choice.key,
    weaponID=A.Call(GetInventoryItemID,"player",hand.slot),selectedAt=GetTime()}
  if source then for k,v in pairs(source) do action[k]=v end end
  -- Rogue poisons (not oils or stones) may be applied in Stealth; see B:StealthSafeAction.
  if not hand.coating and choice and choice.class=="ROGUE" then action.poison=true end
  -- Effect 360 imbues are assigned by the client. Do not pretend target-slot
  -- can force a dual-wield Shaman hand or silently swap the player's weapons.
  if hand.coating and state.unknownTemporary then
    why="An unrecognized temporary coating is active; apply your preference manually."
  elseif source and choice.class=="SHAMAN" and equippedWeapon(17)~=false then
    why="Shaman dual wield: apply this hand manually; the client chooses the imbue hand."
  elseif source and not state.modern then
    why="Weapon effect category cannot be verified on this client."
  elseif source and state.unknownTemporary and choice.class=="ROGUE" then
    why="An unrecognized coating is active; apply poison manually to avoid overwriting it."
  elseif source and state.unknownImbue then
    why="An unrecognized imbue is active; apply your preference manually."
  end
  -- Shown as coming up: the same checks and the same answer, except that the global cooldown is ignored.
  local upcoming=hand.upcoming==true; if upcoming then action.projected=true end
  if not upcoming and self.weaponPending and self.weaponPending.untilTime>GetTime() then
    self:ConsiderWake(self.weaponPending.untilTime-GetTime()); return nil,"weapon application settling"
  end
  if source and not why then
    action.manual=false
    if source.secureType=="spell" then
      if not self:Validate(action) then return nil,"imbue not ready" end
    else
      local fn=C_Item and C_Item.GetItemCooldown
      if type(fn)~="function" then action.manual=true; why="Weapon consumable cooldown API unavailable."
      else
        local ok,start,duration,enabled=pcall(fn,source.itemID)
        if not ok or not A.Number(start) or not A.Number(duration) or not A.Public(enabled) or (enabled~=true and enabled~=1) then
          action.manual=true; why="Weapon consumable cooldown unavailable."
        elseif duration>(upcoming and self.ProjectedCooldownFloor or 0) and start+duration>GetTime() then
          self.cooldownBlocked=true; self:HoldReminderSound(action)
          self:ConsiderWake(start+duration-GetTime()+0.03); return nil,"poison cooldown"
        end
      end
    end
  else action.manual=true end
  if (hand.coating or (choice and itemImbueClasses[choice.class])) and not self:Preference("weaponApply") then action.manual=true; why="Apply your selected weapon consumable manually, or enable scroll / click application." end
  action.reason=why or (need=="different" and "Replace the different weapon buff you chose to replace." or "Apply your preferred weapon buff.")
  return action
end

function B:SelectImbueReminder()
  if not self:WeaponReminderAvailable() then return nil,"no learned coating ability" end
  if not self:Preference("weaponApply") and not itemImbueClasses[self:WeaponReminderClass()] then return selectManualReminder(self) end
  if itemImbueClasses[self:WeaponReminderClass()] and not self:WeaponPreference("main") then return nil,"no learned coating ability" end
  if not self:Preference("weaponReminder") or not self:WeaponReminderClass() then return nil,"weapon reminders disabled" end
  local fallback,why
  for _,hand in ipairs(HANDS) do
    if (hand.key=="main" or self:WeaponReminderClass()=="ROGUE") and self:Preference(hand.key=="main" and "weaponMainHand" or "weaponOffHand")~=false then
      local action,err=self:WeaponActionFor(hand)
      if action and not (self.HelperSuppressed and self:HelperSuppressed(action)) then
        if not action.manual then return action end
        fallback=fallback or action
      end
      why=why or err
    end
  end
  return fallback,why or "weapon coatings present"
end

function B:ValidateWeaponReminder(action)
  if not self:SituationActionCurrent(action) then return false end
  if self:CategoryRestingPause("weapons") then return false end
  if action.coating then
    if not self:Preference("weaponReminder") then return false end
    local hand=action.slot==16 and {slot=16,key="main",coating=true} or action.slot==17 and {slot=17,key="off",coating=true}
    if not hand or self:Preference(hand.key=="main" and "weaponMainHand" or "weaponOffHand")==false then return false end
    local fresh=self:WeaponActionFor(hand)
    return fresh~=nil and fresh.manual==action.manual and fresh.preference==action.preference and fresh.weaponID==action.weaponID and fresh.itemID==action.itemID and fresh.id==action.id
  end
  if not self:Preference("weaponApply") and not itemImbueClasses[self:WeaponReminderClass()] then return action.manual and validateManualReminder(self,action) end
  if not self:Preference("weaponReminder") then return false end
  local hand=action.slot==16 and HANDS[1] or action.slot==17 and HANDS[2]
  if action.slot==17 and self:WeaponReminderClass()~="ROGUE" then return false end
  if not hand or self:Preference(hand.key=="main" and "weaponMainHand" or "weaponOffHand")==false then return false end
  local fresh=self:WeaponActionFor(hand)
  return fresh~=nil and fresh.manual==action.manual and fresh.preference==action.preference
    and fresh.weaponID==action.weaponID and fresh.itemID==action.itemID and fresh.id==action.id
end

function B:AfterWeaponClick(action,down)
  if not action or action.manual or down==false or A.Combat() then return end
  self.weaponPending={untilTime=GetTime()+5}
  self:ConsiderWake(5)
end

-- Temporary consumables are independent of class imbues and remain opt-in.
-- Automatic choices pick, per check, the first member (best first) that fits the
-- equipped weapon and is carried and usable. Stones already resolve to their
-- highest carried usable rank. The saved preference stays the auto key.
B.CoatingAutoChoices={
  {key="auto-spell",name="Auto: spell damage",auto=true,members={"brilliant-wizard-oil","wizard-oil","lesser-wizard-oil","minor-wizard-oil"},
    help="Uses the best wizard oil you carry, from Brilliant down to Minor. Checked again before every reminder and click. A wizard oil already on the weapon is kept until it runs low, and other coatings are never replaced."},
  {key="auto-healing",name="Auto: healing and mana",auto=true,members={"brilliant-mana-oil","lesser-mana-oil","minor-mana-oil"},
    help="Uses the best mana oil you carry, from Brilliant down to Minor. Checked again before every reminder and click. A mana oil already on the weapon is kept until it runs low, and other coatings are never replaced."},
  {key="auto-melee",name="Auto: melee",auto=true,members={"elemental-sharpening-stone","sharpening-stone","weightstone"},
    help="Uses an Elemental Sharpening Stone if you carry one, otherwise your highest sharpening stone for blades or weightstone for blunt weapons. Checked again before every reminder and click. A stone from this group already on the weapon is kept until it runs low, and other coatings are never replaced."},
}
function B:CoatingChoice(key)
  for _,choice in ipairs(self.CoatingChoices or {}) do if choice.key==key then return choice end end
  for _,choice in ipairs(self.CoatingAutoChoices) do if choice.key==key then return choice end end
end
-- Without a usable carried member, fall back to the best weapon-fitting member the
-- player is level-eligible for, so out-of-stock reminders name something usable.
function B:ResolveCoatingAuto(auto,slot)
  local fitting,eligible
  for _,key in ipairs(auto.members) do
    local member=self:CoatingChoice(key)
    if member and self:CoatingWeaponMatches(slot,member)==true then
      if self:WeaponChoiceSource(member) then return member end
      fitting=fitting or member
      if not eligible and self:WeaponChoiceLevelEligible(member)==true then eligible=member end
    end
  end
  return eligible or fitting or self:CoatingChoice(auto.members[1])
end
local resolvedAuto={}
function B:CoatingPreference(hand,settings)
  local choice=self:CoatingChoice((settings and settings.weaponCoatings or self:Preference("weaponCoatings"))[hand])
  if not choice or not choice.auto then return choice end
  local member=self:ResolveCoatingAuto(choice,hand=="off" and 17 or 16)
  if not member then return nil end
  local id=choice.key..":"..member.key
  local copy=resolvedAuto[id]
  if not copy then
    copy={}; for k,v in pairs(member) do copy[k]=v end
    copy.autoKey=choice.key; copy.autoName=choice.name; copy.autoMembers=choice.members; copy.autoHelp=choice.help
    resolvedAuto[id]=copy
  end
  return copy
end
function B:NormalizeCoatings()
  for hand,key in pairs(self.db.weaponCoatings) do
    if (hand~="main" and hand~="off") or not A.Text(key) or not self:CoatingChoice(key) then self.db.weaponCoatings[hand]=nil end
  end
end
local inventoryTypes={INVTYPE_WEAPON=13,INVTYPE_2HWEAPON=17,INVTYPE_WEAPONMAINHAND=21,INVTYPE_WEAPONOFFHAND=22}
local function maskAllows(mask,index)
  return mask==0 or (A.Number(index) and math.floor(mask/2^index)%2==1)
end
function B:CoatingWeaponMatches(slot,choice)
  if not choice or equippedWeapon(slot)~=true then return false end
  local id=A.Call(GetInventoryItemID,"player",slot)
  local fn=(C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  if type(fn)~="function" then return nil end
  local ok,_,_,_,loc,_,class,subclass=pcall(fn,id)
  if not ok or not A.Public(loc) or not A.Number(class) or not A.Number(subclass) then return nil end
  return class==2 and inventoryTypes[loc]~=nil and maskAllows(choice.subclasses,subclass) and maskAllows(choice.invTypes,inventoryTypes[loc])
end
function B:TemporaryCoatingState(slot)
  if equippedWeapon(slot)~=true then return {known=false,weapon=false} end
  local enums=Enum and Enum.WeaponSlot
  local kind=Enum and Enum.ItemEnchantType and Enum.ItemEnchantType.Temporary
  local index=enums and (slot==16 and enums.MainHand or enums.OffHand)
  if not A.Number(kind) or not A.Number(index) or not (C_Item and C_Item.GetWeaponEnchantInfo) then
    return {known=false,weapon=true,reason="Temporary coating categories are unavailable."}
  end
  local list=A.Call(C_Item.GetWeaponEnchantInfo,index)
  if type(list)~="table" then return {known=false,weapon=true,reason="Temporary coating data is unavailable."} end
  local state={known=true,weapon=true,modern=true,hasEnchant=false,entries={},icon=A.Call(GetInventoryItemTexture,"player",slot)}
  for _,info in pairs(list) do
    if not A.Public(info) or type(info)~="table" or not A.Public(info.enchantType) or not A.Public(info.hasEnchant) then return {known=false,weapon=true} end
    if info.enchantType==kind and info.hasEnchant==true then
      if not A.Number(info.enchantID) or not A.Number(info.timeLeft) then return {known=false,weapon=true} end
      if info.timeLeft>0 then
        local key
        for _,choice in ipairs(self.CoatingChoices) do
          for _,id in ipairs(choice.enchants) do if id==info.enchantID then key=choice.key; break end end
          if key then break end
        end
        for _,choice in ipairs(not key and self.WeaponChoices or {}) do
          if choice.coating then for _,id in ipairs(choice.enchants) do if id==info.enchantID then key=choice.key end end end
        end
        local remaining=info.timeLeft/1000
        state.entries[#state.entries+1]={key=key,id=info.enchantID,remaining=remaining}
        state.hasEnchant=true
        if not key then state.unknownTemporary=true end
        state.remaining=state.remaining and math.min(state.remaining,remaining) or remaining
        self:ConsiderWake(remaining)
      end
    end
  end
  return state
end
local function selectWeaponReminderInner(self)
  local resting=self:CategoryRestingPause("weapons"); if resting then return nil,"weapon reminders "..resting end
  local action,why=self:SelectImbueReminder()
  if action and not action.manual then return action end
  if not self:Preference("weaponReminder") then return action,why end
  local fallback=action
  for _,hand in ipairs(HANDS) do
    local choice=self:Preference(hand.key=="main" and "weaponMainHand" or "weaponOffHand")~=false and self:CoatingPreference(hand.key)
    if choice then
      local candidate,err=self:WeaponActionFor({slot=hand.slot,key=hand.key,coating=true,choice=choice})
      if candidate and not (self.HelperSuppressed and self:HelperSuppressed(candidate)) then
        if not candidate.manual then return candidate end
        fallback=fallback or candidate
      end
      why=why or err
    end
  end
  return fallback,why or "weapon coatings present"
end
function B:SelectWeaponReminder()
  if not self:ModuleOn("weapons") then return nil,"weapon reminders disabled" end
  if self.BeginItemSetupPass then self:BeginItemSetupPass() end
  local ok,action,reason=pcall(selectWeaponReminderInner,self)
  if self.EndItemSetupPass then self:EndItemSetupPass() end
  if not ok then error(action,0) end
  return action,reason
end

-- Every weapon buff that is due, in the order the reminder offers them. Display only.
local function upcomingInner(self)
  local out={}
  if self:CategoryRestingPause("weapons") or not self:Preference("weaponReminder") then return out end
  if self.weaponPending and self.weaponPending.untilTime>GetTime() then self:ConsiderWake(self.weaponPending.untilTime-GetTime()+0.03); return out end
  local function add(action) if action and not (self.HelperSuppressed and self:HelperSuppressed(action)) then out[#out+1]=action end end
  local class=self:WeaponReminderClass()
  local function on(hand) return self:Preference(hand.key=="main" and "weaponMainHand" or "weaponOffHand")~=false end
  if class and self:WeaponReminderAvailable() and not (itemImbueClasses[class] and not self:WeaponPreference("main")) then
    if not self:Preference("weaponApply") and not itemImbueClasses[class] then add((selectManualReminder(self)))
    else for _,hand in ipairs(HANDS) do
      if (hand.key=="main" or class=="ROGUE") and on(hand) then add((self:WeaponActionFor({slot=hand.slot,key=hand.key,label=hand.label,upcoming=true}))) end
    end end
  end
  for _,hand in ipairs(HANDS) do
    local choice=on(hand) and self:CoatingPreference(hand.key)
    if choice then add((self:WeaponActionFor({slot=hand.slot,key=hand.key,coating=true,choice=choice,upcoming=true}))) end
  end
  return out
end
function B:WeaponsUpcoming()
  if not self:ModuleOn("weapons") then return {} end
  if self.BeginItemSetupPass then self:BeginItemSetupPass() end
  local ok,out=pcall(upcomingInner,self)
  if self.EndItemSetupPass then self:EndItemSetupPass() end
  if not ok then error(out,0) end
  return out
end

-- Returns the sentinel "disabled" untranslated so callers can test for it.
function B:WeaponReminderSummary(localized)
  if not self:Preference("weaponReminder") then return "disabled" end
  local parts={}
  if self:WeaponReminderClass() then parts[#parts+1]=self:ImbueReminderSummary(localized) end
  for _,hand in ipairs(HANDS) do
    local choice=self:CoatingPreference(hand.key)
    if choice and self:Preference(hand.key=="main" and "weaponMainHand" or "weaponOffHand")~=false then
      local matched=self:CoatingWeaponMatches(hand.slot,choice)
      local state=matched and self:TemporaryCoatingState(hand.slot)
      local need,reason
      if state then need,reason=self:WeaponNeed(state,choice) end
      local status=matched~=true and "incompatible weapon" or not state.known and "unavailable" or need and reason or state.hasEnchant and "coated" or "missing"
      parts[#parts+1]=say(self,localized,"%s oil/stone: %s (%s)",say(self,localized,hand.label),(choice.autoName and choice.autoName.." -> " or "")..choice.name,say(self,localized,status))
    end
  end
  return #parts>0 and table.concat(parts," | ") or say(self,localized,"No oil or stone selected.")
end

function B:WeaponInventoryRelevant()
  if not self:Preference("weaponReminder") then return false end
  if self:WeaponReminderClass()=="ROGUE" then return true end
  if itemImbueClasses[self:WeaponReminderClass()] and self:Preference("weaponMainHand")~=false and self:WeaponPreference("main") then return true end
  for _,hand in ipairs(HANDS) do
    if self:Preference(hand.key=="main" and "weaponMainHand" or "weaponOffHand")~=false and self:CoatingPreference(hand.key) then return true end
  end
  return false
end
