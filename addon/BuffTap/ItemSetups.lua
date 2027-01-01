-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
-- Independent item setups. The normal per-spec baseline remains owned by Situations.
local _,B=...
local A=B.API
local scopes={groups=true,instances=true,raids=true}
local fields={
 weapons={'weaponReminder','weaponMainHand','weaponOffHand','weaponChoices','weaponCoatings','weaponSeconds','weaponLocation','weaponApply','weaponReplace','weaponSkipEmpty','weaponsPauseResting'},
 consumables={'consumablesEnabled','consumableFamilies','consumableChoices','consumableSeconds','consumableModes','consumableLocations','consumableAutoOrder','consumableAutoTypes','consumablesPauseResting','consumableHideEmpty'},
}
local maps={weaponChoices=true,weaponCoatings=true,consumableFamilies=true,consumableChoices=true,consumableSeconds=true,consumableModes=true,consumableLocations=true,consumableAutoOrder=true,consumableAutoTypes=true}
local categoryFor={}; for category,list in pairs(fields) do for _,key in ipairs(list) do categoryFor[key]=category end end
local function copy(v)
 if type(v)~='table' then return v end
 local out={}; for k,x in pairs(v) do out[k]=copy(x) end; return out
end
function B:ItemEditScope(category) return self.itemEditScopes and self.itemEditScopes[category] or 'everywhere' end
local function root(self,spec,create)
 local all=self.db and self.db.itemSetups
 if not all and create then all={}; self.db.itemSetups=all end
 if not all then return end
 if spec then
  if create then all.spec=all.spec or {}; all.spec[spec]=all.spec[spec] or {} end
  return all.spec and all.spec[spec]
 end
 return all
end
local function saved(self,category,scope,spec)
 local shared=root(self); shared=shared and shared[category]; local value=shared and shared[scope]
 local personal=root(self,spec); personal=spec and personal and personal[category]
 if personal and personal[scope]~=nil then value=personal[scope] end
 return value
end
function B:ItemSetupCustomized(category)
 return type(saved(self,category,self:ItemEditScope(category),self:EditSpec()))=='table'
end
local function base(self,category,spec)
 local below=self:SituationPreview('solo',category,spec or false); local out={}
 for _,key in ipairs(fields[category]) do
  local v=below[key]; if v==nil then v=self.db[key] end
  if maps[key] then v=type(v)=='table' and copy(v) or {} end
  out[key]=v
 end
 return out
end
function B:ItemSetupPreview(category,scope,spec)
 local out=base(self,category,spec)
 if scope=='everywhere' then return out end
 for _,candidate in ipairs({'groups','instances','raids'}) do
  local value=saved(self,category,candidate,spec)
  if type(value)=='table' then out=copy(value) end
  if candidate==scope then break end
 end
 return out
end
function B:ClearItemSetupPass()
 if self.itemSetupPassDepth and self.itemSetupPassDepth>0 then self.itemSetupPass={} else self.itemSetupPass=nil end
end
function B:BeginItemSetupPass()
 local depth=(self.itemSetupPassDepth or 0)+1
 self.itemSetupPassDepth=depth
 if depth==1 then self.itemSetupPass={} end
end
function B:EndItemSetupPass()
 local depth=(self.itemSetupPassDepth or 0)-1
 if depth<=0 then self.itemSetupPassDepth=nil; self.itemSetupPass=nil
 else self.itemSetupPassDepth=depth end
end
local function setItemSetupValue(self,category,scope,spec,key,value,mapKey)
 if A.Combat() or categoryFor[key]~=category or not scopes[scope] then return false end
 local target=root(self,spec,true)
 target[category]=target[category] or {}
 local values=target[category][scope]
 if type(values)~='table' then values=self:ItemSetupPreview(category,scope,spec); target[category][scope]=values end
 if mapKey~=nil then values[key]=values[key] or {}; values[key][mapKey]=value else values[key]=copy(value) end
 self:ClearItemSetupPass()
 return self:SituationChanged()
end
function B:SetItemSetupValue(category,key,value,mapKey)
 return setItemSetupValue(self,category,self:ItemEditScope(category),self:EditSpec(),key,value,mapKey)
end
function B:ResetItemSetup(category)
 if A.Combat() then return end
 local scope=self:ItemEditScope(category); if not scopes[scope] then return end
 local spec=self:EditSpec(); local target=root(self,spec,true); target[category]=target[category] or {}
 if spec then target[category][scope]=false else target[category][scope]=nil end
 self:ClearItemSetupPass(); self:SituationChanged(); self:Options()
end
function B:MigrateItemLocations()
 if not self.db or self.db.itemLocationsMigrated==1 then return end
 local rank={everywhere=0,groups=1,instances=2,raids=3}
 local order={"groups","instances","raids"}
 local migratedConsumableScopes={}
 -- Capture effective choices before disabling restricted families in the baseline.
 -- Spec data belongs to situationSettings.spec, and often contains only a few overrides.
 local originals={}
 for _,spec in ipairs({false,1,2}) do
  originals[spec or 0]={weapons=base(self,"weapons",spec),consumables=base(self,"consumables",spec)}
 end
 local function migrateTarget(src,spec,category)
  if type(src)~="table" then return end
  local old=originals[spec or 0][category]
  local target=root(self,spec,true); target[category]=target[category] or {}
  if category=="weapons" then
   local wl=old.weaponLocation
   if scopes[wl] then
    if target.weapons[wl]==nil then
     local snap=copy(old); snap.weaponLocation="everywhere"; target.weapons[wl]=snap
    end
    src.weaponReminder=false
   end
   src.weaponLocation="everywhere"
   return
  end
  local locs=old.consumableLocations or {}
  local instOnly=self.db.consumablesInstanceOnly==true
  local visible,famLoc,needed={},{},{}
  for _,fam in ipairs(self.ConsumableVisibleFamilies or self.ConsumableFamilies or {}) do
   if not fam.hidden then
    visible[#visible+1]=fam
    local loc=locs[fam.key] or (instOnly and "instances") or "everywhere"
    if not rank[loc] then loc="everywhere" end
    famLoc[fam.key]=loc
    if self:ConsumableFamilySelected(fam,old) and loc~="everywhere" then needed[loc]=true end
   end
  end
  -- A spec can explicitly turn a globally restricted family off. It still needs
  -- its own migrated copy, otherwise the new shared snapshot would turn it back on.
  if spec then for scope in pairs(migratedConsumableScopes) do needed[scope]=true end
  else for scope in pairs(needed) do migratedConsumableScopes[scope]=true end end
  for _,scope in ipairs(order) do
   if needed[scope] and target.consumables[scope]==nil then
    local snap=copy(old); snap.consumableLocations={}
    -- Keep checklist children, pinned items and Auto order while changing visible family gates.
    for _,fam in ipairs(visible) do
     snap.consumableFamilies[fam.key]=self:ConsumableFamilySelected(fam,old) and rank[famLoc[fam.key]]<=rank[scope]
    end
    target.consumables[scope]=snap
   end
  end
  src.consumableFamilies=src.consumableFamilies or {}
  for _,fam in ipairs(visible) do
   if self:ConsumableFamilySelected(fam,old) and famLoc[fam.key]~="everywhere" then src.consumableFamilies[fam.key]=false end
  end
  src.consumableLocations={}
 end
 migrateTarget(self.db,nil,"weapons"); migrateTarget(self.db,nil,"consumables")
 local specs=self:SpecRoot()
 for i=1,2 do
  local sp=specs and type(specs[i])=="table" and specs[i]
  if sp then
   for _,category in ipairs({"weapons","consumables"}) do
    if type(sp[category])=="table" then migrateTarget(sp[category],i,category) end
   end
  end
 end
 self.db.consumablesInstanceOnly=false
 self.db.itemLocationsMigrated=1
end
function B:NormalizeItemSetups()
 self:MigrateItemLocations()
 local source=type(self.db.itemSetups)=='table' and self.db.itemSetups or {}; local out={spec={}}
 local function cleanRoot(src,dest,spec)
  if type(src)~='table' then return end
  for category,list in pairs(fields) do
   local setups=src[category]
   if type(setups)=='table' then
    dest[category]={}
    for scope in pairs(scopes) do
     local data=setups[scope]
     if data==false then dest[category][scope]=false
     elseif type(data)=='table' then
      local clean=self:CleanSituationCategory(category,data); local values=base(self,category,spec)
      for _,key in ipairs(list) do
       if maps[key] then
        values[key]=clean[key] or {}
       elseif clean[key]~=nil then values[key]=clean[key]
       elseif type(data[key])=='boolean' then values[key]=data[key] end
      end
      dest[category][scope]=values
     end
    end
   end
  end
 end
 cleanRoot(source,out)
 for i=1,2 do out.spec[i]={}; cleanRoot(type(source.spec)=='table' and source.spec[i],out.spec[i],i) end
 self.db.itemSetups=out; self.itemSetupEditors=nil; self:ClearItemSetupPass()
end
-- Read scope facts each time, including at PreClick: an event cannot leave a stale setup castable.
local function matches(self,scope)
 local context=self:DetectSituation()
 if context=='pvp' or context=='unknown' then return false end
 if scope=='instances' then return self:InGroupInstance()==true end
 if scope=='raids' then return context=='raid' or A.Call(IsInRaid)==true end
 return context=='party' or context=='raid' or A.Call(IsInRaid)==true or A.Call(IsInGroup)==true
end
local function activeSpecForPass(self)
 local cache=self.itemSetupPass
 if cache then
  if cache.spec~=nil then return cache.spec or nil end
  local spec=self:ActiveSpec()
  cache.spec=spec or false
  return spec
 end
 return self:ActiveSpec()
end
local function matchesForPass(self,scope)
 local cache=self.itemSetupPass
 if cache then
  local m=cache[scope]
  if m~=nil then return m end
  m=matches(self,scope)
  cache[scope]=m
  return m
 end
 return matches(self,scope)
end
local function hasCategorySetup(all,category)
 if type(all)~='table' then return false end
 if all[category] and next(all[category])~=nil then return true end
 local sp=all.spec
 if sp then
  for i=1,2 do
   local entry=sp[i]
   if entry and entry[category] and next(entry[category])~=nil then return true end
  end
 end
 return false
end
function B:ActiveItemScope(category)
 local all=self.db and self.db.itemSetups
 if not hasCategorySetup(all,category) then return 'everywhere' end
 local spec=activeSpecForPass(self)
 for _,scope in ipairs({'raids','instances','groups'}) do
  if type(saved(self,category,scope,spec))=='table' and matchesForPass(self,scope) then return scope end
 end
 return 'everywhere'
end
function B:SetActiveConsumablesEnabled(on)
 if A.Combat() then return end
 local scope=self:ActiveItemScope("consumables")
 local spec=self:ActiveSpec()
 if scope=="everywhere" then
  if spec then self:SetSpecValue(spec,"consumables","consumablesEnabled",on)
  else self.db.consumablesEnabled=on end
  self:ClearItemSetupPass()
  return
 end
 return setItemSetupValue(self,"consumables",scope,spec,"consumablesEnabled",on)
end
function B:SetActiveConsumableChoice(family,itemID)
 if A.Combat() or not family then return end
 local oldSpec=self.editSpec; local oldScopes=self.itemEditScopes
 self.itemEditScopes={consumables=self:ActiveItemScope('consumables')}; self.editSpec=self:ActiveSpec()
 if family.multi then self:ToggleElixir(itemID)
 else self:EditorSettings('consumables').consumableChoices[family.key]=itemID end
 self.editSpec=oldSpec; self.itemEditScopes=oldScopes
 self:ClearItemSetupPass()
end
local preference=B.Preference
local PRIORITY={'raids','instances','groups'}
function B:Preference(key)
  -- Mask only runtime switches, including spec and group overrides. Editors and
  -- shared item lookups must still see the original settings and item data.
  if key=="consumablesEnabled" and not self:ModuleOn("consumables") then return false end
  if key=="weaponReminder" and not self:ModuleOn("weapons") then return false end
 local category=categoryFor[key]; if not category then return preference(self,key) end
 -- The setup in effect is looked up once per refresh. Every edit clears the pass.
 local pass=self.itemSetupPass; local found=pass and pass.found and pass.found[category]
 if found==nil then
  found=false
  if hasCategorySetup(self.db and self.db.itemSetups,category) then
   local spec=activeSpecForPass(self)
   for _,scope in ipairs(PRIORITY) do
    local value=saved(self,category,scope,spec)
    if type(value)=='table' and matchesForPass(self,scope) then found=value; break end
   end
  end
  if pass then pass.found=pass.found or {}; pass.found[category]=found end
 end
 if found then return found[key] end
 return preference(self,key)
end
local editor=B.EditorSettings
function B:EditorSettings(category)
 if not fields[category] then return editor(self,category) end
 self.itemSetupEditors=self.itemSetupEditors or {}
 if self.itemSetupEditors[category] then return self.itemSetupEditors[category] end
 local owner=self; local nested={}
 local cached,cachedSig
 local function snapshot()
  local scope=owner:ItemEditScope(category)
  if scope=='everywhere' then return editor(owner,category) end
  local spec=owner:EditSpec()
  local sig=tostring(scope)..":"..tostring(spec)..":"..tostring(owner.situationRevision or 0)..":"..tostring(owner.itemSetupEditRev or 0)
  if cachedSig~=sig or not cached then
   cached=owner:ItemSetupPreview(category,scope,spec)
   cachedSig=sig
  end
  return cached
 end
 local function read(key)
  if categoryFor[key]~=category then return editor(owner,category)[key] end
  return snapshot()[key]
 end
 local function write(key,value,mapKey)
  owner.itemSetupEditRev=(owner.itemSetupEditRev or 0)+1; cachedSig=nil
  if scopes[owner:ItemEditScope(category)] and categoryFor[key]==category then return owner:SetItemSetupValue(category,key,value,mapKey) end
  local normal=editor(owner,category)
  if mapKey~=nil then normal[key][mapKey]=value else normal[key]=value end
 end
 local proxy=setmetatable({}, {__index=function(_,key)
  if not maps[key] or categoryFor[key]~=category then return read(key) end
  if not nested[key] then nested[key]=setmetatable({}, {__index=function(_,k) local v=read(key); return v and v[k] end,__newindex=function(_,k,v) write(key,v,k) end}) end
  return nested[key]
 end,__newindex=function(_,key,value) write(key,value) end})
 self.itemSetupEditors[category]=proxy; return proxy
end
local setValue=B.SetSituationValue
function B:SetSituationValue(context,category,key,value,mapKey)
 if fields[category] and scopes[self:ItemEditScope(category)] then return self:SetItemSetupValue(category,key,value,mapKey) end
 return setValue(self,context,category,key,value,mapKey)
end
local setEditor=B.SetEditorPreference
function B:SetEditorPreference(key,value)
 local category=categoryFor[key]
 if category then
  if scopes[self:ItemEditScope(category)] then return self:SetItemSetupValue(category,key,value) end
  -- Extra item rules were historically shared; retain that baseline behavior.
  if key=='weaponApply' or key=='weaponReplace' or key=='weaponSkipEmpty' or key=='weaponsPauseResting' or key=='consumablesPauseResting' or key=='consumableHideEmpty' then
   self.db[key]=value; self:SituationChanged(); return true
  end
 end
 return setEditor(self,key,value)
end
