# Findings of the beta21 review, and what earlier 1.36.0 reviews had left for later.
from test_places_review19 import WEAPON
from test_places import GEAR
from test_bufftap import test
def t(name,code): test('Final polish: '+name,GEAR+code)
ROGUE=WEAPON+r"""
playerClass='ROGUE'; local two=C_Item.GetWeaponEnchantInfo
off={}; C_Item.GetWeaponEnchantInfo=function(slot) if slot==0 then return two(0) end; local out={}; for _,e in ipairs(off) do if e.till>now then out[#out+1]={hasEnchant=true,enchantType=e.kind,enchantID=e.id,timeLeft=(e.till-now)*1000} end end; return out end
local info,spell=C_Item.GetItemInfo,C_Item.GetItemSpell; SPELL={[226374]=458821,[6947]=8679}
C_Item.GetItemInfo=function(id) return 'Item '..id,nil,1,1,1,'','',1,'',777 end; C_Item.GetItemSpell=function(id) if SPELL[id] then return 'Use',SPELL[id] end; return spell(id) end
for _,c in ipairs(B.CoatingChoices) do for _,p in ipairs(c.items) do SPELL[p[1]]=p[2] end end
for _,id in ipairs({226374,6947}) do CLASS[id]=0; COUNT[id]=5 end; UnitLevel=function() return 60 end
B.db.weaponReminder=true; B.db.weaponApply=true; B.db.weaponChoices={main='occult-poison'}; B.db.weaponCoatings={}; B.db.weaponReplace=false; B.db.weaponOffHand=false; B.db.placeEnabled=false; gear[17]=LINK(700,2)
OIL=B:CoatingChoice('wizard-oil'); OILID=OIL.items[1][1]; COUNT[OILID]=5; CLASS[OILID]=0; ENCH=OIL.enchants[1]
function put2(kind,id,secs) for i=#off,1,-1 do if off[i].kind==kind then table.remove(off,i) end end; if id then off[#off+1]={kind=kind,id=id,till=now+secs} end end
function pick() B.weaponPending=nil; local a=B:SelectWeaponReminder(); return a and (a.preference or 'any'),a end
function shown() B.weaponPending=nil; B:Refresh(true); local a=B.action; return a and a.source=='weapon-reminder' and a.preference or nil end
"""
def w(name,code): test('Final polish: '+name,ROGUE+code)
w('a chosen oil is safe from a poison of its slot, with and without an imbue',"""
B.db.weaponCoatings={main='wizard-oil'}; for _,replace in ipairs({false,true}) do B.db.weaponReplace=replace
 for _,imbue in ipairs({false,true}) do put(3,imbue and 623 or nil,3600); put(2,ENCH,3600); assert(pick()==nil,tostring(pick())); assert(shown()==nil) end end
put(2); assert(pick()=='wizard-oil'); put(3); assert(pick()=='wizard-oil')
""")
w('an empty slot gets its poison although an imbue is active',"""
put(3,623,3600); assert(pick()=='occult-poison'); local _,a=pick(); assert(not a.manual and a.itemID==226374 and B:ValidateWeaponReminder(a)); put(2,7542,3600); assert(not B:ValidateWeaponReminder(a)); put(3); assert(pick()==nil,'already on'); put(2); assert(pick()=='occult-poison')
""")
w('the poison is renewed when it runs low and other effects need permission',"""
put(2,7542,3600); assert(pick()==nil); put(2,7542,30); local k,a=pick(); assert(k=='occult-poison' and a.needState=='expiring'); put(2,7255,3600); assert(pick()==nil); B.db.weaponReplace=true; k,a=pick(); assert(k=='occult-poison' and not a.manual)
put(2,ENCH,3600); k,a=pick(); assert(k=='occult-poison' and not a.manual); B.db.weaponReplace=false; assert(pick()==nil)
""")
w('unknown and unreadable enchants are left alone',"""
put(2,99999,3600); assert(pick()==nil); B.db.weaponReplace=true; local k,a=pick(); assert(a and a.manual); C_Item.GetWeaponEnchantInfo=function() return {{hasEnchant=true,enchantType=2,enchantID='x',timeLeft=5}} end; assert(pick()==nil)
""")
w('with both chosen the oil always comes first and they never take turns',"""
B.db.weaponCoatings={main='wizard-oil'}; assert(pick()=='wizard-oil' and shown()=='wizard-oil'); put(2,7542,3600); assert(pick()==nil,'the poison may run out'); B.db.weaponReplace=true; local k,a=pick(); assert(k=='wizard-oil' and not a.manual and B:ValidateWeaponReminder(a)); put(2,ENCH,3600); assert(pick()==nil); put(2); assert(pick()=='wizard-oil')
B.db.weaponCoatings={}; assert(pick()=='occult-poison')
""")
w('an imbue poison and an oil are separate and the hands do not mix',"""
B.db.weaponChoices={main='instant-poison'}; B.db.weaponCoatings={main='wizard-oil'}; put(2,ENCH,3600); assert(pick()=='instant-poison'); put(3,623,3600); put(2); assert(pick()=='wizard-oil')
put(2,7542,3600); put(3); assert(pick()=='instant-poison','a coating poison says nothing about the imbue')
B.db.weaponOffHand=true; B.db.weaponMainHand=false; B.db.weaponChoices={off='occult-poison'}; B.db.weaponCoatings={main='wizard-oil'}; put(2,ENCH,3600); local k,a=pick(); assert(k=='occult-poison' and a.slot==17); put2(3,623,3600); k,a=pick(); assert(k=='occult-poison' and a.slot==17); put2(2,7542,3600); assert(pick()==nil)
B.db.weaponCoatings={off='wizard-oil'}; put2(2); k,a=pick(); assert(k=='wizard-oil' and a.slot==17); put2(2,ENCH,3600); B.db.weaponReplace=true; assert(pick()==nil)
""")
w('a rule for the coating slot also holds the everyday poison',"""
B.PlaceOwns=function(_,e) return e=='weapon-coating' end; put(3,623,3600); assert(pick()==nil); B.PlaceOwns=function(_,e) return e=='weapon-imbue' end; assert(pick()=='occult-poison')
""")
test('Final polish: a coating rule renews its own effect in the last minute only',WEAPON+"""
local c=B:CoatingChoice('wizard-oil'); local id=c.items[1][1]; CLASS[id]=0; COUNT[id]=3; put(2,c.enchants[1],200); local r=rule(id); assert(status(r)=='active'); advance(140); assert(icon() and icon().item==id,status(r)); B:RemovePlaceRule(r.id)
put(2,7542,30); r=rule(id); assert(not icon() and status(r)=='active'); B:RemovePlaceRule(r.id); put(2,2685,50); r=rule(23123); assert(icon(),status(r))
""")
SOUND="""
local plays=0; local real=B.PlayAlert; B.PlayAlert=function(self,kind,...) local ok=real(self,kind,...); if ok then plays=plays+1 end; return ok end
PlaySoundFile=function() return true end; PlaySound=function() return true end; B.db.sound=true; B.db.placeSoundEnabled=true; B.db.soundInterval=5; for _,id in ipairs({13457,6372}) do CLASS[id]=0; COUNT[id]=1 end
"""
t('a sound the pause between sounds held back does not silence the next reminder',SOUND+"""
B.lastAlertSound=now+3; B.db.placeEnabled=true; local r=assert(B:AddPlaceItem(6372)); r.places={'all'}; r.state='any'; B:PlaceRulesChanged(r.id); advance(4); assert(icon() and plays==0,B.placeStatus[r.id]); advance(5); B:EvaluatePlaces(); assert(plays==1,plays); advance(20); B:EvaluatePlaces(); assert(plays==1)
""")
t('a rule hidden from the main reminder does not keep the sound run open',"""
B.placeVisits={}; B.placeQueueDue={{kind='wear',slot=13}}; assert(B:PlaceQueueAlert()); assert(B:PlaceQueueAlert(),'not played yet'); B:PlaceQueueAlert(true); assert(not B:PlaceQueueAlert()); B:PlaceQueueUnseen(); advance(4); B.placeQueueDue={{kind='wear',slot=14}}; assert(B:PlaceQueueAlert())
""")
USE="""
CLASS[888]=0; COUNT[888]=1; C_Item.GetItemSpell=function(id) if id==888 then return 'Trick',4242 end end; B.db.placeEnabled=true; local r=assert(B:AddPlaceItem(888)); r.places={'all'}; B:PlaceRulesChanged(r.id); advance(5); assert(icon() and icon().item==888)
function st() return B.placeStatus[r.id] end
"""
t('an item that never shows an effect is offered less and less often',USE+"""
B:PlaceUsed(icon()); advance(2.5); assert(st()=='due'); B:PlaceUsed(icon()); advance(5); assert(not icon() and st()=='soon'); advance(8); assert(icon()); B:PlaceUsed(icon()); advance(15); assert(not icon()); advance(9); assert(icon())
""")
t('gear comes off even when the game stops naming its zone',"""
on('argent','auto'); go('Eastern Plaguelands'); advance(14); assert(worn(14)==12846); NAMES={}; C_Map.GetAreaInfo=function() end; B.placeAreaNames=nil; B.placeBiomeCache=nil; go('Nowhere Listed'); advance(14); assert(worn(14)==501)
""")
t('a place the game never named is asked about less and less often',"""
C_Map.GetAreaInfo=function() end; B.placeAreaNames=nil; on('argent','auto'); go('Nowhere Listed'); advance(200); local n=0; local real=B.PlaceActions; B.PlaceActions=function(...) n=n+1; return real(...) end; advance(60); assert(n<=4,n)
""")
t('the first automatic rule also waits out a border just crossed',"""
zone='Eastern Plaguelands'; BuffTapHandle=nil; B.placeBorderAt=now; on('argent','auto'); advance(6); assert(worn(14)==501); advance(6); assert(worn(14)==12846)
""")
t('a settled first automatic rule still starts at once',"""
zone='Eastern Plaguelands'; B.placeBorderAt=now-60; on('argent','auto'); advance(5); assert(worn(14)==12846)
""")
t('place names with special signs stay apart and old keys still work',"""
zone='Foo>Bar'; sub='Camp'; local ctx=B:PlaceContext(); local key=B:PlaceSpotKey(); assert(B:PlaceMatches(key,ctx) and B:PlaceMatches('spot:Foo>Bar>Camp',ctx)==nil and B:PlaceName(key)=='Camp (Foo>Bar)',B:PlaceName(key)); zone='FooBar'; ctx=B:PlaceContext(); assert(not B:PlaceMatches(key,ctx)); assert(B:PlaceSpotKey()=='at:FooBar>Camp' and B:PlaceMatches('spot:FooBar>Camp',ctx))
""")
t('a shared rule whose exceptions are incomplete is switched off',"""
B.db.placeRules={{id=1,slot=13,items={12846},places={'all'},except={[1]='rest',[3]='raids'}},{id=2,slot=13,items={12846},places={'all'},except={'rest','raids'}}}; local long={}; for i=1,61 do long[i]='zone:'..i end; B.db.placeRules[3]={id=3,slot=13,items={12846},places={'all'},except=long}
B:InitPlaces(); assert(not B.db.placeRules[1].enabled and B.db.placeRules[2].enabled and not B.db.placeRules[3].enabled)
""")
t('someone who never finished the guide still hears about Situational',"""
local g=B.profileDB.global; g.cardIntroSeen=true; B.db.placeEnabled=false; B.db.placeRules={}; B.db.welcomeSeen=nil; B.db.onboardingVersion=nil; g.placeIntroSeen=nil; g.characterSetups=nil; g.patchNotesSeen='1.35.1'; assert(B:OnboardingPending()); assert(not B:PlaceIntroPending() and not g.placeIntroSeen); B.db.welcomeSeen=true; assert(B:PlaceIntroPending())
g.patchNotesSeen=nil; B.db.welcomeSeen=nil; B.profileDB.sv.profileKeys={Me='x'}; assert(not B:PlaceIntroPending() and g.placeIntroSeen,'a new install has the guide')
""")
t('a scroll and an elixir of one stat share a turn',"""
local by={}; for _,f in ipairs(B.ConsumableFamilies) do if f.parent then by[f.items[1].id]=f end end
for _,id in ipairs({3012,13452,2454}) do CLASS[id]=0; COUNT[id]=1 end; B.db.placeEnabled=true
local e=assert(B:AddPlaceItem(13452)); e.places={'all'}; local s=assert(B:AddPlaceItem(3012)); s.places={'all'}; local o=assert(B:AddPlaceItem(2454)); o.places={'all'}; B:SyncPlaces(); advance(4)
assert(icon().item==13452 and B.placeStatus[s.id]=='waiting' and B.placeStatus[o.id]=='due',B.placeStatus[s.id]); B:RemovePlaceRule(s.id); advance(4); assert(B:PlaceHolds(by[3012]) and not B:PlaceHolds(by[1181])); B:MovePlaceRule(o.id)
""")
t('rules can be copied from another character where they fit',"""
playerClass='PRIEST'; for _,id in ipairs({6947,274947}) do CLASS[id]=0 end; local g=B.profileDB.global; g.cardIntroSeen=true; g.characterSetups={Default={['Alt - Realm']={class='ROGUE',settings={placeRules={
 {id=1,kind='use',items={6947},places={'all'}},{id=2,slot=13,items={11122},places={'all'},state='riding',how='auto'},{id=3,kind='use',items={6372},places={'all'}},{id=4,kind='spell',spell='fearward',places={'all'}},{id=5,kind='fishing',wait=120,places={'all'}}}}}}}
local list=B:PlaceRuleSources(); assert(#list==1 and list[1].name=='Alt'); on('argent'); local before=#B.db.placeRules; local n=B:CopyPlaceRulesFrom('Alt - Realm'); assert(n>=3 and #B.db.placeRules==before+n,n); local ids={}; for _,r in ipairs(B.db.placeRules) do assert(not ids[r.id] and not (r.items or {})[1]~=6947); ids[r.id]=true; assert(r.items[1]~=6947) end
assert(B:CopyPlaceRulesFrom('Alt - Realm')==0); combat=true; assert(B:CopyPlaceRulesFrom('Alt - Realm')==0)
""")
t('other characters appear in the list of rules to add',"""
B.profileDB.global.characterSetups={Default={['Alt - Realm']={class='ROGUE',settings={placeRules={{id=2,slot=13,items={11122},places={'all'},state='riding'}}}}}}; B:Options(); B.options.selectTab(16); B:UpdatePlacePage(); local f=B.options; f.placePreset.scripts.OnClick(f.placePreset); assert(B:CopyPlaceRulesFrom('Alt - Realm')==1)
""")

# ---- beta22 review ----
USE+="""
function ev(name,a,b,c) BuffTapEventFrame.scripts.OnEvent(BuffTapEventFrame,name,a,b,c,name=='UNIT_SPELLCAST_SENT' and ... or nil) end
function sent(guid,spell) EVENT('UNIT_SPELLCAST_SENT','player','Me',guid,spell or 4242) end
function ok(guid,spell) EVENT('UNIT_SPELLCAST_SUCCEEDED','player',guid,spell or 4242) end
function press(inside) local f=use(); f.scripts.PreClick(f,'LeftButton'); if inside then inside() end; f.scripts.PostClick(f,'LeftButton') end
"""
USE=USE.replace("function ev(name,a,b,c) BuffTapEventFrame.scripts.OnEvent(BuffTapEventFrame,name,a,b,c,name=='UNIT_SPELLCAST_SENT' and ... or nil) end\n","function EVENT(...) B.events.scripts.OnEvent(B.events,...) end\n")
t('another cast of the same spell after the click proves nothing',USE+"""
press(); sent('unrelated'); ok('unrelated'); advance(1); assert(st()=='using',st()); advance(2); assert(st()=='due' and icon())
""")
t('another cast of the same spell in the same moment before the click proves nothing',USE+"""
sent('early'); ok('early'); press(); advance(3); assert(st()=='due',st()); sent('early2'); press(function() ok('early2') end); advance(3); assert(st()~='done',st())
""")
t('the cast a click sent settles it, before or after the click ends',USE+"""
press(function() sent('mine') end); ok('other'); advance(1); assert(st()=='using'); ok('mine'); advance(1); assert(st()=='done',st())
""")
t('a success the game reports during the click counts',USE+"""
press(function() sent('mine'); ok('mine') end); advance(1); assert(st()=='done',st())
""")
t('without a cast ID only the stack or the effect proves a use',USE+"""
press(function() EVENT('UNIT_SPELLCAST_SENT','player','Me',nil,4242); EVENT('UNIT_SPELLCAST_SUCCEEDED','player',nil,4242) end); advance(3); assert(st()=='due',st()); COUNT[888]=3; B:EvaluatePlaces(); press(); COUNT[888]=2; advance(3); assert(st()=='done',st())
""")
t('a click the game refused is offered again',USE+"""
press(function() sent('mine') end); EVENT('UNIT_SPELLCAST_FAILED','player','mine',4242); advance(3); assert(st()=='due',st())
""")
t('a refused click leaves nothing open for later casts',USE+"""
local f=use(); f.scripts.PreClick(f,'LeftButton'); f.scripts.PostClick(f,'LeftButton'); assert(not B.placeClick); f.scripts.PreClick(f,'RightButton'); assert(not B.placeClick)
""")
MAINUSE=USE+"""
for _,def in ipairs(B.Buffs) do B.db.buffs[def.key]=false end; B.db.keys={'MOUSEWHEELDOWN'}; B.button.attrs['state-safety']='ready'; r.how='queue'; B:PlaceRulesChanged(r.id); advance(3); assert(B.action and B.action.source=='place',B.reason)
function key(inside) local b=B.button; b.scripts.PreClick(b,'LeftButton',true); if inside then inside() end; b.scripts.PostClick(b,'LeftButton',true); b.scripts.PreClick(b,'LeftButton',false); b.scripts.PostClick(b,'LeftButton',false) end
"""
t('main reminder: only its own cast settles the item',MAINUSE+"""
key(); sent('unrelated'); ok('unrelated'); advance(1); assert(st()=='using'); advance(3); assert(st()=='due' and B.action,st()); key(function() sent('mine') end); ok('mine'); advance(1); assert(st()=='done',st())
""")
t('main reminder: one cast does not use up the next item',MAINUSE+"""
CLASS[889]=0; COUNT[889]=1; local real=C_Item.GetItemSpell; C_Item.GetItemSpell=function(id) if id==889 then return 'Trick',4242 end return real(id) end; local two=assert(B:AddPlaceItem(889)); two.places={'all'}; two.how='queue'; B:PlaceRulesChanged(two.id); advance(3)
key(function() sent('mine') end); ok('mine'); advance(3); assert(st()=='done' and B.placeStatus[two.id]=='due' and B.action.place.item==889,B.placeStatus[two.id])
""")
# Places
SPOT="""
zone='Foo>Bar'; sub='Camp'; B.placeBiomeCache=nil; local key=B:PlaceSpotKey()
local function at(z,s) go('Elsewhere'); sub=nil; advance(13); zone=z; sub=s; B.placeBiomeCache=nil; go(z); advance(14) end
local r=on('argent','auto'); r.except=nil
local function places(p,e) r.places=p; r.except=e; B:SyncPlaces(); local n=B.db.placeRules[1]; r=n end
"""
t('an exact spot never matches a place whose name looks like its code',SPOT+"""
places({key}); at('Foo%3EBar','Camp'); assert(worn(14)==501,'wrong place'); at('Foo>Bar','Camp'); assert(worn(14)==12846); at('Foo>Bar','Camp%'); assert(worn(14)==501)
""")
t('an older key that could mean two places never equips by itself',SPOT+"""
places({'spot:Foo%3EBar>Camp'}); at('Foo%3EBar','Camp'); assert(worn(14)==501); at('Foo>Bar','Camp'); assert(worn(14)==501); assert(B:PlaceMatches('spot:Foo%3EBar>Camp',B:PlaceContext())==nil)
""")
t('an older exception that could mean two places holds in both',SPOT+"""
places({'all'},{'spot:Foo%3EBar>Camp'}); at('Foo%3EBar','Camp'); assert(worn(14)==501); at('Foo>Bar','Camp'); assert(worn(14)==501); at('Foo>Bar','Dock'); assert(worn(14)==12846)
""")
t('an exact exception holds in its own place only',SPOT+"""
places({'all'},{key}); at('Foo>Bar','Camp'); assert(worn(14)==501); at('Foo%3EBar','Camp'); assert(worn(14)==12846)
""")
t('every spot name keeps its own key',"""
local names={'A','A>B','A%B','A%3EB','A%25B','A%253EB','%','>','%3E'}; local keys={}
for _,z in ipairs(names) do for _,s in ipairs(names) do if z~=s then zone=z; sub=s; B.placeBiomeCache=nil; local k=B:PlaceSpotKey(); assert(not keys[k],k); keys[k]={z,s}; assert(B:PlaceMatches(k,B:PlaceContext()) and B:PlaceName(k)==s..' ('..z..')',k) end end end
for k,at in pairs(keys) do for _,z in ipairs(names) do zone=z; sub='A'; if z~='A' then B.placeBiomeCache=nil; assert((B:PlaceMatches(k,B:PlaceContext())==true)==(at[1]==z and at[2]=='A'),k) end end end
""")
t('ordinary older spot keys are carried over',"""
on('argent'); B.db.placeRules[1].places={'spot:Eastern Plaguelands>Camp','spot:50% Off>Camp'}; B.db.placeRules[1].except={'spot:A>B'}; B:InitPlaces(); local r=B.db.placeRules[1]; assert(r.enabled and r.places[1]=='at:Eastern Plaguelands>Camp' and r.places[2]=='at:50%25 Off>Camp' and r.except[1]=='at:A>B',r.places[2])
B.db.placeRules[1].except={'at:A%>B'}; B:InitPlaces(); assert(not B.db.placeRules[1].enabled)
""")
# Sound
QSOUND=SOUND+"""
for _,def in ipairs(B.Buffs) do B.db.buffs[def.key]=false end; B.db.keys={'MOUSEWHEELDOWN'}; B.button.attrs['state-safety']='ready'; B.db.placeEnabled=true
local function arm(how) local r=assert(B:AddPlaceItem(6372)); r.places={'all'}; r.state='any'; r.how=how or 'queue'; B:PlaceRulesChanged(r.id); return r end
"""
t('a held-back sound plays while the same main reminder stays up, once',QSOUND+"""
B.lastSound=now+3; arm(); advance(4); assert(B.action and B.action.source=='place' and plays==0,B.reason); advance(6); assert(plays==1,plays); for i=1,20 do B:Refresh(true); advance(2) end; assert(plays==1,plays)
""")
t('a held-back sound is dropped with its reminder',QSOUND+"""
B.lastSound=now+3; local r=arm(); advance(4); assert(plays==0 and B.placeSoundOwed); B:RemovePlaceRule(r.id); advance(20); assert(plays==0 and not B.placeSoundOwed,plays)
""")
t('a held-back sound stays silent once sounds are off',QSOUND+"""
B.lastSound=now+3; arm(); advance(4); assert(B.placeSoundOwed); B.db.sound=false; B:Refresh(true); advance(20); assert(plays==0)
""")
t('a held-back sound goes to the reminder that took its place',QSOUND+"""
B.lastSound=now+3; local r=arm(); advance(4); local two=assert(B:AddPlaceItem(13457)); two.places={'all'}; two.how='queue'; B:PlaceRulesChanged(two.id); B:RemovePlaceRule(r.id); advance(2); assert(B.action and B.action.place.item==13457); advance(8); assert(plays==1,plays); advance(20); assert(plays==1)
""")
t('one sound when the separate icon already spoke for the run',QSOUND+"""
B.lastSound=now+6; local r=arm(); advance(4); assert(plays==0 and B.placeSoundOwed); local two=assert(B:AddPlaceItem(13457)); two.places={'all'}; B:PlaceRulesChanged(two.id); advance(4); assert(icon() and plays==1,plays); advance(20); assert(plays==1,plays)
""")
t('the separate icon also catches up on its own',QSOUND+"""
B.lastAlertSound=now+3; arm('icon'); advance(4); assert(icon() and plays==0); advance(6); assert(plays==1,plays); advance(30); assert(plays==1)
""")
# Other characters
t('only the current setup of another character is offered',"""
local g=B.profileDB.global; g.cardIntroSeen=true; local old={placeRules={{id=2,slot=13,items={11122},places={'all'},state='riding',how='auto'}}}; g.characterSetups={Old={['Alt - Realm']={class='ROGUE',settings=old}},New={['Alt - Realm']={class='ROGUE',settings={placeRules={}}}}}
B.profileDB.sv.profileKeys=B.profileDB.sv.profileKeys or {}; B.profileDB.sv.profileKeys['Alt - Realm']='New'; assert(#B:PlaceRuleSources()==0 and B:CopyPlaceRulesFrom('Alt - Realm')==0); B.profileDB.sv.profileKeys['Alt - Realm']='Old'; assert(#B:PlaceRuleSources()==1 and B:CopyPlaceRulesFrom('Alt - Realm')==1)
""")
# Introduction
GUIDE="""
local g=B.profileDB.global; g.featureIntroSeen=true; g.cardIntroSeen=true; B.db.placeEnabled=false; B.db.placeRules={}; B.db.welcomeSeen=nil; B.db.onboardingVersion=nil; g.placeIntroSeen=nil; g.characterSetups=nil; IsInInstance=function() return false,'none' end
local function up() return B.placeIntro~=nil and B.placeIntro.shown==true end
"""
t('the introduction follows the end of the setup guide',GUIDE+"""
g.patchNotesSeen='1.35.1'; assert(B:OnboardingPending()); B:ScheduleWelcome(); advance(20); assert(not up()); B:FinishOnboarding(); advance(9); assert(up()); B.placeIntro.later.scripts.OnClick(B.placeIntro.later); assert(g.placeIntroSeen); B:FinishOnboarding(); advance(30); assert(not up())
""")
t('the introduction waits for open settings and combat after the guide',GUIDE+"""
g.patchNotesSeen='1.35.1'; B:FinishOnboarding(); B:Options(); advance(9); assert(not up()); B.options:Hide(); combat=true; advance(16); assert(not up()); combat=false; B:ScheduleWelcome(); advance(9); assert(up())
""")
t('a new install finishes the guide without an introduction',GUIDE+"""
g.patchNotesSeen=nil; B.profileDB.sv.profileKeys={Me='x'}; B:FinishOnboarding(); advance(30); assert(not up() and g.placeIntroSeen)
""")
