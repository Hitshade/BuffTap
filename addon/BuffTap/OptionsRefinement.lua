-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
local _,B=...
local A=B.API
local T=B.OptionsTheme
local function place(control,parent,x,y,width,height)
  control:SetParent(parent); control:ClearAllPoints(); control:SetPoint("TOPLEFT",x,y)
  -- A selector's menu must move with it: left on its old (hidden) page it can never show.
  if type(control.menu)=="table" and control.menu.SetParent then
    -- SetParent drops the menu back to the page's strata; keep it above every control on the page.
    local menu=control.menu; menu:SetParent(parent); menu:SetFrameStrata("TOOLTIP"); menu:SetToplevel(true)
    if parent.GetFrameLevel then menu:SetFrameLevel(parent:GetFrameLevel()+60) end
    if parent.HookScript and not menu.reparentHideHooked then
      menu.reparentHideHooked=true
      parent:HookScript("OnHide",function() menu:Hide() end)
    end
  end
  if control:GetObjectType()=="CheckButton" then
    control:SetSize(24,24)
  else
    if width then control:SetWidth(width) end; if height then control:SetHeight(height) end
  end
  control:Show(); return control
end
-- Page header switch, same on every page: label then switch, with the switch's right end
-- at the page's right edge (x 704), level with the title. Shortcut buttons sit below it.
local function headerSwitch(control,page)
  control.headerSwitch=true; place(control,page,672,-12)
  local text=control.Text
  if text then
    text:ClearAllPoints(); text:SetPoint("RIGHT",control,"LEFT",-10,0); text:SetJustifyH("RIGHT")
    local width=text:GetStringWidth(); if type(width)=="number" then control:SetHitRectInsets(-math.min(280,width+12),-8,0,0) end
  end
  return control
end
local function reparent(control,parent)
  local old=control:GetParent(); local points={}
  for i=1,(control:GetNumPoints() or 0) do points[i]={control:GetPoint(i)} end
  control:SetParent(parent)
  if #points>0 then control:ClearAllPoints(); for _,p in ipairs(points) do if p[2]==old then p[2]=parent end; control:SetPoint(unpack(p)) end end
end
local function section(ui,parent,title,x,y,w,h)
  local bg=ui.card(parent,x,y,w,h)
  local titleText=ui.label(parent,title,x+16,y-16,T.fonts.Section,w-32); T.SectionTitle(titleText,x+w-16)
  bg.sectionTitle=titleText
  return bg
end
function B:VisualSetting(key,value)
  if A.Combat() then return end
  self.db[key]=value; self:NormalizeVisualOptions()
  if key:match("^camp") then self:NormalizeCamping(); self:UpdateCamping() end
  if key:match("^supply") and self.UpdateSupplyBadge then self:UpdateSupplyBadge() end
  self:ApplyGameplayLayers()
  self.appearance=nil; self:RequestRefresh("appearance preference",.05)
  -- Interface colour and scale: coalesce, so dragging the colour wheel or the scale slider
  -- does not rebuild the whole window on every tick.
  -- The window scale waits until the mouse is released: rescaling under the cursor mid-drag
  -- would move the slider and make its value jump.
  if key:match("^options") then
    local function apply()
      if A.Combat() then return end
      if key=="optionsScale" and type(IsMouseButtonDown)=="function" and IsMouseButtonDown("LeftButton") then B:StartTimer("options-visual",.15,apply); return end
      T.Refresh(); B:UpdateRefinedOptions()
    end
    self:StartTimer("options-visual",.08,apply)
  end
  if key:match("^nearby") and self.nearbyFrame then self:UpdateNearbyWindow() end
  self:UpdateOptionsPreviews()
end
function B:CreateOptionsPreview(parent,kind,ui)
  -- Right column order: Icon, Preview, Effect. The preview is compact and ends level with Effect's top.
  local holder=CreateFrame("Frame",nil,parent,"BackdropTemplate"); local campLike=kind=="camp" or kind=="supply"
  holder:SetSize(260,campLike and 200 or 204); holder:SetPoint("TOPLEFT",444,campLike and -104 or -216); T.Surface(holder,"card")
  -- The buff and camp editors share one page; without this the taller buff Icon card would inset the camp preview.
  holder.visualInsetX=444
  local heading=ui.label(holder,"PREVIEW",16,-16,T.fonts.Section,228); heading.sectionRight=244; T.SectionTitle(heading)
  local icon=CreateFrame("Frame",nil,holder); icon:SetPoint("CENTER",holder,"CENTER",0,campLike and 0 or 24); icon:SetSize(64,64)
  icon.icon=icon:CreateTexture(nil,"ARTWORK"); icon.icon:SetAllPoints(); icon.icon:SetTexCoord(.07,.93,.07,.93)
  icon.glow=icon:CreateTexture(nil,"OVERLAY"); icon.glow:SetAllPoints(); icon.glow:SetTexture("Interface\\Buttons\\CheckButtonHilight"); icon.glow:SetBlendMode("ADD")
  icon.pulseAnimation=icon.glow:CreateAnimationGroup(); local out=icon.pulseAnimation:CreateAnimation("Alpha"); out:SetFromAlpha(1); out:SetToAlpha(.3); out:SetDuration(.7); out:SetOrder(1)
  local back=icon.pulseAnimation:CreateAnimation("Alpha"); back:SetFromAlpha(.3); back:SetToAlpha(1); back:SetDuration(.7); back:SetOrder(2); icon.pulseAnimation:SetLooping("REPEAT")
  icon.nameLabel=ui.label(icon,"",0,0,"GameFontHighlightSmall",240); icon.nameLabel:SetJustifyH("CENTER")
  icon.recipient=ui.label(icon,"",0,0,"GameFontHighlightSmall",240); icon.recipient:SetJustifyH("CENTER")
  icon.timer=ui.label(icon,"4m 12s",2,-45,"GameFontHighlightSmall",68)
  icon.count=ui.label(icon,"3",0,0,"GameFontNormalSmall",24); icon.count:ClearAllPoints(); icon.count:SetPoint("TOPRIGHT",-2,-2)
  icon.time=ui.label(icon,"",0,0,"GameFontHighlightSmall",240); icon.time:SetJustifyH("CENTER")
  for _,fs in ipairs({icon.nameLabel,icon.recipient,icon.timer,icon.count,icon.time}) do T.Track(fs,"preview") end
  holder.hint=ui.label(holder,kind=="supply" and "What is running low" or kind=="camp" and "Camp timer and rest stacks" or "Hidden icon: binding stays active",14,-(holder:GetHeight()-27),"GameFontDisableSmall",232)
  holder.hint:SetJustifyH("CENTER")
  if not campLike then
    holder.hint:Hide()
    if self:ModuleOn("consumables") then
      holder.manualCaption=ui.label(holder,"Consumables",14,-164,"GameFontDisableSmall",232)
      holder.manualCaption:SetJustifyH("CENTER")
      holder.manualSamples={}
      for i,spec in ipairs({{"INV_Misc_Food_33",20},{"INV_Potion_65",3},{"INV_Potion_93",0}}) do
        local sample=CreateFrame("Frame",nil,holder); sample:SetSize(22,22); sample:SetPoint("TOPLEFT",93+(i-1)*26,-182); sample:EnableMouse(false)
        sample.icon=sample:CreateTexture(nil,"ARTWORK"); sample.icon:SetAllPoints(); sample.icon:SetTexture("Interface\\Icons\\"..spec[1]); sample.icon:SetDesaturated(spec[2]==0)
        sample.count=sample:CreateFontString(nil,"OVERLAY","GameFontNormalSmall"); sample.count:SetPoint("BOTTOMRIGHT",1,-1); sample.count:SetText(tostring(spec[2]))
        sample.count:SetTextColor(1,spec[2]==0 and .3 or spec[2]<=3 and .7 or 1,spec[2]==0 and .3 or spec[2]<=3 and .1 or 1)
        holder.manualSamples[i]=sample
      end
    end
  end
  holder.icon=icon; holder.kind=kind
  if kind=="buff" then self:CreateIconSwipe(icon) end
  holder:HookScript("OnHide",function() B:StopIconDemo(icon) end)
  return holder
end
-- Only the visible preview owns a clock. Never borrow a live action or
-- its timers. Let native animations run between whole-second changes.
function B:StopIconDemo(icon)
  if icon.demoKey then
    icon:SetScript("OnUpdate",nil)
    icon.demoKey=nil; icon.demoUrgency=nil; icon.demoSettled=nil
    if icon.swipe then icon.swipe:Hide() end
  end
  self:StopIconEffect(icon)
end

local function sampleTick(icon,elapsed)
  if A.Combat() then return end
  local t=icon.demoTime+elapsed
  local camp=icon.demoCamp
  local period=camp and 45 or 10
  local restart=t>=period
  icon.demoTime=t%period
  local second=math.floor(icon.demoTime)
  if not restart and second==icon.demoSecond then return end
  icon.demoSecond=second
  if camp then
    B:PaintCampLabel(icon,{active=true,remaining=45-second,bagStacks=2,bagRemaining=7199-second,bagActive=true},false)
    return
  end
  local d=B.db
  local left=math.max(0,8-second)
  icon.timer:SetText(left.."s")
  if icon.swipe then
    if d.showSwipe and left>0 then
      if restart or second==0 then
        pcall(icon.swipe.SetCooldown,icon.swipe,GetTime()-icon.demoTime,8)
      end
      icon.swipe:Show()
    else icon.swipe:Hide() end
  end
  icon.demoUrgency=left==0 and "red" or left<=4 and "amber" or nil
  icon.demoSettled=d.effectOnce and second>=B:EffectFlashDuration(d) or false
  B:ApplyIconEffect(icon,true,d)
end

local function startSample(icon,camp,effect)
  local d=B.db
  local key=table.concat({B:IconEffectStyle(effect),tostring(effect.effectColor),tostring(effect.effectSpeed),
    tostring(d.effectOnce),tostring(d.effectUrgency),tostring(d.showSwipe),tostring(d.optionsReduceMotion),
    tostring(icon.buffTapIconStyle),tostring(icon:GetWidth())},":")
  if icon.demoKey~=key then
    icon.demoKey=key; icon.demoTime=0
    icon:SetScript("OnUpdate",sampleTick)
  end
  icon.demoCamp=camp; icon.demoSecond=nil
  sampleTick(icon,0)
end

function B:StopOptionsPreviews()
  for _,preview in pairs(self.optionsPreviews or {}) do self:StopIconDemo(preview.icon) end
end
function B:UpdateOptionsPreviews()
  local f=self.options; if not f or not self.optionsPreviews then return end
  for kind,preview in pairs(self.optionsPreviews) do
    local icon=preview.icon; local active=f:IsShown() and f.activeTab==8 and f.appearanceView==kind
    if active and kind=="supply" then
      local d=self.db; self:NormalizeSupplyReminder()
      local shown=math.min(96,d.supplySize); icon:SetSize(shown,shown); icon:SetAlpha(d.supplyOpacity)
      -- Preview your own supplies: something low first, then the first item you track, else a plain bag.
      local warnings=self:SupplyVisibleWarnings()
      local sample=warnings[1] or (self.supplyWarnings or {})[1]
      if not sample then local ok,list=pcall(self.SupplyDisplayEntries,self); sample=ok and list and list[1] or nil end
      sample=sample or {name=self:Text("Your item"),count=2,settings={target=8},icon="Interface\\Icons\\INV_Crate_01"}
      icon.icon:SetTexture(sample.icon or "Interface\\Icons\\INV_Crate_01")
      for _,fs in ipairs({icon.nameLabel,icon.recipient,icon.timer,icon.count}) do fs:Hide() end
      icon.time:Show(); self:StyleSupplyLabel(icon.time,icon)
      self:PaintSupplyLabel(icon,sample,warnings)
      self:ApplyIconStyle(icon,icon.icon,d.supplyIconStyle)
      self:ApplyIconEffect(icon,true,{effectStyle=d.supplyEffectStyle,effectColor=d.supplyEffectColor,effectSpeed=d.supplyEffectSpeed})
      preview.hint:SetText(self:Text("What is running low")); icon.icon:SetAlpha(1)
    elseif not active then self:StopIconDemo(icon) else
      local d=self.db; local camp=kind=="camp"
      local shown=math.min(camp and 96 or 64,camp and d.campSize or d.size); icon:SetSize(shown,shown); icon:SetAlpha(camp and d.campOpacity or d.opacity)
      local previewIconY
      if not camp then
        local size=math.max(10,d.labelSize or 10); local gap=d.labelGap or 5
        local names=(d.showBuffName and 1 or 0); local recipients=(d.showTargetName and 1 or 0)
        local upper=d.labelPosition=="below" and 0 or d.labelPosition=="above" and names+recipients or names
        local lower=d.labelPosition=="above" and 0 or d.labelPosition=="below" and names+recipients or recipients
        local side=d.labelPosition=="left" or d.labelPosition=="right"
        if side then upper,lower=0,0 end
        local top=upper>0 and upper*size+gap+(upper-1)*2 or 0
        local bottom=lower>0 and lower*size+gap+(lower-1)*2 or 0
        -- Center the entire display below the heading, including the smaller strip.
        local rawSampleSize=self:ManualConsumableIconSize()
        local available=preview:GetHeight()-54
        local sampleSize=math.min(rawSampleSize,math.max(16,available-top-bottom-52))
        local strip=self:ModuleOn("consumables") and 28+sampleSize or 0
        shown=math.min(shown,math.max(24,available-strip-top-bottom)); icon:SetSize(shown,shown)
        local block=top+shown+bottom
        local start=42+math.max(0,(available-block-strip)/2)
        previewIconY=-start-top
        local hideSamples=d.showReminder==false
        for i,sample in ipairs(preview.manualSamples or {}) do
          self:ApplyIconStyle(sample,sample.icon,d.iconStyle)
          sample:SetSize(sampleSize,sampleSize); sample:ClearAllPoints()
          sample:SetPoint("TOP",preview,"TOP",(i-2)*(sampleSize+4),-start-block-28); sample:SetAlpha(d.opacity)
          sample:SetShown(not hideSamples)
        end
        if preview.manualCaption then
          preview.manualCaption:ClearAllPoints(); preview.manualCaption:SetPoint("TOP",preview,"TOP",0,-start-block-10)
          preview.manualCaption:SetAlpha(d.opacity)
          preview.manualCaption:SetShown(not hideSamples)
        end
      end
      local sample
      if not camp then for _,def in ipairs(self.Buffs) do if def.class==A.Class("player") and def.kind~="group" then sample=def; break end end end
      icon.icon:SetTexture(camp and 135805 or sample and sample.icon or "Interface\\AddOns\\BuffTap\\Media\\BuffTapIcon")
      icon.nameLabel:SetShown(not camp and d.showBuffName); icon.recipient:SetShown(not camp and d.showTargetName)
      local sampleName=sample and ((sample.ranks and sample.ranks[1] and A.Call(C_Spell and C_Spell.GetSpellName,sample.ranks[1])) or sample.name)
      icon.nameLabel:SetText(sampleName or self:Text("Buff reminder")); icon.recipient:SetText(A.Call(UnitName,"player") or "Player")
      icon.timer:ClearAllPoints(); icon.timer:SetPoint("BOTTOM",icon,"BOTTOM",0,3); icon.timer:SetShown(not camp and d.showTimer)
      icon.count:SetShown(not camp and d.showGroupBadge)
      if camp then
        self:ApplyIconStyle(icon,icon.icon,d.campIconStyle)
      else
        icon.time:Hide()
        self:ApplyReminderStyle(icon)
        local side=d.labelPosition=="left" or d.labelPosition=="right"
        local gap=d.labelGap or 5
        local maxWidth=math.max(1,preview:GetWidth()-shown-gap-24)
        local widest=0
        for _,label in ipairs({icon.nameLabel,icon.recipient}) do
          label:SetWordWrap(not side)
          if side then
            label:SetWidth(0)
            local width=math.min(maxWidth,math.ceil(label:GetStringWidth())+2)
            label:SetWidth(width)
            if label:IsShown() then widest=math.max(widest,width) end
          else
            label:SetWidth(240)
          end
        end
        local x=widest>0 and (widest+gap)/2 or 0
        if d.labelPosition=="right" then x=-x end
        icon:ClearAllPoints(); icon:SetPoint("TOP",preview,"TOP",x,previewIconY)
      end
      local effect=camp and {effectStyle=d.campEffectStyle,effectColor=d.campEffectColor,effectSpeed=d.campEffectSpeed} or d
      local hidden=not camp and d.showReminder==false
      if hidden then
        self:StopIconDemo(icon); icon.timer:Hide()
      else
        if camp then self:ApplyIconEffect(icon,true,effect) end
        startSample(icon,camp,effect)
      end
      preview.hint:SetText(self:Text(camp and "Camp timer and rest stacks" or hidden and "Icon hidden. Your binding stays active." or "Sample only. No buffs are cast."))
      preview.hint:SetShown(camp or hidden)
      icon.icon:SetAlpha(hidden and .18 or 1)
    end
  end
end
B.EffectChoices={{key="none",name="Effect: None"},{key="soft",name="Effect: Soft glow"},{key="pulse",name="Effect: Pulse"},{key="pixel",name="Effect: Pixel border"},{key="autocast",name="Effect: Sparkles"},{key="proc",name="Effect: Spell glow"},{key="shine",name="Effect: Shine"},{key="ripple",name="Effect: Ripple"},{key="bounce",name="Effect: Bounce"},{key="orbit",name="Effect: Orbit"}}
B.EffectColorChoices={{key="gold",name="Colour: Gold"},{key="cyan",name="Colour: Cyan"},{key="green",name="Colour: Green"},{key="red",name="Colour: Red"},{key="white",name="Colour: White"}}
B.EffectSpeedChoices={{key="slow",name="Speed: Slow"},{key="normal",name="Speed: Normal"},{key="fast",name="Speed: Fast"}}
function B:BuildReminderEditor(parent,kind,ui)
  local f=self.options; local d=self.db
  -- The Supplies reminder uses the camping layout with its own settings.
  local sup=kind=="supply"
  if sup then
    self:NormalizeSupplyReminder()
    local function sel(key,width,choices) return ui.selector(parent,"",0,0,width,choices,function(v) B:VisualSetting(key,v) end) end
    f.supplyTextFont=sel("supplyTextFont",228,function() return B:ReminderFonts(B.db.supplyTextFont) end)
    f.supplyTextColor=sel("supplyTextColor",228,function() return B:ReminderColors(true) end)
    f.supplyTextOutline=sel("supplyTextOutline",228,function() return B:TextOutlineChoices() end)
    f.supplyEffect=sel("supplyEffectStyle",232,function() return B.EffectChoices end)
    f.supplyColor=sel("supplyEffectColor",232,function() return B.EffectColorChoices end)
    f.supplySpeed=sel("supplyEffectSpeed",232,function() return B.EffectSpeedChoices end)
    f.supplyShowName=ui.check(parent,"Item name",0,0,function(c) B:VisualSetting("supplyShowName",c:GetChecked()==true) end)
    f.supplyShowCount=ui.check(parent,"Count / want",0,0,function(c) B:VisualSetting("supplyShowCount",c:GetChecked()==true) end)
  end
  local camp=kind=="camp" or sup
  local function K(campKey) return sup and (campKey:gsub("^camp","supply")) or campKey end
  section(ui,parent,"Layout",12,-12,416,camp and 102 or 114)
  local textShift=camp and 88 or 158
  section(ui,parent,"Text",12,-130-textShift,416,camp and 246 or 234)
  -- Buff reminder: Icon card (with Show icon as its first row), Preview, then Effect.
  -- Icon, Preview and Effect must end above the status bar (about -630).
  local ey=camp and 0 or 2
  section(ui,parent,"Effect",444,camp and -318 or -436,260,camp and 146 or 190)
  local function change(key,value) self:VisualSetting(key,value) end
  local function slider(key,title,x,y,min,max,step,width,multiplier)
    -- "Icon size (px)" becomes the label "Icon size" with "px" shown inside the value field.
    local plain,unit=title:match("^(.-)%s*%((.-)%)$"); title=plain or title
    ui.label(parent,title,x,y-3,"GameFontHighlightSmall",120)
    local s=ui.slider(parent,min,max,step,width or 228,function(v) return tostring(v) end,function(_,v) change(key,multiplier and v/multiplier or v) end)
    s:SetPoint("TOPLEFT",x+126,y); s.visualKey=key; s.visualMultiplier=multiplier; if unit then s:SetUnit(unit) end
    f.refinedSliders[#f.refinedSliders+1]=s; f.finderVisual=f.finderVisual or {}; f.finderVisual[key]=s; return s
  end
  local size=slider(camp and K("campSize") or "size","Icon size (px)",26,camp and -48 or -40,24,camp and 96 or 160,1,228)
  local opacity=slider(camp and K("campOpacity") or "opacity","Opacity (%)",26,camp and -84 or -68,camp and 25 or 0,100,1,228,100)
  if not camp then
    f.sizeEdit=size.valueEdit; f.opacityEdit=opacity.valueEdit
    if self:ModuleOn("consumables") then
      slider("manualConsumableSize","Click icon size (px)",26,-96,16,44,1,228)
    end
  end
  local font=sup and f.supplyTextFont or camp and f.campingTextFont or f.fontButton
  ui.label(parent,"Font",26,-171-textShift,"GameFontHighlightSmall",110); place(font,parent,152,-164-textShift,228,26)
  slider(camp and K("campTextSize") or "labelSize","Text size (px)",26,camp and -300 or -208-textShift,8,20,1,228)
  slider(camp and K("campTextGap") or "labelGap","Text spacing (px)",26,camp and -340 or -248-textShift,0,20,1,228)
  local outline=sup and f.supplyTextOutline or camp and f.campingTextOutline or f.labelOutlineButton
  local color=sup and f.supplyTextColor or camp and f.campingTextColor or f.colorButton
  ui.label(parent,"Outline",26,camp and -384 or -296-textShift,"GameFontHighlightSmall",110); place(outline,parent,152,camp and -376 or -288-textShift,228,26)
  ui.label(parent,"Text colour",26,camp and -424 or -336-textShift,"GameFontHighlightSmall",110); place(color,parent,152,camp and -416 or -328-textShift,228,26)
  local effect=sup and f.supplyEffect or camp and f.campingEffect or f.effectButton
  local effectColor=sup and f.supplyColor or camp and f.campingColor or f.effectColorButton
  local speed=sup and f.supplySpeed or camp and f.campingSpeed or f.effectSpeedButton
  place(effect,parent,458,camp and -356 or -472,232,26); place(effectColor,parent,458,camp and -392 or -502,232,26); place(speed,parent,458,camp and -428 or -532,232,26)
  if not camp then place(f.effectUrgency,parent,458,-566); place(f.effectOnce,parent,458,-596) end
  section(ui,parent,"Visible labels",12,-130,416,camp and 72 or 142)
  if sup then
    place(f.supplyShowName,parent,26,-162); place(f.supplyShowCount,parent,208,-162)
  elseif camp then
    place(f.campingCountdown,parent,26,-162); place(f.campingStacks,parent,208,-162)
  else
    place(f.buffNameCheck,parent,26,-162); place(f.targetNameCheck,parent,208,-162)
    place(f.timerCheck,parent,26,-192); place(f.groupBadgeCheck,parent,208,-192)
    place(f.showReminderCheck,parent,458,-46,184,24); f.showReminderCheck.Text:SetText(self:Text("Show icon"))
  end
  local actionY=camp and -496 or -592
  local move=ui.button(parent,"Move reminders",26,actionY,184,function() B:MoveAllFrames(sup and "supply" or camp and "camp" or "buff") end)
  if not camp then f.moveReminders=move; place(f.resetLookButton,parent,230,actionY,184,26); f.resetLookButton:SetText(self:Text("Reset look & position")) end
  if sup then T.Confirm(ui.button(parent,"Reset look & position",230,actionY,184,function()
    if A.Combat() then return end
    for _,k in ipairs({"supplyOnTop","supplySize","supplyOpacity","supplyEffectStyle","supplyEffectColor","supplyEffectSpeed","supplyTextFont","supplyTextSize","supplyTextColor","supplyTextOutline","supplyTextGap","supplyShowName","supplyShowCount","supplyIconStyle","supplyX","supplyY"}) do B.db[k]=nil end
    B:ResetReminderPosition("supply"); B:NormalizeSupplyReminder(); B:UpdateSupplyBadge(); B:Options()
  end))
  elseif camp then T.Confirm(ui.button(parent,"Reset look & position",230,actionY,184,function()
    if A.Combat() then return end
    for k,v in pairs({campOnTop=false,campSize=40,campOpacity=1,campIconStyle="classic",campEffectStyle="soft",campEffectColor="gold",campEffectSpeed="normal",campTextFont="default",campTextSize=0,campTextColor="white",campTextOutline="outline",campTextGap=4,campShowCountdown=true,campShowStacks=true}) do B.db[k]=v end
    B:ResetReminderPosition("camp"); B:NormalizeCamping(); B:UpdateCamping(); B:Options()
  end)) end
  local layerKey=sup and "supplyOnTop" or camp and "campOnTop" or "reminderOnTop"
  f.overlayLayers=f.overlayLayers or {}
  local layerSwitch=ui.check(parent,"Keep above other windows",camp and 458 or (self:ModuleOn("consumables") and 230 or 26),camp and -497 or -554,function(c) B:VisualSetting(layerKey,c:GetChecked()==true) end)
  f.overlayLayers[layerKey]=layerSwitch
  layerSwitch:HookScript("OnEnter",function(control)
    T.Tooltip(control,B:Text("Keep above other windows"),B:Text(camp and "Off: normal game windows open above this reminder. On: this reminder uses a higher layer. Changes are applied outside combat." or "Off: normal game windows open above the reminder. On: it uses a higher layer. Also applies to buff queue icons, consumable icons (including detached icons) and combat expiry warnings. Changes are applied outside combat."))
  end)
  if not camp and self:ModuleOn("consumables") then
    f.detachConsumables=ui.check(parent,"Detach consumables",26,-554,function(c)
      if B:SetManualConsumablesDetached(c:GetChecked()==true) then B:UpdateRefinedOptions() end
    end)
    f.detachConsumables:HookScript("OnEnter",function(s)
      T.Tooltip(s,B:Text("Detach consumables"),B:Text("Detached consumables can be positioned separately with Move reminders or Edit Mode."))
    end)
  end
  -- Icon: style for both reminders; label placement, countdown sweep and out-of-range display for the buff reminder.
  section(ui,parent,"Icon",444,-12,260,camp and 76 or 188)
  local sy=camp and 0 or -20
  ui.label(parent,"Style",458,-54+sy,"GameFontHighlightSmall",76)
  local styleKey=camp and K("campIconStyle") or "iconStyle"
  local style=ui.selector(parent,"",540,-48+sy,150,function() return B:IconStyleChoices() end,function(v) change(styleKey,v) end)
  if sup then f.supplyIconStyleButton=style elseif camp then f.campIconStyleButton=style else
    f.iconStyleButton=style
    ui.label(parent,"Position",26,-234,"GameFontHighlightSmall",110)
    f.labelPositionButton=ui.selector(parent,"",152,-228,228,function() return {{key="split",name="Split"},{key="above",name="Above icon"},{key="below",name="Below icon"},{key="left",name="Left of icon"},{key="right",name="Right of icon"}} end,function(v) change("labelPosition",v) end)
    f.swipeCheck=ui.check(parent,"Rebuff countdown sweep",458,-108,function(c) change("showSwipe",c:GetChecked()==true) end)
    f.rangeCheck=ui.check(parent,"Grey out-of-range buffs",458,-138,function(c) change("showOutOfRange",c:GetChecked()==true) end)
    f.queueCheck=ui.check(parent,"Show next buffs below",458,-168,function(c) change("buffQueue",c:GetChecked()==true) end)
    f.queueCheck:HookScript("OnEnter",function(s)
      T.Tooltip(s,B:Text("Show next buffs below"),B:Text("Shows up to four more buffs that are due as smaller icons under the reminder. Click one to cast it. A number shows how many players need it. Group spells and key bindings stay on the main reminder. Hidden in combat."))
    end)
  end
  self.optionsPreviews[kind]=self:CreateOptionsPreview(parent,kind,ui)
end
local MAIN_MACRO={name="BuffTap",alternate="BuffTap Bar",icon=136078,body="/click BuffTapActionButton LeftButton 1"}
local NEARBY_MACRO={name="BuffTap Nearby",alternate="BT Nearby",icon=136065,body="/click BuffTapNearbyActionButton LeftButton 1"}

local function createActionBarMacro(macro)
  if A.Combat() then B.Print(B:Text("Settings are available after combat.")); return end
  local unavailable=B:Text("Could not create the action-bar macro.")
  if type(GetNumMacros)~="function" or type(GetMacroInfo)~="function" then B.Print(unavailable); return end
  local limit=Constants and Constants.MacroConsts and Constants.MacroConsts.MAX_ACCOUNT_MACROS or 120
  local ok,accountCount,characterCount=pcall(GetNumMacros)
  if not ok or not A.Number(accountCount) or not A.Number(characterCount) then B.Print(unavailable); return end

  local names={}
  local function scan(first,last,accountWide)
    for i=first,last do
      local ok,name,_,body=pcall(GetMacroInfo,i)
      if not ok or not A.Text(name) or not A.Public(body) then return false end
      names[name:lower()]=true
      if accountWide and type(body)=="string" and body:match("^%s*(.-)%s*$")==macro.body then
        return true,name
      end
    end
    return true
  end

  local read,name=scan(1,accountCount,true)
  if not read then B.Print(unavailable); return end
  if name then B.Print(B:Text("Find %s under General Macros (/macro) and drag it to your action bar.",name)); return true end
  if accountCount>=limit then B.Print(B:Text("General Macros is full. Free a slot to create the BuffTap macro.")); return end
  if not scan(limit+1,limit+characterCount,false) then B.Print(unavailable); return end

  name=macro.name
  if names[name:lower()] then
    name=macro.alternate
    local suffix=2
    while names[name:lower()] do
      name=macro.alternate.." "..suffix
      suffix=suffix+1
    end
  end
  local id=A.Call(CreateMacro,name,macro.icon,macro.body)
  if not A.Number(id) or id<=0 then B.Print(unavailable); return end
  B.Print(B:Text("Find %s under General Macros (/macro) and drag it to your action bar.",name))
  return true
end

function B:BuildRefinedOptions(ui,tabs)
  local f=self.options; self.refinedUI=ui; f.refinedSliders={}; self.optionsPreviews={}
  -- Hide the old appearance composition, then reuse its existing controls and callbacks.
  local app=f.pages[tabs.Appearance]
  for _,child in ipairs({app:GetChildren()}) do if child~=app.NineSlice then child:Hide() end end
  for _,region in ipairs({app:GetRegions()}) do if region.optionsLabel or region.optionsDecoration then region:Hide() end end
  f.appearancePanes={}; f.appearanceTabs={}; f.appearanceView="buff"
  -- Sub-tabs are sized to their labels with equal padding and centred on the page rule, so the gaps look even.
  local tabList={{"buff","Buff reminder"},{"camp","Camping"},{"supply","Supplies"},{"cards","Cards"},{"nearby","Nearby window"},{"binding","Binding & sound"},{"interface","Interface"}}
  if not self:ModuleOn("nearby") then table.remove(tabList,5) end
  if not self:ModuleOn("supplies") then table.remove(tabList,3) end
  if not self:ModuleOn("camping") then table.remove(tabList,2) end
  local probe=app:CreateFontString(nil,"OVERLAY",T.fonts.Tab); local textWidths={}
  for i,entry in ipairs(tabList) do
    probe:SetText(self:Text(entry[2])); local w=probe:GetStringWidth(); textWidths[i]=type(w)=="number" and w or 80
  end
  probe:Hide()
  -- LayoutAppearanceTabs places them: Icons and Cards show different tabs.
  f.appearanceTabOrder={}; f.appearanceTabWidths={}
  for i,entry in ipairs(tabList) do
    local key=entry[1]; local pane=CreateFrame("Frame",nil,app); pane:SetPoint("TOPLEFT",0,-104); pane:SetPoint("BOTTOMRIGHT",0,0); pane:Hide(); f.appearancePanes[key]=pane
    f.appearanceTabOrder[i]=key; f.appearanceTabWidths[key]=textWidths[i]
    f.appearanceTabs[key]=ui.flatButton(app,entry[2],12,-68,math.floor(textWidths[i]+36),function() B:SetAppearanceView(key) end)
    f.appearanceTabs[key].navStyle="underline"
  end
  T.Rule(app,12,-95,692)
  self:BuildReminderEditor(f.appearancePanes.buff,"buff",ui)
  if f.appearancePanes.camp then self:BuildReminderEditor(f.appearancePanes.camp,"camp",ui) end
  if f.appearancePanes.supply then self:BuildSupplyAppearance(f.appearancePanes.supply,ui) end
  self:BuildCardOptions(f.appearancePanes.cards,ui,section); self:BuildStyleSwitch(app,ui); self:LayoutAppearanceTabs()
  local binding=f.appearancePanes.binding
  section(ui,binding,"Binding",12,-12,692,140); place(f.bindingText,binding,26,-52,340)
  T.Variant(ui.button(binding,"Set binding",398,-46,134,function() B:CaptureBinding() end),"primary")
  T.Confirm(ui.button(binding,"Clear",546,-46,142,function() if A.Combat() then return end; B.db.keys={}; B.appearance=nil; B:RequestRefresh("clear binding",0); B:Options() end))
  -- Optional second key for Nearby: when set, the main key only covers you and your group.
  if self:ModuleOn("nearby") then
    f.nearbyBindingText=ui.label(binding,"",26,-88,"GameFontHighlight",360)
    ui.button(binding,"Set Nearby key",398,-82,134,function() B:CaptureBinding("nearby") end)
    T.Confirm(ui.button(binding,"Clear",546,-82,142,function() if A.Combat() then return end; B.db.nearbyKeys={}; if B.nearbyFrame then B:UpdateNearbyWindow() end; B:RequestRefresh("clear nearby binding",0); B:Options() end))
    ui.label(binding,"Keys work only when a buff is ready. With a Nearby key set, your main key covers only you and your group.",26,-124,"GameFontDisableSmall",650)
  end
  section(ui,binding,"Default sounds",12,-168,692,320)
  f.categorySounds={}
  local sounds={{f.reminderSoundButton,"Reminder sound","reminder"},{f.supplySoundButton,"Supply sound","supply"},{f.campSoundButton,"Camp sound","camp"},{f.cleanseSoundButton,"Cleanse sound","cleanse"},{f.socialSoundButton,"Friend sound","social"}}
  if not f.socialSoundButton then table.remove(sounds,5) end
  if not f.cleanseSoundButton then table.remove(sounds,4) end
  if not f.campSoundButton then table.remove(sounds,3) end
  if not f.supplySoundButton then table.remove(sounds,2) end
  local soundStep=math.min(46,144/math.max(1,#sounds-1))
  for i,entry in ipairs(sounds) do
    local y=-204-(i-1)*soundStep; ui.label(binding,entry[2],26,y-5,"GameFontHighlightSmall",130); place(entry[1],binding,166,y,330,26)
    local kind=entry[3]
    local field=({reminder="reminderSound",supply="supplySound",camp="campAlertSound",cleanse="cleanseSound",social="socialSound"})[kind]
    entry[1].getSelection=function() return B.db[field] end
    if kind=="cleanse" then ui.help(entry[1],"Cleanse sound","Out of combat only. Nearby actions and combat cleanse frames are silent.") end
    ui.button(binding,"Preview",510,y,124,function() B:PlayAlert(kind,true) end)
    local toggle=ui.button(binding,"",644,y,44,function() B:SetAlertCategoryEnabled(kind,not B:AlertCategoryEnabled(kind)); B:Options() end)
    toggle.glyph=toggle:CreateTexture(nil,"ARTWORK"); toggle.glyph:SetSize(18,18); toggle.glyph:SetPoint("CENTER")
    toggle:SetScript("OnEnter",function(btn) T.Tooltip(btn,B:Text(entry[2]),B:Text(B:AlertCategoryEnabled(kind) and "Sound on. Click to mute this category." or "Sound off. Click to enable this category.").."\n"..B:Text("Only changes sound. Visual reminders and feature settings stay as configured. Preview plays even when muted.")) end)
    toggle:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
    f.categorySounds[kind]=toggle
  end
  if self:ModuleOn("nearby") then
    -- Friend sound: when a friend or guild member first shows up in Nearby (off by default).
    f.socialAlert=ui.check(binding,"Alert me when a friend or guildmate appears in Nearby",26,-386,function(c)
      if A.Combat() then c:SetChecked(B.db.nearbySocialAlert==true); return end
      B.db.nearbySocialAlert=c:GetChecked()==true; if B.db.nearbySocialAlert then B:SettleSocialAlerts(3) end; B:Options()
    end)
    f.socialAlert:HookScript("OnEnter",function(s) T.Tooltip(s,B:Text("Friend and guildmate alert"),B:Text("Plays the friend sound and briefly highlights their row the first time a friend or guild member shows up in the Nearby list. At most once per player an hour, never in combat or instances, and not for people in your group.")) end)
    f.socialAlert:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
    f.socialFriends=ui.check(binding,"Friends",510,-386,function(c) if A.Combat() then c:SetChecked(B.db.nearbySocialFriends~=false); return end; B.db.nearbySocialFriends=c:GetChecked()==true end)
    f.socialGuild=ui.check(binding,"Guild",604,-386,function(c) if A.Combat() then c:SetChecked(B.db.nearbySocialGuild~=false); return end; B.db.nearbySocialGuild=c:GetChecked()==true end)
  end
  ui.label(binding,"Audio channel",26,-426,"GameFontHighlightSmall",130); place(f.channelButton,binding,166,-420,196,26)
  ui.label(binding,"Minimum interval",380,-426,"GameFontHighlightSmall",130); place(f.soundInterval,binding,510,-420,178,24)
  f.soundCheck:Hide()
  ui.label(binding,"Default sounds for each category. Per-buff switches control whether they play.",26,-460,"GameFontDisableSmall",650)
  -- Quick access and the buff reminder position share one card: icons and reset on the first row, coordinates on the second.
  section(ui,binding,"Quick access",12,-504,692,151); place(f.minimapCheck,binding,26,-544); place(f.brokerCheck,binding,200,-544)
  if self:ModuleOn("nearby") then
    f.nearbySeparateSlot=ui.check(binding,"Separate Nearby slot",26,-615,function(c)
      if A.Combat() then c:SetChecked(B.db.nearbySeparateMacro==true); return end
      B.db.nearbySeparateMacro=c:GetChecked()==true
      B:RequestRefresh("Nearby action-bar slot",0); B:Options()
    end)
    if f.nearbySeparateSlot.Text then f.nearbySeparateSlot.Text:SetWidth(206) end
    ui.help(f.nearbySeparateSlot,"Separate Nearby slot","Use a second action-bar slot for Nearby. Turn this off to use your main binding for Nearby again if you have no Nearby key.")
  end
  f.actionBarMacroButton=ui.button(binding,"Create action-bar macro",278,-614,200,function() createActionBarMacro(MAIN_MACRO) end)
  if self:ModuleOn("nearby") then
    f.nearbyMacroButton=ui.button(binding,"Create Nearby macro",488,-614,200,function()
      if A.Combat() then B.Print(B:Text("Settings are available after combat.")); return end
      if not B:CreateNearbyMacroButton() then B.Print(B:Text("Could not create the action-bar macro.")); return end
      if createActionBarMacro(NEARBY_MACRO) then
        B.db.nearbySeparateMacro=true
        B:RequestRefresh("Nearby action-bar slot",0); B:Options()
      end
    end)
  end
  T.PlaceCentered(f.actionBarMacroButton,278,-627)
  if f.nearbyMacroButton then T.PlaceCentered(f.nearbyMacroButton,488,-627) end
  ui.help(f.actionBarMacroButton,"Create action-bar macro","Adds your main BuffTap action to General Macros (/macro).")
  if f.nearbyMacroButton then ui.help(f.nearbyMacroButton,"Create Nearby macro","Only needed if you want a second button for Nearby on your action bar. This turns on Separate Nearby slot.") end
  local interface=f.appearancePanes.interface
  section(ui,interface,"Interface",12,-12,692,516)
  ui.label(interface,"Accent colour",26,-62,"GameFontHighlightSmall",180)
  f.accentMode=ui.selector(interface,"",226,-56,462,function() return {{key="gold",name="BuffTap gold"},{key="class",name="My class"},{key="custom",name="Custom colour"}} end,function(v) B:VisualSetting("optionsAccentMode",v) end)
  f.accentRowLabel=ui.label(interface,"Active accent",26,-106,"GameFontHighlightSmall",190)
  -- The input box draws its frame 5 px left of its anchor; offset it so its left edge lines up with the rows above and below.
  f.accentHex=ui.editbox(interface,231,-100,107,false); f.accentHex:SetHeight(26); f.accentHex:SetFontObject(T.FontName("GameFontHighlightSmall"))
  f.accentHex:SetScript("OnEnterPressed",function(s) local value=(s:GetText() or ""):gsub("#",""); if value:match("^%x%x%x%x%x%x$") then B:VisualSetting("optionsAccentColor",value); B:VisualSetting("optionsAccentMode","custom") end; s:ClearFocus(); B:Options() end)
  f.accentHex:SetScript("OnEscapePressed",function(s) s:ClearFocus(); B:Options() end)
  f.accentPick=ui.button(interface,"Pick colour",354,-100,158,function() B:OpenAccentPicker() end)
  -- Swatch: the accent colour currently in use.
  f.accentSwatch=CreateFrame("Frame",nil,interface,"BackdropTemplate"); f.accentSwatch:SetSize(40,26); f.accentSwatch:SetPoint("TOPLEFT",526,-100)
  f.accentSwatch:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"}); T.Round(f.accentSwatch,5,"surface"); T.LockBorder(f.accentSwatch,1,1,1,.25)
  f.accentSwatchText=ui.label(interface,"",576,-98,"GameFontDisableSmall",112); f.accentSwatchText:SetJustifyH("LEFT")
  ui.label(interface,"Window scale",26,-154,"GameFontHighlightSmall",180)
  f.optionsScaleSlider=ui.slider(interface,65,125,5,462,tostring,function(_,v) B:VisualSetting("optionsScale",v/100) end); f.optionsScaleSlider:SetPoint("TOPLEFT",226,-150); f.optionsScaleSlider:SetUnit("%"); f.optionsScaleSlider.visualKey="optionsScale"; f.optionsScaleSlider.visualMultiplier=100; f.refinedSliders[#f.refinedSliders+1]=f.optionsScaleSlider
  f.reduceMotion=ui.check(interface,"Reduce animation",26,-198,function(c) B:VisualSetting("optionsReduceMotion",c:GetChecked()==true) end)
  ui.label(interface,"Accent colours are adjusted when necessary to stay readable. Warning and player-class colours stay distinct.",26,-242,"GameFontDisableSmall",650)
  ui.label(interface,"Language",26,-292,"GameFontHighlightSmall",180)
  f.languageChoice=ui.selector(interface,"",226,-286,462,function() return B:LanguageChoices() end,function(v) if B:SetLanguagePreference(v) then B:Options() end end,"scroll")
  f.languageChoice:SetText(B:LanguageLabel(B:LanguagePreference()))
  ui.label(interface,"All characters. Reload to apply. Spell and item names keep the game's language.",26,-330,"GameFontDisableSmall",458)
  f.languageReload=ui.button(interface,"Reload UI",510,-328,178,function() B:ReloadInterface() end)
  ui.label(interface,"Outgoing message language",26,-390,"GameFontHighlightSmall",186)
  f.chatLanguageChoice=ui.selector(interface,"",226,-384,462,function()
    return {{key="enUS",name="English"},{key="addon",name="Follow addon language"}}
  end,function(value)
    if B:SetChatLanguagePreference(value) then
      f.chatLanguageChoice:SetText(value=="enUS" and "English" or B:Text("Follow addon language"))
      B:Options()
    end
  end)
  f.chatLanguageChoice:SetText(B:ChatLanguagePreference()=="enUS" and "English" or B:Text("Follow addon language"))
  ui.label(interface,"Applies immediately to buff requests and thank-you whispers. Custom text is kept.",26,-425,"GameFontDisableSmall",662)
  local restoreInterface=T.Confirm(ui.button(interface,"Restore interface defaults",462,-474,230,function()
    if A.Combat() then return end
    B.db.optionsAccentMode="class"; B.db.optionsAccentColor="75c8da"; B.db.optionsScale=1; B.db.optionsReduceMotion=false
    B:NormalizeVisualOptions(); if T.Refresh then T.Refresh() end; B:Options()
  end))
  T.Variant(restoreInterface,"danger")
  f.restoreInterface=restoreInterface -- anchor for SettingsFinder "interface.reset" (P2-12)
  -- Keep the sidebar status lights in step with each page switch.
  for _,control in pairs({f.friendlyTarget,f.weaponEnable,f.consumablesEnable,f.supplyEnable,f.placeEnable,f.campingEnable,f.nearbyEnable,f.groupEnable,f.blessingGroupEnable}) do
    if control then control:HookScript("OnClick",function() B:UpdateNavStatus() end) end
  end
  if f.campingPage then self:RefineCampingPage(ui,tabs) end
  if self:ModuleOn("nearby") then self:RefineNearbyPage(ui,tabs) end
  self:BuildPatchNotesPage(ui,tabs)
  if self:ModulePageOn(tabs.Cleanse) then self:BuildCleansePage(ui,tabs,headerSwitch,section) end
  if self:ModuleOn("situational") then self:BuildPlacePage(ui,tabs,headerSwitch) end
  self:BuildFeaturesPage(f.pages[tabs.Features],ui)
  self:StandardizeOptionsPages(ui,tabs)
  f:HookScript("OnShow",function() B:UpdateOptionsPreviews() end); f:HookScript("OnHide",function() B:StopOptionsPreviews() end)
  self:SetAppearanceView("buff")
end
function B:SetAppearanceView(view)
  if A.Combat() then return end
  if view=="camp" and not self:ModuleOn("camping") or view=="nearby" and not self:ModuleOn("nearby") then view="interface" end
  local f=self.options; if f.activeSelector then f.activeSelector:Hide() end
  self:StopOptionsPreviews(); f.appearanceView=view
  for key,pane in pairs(f.appearancePanes) do pane:SetShown(key==view); T.Navigation(f.appearanceTabs[key],key==view) end
  self:UpdateRefinedOptions(); self:UpdateOptionsPreviews()
  if self.UpdateSupplyBadge then self:UpdateSupplyBadge() end
end
-- Customization > Supplies: the camping layout, with the Supplies reminder's own settings.
function B:BuildSupplyAppearance(parent,ui)
  self:BuildReminderEditor(parent,"supply",ui)
  parent:HookScript("OnShow",function() B:UpdateSupplyBadge() end)
  parent:HookScript("OnHide",function() if not A.Combat() then B:UpdateSupplyBadge() end end)
end
local function clearPage(page)
  for _,child in ipairs({page:GetChildren()}) do if child~=page.NineSlice then child:Hide() end end
  for _,region in ipairs({page:GetRegions()}) do if region.optionsLabel or region.optionsDecoration then region:Hide() end end
end
local CAMP_MEDIA="Interface\\AddOns\\BuffTap\\Media\\"
-- A small accent-tinted glyph; it repaints with the interface accent like the sidebar icons.
local function campGlyph(parent,file,x,y,size)
  local t=parent:CreateTexture(nil,"ARTWORK"); t:SetTexture(CAMP_MEDIA..file); t:SetSize(size,size); t:SetPoint("TOPLEFT",x,y)
  t.optionsDecoration=true; T.Track(t,"accentIcon"); t:SetVertexColor(T.accent[1],T.accent[2],T.accent[3],1); return t
end
-- A reminder row: icon, title, one line of explanation and the switch at the right end.
local function campTile(ui,page,control,x,y,file,title,note)
  T.Tile(page,x,y,326,56)
  campGlyph(page,file,x+12,y-12,20)
  local heading=ui.label(page,title,x+44,y-9,"GameFontHighlight",218)
  heading:SetWordWrap(false)
  ui.label(page,note,x+44,y-27,"GameFontDisableSmall",216)
  place(control,page,x+326-12-34,y-18)
  if control.Text then control.Text:Hide() end
  control:SetHitRectInsets(0,0,0,0)
end
function B:RefineCampingPage(ui,tabs)
  local f=self.options; local p=f.pages[tabs.Camping]; clearPage(p)
  headerSwitch(f.campingEnable,p)
  -- Current benefits: the camp banner, then the two timers side by side in their own card.
  T.Banner(p,"BannerCamping")
  ui.card(p,12,-204,692,132)
  T.SectionTitle(ui.label(p,"Current benefits",28,-220,T.fonts.Section,300))
  f.campTiles={}
  for i,spec in ipairs({{"CampFlame","Camp benefits"},{"CampMoon","Sleeping bag XP"}}) do
    local x=28+(i-1)*334
    T.Tile(p,x,-246,326,78)
    campGlyph(p,spec[1],x+12,-256,16)
    ui.label(p,spec[2],x+34,-256,"GameFontDisableSmall",160)
    local value=ui.label(p,"",x+12,-276,"GameFontNormalLarge",190); value:SetTextColor(1,1,1,1)
    local note=ui.label(p,"",x+12,-302,"GameFontDisableSmall",190)
    f.campTiles[i]={value=value,note=note}
  end
  f.campTiles[2].pips={}
  for i=1,3 do
    local pip=p:CreateTexture(nil,"OVERLAY"); pip:SetSize(14,6); pip:SetPoint("TOPLEFT",362+326-12-(4-i)*18,-260); pip.optionsDecoration=true; f.campTiles[2].pips[i]=pip
  end
  f.campingStatus:Hide(); f.sleepingStatus:Hide()
  -- The timers count down while the page is open.
  if not p.campTicker then
    p.campTicker=true; local waited=0
    p:HookScript("OnUpdate",function(_,elapsed)
      waited=waited+(elapsed or 0); if waited<1 then return end
      waited=0
      if p:IsShown() and not A.Combat() then B:PaintCampingTiles() end
    end)
  end
  -- Reminders: four switches, then how early to warn.
  section(ui,p,"Reminders",12,-346,692,226)
  campTile(ui,p,f.campingTrack,28,-386,"CampFlame","Camp benefits","Remind me when camp benefits are missing or about to end.")
  campTile(ui,p,f.sleepingTrack,362,-386,"CampMoon","Sleeping bag XP","Remind me when the sleeping bag bonus is missing or about to end.")
  campTile(ui,p,f.campingSound,28,-450,"UISpeaker","Sound","Play a sound with camp reminders.")
  campTile(ui,p,f.campingAnywhere,362,-450,"CampPin","Warn away from camp","Also warn when you are outside your camp.")
  T.Rule(p,28,-520,660)
  campGlyph(p,"CampClock",28,-538,16)
  ui.label(p,"Warn before expiry",52,-540,"GameFontHighlightSmall",220)
  place(f.campingWarning,p,456,-534,232,26)
  -- Setup: open the tray; status and resume sit beside it.
  section(ui,p,"Setup & appearance",12,-582,692,80)
  f.campingTrayButton=ui.button(p,"Open camp tray",28,-618,190,function() B:ToggleCampTray() end)
  place(f.campingPause,p,236,-626,260)
  place(f.campingResume,p,516,-618,172,26)
end
-- Paint the two benefit tiles from the live camping state.
local baseUpdateCamping=B.UpdateCampingOptions
local function duration(value)
  value=math.floor((tonumber(value) or 0)+.5)
  if value<60 then return B:Text("%d sec",value) end
  local m=math.floor(value/60); local s=value%60
  return s==0 and B:Text("%d min",m) or B:Text("%dm %ds",m,s)
end
function B:UpdateCampingOptions(state)
  baseUpdateCamping(self,state)
  self:PaintCampingTiles(state)
end
function B:PaintCampingTiles(state)
  local f=self.options; if not f or not f.campTiles then return end
  state=state or self:CampingState()
  local camp=state.globalUnknown or state.campUnknown
  local bag=state.globalUnknown or state.bagUnknown
  local one,two=f.campTiles[1],f.campTiles[2]
  if camp then one.value:SetText(self:Text("Unavailable")); one.note:SetText("")
  elseif state.active then one.value:SetText(state.remaining and duration(state.remaining) or self:Text("Active")); one.note:SetText(state.remaining and self:Text("remaining") or "")
  else one.value:SetText(self:Text("Missing")); one.note:SetText("") end
  local stacks=0
  if bag then two.value:SetText(self:Text("Unavailable")); two.note:SetText("")
  elseif state.bagNotNeeded then two.value:SetText(self:Text("Not needed")); two.note:SetText("")
  elseif state.bagActive then
    stacks=tonumber(state.bagStacks) or 0
    two.value:SetText(state.bagRemaining and duration(state.bagRemaining) or self:Text("Active")); two.note:SetText(self:Text("%d of 3 stacks",stacks))
  elseif state.bagCount==0 then two.value:SetText(self:Text("Out of stock")); two.note:SetText("")
  else two.value:SetText(self:Text("Missing")); two.note:SetText("") end
  for i,pip in ipairs(two.pips or {}) do
    if i<=stacks then pip:SetColorTexture(T.accent[1],T.accent[2],T.accent[3],1) else pip:SetColorTexture(unpack(T.rule)) end
  end
end
function B:RefineNearbyPage(ui,tabs)
  local f=self.options; local p=f.pages[tabs.Nearby]; clearPage(p)
  headerSwitch(f.nearbyEnable,p)
  f.nearbySettingsCard=section(ui,p,"Player list",12,-72,692,216)
  f.nearbyTargetLink=ui.button(p,"Target buff settings",28,-424,176,function()
    if not A.Combat() then B:LinkNavigate(function() f.selectTab(tabs.Target) end) end
  end); f.nearbyTargetLink:SetHeight(26)
  ui.help(f.nearbyTargetLink,B:Text("Target buff settings"),B:Text("On the Target page, choose which spells appear in the Nearby window."))
  f.nearbyTargetLink.searchCoverageExclusion="Shortcut to existing buff preferences on the Target page."
  f.nearbyLookLink=ui.button(p,"Window appearance",520,-80,168,function() if A.Combat() then return end; B:LinkNavigate(function() f.selectTab(tabs.Appearance); B:SetAppearanceView("nearby") end) end); f.nearbyLookLink:SetHeight(20)
  -- Friend alerts and their sound live under Customization > Default sounds; this is the way there from the list.
  f.nearbyFriendSound=ui.button(p,"Friend sound",520,-110,120,function() if A.Combat() then return end; B:LinkNavigate(function() f.selectTab(tabs.Appearance); B:SetAppearanceView("binding") end) end); f.nearbyFriendSound:SetHeight(24)
  ui.help(f.nearbyFriendSound,B:Text("Friend and guildmate alert"),B:Text("Plays the friend sound and briefly highlights their row the first time a friend or guild member shows up in the Nearby list. At most once per player an hour, never in combat or instances, and not for people in your group."))
  f.nearbyFriendSound.searchCoverageExclusion="Shortcut to the friend alert settings under Customization; the setting itself is found there."
  -- Left column: who and when you buff. Right column: how the list looks.
  place(f.nearbyBuffing,p,26,-112); place(f.nearbyAll,p,374,-112)
  f.nearbyFullNames=ui.check(p,"Show full names",374,-140,function(c)
    if A.Combat() then return end
    B.db.nearbyFullNames=c:GetChecked()==true; if B.nearbyFrame then B:UpdateNearbyWindow() end
  end)
  f.nearbyFullNames:HookScript("OnEnter",function(s) T.Tooltip(s,B:Text("Show full names"),B:Text("Show each player's first name and surname.")) end)
  f.nearbyFullNames:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  f.nearbyShowLevel=ui.check(p,"Show level",540,-140,function(c)
    if A.Combat() then return end
    B.db.nearbyShowLevel=c:GetChecked()==true; if B.nearbyFrame then B:UpdateNearbyWindow() end
  end)
  f.nearbyInInstances=ui.check(p,"Show in dungeons and raids",374,-196,function(c)
    if A.Combat() then c:SetChecked(B.db.nearbyInInstances==true); return end
    B.db.nearbyInInstances=c:GetChecked()==true; B.nearbyInstanceOverride=nil
    B:SyncNearby(); B.nearbySnapshot=nil; B:UpdateNearbyWindow(); B:RequestRefresh("nearby instances",0)
  end)
  f.nearbyInInstances:HookScript("OnEnter",function(s) T.Tooltip(s,B:Text("Show in dungeons and raids"),B:Text("Off: Nearby pauses in dungeons and raids, where the players around you are usually your own group and group buffing covers them. It comes back when you leave. Opening the window yourself there still works, and it keeps running while Party and raid buff requests are on.")) end)
  f.nearbyInInstances:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  f.nearbyWhileResting=ui.check(p,"Buff while resting",26,-168,function(c)
    if A.Combat() then return end
    B.db.nearbyWhileResting=c:GetChecked()==true; B.nearbySnapshot=nil; B:RequestRefresh("nearby resting",0); if B.nearbyFrame then B:UpdateNearbyWindow() end
    B:UpdateRefinedOptions(); B:UpdateClassAwarePages()
  end)
  f.nearbyHoldShort=ui.check(p,"Hold back short buffs, like Thorns",50,-196,function(c)
    if A.Combat() then return end
    B.db.nearbyHoldShort=c:GetChecked()==true; B.nearbyNeedCache={}; B.nearbySnapshot=nil; B:RequestRefresh("nearby short buffs",0); if B.nearbyFrame then B:UpdateNearbyWindow() end
  end)
  f.nearbyHoldShort:HookScript("OnEnter",function(s) T.Tooltip(s,B:Text("Hold back short buffs"),B:Text("In cities and inns, don't offer Nearby players buffs that last ten minutes or less, such as Thorns. They would wear off before they mattered. Longer buffs like Mark of the Wild and blessings are still offered.")) end)
  f.nearbyHoldShort:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  f.nearbyRankUpgrades=ui.check(p,"Offer higher rank buffs",26,-140,function(c)
    if A.Combat() then return end
    B.db.nearbyRankUpgrades=c:GetChecked()==true; B.nearbyNeedCache=nil; B.nearbySnapshot=nil
    B:RequestRefresh("nearby rank upgrades",0)
  end)
  f.nearbyRankUpgrades:HookScript("OnEnter",function(s) T.Tooltip(s,B:Text("Offer higher rank buffs"),B:Text("Offer a known higher rank when a Nearby player has a clearly identified lower rank and their level allows the upgrade. Unknown effects and group equivalents are left alone. Compares ranks, not talent bonuses. Each cast still needs your input.")) end)
  f.nearbyRankUpgrades:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  f.nearbyWhileResting:HookScript("OnEnter",function(s) T.Tooltip(s,B:Text("Buff while resting"),B:Text("Buff nearby players in cities and inns. When off, Nearby pauses there. Also the zZ button on the Nearby window. Your own reminders follow the Conveniences resting pause.")) end)
  f.nearbyWhileResting:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  place(f.nearbyInvites,p,26,-224)
  f.nearbyMarkSocial=ui.check(p,"Mark friends and guild members",374,-168,function(c)
    if A.Combat() then return end
    B.db.nearbyMarkSocial=c:GetChecked()==true; if B.nearbyFrame then B:UpdateNearbyWindow() end
  end)
  f.nearbyMarkSocial:HookScript("OnEnter",function(s) T.Tooltip(s,B:Text("Mark friends and guild members"),B:Text("A heart marks friends and a shield marks guild members, next to their buffs. It does not change who gets buffed. A sound when they show up can be turned on under Customization > Binding & sound.")) end)
  f.nearbyMarkSocial:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  -- Mana reserve: 0% is off.
  f.nearbyManaLabel=ui.label(p,"Mana reserve",374,-257,"GameFontHighlightSmall",110)
  f.nearbyManaFloor=ui.slider(p,0,50,5,190,function(v) return tostring(v).."%" end,function(_,v) B.db.nearbyManaFloor=v; B:RequestRefresh("mana floor",.2) end)
  f.nearbyManaFloor:SetPoint("TOPLEFT",484,-254); f.nearbyManaFloor.visualKey="nearbyManaFloor"; f.refinedSliders[#f.refinedSliders+1]=f.nearbyManaFloor
  f.nearbyManaFloor:HookScript("OnEnter",function(s) T.Tooltip(s,B:Text("Mana reserve"),B:Text("Stop offering buffs and cleanses to players outside your group when your mana is below this, until it is a little above it again. Your own buffs and your group's are not affected. If the game hides your exact mana, BuffTap judges it from which of your spells you can afford, so it stops close to this value. Set it to 0 to turn it off.")) end)
  f.nearbyManaFloor:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  -- The same setting as Helpers > Conveniences, where Nearby users don't look for it.
  f.nearbyPvp=ui.check(p,"Prevent accidental PvP flagging",26,-252,function(c)
    if A.Combat() then return end
    B.db.pvpProtection=c:GetChecked()==true; B.nearbySnapshot=nil; B:Refresh(false); B:Options()
  end)
  f.nearbyPvp:HookScript("OnEnter",function(s) T.Tooltip(s,B:Text("Prevent accidental PvP flagging"),B:Text("Skip flagged or unreadable recipients outdoors while unflagged or leaving PvP. Includes everyone reached by group spells. Dungeons, raids, battlegrounds and arenas are exempt. This is one setting; the same switch is on the Conveniences page.")) end)
  f.nearbyPvp:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  f.nearbyFavor=ui.check(p,"Return the favor",374,-196,function(c)
    if A.Combat() then c:SetChecked(B.db.nearbyReturnFavor~=false); return end
    B.db.nearbyReturnFavor=c:GetChecked()==true; B.nearbySnapshot=nil; B.nearbyNeedCache=nil; B:Refresh(false)
  end)
  f.nearbyFavor:HookScript("OnEnter",function(s) T.Tooltip(s,B:Text("Return the favor"),B:Text("Someone who buffed you in the last five minutes moves to the top of the list, below cleanses, when they need your buff or theirs is a quarter gone. A buff that answers one of yours does not count, and each player moves up at most once per half hour.")) end)
  f.nearbyFavor:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  -- How it works: the same drawn guide as the first-time introduction.
  f.nearbyGuideCard=section(ui,p,"How Nearby works",12,-296,692,424)
  local guide=CreateFrame("Frame",nil,p); guide:SetPoint("TOPLEFT",26,-336); guide:SetSize(664,366)
  f.nearbyGuide=guide; self:DrawNearbyGuide(guide,664)
  -- The tutorial starts folded away; the choice is remembered.
  f.nearbyGuideToggle=ui.button(p,"Show",588,-306,104,function() if A.Combat() then return end; B.db.nearbyGuideOpen=not B.db.nearbyGuideOpen; B:UpdateClassAwarePages() end)
  f.nearbyClassHint=ui.label(p,"Your class can browse players, send invitations and request buffs here.",374,-150,"GameFontDisableSmall",294)
  -- 1.32: Buff requests are made from the Nearby window, so their settings live here now instead of on Conveniences.
  -- The whole section moves as one frame; its controls keep their names, so search and saved settings are unchanged.
  local helpers=self.helperWindow
  if helpers and helpers.requests then
    local q=helpers.requests; q:SetParent(p); q:ClearAllPoints(); q:SetPoint("TOPLEFT",p,"TOPLEFT",0,12)
    f.nearbyRequests=q
  end
  -- 1.32 layout: two cards side by side, one switch per row with hairlines between rows (the Conveniences style).
  f.nearbySettingsCard.sectionTitle:Hide(); T.CardShown(f.nearbySettingsCard,false); f.nearbySettingsCard.retired=true
  -- The retired card's title keeps an icon and rule of its own; they would otherwise sit on top of the banner.
  do local title=f.nearbySettingsCard.sectionTitle; if T.LayoutSectionRules then T.LayoutSectionRules() end
    for _,key in ipairs({"sectionIcon","sectionRule"}) do local part=rawget(title,key); if part then part:Hide() end end end
  T.Banner(p,"BannerNearby")
  f.nearbyBuffCard=section(ui,p,"Buffing nearby players",12,-204,360,268)
  f.nearbyListCard=section(ui,p,"The list",384,-204,320,268)
  f.nearbyRules={}
  self:BuildNearbyAppearance(ui,f.appearancePanes.nearby)
end
local highlightChoices={{key="blue",name="BuffTap blue"},{key="class",name="Recipient class colour"},{key="accent",name="Interface accent"},{key="custom",name="Custom colour"}}
function B:EndNearbyPicker()
  local pick=self.nearbyPicker
  self.nearbyPicker=nil
  if pick and ColorPickerFrame and ColorPickerFrame.swatchFunc==pick.swatchFunc then ColorPickerFrame:Hide() end
end
function B:OpenNearbyPicker()
  if A.Combat() or self.db.nearbyHighlightMode~="custom" or not ColorPickerFrame or type(ColorPickerFrame.SetupColorPickerAndShow)~="function" then return end
  self:EndNearbyPicker()
  local db=self.db
  local hex=db.nearbyHighlightColor
  local pick={r=tonumber(hex:sub(1,2),16)/255,g=tonumber(hex:sub(3,4),16)/255,b=tonumber(hex:sub(5,6),16)/255}
  local function current() return B.nearbyPicker==pick and db==B.db and db.nearbyHighlightMode=="custom" end
  local function byte(v) return math.floor(math.max(0,math.min(1,v))*255+.5) end
  pick.swatchFunc=function()
    if not current() or A.Combat() then return end
    local r,g,b=ColorPickerFrame:GetColorRGB()
    if not A.Number(r) or not A.Number(g) or not A.Number(b) then return end
    db.nearbyHighlightColor=string.format("%02x%02x%02x",byte(r),byte(g),byte(b))
    if B.nearbyFrame then B:UpdateNearbyWindow() end
  end
  pick.cancelFunc=function()
    if not current() then return end
    B.nearbyPicker=nil; db.nearbyHighlightColor=hex
    if A.Combat() then B.dirty=true elseif B.nearbyFrame then B:UpdateNearbyWindow() end
  end
  self.nearbyPicker=pick
  ColorPickerFrame:SetupColorPickerAndShow(pick)
end
-- Customization > Nearby window: size, rows, text, button side and position.
function B:BuildNearbyAppearance(ui,p)
  local f=self.options
  section(ui,p,"Window appearance",12,-12,692,244)
  f.nearbySettingsLink=ui.button(p,"Nearby settings",520,-24,168,function() if not A.Combat() then B:LinkNavigate(function() f.selectTab(4) end) end end); f.nearbySettingsLink:SetHeight(20)
  for i,spec in ipairs({{"nearbyScale","Scale",70,150,5,100,"%"},{"nearbyRows","Visible rows",2,40,1},{"nearbyWidth","Width",180,360,5,nil,"px"},{"nearbyOpacity","Background",0,100,5,100,"%"}}) do
    local key=spec[1]; local y=-55-(i-1)*34
    ui.label(p,spec[2],26,y-3,"GameFontHighlightSmall",182)
    local s=ui.slider(p,spec[3],spec[4],spec[5],462,tostring,function(_,v) B:VisualSetting(key,spec[6] and v/spec[6] or v) end)
    s:SetPoint("TOPLEFT",226,y); s.visualKey=key; f.finderVisual=f.finderVisual or {}; f.finderVisual[key]=s; s.visualMultiplier=spec[6]; if spec[7] then s:SetUnit(spec[7]) end; s:SetFieldWidth(80); f.refinedSliders[#f.refinedSliders+1]=s
  end
  -- Button side sits in the slider column as a fifth row, split evenly across the slider width.
  ui.label(p,"Invite and request buttons",26,-194,"GameFontHighlightSmall",190)
  f.nearbySide={}
  for i,spec in ipairs({{"left","Left side"},{"right","Right side"}}) do
    local side=spec[1]
    local b=ui.flatButton(p,spec[2],226+(i-1)*235,-189,227,function()
      if A.Combat() then return end
      B.db.nearbyButtonSide=side; if B.nearbyFrame then B:UpdateNearbyWindow() end; B:Options()
    end)
    b:SetHeight(24); b.navStyle="segment"; b.side=side; f.nearbySide[i]=b
  end
  -- Text: font, size and outline for the player list, in the slider column as a sixth row.
  -- Give the font and size enough width to show their selected names.
  f.nearbyFontButton=ui.selector(p,"",26,-222,310,function() return B:NearbyFonts() end,function(v) B:VisualSetting("nearbyFont",v); B:Options() end,true)
  f.nearbyFontSizeButton=ui.selector(p,"",344,-222,160,function() return B:NearbyTextSizes() end,function(v) B:VisualSetting("nearbyFontSize",v); B:Options() end,"scroll")
  f.nearbyFontOutlineButton=ui.selector(p,"",512,-222,176,function() return B:TextOutlineChoices() end,function(v) B:VisualSetting("nearbyFontOutline",v); B:Options() end)
  section(ui,p,"Position",12,-266,692,102)
  section(ui,p,"Title bar and rows",12,-378,692,130)
  f.quietStatus=ui.check(p,"Hide idle and paused text",26,-476,function(c) if A.Combat() then c:SetChecked(B.db.quietStatusText==true); return end; B.db.quietStatusText=c:GetChecked()==true; if B.nearbyFrame then B:UpdateNearbyWindow() end end)
  f.quietStatus:HookScript("OnEnter",function(s) T.Tooltip(s,B:Text("Hide idle and paused text"),B:Text("Nearby status messages appear only on hover. Player rows, invites and requests stay available.")) end)
  f.quietStatus:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  f.nearbyHideHeader=ui.check(p,"Hide the title bar until the mouse is over the window",26,-414,function(c)
    if A.Combat() then c:SetChecked(B.db.nearbyHideHeader==true); return end
    B.db.nearbyHideHeader=c:GetChecked()==true; if B.nearbyFrame then B:UpdateNearbyHeaderFade(true) end; B:UpdatePlaceWindow(); B:Options()
  end)
  f.nearbyKeepLine=ui.check(p,"Keep the hairline",480,-414,function(c)
    if A.Combat() then c:SetChecked(B.db.nearbyKeepLine~=false); return end
    B.db.nearbyKeepLine=c:GetChecked()==true; if B.nearbyFrame then B:UpdateNearbyHeaderFade(true) end; B:UpdatePlaceWindow()
  end)
  f.nearbyAnimate=ui.check(p,"Animated list",480,-445,function(c)
    if A.Combat() then c:SetChecked(B.db.nearbyAnimate~=false); return end
    B.db.nearbyAnimate=c:GetChecked()==true; B.nearbyRowSlots=nil
  end)
  f.nearbyAnimate:HookScript("OnEnter",function(s) T.Tooltip(s,B:Text("Animated list"),B:Text("Players glide to their new place when the list reorders, and new players fade in. Off when Reduce animation is on.")) end)
  f.nearbyAnimate:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  f.nearbyCastResult=ui.check(p,"Show whether each cast worked",26,-445,function(c)
    if A.Combat() then c:SetChecked(B.db.nearbyCastResult~=false); return end
    B.db.nearbyCastResult=c:GetChecked()==true; if not B.db.nearbyCastResult then B.nearbyResult=nil end; if B.nearbyFrame then B:UpdateNearbyWindow() end
  end)
  f.nearbyCastResult:HookScript("OnEnter",function(s) T.Tooltip(s,B:Text("Show whether each cast worked"),B:Text("After you buff or cleanse a Nearby player, their row briefly turns green with a tick, or red with the game's reason, such as out of range.")) end)
  f.nearbyCastResult:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  f.nearbyLock=ui.check(p,"Lock window position",26,-304,function(c) if A.Combat() then c:SetChecked(B.db.nearbyLocked==true); return end; B.db.nearbyLocked=c:GetChecked()==true; if B.nearbyFrame then B:UpdateNearbyWindow() end end)
  f.nearbyOnTop=ui.check(p,"Keep above other windows",230,-304,function(c)
    if A.Combat() then return end
    B.db.nearbyOnTop=c:GetChecked()==true; if B.nearbyFrame then B:UpdateNearbyWindow() end; B:UpdatePlaceWindow()
  end)
  f.nearbyOnTop:SetScript("OnEnter",function(s) T.Tooltip(s,B:Text("Keep above other windows"),B:Text("Off: interface windows such as professions and bags open on top of Nearby. On: Nearby stays above them.")) end)
  f.nearbyOnTop:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  f.nearbyInCombat=ui.check(p,"Keep open in combat",480,-304,function(c)
    if A.Combat() then c:SetChecked(B.db.nearbyInCombat==true); return end
    B.db.nearbyInCombat=c:GetChecked()==true; if B.nearbyFrame then B:UpdateNearbyWindow() end
  end)
  f.nearbyInCombat:SetScript("OnEnter",function(s) T.Tooltip(s,B:Text("Keep open in combat"),B:Text("Off: Nearby hides while you are in combat. On: it stays open so you can still invite players or ask to join a group. Buffing waits until combat ends, and the list updates afterwards.")) end)
  f.nearbyInCombat:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  ui.button(p,"Move Nearby window",26,-333,234,function() B:MoveAllFrames("nearby") end)
  f.nearbyResetLook=T.Confirm(ui.button(p,"Restore window defaults",450,-333,234,function()
    if A.Combat() then return end
    B:EndNearbyPicker()
    B.db.nearbyHighlight=true; B.db.nearbyClassStripes=true; B.db.nearbyHighlightMode="class"
    B.db.nearbyHighlightColor="65cfff"; B.db.nearbyHighlightStrength=.45
    B.db.nearbyLocked=false; B.db.nearbyHideHeader=false; B.db.nearbyKeepLine=true; B.db.nearbyAnimate=true; B.db.nearbyCastResult=true
    B:ResetReminderPosition("nearby")
    B.db.quietStatusText=false; B.db.nearbyOnTop=false; B.db.nearbyInCombat=true; B.db.nearbyScale=1; B.db.nearbyRows=5; B.db.nearbyWidth=240; B.db.nearbyOpacity=.5; B.db.nearbyButtonSide="left"; B.db.nearbyFont="default"; B.db.nearbyFontSize=0; B.db.nearbyFontOutline="none"
    if B.nearbyFrame then B.nearbyFrame.positionX=nil; B.nearbyFrame.positionY=nil; B:UpdateNearbyWindow() end; B:UpdatePlaceWindow(); B:Options()
  end))
  section(ui,p,"Row highlights",12,-518,692,134)
  local function toggle(key,label,x)
    f[key]=ui.check(p,label,x,-554,function(c)
      if A.Combat() then c:SetChecked(B.db[key]~=false); return end
      B:VisualSetting(key,c:GetChecked()==true)
    end)
  end
  toggle("nearbyHighlight","Highlight next player",26)
  toggle("nearbyClassStripes","Show class stripes",368)
  ui.label(p,"Highlight colour",26,-590,"GameFontHighlightSmall",190)
  f.nearbyHighlightMode=ui.selector(p,"",226,-584,284,function() return highlightChoices end,function(v)
    B:EndNearbyPicker(); B:VisualSetting("nearbyHighlightMode",v); B:Options()
  end)
  f.nearbyPick=ui.button(p,"Pick colour",520,-584,168,function() B:OpenNearbyPicker() end)
  ui.label(p,"Highlight strength",26,-628,"GameFontHighlightSmall",190)
  local strength=ui.slider(p,10,75,5,462,tostring,function(_,v) B:VisualSetting("nearbyHighlightStrength",v/100) end)
  strength:SetPoint("TOPLEFT",226,-625); strength:SetUnit("%"); strength:SetFieldWidth(80)
  strength.visualKey="nearbyHighlightStrength"; strength.visualMultiplier=100
  f.nearbyStrength=strength; f.refinedSliders[#f.refinedSliders+1]=strength
  ui.label(p,"Drag the title bar to move the window. A hidden title bar comes back while the mouse is over it. The Situational window uses the same look.",26,-659,"GameFontDisableSmall",650)
end

function B:BuildPatchNotesPage(ui,tabs)
  local f=self.options; local p=CreateFrame("Frame",nil,f,"BackdropTemplate"); p:Hide(); p:SetPoint("TOPLEFT",B.OptionsPageLeft,B.OptionsPageTop); p:SetPoint("BOTTOMRIGHT",B.OptionsPageRight,B.OptionsPageBottom); T.Surface(p,"panel"); f.pages[tabs.PatchNotes]=p
  f.patchDot=f.tabs[tabs.PatchNotes]:CreateTexture(nil,"OVERLAY"); f.patchDot:SetTexture(T.media.."UICornerFill"); f.patchDot:SetSize(7,7); f.patchDot:SetPoint("CENTER",f.tabs[tabs.PatchNotes],"RIGHT",-14,0); T.Track(f.patchDot,"accentIcon")
  f.patchUnread=ui.check(p,"Mark new patch notes",18,-74,function(c) if A.Combat() then c:SetChecked(B.db.optionsPatchDot~=false); return end; B.db.optionsPatchDot=c:GetChecked()==true; B:UpdateRefinedOptions() end)
  local scroll=CreateFrame("ScrollFrame",nil,p,"UIPanelScrollFrameTemplate"); scroll:SetPoint("TOPLEFT",18,-116); f.patchScroll=scroll
  -- Smaller wheel steps: the template scrolls half a page per notch, too far with every release open.
  T.SmoothWheel(scroll,48)
  local child=CreateFrame("Frame",nil,scroll); child:SetSize(660,1); scroll:SetScrollChild(child)
  -- Accordion: the newest release starts open; older releases are one line each until clicked.
  local entries={}; f.patchOpen=f.patchOpen or {[1]=true}
  local function measure(fs,fallback) local h=fs:GetStringHeight(); return (type(h)=="number" and h>0) and h or fallback end
  local function relayout()
    local y=0
    for index,item in ipairs(entries) do
      local open=f.patchOpen[index]==true
      item.header:ClearAllPoints(); item.header:SetPoint("TOPLEFT",0,-y); item.header:SetPoint("RIGHT",child,"RIGHT",-6,0)
      T.Glyph(item.chevron,open and "up" or "down",12)
      y=y+36
      item.body:SetShown(open)
      if open then
        local by=10
        for _,line in ipairs(item.lines) do line:ClearAllPoints(); line:SetPoint("TOPLEFT",item.body,"TOPLEFT",30,-by); by=by+measure(line,16)+6 end
        for _,dot in ipairs(item.dots) do dot:ClearAllPoints() end
        for i,dot in ipairs(item.dots) do dot:SetPoint("TOPRIGHT",item.lines[i],"TOPLEFT",-8,0) end
        if item.thanks then item.thanks:ClearAllPoints(); item.thanks:SetPoint("TOPLEFT",item.body,"TOPLEFT",30,-(by+2)); by=by+measure(item.thanks,14)+8 end
        item.body:ClearAllPoints(); item.body:SetPoint("TOPLEFT",0,-y); item.body:SetPoint("RIGHT",child,"RIGHT",-6,0); item.body:SetHeight(by+6)
        y=y+by+6
      end
      y=y+6
    end
    child:SetHeight(math.max(1,y))
  end
  for index,entry in ipairs(self.PatchNotes) do
    local item={lines={},dots={}}
    local header=CreateFrame("Button",nil,child,"BackdropTemplate"); header:SetHeight(36); item.header=header
    header:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"}); header:SetBackdropColor(unpack(T.card)); T.Row(header,8)
    local version=header:CreateFontString(nil,"OVERLAY"); version:SetFontObject(T.fonts.Section); version:SetPoint("LEFT",16,0); version:SetText(entry.version)
    version.optionsSection=true; T.Track(version,"label")
    local title=header:CreateFontString(nil,"OVERLAY"); title:SetFontObject(T.fonts.Body); title:SetPoint("LEFT",96,0); title:SetPoint("RIGHT",-40,0); title:SetJustifyH("LEFT"); title:SetWordWrap(false); title:SetText(entry.title)
    item.chevron=header:CreateTexture(nil,"ARTWORK"); item.chevron:SetPoint("RIGHT",-14,0)
    header:SetScript("OnClick",function() f.patchOpen[index]=not f.patchOpen[index] or nil; relayout() end)
    local body=CreateFrame("Frame",nil,child); item.body=body
    for _,text in ipairs(entry.items) do
      local line=body:CreateFontString(nil,"OVERLAY"); line:SetFontObject(T.fonts.Note); line:SetWidth(590); line:SetJustifyH("LEFT"); line:SetWordWrap(true); line:SetText(text)
      local dot=body:CreateFontString(nil,"OVERLAY"); dot:SetFontObject(T.fonts.Muted); dot:SetText("•")
      item.lines[#item.lines+1]=line; item.dots[#item.dots+1]=dot
    end
    if entry.thanks then item.thanks=body:CreateFontString(nil,"OVERLAY"); item.thanks:SetFontObject(T.fonts.Muted); item.thanks:SetWidth(590); item.thanks:SetJustifyH("LEFT"); item.thanks:SetText(entry.thanks) end
    entries[index]=item
  end
  -- The footer and scroll viewport share anchors so changes to page height cannot overlap them.
  f.patchNote=ui.label(p,"Recent updates only. The complete history is available on GitHub.",26,-618,"GameFontDisableSmall",670)
  local link=ui.editbox(p,26,-650,664,false); link:SetFontObject("GameFontHighlightSmall"); link:SetJustifyH("LEFT"); link:SetTextInsets(8,8,0,0); link:SetText("https://github.com/Hitshade/BuffTap/releases"); link:SetScript("OnEditFocusGained",function(s) s:HighlightText() end); link:SetScript("OnEscapePressed",function(s) s:ClearFocus() end)
  link:ClearAllPoints()
  link:SetPoint("BOTTOMLEFT",p,"BOTTOMLEFT",26,28)
  f.patchNote:ClearAllPoints()
  f.patchNote:SetPoint("BOTTOMLEFT",link,"TOPLEFT",0,12)
  scroll:SetPoint("BOTTOMRIGHT",f.patchNote,"TOPRIGHT",-26,12)
  link:SetScript("OnEnterPressed",function(s) s:ClearFocus() end)
  link:SetScript("OnTextChanged",function(s,user) if user then s:SetText("https://github.com/Hitshade/BuffTap/releases"); s:HighlightText() end end)
  relayout(); p:HookScript("OnShow",relayout)
end
function B:StandardizeOptionsPages(ui,tabs)
  local f=self.options; f.pageHeaders={}
  local titles={"My buffs","Party & raid buffing","Friendly target buffing","Nearby buffing & players","Consumables","Camping & sleeping bag","Weapon buffs","Customization","Conveniences","Profiles","Diagnostics & performance","Patch notes","Blacklist","Cleanse & revive","Supplies","Situational reminders"}
  local descriptions={"Your class buffs: what to cast, when to refresh, and in what order.","Independent preferences for your five-player party and raid.","Offer selected single-target buffs to the friendly player you target.","Buff players around you, invite someone new, or browse the list.","Maintain your chosen food, flask, elixirs and special buffs.","Separate camp and sleeping-bag reminders, without blocking buffing.","Maintain your preferred weapon buffs with your normal binding.","Make your reminders and interface feel right for you.","Small extras that make playing smoother. Turn on only what you like.","Save, switch and copy named profiles between your characters.","Check what BuffTap is doing and collect information for a report.","A short, plain-language history of recent changes.","Players and guilds that BuffTap never offers buffs or invites to.","Out-of-combat reminders, prepared combat clicks, and resurrection settings.","Track anything you carry and get a warning when you run low.","The right gear or potion for a place, riding or swimming, and your usual gear back afterward."}
  titles[tabs.GroupCheck]="Group check"
  descriptions[tabs.GroupCheck]="Missing buffs, food and flask checks, and group reports."
  titles[tabs.Features]="Manage features"
  descriptions[tabs.Features]="Keep it simple or use the full toolkit. You can change your mind anytime."
  if not self:ModuleOn("cleanse") then
    titles[14]="Combat cleansing"
    descriptions[14]="Click to cleanse yourself or your group in combat."
  end
  if not self:ModuleOn("combatcleanse") then descriptions[14]="Cleanse yourself and allies or offer resurrection." end
  local contextPages={[1]=true,[2]=true,[5]=true,[7]=true}
  for index,page in ipairs(f.pages) do
    if self:ModulePageOn(index) then
    local function hideHead(container)
      for _,region in ipairs({container:GetRegions()}) do
        if region.optionsLabel then
          local _,_,_,x,y=region:GetPoint(1)
          if type(x)=="number" and type(y)=="number" and x<=30 and y>=-60 and y<=0 then region:Hide() end
        end
      end
    end
    hideHead(page)
    if index==3 then
      -- Target: banner on top, the existing absolute layout moves down under it inside one canvas.
      local children={page:GetChildren()}; local regions={page:GetRegions()}
      local canvas=CreateFrame("Frame",nil,page); canvas:SetPoint("TOPLEFT",0,-132); canvas:SetPoint("BOTTOMRIGHT",0,0); page.refinedCanvas=canvas
      for _,child in ipairs(children) do if child~=page.NineSlice then reparent(child,canvas); hideHead(child) end end
      for _,region in ipairs(regions) do if region.optionsLabel or region.optionsDecoration then reparent(region,canvas) end end
      T.Banner(page,"BannerTarget")
    end
    if contextPages[index] then
      local children={page:GetChildren()}; local regions={page:GetRegions()}
      local canvas=CreateFrame("Frame",nil,page); canvas:SetPoint("TOPLEFT",0,-64); canvas:SetPoint("BOTTOMRIGHT",0,0); page.refinedCanvas=canvas
      for _,child in ipairs(children) do if child~=page.NineSlice then reparent(child,canvas); hideHead(child) end end
      for _,region in ipairs(regions) do if region.optionsLabel or region.optionsDecoration then reparent(region,canvas) end end
      if index==1 or index==7 then
        local body=index==1 and f.buffContent or f.weaponContent; body:ClearAllPoints(); body:SetPoint("TOPLEFT",0,0); body:SetPoint("BOTTOMRIGHT",0,0)
        page.bannerCard=T.Banner(page,index==1 and "BannerBuffs" or "BannerWeapons"); canvas:ClearAllPoints(); canvas:SetPoint("TOPLEFT",0,-198); canvas:SetPoint("BOTTOMRIGHT",0,0)
      elseif index==2 then
        -- Groups: banner on top; the cards below it are sized from the shorter canvas (see bannerShift).
        T.Banner(page,"BannerGroups"); canvas:ClearAllPoints(); canvas:SetPoint("TOPLEFT",0,-198); canvas:SetPoint("BOTTOMRIGHT",0,0); page.bannerShift=134
      elseif index==5 then
        page.bannerCard=T.Banner(page,"BannerConsumables"); canvas:ClearAllPoints(); canvas:SetPoint("TOPLEFT",0,-198); canvas:SetPoint("BOTTOMRIGHT",0,0)
        -- The consumable subpages retain their own fixed-height content below a shared setup toolbar.
        for _,child in ipairs({f.consumableBody:GetChildren()}) do
          if child~=nil and child:GetObjectType()=="Frame" then hideHead(child) end
        end
        for _,group in pairs(self.contextControls or {}) do if group.category=="consumables" then
          for _,control in pairs(group.buttons) do reparent(control,canvas) end
          reparent(group.active,canvas); reparent(group.reset,canvas); reparent(group.status,canvas)
          for _,control in ipairs({group.specCheck,group.specLabel,group.specButtons and group.specButtons[1],group.specButtons and group.specButtons[2],group.setupRow}) do if control then reparent(control,canvas) end end
        end end
        -- 1.24.4: the Buff items / Supplies tabs are gone, so the content moves up into their row.
        f.consumableBody:ClearAllPoints(); f.consumableBody:SetPoint("TOPLEFT",0,4); f.consumableBody:SetPoint("BOTTOMRIGHT",0,0)
        for _,child in ipairs({f.consumableBody:GetChildren()}) do child:ClearAllPoints(); child:SetPoint("TOPLEFT",0,0); child:SetPoint("BOTTOMRIGHT",0,0); hideHead(child) end
        if f.supplyBody then
          f.supplyBody:ClearAllPoints(); f.supplyBody:SetPoint("TOPLEFT",0,-72); f.supplyBody:SetPoint("BOTTOMRIGHT",0,0); hideHead(f.supplyBody)
        end
        for _,child in ipairs(children) do if child~=f.consumableBody and child~=f.supplyBody and child:GetObjectType()=="Button" then local _,_,_,x=child:GetPoint(); place(child,canvas,x or 18,-68,104,26) end end
      end
    end
    -- Open header: accent icon, large title, muted description and a hairline, without a boxed card.
    -- 1.27 open header: large accent icon, bold title, hairline with a short accent segment. No box, no art.
    page.headerRule=T.Rule(page,12,-63,692)
    page.headerKeep={}
    local accentLine=page:CreateTexture(nil,"ARTWORK"); accentLine:SetTexture("Interface\\Buttons\\WHITE8X8"); accentLine:SetSize(96,2); accentLine:SetPoint("TOPLEFT",12,-63)
    T.Track(accentLine,"accentIcon"); accentLine.optionsDecoration=true; page.headerKeep[accentLine]=true
    local icon=page:CreateTexture(nil,"ARTWORK"); icon:SetSize(34,34); icon:SetPoint("TOPLEFT",9,-12)
    if index==tabs.Features then self:FeatureGlyph(page,icon,30) else icon:SetTexture(T.media.."Nav"..(f.navIcons and f.navIcons[index] or "Buffs")) end; T.Track(icon,"accentIcon"); page.headerIcon=icon
    -- Header right column, same on every page: the page switch on top (x 480, y -14),
    -- shortcuts such as Customize look below it, right-aligned (y -38). Text stays left of it.
    local title=ui.label(page,titles[index],58,-8,T.fonts.PageTitle,420); title.optionsTitle=true
    local description=ui.label(page,descriptions[index],58,-35,"GameFontDisableSmall",(index==tabs.Features or index==tabs.PatchNotes or index==tabs.Profiles) and 630 or 420)
    -- Shortcut to the reminder's look from pages whose reminders use it (Camping has its own).
    if index==tabs.Helpers then description:SetWidth(600) end
        if index==1 or index==5 or index==6 or index==7 or index==15 then
      -- Header line, top right. Consumables and Weapons keep their switch at the right edge, so the button sits just left of it.
      -- (The Solo / Party / Raid row needs its right end for "Use Solo settings".)
      title:SetWordWrap(false)
      page.customizeLook=ui.button(page,"Customize look",566,-37,138,function() B:LinkNavigate(function() f.selectTab(tabs.Appearance); B:SetAppearanceView(index==6 and "camp" or index==15 and "supply" or "buff") end) end); page.customizeLook:SetHeight(20)
    end
    if index==tabs.Nearby then
      page.openWindow=ui.button(page,"Open window",566,-37,138,function() B:ShowNearbySetup() end); page.openWindow:SetHeight(20)
      description:SetWidth(500)
    end
    f.pageHeaders[index]={title=title,description=description}
    end
  end
  for _,category in ipairs({"buffs",self:ModuleOn("weapons") and "weapons" or nil}) do
    local group=self.contextControls[category]; local page=f.pages[category=="buffs" and 1 or 7]
    for _,control in pairs(group.buttons) do reparent(control,page.refinedCanvas) end
    reparent(group.active,page.refinedCanvas); reparent(group.reset,page.refinedCanvas); reparent(group.status,page.refinedCanvas)
    if group.helpers then reparent(group.helpers,page.refinedCanvas) end
    for _,control in ipairs({group.specCheck,group.specLabel,group.specButtons and group.specButtons[1],group.specButtons and group.specButtons[2],group.setupRow}) do if control then reparent(control,page.refinedCanvas) end end
  end
  if self:ModuleOn("nearby") then
    f.pages[2].requestsShortcut=ui.button(f.pages[2],"Buff requests",566,-37,138,function() B:LinkNavigate(function() f.selectTab(tabs.Nearby) end) end)
    f.pages[2].requestsShortcut:SetHeight(20)
  else
    self.helperWindow.requests:Hide()
    f.providerHints=ui.check(f.pages[2],"Show buff providers",536,-34,function(c) B.db.groupRequests=c:GetChecked()==true end)
    f.providerHints.Text:SetWidth(136)
    ui.help(f.providerHints,"Show buff providers","Show who can give you a missing buff in the main button and minimap tooltips.")
  end
  local groupPage=f.pages[2]; local party=f.partyView or f.groupParty; local raid=f.raidView or f.groupRaid
  -- Party and Raid are one segmented control: same size, same height, one shared rhythm with By class / Tanks / Healers.
  party.navStyle="segment"; raid.navStyle="segment"
  place(party,groupPage.refinedCanvas,12,-8,90,26); place(raid,groupPage.refinedCanvas,114,-8,90,26)
  f.groupContextHint=ui.label(groupPage.refinedCanvas,"Applies automatically when you join a party or raid.",226,-15,"GameFontDisableSmall",f.partyView and 340 or 488)
  if f.partyView then f.blessingSoundsButton=ui.button(groupPage.refinedCanvas,"Buff sounds",571,-8,132,function() B:ToggleBlessingSounds() end) end
  local master=f.blessingGroupEnable or f.groupEnable
  if master then headerSwitch(master,groupPage) end
  headerSwitch(f.friendlyTarget,f.pages[3])
  if f.weaponEnable then
    headerSwitch(f.weaponEnable,f.pages[7])
    f.weaponRetryHome=f.weaponApply:GetParent()
    -- The mode sits in the resting band, as Hover choices does on Consumables, so a full page keeps its room.
    place(f.weaponApply,f.weaponApply:GetParent(),400,-57,292,26)
    f.weaponApplyLabel=ui.label(f.weaponApply:GetParent(),"Application mode",290,-65,"GameFontDisableSmall",104); f.weaponApplyLabel:SetJustifyH("RIGHT")
  end
  if f.consumablesEnable then headerSwitch(f.consumablesEnable,f.pages[5]) end
  if f.supplyEnable then
    headerSwitch(f.supplyEnable,f.pages[15])
    -- Supplies has no Solo / Party / Raid row, so its body starts right under the page header.
    T.Banner(f.pages[15],"BannerSupplies")
    f.supplyBody:ClearAllPoints(); f.supplyBody:SetPoint("TOPLEFT",0,-140); f.supplyBody:SetPoint("BOTTOMRIGHT",0,0)
  end
  -- Keep exact coordinates available without crowding the appearance editors.
  local binding=f.appearancePanes.binding
  ui.label(binding,"Buff reminder position",26,-586,"GameFontHighlightSmall",150)
  ui.label(binding,"X",186,-586,"GameFontHighlightSmall",20); place(f.xEdit,binding,204,-580,80,24)
  ui.label(binding,"Y",300,-586,"GameFontHighlightSmall",20); place(f.yEdit,binding,318,-580,80,24)
  for _,edit in ipairs({f.xEdit,f.yEdit}) do
    edit:HookScript("OnEnter",function(s) T.Tooltip(s,B:Text("Buff reminder position"),B:Text("Press Enter to save each coordinate.")) end)
    edit:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  end
  ui.button(binding,"Move reminders",510,-580,178,function() B:MoveAllFrames("binding") end)
  -- 1.32: the buff list is the page, with one row of feature switches under it. Nothing else: per-buff timings
  -- are set on each row, and the setup walkthrough lives on Diagnostics as "Run initial setup".
  local switches=CreateFrame("Frame",nil,f.buffContent); switches:SetSize(692,44); f.buffSwitchRow=switches
  f.buffSwitchCard=ui.card(switches,0,0,692,44)
  switches:SetPoint("BOTTOMLEFT",f.buffContent,"BOTTOMLEFT",12,12)
  place(f.combatExpiry,switches,16,-10,220,24)
  place(f.bgRecovery,switches,276,-10,220,24)
  place(f.smartShift,switches,16,-44,400,24) -- Druids and Shamans get a second row, so no label runs off the card
  f.buffScroll:SetPoint("BOTTOMLEFT",12,64)
  for _,old in ipairs({f.timingLabel,f.timingHint,f.resetBuffsButton}) do old:Hide(); old.retired=true end
  local diag=f.pages[tabs.Diagnostics]
  if diag and f.classSetup then
    local holder=f.diagCheckup and f.diagCheckup:GetParent() or diag
    place(f.classSetup,holder,18,-724,180,28); f.classSetup:SetText(B:Text("Run initial setup"))
    f.classSetup.searchTitle="Run initial setup"
    if f.whyNothing then place(f.whyNothing,holder,218,-724,180,28) end
    -- Reset all settings is a start-over action: it sits with Run initial setup, not with the look and sound pages.
    if f.resetAllButton then
      place(f.resetAllButton,holder,440,-724,180,28); reparent(f.resetConfirm,holder); f.resetConfirm:ClearAllPoints(); f.resetConfirm:SetPoint("CENTER",holder,"CENTER"); f.resetConfirm:SetFrameLevel(holder:GetFrameLevel()+20); f.resetConfirm:Hide()
    end
    f.classSetup:SetScript("OnEnter",function(c) T.Tooltip(c,B:Text("Run initial setup"),B:Text("Walks you through choosing your class buffs again, like the first time you installed BuffTap. Your current settings stay until you change them.")) end)
    f.classSetup:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  end
  if f.weaponHint then f.weaponHint:Hide() end
  -- Class helpers: the pet, Healthstone, Soulstone, Oath and tracking controls are built with the Helpers page but
  -- shown here, in the area the buff list uses, when the Class helpers tab is selected.
  local hp=self.helperWindow
  if hp and hp.readiness and hp.helperSections and hp.helperSections.tracking and hp.soulMenu and hp.demonMenu then
    local canvas=f.pages[1].refinedCanvas
    local pane=CreateFrame("Frame",nil,canvas); pane:SetPoint("TOPLEFT",0,0); pane:SetPoint("BOTTOMRIGHT",0,0); pane:Hide(); f.helpersPane=pane
    hp.readiness:SetParent(pane); hp.helperSections.tracking:SetParent(pane)
    for _,menu in ipairs({hp.soulMenu,hp.demonMenu}) do
      menu:SetParent(pane); menu:SetFrameStrata("FULLSCREEN_DIALOG"); menu:SetFrameLevel(pane:GetFrameLevel()+20)
    end
    -- The tracking dropdown's list belongs to the tracking section, so it moved with it: keep it above the pane's controls.
    local pick=hp.trackerPick
    if pick and type(pick.menu)=="table" and pick.menu.SetFrameLevel then pick.menu:SetFrameStrata("TOOLTIP"); pick.menu:SetFrameLevel(pane:GetFrameLevel()+60) end
    pane:SetScript("OnHide",function() hp.soulMenu:Hide(); hp.demonMenu:Hide() end)
  end
end
-- Sidebar status lights: a green light when a page's feature is on, a hollow ring when it is off.
-- Pages with nothing to switch on have no light.
function B:NavStatus(index)
  local f,d=self.options,self.db
  if index==1 then
    if not self:HasPersonalReminderBuffs() then return nil end
    if d.enabled~=true then return false end
    for _,buff in ipairs(self:ClassList()) do if not buff.singleKey and self:Supported(buff) and self:Enabled(buff) then return true end end
    return false
  elseif index==14 then
    return (self:ModuleOn("cleanse") and (d.cleanseEnabled==true or d.reviveEnabled==true))
      or (self:ModuleOn("combatcleanse") and (d.combatCleanse==true or d.combatCleanseGroup==true))
  elseif index==2 then if not self:HasTargetedGroupBuffs() then return nil end; local c=f.blessingGroupEnable or f.groupEnable; if c then return c:GetChecked()==true end; return d.group==true
  elseif index==3 then if not self:HasTargetedGroupBuffs() then return nil end; return d.friendlyTarget==true
  elseif index==4 and self:ModuleOn("nearby") then return d.nearbyEnabled==true
  elseif index==5 then return self:Preference("consumablesEnabled")==true
  elseif index==15 then return d.suppliesEnabled==true
  elseif index==18 and self:ModuleOn("groupcheck") then return d.helperCoverage==true or d.groupCheckReadyCheck==true
  elseif index==16 and self:ModuleOn("situational") then return d.placeEnabled==true
  elseif index==6 and self:ModuleOn("camping") then return d.campReminder==true
  elseif index==7 then return self:Preference("weaponReminder")==true end
end
function B:UpdateNavStatus()
  local f=self.options; if not f or not f.tabs then return end
  local T=B.OptionsTheme
  for i,tab in ipairs(f.tabs) do
    local on=self:NavStatus(i)
    if on~=nil then
      local light=tab.statusLight
      if not light then
        light=tab:CreateTexture(nil,"OVERLAY"); light:SetSize(8,8); light:SetPoint("CENTER",tab,"RIGHT",-16,0); tab.statusLight=light
        tab:HookScript("OnEnter",function(s)
          if s.statusOn==nil then return end
          if s.statusWarning then T.Tooltip(s,s:GetText() or "",B:Text(s.statusWarning)); return end
          T.Tooltip(s,s:GetText() or "",i==1 and B:Text("Your personal buffs in the active setup.") or B:Text(s.statusOn and "Turned on" or "Turned off"))
        end)
        tab:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
        tab:HookScript("OnClick",function(self) self.tipSuppressed=true; if GameTooltip then GameTooltip:Hide() end end) -- the tip never rides along onto the new page header
      end
      tab.statusOn=on
      -- Nearby on but friendly nameplates off: it can't see anyone, so the light turns red.
      local warn=i==4 and on and self.FriendlyPlatesState and self:FriendlyPlatesState()==false
      tab.statusWarning=warn and "Turned on, but friendly nameplates are off, so Nearby can't see other players. Press Shift+V to show them." or nil
      light:SetTexture(T.media..(on and "UIStatusOn" or "UIStatusOff"))
      if warn then light:SetVertexColor(.93,.30,.26,1)
      elseif on then light:SetVertexColor(.35,.77,.43,1) else light:SetVertexColor(.45,.48,.53,1) end
      light:Show()
    end
  end
end
function B:UpdateRefinedOptions()
  if self.options and self.options.nearbyRankUpgrades then
    local class=A.Class("player")
    local upgrades=class=="DRUID" or class=="MAGE" or class=="PRIEST" or class=="PALADIN"
    self.options.nearbyRankUpgrades:SetShown(upgrades)
    self.options.nearbyRankUpgrades:SetChecked(self.db.nearbyRankUpgrades==true)
    -- Row positions belong to UpdateClassAwarePages; moving them here left Nearby scrambled after a theme or scale change.
  end
  if self.options and self.options.detachConsumables then
    self.options.detachConsumables:SetChecked(self.db.manualConsumablesDetached==true)
  end
  if self.UpdateCleansePage then self:UpdateCleansePage() end
  self:UpdateNavStatus()
  local f=self.options; if not f or not f.appearancePanes then return end
  self:NormalizeVisualOptions()
  if f.providerHints then f.providerHints:SetChecked(self.db.groupRequests==true) end
  if f.nearbySeparateSlot then f.nearbySeparateSlot:SetChecked(self.db.nearbySeparateMacro==true) end
  local width,height=A.Call(UIParent.GetWidth,UIParent),A.Call(UIParent.GetHeight,UIParent)
  if A.Number(width) and A.Number(height) then f:SetScale(math.min(self.db.optionsScale,(width-32)/932,(height-32)/936)) end
  for _,s in ipairs(f.refinedSliders) do
    local value=self.db[s.visualKey]
    if (s.visualKey=="labelSize" or s.visualKey=="campTextSize" or s.visualKey=="supplyTextSize") and (not value or value==0) then local _,size=self:BaseTextFont("GameFontHighlightSmall"); value=A.Number(size) and size or 12 end
    if type(value)=="number" then s.silent=true; s:SetValue(value*(s.visualMultiplier or 1)); s.silent=false end
  end
  f.accentPick:SetEnabled(ColorPickerFrame and type(ColorPickerFrame.SetupColorPickerAndShow)=="function" or false)
  f.accentMode:SetText(self:Text(({gold="BuffTap gold",class="My class",custom="Custom colour"})[self.db.optionsAccentMode]))
  if not f.accentHex:HasFocus() then f.accentHex:SetText("#"..tostring(self.db.optionsAccentColor):upper()) end
  do
    -- Gold and My class show only the colour in use. The hex box and Pick colour appear for Custom colour.
    local a=T.accent; local custom=self.db.optionsAccentMode=="custom"
    local hex=string.format("#%02X%02X%02X",math.floor(a[1]*255+.5),math.floor(a[2]*255+.5),math.floor(a[3]*255+.5))
    f.accentSwatch:SetBackdropColor(a[1],a[2],a[3],1)
    f.accentHex:SetShown(custom); f.accentPick:SetShown(custom)
    f.accentRowLabel:SetText(self:Text(custom and "Custom colour (hex)" or "Active accent"))
    f.accentSwatch:ClearAllPoints(); f.accentSwatch:SetPoint("TOPLEFT",custom and 526 or 226,-100)
    f.accentSwatchText:ClearAllPoints()
    if custom then f.accentSwatchText:SetPoint("TOPLEFT",576,-98); f.accentSwatchText:SetText(self:Text("Active accent").."\n"..hex)
    else f.accentSwatchText:SetPoint("TOPLEFT",276,-106); f.accentSwatchText:SetText(hex) end
  end
  local styles={classic="Classic",modern="Modern square"}; local positions={split="Split",above="Above icon",below="Below icon",left="Left of icon",right="Right of icon"}
  if f.iconStyleButton then f.iconStyleButton:SetText(self:Text(styles[self.db.iconStyle] or "Classic")) end
  if f.campIconStyleButton then f.campIconStyleButton:SetText(self:Text(styles[self.db.campIconStyle] or "Classic")) end
  if f.supplyIconStyleButton then
    self:NormalizeSupplyReminder(); local d=self.db
    f.supplyIconStyleButton:SetText(self:Text(styles[d.supplyIconStyle] or "Classic"))
    local function pick(button,list,value) for _,v in ipairs(list) do if v.key==value then button:SetText(self:Text(v.name)) end end end
    pick(f.supplyTextFont,self:ReminderFonts(d.supplyTextFont),self:NormalizeTextFontKey(d.supplyTextFont))
    pick(f.supplyTextColor,self:ReminderColors(true),d.supplyTextColor)
    pick(f.supplyTextOutline,self:TextOutlineChoices(),d.supplyTextOutline)
    pick(f.supplyEffect,B.EffectChoices,d.supplyEffectStyle); pick(f.supplyColor,B.EffectColorChoices,d.supplyEffectColor); pick(f.supplySpeed,B.EffectSpeedChoices,d.supplyEffectSpeed)
    f.supplyShowName:SetChecked(d.supplyShowName); f.supplyShowCount:SetChecked(d.supplyShowCount)
  end
  if f.labelPositionButton then f.labelPositionButton:SetText(self:Text(positions[self.db.labelPosition] or "Split")) end
  if f.swipeCheck then f.swipeCheck:SetChecked(self.db.showSwipe==true) end
  if f.rangeCheck then f.rangeCheck:SetChecked(self.db.showOutOfRange==true) end
  for kind,control in pairs(f.categorySounds or {}) do T.SoundSpeaker(control,self:AlertCategoryEnabled(kind)) end
  if f.queueCheck then f.queueCheck:SetChecked(self.db.buffQueue==true) end
  for key,control in pairs(f.overlayLayers or {}) do control:SetChecked(self.db[key]==true) end
  if f.quietStatus then f.quietStatus:SetChecked(self.db.quietStatusText==true) end
  f.reduceMotion:SetChecked(self.db.optionsReduceMotion); if f.nearbyLock then f.nearbyLock:SetChecked(self.db.nearbyLocked==true) end; if f.nearbyAnimate then f.nearbyAnimate:SetChecked(self.db.nearbyAnimate==true) end; if f.nearbyInInstances then f.nearbyInInstances:SetChecked(self.db.nearbyInInstances==true) end; if f.nearbyFavor then f.nearbyFavor:SetChecked(self.db.nearbyReturnFavor~=false) end; if f.nearbyPvp then f.nearbyPvp:SetChecked(self.db.pvpProtection==true) end; if f.nearbyOnTop then f.nearbyOnTop:SetChecked(self.db.nearbyOnTop==true) end; if f.nearbyInCombat then f.nearbyInCombat:SetChecked(self.db.nearbyInCombat==true) end; if f.nearbyShowLevel then f.nearbyShowLevel:SetChecked(self.db.nearbyShowLevel==true) end; if f.nearbyMarkSocial then f.nearbyMarkSocial:SetChecked(self.db.nearbyMarkSocial~=false) end; if f.nearbyWhileResting then f.nearbyWhileResting:SetChecked(self.db.nearbyWhileResting==true) end; if f.nearbyCastResult then f.nearbyCastResult:SetChecked(self.db.nearbyCastResult~=false) end; if f.socialAlert then f.socialAlert:SetChecked(self.db.nearbySocialAlert==true); f.socialFriends:SetChecked(self.db.nearbySocialFriends~=false); f.socialGuild:SetChecked(self.db.nearbySocialGuild~=false); f.socialFriends:SetEnabled(self.db.nearbySocialAlert==true); f.socialGuild:SetEnabled(self.db.nearbySocialAlert==true) end; if f.nearbyHoldShort then f.nearbyHoldShort:SetChecked(self.db.nearbyHoldShort==true); f.nearbyHoldShort:SetEnabled(self.db.nearbyWhileResting==true) end; if f.nearbyHideHeader then f.nearbyHideHeader:SetChecked(self.db.nearbyHideHeader==true); f.nearbyKeepLine:SetChecked(self.db.nearbyKeepLine~=false); f.nearbyKeepLine:SetEnabled(self.db.nearbyHideHeader==true) end; if f.nearbyFullNames then f.nearbyFullNames:SetChecked(self.db.nearbyFullNames~=false) end
  if f.nearbyFontButton then
    for _,v in ipairs(self:NearbyFonts()) do if v.key==self.db.nearbyFont then f.nearbyFontButton:SetText(self:Text(v.name)) end end
    for _,v in ipairs(self:NearbyTextSizes()) do if v.key==self.db.nearbyFontSize then f.nearbyFontSizeButton:SetText(v.name) end end
    for _,v in ipairs(self:TextOutlineChoices()) do if v.key==self.db.nearbyFontOutline then f.nearbyFontOutlineButton:SetText(self:Text(v.name)) end end
  end
  if f.nearbyHighlight then
    f.nearbyHighlight:SetChecked(self.db.nearbyHighlight~=false)
    f.nearbyClassStripes:SetChecked(self.db.nearbyClassStripes~=false)
    for _,v in ipairs(highlightChoices) do
      if v.key==self.db.nearbyHighlightMode then f.nearbyHighlightMode:SetText(self:Text(v.name)) end
    end
    f.nearbyPick:SetShown(self.db.nearbyHighlightMode=="custom")
    f.nearbyPick:SetEnabled(ColorPickerFrame and type(ColorPickerFrame.SetupColorPickerAndShow)=="function" or false)
  end
  for _,b in ipairs(f.nearbySide or {}) do T.Navigation(b,b.side==(self.db.nearbyButtonSide=="right" and "right" or "left")) end
  f.patchUnread:SetChecked(self.db.optionsPatchDot~=false); f.patchDot:SetShown(self:PatchNotesUnread() and true or false)
  if f.weaponHint then f.weaponHint:Hide() end
  T.Polish(f)
  for _,page in ipairs(f.pages or {}) do T.InsetCards(page) end
  T.Refresh()
  -- Font boxes show the chosen font in that font (after the theme refresh, which resets fonts).
  local sameScript=(self.locale==self.clientLocale)
  if sameScript then
    if f.nearbyFontButton then self:PreviewChoiceFont(f.nearbyFontButton,self:FontPathForKey(self.db.nearbyFont)) end
    local function reminderFont(key) key=self:NormalizeTextFontKey(key); if key=="names" then return UNIT_NAME_FONT elseif key=="numbers" then return DAMAGE_TEXT_FONT end; return self:BaseTextFont("GameFontHighlightSmall") or STANDARD_TEXT_FONT end
    if f.fontButton then self:PreviewChoiceFont(f.fontButton,reminderFont(self.db.labelFont)) end
    if f.campingTextFont then self:PreviewChoiceFont(f.campingTextFont,reminderFont(self.db.campTextFont)) end
    if f.supplyTextFont then self:PreviewChoiceFont(f.supplyTextFont,reminderFont(self.db.supplyTextFont)) end
  end
  T.LayoutSectionRules()
end
function B:OpenAccentPicker()
  if not ColorPickerFrame or not ColorPickerFrame.SetupColorPickerAndShow then return end
  self.options.accentHex:ClearFocus()
  local epoch=self.profileEpoch
  local original=self.db.optionsAccentColor; local mode=self.db.optionsAccentMode
  local function change()
    if epoch~=self.profileEpoch or A.Combat() then return end
    local r,g,b=ColorPickerFrame:GetColorRGB()
    B:VisualSetting("optionsAccentColor",string.format("%02x%02x%02x",math.floor(r*255+.5),math.floor(g*255+.5),math.floor(b*255+.5)))
    B:VisualSetting("optionsAccentMode","custom")
  end
  ColorPickerFrame:SetupColorPickerAndShow({r=tonumber(original:sub(1,2),16)/255,g=tonumber(original:sub(3,4),16)/255,b=tonumber(original:sub(5,6),16)/255,swatchFunc=change,cancelFunc=function()
    if epoch~=self.profileEpoch then return end
    if A.Combat() then self.db.optionsAccentColor=original; self.db.optionsAccentMode=mode; return end
    B:VisualSetting("optionsAccentColor",original); B:VisualSetting("optionsAccentMode",mode) end})
end
