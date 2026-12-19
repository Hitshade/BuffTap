-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
-- Personal solo version policy (1.31.1).
--
-- A character-owned, opt-in choice for Druid, Mage, Priest and Paladin: while the player is
-- genuinely ungrouped, offer the group version of a selected personal buff ("group"), or never
-- promote to it ("single"). Absent means "follow": the existing Party settings decide, exactly as
-- in every earlier version. The choice never enables buffing other players and never writes
-- Party or Raid settings.
local _,B=...
local A=B.API
local classes={DRUID=true,MAGE=true,PRIEST=true,PALADIN=true}

function B:SoloVersionSupported() return classes[A.Class("player")]==true end

-- "follow" (default, nothing stored), "group" or "single".
function B:SoloVersionMode()
  local value=self.db and self.db.soloGroupVersion
  if value=="group" or value=="single" then return value end
  return "follow"
end

-- Genuinely ungrouped: not in a party or raid, not in a battleground or arena, and every read known.
-- Unknown group state is never treated as solo, so the override cannot activate by accident.
function B:IsPersonallySolo()
  if self:DetectSituation()~="solo" then return false end
  if A.Call(IsInRaid)~=false then return false end
  local members=A.Call(GetNumSubgroupMembers)
  if not A.Number(members) or members~=0 then return false end
  if type(IsInGroup)=="function" and A.Call(IsInGroup)~=false then return false end
  return true
end

-- Returns "group" or "single" when the personal policy governs this buff right now, otherwise nil.
function B:SoloVersionFor(b)
  if type(b)~="table" or not b.groupKey or b.singleKey then return nil end
  local mode=self:SoloVersionMode()
  if mode=="follow" or not self:SoloVersionSupported() or b.class~=A.Class("player") then return nil end
  if not self:IsPersonallySolo() then return nil end
  return mode
end

function B:SetSoloVersionMode(mode)
  if A.Combat() or not self.db or not self:SoloVersionSupported() then return false end
  if mode~="group" and mode~="single" then mode=nil end
  if self.db.soloGroupVersion==mode then return true end
  self.db.soloGroupVersion=mode
  -- A fallback learned under one policy must not carry into the next.
  for scope in pairs(self.groupFallbacks or {}) do if type(scope)=="string" and scope:find(":solo$") then self.groupFallbacks[scope]=nil end end
  self.soloVersionNote=nil
  self:InvalidateAura(); self:RequestRefresh("solo version policy",0)
  return true
end

function B:NoteSoloVersion(text) self.soloVersionNote=text end

-- The group version for the player alone. Only the personal checks apply: the buff must be enabled and
-- needed, the group spell must be learned with a usable rank, and the ordinary cast validation (resources,
-- reagents, cooldown, protected-action state) must pass. Anything else returns nil so the caller falls back
-- to the corresponding single-target cast.
function B:SoloGroupAction(b,groupDef,missing,scans)
  local need
  for _,candidate in ipairs(missing or {}) do
    if candidate.entry and candidate.entry.unit=="player" and not candidate.entry.pet then need=candidate; break end
  end
  local ga,why=self:Resolve(groupDef,"player")
  if not ga then return nil,"group version unavailable: "..tostring(why or "not learned") end
  ga.target="player"; ga.targetGUID=A.Call(UnitGUID,"player"); ga.targetName=A.Call(UnitName,"player")
  local auras=scans and scans.player
  if not auras then auras=self:GetAuras("player",false,true) end
  if not auras or auras.incomplete then return nil,"buff information incomplete" end
  if not need or need.reason=="rank upgrade" then
    -- Spend a reagent for a rank-only upgrade only under this explicit solo preference
    -- and only when the group spell is stronger than the best learned single spell.
    local single=need and need.action or self:Resolve(b,"player")
    local singleLevel=single and self.RankLevel[single.id]
    local groupLevel=self.RankLevel[ga.id]
    if #b.ranks<2 or not A.Number(groupLevel) or (single and (not A.Number(singleLevel) or singleLevel>=groupLevel)) then
      return nil,need and "rank upgrade uses single-target spell" or "you do not need this buff"
    end
    local ids,names=self:BuffCoverage(groupDef,ga)
    if not self:HasLowerBuffRank(groupDef,ga,auras,ids,names,b) then return nil,"you do not need this buff" end
    if self.HelperSuppressed and self:HelperSuppressed({key=b.key,target=ga.target,targetGUID=ga.targetGUID}) then
      return nil,"reminder dismissed"
    end
    need={action=single or ga,reason="rank upgrade",threshold=0}
  end
  local eligible,eligibleWhy=self:TargetEligible(ga,true)
  if not eligible then return nil,eligibleWhy or "not eligible" end
  ga.groupFallbackScope=groupDef.key..":solo"
  if self.GroupFallbackBlocked and self:GroupFallbackBlocked(ga) then return nil,"group version recently failed; single used" end
  local valid,fail=self:Validate(ga)
  if not valid then return nil,fail or "cannot be cast now" end
  ga.reason="solo policy: group version"
  ga.needState=need.reason; ga.remaining=need.remaining; ga.threshold=need.threshold
  ga.groupCast=true; ga.groupCount=1; ga.soloVersion=true
  ga.groupRecipients={need.action}
  ga.selectedAt=GetTime()
  self:NoteSoloVersion("group "..groupDef.key.." selected")
  return ga
end

function B:SoloVersionSummary()
  local mode=self:SoloVersionMode()
  if not self:SoloVersionSupported() then return "Solo version: not available for this class" end
  local label=mode=="group" and "prefer group versions" or mode=="single" and "single-target versions" or "follow Party settings"
  return "Solo version: "..label.." | ungrouped now="..tostring(self:IsPersonallySolo()).." | last decision: "..tostring(self.soloVersionNote or "none")
end


-- ---------------------------------------------------------------------------------------------
-- Options: shared handlers, the "Solo group spells" popup and the Group spells popup.
-- Every control here is a second view of a setting that already has a home on the Groups page and
-- calls the same code, so there is one source of truth and Paladin exclusion side effects stay intact.
-- ---------------------------------------------------------------------------------------------
local function L(text,...) return B:Text(text,...) end
local function isPaladin() return A.Class("player")=="PALADIN" end

-- Same behaviour as the "Enable party / raid" checkbox, including Paladin Party exclusion.
function B:SetEditedGroupEnabled(on)
  if A.Combat() then return false end
  if isPaladin() and self:EditingGroupContext()=="Party" then self.db.blessingPartyExcluded=on~=true end
  return self:SetEditorPreference("group",on==true)
end
function B:SetEditedSmartGroup(on)
  if A.Combat() then return false end
  return self:SetEditorPreference("smartGroup",on==true)
end
-- Party: the "Include party" box. It is the same first-group column the Groups page edits.
function B:SetEditedIncludeParty(on)
  if A.Combat() then return false end
  self:SetRaidGroupColumn(1,on==true,self:EditingGroupContext())
  self:InvalidateAura(); self:RequestRefresh("raid group master",0)
  return true
end

-- Which Party prerequisites are currently off. Names match the controls on the Groups page.
function B:PartyVersionBlockers(context)
  context=context or "Party"
  local out={}
  local s=self:GroupSettings(context)
  local partyOff=isPaladin() and context=="Party" and self.db.blessingPartyExcluded==true
  if not s.group or partyOff then out[#out+1]=isPaladin() and "Enable party buffing" or "Enable party / raid" end
  if not s.smartGroup then out[#out+1]=isPaladin() and "Use Greater Blessings" or "Use group spells automatically" end
  if context=="Party" and self:GroupColumnState(1,"Party")~="on" then out[#out+1]="Include party" end
  return out
end

function B:PartyVersionThreshold()
  local s=self:GroupSettings("Party")
  return (isPaladin() and s.blessingNeed or s.groupNeed) or 3
end

local function joinNames(names)
  local out={}
  for _,name in ipairs(names) do out[#out+1]=L(name) end
  return table.concat(out,", ")
end

local function overrideCount(context)
  local count=0
  for _ in pairs(B:GroupSettings(context).buffGroupNeed or {}) do count=count+1 end
  return count
end

-- One popup for the group-spell threshold, for Druid, Mage, Priest and Paladin, with the scope it edits.
function B:BuildGroupSpellPopup(f,ui,spec)
  local T=self.OptionsTheme
  local casting=CreateFrame("Frame",spec.name,f,"BackdropTemplate")
  casting:SetSize(460,352); casting:SetPoint("CENTER"); casting:SetFrameStrata("DIALOG"); casting:SetFrameLevel(spec.level)
  casting:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
  casting:SetBackdropColor(unpack(T.menu)); casting:SetBackdropBorderColor(unpack(T.border)); casting:EnableMouse(true); casting:SetClampedToScreen(true)
  casting.title=ui.label(casting,spec.title,18,-16,"GameFontNormalLarge",286)
  casting.badge=ui.label(casting,"",300,-20,"GameFontNormalSmall",142); casting.badge:SetJustifyH("RIGHT")
  casting.status=ui.label(casting,"",18,-46,"GameFontDisableSmall",424)
  local function fit(c) if c.Text and c.Text.SetWidth then c.Text:SetWidth(196); c.Text:SetWordWrap(false) end end
  casting.enable=ui.check(casting,spec.enableText,18,-88,function(c) B:SetEditedGroupEnabled(c:GetChecked()==true); B:Options() end); fit(casting.enable)
  casting.smart=ui.check(casting,spec.smartText,230,-88,function(c) B:SetEditedSmartGroup(c:GetChecked()==true); B:Options() end); fit(casting.smart)
  casting.include=ui.check(casting,"Include party",18,-118,function(c) B:SetEditedIncludeParty(c:GetChecked()==true); B:Options() end); fit(casting.include)
  casting.coverage=ui.label(casting,"",18,-122,"GameFontDisableSmall",424)
  casting.thresholdLabel=ui.label(casting,spec.thresholdText,18,-156,"GameFontDisableSmall",424)
  casting.slider=ui.compactSlider(casting,1,5,1,180,function(v) return tostring(v).."+" end,spec.onChange)
  casting.slider:SetPoint("TOPLEFT",22,-180)
  if spec.onRelease then casting.slider:SetScript("OnMouseUp",spec.onRelease) end
  casting.slider.searchCoverageId="groups.threshold"
  ui.label(casting,"Set to 1 to prefer the group version even when only you need the buff. Longer-lasting or reagent-free group buffs suit this.",18,-206,"GameFontDisableSmall",424)
  casting.overrides=ui.label(casting,"",18,-250,"GameFontDisableSmall",424)
  casting.soloNote=ui.label(casting,"",18,-276,"GameFontDisableSmall",424)
  ui.label(casting,"Recipient preferences and exclusions still apply.",18,-302,"GameFontDisableSmall",424)
  ui.button(casting,"Done",332,-312,110,function() casting:Hide() end); casting:Hide()
  casting:SetScript("OnShow",function() B:RefreshGroupSpellPopup() end)
  if UISpecialFrames then table.insert(UISpecialFrames,spec.name) end
  ui.addHelp(casting.slider,spec.helpTitle,spec.helpBody)
  casting.paladin=spec.paladin==true
  return casting
end

function B:GroupSpellPopup()
  local f=self.options
  return f and (f.groupCastingPanel or f.blessingCastingPanel)
end

function B:RefreshGroupSpellPopup()
  local f=self.options; local p=self:GroupSpellPopup()
  if not f or not p or not p.badge then return end
  local context=self:EditingGroupContext(); local raid=context=="Raid"; local s=self:GroupSettings(context)
  p.badge:SetText(L(raid and "Editing: Raid" or "Editing: Party"))
  local partyOff=isPaladin() and not raid and self.db.blessingPartyExcluded==true
  p.enable:SetChecked(s.group==true and not partyOff); p.smart:SetChecked(s.smartGroup==true)
  if isPaladin() then p.enable.Text:SetText(L(raid and "Enable raid buffing" or "Enable party buffing")) end
  p.include:SetShown(not raid); p.coverage:SetShown(raid)
  if not raid then p.include:SetChecked(self:GroupColumnState(1,"Party")=="on") end
  if raid then
    local covered=0
    for i=1,8 do if self:GroupColumnState(i,"Raid")~="off" then covered=covered+1 end end
    p.coverage:SetText(L("Raid groups covered: %d of 8. Change them on the Groups page.",covered))
  end
  local blockers=self:PartyVersionBlockers(context)
  if #blockers==0 then
    p.status:SetText(L("These settings allow group versions. A group spell is still used only when enough players need it and it can be cast."))
  else
    p.status:SetText(L("Group versions are not used here yet. Still off: %s.",joinNames(blockers)))
  end
  local count=overrideCount(context)
  p.overrides:SetText(count>0 and L("%d buffs use their own threshold. Select a buff on the Groups page to review it.",count) or L("No buff has its own threshold. Select a buff on the Groups page to set one."))
  if raid then p.soloNote:SetText(L("These settings apply in a raid only."))
  elseif self:SoloVersionSupported() and self:SoloVersionMode()~="follow" then p.soloNote:SetText(L("Your Solo group spells choice overrides these Party settings when you are alone."))
  else p.soloNote:SetText(L("Solo follows these Party settings unless you choose otherwise under My buffs, Solo group spells.")) end
end

-- The My buffs > Solo popup: an explicit personal choice that never turns on buffing other players.
local MODES={{"follow","Follow Party settings","Default. Your Party group-spell settings decide, as in earlier versions."},
  {"group","Prefer group versions","Offer a learned group version even when only you need the buff. If it cannot be used, the single-target buff is offered instead."},
  {"single","Use single-target versions","Never switch to a group version while you are alone."}}

function B:OpenSoloVersionSettings()
  if A.Combat() or not self:SoloVersionSupported() then return end
  local f=self.options; local ui=self.soloUI
  if not f or not ui then self:Options(); f=self.options; ui=self.soloUI; if not f or not ui then return end end
  local T=self.OptionsTheme
  local p=f.soloVersionPanel
  if not p then
    p=CreateFrame("Frame","BuffTapSoloVersion",f,"BackdropTemplate"); f.soloVersionPanel=p
    p:SetSize(460,356); p:SetPoint("CENTER"); p:SetFrameStrata("DIALOG"); p:SetFrameLevel(f:GetFrameLevel()+60)
    p:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    p:SetBackdropColor(unpack(T.menu)); p:SetBackdropBorderColor(unpack(T.border)); p:EnableMouse(true); p:SetClampedToScreen(true)
    ui.label(p,"Solo group spells",18,-16,"GameFontNormalLarge",424)
    ui.label(p,"Choose the version of your selected personal buffs to offer while you are alone. This does not enable buffing other players.",18,-42,"GameFontDisableSmall",424)
    p.choices={}
    for i,mode in ipairs(MODES) do
      local y=-84-(i-1)*56
      local button=ui.flatButton(p,mode[2],18,y,424,function()
        if A.Combat() then return end
        B:SetSoloVersionMode(mode[1]~="follow" and mode[1] or nil); B:RefreshSoloVersionPopup()
      end)
      button:SetSize(424,26)
      p.choices[mode[1]]=button
      ui.label(p,mode[3],26,y-30,"GameFontDisableSmall",408)
    end
    p.status=ui.label(p,"",18,-252,"GameFontDisableSmall",424)
    p.edit=ui.button(p,"Edit Party settings...",18,-312,220,function()
      p:Hide(); B:OpenPartyGroupSpellSettings()
    end)
    ui.button(p,"Done",332,-312,110,function() p:Hide() end)
    p:SetScript("OnShow",function() B:RefreshSoloVersionPopup() end)
    if UISpecialFrames then table.insert(UISpecialFrames,"BuffTapSoloVersion") end
    p:Hide()
  end
  if f.activeSelector and f.activeSelector~=p then f.activeSelector:Hide() end
  f.activeSelector=p; p:SetShown(not p:IsShown())
end

function B:RefreshSoloVersionPopup()
  local f=self.options; local p=f and f.soloVersionPanel
  if not p or not p.choices then return end
  local mode=self:SoloVersionMode()
  for key,button in pairs(p.choices) do self.OptionsTheme.Navigation(button,key==mode) end
  p.edit:SetShown(mode=="follow"); p.edit:SetEnabled(not A.Combat())
  local text
  if mode=="follow" then
    local blockers=self:PartyVersionBlockers("Party"); local need=self:PartyVersionThreshold()
    if #blockers>0 then text=L("Following Party settings. Still off in Party: %s.",joinNames(blockers))
    elseif need>1 then text=L("Following Party settings. The Party threshold is %d+, so you get the single-target buff when alone.",need)
    else text=L("Following Party settings. They currently allow a group version when alone.") end
  elseif mode=="group" then text=L("Group versions are offered only for your selected buffs, once the group spell is learned and can be cast. Party and Raid settings are not changed.")
  else text=L("Group versions are not offered while you are alone. Party and Raid settings are not changed.") end
  if not self:IsPersonallySolo() then text=text.." "..L("You are not alone now, so this applies the next time you are.") end
  p.status:SetText(text)
end

-- Opens the Party group-spell popup in place (used by the Follow Party settings link).
function B:OpenPartyGroupSpellSettings(context)
  context=context=="Raid" and "Raid" or "Party"
  if A.Combat() then return end
  self:Options()
  local f=self.options
  if f.activeSelector then f.activeSelector:Hide() end
  if isPaladin() then f.blessingContext=context else f.groupContext=context end
  self:Options()
  local panel=self:GroupSpellPopup()
  if panel then f.activeSelector=panel; panel:Show() end
end
B.OpenPersonalGroupSpellSettings=B.OpenPartyGroupSpellSettings
