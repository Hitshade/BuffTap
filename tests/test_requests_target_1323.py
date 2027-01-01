from test_bufftap import test, ROOT
from test_nearby import setup

for cls in ('ROGUE','WARRIOR','HUNTER'):
    test('Requests automatically discover providers for '+cls,setup+"""
local B=BuffTap; playerClass='"""+cls+"""'; B:InitDB(); B.db.nearbyEnabled=true; B.db.nearbyBuffing=false;
B.db.nearbyRequests=true; B.db.nearbyProviderSort=false; B.db.nearbyShowAll=false
local prior=UnitClass; UnitClass=function(u) if u=='nameplate1' then return 'Priest','PRIEST' end; return prior(u) end
B:SeedNearby(); B.nearbyNeedCache={}; B.nearbySnapshot=nil
local list=B:NearbyPlayers(); assert(#list==1 and list[1].requestProvider and #list[1].actions==0)
B.db.nearbyRequests=false; assert(#B:NearbyPlayers()==0)
B.db.nearbyShowAll=true; assert(#B:NearbyPlayers()==1)
""")

CASES=[('DRUID','thorns',467,'Thorns'),('MAGE','amplify',1008,'Amplify Magic'),
       ('PRIEST','sp',976,'Shadow Protection'),('PRIEST','fear-ward',6346,'Fear Ward'),
       ('WARLOCK','unending-breath',5697,'Unending Breath'),('SHAMAN','water-breathing',131,'Water Breathing')]
for cls,key,spell_id,name in CASES:
    pre="""local B=BuffTap; playerClass='"""+cls+"""'; spells={}; book={}; auras={}; spell("""+str(spell_id)+",'"+name+"',1); B:InitDB(); UnitLevel=function() return 60 end; B.db.group=false; B.db.friendlyTarget=true; B.db.buffs['"+key+"']=false; B.db.targetBuffs['"+key+"']=true; B.underwater=true; GetNumSubgroupMembers=function() return 0 end; B:InvalidateRoster(); "
    test('Target independence '+cls+' '+key,pre+"refresh(); assert(B.action and B.action.quickTarget and B.action.key=='"+key+"',tostring(B.reason)); local old=B.action; B.db.targetBuffs['"+key+"']=false; assert(not B:Validate(old)); refresh(); assert(not B.action)")
    test('Target UI independence '+cls+' '+key,pre+"B:Options(); local seen=false; for _,row in ipairs(B.options.targetRows) do if row.def and row.def.key=='"+key+"' then seen=true; assert(row.classes.shown~=false and row.enable:GetChecked()); assert(not row.detail:GetText():find('Disabled on Buffs tab',1,true)) end end; assert(seen)")

test('Restore action has room and shares the row centre',(ROOT/'tests/nearby_preview_record.lua').read_text()+"""
local B=BuffTap; B:Options(); local f=B.helperWindow
local function xy(c) local p=c.__draw.points[#c.__draw.points]; if #p==3 then return p[2],p[3] end; return p[4],p[5] end
local function centre(c) local _,y=xy(c); return y-c:GetHeight()/2 end
assert(f.restoreButton:GetWidth()==178 and f.restoreButton:GetHeight()==26)
assert(f.restoreButton:GetParent()==f.dismissMinutes:GetParent(), 'both dismiss controls must draw above the section card')
assert(centre(f.restoreButton)==centre(f.dismissMinutes) and centre(f.restoreButton)==centre(f.checks.helperDismiss))
local x=xy(f.restoreButton); local dx=xy(f.dismissMinutes)
assert(dx-(x+f.restoreButton:GetWidth())>=12)
for _,enabled in ipairs({true,false}) do
 B.sessionModules.consumables=enabled
 f.layoutConveniences(true)
 local last=enabled and f.checks.helperDiscovery or f.checks.helperBounce
 assert(centre(f.checks.helperBounce)<centre(B.options.pvpProtection))
 assert(centre(last)-centre(f.checks.helperDismiss)>=29)
 assert(centre(f.restoreButton)==centre(f.dismissMinutes) and centre(f.restoreButton)==centre(f.checks.helperDismiss))
 local _,top=xy(f.conveniencesCard)
 assert(centre(f.restoreButton)-13>=top-f.conveniencesCard.__draw.h+6)
end
""")

test('Long outgoing request truncates at a UTF-8 character boundary', '''
local B=BuffTap
B.db.requestMessage=string.rep('x',249)..string.char(195,169)..'%s'
local text=B:BuffRequestText({{name='Mark of the Wild',ranks={1126}}})
assert(text==string.rep('x',249))
''')

test('Restricted requests never start cooldown and native chat API gets the whisper', '''
local B=BuffTap; local sent=0
B.RequestableBuffs=function() return {{name='Mark of the Wild',ranks={1126}}} end
B.NearbyCastName=function() return 'Provider' end
B.UpdateNearbyWindow=function() end
local entry={guid='Player-Test',unit='target'}
Enum=Enum or {}; Enum.AddOnRestrictionType={Chat=1}; Enum.AddOnRestrictionState={Inactive=0}
local state=1
C_RestrictedActions={GetAddOnRestrictionState=function() return state end}
C_ChatInfo={InChatMessagingLockdown=function() return false end,SendChatMessage=function(text,channel,_,name)
  assert(text:find('Mark of the Wild',1,true) and channel=='WHISPER' and name=='Provider')
  sent=sent+1
end}
assert(not B:RequestBuffFrom(entry,'nearby') and sent==0 and not B:RequestCooling(entry))
state=0
assert(B:RequestBuffFrom(entry,'nearby') and sent==1 and B:RequestCooling(entry))
''')
