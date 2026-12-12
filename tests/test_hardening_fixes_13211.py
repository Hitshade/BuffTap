from test_bufftap import test


test('VisualOptions reuses scratch preview font when SetFont fails and avoids leaking globals', '''
local created=0
local origCreateFont=CreateFont
CreateFont=function(name)
  created=created+1
  local o=origCreateFont and origCreateFont(name) or {}
  o.CopyFontObject=function() end
  o.SetFont=function(_,path) return path=='Fonts\\\\VALID.TTF' end
  return o
end
local base={GetFont=function() return 'Fonts\\\\ARIALN.TTF',12,'' end}
local btn
btn={GetNormalFontObject=function() return base end,SetNormalFontObject=function(_,o) btn.normal=o end}

BuffTap:PreviewChoiceFont(btn,'Fonts\\\\MISSING_1.TTF')
assert(created==1 and not btn.choiceFont)
BuffTap:PreviewChoiceFont(btn,'Fonts\\\\MISSING_2.TTF')
assert(created==1 and not btn.choiceFont, 'leaked font object on second failed path: '..created)
BuffTap:PreviewChoiceFont(btn,'Fonts\\\\MISSING_1.TTF')
assert(created==1 and not btn.choiceFont)
BuffTap:PreviewChoiceFont(btn,'Fonts\\\\VALID.TTF')
assert(created==1 and btn.choiceFont=='Fonts\\\\VALID.TTF' and btn.normal~=base)
''')


test('Engine keeps per-class groupWhy diagnostics separate across multiple class buckets', '''
playerClass='PALADIN'
spell(20217,'Blessing of Kings',20)
spell(25898,'Greater Blessing of Kings',60)
IsInGroup=function() return true end; IsInRaid=function() return false end
GetNumGroupMembers=function() return 4 end; GetNumSubgroupMembers=function() return 3 end
local units={
  player={'SelfPaladin','Paladin','PALADIN'},
  party1={'WizMage','Mage','MAGE'},
  party2={'WarOne','Warrior','WARRIOR'},
  party3={'WarTwo','Warrior','WARRIOR'},
}
UnitExists=function(u) return units[u]~=nil end
UnitIsConnected=function() return true end
UnitIsDeadOrGhost=function() return false end
UnitIsVisible=function() return true end
UnitLevel=function() return 60 end
UnitGUID=function(u) return units[u] and ('Player-0-'..u) or nil end
UnitName=function(u) return units[u] and units[u][1] or nil end
UnitClass=function(u) return units[u] and units[u][2], units[u] and units[u][3] end
UnitIsPVP=function() return false end
UnitDistanceSquared=function() return 100,true end
BuffTap.db.group=true; BuffTap.db.smartGroup=true; BuffTap.db.groupNeed=2; BuffTap.db.blessingNeed=2
BuffTap.db.blessingAssignments=true; BuffTap.db.blessingPartyMode='uniform'; BuffTap.db.blessingPartyUniform='bok'
-- Self has BoK; MAGE has 1 missing (needs 2); WARRIOR has 2 missing but reagent fails Validate.
aura('player',20217,'Blessing of Kings',600,600)
local oldUsable=C_Spell.IsSpellUsable
C_Spell.IsSpellUsable=function(id) if id==25898 then return false,true end return oldUsable(id) end
BuffTap.bookDirty=true
BuffTap.diagnostics={}
BuffTap:InvalidateAura(); BuffTap:Refresh(true)
local sawMage=false
for _,line in ipairs(BuffTap.diagnostics or {}) do
  if line:find('bok single cast -> party1:',1,true) then
    assert(line:find('1 eligible, needs 2',1,true), 'expected MAGE bucket reason, got: '..line)
    sawMage=true
  end
end
assert(sawMage, 'missing party1 single cast diagnostic')
''')


test('Nearby CheckNearbyNeedSettings invalidates when shared AceDB nearbyHoldShort changes', '''
GetNumSubgroupMembers=function() return 0 end
local oldExists=UnitExists; UnitExists=function(u) return u=='nameplate1' or oldExists(u) end
local oldClass=UnitClass; UnitClass=function(u) if u=='nameplate1' then return 'Warrior','WARRIOR' end return oldClass(u) end
local oldName=UnitName; UnitName=function(u) return u=='nameplate1' and 'Ally1' or oldName(u) end
platesEnabled=true
C_CVar={GetCVarBool=function(n) return n=='nameplateShowFriendlyPlayers' end}
C_NamePlate={GetNamePlates=function() return {{GetUnit=function() return 'nameplate1' end}} end}
aura('player',5232,'Mark of the Wild'); aura('player',467,'Thorns')
BuffTap.db.nearbyEnabled=true; BuffTap:Refresh()
local beforeCache=BuffTap.nearbyNeedCache.nameplate1
assert(beforeCache)
assert(rawget(BuffTap.db,'nearbyHoldShort')==nil)
BuffTap.db.nearbyHoldShort=not BuffTap.db.nearbyHoldShort
BuffTap:CheckNearbyNeedSettings()
assert(BuffTap.nearbyNeedCache.nameplate1==nil, 'nearbyNeedCache did not clear when shared nearbyHoldShort changed')
''')


test('Profiles round-trip roleMarks in full export and omit it in private export', '''
BuffTap:InitDB()
BuffTap.db.roleMarks['Player-1']='TANK'
local full=BuffTap:ExportSettings(false)
local priv=BuffTap:ExportSettings(true)
assert(full:find('roleMarks',1,true) and full:find('Player-1',1,true))
assert(not priv:find('roleMarks',1,true) and not priv:find('Player-1',1,true))
BuffTap.db.roleMarks={}
local ok=BuffTap:ImportSettings(full)
assert(ok and BuffTap.db.roleMarks['Player-1']=='TANK')
''')


test('ProfileOptions Enter key submits Create and Rename inputs', '''
BuffTap:InitDB(); BuffTap:Options()
local p=BuffTap.options.profiles
p.copyCurrent:SetChecked(true)
p.name:SetText('Raid Setup')
p.name.scripts.OnEnterPressed(p.name)
assert(BuffTap.profileDB:GetCurrentProfile()=='Raid Setup')
p.rename.scripts.OnClick(p.rename)
assert(p.renameDialog.shown)
p.renameName:SetText('Mythic Setup')
p.renameName.scripts.OnEnterPressed(p.renameName)
assert(BuffTap.profileDB:GetCurrentProfile()=='Mythic Setup' and not p.renameDialog.shown)
''')


test('Combat guards block CleanseNever and collapsible category clicks in combat', '''
BuffTap:InitDB(); BuffTap:Options()
BuffTap:ChooseConsumable(BuffTap:ConsumableFamily('food'))
local pf=BuffTap.itemPicker
local header=pf.rows[1].categoryHeader
local key=header.categoryKey or 'stamina'
header.categoryKey=key
local beforeCollapsed=pf.collapsedTypes[pf.family.key][key]

combat=true
BuffTap:SetCleanseNever('Secret Debuff',true)
assert(BuffTap:CleanseNeverList()['secret debuff']==nil)
BuffTap:SetCleanseBuiltInAllowed(28169,true)
assert(BuffTap:CleanseBuiltInAllowed()[28169]==nil)
local opt=BuffTap.options
opt.cleanseInput:SetText('Combat Debuff')
opt.cleanseInput.scripts.OnEnterPressed(opt.cleanseInput)
assert(BuffTap:CleanseNeverList()['combat debuff']==nil)
header.scripts.OnClick(header)
assert(pf.collapsedTypes[pf.family.key][key]==beforeCollapsed)
combat=false
''')


test('SettingsFinder matches request/thank for outgoing chat language and repaints Back halo', '''
BuffTap:InitDB(); BuffTap:Options()
local r1=BuffTap:FindSettings('request language')
local r2=BuffTap:FindSettings('thank language')
local function hasChatLang(res)
  for _,item in ipairs(res or {}) do
    if item.entry and item.entry.id=='interface.chatlanguage' then return true end
  end
  return false
end
assert(hasChatLang(r1) and hasChatLang(r2))
local halo=BuffTap.options.settingsBackButton.halo
local captured
local origSetBorder=halo.SetBackdropBorderColor
halo.SetBackdropBorderColor=function(self,r,g,b,a)
  captured={r,g,b,a}
  if origSetBorder then return origSetBorder(self,r,g,b,a) end
end
BuffTap.db.optionsAccentMode='custom'
BuffTap.db.optionsAccentColor='ff5500'
BuffTap.OptionsTheme.Refresh()
halo.SetBackdropBorderColor=origSetBorder
assert(captured and captured[1]>0.85 and captured[2]>0.25 and captured[2]<0.45 and captured[3]<0.15 and math.abs(captured[4]-0.35)<0.01)
''')


test('issecretvalue guards fail closed on Consumables, Cleanse, and Helpers without Lua error', '''
local SECRET={}
issecretvalue=function(v) return v==SECRET end

local oldCooldown=C_Item.GetItemCooldown
stock(6887,1249513)
BuffTap:InitDB()
BuffTap.db.consumablesEnabled=true
BuffTap.db.consumableFamilies.food=true
BuffTap.db.consumableChoices.food=6887
local cdCalls=0
C_Item.GetItemCooldown=function() cdCalls=cdCalls+1; return 0,0,SECRET end
local okCons,actCons=pcall(function() return BuffTap:SelectConsumable() end)
C_Item.GetItemCooldown=oldCooldown
assert(okCons and cdCalls>0 and actCons==nil)

BuffTap:InitDB()
BuffTap.db.cleanseEnabled=true; BuffTap.db.cleansePreferAbolish=true
local oldUnitAuras=C_UnitAuras
C_UnitAuras=nil
local oldUnitBuff=UnitBuff
UnitBuff=function() return SECRET end
local okCleanse=pcall(function() BuffTap:SelectCleanse('player') end)
UnitBuff=oldUnitBuff
C_UnitAuras=oldUnitAuras
assert(okCleanse)

local oldForm=GetShapeshiftFormID
GetShapeshiftFormID=function() return SECRET end
BuffTap.db.helperTracking=true
local okTrack=pcall(function() BuffTap:TrackingChoices() end)
GetShapeshiftFormID=oldForm
assert(okTrack)
''')
