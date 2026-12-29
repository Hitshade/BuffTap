## 1.34.16-beta4 Hunter feeding alignment (Codex)

- Fixed the Pet and tracking layout from the owner's beta3 screenshot. The two switches share a centerline, and the food control sits below its switch. Added focused geometry coverage. GitHub query returned nine closed issues, none relevant.
- Automatic food selection remains a design option. Forever supplies an item-by-item diet check. A future opt-in Auto would need a policy for effective food and for preserving buff food or valuable ingredients, plus the existing click-time checks. Beta4 uses the chosen food.
- Focused mocked Lua 5.1 readiness, search and layout checks passed 347 with zero failures. Log `docs/reviews/1.34.16-beta4-focused.txt`. Preflight compiled 66 Lua files and passed the 11-client-locale audit. Native layout still to be checked.
- Beta ZIP `_releases/betas/BuffTap-1.34.16-beta4.zip`, 169 files, 8,357,748 bytes, SHA-256 `01ecde9dc9c2749c397d379771d3483abdfb7b905c561c636b58de6e51360c75`. Receipt `_releases/betas/BuffTap-1.34.16-beta4-receipt.json`.
- Installed over beta3 in `C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap`. Verified installed version and all 169 files. Backup `_releases/betas/installed-before-1.34.16-beta4-20261228-221005.zip`. Install receipt `_releases/betas/BuffTap-1.34.16-beta4-installed.json`. WTF and SavedVariables were not touched.

