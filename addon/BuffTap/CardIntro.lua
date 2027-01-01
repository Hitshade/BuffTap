-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
-- Shown once per account to people who already use BuffTap. New installs find the choice in the setup guide.
local _,B=...
local A,T=B.API,B.OptionsTheme
local function L(key,...) return B:Text(key,...) end
-- "class" is the style of the character you are playing.
local FRAMES={{"bufftap",82},{"forever",82},{"class",82},{"minimal",56}}
local function global() return B.profileDB and B.profileDB.global end
local function seen() local g=global(); if g then g.cardIntroSeen=true end end

local function existingAccount(self,flag)
  local g=global(); if not g or g[flag] or not self.db then return false end
  if self:OnboardingPending() then
    -- A first character on this account is a new install. A new character on an old account is not.
    if type(g.characterSetups)=="table" and next(g.characterSetups)~=nil or g.patchNotesSeen~=nil and g.patchNotesSeen~=self.version then return false end
    local keys,count=self.profileDB.sv and self.profileDB.sv.profileKeys,0
    for _ in pairs(type(keys)=="table" and keys or {}) do count=count+1 end
    if count<=1 then g[flag]=true end
    return false
  end
  return true
end
function B:CardIntroPending()
  if not existingAccount(self,"cardIntroSeen") or self.featureIntroSession then return false end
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
  if pending and (self.featureIntroSession or self.cardIntroShown or self:CardIntroPending()) then return false end
  return pending
end
-- Reserve the announcement slot before scheduling older introductions.
local function scheduleFeatures(self,delay)
  if not existingAccount(self,"featureIntroSeen") or not self.db.enabled then return end
  self.featureIntroSession=true
  self:StartTimer("feature-intro",delay,function() B:ShowFeatureIntro() end)
end
function B:ShowFeatureIntro(force)
  if not self.db or not force and (not existingAccount(self,"featureIntroSeen") or not self.db.enabled) then return end
  if A.Combat() then
    if not force then scheduleFeatures(self,15) end
    return
  end
  if not force then
    local inside=A.Call(IsInInstance)
    if inside==true then return end
    local busy=inside~=false or A.Call(UnitIsDeadOrGhost,"player")~=false
    for _,frame in ipairs({self.options or false,self.onboarding or false,self.quickMenu or false,self.cardIntro or false,self.placeIntro or false}) do
      if frame and frame:IsShown() then busy=true end
    end
    if busy then
      self.featureIntroTries=(self.featureIntroTries or 0)+1
      if self.featureIntroTries<=40 then scheduleFeatures(self,15) end
      return
    end
  end
  local f=self.featureIntro
  if not f then
    f=CreateFrame("Frame","BuffTapFeatureIntro",UIParent,"BackdropTemplate")
    self.featureIntro=f
    f:SetSize(570,430); f:SetPoint("CENTER"); f:SetFrameStrata("DIALOG")
    f:SetToplevel(true); f:SetClampedToScreen(true); f:EnableMouse(true)
    T.Surface(f,"window"); T.Shadow(f,18,.55)
    UISpecialFrames[#UISpecialFrames+1]="BuffTapFeatureIntro"
    -- One panorama with the lower edge fading into the dialog in the source art.
    f.art=f:CreateTexture(nil,"ARTWORK")
    f.art:SetTexture(T.media.."BannerSituational")
    f.art:SetTexCoord(.135,.865,0,.69)
    f.art:SetSize(564,133); f.art:SetPoint("TOP",0,-3)
    local function label(font,width)
      local fs=f:CreateFontString(nil,"OVERLAY",font)
      fs:SetWidth(width); fs:SetJustifyH("CENTER"); fs:SetWordWrap(true); fs:SetSpacing(4)
      return fs
    end
    f.update=label(T.fonts.Section,400)
    f.rules={}
    for i=1,2 do
      local rule=f:CreateTexture(nil,"ARTWORK")
      rule:SetSize(42,1); rule:SetColorTexture(.9,.62,.22,.6)
      f.rules[i]=rule
    end
    f.headline=label(T.fonts.PageTitle,522)
    f.intro=label(T.fonts.Muted,504)
    f.pitch=label(T.fonts.Sub,504)
    f.benefits={}
    for i,asset in ipairs({"NavCustomization","NavPatchNotes","NavDiagnostics"}) do
      local icon=f:CreateTexture(nil,"ARTWORK")
      icon:SetTexture(T.media..asset); icon:SetSize(16,16); icon:SetVertexColor(1,.78,.35)
      local body=label(T.fonts.Body,472)
      body:SetJustifyH("LEFT"); body:SetTextColor(.76,.79,.84)
      f.benefits[i]={icon=icon,body=body}
    end
    f.reassurance=label(T.fonts.Small,454)
    f.check=f:CreateTexture(nil,"ARTWORK"); T.Glyph(f.check,"check",14,1,.78,.35)
    local function button(click)
      local b=CreateFrame("Button",nil,f,"BackdropTemplate")
      b:SetSize(202,36)
      b:SetScript("OnClick",function() if A.Combat() then return end; f:Hide(); if click then click() end end)
      return b
    end
    f.choose=button(function()
      B:Options()
      if B.options and B.options.selectTab then B.options.selectTab(17) end
    end)
    f.keep=button()
    -- Remeasure on manual replay after a language, scale or theme change.
    function f:Layout()
      local function place(region,x,y)
        region:ClearAllPoints(); region:SetPoint("TOPLEFT",x,-y)
      end
      local function line(fs,x,y,value)
        place(fs,x,y); fs:SetText(value)
        local h=fs:GetStringHeight()
        return math.ceil(A.Number(h) and h>0 and h or 18)
      end
      local function halfWidth(fs,limit)
        local width=fs:GetStringWidth()
        return math.ceil(math.min(limit,A.Number(width) and width>0 and width or limit)/2)
      end
      self.update:SetTextColor(1,.78,.35)
      self.reassurance:SetTextColor(.75,.78,.84)
      local y=137+line(self.update,85,137,L("New in BuffTap %s","1.38.0"))+9
      local edge=halfWidth(self.update,400)+13
      for i,rule in ipairs(self.rules) do
        rule:ClearAllPoints()
        rule:SetPoint(i==1 and "RIGHT" or "LEFT",self.update,"CENTER",i==1 and -edge or edge,0)
      end
      y=y+line(self.headline,24,y,L("Your BuffTap. Your way."))+14
      y=y+line(self.pitch,33,y,L("BuffTap is now modular."))+7
      y=y+line(self.intro,33,y,L("From simple one-key buffing to a complete raid toolkit."))+18
      local benefits={
        L("|cffffffffNine optional features|r to mix and match."),
        L("|cffffffffCleaner menus|r with unused features hidden."),
        L("|cffffffffLess background work|r with unnecessary checks disabled."),
      }
      -- Center the group as a unit, then align every icon and first line to the same columns.
      local widest=0
      for i,row in ipairs(self.benefits) do
        row.body:SetWidth(472); row.body:SetText(benefits[i])
        local width=row.body:GetStringWidth()
        widest=math.max(widest,A.Number(width) and width>0 and width or 472)
      end
      local column=math.min(472,math.ceil(widest)+4)
      local left=math.floor((570-26-column)/2)
      for _,row in ipairs(self.benefits) do
        row.body:SetWidth(column)
        place(row.icon,left,y); place(row.body,left+26,y)
        local height=row.body:GetStringHeight()
        y=y+math.max(16,A.Number(height) and math.ceil(height) or 18)+10
      end
      y=y+9
      y=y+line(self.reassurance,68,y,L("Your existing setup hasn't changed."))+14
      self.check:ClearAllPoints()
      self.check:SetPoint("RIGHT",self.reassurance,"CENTER",-halfWidth(self.reassurance,454)-6,0)
      self.choose:SetText(L("Explore features")); T.Variant(self.choose,"primary"); place(self.choose,77,y)
      self.keep:SetText(L("Got it!")); T.Variant(self.keep); place(self.keep,291,y)
      self:SetHeight(y+58)
      local w,h=UIParent:GetSize()
      if A.Number(w) and A.Number(h) and w>32 and h>32 then self:SetScale(math.min(1,(w-32)/570,(h-32)/(y+58))) end
    end
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:SetScript("OnEvent",function(s)
      if s:IsShown() then s.interrupted=true; s:Hide(); scheduleFeatures(B,15) end
    end)
    f:SetScript("OnHide",function(s)
      local g=global()
      if g and not s.interrupted and not s:IsShown() then g.featureIntroSeen=true end
    end)
  end
  f:Layout(); f.interrupted=nil; f:Show(); f:Raise()
end
local finish=B.FinishOnboarding
function B:FinishOnboarding(...)
  local guided=self:OnboardingPending(); if guided then existingAccount(self,"featureIntroSeen"); self:CardIntroPending() end
  local result=finish(self,...)
  if guided then scheduleFeatures(self,8) end
  if guided and self:CardIntroPending() then self.cardIntroTries=nil; self:StartTimer("card-intro",8,function() B:ShowCardIntro() end) end
  return result
end
local schedule=B.ScheduleWelcome
function B:ScheduleWelcome(...)
  self.featureIntroTries=nil; scheduleFeatures(self,8)
  schedule(self,...); self.cardIntroTries=nil
  if self:CardIntroPending() then self:StartTimer("card-intro",8,function() B:ShowCardIntro() end) end
end
