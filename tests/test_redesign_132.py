from test_bufftap import test
# 1.32 redesign: essentials first, More options for fine-tuning, calmer tooltips and sliders.
CLOSED="BuffTap.db.moreOptions=nil; "
test('Closed pages keep feature switches and hide only fine-tuning',CLOSED+"""
local B=BuffTap; B:Options(); local f=B.options
assert(f.combatExpiry.shown~=false and f.bgRecovery.shown~=false,'feature switches stay visible')
assert(f.buffMoreToggle==nil,'My buffs has nothing to hide, so no More options bar')
assert(f.classSetup:GetParent()~=f.buffContent and f.classSetup:GetText()=='Run initial setup','setup walkthrough lives on Diagnostics')
local row=f.consumableRows[1]; assert(row.location==nil and row.threshold.shown and f.consumeMoreToggle==nil,'consumables show refresh and use top setup pills')
assert(f.consumableRestPause.shown,'resting pause always visible')
assert(f.consumablesEnable.shown~=false,'master switch never hidden')
""")
test('Weapon timing is always visible, no More options bar',CLOSED+"""
local B=BuffTap; B:Options(); local f=B.options
assert(f.weaponTiming.shown and f.weaponRestPause.shown and f.weaponMoreToggle==nil)
""")
test('Keybind and Click explain themselves separately',"""
local B=BuffTap; B:Options(); local row=B.options.consumableRows[1]
assert(row.auto.searchTitle=='Keybind' and row.manual.searchTitle=='Click')
""")
test('Tooltips close when the owner leaves the pointer without an OnLeave',"""
local made={}; local old=CreateFrame; CreateFrame=function(...) local fr=old(...); made[#made+1]=fr; return fr end
local B=BuffTap; local T=B.OptionsTheme; local owner=CreateFrame('Frame'); local over=true
owner.IsMouseOver=function() return over end; owner.IsVisible=function() return true end
local hidden=false; GameTooltip.IsOwned=function(_,o) return o==owner and not hidden end; local oldHide=GameTooltip.Hide; GameTooltip.Hide=function(...) hidden=true; if oldHide then return oldHide(...) end end
T.Tooltip(owner,'t','b'); assert(not hidden)
local watcher; for _,fr in ipairs(made) do if fr.scripts and fr.scripts.OnUpdate then watcher=fr end end
over=false
assert(watcher,'watcher created'); watcher.scripts.OnUpdate(watcher,.02); assert(not hidden,'a brief gap keeps the tooltip')
over=true; watcher.scripts.OnUpdate(watcher,.02); over=false; watcher.scripts.OnUpdate(watcher,.05); assert(not hidden,'coming back resets the gap')
watcher.scripts.OnUpdate(watcher,.05); assert(hidden,'scrolled away: tooltip hidden')
""")
test('Reset to Solo is a link at the end of the status line, only when customized',"""
local B=BuffTap; B:Options(); local g=B.contextControls.buffs
g.buttons.party.scripts.OnClick(); assert(not g.reset.shown)
B:SetSituationValue('party','buffs','seconds',90); assert(g.reset.shown and g.status.text=='Party has its own changes.')
g.reset.scripts.OnClick(g.reset); assert(B:SituationValues('party','buffs')==nil and not g.reset.shown)
""")

# Party and Raid copies retired: one set of choices, with a "when" choice for weapons and consumables.
test('Setup tabs are gone unless older Party or Raid changes exist',"""
local B=BuffTap; B:Options(); local g=B.contextControls
assert(not g.weapons.buttons.party.shown and not g.weapons.buttons.solo.shown and not g.consumables.buttons.raid.shown,'no tabs on Weapons or Consumables')
assert(g.buffs.buttons.solo.shown and g.buffs.buttons.solo:GetText()=='Buffs' and not g.buffs.buttons.party.shown,'My buffs keeps Buffs and Class helpers only')
B.db.situationSettings.raid.weapons={weaponSeconds=120}; B:Options()
assert(g.weapons.buttons.raid.shown and g.weapons.buttons.solo:GetText()=='Solo','older raid changes bring the tabs back')
g.weapons.buttons.raid.scripts.OnClick(g.weapons.buttons.raid); assert(B:EditorContext('weapons')=='raid' and g.weapons.reset.shown)
g.weapons.reset.scripts.OnClick(g.weapons.reset)
assert(B:SituationValues('raid','weapons')==nil and B:EditorContext('weapons')=='solo' and not g.weapons.buttons.raid.shown,'reset returns to one set of choices')
""")
test('Weapons and consumables can remind in any group or raids only',"""
local B=BuffTap; IsInGroup=function() return false end
assert(B:LocationPause('everywhere')==nil)
assert(B:LocationPause('groups')=='paused while solo' and B:LocationPause('raids')=='paused outside raids')
IsInGroup=function() return true end
assert(B:LocationPause('groups')==nil and B:LocationPause('raids')=='paused outside raids')
IsInRaid=function() return true end
assert(B:LocationPause('raids')==nil)
B.db.itemLocationsMigrated=nil; B.db.weaponReminder=true; B.db.weaponLocation='raids'; B:InitDB()
assert(B.db.weaponLocation=='everywhere' and not B.db.weaponReminder and B.db.itemSetups.weapons.raids.weaponReminder==true,'legacy weaponLocation migrates once into Raids only tab')
B.db.weaponLocation='nonsense'; B:InitDB(); assert(B.db.weaponLocation=='everywhere')
IsInRaid=function() return false end; IsInGroup=function() return false end; B.situationDirty=true; B:SyncSituation()
assert(not B:Preference('weaponReminder'))
IsInRaid=function() return true end; B:SyncSituation(); assert(B:Preference('weaponReminder'))
B:Options(); assert(B.contextControls.weapons.setupButtons.raids:GetText()=='Raids only')
""")

test('Older Party and Raid copies are cleared once and set aside',"""
local B=BuffTap; B.db.situationsRetired=nil; B.db.situationSettings.raid.buffs={seconds=60}; B:InitDB()
assert(B:SituationValues('raid','buffs')==nil and B.db.situationsRetired==1 and B.db.situationRetiredBackup.raid.buffs.seconds==60)
B.db.situationSettings.party.weapons={weaponSeconds=90}; B:InitDB()
assert(B:SituationValues('party','weapons').weaponSeconds==90,'only once: later Party data (an imported profile) is left for Reset to Solo')
""")
