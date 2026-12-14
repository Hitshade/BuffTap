-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
-- Out-of-combat buff and consumable coverage for PvE parties and raids.
local _,B=...
local A,T=B.API,B.OptionsTheme
local function L(text) return B:Text(text) end
local function chat(text) return B:ChatText(text) end

local RAID_WIDTH=592
local LIST_MISSING_X,LIST_ACTIVE_X,ACTIVE_ICONS=176,392,9
local CELL_W,CELL_H,BUFF_ROWS,BUFF_LABEL_W,COUNT_W,ROW_LINE_H,COLLAPSE_AFTER=137,44,8,168,56,15,12
local REPORT_LIMIT,REPORT_LINES=245,8

local required={motw=1,ai=1,fort=1}
local shortName={motw="Mark",ai="Int",fort="Fort",spirit="Spirit"}
-- Divine Spirit is a talent: a priest only counts as a provider once Spirit is seen in the group or you know it.
local SPIRIT_RANKS={14752,14818,14819,27841}
-- Blessings share the Class buffs check. Other players' temporary weapon enchants are outside coverage.
local CHECKS={"buffs","party","food","flask","elixirs"}
local CHECK_DEFAULTS={buffs=true,party=true,food=true,flask=false,elixirs=true}
B.GroupCheckChecksOrder=CHECKS
local consumableColumns={
  {key="food",check="food",label="Food",short="Food",report="[BuffTap] No food: %s",icon=134062},
  {key="flask",check="flask",label="Flask",short="Flask",report="[BuffTap] No flask: %s",icon="Interface\\Icons\\INV_Potion_62"},
  {key="elixir",check="elixirs",label="Elixirs",short="Elixir",report="[BuffTap] No elixir: %s",icon="Interface\\Icons\\INV_Potion_32"},
}

-- Party-scope effects. "class" effects come from group makeup alone; "aura" effects are talent, form or pet
-- dependent and are only shown once their aura is actually seen on someone in that subgroup.
-- Scope from the Forever client data (build 1.60.1): Battle Shout, Trueshot, Moonkin and Leader of the Pack
-- reach the whole raid in range; paladin auras, Blood Pact and Vampiric Embrace stay in the caster's group.
-- Shaman totems are mixed (Strength of Earth, Grace of Air, Windfury raid; Mana Spring, Healing Stream party).
local PARTY_EFFECTS={
  {key="shout",class="WARRIOR",source="class",scope="raid",name="Battle Shout",spell=6673,icon=132333},
  {key="paladin",class="PALADIN",source="class",name="Paladin aura",spell=465,icon=135893},
  {key="totems",class="SHAMAN",source="class",name="Shaman totems",spell=8075,icon=136023},
  {key="trueshot",class="HUNTER",source="aura",scope="raid",name="Trueshot Aura",spell=19506,icon=132329,ids={20906,20905,19506,1299348,1299346}},
  {key="moonkin",class="DRUID",source="aura",scope="raid",name="Moonkin Aura",spell=24907,icon=136036,ids={24907}},
  {key="pack",class="DRUID",source="aura",scope="raid",name="Leader of the Pack",spell=24932,icon=136112,ids={24932}},
  {key="pact",class="WARLOCK",source="aura",name="Blood Pact",spell=6307,icon=136168,ids={6307,7804,7805,11766,11767}},
  {key="embrace",class="PRIEST",source="aura",name="Vampiric Embrace",spell=15286,icon=136230,ids={15473},note="Shadow priest seen in Shadowform. Vampiric Embrace heals the party from their damage."},
}
B.GroupCheckPartyEffects=PARTY_EFFECTS

function B:GroupCheckChecks()
  local saved=self.db and type(self.db.groupCheckChecks)=="table" and self.db.groupCheckChecks or {}
  local result={}
  for _,key in ipairs(CHECKS) do
    if saved[key]==nil then result[key]=CHECK_DEFAULTS[key] else result[key]=saved[key]==true end
  end
  return result
end

function B:SetGroupCheckCheck(key,value)
  if CHECK_DEFAULTS[key]==nil or not self.db then return end
  if type(self.db.groupCheckChecks)~="table" then self.db.groupCheckChecks={} end
  self.db.groupCheckChecks[key]=value==true
  if self.coverageFrame and self.coverageFrame:IsShown() then self:RefreshGroupCheck() end
end

function B:GroupCheckAutoChoices() return {{key="raid",name=L("Raids")},{key="all",name=L("Parties and raids")}} end
function B:GroupCheckAuto() return self.db and self.db.groupCheckAuto=="all" and "all" or "raid" end

function B:GroupCheckRosterMode()
  local instance=A.Call(function() local _,kind=IsInInstance(); return kind end)
  if instance=="pvp" or instance=="arena" then return nil end
  local raid=A.Call(IsInRaid)
  local count
  if raid==true then count=A.Call(GetNumGroupMembers)
  elseif raid==false then count=A.Call(GetNumSubgroupMembers) end
  if raid==true and A.Number(count) and count>0 then return "raid",math.min(40,count) end
  if raid==false and A.Number(count) and count>0 then return "party",math.min(4,count)+1 end
end

local function identity(unit)
  local ok,name,surname=pcall(UnitName,unit)
  if not ok or not A.Text(name) or name=="" then return nil end
  if A.Text(surname) and surname~="" then return name.." "..surname end
  return name
end

local function mayReceive(def,class)
  if not def or not def.target then return true end
  for _,target in ipairs(def.target) do if class==target then return true end end
  return false
end

-- Blessings in Forever: Might, Wisdom, Light and Kings (talent), single or Greater. Salvation is not a
-- blessing and Sanctuary does not exist. Each paladin gives one blessing per player, so a player should
-- carry as many as there are paladins, capped by the kinds that suit their class and are available:
-- Might not for pure casters, Wisdom not for warriors and rogues, Light from level 40, Kings once seen.
local LIGHT_IDS={19977,19978,19979,26650,25890}
local BLESSING_FAMILY={bok="kings",gbok="kings",bom="might",gbom="might",bow="wisdom",gbow="wisdom"}
local NO_MIGHT={MAGE=true,WARLOCK=true,PRIEST=true}
local NO_WISDOM={WARRIOR=true,ROGUE=true}
local function blessingNeed(class,providers)
  local level=providers.PALADIN or 0
  local kinds=0
  if level>=4 and not NO_MIGHT[class] then kinds=kinds+1 end
  if level>=14 and not NO_WISDOM[class] then kinds=kinds+1 end
  if level>=40 then kinds=kinds+1 end
  if providers.kingsSeen then kinds=kinds+1 end
  return math.min(providers.paladins or 0,kinds)
end

local function spellName(id,fallback)
  local name=A.Call(C_Spell and C_Spell.GetSpellName,id)
  return A.Text(name) and name or fallback
end

-- Everything the readers need, built once per full read. Consumables are only checked inside dungeons and raids.
function B:GroupCheckContext()
  local checks=self:GroupCheckChecks()
  local inInstance=(self.db and self.db.groupCheckConsumablesEverywhere==true) or self:InGroupInstance()==true
  local ctx={checks=checks,columns={},tracked={},partyIDs={},instance=inInstance==true}
  for _,def in ipairs(self:CoverageDefinitions()) do
    local spellID=def.ranks[1]
    local name=spellName(spellID,def.name)
    local ids,names=self:BuffCoverage(def,{id=spellID,name=name})
    local check={ids=ids,names=names,def=def,minLevel=required[def.key],spellID=spellID,name=name,icon=def.icon}
    ctx.tracked[#ctx.tracked+1]=check
    if check.minLevel and checks.buffs then
      ctx.columns[#ctx.columns+1]={key=def.key,name=name,short=L(shortName[def.key]),icon=def.icon,def=def,
        provider=def.class,minLevel=check.minLevel,chatName=self:ChatSpellName(spellID,name) or name}
    end
  end
  if checks.buffs then
    for _,def in ipairs(self.Buffs or {}) do
      if def.key=="spirit" then
        local spellID=def.ranks[#def.ranks]
        local name=spellName(spellID,def.name)
        local ids,names=self:BuffCoverage(def,{id=spellID,name=name})
        ctx.tracked[#ctx.tracked+1]={ids=ids,names=names,def=def,minLevel=30,spellID=spellID,name=name,icon=def.icon}
        ctx.columns[#ctx.columns+1]={key="spirit",name=name,short=L(shortName.spirit),icon=def.icon,def=def,talent=true,
          provider="PRIEST",minLevel=30,chatName=self:ChatSpellName(spellID,name) or name}
      end
    end
  end
  ctx.light={ids={},names={}}
  for _,id in ipairs(LIGHT_IDS) do ctx.light.ids[id]=true end
  for _,id in ipairs({19977,25890}) do local n=A.Call(C_Spell and C_Spell.GetSpellName,id); if A.Text(n) then ctx.light.names[A.Fold(n)]=true end end
  if checks.buffs then
    ctx.columns[#ctx.columns+1]={key="blessing",name=L("Blessings"),short=L("Blessings"),icon=135906,provider="PALADIN",minLevel=4,chatName=chat("Blessings")}
  end
  local function merge(target,families)
    target.ids,target.names=target.ids or {},target.names or {}
    for _,family in ipairs(families) do
      if family then
        local ids,names=self:ConsumableCoverage(family)
        for k in pairs(ids or {}) do target.ids[k]=true end
        for k in pairs(names or {}) do target.names[k]=true end
      end
    end
    return target
  end
  ctx.food=merge({},{self:ConsumableFamily("food")})
  ctx.flask=merge({},{self:ConsumableFamily("flask")})
  local elixirs={self:ConsumableFamily("ferocity")}
  for _,family in ipairs(self.ElixirFamilies or {}) do elixirs[#elixirs+1]=family end
  ctx.elixir=merge({},elixirs)
  for _,column in ipairs(consumableColumns) do
    if checks[column.check] and ctx.instance then
      ctx.columns[#ctx.columns+1]={key=column.key,name=L(column.label),short=L(column.short),icon=column.icon,consumable=true,report=column.report}
    end
  end
  for _,effect in ipairs(PARTY_EFFECTS) do for _,id in ipairs(effect.ids or {}) do ctx.partyIDs[id]=effect.key end end
  -- Alphabetical, class buffs first, then consumables; the window, list and report all use this order.
  table.sort(ctx.columns,function(a,b)
    if (a.consumable==true)~=(b.consumable==true) then return not a.consumable end
    return tostring(a.name)<tostring(b.name)
  end)
  return ctx
end

local function columnApplies(column,player,providers)
  if column.consumable then return true end
  if column.talent and not providers.spiritSeen then return false end
  if (providers[column.provider] or 0)<column.minLevel then return false end
  return mayReceive(column.def,player.class)
end

-- Reads one player's auras into active effects, eligibility and confirmed gaps. Any doubt leaves no gap.
function B:ReadGroupCheckPlayer(player,ctx,providers)
  player.active,player.missing,player.eligible,player.party={},{},{},{}
  player.spiritSeen,player.kingsSeen,player.blessings=nil,nil,nil
  player.state=player.baseState
  if player.state then return player end
  local auras=A.Auras(player.unit)
  if not auras or player.guid~=A.Call(UnitGUID,player.unit) then player.state="Unreadable"; return player end
  local hits,added,food,flask,elixir={},{}
  local kinds,kindCount={},0
  local incomplete=auras.incomplete
  for _,aura in ipairs(auras) do
    local id,name=aura.spellId,A.Fold(aura.name)
    local relevant=false
    if not id then incomplete=true end
    for _,check in ipairs(ctx.tracked) do
      if check.ids[id] or check.names[name] then
        hits[check.def.key]=true; relevant=true
        if check.def.key=="spirit" then player.spiritSeen=true end
        if check.def.kind=="blessing" then
          local family=BLESSING_FAMILY[check.def.key] or check.def.coverage or check.def.key
          if not kinds[family] then kinds[family]=true; kindCount=kindCount+1 end
          if family=="kings" then player.kingsSeen=true end
        end
      end
    end
    if (ctx.light.ids[id] or ctx.light.names[name]) and not kinds.light then kinds.light=true; kindCount=kindCount+1; relevant=true end
    if ctx.food.ids[id] or ctx.food.names[name] then food=true; relevant=true end
    if ctx.flask.ids[id] or ctx.flask.names[name] then flask=true; relevant=true end
    if ctx.elixir.ids[id] or ctx.elixir.names[name] then elixir=true; relevant=true end
    if id and ctx.partyIDs[id] then player.party[ctx.partyIDs[id]]=true end
    local key=id or name
    if relevant and not added[key] then added[key]=true; player.active[#player.active+1]=aura end
  end
  if incomplete then player.state="Unreadable"; player.missing={}; player.party={}; return player end
  local need=blessingNeed(player.class,providers)
  player.blessings={have=kindCount,need=need}
  local have={blessing=kindCount>=need,food=food,flask=flask,elixir=elixir}
  for _,column in ipairs(ctx.columns) do
    if columnApplies(column,player,providers) then
      player.eligible[column.key]=true
      local covered=have[column.key]
      if covered==nil then covered=hits[column.key] end
      if not covered then player.missing[#player.missing+1]=column end
    end
  end
  return player
end

local function availability(player)
  local unit=player.unit
  local connected=A.Call(UnitIsConnected,unit)
  local dead=A.Call(UnitIsDeadOrGhost,unit)
  if connected==false then return "Offline" end
  if dead==true then return "Dead" end
  if connected~=true or dead~=false or not A.Text(player.guid) or not player.name or not A.Text(player.class) then return "Unreadable" end
  if type(UnitIsVisible)=="function" and A.Call(UnitIsVisible,unit)~=true then return "Out of range" end
end

local function rosterEntry(unit,index,mode)
  local guid,class,level=A.Call(UnitGUID,unit),A.Class(unit),A.Call(UnitLevel,unit)
  local subgroup=1
  if mode=="raid" then
    local group=A.Call(function() local _,_,number=GetRaidRosterInfo(index); return number end)
    subgroup=A.Number(group) and group>=1 and group<=8 and math.floor(group) or 0
  end
  local player={name=identity(unit),guid=guid,unit=unit,group=subgroup,class=class,level=level}
  player.baseState=availability(player)
  return player
end

-- A buff is only checked when someone present can cast it.
function B:ReadGroupCheck()
  local mode,count=self:GroupCheckRosterMode()
  if not mode or A.Combat() then return mode,{} end
  local players,providers,classes={},{},{}
  for index=1,count do
    local unit=mode=="raid" and "raid"..index or index==1 and "player" or "party"..(index-1)
    local player=rosterEntry(unit,index,mode)
    if A.Text(player.class) then classes[player.class]=true end
    if not player.baseState and A.Number(player.level) then
      providers[player.class]=math.max(player.level,providers[player.class] or 0)
      if player.class=="PALADIN" and player.level>=4 then providers.paladins=(providers.paladins or 0)+1 end
    end
    players[#players+1]=player
  end
  local ctx=self:GroupCheckContext()
  ctx.providers,ctx.classes=providers,classes
  if A.Class("player")=="PALADIN" and (A.Known(20217) or A.Call(IsPlayerSpell,20217)==true) then providers.kingsSeen=true end
  if A.Class("player")=="PRIEST" then
    for _,id in ipairs(SPIRIT_RANKS) do if A.Known(id) or A.Call(IsPlayerSpell,id)==true then providers.spiritSeen=true end end
  end
  for _,player in ipairs(players) do self:ReadGroupCheckPlayer(player,ctx,providers) end
  -- Talent buffs seen on anyone (Divine Spirit, Kings) make them expected for everyone: read again once.
  local again=false
  for _,player in ipairs(players) do
    if player.spiritSeen and not providers.spiritSeen then providers.spiritSeen=true; again=true end
    if player.kingsSeen and not providers.kingsSeen then providers.kingsSeen=true; again=true end
  end
  if again then for _,player in ipairs(players) do self:ReadGroupCheckPlayer(player,ctx,providers) end end
  self.groupCheckContext=ctx
  return mode,players,ctx
end

local function firstName(name) return A.Text(name) and name:match("^(%S+)") or name end

function B:GroupCheckReportLines(players,ctx)
  local counts={}
  for _,player in ipairs(players) do
    local first=firstName(player.name); if first then counts[first]=(counts[first] or 0)+1 end
  end
  local lines,omitted={},0
  for _,column in ipairs(ctx and ctx.columns or {}) do
    local names={}
    for _,player in ipairs(players) do
      if not player.state and player.name then
        for _,gap in ipairs(player.missing) do
          if gap.key==column.key then
            local first=firstName(player.name)
            local label=(counts[first] or 0)>1 and player.name or first
            local b=column.key=="blessing" and player.blessings
            if b and b.need>0 then label=label.." ("..b.have.."/"..b.need..")" end
            names[#names+1]=label
          end
        end
      end
    end
    if #names>0 then
      local format=column.report and chat(column.report) or chat("[BuffTap] Missing %s: %s")
      local function build(list) return column.report and format:format(list) or format:format(column.chatName or column.name,list) end
      local list=""
      for _,name in ipairs(names) do
        local candidate=list=="" and name or list..", "..name
        if #build(candidate)>REPORT_LIMIT and list~="" then
          if #lines<REPORT_LINES then lines[#lines+1]=build(list) else omitted=omitted+1 end
          candidate=name
        end
        list=candidate
      end
      if #lines<REPORT_LINES then lines[#lines+1]=build(list) else omitted=omitted+1 end
    end
  end
  if omitted>0 then lines[#lines+1]=chat("[BuffTap] +%d more, see Group check"):format(omitted) end
  return lines
end

local function destination(mode)
  if LE_PARTY_CATEGORY_INSTANCE and A.Call(IsInGroup,LE_PARTY_CATEGORY_INSTANCE)==true then return "INSTANCE_CHAT" end
  return mode=="raid" and "RAID" or "PARTY"
end

function B:ReportGroupCheck()
  local f=self.coverageFrame
  if not f or not f:IsShown() or not self.db.enabled or A.Combat() or GetTime()<(self.groupCheckReportAfter or 0) then return end
  if A.Call(IsInGroup)~=true then return end
  local mode,players,ctx=self:ReadGroupCheck()
  if not mode then return end
  local channel=destination(mode)
  for _,player in ipairs(players) do
    if player.guid~=A.Call(UnitGUID,player.unit) then player.state="Unreadable" end
  end
  self:RenderGroupCheck(mode,players,ctx)
  local lines=self:GroupCheckReportLines(players,ctx)
  if #lines==0 then f.footer:SetText(L("No confirmed gaps to report.")); return end
  local send=C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
  if type(send)~="function" or self:GroupCheckRosterMode()~=mode or destination(mode)~=channel then return end
  self.groupCheckReportAfter=GetTime()+10
  for _,text in ipairs(lines) do
    local ok,result=pcall(send,text,channel)
    if not ok or result==false then f.footer:SetText(L("Chat report could not be sent.")); return end
  end
  f.footer:SetText(L("Group check report sent."))
  return true
end

-- UI ---------------------------------------------------------------------------------------------
local function text(parent,x,y,width,font)
  local label=parent:CreateFontString(nil,"OVERLAY",T.fonts[font or "Body"])
  label:SetPoint("TOPLEFT",x,y); label:SetWidth(width); label:SetJustifyH("LEFT"); label:SetWordWrap(false)
  return label
end

local function button(parent,x,y,width,label,click)
  local control=CreateFrame("Button",nil,parent,"BackdropTemplate")
  control:SetPoint("TOPLEFT",x,y); control:SetSize(width,24); T.Button(control)
  control:SetText(L(label)); control:SetScript("OnClick",click)
  return control
end

local function iconTexture(parent,size)
  local t=parent:CreateTexture(nil,"ARTWORK"); t:SetSize(size,size); t:SetTexCoord(.08,.92,.08,.92)
  return t
end

local function effectTexture(effect)
  if not effect then return 134400 end
  return effect.icon or (effect.spellId and A.Call(C_Spell and C_Spell.GetSpellTexture,effect.spellId)) or 134400
end

local function setIcon(icon,effect,gap)
  icon.effect,icon.gap=effect,gap
  if not effect then icon:Hide(); return end
  icon.texture:SetTexture(effectTexture(effect))
  icon.texture:SetVertexColor(1,gap and .64 or 1,gap and .56 or 1)
  icon:Show()
end

local function iconTooltip(icon)
  local effect=icon.effect
  if not effect or not GameTooltip then return end
  GameTooltip:SetOwner(icon,"ANCHOR_TOP")
  if icon.party then
    GameTooltip:SetText(effect.label or effect.name)
    GameTooltip:AddLine(L(icon.confirmed and "Seen on a group member." or "From group makeup."),.77,.84,.92,true)
    if effect.note then GameTooltip:AddLine(L(effect.note),.77,.84,.92,true) end
  elseif not icon.gap and effect.spellId and type(GameTooltip.SetSpellByID)=="function" then GameTooltip:SetSpellByID(effect.spellId)
  else GameTooltip:SetText(effect.name or L("Active effect")) end
  if icon.gap then GameTooltip:AddLine(L("Missing"),1,.63,.44)
  elseif not icon.party and effect.expirationTime and effect.expirationTime>GetTime() then
    GameTooltip:AddLine(L("Remaining: %d min"):format(math.ceil((effect.expirationTime-GetTime())/60)),.77,.84,.92)
  end
  GameTooltip:Show()
end

local function makeIcon(parent,size)
  local icon=CreateFrame("Frame",nil,parent)
  icon:SetSize(size,size); icon:EnableMouse(true)
  icon.texture=icon:CreateTexture(nil,"ARTWORK"); icon.texture:SetAllPoints(); icon.texture:SetTexCoord(.08,.92,.08,.92)
  icon:SetScript("OnEnter",iconTooltip)
  icon:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  icon:Hide()
  return icon
end

local function classColor(entry)
  if entry.state then return .45,.48,.55 end
  local color=RAID_CLASS_COLORS and RAID_CLASS_COLORS[entry.class]
  return color and color.r or .9,color and color.g or .91,color and color.b or .94
end

-- Party effects strip for one subgroup: class effects from the makeup, aura effects only when seen.
-- scope "raid": only raid-wide effects, no warnings. scope "party": only group effects. nil: everything.
function B:GroupCheckPartyStrip(members,ctx,scope)
  local present,seen={}, {}
  for _,entry in ipairs(members) do
    if A.Text(entry.class) then present[entry.class]=true end
    for key in pairs(entry.party or {}) do seen[key]=true end
  end
  local effects,warnings={},{}
  for _,effect in ipairs(PARTY_EFFECTS) do
    local wanted=scope==nil or (scope=="raid")==(effect.scope=="raid")
    if wanted and ((effect.source=="class" and present[effect.class]) or seen[effect.key]) then
      effects[#effects+1]={effect=effect,confirmed=seen[effect.key]==true}
    end
  end
  local classes=ctx and ctx.classes or {}
  if scope=="raid" then return effects,warnings end
  if classes.PALADIN and not present.PALADIN then warnings[#warnings+1]=L("No paladin aura") end
  if classes.SHAMAN and not present.SHAMAN then warnings[#warnings+1]=L("No shaman") end
  return effects,warnings
end

local function partyEffectView(effect)
  return {label=spellName(effect.spell,effect.name),name=effect.name,icon=effect.icon,note=effect.note}
end

local STRIP_ICON=16
local function buildStrip(parent,count)
  local strip={icons={}}
  for i=1,count do strip.icons[i]=makeIcon(parent,STRIP_ICON); strip.icons[i].party=true end
  strip.warning=text(parent,0,0,120,"Small"); strip.warning:SetTextColor(.88,.71,.42)
  return strip
end

local function hideStrip(strip)
  for _,icon in ipairs(strip.icons) do icon:Hide() end
  strip.warning:Hide()
end

-- Party effects as 16 px icons with tooltips; aura effects only once seen. Warnings stay as amber text.
local function drawStrip(strip,parent,x,y,effects,warnings,width)
  local cx=x
  for i,icon in ipairs(strip.icons) do
    local item=effects[i]
    icon:ClearAllPoints()
    if item then
      icon:SetPoint("TOPLEFT",parent,"TOPLEFT",cx,y); setIcon(icon,partyEffectView(item.effect),false)
      icon.party=true; icon.confirmed=item.confirmed
      icon.texture:SetDesaturated(false); icon:SetAlpha(item.confirmed and 1 or .75)
      cx=cx+STRIP_ICON+3
    else icon:Hide() end
  end
  strip.warning:ClearAllPoints(); strip.warning:SetPoint("TOPLEFT",parent,"TOPLEFT",cx+(cx>x and 2 or 0),y-2)
  strip.warning:SetWidth(math.max(20,width-(cx-x)-2)); strip.warning:SetText(warnings[1] or ""); strip.warning:Show()
end

local function blessingFraction(entry)
  local b=entry.blessings
  return b and b.need>0 and (b.have.."/"..b.need) or nil
end
B.GroupCheckBlessingFraction=blessingFraction

local function gapText(entry)
  local names={}
  for _,gap in ipairs(entry.missing) do
    local fraction=gap.key=="blessing" and blessingFraction(entry)
    names[#names+1]=(gap.short or gap.name)..(fraction and " "..fraction or "")
  end
  return table.concat(names,", ")
end

function B:BuildGroupCheck()
  local f=CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
  self.coverageFrame=f
  f:Hide(); f:SetSize(RAID_WIDTH,372); f:SetClampedToScreen(true); f:SetMovable(true)
  f:SetFrameStrata("DIALOG"); f:SetToplevel(true); T.Surface(f,"window")
  f.dirty={}
  local bar=CreateFrame("Frame",nil,f)
  bar:SetPoint("TOPLEFT",0,0); bar:SetSize(RAID_WIDTH-44,34); bar:EnableMouse(true); bar:RegisterForDrag("LeftButton")
  f.bar=bar
  bar:SetScript("OnDragStart",function() if not A.Combat() then f.dragging=true; f:StartMoving() end end)
  local function stopDrag()
    if not f.dragging then return end
    f.dragging=nil; f:StopMovingOrSizing()
    local x,y=f:GetCenter(); local cx,cy=UIParent:GetCenter()
    if A.Number(x) and A.Number(y) and A.Number(cx) and A.Number(cy) then
      B.db.groupCheckX,B.db.groupCheckY=x-cx,y-cy
    end
  end
  bar:SetScript("OnDragStop",stopDrag)
  f.title=text(bar,13,-9,110,"Heading"); f.title:SetText(L("Group check"))
  f.subtitle=text(bar,124,-12,260,"Small"); f.subtitle:SetTextColor(.6,.65,.74)
  -- Same close control as the options window.
  f.close=CreateFrame("Button",nil,f,"BackdropTemplate")
  f.close:SetSize(24,24); T.Button(f.close); if T.Variant then T.Variant(f.close,"danger") end
  f.close.glyph=f.close:CreateTexture(nil,"ARTWORK"); f.close.glyph:SetPoint("CENTER")
  if T.Glyph then T.Glyph(f.close.glyph,"close",12,.80,.82,.86) end
  f.close:SetScript("OnClick",function()
    B.groupCheckDismissed=true
    f:Hide()
  end)
  f.close:SetScript("OnEnter",function(control) if GameTooltip then GameTooltip:SetOwner(control,"ANCHOR_TOP"); GameTooltip:SetText(L("Close")); GameTooltip:Show() end end)
  f.close:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  f.topRule=T.Rule(f,12,-35,RAID_WIDTH-24)
  -- Raid view, by buff: one row per check listing only who is missing it, then a strip of the eight groups.
  f.buffRows={}
  for i=1,BUFF_ROWS do
    local row=CreateFrame("Button",nil,f)
    row:SetSize(RAID_WIDTH-24,ROW_LINE_H+6)
    row.fill=row:CreateTexture(nil,"BACKGROUND"); row.fill:SetAllPoints()
    row.icon=iconTexture(row,16); row.icon:SetPoint("TOPLEFT",4,-3)
    row.label=text(row,26,-4,BUFF_LABEL_W-30,"Small")
    row.count=text(row,BUFF_LABEL_W,-4,COUNT_W,"Small"); row.count:SetJustifyH("CENTER"); row.count:SetTextColor(.94,.65,.55)
    row.names=text(row,BUFF_LABEL_W+COUNT_W,-4,RAID_WIDTH-24-BUFF_LABEL_W-COUNT_W-6,"Small")
    row.names:SetWordWrap(true); row.names:SetJustifyV("TOP")
    -- Long lists start collapsed; click toggles them.
    row:SetScript("OnClick",function(selfRow)
      local key=selfRow.column and selfRow.column.key; if not key or not selfRow.long then return end
      f.expanded=f.expanded or {}; f.expanded[key]=not f.expanded[key]
      B:DrawGroupCheck()
    end)
    row:Hide(); f.buffRows[i]=row
  end
  f.measure=f:CreateFontString(nil,"OVERLAY",T.fonts.Small); f.measure:Hide()
  f.headBuff=text(f,16,0,160,"Small"); f.headBuff:SetText(L("Buff or consumable"))
  f.headCount=text(f,12+BUFF_LABEL_W,0,COUNT_W,"Small"); f.headCount:SetText(L("Missing")); f.headCount:SetJustifyH("CENTER")
  f.headWho=text(f,12+BUFF_LABEL_W+COUNT_W,0,240,"Small"); f.headWho:SetText(L("Players missing it"))
  f.headRule=T.Rule(f,12,0,RAID_WIDTH-24)
  f.sectionBuffs=text(f,16,0,200,"Small"); f.sectionBuffs:SetText(L("CLASS BUFFS"))
  f.sectionConsumables=text(f,16,0,200,"Small"); f.sectionConsumables:SetText(L("CONSUMABLES"))
  f.everyone=text(f,16,0,RAID_WIDTH-32,"Small")
  for _,item in ipairs({f.headBuff,f.headCount,f.headWho,f.sectionBuffs,f.sectionConsumables,f.everyone}) do item:SetTextColor(.6,.65,.74) end
  f.sectionBuffs:SetTextColor(.44,.47,.53); f.sectionConsumables:SetTextColor(.44,.47,.53)
  f.raidText={f.headBuff,f.headCount,f.headWho,f.headRule,f.sectionBuffs,f.sectionConsumables,f.everyone}
  for _,item in ipairs(f.raidText) do item:Hide() end
  f.cells={}
  for g=1,8 do
    local cell=CreateFrame("Button",nil,f)
    cell:SetSize(CELL_W,CELL_H)
    cell.fill=cell:CreateTexture(nil,"BACKGROUND"); cell.fill:SetAllPoints()
    cell.title=text(cell,6,-5,58,"Small"); cell.title:SetText(L("Group %d"):format(g)); cell.title:SetTextColor(.9,.91,.94)
    cell.count=text(cell,CELL_W-78,-5,72,"Small"); cell.count:SetJustifyH("RIGHT")
    cell.strip=buildStrip(cell,6)
    cell.group=g
    cell:SetScript("OnClick",function(selfCell) f.groupFilter=f.groupFilter~=selfCell.group and selfCell.group or nil; B:DrawGroupCheck() end)
    cell:SetScript("OnEnter",function(selfCell) B:GroupCheckCellTooltip(selfCell) end)
    cell:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
    cell:Hide(); f.cells[g]=cell
  end
  -- Party effects line for parties (raids use the raid-wide line and the group boxes).
  f.listLabel=text(f,14,0,90,"Small"); f.listLabel:SetText(L("Party effects")); f.listLabel:SetTextColor(.6,.65,.74)
  f.listStrip=buildStrip(f,8)
  -- Party view: one line per member with what they are missing and icons for what they have.
  f.headPlayer=text(f,16,0,150,"Small"); f.headPlayer:SetText(L("Player"))
  f.headMissing=text(f,LIST_MISSING_X,0,200,"Small"); f.headMissing:SetText(L("Missing"))
  f.headActive=text(f,LIST_ACTIVE_X,0,180,"Small"); f.headActive:SetText(L("Active"))
  for _,h in ipairs({f.headPlayer,f.headMissing,f.headActive}) do h:SetTextColor(.6,.65,.74); h:Hide() end
  f.rows={}
  for index=1,5 do
    local row=CreateFrame("Frame",nil,f)
    row:SetSize(RAID_WIDTH-24,22)
    row.fill=row:CreateTexture(nil,"BACKGROUND"); row.fill:SetAllPoints()
    row.name=text(row,4,-5,LIST_MISSING_X-24,"Small")
    row.status=text(row,LIST_MISSING_X-12,-5,LIST_ACTIVE_X-LIST_MISSING_X-8,"Small")
    row.activeIcons={}
    for slot=1,ACTIVE_ICONS do row.activeIcons[slot]=makeIcon(row,17); row.activeIcons[slot]:SetPoint("LEFT",LIST_ACTIVE_X-12+(slot-1)*19,0) end
    row:Hide(); f.rows[index]=row
  end
  f.raidLabel=text(f,14,0,120,"Small"); f.raidLabel:SetText(L("Raid-wide effects")); f.raidLabel:SetTextColor(.6,.65,.74); f.raidLabel:Hide()
  f.raidStrip=buildStrip(f,8)
  f.empty=text(f,16,0,RAID_WIDTH-32,"Small"); f.empty:SetTextColor(.6,.65,.74); f.empty:SetWordWrap(true)
  f.empty:SetText(L("Nothing to check here. Outside dungeons and raids only buffs someone present can cast are checked."))
  -- Check toggles in the window as labelled checkboxes: what you tick here is what the rows, counts and report use.
  f.toggles={}
  local toggleNames={buffs="Class buffs",party="Auras",food="Food",flask="Flask",elixirs="Elixirs"}
  local tx=12
  for _,key in ipairs(CHECKS) do
    local control=CreateFrame("CheckButton",nil,f,"UICheckButtonTemplate")
    control:SetSize(20,20); control:SetPoint("TOPLEFT",tx,-41); control.visualCompact=true
    control.Text:SetText(L(toggleNames[key])); control.groupCheckKey=key
    control:SetScript("OnClick",function(selfCheck)
      if A.Combat() then selfCheck:SetChecked(B:GroupCheckChecks()[key]==true); return end
      B:SetGroupCheckCheck(key,selfCheck:GetChecked()==true)
      if B.helperWindow and B.helperWindow:IsShown() then B:Options() end
    end)
    if T.Check then T.Check(control) end
    local w=control.Text:GetStringWidth() or (#toggleNames[key]*6)
    tx=tx+20+6+w+22
    f.toggles[#f.toggles+1]=control
  end
  f.bottomRule=T.Rule(f,12,-332,RAID_WIDTH-24)
  f.footer=text(f,13,-348,300,"Small")
  f.report=button(f,0,-341,150,"Report to party",function() B:ReportGroupCheck() end)
  f:SetScript("OnHide",function()
    stopDrag(); f:UnregisterEvent("UNIT_AURA"); f:UnregisterEvent("UNIT_CONNECTION")
    B:CancelTimer("group-check"); B:CancelTimer("group-check-availability")
    f.dirty={}
    if GameTooltip then GameTooltip:Hide() end
  end)
  f:SetScript("OnEvent",function(_,event,unit,update)
    if not A.Text(unit) or not f.watched or not f.watched[unit] or (event=="UNIT_AURA" and A.EmptyAuraUpdate(update)) then return end
    if event=="UNIT_CONNECTION" then f.full=true else f.dirty[unit]=true end
    if not (B.timers and B.timers["group-check"]) then
      B:StartTimer("group-check",.5,function() if f:IsShown() then B:RefreshGroupCheckDirty() end end)
    end
  end)
  return f
end

local function columnTotals(players,column)
  local have,total=0,0
  for _,entry in ipairs(players) do
    if not entry.state and entry.eligible and entry.eligible[column.key] then
      total=total+1
      local missing=false
      for _,gap in ipairs(entry.missing) do if gap.key==column.key then missing=true end end
      if not missing then have=have+1 end
    end
  end
  return have,total
end

local function missingKey(entry,key)
  for _,gap in ipairs(entry.missing) do if gap.key==key then return true end end
  return false
end

-- Only checks that apply to at least one readable player are shown anywhere.
function B:GroupCheckVisibleColumns(players,ctx)
  local shown={}
  for _,column in ipairs(ctx and ctx.columns or {}) do
    local have,total=columnTotals(players or {},column)
    if total>0 then shown[#shown+1]={column=column,have=have,total=total} end
  end
  return shown
end

local function classHex(entry)
  local r,g,b=classColor(entry)
  return ("%02x%02x%02x"):format(math.floor(r*255+.5),math.floor(g*255+.5),math.floor(b*255+.5))
end

-- First names, full names only when two players in the group share a first name.
local function displayNames(players)
  local counts,names={}, {}
  for _,entry in ipairs(players) do local first=firstName(entry.name); if first then counts[first]=(counts[first] or 0)+1 end end
  for _,entry in ipairs(players) do
    local first=firstName(entry.name)
    names[entry]=first and (counts[first]>1 and entry.name or first) or L("Unknown player")
  end
  return names
end

-- Raid view: header, then CLASS BUFFS and CONSUMABLES with one row per check someone is missing
-- (icon, name, count, who), then one "Everyone has" line for complete checks.
function B:DrawGroupCheckBuffRows(y)
  local f=self.coverageFrame
  local names=displayNames(f.players)
  local scope,unavailable={},0
  for _,entry in ipairs(f.players) do
    if not f.groupFilter or entry.group==f.groupFilter then
      scope[#scope+1]=entry
      if entry.state then unavailable=unavailable+1 end
    end
  end
  local columnsInScope=self:GroupCheckVisibleColumns(scope,f.context)
  local width=RAID_WIDTH-24-BUFF_LABEL_W-COUNT_W-10
  f.headBuff:ClearAllPoints(); f.headBuff:SetPoint("TOPLEFT",f,"TOPLEFT",16,y); f.headBuff:Show()
  f.headCount:ClearAllPoints(); f.headCount:SetPoint("TOPLEFT",f,"TOPLEFT",12+BUFF_LABEL_W,y); f.headCount:Show()
  f.headWho:ClearAllPoints(); f.headWho:SetPoint("TOPLEFT",f,"TOPLEFT",12+BUFF_LABEL_W+COUNT_W,y); f.headWho:Show()
  y=y-16
  f.headRule:ClearAllPoints(); f.headRule:SetPoint("TOPLEFT",f,"TOPLEFT",12,y); f.headRule:Show()
  y=y-4
  local rowIndex,complete=0,{}
  local sectionShown={}
  -- Each column is a name sub-column plus a group-tag sub-column, so names and tags both line up.
  local widest=30
  for _,entry in ipairs(f.players) do
    if not entry.state and #entry.missing>0 then
      local label=names[entry]
      if missingKey(entry,"blessing") and blessingFraction(entry) then label=label.." 0/0" end
      f.measure:SetText(label); widest=math.max(widest,f.measure:GetStringWidth() or 50)
    end
  end
  f.measure:SetText("G8"); local tagW=f.mode=="raid" and (f.measure:GetStringWidth() or 14)+4 or 0
  local nameW=math.ceil(widest)+6
  local columns=math.max(1,math.floor(width/(nameW+tagW+12)))
  local cellW=math.floor(width/columns)
  for _,item in ipairs(columnsInScope) do
    local column=item.column
    local who={}
    for _,entry in ipairs(scope) do
      if not entry.state and missingKey(entry,column.key) then who[#who+1]=entry end
    end
    if #who==0 then
      if unavailable==0 then complete[#complete+1]=column end
    else
      local section=column.consumable and f.sectionConsumables or f.sectionBuffs
      if not sectionShown[section] then
        sectionShown[section]=true
        section:ClearAllPoints(); section:SetPoint("TOPLEFT",f,"TOPLEFT",16,y-3); section:Show()
        y=y-16
      end
      rowIndex=rowIndex+1
      local row=f.buffRows[rowIndex]
      if not row then break end
      row.column=column
      row.icon:SetTexture(effectTexture(column))
      row.label:SetText(column.name)
      row.count:SetText(#who)
      row.long=#who>COLLAPSE_AFTER and not f.groupFilter
      local expanded=f.expanded and f.expanded[column.key]
      row.collapsed=row.long and not expanded
      -- Names sit in fixed columns shared by every row, so lists line up however long they are.
      row.pieces=row.pieces or {}
      local plain={}
      local lineCount=1
      if row.collapsed then
        row.names:SetText("|cffa0a8b8"..L("%d players · click to list them"):format(#who).."|r"); row.names:Show()
        for _,piece in ipairs(row.pieces) do piece:Hide(); piece.tag:Hide() end
      else
        row.names:SetText(""); row.names:Hide()
        for index,entry in ipairs(who) do
          local piece=row.pieces[index]
          if not piece then
            piece=text(row,0,0,cellW,"Small"); piece.tag=text(row,0,0,tagW,"Small"); piece.tag:SetTextColor(.44,.47,.53)
            row.pieces[index]=piece
          end
          local col,line=(index-1)%columns,math.floor((index-1)/columns)
          local x,yOffset=BUFF_LABEL_W+COUNT_W+col*cellW,-4-line*ROW_LINE_H
          piece:ClearAllPoints(); piece:SetPoint("TOPLEFT",row,"TOPLEFT",x,yOffset); piece:SetWidth(nameW)
          local fraction=column.key=="blessing" and blessingFraction(entry)
          piece:SetText(names[entry]..(fraction and " |cff8a93a5"..fraction.."|r" or "")); piece:SetTextColor(classColor(entry)); piece:Show()
          piece.tag:ClearAllPoints(); piece.tag:SetPoint("TOPLEFT",row,"TOPLEFT",x+nameW,yOffset); piece.tag:SetWidth(tagW)
          piece.tag:SetText("G"..(entry.group or "?")); piece.tag:SetShown(f.mode=="raid")
          plain[#plain+1]=names[entry].." G"..(entry.group or "?")
          lineCount=line+1
        end
        for index=#who+1,#row.pieces do row.pieces[index]:Hide(); row.pieces[index].tag:Hide() end
      end
      row.listText=table.concat(plain,", ")
      local h=lineCount*ROW_LINE_H+5
      row:SetHeight(h)
      row.fill:SetColorTexture(.18,.21,.27,rowIndex%2==0 and .16 or .06)
      row:ClearAllPoints(); row:SetPoint("TOPLEFT",f,"TOPLEFT",12,y)
      row:Show()
      y=y-h
    end
  end
  for i=rowIndex+1,#f.buffRows do f.buffRows[i]:Hide() end
  if not sectionShown[f.sectionBuffs] then f.sectionBuffs:Hide() end
  if not sectionShown[f.sectionConsumables] then f.sectionConsumables:Hide() end
  if rowIndex==0 then
    complete={}
    if unavailable>0 then
      f.everyone:SetText(L("%d unavailable"):format(unavailable))
    elseif #columnsInScope==0 then
      f.everyone:SetText(L("No applicable checks"))
    else
      f.everyone:SetText("|cff8fd19a"..(f.groupFilter and L("Everyone in Group %d covered"):format(f.groupFilter) or L("Everyone covered")).."|r")
    end
  end
  -- "Everyone has" uses real icon textures (inline icon markup with numeric icon IDs is not reliable here).
  f.everyoneItems=f.everyoneItems or {}
  for _,item in ipairs(f.everyoneItems) do item.icon:Hide(); item.name:Hide() end
  if #complete>0 then f.everyone:SetText(L("Everyone has: %s"):format("")) end
  if rowIndex==0 or #complete>0 then
    f.everyone:ClearAllPoints(); f.everyone:SetPoint("TOPLEFT",f,"TOPLEFT",16,y-6); f.everyone:Show()
    local x=16+(f.everyone:GetStringWidth() or 80)+4
    local lineY=y-6
    for i,column in ipairs(complete) do
      local item=f.everyoneItems[i]
      if not item then
        item={icon=iconTexture(f,14),name=f:CreateFontString(nil,"OVERLAY",T.fonts.Small)}
        item.name:SetTextColor(.6,.65,.74); f.everyoneItems[i]=item
      end
      item.name:SetText(column.name)
      local w=14+4+(item.name:GetStringWidth() or #column.name*6)+14
      if x+w>RAID_WIDTH-16 and x>40 then x=16; lineY=lineY-18 end
      item.icon:ClearAllPoints(); item.icon:SetPoint("TOPLEFT",f,"TOPLEFT",x,lineY+1); item.icon:SetTexture(effectTexture(column)); item.icon:Show()
      item.name:ClearAllPoints(); item.name:SetPoint("TOPLEFT",f,"TOPLEFT",x+18,lineY); item.name:Show()
      x=x+w
    end
    y=lineY-16
  else f.everyone:Hide() end
  return y
end

-- Eight group cells: gaps, party effects and warnings; hover for members, click to narrow the rows.
function B:DrawGroupCheckCells(y,showParty)
  local f=self.coverageFrame
  local groups={}
  for _,entry in ipairs(f.players) do
    local g=entry.group>=1 and entry.group or 8
    groups[g]=groups[g] or {}; local list=groups[g]; if #list<5 then list[#list+1]=entry end
  end
  local used=0
  for g=1,8 do if groups[g] then used=math.max(used,g) end end
  for g,cell in ipairs(f.cells) do
    local members=groups[g] or {}
    cell.members=members
    local col,rowIndex=(g-1)%4,math.floor((g-1)/4)
    cell:ClearAllPoints(); cell:SetPoint("TOPLEFT",f,"TOPLEFT",12+col*(CELL_W+6),y-rowIndex*(CELL_H+6))
    local gaps,checked,unavailable=0,false,false
    for _,entry in ipairs(members) do
      if entry.state then unavailable=true
      else
        gaps=gaps+#entry.missing
        checked=checked or next(entry.eligible or {})~=nil
      end
    end
    if gaps>0 then
      cell.count:SetText(L("%d missing"):format(gaps)); cell.count:SetTextColor(.88,.71,.42)
    elseif unavailable then
      cell.count:SetText(L("Unavailable")); cell.count:SetTextColor(.6,.65,.74)
    elseif checked then
      cell.count:SetText(L("OK")); cell.count:SetTextColor(.53,.79,.59)
    else
      cell.count:SetText(#members>0 and "—" or ""); cell.count:SetTextColor(.6,.65,.74)
    end
    if f.groupFilter==g then cell.fill:SetColorTexture(.55,.42,.18,.45) else cell.fill:SetColorTexture(.11,.13,.17,.85) end
    if showParty and #members>0 then
      local effects,warnings=self:GroupCheckPartyStrip(members,f.context,"party")
      -- The full warning when it fits beside the icons, else the short form; the tooltip always has the full text.
      cell.warnings=warnings
      local shown={}
      if warnings[1] then
        local room=CELL_W-12-math.min(#effects,#cell.strip.icons)*(STRIP_ICON+3)-4
        f.measure:SetText(warnings[1])
        shown[1]=(f.measure:GetStringWidth() or 999)<=room and warnings[1] or L("No aura")
      end
      drawStrip(cell.strip,cell,6,-22,effects,shown,CELL_W-12)
    else cell.warnings=nil; hideStrip(cell.strip) end
    cell:SetShown(#members>0 or g<=4)
  end
  return y-(used>4 and 2 or 1)*(CELL_H+6)+6
end

function B:GroupCheckCellTooltip(cell)
  if not GameTooltip or not cell.members then return end
  GameTooltip:SetOwner(cell,"ANCHOR_TOP")
  GameTooltip:SetText(L("Group %d"):format(cell.group))
  for _,warning in ipairs(cell.warnings or {}) do GameTooltip:AddLine(warning,.88,.71,.42) end
  for _,entry in ipairs(cell.members) do
    local right,r,g,b
    if entry.state then right,r,g,b=L(entry.state),.6,.65,.74
    elseif #entry.missing>0 then right,r,g,b=L("Missing: %s"):format(gapText(entry)),1,.63,.44
    else right,r,g,b=L("Covered"),.53,.79,.59 end
    local cr,cg,cb=classColor(entry)
    if type(GameTooltip.AddDoubleLine)=="function" then GameTooltip:AddDoubleLine(entry.name or L("Unknown player"),right,cr,cg,cb,r,g,b)
    else GameTooltip:AddLine((entry.name or "").."  "..right,cr,cg,cb) end
  end
  GameTooltip:AddLine(L("Click to show only this group's gaps."),.66,.71,.79)
  GameTooltip:Show()
end

function B:DrawGroupCheck()
  local f=self.coverageFrame
  local raid=f.mode=="raid"
  local width=RAID_WIDTH
  f:SetWidth(width)
  f.close:ClearAllPoints(); f.close:SetPoint("TOPRIGHT",f,"TOPRIGHT",-8,-5)
  local subtitleRight=width-40
  f.subtitle:SetWidth(math.max(60,subtitleRight-124))
  -- The drag area stops before the close button.
  f.bar:SetWidth(subtitleRight-4)
  f.topRule:SetWidth(width-24); f.bottomRule:SetWidth(width-24)
  if not f.themed and T.Refresh then f.themed=true; T.Refresh() end
  local checks=self:GroupCheckChecks()
  for _,control in ipairs(f.toggles) do control:SetChecked(checks[control.groupCheckKey]==true); if T.Check then T.Check(control) end end
  local y=-66
  local showParty=checks.party
  local function hideTable()
    for _,row in ipairs(f.buffRows) do row:Hide() end
    for _,item in ipairs(f.raidText) do item:Hide() end
    for _,item in ipairs(f.everyoneItems or {}) do item.icon:Hide(); item.name:Hide() end
  end
  if raid then
    for _,row in ipairs(f.rows) do row:Hide() end
    for _,h in ipairs({f.headPlayer,f.headMissing,f.headActive}) do h:Hide() end
    f.listLabel:Hide(); hideStrip(f.listStrip)
    if #(f.visible or {})==0 and not f.groupFilter and not f.unavailable then
      hideTable()
      f.empty:ClearAllPoints(); f.empty:SetPoint("TOPLEFT",16,y-4); f.empty:SetWidth(width-32); f.empty:Show()
      y=y-36
    else
      f.empty:Hide()
      y=self:DrawGroupCheckBuffRows(y)
    end
    local raidEffects=showParty and self:GroupCheckPartyStrip(f.players,f.context,"raid") or {}
    if #raidEffects>0 then
      f.raidLabel:ClearAllPoints(); f.raidLabel:SetPoint("TOPLEFT",f,"TOPLEFT",14,y-7); f.raidLabel:Show()
      local lx=14+math.min(120,(f.raidLabel:GetStringWidth() or 80)+8)
      drawStrip(f.raidStrip,f,lx,y-4,raidEffects,{},width-lx-14)
      y=y-24
    else f.raidLabel:Hide(); hideStrip(f.raidStrip) end
    y=self:DrawGroupCheckCells(y-6,showParty)
  else
    -- Party: effects line, then one line per member (Player | Missing | Active).
    hideTable()
    for _,cell in ipairs(f.cells) do cell:Hide() end
    f.raidLabel:Hide(); hideStrip(f.raidStrip)
    local effects,warnings={},{}
    if showParty then effects,warnings=self:GroupCheckPartyStrip(f.players,f.context) end
    if #effects>0 or #warnings>0 then
      f.listLabel:ClearAllPoints(); f.listLabel:SetPoint("TOPLEFT",f,"TOPLEFT",14,y-7); f.listLabel:Show()
      local lx=14+math.min(120,(f.listLabel:GetStringWidth() or 80)+8)
      drawStrip(f.listStrip,f,lx,y-4,effects,warnings,width-lx-14)
      y=y-26
    else f.listLabel:Hide(); hideStrip(f.listStrip) end
    f.headPlayer:ClearAllPoints(); f.headPlayer:SetPoint("TOPLEFT",f,"TOPLEFT",16,y)
    f.headMissing:ClearAllPoints(); f.headMissing:SetPoint("TOPLEFT",f,"TOPLEFT",LIST_MISSING_X,y)
    f.headActive:ClearAllPoints(); f.headActive:SetPoint("TOPLEFT",f,"TOPLEFT",LIST_ACTIVE_X,y)
    for _,h in ipairs({f.headPlayer,f.headMissing,f.headActive}) do h:Show() end
    y=y-17
    for index,row in ipairs(f.rows) do
      local entry=f.players[index]
      if entry then
        row:ClearAllPoints(); row:SetPoint("TOPLEFT",f,"TOPLEFT",12,y-(index-1)*23)
        row.fill:SetColorTexture(.18,.21,.27,index%2==0 and .16 or .06)
        row.name:SetText(entry.name or L("Unknown player")); row.name:SetTextColor(classColor(entry))
        if entry.state then row.status:SetText(L(entry.state)); row.status:SetTextColor(.66,.71,.79)
        elseif #entry.missing>0 then row.status:SetText(gapText(entry)); row.status:SetTextColor(.94,.65,.55)
        else row.status:SetText(L("Covered")); row.status:SetTextColor(.53,.79,.59) end
        for i,icon in ipairs(row.activeIcons) do setIcon(icon,entry.active[i],false) end
        row:Show()
      else row:Hide() end
    end
    y=y-math.max(1,math.min(5,#f.players))*23
    if #(f.visible or {})==0 then
      f.empty:ClearAllPoints(); f.empty:SetPoint("TOPLEFT",16,y-4); f.empty:SetWidth(width-32); f.empty:Show()
      y=y-36
    else f.empty:Hide() end
  end
  local bottom=-y+6
  f.bottomRule:ClearAllPoints(); f.bottomRule:SetPoint("TOPLEFT",12,-bottom)
  local right=width-12
  if f.report:IsShown() then
    f.report:ClearAllPoints(); f.report:SetPoint("TOPRIGHT",f,"TOPRIGHT",-12,-bottom-8)
    right=width-12-f.report:GetWidth()-12
  end
  f.footer:ClearAllPoints(); f.footer:SetPoint("TOPLEFT",13,-bottom-15); f.footer:SetWidth(math.max(60,right-13))
  f:SetHeight(bottom+40)
end

function B:RenderGroupCheck(mode,players,ctx)
  local f=self.coverageFrame
  if f.mode~=mode then f.groupFilter=nil; f.expanded=nil end
  f.mode,f.players,f.context=mode,players,ctx
  f.visible=self:GroupCheckVisibleColumns(players,ctx)
  local gaps,unknown=0,0
  local watched={}
  for _,entry in ipairs(players) do
    if entry.state then unknown=unknown+1 elseif #entry.missing>0 then gaps=gaps+1 end
    if entry.unit then watched[entry.unit]=true end
  end
  if mode=="raid" then watched.player=true end
  f.watched=watched
  f.unavailable=unknown>0
  local count=#players
  f.subtitle:SetText(mode=="raid" and L("Raid · %d players"):format(count) or L("Party · %d players"):format(count))
  f.report:SetShown(true)
  f.report:SetText(L(mode=="raid" and "Report to raid" or "Report to party"))
  f.report:SetEnabled(gaps>0)
  local summary=L("%d with gaps"):format(gaps)
  if unknown>0 then
    local names,list=displayNames(players),{}
    for _,entry in ipairs(players) do
      if entry.state then list[#list+1]=names[entry]..(entry.state=="Out of range" and " ("..L("range")..")" or entry.state=="Unreadable" and " (?)" or " ("..L(entry.state)..")") end
    end
    summary=summary.." · "..L("Unavailable: %s"):format(table.concat(list,", "))
  end
  f.footer:SetText(summary)
  self:DrawGroupCheck()
end

function B:RefreshGroupCheck()
  local f=self.coverageFrame
  if not f or not f:IsShown() then return end
  if A.Combat() then f:Hide(); return end
  f.dirty={}; f.full=nil
  local mode,players,ctx=self:ReadGroupCheck()
  if not mode then f:Hide(); return end
  self:RenderGroupCheck(mode,players,ctx)
  f:RegisterEvent("UNIT_AURA"); f:RegisterEvent("UNIT_CONNECTION")
  self:ScheduleGroupCheckAvailability()
end

-- Range and life status can change without a roster or aura event. Only probe
-- availability while the window is visible, and rescan auras only on change.
function B:ScheduleGroupCheckAvailability()
  if self.timers and self.timers["group-check-availability"] then return end
  self:StartTimer("group-check-availability",1,function()
    local f=self.coverageFrame
    if not f or not f:IsShown() then return end
    if A.Combat() or not self.db.enabled then f:Hide(); return end
    local mode,count=self:GroupCheckRosterMode()
    if mode~=f.mode or count~=#f.players then self:RefreshGroupCheck(); return end
    for _,entry in ipairs(f.players) do
      if A.Call(UnitGUID,entry.unit)~=entry.guid or availability(entry)~=entry.baseState then
        self:RefreshGroupCheck()
        return
      end
    end
    self:ScheduleGroupCheckAvailability()
  end)
end

-- Re-reads only the players whose auras changed; anything structural falls back to a full read.
function B:RefreshGroupCheckDirty()
  local f=self.coverageFrame
  if not f or not f:IsShown() then return end
  if A.Combat() then f:Hide(); return end
  local mode=self:GroupCheckRosterMode()
  local ctx=f.context
  if f.full or mode~=f.mode or not ctx or not ctx.providers then return self:RefreshGroupCheck() end
  for _,entry in ipairs(f.players) do
    if entry.unit and f.dirty[entry.unit] then
      if A.Call(UnitGUID,entry.unit)~=entry.guid or availability(entry)~=entry.baseState then return self:RefreshGroupCheck() end
      self:ReadGroupCheckPlayer(entry,ctx,ctx.providers)
      if (entry.spiritSeen and not ctx.providers.spiritSeen) or (entry.kingsSeen and not ctx.providers.kingsSeen) then return self:RefreshGroupCheck() end
    end
  end
  f.dirty={}
  self:RenderGroupCheck(f.mode,f.players,ctx)
end

function B:ResetGroupCheckPosition()
  if not self.db then return end
  self.db.groupCheckX,self.db.groupCheckY=nil,nil
  local f=self.coverageFrame
  if f and not A.Combat() then f:ClearAllPoints(); f:SetPoint("CENTER",UIParent,"CENTER",0,-130) end
end

function B:OpenGroupCheck()
  if not self.db or A.Combat() then return end
  local mode=self:GroupCheckRosterMode()
  if mode and not self.db.enabled then return end
  if not mode then self.Print(self:Text("Group check needs a party or raid.")); return end
  local f=self.coverageFrame or self:BuildGroupCheck()
  self.groupCheckDismissed=nil
  f:ClearAllPoints()
  local x,y=self.db.groupCheckX,self.db.groupCheckY
  f:SetPoint("CENTER",UIParent,"CENTER",A.Number(x) and x or 0,A.Number(y) and y or -130)
  f:Show(); self:RefreshGroupCheck()
  return true
end

function B:GroupCheckWantsAuto(mode)
  if not mode or not self:HelperEnabled("helperCoverage") then return false end
  return mode=="raid" or self:GroupCheckAuto()=="all"
end

function B:UpdateCoverageDisplay()
  local f=self.coverageFrame
  if A.Combat() or not self.db.enabled then return end
  if not self:HelperEnabled("helperCoverage") and (not f or not f:IsShown()) then return end
  local mode=self:GroupCheckRosterMode()
  if not f and not self:GroupCheckWantsAuto(mode) then return end
  if not mode then
    self.groupCheckDismissed=nil
    if f and f:IsShown() then f:Hide() end
  elseif self:GroupCheckWantsAuto(mode) and not self.groupCheckDismissed and (not f or not f:IsShown()) then
    self:OpenGroupCheck()
  elseif f and f:IsShown() and f.mode~=mode then self:RefreshGroupCheck() end
end

function B:GroupCheckRosterChanged()
  if self.coverageFrame and self.coverageFrame:IsShown() then self:RefreshGroupCheck() end
  self:UpdateCoverageDisplay()
end

-- Ready checks: open for a raid leader or assist, or a party leader, when the owner opted in.
function B:GroupCheckCanLead(mode)
  if A.Call(UnitIsGroupLeader,"player")==true then return true end
  return mode=="raid" and A.Call(UnitIsGroupAssistant,"player")==true
end

function B:GroupCheckReadyCheck()
  if not self.db or not self.db.enabled or self.db.groupCheckReadyCheck~=true or A.Combat() then return end
  local mode=self:GroupCheckRosterMode()
  if not mode or not self:GroupCheckCanLead(mode) then return end
  return self:OpenGroupCheck()
end

-- Quick toggle for /bt check and Ctrl-click on the minimap button.
function B:ToggleGroupCheck()
  if not self.db then return end
  if A.Combat() then self.Print(self:Text("Group check is available after combat.")); return end
  local f=self.coverageFrame
  if f and f:IsShown() then
    self.groupCheckDismissed=true
    f:Hide(); return false
  end
  return self:OpenGroupCheck()
end

local events=CreateFrame("Frame")
B.groupCheckEvents=events
pcall(events.RegisterEvent,events,"READY_CHECK")
events:SetScript("OnEvent",function(_,event) if event=="READY_CHECK" then B:GroupCheckReadyCheck() end end)
