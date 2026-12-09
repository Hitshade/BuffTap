from test_bufftap import test,ROOT
RECORD=(ROOT/'tests/nearby_preview_record.lua').read_text(encoding='utf-8-sig')
for cls in ('DRUID','WARLOCK','HUNTER','PALADIN'):
 for locale in ('enUS','deDE'):
  test('Helpers card separation '+cls+' '+locale,RECORD+"""
playerClass='"""+cls+"""'; BuffTap:Options(); local f=BuffTap.helperWindow
local function y(c) local p=c.__draw.points[#c.__draw.points]; return p[3] end
-- 1.32 order: Solo thanks (art), Conveniences, then the Class helpers pointer card, all 8 apart. Buff requests live on Nearby.
-- 1.32 mockup: art band, Thank-yous card, Everyday helpers card, More options bar; 12 apart, rows 32 apart.
local function bottom(c) return y(c)-c.__draw.h end
assert(y(f.artCard)==-74 and f.artCard.__draw.h==120 and f.thanksScene.__draw.h==118,'widescreen art banner')
assert(y(f.thanksCard)==-206 and bottom(f.thanksCard)-y(f.conveniencesCard)==10,'thanks/helpers gap')
assert(y(f.checks.helperThanks)-y(f.manualThanks)==30,'rows 30 apart')
assert(f.thanksCard.__draw.w==692 and f.conveniencesCard.__draw.w==692,'full width cards')
assert(f.requests:GetParent()==BuffTap.options.pages[4],'buff requests moved to the Nearby page')
BuffTap:Options()
assert(f.convenienceMore==nil,'no More options bar on Conveniences')
assert(f.thankEmote.shown and f.checks.helperDiscovery.shown and f.dismissMinutes.shown,'open: fine-tuning rows')
assert(y(f.thankEmote)==y(f.thankDelay) and y(f.thankDelay)>y(f.thankMessage),'emote and delay side by side, message below')
local mp=f.thankMessage.__draw.points[#f.thankMessage.__draw.points]; local rp=f.thankMessageReset.__draw.points[#f.thankMessageReset.__draw.points]
assert(rp[2]-(mp[2]+f.thankMessage.__draw.w)==8,'message and Reset gap')
assert(bottom(f.conveniencesCard)-14>=-722,'footer clearance')
assert((f.readiness:IsShown()==true)==(playerClass~='DRUID'))
""",locale)
