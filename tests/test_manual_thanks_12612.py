from test_directed_thanks import test,solo
manual=solo+"local B=BuffTap; B.db.manualThanks=true; B.db.helperThanksResting=true; B:Commit(nil,'test'); UnitNameFromGUID=function() return 'Giver','Surname' end; local sent={}; SendChatMessage=function(...) sent[#sent+1]={...} end; local a={casterGUID='Player-Driveby',spellId=1459,name='Arcane Intellect'}; "
test('Manual thanks defaults off',solo+"assert(BuffTap.db.manualThanks==false)")
test('Manual thanks offers immediately and sends once',manual+"B:OfferManualThanks(a); local e=B.manualThanksQueue[a.casterGUID]; assert(e and B.manualThanksButton:IsShown()); assert(B:SendManualThanks(e)); assert(#sent==1 and sent[1][1]=='Thank you for Arcane Intellect!' and sent[1][2]=='WHISPER' and sent[1][4]=='Giver Surname'); assert(not B:SendManualThanks(e) and #sent==1)")
test('Manual thanks merges received buffs',manual+"B:OfferManualThanks(a); a.spellId=1243; a.name='Fortitude'; B:OfferManualThanks(a); local e=B.manualThanksQueue[a.casterGUID]; assert(B:ManualThanksText(e)=='Thank you for Arcane Intellect, Fortitude!')")
test('Manual thanks refuses changed identity',manual+"B:OfferManualThanks(a); local e=B.manualThanksQueue[a.casterGUID]; UnitNameFromGUID=function() return 'Other','Person' end; assert(not B:SendManualThanks(e) and #sent==0)")
test('Manual thanks needs readable full name',manual+"UnitNameFromGUID=function() return 'Giver','' end; B:OfferManualThanks(a); assert(not next(B.manualThanksQueue or {}))")
for pause in ['true','false']:
 test('Manual resting rule with global pause '+pause,manual+"B:OfferManualThanks(a); local e=B.manualThanksQueue[a.casterGUID]; B.db.helperThanksResting=false; B.db.pauseResting="+pause+"; IsResting=function() return true end; assert(not B:SendManualThanks(e)); B:UpdateManualThanks(); assert(not next(B.manualThanksQueue) and not B.manualThanksButton:IsShown() and #sent==0)")
test('Manual thanks allows resting opt in',manual+"B.db.pauseResting=true; IsResting=function() return true end; B:OfferManualThanks(a); assert(B:SendManualThanks(B.manualThanksQueue[a.casterGUID]) and #sent==1)")
test('Real buff action takes priority over manual thanks',manual+"B:OfferManualThanks(a); local e=B.manualThanksQueue[a.casterGUID]; B.action={id=5232}; B:UpdateManualThanks(); assert(not B.manualThanksButton:IsShown() and not B:SendManualThanks(e) and #sent==0)")
test('Manual expiry is bounded',manual+"B:OfferManualThanks(a); now=now+15; B:UpdateManualThanks(); assert(not next(B.manualThanksQueue) and not B.manualThanksButton:IsShown())")
test('Right click dismiss survives automatic retry',manual+"B:OfferManualThanks(a); B.manualThanksButton.scripts.OnClick(nil,'RightButton'); B:OfferManualThanks(a); assert(not next(B.manualThanksQueue) and #sent==0)")
test('Manual wins cancels automatic pending and queued thanks',manual+"B:OfferManualThanks(a); B.helperThankPending={x={guid=a.casterGUID}}; B.helperThankQueue={{guid=a.casterGUID}}; assert(B:SendManualThanks(B.manualThanksQueue[a.casterGUID])); assert(not next(B.helperThankPending) and #B.helperThankQueue==0)")
test('Message reset and literal substitution',manual+"assert(B:SetManualThanksMessage('Cheers for [buff]!')); B:OfferManualThanks(a); assert(B:ManualThanksText(B.manualThanksQueue[a.casterGUID])=='Cheers for Arcane Intellect!'); B:SetManualThanksMessage(''); assert(B:ManualThanksTemplate()=='Thank you for %s!')")
test('Manual controls fit existing Helpers card',manual+"B:Options(); assert(B.helperWindow.manualThanks and B.helperWindow.thankMessage and B.helperWindow.thankMessageReset)")

test('Actual unresolved aura offers manual before retry timeout',manual+"C_UnitAuras.GetAuraCasterGUID=function() return a.casterGUID end; auras.player={{spellId=1459,auraInstanceID=88,name='Arcane Intellect'}}; B:InvalidateAura('player'); B:ObserveSoloThanks(); assert(B.manualThanksQueue[a.casterGUID] and next(B.helperThankPending) and #sent==0)")
test('Automatic thanks removes manual fallback',manual+"B:OfferManualThanks(a); local oldG=UnitGUID; UnitGUID=function(u) return u=='target' and a.casterGUID or oldG(u) end; received(1459,'target'); assert(#emotes==1 and not B.manualThanksQueue[a.casterGUID] and #sent==0)")

test('Dismiss affects only selected giver and advances manual queue',manual+"B:OfferManualThanks(a); local first=B.manualThanksQueue[a.casterGUID]; now=now+1; UnitNameFromGUID=function(g) if g==a.casterGUID then return 'Giver','Surname' end return 'Second','Person' end; local other={casterGUID='Player-Second',spellId=1243,name='Fortitude'}; B:OfferManualThanks(other); local second=B.manualThanksQueue[other.casterGUID]; local pending={one={guid=a.casterGUID},two={guid=other.casterGUID}}; local automatic={{guid=a.casterGUID},{guid=other.casterGUID}}; B.helperThankPending=pending; B.helperThankQueue=automatic; local cooldown=B.helperThankCooldowns; assert(B.manualThanksButton.entry==first); B.manualThanksButton.scripts.OnClick(nil,'RightButton'); assert(not B.manualThanksQueue[a.casterGUID] and B.manualThanksQueue[other.casterGUID]==second); assert(B.manualThanksButton:IsShown() and B.manualThanksButton.entry==second); assert(B.helperThankPending==pending and pending.one and pending.two and B.helperThankQueue==automatic and #automatic==2 and B.helperThankCooldowns==cooldown); assert(not B.manualThanksDismissed[other.casterGUID]); assert(B:SendManualThanks(second) and #sent==1 and sent[1][4]=='Second Person')")

test('Percent s replaces literally and preserves legacy messages',manual+"B:SetManualThanksMessage('Thanks for %s / %s'); a.name='A %s buff'; B:OfferManualThanks(a); local e=B.manualThanksQueue[a.casterGUID]; assert(B:ManualThanksText(e)=='Thanks for A %s buff / A %s buff'); B:SetManualThanksMessage('Cheers for [buff]'); assert(B:ManualThanksText(e)=='Cheers for A %s buff'); B.db.thankMessage='Thank you for [buff]!'; assert(B:ManualThanksTemplate()=='Thank you for %s!')")

test('THANK binds regular key and key release sends once',manual+"B:OfferManualThanks(a); assert(bindings.MOUSEWHEELDOWN=='BuffTapManualThanks:LeftButton'); local f=B.manualThanksButton; f.scripts.OnClick(nil,'LeftButton',true); assert(#sent==0); f.scripts.OnClick(nil,'LeftButton',false); assert(#sent==1 and not bindings.MOUSEWHEELDOWN); f.scripts.OnClick(nil,'LeftButton',false); assert(#sent==1)")
test('THANK binding expires and restores base key',manual+"B:OfferManualThanks(a); now=now+15; B:UpdateManualThanks(); assert(not bindings.MOUSEWHEELDOWN and not B.manualThanksBound)")
test('Ready buff replaces THANK binding with ordinary spell binding',manual+"B:OfferManualThanks(a); assert(bindings.MOUSEWHEELDOWN=='BuffTapManualThanks:LeftButton'); B:Refresh(); assert(B.action and bindings.MOUSEWHEELDOWN=='BuffTapActionButton:LeftButton' and not B.manualThanksButton:IsShown()); B.manualThanksButton.scripts.OnClick(nil,'LeftButton',false); assert(#sent==0)")
test('THANK key rechecks resting gate before dispatch',manual+"B:OfferManualThanks(a); B.db.helperThanksResting=false; IsResting=function() return true end; B.manualThanksButton.scripts.OnClick(nil,'LeftButton',false); assert(#sent==0); B:UpdateManualThanks(); assert(not bindings.MOUSEWHEELDOWN)")
test('THANK key rechecks combat before dispatch',manual+"B:OfferManualThanks(a); combat=true; B.manualThanksButton.scripts.OnClick(nil,'LeftButton',false); assert(#sent==0); B:HelperEvent('PLAYER_REGEN_DISABLED'); assert(not B.manualThanksButton:IsShown()); combat=false; B:Refresh(); assert(bindings.MOUSEWHEELDOWN~='BuffTapManualThanks:LeftButton')")
test('THANK key follows configured keys without replacing Nearby key',manual+"B.db.keys={'F8','MOUSEWHEELUP'}; B.db.nearbyKeys={'F9'}; B:OfferManualThanks(a); assert(bindings.F8=='BuffTapManualThanks:LeftButton' and bindings.MOUSEWHEELUP=='BuffTapManualThanks:LeftButton' and not bindings.F9)")

test('Mounted automatic thanks keeps directed emote and buffs paused',solo+"local B=BuffTap; mounted=true; received(1459,'target'); assert(#emotes==1); B:Refresh(); assert(not B.action and B.reason=='mounted')")
test('Mounted manual thanks displays binds and sends',manual+"mounted=true; B:Refresh(); assert(not B.action and B.reason=='mounted'); B:OfferManualThanks(a); assert(B.manualThanksButton:IsShown() and bindings.MOUSEWHEELDOWN=='BuffTapManualThanks:LeftButton'); B.manualThanksButton.scripts.OnClick(nil,'LeftButton',false); assert(#sent==1)")
test('Mounted thanks does not bypass resting choice',manual+"mounted=true; B.db.helperThanksResting=false; IsResting=function() return true end; assert(not B:SoloThanksAllowed()); B:OfferManualThanks(a); assert(not next(B.manualThanksQueue or {})); B.db.helperThanksResting=true; B:OfferManualThanks(a); assert(B.manualThanksButton:IsShown())")
test('Thanks safety owner excludes mount but clears binding on combat',manual+"mounted=true; B:OfferManualThanks(a); local owner=B.manualThanksBindingOwner; assert(owner and not owner.driver:find('[mounted]',1,true) and B.button.driver:find('[mounted]',1,true)); combat=true; owner.secure=true; local run=assert(loadstring('local self,newstate=...; '..owner.attrs['_onstate-safety'])); run(owner,'blocked'); owner.secure=false; assert(not bindings.MOUSEWHEELDOWN); B.manualThanksButton.scripts.OnClick(nil,'LeftButton',false); assert(#sent==0)")
test('Mounted thanks still respects temporary pause and stealth',manual+"mounted=true; B.pauseUntil=now+2; assert(not B:SoloThanksAllowed()); B.pauseUntil=nil; IsStealthed=function() return true end; assert(not B:SoloThanksAllowed())")

for button in ('LeftButton','RightButton'):
 test('Manual thanks release cannot act on the next giver after expiry '+button,manual+"local button='"+button+"'"+"""
 UnitNameFromGUID=function(g) if g==a.casterGUID then return 'Giver','Surname' end return 'Second','Person' end
 B:OfferManualThanks(a); now=now+10
 B:OfferManualThanks({casterGUID='Player-Second',spellId=1243,name='Fortitude'})
 local f=B.manualThanksButton; assert(f.entry.guid==a.casterGUID)
 now=now+4.95; f.scripts.OnClick(f,button,true)
 now=now+.1; B:UpdateManualThanks(); assert(f.entry.guid=='Player-Second')
 f.scripts.OnClick(f,button,false)
 assert(#sent==0 and f.entry.guid=='Player-Second' and B.manualThanksQueue['Player-Second'])
 """)

test('Automatic thank-you while button held cannot redirect a manual thank-you',manual+"""
 UnitNameFromGUID=function(g) if g==a.casterGUID then return 'Giver','Surname' end return 'Second','Person' end
 B:OfferManualThanks(a); now=now+1
 B:OfferManualThanks({casterGUID='Player-Second',spellId=1243,name='Fortitude'})
 local f=B.manualThanksButton; f.scripts.OnClick(f,'LeftButton',true)
 B:DropManualThanks(a.casterGUID); f.scripts.OnClick(f,'LeftButton',false)
 assert(#sent==0 and f.entry.guid=='Player-Second')
 f.scripts.OnClick(f,'LeftButton',true); f.scripts.OnClick(f,'LeftButton',false)
 assert(#sent==1 and sent[1][4]=='Second Person')
""")
