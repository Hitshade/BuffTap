import re
from lupa.lua51 import LuaRuntime
from test_bufftap import test, tests, failures, ADDON
from test_nearby import setup as NEARBY

# Formerly English-only texts now pass through the translation table.
for loc in ('deDE', 'esES', 'frFR', 'ptBR', 'ruRU', 'zhCN', 'zhTW', 'koKR', 'itIT'):
    test('Nearby status line is translated ' + loc, NEARBY + """
local B=BuffTap; platesEnabled=false; refresh()
local key='Enable friendly nameplates (Shift+V).'
assert(B:Text(key)~=key); assert(B.nearbyFrame.status.text==B:Text(key))
""", locale=loc)
    test('Nearby pause status uses the translated pause text ' + loc, NEARBY + """
local B=BuffTap; B.NearbyPauseReason=function() return 'mounted' end; B.NearbyPlayers=function() return {} end
B:UpdateNearbyWindow(); assert(B.nearbyFrame.status.text==B:Text('Paused: mounted'))
""", locale=loc)
    test('Nearby cast error status is translated ' + loc, NEARBY + """
local B=BuffTap; B.db.nearbyEnabled=true; B.NearbyPlayers=function() return {} end; B.NearbyPauseReason=function() return nil end
B.TargetAssignableBuffs=function() return {{}} end; B.nearbyCastError='recipient name ambiguous'
B:UpdateNearbyWindow(); local text=B.nearbyFrame.status.text
assert(text==B:Text('Cast unavailable: %s',B:Text('recipient name ambiguous')) and not text:find('recipient name ambiguous',1,true))
""", locale=loc)
    test('Minimap tooltip shift-click line is translated ' + loc, """
local B=BuffTap; local lines={}; local t={AddLine=function(_,s) lines[#lines+1]=s end}
B.minimapObject.OnTooltipShow(t); local key='Shift-left-click: nearby buffing.'
local found=false; for _,s in ipairs(lines) do if s==B:Text(key) then found=true end end
assert(found and B:Text(key)~=key)
""", locale=loc)
    test('Supply check prefix is translated ' + loc, """
local B=BuffTap; local key='Supply check: %s'; assert(B:Text(key,'x')~='Supply check: x')
assert(B:Text('; other stock is not readable yet')~='; other stock is not readable yet')
""", locale=loc)
test('English status texts stay unchanged', NEARBY + "platesEnabled=false; refresh(); assert(BuffTap.nearbyFrame.status.text=='Enable friendly nameplates (Shift+V).')")

# Static scan: literal texts passed to the translating helpers must exist in every dictionary.
lit = r'"((?:\\.|[^"\\])*)"'
PATTERNS = [r'\bL\(\s*' + lit, r':Text\(\s*' + lit, r'\baddHelp\([^,]+,\s*' + lit,
            r'\baddHelp\([^,]+,\s*(?:L\()?' + lit + r'\)?\s*,\s*(?:L\()?' + lit,
            r'\bcheck\([^,]+,\s*' + lit, r'\bbutton\([^,]+,\s*' + lit, r'\blabel\([^,]+,\s*' + lit,
            r'\.Print\(\s*' + lit, r'\bstatus=\s*' + lit]
# Brand name and developer diagnostics stay English on purpose.
ALLOWED = {'BuffTap', 'Combat probe armed. Get into a fight (ideally with a buff from another player on you); results print when combat ends.',
           'Combat probe results:', 'No readings were taken.'}
try:
    lua = LuaRuntime(unpack_returned_tuples=True)
    for loc in ('deDE', 'esES', 'frFR', 'ptBR', 'ruRU', 'zhCN', 'zhTW', 'koKR', 'itIT'):
        b = lua.table(locale=loc, Locales=lua.table())
        lua.execute((ADDON / 'Locales' / (loc + '.lua')).read_text(encoding='utf-8-sig'), 'BuffTap', b)
        known = set(dict(b.Locales[loc].items()))
        missing = []
        for path in sorted(ADDON.glob('*.lua')):
            if path.name == 'PatchNotes.lua':
                continue
            for n, line in enumerate(path.read_text(encoding='utf-8-sig').splitlines(), 1):
                for p in PATTERNS:
                    for m in re.finditer(p, line):
                        for raw in m.groups():
                            if not raw:
                                continue
                            s = lua.eval('"' + raw + '"')
                            if re.search('[A-Za-z]{2}', s) and s not in known and s not in ALLOWED:
                                missing.append(f'{path.name}:{n} {s}')
        assert not missing, (loc, missing[:10])
        print('PASS Literal translatable texts present', loc); tests.append('Literal translatable texts present ' + loc)
except AssertionError as exc:
    failures.append(('Literal translatable texts present', str(exc)[:300])); print('FAIL Literal translatable texts present ::', str(exc)[:300])

if __name__ == '__main__':
    print('TRANSLATION_GAPS', len(tests), 'PASS', len(failures), 'FAIL')
    if failures: raise SystemExit(1)
