from test_bufftap import test

# Group members who could buff you: read from the party/raid roster, no friendly nameplates needed.
SETUP = '''
local B=BuffTap
B.db.groupRequests=true
IsInGroup=function() return true end; IsInRaid=function() return false end
GetNumSubgroupMembers=function() return 2 end
local oldClass=UnitClass
UnitClass=function(u) if u=='party1' then return 'Mage','MAGE' end if u=='party2' then return 'Warrior','WARRIOR' end return oldClass(u) end
sent={}; SendChatMessage=function(text,channel,_,target) sent[#sent+1]={text=text,channel=channel,target=target} end
local ai=B:FindBuff('ai'); aiSpell=ai.ranks[#ai.ranks]
function providerFor(unit) for _,p in ipairs(B:GroupRequestProviders()) do if p.entry.unit==unit then return p end end end
function recorder() local t={lines={}}; t.AddLine=function(_,text) t.lines[#t.lines+1]=text end; return t end
function hasLine(t,needle) for _,line in ipairs(t.lines) do if type(line)=='string' and line:find(needle,1,true) then return true end end return false end
function dungeon() IsInInstance=function() return true,'party' end end
'''

test('Group provider is read from the roster without nameplates', SETUP + "local p=providerFor('party1'); assert(p and p.entry.roster and p.entry.class=='MAGE'); local found=false; for _,def in ipairs(p.buffs) do if def.key=='ai' then found=true end end; assert(found); assert(not providerFor('party2'))")
test('Group providers stay off unless party and raid requests are enabled', SETUP + "B.db.groupRequests=false; assert(#B:GroupRequestProviders()==0)")
test('Group providers are not listed in combat', SETUP + "combat=true; assert(#B:GroupRequestProviders()==0)")
test('Group providers are not listed outside a group', SETUP + "IsInGroup=function() return false end; assert(#B:GroupRequestProviders()==0)")
test('Group providers fail closed on unreadable raid state', SETUP + "IsInRaid=function() return nil end; assert(#B:GroupRequestProviders()==0)")
test('An active buff removes its group provider', SETUP + "aura('player',aiSpell,'Arcane Intellect'); assert(not providerFor('party1'))")
test('Disconnected or dead members are not offered', SETUP + "UnitIsConnected=function(u) return u~='party1' end; assert(not providerFor('party1')); UnitIsConnected=function() return true end; UnitIsDeadOrGhost=function(u) return u=='party1' end; assert(not providerFor('party1'))")
test('Raid roster excludes yourself', SETUP + "IsInRaid=function() return true end; GetNumGroupMembers=function() return 3 end; UnitClass=function(u) if u=='raid2' then return 'Mage','MAGE' end return 'Druid','DRUID' end; UnitIsUnit=function(a,b) return a==b or (a=='raid1' and b=='player') or (a=='player' and b=='raid1') end; UnitExists=function() return true end; for _,p in ipairs(B:GroupRequestProviders()) do assert(p.entry.unit~='raid1') end; local p=providerFor('raid2'); assert(p)")

test('Tooltip lists group providers and never sends anything', SETUP + "local t=recorder(); assert(B:AddGroupProviderLines(t)); assert(hasLine(t,B:Text('Your group may be able to buff you:'))); assert(hasLine(t,'Ally: ')); assert(hasLine(t,'Arcane Intellect')); assert(#sent==0)")
test('Tooltip adds nothing without providers', SETUP + "aura('player',aiSpell,'Arcane Intellect'); B.db.groupRequests=false; local t=recorder(); assert(not B:AddGroupProviderLines(t)); assert(#t.lines==0)")
test('Main button tooltip shows group providers', SETUP + "refresh(); assert(B.action); local lines={}; GameTooltip.AddLine=function(_,text) lines[#lines+1]=text end; B.button.scripts.OnEnter(B.button); local ok=false; for _,l in ipairs(lines) do if l==B:Text('Your group may be able to buff you:') then ok=true end end; assert(ok)")
test('Minimap tooltip shows group providers', SETUP + "assert(B.minimapObject and B.minimapObject.OnTooltipShow); local t=recorder(); B.minimapObject.OnTooltipShow(t); assert(hasLine(t,B:Text('Your group may be able to buff you:')))")

test('Nearby lists roster providers even with friendly nameplates off', SETUP + "B.db.nearbyEnabled=true; local found; for _,e in ipairs(B:NearbyPlayers()) do if e.unit=='party1' then found=e end end; assert(found and found.roster and #found.actions==0)")
test('Nearby row offers the request button for a roster provider', SETUP + "B.db.nearbyEnabled=true; refresh(); local row; for _,r in ipairs(B.nearbyFrame.rows) do if r.entry and r.entry.unit=='party1' then row=r end end; assert(row and row.request.shown); row.request.scripts.OnClick(row.request); assert(#sent==1 and sent[1].channel=='WHISPER')")
test('Gaining the buff removes the roster row through the event dispatcher', SETUP + "B.db.nearbyEnabled=true; refresh(); local function listed() for _,r in ipairs(B.nearbyFrame.rows) do if r.shown and r.entry and r.entry.unit=='party1' then return true end end return false end; assert(listed()); aura('player',aiSpell,'Arcane Intellect'); B.events.scripts.OnEvent(nil,'UNIT_AURA','player'); advance(2); assert(not listed())")
test('A changed roster identity drops the roster row', SETUP + "B.db.nearbyEnabled=true; refresh(); local guid=UnitGUID; UnitGUID=function(u) return u=='party1' and 'Other' or guid(u) end; UnitClass=function(u) return 'Druid','DRUID' end; B:UpdateNearbyWindow(); for _,r in ipairs(B.nearbyFrame.rows) do if r.shown and r.entry then assert(r.entry.guid~='Player-party1') end end")

test('Dungeon chat is off by default and whispers', SETUP + "dungeon(); assert(B.db.groupRequestPartyChat==false); local p=providerFor('party1'); assert(B:RequestBuffFrom(p.entry,'group')); assert(sent[1].channel=='WHISPER' and sent[1].target)")
test('Dungeon chat asks in party chat with the player name', SETUP + "dungeon(); B.db.groupRequestPartyChat=true; local p=providerFor('party1'); assert(B:RequestBuffFrom(p.entry,'group')); assert(sent[1].channel=='PARTY' and sent[1].target==nil); assert(sent[1].text:sub(1,6)=='Ally: ' and sent[1].text:find('Arcane Intellect',1,true))")
test('Dungeon chat keeps the per-player cooldown', SETUP + "dungeon(); B.db.groupRequestPartyChat=true; local p=providerFor('party1'); assert(B:RequestBuffFrom(p.entry,'group')); advance(179); assert(not B:RequestBuffFrom(p.entry,'group') and #sent==1); advance(1); assert(B:RequestBuffFrom(p.entry,'group') and #sent==2)")
test('Dungeon chat is not used outside five-player dungeons', SETUP + "B.db.groupRequestPartyChat=true; local p=providerFor('party1'); IsInInstance=function() return false,'none' end; assert(B:GroupRequestChannel(p.entry)==nil); IsInInstance=function() return true,'raid' end; assert(B:GroupRequestChannel(p.entry)==nil); IsInInstance=function() return true,'pvp' end; assert(B:GroupRequestChannel(p.entry)==nil); dungeon(); IsInRaid=function() return true end; assert(B:GroupRequestChannel(p.entry)==nil)")
test('Dungeon chat uses instance chat for instance-only groups', SETUP + "dungeon(); B.db.groupRequestPartyChat=true; LE_PARTY_CATEGORY_HOME=1; LE_PARTY_CATEGORY_INSTANCE=2; IsInGroup=function(c) return c==nil or c==2 end; local p=providerFor('party1'); assert(B:GroupRequestChannel(p.entry)=='INSTANCE_CHAT')")
test('Dungeon chat never applies to Nearby players outside the group', SETUP + "dungeon(); B.db.groupRequestPartyChat=true; B.db.nearbyRequests=true; B.db.nearbyEnabled=true; UnitClass=function(u) if u=='nameplate1' then return 'Mage','MAGE' end return 'Druid','DRUID' end; local entry={unit='nameplate1',guid=UnitGUID('nameplate1'),class='MAGE'}; assert(B:RequestBuffFrom(entry,'nearby')); assert(sent[1].channel=='WHISPER')")
test('Dungeon chat request button tooltip says group chat', SETUP + "dungeon(); B.db.groupRequestPartyChat=true; B.db.nearbyEnabled=true; refresh(); local row; for _,r in ipairs(B.nearbyFrame.rows) do if r.entry and r.entry.unit=='party1' then row=r end end; local lines={}; GameTooltip.AddLine=function(_,text) lines[#lines+1]=text end; row.request.scripts.OnEnter(row.request); local ok=false; for _,l in ipairs(lines) do if l==B:Text('Click to ask in group chat. Nothing is sent automatically.') then ok=true end end; assert(ok)")

test('Dungeon chat option saves, depends on party requests and is a profile setting', SETUP + "B:Options(); B:UpdateHelperOptions(); local c=B.helperWindow.groupRequestPartyChat; assert(c and c:GetParent()==B.helperWindow.requests); c:SetChecked(true); c.scripts.OnClick(c); assert(B.db.groupRequestPartyChat==true); B.db.groupRequests=false; B:UpdateHelperOptions(); assert(c.enabled==false)")
test('Malformed dungeon chat setting recovers', "BuffTapDB.groupRequestPartyChat='yes'; BuffTap:InitDB(); assert(BuffTap.db.groupRequestPartyChat==false)")

if __name__=='__main__':
    import test_bufftap as results
    print('GROUP_PROVIDERS',len(results.tests),'PASS',len(results.failures),'FAIL')
    if results.failures: raise SystemExit(1)
