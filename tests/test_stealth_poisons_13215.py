from test_bufftap import test,tests

# 1.32.15 (GitHub #16, mexyn): Rogue poisons may be applied in Stealth (Patch 1.10.0;
# owner-confirmed on Forever). Every other action keeps the stealth pause.
ROGUE='''
local B=BuffTap
playerClass='ROGUE'; spells={}; book={}
Enum.WeaponSlot={MainHand=0,OffHand=1}; Enum.ItemEnchantType={None=0,Permanent=1,Temporary=2,Imbue=3}
enchantLists={[0]={},[1]={}}
C_Item.GetWeaponEnchantInfo=function(slot) return enchantLists[slot] end
B.db.weaponApply=true; B.db.weaponChoices.main='instant-poison'; B.db.weaponOffHand=false
equipWeapon(16,9001); stock(6947,8679)
stealthed=false; IsStealthed=function() return stealthed end
'''
OIL='''
local B=BuffTap
spells={}; book={}
Enum.WeaponSlot={MainHand=0,OffHand=1}; Enum.ItemEnchantType={None=0,Permanent=1,Temporary=2,Imbue=3}
enchantLists={[0]={},[1]={}}
C_Item.GetWeaponEnchantInfo=function(slot) return enchantLists[slot] end
B.db.weaponApply=true; B.db.weaponCoatings.main='wizard-oil'
equipWeapon(16,9001); stock(20750,25121)
stealthed=false; IsStealthed=function() return stealthed end
'''

test('Stealthed Rogue: a missing poison stays armed and clickable',ROGUE+
 "stealthed=true; refresh(); assert(B.action and B.action.poison and B.action.itemID==6947 and not B.action.manual); "
 "assert(B.button.attrs.type1=='item' and B.button.attrs['target-slot']==16 and bindings.MOUSEWHEELDOWN); "
 "B.button.scripts.PreClick(nil,'LeftButton',true); assert(B.action and B.button.attrs.item=='item:6947')")
test('Entering Stealth keeps an already armed poison',ROGUE+
 "refresh(); assert(B.action and B.action.poison); stealthed=true; "+"B.events.scripts.OnEvent(nil,'UPDATE_STEALTH'); advance(.2); "
 "B.button.scripts.PreClick(nil,'LeftButton',true); assert(B.action and B.action.itemID==6947 and next(bindings))")
test('Stealthed manual poison reminder is shown without a binding',ROGUE+
 "B.db.weaponApply=false; stealthed=true; refresh(); assert(B.action and B.action.manual and B.action.poison and B.action.source=='weapon-reminder'); "
 "assert(not B.button.attrs.type1 and not next(bindings))")
test('Stealth still pauses an oil or stone, even for a Rogue',OIL+
 "playerClass='ROGUE'; stealthed=true; refresh(); assert(not (B.action and B.action.source=='weapon-reminder')); "
 "stealthed=false; refresh(); assert(B.action and B.action.coating and not B.action.poison)")
test('Shadowmeld and Prowl still pause other classes weapon reminders',OIL+
 "playerClass='WARRIOR'; stealthed=true; refresh(); assert(not B.action and B.reason=='stealthed')")
test('Stealth still pauses ordinary buffs',
 "stealthed=true; IsStealthed=function() return stealthed end; refresh(); assert(not BuffTap.action and BuffTap.reason=='stealthed'); "
 "stealthed=false; refresh(); assert(BuffTap.action)")
test('A non-poison action armed before Stealth is cleared at the click',ROGUE+
 "B.db.weaponChoices.main=nil; B.db.weaponCoatings.main='wizard-oil'; stock(20750,25121); refresh(); assert(B.action and B.action.coating); "
 "stealthed=true; B.button.scripts.PreClick(nil,'LeftButton',true); assert(not B.action and not B.button.attrs.type1 and not next(bindings))")
test('Stealthed poison respects the Weapons resting pause',ROGUE+
 "B.db.weaponsPauseResting=true; IsResting=function() return true end; stealthed=true; refresh(); assert(not B.action)")
test('Combat still hides a stealthed poison reminder',ROGUE+
 "stealthed=true; refresh(); assert(B.action); combat=true; safety('blocked'); B.events.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED'); "
 "assert(not B.action and not next(bindings))")
test('Stealthed poison reminder keeps its tooltip',ROGUE+
 "stealthed=true; refresh(); assert(B.action); local shown=false; local gt=GameTooltip; local mt=setmetatable({Show=function() shown=true end},{__index=function() return function() end end}); "
 "GameTooltip=mt; B.button.scripts.OnEnter(B.button); GameTooltip=gt; assert(shown)")
