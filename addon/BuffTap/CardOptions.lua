-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
-- Customization: the Icons | Cards switch and the Cards page.
local _,B=...
local A,T=B.API,B.OptionsTheme
local ICON_VIEWS={buff=true,camp=true,supply=true}
local WIDTH=692

-- One style is shown at a time, so only that style's tabs are too.
function B:AppearanceViewShown(key)
  if key=="supply" and not self:ModuleOn("supplies") then return false end
  if key=="nearby" and not self:ModuleOn("nearby") then return false end
  if key=="camp" and not self:ModuleOn("camping") then return false end
  if self:CardsOn() then return not ICON_VIEWS[key] end
  return key~="cards"
end
function B:LayoutAppearanceTabs()
  local f=self.options; if not f or not f.appearanceTabOrder then return end
  local total,count=0,0
  for _,key in ipairs(f.appearanceTabOrder) do
    local on=self:AppearanceViewShown(key); f.appearanceTabs[key]:SetShown(on)
    if on then total=total+f.appearanceTabWidths[key]; count=count+1 end
  end
  local pad=math.max(16,math.min(36,(WIDTH-total)/count)); local fit=math.min(1,(WIDTH-pad*count)/math.max(1,total))
  local x=12+math.floor((WIDTH-total*fit-pad*count)/2)
  for _,key in ipairs(f.appearanceTabOrder) do
    if self:AppearanceViewShown(key) then
      local tab,w=f.appearanceTabs[key],math.floor(f.appearanceTabWidths[key]*fit+pad)
      tab:SetWidth(w); tab:ClearAllPoints(); tab:SetPoint("TOPLEFT",x,-68); x=x+w
    end
  end
end

local ALIGN={{key="left",name="Left"},{key="center",name="Center"},{key="right",name="Right"}}
local GROW={{key="below",name="Below"},{key="above",name="Above"}}
local MOTION={{key="full",name="Full"},{key="subtle",name="Fades only"},{key="off",name="Off"}}
local TIMER={{key="both",name="Icon and line"},{key="icon",name="Sweep on icon"},{key="line",name="Thin line"},{key="off",name="Off"}}
local function frames()
  local out={}; for _,key in ipairs(B.CardFrameOrder) do out[#out+1]={key=key,name=B:CardFrameName(key)} end; return out
end
local function rowFrames() local out=frames(); table.insert(out,1,{key="same",name=B:CardFrameName("same")}); return out end
local function fonts()
  -- Minimal and painted cards have different default fonts, so the name depends on which are on screen.
  local list=B:NearbyFonts(B.db.cardFont); local small=B:CardIsMinimal("Row"); local large=small; if B.db.cardLarge then large=B:CardIsMinimal("Main") end
  if large~=small then list[1]={key="default",name="Style default"} elseif small then list[1]={key="default",name="BuffTap"} end; return list
end
function B:CardSetting(key,value)
  if A.Combat() then return end
  if (key=="cardFrame" or key=="cardRowFrame") and value~=self.db[key] then self:EndCardColor() end
  local function plain() return self:CardIsMinimal("Main") and self:CardIsMinimal("Row") end
  local before=plain(); self.db[key]=value; self:NormalizeCards()
  -- Minimal reads best without an outline, like the settings window. Any other choice is left alone, and so is
  -- a mix with painted cards, which still need theirs.
  if (key=="cardFrame" or key=="cardRowFrame") and plain()~=before then
    if not before then if self.db.cardOutline=="outline" then self.db.cardOutline="none" end
    elseif self.db.cardOutline=="none" then self.db.cardOutline="outline" end
  end
  self:NormalizeCards(); self:ApplyGameplayLayers()
  self:RequestRefresh("card preference",.05); self:UpdateCardOptions()
end
function B:BuildCardOptions(parent,ui,section)
  local f=self.options; f.cards={sliders={}}
  local o=f.cards
  local column=12
  local function row(text,y) return ui.label(parent,text,column+14,y-3,"GameFontHighlightSmall",106) end
  local function slider(key,text,y,min,max,step,by,unit,name,shared)
    local label=not shared and row(text,y) or nil
    local s=ui.slider(parent,min,max,step,198,function(v) return tostring(v) end,function(_,v) B:CardSetting(key,by and v/by or v) end)
    s:SetPoint("TOPLEFT",column+128,y); s.cardKey=key; s.cardBy=by; if unit and s.SetUnit then s:SetUnit(unit) end
    o.sliders[#o.sliders+1]=s; o[name or key]=s; s.cardLabel=label; return s
  end
  local function choose(key,text,y,choices,scroll)
    row(text,y-5); o[key]=ui.selector(parent,"",column+128,y,198,choices,function(v) B:CardSetting(key,v) end,scroll); o[key].choices=choices
  end
  section(ui,parent,"Preview",12,-12,692,212)
  o.preview=CreateFrame("Frame",nil,parent); o.preview:SetPoint("TOPLEFT",20,-42); o.preview:SetSize(676,176)
  section(ui,parent,"Card",12,-236,340,228)
  choose("cardFrame","Style",-270,frames,"scroll")
  slider("cardScale","Size",-311,60,180,5,100,"%"); slider("cardWidth","Width",-348,100,180,5,100,"%")
  -- Minimal can be made smaller, narrower and slimmer than the painted cards.
  slider("cardScale","Size",-311,40,180,5,100,"%","miniScale",true); slider("cardWidth","Width",-348,50,180,5,100,"%","miniWidth",true); slider("cardHeight","Height",-422,70,140,5,100,"%")
  slider("cardOpacity","Opacity",-385,20,100,5,100,"%")
  o.cardScenes=ui.check(parent,"Painted backgrounds",378,-402,function(c) B:CardSetting("cardScenes",c:GetChecked()==true) end)
  o.cardMinimalScenes=ui.check(parent,"Painted backgrounds",378,-402,function(c) B:CardSetting("cardMinimalScenes",c:GetChecked()==true) end)
  section(ui,parent,"Small cards",12,-476,340,142)
  choose("cardRowFrame","Style",-508,rowFrames,"scroll")
  slider("cardRows","Show up to",-547,0,5,1)
  -- Side and place belong together, so they share a line.
  row("Line up",-579)
  for i,spec in ipairs({{"cardAlign",ALIGN},{"cardGrow",GROW}}) do
    local key,list=spec[1],function() return spec[2] end
    o[key]=ui.selector(parent,"",140+(i-1)*102,-574,96,list,function(v) B:CardSetting(key,v) end); o[key].choices=list
  end
  column=364
  section(ui,parent,"Text",364,-476,340,142)
  choose("cardFont","Font",-508,fonts,true)
  slider("cardTextScale","Text size",-547,80,130,5,100,"%"); choose("cardOutline","Outline",-574,function() return B:TextOutlineChoices() end)
  section(ui,parent,"Display & animation",364,-236,340,228)
  ui.label(parent,"Animation",378,-277,"GameFontHighlightSmall",106)
  o.cardMotion=ui.selector(parent,"",492,-270,198,function() return MOTION end,function(v) B:CardSetting("cardMotion",v) end); o.cardMotion.choices=function() return MOTION end
  ui.label(parent,"Timer",378,-311,"GameFontHighlightSmall",106)
  o.cardTimer=ui.selector(parent,"",492,-304,198,function() return TIMER end,function(v) B:CardSetting("cardTimer",v) end); o.cardTimer.choices=function() return TIMER end
  o.cardOnTop=ui.check(parent,"Keep above other windows",378,-338,function(c) B:CardSetting("cardOnTop",c:GetChecked()==true) end)
  o.cardLarge=ui.check(parent,"Show large card",378,-370,function(c) B:CardSetting("cardLarge",c:GetChecked()==true) end)
  o.cardLarge:HookScript("OnEnter",function(s) T.Tooltip(s,B:Text("Show large card"),B:Text("Off: every reminder uses a small card, and the first one is what your BuffTap key does now.")) end)
  o.cardLarge:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  ui.help(o.cardOnTop,"Keep above other windows","Every reminder shares one place on screen. The large card is what your BuffTap key does now, and small cards show what else is waiting. Your icon settings are kept for when you switch back.")
  -- Only Minimal has a plain background to color: the large card's, or the small cards' beside a painted one.
  o.colorLabel=ui.label(parent,"Background",378,-637,"GameFontHighlightSmall",106)
  o.cardColor=ui.button(parent,"Choose",492,-630,96,function() B:OpenCardColor() end)
  o.colorReset=ui.button(parent,"Reset",594,-630,96,function() if A.Combat() then return end; local key=B:CardColorKey(); B:EndCardColor(); if key then B:CardSetting(key,"") end end)
  o.cardColor:HookScript("OnEnter",function(s) if B:CardColorKey()=="cardRowColor" then T.Tooltip(s,B:Text("Background"),B:Text("Small Minimal cards take their colors from the large card. Choose another background here, or Reset to match again.")) end end)
  o.cardColor:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  ui.button(parent,"Move cards",12,-630,142,function() B:MoveAllFrames("cards") end)
  T.Confirm(ui.button(parent,"Reset look & position",162,-630,190,function()
    if A.Combat() then return end
    B:EndCardColor()
    for key,value in pairs(B.CardDefaults) do B.db[key]=value end
    B.db.cardX,B.db.cardY=B.db.x,B.db.y; B:CardSetting("cardFrame",B.CardDefaults.cardFrame)
  end))
end
function B:OpenCardColor()
  if A.Combat() or not ColorPickerFrame or type(ColorPickerFrame.SetupColorPickerAndShow)~="function" then return end
  self:EndCardColor()
  local key=self:CardColorKey(); if not key then return end
  local before=self.db[key]; local r,g,b=self:CardColor(key=="cardRowColor" and "Row" or "Main")
  -- The picker keeps the brightness it opens with. Starting from a nearly black panel would turn every
  -- color you try nearly black too, so it starts from a clear blue instead.
  local fresh=not r or math.max(r,g,b)<.12; if fresh then r,g,b=.20,.36,.60 end
  local pick={}
  local function byte(v) return math.floor(math.max(0,math.min(1,v))*255+.5) end
  pick.swatch=function()
    if B.cardColorPick~=pick then return end
    local x,y,z=ColorPickerFrame:GetColorRGB(); if not A.Number(x) or not A.Number(y) or not A.Number(z) then return end
    B:CardSetting(key,string.format("%02x%02x%02x",byte(x),byte(y),byte(z)))
  end
  pick.cancel=function()
    if B.cardColorPick~=pick then return end
    B.cardColorPick=nil
    -- In combat only the saved color changes. The cards are drawn again when the fight is over.
    if A.Combat() then B.db[key]=before; B.dirty=true else B:CardSetting(key,before) end
  end
  self.cardColorPick=pick
  ColorPickerFrame:SetupColorPickerAndShow({r=r,g=g,b=b,swatchFunc=pick.swatch,cancelFunc=pick.cancel})
  -- What the picker shows is what the cards show, from the start.
  if fresh then pick.swatch() end
end
-- An open color picker belongs to the profile and style it was opened for.
function B:EndCardColor()
  local pick=self.cardColorPick; if not pick then return end
  self.cardColorPick=nil
  local f=ColorPickerFrame; if f and f.swatchFunc==pick.swatch and f.Hide then f:Hide() end
end
-- A profile switch, copy, reset or import that really happens goes through one of these. One that is refused does not.
for _,name in ipairs({"FinishProfileChange","ResetEverything"}) do
  local original=B[name]
  B[name]=function(self,...) if not A.Combat() then self:EndCardColor() end; return original(self,...) end
end
function B:BuildStyleSwitch(page,ui)
  local f=self.options; f.styleSwitch={}
  for i,spec in ipairs({{"icons","Icons","Plain icons, each with its own size, look and place."},{"cards","Cards","Detailed cards that share one place. What's next lines up beside the main one."}}) do
    local b=ui.flatButton(page,spec[2],520+(i-1)*94,-10,90,function() if not A.Combat() then B:SetReminderStyle(spec[1]) end end)
    b.navStyle="segment"; b.style=spec[1]; f.styleSwitch[i]=b; f.styleSwitch[spec[1]]=b
    b:HookScript("OnEnter",function(s) T.Tooltip(s,B:Text(spec[2]),B:Text(spec[3])) end)
    b:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  end
end
local function named(control,value)
  for _,choice in ipairs(control.choices()) do if choice.key==value then control:SetText(B:Text(choice.name)); return end end
end
function B:UpdateCardOptions(styleChanged)
  local f=self.options; if not f or not f.cards then return end
  if styleChanged or f.appearanceView=="binding" then self:UpdateReminderCoordinates() end
  if styleChanged and self.appearancePreview and self.appearancePreview:IsShown() then self:PreviewAppearance() end
  local d,o=self.db,f.cards
  for _,b in ipairs(f.styleSwitch or {}) do T.Navigation(b,b.style==d.reminderStyle) end
  self:LayoutAppearanceTabs()
  -- Changing style swaps the tabs, so leave a page that is no longer offered.
  if not A.Combat() and (not self:AppearanceViewShown(f.appearanceView) or styleChanged and self:CardsOn() and f.appearanceView~="cards") then
    self:SetAppearanceView(self:CardsOn() and "cards" or "buff"); return
  end
  for _,s in ipairs(o.sliders) do s.silent=true; s:SetValue(math.floor(d[s.cardKey]*(s.cardBy or 1)+.5)); s.silent=false end
  for _,key in ipairs({"cardAlign","cardGrow","cardFont","cardOutline","cardMotion","cardTimer"}) do named(o[key],d[key]) end
  o.cardFrame:SetText(self:CardFrameName(d.cardFrame))
  o.cardRowFrame:SetText(self:CardFrameName(d.cardRowFrame))
  local large,small,color=self:CardIsMinimal("Main"),self:CardIsMinimal("Row"),self:CardColorKey(); local plain,some=large and small,large or small
  o.cardScale:SetShown(not plain); o.cardWidth:SetShown(not plain); o.cardScenes:SetShown(not plain)
  o.cardMinimalScenes:SetShown(some)
  if some then
    local check=o.cardMinimalScenes
    check:ClearAllPoints(); check:SetPoint("TOPLEFT",378,plain and -402 or -434)
    check.Text:SetText(plain and self:Text("Painted backgrounds") or self:CardFrameName("minimal").." · "..self:Text("Background"))
    check:SetChecked(d.cardMinimalScenes)
  end
  o.miniScale:SetShown(plain); o.miniWidth:SetShown(plain); o.cardHeight:SetShown(some); o.cardHeight.cardLabel:SetShown(some)
  o.colorLabel:SetShown(some); o.cardColor:SetShown(some); o.colorReset:SetShown(some); o.colorReset:SetEnabled(color~=nil and d[color]~="")
  o.cardColor:SetEnabled(ColorPickerFrame and type(ColorPickerFrame.SetupColorPickerAndShow)=="function" or false)
  o.cardScenes:SetChecked(d.cardScenes); o.cardOnTop:SetChecked(d.cardOnTop); o.cardLarge:SetChecked(d.cardLarge)
  if f.appearanceView=="cards" then
    self:ShowCardDemo(o.preview)
  end
end
local view=B.SetAppearanceView
function B:SetAppearanceView(key,...)
  -- Links written for the icon pages open the matching page of the style in use.
  if not self:AppearanceViewShown(key) then key=self:CardsOn() and "cards" or "buff" end
  return view(self,key,...)
end
local update=B.UpdateRefinedOptions
function B:UpdateRefinedOptions(...) update(self,...); self:UpdateCardOptions() end
