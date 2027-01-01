-- This Source Code Form is subject to the terms of the Mozilla Public
-- License, v. 2.0. See LICENSE-MPL-2.0.txt.
local _,B=...
local A,T=B.API,B.OptionsTheme
local function L(key,...) return B:Text(key,...) end

local TICK="Interface\\Buttons\\UI-CheckBox-Check"
local ROW=44
local TOP,TALL=-256,436
local USEFUL=92 -- the Useful here section under the rule list
local PLACES,PLACE_ROW=4,22
local SLOT_NAMES={[11]="First ring",[12]="Second ring",[13]="Top trinket",[14]="Bottom trinket"}
local STATES={{key="any",name="Any time"},{key="riding",name="While riding"},{key="swimming",name="While swimming"},{key="underwater",name="While underwater"},{key="foot",name="On foot"},{key="day",name="During the day"},{key="night",name="At night"}}
local GROUPS={{key="any",name="Alone or in a group"},{key="alone",name="Only alone"},{key="group",name="In any group"},{key="raid",name="In a raid"}}
local HOWS={{key="icon",name="Click it in the window"},{key="queue",name="Use my BuffTap reminder"},{key="auto",name="Automatic"},{key="remind",name="Remind only"}}
local AFTERS={{key="auto",name="Put my usual item back"},{key="remind",name="Remind me to put it back"},{key="leave",name="Leave it on"}}
local USE_HOWS={HOWS[1],HOWS[2],HOWS[4]}
local WAITS={{key=30,name="30 seconds"},{key=60,name="1 minute"},{key=120,name="2 minutes"},{key=300,name="5 minutes"}}
local AFTER_DEFAULT={auto="auto",icon="remind",queue="remind",remind="remind"}
local STATUS={due="Ready to wear",usable="Ready to use",hands="Blocked by your other hand",worn="Worn",soon="Starting soon",missing="Not in your bags",waiting="A rule above comes first",yours="Paused: you changed this slot",paused="Paused: %s handles riding gear",
  noplace="No place chosen yet",noweapons="Equip your usual weapons once first",active="Buff active",done="Used for this visit",cooldown="On cooldown",unusable="Can't be used right now",mybuffs="On in My buffs",unlearned="Not learned yet",mounted="Waiting until you dismount",class="Not for this class",unknown="Can't be checked right now"}
-- Shared with the Situational window, so both describe a rule in the same words.
function B:PlaceStatusText(rule,status)
  if status=="due" and rule.how=="remind" then return L("Showing a reminder") end
  if status=="due" and rule.kind and rule.kind~="fishing" then
    return L(rule.kind=="spell" and "Ready to cast" or "Ready to use")
  end
  if status=="paused" then return L(STATUS.paused,self:PlaceRidingAddon() or "") end
  return status and STATUS[status] and L(STATUS[status]) or ""
end
function B:PlaceStateName(key)
  for _,state in ipairs(STATES) do if state.key==key then return L(state.name) end end
  return ""
end
local function nameOf(list,key) for _,entry in ipairs(list) do if entry.key==key then return L(entry.name) end end return "" end
local function choices(list) return function() return list end end

-- The real item or spell tooltip, so you can see what a rule is about before adding it.
local function placeTip(owner,item,spell,items)
  if not GameTooltip or A.Combat() or not item and not spell then return end
  GameTooltip:SetOwner(owner,"ANCHOR_RIGHT")
  if item and GameTooltip.SetItemByID then GameTooltip:SetItemByID(item)
  elseif spell and GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(spell)
  else GameTooltip:SetText(item and B:PlaceItemName(item) or "",1,1,1) end
  local others={}; for _,id in ipairs(items or {}) do if id~=item then others[#others+1]=B:PlaceItemName(id) end end
  if others[1] then GameTooltip:AddLine(L("Also counts: %s",table.concat(others,", ")),.8,.82,.86,true) end
  GameTooltip:Show(); if GameTooltip.Raise then GameTooltip:Raise() end
end
local function presetTip(row,entry)
  local items=entry.items
  if entry.catalogOnly then items=nil end
  placeTip(row,entry.tipItem,entry.tipSpell,items)
  if not GameTooltip or A.Combat() or not entry.tipItem then return end
  if entry.inventory then GameTooltip:AddLine(L(entry.inventory),.63,.85,.72,true) end
  if entry.reason then GameTooltip:AddLine(entry.reason,.8,.82,.86,true) end
  if entry.hint then GameTooltip:AddLine(L(entry.hint),.8,.82,.86,true) end
  if entry.setProgress then GameTooltip:AddLine(entry.setProgress,.8,.82,.86,true) end
  if entry.catalogOnly then GameTooltip:AddLine(L("Drag a piece from your bags to make its own rule."),.8,.82,.86,true) end
  if entry.preset then
    local places={}
    for _,key in ipairs(entry.preset.places or {}) do places[#places+1]=B:PlaceName(key) end
    if places[1] then GameTooltip:AddLine(L("Places: %s",table.concat(places,", ")),.8,.82,.86,true)
    else GameTooltip:AddLine(L("Choose a place when setting up this rule."),.8,.82,.86,true) end
    if entry.preset.state and entry.preset.state~="any" then GameTooltip:AddLine(nameOf(STATES,entry.preset.state),.8,.82,.86,true) end
  end
  GameTooltip:Show()
end
local function hideTip(owner) if GameTooltip and (not GameTooltip.IsOwned or GameTooltip:IsOwned(owner)) then GameTooltip:Hide() end end

function B:PlaceSummary(rule)
  local where={}
  for i,key in ipairs(rule.places) do if i<=3 then where[#where+1]=self:PlaceName(key) end end
  local text=#rule.places==0 and L("No place chosen yet") or table.concat(where,", ")
  if #rule.places>3 then text=text.." "..L("+%d more",#rule.places-3) end
  if rule.except then text=text.." \194\183 "..L("Except: %s",self:PlaceName(rule.except[1]))..(#rule.except>1 and " "..L("+%d more",#rule.except-1) or "") end
  if rule.state~="any" then text=text.." \194\183 "..nameOf(STATES,rule.state) end
  if rule.group~="any" then text=text.." \194\183 "..nameOf(GROUPS,rule.group) end
  return text.." \194\183 "..nameOf(HOWS,rule.how)
end
function B:ShowPlaceOptions()
  if not self:ModuleOn("situational") then self:FeatureOffMessage(); return end
  if A.Combat() then return end
  self:Options(); self.options.selectTab(16)
end

local SECTIONS={Biome="Biomes",Zone="Zones",Dungeon="Dungeons",Raid="Raids",Battleground="Battlegrounds"}
local ORDER={Zone=1,Dungeon=2,Raid=3,Battleground=4}
-- Every place a rule can use. Names come from the game, so they match your language.
local function placeChoices(rule,field)
  local chosen=rule and rule[field or "places"] or {}
  local out,seen={},{}
  local function add(key,source)
    if seen[key] then return end
    seen[key]=true
    local on; for _,v in ipairs(chosen) do if v==key then on=true end end
    out[#out+1]={key=key,name=B:PlaceName(key),source=source,section=source and SECTIONS[source],icon=on and TICK or nil,on=on and 0 or 1}
  end
  for _,key in ipairs(chosen) do add(key) end
  local spot,here=B:PlaceSpotKey(),B:PlaceHereKey()
  if spot then add(spot,"You are here") end
  if here then add(here,"You are here") end
  if field~="except" then add("all") end
  add("rest"); add("dungeons"); add("raids"); add("battlegrounds")
  local fixed=#out
  for _,biome in ipairs(B.PlaceBiomes) do add("biome:"..biome.key,"Biome") end
  local from=#out+1
  for _,id in ipairs(B.PlaceZones) do add("zone:"..id,"Zone") end
  for _,entry in ipairs(B.PlaceInstances) do add("map:"..entry.id,entry.kind=="raid" and "Raid" or entry.kind=="pvp" and "Battleground" or "Dungeon") end
  local tail={}; for i=from,#out do tail[#tail+1]=out[i] end
  table.sort(tail,function(a,b) if a.source~=b.source then return ORDER[a.source]<ORDER[b.source] end return a.name<b.name end)
  for i,entry in ipairs(tail) do out[from+i-1]=entry end
  return out,fixed
end

function B:BuildPlacePage(ui,tabs,headerSwitch)
  local f=self.options; local p=f.pages[tabs.Situational]; if not p then return end
  local function rule() return f.placeSelected and B:PlaceRule(f.placeSelected) end
  local function changed(r) B:PlaceRulesChanged(r.id); B:UpdatePlacePage() end
  f.placeEnable=ui.check(p,"Enable situational reminders",0,0,function(c)
    B.db.placeEnabled=c:GetChecked()==true; B:SyncPlaces(); B:UpdatePlacePage(); B:UpdateNavStatus()
  end)
  headerSwitch(f.placeEnable,p)
  ui.help(f.placeEnable,"Enable situational reminders",L("This page is for fine-tuning. For everyday buffing, My buffs, Consumables and Weapons are all you need.").."\n\n"..L("When a rule can offer a consumable or weapon buff, it comes before your everyday reminder for that effect. Spells you keep up in My buffs stay there."))

  T.Banner(p,"BannerSituational")
  f.placeRestore=ui.button(p,"Restore my usual gear",498,-212,190,function() B:RestoreUsualGear() end)
  ui.help(f.placeRestore,"Restore my usual gear","Puts back everything these rules changed. You can also set a key for it in the game's Key Bindings under AddOns, or type /bt gear.")

  -- Add a rule.
  ui.card(p,12,-202,692,46)
  f.placePreset=ui.selector(p,L("Choose a rule to add"),28,-212,216,function()
    local list=B:PlacePresetChoices()
    for _,other in ipairs(B:PlaceRuleSources()) do list[#list+1]={key="copy:"..other.char,name=L("Copy rules from %s",other.name),section="Your other characters",source="Your other characters",icon=134331} end
    if not list[1] then list[1]={key="",name="Every ready-made rule is in your list"} end
    return list
  end,function(key)
    if key=="" or key:match("^set:") then return end
    local other=key:match("^copy:(.+)$")
    if other then
      local n=B:CopyPlaceRulesFrom(other)
      B.Print(n>0 and L("Rules copied: %d. They are at the end of your list.",n) or L("Nothing to copy. You already have these rules, or they only work for another class."))
      B:UpdatePlacePage(); return
    end
    local added,why=B:AddPlacePreset(key); if added then f.placeSelected=added.id elseif why then B.Print(why) end
    B:UpdatePlacePage()
  end,true,{width=460,rows=16})
  f.placePreset.sections={["Class buffs"]=true,["You have this"]=true}
  f.placePreset.showTip=presetTip
  f.placeAddBox=ui.editbox(p,260,-212,160); f.placeAddBox:SetJustifyH("LEFT")
  f.placeAddHint=f.placeAddBox:CreateFontString(nil,"OVERLAY","GameFontDisableSmall"); f.placeAddHint:SetPoint("LEFT",2,0); f.placeAddHint:SetPoint("RIGHT",-2,0)
  f.placeAddHint:SetJustifyH("LEFT"); f.placeAddHint:SetWordWrap(false); f.placeAddHint:SetText(L("Drag an item here"))
  local function hint() f.placeAddHint:SetShown((f.placeAddBox:GetText() or "")=="" and not (f.placeAddBox.HasFocus and f.placeAddBox:HasFocus())) end
  f.placeAddBox:HookScript("OnTextChanged",hint); f.placeAddBox:HookScript("OnEditFocusGained",function() f.placeAddHint:Hide() end); f.placeAddBox:HookScript("OnEditFocusLost",hint)
  local function addItem(text)
    if A.Combat() then return end
    text=type(text)=="string" and text or ""
    local id=tonumber(text:match("item:(%d+)") or text:match("^%s*(%d+)%s*$"))
    if not id and text:match("%S") and C_Item and type(C_Item.GetItemInfoInstant)=="function" then id=A.Call(C_Item.GetItemInfoInstant,text:match("^%s*(.-)%s*$")) end
    if not A.Number(id) then if text:match("%S") then B.Print(L("Item not found. Drag it here from your bags instead.")) end return end
    local added,why=B:AddPlaceItem(id)
    if why then B.Print(why) end
    if added then f.placeSelected=added.id; f.placeAddBox:SetText(""); f.placeAddBox:ClearFocus() end
    B:UpdatePlacePage()
  end
  local function drop()
    local kind,id; if GetCursorInfo then kind,id=GetCursorInfo() end
    if kind=="item" and A.Number(id) and not A.Combat() then ClearCursor(); if f.placeShowTarget then f.placeShowTarget() end; addItem(tostring(id)); return true end
  end
  f.placeAddItem=addItem; f.placeDrop=drop
  f.placeAddBox:SetScript("OnReceiveDrag",drop); f.placeAddBox:SetScript("OnMouseDown",drop)
  f.placeAddBox:SetScript("OnEnterPressed",function(e) addItem(e:GetText()) end); f.placeAddBox:SetScript("OnEscapePressed",function(e) e:ClearFocus() end)
  f.placeAdd=ui.button(p,"Add",428,-212,62,function() addItem(f.placeAddBox:GetText()) end)
  ui.help(f.placeAddBox,"Add your own item","Drag gear, a potion, an oil or anything else you can use here from your bags, or type its name or item ID.")

  -- The rules, on the left. The first rule that fits wins its slot.
  local list=CreateFrame("Frame",nil,p); f.placeList=list; list:SetPoint("TOPLEFT",12,TOP); list:SetSize(280,TALL)
  ui.card(list,0,0,280,TALL)
  f.placeListTitle=ui.label(list,"Your rules",16,-14,T.fonts.Section,180); T.SectionTitle(f.placeListTitle,180)
  local function mover(x,texture,text,move)
    local b=ui.button(list,"",x,-8,26,function() if f.placeSelected and not A.Combat() then move(f.placeSelected); B:UpdatePlacePage() end end); b:SetSize(26,24)
    b.arrow=b:CreateTexture(nil,"OVERLAY"); b.arrow:SetPoint("CENTER"); T.Glyph(b.arrow,texture,12)
    ui.help(b,text,"When two rules want the same slot, the higher one wins."); return b
  end
  f.placeUp=mover(214,"up","Move up",function(id) B:MovePlaceRule(id) end)
  f.placeDown=mover(244,"down","Move down",function(id)
    -- Moving the next rule up is the same as moving this one down.
    for i,r in ipairs(B.db.placeRules) do if r.id==id and B.db.placeRules[i+1] then B:MovePlaceRule(B.db.placeRules[i+1].id); return end end
  end)
  f.placeEmpty=ui.label(list,"No rules yet. Pick a ready-made rule above, or drag an item from your bags onto this list.",24,-190,"GameFontDisableSmall",232); f.placeEmpty:SetJustifyH("CENTER")
  local scroll=CreateFrame("ScrollFrame",nil,list,"UIPanelScrollFrameTemplate"); T.SmoothWheel(scroll,ROW)
  scroll:SetPoint("TOPLEFT",10,-40); scroll:SetPoint("BOTTOMRIGHT",-30,USEFUL); f.placeScroll=scroll
  -- What you carry that fits, with its own heading, so it is clear when there is nothing to suggest.
  T.Rule(list,12,USEFUL-TALL,256)
  f.placeUsefulTitle=ui.label(list,"Useful here",16,USEFUL-TALL-10,T.fonts.Section,248); T.SectionTitle(f.placeUsefulTitle,248)
  f.placeUsefulNote=ui.label(list,"Items you carry for this place or target",16,USEFUL-TALL-32,"GameFontDisableSmall",248)
  f.placeUsefulNote:SetWordWrap(false)
  f.placeUseful=ui.selector(list,L("Useful here"),12,0,256,function()
    local items=B:PlacePresetChoices(true)
    for _,entry in ipairs(items) do
      local note=entry.reason or entry.hint and L(entry.hint) or entry.preset and nameOf(STATES,entry.preset.state) or ""
      if note~="" then entry.name=entry.name.." \194\183 "..note end
      entry.source=nil
    end
    if not items[1] then items[1]={key="",name=L("No unused suggestions match the items you carry here.")} end
    return items
  end,function(key)
    if key=="" then return end
    local added,why=B:AddPlacePreset(key,nil,true)
    if added then f.placeSelected=added.id
    else B.Print(why or L("That suggestion is no longer available.")) end
    B:UpdatePlacePage()
  end,true,{width=492,rows=9})
  f.placeUseful:ClearAllPoints(); f.placeUseful:SetPoint("BOTTOMLEFT",12,12)
  f.placeUseful.showTip=presetTip
  ui.help(f.placeUseful,"Useful here","See what you carry that fits your location or readable enemy target. Choose an item to open a rule you can edit.")
  local child=CreateFrame("Frame",nil,scroll); child:SetSize(240,1); scroll:SetScrollChild(child); f.placeChild=child; f.placeRows={}

  -- The selected rule, on the right.
  local panel=CreateFrame("Frame",nil,p); f.placePanel=panel; panel:SetPoint("TOPLEFT",300,TOP); panel:SetSize(404,TALL); ui.card(panel,0,0,404,TALL)
  -- Seen before the first rule: this page is extra, and the everyday pages are the simple way.
  f.placeBlank=ui.label(panel,"",52,-160,"GameFontDisableSmall",300); f.placeBlank:SetJustifyH("CENTER")
  f.placeBlank:SetText(L("This page is for fine-tuning. For everyday buffing, My buffs, Consumables and Weapons are all you need.").."\n\n"..L("When a rule can offer a consumable or weapon buff, it comes before your everyday reminder for that effect. Spells you keep up in My buffs stay there."))
  for _,side in ipairs({list,panel}) do side:EnableMouse(true); side:SetScript("OnReceiveDrag",drop); side:SetScript("OnMouseUp",drop) end
  local edit=CreateFrame("Frame",nil,panel); f.placeEditor=edit; edit:SetPoint("TOPLEFT",0,0); edit:SetSize(404,TALL)
  -- The same icon as in the list, so it is clear which rule these settings belong to.
  local look=CreateFrame("Frame",nil,edit); f.placeEditIcon=look; look:SetSize(26,26); look:SetPoint("TOPLEFT",14,-8); look:EnableMouse(true)
  look.icon=look:CreateTexture(nil,"ARTWORK"); look.icon:SetAllPoints(look)
  look:SetScript("OnEnter",function(s) local r=rule(); if r then local _,_,item,spell=B:PlaceRuleLook(r,(select(2,B:PlaceRuleItem(r)))); placeTip(s,item,spell,r.items) end end)
  look:SetScript("OnLeave",hideTip)
  -- Long names use a second line instead of being cut off.
  f.placeEditTitle=ui.label(edit,"",48,-5,"GameFontHighlight",158); f.placeEditTitle:SetHeight(32); f.placeEditTitle:SetJustifyV("MIDDLE")
  if f.placeEditTitle.SetMaxLines then f.placeEditTitle:SetMaxLines(2) end
  local function line(text,y,font)
    local fs=ui.label(edit,text,14,y-7,font or "GameFontDisableSmall",90); fs:SetWordWrap(false); return fs
  end
  -- Where you are now is only information, so it has its own line above the conditions.
  f.placeHere=ui.label(edit,"",14,-43,"GameFontDisableSmall",378); f.placeHere:SetHeight(26); f.placeHere:SetJustifyV("MIDDLE")
  if f.placeHere.SetMaxLines then f.placeHere:SetMaxLines(2) end
  -- Every place on its own line, each with its own remove button. Exceptions follow in the same list.
  T.Rule(edit,14,-73,376); f.placeIf=line("If",-73,"GameFontNormal"); line("I'm in any of",-97)
  local box=CreateFrame("Frame",nil,edit); f.placeBox=box; box:SetPoint("TOPLEFT",108,-75); box:SetSize(284,PLACES*PLACE_ROW)
  local names=CreateFrame("ScrollFrame",nil,box,"UIPanelScrollFrameTemplate"); f.placeNames=names; T.SmoothWheel(names,PLACE_ROW)
  names:SetPoint("TOPLEFT",0,0); names:SetPoint("BOTTOMRIGHT",0,0)
  local inner=CreateFrame("Frame",nil,names); inner:SetSize(284,1); names:SetScrollChild(inner); f.placeNamesChild=inner; f.placeNameRows={}
  f.placeWhere=ui.selector(edit,L("Add a place"),108,-166,140,function() return (placeChoices(rule())) end,function(key)
    local r=rule(); if r then B:TogglePlace(r,key); B:UpdatePlacePage() end
  end,true,{width=340,rows=10})
  f.placeWhere.sections={}
  f.placeUseHere=ui.button(edit,"Add my location",254,-166,138,function()
    local r,key=rule(),B:PlaceHereKey(); if not r or not key then return end
    for _,v in ipairs(r.places) do if v==key then return end end
    B:TogglePlace(r,key); B:UpdatePlacePage()
  end)
  ui.help(f.placeUseHere,"Add my location","Adds the place you are in right now to this rule.")
  line("But not in",-194)
  f.placeExcept=ui.selector(edit,"",108,-194,284,function() return (placeChoices(rule(),"except")) end,function(key)
    local r=rule(); if r then B:TogglePlaceExcept(r,key); B:UpdatePlacePage() end
  end,true,{width=340,rows=10})
  f.placeExcept.sections={}
  ui.help(f.placeExcept,"Except","Places where this rule never applies, even inside the places you chose. For example, everywhere except in a city or inn.")
  line("When",-222); line("Group",-250); T.Rule(edit,14,-281,376)
  f.placeThen=line("Then",-287,"GameFontNormal"); f.placeSlotTitle=line("Slot",-315)
  f.placeAfterRule=T.Rule(edit,14,-382,376); f.placeAfterTitle=line("Afterward",-388,"GameFontNormal")
  f.placeUseToo=ui.check(edit,"Also remind me to use it",108,-354,function(c) local r=rule(); if r then r.use=c:GetChecked()==true or nil; changed(r) end end)
  ui.help(f.placeUseToo,"Also remind me to use it","For gear with an effect you click, like boots with a speed boost. Once it is on, the reminder comes back whenever the effect is ready. BuffTap never uses it for you.")
  local function pick(field,list,text,x,y,w,help)
    local control=ui.selector(edit,"",x,y,w,type(list)=="function" and list or choices(list),function(key)
      local r=rule(); if not r then return end
      -- Afterward follows How until you choose something else for it.
      if field=="how" and r.after==AFTER_DEFAULT[r.how] then r.after=AFTER_DEFAULT[key] end
      r[field]=key; changed(r)
    end)
    control.getSelection=function() local r=rule(); return r and r[field] end
    ui.help(control,text,help); return control
  end
  f.placeState=pick("state",STATES,"When",108,-222,284,"Riding never counts flight paths.")
  f.placeGroup=pick("group",GROUPS,"Group",108,-250,284,"Limits the rule to when you are alone, grouped or in a raid.")
  f.placeSlot=ui.selector(edit,"",108,-315,284,function()
    local r=rule(); local out={}
    for _,slot in ipairs(r and r.slot and (r.slot>=13 and r.slot<=14 and {13,14} or r.slot>=11 and r.slot<=12 and {11,12} or {}) or {}) do out[#out+1]={key=slot,name=SLOT_NAMES[slot]} end
    return out
  end,function(slot) local r=rule(); if r then r.slot=slot; changed(r) end end)
  f.placeSlot.getSelection=function() local r=rule(); return r and r.slot end
  ui.help(f.placeSlot,"Slot","The slot this item goes into. The other slot is left alone.")
  f.placeHow=pick("how",function() local r=rule(); return r and r.kind and r.kind~="fishing" and USE_HOWS or HOWS end,"How",108,-287,284,"Click it in the window: it shows in the Situational window until you click it. Your BuffTap key never uses it. Automatic: changes gear for you out of combat. Remind only: it shows in the window, but clicking does nothing. Use my BuffTap reminder: joins your normal reminder and key.")
  f.placeWaitTitle=line("Wait",-315)
  f.placeWait=pick("wait",WAITS,"Wait",108,-315,284,"How long after your last cast before this rule acts.")
  f.placeKeep=ui.button(edit,"Keep these weapons",108,-346,284,function() B:KeepTheseHands(); B:UpdatePlacePage() end)
  ui.help(f.placeKeep,"Keep these weapons","BuffTap stops waiting for the weapon it remembered. What you are holding now becomes your usual set.")
  f.placeAfter=pick("after",AFTERS,"Afterward",108,-388,284,"What happens to the slot when the rule no longer applies. BuffTap remembers the item you wore before, even after logging out.")
  f.placeCopy=ui.button(edit,"Copy",212,-8,60,function()
    local r=rule(); if not r then return end
    local copy,why=B:CopyPlaceRule(r.id); if copy then f.placeSelected=copy.id elseif why then B.Print(why) end; B:UpdatePlacePage()
  end)
  ui.help(f.placeCopy,"Copy","Adds the same item again with its own settings, for example while swimming and also on foot in one zone.")
  f.placeRemove=T.Confirm(ui.button(edit,"Remove rule",278,-8,114,function()
    local r=rule(); if r then B:RemovePlaceRule(r.id); f.placeSelected=nil; B:UpdatePlacePage() end
  end),rule); T.Variant(f.placeRemove,"danger")
  f.placeNote=ui.label(edit,"",14,-420,"GameFontDisableSmall",376); f.placeNote:SetHeight(28); f.placeNote:SetJustifyV("TOP")

  -- While you hold an item, both halves become one place to drop it, on top of every control.
  local target=CreateFrame("Frame",nil,p); f.placeTarget=target; target:SetPoint("TOPLEFT",12,TOP); target:SetSize(692,TALL); target:EnableMouse(true); target:Hide()
  target.optionsDecoration=true
  local shade=target:CreateTexture(nil,"BACKGROUND"); shade:SetAllPoints(target); shade:SetColorTexture(.03,.04,.05,.82)
  target.text=target:CreateFontString(nil,"OVERLAY","GameFontNormal"); target.text:SetPoint("CENTER"); target.text:SetText(L("Drop the item here to make a rule"))
  target:SetScript("OnReceiveDrag",drop); target:SetScript("OnMouseUp",drop)
  local function holding() local kind; if GetCursorInfo then kind=GetCursorInfo() end return kind=="item" and not A.Combat() end
  function f.placeShowTarget()
    local on=holding()
    if on~=target:IsShown() then if on and target.SetFrameLevel then target:SetFrameLevel(p:GetFrameLevel()+60) end; target:SetShown(on) end
  end
  local wait=0
  list:HookScript("OnShow",f.placeShowTarget); list:HookScript("OnHide",function() target:Hide() end)
  -- A new target or a looted item can change the suggestions, so they are counted again now and then.
  local count=0
  list:SetScript("OnUpdate",function(_,dt)
    wait=wait+dt; count=count+dt
    if wait>=.1 then wait=0; f.placeShowTarget() end
    if count>=2 then count=0; B:UpdatePlaceUseful() end
  end)

  -- The window on the left, sound and chat on the right, in line with the two panels above.
  ui.card(p,12,-698,280,99); ui.card(p,300,-698,404,99)
  f.placeWindow=ui.check(p,"Show the Situational window",24,-705,function(c)
    if A.Combat() then c:SetChecked(B.db.placeWindow==true); return end
    B:SetPlaceWindowShown(c:GetChecked()==true); B:UpdatePlacePage()
  end)
  ui.help(f.placeWindow,"Show the Situational window",L("A small list of what you can do right now. Click a row, or let your BuffTap key take the marked one. It hides in combat. Type /bt here to open or close it."))
  f.placeWindowAuto=ui.check(p,"Only when something is ready",24,-735,function(c)
    if A.Combat() then c:SetChecked(B.db.placeWindowAuto~=false); return end
    B.db.placeWindowAuto=c:GetChecked()==true; B:UpdatePlaceWindow()
  end)
  ui.help(f.placeWindowAuto,"Only when something is ready","The Situational window stays hidden until one of your rules has something for you to do. Untick this to keep it on screen.")
  -- Takes the place of the checkbox above while the window is off.
  f.placeWindowOff=ui.label(p,"While this is off, rules that wait for your click have nowhere to show.",24,-735,"GameFontHighlightSmall",250)
  f.placeWindowOff:SetTextColor(1,.75,.35)
  f.placeWindowReset=ui.button(p,"Reset position",155,-764,125,function()
    if A.Combat() then return end
    B:ResetReminderPosition("place")
  end)
  ui.help(f.placeWindowReset,"Reset position","Moves the Situational window back to where it started.")
  f.placeChat=ui.check(p,"Tell me about automatic changes",314,-705,function(c) B.db.placeChat=c:GetChecked()==true end)
  ui.help(f.placeChat,"Tell me about automatic changes","One private chat line when BuffTap changes or restores an item for you.")
  f.placeMove=ui.button(p,"Move reminders",24,-764,125,function() B:MoveAllFrames("place") end)
  f.placeMove:SetEnabled(true)
  f.placeSoundOn=ui.check(p,"Play a sound",314,-735,function(c) B:SetAlertCategoryEnabled("place",c:GetChecked()==true) end)
  ui.help(f.placeSoundOn,"Play a sound","One sound when a situational reminder appears. If several are waiting, the rest stay silent.")
  f.placeSoundButton=ui.selector(p,"",314,-764,254,function() return B:SoundChoices() end,function(key) B.db.placeSound=key; B:UpdatePlacePage() end,true)
  f.placeSoundButton.getSelection=function() return B.db.placeSound end
  f.placeSoundPreview=ui.button(p,"Preview",576,-764,116,function() if not B:PlayAlert("place",true) then B.Print(L("Sound preview unavailable.")) end end)
end

local function placeRow(self,index)
  local f=self.options; local row=f.placeRows[index]
  if row then return row end
  row=CreateFrame("Button",nil,f.placeChild,"BackdropTemplate"); f.placeRows[index]=row
  row:SetSize(240,ROW-4); row:SetPoint("TOPLEFT",0,-(index-1)*ROW); row.navStyle="list"
  row:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
  row:SetScript("OnClick",function(s) if f.placeDrop() then return end; f.placeSelected=s.ruleID; B:UpdatePlacePage() end)
  row:SetScript("OnReceiveDrag",function() f.placeDrop() end)
  row:HookScript("OnEnter",function(s) local rule=B:PlaceRule(s.ruleID); if rule then local _,_,item,spell=B:PlaceRuleLook(rule,(select(2,B:PlaceRuleItem(rule)))); placeTip(s,item,spell,rule.items)
    if GameTooltip and not A.Combat() then GameTooltip:AddLine(B:PlaceSummary(rule),.8,.82,.86,true); if (row.status:GetText() or "")~="" then GameTooltip:AddLine(row.status:GetText(),row.status:GetTextColor()) end; GameTooltip:Show() end
  end end)
  row:HookScript("OnLeave",hideTip)
  local ui=self.refinedUI
  row.check=ui.check(row,"",4,-8,function(c)
    local rule=B:PlaceRule(row.ruleID); if rule then rule.enabled=c:GetChecked()==true; B:PlaceRulesChanged(rule.id,rule.enabled); B:UpdatePlacePage() end
  end)
  row.icon=row:CreateTexture(nil,"ARTWORK"); row.icon:SetSize(26,26); row.icon:SetPoint("LEFT",38,0)
  row.name=ui.label(row,"",72,-6,"GameFontHighlightSmall",164); row.name:SetWordWrap(false)
  row.status=ui.label(row,"",72,-22,"GameFontHighlightSmall",164); row.status:SetWordWrap(false)
  return row
end
-- One chosen place or exception, with a button that removes it.
local function nameRow(self,index)
  local f=self.options; local row=f.placeNameRows[index]
  if row then return row end
  local ui=self.refinedUI
  row=CreateFrame("Frame",nil,f.placeNamesChild); f.placeNameRows[index]=row; row:SetSize(284,PLACE_ROW); row:SetPoint("TOPLEFT",0,-(index-1)*PLACE_ROW)
  local back=row:CreateTexture(nil,"BACKGROUND"); back:SetPoint("TOPLEFT",0,-1); back:SetPoint("BOTTOMRIGHT",0,1); back:SetColorTexture(1,1,1,.045)
  row.text=ui.label(row,"",8,-5,"GameFontHighlightSmall",226); row.text:SetWordWrap(false)
  row.remove=ui.button(row,"",0,0,20,function()
    local r=f.placeSelected and B:PlaceRule(f.placeSelected); if not r or not row.key or A.Combat() then return end
    if row.except then B:TogglePlaceExcept(r,row.key) else B:TogglePlace(r,row.key) end
    B:UpdatePlacePage()
  end); row.remove:SetSize(20,18); row.remove:ClearAllPoints(); row.remove:SetPoint("RIGHT",-2,0)
  row.remove.glyph=row.remove:CreateTexture(nil,"OVERLAY"); row.remove.glyph:SetPoint("CENTER"); T.Glyph(row.remove.glyph,"close",10)
  return row
end
local function showNames(self,rule)
  local f=self.options; local n=0
  local function add(key,except)
    n=n+1; local row=nameRow(self,n); row.key=key; row.except=except
    row.text:SetText(except and L("Except: %s",self:PlaceName(key)) or self:PlaceName(key)); row.text:SetTextColor(unpack(except and T.muted or {.92,.93,.95}))
    row.remove:Show(); row:Show()
  end
  for _,key in ipairs(rule.places) do add(key) end
  for _,key in ipairs(rule.except or {}) do add(key,true) end
  if n==0 then n=1; local row=nameRow(self,1); row.key=nil; row.text:SetText(L("No place chosen yet")); row.text:SetTextColor(.96,.74,.38); row.remove:Hide(); row:Show() end
  for i=n+1,#f.placeNameRows do f.placeNameRows[i]:Hide() end
  local scrolls=n>PLACES; local width=scrolls and 260 or 284
  f.placeNames:ClearAllPoints(); f.placeNames:SetPoint("TOPLEFT",0,0); f.placeNames:SetPoint("BOTTOMRIGHT",scrolls and -24 or 0,0)
  if f.placeNames.ScrollBar then f.placeNames.ScrollBar:SetShown(scrolls) end
  f.placeNamesChild:SetSize(width,n*PLACE_ROW)
  for i=1,n do f.placeNameRows[i]:SetWidth(width); f.placeNameRows[i].text:SetWidth(width-34) end
  if f.placeNames.UpdateScrollChildRect then f.placeNames:UpdateScrollChildRect() end
  if f.placeNamesFor~=rule.id or not scrolls then f.placeNames:SetVerticalScroll(0) end
  f.placeNamesFor=rule.id
end
-- Green: doing its job now. Amber: something needs your attention. Gray: nothing to do.
local GREEN,AMBER={due=true,usable=true,worn=true,active=true,soon=true},{missing=true,noplace=true,noweapons=true,hands=true,yours=true,paused=true,unusable=true,unknown=true}

function B:UpdatePlaceUseful()
  local f=self.options
  if not f or not f.placeUseful or A.Combat() or f.activeTab~=16 then return end
  local count=#self:PlacePresetChoices(true)
  f.placeUseful:SetText(count>0 and L("Suggestions: %d",count) or L("Nothing extra fits right now"))
  f.placeUseful:SetEnabled(count>0)
end
-- live=true refreshes only what changes as you move around, so open menus stay open.
function B:UpdatePlacePage(live)
  local f=self.options; if not f or not f.placeEnable or A.Combat() or f.activeTab~=16 then return end
  local db=self.db
  f.placeEnable:SetChecked(db.placeEnabled==true); f.placeWindow:SetChecked(db.placeWindow==true); f.placeWindowAuto:SetChecked(db.placeWindowAuto~=false); f.placeWindowAuto:SetShown(db.placeWindow==true); f.placeWindowOff:SetShown(db.placeWindow~=true); f.placeChat:SetChecked(db.placeChat~=false)
  f.placeSoundOn:SetChecked(db.placeSoundEnabled==true)
  if live~=true then for _,choice in ipairs(self:SoundChoices()) do if choice.key==db.placeSound then f.placeSoundButton:SetText(L(choice.name)) end end end
  local ctx=self:PlaceContext()
  if ctx then
    local names={}
    for _,biome in ipairs(self.PlaceBiomes) do if ctx.biomes[biome.key] then names[#names+1]=L(biome.name) end end
    f.placeHere:SetText(L("You are in %s",ctx.sub and ctx.sub~=ctx.zone and ctx.zone.." ("..ctx.sub..")" or ctx.zone)..(names[1] and " \194\183 "..table.concat(names,", ") or ""))
  else f.placeHere:SetText(L("Your location can't be read right now.")) end
  f.placeRestore:SetEnabled(next(self:PlaceGearMemory())~=nil or self:PlaceHandsRestorable())
  self:UpdatePlaceUseful()
  local rules=db.placeRules
  if f.placeSelected and not self:PlaceRule(f.placeSelected) then f.placeSelected=nil end
  if not f.placeSelected and rules[1] then f.placeSelected=rules[1].id end
  f.placeEmpty:SetShown(#rules==0); f.placeBlank:SetShown(#rules==0); f.placeScroll:SetShown(#rules>0)
  local scrolls=#rules*ROW>TALL-40-USEFUL; local width=scrolls and 240 or 262
  f.placeScroll:ClearAllPoints(); f.placeScroll:SetPoint("TOPLEFT",10,-40); f.placeScroll:SetPoint("BOTTOMRIGHT",scrolls and -30 or -8,USEFUL+4); f.placeChild:SetWidth(width)
  if f.placeScroll.ScrollBar then f.placeScroll.ScrollBar:SetShown(scrolls) end
  for i,rule in ipairs(rules) do
    local row=placeRow(self,i); row.ruleID=rule.id
    local _,item=self:PlaceRuleItem(rule); local name,icon=self:PlaceRuleLook(rule,item)
    row.check:SetChecked(rule.enabled); row.icon:SetTexture(icon); row.name:SetText(name);
    local status=rule.enabled and db.placeEnabled and self.placeStatus and self.placeStatus[rule.id]
    row.status:SetText(self:PlaceStatusText(rule,status))
    if rule.enabled and db.placeEnabled and not status then row.status:SetText(L("Not needed right now")) elseif not rule.enabled then row.status:SetText(L("Off")) end
    if GREEN[status] then row.status:SetTextColor(.56,.88,.72) elseif AMBER[status] then row.status:SetTextColor(.96,.74,.38) else row.status:SetTextColor(unpack(T.muted)) end
    local shade=rule.enabled and 1 or .5; row.icon:SetAlpha(shade); row.name:SetAlpha(shade);
    row:SetWidth(width); row.name:SetWidth(width-78); row.status:SetWidth(width-78); T.Navigation(row,rule.id==f.placeSelected); row:Show()
  end
  for i=#rules+1,#f.placeRows do f.placeRows[i]:Hide() end
  f.placeChild:SetHeight(math.max(1,#rules*ROW))
  -- An off-hand still to come adds a button to the fishing rule.
  local open=f.placeSelected and self:PlaceRule(f.placeSelected)
  if f.placeRemove.checkConfirmation then f.placeRemove.checkConfirmation() end
  local keep=open and open.kind=="fishing" and self:PlaceHandsPending() or false
  if live==true and (f.placeKeepShown or false)==keep then return end
  f.placeKeepShown=keep
  local at; for i,r in ipairs(rules) do if r.id==f.placeSelected then at=i end end
  f.placeUp:SetShown(#rules>1); f.placeDown:SetShown(#rules>1); f.placeUp:SetEnabled(at~=nil and at>1); f.placeDown:SetEnabled(at~=nil and at<#rules)
  if f.placeScroll.UpdateScrollChildRect then f.placeScroll:UpdateScrollChildRect() end
  f.placePreset:SetText(L("Choose a rule to add")); f.placeWhere:SetText(L("Add a place"))
  local rule=f.placeSelected and self:PlaceRule(f.placeSelected)
  f.placeEditor:SetShown(rule~=nil)
  if not rule then return end
  local _,item=self:PlaceRuleItem(rule); local title,art=self:PlaceRuleLook(rule,item); f.placeEditTitle:SetText(title); f.placeEditIcon.icon:SetTexture(art)
  local clickable=not rule.kind and self:PlaceGearSpell(item)~=nil
  f.placeUseToo:SetShown(clickable or rule.use==true); f.placeUseToo:SetChecked(rule.use==true)
  showNames(self,rule)
  -- The exceptions themselves are listed above, so this always says what choosing one does.
  f.placeExcept:SetText(L("Add an exception"))
  f.placeState:SetText(nameOf(STATES,rule.state)); f.placeGroup:SetText(nameOf(GROUPS,rule.group))
  f.placeHow:SetText(nameOf(HOWS,rule.how)); f.placeAfter:SetText(rule.kind and L("Nothing to put back") or rule.how=="remind" and L("You change it yourself") or nameOf(AFTERS,rule.after))
  f.placeAfter:SetEnabled(not rule.kind and rule.how~="remind")
  local paired=SLOT_NAMES[rule.slot]
  f.placeSlot:SetText(paired and L(paired) or rule.kind and L(rule.slot==16 and "Main hand" or "No slot needed") or L("Its usual slot")); f.placeSlot:SetEnabled(paired~=nil); f.placeSlot:SetShown(paired~=nil)
  -- Potions and class buffs leave nothing to put back, so that part is not shown for them.
  local back=not rule.kind and rule.how~="remind"
  f.placeAfter:SetShown(back); f.placeAfterTitle:SetShown(back); f.placeAfterRule:SetShown(back); f.placeSlotTitle:SetShown(paired~=nil)
  -- Parts that don't apply leave no gap.
  local y=-316
  local function move(control,x,at) control:ClearAllPoints(); control:SetPoint("TOPLEFT",x,at) end
  local timed=rule.kind=="fishing"
  f.placeWaitTitle:SetShown(timed); f.placeWait:SetShown(timed); if timed then f.placeWait:SetText(nameOf(WAITS,rule.wait)) end
  if paired or timed then y=y-30 end
  f.placeKeep:SetShown(keep); if keep then move(f.placeKeep,108,y); y=y-30 end
  if f.placeUseToo:IsShown() then move(f.placeUseToo,108,y); y=y-28 end
  if back then move(f.placeAfterRule,14,y-1); move(f.placeAfterTitle,14,y-15); move(f.placeAfter,108,y-8); y=y-34 end
  move(f.placeNote,14,y-2)
  local note=""
  if not rule.places[1] then note=L("Choose at least one place above, or this rule does nothing.")
  elseif timed then note=L("Counts from your last cast. Mounting up, leaving the zone or finishing a fight skips the wait. Restores the main hand first, then the saved off-hand.")
  elseif rule.how=="queue" and not (rule.kind=="spell" and self:PlaceSpell(rule.spell) and select(2,self:PlaceSpell(rule.spell)).buff and self:Enabled((self:PlaceSpell(rule.spell)))) then note=L("Appears on your normal BuffTap reminder, so your usual key or wheel uses it.")
  elseif rule.kind=="spell" then
    local def,entry=self:PlaceSpell(rule.spell)
    note=entry.buff and def.class==A.Class("player") and self:Enabled(def) and L("My buffs already reminds you about this, so this rule stays quiet.")
      or L("Shown until the buff is on you. BuffTap never casts it for you.")..(entry.brief and " "..L("It lasts only %d seconds, so the reminder returns often.",entry.brief) or "")
  elseif rule.kind=="use" then note=L("Shown until you use it or its buff is active. BuffTap never uses it for you.")
  elseif rule.how=="auto" and rule.state=="riding" and self:PlaceRidingAddon() then note=L("Paused: %s handles riding gear",self:PlaceRidingAddon())
  elseif rule.how=="auto" and (rule.state=="riding" or rule.state=="swimming" or rule.state=="underwater") then note=L("If a fight starts first, this item stays on until combat ends.")
  elseif rule.how=="auto" then note=L("Changes about 10 seconds after you arrive or leave, and never in combat.") end
  f.placeNote:SetText(note)
  -- A buff may have been switched on or off in My buffs since the last look.
  self:QueuePlaces(.1)
end
