"""Audible episodes must survive temporary interruptions without delaying actions."""
from test_bufftap import test
from test_nearby_cleanse import nearby_magic
from test_readiness import ready, stone
from test_weapons import modern
from test_revive import R
from test_warlock_stones import soul
from test_tracking import treasure

# Cases
sound = """
local B=BuffTap
local sounds=0; PlaySoundFile=function() sounds=sounds+1; return true end; PlaySound=PlaySoundFile
B.db.sound=true; B.db.friendlyTarget=false; B.db.cleanseEnabled=true; B.db.cleanseTarget=true
B.lastSound=nil; B.lastAlertSound=nil; B:ScanBook()
refresh(); advance(.5); assert(B.action and sounds==1,'initial '..tostring(B.reason)..' '..sounds)
"""
food="BuffTap.db.buffs.motw=false; BuffTap.db.buffs.thorns=false; stock(6888,1248377); consumables('food');"
for label,fixture in [('food',food),('weapon',modern),('revive',R),('demon',ready),('stone',stone),
                      ('tracking',treasure+'BuffTap.db.helperTreasure=true;')]:
    test('Target changes stay quiet '+label,fixture+sound+"""
local a=B.action
assert(a.id==2481 or a.source=='consumable' or a.source=='weapon-reminder' or a.source=='readiness' or a.source=='revive',a.key)
for i=1,3 do
 now=now+8; B.events.scripts.OnEvent(nil,'PLAYER_TARGET_CHANGED'); advance(.5)
 assert(B.action and B.action.key==a.key and sounds==1,'repeat '..a.key..' '..sounds)
end
""")
for label,fixture in [('demon',ready),('stone',stone)]:
    test('Movement stays quiet '+label,fixture+sound+"""
for i=1,3 do
 now=now+8; speed=7; event('PLAYER_STARTED_MOVING'); advance(.5)
 assert(not B.button.attrs.spell)
 speed=0; event('PLAYER_STOPPED_MOVING'); advance(.5)
 assert(B.action and sounds==1,'repeat '..sounds)
end
"""+("""petExists=true; event('UNIT_PET','player'); advance(.5); assert(not B.action)
now=now+8; petExists=false; event('UNIT_PET','player'); advance(.5); assert(sounds==2)""" if label=='demon' else ''))
for label,fixture in [('food',food),('weapon',modern),('Soulstone',soul)]:
    test('Item cooldown stays quiet '+label,fixture+sound+"""
local a=B.action; now=now+8; local old=C_Item.GetItemCooldown
C_Item.GetItemCooldown=function() return now,1.5,1 end
refresh(); assert(not B.action)
now=now+1.6; C_Item.GetItemCooldown=old; refresh()
assert(B.action and B.action.key==a.key and sounds==1,'repeat '..a.key..' '..sounds)
""")
for style in ('cards','icons'):
    prefix=nearby_magic+("cards(); " if style=='cards' else "B.db.reminderStyle='icons'; ")
    for separate in ('false','true'):
        test('Fortitude survives Nearby '+style+separate,prefix+"local separate="+separate+"""
if separate then B.db.nearbyKeys={'F8'} end
auras.player={}; B:InvalidateAura(); refresh(); run(.5)
assert(B.action and B.action.id==1243 and sounds==1,'first '..tostring(B.reason)..' '..sounds)
now=now+8; debuff('nameplate1',10011,'Test magic','Magic',60); refresh(); run(.3)
assert(separate or B.action.nearby)
local cd=C_Spell.GetSpellCooldown
C_Spell.GetSpellCooldown=function(id) return {startTime=now,duration=1.5,isEnabled=true,isActive=true} end
debuffs.nameplate1={}; B:InvalidateAura();refresh();run(.3)
now=now+1.6; C_Spell.GetSpellCooldown=cd;refresh();run(.5)
assert(B.action.id==1243 and sounds==1,'repeat '..sounds)
aura('player',1243,'Power Word: Fortitude'); B:InvalidateAura();refresh();run(.4)
now=now+8; auras.player={}; B:InvalidateAura();refresh();run(.5)
assert(sounds==2,'lost again '..sounds)
""")

    test('Alternating debuffs across unrelated cooldowns '+style,prefix+"""
debuff('player',10012,'Other magic','Magic',90)
local first=debuffs.player[1];first.auraInstanceID=301
debuffs.player={}; debuff('player',10013,'Second magic','Magic',90)
local second=debuffs.player[1];second.auraInstanceID=302
local cd=C_Spell.GetSpellCooldown
for i,a in ipairs({first,second,first,second}) do
 debuffs.player={a}; B:InvalidateAura();refresh();run(.4)
 assert(B.action and B.action.debuffID==a.spellId and sounds==math.min(2,i),'round '..i..' sounds '..sounds)
 now=now+8
 C_Spell.GetSpellCooldown=function(id) return {startTime=now,duration=1.5,isEnabled=true,isActive=true,isOnGCD=true} end
 refresh();assert(not B.action or not B.action.cleanse)
 now=now+1.6; C_Spell.GetSpellCooldown=cd
end
""")

    for covered in ('true','false'):
        test('Nearby ends without casting '+style+covered,prefix+"local covered="+covered+"""
auras.player={}; B:InvalidateAura(); refresh(); run(.5)
assert(B.action.id==1243 and sounds==1)
now=now+8; debuff('nameplate1',10011,'Test magic','Magic',60); refresh(); run(.3)
assert(B.action.nearby)
if covered then
 aura('player',1243,'Power Word: Fortitude'); B:InvalidateAura();refresh();run(.4)
 auras.player={}
end
debuffs.nameplate1={}; B:InvalidateAura(); refresh();run(.5)
assert(B.action.id==1243 and sounds==(covered and 2 or 1),'sounds '..sounds)
""")

test('Food sounds again after the effect ends',food+sound+"""
aura('player',1248377,'Nutritious Food',18,18); refresh(); assert(not B.action)
now=now+20; auras.player={}; B:InvalidateAura(); refresh()
assert(B.action.key=='consumable:food' and sounds==2)
""")
