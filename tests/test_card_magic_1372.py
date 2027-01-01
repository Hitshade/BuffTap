# The cast animation of the large card: it only draws, ends before the next cast and never holds back a click.
import re,struct
from test_bufftap import test,ADDON
from test_cards_1370 import START

# Textures that remember their masks, and refuse what the game would refuse.
MAGIC=START+"""
local made,masksMade=0,0
local observe
local function picture(t)
 if rawget(t,'pictured') then return t end; rawset(t,'pictured',true); t.on={}; t.visible=true
 t.Show=function(s) s.visible=true end; t.Hide=function(s) s.visible=false end; t.SetShown=function(s,v) s.visible=v and true or false end; t.IsShown=function(s) return s.visible end
 t.SetTexture=function(s,f) s.file=f; return true end
 local point=t.SetPoint
 t.SetPoint=function(s,k,frame,where,x,y,...)
   if observe and k=='CENTER' and where=='TOPLEFT' then observe[s]=x end
   return point(s,k,frame,where,x,y,...)
 end
 t.SetRotation=function(s,v) assert(v==v and math.abs(v)<1e4,'rotation'); s.turn=v end
 t.SetVertexOffset=function(s,i,x,y) assert(i>=1 and i<=4 and x==x and y==y,'corner') end
 t.SetSize=function(s,w,h) assert(w==w and h==h and w>=0 and h>=0 and w<20000,'size '..tostring(w)..' '..tostring(h)); s.width=w; s.height=h end
 t.SetVertexColor=function(s,r,g,b,a) assert(r==r and (a==nil or a==a and a>=0 and a<=1.0001),'color '..tostring(a)); s.tone={r,g,b,a} end
 t.AddMaskTexture=function(s,m) assert(m.isMask,'not a mask'); s.on[m]=true; local n=0; for _ in pairs(s.on) do n=n+1 end; assert(n<=3,'too many masks') end
 t.RemoveMaskTexture=function(s,m) s.on[m]=nil end
 return t
end
local outer=CreateFrame
CreateFrame=function(...)
 local f=outer(...); if rawget(f,'pictures') then return f end; rawset(f,'pictures',true)
 local textures=f.CreateTexture; f.CreateTexture=function(s,...) made=made+1; local t=textures(s,...); return picture(t) end
 f.CreateMaskTexture=function(s) masksMade=masksMade+1; local t=picture(textures(s)); t.isMask=true; return t end
 return f
end
CreateColor=function(r,g,b,a) return {SetRGBA=function(s,r,g,b,a) assert(a==a and a>=0 and a<=1.0001) end} end
B.db.cardMotion='full'
local d=B.cardDriver
local function run(seconds) for _=1,math.floor(seconds/.02+.5) do
 advance(.02); if d.scripts.OnUpdate then d.scripts.OnUpdate(d,.02) end
 local f=B.cardMagicFrame; if f and f.scripts.OnUpdate then f.scripts.OnUpdate(f,.02) end
end end
local given={5232,467}
-- Every cast has its own ID: sent starts one, landed confirms it.
local casts=0
local function sent(id,who) casts=casts+1; local guid='cast-'..casts; B.cardEvents.scripts.OnEvent(nil,'UNIT_SPELLCAST_SENT','player',who or '',guid,id); return guid end
local function landed(guid,id) B.cardEvents.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player',guid,id) end
local function cast() local c=live.lead; assert(c and c.entry.cast,'nothing to cast'); local id=c.entry.cast; landed(sent(id),id); return c end
local function buffed() aura('player',5232,'Mark of the Wild',1800,1800); refresh() end
local function masked(c) local n=0; for _,t in ipairs({c.scene,c.fade,c.icon,c.art[1],c.shadow[2],c.glow[3]}) do for _ in pairs(t.on or {}) do n=n+1 end end; return n end
local function healthy() assert(B.cardMagicError==nil,B.cardMagicError) end
"""

test('A cast dissolves the large card and gives everything back',MAGIC+"""
cards(); run(1); local old=cast(); assert(not B:CardMagicRunning()); old.SetFrameLevel=function(s,v) s.high=v end; buffed(); healthy()
assert(B:CardMagicRunning() and live.main and live.main~=old and old:IsShown(),'the old card burns over the new one'); assert(masked(old)>=12,masked(old)); assert(masked(live.main)==0)
local ox,oy=at(old); local nx,ny=at(live.main); assert(ox==nx and oy==ny,'same place'); assert(old.high==40,'on top')
run(1.5); healthy(); assert(not B:CardMagicRunning() and not old:IsShown() and masked(old)==0 and old.high==20,'handed back'); assert(live.main.alpha==B.db.cardOpacity and not B.cardMagicFrame:IsShown() and B.cardMagicFrame.scripts.OnUpdate==nil)
""")

test('The next card is clickable at once, and only the right one',MAGIC+"""
B.CollectUpcoming=function() return {{key='one',scene='Food',icon=1,title='One',upcoming=true},{key='two',scene='Flask',icon=1,title='Two',upcoming=true}} end
cards(); run(1); assert(#live.rows>=3); cast(); buffed(); healthy(); assert(#moves>0 and B:CardMagicRunning(),'small cards still move')
assert(B.button.mouse==false and live.main.alpha==0,'the old name is still readable: no click on a card you cannot see'); assert(B.button.attrs.type1=='spell' and bindings.MOUSEWHEELDOWN,'the key never waits')
run(.2); assert(B:CardMagicRunning() and #moves>0 and live.main.alpha==B.db.cardOpacity,'readable'); assert(B.button.mouse==true,'and clickable, while the rest still moves')
assert(live.main.entry.button==B.button and B.action.name==live.main.title.text); for _,q in ipairs(B.queueButtons) do assert(not q.mouse,'moving cards do not take clicks') end
assert(B.button.attrs.type1=='spell' and bindings.MOUSEWHEELDOWN,'key binding stays'); for _=1,70 do run(.02); assert(B.button.mouse==true) end; healthy()
""")

test('It ends before the next cast, whatever is left of the cooldown',MAGIC+"""
for left=.3,1.5,.05 do local t=B:CardMagicTime(left); assert(t>=.45 and t<=1.4); if left>=.6 then assert(t<=left-.11,left..' '..t) end end
assert(B:CardMagicTime(nil)<1 and B:CardMagicTime(0)<=.6)
cards(); run(1); local cd=C_Spell.GetSpellCooldown; C_Spell.GetSpellCooldown=function(id) if id==61304 then return {startTime=GetTime()-.1,duration=1.5} end; return cd(id) end
cast(); buffed(); healthy(); local r=B.cardMagicFrame.magic; assert(math.abs(r.T-1.28)<.03,r.T); run(1.24); assert(B:CardMagicRunning()); run(.08); assert(not B:CardMagicRunning()); healthy()
""")

test('Every front in every style draws a whole cast without an error',MAGIC+"""
cards(); run(1); local play=B.PlayCardMagic; local want; B.PlayCardMagic=function(s,o) o.kind=want; return play(s,o) end
for _,style in ipairs(B.CardFrameOrder) do if style~='class' then for kind=1,5 do
 want=kind; auras.player={}; B.db.cardFrame=style; B.db.cardWidth=kind==2 and 1.8 or 1; B:NormalizeCards(); refresh(); run(1); local old=cast(); buffed(); healthy()
 assert(B:CardMagicRunning(),style..kind); local f=B.cardMagicFrame; assert(f.magic.kind==kind); run(.08); assert(old:IsShown() and masked(old)>0 or style=='minimal' and old:IsShown()); run(1.2); healthy(); assert(not B:CardMagicRunning() and not old:IsShown(),style..kind)
end end end
""")

test('Casting over and over never piles anything up',MAGIC+"""
cards(); run(1); local owned0
for i=1,40 do
 cast(); if i%2==1 then buffed() else auras.player={}; refresh() end; healthy(); run(i%3==0 and .2 or 1)
 if i==12 then owned0=made end
end
run(2); healthy(); assert(not B:CardMagicRunning() and #moves==0 and live.main:IsShown() and live.main.alpha==B.db.cardOpacity and B.button.mouse==true)
assert(#pool.Main<=4,#pool.Main); assert(made-owned0<500,made-owned0)
""")

test('Fades only, Off and Reduce motion never play it',MAGIC+"""
for _,mode in ipairs({'subtle','off','reduced'}) do
 auras.player={}; B.db.cardMotion=mode=='reduced' and 'full' or mode; B.db.optionsReduceMotion=mode=='reduced'; cards(); refresh(); run(1); local old=cast(); buffed(); assert(not B:CardMagicRunning(),mode)
 if mode=='off' then assert(#moves==0 and live.main.alpha==B.db.cardOpacity,'the next one is simply there') else assert(#moves>0) end; run(1); assert(masked(old)==0 and #moves==0 and live.main:IsShown())
end
assert(B.cardMagicFrame==nil,'nothing is even loaded')
""")

test('Only a confirmed cast of that card plays it',MAGIC+"""
cards(); run(1); buffed(); assert(not B:CardMagicRunning(),'somebody else buffed you'); run(1)
landed(sent(8690),8690); auras.player={}; refresh(); assert(not B:CardMagicRunning())
""")

test('Combat, a style change and a moved stack end it at once',MAGIC+"""
local function start() auras.player={}; refresh(); run(1); local old=cast(); buffed(); healthy(); assert(B:CardMagicRunning()); run(.2); return old end
cards(); local old=start(); B.db.cardX=B.db.cardX+60; B:SyncCards(); assert(not B:CardMagicRunning() and not old:IsShown() and masked(old)==0 and live.main.alpha==B.db.cardOpacity)
old=start(); B.db.cardMotion='subtle'; B:SyncCards(); assert(not B:CardMagicRunning() and not old:IsShown()); B.db.cardMotion='full'; B:SyncCards()
old=start(); B.db.cardFrame='minimal'; B:SyncCards(); assert(not B:CardMagicRunning() and masked(old)==0); healthy()
old=start(); combat=true; safety('blocked'); B.cardEvents.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED'); assert(not B:CardMagicRunning() and live.main==nil and not old:IsShown() and not B.cardMagicFrame:IsShown())
combat=false; safety('ready'); refresh(); old=start(); B:SetReminderStyle('icons'); assert(not B:CardMagicRunning() and not old:IsShown())
""")

test('It never touches a button or takes the mouse',MAGIC+"""
cards(); run(1); cast(); buffed(); healthy(); local f=B.cardMagicFrame; assert(f:GetParent()==UIParent and f.mouse==false and not f.protected and moved[f][2]==UIParent)
""")

test('A client without masks still gets the light, and the card just fades',MAGIC+"""
local make=CreateFrame; CreateFrame=function(...) local f=make(...); f.CreateMaskTexture=function() error('no masks') end; return f end
cards(); run(1); local old=cast(); buffed(); healthy(); assert(B:CardMagicRunning() and masked(old)==0); run(.3); assert(old.alpha<.01,old.alpha); run(1.5); healthy(); assert(not old:IsShown() and live.main:IsShown())
""")

test('If drawing fails, the plain exit takes over for good and nothing is lost',MAGIC+"""
cards(); run(1); local old=cast(); buffed(); healthy(); run(.1); local r=B.cardMagicFrame.magic; r.parts=nil; run(.04); assert(B.cardMagicError and not B:CardMagicRunning(),'stopped')
assert(not old:IsShown() and masked(old)==0 and live.main.alpha==B.db.cardOpacity and B.button.mouse==true); run(1); auras.player={}; refresh(); run(1); old=cast(); buffed(); assert(not B:CardMagicRunning() and #moves>0); run(1); assert(not old:IsShown() and live.main:IsShown())
""")

test('The last card dissolves too, and leaves nothing',MAGIC+"""
aura('player',467,'Thorns',600,600); cards(); run(1); local old=cast(); buffed(); healthy(); assert(live.main==nil and B:CardMagicRunning() and old:IsShown(),'it plays without a next card'); run(2); assert(not B:CardMagicRunning()); healthy(); assert(not old:IsShown() and masked(old)==0)
""")

test('The five fronts take turns and never repeat',MAGIC+"""
cards(); run(1); local n,last={0,0,0,0,0},0
for i=1,30 do cast(); if i%2==1 then buffed() else auras.player={}; refresh() end; local k=B.cardMagicFrame.magic.kind; assert(B:CardMagicRunning()); assert(k~=last,'repeat'); last=k; n[k]=n[k]+1; run(1.5) end
for j=1,5 do assert(n[j]==6) end
""")

# Beta1 in the live game: with fast casting some casts had no animation.
SPAM=MAGIC+"""
local up=1; B.CollectUpcoming=function() local l={}; for i=1,3 do l[i]={key='u'..(up+i),scene='Food',icon=1,title='U'..(up+i),upcoming=true} end; return l end
cards(); run(2); local played,blocked=0,0; local play=B.PlayCardMagic; B.PlayCardMagic=function(...) played=played+1; return play(...) end
local function copies(key) local out={}; for _,m in ipairs(moves) do local c=m.card; if c.kind=='Main' and c~=live.main and c:IsShown() and (c.entry and c.entry.key)==key then out[c]=true end end
 local g=B.cardMagicFrame and B.cardMagicFrame.magic and B.cardMagicFrame.magic.ghost; if g and g.card:IsShown() then out[g.card]=true end; return out end
local function flip(i) if i%2==1 then buffed() else auras.player={}; refresh() end end
local function wait(s) for _=1,math.floor(s/.02+.5) do run(.02); if not B.button.mouse and not live.covered then blocked=blocked+1 end end end
"""
test('Every cast plays while the list keeps changing, and the next card stays clickable',SPAM+"""
for _,gap in ipairs({1.5,1}) do for _,noise in ipairs({0,2,5}) do played=0; blocked=0
 for i=1,20 do cast(); flip(i); local t=0; for _=1,noise do wait(.16); t=t+.16; up=up+1; refresh() end; wait(gap-t) end
 assert(played==20,gap..' '..noise..': '..played); assert(blocked==0,gap..' '..noise..' blocked '..blocked)
end end; run(2); healthy(); assert(#moves==0 and live.main.alpha==B.db.cardOpacity and not B:CardMagicRunning() and #pool.Main<=4)
""")
test('A cast reported after the buff landed still plays, once',SPAM+"""
for _,lag in ipairs({.02,.1,.3}) do played=0; for i=1,20 do local id,old=live.lead.entry.cast,live.main; local guid=sent(id); flip(i); wait(lag); landed(guid,id); local n=0; for c in pairs(copies(old.entry.key)) do n=n+1 end; assert(n==1,'copies '..n); assert(live.main.alpha==0,'hidden from the first moment'); run(.2); assert(B.button.mouse==true,'clickable once it is readable'); wait(1.3-lag) end; assert(played==20,lag..': '..played) end
run(2); healthy(); assert(live.left==nil and live.heard==nil); assert(#moves==0 and live.main:IsShown() and live.main.alpha==B.db.cardOpacity and #pool.Main<=4)
""")
test('A cast reported before its card is there plays when that card goes',SPAM+"""
-- The key already offers the next buff, but its card is not drawn yet.
cast(); local sync=B.SyncCards; B.SyncCards=function() end; buffed(); assert(B.action.id==467); landed(sent(467),467); B.SyncCards=sync; assert(live.heard and played==0); B:SyncCards(); assert(played==1); run(1.2); aura('player',467,'Thorns',600,600); refresh(); assert(played==2,played); run(2); healthy()
""")
test('An old report never plays for a later card',SPAM+"""
landed(sent(467),467); buffed(); played=0; run(.5); aura('player',467,'Thorns',600,600); refresh(); assert(played==0,'that cast was not for this card')
""")
test('A late report respects the Animation setting, combat and small cards only',SPAM+"""
for _,mode in ipairs({'subtle','off'}) do B.db.cardMotion=mode; auras.player={}; refresh(); run(1); local id=live.lead.entry.cast; local guid=sent(id); buffed(); landed(guid,id); assert(played==0,mode); run(1) end
B.db.cardMotion='full'; B.db.cardLarge=false; auras.player={}; refresh(); run(1); local id=live.lead.entry.cast; local guid=sent(id); buffed(); landed(guid,id); assert(played==0,'small cards'); run(1); B.db.cardLarge=true; auras.player={}; refresh(); run(1); id=live.lead.entry.cast; guid=sent(id); buffed()
combat=true; safety('blocked'); B.cardEvents.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED'); landed(guid,id); assert(played==0 and live.main==nil,'combat')
""")

# Review of beta2: casts have to belong to the right card, and cleaning up must always finish.
PARTY=MAGIC+"""
UnitName=function(u) return ({player='Tester',party1='Alice',party2='Bob'})[u] end; local guidOf=UnitGUID; UnitGUID=function(u) if u=='player' or u=='target' or u:find('^party') then return guidOf(u) end end
B.db.group=true; B.db.buffs.thorns=false; aura('player',5232,'Mark of the Wild'); cards(); run(1); assert(B.action.target=='party1' and live.main.entry.key:find(B.action.targetGUID,1,true),B.action.target); local id=B.action.id
"""
test('A failed cast on one player never plays for the next one',PARTY+"""
SPELL_FAILED_OUT_OF_RANGE='Too far'; B.button.scripts.PreClick(B.button,'LeftButton',true); sent(id,'Alice'); B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_FAILED','player','failed',id); B.events.scripts.OnEvent(nil,'UI_ERROR_MESSAGE',1,SPELL_FAILED_OUT_OF_RANGE); run(.08); refresh()
assert(B.action.target=='party2',B.action.target); B.button.scripts.PreClick(B.button,'LeftButton',true); local guid=sent(id,'Bob'); local bob=live.main; landed(guid,id); assert(not B:CardMagicRunning(),'not for Alice'); assert(bob.castAt,'Bob got it')
aura('party2',id,'Mark of the Wild'); refresh(); assert(B:CardMagicRunning() and B.cardMagicFrame.magic.ghost.card==bob); run(2); healthy()
""")
test('A right-click or a click that was refused never earns an animation',MAGIC+"""
cards(); run(1); for _,down in ipairs({true,false}) do B.button.scripts.PreClick(B.button,'RightButton',down); B.button.scripts.PostClick(B.button,'RightButton',down) end; assert(live.click==nil,'right'); local id=live.main.entry.cast
aura('player',5232,'Mark of the Wild',1800,1800); B:InvalidateAura('player'); B.button.scripts.PreClick(B.button,'LeftButton',true); assert(live.click==nil,'refused')
""")
test('A mouse click counts when it is let go, however long it was held',MAGIC+"""
cards(); run(1); local b,id=B.button,live.main.entry.cast; local attempts=0; local begin=B.BeginHelperAttempt; B.BeginHelperAttempt=function(...) attempts=attempts+1; return begin(...) end
b.scripts.OnMouseDown(b,'LeftButton'); b.scripts.PreClick(b,'LeftButton',true); b.scripts.PostClick(b,'LeftButton',true); assert(attempts==0 and live.click==nil,'nothing cast yet'); run(.6); assert(B.action and b.attrs.type1=='spell')
b.scripts.OnMouseUp(b,'LeftButton'); b.scripts.PreClick(b,'LeftButton',false); assert(attempts==1 and live.click and live.click.cast==id); local c=live.main; landed(sent(id),id); b.scripts.PostClick(b,'LeftButton',false); assert(c.castAt)
advance(1); b.scripts.PreClick(b,'LeftButton',true); assert(attempts==2,'a key counts on the press'); b.scripts.PostClick(b,'LeftButton',true); b.scripts.PreClick(b,'LeftButton',false); b.scripts.PostClick(b,'LeftButton',false); assert(attempts==2)
""")
test('A failed click is forgotten, also when the game does not report starts',PARTY+"""
B.button.scripts.PreClick(B.button,'LeftButton',true); assert(live.click); B.cardEvents.scripts.OnEvent(nil,'UNIT_SPELLCAST_FAILED','player','f',id); assert(live.click==nil)
B.button.scripts.PreClick(B.button,'LeftButton',true); live.starts=true; B.cardEvents.scripts.OnEvent(nil,'UNIT_SPELLCAST_FAILED','player','older',id); assert(live.click,'an older failure is not this click')
B.button.scripts.PreClick(B.button,'LeftButton',true); local g=sent(id,'Alice'); assert(live.click==nil,'used up'); B.cardEvents.scripts.OnEvent(nil,'UNIT_SPELLCAST_FAILED','player',g,id); landed(g,id); assert(not live.main.castAt); landed('never started',id); assert(not live.main.castAt,'not ours')
""")
test('The clicked player counts however the game names them',PARTY+"""
for _,who in ipairs({'Alice','Alice Smith','party1','','somebody'}) do live.main.castAt=nil; B.button.scripts.PreClick(B.button,'LeftButton',true); landed(sent(id,who),id); assert(live.main.castAt,who) end
""")
test('A cast on somebody else never uses up or takes the click',PARTY+"""
B.button.scripts.PreClick(B.button,'LeftButton',true); landed(sent(id,'Bob'),id); assert(not live.main.castAt and live.click,'Bob is not Alice'); landed(sent(id,'Alice'),id); assert(live.main.castAt)
""")
test('A moved party token cannot give Bob the click on Alice',PARTY+"""
B.button.scripts.PreClick(B.button,'LeftButton',true); local key=live.click.key
local old=UnitGUID; UnitGUID=function(u) if u=='party1' then return old('party2') elseif u=='party2' then return old('party1') end return old(u) end
UnitName=function(u) return ({player='Tester',party1='Bob',party2='Alice'})[u] end
assert(not B:CardCastKey(sent(id,'Bob'))); assert(B:CardCastKey(sent(id,'Alice'))==key)
""")
for start in ('true','false'):
    test('Delayed earlier spell with no name keeps its credit, start='+start,MAGIC+"""
cards(); run(1); local id=B.action.id; local b=B.button; b.scripts.PreClick(b,'LeftButton',true)
local orig=live.click; buffed(); run(.06); assert(B.action.id~=id); b.scripts.PreClick(b,'LeftButton',true)
local new=live.click; assert(live.prior==orig and new.cast~=id)
if """+start+""" then assert(B:CardCastKey(sent(id,''))==orig.key) else landed('no-start',id) end
assert(live.prior==nil and live.click==new)
""")
test('Two quick clicks each keep their own cast',PARTY+"""
local b,alice=B.button,live.main.entry.key; b.scripts.PreClick(b,'LeftButton',true); local first=live.click; aura('party1',id,'Mark of the Wild'); B:InvalidateAura('party1'); refresh(); assert(B.action.target=='party2'); b.scripts.PreClick(b,'LeftButton',true); assert(live.click~=first and live.prior==first)
local ga,gb=sent(id,'Alice'),sent(id,'Bob'); landed(gb,id); assert(live.main.castAt and live.main.entry.key~=alice)
""")
for order in ("'Bob','Alice'","'Alice','Bob'","'Bob','somebody'"):
    test('Two quick clicks are both credited in any order: '+order,PARTY+"""
local b=B.button; b.scripts.PreClick(b,'LeftButton',true); local alice=live.click.key; aura('party1',id,'Mark of the Wild'); B:InvalidateAura('party1'); refresh(); b.scripts.PreClick(b,'LeftButton',true); local bob=live.click.key; assert(alice~=bob)
local who={"""+order+"""}; local g1,g2=sent(id,who[1]),sent(id,who[2]); assert(live.click==nil and live.prior==nil,'both used'); assert(B:CardCastKey(g1)==(who[1]=='Bob' and bob or alice) and B:CardCastKey(g2)==(who[1]=='Bob' and alice or bob))
""")
test('Surnames, units and strangers are told apart',PARTY+"""
local full={player={'Tester','Stone'},party1={'Alice','Smith'},party2={'Alice','Jones'},target={'Charlie','Reed'}}; UnitName=function(u) local n=full[u]; if n then return n[1],n[2] end end; refresh(); local key=live.click
local function try(who) live.click=nil; live.prior=nil; B.button.scripts.PreClick(B.button,'LeftButton',true); assert(live.click); return B:CardCastKey(sent(id,who))~=nil end
B.button.casting=nil; assert(try('Alice Smith') and try('party1') and try('Alice') and try('Somebody Else'),'hers'); assert(not try('Alice Jones') and not try('party2') and not try('Charlie') and not try('Charlie Reed'),'not hers')
""")
test('A spell only for yourself counts whoever is targeted',MAGIC+"""
local named=UnitName; UnitName=function(u) if u=='target' then return 'Charlie' end; return named(u) end; local def={key='x',kind='self'}; local find=B.FindBuff; cards(); run(1); local c=live.main; B.FindBuff=function(s,k) local d=find(s,k); if d and k==B.action.key then d=setmetatable({kind='self'},{__index=d}) end; return d end
B.button.scripts.PreClick(B.button,'LeftButton',true); local id=c.entry.cast; landed(sent(id,'Charlie'),id); assert(c.castAt)
""")
test('When the next card is replaced before it is readable, the new one takes its place',MAGIC+"""
cards(); run(1); local old=cast(); buffed(); run(.06); local second=live.main; assert(second.entry.cast==467 and B:CardMagicRunning()); auras.player={}; refresh(); assert(live.main.entry.cast==5232); local shown=0; for _,m in ipairs(moves) do if m.card.kind=='Main' then shown=shown+1 end end; assert(shown==0,'the replaced card is gone at once')
assert(B:CardMagicRunning() and live.main.alpha<.6 and B.button.mouse==false); refresh(); assert(live.main.alpha<.6,'a refresh does not flash it'); run(.2); assert(live.main.alpha==B.db.cardOpacity and B.button.mouse==true); run(2); healthy(); assert(#moves==0 and not old:IsShown())
""")
test('The cost of the animation is in the diagnostics',MAGIC+"""
local ms=0; debugprofilestop=function() ms=ms+.5; return ms end; GetFramerate=function() return 180 end; assert(B:CardMagicCostLine()==nil); cards(); run(1); cast(); buffed(); run(2); local line=B:CardMagicCostLine(); assert(line:find('1 plays | 50 fps during, 180 before | drawing code 0.50 ms',1,true),line); assert(table.concat(B:DiagnosticsLines(),' '):find(line,1,true))
""")
test('A timer that fails or a missing frame rate never disturbs the animation',MAGIC+"""
local n=0; debugprofilestop=function() n=n+1; if n%2==1 then return 100 end end; GetFramerate=function() return nil end; cards(); run(1); cast(); buffed(); run(2); assert(not B.cardMagicError and B:CardMagicCostLine()==nil,'nothing measured')
debugprofilestop=function() error('no') end; auras.player={}; refresh(); run(1); cast(); buffed(); run(2); assert(not B.cardMagicError and not B:CardMagicRunning())
local ms=0; debugprofilestop=function() ms=ms+.5; return ms end; auras.player={}; refresh(); run(1); cast(); buffed(); run(2); assert(B:CardMagicCostLine():find('unknown before',1,true))
""")
test('The same buff cast from an action bar on somebody else does not count',PARTY+"""
local c=live.main; run(2); landed(sent(id,'Bob'),id); assert(not c.castAt,'other player'); landed(sent(id,'Alice'),id); assert(c.castAt,'same player')
""")
test('A report is only used once',MAGIC+"""
cards(); run(1); local id=live.main.entry.cast; local guid=sent(id); buffed(); run(.05); landed(guid,id); assert(B:CardMagicRunning()); run(2); landed(guid,id); assert(not live.heard and not B:CardMagicRunning()); auras.player={}; refresh(); run(.5); buffed(); assert(not B:CardMagicRunning(),'old report')
""")
test('Without a report of the start, the click on BuffTap decides',MAGIC+"""
cards(); run(1); local id=live.main.entry.cast; B.button.scripts.PreClick(B.button,'LeftButton',true); assert(live.click and live.click.cast==id); buffed(); run(.05); landed('unknown',id); assert(B:CardMagicRunning()); run(2); landed(nil,id); assert(not B:CardMagicRunning()); healthy()
""")
test('A new cast ends the running animation, using the same card twice does not',MAGIC+"""
cards(); run(1); local id=live.main.entry.cast; local a,b=sent(id),sent(id); landed(a,id); buffed(); run(.2); assert(B:CardMagicRunning()); landed(b,id); assert(B:CardMagicRunning(),'its own second press'); cast(); assert(not B:CardMagicRunning(),'the next one was cast'); assert(live.main.castAt and live.main.alpha==B.db.cardOpacity); healthy()
""")
test('Nothing of the animation is left behind when it ends',MAGIC+"""
cards(); run(1); cast(); buffed(); run(2); assert(live.magic==nil and live.covered==nil and live.ghost==nil); B.db.cardMotion='subtle'; B:SyncCards()
B.db.cardRows=5; B.CollectUpcoming=function() return {{key='noise',scene='Food',title='Noise',icon=1,upcoming=true}} end; refresh(); assert(#moves>0 and B.button.mouse==false,'Fades only waits as before'); run(1); assert(B.button.mouse==true)
""")
test('A slow computer never shows one card and clicks another',MAGIC+"""
cards(); run(1); local old=cast(); buffed(); for _=1,20 do local ghost=B:CardMagicRunning() and old:IsShown(); if B.button.mouse then assert(not ghost or live.main.alpha==B.db.cardOpacity) end; advance(.25); local f=B.cardMagicFrame; if f.scripts.OnUpdate then f.scripts.OnUpdate(f,.25) end; d.scripts.OnUpdate=nil end
assert(not old:IsShown() and not B:CardMagicRunning() and live.main:IsShown()); d.scripts.OnUpdate=nil; B.cardMagicFrame.scripts.OnUpdate=nil; run(.1); refresh(); assert(live.main.alpha==B.db.cardOpacity)
""")
test('Cleaning up finishes whatever fails',MAGIC+"""
cards(); run(1); local old=cast(); buffed(); local r=B.cardMagicFrame.magic; r.reveal=function() error('reveal fault') end; run(.02)
assert(B.cardMagicError:find('reveal fault') and not B:CardMagicRunning() and not old:IsShown() and masked(old)==0,'given back'); assert(live.main.alpha==B.db.cardOpacity,'the next card is visible at once'); B:HideCards(); assert(not old:IsShown()); refresh(); run(1); assert(live.main:IsShown() and live.main.alpha==B.db.cardOpacity and B.button.mouse==true)
""")
test('Cleaning up finishes when handing the card back fails',MAGIC+"""
cards(); run(1); local old=cast(); buffed(); B.cardMagicFrame.magic.ghost.done=function() error('done fault') end; B:StopCardMagic(); assert(B.cardMagicError and not old:IsShown() and live.magic==nil)
""")
for name,limit in (('at once',0),('halfway',5)):
    test('A client that cannot attach masks is asked only once: '+name,MAGIC+"""
local make,left=CreateFrame,"""+str(limit)+"""; CreateFrame=function(...) local f=make(...); local create=f.CreateTexture; f.CreateTexture=function(s,...) local t=create(s,...); local add=t.AddMaskTexture; t.AddMaskTexture=function(...) if left<=0 then error('unsupported') end; left=left-1; return add(...) end; return t end; return f end
cards(); run(1); local after; for i=1,20 do cast(); if i%2==1 then buffed() else auras.player={}; refresh() end; assert(B:CardMagicRunning(),'the light still plays'); run(1.5); healthy(); if i==1 then after=masksMade end end
assert(masksMade==after and after<=7,masksMade); assert(B.cardMagicMaskError); assert(table.concat(B:DiagnosticsLines(),' '):find('Cast animation'))
""")

def pictures():
    code=(ADDON/'CardMagic.lua').read_text(encoding='utf-8'); folder=ADDON/'Media/Cards'
    names=set(re.findall(r'"(Fx[A-Za-z]+)"',code)); assert len(names)>25,len(names)
    names={n for n in names if n not in('FxBurn','FxHalo','FxCore')}|{n+k for n in('FxBurn','FxHalo','FxCore') for k in 'ABCDEF'}
    for n in sorted(names):
        head=(folder/(n+'.tga')).read_bytes(); w,h=struct.unpack('<HH',head[12:16])
        assert head[2]==2 and head[16]==32 and head[17]==0x28 and len(head)==18+w*h*4,n
        assert w&(w-1)==0 and h&(h-1)==0,n
    toc=(ADDON/'BuffTap.toc').read_text(encoding='utf-8'); assert toc.index('CardMagic.lua')<toc.index('\nCards.lua')
pictures(); test('Every picture of the cast animation is there and has the right format','assert(true)')

for origin in ('row','binding','cleanse','no start'):
 test('Nearby casts never animate the same spell on a large card: '+origin,MAGIC+"""
cards(); run(1); local c=live.main; local id=c.entry.cast; local mode='"""+origin+"""'
local n={id=id,key=B.action.key,target='nameplate1',targetGUID=UnitGUID('nameplate1'),nearby=true,source=mode=='cleanse' and 'cleanse' or 'spell'}
B:QuietNearbyTargets(n)
local g=mode=='no start' and 'no-start' or sent(id,'')
assert(not B:CardCastKey(g)); landed(g,id); run(.1)
assert(not c.castAt and live.main==c and not live.heard and not B:CardMagicRunning() and #moves==0)
B.button.scripts.PreClick(B.button,'LeftButton',true); landed(sent(id),id); assert(c.castAt,'real click still counts')
""")

test('Minimal painting fills the inner border on both sizes and survives each dissolve',MAGIC+"""
B.db.cardFrame='minimal'; B.db.cardRowFrame='minimal'; B.db.cardMinimalScenes=true
cards();run(1)
local function check(c)
 assert(c.panelScene and c.panelFade and c.scene.on[c.panelMask] and c.fade.on[c.panelMask],'missing stencil')
 local l,r
 c.scene.SetPoint=function(_,point,_,_,x,y) if point=='TOPLEFT' then l={x,y} else r={x,y} end end
 c.artKey=nil; B:SyncCards()
 assert(l and r and l[1]==-l[2] and math.abs(c.width-r[1]-l[1])<.001 and math.abs(c.height+r[2]-l[1])<.001,'one border on every edge')
 assert(not c.icon.on[c.panelMask] and c.icon.file==c.entry.icon)
end
check(live.main); check(live.rows[1])
local play=B.PlayCardMagic; local kind
B.PlayCardMagic=function(self,o) o.kind=kind; return play(self,o) end
for i=1,5 do
 kind=i; local old=cast(); buffed(); run(.06)
 assert(not B.cardMagicMaskError,tostring(B.cardMagicMaskError))
 run(1.6); healthy(); assert(masked(old)==2 and old.scene.on[old.panelMask])
 auras.player={}; refresh(); run(1)
end
B:CardSetting('cardFrame','forever');refresh();run(1)
assert(not live.main.panelScene and not live.main.panelFade and masked(live.main)==0)
""")

test('Final cast keeps uncut artwork through the sweep and releases every mask',MAGIC+"""
cards(); run(1); cast(); buffed(); run(1.6); local old=cast()
aura('player',467,'Thorns',600,600); refresh(); run(.20); healthy()
assert(not live.main and old:IsShown() and masked(old)>0 and old.alpha>.4,'last card disappeared before the swipe')
run(1.6); assert(not old:IsShown() and masked(old)==0 and not B:CardMagicRunning())
""")

DEMO=MAGIC+"""
cards(); run(1); B:Options(); B.options.selectTab(8); B:SetAppearanceView('cards')
local panel=B.options.cards.preview; local p=panel.cardPreview
local function step(t)
  local fx=p.fx and p.fx.cardMagicFrame
  if fx and fx.scripts.OnUpdate then fx.scripts.OnUpdate(fx,t) end
  if panel.scripts.OnUpdate then panel.scripts.OnUpdate(panel,t) end
end
"""
test('Settings cycle all five effects with class samples and release masks',DEMO+"""
assert(panel:GetWidth()>600 and p.n==2 and p.front.entry.scene:find('Spell-'))
local before=B.cardMagicCost.plays
for i=1,6 do
 local nextTitle=p.rows[1].entry.title
 step(i==1 and 1.81 or 2.21)
 assert(p.sweep,p.fx and p.fx.cardMagicError or 'no demo effect')
 assert(p.fx.cardMagicFrame.magic.kind==(i-1)%5+1 and p.front.entry.title==nextTitle)
 assert(p.waiting[1]:IsShown() and p.old:IsShown() and not B:CardMagicRunning())
 for j=1,14 do step(.1) end
 assert(not p.old:IsShown() and not p.waiting[1]:IsShown() and masked(p.old)==0 and not p.fx.cardMagicError,p.fx.cardMagicError)
end
assert(before==B.cardMagicCost.plays)
""")
test('Closing a playing preview cannot stop a real cast',DEMO+"""
local c=cast(); buffed(); assert(B:CardMagicRunning())
local real=B.cardMagicFrame.magic; step(1.9); assert(p.fx:CardMagicRunning())
panel:Hide(); assert(not panel.scripts.OnUpdate and not p.fx:CardMagicRunning() and not p.old:IsShown())
assert(B:CardMagicRunning() and B.cardMagicFrame.magic==real and c:IsShown())
run(1.5); healthy(); assert(not B:CardMagicRunning())
panel:Show(); assert(panel.scripts.OnUpdate)
""")
test('Preview respects motion switches, small only, no queue and short class lists',DEMO+"""
B:CardSetting('cardMotion','off'); assert(not panel.scripts.OnUpdate)
B:CardSetting('cardMotion','subtle'); step(2); assert(not p.fx and not p.sweep); step(.4)
B.db.optionsReduceMotion=true; B:CardSetting('cardMotion','full'); assert(p.motion=='subtle')
B.db.optionsReduceMotion=false; B:CardSetting('cardLarge',false); step(2); step(1.5)
assert(p.front==p.rows[1] and not p.main:IsShown() and not p.fx)
B:CardSetting('cardRows',0); assert(p.n==1); step(2); step(1.5)
UnitClass=function() return 'Warrior','WARRIOR' end; B:CardSetting('cardLarge',true)
assert(#p.list==1 and p.n==0 and p.list[1].key=='battle-shout'); step(2); assert(p.sweep)
""")
test('Full preview fits both growth directions and follows size below its limit',DEMO+"""
B:CardSetting('cardScale',.6); local small=p.main.s; B:CardSetting('cardScale',.85); assert(p.main.s>small)
for _,align in ipairs({'left','center','right'}) do for _,grow in ipairs({'above','below'}) do
 for _,frame in ipairs({'forever','minimal','class'}) do
 B.db.cardGrow=grow; B.db.cardAlign=align; B.db.cardWidth=1.8; B.db.cardScale=1.8
 B:CardSetting('cardFrame',frame)
 for _,c in ipairs({p.main,p.rows[1],p.rows[2]}) do
 assert(math.abs(c.x)+c.width*c.s/2<=panel:GetWidth()/2 and math.abs(c.y)+c.height*c.s/2<=panel:GetHeight()/2)
 end
 end
end end
""")

test('Every class gets its own real catalog entries and increasing slider sizes',DEMO+"""
for _,token in ipairs({'WARRIOR','ROGUE','PRIEST','MAGE','HUNTER','DRUID','PALADIN','SHAMAN','WARLOCK'}) do
 UnitClass=function() return token,token end; B:UpdateCardOptions()
 local keys={}; for _,b in ipairs(B.Buffs) do if b.class==token then keys[b.key]=true end end
 assert(#p.list>0,token)
 for _,sample in ipairs(p.list) do assert(keys[sample.key] and sample.title and sample.icon,token) end
end
B:CardSetting('cardScale',1.2); local s=p.main.s; B:CardSetting('cardScale',1.8); assert(p.main.s>s)
""")
test('Switching skins mid sweep cancels only the demo and resets row positions',DEMO+"""
step(2); assert(p.sweep and p.old:IsShown())
B:CardSetting('cardFrame','minimal'); assert(p.front.mini and not p.old:IsShown() and not p.fx:CardMagicRunning())
step(2); step(.65); B:CardSetting('cardGrow','above')
assert(not p.old:IsShown() and p.rows[1].y>p.front.y and p.front.alpha==B.db.cardOpacity)
for _,c in ipairs(p.waiting) do assert(not c:IsShown()) end
""")

# Take the expected endpoints from the actual artwork, independently of the renderer.
def art_edges():
    result=[]
    for file in sorted((ADDON/'Media/Cards').glob('*Main.tga')):
        if file.name.startswith('Fx'): continue
        data=file.read_bytes()
        assert data[2]==2 and data[16]==32 and struct.unpack_from('<HH',data,12)==(1024,256)
        alpha=data[21:18+1024*256*4:4]
        right=max(x for x in range(1024) if max(alpha[x::1024])>=100)
        result.append(file.stem[:-4]+'='+str(1023-right))
    assert len(result)==12
    return 'local expected={'+','.join(result)+'}'

EDGE=art_edges()+"""
local function checkEdge(renderer,style,kind)
 local f=renderer.cardMagicFrame; local r=f.magic
 local edge=r.W-(style=='minimal' and r.pad or expected[style]*r.H/256)
 local mask=r.ghost.masked
 local card=r.ghost.card
 assert(math.abs(r.edge-edge)<.01 and r.crest<r.S and r.S<r.T,style)
 observe={}; f.scripts.OnUpdate(f,r.crest/r.rate)
 local hit,detail=false,false
 for texture,x in pairs(observe) do
   if math.abs(x-edge)<.1 and texture.visible and type(texture.tone)=="table" and texture.tone[4]>.35*r.soft then
     local file=texture.file or ''
     if file:find('FxGlint') then hit=true end
     if file:find(({'FxEye','FxFire','FxStreak','FxWave','FxShard'})[kind]) then detail=true end
   end
 end
 observe=nil
 if mask then assert(card.alpha>=r.alpha*.95,style..' faded before impact '..kind) end
 assert(hit,style..' missing final glint '..kind)
 assert(detail,style..' short effect '..kind)
 assert(not renderer.cardMagicError,renderer.cardMagicError)
end
"""
test('Live endpoints reach measured skin edges for every effect at both width limits',MAGIC+EDGE+"""
cards(); run(1); local play=B.PlayCardMagic; local want
B.PlayCardMagic=function(s,o) o.kind=want; return play(s,o) end
for _,style in ipairs(B.CardFrameOrder) do if style~='class' then
 for _,width in ipairs({style=='minimal' and .5 or 1,1.8}) do
  B.db.cardFrame=style; B.db.cardRowFrame='same'; B.db.cardWidth=width; B:NormalizeCards()
  for kind=1,5 do
   want=kind; auras.player={}; refresh(); run(1); cast(); buffed()
   checkEdge(B,style=='minimal' and style or B:CardFrame(nil,'Main')[1],kind)
   assert(B.button.attrs.type1=='spell' and bindings.MOUSEWHEELDOWN)
   run(1.2); healthy(); assert(not B:CardMagicRunning())
  end
 end
end end
""")
test('Settings use the live endpoints on every effect without changing the cycle clock',DEMO+EDGE+"""
B:CardSetting('cardFrame','priest')
for kind=1,5 do
 step(kind==1 and 1.81 or 2.21)
 assert(p.effect==kind and p.fx.cardMagicFrame.magic.T==1.35)
 checkEdge(p.fx,'Priest',kind)
 step(1.4); assert(not p.fx:CardMagicRunning())
end
""")

test('Full GCD sweeps reach the edge and still yield to an early cast',MAGIC+EDGE+"""
cards(); run(1); local cd=C_Spell.GetSpellCooldown
local play=B.PlayCardMagic; local want
B.PlayCardMagic=function(s,o) o.kind=want; return play(s,o) end
B.db.cardFrame='forever'
for kind=1,5 do
 want=kind; C_Spell.GetSpellCooldown=cd; auras.player={}; refresh(); run(1.5)
 C_Spell.GetSpellCooldown=function(id) if id==61304 then return {startTime=GetTime()-.1,duration=1.5} end; return cd(id) end
 cast(); buffed(); local r=B.cardMagicFrame.magic
 assert(math.abs(r.T-1.28)<.03 and r.crest<r.handoff and B.button.attrs.type1=='spell')
 checkEdge(B,'Forever',kind)
 B:RevealCardNow(); assert(not r.ghost and B.button.attrs.type1=='spell')
 run(.6); healthy(); assert(not B:CardMagicRunning())
end
""")
