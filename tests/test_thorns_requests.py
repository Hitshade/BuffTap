from test_bufftap import test,ROOT

# Thorns can be requested from a Druid like the party coverage buffs. It is not a party coverage buff.
NEARBY=(ROOT/'tests/test_nearby.py').read_text().split('setup="""',1)[1].split('"""',1)[0]
SETUP=NEARBY+'''
playerClass='PALADIN'; local B=BuffTap
B.db.nearbyEnabled=true; B.db.nearbyRequests=true; B.db.nearbyProviderSort=true; B.db.nearbyShowAll=false; B.db.nearbyBuffing=false
local oc=UnitClass; UnitClass=function(u) if u=='nameplate1' then return 'Druid','DRUID' end return oc(u) end
auras.player={}; aura('player',9885,'Mark of the Wild'); B:SyncNearby(); B:SeedNearby(); B:InvalidateAura()
sent={}; SendChatMessage=function(text,channel,_,target) sent[#sent+1]={text=text,channel=channel,target=target} end
function druid() return {unit='nameplate1',guid=UnitGUID('nameplate1'),class='DRUID'} end
function keys(list) local t={} for _,d in ipairs(list or {}) do t[d.key]=true end return t end
function listed() B.nearbySnapshot=nil; B.nearbyNeedCache={}; for _,e in ipairs(B:NearbyPlayers()) do if e.unit=='nameplate1' then return e end end end
'''

test('Thorns is a requestable buff in catalog order, after Mark of the Wild',"local B=BuffTap; local l=B:RequestDefinitions(); assert(#l==9 and l[1].key=='motw' and l[2].key=='thorns')")
test('Thorns stays out of the party coverage list',"for _,d in ipairs(BuffTap:CoverageDefinitions()) do assert(d.key~='thorns') end")
test('A Paladin missing only Thorns can request it from a nearby Druid',SETUP+"local k=keys(B:RequestableBuffs(druid())); assert(k.thorns and not k.motw)")
test('A Druid who could give only Thorns appears as a potential provider',SETUP+"local e=listed(); assert(e and e.requestProvider and #e.actions==0)")
test('Active Thorns is not requested and removes the provider row',SETUP+"aura('player',9910,'Thorns'); B:InvalidateAura('player'); assert(not B:RequestableBuffs(druid())); assert(not listed())")
test('Lower-rank Thorns already on you is not requested again',SETUP+"aura('player',467,'Thorns'); B:InvalidateAura('player'); assert(not B:RequestableBuffs(druid()))")
test('Thorns request whispers the buff name once and keeps the cooldown',SETUP+"assert(B:RequestBuffFrom(druid(),'nearby')); assert(#sent==1 and sent[1].channel=='WHISPER' and sent[1].text:find('Thorns',1,true)); assert(not B:RequestBuffFrom(druid(),'nearby') and #sent==1)")
test('Unticking Thorns stops its requests',SETUP+"B.db.requestBuffs.thorns=false; assert(not B:RequestableBuffs(druid())); assert(not listed())")
test('Thorns is offered by default only to classes it targets',SETUP+"playerClass='MAGE'; B.db.requestBuffs={}; assert(not keys(B:RequestableBuffs(druid())).thorns); B.db.requestBuffs.thorns=true; assert(keys(B:RequestableBuffs(druid())).thorns); playerClass='WARRIOR'; B.db.requestBuffs={}; assert(keys(B:RequestableBuffs(druid())).thorns)")
test('Thorns is never requested in combat',SETUP+"combat=true; assert(not B:RequestableBuffs(druid())); assert(not B:RequestBuffFrom(druid(),'nearby') and #sent==0)")
test('A party Druid is listed as a group Thorns provider',"local B=BuffTap; playerClass='PALADIN'; B.db.groupRequests=true; IsInGroup=function() return true end; IsInRaid=function() return false end; GetNumSubgroupMembers=function() return 1 end; local oc=UnitClass; UnitClass=function(u) if u=='party1' then return 'Druid','DRUID' end return oc(u) end; auras.player={}; aura('player',9885,'Mark of the Wild'); B:InvalidateAura(); local found; for _,p in ipairs(B:GroupRequestProviders()) do if p.entry.unit=='party1' then for _,d in ipairs(p.buffs) do if d.key=='thorns' then found=true end end end end; assert(found)")
test('Request grid shows Thorns and saves its choice',"local B=BuffTap; playerClass='PALADIN'; B:Options(); local f=B.helperWindow; local c=f.requestChecks.thorns; assert(c and c:GetParent()==f.requests); B.db.nearbyRequests=true; B:UpdateHelperOptions(); assert(c:GetChecked()); c:SetChecked(false); c.scripts.OnClick(c); assert(B.db.requestBuffs.thorns==false)")
RECORD=(ROOT/'tests/nearby_preview_record.lua').read_text(encoding='utf-8-sig')
test('Request grid keeps nine buffs and the provider switch inside the card',RECORD+"local B=BuffTap; B:Options(); local f=B.helperWindow; local function pt(c) local p=c.__draw.points[#c.__draw.points]; return p[2],p[3] end; local cardTop=select(2,pt(f.requestCard)); local cardBottom=cardTop-f.requestCard.__draw.h; local n,seen=0,{}; for key,c in pairs(f.requestChecks) do n=n+1; local x,y=pt(c); assert(not seen[x..':'..y],key); seen[x..':'..y]=true; assert(y-24>=cardBottom+4,key) end; assert(n==9); local x,y=pt(f.providerSort); assert(not seen[x..':'..y]); assert(y-24>=cardBottom+4)")
for loc,name in (('deDE','Dornen'),('esES','Espinas'),('frFR','Épines'),('ptBR','Espinhos')):
    test('Thorns request label is translated in '+loc,"assert(BuffTap:Text('Thorns')=='"+name+"')",locale=loc)

if __name__=='__main__':
    import test_bufftap as results
    print('THORNS_REQUESTS',len(results.tests),'PASS',len(results.failures),'FAIL')
    if results.failures: raise SystemExit(1)
