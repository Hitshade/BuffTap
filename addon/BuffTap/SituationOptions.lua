-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
local _,B=...
local A=B.API
local names={solo="Solo",party="Party",raid="Raid"}

function B:BuildContextControls(parent,category,ui)
  self.contextControls=self.contextControls or {}
  local group={buttons={},category=category}; self.contextControls[category]=group
  for i,context in ipairs({"solo","party","raid"}) do
    local selected=context
    local button=ui.flatButton(parent,names[context],12+(i-1)*102,-8,90,function()
      if A.Combat() then return end
      -- Discard unfinished input before a context change; never save it into another setup.
      local f=B.options
      for _,row in ipairs(f.buffRows or {}) do if row.order and row.order.ClearFocus then row.order:ClearFocus() end end
      if f.activeSelector then f.activeSelector:Hide() end
      for _,map in ipairs({f.weaponPickers or {},f.coatingPickers or {}}) do for _,pick in pairs(map) do pick.menu:Hide() end end
      if B.itemPicker then B.itemPicker:Hide() end
      B.editContexts=B.editContexts or {}; B.editContexts[category]=selected
      if category=="buffs" then B.buffsHelpersView=nil end -- back from Class helpers to the buff list
      B:Options()
    end)
    button:SetSize(90,26); group.buttons[context]=button
    button.searchCoverageId=category..".context"
    ui.addHelp(button,names[context],context=="solo" and "Solo is the baseline. Party and Raid follow these preferences until you change individual choices in those setups." or (context=="party" and "Applied automatically when you join a party. Unchanged preferences follow Solo." or "Applied automatically while you are in a raid. Unchanged preferences follow Solo."))
  end
  group.active=ui.label(parent,"",298,-15,"GameFontDisableSmall",220); group.active:Hide() -- the window header already shows the active setup
  -- Shown only when Party or Raid has its own changes: a small link at the end of the status sentence
  -- ("Party has its own changes. Reset to Solo") that drops them so the tab follows Solo again.
  group.reset=CreateFrame("Button",nil,parent); group.reset:SetSize(110,16)
  group.reset.text=group.reset:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); group.reset.text:SetPoint("LEFT",0,0)
  group.reset:SetFontString(group.reset.text); group.reset:SetText(B:Text("Reset to Solo"))
  local function paintReset(hover) local a=B.OptionsTheme and B.OptionsTheme.accent or {1,1,1}; local k=hover and 1 or .85; local t=group.reset.text; if t and t.SetTextColor then t:SetTextColor(a[1]*k,a[2]*k,a[3]*k) end end
  group.reset:SetScript("OnClick",function()
    if A.Combat() then return end
    B:CustomizeSituation(B:EditorContext(category),category,false)
    -- Once no older Party or Raid changes remain, the tabs disappear: go back to the one set of choices.
    if not B:SituationLegacy(category) then B.editContexts=B.editContexts or {}; B.editContexts[category]="solo" end
    B:Options()
  end)
  group.reset.searchCoverageId=category..".solo"
  ui.addHelp(group.reset,"Reset to Solo","Drops the changes made on this tab for this page. The tab then follows your Solo settings again. Other pages are not changed.")
  group.reset:HookScript("OnEnter",function() paintReset(true) end); group.reset:HookScript("OnLeave",function() paintReset(false) end)
  group.paintReset=paintReset
  group.status=ui.label(parent,"",18,-40,"GameFontDisableSmall",680)
  -- Dual spec: one switch per character, shared by every page. Shown for every character so Spec 2 can be prepared early.
  if ui.check then
    group.specCheck=ui.check(parent,"Different settings per spec",12,-36,function(c)
      if A.Combat() or not B:SetSpecEnabled(c:GetChecked()==true) then c:SetChecked(B:SpecEnabled()) return end
      B:Options()
    end)
    -- The Class helpers pane keeps a card behind this row; mark the controls as already placed so the card inset leaves them alone.
    group.specCheck.visualInsetX=18
    -- Long translations must not run into the status text that starts at x 232.
    if group.specCheck.Text and type(group.specCheck.Text.SetWidth)=="function" then group.specCheck.Text:SetWidth(184); group.specCheck.Text:SetWordWrap(false) end
    ui.addHelp(group.specCheck,"Different settings per spec","Keep separate choices for your two specs. Buff choices and priorities, weapon buffs, consumables, and weapon and consumable timers follow your active spec. Buff refresh timers are shared. You can prepare Spec 2 before learning dual spec.")
    group.specLabel=ui.label(parent,"Editing",438,-43,"GameFontDisableSmall",96); group.specLabel:SetJustifyH("RIGHT")
    group.specButtons={}
    for i=1,2 do
      local spec=i
      local button=ui.flatButton(parent,B:Text("Spec %d",i),540+(i-1)*82,-38,78,function()
        if A.Combat() then return end
        -- Discard unfinished input before the spec changes; never save it into the other spec.
        local f=B.options
        for _,row in ipairs(f.buffRows or {}) do if row.order and row.order.ClearFocus then row.order:ClearFocus() end end
        if f.activeSelector then f.activeSelector:Hide() end
        for _,map in ipairs({f.weaponPickers or {},f.coatingPickers or {}}) do for _,pick in pairs(map) do pick.menu:Hide() end end
        if B.itemPicker then B.itemPicker:Hide() end
        B:SetEditSpec(spec)
      end)
      button:SetSize(78,22); group.specButtons[i]=button
      button.visualInsetX=540+(i-1)*82
      -- Green dot: the spec you are in now.
      button.activeDot=button:CreateTexture(nil,"OVERLAY"); button.activeDot:SetSize(7,7); button.activeDot:SetPoint("RIGHT",-8,0)
      button.activeDot:SetColorTexture(.35,.85,.45,1); button.activeDot:Hide()
      button.searchCoverageId=category..".spec"
      ui.addHelp(button,B:Text("Spec %d",i),"Choose which spec you are editing. The green dot marks the spec you are in now.")
    end
  end
  if category=="weapons" or category=="consumables" then
    group.setupRow=CreateFrame("Frame",nil,parent); group.setupRow:SetSize(692,26); group.setupRow:Show()
    group.setupRow:SetPoint("TOPLEFT",group.specCheck,"BOTTOMLEFT",0,-8)
    group.setupButtons={}
    local prefix=category=="weapons" and "weap" or "cons"
    local coverageId=category=="weapons" and "weap.location" or "cons.setup"
    local setupTabs={
      {key="everywhere",label="Solo",x=0,w=70,help="Baseline choices used while solo. Group, Dungeons and raids, and Raids only follow these choices until you customize them."},
      {key="groups",label="Group",x=76,w=82,help="Applied automatically in any party or raid. Unchanged setups follow Solo."},
      {key="instances",label="Dungeons and raids",x=164,w=178,help="Applied automatically inside dungeons and raid instances. Takes priority over Group."},
      {key="raids",label="Raids only",x=348,w=144,help="Applied automatically while in a raid group. Takes priority over Dungeons and raids and Group."},
    }
    for _,tab in ipairs(setupTabs) do
      local scopeKey=tab.key
      local btn=ui.flatButton(group.setupRow,tab.label,tab.x,0,tab.w,function()
        if A.Combat() then return end
        local f=B.options
        if f.activeSelector then f.activeSelector:Hide() end
        for _,map in ipairs({f.weaponPickers or {},f.coatingPickers or {}}) do for _,pick in pairs(map) do pick.menu:Hide() end end
        if B.itemPicker then B.itemPicker:Hide() end
        B.itemEditScopes=B.itemEditScopes or {}; B.itemEditScopes[category]=scopeKey; B:Options()
      end)
      btn:SetSize(tab.w,26); btn.navStyle="segment"; btn:Show()
      local text=btn.GetFontString and btn:GetFontString()
      if text then text:ClearAllPoints(); text:SetPoint("LEFT",6,0); text:SetPoint("RIGHT",-6,0); text:SetJustifyH("CENTER"); text:SetWordWrap(false) end
      btn.searchCoverageId=coverageId
      ui.addHelp(btn,tab.label,tab.help)
      group.setupButtons[scopeKey]=btn
    end
    group.setup=group.setupButtons.everywhere
    B.options[category.."Setup"]=group.setupRow
    group.setupReset=ui.button(group.setupRow,"Follow broader setups",500,0,192,function() B:ResetItemSetup(category) end)
    B.options[category.."SetupReset"]=group.setupReset
    group.setupReset.searchCoverageId=prefix..".setup-reset"
    ui.addHelp(group.setupReset,"Follow broader setups","Remove this setup's changes for the selected spec and follow broader choices again. Other setups are kept.")
  end
  if category=="buffs" then
    -- Class helpers sit beside Solo / Party / Raid but are not a setup: pet, Healthstone, Soulstone, Oath and tracking apply everywhere.
    group.helpers=ui.flatButton(parent,"Class helpers",318,-8,152,function()
      if A.Combat() then return end
      local f=B.options
      if f then
        if f.activeSelector then f.activeSelector:Hide() end
        for _,row in ipairs(f.buffRows or {}) do if row.order and row.order.ClearFocus then row.order:ClearFocus() end end
      end
      B.buffsHelpersView=true; B:Options()
    end)
    local class=A.Class("player")
    if class=="DRUID" or class=="MAGE" or class=="PRIEST" or class=="PALADIN" then
      B.soloUI=ui
      group.groupSpell=ui.button(parent,"Solo group spells...",470,-8,234,function()
        B:OpenSoloVersionSettings()
      end)
      group.groupSpell.searchCoverageId="buffs.solo-version"
      ui.addHelp(group.groupSpell,"Solo group spells","Choose whether your selected personal buffs use the group version or the single-target version while you are alone. This does not enable buffing other players.")
      -- Party and Raid: reach the group spell settings from here (Groups page popup) and keep the reset beside it.
      group.groupLink=ui.button(parent,"Group spells...",470,-8,115,function()
        local ctx=B:EditorContext("buffs")
        B:OpenPartyGroupSpellSettings(ctx=="raid" and "Raid" or "Party")
      end)
      group.groupLink.searchCoverageId="groups.threshold"
      ui.addHelp(group.groupLink,"Group spells","Opens the Group spells settings for this setup: when a group spell replaces several single buffs. Your own choice while alone is on the Solo tab.")
    end
    group.helpers:SetSize(152,26)
    -- A plain pill like Solo, Party and Raid: no icon, text centred.
    local text=group.helpers.GetFontString and group.helpers:GetFontString()
    if text then text:ClearAllPoints(); text:SetPoint("LEFT",10,0); text:SetPoint("RIGHT",-10,0); text:SetJustifyH("CENTER") end
    -- The rule sits midway between Raid and the tab.
    group.helpersRule=group.helpers:CreateTexture(nil,"ARTWORK"); group.helpersRule:SetColorTexture(.30,.33,.40,1)
    group.helpersRule:SetSize(1,22); group.helpersRule:SetPoint("RIGHT",group.helpers,"LEFT",-21,0)
    ui.addHelp(group.helpers,"Class helpers","Settings for your class and for tracking. They apply in every setup, so Solo, Party and Raid never change them.")
  end
end

-- The tab's name says what is inside for this class.
function B:ClassHelpersLabel()
  local class=self.ReadinessClass and self:ReadinessClass()
  if class=="WARLOCK" or class=="PALADIN" or class=="MAGE" then return "Class helpers" end
  if class=="HUNTER" then return "Pet and tracking" end
  return "Tracking"
end

-- A class with no supported aura buffs opens My buffs directly on its Tracking controls.
function B:MyBuffsCompact()
  return self.HasPersonalReminderBuffs~=nil and not self:HasPersonalReminderBuffs()
end

function B:ClassHelpersSummary()
  local class=self.ReadinessClass and self:ReadinessClass()
  if self:MyBuffsCompact() then return "This class has no aura buffs to remind. Tracking is below." end
  if class=="WARLOCK" then return "Pet, Healthstone, Soulstone and tracking. These apply in every setup." end
  if class=="PALADIN" then return "Oath and tracking. These apply in every setup." end
  if class=="HUNTER" then return "Pet and tracking. These apply in every setup." end
  if class=="MAGE" then return "Mana gem creation and tracking." end
  return "Tracking reminders. These apply in every setup."
end

-- Swaps My buffs between the buff list and the Class helpers pane.
function B:ApplyClassHelpersView()
  local f=self.options; if not f or not f.helpersPane then return end
  local view=self.buffsHelpersView==true
  f.helpersPane:SetShown(view)
  if f.buffContent then f.buffContent:SetShown(not view) end
  local header=f.pageHeaders and f.pageHeaders[1]
  if header and header.description then
    if header.baseDescription==nil then header.baseDescription=header.description:GetText() or "" end
    header.description:SetText(view and self:Text(self:ClassHelpersSummary()) or header.baseDescription)
  end
  local hp=self.helperWindow
  if not view and hp then
    if hp.soulMenu then hp.soulMenu:Hide() end
    if hp.demonMenu then hp.demonMenu:Hide() end
  end
end

function B:UpdateContextControls()
  for category,group in pairs(self.contextControls or {}) do
    local legacy=self:SituationLegacy(category) or self:EditorContext(category)~="solo"
    local context=self:EditorContext(category)
    local compact=category=="buffs" and self:MyBuffsCompact()
    if compact then self.buffsHelpersView=true end
    local helpers=category=="buffs" and group.helpers~=nil and self.buffsHelpersView==true
    for key,button in pairs(group.buttons) do B.OptionsTheme.Navigation(button,key==context and not helpers) end
    if group.helpers then
      group.helpers:SetText(self:Text(self:ClassHelpersLabel()))
      B.OptionsTheme.Navigation(group.helpers,helpers)
    end
    local custom=self:SituationValues(context,category)
    group.active:SetText(self:SituationBadge())
    if group.groupSpell then group.groupSpell:SetShown(context=="solo" and not helpers and not compact) end
    if group.groupLink then group.groupLink:SetShown(context~="solo" and not helpers and not compact) end
    group.reset:SetShown(context~="solo" and custom and not helpers and true or false); group.reset:SetEnabled(not A.Combat())
    if group.groupLink then group.groupLink:SetWidth(234) end
    group.status:Show()
    if compact then
      -- Nothing to switch between: no Solo / Party / Raid, no tab strip. The Tracking controls fill the page.
      for _,button in pairs(group.buttons) do button:Hide() end
      group.helpers:Hide(); group.active:Hide(); group.reset:Hide(); group.status:SetText("")
    elseif category=="buffs" then
      for _,button in pairs(group.buttons) do button:Show() end
      if group.helpers then group.helpers:Show() end
    end
    -- Without older Party or Raid changes there is nothing to switch between: My buffs keeps a two-tab strip
    -- (Buffs / Class helpers); Weapons and Consumables have no tab strip at all.
    if not compact then
      group.buttons.party:SetShown(legacy); group.buttons.raid:SetShown(legacy)
      group.buttons.solo:SetText(self:Text(legacy and "Solo" or "Buffs"))
      group.buttons.solo:SetShown(legacy or category=="buffs")
      if group.helpers then
        group.helpers:ClearAllPoints(); group.helpers:SetPoint("TOPLEFT",legacy and 318 or 114,-8)
        if group.helpersRule then group.helpersRule:SetShown(legacy) end
      end
      -- The tab row hangs off the banner's own edge, so it is flush with the banner and the cards whatever the page offset.
      local page=self.options and self.options.pages[category=="buffs" and 1 or category=="weapons" and 7 or 5]
      local banner=page and page.bannerCard
      if banner then
        local solo,party,raid=group.buttons.solo,group.buttons.party,group.buttons.raid
        solo:ClearAllPoints(); solo:SetPoint("TOPLEFT",banner,"BOTTOMLEFT",0,-12)
        party:ClearAllPoints(); party:SetPoint("TOPLEFT",solo,"TOPRIGHT",12,0)
        raid:ClearAllPoints(); raid:SetPoint("TOPLEFT",party,"TOPRIGHT",12,0)
        if group.helpers then group.helpers:ClearAllPoints(); group.helpers:SetPoint("TOPLEFT",legacy and raid or solo,"TOPRIGHT",12,0) end
      end
    end
    -- The spec bar also lets single-spec characters prepare Spec 2; never on Class helpers.
    local showBar=group.specCheck~=nil and not compact and not helpers and self:SpecApplies(category)
    local specOn=showBar and self:SpecEnabled()
    -- Weapons and Consumables without a tab strip: the spec row and the page body move up into its place.
    local lift=(not legacy and category~="buffs") and 28 or 0
    if group.specCheck then
      if group.liftApplied~=lift then
        group.liftApplied=lift
        -- Consumables: in line with the switch in the pill below; elsewhere flush with the banner.
        local page=self.options and self.options.pages[category=="buffs" and 1 or category=="weapons" and 7 or 5]
        group.specCheck:ClearAllPoints()
        if page and page.bannerCard then group.specCheck:SetPoint("TOPLEFT",page.bannerCard,"BOTTOMLEFT",category=="buffs" and 1 or 6,-40+lift) else group.specCheck:SetPoint("TOPLEFT",12,-36+lift) end
        group.specLabel:ClearAllPoints(); group.specLabel:SetPoint("TOPLEFT",438,-43+lift)
        for i,button in ipairs(group.specButtons) do button:ClearAllPoints(); button:SetPoint("TOPLEFT",540+(i-1)*82,-38+lift) end
      end
      if group.specCheck.Text and type(group.specCheck.Text.SetWidth)=="function" then group.specCheck.Text:SetWidth((specOn or legacy) and 184 or 420) end
      group.specCheck:SetShown(showBar==true); group.specCheck:SetChecked(specOn==true)
      group.specLabel:SetShown(specOn==true)
      for i,button in ipairs(group.specButtons) do
        button:SetShown(specOn==true)
        B.OptionsTheme.Navigation(button,specOn==true and self:EditSpec()==i)
        button.activeDot:SetShown(specOn==true and self:SpecGroup()==i)
      end
      local parentFrame=group.status:GetParent()
      group.status:ClearAllPoints(); group.status:SetPoint("TOPLEFT",parentFrame,"TOPLEFT",showBar and 232 or 18,-40+lift)
      group.status:SetWidth(specOn and 200 or (showBar and 468 or 680)); group.status:SetWordWrap(false)
    end
    -- Weapons and Consumables start right under the status row, so they step down to make room for the bar.
    local f=self.options
    local body=f and (category=="weapons" and f.weaponContent or category=="consumables" and f.consumableBody)
    if body then
      body:ClearAllPoints(); body:SetPoint("TOPLEFT",0,(showBar and -20 or (category=="consumables" and 4 or 0))+lift-(group.setupRow and 36 or 0)); body:SetPoint("BOTTOMRIGHT",0,0)
    end
    if group.setupRow then
      local page=self.options and self.options.pages[category=="weapons" and 7 or 5]
      group.setupRow:ClearAllPoints()
      group.setupRow:SetPoint("TOPLEFT",group.specCheck,"BOTTOMLEFT",(page and page.bannerCard) and -6 or 0,-8)
      local scope=self:ItemEditScope(category)
      for key,btn in pairs(group.setupButtons or {}) do
        B.OptionsTheme.Navigation(btn,key==scope)
      end
      group.setupReset:SetShown(scope~="everywhere")
      group.setupReset:SetEnabled(scope~="everywhere" and self:ItemSetupCustomized(category) and not A.Combat())
    end
    if specOn then group.status:SetText(self:Text("Editing Spec %d; active Spec %d.",self:EditSpec(),self:SpecGroup()))
    elseif compact then elseif helpers then group.status:SetText("") elseif not legacy then group.status:SetText("") else group.status:SetText(self:Text(context=="solo" and "Party or Raid still has its own older choices. Open them to review or reset." or custom and (context=="party" and "Party has its own changes." or "Raid has its own changes.") or (context=="party" and "Following Solo. Change anything here to give Party its own." or "Following Solo. Change anything here to give Raid its own."))) end
    -- The reset link reads as the end of the status sentence.
    if group.reset:IsShown() then
      local w=group.status.GetStringWidth and group.status:GetStringWidth() or 0
      if type(w)~="number" then w=0 end
      group.reset:ClearAllPoints(); group.reset:SetPoint("LEFT",group.status,"LEFT",math.min(w,380)+8,0)
      if group.paintReset then group.paintReset(false) end
    end
  end
  self:ApplyClassHelpersView()
end
