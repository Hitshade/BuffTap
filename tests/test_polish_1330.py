# Next-release polish: scene cleanup, icon fallbacks, hide-when-out-of-stock option, scrolling, layout fixes. Mocked game API only.
from test_bufftap import test, tests, failures, ROOT
RECORD=(ROOT/'tests/nearby_preview_record.lua').read_text(encoding='utf-8-sig')
ADDON=ROOT/'addon/BuffTap'

def srctest(name,fn):
    try: fn()
    except Exception as exc: failures.append((name,'%s %s'%(type(exc).__name__,exc))); print('FAIL',name,'::',exc); return
    tests.append(name); print('PASS',name)

# 1. The five unused scene pictures are gone and nothing points at them.
def scenes():
    for n in ('CampScene','CleanseScene','CleanseSceneHorde','ThanksScene','ThanksSceneHorde'):
        assert not (ADDON/'Media'/(n+'.tga')).exists(),n
    for f in ADDON.glob('*.lua'):
        t=f.read_text(encoding='utf-8-sig')
        for n in ('"CampScene"','"CleanseScene"','"CleanseSceneHorde"','"ThanksScene"','"ThanksSceneHorde"'):
            assert n not in t,(f.name,n)
    for n in ('BannerThanks','BannerThanksHorde','BannerCleanse','BannerCleanseHorde'):
        assert (ADDON/'Media'/(n+'.tga')).exists(),n
srctest('Unused scene pictures are removed and nothing references them',scenes)

# 2. Icons: real art first, question mark only as last resort, a red cross for "none".
test('IconFor prefers the item icon, then the spell icon, then the fallback',"""
local B=BuffTap
C_Item.GetItemInfoInstant=function(id) if id==111 then return id,'','','',777001 end end
C_Item.GetItemIconByID=function() return nil end
assert(B:IconFor(111)==777001)
C_Spell.GetSpellTexture=function(id) if id==222 then return 777002 end end
assert(B:IconFor(999,222)==777002)
assert(B:IconFor(999,nil,555)==555)
assert(B:IconFor(999)==B.QuestionIcon)
assert(B:IconFor(111,222)==777001)
C_Item.GetItemInfoInstant=function(id) return id,'','','',134400 end
assert(B:IconFor(111,nil,nil)==B.QuestionIcon)
""")
test('None icon is a built-in red cross, distinct from the question mark',"""
local B=BuffTap; assert(type(B.NoneIcon)=='string' and B.NoneIcon:find('UI%-GroupLoot%-Pass') and B.NoneIcon~=B.QuestionIcon)
""")
test('Weapon coating choice has an icon without any item in the bags',"""
local B=BuffTap; local c=B.CoatingChoices[1]; assert(c and c.items[1])
C_Item.GetItemInfoInstant=function(id) return id,'','','',777003 end
assert(B:WeaponChoiceIcon(c)==777003)
""")
def srccheck():
    s=(ADDON/'Supplies.lua').read_text(encoding='utf-8-sig')
    assert 'kind="coating"' in s and 'uses=choice.uses,icon=self:WeaponChoiceIcon(choice)' in s
    o=(ADDON/'Options.lua').read_text(encoding='utf-8-sig')
    assert 'INV_Misc_QuestionMark' not in o
srctest('Supplies coating entry carries an icon; no literal question-mark paths in Options',srccheck)
test('Supplies page rows never fall back to the question mark when item art is known',"""
local B=BuffTap; B:InitDB(); B.db.supplyCustom={4306}; B.db.suppliesEnabled=true
C_Item.GetItemInfoInstant=function(id) return id,'','','',777004 end
C_Item.GetItemIconByID=function() return nil end
local found
for _,e in ipairs(B:SupplyDefinitions()) do if e.key=='custom:4306' then found=e end end
assert(found and found.icon==777004,'icon '..tostring(found and found.icon))
""")

# 3. Hide a Click icon when out of stock (off by default).
BASE="""local B=BuffTap
UnitInVehicle=function() return false end
local function manual(key)
 B.db.consumablesEnabled=true; B.db.consumableFamilies[key]=true; B.db.consumableModes[key]='manual'
 return B:ConsumableFamily(key)
end
"""
test('Hide-when-out-of-stock is off by default and the icon stays with a 0',BASE+"""
assert(B.db.consumableHideEmpty==false)
manual('flask'); B:RebuildConsumableCache(); local list=B:ManualConsumableProjection(B:GetAuras('player',false),B.consumableCache)
assert(#list==1 and list[1].count==0)
""")
test('Hide-when-out-of-stock removes the empty icon and brings it back with stock',BASE+"""
local f=manual('flask'); B.db.consumableHideEmpty=true; B:RebuildConsumableCache()
local list=B:ManualConsumableProjection(B:GetAuras('player',false),B.consumableCache)
assert(#list==0)
local item=f.items[1]; stock(item.id,item.useSpell); B:InvalidateConsumables(); B:RebuildConsumableCache(true)
list=B:ManualConsumableProjection(B:GetAuras('player',false),B.consumableCache)
assert(#list==1 and list[1].count>0)
""")
test('Hide-when-out-of-stock switch exists on Consumables and is searchable',RECORD+"""
local B=BuffTap; B:Options(); local f=B.options
assert(f.consumableHideEmpty and f.consumableHideEmpty:GetParent()==f.consumableRestPause:GetParent())
B.db.consumableHideEmpty=true; B:UpdateRefinedOptions(); B:Options(); assert(f.consumableHideEmpty:GetChecked()==true)
local rows=B:FindSettings('hide when out of stock'); local ok=false
for i=1,math.min(3,#rows) do if rows[i].entry.id=='cons.hideempty' then ok=true end end
assert(ok)
""")
for _loc in ('esES','deDE','frFR','ptBR','ruRU','zhCN','zhTW','koKR','itIT'):
    test('Hide-when-out-of-stock is translated: '+_loc,"""
local B=BuffTap; local s=B.Locales['"""+_loc+"""']; assert(s,'no locale table')
assert(s['Hide when out of stock'] and s['Hide when out of stock']~='Hide when out of stock')
assert(s['Click reminders: hide an icon while you carry none of its item. Off (default): the icon stays, greyed with a 0, so you remember to restock.'])
""",locale=_loc)

# 4. Smooth scrolling in every scroll area.
test('Every scroll area the options window creates uses the smooth wheel',"""
local B=BuffTap; local made={}; local orig=CreateFrame
CreateFrame=function(kind,...) local fr=orig(kind,...); if kind=='ScrollFrame' then made[#made+1]=fr end; return fr end
B:Options(); CreateFrame=orig
local smooth=0; for _,s in ipairs(made) do if rawget(s,'smoothWheel') then smooth=smooth+1 end end
assert(#made>=20,'scroll areas created: '..#made); assert(#made==smooth,#made..' scroll areas, '..smooth..' smooth')
""")
test('Smooth wheel is installed once and a notch glides instead of jumping',"""
local T=BuffTap.OptionsTheme; local f=CreateFrame('ScrollFrame'); f.position=0; f.optionsScrollRange=500
f.GetVerticalScroll=function(self) return self.position end; f.SetVerticalScroll=function(self,v) self.position=v end
T.SmoothWheel(f,36); local h=f.scripts.OnMouseWheel; T.SmoothWheel(f,48); assert(f.scripts.OnMouseWheel==h and f.smoothStep==48)
f.scripts.OnMouseWheel(f,-1); assert(f.optionsScrollTarget==48 and f.position==0)
""")
test('Patch notes use the shared smooth wheel at 48 pixels',RECORD+"""
local B=BuffTap; B:Options(); local s=B.options.patchScroll; assert(s and rawget(s,'smoothWheel') and s.smoothStep==48)
""")

# 5. Layout fixes.
test('Blacklist lists are taller and stay inside the page',RECORD+"""
local B=BuffTap; B:Options(); local f=B.options
local l=f.blackLists[1]; assert(l.scroll:GetHeight()==186 and l.child:GetHeight()>=186)
local bottom=-l.scroll.__draw.points[1][3]+l.scroll:GetHeight(); assert(bottom<=716,bottom)
""")
def combat_src():
    s=(ADDON/'CombatCleanseGrid.lua').read_text(encoding='utf-8-sig')
    assert 'fs.sectionRight=x+w-16' in s
srctest('Combat cleansing section title sets its own right edge',combat_src)
test('Restore reminders button is the standard size, level with the dismiss dropdown',RECORD+"""
local B=BuffTap; B:Options(); local f=B.options
local b=B.helperWindow.restoreButton; assert(b and b:GetHeight()==26 and B.helperWindow.dismissMinutes:GetHeight()==26)
""")
def target_src():
    s=(ADDON/'Options.lua').read_text(encoding='utf-8-sig')
    i=s.index('f.targetHeaders=CreateFrame')
    seg=s[i:i+900]
    assert 'line(header,0)' not in seg
srctest('Target header draws no extra full-width rule above its title',target_src)

def party_link_src():
    s=(ADDON/'Options.lua').read_text(encoding='utf-8-sig')
    assert 'local showOwn=raid and (' in s
    assert 'row.groupLink:SetShown(raid and not showOwn)' in s
srctest('Party view has no "Different party choice" link; raid keeps its link',party_link_src)

def back_button_src():
    s=(ADDON/'SettingsFinder.lua').read_text(encoding='utf-8-sig')
    assert 'back:SetPoint("BOTTOMLEFT",f,"BOTTOMLEFT",16,82)' in s and 'navNote' not in s
    o=(ADDON/'Options.lua').read_text(encoding='utf-8-sig'); assert 'navNote' not in o
    r=(ADDON/'OptionsRefinement.lua').read_text(encoding='utf-8-sig')
    assert 'place(f.whyNothing,holder,218,-724,180,28)' in r and 'place(f.resetAllButton,holder,440,-724,180,28)' in r
srctest('Finder Back takes the sidebar note spot; Diagnostics buttons align to the switch columns',back_button_src)

# Every in-page link to another page shows Back and returns to where the person was.
test('Nearby Friend sound link shows Back and returns to Nearby',"local B=BuffTap; B:Options(); local f=B.options; f.selectTab(4); assert(f.nearbyFriendSound); f.nearbyFriendSound.scripts.OnClick(f.nearbyFriendSound); assert(f.activeTab==8 and f.settingsBackButton:IsShown()); f.settingsBackButton.scripts.OnClick(f.settingsBackButton); assert(f.activeTab==4 and not f.settingsBackButton:IsShown())")
test('Nearby Window appearance and Cleanse sound links show Back',"local B=BuffTap; B:Options(); local f=B.options; f.selectTab(4); f.nearbyLookLink.scripts.OnClick(f.nearbyLookLink); assert(f.activeTab==8 and f.settingsBackButton:IsShown()); f.settingsBackButton.scripts.OnClick(f.settingsBackButton); assert(f.activeTab==4); f.selectTab(14); f.cleanseSoundShortcut.scripts.OnClick(f.cleanseSoundShortcut); assert(f.activeTab==8 and f.settingsBackButton:IsShown()); f.settingsBackButton.scripts.OnClick(f.settingsBackButton); assert(f.activeTab==14)")
test('Plain tab changes still hide Back',"local B=BuffTap; B:Options(); local f=B.options; f.selectTab(4); f.nearbyFriendSound.scripts.OnClick(f.nearbyFriendSound); assert(f.settingsBackButton:IsShown()); f.selectTab(2); assert(not f.settingsBackButton:IsShown())")

def refresh_src():
    s=(ADDON/'Options.lua').read_text(encoding='utf-8-sig')
    assert 'if active then row.threshold:Enable()' not in s
srctest('Consumable refresh sliders are never locked behind the family switch',refresh_src)
test('Consumable refresh timing can be changed with the family switched off',"""local B=BuffTap; B.db.consumablesEnabled=true; B:Options(); local f=B.options; f.selectTab(5); B:Options()
local row=f.consumableRows[1]; assert(row and row.threshold and row.threshold:IsEnabled(),'slider enabled')
B:SetSituationValue(B:EditorContext('consumables'),'consumables','consumableSeconds',300,row.family.key); B:Options()
assert(B:ConsumableThreshold(row.family,B:EditorSettings('consumables'))==300,'value kept')""")

test('Consumables page keeps Retry reminders clear of the footer rule',RECORD+"""
BuffTap:Options(); local f=BuffTap.options; f.selectTab(5); BuffTap:Options()
local p=f.consumeRetry.__draw.points[#f.consumeRetry.__draw.points]
assert(p[3]-26>=-570, 'Retry bottom '..tostring(p[3]-26))
""")
