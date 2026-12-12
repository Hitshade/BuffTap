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

# Cold load must resolve the preference before dictionaries and cached navigation labels.
for client,choice,expected in [
    ('frFR','enUS','enUS'),('frFR','auto','frFR'),('enGB','auto','enUS'),
    ('esMX','auto','esES'),('ptPT','auto','ptBR'),('deDE','invalid','deDE'),
    ('ruRU','auto','ruRU'),('zhCN','auto','zhCN'),('zhTW','auto','zhTW'),
    ('koKR','auto','koKR'),('itIT','auto','itIT'),('zhCN','enUS','enUS'),
]:
    lua=LuaRuntime(unpack_returned_tuples=True);lua.execute((ROOT/'tests/mock.lua').read_text(encoding='utf-8'))
    lua.execute("GetLocale=function() return '"+client+"' end; BuffTapProfiles={global={languageOverride='"+choice+"'}}")
    ns=lua.table()
    for name in (ADDON/'BuffTap.toc').read_text(encoding='utf-8').splitlines():
        if name.strip().endswith('.lua'):lua.execute((ADDON/name.strip()).read_text(encoding='utf-8-sig'),'BuffTap',ns)
    lua.execute("BuffTap:InitDB(); BuffTap:Options(); assert(BuffTap.locale=='"+expected+"')")
    want_cjk='true' if (client in ('zhCN','zhTW','koKR') or expected in ('zhCN','zhTW','koKR')) else 'false'
    lua.execute("assert(BuffTap.OptionsTheme.usingNativeCJKFont=="+want_cjk+",'Expected usingNativeCJKFont=="+want_cjk+" for "+client+"/"+choice+"')")
    if choice=='enUS':lua.execute("assert(BuffTap.options.tabs[15].text=='Supplies'); assert(BuffTap:Text('Supplies')=='Supplies')")
    print('PASS Cold-load language',client,choice,expected);tests.append('Cold-load language '+client+choice)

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
