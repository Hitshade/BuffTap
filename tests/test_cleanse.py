from test_bufftap import test, tests

# Debuffs live in their own table; the default mock returns the same list for every filter.
S=("local B=BuffTap; debuffs={}; "
 "local base=C_UnitAuras.GetAuraDataByIndex; "
 "C_UnitAuras.GetAuraDataByIndex=function(u,i,f) if f=='HARMFUL' then return (debuffs[u] or {})[i] end return base(u,i,f) end; "
 "function debuff(u,id,name,kind,left,stacks) debuffs[u]=debuffs[u] or {}; table.insert(debuffs[u],{spellId=id,name=name,dispelName=kind,applications=stacks or 0,duration=30,expirationTime=now+(left or 20)}); B:InvalidateAura(u) end; "
 "spell(2893,'Abolish Poison'); spell(8946,'Cure Poison'); spell(2782,'Remove Curse'); "
 "B.db.cleanseEnabled=true; ")

test('Cleanse is off by default',"local B=BuffTap; assert(B.db.cleanseEnabled==false and B.db.cleanseNearby==false and B.db.cleanseSound=='bell')")
test('A stacked poison gets Abolish Poison before buffs',S+"debuff('player',3396,'Corrosive Poison','Poison',20,3); refresh(); local a=B.action; assert(a and a.source=='cleanse' and a.id==2893 and a.target=='player' and a.name:find('(3)',1,true)); assert(B.button.attrs.spell==2893)")
test('A single short poison uses learned Abolish at equal mana cost',S+"debuff('player',3396,'Corrosive Poison','Poison',6,0); refresh(); assert(B.action.id==2893)")
test('Abolish already ticking is left to work',S+"debuff('player',3396,'Corrosive Poison','Poison',20,3); aura('player',2893,'Abolish Poison',6,8); refresh(); assert(not (B.action and B.action.source=='cleanse'))")
test('Curse uses Remove Curse and turned-off types are skipped',S+"debuff('player',8552,'Curse of Weakness','Curse',60); refresh(); assert(B.action.id==2782); B.db.cleanseTypes.Curse=false; refresh(); assert(not (B.action and B.action.source=='cleanse'))")
test('Types the class cannot remove are ignored',S+"debuff('player',1,'Shadow Word: Pain','Magic',18); refresh(); assert(not (B.action and B.action.source=='cleanse'))")
test('Debuffs about to expire remain available',S+"debuff('player',3396,'Corrosive Poison','Poison',2); refresh(); assert(B.action and B.action.source=='cleanse')")
test('Never list by name and the built-in list are honoured',S+"debuff('player',3396,'Corrosive Poison','Poison',20); B:SetCleanseNever('corrosive POISON',true); refresh(); assert(not (B.action and B.action.source=='cleanse')); B.profileDB.global.cleanseNever={}; debuffs.player={}; debuff('player',28169,'Mutating Injection','Disease',10); playerClass='PRIEST'; spell(552,'Abolish Disease'); refresh(); assert(not (B.action and B.action.source=='cleanse'))")
test('Group members are cleansed after you',S+"GetNumSubgroupMembers=function() return 1 end; IsInRaid=function() return false end; UnitExists=function(u) return u=='player' or u=='party1' or u=='target' and false end; debuff('party1',8552,'Curse of Weakness','Curse',60); refresh(); assert(B.action.source=='cleanse' and B.action.target=='party1')")
# A real mouse click the way Forever runs it: the press and the release each run PreClick, the secure part and
# PostClick, and only the release casts. The cast is whatever the attributes say at that moment.
CLICK=S+"""
local b=B.button; local shift=false; IsShiftKeyDown=function() return shift end; cast=nil
local function native(which) local n=which=='RightButton' and 2 or 1; local kind; if shift then kind=b.attrs['shift-type'..n] end; if kind==nil then kind=b.attrs['type'..n] end; if kind and kind~='' then cast=b.attrs.spell; castOn=b.attrs.unit end end
local function press(which) b.scripts.OnMouseDown(b,which); b.scripts.PreClick(b,which,true); b.scripts.PostClick(b,which,true) end
local function release(which) b.scripts.OnMouseUp(b,which); b.scripts.PreClick(b,which,false); if b.shown~=false then native(which) end; b.scripts.PostClick(b,which,false) end
local function listed() return next(B.profileDB.global.cleanseNever or {})~=nil end
local function poison() debuff('player',3396,'Corrosive Poison','Poison',20); refresh(); assert(B.action.source=='cleanse') end
local function cured() debuffs.player={}; B:InvalidateAura('player') end
"""
test('Shift and right-click adds the debuff to the shared never list',CLICK+"poison(); shift=true; press('RightButton'); assert(not listed()); release('RightButton'); assert(cast==nil and B.profileDB.global.cleanseNever['corrosive poison'] and B.profileDB.global.cleanseNeverIDs['corrosive poison']==3396); refresh(); assert(not (B.action and B.action.source=='cleanse'))")
test('Letting go of Shift first still adds and never casts',CLICK+"poison(); shift=true; press('RightButton'); shift=false; release('RightButton'); assert(cast==nil,'no cast'); assert(listed())")
for which in ('LeftButton','RightButton'):
    W="local which='"+which+"'; "
    test('A click casts the cleanse and never hides it: '+which,CLICK+W+"poison(); press(which); assert(cast==nil); release(which); assert(cast==2893 and castOn=='player' and not listed() and B.action and B.action.source=='cleanse'); cast=nil; press(which); release(which); assert(cast==2893,'again')")
    test('The debuff is checked when the click casts, not only on the press: '+which,CLICK+W+"poison(); press(which); cured(); release(which); assert(cast~=2893 and not (B.action and B.action.source=='cleanse'))")
    test('A debuff put on the list while the button is held is not cast: '+which,CLICK+W+"poison(); press(which); B:SetCleanseNever('Corrosive Poison',true); release(which); assert(cast~=2893)")
test('Letting go of the right button never touches the next reminder',CLICK+"B.db.helperDismiss=true; poison(); press('RightButton'); cured(); refresh(); local a=B.action; assert(a and a.source~='cleanse' and b.attrs.type2==nil,'buffs keep one button'); release('RightButton'); assert(cast==nil and B.action==a and not B:HelperSuppressed(a))")
test('A cleanse that appears between press and release is not cast, and works on the next click',CLICK+"refresh(); press('RightButton'); poison(); release('RightButton'); assert(cast==nil and B.action.source=='cleanse' and not listed()); assert(b.attrs.type2==b.attrs.type1,'armed again'); press('RightButton'); release('RightButton'); assert(cast==2893)")
test('Combat cancels a press that was still held',CLICK+"for _,s in ipairs({true,false}) do cured(); refresh(); poison(); shift=s; press('RightButton'); combat=true; B.events.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED'); combat=false; B.events.scripts.OnEvent(nil,'PLAYER_REGEN_ENABLED'); cured(); refresh(); shift=false; release('RightButton'); assert(cast==nil and not listed()) end")
test('A right press and a left release never confirm a consumable',CLICK+"poison(); press('RightButton'); b.scripts.PreClick(b,'LeftButton',false); local n=0; B.BeforeConsumableClick=function() n=n+1 end; B.action={source='consumable'}; b.scripts.PreClick(b,'RightButton',false); assert(n==0)")
test('A key still casts on the press and is checked there',CLICK+"poison(); cured(); b.scripts.PreClick(b,'LeftButton',true); assert(b.attrs.type1==nil or B.action.source~='cleanse')")
for which in ('LeftButton','RightButton'):
    W="local which='"+which+"'; "
    test('A key press while the mouse is held is still checked: '+which,CLICK+W+"poison(); press(which); advance(.2); cured(); b.scripts.PreClick(b,which,true); native(which); assert(cast==nil,'stale cleanse')")
    test('A mouse release that was never reported does not disarm the key: '+which,CLICK+W+"poison(); press(which); combat=true; B.events.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED'); combat=false; B.events.scripts.OnEvent(nil,'PLAYER_REGEN_ENABLED'); poison(); advance(1); cured(); b.scripts.PreClick(b,which,true); native(which); assert(cast==nil)")
    test('A key or macro press without a mouse is checked: '+which,CLICK+W+"poison(); cured(); b.scripts.PreClick(b,which,true); native(which); assert(cast==nil); b.scripts.PostClick(b,which,true); cured(); poison(); b.scripts.PreClick(b,which,true); native(which); assert(cast==2893,'a good one casts')")
test('Shift, Ctrl or Alt pressed after a right press cancels the cast and leaves no attempt',CLICK+"local held; for _,k in ipairs({'IsShiftKeyDown','IsControlKeyDown','IsAltKeyDown'}) do _G[k]=function() return held==k end end; local n=0; B.BeginHelperAttempt=function() n=n+1 end; for _,k in ipairs({'IsShiftKeyDown','IsControlKeyDown','IsAltKeyDown'}) do held=nil; cured(); refresh(); poison(); press('RightButton'); held=k; release('RightButton'); assert(cast==nil and n==0 and b.casting==nil and not listed(),k); held=nil; assert(b.attrs.type2==b.attrs.type1,'armed again') end")
test('Letting go of the right button only dismisses the reminder that was pressed',CLICK+"B.db.helperDismiss=true; refresh(); local one=B.action; press('RightButton'); aura('player',one.id,one.name,1800,1800); B:InvalidateAura('player'); refresh(); local two=B.action; assert(two and two.key~=one.key); release('RightButton'); assert(not B:HelperSuppressed(two),'the next one stays'); press('RightButton'); release('RightButton'); assert(B:HelperSuppressed(two),'a real one works')")
for which,dismiss in (('LeftButton','true'),('RightButton','true'),('RightButton','false')):
    test('A click on a cleanse never dismisses it, whatever the setting: '+which+' '+dismiss,CLICK+"B.db.helperDismiss="+dismiss+"; poison(); local a=B.action; press('"+which+"'); release('"+which+"'); assert(cast==2893 and not B:HelperSuppressed(a) and not listed()); advance(2); B:InvalidateAura('player'); refresh(); assert(B.action and B.action.source=='cleanse','still there, still offered'); cast=nil; press('"+which+"'); release('"+which+"'); assert(cast==2893)")
test('A cancelled right-click on a cleanse does not dismiss it',CLICK+"B.db.helperDismiss=true; poison(); local a=B.action; press('RightButton'); shift=true; release('RightButton'); shift=false; assert(cast==nil and not B:HelperSuppressed(a) and not listed()); refresh(); assert(B.action.source=='cleanse')")
for which in ('LeftButton','RightButton'):
    test('A mouse release whose press was never reported is checked: '+which,CLICK+"local which='"+which+"'; poison(); b.scripts.PreClick(b,which,true); b.scripts.PostClick(b,which,true); advance(.2); cured(); b.scripts.OnMouseUp(b,which); b.scripts.PreClick(b,which,false); native(which); assert(cast==nil)")
for which in ('LeftButton','RightButton'):
    test('Held click cannot cast a replacement cleanse: '+which,CLICK+"""
local which='"""+which+"""'
poison(); press(which); cured(); debuff('player',8552,'Curse of Weakness','Curse',60); refresh()
assert(B.action.id==2782); release(which); assert(not cast and not listed())
press(which); advance(.1); refresh(); release(which); assert(cast==2782)
""")
test('Holding a cleanse cannot consume a new flask',CLICK+"""
poison(); press('LeftButton'); cured(); stock(13510,17626); consumables('flask'); refresh()
assert(B.action.source=='consumable' and b.attrs.type1=='item')
local n=0; B.BeforeConsumableClick=function() n=n+1 end
b.scripts.OnMouseUp(b,'LeftButton'); b.scripts.PreClick(b,'LeftButton',false)
assert(not b.attrs.type1); b.scripts.PostClick(b,'LeftButton',false)
assert(n==0 and b.attrs.type1=='item'); press('LeftButton'); release('LeftButton'); assert(n==1)
""")
COUNT=CLICK+"""
local n,down=0,false; local begin=B.BeginHelperAttempt; B.BeginHelperAttempt=function(...) n=n+1; return begin(...) end; IsMouseButtonDown=function() return down end; b.IsMouseOver=function() return true end
local function key(d) b.scripts.PreClick(b,'LeftButton',d); local c=b.casting; b.scripts.PostClick(b,'LeftButton',d); return c~=nil end
refresh(); assert(B.action.source~='cleanse')
"""
test('Lost mouse-up outside cannot count a key release twice',COUNT+"""
down=true; press('LeftButton'); advance(.1); key(true); assert(n==1)
down=false; advance(.1); b.IsMouseOver=function() return false end; key(false)
assert(n==1 and b.attrs.type1); advance(.1); refresh(); assert(key(true) and n==2)
""")
test('Mouse and key together count each cast exactly once',COUNT+"""
down=true; press('LeftButton'); assert(n==0); advance(.1); assert(key(true) and n==1,'the key casts'); advance(.1); refresh(); key(false); assert(n==1,'letting go of the key does not'); advance(.1); refresh(); assert(B.action)
down=false; release('LeftButton'); assert(n==2,'the mouse casts'); advance(.1); refresh(); assert(key(true) and n==3); key(false); assert(n==3)
""")
test('A key pressed in the same moment as a finished mouse click counts too',COUNT+"""
down=true; press('LeftButton'); down=false; release('LeftButton'); assert(n==1); refresh(); assert(key(true) and n==2,n)
""")
test('A mouse press that is never released leaves the key working',COUNT+"""
down=true; press('LeftButton'); down=false; advance(1); refresh(); assert(key(true) and n==1); key(false); assert(n==1); refresh(); assert(B.action and b.attrs.type1)
""")
test('Letting go of a key with the cursor on the reminder keeps the reminder',COUNT+"""
local a=B.action; assert(key(true)); local valid=B.Validate; B.Validate=function(s,x,...) if x==a then return false,'cooldown / global cooldown' end; return valid(s,x,...) end
b.scripts.PreClick(b,'LeftButton',false); assert(b.attrs.type1==nil,'nothing armed on a release that is not a known mouse click'); b.scripts.PostClick(b,'LeftButton',false)
assert(B.action==a and b.attrs.type1=='spell' and n==1,'still there and armed again')
""")
test('A key counts once, on the press, for a consumable too',"local B=BuffTap; stock(250071,1248401); consumables('food'); refresh(); local b=B.button; assert(B.action.source=='consumable'); b.IsMouseOver=function() return false end; local n,p=0,0; local pre,post=B.BeforeConsumableClick,B.AfterConsumableClick; B.BeforeConsumableClick=function(...) n=n+1; return pre(...) end; B.AfterConsumableClick=function(...) p=p+1; return post(...) end; for _,down in ipairs({true,false}) do b.scripts.PreClick(b,'LeftButton',down); b.scripts.PostClick(b,'LeftButton',down) end; assert(n==1 and p==1,n..' '..p); n,p=0,0; advance(5); refresh(); if B.action and B.action.source=='consumable' then b.scripts.OnMouseDown(b,'LeftButton'); b.scripts.PreClick(b,'LeftButton',true); b.scripts.PostClick(b,'LeftButton',true); assert(n==0 and p==0); advance(.2); b.scripts.OnMouseUp(b,'LeftButton'); b.scripts.PreClick(b,'LeftButton',false); b.scripts.PostClick(b,'LeftButton',false); assert(n==1 and p==1) end")
test('A lost right button payload is repaired',CLICK+"poison(); b.attrs.type2=nil; refresh(); B:Commit(B.action,'again'); assert(b.attrs.type2==b.attrs.type1 and b.attrs.type2~=nil)")
test('Entering combat removes the cast from both buttons',S+"assert(B.button.attrs['_onstate-safety']:find('\"type2\", nil',1,true)); debuff('player',3396,'Corrosive Poison','Poison',20); refresh(); assert(B.button.attrs.type2); B:Commit(nil,'test'); assert(B.button.attrs.type1==nil and B.button.attrs.type2==nil)")
test('Leftover icons and spells never attach to a new entry',S+"B:CleanseNeverIDs()['old thing']=133; B:CleanseNeverIcons()['old thing']=5; B:SetCleanseNever('Old Thing',true); assert(B:CleanseNeverIDs()['old thing']==nil and B:CleanseNeverIcons()['old thing']==nil); B:CleanseNeverIDs()['stray']=1; B:ClearCleanseNever(); assert(next(B:CleanseNeverIDs())==nil)")
test('Your own never cleanse entries are marked and can all be removed at once',S+"B:SetCleanseNever('Corrosive Poison',true,136064,3396); B:SetCleanseNever('Curse of Weakness',true); B:Options(); B:UpdateCleansePage(); local f=B.options; local r1,r2,r3=f.cleanseListRows[1],f.cleanseListRows[2],f.cleanseListRows[3]; assert(r1.builtInID==28169 and r2.note.text=='Added by you' and r3.note.text=='Added by you' and r1.note.text~='Added by you'); assert(r1.spellID==28169 and r2.spellID==3396 and r3.spellID==nil); local tip; GameTooltip.SetSpellByID=function(_,id) tip=id end; r2.scripts.OnEnter(r2); assert(tip==3396); tip=nil; r3.scripts.OnEnter(r3); assert(tip==nil); assert(f.cleanseClear.shown); f.cleanseClear.scripts.OnClick(f.cleanseClear); assert(next(B:CleanseNeverList()),'asks first'); f.cleanseClear.scripts.OnClick(f.cleanseClear); assert(next(B:CleanseNeverList())==nil and next(B:CleanseNeverIcons())==nil and next(B:CleanseNeverIDs())==nil); assert(f.cleanseListRows[1].builtInID==28169 and not f.cleanseListRows[2].shown and not f.cleanseClear.shown)")
test('Click revalidates and drops a cleansed debuff',S+"debuff('player',3396,'Corrosive Poison','Poison',20); refresh(); assert(B.action.source=='cleanse'); debuffs.player={}; B.button.scripts.PreClick(nil,'LeftButton',false); assert(not (B.action and B.action.source=='cleanse'))")
test('Cleanse reminders play the cleanse sound and get a coloured border',S+"debuff('player',3396,'Corrosive Poison','Poison',20); refresh(); local played; PlaySoundFile=function(f) played=f; return true end; B.db.sound=true; B.db.cleanseSoundEnabled=true; B.lastAlertSound=nil; B:PlayAlert('reminder'); assert(played and played:find('BuffTapBell',1,true)); B:UpdateOverlay(); assert(B.button.cleanseEdge and B.button.cleanseEdge.shown)")
test('Cleanse page sits after My buffs and lists the class spells',S+"B:Options(); local f=B.options; assert(f.pages[14] and f.cleanseEnable.headerSwitch); assert(not f.tabs[14].navHidden); B:UpdateCleansePage(); assert(f.cleanseRows[1].kind=='Poison' and f.cleanseRows[1].spell.text:find('Abolish Poison',1,true)); assert(not f.cleanseRows[4].shown and f.cleanseUnavailable.shown and f.cleanseUnavailable.text:find(\"can't\",1,true))")
test('Classes without cleanses do not see the page',"playerClass='WARRIOR'; local B=BuffTap; assert(not B:CanCleanseAnything()); B:Options(); assert(B.options.tabs[14].navHidden)")
test('Cleanse status follows resurrection and combat switches immediately', '''
playerClass="PRIEST"
local B=BuffTap
B.db.cleanseEnabled=false
B.db.reviveEnabled=false
B:Options()
local f=B.options
B:UpdateNavStatus()
assert(f.tabs[14].statusOn==false)
for _,c in ipairs({f.reviveEnable,f.combatCleanse,f.combatGridUI.enabled}) do
  c:SetChecked(true)
  c.scripts.OnClick(c)
  assert(f.tabs[14].statusOn==true)
  c:SetChecked(false)
  c.scripts.OnClick(c)
  assert(f.tabs[14].statusOn==false)
end
''')
test('Sidebar status lights show which features are on',"local B=BuffTap; B.db.cleanseEnabled=false; B.db.nearbyEnabled=true; B:Options(); local f=B.options; B:UpdateNavStatus(); assert(f.tabs[14].statusLight.shown and f.tabs[14].statusOn==false and f.tabs[14].statusLight.texture:find('UIStatusOff',1,true)); assert(f.tabs[4].statusOn==true and f.tabs[4].statusLight.texture:find('UIStatusOn',1,true)); assert(f.tabs[13].statusLight==nil and f.tabs[8].statusLight==nil); f.cleanseEnable:SetChecked(true); f.cleanseEnable.scripts.OnClick(f.cleanseEnable); assert(B.db.cleanseEnabled and f.tabs[14].statusOn==true)")
test('Old cleanse sounds move to Warm bell once and later choices stay',"local B=BuffTap; for _,old in ipairs({'harp','cleanse','glass'}) do B.db.cleanseSound=old; B.db.alertSoundVersion=3; B:NormalizeAlerts(); assert(B.db.cleanseSound=='bell' and B.db.alertSoundVersion==4) end; B.db.cleanseSound='harp'; B:NormalizeAlerts(); assert(B.db.cleanseSound=='harp')")
test('Cleanse sound is chosen under Binding & sound, reached from the Cleanse page',"local B=BuffTap; playerClass='DRUID'; spell(8946,'Cure Poison'); B:Options(); local f=B.options; assert(f.cleanseSoundButton,'a'); assert(f.cleanseSoundButton:GetText()=='Warm bell',tostring(f.cleanseSoundButton:GetText())); assert(f.cleanseSoundShortcut and f.cleanseBorder,'c'); f.cleanseSoundShortcut.scripts.OnClick(f.cleanseSoundShortcut); assert(f.appearancePanes.binding.shown,'d')")
test('Weapon choices show the item icon when none are carried',"local B=BuffTap; C_Item=C_Item or {}; C_Item.GetItemInfoInstant=function(id) if id==20744 then return id,'Item','Consumable','',134727 end end; local oil=B.CoatingChoices[1]; assert(B:WeaponChoiceIcon(oil)==134727)")
test('Never list shows icons and every entry can be removed, built-ins too',S+"B:Options(); B:SetCleanseNever('Corrosive Poison',true,136064); B:UpdateCleansePage(); local f=B.options; local r1,r2=f.cleanseListRows[1],f.cleanseListRows[2]; assert(r1.builtInID==28169 and r1.remove.shown and r2.icon.texture==136064 and r2.remove.shown); r1.remove.scripts.OnClick(r1.remove); assert(B:CleanseBuiltInAllowed()[28169] and f.cleanseRestore.shown); debuff('player',28169,'Mutating Injection','Disease',10); playerClass='PRIEST'; spell(552,'Abolish Disease'); spell(528,'Cure Disease'); refresh(); assert(B.action and B.action.source=='cleanse'); f.cleanseRestore.scripts.OnClick(f.cleanseRestore); assert(not B:CleanseBuiltInAllowed()[28169]); refresh(); assert(not (B.action and B.action.source=='cleanse'))")

for seconds in (3,1,.1):
 test('Cleanse remains castable with '+str(seconds)+' seconds left',S+"debuff('player',8552,'Curse of Weakness','Curse',10); refresh(); assert(B.action and B.action.source=='cleanse'); debuffs.player[1].expirationTime=now+"+str(seconds)+"; B:InvalidateAura('player'); B.button.scripts.PreClick(nil,'LeftButton',true); assert(B.button.attrs.type1=='spell' and B.button.attrs.spell==2782)")
test('Expired debuff is rejected at input even if stale aura remains',S+"debuff('player',8552,'Curse of Weakness','Curse',10); refresh(); debuffs.player[1].expirationTime=now-.1; B:InvalidateAura('player'); B.button.scripts.PreClick(nil,'LeftButton',true); assert(not B.button.attrs.type1)")
test('Last-second cleanse still honours Never cleanse',S+"debuff('player',8552,'Curse of Weakness','Curse',1); B:SetCleanseNever('Curse of Weakness',true); refresh(); assert(not (B.action and B.action.source=='cleanse'))")
if __name__=='__main__':
 from test_bufftap import failures
 print('CLEANSE_FOCUSED',len(tests),'PASS',len(failures),'FAIL')
 if failures: raise SystemExit(1)

test('Group cleanses require confirmed assistance at selection and click',S+"""
GetNumSubgroupMembers=function() return 1 end; IsInRaid=function() return false end
UnitExists=function(u) return u=='player' or u=='party1' end
debuff('party1',8552,'Curse of Weakness','Curse',60); refresh()
local a=assert(B.action); assert(a.scope=='group' and B:ValidateCleanse(a))
for _,state in ipairs({false,'unknown'}) do
  UnitCanAssist=function() if state==false then return false end end
  assert(not B:ValidateCleanse(a)); assert(not B:SelectCleanse())
end
""")

test('Re-enter after an outside release does not repeat a held key',COUNT+"""
down=true; press('LeftButton'); advance(.1); key(true); assert(n==1); down=false; advance(.1)
b.scripts.OnEnter(b); key(false); assert(n==1,n)
advance(.1); refresh(); down=true; press('LeftButton'); advance(.1); key(true); assert(n==2)
down=false; advance(.1); key(false); assert(n==2,'lost mouse-up without a new enter')
""")

test('Mounted poison never offers a cleanse',S+"debuff('player',3396,'Corrosive Poison','Poison',20,3); mounted=true; refresh(); assert(not B:SelectCleanse())")
test('Disable between offer and click cancels cleanse',S+"debuff('player',3396,'Corrosive Poison','Poison',20,3); refresh(); local a=assert(B.action); B.db.cleanseEnabled=false; assert(B:ValidateCleanse(a)==false)")
