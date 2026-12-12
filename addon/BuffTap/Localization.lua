-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
-- See LICENSE-MPL-2.0.txt.
local _,B=...
B.Locales={}
local locale="enUS"
if type(GetLocale)=="function" then
  local ok,value=pcall(GetLocale)
  if ok and type(value)=="string" then locale=value end
end
local rawLocale=locale
if locale=="esMX" then locale="esES"
elseif locale=="ptPT" then locale="ptBR"
elseif locale=="enGB" then locale="enUS" end
B.rawClientLocale=rawLocale
B.clientLocale=locale
-- Resolve before locale-file guards and file-load labels. Switching requires reload.
local saved=type(BuffTapProfiles)=="table" and BuffTapProfiles.global
B.languageOverride=type(saved)=="table" and saved.languageOverride=="enUS" and "enUS" or "auto"
B.locale=B.languageOverride=="enUS" and "enUS" or locale
function B:LanguagePreference()
  local global=self.profileDB and self.profileDB.global
  return global and global.languageOverride=="enUS" and "enUS" or "auto"
end
function B:SetLanguagePreference(value)
  if value~="auto" and value~="enUS" then return false end
  if not self.profileDB then return false end
  self.profileDB.global.languageOverride=value=="enUS" and "enUS" or nil
  return true
end
-- Lookup occurs only when displaying text; IDs, settings and engine states stay unchanged.
function B:Text(key,...)
  if type(key)~="string" then return key end
  local messages=self.Locales[self.locale]
  local text=messages and messages[key] or key
  if select("#",...)==0 then return text end
  local ok,value=pcall(string.format,text,...)
  if ok then return value end
  ok,value=pcall(string.format,key,...)
  return ok and value or key
end

-- The chat choice is account-wide and applies immediately. Forever's online
-- language preference is separate from GetLocale, so use an explicit default.
function B:ChatLanguagePreference()
  local global=self.profileDB and self.profileDB.global
  return global and global.chatLanguage=="addon" and "addon" or "enUS"
end

function B:SetChatLanguagePreference(value)
  if (value~="enUS" and value~="addon") or not self.profileDB or self.API.Combat() then return false end
  self.profileDB.global.chatLanguage=value=="addon" and "addon" or nil
  return true
end

function B:ChatInEnglish()
  return self:ChatLanguagePreference()=="enUS" or self.locale=="enUS"
end

function B:ChatText(key)
  if self:ChatInEnglish() then return key end
  return self:Text(key)
end

function B:ChatSpellName(spellID,clientName)
  local A=self.API
  if not self:ChatInEnglish() or self.clientLocale=="enUS" then return clientName end
  if not A.Number(spellID) then return end
  for _,def in ipairs(self.Buffs or {}) do
    for _,id in ipairs(def.ranks or {}) do
      if id==spellID then return def.name end
    end
  end
end
