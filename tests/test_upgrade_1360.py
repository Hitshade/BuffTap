# Loads settings written by the released 1.36.0 the way the game does and checks that everything still behaves the same.
# fixtures/upgrade-1.36.0.json holds, for each setup, the saved variables 1.36.0 wrote and what 1.36.0 then did with them.
import json
from test_bufftap import ROOT,ADDON,LuaRuntime,tests,failures,KEEP_GOING
SOURCES=[(line.strip(),(ADDON/line.strip()).read_text(encoding='utf-8-sig')) for line in (ADDON/'BuffTap.toc').read_text(encoding='utf-8').splitlines() if line.strip().endswith('.lua')]
GEAR=(ROOT/'tests/test_places.py').read_text(encoding='utf-8').split("GEAR='''",1)[1].split("'''",1)[0]
SER=r'''
function SER(v,ind)
 if type(v)=='table' then local ks={} for k in pairs(v) do ks[#ks+1]=k end
  table.sort(ks,function(a,b) if type(a)==type(b) then return a<b end return type(a)=='number' end)
  local o={} for _,k in ipairs(ks) do if type(v[k])~='function' and type(v[k])~='userdata' then o[#o+1]='['..(type(k)=='number' and k or string.format('%q',k))..']='..SER(v[k]) end end
  return '{'..table.concat(o,',')..'}' end
 if type(v)=='string' then return string.format('%q',v) end return tostring(v) end
'''
SNAP=r'''
local B=BuffTap; local out={}
B:InvalidateAura(); B:Refresh()
out.rules={} for i,r in ipairs(B.db.placeRules) do out.rules[i]=SER(r) end
local function acts(l) local o={} for _,a in ipairs(l or {}) do o[#o+1]=a.kind..':'..tostring(a.slot)..':'..tostring(a.item)..':'..tostring(a.rule and a.rule.id) end table.sort(o) return table.concat(o,' ') end
out.due=acts(B.placeDue); out.queue=acts(B.placeQueueDue)
local st={} for k,v in pairs(B.placeStatus or {}) do st[#st+1]=tostring(k)..'='..tostring(v) end table.sort(st); out.status=table.concat(st,' ')
out.worn=tostring(worn(6))..' '..tostring(worn(13))..' '..tostring(worn(14))
local t={} for _,b in ipairs(B:TargetAssignableBuffs()) do t[#t+1]=b.key..'='..tostring(B:TargetBuffEnabled(b)) end out.target=table.concat(t,' ')
B.blessingClassList=nil
for _,c in ipairs({'WARRIOR','MAGE','PRIEST','ROGUE'}) do
 theirClass=c; B:InvalidateAura(); B.nearbyNeedCache={}
 local list=B:ClassList(); B.blessingClassList=list; local o={}
 for _,n in ipairs(B:NearbyNeeds({unit='nameplate1',class=c,name='X',nearby=true,guid='Player-nameplate1'},list)) do o[#o+1]=n.action.key end
 out['nearby-'..c]=table.concat(o,' ')
 local keep=B.db.friendlyTarget; B.db.friendlyTarget=true; B:InvalidateAura(); B:Refresh()
 -- A selected outsider now uses Nearby while both modes are active. The
 -- main action may be a personal buff, even a different blessing.
 local routed=B:RouteTargetToNearby()
 local s=routed and B:SelectedNearbyEntry()
 local act=s and s.actions[1] or (not routed and B.action)
 out['ontarget-'..c]=act and act.quickTarget and act.key or 'none'
 if routed then
  if act then assert(act.nearbyTarget and act.target=='target','wrong Nearby recipient for '..c) end
  local enabled=B.db.nearbyBuffing; B.db.nearbyBuffing=false; B:InvalidateAura(); B:Refresh()
  assert(out['ontarget-'..c]==(B.action and B.action.quickTarget and B.action.key or 'none'),'Target-only mismatch for '..c)
  B.db.nearbyBuffing=enabled
 end
 B.db.friendlyTarget=keep
end
out.keys=SER(B.db.keys); out.size=tostring(B.db.size); out.placeOn=tostring(B.db.placeEnabled)
out.sound=tostring(B.db.placeSoundEnabled)..tostring(B.db.placeSound)..tostring(B.db.placeChat)
return SER(out)
'''
UNITS="""
theirClass='WARRIOR'; local oc=UnitClass; UnitClass=function(u) if u=='target' or u=='nameplate1' then return theirClass,theirClass end return oc(u) end
local oe=UnitExists; UnitExists=function(u) return u=='nameplate1' or oe(u) end
for _,n in ipairs({'party1','party2'}) do end; GetNumSubgroupMembers=function() return 0 end
UnitLevel=function() return 60 end
"""
DR=UNITS+"seed(); pack[2]=LINK(7052); gear[6]=LINK(600); pack[3]=LINK(11122); COUNT[13457]=5; useSpell[13457]=17543\n"
PR=UNITS+"spells={}; book={}; spell(1243,'Power Word: Fortitude',1); spell(14752,'Divine Spirit',1); spell(976,'Shadow Protection',1); spell(6346,'Fear Ward',1); spell(588,'Inner Fire',1)\n"
PA=UNITS+"spells={}; book={}; spell(19740,'Blessing of Might',1); spell(19742,'Blessing of Wisdom',1); spell(20217,'Blessing of Kings',1); spell(465,'Devotion Aura',1)\n"
GO="local B=BuffTap; go('Eastern Plaguelands'); swimming=true; fire('ZONE_CHANGED'); advance(8)\n"
GO="go('Eastern Plaguelands'); swimming=true; fire('ZONE_CHANGED'); advance(8)"
CASES={
 'rules':('DRUID',DR,GO),
 'midswap':('DRUID',DR,"go('Stormwind City'); advance(14)"),
 'untouched':('DRUID',DR,GO),
 'priest':('PRIEST',PR,''),
 'paladin-simple':('PALADIN',PA,''),
 'paladin-class':('PALADIN',PA,''),
}
def boot(cls,world,saved):
    lua=LuaRuntime(unpack_returned_tuples=True); X=lua.execute
    X((ROOT/'tests/mock.lua').read_text(encoding='utf-8')); X(SER)
    X("playerClass='%s'; BuffTapDB=nil; BuffTapProfiles=nil"%cls)
    ns=lua.table(); load=lua.eval('function(s,n,...) return assert(loadstring(s,n))(...) end')
    for name,text in SOURCES: load(text,'@'+name,'BuffTap',ns)
    X('errors={}; geterrorhandler=function() return function(e) errors[#errors+1]=e end end')
    X(GEAR); X(world); X(saved) # the game restores saved settings only after the files have run
    X("local e=BuffTap.events; for _,event in ipairs({'ADDON_LOADED','PLAYER_LOGIN','PLAYER_ENTERING_WORLD'}) do e.scripts.OnEvent(e,event,event=='ADDON_LOADED' and 'BuffTap' or nil) end; advance(6)")
    return lua
def look(lua,after):
    lua.execute(after); lua.execute('RES='+lua.execute(SNAP))
    found={k:v if isinstance(v,str) else lua.eval('SER(RES.%s)'%k) for k,v in lua.globals().RES.items()}
    found['errors']=lua.eval('SER(errors)'); return found
def save(lua):
    lua.execute("local f=LibStub('AceDB-3.0').frame; f.scripts.OnEvent(f,'PLAYER_LOGOUT')")
    return 'BuffTapDB='+lua.eval('SER(BuffTapDB)')+'\nBuffTapProfiles='+lua.eval('SER(BuffTapProfiles)')
def compare(name):
    cls,world,after=CASES[name]; case=FIXTURE[name]
    lua=boot(cls,world+case['world'],case['saved']); found=look(lua,after)
    wrong={k:(case['expected'].get(k),found.get(k)) for k in set(found)|set(case['expected']) if found.get(k)!=case['expected'].get(k)}
    assert not wrong,wrong
    if name=='rules': lua.execute("local f=assert(BuffTap.placeWindow); assert(f.shown and f.rows[1].action.item==12846 and f.rows[2].action.item==7052 and f.rows[3].action.item==13457,'click, key and remind rules are all listed')")
    if name=='untouched': assert lua.eval('BuffTap.placeWindow==nil')
    kept='gear='+lua.eval('SER(gear)')+'; pack='+lua.eval('SER(pack)')+'\n'
    assert look(boot(cls,world+kept,save(lua)),after)==found,'a second login changed something'
FIXTURE=json.loads((ROOT/'tests/fixtures/upgrade-1.36.0.json').read_text(encoding='utf-8'))
for name in CASES:
    title='Upgrade from 1.36.0 keeps the '+name+' setup'
    try: compare(name)
    except Exception as exc:
        if not KEEP_GOING: raise
        failures.append((title,str(exc)[:300])); print('FAIL',title,'::',str(exc)[:300]); continue
    tests.append(title); print('PASS',title)
