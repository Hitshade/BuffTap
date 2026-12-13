-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
-- See LICENSE-MPL-2.0.txt.
local _,B=...
B.Locales={}
B.LocaleLoaders={}
local SUPPORTED_LANGUAGES={
  enUS="English",deDE="Deutsch",esES="Español",frFR="Français",itIT="Italiano",
  ptBR="Português",ruRU="Русский",zhCN="zhCN",zhTW="zhTW",koKR="koKR",
}
local LANGUAGE_ORDER={"enUS","deDE","esES","frFR","itIT","ptBR","ruRU","zhCN","zhTW","koKR"}
local LANGUAGE_ALIASES={
  auto="auto",automatic="auto",default="auto",
  enus="enUS",engb="enUS",en="enUS",english="enUS",
  dede="deDE",de="deDE",german="deDE",deutsch="deDE",
  eses="esES",esmx="esES",es="esES",spanish="esES",espanol="esES",
  frfr="frFR",fr="frFR",french="frFR",francais="frFR",
  itit="itIT",it="itIT",italian="itIT",italiano="itIT",
  ptbr="ptBR",ptpt="ptBR",pt="ptBR",portuguese="ptBR",portugues="ptBR",
  ruru="ruRU",ru="ruRU",russian="ruRU",
  zhcn="zhCN",zh="zhCN",sc="zhCN",simplified="zhCN",chinese="zhCN",
  zhtw="zhTW",tc="zhTW",traditional="zhTW",
  kokr="koKR",ko="koKR",kr="koKR",korean="koKR",
}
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
local savedPref=type(saved)=="table" and saved.languageOverride
B.languageOverride=SUPPORTED_LANGUAGES[savedPref] and savedPref or "auto"
B.locale=B.languageOverride~="auto" and B.languageOverride or locale
function B:LanguagePreference()
  local global=self.profileDB and self.profileDB.global
  local pref=global and global.languageOverride
  return SUPPORTED_LANGUAGES[pref] and pref or "auto"
end
-- A CJK language whose font this client cannot load is refused: it would render as empty boxes.
function B:LanguageFontAvailable(code)
  local T=self.OptionsTheme
  if not (T and T.LocaleFontAvailable) then return true end
  return T.LocaleFontAvailable(code)~=false
end
function B:SetLanguagePreference(value)
  if value~="auto" and not SUPPORTED_LANGUAGES[value] then return false end
  if not self.profileDB then return false end
  if value~="auto" and not self:LanguageFontAvailable(value) then return false,"font unavailable" end
  self.profileDB.global.languageOverride=value~="auto" and value or nil
  return true
end
function B:ResolveLanguageInput(input)
  if type(input)~="string" then return nil end
  local normalized=input:lower():gsub("[%s%-%_]+","")
  return LANGUAGE_ALIASES[normalized]
end
function B:LanguageLabel(code)
  if code=="auto" or not SUPPORTED_LANGUAGES[code] then return self:Text("Automatic (game language)") end
  if code=="zhCN" then return (self.locale=="zhCN" or self.clientLocale=="zhCN") and "简体中文 (Chinese)" or "Chinese (Simplified)" end
  if code=="zhTW" then return (self.locale=="zhTW" or self.clientLocale=="zhTW") and "繁體中文 (Chinese)" or "Chinese (Traditional)" end
  if code=="koKR" then return (self.locale=="koKR" or self.clientLocale=="koKR") and "한국어 (Korean)" or "Korean" end
  return SUPPORTED_LANGUAGES[code]
end
local function choiceLabel(self,code)
  local label=self:LanguageLabel(code)
  if not self:LanguageFontAvailable(code) then label=label.." - "..self:Text("font unavailable on this client") end
  return label
end
function B:LanguageChoices()
  local out={{key="auto",name=self:Text("Automatic (game language)")}}
  for _,code in ipairs(LANGUAGE_ORDER) do
    out[#out+1]={key=code,name=choiceLabel(self,code)}
  end
  return out
end
function B:SyncLanguagePreference()
  if self.languageSynced or not self.profileDB then return self.locale end
  self.languageSynced=true
  local pref=self:LanguagePreference()
  -- A saved choice this client cannot draw (for example from 1.32.12) waits instead of
  -- turning every label into empty boxes. The saved value is kept for another client.
  self.languageFontFallback=nil
  if pref~="auto" and not self:LanguageFontAvailable(pref) then self.languageFontFallback=pref; pref="auto" end
  self.languageOverride=pref
  self.locale=pref~="auto" and pref or self.clientLocale
  if self.locale~="enUS" and not self.Locales[self.locale] and self.LocaleLoaders and self.LocaleLoaders[self.locale] then
    self.LocaleLoaders[self.locale]()
  end
  for loc in pairs(self.Locales) do
    if loc~=self.locale then self.Locales[loc]=nil end
  end
  self.LocaleLoaders=nil
  if self.OptionsTheme and self.OptionsTheme.ApplyLocaleFonts then
    self.OptionsTheme.ApplyLocaleFonts()
  end
  return self.locale
end
-- Lookup occurs only when displaying text; IDs, settings and engine states stay unchanged.
function B:Text(key,...)
  if type(key)~="string" then return key end
  if self.locale~="enUS" and not self.Locales[self.locale] and self.LocaleLoaders and self.LocaleLoaders[self.locale] then
    self.LocaleLoaders[self.locale]()
  end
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
