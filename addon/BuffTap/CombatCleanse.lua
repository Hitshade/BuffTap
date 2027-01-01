-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
-- Self-targeted secure click control with native aura indicators.
-- Invisible hit area is explicitly opt-in and persists during combat.
-- Blizzard owns warning visibility; no addon aura inspection in combat.
local _,B=...
local A=B.API
local ORDER={"Disease","Poison","Curse","Magic"} -- last slot draws above earlier slots
local BUTTONS={DRUID={Curse=1,Poison=2},PRIEST={Magic=1,Disease=2},
  MAGE={Curse=1},PALADIN={Magic=1,Poison=1,Disease=1},SHAMAN={Poison=1,Disease=2}}
local VISIBILITY="[combat,nodead] show; hide"
local function text(s,...) return B:Text(s,...) end
B.CombatCleanseSafetyText="Combat clicks follow current unit slots and bypass BuffTap's blacklist and PvP protection. Never cleanse exclusions are not guaranteed. Check the player and debuff before clicking."

function B:CombatCleansePlan()
  local out={}; local map=BUTTONS[A.Class("player")] or {}
  local abilities=self:CleanseAbilities()
  for _,kind in ipairs(ORDER) do
    local specs=abilities[kind]
    if map[kind] and specs and specs[1] and self.db.cleanseTypes[kind]~=false then
      local id=specs[1][1]
      local name=A.Call(C_Spell and C_Spell.GetSpellName,id)
      if A.Text(name) then out[#out+1]={kind=kind,id=id,button=map[kind],name=name} end
    end
  end
  return out
end

local function retire(self)
  local f=self.combatCleanseFrame
  if f then
    UnregisterStateDriver(f,"visibility")
    f:Hide()
    if f.container then f.container:SetEnabled(false) end
  end
  self.combatCleanseFrame=nil; self.combatCleanseSignature=nil
end

-- Size, place, opacity and style match the main buff icon until they are changed here.
-- The border uses the same debuff colors as the group frames.
function B:CombatSelfSettings(placeOnly)
  local d=self.db; local raw=type(d.combatSelf)=="table" and d.combatSelf or {}
  local function pick(v,low,high,main,fallback)
    if A.Number(v) then return math.max(low,math.min(high,v)) end
    return A.Number(main) and main or fallback
  end
  local own=A.Number(raw.x) and A.Number(raw.y)
  local out={size=pick(raw.size,24,128,d.size,64),opacity=pick(raw.opacity,.2,1,d.opacity,1),own=own,
    x=own and raw.x or A.Number(d.x) and d.x or 0,y=own and raw.y or A.Number(d.y) and d.y or 0}
  if placeOnly then return out end
  out.style,out.colors=(raw.style=="modern" or raw.style=="classic") and raw.style or d.iconStyle,self:CombatGridSettings().colors
  return out
end
local function position(self,f,g)
  local x,y,size=g.x,g.y,g.size
  f:SetSize(size,size); f:ClearAllPoints(); f:SetPoint("CENTER",UIParent,"CENTER",x,y)
  f:SetAlpha(g.opacity)
  f:SetFrameStrata(self:GameplayStrata("cleanse")); f:SetClampedToScreen(true)
end

-- GetAuraSlotFrame is used only out of combat. Keep cosmetic resources, never
-- aura data, visibility observations or a retained native button reference.
-- All decoration belongs to the native indicator. It follows its visibility
-- without querying the aura, taking mouse input or resizing a secure button.
local function selfBands(parent,v,size)
  if not v.kindShade then
    local function band(top)
      local t=parent:CreateTexture(nil,"OVERLAY",nil,-1)
      local side=top and "TOP" or "BOTTOM"
      t:SetPoint(side.."LEFT",parent,side.."LEFT",2,top and -2 or 2)
      t:SetPoint(side.."RIGHT",parent,side.."RIGHT",-2,top and -2 or 2)
      t:SetHeight(top and 17 or 18); t:SetColorTexture(.012,.025,.05,top and .76 or .93)
      return t
    end
    v.kindShade=band(true); v.backing=band(false)
  end
  v.kindShade:SetShown(size>=48)
  v.backing:SetHeight(size<40 and 14 or 18)
end

function B:CleanseCue(parent,v,size,side)
  if not v.cue then
    v.cue=parent:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    v.cue:SetPoint("BOTTOMRIGHT",parent,"BOTTOMRIGHT",-2,2)
    v.cue:SetShadowColor(0,0,0,1); v.cue:SetShadowOffset(1,-1)
    v.cueShade=parent:CreateTexture(nil,"OVERLAY",nil,-1)
    v.cueShade:SetPoint("TOPLEFT",v.cue,"TOPLEFT",-1,1)
    v.cueShade:SetPoint("BOTTOMRIGHT",v.cue,"BOTTOMRIGHT",0,0)
    v.cueShade:SetColorTexture(.012,.025,.05,.94)
  end
  v.cue:SetText(side==1 and "L" or "R")
  local font,_,flags=v.cue:GetFont()
  if font then v.cue:SetFont(font,math.max(8,math.min(12,size*.45)),flags) end
end

local function decorate(button,size,entry,priority,options,v)
  options=options or {}; v=v or {}
  button:ClearAllPoints(); button:SetAllPoints(button:GetParent())
  button:SetFrameLevel(button:GetParent():GetFrameLevel()+priority+2)
  if not v.icon then v.icon=button:CreateTexture(nil,"ARTWORK"); v.icon:SetAllPoints(); button:SetIcon(v.icon) end
  B:ApplyIconStyle(button,v.icon,options.style or B.db.iconStyle)
  button:ClearDispelTypeTextures()
  local colorMap
  if options.colors and type(CreateColor)=="function" then
    colorMap={}; for kind,c in pairs(options.colors) do colorMap[kind]=CreateColor(c[1],c[2],c[3],1) end
  end
  v.borders=v.borders or {}
  for i,edge in ipairs({{"TOPLEFT","TOPRIGHT"},{"BOTTOMLEFT","BOTTOMRIGHT"},{"TOPLEFT","BOTTOMLEFT"},{"TOPRIGHT","BOTTOMRIGHT"}}) do
    local border=v.borders[i]
    if not border then
      border=button:CreateTexture(nil,"OVERLAY"); border:SetPoint(edge[1],button,edge[1]); border:SetPoint(edge[2],button,edge[2])
      if i<=2 then border:SetHeight(2) else border:SetWidth(2) end
      border:SetColorTexture(1,1,1,1); v.borders[i]=border
    end
    button:AddDispelTypeTexture(border,{showWhenHarmful=true,showWhenHelpful=false,
      showWithoutDispelType=false,style=Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset,customDispelColorMap=colorMap})
  end
  if options.compact then
    B:CleanseCue(button,v,size,entry.button)
  else
    selfBands(button,v,size)
    if not v.caption then
      v.caption=button:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); v.caption:SetPoint("BOTTOM",0,5)
      v.kind=button:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); v.kind:SetPoint("TOP",0,-5)
      v.kind:SetShadowColor(0,0,0,1); v.kind:SetShadowOffset(1,-1)
    end
    v.caption:SetText(size<40 and (entry.button==1 and "L" or "R") or text(entry.button==1 and "Left click" or "Right click"))
    v.kind:SetText(text(entry.kind)); v.kind:SetShown(size>=48)
  end
  return v
end

function B:CombatCleansePlanKey(plan)
  local parts={}
  for _,p in ipairs(plan) do parts[#parts+1]=p.kind..":"..p.id..":"..p.name end
  local exclusions={}
  for id in pairs(self.CleanseBuiltInNever) do if not self:CleanseBuiltInAllowed()[id] then exclusions[#exclusions+1]=id end end
  table.sort(exclusions); for _,id in ipairs(exclusions) do parts[#parts+1]=tostring(id) end
  return table.concat(parts,"|")
end

-- Debuffs are hidden from addons in combat, so BuffTap cannot choose between two cleanses for you. When the
-- game says there was nothing to remove and the other mouse button has another cleanse, it says so.
function B:NoteCombatCleanseClick(root,button)
  self.combatCleanseClick=nil
  if not A.Combat() or button~="LeftButton" and button~="RightButton" then return end
  if root:GetAttribute("*spell1")==root:GetAttribute("*spell2") then return end
  self.combatCleanseClick={button=button,at=GetTime(),spell=root:GetAttribute(button=="LeftButton" and "*spell1" or "*spell2")}
end
function B:CombatCleanseError(message)
  local c=self.combatCleanseClick; local now=GetTime()
  if not A.Combat() then self.combatCleanseClick=nil; return end
  if not c then return end
  -- Any answer ends the wait, also one that cannot be read. The next error is not about this click.
  self.combatCleanseClick=nil
  if now-c.at>1 or not A.Text(message) or not A.Text(SPELL_FAILED_NOTHING_TO_DISPEL) or message~=SPELL_FAILED_NOTHING_TO_DISPEL then return end
  if self.combatCleanseHintAt and now-self.combatCleanseHintAt<2 then return end
  self.combatCleanseHintAt=now
  local hint=text(c.button=="LeftButton" and "Nothing to remove with a left click. If the debuff is still there, try a right click." or "Nothing to remove with a right click. If the debuff is still there, try a left click.")
  local frame=UIErrorsFrame or DEFAULT_CHAT_FRAME
  if frame and type(frame.AddMessage)=="function" then pcall(frame.AddMessage,frame,hint,1,.82,0) end
end

function B:ConfigureCombatCleanseButton(root,unit,plan,size,options)
  if A.Combat() then return end
  root:SetAttribute("unit",unit); root:SetAttribute("useOnKeyDown",false)
  root:SetAttribute("checkselfcast",false); root:SetAttribute("checkfocuscast",false); root:SetAttribute("checkmouseovercast",false)
  for i=1,2 do root:SetAttribute("*type"..i,nil); root:SetAttribute("*spell"..i,nil) end
  for _,action in ipairs(plan) do root:SetAttribute("*type"..action.button,"spell"); root:SetAttribute("*spell"..action.button,action.id) end
  -- With only one button in use the other one casts the same, so there is no wrong button.
  for i=1,2 do
    local other=root:GetAttribute("*spell"..(3-i))
    if root:GetAttribute("*type"..i)==nil and other~=nil then root:SetAttribute("*type"..i,"spell"); root:SetAttribute("*spell"..i,other) end
  end
  root.cleansePlan=plan
  root:RegisterForClicks("LeftButtonUp","RightButtonUp")
  if not root.cleanseInputHooked then
    root.cleanseInputHooked=true
    root:HookScript("PreClick",function(self,button) B:NoteCombatCleanseClick(self,button) end)
    root:HookScript("PostClick",function(_,button,down)
      if down then return end
      B.combatCleanseInputCount=(B.combatCleanseInputCount or 0)+1
      B.combatCleanseLastInput=A.Text(button) and button or "unreadable"; B.combatCleanseLastUnit=unit
    end)
  end
  local c=root.container
  if not c then
    c=CreateFrame("AuraContainer",nil,root,"CustomAuraContainerTemplate"); root.container=c
    c:SetAllPoints(root); c:EnableMouse(false); root.cleanseSlots={}; root.cleanseVisuals={}
  end
  assert(type(c.AddAuraSlot)=="function" and type(c.GetAuraSlotFrame)=="function" and type(c.SetAuraSlotEnabled)=="function" and type(c.SetAuraSlotCandidateFilters)=="function")
  local excluded,active={},{}
  for id in pairs(self.CleanseBuiltInNever) do if not self:CleanseBuiltInAllowed()[id] then excluded[id]=true end end
  for index,entry in ipairs(plan) do
    local prepared=entry; local key="BUFFTAP_SELF_"..entry.kind; active[entry.kind]=true
    local filters={includeDispelTypes={[entry.kind]=true},excludeSpellIDs=excluded}
    if not root.cleanseSlots[entry.kind] then
      c:AddAuraSlot(key,"HARMFUL",{sortMethod=0,sortDirection=0,candidateFilters=filters,
        initializeFrame=function(ab)
          if A.Combat() then
            B.combatCleanseLateInitialization=true; B.combatCleanseSignature=nil; B.combatGridSignature=nil; B.combatGridLayoutKey=nil
            return
          end
          root.cleanseVisuals[prepared.kind]=decorate(ab,size,prepared,index,options)
          ab:SetCancelAuraButtons(nil); ab:EnableMouse(false)
        end})
      root.cleanseSlots[entry.kind]=key
      assert(root.cleanseVisuals[entry.kind],"native cleanse initialization incomplete")
    else
      c:SetAuraSlotCandidateFilters(key,filters)
      local ab=c:GetAuraSlotFrame(key); assert(ab,"native cleanse slot unavailable")
      root.cleanseVisuals[entry.kind]=decorate(ab,size,prepared,index,options,root.cleanseVisuals[entry.kind])
      ab:SetCancelAuraButtons(nil); ab:EnableMouse(false)
    end
    c:SetAuraSlotEnabled(key,true)
  end
  for kind,key in pairs(root.cleanseSlots) do if not active[kind] then c:SetAuraSlotEnabled(key,false) end end
  c:SetUnit(unit); c:SetEnabled(true); c:Show()
end

function B:SyncCombatCleanse()
  if not self:ModuleOn("combatcleanse") then return end
  if not self.db or A.Combat() then return end
  local d=self.db
  local preview=self.combatCleansePreview
  if preview and preview:IsShown() then
    self:PlaceCombatCleansePreview()
  end
  if not d.enabled or d.combatCleanse~=true then
    retire(self); self.combatCleanseSignature=nil; self.combatCleanseError=nil; self.combatCleanseErrorDetail=nil; return
  end
  local plan=self:CombatCleansePlan()
  local g=self:CombatSelfSettings(); local size=g.size; local colors={}
  for _,kind in ipairs(ORDER) do for _,v in ipairs(g.colors[kind]) do colors[#colors+1]=v end end
  local look=tostring(size).."|"..tostring(g.style).."|"..table.concat(colors,",")
  local signature={look,tostring(g.x),tostring(g.y),tostring(g.opacity),self:GameplayStrata("cleanse")}
  signature[#signature+1]=self:CombatCleansePlanKey(plan)
  signature=table.concat(signature,"|")
  if self.combatCleanseSignature==signature then return end
  self.combatCleanseError=nil; self.combatCleanseErrorDetail=nil
  if #plan==0 then retire(self); self.combatCleanseError=text("No learned cleanse spell for the selected types."); return end
  local root
  local ok,setupError=pcall(function()
    assert(type(RegisterStateDriver)=="function" and type(UnregisterStateDriver)=="function")
    assert(Enum and Enum.CustomAuraButtonDispelTypeTextureStyle and Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset)
    root=self.combatCleansePool
    if not root then
      root=CreateFrame("Button",nil,UIParent,"SecureActionButtonTemplate,SecureHandlerStateTemplate"); self.combatCleansePool=root
    end
    root:Hide(); root:EnableMouse(true)
    position(self,root,g)
    local visualKey=look.."|"..self:CombatCleansePlanKey(plan)
    if root.cleanseVisualKey~=visualKey then
      self:ConfigureCombatCleanseButton(root,"player",plan,size,{style=g.style,colors=g.colors}); root.cleanseVisualKey=visualKey
    else root.container:SetEnabled(true) end
    RegisterStateDriver(root,"visibility",VISIBILITY)
    self.combatCleanseSignature=signature
  end)
  if not ok then
    if root then
      pcall(UnregisterStateDriver,root,"visibility"); pcall(root.Hide,root)
      if root.container then pcall(root.container.SetEnabled,root.container,false) end
    end
    self.combatCleanseFrame=nil; self.combatCleanseSignature=nil
    self.combatCleanseError=text("Combat cleanse setup unavailable on this client.")
    self.combatCleanseErrorDetail=A.Text(setupError) and setupError:sub(1,250) or "unreadable setup error"
    return
  end
  self.combatCleanseFrame=root
end

function B:PreviewCombatCleanse()
  if not self:ModuleOn("combatcleanse") then return end
  if A.Combat() then return end
  self:SyncCombatCleanse()
  local f=self.combatCleansePreview
  if f and f:IsShown() then f:Hide(); return end
  if not f then
    f=CreateFrame("Frame",nil,UIParent); f:EnableMouse(false)
    f.icon=f:CreateTexture(nil,"ARTWORK"); f.icon:SetAllPoints(); f.icon:SetTexture("Interface\\Icons\\Spell_Holy_DispelMagic")
    f.caption=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    f.caption:SetPoint("BOTTOM",0,5)
    f.kind=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); f.kind:SetPoint("TOP",0,-5)
    local label=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    label:SetPoint("TOP",f,"BOTTOM",0,-5); label:SetText(text("Preview"))
    self.combatCleansePreview=f
  end
  local first=self:CombatCleansePlan()[1]
  f.first=first and first.kind or "Magic"
  f.side=first and first.button or 1
  f.kind:SetText(text(first and first.kind or "Preview"))
  self:PlaceCombatCleansePreview(); f:Show()
end
function B:PlaceCombatCleansePreview()
  local f=self.combatCleansePreview; if not f or A.Combat() then return end
  local g=self:CombatSelfSettings(); position(self,f,g); self:ApplyIconStyle(f,f.icon,g.style); self:ColorCombatCleanseSample(f,g.colors[f.first or "Magic"])
  selfBands(f,f,g.size); f.kind:SetShown(g.size>=48)
  f.caption:SetText(g.size<40 and (f.side==2 and "R" or "L") or text(f.side==2 and "Right click" or "Left click"))
end
function B:ColorCombatCleanseSample(f,color)
  if not f.edges then
    f.edges={}
    for i,edge in ipairs({{"TOPLEFT","TOPRIGHT"},{"BOTTOMLEFT","BOTTOMRIGHT"},{"TOPLEFT","BOTTOMLEFT"},{"TOPRIGHT","BOTTOMRIGHT"}}) do
      local t=f:CreateTexture(nil,"OVERLAY"); t:SetPoint(edge[1]); t:SetPoint(edge[2]); if i<=2 then t:SetHeight(2) else t:SetWidth(2) end; f.edges[i]=t
    end
  end
  for _,t in ipairs(f.edges) do t:SetColorTexture(color[1],color[2],color[3],1) end
end
function B:SetCombatSelfSetting(key,value)
  if A.Combat() then return false end
  if type(self.db.combatSelf)~="table" then self.db.combatSelf={} end
  self.db.combatSelf[key]=value; self:SyncCombatCleanse(); self:UpdateCombatSelfOptions(); return true
end

-- Move reminders. The icon gets its own handle once it has its own place, or when you ask to move it;
-- until then it sits exactly on the main icon and moves with it.
function B:ShowCombatSelfMover()
  if not self:ModuleOn("combatcleanse") then return end
  if A.Combat() or not self.db then return end
  local f=self.editCombatSelf
  if not f then
    f=CreateFrame("Frame",nil,UIParent); self.editCombatSelf=f; f:SetFrameStrata("DIALOG"); f:SetFrameLevel(60); f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton"); f:SetClampedToScreen(true)
    f.icon=f:CreateTexture(nil,"ARTWORK"); f.icon:SetAllPoints(); f.icon:SetTexture("Interface\\Icons\\Spell_Holy_DispelMagic")
    f.caption=f:CreateFontString(nil,"OVERLAY","GameFontNormalSmall"); f.caption:SetPoint("BOTTOM",f,"TOP",0,6); f.caption:SetText(text("Self-cleanse: drag to move"))
    f:SetScript("OnDragStart",function(s) if not A.Combat() then s.dragging=true; s:StartMoving() end end)
    f.savePosition=function(s)
      s:StopMovingOrSizing(); s.dragging=false; if A.Combat() then return end
      local x,y=s:GetCenter(); local cx,cy=UIParent:GetCenter()
      if A.Number(x) and A.Number(y) and A.Number(cx) and A.Number(cy) then
        if type(B.db.combatSelf)~="table" then B.db.combatSelf={} end
        B.db.combatSelf.x=x-cx; B:SetCombatSelfSetting("y",y-cy)
      end
    end
    f:SetScript("OnDragStop",f.savePosition)
  end
  local g=self:CombatSelfSettings(); f:SetSize(g.size,g.size); f:ClearAllPoints(); f:SetPoint("CENTER",UIParent,"CENTER",g.x,g.y)
  self:ApplyIconStyle(f,f.icon,g.style); self:ColorCombatCleanseSample(f,g.colors.Magic); f:Show()
end
local showMovers=B.ShowEditMovers
function B:ShowEditMovers(...)
  showMovers(self,...)
  local wanted=self.moveCombatSelf; self.moveCombatSelf=nil
  if wanted or self.db.combatCleanse==true and self:CanCleanseAnything() and self:CombatSelfSettings().own then self:ShowCombatSelfMover() end
end
local hideMovers=B.HideEditMovers
function B:HideEditMovers(enteringCombat,...)
  local f=self.editCombatSelf
  if f then if f.dragging and not enteringCombat and not A.Combat() then f.savePosition(f) end; f:StopMovingOrSizing(); f.dragging=false; f:Hide() end
  hideMovers(self,enteringCombat,...)
end

local build=B.BuildCleansePage
function B:BuildCleansePage(ui,...)
  build(self,ui,...)
  if not self:ModuleOn("combatcleanse") then return end
  local f=self.options; if not f or not f.cleanseBorder then return end
  local p=f.cleansePanes and f.cleansePanes.combat or f.cleanseBorder:GetParent()
  f.combatCleanse=ui.check(p,"Yourself",28,-137,function(c)
    if A.Combat() then return end
    B.db.combatCleanse=c:GetChecked()==true; B:SyncCombatCleanse(); B:UpdateCleansePage(); B:UpdateNavStatus()
  end)
  f.combatCleanse:HookScript("OnEnter",function(s)
    B.OptionsTheme.Tooltip(s,text("Combat cleansing: yourself"),text("Self-targeted combat cleansing, including while grouped. Follow the Left click or Right click label. The invisible click area stays active throughout combat, even without a warning. Change its look and place with Icon settings; your normal binding is unchanged.").."\n\n"..text(B.CombatCleanseSafetyText),B.combatCleanseError or nil)
  end)
  f.combatCleanse:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  -- One set of options at a time below the two switches, each with its own preview.
  f.combatSections={}; f.combatSectionButtons={}
  for i,spec in ipairs({{"self","Icon settings"},{"grid","Frame settings"}}) do
    local key=spec[1]
    local pane=CreateFrame("Frame",nil,p); pane:SetAllPoints(p); pane:Hide(); f.combatSections[key]=pane
    local b=ui.flatButton(p,spec[2],404+(i-1)*146,-137,138,function() B:SetCombatSection(key) end); b:SetHeight(24)
    b.navStyle="segment"; f.combatSectionButtons[key]=b
  end
  f.combatSelfButton,f.combatSelfPane=f.combatSectionButtons.self,f.combatSections.self
  local T,s=B.OptionsTheme,f.combatSelfPane
  local function section(title,x,y,w,h)
    ui.card(s,x,y,w,h); local fs=ui.label(s,title,x+16,y-14,"GameFontNormalSmall",w-32); fs.sectionRight=x+w-16; T.SectionTitle(fs)
  end
  local c={colorButtons={}}; f.combatSelfUI=c
  section("Self-cleanse icon",12,-198,410,190)
  local function slider(key,title,y,low,high,unit,by)
    ui.label(s,title,28,y,"GameFontHighlightSmall",116)
    local v=ui.slider(s,low,high,1,246,function(n) return tostring(n).." "..unit end,function(_,n) B:SetCombatSelfSetting(key,n/by) end)
    v:SetPoint("TOPLEFT",154,y+4); v.by=by; c[key]=v
  end
  slider("size","Size",-241,24,128,"px",1); slider("opacity","Opacity",-277,20,100,"%",100)
  ui.label(s,"Style",28,-314,"GameFontHighlightSmall",110)
  c.style=ui.selector(s,"",154,-307,246,function() return {{key="modern",name="Modern square"},{key="classic",name="Classic"}} end,function(key) B:SetCombatSelfSetting("style",key) end)
  ui.label(s,"It matches your main buff icon until you change something here.",28,-346,"GameFontDisableSmall",372)
  section("Debuff colors",12,-402,410,118)
  ui.label(s,"Shared with the party and raid frames.",28,-440,"GameFontDisableSmall",118)
  for i,kind in ipairs({"Magic","Curse","Poison","Disease"}) do
    local b=ui.button(s,kind,154+((i-1)%2)*128,-438-math.floor((i-1)/2)*36,118,function() B:OpenCombatGridColor(kind) end)
    b.swatch=b:CreateTexture(nil,"OVERLAY"); b.swatch:SetSize(12,12); b.swatch:SetPoint("LEFT",6,0); c.colorButtons[kind]=b
  end
  section("Preview",438,-198,266,322)
  local host=CreateFrame("Frame",nil,s); host:SetPoint("TOPLEFT",450,-238); host:SetSize(242,200); host:EnableMouse(false)
  local v=CreateFrame("Frame",nil,host); c.preview=v; v:SetPoint("CENTER"); v:EnableMouse(false)
  v.icon=v:CreateTexture(nil,"ARTWORK"); v.icon:SetAllPoints(); v.icon:SetTexture("Interface\\Icons\\Spell_Holy_DispelMagic")
  v.kind=v:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); v.kind:SetPoint("TOP",0,-5)
  v.caption=v:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); v.caption:SetPoint("BOTTOM",0,5)
  ui.label(s,"Shown at its real size.",452,-448,"GameFontDisableSmall",240)
  f.combatCleansePreviewButton=ui.button(s,"Self preview",502,-478,138,function() B:PreviewCombatCleanse() end)
  f.combatCleansePreviewButton:SetHeight(24)
  f.combatCleansePreviewButton:HookScript("OnEnter",function(b)
    T.Tooltip(b,text("Preview"),text("Shows your self-cleanse icon at its own size and place. This preview cannot cast."),B.combatCleanseErrorDetail or B.combatCleanseError)
  end)
  f.combatCleansePreviewButton:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  section("Position",12,-534,692,68)
  ui.label(s,"It sits on your main buff icon until you move it.",28,-568,"GameFontDisableSmall",280)
  c.move=ui.button(s,"Move icon",322,-563,170,function()
    if A.Combat() then return end
    -- Only this move gets the handle, even when the move is refused.
    B.moveCombatSelf=true; B:MoveAllFrames("cleanse-combat"); B.moveCombatSelf=nil
  end)
  c.reset=T.Confirm(ui.button(s,"Match my main icon",504,-563,182,function()
    if A.Combat() then return end
    B.db.combatSelf={}; B:SyncCombatCleanse(); B:UpdateCombatSelfOptions()
  end))
  self:UpdateCombatSelfOptions(); self:SetCombatSection()
end
-- Without a choice, opens on whichever of the two you use.
function B:SetCombatSection(key)
  local f=self.options; if not f or not f.combatSections then return end
  if key then self.combatSection=key end
  local able=self:CanCleanseAnything()
  local shown=able and (self.combatSection or self.db.combatCleanse==true and self.db.combatCleanseGroup~=true and "self") or "grid"
  for name,pane in pairs(f.combatSections) do
    pane:SetShown(name==shown); f.combatSectionButtons[name]:SetShown(able); B.OptionsTheme.Navigation(f.combatSectionButtons[name],name==shown)
  end
end
function B:UpdateCombatSelfOptions()
  local c=self.options and self.options.combatSelfUI; if not c or not self.db then return end
  local g=self:CombatSelfSettings()
  for _,key in ipairs({"size","opacity"}) do local s=c[key]; s.silent=true; s:SetValue(math.floor(g[key]*s.by+.5)); s.silent=nil end
  c.style:SetText(text(g.style=="modern" and "Modern square" or "Classic"))
  for kind,b in pairs(c.colorButtons) do
    local color=g.colors[kind]; b.swatch:SetColorTexture(color[1],color[2],color[3],1)
    b:SetEnabled(ColorPickerFrame and type(ColorPickerFrame.SetupColorPickerAndShow)=="function" or false)
  end
  local v,first=c.preview,self:CombatCleansePlan()[1]; local kind=first and first.kind or "Magic"
  v:SetSize(g.size,g.size); v:SetAlpha(g.opacity); self:ApplyIconStyle(v,v.icon,g.style); self:ColorCombatCleanseSample(v,g.colors[kind])
  selfBands(v,v,g.size)
  local side=first and first.button==2 and "Right click" or "Left click"
  v.caption:SetText(g.size<40 and (side=="Right click" and "R" or "L") or text(side)); v.kind:SetText(text(kind)); v.kind:SetShown(g.size>=48)
end
local update=B.UpdateCleansePage
function B:UpdateCleansePage(...)
  update(self,...)
  local f=self.options
  if f and f.combatCleanse then
    f.combatCleanse:SetShown(self:CanCleanseAnything()); f.combatCleanse:SetChecked(self.db.combatCleanse==true)
    self:UpdateCombatSelfOptions(); self:SetCombatSection()
    if self.combatCleanseError then f.combatCleansePreviewButton:SetText(text("Setup unavailable"))
    else f.combatCleansePreviewButton:SetText(text("Self preview")) end
  end
end

function B:StartCombatCleanseEvents()
  B:RegisterRefreshHook("after",function(self)
    if self.db and not A.Combat() then self:SyncCombatCleanse() end
  end)
  local events=CreateFrame("Frame")
  for _,event in ipairs({"PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_ENTERING_WORLD","SPELLS_CHANGED","GROUP_ROSTER_UPDATE","UI_ERROR_MESSAGE"}) do events:RegisterEvent(event) end
  for _,event in ipairs({"UNIT_SPELLCAST_SUCCEEDED","UNIT_SPELLCAST_SENT","UNIT_SPELLCAST_FAILED"}) do if events.RegisterUnitEvent then events:RegisterUnitEvent(event,"player") else events:RegisterEvent(event) end end
    events:SetScript("OnEvent",function(_,event,unit,message,spell,sent)
    -- A cast that worked was not the wrong button, and a later error belongs to something else.
    if event=="UNIT_SPELLCAST_SUCCEEDED" then if A.Text(unit) and unit=="player" then B.combatCleanseClick=nil end; return end
    -- So does a try with any other spell.
    if event=="UNIT_SPELLCAST_SENT" or event=="UNIT_SPELLCAST_FAILED" then
      local c,id=B.combatCleanseClick,event=="UNIT_SPELLCAST_SENT" and sent or spell
      if c and A.Text(unit) and unit=="player" and A.Number(id) and A.Number(c.spell) and id~=c.spell then B.combatCleanseClick=nil end; return
    end
    if event=="UI_ERROR_MESSAGE" then B:CombatCleanseError(message); return end
    if event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_REGEN_ENABLED" then B.combatCleanseClick=nil end
    if event=="PLAYER_REGEN_DISABLED" then
      if B.combatCleansePreview then B.combatCleansePreview:StopMovingOrSizing(); B.combatCleansePreview:Hide() end
      return
    end
    if not A.Combat() then B:SyncCombatCleanse() end
  end)
  B.combatCleanseEvents=events
end
-- No aura lookup, slot access or protected writes: safe to include in Full check-up.
function B:CombatCleanseProbeLines()
  return {"Combat self-cleanse: enabled="..tostring(self.db and self.db.combatCleanse==true)..
    " | prepared="..tostring(self.combatCleanseFrame~=nil).." | invisible hit area during combat | self only",
    "Combat cleanse input: count="..tostring(self.combatCleanseInputCount or 0).." | last="..tostring(self.combatCleanseLastInput or "none"),
    "Native setup: late initialization="..tostring(self.combatCleanseLateInitialization==true).." | "..(self.combatCleanseErrorDetail or self.combatCleanseError or "no setup error recorded")}
end
