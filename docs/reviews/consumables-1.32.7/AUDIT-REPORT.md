# Consumable catalog and Auto-type review, 1.32.7-beta1

Base: 7cdee1d, plus the current uncommitted handoff discussion. No publishing authorized.

## Evidence
- Fresh Forever item tooltips for all 219 current whitelist items, against 610 preserved candidate records. Zero current-whitelist fetch errors; configured use-spell links present for all 219; catalog names match all fresh item names.
- Food/Flask subset: 135 items (127 foods, eight flasks), with 30 distinct recognized buff IDs. All 30 current buff tooltip requests succeeded. Item facts, raw responses, provenance/hashes and readable buff benefits are preserved beside this report.
- Existing native-client table research remains historical evidence, not a claimed fresh DB2 export. Runtime item metadata checks remain authoritative before using an item. This audit does not establish live obtainability of every candidate or exhaustiveness of every newly introduced item.
- External overview: https://www.wowhead.com/forever/guide/consumables-elixirs-stacking-overview-guide . Individual item/spell tooltip source URLs are in audit.json and aura-audit.json.

## Findings and implementation
- No supported item/use mapping mismatch or stale catalog name found in this pass. Flask descriptions were generic Classic/Forever markers; replaced them with current benefits and zone restrictions.
- Food effect groups include primary stats, attack power, spell damage, healing, critical strike, armor and profession benefits. Hybrid meals belong to every stat they actually grant. A small Other category retains regional utility food without pretending its zone-specific movement bonus applies universally.
- Natural flasks provide 30 Stamina generally. Their hit/crit/expertise-like/haste bonuses are conditional on Mount Hyjal, Hyjal Summit and Barrow Deeps. Auto exposes their unconditional Stamina category, not misleading universal secondary-stat goals.
- Generic food aura tooltips sometimes show a base/scaled amount (for example Armor shows 0); item-use evidence gives the actual food value. Type classification uses effect identity, not a guessed numerical ranking. The Swiftness aura's current displayed name is copied from Accuracy, but its ID and Haste description are distinct; recognition stays ID-based.
- Purpose filtering runs before existing Auto ordering. Any type preserves old behavior. An explicit item bypasses Auto, and current food/flask protection is retained. A matching-type out-of-stock Click icon can remain grey under the existing stock-display preference; it never substitutes a different type.
- New consumableAutoTypes choices follow baseline/spec normalization, scenario snapshots, same-category editor previews and profile export/import. Runtime actions, manual projection, Supplies and click validation share the same filtering rule.

## Candidates deliberately not auto-added
Preserved candidates include Rumsey Rum variants, an alternate Lesser Arcane Elixir record and instance-specific equipment/coatings. Tooltip existence alone does not verify acquisition or justify expanding the maintained whitelist into other features. Utility/checklist expansion and alternate-record obtainability remain separate follow-up research, not claims of this beta.

## Validation
Focused mocked Lua 5.1 regression, locale and geometry results and final build/install receipts are recorded in docs/HANDOFF.md. No full release-suite or exhaustive live-client verification claimed for a local beta.
