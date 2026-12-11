# Multilingual search queue — implemented in 1.32.5-beta1

Status: owner explicitly resumed implementation on 2026-12-11. Items below are implemented for the local 1.32.5-beta1 package. Native-speaker feedback and further real-user phrasing remain follow-up work; no stable publication is authorized.

Canonical checkout: `C:\Users\hitsh\Desktop\AI Projects\BuffTap`. Read `docs/HANDOFF.md` before resuming; preserve existing working-tree changes. The older 2026-12-10 queue contains historical paths and version state, not current checkout instructions.

## Evidence to retain

- [Full language review](2026-12-11-search-language-review.md).
- [Focused probe](2026-12-11-search-language-probe.py) and [query results](2026-12-11-search-language-results.json).
- Base inspected: 1.32.4, `dd05ba87c14f0de4a5efc735d7f88433f5bc92bb`.
- Mocked Lua 5.1: 2,509/2,509 applicable exact-title routes found. Of the exploratory task phrases, English reached the chosen top-three destination in 8/8, translated dictionaries in 15/72. These authored diagnostic samples do not certify native fluency or represent all users. No full suite was run.

## Implemented scope (original queue)

1. Add compact, locale-specific terms tied to destination IDs for whisper thanks, muting, food hover, stock thresholds, weapon dungeon/raid locations and the English override. Cover all nine dictionaries and existing locale aliases; refine candidate wording with native speakers where possible.
2. Improve conservative phrase/filler handling: local articles and prepositions, selected Russian inflections, German compounds, Korean particles, and Chinese phrases without spaces. Preserve negation so “do not cleanse” can find Never cleanse.
3. Index relevant translated option values, especially local names for English, dungeon/raid scopes and lowest-stock ordering.
4. Review overly broad Korean aliases (`전부` -> rebirth, `마법부여` -> oil); prefer unambiguous contextual phrases.
5. Add focused intent regressions with paraphrases, negative/ambiguous queries, accented/case variants, CJK compounds, class applicability and unchanged exported settings. Preserve exact-label ranking, bounded results and navigation-only behavior.

## Constraints when resumed

- No translation service, network search or indexing every full dictionary is required. Keep search lightweight and local.
- These are search/discovery improvements; do not change casting, buff decisions or saved gameplay choices.
- Reported language examples need linguistic refinement, not blind copying into a global alias table.
- Check current issues/source before implementation. A future beta may use focused checks; public releases require the full suite unless specifically waived. No build, install or publication is authorized by this queue entry.

## Completion evidence

See `1.32.5-beta1-implementation.md` and the latest HANDOFF entry for PR #14 merge, focused checks and package receipt. No in-client search verification claimed.
