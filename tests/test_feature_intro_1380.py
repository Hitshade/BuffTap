from test_bufftap import test

INTRO="""
local B=BuffTap
local g=B.profileDB.global
g.patchNotesSeen='1.37.4'
g.featureIntroSeen=nil
B.db.welcomeSeen=true
IsInInstance=function() return false end
"""
test("Module intro takes priority without disabling older introductions",INTRO+"""
g.cardIntroSeen=nil; g.placeIntroSeen=nil
B:ScheduleWelcome()
assert(B.timers['feature-intro'] and not B:CardIntroPending() and not B:PlaceIntroPending())
advance(9)
local f=B.featureIntro; assert(f and f:IsShown())
f.keep.scripts.OnClick(f.keep)
assert(not f:IsShown() and g.featureIntroSeen and not B:CardIntroPending() and not B:PlaceIntroPending())
B:ScheduleWelcome(); advance(10); assert(not f:IsShown())
""")
test("Fresh account skips the Features popup",INTRO+"""
g.patchNotesSeen=nil; g.characterSetups=nil; B.profileDB.sv.profileKeys={me='x'}
B.db.welcomeSeen=nil; B.db.onboardingVersion=nil
B:ScheduleWelcome(); assert(g.featureIntroSeen)
B:FinishOnboarding(); advance(10); assert(not B.featureIntro)
""")
test("Module intro waits for a safe moment and retries an interrupted welcome",INTRO+"""
combat=true; B:ScheduleWelcome(); advance(9); assert(not B.featureIntro)
combat=false; IsInInstance=function() return true end; B:ShowFeatureIntro(); assert(not B.featureIntro)
IsInInstance=function() return false end; B:ScheduleWelcome(); advance(9)
local f=B.featureIntro; assert(f:IsShown())
combat=true; f.scripts.OnEvent(f); assert(not f:IsShown() and not g.featureIntroSeen)
combat=false; advance(16); assert(f:IsShown())
""")
test("Returning player finishes setup before Features and older announcements wait",INTRO+"""
B.db.welcomeSeen=nil; B.db.onboardingVersion=nil; B.db.placeEnabled=false; B.db.placeRules={}
g.cardIntroSeen=true; g.placeIntroSeen=nil
B:ScheduleWelcome(); advance(4); assert(not B.featureIntro and not g.featureIntroSeen)
B:FinishOnboarding(); advance(9)
local f=B.featureIntro; assert(f:IsShown() and not B.placeIntro)
f.keep.scripts.OnClick(f.keep); assert(not B:PlaceIntroPending() and not g.placeIntroSeen)
B.featureIntroSession=nil
B:ScheduleWelcome(); advance(9); assert(B.placeIntro:IsShown() and not f:IsShown())
""")
for loc in ('enUS','deDE','frFR','esES','itIT','ptBR','ruRU','koKR','zhCN','zhTW'):
    test("Features introduction opens the correct page without changing preferences "+loc,INTRO+"""
local before=B:ModuleOn("nearby")
B:ShowFeatureIntro(true)
local f=B.featureIntro; assert(f:IsShown())
assert(f.update.text:find('1.38.0',1,true) and not f.update.text:find('beta',1,true))
assert(f.update.text==B:Text("New in BuffTap %s","1.38.0"))
assert(f.art.texture:find('BannerSituational',1,true) and not f.rows and #f.rules==2)
assert(f.headline.text==B:Text("Your BuffTap. Your way."))
assert(f.pitch.text==B:Text("BuffTap is now modular."))
local subtitle="From simple one-key buffing to a complete raid toolkit."
assert(f.intro.text==B:Text(subtitle) and (B.locale=="enUS" or f.intro.text~=subtitle))
assert(#f.benefits==3)
for i,asset in ipairs({"NavCustomization","NavPatchNotes","NavDiagnostics"}) do
 local row=f.benefits[i]
 assert(row.icon.texture:find(asset,1,true) and row.body.text:find("|r",1,true))
 assert(row.icon.width==16 and row.icon.height==16)
end
assert(f.choose.text==B:Text('Explore features') and f.keep.text==B:Text('Got it!'))
if B.locale~='enUS' then
 assert(f.headline.text~='Your BuffTap. Your way.' and f.update.text~='New in BuffTap 1.38.0' and f.choose.text~='Explore features')
end
f.choose.scripts.OnClick(f.choose)
assert(g.featureIntroSeen and not f:IsShown() and B.options.activeTab==17 and B:ModuleOn("nearby")==before)
""",locale=loc)

test("Update replay fits longer lines and keeps the selected character setup",INTRO+"""
g.featureIntroSeen=true
local previous=BuffTapDB.modulesOff
local sound=B.db.sound
SlashCmdList.BUFFTAP('new')
local f=B.featureIntro
assert(f and f:IsShown())
local height=f.height
local rows=f.benefits
local positions={}
for _,row in ipairs(rows) do
 for _,region in ipairs({row.icon,row.body}) do
  region.SetPoint=function(s,anchor,x,y) positions[s]={x=x,y=y} end
 end
end
rows[2].body.GetStringHeight=function() return 72 end
f.keep.scripts.OnClick(f.keep)
SlashCmdList.BUFFTAP('new')
assert(f==B.featureIntro and f:IsShown() and f.height>height)
assert(f.rules[1].width==42 and f.rules[2].width==42)
for _,row in ipairs(rows) do
 assert(positions[row.icon].x==positions[rows[1].icon].x)
 assert(positions[row.body].x==positions[row.icon].x+26)
 assert(positions[row.body].y==positions[row.icon].y)
end
assert(positions[rows[2].body].y-positions[rows[3].body].y>=82)
f.keep.scripts.OnClick(f.keep)
assert(not f:IsShown() and g.featureIntroSeen and BuffTapDB.modulesOff==previous and B.db.sound==sound)
""")
