## 1.36.1-beta13 implementation handoff (Codex)

- Independent beta12 review of the working tree on `0d32b74`: `_briefs/055-1.36.1-codex-full-review.md`. It recorded 689 distinct focused mock passes, zero failures and a clean locale audit. Native verification is pending.
- Owner assigned Claude all six findings for beta13: scroll click alignment, batch mode and item identity, window-off rule arbitration, binding-risk exclusions, restore visibility, and release wording. Repro steps, acceptance cases, and packaging instructions are in `_briefs/056-1.36.1-beta13-claude-handoff.md`. All six are in scope for this build.
- The latest package remains beta12. Claude is to run focused checks and produce a verified beta13 ZIP for the owner. No full release suite, installation, commit, push, publication or replies in this handoff.
