#!/usr/bin/env python3
"""Canonical BuffTap build, verification, and local WoW Forever installer.

Enforces:
1. Single-root repository layout (no parent-relative ../releases hacks).
2. Mandatory docs/HANDOFF.md gate: target version MUST appear in the top two
   '## ' sections of docs/HANDOFF.md before packaging or installing.
2b. Mandatory _briefs/ sequential numbering gate: every active item in _briefs/
   (except _briefs/archive/) MUST start with a unique 3-digit prefix 'NNN-'.
3. Five-file version parity (BuffTap.toc, Engine.lua, PatchNotes.lua,
   CHANGELOG.md, RELEASE-NOTES.md).
4. PatchNotes.lua constraints (exact 10 versions, <= 24 KiB, no em/en dashes).
5. tools/audit_locales.py pass (0 errors) and Lua 5.1 compilation of every TOC
   Lua module via lupa.lua51.
6. Safe packaging (excludes the 5 unregistered sound source .ogg files) with
   testzip() + byte-for-byte verification, receipt generation, safe local
   WoW Forever installation (never touching WTF/SavedVariables), and automatic
   rotation of pre-install backups beyond the 5 newest into _archive/.

Usage:
  python tools/build_and_install.py --status
  python tools/build_and_install.py --check
  python tools/build_and_install.py --build [--overwrite]
  python tools/build_and_install.py --build --install [--overwrite]
  python tools/build_and_install.py --install-existing
"""

from __future__ import annotations

import argparse
import json
import re
import shutil
import subprocess
import sys
from datetime import datetime, timezone
from hashlib import sha256
from pathlib import Path, PurePosixPath
from zipfile import ZIP_DEFLATED, BadZipFile, ZipFile
from zlib import error as ZlibError

EXCLUDED_ADDON_RELPATHS = {
    "Media/Sounds/BuffTapAmber.ogg",
    "Media/Sounds/BuffTapRipple.ogg",
    "Media/Sounds/BuffTapSilver.ogg",
    "Media/Sounds/BuffTapSoftPluck.ogg",
    "Media/Sounds/BuffTapWood.ogg",
}
EXCLUDED_FILENAMES = {"luac.out", ".DS_Store", "Thumbs.db"}
EXCLUDED_SUFFIXES = {".bak", ".pyc", ".orig"}

DEFAULT_WOW_ADDON_DIR = Path(r"C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap")
HANDOFF_WARN_BYTES = 25 * 1024


def fail(msg: str) -> "NoReturn":
    print(f"BUILD GATE FAILED: {msg}", file=sys.stderr)
    sys.exit(1)


def read_toc_version_and_files(toc_path: Path) -> tuple[str, list[str]]:
    if not toc_path.is_file():
        fail(f"Missing TOC file: {toc_path}")
    text = toc_path.read_text(encoding="utf-8-sig")
    m = re.search(r"^##\s*Version:\s*(\S+)\s*$", text, re.MULTILINE)
    if not m:
        fail("Could not parse '## Version:' from BuffTap.toc")
    version = m.group(1)
    toc_entries: list[str] = []
    for raw in text.splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        toc_entries.append(line.replace("\\", "/"))
    return version, toc_entries


def check_handoff_gate(handoff_path: Path, version: str) -> str:
    if not handoff_path.is_file():
        fail(f"Missing handoff log: {handoff_path}")
    text = handoff_path.read_text(encoding="utf-8")
    sections = re.split(r"(?m)^##\s+", text)
    # Ignore any preamble and the mutable '## Active Baton' header when checking the top 2 history entries.
    entries = [s for s in sections[1:] if not s.lstrip().lower().startswith("active baton")]
    top_two = "\n## ".join(entries[:2])
    if version not in top_two:
        fail(
            f"Mandatory docs/HANDOFF.md gate: version '{version}' is not documented "
            f"in the top entries of docs/HANDOFF.md. Prepend or update the top "
            f"'## {version} ...' entry in docs/HANDOFF.md BEFORE building or installing."
        )
    return top_two


def print_status_snapshot(root: Path, addon_dir: Path, handoff_path: Path) -> None:
    def git_out(*git_args: str) -> str:
        proc = subprocess.run(["git", *git_args], cwd=root, capture_output=True, text=True)
        return proc.stdout.strip() if proc.returncode == 0 else "unavailable"

    branch = git_out("rev-parse", "--abbrev-ref", "HEAD")
    head = git_out("rev-parse", "--short", "HEAD")
    dirty_lines = [ln for ln in git_out("status", "--short").splitlines() if ln.strip()]
    version, _ = read_toc_version_and_files(addon_dir / "BuffTap.toc")

    def latest_receipt(folder: Path, pattern: str) -> str:
        if not folder.is_dir():
            return "none"
        matches = sorted(folder.glob(pattern), key=lambda p: p.stat().st_mtime, reverse=True)
        if not matches:
            return "none"
        try:
            data = json.loads(matches[0].read_text(encoding="utf-8"))
            sha = str(data.get("sha256", ""))[:12]
            return f"{data.get('version', matches[0].stem)} ({data.get('bytes', '?')} B, sha256:{sha}...)"
        except Exception:
            return matches[0].name

    latest_stable = latest_receipt(root / "_releases" / "receipts", "BuffTap-*-build.json")
    latest_beta = latest_receipt(root / "_releases" / "betas", "BuffTap-*-receipt.json")

    suite_summary = "none"
    reviews_dir = root / "docs" / "reviews"
    if reviews_dir.is_dir():
        logs = sorted(reviews_dir.glob("*-full-suite.txt"), key=lambda p: p.stat().st_mtime, reverse=True)
        if logs:
            tail = logs[0].read_text(encoding="utf-8", errors="ignore").splitlines()[-10:]
            final_line = next((ln.strip() for ln in reversed(tail) if "RELEASE_FINAL" in ln), "no RELEASE_FINAL")
            suite_summary = f"{logs[0].name}: {final_line}"

    next_brief = check_briefs_numbering_gate(root)
    print(f"REPO:    branch={branch} | HEAD={head} | dirty={len(dirty_lines)} file(s)")
    print(f"VERSION: {version} (BuffTap.toc) | next_brief={next_brief:03d}")
    print(f"STABLE:  {latest_stable}")
    print(f"BETA:    {latest_beta}")
    print(f"SUITE:   {suite_summary}")

    if handoff_path.is_file():
        handoff_bytes = handoff_path.stat().st_size
        print(f"HANDOFF: {handoff_bytes} B (warn > {HANDOFF_WARN_BYTES} B)")
        if handoff_bytes > HANDOFF_WARN_BYTES:
            print(
                f"WARNING: docs/HANDOFF.md is {handoff_bytes} B (> {HANDOFF_WARN_BYTES} B) — "
                "roll older entries into docs/archive/handoffs/ to save agent tokens."
            )
        text = handoff_path.read_text(encoding="utf-8")
        sections = re.split(r"(?m)^##\s+", text)
        baton = next((s.strip() for s in sections[1:] if s.lstrip().lower().startswith("active baton")), None)
        if baton:
            print("\n## " + baton)


def check_briefs_numbering_gate(root: Path) -> int:
    briefs_dir = root / "_briefs"
    if not briefs_dir.is_dir():
        return 0
    num_re = re.compile(r"^(\d{3})-.+")
    seen: dict[int, str] = {}

    arch_dir = briefs_dir / "archive"
    if arch_dir.is_dir():
        for p in arch_dir.iterdir():
            m = num_re.match(p.name)
            if m:
                n = int(m.group(1))
                if n in seen:
                    fail(f"Duplicate brief number {n:03d} in _briefs/archive/: '{p.name}' conflicts with '{seen[n]}'")
                seen[n] = f"archive/{p.name}"

    unnumbered: list[str] = []
    for p in sorted(briefs_dir.iterdir(), key=lambda x: x.name):
        if p.name == "archive" and p.is_dir():
            continue
        m = num_re.match(p.name)
        if not m:
            unnumbered.append(p.name)
            continue
        n = int(m.group(1))
        if n in seen:
            fail(f"Duplicate brief number {n:03d} in _briefs/: '{p.name}' conflicts with '{seen[n]}'")
        seen[n] = p.name

    next_num = (max(seen.keys()) + 1) if seen else 1
    if unnumbered:
        fail(
            f"Every active item in _briefs/ (except archive/) must start with a unique 3-digit "
            f"prefix 'NNN-' (next available: {next_num:03d}-...). Found unnumbered: {', '.join(unnumbered)}"
        )
    return next_num


def verify_five_version_files(addon_dir: Path, version: str) -> dict[str, int]:
    engine_text = (addon_dir / "Engine.lua").read_text(encoding="utf-8-sig")
    if not re.search(rf'\bB\.version\s*=\s*"{re.escape(version)}"', engine_text):
        fail(f'Engine.lua B.version does not match "{version}"')

    patch_path = addon_dir / "PatchNotes.lua"
    patch_bytes = patch_path.read_bytes()
    patch_text = patch_bytes.decode("utf-8-sig")
    versions = re.findall(r'version\s*=\s*"([^"]+)"', patch_text)
    if not versions:
        fail("PatchNotes.lua has no version entries")
    if versions[0] != version:
        fail(f'PatchNotes.lua first entry is "{versions[0]}", expected "{version}"')
    if len(versions) != 10:
        fail(f"PatchNotes.lua must keep exact 10 versions, found {len(versions)}")
    if len(patch_bytes) > 24576:
        fail(f"PatchNotes.lua exceeds 24 KiB ceiling ({len(patch_bytes)} bytes)")
    if "\u2014" in patch_text or "\u2013" in patch_text:
        fail("PatchNotes.lua contains forbidden em/en dash characters")

    for doc_name in ("CHANGELOG.md", "RELEASE-NOTES.md"):
        first_line = (addon_dir / doc_name).read_text(encoding="utf-8-sig").splitlines()[0].strip()
        expected = f"# BuffTap {version}"
        if first_line != expected:
            fail(f'{doc_name} line 1 is "{first_line}", expected "{expected}"')

    return {"patch_notes_bytes": len(patch_bytes), "patch_notes_versions": len(versions)}


def run_locale_audit(root: Path) -> None:
    auditor = root / "tools" / "audit_locales.py"
    if not auditor.is_file():
        fail(f"Missing locale auditor: {auditor}")
    proc = subprocess.run(
        [sys.executable, str(auditor)],
        cwd=str(root),
        capture_output=True,
        text=True,
    )
    if proc.returncode != 0:
        fail(f"tools/audit_locales.py failed:\n{proc.stdout}\n{proc.stderr}")
    print(proc.stdout.strip())


def compile_toc_lua_files(addon_dir: Path, toc_entries: list[str]) -> int:
    try:
        from lupa.lua51 import LuaRuntime
    except ImportError as exc:
        fail(f"lupa.lua51 is required for Lua 5.1 compilation checks ({exc})")

    lua = LuaRuntime()
    compile_fn = lua.eval("function(src, name) local f, err = loadstring(src, name); assert(f, err) end")
    compiled = 0
    toc_lua_set = set()
    for rel in toc_entries:
        p = addon_dir / rel
        if not p.is_file():
            fail(f"BuffTap.toc references missing file: addon/BuffTap/{rel}")
        if rel.lower().endswith(".lua"):
            toc_lua_set.add(rel)
            compile_fn(p.read_text(encoding="utf-8-sig"), f"@{rel}")
            compiled += 1
    for p in sorted(addon_dir.rglob("*.lua")):
        rel = p.relative_to(addon_dir).as_posix()
        if rel not in toc_lua_set and rel not in EXCLUDED_ADDON_RELPATHS:
            fail(f"Unlisted .lua file in addon/BuffTap not present in BuffTap.toc: {rel}")
    return compiled


def collect_package_files(addon_dir: Path) -> dict[str, bytes]:
    files: dict[str, bytes] = {}
    for p in sorted(addon_dir.rglob("*")):
        if not p.is_file():
            continue
        if "__pycache__" in p.parts or p.name in EXCLUDED_FILENAMES or p.suffix.lower() in EXCLUDED_SUFFIXES:
            continue
        rel = p.relative_to(addon_dir).as_posix()
        if rel in EXCLUDED_ADDON_RELPATHS:
            continue
        files[f"BuffTap/{rel}"] = p.read_bytes()
    return files


def package_paths_for_version(root: Path, version: str) -> tuple[Path, Path, Path | None, bool]:
    is_prerelease = "-" in version
    if is_prerelease:
        betas_dir = root / "_releases" / "betas"
        betas_dir.mkdir(parents=True, exist_ok=True)
        pkg = betas_dir / f"BuffTap-{version}.zip"
        receipt = betas_dir / f"BuffTap-{version}-receipt.json"
        sha_file = None
    else:
        rel_dir = root / "_releases"
        rec_dir = rel_dir / "receipts"
        rel_dir.mkdir(parents=True, exist_ok=True)
        rec_dir.mkdir(parents=True, exist_ok=True)
        pkg = rel_dir / f"BuffTap-{version}.zip"
        receipt = rec_dir / f"BuffTap-{version}-build.json"
        sha_file = rec_dir / f"BuffTap-{version}.zip.sha256"
    return pkg, receipt, sha_file, is_prerelease


def build_package(
    root: Path,
    version: str,
    files: dict[str, bytes],
    lua_compiled: int,
    overwrite: bool,
) -> dict:
    pkg_path, receipt_path, sha_file, is_prerelease = package_paths_for_version(root, version)
    if pkg_path.exists() and not overwrite:
        fail(f"Package already exists: {pkg_path} (pass --overwrite to rebuild)")

    with ZipFile(pkg_path, "w", ZIP_DEFLATED, compresslevel=9) as zf:
        for arcname, data in files.items():
            zf.writestr(arcname, data)

    with ZipFile(pkg_path, "r") as zf:
        bad = zf.testzip()
        if bad is not None:
            fail(f"Corrupt ZIP entry reported by testzip(): {bad}")
        if set(zf.namelist()) != set(files.keys()):
            fail("Packaged ZIP entry list does not match expected file set")
        for arcname, expected_bytes in files.items():
            if zf.read(arcname) != expected_bytes:
                fail(f"Byte mismatch inside ZIP for {arcname}")

    pkg_bytes = pkg_path.read_bytes()
    pkg_sha = sha256(pkg_bytes).hexdigest()
    manifest = {name: sha256(data).hexdigest() for name, data in files.items()}

    receipt = {
        "version": version,
        "created_utc": datetime.now(timezone.utc).isoformat(),
        "package": str(pkg_path),
        "bytes": len(pkg_bytes),
        "sha256": pkg_sha,
        "files": len(files),
        "lua_compiled": lua_compiled,
        "prerelease": is_prerelease,
        "published": False,
        "native_gameplay_verified": False,
        "manifest": manifest,
    }
    receipt_path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
    if sha_file is not None:
        sha_file.write_text(f"{pkg_sha}  {pkg_path.name}\n", encoding="utf-8")
    return receipt


def rotate_old_backups(root: Path, keep: int) -> int:
    betas_dir = root / "_releases" / "betas"
    arch_dir = root / "_archive" / "old-install-backups"
    backups = sorted(
        betas_dir.glob("*before-*.zip"),
        key=lambda p: p.stat().st_mtime,
        reverse=True,
    )
    moved = 0
    if len(backups) > keep:
        arch_dir.mkdir(parents=True, exist_ok=True)
        for old_bak in backups[keep:]:
            dest = arch_dir / old_bak.name
            if not dest.exists():
                shutil.move(str(old_bak), str(dest))
                moved += 1
    return moved


def find_rollback_zip(root: Path, prior: dict[str, bytes]) -> Path | None:
    """Find one local ZIP containing every byte about to be replaced."""
    if not prior:
        return None
    releases = root / "_releases"
    for folder in (releases, releases / "betas", releases / "archive",
                   root / "_archive" / "old-install-backups"):
        paths = folder.rglob("*.zip") if folder.name == "archive" else folder.glob("*.zip")
        for path in sorted(paths, reverse=True, key=lambda p: p.name):
            try:
                with ZipFile(path) as zf:
                    if len(zf.namelist()) != len(zf.NameToInfo):
                        continue
                    if all(zf.getinfo(k).file_size == len(v) for k, v in prior.items()) and all(
                        zf.read(k) == v for k, v in prior.items()
                    ) and zf.testzip() is None:
                        return path
            except (OSError, KeyError, BadZipFile, RuntimeError, EOFError, ValueError, ZlibError):
                continue
    return None


def install_package(
    root: Path,
    version: str,
    pkg_path: Path,
    manifest: dict[str, str],
    expected_sha: str,
    addon_dest: Path,
    keep_backups: int,
) -> dict:
    if not pkg_path.is_file():
        fail(f"Package ZIP not found: {pkg_path}")
    actual_sha = sha256(pkg_path.read_bytes()).hexdigest()
    if actual_sha != expected_sha:
        fail(f"Package SHA-256 mismatch ({actual_sha} != {expected_sha})")

    resolved_dest = addon_dest.resolve()
    if any(part.casefold() in {"wtf", "savedvariables"} for part in resolved_dest.parts):
        fail("Refusing path inside WTF or SavedVariables")
    if (resolved_dest.parent.name.casefold(), resolved_dest.name.casefold()) != ("addons", "bufftap"):
        fail(f"Target must be the BuffTap directory inside AddOns: {addon_dest}")
    if not resolved_dest.is_dir() or addon_dest.is_symlink():
        fail(f"Target WoW AddOns folder missing or symlink: {addon_dest}")

    betas_dir = root / "_releases" / "betas"
    betas_dir.mkdir(parents=True, exist_ok=True)
    stamp = datetime.now().strftime("%Y%m%d-%H%M%S")
    backup_path = betas_dir / f"installed-before-{version}-{stamp}.zip"

    staged: list[tuple[str, Path, bytes]] = []
    with ZipFile(pkg_path, "r") as zf:
        if zf.testzip() is not None:
            fail("Package failed testzip() prior to installation")
        for arcname in zf.namelist():
            posix = PurePosixPath(arcname)
            if posix.parts[0] != "BuffTap" or ".." in posix.parts or posix.is_absolute():
                fail(f"Unsafe archive entry path: {arcname}")
            dest_file = resolved_dest.joinpath(*posix.parts[1:])
            if dest_file.resolve() != dest_file:
                fail(f"Archive path resolves through a link: {arcname}")
            data = zf.read(arcname)
            if sha256(data).hexdigest() != manifest[arcname]:
                fail(f"Manifest hash mismatch for {arcname}")
            staged.append((arcname, dest_file, data))

    # This is an overlay install. Extra files stay put, and identical files
    # need no write. Only the previous contents of changed files are at risk.
    prior = {}
    writes = []
    for arcname, dest_file, data in staged:
        if dest_file.is_file():
            old = dest_file.read_bytes()
            if old == data:
                continue
            prior[arcname] = old
        writes.append((arcname, dest_file, data))
    recovery = find_rollback_zip(root, prior)
    created = bool(prior) and recovery is None
    if created:
        existing_files = sorted(
            p for p in resolved_dest.rglob("*") if p.resolve() == p and p.is_file()
        )
        with ZipFile(backup_path, "x", ZIP_DEFLATED, compresslevel=6) as bak_zf:
            for existing in existing_files:
                rel_arc = "BuffTap/" + existing.relative_to(resolved_dest).as_posix()
                bak_zf.writestr(rel_arc, existing.read_bytes())
        with ZipFile(backup_path, "r") as bak_zf:
            if bak_zf.testzip() is not None:
                fail(f"Backup ZIP failed testzip(): {backup_path}")
        recovery = backup_path

    for _, dest_file, data in writes:
        dest_file.parent.mkdir(parents=True, exist_ok=True)
        dest_file.write_bytes(data)
    for arcname, dest_file, data in staged:
        if dest_file.read_bytes() != data:
            fail(f"Post-install byte verification failed for {arcname}")

    rotated = rotate_old_backups(root, keep=keep_backups) if created else 0
    is_prerelease = "-" in version
    inst_dir = betas_dir if is_prerelease else (root / "_releases" / "receipts")
    inst_dir.mkdir(parents=True, exist_ok=True)
    inst_receipt_path = inst_dir / f"BuffTap-{version}-installed.json"
    result = {
        "version": version,
        "installed_utc": datetime.now(timezone.utc).isoformat(),
        "destination": str(resolved_dest),
        "backup": str(recovery) if recovery else None,
        "backup_status": "created" if created else "reused" if recovery else "unnecessary",
        "backup_files": len(existing_files) if created else 0,
        "replaced_files": list(prior),
        "verified_files": len(staged),
        "package_sha256": expected_sha,
        "published": not is_prerelease,
        "saved_settings_accessed": False,
        "old_backups_rotated_to_archive": rotated,
    }
    inst_receipt_path.write_text(json.dumps(result, indent=2) + "\n", encoding="utf-8")
    return result


def main() -> None:
    parser = argparse.ArgumentParser(description="Verify, package, and locally install BuffTap.")
    parser.add_argument("--status", action="store_true", help="Print a compact single-call repo, version, artifact, suite, and Active Baton snapshot.")
    parser.add_argument("--check", action="store_true", help="Run all preflight & HANDOFF.md gates without writing a package.")
    parser.add_argument("--build", action="store_true", help="Package BuffTap-<version>.zip and write build receipt.")
    parser.add_argument("--install", action="store_true", help="Install the newly built package into WoW Forever with backup.")
    parser.add_argument("--install-existing", action="store_true", help="Install an already-built package receipt for the current TOC version.")
    parser.add_argument("--overwrite", action="store_true", help="Allow overwriting an existing package ZIP for the same version.")
    parser.add_argument("--wow-addon-dir", type=Path, default=DEFAULT_WOW_ADDON_DIR, help="Target AddOns/BuffTap folder.")
    parser.add_argument("--keep-backups", type=int, default=5, help="Number of newest pre-install backups to retain in _releases/betas/ (older move to _archive/).")
    args = parser.parse_args()

    if not (args.status or args.check or args.build or args.install or args.install_existing):
        args.check = True

    root = Path(__file__).resolve().parents[1]
    addon_dir = root / "addon" / "BuffTap"
    handoff_path = root / "docs" / "HANDOFF.md"

    if args.status and not (args.check or args.build or args.install or args.install_existing):
        print_status_snapshot(root, addon_dir, handoff_path)
        return

    version, toc_entries = read_toc_version_and_files(addon_dir / "BuffTap.toc")
    top_handoff = check_handoff_gate(handoff_path, version)
    next_brief_num = check_briefs_numbering_gate(root)
    notes_info = verify_five_version_files(addon_dir, version)
    run_locale_audit(root)
    lua_compiled = compile_toc_lua_files(addon_dir, toc_entries)
    files = collect_package_files(addon_dir)

    print(
        f"PREFLIGHT PASS: version={version} | lua_compiled={lua_compiled} | "
        f"package_files={len(files)} | patch_notes={notes_info['patch_notes_versions']} entries "
        f"({notes_info['patch_notes_bytes']} B) | docs/HANDOFF.md gate=OK | "
        f"_briefs/ numbering=OK (next={next_brief_num:03d})"
    )
    handoff_bytes = handoff_path.stat().st_size
    if handoff_bytes > HANDOFF_WARN_BYTES:
        print(
            f"WARNING: docs/HANDOFF.md is {handoff_bytes} B (> {HANDOFF_WARN_BYTES} B) — "
            "roll older entries into docs/archive/handoffs/ to save agent tokens."
        )

    receipt: dict | None = None
    if args.build:
        receipt = build_package(root, version, files, lua_compiled, overwrite=args.overwrite)
        print(f"BUILT: {receipt['package']} ({receipt['bytes']} bytes, SHA256 {receipt['sha256']})")

    if args.install or args.install_existing:
        if receipt is None:
            pkg_path, receipt_path, _, _ = package_paths_for_version(root, version)
            if not receipt_path.is_file():
                fail(f"No existing receipt at {receipt_path}; run with --build --install")
            receipt = json.loads(receipt_path.read_text(encoding="utf-8"))
        inst = install_package(
            root=root,
            version=version,
            pkg_path=Path(receipt["package"]),
            manifest=receipt["manifest"],
            expected_sha=receipt["sha256"],
            addon_dest=args.wow_addon_dir,
            keep_backups=args.keep_backups,
        )
        print(
            f"INSTALLED: {inst['verified_files']} byte-verified files -> {inst['destination']} "
            f"(backup {inst['backup_status']}: {inst['backup']}; WTF touched: {inst['saved_settings_accessed']})"
        )

    if receipt is not None and receipt["sha256"] not in top_handoff:
        print(
            f"REMINDER: Record package SHA-256 ({receipt['sha256']}) and byte count "
            f"({receipt['bytes']}) in the top '{version}' section of docs/HANDOFF.md before finishing your turn!"
        )


if __name__ == "__main__":
    main()
