from test_nearby import test, setup

# 1.30.15 (Fastpoke): after a range or line-of-sight failure, a player whose nameplate is still
# present stays listed as a deferred retry row below ready players. The main key keeps skipping
# them for the delay; a deliberate row click retries. A missing nameplate is never castable.
fail = """
SPELL_FAILED_OUT_OF_RANGE='Out of range'; SPELL_FAILED_LINE_OF_SIGHT='Not in line of sight'
BuffTap.db.buffs.thorns=false; BuffTap.db.targetBuffs.thorns=false; BuffTap:TrackNearby('nameplate2'); refresh()
first=BuffTap.action; assert(first and first.target=='nameplate1')
function losFail(a)
  BuffTap:BeginHelperAttempt(a); BuffTap:HandleHelperFailure(a.id); BuffTap:HandleHelperError(SPELL_FAILED_LINE_OF_SIGHT)
  advance(.1); BuffTap:UpdateNearbyWindow()
end
function entryFor(unit) for _,e in ipairs(BuffTap:NearbyCandidates(true)) do if e.unit==unit then return e end end end
function rowFor(unit) for _,r in ipairs(BuffTap.nearbyFrame.rows) do if r.entry and r.entry.unit==unit then return r end end end
"""

test('A line-of-sight failure keeps a visible player as a deferred retry row', setup + fail + """
losFail(first)
local e=entryFor('nameplate1'); assert(e and e.actions[1].deferred and not e.actions[1].ready)
assert(BuffTap:CastRetryBlocked(first))
assert(BuffTap.action and BuffTap.action.target=='nameplate2','main key moves on to the next player')
""")

test('Deferred players sort below ready players in candidates and rows', setup + fail + """
losFail(first)
local list=BuffTap:NearbyCandidates(true); assert(list[1].unit=='nameplate2' and list[#list].unit=='nameplate1')
local rows=BuffTap.nearbyFrame.rows; assert(rows[1].entry.unit=='nameplate2' and rows[2].entry.unit=='nameplate1')
assert(rows[2].action and rows[2].action.deferred and not rows[2].attrs.type1,'deferred row has no prepared cast until clicked')
""")

test('Main key never selects a deferred player while the delay lasts', setup + fail + """
losFail(first)
BuffTap.nearbyUnits.nameplate2=nil; refresh()
assert(not (BuffTap.action and BuffTap.action.target=='nameplate1'))
advance(10.2); refresh(); assert(BuffTap.action and BuffTap.action.target=='nameplate1','resumes normally after the delay')
""")

test('Clicking a deferred row retries the same verified player', setup + fail + """
losFail(first)
local row=rowFor('nameplate1'); local action=row.action; assert(action.deferred)
row.scripts.PreClick(row,'LeftButton',false)
assert(not BuffTap:CastRetryBlocked(action),'deliberate click lifts the delay')
assert(row.attrs.type1=='macro' and row.attrs.macrotext:find('Ally nameplate1',1,true))
""")

test('Right click on a deferred row does not lift the delay', setup + fail + """
losFail(first)
local row=rowFor('nameplate1'); local action=row.action
row.scripts.PreClick(row,'RightButton',false)
assert(BuffTap:CastRetryBlocked(action) and not row.attrs.type1)
""")

test('A deferred row whose nameplate left cannot be cast', setup + fail + """
losFail(first)
local row=rowFor('nameplate1'); local action=row.action
BuffTap.nearbyUnits.nameplate1=nil
row.scripts.PreClick(row,'LeftButton',false)
assert(BuffTap:CastRetryBlocked(action) and not row.attrs.type1)
""")

test('A recycled nameplate token cannot inherit a deferred row', setup + fail + """
losFail(first)
local row=rowFor('nameplate1'); local action=row.action
local old=UnitGUID; UnitGUID=function(u) return u=='nameplate1' and 'Player-Recycled' or old(u) end
row.scripts.PreClick(row,'LeftButton',false)
assert(BuffTap:CastRetryBlocked(action) and not row.attrs.type1)
assert(not entryFor('nameplate1') or not entryFor('nameplate1').actions[1].deferred)
""")

test('Removed nameplates are not kept as deferred candidates', setup + fail + """
losFail(first)
BuffTap.nearbyUnits.nameplate1=nil; BuffTap:InvalidateAura('nameplate1')
assert(not entryFor('nameplate1'))
""")

test('A deferred row stays put while hovered and moves down afterwards', setup + fail + """
local row=BuffTap.nearbyFrame.rows[1]; assert(row.entry.unit=='nameplate1'); row.scripts.OnEnter(row)
losFail(first)
assert(BuffTap.nearbyFrame.rows[1].entry.unit=='nameplate1','held under the mouse')
BuffTap.nearbyHovered=nil; BuffTap:UpdateNearbyWindow()
assert(BuffTap.nearbyFrame.rows[1].entry.unit=='nameplate2' and BuffTap.nearbyFrame.rows[2].entry.unit=='nameplate1')
""")

test('Deferred retry needs the rest of eligibility, not only a nameplate', setup + fail + """
losFail(first)
BuffTap.db.blacklist=BuffTap.db.blacklist or {}
local old=BuffTap.NearbyRecipientSafe; BuffTap.NearbyRecipientSafe=function(self,u) if u=='nameplate1' then return false end return old(self,u) end
assert(not entryFor('nameplate1'))
""")

test('Deferred rows are never offered in combat', setup + fail + """
losFail(first)
combat=true; assert(#BuffTap:NearbyCandidates(true)==0)
""")

# A failed eligibility probe must never disable the actual automatic retry guard.
for method in ('Validate','HelperSuppressed'):
    test('Deferred retry restores bypass after '+method+' raises', setup+fail+"losFail(first); local B=BuffTap; B.nearbyNeedCache={}; local original=B."+method+"; B."+method+"=function(self,a) if self.castRetryBypass then error('probe failed') end return original(self,a) end; local ok=pcall(B.NearbyActions,B,B:NearbyEntry('nameplate1')); B."+method+"=original; assert(not ok); assert(B.castRetryBypass==nil); assert(B:CastRetryBlocked(first),'automatic retry guard must remain active')")

test('Deferred retry preserves an enclosing bypass value',setup+fail+"losFail(first); local B=BuffTap; B.castRetryBypass='outer-probe'; B.nearbyNeedCache={}; B:NearbyActions(B:NearbyEntry('nameplate1')); assert(B.castRetryBypass=='outer-probe'); assert(B:CastRetryBlocked(first))")
