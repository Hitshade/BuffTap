from pathlib import Path
import re
from lupa.lua51 import LuaRuntime
from test_bufftap import test,tests,failures,ROOT,ADDON

ALL_LOCALE_FILES=('deDE','esES','frFR','ptBR','ruRU','zhCN','zhTW','koKR','itIT')
for loc in ALL_LOCALE_FILES:
    test('Localization refresh and stock states '+loc,'''
local B=BuffTap; B:Options(); local f=B.options
local hint='Drag any item from your bags onto the list to track it. Warnings do not block your buff queue.'
assert(f.supplyHint.text==B:Text(hint) and f.supplyHint.text~=hint)
for _,state in ipairs({'loading','unknown','empty','unusable','low','ok'}) do
 B.SupplyDisplayEntries=function() return {{key='custom:1',kind='custom',name='Player Item Name',state=state,count=1,carried=1,shortfall=4,detail='Your own tracked item. Stock warning only; BuffTap never uses it.',settings={enabled=true,minimum=2,target=5}}} end
 B:UpdateSupplyOptions()
 local key=({loading='Inventory settling',unknown='Stock or item data unavailable',empty='Out of stock',unusable='Carried, none usable',low='Low stock',ok='Stock ready'})[state]
 assert(f.supplyRows[1].state.text==B:Text(key) and f.supplyRows[1].name.text=='Player Item Name',state)
end
B.SupplySnoozed=function() return true end; B:UpdateSupplyOptions()
assert(f.supplyHint.text==B:Text('Stock alerts are snoozed for 10 minutes; ready-check summaries remain available.'))
B.SupplySnoozed=function() return false end; B:UpdateSupplyOptions(); assert(f.supplyHint.text==B:Text(hint))
assert(B:Text('Assigned player: '):sub(-1)==' ')
assert(B:Text('Raid group %d',2):find('2',1,true))
''',locale=loc)
    test('Account English choice remains pending and survives profiles '+loc,'''
local B=BuffTap; local original=B.locale; B:Options(); assert(B.options.languageChoice)
assert(B:SetLanguagePreference('enUS')); B:Options()
assert(B:LanguagePreference()=='enUS' and B.locale==original and B.options.languageChoice:GetText()=='English')
B.db.thankMessage='My custom %s'; local message=B.db.thankMessage; assert(B:SetLanguagePreference('auto')); assert(B:SetLanguagePreference('enUS')); assert(B.db.thankMessage==message); assert(not B:ExportSettings():find('languageOverride',1,true)); B:CreateSettingsProfile('Language test',false)
assert(B:LanguagePreference()=='enUS'); B:ResetSettingsProfile(); assert(B:LanguagePreference()=='enUS')
B:ResetCharacterSettings(); assert(B:LanguagePreference()=='enUS')
assert(not B:SetLanguagePreference('invalid') and B:LanguagePreference()=='enUS')
assert(B:SetLanguagePreference('auto')); B:Options(); assert(B:LanguagePreference()=='auto' and B.locale==original)
assert(B.options.languageChoice:GetText()==B:Text('Automatic (game language)'))
''',locale=loc)

test('Language reload requires an explicit click',"local B=BuffTap; local reloads=0; ReloadUI=function() reloads=reloads+1 end; B:Options(); B:SetLanguagePreference('enUS'); B:Options(); assert(reloads==0); B.options.languageReload.scripts.OnClick(); assert(reloads==1); combat=true; B.options.languageReload.scripts.OnClick(); assert(reloads==1)")

# Simulate real WoW client load: SavedVariables (BuffTapProfiles / BuffTapDB) are nil while .toc files load,
# then restored before ADDON_LOADED fires (regression for GhostvOne English UI staying French after reload).
for client,choice,expected,expected_font in [
    ('frFR','enUS','enUS',None),
    ('frFR','auto','frFR',None),
    ('enUS','frFR','frFR',None),
    ('enUS','deDE','deDE',None),
    ('enUS','esES','esES',None),
    ('enUS','itIT','itIT',None),
    ('enUS','ptBR','ptBR',None),
    ('enUS','ruRU','ruRU',None),
    ('enUS','zhCN','zhCN','Fonts\\\\ARKai_C.ttf'),
    ('enUS','zhTW','zhTW','Fonts\\\\bHEI01B.ttf'),
    ('enUS','koKR','koKR','Fonts\\\\2002B.ttf'),
    ('zhCN','enUS','enUS',None),
    ('enGB','auto','enUS',None),
    ('esMX','auto','esES',None),
    ('ptPT','auto','ptBR',None),
    ('enUS','invalid','enUS',None),
    ('ruRU','auto','ruRU',None),
    ('zhCN','auto','zhCN','Fonts\\\\ARKai_C.ttf'),
    ('zhTW','auto','zhTW','Fonts\\\\bHEI01B.ttf'),
    ('koKR','auto','koKR','Fonts\\\\2002B.ttf'),
]:
    lua=LuaRuntime(unpack_returned_tuples=True);lua.execute((ROOT/'tests/mock.lua').read_text(encoding='utf-8'))
    lua.execute("GetLocale=function() return '"+client+"' end; BuffTapProfiles=nil; BuffTapDB=nil")
    ns=lua.table()
    for name in (ADDON/'BuffTap.toc').read_text(encoding='utf-8').splitlines():
        if name.strip().endswith('.lua'):lua.execute((ADDON/name.strip()).read_text(encoding='utf-8-sig'),'BuffTap',ns)
    lua.execute("BuffTapProfiles={global={languageOverride='"+choice+"'}}")
    lua.execute("BuffTap.events.scripts.OnEvent(nil,'ADDON_LOADED','BuffTap'); BuffTap:Options()")
    lua.execute("assert(BuffTap.locale=='"+expected+"', 'expected locale "+expected+", got '..tostring(BuffTap.locale))")
    lua.execute("assert(BuffTap.LocaleLoaders==nil, 'unused locale loaders were not cleared')")
    lua.execute("for loc in pairs(BuffTap.Locales) do assert(loc==BuffTap.locale and loc~='enUS', 'unexpected locale table retained: '..loc) end")
    want_cjk='true' if (client in ('zhCN','zhTW','koKR') or expected in ('zhCN','zhTW','koKR')) else 'false'
    lua.execute("assert(BuffTap.OptionsTheme.usingNativeCJKFont=="+want_cjk+",'Expected usingNativeCJKFont=="+want_cjk+" for "+client+"/"+choice+"')")
    if expected_font:
        lua.execute("assert(BuffTap.OptionsTheme.requestedLocaleFont=='"+expected_font+"', tostring(BuffTap.OptionsTheme.requestedLocaleFont))")
    if expected=='enUS':
        lua.execute("assert(BuffTap.options.tabs[15].text=='Supplies'); assert(BuffTap:Text('Supplies')=='Supplies')")
    else:
        lua.execute("local want=BuffTap:Text('Supplies'); assert(BuffTap.Locales['"+expected+"'] and BuffTap.options.tabs[15].text==want and want~='Supplies')")
    print('PASS Cold-load ADDON_LOADED language',client,choice,expected);tests.append('Cold-load ADDON_LOADED '+client+choice)

test('All-language picker labels, dropdown selection, CJK font fallback, and /bt language escape hatch', '''
local B=BuffTap
B:Options()
local choices=B:LanguageChoices()
assert(#choices==11, 'expected auto + 10 languages, got '..#choices)
local byKey={}
for _,entry in ipairs(choices) do byKey[entry.key]=entry.name end
assert(byKey.auto and byKey.enUS=='English' and byKey.frFR=='Français' and byKey.ruRU=='Русский')
assert(byKey.zhCN=='Chinese (Simplified)' and byKey.zhTW=='Chinese (Traditional)' and byKey.koKR=='Korean')

-- Select via actual dropdown menu click and verify pending behavior + /bt language override.
B.options.languageChoice.scripts.OnClick()
assert(B.options.languageChoice.menu.shown)
B:SetLanguagePreference('zhCN')
assert(B:LanguagePreference()=='zhCN' and B.locale=='enUS')

local captured={}
B.outputCapture=captured
SlashCmdList.BUFFTAP('language status')
assert(#captured>=1 and captured[1]:find('pref=zhCN',1,true) and captured[1]:find('active=enUS',1,true))
SlashCmdList.BUFFTAP('language enus')
assert(B:LanguagePreference()=='enUS' and B.options.languageChoice:GetText()=='English')
SlashCmdList.BUFFTAP('language invalid_code')
assert(B:LanguagePreference()=='enUS')
SlashCmdList.BUFFTAP('language auto')
assert(B:LanguagePreference()=='auto')
B.outputCapture=nil

-- Verify missing CJK font fails gracefully back to STANDARD_TEXT_FONT without crashing.
local obj=BuffTapOptionsFontTitle
local origSetFont=obj.SetFont
obj.SetFont=function(self,p,sz,fl)
  if type(p)=='string' and p:find('ARKai',1,true) then return false end
  return origSetFont(self,p,sz,fl)
end
B.locale='zhCN'
assert(B:LanguageLabel('zhCN')=='简体中文 (Chinese)')
local ok,req,eff=B.OptionsTheme.ApplyLocaleFonts()
obj.SetFont=origSetFont
assert(not ok and req=='Fonts\\\\ARKai_C.ttf' and eff==STANDARD_TEXT_FONT and B.OptionsTheme.localeFontLoaded==false)
''')

# Multilingual SettingsFinder normalization (Cyrillic case folding, CJK/Hangul 1-char search, Italian accents).
for loc,queries in [
    ('ruRU',['бафы','звук','еда']),
    ('zhCN',['毒','食物','驱散','声音']),
    ('zhTW',['毒','精煉','驅散','聲音']),
    ('koKR',['독','음식','해제','소리']),
    ('itIT',['cibo','purifica','comodita','opacita']),
]:
    checks='; '.join("assert(#B:FindSettings("+repr(q)+")>0,'No finder match for "+loc+": "+q+"')" for q in queries)
    test('Multilingual SettingsFinder normalization '+loc,"playerClass='PALADIN'; local B=BuffTap; B:InitDB(); B:Options(); "+checks,locale=loc)

# Dictionary data properties, including appended definitions. No game actions involved.
dictionaries={};literal=r'"(?:\\.|[^"\\])*"';assignment=re.compile(r'\[('+literal+r')\]\s*=\s*('+literal+r')')
formatting=re.compile(r'%(?:[-+ #0]*\d*(?:\.\d+)?)?[cdiouxXeEfgGqs%]')
for loc in ALL_LOCALE_FILES:
    lua=LuaRuntime(unpack_returned_tuples=True);b=lua.table(locale=loc,Locales=lua.table());source=(ADDON/'Locales'/(loc+'.lua')).read_text(encoding='utf-8')
    lua.execute(source,'BuffTap',b);d=dict(b.Locales[loc].items());dictionaries[loc]=d
    seen=set()
    for m in assignment.finditer(source):
        k=lua.eval(m.group(1));assert k not in seen,(loc,'duplicate',k);seen.add(k)
    for k,v in d.items():
        assert formatting.findall(k)==formatting.findall(v),(loc,k,'format')
        assert '%1$' not in v and '%2$' not in v,(loc,k,'positional')
        for code in ('|r','|T','|t','|H','|h','|A','|a'):
            assert k.count(code)==v.count(code),(loc,k,code)
        assert len(re.findall(r'\|c[0-9a-fA-F]{8}',k))==len(re.findall(r'\|c[0-9a-fA-F]{8}',v)),(loc,k,'color')
    print('PASS Dictionary integrity',loc,len(d));tests.append('Dictionary integrity '+loc)
assert all(set(d)==set(dictionaries['deDE']) for d in dictionaries.values())
print('PASS Dictionary key parity');tests.append('Dictionary key parity')
print('LOCALIZATION_FINAL',len(tests),'PASS',len(failures),'FAIL')
if failures:raise SystemExit(1)

test('French UI can send English generated messages and buff names', """
local B=BuffTap
C_Spell.GetSpellName=function() return 'Marque du fauve' end
local def={name='Mark of the Wild',ranks={1126}}
assert(B:Text('Close')=='Fermer')
assert(B:BuffRequestText({def})=='Hi! Could I get Mark of the Wild, please? Thank you!')
assert(B:ManualThanksText({buffs={[1126]='Marque du fauve'}})=='Thank you for Mark of the Wild!')
assert(B:ManualThanksText({buffs={[999999]='Mystere'}})=='Thank you for the buff!')
B.db.thankMessage='Cheers for %s'
assert(B:ManualThanksText({buffs={[1126]='Marque du fauve'}})=='Cheers for Mark of the Wild')
B:SetChatLanguagePreference('addon')
assert(B:BuffRequestText({def}):find('Marque du fauve',1,true))
assert(B:ManualThanksText({buffs={[1126]='Marque du fauve'}})=='Cheers for Marque du fauve')
B:SetManualThanksMessage(''); assert(B:ManualThanksText({buffs={[1126]='Marque du fauve'}})=='Merci pour Marque du fauve !')
B.locale='enUS'
assert(B:BuffRequestText({def})=='Hi! Could I get Mark of the Wild, please? Thank you!')
""",locale='frFR')
