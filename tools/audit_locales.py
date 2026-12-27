#!/usr/bin/env python3
"""Audit all 9 BuffTap locale files (11 WoW client locales) for parity, format safety, and script integrity."""
import re
import sys
from pathlib import Path
from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parent.parent
ADDON = ROOT / "addon" / "BuffTap"
LOCALES = ("deDE", "esES", "frFR", "ptBR", "ruRU", "zhCN", "zhTW", "koKR", "itIT")

ASSIGN_RE = re.compile(r'\[("(?:\\.|[^"\\])*")\]\s*=\s*("(?:\\.|[^"\\])*")')
FMT_RE = re.compile(r'%(?:[-+ #0]*\d*(?:\.\d+)?)?[cdiouxXeEfgGqs%]')
COLOR_RE = re.compile(r'\|c[0-9a-fA-F]{8}')
MOJIBAKE_RE = re.compile(r'\ufffd|Ã[\x80-\xbf©£§¡³ºªª«»±¼½¾¿]|Â[\x80-\xbf\xa0]')


def load_locale(loc: str):
    path = ADDON / "Locales" / f"{loc}.lua"
    raw = path.read_bytes()
    if raw.startswith(b"\xef\xbb\xbf"):
        raise AssertionError(f"{loc}.lua has UTF-8 BOM; save without BOM")
    src = raw.decode("utf-8")
    lua = LuaRuntime(unpack_returned_tuples=True)
    b = lua.table(locale=loc, Locales=lua.table())
    lua.execute(src, "BuffTap", b)
    table = dict(b.Locales[loc].items())
    seen = set()
    for m in ASSIGN_RE.finditer(src):
        k = lua.eval(m.group(1))
        if k in seen:
            raise AssertionError(f"{loc}.lua duplicate key: {k!r}")
        seen.add(k)
    return table


def main():
    dicts = {}
    errors = []
    for loc in LOCALES:
        path = ADDON / "Locales" / f"{loc}.lua"
        if not path.exists():
            errors.append(f"Missing locale file: {path}")
            continue
        try:
            dicts[loc] = load_locale(loc)
        except Exception as exc:
            errors.append(f"{loc}: failed to load ({exc})")

    if not dicts:
        print("LOCALE AUDIT FAILED: no locale files loaded")
        sys.exit(1)

    base_loc = next(iter(dicts))
    base_keys = set(dicts[base_loc])
    for loc, d in dicts.items():
        missing = base_keys - set(d)
        extra = set(d) - base_keys
        if missing:
            errors.append(f"{loc}: missing {len(missing)} keys (e.g. {sorted(missing)[:5]})")
        if extra:
            errors.append(f"{loc}: extra {len(extra)} keys (e.g. {sorted(extra)[:5]})")
        for k, v in d.items():
            if FMT_RE.findall(k) != FMT_RE.findall(v):
                errors.append(f"{loc}: format specifier mismatch on {k!r} => {v!r}")
            if "%1$" in v or "%2$" in v:
                errors.append(f"{loc}: POSIX positional format disallowed in Lua 5.1: {k!r}")
            for code in ("|r", "|T", "|t", "|H", "|h", "|A", "|a"):
                if k.count(code) != v.count(code):
                    errors.append(f"{loc}: escape {code} mismatch on {k!r}")
            if len(COLOR_RE.findall(k)) != len(COLOR_RE.findall(v)):
                errors.append(f"{loc}: color code mismatch on {k!r}")
            if MOJIBAKE_RE.search(v):
                errors.append(f"{loc}: mojibake detected on {k!r} => {v!r}")
            if k.endswith(" ") and not v.endswith(" "):
                errors.append(f"{loc}: missing trailing space on {k!r}")
            if k.startswith(" ") and not v.startswith(" "):
                errors.append(f"{loc}: missing leading space on {k!r}")

    # Script sanity checks for non-Latin locales
    if "ruRU" in dicts:
        cyr = sum(1 for v in dicts["ruRU"].values() if re.search(r'[\u0400-\u04FF]', v))
        if cyr < len(dicts["ruRU"]) * 0.85:
            errors.append(f"ruRU: suspiciously low Cyrillic coverage ({cyr}/{len(dicts['ruRU'])})")
    for cjk_loc in ("zhCN", "zhTW"):
        if cjk_loc in dicts:
            cjk = sum(1 for v in dicts[cjk_loc].values() if re.search(r'[\u4E00-\u9FFF]', v))
            if cjk < len(dicts[cjk_loc]) * 0.85:
                errors.append(f"{cjk_loc}: suspiciously low CJK coverage ({cjk}/{len(dicts[cjk_loc])})")
    if "koKR" in dicts:
        han = sum(1 for v in dicts["koKR"].values() if re.search(r'[\uAC00-\uD7AF]', v))
        if han < len(dicts["koKR"]) * 0.85:
            errors.append(f"koKR: suspiciously low Hangul coverage ({han}/{len(dicts['koKR'])})")

    if errors:
        print(f"LOCALE AUDIT FAILED ({len(errors)} errors):")
        for e in errors[:50]:
            print("  -", e)
        sys.exit(1)
    print(f"LOCALE AUDIT PASS: {len(dicts)} locale files (11 WoW client locales) x {len(base_keys)} keys, 0 errors.")


if __name__ == "__main__":
    main()
