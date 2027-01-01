"""Seeded simulated client. Run python tests/gameplay.py --seed 1383 --steps 120 --compare v1.38.2."""
import argparse, random, subprocess, io, zipfile
from pathlib import Path
from lupa.lua51 import LuaRuntime

T=Path(__file__).resolve().parent
ROOT=T.parent
_cache={}
def _git(tag,p):
    if tag not in _cache:
        archive=subprocess.check_output(['git','archive','--format=zip',tag,'addon/BuffTap'],cwd=ROOT)
        _cache[tag]=zipfile.ZipFile(io.BytesIO(archive))
    return _cache[tag].read(p.replace(chr(92),'/')).decode('utf-8-sig')
_comp=LuaRuntime(encoding=None); _dump=_comp.eval(b"function(s,n) return string.dump(assert(loadstring(s,n))) end")
def sources(tag=None):
    rd=(lambda p:_git(tag,'addon/BuffTap/'+p)) if tag else (lambda p:(ROOT/'addon/BuffTap'/p).read_text('utf-8-sig'))
    return [(l.strip(),rd(l.strip())) for l in rd('BuffTap.toc').splitlines() if l.strip().endswith('.lua')]
def dumps(tag=None,patch=None):
    key=(tag,)
    if patch is None and key in _cache: return _cache[key]
    out=[]
    for n,s in sources(tag):
        if patch: s=patch(n,s)
        out.append((n,_dump(s.encode('utf-8'),('@'+n).encode())))
    if patch is None: _cache[key]=out
    return out
MOCK=(T/'mock.lua').read_text('utf-8-sig')
TRACK=r'''
allFrames={}
do local cf=CreateFrame
 CreateFrame=function(...) local f=cf(...); allFrames[#allFrames+1]=f; if realShown then f.shown=true end
  rawset(f,'RegisterUnitEvent',function(s,e,u1,u2) s.registered[e]=true; s.unitEvents=rawget(s,'unitEvents') or {}; s.unitEvents[e]={[u1 or 'player']=true,[u2 or u1 or 'player']=true} end)
  rawset(f,'UnregisterAllEvents',function(s) for k in pairs(s.registered) do s.registered[k]=nil end end)
  rawset(f,'IsEventRegistered',function(s,e) return s.registered[e]==true end)
  return f end
end
function fireAll(e,...)
 local u=...; local n=#allFrames
 for i=1,n do local f=allFrames[i]
  if f.registered[e] and f.scripts.OnEvent then
   local ue=rawget(f,'unitEvents'); ue=ue and ue[e]
   if not ue or ue[u] then f.scripts.OnEvent(f,e,...) end
  end end
end
onUpdateRuns={}
local function vis(f) local d=0; while f and d<30 do if f~=UIParent and f.shown==false then return false end; f=f.parent; d=d+1 end return true end
function tick(sec,fps)
 fps=fps or 30; local dt=1/fps
 for _=1,math.floor(sec*fps+.5) do advance(dt)
  for i=1,#allFrames do local f=allFrames[i]; local u=f.scripts.OnUpdate; if u and vis(f) then onUpdateRuns[f]=(onUpdateRuns[f] or 0)+1; u(f,dt) end end
 end
end
callCounts={}
function countOn()
 local function wrap(t,pre) for k,v in pairs(t) do if type(v)=='function' and k~='AddDiag' then t[k]=function(...) callCounts[pre..k]=(callCounts[pre..k] or 0)+1; return v(...) end end end end
 wrap(BuffTap,'B:'); if BuffTap.API then wrap(BuffTap.API,'A.') end
 for _,n in ipairs({'C_UnitAuras','C_Item','C_Container','C_Spell','C_SpellBook','C_PaperDollInfo'}) do if type(_G[n])=='table' then wrap(_G[n],n..'.') end end
 for _,n in ipairs({'UnitGUID','UnitName','UnitExists','UnitClass','UnitIsUnit','UnitLevel','CreateFrame','UnitIsConnected','UnitCanAssist','UnitIsDeadOrGhost'}) do local v=_G[n]; if v then _G[n]=function(...) callCounts[n]=(callCounts[n] or 0)+1; return v(...) end end end
end
'''
class Sim:
    def __init__(s,tag=None,saved='{}',cls=None,pre='',locale=None,login=True,patch=None,profiles='nil',real_shown=True):
        s.lua=LuaRuntime(unpack_returned_tuples=True); s.lua.execute(MOCK); s.lua.execute('realShown='+str(real_shown).lower()); s.lua.execute(TRACK)
        s.lua.execute("BuffTapDB=nil; BuffTapProfiles=nil")
        if cls: s.lua.execute(f"playerClass='{cls}'")
        if locale: s.lua.execute(f"GetLocale=function() return '{locale}' end")
        if pre: s.lua.execute(pre)
        ns=s.lua.table(); ld=s.lua.eval("function(bc,...) return assert(loadstring(bc))(...) end")
        for n,bc in dumps(tag,patch): ld(bc,'BuffTap',ns)
        s.lua.execute(f"BuffTapDB={saved}; BuffTapProfiles={profiles}; B=BuffTap")
        if login:
            s.fire('ADDON_LOADED','BuffTap'); s.fire('PLAYER_LOGIN'); s.fire('PLAYER_ENTERING_WORLD',True,False); s.lua.execute('advance(6); BuffTap:Refresh()')
    def x(s,c): return s.lua.execute(c)
    def fire(s,e,*a): return s.lua.globals().fireAll(e,*a)
    def tick(s,sec,fps=30): s.lua.globals().tick(sec,fps)
    def count_on(s): s.x('countOn()')
    def reset_counts(s): s.x('callCounts={}')
    def counts(s,n=40): return sorted(((k,v) for k,v in s.lua.globals().callCounts.items()),key=lambda p:-p[1])[:n]
MODULES=['nearby','groupcheck','cleanse','combatcleanse','consumables','weapons','supplies','camping','situational']

# These calls are deliberately inert in this simulated frame tree. A typo must fail.
STRICT="""
strictWidgets={}
for k in string.gmatch([[
ClearAllPoints EnableKeyboard EnableMouse GetBackdrop GetCheckedTexture GetDisabledCheckedTexture
GetDisabledTexture GetFontObject GetHighlightTexture GetNormalFontObject GetNormalTexture
GetPushedTexture GetStringHeight GetTexture IsVisible Raise RegisterForDrag SetAllPoints SetAlpha
SetBackdrop SetBackdropBorderColor SetBackdropColor SetBlendMode SetClampedToScreen SetColorTexture
SetDesaturated SetDisabledFontObject SetDrawEdge SetFixedFrameLevel SetFixedFrameStrata SetFont
SetFontObject SetFrameLevel SetHideCountdownNumbers SetHighlightFontObject SetHighlightTexture
SetHitRectInsets SetJustifyH SetMovable SetNormalFontObject SetPoint SetReverse SetScale SetSwipeColor
SetSwipeTexture SetTexCoord SetTextColor SetToplevel SetVertexColor SetWordWrap StartMoving StopMovingOrSizing
]],"%S+") do strictWidgets[k]=true end
"""

def play(seed,steps,tag=None):
    rng=random.Random(seed)
    s=Sim(tag,cls='DRUID',saved='nil',pre=STRICT)
    s.tick(1)
    s.x('B:FinishOnboarding(); B.db.group=false; B.db.pauseResting=false; refresh()')
    s.count_on()
    trace=[]
    actions=[]
    try:
        for i in range(steps):
            event=rng.choice(('ride','combat','cast','cast','expire','target','zone','bags','gear','wait'))
            trace.append(event)
            if event=='ride':
                s.x("mounted=not mounted")
                s.fire('PLAYER_MOUNT_DISPLAY_CHANGED')
            elif event=='combat':
                s.x("combat=not combat")
                s.fire('PLAYER_REGEN_DISABLED' if s.x('return combat') else 'PLAYER_REGEN_ENABLED')
            elif event=='cast':
                s.x('''
local b=B.button
if not combat and b and B.action and B.action.target=='player' then
 local a=B.action
 b.scripts.PreClick(b,'LeftButton',true)
 if b.attrs.type1=='spell' and b.attrs.spell then
  assert(b.attrs.spell==a.id and (b.attrs.unit or 'player')=='player','wrong spell or recipient')
  fireAll('UNIT_SPELLCAST_SENT','player',UnitName('player'),'Cast-'..now,a.id)
  aura('player',a.id,a.name)
  fireAll('UNIT_SPELLCAST_SUCCEEDED','player','Cast-'..now,a.id)
  fireAll('UNIT_AURA','player')
  landed=(landed or 0)+1
 end
 b.scripts.PostClick(b,'LeftButton',true)
end''')
            elif event=='expire':
                s.x("auras.player={}")
                s.fire('UNIT_AURA','player')
            elif event=='gear':
                s.fire('PLAYER_EQUIPMENT_CHANGED',16,True)
            elif event!='wait':
                s.fire(dict(target='PLAYER_TARGET_CHANGED',zone='ZONE_CHANGED_NEW_AREA',bags='BAG_UPDATE_DELAYED')[event])
            s.tick(rng.choice((.1,.4,1.6)))
            actions.append(s.x("return B.action and B.action.id or 0"))
            s.x("assert(not B.action or not B.action.nearby,'unexpected Nearby cast without a nameplate')")
        calls=dict(s.counts(5000))
        assert calls.get('CreateFrame',0)<500+steps*3 and calls.get('B:Refresh',0)<steps*25+50, calls
        return actions,s.x('return landed or 0'),calls.get('B:Refresh',0)
    except Exception as e:
        raise AssertionError(f'seed={seed} step={len(trace)} events={trace}') from e

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--seed',type=int,default=1383)
    p.add_argument('--steps',type=int,default=120)
    p.add_argument('--compare')
    a=p.parse_args()
    now,casts,refresh=play(a.seed,a.steps)
    print('seed',a.seed,'steps',a.steps,'casts',casts,'refreshes',refresh)
    if a.compare:
        old,prior,work=play(a.seed,a.steps,a.compare)
        print('baseline',a.compare,'casts',prior,'refreshes',work,'changed steps',[i for i,(x,y) in enumerate(zip(old,now),1) if x!=y])
