-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
-- The Cards reminder style. Cards only draw. The existing buttons keep every click, key binding,
-- check and combat rule: outside combat they are laid under the cards and made invisible.
-- Card art is made of plain frames on UIParent, never a parent, child or anchor of a protected frame.
local _,B=...
local A,T=B.API,B.OptionsTheme
-- Measurements of the style being drawn: painted cards share one set, Minimal has its own.
-- Large and small cards can use different styles, so every lookup says which kind of card it is for.
local KIND=setmetatable({},{__index=function(_,kind) return (B:CardFrame(nil,kind).kinds or B.CardKinds)[kind] end})
local function mini(kind) return B:CardIsMinimal(kind) end
local OUTLINES={none="",outline="OUTLINE",thick="THICKOUTLINE"}
local GOLD,PALE={1,.85,.38},{.94,.93,.88}
local WHITE="Interface\\Buttons\\WHITE8X8"
-- The first card is large, unless the player wants small cards only. Style samples always show both.
local function big() return B.cardFrameOverride~=nil or B.db.cardLarge~=false end
local function lead() return big() and "Main" or "Row" end
-- Perceived brightness, and the contrast between two of them, as in the web accessibility guidelines.
local function linear(v) return v<=.04045 and v/12.92 or ((v+.055)/1.055)^2.4 end
local function lightness(r,g,b) return .2126*linear(r)+.7152*linear(g)+.0722*linear(b) end
-- Black and white are equally readable at .179. Above it words are dark, below it they are light.
local MIDDLE=.179
-- The color itself where it stands out enough, otherwise pushed towards black or white until it does.
local function readable(r,g,b,want,back)
  local to=back>MIDDLE and 0 or 1
  for i=0,10 do
    local x,y,z=r+(to-r)*i/10,g+(to-g)*i/10,b+(to-b)*i/10; local l=lightness(x,y,z)
    if i==10 or (math.max(l,back)+.05)/(math.min(l,back)+.05)>=want then return x,y,z end
  end
end
-- For anything drawn on a Minimal card. Without a chosen background the settings window colors apply as they are.
local function onCard(kind,r,g,b,want) local x,y,z=B:CardColor(kind); if not x or not mini(kind) then return r,g,b end; return readable(r,g,b,want,lightness(x,y,z)) end
local function light(kind) local r,g,b=B:CardColor(kind); return r~=nil and lightness(r,g,b)>MIDDLE end
-- A matched border is soft where that is enough to see it, and firmer where the background needs it.
local function matchedEdge(kind)
  local r,g,b=B:CardAccent(kind); r,g,b=onCard(kind,r,g,b,3); local x,y,z=B:CardColor(kind); local back=lightness(x,y,z)
  for i=11,20 do
    local a=i/20; local l=lightness(x+(r-x)*a,y+(g-y)*a,z+(b-z)*a)
    if i==20 or (math.max(l,back)+.05)/(math.min(l,back)+.05)>=3.05 then return r,g,b,a end
  end
end
local function edge(kind) if B:CardTint(kind) then return matchedEdge(kind) end; if light(kind) then return 0,0,0,.35 end; return 1,1,1,.16 end

-- ---------- Drawing ----------
local function smooth(t)
  if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) end
  if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
  return t
end
local function load(t,name) t:SetTexture(B.CardMedia..name..".tga","CLAMP","CLAMP","LINEAR") end
local function extraOf(kind)
  local k=KIND[kind]; return (k.b-k.a)*(math.max(mini(kind) and .5 or 1,B.db.cardWidth)+(kind=="Row" and B.CardRowExtraStretch or 0)-1)
end
local function bodySize(kind) local k=KIND[kind]; return (k.bodyW+extraOf(kind))*k.unit,k.bodyH*k.unit end
-- Physical pixels drawn per texture pixel: small cards use the half-size art, which stays sharper.
local function density(kind,scale)
  local h; if type(GetPhysicalScreenSize)=="function" then h=select(2,GetPhysicalScreenSize()) end
  return (UIParent:GetEffectiveScale() or 1)*scale*KIND[kind].unit*(A.Number(h) and h or 1080)/768
end
-- Fixed ends, stretched middle. Used for the art, its shadow and its highlight.
local function newSlice(c,layer,sub,blend)
  local r={}; for i=1,3 do r[i]=smooth(c:CreateTexture(nil,layer,nil,sub)); if blend then r[i]:SetBlendMode(blend) end end
  return r
end
local function slice(c,r,name)
  local k,u=KIND[c.kind],KIND[c.kind].unit; local cut={0,k.a,k.b,k.w}
  for i=1,3 do load(r[i],name); r[i]:SetTexCoord(cut[i]/k.w,cut[i+1]/k.w,0,1); r[i]:ClearAllPoints() end
  r[1]:SetPoint("TOPLEFT",c); r[1]:SetPoint("BOTTOMLEFT",c); r[1]:SetWidth(k.a*u)
  r[3]:SetPoint("TOPRIGHT",c); r[3]:SetPoint("BOTTOMRIGHT",c); r[3]:SetWidth((k.w-k.b)*u)
  r[2]:SetPoint("TOPLEFT",r[1],"TOPRIGHT"); r[2]:SetPoint("BOTTOMRIGHT",r[3],"BOTTOMLEFT")
end
local function words(c,a) c.title:SetAlpha(a); c.sub:SetAlpha(a); c.count:SetAlpha(a) end
local function flash(c,a)
  if c.mini then
    if a>0 then local r,g,b=B:CardAccent(c.kind); local tint=B:CardTint(c.kind); r,g,b=onCard(c.kind,r,g,b,tint and 6 or 3)
      -- A matched card already has a border in its accent, so its highlight goes further and never starts weaker.
      local least=tint and select(4,matchedEdge(c.kind)) or .16
      -- On a chosen background the hover outline is solid, or the color below would thin its contrast.
      c.box:SetBorder(r,g,b,math.max(least,math.min(1,a*(B:CardColor(c.kind) and 2.3 or 1.6)))) else c.box:SetBorder(edge(c.kind)) end
    return
  end
  for i=1,3 do c.glow[i]:SetAlpha(a); c.shine[i]:SetAlpha(a*.55) end
end
local function newCard(kind,parent)
  local c=CreateFrame("Frame",nil,parent or UIParent); c.kind=kind; c:EnableMouse(false); c:Hide()
  -- The large card always slides over a small one, never under it.
  if not parent then c:SetFrameLevel(kind=="Main" and 20 or 10) end
  c.shadow=newSlice(c,"BACKGROUND",-8)
  -- The highlight follows the painted outline, so nothing crosses the crest.
  c.glow=newSlice(c,"BACKGROUND",-7,"ADD")
  c.scene=smooth(c:CreateTexture(nil,"BACKGROUND",nil,0)); c.fade=smooth(c:CreateTexture(nil,"BACKGROUND",nil,1)); c.fade:SetAllPoints(c.scene)
  c.icon=smooth(c:CreateTexture(nil,"BORDER"))
  c.art=newSlice(c,"ARTWORK",0); c.shine=newSlice(c,"ARTWORK",1,"ADD")
  c.title=c:CreateFontString(nil,"OVERLAY"); c.title:SetJustifyH("LEFT"); c.title:SetWordWrap(false)
  c.sub=c:CreateFontString(nil,"OVERLAY"); c.sub:SetJustifyH("LEFT"); c.sub:SetWordWrap(false)
  c.count=c:CreateFontString(nil,"OVERLAY"); c.count:SetJustifyH("RIGHT"); c.count:SetWordWrap(false)
  flash(c,0); return c
end
-- The game refuses text on a font string without a font, so every write sets the font first.
local function fontPath(kind) if B.db.cardFont=="default" and mini(kind) then return B:OptionsFontPath() end; return B:FontPathForKey(B.db.cardFont) end
-- A sample of Minimal beside other styles is shown the way choosing it would look.
-- Beside painted cards, Minimal ones leave the normal outline to them. A thick one is meant for all.
local function outline(kind)
  if B.cardFrameOverride=="minimal" then return "" end
  if B.db.cardOutline=="outline" and mini(kind) and mini("Main")~=mini("Row") then return "" end
  return OUTLINES[B.db.cardOutline] or "OUTLINE"
end
-- A font the game refuses is replaced for five seconds and then tried again. The replacement has its own
-- key, so its sizes are never mistaken for the real font's and the words are redrawn when the font arrives.
local refused={}
local function waiting(path) local at=refused[path]; if at and GetTime()<at then return true end; refused[path]=nil; return false end
local function fontKey(kind) local path=tostring(fontPath(kind)); return waiting(path) and path.."!" or path end
local function setFont(kind,fs,size,flags)
  local path=fontPath(kind); flags=flags or outline(kind); local known=waiting(tostring(path))
  if not known then
    if fs:SetFont(path,size,flags)~=false then return true end
    refused[tostring(path)]=GetTime()+5
  end
  if fs:SetFont(STANDARD_TEXT_FONT,size,flags)==false then fs:SetFontObject(GameFontNormal) end
  return known
end
local function widthOf(fs)
  local w=(fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth()) or fs:GetStringWidth()
  return A.Number(w) and w or 0
end
-- Text is measured on a hidden line at the card's own scale, never on a visible card.
local ruler
local function scratch(scale)
  if not ruler then local f=CreateFrame("Frame",nil,UIParent); f:Hide(); ruler=f:CreateFontString(nil,"OVERLAY"); ruler.frame=f; ruler:SetWordWrap(false); ruler:SetPoint("CENTER") end
  ruler.frame:SetScale(scale); return ruler
end
-- Every refresh asks for the same few names again, so answers are kept until the font or screen changes.
local known,knownCount,era,unsure={},0,0,false
local function forget() known,knownCount={},0 end
local function remember(key,value) if knownCount>300 then forget() end; known[key]=value; knownCount=knownCount+1; return value end
local function textKey(kind,...) return table.concat({fontKey(kind),outline(kind),...},"|") end
-- Largest whole size at which the text fits. The game rounds font sizes, so measure each one.
local function measure(kind,scale,text,size,least,room)
  size=math.max(least,math.floor(size+.5)); local key=textKey(kind,"fit",scale,size,least,math.floor(room),text); if known[key] then return known[key] end
  local fs=scratch(scale); local real=setFont(kind,fs,size); fs:SetWidth(0); fs:SetText(text); local wide=widthOf(fs)
  while size>least and wide>room-3 do size=size-1; real=setFont(kind,fs,size); wide=widthOf(fs) end
  if wide<=0 and text~="" then unsure=true end
  return wide>0 and real and remember(key,size) or size
end
-- Height of a line of text. Slim Minimal cards have no room to spare.
local function lineOf(kind,size) return size*(mini(kind) and 1.2 or 1.4) end
local function write(kind,fs,text,size,room) setFont(kind,fs,size); fs:SetText(text or ""); fs:SetWidth(math.max(1,room)); fs:SetHeight(lineOf(kind,size)) end
local function styleKey(kind)
  local d,plain=B.db,""; if mini(kind) then local r,g,b=B:CardAccent(kind); plain=table.concat({d.cardHeight,tostring(B:CardTint(kind)~=nil),r,g,b,B:CardColor(kind)},",") end
  return table.concat({B:CardFrame(nil,kind)[1],era,fontKey(kind),plain,outline(kind),tostring(d.cardScenes),tostring(d.cardMinimalScenes),d.cardWidth,tostring(d.cardFont),d.cardTextScale,d.cardOutline,B.locale or ""},"|")
end
local function roomFor(kind)
  local f,k=B:CardFrame(nil,kind),KIND[kind]; local big=kind=="Main"
  return ((big and f[3] or f[5])+extraOf(kind)-(big and 10 or 5)-k.text)*k.unit
end
local function countRoom(kind,scale,text,size)
  if not text or text=="" then return 0 end
  local key=textKey(kind,"wide",scale,size,text); if known[key] then return known[key] end
  local fs=scratch(scale); local real=setFont(kind,fs,size); fs:SetWidth(0); fs:SetText(text); local wide=widthOf(fs)
  if wide<=0 then unsure=true end
  return wide>0 and (real and remember(key,wide+8) or wide+8) or 8
end
-- A very long count never takes more than half of the text room.
local function countSpace(kind,...) return math.min(roomFor(kind)*.5,countRoom(kind,...)) end
-- Every small card shares one text size: the one its longest name needs.
local function rowSize(entries,scale)
  local k=KIND.Row; local base=k.title*k.unit*B.db.cardTextScale; local size=math.max(8,math.floor(base+.5))
  for _,e in ipairs(entries) do size=math.min(size,measure("Row",scale,e.title,size,8,roomFor("Row")-countSpace("Row",scale,e.count,size))) end
  return size
end
local function putIn(c,t,u,l,top,r,b) t:ClearAllPoints(); t:SetPoint("TOPLEFT",c,"TOPLEFT",l*u,-top*u); t:SetPoint("BOTTOMRIGHT",c,"TOPLEFT",r*u,-b*u) end
local function dressIcon(c,e)
  c.icon:SetTexture(e.icon or B.QuestionIcon); c.icon:SetTexCoord(.07,.93,.07,.93)
  local shade=e.dim and .6 or 1; c.icon:SetDesaturated(e.dim==true); c.icon:SetVertexColor(shade,shade,shade)
end
-- One persistent stencil per painted Minimal card. It clips only the
-- painting and title shade. The icon and frame retain their own outlines.
local function clipPanel(c,w,h,round)
  local mask=c.panelMask
  if not mask then
    mask=smooth(c:CreateMaskTexture())
    mask:SetAllPoints(c.scene); c.panelMask=mask
  end
  local ratio=w/h
  local shape=ratio<4.8 and "Tall" or ratio<7.6 and "Normal" or ratio<11.8 and "Wide" or "Long"
  local radius=round/h
  local file="FxPanel"..shape..(radius>.205 and "Round" or "")
  if mask:SetTexture(B.CardMedia..file..".tga","CLAMP","CLAMP","LINEAR")==false then return false end
  c.scene:AddMaskTexture(mask); c.panelScene=true
  c.fade:AddMaskTexture(mask); c.panelFade=true
  return true
end
local function unclipPanel(c)
  if c.panelScene then c.scene:RemoveMaskTexture(c.panelMask); c.panelScene=nil end
  if c.panelFade then c.fade:RemoveMaskTexture(c.panelMask); c.panelFade=nil end
end
local function painted(c,on)
  for _,r in ipairs({c.shadow,c.glow,c.art,c.shine}) do for i=1,3 do r[i]:SetShown(on) end end
  c.scene:SetShown(on); c.fade:SetShown(on)
  unclipPanel(c)
end
-- The panel, outline and accent bar of the settings window.
local function dressMinimal(c,e,scale,style)
  local kind,k,f=c.kind,KIND[c.kind],B:CardFrame(nil,c.kind); local big=kind=="Main"
  local px=math.max(1,1/math.max(.05,density(kind,scale)))
  local key=table.concat({style,px,e.scene,tostring(e.primary),tostring(e.icon),tostring(e.dim)},"~"); if c.artKey==key then return end
  c.artKey=nil; local radius=big and 8 or 6
  -- The card only counts as Minimal once its panel is complete, so a failure here can be cleaned up.
  if not c.box then
    local box=T.NewBox(c,"BACKGROUND",-2,radius); local bar=c:CreateTexture(nil,"ARTWORK"); bar:SetTexture(WHITE); c.box,c.bar=box,bar
  end
  c.mini=true; painted(c,false); c:SetSize(k.w+extraOf(kind),k.h)
  local box=c.box; box:SetShown(true); box:Place(c); local r,g,b=B:CardColor(kind); if r then box:SetFill(r,g,b,1) else box:SetFill(unpack(T.window)) end; flash(c,0)
  -- Never thinner than one screen pixel, so a very small card keeps its outline.
  local round=math.min(radius*px,k.h/2-px*.5,(k.w+extraOf(kind))/2-px*.5)
  for _,set in ipairs({box.fill,box.ring}) do for _,corner in ipairs({"TL","TR","BL","BR"}) do set[corner]:SetSize(round,round) end end
  box.ring.top:SetHeight(px); box.ring.bottom:SetHeight(px); box.ring.left:SetWidth(px); box.ring.right:SetWidth(px)
  c.bar:SetShown(big or B:CardTint(kind)~=nil); c.bar:ClearAllPoints(); c.bar:SetPoint("LEFT",c,"LEFT",0,0); c.bar:SetSize(2*px,k.h*.5)
  r,g,b=B:CardAccent(kind); r,g,b=onCard(kind,r,g,b,3); c.bar:SetVertexColor(r,g,b,1)
  if B.db.cardMinimalScenes then
    local width=k.w+extraOf(kind)
    local clipped=false
    if type(c.CreateMaskTexture)=="function" and not c.noPanelMask then
      local ok,ready=pcall(clipPanel,c,width-2*px,k.h-2*px,round-px)
      clipped=ok and ready
      if not clipped then unclipPanel(c); c.noPanelMask=true end
    end
    -- Paint under the icon, right up to the inside of the one-pixel ring.
    -- Without mask support stay within the rounded corners.
    local inset=clipped and px or round
    putIn(c,c.scene,1,inset,px,width-inset,k.h-px)
    load(c.scene,"Scene"..e.scene); c.scene:SetTexCoord(0,1,0,108/128)
    c.scene:SetVertexColor(1,1,1,1); c.scene:SetAlpha((light(kind) and .27 or .80)*((big or e.primary) and 1 or .70))
    c.scene:Show()
    if not light(kind) then load(c.fade,"FxFade"); c.fade:SetAlpha(.75); c.fade:Show() end
  end
  local o=big and f[2] or f[4]; putIn(c,c.icon,1,o[1],o[2],o[3],o[4]); dressIcon(c,e); c.artKey=key
end
local function dressArt(c,e,scale,style)
  if mini(c.kind) then dressMinimal(c,e,scale,style); return end
  local kind,k=c.kind,KIND[c.kind]; local u,big,f=k.unit,c.kind=="Main",B:CardFrame(nil,c.kind)
  local half=density(kind,scale)<.6
  local key=table.concat({style,tostring(half),e.scene,tostring(e.primary),tostring(e.icon),tostring(e.dim)},"~")
  if c.artKey==key then return end
  c.artKey=nil; if c.mini then c.mini=nil; c.box:SetShown(false); c.bar:Hide(); flash(c,0) end; painted(c,true)
  local extra=extraOf(kind); c:SetSize((k.w+extra)*u,k.h*u)
  slice(c,c.shadow,"FxShadow"..kind); slice(c,c.glow,"FxGlow"..kind)
  local name=f[1]..kind..(half and "Half" or ""); slice(c,c.art,name); slice(c,c.shine,name)
  local function put(t,...) putIn(c,t,u,...) end
  local g=k.scene; local right=g[3]+extra; put(c.scene,g[1],g[2],right,g[4])
  c.scene:SetAlpha(1)
  if B.db.cardScenes then
    local spell=e.scene:sub(1,6)=="Spell-"
    local level=spell and not big and not e.primary and .70 or 1
    load(c.scene,"Scene"..e.scene); c.scene:SetVertexColor(level,level,level,1)
    -- The painted area is 512 x 108. Crop, never squash.
    local ratio,base=(right-g[1])/(g[4]-g[2]),512/108
    if spell then
      -- The motif sits between the title and crest. Keep its full height on wide rows.
      c.scene:SetTexCoord(0,1,0,108/128)
    elseif ratio<base then c.scene:SetTexCoord(1-ratio/base,1,0,108/128)
    else local cut=(1-base/ratio)/2; c.scene:SetTexCoord(0,1,cut*108/128,(1-cut)*108/128) end
  else c.scene:SetTexture("Interface\\Buttons\\WHITE8X8"); c.scene:SetTexCoord(0,1,0,1); c.scene:SetVertexColor(.05,.06,.09,1) end
  load(c.fade,"FxFade"); c.fade:SetVertexColor(1,1,1,1); c.fade:SetAlpha(.6)
  local o=big and f[2] or f[4]; put(c.icon,o[1]-2,o[2]-2,o[3]+2,o[4]+2)
  dressIcon(c,e); c.artKey=key
end
local function colors(kind)
  if not mini(kind) then return GOLD,PALE,PALE,GOLD end
  local r,g,b=B:CardAccent(kind); local dark=light(kind)
  local function ink(x,y,z) return {onCard(kind,x,y,z,4.5)} end
  return dark and ink(.03,.03,.04) or {1,1,1},dark and ink(.08,.09,.11) or ink(unpack(T.text)),dark and ink(.18,.20,.24) or ink(.66,.70,.75),ink(r,g,b)
end
-- Art and text are separate, so a running countdown only rewrites its text.
local function dress(c,e,scale,size)
  local kind,k=c.kind,KIND[c.kind]; local u,big=k.unit,c.kind=="Main"; local style=styleKey(kind)
  c.entry=e; dressArt(c,e,scale,style)
  local key=table.concat({style,e.title,e.detail or "",e.count or "",size or 0,scale},"~")
  if c.wordKey==key then return end
  c.wordKey=nil; unsure=false
  local room=roomFor(kind); local text=B.db.cardTextScale; local first,other,soft,number=colors(kind)
  c.title:ClearAllPoints(); c.sub:ClearAllPoints(); c.count:ClearAllPoints()
  if big then
    local two=(e.detail or "")~="" or (e.count or "")~=""
    local small=math.max(8,math.floor(k.sub*u*text+.5)); local size=measure(kind,scale,e.title,k.title*u*text,11,room)
    -- Two lines share the height, so large text on a slim card shrinks before the lines touch.
    while two and (size+small)*(mini(kind) and .6 or .5)>(k.subY-k.titleY)*u and (size>11 or small>8) do if size>11 then size=size-1 else small=small-1 end end
    write(kind,c.title,e.title,size,room)
    c.title:SetPoint("LEFT",c,"TOPLEFT",k.text*u,-(two and k.titleY or k.oneY)*u); c.title:SetTextColor(unpack(first))
    local taken=countSpace("Main",scale,e.count,small)
    write(kind,c.sub,e.detail,small,room-taken); c.sub:SetPoint("LEFT",c,"TOPLEFT",k.text*u,-k.subY*u); c.sub:SetTextColor(unpack(soft))
    write(kind,c.count,e.count,small,math.max(1,taken)); c.count:SetPoint("RIGHT",c,"TOPLEFT",k.text*u+room,-k.subY*u)
  else
    size=size or 10; local taken=countSpace("Row",scale,e.count,size)
    write(kind,c.title,e.title,size,room-taken); c.title:SetPoint("LEFT",c,"TOPLEFT",k.text*u,-k.oneY*u); c.title:SetTextColor(unpack(other))
    write(kind,c.sub,"",size,1); c.sub:SetPoint("LEFT",c,"TOPLEFT",k.text*u,-k.oneY*u)
    write(kind,c.count,e.count,size,math.max(1,taken)); c.count:SetPoint("RIGHT",c,"TOPLEFT",k.text*u+room,-k.oneY*u)
  end
  c.count:SetTextColor(unpack(number))
  -- A font that was still loading measures as nothing, so ask again next time.
  if not unsure then c.wordKey=key end
end
-- Time on the first card: a clock sweep over the icon, a thin line along the frame, or both.
-- The line is a countdown: it starts full and its right end shrinks to nothing on the left, for the
-- global cooldown and for a buff that is running out. The bright tip of the art is the moving end.
local FILL,DRAIN={.45,.85,1},{1,.72,.25}
local HOLD=.4
local function hideTimer(c)
  c.timing=nil; c.waiting=nil; if c.line then c.line.born=nil; c.line:Hide() end; if c.sweep then c.sweep:Hide() end
end
local function drawLine(f)
  local c=f.card; local t=c.timing; if not t then f:Hide(); return end
  local part=(GetTime()-t.start)/t.duration
  if part>=1 then
    if t.loop then t.start=GetTime(); part=0; if c.sweep then pcall(c.sweep.SetCooldown,c.sweep,t.start,t.duration) end
    else hideTimer(c); return end
  end
  if f.born then
    -- Eased in, so it does not pop onto a card that has just settled.
    local shown=math.min(1,(GetTime()-f.born)/.18); f:SetAlpha(f.full*shown); if c.sweep then c.sweep:SetAlpha(shown) end
    if shown>=1 then f.born=nil end
  end
  part=math.max(0,part); f.bar:SetWidth(math.max(.01,f.room*(1-part)))
end
local function setTimer(c,timer)
  local mode=B.db.cardTimer
  -- The global cooldown starts before the game reports the new buff. A card that was already there is
  -- probably the one just used, so it stays as it was; if it is still here a moment later, it gets the timer.
  if timer and not timer.drain and not timer.loop and (c.since or 0)<timer.start then
    local age=GetTime()-timer.start
    if age<HOLD or c.castAt and c.castAt>timer.start-.3 then
      if age<HOLD then B:StartTimer("cards-timer",HOLD-age+.02,function() if not A.Combat() then B:SyncCards() end end) end
      timer=timer.back
    end
  end
  if not timer or mode=="off" or timer.start+timer.duration<=GetTime() then hideTimer(c); return end
  -- Nothing is drawn on a card that is still on its way to its place.
  if c.moving then hideTimer(c); c.waiting=timer; return end
  local main=c.kind=="Main"; local k,f=KIND[c.kind],B:CardFrame(nil,c.kind); local u=k.unit
  local fresh=not c.timing; c.timing=timer
  if not c.line then
    c.line=CreateFrame("Frame",nil,c); c.line.card=c; c.line:EnableMouse(false)
    c.line.track=smooth(c.line:CreateTexture(nil,"ARTWORK",nil,0)); c.line.bar=smooth(c.line:CreateTexture(nil,"ARTWORK",nil,1))
    c.line.track:SetTexture("Interface\\Buttons\\WHITE8X8"); c.line.track:SetVertexColor(0,0,0,.55)
    c.line:SetScript("OnUpdate",drawLine)
  end
  local line,flat=c.line,f.mini==true; local y=k.line or main and (B.CardLine[f[1]] or 186)-5 or k.scene[4]-4; line.room=roomFor(c.kind)
  local pale=flat and not light(c.kind) and 1 or 0
  if line.flat~=flat or line.pale~=pale then
    line.flat=flat; line.pale=pale; if flat then line.bar:SetTexture(WHITE) else load(line.bar,"FxTimer") end
    line.bar:SetTexCoord(0,1,0,1); line.bar:SetBlendMode(flat and "BLEND" or "ADD"); line.track:SetVertexColor(pale,pale,pale,flat and (pale==1 and .10 or .2) or .55)
  end
  local box,track,bar=16,6,16; if flat then box=math.min(4,2*math.max(1,1/math.max(.05,density(c.kind,c.s or 1)))); track,bar=box,box end
  line:ClearAllPoints(); line:SetPoint("TOPLEFT",c,"TOPLEFT",k.text*u,-(y-box/2)*u); line:SetSize(line.room,box*u)
  line.track:ClearAllPoints(); line.track:SetPoint("LEFT",line); line.track:SetSize(line.room,track*u)
  line.bar:ClearAllPoints(); line.bar:SetPoint("LEFT",line); line.bar:SetHeight(bar*u); local r,g,b=unpack(timer.drain and DRAIN or FILL); if flat then r,g,b=onCard(c.kind,r,g,b,4.5) end; line.bar:SetVertexColor(r,g,b)
  -- The line also ends the timer, so it keeps running unseen when only the sweep is wanted.
  line.full=mode=="icon" and 0 or 1; if fresh and not timer.loop then line.born=GetTime() end
  if not line.born then line:SetAlpha(line.full) end; line:Show(); drawLine(line)
  if mode=="line" then if c.sweep then c.sweep:Hide() end; return end
  if c.sweep==nil then
    local ok,s=pcall(CreateFrame,"Cooldown",nil,c,"CooldownFrameTemplate"); c.sweep=ok and s or false
    if c.sweep then
      s:EnableMouse(false)
      if s.SetHideCountdownNumbers then s:SetHideCountdownNumbers(true) end
      if s.SetDrawEdge then s:SetDrawEdge(false) end
      if s.SetDrawBling then s:SetDrawBling(false) end
    end
  end
  local s=c.sweep; if not s then return end
  local o=main and f[2] or f[4]; s:ClearAllPoints(); s:SetPoint("TOPLEFT",c,"TOPLEFT",o[1]*u,-o[2]*u); s:SetPoint("BOTTOMRIGHT",c,"TOPLEFT",o[3]*u,-o[4]*u)
  -- Like any cooldown in the game: dark at first, then cleared clockwise as the time runs out.
  if s.SetReverse then s:SetReverse(false) end
  -- Starting the same sweep again would make it blink.
  local key=timer.start..":"..timer.duration
  if s.key~=key or not s:IsShown() then s.key=key; pcall(s.SetCooldown,s,timer.start,timer.duration) end
  s:SetAlpha(line.born and math.min(1,(GetTime()-line.born)/.18) or 1); s:Show()
end
local function place(c,x,y,scale,alpha,rel)
  c.x,c.y,c.s,c.a=x,y,scale,alpha
  c:SetScale(scale); c:ClearAllPoints(); c:SetPoint("CENTER",rel or UIParent,"CENTER",x/scale,y/scale); c:SetAlpha(alpha)
end

-- ---------- Layout ----------
-- Offsets from the large card's centre, in interface units.
local function rowOffset(i,scale)
  local mw,mh=bodySize("Main"); local rw,rh=bodySize("Row"); local d=B.db
  if not big() then return 0,(i-1)*(rh+KIND.Row.gap)*(d.cardGrow=="above" and 1 or -1)*scale end
  local dx=d.cardAlign=="left" and -(mw-rw)/2 or d.cardAlign=="right" and (mw-rw)/2 or 0
  local dy=(mh/2+KIND.Main.gap+rh/2+(i-1)*(rh+KIND.Row.gap))*(d.cardGrow=="above" and 1 or -1)
  return dx*scale,dy*scale
end
-- The stack stays on screen as a whole; clamping parts one by one would pull clicks away from their art.
-- The large card keeps its place in the stack even while it is hidden, so small cards never jump.
-- A small screen caps the size, for art and click areas alike.
local function labelSize(scale) return math.max(9,math.floor(11*scale+.5)) end
local function fitScale()
  local s=B.db.cardScale; local w,h=UIParent:GetWidth(),UIParent:GetHeight(); local mw,mh=bodySize(lead())
  if A.Number(w) and w>0 then s=math.min(s,w/mw) end
  if A.Number(h) and h>0 then s=math.min(s,math.max(.2,(h-32)/mh)) end
  return s
end
function B:CardScale() return fitScale() end
local function reach(rows,label)
  local scale=fitScale(); local near=select(2,bodySize(lead()))*scale/2; local far=near
  if rows>0 then far=math.abs(select(2,rowOffset(rows,scale)))+select(2,bodySize("Row"))*scale/2 end
  return near,far+(label and labelSize(scale)+9 or 0)
end
local function anchor(rows,label)
  local x,y=B:CardPosition()
  local w,h=UIParent:GetWidth(),UIParent:GetHeight(); if not A.Number(w) or not A.Number(h) then return x,y end
  local half=bodySize(lead())*fitScale()/2; local near,far=reach(rows,label)
  local above=B.db.cardGrow=="above"; local top,bottom=above and far or near,above and near or far
  if half*2>w then x=0 else x=math.max(-w/2+half,math.min(w/2-half,x)) end
  if near+far>h then y=above and -h/2+near or h/2-near else y=math.max(-h/2+bottom,math.min(h/2-top,y)) end
  return x,y
end
-- Large cards on a small screen: show only as many small ones as fit, and count the rest.
local function fitting(rows)
  local h=UIParent:GetHeight(); if not A.Number(h) then return rows end
  while rows>0 do local near,far=reach(rows,true); if near+far<=h then break end; rows=rows-1 end
  return rows
end
function B:CardFootprint(frame)
  local before=self.cardFrameOverride; self.cardFrameOverride=frame or before
  local ok,w,h,scale=pcall(function() local w,h=bodySize(lead()); return w,h,fitScale() end)
  self.cardFrameOverride=before; if not ok then error(w,0) end
  return w*scale,h*scale,scale
end

-- ---------- What to show ----------
local function clock(seconds)
  seconds=math.max(0,math.floor(seconds+.5)); if seconds<60 then return seconds.."s" end
  local s=seconds%60; return math.floor(seconds/60).."m"..(s>0 and s.."s" or "")
end
local function join(list) return table.concat(list,"  ") end
-- Which cast finishes an action: its own spell, or the use effect of its item.
local function castOf(self,action)
  if action.secureType~="item" then return action.id end
  if action.source=="consumable" then
    local family=self:ConsumableFamily(action.familyKey)
    for _,item in ipairs(family and family.items or {}) do if item.id==action.itemID and item.useSpell then return item.useSpell end end
  end
  local read=action.itemID and C_Item and C_Item.GetItemSpell; if type(read)~="function" then return end
  local ok,_,spell=pcall(read,action.itemID); return ok and A.Number(spell) and spell or nil
end
local function identity(action) return table.concat({tostring(action.source or "spell"),tostring(action.key or action.id),tostring(action.targetGUID or action.target),tostring(action.slot)},":") end
local function oneLine(fs)
  local text=fs and fs:GetText(); return type(text)=="string" and (text:gsub("\n",", ")) or ""
end
local function mainEntry(self)
  local thanks=self.manualThanksButton
  if thanks and thanks:IsShown() and thanks.entry then
    return {key="thanks:"..tostring(thanks.entry.guid),scene="Thanks",icon=thanks.icon:GetTexture() or "Interface\\Icons\\Achievement_Reputation_01",title=self:Text("Thank %s",thanks.entry.name),button=thanks}
  end
  local b,action=self.button,self.action
  if not b or not b:IsShown() or self.nearbyQuietAction then return end
  if not action then
    if not self.manaWaitVisible then return end
    return {key="wait",scene="Wait",icon=self.manaWaitIcon or "Interface\\Icons\\Spell_Nature_Sleep",title=self.manaWaitTitle or "",detail=self:Text("Resumes when ready"),dim=true,button=b}
  end
  local count={}
  if action.groupCast and A.Number(action.groupCount) and not action.soloVersion then count[#count+1]="×"..action.groupCount end
  if action.source=="consumable" and A.Number(action.stock) and not action.equippedSlot then count[#count+1]="×"..action.stock end
  local clockAt,timer
  if action.needState=="expiring" and A.Number(action.remaining) then
    action.selectedAt=action.selectedAt or GetTime(); clockAt=true
    count[#count+1]=clock(action.remaining-(GetTime()-action.selectedAt))
    local window=action.threshold
    if A.Number(window) and window>0 and action.remaining<=window then timer={start=action.selectedAt-(window-action.remaining),duration=window,drain=true} end
  end
  if A.Number(action.gcdStart) and A.Number(action.gcdDuration) and action.gcdDuration>0 and action.gcdStart+action.gcdDuration>GetTime() then
    timer={start=action.gcdStart,duration=action.gcdDuration,back=timer}
  end
  return {key=identity(action),cast=castOf(self,action),scene=self:CardScene(action),icon=action.icon,title=action.name or "",detail=action.targetName or "",who=(action.target~="player" or action.source=="weapon-reminder") and action.targetName or nil,count=join(count),dim=action.outOfRange==true,button=b,ticking=clockAt,timer=timer}
end
-- What the BuffTap key will offer after the current action. Read-only: nothing is armed, confirmed or
-- retried, and the state the selection left behind is put back. A failure only means no extra cards.
local function upcomingItems(self,add)
  if self:ActionPauseReason({source="consumable"}) then return end
  for _,action in ipairs(self:ConsumablesUpcoming()) do add(action,action.equippedSlot and "" or "×"..tostring(action.stock or "?")) end
end
local function upcomingWeapons(self,add)
  -- Each weapon buff is asked about on its own: Rogue poisons may go on in stealth, oils may not.
  local base=self:BasePauseReason(); if base and base~="stealthed" then return end
  local list,names={},{}
  for _,a in ipairs(self:WeaponsUpcoming()) do if not self:ActionPauseReason(a) then list[#list+1]=a end end
  for _,a in ipairs(list) do names[a.name or ""]=(names[a.name or ""] or 0)+1 end
  -- The hand is only worth the room when both hands get the same thing.
  for _,a in ipairs(list) do add(a,names[a.name or ""]>1 and a.targetName or "") end
end
function B:CollectUpcoming(main)
  local out={}
  if A.Combat() or not self:CardsOn() or self.db.enabled~=true or self.db.cardRows<1 or self.editModeActive then return out end
  if not main or main.nearby or (self.SpecUnresolved and self:SpecUnresolved()) then return out end
  local skip=identity(main)
  local function add(action,count)
    local key=identity(action)
    if key~=skip then out[#out+1]={key=key,scene=self:CardScene(action),icon=action.icon,title=action.name or "",count=count,dim=action.manual==true,upcoming=true} end
  end
  local saved={}; for _,k in ipairs(self.BuffQueueSaved) do saved[k]=self[k] end
  self.captureDiagnostics=false; self.nextWakeDelay=nil; self.dataPending=false
  -- Battlegrounds hide your buffs, so only weapon buffs can be checked there, like the reminder does.
  for _,provider in ipairs(self:BGSelfMode() and {upcomingWeapons} or {upcomingItems,upcomingWeapons}) do
    local n=#out; local ok,err=pcall(provider,self,add)
    if not ok then self.cardUpcomingError=tostring(err); for i=#out,n+1,-1 do out[i]=nil end end
  end
  local later,loading=self.nextWakeDelay,self.dataPending
  for _,k in ipairs(self.BuffQueueSaved) do self[k]=saved[k] end
  -- The only things kept: when to look again, and that item data is still loading.
  self:ConsiderWake(later); if loading then self.dataPending=true end
  return out
end
-- Runs inside the refresh, before the next wake-up is scheduled.
local queueUpdate=B.UpdateBuffQueue
function B:UpdateBuffQueue(main,...)
  local result=queueUpdate(self,main,...)
  if not A.Combat() then self.cardUpcoming=self.db and self:CardsOn() and self:CollectUpcoming(main) or nil end
  return result
end
local function rowEntries(self,main)
  local out={beyond=self.buffQueueMore==true and self.button and self.button:IsShown()}
  for _,b in ipairs(self.queueButtons or {}) do
    local a=b:IsShown() and b.action
    if a then out[#out+1]={key=identity(a),scene=self:CardScene(a),icon=a.icon,title=a.name or "",count=((b.queueCount or 1)>1 or b.queueAtLeast) and "×"..b.queueCount..(b.queueAtLeast and "+" or "") or "",button=b} end
  end
  if main and self.action then for _,e in ipairs(self.cardUpcoming or {}) do out[#out+1]=e end end
  if self.manualConsumableHolder and self.manualConsumableHolder:IsShown() then
    for _,b in ipairs(self.manualConsumableButtons or {}) do
      local e=b:IsShown() and b.entry
      if e then
        local count=e.item and e.item.equippedSlot and "" or (e.count==nil or e.unknown) and "?" or "×"..tostring(e.count)
        out[#out+1]={key="click:"..tostring(e.family and e.family.key),scene=self:CardConsumableScene(e.family),icon=e.icon,title=e.name or "",count=count,dim=b.action==nil,button=b}
      elseif b:IsShown() and b.overflow then
        local entries=self.manualConsumableEntries or {}; out.more=#entries-8; out.names={}
        for i=9,#entries do out.names[#out.names+1]=entries[i].name end
      end
    end
  end
  local camp=self.campReminderIcon
  if camp and camp:IsShown() then
    local label=oneLine(camp.time)
    out[#out+1]={key="camp",scene="Camp",icon=camp.art:GetTexture() or 135805,title=label~="" and label or self:Text("Camp setup"),button=camp}
  end
  local supply=self.supplyBadge
  if supply and supply:IsShown() then
    local first=self:SupplyVisibleWarnings()[1]; local n=#self:SupplyVisibleWarnings()
    local count=first and (first.count~=nil and tostring(first.count) or "?")..(first.settings and first.settings.target and "/"..first.settings.target or "") or "2/8"
    out[#out+1]={key="supply",scene="Supply",icon=first and first.icon or "Interface\\Icons\\INV_Crate_01",title=self:Text(first and first.name or "Your item"),count=count..(n>1 and " +"..(n-1) or ""),button=supply}
  end
  return out
end

-- ---------- Motion ----------
-- One driver moves everything and removes itself when the last card has settled.
local driver=CreateFrame("Frame"); B.cardDriver=driver; local moves={}
local live={rows={}}; local pool={Main={},Row={}}
-- Keep only the current scan's eligible spells while the client settles a
-- short cooldown. Nothing in this list is ever passed to Commit or a button.
function B:BeginCardScan()
  local e=live.lead and live.lead.entry
  if e and self:CardsOn() and (e.waiting or e.button==self.button and e.cast and self.action
    and (self.action.source==nil or self.action.source=="spell"))
    and not self.nearbyQuietAction and not self.editModeActive then return true end
end
function B:NoteWaitingCard(action,cd,def)
  if action.nearby or action.nearbyGroup or action.manual or action.secureType~="spell"
    or action.source and action.source~="spell" or cd.duration<=0 or cd.duration>self.ProjectedCooldownFloor then return end
  local now=GetTime()
  local untilTime=cd.startTime+cd.duration
  if untilTime<=now or cd.startTime>now then return end
  if self.cardScan==true then self.cardScan={} end
  local list=self.cardScan
  local family=self:RootKey(def)
  if list[family] then return end
  list[family]=true
  list[#list+1]={key=identity(action),scene=self:CardScene(action),icon=action.icon,title=action.name or "",
    detail=action.targetName or "",who=action.target~="player" and action.targetName or nil,
    waiting=true,dim=true,untilTime=untilTime}
end

-- A sound belongs to the spell the player can actually see. No timer or
-- secure action depends on the animation. Drop superseded alerts.
function B:QueueCardAlert(action)
  live.alert=identity(action)
end
local function visibleAlert()
  local key=live.alert
  if not key then return end
  local a,c=B.action,live.lead
  if not a or a.nearby or B.nearbyQuietAction or A.Combat() or not B:CardsOn() or identity(a)~=key
    or not B.button:IsShown() then live.alert=nil; return end
  if not c or c.key~=key or not c.entry or c.entry.button~=B.button or not c:IsShown() or live.covered
    or c.a<B.db.cardOpacity*.6 then return end
  live.alert=nil
  if B.db.cardOpacity>0 and B:ActionAlertEnabled(a) and B:BuffQueueSoundAllowed(a)
    and B:BuffAlertAllowed(a) and (not B.ReminderSoundAllowed or B:ReminderSoundAllowed(a))
    and GetTime()-(B.lastSound or -100)>=(B.db.soundInterval or 5)
    and B:PlayMainReminder() then B.lastSound=GetTime() end
end
local function layer(c) local s=B:GameplayStrata("buff"); if c.layer~=s then c.layer=s; c:SetFrameStrata(s) end end
-- Every card in use is known here, also halfway through drawing, so none can be lost on screen.
local owned={}
local function take(kind) local c=table.remove(pool[kind]) or newCard(kind); owned[c]=true; c.since=GetTime(); c.castAt=nil; layer(c); return c end
-- A click must always land on the card you see. While anything moves or fades, no button takes the mouse;
-- your key binding keeps working. Buttons without a card never take the mouse.
local placed={}
local assertClicks
local function clickable() if not A.Combat() then assertClicks(B) end end
-- The +N label fades instead of blinking.
local function fadeLabel(f,to,now)
  f.to=to
  if now then f:SetScript("OnUpdate",nil); f:SetAlpha(to); f:SetShown(to>0); f.at=to; return end
  if not f:IsShown() then if to<=0 then return end; f.at=0; f:SetAlpha(0); f:Show() end
  f:SetScript("OnUpdate",function(s,dt)
    local step=(A.Number(dt) and dt or 0)/.18; local at=s.at or s.to
    at=at<s.to and math.min(s.to,at+step) or math.max(s.to,at-step); s.at=at; s:SetAlpha(at)
    if at==s.to then s:SetScript("OnUpdate",nil); if at<=0 then s:Hide() end end
  end)
end
local gleam
local function give(c) if not owned[c] then return end; owned[c]=nil; c:Hide(); if c.gleam then c.gleam:Hide() end; flash(c,0); words(c,1); hideTimer(c); c.moving=nil; c.key=nil; if not c.spoiled then pool[c.kind][#pool[c.kind]+1]=c end end
-- A soft band of light crosses a card that has just become the large one. Drawn inside its own window,
-- so it never leaves the card, and skipped where the client cannot draw it.
local function runGleam(f,dt)
  f.t=f.t+(A.Number(dt) and dt or 0); local part=f.t/.55; if part>=1 then f:Hide(); return end
  local x=-f.band+(f.wide+f.band*2)*part; f.left:ClearAllPoints(); f.left:SetPoint("TOPRIGHT",f,"TOPLEFT",x,0); f.left:SetPoint("BOTTOMRIGHT",f,"BOTTOMLEFT",x,0)
  f:SetAlpha(math.sin(part*math.pi))
end
function gleam(c)
  if B:CardMotion()~="full" or c.gleam==false then return end
  local f=c.gleam
  if not f then
    f=CreateFrame("Frame",nil,c); f:Hide(); f:EnableMouse(false)
    local ok=type(CreateColor)=="function" and type(f.SetClipsChildren)=="function" and pcall(function()
      f:SetClipsChildren(true)
      f.left,f.right=f:CreateTexture(nil,"OVERLAY"),f:CreateTexture(nil,"OVERLAY")
      for _,t in ipairs({f.left,f.right}) do t:SetTexture(WHITE); t:SetBlendMode("ADD") end
      local none,full=CreateColor(1,1,1,0),CreateColor(1,1,1,.20)
      f.left:SetGradient("HORIZONTAL",none,full); f.right:SetGradient("HORIZONTAL",full,none)
      f.right:SetPoint("TOPLEFT",f.left,"TOPRIGHT"); f.right:SetPoint("BOTTOMLEFT",f.left,"BOTTOMRIGHT")
    end)
    if not ok then c.gleam=false; return end
    c.gleam=f; f:SetScript("OnUpdate",runGleam)
  end
  local k=KIND.Main; local u=k.unit; f:ClearAllPoints()
  if c.mini then f:SetPoint("TOPLEFT",c,1,-1); f:SetPoint("BOTTOMRIGHT",c,-1,1); f.wide=k.w+extraOf("Main")
  else local g=k.scene; putIn(c,f,u,g[1],g[2],g[3]+extraOf("Main"),g[4]); f.wide=(g[3]+extraOf("Main")-g[1])*u end
  f.band=f.wide*.16; f.left:SetWidth(f.band); f.right:SetWidth(f.band); f.t=0; runGleam(f,0); f:Show()
end
local function settle(m)
  flash(m.card,0)
  if m.gone then give(m.card); return end
  local c=m.card; place(c,m.x,m.y,m.s,m.a); c.moving=nil
  if m.gleam then gleam(c) end
  if c.waiting then setTimer(c,c.waiting) end
end
local function finish() for i=#moves,1,-1 do local m=moves[i]; moves[i]=nil; m.gleam=nil; settle(m) end; driver:SetScript("OnUpdate",nil); if not B:CardMagicRunning() then live.magic=nil end end
-- Position and fade run on their own clocks: from and to are parts of the move in which it fades.
local function faded(m,t) return m.fa+(m.a-m.fa)*math.min(1,math.max(0,(t-m.from)/(m.to-m.from))) end
-- Arrivals settle with a tiny overshoot, like something with weight.
local function land(t) t=math.min(1,math.max(0,t))-1; return 1+1.8*t^3+.8*t^2 end
local function ease(t) t=math.min(1,math.max(0,t)); return 1-(1-t)^3 end
-- Bring the outgoing row's icon to the large icon. Fade its lettering
-- before enlarging the artwork, keeping the new text at its native size.
local function iconOffset(kind)
  local k=KIND[kind]; local o=B:CardFrame(nil,kind)[kind=="Main" and 2 or 4]
  return (o[1]+o[3]-k.w-extraOf(kind))*.5*k.unit,(o[3]-o[1])*k.unit
end
local function step(_,dt)
  for i=#moves,1,-1 do
    local m=moves[i]; m.t=m.t+(A.Number(dt) and dt or 0); local t=m.t-m.delay; local c=m.card
    if m.flash and m.t<=m.delay+m.time then flash(c,.6*(m.t<.06 and m.t/.06 or math.max(0,1-(m.t-.06)/.14))) end
    if m.words and t>0 then words(c,math.max(0,1-t/m.time/.22)) end
    if t>=m.time then table.remove(moves,i); settle(m)
    elseif m.promote and t>=0 then
      local p=t/m.time; local e=p*p*(3-2*p)
      -- Ease the size change on the same clock as the icon's position.
      local growth=e
      local s=m.s*(1+m.growth*growth)
      local icon=m.fx+m.offset*m.s
      place(c,icon+(m.x-icon)*e-m.offset*s,m.fy+(m.y-m.fy)*e,s,faded(m,p))
    elseif t>=0 then local e=(m.gone and not m.words and ease or land)(t/m.time); place(c,m.fx+(m.x-m.fx)*e,m.fy+(m.y-m.fy)*e,m.s,faded(m,t/m.time)) end
  end
  if live.alert then visibleAlert() end
  if #moves==0 then driver:SetScript("OnUpdate",nil); live.busy=nil; if not B:CardMagicRunning() then live.magic=nil end; clickable() end
end
local function move(c,x,y,s,a,time,delay,gone,glow,from,to)
  c.moving=true; if gone then hideTimer(c) end; live.busy=live.busy or GetTime()
  moves[#moves+1]={card=c,fx=c.x,fy=c.y,fs=c.s,fa=c.a,x=x,y=y,s=s,a=a,t=0,time=time,delay=delay or 0,gone=gone,flash=glow,from=from or 0,to=to or 1}
  driver:SetScript("OnUpdate",step)
end
function B:CardMotion()
  if self.db.cardMotion~="full" then return self.db.cardMotion end
  return self.db.optionsReduceMotion==true and "subtle" or "full"
end
local casts,nearby={},{}
function B:HideCards()
  live.alert=nil; self.cardWaiting=nil
  finish(); self:StopCardMagic(); for id in pairs(casts) do casts[id]=nil end; live.magic=nil; live.covered=nil; live.ghost=nil; live.left=nil; live.heard=nil; live.click=nil; live.prior=nil; live.busy=nil; live.calm=nil; live.lead=nil
  if live.main then give(live.main); live.main=nil end
  for i=#live.rows,1,-1 do give(live.rows[i]); live.rows[i]=nil end
  if live.more then fadeLabel(live.more,0,true) end
  live.expiry=nil; live.signature=nil; self:CancelTimer("cards-clock")
end
-- After a failed draw nothing on screen can be trusted: every card is hidden and drawn anew next time.
local function purge(self)
  live.alert=nil; self.cardWaiting=nil
  for i=#moves,1,-1 do moves[i]=nil end; driver:SetScript("OnUpdate",nil); pcall(self.StopCardMagic,self); live.magic=nil
  local list={}; for c in pairs(owned) do list[#list+1]=c end
  live.main=nil; live.lead=nil; live.signature=nil; for i=#live.rows,1,-1 do live.rows[i]=nil end
  -- A card too damaged to clean up is hidden and never used again.
  for _,c in ipairs(list) do c.artKey=nil; c.wordKey=nil; if not pcall(give,c) then pcall(c.Hide,c) end end
  self:HideCards()
end

-- ---------- The cast animation ----------
-- Every picture the leaving card is made of. Its words cannot be cut, so they fade.
local function pieces(c)
  if c.mini then local list={c.icon,c.bar}; if c.scene:IsShown() then list[#list+1]=c.scene; if c.fade:IsShown() then list[#list+1]=c.fade end end; for _,t in ipairs(c.box.all) do list[#list+1]=t end; return list end
  local list={c.scene,c.fade,c.icon}; for _,r in ipairs({c.shadow,c.glow,c.art,c.shine}) do for i=1,3 do list[#list+1]=r[i] end end
  return list
end
-- What is left of the global cooldown. Nil when the game does not say.
local function cooldownLeft(main)
  if main and main.waiting then return main.untilTime-GetTime() end
  local t=main and main.timer; if t and not t.drain then return t.start+t.duration-GetTime() end
  local cd=A.Call(C_Spell and C_Spell.GetSpellCooldown,61304)
  if type(cd)~="table" or not A.Number(cd.startTime) or not A.Number(cd.duration) then return end
  return cd.duration>0 and math.max(0,cd.startTime+cd.duration-GetTime()) or 0
end
-- The used card dissolves in its own place while the next one is already there, underneath with the key already armed.
-- Returns false when it cannot be drawn, and the card then leaves with the plain fade.
local function effectGeometry(self,c)
  local f,k=self:CardFrame(nil,"Main"),KIND.Main; local w,h,pad,icon
  if c.mini then
    local bw,bh=bodySize("Main"); w,h=bw/.8125,bh/.71875; pad=(w-bw)/2; icon=pad+(f[2][1]+f[2][3])/2
  else w,h=(k.w+extraOf("Main"))*k.unit,k.h*k.unit; pad=(k.w-k.bodyW)/2*k.unit; icon=(f[2][1]+f[2][3])/2*k.unit end
  local accent; if c.mini then accent={self:CardAccent("Main")} end
  return f,w,h,pad,icon,accent
end
local function dissolve(self,c,main,x,y,scale,alpha)
  if c.kind~="Main" then return false end
  place(c,x,y,scale,alpha)
  local f,w,h,pad,icon,accent=effectGeometry(self,c)
  hideTimer(c); if c.gleam then c.gleam:Hide() end; c.moving=true; c:SetFrameLevel(40)
  local function done() pcall(c.SetFrameLevel,c,20); give(c) end
  -- Late confirmations can arrive with less than one normal dissolve left.
  -- Speed the artwork up, never move the binding or the spell's ready time.
  local left=main and cooldownLeft(main) or nil
  local duration=self:CardMagicTime(left)
  local rate=1
  if left and left>0 and left<duration+.12 then
    rate=duration/math.max(.001,left-math.min(.12,math.max(.03,left*.4)))
  end
  -- Only spend time we know the game has reserved. With no confirmed GCD,
  -- keep the short handoff. The lift can finish before the decorative trail.
  local handoff=left and left>.25 and duration*.84 or .18
  local ok=self:PlayCardMagic({card=c,textures=pieces(c),x=x,y=y,scale=scale,alpha=alpha,strata=self:GameplayStrata("buff"),width=w,height=h,pad=pad,iconX=icon,style=f[1],accent=accent,time=duration,rate=rate,handoff=main and handoff,
    words=function(a) words(c,a) end,light=function(a) flash(c,a) end,done=done,
    reveal=function(part)
      live.part=part; local n=live.magic; if n and n==live.main then n:SetAlpha(n.a*part) end
      if part>=1 and live.covered then
        if n and n==live.main and live.ghost==c.key then c:SetFrameLevel(15) end
        live.covered=nil; clickable(); visibleAlert()
      end
    end,
    -- Small cards that are still on their way must not switch the large one off again for a moment.
    ended=function()
      -- The next card has to be visible before it can be clicked, even when the animation failed.
      local n=live.magic; if n and n==live.main and not n.moving and not pcall(n.SetAlpha,n,n.a) then placed={}; live.signature=nil; B:StaleCards() end
      -- An interrupted reveal must also retire the lifting row.
      for i=#moves,1,-1 do
        if moves[i].promote then settle(table.remove(moves,i)) end
      end
      if #moves==0 then live.magic=nil end; live.covered=nil; live.ghost=nil; clickable() end})
  -- Until the old words are gone and the next card is readable, the mouse waits. The key binding never does.
  if ok then live.covered=true; live.ghost=c.key; live.liftTime=math.min(.30,handoff/rate) else c:SetFrameLevel(20); c.moving=nil; words(c,1); flash(c,0); c:SetAlpha(c.a) end
  return ok
end

-- A cast belongs to the card it was used for, not to every card with the same spell: the key of that card is
-- noted when the cast starts and looked up again when the game confirms it. The report can come before or
-- after the buff lands, and while the last card is still here. castAt marks the card on screen, live.left is a
-- card that went without a report, and live.heard is a report whose card is not on screen yet.
local RECENT=2
local function wasCast(c)
  local now=GetTime(); if c.castAt then return now-c.castAt<RECENT end
  local at=live.heard and live.heard[c.key]
  if at then live.heard[c.key]=nil; if next(live.heard)==nil then live.heard=nil end; return now-at<RECENT end
  return false
end
-- The report came just after the card had left: it is shown again for its exit.
local function replay(self,left)
  local entry=left.entry; local at,main=live.at,live.main; if not at or self:CardMotion()~="full" or not big() then return end
  self:StopCardMagic()
  -- The next card stops moving, and what is left of the old one goes: only one copy of it may be seen.
  for i=#moves,1,-1 do local m=moves[i]; if m.card==main or m.gone and (m.card==left.card or m.words) then table.remove(moves,i); settle(m) end end
  local c=take("Main"); c.key=entry.key; dress(c,entry,at[3]); place(c,at[1],at[2],at[3],at[4]); c:Show()
  live.magic=main
  if not dissolve(self,c,main and main.entry,at[1],at[2],at[3],at[4]) then live.magic=nil; if main then main:SetAlpha(main.a) end; give(c) end
  clickable()
end
-- Is this the player the action is for? True or false when that is certain, "unclear" when it is not, nil
-- without a name. The game may give a first name, a full name or a unit.
local OTHERS={single=true,blessing=true,group=true}
local function plain(name) return A.Text(name) and name~="" and (name:gsub("[%s%-]+"," "):lower()) or nil end
local function sameName(target,action,captured)
  if action.target=="player" and action.source~="cleanse" and action.source~="revive" then
    local def=action.key and B:FindBuff(action.key)
    if not (def and OTHERS[def.kind]) then return true end -- It cannot be cast on anybody else, whoever is targeted.
  end
  if not A.Text(target) or target=="" then return end
  local wanted=A.Text(action.targetGUID) and action.targetGUID or A.Call(UnitGUID,action.target)
  local id=A.Call(UnitGUID,target); if A.Text(id) and A.Text(wanted) then return id==wanted end
  local current=A.Call(UnitGUID,action.target)
  local changed=A.Text(wanted) and A.Text(current) and current~=wanted
  if changed and not captured then return false end
  if target==action.target then return not changed end
  local have,want=plain(target),captured or plain(B:UnitFullName(action.target)); if not have or not want then return end
  if have==want then return true end
  local first,mine=have:match("^%S+"),want:match("^%S+"); local short=not have:find(" ")
  if first==mine and not short and want:find(" ") then return false end -- Same first name, another surname.
  local shared,raid=false,A.Call(IsInRaid)==true
  local function other(unit)
    local name=(changed or unit~=action.target) and plain(B:UnitFullName(unit)); if not name then return end
    local guid=A.Call(UnitGUID,unit); if A.Text(guid) and guid==wanted then return end
    if name:match("^%S+")==mine then shared=true end
    return name==have or short and name:match("^%S+")==have
  end
  local found=false
  for _,unit in ipairs({"player","target","mouseover","focus","pet"}) do found=other(unit) or found end
  for i=1,raid and 40 or 4 do found=other((raid and "raid" or "party")..i) or found end
  if first==mine then return shared and "unclear" or true end
  if found then return false end
  return "unclear"
end
local function asked(self,action)
  local name=action.target and (not A.Text(action.targetGUID) or A.Call(UnitGUID,action.target)==action.targetGUID)
    and plain(B:UnitFullName(action.target))
  return {key=identity(action),cast=castOf(self,action),action=action,at=GetTime(),recipient=name}
end
-- Only a click that was checked and really casts is remembered, and only until its cast has started or failed.
-- The click before it is kept as well, for a cast that starts late.
local function noteClick(self)
  local a=self.button.casting; self.button.casting=nil
  if a and not a.nearby then
    if a.id then nearby[a.id]=nil end
    live.prior=live.click; live.click=asked(self,a)
  end
end
-- A Nearby row, binding or macro can cast the same spell as the lead card.
-- Keep that origin separate even if the client omits the target or SENT event.
function B:NoteNearbyCardCast(action)
  if not self:CardsOn() or not A.Number(action.id) then return end
  local now=GetTime()
  for id,q in pairs(nearby) do if now-q.at>=2 then nearby[id]=nil end end
  nearby[action.id]=asked(self,action)
end
local function fromNearby(spell,target)
  local q=nearby[spell]; if not q then return false end
  if GetTime()-q.at>=2 then nearby[spell]=nil; return false end
  return sameName(target,q.action,q.recipient)~=false
end
local function noteCast(guid,key)
  local now=GetTime(); for g,c in pairs(casts) do if now-c.at>15 then casts[g]=nil end end
  casts[guid]={key=key,at=now}; return casts[guid]
end
-- A cast starts. After a click on BuffTap it is the clicked action. A cast from an action bar only counts
-- when it is the same spell on the same player.
local function started(self,target,guid,spell)
  if not A.Text(guid) or not A.Number(spell) then return end
  live.starts=true
  if fromNearby(spell,target) then noteCast(guid); nearby[spell]=nil; return end
  local q,key,now=live.click,nil,GetTime()
  local function fits(c) if c and c.cast==spell and now-c.at<1 then return sameName(target,c.action,c.recipient),true end end
  local prior=live.prior; local same,recent=fits(q); local before,earlier=fits(prior)
  if before==true and same~=true or not recent and earlier and before~=false then key=prior.key; live.prior=nil -- The click before this one started late.
  -- A name in another form still counts, unless it is certainly somebody else.
  elseif recent and same~=false then key=q.key; live.click=nil; if prior and prior.key==key then live.prior=nil end
  elseif self.action and not self.action.manual and not self.action.nearby then
    q=asked(self,self.action); local same=sameName(target,q.action)
    if q.cast==spell and (same==true or same==nil and q.action.target=="player") then key=q.key end
  end
  noteCast(guid,key)
  -- SENT may beat both the visual lift and the previous spell's success.
  -- Only finish the matching presentation. SENT never counts as a success.
  local c=live.main
  if key and c and c.key==key and c.entry and c.entry.button==self.button then
    if live.left and live.left.entry.key~=key then live.left.superseded=true end
    if live.covered then
      for i=#moves,1,-1 do
        if moves[i].promote or moves[i].followLift then settle(table.remove(moves,i)) end
      end
      self:RevealCardNow()
    end
    if c.moving then
      for i=#moves,1,-1 do
        local m=moves[i]
        if m.card==c or m.gone and (m.words or m.card.kind=="Main") then
          m.gleam=nil; settle(table.remove(moves,i))
        end
      end
      clickable()
    end
  end
end
local function credit(self,key)
  local c,left,now=live.lead,live.left,GetTime()
  if c and c.key==key then self:StopCardMagic(); c.castAt=now
  elseif key==live.ghost then return -- The same card was used twice before it left.
  elseif left and left.entry.key==key then live.left=nil; if not left.superseded and now-left.at<1 then replay(self,left) end
  elseif big() and self:CardMotion()=="full" then self:StopCardMagic(); live.heard=live.heard or {}; for k,at in pairs(live.heard) do if now-at>=RECENT then live.heard[k]=nil end end; live.heard[key]=now end
end
local function failed(guid,spell)
  if A.Text(guid) and casts[guid] then casts[guid]=nil; return end
  -- When starts are reported, a failure without one can belong to an older cast.
  if not live.starts and live.click and A.Number(spell) and live.click.cast==spell then live.click=nil end
end
-- The game confirmed a cast. Each one counts once.
local function confirmed(self,guid,spell)
  local cast=A.Text(guid) and casts[guid] or nil
  if cast then
    if cast.done then return end
    cast.done=true; if cast.key then credit(self,cast.key) end
    return
  end
  if A.Text(guid) then noteCast(guid).done=true end
  if fromNearby(spell) then nearby[spell]=nil; return end
  -- Its start was not reported: the last click decides, then the card on screen.
  local q,c,left=live.click,live.lead,live.left
  if not q or q.cast~=spell then q=live.prior end
  if q and q.cast==spell and GetTime()-q.at<(live.starts and 1 or 12) then if q==live.click then live.click=nil else live.prior=nil end; credit(self,q.key)
  elseif live.starts then return -- This client reports starts, so a cast without one was not BuffTap's.
  elseif c and c.entry and c.entry.cast==spell then credit(self,c.key)
  elseif left and left.entry.cast==spell then credit(self,left.entry.key) end
end

local function draw(self,main,rows,more,ax,ay,open)
  local scale,alpha,motion=fitScale(),self.db.cardOpacity,self:CardMotion()
  local size=rowSize(rows,scale)
  -- Same cards in the same places: only their text changed, so a running move is left alone.
  local style=styleKey("Main").."/"..styleKey("Row"); if live.style~=style then live.style=style; if live.main and live.main.gleam then live.main.gleam:Hide() end end
  local parts={ax,ay,scale,alpha,style,tostring(big()),self.db.cardAlign,self.db.cardGrow,more,tostring(open),self:GameplayStrata("buff"),main and main.key or "-"}
  for _,e in ipairs(rows) do parts[#parts+1]=e.key end
  local signature=table.concat(parts,"|")
  if live.motion~=motion then
    finish(); self:StopCardMagic(); live.motion=motion
    if motion=="full" then self:WarmCardMagic(self:CardFrame(nil,"Main")[1]) end
    if live.more then fadeLabel(live.more,live.more.to or 0,true) end; if live.main and live.main.gleam then live.main.gleam:Hide() end
  end
  if live.main then layer(live.main) end; for _,c in ipairs(live.rows) do layer(c) end
  if live.signature==signature then
    if main then dress(live.main,main,scale) end
    for i,e in ipairs(rows) do dress(live.rows[i],e,scale,size) end
    return
  end
  -- A raid can change the list faster than it can be animated. After half a second of that, changes are
  -- shown at once until it is calm again, so clicks are never held back for long. The exit of a card that was
  -- cast is not part of that: it holds nothing back, so it always plays.
  local now=GetTime(); if #moves==0 then live.busy=nil end
  local interrupted=live.busy~=nil and now-live.busy>.5
  local restless=interrupted or live.calm~=nil and now<live.calm; if restless then live.calm=now+1 end
  finish(); if restless then live.busy=nil end
  -- The animation belongs to one place and one look.
  local where=table.concat({ax,ay,scale,alpha,style,tostring(big()),self:GameplayStrata("buff")},"|")
  if live.where~=where then self:StopCardMagic() end; live.where=where; live.at={ax,ay,scale,alpha}
  live.signature=signature
  local still=motion=="off" or restless; local slide=motion=="full" and not still
  -- One story: the used card fades first, then everything below moves up together at one speed.
  -- Keep lettering at its native size throughout the handoff.
  local LIFT,OUT,NEXT=.32,.12,.015
  local old={}; for _,c in ipairs(live.rows) do old[c.key]=c end
  -- A fresh reminder can arrive while the last card is still dissolving.
  if main and not live.main and live.ghost then self:StopCardMagic() end
  local oldMain=live.main; local risen=main and old[main.key]; local magic=false
  -- Large card.
  if oldMain and (not main or oldMain.key~=main.key) then
    live.main=nil; live.magic=nil
    -- It only flashes when the game confirmed a cast; a card can also leave because someone else buffed you.
    local cast=wasCast(oldMain); live.left=not cast and oldMain.entry and {entry=oldMain.entry,card=oldMain,at=now} or nil
    -- The next card was replaced before it could be read: the new one takes its place under the old card.
    local hidden=not cast and live.covered and self:CardMagicRunning()
    if motion=="full" and cast then magic=dissolve(self,oldMain,main,ax,ay,scale,alpha) end
    if magic then -- It is drawn, and handed back, by the animation.
    elseif hidden then give(oldMain); magic=true
    elseif still then give(oldMain)
    else
      if slide then move(oldMain,oldMain.x,oldMain.y+9*scale,scale,0,OUT,cast and .05 or 0,true,cast) else move(oldMain,oldMain.x,oldMain.y,scale,0,.16,0,true) end
    end
  end
  local gone=not main and live.lead; for _,e in ipairs(rows) do if gone and gone.key==e.key then gone=nil end end
  local begin=(oldMain and live.main==nil or gone and slide) and .10 or 0
  if main then
    local c=live.main
    if c then dress(c,main,scale); place(c,ax,ay,scale,alpha); if live.covered and live.magic==c then c:SetAlpha(alpha*(live.part or 0)) end
    else
      c=take("Main"); live.main=c; c.key=main.key; c.castAt=nil; c.since=GetTime(); dress(c,main,scale); local wait=begin
      if magic then place(c,ax,ay,scale,alpha); c:SetAlpha(alpha*(live.part or 0)); live.magic=c
      elseif still or (not oldMain and live.alert==main.key) then place(c,ax,ay,scale,alpha)
      elseif slide and risen then place(c,ax,risen.y,scale,0); move(c,ax,ay,scale,alpha,LIFT,wait,nil,nil,.22,.65); moves[#moves].gleam=true
      else place(c,ax,ay-(slide and 10*scale or 0),scale,0); move(c,ax,ay,scale,alpha,.22,wait) end
    end
    c:Show()
  end
  -- Small cards. A row that becomes the large card rides up with it and hands over on the way.
  if risen then
    old[main.key]=nil
    if still or not slide then give(risen)
    elseif magic then
      -- Finish within the existing reveal window. The next spell is
      -- already armed and its real card stays in the final click position.
      local x,w=iconOffset("Main"); local rx,rw=iconOffset("Row")
      local span=live.liftTime or .18
      local delay=span*(span>.2 and .40 or .20)
      move(risen,ax+x*scale,ay,scale,0,span-delay,delay,true,nil,.40,1)
      local m=moves[#moves]; m.words=true; m.promote=true; m.offset=rx
      m.growth=math.min(.78,math.max(0,w/rw-1))
    else
      -- Its words go first, so the same name is never readable twice; its panel stays until the large one covers it.
      move(risen,risen.x,ay,scale,0,LIFT,begin,true,nil,.35,.7); moves[#moves].words=true
    end
  end
  local cards={}
  for i,e in ipairs(rows) do local c=old[e.key]; if c then old[e.key]=nil else c=take("Row"); c.key=e.key; c.fresh=true end; cards[i]=c end
  for _,c in pairs(old) do if still then give(c) 
    else local cast=c==gone and c.castAt and GetTime()-c.castAt<1.5; move(c,c.x,c.y,scale,0,.16,cast and .05 or 0,true,cast) end end
  for i,e in ipairs(rows) do
    local c=cards[i]; local dx,dy=rowOffset(i,scale); local x,y=ax+dx,ay+dy
    dress(c,e,scale,size)
    if c.fresh then
      c.fresh=nil
      if still or (not main and i==1 and live.alert==e.key) then place(c,x,y,scale,alpha) else place(c,x,y-(slide and 8*scale or 0),scale,0); move(c,x,y,scale,alpha,.2,begin+(begin>0 and .1 or 0)+i*NEXT) end
    elseif slide and (math.abs(c.x-x)>.5 or math.abs(c.y-y)>.5) then
      -- Let the leading row leave its slot before the others follow it.
      if magic and risen and live.liftTime and live.liftTime>.2 then
        move(c,x,y,scale,alpha,live.liftTime*.48,live.liftTime*.52)
        moves[#moves].followLift=true
      else move(c,x,y,scale,alpha,LIFT,begin+(risen and i*NEXT or 0)) end
    else place(c,x,y,scale,alpha) end
    c:Show()
  end
  live.rows=cards
  -- How many more are waiting.
  if more>0 then
    local f=live.more
    if not f then f=CreateFrame("Frame",nil,UIParent); f:Hide(); f.at=0
      -- It lists what is waiting but lets clicks through to the game.
      f:EnableMouse(type(f.SetMouseClickEnabled)=="function"); if f.SetMouseClickEnabled then f:SetMouseClickEnabled(false) end
      f:SetScript("OnEnter",function(s)
        if not GameTooltip or not s.names or #s.names==0 then return end
        GameTooltip:SetOwner(s,"ANCHOR_RIGHT"); GameTooltip:SetText(B:Text("Also waiting"))
        for _,name in ipairs(s.names) do GameTooltip:AddLine(name,.94,.93,.88) end
        GameTooltip:Show()
      end)
      f:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
      f.text=f:CreateFontString(nil,"OVERLAY"); f.text:SetAllPoints(); live.more=f end
    local dx,dy=rowOffset(#rows,scale); local _,rh=bodySize("Row"); local side=self.db.cardGrow=="above" and 1 or -1
    if #rows==0 then dx,dy=0,select(2,bodySize(lead()))/2*scale*side; rh=0 end
    f:SetFrameStrata(self:GameplayStrata("buff")); local size=labelSize(scale); f:SetSize(size*6,size+6); local near=#rows>0 and "Row" or lead(); setFont(near,f.text,size,mini(near) and "OUTLINE" or nil); f.text:SetText("+"..more..(open and "+" or "")); 
    -- This label lies on the game world, not on a card, so the card's background does not matter to it.
    local r,g,b=unpack(GOLD); if mini(near) then r,g,b=B:CardAccent(near); r,g,b=readable(r,g,b,4.5,0) end; f.text:SetTextColor(r,g,b)
    f:ClearAllPoints(); f:SetPoint("CENTER",UIParent,"CENTER",ax+dx,ay+dy+side*(rh/2*scale+size/2+6)); fadeLabel(f,alpha,still)
  elseif live.more then fadeLabel(live.more,0,still) end
end

-- ---------- Buttons under the cards ----------
local function sources(self,fn)
  if self.button then fn(self.button) end
  if self.manualThanksButton then fn(self.manualThanksButton) end
  for _,b in ipairs(self.queueButtons or {}) do fn(b) end
  if self.manualConsumableHolder then fn(self.manualConsumableHolder) end
  if self.campReminderIcon then fn(self.campReminderIcon) end
  if self.supplyBadge then fn(self.supplyBadge) end
end
local function silence(f) f:SetAlpha(0) end
-- Everything that can be clicked, one by one.
local function eachButton(self,fn)
  sources(self,function(f) if f~=self.manualConsumableHolder then fn(f) end end)
  for _,b in ipairs(self.manualConsumableButtons or {}) do fn(b) end
  -- Feeding a pet uses a second button on top of the main one. It lives and dies with the large card.
  if self.petFeedButton then fn(self.petFeedButton) end
end
local function cardOf(b)
  if b==B.petFeedButton then b=B.button end
  if live.main and live.main.entry and live.main.entry.button==b then return live.main end
  for _,c in ipairs(live.rows) do if c.entry and c.entry.button==b then return c end end
end
local function lay(b,x,y,w,h) b:SetSize(w,h); b:ClearAllPoints(); b:SetPoint("CENTER",UIParent,"CENTER",x,y) end
-- What a button would do if it were clicked now. A card is only clickable while this is what it shows.
local function doing(b)
  if not b:IsShown() then return end
  if b==B.manualThanksButton then return b.entry and "thanks:"..tostring(b.entry.guid) end
  if b==B.campReminderIcon then return "camp" elseif b==B.supplyBadge then return "supply" end
  local a=b.action
  if b==B.button then
    if B.nearbyQuietAction then return end
    a=B.action; if not a then return B.manaWaitVisible and "wait" or nil end
  elseif b.entry then return "click:"..tostring(b.entry.family and b.entry.family.key)..":"..tostring(b.entry.item and b.entry.item.id)..":"..tostring(b.entry.name) end
  return a and identity(a)..":"..tostring(a.itemID or a.id)..":"..tostring(a.name) or nil
end
-- Says where every button is and whether it takes the mouse. Anything that moved or woke a button on its
-- own is overruled in the same moment, so there is never a click area without its card. Not in combat.
function assertClicks(self)
  -- Under a dissolving card the next large one is already in its final place, so it does not wait for the rest.
  local running=self:CardMagicRunning(); local covered=running and live.covered and live.main and live.main.entry and live.main.entry.button
  local still=#moves==0; local early=not still and live.magic~=nil and live.magic==live.main and live.main.entry or nil
  eachButton(self,function(b)
    local at=placed[b]; if at then lay(b,at[1],at[2],at[3],at[4]) end
    local by=b; if b==self.petFeedButton then by=self.button; at=placed[by] end
    b:EnableMouse(covered~=by and (still or early~=nil and early.button==by) and at~=nil and at.shows~=nil and at.shows==doing(by))
  end)
end

local function sync(self)
  self:CancelTimer("cards-sync")
  if not self.db or not self:CardsOn() then return end
  if A.Combat() then if not live.expiry then self:HideCards() end; return end
  placed={}
  if self.editModeActive then self:HideCards(); sources(self,silence); eachButton(self,function(b) b:EnableMouse(false) end); return end
  live.expiry=nil; sources(self,silence)
  local main=mainEntry(self); local all=rowEntries(self,main); local rows,more,names={},all.more or 0,{}
  local waiting=self.cardWaiting
  if not main and not self.action and waiting and self.reason=="waiting for cooldown"
    and self.db.enabled and not self.nearbyQuietAction and not (self.SpecUnresolved and self:SpecUnresolved())
    and waiting[1].untilTime>GetTime() then
    main=waiting[1]
    for i=2,#waiting do
      if waiting[i].untilTime>GetTime() then all[#all+1]=waiting[i] end
    end
  end
  local first,skip=main,main and main.key
  local limit=fitting(self.db.cardRows); local scale=fitScale()
  -- Cards you can click get a place first. Cards that only show what comes later use what is left.
  local keep,used={},0
  if first and not big() then
    -- Small cards only: what the key does now leads the list. A small card has one line, so the name of
    -- somebody else, or the hand a weapon buff goes on, is shown on its right.
    if (first.who or "")~="" then first.count=(first.count or "")=="" and first.who or first.who.."  "..first.count end
    first.primary=true; main=nil; rows[1]=first; used=1; limit=math.max(1,limit)
  end
  for pass=1,2 do for _,e in ipairs(all) do
    if used<limit and (e.button==nil)==(pass==2) and e.key~=skip then keep[e]=true; used=used+1 end
  end end
  for _,e in ipairs(all) do
    if keep[e] then rows[#rows+1]=e
    elseif e.key~=skip then more=more+1; names[#names+1]=e.title end
  end
  for _,name in ipairs(all.names or {}) do names[#names+1]=name end
  -- More kinds of buff are missing than the queue looks up.
  if all.beyond then more=more+1 end
  local ax,ay=anchor(#rows,more>0); local mw,mh=bodySize("Main"); local rw,rh=bodySize("Row")
  if main and main.button then placed[main.button]={ax,ay,mw*scale,mh*scale,shows=doing(main.button)} end
  for i,e in ipairs(rows) do if e.button then local dx,dy=rowOffset(i,scale); placed[e.button]={ax+dx,ay+dy,rw*scale,rh*scale,shows=doing(e.button)} end end
  draw(self,main,rows,more,ax,ay,all.beyond)
  if live.more then live.more.names=names end
  assertClicks(self)
  local now=main and live.main or first and live.rows[1] or nil
  if live.lead~=now then
    if live.lead and live.lead~=live.main then hideTimer(live.lead) end
    -- A small card that moves up to the front starts its own wait for the cooldown.
    live.lead=now; if now and not main then now.since=GetTime(); now.castAt=nil end
  end
  if now then setTimer(now,first.timer) end
  if live.alert then
    if now and now.entry.button==self.button and now.key==live.alert then visibleAlert()
    else live.alert=nil end
  end
  self:CancelTimer("cards-clock")
  if first and first.ticking then self:StartTimer("cards-clock",1,function() if not A.Combat() then B:SyncCards() end end) end
end
-- If drawing ever fails, no click area is left behind.
function B:SyncCards()
  local ok,err=pcall(sync,self); if ok then return end
  if not A.Combat() then placed={}; eachButton(self,function(b) b:EnableMouse(false) end) end
  -- Cleaning up must never hide the error that made it necessary.
  pcall(purge,self); error(err,0)
end
-- Something changed outside a full refresh: hide the icons now, redraw once this frame is over.
function B:StaleCards()
  if not self.db or not self:CardsOn() then return end
  if not A.Combat() then sources(self,silence); assertClicks(self) end
  if not self.timers["cards-sync"] then self:StartTimer("cards-sync",0,function() B:SyncCards() end) end
end
local watched,hovered=setmetatable({},{__mode="k"}),setmetatable({},{__mode="k"})
local function watch(self)
  sources(self,function(f)
    if watched[f] then return end
    watched[f]=true; f:HookScript("OnHide",function() if not A.Combat() then B:StaleCards() end end)
  end)
  -- The button's own highlight is invisible, so its card lights up instead.
  eachButton(self,function(b)
    if hovered[b] then return end
    hovered[b]=true
    if b==self.button then b:HookScript("PreClick",function() if B:CardsOn() and not A.Combat() then noteClick(B) end end) end
    b:HookScript("OnEnter",function(s) if B:CardsOn() and #moves==0 then local c=cardOf(s); if c then flash(c,.45) end end end)
    b:HookScript("OnLeave",function(s) if B:CardsOn() and #moves==0 then local c=cardOf(s); if c then flash(c,0) end end end)
  end)
end
for _,name in ipairs({"Commit","ShowManaWait","ApplyReminderVisibility","UpdateBuffQueue","UpdateManualConsumables","UpdateManualThanks","HideManualThanks","UpdateCamping","UpdateCampLabel","UpdateSupplyBadge"}) do
  local original=B[name]
  B[name]=function(self,...)
    if (name=="UpdateCamping" or name=="UpdateCampLabel") and not self:ModuleOn("camping") then return end
    local result=original(self,...)
    if self.db and self:CardsOn() and not A.Combat() then watch(self); self:StaleCards() end
    return result
  end
end
-- Icon effects belong to the icons.
local effect=B.ApplyIconEffect
function B:ApplyIconEffect(frame,enabled,settings)
  if self.db and self:CardsOn() and frame and (frame==self.button or frame==self.campReminderIcon or frame==self.supplyBadge) then self:StopIconEffect(frame); return end
  return effect(self,frame,enabled,settings)
end
-- The stack always looks for what comes next, whatever the icon row's own switch says.
local queue=B.BuffQueueEnabled
function B:BuffQueueEnabled()
  if self.db and self:CardsOn() then return self.db.enabled==true and self.db.cardRows>0 end
  return queue(self)
end
-- The combat cleanse icon and frames are a module of their own and keep their own layer.
local strata=B.GameplayStrata
function B:GameplayStrata(kind)
  if self.db and self:CardsOn() and kind~="nearby" and kind~="cleanse" then return self.db.cardOnTop==true and "DIALOG" or "LOW" end
  return strata(self,kind)
end
B:RegisterRefreshHook("after",function(self) if self.db and self:CardsOn() then self:SyncCards() end end)

-- ---------- Combat expiry warning ----------
-- Plain frames, so this card can appear and change in combat.
local expiry=B.UpdateCombatExpiryFrame
function B:UpdateCombatExpiryFrame()
  expiry(self)
  if not self.db or not self:CardsOn() then return end
  local f=self.combatExpiryFrame; if f then f:SetAlpha(0) end
  local first=self.combatExpiryActive and self.combatExpiryActive[1]
  if not f or not f:IsShown() or not first then if live.expiry then self:HideCards() end; return end
  local scale=fitScale()
  if not live.expiry then self:HideCards() end
  local left=first.expiresAt-GetTime(); local n=#self.combatExpiryActive
  local e={key="expiry",primary=true,scene=self:CardScene(first),icon=first.icon,title=first.name or "?",count=(left>0 and math.ceil(left).."s" or "?")..(n>1 and " +"..(n-1) or ""),dim=left<=0,
    detail=left>0 and self:Text("Expires soon (estimate)") or self:Text("May have expired (estimate)")}
  -- A small card has no room to say that the time is an estimate, so it gets a sign for it.
  local kind=lead(); if kind=="Row" then e.count="~"..e.count end
  if live.main and live.main.kind~=kind then give(live.main); live.main=nil end
  local x,y=anchor(0,false); local c=live.main
  if not c then c=take(kind); c.key="expiry"; live.main=c end
  dress(c,e,scale,kind=="Row" and rowSize({e},scale) or nil); place(c,x,y,scale,self.db.cardOpacity); c:Show(); live.expiry=true
end
local cancelExpiry=B.CancelCombatExpiry
function B:CancelCombatExpiry(...)
  cancelExpiry(self,...); if live.expiry then self:HideCards() end
end

-- ---------- Previews ----------
-- A small stack drawn inside another plain frame: settings, the update popup and Move reminders.
local function preview(self,parent,scale,rows)
  local p=parent.cardPreview
  if not p then p={rows={}}; parent.cardPreview=p; p.main=newCard("Main",parent) end
  local d=self.db; local name,icon,scene="Power Word: Fortitude",135987,"Spell-fort"
  local list=self:ClassList()
  for _,b in ipairs(type(list)=="table" and list or {}) do
    local id=b.ranks and b.ranks[1]; local spell=id and A.Call(C_Spell and C_Spell.GetSpellName,id)
    if A.Text(spell) then name,icon,scene=spell,self:IconFor(nil,id),self:CardScene(b); break end
  end
  local samples={{scene="Food",icon="Interface\\Icons\\INV_Misc_Food_15",title=self:Text("Food"),count="×20"},{scene="Flask",icon="Interface\\Icons\\INV_Potion_62",title=self:Text("Flask"),count="×3"}}
  local first={scene=scene,icon=icon,title=name,detail=A.Call(UnitName,"player") or "",count="45s"}
  local shown={}; if not big() then first.primary=true; shown[1]=first; rows=rows+1 end
  for i=#shown+1,rows do shown[i]=samples[big() and i or i-1] end
  local y=0
  if rows>0 then
    -- Centre the whole stack in its space.
    local dy=select(2,rowOffset(rows,scale)); local reach=math.abs(dy)+select(2,bodySize("Row"))*scale/2
    y=(reach-select(2,bodySize(lead()))*scale/2)/2*(dy<0 and 1 or -1)
  end
  local timer={start=GetTime()-15,duration=60,drain=true,loop=true}
  if big() then dress(p.main,first,scale); place(p.main,0,y,scale,d.cardOpacity,parent); setTimer(p.main,timer); p.main:Show() else p.main:Hide() end
  local size=rowSize(shown,scale)
  for i=1,3 do
    local c=p.rows[i]
    if i<=rows then
      if not c then c=newCard("Row",parent); p.rows[i]=c end
      local dx,dy=rowOffset(i,scale); dress(c,shown[i],scale,size); place(c,dx,y+dy,scale,d.cardOpacity,parent); if i==1 and not big() then setTimer(c,timer) else hideTimer(c) end; c:Show()
    elseif c then c:Hide() end
  end
end
function B:HideCardPreview(parent)
  local p=parent.cardPreview; if not p then return end
  p.main:Hide(); for _,c in pairs(p.rows) do c:Hide() end
end
function B:CardPreview(parent,scale,frame,rows)
  local before=self.cardFrameOverride; self.cardFrameOverride=frame
  local ok,err=pcall(preview,self,parent,scale,rows or 0)
  self.cardFrameOverride=before
  if not ok then error(err,0) end
end

-- Settings only. The intro and mover keep their static illustrations.
do
local function samples()
  local list={}
  for _,b in ipairs(B:ClassList()) do
    if not b.singleKey then
      local id=b.ranks and b.ranks[1]
      local name=id and A.Call(C_Spell and C_Spell.GetSpellName,id)
      list[#list+1]={title=A.Text(name) and name or b.name,icon=B:IconFor(nil,id,b.icon),
        scene=B:CardScene(b),key=b.key}
    end
  end
  return list
end

-- Fit the entire texture, including the portions outside the text/body box.
local function fit(parent,n)
  local left,right,bottom,top=0,0,0,0
  local function include(kind,x,y)
    local k=KIND[kind]
    local w,h=(k.w+extraOf(kind))*k.unit/2,k.h*k.unit/2
    left=math.min(left,x-w); right=math.max(right,x+w)
    bottom=math.min(bottom,y-h); top=math.max(top,y+h)
  end
  if big() then include("Main",0,0) end
  for i=1,n do include("Row",rowOffset(i,1)) end
  local limit=math.min((parent:GetWidth()-8)/(right-left),(parent:GetHeight()-12)/(top-bottom))
  -- Keep typical sizes true to scale. Reserve a little headroom so the
  -- upper half of the Size slider still visibly changes a tall stack.
  local size=B.db.cardScale
  local knee=limit*.8
  local s=size
  if limit<1.8 and size>knee then s=knee+(size-knee)*(limit-knee)/(1.8-knee) end
  return s,-(left+right)*s/2,-(bottom+top)*s/2
end

local function render(parent,p)
  local d=B.db
  local n=math.min(2,d.cardRows,#p.list-1)+(big() and 0 or 1)
  local s,x,y=fit(parent,n)
  local e=p.list[p.index]
  local first={scene=e.scene,title=e.title,icon=e.icon,detail=A.Call(UnitName,"player") or "",count="45s",primary=true}
  local timer={start=GetTime()-15,duration=60,drain=true,loop=true}
  if big() then
    dress(p.main,first,s); place(p.main,x,y,s,d.cardOpacity,parent); setTimer(p.main,timer); p.main:Show()
  else p.main:Hide() end
  local shown={}
  for i=1,n do
    local offset=big() and i or i-1
    shown[i]=offset==0 and first or p.list[(p.index-1+offset)%#p.list+1]
  end
  local size=rowSize(shown,s)
  for i=1,3 do
    local c=p.rows[i]
    if i<=n then
      if not c then c=newCard("Row",parent); p.rows[i]=c end
      local dx,dy=rowOffset(i,s)
      dress(c,shown[i],s,size); place(c,x+dx,y+dy,s,d.cardOpacity,parent)
      if not big() and i==1 then setTimer(c,timer) else hideTimer(c) end
      c:Show()
    elseif c then c:Hide() end
  end
  p.n=n; p.front=big() and p.main or p.rows[1]
end

local function stop(parent)
  local p=parent.cardPreview
  if not p then return end
  parent:SetScript("OnUpdate",nil)
  if p.fx then p.fx:StopCardMagic() end
  if p.old then p.old:Hide() end
  for _,c in ipairs(p.waiting) do c:Hide() end
  p.key=nil; p.elapsed=nil
end

local function advance(parent,p)
  local front=p.front
  local full=p.motion=="full" and front==p.main
  if full then
    if not p.old or p.old.spoiled then
      p.old=newCard("Main",parent); p.old:SetFrameLevel(parent:GetFrameLevel()+4)
    end
    local c=p.old
    dress(c,front.entry,front.s); place(c,front.x,front.y,front.s,front.a,parent)
    words(c,1); flash(c,0); c:Show()
  end
  -- Keep the outgoing queue visible while the large card clears.
  p.rows,p.waiting=p.waiting,p.rows
  p.index=p.index%#p.list+1
  render(parent,p)
  p.elapsed=0; p.sweep=false
  if full then
    p.fx=p.fx or B:NewCardPreviewRenderer(parent)
    local c=p.old
    local f,w,h,pad,icon,accent=effectGeometry(B,c)
    p.effect=p.effect%5+1
    p.sweep=p.fx:PlayCardMagic({card=c,textures=pieces(c),x=c.x,y=c.y,scale=c.s,alpha=c.a,
      width=w,height=h,pad=pad,iconX=icon,style=f[1],accent=accent,time=1.35,handoff=1.1,kind=p.effect,
      words=function(a) words(c,a) end,light=function(a) flash(c,a) end,done=function() c:Hide() end,
      reveal=function() end})
    if not p.sweep then c:Hide() end
  end
end

local function update(parent,dt)
  local p=parent.cardPreview
  p.clock=p.clock+dt
  if p.clock>=3.6 then
    -- This frame's elapsed time belonged to the previous sample.
    p.clock=0; advance(parent,p); dt=0
  end
  if not p.elapsed then return end
  p.elapsed=p.elapsed+dt
  local full=p.motion=="full"
  local t=math.min(1,math.max(0,(p.elapsed-(p.sweep and .53 or 0))/(full and .57 or .32)))
  t=t*t*(3-2*t)
  local function land(c,dx,dy)
    c:SetAlpha(c.a*t)
    if full then
      c:ClearAllPoints(); c:SetPoint("CENTER",parent,"CENTER",(c.x+dx*(1-t))/c.s,(c.y+dy*(1-t))/c.s)
    end
  end
  -- Move each old row toward its new slot. The next buff dissolves
  -- into its full-size counterpart, with the same timing in both directions.
  for i=1,p.n do
    local old=p.waiting[i]
    local target=big() and (i==1 and p.front or p.rows[i-1]) or p.rows[math.max(1,i-1)]
    if full then
      local x=old.x+(target.x-old.x)*t
      local y=old.y+(target.y-old.y)*t
      old:ClearAllPoints(); old:SetPoint("CENTER",parent,"CENTER",x/old.s,y/old.s)
    end
    old:SetAlpha(old.a*(1-t))
    if t>=1 then old:Hide() end
  end
  local dx,dy=0,0
  if big() and p.n>0 then dx,dy=rowOffset(1,p.front.s) end
  land(p.front,dx*.25,dy*.5)
  for i=1,p.n do
    local c=p.rows[i]
    if c~=p.front then
      local _,nextY=rowOffset(i+1,c.s); local _,nowY=rowOffset(i,c.s)
      land(c,0,nextY-nowY)
    end
  end
  if t>=1 then p.elapsed=nil end
end

function B:ShowCardDemo(parent)
  local p=parent.cardPreview
  if not p then
    p={main=newCard("Main",parent),rows={},waiting={},effect=0}; parent.cardPreview=p
    if parent.SetClipsChildren then parent:SetClipsChildren(true) end
    parent:HookScript("OnHide",stop)
    parent:HookScript("OnShow",function(frame) if B:CardsOn() then B:ShowCardDemo(frame) end end)
  end
  local d=self.db
  local key=table.concat({styleKey("Main"),styleKey("Row"),self:CardMotion(),d.cardOpacity,
    d.cardScale,d.cardRows,d.cardTimer,d.cardGrow,d.cardAlign,tostring(big()),tostring(self.db),A.Class("player") or ""},";")
  if p.key==key then return end
  stop(parent)
  p.list=samples()
  if #p.list==0 then self:HideCardPreview(parent); return end
  p.key=key; p.motion=self:CardMotion(); p.index=1; p.clock=1.8
  render(parent,p)
  if p.motion~="off" then parent:SetScript("OnUpdate",update) end
end
end

-- ---------- The one switch ----------
-- Runs before a refresh whenever the style differs from what is on screen, so loading a profile
-- that uses the other style works like pressing the switch.
local shownStyle="icons"
B:RegisterRefreshHook("before",function(self)
  if not self.db or A.Combat() or shownStyle==self.db.reminderStyle then return end
  shownStyle=self.db.reminderStyle; self:HideCards(); self:CancelTimer("cards-sync")
  -- Every icon is laid out again from its own saved settings, which Cards never changes.
  self.appearance=nil; if self.manualThanksButton then self.manualThanksButton.layoutKey=nil end
  for _,f in ipairs({self.button or false,self.campReminderIcon or false,self.supplyBadge or false}) do if f then
    f.buffTapEffectKey=nil
    if f.dragging then f:StopMovingOrSizing(); f.dragging=nil; f.dragged=nil end
  end end
  placed={}; eachButton(self,function(b) b:EnableMouse(true) end)
  self:ApplyGameplayLayers()
  if self.combatExpiryFrame then self.combatExpiryFrame:SetFrameStrata(self:GameplayStrata("buff")) end
  self:UpdateCamping(); self:UpdateSupplyBadge()
end)
function B:SetReminderStyle(style)
  if A.Combat() or not self.db or (style~="icons" and style~="cards") then return false end
  local d=self.db; if d.reminderStyle==style then return true end
  if style=="cards" then if not A.Number(d.cardX) or not A.Number(d.cardY) then d.cardX,d.cardY=d.x,d.y end end
  if self.EndCardColor then self:EndCardColor() end
  d.reminderStyle=style; self:NormalizeCards(); self:Refresh(false)
  if self.UpdateCardOptions then self:UpdateCardOptions(true) end
  return true
end

local events=CreateFrame("Frame"); B.cardEvents=events
events:RegisterEvent("PLAYER_REGEN_DISABLED"); events:RegisterEvent("PLAYER_REGEN_ENABLED"); events:RegisterEvent("UI_SCALE_CHANGED"); events:RegisterEvent("DISPLAY_SIZE_CHANGED")
for _,name in ipairs({"UNIT_SPELLCAST_SENT","UNIT_SPELLCAST_SUCCEEDED","UNIT_SPELLCAST_FAILED","UNIT_SPELLCAST_INTERRUPTED"}) do if events.RegisterUnitEvent then events:RegisterUnitEvent(name,"player") else events:RegisterEvent(name) end end
events:SetScript("OnEvent",function(_,event,unit,guid,spell,sent)
  if event=="UI_SCALE_CHANGED" or event=="DISPLAY_SIZE_CHANGED" then forget(); era=era+1 end
  if not B.db or not B:CardsOn() then return end
  if event=="PLAYER_REGEN_DISABLED" then if not live.expiry then B:HideCards() end
  elseif event=="UNIT_SPELLCAST_SENT" then -- unit, target, cast, spell
    if A.Text(unit) and unit=="player" and not A.Combat() then started(B,guid,spell,sent) end
  elseif event=="UNIT_SPELLCAST_FAILED" or event=="UNIT_SPELLCAST_INTERRUPTED" then
    if A.Text(unit) and unit=="player" then failed(guid,spell) end
  elseif event=="UNIT_SPELLCAST_SUCCEEDED" then
    -- Only the cast this card asked for makes it flash.
    if A.Text(unit) and unit=="player" and A.Number(spell) and not A.Combat() then
      local ok,err=pcall(confirmed,B,guid,spell)
      if not ok then placed={}; eachButton(B,function(b) b:EnableMouse(false) end); pcall(purge,B); B:StaleCards(); error(err,0) end
    end
  else if event~="PLAYER_REGEN_ENABLED" and not A.Combat() and B.RefreshCardHandle then B:RefreshCardHandle() end; B:StaleCards() end
end)
-- For tests and diagnostics.
function B:CardsState() return live,moves,pool end
function B:CardCastKey(guid) return casts[guid] and casts[guid].key end
