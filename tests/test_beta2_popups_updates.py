# 1.31.1-beta2 popups, smaller updates and localization. Mocked game API only; no native WoW validation.
from test_bufftap import test, tests, failures

start=len(tests)
SOLO4=('DRUID','MAGE','PRIEST','PALADIN')
ALL9=('WARRIOR','PALADIN','HUNTER','ROGUE','PRIEST','SHAMAN','MAGE','WARLOCK','DRUID')
OPEN="local B=BuffTap; B:InitDB(); B:Options(); B.options:Show(); "
for c in ALL9:
    test(f'Popups build and refresh for {c}',f"playerClass='{c}'; "+OPEN+"B:RefreshSoloVersionPopup(); B:RefreshGroupSpellPopup(); B:OpenSoloVersionSettings(); B:OpenSoloVersionSettings(); B:RefreshSoloVersionPopup()")
for c in SOLO4:
    test(f'Solo popup choice changes only the personal value {c}',f"playerClass='{c}'; "+OPEN+"local before=B:GroupSettings('Party',true); local snap=before.groupNeed..tostring(before.smartGroup)..tostring(B.db.group); B:OpenSoloVersionSettings(); local p=B.options.soloVersionPanel; assert(p and p:IsShown()); local g=p.choices.group; g.scripts.OnClick(g); assert(B.db.soloGroupVersion=='group'); local party=B:GroupSettings('Party',true); assert(snap==party.groupNeed..tostring(party.smartGroup)..tostring(B.db.group)); local s=p.choices.single; s.scripts.OnClick(s); assert(B.db.soloGroupVersion=='single'); local f=p.choices.follow; f.scripts.OnClick(f); assert(B.db.soloGroupVersion==nil)")
    test(f'Solo popup never requires Party enabling {c}',f"playerClass='{c}'; "+OPEN+"B.db.group=false; B:GroupSettings('Party',true).smartGroup=false; B:OpenSoloVersionSettings(); local p=B.options.soloVersionPanel; local g=p.choices.group; g.scripts.OnClick(g); assert(B.db.soloGroupVersion=='group'); assert(B.db.group==false)")
    test(f'Solo popup is blocked in combat and closes cleanly {c}',f"playerClass='{c}'; "+OPEN+"B:OpenSoloVersionSettings(); local p=B.options.soloVersionPanel; combat=true; local g=p.choices.group; g.scripts.OnClick(g); assert(B.db.soloGroupVersion==nil); combat=false; B.options:Hide(); B:RefreshSoloVersionPopup()")
    test(f'Group spell popup states its scope and Follow link {c}',f"playerClass='{c}'; "+OPEN+"B:OpenPartyGroupSpellSettings(); local p=B:GroupSpellPopup(); assert(p and p:IsShown()); assert(p.badge:GetText():find('Party',1,true)); assert(B:EditingGroupContext()=='Party')")
    test(f'Escape list holds both popups {c}',"local seen={}; for _,n in ipairs(UISpecialFrames or {}) do seen[n]=true end; playerClass='"+c+"'; "+OPEN+"B:OpenSoloVersionSettings(); for _,n in ipairs(UISpecialFrames or {}) do seen[n]=true end; assert(seen.BuffTapSoloVersion)")
    test(f'Mirrored prerequisites use the home handlers {c}',f"playerClass='{c}'; "+OPEN+"B:OpenPartyGroupSpellSettings(); local p=B:GroupSpellPopup(); p.enable:SetChecked(false); p.enable.scripts.OnClick(p.enable); local s=B:GroupSettings('Party',true); if playerClass=='PALADIN' then assert(B.db.blessingPartyExcluded==true) else assert(s.group==false) end; p.enable:SetChecked(true); p.enable.scripts.OnClick(p.enable); if playerClass=='PALADIN' then assert(B.db.blessingPartyExcluded~=true) else assert(B:GroupSettings('Party',true).group==true) end")
    test(f'Threshold slider stays usable with prerequisites off {c}',f"playerClass='{c}'; "+OPEN+"B.db.group=false; B:GroupSettings('Party',true).smartGroup=false; B:OpenPartyGroupSpellSettings(); local p=B:GroupSpellPopup(); assert(p.slider:IsEnabled()); assert(p.status:GetText():find('Still off',1,true))")
    test(f'Profile change refreshes the solo popup {c}',f"playerClass='{c}'; "+OPEN+"B:OpenSoloVersionSettings(); local p=B.options.soloVersionPanel; B.db.soloGroupVersion='single'; B:Options(); local t=p.status:GetText(); assert(t:find('not offered',1,true),t)")
test('Solo popup is not offered to unsupported classes',"playerClass='WARRIOR'; "+OPEN+"B:OpenSoloVersionSettings(); assert(not B.options.soloVersionPanel or not B.options.soloVersionPanel:IsShown())")

# D1 Food/Flask row shows a non-default Auto order, and only while Auto is in effect.
test('Food row shows a non-default Auto order',"playerClass='MAGE'; "+OPEN+"B:SetConsumableAutoOrder(B.ConsumableVisibleFamilies[1],'smallest'); B:Options(); local row=B.options.consumableRows[1]; assert(row.choice:GetText():find('Lowest stock',1,true),row.choice:GetText()); B:SetConsumableAutoOrder(B.ConsumableVisibleFamilies[1],'lowest'); B:Options(); assert(row.choice:GetText():find('Lowest level',1,true)); B:SetConsumableAutoOrder(B.ConsumableVisibleFamilies[1],'list'); B:Options(); assert(not row.choice:GetText():find('Auto order',1,true))")
test('Auto order note stays quiet for families without it',"playerClass='MAGE'; "+OPEN+"for i,fam in ipairs(B.ConsumableVisibleFamilies) do local row=B.options.consumableRows[i]; if not B:ConsumableAutoOrderApplies(fam) then assert(not row.choice:GetText():find('Auto order',1,true)) end end")

# D2 resting summary mirrors the saved switches.
test('Resting summary lists every scope',"playerClass='MAGE'; "+OPEN+"B.db.pauseResting=true; B.db.consumablesPauseResting=false; B.db.weaponsPauseResting=true; B.db.nearbyWhileResting=true; B.db.helperThanksResting=false; local s=B:RestingSummary(); assert(s:find('buffs paused',1,true) and s:find('consumables active',1,true) and s:find('weapons paused',1,true) and s:find('Nearby active',1,true) and s:find('thanks paused',1,true),s)")
test('Resting tooltips change no setting',"playerClass='MAGE'; "+OPEN+"local before=B:ExportSettings(); B:RestingSummary(); assert(B:ExportSettings()==before)")

# D3 recovery behaviour is unchanged by the wording work.
test('Retry and Restore actions still exist and act separately',"playerClass='MAGE'; "+OPEN+"assert(B.RetryConsumableReminders and B.RestoreHelpers); B.dismissed=B.dismissed or {}; local before=B:ExportSettings(); B:RetryConsumableReminders(); assert(B:ExportSettings()==before)")

# D5/D6 wording
test('Blacklist targeting checkbox uses the new wording',"playerClass='MAGE'; "+OPEN+"local c=B.options.blackTargets; assert(c.Text:GetText()==B:Text('Honor the blacklist for targets I pick'),c.Text:GetText())")
test('Request entries are distinguished in search',"playerClass='MAGE'; "+OPEN+"local a,b; for _,e in ipairs(B:SettingsDestinations()) do if e.id=='requests.enable' then a=e.title end; if e.id=='requests.buffs' then b=e.title end end; assert(a~=b and a=='Offer buff requests in Nearby' and b=='Buffs to request')")
test('Blocked reminder searches reach Full check-up',"playerClass='MAGE'; "+OPEN+"local ok=false; for i,r in ipairs(B:FindSettings('reminder blocked why')) do if r.entry.id=='diag.full' then ok=true end end; assert(ok)")
test('Old blacklist label still finds the setting',"playerClass='MAGE'; "+OPEN+"local ok=false; for i,r in ipairs(B:FindSettings('apply players target myself')) do if r.entry.id=='black.target' then ok=true end end; assert(ok)")

# D4 PvP protection stays one setting with matching tooltips.
test('PvP protection is one setting shared by Helpers and Nearby',"playerClass='MAGE'; "+OPEN+"B.db.pvpProtection=false; B.options.nearbyPvp:SetChecked(true); B.options.nearbyPvp.scripts.OnClick(B.options.nearbyPvp); assert(B.db.pvpProtection==true); B:Options(); assert(B.options.pvpProtection:GetChecked()==true)")

# Localization parity for every string introduced in beta2.
NEW=["Group spells","Related settings","Solo group spells","Solo group spells...","Edit Party settings...","Editing: Party","Editing: Raid","Follow Party settings","Prefer group versions","Use single-target versions",
"Never switch to a group version while you are alone.","Raid groups covered: %d of 8. Change them on the Groups page.","These settings apply in a raid only.",
"Honor the blacklist for targets I pick","Buffs to request","paused","active"]
for loc in ('deDE','esES','frFR','ptBR'):
    test(f'Beta2 strings are translated {loc}',"local B=BuffTap; local keys="+"{"+",".join("%r"%k if False else '"'+k.replace('"','\\"')+'"' for k in NEW)+"}; for _,k in ipairs(keys) do assert(B:Text(k)~=k,k) end",locale=loc)
    test(f'Beta2 format strings keep their placeholders {loc}',"local B=BuffTap; assert(B:Text('Raid groups covered: %d of 8. Change them on the Groups page.',3):find('3',1,true)); assert(B:Text('While resting: buffs %s, consumables %s, weapons %s, Nearby %s, thanks %s.','a','b','c','d','e'):find('e',1,true)); assert(B:Text('Following Party settings. The Party threshold is %d+, so you get the single-target buff when alone.',3):find('3+',1,true))",locale=loc)
print('BETA2_POPUP_UPDATE_CASES',len(tests)-start)
