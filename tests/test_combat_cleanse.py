from test_bufftap import test

# Models the documented container contract, not Blizzard's secure/forbidden engine.
# Native indicators must never own actions; live testing must establish parent casting.
NATIVE = r'''
local B=BuffTap
local create=CreateFrame
nativeContainers={}; nativeSlots={}; nativeWrites=0; nativeFrames=0; nativeTextures=0; nativeFonts=0; nativeLookups=0
Enum=Enum or {}; Enum.CustomAuraButtonDispelTypeTextureStyle={PreserveAsset=3}
CreateColor=function(r,g,b,a) return {r=r,g=g,b=b,a=a} end
CreateFrame=function(kind,name,parent,template)
  if kind~='AuraContainer' then
    local f=create(kind,name,parent,template)
    if template and template:find('SecureActionButtonTemplate,SecureHandlerStateTemplate',1,true) then
      f.SetPoint=function(s,...) assert(not combat); s.testPoint={...} end
      f.SetAlpha=function(s,v) s.testAlpha=v end
      f.SetAttribute=function(s,k,v) assert(not combat,'protected action changed in combat'); nativeWrites=nativeWrites+1; s.attrs[k]=v end
      f.EnableMouse=function(s,v) assert(not combat); s.mouse=v end
      f.HookScript=function(s,event,fn) assert(not combat); s.scripts[event]=fn end
    end
    return f
  end
  assert(not combat,'container creation in combat')
  local c=create('Frame',name,parent); nativeContainers[#nativeContainers+1]=c
  c.slots={}
  c.AddAuraSlot=function(self,key,filter,options)
    assert(not combat); assert(filter=='HARMFUL')
    assert(options.templateNames==nil,'native indicators must not inherit action handlers')
    assert(not self.slots[key],'duplicate native slot')
    nativeFrames=nativeFrames+1
    local ab=create('Button',nil,self)
    local texture=ab.CreateTexture; ab.CreateTexture=function(s,...) nativeTextures=nativeTextures+1; return texture(s,...) end
    local font=ab.CreateFontString; ab.CreateFontString=function(s,...) nativeFonts=nativeFonts+1; return font(s,...) end
    ab:Hide(); ab.caption={}
    ab.SetIcon=function(s,t) s.nativeIcon=t end
    ab.ClearDispelTypeTextures=function() end
    ab.AddDispelTypeTexture=function(s,t,o) assert(o.showWhenHarmful and not o.showWhenHelpful); s.nativeBorder=o end
    ab.SetCancelAuraButtons=function(s,v) assert(v==nil) end
    ab.SetAttribute=function() error('native indicators must never own protected actions') end
    ab.EnableMouse=function(s,v) assert(not combat); s.mouse=v end
    options.initializeFrame(ab)
    self.slots[key]={button=ab,options=options}; nativeSlots[key]=self.slots[key]
  end
  c.GetAuraSlotFrame=function(self,key) assert(not combat,'forbidden native slot access'); nativeLookups=nativeLookups+1; return self.slots[key] and self.slots[key].button end
  c.SetAuraSlotEnabled=function(self,key,v) assert(not combat); assert(self.slots[key]); self.slots[key].enabled=v end
  c.SetAuraSlotCandidateFilters=function(self,key,filters) assert(not combat); self.slots[key].options.candidateFilters=filters end
  c.SetUnit=function(self,u) assert(not combat and (u=='player' or u:match('^party[1-4]$') or u:match('^raid%d+$'))); self.unit=u end
  c.SetEnabled=function(self,v) assert(not combat); self.enabled=v end
  return c
end
local function nativeDisplay(kind)
  -- Simulate only native assignment, without calling an addon aura observer.
  for key,slot in pairs(nativeSlots) do
    slot.button.secure=true
    slot.button:SetShown(slot.enabled~=false and kind~=nil and slot.options.candidateFilters.includeDispelTypes[kind]==true)
    slot.button.secure=nil
  end
end
local function prepare(class,spells)
  playerClass=class
  for _,id in ipairs(spells) do spell(id,'Cleanse '..id) end
  B.db.cleanseEnabled=true; B.db.cleanseSelf=true; B.db.combatCleanse=true
  B:SyncCombatCleanse()
  assert(B.combatCleanseFrame and not B.combatCleanseError,B.combatCleanseErrorDetail)
end
'''

test('Combat cleanse is off by default and creates no native frame', NATIVE+'''
assert(B.db.combatCleanse==false); B:Refresh(); assert(#nativeContainers==0)
''')

for cls,ids,mapping in [
    ('PRIEST',[988,552],{'Magic':(1,988),'Disease':(2,552)}),
    ('DRUID',[2782,2893],{'Curse':(1,2782),'Poison':(2,2893)}),
    ('MAGE',[475],{'Curse':(1,475)}),
    ('SHAMAN',[526,2870],{'Poison':(1,526),'Disease':(2,2870)}),
    ('PALADIN',[4987],{'Magic':(1,4987),'Disease':(1,4987),'Poison':(1,4987)})]:
    assertions=[]
    for kind,(button,spell) in mapping.items():
        assertions.append(f"local a=B.combatCleanseFrame; local indicator=nativeSlots['BUFFTAP_SELF_{kind}'].button; assert(a.attrs.unit=='player' and a.attrs['*spell{button}']=={spell} and a.attrs['*type{button}']=='spell'); assert(a.mouse and not indicator.mouse and not indicator.shown)")
    test('Combat cleanse prepares self-only clicks for '+cls,NATIVE+f"prepare('{cls}',{{{','.join(map(str,ids))}}}); "+'; '.join(assertions))

for cls in ['ROGUE','WARRIOR','HUNTER','WARLOCK']:
    test('Combat cleanse creates no action for '+cls,NATIVE+f"playerClass='{cls}'; B.db.combatCleanse=true; B.db.cleanseEnabled=true; B:SyncCombatCleanse(); assert(not B.combatCleanseFrame and #nativeContainers==0)")

test('Combat cleanse hides native warnings but keeps the authorized independent click target',NATIVE+'''
prepare('PRIEST',{988,552})
assert(B.combatCleanseFrame.driver=='[combat,nodead] show; hide')
local a=nativeSlots.BUFFTAP_SELF_Magic.button
local writes=nativeWrites; combat=true
C_UnitAuras.GetAuraDataByIndex=function() error('addon must not inspect combat auras') end
nativeDisplay('Magic'); assert(a.shown)
B.combatCleanseEvents.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED'); B:SyncCombatCleanse()
assert(nativeWrites==writes)
nativeDisplay(nil); assert(not a.shown and nativeWrites==writes)
assert(B.combatCleanseFrame.mouse and B.combatCleanseFrame.attrs.unit=='player')
''')

test('Combat self cleanse respects its own switch, types and addon master independently',NATIVE+'''
B.db.cleanseTypes.Curse=false; prepare('DRUID',{2782,2893})
assert(not nativeSlots.BUFFTAP_SELF_Curse and nativeSlots.BUFFTAP_SELF_Poison)
local old=B.combatCleanseFrame; B.db.cleanseSelf=false; B.db.cleanseEnabled=false; B:SyncCombatCleanse()
assert(B.combatCleanseFrame==old and old.container.enabled)
B.sessionModules.cleanse=false; B:SyncCombatCleanse(); assert(B.combatCleanseFrame==old)
B.db.combatCleanse=false; B:SyncCombatCleanse()
assert(not B.combatCleanseFrame and not old.shown and not old.container.enabled)
B.db.combatCleanse=true; B:SyncCombatCleanse(); assert(B.combatCleanseFrame)
old=B.combatCleanseFrame; B.db.enabled=false; B:SyncCombatCleanse(); assert(not B.combatCleanseFrame and not old.shown)
''')

test('Combat cleanse never changes the normal action or override bindings',NATIVE+'''
local action=B.action; local old=bindings.MOUSEWHEELDOWN
prepare('DRUID',{2782,2893})
assert(B.action==action and bindings.MOUSEWHEELDOWN==old)
''')

test('Combat cleanse refreshes learned rank only outside combat',NATIVE+'''
prepare('PRIEST',{527,528}); local old=B.combatCleanseFrame
assert(B.combatCleanseFrame.attrs['*spell1']==527)
combat=true; spell(988,'Dispel Magic rank 2'); B.combatCleanseEvents.scripts.OnEvent(nil,'SPELLS_CHANGED')
assert(B.combatCleanseFrame==old)
combat=false; B.combatCleanseEvents.scripts.OnEvent(nil,'PLAYER_REGEN_ENABLED')
assert(B.combatCleanseFrame==old)
assert(B.combatCleanseFrame.attrs['*spell1']==988)
''')

test('Combat cleanse failed native setup stays hidden and reports why',NATIVE+'''
CreateFrame=function(kind,...) if kind=='AuraContainer' then error('native template unavailable') end; return create(kind,...) end
playerClass='PRIEST'; spell(527,'Dispel Magic'); B.db.cleanseEnabled=true; B.db.combatCleanse=true
B:SyncCombatCleanse(); assert(not B.combatCleanseFrame and B.combatCleanseError)
assert(B.combatCleanseErrorDetail:find('native template unavailable',1,true))
local lines=B:CombatCleanseProbeLines(); assert(table.concat(lines,' '):find('native template unavailable',1,true))
''')

test('Combat cleanse configuration and preview do not alter native buttons in combat',NATIVE+'''
prepare('DRUID',{2782,2893}); B:Options(); local f=B.options
assert(f.combatCleanse and f.combatCleansePreviewButton)
f.combatCleansePreviewButton.scripts.OnClick(); assert(B.combatCleansePreview.shown)
local old=B.combatCleanseFrame; local writes=nativeWrites
combat=true; f.combatCleanse:SetChecked(false); f.combatCleanse.scripts.OnClick(f.combatCleanse)
B.combatCleanseEvents.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED')
assert(B.db.combatCleanse and not B.combatCleansePreview.shown and B.combatCleanseFrame==old and nativeWrites==writes)
''')

test('Combat cleanse excludes built-in unsafe IDs where native filtering permits',NATIVE+'''
prepare('PRIEST',{527,528})
assert(nativeSlots.BUFFTAP_SELF_Disease.options.candidateFilters.excludeSpellIDs[28169])
''')


test('Combat cleanse follows main settings without parenting to the main button',NATIVE+"""
B.db.x=132; B.db.y=-217; B.db.size=48; B.db.opacity=.6; B.db.iconStyle='modern'
B.db.combatCleanseX=900; B.db.combatCleanseY=800
prepare('PRIEST',{527,528}); local f=B.combatCleanseFrame
assert(f.parent==UIParent and f.width==48 and f.height==48 and f.testAlpha==.6)
assert(f.testPoint[2]==UIParent and f.testPoint[4]==132 and f.testPoint[5]==-217)
assert(nativeSlots.BUFFTAP_SELF_Magic.button.buffTapIconStyle=='modern')
B.db.x=-80; B.db.y=40; B.db.size=80; B.db.opacity=.9; B:Refresh()
local moved=B.combatCleanseFrame
assert(moved==f and moved.width==80 and moved.testAlpha==.9)
assert(moved.testPoint[4]==-80 and moved.testPoint[5]==40)
""")


test('Combat cleanse release clicks work with either global key-down preference',NATIVE+"""
prepare('PRIEST',{527,528})
for _,a in ipairs({B.combatCleanseFrame}) do
  assert(#a.clicks==2 and a.clicks[1]=='LeftButtonUp' and a.clicks[2]=='RightButtonUp')
  assert(a.attrs.useOnKeyDown==false,'release-only button must override global key-down preference')
  -- Model the upstream SecureActionButton_OnClick phase gate, not a real game cast.
  for _,globalPreference in ipairs({true,false}) do
    local useOnKeyDown=a.attrs.useOnKeyDown
    if useOnKeyDown==nil then useOnKeyDown=globalPreference end
    local down=false
    assert((down and useOnKeyDown) or (not down and not useOnKeyDown))
  end
end
""")


test('Combat cleanse input receipt observes parent clicks without combat writes',NATIVE+"""
prepare('PRIEST',{527,528}); local f=B.combatCleanseFrame
local writes=nativeWrites; combat=true
C_UnitAuras.GetAuraDataByIndex=function() error('no addon combat aura inspection') end
nativeDisplay(nil); f.scripts.PostClick(f,'LeftButton',false)
nativeDisplay('Disease'); f.scripts.PostClick(f,'RightButton',false)
assert(B.combatCleanseInputCount==2 and B.combatCleanseLastInput=='RightButton')
assert(nativeWrites==writes and not nativeSlots.BUFFTAP_SELF_Disease.button.mouse)
""")

test('Self cleanse icon keeps its own size, place, look and debuff colors in either reminder style',NATIVE+"""
B.db.x=10; B.db.y=20; B.db.size=64; B.db.combatGrid={colors={Magic={1,0,1}}}; prepare('PRIEST',{988,552}); local f=B.combatCleanseFrame; assert(f.width==64 and f.testPoint[4]==10)
assert(B:SetCombatSelfSetting('size',40) and f.width==40 and f.testPoint[4]==10,'place still follows'); B:SetCombatSelfSetting('opacity',.5); B:SetCombatSelfSetting('style','classic'); B.db.combatSelf.x=300; B:SetCombatSelfSetting('y',-50)
B.db.x=99; B.db.size=80; B.db.opacity=1; B.db.iconStyle='modern'; B:Refresh(); assert(B.combatCleanseFrame==f and f.width==40 and f.testAlpha==.5 and f.testPoint[4]==300 and f.testPoint[5]==-50)
local b=nativeSlots.BUFFTAP_SELF_Magic.button; assert(b.buffTapIconStyle=='classic' and b.nativeBorder.customDispelColorMap.Magic.g==0 and b.nativeBorder.customDispelColorMap.Magic.r==1)
B:SetReminderStyle('cards'); assert(B.combatCleanseFrame==f and f.width==40 and f.testPoint[4]==300 and f.testAlpha==.5,'Cards leave it alone'); B:SetReminderStyle('icons')
B:SetCombatGridSetting('colors',{Magic={0,1,0}}); advance(1); assert(b.nativeBorder.customDispelColorMap.Magic.g==1,'a new color reaches the icon without group frames')
combat=true; local writes=nativeWrites; assert(B:SetCombatSelfSetting('size',90)==false and nativeWrites==writes); combat=false
B.db.combatSelf={size='x',opacity=9,x=1,style=4}; B:SyncCombatCleanse(); assert(f.width==80 and f.testAlpha==1 and f.testPoint[4]==99)
""")
test('Self cleanse icon settings page, mover and cancel',NATIVE+"""
prepare('PRIEST',{988,552}); B:Options(); local o=B.options; local c=o.combatSelfUI; o.combatSelfButton.scripts.OnClick(o.combatSelfButton); assert(o.combatSelfPane:IsShown())
B:MoveAllFrames(); assert(not (B.editCombatSelf and B.editCombatSelf:IsShown()),'one handle while it sits on the main icon'); B:FinishMovingFrames()
c.move.scripts.OnClick(c.move); local m=B.editCombatSelf; assert(m:IsShown() and not B.db.combatSelf.x); m.GetCenter=function() return 700,500 end; UIParent.GetCenter=function() return 500,400 end; m.scripts.OnDragStop(m)
assert(B.db.combatSelf.x==200 and B.db.combatSelf.y==100 and B.combatCleanseFrame.testPoint[4]==200); B:FinishMovingFrames(true); assert(not B.db.combatSelf.x and not m:IsShown(),'cancel puts it back')
B:SetCombatSelfSetting('size',30); B:PreviewCombatCleanse(); assert(B.combatCleansePreview.width==30); B:SetCombatSelfSetting('size',50); assert(B.combatCleansePreview.width==50)
""")
test('Icon settings and Frame settings swap the section below, each with a preview',NATIVE+"""
B.db.combatCleanse=true; prepare('PRIEST',{988,552}); B:Options(); local o=B.options; local s=o.combatSections; o.selectTab(14); B:SetCleanseView('combat')
local a,b=o.combatSectionButtons.self,o.combatSectionButtons.grid; b.scripts.OnClick(b); assert(s.grid:IsShown() and not s.self:IsShown()); a.scripts.OnClick(a); assert(s.self:IsShown() and not s.grid:IsShown())
local c=o.combatSelfUI; B:SetCombatSelfSetting('size',30); assert(c.preview.width==30); B:SetCombatSelfSetting('size',90); assert(c.preview.width==90)
B:SetCombatGridSetting('colors',{Magic={0,1,0}}); assert(c.colorButtons.Magic and s.self:IsShown(),'colors are shared'); B:UpdateCleansePage(); assert(s.self:IsShown(),'an update keeps the page')
""")
test('A refused self cleanse move leaves nothing behind',NATIVE+"prepare('PRIEST',{988,552}); B:Options(); B.MoveAllFrames=function() end; local c=B.options.combatSelfUI; c.move.scripts.OnClick(c.move); assert(B.moveCombatSelf==nil)")
test('Group frames start beside the self icon and existing places never change',NATIVE+"""
prepare('PRIEST',{988,552}); B.db.x=100; B.db.y=-50; B.db.size=60; B.db.combatSelf=nil
B.db.combatCleanseGroup=true; B.db.combatGrid={size=24}; local g=B:CombatGridSettings(); assert(g.x==240 and g.y==-140,'in use and never moved'); B:SetCombatGroupCleanse(false); g=B:CombatGridSettings(); assert(g.x==240 and g.y==-140,'also after switching off')
B.db.combatGrid={x=-300,y=90}; g=B:CombatGridSettings(); assert(g.x==-300 and g.y==90); B:SetCombatGroupCleanse(true); assert(B.db.combatGrid.x==-300)
B.db.combatCleanseGroup=false; B.db.combatGrid={}; g=B:CombatGridSettings(); assert(g.x==240 and g.y==-140,'an older setup, off'); B.db.combatGrid={x=-300}; assert(B:CombatGridSettings().x==-300,'half a place'); B.db.combatGrid={fresh=true}; g=B:CombatGridSettings(); assert(g.x==142 and g.y==-20,g.x..','..g.y); B:SetCombatGroupCleanse(true); B.db.x=500; g=B:CombatGridSettings(); assert(g.x==142 and g.y==-20,'settled when switched on')
B.db.combatCleanseGroup=false; B.db.combatGrid={fresh=true,direction='left-down'}; g=B:CombatGridSettings(); assert(g.x+B:CombatGridLayout(40,g).minX==542,'clear of the icon in every direction')
B.db.combatGrid={fresh=true}; B:SetReminderStyle('cards'); g=B:CombatGridSettings(); assert(g.x>=500+B:CardFootprint()/2,'and of the cards')
B.db.combatGrid={follow=true}; assert(B:CombatGridSettings().x==500-10)
B:SetReminderStyle('icons'); UIParent.GetWidth=function() return 1920 end; B.db.combatGrid={fresh=true}; B.db.x=900; g=B:CombatGridSettings(); local l=B:CombatGridLayout(40,g); assert(g.x+l.minX+l.width<=900-30,'no room on the right, so on the left')
""")

test('Self cleanse backing follows compact and full captions',NATIVE+"""
B.db.combatSelf={size=64}; prepare('PRIEST',{527,528}); local v=B.combatCleanseFrame.cleanseVisuals.Magic
assert(v.kindShade.shown and v.caption.text=='Left click')
B.db.combatSelf.size=32; B:SyncCombatCleanse()
assert(not v.kindShade.shown and v.caption.text=='L')
""")
