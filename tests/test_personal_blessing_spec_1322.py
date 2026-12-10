from test_bufftap import test

paladin="""
local B=BuffTap
playerClass='PALADIN'; spells={}; book={}; auras={}
spell(20217,'Blessing of Kings',20); spell(19742,'Blessing of Wisdom',4); spell(19740,'Blessing of Might',4)
spell(25894,'Greater Blessing of Wisdom',54)
GetNumSubgroupMembers=function() return 0 end
IsInGroup=function() return false end; IsInRaid=function() return false end
B:InitDB(); B.db.group=false; B.db.buffs.bok=true; B.db.buffs.bow=true; B.db.buffs.bom=true
B.db.priorities.bok=1; B.db.priorities.bow=2; B.db.priorities.bom=3
B:InvalidateRoster()
"""
def personal(name,code): test(name,paladin+code)
wisdom="aura('player',19742,'Blessing of Wisdom'); auras.player[1].sourceUnit='player'; "
personal('Personal blessing keeps own enabled Wisdom below Kings',wisdom+"refresh(); assert(not B.action and B:PersonalBlessingChoice()=='bow')")
personal('Personal blessing refreshes retained Wisdom at its own threshold',wisdom+"auras.player[1].expirationTime=GetTime()+20; B.db.buffSeconds.bow=30; refresh(); assert(B.action and B.action.key=='bow')")
personal('Personal blessing resumes priority when retained aura expires',wisdom+"auras.player[1].expirationTime=GetTime()-1; refresh(); assert(B.action.key=='bok')")
personal('Personal blessing resumes priority after cancellation',wisdom+"refresh(); auras.player={}; B:InvalidateAura(); refresh(); assert(B.action.key=='bok')")
personal('Disabled personal Wisdom never satisfies enabled Kings',wisdom+"B.db.buffs.bow=false; refresh(); assert(B.action.key=='bok')")
personal('Another caster Wisdom does not satisfy own personal blessing',wisdom+"auras.player[1].sourceUnit='party1'; refresh(); assert(B.action.key=='bok')")
personal('Unknown caster Wisdom is not assumed to be ours',wisdom+"auras.player[1].sourceUnit=nil; B.AuraCasterGUID=function() return nil end; refresh(); assert(B.action.key=='bok')")
personal('Readable caster ID can establish personal ownership',wisdom+"auras.player[1].sourceUnit=nil; B.AuraCasterGUID=function() return UnitGUID('player') end; refresh(); assert(not B.action)")
personal('Greater Wisdom is retained as its normal family',"aura('player',25894,'Greater Blessing of Wisdom'); auras.player[1].sourceUnit='player'; refresh(); assert(not B.action and B:PersonalBlessingChoice()=='bow')")
personal('Enabled Might can also be retained',"aura('player',19740,'Blessing of Might'); auras.player[1].sourceUnit='player'; refresh(); assert(not B.action and B:PersonalBlessingChoice()=='bom')")
personal('Tactical blessings are not personal maintenance choices',"aura('player',1044,'Blessing of Freedom'); auras.player[1].sourceUnit='player'; refresh(); assert(B.action.key=='bok' and B:PersonalBlessingChoice()==nil)")
personal('No-expiry owned blessing remains satisfied',wisdom+"auras.player[1].expirationTime=0; refresh(); assert(not B.action)")
personal('Unknown expiry cannot establish personal retention',wisdom+"auras.player[1].expirationTime=nil; assert(B:PersonalBlessingChoice(true)==nil)")
personal('Prepared Kings is refused when own Wisdom appears before input',"refresh(); local old=B.action; assert(old.key=='bok'); "+wisdom+"assert(not B:BlessingActionAllowed(old)); B.button.scripts.PreClick(nil,'LeftButton',false); assert(not B.button.attrs.type1)")
personal('Prepared Wisdom refresh is refused if own Kings replaces it',wisdom+"auras.player[1].expirationTime=GetTime()+20; B.db.buffSeconds.bow=30; refresh(); local old=B.action; assert(old.key=='bow'); auras.player={}; aura('player',20217,'Blessing of Kings'); auras.player[1].sourceUnit='player'; assert(not B:BlessingActionAllowed(old))")
personal('Grouped personal-only reminders retain own blessing',wisdom+"IsInGroup=function() return true end; GetNumSubgroupMembers=function() return 2 end; refresh(); assert(not B.action)")
personal('Legacy group buffing retains its existing policy',wisdom+"IsInGroup=function() return true end; GetNumSubgroupMembers=function() return 2 end; B.db.group=true; B.db.blessingAssignments=false; assert(B:PersonalBlessingChoice()==nil)")
personal('Explicit party self assignment still wins over retained blessing',wisdom+"IsInGroup=function() return true end; GetNumSubgroupMembers=function() return 2 end; B.db.group=true; B.db.blessingAssignments=true; B.db.blessingClasses.PALADIN='bok'; assert(B:BlessingAssignmentsActive() and B:PersonalBlessingChoice()==nil); assert(B:RecipientAllowed(B:FindBuff('bok'),{unit='player',class='PALADIN',group=1}))")

spec="""local B=BuffTap; GetNumSpecGroups=function() return 2 end; active=1;
C_SpecializationInfo={GetActiveSpecGroup=function() return active end}; B:SetSpecEnabled(true);
"""
test('Priority editor isolates edited spec and preserves shared inheritance',spec+"B.db.priorities.motw=5; B:SetEditSpec(1); B:EditorSettings('buffs').priorities.motw=99; assert(B.db.priorities.motw==5); B:SetEditSpec(2); assert(B:EditorSettings('buffs').priorities.motw==5); B:EditorSettings('buffs').priorities.motw=2; assert(B:SituationPreview('solo','buffs',1).priorities.motw==99 and B:SituationPreview('solo','buffs',2).priorities.motw==2)")
test('Actual reorder is per edited spec and runtime follows active spec',spec+"B:Options(); B:SetEditSpec(2); assert(B:MoveBuffPriority('thorns','motw')); assert(B:SituationPreview('solo','buffs',2).priorities.thorns==1 and not B.db.priorities.thorns); refresh(); assert(B.action.key=='motw'); active=2; refresh(); assert(B.action.key=='thorns'); B:SetSpecEnabled(false); refresh(); assert(B.action.key=='motw')")
test('Spec priorities survive normalization and exported profile import',spec+"B:SetSpecValue(2,'buffs','priorities',1,'thorns'); local exported=B:ExportSettings(); B:InitDB(); assert(B:SpecValues(2,'buffs').priorities.thorns==1); B:SetSpecValue(2,'buffs','priorities',3,'thorns'); assert(B:ImportSettings(exported)); assert(B:SpecValues(2,'buffs').priorities.thorns==1)")
test('Priority spec layer is available in every context',spec+"B:SetSpecValue(2,'buffs','priorities',1,'thorns'); for _,context in ipairs({'solo','party','raid'}) do assert(B:SituationPreview(context,'buffs',2).priorities.thorns==1 and B:SituationPreview(context,'buffs',1).priorities.thorns~=1) end")
test('Blessing spec tags show the edited spec without requiring a difference',paladin+spec+"assert(B:SpecTag('buffs',B:FindBuff('bow')):find('Spec 1')); B:SetEditSpec(2); assert(B:SpecTag('buffs',B:FindBuff('bow')):find('Spec 2'))")

test('Spec diagnostics do not convert restricted counts or indexes',"""
local oldSecret=issecretvalue; issecretvalue=function(v) return v==919 or oldSecret(v) end
GetNumSpecGroups=function() return 919 end
C_SpecializationInfo={GetSpecialization=function() return 919 end,
 GetSpecializationInfo=function() error('must not query a restricted spec') end}
local oldNumber=tonumber; tonumber=function(v,...) assert(not issecretvalue(v),'restricted conversion'); return oldNumber(v,...) end
local oldMax=math.max; math.max=function(a,b) assert(not issecretvalue(a) and not issecretvalue(b),'restricted comparison'); return oldMax(a,b) end
local text=table.concat(BuffTap:SpecProbeLines(),'\\n')
assert(text:find('restricted') and text:find('Events seen this session'),text)
""")
test('Spec diagnostics do not count restricted loadout tables',"""
GetNumSpecGroups=function() return 2 end
C_SpecializationInfo={GetSpecialization=function() return 1 end,GetSpecializationInfo=function() return 261,'Spec' end}
C_ClassTalents={GetConfigIDsBySpecID=function() return {secret=true,100,200} end}
local text=table.concat(BuffTap:SpecProbeLines(),'\\n')
assert(text:find('saved loadouts ?',1,true) and not text:find('saved loadouts 2',1,true),text)
""")
