from test_bufftap import test

SETUP = '''
local B=BuffTap
B.db.nearbyRequests=true; B.db.nearbyEnabled=true; B.db.groupRequests=true
B.db.requestBuffs={bok=true,bom=true,bow=true}
IsInGroup=function() return true end; IsInRaid=function() return false end
GetNumSubgroupMembers=function() return 2 end
local oldClass=UnitClass
UnitClass=function(u) if u=='party1' or u=='nameplate1' then return 'Paladin','PALADIN' end return oldClass(u) end
local sent=0; SendChatMessage=function(text) sent=sent+1; lastMessage=text end
'''

for scope, unit in [('group','party1'),('nearby','nameplate1')]:
    prefix=SETUP+f"local entry={{unit='{unit}',guid=UnitGUID('{unit}'),class='PALADIN'}}; "
    for mask in range(8):
        code=prefix
        for bit,(key,spell,name) in enumerate([('bok',20217,'Blessing of Kings'),('bom',19740,'Blessing of Might'),('bow',19742,'Blessing of Wisdom')]):
            if mask & (1<<bit): code+=f"aura('player',{spell},'{name}'); "
        expected=3-mask.bit_count()
        code+=f"local list=B:RequestableBuffs(entry,'{scope}'); assert((list and #list or 0)=={expected}); "
        for bit,key in enumerate(['bok','bom','bow']):
            if mask & (1<<bit): code+=f"for _,def in ipairs(list or {{}}) do assert(def.key~='{key}') end; "
        test(f'{scope} blessing requests exclude exactly active effects mask {mask}',code)
    test(f'{scope} blessing request retains per-player 180 second cooldown',prefix+f"assert(B:RequestBuffFrom(entry,'{scope}') and sent==1); aura('player',20217,'Blessing of Kings'); advance(179); assert(not B:RequestBuffFrom(entry,'{scope}') and sent==1); advance(1); assert(B:RequestBuffFrom(entry,'{scope}') and sent==2)")
    test(f'{scope} blessing request honors explicit disabled choice',prefix+f"B.db.requestBuffs.bow=false; local list=B:RequestableBuffs(entry,'{scope}'); assert(#list==2); for _,def in ipairs(list) do assert(def.key~='bow') end")
    test(f'{scope} greater blessing satisfies its own request only',prefix+f"aura('player',25898,'Greater Blessing of Kings'); local list=B:RequestableBuffs(entry,'{scope}'); assert(#list==2); for _,def in ipairs(list) do assert(def.key~='bok') end")
    test(f'{scope} blessing cooldown does not block another player',prefix+f"assert(B:RequestBuffFrom(entry,'{scope}')); B.nearbyRequested[entry.guid]=GetTime(); entry.guid='different'; local guid=UnitGUID; UnitGUID=function(u) return u==entry.unit and entry.guid or guid(u) end; assert(B:RequestBuffFrom(entry,'{scope}') and sent==2)")

if __name__=='__main__':
    import test_bufftap as results
    print('BLESSING_REQUESTS',len(results.tests),'PASS',len(results.failures),'FAIL')
    if results.failures: raise SystemExit(1)
