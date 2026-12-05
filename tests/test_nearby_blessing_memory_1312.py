from test_nearby import setup
from test_bufftap import test

PAL=setup+'''
local B=BuffTap; playerClass='PALADIN'; spells={}; book={};
spell(20217,'Blessing of Kings',1); spell(19740,'Blessing of Might',1); spell(19742,'Blessing of Wisdom',1)
B.bookDirty=true; B.db.buffs={bok=false,bom=false,bow=false}; B.db.targetBuffs={}; B.db.targetClassBlessings=true
B.db.targetBlessingClasses.WARRIOR='priority'; B.db.targetBlessingPriorities.WARRIOR={'bok','bom','bow'}
B.db.targetBlessingFallback=true; B.db.friendlyTarget=false
IsInGroup=function() return false end; IsInRaid=function() return false end; IsInInstance=function() return false,'none' end
C_UnitAuras.GetAuraCasterGUID=nil; C_UnitAuras.IsAuraFilteredOutByInstanceID=nil
local np='nameplate1'; local guid=UnitGUID(np)
function redraw() B.nearbyNeedCache={}; B.nearbySnapshot=nil; B:InvalidateAura(np); refresh() end
function queued() return B.action and B.action.nearby and B.action.key end
function kings(owner) auras[np]={}; aura(np,20217,'Blessing of Kings'); auras[np][1].sourceUnit=owner; redraw() end
function startCast() assert(queued()=='bom',tostring(queued())); local action=B.action; B.button.scripts.PreClick(B.button,'LeftButton',true); assert(B.buffCastAttempt); B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SENT','player','Ally nameplate1','cast-bom',action.id); return action end
function success(action,nearbyFirst) if nearbyFirst then B.nearbyEvents.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','cast-bom',action.id) end; B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','cast-bom',action.id) end
function might() auras[np]={}; aura(np,19740,'Blessing of Might'); redraw() end
kings(nil)
'''

test('Nearby unknown Kings allows selected Might fallback',PAL+"assert(queued()=='bom')")
test('Nearby verified own Kings still stays intact',PAL+"kings('player'); assert(not queued())")
test('Nearby verified other Kings still permits missing fallback',PAL+"UnitExists=function() return true end; kings('other'); assert(queued()=='bom')")
test('Nearby missing effects remain necessary',PAL+"aura(np,19740,'Blessing of Might'); aura(np,19742,'Blessing of Wisdom'); redraw(); assert(not queued())")
test('Nearby unknown tactical blessing still blocks',PAL+"aura(np,1044,'Blessing of Freedom'); redraw(); assert(not queued())")
test('Nearby incomplete aura scan still blocks',PAL+"local get=B.GetAuras; B.GetAuras=function(self,u,...) if u==np then return {incomplete=true} end return get(self,u,...) end; redraw(); assert(not queued())")
test('Nearby disabled fallback retains strict behavior',PAL+"B.db.targetBlessingFallback=false; redraw(); assert(not queued())")
for code,label in [("IsInGroup=function() return true end",'grouped'),("IsInInstance=function() return true,'party' end",'dungeon'),("IsInInstance=function() return true,'raid' end",'raid'),("IsInInstance=function() return true,'pvp' end",'BG'),("IsInInstance=function() return true,'arena' end",'arena'),("IsInInstance=function() return nil end",'unknown instance'),("IsInInstance=function() error('restricted') end",'refused instance'),("IsInInstance=function() return {secret=true} end",'hidden instance')]:
 test('Nearby unknown-owner exception excludes '+label,PAL+code+"; redraw(); assert(not queued())")
test('Direct Target mode keeps unknown-owner policy',PAL+"local choice=B:TargetBlessingChoice({unit=np,class='WARRIOR',nearby=false}); assert(choice=='skip')")
test('Group priority path keeps unknown-owner policy',PAL+"assert(B:PickBlessingPriority({unit=np,class='WARRIOR',nearby=true},{B:FindBuff('bom')},false)=='skip')")
test('Nearby successful main binding remembers Might and prevents Kings cycling',PAL+"local action=startCast(); might(); success(action); advance(3); redraw(); assert(B.nearbyBlessings[guid] and B.nearbyBlessings[guid].key=='bom'); assert(not queued())")
test('Nearby delivery before general success handler also records once',PAL+"local action=startCast(); might(); success(action,true); advance(3); redraw(); assert(B.nearbyBlessings[guid] and not queued())")
test('Nearby confirmed cast waits briefly for aura appearance',PAL+"local action=startCast(); success(action); redraw(); assert(not queued()); might(); advance(.2); redraw(); assert(not queued())")
test('Nearby missing effect after settle releases memory',PAL+"local action=startCast(); success(action); advance(3); redraw(); assert(queued()=='bom' and not B.nearbyBlessings[guid])")
test('Nearby readable removal releases previously seen effect',PAL+"local action=startCast(); might(); success(action); advance(3); redraw(); assert(not queued()); kings(nil); assert(queued()=='bom' and not B.nearbyBlessings[guid])")
test('Nearby remembers across nameplate range departure',PAL+"local action=startCast(); might(); success(action); advance(3); redraw(); B.nearbyUnits[np]=nil; redraw(); assert(B.nearbyBlessings[guid]); B.nearbyUnits[np]=guid; redraw(); assert(not queued())")
test('Nearby failed cast never records protection',PAL+"local action=startCast(); B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_FAILED','player','cast-bom',action.id); B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','unrelated',action.id); assert(not B.nearbyBlessings)")
test('Nearby interrupted cast never records protection',PAL+"local action=startCast(); B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_INTERRUPTED','player','cast-bom',action.id); success(action); assert(not B.nearbyBlessings)")
test('Nearby unrelated success identity does not record',PAL+"local action=startCast(); B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','other-cast',action.id); assert(not B.nearbyBlessings)")
test('Nearby old attempt does not record',PAL+"local action=startCast(); advance(4); success(action); assert(not B.nearbyBlessings)")
test('Nearby recycled recipient does not record',PAL+"local action=startCast(); local old=UnitGUID; UnitGUID=function(u) return u==np and 'Player-Recycled' or old(u) end; success(action); assert(not B.nearbyBlessings)")
test('Nearby joining group before click cancels fallback',PAL+"IsInGroup=function() return true end; B.button.scripts.PreClick(B.button,'LeftButton',true); assert(not B.action and not B.button.attrs.type1)")
test('Nearby gaining known ownership before click cancels fallback',PAL+"auras[np][1].sourceUnit='player'; B.button.scripts.PreClick(B.button,'LeftButton',true); assert(not B.action)")
test('Nearby successful row click records the same protection',PAL+"local row; for _,r in ipairs(B.nearbyFrame.rows) do if r.action and r.action.key=='bom' then row=r end end; assert(row); row.scripts.PreClick(row,'LeftButton',true); local action=row.action; B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SENT','player','Ally nameplate1','cast-bom',action.id); might(); success(action); advance(3); redraw(); assert(B.nearbyBlessings[guid] and not queued())")
test('Nearby world reset clears temporary cast memory',PAL+"local action=startCast(); might(); success(action); B.events.scripts.OnEvent(nil,'PLAYER_ENTERING_WORLD'); assert(not B.nearbyBlessings)")
test('Nearby verified foreign owner overrides remembered Might',PAL+"local action=startCast(); might(); success(action); advance(3); UnitExists=function() return true end; auras[np][1].sourceUnit='other'; redraw(); assert(queued()=='bok' and not B.nearbyBlessings[guid])")
test('Nearby remembered Might refreshes as Might without switching',PAL+"local action=startCast(); might(); success(action); advance(3); auras[np][1].duration=300; auras[np][1].expirationTime=GetTime()+1; redraw(); assert(queued()=='bom')")


test('Nearby failed unrelated spell does not cancel the matching attempt',PAL+"local action=startCast(); B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_FAILED','player','different',20217); might(); success(action); assert(B.nearbyBlessings[guid])")
test('Nearby remembered effect cannot cross profiles',PAL+"local action=startCast(); might(); success(action); advance(3); local copy={}; for k,v in pairs(B.db) do copy[k]=v end; B.db=copy; B:RecallNearbyBlessing(guid,B:GetAuras(np,false,true),{bom=true}); assert(not B.nearbyBlessings[guid])")
test('Nearby memory is bounded to 64 recent recipients',PAL+"local old=UnitGUID; local current; UnitGUID=function(u) if u==np then return current end return old(u) end; for i=1,65 do current='Player-memory-'..i; B.nearbyUnits[np]=current; B:RememberNearbyBlessing({unit=np,guid=current,nearbyBlessingKey='bom',db=B.db,playerGUID=UnitGUID('player')}); end; local n=0; for _ in pairs(B.nearbyBlessings) do n=n+1 end; assert(n==64)")
test('Nearby memory never captures a Greater or group action',PAL+"local action={key='bom',id=19740,target=np,targetGUID=guid,nearby=true,groupCast=true}; assert(not B:NearbyBlessingAttemptKey(action)); action.groupCast=nil; action.key='gbom'; assert(not B:NearbyBlessingAttemptKey(action))")
test('Nearby memory expires at public matching aura expiry',PAL+"local action=startCast(); might(); success(action); auras[np][1].duration=300; auras[np][1].expirationTime=GetTime()+30; redraw(); assert(B.nearbyBlessings[guid].expires<=GetTime()+30)")

if __name__=='__main__':
 import test_bufftap as r
 print('NEARBY_BLESSING_MEMORY',len(r.tests),'PASS',len(r.failures),'FAIL')
 if r.failures: raise SystemExit(1)
