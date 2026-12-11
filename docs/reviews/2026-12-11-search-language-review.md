# Settings search language review — 2026-12-11

Base: 1.32.4, commit `dd05ba87c14f0de4a5efc735d7f88433f5bc92bb`. Existing handoff/exporter changes retained. Review only: no addon edits, build, installation or publication.

## Conclusion

Translated labels work, but natural task discovery is substantially weaker than English. This needs more than translating the current alias table: use locale-specific task vocabulary, selected inflections/compounds, bounded phrase matching, and intent-oriented checks. Preserve class filtering and navigation-only behavior.

The earlier statement that search supports translated UI labels is correct. It should not be interpreted as equivalent natural-language coverage across languages.

## Evidence and limits

The focused Python probe loads the shipped TOC in the existing mocked Lua 5.1 environment and constructs real options/search. It does not import/run the release suite, execute settings controls, or touch SavedVariables. Ran 13 locale codes: English plus nine dictionaries, and enGB/esMX/ptPT runtime aliases. esMX shares esES; ptPT shares ptBR, so Brazilian wording coverage does not establish European Portuguese fluency.

- Exact translated-title controls: **2,509/2,509** applicable destination checks found the intended destination in the bounded result list (193 per locale, Priest). Duplicate/generic titles need only appear in the result list, not first. This does not cover every class-specific label or native language quality.
- **208 exploratory queries**: eight explicit task phrases and eight short keywords per locale. These are deliberately diagnostic examples authored for the review, not user telemetry or a representative usability study. A short keyword can correctly return related settings even when the chosen destination is not top three.
- Eight English task phrases found the chosen destination in the top three. Across the nine translated dictionaries, only **15/72** corresponding task phrases did. Do not treat that as a language quality percentage; it shows reproducible gaps in this sample.
- No errors/crashes in the probe. Missing or differently ranked results are findings, not a failed release suite.
- GitHub open issue check returned no open issues; recent issue search showed closed #13/#9/#8/#7/#5, unrelated to this review. No replies or issue state changes.

| UI language | Task phrases reaching intended top-three destination | Confirmed example returning no results | Suggested vocabulary/phrases to add |
|---|---:|---|---|
| English | 8/8 | None in task sample | Keep as regression baseline; broad words such as stock/restore/cleanse have ambiguous rankings. |
| German | 3/8 | `Waffenöl nur im Dungeon`, `Ton ausschalten`, `Danke flüstern` | Waffenöl/Waffenöle, ausschalten/stumm, flüstern/Flüsternachricht, Warnschwelle, Englisch; dungeon/resting context. |
| Spanish | 0/8 | `aceite solo en mazmorras`, `silenciar sonido`, `susurrar gracias` | mazmorra/mazmorras, silenciar, existencias, susurrar/susurro, pasar el ratón, inglés; esMX equivalents share runtime dictionary. |
| French | 1/8 | `huile seulement en donjon`, `couper le son`, `chuchoter merci` | donjon/donjons, couper le son/muet, chuchoter/chuchotement, seuil, anglais/anglaise. |
| Portuguese | 2/8 | `óleo só em masmorras`, `limite de estoque`, `sussurrar obrigado` | masmorra/masmorras, desativar/silenciar, estoque, sussurrar/sussurro, inglês; consider rato/inventário for ptPT readers. |
| Russian | 3/8 | `масло только в подземельях`, `отключить звук`, `спасибо шепотом` | подземелье/подземельях, отключить/выключить, запасов alongside запасы, шепот/шепотом, английский. |
| Simplified Chinese | 1/8 | `关闭声音`, `鼠标悬停选择食物`, `私聊感谢` | 关闭声音/静音, 私聊/密语, 鼠标悬停, 库存不足, 仅限副本, 英语/英文. |
| Traditional Chinese | 1/8 | `關閉音效`, `滑鼠懸停選擇食物`, `密語感謝` | 關閉音效/靜音, 密語, 滑鼠懸停, 庫存不足, 僅限副本, 英文. |
| Korean | 3/8 | `던전에서만 오일`, `소리 끄기`, `감사 귓속말` | 던전에서만, 끄기/음소거, 귓속말, 재고 부족, 영어; recognize selected particle-attached forms. |
| Italian | 1/8 | `olio solo nelle spedizioni`, `cibo al passaggio del mouse`, `sussurrare grazie` | spedizione/spedizioni, disattivare, sussurrare/sussurro, ripristinare, passaggio del mouse, inglese. |

Candidate wording above needs native-speaker refinement; behavior was measured, linguistic preferences were not certified. English overrides intentionally index English titles rather than every locale dictionary at once.

## Root causes

1. **English-heavy task terms.** Registry `terms` and page domains remain English. German/Spanish/French/Portuguese have almost no explicit task aliases beyond oil; newer languages have more single-word aliases but lack common verbs, whispers, locations and stock vocabulary. `flüstern`, `susurrar`, `chuchoter`, `sussurrar`, `шепотом`, `私聊`, `密語`, `귓속말` and `sussurrare` all returned no results in their own locales.
2. **English-only filler words.** `SettingsFinder.lua:273` filters English words, and `:465` maps whole query tokens. Natural requests retain every local article/preposition. At `:470`, each token must match; the conservative fallback still needs at least two meaningful matches. Adding a sound alias alone does not fix “turn off sound.”
3. **No compound/particle segmentation.** Aliases only match a whole whitespace-separated token. Substring matching searches the entire query token inside indexed text, not recognized concepts inside that token. Chinese unspaced task phrases and Korean attached particles therefore miss even with known component words. German Waffenöl is not recognized as Öl.
4. **Inflection and verb forms.** Russian запасов does not inherit запасы. Italian ripristinare returns nothing despite equivalent restore labels; nouns and verbs for whisper are generally absent. Existing Latin accent/Cyrillic case folding is useful but not morphology.
5. **Missing option-value terms.** The language setting is found by Sprache/idioma/langue/язык/语言 etc., yet every tested translated phrase for “English language/interface” returned nothing. English appears in English registry terms, but its local name is not indexed for that setting.
6. **Potentially overbroad aliases.** Korean `전부` maps globally to rebirth, but also means “all”; `마법부여` maps to oil although enchanting is broader. These are source-review risks, not confirmed user incidents. Prefer explicit combat-resurrection/weapon-oil phrases and context over global substitutions.
7. **Existing checks favor label parity.** Existing localized finder tests primarily ask for a translated visible title, English `food hover`, dictionary presence and help coverage. Those checks do not establish natural task discovery.

## Recommended bounded implementation

1. Add small per-locale task-term sets tied to stable destination IDs (sound, hover food, stock thresholds, whisper thanks, recover dismissed reminders, weapon locations, combat cleansing, English override). Index English and active UI language, with a documented policy for multilingual aliases under English override. Avoid indexing all nine full dictionaries or adding a general translator.
2. Add conservative locale-specific filler handling and selected phrase/inflection variants. Do not globally strip negation: “do not cleanse” should reach Never cleanse rather than normal cleansing. Avoid generic stemming or translating whole dictionaries into a single alias bag.
3. Add bounded longest-phrase recognition for CJK and curated Korean/German variants. Preserve original exact-label matching and rank exact labels above alias matches. Do not satisfy an unrelated multiword query just because it contains one recognized fragment.
4. Index selected local option-value names (English override, dungeon/raid contexts, lowest stock first) at their actual destination, including controls whose title does not contain the value.
5. Turn this review's observed misses into focused regression cases after agreeing expected destinations; include paraphrases not copied into aliases, negative/ambiguous queries, accented/uppercase inputs, whitespace-free CJK, and all-class applicability. Keep exports/settings unchanged and result limits intact. Broader single-word queries should permit legitimate related results rather than forcing one destination.
6. Seek community native-speaker phrases through the existing localization invitation. This improves wording without runtime/network dependencies. No promise of arbitrary sentence understanding.

## Artifacts

- `docs/reviews/2026-12-11-search-language-probe.py` — repeatable read-only probe.
- `docs/reviews/2026-12-11-search-language-results.json` — exact-label totals and every query/result list.

No implementation or release is required merely to deliver this review. Recommended next work is a focused search-only beta, keeping casting and buff decisions unchanged.