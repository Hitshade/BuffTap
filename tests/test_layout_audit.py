# Layout check: controls sharing a row must share a vertical centre and a height, on every page.
from test_bufftap import tests, failures
import layout_audit
BASELINE=0   # every page is clean; keep it that way (use T.PlaceCentered / T.ControlHeight for same-row controls)
def check(cls):
    found=sorted(set(layout_audit.audit(cls)))
    assert len(found)<=BASELINE, '%d findings, baseline %d: %s'%(len(found),BASELINE,found)
for cls in ('DRUID','PALADIN','WARLOCK','HUNTER','SHAMAN','ROGUE','MAGE','PRIEST','WARRIOR'):
    name='Layout audit: same-row controls align (%s)'%cls
    try: check(cls)
    except Exception as exc: failures.append((name,str(exc)[:300])); print('FAIL',name,'::',exc); continue
    tests.append(name); print('PASS',name)

def detects(name,inject,needle):
    try:
        found=layout_audit.audit('PALADIN',inject=inject)
        assert any(needle in finding for finding in found),found
    except Exception as exc:
        failures.append((name,str(exc)[:300])); print('FAIL',name,'::',exc); return
    tests.append(name); print('PASS',name)

detects('Layout audit reports failed page builds',
        "BuffTap:Options(); local f=BuffTap.options; local select=f.selectTab; f.selectTab=function(tab) if tab==2 then error('injected build failure') end; return select(tab) end",
        'page build failed:')
detects('Layout audit reports overlapping sibling controls',
        "BuffTap:Options(); local p=BuffTap.options.pages[1]; for i=1,2 do local b=CreateFrame('Button',nil,p); b:SetSize(90,26); b:SetPoint('TOPLEFT',100+(i-1)*10,-300); b:SetText('audit overlap probe'); b:Show() end",
        'overlapping controls (audit overlap probe')

detects('Layout audit includes small controls',
        "BuffTap:Options(); local p=BuffTap.options.pages[1]; for i=1,2 do local b=CreateFrame('Button',nil,p); b:SetSize(24,24); b:SetPoint('TOPLEFT',100+(i-1)*10,-300); b:SetText('small switch overlap'); b:Show() end",
        'overlapping controls (small switch overlap')

for view in ('buff','camp','supply','nearby','binding','interface'):
    name='Layout audit: translated customization subview '+view
    try:
        found=layout_audit.audit('PRIEST',locale='deDE',inject="BuffTap:Options(); BuffTap.options.selectTab(8); BuffTap:SetAppearanceView('"+view+"')")
        assert not found,found
    except Exception as exc:
        failures.append((name,str(exc)[:300])); print('FAIL',name,'::',exc)
    else:
        tests.append(name); print('PASS',name)

for loc in ('deDE','esES','frFR','ptBR','ruRU','zhCN','zhTW','koKR','itIT'):
    name='Layout audit: translated pages '+loc
    try:
        found=layout_audit.audit('PALADIN',locale=loc)
        assert not found,found
    except Exception as exc:
        failures.append((name,str(exc)[:300])); print('FAIL',name,'::',exc)
    else:
        tests.append(name); print('PASS',name)

for cls in ('DRUID','PALADIN','PRIEST'):
    name='Layout audit: combat cleansing subview '+cls
    try:
        found=layout_audit.audit(cls,inject="BuffTap:Options(); BuffTap.options.selectTab(14); BuffTap:SetCleanseView('combat')")
        assert not found,found
    except Exception as exc:
        failures.append((name,str(exc)[:300])); print('FAIL',name,'::',exc)
    else:
        tests.append(name); print('PASS',name)
