# Findings of the two beta19 reviews outside the fishing rule.
from test_places import GEAR
from test_bufftap import test
WEAPON=GEAR+r"""
Enum=Enum or {}; Enum.WeaponSlot={MainHand=0,OffHand=1}; Enum.ItemEnchantType={None=0,Permanent=1,Temporary=2,Imbue=3}
ench={}; C_Item.GetWeaponEnchantInfo=function(slot) local out={}; for _,e in ipairs(slot==0 and ench or {}) do if e.till>now then out[#out+1]={hasEnchant=true,enchantType=e.kind,enchantID=e.id,timeLeft=(e.till-now)*1000} end end; return out end
function put(kind,id,secs) for i=#ench,1,-1 do if ench[i].kind==kind then table.remove(ench,i) end end; if id then ench[#ench+1]={kind=kind,id=id,till=now+secs} end; fire('WEAPON_ENCHANT_CHANGED') end
SUB={}; local info=C_Item.GetItemInfoInstant; C_Item.GetItemInfoInstant=function(id) if SUB[id] then return id,'Weapon','',SUB[id][2],1,2,SUB[id][1] end; return info(id) end
SUB[700]={7,'INVTYPE_WEAPON'}; SUB[6256]={20,'INVTYPE_2HWEAPON'}; SUB[701]={19,'INVTYPE_RANGEDRIGHT'}; SUB[702]={10,'INVTYPE_2HWEAPON'}
for _,id in ipairs({6947,274947,13603,23123,20749}) do CLASS[id]=0; COUNT[id]=1 end
gear[16]=LINK(700); B.db.placeEnabled=true
function weapon(id) gear[16]=id and LINK(id) or nil; fire('PLAYER_EQUIPMENT_CHANGED'); advance(1) end
function rule(id) local r=assert(B:AddPlaceItem(id)); r.places={'all'}; B:PlaceRulesChanged(r.id); advance(4); return r end
function status(r) return B.placeStatus and B.placeStatus[r.id] end
"""
def t(name,code): test('Situational review: '+name,WEAPON+code)
t('an active poison is seen, and offered again once it runs out in the same place',"""
playerClass='ROGUE'; put(3,323,100); local r=rule(6947); assert(not icon() and status(r)=='active',status(r)); advance(105); assert(icon() and icon().item==6947)
B:PlaceClick(icon()); put(3,323,160); advance(2); assert(not icon() and status(r)=='active'); advance(90); assert(not icon()); advance(12); assert(icon(),'offered in its last minute')
""")
t('an oil does not count as a poison, nor a poison as an oil',"""
playerClass='ROGUE'; put(2,2627,3600); local r=rule(6947); assert(icon() and icon().item==6947); B:RemovePlaceRule(r.id); put(2); put(3,323,3600); local o=rule(20749); assert(icon() and icon().item==20749)
put(2,2685,3600); r=rule(6947); put(3); advance(1); assert(icon() and icon().item==6947,status(r))
""")
t('a Mage scroll and a Warlock stone recognize their own buff and their weapon',"""
playerClass='MAGE'; weapon(702); put(3,8700,100); local r=rule(274947); assert(status(r)=='active',status(r)); put(3); advance(1); assert(icon()); weapon(700); assert(not icon() and status(r)=='unusable'); B:RemovePlaceRule(r.id)
playerClass='WARLOCK'; put(3,8059,100); r=rule(13603); assert(status(r)=='active',status(r)); put(3); advance(1); assert(icon())
""")
t('poisons need a weapon that takes them and the right class',"""
playerClass='ROGUE'; local r=rule(6947); assert(icon()); for _,id in ipairs({6256,701,false}) do weapon(id); assert(not icon() and status(r)=='unusable',status(r)) end; weapon(700); assert(icon())
playerClass='WARRIOR'; B:PlaceRulesChanged(r.id); advance(2); assert(not icon() and status(r)=='class',status(r))
""")
t('an active oil holds back oils but not poisons, and the other way round',"""
playerClass='ROGUE'; put(2,2629,3600); local o=rule(20749); assert(status(o)=='active',status(o)); assert(B:PlaceOwns('weapon-coating') and not B:PlaceOwns('weapon-imbue'))
local _,why=B:WeaponActionFor({slot=16,key='main'}); assert(why~='handled by a Situational rule'); _,why=B:WeaponActionFor({slot=16,key='main',coating=true}); assert(why=='handled by a Situational rule')
B:RemovePlaceRule(o.id); put(3,323,3600); rule(6947); assert(B:PlaceOwns('weapon-imbue') and not B:PlaceOwns('weapon-coating'))
""")
t('a coating used from the bags or cancelled is noticed, and a pole is not polled',"""
local r=rule(20749); assert(icon()); put(2,2629,3600); advance(.5); assert(not icon() and status(r)=='active'); put(2); advance(.5); assert(icon())
weapon(6256); advance(2); local n=0; local real=B.EvaluatePlaces; B.EvaluatePlaces=function(...) n=n+1; return real(...) end; advance(60); assert(n==0 and status(r)=='unusable',n); weapon(nil); advance(2); n=0; advance(60); assert(n==0,n)
""")
t('looking at the weapon leaves the main reminder its own timer',"""
playerClass='ROGUE'; put(3,323,100); local r=rule(6947); B.nextWakeDelay=500; B:PlaceUseMissing(r,6947,GetTime()); assert(B.nextWakeDelay==500); B.nextWakeDelay=nil; B:PlaceUseMissing(r,6947,GetTime()); assert(B.nextWakeDelay==nil)
""")
t('items that replace each other share one turn',"""
local by={}; for _,f in ipairs(B.UtilityFamilies) do by[f.items[1].id]=f end
for _,p in ipairs({{20709,21151},{20081,20079},{275069,277493},{8412,8410},{2289,10310}}) do local a,b=B:PlaceEffectKey(by[p[1]]),B:PlaceEffectKey(by[p[2]]); assert(a==b and a:find(':line:'),a) end
assert(B:PlaceEffectKey(by[2289])~=B:PlaceEffectKey(by[3012])); assert(B:PlaceEffectKey(by[12451])~=B:PlaceEffectKey(by[12460]))
B:SetPlaceOwned({[B:PlaceEffectKey(by[20709])]=true}); assert(B:PlaceOwns(B:PlaceEffectKey(by[21151])))
for _,id in ipairs({20079,20081}) do CLASS[id]=0; COUNT[id]=1 end; weapon(700); local one=rule(20079); local two=rule(20081); assert(icon().item==20079 and status(two)=='waiting',status(two))
""")
t('the introduction knows rules made on another character',"""
B.db.placeEnabled=false; B.db.placeRules={}; B.db.welcomeSeen=true; local g=B.profileDB.global; g.cardIntroSeen=true; g.placeIntroSeen=nil; g.characterSetups={}; assert(B:PlaceIntroPending())
g.characterSetups={Other={['Alt - Realm']={class='MAGE',settings={placeRules={{id=1}}}}}}; assert(not B:PlaceIntroPending() and g.placeIntroSeen)
g.placeIntroSeen=nil; g.characterSetups={Other={['Alt - Realm']={class='MAGE',settings={placeEnabled=false,placeRules={}}}}}; assert(B:PlaceIntroPending())
""")
t('the sound and name switches follow the profile and a test version choice is kept',"""
B.db.placeSoundEnabled=true; assert(B.profileDB.profile.placeSoundEnabled==true and rawget(BuffTapDB,'placeSoundEnabled')==nil)
B.profileDB.profile.placeSoundEnabled=nil; B.profileDB.profile.placeShowName=nil; setmetatable(BuffTapDB,nil); BuffTapDB.placeSoundEnabled=true; BuffTapDB.placeShowName=true; B.profileLegacy=nil; B:InitDB()
assert(B.db.placeSoundEnabled==true and B.db.placeShowName==true and B.profileDB.profile.placeSoundEnabled==true and rawget(BuffTapDB,'placeSoundEnabled')==nil)
""")
t('a poison that goes where oils go never replaces an oil, and the other way round',"""
playerClass='ROGUE'; for _,id in ipairs({226374,217346}) do CLASS[id]=0; COUNT[id]=1 end
put(2,2629,3600); local p=rule(226374); assert(not icon() and status(p)=='active',status(p)); assert(B:PlaceOwns('weapon-coating') and not B:PlaceOwns('weapon-imbue')); put(2); advance(1); assert(icon() and icon().item==226374)
put(2,7542,3600); advance(1); assert(status(p)=='active'); B:RemovePlaceRule(p.id); local o=rule(20749); assert(not icon() and status(o)=='active'); B:RemovePlaceRule(o.id); put(3,323,3600); p=rule(226374); put(2); advance(1); assert(icon(),status(p))
""")
t('the everyday reminder for such a poison waits for the oil slot',"""
playerClass='ROGUE'; B:SetPlaceOwned({['weapon-coating']=true}); local function why(key) local _,w=B:WeaponActionFor({slot=16,key='main',choice=B:WeaponChoice(key)}); return w=='handled by a Situational rule' end
assert(why('occult-poison') and why('numbing-poison') and not why('instant-poison')); B:SetPlaceOwned({['weapon-imbue']=true}); assert(why('instant-poison') and not why('occult-poison'))
""")
from test_smartshift_nearby import SHIFT
test('Situational review: the way back to a form comes before a rule even with nothing else due',SHIFT+"""
B.SmartShiftAction=function() return nil,'return form cooldown' end; for _,n in ipairs({'SelectConsumable','TrackingAction','SelectWeaponReminder','SelectReadiness'}) do B[n]=function() return nil end end
B.SelectNearby=function() end; aura('player',467,'Thorns'); aura('player',5232,'Mark of the Wild'); B:InvalidateAura('player'); local real=B.SmartShiftAction; B.SmartShiftAction=function() end; local none,idle=B:Select(); assert(not none and idle~='waiting to restore previous form',idle); B.SmartShiftAction=real; local action,why=B:Select(); assert(not action and why=='waiting to restore previous form',why)
""")
