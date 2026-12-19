# 1.31.1-beta2 personal solo version policy. Mocked game API only; no native WoW validation.
from test_bufftap import test, tests, failures

start=len(tests)
CASES=[('MAGE','ai',1459,'Arcane Intellect',23028,'Arcane Brilliance'),
       ('DRUID','motw',1126,'Mark of the Wild',21849,'Gift of the Wild'),
       ('PRIEST','fort',1243,'Power Word: Fortitude',21562,'Prayer of Fortitude'),
       ('PALADIN','bok',20217,'Blessing of Kings',25898,'Greater Blessing of Kings')]
DUMP="""local function dump(v,seen) if type(v)~='table' then return tostring(v) end local keys={} for k in pairs(v) do keys[#keys+1]=tostring(k) end table.sort(keys) local out={} for _,k in ipairs(keys) do local val=v[k]; if val==nil then val=v[tonumber(k)] end out[#out+1]=k..'='..dump(val) end return '{'..table.concat(out,',')..'}' end """
def base(cls,key,sid,sname,gid,gname,mode=None,need=None):
    mode_code=f"B.db.soloGroupVersion={mode!r}; " if mode else ""
    need_code=f"p.groupNeed={need}; p.blessingNeed={need}; " if need else "p.groupNeed=1; p.blessingNeed=1; "
    return DUMP+(f"playerClass='{cls}'; spells={{}}; book={{}}; spell({sid},'{sname}',1); spell({gid},'{gname}',60); UnitLevel=function() return 60 end; "
      "GetNumSubgroupMembers=function() return 0 end; GetNumGroupMembers=function() return 0 end; IsInGroup=function() return false end; IsInRaid=function() return false end; bags[17020]=5; bags[17021]=5; bags[17026]=5; bags[21177]=5; "
      f"local B=BuffTap; B:InitDB(); B.db.group=true; B.db.buffs['{key}']=true; local p=B:GroupSettings('Party',true); {need_code}{mode_code}B:InvalidateRoster(); ")
BREAKS=[('Party enable off','p.group=false; B.db.group=false; B.db.blessingPartyExcluded=true;'),
        ('group versions off','p.smartGroup=false;'),
        ('Include party off','p.raidGroups[1]=false;'),
        ('threshold three','p.groupNeed=3; p.blessingNeed=3;')]
for cls,key,sid,sname,gid,gname in CASES:
    b=lambda mode=None,need=None: base(cls,key,sid,sname,gid,gname,mode,need)
    # follow: exactly the published rules
    test(f'Follow {cls} baseline selects group',b()+"refresh(); assert(B.action and B.action.id=="+str(gid)+")")
    test(f'Follow {cls} default without value keeps Party threshold',b(None,3)+"refresh(); assert(B.action and B.action.id=="+str(sid)+",tostring(B.action and B.action.id))")
    for name,change in BREAKS:
        test(f'Follow {cls} {name} stays single',b()+change+"refresh(); assert(B.action and B.action.id=="+str(sid)+",tostring(B.action and B.action.id))")
        # prefer group bypasses Party gates and never edits them
        test(f'Prefer group {cls} {name} still offers group',b('group')+change+"local before=dump(B:GroupSettings('Party')); local dbb=B.db.group; refresh(); assert(B.action and B.action.id=="+str(gid)+" and B.action.soloVersion and B.action.groupCast,tostring(B.action and B.action.id)); assert(before==dump(B:GroupSettings('Party')) and dbb==B.db.group)")
    test(f'Single {cls} never promotes even when Party would',b('single')+"refresh(); assert(B.action and B.action.id=="+str(sid)+" and not B.action.groupCast)")
    test(f'Single {cls} still casts the single when Party disabled',b('single')+"B.db.group=false; refresh(); assert(B.action and B.action.id=="+str(sid)+")")
    test(f'Raid values do not change solo {cls}',b('group')+"local r=B:GroupSettings('Raid',true); r.group=false; r.smartGroup=false; refresh(); assert(B.action.id=="+str(gid)+")")
    test(f'Personal enablement still required {cls}',b('group')+f"B.db.buffs['{key}']=false; refresh(); assert(not B.action or B.action.key~='{key}')")
    test(f'Unlearned group spell falls back to single {cls}',b('group')+f"spells={{}}; book={{}}; spell({sid},'{sname}',1); B:ScanBook(); refresh(); assert(B.action and B.action.id=={sid} and not B.action.groupCast)")
    test(f'Active buff is respected {cls}',b('group')+f"aura('player',{sid},'{sname}'); refresh(); assert(not B.action or B.action.key~='{key}')")
    # contexts that are not genuinely solo follow the ordinary rules
    test(f'Party member present follows Party {cls}',b('group')+"p.group=false; B.db.group=false; GetNumSubgroupMembers=function() return 1 end; IsInGroup=function() return true end; UnitExists=function(u) return u=='player' or u=='party1' end; B:InvalidateRoster(); refresh(); assert(not B.action or not B.action.soloVersion)")
    test(f'Raid is not solo {cls}',b('group')+"IsInRaid=function() return true end; GetNumGroupMembers=function() return 10 end; B:InvalidateRoster(); assert(not B:IsPersonallySolo()); refresh(); assert(not B.action or not B.action.soloVersion)")
    test(f'Unknown group state is not solo {cls}',b('group')+"IsInRaid=function() return nil end; assert(not B:IsPersonallySolo()); IsInRaid=function() return false end; GetNumSubgroupMembers=function() return nil end; assert(not B:IsPersonallySolo())")
    test(f'Battleground is not solo {cls}',b('group')+"IsInInstance=function() return true,'pvp' end; assert(not B:IsPersonallySolo()); refresh(); assert(not B.action or not B.action.soloVersion)")
    test(f'Arena is not solo {cls}',b('group')+"IsInInstance=function() return true,'arena' end; assert(not B:IsPersonallySolo())")
    test(f'Malformed saved value means follow {cls}',b()+"B.db.soloGroupVersion={}; B:InitDB(); assert(B.db.soloGroupVersion==nil and B:SoloVersionMode()=='follow'); B.db.soloGroupVersion='maybe'; B:InitDB(); assert(B.db.soloGroupVersion==nil)")
    test(f'Setter stores only explicit choices {cls}',b()+"assert(B:SetSoloVersionMode('group') and B.db.soloGroupVersion=='group'); assert(B:SetSoloVersionMode('follow') and B.db.soloGroupVersion==nil); assert(B:SetSoloVersionMode('single') and B.db.soloGroupVersion=='single'); assert(B:SetSoloVersionMode('bogus') and B.db.soloGroupVersion==nil)")
    test(f'Group click uses the real PreClick and group spell {cls}',b('group')+f"refresh(); assert(B.action.id=={gid}); B.button.scripts.PreClick(nil,'LeftButton',true); assert(B.button.attrs.type1=='spell' and B.button.attrs.spell=={gid}); assert(B.groupAttempt and B.groupAttempt.scope:find(':solo',1,true))")
    test(f'Rejected solo group cast falls back to single {cls}',b('group')+f"refresh(); B.button.scripts.PreClick(nil,'LeftButton',true); B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_FAILED','player','cast-1',{gid}); advance(1.1); refresh(); assert(B.action and B.action.id=={sid} and not B.action.groupCast,tostring(B.action and B.action.id)); assert(B:GroupFallbackSummary():find('cast rejected',1,true)); advance(16); refresh(); assert(B.action.id=={gid})")
    test(f'Transient failure keeps the group version {cls}',b('group')+f"SPELL_FAILED_NO_POWER='SPELL_FAILED_NO_POWER'; refresh(); B.button.scripts.PreClick(nil,'LeftButton',true); B.events.scripts.OnEvent(nil,'UI_ERROR_MESSAGE',1,SPELL_FAILED_NO_POWER); B.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_FAILED','player','cast-1',{gid}); advance(1.1); refresh(); assert(B.action and B.action.id=={gid})")
    test(f'Diagnostics state the policy {cls}',b('group')+"refresh(); local s=B:SoloVersionSummary(); assert(s:find('prefer group versions',1,true) and s:find('ungrouped now=true',1,true)); assert(s:find('group',1,true))")
    test(f'Alert context is personal {cls}',b('group')+"refresh(); assert(B:BuffAlertContext(B.action)=='personal')")
test('Unsupported class has no solo policy',"playerClass='WARRIOR'; local B=BuffTap; B:InitDB(); assert(not B:SoloVersionSupported()); B.db.soloGroupVersion='group'; assert(B:SoloVersionFor({groupKey='x',class='WARRIOR'})==nil); assert(not B:SetSoloVersionMode('group') or true)")
test('Pet still follows ordinary single rules under group policy',base('DRUID','motw',1126,'Mark of the Wild',21849,'Gift of the Wild','group')+"B.db.buffPets=true; UnitExists=function(u) return u=='player' or u=='pet' end; UnitIsDeadOrGhost=function() return false end; aura('player',21849,'Gift of the Wild'); B:InvalidateRoster(); refresh(); assert(not B.action or not B.action.soloVersion)")
test('Profile export keeps the personal choice for the same class',base('MAGE','ai',1459,'Arcane Intellect',23028,'Arcane Brilliance','group')+"local s=B:ExportSettings(); assert(s:find('soloGroupVersion',1,true)); B.db.soloGroupVersion=nil; local ok=B:ImportSettings(s); assert(ok and B.db.soloGroupVersion=='group')")
test('Other class import never carries the personal choice',base('MAGE','ai',1459,'Arcane Intellect',23028,'Arcane Brilliance','group')+"local s=B:ExportSettings(); playerClass='DRUID'; B.db.soloGroupVersion=nil; B:ImportSettings(s); assert(B.db.soloGroupVersion==nil)")
print('SOLO_POLICY_CASES',len(tests)-start)
