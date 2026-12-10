# Layout audit: same-row controls should share a vertical centre and a height. Prints findings per class.
# Run: python3 tests/layout_audit.py [CLASS ...]   (findings only; test_layout_audit.py ratchets the count)
import sys, json
from pathlib import Path
from lupa.lua51 import LuaRuntime
ROOT=Path(__file__).resolve().parents[1]; ADDON=ROOT/'addon/BuffTap'
def audit(cls,locale=None,inject=None):
    lua=LuaRuntime(unpack_returned_tuples=True)
    lua.execute((ROOT/'tests/mock.lua').read_text())
    if locale: lua.execute("GetLocale=function() return "+json.dumps(locale)+" end")
    ns=lua.table()
    for f in [l.strip() for l in (ADDON/'BuffTap.toc').read_text().splitlines() if l.strip().endswith('.lua')]:
        lua.execute((ADDON/f).read_text(encoding='utf-8-sig'),'BuffTap',ns)
    lua.execute("if BuffTapDB==nil then BuffTapDB={group=false,groupDefaultVersion=1,helperDismiss=false,helperDismissMinutes=0,moreOptions={buffs=true,consumables=true,weapons=true}} end")
    lua.execute('BuffTap:InitDB(); BuffTap:Refresh()')
    lua.execute((ROOT/'tests/nearby_preview_record.lua').read_text(encoding='utf-8-sig'))
    lua.execute((ROOT/'tests/layout_audit.lua').read_text())
    if inject: lua.execute("playerClass="+json.dumps(cls)+"; "+inject)
    res=lua.eval("AUDIT('%s')"%cls)
    return [res[i] for i in range(1,len(res)+1)]
if __name__=='__main__':
    for cls in (sys.argv[1:] or ['DRUID']):
        out=audit(cls); print('==',cls,len(out),'findings')
        for l in sorted(set(out)): print(' ',l)
