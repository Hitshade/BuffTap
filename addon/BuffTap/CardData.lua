-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
-- Geometry, frames and backgrounds for the Cards reminder style. Data and settings only.
local _,B=...
local A=B.API
B.CardMedia="Interface\\AddOns\\BuffTap\\Media\\Cards\\"
-- Texture pixels measured from the finished art. icon = opening left, top, right, bottom;
-- crest = where text has to stop. First pair: large card. Second pair: small card.
B.CardFrames={
  bufftap={"BuffTap",{127,70,249,190},815,{55,39,108,91},418},
  classic={"Classic",{125,69,243,191},745,{58,40,110,94},404},
  forever={"Forever",{121,68,249,192},761,{57,40,109,91},414},
  warrior={"Warrior",{125,77,240,187},788,{57,40,109,91},413},
  paladin={"Paladin",{127,65,249,187},777,{58,40,107,92},415},
  hunter={"Hunter",{125,65,248,190},792,{61,41,107,89},405},
  rogue={"Rogue",{119,63,254,195},758,{56,39,108,92},420},
  priest={"Priest",{124,68,245,191},783,{56,40,109,93},402},
  shaman={"Shaman",{132,77,246,189},743,{56,40,108,94},409},
  mage={"Mage",{121,73,237,191},699,{55,40,108,91},414},
  warlock={"Warlock",{120,70,247,196},793,{56,39,109,90},413},
  druid={"Druid",{125,71,241,189},764,{58,42,107,91},399},
}
B.CardFrameOrder={"bufftap","minimal","classic","forever","class","druid","hunter","mage","paladin","priest","rogue","shaman","warlock","warrior"}
-- unit = interface units per texture pixel at 100%. a and b are the cuts of the stretched middle.
B.CardKinds={
  Main={w=1024,h=256,a=340,b=680,unit=307/832,scene={262,58,916,198},text=290,bodyW=832,bodyH=184,title=50,sub=30,titleY=108,oneY=128,subY=158,gap=10},
  Row={w=512,h=128,a=140,b=370,unit=167/424,scene={108,35,462,93},text=127,bodyW=424,bodyH=76,title=29,oneY=64,gap=8},
}
B.CardRowExtraStretch=.2
-- Minimal has no art: it is drawn like the settings window, so any size stays sharp. One unit per pixel.
B.CardFrames.minimal={"Minimal",mini=true}
local function minimal(height)
  local f=B.CardFrames.minimal; if f.height==height then return f end
  local mh,rh=math.floor(46*height+.5),math.floor(27*height+.5); local mw,rw=230,170; f.height=height
  f[2]={6,6,mh-6,mh-6}; f[3]=mw; f[4]={4,4,rh-4,rh-4}; f[5]=rw-3
  f.kinds={
    Main={w=mw,h=mh,a=60,b=180,unit=1,text=mh+4,bodyW=mw,bodyH=mh,title=mh*.33,sub=mh*.24,titleY=mh*.31,oneY=mh*.48,subY=mh*.68,line=mh-3,gap=5},
    Row={w=rw,h=rh,a=40,b=140,unit=1,text=rh+4,bodyW=rw,bodyH=rh,title=rh*.43,oneY=rh*.5,line=rh-2,gap=4},
  }
  return f
end
-- Lower edge of each large card's text opening, where the time line runs.
B.CardLine={BuffTap=189,Classic=186,Forever=187,Warrior=190,Paladin=178,Hunter=185,Rogue=190,Priest=187,Shaman=189,Mage=186,Warlock=192,Druid=189}
B.CardScenes={"Buff","Group","Food","Elixir","Flask","Weapon","Poison","Cleanse","Revive","Helper","Place","Camp","Supply","Nearby","Thanks","Wait"}

function B:CardsOn() return self.db~=nil and self.db.reminderStyle=="cards" end
-- Hiding the icon is a choice for Icons. Cards always show what is ready, large or small.
function B:ReminderShown() return self:CardsOn() or self.db.showReminder~=false end
-- The chosen Minimal background, or nil for the settings window's own.
function B:CardColor()
  local r,g,b=tostring(self.db.cardColor):match("^(%x%x)(%x%x)(%x%x)$"); if not r then return end
  return tonumber(r,16)/255,tonumber(g,16)/255,tonumber(b,16)/255
end

local names={bufftap="BuffTap",classic="WoW Classic",forever="WoW Forever",class="My class",minimal="Minimal"}
function B:CardFrameName(key)
  if names[key] then return self:Text(names[key]) end
  local localized=LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[key:upper()]
  return A.Text(localized) and localized or self:Text(B.CardFrames[key][1])
end
function B:CardIsMinimal() return self:CardFrame().mini==true end
function B:CardFrame(key)
  key=key or self.cardFrameOverride or self.db.cardFrame
  if key=="class" then local class=A.Class("player"); key=A.Text(class) and class:lower() or "bufftap" end
  if key=="minimal" then return minimal(self.db and self.db.cardHeight or 1) end
  return B.CardFrames[key] or B.CardFrames.bufftap
end

local function consumable(key)
  if not A.Text(key) then return "Elixir" end
  if key:match("^food") then return "Food" elseif key:match("^flask") then return "Flask" end
  return "Elixir"
end
-- Which painted background suits an action.
function B:CardScene(action)
  local source=action.source
  if source=="consumable" then return consumable(action.familyKey) end
  if source=="weapon-reminder" then return A.Class("player")=="ROGUE" and "Poison" or "Weapon" end
  if source=="cleanse" then return "Cleanse" elseif source=="revive" then return "Revive" elseif source=="place" then return "Place" end
  if source=="readiness" or source=="tracking" or source=="smartshift" then return "Helper" end
  if action.groupCast then return "Group" end
  if action.quickTarget or action.nearby then return "Nearby" end
  return "Buff"
end
function B:CardConsumableScene(family) return consumable(family and family.key) end

-- Settings. cardX and cardY stay empty until Cards is first used, then start where the icon was.
local DEFAULTS={cardFrame="bufftap",cardScenes=true,cardScale=.9,cardWidth=1.4,cardHeight=1,cardOpacity=1,cardAlign="center",cardGrow="below",cardRows=3,
  cardFont="default",cardTextScale=1,cardOutline="outline",cardMotion="full",cardTimer="both",cardOnTop=false,cardLarge=true,cardColor=""}
local LIMITS={cardScale={.4,1.8},cardWidth={.5,1.8},cardHeight={.7,1.4},cardOpacity={.2,1},cardRows={0,5},cardTextScale={.8,1.3}}
local CHOICES={cardAlign={left=true,center=true,right=true},cardGrow={below=true,above=true},cardOutline={none=true,outline=true,thick=true},cardMotion={full=true,subtle=true,off=true},cardTimer={both=true,icon=true,line=true,off=true}}
B.CardDefaults=DEFAULTS
function B:NormalizeCards()
  local d=self.db; if not d then return end
  if d.reminderStyle~="cards" then d.reminderStyle="icons" end
  for key,value in pairs(DEFAULTS) do if type(d[key])~=type(value) then d[key]=value end end
  for key,limit in pairs(LIMITS) do if not A.Number(d[key]) then d[key]=DEFAULTS[key] end; d[key]=math.max(limit[1],math.min(limit[2],d[key])) end
  for key,valid in pairs(CHOICES) do if not valid[d[key]] then d[key]=DEFAULTS[key] end end
  if d.cardFrame~="class" and not B.CardFrames[d.cardFrame] then d.cardFrame="bufftap" end
  -- Painted cards lose their detail below these sizes; Minimal does not.
  if d.cardFrame~="minimal" then d.cardScale=math.max(.6,d.cardScale); d.cardWidth=math.max(1,d.cardWidth) end
  d.cardRows=math.floor(d.cardRows+.5); if not d.cardColor:match("^%x%x%x%x%x%x$") then d.cardColor="" end
  if not ({default=true,arialn=true,morpheus=true,skurri=true,names=true,numbers=true})[d.cardFont] and not d.cardFont:match("^lsm:.") then d.cardFont="default" end
  if not A.Number(d.cardX) then d.cardX=nil end; if not A.Number(d.cardY) then d.cardY=nil end
end
local normalize=B.NormalizeVisualOptions
function B:NormalizeVisualOptions(...) normalize(self,...); self:NormalizeCards() end
function B:CardPosition()
  local d=self.db; return d.cardX or d.x or 0,d.cardY or d.y or -180
end
-- Where frames that share the reminder's spot belong in either style.
function B:ReminderPosition()
  if self:CardsOn() then return self:CardPosition() end
  return self.db.x,self.db.y
end
