from test_bufftap import test

test('Quick choices opens All items on a visible consumables page after settings close',"""
local B=BuffTap; B:Options(); B.options:Hide(); B.db.helperQuick=true
B.ConsumableCount=function() return 5 end
local old,frames=CreateFrame,{}
CreateFrame=function(...) local f=old(...); table.insert(frames,f); return f end
B:ShowQuickChoices({source='consumable',familyKey='food'}); assert(B.quickChoices:IsShown())
for _,c in ipairs(frames) do
  if c:GetText()=='All items' and c:GetParent()==B.quickChoices then c.scripts.OnClick(c); break end
end
assert(B.itemPicker:IsShown() and B.itemPicker:GetParent()==B.options and B.options:IsShown() and B.options.activeTab==5)
""")

test('Helpers default off and preserve existing saved choices', '''
for _,k in ipairs({'helperDismiss','helperBounce','helperTracking','helperCoverage','helperDiscovery','helperThanks','helperQuick'}) do assert(BuffTap.db[k]==false) end
BuffTap.db.helperThanks=true; BuffTap:InitDB(); assert(BuffTap.db.helperThanks)
''')
test('Dismiss advances to next buff and restores on zone change', '''
BuffTap.db.helperDismiss=true
BuffTap.button.scripts.PostClick(nil,'RightButton',false); advance(.1); assert(BuffTap.action.key=='motw','a release alone is no click')
for _,s in ipairs({'PreClick','PostClick'}) do BuffTap.button.scripts[s](nil,'RightButton',true) end; for _,s in ipairs({'PreClick','PostClick'}) do BuffTap.button.scripts[s](nil,'RightButton',false) end; advance(.1)
assert(BuffTap.action.key=='thorns')
BuffTap.events.scripts.OnEvent(nil,'ZONE_CHANGED_NEW_AREA'); advance(.1)
assert(BuffTap.action.key=='motw')
''')
test('Dismissal is recipient specific and restores manually', '''
BuffTap.db.friendlyTarget=true; refresh(); BuffTap:DismissHelper(BuffTap.action); advance(.1)
assert(BuffTap.action.key=='thorns' and BuffTap.action.quickTarget)
BuffTap:RestoreHelpers(); advance(.1); assert(BuffTap.action.key=='motw')
''')
test('Right click down does not dismiss two consecutive actions', '''
BuffTap.db.helperDismiss=true
BuffTap.button.scripts.PreClick(nil,'RightButton',true); BuffTap.button.scripts.PostClick(nil,'RightButton',true); advance(.1); assert(BuffTap.action.key=='motw')
BuffTap.button.scripts.PostClick(nil,'RightButton',false); advance(.1); assert(BuffTap.action.key=='thorns')
''')
test('Dismissed consumable family does not block another family', '''
stock(13510,17626); stock(250350,1250985); consumables('flask'); BuffTap.db.consumableFamilies.ferocity=true
refresh(); BuffTap:DismissHelper(BuffTap.action); advance(.1); assert(BuffTap.action.familyKey=='elixir:250350')
''')
test('Only recent stronger-effect errors suppress a BuffTap action', '''
BuffTap.db.helperBounce=true; SPELL_FAILED_AURA_BOUNCED='Stronger effect'
BuffTap:HandleHelperError(SPELL_FAILED_AURA_BOUNCED); assert(not BuffTap.helperDismissed)
BuffTap:BeginHelperAttempt(BuffTap.action); now=now+1
BuffTap:HandleHelperError(SPELL_FAILED_AURA_BOUNCED); assert(not BuffTap.helperDismissed)
BuffTap:BeginHelperAttempt(BuffTap.action); BuffTap:HandleHelperError('Not enough mana'); assert(not BuffTap.helperDismissed)
BuffTap:BeginHelperAttempt(BuffTap.action); BuffTap.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_FAILED','player','cast',BuffTap.action.id); BuffTap.events.scripts.OnEvent(nil,'UI_ERROR_MESSAGE',1,SPELL_FAILED_AURA_BOUNCED)
advance(.1); assert(BuffTap.action.key=='thorns')
''')
test('Successful cast clears error attribution', '''
BuffTap.db.helperBounce=true; SPELL_FAILED_AURA_BOUNCED='Stronger effect'
BuffTap:BeginHelperAttempt(BuffTap.action)
BuffTap.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_SUCCEEDED','player','cast',5232)
BuffTap:HandleHelperError(SPELL_FAILED_AURA_BOUNCED); assert(not BuffTap.helperDismissed)
''')
tracking='''
spell(2383,'Find Herbs'); spell(2580,'Find Minerals'); BuffTap.db.buffs.motw=false; BuffTap.db.buffs.thorns=false
C_Minimap={GetNumTrackingTypes=function() return 2 end,GetTrackingInfo=function(i)
return {spellID=i==1 and 2383 or 2580,name=i==1 and 'Find Herbs' or 'Find Minerals',type='spell',texture=123,active=i==1} end}
BuffTap.db.helperTracking=true; BuffTap.db.helperTracker=2580
'''
test('Explicit tracker queues one validated secure spell',tracking+'''
refresh(); assert(BuffTap.action.source=='tracking' and BuffTap.button.attrs.spell==2580)
BuffTap.button.scripts.PreClick(nil,'LeftButton',false); assert(BuffTap.action)
BuffTap.db.helperTracker=2383; refresh(); assert(not BuffTap.action)
''')
test('Tracker changes before click are rejected',tracking+'''
refresh(); C_Minimap.GetTrackingInfo=function() return {spellID=2580,name='Find Minerals',type='spell',active=true} end
BuffTap.button.scripts.PreClick(nil,'LeftButton',false); assert(not BuffTap.action)
''')
test('Unknown or restricted tracking never queues an action',tracking+'''
C_Minimap.GetTrackingInfo=function() return {secret=true} end; refresh(); assert(not BuffTap.action)
C_Minimap=nil; refresh(); assert(not BuffTap.action)
''')
test('Discovery is informational and cached across aura events', '''
local scans=0; BuffTap.db.helperDiscovery=true; BuffTap.helperDiscoverDirty=true
C_Container={GetContainerNumSlots=function(b) scans=scans+1; return b==0 and 1 or 0 end,GetContainerItemID=function() return 999001 end}
C_Item.GetItemInfo=function() return 'Unknown Elixir',nil,1,1,1,'Consumable','Elixir',20,'',123,1,0 end
refresh(); assert(#BuffTap.helperDiscoveries==1 and BuffTap.action.key=='motw')
local before=scans; for i=1,20 do BuffTap.events.scripts.OnEvent(nil,'UNIT_AURA','player'); advance(.1) end
assert(scans==before)
BuffTap.events.scripts.OnEvent(nil,'BAG_UPDATE_DELAYED'); advance(.3); assert(scans>before)
''')
test('Discovery excludes verified items and equipment', '''
BuffTap.db.helperDiscovery=true
C_Container={GetContainerNumSlots=function(b) return b==0 and 2 or 0 end,GetContainerItemID=function(b,s) return s==1 and 13510 or 999001 end}
C_Item.GetItemInfo=function() return 'Armor',nil,1,1,1,'Armor','Plate',1,'',123,1,4 end
BuffTap:DiscoverConsumables(); assert(#BuffTap.helperDiscoveries==0)
''')
solo='''
IsInGroup=function() return false end; IsInRaid=function() return false end; IsInInstance=function() return false end
UnitIsPlayer=function() return true end; local priorName=UnitName; UnitName=function(u) if u=='party1' then return 'Other' elseif u=='party2' then return 'Third' end return priorName(u) end; local emotes={}; DoEmote=function(e,u) emotes[#emotes+1]={e,u} end
BuffTap.db.helperThanks=true; BuffTap:ObserveSoloThanks(true)
local function received(id,source) aura('player',id,'External buff',600,600); auras.player[#auras.player].sourceUnit=source; BuffTap:InvalidateAura('player'); BuffTap:ObserveSoloThanks() end
'''
test('Solo thanks requires known caster and coalesces consecutive buffs',solo+'''
received(1459,'target'); assert(#emotes==1 and emotes[1][1]=='THANK' and emotes[1][2]=='target')
received(1243,'target'); assert(#emotes==1)
now=now+65; received(14752,'target'); assert(#emotes==2)
''')
test('Thanks skips self and unknown caster while accepting other helpful effects',solo+'''
received(1459,'player'); received(1243,nil); received(999999,'target'); assert(#emotes==1)
BuffTap.helperThankSeen=nil; received(14752,'target'); assert(#emotes==1)
''')
test('Thanks stays off in party raid instance and combat',solo+'''
IsInGroup=function() return true end; received(1459,'target'); assert(#emotes==0)
IsInGroup=function() return false end; IsInRaid=function() return true end; received(1243,'target'); assert(#emotes==0)
IsInRaid=function() return false end; IsInInstance=function() return true end; received(14752,'target'); assert(#emotes==0)
IsInInstance=function() return false end; combat=true; received(19740,'target'); assert(#emotes==0)
''')
test('Thanks respects global limit across different providers',solo+'''
received(1459,'target'); received(1243,'party1'); assert(#emotes==1)
now=now+61; received(14752,'party1'); assert(#emotes==2)
''')
test('Unknown grouping and secret caster fail closed',solo+'''
IsInGroup=nil; received(1459,'target'); assert(#emotes==0)
IsInGroup=function() return false end; BuffTap:ObserveSoloThanks(true)
received(1243,{secret=true}); assert(#emotes==0)
''')
test('Helpers UI builds, updates and closes safely in combat',tracking+'''
BuffTap:HelperOptions(); assert(BuffTap.helperWindow:IsShown())
BuffTap.helperWindow.checks.helperThanks:SetChecked(true)
BuffTap.helperWindow.checks.helperThanks.scripts.OnClick(BuffTap.helperWindow.checks.helperThanks)
assert(BuffTap.db.helperThanks)
combat=true; safety('blocked'); BuffTap.events.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED')
local o=BuffTap.options; o.scripts.OnEvent(o,'PLAYER_REGEN_DISABLED'); assert(not o:IsShown(),'options window closes in combat')
-- 1.33.1: the Conveniences page itself stays selected, so reopening never shows a blank page.
assert(BuffTap.helperWindow:IsShown(),'Conveniences page not hidden by combat')
combat=false; BuffTap:Options(); assert(o:IsShown() and BuffTap.helperWindow:IsShown(),'reopens on Conveniences with content')
''')
test('Quick choices change preference only and preserve secure validation', '''
stock(13510,17626); consumables('flask'); BuffTap.db.helperQuick=true; refresh()
BuffTap:ShowQuickChoices(BuffTap.action); local f=BuffTap.quickChoices; assert(f:IsShown())
f.rows[1].scripts.OnClick(f.rows[1]); assert(BuffTap.db.consumableChoices.flask==13510)
advance(.1); assert(BuffTap.action.itemID==13510)
bags[13510]=0; BuffTap.button.scripts.PreClick(nil,'LeftButton',false); assert(not BuffTap.action)
''')
test('Modern emote API receives a verified unit and never retries a restriction',solo+'''
DoEmote=nil; C_ChatInfo={PerformEmote=function(e,name) emotes[#emotes+1]={e,name}; return true end}
received(1459,'target'); assert(#emotes==1 and emotes[1][2]=='target')
received(1243,'target'); assert(#emotes==1 and BuffTap.helperThankStatus:find('restricted'))
''')
test('Auto thanks remains silent when disabled',solo+'''
BuffTap.db.helperThanks=false; received(1459,'target'); assert(#emotes==0)
''')
test('Existing auras at login do not generate a delayed thank',solo+'''
aura('player',1459,'Intellect',600,600); auras.player[#auras.player].sourceUnit='target'
BuffTap.events.scripts.OnEvent(nil,'PLAYER_ENTERING_WORLD'); advance(.2); assert(#emotes==0)
''')
test('All optional helpers suspend cleanly at combat entry',tracking+'''
for _,key in ipairs({'helperDismiss','helperBounce','helperQuick','helperCoverage','helperDiscovery','helperThanks'}) do BuffTap.db[key]=true end
refresh(); BuffTap:HelperOptions()
combat=true; safety('blocked'); BuffTap.events.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED')
assert(not BuffTap.action and not next(bindings) and liveTimers()==0)
local o=BuffTap.options; o.scripts.OnEvent(o,'PLAYER_REGEN_DISABLED'); assert(not o:IsShown() and (not BuffTap.coverageFrame or not BuffTap.coverageFrame:IsShown()))
''')
test('Tracking events are idle when the feature is disabled', '''
BuffTap:ResetStats(); BuffTap.events.scripts.OnEvent(nil,'MINIMAP_UPDATE_TRACKING'); advance(.1)
assert(BuffTap.stats.refreshes==0 and liveTimers()==0)
''')
test('Unknown item load failures do not create retry loops', '''
BuffTap.db.helperDiscovery=true; local requests=0
C_Container={GetContainerNumSlots=function(b) return b==0 and 1 or 0 end,GetContainerItemID=function() return 999001 end}
C_Item.GetItemInfo=function() return nil end
C_Item.RequestLoadItemDataByID=function() requests=requests+1 end
BuffTap:DiscoverConsumables(); assert(requests==1)
BuffTap.events.scripts.OnEvent(nil,'ITEM_DATA_LOAD_RESULT',999001,false); advance(.2)
assert(requests==1); advance(101); assert(requests<=3 and liveTimers()==0)
''')
test('Unrelated item loads do not schedule discovery', '''
BuffTap.db.helperDiscovery=true; BuffTap:ResetStats()
BuffTap.events.scripts.OnEvent(nil,'ITEM_DATA_LOAD_RESULT',987654,true); advance(.3)
assert(BuffTap.stats.refreshes==0)
''')
test('Group dismissal shares the single family and prevents group bypass', '''
spell(21849,'Gift of the Wild',50); UnitLevel=function() return 60 end
BuffTap.db.group=true; BuffTap.db.groupNeed=2; refresh(); assert(BuffTap.action.groupCast)
local unit=BuffTap.action.target; BuffTap:DismissHelper(BuffTap.action); advance(.1)
assert(not BuffTap.action.groupCast and BuffTap.action.target~=unit)
''')
test('Dismissing main hand still offers missing off hand manually', '''
playerClass='ROGUE'; spells={}; book={}; spell(8679,'Instant Poison'); equipWeapon(16,9001); equipWeapon(17,9002)
refresh(); assert(BuffTap.action.slot==16); BuffTap:DismissHelper(BuffTap.action); advance(.1)
assert(BuffTap.action.slot==17 and not BuffTap.button.attrs.type1 and not next(bindings))
''')
print('HELPER REGRESSIONS COMPLETE')
test('Helpers opens the main options tab without a second window', '''
BuffTap:HelperOptions()
assert(BuffTap.options:IsShown() and BuffTap.options.activeTab==9)
assert(BuffTap.helperWindow:GetParent()==BuffTap.options)
assert(BuffTapHelperOptions==nil and BuffTap.options.pages[9]==BuffTap.helperWindow)
-- 1.19: Helpers fits one page, so each explanation lives in the control's tooltip.
local body; GameTooltip.AddLine=function(_,t) body=(body or "")..tostring(t) end
for key,c in pairs(BuffTap.helperWindow.checks) do if key~="helperTracking" then body=nil; c.scripts.OnEnter(c); assert(body and #body>40,key) end end
BuffTap.options.selectTab(1); assert(not BuffTap.helperWindow:IsShown())
''')
test('Helper setting preserves selected tab and existing buff choices', '''
BuffTap.db.buffSeconds.motw=90; BuffTap:HelperOptions()
local c=BuffTap.helperWindow.checks.helperQuick; c:SetChecked(true); c.scripts.OnClick(c)
assert(BuffTap.options.activeTab==9 and BuffTap.db.helperQuick and BuffTap.db.buffSeconds.motw==90)
''')
test('Discovery report is inside Diagnostics and disabled scan is explained', '''
BuffTap:HelperOptions(); BuffTap:ShowDiscoveryReport()
assert(BuffTap.options.activeTab==11 and BuffTap.options.discoveryScroll:IsShown())
assert(not BuffTap.helperWindow:IsShown() and not BuffTap.options.diagText:IsShown())
assert(BuffTap.options.discoveryReport:GetText():find('Enable Find unrecognized'))
''')




test('Upgrade removes only retired potion settings', "BuffTap.db.consumableFamilies['potion-stock']=true; BuffTap.db.consumableChoices['potion-stock']=118; BuffTap.db.consumableSeconds['potion-stock']=120; BuffTap.db.consumableChoices.food=6888; BuffTap.db.consumableFamilies.food=true; BuffTap.db.helperThanks=true; BuffTap:InitDB(); assert(BuffTap.db.consumableFamilies['potion-stock']==nil and BuffTap.db.consumableChoices['potion-stock']==nil and BuffTap.db.consumableSeconds['potion-stock']==nil); assert(BuffTap.db.consumableChoices.food==6888 and BuffTap.db.consumableFamilies.food and BuffTap.db.helperThanks)")
test('Consumable options have only maintainable buff families', "BuffTap:Options(); assert(#BuffTap.ConsumableVisibleFamilies==4 and #BuffTap.options.consumableRows==4 and #BuffTap.ElixirFamilies>40); for _,family in ipairs(BuffTap.ConsumableFamilies) do assert(not family.stockOnly and family.key~='potion-stock'); for _,item in ipairs(family.items) do assert(item.id~=118) end end")

test('Bounce requires matching failure and reason in either order', """
BuffTap.db.helperBounce=true; SPELL_FAILED_AURA_BOUNCED='Stronger effect'
BuffTap:BeginHelperAttempt(BuffTap.action); BuffTap:HandleHelperError(SPELL_FAILED_AURA_BOUNCED)
assert(not BuffTap.helperDismissed)
BuffTap:HandleHelperFailure(999); assert(not BuffTap.helperDismissed and not BuffTap.helperAttempt)
BuffTap:BeginHelperAttempt(BuffTap.action); BuffTap:HandleHelperFailure(BuffTap.action.id)
assert(not BuffTap.helperDismissed); BuffTap:HandleHelperError('Other error'); assert(BuffTap.helperAttempt and not BuffTap.helperDismissed)
BuffTap:BeginHelperAttempt(BuffTap.action); BuffTap:HandleHelperError(SPELL_FAILED_AURA_BOUNCED)
BuffTap:HandleHelperFailure(BuffTap.action.id); advance(.1); assert(BuffTap.action.key=='thorns')
""")
test('Late and interrupted failures cannot suppress reminders', """
BuffTap.db.helperBounce=true; SPELL_FAILED_AURA_BOUNCED='Stronger effect'
BuffTap:BeginHelperAttempt(BuffTap.action); BuffTap:HandleHelperError(SPELL_FAILED_AURA_BOUNCED)
now=now+2; BuffTap:HandleHelperFailure(BuffTap.action.id); assert(not BuffTap.helperDismissed)
BuffTap:BeginHelperAttempt(BuffTap.action)
BuffTap.events.scripts.OnEvent(nil,'UNIT_SPELLCAST_INTERRUPTED','player','cast',BuffTap.action.id)
BuffTap:HandleHelperFailure(BuffTap.action.id); BuffTap:HandleHelperError(SPELL_FAILED_AURA_BOUNCED)
assert(not BuffTap.helperDismissed)
""")
test('Consumable bounce matches use spell rather than item ID', """
stock(13510,17626); consumables('flask'); refresh()
BuffTap.db.helperBounce=true; SPELL_FAILED_AURA_BOUNCED='Stronger effect'
BuffTap:BeginHelperAttempt(BuffTap.action); assert(BuffTap.helperAttempt.spellID==17626)
BuffTap:HandleHelperFailure(13510); assert(not BuffTap.helperAttempt)
BuffTap:BeginHelperAttempt(BuffTap.action); BuffTap:HandleHelperFailure(17626)
BuffTap:HandleHelperError(SPELL_FAILED_AURA_BOUNCED); assert(BuffTap:HelperSuppressed(BuffTap.action))
""")
test('Tracker selection is explicit and invalid preferences reset', tracking+"""
BuffTap.db.helperTracker=nil; BuffTap:InitDB(); assert(BuffTap.db.helperTracker==0)
refresh(); assert(not BuffTap.action)
for _,value in ipairs({-1,2000001,1.5,'2580',0/0,{}}) do BuffTap.db.helperTracker=value; BuffTap:InitDB(); assert(BuffTap.db.helperTracker==0) end
for _,id in ipairs({1494,19883,5502,5225,2383,43308}) do BuffTap.db.helperTracker=id; BuffTap:InitDB(); assert(BuffTap.db.helperTracker==id,'reset '..id) end
BuffTap.db.helperTracker=2580; BuffTap:InitDB(); assert(BuffTap.db.helperTracker==2580)
""")
# Curated emotes reuse the existing recipient identity and cooldown safeguards.
test('Selected solo emote is directed at the verified provider',solo+"BuffTap.db.helperThankEmote='BOW'; received(1459,'target'); assert(#emotes==1 and emotes[1][1]=='BOW' and emotes[1][2]=='target')")
test('Unsafe and malformed stored emotes fall back to thank',solo+"for _,v in ipairs({'SIT','SLEEP','DANCE','KNEEL','/say hi',123}) do BuffTap.db.helperThankEmote=v; assert(BuffTap:SoloThankEmote()=='THANK') end; received(1459,'target'); assert(emotes[1][1]=='THANK')")
test('Curated choices exclude posture commands and use client localized aliases',"MAXEMOTEINDEX=2; EMOTE1_TOKEN='BOW'; EMOTE1_CMD1='/verbeugen'; EMOTE2_TOKEN='SIT'; EMOTE2_CMD1='/sitzen'; local choices=BuffTap:SoloThankEmotes(); assert(#choices==30); local seen={}; for _,v in ipairs(choices) do seen[v.key]=true; if v.key=='BOW' then assert(v.name=='verbeugen') end end; assert(not seen.SIT and not seen.SLEEP and not seen.DANCE and not seen.KNEEL)")
test('Changing solo response preserves cooldowns and sends nothing',solo+"received(1459,'target'); BuffTap.db.helperThankEmote='WAVE'; received(1243,'party1'); assert(#emotes==1); now=now+59; received(14752,'target'); assert(#emotes==1)")
test('Modern emote failure makes one attempt without retry',solo+"local attempts=0; C_ChatInfo={PerformEmote=function(e,u) attempts=attempts+1; assert(e=='SALUTE' and u=='target'); return true end}; BuffTap.db.helperThankEmote='SALUTE'; received(1459,'target'); received(1243,'target'); assert(attempts==1 and BuffTap.helperThankStatus=='Client restricted the emote; no retry')")
test('Solo response selector stores choices without emitting chat',solo+"BuffTap:HelperOptions(); local picker=BuffTap.helperWindow.thankEmote; picker.scripts.OnClick(); local row=picker.menu.rows[2]; row.scripts.OnClick(row); assert(BuffTap.db.helperThankEmote=='BOW' and #emotes==0); picker.scripts.OnClick(); picker.scripts.OnClick(); assert(not picker.menu.shown)")


test('Solo emote remains configurable while automatic thanks is off',solo+"BuffTap.db.helperThanks=false; BuffTap:HelperOptions(); local picker=BuffTap.helperWindow.thankEmote; assert(picker.enabled); picker.scripts.OnClick(); local row=picker.menu.rows[2]; row.scripts.OnClick(row); assert(BuffTap.db.helperThankEmote=='BOW' and BuffTap.db.helperThanks==false and #emotes==0); picker.scripts.OnClick(); picker.scripts.OnClick(); assert(not picker.menu.shown)")

test("Questionable directed emotes remain selectable",solo+"for _,token in ipairs({'FART','BURP','RUDE','RASP','MOCK','TAUNT'}) do BuffTap.db.helperThankEmote=token; assert(BuffTap:SoloThankEmote()==token) end; BuffTap.db.helperThankEmote='FART'; received(1459,'target'); assert(#emotes==1 and emotes[1][1]=='FART' and emotes[1][2]=='target')")

test("Solo emote dropdown scrolls without a search box", "BuffTap:HelperOptions(); local picker=BuffTap.helperWindow.thankEmote; picker.scripts.OnClick(); assert(picker.menu.scroll and picker.menu.content and not picker.menu.search); assert(#picker.menu.rows==30)")
test('Class tracking appears and is reminded (waggz81)',"""spell(19883,'Track Humanoids'); spell(2383,'Find Herbs'); BuffTap.db.buffs.motw=false; BuffTap.db.buffs.thorns=false
C_Minimap={GetNumTrackingTypes=function() return 2 end,GetTrackingInfo=function(i)
return {spellID=i==1 and 2383 or 19883,name=i==1 and 'Find Herbs' or 'Track Humanoids',type='spell',texture=1,active=false} end}
local list=BuffTap:GatheringTrackers(); assert(#list==2,'both listed')
BuffTap.db.helperTracking=true; BuffTap.db.helperTracker=19883; refresh()
assert(BuffTap.action and BuffTap.action.source=='tracking' and BuffTap.action.id==19883,'reminded')
BuffTap:HelperOptions(); local p=BuffTap.helperWindow.trackerPick; assert(p,'nil pick'); assert(p:IsShown(),'hidden'); assert(p:GetText():find('Track Humanoids',1,true),tostring(p:GetText()))""")
test('Buffs without a timer hide the Rebuff slider',"""local by={}; for _,b in ipairs(BuffTap.Buffs) do by[b.key]=b end
for _,k in ipairs({'aspect-hawk','aspect-monkey','aspect-wild','trueshot','devotion','retribution','shadowform','soul-link'}) do assert(by[k].noTimer and by[k].permanent,k) end
for _,k in ipairs({'motw','fort','inner-fire','righteous-fury','demon-armor','seal-command','battle-shout'}) do assert(not by[k].permanent,k) end""")
test('Unlearned class tracking can be chosen ahead of time',"""playerClass='HUNTER'; C_Minimap={GetNumTrackingTypes=function() return 0 end,GetTrackingInfo=function() end}
local names={}; for _,e in ipairs(BuffTap:TrackingChoices()) do names[e.name]=e.learned end
assert(names['Track Humanoids']==false and names['Track Beasts']==false and names['Find Herbs']==false,'listed as not learned')
assert(names['Sense Undead']==nil,'other classes left out')
BuffTap.db.helperTracking=true; BuffTap.db.helperTracker=19883; refresh(); assert(not BuffTap.action or BuffTap.action.source~='tracking','no reminder until learned')
BuffTap:HelperOptions(); local p=BuffTap.helperWindow.trackerPick; assert(p:IsShown() and p:GetText():find('not learned',1,true),tostring(p:GetText()))""")
test('Switching tracking in the minimap menu is followed, not fought',"""spell(2383,'Find Herbs'); spell(1494,'Track Beasts'); BuffTap.db.buffs.motw=false; BuffTap.db.buffs.thorns=false
local active=1494
C_Minimap={GetNumTrackingTypes=function() return 2 end,GetTrackingInfo=function(i) local id=i==1 and 2383 or 1494
return {spellID=id,name=i==1 and 'Find Herbs' or 'Track Beasts',type='spell',texture=1,active=id==active} end}
BuffTap.db.helperTracking=true; BuffTap.db.helperTracker=2383
BuffTap:FollowMinimapTracking(); assert(BuffTap.db.helperTracker==1494,'followed')
active=nil; BuffTap:FollowMinimapTracking(); assert(BuffTap.db.helperTracker==1494,'nothing active keeps the choice')
refresh(); assert(BuffTap.action and BuffTap.action.id==1494,'reminds the followed one')
BuffTap.db.helperTrackingFollow=false; active=2383; BuffTap:FollowMinimapTracking(); assert(BuffTap.db.helperTracker==1494,'keep mode ignores the menu')""")
test('Minimap switch never offers the old tracking before adopting the new one (audit 1.24.4)',"""spell(2383,'Find Herbs'); spell(1494,'Track Beasts'); BuffTap.db.buffs.motw=false; BuffTap.db.buffs.thorns=false
local current=nil
C_Minimap={GetNumTrackingTypes=function() return 2 end,GetTrackingInfo=function(i) local id=i==1 and 2383 or 1494
return {spellID=id,name=id==2383 and 'Find Herbs' or 'Track Beasts',type='spell',texture=1,active=id==current} end}
BuffTap.db.helperTracking=true; BuffTap.db.helperTrackingFollow=true; BuffTap.db.helperTracker=2383
refresh(); assert(BuffTap.action and BuffTap.action.id==2383,'herbs offered while nothing is on')
current=1494; BuffTap.events.scripts.OnEvent(nil,'MINIMAP_UPDATE_TRACKING')
assert(not BuffTap.action or BuffTap.action.source~='tracking','old herbs action cleared at once')
refresh(); assert(not BuffTap.action or BuffTap.action.id~=2383,'no stale herbs while settling')
BuffTap:FollowMinimapTracking(); BuffTap.trackingFollowPending=nil
assert(BuffTap.db.helperTracker==1494,'adopted beasts')
current=nil; refresh(); assert(BuffTap.action and BuffTap.action.id==1494,'reminds the new choice')""")
test('Private diagnostics leave out Oath and Soulstone targets (audit 1.24.4)',"""local B=BuffTap; B.db.oathAssigned={guid='Player-1-ABCDEF',name='Oathname'}; B.db.soulstoneAssigned='Stonename'
local private,full=B:ExportSettings(true),B:ExportSettings(false)
for _,s in ipairs({'Player-1-ABCDEF','Oathname','Stonename'}) do assert(not private:find(s,1,true),'leak '..s); assert(full:find(s,1,true),'lost '..s) end""")
test('Imported remembered players are cleaned (audit 1.24.4)',"""local B=BuffTap
B.db.blessingSaved={['Player-1-A']={choice='bok',name='Good',class='WARRIOR'},['Player-1-B']={choice='bok',name={},class='MAGE'},
['Player-1-C']={choice='bok',name='|cffff0000x|r',class='MAGE'},['bad']={choice='bok',name='X',class='MAGE'},['Player-1-D']={choice=5,class='MAGE'},['Player-1-E']={raidChoice='bow',name='R',class='NOPE'}}
B:NormalizeBlessingAssignments(); local s=B.db.blessingSaved
assert(s['Player-1-A'].name=='Good' and s['Player-1-B'].name=='?' and s['Player-1-C'].name=='?','names')
assert(not s.bad and not s['Player-1-D'] and not s['Player-1-E'],'invalid dropped')
B.db.blessingSaved='junk'; B:NormalizeBlessingAssignments(); assert(B.db.blessingSaved==nil)""")

test('Options reopen re-shows the active page if it was hidden while closed',tracking+'''
BuffTap:HelperOptions(); local o=BuffTap.options; o:Hide()
BuffTap.helperWindow:Hide() -- anything hiding the page while the window is closed
BuffTap:Options(); assert(o:IsShown() and BuffTap.helperWindow:IsShown(),'active page shown again')
for i,p in ipairs(o.pages) do if p~=BuffTap.helperWindow then assert(not p:IsShown(),'only the active page shows: '..i) end end
''')
