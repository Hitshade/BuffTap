-- This Source Code Form is subject to the terms of the Mozilla Public
-- License, v. 2.0. If a copy of the MPL was not distributed with this
-- file, You can obtain one at https://mozilla.org/MPL/2.0/.

local _,B=...
local A=B.API
local T=B.OptionsTheme
local function L(key,...) return B:Text(key,...) end
local roleSelfChoices={{key="role",name="Follow my role"},{key="include",name="Always include me"},{key="skip",name="Skip me"}}
local TAB={Buffs=1,Groups=2,Target=3,Nearby=4,Consumables=5,Camping=6,Weapons=7,Appearance=8,Helpers=9,Profiles=10,Diagnostics=11,PatchNotes=12,Blacklist=13,Cleanse=14,Supplies=15,Situational=16,Features=17,GroupCheck=18}
local TAB_NAMES={"My buffs","Groups","Target","Nearby","Consumables","Camping","Weapons","Customization","Conveniences","Profiles","Diagnostics","Patch notes","Blacklist","Cleanse","Supplies","Situational","Features","Group check"}
local OPTIONS_WIDTH,OPTIONS_HEIGHT=932,936
-- Page area inside the window: right of the 196 px sidebar, below the 120 px header, above the footer.
-- 1.32: the banner is kept but slimmer (86 px instead of 120), so every page starts 34 px higher.
B.OptionsHeaderHeight=86
B.OptionsPageLeft,B.OptionsPageTop,B.OptionsPageRight,B.OptionsPageBottom=208,-98,-12,40
local ICON_PATH="Interface\\AddOns\\BuffTap\\Media\\BuffTapIcon"

local function label(parent,text,x,y,font,width)
  local fs=parent:CreateFontString(nil,"OVERLAY",T.FontName(font or "GameFontNormal"))
  fs:SetPoint("TOPLEFT",x,y)
  if width then fs:SetWidth(width); fs:SetJustifyH("LEFT"); fs:SetWordWrap(true) end
  fs:SetText(L(text)); fs.optionsLabel=true; fs.optionsTitle=font=="GameFontNormalLarge"; fs.optionsMuted=font=="GameFontDisableSmall"
  T.Track(fs,"label")
  if font=="GameFontDisableSmall" then fs:SetTextColor(unpack(T.muted)) end
  return fs
end

local function line(parent,y)
  local t=parent:CreateTexture(nil,"ARTWORK")
  t.optionsDecoration=true; T.Track(t,"rule"); t:SetColorTexture(unpack(T.rule)); t:SetPoint("TOPLEFT",18,y); t:SetPoint("TOPRIGHT",-18,y); t:SetHeight(1)
  return t
end

local function noTile() return setmetatable({edges={}},{__index=function() return function() end end}) end
local function card(parent,x,y,width,height)
  return T.Card(parent,x,y,width,height)
end

local function fitButtonText(control,width)
  local text=control:GetFontString()
  if not text or not text.GetStringWidth or not text.GetFont then return end
  local measured=text:GetStringWidth()
  local font,size,flags=text:GetFont()
  if type(measured)=="number" and measured>width-16 and type(size)=="number" then
    text:SetFont(font,math.max(8,size*(width-16)/measured),flags)
  end
  text:SetWordWrap(false)
end

local function flatButton(parent,text,x,y,w,fn)
  local b=CreateFrame("Button",nil,parent,"BackdropTemplate")
  b:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
  b:SetBackdropColor(unpack(T.control)); b:SetBackdropBorderColor(unpack(T.border))
  T.Button(b)
  b:SetSize(w or 110,26); b:SetPoint("TOPLEFT",x,y); b:SetText(L(text)); b:SetScript("OnClick",fn)
  fitButtonText(b,w or 110)
  return b
end

-- Action controls share the same visual treatment as selectors and navigation.
local function button(parent,text,x,y,w,fn)
  return flatButton(parent,text,x,y,w,fn)
end
local function arrowButton(parent,text,x,y,w,fn)
  local b=flatButton(parent,text,x,y,w,fn); b:SetBackdropColor(1,1,1,.04); b:SetBackdropBorderColor(1,1,1,.08)
  return b
end

-- One selector convention: explicit choices, a visible arrow and toggle-to-close.
local function selector(parent,text,x,y,width,choices,onSelect,searchable,size)
  local scrollable=searchable==true or searchable=="scroll"
  searchable=searchable==true
  local control,menu,render
  -- Scrolling lists follow their box's width; searchable lists keep room for the search field.
  -- size: {width=,rows=} for lists that are much longer than usual.
  local menuWidth=size and size.width or searchable and 340 or scrollable and math.max(width,160) or width
  local visibleRows=size and size.rows or searchable and 7 or 5
  control=flatButton(parent,text,x,y,width,function()
    if A.Combat() then return end
    if menu:IsShown() then menu:Hide(); return end
    if B.options and B.options.activeSelector and B.options.activeSelector~=menu and B.options.activeSelector~=control.ownerPanel then B.options.activeSelector:Hide() end
    if B.options then B.options.activeSelector=control.ownerPanel or menu end
    if menu.search then menu.loading=true; menu.search:SetText(""); menu.loading=nil end
    menu.openAtSelection=true; render(); menu:Show()
    if menu.scroll then menu.scroll:UpdateScrollChildRect(); T.ScrollTo(menu.scroll,menu.openScrollOffset or 0,true) end
  end)
  control.arrow=control:CreateTexture(nil,"OVERLAY"); control.arrow:SetSize(16,16); control.arrow:SetPoint("RIGHT",-4,0)
  control.arrow:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
  local textRegion=control:GetFontString()
  if textRegion then textRegion:ClearAllPoints(); textRegion:SetPoint("LEFT",10,0); textRegion:SetPoint("RIGHT",-26,0) end
  menu=CreateFrame("Frame",nil,parent,"BackdropTemplate"); control.menu=menu
  menu:SetPoint("TOPLEFT",control,"BOTTOMLEFT",0,-2); menu:SetFrameStrata("TOOLTIP"); menu:SetClampedToScreen(true)
  menu:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
  menu:SetBackdropColor(unpack(T.menu)); menu:SetBackdropBorderColor(unpack(T.border)); menu.rows={}; menu:Hide()
  render=function()
    local all=choices(); local entries={}
    local fold=B.SearchFold and function(s) return B:SearchFold(s) end or function(s) return string.lower(s or "") end
    local query=searchable and fold(menu.search:GetText() or "") or ""
    for _,entry in ipairs(all) do
      local haystack=entry.name.." "..L(entry.name)..(entry.source and (" "..L(entry.source)) or "")..(entry.searchTerms and (" "..entry.searchTerms) or "")
      if query=="" or string.find(fold(haystack),query,1,true) then entries[#entries+1]=entry end
    end
    -- Optional headings that open and close. control.sections holds which are open. A search looks through all of them.
    local grouped=control.sections and query==""
    if grouped then
      local flat,bySection,order={},{},{}
      for _,entry in ipairs(entries) do
        local section=entry.section
        if not section then flat[#flat+1]=entry
        else if not bySection[section] then bySection[section]={}; order[#order+1]=section end; table.insert(bySection[section],entry) end
      end
      for _,section in ipairs(order) do
        local open=control.sections[section]==true
        flat[#flat+1]={header=section,name=L(section).." ("..#bySection[section]..")",icon=open and "Interface\\Buttons\\UI-MinusButton-Up" or "Interface\\Buttons\\UI-PlusButton-Up"}
        if open then for _,entry in ipairs(bySection[section]) do flat[#flat+1]=entry end end
      end
      entries=flat
    end
    if control.showTip and GameTooltip and menu.tipRow and (not GameTooltip.IsOwned or GameTooltip:IsOwned(menu.tipRow)) then GameTooltip:Hide() end
    menu.tipRow=nil
    local count=#entries
    local top=searchable and 34 or 4
    menu:SetSize(menuWidth,top+(scrollable and math.max(28,math.min(visibleRows,count)*28) or count*28)+4)
    if scrollable then
      menu.content:SetHeight(math.max(1,count*28)); menu.scroll.optionsScrollRange=math.max(0,(count-visibleRows)*28)
      menu.empty:SetShown(count==0)
    end
    for _,row in ipairs(menu.rows) do row:Hide() end
    for i=1,count do
      local entry=entries[i]; local row=menu.rows[i]
      if not row then row=flatButton(scrollable and menu.content or menu,"",4,-(scrollable and 0 or top)-(i-1)*28,(scrollable and menuWidth-28 or width)-8,function(btn)
        if A.Combat() then return end
        if btn.entry and btn.entry.header then
          control.sections[btn.entry.header]=not control.sections[btn.entry.header]
          menu.keepScroll=menu.scroll and menu.scroll:GetVerticalScroll() or 0; render()
          if menu.scroll then menu.scroll:UpdateScrollChildRect() end
          return
        end
        if btn.entry and btn.entry.catalogOnly then return end
        onSelect(btn.choice); menu:Hide(); B:Options()
      end); menu.rows[i]=row
        -- Optional tooltip per choice, such as the item a rule would add.
        row:HookScript("OnEnter",function(btn) if control.showTip and btn.entry and not btn.entry.header then menu.tipRow=btn; control.showTip(btn,btn.entry) end end)
        row:HookScript("OnLeave",function(btn) if control.showTip and GameTooltip and (not GameTooltip.IsOwned or GameTooltip:IsOwned(btn)) then GameTooltip:Hide() end end)
        local fs=row:GetFontString(); if fs then fs:ClearAllPoints(); fs:SetPoint("LEFT",8,0); fs:SetPoint("RIGHT",-6,0); fs:SetJustifyH("LEFT") end
      end
      row.choice=entry.key; row.entry=entry; row:SetText((searchable and not grouped and entry.source and L(entry.source)..": " or "")..L(entry.name))
      B:PreviewChoiceFont(row,B.locale==B.clientLocale and entry.font or nil)
      -- Optional icon per choice; text always left-aligned (styling can re-centre it after SetText).
      if entry.icon and not row.icon then row.icon=row:CreateTexture(nil,"ARTWORK"); row.icon:SetSize(18,18); row.icon:SetPoint("LEFT",6,0) end
      if row.icon then row.icon:SetTexture(entry.icon); row.icon:SetShown(entry.icon~=nil) end
      local fs=row:GetFontString()
      if fs then fs:ClearAllPoints(); fs:SetPoint("LEFT",entry.icon and 30 or 8,0); fs:SetPoint("RIGHT",-6,0); fs:SetJustifyH("LEFT") end
      local selected
      if control.getSelection then selected=control.getSelection()==entry.key
      else selected=control:GetText()==row:GetText() or (searchable and control:GetText()==L(entry.name)) end
      local r,g,b=T.accent[1],T.accent[2],T.accent[3]
      if selected and scrollable and menu.openAtSelection then menu.selectionOffset=math.max(0,(i-1-math.floor(visibleRows/2))*28) end
      if selected then row:SetBackdropColor(r*.16+.04,g*.16+.046,b*.16+.056,1); row:SetBackdropBorderColor(r,g,b,.55)
      elseif entry.header then row:SetBackdropColor(1,1,1,.06); row:SetBackdropBorderColor(0,0,0,0)
      else row:SetBackdropColor(0,0,0,0); row:SetBackdropBorderColor(0,0,0,0) end
      row:Show()
    end
    if scrollable and menu.keepScroll then
      T.ScrollTo(menu.scroll,math.min(menu.keepScroll,menu.scroll.optionsScrollRange),true)
    elseif scrollable then
      if menu.openAtSelection then menu.openScrollOffset=menu.selectionOffset or 0 end
      T.ScrollTo(menu.scroll,menu.openAtSelection and (menu.selectionOffset or 0) or 0,true)
    end
    menu.openAtSelection=nil; menu.selectionOffset=nil; menu.keepScroll=nil
  end
  menu:HookScript("OnHide",function() if control.showTip and menu.tipRow and GameTooltip and (not GameTooltip.IsOwned or GameTooltip:IsOwned(menu.tipRow)) then GameTooltip:Hide() end; menu.tipRow=nil end)
  if searchable then
    label(menu,L("Search"),8,-10,"GameFontHighlightSmall")
    menu.search=CreateFrame("EditBox",nil,menu,"InputBoxTemplate"); menu.search:SetSize(menuWidth-84,22); menu.search:SetPoint("TOPLEFT",68,-5); menu.search:SetAutoFocus(false)
    menu.search:SetScript("OnTextChanged",function() if not menu.loading then render() end end)
    menu.search:SetScript("OnEscapePressed",function(box) box:ClearFocus(); menu:Hide() end)
  end
  if scrollable then
    menu.scroll=CreateFrame("ScrollFrame",nil,menu,"UIPanelScrollFrameTemplate")
    T.SmoothWheel(menu.scroll,20)
    menu.scroll:SetPoint("TOPLEFT",4,searchable and -34 or -4); menu.scroll:SetPoint("BOTTOMRIGHT",-28,4)
    menu.content=CreateFrame("Frame",nil,menu.scroll); menu.content:SetSize(menuWidth-32,1); menu.scroll:SetScrollChild(menu.content)
    menu.empty=label(menu.content,L("No matches"),8,-6,"GameFontDisableSmall"); menu.empty:Hide()
  end
  parent:HookScript("OnHide",function() menu:Hide() end)
  T.Selector(control)
  return control
end
local function selectorArrow(control)
  local arrow=control:CreateTexture(nil,"OVERLAY"); arrow:SetSize(16,16); arrow:SetPoint("RIGHT",-4,0)
  arrow:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up"); control.arrow=arrow
  local textRegion=control:GetFontString()
  if textRegion then textRegion:ClearAllPoints(); textRegion:SetPoint("LEFT",30,0); textRegion:SetPoint("RIGHT",-26,0) end
end

local function check(parent,text,x,y,fn,chip)
  local c=CreateFrame("CheckButton",nil,parent,"UICheckButtonTemplate")
  c.visualChip=chip==true or chip=="button"; if chip=="button" then c.chipRadius=5 end
  c:SetSize(24,24); c:SetPoint("TOPLEFT",x,y); c.Text:SetText(L(text)); c:SetScript("OnClick",function(self,...) if A.Combat() then self:SetChecked(not self:GetChecked()); return end; if fn then return fn(self,...) end end); T.Check(c)
  return c
end

-- Small class crest between a class switch and its name, so a grid of classes reads at a glance.
local CLASS_CRESTS="Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES"
local function classCrest(parent,token,size)
  local icon=parent:CreateTexture(nil,"ARTWORK"); icon:SetSize(size or 16,size or 16); icon:SetTexture(CLASS_CRESTS)
  local coords=CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[token]
  if coords then icon:SetTexCoord(unpack(coords)) else icon:Hide() end
  icon.classToken=token
  return icon
end
local function classCheck(c,token)
  local text=c and c.Text; if not text then return c end
  -- Measured from the control's left edge: a switch track is 32 px wide even when the control is smaller.
  local toggle=c.visualCheck and c.visualCheck.toggle
  local left=toggle and 42 or 26
  c.classIcon=classCrest(c,token,18); c.classIcon:SetPoint("LEFT",c,"LEFT",left,0)
  text:ClearAllPoints(); text:SetPoint("LEFT",c.classIcon,"RIGHT",7,0)
  local width=text:GetStringWidth(); local w=c.GetWidth and c:GetWidth()
  if type(width)=="number" and type(w)=="number" then c:SetHitRectInsets(0,-math.min(280,left+25+width-w),0,0) end
  return c
end

local function addHelp(frame,title,body)
  if not frame or type(frame.SetScript)~="function" then return end
  frame.searchTitle=title
  B.optionHelpControls=B.optionHelpControls or setmetatable({},{__mode="k"}); B.optionHelpControls[frame]=title
  frame:SetScript("OnEnter",function(self)
    if not GameTooltip then return end
    T.Tooltip(self,L(title),body and body~="" and L(body) or nil)
  end)
  frame:SetScript("OnLeave",function(self) if GameTooltip and (not GameTooltip.IsOwned or GameTooltip:IsOwned(self)) then GameTooltip:Hide() end end)
end

-- One summary of every resting pause, appended to each of their tooltips so none of them reads as the only switch.
function B:RestingSummary()
  local function state(paused) return L(paused and "paused" or "active") end
  local db=self.db or {}
  return L("While resting: buffs %s, consumables %s, weapons %s, Nearby %s, thanks %s.",state(db.pauseResting==true),state(self:Preference("consumablesPauseResting")==true),state(self:Preference("weaponsPauseResting")==true),state(db.nearbyWhileResting~=true),state(db.helperThanksResting~=true))
end
local function addRestingHelp(frame,title,body)
  addHelp(frame,title,body)
  if not frame or type(frame.SetScript)~="function" then return end
  frame:SetScript("OnEnter",function(self)
    if GameTooltip then T.Tooltip(self,L(title),L(body).."\n\n"..B:RestingSummary()) end
  end)
end

local function markTargetRole()
  local role,name=B:CycleTargetRoleMark()
  if role==false or role==nil then B.Print(L("Select a friendly player first.")); return end
  B.Print(role=="none" and L("%s: role mark cleared.",name or "") or L("%s marked as %s.",name or "",L(role=="TANK" and "Tank" or "Healer")))
  B:Options()
end
local roleHelp="Roles come from, in order: your mark, the group role (role check or the player's own setting), the raid Main Tank assignment, then optionally a tanking stance or form. Click to cycle your target: Tank, Healer, no mark."
local function editbox(parent,x,y,w,numeric)
  local e=CreateFrame("EditBox",nil,parent,"InputBoxTemplate")
  e:SetSize(w or 64,T.ControlHeight or 26); e:SetPoint("TOPLEFT",x,y); e:SetAutoFocus(false); if numeric then e:SetNumeric(true) end
  e:SetJustifyH("CENTER"); T.EditFocus(e)
  return e
end

local function panel(parent)
  local f=CreateFrame("Frame",nil,parent,"BackdropTemplate")
  f:SetPoint("TOPLEFT",B.OptionsPageLeft,B.OptionsPageTop); f:SetPoint("BOTTOMRIGHT",B.OptionsPageRight,B.OptionsPageBottom)
  f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
  f:SetBackdropColor(0,0,0,0); f:SetBackdropBorderColor(0,0,0,0)
  f:Hide()
  return f
end

local function formatSeconds(value)
  value=math.floor((tonumber(value) or 0)+0.5)
  if value<=0 then return L("When gone") end
  if value<60 then return L("%d sec",value) end
  local m=math.floor(value/60); local s=value%60
  if s==0 then return L("%d min",m) end
  return L("%dm %ds",m,s)
end

local function setAndRefresh(key,value)
  if A.Combat() then return end
  if B:SetEditorPreference(key,value) then return end
  B.db[key]=value; B:InitDB(); B.appearance=nil; B:RequestRefresh("setting",0)
  if B.UpdateOptionsPreviews then B:UpdateOptionsPreviews() end
end

local function compactSlider(parent,minValue,maxValue,step,width,formatter,onChange)
  local s=CreateFrame("Slider",nil,parent,"OptionsSliderTemplate")
  s:SetSize(width or 110,16); s:SetMinMaxValues(minValue,maxValue); s:SetValueStep(step)
  if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
  if s.Low then s.Low:Hide() end
  if s.High then s.High:Hide() end
  if s.Text then s.Text:Hide() end
  s.valueText=parent:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
  s.valueText:SetWidth(52); s.valueText:SetJustifyH("CENTER"); s.valueText:SetPoint("LEFT",s,"RIGHT",8,0)
  s:SetScript("OnValueChanged",function(self,value)
    value=math.floor(value/step+0.5)*step
    self.valueText:SetText(formatter(value))
    if self.silent or A.Combat() then return end
    onChange(self,value)
  end)
  s.visualFormatter=formatter; T.StyleSlider(s,minValue,maxValue,step,onChange)
  -- Name the unit the slider changes; the field keeps plain numbers so typing stays simple.
  local unit
  if formatter==formatSeconds then unit="sec"
  else
    local sample=formatter(maxValue)
    if type(sample)=="string" then
      if sample:match("px$") then unit="px" elseif sample:match("%%$") then unit="%" elseif sample:match("%+$") then unit="players" end
    end
  end
  if unit then s:SetUnit(unit) end
  return s
end

local function spellLabel(def)
  if not def then return L("Unavailable") end
  for _,id in ipairs(def.ranks or {}) do
    local name=A.Call(C_Spell and C_Spell.GetSpellName,id)
    if A.Text(name) then return name end
    local info=A.Call(C_Spell and C_Spell.GetSpellInfo,id)
    if A.Public(info) and type(info)=="table" and A.Text(info.name) then return info.name end
  end
  return def.name
end

local function validIcon(icon)
  return (A.Number(icon) and icon>0 and icon~=134400)
    or (A.Text(icon) and not icon:lower():find("inv_misc_questionmark",1,true))
end
local function learnedSpell(def)
  for _,id in ipairs(def and def.ranks or {}) do if A.Known(id) then return true end end
  return false
end
local function unlearnedText()
  return "|cff8e959f"..L("not learned yet").."|r"
end
local function buffIcon(def)
  if not def then return B.NoneIcon end
  -- Display metadata does not require the character to know or cast the spell.
  for _,id in ipairs(def.ranks or {}) do
    local icon=A.Call(C_Spell and C_Spell.GetSpellTexture,id)
    if validIcon(icon) then return icon end
    local info=A.Call(C_Spell and C_Spell.GetSpellInfo,id)
    if A.Public(info) and type(info)=="table" and validIcon(info.iconID) then return info.iconID end
  end
  return validIcon(def.icon) and def.icon or 134400
end


local function blessingName(key)
  if not key or key=="inherit" then return L("Follow buff settings") end
  if key=="skip" then return L("Skip this class") end
  local def=B:FindBuff(key)
  return def and spellLabel(def):gsub("Blessing of ","") or L("Unavailable")
end
local function blessingIcon(key)
  local def=B:FindBuff(key)
  if not def then return B.NoneIcon end
  return buffIcon(def)
end
local function prioritySummary(order)
  local names={}
  for i,key in ipairs(order or {}) do names[#names+1]=i.." "..blessingName(key) end
  return #names>0 and table.concat(names," > ") or L("No blessings selected")
end
-- Match the group's legacy fallback, rather than target-only class suitability.
local function groupDefaultOrder(class,scope)
  local order={}
  local settings=B:SituationPreview(B:EditingGroupContext()=="Raid" and "raid" or "party","buffs")
  for _,def in ipairs(B:ClassList(settings)) do
    if def.kind=="blessing" and not def.singleKey and B:Enabled(def,settings) and B:GroupClassAllowed(def,class,B:EditingGroupContext())
      and (not scope or scope==0 or B:GroupSelected(def,scope,B:EditingGroupContext())) then order[#order+1]=def.key end
  end
  return order
end
local function showBlessingPriorityMenu(menu,control)
  menu.owner=control
  for _,row in ipairs(menu.rows) do row:Hide() end
  menu:SetSize(380,280)
  menu.priorityRows=menu.priorityRows or {}
  if not menu.priorityTitle then
    menu.priorityTitle=label(menu,"",10,-10,"GameFontNormal",360)
    menu.priorityHelp=label(menu,"",10,-30,"GameFontDisableSmall",360)
    menu.priorityAutomatic=button(menu,"Automatic",8,-242,116,function()
      if A.Combat() or not menu.owner or menu.owner.disabled then return end
      menu.owner.setChoice(nil); menu:Hide(); B:InvalidateAura(); B:RequestRefresh("blessing automatic",0); B:Options()
    end)
    menu.prioritySkip=button(menu,"Skip class",130,-242,116,function()
      if A.Combat() or not menu.owner or menu.owner.disabled then return end
      menu.owner.setChoice("skip"); menu:Hide(); B:InvalidateAura(); B:RequestRefresh("blessing skip",0); B:Options()
    end)
    menu.priorityDone=button(menu,"Done",252,-242,116,function() menu:Hide() end)
  end
  menu.priorityTitle:SetText(L("Blessing priorities: %s",((LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[control.priorityClass]) or control.priorityClass:sub(1,1)..control.priorityClass:sub(2):lower())))
  menu.priorityHelp:SetText(L("Only checked blessings are used. Use arrows to order; 1 is first."))
  menu.priorityAutomatic:SetText(L(control.scope and control.scope()>0 and "Use raid defaults" or control.priorityTarget and "Automatic" or "Follow My buffs"))
  for _,t in ipairs(menu.separators or {}) do t:Hide() end
  menu.priorityTitle:Show(); menu.priorityHelp:Show(); menu.priorityAutomatic:Show(); menu.prioritySkip:Show(); menu.priorityDone:Show()
  local mode=control.getChoice()
  local order={}
  local source
  if mode=="priority" then source=control.getOrder() or {}
  elseif mode=="skip" then source={}
  elseif mode then source={mode}
  else
    local scope=control.scope and control.scope() or 0
    local choice,inherited
    if scope>0 then choice,inherited=B:GroupBlessingSettings(control.priorityClass,0,true) end
    source=choice=="priority" and (inherited or {}) or choice=="skip" and {} or choice and {choice} or (control.priorityTarget and B:DefaultBlessingOrder(control.priorityClass,true) or groupDefaultOrder(control.priorityClass,scope))
  end
  for i,key in ipairs(source or {}) do order[i]=key end
  control.editorOrder=order
  if mode~="priority" then
    local name=mode=="skip" and L("Skip class") or mode and L("Fixed: %s",blessingName(mode)) or L(control.priorityTarget and "Automatic" or "Buff settings")
    menu.priorityHelp:SetText(name..". "..L(mode and "Edit checks or arrows to customize." or "Uses enabled Buffs in order, filtered for this class. Edit below to customize."))
  end
  if control.scope and control.scope()>0 then
    menu.priorityTitle:SetText(menu.priorityTitle:GetText().." - G"..control.scope())
    if mode==nil then menu.priorityHelp:SetText(L("Inherits raid defaults. Changes apply to this raid group only.")) end
  end
  local keys,seen={},{}
  for _,key in ipairs(order) do keys[#keys+1]=key; seen[key]=true end
  for _,key in ipairs(B.BlessingFamilies) do if not seen[key] then keys[#keys+1]=key end end
  local function save(nextOrder)
    if A.Combat() or control.disabled or menu.owner~=control then return end
    control.setOrder(nextOrder); control.setChoice("priority")
    B:InvalidateAura(); B:RequestRefresh("blessing priority order",0); B:Options()
    showBlessingPriorityMenu(menu,control); menu:Show()
  end
  for i,key in ipairs(keys) do
    local row=menu.priorityRows[i]
    if not row then
      row=CreateFrame("Frame",nil,menu); row:SetSize(364,30); row:SetPoint("TOPLEFT",8,-74-(i-1)*32)
      row.toggle=check(row,"",0,0,function(c)
        local owner=menu.owner
        if A.Combat() or not owner or owner.disabled or not owner.saveOrder then return end
        local nextOrder={}; local present=false
        for _,v in ipairs(owner.editorOrder or {}) do if v==c.key then present=true else nextOrder[#nextOrder+1]=v end end
        if not present then nextOrder[#nextOrder+1]=c.key end
        owner.saveOrder(nextOrder)
      end)
      row.icon=row:CreateTexture(nil,"ARTWORK"); row.icon:SetSize(22,22); row.icon:SetPoint("LEFT",27,0)
      row.name=label(row,"",56,-3,"GameFontHighlightSmall",235); row.name:SetWordWrap(false)
      row.note=label(row,"",56,-18,"GameFontDisableSmall",235); row.note:SetWordWrap(false)
      for _,direction in ipairs({-1,1}) do
        local delta=direction
        local arrow=arrowButton(row,"",delta<0 and 292 or 328,-2,34,function(btn)
          local owner=menu.owner
          if A.Combat() or not owner or owner.disabled or not owner.saveOrder then return end
          local nextOrder={}; for j,v in ipairs(owner.editorOrder or {}) do nextOrder[j]=v end
          local index=btn.index; local dest=index and index+delta
          if dest and dest>=1 and dest<=#nextOrder then nextOrder[index],nextOrder[dest]=nextOrder[dest],nextOrder[index]; owner.saveOrder(nextOrder) end
        end)
        local texture=arrow:CreateTexture(nil,"ARTWORK"); texture:SetPoint("CENTER"); T.Glyph(texture,delta<0 and "up" or "down",12)
        addHelp(arrow,delta<0 and "Move earlier" or "Move later","Lower numbers are tried first. Only included blessings can be reordered.")
        if delta<0 then row.up=arrow else row.down=arrow end
      end
      menu.priorityRows[i]=row
    end
    local index
    for j,v in ipairs(order) do if v==key then index=j; break end end
    row.toggle.key=key; row.toggle:SetChecked(index~=nil)
    row.icon:SetTexture(blessingIcon(key)); row.name:SetText((index and tostring(index)..". " or "")..blessingName(key))
    local note=not index and L("Not included") or L("Use arrows to reorder")
    if not B:BlessingLearned(key) then note=(not index and L("Not included").." - " or "")..unlearnedText() end
    row.note:SetText(note)
    row.up.index=index; row.down.index=index
    row.up:SetEnabled(index~=nil and index>1); row.down:SetEnabled(index~=nil and index<#order)
    row:Show()
  end
  control.saveOrder=save
  addHelp(control,"Blessing priority order",prioritySummary(order).."\n"..L("One blessing from you per player. Your own blessing is maintained. Unknown ownership stops fallback. Player exceptions apply in By class mode."))
end

local function blessingPick(parent,x,y,width,getChoice,setChoice,player)
  local pick=flatButton(parent,"",x,y,width,function(control)
    if A.Combat() or control.disabled then return end
    local f=B.options
    if not f.blessingMenu then
      f.blessingMenu=CreateFrame("Frame","BuffTapBlessingMenu",f,"BackdropTemplate")
      if UISpecialFrames then table.insert(UISpecialFrames,"BuffTapBlessingMenu") end
      f.blessingMenu:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
      f.blessingMenu:SetBackdropColor(unpack(T.menu)); f.blessingMenu:SetBackdropBorderColor(unpack(T.border))
      f.blessingMenu.separators={}
      for _,y in ipairs({-32,-172}) do
        local separator=f.blessingMenu:CreateTexture(nil,"ARTWORK"); separator:SetColorTexture(unpack(T.rule)); separator:SetPoint("TOPLEFT",8,y); separator:SetSize(254,1); f.blessingMenu.separators[#f.blessingMenu.separators+1]=separator
      end
      f.blessingMenu:SetFrameStrata("TOOLTIP"); f.blessingMenu:SetClampedToScreen(true); f.blessingMenu:EnableMouse(true); f.blessingMenu.rows={}; f.blessingMenu:Hide()
    end
    local menu=f.blessingMenu
    if f.activeSelector and f.activeSelector~=menu then f.activeSelector:Hide() end
    f.activeSelector=menu
    if menu:IsShown() and menu.owner==control then menu:Hide(); return end
    menu.owner=control; menu:ClearAllPoints(); menu:SetPoint("TOPLEFT",control,"BOTTOMLEFT",0,-2)
    if control.getOrder then showBlessingPriorityMenu(menu,control); menu:Show(); return end
    for _,row in ipairs(menu.priorityRows or {}) do row:Hide() end
    for _,name in ipairs({"priorityTitle","priorityHelp","priorityAutomatic","prioritySkip","priorityDone"}) do if menu[name] then menu[name]:Hide() end end
    for _,t in ipairs(menu.separators or {}) do t:Show() end
    menu:SetSize(270,176)
    local choices=control.uniform and {"bok","bom","bow"} or {"inherit","bok","bom","bow","skip"}
    menu:SetHeight(#choices*28+8)
    for _,t in ipairs(menu.separators or {}) do t:Hide() end
    for _,row in ipairs(menu.rows) do row:Hide() end
    for i,key in ipairs(choices) do
      local option=menu.rows[i]
      if not option then
        option=flatButton(menu,"",4,-4-(i-1)*28,262,function(btn)
          if A.Combat() or not menu.owner or menu.owner.disabled then return end
          local owner=menu.owner; if owner then local key=btn.key; if key=="inherit" then key=nil end; owner.setChoice(key) end
          menu:Hide(); B:InvalidateAura(); B:RequestRefresh("blessing assignment",0); B:Options()
        end)
        option.icon=option:CreateTexture(nil,"ARTWORK"); option.icon:SetSize(20,20); option.icon:SetPoint("LEFT",23,0)
        option.selected=option:CreateTexture(nil,"OVERLAY"); option.selected:SetSize(18,18); option.selected:SetPoint("LEFT",3,0); option.selected:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
        local text=option:GetFontString(); if text then text:ClearAllPoints(); text:SetPoint("LEFT",48,0); text:SetPoint("RIGHT",-5,0); text:SetJustifyH("LEFT") end
        menu.rows[i]=option
      end
      option:Show(); option.key=key
      local name=key=="inherit" and (player=="target" and L("Automatic: class + priority") or (player and L("Inherit class") or L("Follow buff settings"))) or (key=="skip" and player==true and L("Skip this player") or blessingName(key))
      local def=B:FindBuff(key); local learned=not def or B:BlessingLearned(key)
      option:SetText(name..(learned and "" or (" ("..unlearnedText()..")")))
      option.icon:SetTexture(def and blessingIcon(key) or (key=="skip" and "Interface\\Buttons\\UI-GroupLoot-Pass-Up" or "Interface\\Buttons\\UI-OptionsButton")); option.icon:Show()
      option.selected:SetShown((control.getChoice() or "inherit")==key); fitButtonText(option,262)
      option.searchCoverageId=player=="target" and "target.blessings" or "groups.paladin"
      addHelp(option,name,player=="target" and "Choose a blessing for this target class. Automatic follows enabled target priorities and class suitability. A selected first choice is enabled for targets independently of personal buffs. Unlearned choices fall back to Automatic; Skip offers no blessing. Group assignments take precedence for group members." or learned and "Sets the blessing this Paladin maintains. Each application still needs your input." or "This choice stays saved, but BuffTap cannot apply it until you learn it. No silent substitution.")
    end
    menu:Show()
  end)
  pick.getChoice=getChoice; pick.setChoice=setChoice
  pick.arrow=pick:CreateTexture(nil,"ARTWORK"); pick.arrow:SetSize(22,22); pick.arrow:SetPoint("RIGHT",-2,0)
  pick.arrow:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
  pick.divider=pick:CreateTexture(nil,"ARTWORK"); pick.divider:SetColorTexture(1,1,1,.08); pick.divider:SetSize(1,22); pick.divider:SetPoint("RIGHT",-27,0)
  local text=pick:GetFontString(); if text then text:ClearAllPoints(); text:SetPoint("LEFT",30,0); text:SetPoint("RIGHT",-30,0); text:SetJustifyH("LEFT"); text:SetWordWrap(false) end
  pick.SetAvailable=function(self,enabled)
    self.disabled=not enabled; self:SetEnabled(enabled); self:SetAlpha(enabled and 1 or 0.4)
    if self.disabled and B.options.blessingMenu and B.options.blessingMenu.owner==self then B.options.blessingMenu:Hide() end
  end
  pick.icon=pick:CreateTexture(nil,"ARTWORK"); pick.icon:SetSize(21,21); pick.icon:SetPoint("LEFT",5,0)
  pick.Update=function(self)
    local key=self.getChoice(); self:SetText(not key and player=="target" and L("Automatic") or (player and not key and L("Inherit class") or (key=="skip" and player==true and L("Skip this player") or blessingName(key))))
    if key=="priority" and self.getOrder then
      local order=self.getOrder() or {}
      local shown={}; local limit=width<200 and 1 or 2
      for i=1,math.min(limit,#order) do shown[#shown+1]=i.." "..blessingName(order[i]) end
      local summary=#shown>0 and table.concat(shown," > ") or L("None selected")
      if #order>limit then summary=summary.." +"..(#order-limit) end
      self:SetText(summary)
      addHelp(self,"Custom blessing priorities",prioritySummary(self.getOrder()).."\n"..L("Click to include and reorder blessings. Unlearned entries are skipped. Checked blessings are enabled for this list independently of personal buffs; your own blessing is maintained. Unknown ownership stops fallback."))
    end
    fitButtonText(self,width-44)
    self.icon:SetTexture(key=="skip" and "Interface\\Buttons\\UI-GroupLoot-Pass-Up" or (key=="priority" and self.getOrder and (self.getOrder() or {})[1] and blessingIcon((self.getOrder() or {})[1]) or key and key~="priority" and blessingIcon(key) or "Interface\\Buttons\\UI-OptionsButton")); self.icon:Show()
  end
  return pick
end
function B:ToggleBlessingSounds()
  if A.Combat() then return end
  local f=self.options
  if f.blessingSounds and f.blessingSounds:IsShown() then f.blessingSounds:Hide(); return end
  if not f.blessingSounds then
    local p=CreateFrame("Frame","BuffTapBlessingSounds",f.pages[2],"BackdropTemplate"); f.blessingSounds=p
    p:SetSize(400,100+#self.BlessingFamilies*32); p:SetPoint("CENTER"); p:SetFrameStrata("DIALOG"); p:SetFrameLevel(f:GetFrameLevel()+60); p:SetClampedToScreen(true); p:EnableMouse(true)
    p:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1}); p:SetBackdropColor(unpack(T.menu)); p:SetBackdropBorderColor(unpack(T.border))
    p.title=label(p,"",18,-16,"GameFontNormalLarge",360); p.checks={}
    for i,key in ipairs(self.BlessingFamilies) do
      local def=self:FindBuff(key)
      label(p,spellLabel(def),18,-51-(i-1)*32,"GameFontHighlightSmall",326)
      local c=button(p,"",354,-44-(i-1)*32,28,function(c,mouseButton)
        if mouseButton=="RightButton" then B:OpenBuffSoundEditor(p.context,key); return end
        if B:SetBuffAlertEnabled(p.context,key,not B:BuffAlertEnabled(p.context,key)) then T.SoundSpeaker(c,B:BuffAlertEnabled(p.context,key)) end
      end)
      c:RegisterForClicks("LeftButtonUp","RightButtonUp")
      c:SetHeight(26)
      c:SetScript("OnEnter",function(c) T.Tooltip(c,L("Group reminder sound"),B:BuffAlertTooltip(p.context,key)) end)
      c:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
      p.checks[key]=c
    end
    button(p,"Done",272,-64-#self.BlessingFamilies*32,110,function() p:Hide() end)
    if UISpecialFrames then table.insert(UISpecialFrames,"BuffTapBlessingSounds") end
  end
  local p=f.blessingSounds; p.context=self:EditingGroupContext():lower()
  if f.activeSelector and f.activeSelector~=p then f.activeSelector:Hide() end; f.activeSelector=p
  p.title:SetText(L(p.context=="raid" and "Raid buff sounds" or "Party buff sounds"))
  for key,c in pairs(p.checks) do T.SoundSpeaker(c,self:BuffAlertEnabled(p.context,key)) end
  p:Show()
end
function B:BuildBlessingOptions(parent)
  local f=self.options; local p=CreateFrame("Frame",nil,parent); p:SetAllPoints(); f.blessingPanel=p
  f.blessingContext=self:BlessingContext(); f.blessingScope=0; f.blessingScopeButtons={}
  f.blessingTitle=label(p,"Party buffing",18,-16,"GameFontNormalLarge")
  f.blessingIntro=label(p,"",18,-41,"GameFontDisableSmall",680)
  f.partyView=flatButton(p,"Party",510,-13,92,function()
    if A.Combat() then return end
    f.blessingContext="Party"; f.blessingScope=0; f.expandedBlessing=nil; B:Options()
  end)
  f.raidView=flatButton(p,"Raid",610,-13,92,function()
    if A.Combat() then return end
    f.blessingContext="Raid"; f.blessingScope=0; f.expandedBlessing=nil; B:Options()
  end)
  f.blessingGroupEnable=check(p,"Enable party / raid",18,-59,function(c)
    if A.Combat() then return end
    B:SetEditedGroupEnabled(c:GetChecked()==true); B:Options()
  end)
  f.blessingSmart=check(p,"Use Greater Blessings",230,-59,function(c) B:SetEditedSmartGroup(c:GetChecked()==true); B:Options() end)
  f.blessingCasting=button(p,"Greater Blessing settings...",480,-59,223,function()
    if A.Combat() then return end
    local d=f.blessingCastingPanel
    if f.activeSelector and f.activeSelector~=d then f.activeSelector:Hide() end
    f.activeSelector=d; d:SetShown(not d:IsShown())
  end)
  f.blessingCasting.searchCoverageId="groups.threshold"
  local casting=B:BuildGroupSpellPopup(f,{label=label,button=button,check=check,compactSlider=compactSlider,addHelp=addHelp},{
    name="BuffTapBlessingCasting",level=p:GetFrameLevel()+60,title="Greater Blessings",enableText="Enable party buffing",smartText="Use Greater Blessings",paladin=true,
    thresholdText="Minimum players of the same class needing the buff",
    onChange=function(_,v) B:GroupEditorSettings().blessingNeed=v; B:NormalizeGroupNeeds(B:EditingGroupContext()); if f.blessingCasting then f.blessingCasting:SetText(L("%d+ players",v).." · "..L("Greater Blessing settings")); fitButtonText(f.blessingCasting,256) end; B:RequestRefresh("blessing threshold",0.08) end,
    helpTitle="Greater Blessings",helpBody="Set to 1 to prefer the group version even when only you need the buff. Greater Blessings also need Enable party buffing, Use Greater Blessings and Include party, shown above. Useful with longer-lasting or reagent-free group buffs."})
  f.blessingCastingPanel=casting; f.blessingThreshold=casting.slider
  -- 1.32: two cards, like the other Groups pages. Blessings holds the mode, Greater Blessings and the raid groups; By class holds the class list.
  f.blessingCardA=card(p,12,-44,692,110); f.blessingCardB=card(p,12,-164,692,330)
  f.blessingTitleA=label(p,"Blessings",50,-60,T.fonts.Section); f.blessingTitleA.sectionKey="all buffs"; T.SectionTitle(f.blessingTitleA)
  f.blessingTitleB=label(p,"By class",50,-180,T.fonts.Section); f.blessingTitleB.sectionKey="each buff"; T.SectionTitle(f.blessingTitleB)
  for i=0,8 do
    local scope=i
    local x=i==0 and 18 or 18+((i-1)%4)*174
    local y=i==0 and -170 or -91-math.floor((i-1)/4)*38
    local c=flatButton(p,i==0 and "Raid defaults" or "G"..i,x,y,i==0 and 145 or 164,function()
      if A.Combat() then return end
      f.blessingScope=scope; f.expandedBlessing=nil; B:Options()
    end)
    c:SetHeight(i==0 and 26 or 34); c.icons={}
    if i>0 then
      local text=c:GetFontString(); if text then text:ClearAllPoints(); text:SetPoint("TOPLEFT",8,-4); text:SetJustifyH("LEFT") end
      c.note=label(c,"",8,-21,"GameFontDisableSmall",150)
      for j=1,4 do local icon=c:CreateTexture(nil,"ARTWORK"); icon:SetSize(19,19); icon:SetPoint("TOPRIGHT",-6-(4-j)*20,-3); c.icons[j]=icon end
    end
    f.blessingScopeButtons[i+1]=c
  end
  f.blessingSelected=check(p,"Buff this group",180,-170,function(c)
    if A.Combat() then return end
    B:SetRaidGroupColumn(f.blessingScope,c:GetChecked()==true,B:EditingGroupContext()); B:InvalidateAura(); B:RequestRefresh("raid responsibility",0); B:Options()
  end)
  f.blessingInherit=button(p,"Use raid defaults",549,-171,154,function()
    if B:ResetBlessingScope(f.blessingScope) then f.expandedBlessing=nil; B:Options() end
  end)
  f.blessingAssignmentTitle=label(p,"Party blessings",18,-112,"GameFontNormal")
  f.blessingByClass=flatButton(p,"By class",280,-106,120,function()
    if B:SetBlessingPlanMode(f.blessingContext,f.blessingScope,"class") then f.expandedBlessing=nil; B:Options() end
  end)
  f.blessingSame=flatButton(p,"Same blessing for everyone",408,-106,295,function()
    if B:SetBlessingPlanMode(f.blessingContext,f.blessingScope,"same") then f.expandedBlessing=nil; B:Options() end
  end)
  f.blessingUniform=blessingPick(p,210,-151,360,function() return B:BlessingPlan(f.blessingContext,f.blessingScope).blessing end,function(key)
    if key and key~="skip" then B:SetBlessingPlanMode(f.blessingContext,f.blessingScope,"same",key) end
  end)
  f.blessingUniform.uniform=true
  f.blessingUniformLabel=label(p,"Blessing for everyone",24,-159,"GameFontNormal",174)
  f.blessingUniformHelp=label(p,"",24,-196,"GameFontDisableSmall",670)
  f.blessingHeaders={label(p,"Class",24,-144,"GameFontDisableSmall",112),label(p,"Blessing / priority order",224,-144,"GameFontDisableSmall",270),label(p,"Player exceptions",546,-144,"GameFontDisableSmall",140)}
  f.blessingRows={}
  for index,class in ipairs(self.RecipientClasses) do
    local token=class; local row=CreateFrame("Frame",nil,p,"BackdropTemplate"); row:SetSize(668,28)
    row:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"}); row:SetBackdropColor(unpack(T.row)); T.Row(row,4)
    row.icon=row:CreateTexture(nil,"ARTWORK"); row.icon:SetSize(20,20); row.icon:SetPoint("TOPLEFT",8,-4)
    row.icon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
    local coords=CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[token]; if coords then row.icon:SetTexCoord(unpack(coords)) end
    local name=(LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[token]) or token:sub(1,1)..token:sub(2):lower()
    label(row,name,34,-8,"GameFontHighlightSmall",84)
    row.pick=blessingPick(row,124,-2,232,function() return B:GroupBlessingSettings(token,f.blessingScope,false,f.blessingContext) end,function(key) B:SetGroupBlessingSettings(token,f.blessingScope,key,nil,false,f.blessingContext) end)
    row.pick.scope=function() return f.blessingContext=="Raid" and f.blessingScope or 0 end
    local update=row.pick.Update
    row.pick.Update=function(control)
      update(control)
      if control.getChoice()==nil then
        local chosen,order=B:GroupBlessingSettings(token,f.blessingScope,true,f.blessingContext)
        if not chosen then order=groupDefaultOrder(token,f.blessingContext=="Raid" and f.blessingScope or 1); chosen=order and order[1] end
        local first=chosen=="priority" and order and order[1] or chosen
        control:SetText((chosen=="priority" and prioritySummary(order) or blessingName(first or "skip"))..(f.blessingContext=="Raid" and f.blessingScope>0 and " |cffbbb6a8("..L("default")..")|r" or " |cffbbb6a8("..L("Buffs")..")|r"))
        control.icon:SetTexture(first and first~="skip" and blessingIcon(first) or "Interface\\Buttons\\UI-GroupLoot-Pass-Up")
      end
    end
    row.pick.priorityClass=token; row.pick.priorityTarget=false
    row.pick.getOrder=function() local _,order=B:GroupBlessingSettings(token,f.blessingScope,false,f.blessingContext); return order end
    row.pick.setOrder=function(order) B:SetGroupBlessingSettings(token,f.blessingScope,nil,order,true,f.blessingContext) end
    row.players=flatButton(row,"",552,-2,108,function()
      if A.Combat() or B:BlessingPlan(f.blessingContext,f.blessingScope).mode=="same" then return end
      if f.expandedBlessing==token then f.expandedBlessing=nil else f.expandedBlessing=token end
      f.blessingPlayerOffset=0; B:Options()
    end)
    row.players:SetBackdropBorderColor(0,0,0,0); row.players:SetBackdropColor(0,0,0,0)
    row.players.arrow=row.players:CreateTexture(nil,"ARTWORK"); row.players.arrow:SetSize(18,18); row.players.arrow:SetPoint("LEFT",3,0)
    -- Role badges: a gold pill per role this class has its own blessing for. Clicking one opens the class details.
    row.roleBadges={}
    for _,role in ipairs({"TANK","HEALER"}) do
      local badge=CreateFrame("Button",nil,row,"BackdropTemplate")
      badge:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1}); badge:SetBackdropColor(.16,.14,.06,1); badge:SetBackdropBorderColor(.45,.36,.12,1)
      badge:SetSize(88,20); badge.text=badge:CreateFontString(nil,"OVERLAY","GameFontDisableSmall"); badge.text:SetPoint("CENTER"); badge.text:SetTextColor(.91,.71,.30)
      badge:SetScript("OnClick",function() local click=row.players:GetScript("OnClick"); if click then click(row.players) end end)
      badge:Hide(); row.roleBadges[role]=badge
    end
    row.class=token; f.blessingRows[index]=row
  end
  local detail=CreateFrame("Frame","BuffTapPlayerExceptions",p,"BackdropTemplate"); detail:SetSize(668,202); f.blessingDetail=detail
  detail:SetFrameStrata("DIALOG"); detail:SetFrameLevel(p:GetFrameLevel()+30); detail:EnableMouse(true); detail:EnableMouseWheel(true); detail:SetClampedToScreen(true)
  detail:SetScript("OnMouseWheel",function(_,delta)
    f.blessingPlayerOffset=math.max(0,math.min(f.blessingPlayerMaxOffset or 0,(f.blessingPlayerOffset or 0)-delta)); B:Options()
  end)
  detail:SetScript("OnHide",function() if not f.updatingBlessingDetail then f.expandedBlessing=nil; if f.blessingMenu then f.blessingMenu:Hide() end end end)
  if UISpecialFrames then table.insert(UISpecialFrames,"BuffTapPlayerExceptions") end
  detail:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
  detail:SetBackdropColor(unpack(T.menu)); detail:SetBackdropBorderColor(unpack(T.border))
  f.blessingDetailTitle=label(detail,"Player exceptions",12,-6,"GameFontNormalSmall",560)
  f.blessingCollapse=arrowButton(detail,"",634,-2,26,function() f.expandedBlessing=nil; B:Options() end)
  local collapse=f.blessingCollapse:CreateTexture(nil,"ARTWORK"); collapse:SetPoint("CENTER"); T.Glyph(collapse,"up",12)
  f.blessingPlayerRows={}
  for i=1,5 do
    local row=CreateFrame("Frame",nil,detail); row:SetSize(626,26); row:SetPoint("TOPLEFT",4,-88-(i-1)*27)
    row.name=label(row,"",8,-7,"GameFontHighlightSmall",190)
    row.pick=blessingPick(row,210,0,190,function()
      local v=B:GetBlessingPlayer(row.guid,f.blessingContext); return v and v.choice
    end,function(key)
      if row.entry and A.Call(UnitGUID,row.entry.unit)==row.guid then
        B:SetBlessingPlayer(row.entry,key,f.blessingContext)
      end
    end,true)
    local updatePlayer=row.pick.Update
    row.pick.Update=function(control)
      updatePlayer(control)
      if not control.getChoice() and row.entry then
        local key,order=B:GroupBlessingSettings(row.entry.class,row.entry.group,true,f.blessingContext)
        if not key then order=groupDefaultOrder(row.entry.class,row.entry.group); key=order[1] end
        local first=key=="priority" and order and order[1] or key
        control:SetText((key=="priority" and L("Priority list") or blessingName(first or "skip")).." ("..L("class")..")")
        control.icon:SetTexture(first and first~="skip" and blessingIcon(first) or "Interface\\Buttons\\UI-GroupLoot-Pass-Up")
      end
    end
    -- Remember keeps this player's exception between sessions; absent remembered players get Remove instead.
    row.remember=check(row,"Remember",414,-1,function(c)
      if row.entry and row.entry.unit and not A.Combat() then B:SetBlessingRemember(row.entry,c:GetChecked() and true or false) end
      B:Options()
    end)
    addHelp(row.remember,"Remember","Keeps this player's exception for your next sessions, so it is ready whenever you group with them again.")
    row.forget=button(row,L("Remove"),414,-2,80,function()
      if row.guid then B:ForgetBlessingPlayer(row.guid) end; B:Options()
    end)
    f.blessingPlayerRows[i]=row
  end
  -- Role choices for this class: a tank or healer of the class gets this blessing instead of the class choice.
  f.blessingRoleRows={}
  for i,role in ipairs({"TANK","HEALER"}) do
    local row=CreateFrame("Frame",nil,detail); row:SetSize(626,26); row:SetPoint("TOPLEFT",4,-30-(i-1)*28)
    row.name=label(row,L(role=="TANK" and "Tanks in this class" or "Healers in this class"),8,-7,"GameFontNormalSmall",190)
    row.pick=blessingPick(row,210,0,190,function()
      local ctx=f.blessingContext=="Raid" and "Raid" or "Party"; local map=B.db.blessingRoleChoices[ctx]; map=map and map[role]
      return map and f.blessingDetailClass and map[f.blessingDetailClass]
    end,function(key) if f.blessingDetailClass then B:SetBlessingRoleChoice(role,f.blessingDetailClass,key,f.blessingContext) end end,true)
    addHelp(row.pick,role=="TANK" and "Tanks in this class" or "Healers in this class","Gives players of this class with this role a different blessing. Player exceptions still take precedence. When a class has mixed choices, single blessings are used for that class instead of a Greater Blessing.")
    f.blessingRoleRows[i]=row
  end
  f.blessingRoleMark=button(p,L("Mark target role"),0,0,150,markTargetRole)
  addHelp(f.blessingRoleMark,"Mark target role",roleHelp)
  f.blessingRoleGuess=check(p,L("Guess tanks from stance"),0,0,function(c) if not A.Combat() then B.db.roleGuess=c:GetChecked()==true; B.roleCache=nil; B:InvalidateAura(); B:RequestRefresh("role guess",0) end end)
  addHelp(f.blessingRoleGuess,"Guess tanks from stance","Counts a visible Defensive Stance, Bear or Dire Bear Form, or Righteous Fury as a tank when no role is set. Off by default.")
  f.blessingPageText=label(detail,"",12,-235,"GameFontDisableSmall",440)
  f.blessingScroll=CreateFrame("Slider",nil,detail,"OptionsSliderTemplate"); local scroll=f.blessingScroll
  scroll:SetOrientation("VERTICAL"); scroll:SetSize(16,128); scroll:SetPoint("TOPLEFT",642,-90); scroll:SetMinMaxValues(0,1); scroll:SetValueStep(1)
  if scroll.SetObeyStepOnDrag then scroll:SetObeyStepOnDrag(true) end
  if scroll.Text then scroll.Text:Hide() end; if scroll.Low then scroll.Low:Hide() end; if scroll.High then scroll.High:Hide() end
  scroll:SetScript("OnValueChanged",function(self,value)
    if self.silent then return end
    f.blessingPlayerOffset=math.floor(value+0.5); B:Options()
  end)
  button(detail,L("Done"),548,-228,98,function() f.expandedBlessing=nil; B:Options() end)
  f.blessingLegacyRule=line(p,-505); f.blessingLegacyRule:Hide()
  f.blessingFooter=label(p,"",28,-604,"GameFontDisableSmall",660)
  f.followBuffSettings=button(p,"Follow My buffs",18,-574,164,function()
    if A.Combat() then return end
    B:GroupEditorSettings().blessingAssignments=false; f.expandedBlessing=nil; B:InvalidateAura(); B:RequestRefresh("follow Buffs settings",0); B:Options()
  end)
  addHelp(f.followBuffSettings,"Follow My buffs","Stop explicit party and raid blessing assignments. Existing plans stay saved. Group blessings follow enabled Buffs, priorities and recipient filters instead.")
  f.blessingFilterButton=button(p,"Recipient filters",190,-574,188,function() B:ToggleBlessingFilters() end)
  f.copyPartyBlessings=button(p,"Copy party assignments",500,-574,203,function()
    if B:CopyPartyBlessingsToRaid() then f.blessingScope=0; f.expandedBlessing=nil; B:Options() end
  end)

end
-- Target page: which classes a friendly target or Nearby player may get one buff on.
local function className(token) return (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[token]) or token:sub(1,1)..token:sub(2):lower() end
function B:ShowNearbyBuffOptions(anchor)
  if A.Combat() then return end
  local f=self.options; local p=f.nearbyBuffPanel
  if p and p:IsShown() then p:Hide(); return end
  if f.activeSelector then f.activeSelector:Hide() end
  if not p then
    p=CreateFrame("Frame","BuffTapNearbyBuffOptions",f,"BackdropTemplate"); f.nearbyBuffPanel=p
    p:SetFrameStrata("DIALOG"); p:SetFrameLevel(f:GetFrameLevel()+100)
    p:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    p:SetBackdropColor(unpack(T.menu)); p:SetBackdropBorderColor(unpack(T.border)); p:SetClampedToScreen(true); p:EnableMouse(true)
    local title=label(p,"Include in Nearby",16,-14,T.fonts.Section,296); T.SectionTitle(title)
    p.checks={}
    p.done=button(p,"Done",16,-50,296,function() p:Hide() end)
    T.Variant(p.done,"primary")
    if UISpecialFrames then table.insert(UISpecialFrames,"BuffTapNearbyBuffOptions") end
  end
  local defs=self:TargetAssignableBuffs()
  for _,c in ipairs(p.checks) do c:Hide() end
  for i,def in ipairs(defs) do
    local c=p.checks[i]
    if not c then
      c=check(p,"",16,-34-(i-1)*28,function(s) B:SetNearbyBuffAllowed(s.def,s:GetChecked()==true) end)
      c.Text:SetWidth(242); c.Text:SetWordWrap(false)
      p.checks[i]=c
    end
    c.def=def; c.Text:SetText(spellLabel(def)); c:SetChecked(self:NearbyBuffOffered(def)); T.Check(c); c:Show()
  end
  p:SetSize(328,84+#defs*28)
  p.done:ClearAllPoints(); p.done:SetPoint("BOTTOMLEFT",16,12)
  p:ClearAllPoints(); p:SetPoint("TOPRIGHT",anchor,"BOTTOMRIGHT",0,-4)
  f.activeSelector=p; p:Show()
end

function B:ShowTargetClasses(anchor,def)
  if A.Combat() or not def then return end
  local f=self.options; local p=f.targetClassPanel
  if p and p:IsShown() and p.def==def then p:Hide(); return end
  if not p then
    p=CreateFrame("Frame","BuffTapTargetClasses",f,"BackdropTemplate"); f.targetClassPanel=p
    p:SetSize(340,272); p:SetFrameStrata("DIALOG"); p:SetFrameLevel(f:GetFrameLevel()+100)
    p:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    p:SetBackdropColor(unpack(T.menu)); p:SetBackdropBorderColor(unpack(T.border)); p:EnableMouse(true); p:SetClampedToScreen(true)
    if UISpecialFrames then table.insert(UISpecialFrames,"BuffTapTargetClasses") end
    p.title=label(p,"",16,-14,T.fonts.Section,308); T.SectionTitle(p.title)
    p.classes={}
    for i,token in ipairs(B.RecipientClasses) do
      local class=token
      local c=check(p,className(class),14+((i-1)%3)*106,-40-math.floor((i-1)/3)*32,function(s)
        if A.Combat() or not p.def then return end
        B:SetTargetClassAllowed(p.def,class,s:GetChecked()==true); p:Sync(); B:Options()
      end)
      local color=RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
      c.visualKeepTextColor=true
      if color and c.Text then c.Text:SetTextColor(color.r,color.g,color.b); c.classColor=color end
      p.classes[class]=c
    end
    label(p,"Applies to friendly targets and Nearby players. Party and raid use the Groups page.",16,-146,"GameFontDisableSmall",308)
    p.defaults=label(p,"",16,-184,"GameFontDisableSmall",308)
    p.reset=button(p,"Use defaults",14,-228,150,function()
      if A.Combat() or not p.def then return end
      B:ResetTargetClasses(p.def); p:Sync(); B:Options()
    end)
    -- Choices save as you click; Done just closes the picker.
    p.done=button(p,"Done",176,-228,150,function() p:Hide() end)
    T.Variant(p.done,"primary")
    p.Sync=function(self)
      local d=self.def; if not d then return end
      self.title:SetText(B:Text("%s: who can get it",spellLabel(d)))
      for class,c in pairs(self.classes) do
        c:SetChecked(B:TargetClassAllowed(d,class,true)); T.Check(c)
        if c.classColor and c.Text then c.Text:SetTextColor(c.classColor.r,c.classColor.g,c.classColor.b) end
      end
      local root=B:FindBuff(B:RootKey(d)) or d
      local nearby={}; for _,c in ipairs(root.target or {}) do nearby[#nearby+1]=className(c) end
      local nearbyText=#nearby>0 and table.concat(nearby,", ") or B:Text("any class")
      local targetText=B:TargetManaOnly(d) and B:Text("mana users") or B:Text("any class")
      self.defaults:SetText(B:Text("Defaults. Nearby: %s. Your target: %s.",nearbyText,targetText))
    end
  end
  if f.activeSelector and f.activeSelector~=p then f.activeSelector:Hide() end
  p.def=def; p:ClearAllPoints(); p:SetPoint("TOPLEFT",anchor,"BOTTOMLEFT",0,-4)
  f.activeSelector=p; p:Sync(); p:Show()
end
-- The fallback still honors older per-buff filters; keep those editable without
-- rebuilding the former assignment page or duplicating explicit class plans.
function B:ToggleBlessingFilters()
  if A.Combat() then return end
  local f=self.options; local p=f.blessingFilters
  if p then p:Sync(); p:SetShown(not p:IsShown()); f.activeSelector=p; return end
  p=CreateFrame("Frame","BuffTapBlessingFilters",f,"BackdropTemplate"); f.blessingFilters=p
  p:SetSize(620,338); p:SetPoint("CENTER"); p:SetFrameStrata("DIALOG"); p:SetFrameLevel(f:GetFrameLevel()+100)
  p:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
  p:SetBackdropColor(unpack(T.menu)); p:SetBackdropBorderColor(unpack(T.border)); p:EnableMouse(true); p:SetClampedToScreen(true)
  if UISpecialFrames then table.insert(UISpecialFrames,"BuffTapBlessingFilters") end
  label(p,"Recipient filters",18,-16,"GameFontNormalLarge")
  label(p,"Only affects blessings inherited from Buffs settings. Explicit assignments override these filters.",18,-43,"GameFontDisableSmall",580)
  p.key="bok"
  p.pick=selector(p,"",18,-77,365,function()
    local choices={}; for _,key in ipairs(B.BlessingFamilies) do choices[#choices+1]={key=key,name=blessingName(key)} end; return choices
  end,function(key) p.key=key; p:Sync() end)
  p.pick.ownerPanel=p
  p.icon=p:CreateTexture(nil,"ARTWORK"); p.icon:SetSize(24,24); p.icon:SetPoint("TOPLEFT",402,-78)
  p.groupHeading=label(p,"Recipient groups",18,-117,"GameFontNormal")
  p.groups={}; p.classes={}
  for i=1,8 do
    local group=i
    p.groups[i]=check(p,"G"..i,18+(i-1)*73,-137,function(c)
      if A.Combat() then return end
      local def=B:FindBuff(p.key); B:EnsureBuffGroups(def,B:EditingGroupContext())[group]=c:GetChecked()==true
      B:NormalizeBuffGroups(def,B:EditingGroupContext()); B:InvalidateAura(); B:RequestRefresh("blessing recipient group",0)
    end)
  end
  label(p,"Recipient classes",18,-181,"GameFontNormal")
  for i,class in ipairs(B.RecipientClasses) do
    local token=class
    p.classes[token]=check(p,(LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[token]) or token:sub(1,1)..token:sub(2):lower(),18+((i-1)%3)*195,-204-math.floor((i-1)/3)*25,function(c)
      if A.Combat() then return end
      B:GroupEditorSettings().buffClasses[p.key]=B:GroupEditorSettings().buffClasses[p.key] or {}; B:GroupEditorSettings().buffClasses[p.key][token]=c:GetChecked()==true
      B:InvalidateAura(); B:RequestRefresh("blessing recipient class",0)
    end)
    classCheck(p.classes[token],token)
  end
  p.Sync=function(self)
    local def=B:FindBuff(self.key); self.pick:SetText(blessingName(self.key)); self.icon:SetTexture(blessingIcon(self.key))
    local raid=B:EditingGroupContext()=="Raid"
    self.groupHeading:SetText(L(raid and "Raid groups" or "Party recipients"))
    for group,c in ipairs(self.groups) do c:SetShown(raid or group==1); c.Text:SetText(raid and "G"..group or L("Include party")); c:SetChecked(B:GroupSelected(def,group,B:EditingGroupContext())) end
    for class,c in pairs(self.classes) do c:SetChecked(B:GroupClassAllowed(def,class,B:EditingGroupContext())) end
  end
  button(p,"Reset this blessing",18,-296,170,function()
    if A.Combat() then return end
    B:GroupEditorSettings().buffGroups[p.key]=nil; B:GroupEditorSettings().buffClasses[p.key]=nil; p:Sync(); B:InvalidateAura(); B:RequestRefresh("reset blessing filters",0)
  end)
  button(p,"Done",480,-296,120,function() p:Hide(); B:Options() end)
  p:SetScript("OnHide",function() p.pick.menu:Hide() end)
  if f.activeSelector then f.activeSelector:Hide() end
  f.activeSelector=p; p:Sync(); p:Show()
end

function B:ClearAppearanceEdits()
  local f=self.options
  if not f then return end
  for _,slider in ipairs(f.refinedSliders or {}) do local e=slider.valueEdit; if e then e.unsaved=nil; e:ClearFocus() end end
  if f.accentHex then f.accentHex:ClearFocus() end
  for _,field in ipairs({"sizeEdit","opacityEdit","xEdit","yEdit"}) do
    local e=f[field]; if e then e.unsaved=nil; e:ClearFocus() end
  end
end

-- Bag and item-data events come in bursts: coalesce them, and don't rebuild under an open dropdown.
function B:RefreshInventoryWindows()
  if A.Combat() then return end
  self:StartTimer("inventory-windows",.3,function()
    if A.Combat() then return end
    local f=B.options
    if f and f:IsShown() and f.activeTab==TAB.Buffs and f.helpersPane and f.helpersPane:IsShown() then
      B:UpdatePetFeedFoodOption()
    end
    if f and f:IsShown() and (f.activeTab==TAB.Consumables or f.activeTab==TAB.Weapons or f.activeTab==TAB.Diagnostics)
      and not (f.activeSelector and f.activeSelector:IsShown()) then B:Options() end
    if B.itemPicker and B.itemPicker:IsShown() then B:UpdateConsumablePicker() end
  end)
end

function B:UpdateGroupRosterOptions()
  local f=self.options
  if A.Combat() or not f or not f:IsShown() or f.activeTab~=TAB.Groups then return end
  self:UpdateBlessingOptions()
end

local function updateBlessingPlayers(self,f,entries,title,editable,top)
  local list,present={},{}
  for _,entry in ipairs(entries) do list[#list+1]=entry; local g=A.Call(UnitGUID,entry.unit); if A.Text(g) then present[g]=true end end
  if type(self.db.blessingSaved)=="table" then
    local absent={}
    for guid,saved in pairs(self.db.blessingSaved) do
      if type(saved)=="table" and not present[guid] and saved.class==f.blessingDetailClass then absent[#absent+1]={absent=true,guid=guid,name=saved.name or "?",class=saved.class} end
    end
    table.sort(absent,function(a,b) return tostring(a.name)<tostring(b.name) end)
    for _,e in ipairs(absent) do list[#list+1]=e end
  end
  entries=list
      local maxOffset=math.max(0,#entries-5); local offset=math.max(0,math.min(f.blessingPlayerOffset or 0,maxOffset)); f.blessingPlayerOffset=offset; f.blessingPlayerMaxOffset=maxOffset
      f.blessingDetail:ClearAllPoints(); f.blessingDetail:SetPoint("TOPLEFT",24,top or -242); f.blessingDetail:Show(); f.blessingDetailTitle:SetText(L("Player exceptions")..": "..title)
      for i,r in ipairs(f.blessingPlayerRows) do
        local entry=entries[offset+i]
        if entry and entry.absent then
          r.entry=entry; r.guid=entry.guid; r.name:SetTextColor(1,1,1); r.name:SetText("|cff888888"..entry.name.." ("..L("not in group")..")|r")
          r.pick:Show(); r.pick:Update(); r.pick:SetAvailable(false); r.remember:Hide(); r.forget:Show(); r.forget:SetEnabled(editable); r:Show()
        elseif entry then
          r.entry=entry; r.guid=A.Call(UnitGUID,entry.unit); r.name:SetTextColor(1,1,1); r.name:SetText(B.ClassColoredName(entry.unit,entry.class) or entry.unit)
          r.pick:Show(); r.pick:Update(); r.pick:SetAvailable(editable); r.forget:Hide()
          local own=r.guid and r.guid==A.Call(UnitGUID,"player")
          local session=self.blessingPlayers and r.guid and self.blessingPlayers[r.guid]
          local remembered=self:IsBlessingRemembered(r.guid)
          r.remember:SetShown(not own); r.remember:SetChecked(remembered)
          r.remember:SetEnabled(editable and (remembered or (session and (session.choice or session.raidChoice)) and true or false))
          r:Show()
        else r:Hide() end
      end
      f.blessingPageText:SetText(#entries==0 and L("No group players") or L("Players %d-%d / %d",offset+1,math.min(offset+5,#entries),#entries).." - "..L("Player exceptions take precedence."))
      f.blessingScroll.silent=true; f.blessingScroll:SetMinMaxValues(0,math.max(1,maxOffset)); f.blessingScroll:SetValue(offset); f.blessingScroll:SetShown(maxOffset>0); f.blessingScroll.silent=false
      f.blessingDetail:SetHeight(262)
      for _,r in ipairs(f.blessingRoleRows or {}) do r.pick:Update(); r.pick:SetAvailable(editable) end
      f.blessingRoleGuess:SetChecked(self.db.roleGuess==true)

end
-- 1.32 Paladin page. Geometry is in page-canvas coordinates; both cards sit at x 12 and are 692 wide.
local PAL_TOP,PAL_PITCH,PAL_LIMIT=-44,27,-556
local function setTitle(fs,text) fs:SetText(text:find("[\128-\255]") and text or text:upper()) end
local function roleChoiceMap(context)
  local map=B.db.blessingRoleChoices and B.db.blessingRoleChoices[context=="Raid" and "Raid" or "Party"]
  return type(map)=="table" and map or nil
end
local function anyRoleChoice(context)
  local map=roleChoiceMap(context); if not map then return false end
  for _,byClass in pairs(map) do if type(byClass)=="table" and next(byClass) then return true end end
  return false
end
local function roleChoiceKey(context,role,class)
  local map=roleChoiceMap(context); map=map and map[role]
  return type(map)=="table" and map[class] or nil
end
-- The class's blessing order as icons: numbered when there is a real order, one icon and its name for a fixed choice.
local STRIP=5
local function blessingStrip(pick)
  if pick.strip then return pick.strip end
  local strip={}
  for i=1,STRIP do
    local icon=pick:CreateTexture(nil,"ARTWORK"); icon:SetSize(20,20); icon:SetTexCoord(.08,.92,.08,.92); icon:Hide()
    local num=pick:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); num:SetPoint("BOTTOMLEFT",icon,"BOTTOMRIGHT",1,-3); num:Hide()
    strip[i]={icon=icon,num=num}
  end
  -- The strip replaces the button's own text and icon. Anything that refreshes the button (opening the menu,
  -- enabling it, changing the choice) must keep them hidden, or the old summary prints over the icons.
  -- Empty text, not just zero alpha: the game re-applies a button's text alpha when it changes state (hover, enable).
  local function quiet(self) local shown=self:GetText(); if shown and shown~="" then self.summary=shown end; self:SetText(""); local t=self:GetFontString(); if t then t:SetAlpha(0) end; if self.icon then self.icon:SetAlpha(0) end end
  local update,available=pick.Update,pick.SetAvailable
  if update then pick.Update=function(self,...) local a,b=update(self,...); quiet(self); return a,b end end
  if available then pick.SetAvailable=function(self,...) local a,b=available(self,...); quiet(self); return a,b end end
  pick.hookQuiet=quiet
  pick.strip=strip; pick.stripNote=pick:CreateFontString(nil,"OVERLAY","GameFontDisableSmall"); pick.stripNote:SetJustifyH("LEFT"); pick.stripNote:SetWordWrap(false)
  return strip
end
-- Paints a blessing order into a picker: numbered icons for a real order, one icon and its name for a fixed choice.
local function paintBlessingStrip(pick,keys,note,muted,dim)
  local strip=blessingStrip(pick)
  pick.hookQuiet(pick)
  local shown=math.min(#keys,STRIP)
  for i,slot in ipairs(strip) do
    local key=keys[i]
    if i<=shown and key then
      slot.icon:ClearAllPoints(); slot.icon:SetPoint("LEFT",pick,"LEFT",8+(i-1)*30,0)
      slot.icon:SetTexture(blessingIcon(key)); slot.icon:SetAlpha(dim and .7 or 1); slot.icon:Show()
      if slot.icon.SetDesaturated then slot.icon:SetDesaturated(not B:BlessingLearned(key)) end
      slot.num:SetText(#keys>1 and tostring(i) or ""); slot.num:SetShown(#keys>1)
    else slot.icon:Hide(); slot.num:Hide() end
  end
  local left=8+shown*30+(shown>0 and 2 or 0)
  pick.stripNote:ClearAllPoints(); pick.stripNote:SetPoint("LEFT",pick,"LEFT",left,0); pick.stripNote:SetWidth(math.max(20,(pick.stripWidth or 214)-left-30))
  pick.stripNote:SetText(note or ""); pick.stripNote:SetShown(note~=nil)
  if note and muted then pick.stripNote:SetTextColor(unpack(T.muted)) elseif note then pick.stripNote:SetTextColor(unpack(T.text)) end
end
local function drawBlessingStrip(self,f,row,token,scope)
  local pick=row.pick
  local context=f.blessingContext
  local choice,order=self:GroupBlessingSettings(token,scope,true,context)
  local inherited=pick.getChoice()==nil
  local keys,note={},nil
  if choice=="skip" then note=blessingName("skip")
  elseif choice=="priority" then keys=order or {}
  elseif choice then keys={choice}
  else keys=groupDefaultOrder(token,context=="Raid" and scope or 1) or {} end
  if not note then
    if #keys==0 then note=L("None selected")
    elseif inherited then note=L(context=="Raid" and scope>0 and "default" or "Buffs")
    elseif #keys==1 then note=blessingName(keys[1]) end
  end
  paintBlessingStrip(pick,keys,note,note and (inherited or choice=="skip" or #keys==0),inherited)
end
-- Friendly-target class rows use the same strip: Automatic shows the enabled blessings in their order.
local function drawTargetStrip(self,pick,token)
  local choice=self.db.targetBlessingClasses[token]
  local keys,note={},nil
  if choice=="skip" then note=blessingName("skip")
  elseif choice=="priority" then keys=self.db.targetBlessingPriorities[token] or {}
  elseif choice then keys={choice}
  else
    keys=B:DefaultBlessingOrder(token,true) or {}
    note=#keys>0 and L("Automatic") or L("None selected")
  end
  if not note and #keys==1 then note=blessingName(keys[1]) end
  paintBlessingStrip(pick,keys,note,choice==nil or choice=="skip" or #keys==0,choice==nil)
end
B.DrawTargetBlessingStrip=function(self,pick,token) return drawTargetStrip(self,pick,token) end
local function putAt(object,x,y) if object then object:ClearAllPoints(); object:SetPoint("TOPLEFT",x,y) end end
function B:UpdateBlessingOptions()
  local f=self.options; local class=A.Call(function() local _,token=UnitClass("player"); return token end); local paladin=class=="PALADIN"
  f.blessingPanel:SetShown(paladin); f.legacyGroups:SetShown(not paladin)
  if f.blessingMenu then f.blessingMenu:Hide() end
  if not paladin then return end
  self:EnsureBlessingPlans()
  local raid=f.blessingContext=="Raid"; local scope=raid and f.blessingScope or 0
  local plan=self:BlessingPlan(f.blessingContext,scope); local same=plan.mode=="same"
  local settings=self:GroupEditorSettings(); local assignments=settings.blessingAssignments
  local editable=assignments and not A.Combat()
  for _,piece in ipairs({f.blessingTitle,f.blessingIntro,f.blessingAssignmentTitle}) do piece:Hide() end
  for _,pair in ipairs({{f.partyView,not raid},{f.raidView,raid},{f.followBuffSettings,not assignments},{f.blessingByClass,not same and assignments},{f.blessingSame,same and assignments}}) do
    pair[1]:SetBackdropColor(pair[2] and .20 or .075,pair[2] and .18 or .095,pair[2] and .08 or .11,1)
  end
  f.blessingGroupEnable.Text:SetText(L(raid and "Enable raid buffing" or "Enable party buffing"))
  f.blessingGroupEnable:SetChecked(settings.group and (raid or not self.db.blessingPartyExcluded)); f.blessingSmart:SetChecked(settings.smartGroup)
  f.blessingThreshold.silent=true; f.blessingThreshold:SetValue(settings.blessingNeed); f.blessingThreshold.valueText:SetText(settings.blessingNeed.."+"); f.blessingThreshold.silent=false
  local roster=self:Roster(); local active=self:BlessingAssignmentsActive(); self.blessingClassList=self:ClassList()
  -- Card A: Blessings. Mode, Greater Blessings and, in a raid, the group chips.
  local aTop=PAL_TOP; local aHeight=raid and 168 or 110
  putAt(f.blessingCardA,12,aTop); f.blessingCardA:SetHeight(aHeight)
  putAt(f.blessingTitleA,50,aTop-16); f.blessingTitleA:SetWidth(646)
  if f.partyView and f.raidView then
    f.partyView:ClearAllPoints(); f.partyView:SetPoint("BOTTOMLEFT",f.blessingCardA,"TOPLEFT",0,10)
    f.raidView:ClearAllPoints(); f.raidView:SetPoint("BOTTOMLEFT",f.partyView,"BOTTOMRIGHT",12,0)
  end
  local y1,y2,y3,y4=aTop-40,aTop-74,aTop-104,aTop-134
  putAt(f.followBuffSettings,28,y1); f.followBuffSettings:SetSize(148,26); f.followBuffSettings:Show()
  putAt(f.blessingByClass,184,y1); f.blessingByClass:SetSize(104,26)
  putAt(f.blessingSame,296,y1); f.blessingSame:SetSize(176,26)
  putAt(f.blessingFilterButton,540,y1); f.blessingFilterButton:SetSize(148,26)
  f.blessingFilterButton:SetShown(not same or not assignments)
  putAt(f.blessingSmart,28,y2)
  f.blessingCasting:SetText(L("%d+ players",settings.blessingNeed or 2).." · "..L("Greater Blessing settings")); f.blessingCasting:SetSize(256,24); fitButtonText(f.blessingCasting,256); putAt(f.blessingCasting,432,y2-3)
  for i,c in ipairs(f.blessingScopeButtons) do
    local group=i-1; c:SetShown(raid); c:ClearAllPoints()
    if i==1 then c:SetPoint("TOPLEFT",28,y3); c:SetSize(112,26) else c:SetPoint("TOPLEFT",148+(i-2)*40,y3); c:SetSize(36,26) end
    if not c.chipStyled then
      c.chipStyled=true
      local text=c:GetFontString(); if text then text:ClearAllPoints(); text:SetPoint("CENTER"); text:SetJustifyH("CENTER") end
      if c.note then c.note:Hide() end
      for _,icon in ipairs(c.icons or {}) do icon:Hide() end
    end
    local selected=scope==group
    c:SetBackdropColor(selected and .20 or .075,selected and .18 or .095,selected and .08 or .11,1)
    if group>0 then
      local excluded=not settings.raidGroups[group]; local effective=self:BlessingPlan("Raid",group)
      local custom=self.db.blessingGroupOverrides[group]~=nil
      c:SetText(excluded and "|cff7a7d86"..group.."|r" or custom and "|cffe8b64d"..group.."|r" or tostring(group))
      c:SetAlpha(excluded and .55 or 1)
      local summary=effective.mode=="same" and blessingName(effective.blessing) or L("By class")
      c.searchCoverageId="groups.coverage"; addHelp(c,L("Raid group %d",group),excluded and L("Not buffing this group. Its assignments remain saved.") or summary..". "..L(custom and "Custom group assignments." or "Inherited from raid defaults.").." "..L("Click to inspect or edit."))
    end
  end
  f.blessingSelected:SetShown(raid and scope>0); f.blessingSelected:SetChecked(scope>0 and settings.raidGroups[scope] or false); putAt(f.blessingSelected,28,y4)
  f.blessingInherit:SetShown(raid and scope>0 and self.db.blessingGroupOverrides[scope]~=nil); putAt(f.blessingInherit,318,y4+1); f.blessingInherit:SetSize(154,26)
  f.copyPartyBlessings:SetShown(raid); putAt(f.copyPartyBlessings,482,y4+1); f.copyPartyBlessings:SetSize(206,26)
  -- Card B: the class list (or the one blessing everyone gets).
  local mixed=false
  if active and settings.smartGroup and f.blessingContext==self:BlessingContext() then
    for _,entry in ipairs(roster) do
      local key=self:BlessingChoice(entry)
      if key and key~="skip" and not self:BlessingGreaterSafe(key,entry.class,roster) then mixed=true; break end
    end
  end
  local detection=not same and (anyRoleChoice(f.blessingContext) or self.db.roleGuess==true or self.db.roleMarks~=nil and next(self.db.roleMarks)~=nil)
  local rowCount=#f.blessingRows
  local bTop=aTop-aHeight-(raid and 6 or 10)
  local bHeight=same and 78 or 38+rowCount*PAL_PITCH+6+(detection and 34 or 0)+(mixed and 18 or 0)
  putAt(f.blessingCardB,12,bTop); f.blessingCardB:SetHeight(bHeight)
  putAt(f.blessingTitleB,50,bTop-16); f.blessingTitleB:SetWidth(646)
  setTitle(f.blessingTitleA,L("Blessings"))
  setTitle(f.blessingTitleB,same and L("Same blessing for everyone") or L("By class")..((raid and scope>0) and " · "..L("Group %d",scope) or (raid and " · "..L("Raid defaults") or "")))
  if T.LayoutSectionRules then T.LayoutSectionRules() end
  f.blessingUniform:SetShown(same); f.blessingUniformLabel:Hide(); f.blessingUniformHelp:Hide()
  putAt(f.blessingUniform,28,bTop-42); f.blessingUniform:SetSize(360,26); f.blessingUniform:Update(); f.blessingUniform:SetAvailable(not A.Combat())
  -- The explanation lives in a tooltip so the card stays a single quiet row.
  if not f.blessingUniform.sameTip then
    f.blessingUniform.sameTip=true
    f.blessingUniform:HookScript("OnEnter",function(s) T.Tooltip(s,L("Same blessing for everyone"),L("This blessing applies to everyone. Saved class and player choices are inactive in this mode.")) end)
  end
  for _,h in ipairs(f.blessingHeaders) do h:Hide() end
  f.blessingFilterButton:SetShown(not same or not assignments)
  if f.blessingFilters then f.blessingFilters:Sync() end
  local detectionY=bTop-38-rowCount*PAL_PITCH
  f.blessingRoleGuess:SetShown(detection); f.blessingRoleMark:SetShown(detection)
  putAt(f.blessingRoleGuess,28,detectionY); putAt(f.blessingRoleMark,538,detectionY-1); f.blessingRoleMark:SetSize(150,24)
  f.blessingRoleGuess:SetChecked(self.db.roleGuess==true)
  f.blessingFooter:SetText(L(mixed and "Individual blessings: same-class assignments differ or include an excluded player." or same and "Switch to By class to use your saved class and player assignments." or "Player exceptions override class choices. Party and raid plans are separate."))
  f.blessingFooter:SetShown(mixed); putAt(f.blessingFooter,28,bTop-bHeight+16); f.blessingFooter:SetWidth(660)
  f.followBuffSettings:SetEnabled(true)
  if same then f.expandedBlessing=nil end
  f.updatingBlessingDetail=true; f.blessingDetail:Hide()
  for _,r in ipairs(f.blessingPlayerRows) do r:Hide(); r.entry=nil; r.guid=nil end
  local y=bTop-38
  for _,row in ipairs(f.blessingRows) do
    row:SetShown(not same); row:ClearAllPoints(); row:SetPoint("TOPLEFT",24,y); row:SetHeight(25); row.pick:Update()
    row.pick:SetSize(214,23); row.pick:ClearAllPoints(); row.pick:SetPoint("TOPLEFT",row,"TOPLEFT",124,-1)
    row.icon:SetSize(18,18); row.icon:ClearAllPoints(); row.icon:SetPoint("LEFT",row,"LEFT",8,0)
    row.pick:SetAvailable(editable)
    drawBlessingStrip(self,f,row,row.class,scope)
    local entries={}; for _,entry in ipairs(roster) do if entry.class==row.class and f.blessingContext==self:BlessingContext() and (not raid or scope==0 or entry.group==scope) then entries[#entries+1]=entry end end
    local exceptions=0
    for _,entry in ipairs(entries) do local value=self:GetBlessingPlayer(A.Call(UnitGUID,entry.unit),f.blessingContext); if value and value.choice then exceptions=exceptions+1 end end
    row.players:SetText(exceptions>0 and L(exceptions==1 and "%d exception" or "%d exceptions",exceptions) or L("Exceptions"))
    row.players:SetHeight(21); row.players:ClearAllPoints(); row.players:SetPoint("TOPLEFT",row,"TOPLEFT",552,-2)
    row.players:SetBackdropColor(exceptions>0 and .16 or 0,exceptions>0 and .14 or 0,exceptions>0 and .06 or 0,exceptions>0 and 1 or 0)
    -- Role pills: Tanks and Healers of this class with their own blessing.
    local badgeX=346
    for _,role in ipairs({"TANK","HEALER"}) do
      local badge=row.roleBadges[role]; local key=roleChoiceKey(f.blessingContext,role,row.class)
      if key and not same then
        badge.text:SetText(L(role=="TANK" and "Tanks" or "Healers")..": "..(key=="priority" and L("Priority list") or blessingName(key)))
        local width=badge.text:GetStringWidth(); width=math.max(60,(type(width)=="number" and width or 70)+16); badge:SetSize(width,20)
        badge:ClearAllPoints(); badge:SetPoint("LEFT",row,"LEFT",badgeX,0); badge:Show(); badgeX=badgeX+width+6
      else badge:Hide() end
    end
    -- Role choices and exceptions are reachable for every class, even before anyone of it joins the group.
    row.players:SetEnabled(not A.Combat()); row.players:SetAlpha(1)
    T.Glyph(row.players.arrow,f.expandedBlessing==row.class and "up" or "down",12)
    local chosen=self:GroupBlessingSettings(row.class,scope,true,f.blessingContext); local status="Current settings"
    if assignments then
      status=#entries==0 and "No group players" or "Individual"
      if not active then status="Party / raid inactive"
      elseif chosen=="skip" then status="Skipped"
      elseif #entries>0 then
        local first=self:BlessingChoice(entries[1]); local def=self:FindBuff(first)
        if first=="skip" then status="Skipped / excluded"
        elseif not def or not self:Resolve(def,entries[1].unit) then status="Not learned / target level"
        elseif not self:BlessingGreaterSafe(first,row.class,roster) then status="Individual: mixed / excluded"
        elseif not settings.smartGroup then status="Individual: Greater off"
        elseif #entries>=self:BlessingGroupNeed(self:FindBuff(def.groupKey)) then status="|cff88dd88Greater allowed|r"
        else status="Individual: below threshold" end
      end
    end
    addHelp(row.players,"Player exceptions",L(status).."\n"..L("Click to expand or collapse individual player choices."))
    local rowTop=y; y=y-PAL_PITCH
    if f.expandedBlessing==row.class then
      f.blessingDetailClass=row.class
      updateBlessingPlayers(self,f,entries,className(row.class),editable,math.max(rowTop-29,PAL_LIMIT+262))
    end
  end
  f.updatingBlessingDetail=false
end

function B:BuildSupplyOptions(parent)
  local f=self.options
  local p=CreateFrame("Frame",nil,parent)
  p:SetPoint("TOPLEFT",0,-36); p:SetPoint("BOTTOMRIGHT",0,0); f.supplyBody=p
  label(p,L("Supplies"),18,-16,"GameFontNormalLarge")
  label(p,L("Optional bag-stock warnings for selected weapon consumables and buff items."),18,-42,"GameFontDisableSmall",670)
  f.supplyEnable=check(p,L("Enable supply warnings"),18,-44,function(c) setAndRefresh("suppliesEnabled",c:GetChecked()==true); B:UpdateSupplyOptions() end)
  addHelp(f.supplyEnable,"Supply warnings","Shows a small stock indicator beside BuffTap. Counts carried usable items only. No purchases, bank tracking, or changes to casting priorities.")
  -- Track any item: shift-click or drag it into the box, or type its name, then press Enter or Add.
  -- Supplies reminder icon (look and position under Customization > Supplies).
  f.supplyShowIcon=check(p,L("Reminder icon"),20,-70,function(c) if not A.Combat() then B.db.supplyReminder=c:GetChecked()==true; B:UpdateSupplyBadge() end end)
  f.supplyAnywhereCheck=check(p,L("Outside towns"),230,-70,function(c) if not A.Combat() then B.db.supplyAnywhere=c:GetChecked()==true; B:UpdateSupplyBadge(); B:UpdateSupplyOptions() end end)
  addHelp(f.supplyShowIcon,"Reminder icon","An icon that appears when something you track runs low. Left-click opens Supplies, right-click snoozes it, drag to move. Change its look under Customization > Supplies.")
  addHelp(f.supplyAnywhereCheck,"Outside towns","Off: outside cities and inns, only items marked Everywhere show. On: every tracked item shows everywhere out of combat.")
  label(p,L("Add by name"),436,-75,"GameFontHighlightSmall",86)
  f.supplyAddBox=editbox(p,526,-70,104,false); f.supplyAddBox:SetJustifyH("LEFT")
  local function addItem()
    if A.Combat() then return end
    local text=f.supplyAddBox:GetText()
    local ok,why=B:AddSupplyItem(text)
    if ok then f.supplyAddBox:SetText(""); f.supplyAddBox:ClearFocus() elseif why then B.Print(why) end
    B:UpdateSupplyOptions()
  end
  f.supplyAddBox:SetScript("OnEnterPressed",addItem)
  f.supplyAddBox:SetScript("OnEscapePressed",function(e) e:SetText(""); e:ClearFocus() end)
  local function dropped(e)
    local kind,id; if GetCursorInfo then kind,id=GetCursorInfo() end
    if kind=="item" and A.Number(id) then ClearCursor(); e:SetText(tostring(id)); addItem() end
  end
  f.supplyAddBox:SetScript("OnReceiveDrag",dropped); f.supplyAddBox:SetScript("OnMouseDown",dropped)
  local insert=(ChatFrameUtil and ChatFrameUtil.InsertLink and "ChatFrameUtil") or (ChatEdit_InsertLink and "ChatEdit_InsertLink")
  if insert=="ChatEdit_InsertLink" then hooksecurefunc("ChatEdit_InsertLink",function(link) if f.supplyAddBox:HasFocus() and A.Text(link) then f.supplyAddBox:SetText(link) end end)
  elseif insert then hooksecurefunc(ChatFrameUtil,"InsertLink",function(link) if f.supplyAddBox:HasFocus() and A.Text(link) then f.supplyAddBox:SetText(link) end end) end
  f.supplyAdd=button(p,L("Add"),636,-69,56,addItem)
  addHelp(f.supplyAddBox,"Add by name","Type an item's name and press Enter, or click in this box and then shift-click the item. The easiest way: drag the item from your bags onto the list below. BuffTap only warns about stock; it never uses these items.")
  f.supplyChat=check(p,L("Private chat alerts"),20,-102,function(c) setAndRefresh("suppliesChat",c:GetChecked()==true) end)
  f.supplySound=check(p,L("Alert sound"),230,-102,function(c) setAndRefresh("suppliesSound",c:GetChecked()==true) end)
  f.supplyReady=check(p,L("Private ready-check summary"),440,-102,function(c) setAndRefresh("suppliesReadyCheck",c:GetChecked()==true) end)
  addHelp(f.supplyChat,"Private stock alerts","One message when an enabled supply becomes low or empty. Restocking above its minimum resets the warning. Nothing is sent to other players.")
  addHelp(f.supplyReady,"Ready-check supply summary","Reports enabled supply shortages to you when a ready check starts. This checks stock, not raid buffs, cooldowns, or whether you are ready to fight. In combat, reports wait for combat to end, for up to 30 seconds.")
  -- Tiles behind the switch grid, anchored to each control.
  T.PlaceCentered(f.supplyAdd,636,-83) -- level with the add box beside it
  f.supplyTiles={card(p,12,-62,692,76)}
  -- The list is a drop target: drag any item from your bags onto it to start tracking it.
  local list=CreateFrame("Frame",nil,p,"BackdropTemplate"); f.supplyList=list
  list:SetPoint("TOPLEFT",12,-154); list:SetSize(692,276)
  -- Column headers live inside the card, aligned to the row fields.
  -- Column centers inside a row; the list itself starts 10 px further left.
  local col={count=264,minimum=334,target=402,everywhere=470,shortfall=546}
  local function head(text,center,width) return {text,center+10-width/2,width} end
  for _,h in ipairs({{L("Track / supply"),20,200,"LEFT"},head(L("Usable"),col.count,64),head("Warn below",col.minimum,74),head("Want",col.target,62),
    head("Everywhere",col.everywhere,72),head("Missing",col.shortfall,76)}) do
    local plain=h[4]~="LEFT"
    local fs=label(list,h[1],h[2],-12,plain and T.fonts.Small or T.fonts.Section,h[3]); fs:SetJustifyH(h[4] or "CENTER"); fs:SetWordWrap(false)
    if plain then fs:SetTextColor(unpack(T.muted)) else fs.sectionRight=236; T.SectionTitle(fs) end
  end
  list:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
  list:SetBackdropColor(unpack(T.card)); list:SetBackdropBorderColor(1,1,1,.07)
  list.drop=list:CreateFontString(nil,"OVERLAY","GameFontNormalLarge"); list.drop:SetPoint("CENTER"); list.drop:Hide()
  list.drop:SetText(L("Drop to track this item"))
  list.empty=list:CreateFontString(nil,"OVERLAY","GameFontDisableSmall"); list.empty:SetPoint("TOP",0,-96); list.empty:SetWidth(460); list.empty:SetJustifyH("CENTER")
  list.empty:SetText(L("Nothing tracked yet. Drag an item from your bags onto this list."))
  local function dropOnList()
    local kind,id; if GetCursorInfo then kind,id=GetCursorInfo() end
    if kind=="item" and A.Number(id) and not A.Combat() then
      ClearCursor(); local ok,why=B:AddSupplyItem(tostring(id)); if not ok and why then B.Print(why) end
      B:UpdateSupplyOptions(); return true
    end
  end
  f.supplyDrop=dropOnList
  list:EnableMouse(true); list:SetScript("OnReceiveDrag",dropOnList); list:SetScript("OnMouseUp",dropOnList)
  list.elapsed=0
  list:SetScript("OnUpdate",function(s,dt)
    s.elapsed=s.elapsed+dt; if s.elapsed<.1 then return end; s.elapsed=0
    local kind=GetCursorInfo and GetCursorInfo()
    local holding=kind=="item"
    if holding~=s.holding then
      s.holding=holding
      if holding then s:SetBackdropBorderColor(1,.42,.07,1) else s:SetBackdropBorderColor(1,1,1,.07) end
      if holding then s:SetBackdropColor(0,0,0,.75) else s:SetBackdropColor(unpack(T.card)) end; s.drop:SetShown(holding)
    end
  end)
  f.supplyRows={}
  for i=1,5 do
    local row=CreateFrame("Frame",nil,p,"BackdropTemplate")
    row:SetSize(672,43); row:SetPoint("TOPLEFT",22,-186-(i-1)*47)
    row:EnableMouse(true); row:SetFrameLevel(list:GetFrameLevel()+2)
    row:SetScript("OnReceiveDrag",function() f.supplyDrop() end)
    row:HookScript("OnMouseUp",function() f.supplyDrop() end)
    row:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"}); row:SetBackdropColor(unpack(T.row)); T.Row(row,8)
    row.enable=check(row,"",0,-10,function(c)
      if A.Combat() then return end
      local entry=c:GetParent().entry
      if entry then entry.settings.enabled=c:GetChecked()==true; B:InvalidateSupplies(false); B:UpdateSupplyOptions() end
    end)
    row.icon=row:CreateTexture(nil,"ARTWORK"); row.icon:SetSize(28,28); row.icon:SetPoint("TOPLEFT",27,-7); row.icon:SetTexCoord(.08,.92,.08,.92)
    row.name=label(row,"",64,-6,"GameFontHighlight",166)
    row.name:SetWordWrap(false); row.name:SetHeight(16)
    row.state=label(row,"",64,-24,"GameFontDisableSmall",166); row.state:SetWordWrap(false)
    row.count=label(row,"",col.count-26,-15,"GameFontHighlightSmall",52); row.count:SetJustifyH("CENTER")
    row.minimum=editbox(row,col.minimum-28,-10,56,true)
    row.target=editbox(row,col.target-28,-10,56,true)
    row.everywhere=check(row,"",col.everywhere-12,-10,function(c)
      if A.Combat() then return end
      local entry=c:GetParent().entry
      if entry then entry.settings.anywhere=c:GetChecked()==true; B:UpdateSupplyBadge(); B:UpdateSupplyOptions() end
    end)
    addHelp(row.everywhere,"Everywhere","On: this item's low-stock reminder shows anywhere out of combat. Off: it only shows while resting in a city or inn.")
    row.shortfall=label(row,"",col.shortfall-37,-15,"GameFontHighlightSmall",74); row.shortfall:SetJustifyH("CENTER")
    for _,field in ipairs({"minimum","target"}) do
      local key=field
      local edit=row[key]
      if edit.SetMaxLetters then edit:SetMaxLetters(4) end
      local function commit(e)
        if not e.supplyDirty then return end
        e.supplyDirty=nil
        local entry=row.entry
        if A.Combat() or not entry or B.db.supplySettings[entry.key]~=entry.settings then return end
        local settings=entry.settings
        local value=tonumber(e:GetText())
        if A.Number(value) then
          settings[key]=math.max(1,math.min(9999,math.floor(value)))
          if settings.target<settings.minimum then
            settings.target=settings.minimum
            f.supplyFeedback=L("Want was raised to %d to match Warn below.",settings.target)
          end
          B:InvalidateSupplies(false)
          if f.updatingSupplies then f.supplyCommitDuringUpdate=true end
        end
        e:SetText(tostring(settings[key]))
        if not f.updatingSupplies then B:UpdateSupplyOptions() end
      end
      edit:SetScript("OnEditFocusGained",function()
        f.supplyFeedback=nil
        f.supplyHint:SetText(L("Changes save when you leave the field. Press Escape to cancel."))
      end)
      edit:SetScript("OnTextChanged",function(e,userInput) if userInput then e.supplyDirty=true end end)
      edit:SetScript("OnEditFocusLost",function(e)
        if e.supplyDirty then commit(e)
        elseif not f.updatingSupplies then B:UpdateSupplyOptions() end
      end)
      edit:SetScript("OnEnterPressed",function(e) e.supplyDirty=true; commit(e); e:ClearFocus() end)
      edit:SetScript("OnEscapePressed",function(e)
        e.supplyDirty=nil
        e:ClearFocus()
        B:UpdateSupplyOptions()
      end)
      edit:SetScript("OnTabPressed",function(e)
        local backwards=IsShiftKeyDown()
        if (key=="target" and backwards) or (key=="minimum" and not backwards) then
          e:ClearFocus()
          local nextEdit=row[key=="minimum" and "target" or "minimum"]
          nextEdit:SetFocus(); nextEdit:HighlightText()
        else
          e:ClearFocus()
        end
      end)
    end
    addHelp(row.minimum,"Warn below","Alert when usable stock falls below this number. Zero stock always warns.")
    addHelp(row.target,"Want","Desired stock. Always at least Warn below.")
    row.remove=button(row,L("Remove"),604,-9,62,function(b)
      local entry=b:GetParent().entry
      if entry and entry.kind=="custom" and entry.itemID and not A.Combat() then
        B:RemoveSupplyItem(entry.itemID); B:UpdateSupplyOptions()
      end
    end)
    row.remove:SetSize(62,24); row.remove:Show(); addHelp(row.remove,"Stop tracking","Remove this item from Supplies.")
    -- The disabled button needs a separate hover target to explain the source.
    row.removeHelp=CreateFrame("Frame",nil,row)
    row.removeHelp:SetAllPoints(row.remove); row.removeHelp:SetFrameLevel(row.remove:GetFrameLevel()+1)
    row.removeHelp:EnableMouse(true); row.removeHelp:Hide()
    row.removeHelp:SetScript("OnEnter",function(hover)
      local entry=row.entry
      if not entry then return end
      local body=entry.switch=="reagents" and L("Turn off Track class reagents to remove this row.")
        or entry.switch=="shards" and L("Turn off Track Soul Shards to remove this row.")
        or entry.kind=="auto" and L("Turn off Track ammo and pet food to remove this row.")
        or entry.kind=="consumable" and L("Change your Consumables selection to remove this row.")
        or L("Change your Weapons selection to remove this row.")
      T.Tooltip(hover,L("Remove"),body)
    end)
    row.removeHelp:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
    addHelp(row.target,L("Desired stock"),"Your personal target quantity. Missing shows how many more usable items would reach it. BuffTap does not buy them. Press Enter to save.")
    f.supplyRows[i]=row
  end
  -- More than five tracked supplies (several elixirs, for example): scroll the list.
  f.supplyOffset=0
  f.supplyScroll=CreateFrame("Slider",nil,p,"OptionsSliderTemplate"); f.supplyScroll:SetOrientation("VERTICAL")
  f.supplyScroll:SetSize(12,230); f.supplyScroll:SetPoint("TOPLEFT",692,-190); f.supplyScroll:SetMinMaxValues(0,1); f.supplyScroll:SetValueStep(1)
  if f.supplyScroll.SetObeyStepOnDrag then f.supplyScroll:SetObeyStepOnDrag(true) end
  for _,part in ipairs({"Text","Low","High"}) do if f.supplyScroll[part] then f.supplyScroll[part]:Hide() end end
  f.supplyScroll:SetScript("OnValueChanged",function(s,value)
    if s.silent or A.Combat() then return end
    f.supplyOffset=math.floor(value+.5); B:UpdateSupplyOptions()
  end)
  local function wheel(_,delta)
    if A.Combat() then return end
    f.supplyOffset=math.max(0,math.min(f.supplyMaxOffset or 0,(f.supplyOffset or 0)-delta)); B:UpdateSupplyOptions()
  end
  for _,row in ipairs(f.supplyRows) do row:EnableMouseWheel(true); row:SetScript("OnMouseWheel",wheel) end
  f.supplyList:EnableMouseWheel(true); f.supplyList:SetScript("OnMouseWheel",wheel)
  f.supplyScroll:ClearAllPoints(); f.supplyScroll:SetPoint("TOPRIGHT",f.supplyList,"TOPRIGHT",-2,-34)
  f.supplyEmpty=label(p,"",34,-206,"GameFontHighlightSmall",640)
  f.supplySnooze=button(p,L("Snooze 10 min"),18,-478,122,function() B:SnoozeSupplies() end)
  f.supplyRestore=button(p,L("Restore alerts"),150,-478,118,function() B:RestoreSupplies() end)
  f.supplyHunter=check(p,L("Track ammo and pet food"),286,-478,function(c) setAndRefresh("supplyHunter",c:GetChecked()==true); B:InvalidateSupplies(true); B:UpdateSupplyOptions() end)
  T.PlaceCentered(f.supplyHunter,286,-478-f.supplyRestore:GetHeight()/2)
  addHelp(f.supplyHunter,L("Track ammo and pet food"),L("Follows your equipped ammo and the pet food BuffTap would use, even when you change them. Pet food needs Remind me to feed my pet."))
  -- Same place as the Hunter switch; only one of them applies to a class.
  f.supplyShards=check(p,L("Track Soul Shards"),286,-478,function(c) setAndRefresh("supplyShards",c:GetChecked()==true); B:InvalidateSupplies(true); B:UpdateSupplyOptions() end)
  T.PlaceCentered(f.supplyShards,286,-478-f.supplyRestore:GetHeight()/2)
  addHelp(f.supplyShards,L("Track Soul Shards"),L("Warns you before you run out. Without a shard, reminders to summon most demons or create stones pause."))
  -- Warlocks have both switches, so theirs sits on the line below.
  f.supplyReagents=check(p,L("Track class reagents"),286,-478,function(c) setAndRefresh("supplyReagents",c:GetChecked()==true); B:InvalidateSupplies(true); B:UpdateSupplyOptions() end)
  addHelp(f.supplyReagents,L("Track class reagents"),L("Lists the reagents your spells use, each with its own warning level. Rows covered by the Reagent Economy perk never warn."))
  -- Longer translations wrap instead of running under Check supplies.
  for _,box in ipairs({f.supplyHunter,f.supplyShards,f.supplyReagents}) do
    box.Text:SetWidth(226); box.Text:SetJustifyH("LEFT"); box.Text:SetWordWrap(true)
  end
  button(p,L("Check supplies"),566,-478,126,function() B:ReportSupplies() end)
  f.supplyHint=label(p,"Drag any item from your bags onto the list to track it. Warnings do not block your buff queue.",18,-444,"GameFontDisableSmall",660)
end

function B:UpdateSupplyOptions()
  local f=self.options
  if not f or not f.supplyBody or A.Combat() then return end
  if f.updatingSupplies then return end
  f.updatingSupplies=true
  local entries=self:SupplyDisplayEntries()
  f.supplyEnable:SetChecked(self.db.suppliesEnabled)
  f.supplyShards:SetShown(self:ReadinessClass()=="WARLOCK"); f.supplyShards:SetChecked(self.db.supplyShards==true)
  T.PlaceCentered(f.supplyReagents,286,-478-f.supplyRestore:GetHeight()/2-(self:ReadinessClass()=="WARLOCK" and 30 or 0))
  f.supplyReagents:SetShown(self:HasClassReagents()); f.supplyReagents:SetChecked(self.db.supplyReagents==true)
  f.supplyHunter:SetShown(self:ReadinessClass()=="HUNTER"); f.supplyHunter:SetChecked(self.db.supplyHunter==true)
  if self.NormalizeSupplyReminder then self:NormalizeSupplyReminder() end
  if f.supplyShowIcon then f.supplyShowIcon:SetChecked(self.db.supplyReminder); f.supplyAnywhereCheck:SetChecked(self.db.supplyAnywhere) end
  f.supplyChat:SetChecked(self.db.suppliesChat); f.supplySound:SetChecked(self.db.suppliesSound); f.supplyReady:SetChecked(self.db.suppliesReadyCheck)
  f.supplyMaxOffset=math.max(0,#entries-#f.supplyRows)
  if f.supplyList and f.supplyList.empty then f.supplyList.empty:SetShown(#entries==0) end
  f.supplyOffset=math.max(0,math.min(f.supplyOffset or 0,f.supplyMaxOffset))
  if f.supplyScroll then
    f.supplyScroll.silent=true; f.supplyScroll:SetMinMaxValues(0,math.max(1,f.supplyMaxOffset)); f.supplyScroll:SetValue(f.supplyOffset); f.supplyScroll.silent=false
    f.supplyScroll:SetShown(f.supplyMaxOffset>0)
  end
  for i,row in ipairs(f.supplyRows) do
    local entry=entries[i+(f.supplyOffset or 0)]
    if row.entry and (not entry or row.entry.key~=entry.key) then row.minimum:ClearFocus(); row.target:ClearFocus() end
    row.entry=entry; row:SetShown(entry~=nil)
    if entry then
      -- Outside towns covers every item. Show that, and keep each saved choice for later.
      row.everywhere:SetChecked(self.db.supplyAnywhere==true or entry.settings.anywhere==true); row.everywhere:SetEnabled(self.db.supplyAnywhere~=true)
      row.enable:SetChecked(entry.settings.enabled); row.icon:SetTexture(entry.icon or B.QuestionIcon); row.name:SetText(entry.kind=="consumable" and entry.family and entry.name==entry.family.name and L(entry.name) or entry.name)
      local removable=entry.kind=="custom"
      row.remove:SetEnabled(removable)
      row.removeHelp:SetShown(not removable)
      local states={loading="Inventory settling",unknown="Stock or item data unavailable",empty=L("Out of stock"),unusable="Carried, none usable",low="Low stock",ok="Stock ready",waived="Not needed"}
      row.state:SetText(L(states[entry.state] or "Unknown"))
      local good,warn=entry.state=="ok",(entry.state=="empty" or entry.state=="low" or entry.state=="unusable")
      if good then row.state:SetTextColor(.42,.82,.5) elseif warn then row.state:SetTextColor(1,.62,.2) else row.state:SetTextColor(unpack(T.muted)) end
      row.count:SetText(entry.count~=nil and (entry.uses and L("%d uses",entry.count) or tostring(entry.count)) or "?")
      if not row.minimum:HasFocus() then row.minimum:SetText(tostring(entry.settings.minimum)) end
      if not row.target:HasFocus() then row.target:SetText(tostring(entry.settings.target)) end
      row.shortfall:SetText(entry.shortfall~=nil and tostring(entry.shortfall) or "?")
      row.searchCoverageId="sup.stock"
      addHelp(row,entry.name,L(entry.detail).."\n"..L("Carried: %s. Unreadable counts never trigger a shortage warning.",tostring(entry.carried or "?"))..
        (entry.mappingMismatch and "\n"..L("An item effect differs from BuffTap's supported catalog and is excluded.") or ""))
      -- Counts can settle while the pointer rests on the row; refresh the open tooltip too.
      if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(row) then
        local refresh=row:GetScript("OnEnter"); if refresh then refresh(row) end
      end
    end
  end
  f.supplyEmpty:Hide()
  f.supplyEmpty:SetText(L(not self.db.enabled and "Enable BuffTap to resume supply tracking." or "Nothing tracked yet. Drag an item from your bags onto this list to track it."))
  f.supplyHint:SetText(f.supplyFeedback or L(self:SupplySnoozed() and "Stock alerts are snoozed for 10 minutes; ready-check summaries remain available." or
    "Drag any item from your bags onto the list to track it. Warnings do not block your buff queue."))
  f.updatingSupplies=nil
  if f.supplyCommitDuringUpdate then
    f.supplyCommitDuringUpdate=nil; self:UpdateSupplyOptions()
  end
end

function B:ShowSuppliesOptions()
  if not self:ModuleOn("supplies") then self:FeatureOffMessage(); return end
  if A.Combat() then return end
  self:Options(); self.options.selectTab(TAB.Supplies)
end

function B:CaptureBinding(target)
  if A.Combat() then return end
  if not self.capture then
    local f=CreateFrame("Frame",nil,UIParent,"BackdropTemplate"); self.capture=f
    f:SetAllPoints(); f:SetFrameStrata("FULLSCREEN_DIALOG"); f:EnableKeyboard(true); f:EnableMouse(true); f:EnableMouseWheel(true); f:SetPropagateKeyboardInput(false)
    local bg=f:CreateTexture(nil,"BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0.01,0.02,0.04,0.90)
    local logo=f:CreateTexture(nil,"ARTWORK"); logo:SetSize(88,88); logo:SetPoint("CENTER",0,78); logo:SetTexture(ICON_PATH)
    local hint=f:CreateFontString(nil,"OVERLAY",T.FontName("GameFontNormalLarge")); hint:SetPoint("CENTER",0,-8); hint:SetJustifyH("CENTER")
    local gamepadHint=f.EnableGamePadButton and ("\n"..L("Or press and release a controller button")) or ""
    hint:SetText(L("Set BuffTap binding").."\n\n"..L("Press a key, middle/side mouse button, or scroll wheel")..gamepadHint.."\n"..L("Left/right click requires Shift, Ctrl, or Alt").."\n|cff8aa5b8"..L("Escape cancels").."|r")
    f.hint=hint; f.hintRest=(hint:GetText() or ""):match("^[^\n]*(.*)$") or ""
    local function withModifiers(key)
      if IsShiftKeyDown() then key="SHIFT-"..key end
      if IsControlKeyDown() then key="CTRL-"..key end
      if IsAltKeyDown() then key="ALT-"..key end
      return key
    end
    local function bind(key)
      if A.Combat() then f:Hide(); return end
      local keys=B:NormalizeBindings({key})
      if #keys==0 then return end
      -- One key cannot drive both buttons: the newest choice wins and is removed from the other list.
      local other=f.target=="nearby" and B.db.keys or B.db.nearbyKeys or {}
      for i=#other,1,-1 do if other[i]==keys[1] then table.remove(other,i) end end
      if f.target=="nearby" then B.db.nearbyKeys=keys else B.db.keys=keys end
      -- Either list may have changed: rebind the Nearby key now so one key never drives both buttons.
      if B.nearbyFrame then B:UpdateNearbyWindow() end
      if B.ApplyNearbyBinding then B:ApplyNearbyBinding() end
      f:Hide(); B.appearance=nil; B:RequestRefresh("binding",0); B:Status(false)
      if B.options and B.options:IsShown() then B:Options() end
      if B.onboarding and B.onboarding:IsShown() then if B.onboarding.stage=="tiles" and B.OnboardingTilesPage then B:OnboardingTilesPage() elseif B.OnboardingFeaturesPage then B:OnboardingFeaturesPage() end end
    end
    f:SetScript("OnKeyDown",function(_,key)
      if key=="ESCAPE" then f:Hide(); return end
      if key:find("SHIFT") or key:find("CTRL") or key:find("ALT") or key:find("META") then return end
      bind(withModifiers(key))
    end)
    f:SetScript("OnMouseDown",function(_,btn)
      if (btn=="LeftButton" or btn=="RightButton") and not (IsShiftKeyDown() or IsControlKeyDown() or IsAltKeyDown()) then return end
      if btn=="LeftButton" then bind(withModifiers("BUTTON1"))
      elseif btn=="RightButton" then bind(withModifiers("BUTTON2"))
      elseif btn=="MiddleButton" then bind(withModifiers("BUTTON3"))
      elseif type(btn)=="string" and btn:match("^Button%d+$") then bind(withModifiers(btn:upper())) end
    end)
    f:SetScript("OnMouseWheel",function(_,delta) bind(withModifiers(delta>0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN")) end)
    if f.EnableGamePadButton then
      f:SetScript("OnShow",function(frame) frame:EnableGamePadButton(true) end)
      f:SetScript("OnHide",function(frame)
        frame:EnableGamePadButton(false)
        frame.padButton,frame.padChord=nil,nil
      end)
      f:SetScript("OnGamePadButtonDown",function(frame,button)
        if not frame:IsShown() or A.Combat() or type(button)~="string" or not button:match("^PAD[%w]+$") then return end
        if IsKeyPressIgnoredForBinding and IsKeyPressIgnoredForBinding(button) then return end
        frame.padButton=button
        frame.padChord=CreateKeyChordStringUsingMetaKeyState and CreateKeyChordStringUsingMetaKeyState(button) or withModifiers(button)
      end)
      f:SetScript("OnGamePadButtonUp",function(frame,button)
        -- Wait for release so choosing a button cannot fire a newly bound item action.
        if frame:IsShown() and frame.padChord and button==frame.padButton then bind(frame.padChord) end
      end)
    end
    f:RegisterEvent("PLAYER_REGEN_DISABLED"); f:SetScript("OnEvent",function() f:Hide() end)
  end
  self.capture.target=target
  if self.capture.hint and self.capture.hintRest then
    self.capture.hint:SetText(L(target=="nearby" and "Set Nearby key" or "Set BuffTap binding")..self.capture.hintRest)
  end
  self.capture:Show()
end

local function logicalBuffs()
  local out={}
  for _,b in ipairs(B:ClassList(B:EditorSettings("buffs"))) do
    local supported=B:Supported(b)
    if supported and not b.singleKey then out[#out+1]=b end
  end
  return out
end

function B:MoveBuffPriority(key,destination)
  if A.Combat() then return false end
  local list=logicalBuffs(); local from,to
  for i,def in ipairs(list) do if def.key==key then from=i end; if def.key==destination then to=i end end
  if not from or not to or from==to then return false end
  table.insert(list,to,table.remove(list,from))
  for i,def in ipairs(list) do self:EditorSettings("buffs").priorities[def.key]=i end
  self.blessingClassList=nil; self:InvalidateAura(); self:RequestRefresh("buff order",0); self:Options()
  return true
end

-- Same as above for the friendly target and Nearby, with their own numbers.
function B:MoveTargetPriority(key,destination)
  if A.Combat() then return false end
  local list=self:TargetAssignableBuffs(); local from,to
  for i,def in ipairs(list) do if def.key==key then from=i end; if def.key==destination then to=i end end
  if not from or not to or from==to then return false end
  table.insert(list,to,table.remove(list,from))
  for i,def in ipairs(list) do self.db.targetPriorities[self:RootKey(def)]=i end
  self:InvalidateAura(); self:RequestRefresh("target buff order",0); self:Options()
  return true
end

local function pairedGroupName(b)
  if not b.groupKey then return nil end
  local g=B:FindBuff(b.groupKey)
  return g and spellLabel(g) or nil
end

local function groupAssignableBuffs()
  return B:GroupAssignableBuffs()
end

local function targetAssignableBuffs()
  return B:TargetAssignableBuffs()
end

-- The family's own item icon when nothing usable is carried, instead of a question mark.
local function familyIcon(family)
  for _,item in ipairs(family.items or {}) do
    local info=B.ConsumableItemInfo and B:ConsumableItemInfo(item.id,item)
    local icon=info and info.texture or item.icon
    if icon and icon~=134400 then return icon end
    icon=B:IconFor(item.id,item.useSpell,item.icon)
    if icon~=B.QuestionIcon then return icon end
  end
  return B.QuestionIcon
end
local function consumableChoiceLabel(family,settings)
  settings=settings or B:EditorSettings("consumables")
  local id=B.ConsumableChoiceID and B:ConsumableChoiceID(family,settings)
  if not id then
    if family.explicitChoice then return L("Choose an item"),familyIcon(family) end
    local item=B.PreferredConsumableItem and B:PreferredConsumableItem(family,settings)
    local kind=B:ConsumableAutoType(family,settings)
    local typeLabel=kind~="all" and L("Auto: %s",B:ConsumableAutoTypeName(kind))
    if item then
      local info=B.ConsumableItemInfo and B:ConsumableItemInfo(item.id,item)
      local name=(info and info.name) or item.name or ("Item "..tostring(item.id))
      return typeLabel and (typeLabel..": "..name) or L("Best available: %s",name), (info and info.texture or B:IconFor(item.id,item.useSpell,item.icon))
    end
    return typeLabel and (typeLabel..L(" (none in bags)")) or L("Best available (none in bags)"),familyIcon(family)
  end
  for _,item in ipairs(family.items or {}) do
    if item.id==id then
      local info=B.ConsumableItemInfo and B:ConsumableItemInfo(id,item)
      return (info and info.name or item.name), (info and info.texture or B:IconFor(item.id,item.useSpell,item.icon))
    end
  end
  return L("Best available (none in bags)"),familyIcon(family)
end

-- Helpers share the main window and tab lifecycle. Compact descriptions keep
-- the separated sections visible together; detailed help stays in tooltips.
local function groupCheckRange(host,x,y)
  local control=check(host,L("Group check everywhere"),x,y,function(c)
    if A.Combat() then c:SetChecked(B.db.groupCheckConsumablesEverywhere==true); return end
    B.db.groupCheckConsumablesEverywhere=c:GetChecked()==true
    B:RefreshGroupCheck(); B:UpdateGroupCheckStrip()
  end)
  if control.Text then control.Text:SetWidth(150) end
  addHelp(control,"Group check everywhere","Group check: also check food, flasks and elixirs outside dungeons and raids. Off (default): consumables are only checked inside instances.")
  return control
end

-- Sample rows are visual only. They never enter the roster, report or live frame.
function B:BuildCheckSettings(root,p)
  root.checkPage=p
  T.Banner(p,"BannerGroups")
  local function section(text,x,y,w,h,right)
    local frame=card(p,x,y,w,h)
    local heading=label(p,text,x+16,y-13,T.fonts.Section)
    heading.sectionRight=right or x+w-16
    T.SectionTitle(heading,heading.sectionRight)
    return frame
  end
  p.groupCheckOpen=button(p,"Open Group check",500,-15,204,function()
    if not B:GroupCheckRosterMode() then p.detail=true; B:UpdateCheckSettings(); return end
    if not A.Combat() then B:OpenGroupCheck() end
  end)
  addHelp(p.groupCheckOpen,"Open Group check","Shows missing buffs and consumables before a fight in a party or raid. Only buffs someone in the group can cast are checked. Also /bt check or Ctrl-click the minimap button.")
  p.filters=section("What to check",12,-206,692,112)
  p.classes=check(p,"Class buffs",28,-244)
  p.classes:SetChecked(true); p.classes:Disable()
  p.classes.Text:SetWidth(124); p.classes.Text:SetWordWrap(true)
  label(p,"Class buffs are always checked when someone in the group can provide them.",28,-282,"GameFontDisableSmall",660)
  local names={food="Food",flask="Flask",elixirs="Elixirs"}
  for i,key in ipairs(self.GroupCheckChecksOrder) do
    local c=check(p,names[key],28+i*165,-244,function(toggle)
      B:SetGroupCheckCheck(key,toggle:GetChecked()==true)
      B:ScheduleGroupCheckStrip(.5)
    end)
    c.Text:SetWidth(122); c.Text:SetWordWrap(true); c:SetHitRectInsets(0,-136,0,0)
    p[key]=c
  end
  p.stripCard=section("Quick strip",12,-330,340,166)
  p.autoCard=section("Automatic checks",364,-330,340,166)
  p.stripEnabled=check(p,"Show missing buffs in",28,-368,function(c)
    B.db.helperCoverage=c:GetChecked()==true
    B.groupCheckDismissed=nil
    if B.db.helperCoverage then B:ScheduleGroupCheckStrip(.5) elseif B.groupCheckStrip then B.groupCheckStrip:Hide() end
    B:UpdateCheckSettings()
  end)
  p.stripEnabled.Text:SetWidth(265); p.stripEnabled.Text:SetWordWrap(true)
  addHelp(p.stripEnabled,"Show missing buffs in","A small bar lists missing buffs and consumables when someone in the chosen kind of group is missing something, and hides once everyone is covered. It closes in combat. Open the full Group check from this card.")
  p.groupCheckAuto=selector(p,"",28,-404,308,function() return B:GroupCheckAutoChoices() end,function(v)
    if A.Combat() then return end
    B.db.groupCheckAuto=v; B.groupCheckDismissed=nil; B:UpdateCheckSettings(); B:ScheduleGroupCheckStrip(.5)
  end)
  p.groupCheckAuto.searchCoverageId="helpers.coverage"
  addHelp(p.groupCheckAuto,"Show missing buffs in","Raids only, or parties and raids.")
  label(p,"Hides in combat or when everyone is covered.",28,-447,"GameFontDisableSmall",306)
  p.groupCheckReady=check(p,"Open on ready check",380,-368,function(c)
    B.db.groupCheckReadyCheck=c:GetChecked()==true; B:UpdateCheckSettings()
  end)
  p.groupCheckReady.Text:SetWidth(265); p.groupCheckReady.Text:SetWordWrap(true)
  addHelp(p.groupCheckReady,"Open on ready check","When you start a ready check as raid leader or assist, or as party leader, Group check opens. It still closes in combat.")
  root.groupCheckEverywhere=groupCheckRange(p,380,-404)
  root.groupCheckEverywhere:Show()
  root.groupCheckEverywhere.Text:SetWidth(265); root.groupCheckEverywhere.Text:SetWordWrap(true)
  label(p,"Off (default): Group check only checks consumables in dungeons and raids.",380,-447,"GameFontDisableSmall",308)
  p.preview=section("PREVIEW",12,-508,692,282,350)
  p.quick=button(p,"Quick strip",370,-517,158,function() p.detail=false; B:UpdateCheckSettings() end)
  p.details=button(p,"Details",536,-517,152,function() p.detail=true; B:UpdateCheckSettings() end)
  addHelp(p.details,"Details","Shows missing buffs and consumables before a fight in a party or raid. Only buffs someone in the group can cast are checked. Also /bt check or Ctrl-click the minimap button.")
  p.details.searchCoverageId="check.preview"
  p.quick.navStyle="segment"; p.details.navStyle="segment"
  p.stage=card(p,28,-552,660,192)
  p.stage.box:SetFill(.024,.027,.04,1)
  p.missing=label(p,"Missing",42,-640,T.fonts.Small,100)
  p.missing:SetTextColor(1,.62,.42)
  p.examples={}
  p.sample=self:BuildCheckSample(p)
  for i,s in ipairs(p.sample.defs) do
    local row=CreateFrame("Frame",nil,p,"BackdropTemplate")
    row:SetSize(100,22); row.check=s.check
    T.Surface(row,"card")
    row.icon=row:CreateTexture(nil,"ARTWORK"); row.icon:SetSize(18,18); row.icon:SetPoint("LEFT",3,0); row.icon:SetTexture(s.icon)
    row.name=label(row,s.short,23,-4,T.fonts.Small,50); row.name:SetWordWrap(false)
    row.count=label(row,tostring(#s.who),84,-4,T.fonts.Small)
    row.count:SetTextColor(1,.74,.32)
    p.examples[i]=row
  end
  label(p,"Sample raid",30,-763,T.fonts.Small,340)
  p.groupCheckReset=button(p,"Reset position",492,-755,196,function() B:ResetGroupCheckPosition() end)
  addHelp(p.groupCheckReset,"Reset position","Moves the Group check window and the missing-buffs bar back to their default places. Drag them to move them.")
end

function B:UpdateCheckSettings()
  local p=self.options and self.options.checkPage
  if not p then return end
  local checks=self:GroupCheckChecks()
  for _,k in ipairs(self.GroupCheckChecksOrder) do p[k]:SetChecked(checks[k]) end
  p.stripEnabled:SetChecked(self.db.helperCoverage==true)
  p.groupCheckAuto:SetText(self:ChoiceName(self:GroupCheckAutoChoices(),self:GroupCheckAuto()))
  p.groupCheckAuto:SetEnabled(self.db.helperCoverage==true)
  p.groupCheckReady:SetChecked(self.db.groupCheckReadyCheck==true)
  self.options.groupCheckEverywhere:SetChecked(self.db.groupCheckConsumablesEverywhere==true)
  T.Navigation(p.quick,not p.detail); T.Navigation(p.details,p.detail==true)
  p.missing:SetShown(not p.detail)
  p.groupCheckOpen:SetText(L(self:GroupCheckRosterMode() and "Open Group check" or "Sample raid"))
  fitButtonText(p.groupCheckOpen,204)
  local n=0
  for _,r in ipairs(p.examples) do if not r.check or checks[r.check] then n=n+1 end end
  local i=0
  for _,r in ipairs(p.examples) do
    local show=not p.detail and (not r.check or checks[r.check])
    r:SetShown(show)
    if show then
      r:ClearAllPoints()
      r:SetPoint("TOPLEFT",p,"TOPLEFT",148+(5-n)*52+i*104,-637)
      i=i+1
    end
  end
  if p.detail then
    local key=tostring(checks.food)..tostring(checks.flask)..tostring(checks.elixirs)
    if not p.sample:IsShown() or p.sample.filterKey~=key then
      self:DrawCheckSample(p.sample,checks)
      p.sample.filterKey=key
    end
  else p.sample:Hide() end
  self:UpdateNavStatus()
end

function B:BuildHelperPage(parent)
  local f=panel(parent); parent.pages[TAB.Helpers]=f; self.helperWindow=f
  label(f,L("Everyday conveniences"),18,-16,"GameFontNormalLarge")
  label(f,L("Optional conveniences, separate from your buff choices. PvP protection starts on."),18,-43,"GameFontDisableSmall",680)
  f.checks={}; f.descriptions={}; f.trackers={}
  -- Fixed layout, no scrolling. Row A: Solo thanks (left) and Conveniences (right). Row B: Buff requests.
  -- Row C: Tracking. Class readiness fills the space below for Warlocks, Hunters and Paladins.
  -- Longer explanations live in each control's tooltip so everything fits on one page.
  local function section() local s=CreateFrame("Frame",nil,f); s:SetPoint("TOPLEFT",0,0); s:SetSize(712,1); return s end
  local th,gr,tr,q=section(),section(),section(),section()
  f.helperSections={thanks=th,grid=gr,tracking=tr,requests=q}
  local settings={
    {"helperDismiss",L("Right-click to dismiss a reminder"),L("Right-click a buff or item reminder to skip it for the chosen duration, or until a zone change. Restore reminders brings it back sooner.")},
    {"helperBounce",L("Stop repeated stronger-buff errors"),L("Party and raid buff reminders retry automatically. For other reminders, hide a rejected cast until a zone change or Restore reminders.")},
    {"helperQuick",L("Choose consumables from the icon"),L("Hover the main consumable reminder or a separate Click food, flask or elixir icon to choose another supported item in your bags. Use that reminder to apply your choice.")},
    {"helperDiscovery",L("Find unrecognized consumables"),L("Lists bag consumables missing from BuffTap's supported list for review. It does not add or use them. View the report in Diagnostics.")},
  }
  f.conveniencesCard=card(gr,12,-464,692,132)
  f.convTitle=label(gr,L("Everyday helpers"),28,-478,T.fonts.Section); T.SectionTitle(f.convTitle)
  for i,spec in ipairs(settings) do
    local key=spec[1]
    f.checks[key]=check(gr,spec[2],i<=4 and 28 or 370,-498-((i<=4 and i-1 or 0)*24),function(c)
      if A.Combat() then return end
      B.db[key]=c:GetChecked()==true
      if key=="helperDiscovery" then B.helperDiscoverDirty=true end
      if key=="helperDismiss" or key=="helperBounce" then B:RestoreHelpers() end
      B:RequestRefresh("helper setting",0); B:Options()
    end)
    addHelp(f.checks[key],spec[2],spec[3])
  end
  f.dismissLabel=label(gr,L("Dismiss lasts"),370,-574,"GameFontHighlightSmall",130)
  f.dismissMinutes=selector(gr,"",520,-568,170,function() return B:DismissChoices() end,function(v) B.db.helperDismissMinutes=v; B:Options() end)
  addHelp(f.dismissMinutes,L("Right-click to dismiss a reminder"),L("How long a right-click dismiss lasts. Restore reminders brings everything back sooner."))
  parent.pauseResting=check(gr,"Pause reminders while resting",370,-522,function(c)
    if A.Combat() then return end
    setAndRefresh("pauseResting",c:GetChecked()==true); B:InvalidateSupplies(false); B:Refresh(false); B:Options()
  end)
  addRestingHelp(parent.pauseResting,"Pause reminders while resting","Pauses ordinary buff reminders in cities and inns. Consumables, Weapons, Nearby and thanks have their own resting choices. Shared by characters using this profile.")
  parent.pvpProtection=check(gr,"Prevent accidental PvP flagging",370,-546,function(c)
    if A.Combat() then return end
    setAndRefresh("pvpProtection",c:GetChecked()==true); B:Refresh(false); B:Options()
  end)
  addHelp(parent.pvpProtection,"Prevent accidental PvP flagging","Skip flagged or unreadable recipients outdoors while unflagged or leaving PvP. Includes everyone reached by group spells. Dungeons, raids, battlegrounds and arenas are exempt. This is one setting; the same switch is on the Nearby page.")
  f.thanksCard=card(th,12,-74,692,226)
  f.thanksScene=th:CreateTexture(nil,"ARTWORK"); local okFaction,faction=pcall(UnitFactionGroup,"player")
  f.thanksScene:SetTexture(T.media..((okFaction and faction=="Horde") and "BannerThanksHorde" or "BannerThanks")); f.thanksScene:SetSize(215,224); f.thanksScene:SetPoint("TOPLEFT",13,-75)
  f.thanksScene:SetTexCoord(0,430/512,0,448/512); f.thanksScene.optionsDecoration=true
  f.thanksSceneEdge=th:CreateTexture(nil,"OVERLAY"); f.thanksSceneEdge:SetColorTexture(unpack(T.rule)); f.thanksSceneEdge:SetSize(1,224); f.thanksSceneEdge:SetPoint("TOPLEFT",228,-75); f.thanksSceneEdge.optionsDecoration=true; T.Track(f.thanksSceneEdge,"rule")
  f.thanksTitle=label(th,L("Thank-yous"),248,-88,T.fonts.Section); T.SectionTitle(f.thanksTitle)
  f.thanksSub=label(th,L("Say thanks when another player buffs you while you play solo."),248,-110,"GameFontDisableSmall",440)
  f.checks.helperThanks=check(th,L("Thank players who buff me solo"),248,-138,function(c)
    if A.Combat() then return end
    B.db.helperThanks=c:GetChecked()==true; B.helperThankSeen=nil; B:ObserveSoloThanks(true)
    B:RequestRefresh("solo thanks",0); B:Options()
  end)
  addHelp(f.checks.helperThanks,L("Solo thanks"),L("Thanks identified buff providers while you play solo. Never in instances or combat. Emotes are spaced one second apart, with a one-minute cooldown per player."))
  f.thanksOutsiders=check(th,L("Thank players outside my group"),248,-166,function(c)
    if A.Combat() then return end
    B.db.helperThanksOutsiders=c:GetChecked()==true; B.helperThankSeen=nil; B:ObserveSoloThanks(true)
    B:RequestRefresh("outsider thanks",0); B:Options()
  end)
  addHelp(f.thanksOutsiders,L("Thank players outside my group"),L("In a party or raid outdoors, thank buffs from players who are not in your group. Group members are never thanked. Needs the first switch. Never in instances or combat."))
  f.thanksResting=check(th,L("Keep thanking while resting"),248,-194,function(c)
    if A.Combat() then return end
    B.db.helperThanksResting=c:GetChecked()==true; B.helperThankSeen=nil; B:ObserveSoloThanks(true); B:Options()
  end)
  addHelp(f.thanksResting,L("Keep thanking while resting"),L("Thanks continue in cities and inns even when Pause reminders while resting is on."))
  f.manualThanks=check(th,L("Offer a manual thank-you"),248,-222,function(c)
    if A.Combat() then return end
    B.db.manualThanks=c:GetChecked()==true; B:UpdateManualThanks(); B:Options()
  end)
  addHelp(f.manualThanks,"Offer a manual thank-you","If an incoming buff giver cannot be reached for automatic thanks, offer a thank-you whisper once their full name is known. Appears when no buff action is ready, expires after 15 seconds, and follows Keep thanking while resting. Works while mounted. Use your regular BuffTap binding or click to send; right-click to dismiss this thank-you. Needs Thank players who buff me solo to be on.")
  f.thankMessage=editbox(th,248,-268,358,false); f.thankMessage:SetFontObject(T.fonts.Small); f.thankMessage:SetJustifyH("LEFT"); f.thankMessage:SetMaxLetters(180)
  f.thankMessage:SetScript("OnEnterPressed",function(control)
    local ok,why=B:SetManualThanksMessage(control:GetText())
    if not ok and why then B.Print(why) end
    control:ClearFocus(); B:Options()
  end)
  f.thankMessage:SetScript("OnEscapePressed",function(control) control:ClearFocus(); B:Options() end)
  f.thankMessage:SetScript("OnEnter",function(control)
    T.Tooltip(control,L("Thank-you whisper"),L("Use %s for the buff name. Press Enter to save.","%s"))
  end)
  f.thankMessage:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  f.thankMessageReset=button(th,L("Reset"),614,-266,76,function()
    if A.Combat() then return end
    B:SetManualThanksMessage(""); B:Options()
  end)
  addHelp(f.thankMessageReset,"Reset thank-you message","Restores the default thank-you message.")
  f.thankEmoteLabel=label(th,L("Solo response emote"),500,-134,"GameFontHighlightSmall",192)
  f.thankDelayLabel=label(th,L("Delay"),500,-186,"GameFontHighlightSmall",190)
  f.thankMessageLabel=label(th,L("Thank-you message"),250,-250,"GameFontHighlightSmall",440)
  -- One quiet line says how thanks are sent.
  f.thanksSummary=label(th,"",248,-200,"GameFontDisableSmall",440)
  f.thankDelay=selector(th,"",500,-202,190,function() return B:ThankDelayChoices() end,function(v) B.db.helperThankDelay=v; B:Options() end)
  addHelp(f.thankDelay,L("Delay"),L("Wait a moment before thanking, so it feels less automatic."))
  f.thankEmote=selector(th,"",500,-150,190,function() return B:SoloThankEmotes() end,function(choice)
    B.db.helperThankEmote=choice
    -- Configuration only: never sends an emote or resets cooldowns.
  end,"scroll")
  addHelp(f.thankEmote,L("Solo response emote"),L("Directed reactions only. No sitting, sleeping or looping animations. Changing this never sends an emote."))
  -- Class readiness keeps its authored coordinates; the frame is moved up as one block below Tracking.
  f.readiness=CreateFrame("Frame",nil,f); f.readiness:SetSize(712,1); f.readiness:SetPoint("TOPLEFT",0,-204)
  -- Eight-unit gaps between cards leave clearance above the footer, including class readiness.
  q:ClearAllPoints(); q:SetPoint("TOPLEFT",0,0); tr:ClearAllPoints(); tr:SetPoint("TOPLEFT",0,-32)
  -- Buff requests (Nearby): whisper a nearby player for a class buff you are missing. Off by default.
  f.requests=q
  f.requestCard=card(q,12,-308,692,210)
  T.SectionTitle(label(q,L("Buff requests"),28,-324,T.fonts.Section))
  f.requestEnable=check(q,L("Nearby players"),28,-348,function(c)
    if A.Combat() then return end
    B.db.nearbyRequests=c:GetChecked()==true; B.nearbySnapshot=nil; if B.nearbyFrame then B:UpdateNearbyWindow() end; B:Options()
  end)
  addHelp(f.requestEnable,L("Offer buff requests in Nearby"),L("When a player outside your group can cast a class buff you are missing, Nearby shows a button with that buff's icon. Clicking it whispers your request. Nothing is sent automatically.").."\n"..L("Players who could give you a selected missing buff appear automatically, even when they need nothing from you. Friendly nameplates are required for nearby players outside your group.").."\n"..L("Each request is one whisper you click to send. You can ask the same player again after three minutes."))
  f.groupRequestEnable=check(q,L("Party and raid"),256,-348,function(c)
    if A.Combat() then c:SetChecked(B.db.groupRequests==true); return end
    B.db.groupRequests=c:GetChecked()==true
    B:SyncNearby(); B.nearbySnapshot=nil; B:UpdateNearbyWindow(); B:RequestRefresh("group requests",0); B:Options()
  end)
  addHelp(f.groupRequestEnable,L("Party and raid"),L("Show request icons beside party and raid members in the Nearby list when you are missing their buffs. Click an icon to whisper that player. Uses the same buff choices, message and cooldown as Nearby players. Nothing is sent automatically.").."\n"..L("Group members are listed even without friendly nameplates. The BuffTap button and minimap tooltips also show who may be able to buff you."))
  f.groupRequestPartyChat=check(q,L("Dungeon chat"),484,-348,function(c)
    if A.Combat() then return end
    B.db.groupRequestPartyChat=c:GetChecked()==true; B:Options()
  end)
  addHelp(f.groupRequestPartyChat,L("Ask in group chat in dungeons"),L("In a five-player dungeon, party requests go to group chat with the player's name instead of a whisper. Raids and the open world still whisper. Off by default."))
  label(q,L("Message"),28,-390,"GameFontHighlightSmall",74)
  f.requestMessage=editbox(q,110,-384,580,false); f.requestMessage:SetFontObject(T.fonts.Small); f.requestMessage:SetJustifyH("LEFT"); f.requestMessage:SetMaxLetters(200)
  f.requestMessage:SetScript("OnEnterPressed",function(s)
    if A.Combat() then return end
    local text=(s:GetText() or ""):gsub("[|%c]","")
    local default="Hi! Could I get %s, please? Thank you!"
    B.db.requestMessage=(text==default or text==B:Text(default) or text==B:ChatText(default)) and "" or text; s:ClearFocus(); B:Options()
  end)
  f.requestMessage:SetScript("OnEscapePressed",function(s) s:ClearFocus(); B:Options() end)
  addHelp(f.requestMessage,L("Message"),L("%s is replaced with the buff names. Clear the box and press Enter to restore the default."))
  f.requestBuffsAnchor=CreateFrame("Frame",nil,q); f.requestBuffsAnchor:SetPoint("TOPLEFT",24,-428); f.requestBuffsAnchor:SetSize(664,84); f.requestBuffsAnchor:EnableMouse(false)
  f.requestChecks={}
  -- Nine request buffs fill three rows of three; the provider switch takes the start of a fourth row.
  for i,def in ipairs(B:RequestDefinitions()) do
    local key=def.key
    local c=check(q,def.name,28+((i-1)%3)*228,-434-math.floor((i-1)/3)*28,function(s) if not A.Combat() then B.db.requestBuffs[key]=s:GetChecked()==true; if B.nearbyFrame then B:UpdateNearbyWindow() end end end)
    -- The buff's own icon sits between the switch and its name, like the class icons elsewhere.
    local text=c.Text
    if text and def.icon then
      local toggle=c.visualCheck and c.visualCheck.toggle
      local icon=c:CreateTexture(nil,"ARTWORK"); icon:SetSize(18,18); icon:SetTexCoord(.08,.92,.08,.92); icon:SetTexture(def.icon)
      icon:SetPoint("LEFT",c,"LEFT",toggle and 42 or 26,0); c.buffIcon=icon
      text:ClearAllPoints(); text:SetPoint("LEFT",icon,"RIGHT",7,0)
      local width=toggle and 152 or 168
      text:SetWidth(width); text:SetWordWrap(true); c:SetHitRectInsets(0,-196,0,0)
    end
    f.requestChecks[key]=c
  end
  local r=f.readiness
  f.readinessCard=card(r,12,-374,692,144)
  -- Warlock stones: creating Firestone and Spellstone lives on Weapons; this row points there.
  if self:ModuleOn("weapons") then
    f.stonePointer=label(r,L("Firestone and Spellstone are set on Weapons."),28,-534,"GameFontDisableSmall",420)
    f.stonePointerButton=button(r,L("Open Weapons"),540,-525,148,function() local o=B.options; if o and o.selectTab then B:LinkNavigate(function() o.selectTab(TAB.Weapons) end) end end)
  end
  -- Hunter stock warnings live on Supplies; this row only points there and changes no setting.
  if self:ModuleOn("supplies") then
    f.supplyPointerRule=r:CreateTexture(nil,"ARTWORK"); T.Track(f.supplyPointerRule,"rule"); f.supplyPointerRule:SetColorTexture(unpack(T.rule))
    f.supplyPointerRule:SetPoint("TOPLEFT",28,-515); f.supplyPointerRule:SetSize(660,1)
    f.supplyPointer=label(r,L("Ammo and pet food stock warnings are on Supplies."),28,-534,"GameFontDisableSmall",490)
    f.supplyPointerButton=button(r,L("Open Supplies"),540,-525,148,function() B:LinkNavigate(function() B:ShowSuppliesOptions() end) end)
  end
  f.readinessIcon=r:CreateTexture(nil,"ARTWORK")
  f.readinessIcon:SetSize(18,18); f.readinessIcon:SetPoint("TOPLEFT",28,-383)
  f.readinessIcon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
  T.SectionTitle(label(r,L("Class readiness"),52,-386,T.fonts.Section))
  f.oathCheck=check(r,L("Maintain assigned Oath"),18,-414,function(c)
    if A.Combat() then return end
    B.db.helperOath=c:GetChecked()==true; B:SyncReadiness(); B:RequestRefresh("Oath helper",0); B:Options()
  end)
  f.oathDescription=label(r,L("Oath of Light: one assigned recipient, out of combat. Assign yourself or a party/raid member below."),22,-442,"GameFontDisableSmall",650)
  f.oathAssigned=label(r,"",22,-482,"GameFontHighlightSmall",304)
  f.oathSelf=button(r,L("Assign to myself"),338,-474,120,function()
    if A.Combat() then return end
    local ok=B:SetOathAssigned("player")
    f.oathFeedback:SetText(L(ok and "Assignment saved." or "Could not assign Oath to yourself.")); B:Options()
  end)
  f.oathSelf.searchCoverageExclusion="Action on the Oath assignment, found through Maintain assigned Oath."
  f.oathAssign=button(r,L("Use current target"),466,-474,136,function()
    if A.Combat() then return end
    local ok=B:SetOathAssignedFromTarget()
    f.oathFeedback:SetText(L(ok and "Assignment saved." or "Select a friendly player first.")); B:Options()
  end)
  f.oathClear=button(r,L("Clear"),610,-474,68,function()
    if A.Combat() then return end
    f.oathFeedback:SetText("")
    B.db.oathAssigned={}; B.readinessPending=nil; B:InvalidateAura(); B:RequestRefresh("Oath assignment cleared",0); B:Options()
  end)
  f.oathFeedback=label(r,"",22,-505,"GameFontDisableSmall",650)
  addHelp(f.oathCheck,L("Maintain assigned Oath"),L("Maintains Oath of Light on exactly one saved player. No automatic tank or healer choice. Existing Oaths from other paladins are preserved. Each cast requires your binding or click."))
  f.petCheck=check(r,L("Keep my pet ready"),18,-414,function(c)
    if A.Combat() then return end
    B.db.helperPet=c:GetChecked()==true; B:SyncReadiness(); B:RequestRefresh("pet helper",0); B:Options()
  end)
  f.petDescription=label(r,"",22,-440,"GameFontDisableSmall",326)
  f.petFeedCheck=check(r,L("Remind me to feed my pet"),364,-414,function(c)
    if A.Combat() then return end
    B.db.helperPetFeed=c:GetChecked()==true
    B:SyncReadiness(); B:PetSupplyChanged(); B:RequestRefresh("pet feeding reminder",0); B:Options()
  end)
  T.PlaceCentered(f.petFeedCheck,364,-426,f.petCheck:GetHeight())
  addHelp(f.petFeedCheck,L("Remind me to feed my pet"),L("Reminds you out of combat when your pet is Content or Unhappy."))
  f.petFeedAutoCheck=check(r,L("Auto-select pet food"),364,-447,function(c)
    if A.Combat() then return end
    B.db.petFeedAuto=c:GetChecked()==true
    B:ClearPetFeedClick(); B:SyncReadiness(); B:PetSupplyChanged(); B:RequestRefresh("automatic pet food",0); B:Options()
  end)
  T.PlaceCentered(f.petFeedAutoCheck,364,-459,f.petCheck:GetHeight())
  addHelp(f.petFeedAutoCheck,L("Auto-select pet food"),L("Uses ordinary food when no food is chosen. Buff food is skipped."))
  local function dropPetFood()
    if A.Combat() or B:ReadinessClass()~="HUNTER" or not GetCursorInfo then return end
    local kind,id=GetCursorInfo()
    if not A.Text(kind) or kind~="item" then return end
    if A.Call(UnitExists,"pet")~=true or A.Call(UnitIsDeadOrGhost,"pet")~=false then
      B.Print(L("Summon your pet first so BuffTap can check its diet.")); return
    end
    if not B:PetAcceptsFood(id) then B.Print(L("Choose food your current pet can eat.")); return end
    local _,err=A.Call(ClearCursor)
    if err then return end
    B.db.petFeedFood=id
    B:ClearPetFeedClick(); B:PetSupplyChanged(); B:RequestRefresh("pet food selected",0); B:Options()
  end
  f.petFeedFood=button(r,L("Drag pet food here"),364,-446,324,function(_,mouse)
    if A.Combat() or B:ReadinessClass()~="HUNTER" then return end
    if mouse=="LeftButton" then dropPetFood(); return end
    if mouse~="RightButton" then return end
    B.db.petFeedFood=0
    B.petFeedAutoChoice=nil
    B:ClearPetFeedClick(); B:PetSupplyChanged(); B:RequestRefresh("pet food cleared",0); B:Options()
  end)
  T.PlaceCentered(f.petFeedFood,364,-492)
  f.petFeedFood:RegisterForClicks("LeftButtonUp","RightButtonUp")
  f.petFeedFood:SetScript("OnReceiveDrag",dropPetFood)
  addHelp(f.petFeedFood,L("Drag pet food here"),L("Choose food for one-click feeding. Right-click to clear."))
  f.manaGemCheck=check(r,L("Conjure a mana gem"),18,-414,function(c)
    if A.Combat() then return end
    B.db.helperManaGem=c:GetChecked()==true
    B:SyncReadiness(); B:RequestRefresh("mana gem helper",0); B:Options()
  end)
  f.manaGemDescription=label(r,L("Reminds you to conjure your best learned mana gem when it is missing from your bags."),22,-440,"GameFontDisableSmall",630)
  f.stoneCheck=check(r,L("Prepare a personal Healthstone"),364,-414,function(c)
    if A.Combat() then return end
    B.db.helperHealthstone=c:GetChecked()==true; B:SyncReadiness(); B:RequestRefresh("Healthstone helper",0); B:Options()
  end)
  f.stoneDescription=label(r,L("Creates a missing Healthstone. Requires a Soul Shard and free bag space."),368,-440,"GameFontDisableSmall",326)
  f.soulCheck=check(r,L("Keep a Soulstone up"),364,-480,function(c)
    if A.Combat() then return end
    B.db.helperSoulstone=c:GetChecked()==true; B:SyncReadiness(); B:RequestRefresh("Soulstone helper",0); B:Options()
  end)
  f.soulTarget=flatButton(r,"Target",560,-480,128,function()
    if A.Combat() then return end
    local menu=f.soulMenu
    if f.activeSelector and f.activeSelector~=menu then f.activeSelector:Hide() end
    f.demonMenu:Hide(); f.thankEmote.menu:Hide()
    menu.feedback:SetText(L("Target a friendly player in-game, then click Use current target. This enables Assigned player for your current party or raid."))
    menu.feedback:SetTextColor(.73,.73,.70)
    local show=not menu:IsShown()
    menu:SetShown(show)
    f.activeSelector=show and menu or nil
    if show then menu:Raise() end
  end)
  selectorArrow(f.soulTarget)
  f.soulMenu=CreateFrame("Frame",nil,f,"BackdropTemplate")
  local sm=f.soulMenu; sm:SetSize(400,394); sm:SetPoint("TOPRIGHT",f.soulTarget,"BOTTOMRIGHT",0,-2)
  sm:SetFrameStrata("FULLSCREEN_DIALOG"); sm:SetFrameLevel(f:GetFrameLevel()+20); sm:SetClampedToScreen(true); sm:EnableMouse(true)
  sm:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12})
  sm:SetBackdropColor(unpack(T.menu)); sm:SetBackdropBorderColor(unpack(T.border)); T.Surface(sm,"menu"); sm:Hide()
  sm:EnableKeyboard(true); if not A.Combat() then sm:SetPropagateKeyboardInput(true) end
  sm:SetScript("OnKeyDown",function(control,key)
    if not A.Combat() then control:SetPropagateKeyboardInput(key~="ESCAPE") end
    if key=="ESCAPE" then control:Hide() end
  end)
  sm:HookScript("OnShow",function() if not A.Combat() then sm:SetPropagateKeyboardInput(true) end end)
  sm:HookScript("OnHide",function() if not A.Combat() then sm:SetPropagateKeyboardInput(true) end end)
  sm:RegisterEvent("PLAYER_REGEN_DISABLED"); sm:SetScript("OnEvent",function(control) control:Hide() end)
  local function setSoul(field,value)
    if A.Combat() then return end
    B.db[field]=value; B.readinessPending=nil; B:RequestRefresh("Soulstone target",0); B:Options()
    if value=="assigned" and B.db.soulstoneAssigned=="" then
      sm.feedback:SetText(L("Use current target below to save a friendly player."))
      sm.feedback:SetTextColor(1,.82,.1)
    end
  end
  label(sm,L("Soulstone target"),16,-14,"GameFontNormalLarge")
  label(sm,L("Solo: always yourself"),16,-36,"GameFontDisableSmall",368)
  label(sm,L("In a party"),16,-58,"GameFontNormal")
  sm.party={
    healer=check(sm,L("Healer role"),16,-72,function() setSoul("soulstoneParty","healer") end),
    self=check(sm,L("Me"),16,-100,function() setSoul("soulstoneParty","self") end),
    assigned=check(sm,L("Assigned player"),16,-128,function() setSoul("soulstoneParty","assigned") end),
  }
  line(sm,-162)
  label(sm,L("In a raid"),16,-176,"GameFontNormal")
  sm.raid={
    remind=check(sm,L("Remind only"),16,-200,function() setSoul("soulstoneRaid","remind") end),
    assigned=check(sm,L("Assigned player"),16,-228,function() setSoul("soulstoneRaid","assigned") end),
  }
  line(sm,-262)
  sm.assignedLabel=label(sm,"",16,-276,"GameFontHighlightSmall",368)
  sm.feedback=label(sm,L("Target a friendly player in-game, then click Use current target. This enables Assigned player for your current party or raid."),16,-300,"GameFontDisableSmall",368)
  sm.useTarget=button(sm,"Use current target",16,-356,172,function()
    if A.Combat() then return end
    local raid=A.Call(IsInRaid)
    local saved=(raid==true or raid==false) and B:SetSoulstoneAssignedFromTarget()
    if saved then
      B.db[raid and "soulstoneRaid" or "soulstoneParty"]="assigned"
      B.readinessPending=nil; B:RequestRefresh("Soulstone assignment",0)
      sm.feedback:SetText(L(raid and "Saved for your raid." or "Saved for your party."))
      sm.feedback:SetTextColor(.4,1,.6)
    else
      sm.feedback:SetText(L("Select a friendly player other than yourself, then try again."))
      sm.feedback:SetTextColor(1,.35,.3)
    end
    B:Options()
  end)
  sm.clear=button(sm,"Clear",196,-356,84,function()
    if A.Combat() then return end
    B.db.soulstoneAssigned=""; B.db.soulstoneAssignedGUID=""
    if B.db.soulstoneParty=="assigned" then B.db.soulstoneParty="healer" end
    if B.db.soulstoneRaid=="assigned" then B.db.soulstoneRaid="remind" end
    B.readinessPending=nil; B:RequestRefresh("Soulstone assignment",0); B:Options()
    sm.feedback:SetText(L("Assignment cleared.")); sm.feedback:SetTextColor(.73,.73,.70)
  end)
  sm.done=button(sm,"Done",288,-356,96,function() sm:Hide() end)
  f.demonChoice=flatButton(r,"Choose preferred demon",18,-480,326,function()
    if A.Combat() then return end
    local menu=f.demonMenu
    if f.activeSelector and f.activeSelector~=menu then f.activeSelector:Hide() end
    if f.soulMenu then f.soulMenu:Hide() end
    local show=not menu:IsShown()
    menu:SetShown(show)
    f.activeSelector=show and menu or nil
  end)
  selectorArrow(f.demonChoice)
  f.demonChoice.icon=f.demonChoice:CreateTexture(nil,"ARTWORK")
  f.demonChoice.icon:SetSize(20,20); f.demonChoice.icon:SetPoint("LEFT",3,0)
  f.demonMenu=CreateFrame("Frame",nil,f,"BackdropTemplate")
  local menu=f.demonMenu; menu:SetSize(326,158); menu:SetPoint("TOPLEFT",f.demonChoice,"BOTTOMLEFT",0,-2)
  menu:SetFrameStrata("FULLSCREEN_DIALOG"); menu:SetFrameLevel(f:GetFrameLevel()+20); menu:SetClampedToScreen(true); menu:EnableMouse(true)
  menu:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12})
  menu:SetBackdropColor(.04,.04,.04,1); T.Surface(menu,"menu"); menu.rows={}; menu:Hide()
  f:SetScript("OnHide",function() menu:Hide(); f.soulMenu:Hide() end)
  f.trackerCard=card(tr,12,-516,692,80)
  f.trackerLine=line(tr,-516)
  f.trackerHeading=label(tr,L("Tracking"),18,-529,T.fonts.Section)
  f.checks.helperTracking=check(tr,L("Remind me to enable tracking"),18,-557,function(c)
    if A.Combat() then return end
    B.db.helperTracking=c:GetChecked()==true
    if B.db.helperTracking and B.QueueTrackingReconcile then B:QueueTrackingReconcile(.05) end
    B:RequestRefresh("tracking reminder",0); B:Options()
  end)
  addHelp(f.checks.helperTracking,L("Remind me to enable tracking"),L("Choose any tracking you know below, such as Track Humanoids or Find Herbs. When it is off, for example after you die, BuffTap offers a one-tap reminder to turn it on."))
  f.treasure=check(tr,L("Keep Find Treasure active"),490,-529,function(c)
    if A.Combat() then return end
    B.db.helperTreasure=c:GetChecked()==true; B:RequestRefresh("treasure tracking",0); B:Options()
  end)
  addHelp(f.treasure,L("Keep Find Treasure active"),L("Restore Dwarf treasure tracking through your normal binding. Independent of your gathering tracker."))
  f.emptyTracker=label(tr,L("No tracking is learned on this character yet."),254,-565,"GameFontDisableSmall",440)
  -- One dropdown for every tracking the game offers this character; class tracking first, then gathering.
  f.trackerPick=selector(f.helperSections and f.helperSections.tracking or tr,"",254,-552,230,function()
    local list,gather={},{}
    for _,e in ipairs(B:TrackingChoices()) do
      local entry={key=e.id,icon=e.icon,name=e.learned and e.name or (e.name.." ("..L("not learned")..")")}
      if e.gathering then gather[#gather+1]=entry else list[#list+1]=entry end
    end
    for _,e in ipairs(gather) do list[#list+1]=e end
    return list
  end,function(id) if A.Combat() then return end; B.db.helperTracker=id; B:RequestRefresh("tracking preference",0) end,"scroll")
  f.trackerPick.icon=f.trackerPick:CreateTexture(nil,"ARTWORK"); f.trackerPick.icon:SetSize(18,18); f.trackerPick.icon:SetPoint("LEFT",5,0)
  f.trackerPick:SetScript("OnEnter",function(s)
    if not GameTooltip then return end
    T.Tooltip(s,L("Tracking"),L("Pick the tracking BuffTap keeps up. Ones you have not learned yet can be chosen ahead of time.").."\n\n"..B:TrackingStatusText())
  end)
  f.trackerPick:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  f.trackerFollow=check(f.helperSections and f.helperSections.tracking or tr,L("Follow my minimap choice"),494,-552,function(c)
    if A.Combat() then return end
    B.db.helperTrackingFollow=c:GetChecked()==true
    if B.db.helperTrackingFollow and B.QueueTrackingReconcile then B:QueueTrackingReconcile(.05)
    else B.trackingFollowPending=nil; B:CancelTimer("tracking-follow") end
    B:Options()
  end)
  addHelp(f.trackerFollow,L("Follow my minimap choice"),L("When you switch tracking in the minimap menu, BuffTap keeps up your new choice instead of switching you back. Turn off to always restore the tracking picked here."))
  -- Pet, Healthstone, Soulstone, Oath and tracking are shown on My buffs (Class helpers tab); this card points the way.
  -- 1.32: Buff requests moved to the Nearby page, so the cards below Solo thanks close up by 200 px.
  gr:ClearAllPoints(); gr:SetPoint("TOPLEFT",0,156)
  f.classHelpersCard=card(f,12,-448,692,66)
  f.classHelpersTitle=label(f,"",28,-462,T.fonts.Section); T.SectionTitle(f.classHelpersTitle)
  f.classHelpersNote=label(f,"",28,-488,"GameFontDisableSmall",470)
  f.classHelpersOpen=button(f,L("Open in My buffs"),506,-474,184,function() B:OpenClassHelpers() end)
  -- Keep Restore on the same section frame as the duration selector so the card cannot paint over its surface.
  f.restoreButton=button(gr,L("Restore reminders"),348,-38,178,function() B:RestoreHelpers(); B:Options() end)
  -- 1.32: the class-helper pointer card is retired (search finds those settings). The main switches stay in view;
  -- message, emote, delay, outside-group, while-resting and dismiss length are all on the page.
  for _,old in ipairs({f.classHelpersCard,f.classHelpersTitle,f.classHelpersNote,f.classHelpersOpen}) do if old then if old.Hide then old:Hide() end; old.retired=true end end
  if f.classHelpersCard then T.CardShown(f.classHelpersCard,false) end
  -- 1.32 layout (approved mockup): a slim art band, then grouped cards with one switch per row, hairlines
  -- between rows and a quiet value on the right.
  th:ClearAllPoints(); th:SetPoint("TOPLEFT",0,0); gr:ClearAllPoints(); gr:SetPoint("TOPLEFT",0,0)
  f.thanksSub:Hide(); if f.thanksSceneEdge then f.thanksSceneEdge:Hide() end
  f.artCard=card(f,12,-74,692,120)
  -- The tavern art: a widescreen banner (the scene in the middle, its own blurred edges to either side).
  f.thanksScene:SetTexture(T.media..((okFaction and faction=="Horde") and "BannerThanksHorde" or "BannerThanks"))
  f.thanksScene:ClearAllPoints(); f.thanksScene:SetPoint("TOPLEFT",13,-75); f.thanksScene:SetSize(690,118)
  f.thanksScene:SetTexCoord(0,1,0,175/256)
  local function quiet(parent) local t=label(parent,"",430,0,"GameFontDisableSmall",260); t:SetJustifyH("RIGHT"); t:SetWordWrap(false); return t end
  f.restingValue=quiet(gr); f.dismissValue=quiet(gr)
  f.thanksSummary:SetWidth(300); f.thanksSummary:SetJustifyH("RIGHT"); f.thanksSummary:SetWordWrap(false)
  f.listRules={}
  local function rule(i) local r=f.listRules[i]; if not r then r=T.Rule(f,28,0,660); f.listRules[i]=r end; return r end
  -- Every section frame sits at the page's top-left, so parent-relative points line up across them.
  local function at(o,x,y) if o then o:ClearAllPoints(); o:SetPoint("TOPLEFT",x,y) end end
  local function rightOf(o,y) if o then local w=o.GetWidth and o:GetWidth() or 260; if type(w)~="number" or w<=0 then w=260 end; o:ClearAllPoints(); o:SetPoint("TOPLEFT",690-w,y) end end
  f.layoutConveniences=function(open)
    open=true -- everything shows
    local y=-206; local ruleIndex=0
    local function row(ctrl,value,extra,height)
      ruleIndex=ruleIndex+1; local r=rule(ruleIndex); r:ClearAllPoints(); r:SetPoint("TOPLEFT",28,y); r:Show()
      at(ctrl,28,y-4); if ctrl then ctrl:Show() end
      if value then rightOf(value,y-10); value:Show() end
      if extra then extra(y) end
      y=y-(height or 30)
    end
    local function startCard(c,title)
      c:ClearAllPoints(); c:SetPoint("TOPLEFT",12,y)
      local tx=title.sectionIcon and 50 or 28; at(title,tx,y-16); title:SetWidth(690-tx); local top=y; y=y-34; return top
    end
    local function endCard(c,top) c:SetHeight(top-y+6); T.CardShown(c,true); y=y-6-10 end
    -- Thank-yous
    local top=startCard(f.thanksCard,f.thanksTitle)
    row(f.checks.helperThanks)
    row(f.manualThanks)
    if open then
      row(f.thanksOutsiders); row(f.thanksResting)
      -- 1.32.1: these two rows are taller, so the dropdowns, the message box and Reset have room to breathe.
      row(nil,nil,function(ry)
        at(f.thankEmoteLabel,32,ry-15); at(f.thankEmote,108,ry-8)
        at(f.thankDelayLabel,342,ry-15); at(f.thankDelay,440,ry-8)
      end,40)
      row(nil,nil,function(ry) at(f.thankMessageLabel,32,ry-15); at(f.thankMessage,126,ry-8); f.thankMessage:SetHeight(26); at(f.thankMessageReset,614,ry-8) end,40)
    end
    endCard(f.thanksCard,top)
    -- Everyday helpers
    top=startCard(f.conveniencesCard,f.convTitle)
    row(parent.pauseResting,f.restingValue)
    row(parent.pvpProtection)
    row(f.checks.helperBounce); if B:ModuleOn("consumables") then row(f.checks.helperQuick) end
    if open and B:ModuleOn("consumables") then row(f.checks.helperDiscovery) end
    row(f.checks.helperDismiss,not open and f.dismissValue or nil,open and function(ry)
      T.PlaceCentered(f.checks.helperDismiss,28,ry-16)
      T.PlaceCentered(f.restoreButton,348,ry-16); f.restoreButton:SetWidth(178)
      T.PlaceCentered(f.dismissMinutes,540,ry-16)
      if f.checks.helperDismiss.Text then f.checks.helperDismiss.Text:SetWidth(270) end
    end or nil,32)
    endCard(f.conveniencesCard,top)
    for i=ruleIndex+1,#f.listRules do f.listRules[i]:Hide() end
    for _,control in ipairs({f.thanksOutsiders,f.thanksResting,f.thankEmoteLabel,f.thankEmote,f.thankDelayLabel,f.thankDelay,f.thankMessageLabel,f.thankMessage,f.thankMessageReset,f.dismissMinutes,f.checks.helperDiscovery}) do
      if control then control:SetShown(open) end
    end
    if not B:ModuleOn("consumables") then f.checks.helperQuick:Hide(); f.checks.helperDiscovery:Hide() end
    f.dismissValue:SetShown(not open); f.dismissLabel:Hide()
    f.thanksSummary:Hide()
    f.thankEmoteLabel:SetText(L("Emote")); f.thankMessageLabel:SetText(L("Message"))
    for _,w in ipairs({{f.thankEmoteLabel,72},{f.thankDelayLabel,92},{f.thankMessageLabel,88}}) do w[1]:SetWidth(w[2]) end
    f.thankEmote:SetWidth(214); f.thankDelay:SetWidth(250); f.thankMessage:SetWidth(480); f.dismissMinutes:SetWidth(150)
  end
  f.layoutConveniences(true)
  addHelp(f.restoreButton,"Restore reminders",B:ModuleOn("camping") and "Restores dismissed reminders and stronger-buff suppressions. It does not retry paused consumable effects; use Retry reminders on the Consumables page. Camp snooze: Camping > Resume reminder. Stock snooze: Supplies > Restore alerts. Global pause: minimap menu > Resume reminders." or "Restores dismissed reminders and stronger-buff alerts. Use Consumables to retry items and Supplies to restore stock alerts.")
end

function B:UpdatePetFeedFoodOption()
  local f=self.helperWindow
  if not f or not f.petFeedFood or self:ReadinessClass()~="HUNTER" then return end
  local id=self.db.petFeedFood
  if not A.Number(id) or id<=0 then f.petFeedFood:SetText(L("Drag pet food here")); return end
  local name=self:PetFeedFoodName(id)
  local count=A.Call(C_Item and C_Item.GetItemCount,id,false)
  f.petFeedFood:SetText(name and (A.Number(count) and (name.." ("..count..")") or name) or L("Stock or item data unavailable"))
end

function B:UpdateHelperOptions()
  local f=self.helperWindow; if not f then return end
  local class=self:ReadinessClass(); local warlock=class=="WARLOCK"; local paladin=class=="PALADIN"
  local mage=class=="MAGE"
  f.readiness:SetShown(warlock or class=="HUNTER" or paladin or mage); f.demonMenu:Hide()
  -- Class readiness and tracking are drawn on the My buffs Class helpers tab: readiness on top, tracking beneath it.
  local readyHeight=mage and 100 or ((class=="HUNTER" and f.supplyPointer or warlock and f.stonePointer) and 188 or 144)
  if f.stonePointer then f.stonePointer:SetShown(warlock==true); f.stonePointerButton:SetShown(warlock==true) end
  if f.supplyPointer then f.supplyPointer:SetShown(class=="HUNTER"); f.supplyPointerRule:SetShown(class=="HUNTER"); f.supplyPointerButton:SetShown(class=="HUNTER") end
  f.readinessCard:SetHeight(readyHeight)
  local pane=self.options and self.options.helpersPane
  if pane then
    local top=self.MyBuffsCompact and self:MyBuffsCompact() and -8 or -62 -- no tab strip above the pane when My buffs is compact
    f.readiness:ClearAllPoints(); f.readiness:SetPoint("TOPLEFT",pane,"TOPLEFT",0,top+374)
    local trackTop=(warlock or class=="HUNTER" or paladin or mage) and (top-readyHeight-8) or top
    f.helperSections.tracking:ClearAllPoints(); f.helperSections.tracking:SetPoint("TOPLEFT",pane,"TOPLEFT",0,trackTop+458)
  end
  if f.classHelpersTitle then
    local tabName=self:ClassHelpersLabel()
    f.classHelpersTitle:SetText(self:Text(tabName)); T.SectionTitle(f.classHelpersTitle)
    f.classHelpersNote:SetText(self:Text("These settings moved to My buffs, on the %s tab.",self:Text(tabName)))
  end
  f.requestEnable:SetChecked(self.db.nearbyRequests==true)
  f.groupRequestEnable:SetChecked(self.db.groupRequests==true)
  f.groupRequestPartyChat:SetChecked(self.db.groupRequestPartyChat==true); f.groupRequestPartyChat:SetEnabled(self.db.groupRequests==true)
  if not f.requestMessage:HasFocus() then f.requestMessage:SetText(self.db.requestMessage~="" and self.db.requestMessage or self:ChatText("Hi! Could I get %s, please? Thank you!")) end
  for key,c in pairs(f.requestChecks) do c:SetChecked(self:RequestEnabled(self:FindBuff(key) or {key=key})); c:SetEnabled(self.db.nearbyRequests==true or self.db.groupRequests==true) end
  f.thanksResting:SetChecked(self.db.helperThanksResting==true)
  if f.thanksOutsiders then f.thanksOutsiders:SetChecked(self.db.helperThanksOutsiders==true); f.thanksOutsiders:SetEnabled(self.db.helperThanks==true) end
  if f.manualThanks then
    f.manualThanks:SetChecked(self.db.manualThanks==true); f.manualThanks:SetEnabled(self.db.helperThanks==true)
    if not f.thankMessage:HasFocus() then f.thankMessage:SetText(self:ManualThanksTemplate()) end
    if self.db.manualThanks==true and self.db.helperThanks==true then f.thankMessage:Enable() else f.thankMessage:Disable() end
    f.thankMessageReset:SetEnabled(self.db.manualThanks==true and self.db.helperThanks==true)
  end
  f.thankDelay:SetText(self:ChoiceName(self:ThankDelayChoices(),self.db.helperThankDelay or 0))
  if f.thanksSummary then
    local emoteName=""; for _,entry in ipairs(self:SoloThankEmotes()) do if entry.key==self:SoloThankEmote() then emoteName=entry.name end end
    f.thanksSummary:SetText(self:Text("Emote: %s. Delay: %s.",emoteName,self:ChoiceName(self:ThankDelayChoices(),self.db.helperThankDelay or 0) or ""))
  end
  if f.restingValue then f.restingValue:SetShown(self:ModuleOn("nearby") and self:ModuleOn("consumables") and self:ModuleOn("weapons")); f.restingValue:SetText(self:Text("Also on Consumables, Weapons and Nearby")) end
  if f.dismissValue then f.dismissValue:SetText(self.db.helperDismiss==true and (self:ChoiceName(self:DismissChoices(),self.db.helperDismissMinutes or 0) or "") or "") end
  if f.convenienceMore then f.convenienceMore.Refresh() end
  f.dismissMinutes:SetText(self:ChoiceName(self:DismissChoices(),self.db.helperDismissMinutes or 0)); f.dismissMinutes:SetEnabled(self.db.helperDismiss==true)
  local classCoords=CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
    or (warlock and {.75,1,.25,.5} or paladin and {0,.25,.5,.75} or class=="HUNTER" and {0,.25,.25,.5})
  if classCoords then f.readinessIcon:SetTexCoord(unpack(classCoords)) end
  f.petCheck:SetShown(not paladin and not mage); f.petDescription:SetShown(not paladin and not mage)
  f.petFeedCheck:SetShown(class=="HUNTER"); f.petFeedCheck:SetChecked(self.db.helperPetFeed==true)
  f.petFeedAutoCheck:SetShown(class=="HUNTER"); f.petFeedAutoCheck:SetChecked(self.db.petFeedAuto==true)
  f.petFeedFood:SetShown(class=="HUNTER")
  self:UpdatePetFeedFoodOption()
  f.manaGemCheck:SetShown(mage); f.manaGemDescription:SetShown(mage); f.manaGemCheck:SetChecked(self.db.helperManaGem==true)
  for _,control in ipairs({f.oathCheck,f.oathDescription,f.oathAssigned,f.oathSelf,f.oathAssign,f.oathClear,f.oathFeedback}) do control:SetShown(paladin) end
  f.oathCheck:SetChecked(self.db.helperOath==true)
  local oath=self.db.oathAssigned
  f.oathAssigned:SetText(L("Assigned player: ")..(type(oath)=="table" and oath.name or L("none")))
  f.petCheck:SetChecked(self.db.helperPet==true); f.stoneCheck:SetChecked(self.db.helperHealthstone==true)
  f.soulCheck:SetChecked(self.db.helperSoulstone==true)
  f.soulTarget:SetShown(warlock)
  if not warlock then f.soulMenu:Hide() end
  local sm=f.soulMenu
  for key,c in pairs(sm.party) do c:SetChecked(self.db.soulstoneParty==key) end
  for key,c in pairs(sm.raid) do c:SetChecked(self.db.soulstoneRaid==key) end
  sm.assignedLabel:SetText(L("Assigned player: ")..(self.db.soulstoneAssigned~="" and self.db.soulstoneAssigned or L("none")))
  sm.assignedLabel:SetTextColor(self.db.soulstoneAssigned~="" and .4 or 1,self.db.soulstoneAssigned~="" and 1 or .65,self.db.soulstoneAssigned~="" and .6 or .35)
  addHelp(f.soulTarget,L("Soulstone target"),L("Party: the member with the Healer group role (or you if there is none), yourself, or an assigned player, who is never replaced if unavailable. Raid: remind only, or place it on your assigned player. Target a friendly player and press Use current target to assign them."))
  f.stoneCheck:SetShown(warlock); f.stoneDescription:SetShown(warlock); f.soulCheck:SetShown(warlock); f.demonChoice:SetShown(warlock)
  f.petDescription:SetText(warlock and L("Summons your chosen demon when no pet is alive. Respects Demonic Sacrifice.")
    or L("Revives a dead pet, or reminds you to call an absent pet manually."))
  addHelp(f.petCheck,L("Pet readiness"),L("Offers recovery only out of combat, while stationary and unmounted. Any living pet satisfies this reminder.")
    ..(class=="HUNTER" and "\n"..L("With the Lone Wolf talent, BuffTap won't ask you to call a pet.") or ""))
  addHelp(f.soulCheck,L("Keep a Soulstone up"),L("When nobody in your party has Soulstone Resurrection (in a raid: none of yours), places a carried Soulstone on the target chosen under Target. With no stone in your bags it offers Create Soulstone first (Soul Shard and free space)."))
  addHelp(f.stoneCheck,"Personal Healthstone","Creates one personal stone with a click. Any supported carried Healthstone satisfies the reminder, regardless of cooldown. Bank stock does not count.")
  local demons=self:ReadinessDemons(); local chosen
  for _,row in ipairs(f.demonMenu.rows) do row:Hide() end
  for i,entry in ipairs(demons) do
    local row=f.demonMenu.rows[i]
    if not row then
      row=flatButton(f.demonMenu,"",6,-7-(i-1)*29,314,function(control)
        if A.Combat() then return end
        B.db.helperDemon=control.spellID; B.readinessPending=nil; B:ExpireReadiness()
        B:RequestRefresh("preferred demon",0); B:Options()
      end)
      row.icon=row:CreateTexture(nil,"ARTWORK"); row.icon:SetSize(18,18); row.icon:SetPoint("LEFT",6,0); row.icon:SetTexCoord(.08,.92,.08,.92)
      f.demonMenu.rows[i]=row
    end
    row.spellID=entry.id; row:SetText("    "..entry.name..(not entry.known and (" ("..unlearnedText()..")") or "")); row.icon:SetTexture(entry.icon); row:Show()
    if entry.id==self.db.helperDemon then chosen=entry end
  end
  f.demonMenu:SetHeight(math.max(1,#demons)*29+13)
  f.demonChoice:SetText(chosen and ("    "..chosen.name) or L(#demons>0 and "Choose preferred demon" or "No learned summon available"))
  f.demonChoice.icon:SetTexture(chosen and chosen.icon or nil)
  if #demons>0 then f.demonChoice:Enable() else f.demonChoice:Disable() end
  local emote=self:SoloThankEmote()
  for _,entry in ipairs(self:SoloThankEmotes()) do if entry.key==emote then f.thankEmote:SetText(entry.name); break end end
  -- Players may configure a response before enabling automatic solo thanks.
  f.thankEmote:Enable()
  for key,c in pairs(f.checks) do c:SetChecked(self:HelperEnabled(key)) end
  for _,t in ipairs(f.trackers) do t:Hide() end
  local trackers=self:TrackingChoices(); f.emptyTracker:SetShown(#trackers==0)
  local selected=false
  for _,entry in ipairs(trackers) do if entry.id==self.db.helperTracker then selected=true end end
  f.trackerHeading:SetText(L("Tracking")); T.SectionTitle(f.trackerHeading)
  f.treasure:SetShown(A.Known(2481)); f.treasure:SetChecked(self:HelperEnabled("helperTreasure"))
  local trackerY=-468
  f.trackerCard:ClearAllPoints(); f.trackerCard:SetPoint("TOPLEFT",12,trackerY+10)
  f.trackerLine:Hide()
  f.treasure:ClearAllPoints(); f.treasure:SetPoint("TOPLEFT",490,trackerY+2)
  f.trackerLine:ClearAllPoints(); f.trackerLine:SetPoint("TOPLEFT",18,trackerY+13); f.trackerLine:SetPoint("TOPRIGHT",-18,trackerY+13)
  f.trackerHeading:ClearAllPoints(); f.trackerHeading:SetPoint("TOPLEFT",50,trackerY-4)
  f.checks.helperTracking:ClearAllPoints(); f.checks.helperTracking:SetPoint("TOPLEFT",28,trackerY-28)
  f.emptyTracker:ClearAllPoints(); f.emptyTracker:SetPoint("TOPLEFT",254,trackerY-36)
  local current
  for _,entry in ipairs(trackers) do if entry.id==self.db.helperTracker then current=entry end end
  f.trackerPick:ClearAllPoints(); f.trackerPick:SetPoint("TOPLEFT",254,trackerY-26); f.trackerPick:SetShown(#trackers>0)
  f.trackerPick:SetText(current and ("    "..current.name..(current.learned and "" or " ("..L("not learned")..")")) or L("Choose tracking"))
  f.trackerPick.icon:SetTexture(current and current.icon or nil); f.trackerPick.icon:SetShown(current~=nil)
  f.trackerFollow:ClearAllPoints(); f.trackerFollow:SetPoint("TOPLEFT",494,trackerY-27); f.trackerFollow:SetShown(#trackers>0)
  f.trackerFollow:SetChecked(self.db.helperTrackingFollow~=false)
  if self:HelperEnabled("helperTracking") then f.trackerPick:Enable(); f.trackerPick:SetAlpha(1) else f.trackerPick:Disable(); f.trackerPick:SetAlpha(.45) end
end

function B:HelperOptions()
  if A.Combat() then return end
  self:Options(); self.options.selectTab(TAB.Helpers)
end

-- Opens My buffs on the Class helpers tab (pet, Healthstone, Soulstone, Oath and tracking).
function B:OpenClassHelpers()
  if A.Combat() then return end
  self.buffsHelpersView=true
  self:Options(); self.options.selectTab(TAB.Buffs)
end

function B:ShowDiscoveryReport()
  if A.Combat() then return end
  self:Options()
  local f=self.options; f.selectTab(TAB.Diagnostics)
  if self:HelperEnabled("helperDiscovery") and self.helperDiscoverDirty then self:DiscoverConsumables() end
  local report={"Unknown consumables - review only", "These items are not automatically added or used.", ""}
  if self:HelperEnabled("helperDiscovery") then
    report[#report+1]=self.helperDiscoveryStatus or "No scan yet. Choose Rescan bags below."
    for _,item in ipairs(self.helperDiscoveries or {}) do
      local info=self:ConsumableItemInfo(item.id)
      report[#report+1]=item.name.." | item "..item.id.." | use spell "..tostring(info.spellID or "unavailable")
    end
  else report[#report+1]="Enable Find unrecognized consumables on the Conveniences page to scan your bags." end
  self:ShowCapturedText(table.concat(report,"\n"))
end

local VALID_PICKER_SITUATIONS={solo="Solo",party="Party",raid="Raid"}
local function safePickerSituation(s)
  return VALID_PICKER_SITUATIONS[s] and s or nil
end

function B:ShowQuickChoices(action,page,anchor)
  if A.Combat() or not self:HelperEnabled("helperQuick") or not action or action.source~="consumable" then return end
  local family=self:ConsumableFamily(action.familyKey)
  if not family then return end
  local targetFamily=family.parent or family
  local f=self.quickChoices
  if not f then
    f=CreateFrame("Frame",nil,UIParent,"BackdropTemplate"); self.quickChoices=f
    f:SetSize(300,244); f:SetFrameStrata("FULLSCREEN_DIALOG"); f:SetClampedToScreen(true); f:EnableMouse(true)
    f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12}); f:SetBackdropColor(unpack(T.menu))
    label(f,"Choose, then use the reminder",12,-12,"GameFontNormalSmall")
    f.rows={}
    for i=1,6 do
      local row=flatButton(f,"",12,-34-(i-1)*28,274,function(s)
        if A.Combat() or not s.itemID then return end
        B:SetActiveConsumableChoice(f.family,s.itemID)
        f:Hide(); B:RequestRefresh("quick item choice",0)
      end)
      row.icon=row:CreateTexture(nil,"ARTWORK"); row.icon:SetSize(18,18); row.icon:SetPoint("LEFT",6,0); row.icon:SetTexCoord(.08,.92,.08,.92)
      row.itemName=label(row,"",30,-5,"GameFontHighlightSmall",202); row.itemName:SetWordWrap(false)
      row.stock=label(row,"",236,-5,"GameFontHighlightSmall",34)
      f.rows[i]=row
    end
    button(f,"<",12,-210,34,function() B:ShowQuickChoices(f.quickAction,(f.page or 1)-1,f.anchor) end)
    button(f,">",52,-210,34,function() B:ShowQuickChoices(f.quickAction,(f.page or 1)+1,f.anchor) end)
    button(f,"All items",92,-210,92,function()
      f:Hide()
      if A.Combat() then return end
      local sit=f.situation
      B.editSpec=nil
      B.itemEditScopes=B.itemEditScopes or {}
      B.itemEditScopes.consumables=B:ActiveItemScope("consumables")
      sit=sit or safePickerSituation(B.situationCurrent) or "solo"
      B:Options(); B.options.selectTab(TAB.Consumables)
      B:ChooseConsumable(f.family,nil,sit)
    end)
    button(f,L("Close"),192,-210,94,function() f:Hide() end)
  end
  local choices={}
  for _,item in ipairs(targetFamily.items or {}) do if self:ConsumableCount(item.id)>0 then choices[#choices+1]=item end end
  if #choices==0 then f:Hide(); return end
  local activeSit=safePickerSituation(self.situationCurrent)
  f.family=targetFamily; f.situation=(activeSit and self:SituationValues(activeSit,"consumables")) and activeSit or nil
  f.page=math.max(1,math.min(page or 1,math.ceil(#choices/6)))
  f.anchor=anchor or self.button; f.quickAction=action
  f:ClearAllPoints(); f:SetPoint("TOPLEFT",f.anchor,"TOPRIGHT",8,0)
  for i,row in ipairs(f.rows) do
    local item=choices[(f.page-1)*6+i]
    if item then
      local info=self:ConsumableItemInfo(item.id,item)
      row.itemID=item.id; row:SetText(""); row.itemName:SetText(info.name); row.stock:SetText(tostring(self:ConsumableCount(item.id)))
      row.icon:SetTexture(info.texture); row.searchCoverageExclusion="Quick-choice item rows are data, reached through hover choices."; addHelp(row,info.name,"Select preference only. Use the main icon to apply; all normal validation still applies."); row:Show()
    else row.itemID=nil; row:Hide() end
  end
  f:Show()
end

-- Fixed visible row pool: catalog scrolling never creates hundreds of widgets.
function B:ChooseConsumable(family,anchor,situation)
  if A.Combat() then return end
  situation=safePickerSituation(situation)
  local f=self.itemPicker
  if not f then
    f=CreateFrame("Frame","BuffTapItemPicker",self.options or UIParent,"BackdropTemplate"); self.itemPicker=f
    f:SetSize(650,586); f:SetFrameStrata("FULLSCREEN_DIALOG"); f:SetClampedToScreen(true); f:EnableMouse(true)
    f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    f:SetBackdropColor(unpack(T.window)); f:SetBackdropBorderColor(unpack(T.border)); T.Popup(f,self.options or UIParent)
    f.title=label(f,"Choose item",20,-18,"GameFontNormalLarge")
    button(f,L("Close"),550,-14,78,function() f:Hide() end)
    label(f,L("Search"),20,-59,"GameFontHighlightSmall")
    f.search=editbox(f,76,-54,300,false)
    f.bags=check(f,L("In bags only"),410,-54,function(c) B.pickerBagsOnly=c:GetChecked()==true; B.db.pickerBagsOnly=B.pickerBagsOnly; f.offset=0; B:UpdateConsumablePicker() end)
    f.category=selector(f,L("Category: All"),20,-88,606,
      function() return f.categoryChoices or {{key="all",name="All"}} end,
      function(key)
        if B:ConsumableAutoTypeApplies(f.family) then
          if B:ConsumableChoiceID(f.family,B:EditorSettings("consumables")) then return end
          B:SetConsumableAutoType(f.family,key); B:Options()
        else f.categoryKey=key end
        f.offset=0; B:UpdateConsumablePicker()
      end,"scroll")
    f.category.getSelection=function()
      return B:ConsumableAutoTypeApplies(f.family) and B:ConsumableAutoType(f.family,B:EditorSettings("consumables")) or f.categoryKey or "all"
    end
    f.auto=flatButton(f,"",20,-120,330,function()
      if A.Combat() then return end
      if f.situation then B:SetSituationValue(f.situation,"consumables","consumableChoices",nil,f.family.key) else B:SetConsumableChoice(f.family,nil); B:InvalidateConsumables(); B:RequestRefresh("auto selected",0) end; B:Options(); B:UpdateConsumablePicker()
    end)
    addHelp(f.auto,"Auto - first usable supported item","Auto is the default selection mode. Choose a specific item to replace it. To stop reminders, turn off this item family on the Consumables page.")
    -- Auto order: which carried item Auto reaches for first. Saved per character, for all setups.
    f.autoOrder=selector(f,L("Auto order: %s",L("List order")),360,-120,266,
      function() return {{key="list",name="List order"},{key="smallest",name="Lowest stock first"},{key="lowest",name="Lowest level first"}} end,
      function(key) if A.Combat() or not f.family then return end
        B:SetConsumableAutoOrder(f.family,key); B:InvalidateConsumables(); B:RequestRefresh("auto order",0); B:UpdateConsumablePicker()
      end)
    f.autoOrder.getSelection=function() return f.family and B:ConsumableAutoOrder(f.family,B:EditorSettings("consumables")) or "list" end
    f.autoOrder.searchCoverageExclusion="Auto order lives in the Food and Flask item chooser; search finds those rows."
    addHelp(f.autoOrder,"Auto order","Changes only which carried item Auto uses first. A chosen item always wins.\n\nList order: the catalog order (default).\nLowest stock first: compares total carried stock per item, not individual bag stacks; ties go to the lower level.\nLowest level first: uses lower level items first; equal levels go to the lower stock.\n\nWarning: both options can use a weaker item before a better one. Items above your level are always skipped. Applies to the selected setup.")
    label(f,L("Item and benefit"),66,-157,"GameFontNormalSmall"); label(f,L("In bags"),518,-157,"GameFontNormalSmall")
    f.rows={}
    for i=1,8 do
      local row=flatButton(f,"",20,-175-(i-1)*34,580,function(btn)
        if A.Combat() then return end
        if f.family.multi then B:ToggleElixir(btn.itemID); B:Options(); B:UpdateConsumablePicker(); return end
        -- Clicking the chosen item again unticks it (back to Auto).
        local current=B:ConsumableChoiceID(f.family,B:EditorSettings("consumables"))
        local value=btn.itemID
        if current==btn.itemID and not f.family.explicitChoice then value=nil end
        if f.situation then B:SetSituationValue(f.situation,"consumables","consumableChoices",value,f.family.key) else B:SetConsumableChoice(f.family,value); B:InvalidateConsumables(); B:RequestRefresh("item selected",0) end
        B:Options(); B:UpdateConsumablePicker()
      end)
      row:SetHeight(32)
      row.mark=label(row,"",6,-9,"GameFontNormalSmall",20); row.mark:Hide()
      -- The theme's orange check box, for checklists and single choices alike.
      row.tick=check(row,"",2,-4,function(c) local click=row:GetScript("OnClick"); c:SetChecked(not c:GetChecked()); if click then click(row) end end)
      row.icon=row:CreateTexture(nil,"ARTWORK"); row.icon:SetSize(24,24); row.icon:SetPoint("TOPLEFT",32,-4)
      row.name=label(row,"",62,-3,"GameFontHighlightSmall",380)
      row.benefit=label(row,"",62,-18,"GameFontDisableSmall",380)
      row.benefit:SetWordWrap(false)
      row.stock=label(row,"",448,-9,"GameFontHighlightSmall",124)
      row.categoryHeader=flatButton(f,"",20,-175-(i-1)*34,580,function(btn)
        if A.Combat() or not btn.categoryKey then return end
        local collapsed=f.collapsedTypes[f.family.key]
        collapsed[btn.categoryKey]=not collapsed[btn.categoryKey]
        B:UpdateConsumablePicker()
      end)
      row.categoryHeader:SetHeight(32)
      row.categoryHeader.searchCoverageExclusion="Item chooser category heading."
      row.categoryHeader:Hide()
      f.rows[i]=row
    end
    f.scroll=CreateFrame("Slider",nil,f); f.scroll:SetOrientation("VERTICAL")
    f.scroll:SetSize(16,268); f.scroll:SetPoint("TOPLEFT",610,-175); f.scroll:SetMinMaxValues(0,1); f.scroll:SetValueStep(1)
    if f.scroll.SetObeyStepOnDrag then f.scroll:SetObeyStepOnDrag(true) end
    T.ThinVertical(f.scroll)
    f.scroll:SetScript("OnValueChanged",function(self,value)
      if self.silent then return end
      f.offset=math.floor(value+0.5); B:UpdateConsumablePicker()
    end)
    f:EnableMouseWheel(true); f:SetScript("OnMouseWheel",function(_,delta)
      f.offset=math.max(0,math.min(f.maxOffset or 0,(f.offset or 0)-delta)); B:UpdateConsumablePicker()
    end)
    f.empty=label(f,L("No matching items. Clear search or turn off In bags only."),40,-245,"GameFontHighlight",520)
    f.summary=label(f,"",20,-453,"GameFontNormal",590)
    f.hint=label(f,"",20,-474,"GameFontHighlightSmall",600)
    f.count=label(f,"",20,-551,"GameFontHighlightSmall",400)
    f.clear=button(f,L("Clear all"),430,-544,100,function()
      if A.Combat() or not f.family or not f.family.multi then return end
      local values=B:EditorSettings("consumables").consumableFamilies
      for _,child in ipairs(f.family.children or {}) do values[child.key]=false end
      B:InvalidateConsumables(); if B.InvalidateSupplies then B:InvalidateSupplies(false) end
      B:RequestRefresh("elixirs cleared",0); B:Options(); B:UpdateConsumablePicker()
    end)
    button(f,L("Done"),540,-544,86,function() f:Hide() end)
    f.search:SetScript("OnTextChanged",function() if not f.resettingSearch then f.offset=0; B:UpdateConsumablePicker() end end)
    f.search:SetScript("OnEscapePressed",function(box) box:ClearFocus(); f:Hide() end)
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:SetScript("OnEvent",function(_,event)
      if event=="PLAYER_REGEN_DISABLED" then f:Hide()
      end
    end)
    if UISpecialFrames then table.insert(UISpecialFrames,"BuffTapItemPicker") end
  end
  if self.options and f.SetParent and f:GetParent()~=self.options then f:SetParent(self.options); T.Popup(f,self.options) end
  f:ClearAllPoints(); f:SetPoint("CENTER",self.options or UIParent,"CENTER")
  f.family=family; f.situation=situation; f.offset=0; f.categoryKey="all"; local bagsOnly=self.pickerBagsOnly; if bagsOnly==nil then bagsOnly=self.db.pickerBagsOnly~=false end; f.bags:SetChecked(bagsOnly); f.resettingSearch=true; f.search:SetText(""); f.resettingSearch=nil
  if family.multi then
    -- Ticked set is stored per elixir; seed it from the old single choice the first time.
    local values=self:EditorSettings("consumables").consumableFamilies
    local any=false
    for _,child in ipairs(family.children or {}) do if values[child.key]~=nil then any=true; break end end
    if not any then for _,child in ipairs(family.children or {}) do if self:ElixirTicked(child,self:EditorSettings("consumables")) then values[child.key]=true end end end
  end
  self:UpdateConsumablePicker(); f:Show()
end

-- Display ranks come from the curated English catalog notes. They never feed
-- Auto selection, and a number is only compared within the same kind of effect.
local pickerStats={
  stamina="stamina",strength="strength",agility="agility",intellect="intellect",spirit="spirit",
  ["attack-power"]="attack power",["spell-power"]="spell damage",healing="healing power",
  critical="critical strike",fishing="fishing skill",herbalism="herbalism skill",
}
local function pickerMagnitude(note,stat)
  note=note:gsub(" for %d+%.?%d* %a+","")
  return tonumber(note:match("(%d+%.?%d*)%%? "..stat)
    or note:match("(%d+%.?%d*)%%? [%a ]- and "..stat)
    or note:match(stat.."[^%d%.;]* (%d+%.?%d*)"))
end
local function pickerEffect(item,category)
  local note=(item.note or ""):lower()
  if category=="spell-power" then
    for _,school in ipairs({"fire","frost","holy","nature","shadow"}) do
      if note:find("spell "..school,1,true) or note:find(school.." spell",1,true) then
        return school,pickerMagnitude(note,"damage")
      end
    end
    return "",pickerMagnitude(note,"spell damage")
  elseif category=="regeneration" then
    local health=note:match("(%d+) health")
    local mana=note:match("(%d+) mana")
    if health and mana then return "mixed" end
    local period=tonumber(note:match("every (%d+) sec") or note:match("per (%d+) sec"))
    local amount=tonumber(health or mana)
    return health and "health" or mana and "mana" or "mixed",period and amount and amount/period
  elseif category=="armor" then
    if note:find("dodge",1,true) then return "dodge",pickerMagnitude(note,"dodge") end
    return "armor",pickerMagnitude(note,"armor")
  elseif category=="health" then
    local health=pickerMagnitude(note,"maximum health")
    if health then return "",health end
    return "stamina",pickerMagnitude(note,"stamina")
  elseif category=="mana" then
    return "",pickerMagnitude(note,"maximum mana")
  elseif category=="resistance" then
    return "",pickerMagnitude(note,"resistance")
  elseif category=="healing" then
    return "",pickerMagnitude(note,"healing power") or pickerMagnitude(note,"healing done")
  elseif category=="attack-power" then
    if note:find("physical damage",1,true) then return "physical",pickerMagnitude(note,"physical damage") end
    return "",pickerMagnitude(note,"attack power")
  end
  local stat=pickerStats[category]
  return "",stat and pickerMagnitude(note,stat)
end

local function sortPickerEffects(items,category)
  local ranks={}
  for _,item in ipairs(items) do
    local effect,power=pickerEffect(item,category)
    ranks[item]={effect=effect,power=power or math.huge,name=item.name:lower()}
  end
  table.sort(items,function(a,b)
    local x,y=ranks[a],ranks[b]
    if x.effect~=y.effect then return x.effect<y.effect end
    if x.power~=y.power then return x.power<y.power end
    if x.name~=y.name then return x.name<y.name end
    return a.id<b.id
  end)
end

function B:UpdateConsumablePicker()
  local f=self.itemPicker
  if not f or not f.family or A.Combat() then return end
  local fold=self.SearchFold and function(s) return self:SearchFold(s) end or function(s) return string.lower(s or "") end
  local family=f.family; local list={}; local query=fold(f.search:GetText() or "")
  local settings=self:EditorSettings("consumables")
  local selected=self:ConsumableChoiceID(family,settings)
  local typed=self:ConsumableAutoTypeApplies(family)
  local elixirs=family.children==B.ElixirFamilies
  local utilityGroups=family.pickerGroups
  local matchingGroups={}
  if query~="" then
    for _,group in ipairs(utilityGroups or {}) do
      if query==fold(group[2]) or query==fold(L(group[2])) then matchingGroups[group[1]]=true end
    end
  end
  if typed then
    f.categoryChoices=self:ConsumableAutoTypeChoices(family)
    f.category:SetText(L("Auto type: %s",self:ConsumableAutoTypeName(self:ConsumableAutoType(family,settings))))
    f.category:SetEnabled(not selected)
    addHelp(f.category,"Auto type","Auto considers only items of this type, then applies your Auto order within that type. A specific chosen item always wins. Select Auto to change the type. Saved for the setup and spec you are editing.")
    f.category.searchCoverageExclusion="Food and Flask Auto types are reached through their item chooser."
  else
    f.category:SetScript("OnEnter",nil); f.category:SetScript("OnLeave",nil)
    local categoryNames={all="All",stamina="Stamina",strength="Strength",agility="Agility",intellect="Intellect",spirit="Spirit",["attack-power"]="Attack Power",["spell-power"]="Spell Power",healing="Healing",armor="Armor / Defense",health="Health / Fortitude",regeneration="Regeneration",resistance="Resistance",hybrid="Hybrid",other="Other"}
    local populated={}; for _,item in ipairs(family.items or {}) do for _,key in ipairs(item.displayCategories or {}) do populated[key]=true end end
    f.categoryChoices={{key="all",name="All"}}
    for _,key in ipairs({"stamina","strength","agility","intellect","spirit","attack-power","spell-power","healing","armor","health","regeneration","resistance","hybrid","other"}) do if populated[key] then f.categoryChoices[#f.categoryChoices+1]={key=key,name=categoryNames[key]} end end
    if not f.categoryKey or (f.categoryKey~="all" and not populated[f.categoryKey]) then f.categoryKey="all"; f.offset=0 end
    f.category:SetText(L("Category: %s",L(categoryNames[f.categoryKey] or "All")))
    f.category:SetEnabled(true)
  end
  f.category:SetShown(typed or family.children==B.ElixirFamilies)
  for _,item in ipairs(family.items or {}) do
    local count=self:ConsumableCount(item.id)
    if self:ConsumableItemClassEligible(item) and (not f.bags:GetChecked() or count>0) then
      local info=self.ConsumableItemInfo and self:ConsumableItemInfo(item.id,item)
      local name=(info and info.name) or item.name
      local categoryMatch
      if typed then categoryMatch=selected~=nil or self:ConsumableAutoTypeMatches(family,item,settings)
      else
        categoryMatch=f.categoryKey=="all"
        for _,key in ipairs(item.displayCategories or {}) do if key==f.categoryKey then categoryMatch=true end end
      end
      local pickerGroup=item.pickerGroup or "other"
      if categoryMatch and (query=="" or matchingGroups[pickerGroup] or fold(name):find(query,1,true)
        or fold(item.name):find(query,1,true) or tostring(item.id):find(query,1,true)) then
        list[#list+1]={id=item.id,name=name,count=count,note=item.note,benefitShort=item.benefitShort,icon=item.icon,
          equippedSlot=item.equippedSlot,categories=item.displayCategories,scrollGroup=item.scrollGroup,scrollRank=item.scrollRank,
          pickerGroup=pickerGroup}
      end
    end
  end
  table.sort(list,function(a,b)
    if a.scrollGroup~=b.scrollGroup then return (a.scrollGroup or math.huge)<(b.scrollGroup or math.huge) end
    if a.scrollGroup then return a.scrollRank<b.scrollRank end
    if not typed and not elixirs and (a.count>0)~=(b.count>0) then return a.count>0 end
    if a.name==b.name then return a.id<b.id end
    return a.name:lower()<b.name:lower()
  end)
  local matchingCount=#list
  if (typed or elixirs or utilityGroups) and query=="" then
    f.collapsedTypes=f.collapsedTypes or {}
    local collapsed=f.collapsedTypes[family.key] or {}
    f.collapsedTypes[family.key]=collapsed
  end
  if utilityGroups and query=="" then
    local members={}
    for _,item in ipairs(list) do
      local group=item.pickerGroup
      members[group]=members[group] or {}
      members[group][#members[group]+1]=item
    end
    local collapsed,grouped=f.collapsedTypes[family.key],{}
    for _,group in ipairs(utilityGroups) do
      local key,name=unpack(group)
      local items=members[key]
      if items then
        if collapsed[key]==nil then collapsed[key]=true end
        local closed=collapsed[key]
        grouped[#grouped+1]={key=key,caption=(closed and "+  " or "-  ")..L(name).." ("..#items..")"}
        if not closed then for _,item in ipairs(items) do grouped[#grouped+1]=item end end
      end
    end
    list=grouped
  elseif (typed or elixirs) and query=="" then
    local collapsed=f.collapsedTypes[family.key]
    local activeType=typed and (not selected and self:ConsumableAutoType(family,settings) or "all") or f.categoryKey
    local categories={}
    for _,choice in ipairs(f.categoryChoices) do
      if choice.key~="all" and (activeType=="all" or activeType==choice.key) then
        categories[#categories+1]={key=choice.key,name=typed and self:ConsumableAutoTypeName(choice.key) or L(choice.name)}
      end
    end
    table.sort(categories,function(a,b) return a.name:lower()<b.name:lower() end)
    local grouped={}
    for _,category in ipairs(categories) do
      local members={}
      for _,item in ipairs(list) do
        if typed then
          if (self.ConsumableTypesByItem[item.id] or {})[category.key] then members[#members+1]=item end
        else
          for _,key in ipairs(item.categories or {}) do
            if key==category.key then members[#members+1]=item; break end
          end
        end
      end
      if #members>0 then
        local closed=collapsed[category.key]
        category.caption=(closed and "+  " or "-  ")..category.name.." ("..#members..")"
        grouped[#grouped+1]=category
        if not closed then
          sortPickerEffects(members,category.key)
          for _,item in ipairs(members) do grouped[#grouped+1]=item end
        end
      end
    end
    -- Search shows each matching item once and ignores collapsed headings.
    list=grouped
  end
  local flask=family.key=="flask"
  local visibleRows=flask and 6 or 8
  local rowStep=flask and 44 or 34
  f.maxOffset=math.max(0,#list-visibleRows); f.offset=math.max(0,math.min(f.offset or 0,f.maxOffset))
  f.summary:ClearAllPoints(); f.summary:SetPoint("TOPLEFT",20,-453)
  f.hint:ClearAllPoints(); f.hint:SetPoint("TOPLEFT",20,-474)
  f.scroll.silent=true; f.scroll:SetMinMaxValues(0,math.max(1,f.maxOffset)); f.scroll:SetValue(f.offset); f.scroll.silent=false
  f.scroll:SetShown(f.maxOffset>0); f.empty:SetShown(#list==0)
  local scopeLabel
  if self.ItemEditScope then
    local scope=self:ItemEditScope("consumables")
    scopeLabel=({everywhere="Solo",groups="Group",instances="Dungeons and raids",raids="Raids only"})[scope]
  end
  if not scopeLabel and f.situation then scopeLabel=({solo="Solo",party="Party",raid="Raid"})[f.situation] end
  f.title:SetText(L("Choose %s",L(family.name))..(scopeLabel and " - "..L(scopeLabel) or ""))
  f.auto:SetShown(not family.explicitChoice and not family.multi)
  if f.clear then f.clear:SetShown(family.multi==true) end
  local autoOrder=self.ConsumableAutoOrder and self:ConsumableAutoOrder(family,self:EditorSettings("consumables")) or "list"
  local orderApplies=self.ConsumableAutoOrderApplies and self:ConsumableAutoOrderApplies(family)
  f.auto:SetWidth(orderApplies and 330 or 606)
  f.autoOrder:SetShown(orderApplies and true or false)
  f.autoOrder:SetText(L("Auto order: %s",L(({list="List order",smallest="Lowest stock first",lowest="Lowest level first"})[autoOrder])))
  local autoText=({smallest="Auto - lowest stock first",lowest="Auto - lowest level first"})[autoOrder] or "Auto - first usable supported item"
  f.auto:SetText(L(autoText)..(not selected and ("  |cffff6b13"..L("(selected)").."|r") or ""))
  for i,row in ipairs(f.rows) do
    local item=i<=visibleRows and list[f.offset+i] or nil
    local y=-175-(i-1)*rowStep
    row:ClearAllPoints(); row:SetPoint("TOPLEFT",20,y); row:SetHeight(rowStep-2)
    row.categoryHeader:ClearAllPoints(); row.categoryHeader:SetPoint("TOPLEFT",20,y); row.categoryHeader:SetHeight(rowStep-2)
    row.categoryHeader:SetShown(item~=nil and item.caption~=nil)
    if item and item.caption then
      row.itemID=nil; row:Hide()
      row.categoryHeader.categoryKey=item.key
      row.categoryHeader:SetText(item.caption)
      local caption=row.categoryHeader:GetFontString()
      if caption then
        caption:ClearAllPoints()
        caption:SetPoint("LEFT",row.categoryHeader,"LEFT",10,0)
        caption:SetPoint("RIGHT",row.categoryHeader,"RIGHT",-10,0)
        caption:SetJustifyH("LEFT")
      end
    elseif item then
      row.itemID=item.id; row.mark:SetText(selected==item.id and "(o)" or "( )")
      local blockedBy; local rowSel=selected==item.id
      if family.multi then
        local child=self:ElixirFamilyFor(item.id)
        local on=child and self:ElixirTicked(child,self:EditorSettings("consumables"))
        blockedBy=not on and child and self:ElixirLineTicked(child)
        row.mark:SetText(on and "[x]" or "[ ]"); rowSel=on
      end
      local info=self.ConsumableItemInfo and self:ConsumableItemInfo(item.id,item)
      row.name:SetText(((info and info.name) or item.name)..(blockedBy and ("  |cff9a7a3c"..L("Same line as %s",blockedBy).."|r") or "")); row.stock:SetText(item.count>0 and ("|cff88dd88"..item.count.."|r") or ("|cffffc466"..L("Out of stock").."|r"))
      local benefit=item.benefitShort or ""
      if flask and item.note and item.note:find(" only in ",1,true) then
        benefit=item.note:gsub("; adds ",". Extra: "):gsub(" Chance",""):gsub(" reduced chance to be dodged or parried"," less dodge/parry"):gsub(" only in ","\nExtra bonus only in ")
      end
      row.benefit:SetText(benefit)
      if item.equippedSlot then row.stock:SetText(self:ConsumableStockLabel(item,item.count)) end
      row.icon:SetTexture((info and info.texture) or B:IconFor(item.id,item.useSpell,item.icon))
      row:SetBackdropColor(rowSel and 0.16 or 0.065,rowSel and 0.12 or 0.085,rowSel and 0.08 or 0.10,1)
      row.tick:SetChecked(rowSel and true or false); row.tick:SetAlpha(blockedBy and .45 or 1)
      row.searchCoverageExclusion="Item catalog data is reached through the family chooser, not individual name search."
      addHelp(row,item.name,item.note or "Supported item; availability is checked again before use."); row:Show()
    else row.itemID=nil; row:Hide() end
  end
  local choice=consumableChoiceLabel(family,self:EditorSettings("consumables"))
  if family.multi then
    local n=0; for _,child in ipairs(family.children or {}) do if self:ElixirTicked(child,self:EditorSettings("consumables")) then n=n+1 end end
    f.summary:SetText(L("Ticked: %d",n)); f.title:SetText(family.children==B.ElixirFamilies and L("Choose elixirs") or L("Choose %s",L(family.name)))
  else
  f.summary:SetText(L("Selected: %s",choice)..(selected and ("  -  "..L("%d in bags",self:ConsumableCount(selected))) or ""))
  end
  local note=family.protectPresent and L("One elixir choice. Existing elixir buffs are preserved until expiry.") or L("One choice at a time. Your selection stays saved when out of stock.")
  if family.multi then note=L("Tick as many as you like. Each one gets its own reminder. Your choices stay saved when out of stock.")
  else for _,item in ipairs(family.items or {}) do if item.id==selected and item.note then note=note.."\n"..item.note; break end end end
  if not family.multi and not selected and autoOrder~="list" and (family.key~="food" or (f.situation and f.situation~=self.situationCurrent)) then
    note=note.."\n"..L("Auto order can use a weaker item before a better one.")
  end
  if family.key=="food" and self.FoodPreferenceStatus then
    -- Live aura state belongs to the setup you are in now, never to a previewed one.
    if self:ItemEditScope("consumables")~=self:ActiveItemScope("consumables") or self:EditSpec()~=self:ActiveSpec() then note=note.."\n"..L("Live food status is shown only for your current setup.")
    else
      local status,text=self:FoodPreferenceStatus(self:EditorSettings("consumables"))
      if status~="disabled" then note=note.."\n"..L("Current food: %s",text) end
    end
  end
  f.hint:SetText(note)
  f.count:SetText(L("%d matching items",matchingCount)..(f.maxOffset>0 and (" - "..L("scroll for more")) or ""))
end

function B:UpdateReminderCoordinates()
  local f=self.options
  if not f or not f.xEdit or not f.yEdit then return end
  local cards=self:CardsOn()
  local function display(edit,value)
    if edit.cards~=cards then edit.unsaved=nil; edit.cards=cards; edit:ClearFocus() end
    if not edit.unsaved and edit:HasFocus()~=true then edit:SetText(tostring(math.floor(value+0.5))) end
  end
  local x,y=self:ReminderPosition()
  display(f.xEdit,x); display(f.yEdit,y)
end

local function weaponHint(why)
  if not why or B.locale=="enUS" or B.locale=="enGB" then return why end
  if why=="Preferred imbue not learned." then return "Not learned yet" end
  if why=="Preferred weapon consumable is out of stock." then return "Out of stock" end
  if why:find("loading",1,true) then return "That item is still loading. Try again in a moment." end
  if why:find("no carried rank",1,true) then return "No usable stock" end
  return "Buff unavailable: check form, reagents or requirements."
end
function B:Options()
  if self.onboarding and self.onboarding:IsShown() then self.onboarding.openedSettings=true end
  if self.options and self.options.chatLanguageChoice then self.options.chatLanguageChoice:SetText(self:ChatLanguagePreference()=="enUS" and "English" or L("Follow addon language")) end
  if self.options and self.options.languageChoice then self.options.languageChoice:SetText(self:LanguageLabel(self:LanguagePreference())) end
  if A.Combat() then return end
  local f=self.options
  if not f then
    f=CreateFrame("Frame","BuffTapOptions",UIParent,"BackdropTemplate"); self.options=f
    f:SetSize(OPTIONS_WIDTH,OPTIONS_HEIGHT); f:SetPoint("CENTER"); f:SetFrameStrata("DIALOG"); f:SetToplevel(true); f:SetClampedToScreen(true)
    f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    -- Window shell: rounded body with a soft shadow. Header (0-120), sidebar (196 px), pages, footer (last 32 px).
    T.Round(f,10,"surface"); f:SetBackdropColor(unpack(T.window)); f:SetBackdropBorderColor(1,1,1,.12); T.Shadow(f,30,.7)
    f.headerGlow=f:CreateTexture(nil,"BACKGROUND",nil,-5); f.headerGlow:SetTexture(T.media.."UIGradient"); f.headerGlow:SetVertexColor(1,1,1,0) -- off: its 10 px side insets showed as faint vertical seams; the keyed banner needs a flat header
    f.headerGlow:SetPoint("TOPLEFT",10,-1); f.headerGlow:SetPoint("TOPRIGHT",-10,-1); f.headerGlow:SetHeight(85)
    f.headerRule=f:CreateTexture(nil,"BORDER"); f.headerRule:SetColorTexture(unpack(T.rule)); f.headerRule:SetPoint("TOPLEFT",1,-86); f.headerRule:SetPoint("TOPRIGHT",-1,-86); f.headerRule:SetHeight(1)
    f.sidebarFill=f:CreateTexture(nil,"BACKGROUND",nil,-5); f.sidebarFill:SetColorTexture(unpack(T.sidebar)); f.sidebarFill:SetPoint("TOPLEFT",1,-87); f.sidebarFill:SetPoint("BOTTOMLEFT",1,33); f.sidebarFill:SetWidth(195)
    f.sidebarRule=f:CreateTexture(nil,"BORDER"); f.sidebarRule:SetColorTexture(unpack(T.rule)); f.sidebarRule:SetPoint("TOPLEFT",196,-87); f.sidebarRule:SetPoint("BOTTOMLEFT",196,33); f.sidebarRule:SetWidth(1)
    f.footerRule=f:CreateTexture(nil,"BORDER"); f.footerRule:SetColorTexture(unpack(T.rule)); f.footerRule:SetPoint("BOTTOMLEFT",1,32); f.footerRule:SetPoint("BOTTOMRIGHT",-1,32); f.footerRule:SetHeight(1)
    f:EnableMouse(true); f:SetMovable(true); f:RegisterForDrag("LeftButton"); f:SetScript("OnDragStart",f.StartMoving); f:SetScript("OnDragStop",f.StopMovingOrSizing)
    if UISpecialFrames then table.insert(UISpecialFrames,"BuffTapOptions") end

    -- The full BuffTap banner artwork, sized to the header.
    f.banner=B:AddMiniBanner(f,OPTIONS_WIDTH)
    f.banner.background:SetColorTexture(0,0,0,0)
    -- Same artwork, smaller: 340 px wide keeps the logo, wordmark and tagline readable in an 86 px header.
    f.banner:ClearAllPoints(); f.banner:SetPoint("TOPLEFT",10,-7); f.banner:SetSize(360,72)
    f.banner.art:ClearAllPoints(); f.banner.art:SetPoint("TOPLEFT",4,-1); f.banner.art:SetSize(340,340*420/2043)
    f.closeButton=flatButton(f,"",0,0,30,function() f:Hide() end)
    f.closeButton:SetSize(30,30); f.closeButton:ClearAllPoints(); f.closeButton:SetPoint("TOPRIGHT",-14,-12); T.Variant(f.closeButton,"danger")
    f.closeButton.glyph=f.closeButton:CreateTexture(nil,"ARTWORK"); f.closeButton.glyph:SetPoint("CENTER"); T.Glyph(f.closeButton.glyph,"close",16,.80,.82,.86)
    addHelp(f.closeButton,L("Close"),"")
    f.versionText=label(f,"v"..B.version,0,0,"GameFontDisableSmall",180)
    f.versionText:ClearAllPoints(); f.versionText:SetPoint("TOPRIGHT",-54,-21); f.versionText:SetJustifyH("RIGHT")
    f.enable=check(f,L("Enable BuffTap"),0,0,function(c) setAndRefresh("enabled",c:GetChecked()==true); if B.UpdateNavStatus then B:UpdateNavStatus() end end)
    local enableWidth=f.enable.Text and f.enable.Text:GetStringWidth(); if type(enableWidth)~="number" then enableWidth=100 end
    f.enable:ClearAllPoints(); f.enable:SetPoint("TOPRIGHT",-(18+14+enableWidth),-50)
    -- The live status sits in the footer bar, where it has the full window width.
    f.statusText=label(f,"",0,0,"GameFontHighlightSmall",860); f.statusText:SetWordWrap(false); f.statusText:SetJustifyH("CENTER")
    f.statusText:ClearAllPoints(); f.statusText:SetPoint("TOP",f,"TOPLEFT",466,-(OPTIONS_HEIGHT-21))

    f.tabs={}; f.pages={}
    local names=TAB_NAMES
    local function setTab(index)
      if not B:ModulePageOn(index) then index=TAB.Features end
      if B.CloseSettingsFinder then B:CloseSettingsFinder(false) end
      if B.ClearSettingsBack and not f.finderNavigating then B:ClearSettingsBack() end
      if B.ClearSettingsHighlight then B:ClearSettingsHighlight() end
      f.activeTab=index
      if B.StopOptionsPreviews then B:StopOptionsPreviews() end
      if f.activeSelector then f.activeSelector:Hide() end
      if f.resetConfirm then f.resetConfirm:Hide() end
      if B.appearancePreview then B.appearancePreview:Hide() end
      if f.blessingMenu then f.blessingMenu:Hide() end
      for i,p in ipairs(f.pages) do p:SetShown(i==index) end
      for i,t in ipairs(f.tabs) do
        T.Navigation(t,i==index)
        fitButtonText(t,135)
      end
      if index==TAB.PatchNotes then B:MarkPatchNotesRead(); if f.patchDot then f.patchDot:Hide() end end
      if index==TAB.Camping or B.campOptionsWasOpen then B.campOptionsWasOpen=index==TAB.Camping; B:UpdateCamping() end
      if index==TAB.Appearance and B.UpdateOptionsPreviews then B:UpdateOptionsPreviews() end
      if index==TAB.Profiles and f.profiles then B:SaveClassSetup(); B:UpdateProfileOptions() end
      if index==TAB.Blacklist then B:UpdateBlacklistPage() end
      if index==TAB.Cleanse then B:UpdateCleansePage() end
      if index==TAB.Supplies then B:UpdateSupplyOptions() end
      if index==TAB.Situational then B:UpdatePlacePage() end
      if B.itemPicker and index~=TAB.Consumables then B.itemPicker:Hide() end
    end
    f.selectTab=setTab
    f.navBackground=f.sidebarFill
    local navIcons={"Buffs","Groups","Target","Nearby","Consumables","Camping","Weapons","Customization","Helpers","Profiles","Diagnostics","PatchNotes","Blacklist","Cleanse","Supplies","Situational"}
    f.navIcons=navIcons
    navIcons[18]="Groups"
    local sections={
      {title="Buffing",tabs={TAB.Buffs,TAB.Groups,TAB.Target,TAB.Nearby,TAB.Cleanse}},
      {title="Items",tabs={TAB.Consumables,TAB.Weapons,TAB.Supplies,TAB.Camping}},
      {title="Tools",tabs={TAB.Situational,TAB.GroupCheck,TAB.Helpers}},
      {title="Settings",tabs={TAB.Features,TAB.Appearance,TAB.Blacklist,TAB.Profiles,TAB.Diagnostics,TAB.PatchNotes}},
    }
    -- Leave space for the search Back button and How to buff below the last row.
    local NAV_TOP,NAV_STEP,NAV_HEADER=-134,32,23
    local tabY={}; local y=NAV_TOP; f.navSections={}
    for _,section in ipairs(sections) do
      -- Reserve the full upper rail so Settings never moves between characters.
      if section.title=="Settings" then
        y=NAV_TOP-3*(NAV_HEADER+4)-(#sections[1].tabs+#sections[2].tabs+#sections[3].tabs)*NAV_STEP
      end
      local hasPage=false
      for _,index in ipairs(section.tabs) do if B:ModulePageOn(index) then hasPage=true; break end end
      if hasPage then
        local secTitle=L(section.title)
        if not secTitle:find("[\128-\255]") then secTitle=string.upper(secTitle) end
        local heading=label(f,secTitle,0,0,"GameFontDisableSmall",150)
        heading:ClearAllPoints(); heading:SetPoint("TOPLEFT",24,y-6); heading.optionsMuted=false; heading.optionsNavHeading=true
        heading:SetFontObject(T.fonts.NavHeading); heading:SetTextColor(.76,.80,.86,1)
        f.navSections[#f.navSections+1]=heading
        y=y-NAV_HEADER
        for _,index in ipairs(section.tabs) do
          if (index~=TAB.Cleanse or B:CanCleanseAnything()) and B:ModulePageOn(index) then tabY[index]=y; y=y-NAV_STEP end
        end
        y=y-4
      end
    end
    for i,name in ipairs(names) do
      local idx=i
      local t=flatButton(f,name,10,tabY[i] or NAV_TOP,177,function() setTab(idx) end)
      if not tabY[i] then t:Hide(); t.navHidden=true end
      t:SetSize(177,28); t.navStyle="sidebar"; f.tabs[i]=t
      t.icon=t:CreateTexture(nil,"ARTWORK"); t.icon:SetSize(18,18); t.icon:SetPoint("LEFT",14,0)
      if i==TAB.Features then
        t.navIconParts={}
        B:FeatureGlyph(t,t.icon,18,t.navIconParts)
      else t.icon:SetTexture(T.media.."Nav"..navIcons[i]) end
      T.Navigation(t,false)
      local fs=t:GetFontString()
      if fs then fs:ClearAllPoints(); fs:SetPoint("LEFT",42,0); fs:SetPoint("RIGHT",-10,0); fs:SetJustifyH("LEFT") end
      fitButtonText(t,135)
    end
    local navRule=f:CreateTexture(nil,"BORDER"); navRule:SetColorTexture(unpack(T.rule)); navRule:SetPoint("BOTTOMLEFT",20,118); navRule:SetSize(156,1)
    f.navHelp=button(f,L("How to buff"),0,0,164,function() B:ShowWelcome(true) end)
    f.navHelp:ClearAllPoints(); f.navHelp:SetPoint("BOTTOMLEFT",16,44); f.navHelp:SetHeight(28)

    -- "Now using: Solo" sits on the switch row, just left of Enable BuffTap.
    f.setupBadge=label(f,"",0,0,"GameFontDisableSmall",260); f.setupBadge:SetJustifyH("RIGHT")
    f.setupBadge:ClearAllPoints(); f.setupBadge:SetPoint("RIGHT",f.enable,"LEFT",-22,0)
    -- BUFFS PAGE
    local buffs=panel(f); f.pages[TAB.Buffs]=buffs
    local buffsPage=buffs; buffs=CreateFrame("Frame",nil,buffsPage); f.buffContent=buffs; buffs:SetPoint("TOPLEFT",0,-60); buffs:SetPoint("BOTTOMRIGHT",0,0)
    label(buffs,L("Buffs"),18,-16,"GameFontNormalLarge")
    f.buffInstruction=label(buffs,L("Choose your buffs. Move the most important ones to the top."),18,-42,"GameFontDisableSmall",650)
    -- Column headers line up with the controls in each row (rows start at x=28: rebuff field at 284, arrows at 556).
    f.buffRebuffHeader=label(buffs,L("Refresh before expiry"),12+284,-70,"GameFontDisableSmall",196); f.buffRebuffHeader:SetJustifyH("CENTER")
    f.buffSoundHeader=label(buffs,L("Sound"),12+546,-70,"GameFontDisableSmall",64); f.buffSoundHeader:SetJustifyH("CENTER")
    f.buffPriorityHeader=label(buffs,L("Priority"),12+600,-70,"GameFontDisableSmall",84); f.buffPriorityHeader:SetJustifyH("CENTER")
    local scroll=CreateFrame("ScrollFrame",nil,buffs,"UIPanelScrollFrameTemplate"); T.SmoothWheel(scroll,40)
    scroll:SetPoint("TOPLEFT",12,-90); scroll:SetPoint("BOTTOMLEFT",12,222); scroll:SetWidth(692)
    local child=CreateFrame("Frame",nil,scroll); child:SetSize(692,1); scroll:SetScrollChild(child); f.buffScroll=scroll; f.buffChild=child; f.buffRows={}

    f.emptyBuffs=label(child,"No supported aura buffs for this class.",8,-12,"GameFontDisableSmall",610)
    self:BuildContextControls(buffsPage,"buffs",{label=label,flatButton=flatButton,button=button,addHelp=addHelp,check=check,selector=selector})
    local weapons=panel(f); f.pages[TAB.Weapons]=weapons
    if self:ModuleOn("weapons") then
      local weaponsPage=weapons; weapons=CreateFrame("Frame",nil,weaponsPage); f.weaponContent=weapons; weapons:SetPoint("TOPLEFT",0,-60); weapons:SetPoint("BOTTOMRIGHT",0,0)
      f.weaponAppCard=card(weapons,12,-44,698,44); f.weaponClassCard=card(weapons,12,-98,698,100); f.coatingCard=card(weapons,12,-208,698,100); f.weaponTimingCard=card(weapons,12,-318,698,136)
      -- Tiles behind each row; update code moves them with the cards.
      f.weaponTiles={app=noTile(),main=noTile(),off=noTile(),coatMain=noTile(),coatOff=noTile(),timing=noTile(),replace=noTile(),rest=noTile(),skip=noTile()}
      f.weaponTitle=label(weapons,L("Weapon buffs"),18,-16,"GameFontNormalLarge")
      f.weaponHint=label(weapons,L("Maintain a preferred buff on each weapon using your normal BuffTap binding."),18,-42,"GameFontDisableSmall",660)
      f.weaponRetry=button(weapons,L("Retry reminders"),528,-16,154,function() B:RetryConsumableReminders(); B:Options() end)
      addHelp(f.weaponRetry,L("Retry reminders"),L("Restarts item loading and consumable reminders paused after an effect was not detected. It does not bring back dismissed reminders; use Restore reminders on the Conveniences page for those. Changed item effects remain blocked. If reminders stay blocked, run Full check-up on the Diagnostics page."))
      f.weaponEnable=check(weapons,L("Enable weapon reminders"),18,-72,function(c) setAndRefresh("weaponReminder",c:GetChecked()==true); B:Options() end)
      f.weaponApply=selector(weapons,"",180,-72,502,function() return {{key=false,name="Remind only"},{key=true,name="Remind and apply"}} end,function(value) setAndRefresh("weaponApply",value) end)
      addHelp(f.weaponApply,"Weapon mode","Remind only shows missing weapon buffs without preparing an application. Remind and apply prepares your selected spell or item for your next scroll or click, out of combat. Every application still requires your input.")
      f.weaponSectionHeading=label(weapons,L("Poisons / class imbues"),26,-128,T.fonts.Section); f.weaponSectionHeading.optionsSection=true; T.SectionTitle(f.weaponSectionHeading)
      f.weaponMain=check(weapons,L("Main hand"),18,-134,function(c) setAndRefresh("weaponMainHand",c:GetChecked()==true); B:Options() end)
      f.weaponOff=check(weapons,L("Off hand"),18,-182,function(c) setAndRefresh("weaponOffHand",c:GetChecked()==true); B:Options() end)
      f.weaponPickers={}
      for i,hand in ipairs({"main","off"}) do
        local key=hand
        local pick=flatButton(weapons,L("Choose preferred buff"),180,-150-(i-1)*38,502,function(control)
          if A.Combat() then return end
          local menu=control.menu
          local show=not menu:IsShown()
          if f.activeSelector and f.activeSelector~=menu then f.activeSelector:Hide() end
          for _,other in pairs(f.weaponPickers or {}) do if other~=control then other.menu:Hide() end end
          for _,other in pairs(f.coatingPickers or {}) do if other~=control then other.menu:Hide() end end
          menu:SetShown(show)
          f.activeSelector=show and menu or nil
        end)
        selectorArrow(pick)
        pick.icon=pick:CreateTexture(nil,"ARTWORK"); pick.icon:SetSize(18,18); pick.icon:SetPoint("LEFT",7,0); pick.icon:SetTexCoord(.08,.92,.08,.92)
        local menu=CreateFrame("Frame",nil,weapons,"BackdropTemplate"); pick.menu=menu
        menu:SetSize(502,242); menu:SetPoint("TOPLEFT",pick,"BOTTOMLEFT",0,-2); menu:SetFrameStrata("TOOLTIP")
        menu:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1}); menu:SetBackdropColor(0.06,0.06,0.06,1); menu:Hide(); menu.rows={}
        local scroll=CreateFrame("ScrollFrame",nil,menu,"UIPanelScrollFrameTemplate"); scroll:SetPoint("TOPLEFT",4,-4); scroll:SetPoint("BOTTOMRIGHT",-28,4); T.SmoothWheel(scroll,32)
        local child=CreateFrame("Frame",nil,scroll); child:SetSize(466,1); scroll:SetScrollChild(child); menu.child=child
        f.weaponPickers[key]=pick
      end
      f.coatingHeading=label(weapons,L("Oils and stones"),26,-234,T.fonts.Section); f.coatingHeading.optionsSection=true; T.SectionTitle(f.coatingHeading)
      f.coatingPickers={}; f.coatingHandLabels={}
      for i,hand in ipairs({"main","off"}) do
        local handKey=hand
        f.coatingHandLabels[hand]=label(weapons,L(i==1 and "Main hand" or "Off hand"),18,-256-(i-1)*48,"GameFontHighlightSmall",130)
        local pick=flatButton(weapons,"None",180,-250-(i-1)*48,502,function(control)
          if A.Combat() then return end
          local menu=control.menu
          local show=not menu:IsShown()
          if f.activeSelector and f.activeSelector~=menu then f.activeSelector:Hide() end
          for _,other in pairs(f.weaponPickers) do other.menu:Hide() end
          for _,other in pairs(f.coatingPickers) do if other~=control then other.menu:Hide() end end
          menu:SetShown(show)
          f.activeSelector=show and menu or nil
        end)
        selectorArrow(pick)
        pick.icon=pick:CreateTexture(nil,"ARTWORK"); pick.icon:SetSize(18,18); pick.icon:SetPoint("LEFT",7,0); pick.icon:SetTexCoord(.08,.92,.08,.92)
        local menu=CreateFrame("Frame",nil,weapons,"BackdropTemplate"); pick.menu=menu
        menu:SetSize(502,242); menu:SetPoint("TOPLEFT",pick,"BOTTOMLEFT",0,-2); menu:SetFrameStrata("TOOLTIP")
        menu:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1}); menu:SetBackdropColor(.06,.06,.06,1)
        local scroll=CreateFrame("ScrollFrame",nil,menu,"UIPanelScrollFrameTemplate"); scroll:SetPoint("TOPLEFT",4,-4); scroll:SetPoint("BOTTOMRIGHT",-28,4); T.SmoothWheel(scroll,32)
        local child=CreateFrame("Frame",nil,scroll); child:SetSize(466,1); scroll:SetScrollChild(child); menu.child=child; menu.rows={}; menu:Hide()
        f.coatingPickers[handKey]=pick
      end
      f.weaponTimingTitle=label(weapons,L("Timing and rules"),48,-334,T.fonts.Section); T.SectionTitle(f.weaponTimingTitle)
      f.weaponTimingLabel=label(weapons,L("Refresh before expiry"),18,-368,"GameFontHighlight")
      f.weaponTiming=compactSlider(weapons,0,300,15,270,formatSeconds,function(_,v) setAndRefresh("weaponSeconds",v) end)
      f.weaponTiming:SetPoint("TOPLEFT",220,-368)
      f.weaponReplace=check(weapons,"Replace a different buff with my preference",18,-412,function(c) setAndRefresh("weaponReplace",c:GetChecked()==true) end)
      f.weaponRestPause=check(weapons,L("Pause while resting"),18,-104,function(c) if not A.Combat() then B:SetEditorPreference("weaponsPauseResting",c:GetChecked()==true); B:RequestRefresh("weapon resting pause",0) end end)
      f.weaponSkipEmpty=check(weapons,L("Skip when I have none"),380,-440,function(c) if not A.Combat() then B:SetEditorPreference("weaponSkipEmpty",c:GetChecked()==true); B:RequestRefresh("weapon skip empty",0) end end)
      addHelp(f.weaponSkipEmpty,"Skip when I have none","No reminder for an oil, sharpening stone or poison you have run out of, the same way buff food works. Class imbues are not affected.")
      f.weaponRestTile=T.Card(weapons,12,-98,692,36)
      addRestingHelp(f.weaponRestPause,"Pause while resting","Pauses weapon reminders in cities and inns for this setup. Ordinary buffs and consumables have separate resting choices.")
      addHelp(f.weaponReplace,"Replacing an existing weapon buff","Off by default. Enable only if you want your preferred buff to replace another recognized buff. Unknown coating data always uses a manual fallback.")
      f.weaponPoisonHint=label(weapons,"Poison ranks: highest carried usable rank. Preferences stay saved when out of stock.",18,-472,"GameFontDisableSmall",660)
      f.weaponHandsHint=label(weapons,"Oils and stones use a separate temporary-enchant slot. Only compatible melee weapons are eligible; shields, held items, ranged weapons and fishing poles are excluded.",18,-500,"GameFontDisableSmall",660)
      f.weaponModeHint=label(weapons,"",18,-530,"GameFontDisableSmall",660)
      -- Width stops short of the Retry reminders button to its right.
      f.weaponStatus=label(weapons,"",18,-550,"GameFontHighlightSmall",500)
      self:BuildContextControls(weaponsPage,"weapons",{label=label,flatButton=flatButton,button=button,addHelp=addHelp,check=check,selector=selector})
    end
    local timingLabel=buffs:CreateFontString(nil,"OVERLAY","GameFontNormal")
    timingLabel:SetPoint("BOTTOMLEFT",28,88); timingLabel:SetText(L("Default refresh timings")); f.timingLabel=timingLabel
    local timingHint=buffs:CreateFontString(nil,"OVERLAY","GameFontDisableSmall")
    timingHint:SetPoint("LEFT",timingLabel,"RIGHT",12,0); timingHint:SetText(L("Each buff uses one refresh time, shown above. Defaults: 45 sec before expiry, or 5 min for buffs lasting 45+ min. Buffs under 2 min and untimed abilities remind only when missing. Change a row to customize it.")); timingHint:SetWidth(460); timingHint:SetJustifyH("LEFT"); timingHint:SetWordWrap(true); f.timingHint=timingHint
    f.smartShift=check(buffs,L("SmartShift: restore previous form"),320,-492,function(c)
      if A.Combat() then return end
      B.db.smartShift=c:GetChecked()==true
      if not B.db.smartShift and B.ClearSmartShift then B:ClearSmartShift("disabled") end
      B:RequestRefresh("SmartShift setting",0)
    end)
    f.smartShift:ClearAllPoints(); f.smartShift:SetPoint("BOTTOMLEFT",28,146)
    addHelp(f.smartShift,"SmartShift: restore previous form","For Druids and Shamans. After BuffTap helps refresh your own buffs, it silently offers your previous form on the next click. Off by default; never shifts automatically.")
    f.combatExpiry=check(buffs,L("Combat expiry warning"),0,0,function(c)
      if A.Combat() then return end
      B.db.combatExpiry=c:GetChecked()==true
      B:RequestRefresh("combat expiry setting",0)
    end)
    addHelp(f.combatExpiry,"Combat expiry warning","The game hides buffs from addons during combat. With this on, BuffTap remembers when your own buffs run out before a fight and shows their icon about 10 seconds before that time, with your reminder sound if it is on. The time is an estimate: a dispel, death or someone else's recast during the fight is not seen. Buffs under 1 minute are not included.")
    f.bgRecovery=check(buffs,L("Rebuff after BG deaths"),0,0,function(c)
      if A.Combat() then return end
      B.db.bgSelfRecovery=c:GetChecked()==true; B.bgSelfRecovery=nil
      B:RequestRefresh("battleground recovery preference",0)
    end)
    addHelp(f.bgRecovery,"Rebuff after BG deaths","After you die in a battleground, offer your selected personal buffs on the main icon even when their status is hidden. Each is offered until your matching self-cast succeeds. This is an unverified rebuff checklist, not live buff detection: another player's buff, a dispel or later expiry may be unseen. Starts off; works outside combat and resets when you leave or reload.")

    f.classSetup=button(buffs,L("Review class setup"),0,0,150,function() B:RunInitialSetup() end)
    f.classSetup:ClearAllPoints(); f.classSetup:SetPoint("BOTTOMLEFT",500,146)
    local resetBuffs=button(buffs,L("Reset default timings"),0,0,184,function()
      if not A.Combat() then
        local settings=B:EditorSettings("buffs"); settings.seconds=45; settings.buffSeconds={}
        B:InvalidateAura(); B:Refresh(); B:Options()
      end
    end)
    f.resetBuffsButton=resetBuffs; T.Confirm(resetBuffs); resetBuffs:ClearAllPoints(); resetBuffs:SetPoint("BOTTOMRIGHT",-34,26)

    -- GROUPS PAGE
    local groupPage=panel(f); f.pages[TAB.Groups]=groupPage
    local groups=CreateFrame("Frame",nil,groupPage); groups:SetAllPoints(); f.legacyGroups=groups
    if A.Call(function() local _,class=UnitClass("player"); return class end)=="PALADIN" then
      self:BuildBlessingOptions(groupPage)
    else
      f.blessingPanel=CreateFrame("Frame",nil,groupPage); f.blessingPanel:SetAllPoints()

      f.groupTitle=label(groups,L("Party & raid buffing"),18,-16,"GameFontNormalLarge")
      f.groupContext=B:ActiveGroupContext()
      local function showGroupContext(context)
        if A.Combat() then return end
        if f.activeSelector then f.activeSelector:Hide(); f.activeSelector=nil end
        f.groupContext=context; B:Options()
      end
      f.groupParty=flatButton(groups,"Party",510,-13,92,function() showGroupContext("Party") end)
      f.groupRaid=flatButton(groups,"Raid",610,-13,92,function() showGroupContext("Raid") end)
      f.groupIntro=label(groups,"",18,-38,"GameFontDisableSmall",680)
      f.groupEnable=check(groups,L("Enable party / raid"),18,-58,function(s) B:SetEditedGroupEnabled(s:GetChecked()==true); B:Options() end)
      f.smartGroup=check(groups,L("Use group spells automatically"),290,-58,function(s) B:SetEditedSmartGroup(s:GetChecked()==true); B:Options() end)
      addHelp(f.smartGroup,"Use group spells automatically","Group buffs cover the raid; Greater Blessings cover one class. Default class preferences decide who counts toward the threshold. Explicit exclusions can require single casts instead.")
      f.buffPets=check(groups,L("Buff pets"),540,-58,function(s) if not A.Combat() then B.db.buffPets=s:GetChecked()==true; B:InvalidateRoster(); B:RequestRefresh("buff pets",0) end end)
      addHelp(f.buffPets,"Buff pets","Offer single-target buffs such as Mark of the Wild to your pet and your group's pets. Blessings and group spells stay with players.")
      f.readyTopUp=check(groups,L("Top up at ready checks"),0,0,function(s) if not A.Combat() then B.db.readyCheckTopUp=s:GetChecked()==true end end)
      -- Shared group settings card, three rows: All buffs; Group threshold with group spells; pets and ready checks.
      f.smartGroup:ClearAllPoints(); f.smartGroup:SetPoint("TOPLEFT",groups,"TOPLEFT",28,-74)
      f.buffPets:ClearAllPoints(); f.buffPets:SetPoint("TOPLEFT",groups,"TOPLEFT",28,-104)
      f.readyTopUp:ClearAllPoints(); f.readyTopUp:SetPoint("TOPLEFT",groups,"TOPLEFT",28,-134)
      addHelp(f.readyTopUp,"Top up at ready checks","Ready checks extend the refresh window to half the buff duration, up to 5 minutes. Longer settings still apply.")
      local shared=CreateFrame("Frame",nil,groups); shared:SetPoint("TOPLEFT",0,0); shared:SetSize(704,200); shared:Show()
      f.sharedGroups=shared
      f.groupSharedCard=card(groups,12,-8,698,158)
      f.groupCoverageLabel=label(groups,L("Include my party"),28,-50,"GameFontHighlight",300)
      f.groupEachCard=card(groups,12,-176,698,476)
      f.groupEachTitle=label(groups,L("Each buff"),50,-192,T.fonts.Section); T.SectionTitle(f.groupEachTitle)
      f.groupSharedTitle=label(groups,L("All buffs"),50,-24,T.fonts.Section); T.SectionTitle(f.groupSharedTitle)
      -- Two columns of tiles inside the card: All buffs on top, then group spells with their threshold, then pets and ready checks.
      f.groupTiles={noTile(groups,22,-56,672,38),noTile(groups,22,-100,331,38),noTile(groups,363,-100,331,38),noTile(groups,22,-144,331,38),noTile(groups,363,-144,331,38)}
      f.groupDivider=line(groups,-204)
      f.perBuffHeading=label(groups,L("Per-buff customization"),18,-218,"GameFontNormalLarge")
      f.roleGuess=check(groups,L("Guess tanks from stance"),300,-213,function(c) if not A.Combat() then B.db.roleGuess=c:GetChecked()==true; B.roleCache=nil; B:InvalidateAura(); B:RequestRefresh("role guess",0) end end)
      addHelp(f.roleGuess,"Guess tanks from stance","Counts a visible Defensive Stance, Bear or Dire Bear Form, or Righteous Fury as a tank when no role is set. Off by default.")
      f.roleMark=button(groups,L("Mark target role"),560,-212,144,markTargetRole)
      addHelp(f.roleMark,"Mark target role",roleHelp)
      f.groupInstructions=label(groups,L("Select a buff below to customize how BuffTap applies it in parties and raids."),18,-242,"GameFontDisableSmall",686)
      f.groupFooterNote=label(groups,L("These filters apply only to party/raid buffing. Personal and open-world target buffs stay separate."),18,-596,"GameFontDisableSmall",686)
      -- A small emblem tile beside the title: a few figures for a party, more for a raid.
      f.groupEmblemTile=T.Tile(shared,24,-52,44,40)
      f.groupEmblem=shared:CreateTexture(nil,"ARTWORK"); f.groupEmblem:SetSize(26,26); f.groupEmblem:SetPoint("TOPLEFT",33,-59)
      f.groupEmblem:SetTexture("Interface\\AddOns\\BuffTap\\Media\\GroupParty"); f.groupEmblem.optionsDecoration=true
      T.Track(f.groupEmblem,"accentIcon"); f.groupEmblem:SetVertexColor(T.accent[1],T.accent[2],T.accent[3],1)
      f.groupAllLabel=label(shared,L("All buffs"),80,-65,"GameFontNormal")
      -- Quiet explanation under each setting, and hairlines that split the card into title, left and right columns.
      f.groupTitleRule=T.Rule(shared,24,-104,662)
      do
        local v=shared:CreateTexture(nil,"BORDER"); v:SetColorTexture(unpack(T.rule)); v:SetSize(1,86); v:SetPoint("TOPLEFT",355,-114); v.optionsDecoration=true; T.Track(v,"rule"); f.groupColumnRule=v
      end
      f.groupNotes={
        smart=label(shared,L("One group spell instead of several singles."),80,-140,"GameFontDisableSmall",260),
        need=label(shared,L("Players needed before a group spell is used."),377,-140,"GameFontDisableSmall",300),
        pets=label(shared,L("Also buff your pet and your group's pets."),80,-186,"GameFontDisableSmall",260),
        ready=label(shared,L("Refresh low buffs at ready checks."),421,-186,"GameFontDisableSmall",270)}
      f.groupChecks={}
      for i=1,8 do
        local idx=i
        local c=check(shared,"G"..i,682-(9-i)*46-(8-i)*6,-60,function(s)
          if A.Combat() then return end
          B:SetRaidGroupColumn(idx,s:GetChecked()==true,B:EditingGroupContext())
          B:RequestRefresh("raid group master",0)
          B:Options()
        end,"button")
        c:SetSize(46,24)
        local dash=c:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
        dash:SetPoint("CENTER",c,"CENTER",0,1); dash:SetText("-"); dash:SetTextColor(1,0.82,0.1); dash:Hide(); dash:SetAlpha(0); c.mixedDash=dash
        c.searchCoverageId="groups.coverage"; addHelp(c,L("Raid group %d",i),"Checked or unchecked applies to every buff. A gold dash means this group has mixed per-buff assignments.")
        if i==1 then -- in Party this one chip is "Included", not a raid group
          c:SetScript("OnEnter",function(self)
            if not GameTooltip then return end
            if B:EditingGroupContext()=="Raid" then T.Tooltip(self,L("Raid group %d",1),L("Checked or unchecked applies to every buff. A gold dash means this group has mixed per-buff assignments."))
            else T.Tooltip(self,L("Include my party"),L("Checked or unchecked applies to every buff in your party. A gold dash means some buffs are set differently.")) end
          end)
        end
        f.groupChecks[i]=c
      end
      f.groupCasting=button(shared,"Group spell settings...",377,-106,304,function()
        if A.Combat() then return end
        local d=f.groupCastingPanel
        if f.activeSelector and f.activeSelector~=d then f.activeSelector:Hide() end
        f.activeSelector=d; d:SetShown(not d:IsShown())
      end)
      f.groupCasting.searchCoverageId="groups.threshold"
      local casting=B:BuildGroupSpellPopup(f,{label=label,button=button,check=check,compactSlider=compactSlider,addHelp=addHelp},{
        name="BuffTapGroupCasting",level=groups:GetFrameLevel()+60,title="Group spells",enableText="Enable party / raid",smartText="Use group spells automatically",
        thresholdText="Minimum players needing the buff",
        onChange=function(_,v) B:GroupEditorSettings().groupNeed=v; B:NormalizeGroupNeeds(B:EditingGroupContext()); B:InitDB(); B:RequestRefresh("group threshold default",0.08) end,
        onRelease=function() if not A.Combat() then B:Options() end end,
        helpTitle="Group threshold",helpBody="Set to 1 to prefer a learned group buff even when only you need it. Group spells also need Enable party / raid, Use group spells automatically and Include party, shown above. Recipient rules and per-buff threshold overrides still apply. Party and Raid settings are separate."})
      f.groupCastingPanel=casting; f.groupThresholdLabel=casting.thresholdLabel; f.groupNeedSlider=casting.slider
      f.assignmentListCard=T.Tile(groups,24,-224,196,416)
      f.assignmentListTitle=label(groups,L("Select a buff"),24,-282,T.fonts.Section); T.SectionTitle(f.assignmentListTitle)
      local listScroll=CreateFrame("ScrollFrame",nil,groups,"UIPanelScrollFrameTemplate"); T.SmoothWheel(listScroll,36)
      listScroll:SetPoint("TOPLEFT",30,-230); listScroll:SetSize(184,404)
      f.assignScroll=listScroll
      f.assignList=CreateFrame("Frame",nil,listScroll); f.assignList:SetSize(174,1); listScroll:SetScrollChild(f.assignList)
      f.assignButtons={}
      local assignChild=CreateFrame("Frame",nil,groups); assignChild:SetPoint("TOPLEFT",232,-224); assignChild:SetSize(466,416); f.assignmentDetailCard=T.Tile(assignChild,0,0,466,416)
      f.assignChild=assignChild; f.assignRows={}
      f.assignEmpty=label(assignChild,"No party / raid buffs available for this class.",8,-12,"GameFontHighlight",440)
      f.groupInfo=CreateFrame("Frame",nil,groupPage); f.groupInfo:SetPoint("TOPLEFT",0,-120); f.groupInfo:SetPoint("BOTTOMRIGHT",0,0)
      f.groupInfoCard=card(f.groupInfo,12,-84,692,172)
      f.groupInfoTitle=label(f.groupInfo,"",28,-104,T.fonts.Section,650)
      f.groupInfoText=label(f.groupInfo,"",28,-136,"GameFontHighlight",650)
      f.groupWeapons=button(f.groupInfo,L("Open Weapons"),28,-206,148,function() B:LinkNavigate(function() f.selectTab(B:ClassGroupCapabilities().broadcast and TAB.Buffs or TAB.Weapons) end) end)
      if self:ModuleOn("nearby") then f.groupNearby=button(f.groupInfo,L("Open Nearby"),188,-206,148,function() B:LinkNavigate(function() f.selectTab(TAB.Nearby) end) end) end
      f.groupInfo:Hide()

    end

    -- FRIENDLY TARGET PAGE
    local target=panel(f); f.pages[TAB.Target]=target
    label(target,L("Friendly target buffing"),18,-16,"GameFontNormalLarge")

    label(target,"Target a friendly player to offer your selected buffs, then return to your normal queue.",18,-42,"GameFontDisableSmall",680)
    f.friendlyTarget=check(target,L("Enable friendly target buffing"),18,-76,function(s) setAndRefresh("friendlyTarget",s:GetChecked()==true); B:Options() end)
    addHelp(f.friendlyTarget,L("Friendly target buffing"),"This toggle inspects only the player you explicitly target. Nearby buffing is enabled separately and requires friendly nameplates. Target mode uses single-target versions. Grouped Paladin targets follow enabled blessing assignments; ungrouped targets use their independent target settings.")
    local nearby=panel(f); f.pages[TAB.Nearby]=nearby
    if B:ModuleOn("nearby") then
      label(nearby,"Nearby buffing & players",18,-16,"GameFontNormalLarge")
      button(nearby,"Open nearby window",506,-12,176,function() B:ShowNearbySetup() end)
      label(nearby,"Buff nearby players, invite someone new, or use the player list on its own.",18,-48,"GameFontDisableSmall",680)
      card(nearby,12,-76,698,88)
      f.nearbyEnable=check(nearby,"Enable nearby window",18,-92,function(c)
        if (c:GetChecked()==true)~=B.db.nearbyEnabled then B:ToggleNearby() end
        if B.nearbyIntro and B.nearbyIntro:IsShown() then c:SetChecked(B.db.nearbyEnabled==true) else B:Options() end
      end)
      f.nearbyAll=check(nearby,"Show all nearby players",364,-92,function(c) B:SetNearbyView(c:GetChecked()==true); B:Options() end)
      f.nearbyBuffing=check(nearby,"Offer nearby buffs",18,-128,function(c) setAndRefresh("nearbyBuffing",c:GetChecked()==true); B:Options() end)
      f.nearbyInvites=check(nearby,"Show invite / suggest buttons",364,-128,function(c) setAndRefresh("nearbyInvites",c:GetChecked()==true); B:Options() end)
      addHelp(f.nearbyEnable,"Nearby window","Requires friendly player nameplates (normally Shift+V). Tracks up to 40 observed players, with configurable visible rows and a scrollbar. Shift-left-click the minimap icon toggles the window. Stays open for invites during combat unless Keep open in combat is turned off.")
      addHelp(f.nearbyAll,"Show all nearby players","Keep observed players listed after buffing. Group members appear only while a buff is queued. Use the small people icon in the window header to switch views.")
      addHelp(f.nearbyBuffing,"Offer nearby buffs","The Target page decides which spells strangers are offered. Group members follow your Groups settings. Every cast requires a click or binding, out of combat. Disable to use the all-players view for invites only.")
      addHelp(f.nearbyInvites,"Invite / suggest","Small buttons beside player rows: + invites, > suggests an invite to your leader. Each requires your click. Already-grouped players and full groups have no invite button. Available in either view.")
      label(nearby,"Friendly player nameplates required. Five visible rows; scroll up to 40 players.",18,-176,"GameFontDisableSmall",680)
      line(nearby,-210)
      label(nearby,"Using the nearby window",18,-232,"GameFontNormalLarge")
      card(nearby,12,-264,336,118); card(nearby,364,-264,346,118)
      label(nearby,"Buffs first",24,-276,"GameFontNormal")
      label(nearby,"The Target page decides which spells strangers are offered. Party and raid members follow your Groups settings. Outdoor PvP protection still applies.",24,-304,"GameFontHighlightSmall",308)
      label(nearby,"Invite / suggest",376,-276,"GameFontNormal")
      label(nearby,"Buff candidates appear first. The left-side + button invites. A > button suggests an invitation to your leader. Each action requires your click.",376,-304,"GameFontHighlightSmall",316)
      card(nearby,12,-394,698,94)
      label(nearby,"Show all nearby players",24,-406,"GameFontNormal")
      label(nearby,"The all-players view keeps observed strangers listed after buffing. Group members appear only while an eligible group buff is queued.",24,-434,"GameFontHighlightSmall",660)
      label(nearby,"Five visible rows keep the window compact. Scroll over Nearby to browse players; use your buff binding after moving the pointer away.",18,-510,"GameFontHighlightSmall",660)
    end
    f.targetRefreshCard=card(target,12,-72,698,64)
    f.targetRefreshTitle=label(target,"Default target refresh",26,-86,T.fonts.Section); T.SectionTitle(f.targetRefreshTitle)
    -- 1.32: the sentence that used to sit under the title is in the slider's tooltip.
    f.targetDefaultSlider=compactSlider(target,30,1800,30,300,formatSeconds,function(_,value)
      B.db.targetSeconds=value; B:InvalidateAura("target"); B:RequestRefresh("target refresh default",0.08)
    end)
    f.targetNearbyOptions=button(target,"Include in Nearby",484,-100,202,function(s) B:ShowNearbyBuffOptions(s) end)
    addHelp(f.targetNearbyOptions,"Include in Nearby","Offer this spell in the Nearby window, even when Target is off. Party and raid members also follow your Groups settings.")
    f.targetDefaultSlider:SetScript("OnMouseUp",function() if not A.Combat() then B:Options() end end)
    f.targetDefaultSlider:SetPoint("TOPLEFT",26,-106)
    addHelp(f.targetDefaultSlider,"Target refresh timing","Refresh passing players earlier. Buffs under 2 minutes still wait until they wear off. Target mode may refresh much earlier than normal party/raid timing. BuffTap still caps the effective threshold at half of the aura's full duration, so a one-hour buff can be refreshed at 30 minutes but not earlier.")
    -- 1.32: the class blessings and the spell list each sit in a titled card, sized in B:Options for the class and mode.
    f.targetBlessCard=card(target,12,-146,698,200)
    f.targetBlessTitle=label(target,"Blessings by class",26,-160,T.fonts.Section); T.SectionTitle(f.targetBlessTitle)
    f.targetListCard=card(target,12,-152,698,428)
    f.targetBlessingPanel=CreateFrame("Frame",nil,target)
    f.targetBlessingPanel:SetPoint("TOPLEFT",12,-184); f.targetBlessingPanel:SetSize(698,188)
    f.targetClassAware=check(f.targetBlessingPanel,"Class-aware target blessings",6,0,function(c) setAndRefresh("targetClassBlessings",c:GetChecked()==true); B:Options() end)
    addHelp(f.targetClassAware,"Class-aware target blessings","Automatic follows enabled priorities and class suitability. Class choices apply to friendly targets; group assignments take precedence for group members. Disable to use unrestricted target priorities.")
    f.targetBlessingFallback=check(f.targetBlessingPanel,"Allow fallback to the next blessing",6,-128,function(c) setAndRefresh("targetBlessingFallback",c:GetChecked()==true); B:Options() end)
    addHelp(f.targetBlessingFallback,"Target blessing priorities","Checking a blessing enables it for that class list. All class choices use the default target refresh above. Automatic follows Buffs priorities and enabled spells. Uncheck fallback to offer only the first eligible choice. Known own blessings are maintained. While solo outdoors, Nearby can offer a missing blessing with unknown ownership; recent confirmed casts prevent repeated switching, but an initial replacement is possible. Direct Target and group rules stay unchanged.")
    f.targetBlessingPicks={}
    for i,class in ipairs(B.RecipientClasses) do
      local token=class; local x=((i-1)%3)*230; local y=-32-math.floor((i-1)/3)*32
      local crest=classCrest(f.targetBlessingPanel,token,18); crest:SetPoint("TOPLEFT",x+4,y-3)
      local classLabel=label(f.targetBlessingPanel,(LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[token]) or token:sub(1,1)..token:sub(2):lower(),x+27,y-7,"GameFontHighlightSmall",60)
      classLabel.crest=crest
      f.targetBlessingPicks[i]=blessingPick(f.targetBlessingPanel,x+89,y,136,function() return B.db.targetBlessingClasses[token] end,function(key) B.db.targetBlessingClasses[token]=key end,"target")
      local pick=f.targetBlessingPicks[i]; pick.classLabel=classLabel; pick.priorityClass=token; pick.priorityTarget=true
      pick.getOrder=function() return B.db.targetBlessingPriorities[token] end
      pick.setOrder=function(order) B.db.targetBlessingPriorities[token]=order end
      -- Picking from the menu repaints the order icons straight away.
      local baseUpdate=pick.Update
      pick.Update=function(self,...) baseUpdate(self,...); if B.DrawTargetBlessingStrip and f.targetBlessingPanel:IsShown() then B:DrawTargetBlessingStrip(self,token) end end
    end
    f.targetBlessingInstruction=label(f.targetBlessingPanel,"",6,-160,"GameFontDisableSmall",686)
    f.targetHeaders=CreateFrame("Frame",nil,target); f.targetHeaders:SetPoint("TOPLEFT",4,-146); f.targetHeaders:SetSize(698,62)
    local header=f.targetHeaders
    -- 1.32.1: no full-width rule above the title; the section title draws its own icon and rule.
    header.title=label(header,"Spell availability & refresh timing",26,-20,T.fonts.Section); T.SectionTitle(header.title)
    header:EnableMouse(true)
    addHelp(header,"Spell availability & refresh timing","Target offers a spell to your friendly target. Nearby offers it in the Nearby window. Refresh timing applies to that spell across recipient classes. Custom priorities choose the order; this section does not add another blessing assignment. Leaving custom timing off uses the default target refresh above.")
    header.help=label(header,"Choose allowed spells and optional refresh overrides for friendly targets.",26,-40,"GameFontDisableSmall",660)
    -- Columns sit 14 px right of the row positions below. The two switches are centered under their headings.
    header.target=label(header,"Target",13,-44,"GameFontDisableSmall",62); header.target:SetJustifyH("CENTER"); header.target:SetWordWrap(false)
    header.nearby=label(header,"Nearby",75,-44,"GameFontDisableSmall",62); header.nearby:SetJustifyH("CENTER"); header.nearby:SetWordWrap(false)
    header.buff=label(header,"Buff",182,-44,"GameFontDisableSmall",170)
    header.override=label(header,L("Override"),350,-44,"GameFontDisableSmall",84); header.override:SetJustifyH("CENTER"); header.override:SetWordWrap(false)
    label(header,L("Refresh when remaining"),440,-44,"GameFontDisableSmall",168):SetWordWrap(false)
    header.priority=label(header,L("Priority"),610,-44,"GameFontDisableSmall",78); header.priority:SetJustifyH("CENTER"); header.priority:SetWordWrap(false)
    local targetScroll=CreateFrame("ScrollFrame",nil,target,"UIPanelScrollFrameTemplate"); T.SmoothWheel(targetScroll,40)
    targetScroll:SetPoint("TOPLEFT",18,-208); targetScroll:SetPoint("BOTTOMLEFT",18,54); targetScroll:SetWidth(678)
    local targetChild=CreateFrame("Frame",nil,targetScroll); targetChild:SetSize(678,1); targetScroll:SetScrollChild(targetChild)
    f.targetChild=targetChild; f.targetRows={}; f.targetScroll=targetScroll
    local resetTarget; resetTarget=button(target,L("Reset target settings"),0,0,132,function()
      if not A.Combat() then
        B.db.friendlyTarget=false; B.db.targetSeconds=300; B.db.targetBuffs={}; B.db.targetBuffSeconds={}; B.db.targetClasses={}; B.db.nearbyBuffs={}; B.db.targetClassBlessings=true; B.db.targetBlessingFallback=true; B.db.targetBlessingClasses={}; B.db.targetBlessingPriorities={}; B.db.targetPriorities={}; B.db.targetBuffSecondsOff={}
        B:InitDB(); B:InvalidateAura("target"); B:RequestRefresh("reset target settings",0); B:Options()
      end
    end)
    T.Confirm(resetTarget)
    T.Variant(resetTarget,"danger"); resetTarget:ClearAllPoints(); resetTarget:SetPoint("BOTTOMRIGHT",-8,14); f.targetReset=resetTarget

    -- CONSUMABLES PAGE
    local consumePanel=panel(f); f.pages[TAB.Consumables]=consumePanel
    -- Supplies has its own sidebar page (1.24.4); its body is built there.
    local supplyPanel=panel(f); f.pages[TAB.Supplies]=supplyPanel
    if self:ModuleOn("supplies") then
      self:BuildSupplyOptions(supplyPanel)
    end
    f.pages[TAB.Situational]=panel(f)
    f.pages[TAB.Features]=panel(f)
    f.pages[TAB.GroupCheck]=panel(f)
    if self:ModuleOn("groupcheck") then self:BuildCheckSettings(f,f.pages[TAB.GroupCheck]) end
    if self:ModuleOn("consumables") then
      local consume=CreateFrame("Frame",nil,consumePanel); consume:SetPoint("TOPLEFT",0,-36); consume:SetPoint("BOTTOMRIGHT",0,0)
      f.consumableBody=consume
      local consumePage=consume; consume=CreateFrame("Frame",nil,consumePage); consume:SetPoint("TOPLEFT",0,-60); consume:SetPoint("BOTTOMRIGHT",0,0)
      label(consume,L("Consumables"),18,-16,"GameFontNormalLarge")
      label(consume,"Choose food, a flask, elixirs and an optional utility consumable.",18,-42,"GameFontDisableSmall",680)
      f.consumablesEnable=check(consume,"Enable consumable reminders",18,-72,function(c)
        if not A.Combat() then B:EditorSettings("consumables").consumablesEnabled=c:GetChecked()==true; if B.InvalidateConsumables then B:InvalidateConsumables() end; B:RequestRefresh("consumables master",0); B:Options() end
      end)
      f.consumeBuild=label(consume,"Data: -",410,-77,"GameFontDisableSmall",260)
      f.consumableHideEmpty=check(consume,L("Hide when out of stock"),196,-58,function(c) if not A.Combat() then B:SetEditorPreference("consumableHideEmpty",c:GetChecked()==true); B:RequestRefresh("consumable hide empty",0) end end)
      addHelp(f.consumableHideEmpty,"Hide when out of stock","Click reminders: hide an icon while you carry none of its item. Off (default): the icon stays, greyed with a 0, so you remember to restock.")
      f.consumableRestPause=check(consume,L("Pause while resting"),18,-58,function(c) if not A.Combat() then B:SetEditorPreference("consumablesPauseResting",c:GetChecked()==true); B:RequestRefresh("consumable resting pause",0) end end)
      -- Tiles sit behind the two rules and the footer, anchored to the controls so page shifts keep them aligned.
      local function tileBehind(control,dx,dy,w,h) local t=T.Card(consume,0,0,w,h); t:ClearAllPoints(); t:SetPoint("TOPLEFT",control,"TOPLEFT",dx,dy); return t end
      f.consumeTiles={rules=tileBehind(f.consumableRestPause,-6,6,692,36)}
      f.hoverChoiceLink=button(consume,L("Hover choices"),566,-58,116,function() if B.OpenSettingsDestination then B:OpenSettingsDestination("helpers.quick") end end); f.hoverChoiceLink:SetHeight(22)
      addHelp(f.hoverChoiceLink,"Hover choices","Open Conveniences to enable choosing consumables from their reminder icons.")
      addRestingHelp(f.consumableRestPause,"Pause while resting","Pauses consumable reminders in cities and inns for this setup. Ordinary buffs and weapons have separate resting choices.")
      f.consumeRule=line(consume,-108)
      f.consumableRows={}
      local visibleFamilies={}
      for _,family in ipairs(B.ConsumableFamilies or {}) do if not family.hidden then visibleFamilies[#visibleFamilies+1]=family end end
      B.ConsumableVisibleFamilies=visibleFamilies
      for index,family in ipairs(visibleFamilies) do
        local row=CreateFrame("Frame",nil,consume,"BackdropTemplate")
        row:SetSize(692,112); row:SetPoint("TOPLEFT",12,-120-(index-1)*116)
        row:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"}); row:SetBackdropColor(unpack(T.card)); T.Row(row,8)
        row.family=family
        row.enable=check(row,"",8,-8,function(c)
          local fam=c:GetParent().family
          if fam and not A.Combat() then
            B:EditorSettings("consumables").consumableFamilies[fam.key]=c:GetChecked()==true
            if B.InvalidateConsumables then B:InvalidateConsumables() end
            B:RequestRefresh("consumable family",0); B:Options()
          end
        end)
        row.icon=row:CreateTexture(nil,"ARTWORK"); row.icon:SetSize(30,30); row.icon:SetPoint("TOPLEFT",42,-8); row.icon:SetTexture(134400)
        row.name=label(row,family.name,82,-8,"GameFontHighlight",210); row.name:SetWordWrap(false)
        row.auto=flatButton(row,L("Keybind"),300,-4,62,function() if B:SetConsumableMode(family,"auto") then B:Options() end end)
        row.manual=flatButton(row,L("Click"),366,-4,68,function() if B:SetConsumableMode(family,"manual") then B:Options() end end)
        row.auto:SetHeight(T.ControlHeight); row.manual:SetHeight(T.ControlHeight)
        addHelp(row.auto,"Keybind","Your BuffTap key or click uses this, like your buffs."); addHelp(row.manual,"Click","A small icon appears under the reminder. Click it yourself; your BuffTap key leaves it alone.")
        row.choice=label(row,"Best available",82,-38,"GameFontHighlightSmall",490)
        -- Shown only when a non-default Auto order is saved and Auto (not a chosen item) is in effect.
        row.orderNote=label(row,"",82,-80,"GameFontDisableSmall",260)
        row.prev=button(row,L("Choose"),592,-4,86,function(btn) B:ChooseConsumable(btn:GetParent().family,btn,B:EditorContext("consumables")) end)
        row.inventory=label(row,"",82,-45,"GameFontHighlightSmall",150) -- status sits under the item line
        row.refreshLabel=label(row,family.protectPresent and (family.key=="utility" and "Preserve active utility; remind after expiry" or "Preserve active elixirs; remind after expiry") or "Refresh before expiry",82,-64,"GameFontDisableSmall",family.protectPresent and 480 or 186)
        addHelp(row.enable,"Maintain this consumable buff","Enable this family to monitor its selected effects. Keybind offers items on your normal binding; Click uses separate click-only icons. Enable consumable reminders above too. Preferences stay saved when supplies run out.")
        row.threshold=compactSlider(row,30,1800,30,270,formatSeconds,function(slider,value)
          local fam=slider:GetParent().family
          if fam then B:SetSituationValue(B:EditorContext("consumables"),"consumables","consumableSeconds",value,fam.key); B:InvalidateAura("player"); B:RequestRefresh("consumable threshold",0.08) end
        end)
        row.threshold:SetPoint("TOPLEFT",276,-60)
        if family.multi then
          -- Ticked items: a row of icons (hover for the name and stock).
          row.strip={}
          for j=1,12 do
            local b=CreateFrame("Frame",nil,row); b:SetSize(18,18); b:SetPoint("TOPLEFT",82+(j-1)*21,-86); b:EnableMouse(true)
            b.tex=b:CreateTexture(nil,"ARTWORK"); b.tex:SetAllPoints(); b:Hide()
            b:SetScript("OnEnter",function(s) if s.title then T.Tooltip(s,s.title,s.body) end end)
            b:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
            row.strip[j]=b
          end
          row.more=label(row,"",82+12*21,-88,"GameFontDisableSmall",40)
        end
        f.consumableRows[index]=row
      end
      local consumeFooterY=-120-(#visibleFamilies)*116+8
      -- 1.32: every row always shows what matters (on/off, the item, Keybind or Click, stock, Choose).
      -- Where, refresh timing, auto order, the resting pause and hover choices all show on each row.
      f.layoutConsumables=function()
        for _,control in ipairs({f.consumableRestPause,f.consumableHideEmpty,f.hoverChoiceLink,f.consumeTiles and f.consumeTiles.rules}) do if control then control:Show() end end
        if f.consumeRule then f.consumeRule:Hide() end
        local legacy=self.SituationLegacy and self:SituationLegacy("consumables")
        local y=legacy and -88 or -98
        for _,row in ipairs(f.consumableRows) do
          local h=(row.family and row.family.multi) and (legacy and 106 or 112) or (legacy and 84 or 88)
          row:SetHeight(h); row:ClearAllPoints(); row:SetPoint("TOPLEFT",12,y)
          row.choice:SetWordWrap(false); row.orderNote:ClearAllPoints(); row.orderNote:SetPoint("TOPLEFT",240,-45); row.orderNote:SetWidth(210); row.orderNote:SetWordWrap(false)
          for _,control in ipairs({row.refreshLabel,row.threshold,row.threshold and row.threshold.valueText,row.orderNote}) do
            if control then control:SetShown(not (row.family.protectPresent and (control==row.threshold or control==row.threshold.valueText))) end
          end
          if row.strip then
            for j,b in ipairs(row.strip) do b:ClearAllPoints(); b:SetPoint("TOPLEFT",82+(j-1)*21,-86) end
            if row.more then row.more:ClearAllPoints(); row.more:SetPoint("TOPLEFT",82+12*21,-88) end
          end
          y=y-h-(legacy and 4 or 6)
        end
        if f.consumeRetry then f.consumeRetry:ClearAllPoints(); f.consumeRetry:SetPoint("TOPLEFT",550,y-(legacy and 8 or 6)) end
        if f.placePointer then
          f.placePointer:ClearAllPoints(); f.placePointer:SetPoint("TOPLEFT",12,y-47); f.placePointerButton:ClearAllPoints(); f.placePointerButton:SetPoint("TOPLEFT",550,y-40)
        end
        if f.consumePauseStatus then f.consumePauseStatus:ClearAllPoints(); f.consumePauseStatus:SetPoint("TOPLEFT",12,y-(legacy and 15 or 13)) end
      end

          f.consumeRetry=button(consume,L("Retry reminders"),550,consumeFooterY-20,154,function() B:RetryConsumableReminders(); B:Options() end)
      addHelp(f.consumeRetry,L("Retry reminders"),L("Restarts item loading and consumable reminders paused after an effect was not detected. It does not bring back dismissed reminders; use Restore reminders on the Conveniences page for those. Changed item effects remain blocked. If reminders stay blocked, run Full check-up on the Diagnostics page."))
      f.consumePauseStatus=label(consume,"",12,consumeFooterY-27,"GameFontHighlightSmall",510)
      -- Rules for certain places live on Situational; this line only points there and changes no setting.
      if self:ModuleOn("situational") then
        f.placePointer=label(consume,L("Want a potion only in certain places? Set it up in Situational."),12,consumeFooterY-61,"GameFontDisableSmall",520)
        f.placePointerButton=button(consume,L("Open Situational"),550,consumeFooterY-54,154,function() B:LinkNavigate(function() B:ShowPlaceOptions() end) end)
      end
      f.layoutConsumables()

      self:BuildContextControls(consumePage,"consumables",{label=label,flatButton=flatButton,button=button,addHelp=addHelp,check=check,selector=selector})
    end

    f.selectConsumableView=function() if f.consumableBody then f.consumableBody:Show() end; if f.supplyBody then f.supplyBody:Show() end end
    f.selectConsumableView()
    -- Keep the stable tab index for deep links without creating disabled controls.
    if not B:ModuleOn("camping") then
      f.pages[TAB.Camping]=panel(f)
    else
    local camping=panel(f); f.pages[TAB.Camping]=camping; f.campingPage=camping; f.campingTab=TAB.Camping
    local function campChange(key,value)
      if A.Combat() then return end
      B.db[key]=value; B:NormalizeCamping(); B:UpdateCamping(); B:UpdateCampingOptions(); B:UpdateOptionsPreviews()
    end
    label(camping,"Camping & sleeping bag",18,-16,"GameFontNormalLarge")
    label(camping,"Independent camp and experience reminders. Your regular buff binding stays unchanged.",18,-42,"GameFontDisableSmall",660)
    button(camping,"Open camp tray",520,-12,162,function() B:ToggleCampTray() end)
    card(camping,12,-64,698,46)
    f.campingStatus=label(camping,"",28,-75,"GameFontHighlightSmall",318)
    f.sleepingStatus=label(camping,"",364,-75,"GameFontHighlightSmall",318)
    card(camping,12,-116,698,98); card(camping,12,-232,698,110); card(camping,12,-350,698,126)
    f.campingEnable=check(camping,"Separate camp reminder",18,-122,function(c) campChange("campReminder",c:GetChecked()==true) end)
    f.campingSound=check(camping,"Sound",18,-182,function(c) campChange("campSound",c:GetChecked()==true) end)
    f.campingAnywhere=check(camping,"Warn away from camp",364,-122,function(c) campChange("campAnywhere",c:GetChecked()==true) end)
    addHelp(f.campingAnywhere,"Warn away from camp","Warn outdoors about missing or incomplete benefits even with no camp nearby. An active sleeping bag XP buff nearing expiry warns regardless of camp proximity.")
    f.campingTrack=check(camping,"Camp benefits",18,-152,function(c) campChange("campTrackBenefits",c:GetChecked()==true) end)
    f.sleepingTrack=check(camping,"Sleeping bag XP",364,-152,function(c) campChange("campTrackBag",c:GetChecked()==true) end)
    addHelp(f.sleepingTrack,"Sleeping bag XP","Tracks all three Well-Rested stacks and their remaining duration. Food reminders remain under Consumables.")
    f.campingWarning=selector(camping,"",364,-181,318,function() return {{key=60,name="Warn: 1 minute"},{key=300,name="Warn: 5 minutes"},{key=600,name="Warn: 10 minutes"}} end,function(v) campChange("campWarning",v) end)
    line(camping,-224)
    label(camping,"Camp reminder appearance",18,-238,"GameFontNormalLarge")
    label(camping,"Size",18,-275,"GameFontHighlightSmall")
    f.campingSize=compactSlider(camping,24,96,4,160,function(v) return tostring(v).." px" end,function(_,v) campChange("campSize",v) end); f.campingSize:SetPoint("TOPLEFT",110,-274)
    label(camping,"Opacity",364,-275,"GameFontHighlightSmall")
    f.campingOpacity=compactSlider(camping,25,100,5,160,function(v) return tostring(v).."%" end,function(_,v) campChange("campOpacity",v/100) end); f.campingOpacity:SetPoint("TOPLEFT",456,-274)
    f.campingEffect=selector(camping,"",18,-310,240,function() return {{key="none",name="Effect: None"},{key="soft",name="Effect: Soft glow"},{key="pulse",name="Effect: Pulse"},{key="pixel",name="Effect: Pixel border"},{key="autocast",name="Effect: Sparkles"},{key="proc",name="Effect: Spell glow"},{key="shine",name="Effect: Shine"},{key="ripple",name="Effect: Ripple"},{key="bounce",name="Effect: Bounce"},{key="orbit",name="Effect: Orbit"}} end,function(v) campChange("campEffectStyle",v) end)
    f.campingColor=selector(camping,"",274,-310,196,function() return {{key="gold",name="Colour: Gold"},{key="cyan",name="Colour: Cyan"},{key="green",name="Colour: Green"},{key="red",name="Colour: Red"},{key="white",name="Colour: White"}} end,function(v) campChange("campEffectColor",v) end)
    f.campingSpeed=selector(camping,"",486,-310,196,function() return {{key="slow",name="Speed: Slow"},{key="normal",name="Speed: Normal"},{key="fast",name="Speed: Fast"}} end,function(v) campChange("campEffectSpeed",v) end)
    addHelp(f.campingColor,"Effect color","Changes only the camp reminder effect, not the regular buff icon.")
    addHelp(f.campingSpeed,"Effect speed","Changes only the camp reminder animation speed.")
    label(camping,"Reminder text",18,-350,"GameFontNormal")
    f.campingCountdown=check(camping,"Show countdown",18,-374,function(v) campChange("campShowCountdown",v:GetChecked()==true) end)
    f.campingStacks=check(camping,"Show sleeping bag stacks",364,-374,function(v) campChange("campShowStacks",v:GetChecked()==true) end)
    f.campingTextFont=selector(camping,"",18,-412,176,function() return B:ReminderFonts(B.db.campTextFont) end,function(v) campChange("campTextFont",v) end)
    f.campingTextSize=selector(camping,"",206,-412,96,function() return B:TextSizeChoices() end,function(v) campChange("campTextSize",v) end,"scroll")
    f.campingTextColor=selector(camping,"",314,-412,176,function() return B:ReminderColors(true) end,function(v) campChange("campTextColor",v) end)
    f.campingTextOutline=selector(camping,"",502,-412,180,function() return B:TextOutlineChoices() end,function(v) campChange("campTextOutline",v) end)
    addHelp(f.campingTextFont,"Label font","Changes only the camp reminder text.")
    addHelp(f.campingTextSize,"Text size","Game size restores the original game font size.")
    addHelp(f.campingTextOutline,"Text outline","Choose an outline to keep text readable against the game world.")
    label(camping,"Text spacing",18,-456,"GameFontHighlightSmall")
    f.campingTextGap=compactSlider(camping,0,20,1,170,function(v) return tostring(v).." px" end,function(_,v) campChange("campTextGap",v) end); f.campingTextGap:SetPoint("TOPLEFT",110,-452)
    button(camping,"Preview / move",18,-492,176,function() B:PreviewCampReminder() end)
    button(camping,"Center",210,-492,98,function() B.db.campX=0; B.db.campY=0; B:PreviewCampReminder() end)
    T.Confirm(button(camping,"Reset camp look",324,-492,170,function()
      if A.Combat() then return end
      B.db.campSize=40; B.db.campOpacity=1; B:ResetReminderPosition("camp"); B.db.campEffectStyle="soft"; B.db.campEffectColor="gold"; B.db.campEffectSpeed="normal"; B.db.campTextFont="default"; B.db.campTextSize=0; B.db.campTextColor="white"; B.db.campTextOutline="outline"; B.db.campTextGap=4; B.db.campShowCountdown=true; B.db.campShowStacks=true; B:PreviewCampReminder(); B:UpdateCampingOptions()
    end))
    label(camping,"Preview lasts 12 seconds. Drag the camp icon to position it.",18,-532,"GameFontDisableSmall",660)
    f.campingPause=label(camping,"",18,-562,"GameFontHighlightSmall",470)
    f.campingResume=button(camping,"Resume reminder",510,-492,172,function() if A.Combat() then return end; B.campSnoozeSession=nil; B.campSnoozeUntil=nil; B:UpdateCamping(); B:UpdateCampingOptions() end)
    label(camping,"Right-click the camp icon to snooze. Camp items and the sleeping bag are used from the setup tray; food stays under Consumables.",18,-588,"GameFontDisableSmall",660)

    end

    -- APPEARANCE PAGE
    local app=panel(f); f.pages[TAB.Appearance]=app
    card(app,12,-10,698,88); card(app,12,-118,698,286); card(app,12,-414,698,128); card(app,12,-552,698,62)
    label(app,L("Binding"),18,-16,"GameFontNormalLarge")
    f.bindingText=label(app,"Current: -",18,-46,"GameFontHighlight",280)
    button(app,L("Set binding"),310,-42,116,function() B:CaptureBinding() end)
    f.clearBindingButton=T.Confirm(button(app,L("Clear"),436,-42,82,function() if not A.Combat() then B.db.keys={}; B.appearance=nil; B:RequestRefresh("clear binding",0); B:Options() end end))
    label(app,"The override binding is active only while BuffTap has a valid buff action ready.",18,-73,"GameFontDisableSmall",650)
    line(app,-105)
    label(app,L("Reminder appearance"),18,-126,"GameFontNormalLarge")
    f.showReminderCheck=check(app,L("Show reminder button"),440,-122,function(s) setAndRefresh("showReminder",s:GetChecked()==true) end)
    addHelp(f.showReminderCheck,L("Show reminder button"),L("Hide the button and its labels while keeping your binding and optional sounds active. Hidden reminders cannot be clicked or right-clicked. Manual-only reminders need a visible display. Preview remains available."))
    label(app,L("Size"),18,-160,"GameFontHighlight"); f.sizeEdit=editbox(app,62,-156,58,true); label(app,"px",126,-160,"GameFontDisableSmall")
    label(app,L("Opacity"),176,-160,"GameFontHighlight"); f.opacityEdit=editbox(app,238,-156,58,true); label(app,"%",300,-160,"GameFontDisableSmall")
    label(app,"X",326,-160,"GameFontHighlight"); f.xEdit=editbox(app,344,-156,64,false)
    label(app,"Y",430,-160,"GameFontHighlight"); f.yEdit=editbox(app,448,-156,64,false)
    button(app,L("Apply"),540,-156,72,function()
      if A.Combat() then return end
      local size,opacity,x,y=tonumber(f.sizeEdit:GetText()),tonumber(f.opacityEdit:GetText()),tonumber(f.xEdit:GetText()),tonumber(f.yEdit:GetText())
      if size then B.db.size=size end; if opacity then B.db.opacity=math.max(0,math.min(100,opacity))/100 end
      if A.Number(x) then B.db[B:CardsOn() and "cardX" or "x"]=x end
      if A.Number(y) then B.db[B:CardsOn() and "cardY" or "y"]=y end
      for _,e in ipairs({f.sizeEdit,f.opacityEdit,f.xEdit,f.yEdit}) do e.unsaved=nil; e:ClearFocus() end
      B:InitDB(); B.appearance=nil; B:RequestRefresh("appearance",0); B:Options()
    end)
    f.soundCheck=check(app,L("Enable reminder sound"),18,-510,function(s) setAndRefresh("sound",s:GetChecked()==true) end)
    f.effectButton=selector(app,"",18,-200,240,function() return {{key="none",name="Effect: None"},{key="soft",name="Effect: Soft glow"},{key="pulse",name="Effect: Pulse"},{key="pixel",name="Effect: Pixel border"},{key="autocast",name="Effect: Sparkles"},{key="proc",name="Effect: Spell glow"},{key="shine",name="Effect: Shine"},{key="ripple",name="Effect: Ripple"},{key="bounce",name="Effect: Bounce"},{key="orbit",name="Effect: Orbit"}} end,function(v) setAndRefresh("effectStyle",v) end)
    f.effectColorButton=selector(app,"",274,-200,196,function() return {{key="gold",name="Colour: Gold"},{key="cyan",name="Colour: Cyan"},{key="green",name="Colour: Green"},{key="red",name="Colour: Red"},{key="white",name="Colour: White"}} end,function(v) setAndRefresh("effectColor",v) end)
    f.effectSpeedButton=selector(app,"",486,-200,196,function() return {{key="slow",name="Speed: Slow"},{key="normal",name="Speed: Normal"},{key="fast",name="Speed: Fast"}} end,function(v) setAndRefresh("effectSpeed",v) end)
    addHelp(f.effectButton,"Icon effect","Choose a border or glow. Effects stop when the reminder is hidden. Unsupported effects use a soft glow.")
    addHelp(f.effectColorButton,"Effect color","Changes the icon effect color.")
    addHelp(f.effectSpeedButton,"Effect speed","Changes the animation speed.")
    f.effectUrgency=check(app,L("Urgency colour"),18,-600,function(c) setAndRefresh("effectUrgency",c:GetChecked()==true) end)
    addHelp(f.effectUrgency,"Urgency colour","The effect turns amber in the last half of the refresh window and red once the buff is gone.")
    f.effectOnce=check(app,L("Flash once, then settle"),18,-630,function(c) setAndRefresh("effectOnce",c:GetChecked()==true) end)
    addHelp(f.effectOnce,"Flash once, then settle","Plays the effect for a few seconds when a reminder appears, then keeps a calm glow. Good if constant motion is distracting.")
    f.buffNameCheck=check(app,L("Show buff name"),18,-236,function(s) setAndRefresh("showBuffName",s:GetChecked()==true) end)
    f.targetNameCheck=check(app,L("Show buff recipient"),364,-236,function(s) setAndRefresh("showTargetName",s:GetChecked()==true) end)
    addHelp(f.targetNameCheck,"Buff recipient","Shows the name of whoever BuffTap is about to buff, including you when the current action is a self buff.")
    f.timerCheck=check(app,L("Remaining time"),18,-266,function(s) setAndRefresh("showTimer",s:GetChecked()==true) end)
    f.groupBadgeCheck=check(app,L("Group count"),364,-266,function(s) setAndRefresh("showGroupBadge",s:GetChecked()==true) end)
    addHelp(f.timerCheck,L("Remaining time"),"Shows a small countdown only when the selected buff is already inside its rebuff window.")
    addHelp(f.groupBadgeCheck,L("Group count"),"Shows how many players need the buff when BuffTap selects a group-version spell.")
    button(app,L("Move icon"),18,-366,108,function() B:MoveAnchor() end)
    button(app,L("Center"),136,-366,90,function() if not A.Combat() then B.db.x=0; B.db.y=-180; B.appearance=nil; B:RequestRefresh("center icon",0); B:Options() end end)
    f.resetLookButton=button(app,L("Reset look"),236,-366,100,function()
      if not A.Combat() then
        B.db.iconStyle="classic"; B.db.labelPosition="split"; B.db.showSwipe=false; B.db.showOutOfRange=false; B.db.buffQueue=false
        B.db.effectUrgency=false; B.db.effectOnce=false
      end
      if not A.Combat() then B.db.manualConsumableSize=22; B.db.manualConsumablesDetached=false; B.db.manualConsumablesX=0; B.db.manualConsumablesY=0 end
      if not A.Combat() then B.db.reminderOnTop=false; B.db.showReminder=true; B.db.size=64; B.db.opacity=1; B:ResetReminderPosition("buff"); B.db.glow=true; B.db.pulse=false; B.db.effectStyle=nil; B.db.effectColor="gold"; B.db.effectSpeed="normal"; B.db.showBuffName=false; B.db.showTargetName=true; B.db.showTimer=false; B.db.showGroupBadge=true; B.db.labelFont="default"; B.db.labelColor="default"; B.db.labelSize=0; B.db.labelOutline=B:GameTextOutline(); B.db.labelGap=5; B.appearance=nil; B:RequestRefresh("reset look",0); B:Options() end
    end)
    T.Confirm(f.resetLookButton)
    local function textChange(key,value)
      setAndRefresh(key,value)
      if B.appearancePreview and B.appearancePreview:IsShown() then B:PreviewAppearance() end
    end
    f.fontButton=selector(app,"",18,-298,176,function() return B:ReminderFonts() end,function(v) textChange("labelFont",v) end)
    f.labelSizeButton=selector(app,"",206,-298,96,function() return B:TextSizeChoices() end,function(v) textChange("labelSize",v) end,"scroll")
    f.colorButton=selector(app,"",314,-298,176,function() return B:ReminderColors() end,function(v) textChange("labelColor",v) end)
    f.labelOutlineButton=selector(app,"",502,-298,180,function() return B:TextOutlineChoices() end,function(v) textChange("labelOutline",v) end)
    label(app,"Text spacing",18,-337,"GameFontHighlightSmall")
    f.labelGap=compactSlider(app,0,20,1,170,function(v) return tostring(v).." px" end,function(_,v) textChange("labelGap",v) end); f.labelGap:SetPoint("TOPLEFT",110,-333)
    addHelp(f.labelSizeButton,"Text size","Game size restores the original game font size.")
    addHelp(f.labelOutlineButton,"Text outline","Choose an outline to keep text readable against the game world.")
    addHelp(f.fontButton,L("Label font"),L("Choose a built-in game font for reminder labels. Settings text stays unchanged."))
    addHelp(f.colorButton,L("Label color"),L("Choose the color of reminder labels. White + gold count keeps the group count gold."))
    button(app,L("How to buff"),536,-366,146,function() B:ShowWelcome(true) end)
    button(app,L("Preview appearance"),348,-366,150,function() B:PreviewAppearance() end)
    line(app,-406)
    label(app,L("Sounds"),18,-420,"GameFontNormal")
    local function soundControl(kind,y)
      label(app,kind=="supply" and L("Supply sound") or kind=="camp" and L("Camp sound") or kind=="social" and L("Friend sound") or kind=="cleanse" and L("Cleanse sound") or L("Reminder sound"),18,y-5,"GameFontHighlightSmall",112)
      local key=kind=="supply" and "supplySound" or kind=="camp" and "campAlertSound" or kind=="social" and "socialSound" or kind=="cleanse" and "cleanseSound" or "reminderSound"
      local choice=selector(app,"",138,y,180,function() return B:SoundChoices() end,function(value) B.db[key]=value end,true)
      button(app,L("Preview"),326,y,90,function() if not B:PlayAlert(kind,true) then B.Print(L("Sound preview unavailable.")) end end)
      addHelp(choice,L("Sound"),L("Open the list to choose a sound.").."\n"..L("Game sounds and installed SharedMedia sounds are available. Search or scroll the list; Preview ignores the alert toggle. Missing media uses the default sound without forgetting your choice."))
      return choice
    end
    f.reminderSoundButton=soundControl("reminder",-440)
    if self:ModuleOn("supplies") then f.supplySoundButton=soundControl("supply",-474) end
    if B:ModuleOn("camping") then f.campSoundButton=soundControl("camp",-508) end
    if B:ModuleOn("nearby") then f.socialSoundButton=soundControl("social",-542) end
    if self:ModuleOn("cleanse") then f.cleanseSoundButton=soundControl("cleanse",-576) end
    label(app,L("Audio channel"),436,-445,"GameFontHighlightSmall",116)
    f.channelButton=selector(app,"",550,-440,132,function() return {{key="Master",name="Master"},{key="SFX",name="Sound effects"}} end,function(value) B.db.soundChannel=value end)
    addHelp(f.channelButton,L("Audio channel"),L("Choose a sound and preview it. Master follows master volume; Sound effects follows effects volume."))
    label(app,L("Minimum interval"),436,-479,"GameFontHighlightSmall",116)
    f.soundInterval=compactSlider(app,5,60,5,80,formatSeconds,function(_,value) setAndRefresh("soundInterval",value) end)
    f.soundInterval:SetPoint("TOPLEFT",550,-478)
    label(app,L("Quick access"),200,-558,"GameFontNormal")
    f.minimapCheck=check(app,L("Minimap button"),200,-582,function(s) if A.Combat() then return end; B.db.minimap.hide=not s:GetChecked(); B:SyncBroker() end)
    f.brokerCheck=check(app,L("Broker display"),440,-582,function(s) if A.Combat() then return end; B.db.brokerEnabled=s:GetChecked()==true; B:SyncBroker(); B:Options() end)
    addHelp(f.brokerCheck,L("Broker display"),L("Requires a broker bar addon. Shows the next reminder, not a total missing-buff count. Disable takes effect after reloading the UI."))
    f.resetAllButton=button(app,L("Reset all settings"),18,-572,156,function() if not A.Combat() then f.resetConfirm:Show() end end); T.Variant(f.resetAllButton,"danger")
    f.resetConfirm=CreateFrame("Frame",nil,app,"BackdropTemplate"); f.resetConfirm:SetSize(480,144); f.resetConfirm:SetPoint("CENTER",app,"CENTER")
    f.resetConfirm:EnableMouse(true)
    T.Popup(f.resetConfirm,app)
    f.resetConfirm:EnableKeyboard(true)
    if not A.Combat() then f.resetConfirm:SetPropagateKeyboardInput(true) end
    f.resetConfirm:SetScript("OnKeyDown",function(frame,key)
      if A.Combat() then return end
      frame:SetPropagateKeyboardInput(key~="ESCAPE")
      if key=="ESCAPE" then frame:Hide() end
    end)
    f.resetConfirm:SetScript("OnShow",function(frame) if not A.Combat() then frame:SetPropagateKeyboardInput(true) end end)
    f.resetConfirm:SetFrameLevel(app:GetFrameLevel()+10)
    f.resetConfirm:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    f.resetConfirm:SetBackdropColor(0.08,0.04,0.04,1); f.resetConfirm:SetBackdropBorderColor(0.65,0.4,0.2,1)
    label(f.resetConfirm,L("Reset all settings? This removes your saved preferences and assignments."),18,-20,"GameFontHighlight",444)
    f.cancelResetButton=button(f.resetConfirm,L("Cancel"),208,-102,102,function() f.resetConfirm:Hide() end)
    f.confirmResetButton=button(f.resetConfirm,L("Confirm reset"),322,-102,140,function()
      if not A.Combat() then f.resetConfirm:Hide(); B:ResetEverything(); B:RequestRefresh("reset settings",0); B:Options() end
    end)
    T.Variant(f.confirmResetButton,"danger")
    f.resetConfirm:Hide()

    local profiles=panel(f); f.pages[TAB.Profiles]=profiles
    self:BuildProfileOptions(profiles,{label=label,button=button,check=check,selector=selector})

    -- BLACKLIST PAGE: players and guilds BuffTap never offers buffs or invites to.
    local black=panel(f); f.pages[TAB.Blacklist]=black
    f.pages[TAB.Cleanse]=panel(f)
    label(black,L("Blacklist"),18,-16,"GameFontNormalLarge")
    label(black,"BuffTap never offers buffs or invites to these players or guilds. Your own group is not affected.",18,-42,"GameFontDisableSmall",680)
    card(black,12,-74,692,122); noTile(black,22,-106,672,36); noTile(black,22,-148,672,36)
    T.SectionTitle(label(black,L("Add to blacklist"),28,-88,T.fonts.Section))
    f.blackInput=editbox(black,39,-111,270,false); f.blackInput:SetMaxLetters(64)
    local function addTyped(kind) if B:SetBlocked(kind,f.blackInput:GetText(),true) then f.blackInput:SetText(""); f.blackInput:ClearFocus() end end
    f.blackInput:SetScript("OnEnterPressed",function() addTyped("player") end)
    f.blackInput:SetScript("OnEscapePressed",function(s) s:ClearFocus() end)
    local addPlayer=button(black,L("Add player"),318,-111,176,function() addTyped("player") end)
    addHelp(addPlayer,"Add player","Type a character's first name. Capitals do not matter.")
    local addGuild=button(black,L("Add guild"),502,-111,180,function() addTyped("guild") end)
    addHelp(addGuild,"Add guild","Type the guild name exactly as the game shows it, including spaces, accents and special characters. Capitals do not matter. Block target's guild copies the name for you.")
    f.blackTargetLabel=label(black,"",36,-160,"GameFontHighlightSmall",270)
    f.blackTarget=button(black,L("Block target"),318,-153,176,function()
      local name=B:UnitFullName("target") or A.Call(UnitName,"target")
      if A.Call(UnitIsPlayer,"target")==true and A.Text(name) then B:SetBlocked("player",name,true) end
    end)
    f.blackTargetGuild=button(black,L("Block target's guild"),502,-153,180,function()
      local guild=A.Call(GetGuildInfo,"target")
      if A.Text(guild) and guild~="" then B:SetBlocked("guild",guild,true) end
    end)
    -- The current target is shown live while this page is open.
    do
      local waited=0
      black:HookScript("OnUpdate",function(_,elapsed)
        waited=waited+(elapsed or 0); if waited<.4 then return end
        waited=0; if black:IsShown() and not A.Combat() then B:UpdateBlacklistTarget() end
      end)
      black:HookScript("OnShow",function() if not A.Combat() then B:UpdateBlacklistTarget() end end)
    end
    card(black,12,-212,692,120); noTile(black,22,-244,672,36)
    T.SectionTitle(label(black,L("Sharing & profile copy"),28,-226,T.fonts.Section))
    f.blackShared=check(black,L("Share across all characters"),36,-250,function(c)
      if B:SetBlacklistAccountWide(c:GetChecked()==true) then B:Options(); B:UpdateBlacklistPage() end
    end)
    addHelp(f.blackShared,"Share across all characters","Shares player and guild names across all your characters. Turning on adds this profile's entries to the shared list. Turning off restores each profile's own list; the shared list stays saved. Blacklist rules still belong to each profile.")
    f.blackSource=selector(black,L("Copy from profile..."),340,-249,190,function()
      local list={}
      for _,name in ipairs(B:ProfileNames()) do
        if name~=B.profileDB:GetCurrentProfile() then list[#list+1]={key=name,name=B:ProfileLabel(name)} end
      end
      return list
    end,function(name) f.blackCopySource=name; f.blackCopyNotice=nil; B:UpdateBlacklistPage() end,"scroll")
    f.blackCopy=button(black,L("Add entries"),538,-249,144,function()
      local ok,count=B:CopyBlacklistFromProfile(f.blackCopySource)
      if ok then f.blackCopyNotice=L("Added %d new blacklist entries. Existing entries were kept.",count); B:UpdateBlacklistPage() end
    end)
    addHelp(f.blackCopy,"Add entries","Adds the selected profile's player and guild blacklist entries to the active list. Duplicates are skipped. Other settings and the source profile stay unchanged. Profiles > Share settings transfers broader settings and may replace values; it is not a blacklist-only import.")
    f.blackScopeHint=label(black,"",36,-290,"GameFontDisableSmall",650)
    f.blackTransferHint=label(black,"Profiles > Share settings transfers more than blacklist names.",36,-308,"GameFontDisableSmall",650)
    card(black,12,-348,692,118); noTile(black,22,-380,331,36); noTile(black,363,-380,331,36); noTile(black,22,-422,331,36)
    T.SectionTitle(label(black,L("Rules"),28,-362,T.fonts.Section))
    f.blackIgnored=check(black,L("Also skip players on my ignore list"),36,-386,function(c)
      if A.Combat() then return end
      B.db.blockIgnored=c:GetChecked()==true; B:ApplyBlacklist()
    end)
    addHelp(f.blackIgnored,"Also skip players on my ignore list","Players on your game ignore list are treated as blacklisted. They are not added to the lists below.")
    f.blackTargets=check(black,L("Honor the blacklist for targets I pick"),377,-386,function(c)
      if A.Combat() then return end
      B.db.blacklistTargets=c:GetChecked()==true; B:ApplyBlacklist()
    end)
    addHelp(f.blackTargets,"Honor the blacklist for targets I pick","On: when you select a friendly player yourself, BuffTap skips them if they are blacklisted. Off: the blacklist only affects the Nearby window.")
    f.blackInstances=check(black,L("Ignore the blacklist in dungeons and raids"),36,-428,function(c)
      if A.Combat() then return end
      B.db.blacklistInInstances=c:GetChecked()~=true; B:ApplyBlacklist()
    end)
    addHelp(f.blackInstances,"Ignore the blacklist in dungeons and raids","The blacklist also applies to group resurrection reminders.")
    label(black,"Group buffs are unaffected.",377,-434,"GameFontDisableSmall",310)
    f.blackLists={}
    for i,kind in ipairs({"player","guild"}) do
      local x=i==1 and 12 or 364
      card(black,x,-482,340,236)
      local list={kind=kind,rows={}}
      list.title=label(black,"",x+16,-496,T.fonts.Section); list.title.sectionRight=x+324; list.title.sectionKey=kind=="guild" and "guilds" or "players"; T.SectionTitle(list.title)
      list.scroll=CreateFrame("ScrollFrame",nil,black,"UIPanelScrollFrameTemplate"); T.SmoothWheel(list.scroll,32)
      list.scroll:SetPoint("TOPLEFT",x+12,-520); list.scroll:SetSize(296,186); list.scroll:Show()
      list.child=CreateFrame("Frame",nil,list.scroll); list.child:SetSize(296,206); list.scroll:SetScrollChild(list.child)
      list.empty=label(black,kind=="player" and L("No players blacklisted.") or L("No guilds blacklisted."),x+18,-526,"GameFontDisable",300)
      f.blackLists[i]=list
    end
    function f.blackRow(list,index)
      local row=list.rows[index]
      if row then return row end
      row=CreateFrame("Frame",nil,list.child); row:SetSize(296,30); row:SetPoint("TOPLEFT",0,-(index-1)*32)
      row.text=label(row,"",8,-8,"GameFontHighlight",190)
      row.remove=button(row,L("Remove"),200,-3,90,function()
        if row.name and not A.Combat() then B:SetBlocked(list.kind,row.name,false) end
      end)
      list.rows[index]=row; return row
    end

    local diag=panel(f); f.pages[TAB.Diagnostics]=diag
    label(diag,L("Diagnostics & performance"),18,-16,"GameFontNormalLarge")
    f.diagVersion=label(diag,"",550,-20,"GameFontHighlightSmall",144)
    f.diagVersion:SetJustifyH("RIGHT")
    -- Run a debug command and show its output in the copyable box instead of chat.
    label(diag,L("Capture"),268,-82,"GameFontHighlightSmall",70)
    for i,spec in ipairs({{"debug","Debug"},{"status","Status"},{"nearby","Nearby"},{"supplies","Supplies"}}) do
      button(diag,L(spec[2]),330+(i-1)*94,-76,86,function() if not A.Combat() then B:ShowDiagnosticsReport(spec[1]) end end)
    end
    f.diagCheckup=button(diag,L("Full check-up"),18,-688,180,function() if not A.Combat() then B:ShowDiagnosticsReport("checkup") end end); f.diagCheckup:SetHeight(28); T.Variant(f.diagCheckup,"primary")
    addHelp(f.diagCheckup,"Full check-up","Runs every check BuffTap has and puts it all in one box to copy: game and character, diagnostics, debug, Nearby, supplies and your settings. Paste it into a bug report.")
    f.diagHideNames=check(diag,L("Hide player names"),218,-690,function(c)
      B.reportHideNames=c:GetChecked()==true
      if f.diagText then f.diagText:ClearFocus(); B:Options() end
    end)
    addHelp(f.diagHideNames,"Hide player names","Replaces the names BuffTap can see with Player1, Player2 and so on in captured text.")
    f.diagPauseNotes=check(diag,L("Explain pauses in chat"),440,-691,function(c) B.db.pauseNotes=c:GetChecked()==true end)
    addHelp(f.diagPauseNotes,"Explain pauses in chat","When reminders stop because the game is not sharing buff information, say so once per zone.")
    label(diag,"Core scanning is event-driven. Profiling is optional and lasts only for this game session.",18,-42,"GameFontDisableSmall",680)
    f.profileCheck=check(diag,L("Measure refresh cost"),18,-76,function(c)
      B.profileEnabled=c:GetChecked()==true; B.profileStats=nil
      if B.profileEnabled then B:ResetStats() else B.stats=nil end
      B:Options()
    end)
    addHelp(f.profileCheck,"Refresh profiler","Disabled by default. When enabled, BuffTap measures only its own refresh duration with debugprofilestop().")
    card(diag,12,-108,698,484)
    f.diagScroll=CreateFrame("ScrollFrame",nil,diag,"UIPanelScrollFrameTemplate"); T.SmoothWheel(f.diagScroll,40)
    f.diagScroll:SetPoint("TOPLEFT",18,-116); f.diagScroll:SetSize(654,468); f.diagScroll:Show()
    f.diagContent=CreateFrame("Frame",nil,f.diagScroll); f.diagContent:SetSize(638,468)
    f.diagScroll:SetScrollChild(f.diagContent)
    f.diagText=CreateFrame("EditBox",nil,f.diagContent)
    f.diagText.optionsPlainText=true
    f.diagText:SetMultiLine(true); f.diagText:SetAutoFocus(false); f.diagText:SetFontObject(T.FontName("GameFontHighlightSmall"))
    f.diagText:SetPoint("TOPLEFT",0,0); f.diagText:SetSize(638,468); f.diagText:SetTextInsets(0,0,0,0); f.diagText:Show()
    f.diagMeasure=label(f.diagContent,"",0,0,"GameFontHighlightSmall",638); f.diagMeasure:Hide()
    f.resizeDiagnostics=function()
      local text=f.diagText:GetText() or ""; f.diagMeasure:SetText(text)
      local height=f.diagMeasure:GetStringHeight()
      if type(height)~="number" then local _,lines=text:gsub("\n",""); height=(lines+1)*14 end
      f.diagText:SetHeight(math.max(468,height+12)); f.diagContent:SetHeight(math.max(468,height+12))
    end
    f.diagText:SetScript("OnEscapePressed",function(control) control:ClearFocus() end)
    f.diagText:SetScript("OnHide",function(control) control:ClearFocus() end)
    f.diagText:SetScript("OnTextChanged",function(control,userInput)
      if userInput then control:SetText(control.snapshotText or ""); control:SetCursorPosition(0) end
    end)
    f.diagRefresh=button(diag,L("Refresh diagnostics"),18,-604,142,function()
      if not A.Combat() then f.diagText:ClearFocus(); f.discoveryReport:ClearFocus(); f.discoveryScroll:Hide(); f.diagScroll:Show(); f.diagText:Show(); f.diagScroll:SetVerticalScroll(0); B:Refresh(true); B:Options() end
    end)
    f.diagSelectAll=button(diag,L("Select all"),166,-604,88,function() B:SelectDiagnosticsText() end)
    addHelp(f.diagSelectAll,"Select all","Select the visible diagnostics or captured report, then press Ctrl+C to copy it. You can also select part of the text with the mouse.")
    f.diagReset=button(diag,L("Reset metrics"),260,-604,100,function()
      B.profileStats=nil; if B.profileEnabled then B:ResetStats() else B.stats=nil end; B:Options()
    end)
    f.inspectBuffs=button(diag,L("Inspect buffs"),366,-604,106,function() if not A.Combat() then B:ShowDiagnosticsReport("buffs") end end)
    f.whyNothing=button(diag,L("Why nothing shows"),204,-724,170,function() if not A.Combat() then B:ShowDiagnosticsReport("why") end end)
    addHelp(f.whyNothing,"Why nothing shows","Checks the usual reasons no reminder appears: BuffTap off, a pause, hidden buff information, mana, cooldowns or an error. It only reads; nothing is cast or changed.")
    addHelp(f.inspectBuffs,"Inspect buffs","Capture your readable active buffs, ranks, caster unit, charges and the reminders that recognize them. No predictions in combat; no settings or casts are changed.")

    local scroll=CreateFrame("ScrollFrame",nil,diag,"UIPanelScrollFrameTemplate"); T.SmoothWheel(scroll,40)
    scroll:SetPoint("TOPLEFT",18,-116); scroll:SetSize(654,468); scroll:Hide(); f.discoveryScroll=scroll
    local report=CreateFrame("EditBox",nil,scroll); report:SetMultiLine(true); report:SetAutoFocus(false)
    report.optionsPlainText=true
    report:SetFontObject("GameFontHighlightSmall"); report:SetWidth(638); report:SetHeight(468)
    report:SetScript("OnEscapePressed",function(control) control:ClearFocus() end)
    scroll:SetScrollChild(report); f.discoveryReport=report
    -- The mouse has to reach the text, above the panel behind it. A click also ends Select all.
    report:EnableMouse(true); report:SetFrameLevel(scroll:GetFrameLevel()+3)
    report:HookScript("OnMouseDown",function(control) if control.allMarked then control.allMarked=nil; control:HighlightText(0,0) end end)
    report:SetScript("OnHide",function(control) control:ClearFocus() end)
    f.reportMeasure=label(diag,"",0,0,"GameFontHighlightSmall",638); f.reportMeasure:Hide()
    f.resizeDiscoveryReport=function()
      local text=report:GetText() or ""; f.reportMeasure:SetText(text)
      local height=f.reportMeasure:GetStringHeight()
      if type(height)~="number" then local _,lines=text:gsub("\n",""); height=(lines+1)*14 end
      report:SetHeight(math.max(468,height+12))
    end
    report:SetScript("OnTextChanged",function(control,userInput)
      if userInput==true and control.snapshotText then control:SetText(control.snapshotText) end
      f.resizeDiscoveryReport()
    end)
    if self:ModuleOn("consumables") then
      f.diagUnknown=button(diag,L("Unknown items"),478,-604,106,function() B:ShowDiscoveryReport() end)
      f.diagRescan=button(diag,L("Rescan bags"),590,-604,108,function()
        if A.Combat() then return end
        B:DiscoverConsumables(); B:ShowDiscoveryReport()
      end)
      label(diag,"Select text, then Ctrl+C to copy. Unknown items reports unsupported items; it never enables them.",18,-644,"GameFontDisableSmall",672)
    end
    self:BuildHelperPage(f)

    local function acceptEdit(e,key)
      e:SetScript("OnTextChanged",function(s,userInput) if userInput then s.unsaved=true end end)
      e:SetScript("OnEnterPressed",function(s)
        local v=tonumber(s:GetText())
        if A.Number(v) and not A.Combat() then
          if key=="opacity" then v=math.max(0,math.min(100,v))/100 end
          local field=B:CardsOn() and (key=="x" and "cardX" or key=="y" and "cardY") or key
          setAndRefresh(field,v)
        end
        s.unsaved=nil; s:ClearFocus(); B:Options()
      end)
      e:SetScript("OnEscapePressed",function(s) s.unsaved=nil; s:ClearFocus(); B:Options() end)
      e:SetScript("OnEditFocusLost",function(s) if s.unsaved then s.unsaved=nil; if not A.Combat() then B:Options() end end end)
    end
    acceptEdit(f.sizeEdit,"size"); acceptEdit(f.opacityEdit,"opacity"); acceptEdit(f.xEdit,"x"); acceptEdit(f.yEdit,"y")

    -- SetScript replaces earlier hooks, so the camping update that used to be hooked lives here.
    f:SetScript("OnHide",function()
      if not A.Combat() then B:UpdateCamping() end
      if f.activeSelector then f.activeSelector:Hide() end
      if B.itemPicker then B.itemPicker:Hide() end
      if f.blessingMenu then f.blessingMenu:Hide() end
      if f.resetConfirm then f.resetConfirm:Hide() end
      if B.appearancePreview then B.appearancePreview:Hide() end
      B.buffsHelpersView=nil -- My buffs reopens on the buff list
    end)
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:SetScript("OnEvent",function(_,event)
      if event=="PLAYER_REGEN_DISABLED" then f:StopMovingOrSizing(); f:Hide()
      end
    end)
    self:BuildRefinedOptions({label=label,button=button,flatButton=flatButton,check=check,selector=selector,card=card,editbox=editbox,slider=compactSlider,help=addHelp},TAB)
    -- Search is optional: a failure there must never stop the window from being built and filled in.
    if self.BuildSettingsFinder then
      local ok,err=pcall(self.BuildSettingsFinder,self)
      if not ok and self.DisableSettingsFinder then self:DisableSettingsFinder(err) end
    end
    setTab(1)
  end

  local width,height=UIParent:GetWidth(),UIParent:GetHeight()
  if A.Number(width) and A.Number(height) then f:SetScale(math.min(self.db.optionsScale or 1,(width-32)/OPTIONS_WIDTH,(height-32)/OPTIONS_HEIGHT)) end
  self:UpdateHelperOptions()
  self:UpdateProfileOptions()
  self:UpdateContextControls(); f.setupBadge:SetText(self:SituationBadge())
  -- One page's refresh must never stop the rest of the window from filling in.
  local supplyOK,supplyErr=pcall(self.UpdateSupplyOptions,self)
  if not supplyOK then self.Print(self:Text("Supplies page error (please report): %s",tostring(supplyErr))) end
  local paladin=A.Call(function() local _,token=UnitClass("player"); return token end)=="PALADIN"
  f.buffInstruction:SetText(L("Choose your buffs. Move the most important ones to the top."))
  f.targetBlessingPanel:SetShown(paladin); f.targetClassAware:SetChecked(self.db.targetClassBlessings)
  f.targetBlessingFallback:SetChecked(self.db.targetBlessingFallback)
  for _,pick in ipairs(f.targetBlessingPicks) do pick:SetShown(self.db.targetClassBlessings); pick.classLabel:SetShown(self.db.targetClassBlessings); if pick.classLabel.crest then pick.classLabel.crest:SetShown(self.db.targetClassBlessings and CLASS_ICON_TCOORDS~=nil) end; pick:Update(); pick:SetAvailable(self.db.targetClassBlessings and not A.Combat()) end
  f.targetBlessingInstruction:SetText(L(not (self.db.friendlyTarget or self:ModuleOn("nearby") and self.db.nearbyEnabled) and "Enable friendly target buffing to use these class choices." or not self.db.targetClassBlessings and "Enable class-aware target blessings to customize each class." or "Open a class to check and order blessings. All use the refresh above. Automatic uses enabled Buffs and their order, filtered for this class."))
  f.targetBlessingFallback:ClearAllPoints(); f.targetBlessingFallback:SetPoint("TOPLEFT",6,self.db.targetClassBlessings and -128 or -28)
  f.targetBlessingInstruction:Hide() -- 1.32: no sentence on the page; the switches and tooltips carry it
  local simplePal=paladin and self.db.targetClassBlessings
  f.targetHeaders.title:SetText(L(simplePal and "Independent target buffs" or "Spell availability & refresh timing")); T.SectionTitle(f.targetHeaders.title)
  f.targetHeaders.help:SetText(L("Choose allowed spells and optional refresh overrides for friendly targets."))
  f.targetHeaders:SetShown(not simplePal); f.targetScroll:SetShown(not simplePal)
  f.targetNearbyOptions:SetShown(self:ModuleOn("nearby") and simplePal and true or false)
  f.targetHeaders.help:Hide(); f.targetHeaders.target:Show(); f.targetHeaders.nearby:SetShown(self:ModuleOn("nearby"))
  local blessHeight=simplePal and 200 or 100
  T.CardShown(f.targetBlessCard,paladin); f.targetBlessTitle:SetShown(paladin)
  if f.targetBlessCard.SetHeight then f.targetBlessCard:SetHeight(blessHeight) end
  local listTop=paladin and (-146-blessHeight-10) or -146
  f.targetHeaders:ClearAllPoints(); f.targetHeaders:SetPoint("TOPLEFT",4,listTop)
  f.targetScroll:ClearAllPoints(); f.targetScroll:SetPoint("TOPLEFT",18,listTop-62); f.targetScroll:SetPoint("BOTTOMLEFT",18,54); f.targetScroll:SetWidth(678)
  -- Paladin with class blessings: a settings card, then one row per class across the card (the Groups look).
  do
    local wide=simplePal==true
    local refresh,bless=f.targetRefreshCard,f.targetBlessCard
    refresh:ClearAllPoints(); refresh:SetPoint("TOPLEFT",12,-72); refresh:SetSize(692,wide and 132 or 64)
    f.targetRefreshTitle:SetWidth(640)
    f.targetDefaultSlider:SetWidth(300)
    if wide then
      bless:ClearAllPoints(); bless:SetPoint("TOPLEFT",12,-214); bless:SetSize(692,288)
      f.targetBlessTitle:ClearAllPoints(); f.targetBlessTitle:SetPoint("TOPLEFT",26+22,-228); f.targetBlessTitle:SetWidth(640)
      f.targetClassAware:ClearAllPoints(); f.targetClassAware:SetPoint("TOPLEFT",refresh,"TOPLEFT",16,-68)
      f.targetBlessingFallback:ClearAllPoints(); f.targetBlessingFallback:SetPoint("TOPLEFT",refresh,"TOPLEFT",16,-98)
      f.targetReset:ClearAllPoints(); f.targetReset:SetPoint("TOPRIGHT",bless,"BOTTOMRIGHT",0,-10)
    else
      bless:ClearAllPoints(); bless:SetPoint("TOPLEFT",12,-146); bless:SetWidth(692)
      f.targetBlessTitle:ClearAllPoints(); f.targetBlessTitle:SetPoint("TOPLEFT",26+22,-160); f.targetBlessTitle:SetWidth(640)
      f.targetClassAware:ClearAllPoints(); f.targetClassAware:SetPoint("TOPLEFT",6,0)
      f.targetReset:ClearAllPoints(); f.targetReset:SetPoint("BOTTOMRIGHT",-8,14)
    end
    -- With friendly target buffing off the page stays readable but quiet, as the request switches on Nearby do.
    do local on=self.db.friendlyTarget==true or self:ModuleOn("nearby") and self.db.nearbyEnabled==true
      local a=on and 1 or .45
      for _,o in ipairs({f.targetDefaultSlider,f.targetClassAware,f.targetBlessingFallback,f.targetBlessingPanel}) do if o and o.SetAlpha then o:SetAlpha(a) end end
    end
    for i,pick in ipairs(f.targetBlessingPicks) do
      local crest=pick.classLabel.crest
      pick:ClearAllPoints(); pick.classLabel:ClearAllPoints(); if crest then crest:ClearAllPoints() end
      if wide then
        -- One row per class across the card, like By class on Groups.
        local y=-37-(i-1)*27
        if crest then crest:SetPoint("TOPLEFT",bless,"TOPLEFT",23,y-3) end
        pick.classLabel:SetPoint("TOPLEFT",bless,"TOPLEFT",50,y-7)
        pick:SetPoint("TOPLEFT",bless,"TOPLEFT",140,y); pick:SetWidth(214); pick.stripWidth=214
        if not pick.band then
          -- A texture of the panel, so it sits behind the class icon and name instead of covering them.
          local band=f.targetBlessingPanel:CreateTexture(nil,"BACKGROUND"); band:SetColorTexture(unpack(T.row)); band:SetSize(668,26); pick.band=band
        end
        pick.band:ClearAllPoints(); pick.band:SetPoint("TOPLEFT",bless,"TOPLEFT",12,y+1); pick.band:Show()
      else
        local x=((i-1)%3)*230; local y=-32-math.floor((i-1)/3)*32
        if crest then crest:SetPoint("TOPLEFT",f.targetBlessingPanel,"TOPLEFT",x+4,y-3) end
        pick.classLabel:SetPoint("TOPLEFT",f.targetBlessingPanel,"TOPLEFT",x+27,y-7)
        pick:SetPoint("TOPLEFT",f.targetBlessingPanel,"TOPLEFT",x+89,y); pick:SetWidth(136); pick.stripWidth=136
      end
      if not wide and pick.band then pick.band:Hide() end
      self:DrawTargetBlessingStrip(pick,pick.priorityClass)
    end
  end
  T.CardShown(f.targetListCard,not simplePal)
  f.targetListCard:ClearAllPoints(); f.targetListCard:SetPoint("TOPLEFT",12,listTop-6)
  if f.targetListCard.SetHeight then f.targetListCard:SetHeight(580+listTop-6) end
  f.pauseResting:SetChecked(self.db.pauseResting)
  self:PolishOptionsSurfaces()
  f.enable:SetChecked(self.db.enabled)
  f.versionText:SetText("v"..self.version)
  f.friendlyTarget:SetChecked(self.db.friendlyTarget)
  if f.nearbyEnable then
    f.nearbyEnable:SetChecked(self.db.nearbyEnabled==true)
    f.nearbyAll:SetChecked(self.db.nearbyShowAll==true)
    f.nearbyBuffing:SetChecked(self.db.nearbyBuffing~=false)
    f.nearbyInvites:SetChecked(self.db.nearbyInvites~=false)
  end
  f.targetDefaultSlider.silent=true; f.targetDefaultSlider:SetValue(self.db.targetSeconds); f.targetDefaultSlider.valueText:SetText(formatSeconds(self.db.targetSeconds)); f.targetDefaultSlider.silent=false
  if not paladin then
    local raid=B:EditingGroupContext()=="Raid"
    T.Navigation(f.groupParty,not raid); T.Navigation(f.groupRaid,raid)
    f.groupTitle:SetText(L(raid and "Raid buffing" or "Party buffing"))
    f.groupIntro:SetText(L(raid and "Choose raid groups, recipient classes and group-spell thresholds." or "Preferences for your five-player party. Raid settings are separate."))
    f.groupEnable.Text:SetText(L(raid and "Enable raid buffing" or "Enable party buffing"))
    f.groupEnable:SetChecked(self:GroupEditorSettings().group); f.smartGroup:SetChecked(self:GroupEditorSettings().smartGroup)
    -- 1.32: explanations live in each control's tooltip; the page shows settings, not sentences.
    for _,note in pairs(f.groupNotes or {}) do note:Hide() end
    if f.groupInstructions then f.groupInstructions:Hide() end
    if f.groupFooterNote then f.groupFooterNote:Hide() end
    if f.buffPets then f.buffPets:SetChecked(self.db.buffPets==true); f.readyTopUp:SetChecked(self.db.readyCheckTopUp~=false) end
    if f.groupEmblem then f.groupEmblem:SetTexture("Interface\\AddOns\\BuffTap\\Media\\"..(raid and "GroupRaid" or "GroupParty")) end
    for i=1,8 do
      local state=self:GroupColumnState(i,B:EditingGroupContext())
      local c=f.groupChecks[i]
      c:SetShown(raid or i==1); c:SetWidth(raid and 46 or 112); c.Text:SetText(raid and "G"..i or L("Included"))
      c:SetChecked(state=="on")
      if c.mixedDash then c.mixedDash:SetShown(state=="mixed") end; if T.SyncCheck then T.SyncCheck(c) end
    end
    f.groupNeedSlider.silent=true; f.groupNeedSlider:SetValue(self:GroupEditorSettings().groupNeed); f.groupNeedSlider.valueText:SetText(tostring(self:GroupEditorSettings().groupNeed).."+"); f.groupNeedSlider.silent=false
    local smartAlpha=(self:GroupEditorSettings().group and self:GroupEditorSettings().smartGroup) and 1 or 0.45
    -- The threshold stays adjustable so it can be prepared; the popup explains which switches are still off.
    f.groupNeedSlider:Enable()
    f.groupNeedSlider:SetAlpha(smartAlpha)

    for _,r in ipairs(f.assignRows) do r:Hide() end
    for _,btn in ipairs(f.assignButtons) do btn:Hide() end
    local assignmentBuffs=groupAssignableBuffs()
    local found=false; for _,b in ipairs(assignmentBuffs) do if b.key==f.selectedAssignment then found=true end end
    if not found then f.selectedAssignment=assignmentBuffs[1] and assignmentBuffs[1].key end
    f.assignEmpty:SetShown(#assignmentBuffs==0)
    for rowIndex,b in ipairs(assignmentBuffs) do
      local row=f.assignRows[rowIndex]
      if not row then
        row=CreateFrame("Frame",nil,f.assignChild); row:SetSize(458,288); row.visualInsetX=8 -- the surrounding card is the only surface
        row.icon=row:CreateTexture(nil,"ARTWORK"); row.icon:SetSize(32,32); row.icon:SetPoint("TOPLEFT",8,-4)
        row.name=label(row,"",48,-5,"GameFontNormalLarge",366)
        row.detail=label(row,"",48,-29,"GameFontDisableSmall",402)
        row.sound=button(row,"",424,-4,26,function(c,mouseButton)
          local context=B:EditingGroupContext():lower()
          if mouseButton=="RightButton" then if row.def then B:OpenBuffSoundEditor(context,row.def) end; return end
          if row.def and B:SetBuffAlertEnabled(context,row.def,not B:BuffAlertEnabled(context,row.def)) then B:Options() end
        end)
        row.sound:RegisterForClicks("LeftButtonUp","RightButtonUp")
        row.sound:SetHeight(26)
        row.sound:SetScript("OnEnter",function(c) if row.def then T.Tooltip(c,L("Group reminder sound"),B:BuffAlertTooltip(B:EditingGroupContext():lower(),row.def)) end end)
        row.sound:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
        row.groupHeading=label(row,L("Raid groups"),8,-60,"GameFontNormal")
        -- 1.32: the G1-G8 (or Include party) row at the top of the page sets groups for every buff. A buff only shows
        -- its own group boxes when they already differ, or when you ask for them here.
        row.groupLink=CreateFrame("Button",nil,row); row.groupLink:SetSize(300,18); row.groupLink:SetPoint("TOPLEFT",8,-50)
        row.groupLink.text=row.groupLink:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); row.groupLink.text:SetPoint("LEFT",0,0)
        row.groupLink:SetFontString(row.groupLink.text)
        row.groupLink:SetScript("OnClick",function() if row.def then f.groupOverrideOpen=f.groupOverrideOpen or {}; f.groupOverrideOpen[row.def.key]=true; B:Options() end end)
        row.groupBack=CreateFrame("Button",nil,row); row.groupBack:SetSize(150,18)
        row.groupBack.text=row.groupBack:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); row.groupBack.text:SetPoint("RIGHT",0,0); row.groupBack:SetFontString(row.groupBack.text)
        row.groupBack:SetScript("OnClick",function()
          local def=row.def; if not def or A.Combat() then return end
          local ctx=B:EditingGroupContext(); local settings=B:GroupSettings(ctx,true); local key=B:RootKey(def)
          if settings and key and settings.buffGroups then settings.buffGroups[key]=nil end
          if f.groupOverrideOpen then f.groupOverrideOpen[def.key]=nil end
          B:RequestRefresh("buff groups shared",0); B:Options()
        end)
        row.checks={}
        for i=1,8 do
          local idx=i
          local c=check(row,tostring(i),8+(i-1)*54,-78,function(s)
            local parent=s:GetParent(); local def=parent.def
            if def and not A.Combat() then
              local map=B:EnsureBuffGroups(def,B:EditingGroupContext()); map[idx]=s:GetChecked()==true
              B:NormalizeBuffGroups(def,B:EditingGroupContext()); B:ReconcileRaidGroupColumn(idx,B:EditingGroupContext())
              B:RequestRefresh("buff group assignment",0); B:Options()
            end
          end)
          c:SetSize(20,20); row.checks[i]=c
        end
        row.need=compactSlider(row,1,5,1,168,function(v) return tostring(v).."+" end,function(slider,value)
          local def=slider:GetParent().def
          if def then B:SetGroupNeed(def,value,B:EditingGroupContext()); B:RequestRefresh("group threshold",0) end
        end)
        row.need:SetPoint("TOPLEFT",104,-263)
        row.needLabel=label(row,"Group spell at",8,-263,"GameFontHighlightSmall",140)
        -- The shared threshold covers most buffs, so a buff's own number stays behind a link until it has one.
        row.needLink=flatButton(row,L("Own group threshold"),8,-263,150,function()
          if A.Combat() then return end
          row.needOpen=true; B:Options()
        end)
        row.needLink:SetHeight(22)
        row.needLink.searchCoverageId="groups.threshold"
        addHelp(row.needLink,"Own group threshold","Give this buff its own group threshold instead of the shared one under All buffs.")
        -- Who gets this buff: by class (the checkboxes below), or every tank / every healer whatever the class.
        row.whoLabel=label(row,"Who gets this buff",8,-116,"GameFontNormal")
        row.roleButtons={}
        for i,spec in ipairs({{"class","By class"},{"tank","Tanks"},{"healer","Healers"}}) do
          local mode=spec[1]
          local roleButton=flatButton(row,spec[2],176+(i-1)*102,-110,90,function()
            local def=row.def; if not def or A.Combat() then return end
            B:GroupEditorSettings().buffRoles[B:RootKey(def)]=(mode~="class") and mode or nil
            B.roleCache=nil; B:InvalidateAura(); B:RequestRefresh("buff role",0); B:Options()
          end)
          roleButton:SetHeight(24); roleButton.navStyle="segment"; roleButton.roleMode=mode; row.roleButtons[i]=roleButton
          addHelp(roleButton,spec[2],mode=="class" and "The class checkboxes below decide who gets this buff." or mode=="tank" and "Every tank in your group gets this buff, whatever their class. Class choices below are not used. Mark target role sets a role yourself." or "Every healer in your group gets this buff, whatever their class. Class choices below are not used. Mark target role sets a role yourself.")
        end
        -- "Also on me": off means a buff you cast on others (Thorns for the tank) skips you in a group.
        row.selfCheck=check(row,"Also on me",8,-216,function(s)
          local def=row.def; if not def or A.Combat() then return end
          local map=B:GroupEditorSettings().buffSelf
          if s:GetChecked()==true then map[B:RootKey(def)]=nil else map[B:RootKey(def)]=false end
          B:InvalidateAura(); B:RequestRefresh("buff self",0); B:Options()
        end)
        row.selfCheck:SetSize(20,20)
        -- The switch track is wider than this small control: keep the label clear of it.
        if row.selfCheck.Text then row.selfCheck.Text:ClearAllPoints(); row.selfCheck.Text:SetPoint("LEFT",row.selfCheck,"LEFT",42,0) end
        addHelp(row.selfCheck,"Also on me","Cast this buff on yourself too while you are in a party or raid. Turn it off for buffs meant for others. When you are solo you always get it.")
        row.roleSelfLabel=label(row,"On me",8,-150,"GameFontHighlightSmall",100)
        row.roleSelf=selector(row,"Follow my role",116,-150,210,function() return roleSelfChoices end,function(choice)
          local def=row.def
          if not def then return end
          B:GroupEditorSettings().buffRoleSelf[B:RootKey(def)]=choice~="role" and choice or nil
          B:RequestRefresh("buff role self",0)
        end)
        addHelp(row.roleSelf,"On me","Choose whether this buff follows your role, always includes you, or skips you. Party and raid save separate choices.")
        row.roleSelf.searchCoverageId="groups.self"
        row.filterHint=label(row,"",8,-243,"GameFontDisableSmall",450)
        row.classes={}
        for i,class in ipairs(B.RecipientClasses) do
          local token=class
          local className=(LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[token]) or (token:sub(1,1)..token:sub(2):lower())
            local c=check(row,className,8+((i-1)%3)*152,-138-math.floor((i-1)/3)*25,function(s)
            local def=row.def
            if not def or A.Combat() then return end
            local key=B:RootKey(def)
            B:GroupEditorSettings().buffClasses[key]=B:GroupEditorSettings().buffClasses[key] or {}
            B:GroupEditorSettings().buffClasses[key][token]=s:GetChecked()==true
            B:RequestRefresh("buff class assignment",0); B:Options()
          end)
          c:SetSize(20,20); classCheck(c,token)
          c.searchCoverageId="groups.buff"
          addHelp(c,className,"Party/raid recipients must match both the selected group and class. Personal buffs and explicit friendly targets ignore these filters. Class does not identify the tank role.")
          row.classes[token]=c
        end
        row.resetClasses=button(row,L("Reset"),374,-258,80,function()
          if row.def and not A.Combat() then B:GroupEditorSettings().buffClasses[B:RootKey(row.def)]=nil; B:RequestRefresh("reset classes",0); B:Options() end
        end)
        row.allClasses=button(row,"All classes",280,-258,86,function()
          if not row.def or A.Combat() then return end
          local map={}; for _,class in ipairs(B.RecipientClasses) do map[class]=true end
          B:GroupEditorSettings().buffClasses[B:RootKey(row.def)]=map; B:RequestRefresh("all classes",0); B:Options()
        end)
        f.assignRows[rowIndex]=row
      end
      row.def=b; T.SoundSpeaker(row.sound,self:BuffAlertEnabled(B:EditingGroupContext():lower(),b)); row:ClearAllPoints(); row:SetPoint("TOPLEFT",8,-6); row:SetShown(f.selectedAssignment==b.key); row.name:SetText(spellLabel(b)); row.icon:SetTexture(buffIcon(b))
      local select=f.assignButtons[rowIndex]
      if not select then
        select=flatButton(f.assignList,"",0,-(rowIndex-1)*42,174,function(btn) f.selectedAssignment=btn.def.key; B:Options() end)
        select:SetHeight(38)
        select.icon=select:CreateTexture(nil,"ARTWORK"); select.icon:SetSize(24,24); select.icon:SetPoint("TOPLEFT",6,-7)
        select.title=label(select,"",36,-5,"GameFontHighlightSmall",132); select.title:SetWordWrap(false); select.sub=label(select,"",36,-21,"GameFontDisableSmall",132)
        f.assignButtons[rowIndex]=select
      end
      select.def=b; select.sub:SetText(self:GroupWhoSummary(b,B:EditingGroupContext())); select.title:SetText(spellLabel(b)); select.icon:SetTexture(buffIcon(b)); select:Show()
      select.navStyle="list"; T.Navigation(select,f.selectedAssignment==b.key)
      local groupDef=b.groupKey and self:FindBuff(b.groupKey)
      row.detail:SetText(groupDef and (L("Group spell")..": "..spellLabel(groupDef)) or L("Single-target only"))
      row.groupHeading:SetText(L(raid and "Raid groups" or "Party recipients"))
      row.filterHint:SetText(L(raid and "Recipients must match group and class." or "Choose which classes in your party get this buff."))
      row.selfCheck:SetShown(b.kind=="single"); row.selfCheck:SetChecked(self:SelfRecipientAllowed(b,B:EditingGroupContext()))
      local differs=false
      for i=1,raid and 8 or 1 do if self:GroupColumnState(i,B:EditingGroupContext())=="mixed" then differs=true end end
      local showOwn=raid and (differs or (f.groupOverrideOpen and f.groupOverrideOpen[b.key]))
      row.groupHeading:SetShown(showOwn and true or false)
      row.groupLink:SetShown(raid and not showOwn)
      row.groupBack:SetShown(showOwn and true or false); row.groupBack:SetText(L("Use the shared groups"))
      do local a=T.accent; if row.groupBack.text.SetTextColor then row.groupBack.text:SetTextColor(a[1],a[2],a[3]) end end
      row.showOwn=showOwn and true or false
      row.groupLink:SetText("+ "..L(raid and "Different raid groups for this buff" or "Different party choice for this buff"))
      do local a=T.accent; if row.groupLink.text.SetTextColor then row.groupLink.text:SetTextColor(a[1],a[2],a[3]) end end
      for i=1,8 do row.checks[i]:SetShown(showOwn and (raid or i==1) and true or false); row.checks[i].Text:SetText(raid and tostring(i) or L("Include party")); row.checks[i]:SetChecked(self:GroupSelected(b,i,B:EditingGroupContext())) end
      for class,c in pairs(row.classes) do c:SetChecked(self:GroupClassAllowed(b,class,B:EditingGroupContext())) end
      local roleMode=self:BuffRoleMode(b,B:EditingGroupContext())
      local cap=self:BuffGroupCapabilities(b)
      local roleCount=0
      for _,rb in ipairs(row.roleButtons) do
        local visible=cap.roles and (rb.roleMode=="class" or self:BuffSupportsRole(b,rb.roleMode))
        rb:SetShown(visible and true or false)
        if visible then rb:ClearAllPoints(); rb:SetPoint("TOPLEFT",176+roleCount*94,-110); roleCount=roleCount+1 end
        T.Navigation(rb,rb.roleMode==roleMode)
      end
      -- Tanks and healers ignore class, so the class choices go away and the rows below close the gap.
      local byClass=roleMode=="class"
      row.byClass=byClass
      for _,c in pairs(row.classes) do c:SetEnabled(true); c:SetAlpha(1); c:SetShown(byClass) end
      row.allClasses:SetShown(byClass); row.resetClasses:SetShown(byClass)
      local lift=byClass and 0 or 66
      local context=self:EditingGroupContext()
      local useRoleSelf=not byClass and self:GroupPreference("group",context)
      row.roleSelfLabel:SetShown(useRoleSelf)
      row.roleSelf:SetShown(useRoleSelf)
      if useRoleSelf then
        row.selfCheck:Hide()
        local choice=self:GroupRoleSelfChoice(b,context)
        for _,option in ipairs(roleSelfChoices) do if option.key==choice then row.roleSelf:SetText(L(option.name)); break end end
      else
        row.roleSelf.menu:Hide()
      end
      row.selfCheck:ClearAllPoints(); row.selfCheck:SetPoint("TOPLEFT",8,-216+lift)
      row.filterHint:ClearAllPoints(); row.filterHint:SetPoint("TOPLEFT",8,-243+lift)
      row.needLabel:ClearAllPoints(); row.needLabel:SetPoint("TOPLEFT",8,-263+lift)
      row.need:ClearAllPoints(); row.need:SetPoint("TOPLEFT",104,-263+lift)
      if roleMode~="class" then
        row.filterHint:SetText(L(roleMode=="tank" and "Every tank gets this buff, whatever their class." or "Every healer gets this buff, whatever their class."))
      end
      if f.roleGuess then f.roleGuess:SetChecked(self.db.roleGuess==true) end
      if groupDef then
        -- Name whether this buff uses the shared threshold or its own; moving it back to the shared value clears its own.
        local needs=self:GroupSettings(B:EditingGroupContext(),false).buffGroupNeed
        local own=needs and type(needs[self:RootKey(row.def) or ""])=="number"
        row.needLabel:SetText(L(own and "Own threshold" or "Group spell at"))
        local showNeed=own or row.needOpen==true
        row.needLink:SetShown(not showNeed)
        row.needLabel:SetShown(showNeed); row.need:SetShown(showNeed); row.need.valueText:SetShown(showNeed); row.need.silent=true; row.need:SetValue(self:GroupNeed(groupDef,B:EditingGroupContext())); row.need.valueText:SetText(tostring(self:GroupNeed(groupDef,B:EditingGroupContext())).."+"); row.need.silent=false
        if self:GroupEditorSettings().group and self:GroupEditorSettings().smartGroup then row.need:Enable(); row.need:SetAlpha(1) else row.need:Disable(); row.need:SetAlpha(0.45) end
      else row.need:Hide(); row.need.valueText:Hide(); row.needLabel:Hide(); row.needLink:Hide() end
    end
    f.assignList:SetHeight(math.max(1,#assignmentBuffs*42))
    f.assignScroll:SetHeight(math.min(252,math.max(42,#assignmentBuffs*42)))
    -- Short lists fit their box: hide the scrollbar instead of showing an empty track.
    local listBar=f.assignScroll.ScrollBar
    if not listBar then for _,child in ipairs({f.assignScroll:GetChildren()}) do if child:GetObjectType()=="Slider" then listBar=child; break end end end
    local overflow=#assignmentBuffs*42>252
    if listBar then listBar:SetShown(overflow) end
    if not overflow then f.assignScroll:SetVerticalScroll(0) end
  end
  self:UpdateBlessingOptions()

  for _,r in ipairs(f.targetRows) do r:Hide() end
  local targetBuffs=targetAssignableBuffs()
  if simplePal then local independent={}; for _,b in ipairs(targetBuffs) do if b.kind~="blessing" then independent[#independent+1]=b end end; targetBuffs=independent end
  for rowIndex,b in ipairs(targetBuffs) do
    local row=f.targetRows[rowIndex]
    if not row then
      row=CreateFrame("Frame",nil,f.targetChild,"BackdropTemplate"); row:SetSize(678,48)
      row:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"}); row:SetBackdropColor(unpack(T.row)); T.Row(row,8)
      row.enable=check(row,"",18,-12,function(s)
        local def=s:GetParent().def
        if def and not A.Combat() then B:SetTargetBuffEnabled(def,s:GetChecked()==true); B:Options() end
      end)
      row.icon=row:CreateTexture(nil,"ARTWORK"); row.icon:SetSize(32,32); row.icon:SetPoint("TOPLEFT",128,-8)
      row.name=label(row,"",168,-6,"GameFontHighlightSmall",176); row.name:SetWordWrap(false)
      row.detail=label(row,"",168,-24,"GameFontDisableSmall",180)
      row.classes=button(row,"",168,-25,170,function(s) B:ShowTargetClasses(s,s:GetParent().def) end); row.classes:SetHeight(18)
      addHelp(row.classes,"Classes","Choose which classes can get this buff when they are your friendly target or a Nearby player.")
      row.nearby=check(row,"",80,-12,function(s)
        B:SetNearbyBuffAllowed(s:GetParent().def,s:GetChecked()==true)
      end)
      addHelp(row.nearby,"Include in Nearby","Offer this spell in the Nearby window, even when Target is off. Party and raid members also follow your Groups settings.")
      row.custom=check(row,"",366,-12,function(s)
        local def=s:GetParent().def
        if def and not A.Combat() then
          local own,off=B.db.targetBuffSeconds,B.db.targetBuffSecondsOff
          if s:GetChecked()==true then own[def.key]=off[def.key] or B.db.targetSeconds; off[def.key]=nil else off[def.key]=own[def.key]; own[def.key]=nil end
          B:InvalidateAura("target"); B:RequestRefresh("target custom timing",0); B:Options()
        end
      end)
      addHelp(row.enable,"Allow on friendly targets","Offer this spell to friendly targets independently of your personal reminders.")
      addHelp(row.custom,"Override target refresh timing","Use a different refresh threshold for this spell. Leave unchecked to use the default target refresh above.")
      -- The longest track that fits, and a fixed field so the track stays put while it is dragged.
      row.threshold=compactSlider(row,0,1800,30,174,formatSeconds,function(slider,value)
        local def=slider:GetParent().def
        if def and B.db.targetBuffSeconds[def.key]~=nil then
          B.db.targetBuffSeconds[def.key]=value; B:InvalidateAura("target"); B:RequestRefresh("target rebuff threshold",0.08)
        end
      end)
      row.threshold:SetFieldWidth(78); row.threshold:SetPoint("TOPLEFT",414,-18)
      for _,direction in ipairs({-1,1}) do
        local delta=direction
        local arrow=arrowButton(row,"",delta<0 and 596 or 621,-12,24,function(btn)
          local current=btn:GetParent(); local other=f.targetRows[current.place+delta]
          if other and other:IsShown() then B:MoveTargetPriority(current.def.key,other.def.key) end
        end)
        local t=arrow:CreateTexture(nil,"ARTWORK"); t:SetPoint("CENTER"); T.Glyph(t,delta<0 and "up" or "down",12)
        addHelp(arrow,delta<0 and "Move earlier" or "Move later","Sets which buff your friendly target and Nearby players are offered first. Until you use the arrows, it follows My buffs.")
        if delta<0 then row.up=arrow else row.down=arrow end
      end
      row.order=CreateFrame("Frame",nil,row,"BackdropTemplate"); row.order:SetSize(26,24); row.order:SetPoint("TOPLEFT",648,-12)
      row.order:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"}); row.order:SetBackdropColor(1,1,1,.05); T.Round(row.order,5,"surface"); T.LockBorder(row.order,0,0,0,0)
      row.order:EnableMouse(true)
      row.order.text=row.order:CreateFontString(nil,"OVERLAY"); row.order.text:SetFontObject(T.fonts.Value); row.order.text:SetPoint("CENTER",0,0)
      addHelp(row.order,"Buff priority","Sets which buff your friendly target and Nearby players are offered first. Until you use the arrows, it follows My buffs.")
      f.targetRows[rowIndex]=row
    end
    row.def=b; row.place=rowIndex; row:ClearAllPoints(); row:SetPoint("TOPLEFT",0,-(rowIndex-1)*52); row:Show()
    row.up:SetEnabled(rowIndex>1); row.down:SetEnabled(rowIndex<#targetBuffs); row.order.text:SetText(tostring(rowIndex))
    row.enable:SetChecked(self:TargetBuffEnabled(b)); row.icon:SetTexture(buffIcon(b)); row.name:SetText(spellLabel(b)..(not learnedSpell(b) and (" ("..unlearnedText()..")") or ""))
    row.detail:SetText(not learnedSpell(b) and unlearnedText() or b.classWide and L("Party/raid member only") or L("Single-target spell"))
    -- Target choices are independent of personal reminders.
    local picker=b.kind~="blessing" and not b.classWide
    row.classes:SetShown(picker and true or false); row.detail:SetShown(not picker)
    if picker then row.classes:SetText(L("Classes: %s",self:TargetClassSummary(b))); fitButtonText(row.classes,150) end
    local custom=self.db.targetBuffSeconds[b.key]~=nil
    row.nearby:SetShown(self:ModuleOn("nearby")); row.nearby:SetChecked(self:NearbyBuffOffered(b))
    row.custom:SetChecked(custom)
    local seconds=self:TargetRebuffSeconds(b)
    -- Short buffs on targets wait until they wear off unless given their own timing (see B:Missing).
    if not custom then local duration=self:BuffDuration(b); if b.noTimer or (duration and duration<120) then seconds=0 end end
    row.threshold.silent=true; row.threshold:SetValue(seconds); row.threshold.valueText:SetText(formatSeconds(seconds)); row.threshold.silent=false
    if custom then row.threshold:Enable() else row.threshold:Disable() end
  end
  f.targetChild:SetHeight(math.max(1,#targetBuffs*52))

  if f.checkPage then self:UpdateCheckSettings() end
  if f.consumablesEnable then
    f.consumablesEnable:SetChecked(self:EditorSettings("consumables").consumablesEnabled==true); f.consumableRestPause:SetChecked(self:EditorSettings("consumables").consumablesPauseResting==true)
    if f.consumableHideEmpty then f.consumableHideEmpty:SetChecked(self:EditorSettings("consumables").consumableHideEmpty==true) end
    f.consumeBuild:Hide()
    if self.RebuildConsumableCache then self:RebuildConsumableCache(false) end
    for index,family in ipairs(self.ConsumableVisibleFamilies or {}) do
      local row=f.consumableRows[index]
      if row then
        row.enable:SetChecked(self.ConsumableFamilySelected and self:ConsumableFamilySelected(family,self:EditorSettings("consumables")) or false)
        local choice,icon=consumableChoiceLabel(family)
        row.choice:SetText(choice)
        local autoOrder=self.ConsumableAutoOrder and self:ConsumableAutoOrder(family,self:EditorSettings("consumables")) or "list"
        local pinned=self.ConsumableChoiceID and self:ConsumableChoiceID(family,self:EditorSettings("consumables"))
        row.orderNote:SetText((autoOrder~="list" and not pinned) and L("Auto order: %s",L(autoOrder=="smallest" and "Lowest stock first" or "Lowest level first")) or "")
        row.icon:SetTexture(icon or 134400)
        local preferred=self.PreferredConsumableItem and self:PreferredConsumableItem(family,self:EditorSettings("consumables"))
        local current=preferred and self:ConsumableCount(preferred.id) or 0
        row.inventory:SetText(current>0 and ("|cff88dd88"..L("%d in bags",current).."|r") or ("|cff9a9a9a"..L("No usable stock").."|r"))
        if self.ConsumableExplanation then
          -- Built when the tooltip opens, so it never shows stale buff state and costs nothing otherwise.
          local rowFamily=family
          row.consumableTooltip=function(s)
            if not GameTooltip then return end
            local text=B:ConsumableInventorySummary(rowFamily,20)
            if B:ItemEditScope("consumables")~=B:ActiveItemScope("consumables") or B:EditSpec()~=B:ActiveSpec() then text=text.."\n"..L("Current status is not shown while editing another setup.")
            else
              local explain=rowFamily.multi and B:ConsumableChecklistExplanation(rowFamily,B:EditorSettings("consumables")) or B:ConsumableExplanation(rowFamily,B:EditorSettings("consumables"))
              if A.Text(explain) and explain~="" then text=text.."\n\n"..explain end
            end
            T.Tooltip(s,L("Consumable stock and status"),text)
          end
          if not row.consumableTooltipHooked then
            row.consumableTooltipHooked=true
            row:HookScript("OnEnter",function(frame) frame.consumableTooltip(frame) end)
            row:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
          end
        else addHelp(row,"Supported items in bags",self:ConsumableInventorySummary(family,20)) end
        row.name:SetText(self:Text(family.name)..self:SpecTag("consumables",family))
        local active=self:ConsumableFamilyEnabled(family,self:EditorSettings("consumables"))
        row.threshold:Enable(); row.threshold:SetAlpha(1) -- refresh timing can always be set, whether or not the family is switched on
        local threshold=self:ConsumableThreshold(family,self:EditorSettings("consumables"))
        row.threshold.silent=true; row.threshold:SetValue(threshold); row.threshold.valueText:SetText(formatSeconds(threshold)); row.threshold.silent=false
        row.prev:ClearAllPoints(); row.prev:SetPoint("TOPLEFT",584,-4); row.prev:SetSize(86,26); row.prev:SetText(L("Choose"))
        row.prev:SetScript("OnClick",function() B:ChooseConsumable(family,row.prev,B:EditorContext("consumables")) end)
        row.prev:Show()
        if family.protectPresent then row.threshold:Hide(); row.threshold.valueText:Hide() end
        if index==#(self.ConsumableVisibleFamilies or {}) and f.consumeMoreToggle then f.consumeMoreToggle.Refresh() end
        local chosen=self:ConsumableChoiceID(family,self:EditorSettings("consumables"))
        if family.multi then
          local names,carried,first,ticked={},0,nil,{}
          local gearSelected,gearEquipped,bagSelected=0,0,0
          for _,child in ipairs(family.children or {}) do
            if self:ElixirTicked(child,self:EditorSettings("consumables")) then
              local item=child.items[1]; local info=self:ConsumableItemInfo(item.id,item)
              local name=(info and info.name) or item.name; local count=self:ConsumableCount(item.id)
              names[#names+1]=name
              if item.equippedSlot then
                gearSelected=gearSelected+1
                if self:ConsumableEquipped(item) then gearEquipped=gearEquipped+1 end
              else carried=carried+count; bagSelected=bagSelected+1 end
              first=first or (info and info.texture) or B:IconFor(item.id,item.useSpell,item.icon)
              ticked[#ticked+1]={name=name,count=count,icon=(info and info.texture) or B:IconFor(item.id,item.useSpell,item.icon),item=item}
            end
          end
          for j,b in ipairs(row.strip or {}) do
            local e=ticked[j]
            if e then
              b.tex:SetTexture(e.icon); b.tex:SetDesaturated(e.item.equippedSlot and not self:ConsumableEquipped(e.item) or e.count<1)
              b.title=e.name; b.body=self:ConsumableStockLabel(e.item,e.count); b:Show()
            else b.title=nil; b:Hide() end
          end
          if row.more then row.more:SetText(#ticked>#(row.strip or {}) and ("+"..(#ticked-#row.strip)) or "") end
          row.inventory:SetText(#ticked==0 and "" or carried>0 and ("|cff88dd88"..L("%d in bags",carried).."|r") or ("|cffffbb44"..L("Out of stock").."|r"))
          if gearSelected>0 then
            local gearText=gearEquipped>0 and L("Equipped: %d",gearEquipped) or L("not equipped")
            row.inventory:SetText((bagSelected>0 and ((carried>0 and L("%d in bags",carried) or L("Out of stock")).." · ") or "")..gearText)
          end
          row.choice:SetText(#names==0 and L("None selected") or L("%d selected",#names))
          row.icon:SetTexture(first or B.NoneIcon)
        elseif chosen then
          local count=self:ConsumableCount(chosen)
          row.inventory:SetText(count>0 and ("|cff88dd88"..L("%d in bags",count).."|r") or ("|cffffbb44"..L("Out of stock").."|r"))
        elseif family.explicitChoice then row.choice:SetText(L("Choose an item to track")); row.inventory:SetText(L("Not selected")) end
        local mode=self:ConsumableMode(family,self:EditorSettings("consumables"))
        T.Navigation(row.auto,mode=="auto"); T.Navigation(row.manual,mode=="manual")
        if mode=="manual" then
          local choice=row.choice:GetText() or ""
          if not chosen and not family.multi and not family.explicitChoice then choice=L("Automatic item selection") end
          row.choice:SetText(choice)
        end
        -- One line under the name: the item, then what is in the bags, then the Auto order note.
        do local parts={row.choice:GetText() or ""}; local st=row.inventory:GetText() or ""; local note=row.orderNote:GetText() or ""
          if st~="" then parts[#parts+1]=st end; if note~="" then parts[#parts+1]="|cff9a9a9a"..note.."|r" end
          row.choice:SetText(table.concat(parts,"  |cff6a6a6a·|r  ")); row.choice:SetWidth(490); row.choice:SetWordWrap(false); row.inventory:SetText(""); row.orderNote:SetText("") end
      end
    end
    local paused=false; for _ in pairs(self.effectPauses or {}) do paused=true; break end
    f.consumePauseStatus:SetText(paused and L("An effect was not observed. Its reminder is paused until you retry.") or "")

  end

  for _,choice in ipairs(self:ReminderFonts()) do if choice.key==self:NormalizeTextFontKey(self.db.labelFont) then f.fontButton:SetText(L(choice.name)) end end
  for _,choice in ipairs(self:ReminderColors()) do if choice.key==self.db.labelColor then f.colorButton:SetText(L(choice.name)) end end
  f.labelSizeButton:SetText(self:TextSizeLabel(self.db.labelSize))
  for _,v in ipairs(self:TextOutlineChoices()) do if v.key==self.db.labelOutline then f.labelOutlineButton:SetText(L(v.name)) end end
  f.labelGap.silent=true; f.labelGap:SetValue(self.db.labelGap); f.labelGap.silent=false
  f.bindingText:SetText(L("Current: %s",#self.db.keys>0 and table.concat(self.db.keys,", ") or L("none")))
  if f.nearbyBindingText then
    local keys=self.db.nearbyKeys or {}
    if #keys>0 then f.nearbyBindingText:SetText(L("Nearby key: %s",table.concat(keys,", ")))
    elseif self.db.nearbySeparateMacro==true then f.nearbyBindingText:SetText(L("Nearby uses its own action-bar slot."))
    else f.nearbyBindingText:SetText(L("Nearby key: none, Nearby uses your main binding")) end
  end
  self:UpdateReminderCoordinates()
  for _,pair in ipairs({{f.sizeEdit,self.db.size},{f.opacityEdit,math.floor(self.db.opacity*100+0.5)}}) do
    if not pair[1].unsaved and pair[1]:HasFocus()~=true then pair[1]:SetText(tostring(pair[2])) end
  end
  for _,choice in ipairs(self:SoundChoices()) do
    if choice.key==self.db.reminderSound then f.reminderSoundButton:SetText(L(choice.name)) end
    if f.supplySoundButton and choice.key==self.db.supplySound then f.supplySoundButton:SetText(L(choice.name)) end
    if f.campSoundButton and choice.key==self.db.campAlertSound then f.campSoundButton:SetText(L(choice.name)) end
    if f.socialSoundButton and choice.key==self.db.socialSound then f.socialSoundButton:SetText(L(choice.name)) end
    if f.cleanseSoundButton and choice.key==self.db.cleanseSound then f.cleanseSoundButton:SetText(L(choice.name)) end
  end
  f.channelButton:SetText(L(self.db.soundChannel=="Master" and L("Master") or L("Sound effects")))
  f.minimapCheck:SetChecked(not self.db.minimap.hide)
  f.brokerCheck:SetChecked(self.db.brokerEnabled)
  f.soundInterval.silent=true; f.soundInterval:SetValue(self.db.soundInterval); f.soundInterval.silent=false
  f.statusText:SetText(self:FriendlyStatus())
  if self.action then f.statusText:SetTextColor(.56,.88,.72) else f.statusText:SetTextColor(unpack(T.muted)) end
  if self.appearancePreview and self.appearancePreview:IsShown() then self:PreviewAppearance() end
  self:UpdateCampingOptions()
  f.showReminderCheck:SetChecked(self.db.showReminder); f.soundCheck:SetChecked(self.db.sound); f.effectButton:SetText(L(({none="Effect: None",soft="Effect: Soft glow",pulse="Effect: Pulse",pixel="Effect: Pixel border",autocast="Effect: Sparkles",proc="Effect: Spell glow",shine="Effect: Shine",ripple="Effect: Ripple",bounce="Effect: Bounce",orbit="Effect: Orbit"})[self:IconEffectStyle()] or "Effect: Soft glow")); f.effectColorButton:SetText(L(({gold="Colour: Gold",cyan="Colour: Cyan",green="Colour: Green",red="Colour: Red",white="Colour: White"})[self.db.effectColor] or "Colour: Gold")); f.effectSpeedButton:SetText(L(({slow="Speed: Slow",normal="Speed: Normal",fast="Speed: Fast"})[self.db.effectSpeed] or "Speed: Normal"))
  f.buffNameCheck:SetChecked(self.db.showBuffName); f.targetNameCheck:SetChecked(self.db.showTargetName)
  f.timerCheck:SetChecked(self.db.showTimer); f.groupBadgeCheck:SetChecked(self.db.showGroupBadge)
  if f.effectUrgency then f.effectUrgency:SetChecked(self.db.effectUrgency==true); f.effectOnce:SetChecked(self.db.effectOnce==true) end
  f.profileCheck:SetChecked(self.profileEnabled==true)
  local playerClass=A.Class("player")
  if f.smartShift then f.smartShift:SetShown(playerClass=="DRUID" or playerClass=="SHAMAN"); f.smartShift:SetChecked(self.db.smartShift==true) end
  if f.buffSwitchRow then
    local two=playerClass=="DRUID" or playerClass=="SHAMAN"
    f.buffSwitchRow:SetHeight(two and 76 or 44); f.buffSwitchCard:SetHeight(two and 76 or 44)
    f.buffScroll:SetPoint("BOTTOMLEFT",12,two and 96 or 64)
  end
  if f.bgRecovery then f.bgRecovery:SetChecked(self.db.bgSelfRecovery==true) end
  if f.combatExpiry then
    f.combatExpiry:SetChecked(self.db.combatExpiry==true)
  end

  if f.weaponEnable then
    local weaponClass=self.WeaponReminderClass and self:WeaponReminderClass()
    f.weaponSectionHeading:SetText(L(weaponClass and "Poisons / class imbues" or "Hands to maintain")); T.SectionTitle(f.weaponSectionHeading)
    -- Classes without imbues choose their hands directly beside the coating rows.
    local function place(control,x,y) control:ClearAllPoints(); control:SetPoint("TOPLEFT",x,y) end
    -- 1.32 recipe: cards stack under the banner with one 10 px gap, rows 36 apart, everything visible.
    -- The resting choice is the first row under the spec switch, in the same place on Consumables and Weapons; the mode card follows.
    place(f.weaponRestTile,12,-52); f.weaponRestPause:ClearAllPoints(); f.weaponRestPause:SetPoint("TOPLEFT",f.weaponRestTile,"TOPLEFT",6,-6)
    T.CardShown(f.weaponAppCard,false)
    local classY=-98
    local classH=weaponClass=="ROGUE" and 118 or 84 -- rows end 10 above the card edge
    local coatingY=weaponClass and classY-classH-10 or classY
    place(f.weaponClassCard,12,classY); f.weaponClassCard:SetHeight(classH); place(f.weaponSectionHeading,48,classY-16)
    place(f.coatingCard,12,coatingY); place(f.coatingHeading,48,coatingY-16)
    T.CardShown(f.weaponClassCard,weaponClass~=nil)
    f.weaponSectionHeading:SetShown(weaponClass~=nil)
    for _,h in ipairs({f.weaponSectionHeading}) do if type(h.sectionIcon)~="function" and h.sectionIcon then h.sectionIcon:SetShown(weaponClass~=nil) end; if type(h.sectionRule)~="function" and h.sectionRule then h.sectionRule:SetShown(weaponClass~=nil) end end
    -- Classes that cannot dual-wield skip the Off hand row, unless an off-hand weapon is equipped.
    local dualClasses={ROGUE=true,WARRIOR=true,HUNTER=true,SHAMAN=true,DEATHKNIGHT=true}
    local offAllowed=dualClasses[A.Class("player") or ""]==true
    if not offAllowed and type(GetInventoryItemID)=="function" and type(GetItemInfoInstant)=="function" then
      local id=GetInventoryItemID("player",17)
      if type(id)=="number" then local _,_,_,_,_,classID=GetItemInfoInstant(id); offAllowed=classID==2 end
    end
    f.coatingCard:SetHeight(offAllowed and 118 or 84)
    for i,hand in ipairs({"main","off"}) do
      place(f.coatingPickers[hand],180,coatingY-44-(i-1)*36)
      place(f.coatingHandLabels[hand],34,coatingY-50-(i-1)*36)
      f.coatingHandLabels[hand]:SetShown(weaponClass~=nil and (hand=="main" or (weaponClass=="ROGUE" and offAllowed)))
    end
    f.coatingPickers.off:SetShown(offAllowed)
    place(f.weaponMain,34,weaponClass and classY-45 or coatingY-41)
    -- Only Rogues have a second class-imbue row. Other classes maintain the
    -- off-hand beside its oil/stone choice, inside that card rather than its header.
    place(f.weaponOff,34,weaponClass=="ROGUE" and classY-81 or coatingY-77)
    for i,hand in ipairs({"main","off"}) do if f.weaponPickers[hand] then place(f.weaponPickers[hand],180,classY-44-(i-1)*36) end end
    f.weaponOff:SetShown(offAllowed)
    local timingY=coatingY-(offAllowed and 118 or 84)-10
    -- The timing card has two rows now (Refresh slider + Replace / Skip switches); situation tabs live in the top bar.
    place(f.weaponTimingCard,12,timingY); f.weaponTimingCard:SetHeight(110); place(f.weaponTimingLabel,34,timingY-48)
    place(f.weaponTimingTitle,48,timingY-16); f.weaponTimingTitle:SetWidth(640); T.SectionTitle(f.weaponTimingTitle); f.weaponTimingTitle:Show()
    place(f.weaponTiming,250,timingY-44); place(f.weaponReplace,34,timingY-80); place(f.weaponSkipEmpty,408,timingY-80)
    local function tile(t,x,y) t:ClearAllPoints(); t:SetPoint("TOPLEFT",x,y) end
    local W=f.weaponTiles
    tile(W.timing,22,timingY-36); tile(W.replace,22,timingY-74); tile(W.rest,400,timingY-74); if W.skip then T.CardShown(W.skip,false) end
    T.CardShown(W.main,weaponClass~=nil); T.CardShown(W.off,weaponClass=="ROGUE")
    T.CardShown(W.coatMain,true); T.CardShown(W.coatOff,offAllowed)
    tile(W.coatMain,22,coatingY-42); tile(W.coatOff,22,coatingY-78)
    local weaponMore=true
    place(f.weaponStatus,16,timingY-124); f.weaponStatus:SetWidth(520); place(f.weaponRetry,550,timingY-118)
    for _,note in ipairs({f.weaponPoisonHint,f.weaponHandsHint,f.weaponModeHint}) do if note then note:Hide() end end
    for _,control in ipairs({f.weaponHint,f.weaponEnable,f.weaponApply,f.weaponMain,f.weaponTimingLabel,f.weaponTiming,f.weaponReplace,f.weaponStatus}) do control:Show() end
    T.CardShown(f.weaponTimingCard,weaponMore)
    for _,control in ipairs({f.weaponTimingLabel,f.weaponTiming,f.weaponTiming and f.weaponTiming.valueText,f.weaponReplace,f.weaponRestPause,f.weaponSkipEmpty}) do
      if control then control:SetShown(weaponMore) end
    end
    for _,key in ipairs({"timing","replace","rest"}) do if W[key] then T.CardShown(W[key],weaponMore) end end
    for _,pick in pairs(f.weaponPickers) do pick:SetShown(weaponClass~=nil); pick.menu:Hide() end
    f.weaponEnable:SetChecked(self:EditorSettings("weapons").weaponReminder==true); f.weaponApply:SetText(L(self:EditorSettings("weapons").weaponApply and "Remind and apply" or "Remind only"))
    f.weaponModeHint:SetText(L(self:EditorSettings("weapons").weaponApply and "Your scroll or click applies the selected weapon buff, out of combat." or "Alerts only: apply weapon buffs manually. Your preferences remain saved."))
    f.weaponMain:SetChecked(self:EditorSettings("weapons").weaponMainHand~=false); f.weaponOff:SetChecked(self:EditorSettings("weapons").weaponOffHand~=false)
    f.weaponReplace:SetChecked(self:EditorSettings("weapons").weaponReplace==true); f.weaponRestPause:SetChecked(self:EditorSettings("weapons").weaponsPauseResting==true); f.weaponSkipEmpty:SetChecked(self:EditorSettings("weapons").weaponSkipEmpty==true)
    f.weaponOff:SetShown(offAllowed)
    f.weaponTiming.silent=true; f.weaponTiming:SetValue(self:EditorSettings("weapons").weaponSeconds); f.weaponTiming.valueText:SetText(formatSeconds(self:EditorSettings("weapons").weaponSeconds)); f.weaponTiming.silent=false
    local status=self:WeaponReminderSummary(true)
    f.weaponStatus:SetText(status=="disabled" and L("Weapon reminders are off") or status)
    for hand,pick in pairs(f.weaponPickers) do
      pick:SetShown(weaponClass~=nil and (hand=="main" or weaponClass=="ROGUE"))
      local handKey=hand; local selected=self:WeaponPreference(hand,self:EditorSettings("weapons"))
      pick:SetText(selected and selected.name or L("Choose preferred buff"))
      local src=selected and self:WeaponChoiceSource(selected)
      local preferredIcon=selected and self:WeaponChoiceIcon(selected)
      pick.icon:SetTexture(src and src.icon or preferredIcon or (selected and B.QuestionIcon) or B.NoneIcon)
      for _,row in ipairs(pick.menu.rows) do row:Hide() end
      local choices={{name=B:ItemImbueClass(weaponClass) and L("None") or L("None (manual missing-buff alert)")}}
      for _,choice in ipairs(self.WeaponChoices) do if choice.class==weaponClass then choices[#choices+1]=choice end end
      for i,choice in ipairs(choices) do
        local choiceKey=choice.key
        local row=pick.menu.rows[i]
        if not row then row=flatButton(pick.menu.child,"",0,-(i-1)*28,466,function(control)
          if A.Combat() then return end
          B:EditorSettings("weapons").weaponChoices[control.hand]=control.choice
          if B:ItemEditScope("weapons")=="everywhere" and type(B.db.smartPreset)=="table" and type(B.db.smartPreset.managed)=="table" then B.db.smartPreset.managed["weapon:"..control.hand]=nil end
          B.weaponPending=nil; B:InvalidateSupplies(false); B:RequestRefresh("weapon preference",0); B:Options()
        end); row.icon=row:CreateTexture(nil,"ARTWORK"); row.icon:SetSize(18,18); row.icon:SetPoint("LEFT",6,0); row.icon:SetTexCoord(.08,.92,.08,.92); pick.menu.rows[i]=row end
        row.hand=handKey; row.choice=choiceKey
        local source,why=self:WeaponChoiceSource(choiceKey and choice or nil)
        if not choiceKey then why=nil end
        local icon=source and source.icon or (choiceKey and self:WeaponChoiceIcon(choice))
        row.icon:SetTexture(icon or (choiceKey and B.QuestionIcon) or B.NoneIcon)
        local incompatible=choiceKey and B:ItemImbueClass(choice.class) and B:CoatingWeaponMatches(16,choice)~=true
        row:SetText(choice.name..(choiceKey and (incompatible and L(" (incompatible weapon)") or source and (source.count and L(" (in bags: %d)",source.count) or L(" (learned)")) or L(" (unavailable)")) or "")); fitButtonText(row,420); row:Show()
        row.searchCoverageId="weap.main"
        addHelp(row,choice.name,L(weaponHint(why) or "Select this buff for this hand. Highest available rank is used.")..(choice.coating and "\n\n"..L("Uses the same slot as oils and sharpening stones. If you also choose one that fits this weapon, BuffTap uses the oil or stone.") or ""))
      end
      pick.menu.child:SetHeight(#choices*28)
    end

    for hand,pick in pairs(f.coatingPickers) do
      pick.menu:Hide()
      local selected=self:CoatingPreference(hand,self:EditorSettings("weapons"))
      local src=selected and self:WeaponChoiceSource(selected)
      pick:SetText(selected and (selected.autoKey and L(selected.autoName)..(src and L(" (currently: %s)",src.name) or "") or selected.name) or L("None")); fitButtonText(pick,420)
      -- With nothing chosen the row keeps a quiet stone icon, so the dropdown reads like its neighbours.
      pick.icon:Show(); pick.icon:SetAlpha(1)
      pick.icon:SetTexture(src and src.icon or (selected and self:WeaponChoiceIcon(selected)) or (selected and B.QuestionIcon) or B.NoneIcon)
      local choices={{name=L("None")}}
      for _,choice in ipairs(self.CoatingAutoChoices) do choices[#choices+1]=choice end
      for _,choice in ipairs(self.CoatingChoices) do choices[#choices+1]=choice end
      for i,choice in ipairs(choices) do
        local row=pick.menu.rows[i]
        if not row then
          row=flatButton(pick.menu.child,"",0,-(i-1)*28,466,function(control)
            if A.Combat() then return end
            B:EditorSettings("weapons").weaponCoatings[control.hand]=control.choice; B.weaponPending=nil; B:InvalidateSupplies(false); B:RequestRefresh("coating preference",0); B:Options()
          end)
          row.icon=row:CreateTexture(nil,"ARTWORK"); row.icon:SetSize(18,18); row.icon:SetPoint("LEFT",6,0); row.icon:SetTexCoord(.08,.92,.08,.92); pick.menu.rows[i]=row
        end
        row.hand=hand; row.choice=choice.key
        local slot=hand=="main" and 16 or 17
        -- Auto rows describe the member they would use right now for this hand.
        local item=choice.auto and self:ResolveCoatingAuto(choice,slot) or choice
        local source,why,empty
        if choice.key then source,why,empty=self:WeaponChoiceSource(item) end
        local matches=choice.key and self:CoatingWeaponMatches(slot,item)
        local status
        if not choice.key then status=""
        elseif matches~=true then status=L(" (incompatible weapon)")
        elseif choice.auto then status=source and L(" (currently: %s)",source.name) or empty and L(" (none in bags)") or L(" (unavailable)")
        else status=source and L(" (uses: %d)",source.count) or L(" (unavailable)") end
        row:SetText((choice.auto and L(choice.name) or choice.name)..status); fitButtonText(row,420)
        row.icon:SetTexture(source and source.icon or (choice.key and self:WeaponChoiceIcon(item)) or (choice.key and B.QuestionIcon) or B.NoneIcon)
        row.searchCoverageId="weap.coating"
        -- "None" has no source to explain, auto rows explain their group, and only multi-rank stones pick a rank.
        local help=not choice.key and "No oil or stone for this hand. BuffTap will not remind you or offer one here. Class weapon buffs such as poisons are not affected."
          or choice.auto and choice.help
          or weaponHint(why) or (#choice.ranks>1 and "Choose this temporary coating. Highest carried usable stone rank is selected. Other enchant categories are preserved." or "Choose this temporary coating. Other enchant categories are preserved.")
        addHelp(row,choice.name,help)
      end
      pick.menu.child:SetHeight(#choices*28)
    end
  end
  for _,r in ipairs(f.buffRows) do r:Hide() end
  local list=logicalBuffs(); local visible=0; local buffRowY=0
  for _,b in ipairs(list) do
    visible=visible+1
    local row=f.buffRows[visible]
    if not row then
      row=CreateFrame("Frame",nil,f.buffChild,"BackdropTemplate"); row:SetSize(692,54)
      row:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"}); row:SetBackdropColor(unpack(T.card)); T.Row(row,8)
      row.check=check(row,"",14,-15,function(s)
        local parent=s:GetParent(); local def=parent.def
        if def and not A.Combat() then B:EditorSettings("buffs").buffs[def.key]=s:GetChecked()==true; B:RequestRefresh("buff toggle",0); B:QueuePlaces(.2); if B.UpdateNavStatus then B:UpdateNavStatus() end end
        if parent.applyDim then parent.applyDim(s:GetChecked()==true) end
      end)
      row.icon=row:CreateTexture(nil,"ARTWORK"); row.icon:SetSize(34,34); row.icon:SetPoint("TOPLEFT",46,-10)
      row.name=label(row,"",90,-9,"GameFontHighlight",186); row.name:SetWordWrap(false)
      row.groupIcon=row:CreateTexture(nil,"ARTWORK"); row.groupIcon:SetSize(16,16); row.groupIcon:SetPoint("TOPLEFT",90,-30)
      row.detail=label(row,"",112,-27,"GameFontDisableSmall",170)
      row.rebuff=compactSlider(row,0,600,5,166,formatSeconds,function(slider,value)
        local parent=slider:GetParent(); local def=parent.def
        if def then
          B:EditorSettings("buffs").buffSeconds[def.key]=value
          if parent.default then parent.default:Show() end
          B:RequestRefresh("buff rebuff threshold",0.08)
        end
      end)
      row.rebuff:SetPoint("TOPLEFT",284,-19)
      row.default=button(row,L("Default"),456,-14,58,function(btn)
        local def=btn:GetParent().def
        if def and not A.Combat() then B:EditorSettings("buffs").buffSeconds[def.key]=nil; B:RequestRefresh("rebuff default",0); B:Options() end
      end)
      addHelp(row.default,"Use default timing","Remove this buff's custom refresh time and use its automatic timing. Buff choices and priorities stay unchanged.")
      row.sound=button(row,"",566,-16,24,function(btn,mouseButton)
        local def=btn:GetParent().def
        if mouseButton=="RightButton" then if def then B:OpenBuffSoundEditor("personal",def) end; return end
        if def and B:SetBuffAlertEnabled("personal",def,not B:BuffAlertEnabled("personal",def)) then B:Options() end
      end)
      row.sound:RegisterForClicks("LeftButtonUp","RightButtonUp")
      row.sound:SetHeight(24)
      row.sound.glyph=row.sound:CreateTexture(nil,"ARTWORK"); row.sound.glyph:SetSize(16,16); row.sound.glyph:SetPoint("CENTER")
      row.sound:SetScript("OnEnter",function(btn) if btn:GetParent().def then T.Tooltip(btn,L("Personal reminder sound"),B:BuffAlertTooltip("personal",btn:GetParent().def)) end end)
      row.sound:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
      row.chargeLabel=label(row,L("Refresh at charges"),90,-61,"GameFontDisableSmall",180)
      row.charges=selector(row,L("Off"),284,-53,196,function()
        return {{key=0,name=L("Off")},{key=1,name=L("1 charge remaining")},{key=2,name=L("2 charges remaining")}}
      end,function(value)
        local def=row.def
        if def and not A.Combat() then
          B:EditorSettings("buffs").buffCharges[def.key]=value
          B:RequestRefresh("shield charge preference",0)
        end
      end)
      row.dungeonTank=check(row,L("Only as dungeon tank"),90,-52,function(control)
        if A.Combat() then control:SetChecked(B.db.righteousFuryDungeonTank==true); return end
        B.db.righteousFuryDungeonTank=control:GetChecked()==true
        B:RequestRefresh("dungeon tank preference",0)
      end)
      addHelp(row.dungeonTank,"Only as dungeon tank","Remind for Righteous Fury only in a five-player dungeon when your assigned role is Tank.")
      addHelp(row.charges,"Refresh at charges","Optional extra refresh trigger for this shield, outside combat. Off keeps time-based behavior. Unreadable or zero stack values are never assumed to mean low charges. Solo, Party and Raid can differ.")
      for _,direction in ipairs({-1,1}) do
        local delta=direction
        local arrow=arrowButton(row,"",delta<0 and 600 or 626,-15,24,function(btn)
          if A.Combat() then return end
          local current=btn:GetParent().def; local list=logicalBuffs()
          for i,def in ipairs(list) do if current and def.key==current.key and list[i+delta] then B:MoveBuffPriority(def.key,list[i+delta].key); return end end
        end)
        local t=arrow:CreateTexture(nil,"ARTWORK"); t:SetPoint("CENTER"); T.Glyph(t,delta<0 and "up" or "down",12)
        addHelp(arrow,delta<0 and "Move earlier" or "Move later","Move this buff earlier or later in the list. Priority numbers update automatically.")
        if delta<0 then row.up=arrow else row.down=arrow end
      end
      -- Rank badge: read-only. The arrows are the one way to reorder.
      row.order=CreateFrame("Frame",nil,row,"BackdropTemplate"); row.order:SetSize(28,24); row.order:SetPoint("TOPLEFT",656,-15)
      row.order:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"}); row.order:SetBackdropColor(1,1,1,.05); T.Round(row.order,5,"surface"); T.LockBorder(row.order,0,0,0,0)
      row.order:EnableMouse(true)
      row.order.text=row.order:CreateFontString(nil,"OVERLAY"); row.order.text:SetFontObject(T.fonts.Value); row.order.text:SetPoint("CENTER",0,0)
      addHelp(row.order,"Buff priority","Lower numbers are checked first. Use the arrows to move a buff earlier or later.")
      row.applyDim=function(on)
        local alpha=on and 1 or .5
        for _,part in ipairs({row.icon,row.name,row.detail,row.groupIcon,row.rebuff,row.default,row.up,row.down,row.order,row.chargeLabel,row.charges,row.dungeonTank}) do if part then part:SetAlpha(alpha) end end
      end
      f.buffRows[visible]=row
    end
    local shield=b.key=="lightning-shield" or b.key=="water-shield"
    local righteousFury=b.key=="righteous-fury"
    local expanded=shield or righteousFury
    row.def=b; row:ClearAllPoints(); row:SetPoint("TOPLEFT",0,-buffRowY); row:SetHeight(expanded and 86 or 54)
    buffRowY=buffRowY+(expanded and 92 or 60)
    row.dungeonTank:SetShown(righteousFury)
    row.dungeonTank:SetChecked(self.db.righteousFuryDungeonTank==true)
    row:Show(); row.check:SetChecked(self:Enabled(b,self:EditorSettings("buffs"))); row.name:SetText(spellLabel(b)..self:SpecTag("buffs",b)); row.icon:SetTexture(buffIcon(b))
    row.chargeLabel:SetShown(shield); row.charges:SetShown(shield)
    local chargeLimit=self:ShieldChargeLimit(b,self:EditorSettings("buffs"))
    row.charges:SetText(chargeLimit==0 and L("Off") or chargeLimit==1 and L("1 charge remaining") or L("2 charges remaining"))
    local groupName=pairedGroupName(b)
    if b.groupKey then
      local groupDef=self:FindBuff(b.groupKey)
      row.groupIcon:SetTexture(groupDef and buffIcon(groupDef) or 134400); row.groupIcon:Show()
      row.detail:ClearAllPoints(); row.detail:SetPoint("TOPLEFT",112,-29); row.detail:SetText((groupName or L("Group version")).."  -  "..L("group spell"))
    else
      row.groupIcon:Hide(); row.detail:ClearAllPoints(); row.detail:SetPoint("TOPLEFT",90,-29)
      row.detail:SetText(b.underwater and L("Reminds when underwater") or b.permanent and L("No timer. Reminds when it is off") or b.noTimer and L("Reminds when it wears off") or b.kind=="self" and L("Self buff") or L("Single-target buff"))
    end
    if not learnedSpell(b) then
      row.groupIcon:Hide(); row.detail:ClearAllPoints(); row.detail:SetPoint("TOPLEFT",90,-29); row.detail:SetText(unlearnedText())
    elseif b.groupKey and not learnedSpell(self:FindBuff(b.groupKey)) then
      local groupDef=self:FindBuff(b.groupKey)
      row.detail:SetText((groupName or (groupDef and spellLabel(groupDef)) or L("group spell"))..": "..unlearnedText())
    end
    T.SoundSpeaker(row.sound,self:BuffAlertEnabled("personal",b))
    row.up:SetEnabled(visible>1); row.down:SetEnabled(visible<#list)
    row.order.text:SetText(tostring(visible))
    -- Without its own timing, show what the buff really gets: its length decides (see DefaultRebuffSeconds).
    local settings=self:EditorSettings("buffs"); local own=type(settings.buffSeconds[b.key])=="number"
    local threshold=own and self:RebuffSeconds(b,settings) or self:DefaultRebuffSeconds(b,settings.seconds)
    row.rebuff.silent=true; row.rebuff:SetValue(threshold); row.rebuff.valueText:SetText(formatSeconds(threshold)); row.rebuff.silent=false
    -- Stances such as Aquatic Form have no duration, so there is nothing to time.
    row.rebuff:SetShown(not (b.stance or b.noTimer))
    -- Default only appears when this buff has its own timing.
    row.default:SetShown(not (b.stance or b.noTimer) and type(self:EditorSettings("buffs").buffSeconds[b.key])=="number")
    row.applyDim(row.check:GetChecked()==true)
  end
  f.emptyBuffs:SetShown(visible==0)
  f.buffChild:SetHeight(math.max(1,buffRowY))
  if f.diagVersion then f.diagVersion:SetText("BuffTap v"..tostring(self.version or "unknown")) end
  if f.pvpProtection then f.pvpProtection:SetChecked(self.db.pvpProtection==true) end
  if f.diagHideNames then f.diagHideNames:SetChecked(self.reportHideNames~=false); f.diagPauseNotes:SetChecked(self.db.pauseNotes~=false) end
  if f.diagText and not f.diagText:HasFocus() then
    local text=self:ReportText("live",self.reportHideNames~=false)
    f.diagText.snapshotText=text; f.diagText:SetText(text)
    f.resizeDiagnostics()
  end
  self:UpdateRefinedOptions(); self:UpdateGroupCapabilityOptions(); self:UpdateClassAwarePages(); self:RefreshGroupSpellPopup(); self:RefreshSoloVersionPopup()
  -- Reopening must show the active page again even if something hid it while the window was closed.
  if f.activeTab and f.pages[f.activeTab] and not f.pages[f.activeTab]:IsShown() then
    for i,p in ipairs(f.pages) do p:SetShown(i==f.activeTab) end
  end
  f:Show(); f:Raise(); self:UpdateOptionsPreviews()
end


function B:UpdateCampingOptions(state)
  local f=self.options
  if not f or not f.campingPage then return end
  state=state or self:CampingState()
  local camp=state.globalUnknown or state.campUnknown
  local bag=state.globalUnknown or state.bagUnknown
  f.campingStatus:SetText(L("Camp benefits").."\n"..(camp and L("Unavailable") or state.active and (state.remaining and formatSeconds(state.remaining) or L("active")) or L("missing")))
  f.sleepingStatus:SetText(L("Sleeping bag XP").."\n"..(bag and L("Unavailable") or state.bagNotNeeded and L("not needed") or state.bagActive and (tostring(state.bagStacks).."/3"..(state.bagRemaining and " - "..formatSeconds(state.bagRemaining) or "")) or L("missing")))
  f.campingEnable:SetChecked(self.db.campReminder); f.campingSound:SetChecked(self.db.campSound); f.campingAnywhere:SetChecked(self.db.campAnywhere); f.campingTrack:SetChecked(self.db.campTrackBenefits); f.sleepingTrack:SetChecked(self.db.campTrackBag)
  f.campingWarning:SetText(L(self.db.campWarning==60 and "Warn: 1 minute" or self.db.campWarning==600 and "Warn: 10 minutes" or "Warn: 5 minutes"))
  for _,entry in ipairs({{f.campingSize,self.db.campSize},{f.campingOpacity,math.floor(self.db.campOpacity*100+.5)}}) do entry[1].silent=true; entry[1]:SetValue(entry[2]); entry[1].silent=false end
  f.campingEffect:SetText(L(({none="Effect: None",soft="Effect: Soft glow",pulse="Effect: Pulse",pixel="Effect: Pixel border",autocast="Effect: Sparkles",proc="Effect: Spell glow",shine="Effect: Shine",ripple="Effect: Ripple",bounce="Effect: Bounce",orbit="Effect: Orbit"})[self.db.campEffectStyle] or "Effect: Soft glow"))
  f.campingColor:SetText(L(({gold="Colour: Gold",cyan="Colour: Cyan",green="Colour: Green",red="Colour: Red",white="Colour: White"})[self.db.campEffectColor] or "Colour: Gold"))
  f.campingSpeed:SetText(L(({slow="Speed: Slow",normal="Speed: Normal",fast="Speed: Fast"})[self.db.campEffectSpeed] or "Speed: Normal"))
  f.campingCountdown:SetChecked(self.db.campShowCountdown); f.campingStacks:SetChecked(self.db.campShowStacks)
  for _,v in ipairs(self:ReminderFonts(self.db.campTextFont)) do if v.key==self:NormalizeTextFontKey(self.db.campTextFont) then f.campingTextFont:SetText(L(v.name)) end end
  for _,v in ipairs(self:ReminderColors(true)) do if v.key==self.db.campTextColor then f.campingTextColor:SetText(L(v.name)) end end
  f.campingTextSize:SetText(self:TextSizeLabel(self.db.campTextSize))
  for _,v in ipairs(self:TextOutlineChoices()) do if v.key==self.db.campTextOutline then f.campingTextOutline:SetText(L(v.name)) end end
  f.campingTextGap.silent=true; f.campingTextGap:SetValue(self.db.campTextGap); f.campingTextGap.silent=false
  local paused=self.campSnoozeSession or (self.campSnoozeUntil and self.campSnoozeUntil>GetTime())
  local reminderPaused=self.ReminderPauseReason and self:ReminderPauseReason()
  f.campingPause:SetText(L(paused and "Camp reminder snoozed" or reminderPaused and "Camp reminder paused" or not self.db.campReminder and "Camp reminders are off" or "Camp reminder ready")); f.campingResume:SetShown(paused or false)
end

function B:PreviewAppearance()
  if A.Combat() then return end
  local cards=self:CardsOn()
  local f=self[cards and "cardAppearancePreview" or "iconAppearancePreview"]
  if self.appearancePreview and self.appearancePreview~=f then self.appearancePreview:Hide() end
  if cards then
    if not f then
      f=CreateFrame("Frame",nil,UIParent); self.cardAppearancePreview=f
      f:SetFrameStrata("FULLSCREEN_DIALOG"); f:EnableMouse(true); f:SetClampedToScreen(true)
      f:SetScript("OnMouseDown",function() f:Hide() end)
      f:SetScript("OnHide",function() B:HideCardPreview(f) end)
      f:RegisterEvent("PLAYER_REGEN_DISABLED"); f:SetScript("OnEvent",function() f:Hide() end)
    end
    self.appearancePreview=f
    local w,h,scale=self:CardFootprint(); f:SetSize(w,h)
    f:ClearAllPoints(); f:SetPoint("CENTER",UIParent,"CENTER",self:ReminderPosition())
    self:CardPreview(f,scale,nil,0); f:Show()
    return
  end
  if not f then
    f=CreateFrame("Frame",nil,UIParent,"BackdropTemplate"); self.iconAppearancePreview=f
    f:SetFrameStrata("FULLSCREEN_DIALOG"); f:EnableMouse(true)
    f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12})
    f:SetBackdropColor(0.03,0.04,0.05,1)
    f.icon=f:CreateTexture(nil,"ARTWORK"); f.icon:SetPoint("TOPLEFT",4,-4); f.icon:SetPoint("BOTTOMRIGHT",-4,4); f.icon:SetTexture(ICON_PATH)
    f.glow=f:CreateTexture(nil,"OVERLAY"); f.glow:SetAllPoints(); f.glow:SetTexture("Interface\\Buttons\\CheckButtonHilight"); f.glow:SetBlendMode("ADD")
    f.pulseAnimation=f.glow:CreateAnimationGroup()
    if f.pulseAnimation then
      local animation=f.pulseAnimation:CreateAnimation("Alpha")
      animation:SetFromAlpha(1); animation:SetToAlpha(0.45); animation:SetDuration(0.7); animation:SetOrder(1)
      local second=f.pulseAnimation:CreateAnimation("Alpha")
      second:SetFromAlpha(0.45); second:SetToAlpha(1); second:SetDuration(0.7); second:SetOrder(2)
      f.pulseAnimation:SetLooping("REPEAT")
    end
    f.nameLabel=label(f,L("Reminder"),0,18,"GameFontHighlightSmall"); f.nameLabel:ClearAllPoints(); f.nameLabel:SetPoint("BOTTOM",f,"TOP",0,5)
    f.recipient=label(f,L("Recipient"),0,-self.db.size-6,"GameFontHighlightSmall")
    f.timer=label(f,"",4,-4,"GameFontHighlightSmall"); f.timer:ClearAllPoints(); f.timer:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-3,3); f.timer:SetJustifyH("RIGHT")
    f.count=label(f,"3+",4,-self.db.size+16,"GameFontHighlightSmall")
    f:SetScript("OnMouseDown",function() f:Hide() end)
    f:SetScript("OnHide",function() B:StopIconEffect(f) end)
    f:RegisterEvent("PLAYER_REGEN_DISABLED"); f:SetScript("OnEvent",function() f:Hide() end)
    addHelp(f,L("Preview appearance"),L("Move icon opens a safe preview that cannot cast spells."))
  end
  self.appearancePreview=f
  f:SetSize(self.db.size,self.db.size); f:SetAlpha(self.db.opacity); f:ClearAllPoints(); f:SetPoint("CENTER",UIParent,"CENTER",self.db.x,self.db.y)
  f.nameLabel:SetShown(self.db.showBuffName); f.recipient:SetShown(self.db.showTargetName)
  f.recipient:ClearAllPoints(); f.recipient:SetPoint("TOP",f,"BOTTOM",0,-5)
  f.timer:SetText(L("%d sec",30)); f.timer:SetShown(self.db.showTimer)
  f.count:ClearAllPoints(); f.count:SetPoint("TOPLEFT",f,"TOPLEFT",4,-3); f.count:SetShown(self.db.showGroupBadge)
  if self.ApplyReminderStyle then self:ApplyReminderStyle(f) end
  self:ApplyIconEffect(f,true)
  f:Show()
end

function B:MoveAnchor()
  if A.Combat() then return end
  if not self.anchor then
    local f=CreateFrame("Frame",nil,UIParent,"BackdropTemplate"); self.anchor=f
    f:SetFrameStrata("DIALOG"); f:EnableMouse(true); f:SetMovable(true); f:SetClampedToScreen(true); f:RegisterForDrag("LeftButton")
    f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12}); f:SetBackdropColor(0.02,0.08,0.14,0.88)
    local icon=f:CreateTexture(nil,"ARTWORK"); icon:SetPoint("TOPLEFT",4,-4); icon:SetPoint("BOTTOMRIGHT",-4,4); icon:SetTexture(ICON_PATH)
    local shade=f:CreateTexture(nil,"OVERLAY"); shade:SetAllPoints(); shade:SetColorTexture(0,0,0,0.22)
    local txt=f:CreateFontString(nil,"OVERLAY",T.FontName("GameFontNormalSmall")); txt:SetPoint("CENTER"); txt:SetText(L("DRAG"))
    f:SetScript("OnDragStart",f.StartMoving)
    f:SetScript("OnDragStop",function(s)
      s:StopMovingOrSizing(); if not A.Combat() then local x,y=s:GetCenter(); local cx,cy=UIParent:GetCenter(); B.db.x=x-cx; B.db.y=y-cy; B.appearance=nil; B:RequestRefresh("move icon",0) end
      s:Hide(); B:Options()
    end)
    f:RegisterEvent("PLAYER_REGEN_DISABLED"); f:SetScript("OnEvent",function(s) s:StopMovingOrSizing(); s:Hide() end)
  end
  if self.options then self.options:Hide() end
  self.anchor:SetSize(self.db.size,self.db.size); self.anchor:ClearAllPoints(); self.anchor:SetPoint("CENTER",UIParent,"CENTER",self.db.x,self.db.y); self.anchor:Show()
end

local function hideSettingsPanel()
  if SettingsPanel and SettingsPanel.IsShown and SettingsPanel:IsShown() then
    if HideUIPanel then HideUIPanel(SettingsPanel) else SettingsPanel:Hide() end
  end
  if InterfaceOptionsFrame and InterfaceOptionsFrame.IsShown and InterfaceOptionsFrame:IsShown() then
    if HideUIPanel then HideUIPanel(InterfaceOptionsFrame) else InterfaceOptionsFrame:Hide() end
  end
end

function B:RegisterOptionsCategory()
  if self.optionsCategoryRegistered then return end
  local p=CreateFrame("Frame",nil,UIParent); p.name="BuffTap"
  local logo=p:CreateTexture(nil,"ARTWORK"); logo:SetSize(82,82); logo:SetPoint("TOPLEFT",16,-16); logo:SetTexture(ICON_PATH)
  local title=label(p,"BuffTap",116,-24,"GameFontNormalLarge")
  label(p,"One-tap buff maintenance for WoW Forever.",116,-52,"GameFontHighlightSmall",500)
  label(p,"Open BuffTap to manage class buffs, group assignments, friendly-target buffing, consumable reminders, timing, and the reminder icon.",18,-144,"GameFontHighlight",620)
  local open=button(p,"Open BuffTap",18,-184,132,function()
    if A.Combat() then if B.Print then B.Print(L("Settings are available after combat.")) end; return end
    hideSettingsPanel(); B:Options()
  end)
  label(p,"You can also open it at any time with /bt.",18,-220,"GameFontDisableSmall",500)

  if Settings and type(Settings.RegisterCanvasLayoutCategory)=="function" and type(Settings.RegisterAddOnCategory)=="function" then
    local ok,category=pcall(Settings.RegisterCanvasLayoutCategory,p,"BuffTap")
    if ok and category then
      local registered=pcall(Settings.RegisterAddOnCategory,category)
      if registered then self.settingsCategory=category; self.optionsCategoryRegistered=true; return end
    end
  end
  if type(InterfaceOptions_AddCategory)=="function" then
    local ok=pcall(InterfaceOptions_AddCategory,p)
    if ok then self.legacyOptionsPanel=p; self.optionsCategoryRegistered=true end
  end
end

function B:OpenOptionsCategory()
  self:RegisterOptionsCategory()
  if self.settingsCategory and Settings and type(Settings.OpenToCategory)=="function" then
    local id=self.settingsCategory.GetID and self.settingsCategory:GetID() or self.settingsCategory.ID
    if id then local ok=pcall(Settings.OpenToCategory,id); if ok then return end end
  end
  if self.legacyOptionsPanel and type(InterfaceOptionsFrame_OpenToCategory)=="function" then
    if type(InterfaceAddOnsList_Update)=="function" then pcall(InterfaceAddOnsList_Update) end
    pcall(InterfaceOptionsFrame_OpenToCategory,self.legacyOptionsPanel)
    return
  end
  self:Options()
end






-- Finish after page refinement, which reparents the header switch and tabs.
function B:UpdateGroupCapabilityOptions()
  local f=self.options; if not f or f.partyView then return end
  local c=self:ClassGroupCapabilities(); local targeted=c.targeted
  f.legacyGroups:SetShown(targeted); f.groupInfo:SetShown(not targeted)
  f.groupEnable:SetShown(targeted)
  f.groupParty:SetShown(targeted); f.groupRaid:SetShown(targeted)
  if f.groupContextHint then f.groupContextHint:SetShown(targeted) end
  if not targeted then
    f.groupInfo:SetParent(f.pages[2]); f.groupInfo:ClearAllPoints(); f.groupInfo:SetPoint("TOPLEFT",0,-120); f.groupInfo:SetPoint("BOTTOMRIGHT",0,0) -- below the banner
    if f.pageHeaders and f.pageHeaders[2] then f.pageHeaders[2].description:SetText(L(c.broadcast and "Group effects without recipient assignments." or "Your class has useful options elsewhere in BuffTap.")) end
    if c.broadcast then
      f.groupInfoTitle:SetText(spellLabel(c.broadcast))
      f.groupInfoText:SetText(L("This buff affects nearby party and raid members automatically. Keep it enabled under My buffs; there are no recipient assignments to configure."))
    else
      f.groupInfoTitle:SetText(L("No party or raid buffs to assign"))
      f.groupInfoText:SetText(L((not self:ModuleOn("nearby") or not self:ModuleOn("weapons")) and "Your class has useful options elsewhere in BuffTap." or "Your class has no party or raid buffs to assign. Use Weapons for poisons and coatings, or Nearby for invitations and buff requests."))
    end
    T.SectionTitle(f.groupInfoTitle)
    f.groupWeapons:SetText(L(c.broadcast and "Open My buffs" or "Open Weapons")); f.groupWeapons:SetShown(c.broadcast or self:ModuleOn("weapons"))
    return
  end
  -- 1.32: one recipe. An "All buffs" card of switch rows (30 px apart, quiet value on the right), then an "Each buff" card
  -- holding the buff list on the left and the selected buff's details on the right.
  local raid=self:EditingGroupContext()=="Raid"
  f.smartGroup:SetShown(c.pairs); f.groupCasting:SetShown(c.pairs); f.groupThresholdLabel:SetShown(c.pairs)
  f.groupNeedSlider:SetShown(c.pairs); f.groupNeedSlider.valueText:SetShown(c.pairs)
  f.buffPets:SetShown(c.pets); f.readyTopUp:SetShown(c.maintenance)
  -- Tank and healer detection only matters once a buff is set to Tanks or Healers (or detection is already in use).
  local roleInUse=self.db.roleGuess==true or (self.db.roleMarks~=nil and next(self.db.roleMarks)~=nil)
  if c.roles and not roleInUse then
    local context=self:EditingGroupContext()
    for _,def in ipairs(self:ClassList()) do if self:BuffRoleMode(def,context)~="class" then roleInUse=true; break end end
  end
  f.roleGuess:SetShown(c.roles and roleInUse); f.roleMark:SetShown(c.roles and roleInUse)
  for _,piece in ipairs({f.groupEmblem,f.groupAllLabel,f.groupTitleRule,f.groupColumnRule,f.groupDivider,f.perBuffHeading,f.assignmentListTitle,f.groupInstructions,f.groupFooterNote}) do if piece then piece:Hide() end end
  for _,tile in ipairs({f.groupEmblemTile,f.groupTiles[1],f.groupTiles[2],f.groupTiles[3],f.groupTiles[4],f.groupTiles[5]}) do T.CardShown(tile,false) end
  for _,note in pairs(f.groupNotes or {}) do note:Hide() end
  local function put(o,x,y) if o then o:ClearAllPoints(); o:SetPoint("TOPLEFT",x,y) end end
  local base=-36 -- the Party / Raid tabs sit above the first card
  put(f.groupSharedCard,12,-8+base); put(f.groupSharedTitle,50,-24+base)
  -- Party / Raid hang off the card below, so their left edge is always the card's own left edge.
  if f.groupParty and f.groupRaid then
    f.groupParty:ClearAllPoints(); f.groupParty:SetPoint("BOTTOMLEFT",f.groupSharedCard,"TOPLEFT",0,10)
    f.groupRaid:ClearAllPoints(); f.groupRaid:SetPoint("BOTTOMLEFT",f.groupParty,"BOTTOMRIGHT",12,0)
  end
  local y=-44+base
  put(f.groupCoverageLabel,28,y-6); f.groupCoverageLabel:Show(); f.groupCoverageLabel:SetText(L(raid and "Raid groups" or "Include my party"))
  for i=1,8 do
    local chip=f.groupChecks[i]
    if raid then chip:SetWidth(46); put(chip,682-(9-i)*46-(8-i)*6,y-3); chip.Text:SetText("G"..i)
    elseif i==1 then chip:SetWidth(112); put(chip,570,y-3); chip.Text:SetText(L("Included")) end
  end
  y=y-30
  if c.pairs then
    put(f.smartGroup,28,y)
    f.groupCasting:SetText(L("%d+ players",self:GroupEditorSettings().groupNeed or 2).." · "..L("Group spell settings")); f.groupCasting:SetSize(276,24); put(f.groupCasting,406,y-3); fitButtonText(f.groupCasting,276)
    y=y-30
  end
  if c.pets then put(f.buffPets,28,y); y=y-30 end
  if c.maintenance then put(f.readyTopUp,28,y); y=y-30 end
  local allHeight=-8+base-y+2
  f.groupSharedCard:SetHeight(allHeight)
  local eachTop=-8+base-allHeight-10
  local listHeight=f.assignList and f.assignList:GetHeight() or 0
  local shift=f.pages[2] and f.pages[2].bannerShift or 0
  local eachHeight=math.max(shift>0 and 340 or 400,math.min(652-shift+eachTop,listHeight+80)) -- hugs its content instead of filling the window
  put(f.groupEachCard,12,eachTop); f.groupEachCard:SetHeight(eachHeight)
  f.groupEachTitle.sectionRight=c.roles and 224 or nil
  put(f.groupEachTitle,50,eachTop-16); f.groupEachTitle:Show(); T.SectionTitle(f.groupEachTitle); f.groupEachTitle:SetWidth(c.roles and 174 or 646); f.groupSharedTitle:SetWidth(646); if T.LayoutSectionRules then T.LayoutSectionRules() end
  put(f.roleGuess,236,eachTop-12); put(f.roleMark,560,eachTop-12)
  local innerTop=eachTop-48; local innerHeight=eachHeight-60
  put(f.assignmentListCard,24,innerTop); f.assignmentListCard:SetHeight(innerHeight)
  put(f.assignScroll,30,innerTop-6)
  put(f.assignChild,232,innerTop); f.assignChild:SetHeight(innerHeight); f.assignmentDetailCard:SetHeight(innerHeight)
  f.assignScroll:SetHeight(math.min(innerHeight-12,math.max(42,(f.assignList and f.assignList:GetHeight() or 42))))
  for _,row in ipairs(f.assignRows) do
    local byClass=row.byClass~=false
    row:SetHeight(innerHeight-12)
    put(row.sound,420,-4)
    put(row.whoLabel,8,-60); row.whoLabel:Hide()
    local roleCount=0
    for _,rb in ipairs(row.roleButtons or {}) do if rb:IsShown() then put(rb,8+roleCount*94,-58); roleCount=roleCount+1 end end
    for i,token in ipairs(B.RecipientClasses or {}) do
      local chip=row.classes and row.classes[token]; if chip then put(chip,8+((i-1)%3)*152,-92+(roleCount>0 and 0 or 34)-math.floor((i-1)/3)*28) end
    end
    local rowsY=byClass and (-186+(roleCount>0 and 0 or 34)) or -96
    row.filterHint:Hide()
    put(row.selfCheck,8,rowsY)
    put(row.allClasses,262,rowsY-1); put(row.resetClasses,354,rowsY-1)
    put(row.roleSelfLabel,8,rowsY-5)
    put(row.roleSelf,116,rowsY)
    local next=(byClass or row.selfCheck:IsShown() or row.roleSelf:IsShown()) and rowsY-32 or rowsY
    if row.needLabel:IsShown() then put(row.needLabel,8,next); put(row.need,104,next); next=next-32
    elseif row.needLink:IsShown() then put(row.needLink,8,next); next=next-32 end
    if row.showOwn then
      put(row.groupHeading,8,next-2)
      for i=1,8 do put(row.checks[i],8+(i-1)*52,next-26) end
    else put(row.groupLink,8,next-2) end
    put(row.groupBack,300,next-2)
  end
end

-- A few words under each buff in the list: who it goes to.
function B:GroupWhoSummary(b,context)
  local mode=self:BuffRoleMode(b,context)
  if mode=="tank" then return L("Tanks") elseif mode=="healer" then return L("Healers") end
  local casters={DRUID=true,MAGE=true,PALADIN=true,PRIEST=true,SHAMAN=true,WARLOCK=true}
  local total,allowed,names,casterSet,casterTotal=0,0,{},true,0
  for _,class in ipairs(self.RecipientClasses or {}) do
    total=total+1; if casters[class] then casterTotal=casterTotal+1 end
    local ok=self:GroupClassAllowed(b,class,context)
    if ok then
      allowed=allowed+1; names[#names+1]=(LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class]) or (class:sub(1,1)..class:sub(2):lower())
      if not casters[class] then casterSet=false end
    elseif casters[class] then casterSet=false end
  end
  if allowed==total then return L("Everyone") end
  if allowed==0 then return L("Nobody") end
  if casterSet and allowed==casterTotal then return L("Casters and healers") end
  if allowed<=2 then return table.concat(names,", ") end
  return L("%d classes",allowed)
end

function B:UpdateClassAwarePages()
  local f=self.options; if not f then return end
  if self:ModuleOn("nearby") then
    local c=self:NearbyCapabilities()
    local function at(o,x,y) o:ClearAllPoints(); o:SetPoint("TOPLEFT",x,y) end
    local function movedCard(o,x,y,height)
      at(o,x,y); o:SetHeight(height)
      if o.sectionTitle then at(o.sectionTitle,x+16+((type(o.sectionTitle.sectionIcon)~="function" and o.sectionTitle.sectionIcon) and 22 or 0),y-16) end
    end
    local function guideCard(y)
      local open=self.db.nearbyGuideOpen==true
      if open then y=-204 end -- the open guide is a reading view just under the banner
      -- Buff requests sit between the player list and the guide. The open guide is a reading view: it takes their place.
      if f.nearbyRequests then
        f.nearbyRequests:SetShown(not open)
        f.nearbyRequests:ClearAllPoints(); f.nearbyRequests:SetPoint("TOPLEFT",f.pages[TAB.Nearby],"TOPLEFT",0,y+308)
        if not open then y=y-254 end
      end
      movedCard(f.nearbyGuideCard,12,y,open and 424 or 52)
      at(f.nearbyGuide,26,y-40); f.nearbyGuide:SetShown(open)
      if f.nearbyGuideToggle then
        at(f.nearbyGuideToggle,588,y-10); f.nearbyGuideToggle:SetText(self:Text(open and "Hide" or "Show"))
      end
    end
    for _,o in ipairs({f.nearbyAll,f.nearbyInvites,f.nearbyFullNames,f.nearbyShowLevel,f.nearbyMarkSocial,f.nearbyInInstances}) do if o then o:Show() end end
    if f.nearbyBuffCard then
      -- 1.32: Buffing on the left, the list on the right, one switch per row; Buff requests below; the guide last.
      f.nearbyBuffing:SetShown(c.buffs); f.nearbyWhileResting:SetShown(c.actions)
      f.nearbyHoldShort:SetShown(c.buffs and c.short); f.nearbyRankUpgrades:SetShown(c.upgrades)
      f.nearbyFavor:SetShown(c.buffs); f.nearbyPvp:SetShown(c.actions)
      f.nearbyManaLabel:SetShown(c.actions); f.nearbyManaFloor:SetShown(c.actions); f.nearbyManaFloor.valueText:SetShown(c.actions)
      f.nearbyClassHint:SetShown(not c.actions)
      -- Reading the guide takes the place of the settings cards, so the page keeps fitting under its banner.
      local reading=self.db.nearbyGuideOpen==true
      local function showCard(card,visible)
        T.CardShown(card,visible); local t=card.sectionTitle
        if t then t:SetShown(visible); if rawget(t,"sectionIcon") then t.sectionIcon:SetShown(visible) end; if rawget(t,"sectionRule") then t.sectionRule:SetShown(visible) end end
      end
      showCard(f.nearbyBuffCard,not reading); showCard(f.nearbyListCard,not reading)
      if reading then
        for _,o in ipairs({f.nearbyBuffing,f.nearbyRankUpgrades,f.nearbyFavor,f.nearbyWhileResting,f.nearbyHoldShort,f.nearbyPvp,f.nearbyManaLabel,f.nearbyManaFloor,f.nearbyManaFloor.valueText,f.nearbyClassHint,f.nearbyAll,f.nearbyMarkSocial,f.nearbyInvites,f.nearbyFullNames,f.nearbyShowLevel,f.nearbyInInstances}) do if o then o:Hide() end end
      end
      f.nearbyLookLink:SetShown(not reading); f.nearbyFriendSound:SetShown(not reading)
      local ruleIndex=0
      local function rows(list,x,width)
        local y=-242
        for _,spec in ipairs(list) do
          if spec[2] then
            ruleIndex=ruleIndex+1
            spec[3](y); y=y-28
          end
        end
        return y
      end
      local leftEnd=rows({
        {f.nearbyBuffing,c.buffs,function(y) at(f.nearbyBuffing,28,y-4) end},
        {f.nearbyRankUpgrades,c.upgrades,function(y) at(f.nearbyRankUpgrades,28,y-4) end},
        {f.nearbyFavor,c.buffs,function(y) at(f.nearbyFavor,28,y-4) end},
        {f.nearbyWhileResting,c.actions,function(y) at(f.nearbyWhileResting,28,y-4) end},
        {f.nearbyHoldShort,c.buffs and c.short,function(y) at(f.nearbyHoldShort,52,y-4) end},
        {f.nearbyPvp,c.actions,function(y) at(f.nearbyPvp,28,y-4) end},
        {f.nearbyManaFloor,c.actions,function(y) at(f.nearbyManaLabel,27,y-11); at(f.nearbyManaFloor,128,y-8) end},
      },28,328)
      if not c.actions then at(f.nearbyClassHint,28,-244); f.nearbyClassHint:SetWidth(328); leftEnd=-282 end
      local rightEnd=rows({
        {f.nearbyAll,true,function(y) at(f.nearbyAll,400,y-4) end},
        {f.nearbyMarkSocial,true,function(y) at(f.nearbyMarkSocial,400,y-4) end},
        {f.nearbyInvites,true,function(y) at(f.nearbyInvites,400,y-4) end},
        {f.nearbyFullNames,true,function(y) at(f.nearbyFullNames,400,y-4) end},
        {f.nearbyShowLevel,true,function(y) at(f.nearbyShowLevel,400,y-4) end},
        {f.nearbyInInstances,f.nearbyInInstances~=nil,function(y) at(f.nearbyInInstances,400,y-4) end},
      },400,288)
      for i=1,#f.nearbyRules do f.nearbyRules[i]:Hide() end
      -- Card titles sit clear of their icons; the window-appearance link closes the list card.
      at(f.nearbyBuffCard.sectionTitle,50,-220); at(f.nearbyListCard.sectionTitle,422,-220)
      -- The two links close the list card: window look, and the friend alert sound (Customization).
      local linksY=rightEnd-14
      f.nearbyTargetLink:SetShown(c.buffs and not reading)
      if c.buffs then
        local targetLinkY=math.min(linksY,leftEnd-4)
        at(f.nearbyTargetLink,28,targetLinkY)
        leftEnd=targetLinkY-34
      end
      at(f.nearbyLookLink,400,linksY); f.nearbyLookLink:SetSize(140,26)
      at(f.nearbyFriendSound,548,linksY); f.nearbyFriendSound:SetSize(140,26)
      rightEnd=linksY-34
      local height=-204-math.min(leftEnd,rightEnd)+6
      f.nearbyBuffCard:SetHeight(height); f.nearbyListCard:SetHeight(height)
      guideCard(-204-height-10)
      f.pageHeaders[4].description:SetText(L(c.actions and "Buff players around you, invite someone new, or browse the list." or "Browse nearby players, invite someone or ask for a buff."))
    elseif not c.actions then
    f.nearbyBuffing:SetShown(c.buffs); f.nearbyWhileResting:SetShown(c.actions)
    f.nearbyHoldShort:SetShown(c.buffs and c.short); f.nearbyRankUpgrades:SetShown(c.upgrades)
    f.nearbyFavor:SetShown(c.buffs); f.nearbyPvp:SetShown(c.actions)
    f.nearbyManaLabel:SetShown(c.actions); f.nearbyManaFloor:SetShown(c.actions); f.nearbyManaFloor.valueText:SetShown(c.actions)
    f.nearbyClassHint:SetShown(not c.actions)
      at(f.nearbyAll,26,-112); at(f.nearbyFullNames,26,-140); at(f.nearbyShowLevel,26,-168)
      at(f.nearbyMarkSocial,374,-140); at(f.nearbyInvites,374,-112); at(f.nearbyClassHint,28,-224); f.nearbyClassHint:SetWidth(656)
      if f.nearbyInInstances then at(f.nearbyInInstances,374,-168) end
      movedCard(f.nearbySettingsCard,12,-72,138)
      guideCard(-252)
      f.pageHeaders[4].description:SetText(L("Browse nearby players, invite someone or ask for a buff."))
    else
      at(f.nearbyAll,374,-112); at(f.nearbyFullNames,374,-140); at(f.nearbyShowLevel,540,-140); at(f.nearbyMarkSocial,374,-168)
      if f.nearbyInInstances then at(f.nearbyInInstances,540,-168) end
      movedCard(f.nearbySettingsCard,12,-72,216); guideCard(-296)
      local y=-112
      for _,spec in ipairs({{f.nearbyBuffing,c.buffs,26},{f.nearbyRankUpgrades,c.upgrades,26},
        {f.nearbyWhileResting,c.actions,26},{f.nearbyHoldShort,c.buffs and c.short,50},
        {f.nearbyInvites,true,26},{f.nearbyPvp,c.actions,26}}) do
        if spec[2] then at(spec[1],spec[3],y); y=y-28 end
      end
    end
  end
  local personal=self:HasPersonalReminderBuffs()
  -- My buffs is always available: the Class helpers / Tracking tab lives there for every class, even one with no aura buffs.
  for _,spec in ipairs({{1,true,"No personal buff reminders for this class"},
      {3,#self:TargetAssignableBuffs()>0,"No friendly-target buffs for this class"}}) do
    local index,applicable,title=spec[1],spec[2],spec[3]; local page=f.pages[index]
    if not page.classEmpty then
      local box=CreateFrame("Frame",nil,page); box:SetPoint("TOPLEFT",0,-120); box:SetPoint("BOTTOMRIGHT",0,0); page.classEmpty=box -- below the banner
      box.infoCard=card(box,12,-84,692,172)
      box.infoTitle=label(box,title,28,-104,T.fonts.Section,650); T.SectionTitle(box.infoTitle)
      box.infoText=label(box,L((not self:ModuleOn("nearby") or not self:ModuleOn("weapons")) and "Your class has useful options elsewhere in BuffTap." or personal and "Your buffs are maintained under My buffs rather than cast on individual friendly targets. Nearby still offers player browsing, invitations and buff requests." or "Your class uses other parts of BuffTap. Poisons and weapon coatings are under Weapons; Nearby offers player browsing, invitations and buff requests."),28,-136,"GameFontHighlight",650)
      if personal or self:ModuleOn("weapons") then box.primary=button(box,L(personal and "Open My buffs" or "Open Weapons"),28,-206,148,function() B:LinkNavigate(function() f.selectTab(personal and TAB.Buffs or TAB.Weapons) end) end) end
      if self:ModuleOn("nearby") then box.nearby=button(box,L("Open Nearby"),box.primary and 188 or 28,-206,148,function() B:LinkNavigate(function() f.selectTab(TAB.Nearby) end) end) end
      box:Hide()
    end
    if not applicable then
      if not page.classHidden then
        page.classHidden={}
        for _,o in ipairs({page:GetChildren()}) do if o~=page.classEmpty then page.classHidden[#page.classHidden+1]={o,o:IsShown()} end end
        local h=f.pageHeaders[index]
        for _,o in ipairs({page:GetRegions()}) do
          if o~=h.title and o~=h.description and o~=page.headerIcon and o~=page.headerRule and not o.optionsBanner and not (page.headerKeep and page.headerKeep[o]) then page.classHidden[#page.classHidden+1]={o,o:IsShown()} end
        end
      end
      for _,entry in ipairs(page.classHidden) do entry[1]:Hide() end
      page.classEmpty:Show()
      f.pageHeaders[index].description:SetText(L("Your class has useful options elsewhere in BuffTap."))
    else
      page.classEmpty:Hide()
      if page.classHidden then for _,entry in ipairs(page.classHidden) do entry[1]:SetShown(entry[2]) end; page.classHidden=nil end
    end
  end
  T.Refresh()
end
