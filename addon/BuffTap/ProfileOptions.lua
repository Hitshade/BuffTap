-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
local _,B=...
local A=B.API
local function L(s,...) return B:Text(s,...) end
function B:BuildProfileOptions(p,h)
  local f=self.options; local label,button,check,selector=h.label,h.button,h.check,h.selector
  f.profiles=p
  local T=B.OptionsTheme
  -- Four sections with matching 14 px insets: active, create, copy, manage.
  T.Card(p,12,-76,692,98); T.Card(p,12,-186,692,98)
  p.copyCard=T.Card(p,12,-296,692,170); p.manageCard=T.Card(p,12,-478,692,74)
  label(p,"Profiles",18,-16,"GameFontNormalLarge")
  label(p,"Share bindings, appearance, sounds and general preferences across your characters.",18,-44,"GameFontDisableSmall",680)
  T.SectionTitle(label(p,"Active profile",26,-90,T.fonts.Section))
  local function names(exclude,unused)
    local out={}; for _,name in ipairs(B:ProfileNames()) do
      if (not exclude or name~=B.profileDB:GetCurrentProfile()) and (not unused or B:ProfileUsers(name)==0) then out[#out+1]={key=name,name=B:ProfileLabel(name)} end
    end; return out
  end
  p.active=selector(p,"",26,-108,420,function() return names() end,function(name)
    p.confirm:Hide(); p.renameDialog:Hide(); B:SelectSettingsProfile(name)
  end,"scroll")
  p.users=label(p,"",26,-146,"GameFontDisableSmall",660)
  T.SectionTitle(label(p,"Create a new profile",26,-200,T.fonts.Section))
  p.name=CreateFrame("EditBox",nil,p,"InputBoxTemplate"); p.name:SetSize(266,26); p.name:SetPoint("TOPLEFT",32,-218); p.name:SetAutoFocus(false); p.name:SetMaxLetters(50); p.name:SetTextInsets(6,6,0,0); T.EditFocus(p.name)
  p.name:SetScript("OnEscapePressed",function(e) e:ClearFocus() end)
  p.name:SetScript("OnEnterPressed",function(e) e:ClearFocus(); local click=p.create:GetScript("OnClick"); if click then click(p.create) end end)
  local function outcome(ok)
    p.pending=nil; p.confirm:Hide()
    p.message:SetText(L(ok and "Profile updated." or "Unable to change profile. Check the name and selection.")); if ok then p.name:SetText(""); p.renameDialog:Hide() end
    B:Options()
  end
  p.create=button(p,L("Create & switch"),312,-218,134,function()
    local name=p.name:GetText()
    if p.copyCurrent:GetChecked() then outcome(B:CreateSettingsProfile(name,true)); return end
    p.confirmText:SetText(L("Create a profile with default shared preferences and switch to it? Your current profile is kept unchanged."))
    p.pending=function() outcome(B:CreateSettingsProfile(name,false)) end; p.confirm:Show()
  end)
  T.Variant(p.create,"primary")
  p.copyCurrent=check(p,L("Start with current settings"),462,-219,function() p.pending=nil; p.confirm:Hide(); B:Options() end); p.copyCurrent:SetChecked(true)
  p.createHint=label(p,"",26,-256,"GameFontDisableSmall",660)
  T.SectionTitle(label(p,"Copy from profile",26,-310,T.fonts.Section))
  p.source=selector(p,L("Choose profile"),26,-328,420,function() return names(true) end,function(name)
    p.sourceName=name; p.classSource=nil; p.includeClass:SetChecked(false); p.confirm:Hide()
  end,"scroll")
  p.copy=button(p,L("Copy into current"),458,-328,232,function()
    local source=p.sourceName; local character=p.includeClass:GetChecked() and p.classSource or nil
    if not source or (p.includeClass:GetChecked() and not character) then outcome(false); return end
    p.confirmText:SetText(L("Replace the active profile's shared preferences? Characters using it will receive these changes.")..(character and "\n"..L("Also replace this character's buff and class settings.") or ""))
    p.pending=function() outcome(B:CopySettingsProfile(source,character)) end; p.confirm:Show()
  end)
  p.includeClass=check(p,L("Also copy buff and class settings"),26,-366,function(c)
    p.pending=nil; p.confirm:Hide()
    if c:GetChecked() then p.classSource=p.classSource or B:ClassCopySources(p.sourceName)[1] end
    B:Options()
  end)
  p.character=selector(p,L("Choose same-class character"),26,-398,420,function()
    local list={}; for _,name in ipairs(B:ClassCopySources(p.sourceName)) do list[#list+1]={key=name,name=name} end; return list
  end,function(name) p.classSource=name; p.pending=nil; p.confirm:Hide() end,"scroll")
  p.classHint=label(p,"Buff and class settings, including party and raid plans, stay on this character. Optional copying requires a same-class source.",26,-436,"GameFontDisableSmall",660)
  p.renameDialog=CreateFrame("Frame","BuffTapRenameProfile",p,"BackdropTemplate")
  local rename=p.renameDialog; rename:SetSize(692,126); rename:SetPoint("TOPLEFT",12,-186); rename:SetFrameLevel(p:GetFrameLevel()+20); rename:EnableMouse(true)
  rename:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
  T.Surface(rename,"menu")
  label(rename,"Rename active profile",12,-10,"GameFontNormalLarge")
  p.renameName=CreateFrame("EditBox",nil,rename,"InputBoxTemplate"); p.renameName:SetSize(410,26); p.renameName:SetPoint("TOPLEFT",16,-42); p.renameName:SetAutoFocus(false); p.renameName:SetMaxLetters(50); p.renameName:SetTextInsets(6,6,0,0); T.EditFocus(p.renameName)
  p.renameName:SetScript("OnEscapePressed",function(e) e:ClearFocus(); rename:Hide() end)
  p.renameName:SetScript("OnEnterPressed",function(e) e:ClearFocus(); local click=p.renameSave:GetScript("OnClick"); if click then click(p.renameSave) end end)
  label(rename,"Changes only the name. All settings are preserved.",12,-88,"GameFontDisableSmall",420)
  p.renameSave=button(rename,L("Save name"),448,-40,220,function() outcome(B:RenameSettingsProfile(p.renameName:GetText())) end)
  button(rename,L("Cancel"),448,-82,220,function() rename:Hide() end)
  rename:Hide(); if UISpecialFrames then table.insert(UISpecialFrames,"BuffTapRenameProfile") end
  p.rename=button(p,L("Rename..."),458,-108,232,function()
    p.pending=nil; p.confirm:Hide(); p.renameName:SetText(B.profileDB:GetCurrentProfile()); rename:Show(); p.renameName:SetFocus(); p.renameName:HighlightText()
  end)
  p.manageTitle=label(p,"Manage profiles",26,-492,T.fonts.Section); T.SectionTitle(p.manageTitle)
  p.reset=button(p,L("Reset profile"),26,-512,150,function()
    p.confirmText:SetText(L("Reset this profile's shared preferences? Buff and class settings will stay unchanged."))
    p.pending=function() outcome(B:ResetSettingsProfile()) end; p.confirm:Show()
  end)
  T.Variant(p.reset,"danger")
  p.deletePick=selector(p,L("Choose profile to delete"),190,-512,256,function() return names(true) end,function(name) p.deleteName=name; p.confirm:Hide() end,"scroll")
  p.delete=button(p,L("Delete profile"),458,-512,232,function()
    local name=p.deleteName; local users=B:ProfileUsers(name)
    -- The active profile is never offered. Profiles other characters use get a stronger warning.
    if users>0 then p.confirmText:SetText(L("Delete %s? %d other character(s) use it and will go back to their own character settings at their next login. This cannot be undone.",name or "",users))
    else p.confirmText:SetText(L("Delete %s? This cannot be undone.",name or "")) end
    p.pending=function() outcome(B:DeleteSettingsProfile(name)); p.deleteName=nil end; p.confirm:Show()
  end)
  T.Variant(p.delete,"danger")
  -- Share settings: export and import as text, between characters, accounts or friends.
  p.shareCard=T.Card(p,12,-566,692,80)
  p.shareTitle=label(p,"Share settings",28,-580,T.fonts.Section); T.SectionTitle(p.shareTitle)
  p.exportButton=button(p,L("Export settings"),28,-600,160,function() B:ShowSettingsTransfer("export") end)
  p.importButton=button(p,L("Import settings"),198,-600,160,function() B:ShowSettingsTransfer("import") end)
  p.shareHint=label(p,"Copy your settings as text to another account or a friend.",374,-606,"GameFontDisableSmall",318)
  p.confirm=CreateFrame("Frame",nil,p,"BackdropTemplate"); p.confirm:SetSize(692,80); p.confirm:SetPoint("TOPLEFT",12,-564)
  p.confirm:SetFrameLevel(p:GetFrameLevel()+15); p.confirm:EnableMouse(true)
  p.confirm:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
  T.Surface(p.confirm,"menu")
  p.confirmText=label(p.confirm,"",12,-8,"GameFontHighlightSmall",660)
  p.accept=button(p.confirm,L("Confirm"),458,-44,112,function() local pending=p.pending; p.pending=nil; p.confirm:Hide(); if pending and not A.Combat() then pending() end end)
  button(p.confirm,L("Cancel"),578,-44,112,function() p.pending=nil; p.confirm:Hide() end)
  p.confirm:Hide(); p.message=label(p,"",26,-656,"GameFontHighlightSmall",660)
  p:HookScript("OnHide",function() p.pending=nil; p.confirm:Hide(); p.renameDialog:Hide() end)
end
function B:UpdateProfileOptions()
  local p=self.options.profiles; if not p then return end
  local current=self.profileDB:GetCurrentProfile(); p.active:SetText(self:ProfileLabel(current))
  p.createHint:SetText(L(p.copyCurrent:GetChecked() and "Copies shared preferences into a new profile and switches to it. The original is kept." or "Starts with default shared preferences and switches to the new profile. The original is kept."))
  p.users:SetText(L("Changes save immediately. %d character(s) use this profile. Copying leaves the source unchanged.",self:ProfileUsers(current)))
  if p.sourceName==current or not self.profileDB.sv.profiles[p.sourceName] then p.sourceName=nil; p.includeClass:SetChecked(false); p.classSource=nil end
  p.source:SetText(p.sourceName and self:ProfileLabel(p.sourceName) or L("Choose profile")); p.copy:SetEnabled(p.sourceName~=nil)
  p.source:SetEnabled(#self:ProfileNames()>1)
  local choices=p.sourceName and self:ClassCopySources(p.sourceName) or {}
  p.includeClass:SetShown(#choices>0)
  if #choices==0 then p.includeClass:SetChecked(false); p.classSource=nil end
  local valid=false; for _,name in ipairs(choices) do if name==p.classSource then valid=true end end
  if not valid then p.classSource=choices[1] end
  p.character:SetText(p.classSource or L("Choose same-class character")); p.character:SetShown(#choices>0 and p.includeClass:GetChecked()==true)
  if not self.profileDB.sv.profiles[p.deleteName] or p.deleteName==current then p.deleteName=nil end
  p.deletePick:SetText(p.deleteName and self:ProfileLabel(p.deleteName) or L("Choose profile to delete")); p.delete:SetEnabled(p.deleteName~=nil)
  p.deletePick:SetEnabled(#self:ProfileNames()>1)
  -- Collapse the copy card when the optional same-class rows are hidden, and move Manage profiles up with it.
  local rows=(p.includeClass:IsShown() and 1 or 0)+(p.character:IsShown() and 1 or 0)
  local hintY=-366-rows*35
  local function at(object,x,y) object:ClearAllPoints(); object:SetPoint("TOPLEFT",x,y) end
  at(p.classHint,28,hintY); p.copyCard:SetHeight(-hintY-296+30)
  local top=hintY-30-12
  at(p.manageCard,12,top); at(p.manageTitle,28,top-14); at(p.reset,28,top-34); at(p.deletePick,190,top-34); at(p.delete,458,top-34)
  at(p.shareCard,12,top-86); at(p.shareTitle,28,top-100); at(p.exportButton,28,top-120); at(p.importButton,198,top-120); at(p.shareHint,374,top-126)
  at(p.confirm,12,top-86); at(p.message,28,top-178)
end
