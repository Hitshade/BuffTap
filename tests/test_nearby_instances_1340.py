# 1.34.0: Nearby pauses in dungeons and raids unless "Show in dungeons and raids" is on.
from test_bufftap import test
from test_nearby_invites import social

base=social+"local B=BuffTap; local f=B.nearbyFrame; assert(f and f:IsShown(),'nearby shown in the open world'); local function enter(kind) IsInInstance=function() return kind~=nil,kind end; B.nearbyEvents.scripts.OnEvent(nil,'PLAYER_ENTERING_WORLD'); refresh() end; "

test('Nearby pauses in a dungeon and comes back outside', base+"""
assert(B.db.nearbyInInstances==false)
enter('party'); assert(not f:IsShown() and not B:NearbyRunning() and B:NearbyEntry('nameplate1')==nil)
assert(not B.nearbyEvents.registered.NAME_PLATE_UNIT_ADDED,'stops listening to nameplates')
enter(nil); assert(f:IsShown() and B:NearbyRunning())
""")

test('Nearby pauses in raids but not in battlegrounds', base+"""
enter('raid'); assert(not f:IsShown())
enter('pvp'); assert(f:IsShown() and B:NearbyRunning())
""")

test('Show in dungeons and raids keeps Nearby running there', base+"""
B.db.nearbyInInstances=true
enter('party'); assert(f:IsShown() and B:NearbyRunning())
""")

test('Opening Nearby yourself in a dungeon works until the next loading screen', base+"""
enter('party'); assert(not f:IsShown())
B:ShowNearbySetup(); assert(f:IsShown() and B:NearbyRunning())
enter('party'); assert(not f:IsShown(),'paused again after a loading screen')
""")

test('Party and raid buff requests keep Nearby running in dungeons', base+"""
B.db.groupRequests=true
enter('party'); assert(f:IsShown() and B:NearbyRunning())
""")
