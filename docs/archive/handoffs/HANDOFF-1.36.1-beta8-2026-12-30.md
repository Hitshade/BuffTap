# Archived handoff: 1.36.1-beta8

## 1.36.1-beta8 bottom card grid (Claude, 2026-12-30)

- Owner rejected beta7's bottom card (uneven gaps). Rebuilt as a grid: second column at 250, right edges aligned at 688, 30 px row pitch. Move reminders and Reset position share the last row. List and editor are 14 px shorter to make room.
- **Tests:** 757 distinct focused checks passed, 0 failed (same modules as beta7). Layout checked on a drawing made from the source coordinates, not in the game. Lua 5.1 mock only; no full suite and no live client check.
- **Package:** `_releases/betas/BuffTap-1.36.1-beta8.zip`, 181 files, 8,953,785 bytes, SHA-256 `4965ff091ad74fb3b45b96f5a03207699b00b6d5a48d8037d1de119f7e49d112`. Installed to `C:\World of Warcraft\_forever_\Interface\AddOns\BuffTap`, 181 files byte-verified, WTF and SavedVariables untouched. Backup `_releases/betas/installed-before-1.36.1-beta8-20261230-121403.zip`. Receipts: `BuffTap-1.36.1-beta8-receipt.json`, `BuffTap-1.36.1-beta8-installed.json`. No commit, push or publication.

