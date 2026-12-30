from test_bufftap import test, tests, ADDON

toc=(ADDON/'BuffTap.toc').read_text(encoding='utf-8')
version=next(line.split(':',1)[1].strip() for line in toc.splitlines() if line.startswith('## Version:'))
test('Runtime version exactly matches the packaged TOC',"assert(BuffTap.version=="+repr(version)+")")

probe='''
local make=CreateFrame
CreateFrame=function(...)
 local f=make(...)
 f.SetPoint=function(s,...) local p={...}; if p[1]=='TOPLEFT' then s.position=p end end
 f.SetSize=function(s,w,h) s.w=w; s.h=h end
 f.SetBackdrop=function(s,v) s.backdrop=v end
 return f
end
'''

test('Selected consumable icons have a footer clear of choice labels and timing controls',probe+'''
local B=BuffTap; B:Options()
for _,row in ipairs(B.options.consumableRows) do
 assert(row.location==nil,'per-row Where dropdown removed in favor of top setup pills')
 assert(row.threshold.position[2]>=270)
 if row.strip then
  for _,item in ipairs(row.strip) do
   assert(-item.position[3]>=-row.threshold.position[3]+22,'selected icons must clear refresh line')
   assert(-item.position[3]+item.h<=row.h-5,'selected icons must clear row border')
   assert(item.position[2]>=82 and item.position[2]+item.w<350)
  end
 end
end
''')
for cls in ['DRUID','PALADIN','MAGE','PRIEST','HUNTER','WARLOCK','SHAMAN','ROGUE','WARRIOR']:
 test('Sidebar and weapon layout stay aligned for '+cls,probe+"playerClass='"+cls+"'; "+'''
 BuffTap:Options(); local f=BuffTap.options
 -- 1.32 window: 900 tall with the slimmer 86 px banner; sidebar items are 177 wide on a 36 px rhythm in three labelled groups.
 assert(f.w==932 and f.h==936 and #f.tabs==16 and #f.navSections==3)
 assert(f.pages[1].position[2]==208 and f.pages[1].position[3]==-98)
 local groups={{1,2,3,4,14,16},{5,7,15,6},{9,8,13,10,11,12}}; local expected={}; local y=-134
 for _,group in ipairs(groups) do y=y-24; for _,i in ipairs(group) do if not f.tabs[i].navHidden then expected[i]=y; y=y-36 end end; y=y-4 end
 assert((f.tabs[14].navHidden==true)==(not BuffTap:CanCleanseAnything()))
 for i,t in ipairs(f.tabs) do if expected[i] then assert(t.w==177 and t.h==32 and t.position[2]==10 and t.position[3]==expected[i]) end; f.selectTab(i); assert(f.pages[i].shown) end
 local imbue=BuffTap:WeaponReminderClass()~=nil
 assert(f.weaponClassCard.shown==imbue and f.weaponSectionHeading.shown==imbue)
 for _,edge in ipairs(f.weaponClassCard.edges) do assert(edge.shown==imbue) end
 local y=imbue and (-98-(playerClass=='ROGUE' and 118 or 84)-10) or -98 -- 1.32 weapon cards under the banner, after the resting row
 assert(f.coatingPickers.main.position[3]==y-44 and f.coatingPickers.off.position[3]==y-80)
 if not imbue then assert(math.abs(f.weaponMain.position[3]-(y-41))<=1 and math.abs(f.weaponOff.position[3]-(y-77))<=1) end
 assert(f.closeButton.backdrop and f.closeButton.glyph,'1.18: themed Close button with a drawn glyph')
 ''')

test('Selectors receive opaque clamped mouse-enabled menus',probe+'''
 BuffTap:Options(); local c=BuffTap.options.weaponApply
 assert(c.menu.backdrop and c.menu.selectorStyled and c.visualSelector)
''')

test('Repeated options rendering reuses its frames', '''
 local make=CreateFrame; local count=0
 CreateFrame=function(...) count=count+1; return make(...) end
 BuffTap:Options(); local first=count
 for i=1,20 do BuffTap:Options() end
 assert(count==first,'options rendering must not allocate more frames')
''')

test('Visual options preserve current secure action and profile identity', '''
 local before=BuffTap.action; local id=before.id; local target=before.target; local profile=BuffTap.profileDB:GetCurrentProfile()
 BuffTap:Options(); for i=1,12 do BuffTap.options.selectTab(i) end
 assert(BuffTap.action.id==id and BuffTap.action.target==target)
 assert(BuffTap.profileDB:GetCurrentProfile()==profile)
''')

test('Profile create and rename fields receive focus treatments', '''
 BuffTap:Options(); local p=BuffTap.options.profiles
 assert(p.name.visualFocus and p.name.visualFocusable and p.renameName.visualFocus and p.renameName.visualFocusable)
''')

test('Card visibility includes its decorative edges', '''
 BuffTap:Options(); local T=BuffTap.OptionsTheme; local card=T.Card(BuffTap.options,0,0,100,40)
 T.CardShown(card,false); assert(not card.shown); for _,edge in ipairs(card.edges) do assert(not edge.shown) end
 T.CardShown(card,true); assert(card.shown); for _,edge in ipairs(card.edges) do assert(edge.shown) end
''')

test('Header version sits in the header band beside Close', '''
 local make=CreateFrame
 CreateFrame=function(...)
  local f=make(...); local font=f.CreateFontString
  f.CreateFontString=function(s,...) local text=font(s,...); text.visualParent=s; return text end
  return f
 end
 BuffTap:Options(); local f=BuffTap.options; assert(f.versionText.visualParent==f and f.versionText.text=='v'..BuffTap.version)
''')

print('OPTIONS 1.17.0 CHECKS',len(tests))
