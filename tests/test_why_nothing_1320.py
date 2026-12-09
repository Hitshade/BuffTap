# 1.32 "Why nothing is showing" health check and the per-buff group threshold link. Mocked game API only.
from test_bufftap import test, tests, failures

test('Why nothing: quiet state reads as normal',"local B=BuffTap; B:InitDB(); B.reason='nothing actionable'; B.action=nil; local t=table.concat(B:WhyNothingLines(),'\\n'); assert(t:find('normal quiet state',1,true),t); assert(t:find('OK     BuffTap is on',1,true),t)")
test('Why nothing: master switch off is named',"local B=BuffTap; B:InitDB(); B.db.enabled=false; B.reason='disabled'; B.action=nil; local t=table.concat(B:WhyNothingLines(),'\\n'); assert(t:find('switched off',1,true) and t:find('CHECK  BuffTap is switched off',1,true),t)")
test('Why nothing: hidden buff data and errors are flagged',"local B=BuffTap; B:InitDB(); B.reason='Buff information unavailable or incomplete'; B.action=nil; B.buffDataUnavailable=true; B.lastError='boom'; local t=table.concat(B:WhyNothingLines(),'\\n'); assert(t:find('not sharing buff information',1,true) and t:find('Last error: boom',1,true),t)")
test('Why nothing: report and check-up include it',"local B=BuffTap; B:InitDB(); B.reason='mounted'; B.action=nil; local r=B:ReportText('why',false); assert(r:find('Why nothing is showing',1,true) and r:find('mounted',1,true),r); local c=table.concat(B:CheckupLines(),'\\n'); assert(c:find('== Why nothing is showing ==',1,true),c)")
test('Why nothing: Diagnostics page has the button',"BuffTap:Options(); local f=BuffTap.options; assert(f.whyNothing~=nil and f.whyNothing.scripts.OnClick)")

# Hunter report: an aspect that is not a chosen reminder must not hide the chosen one.
_HUNTER="playerClass='HUNTER'; spells={}; book={}; spell(13165,'Aspect of the Hawk',10); spell(5118,'Aspect of the Cheetah',10); BuffTap.bookDirty=true; BuffTap.db.buffs['aspect-monkey']=false; "
test('Hawk reminder shows while an unchosen Cheetah aspect is active',_HUNTER+"aura('player',5118,'Aspect of the Cheetah'); refresh(); assert(BuffTap.action and BuffTap.action.key=='aspect-hawk',BuffTap.reason)")
test('A chosen Cheetah aspect still covers the Hawk reminder',_HUNTER+"BuffTap.db.buffs['aspect-cheetah']=true; BuffTap.coverCache=nil; aura('player',5118,'Aspect of the Cheetah'); refresh(); assert(not (BuffTap.action and BuffTap.action.key=='aspect-hawk'))")
test('Hawk active still means nothing to do',_HUNTER+"aura('player',13165,'Aspect of the Hawk'); refresh(); assert(not BuffTap.action)")
