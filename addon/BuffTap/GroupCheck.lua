-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
-- Out-of-combat buff and consumable coverage for PvE parties and raids.
local _,B=...
local A,T=B.API,B.OptionsTheme
local function L(text) return B:Text(text) end
local function chat(text) return B:ChatText(text) end

local RAID_WIDTH=592
local LIST_MISSING_X,LIST_ACTIVE_X,ACTIVE_ICONS=176,392,9
local CELL_W,CELL_H,BUFF_ROWS,BUFF_LABEL_W,COUNT_W,ROW_LINE_H,COLLAPSE_AFTER=137,44,12,168,56,15,12
local REPORT_LIMIT,REPORT_LINES=245,8
local FOREVER_LEVEL_CAP=60
-- AQ20 drop books in Forever 1.60.1 (Items 21288, 21289, 21298, 21307): not trainer-trained,
-- so level-60 raid providers only expect them when locally known or verified cast in the group.
local BOOK_ONLY_RANKS={[25291]=true,[25916]=true,[25290]=true,[25918]=true,[25289]=true,[25296]=true}
-- Blood Pact Imp grimoire learning levels from Forever 1.60.1 SpellLevels.csv.
local PARTY_RANK_LEVEL={[6307]=4,[7804]=14,[7805]=26,[11766]=38,[11767]=50}
local PALADIN_AURA_FAMILIES={
  devotion={10293,10292,1032,10291,643,10290,465},
  retribution={10301,10300,10299,10298,7294},
  ["shadow-res-aura"]={19896,19895,19876},
  ["frost-res-aura"]={19898,19897,19888},
  ["fire-res-aura"]={19900,19899,19891},
}
local PALADIN_AURA_IDS={19746}
local PALADIN_AURA_FAMILY_BY_ID={}
for family,ids in pairs(PALADIN_AURA_FAMILIES) do
  for _,id in ipairs(ids) do PALADIN_AURA_IDS[#PALADIN_AURA_IDS+1]=id; PALADIN_AURA_FAMILY_BY_ID[id]=family end
end

local required={motw=1,ai=1,fort=1}
local shortName={motw="Mark",ai="Int",fort="Fort",spirit="Spirit"}
-- Divine Spirit is a talent: a priest only counts as a provider once Spirit is seen in the group or you know it.
local SPIRIT_RANKS={14752,14818,14819,27841}
-- Blessings share the Class buffs check. Other players' temporary weapon enchants are outside coverage.
-- 1.34: class buffs and auras are always checked; only consumables are optional.
local CHECKS={"food","flask","elixirs"}
local CHECK_DEFAULTS={food=true,flask=false,elixirs=true}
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
  {key="shout",class="WARRIOR",source="class",scope="raid",name="Battle Shout",spell=6673,icon=132333,ids={25289,11551,11550,11549,6192,5242,6673}},
  {key="paladin",class="PALADIN",source="class",name="Paladin aura",spell=465,icon=135893,ids=PALADIN_AURA_IDS},
  {key="totems",class="SHAMAN",source="class",name="Shaman totems",spell=8075,icon=136023},
  {key="trueshot",class="HUNTER",source="aura",scope="raid",name="Trueshot Aura",spell=19506,icon=132329,ids={20906,20905,19506,1299348,1299346}},
  {key="moonkin",class="DRUID",source="aura",scope="raid",name="Moonkin Aura",spell=24907,icon=136036,ids={24907}},
  {key="pack",class="DRUID",source="aura",scope="raid",name="Leader of the Pack",spell=24932,icon=136112,ids={24932}},
  {key="pact",class="WARLOCK",source="aura",name="Blood Pact",spell=6307,icon=136168,ids={6307,7804,7805,11766,11767}},
  {key="embrace",class="PRIEST",source="aura",name="Vampiric Embrace",spell=15286,icon=136230,ids={15473},note="Shadow priest seen in Shadowform. Vampiric Embrace heals the party from their damage."},
}
B.GroupCheckPartyEffects=PARTY_EFFECTS
local RANKED_PARTY_EFFECTS={shout=true,paladin=true,trueshot=true,pact=true}

function B:GroupCheckChecks()
  local saved=self.db and type(self.db.groupCheckChecks)=="table" and self.db.groupCheckChecks or {}
  local result={buffs=true,party=true}
  for _,key in ipairs(CHECKS) do
    if saved[key]==nil then result[key]=CHECK_DEFAULTS[key] else result[key]=saved[key]==true end
  end
  return result
end

function B:SetGroupCheckCheck(key,value)
  if CHECK_DEFAULTS[key]==nil or not self.db then return end
  if type(self.db.groupCheckChecks)~="table" then self.db.groupCheckChecks={} end
  self.db.groupCheckChecks[key]=value==true
  if self.options and self.options.checkPage then self:UpdateCheckSettings() end
  if self.coverageFrame and self.coverageFrame:IsShown() then self:RefreshGroupCheck() end
  if self.groupCheckStrip and self.groupCheckStrip:IsShown() then self:UpdateGroupCheckStrip() end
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

-- Blessings in Forever: Might, Wisdom and Kings (talent), single or Greater. Light, Salvation and Sanctuary
-- are not blessings here (owner-confirmed for Light, 1.34.0). Each paladin gives one blessing per player,
-- so a player should carry as many as there are paladins, capped by the kinds that suit their class:
-- Might not for pure casters, Wisdom not for warriors and rogues, Kings once seen.
local BLESSING_FAMILY={bok="kings",gbok="kings",bom="might",gbom="might",bow="wisdom",gbow="wisdom"}
local NO_MIGHT={MAGE=true,WARLOCK=true,PRIEST=true}
local NO_WISDOM={WARRIOR=true,ROGUE=true}
-- The blessing kinds that suit this class and are available, in display order.
local BLESSING_NAMES={might="Might",wisdom="Wisdom",kings="Kings"}
local function blessingSuits(class,providers)
  local level,suits=providers.PALADIN or 0,{}
  if level>=4 and not NO_MIGHT[class] then suits[#suits+1]="might" end
  if level>=14 and not NO_WISDOM[class] then suits[#suits+1]="wisdom" end
  if providers.kingsSeen then suits[#suits+1]="kings" end
  return suits
end
local function blessingNeed(class,providers)
  local suits=blessingSuits(class,providers)
  return math.min(providers.paladins or 0,#suits),suits
end

-- Only suitable kinds count: Might on a mage is not one of the mage's blessings.
local function blessingState(class,providers,present)
  local need,suits=blessingNeed(class,providers)
  local have,missing=0,{}
  for _,kind in ipairs(suits) do
    if present[kind] then have=have+1 else missing[#missing+1]=kind end
  end
  return {have=math.min(have,need),need=need,missing=missing}
end

-- "Light, Kings" when all of them are needed, otherwise "1 of Light/Kings".
local function blessingMissingText(b,text)
  if not b or b.need<=0 or b.have>=b.need then return nil end
  text=text or L
  local names={}
  for _,kind in ipairs(b.missing or {}) do names[#names+1]=text(BLESSING_NAMES[kind] or kind) end
  if #names==0 then return b.have.."/"..b.need end
  local short=b.need-b.have
  if short>=#names then return table.concat(names,", ") end
  return text("%d of %s"):format(short,table.concat(names,"/"))
end
B.GroupCheckBlessingMissingText=blessingMissingText

local function spellName(id,fallback)
  local name=A.Call(C_Spell and C_Spell.GetSpellName,id)
  return A.Text(name) and name or fallback
end

local function blessingLowRankText(kinds,text)
  if type(kinds)~="table" or #kinds==0 then return nil end
  text=text or L
  local names={}
  for _,kind in ipairs(kinds) do names[#names+1]=text(BLESSING_NAMES[kind] or kind) end
  return table.concat(names,", ")
end
B.GroupCheckBlessingLowRankText=blessingLowRankText

-- Everything the readers need, built once per full read. Consumables are only checked inside dungeons and raids.
function B:GroupCheckContext(forceInstance)
  local checks=self:GroupCheckChecks()
  local inGroupInstance=self:InGroupInstance()==true
  local inInstance=forceInstance==true or (self.db and self.db.groupCheckConsumablesEverywhere==true) or inGroupInstance
  local ctx={checks=checks,columns={},tracked={},partyIDs={},partyRankColumns={},blessingChecks={},instance=inInstance,checkRanks=inGroupInstance}
  for _,def in ipairs(self:CoverageDefinitions()) do
    local spellID=def.ranks[1]
    local name=spellName(spellID,def.name)
    local ids,names=self:BuffCoverage(def,{id=spellID,name=name})
    local check={ids=ids,names=names,def=def,minLevel=required[def.key],spellID=spellID,name=name,icon=def.icon}
    ctx.tracked[#ctx.tracked+1]=check
    if def.key=="bom" then ctx.blessingChecks.might=check
    elseif def.key=="bow" then ctx.blessingChecks.wisdom=check end
    if def.key=="spirit" and checks.buffs then
      local maxRank=def.ranks[#def.ranks]
      local maxName=spellName(maxRank,def.name)
      check.extraName=A.Fold(maxName)
      ctx.columns[#ctx.columns+1]={key="spirit",name=maxName,short=L(shortName.spirit),icon=def.icon,def=def,talent=true,
        provider="PRIEST",minLevel=30,rankCheck=check,chatName=self:ChatSpellName(maxRank,maxName) or maxName}
    elseif check.minLevel and checks.buffs then
      ctx.columns[#ctx.columns+1]={key=def.key,name=name,short=L(shortName[def.key]),icon=def.icon,def=def,
        provider=def.class,minLevel=check.minLevel,rankCheck=check,chatName=self:ChatSpellName(spellID,name) or name}
    end
  end
  if checks.buffs then
    ctx.columns[#ctx.columns+1]={key="blessing",name=L("Blessings"),short=L("Blessings"),icon=135995,provider="PALADIN",minLevel=4,
      blessingRankChecks=ctx.blessingChecks,chatName=chat("Blessings")}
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
      ctx.columns[#ctx.columns+1]={key=column.key,name=L(column.label),short=L(column.short),icon=column.icon,consumable=true,report=column.report,check=column.check}
    end
  end
  for _,effect in ipairs(PARTY_EFFECTS) do
    for _,id in ipairs(effect.ids or {}) do ctx.partyIDs[id]=effect.key end
    if inGroupInstance and RANKED_PARTY_EFFECTS[effect.key] then
      local name=spellName(effect.spell,effect.name)
      if effect.key=="paladin" then name=L(effect.name) end
      local column={key=effect.key,name=name,short=name,icon=effect.icon,rankOnly=true,
        chatName=effect.key=="paladin" and chat(effect.name) or (self:ChatSpellName(effect.spell,name) or (self:ChatInEnglish() and effect.name or name))}
      ctx.partyRankColumns[effect.key]=column
      ctx.columns[#ctx.columns+1]=column
    end
  end
  -- Alphabetical, class buffs first, then consumables; the window, list and report all use this order.
  table.sort(ctx.columns,function(a,b)
    if (a.consumable==true)~=(b.consumable==true) then return not a.consumable end
    return tostring(a.name)<tostring(b.name)
  end)
  return ctx
end

local function columnApplies(column,player,providers)
  if column.rankOnly then return false end
  if column.consumable then return true end
  if column.talent and not providers.spiritSeen then return false end
  if (providers[column.provider] or 0)<column.minLevel then return false end
  return mayReceive(column.def,player.class)
end

-- Reads one player's auras into active effects, eligibility and confirmed gaps. Any doubt leaves no gap.
function B:ReadGroupCheckPlayer(player,ctx,providers)
  player.active,player.missing,player.eligible,player.party,player.partyAuras={},{},{},{},{}
  player.lowRank,player.lowRankOnly,player.partyLowRank=nil,nil,nil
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
      if check.ids[id] or check.names[name] or (check.extraName and name==check.extraName) then
        hits[check.def.key]=true; relevant=true
        if check.def.key=="spirit" then player.spiritSeen=true end
        if check.def.kind=="blessing" then
          local family=BLESSING_FAMILY[check.def.key] or check.def.coverage or check.def.key
          if not kinds[family] then kinds[family]=true; kindCount=kindCount+1 end
          if family=="kings" then player.kingsSeen=true end
        end
      end
    end
    if ctx.food.ids[id] or ctx.food.names[name] then food=true; relevant=true end
    if ctx.flask.ids[id] or ctx.flask.names[name] then flask=true; relevant=true end
    if ctx.elixir.ids[id] or ctx.elixir.names[name] then elixir=true; relevant=true end
    if id and ctx.partyIDs[id] then
      local partyKey=ctx.partyIDs[id]
      player.party[partyKey]=true
      player.partyAuras[partyKey]=player.partyAuras[partyKey] or {}
      player.partyAuras[partyKey][#player.partyAuras[partyKey]+1]=aura
    end
    if id and not aura.name and not relevant and not ctx.partyIDs[id] then incomplete=true end
    local key=id or name
    if relevant and not added[key] then added[key]=true; player.active[#player.active+1]=aura end
  end
  if incomplete then player.state="Unreadable"; player.missing={}; player.party={}; player.partyAuras={}; return player end
  player.blessings=blessingState(player.class,providers,kinds)
  local have={blessing=player.blessings.have>=player.blessings.need,food=food,flask=flask,elixir=elixir}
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

-- Compare the strength of single and group versions using their verified Forever strength tiers.
-- Other spellbooks are private. A readable cast by a roster member is evidence of their rank.
-- Level-60 raid providers expect all trainer-trained ranks; AQ20 drop books still require evidence.
local function checkGroupRanks(self,players,ctx)
  if not ctx.checkRanks then return end
  local roster,rosterInfo,sources,sourceInfo={},{},{},{}
  local function lookupSource(unit)
    if not unit then return nil end
    if sources[unit]==nil then
      local guid=A.Call(UnitGUID,unit)
      sources[unit]=roster[guid] or false
      sourceInfo[unit]=rosterInfo[guid] or false
    end
    return sources[unit] or nil,sourceInfo[unit] or nil
  end
  for _,player in ipairs(players) do
    if player.guid and (not player.baseState or player.baseState=="Dead") then
      roster[player.guid]=player.class
      rosterInfo[player.guid]=player
    end
    if player.lowRankOnly then
      for i=#player.missing,1,-1 do
        if player.lowRankOnly[player.missing[i].key] then table.remove(player.missing,i) end
      end
    end
    for key in pairs(player.partyLowRank or {}) do player.eligible[key]=nil end
    player.lowRank,player.lowRankOnly,player.partyLowRank=nil,nil,nil
    if player.blessings then player.blessings.lowRank=nil end
  end
  local function alreadyMissing(player,key)
    for _,gap in ipairs(player.missing) do if gap.key==key then return true end end
    return false
  end
  -- Rank-only columns vanish when the last weak buff is upgraded. Remember
  -- actual comparisons for this read without adding covered rows to Details.
  ctx.partyRankChecked=false
  local function weakPartyRank(level,known)
    if level<=0 or known<=0 then return false end
    ctx.partyRankChecked=true
    return level<known
  end
  local function flagPartyRank(player,key)
    player.partyLowRank=player.partyLowRank or {}
    player.partyLowRank[key]=true
    player.lowRank=player.lowRank or {}
    player.lowRank[key]=true
    player.lowRankOnly=player.lowRankOnly or {}
    player.lowRankOnly[key]=true
    player.eligible[key]=true
    player.missing[#player.missing+1]=ctx.partyRankColumns[key]
  end
  local localProvider=rosterInfo[A.Call(UnitGUID,"player")]
  for _,column in ipairs(ctx.columns) do
    local check=column.rankCheck
    if check then
      local known,active={},{}
      for id in pairs(check.ids) do
        local level=self.RankLevel[id]
        if A.Number(level) and A.Known(id) then known[level]=true end
      end
      local maxLevelProvider=(ctx.providers[column.provider] or 0)>=FOREVER_LEVEL_CAP
      if column.talent then
        maxLevelProvider=next(known)~=nil and localProvider and localProvider.class==column.provider
          and A.Number(localProvider.level) and localProvider.level>=FOREVER_LEVEL_CAP
      end
      for _,player in ipairs(players) do
        if not player.state then
          local level,unknown=0,false
          for _,aura in ipairs(player.active) do
            local trained=check.ids[aura.spellId] and self.RankLevel[aura.spellId]
            if A.Number(trained) then
              level=math.max(level,trained)
              local srcClass,source=lookupSource(aura.sourceUnit)
              if srcClass==column.provider then
                known[trained]=true
                if column.talent and source and A.Number(source.level) and source.level>=FOREVER_LEVEL_CAP then
                  maxLevelProvider=true
                end
              end
            elseif check.names[A.Fold(aura.name)] or (check.extraName and check.extraName==A.Fold(aura.name)) then
              unknown=true
            end
          end
          if level>0 and not unknown then active[player]=level end
        end
      end
      if ctx.raid and maxLevelProvider then
        for _,id in ipairs(column.def.ranks) do
          local level=self.RankLevel[id]
          if not BOOK_ONLY_RANKS[id] and A.Number(level) then known[level]=true end
        end
      end
      for player,level in pairs(active) do
        if player.eligible[column.key] and A.Number(player.level) and player.level>0 then
          for trained in pairs(known) do
            if trained>level and trained<=player.level+10 then
              player.lowRank=player.lowRank or {}
              player.lowRank[column.key]=true
              if not alreadyMissing(player,column.key) then
                player.lowRankOnly=player.lowRankOnly or {}
                player.lowRankOnly[column.key]=true
                player.missing[#player.missing+1]=column
              end
              break
            end
          end
        end
      end
    elseif column.blessingRankChecks then
      -- Ranked blessings: Might and Wisdom only. Kings (20217) and Greater Kings (25898) share +10% strength.
      local knownByKind,activeByKind={might={},wisdom={}},{might={},wisdom={}}
      local paladinLevel=ctx.providers.PALADIN or 0
      for _,kind in ipairs({"might","wisdom"}) do
        local bcheck=column.blessingRankChecks[kind]
        if bcheck then
          local known=knownByKind[kind]
          for id in pairs(bcheck.ids) do
            local level=self.RankLevel[id]
            if A.Number(level) and A.Known(id) then known[level]=true end
          end
          if ctx.raid and paladinLevel>=FOREVER_LEVEL_CAP then
            for _,id in ipairs(bcheck.def.ranks) do
              local level=self.RankLevel[id]
              if not BOOK_ONLY_RANKS[id] and A.Number(level) then known[level]=true end
            end
          end
          for _,player in ipairs(players) do
            if not player.state then
              local level,unknown=0,false
              for _,aura in ipairs(player.active) do
                local trained=bcheck.ids[aura.spellId] and self.RankLevel[aura.spellId]
                if A.Number(trained) then
                  level=math.max(level,trained)
                  local srcClass=lookupSource(aura.sourceUnit)
                  if srcClass=="PALADIN" then known[trained]=true end
                elseif bcheck.names[A.Fold(aura.name)] then
                  unknown=true
                end
              end
              if level>0 and not unknown then activeByKind[kind][player]=level end
            end
          end
        end
      end
      for _,player in ipairs(players) do
        if not player.state and player.eligible.blessing and A.Number(player.level) and player.level>0 then
          local suits=blessingSuits(player.class,ctx.providers)
          local lowKinds={}
          for _,kind in ipairs(suits) do
            local level=activeByKind[kind] and activeByKind[kind][player]
            if level then
              for trained in pairs(knownByKind[kind] or {}) do
                if trained>level and trained<=player.level+10 then lowKinds[#lowKinds+1]=kind; break end
              end
            end
          end
          if #lowKinds>0 then
            player.lowRank=player.lowRank or {}
            player.lowRank.blessing=lowKinds
            if player.blessings then player.blessings.lowRank=lowKinds end
            if not alreadyMissing(player,"blessing") then
              player.lowRankOnly=player.lowRankOnly or {}
              player.lowRankOnly.blessing=true
              player.missing[#player.missing+1]=column
            end
          end
        end
      end
    end
  end
  -- Verifiable ranked party effects (display-only strip note when active; never flagged as missing).
  local function partyRank(id) return self.RankLevel[id] or PARTY_RANK_LEVEL[id] end
  -- Battle Shout (raid-wide): local Warrior + verified roster Warrior casts + L60 raid trained ranks (up to L52).
  local shoutDef=self:FindBuff("battle-shout")
  if shoutDef then
    local known={}
    for _,id in ipairs(shoutDef.ranks) do
      local level=partyRank(id)
      if A.Number(level) and A.Known(id) then known[level]=true end
      if ctx.raid and (ctx.providers.WARRIOR or 0)>=FOREVER_LEVEL_CAP and not BOOK_ONLY_RANKS[id] and A.Number(level) then known[level]=true end
    end
    for _,player in ipairs(players) do
      for _,aura in ipairs(player.partyAuras and player.partyAuras.shout or {}) do
        local level=partyRank(aura.spellId)
        if A.Number(level) and lookupSource(aura.sourceUnit)=="WARRIOR" then known[level]=true end
      end
    end
    local maxKnown=0; for level in pairs(known) do if level>maxKnown then maxKnown=level end end
    if maxKnown>0 then
      for _,player in ipairs(players) do
        local best=0
        for _,aura in ipairs(player.partyAuras and player.partyAuras.shout or {}) do
          local level=partyRank(aura.spellId); if A.Number(level) and level>best then best=level end
        end
        if weakPartyRank(best,maxKnown) then flagPartyRank(player,"shout") end
      end
    end
  end
  -- Trueshot Aura (raid-wide talent): local Hunter + verified roster Hunter casts + verified L60 raid caster.
  local trueshotDef=self:FindBuff("trueshot")
  if trueshotDef then
    local known={}
    for _,id in ipairs(trueshotDef.ranks) do
      local level=partyRank(id)
      if A.Number(level) and A.Known(id) then known[level]=true end
    end
    for _,player in ipairs(players) do
      for _,aura in ipairs(player.partyAuras and player.partyAuras.trueshot or {}) do
        local level=partyRank(aura.spellId)
        local srcClass,srcPlayer=lookupSource(aura.sourceUnit)
        if A.Number(level) and srcClass=="HUNTER" then
          known[level]=true
          if ctx.raid and srcPlayer and A.Number(srcPlayer.level) and srcPlayer.level>=FOREVER_LEVEL_CAP then
            for _,id in ipairs(trueshotDef.ranks) do local l=partyRank(id); if A.Number(l) then known[l]=true end end
          end
        end
      end
    end
    local maxKnown=0; for level in pairs(known) do if level>maxKnown then maxKnown=level end end
    if maxKnown>0 then
      for _,player in ipairs(players) do
        local best=0
        for _,aura in ipairs(player.partyAuras and player.partyAuras.trueshot or {}) do
          local level=partyRank(aura.spellId); if A.Number(level) and level>best then best=level end
        end
        if weakPartyRank(best,maxKnown) then flagPartyRank(player,"trueshot") end
      end
    end
  end
  -- Paladin auras (party-scoped): compare strictly within the same active ranked aura family (never Concentration).
  local knownAura,subgroupMaxPaladin={},{}
  local function notePaladinAura(group,family,level)
    if not group or group<1 then return end
    knownAura[group]=knownAura[group] or {}
    knownAura[group][family]=math.max(knownAura[group][family] or 0,level)
  end
  for _,player in ipairs(players) do
    if player.class=="PALADIN" and (not player.baseState or player.baseState=="Dead") and A.Number(player.level) then
      local g=player.group or 1
      subgroupMaxPaladin[g]=math.max(subgroupMaxPaladin[g] or 0,player.level)
    end
  end
  if localProvider and localProvider.class=="PALADIN" then
    for family,ids in pairs(PALADIN_AURA_FAMILIES) do
      for _,id in ipairs(ids) do
        local level=partyRank(id)
        if A.Number(level) and A.Known(id) then notePaladinAura(localProvider.group,family,level) end
      end
    end
  end
  for _,player in ipairs(players) do
    for _,aura in ipairs(player.partyAuras and player.partyAuras.paladin or {}) do
      local family=PALADIN_AURA_FAMILY_BY_ID[aura.spellId]
      local level=family and partyRank(aura.spellId)
      local sourceClass,source=lookupSource(aura.sourceUnit)
      if family and A.Number(level) and sourceClass=="PALADIN" and source then
        notePaladinAura(source.group,family,level)
      end
    end
  end
  for _,player in ipairs(players) do
    local bestByFamily={}
    for _,aura in ipairs(player.partyAuras and player.partyAuras.paladin or {}) do
      local family=PALADIN_AURA_FAMILY_BY_ID[aura.spellId]
      local level=family and partyRank(aura.spellId)
      if family and A.Number(level) then
        local cur=bestByFamily[family] or {level=0}
        if level>cur.level then cur.level=level; cur.sourceUnit=aura.sourceUnit end
        bestByFamily[family]=cur
      end
    end
    for family,info in pairs(bestByFamily) do
      local group=player.group or 0
      local maxKnown=knownAura[group] and knownAura[group][family] or 0
      if ctx.raid and group>0 then
        local _,srcPlayer=lookupSource(info.sourceUnit)
        local casterMax=(srcPlayer and srcPlayer.group==group and A.Number(srcPlayer.level) and srcPlayer.level)
          or subgroupMaxPaladin[group] or 0
        if casterMax>=FOREVER_LEVEL_CAP then
          for _,id in ipairs(PALADIN_AURA_FAMILIES[family]) do
            local l=partyRank(id); if A.Number(l) and l>maxKnown then maxKnown=l end
          end
        end
      end
      if weakPartyRank(info.level,maxKnown) then
        flagPartyRank(player,"paladin"); break
      end
    end
  end
  -- A stronger Blood Pact observed in a different subgroup is unavailable here.
  -- An Imp's level alone does not establish which Grimoires it has learned.
  local maxPact={}
  for _,player in ipairs(players) do
    local best=0
    if player.group and player.group>0 then
      for _,aura in ipairs(player.partyAuras and player.partyAuras.pact or {}) do
        local level=partyRank(aura.spellId)
        if A.Number(level) and level>best then best=level end
      end
      maxPact[player.group]=math.max(maxPact[player.group] or 0,best)
    end
  end
  for _,player in ipairs(players) do
    local best=0
    for _,aura in ipairs(player.partyAuras and player.partyAuras.pact or {}) do
      local level=partyRank(aura.spellId); if A.Number(level) and level>best then best=level end
    end
    if weakPartyRank(best,maxPact[player.group] or 0) then flagPartyRank(player,"pact") end
  end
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
  local myGUID=A.Call(UnitGUID,"player")
  local localProvider
  for index=1,count do
    local unit=mode=="raid" and "raid"..index or index==1 and "player" or "party"..(index-1)
    local player=rosterEntry(unit,index,mode)
    if A.Text(player.class) then classes[player.class]=true end
    -- Death prevents checking this recipient's auras, but does not change the group's buff roster.
    local deadProvider=player.baseState=="Dead" and A.Text(player.guid) and player.name
      and A.Text(player.class) and A.Call(UnitIsConnected,unit)==true
    if (not player.baseState or deadProvider) and A.Number(player.level) then
      providers[player.class]=math.max(player.level,providers[player.class] or 0)
      if player.class=="PALADIN" and player.level>=4 then providers.paladins=(providers.paladins or 0)+1 end
      if A.Text(myGUID) and player.guid==myGUID then localProvider=player.class end
    end
    players[#players+1]=player
  end
  local ctx=self:GroupCheckContext()
  ctx.providers,ctx.classes,ctx.raid=providers,classes,mode=="raid"
  if localProvider=="PALADIN" and (A.Known(20217) or A.Call(IsPlayerSpell,20217)==true) then providers.kingsSeen=true end
  if localProvider=="PRIEST" then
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
  checkGroupRanks(self,players,ctx)
  self.groupCheckContext=ctx
  return mode,players,ctx
end

local function firstName(name) return A.Text(name) and name:match("^(%S+)") or name end

-- Sample data for the beta-only previews (strip and window). Real spell IDs, invented names, never sent to chat.
local sampleNames={
  "Alder Vale","Mira Oak","Fen Ash","Cora Dawn","Voss Reed","Bram Forge","Lyra Ember","Doran Moss","Nessa Brook","Tarin Finch",
  "Iona Star","Rowan Pike","Orrin Wren","Sela Mist","Maren Stone","Wren Frost","Kestrel Vale","Reed Hollow","Dessa Flare","Linn Thorn",
  "Hale Briar","Isel Dune","Corin Lark","Tamsin Gale","Odo Fern","Petra Cliff","Quill Marsh","Rhea Bloom","Sorin Peak","Talia Brook",
  "Ulric Holt","Vela Shore","Wyn Ashby","Yara Glen","Zeb Moor","Ansel Crag","Brisa Dell","Cade Rowe","Delia Ford","Emry Hart",
}
local sampleGroups={
  {"WARRIOR","WARRIOR","PALADIN","PRIEST","DRUID"},{"WARRIOR","ROGUE","ROGUE","WARRIOR","PALADIN"},{"ROGUE","ROGUE","WARRIOR","HUNTER","DRUID"},
  {"HUNTER","HUNTER","HUNTER","PALADIN","WARRIOR"},{"MAGE","MAGE","MAGE","MAGE","PALADIN"},{"WARLOCK","WARLOCK","WARLOCK","PRIEST","MAGE"},
  {"PRIEST","PRIEST","DRUID","PALADIN","PRIEST"},{"PRIEST","DRUID","PALADIN","MAGE","WARLOCK"},
}
local sampleMissing={spirit={2,22,23,26},fort={7,18,34},motw={23},ai={13,28},blessing={4,31,32},food={6,10,15,26,37},
  flask={1,2,5,8,10,11,14,16,17,19,22,23,25,27,29,30,32,33,35,36,38},elixir={10,19,27}}
local sampleState={[39]="Out of range",[40]="Out of range",[21]="Unreadable"}
local sampleParty={[13]="trueshot",[27]="pact",[34]="embrace",[37]="moonkin"}
local sampleActive={fort={10938,"Power Word: Fortitude",135987},motw={9885,"Mark of the Wild",136078},ai={10157,"Arcane Intellect",135932},
  spirit={27681,"Prayer of Spirit",135946},blessing={25782,"Greater Blessing of Might",135908},food={1249520,"Well Fed",134062},flask={17628,"Flask of Supreme Power","Interface\\Icons\\INV_Potion_41"},
  elixir={17538,"Elixir of the Mongoose","Interface\\Icons\\INV_Potion_32"}}

function B:PreviewGroupCheck(kind)
  local ctx=self:GroupCheckContext(true)
  local providers={spiritSeen=true,kingsSeen=true,paladins=0}
  ctx.providers,ctx.classes=providers,{}
  local lists={}
  for key,indexes in pairs(sampleMissing) do lists[key]={}; for _,i in ipairs(indexes) do lists[key][i]=true end end
  local players={}
  local picks
  -- Sample party: a paladin, priest, druid and mage, so class buffs and blessings are demonstrated too.
  if kind~="raid" then picks={4,7,23,3,5} end
  for n=1,picks and #picks or 40 do
    local i=picks and picks[n] or n
    local class=sampleGroups[math.ceil(i/5)][(i-1)%5+1]
    providers[class]=60
    if class=="PALADIN" then providers.paladins=providers.paladins+1 end
  end
  for n=1,picks and #picks or 40 do
    local i=picks and picks[n] or n
    local group=math.ceil(i/5)
    local class=sampleGroups[group][(i-1)%5+1]
    ctx.classes[class]=true
    local player={name=sampleNames[i],class=class,group=picks and 1 or group,active={},missing={},eligible={},party={},sample=true}
    player.state=picks and (n==4 and "Unreadable" or nil) or sampleState[i]
    if not player.state then
      if sampleParty[i] then player.party[sampleParty[i]]=true end
      local need,suits=blessingNeed(class,providers)
      local keep=lists.blessing[i] and math.max(0,need-(i%2==0 and 2 or 1)) or need
      local present={}
      for n=1,keep do if suits[n] then present[suits[n]]=true end end
      player.blessings=blessingState(class,providers,present)
      for _,column in ipairs(ctx.columns) do
        if columnApplies(column,player,providers) then
          player.eligible[column.key]=true
          if column.key=="blessing" then
            if player.blessings.have<player.blessings.need then player.missing[#player.missing+1]=column end
          elseif lists[column.key] and lists[column.key][i] then player.missing[#player.missing+1]=column
          elseif sampleActive[column.key] then
            local s=sampleActive[column.key]
            player.active[#player.active+1]={spellId=s[1],name=spellName(s[1],s[2]),icon=s[3]}
          end
        end
      end
    end
    players[#players+1]=player
  end
  return players,ctx
end

-- Samples are a beta-only aid for trying Group check without a group; stable builds never show them.
function B:GroupCheckSamplesAllowed()
  return type(self.version)=="string" and self.version:find("beta",1,true)~=nil
end

local function localPrint(text)
  local frame=DEFAULT_CHAT_FRAME
  if frame and type(frame.AddMessage)=="function" then pcall(frame.AddMessage,frame,text,1,.82,0) end
end

-- Players Group check could not check (out of range, unreadable, offline, dead). Never assume they are covered.
local READY_ICON,WAITING_ICON="Interface\\RaidFrame\\ReadyCheck-Ready","Interface\\RaidFrame\\ReadyCheck-Waiting"
local function uncheckedGap(players)
  local entries={}
  for _,player in ipairs(players or {}) do if player.state then entries[#entries+1]=player end end
  if #entries==0 then return nil end
  return {unchecked=true,column={key="unchecked",name=L("Not checked"),short=L("Not checked"),icon=WAITING_ICON},entries=entries}
end

-- Confirmed gaps by check, in column order: {column, entries}. Unavailable players never count.
function B:GroupCheckGaps(players,ctx)
  local gaps={}
  for _,column in ipairs(ctx and ctx.columns or {}) do
    local entries={}
    for _,player in ipairs(players or {}) do
      if not player.state then
        for _,gap in ipairs(player.missing or {}) do if gap.key==column.key then entries[#entries+1]=player end end
      end
    end
    if #entries>0 then gaps[#gaps+1]={column=column,entries=entries} end
  end
  return gaps
end

function B:GroupCheckReportLines(players,ctx)
  local counts={}
  for _,player in ipairs(players) do
    local first=firstName(player.name); if first then counts[first]=(counts[first] or 0)+1 end
  end
  local lines,omitted={},0
  local function add(line)
    if #lines<REPORT_LINES then lines[#lines+1]=line else omitted=omitted+1 end
  end
  local function emit(names,build)
    local list=""
    for _,name in ipairs(names) do
      local candidate=list=="" and name or list..", "..name
      if #build(candidate)>REPORT_LIMIT and list~="" then add(build(list)); candidate=name end
      list=candidate
    end
    if list~="" then add(build(list)) end
  end
  for _,column in ipairs(ctx and ctx.columns or {}) do
    local names,lowRank={},{}
    for _,player in ipairs(players) do
      if not player.state and player.name then
        for _,gap in ipairs(player.missing) do
          if gap.key==column.key then
            local first=firstName(player.name)
            local baseLabel=(counts[first] or 0)>1 and player.name or first
            if column.key=="blessing" then
              local missingText=blessingMissingText(player.blessings,chat)
              local lowKinds=player.lowRank and player.lowRank.blessing
              local lowText=blessingLowRankText(lowKinds,chat)
              if missingText then names[#names+1]=baseLabel.." ("..missingText..")" end
              if lowText then lowRank[#lowRank+1]=baseLabel.." ("..lowText..")" end
              if not missingText and not lowText then names[#names+1]=baseLabel end
            else
              local list=player.lowRank and player.lowRank[column.key] and lowRank or names
              list[#list+1]=baseLabel
            end
          end
        end
      end
    end
    if #names>0 then
      local format=column.report and chat(column.report) or chat("[BuffTap] Missing %s: %s")
      emit(names,function(list) return column.report and format:format(list) or format:format(column.chatName or column.name,list) end)
    end
    if #lowRank>0 then
      local format=chat("[BuffTap] Low rank %s: %s")
      emit(lowRank,function(list) return format:format(column.chatName or column.name,list) end)
    end
  end
  if omitted>0 then lines[#lines+1]=chat("[BuffTap] +%d more, see Group check"):format(omitted) end
  return lines
end

local function destination(mode)
  if LE_PARTY_CATEGORY_INSTANCE and A.Call(IsInGroup,LE_PARTY_CATEGORY_INSTANCE)==true then return "INSTANCE_CHAT" end
  return mode=="raid" and "RAID" or "PARTY"
end

function B:ReportGroupCheck(source)
  if not self:ModuleOn("groupcheck") then return false end
  local f,strip=self.coverageFrame,self.groupCheckStrip
  local fromStrip=source=="strip"
  local host=fromStrip and strip or f
  if not host or not host:IsShown() or not self.db.enabled or A.Combat() or GetTime()<(self.groupCheckReportAfter or 0) then return end
  local function status(message)
    if not fromStrip and f.footer then f.footer:SetText(message) else localPrint("BuffTap: "..message) end
  end
  -- Samples (beta only) print the exact lines locally so the format can be checked without a group.
  if host.preview then
    local lines=self:GroupCheckReportLines(host.players,host.context)
    if #lines==0 then status(L("No confirmed gaps to report.")); return end
    for _,text in ipairs(lines) do localPrint(L("Preview, not sent:").." "..text) end
    status(L("Preview shown in your chat only."))
    return true
  end
  if A.Call(IsInGroup)~=true then return end
  local mode,players,ctx=self:ReadGroupCheck()
  if not mode then return end
  local channel=destination(mode)
  for _,player in ipairs(players) do
    if player.guid~=A.Call(UnitGUID,player.unit) then player.state="Unreadable" end
  end
  if f and f:IsShown() then self:RenderGroupCheck(mode,players,ctx) end
  local lines=self:GroupCheckReportLines(players,ctx)
  if #lines==0 then status(L("No confirmed gaps to report.")); return end
  local send=C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
  if type(send)~="function" or self:GroupCheckRosterMode()~=mode or destination(mode)~=channel then return end
  if C_ChatInfo and type(C_ChatInfo.InChatMessagingLockdown)=="function" and A.Call(C_ChatInfo.InChatMessagingLockdown)~=false then
    status(L("Chat report could not be sent.")); return
  end
  self.groupCheckReportAfter=GetTime()+10
  for _,text in ipairs(lines) do
    local ok,result=pcall(send,text,channel)
    if not ok or result==false then status(L("Chat report could not be sent.")); return end
  end
  if not fromStrip then status(L("Group check report sent.")) end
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
    if icon.lowRank then GameTooltip:AddLine(L("Low rank"),1,.63,.44) end
    if effect.note then GameTooltip:AddLine(L(effect.note),.77,.84,.92,true) end
  elseif not icon.gap and effect.spellId and type(GameTooltip.SetSpellByID)=="function" then GameTooltip:SetSpellByID(effect.spellId)
  else GameTooltip:SetText(effect.name or L("Active effect")) end
  if icon.gap and not icon.party then GameTooltip:AddLine(L("Missing"),1,.63,.44)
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
  local present,seen,lowRank={},{},{}
  for _,entry in ipairs(members) do
    if A.Text(entry.class) then present[entry.class]=true end
    for key in pairs(entry.party or {}) do seen[key]=true end
    for key in pairs(entry.partyLowRank or {}) do lowRank[key]=true end
  end
  local effects,warnings={},{}
  for _,effect in ipairs(PARTY_EFFECTS) do
    local wanted=scope==nil or (scope=="raid")==(effect.scope=="raid")
    if wanted and ((effect.source=="class" and present[effect.class]) or seen[effect.key]) then
      effects[#effects+1]={effect=effect,confirmed=seen[effect.key]==true,lowRank=lowRank[effect.key]==true or nil}
    end
  end
  -- 1.34: auras show only what a group has; missing auras are not flagged (owner decision).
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
      icon:SetPoint("TOPLEFT",parent,"TOPLEFT",cx,y); setIcon(icon,partyEffectView(item.effect),item.lowRank==true)
      icon.party=true; icon.confirmed=item.confirmed; icon.lowRank=item.lowRank==true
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

local function lowRankText(entry,key)
  local value=entry.lowRank and entry.lowRank[key]
  if not value then return nil end
  if key=="blessing" and type(value)=="table" then
    local detail=blessingLowRankText(value)
    return detail and L("Low rank: %s"):format(detail) or L("Low rank")
  end
  return L("Low rank")
end

local function gapDetail(entry,key)
  local low=lowRankText(entry,key)
  local miss=key=="blessing" and blessingMissingText(entry.blessings) or nil
  if miss and low then return miss.."; "..low end
  return low or miss
end

local function gapText(entry)
  local names={}
  for _,gap in ipairs(entry.missing) do
    local detail=gapDetail(entry,gap.key)
    names[#names+1]=(gap.short or gap.name)..(detail and " ("..detail..")" or "")
  end
  return table.concat(names,", ")
end

-- Reuse one wash per row or chip. A pooled slot may change category on refresh.
local function checkWash(fill,column)
  local category=column.consumable and "item" or "buff"
  if fill.checkCategory==category then return end
  fill.checkCategory=category
  local r,g,b=.07,.14,.19
  if column.consumable then r,g,b=.17,.13,.08 end
  if type(CreateColor)=="function" and type(fill.SetGradient)=="function" then
    fill:SetColorTexture(1,1,1,1)
    fill:SetGradient("HORIZONTAL",CreateColor(r,g,b,1),CreateColor(.055,.075,.105,1))
  else fill:SetColorTexture(r,g,b,.8) end
end

local function buildRaidRows(f,limit,sample)
  -- Group filters stay above the table so filtering never moves them.
  f.buffRows={}
  for i=1,limit do
    local row=CreateFrame(sample and "Frame" or "Button",nil,f)
    row:SetSize(RAID_WIDTH-24,ROW_LINE_H+6)
    row.fill=row:CreateTexture(nil,"BACKGROUND"); row.fill:SetAllPoints()
    row.icon=iconTexture(row,16); row.icon:SetPoint("LEFT",4,0)
    row.label=text(row,26,-4,BUFF_LABEL_W-30,"Small")
    row.count=text(row,BUFF_LABEL_W,-4,COUNT_W,"Small"); row.count:SetJustifyH("CENTER"); row.count:SetTextColor(1,.78,.43)
    row.names=text(row,BUFF_LABEL_W+COUNT_W,-4,RAID_WIDTH-24-BUFF_LABEL_W-COUNT_W-6,"Small")
    row.names:SetWordWrap(true); row.names:SetJustifyV("TOP")
    if not sample then
      -- Long lists start collapsed; click toggles them.
      row:SetScript("OnClick",function(selfRow)
        local key=selfRow.column and selfRow.column.key; if not key or not selfRow.long then return end
        f.expanded=f.expanded or {}; f.expanded[key]=not f.expanded[key]
        B:DrawGroupCheck()
      end)
    end
    row:Hide(); f.buffRows[i]=row
  end
  f.measure=f:CreateFontString(nil,"OVERLAY",T.fonts.Small); f.measure:Hide()
  f.headCount=text(f,12+BUFF_LABEL_W,0,COUNT_W,"Small"); f.headCount:SetText(L("Missing")); f.headCount:SetJustifyH("CENTER")
  f.headWho=text(f,12+BUFF_LABEL_W+COUNT_W,0,240,"Small")
  f.sectionBuffs=text(f,16,0,200,"Small"); f.sectionBuffs:SetText(L("CLASS BUFFS"))
  f.sectionConsumables=text(f,16,0,200,"Small"); f.sectionConsumables:SetText(L("CONSUMABLES"))
  f.everyone=text(f,16,0,RAID_WIDTH-32,"Small")
  for _,item in ipairs({f.headCount,f.headWho,f.everyone}) do item:SetTextColor(.6,.65,.74) end
  f.sectionBuffs:SetTextColor(.53,.83,.98); f.sectionConsumables:SetTextColor(.93,.74,.46)
  f.sectionBuffs:SetWidth(BUFF_LABEL_W-8); f.sectionConsumables:SetWidth(BUFF_LABEL_W-8)
  f.raidText={f.headCount,f.headWho,f.sectionBuffs,f.sectionConsumables,f.everyone}
  for _,item in ipairs(f.raidText) do item:Hide() end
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
  f.title=text(bar,13,-9,110,"Heading"); f.title:SetText(L("Group check")); f.title:SetTextColor(1,.82,.49)
  f.subtitle=text(bar,124,-12,260,"Small"); f.subtitle:SetTextColor(.6,.65,.74)
  -- Same close control as the options window.
  f.close=CreateFrame("Button",nil,f,"BackdropTemplate")
  f.close:SetSize(24,24); T.Button(f.close); if T.Variant then T.Variant(f.close,"danger") end
  f.close.glyph=f.close:CreateTexture(nil,"ARTWORK"); f.close.glyph:SetPoint("CENTER")
  if T.Glyph then T.Glyph(f.close.glyph,"close",12,.80,.82,.86) end
  f.close:SetScript("OnClick",function() B:CloseGroupCheck() end)
  f.close:SetScript("OnEnter",function(control) if GameTooltip then GameTooltip:SetOwner(control,"ANCHOR_TOP"); GameTooltip:SetText(L("Close")); GameTooltip:Show() end end)
  f.close:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  f.topRule=T.Rule(f,12,-35,RAID_WIDTH-24)
  buildRaidRows(f,BUFF_ROWS)
  f.cells={}
  for g=1,8 do
    local cell=CreateFrame("Button",nil,f)
    cell:SetSize(CELL_W,CELL_H)
    cell.fill=cell:CreateTexture(nil,"BACKGROUND"); cell.fill:SetAllPoints()
    cell.title=text(cell,6,-5,58,"Small"); cell.title:SetText(L("Group %d"):format(g)); cell.title:SetTextColor(.9,.91,.94)
    cell.count=text(cell,CELL_W-78,-5,72,"Small"); cell.count:SetJustifyH("RIGHT")
    cell.strip=buildStrip(cell,6)
    local hover=cell:CreateTexture(nil,"HIGHLIGHT"); hover:SetAllPoints(); hover:SetColorTexture(1,.82,.45,.08)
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
  -- Status line: green only when every player was checked and nobody is missing anything;
  -- amber, with names, whenever someone could not be checked.
  f.statusIcon=f:CreateTexture(nil,"ARTWORK"); f.statusIcon:SetSize(16,16); f.statusIcon:Hide()
  f.status=text(f,36,0,RAID_WIDTH-50,"Body"); f.status:SetWordWrap(true); f.status:Hide()
  f.empty=text(f,16,0,RAID_WIDTH-32,"Small"); f.empty:SetTextColor(.6,.65,.74); f.empty:SetWordWrap(true)
  f.empty:SetText(L("Nothing to check here. Outside dungeons and raids only buffs someone present can cast are checked."))
  -- Check toggles in the window as labelled checkboxes: what you tick here is what the rows, counts and report use.
  f.toggles={}
  local toggleNames={food="Food",flask="Flask",elixirs="Elixirs"}
  local tx=12
  for _,key in ipairs(CHECKS) do
    local control=CreateFrame("CheckButton",nil,f,"UICheckButtonTemplate")
    control:SetSize(20,20); control:SetPoint("TOPLEFT",tx,-41); control.visualCompact=true
    control.Text:SetText(L(toggleNames[key])); control.groupCheckKey=key
    control:SetScript("OnClick",function(selfCheck)
      if A.Combat() then selfCheck:SetChecked(B:GroupCheckChecks()[key]==true); return end
      B:SetGroupCheckCheck(key,selfCheck:GetChecked()==true)
    end)
    if T.Check then T.Check(control) end
    local w=control.Text:GetStringWidth() or (#toggleNames[key]*6)
    tx=tx+20+6+w+22
    f.toggles[#f.toggles+1]=control
  end
  f.bottomRule=T.Rule(f,12,-332,RAID_WIDTH-24)
  f.footer=text(f,13,-348,300,"Small")
  -- Beta only: Party view and Raid view buttons show sample groups. Clicking the selected one returns to your own check.
  f.samples={}
  for _,key in ipairs({"party","raid"}) do
    local control=button(f,0,-6,80,key=="party" and "Party view" or "Raid view",function()
      if f.preview==key and B:GroupCheckRosterMode() then f.preview=nil else f.preview=key end
      B:RefreshGroupCheck()
    end)
    control:SetHeight(22); control.navStyle="segment"; control:Hide()
    -- Above the title-bar drag area, which would otherwise swallow the clicks.
    control:SetFrameLevel(bar:GetFrameLevel()+2)
    f.samples[key]=control
  end
  f.report=button(f,0,-341,150,"Report to party",function() B:ReportGroupCheck() end)
  f.report:SetBackdropColor(.20,.15,.09,1)
  f.report:SetBackdropBorderColor(.46,.33,.19,1)
  f:SetScript("OnHide",function()
    stopDrag(); f:UnregisterEvent("UNIT_AURA"); f:UnregisterEvent("UNIT_CONNECTION")
    B:CancelTimer("group-check"); B:CancelTimer("group-check-availability")
    f.dirty={}; f.returnToStrip=nil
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
function B:DrawGroupCheckBuffRows(y,host)
  local f=host or self.coverageFrame
  local names=displayNames(f.players)
  local scope,unavailable={},0
  for _,entry in ipairs(f.players) do
    if not f.groupFilter or entry.group==f.groupFilter then
      scope[#scope+1]=entry
      if entry.state then unavailable=unavailable+1 end
    end
  end
  local columnsInScope=self:GroupCheckVisibleColumns(scope,f.context)
  local hasRankGaps=false
  for _,entry in ipairs(scope) do if entry.lowRank then hasRankGaps=true; break end end
  f.headCount:SetText(L(hasRankGaps and "Gaps" or "Missing"))
  f.headWho:SetText(L(hasRankGaps and "Players" or "Players missing it"))
  local width=RAID_WIDTH-24-BUFF_LABEL_W-COUNT_W-10
  -- Share the first section's baseline with the column labels. Preserve
  -- the compact sample and long-raid height budget.
  local missingChecks=0
  for _,item in ipairs(columnsInScope) do
    if item.have<item.total then missingChecks=missingChecks+1 end
  end
  local roomy=not host and missingChecks<=5
  local pad=roomy and 9 or 4
  f.headCount:ClearAllPoints(); f.headCount:SetPoint("TOPLEFT",f,"TOPLEFT",12+BUFF_LABEL_W,y-3); f.headCount:SetShown(missingChecks>0)
  f.headWho:ClearAllPoints(); f.headWho:SetPoint("TOPLEFT",f,"TOPLEFT",12+BUFF_LABEL_W+COUNT_W,y-3); f.headWho:SetShown(missingChecks>0)
  local rowIndex,complete=0,{}
  local sectionShown={}
  -- Each column is a name sub-column plus a group-tag sub-column, so names and tags both line up.
  local widest=30
  for _,entry in ipairs(f.players) do
    if not entry.state and #entry.missing>0 then
      local label=names[entry]
      local needsBlessing=entry.blessings and entry.blessings.have<entry.blessings.need
      if missingKey(entry,"blessing") and needsBlessing and blessingFraction(entry) then label=label.." 0/0" end
      f.measure:SetText(label); widest=math.max(widest,f.measure:GetStringWidth() or 50)
      if entry.lowRank then
        for key in pairs(entry.lowRank) do
          local lr=lowRankText(entry,key)
          if lr then
            local extra=(key=="blessing" and needsBlessing and blessingFraction(entry)) and " 0/0" or ""
            f.measure:SetText(names[entry].." ("..lr..")"..extra); widest=math.max(widest,f.measure:GetStringWidth() or 50)
          end
        end
      end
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
        y=y-(roomy and 22 or 17)
      end
      rowIndex=rowIndex+1
      local row=f.buffRows[rowIndex]
      if not row then break end
      row.column=column
      row.icon:SetTexture(effectTexture(column))
      row.icon:SetSize(roomy and 20 or 16,roomy and 20 or 16)
      row.label:ClearAllPoints(); row.label:SetPoint("TOPLEFT",roomy and 30 or 26,-pad)
      row.label:SetWidth(BUFF_LABEL_W-(roomy and 34 or 30))
      row.count:ClearAllPoints(); row.count:SetPoint("TOPLEFT",BUFF_LABEL_W,-pad)
      row.names:ClearAllPoints(); row.names:SetPoint("TOPLEFT",BUFF_LABEL_W+COUNT_W,-pad)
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
            piece=text(row,0,0,cellW,"Small"); piece.tag=text(row,0,0,tagW,"Small"); piece.tag:SetTextColor(.58,.62,.70)
            row.pieces[index]=piece
          end
          local col,line=(index-1)%columns,math.floor((index-1)/columns)
          local x,yOffset=BUFF_LABEL_W+COUNT_W+col*cellW,-pad-line*ROW_LINE_H
          piece:ClearAllPoints(); piece:SetPoint("TOPLEFT",row,"TOPLEFT",x,yOffset); piece:SetWidth(nameW)
          local fraction=column.key=="blessing" and entry.blessings and entry.blessings.have<entry.blessings.need and blessingFraction(entry)
          local lowRank=lowRankText(entry,column.key)
          local label=names[entry]..(lowRank and " ("..lowRank..")" or "")
          piece:SetText(label..(fraction and " |cff8a93a5"..fraction.."|r" or "")); piece:SetTextColor(classColor(entry)); piece:Show()
          piece.tag:ClearAllPoints(); piece.tag:SetPoint("TOPLEFT",row,"TOPLEFT",x+nameW,yOffset); piece.tag:SetWidth(tagW)
          piece.tag:SetText("G"..(entry.group or "?")); piece.tag:SetShown(f.mode=="raid")
          plain[#plain+1]=label.." G"..(entry.group or "?")
          lineCount=line+1
        end
        for index=#who+1,#row.pieces do row.pieces[index]:Hide(); row.pieces[index].tag:Hide() end
      end
      row.listText=table.concat(plain,", ")
      local h=lineCount*ROW_LINE_H+(roomy and 15 or 5)
      row:SetHeight(h)
      checkWash(row.fill,column)
      row:ClearAllPoints(); row:SetPoint("TOPLEFT",f,"TOPLEFT",12,y)
      row:Show()
      y=y-h-2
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
  if #complete>0 then f.everyone:SetTextColor(.56,.82,.61) else f.everyone:SetTextColor(.6,.65,.74) end
  if rowIndex==0 or #complete>0 then
    f.everyone:ClearAllPoints(); f.everyone:SetPoint("TOPLEFT",f,"TOPLEFT",16,y-6); f.everyone:Show()
    local x=16+(f.everyone:GetStringWidth() or 80)+4
    local lineY=y-6
    for i,column in ipairs(complete) do
      local item=f.everyoneItems[i]
      if not item then
        item={icon=iconTexture(f,14),name=f:CreateFontString(nil,"OVERLAY",T.fonts.Small)}
        item.name:SetTextColor(.56,.82,.61); f.everyoneItems[i]=item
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

-- The settings sample shares only the raid table with the real window. It has no
-- roster events, report action, saved position or connection to coverageFrame.
function B:BuildCheckSample(page)
  local sample=CreateFrame("Frame",nil,page)
  sample:SetSize(RAID_WIDTH,192)
  sample:SetPoint("TOPLEFT",62,-552)
  sample:Hide()
  sample.mode="raid"
  sample.players={
    {name="Kest",class="WARRIOR",group=1},
    {name="Mira",class="DRUID",group=1},
    {name="Lyra",class="MAGE",group=2},
    {name="Finn",class="HUNTER",group=2},
  }
  sample.context={columns={}}
  sample.defs={
    {key="fort",short=L("Fort"),name=spellName(1243,"Power Word: Fortitude"),icon=135987,who={1,2,3}},
    {key="motw",short=L("Mark"),name=spellName(1126,"Mark of the Wild"),icon=136078,who={2}},
  }
  local missing={food={1,3,4},flask={2,4},elixirs={3}}
  for _,c in ipairs(consumableColumns) do
    table.insert(sample.defs,{key=c.key,check=c.check,consumable=true,short=L(c.short),name=L(c.label),icon=c.icon,who=missing[c.check]})
  end
  return sample
end

function B:DrawCheckSample(sample,checks)
  if not sample.buffRows then buildRaidRows(sample,#sample.defs,true) end
  local columns={}
  sample.context.columns=columns
  for _,member in ipairs(sample.players) do member.eligible={}; member.missing={} end
  for _,c in ipairs(sample.defs) do
    if not c.check or checks[c.check] then
      columns[#columns+1]=c
      for _,member in ipairs(sample.players) do member.eligible[c.key]=true end
      for _,i in ipairs(c.who) do table.insert(sample.players[i].missing,c) end
    end
  end
  local h=-self:DrawGroupCheckBuffRows(0,sample)
  sample:ClearAllPoints()
  sample:SetPoint("TOPLEFT",62,-552-math.max(0,math.floor((192-h)/2)))
  sample:SetHeight(h)
  sample:Show()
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
    local gaps,checked,unavailable,cellRankGaps=0,false,false,false
    for _,entry in ipairs(members) do
      if entry.state then unavailable=true
      else
        gaps=gaps+#entry.missing
        if entry.lowRank then cellRankGaps=true end
        checked=checked or next(entry.eligible or {})~=nil
      end
    end
    if gaps>0 then
      cell.count:SetText(L(cellRankGaps and "%d gaps" or "%d missing"):format(gaps)); cell.count:SetTextColor(.88,.71,.42)
    elseif unavailable then
      cell.count:SetText(L("Unavailable")); cell.count:SetTextColor(.6,.65,.74)
    elseif checked then
      cell.count:SetText(L("OK")); cell.count:SetTextColor(.53,.79,.59)
    else
      cell.count:SetText(#members>0 and "—" or ""); cell.count:SetTextColor(.6,.65,.74)
    end
    if f.groupFilter==g then cell.fill:SetColorTexture(.55,.42,.18,.45) else cell.fill:SetColorTexture(.075,.10,.135,.96) end
    if showParty and #members>0 then
      local effects,warnings=self:GroupCheckPartyStrip(members,f.context,"party")
      -- Group boxes show only the effects present (no missing-aura warnings since 1.34).
      cell.warnings=warnings
      drawStrip(cell.strip,cell,6,-22,effects,{},CELL_W-12)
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
    elseif #entry.missing>0 then right,r,g,b=entry.lowRank and gapText(entry) or L("Missing: %s"):format(gapText(entry)),1,.63,.44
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
  if f.samples.party:IsShown() then
    f.samples.raid:ClearAllPoints(); f.samples.raid:SetPoint("TOPRIGHT",f,"TOPRIGHT",-38,-6)
    f.samples.party:ClearAllPoints(); f.samples.party:SetPoint("TOPRIGHT",f,"TOPRIGHT",-122,-6)
    subtitleRight=width-210
  end
  f.subtitle:SetWidth(math.max(60,subtitleRight-124))
  -- The drag area stops before the close button.
  f.bar:SetWidth(subtitleRight-4)
  f.topRule:SetWidth(width-24); f.bottomRule:SetWidth(width-24)
  if not f.themed and T.Refresh then f.themed=true; T.Refresh() end
  local checks=self:GroupCheckChecks()
  for _,control in ipairs(f.toggles) do control:SetChecked(checks[control.groupCheckKey]==true); if T.Check then T.Check(control) end end
  local y=-66
  if f.statusText then
    local w=width-50
    f.statusIcon:SetTexture(f.statusKind=="covered" and READY_ICON or WAITING_ICON)
    f.statusIcon:ClearAllPoints(); f.statusIcon:SetPoint("TOPLEFT",f,"TOPLEFT",14,y-2); f.statusIcon:Show()
    f.status:SetWidth(w); f.status:SetText(f.statusText)
    if f.statusKind=="covered" then f.status:SetTextColor(.53,.79,.59) else f.status:SetTextColor(.94,.71,.35) end
    f.status:ClearAllPoints(); f.status:SetPoint("TOPLEFT",f,"TOPLEFT",36,y-3); f.status:Show()
    local lines=math.max(1,math.ceil((f.status:GetStringWidth() or 0)/w))
    y=y-math.max(20,lines*15+6)
  else f.statusIcon:Hide(); f.status:Hide() end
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
    y=self:DrawGroupCheckCells(y,showParty)-6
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
    local partyHasRankGaps=false
    for _,entry in ipairs(f.players) do if not entry.state and entry.lowRank then partyHasRankGaps=true; break end end
    f.headMissing:SetText(L(partyHasRankGaps and "Gaps" or "Missing"))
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
  f.subtitle:SetText(f.preview=="raid" and L("Sample raid") or f.preview=="party" and L("Sample party")
    or mode=="raid" and L("Raid · %d players"):format(count) or L("Party · %d players"):format(count))
  -- Reports go to group chat. Samples print a local preview instead.
  f.report:SetShown(true)
  f.report:SetText(L(f.preview and "Preview report" or mode=="raid" and "Report to raid" or "Report to party"))
  f.report:SetEnabled(gaps>0)
  local samples=self:GroupCheckSamplesAllowed()
  for key,control in pairs(f.samples) do
    control:SetShown(samples)
    if samples and T.Navigation then T.Navigation(control,f.preview==key) end
  end
  local summary=gaps==0 and unknown==0 and L("Everyone is covered.") or L("%d with gaps"):format(gaps)
  if mode=="raid" and gaps>0 and unknown==0 then
    summary=L("%d of %d players with gaps"):format(gaps,count)
  end
  f.statusKind,f.statusText=nil,nil
  if unknown>0 then
    local names,list,full=displayNames(players),{},{}
    for _,entry in ipairs(players) do
      if entry.state then
        list[#list+1]=names[entry]..(entry.state=="Out of range" and " ("..L("range")..")" or entry.state=="Unreadable" and " (?)" or " ("..L(entry.state)..")")
        full[#full+1]=names[entry].." ("..L(entry.state)..")"
      end
    end
    summary=summary.." · "..L("Unavailable: %s"):format(table.concat(list,", "))
    f.statusKind="unchecked"
    f.statusText=(gaps==0 and L("No gaps found, but not everyone could be checked.").." " or "")..L("Not checked: %s"):format(table.concat(full,", "))
  elseif #f.visible==0 then
    summary=L("No applicable checks")
  elseif gaps==0 then
    f.statusKind,f.statusText="covered",L("Everyone is covered.")
  end
  f.footer:SetText(summary)
  if f.statusKind=="covered" then f.footer:SetTextColor(.53,.79,.59)
  elseif mode=="raid" and gaps>0 and unknown==0 then f.footer:SetTextColor(1,.81,.48)
  else f.footer:SetTextColor(.66,.71,.79) end
  self:DrawGroupCheck()
end

function B:RefreshGroupCheck()
  if not self:ModuleOn("groupcheck") then return false end
  local f=self.coverageFrame
  if not f or not f:IsShown() then return end
  if A.Combat() then f:Hide(); return end
  f.dirty={}; f.full=nil
  local mode=self:GroupCheckRosterMode()
  if not mode and not f.preview and self:GroupCheckSamplesAllowed() then f.preview="party" end
  if f.preview then
    if not self:GroupCheckSamplesAllowed() then f.preview=nil; f:Hide(); return end
    local players,ctx=self:PreviewGroupCheck(f.preview)
    f:UnregisterEvent("UNIT_AURA"); f:UnregisterEvent("UNIT_CONNECTION")
    self:RenderGroupCheck(f.preview=="raid" and "raid" or "party",players,ctx)
    return
  end
  local players,ctx
  mode,players,ctx=self:ReadGroupCheck()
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
    if not f or not f:IsShown() or f.preview then return end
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

-- Losing the last observed talent buff can change which checks apply to everyone.
local function readDirtyPlayer(self,entry,ctx)
  if A.Call(UnitGUID,entry.unit)~=entry.guid or availability(entry)~=entry.baseState then return false end
  local hadSpirit,hadKings=entry.spiritSeen,entry.kingsSeen
  self:ReadGroupCheckPlayer(entry,ctx,ctx.providers)
  return hadSpirit==entry.spiritSeen and hadKings==entry.kingsSeen
end

-- Re-reads only the players whose auras changed; anything structural falls back to a full read.
local function readDirtyRoster(self,mode,players,ctx,dirty)
  -- UNIT_AURA may identify our raid row as "player" instead of "raidN".
  local own=mode=="raid" and dirty.player
  local guid=own and A.Call(UnitGUID,"player")
  if own and not A.Text(guid) then return false end
  for _,entry in ipairs(players) do
    local player=guid and entry.guid==guid
    if entry.unit and (dirty[entry.unit] or player) then
      if not readDirtyPlayer(self,entry,ctx) then return false end
      if player then own=false end
    end
  end
  return not own
end

function B:RefreshGroupCheckDirty()
  local f=self.coverageFrame
  if not f or not f:IsShown() then return end
  if A.Combat() then f:Hide(); return end
  local mode,count=self:GroupCheckRosterMode()
  local ctx=f.context
  if f.full or f.preview or mode~=f.mode or not ctx or not ctx.providers or count~=#f.players then return self:RefreshGroupCheck() end
  if not readDirtyRoster(self,mode,f.players,ctx,f.dirty) then return self:RefreshGroupCheck() end
  f.dirty={}
  checkGroupRanks(self,f.players,ctx)
  self:RenderGroupCheck(f.mode,f.players,ctx)
end

function B:ResetGroupCheckPosition()
  if not self.db then return end
  self.db.groupCheckX,self.db.groupCheckY=nil,nil
  self.db.groupCheckStripX,self.db.groupCheckStripY=nil,nil
  local f,s=self.coverageFrame,self.groupCheckStrip
  if f and not A.Combat() then f:ClearAllPoints(); f:SetPoint("CENTER",UIParent,"CENTER",0,-130) end
  if s and not A.Combat() then s:ClearAllPoints(); s:SetPoint("CENTER",UIParent,"CENTER",0,250) end
end

function B:OpenGroupCheck(preview,returnToStrip)
  if not self:ModuleOn("groupcheck") then return false end
  if not self.db or A.Combat() then return end
  local mode=self:GroupCheckRosterMode()
  if mode and not self.db.enabled then return end
  if not mode and not self:GroupCheckSamplesAllowed() then self.Print(self:Text("Group check needs a party or raid.")); return end
  local f=self.coverageFrame or self:BuildGroupCheck()
  self.groupCheckDismissed=nil
  f.preview,f.returnToStrip=preview,returnToStrip
  if self.groupCheckStrip then self.groupCheckStrip:Hide() end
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

function B:CloseGroupCheck()
  local f=self.coverageFrame
  if not f or not f:IsShown() then return end
  local returnToStrip,preview=f.returnToStrip,f.preview
  if not returnToStrip and not preview then
    self.groupCheckDismissed=true; self.groupCheckDismissedRoster=self:GroupCheckRosterSignature()
  end
  f:Hide()
  if returnToStrip=="sample" and preview then self:PreviewGroupCheckStrip(preview)
  elseif returnToStrip and not preview then self:UpdateGroupCheckStrip(returnToStrip=="forced",true) end
end

-- Quick strip (1.34) ----------------------------------------------------------------------------
-- Automatic opening shows a compact list of confirmed gaps instead of the full window, and only when
-- something is missing. It waits a few seconds after group changes so unreadable auras settle,
-- refreshes while visible, says "Everyone covered" briefly and hides once the last gap is filled.
local STRIP_SETTLE,STRIP_POLL,STRIP_COVERED=4,3,2
local STRIP_CHIPS=13
local STRIP_HEIGHT,STRIP_MAX_WIDTH=32,840
local STRIP_REPORT_WIDTH,STRIP_DETAILS_WIDTH,STRIP_CLOSE_WIDTH=120,70,24

-- Raids: one line per subgroup ("G1  Alder, Mira (Light), Voss"), class-coloured names. Parties: one name per line.
local function tooltipPlayers(entries,raid,suffix,allPlayers)
  local names=displayNames(allPlayers or entries)
  local function label(entry) return (names[entry] or entry.name or L("Unknown player"))..(suffix(entry) or "") end
  if not raid then
    for _,entry in ipairs(entries) do GameTooltip:AddLine(label(entry),classColor(entry)) end
    return
  end
  local byGroup,order={},{}
  for _,entry in ipairs(entries) do
    local g=A.Number(entry.group) and entry.group>0 and entry.group or 0
    if not byGroup[g] then byGroup[g]={}; order[#order+1]=g end
    byGroup[g][#byGroup[g]+1]="|cff"..classHex(entry)..label(entry).."|r"
  end
  table.sort(order)
  for _,g in ipairs(order) do
    GameTooltip:AddLine((g>0 and "|cff99a3b8G"..g.."|r  " or "")..table.concat(byGroup[g],", "),1,1,1,true)
  end
end

local function stripTooltip(chip)
  local gap=chip.gap
  if not gap or not GameTooltip then return end
  GameTooltip:SetOwner(chip,"ANCHOR_BOTTOM")
  local raid=B.groupCheckStrip and B.groupCheckStrip.mode=="raid"
  if gap.unchecked then
    GameTooltip:SetText(L("Not checked"))
    tooltipPlayers(gap.entries,raid,function(entry) return " ("..L(entry.state)..")" end)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L("These players could not be checked. They may still be missing buffs."),.94,.71,.35,true)
    GameTooltip:Show()
    return
  end
  local rankGap=false
  for _,entry in ipairs(gap.entries) do if lowRankText(entry,gap.column.key) then rankGap=true; break end end
  GameTooltip:SetText(rankGap and gap.column.name or L("Missing %s"):format(gap.column.name))
  tooltipPlayers(gap.entries,raid,function(entry)
    local missingText=gapDetail(entry,gap.column.key)
    if rankGap and not missingText then missingText=L("Missing") end
    return missingText and " ("..missingText..")" or nil
  end,B.groupCheckStrip and B.groupCheckStrip.players)
  if gap.column.check then
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L("Right-click to stop checking %s."):format(gap.column.name),.6,.65,.74,true)
  end
  GameTooltip:Show()
end

function B:BuildGroupCheckStrip()
  local s=CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
  self.groupCheckStrip=s
  s:Hide(); s:SetSize(300,STRIP_HEIGHT); s:SetClampedToScreen(true); s:SetMovable(true); s:EnableMouse(true)
  s:SetFrameStrata("MEDIUM"); T.Surface(s,"window")
  s:RegisterForDrag("LeftButton")
  s:SetScript("OnDragStart",function() if not A.Combat() then s.dragging=true; s:StartMoving() end end)
  local function stopDrag()
    if not s.dragging then return end
    s.dragging=nil; s:StopMovingOrSizing()
    local x,y=s:GetCenter(); local cx,cy=UIParent:GetCenter()
    if A.Number(x) and A.Number(y) and A.Number(cx) and A.Number(cy) then B.db.groupCheckStripX,B.db.groupCheckStripY=x-cx,y-cy end
  end
  s:SetScript("OnDragStop",stopDrag)
  local content=CreateFrame("Frame",nil,s)
  content:SetPoint("CENTER",s,"CENTER")
  s.content=content
  s.label=text(content,10,-10,70,"Small"); s.label:SetText(L("Missing")); s.label:SetTextColor(.94,.55,.47)
  s.covered=text(content,10,-10,200,"Small"); s.covered:SetText(L("Everyone covered")); s.covered:SetTextColor(.53,.79,.59); s.covered:Hide()
  s.chips={}
  for i=1,STRIP_CHIPS do
    local chip=CreateFrame("Button",nil,content,"BackdropTemplate")
    chip:SetHeight(22); T.Surface(chip,"card")
    chip.wash=chip:CreateTexture(nil,"BACKGROUND",nil,2)
    chip.wash:SetPoint("TOPLEFT",2,-2); chip.wash:SetPoint("BOTTOMRIGHT",-2,2)
    chip:RegisterForClicks("LeftButtonUp","RightButtonUp")
    chip.icon=iconTexture(chip,16); chip.icon:SetPoint("LEFT",4,0)
    chip.label=chip:CreateFontString(nil,"OVERLAY",T.fonts.Small); chip.label:SetPoint("LEFT",24,0); chip.label:SetWordWrap(false)
    chip.count=chip:CreateFontString(nil,"OVERLAY",T.fonts.Small); chip.count:SetTextColor(.94,.71,.35)
    chip:SetScript("OnEnter",stripTooltip)
    chip:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
    chip:SetScript("OnClick",function(control,mouse)
      if mouse=="RightButton" and control.gap and control.gap.column.check and not A.Combat() then
        local name=control.gap.column.name
        if GameTooltip then GameTooltip:Hide() end
        B:SetGroupCheckCheck(control.gap.column.check,false)
        localPrint(L("Group check: stopped checking %s. Tick it again in the Group check window."):format(name))
      end
    end)
    chip:Hide(); s.chips[i]=chip
  end
  s.report=button(content,0,-4,STRIP_REPORT_WIDTH,"Report to raid",function() B:ReportGroupCheck("strip") end)
  s.details=button(content,0,-4,STRIP_DETAILS_WIDTH,"Details",function()
    B:OpenGroupCheck(s.preview,s.preview and "sample" or s.forced and "forced" or "auto")
  end)
  s.close=CreateFrame("Button",nil,content,"BackdropTemplate")
  s.close:SetSize(STRIP_CLOSE_WIDTH,24); T.Button(s.close); if T.Variant then T.Variant(s.close,"danger") end
  s.close.glyph=s.close:CreateTexture(nil,"ARTWORK"); s.close.glyph:SetPoint("CENTER")
  if T.Glyph then T.Glyph(s.close.glyph,"close",12,.80,.82,.86) end
  s.close:SetScript("OnClick",function()
    if not s.preview then B.groupCheckDismissed=true; B.groupCheckDismissedRoster=B:GroupCheckRosterSignature() end
    s:Hide()
  end)
  s.close:SetScript("OnEnter",function(control) if GameTooltip then GameTooltip:SetOwner(control,"ANCHOR_TOP"); GameTooltip:SetText(L("Hide until the group changes")); GameTooltip:Show() end end)
  s.close:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  function s:CancelCovered()
    if s.coveredShown then s.coveredShown=nil; B:CancelTimer("group-check-strip-covered") end
  end
  s:SetScript("OnHide",function()
    stopDrag(); s:UnregisterEvent("UNIT_AURA")
    B:CancelTimer("group-check-strip-poll"); B:CancelTimer("group-check-strip-aura"); B:CancelTimer("group-check-strip-covered")
    s.preview,s.forced,s.coveredShown,s.dirty=nil,nil,nil,nil
    if GameTooltip then GameTooltip:Hide() end
  end)
  s:SetScript("OnEvent",function(_,_,unit,update)
    if not A.Text(unit) or not s.watched or not s.watched[unit] or A.EmptyAuraUpdate(update) then return end
    s.dirty=s.dirty or {}; s.dirty[unit]=true
    if not (B.timers and B.timers["group-check-strip-aura"]) then
      B:StartTimer("group-check-strip-aura",.5,function() if s:IsShown() then B:RefreshGroupCheckStripDirty() end end)
    end
  end)
  return s
end

function B:GroupCheckRosterSignature()
  local mode,count=self:GroupCheckRosterMode()
  return mode and (mode..":"..tostring(count)) or nil
end

local function placeStrip(s)
  s:ClearAllPoints()
  local x,y=B.db.groupCheckStripX,B.db.groupCheckStripY
  s:SetPoint("CENTER",UIParent,"CENTER",A.Number(x) and x or 0,A.Number(y) and y or 250)
end

local function stripMaxWidth()
  local viewport=A.Call(UIParent.GetWidth,UIParent)
  return A.Number(viewport) and viewport>32 and math.min(STRIP_MAX_WIDTH,viewport-16) or STRIP_MAX_WIDTH
end

local function sizeStrip(s,width,maxWidth)
  -- Scale the contents only if the icon-and-count layout still exceeds the available width.
  -- The drag anchor and screen clamp remain in UIParent units.
  local scale=math.min(1,maxWidth/width)
  s.content:SetSize(width,STRIP_HEIGHT)
  s.content:SetScale(scale)
  s:SetSize(math.min(width,maxWidth),STRIP_HEIGHT*scale)
end

function B:DrawGroupCheckStrip(mode,players,ctx,gaps)
  local s=self.groupCheckStrip or self:BuildGroupCheckStrip()
  s.mode,s.players,s.context,s.dirty=mode,players,ctx,{}
  local watched={}
  for _,entry in ipairs(players) do if entry.unit then watched[entry.unit]=true end end
  if mode=="raid" then watched.player=true end
  s.watched=watched
  if not s:IsShown() then placeStrip(s) end
  s:CancelCovered()
  s.covered:Hide(); s.label:Show()
  local real,hasRankGaps=false,false
  for _,gap in ipairs(gaps) do
    if not gap.unchecked then
      real=true
      for _,entry in ipairs(gap.entries or {}) do
        if entry.lowRank and entry.lowRank[gap.column.key] then hasRankGaps=true; break end
      end
    end
  end
  s.realGaps=real
  s.label:SetText(L(real and (hasRankGaps and "Gaps" or "Missing") or "No gaps found"))
  if real then s.label:SetTextColor(.94,.55,.47) else s.label:SetTextColor(.94,.71,.35) end
  s.label:SetWidth(0)
  local labelWidth=math.max(40,s.label:GetStringWidth() or 44)
  local maxWidth=stripMaxWidth()
  local actionsWidth=STRIP_REPORT_WIDTH+4+STRIP_DETAILS_WIDTH+6+STRIP_CLOSE_WIDTH
  local fullWidth=10+labelWidth+8+6+actionsWidth+6
  for i,chip in ipairs(s.chips) do
    local gap=gaps[i]
    chip.gap=gap
    if gap then
      chip.wash:SetShown(not gap.unchecked)
      if not gap.unchecked then checkWash(chip.wash,gap.column) end
      chip.icon:SetTexture(gap.column.icon or 134400)
      chip.label:SetText(gap.column.short or gap.column.name)
      chip.count:SetText(tostring(#gap.entries))
      if gap.unchecked then chip.count:SetTextColor(.94,.71,.35); chip.label:SetTextColor(.94,.71,.35)
      else chip.count:SetTextColor(1,.81,.48); chip.label:SetTextColor(.86,.88,.92) end
      chip.label:SetWidth(0)
      chip.labelWidth=chip.label:GetStringWidth() or 40
      chip.countWidth=chip.count:GetStringWidth() or 8
      fullWidth=fullWidth+24+chip.labelWidth+5+chip.countWidth+7+4
    else chip:Hide() end
  end
  local compact=fullWidth>maxWidth
  local x=10
  local function place(control,width,gapAfter)
    control:SetWidth(width); control:ClearAllPoints(); control:SetPoint("LEFT",s.content,"LEFT",x,0)
    x=x+width+gapAfter
  end
  place(s.label,labelWidth,8)
  s.label:SetWidth(0)
  for _,chip in ipairs(s.chips) do
    if chip.gap then
      chip.label:SetShown(not compact)
      local countX=compact and 23 or 24+chip.labelWidth+5
      chip.count:ClearAllPoints(); chip.count:SetPoint("LEFT",chip,"LEFT",countX,0)
      place(chip,countX+chip.countWidth+(compact and 4 or 7),4)
      chip:Show()
    end
  end
  s.report:SetText(L(s.preview and "Preview report" or mode=="raid" and "Report to raid" or "Report to party"))
  x=x+6
  place(s.report,STRIP_REPORT_WIDTH,4)
  s.report:SetEnabled(real)
  place(s.details,STRIP_DETAILS_WIDTH,6)
  s.report:Show(); s.details:Show()
  place(s.close,STRIP_CLOSE_WIDTH,0)
  sizeStrip(s,x+6,maxWidth)
  if not s.themed and T.Refresh then s.themed=true; T.Refresh() end
  s:Show()
  if not s.preview then
    s:RegisterEvent("UNIT_AURA")
    if not (self.timers and self.timers["group-check-strip-poll"]) then
      self:StartTimer("group-check-strip-poll",STRIP_POLL,function() if s:IsShown() then B:UpdateGroupCheckStrip() end end)
    end
  end
end

-- Show or update the strip from a fresh read. force: a ready check by a leader, past the automatic settings.
-- Returns true when gaps are shown, false when everyone readable is covered, nil when nothing was checked.
function B:UpdateGroupCheckStrip(force,confirmedOnly)
  if not self:ModuleOn("groupcheck") then return false end
  local s=self.groupCheckStrip
  if s and s.preview then return end
  if A.Combat() or not self.db or not self.db.enabled then if s then s:Hide() end; return end
  local mode=self:GroupCheckRosterMode()
  local window=self.coverageFrame
  force=force or (s and s:IsShown() and s.forced)
  local allowed=mode and not (window and window:IsShown())
    and (force or (self:GroupCheckWantsAuto(mode) and not self.groupCheckDismissed))
  if not allowed then if s then s:Hide() end; return end
  local _,players,ctx=self:ReadGroupCheck()
  local gaps=self:GroupCheckGaps(players,ctx)
  if confirmedOnly and #gaps==0 then return nil,players end
  local unchecked=uncheckedGap(players)
  -- No gaps among checked players but someone was not checked: never say covered. An already visible
  -- (or ready-check) strip stays and names them; otherwise nothing new appears.
  if #gaps==0 and unchecked then
    if not ((s and s:IsShown()) or force) then return nil,players end
  end
  if unchecked then gaps[#gaps+1]=unchecked end
  if #gaps==0 then
    if not (ctx and ctx.partyRankChecked) and #self:GroupCheckVisibleColumns(players,ctx)==0 then
      if s and s:IsShown() then s:Hide() end
      return nil,players
    end
    if s and s:IsShown() and not s.coveredShown then
      s.coveredShown=true
      for _,chip in ipairs(s.chips) do chip:Hide() end
      s.label:Hide(); s.report:Hide(); s.details:Hide(); s.covered:Show()
      s.close:SetWidth(STRIP_CLOSE_WIDTH)
      local closeX=10+(s.covered:GetStringWidth() or 110)+10
      s.close:ClearAllPoints(); s.close:SetPoint("LEFT",s.content,"LEFT",closeX,0)
      sizeStrip(s,closeX+STRIP_CLOSE_WIDTH+6,stripMaxWidth())
      self:CancelTimer("group-check-strip-poll")
      self:StartTimer("group-check-strip-covered",STRIP_COVERED,function() if s:IsShown() and s.coveredShown then s:Hide() end end)
    end
    return false,players
  end
  s=s or self:BuildGroupCheckStrip()
  s.forced=force and true or nil
  self:DrawGroupCheckStrip(mode,players,ctx,gaps)
  return true,players
end

function B:RefreshGroupCheckStripDirty()
  local s=self.groupCheckStrip
  if not s or not s:IsShown() or s.preview then return end
  if A.Combat() or not self.db or not self.db.enabled then s:Hide(); return end
  local mode,count=self:GroupCheckRosterMode()
  local ctx=s.context
  if mode~=s.mode or not ctx or not ctx.providers or not s.players or count~=#s.players or not s.dirty then return self:UpdateGroupCheckStrip() end
  if not readDirtyRoster(self,mode,s.players,ctx,s.dirty) then return self:UpdateGroupCheckStrip() end
  s.dirty={}
  checkGroupRanks(self,s.players,ctx)
  local gaps=self:GroupCheckGaps(s.players,ctx)
  local unchecked=uncheckedGap(s.players)
  if unchecked then gaps[#gaps+1]=unchecked end
  if #gaps==0 then return self:UpdateGroupCheckStrip() end
  self:DrawGroupCheckStrip(mode,s.players,ctx,gaps)
end

function B:ScheduleGroupCheckStrip(delay)
  if not self:ModuleOn("groupcheck") then return false end
  self:StartTimer("group-check-strip",delay or STRIP_SETTLE,function() B:UpdateGroupCheckStrip() end)
  self:EnsureGroupCheckIdle()
end

-- While grouped with automatic display wanted, check quietly every 10 seconds out of combat so the strip
-- returns as soon as a buff drops, even with no roster, zone or combat change. Stops itself when not needed.
local STRIP_IDLE=10
function B:GroupCheckIdleWanted()
  if not self:ModuleOn("groupcheck") then return false end
  if not self.db or not self.db.enabled then return false end
  local mode=self:GroupCheckRosterMode()
  return mode and self:GroupCheckWantsAuto(mode) and true or false
end

function B:EnsureGroupCheckIdle()
  if not self:ModuleOn("groupcheck") then return false end
  if self.timers and self.timers["group-check-idle"] then return end
  if not self:GroupCheckIdleWanted() then return end
  self:StartTimer("group-check-idle",STRIP_IDLE,function() B:GroupCheckIdleTick() end)
end

function B:GroupCheckIdleTick()
  if not self:GroupCheckIdleWanted() then return end
  local s,f=self.groupCheckStrip,self.coverageFrame
  if not A.Combat() and not self.groupCheckDismissed and not (s and s:IsShown()) and not (f and f:IsShown())
    and not (self.timers and self.timers["group-check-strip"]) then
    self:UpdateGroupCheckStrip()
  end
  self:StartTimer("group-check-idle",STRIP_IDLE,function() B:GroupCheckIdleTick() end)
end

-- Beta only: the strip with sample data, for checking its look without a group.
function B:PreviewGroupCheckStrip(kind)
  if not self:ModuleOn("groupcheck") then return false end
  if not self:GroupCheckSamplesAllowed() then self.Print(self:Text("Samples are only available in test builds.")); return end
  if A.Combat() then return end
  kind=kind=="party" and "party" or "raid"
  local players,ctx=self:PreviewGroupCheck(kind)
  local s=self.groupCheckStrip or self:BuildGroupCheckStrip()
  s:Hide(); s.preview=kind
  local gaps=self:GroupCheckGaps(players,ctx)
  local unchecked=uncheckedGap(players)
  if unchecked then gaps[#gaps+1]=unchecked end
  self:DrawGroupCheckStrip(kind,players,ctx,gaps)
  return true
end

function B:UpdateCoverageDisplay(rosterChanged)
  if not self:ModuleOn("groupcheck") then return false end
  local f,s=self.coverageFrame,self.groupCheckStrip
  if A.Combat() or not self.db.enabled then return end
  -- The ordinary refresh pass only closes stale windows; with nothing open it costs no API calls.
  if not rosterChanged and not (f and f:IsShown()) and not (s and s:IsShown()) then return end
  local mode=self:GroupCheckRosterMode()
  if not mode then
    self.groupCheckDismissed=nil; self.groupCheckDismissedRoster=nil
    self:CancelTimer("group-check-strip")
    if f and f:IsShown() and not f.preview then f:Hide() end
    if s and s:IsShown() and not s.preview then s:Hide() end
    return
  end
  if f and f:IsShown() then
    if f.mode~=mode and not f.preview then self:RefreshGroupCheck() end
    return
  end
  if not rosterChanged then return end
  if self.groupCheckDismissed and self.groupCheckDismissedRoster~=self:GroupCheckRosterSignature() then
    self.groupCheckDismissed=nil; self.groupCheckDismissedRoster=nil
  end
  if s and s:IsShown() and not s.preview then self:ScheduleGroupCheckStrip(1)
  elseif self:GroupCheckWantsAuto(mode) and not self.groupCheckDismissed then self:ScheduleGroupCheckStrip() end
end

function B:GroupCheckRosterChanged()
  if not self:ModuleOn("groupcheck") then return false end
  if self.coverageFrame and self.coverageFrame:IsShown() then self:RefreshGroupCheck() end
  self:UpdateCoverageDisplay(true)
end

-- Ready checks: for a raid leader or assist, or a party leader, when the owner opted in.
function B:GroupCheckCanLead(mode)
  if A.Call(UnitIsGroupLeader,"player")==true then return true end
  return mode=="raid" and A.Call(UnitIsGroupAssistant,"player")==true
end

function B:GroupCheckReadyCheck()
  if not self:ModuleOn("groupcheck") then return false end
  if not self.db or not self.db.enabled or self.db.groupCheckReadyCheck~=true or A.Combat() then return end
  local mode=self:GroupCheckRosterMode()
  if not mode or not self:GroupCheckCanLead(mode) then return end
  local f=self.coverageFrame
  if f and f:IsShown() then f.preview=nil; self:RefreshGroupCheck(); return true end
  local shown,players=self:UpdateGroupCheckStrip(true)
  if shown==false then
    local readable=0
    for _,entry in ipairs(players or {}) do if not entry.state then readable=readable+1 end end
    localPrint(L("Group check: everyone covered (%d of %d readable)."):format(readable,#(players or {})))
  end
  return shown
end

-- Quick toggle for /bt check and Ctrl-click on the minimap button: always the full window.
function B:ToggleGroupCheck()
  if not self:ModuleOn("groupcheck") then return false end
  if not self.db then return end
  if A.Combat() then self.Print(self:Text("Group check is available after combat.")); return end
  local f=self.coverageFrame
  if f and f:IsShown() then
    self:CloseGroupCheck(); return false
  end
  return self:OpenGroupCheck()
end

function B:StartGroupCheckEvents()
  if self.groupCheckEvents or not self:ModuleOn("groupcheck") then return end
  local events=CreateFrame("Frame")
  B.groupCheckEvents=events
  for _,event in ipairs({"READY_CHECK","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_ENTERING_WORLD"}) do pcall(events.RegisterEvent,events,event) end
  events:SetScript("OnEvent",function(_,event)
    if event=="READY_CHECK" then B:GroupCheckReadyCheck()
    elseif event=="PLAYER_REGEN_DISABLED" then
      B:CancelTimer("group-check-strip")
      if B.groupCheckStrip then B.groupCheckStrip:Hide() end
    elseif B.db and B.db.enabled and not A.Combat() then
      -- After combat or a loading screen, check again once auras have settled.
      if B.groupCheckDismissed and B.groupCheckDismissedRoster~=B:GroupCheckRosterSignature() then
        B.groupCheckDismissed=nil; B.groupCheckDismissedRoster=nil
      end
      local mode=B:GroupCheckRosterMode()
      if mode and B:GroupCheckWantsAuto(mode) and not B.groupCheckDismissed then B:ScheduleGroupCheckStrip() end
    end
  end)
end
