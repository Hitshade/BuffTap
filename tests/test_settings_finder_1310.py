from test_bufftap import test

# Exercise real option construction and route callbacks; no synthetic settings are clicked.
for cls in ('ROGUE','PALADIN','PRIEST','SHAMAN'):
    test('Finder routes preserve setup, spec, profile and values '+cls, "playerClass='"+cls+"'; local B=BuffTap; B:InitDB(); GetNumSpecGroups=function() return 1 end; B:SetSpecEnabled(true); B:SetEditSpec(2); B.editContexts=B.editContexts or {}; B.editContexts.weapons='party'; B.editContexts.consumables='raid'; B:Options(); local before=B:ExportSettings(); local profile=B.profileDB:GetCurrentProfile(); local seen={}; for _,e in ipairs(B:SettingsDestinations()) do assert(not seen[e.id],e.id); seen[e.id]=true; if B:SettingsDestinationApplies(e) then if e.anchor then assert(B:SettingsDestinationAnchor(e),'Missing anchor '..e.id..' / '..e.anchor) end; assert(B:OpenSettingsDestination(e.id),e.id); assert(B:ExportSettings()==before,'Saved values changed: '..e.id); assert(B.profileDB:GetCurrentProfile()==profile); assert(B:EditSpec()==2); assert(B:EditorContext('weapons')=='party' and B:EditorContext('consumables')=='raid') end end; assert(#B:SettingsDestinations()>150)")

test('Finder reflects the selected item setup instead of solo defaults',"""
local B=BuffTap; B.itemEditScopes={consumables='groups',weapons='groups'}
for id,key in pairs({['cons.rest']='consumablesPauseResting',['weap.rest']='weaponsPauseResting',['cons.hideempty']='consumableHideEmpty'}) do
  B.db[key]=false; B:SetEditorPreference(key,true)
  assert(B:SettingsResultValue({id=id})=='Current: On',id); assert(not B.db[key])
end
""")

QUERIES={
'oil dungeon':'weap.location', 'only raid weapon buff':'weap.location', 'town':'nearby.rest',
'hide nearby text':'look.nearby.quiet', 'bigger names':'look.nearby.font', 'stop ding':'sound.default',
'thank message':'thanks.message', 'ask party for buffs':'requests.group', 'food hover':'helpers.quick',
'restore dismissed buff':'helpers.restore','bring camp back':'camp.resume','cleanse in combat':'cleanse.self',
'tiny cleanse boxes':'cleanse.size','hunter wisdom':'groups.exceptions','use solo settings':'buffs.list',
'spec 2':'buffs.spec','tracking':'helpers.tracking','shared blacklist':'black.share','ammo 2000':'sup.stock','show debug':'diag.full',
'lock':'look.buff.position','unlock':'look.buff.position'}
for query,expected in QUERIES.items():
    test('Finder common intent '+query,"playerClass='PALADIN'; local B=BuffTap; B:InitDB(); B:Options(); local rows=B:FindSettings("+repr(query)+"); local found=false; for i=1,math.min(3,#rows) do if rows[i].entry.id=="+repr(expected)+" then found=true end end; assert(found,'Expected top-three destination '.."+repr(expected)+"); assert(#rows<=8)")

test('Feeding search opens the Hunter-only control before learning Feed Pet',"playerClass='HUNTER'; local B=BuffTap; B:InitDB(); B:Options(); local rows=B:FindSettings('feed pet'); assert(rows[1].entry.id=='helpers.petFeed'); assert(B:OpenSettingsDestination('helpers.petFeed')); assert(B.buffsHelpersView and B.helperWindow.petFeedCheck:IsShown()); playerClass='WARLOCK'; B:InitDB(); B.settingsIndex=nil; assert(not B:OpenSettingsDestination('helpers.petFeed'))")

test('Finder negative and ambiguous queries never act',"local B=BuffTap; B:Options(); local before=B:ExportSettings(); assert(#B:FindSettings('Bloodlust automation')==0); assert(#B:FindSettings('')==0); assert(#B:FindSettings('reset')>1); assert(#B:FindSettings('tank')>1); for _,row in ipairs(B:FindSettings('reset')) do assert(B:OpenSettingsDestination(row.entry.id)); assert(B:ExportSettings()==before) end")

test('Finder honors class applicability, not learned spells',"playerClass='ROGUE'; local B=BuffTap; B:InitDB(); B:Options(); assert(#B:FindSettings('cleanse combat')==0); assert(#B:FindSettings('hunter wisdom')==0); assert(not B:OpenSettingsDestination('groups.exceptions')); assert(B:OpenSettingsDestination('page.1')); assert(B.buffsHelpersView==true); playerClass='PRIEST'; B.settingsIndex=nil; assert(#B:FindSettings('cleanse combat')>0)")

test('Finder and shortcuts refuse combat and preserve normal binding',"local B=BuffTap; B:Options(); local before=B:ExportSettings(); local key=B.db.keys; combat=true; assert(not B:OpenSettingsDestination('helpers.quick')); B.options.nearbyLookLink.scripts.OnClick(); B.options.nearbySettingsLink.scripts.OnClick(); assert(B:ExportSettings()==before and B.db.keys==key); combat=false; B.options.nearbyLookLink.scripts.OnClick(); assert(B.options.activeTab==8 and B.options.appearanceView=='nearby'); B.options.nearbySettingsLink.scripts.OnClick(); assert(B.options.activeTab==4); B.options.hoverChoiceLink.scripts.OnClick(); assert(B.options.activeTab==9)")

test('Finder Back restores the previous view without restoring settings',"local B=BuffTap; B:Options(); local f=B.options; f.selectTab(8); B:SetAppearanceView('camp'); B:OpenSettingsDestination('helpers.quick'); B.db.helperQuick=true; f.settingsBackButton.scripts.OnClick(); assert(f.activeTab==8 and f.appearanceView=='camp'); assert(B.db.helperQuick==true and not f.settingsBackButton:IsShown())")

test('Finder keyboard, Escape and popup lifecycle',"local B=BuffTap; B:Options(); local f=B.options; local box=f.settingsSearch; local focus=true; box.HasFocus=function() return focus end; box.ClearFocus=function() focus=false end; box:SetText('sound'); box.scripts.OnTextChanged(); assert(f.settingsResults:IsShown()); local rows=f.settingsResults.matches; assert(#rows>1); box.scripts.OnArrowPressed(box,'DOWN'); assert(f.settingsResults.selected==2); local id=rows[2].entry.id; local before=B:ExportSettings(); box.scripts.OnEnterPressed(); assert(B:ExportSettings()==before and not f.settingsResults:IsShown() and not focus); focus=true; box:SetText('tracking'); box.scripts.OnTextChanged(); box.scripts.OnEscapePressed(); assert(box:GetText()=='' and not focus and not f.settingsResults:IsShown()); focus=true; box:SetText('sound'); box.scripts.OnTextChanged(); f:Hide(); assert(not f.settingsResults:IsShown() and not f.settingsBackButton:IsShown())")

test('My buffs light uses active choices, not edited ones',"local B=BuffTap; B:Options(); IsInGroup=function() return false end; IsInRaid=function() return false end; B:SyncSituation(); for _,b in ipairs(B:ClassList()) do if not b.singleKey then B:SetSituationValue('solo','buffs','buffs',false,b.key) end end; B:SyncSituation(); assert(not B:NavStatus(1)); B:SetSituationValue('party','buffs','buffs',true,'motw'); B.editContexts.buffs='party'; B:Options(); assert(not B:NavStatus(1),'Editing Party must not light the active Solo setup'); B:SetSituationValue('solo','buffs','buffs',true,'motw'); B:SyncSituation(); assert(B:NavStatus(1)); B.db.enabled=false; assert(not B:NavStatus(1))")

test('Dismiss help reflects selected duration without altering recovery',"local B=BuffTap; B.db.helperDismissMinutes=10; assert(B:DismissHelpText():find('10',1,true)); B.db.helperDismissMinutes=0; assert(B:DismissHelpText():find('zone change',1,true)); B:Options(); assert(B.helperWindow.restoreButton and B.options.supplyRestore and B.options.campingResume)")

for loc in ('deDE','esES','frFR','ptBR','ruRU','zhCN','zhTW','koKR','itIT'):
    test('Finder localized labels and English fallback '+loc, "local B=BuffTap; B:Options(); assert(B:Text('Find a setting')~='Find a setting'); local query=B:Text('Hide idle and paused text'); local rows=B:FindSettings(query); assert(rows[1].entry.id=='look.nearby.quiet'); assert(B:FindSettings('food hover')[1].entry.id=='helpers.quick'); for _,e in ipairs(B:SettingsDestinations()) do if e.note then assert(B:Text(e.note)~=e.note,e.note) end end",locale=loc)

test('Finder Latin case and accent normalization',"local B=BuffTap; B:Options(); assert(B:FindSettings('ÖL DUNGEON')[1].entry.id=='weap.location')",locale='deDE')


test('Sidebar navigation releases search focus and restores normal navigation',"local B=BuffTap; B:Options(); local f=B.options; local focus=true; f.settingsSearch.HasFocus=function() return focus end; f.settingsSearch.ClearFocus=function() focus=false end; f.settingsSearch:SetText('sound'); f.settingsSearch.scripts.OnTextChanged(); f.tabs[4].scripts.OnClick(); assert(not focus and not f.settingsResults:IsShown() and f.activeTab==4)")


# Review regressions: these use public construction, navigation and capability paths.
test('Shaman SmartShift is searchable before Ghost Wolf is learned',"playerClass='SHAMAN'; local B=BuffTap; B:InitDB(); B:Options(); local found=false; for _,row in ipairs(B:FindSettings('ghost wolf form')) do if row.entry.id=='buffs.form' then found=true end end; assert(found); assert(B:OpenSettingsDestination('buffs.form'))")

for cls in ('WARRIOR','ROGUE','PRIEST','SHAMAN'):
    test('Nearby search follows actual class capabilities '+cls,"playerClass='"+cls+"'; local B=BuffTap; B:InitDB(); B:Options(); local caps=B:NearbyCapabilities(); local rules={['nearby.buff']='buffs',['nearby.rest']='actions',['nearby.short']='short',['nearby.rank']='upgrades',['nearby.favor']='buffs',['nearby.mana']='actions',['nearby.pvp']='actions'}; for _,e in ipairs(B:SettingsDestinations()) do if rules[e.id] then assert(B:SettingsDestinationApplies(e)==(caps[rules[e.id]]==true),e.id) end end")

test('Hint belongs to search box; sections and tray use precise anchors',"local B=BuffTap; B:Options(); local f=B.options; assert(f.campingTrayButton and f.cleanseTypesAnchor and B.helperWindow.requestBuffsAnchor); local expected={['camp.tray']=f.campingTrayButton,['cleanse.types']=f.cleanseTypesAnchor,['requests.buffs']=B.helperWindow.requestBuffsAnchor}; for _,e in ipairs(B:SettingsDestinations()) do if expected[e.id] then assert(B:SettingsDestinationAnchor(e)==expected[e.id],e.id) end end; B:OpenSettingsDestination('helpers.quick'); assert(not f.settingsNoticePanel:IsShown(),'Generic notes should not cover the page'); f.tabs[4].scripts.OnClick(); assert(not f.settingsBack and not f.settingsBackButton:IsShown() and not f.settingsNoticePanel:IsShown())")

test('Bare numbers do not change ranking or get written into settings',"local B=BuffTap; B:Options(); local before=B:ExportSettings(); for _,q in ipairs({'ammo','spec','icon size'}) do local one=B:FindSettings(q); local two=B:FindSettings(q..' 7319'); assert(#one==#two); for i,row in ipairs(one) do assert(row.entry.id==two[i].entry.id) end end; assert(B:ExportSettings()==before)")

test('Localized class names supply aliases without Hunter-only tuning',"playerClass='PALADIN'; LOCALIZED_CLASS_NAMES_MALE={HUNTER='Jäger',WARRIOR='Krieger'}; local B=BuffTap; B:InitDB(); B:Options(); local found=false; for _,row in ipairs(B:FindSettings('Jäger wisdom')) do if row.entry.id=='groups.exceptions' then found=true end end; assert(found)")

for loc in ('deDE','esES','frFR','ptBR','ruRU','zhCN','zhTW','koKR','itIT'):
    test('Every finder label and note has a translation '+loc,"local B=BuffTap; B:Options(); local dict=B.Locales[B.locale]; local pages,views=B:SettingsFinderLabels(); for _,v in pairs(pages) do assert(dict[v],v) end; for _,v in pairs(views) do assert(dict[v],v) end; for _,e in ipairs(B:SettingsDestinations()) do assert(dict[e.title],e.title); if e.note then assert(dict[e.note],e.note) end end; B.db.helperDismissMinutes=10; assert(B:DismissHelpText():find('10',1,true))",locale=loc)


test('Search placeholder is drawn on its edit box, above the opaque field',"local make=CreateFrame; CreateFrame=function(...) local frame=make(...); local font=frame.CreateFontString; frame.CreateFontString=function(parent,...) local label=font(parent,...); label.GetParent=function() return parent end; return label end; return frame end; local B=BuffTap; B:Options(); assert(B.options.settingsSearchHint:GetParent()==B.options.settingsSearch)")


for query,expected in [('weapon instances','weap.location'),('stock threshold 1750','sup.stock'),('whisper thanks','thanks.message'),('decurse grid spacing','cleanse.spacing')]:
    test('Finder unseen phrasing '+query,"local B=BuffTap; B:Options(); local found=false; for _,row in ipairs(B:FindSettings("+repr(query)+")) do if row.entry.id=="+repr(expected)+" then found=true end end; assert(found)")


for cls in ('WARRIOR','ROGUE','PALADIN','PRIEST','SHAMAN','MAGE','WARLOCK','HUNTER','DRUID'):
    test('All helped controls have explicit finder coverage '+cls,"playerClass='"+cls+"'; local B=BuffTap; B:InitDB(); B:Options(); local missing,count=B:SettingsHelpCoverage(); assert(count>100); assert(#missing==0,table.concat(missing,' / '))")

for loc in ('deDE','esES','frFR','ptBR','ruRU','zhCN','zhTW','koKR','itIT'):
    test('Localized help coverage '+loc,"local B=BuffTap; B:Options(); local missing=B:SettingsHelpCoverage(); assert(#missing==0,table.concat(missing,' / '))",locale=loc)

test('New unmapped setting is caught instead of silently dropped',"local B=BuffTap; B:Options(); local extra=CreateFrame('Button',nil,B.options.pages[4]); B.refinedUI.help(extra,'A genuinely new setting','Future control'); local missing=B:SettingsHelpCoverage(); assert(#missing==1 and missing[1]=='A genuinely new setting'); extra.searchCoverageExclusion='Deliberate test-only diagnostic control, not a setting.'; assert(#B:SettingsHelpCoverage()==0)")

test('Search navigation clears its guard even when the target page errors',"local B=BuffTap; B:Options(); local f=B.options; local original=f.selectTab; f.selectTab=function() error('test navigation failure') end; local ok,err=pcall(function() B:OpenSettingsDestination('helpers.quick') end); assert(not ok and tostring(err):find('test navigation failure',1,true)); assert(f.finderNavigating==nil and not f.settingsBack); f.selectTab=original; assert(B:OpenSettingsDestination('helpers.quick')); f.tabs[4].scripts.OnClick(); assert(not f.settingsBack)")

test('Meaningful notes clear targets across scales; unknown layout hides safely',"local B=BuffTap; B:Options(); local f=B.options; local panel=f.settingsNoticePanel; f.GetTop=function() return 900 end; f.GetBottom=function() return 0 end; f.GetEffectiveScale=function() return 1 end; panel.SetPoint=function(self,point) self.position=point end; panel.GetEffectiveScale=function() return 1 end; panel.GetTop=function(self) return self.position=='TOPLEFT' and 668 or 100 end; panel.GetBottom=function(self) return self.position=='TOPLEFT' and 610 or 42 end; local anchor={GetTop=function() return 216 end,GetBottom=function() return 190 end,GetEffectiveScale=function() return 1 end}; assert(B:PlaceSettingsNotice(anchor) and panel.position=='TOPLEFT'); anchor.GetTop=function() return 700 end; anchor.GetBottom=function() return 680 end; assert(B:PlaceSettingsNotice(anchor) and panel.position=='BOTTOMLEFT'); anchor.GetTop=function() return 108 end; anchor.GetBottom=function() return 95 end; anchor.GetEffectiveScale=function() return 2 end; assert(B:PlaceSettingsNotice(anchor) and panel.position=='TOPLEFT'); anchor.GetTop=function() return 900 end; anchor.GetBottom=function() return 0 end; anchor.GetEffectiveScale=function() return 1 end; assert(not B:PlaceSettingsNotice(anchor)); anchor.GetTop=function() return nil end; assert(not B:PlaceSettingsNotice(anchor) and not panel:IsShown())")

test('Result values read edited setup and settings live without changing them',"local B=BuffTap; GetNumSpecGroups=function() return 1 end; B:Options(); local entries={}; for _,e in ipairs(B:SettingsDestinations()) do entries[e.id]=e end; B:SetSpecEnabled(true); B:SetEditSpec(2); B.itemEditScopes={weapons='instances'}; B:Options(); assert(B:SettingsResultValue(entries['weap.location'])==B:Text('Editing %s: %s',B:Text('Spec %d',2),B:Text('Dungeons and raids'))); B:SetSpecEnabled(false); B.itemEditScopes={weapons='everywhere'}; B:Options(); assert(B:SettingsResultValue(entries['weap.location']):find(B:Text('Solo'),1,true)); B.db.helperQuick=false; assert(B:SettingsResultValue(entries['helpers.quick'])==B:Text('Current: %s',B:Text('Off'))); B.db.helperQuick=true; assert(B:SettingsResultValue(entries['helpers.quick'])==B:Text('Current: %s',B:Text('On'))); assert(B:SettingsResultValue(entries['thanks.message'])==nil)")

test('Slash find opens and focuses search only outside combat',"local B=BuffTap; B:Options(); local f=B.options; local box=f.settingsSearch; local focus=false; box.SetFocus=function() focus=true end; box.ClearFocus=function() focus=false end; box.HasFocus=function() return focus end; local before=B:ExportSettings(); SlashCmdList.BUFFTAP('find oil dungeon'); assert(focus and box:GetText()=='oil dungeon' and f.settingsResults:IsShown()); assert(f.settingsResults.matches[1].entry.id=='weap.location'); assert(B:ExportSettings()==before); combat=true; local text=box:GetText(); SlashCmdList.BUFFTAP('find sound'); assert(box:GetText()==text); assert(not B:OpenSettingsSearch('food')); combat=false; B:CloseSettingsFinder(true)")


for loc in ('enUS','deDE','frFR'):
    test('How to buff advertises finder without changing setup '+loc,"local B=BuffTap; local before=B:ExportSettings(); B:ShowWelcome(true); assert(B.welcome.hint.text:find('/bt find',1,true)); assert(B:ExportSettings()==before)",locale=loc)


test('Lazy blessing menus and appearance previews retain help coverage',"playerClass='PALADIN'; local B=BuffTap; B:InitDB(); B:Options(); local pick=B.options.blessingRows[1].pick; pick.disabled=false; pick.scripts.OnClick(pick); assert(B.options.blessingMenu); B:PreviewAppearance(); local missing=B:SettingsHelpCoverage(); assert(#missing==0,table.concat(missing,' / '))")

test('Setup value preview explicitly names the edited spec',"local B=BuffTap; GetNumSpecGroups=function() return 1 end; B:SetSpecEnabled(true); B:SetEditSpec(2); B:Options(); local entry; for _,e in ipairs(B:SettingsDestinations()) do if e.id=='weap.location' then entry=e end end; local before=B:ExportSettings(); assert(B:SettingsResultValue(entry):find(B:Text('Spec %d',2),1,true)); assert(B:ExportSettings()==before)")
