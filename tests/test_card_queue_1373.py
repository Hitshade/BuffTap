"""Card presentation must never grant or delay a spell binding."""
from test_bufftap import test
from test_card_magic_1372 import MAGIC
from test_gcd_queue import SETUP

PRIEST="""playerClass='PRIEST'; spells={}; book={}
spell(15473,'Shadowform',40);spell(1243,'Power Word: Fortitude',1);spell(14752,'Divine Spirit',30);spell(588,'Inner Fire',12)
B.db.buffs.shadowform=true;B.db.priorities.shadowform=1;B.db.priorities.fort=2;B.db.priorities.spirit=3;B.db.priorities['inner-fire']=4

B.db.cardFrame='forever'; B.db.cardRowFrame='minimal'; B.db.cardScale=.9; B.db.cardWidth=1.4; B.db.cardRows=3; B.db.cardAlign='right'
"""
CAST="""
cards(); refresh(); run(1)
local id=B.action.id; local name=spells[id].name
local guid=sent(id)
if not lateCast then landed(guid,id) end
"""+SETUP+"""
local orig=C_Spell.GetSpellCooldown
C_Spell.GetSpellCooldown=function(id)
 if GetTime()>=start+1.5 then return {startTime=0,duration=0,isEnabled=true,isActive=false} end
 return orig(id)
end
aura('player',id,name,1800,1800); B:InvalidateAura('player')
"""
for label,setup,first,nextid in [('Shadowform',PRIEST,15473,1243),('Fortitude',PRIEST+'B.db.buffs.shadowform=false;',1243,14752),('Mark','',5232,467)]:
    for case in ['normal','unclassified','lost','form','late','own']:
        for late in ('true','false'):
            test(f'Cards {label} {case} late confirmation {late}',MAGIC+setup+f"local lateCast={late};"+CAST+f"""
local case='{case}'
assert(id=={first})
local function ready()
 assert(B.action and B.action.id=={nextid} and B.button.attrs.spell=={nextid} and bindings.MOUSEWHEELDOWN)
 assert(live.main.entry.cast=={nextid} and not live.main.entry.waiting)
end
if case=='unclassified' then classified=false elseif case=='own' then own=1.5 end
if case~='late' then cooldown() end
if case=='lost' then classified=false; cooldown() end
if case=='form' then B.events.scripts.OnEvent(nil,'UPDATE_SHAPESHIFT_FORM') end
B:Refresh()
if case=='normal' or case=='form' then ready()
else
 assert(live.main and live.main.entry.waiting and live.main.entry.title==spells[{nextid}].name)
 assert(not B.action and not B.button.attrs.spell and not B.button.attrs.type1 and not bindings.MOUSEWHEELDOWN)
 assert(not B.button.mouse and not live.main.entry.button and not live.main.entry.cast)
 for _,b in ipairs(B.queueButtons or {{}}) do assert(not b.mouse and not b.attrs.spell) end
 if id==15473 then assert(#live.rows==2 and live.rows[1].entry.waiting) end
end
run(.06)
if lateCast then landed(guid,id) end
if case=='late' then cooldown();ready();assert(GetTime()-start<.1) end
run(.6); assert(live.main and live.main:IsShown());run(1);ready();healthy()
""")

for grow in ('above','below'):
    test('Cards row meets main icon '+grow,MAGIC+PRIEST+"B.db.cardGrow='"+grow+"';"+CAST+"""
local row=live.rows[1]; local y=row.y; local scale=row.s
cooldown();assert(live.main.key==row.key and B:CardMagicRunning())
assert(B.button.attrs.spell==1243 and bindings.MOUSEWHEELDOWN)
run(.34);assert(row.y==y and row.s==scale); run(.46);assert(row:IsShown() and row.s>scale and math.abs(row.y-live.main.y)<math.abs(y-live.main.y))
run(.44);assert(not row:IsShown() and B.button.mouse and B.button.attrs.spell==1243)
healthy()
""")

test('Cards pending spells are reevaluated, including pause and expiry',MAGIC+PRIEST+CAST+"""
classified=false;cooldown();assert(live.main.entry.waiting)
aura('player',1243,'Power Word: Fortitude',1800,1800);refresh()
assert(live.main.entry.title=='Divine Spirit')
B.db.enabled=false;refresh();assert(not live.main and not B.cardWaiting)
""")

test('Cards long cooldowns never project',MAGIC+PRIEST+CAST+"""
C_Spell.GetSpellCooldown=function() return {startTime=start,duration=30,isEnabled=true,isActive=true,isOnGCD=false} end
cooldown();assert(not B.action and not live.main and not B.cardWaiting)
""")

test('Cards first alert coincides with visible card and ready binding',MAGIC+"""
B.db.sound=false;cards();run(1);B.db.enabled=false;refresh();run(1)
local heard=0
B.PlayAlert=function(self,k)
 assert(k=='reminder' and live.main and live.main:IsShown() and live.main.alpha>0 and live.main.entry.cast==self.action.id)
 assert(self.button.attrs.spell==self.action.id and bindings.MOUSEWHEELDOWN)
 heard=heard+1;return true
end
B.db.sound=true;B.db.enabled=true;B.lastSound=nil;refresh();assert(heard==1)
run(.5);refresh();assert(heard==1)
""")

test('Cards replaced before draw cannot leak an alert into Nearby',MAGIC+"""
cards();run(1);B.db.sound=true; B.lastSound=nil
local heard=0; B.PlayAlert=function() heard=heard+1;return true end
local a=B.action;B:Commit(nil,'clear'); B:Commit(a,'ready');assert(live.alert and heard==0)
a.nearby=true; B:Commit(a,'nearby player'); B:SyncCards();run(.6)
assert(not live.main and not live.alert and heard==0 and not B:CardMagicRunning())
""")

test('Cards do not hold the next press for the animation',MAGIC+PRIEST+CAST+"""
cooldown();assert(B:CardMagicRunning() and B.action.id==1243 and GetTime()==start)
B.button.scripts.PreClick(nil,'LeftButton',true)
assert(B.button.attrs.spell==1243 and B.button.attrs.type1=='spell' and bindings.MOUSEWHEELDOWN)
""")

test('Cards restore the real binding at the first scheduled wake',MAGIC+PRIEST+CAST+"""
classified=false;cooldown()
assert(B.wakeDue and B.wakeDue<=start+1.531)
run(1.48);assert(not B.action and not B.button.attrs.type1)
run(.06);assert(B.action.id==1243 and B.button.attrs.spell==1243)
""")

test('Quiet Nearby during a waiting queue cannot promote or sound its own spell',MAGIC+PRIEST+CAST+"""
classified=false;cooldown();run(.3)
local heard=0; B.PlayAlert=function() heard=heard+1;return true end
local n={key='fort',id=1243,target='nameplate1',targetGUID=UnitGUID('nameplate1'),nearby=true,source='spell'}
B:NoteNearbyCardCast(n);landed(sent(n.id),n.id)
assert(live.main.entry.waiting and not live.main.castAt and not live.heard and heard==0)
combat=true;B.cardEvents.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED')
assert(not live.main and #live.rows==0 and not B.cardWaiting and not B:CardMagicRunning())
""")

for remaining in (1.5,1,.5):
    test(f'Queued swipe and rise share most of the remaining {remaining}s GCD',MAGIC+PRIEST+CAST+f"""
local remaining={remaining}
start=GetTime()-1.5+remaining
cooldown()
local effect=B.cardMagicFrame.magic
assert(effect and effect.S/effect.rate>=remaining*.50 and live.liftTime>=remaining*.60 and live.liftTime<remaining)
run(remaining*.34)
assert(effect.ghost and effect.ghost.card:IsShown() and live.covered and live.part>0 and live.part<1)
assert(B.action.id==1243 and B.button.attrs.spell==1243 and bindings.MOUSEWHEELDOWN)
run(remaining*.53)
assert(not live.covered and live.main.alpha==B.db.cardOpacity and B.button.mouse)
run(.3); healthy()
""")

for left in (.04,.10,.2,.3,.45,.55,.8,1.0,1.5):
    test(f'Cards finish before a known {left}s cooldown runs out',MAGIC+PRIEST+CAST+f"""
local left={left}
start=GetTime()-1.5+left
cooldown()
assert(B.button.attrs.spell==1243 and bindings.MOUSEWHEELDOWN)
run(left-.02)
assert(not B:CardMagicRunning() and live.main.alpha==B.db.cardOpacity and B.button.mouse)
assert(B.button.attrs.spell==1243 and GetTime()<start+1.5)
healthy()
""")

test('Fast next SENT shows main before confirmation without crediting a failed spell',MAGIC+"""
cards(); run(1); local old=cast(); buffed(); run(.04)
assert(B.button.attrs.spell==467 and bindings.MOUSEWHEELDOWN)
local guid=sent(467)
assert(live.main.alpha==B.db.cardOpacity and not old:IsShown() and not live.covered,'main still covered')
assert(not live.main.castAt and B.button.attrs.spell==467 and B:CardMagicRunning(),'previous lights remain')
run(.04); assert(live.main.alpha==B.db.cardOpacity,'faded again')
B.cardEvents.scripts.OnEvent(nil,'UNIT_SPELLCAST_FAILED','player',guid,467)
assert(not live.main.castAt); healthy()
""")
test('A late first success cannot cover a second spell already sent',MAGIC+"""
cards(); run(1); local g=sent(5232); buffed(); run(.04)
local nextGuid=sent(467); landed(g,5232); run(.02)
assert(live.main.alpha==B.db.cardOpacity and not live.covered,'late replay')
landed(nextGuid,467); assert(live.main.castAt); healthy()
""")
test('Outgoing painting cannot obscure the visible main at the end of the lift',MAGIC+"""
cards(); run(1); local old=cast(); buffed(); run(.20)
assert(live.main.alpha==B.db.cardOpacity and (not old:IsShown() or old.alpha==0),'painting covers new buff')
healthy()
""")

test('Wheel spam during a GCD leaves the main visible and the next spell bound',MAGIC+PRIEST+CAST+"""
cooldown()
for i=1,18 do
 B.button.scripts.PreClick(B.button,'LeftButton',true)
 assert(B.button.attrs.spell==1243 and bindings.MOUSEWHEELDOWN)
 local guid=sent(1243)
 B.cardEvents.scripts.OnEvent(nil,'UNIT_SPELLCAST_FAILED','player',guid,1243)
 run(.02)
 assert(not live.covered and live.main.entry.cast==1243 and not live.main.castAt and live.main.alpha==B.db.cardOpacity)
 assert(B:CardMagicRunning(),'do not cancel the previous cast effect on a failed press')
end
run(1.2); cast(); assert(live.main.castAt); healthy()
""")
test('Matching Nearby SENT never interrupts a covered main',MAGIC+PRIEST+CAST+"""
cooldown();run(.04);assert(live.covered)
B:NoteNearbyCardCast({key='fort',id=1243,target='nameplate1',targetGUID=UnitGUID('nameplate1'),nearby=true,source='spell'})
landed(sent(1243),1243)
assert(live.covered and not live.main.castAt and B:CardMagicRunning());run(1.6);healthy()
""")
