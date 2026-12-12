-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
-- Curated against fresh Forever item tooltips, 2026-12-11. See the 1.32.7 audit.
-- These are effect categories, not estimates of class/spec value or item strength.
local _,B=...
local A=B.API
local names={all="Any type",stamina="Stamina",strength="Strength",agility="Agility",intellect="Intellect",
 spirit="Spirit",["attack-power"]="Attack Power",["spell-power"]="Spell Power",healing="Healing",
 critical="Critical Strike",armor="Armor / Defense",fishing="Fishing",herbalism="Herbalism",other="Other",
 health="Health",mana="Mana",resistance="Resistance"}
local order={food={"stamina","strength","agility","intellect","spirit","attack-power","spell-power","healing","critical","armor","fishing","herbalism","other"},
 flask={"health","mana","spell-power","resistance","stamina"}}
local foodEffects={
 [18125]={"strength"},[19705]={"stamina","spirit"},[19710]={"stamina","spirit"},[24870]={"stamina","spirit"},
 [25661]={"stamina"},[1225778]={"strength","stamina"},[1225779]={"agility","stamina"},
 [1225780]={"spell-power","healing","stamina"},[1248406]={"stamina"},[1248420]={"agility"},
 [1248421]={"intellect"},[1248422]={"strength"},[1249519]={"attack-power"},[1249520]={"spell-power"},
 [1249521]={"fishing"},[1249523]={"critical"},[1249926]={"spirit"},[1249927]={"healing"},[1319310]={"armor"},
 [1248688]={"other"},[1249907]={"herbalism"},[1294007]={"other"},
}
local flasks={[13510]="health",[13511]="mana",[13512]="spell-power",[13513]="resistance",
 [274273]="stamina",[274274]="stamina",[274275]="stamina",[274276]="stamina"}
B.ConsumableTypesByItem={}
for _,family in ipairs(B.ConsumableFamilies) do
 if order[family.key] then
  for _,item in ipairs(family.items) do
   local tags={}
   if family.key=="flask" then if flasks[item.id] then tags[flasks[item.id]]=true end
   else for _,id in ipairs(item.auraIDs or {}) do for _,key in ipairs(foodEffects[id] or {}) do tags[key]=true end end end
   B.ConsumableTypesByItem[item.id]=tags
  end
 end
end
function B:ConsumableAutoTypeApplies(family)
 return type(family)=="table" and order[family.key]~=nil and not family.multi
end
function B:ConsumableAutoTypeAllowed(family,key)
 if not self:ConsumableAutoTypeApplies(family) then return false end
 if key=="all" then return true end
 for _,valid in ipairs(order[family.key]) do if key==valid then return true end end
 return false
end
function B:ConsumableAutoType(family,settings)
 if not self:ConsumableAutoTypeApplies(family) then return "all" end
 local map=settings and settings.consumableAutoTypes or self:Preference("consumableAutoTypes")
 local key=map and map[family.key]
 return self:ConsumableAutoTypeAllowed(family,key) and key or "all"
end
function B:ConsumableAutoTypeName(key) return self:Text(names[key] or names.all) end
function B:ConsumableAutoTypeChoices(family)
 local choices={{key="all",name=names.all}}
 if not self:ConsumableAutoTypeApplies(family) then return choices end
 local present={}
 for _,item in ipairs(family.items) do for key in pairs(self.ConsumableTypesByItem[item.id] or {}) do present[key]=true end end
 for _,key in ipairs(order[family.key]) do if present[key] then choices[#choices+1]={key=key,name=names[key]} end end
 return choices
end
function B:ConsumableAutoTypeMatches(family,item,settings)
 local key=self:ConsumableAutoType(family,settings)
 return key=="all" or (self.ConsumableTypesByItem[item.id] or {})[key]==true
end
function B:SetConsumableAutoType(family,key)
 if A.Combat() or not self:ConsumableAutoTypeAllowed(family,key) then return false end
 self:EditorSettings("consumables").consumableAutoTypes[family.key]=key~="all" and key or nil
 self:InvalidateConsumables(); self:RequestRefresh("consumable Auto type",0)
 return true
end
