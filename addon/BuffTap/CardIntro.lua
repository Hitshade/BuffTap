-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
-- Shown once per account to people who already use BuffTap. New installs find the choice in the setup guide.
local _,B=...
local A,T=B.API,B.OptionsTheme
local function L(key,...) return B:Text(key,...) end
-- "class" is the style of the character you are playing.
local FRAMES={{"bufftap",82},{"forever",82},{"class",82},{"minimal",56}}
local function global() return B.profileDB and B.profileDB.global end
local function seen() local g=global(); if g then g.cardIntroSeen=true end end

function B:CardIntroPending()
  local g=global(); if not g or g.cardIntroSeen or not self.db then return false end
  if self:OnboardingPending() then
    -- A first character on this account is a new install. A new character on an old account is not.
    if type(g.characterSetups)=="table" and next(g.characterSetups)~=nil or g.patchNotesSeen~=nil and g.patchNotesSeen~=self.version then return false end
    local keys,count=self.profileDB.sv and self.profileDB.sv.profileKeys,0
    for _ in pairs(type(keys)=="table" and keys or {}) do count=count+1 end
    if count<=1 then seen() end
    return false
  end
  if self:CardsOn() then seen(); return false end
  return self.db.enabled==true
end
function B:ShowCardIntro(force)
  if not self.db then return end
  if A.Combat() then
    if not force and self:CardIntroPending() then self:StartTimer("card-intro",15,function() B:ShowCardIntro() end) end
    return
  end
  if not force then
    if not self:CardIntroPending() then return end
    local inside=A.Call(IsInInstance); if inside==true then return end -- scheduled again on the way out
    local busy=inside~=false or A.Call(UnitIsDeadOrGhost,"player")~=false
    for _,f in ipairs({self.options or false,self.onboarding or false,self.quickMenu or false,self.placeIntro or false}) do if f and f:IsShown() then busy=true end end
    if busy then
      self.cardIntroTries=(self.cardIntroTries or 0)+1
      if self.cardIntroTries<=40 then self:StartTimer("card-intro",15,function() B:ShowCardIntro() end) end
      return
    end
  end
  local f=self.cardIntro
  if not f then
    f=CreateFrame("Frame","BuffTapCardIntro",UIParent,"BackdropTemplate"); self.cardIntro=f
    f:SetSize(460,470); f:SetPoint("CENTER",0,40); f:SetFrameStrata("DIALOG"); f:SetToplevel(true); f:SetClampedToScreen(true); f:EnableMouse(true)
    f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1}); f:SetBackdropColor(unpack(T.window)); f:SetBackdropBorderColor(unpack(T.rule))
    UISpecialFrames[#UISpecialFrames+1]="BuffTapCardIntro"
    local function text(font,y,value) local fs=f:CreateFontString(nil,"OVERLAY",font); fs:SetPoint("TOPLEFT",24,y); fs:SetWidth(412); fs:SetJustifyH("LEFT"); fs:SetWordWrap(true); fs:SetText(L(value)); return fs end
    f.heading=text("GameFontNormalLarge",-20,"New in BuffTap: Cards")
    f.body=text("GameFontHighlight",-50,"By popular demand, your reminders can now have a little more flair. Prefer things quiet? The simple icons aren't going anywhere.")
    f.previews={}
    for i,spec in ipairs(FRAMES) do
      local p=CreateFrame("Frame",nil,f); p:SetSize(412,spec[2]-4); p:SetPoint("TOPLEFT",24,-98-(i-1)*82); p.frameKey=spec[1]; p.space=spec[2]; f.previews[i]=p
    end
    -- Longer languages need more lines, so everything below follows the text above it.
    f.arrange=function()
      local function tall(fs) local h=fs:GetStringHeight(); return A.Number(h) and h>0 and h or 14 end
      local y=-20
      f.heading:SetPoint("TOPLEFT",24,y); y=y-tall(f.heading)-12
      f.body:SetPoint("TOPLEFT",24,y); y=y-tall(f.body)-14
      for _,p in ipairs(f.previews) do p:SetPoint("TOPLEFT",24,y); y=y-p.space end
      y=y-6; f.foot:SetPoint("TOPLEFT",24,y); y=y-tall(f.foot)-16
      f.use:SetPoint("TOPLEFT",24,y); f.keep:SetPoint("TOPLEFT",236,y); f:SetHeight(-y+46)
    end
    f.foot=text("GameFontDisableSmall",-350,"There is a look for each class, plus Minimal, which matches this window. Your icons stay exactly as they are unless you choose cards, and you can change your mind any time under Customization.")
    local function button(label,x,variant,fn)
      local b=CreateFrame("Button",nil,f,"BackdropTemplate"); b:SetSize(200,30); b:SetPoint("TOPLEFT",x,-424); b:SetText(L(label)); T.Variant(b,variant); b:SetScript("OnClick",fn); return b
    end
    f.use=button("Use cards",24,"primary",function()
      if A.Combat() then return end
      f:Hide(); B:SetReminderStyle("cards"); B:Options()
      if B.options and B.options.selectTab then B.options.selectTab(8); B:SetAppearanceView("cards") end
    end)
    f.keep=button("Keep my icons",236,nil,function() if not A.Combat() then f:Hide(); B:SetReminderStyle("icons") end end)
    -- A fight closes it without counting as an answer, so it can come back.
    f:RegisterEvent("PLAYER_REGEN_DISABLED"); f:SetScript("OnEvent",function(s) if s:IsShown() then s.fight=true; s:Hide() end end)
    f:SetScript("OnHide",function(s) if not s.fight and not s:IsShown() then seen() end end)
  end
  for _,p in ipairs(f.previews) do
    local w,_,scale=self:CardFootprint(p.frameKey); local shown=w/scale
    self:CardPreview(p,math.min(.95,390/shown),p.frameKey,0)
  end
  f.fight=nil; self.cardIntroShown=true; f:Show(); f.arrange(); f:Raise()
end
-- One announcement per session: the older one waits for another login.
local place=B.PlaceIntroPending
function B:PlaceIntroPending(...)
  local pending=place(self,...)
  if pending and (self.cardIntroShown or self:CardIntroPending()) then return false end
  return pending
end
local finish=B.FinishOnboarding
function B:FinishOnboarding(...)
  local guided=self:OnboardingPending(); if guided then self:CardIntroPending() end
  local result=finish(self,...)
  if guided and self:CardIntroPending() then self.cardIntroTries=nil; self:StartTimer("card-intro",8,function() B:ShowCardIntro() end) end
  return result
end
local schedule=B.ScheduleWelcome
function B:ScheduleWelcome(...)
  schedule(self,...); self.cardIntroTries=nil
  if self:CardIntroPending() then self:StartTimer("card-intro",8,function() B:ShowCardIntro() end) end
end
