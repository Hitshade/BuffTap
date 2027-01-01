-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
-- The cast animation of the large card: the card that was just used dissolves and shows the next one,
-- which is already in place underneath. This file only draws. It never touches a button, takes the
-- mouse or decides when a cast is possible, and everything it shows ends before the next cast.
-- 1 Vortex, 2 Wildfire, 3 Comet, 4 Halo, 5 Prism.
local _,B=...
local A=B.API
local sin,cos,abs,floor,min,max,random=math.sin,math.cos,math.abs,math.floor,math.min,math.max,math.random
local TAU=2*math.pi
-- c = color, h = hot color, p = particles {picture, share, size}. rise, sway, spin and g (gravity) move them.
local FLAVOR={
  BuffTap={c={.25,.62,1},h={1,.90,.62},p={{"FxShard",3,15},{"FxGlint",2,20},{"FxMote",5,10}},rise=26,sway=7,spin=1.2,n=34},
  Classic={c={.98,.80,.42},h={1,.97,.88},p={{"FxGlint",2,19},{"FxMote",7,10}},rise=24,sway=6,spin=.4,n=30},
  Forever={c={1,.55,.22},h={1,.90,.70},p={{"FxEmber",3,11},{"FxGlint",1,18},{"FxMote",6,10}},rise=28,sway=7,spin=.5,n=32},
  Warrior={c={1,.36,.12},h={1,.86,.55},p={{"FxEmber",7,12},{"FxGlint",1,18},{"FxMote",3,8}},rise=44,sway=3,spin=0,g=70,n=38,aim=true},
  Paladin={c={1,.74,.26},h={1,.98,.86},p={{"FxGlint",3,24},{"FxFeather",1,19},{"FxMote",7,11}},rise=30,sway=5,spin=.35,n=34},
  Hunter={c={.66,.80,.30},h={1,.94,.70},p={{"FxFeather",4,20},{"FxLeaf",2,16},{"FxMote",5,9}},rise=20,sway=10,spin=1.1,n=30},
  Rogue={c={.55,.88,.20},h={.93,1,.72},p={{"FxMist",5,34},{"FxGlint",1,18},{"FxMote",4,8}},rise=15,sway=9,spin=.8,n=28},
  Priest={c={.62,.78,1},h={1,1,1},p={{"FxFeather",4,21},{"FxGlint",2,21},{"FxMote",6,11}},rise=17,sway=10,spin=.7,n=30},
  Shaman={c={.20,.58,1},h={.88,.97,1},p={{"FxBolt",4,24},{"FxEmber",2,10},{"FxMote",5,10}},rise=30,sway=6,spin=.3,n=34,flicker=true},
  Mage={c={.66,.42,1},h={.96,.88,1},p={{"FxShard",3,15},{"FxGlint",3,21},{"FxMote",6,10}},rise=27,sway=12,spin=1.5,n=36},
  Warlock={c={.42,.95,.16},h={.93,1,.62},p={{"FxFlame",6,23},{"FxEmber",2,10},{"FxMote",4,9}},rise=40,sway=6,spin=.15,n=36},
  Druid={c={1,.60,.20},h={1,.93,.66},p={{"FxLeaf",6,20},{"FxMote",6,10}},rise=20,sway=12,spin=1.6,n=32,alt={.50,.85,.28}},
}
-- The trail: seconds a spot glows, how quickly it fades, how far it is dragged along, drifts up and
-- fans out, the length of one wave and its strength.
local TRAIL={
  {file="FxTrailLong",life=.95,fall=1.5,drag=.16,lift=13,open=.45,len=1.15,a=.85,col="c"},
  {file="FxTrailMid",life=.58,fall=1.3,drag=.30,lift=7,open=.25,len=.90,a=.80,col="c"},
  {file="FxTrailShort",life=.27,fall=1.1,drag=.50,lift=2,open=.10,len=.75,a=.75,col="h"},
}
-- Mix into a private palette once per cast. Keep the skin's particles and the user's Minimal color.
local ACCENTS={{.49,.69,1},{1,.36,.24},{.29,.95,.93},{1,.83,.49},{.73,.57,1}}
local function tint(fl,kind)
  local out={}; for k,v in pairs(fl) do out[k]=v end
  local tone=ACCENTS[kind]; out.c={}; out.h={}
  for i=1,3 do
    out.c[i]=fl.c[i]*.50+tone[i]*.50
    out.h[i]=fl.h[i]*.68+tone[i]*.32
  end
  return out
end
local PRISM_BLUE={.28,.86,1}
local COLUMNS=26
local PAIR={{"A","B"},{"C","D"},{"E","F"}}
-- Pictures that are longer than they are high are turned corner by corner, the square ones as a whole.
local LONG={FxStreak=true,FxArcA=true,FxArcB=true,FxArcC=true}
local ARCS={"FxArcA","FxArcB","FxArcC"}
local BLACK,CHAR={0,0,0},{.03,.015,.01}
-- Shares of the picture sizes in tools/build_card_magic.py.
local ZONE,TALL,MAW=.205,1.6,.184
local SPAN=2/(1-ZONE); local REACH=SPAN*ZONE

local function clamp(v,a,b) return min(b,max(a,v)) end
local function ss(a,b,v) v=clamp((v-a)/(b-a),0,1); return v*v*(3-2*v) end
local function rnd(a,b) return a+random()*(b-a) end
local function media(t,name,wrap) t:SetTexture(B.CardMedia..name..".tga",wrap or "CLAMP","CLAMP","LINEAR") end
local function crisp(t)
  if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) end
  if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
  return t
end

-- The settings sample gets a separate pool, driver, failure state and counters.
-- Share the drawing code and immutable art data, never a running cast.
local function installRenderer(B,parent)
local f,run,broken,noMasks
local pool,columns,rim,masks={},{},nil,nil
-- Every call into the game costs time, so nothing is told twice.
local function lit(t,on) if t.lit~=on then t.lit=on; if on then t:Show() else t:Hide() end end end
local function sized(t,w,h) if t.wide~=w or t.tall~=h then t.wide,t.tall=w,h; t:SetSize(w,h) end end
-- ---------- Pictures ----------
local function newTexture(file,level,mode)
  local t=crisp(f:CreateTexture(nil,level)); media(t,file); t:SetBlendMode(mode or "ADD"); return t
end
-- Draws one picture for this frame. x and y count from the top left corner, rot is clockwise.
local function put(file,x,y,w,h,col,a,rot,frame)
  if a<=.004 or w<=0 or h<=0 then return end
  local key=col==BLACK and "dark" or file; local p=pool[key]; if not p then p={n=0}; pool[key]=p end
  local n=p.n+1; p.n=n; local t=p[n]
  if not t then t=col==BLACK and newTexture(file,"ARTWORK","BLEND") or newTexture(file,"OVERLAY"); p[n]=t end
  sized(t,w,h); t:SetPoint("CENTER",f,"TOPLEFT",x,-y); t:SetVertexColor(col[1],col[2],col[3],min(1,a))
  if frame then if t.cell~=frame then t.cell=frame; local cx,cy=(frame%4)/4,floor(frame/4)/4; t:SetTexCoord(cx,cx+.25,cy,cy+.25) end
  elseif LONG[file] then
    local s,c=sin(-(rot or 0)),cos(-(rot or 0)); local X,Y=w/2,h/2
    -- Corners in the game's order: upper left, lower left, upper right, lower right.
    t:SetVertexOffset(1,-X*c-Y*s+X,-X*s+Y*c-Y); t:SetVertexOffset(2,-X*c+Y*s+X,-X*s-Y*c+Y)
    t:SetVertexOffset(3,X*c-Y*s-X,X*s+Y*c-Y); t:SetVertexOffset(4,X*c+Y*s-X,X*s-Y*c+Y)
  elseif w==h then rot=-(rot or 0); if t.turned~=rot then t.turned=rot; t:SetRotation(rot) end end
  lit(t,true)
end
local function sweepUp(all)
  for _,p in pairs(pool) do for i=(all and 0 or p.n)+1,#p do if not p[i].lit and not all then break end; p[i].lit=nil; p[i]:Hide() end; p.n=0 end
end
local function hideTrail() for _,set in ipairs(columns) do for _,t in pairs(set) do t.lit=nil; t:Hide() end end end

-- ---------- Movement ----------
-- Transparent columns beyond the last painted pixel (alpha >= 100) in
-- the 1024-wide Main art. Stretching the middle leaves this inset fixed.
local inset={BuffTap=37,Classic=33,Druid=17,Forever=4,Hunter=3,Mage=14,Paladin=13,
             Priest=24,Rogue=4,Shaman=7,Warlock=7,Warrior=26}
-- Where the burn is, from just before the card to just behind it.
local function front(r,t) local p=clamp(t/r.S,0,1); return r.W*(-.01+1.09*(.5*p+.5*p*p*(3-2*p))) end
-- The moment it gets to a place.
local function reach(r,x) local a,b=0,r.S; for _=1,14 do local m=(a+b)/2; if front(r,m)<x then a=m else b=m end end; return a end
-- The two burn edges: place, height and heat of each. They move against each other, so the line never holds still.
local function edges(r,t)
  local H,s,k=r.H,r.seed*TAU,clamp(t/r.S,0,1); local x=front(r,t)
  -- Draw the wandering mask edges together as they pass the ornament.
  local Z=r.Z*ss(r.edge,r.edge*.72,x)
  if r.kind==2 then
    x=x-Z*.14
    return x+Z*(.07*sin(t*15+s)+.03*sin(t*37+s*3)),H*(.22-.44*k),.75+.25*sin(t*43+s),x+Z*(.07*sin(t*15+s+3.1)+.03*sin(t*33+s*5)),H*(.06-.30*k),.75+.25*sin(t*51+s*2)
  elseif r.kind==3 then
    x=x-Z*(.16-.20*k); local y=H*.05*sin(t*7+s)
    return x+Z*.05*sin(t*12+s),y,.88+.12*sin(t*39+s),x-Z*.05*sin(t*12+s),-y*.6,.88+.12*sin(t*53+s*2)
  end
  x=x-Z*.16; local o=s+r.dir*t*9; local drift=(.14-.28*k)*r.dir
  return x+Z*(.17*cos(o)+.04*sin(t*27+s*3)),H*(.13*sin(o)+drift),.80+.20*sin(t*41+s),x-Z*(.17*cos(o)+.04*sin(t*31+s*5)),H*(-.13*sin(o)-drift),.80+.20*sin(t*47+s*2)
end
-- The middle of the vortex: place, size and how far it has turned. It opens at the icon and collapses at the crest.
local function eye(r,t)
  local s=r.seed*TAU
  local x=front(r,t); local drift=ss(r.edge,r.edge*.72,x)
  return min(x,r.edge)+r.Z*drift*(-.06+.035*sin(t*8+s)),r.H*(.5+.06*drift*sin(t*10+s*2)),
    (.30+.70*ss(0,min(.16,r.S*.55),t))*(1-.84*ss(r.crest,r.S+.05,t)),s+t*9+5*t*t
end

-- ---------- What one cast throws around ----------
local function scatter(r)
  local W,H,S,T,u,fl=r.W,r.H,r.S,r.T,r.unit,r.flavor
  local stars,parts,more={},{},r.soft<1 and .5 or 1
  r.stars,r.parts,r.arcs,r.flames,r.curls=stars,parts,{},{},{}
  local function count(n) return floor(n*more+.5) end
  if r.kind==1 then
    for i=0,12 do
      local ahead=i%2==0
      r.arcs[#r.arcs+1]={b=.05+(S*.93-.05)*(i+random()*.8)/13,life=rnd(.075,.15),R=ahead and rnd(.85,1.35) or rnd(.60,.85),A=ahead and rnd(-.55,.55) or rnd(.7,5.5),n=floor(rnd(0,60))}
    end
    local n=count(30); for i=0,n-1 do local b=.01+S*.80*(i+random())/n; stars[#stars+1]={b=b,life=min(rnd(.22,.36),T-b),R=rnd(.55,1),A=rnd(0,TAU),w=rnd(20,42)*u,h=rnd(4.5,9)*u} end
    for i=0,3 do
      local x=W*(.14+.68*(i+rnd(.2,.8))/5); local b=max(.02,reach(r,x)-.02)
      r.curls[#r.curls+1]={x=x,b=b,y=H*(i%2==1 and rnd(.30,.44) or rnd(.56,.70)),s=H*rnd(.46,.72),go=rnd(14,34)*u,r=rnd(0,TAU),life=min(rnd(.36,.52),T-b)}
    end
  elseif r.kind==2 then
    local n=count(22); for i=0,n-1 do
      local x=.07*W+(r.edge-.07*W)*(i+random())/n; local b=max(.01,reach(r,x)-rnd(.035,.075)); local large=i%3==0
      r.flames[#r.flames+1]={x=x,y=H*(.24+.60*((i*.618+rnd(0,.2))%1)),b=b,life=min(large and rnd(.20,.28) or rnd(.15,.24),T-b),s=H*(large and rnd(.62,.84) or rnd(.34,.52)),f=floor(rnd(0,16)),fps=rnd(26,36),go=rnd(16,40)*u}
    end
    for _=1,count(30) do
      local x=W*rnd(.05,.92); local b=max(.02,reach(r,x)+rnd(-.04,.03))
      if b<T-.2 then stars[#stars+1]={x=x,y=H*rnd(.20,.80),b=b,life=min(rnd(.30,.75),T-b),s=rnd(2,5)*u,vy=-rnd(30,105)*u,vx=rnd(-14,14)*u,ph=rnd(0,TAU),hot=random()<.6} end
    end
  elseif r.kind==3 then
    local n=count(14); for i=0,n-1 do
      local x=.05*W+(r.edge-.05*W)*(i+random())/n; local b=max(.02,reach(r,x)-rnd(-.02,.03)); local up=random()<.5 and -1 or 1
      stars[#stars+1]={x=x,y=H*(.5+up*rnd(.02,.22)),b=b,life=min(rnd(.28,.50),T-b),v=rnd(330,620)*u,vy=up*rnd(20,85)*u,bend=-up*rnd(20,190)*u,w=rnd(34,70)*u,h=rnd(7,13)*u}
    end
    for _=1,count(34) do
      local x=W*rnd(.06,.92); local b=max(.02,reach(r,x)+rnd(-.02,.05))
      if b<T-.2 then stars[#stars+1]={dot=true,x=x,y=H*(.5+rnd(-.26,.26)),b=b,life=min(rnd(.25,.70),T-b),s=rnd(1.8,4.2)*u,v=rnd(-30,18)*u,ph=rnd(0,TAU),hot=random()<.6} end
    end
  end
  -- The style's own particles break off where the burn passes.
  local sum=0; for _,p in ipairs(fl.p) do sum=sum+p[2] end
  local n=floor(fl.n*(r.soft<1 and .75 or r.kind>=4 and .85 or 1.5)+.5)
  for i=0,n-1 do
    local pick,k=random()*sum,fl.p[#fl.p]; for _,p in ipairs(fl.p) do pick=pick-p[2]; if pick<=0 then k=p; break end end
    local x=W*(.10+.80*(i+random())/n); local at=r.kind==5 and S*rnd(.14,.52) or reach(r,x); local b=at+rnd(-.02,.05)
    if b<=T-.2 then
      local file=k[1]; local mote=file=="FxMote"
      if i%2==0 then
        local early=at+rnd(-.05,.01)
        if early>0 then parts[#parts+1]={file=random()<.35 and "FxEmber" or "FxMote",x=x+rnd(-4,10)*u,y=H*rnd(.16,.84),b=early,life=min(rnd(.10,.26),T-early),s=rnd(4,9)*u,vx=rnd(-150,60)*u,vy=rnd(-150,70)*u,ph=0,w=0,sway=0,r=0,spin=0,a=1,col=fl.h,crackle=true} end
      end
      local turn=0
      if not (fl.aim or mote) then local most=file=="FxGlint" and .2 or (file=="FxFlame" or file=="FxEmber") and .35 or 1.4; turn=rnd(-most,most) end
      parts[#parts+1]={file=file,x=x+rnd(-8,4)*u,y=H*rnd(.20,.80),b=b,life=min(rnd(.5,1),T-b),s=k[3]*u*rnd(.75,1.5)*(random()<.18 and 1.35 or 1),vx=rnd(-9,12)*u,vy=-fl.rise*u*rnd(.45,1.75),
        ph=rnd(0,TAU),w=rnd(3,5.5),sway=fl.sway*u*rnd(.5,1.3),r=turn,spin=fl.spin*rnd(-1.5,1.5),a=rnd(.6,1),col=mote and random()<.4 and fl.h or fl.alt and random()<.4 and fl.alt or fl.c,hot=file~="FxMist" and random()<.55}
    end
  end
  r.at={}; for i=0,COLUMNS do r.at[i]=reach(r,W*(.05+.93*i/COLUMNS)) end
end

-- ---------- One frame ----------
local function drawTrail(r,t,x,fade)
  local W,H=r.W,r.H; local wide=W*.93/COLUMNS
  for n,l in ipairs(TRAIL) do
    local set=columns[n]; if not set then set={}; columns[n]=set end
    local life=min(l.life,r.T-.03); local drag,y,h=l.drag*x,H*.5-l.lift*r.unit*t,H*(1+l.open*t/r.T); local col=r.flavor[l.col]
    local function glow(i)
      local age=t-r.at[i]; if age<=0 or age>=life then return 0 end
      local part=.05+.93*i/COLUMNS
      return l.a*ss(0,.05,age)*(1-age/life)^l.fall*ss(.05,.24,part)*ss(r.edge/W+.06,r.edge/W-.06,part)*fade
    end
    local left=glow(0)
    for i=1,COLUMNS do
      local right=glow(i); local s=set[i]
      if left<=.004 and right<=.004 then if s then lit(s,false) end
      else
        if not s then s=crisp(f:CreateTexture(nil,"BACKGROUND")); media(s,l.file,"REPEAT"); s:SetBlendMode("ADD"); set[i]=s
          if type(CreateColor)=="function" and s.SetGradient then s.from,s.to=CreateColor(1,1,1,0),CreateColor(1,1,1,0); if not s.from.SetRGBA then s.from=nil end end
        end
        local X=W*.05+wide*(i-1); local u=((X-drag)/(W*l.len)+r.seed*l.len)%1
        s:SetTexCoord(u,u+wide/(W*l.len),0,1); 
        -- Height and place drift slowly; a fraction of a pixel cannot be seen in this blur.
        if s.cast~=r or abs(s.high-h)>.2 or abs(s.low-y)>.1 then s.cast,s.high,s.low=r,h,y; s:SetSize(wide,h); s:SetPoint("LEFT",f,"TOPLEFT",X,-y) end
        if s.from then s.from:SetRGBA(col[1],col[2],col[3],left); s.to:SetRGBA(col[1],col[2],col[3],right); s:SetGradient("HORIZONTAL",s.from,s.to)
        else s:SetVertexColor(col[1],col[2],col[3],(left+right)/2) end
        lit(s,true)
      end
      left=right
    end
  end
end
local function falling(r,q,v)
  local p=v/q.life; local cx,cy=eye(r,q.b+v); local R,dir=q.R*(1-p^1.5)*r.H,q.A+3.2*p+4.6*p*p; return cx+R*cos(dir),cy+R*sin(dir)*.86
end
local function drawVortex(r,t,fade)
  local fl,H,soft=r.flavor,r.H,r.soft; local ex,ey,size,turn=eye(r,t)
  for _,q in ipairs(r.curls) do local a=t-q.b; if a>0 and a<q.life then
    local p=a/q.life; local out=1-(1-p)^2; local s=q.s*(.55+.75*out); local al=ss(0,.22,p)*(1-p)^1.1*fade; local rot=q.r+7.5*a-3*a*a
    put("FxArms",q.x+q.go*out,q.y-6*p,s,s,fl.c,.62*al,rot); put("FxArms",q.x+q.go*out,q.y-6*p,s*.72,s*.72,fl.h,.30*al,rot+.9)
  end end
  local m=ss(0,.07,t)*ss(r.S+.07,r.S-.02,t)*soft
  if m>0 then
    local s,hit=H*size,0; for _,q in ipairs(r.arcs) do local a=t-q.b; if a>0 and a<q.life then hit=max(hit,1-a/q.life) end end
    put("FxMote",ex,ey,s*1.05,s*1.05,BLACK,.62*m)
    put("FxArms",ex,ey,s*1.52,s*1.52,fl.c,.92*m,turn); put("FxArms",ex,ey,s*1.14,s*1.14,fl.h,.24*m,turn*1.35+1)
    put("FxEye",ex,ey,s*.98,s*.98,fl.c,(.62+.25*hit)*m,turn*1.9); put("FxEye",ex,ey,s*.60,s*.60,fl.h,(.34+.36*hit)*m,turn*2.6+2)
  end
  -- Lightning jumps to another shape a few times while it lasts.
  for _,q in ipairs(r.arcs) do local a=t-q.b; if a>0 and a<q.life then
    local n=floor(a*34+q.n); local R=q.R*H*(.80+.20*((n*.618)%1)); local dir=q.A+((n*.37)%1-.5)*.28; local al=(1-(a/q.life)^2)*(n%3==1 and .55 or 1)*fade
    local x,y=ex+cos(dir)*(R*.5+H*.10),ey+sin(dir)*(R*.5+H*.10); local file=ARCS[n%3+1]
    put(file,x,y,R,H*.44,fl.c,al,dir); put(file,x,y,R,H*.27,fl.h,al,dir)
  end end
  -- Sparks fall into the middle.
  for _,q in ipairs(r.stars) do local a=t-q.b; if a>0 and a<q.life then
    local x,y=falling(r,q,a); local x0,y0=falling(r,q,max(0,a-.012)); local p=a/q.life; local al=ss(0,.22,p)*ss(1,.82,p)*fade; local dir=math.atan2(y-y0,x-x0)
    put("FxStreak",x,y,q.w*(.6+.6*p),q.h,fl.c,al,dir); put("FxStreak",x,y,q.w*.7,q.h*.55,fl.h,al*.9,dir)
  end end
end
local function drawFire(r,t,x,body,fade)
  local fl,H,Z=r.flavor,r.H,r.Z
  put("FxMote",x-Z*.10,H*.5,Z*.70,H*1.2,fl.c,.30*body)
  for _,q in ipairs(r.flames) do local a=t-q.b; if a>0 and a<q.life then
    local p=a/q.life; local al=ss(0,.18,p)*ss(1,.45,p)*fade; local s=q.s*(.55+.55*ss(0,.35,p))*(1-.45*ss(.5,1,p)); local n=(q.f+floor(a*q.fps))%16; local X=q.x+q.go*p
    put("FxFire",X,q.y-s*.38,s*.95,s*1.15,fl.c,.74*al,nil,n); put("FxFire",X+s*.05,q.y-s*.22,s*.52,s*.62,fl.h,.40*al,nil,(n+5)%16)
  end end
  for _,q in ipairs(r.stars) do local a=t-q.b; if a>0 and a<q.life then
    local p=a/q.life; put("FxMote",q.x+q.vx*a+4*sin(q.ph+a*12),q.y+q.vy*a*(1-.3*p),q.s,q.s*1.5,q.hot and fl.h or fl.c,ss(0,.1,p)*(1-p)*(.55+.45*sin(q.ph+a*30))*fade)
  end end
end
local function drawComet(r,t,x,body,fade)
  local fl,H,Z,W=r.flavor,r.H,r.Z,r.W
  put("FxMote",x-Z*.02,H*.5,Z*.55,H*.95,fl.c,.34*body); put("FxMote",x+Z*.04,H*.5,Z*.24,H*.55,fl.h,.30*body)
  for _,q in ipairs(r.stars) do local a=t-q.b; if a>0 and a<q.life then
    local p=a/q.life
    if q.dot then put("FxMote",q.x+q.v*a,q.y-5*p,q.s,q.s,q.hot and fl.h or fl.c,ss(0,.15,p)*(1-p)*(.4+.6*abs(sin(q.ph+a*13)))*fade)
    else
      local X,Y=q.x+q.v*q.life*(p-.35*p*p),q.y+q.vy*a+.5*q.bend*a*a; local dir=math.atan2(q.vy+q.bend*a,q.v*(1-.7*p)); local al=ss(0,.15,p)*(1-p)^.8*fade*ss(1.04,.92,X/W); local w=q.w*(.5+.5*ss(0,.3,p))*(1-.35*p)
      put("FxStreak",X,Y,w,q.h,fl.c,al,dir); put("FxStreak",X,Y,w*.8,q.h*.55,fl.h,al*.9,dir)
    end
  end end
end
local FLICKER={1,.25,.9,.1,.7,.3}
local function drawParts(r,t,fade)
  local fl=r.flavor
  for _,q in ipairs(r.parts) do local a=t-q.b; if a>0 and a<q.life then
    local p=a/q.life; local slow=1-(1-p)^1.7; local pull=fl.g and fl.g*r.unit or 0
    local x,y=q.x+q.vx*q.life*slow+sin(q.ph+a*q.w)*q.sway*p,q.y+q.vy*q.life*slow*1.25+pull*a*a*.5
    local al=q.a*ss(0,.12,p)*(1-p)^.85*1.35; local s=q.s*(.55+.6*ss(0,.25,p))*(1-.35*p); local rot=q.r+q.spin*a
    if fl.flicker and q.file=="FxBolt" then local n=floor(a*16); al=al*FLICKER[(n+floor(q.ph*9))%6+1]; rot=q.r+n*1.7 end
    if q.crackle then rot=math.atan2(q.vx,-q.vy) elseif fl.aim and q.file=="FxEmber" then rot=math.atan2(q.vx,-(q.vy*1.2+pull*a)) end
    if q.file=="FxGlint" then al=al*(.55+.45*sin(q.ph+a*14)) end
    al=clamp(al,0,1)*fade; put(q.file,x,y,s,s,q.col,al,rot); if q.hot then put("FxMote",x,y,s*.34,s*.34,fl.h,al*.9) end
  end end
end
local function burnAt(r,m,x,y) sized(m,r.W*SPAN,r.H*TALL); m:SetPoint("CENTER",f,"TOPLEFT",x,-(r.H/2+y)) end
local function rimAt(r,t,x,y,col,a) sized(t,r.Z*1.5,r.H*TALL); t:SetPoint("CENTER",f,"TOPLEFT",x,-(r.H/2+y)); t:SetVertexColor(col[1],col[2],col[3],a); t:SetShown(a>.004) end
local function draw(r,t)
  local fl,W,H,Z,soft=r.flavor,r.W,r.H,r.Z,r.soft; local x=front(r,t); local last=ss(r.T,r.T-.22,t); local fade=last*soft
  -- The icon catches the light first.
  if t<.26 then
    local p,at=t/.26,r.iconX; put("FxMote",at,H/2,H*(1+1.5*p),H*(1+1.5*p),fl.c,.85*(1-p)^1.4*ss(0,.03,t)*(soft<1 and .6 or 1)); put("FxGlint",at,H/2,H*(.7+.7*p),H*(.7+.7*p),fl.h,.75*(1-p)^2*(soft<1 and .6 or 1),p*.3)
  end
  -- A short catch of light as the incoming icon lands, on the same clock.
  if t>.105 and t<.26 then
    local u=(t-.105)/.155
    put("FxGlint",r.iconX,H*.5,H*.67,H*.67,fl.h,sin(math.pi*u)*.86*soft,u*.65)
  end
  local ax,ay,ah,bx,by,bh
  if r.kind>=4 then
    local p=ss(0,r.S,t)
    local a=ss(0,min(.06,r.S*.3),t)*ss(r.S+.05,r.crest,t)*fade
    local g=r.ghost; local m=g and g.masked
    if r.kind==4 then
      -- Wave and iris share a radius. Only the leaving card is masked.
      local diameter=max(1,2.5*max(r.iconX,r.edge-r.iconX,H*.6)*p)
      for j=1,2 do
        local size=diameter*(j==1 and 1 or .81)
        if m then
          local mask=j==1 and m.a or m.b
          sized(mask,size,size); mask:SetPoint("CENTER",f,"TOPLEFT",r.iconX,-H*.5)
        end
        if rim and not noMasks then
          local wave=j==1 and rim.haloA or rim.haloB
          local color=j==1 and fl.h or fl.c
          sized(wave,size,size); wave:SetPoint("CENTER",f,"TOPLEFT",r.iconX,-H*.5)
          wave:SetVertexColor(color[1],color[2],color[3],a*(j==1 and 1 or .62)); wave:SetShown(a>.004)
        end
      end
      -- A travelling solar corona. Sparks orbit the leading edge and
      -- sweep back together at the crest; keep the centre readable.
      local cx=r.iconX+(r.edge-r.iconX)*ss(0,r.crest,t)
      local size=H*(.52+.55*sin(math.pi*p))
      put("FxWave",cx,H*.5,size,size,fl.c,a)
      put("FxWave",cx,H*.5,size*.78,size*.78,fl.h,.94*a)
      put("FxMote",cx,H*.5,size*1.25,size*1.25,fl.c,.62*a)
      for j=1,8 do
        local angle=j*TAU/8+r.dir*p*4.4
        local x,y=cx+cos(angle)*size*.4,H*.5+sin(angle)*size*.4
        local s=H*(j%2==0 and .36 or .17)
        put("FxGlint",x,y,s,s,fl.h,a,angle)
      end
      for j=-1,1,2 do
        local y=H*(.5+j*.36*sin(math.pi*p))
        put("FxStreak",cx-H*.43,y,H*1.5,H*.13,fl.c,.96*a,0)
        put("FxGlint",cx,y,H*.57,H*.57,fl.h,a,j*p)
      end
      if not rim or noMasks then
        local s=H*(.35+.98*p)
        put("FxWave",r.iconX,H*.5,s,s,fl.h,a)
      end
    else
      -- Alternate panes open from opposite edges. Compensate for their slope as the masks move.
      if m then
        for j=1,2 do
          local mask=j==1 and m.a or m.b
          local dy=(j==1 and 1 or -1)*(p-.5)*H*1.28
          sized(mask,W*1.1,H*3); mask:SetPoint("CENTER",f,"TOPLEFT",W*.5-.044*W*dy/H,-H*.5-dy)
        end
      end
      -- Split a beam into alternating violet and cyan facets, then
      -- throw shards outward from each seam in a staggered wave.
      local split=r.custom and fl.c or PRISM_BLUE
      put("FxStreak",W*.5,H*.5,W*.94,H*.18,fl.h,a*.86,0)
      -- Keep the first eight seams aligned with the pane masks. The
      -- closing facet breaks at the visible edge, even on wide skins.
      for j=1,9 do
        local tip=j==9
        local q=tip and ss(.52*r.crest,1.48*r.crest,t) or ss(.016+.042*j,.64+.044*j,p)
        local sign=j%2==0 and 1 or -1
        local col=sign==1 and fl.c or split
        local y=H*(.5+sign*.56*q)
        local xx=tip and r.edge or W*(.005+.11*j)-.044*W*(y/H-.5)
        local strength=sin(math.pi*q)*a*(tip and 1.3 or 1)
        local angle=-math.atan2(H,.044*W)
        put("FxStreak",xx,y,H*1.32,H*.26,col,strength,angle)
        put("FxStreak",xx,y,H*1.12,H*.066,fl.h,strength,angle)
        local shard=H*(tip and .86 or .62)
        put("FxShard",xx,y,shard,shard,col,strength,sign*q*2)
        put("FxGlint",xx,y,H*.51,H*.51,fl.h,strength,sign*q)
        put("FxShard",xx+sign*H*.22*q,H-y,H*.33,H*.33,fl.h,strength*.87,-sign*q*3)
      end
    end
  else
    -- The trail is a slow blur and most of the work, so it is redrawn sixty times a second at most.
    if not r.trailAt or t-r.trailAt>=.0155 then r.trailAt=t; drawTrail(r,t,x,fade) end
    ax,ay,ah,bx,by,bh=edges(r,t)
    if rim and not noMasks then
      local e=ss(0,.08,t)*ss(r.S+.05,r.S-.06,t)*(soft<1 and .7 or 1)*(r.kind==1 and .38 or 1)
      burnAt(r,masks.a,ax,ay); burnAt(r,masks.b,bx,by)
      rimAt(r,rim.haloA,ax,ay,fl.c,.62*e*ah); rimAt(r,rim.haloB,bx,by,fl.c,.62*e*bh); rimAt(r,rim.coreA,ax,ay,fl.h,e*(.75+.25*ah)); rimAt(r,rim.coreB,bx,by,fl.h,e*(.75+.25*bh))
    end
    local body=ss(0,min(.14,r.S*.5),t)*ss(r.S+.06,r.crest,t)*ss(.05,.18,x/W)*soft
    x=min(x,r.edge)
    if r.kind==1 then drawVortex(r,t,fade) elseif r.kind==2 then drawFire(r,t,x,body,fade) else drawComet(r,t,x,body,fade) end
  end
  -- The far end answers when the burn gets there.
  local c=t-r.crest
  local tail=min(.36,r.T-r.crest)
  if c>-.06 and c<tail then
    local p=clamp(c/tail,0,1)
    local a=ss(-.06,0,c)*ss(1,0,p)*fade
    -- Carry the spell's own shape through the impact, before the glint settles.
    if r.kind==2 then
      local size=H*(.85+.26*p)
      put("FxFire",r.edge,H*(.48-.32*p),size*.82,size,fl.c,.95*a,nil,floor(p*15))
    elseif r.kind==3 then
      put("FxStreak",r.edge,H*.5,H*(1.6-.9*p),H*.22,fl.h,.9*a,0)
    end
    put("FxMote",r.edge,H*.5,H*(1.1+.7*p),H*(1.1+.7*p),fl.c,.76*a)
    put("FxGlint",r.edge,H*.5,H*(.86+.6*p),H*(.86+.6*p),fl.h,a,.65*p)
  end
  drawParts(r,t,last)
  -- The leaving card itself.
  local g=r.ghost
  if g then
    -- Keep the uncut side painted until the moving masks reach it.
    -- Fade the last edge under the trail. Text still retires promptly.
    local opacity=g.masked and 1-ss(r.crest,r.S+.035,t) or 1-ss(.036,math.max(.16,r.S),t)
    g.card:SetAlpha(r.alpha*opacity)
    g.words(clamp(1-t/math.max(.16,r.readable*.38),0,1)); g.light(.8*(t<.05 and t/.05 or max(0,1-(t-.05)/.30)))
    local m=g.masked
    if m and r.kind<4 then
      burnAt(r,m.a,ax,ay); burnAt(r,m.b,bx,by)
      if r.kind==1 then
        local ex,ey,_,turn=eye(r,t); local s=max(1.62*H/MAW,2.2*W); sized(m.maw,s,s); m.maw:SetPoint("CENTER",f,"TOPLEFT",ex-W*.25*(1-ss(0,.10,t)),-ey); m.maw:SetRotation(-turn)
      elseif r.kind==2 then local a=.92*ss(.02,.12,t); rimAt(r,m.charA,ax,ay,CHAR,a); rimAt(r,m.charB,bx,by,CHAR,a) end
    end
  end
end

-- ---------- Masks ----------
local function newMask(owner,file) local m=owner:CreateMaskTexture(); media(m,file); return m end
local function onBody(r,m) m:SetPoint("TOPLEFT",f,"TOPLEFT",r.pad,-r.H*.133); m:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-r.pad,r.H*.133) end
-- Masks belong to the frame whose pictures they cut, so every large card has its own set.
local function maskCard(r,o)
  local c=o.card; local m=c.magicMasks
  if not m then
    m={}; c.magicMasks=m -- Known from the start, so a half made set can be cleaned up.
    m.a=newMask(c,"FxBurnA"); m.b=newMask(c,"FxBurnB"); m.maw=newMask(c,"FxMaw"); m.soft=newMask(c,"FxSoft")
    m.charA,m.charB=crisp(c:CreateTexture(nil,"ARTWORK",nil,6)),crisp(c:CreateTexture(nil,"ARTWORK",nil,7)); m.charA:Hide(); m.charB:Hide()
    for _,t in ipairs({m.charA,m.charB}) do t:AddMaskTexture(m.a); t:AddMaskTexture(m.b); t:AddMaskTexture(m.soft) end
  end
  if r.kind==4 then media(m.a,"FxIris"); media(m.b,"FxIris")
  elseif r.kind==5 then media(m.a,"FxPaneUp"); media(m.b,"FxPaneDown")
  else local pair=PAIR[r.kind]; media(m.a,"FxBurn"..pair[1]); media(m.b,"FxBurn"..pair[2]) end
  onBody(r,m.soft)
  if r.kind==2 then media(m.charA,"FxCharC"); media(m.charB,"FxCharD") end
  m.on={}; m.withMaw=r.kind==1 and {} or nil; r.ghost.masked=m
  for _,t in ipairs(o.textures) do
    m.on[#m.on+1]=t; t:AddMaskTexture(m.a); t:AddMaskTexture(m.b)
    -- Reserve the third slot for the rounded Minimal stencil when present.
    if r.kind==1 and not (c.panelScene and (t==c.scene or t==c.fade)) then m.withMaw[t]=true; t:AddMaskTexture(m.maw) end
  end
end
-- False when a mask could not be taken off again.
local function unmask(m)
  local clean=true
  if m.charA then pcall(m.charA.Hide,m.charA) end; if m.charB then pcall(m.charB.Hide,m.charB) end
  for _,t in ipairs(m.on or {}) do
    if not pcall(t.RemoveMaskTexture,t,m.a) then clean=false end
    if not pcall(t.RemoveMaskTexture,t,m.b) then clean=false end
    if m.withMaw and m.withMaw[t] and not pcall(t.RemoveMaskTexture,t,m.maw) then clean=false end
  end
  m.on=nil; m.withMaw=nil; return clean
end
local function prepareRim(r)
  if not masks then
    local set={a=newMask(f,"FxBurnA"),b=newMask(f,"FxBurnB"),soft=newMask(f,"FxSoft")}
    local four={}; for _,k in ipairs({"haloA","haloB","coreA","coreB"}) do local t=crisp(f:CreateTexture(nil,"BORDER")); t:SetBlendMode("ADD"); t:Hide(); t:AddMaskTexture(set.soft); four[k]=t end
    -- Each bright line only shows where the other edge has not burned yet.
    four.coreA:AddMaskTexture(set.b); four.coreB:AddMaskTexture(set.a); masks,rim=set,four
  end
  if r.kind>=4 then
    onBody(r,masks.soft)
    if r.kind==4 then media(rim.haloA,"FxWave"); media(rim.haloB,"FxWave") end
    return
  end
  local pair=PAIR[r.kind]; media(masks.a,"FxBurn"..pair[1]); media(masks.b,"FxBurn"..pair[2]); onBody(r,masks.soft)
  media(rim.haloA,"FxHalo"..pair[1]); media(rim.haloB,"FxHalo"..pair[2]); media(rim.coreA,"FxCore"..pair[1]); media(rim.coreB,"FxCore"..pair[2])
end

-- ---------- Start and stop ----------
-- Cleaning up must always finish, whatever fails on the way. The first error is kept and nothing plays after it.
local function try(fn,...)
  local ok,err=pcall(fn,...); if not ok then broken=true; B.cardMagicError=B.cardMagicError or tostring(err) end
  return ok
end
local function letGo(r)
  local g=r.ghost; if not g then return end; r.ghost=nil
  -- A card that keeps a mask would come back with a hole in it, so it is never used again.
  if g.masked and not unmask(g.masked) then g.card.spoiled=true; noMasks=true end
  if not try(g.done) then pcall(g.card.Hide,g.card) end
end
local function clear()
  if not f then return end
  try(f.SetScript,f,"OnUpdate",nil); try(f.Hide,f); try(sweepUp,true); try(hideTrail)
  if rim then for _,t in pairs(rim) do try(t.Hide,t) end end
end
-- Ends the animation at once. The card it was playing on is handed back and the next one is fully shown.
function B:StopCardMagic()
  local r=run; if not r then return end; run=nil
  clear(); try(r.reveal,1); letGo(r); if r.ended then try(r.ended) end
end
-- An early request can still fail on the GCD. Retire only the opaque
-- card, leaving the previous cast's lights on their original clock.
function B:RevealCardNow()
  local r=run; if not r or r.uncovered then return end
  r.uncovered=true; letGo(r); try(r.reveal,1)
end
-- What the animation costs, for the diagnostics.
B.cardMagicCost={plays=0,frames=0,ms=0,most=0,time=0,before=0,known=0}
local function stamp() local ms=A.Call(debugprofilestop); return A.Number(ms) and ms or nil end
function B:CardMagicCostLine()
  local c=self.cardMagicCost; if c.frames==0 or c.time<=0 then return end
  return ("Cast animation: %d plays | %.0f fps during, %s before | drawing code %.2f ms per frame, %.2f ms at most"):format(c.plays,c.frames/c.time,c.known>0 and ("%.0f"):format(c.before/c.known) or "unknown",c.ms/c.frames,c.most)
end
local function tick(_,dt)
  local r=run; if not r then return end
  r.t=r.t+(A.Number(dt) and dt or 0)*r.rate; local t=r.t
  if t>=r.T then B:StopCardMagic(); return end
  local clock=stamp()
  local ok,err=pcall(function() if not r.uncovered then r.reveal(ss(0,r.readable,t)) end; if t>r.S+.05 then letGo(r) end; draw(r,t); sweepUp() end)
  local cost,after=B.cardMagicCost,clock and stamp()
  if after and after>=clock and A.Number(dt) and dt>0 then
    local ms=after-clock; cost.frames=cost.frames+1; cost.ms=cost.ms+ms; cost.most=max(cost.most,ms); cost.time=cost.time+dt
  end
  -- A client that cannot draw this goes back to the plain fade for good.
  if not ok then broken=true; B.cardMagicError=B.cardMagicError or tostring(err); B:StopCardMagic() end
end
-- All five come up equally often, and never the same one twice in a row.
local bag,lastKind={},0
local function nextKind()
  if #bag==0 then
    bag={1,2,3,4,5}; for i=#bag,2,-1 do local j=random(i); bag[i],bag[j]=bag[j],bag[i] end
    if bag[#bag]==lastKind then bag[1],bag[#bag]=bag[#bag],bag[1] end
  end
  lastKind=table.remove(bag); return lastKind
end
local function window()
  if not f then f=CreateFrame("Frame",nil,parent or UIParent); f:Hide(); f:EnableMouse(false); f:SetFrameLevel(parent and (parent:GetFrameLevel() or 0)+8 or 60); B.cardMagicFrame=f end
  return f
end
-- Seconds the animation may take: over just before the next cast is possible. left = what remains of the
-- global cooldown, nil when it is not known.
function B:CardMagicTime(left)
  if not left then return .95 end
  if left<=.05 then return .6 end
  return clamp(left-.12,.45,1.4)
end
-- o: card, textures, x, y, scale, alpha, strata, width and height of the painted frame, style, accent for a
-- quiet version, iconX, pad (clear space beside the frame), time, and the callbacks words, light, reveal and done.
function B:PlayCardMagic(o)
  local chained=run~=nil; self:StopCardMagic(); if broken then return false end
  -- Right after another one the frame rate says nothing about before, so only the first of a row is taken.
  local fps=not chained and A.Call(GetFramerate) or nil; local cost=self.cardMagicCost
  local r
  local ok,err=pcall(function()
    window(); local W,H=o.width,o.height; local quiet=o.accent
    local flavor=quiet and {c=quiet,h={(quiet[1]+2)/3,(quiet[2]+2)/3,(quiet[3]+2)/3},p={{"FxGlint",1,14},{"FxMote",6,8}},rise=20,sway=6,spin=.3,n=24} or FLAVOR[o.style] or FLAVOR.BuffTap
    r={W=W,H=H,Z=W*REACH,unit=H/94.5,T=o.time,rate=o.rate or 1,S=clamp(o.time*.52,.30,.68),t=0,kind=o.kind or nextKind(),seed=random(),dir=random()<.5 and 1 or -1,soft=quiet and .5 or 1,flavor=flavor,alpha=o.alpha,iconX=o.iconX,pad=o.pad,reveal=o.reveal,ended=o.ended}
    -- Leave room for the feathered edge to clear before the new card lands.
    r.handoff=o.handoff or .18
    -- Leave the trail running while the next card becomes readable and clickable.
    r.readable=math.min(r.handoff,.30*r.rate)
    if o.handoff then r.S=math.min(o.handoff-.04,o.time*.70) end
    r.custom=quiet
    if not quiet then r.flavor=tint(flavor,r.kind) end
    r.edge=W-(quiet and o.pad or (inset[o.style] or 0)*H/256)
    r.crest=reach(r,r.edge)
    scatter(r)
    if not parent then f:SetFrameStrata(o.strata) end
    f:SetScale(o.scale); f:SetSize(W,H); f:ClearAllPoints(); f:SetPoint("CENTER",parent or UIParent,"CENTER",o.x/o.scale,o.y/o.scale); f:SetAlpha(o.alpha)
    r.ghost={card=o.card,words=o.words,light=o.light,done=o.done}
    -- Without masks the card fades with the sweep and the light still passes over it.
    -- Pictures cannot be deleted, so a client that fails once is not asked again.
    if not noMasks and type(f.CreateMaskTexture)=="function" then
      local fine,why=pcall(prepareRim,r); if fine then fine,why=pcall(maskCard,r,o) end
      if not fine then
        noMasks=true; self.cardMagicMaskError=tostring(why)
        if rim then for _,t in pairs(rim) do t:Hide() end end; masks,rim=nil,nil
        local m=o.card.magicMasks; if m and not unmask(m) then o.card.spoiled=true end; o.card.magicMasks=nil; r.ghost.masked=nil
      end
    end
    run=r; f.magic=r; draw(r,0); sweepUp(); r.reveal(0)
    f:SetScript("OnUpdate",tick); f:Show()
  end)
  if not ok then
    broken=true; self.cardMagicError=self.cardMagicError or tostring(err); run=nil; clear()
    local g=r and r.ghost; if g and g.masked and not unmask(g.masked) then g.card.spoiled=true end
    return false
  end
  cost.plays=cost.plays+1; if A.Number(fps) and fps>0 then cost.known=cost.known+1; cost.before=cost.before+fps end
  return true
end
function B:CardMagicRunning() return run~=nil end
-- Loads the pictures ahead of the first cast, so it does not start with missing ones.
local warmed={}
function B:WarmCardMagic(style)
  if broken or warmed[style] then return end; warmed[style]=true
  local ok=pcall(function()
    window(); local names={"FxIris","FxWave","FxPaneUp","FxPaneDown","FxShard","FxMote","FxGlint","FxEmber","FxStreak","FxFire","FxArms","FxEye","FxArcA","FxArcB","FxArcC","FxTrailLong","FxTrailMid","FxTrailShort","FxMaw","FxSoft","FxCharC","FxCharD"}
    for _,k in ipairs({"A","B","C","D","E","F"}) do for _,n in ipairs({"FxBurn","FxHalo","FxCore"}) do names[#names+1]=n..k end end
    for _,p in ipairs(FLAVOR[style] and FLAVOR[style].p or {}) do names[#names+1]=p[1] end
    f.warm=f.warm or {}; for _,n in ipairs(names) do if not f.warm[n] then local t=f:CreateTexture(nil,"BACKGROUND"); t:Hide(); media(t,n,n:find("Trail") and "REPEAT" or nil); f.warm[n]=t end end
  end)
  if not ok then warmed[style]=nil end
end
end

installRenderer(B)
function B:NewCardPreviewRenderer(parent)
  local renderer={}
  installRenderer(renderer,parent)
  return renderer
end
