from test_bufftap import test, tests
from gameplay import Sim

SOUND = """
local B=BuffTap; local heard=0
B.PlayAlert=function(_,kind) if kind=='reminder' then heard=heard+1; return true end end
B.db.sound=true; B.db.cleanseSoundEnabled=true; B.db.soundInterval=0; B:Commit(nil,'start'); B:Refresh()
assert(heard==1,'initial reminder should sound')
"""

test('Queue sound: next class buff after explicit press does not sound again', SOUND+"""
B.button.scripts.PreClick(nil,'LeftButton',true)
aura('player',5232,'Mark of the Wild'); B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','cast',5232)
advance(1.6); B:Refresh()
assert(B.action and B.action.id==467); assert(heard==1,'next buff replayed reminder sound')
""")

test('Queue sound: same buff returning after confirmed aura grace stays quiet', SOUND+"""
B.button.scripts.PreClick(nil,'LeftButton',true)
B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','cast',5232)
B:Refresh(); advance(.85); B:Refresh()
assert(B.action and B.action.id==5232 and heard==1)
""")

test('Queue sound: genuinely new need after interaction pause can alert', SOUND+"""
B.button.scripts.PreClick(nil,'LeftButton',true)
aura('player',5232,'Mark of the Wild'); aura('player',467,'Thorns'); B:Refresh()
advance(5); auras.player={}; B:InvalidateAura('player'); B:Refresh()
assert(B.action and heard==2)
""")

test('Queue sound: higher-priority cleanse alert is not muted by class buffing', SOUND+"""
B.button.scripts.PreClick(nil,'LeftButton',true)
local action={id=5232,key='new-cleanse',source='cleanse',valid=true,secureType='spell',target='player',targetGUID=UnitGUID('player'),name='Cleanse',targetName='You',icon=1}
B:Commit(action,'cleanse'); assert(heard==2)
""")

test('Queue sound: no interaction preserves alert for changed class reminder', SOUND+"""
aura('player',5232,'Mark of the Wild'); B:Refresh()
assert(B.action.id==467 and heard==2)
""")

test('Queue sound: repeated presses keep a sequence longer than five seconds quiet', SOUND+"""
for i=1,4 do B.button.scripts.PreClick(nil,'LeftButton',true); advance(1.5) end
B.button.scripts.PreClick(nil,'LeftButton',true)
aura('player',5232,'Mark of the Wild'); B:Refresh()
assert(B.action.id==467 and heard==1)
""")

test('Queue sound: combat boundary restores normal reminder alerts', SOUND+"""
B.button.scripts.PreClick(nil,'LeftButton',true)
combat=true; safety('blocked'); B.events.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED')
combat=false; safety('ready'); B.events.scripts.OnEvent(nil,'PLAYER_REGEN_ENABLED')
assert(B.action and heard==2)
""")

# Drive real alert playback and timer callbacks, including frames where the
# card is still moving. Count successful reminders only.
for mode in ('cards','icons'):
    for case in ('return','short','shared','mute','gone','press','combat','extended'):
        sim=Sim(cls='DRUID')
        sim.lua.globals().mode=mode
        sim.x("""
B.db.sound=true; B.db.group=false; B.db.nearbyEnabled=false
B.db.soundInterval=5; B.lastSound=nil; B.heardReminders=nil
B:SetReminderStyle(mode); B:Commit(nil,'init'); B:HideCards()
sounds=0
local play=B.PlayAlert
B.PlayAlert=function(self,kind,...)
 local r=play(self,kind,...)
 if kind=='reminder' and r then sounds=sounds+1 end
 return r
end
refresh()
""")
        sim.tick(1)
        enter="combat=true; safety('blocked'); fireAll('PLAYER_REGEN_DISABLED')"
        sim.x("assert(sounds==1 and B.action.key=='motw'); "+enter)
        sim.tick(1 if case=='short' else 10)
        if case not in ('return','short'):
            sim.x("aura('player',5232,'Mark of the Wild'); fireAll('UNIT_AURA','player'); B.lastAlertSound=GetTime()-1")
        sim.x("combat=false; safety('ready'); fireAll('PLAYER_REGEN_ENABLED')")
        sim.tick(1)
        assert sim.x("return sounds,B.action.key")==((2 if case=='return' else 1),('motw' if case in ('return','short') else 'thorns')), (mode,case)
        if case=='mute': sim.x("B.db.sound=false")
        if case=='gone': sim.x("aura('player',467,'Thorns'); fireAll('UNIT_AURA','player'); refresh()")
        if case=='press': sim.x("B.button.scripts.PreClick(nil,'LeftButton',true)")
        if case=='combat': sim.x(enter)
        if case=='extended':
            sim.x("B.lastAlertSound=GetTime()")
            sim.tick(4)
            assert sim.x('return sounds')==1
        sim.tick(12)
        assert sim.x('return sounds')==(2 if case in ('return','short','shared','extended') else 1), (mode,case)
        tests.append('Post-combat buff audio '+mode+' '+case)
