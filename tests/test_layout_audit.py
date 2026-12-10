# Layout check: controls sharing a row must share a vertical centre and a height, on every page.
from test_bufftap import tests, failures
import layout_audit
BASELINE=0   # every page is clean; keep it that way (use T.PlaceCentered / T.ControlHeight for same-row controls)
def check(cls):
    found=sorted(set(layout_audit.audit(cls)))
    assert len(found)<=BASELINE, '%d findings, baseline %d: %s'%(len(found),BASELINE,found)
for cls in ('DRUID','PALADIN','WARLOCK','HUNTER','SHAMAN','ROGUE'):
    name='Layout audit: same-row controls align (%s)'%cls
    try: check(cls)
    except Exception as exc: failures.append((name,str(exc)[:300])); print('FAIL',name,'::',exc); continue
    tests.append(name); print('PASS',name)
