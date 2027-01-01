from test_bufftap import test,tests

setup="""
GetNumSubgroupMembers=function() return 0 end
local oldExists=UnitExists
UnitExists=function(u) return u:match('^nameplate%d+$')~=nil or oldExists(u) end
local oldClass=UnitClass
UnitClass=function(u) if u:match('^nameplate%d+$') then return 'Warrior','WARRIOR' end return oldClass(u) end
local oldName=UnitName
UnitName=function(u) return u:match('^nameplate%d+$') and ('Ally '..u) or oldName(u) end
platesEnabled=true
C_CVar={GetCVarBool=function(name) if name=="nameplateShowFriendlyPlayers" then return platesEnabled end end}
C_NamePlate={GetNamePlates=function() return {{GetUnit=function() return 'nameplate1' end}} end}
-- Model the game starting a real 1.5s cooldown on successful Nearby casts.
-- Production code must not invent that timing when the API reports none.
local nearbyGCD; local oldNearbyCD=C_Spell.GetSpellCooldown
C_Spell.GetSpellCooldown=function(id)
  if nearbyGCD and id==nearbyGCD.id and now<nearbyGCD.start+1.5 then
    return {startTime=nearbyGCD.start,duration=1.5,isEnabled=true,isActive=true}
  end
  return oldNearbyCD(id)
end
local originalNearbyEvent=BuffTap.nearbyEvents.scripts.OnEvent
BuffTap.nearbyEvents:SetScript('OnEvent',function(frame,event,unit,message,id)
  local attempt=BuffTap.nearbyCastAttempt
  if event=='UNIT_SPELLCAST_SUCCEEDED' and unit=='player' and attempt and attempt.id==id then
    nearbyGCD={id=id,start=attempt.at}
  end
  return originalNearbyEvent(frame,event,unit,message,id)
end)
aura('player',5232,'Mark of the Wild'); aura('player',467,'Thorns')
BuffTap.db.nearbyEnabled=true; refresh()
"""
for mode in ('cards','icons'):
    test('Nearby cannot inherit a delayed buff chime '+mode,setup+"""
local B=BuffTap
B:SetReminderStyle('"""+mode+"""')
B.db.sound=true; B.db.soundInterval=5; B.lastSound=GetTime()
local heard=0
B.PlayAlert=function(_,kind) if kind=='reminder' then heard=heard+1; return true end end
auras.player={}; refresh(); advance(.7)
assert(B.action.target=='player' and B.pendingBuffChime)
aura('player',5232,'Mark of the Wild'); aura('player',467,'Thorns'); refresh()
assert(B.action.nearby and not B.pendingBuffChime)
advance(8); refresh(); assert(heard==0)
""")
test('Nearby is default off and adds no idle timer',"assert(BuffTap.db.nearbyEnabled==false and not BuffTap.nearbyRegistered); assert(not BuffTap.timerHandles or not BuffTap.timerHandles['nearby-range'])")
test('Friendly nameplates are mandatory without changing CVar',setup+"platesEnabled=false; refresh(); assert(not BuffTap.action and #BuffTap:NearbyCandidates()==0); assert(BuffTap.nearbyFrame.status.text:find('Shift+V',1,true))")
test('Unreadable nameplate setting cannot arm nearby casts',setup+"C_CVar.GetCVarBool=function() return {secret=true} end; refresh(); assert(not BuffTap.action)")
test('Enabling seeds existing plates using Blizzard GetUnit',setup+"assert(BuffTap.nearbyUnits.nameplate1 and BuffTap.action.nearby and BuffTap.action.target=='nameplate1')")
test('Nearby keeps nameplate help out of the active list',setup+"assert(BuffTap.nearbyFrame and BuffTap.nearbyFrame.rows[1].shown and not BuffTap.nearbyFrame.status.shown)")
test('Automatic nearby comes after personal buffs',setup+"auras.player={}; refresh(); assert(BuffTap.action.target=='player' and not BuffTap.action.nearby); assert(BuffTap.nearbyFrame.rows[1].entry)")
test('Nearby respects target family toggles',setup+"BuffTap.db.targetBuffs.motw=false; refresh(); assert(BuffTap.action.key=='thorns')")
test('Include in Nearby removes a family without changing explicit targets or personal settings',setup+"""
local B=BuffTap; local motw=B:FindBuff('motw')
local row=B.nearbyFrame.rows[1]; assert(row.action.key=='motw')
B:SetNearbyBuffAllowed(motw,false)
row.scripts.PreClick(row,'LeftButton',true); assert(not row.attrs.type1,'old prepared row must be blocked')
refresh(); assert(B.action.nearby and B.action.key=='thorns')
assert(B:TargetBuffEnabled(motw) and B:Enabled(motw) and not B:NearbyBuffAllowed(B:FindBuff('gotw')))
B.db.friendlyTarget=true; refresh(); assert(B.action.quickTarget and B.action.nearbyTarget and B.action.key=='motw')
B:SetNearbyBuffAllowed(motw,true); assert(B.db.nearbyBuffs.motw==true)
""")
test('Nearby offers a spell that is off for Target',setup+"""
local B=BuffTap; local motw=B:FindBuff('motw'); B:SetNearbyBuffAllowed(motw,true); B.db.targetBuffs.motw=false
B:SetNearbyBuffAllowed(B:FindBuff('thorns'),false); refresh()
assert(B.action and B.action.nearby and B.action.key=='motw','offered nearby')
local row=B.nearbyFrame.rows[1]; row.scripts.PreClick(row,'LeftButton',true); assert(row.attrs.type1=='macro' and row.attrs.macrotext:find('Mark of the Wild',1,true),'row click casts')
B.db.friendlyTarget=true; refresh(); assert(B.action.quickTarget and B.action.nearbyTarget and B.action.key=='thorns','target stays off')
""")
test('Clicking Target never moves the Nearby choice, either way',setup+"""
local B=BuffTap; B:Options(); local function find(key) for _,r in ipairs(B.options.targetRows) do if r.shown and r.def.key==key then return r end end end
local function click(box,on) box:SetChecked(on); box.scripts.OnClick(box) end
local r=find('motw'); assert(r.enable:GetChecked() and r.nearby:GetChecked()); click(r.enable,false)
r=find('motw'); assert(not r.enable:GetChecked() and r.nearby:GetChecked() and B.db.nearbyBuffs.motw==true)
refresh(); assert(B.action.nearby and B.action.key=='motw')
click(r.nearby,false); click(find('motw').enable,true); r=find('motw'); assert(r.enable:GetChecked() and not r.nearby:GetChecked())
B.db.nearbyBuffs={}; B.db.targetBuffs={motw=false}; click(find('motw').enable,true)
assert(B.db.nearbyBuffs.motw=='off' and not B:NearbyBuffOffered(B:FindBuff('motw')) and B:NearbyBuffAllowed(B:FindBuff('motw')),'group members still follow Groups')
B:InitDB(); assert(B.db.nearbyBuffs.motw=='off')
B:SetTargetBuffEnabled(B:FindBuff('gotw'),false); assert(B.db.targetBuffs.motw==false and B.db.targetBuffs.gotw==nil,'group version changes the family')
""")
test('Searching for Include in Nearby lands on the spell list, or the button for class-aware Paladins',"""
local B=BuffTap; local function anchor() B:Options(); B.options.selectTab(3); B:Options(); for _,e in ipairs(B:SettingsDestinations()) do if e.id=='target.nearby' then return B:SettingsDestinationAnchor(e) end end end
assert(anchor()==B.options.targetHeaders); assert(not B.options.targetNearbyOptions:IsShown())
""")
test('A class-aware Paladin keeps Nearby and Target blessings apart',setup+"""
local B=BuffTap; playerClass='PALADIN'; local class=UnitClass; UnitClass=function(u) if u=='target' then return 'Warrior','WARRIOR' end return class(u) end
spells={}; book={}; spell(19740,'Blessing of Might',1); spell(20217,'Blessing of Kings',1)
B.db.targetClassBlessings=true; B.db.targetBlessingClasses={WARRIOR='bom'}; B.db.targetBlessingFallback=false
refresh(); assert(B:NearbyCandidates()[1].actions[1].key=='bom')
B:SetNearbyBuffAllowed(B:FindBuff('bom'),false); refresh(); assert(#B:NearbyCandidates()==0,'a picked blessing left out of Nearby stays out')
B.db.friendlyTarget=true; refresh(); assert(B.action.key=='bok' and B.action.target=='player','self stays on the main key')
local picked=B:NearbyBindingRow().action; assert(picked.key=='bom' and picked.nearbyTarget and B:ValidateNearby(picked))
B.db.friendlyTarget=false; B.db.targetClassBlessings=false; B.db.targetBuffs={bom=false,bok=false}; B.db.nearbyBuffs={bom=true,bok=false}
refresh(); assert(B:NearbyCandidates()[1].actions[1].key=='bom','Nearby alone is enough')
""")
test('Include in Nearby persists and the visible Target checkbox changes it',setup+"""
local B=BuffTap; B:Options()
local row; for _,r in ipairs(B.options.targetRows) do if r.def.key=='motw' then row=r; break end end
assert(row and row.nearby:GetChecked()); row.nearby:SetChecked(false); row.nearby.scripts.OnClick(row.nearby)
assert(B.db.nearbyBuffs.motw==false and B:TargetBuffEnabled(row.def))
assert(B:CreateSettingsProfile('Nearby filter copy',true)); assert(B.db.nearbyBuffs.motw==false)
B.db.nearbyBuffs.invalid='no'; B:InitDB(); assert(B.db.nearbyBuffs.invalid==nil and B.db.nearbyBuffs.motw==false)
""")
test('Nearby respects spell rank and low target level',setup+"spell(9885,'Mark of the Wild',60); aura('player',9885,'Mark of the Wild'); refresh(); assert(BuffTap.action.nearby and BuffTap.action.id==5232)")
test('PvP protection applies to nearby players',setup+"UnitIsPVP=function(u) return u=='nameplate1' end; refresh(); assert(not BuffTap.action and BuffTap.pvpBlocked)")
test('Hostile players never become nearby candidates',setup+"UnitCanAssist=function(_,u) return u~='nameplate1' end; refresh(); assert(not BuffTap.action)")
test('Nonplayers cannot become nearby candidates',setup+"UnitGUID=function(u) return 'Creature-'..u end; refresh(); assert(not BuffTap.action)")
test('Unreadable aura scan does not mean missing buffs',setup+"C_UnitAuras.GetAuraDataByIndex=function(u,i) if u=='nameplate1' then error('restricted') end return (auras[u] or {})[i] end; refresh(); assert(not BuffTap.action)")
test('Applying all buffs removes recipient',setup+"aura('nameplate1',5232,'Mark of the Wild'); aura('nameplate1',467,'Thorns'); refresh(); assert(not BuffTap.action and #BuffTap:NearbyCandidates()==0)")
test('Each row displays actual missing buff icons',setup+"local row=BuffTap.nearbyFrame.rows[1]; assert(row.icons[1].shown and row.icons[2].shown and not row.icons[3].shown)")
test('Normal binding refuses recycled nameplate identity',setup+"local old=UnitGUID; UnitGUID=function(u) return u=='nameplate1' and 'Player-New' or old(u) end; BuffTap.button.scripts.PreClick(nil,'LeftButton',true); assert(not BuffTap.action)")
test('Row click refuses recycled nameplate identity',setup+"local row=BuffTap.nearbyFrame.rows[1]; local old=UnitGUID; UnitGUID=function(u) return u=='nameplate1' and 'Player-New' or old(u) end; row.scripts.PreClick(row,'LeftButton',true); assert(not row.attrs.type1)")
test('Row click refuses buff applied since display',setup+"local row=BuffTap.nearbyFrame.rows[1]; aura('nameplate1',5232,'Mark of the Wild'); row.scripts.PreClick(row,'LeftButton',true); assert(not row.attrs.type1)")
test('Row click rechecks PvP flag',setup+"local row=BuffTap.nearbyFrame.rows[1]; UnitIsPVP=function(u) return u=='nameplate1' end; row.scripts.PreClick(row,'LeftButton',true); assert(not row.attrs.type1)")
test('Row click arms one-click target cast restore macro',setup+"local row=BuffTap.nearbyFrame.rows[1]; row.scripts.PreClick(row,'LeftButton',true); assert(row.attrs.type1=='macro' and row.attrs.unit==nil and row.attrs.spell==nil); assert(row.attrs.macrotext=='/cleartarget\\n/targetexact Ally nameplate1\\n/cast [help,nodead] Mark of the Wild(Rank 2)\\n/targetlasttarget')")
test('Removing plate invalidates row and normal binding',setup+"BuffTap.nearbyEvents.scripts.OnEvent(nil,'NAME_PLATE_UNIT_REMOVED','nameplate1'); advance(.2); assert(not BuffTap.action and not BuffTap.nearbyUnits.nameplate1)")
test('Unit aura events refresh watched nearby players',setup+"aura('nameplate1',5232,'Mark of the Wild'); BuffTap.events.scripts.OnEvent(nil,'UNIT_AURA','nameplate1'); advance(.2); assert(BuffTap.action.key=='thorns')")
test('Duplicate GUIDs yield one recipient',setup+"local old=UnitGUID; UnitGUID=function(u) return u=='nameplate2' and old('nameplate1') or old(u) end; BuffTap:TrackNearby('nameplate2'); refresh(); assert(#BuffTap:NearbyCandidates()==1)")
test('Actual party members stay under group settings',setup+"UnitInParty=function(u) return u=='nameplate1' end; refresh(); assert(not BuffTap.action)")
test('Explicit target gets only one Nearby entry',setup+"BuffTap.db.friendlyTarget=true; UnitIsUnit=function(a,b) return a==b or a=='nameplate1' and b=='target' end; refresh(); assert(#BuffTap:NearbyCandidates()==1 and BuffTap.action.nearbyTarget)")
test('Scrolling supports more than five stable rows',setup+"for i=2,12 do BuffTap:TrackNearby('nameplate'..i) end; refresh(); assert(#BuffTap:NearbyCandidates()==12 and #BuffTap.nearbyFrame.rows==40 and not BuffTap.nearbyFrame.rows[6].shown); local f=BuffTap.nearbyFrame; f.scroll:SetValue(1); assert(BuffTap.nearbyOffset==1 and f.rows[1].entry.unit=='nameplate2'); assert(f.count.text=='12/12' and f.scroll.shown)")
test('Nearby tracking stays bounded',setup+"for i=2,100 do BuffTap:TrackNearby('nameplate'..i) end; local n=0; for _ in pairs(BuffTap.nearbyUnits) do n=n+1 end; assert(n==40)")
test('Feature off clears scanning and action',setup+"BuffTap.db.nearbyEnabled=false; refresh(); assert(not next(BuffTap.nearbyUnits) and not BuffTap.action)")
test('Closing nearby window disables experiment',setup+"BuffTap.db.nearbyEnabled=false; refresh(); assert(not BuffTap.nearbyFrame.shown)")
test('Combat never updates protected nearby rows',setup+"combat=true; BuffTap.nearbyEvents.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED'); BuffTap.events.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED'); BuffTap:Refresh(); BuffTap:UpdateNearbyWindow(); assert(not BuffTap.action)")
test('Range change updates nearby list without aura event',setup+"local old=C_Spell.IsSpellInRange; C_Spell.IsSpellInRange=function(_,u) return u~='nameplate1' end; advance(1.3); assert(not BuffTap.action)")
test('Disabled feature ignores nameplate traffic',"local n=BuffTap.stats and BuffTap.stats.refreshes; BuffTap.nearbyEvents.scripts.OnEvent(nil,'NAME_PLATE_UNIT_ADDED','nameplate1'); assert(not next(BuffTap.nearbyUnits))")
test('Nearby preference follows shared profiles',setup+"assert(BuffTap:CreateSettingsProfile('Nearby copy',true)); assert(BuffTap.db.nearbyEnabled); assert(BuffTap:CreateSettingsProfile('Default',false)); assert(not BuffTap.db.nearbyEnabled)")
test('Buffs are not offered when reminder is paused',setup+"mounted=true; refresh(); assert(not BuffTap.action and #BuffTap:NearbyCandidates()==0)")
paladin=setup+"""
playerClass='PALADIN'; spells={}; book={}
spell(20217,'Blessing of Kings'); spell(19742,'Blessing of Wisdom')
BuffTap.db.targetClassBlessings=true; BuffTap.db.targetBlessingClasses.WARRIOR='priority'
BuffTap.db.targetBlessingPriorities.WARRIOR={'bok','bow'}; BuffTap.db.targetBlessingFallback=true
BuffTap.db.buffs.bok=true; BuffTap.db.buffs.bow=true
local oldExists=UnitExists; UnitExists=function(u) return u=='other' or oldExists(u) end
refresh()
"""
test('Paladin nearby preferences choose class priority',paladin+"assert(BuffTap:NearbyCandidates()[1].actions[1].key=='bok')")
test('Other caster Kings permits nearby Wisdom',paladin+"aura('nameplate1',20217,'Blessing of Kings'); auras.nameplate1[1].sourceUnit='other'; refresh(); assert(BuffTap:NearbyCandidates()[1].actions[1].key=='bow')")
test('Own nearby blessing cannot be replaced',paladin+"aura('nameplate1',19742,'Blessing of Wisdom'); auras.nameplate1[1].sourceUnit='player'; refresh(); assert(#BuffTap:NearbyCandidates()==0)")
test('Unknown nearby caster blocks fallback',paladin+"aura('nameplate1',20217,'Blessing of Kings'); refresh(); assert(#BuffTap:NearbyCandidates()==0)")
test('Class-aware disabled still preserves own nearby blessing',paladin+"BuffTap.db.targetClassBlessings=false; aura('nameplate1',19742,'Blessing of Wisdom'); auras.nameplate1[1].sourceUnit='player'; refresh(); assert(#BuffTap:NearbyCandidates()==0)")
test('Paladin Nearby exclusions respect blessing ownership and leave Target priorities intact',paladin+"""
local B=BuffTap; local entry=B:NearbyEntry('nameplate1')
assert(entry and B:TargetBlessingChoice(entry)=='bok')
B:Options(); local f=B.options; f.targetNearbyOptions.scripts.OnClick(f.targetNearbyOptions)
local box; for _,c in ipairs(f.nearbyBuffPanel.checks) do if c.def.key=='bok' then box=c; break end end
assert(box and box:GetChecked()); box:SetChecked(false); box.scripts.OnClick(box)
assert(B:TargetBlessingChoice(entry)=='bow')
assert(B:TargetBlessingChoice({unit='target',class='WARRIOR',quickTarget=true})=='bok')
aura('nameplate1',20217,'Blessing of Kings'); auras.nameplate1[1].sourceUnit='player'; B:InvalidateAura('nameplate1')
assert(B:TargetBlessingChoice(entry)=='skip','do not replace a blessing we already own')
""")
test('Changed nearby ownership before row click cancels cast',paladin+"local row=BuffTap.nearbyFrame.rows[1]; aura('nameplate1',19742,'Blessing of Wisdom'); auras.nameplate1[1].sourceUnit='player'; row.scripts.PreClick(row,'LeftButton',true); assert(not row.attrs.type1)")
test('Turning off fallback does not choose another nearby blessing',paladin+"BuffTap.db.targetBlessingFallback=false; aura('nameplate1',20217,'Blessing of Kings'); auras.nameplate1[1].sourceUnit='other'; refresh(); assert(#BuffTap:NearbyCandidates()==0)")
test('Combat visibility registration failure leaves rows unusable',setup+"BuffTap.nearbyFrame=nil; BuffTap.nearbySetupError=nil; RegisterStateDriver=function() return false end; BuffTap:CreateNearbyWindow(); assert(BuffTap.nearbySetupError and not BuffTap.nearbyFrame.shown)")



test('Forever friendly player setting wins over old Classic setting',setup+"C_CVar.GetCVarBool=function(n) return n=='nameplateShowFriendlyPlayers' end; refresh(); assert(BuffTap.action and BuffTap.action.nearby)")
test('Old enabled setting cannot override Forever disabled setting',setup+"C_CVar.GetCVarBool=function(n) return n=='nameplateShowFriends' end; refresh(); assert(not BuffTap.action)")
test('Legacy client falls back when modern setting unavailable',setup+"C_CVar.GetCVarBool=function(n) if n=='nameplateShowFriends' then return true end end; refresh(); assert(BuffTap.action and BuffTap.action.nearby)")
test('Unknown setting is reported truthfully',setup+"C_CVar.GetCVarBool=function() return nil end; refresh(); assert(BuffTap.nearbyFrame.status.text:find('unavailable',1,true))")
test('Forever nameplate CVar update refreshes discovery',setup+"platesEnabled=false; refresh(); platesEnabled=true; BuffTap.nearbyEvents.scripts.OnEvent(nil,'CVAR_UPDATE','nameplateShowFriendlyPlayers'); advance(.3); assert(BuffTap.action and BuffTap.action.nearby)")
test('Refresh cannot move or resize a window during dragging',setup+"local f=BuffTap.nearbyFrame; local moves,resizes=0,0; f.ClearAllPoints=function() moves=moves+1 end; f.SetHeight=function() resizes=resizes+1 end; f.scripts.OnDragStart(f); refresh(); assert(BuffTap.nearbyDragging and moves==0 and resizes==0); f.scripts.OnDragStop(f); assert(not BuffTap.nearbyDragging and resizes==0)")
test('Locked nearby window cannot begin dragging',setup+"BuffTap.db.nearbyLocked=true; local f=BuffTap.nearbyFrame; f.scripts.OnDragStart(f); assert(not BuffTap.nearbyDragging)")


test('Nearby binding arms a macro instead of a nameplate spell',setup+"local b=BuffTap.button; assert(b.attrs.type1=='macro' and b.attrs.spell==nil and b.attrs.unit==nil); assert(b.attrs.macrotext:find('/targetexact Ally nameplate1',1,true))")
test('Nearby reminder is invisible and silent while the binding remains armed',setup+"local alpha,mouse,sounds; sounds=0; BuffTap.button.SetAlpha=function(_,v) alpha=v end; BuffTap.button.EnableMouse=function(_,v) mouse=v end; BuffTap.PlayAlert=function() sounds=sounds+1 end; BuffTap.db.sound=true; BuffTap:Commit(nil,'test'); refresh(); assert(BuffTap.action.nearby and BuffTap.button.attrs.type1=='macro'); assert(alpha==0 and mouse==false and sounds==0)")
test('Ordinary reminders retain their appearance and sound',setup+"local alpha,mouse,sounds; sounds=0; BuffTap.button.SetAlpha=function(_,v) alpha=v end; BuffTap.button.EnableMouse=function(_,v) mouse=v end; BuffTap.PlayAlert=function() sounds=sounds+1 end; BuffTap.db.sound=true; BuffTap.lastSound=nil; auras.player={}; refresh(); assert(BuffTap.action.target=='player' and not BuffTap.action.nearby); assert(alpha==BuffTap.db.opacity and mouse==true and sounds==1)")
test('Macro pins the chosen lower rank',setup+"spell(9885,'Mark of the Wild',60); aura('player',9885,'Mark of the Wild'); refresh(); assert(BuffTap.action.id==5232 and BuffTap.button.attrs.macrotext:find('Mark of the Wild(Rank 2)',1,true))")
test('Ambiguous rank text cannot silently use highest rank',setup+"local a=BuffTap.action; a.rank=''; assert(not BuffTap:NearbyMacro(a))")
test('Macro rejects spell text with command injection',setup+"local a=BuffTap.action; a.name='Mark\\n/say injected'; assert(not BuffTap:NearbyMacro(a))")
test('Rank resolver disagreement blocks macro preparation',setup+"C_Spell.GetSpellIDForSpellIdentifier=function() return 9885 end; refresh(); assert(not BuffTap.action and BuffTap.nearbyCastError)")
test('No previous target ends with clear instead of selecting historical target',setup+"local old=UnitExists; UnitExists=function(u) if u=='target' then return false end return old(u) end; refresh(); local m=BuffTap.button.attrs.macrotext; assert(m:sub(-12)=='/cleartarget' or m:sub(-12)=='\\n/cleartarget'); assert(not m:find('/targetlasttarget',1,true))")
test('Already selected recipient does not switch to historical target',setup+"UnitIsUnit=function(a,b) return a==b or a=='nameplate1' and b=='target' end; refresh(); local m=BuffTap.button.attrs.macrotext; assert(m:sub(1,5)=='/cast' and not m:find('/targetlasttarget',1,true))")
test('Current target identity unreadable blocks macro preparation',setup+"UnitIsUnit=function(a,b) if b=='target' and a=='nameplate1' then return nil end return a==b end; refresh(); assert(not BuffTap.action)")
test('Binding click rebuilds restoration for current target state',setup+"local old=UnitExists; UnitExists=function(u) if u=='target' then return false end return old(u) end; BuffTap.button.scripts.PreClick(nil,'LeftButton',true); assert(BuffTap.button.attrs.type1=='macro' and not BuffTap.button.attrs.macrotext:find('/targetlasttarget',1,true))")
test('Binding click cancels macro when recipient gains all buffs',setup+"aura('nameplate1',5232,'Mark of the Wild'); aura('nameplate1',467,'Thorns'); BuffTap.button.scripts.PreClick(nil,'LeftButton',true); assert(not BuffTap.button.attrs.type1 and not BuffTap.button.attrs.macrotext)")
test('Combat safety clears the main macro payload',setup+"safety('blocked'); assert(not BuffTap.button.attrs.type1 and not BuffTap.button.attrs.macrotext)")
test('Compact window exactly matches the approved fixed footprint',setup+"local f=BuffTap.nearbyFrame; assert(f.width==264 and f.height==134); for i=2,20 do BuffTap:TrackNearby('nameplate'..i) end; refresh(); assert(f.width==264 and f.height==134 and #f.rows==40 and not f.rows[6].shown)")
test('Shift left minimap click toggles nearby without opening options',"BuffTap.db.nearbyIntroSeen=true; IsShiftKeyDown=function() return true end; BuffTap:SyncBroker(); BuffTap.minimapObject.OnClick(nil,'LeftButton'); advance(.1); assert(BuffTap.db.nearbyEnabled and not (BuffTap.options and BuffTap.options.shown)); BuffTap.minimapObject.OnClick(nil,'LeftButton'); advance(.1); assert(not BuffTap.db.nearbyEnabled)")
test('Combat prevents minimap nearby toggle',"IsShiftKeyDown=function() return true end; BuffTap:SyncBroker(); combat=true; BuffTap.minimapObject.OnClick(nil,'LeftButton'); assert(not BuffTap.db.nearbyEnabled)")
test('Minimap tooltip explains nearby shortcut',"BuffTap:SyncBroker(); local lines={}; BuffTap.minimapObject.OnTooltipShow({AddLine=function(_,s) lines[#lines+1]=s end}); assert(table.concat(lines,' '):find('Shift-left-click',1,true))")


test('Nearby debug includes attempted row cast and immediate client error',setup+"local row=BuffTap.nearbyFrame.rows[1]; row.scripts.PreClick(row,'LeftButton',true); BuffTap.nearbyEvents.scripts.OnEvent(nil,'UI_ERROR_MESSAGE',1,'Target not in line of sight'); local text=table.concat(BuffTap:DiagnosticsLines(),' '); assert(text:find('5232 -> nameplate1',1,true) and text:find('Target not in line of sight',1,true))")
test('Nearby debug never records restricted client errors',setup+"BuffTap:NoteNearbyClick(BuffTap.action); BuffTap.nearbyEvents.scripts.OnEvent(nil,'UI_ERROR_MESSAGE',1,{secret=true}); assert(not BuffTap.nearbyClickError)")
test('Unrelated later client errors are excluded from nearby debug',setup+"BuffTap:NoteNearbyClick(BuffTap.action); advance(2); BuffTap.nearbyEvents.scripts.OnEvent(nil,'UI_ERROR_MESSAGE',1,'Unrelated error'); assert(not BuffTap.nearbyClickError)")


test('Exact target uses client full name without guessing realm or surname',setup+"GetUnitName=function() return 'Farbror-Camelot' end; refresh(); assert(BuffTap.button.attrs.macrotext:find('/targetexact Farbror-Camelot',1,true)); assert(not BuffTap.button.attrs.macrotext:find('@target',1,true))")
test('Unsafe recipient name cannot become macro commands',setup+"GetUnitName=function() return 'Farbror\\n/say injected' end; refresh(); assert(not BuffTap.action and BuffTap.nearbyCastError)")
test('Unreadable full name blocks casting rather than guessing a spelling',setup+"GetUnitName=function() return {secret=true} end; refresh(); assert(not BuffTap.action)")
test('Ambiguous short name blocks exact-name casting without full-name API',setup+"UnitName=function() return 'Ally' end; BuffTap:TrackNearby('nameplate2'); refresh(); assert(not BuffTap.action and BuffTap.nearbyCastError=='recipient name ambiguous')")
test('Druid nearby scans do not produce Paladin blessing diagnostics',setup+"BuffTap.captureDiagnostics=true; BuffTap.diagnostics={}; refresh(); assert(not table.concat(BuffTap.diagnostics,' '):find('blessings -> nameplate',1,true))")

# Model command effects separately from the addon mock, including an unavailable
# exact-name lookup. This checks macro sequencing, not the game's secure executor.
macro_model="""
local function execute(m,world,current,last)
 local casts={}
 for line in m:gmatch('[^\\n]+') do
  if line=='/cleartarget' then
   if current then last=current end; current=nil
  elseif line:sub(1,13)=='/targetexact ' then
   local found=world[line:sub(14)]
   if found then if current then last=current end; current=found end
  elseif line=='/targetlasttarget' then current,last=last,current
  elseif line:sub(1,#'/cast [help,nodead] ')=='/cast [help,nodead] ' then
   if current and current.friendly and not current.dead then casts[#casts+1]={guid=current.guid,spell=line:sub(1+#'/cast [help,nodead] ')} end
  else error('Unsupported macro command: '..line) end
 end
 return casts,current
end
"""

test('Exact-name macro model casts the selected rank and restores old target',setup+macro_model+"local old={guid='Old',friendly=true}; local ally={guid='Wanted',friendly=true}; local casts,target=execute(BuffTap.action.macroText,{['Ally nameplate1']=ally},old); assert(#casts==1 and casts[1].guid=='Wanted' and casts[1].spell=='Mark of the Wild(Rank 2)' and target==old)")
test('Failed exact-name selection cannot buff an unrelated previous target',setup+macro_model+"local old={guid='Old',friendly=true}; local casts,target=execute(BuffTap.action.macroText,{},old); assert(#casts==0 and target==old)")
test('Exact-name lookup does not fall back to a matching name prefix',setup+macro_model+"GetUnitName=function() return 'Mort' end; refresh(); local old={guid='Old',friendly=true}; local casts,target=execute(BuffTap.action.macroText,{Mortimer={guid='Wrong',friendly=true}},old); assert(#casts==0 and target==old)")
test('Dead exact-name recipient is not cast on',setup+macro_model+"local ally={guid='Wanted',friendly=true,dead=true}; local casts=execute(BuffTap.action.macroText,{['Ally nameplate1']=ally},{guid='Old',friendly=true}); assert(#casts==0)")
test('Name macro with no current target does not select a historical target',setup+macro_model+"local oldExists=UnitExists; UnitExists=function(u) if u=='target' then return false end return oldExists(u) end; refresh(); local casts,target=execute(BuffTap.action.macroText,{['Ally nameplate1']={guid='Wanted',friendly=true}},nil,{guid='Historical',friendly=true}); assert(#casts==1 and target==nil)")


test('Nearby buffs flagged players when you are flagged too (PvP realm contested zones)',setup+"UnitIsPVP=function() return true end; refresh(); assert(BuffTap.action and BuffTap.action.target=='nameplate1' and not BuffTap.pvpBlocked)")
test('Nearby skips flagged players while your own flag is running out',setup+"UnitIsPVP=function() return true end; IsPVPTimerRunning=function() return true end; refresh(); assert(not BuffTap.action and BuffTap.pvpBlocked)")
test('Nearby skips a recipient already fighting',setup+"UnitAffectingCombat=function(u) return u=='nameplate1' end; refresh(); assert(not BuffTap.action and BuffTap.nearbySafetyReason)")
test('Unreadable combat state cannot arm a nearby action',setup+"UnitAffectingCombat=function() return {secret=true} end; refresh(); assert(not BuffTap.action)")
test('Missing combat API cannot arm a nearby action',setup+"UnitAffectingCombat=nil; refresh(); assert(not BuffTap.action)")
test('Explicit PvP opt out still permits peaceful flagged recipients',setup+"BuffTap.db.pvpProtection=false; UnitIsPVP=function() return true end; refresh(); assert(BuffTap.action and BuffTap.action.nearby)")
test('Opting out of PvP protection does not permit combat assistance',setup+"BuffTap.db.pvpProtection=false; UnitAffectingCombat=function(u) return u=='nameplate1' end; refresh(); assert(not BuffTap.action)")
test('Nearby PvP guard applies inside battlegrounds too',setup+"IsInInstance=function() return true,'pvp' end; UnitIsPVP=function(u) return u=='nameplate1' end; refresh(); assert(not BuffTap.action)")
test('Row click cancels a newly fighting recipient',setup+"local row=BuffTap.nearbyFrame.rows[1]; UnitAffectingCombat=function(u) return u=='nameplate1' end; row.scripts.PreClick(row,'LeftButton',true); assert(not row.attrs.type1)")
test('Binding cancels a new flag while the caster flag is running out',setup+"UnitIsPVP=function() return true end; IsPVPTimerRunning=function() return true end; BuffTap.button.scripts.PreClick(nil,'LeftButton',true); assert(not BuffTap.button.attrs.type1)")
test('Nearby window stays visible and fixed when the list empties',setup+"local f=BuffTap.nearbyFrame; BuffTap.nearbyUserOpened=false; aura('nameplate1',5232,'Mark of the Wild'); aura('nameplate1',467,'Thorns'); refresh(); advance(.8); assert(f.shown and f.width==264 and f.height==134 and f.status.shown)")
test('Routine refresh does not repeatedly reanchor the window',setup+"local n=0; BuffTap.nearbyFrame.ClearAllPoints=function() n=n+1 end; for i=1,5 do refresh() end; assert(n==0)")
test('Hover keeps player names in their slots and disarms stale entries',setup+"BuffTap:TrackNearby('nameplate2'); refresh(); local f=BuffTap.nearbyFrame; local first=f.rows[1].entry.guid; f.rows[1].scripts.OnEnter(f.rows[1]); aura('nameplate1',5232,'Mark of the Wild'); aura('nameplate1',467,'Thorns'); refresh(); advance(1); assert(f.rows[1].entry.guid==first and f.rows[1].action==nil and not f.rows[1].attrs.type1 and f.rows[2].entry.unit=='nameplate2'); f.rows[1].scripts.OnLeave(f.rows[1]); advance(.2); assert(f.rows[1].entry.unit=='nameplate2')")
test('Brief missing evidence does not instantly collapse row positions',setup+"BuffTap:TrackNearby('nameplate2'); refresh(); local old=C_UnitAuras.GetAuraDataByIndex; C_UnitAuras.GetAuraDataByIndex=function(u,i) if u=='nameplate1' then error('not ready') end return old(u,i) end; refresh(); assert(BuffTap.nearbyFrame.rows[1].entry.unit=='nameplate1' and BuffTap.nearbyFrame.rows[1].action==nil); C_UnitAuras.GetAuraDataByIndex=old; refresh(); assert(BuffTap.nearbyFrame.rows[1].entry.unit=='nameplate1' and BuffTap.nearbyFrame.rows[1].action)")
test('Nameplate hide and show preserves arrival order',setup+"BuffTap:TrackNearby('nameplate2'); refresh(); BuffTap.nearbyEvents.scripts.OnEvent(nil,'NAME_PLATE_UNIT_REMOVED','nameplate1'); BuffTap.nearbyEvents.scripts.OnEvent(nil,'NAME_PLATE_UNIT_ADDED','nameplate1'); advance(.3); assert(BuffTap:NearbyCandidates()[1].unit=='nameplate1')")
test('Remembered arrival order stays bounded across a busy city',setup+"for i=2,400 do BuffTap.nearbyUnits={}; BuffTap:TrackNearby('nameplate'..i) end; local n=0; for _ in pairs(BuffTap.nearbyOrder) do n=n+1 end; assert(n<=128)")
test('Wheel scrolls Nearby without clearing the configured binding',setup+"for i=2,12 do BuffTap:TrackNearby('nameplate'..i) end; refresh(); local f=BuffTap.nearbyFrame; local binding=bindings.MOUSEWHEELDOWN; f.scripts.OnMouseWheel(f,-1); assert(BuffTap.nearbyOffset==1 and bindings.MOUSEWHEELDOWN==binding); f.scroll:SetValue(2); assert(BuffTap.nearbyOffset==2 and f.rows[1].entry.unit=='nameplate3')")
test('Unbound wheel still scrolls the list',setup+"BuffTap.db.keys={'F8'}; for i=2,12 do BuffTap:TrackNearby('nameplate'..i) end; refresh(); BuffTap.nearbyFrame.scripts.OnMouseWheel(nil,-1); assert(BuffTap.nearbyOffset==1)")
test('No action payload is rewritten on unchanged display refresh',setup+"local row=BuffTap.nearbyFrame.rows[1]; local set=row.SetAttribute; local n=0; row.SetAttribute=function(self,k,v) n=n+1; set(self,k,v) end; refresh(); assert(n==0)")


test('Header drag handle moves the fixed frame',setup+"local f=BuffTap.nearbyFrame; f.dragHandle.scripts.OnDragStart(f.dragHandle); assert(BuffTap.nearbyDragging); f.dragHandle.scripts.OnDragStop(f.dragHandle); assert(not BuffTap.nearbyDragging)")


# Drive the same target-change events the secure nearby macro generates.
sound_switch=setup+"""
local sounds=0; PlaySound=function() sounds=sounds+1; return true end
BuffTap.db.sound=true; BuffTap.lastSound=nil; BuffTap.lastAlertSound=nil
local originalGUID=UnitGUID; local current='Player-original'
UnitGUID=function(u) return u=='target' and current or originalGUID(u) end
UnitIsUnit=function(a,b) return a==b or UnitGUID(a)==UnitGUID(b) end
BuffTap.db.friendlyTarget=true
local nearby=BuffTap:NearbyCandidates()[1].actions[1]
BuffTap:NoteNearbyClick(nearby)
"""

test('Temporary nearby target selection does not produce a normal reminder ding',sound_switch+"current=nearby.targetGUID; BuffTap.events.scripts.OnEvent(nil,'PLAYER_TARGET_CHANGED'); assert(not (BuffTap.action and BuffTap.action.target=='target') and sounds==0)")
test('Restoring the previous target stays quiet through early target retries',sound_switch+"current=nearby.targetGUID; BuffTap.events.scripts.OnEvent(nil,'PLAYER_TARGET_CHANGED'); current='Player-original'; BuffTap.events.scripts.OnEvent(nil,'PLAYER_TARGET_CHANGED'); advance(.8); assert(sounds==0 and BuffTap.lastSound==nil and BuffTap.lastAlertSound==nil)")
test('Late target retries for the same nearby transaction remain quiet',sound_switch+"current='Player-original'; BuffTap.events.scripts.OnEvent(nil,'PLAYER_TARGET_CHANGED'); advance(2); BuffTap:Commit(nil,'late target data'); refresh(); assert(sounds==0)")
test('An unrelated manually selected player retains normal reminder sound',sound_switch+"BuffTap.db.nearbyBuffing=false; current='Player-manual'; BuffTap.events.scripts.OnEvent(nil,'PLAYER_TARGET_CHANGED'); assert(sounds==1)")
test('Personal buff reminders are not muted by a nearby cast',sound_switch+"BuffTap.db.friendlyTarget=false; auras.player={}; refresh(); assert(BuffTap.action.target=='player' and sounds==1)")
test('Sound preview remains available during nearby target settling',sound_switch+"assert(BuffTap:PlayAlert('reminder',true)); assert(sounds==1)")
test('Supply alerts are not muted by nearby target settling',sound_switch+"BuffTap.db.suppliesSound=true; assert(BuffTap:PlayAlert('supply')); assert(sounds==1)")
test('Scoped target silence expires without changing saved sound preferences',sound_switch+"BuffTap.db.nearbyBuffing=false; advance(5.1); current='Player-original'; BuffTap.events.scripts.OnEvent(nil,'PLAYER_TARGET_CHANGED'); assert(sounds==1 and BuffTap.db.sound==true and BuffTap.nearbyQuietCast==nil)")
test('Invitation-only Nearby keeps normal Target reminders',setup+"BuffTap.db.nearbyBuffing=false; local sounds=0; PlaySound=function() sounds=sounds+1; return true end; BuffTap.db.sound=true; BuffTap.db.friendlyTarget=true; BuffTap.lastSound=nil; BuffTap.lastAlertSound=nil; BuffTap.events.scripts.OnEvent(nil,'PLAYER_TARGET_CHANGED'); assert(sounds==1)")

test('Cooldown keeps nearby rows visible but disarmed',setup+"local start=now; C_Spell.GetSpellCooldown=function() return {startTime=start,duration=1.5,isEnabled=true} end; BuffTap:Refresh(); advance(.9); local row=BuffTap.nearbyFrame.rows[1]; assert(row.shown and row.entry and row.action and row.action.ready==false); assert(not row.attrs.type1 and not BuffTap.action); advance(.8); assert(BuffTap.action and row.attrs.type1=='macro')")
test('Nearby successful cast catches delayed aura without UNIT_AURA',setup+"local action=BuffTap.action; BuffTap:NoteNearbyClick(action); BuffTap:NearbyCastSucceeded('player',action.id); advance(.2); auras.nameplate1={{spellId=5232,name='Mark of the Wild',duration=1800,expirationTime=now+1800}}; advance(.4); assert(BuffTap.action and BuffTap.action.key=='thorns'); assert(#BuffTap:NearbyCandidates()[1].actions==1)")
test('Normal self buff catches delayed aura without UNIT_AURA',"local action=BuffTap.action; assert(action.target=='player'); BuffTap:BeginHelperAttempt(action); BuffTap:BuffCastSucceeded('player',action.id); advance(.2); auras.player={{spellId=5232,name='Mark of the Wild',duration=1800,expirationTime=now+1800}}; advance(.4); assert(BuffTap.action and BuffTap.action.key=='thorns')")
test('Normal freshness expires instead of permanently disabling cache',"local action=BuffTap.action; BuffTap:BeginHelperAttempt(action); advance(3.1); BuffTap:GetAuras('player'); local cache=BuffTap.auraCache.player; BuffTap:GetAuras('player'); assert(BuffTap.auraCache.player==cache)")
test('Unrelated spell success never schedules buff aura retries',"BuffTap:BeginHelperAttempt(BuffTap.action); BuffTap:BuffCastSucceeded('player',999); assert(not BuffTap.timers['buff-aura-early']); BuffTap:BuffCastSucceeded('party1',5232); assert(not BuffTap.timers['buff-aura-early'])")
test('Recycled normal recipient cannot refresh former cast identity',"local action=BuffTap.action; BuffTap:BeginHelperAttempt(action); local old=UnitGUID; UnitGUID=function(u) return u=='player' and 'Player-New' or old(u) end; BuffTap:BuffCastSucceeded('player',action.id); assert(not BuffTap.timers['buff-aura-early'])")
test('Combat cancels normal buff aura retries',"BuffTap:BeginHelperAttempt(BuffTap.action); BuffTap:BuffCastSucceeded('player',5232); combat=true; BuffTap.events.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED'); assert(not BuffTap.timers['buff-aura-early'] and not BuffTap.timers['buff-aura-settle'] and not BuffTap.timers['buff-aura-late']); assert(not BuffTap.buffAuraFresh)")

test('Secondary spell range change is detected while first spell stays in range',setup+"local close=false; C_Spell.IsSpellInRange=function(id,u) return id~=467 or close end; BuffTap:Refresh(); assert(#BuffTap:NearbyCandidates()[1].actions==1); BuffTap:CancelTimer('nearby-settle'); BuffTap:CancelTimer('nearby-late'); close=true; advance(1.3); assert(#BuffTap:NearbyCandidates()[1].actions==2)")

test('Nearby distinguishes low mana from fully buffed recipients',setup+"C_Spell.IsSpellUsable=function() return false,true end; BuffTap:Refresh(); assert(not BuffTap.action and BuffTap.manaBlocked); assert(BuffTap.nearbyFrame.status.text=='Not enough mana to buff.'); C_Spell.IsSpellUsable=function() return true,false end; BuffTap.events.scripts.OnEvent(nil,'UNIT_POWER_UPDATE','player'); advance(.2); assert(BuffTap.action and not BuffTap.manaBlocked)")
test('Other unusable spells are not labelled low mana',setup+"C_Spell.IsSpellUsable=function() return false,false end; BuffTap:Refresh(); assert(not BuffTap.manaBlocked); assert(BuffTap.nearbyFrame.status.text:find('requirements',1,true))")

test('Nearby stronger rejection advances to another missing buff with helper off',setup+"assert(not BuffTap.db.helperBounce); SPELL_FAILED_AURA_BOUNCED='Stronger effect'; local action=BuffTap.action; BuffTap:BeginHelperAttempt(action); BuffTap.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_FAILED','player','cast',action.id); BuffTap.events.scripts.OnEvent(nil,'UI_ERROR_MESSAGE',1,SPELL_FAILED_AURA_BOUNCED); advance(.2); assert(BuffTap:HelperSuppressed(action)); assert(BuffTap.action and BuffTap.action.key=='thorns')")
test('Nearby row rejection skips fully blocked player for next recipient',setup+"BuffTap:TrackNearby('nameplate2'); aura('nameplate1',467,'Thorns'); refresh(); local row=BuffTap.nearbyFrame.rows[1]; assert(row.action.target=='nameplate1'); row.scripts.PreClick(row,'LeftButton',true); local id=row.action.id; SPELL_FAILED_AURA_BOUNCED='Stronger effect'; BuffTap.events.scripts.OnEvent(nil,'UI_ERROR_MESSAGE',1,SPELL_FAILED_AURA_BOUNCED); BuffTap.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_FAILED','player','cast',id); advance(.2); assert(BuffTap.action and BuffTap.action.target=='nameplate2')")
base="SPELL_FAILED_AURA_BOUNCED='Stronger effect'; local action=BuffTap.action; assert(action and action.nearby,'no nearby action'); BuffTap:BeginHelperAttempt(action); "
test('Nearby stronger rejection suppresses the recipient on a prompt reply',setup+base+"BuffTap.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_FAILED','player','cast',action.id); BuffTap.events.scripts.OnEvent(nil,'UI_ERROR_MESSAGE',1,SPELL_FAILED_AURA_BOUNCED); advance(.2); assert(BuffTap:HelperSuppressed(action))")
test('Nearby stronger rejection still counts when the server reply is slow',setup+base+"advance(.7); BuffTap.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_FAILED','player','cast',action.id); BuffTap.events.scripts.OnEvent(nil,'UI_ERROR_MESSAGE',1,SPELL_FAILED_AURA_BOUNCED); advance(.2); assert(BuffTap:HelperSuppressed(action))")
test('Nearby stronger rejection survives an unrelated error after the failure',setup+base+"BuffTap.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_FAILED','player','cast',action.id); BuffTap.events.scripts.OnEvent(nil,'UI_ERROR_MESSAGE',1,'Spell is not ready yet'); BuffTap.events.scripts.OnEvent(nil,'UI_ERROR_MESSAGE',1,SPELL_FAILED_AURA_BOUNCED); advance(.2); assert(BuffTap:HelperSuppressed(action))")
test('Nearby stronger rejection survives an unrelated error before the failure',setup+base+"BuffTap.events.scripts.OnEvent(nil,'UI_ERROR_MESSAGE',1,'Spell is not ready yet'); BuffTap.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_FAILED','player','cast',action.id); BuffTap.events.scripts.OnEvent(nil,'UI_ERROR_MESSAGE',1,SPELL_FAILED_AURA_BOUNCED); advance(.2); assert(BuffTap:HelperSuppressed(action))")
test('Nearby stronger error alone does not suppress',setup+"local action=BuffTap.action; BuffTap:BeginHelperAttempt(action); SPELL_FAILED_AURA_BOUNCED='Stronger effect'; BuffTap:HandleHelperError(SPELL_FAILED_AURA_BOUNCED); assert(not BuffTap:HelperSuppressed(action))")
test('Nearby unrelated failed spell cannot suppress recipient',setup+"local action=BuffTap.action; BuffTap:BeginHelperAttempt(action); SPELL_FAILED_AURA_BOUNCED='Stronger effect'; BuffTap:HandleHelperFailure(999); BuffTap:HandleHelperError(SPELL_FAILED_AURA_BOUNCED); assert(not BuffTap:HelperSuppressed(action))")
test('Normal buff bounce remains opt in',"assert(not BuffTap.db.helperBounce); local action=BuffTap.action; BuffTap:BeginHelperAttempt(action); SPELL_FAILED_AURA_BOUNCED='Stronger effect'; BuffTap:HandleHelperFailure(action.id); BuffTap:HandleHelperError(SPELL_FAILED_AURA_BOUNCED); assert(not BuffTap:HelperSuppressed(action))")
test('Restore reminders restores nearby stronger buff suppression',setup+"local action=BuffTap.action; BuffTap:BeginHelperAttempt(action); SPELL_FAILED_AURA_BOUNCED='Stronger effect'; BuffTap:HandleHelperFailure(action.id); BuffTap:HandleHelperError(SPELL_FAILED_AURA_BOUNCED); assert(BuffTap:HelperSuppressed(action)); BuffTap:RestoreHelpers(); assert(not BuffTap:HelperSuppressed(action))")

test('Target options directly toggle Nearby and follow profile state',"BuffTap.db.nearbyIntroSeen=true; BuffTap:Options(); local c=BuffTap.options.nearbyEnable; assert(c and not c:GetChecked()); c:SetChecked(true); c.scripts.OnClick(c); assert(BuffTap.db.nearbyEnabled and c:GetChecked()); c:SetChecked(false); c.scripts.OnClick(c); assert(not BuffTap.db.nearbyEnabled and not c:GetChecked())")

# Emulate the secure driver's out-of-combat evaluation after closing.
test('Closing Nearby stays hidden after secure visibility evaluation',"BuffTap.db.nearbyIntroSeen=true; "+setup+"local rule; RegisterStateDriver=function(_,_,value) rule=value end; BuffTap.nearbyFrame=nil; BuffTap:CreateNearbyWindow(); BuffTap:UpdateNearbyWindow(); local f=BuffTap.nearbyFrame; assert(f.shown); f.close.scripts.OnClick(); assert(not BuffTap.db.nearbyEnabled and not f.shown); if rule:match('; show$') then f:Show() end; advance(2); assert(not f.shown); BuffTap:ToggleNearby(); assert(f.shown and BuffTap.db.nearbyEnabled)")


test('Nearby heartbeat skips newly flagged player without movement or events',setup+"BuffTap:TrackNearby('nameplate2'); refresh(); local blocked=false; UnitIsPVP=function(u) return blocked and u=='nameplate1' end; refresh(); blocked=true; advance(1.2); assert(BuffTap.action and BuffTap.action.target=='nameplate2')")
test('Nearby safety removes hovered flagged row and advances display',setup+"BuffTap:TrackNearby('nameplate2'); refresh(); local row=BuffTap.nearbyFrame.rows[1]; row.scripts.OnEnter(row); UnitIsPVP=function(u) return u=='nameplate1' end; refresh(); assert(BuffTap.action.target=='nameplate2'); assert(BuffTap.nearbyFrame.rows[1].entry.unit=='nameplate2'); assert(not BuffTap.nearbyHovered)")
test('Nearby safety removes flagged row even while another row is hovered',setup+"BuffTap:TrackNearby('nameplate2'); BuffTap:TrackNearby('nameplate3'); refresh(); local row=BuffTap.nearbyFrame.rows[2]; row.scripts.OnEnter(row); UnitIsPVP=function(u) return u=='nameplate1' end; refresh(); for _,item in ipairs(BuffTap.nearbyDisplay) do assert(item.entry.unit~='nameplate1') end")
test('Nearby heartbeat recovers initially blocked player when flag clears',setup+"local flagged=true; UnitIsPVP=function(u) return flagged and u=='nameplate1' end; refresh(); assert(not BuffTap.action); flagged=false; advance(1.2); assert(BuffTap.action and BuffTap.action.target=='nameplate1')")
test('Nearby heartbeat observes recipient entering combat',setup+"BuffTap:TrackNearby('nameplate2'); local busy=false; UnitAffectingCombat=function(u) return busy and u=='nameplate1' end; refresh(); busy=true; advance(1.2); assert(BuffTap.action.target=='nameplate2')")
test('Nearby heartbeat observes unreadable flag state',setup+"BuffTap:TrackNearby('nameplate2'); local unknown=false; UnitIsPVP=function(u) if unknown and u=='nameplate1' then return nil end return false end; refresh(); unknown=true; advance(1.2); assert(BuffTap.action.target=='nameplate2')")
test('Nearby binding rejection schedules immediate selection of next safe player',setup+"BuffTap:TrackNearby('nameplate2'); refresh(); UnitIsPVP=function(u) return u=='nameplate1' end; BuffTap.button.scripts.PreClick(nil,'LeftButton',true); assert(not BuffTap.action); advance(.1); assert(BuffTap.action and BuffTap.action.target=='nameplate2')")
test('Nearby hover stability remains for safe aura updates',setup+"BuffTap:TrackNearby('nameplate2'); refresh(); local row=BuffTap.nearbyFrame.rows[1]; row.scripts.OnEnter(row); aura('nameplate1',5232,'Mark of the Wild'); aura('nameplate1',467,'Thorns'); refresh(); assert(BuffTap.nearbyFrame.rows[1].entry.unit=='nameplate1' and not BuffTap.nearbyFrame.rows[1].action)")


test('Nearby wheel scroll works over player rows and invite buttons',setup+"for i=2,12 do BuffTap:TrackNearby('nameplate'..i) end; refresh(); local f=BuffTap.nearbyFrame; f.rows[1].scripts.OnMouseWheel(f.rows[1],-1); assert(BuffTap.nearbyOffset==1); f.rows[1].invite.scripts.OnMouseWheel(f.rows[1].invite,-1); assert(BuffTap.nearbyOffset==2)")
test('Nearby wheel clamps at both ends with the normal wheel binding',setup+"for i=2,12 do BuffTap:TrackNearby('nameplate'..i) end; refresh(); local f=BuffTap.nearbyFrame; f.scripts.OnMouseWheel(f,-1000); assert(BuffTap.nearbyOffset==#BuffTap.nearbyDisplay-5); f.scripts.OnMouseWheel(f,1000); assert(BuffTap.nearbyOffset==0)")
test('Nearby wheel refuses combat changes',setup+"BuffTap.db.nearbyInCombat=false; for i=2,12 do BuffTap:TrackNearby('nameplate'..i) end; refresh(); combat=true; BuffTap.nearbyFrame.scripts.OnMouseWheel(BuffTap.nearbyFrame,-1); assert(BuffTap.nearbyOffset==0)")
test('Scaled Nearby window stays where it is dropped',setup+"local f=BuffTap.nearbyFrame; local px,py; f.SetPoint=function(_,_,_,_,x,y) px,py=x,y end; f.GetEffectiveScale=function() return 2 end; f.GetCenter=function() return 400,300 end; f.dragHandle.scripts.OnDragStart(f.dragHandle); f.dragHandle.scripts.OnDragStop(f.dragHandle); assert(BuffTap.db.nearbyX==300 and BuffTap.db.nearbyY==100,'saved '..tostring(BuffTap.db.nearbyX)); assert(px==150 and py==50,'placed '..tostring(px))")
test('Nearby sits under interface windows unless kept on top',setup+"local f=BuffTap.nearbyFrame; assert(f.strata=='LOW','default '..tostring(f.strata)); BuffTap.db.nearbyOnTop=true; BuffTap:UpdateNearbyWindow(); assert(f.strata=='DIALOG'); BuffTap.db.nearbyOnTop=false; BuffTap:UpdateNearbyWindow(); assert(f.strata=='LOW')")

separate_macro = setup + """
local B=BuffTap
B.db.nearbySeparateMacro=true
refresh()
local btn=BuffTapNearbyActionButton
assert(btn==B.nearbyMacroButton and btn.clicks[1]=='LeftButtonDown')
assert(not B.action and not btn.attrs.type1)
"""
test('Nearby macro selects the same ready row as a dedicated binding and clears after clicking', separate_macro + """
B.db.nearbyKeys={'PAD2'}
B:UpdateNearbyWindow()
local row=B:NearbyBindingRow()
assert(row and bindings.PAD2==row:GetName()..':LeftButton')
btn.scripts.PreClick(btn,'LeftButton',true)
assert(btn.attrs.type1=='macro' and btn.attrs.macrotext==row.action.macroText)
assert(B.nearbyCastAttempt.guid==row.action.targetGUID)
btn.scripts.PostClick(btn,'LeftButton',true)
assert(not btn.attrs.type1 and not btn.attrs.macrotext)
""")

test('Nearby macro fails closed for stale identity, disabled slot, or hidden rows', separate_macro + """
local row=B:NearbyBindingRow(); local old=UnitGUID
UnitGUID=function(u) return u==row.action.target and 'Player-Recycled' or old(u) end
btn.scripts.PreClick(btn,'LeftButton',true); assert(not btn.attrs.type1)
UnitGUID=old
B.db.nearbySeparateMacro=false
btn.scripts.PreClick(btn,'LeftButton',true); assert(not btn.attrs.type1)
B.db.nearbySeparateMacro=true
B.nearbyFrame:Hide()
btn.scripts.PreClick(btn,'LeftButton',true); assert(not btn.attrs.type1)
""")

test('Nearby macro secure driver clears a prepared payload when it blocks', separate_macro + """
btn.scripts.PreClick(btn,'LeftButton',true); assert(btn.attrs.type1=='macro')
local clear=assert(loadstring('local self,newstate=...; '..btn.attrs['_onstate-nearbysafety']))
btn.attrs['state-nearbysafety']='blocked'
clear(btn,'blocked')
assert(not btn.attrs.type1 and not btn.attrs.macrotext and not btn.attrs.spell and not btn.attrs.unit)
btn.scripts.PreClick(btn,'LeftButton',true)
assert(not btn.attrs.type1)
""")

test('A target retained after a Nearby cast becomes selectable once the macro settles',sound_switch+"""
current=nearby.targetGUID; BuffTap.events.scripts.OnEvent(nil,'PLAYER_TARGET_CHANGED')
assert(not (BuffTap.action and BuffTap.action.target=='target')); advance(.8)
assert(BuffTap.action and BuffTap.action.target=='target' and sounds==0)
""")
test('Changing target cannot replay an ordinary self reminder during a Nearby cast',sound_switch+"""
current=nearby.targetGUID; auras.player={}; refresh(); assert(BuffTap.action.target=='player' and sounds==1)
assert(BuffTap.lastAlertInfo.kind=='reminder' and BuffTap.lastAlertInfo.scope=='personal')
now=now+7; BuffTap:NoteNearbyClick(nearby); BuffTap.events.scripts.OnEvent(nil,'PLAYER_TARGET_CHANGED')
assert(BuffTap.action.target=='player' and sounds==1)
""")

# Mirror targetexact and restore while a real shared-key Nearby action is armed.
card_switch=sound_switch+"""
local B=BuffTap
B.db.cardMotion='full'
B:SetReminderStyle('cards')
local live,moves=B:CardsState()
local function target(guid)
 current=guid
 B.events.scripts.OnEvent(nil,'PLAYER_TARGET_CHANGED')
end
local function quiet()
 assert(not live.main and not B:CardMagicRunning(), 'Nearby showed '..tostring(live.main and live.main.title.text))
end
"""
test('Nearby macro recipient cannot light the main card on a delayed target event',card_switch+"""
advance(.62); target(nearby.targetGUID); quiet()
target('Player-manual'); quiet(); assert(B.action.nearbyTarget and B.action.target=='target')
""")
test('Overlapping Nearby clicks cannot expose the first temporary recipient',card_switch+"""
B:QuietNearbyTargets({target='nameplate2',targetGUID='Player-next',id=5232,nearby=true,macroText='/targetexact Next'})
target(nearby.targetGUID); quiet()
target('Player-next'); quiet()
""")

test('Nearby takes a retained late recipient without flashing a card',card_switch+"""
advance(.65); target(nearby.targetGUID); quiet()
advance(.2); target(nearby.targetGUID); quiet()
advance(.4); quiet(); assert(B.action.nearbyTarget and B.action.target=='target')
""")
test('A same-target Nearby cast never suppresses a manual selection',card_switch+"""
current=nearby.targetGUID; nearby.macroText='/cast [help,nodead] Mark of the Wild'
B.nearbyQuietCast=nil; B:QuietNearbyTargets(nearby); target(current)
quiet(); assert(B.action.nearbyTarget and B.action.target=='target')
""")

test('Nearby clear, select, cast and restore cycle never creates a main card',card_switch+"""
local original=current
aura('target',5232,'Mark of the Wild'); aura('target',467,'Thorns')
target(original); quiet()
for i=1,3 do
 B:NoteNearbyClick(nearby)
 current=nil; B.events.scripts.OnEvent(nil,'PLAYER_TARGET_CHANGED'); quiet()
 target(nearby.targetGUID); quiet()
 local guid='nearby-'..i
 B.cardEvents.scripts.OnEvent(nil,'UNIT_SPELLCAST_SENT','player','',guid,nearby.id)
 B.cardEvents.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player',guid,nearby.id)
 quiet(); target(original); advance(.12); quiet()
end
""")

# Start from the actual secure button, not NoteNearbyClick. A wheel or
# action-bar release can arrive without its matching down event.
for phase in ("true","false","nil"):
 test("Nearby macro does not expose target cards or alerts, main phase "+phase,setup+"""
local B=BuffTap
B.db.cardMotion='full'; B.db.sound=true; B.db.friendlyTarget=true
local original=UnitGUID; local current
UnitGUID=function(u) if u=='target' then return current end return original(u) end
local exists=UnitExists
UnitExists=function(u) if u=='target' then return current~=nil end return exists(u) end
UnitIsUnit=function(a,b) return a==b or UnitGUID(a)==UnitGUID(b) end
B:SetReminderStyle('cards');refresh();local live=B:CardsState()
local sounds=0; B.lastSound=nil; B.lastAlertSound=nil
B.PlayMainReminder=function() sounds=sounds+1;return true end
local b=B.button; local a=B.action; assert(a.nearby and not live.main)
b.scripts.PreClick(b,'LeftButton',"""+phase+""")
assert(b.attrs.type1=='macro' and b.attrs.macrotext:find('/targetexact ',1,true),'payload not armed')
if """+phase+"""==false then assert(not B.nearbyCastAttempt and not B.nearbyResult,'phantom click') end
current=a.targetGUID; B.events.scripts.OnEvent(nil,'PLAYER_TARGET_CHANGED')
assert(not live.main and sounds==0, 'target flashed '..tostring(live.main and live.main.title.text)..' chimes='..sounds)
B.cardEvents.scripts.OnEvent(nil,'UNIT_SPELLCAST_SENT','player','','n1',a.id)
B.cardEvents.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','n1',a.id)
current=nil; B.events.scripts.OnEvent(nil,'PLAYER_TARGET_CHANGED')
assert(not live.main and not B:CardMagicRunning() and sounds==0)
""")

selected_player=setup+"""
local B=BuffTap; local old=UnitGUID; local selected='nameplate2'
UnitGUID=function(u) if u=='target' then return old(selected) end return old(u) end
UnitIsUnit=function(a,b) return a==b or UnitGUID(a)==UnitGUID(b) end
B:TrackNearby('nameplate2'); B.db.friendlyTarget=true
B.db.sound=true; local sounds=0; PlaySound=function() sounds=sounds+1; return true end
B:SetReminderStyle('cards'); refresh()
local row=B.nearbyFrame.rows[1]
"""
test('Manual selection leads both Nearby views with one quiet direct spell',selected_player+"""
for _,all in ipairs({false,true}) do
 B.db.nearbyShowAll=all; refresh()
 assert(#B:NearbyCandidates()==2 and row.entry.guid==UnitGUID('target') and row.action.nearbyTarget)
 assert(B.action.nearbyTarget and B.button.attrs.type1=='spell' and B.button.attrs.unit=='target')
 assert(not B:CardsState().main and sounds==0)
end
B.button.scripts.PreClick(B.button,'LeftButton',true)
assert(B.button.attrs.type1=='spell' and B.nearbyCastAttempt.guid==UnitGUID('target'))
""")
test('Selected Nearby row casts directly without targetexact',selected_player+"""
row.scripts.PreClick(row,'LeftButton',true)
assert(row.attrs.unit=='target' and row.attrs.type1=='spell' and not row.attrs.macrotext)
selected='nameplate1'; row.scripts.PreClick(row,'LeftButton',false); assert(not row.attrs.type1)
""")
test('Dedicated Nearby key and macro own manual selection even without plates',selected_player+"""
platesEnabled=false; B.db.nearbyKeys={'F8'}; refresh()
assert(not B.action and B:NearbyBindingRow().action.nearbyTarget and B:ValidateNearby(row.action))
B.db.nearbyKeys={}; B.db.nearbySeparateMacro=true; refresh()
assert(not B.action and B:NearbyBindingRow().action.nearbyTarget)
""")
test('Covered target stays for invites without blocking a queued passerby',selected_player+"""
C_PartyInfo={InviteUnit=function() end}; GetDisplayedInviteType=function() return 'INVITE' end
aura('target',5232,'Mark of the Wild'); aura('target',467,'Thorns')
for _,all in ipairs({false,true}) do
 B.db.nearbyShowAll=all; refresh()
 assert(row.entry.selectedTarget and not row.action and row.invite.shown and not row.attrs.type1)
 assert(B.action.target=='nameplate1' and B:NearbyBindingRow().action.target=='nameplate1')
end
""")
test('Disabled or paused Nearby returns selected player to normal cards',selected_player+"""
local old=row.action; B.db.nearbyEnabled=false; refresh()
assert(not B:ValidateNearby(old) and not B.action.nearby and B:CardsState().main)
B.db.nearbyEnabled=true; IsInInstance=function() return true,'party' end; refresh()
assert(B.action.quickTarget and not B.action.nearby and B:CardsState().main)
""")
test('A changed manual recipient cannot receive the previously prepared spell',selected_player+"""
selected='nameplate1'; B.button.scripts.PreClick(B.button,'LeftButton',true)
assert(not B.button.attrs.type1 and not B:ValidateNearby(row.action))
""")

test('Selecting a different player in a crowd resets scroll and preserves invite identity',selected_player+"""
for i=3,10 do B:TrackNearby('nameplate'..i) end
refresh(); B.nearbyFrame.scroll:SetValue(3); assert(B.nearbyOffset==3)
selected='nameplate8'; B.events.scripts.OnEvent(nil,'PLAYER_TARGET_CHANGED'); refresh()
assert(B.nearbyOffset==0 and row.entry.guid==UnitGUID('target') and row.entry.unit=='nameplate8')
local invited; C_PartyInfo={InviteUnit=function(name) invited=name end}
GetDisplayedInviteType=function() return 'INVITE' end; refresh()
row.invite.scripts.OnClick(); assert(invited=='Ally nameplate8')
""")
test('Nearby macro uses selected unit directly and disarms after the click',selected_player+"""
B.db.nearbySeparateMacro=true; refresh(); local m=B:CreateNearbyMacroButton()
m:SetAttribute('state-nearbysafety','ready'); m.scripts.PreClick(m,'LeftButton',true)
assert(m.attrs.type1=='spell' and m.attrs.unit=='target' and not m.attrs.macrotext)
m.scripts.PostClick(m,'LeftButton',true); assert(not m.attrs.type1)
""")

test('Nearby borderless fade follows the cast, not the pinned invite',selected_player+"""
local f=B.nearbyFrame; local w,h=f.width,f.height
assert(row.marker.shown and not row.rail.shown and not row.tint.shown and not f.rows[2].marker.shown)
assert(not rawget(row,'topEdge') and not rawget(row,'bottomEdge') and not rawget(row,'endEdge'))
local gradient,endpoint
CreateColor=function(...) return {...} end
row.marker.SetGradient=function(_,axis,left,right) gradient={axis,left,right} end
row.marker.SetPoint=function(_,point,_,_,x) if point=='BOTTOMRIGHT' then endpoint=x end end
B.db.nearbyOpacity=.4; refresh() -- below the cap, so the cached gradient must redraw
assert(gradient[1]=='HORIZONTAL' and gradient[2][1]==101/255 and gradient[2][2]==207/255 and gradient[2][3]==1)
assert(gradient[2][4]>0 and gradient[3][4]==0 and endpoint<=-12-18*#row.entry.actions)
aura('target',5232,'Mark of the Wild'); aura('target',467,'Thorns'); refresh()
assert(not row.marker.shown and row.rail.shown and f.rows[2].marker.shown and not f.rows[2].rail.shown)
assert(f.width==w and f.height==h and B:NearbyBindingRow()==f.rows[2])
B.db.nearbyOpacity=0; refresh()
assert(not row.tint.shown and not f.rows[2].marker.shown and not row.rail.shown)
assert(B:NearbyBindingRow()==f.rows[2])
""")

test('Nearby marks one ready player with a dedicated binding, a separate macro or a personal main action',selected_player+"""
local f=B.nearbyFrame
local function check()
 refresh()
 assert(B:NearbyBindingRow()==row and row.marker.shown and not row.rail.shown)
 assert(math.abs(row.marker.fadeA-.45)<.00001)
 assert(f.rows[2].action.ready and not f.rows[2].marker.shown)
end
B.db.nearbyKeys={'F8'}; check(); assert(not B.action)
B.db.nearbyKeys={}; B.db.nearbySeparateMacro=true; check(); assert(not B.action)
B.db.nearbySeparateMacro=false; auras.player={}; check(); assert(B.action.target=='player')
B.db.nearbyOpacity=.2; refresh(); assert(math.abs(row.marker.fadeA-.18)<.00001)
""")
test('Nearby highlight follows the visible binding row after scrolling',setup+"""
local B=BuffTap; B.db.nearbyKeys={'F8'}
for i=2,8 do B:TrackNearby('nameplate'..i) end
refresh(); local f=B.nearbyFrame; f.scroll:SetValue(2)
assert(f.rows[1].entry.unit=='nameplate3' and B:NearbyBindingRow()==f.rows[1])
assert(f.rows[1].marker.shown and not f.rows[2].marker.shown)
""")

test('Nearby highlight modes and independent class stripes preserve the binding',selected_player+"""
local d=B.db; local other=B.nearbyFrame.rows[2]
assert(d.nearbyClassStripes and d.nearbyHighlight and d.nearbyHighlightMode=='class' and d.nearbyHighlightStrength==.45)
d.nearbyClassStripes=false; refresh()
assert(row.marker.shown and not other.rail.shown and not other.tint.shown)
d.nearbyHighlight=false; refresh()
assert(not row.marker.shown and not row.rail.shown and B:NearbyBindingRow()==row)
d.nearbyClassStripes=true; refresh(); assert(row.rail.shown and not row.marker.shown)
d.nearbyHighlight=true; d.nearbyHighlightMode='custom'; d.nearbyHighlightColor='00ff33'; d.nearbyHighlightStrength=.75; refresh()
assert(row.marker.fadeR==0 and row.marker.fadeG==1 and row.marker.fadeB==.2 and row.marker.fadeA==.75)
RAID_CLASS_COLORS={[row.entry.class]={r=.3,g=.4,b=.5}}
d.nearbyHighlightMode='blue'; B:InitDB(); refresh(); assert(B.db.nearbyHighlightMode=='blue')
d.nearbyHighlightMode='class'; refresh(); assert(row.marker.fadeR==.3 and row.marker.fadeB==.5)
d.nearbyHighlightMode='accent'; d.optionsAccentMode='gold'; refresh()
assert(row.marker.fadeR==B:InterfaceAccent() and B:NearbyBindingRow()==row)
""")
test('Nearby appearance picker cancels and ignores a stale profile callback',selected_player+"""
local info
ColorPickerFrame={SetupColorPickerAndShow=function(_,i) info=i end,GetColorRGB=function() return 0,.5,1 end}
B:Options(); B.options.selectTab(8); B:SetAppearanceView('nearby')
assert(not B.options.nearbyPick:IsShown())
B:VisualSetting('nearbyHighlightMode','custom'); B:UpdateRefinedOptions()
assert(B.options.nearbyPick:IsShown())
B:OpenNearbyPicker(); info.swatchFunc(); assert(B.db.nearbyHighlightColor=='0080ff')
combat=true; info.cancelFunc(); combat=false; assert(B.db.nearbyHighlightColor=='65cfff')
B:OpenNearbyPicker(); B:FinishProfileChange(); info.swatchFunc()
assert(B.db.nearbyHighlightColor=='65cfff')
""")
test('Nearby highlight profile round trip and corrupt settings',selected_player+"""
local d=B.db
d.nearbyHighlightStrength=10; d.nearbyHighlightColor='wrong'; d.nearbyHighlightMode='?'
B:NormalizeVisualOptions()
assert(d.nearbyHighlightStrength==.75 and d.nearbyHighlightColor=='65cfff' and d.nearbyHighlightMode=='class')
d.nearbyHighlight=false; d.nearbyClassStripes=false; d.nearbyHighlightMode='custom'; d.nearbyHighlightColor='102030'
local data=B:ExportSettings()
d.nearbyHighlight=true; d.nearbyClassStripes=true; d.nearbyHighlightMode='blue'; d.nearbyHighlightColor='65cfff'; d.nearbyHighlightStrength=.45
assert(B:ImportSettings(data))
d=B.db
assert(d.nearbyHighlight==false and d.nearbyClassStripes==false and d.nearbyHighlightMode=='custom' and d.nearbyHighlightColor=='102030' and d.nearbyHighlightStrength==.75)
""")

test('Restore Nearby defaults resets both switches, strength, source and custom color',selected_player+"""
B:Options(); B.options.selectTab(8); B:SetAppearanceView('nearby')
local d=B.db
d.nearbyHighlight=false; d.nearbyClassStripes=false; d.nearbyHighlightMode='custom'; d.nearbyHighlightColor='abcdef'; d.nearbyHighlightStrength=.1
local reset=B.options.nearbyResetLook
reset.scripts.OnClick(reset)
if reset.confirmArmed then reset.scripts.OnClick(reset) end
assert(d.nearbyHighlight and d.nearbyClassStripes and d.nearbyHighlightMode=='class' and d.nearbyHighlightColor=='65cfff' and d.nearbyHighlightStrength==.45)
""")

test('Window off blocks Nearby requests',setup+"local B=BuffTap; B.db.nearbyRequests=true; B.db.nearbyEnabled=false; assert(not B:RequestableBuffs({unit='nameplate1',class='MAGE',guid='x'}))")

test('Only a selected fighting player receives a direct Nearby buff',selected_player+'''
UnitAffectingCombat=function(u) return u~='player' end
B.nearbySnapshot=nil; refresh()
local candidates=B:NearbyCandidates(true)
assert(#candidates==1 and candidates[1].guid==UnitGUID('target'))
assert(not B:NearbyRecipientSafe('nameplate1') and B.action.nearbyTarget)
B.button.scripts.PreClick(B.button,'LeftButton',true)
assert(B.button.attrs.type1=='spell' and B.button.attrs.unit=='target')
assert(not B:CardsState().main and sounds==0)
''')
test('Temporary macro targets and unknown combat status give no permission',selected_player+'''
UnitAffectingCombat=function() return true end
B.NearbyTemporaryTarget=function() return true end
assert(#B:NearbyCandidates(true)==0)
B.NearbyTemporaryTarget=function() return false end
UnitAffectingCombat=function() return nil end
assert(#B:NearbyCandidates(true)==0)
''')
