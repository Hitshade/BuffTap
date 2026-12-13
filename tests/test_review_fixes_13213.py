from lupa.lua51 import LuaRuntime
from test_bufftap import test,tests,ROOT,ADDON
from test_cleanse import S
from test_revive import R

# 1.32.13: fixes from the 2026-12-13 Claude + GPT parallel reviews.
ev=lambda e,u=None: "B.events.scripts.OnEvent(nil,'%s'%s); "%(e,(",'"+u+"'") if u else "")
B="local B=BuffTap; "
ready="local b=B.button; b.secure=true; b:SetAttribute('state-safety','ready'); b.secure=false; "

# Secure button lifecycle -------------------------------------------------------------
test('Combat end waits for the driver, then rearms on ready without another event',B+
 "refresh(); assert(B.action); combat=true; safety('blocked'); "+ev('PLAYER_REGEN_DISABLED')+
 "combat=false; "+ev('PLAYER_REGEN_ENABLED')+
 "assert(not B.action and B.reason=='secure safety state not ready' and B.button.attrs.type1==nil and next(bindings)==nil); "+
 ready+"advance(.1); assert(B.action and B.button.attrs.spell==B.action.id and next(bindings))")
test('A blocked state out of combat (mounted) never arms and rearms on ready',B+
 "refresh(); assert(B.action); B.button.attrs['state-safety']='blocked'; refresh(); "
 "assert(not B.action and B.button.attrs.type1==nil and next(bindings)==nil); "+ready+"advance(.1); assert(B.action)")
test('A missing safety state is not treated as ready',B+
 "refresh(); assert(B.action); B.button.attrs['state-safety']=nil; refresh(); assert(not B.action and next(bindings)==nil)")
test('A rejected state driver leaves the button unarmed, then setup retries',B+
 "local old=RegisterStateDriver; RegisterStateDriver=function() return false end; bindings={}; B.button=nil; B.buttonReady=nil; refresh(); "
 "assert(B.setupError=='secure state registration failed' and not B.action and next(bindings)==nil); "
 "RegisterStateDriver=old; advance(1.1); assert(not B.setupError and B.action and B.button.attrs['state-safety']=='ready')")
test('A one-shot binding cleanup error is retried instead of disabling the session',B+
 "refresh(); assert(B.action); local old=ClearOverrideBindings; ClearOverrideBindings=function() error('busy') end; B:Commit(nil,'test'); refresh(); "
 "assert(not B.action and B.bindingError and not B.setupError and B.button.attrs.type1==nil); "
 "ClearOverrideBindings=old; advance(2.5); assert(B.action and not B.bindingError and next(bindings))")
test('Queue buttons rearm when their driver reports ready',B+
 "B.db.buffQueue=true; refresh(); local q=_G.BuffTapQueueButton1; assert(q and q.shown); q.attrs['state-safety']='blocked'; B:Refresh(); assert(not q.shown); "
 "q.secure=true; q:SetAttribute('state-safety','ready'); q.secure=false; advance(.1); assert(q.shown and q.attrs.spell)")

# Cleanse: Never cleanse is enforced at the spell level --------------------------------
PRIEST="playerClass='PRIEST'; spell(552,'Abolish Disease'); spell(528,'Cure Disease'); spell(527,'Dispel Magic'); B.bookDirty=true; "
test('Never cleanse blocks Cure Disease while Mutating Injection shares the disease type',S+PRIEST+
 "debuff('player',28169,'Mutating Injection','Disease',10); debuff('player',99,'Plague','Disease',20); refresh(); assert(not (B.action and B.action.source=='cleanse'))")
test('A protected disease does not block an unrelated magic dispel',S+PRIEST+
 "debuff('player',28169,'Mutating Injection','Disease',10); debuff('player',77,'Polymorph','Magic',20); refresh(); assert(B.action and B.action.source=='cleanse' and B.action.id==527)")
test('Paladin Cleanse is vetoed when it could also remove a protected disease',S+
 "playerClass='PALADIN'; spell(4987,'Cleanse'); spell(1152,'Purify'); B.bookDirty=true; debuff('player',28169,'Mutating Injection','Disease',10); debuff('player',77,'Polymorph','Magic',20); refresh(); assert(not (B.action and B.action.source=='cleanse'))")
test('A user Never cleanse entry vetoes the shared removal spell at click time',S+PRIEST+
 "debuff('player',99,'Plague','Disease',20); refresh(); assert(B.action and B.action.source=='cleanse'); "
 "debuff('player',1234,'Volatile Infection','Disease',20); B:SetCleanseNever('volatile infection',true); B.button.scripts.PreClick(nil,'LeftButton',false); assert(not (B.action and B.action.source=='cleanse'))")
test('An unreadable harmful record fails the cleanse scan closed',S+
 "debuffs.player={{secret=true}}; debuff('player',3396,'Corrosive Poison','Poison',20); refresh(); assert(not (B.action and B.action.source=='cleanse') and B.cleanseIncomplete=='player')")
for field in ('dispelName','spellId'):
    test('A restricted harmful aura '+field+' disarms an offered cleanse at click time',S+PRIEST+
     "debuff('player',99,'Plague','Disease',20); refresh(); assert(B.action and B.action.source=='cleanse'); "
     "debuff('player',28169,'Mutating Injection','Disease',10); debuffs.player[2]."+field+"={secret=true}; "
     "B.button.scripts.PreClick(nil,'LeftButton',true); assert(not B.action and not B.button.attrs.type1); "
     "refresh(); assert(not (B.action and B.action.source=='cleanse') and B.cleanseIncomplete=='player')")
test('A public nil dispel type does not block removing another aura',S+PRIEST+
 "debuff('player',99,'Plague','Disease',20); debuff('player',78,'Untyped effect',nil,20); "
 "refresh(); assert(B.action and B.action.source=='cleanse')")
test('Cleanse selection errors are recorded for diagnostics',S+
 "B.SelectCleanse=function() error('boom') end; refresh(); assert(B.maintenanceErrors and B.maintenanceErrors.cleanse:find('boom',1,true)); "
 "local found=false; for _,line in ipairs(B:DiagnosticsLines()) do if line:find('cleanse selection error',1,true) then found=true end end; assert(found)")

# Resurrection --------------------------------------------------------------------------
test('An enemy corpse never takes the resurrection reminder, even with unknown range',R+
 "dead.party1=nil; dead.target=true; UnitInParty=function() return false end; local oe=UnitExists; UnitExists=function(u) return u=='target' or oe(u) end; "
 "C_Spell.IsSpellInRange=function() return nil end; UnitCanAssist=function(_,u) return u~='target' end; refresh(); assert(not (B.action and B.action.source=='revive')); "
 "UnitCanAssist=function() return true end; refresh(); assert(B.action and B.action.source=='revive' and B.action.target=='target')")
test('In-combat health storms do no resurrection work',R+
 "local calls=0; local k=B.CanRevive; B.CanRevive=function(...) calls=calls+1; return k(...) end; combat=true; "
 "for i=1,200 do "+ev('UNIT_HEALTH','party1')+"end; assert(calls==0 and B.reviveDeathStates==nil); combat=false")
test('Unchanged health events skip the spellbook and reuse the saved state',R+
 "dead.party1=false; "+ev('UNIT_HEALTH','party1')+"local saved=B.reviveDeathStates.party1; local calls=0; local k=B.CanRevive; B.CanRevive=function(...) calls=calls+1; return k(...) end; "
 "for i=1,100 do "+ev('UNIT_HEALTH','party1')+"end; assert(calls==0); dead.party1=true; "+ev('UNIT_HEALTH','party1')+"assert(calls==1 and B.reviveDeathStates.party1==saved and saved.dead==true)")

# Buff pets -----------------------------------------------------------------------------
test('A newly summoned party pet joins a warm roster on its own event',B+
 "B.db.group=true; B.db.buffPets=true; GetNumSubgroupMembers=function() return 1 end; IsInRaid=function() return false end; "
 "local pets={}; local oe=UnitExists; UnitExists=function(u) if u=='partypet1' then return pets[u]==true end return u=='party1' or oe(u) end; "
 "local function has() for _,e in ipairs(B:Roster()) do if e.unit=='partypet1' then return true end end end; "
 "assert(not has()); pets.partypet1=true; assert(not has(),'roster still warm'); "
 "B.petRosterEvents.scripts.OnEvent(nil,'UNIT_PET','party1'); assert(B.rosterCache==nil and has())")
test('Pet events are ignored while Buff pets is off',B+
 "B.db.buffPets=false; B:Roster(); local rc=B.rosterCache; B.petRosterEvents.scripts.OnEvent(nil,'UNIT_PET','party1'); assert(B.rosterCache==rc)")

# Event hot paths -----------------------------------------------------------------------
test('Unrelated UNIT_FLAGS updates keep the roster; a PvP change still invalidates it',B+
 "B.db.pvpProtection=true; GetNumSubgroupMembers=function() return 1 end; local oe=UnitExists; UnitExists=function(u) return u=='party1' or oe(u) end; "
 "local n=0; local inv=B.InvalidateRoster; B.InvalidateRoster=function(...) n=n+1; return inv(...) end; "
 "for i=1,51 do "+ev('UNIT_FLAGS','party1')+"end; assert(n==1,n); UnitIsPVP=function(u) return u=='party1' end; "+ev('UNIT_FLAGS','party1')+"assert(n==2)")
test('Unreadable PvP state always counts as a change',B+
 "B.db.pvpProtection=true; local n=0; local inv=B.InvalidateRoster; B.InvalidateRoster=function(...) n=n+1; return inv(...) end; "
 "UnitIsPVP=function() error('restricted') end; for i=1,3 do "+ev('UNIT_FLAGS','party1')+"end; assert(n==3)")
test('A cooldown update without GCD evidence is debounced, not refreshed in the event',B+
 "refresh(); assert(B.action); B:ResetStats(); "+ev('SPELL_UPDATE_COOLDOWN')+"assert(B.stats.refreshes==0 and B.inCooldownEvent==nil); advance(.2); assert(B.stats.refreshes>0)")
test('Group aura storms coalesce on a longer debounce; own auras stay quick',B+
 "B.db.group=true; refresh(); B:ResetStats(); for i=1,40 do "+ev('UNIT_AURA','party1')+"end; advance(.1); assert(B.stats.refreshes==0); advance(.15); assert(B.stats.refreshes==1); "
 "B:ResetStats(); "+ev('UNIT_AURA','player')+"advance(.08); assert(B.stats.refreshes==1)")

# Profiles ------------------------------------------------------------------------------
test('Reset everything resets an own profile in place without orphans',B+
 "local name=B.profileDB:GetCurrentProfile(); local before=#B:ProfileNames(); B.db.size=99; "
 "assert(B:ResetEverything()); assert(B:ResetEverything()); assert(#B:ProfileNames()==before and B.profileDB:GetCurrentProfile()==name and B.db.size==64)")
test('Reset everything still detaches from a shared profile',B+
 "local name=B.profileDB:GetCurrentProfile(); B.profileDB.sv.profileKeys['Other - Realm']=name; assert(B:ResetEverything()); "
 "assert(B.profileDB:GetCurrentProfile()~=name and B.profileDB.sv.profiles[name]~=nil)")

# Localization --------------------------------------------------------------------------
ROGUE="local B=BuffTap; playerClass='ROGUE'; spells={}; book={}; spell(8679,'Instant Poison'); equipWeapon(16,9001); refresh(); "
for loc in ('deDE','frFR','ruRU','zhCN','koKR'):
    test('Weapon reminder labels are translated '+loc,ROGUE+
     "local a=B.action; assert(a and a.source=='weapon-reminder'); "
     "assert(a.targetName==B:Text('%s • manual',B:Text('Main hand')) and a.targetName~='Main hand • manual'); "
     "assert(a.name==B:Text('Poison missing') and a.name~='Poison missing'); assert(B:Text(a.reason)~=a.reason); "
     "assert(B.button.label.text==a.targetName); local s=B:WeaponReminderSummary(true); assert(not s:find('missing',1,true) and not s:find('Main hand',1,true),s); "
     "assert(B:WeaponReminderSummary():find('Main hand',1,true))",locale=loc)

# A CJK language whose font this client cannot load is refused and never applied.
def cold(client,choice,body):
    lua=LuaRuntime(unpack_returned_tuples=True); lua.execute((ROOT/'tests/mock.lua').read_text(encoding='utf-8'))
    lua.execute("GetLocale=function() return '"+client+"' end; BuffTapProfiles=nil; BuffTapDB=nil; "
      "local cf=CreateFont; CreateFont=function(...) local f=cf(...); local set=f.SetFont; f.SetFont=function(s,p,...) if type(p)=='string' and (p:find('ARKai',1,true) or p:find('2002',1,true) or p:find('bHEI',1,true) or p:find('blei',1,true)) then return false end return set(s,p,...) end; return f end")
    ns=lua.table()
    for name in (ADDON/'BuffTap.toc').read_text(encoding='utf-8').splitlines():
        if name.strip().endswith('.lua'): lua.execute((ADDON/name.strip()).read_text(encoding='utf-8-sig'),'BuffTap',ns)
    lua.execute("BuffTapProfiles={global={languageOverride='"+choice+"'}}; BuffTap.events.scripts.OnEvent(nil,'ADDON_LOADED','BuffTap')")
    lua.execute(body)
for name,client,choice,body in [
 ('Saved CJK choice without its font falls back to the game language','enUS','zhCN',
  "local B=BuffTap; assert(B.locale=='enUS' and B.languageFontFallback=='zhCN' and B:LanguagePreference()=='zhCN')"),
 ('Picker marks and refuses a CJK language this client cannot draw','enUS','auto',
  "local B=BuffTap; local by={}; for _,c in ipairs(B:LanguageChoices()) do by[c.key]=c.name end; assert(by.koKR:find('font unavailable',1,true) and not by.frFR:find('font',1,true)); "
  "local ok,why=B:SetLanguagePreference('koKR'); assert(ok==false and why=='font unavailable' and B:LanguagePreference()=='auto'); assert(B:SetLanguagePreference('ruRU'))"),
 ('Gameplay fonts follow a Cyrillic addon language on a Latin client','enUS','ruRU',
  "local B=BuffTap; assert(B.locale=='ruRU' and B:GameplayFontPath():find('Inter',1,true))"),
 ('Gameplay fonts keep the client font when languages match','deDE','auto',
  "local B=BuffTap; assert(B.locale=='deDE' and B:GameplayFontPath()==(STANDARD_TEXT_FONT or 'Fonts\\\\FRIZQT__.TTF'))"),
]:
    cold(client,choice,body); print('PASS',name); tests.append(name)
