-- This Source Code Form is subject to the terms of the Mozilla Public
-- License, v. 2.0. See LICENSE-MPL-2.0.txt.
local _,B=...
local A,P=B.API,B.PlaceTools

-- "Weapons after fishing": remembers what both hands held before a fishing pole, and offers it again once you stop
-- casting for the time the rule waits. A pole takes both hands, so the off-hand follows the main hand.
local STABLE=1.5 -- weapons are remembered once both hands have stayed the same this long, never halfway through a change
local DROPPED=10 -- an off-hand that disappears may be the first half of putting a pole on, so it is kept in mind longer
local LATE=60 -- how long a main-hand swap that seemed to fail may still arrive, and how long one click may still finish the job
local NEWS=8 -- how long other chat lines wait so both hands make one
local WAITS={[30]=true,[60]=true,[120]=true,[300]=true}
local FISHING={[7620]=true,[7731]=true,[7732]=true,[18248]=true,[1229271]=true}
-- Seconds a rule waits after the activity it watches. Only fishing uses it so far.
function B:PlaceWait(value) return WAITS[value] and value or 60 end

-- What a fishing rule asks for, whatever its number. An imported or copied setup can reuse a number for another rule.
local function terms(rule)
  local function list(t) local out={}; for i,v in ipairs(t or {}) do out[i]=tostring(v) end; table.sort(out); return table.concat(out,",") end
  return table.concat({rule.id,rule.how,B:PlaceWait(rule.wait),rule.state or "any",rule.group or "any",list(rule.places),list(rule.except)},"|")
end

-- main and off: the usual weapons. fished: the pole (its own ID) the line was last cast with. back: the main hand was put back
-- and the off-hand is still to follow; saved, so a reload, a fight or switching the rule off can't lose it.
local function hands()
  if type(BuffTapDB)~="table" then BuffTapDB={} end
  if type(BuffTapDB.placeHands)~="table" then BuffTapDB.placeHands={} end
  local h=BuffTapDB.placeHands
  for _,key in ipairs({"main","off"}) do
    local r=h[key]
    if r~=nil and (type(r)~="table" or not A.Number(r.item) or not A.Text(r.guid) or not P.linkKey(r.link)) then h[key]=nil end
  end
  if not A.Text(h.fished) then h.fished=nil end
  if type(h.back)~="table" or not h.main or not h.off then h.back=nil elseif not A.Text(h.back.terms) then h.back.terms=nil end
  return h
end
function B:PlaceHands() return hands() end
local function isPole(id)
  local ok,_,_,_,_,_,class,sub=pcall(C_Item and C_Item.GetItemInfoInstant or error,id)
  if not ok or not A.Number(class) or not A.Number(sub) then return nil end
  return class==2 and sub==20
end
-- What a hand holds, false when it is certainly empty, or nil when that can't be read.
local function read(self,slot,now)
  local id,link,guid=P.wornID(slot),A.Call(GetInventoryItemLink,"player",slot),P.copyID(nil,slot)
  if id then return guid and P.linkKey(link) and {item=id,link=link,guid=guid} or nil end
  if P.emptySlot(self,slot,now) then return false end
end
local function twin(a,b) return a and b and P.fullKey(a.link)==P.fullKey(b.link) or false end
local function same(now,known) return now and known and (now.guid==known.guid or twin(now,known)) or false end
local function rules(self)
  local out={}
  for _,rule in ipairs(self.db.placeRules or {}) do if rule.enabled and rule.kind=="fishing" then out[#out+1]=rule end end
  return out
end
local function eachVisit(self,fn) for _,rule in ipairs(rules(self)) do local v=self.placeVisits and self.placeVisits[rule.id]; if v then fn(v) end end end

-- The slot and the weapon to put back next, or nil. The third value is true when it can't be told yet.
local function nextStep(self,known,now)
  local main=P.wornID(16)
  if not main then return nil,nil,known.back~=nil end
  local pole=isPole(main)
  if pole==nil then return nil,nil,true end
  if pole then return known.main and 16 or nil,known.main end
  if not known.back then return end
  local one=read(self,16,now)
  if not one then return nil,nil,true end
  -- Another main hand, or anything in the off-hand, is your own choice and ends it.
  if not same(one,known.main) or P.wornID(17) then known.back=nil; return end
  if read(self,17,now)~=false then return nil,nil,true end
  -- With two identical weapons the game may have used the off-hand's copy, so the other one goes here.
  if one.guid==known.off.guid then
    if not twin(known.main,known.off) then known.back=nil; return end
    return 17,known.main
  end
  return 17,known.off
end

local function isFishing(spell)
  if A.Number(spell) then
    if FISHING[spell] then return true end
    local name,fish=A.Call(C_Spell and C_Spell.GetSpellName,spell),A.Call(C_Spell and C_Spell.GetSpellName,7620)
    return A.Text(name) and name==fish
  end
  local ok,name=pcall(UnitChannelInfo or error,"player")
  return ok and A.Text(name) and name==A.Call(C_Spell and C_Spell.GetSpellName,7620)
end
-- Only the start of a cast says which pole was used. Its end restarts the wait, if it is the same cast with the same pole;
-- on its own, late, or after another pole went on, it proves nothing.
function B:PlaceFished(started,spell,cast)
  if not rules(self)[1] or isPole(P.wornID(16))~=true then return end
  local pole=P.copyID(nil,16); if not pole then return end
  local fishing,known=self.placeFishing,hands()
  cast=A.Text(cast) and cast or nil; spell=A.Number(spell) and spell or nil
  if started then
    if not isFishing(spell) then return end
    known.fished=pole; known.back=nil; self.placeHandsGo=nil
    local ctx=self:PlaceContext()
    self.placeFishing={at=GetTime(),zone=ctx and ctx.zone,casting={pole=pole,cast=cast,spell=spell}}
  else
    local line=fishing and fishing.casting
    if not line or line.pole~=pole or known.fished~=pole or line.cast and cast and line.cast~=cast or line.spell and spell and line.spell~=spell then return end
    fishing.at=GetTime()
    -- Without a cast ID this could be the end of an earlier cast, so a line still out keeps its own end.
    if not self:PlaceCasting() then fishing.casting=nil end
  end
  eachVisit(self,function(v) v.tries=nil end)
  self:QueuePlaces(.1)
end
function B:PlaceFishingFight()
  local f,go=self.placeFishing,self.placeHandsGo
  if f then f.fought=true; f.casting=nil end
  if go then go.fought=true end
end
-- With the rule or the page off nobody sees what you do with the pole, so an earlier cast no longer counts.
-- An off-hand still to come is kept.
function B:PlaceFishingRules()
  local saved=type(BuffTapDB)=="table" and BuffTapDB.placeHands
  if self.db and type(saved)=="table" and not (self:ModuleOn("situational") and self.db.enabled and self.db.placeEnabled==true and rules(self)[1]) then saved.fished=nil end
  -- A swap goes on by itself only under the rule it began with. Once that rule changed, by hand or through an imported or
  -- copied setup, changing it back does not bring the permission back. The off-hand itself is still remembered.
  local go,back=self.placeHandsGo,type(saved)=="table" and type(saved.back)=="table" and saved.back or nil
  if not self.db or not go and not (back and back.terms) then return end
  local now={}
  for _,rule in ipairs(self.db.placeRules or {}) do if rule.kind=="fishing" then now[terms(rule)]=true end end
  if go and not now[go.terms] then self.placeHandsGo=nil end
  if back and back.terms and not now[back.terms] then back.terms=nil end
end
-- The off-hand may be sold or banked. Then what you hold now becomes your usual set.
function B:PlaceHandsPending() return hands().back~=nil and isPole(P.wornID(16))==false end
function B:KeepTheseHands()
  if not self:PlaceHandsPending() then return false end
  if A.Combat() then B.Print(self:Text("Gear can't be changed in combat.")); return false end
  local known=hands(); local one,two=read(self,16,GetTime()),read(self,17,GetTime())
  -- Both hands have to be certain first, or a weapon you are holding could be forgotten.
  if not one or two==nil then B.Print(self:Text("BuffTap can't read both of your hands yet, so nothing was changed. Try again in a moment.")); return false end
  known.back=nil; self.placeHandsGo=nil; self.placeHandsSeen=nil
  known.main=one; known.off=two or nil
  self:QueuePlaces(.1); return true
end
-- An edited rule doesn't finish what a click started under its old settings.
function B:PlaceFishingEdited(id)
  if self.placeHandsGo and self.placeHandsGo.rule==id then self.placeHandsGo=nil end
  local rule=self:PlaceRule(id)
  if rule and rule.kind=="fishing" and self.placeFishing then self.placeFishing.hidden=nil end
end
-- Seconds other chat lines still wait for the off-hand, or nil.
function B:PlaceHandsNews(now)
  local go=self.placeHandsGo; local left=go and go.at+NEWS-now
  return left and left>0 and left+.05 or nil
end
-- Dismissed: the pole's reminder waits for the next cast, and an off-hand still to come is given up.
function B:HidePlaceHands(slot)
  if slot==17 then hands().back=nil; self.placeHandsGo=nil elseif self.placeFishing then self.placeFishing.hidden=true end
end
-- PerformPlaceSwap calls this just before the main hand changes.
function B:PlaceHandsStarted(rule)
  local known=hands()
  known.back=known.off and {terms=rule and terms(rule)} or nil
  -- The same click or automatic change may also put the off-hand on, for a limited time and only under this rule as it is now.
  self.placeHandsGo=rule and known.off and {rule=rule.id,terms=terms(rule),at=GetTime()} or nil; self.placeHandsAt=GetTime()
  if self.placeEmpty then self.placeEmpty[17]=nil end -- an empty off-hand has to be seen anew after the change
end

-- True when this rule could only go on with a click in the Situational window, and that window is switched off.
-- An off-hand on its way keeps the rule it began with.
local function outOfReach(self,rule,visit,known,main,now)
  if self.db.placeWindow==true or rule.how=="queue" then return false end
  local tired=(visit.tries or 0)>=3
  if known.back and (not main or isPole(main)==false) then
    local go,mine=self.placeHandsGo,terms(rule)
    if tired then return true end
    if go and go.terms==mine and (go.fought or now<go.at+LATE) and rule.how~="remind" then return false end
    return not (rule.how=="auto" and known.back.terms==mine)
  end
  return tired or self:PlaceNeedsWindow(rule)
end
-- Fills in the status of every fishing rule and returns the one action that is due, if any.
function B:PlaceFishingAction(ctx,now,look,others)
  local list=rules(self)
  if not list[1] then self.placeFishing=nil; self.placeHandsSeen=nil; self.placeHandsGo=nil; return end
  local known,main,gear=hands(),P.wornID(16),self:PlaceGearMemory()
  local rule,visit
  for _,r in ipairs(list) do
    local v=self.placeVisits[r.id]
    if v and v.on and not v.unsure then
      if now<v.ready then self.placeStatus[r.id]="soon"
      elseif not rule then rule,visit=r,v
      elseif outOfReach(self,rule,visit,known,main,now) and not outOfReach(self,r,v,known,main,now) then
        self.placeStatus[rule.id]="due"; rule,visit=r,v
      else self.placeStatus[r.id]="waiting" end
    end
  end
  local function status(text) if rule then self.placeStatus[rule.id]=text end end
  -- A gear rule that changes either hand looks after it by itself.
  local taken=gear[16] or gear[17]
  for _,other in ipairs(others or {}) do if other.kind~="use" and not other.unseen and (other.slot==16 or other.slot==17) then taken=true end end
  if taken then self.placeHandsSeen=nil; self.placeHandsGo=nil; status("waiting"); return end
  if self.placeRestoring or self.placePending and (self.placePending[16] or self.placePending[17]) then status("soon"); look(now+.3); return end
  local pole; if main then pole=isPole(main) else pole=false end
  if pole==nil then status("unknown"); look(now+3); return end
  local function offer(slot,record,auto,failed)
    local found=P.findInBags(record.item,record.guid)
    if not found then
      local items,complete=P.carried()
      for _,copy in ipairs(items[record.item] or {}) do if not P.copyID(copy.bag,copy.slot) then complete=false end end
      status(complete and "missing" or "unknown")
      -- Really gone: if it turns up later, that takes a new click.
      local go=self.placeHandsGo
      if not complete then look(now+2)
      elseif go and slot==17 then
        go.gone=go.gone or now
        if now>=go.gone+1 then self.placeHandsGo=nil else look(go.gone+1.05) end
      end
      return
    end
    if self.placeHandsGo then self.placeHandsGo.gone=nil end
    status("due")
    return {kind="wear",hands=true,slot=slot,item=record.item,found=found,rule=rule,auto=auto,quiet=rule.how~="auto",note=failed and "failed" or nil,queue=rule.how=="queue" and not auto or nil}
  end
  local tired=visit and (visit.tries or 0)>=3

  if not pole then
    if self.placeFishing then self.placeFishing=nil; eachVisit(self,function(v) v.tries=nil end); tired=false end
    if main then known.fished=nil end -- the next pole needs a cast of its own
    local slot,record,unsure=nextStep(self,known,now)
    if unsure then self.placeHandsSeen=nil; status("soon"); look(now+.5); return end
    if slot then
      -- Right after the main hand the off-hand follows by itself. That ends after three refusals, when the off-hand
      -- is gone, when the rule is edited, or after a minute outside combat. Later on only the same Automatic rule
      -- may do it; otherwise it waits for a click.
      self.placeHandsSeen=nil
      local go=self.placeHandsGo
      if go and go.fought then go.at=now; go.fought=nil end
      if not rule then return end
      if go and (tired or now>=go.at+LATE or go.terms~=terms(rule)) then go=nil; self.placeHandsGo=nil end
      local may=go~=nil or rule.how=="auto" and known.back.terms==terms(rule)
      return offer(slot,record,may and rule.how~="remind" and not tired,tired)
    end
    self.placeHandsGo=nil
    local one=main and read(self,16,now)
    local two=read(self,17,now)
    if not one or two==nil then self.placeHandsSeen=nil; if main then look(now+1.05) end; return end
    local key=one.guid.."|"..(two and two.guid or "")
    local seen=self.placeHandsSeen
    if not seen or seen.key~=key then seen={key=key,at=now}; self.placeHandsSeen=seen end
    local wait=not two and known.off and same(one,known.main) and DROPPED or STABLE
    if now<seen.at+wait then look(seen.at+wait+.05) else known.main=one; known.off=two or nil end
    return
  end

  self.placeHandsSeen=nil; if self.placeEmpty then self.placeEmpty[17]=nil end
  if known.back and not (self.placeHandsAt and now<self.placeHandsAt+LATE) then known.back=nil; self.placeHandsGo=nil end
  -- A cast counts only for the pole it was made with.
  local guid=P.copyID(nil,16)
  if not guid then status("unknown"); look(now+2); return end
  if known.fished and known.fished~=guid then known.fished=nil; self.placeFishing=nil end
  local fishing=self.placeFishing
  if not fishing then fishing={at=now,zone=ctx.zone}; self.placeFishing=fishing end
  if not rule then return end
  if not known.main then status("noweapons"); return end
  if not known.fished then status(nil); return end
  local at=fishing.at+self:PlaceWait(rule.wait)
  if now<at and not fishing.fought and (not fishing.zone or fishing.zone==ctx.zone) and A.Call(IsMounted)~=true then status("soon"); look(at+.05); return end
  if self:PlaceCasting() then status("soon"); look(now+1); return end
  local auto=rule.how=="auto" and not tired
  local action=offer(16,known.main,auto,rule.how=="auto" and tired)
  if auto or not fishing.hidden then return action end
end

-- ---------- Restore my usual gear ----------
local function restorable(self)
  local known,gear=hands(),self:PlaceGearMemory()
  if gear[16] or gear[17] then return nil end
  if known.back then return known end
  -- An old pair is only trusted while the rule keeps it up to date.
  if known.main and self:ModuleOn("situational") and self.db.enabled and self.db.placeEnabled==true and rules(self)[1] and isPole(P.wornID(16))==true then return known end
end
function B:PlaceHandsRestorable() return restorable(self)~=nil end
-- One step of a restore you asked for. True while there is more to wait for.
function B:RestoreHands(run)
  if run.handsOver then return false end
  local known=restorable(self)
  if not known then return false end
  if A.Combat() then run.failed=true; run.handsOver=true; return false end
  if self.placePending and (self.placePending[16] or self.placePending[17]) then return true end
  local slot,record,unsure=nextStep(self,known,GetTime())
  if unsure then return true elseif not slot then return false end
  local found=P.findInBags(record.item,record.guid)
  if not found then
    run.handsOver=true; run.told=true
    B.Print(self:Text("Your usual item, %s, is not in your bags, so nothing was put back.",record.link)); return false
  end
  run.hands=run.hands or {}
  if (run.hands[slot] or 0)>=2 then run.failed=true; run.handsOver=true; return false end
  local ok,why=self:PerformPlaceSwap({kind="wear",hands=true,quiet=true,slot=slot,item=record.item,found=found})
  if ok then run.moved=true; run.hands[slot]=(run.hands[slot] or 0)+1; return true end
  if why=="locked" or why=="moved" then return true end
  run.handsOver=true
  if why=="ambiguous" then run.told=true; B.Print(self:Text("BuffTap can't tell your copies of %s apart. Put the one you want on yourself.",record.link)) else run.failed=true end
  return false
end
