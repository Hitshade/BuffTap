"""Export reviewable CurseForge import snapshots; never upload or edit addon files."""
from pathlib import Path
from hashlib import sha256
import json
from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

def main():
    addon = ROOT / 'addon/BuffTap'
    version = next(line.split(':', 1)[1].strip() for line in (addon/'BuffTap.toc').read_text(encoding='utf-8-sig').splitlines() if line.startswith('## Version:'))
    output = ROOT / '_curseforge/localization/imports' / version
    output.mkdir(parents=True, exist_ok=True)
    dictionaries = {}
    for path in sorted((addon/'Locales').glob('*.lua')):
        lua = LuaRuntime(unpack_returned_tuples=True)
        context = lua.table(locale=path.stem, Locales=lua.table())
        lua.execute(path.read_text(encoding='utf-8-sig'), 'BuffTap', context)
        dictionaries[path.stem] = dict(context.Locales[path.stem].items())
    keys = set(dictionaries['deDE'])
    assert all(set(d) == keys for d in dictionaries.values()), 'Run locale audit before export'
    dictionaries['enUS'] = {key: key for key in keys}
    dictionaries['esMX'] = dict(dictionaries['esES'])
    manifest = {}
    for locale, entries in sorted(dictionaries.items()):
        text = '\n'.join('L['+json.dumps(k, ensure_ascii=False)+'] = '+json.dumps(v, ensure_ascii=False) for k,v in sorted(entries.items()))+'\n'
        lua = LuaRuntime(unpack_returned_tuples=True)
        lua.execute('L = {}\n'+text)
        assert dict(lua.globals().L.items()) == entries, locale+' round-trip failed'
        path = output/(locale+'.txt')
        if path.exists() and path.read_text(encoding='utf-8') != text:
            raise SystemExit('Snapshot exists with different content; preserve it and use a new version.')
        path.write_text(text, encoding='utf-8', newline='\n')
        manifest[locale] = {'phrases': len(entries), 'sha256': sha256(path.read_bytes()).hexdigest()}
    (output/'manifest.json').write_text(json.dumps(manifest, indent=2)+'\n', encoding='utf-8')
    print(f'Exported {len(manifest)} locale snapshots x {len(keys)} phrases; Lua 5.1 round-trips pass. No upload or addon changes.')
    print(output)

if __name__ == '__main__':
    main()
