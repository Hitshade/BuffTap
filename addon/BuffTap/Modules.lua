-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
local _,B=...
local modules={
  {key="nearby",icon="NavNearby",label="Nearby",detail="Nearby window, player buffs, invites and the Nearby key."},
  {key="groupcheck",icon="NavGroups",label="Group check",detail="Missing buffs, food and flask checks, and group reports."},
  {key="cleanse",icon="NavCleanse",label="Cleanse & resurrection",detail="Cleanse yourself or allies and offer resurrection outside combat."},
  {key="combatcleanse",icon="NavCleanse",label="Combat cleansing",detail="Click to cleanse yourself or your group in combat."},
  {key="consumables",icon="NavConsumables",label="Consumables",detail="Food, flasks, elixirs and utility items, including Click icons."},
  {key="weapons",icon="NavWeapons",label="Weapons",detail="Poisons, class weapon buffs, oils and stones."},
  {key="supplies",icon="NavSupplies",label="Supplies",detail="Stock tracking, low supplies alerts and ready check reports."},
  {key="camping",icon="NavCamping",label="Camping",detail="Camp reminders, sleeping bag alerts and the camp tray."},
  {key="situational",icon="NavSituational",label="Situational",detail="Rules and gear swaps. Use /bt gear to restore equipment."},
}

-- Read the character's choice once, after SavedVariables are available.
-- Profile changes can call InitDB again before a requested reload has happened.
function B:InitModules(character)
  if self.sessionModules then return end
  local off=type(character.modulesOff)=="table" and character.modulesOff or {}
  self.sessionModules={}
  for _,m in ipairs(modules) do self.sessionModules[m.key]=off[m.key]~=true end
  if self:ModuleOn("groupcheck") then self:StartGroupCheckEvents() end
  if self:ModuleOn("nearby") then self:StartNearbyEvents() end
  if self:ModuleOn("combatcleanse") then
    self:StartCombatCleanseEvents()
    self:StartCombatGridEvents()
  end
end

function B:ModuleOn(key)
  return not self.sessionModules or self.sessionModules[key]~=false
end

function B:ModulePageOn(index)
  if index==14 then return self:ModuleOn("cleanse") or self:ModuleOn("combatcleanse") end
  if index==5 then return self:ModuleOn("consumables") end
  if index==7 then return self:ModuleOn("weapons") end
  if index==15 then return self:ModuleOn("supplies") end
  if index==4 then return self:ModuleOn("nearby") end
  if index==6 then return self:ModuleOn("camping") end
  if index==18 then return self:ModuleOn("groupcheck") end
  if index==16 then return self:ModuleOn("situational") end
  return true
end

function B:FeatureOffMessage()
  self.Print(self:Text("Open Features in the BuffTap sidebar."))
end

function B:ReloadInterface()
  if self.API.Combat() then return end
  if C_UI and type(C_UI.Reload)=="function" then C_UI.Reload()
  elseif type(ReloadUI)=="function" then ReloadUI()
  else self.Print(self:Text("Type /reload to apply your changes.")) end
end

local function requested(key)
  return type(BuffTapDB.modulesOff)~="table" or BuffTapDB.modulesOff[key]~=true
end

-- Shared by the navigation rail and the page heading. No new art dependency.
function B:FeatureGlyph(host,anchor,size,sidebarParts)
  local half=math.floor(size*.38)
  for i=0,3 do
    local square=host:CreateTexture(nil,"ARTWORK")
    square:SetSize(half,half)
    square:SetPoint("CENTER",anchor,"CENTER",(i%2==0 and -1 or 1)*size*.25,(i<2 and 1 or -1)*size*.25)
    square:SetColorTexture(1,1,1,i==3 and .4 or 1)
    if sidebarParts then
      -- Navigation owns the sidebar tint. Only the page heading stays accented.
      sidebarParts[#sidebarParts+1]=square
    else
      self.OptionsTheme.Track(square,"accentIcon")
      square:SetVertexColor(unpack(self.OptionsTheme.accent))
    end
  end
end

-- Shortcuts edit only the pending choices. A custom mix has no selected preset.
local presets={
  {label="Essentials"},
  {label="Everyday"},
  {label="Full toolkit"},
}
-- Recommendations only. Never recalculate a saved character's modules at login.
-- Use class tokens rather than learned spells so leveling does not change the preset.
local essentials={
  ROGUE={weapons=true}, SHAMAN={weapons=true,cleanse=true},
  PRIEST={cleanse=true}, PALADIN={cleanse=true}, DRUID={cleanse=true},
}
local stock={HUNTER=true,ROGUE=true,WARLOCK=true}
local everyday={nearby=true,consumables=true,weapons=true}
local function included(preset,key,class)
  if preset==presets[3] then return true end
  if essentials[class] and essentials[class][key] then return true end
  if preset==presets[1] then return false end
  if key=="cleanse" then return class=="MAGE" or not class end
  if key=="supplies" then return stock[class]==true end
  return everyday[key]==true
end

-- Each card lists only what it adds to the one before it.
function B:PresetLabels(index)
  local class=self.API.Class("player")
  local names={}
  if index==1 then
    names={self:Text("My buffs"),self:Text("Groups"),self:Text("Target"),self:Text("Class helpers")}
  end
  for _,m in ipairs(modules) do
    if included(presets[index],m.key,class) and (index==1 or not included(presets[index-1],m.key,class)) then
      names[#names+1]=self:Text(m.label)
    end
  end
  return names
end

-- The first-run cards and Features page use the same membership rules.
function B:PresetIncludes(index,key)
  if not index then return self:ModuleOn(key) end
  return included(presets[index],key,self.API.Class("player"))
end
function B:PresetDisabled(index,previous)
  local off={}
  for k,v in pairs(previous or {}) do off[k]=v end
  local reload=false
  for _,m in ipairs(modules) do
    local enabled=self:PresetIncludes(index,m.key)
    off[m.key]=not enabled or nil
    if self.sessionModules and enabled~=self:ModuleOn(m.key) then reload=true end
  end
  return next(off) and off or nil,reload
end

function B:BuildFeaturesPage(page,ui)
  local T=self.OptionsTheme
  local f=self.options
  local class=self.API.Class("player")
  local rows={}
  f.featureRows=rows
  f.featurePresets={}
  local function update()
    local changed=false
    for _,m in ipairs(modules) do
      local checked=rows[m.key]:GetChecked()==true
      if checked~=B:ModuleOn(m.key) or checked~=requested(m.key) then changed=true end
    end
    for i,preset in ipairs(presets) do
      local matches=true
      for _,m in ipairs(modules) do
        if (rows[m.key]:GetChecked()==true)~=included(preset,m.key,class) then matches=false; break end
      end
      T.Navigation(f.featurePresets[i],matches)
    end
    for _,button in ipairs({f.featureCancel,f.featureApply}) do
      button:SetEnabled(changed)
      button:SetAlpha(changed and 1 or .45)
    end
  end
  local function reset()
    for _,m in ipairs(modules) do rows[m.key]:SetChecked(requested(m.key)) end
    update()
  end
  for i,preset in ipairs(presets) do
    local button=ui.button(page,preset.label,12+(i-1)*234,-78,224,function()
      if B.API.Combat() then return end
      for _,m in ipairs(modules) do rows[m.key]:SetChecked(included(preset,m.key,class)) end
      update()
    end)
    button.navStyle="segment"
    f.featurePresets[i]=button
  end
  -- Pair related switches. Measure both descriptions before placing the next row.
  local y=-116
  for first=1,#modules,2 do
    local width=modules[first+1] and 340 or 692
    local height=94
    for i=first,math.min(first+1,#modules) do
      local m=modules[i]
      local x=12+(i-first)*352
      local icon=page:CreateTexture(nil,"ARTWORK")
      icon:SetTexture(T.media..m.icon); icon:SetSize(22,22)
      icon:SetPoint("TOPLEFT",x+16,y-15); T.Track(icon,"accentIcon")
      icon:SetVertexColor(unpack(T.accent))
      local title=ui.label(page,m.label,x+48,y-17,"GameFontHighlight",width-112)
      local offset=26+math.max(16,math.ceil(title:GetStringHeight() or 0))
      local note=ui.label(page,m.detail,x+16,y-offset,"GameFontDisableSmall",width-32)
      height=math.max(height,offset+16+math.ceil(note:GetStringHeight() or 0))
      local row=ui.check(page,m.label,x+width-50,y-14,update)
      row.Text:Hide()
      rows[m.key]=row
    end
    for i=first,math.min(first+1,#modules) do
      T.Tile(page,12+(i-first)*352,y,width,height)
      rows[modules[i].key]:SetHitRectInsets(50-width,-26,-14,38-height)
    end
    y=y-height-12
  end
  y=y-6
  T.Rule(page,12,y,692)
  local info=ui.label(page,"Choose what runs on this character. Turning a feature off hides its settings and keeps your choices for later.",14,y-18,"GameFontHighlightSmall",684)
  y=y-40-math.max(28,math.ceil(info:GetStringHeight() or 0))
  f.featureCancel=ui.button(page,"Cancel",278,y,160,reset)
  f.featureApply=ui.button(page,"Apply and reload",450,y,254,function()
    if B.API.Combat() then return end
    if B.placeRestoring or B.placeBatch or B.placeHandsGo or (B.placePending and next(B.placePending)) then
      B.Print(B:Text("Finish the gear swap before reloading."))
      return
    end
    local off=type(BuffTapDB.modulesOff)=="table" and BuffTapDB.modulesOff or {}
    for _,m in ipairs(modules) do off[m.key]=not rows[m.key]:GetChecked() or nil end
    BuffTapDB.modulesOff=next(off) and off or nil
    B:ReloadInterface()
  end)
  T.Variant(f.featureApply,"primary")
  page:HookScript("OnShow",reset)
  reset()
end
