-- This Source Code Form is subject to the terms of the Mozilla Public
-- License, v. 2.0. See LICENSE-MPL-2.0.txt.
local _,B=...
local A,T=B.API,B.OptionsTheme
local function L(key,...) return B:Text(key,...) end

-- Shown once per account to people who already use BuffTap. New installs have the setup guide instead.
local EXAMPLES={{item=11122,text="Riding? Put on your Carrot on a Stick."},{item=12846,text="In the Plaguelands? Wear your Argent Dawn trinket."},{icon=135902,text="In Onyxia's Lair? Remember Fear Ward."}}
local function global() return B.profileDB and B.profileDB.global end
local function seen() local g=global(); if g then g.placeIntroSeen=true end end

-- Someone who already made a rule on another character knows the page.
local function usedElsewhere()
  local setups=global().characterSetups
  for _,profile in pairs(type(setups)=="table" and setups or {}) do
    for _,entry in pairs(type(profile)=="table" and profile or {}) do
      local s=type(entry)=="table" and entry.settings
      if type(s)=="table" and (s.placeEnabled==true or type(s.placeRules)=="table" and next(s.placeRules)~=nil) then return true end
    end
  end
  return false
end
function B:PlaceIntroPending()
  if not self:ModuleOn("situational") then return false end
  local g=global(); if not g or g.placeIntroSeen or not self.db then return false end
  if self:OnboardingPending() then
    -- A first character on this account is a new install. A new character on an old account is not, and neither is
    -- someone who has used an earlier version without finishing the setup guide.
    if type(g.characterSetups)=="table" and next(g.characterSetups)~=nil or g.patchNotesSeen~=nil and g.patchNotesSeen~=self.version then return false end
    local keys,count=self.profileDB.sv and self.profileDB.sv.profileKeys,0
    for _ in pairs(type(keys)=="table" and keys or {}) do count=count+1 end
    if count<=1 then seen() end
    return false
  end
  if self.db.placeEnabled or self.db.placeRules and self.db.placeRules[1] or usedElsewhere() then seen(); return false end
  return self.db.enabled==true
end
function B:ShowPlaceIntro(force)
  if not self:ModuleOn("situational") then return false end
  if not self.db then return end
  if A.Combat() then
    if not force and self:PlaceIntroPending() then self:StartTimer("place-intro",15,function() B:ShowPlaceIntro() end) end
    return
  end
  if not force then
    if not self:PlaceIntroPending() then return end
    local inside=A.Call(IsInInstance)
    if inside==true then return end -- it is scheduled again on the way out
    local busy=inside~=false or A.Call(UnitIsDeadOrGhost,"player")~=false
    for _,f in ipairs({self.options or false,self.onboarding or false,self.quickMenu or false}) do if f and f:IsShown() then busy=true end end
    if busy then
      -- An open window or an unread answer passes, so try again for a while.
      self.placeIntroTries=(self.placeIntroTries or 0)+1
      if self.placeIntroTries<=40 then self:StartTimer("place-intro",15,function() B:ShowPlaceIntro() end) end
      return
    end
  end
  local f=self.placeIntro
  if not f then
    f=CreateFrame("Frame","BuffTapPlaceIntro",UIParent,"BackdropTemplate"); self.placeIntro=f
    f:SetSize(460,322); f:SetPoint("CENTER",0,60); f:SetFrameStrata("DIALOG"); f:SetToplevel(true); f:SetClampedToScreen(true); f:EnableMouse(true)
    f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1}); f:SetBackdropColor(unpack(T.window)); f:SetBackdropBorderColor(unpack(T.rule))
    UISpecialFrames[#UISpecialFrames+1]="BuffTapPlaceIntro"
    local function text(font,x,y,w,value) local fs=f:CreateFontString(nil,"OVERLAY",font); fs:SetPoint("TOPLEFT",x,y); fs:SetWidth(w); fs:SetJustifyH("LEFT"); fs:SetWordWrap(true); fs:SetText(L(value)); return fs end
    f.heading=text("GameFontNormalLarge",24,-20,412,"New in BuffTap: Situational reminders")
    f.body=text("GameFontHighlight",24,-50,412,"Make your own if/then rules, and BuffTap reminds you what to wear, use or cast in the right place.")
    f.examples={}
    for i,entry in ipairs(EXAMPLES) do
      local y=-98-(i-1)*40; local icon=f:CreateTexture(nil,"ARTWORK"); icon:SetSize(28,28); icon:SetPoint("TOPLEFT",24,y)
      icon:SetTexture(entry.icon or B:IconFor(entry.item)); local line=text("GameFontHighlight",64,y,372,entry.text); line:SetHeight(28); line:SetJustifyV("MIDDLE"); f.examples[i]=line
    end
    f.foot=text("GameFontDisableSmall",24,-224,412,"This is optional fine-tuning. Your everyday reminders work as before, and nothing changes until you turn on Situational in the settings.")
    local function button(label,x,w,variant,fn)
      local b=CreateFrame("Button",nil,f,"BackdropTemplate"); b:SetSize(w,30); b:SetPoint("TOPLEFT",x,-276); b:SetText(L(label)); T.Variant(b,variant); b:SetScript("OnClick",fn); return b
    end
    f.show=button("Show me",24,200,"primary",function() if A.Combat() then return end; f:Hide(); B:ShowPlaceOptions() end)
    f.later=button("Not now",236,200,nil,function() f:Hide() end)
    -- A fight closes it without counting as an answer, so it can come back. So does hiding the whole interface.
    f:RegisterEvent("PLAYER_REGEN_DISABLED"); f:SetScript("OnEvent",function(s) if s:IsShown() then s.fight=true; s:Hide() end end)
    f:SetScript("OnHide",function(s) if not s.fight and not s:IsShown() then seen() end end)
  end
  f.fight=nil; f:Show(); f:Raise()
end
-- Finishing or closing the setup guide makes room for it. A new install is marked first, so it stays quiet there.
local finish=B.FinishOnboarding
function B:FinishOnboarding(...)
  local guided=self:OnboardingPending(); if guided then self:PlaceIntroPending() end
  local result=finish(self,...)
  if guided and self:PlaceIntroPending() then self.placeIntroTries=nil; self:StartTimer("place-intro",8,function() B:ShowPlaceIntro() end) end
  return result
end
local schedule=B.ScheduleWelcome
function B:ScheduleWelcome(...)
  schedule(self,...)
  self.placeIntroTries=nil
  if self:PlaceIntroPending() then self:StartTimer("place-intro",8,function() B:ShowPlaceIntro() end) end
end
