from test_bufftap import test, _MOCK_DUMP, _TOC_DUMPS, LuaRuntime, tests


def cold(name, saved, checks, player_class=None):
    lua = LuaRuntime(unpack_returned_tuples=True)
    load = lua.eval("function(bc, ...) return assert(loadstring(bc))(...) end")
    load(_MOCK_DUMP)
    lua.execute("BuffTapDB=nil; BuffTapProfiles=nil")
    if player_class:
        lua.globals().playerClass = player_class
    ns = lua.table()
    for source in _TOC_DUMPS:
        load(source, "BuffTap", ns)
    lua.execute("""
local B=BuffTap
assert(not B.campingEvents and not B.sessionModules)
BuffTapDB=""" + saved + """
local e=B.events
e.scripts.OnEvent(e,'ADDON_LOADED','BuffTap')
e.scripts.OnEvent(e,'PLAYER_LOGIN')
e.scripts.OnEvent(e,'PLAYER_ENTERING_WORLD')
advance(6)
B:Refresh()
assert(not B.lastError and not B.setupError,B.lastError or B.setupError)
""" + checks)
    tests.append(name)
    print("PASS", name)


off="{campReminder=true,campSize=64,modulesOff={camping=true,unknown=true}}"
cold("Disabled Camping stays absent through login, slash commands, combat and movers",off,"""
assert(not B:ModuleOn('camping') and not B.campingEvents)
assert(B.db.campReminder and B.db.campSize==64)
SlashCmdList.BUFFTAP('camp'); SlashCmdList.BUFFTAPCAMP()
B:PreviewCampReminder(); B:UpdateCamping(); B:ShowEditMovers()
assert(not B.editCamp and B.editSupply)
B:HideEditMovers()
combat=true; e.scripts.OnEvent(e,'PLAYER_REGEN_DISABLED')
combat=false; e.scripts.OnEvent(e,'PLAYER_REGEN_ENABLED')
advance(6); B:Refresh()
assert(not B.campTray and not B.campReminderIcon and not B.timers.camp and not B.lastError,B.lastError)
assert(B.action and B.action.id==5232)
""")

cold("Camping off removes the rail entry, editor, finder routes and audio controls",off,"""
B:Options(); local f=B.options
assert(f.tabs[6].navHidden and not f.campingPage and not f.campSoundButton)
assert(not f.appearanceTabs.camp and not f.categorySounds.camp and f.categorySounds.cleanse)
assert(f.appearanceTabs.supply and f.featureRows)
for i=1,18 do f.selectTab(i); assert(f.activeTab~=6) end
for _,entry in ipairs(B:SettingsDestinations()) do
 if entry.tab==6 or entry.view=='camp' or entry.id=='sound.camp' then assert(not B:SettingsDestinationApplies(entry),entry.id) end
end
assert(B:OpenSettingsDestination('interface.features'))
assert(f.activeTab==17)
B:SetAppearanceView('supply'); B:Options()
assert(B:FindSettings('Manage features')[1].entry.id=='interface.features')
for _,result in ipairs(B:FindSettings('camping')) do assert(result.entry.tab~=6) end
for _,style in ipairs({'cards','icons'}) do
 assert(B:SetReminderStyle(style))
 B:Options(); B:UpdateCamping(); B:Refresh()
 assert(B.action.id==5232 and not B.campReminderIcon and not f.appearanceTabs.camp)
end
assert(not B.lastError,B.lastError)
""")

cold("Enabling restores availability only on reload and keeps other keys",off,"""
B:Options(); local n=0; ReloadUI=function() n=n+1 end
B.options.selectTab(17); local d=B.options; local c=d.featureRows.camping
assert(not c:GetChecked() and not d.featureApply.enabled)
c:SetChecked(true); c.scripts.OnClick(c); assert(d.featureApply.enabled)
d.featureApply.scripts.OnClick(d.featureApply)
assert(n==1 and BuffTapDB.modulesOff.unknown and not BuffTapDB.modulesOff.camping)
B:InitDB(); assert(not B:ModuleOn('camping') and not B.campingEvents)
""")

cold("Clean login after re-enable honors previous camping choices","{campReminder=true,campSize=64}","""
assert(B:ModuleOn('camping') and B.campingEvents and B.db.campReminder and B.db.campSize==64)
local original=B.campingEvents; B:InitDB(); assert(original==B.campingEvents)
B:Options(); assert(B.options.campingPage and B.options.appearanceTabs.camp)
""")

cold("Reset and profile refresh preserve off state",off,"""
B:FinishProfileChange()
assert(B:ResetCharacterSettings() and BuffTapDB.modulesOff.camping and not B.campingEvents)
""")

test("Feature page cancels safely, blocks combat and never changes a profile", """
local B=BuffTap; B:Options(); local f=B.options
local n=0; C_UI={Reload=function() n=n+1 end}; ReloadUI=function() error("legacy reload") end
local profile=B:ExportSettings()
f.selectTab(17)
local d=f; local c=d.featureRows.camping
assert(c:GetChecked() and not d.featureApply.enabled)
c:SetChecked(false); c.scripts.OnClick(c); assert(d.featureApply.enabled)
d.featureCancel.scripts.OnClick(d.featureCancel); assert(d.activeTab==17); f.selectTab(17); assert(c:GetChecked() and not d.featureApply.enabled)
c:SetChecked(false); c.scripts.OnClick(c)
B.placePending={[16]=true}; d.featureApply.scripts.OnClick(d.featureApply); B.placePending=nil
assert(n==0 and not BuffTapDB.modulesOff)
combat=true; d.featureApply.scripts.OnClick(d.featureApply); combat=false
assert(n==0 and not BuffTapDB.modulesOff)
d.featureApply.scripts.OnClick(d.featureApply)
assert(n==1 and BuffTapDB.modulesOff.camping and B:ModuleOn('camping'))
assert(B:ExportSettings()==profile)
""")


for locale in ("enUS","deDE","frFR","itIT","esES","ptBR","koKR","ruRU","zhCN","zhTW"):
    test("Manage features page and localized search " + locale, """
local B=BuffTap
B:Options()
local f=B.options
local results=B:FindSettings(B:Text("Manage features"))
assert(results[1] and results[1].entry.id=="interface.features")
assert(B:OpenSettingsDestination("interface.features"))
assert(f.activeTab==17 and not f.tabs[17].navHidden)
f.selectTab(17)
local d=f
assert(d:IsShown() and d.featureRows.camping and d.featureRows.camping.Text:GetText()==B:Text("Camping"))
assert(not d.featureRows.camping.Text:IsShown())
local buttons=d.featurePresets
local function choose(i)
 buttons[i].scripts.OnClick(buttons[i])
 for j,b in ipairs(buttons) do assert(b.navSelected==(j==i)) end
end
assert(buttons[3].navSelected and buttons[1]:GetText()==B:Text("Essentials"))
choose(1)
for key,r in pairs(d.featureRows) do assert((r:GetChecked()==true)==(key=="cleanse")) end
assert(not BuffTapDB.modulesOff and d.featureApply.enabled)
choose(2)
local everyday={nearby=true,cleanse=true,consumables=true,weapons=true}
for k,r in pairs(d.featureRows) do assert((r:GetChecked()==true)==(everyday[k]==true) and B:ModuleOn(k)) end
local c=d.featureRows.camping
c:SetChecked(true); c.scripts.OnClick(c)
for _,b in ipairs(buttons) do assert(not b.navSelected) end
choose(3); assert(not d.featureApply.enabled)
choose(1); d.featureCancel.scripts.OnClick(d.featureCancel)
assert(buttons[3].navSelected and not d.featureApply.enabled)
assert(d.featureApply:GetText()==B:Text("Apply and reload"))
d.featureCancel.scripts.OnClick(d.featureCancel)
assert(d.activeTab==17 and not BuffTapDB.modulesOff)
""",locale)

cold("Presets apply only on reload and preserve prior feature settings","{modulesOff={camping=true},campReminder=true}","""
local n=0; C_UI={Reload=function() n=n+1 end}
B:Options(); local f=B.options; f.selectTab(17)
local basic,regular,full=unpack(f.featurePresets)
combat=true; basic.scripts.OnClick(basic); combat=false
assert(not basic.navSelected and not f.featureApply.enabled)
regular.scripts.OnClick(regular)
assert(n==0 and not BuffTapDB.modulesOff.groupcheck)
f.featureApply.scripts.OnClick(f.featureApply)
assert(n==1 and BuffTapDB.modulesOff.combatcleanse and not BuffTapDB.modulesOff.cleanse)
assert(B:ModuleOn('groupcheck') and BuffTapDB.modulesOff.groupcheck and B.db.campReminder)
full.scripts.OnClick(full)
f.featureApply.scripts.OnClick(f.featureApply)
assert(n==2 and not BuffTapDB.modulesOff and B.db.campReminder)
""")

minimal="{modulesOff={groupcheck=true,cleanse=true,consumables=true,weapons=true,supplies=true,nearby=true,combatcleanse=true,camping=true,situational=true}}"
cold("Command help hides disabled modules but retains gear recovery",minimal,"""
local lines={}
DEFAULT_CHAT_FRAME={AddMessage=function(_,m) lines[#lines+1]=m end}
SlashCmdList.BUFFTAP('nosuchcommand')
local text=table.concat(lines,' ')
assert(text:find(' | gear | ',1,true))
for _,name in ipairs({'check','camp','nearby','situational','here','supplies','supplycheck','consumables'}) do assert(not text:find(' | '..name..' | ',1,true),name) end
""")
cold("Regular cleansing survives disabling every other module",minimal.replace("cleanse=true,consumables","consumables"),"""
spell(2893,'Abolish Poison')
B.db.cleanseEnabled=true; B.db.cleanseSelf=true
local base=C_UnitAuras.GetAuraDataByIndex
C_UnitAuras.GetAuraDataByIndex=function(u,i,f)
 if f~='HARMFUL' then return base(u,i,f) end
 if u=='player' and i==1 then return {spellId=3396,name='Corrosive Poison',dispelName='Poison',duration=30,expirationTime=now+20} end
end
B:InvalidateAura('player'); B:Refresh()
assert(B.action and B.action.source=='cleanse' and B.button.attrs.spell==2893)
""")
cold("Party providers and manual gear recovery remain accessible",minimal,"""
B.db.groupRequests=true
IsInGroup=function() return true end; IsInRaid=function() return false end
GetNumSubgroupMembers=function() return 1 end
local old=UnitClass
UnitClass=function(u) if u=='party1' then return 'Mage','MAGE' end return old(u) end
local p=B:GroupRequestProviders()[1]
assert(p and p.entry.unit=='party1' and p.entry.class=='MAGE')
local called=false; B.RestoreUsualGear=function() called=true end
SlashCmdList.BUFFTAP('gear'); assert(called)
""")

for cls in ["HUNTER","WARLOCK","ROGUE","MAGE","WARRIOR","DRUID","SHAMAN","PALADIN","PRIEST"]:
    cold("Minimal sidebar and re-enable all for "+cls,minimal,"""
playerClass='"""+cls+"""'
B:Options()
local f=B.options
assert(f.tabs[17] and not f.tabs[17].navHidden and #f.navSections==3)
assert(not B.helperWindow.stonePointer and not B.helperWindow.supplyPointer)
assert(not f.groupCheckEverywhere and not B.helperWindow.groupCheckOpen and not f.cleansePanes)
f.selectTab(17)
local n=0; C_UI={Reload=function() n=n+1 end}
for key,button in pairs(f.featureRows) do
 assert(not button:GetChecked() and not B:ModuleOn(key))
 button:SetChecked(true); button.scripts.OnClick(button)
end
assert(f.featureApply.enabled); f.featureApply.scripts.OnClick(f.featureApply)
assert(n==1 and not BuffTapDB.modulesOff)
""")

# Cold starts exercise saved switches before the first character refresh.
def check_module_mask(mask):
    keys = ["camping","nearby","situational","combatcleanse","consumables","weapons","supplies","groupcheck","cleanse"]
    excluded = ",".join(key+"=true" for i,key in enumerate(keys) if mask & (1<<i))
    cold("Feature combinations with saved options " + str(mask),
         "{modulesOff={"+excluded+"},consumablesEnabled=true,suppliesEnabled=true,weaponReminder=true,manualConsumablesDetached=true,nearbyEnabled=true,nearbySeparateMacro=true,placeEnabled=true,combatCleanse=true,combatCleanseGroup=true,cleanseEnabled=true,reviveEnabled=true,helperCoverage=true,groupCheckReadyCheck=true}",
         """
playerClass='PRIEST'
local original=CreateFrame
CreateFrame=function(...)
 local obj=original(...)
 local anchor=obj.SetPoint
 obj.SetPoint=function(self,p,x,y,...)
  if p=='TOPLEFT' and x==10 then self.sidebarY=y end
  return anchor(self,p,x,y,...)
 end
 return obj
end
B:Options()
local f=B.options
assert(f.tabs[9].sidebarY> -599 and f.tabs[17].sidebarY==-622 and f.tabs[8].sidebarY==-654 and f.tabs[12].sidebarY==-782)
local items=B:ModuleOn('supplies') or B:ModuleOn('weapons') or B:ModuleOn('consumables') or B:ModuleOn('camping')
assert(#f.navSections==(items and 4 or 3))
assert(B.db.consumablesEnabled and B.db.suppliesEnabled and B.db.weaponReminder)
assert(#f.tabs==18 and not f.tabs[17].navHidden)
for i=1,18 do f.selectTab(i); assert(f.activeTab==(B:ModulePageOn(i) and i or 17)) end
for _,entry in ipairs(B:SettingsDestinations()) do
 if B:SettingsDestinationApplies(entry) and entry.anchor then
  assert(B:SettingsDestinationAnchor(entry),entry.id)
 end
end
B:ShowEditMovers()
if not B:ModuleOn('consumables') then
 assert(not f.consumableRows and not f.detachConsumables and not f.consumableBody)
 assert(not B:SelectConsumable() and #B:ConsumablesUpcoming()==0)
 assert(not B.editManualConsumables and not f.diagRescan and not f.diagUnknown)
 assert(not B:Preference('consumablesEnabled') and not B.manualConsumableHolder)
end
if not B:ModuleOn('weapons') then
 assert(not f.weaponEnable and not f.weaponContent and not B:Preference('weaponReminder'))
 assert(not B:SelectWeaponReminder() and #B:WeaponsUpcoming()==0)
end
if not B:ModuleOn('supplies') then
 assert(not f.supplyBody and not f.appearanceTabs.supply and not B.editSupply and not B.supplyBadge)
 assert(#B:SupplyDefinitions()==0 and not f.categorySounds.supply)
end
if not B:ModuleOn('nearby') then
 assert(not B:NearbyRunning() and not B.nearbyEvents and not B.nearbyFrame and not B.editNearby)
 assert(not B.nearbyBindingOwner and not B.nearbyMacroButton and not f.appearanceTabs.nearby)
 assert(not f.nearbySeparateSlot and not f.categorySounds.social and not f.nearbyEnable)
 SlashCmdList.BUFFTAP('nearby'); B:ScanFavors()
 assert(not B.nearbyFrame and B.db.nearbyEnabled)
end
if not B:ModuleOn('groupcheck') then
 assert(f.tabs[18].navHidden and not f.checkPage and not B.groupCheckEvents and not B.helperWindow.groupCheckOpen and not f.groupCheckEverywhere)
 SlashCmdList.BUFFTAP('check'); B:GroupCheckReadyCheck(); B:ScheduleGroupCheckStrip()
 assert(not B.coverageFrame and not B.groupCheckStrip and not B.timers['group-check-strip'])
else
 assert(f.checkPage and not f.tabs[18].navHidden and B:OpenSettingsDestination("helpers.groupcheck") and f.activeTab==18 and f.groupCheckEverywhere.shown)
end
if not B:ModuleOn('cleanse') then
 assert(not B:SelectCleanse() and not B:SelectRevive() and not f.reviveEnable and not f.cleanseEnable and not f.cleanseSoundButton)
 if B:ModuleOn('combatcleanse') then
  assert(f.combatCleanse and f.cleansePanes.combat and f.cleanseNeverButton and not f.cleanseWhoCard)
 else assert(not f.cleansePanes and f.tabs[14].navHidden) end
end
if not B:ModuleOn('combatcleanse') then
 assert(not B.combatCleanseEvents and not B.combatGridEvents and not B.combatGridFrame)
end
if not B:ModuleOn('combatcleanse') and B:ModuleOn('cleanse') then
 assert(not f.cleansePanes.combat)
 assert(f.cleansePanes.cleansing and not f.combatCleanse and not B.combatGridFrame)
 B:SetCleanseView('combat'); assert(B.cleanseView=='cleansing')
end
if not B:ModuleOn('situational') then
 assert(not B.placeWatching and not B.placeEvents and not B.editPlace and not f.placeEnable)
 SlashCmdList.BUFFTAP('here'); SlashCmdList.BUFFTAP('situational')
 assert(not B.placeWindow and not B:PlaceOwns("food") and not B:PlaceHolds("food"))
 assert(B.db.placeEnabled)
end
B:HideEditMovers()
B:Refresh()
assert(not B.lastError and not B.setupError,B.lastError or B.setupError)
""")

# All nine independent feature switches, including both cleansing modes.
for mask in range(1 << 9):
    check_module_mask(mask)


test("Features tiles follow sidebar selection and theme refresh", """
local B=BuffTap
B:Options()
local f=B.options
local parts=f.tabs[17].navIconParts
assert(#parts==4)
local function capture(s,r,g,b) s.rgb={r,g,b} end
for _,s in ipairs(parts) do s.SetVertexColor=capture end
local normal=f.tabs[1].icon
normal.SetVertexColor=capture
local function verify(selected)
 for j=1,3 do
  local bright=B.OptionsTheme.accent[j]
  local soft=.12+.60*bright
  assert(normal.rgb[j]==(selected and soft or bright))
  for _,s in ipairs(parts) do assert(s.rgb[j]==(selected and bright or soft)) end
 end
end
f.selectTab(17); verify(true)
f.selectTab(1); verify(false)
B.OptionsTheme.Refresh(); verify(false)
f.selectTab(17); verify(true)
""")

# Exercise the class at ADDON_LOADED, before any preset buttons are clicked.
for cls in ("WARRIOR", "HUNTER", "ROGUE", "MAGE", "WARLOCK", "PRIEST", "PALADIN", "DRUID", "SHAMAN"):
    cold("Class preset login, cards and Features " + cls, "nil", """
local class=B.API.Class("player")
local healer=class=="PRIEST" or class=="PALADIN" or class=="DRUID" or class=="SHAMAN"
local basic={cleanse=healer,weapons=class=="ROGUE" or class=="SHAMAN"}
local daily={nearby=true,consumables=true,weapons=true,cleanse=healer or class=="MAGE",
             supplies=class=="ROGUE" or class=="HUNTER" or class=="WARLOCK"}
local before=BuffTapDB.modulesOff
for key,on in pairs(B.sessionModules) do assert(on==(daily[key]==true),class..key) end
B:ShowOnboarding()
local f=B.onboarding
assert(f.setupPreset==2)
for i,card in ipairs(f.cards) do
 card.scripts.OnClick(card)
 local expected=i==1 and basic or daily
 assert((f.quickSelection.weapons~=nil)==(i==3 or expected.weapons==true))
 assert((f.quickSelection.nearby~=nil)==(i~=1))
 assert((f.quickSelection.cleanseEnabled~=nil)==(healer or (i>1 and class=="MAGE")))
 assert((card.summary:find(B:Text("Weapons"),1,true)~=nil)==(i==(basic.weapons and 1 or 2)))
 assert((card.summary:find(B:Text("Supplies"),1,true)~=nil)==(i==(daily.supplies and 2 or 3)))
end
assert(BuffTapDB.modulesOff==before)
f.cards[2].scripts.OnClick(f.cards[2])
assert(B:ApplyOnboarding() and not f.reloadNeeded)
B:Options()
local page=B.options
page.selectTab(17)
assert(page.featurePresets[2].navSelected)
for i,button in ipairs(page.featurePresets) do
 button.scripts.OnClick(button)
 assert(button.navSelected)
 local expected=i==1 and basic or daily
 for k,row in pairs(page.featureRows) do
  assert((row:GetChecked()==true)==(i==3 or expected[k]==true),class..k)
  assert(B:ModuleOn(k)==(daily[k]==true))
 end
end
""", cls)

cold("Existing Rogue keeps disabled poisons and enabled cleansing across login",
     "{modulesOff={weapons=true,unknown=true}}", """
assert(not B:ModuleOn("weapons") and B:ModuleOn("cleanse"))
B:Options(); local f=B.options; f.selectTab(17)
for _,button in ipairs(f.featurePresets) do assert(not button.navSelected) end
f.featurePresets[1].scripts.OnClick(f.featurePresets[1])
f.featureCancel.scripts.OnClick(f.featureCancel)
assert(BuffTapDB.modulesOff.unknown and BuffTapDB.modulesOff.weapons and not BuffTapDB.modulesOff.cleanse)
""","ROGUE")

cold("New character boots Everyday before registering feature events","nil","""
assert(B:ModuleOn('nearby') and B:ModuleOn('cleanse') and B:ModuleOn('weapons') and B:ModuleOn('consumables'))
assert(not B:ModuleOn('supplies') and not B:ModuleOn('situational') and not B:ModuleOn('camping'))
assert(not B:ModuleOn('combatcleanse') and not B:ModuleOn('groupcheck'))
assert(not B.campingEvents and not B.placeEvents and not B.groupCheckEvents)
B:ShowOnboarding()
assert(B.onboarding.setupPreset==2 and B:ApplyOnboarding() and not B.onboarding.reloadNeeded)
""")
cold("Existing characters without module preferences retain all features","{welcomeSeen=true}","""
for key,enabled in pairs(B.sessionModules) do assert(enabled,key) end
assert(not BuffTapDB.modulesOff)
""")
