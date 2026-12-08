from test_bufftap import test

# 1.31.0-beta4: the in-game beta3 failure aborted B:Options() during its first build, so the
# refresh that fills every control never ran (blank dropdowns, sliders at 0, no buff rows).
# These checks fail if the window is built but not filled in, for every class.
FILLED = '''
local B=BuffTap; B:InitDB(); B:Options(); local f=B.options
assert(f and f:IsShown(),'options window shown')
assert((f.enable.checked==true)==(B.db.enabled==true),'Enable BuffTap switch filled in')
assert((f.nearbyEnable.checked==true)==(B.db.nearbyEnabled==true),'Nearby switch filled in')
assert((f.friendlyTarget.checked==true)==(B.db.friendlyTarget==true),'Target switch filled in')
assert(type(f.weaponLocation:GetText())=='string' and f.weaponLocation:GetText()~='','Weapons location dropdown has its value')
assert(type(f.consumableRows[1].location:GetText())=='string' and f.consumableRows[1].location:GetText()~='','Consumable location dropdown has its value')
assert(f.versionText:GetText()=='v'..B.version,'header version filled in')
if B:HasPersonalReminderBuffs() then
  local shown=false; for _,row in ipairs(f.buffRows or {}) do if row.shown then shown=true end end
  assert(shown,'My buffs lists this class buffs')
end
for i=1,#f.pages do if not f.tabs[i].navHidden then f.selectTab(i); assert(f.pages[i].shown,'page '..i..' opens') end end
'''
for cls in ('DRUID','PALADIN','MAGE','PRIEST','HUNTER','WARLOCK','SHAMAN','ROGUE','WARRIOR'):
    test('Options window builds and fills in for '+cls, "playerClass='"+cls+"'; "+FILLED)

# beta4 in game: the Weapons 'Where to remind' label sat on top of 'Replace a different buff'.
test('Weapons location label and dropdown share their own row', '''
local make=CreateFrame
local function track(o) o.SetPoint=function(s,...) local p={...}; if p[1]=='TOPLEFT' then s.position=p end end; return o end
CreateFrame=function(...)
 local f=track(make(...)); local mk=f.CreateFontString
 f.CreateFontString=function(s,...) return track(mk(s,...)) end
 return f
end
local B=BuffTap; B:InitDB(); B:Options(); local f=B.options; f.selectTab(7)
local sel=f.weaponLocation.position; local lp=f.weaponLocationLabel.position
assert(sel[2]==154,'dropdown right of its label')
assert(lp[2]==34 and lp[3]==sel[3]-6,'label beside the dropdown, not on the Replace row')
assert(sel[3]<f.weaponReplace.position[3]-30,'row below Replace')
''')

# An error while building search must never leave the window blank again.
test('A settings search build failure keeps every page working', '''
playerClass='PRIEST'
local B=BuffTap; B:InitDB(); local printed
B.Print=function(msg) printed=msg end
B.BuildSettingsFinder=function() error('simulated search failure') end
'''+FILLED+'''
assert(B.settingsFinderFailed==true,'search marked unavailable')
assert(printed and printed:find('simulated search failure',1,true),'one reported message')
assert(f.settingsSearch==nil,'no half-built search box left active')
B:CloseSettingsFinder(true); B:ClearSettingsHighlight()
assert(B:OpenSettingsDestination('helpers.quick')==true and f.activeTab==9,'shortcuts still open their page')
assert(B:OpenSettingsSearch('oil')==false,'search command reports unavailable instead of erroring')
''')

# The client creates no FontString for a Button given empty text (the beta3 crash).
test('Buttons with empty text have no font string, as in the client', '''
local b=CreateFrame('Button',nil,UIParent); b:SetText('')
assert(b:GetFontString()==nil)
b:SetText('Label'); assert(b:GetFontString()~=nil)
''')
