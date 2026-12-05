import test_bufftap as t
from test_bufftap import test
SETUP="""
local B=BuffTap
B.db.nearbyEnabled=false
B.db.group=false
B.db.friendlyTarget=false
B.db.buffs.thorns=false
B.db.helperThanks=false
B.db.readinessEnabled=false
B.db.weaponEnabled=false
B.db.consumablesEnabled=false
B.db.pauseResting=false
B.db.helperResting=false
aura('player',5232,'Mark of the Wild',1800,1900)
refresh(); assert(not B.action)
local function event(e) B.events.scripts.OnEvent(nil,e) end
"""
test('Revival listens for corpse-return event',"assert(BuffTap.events.registered.PLAYER_UNGHOST)")
test('Corpse-return clears stale healthy self aura without UNIT_AURA',SETUP+"dead=true; event('PLAYER_DEAD'); advance(.1); event('PLAYER_ALIVE'); advance(.1); auras={}; dead=false; event('PLAYER_UNGHOST'); advance(.15); assert(B.action and B.action.id==5232)")
test('Direct resurrection clears stale healthy self aura',SETUP+"dead=true; event('PLAYER_DEAD'); advance(.1); auras={}; dead=false; event('PLAYER_ALIVE'); advance(.15); assert(B.action and B.action.id==5232)")
test('Delayed alive state is rechecked after corpse return',SETUP+"dead=true; event('PLAYER_DEAD'); auras={}; event('PLAYER_UNGHOST'); advance(.4); assert(not B.action); dead=false; advance(.8); assert(B.action and B.action.id==5232)")
test('Delayed aura removal is rechecked after direct resurrection',SETUP+"dead=true; event('PLAYER_DEAD'); dead=false; event('PLAYER_ALIVE'); advance(.4); auras={}; advance(.8); assert(B.action and B.action.id==5232)")
test('Revival keeps a retained buff satisfied',SETUP+"dead=true; event('PLAYER_DEAD'); dead=false; event('PLAYER_UNGHOST'); advance(1.2); assert(not B.action)")
test('Revival never arms an action in combat',SETUP+"dead=true; event('PLAYER_DEAD'); auras={}; dead=false; combat=true; event('PLAYER_UNGHOST'); advance(1.2); assert(not B.action and not B.button.attrs.spell); combat=false; event('PLAYER_REGEN_ENABLED'); advance(.1); assert(B.action and B.action.id==5232)")
test('Second death cancels revival follow-ups',SETUP+"dead=true; event('PLAYER_DEAD'); auras={}; dead=false; event('PLAYER_UNGHOST'); advance(.1); dead=true; event('PLAYER_DEAD'); advance(1.2); assert(not B.action)")

test('Cancelling Magical Awareness triggers an enabled Utility reminder',"local B=BuffTap; stock(281371,1297774); consumables('utility'); if not B:ElixirTicked(B:ElixirFamilyFor(281371)) then B:ToggleElixir(281371) end; aura('player',1297774,'Magical Awareness',7000,7200); refresh(); assert(not B.action,'active effect '..tostring(B.reason)); auras={}; B.events.scripts.OnEvent(nil,'UNIT_AURA','player',{isFullUpdate=true}); advance(.2); assert(B.action and B.action.itemID==281371,'missing effect '..tostring(B.reason)..' action '..tostring(B.action and B.action.itemID))")
