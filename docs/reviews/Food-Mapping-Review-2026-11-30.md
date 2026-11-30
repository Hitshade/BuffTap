# Food mapping review, 2026-11-30

## Result

Corrected two existing entries and added eight verified buff foods, taking the food catalog from 119 to 127 items. The original 119 choices retain exactly the same order, so adding stock does not displace existing Auto priorities. No settings migration or UI changes. Thanks to **tholo** for reporting Undermine Clam Chowder in [GitHub #8](https://github.com/Hitshade/BuffTap/issues/8).

| Food | Item | Current use spell | Lasting buff | Correction |
|---|---:|---:|---:|---|
| Murloc Fin Soup | 3663 | 1248381 | 1248406 | Existing use spell and note corrected to 3 Stamina |
| Goblin Deviled Clams | 5527 | 1248386 | 1248406 | Existing use, aura and note corrected to 5 Stamina; no Spirit claim |
| Boiled Clams | 5525 | 1248377 | 1248406 | Added, 1 Stamina |
| Clam Chowder | 5526 | 1248381 | 1248406 | Added, 3 Stamina |
| Undermine Clam Chowder | 16766 | 1248394 | 1248406 | Added, 15 Stamina |
| Blessed Sunfruit | 13810 | 18124 | 18125 | Added, 10 Strength for 10 minutes |
| Prowler Steak | 238637 | 1225769 | 1225778 | Added, 25 Strength and 10 Stamina |
| Filet o' Flank | 238638 | 1225771 | 1225779 | Added, 25 Agility and 10 Stamina |
| Sunrise Omelette | 238639 | 1225772 | 1225780 | Added, 25 Spell Damage, 55 Healing Power and 10 Stamina |
| Clam Linguine | 250081 | 1248398 | 1248406 | Added, 20 Stamina |

All listed buffs last 15 minutes except Blessed Sunfruit. The six Stamina-only foods also grant the current 5% kill-experience bonus. New food-use spells are included in eating recognition, preventing repeat prompts while eating. Shared buff IDs still cannot distinguish the exact meal or strength of its effect; existing conservative food protection remains in place.

## Evidence and method

Read eight fresh client exports for build **1.60.1.71139**: Item, ItemSparse, ItemXItemEffect, ItemEffect, SpellEffect, SpellName, SpellMisc and SpellDuration. Joined item effects to use spells and followed triggered spells to lasting auras. Verified every one of the final 127 food-use mappings against those current exports. [Example current ItemEffect export](https://wago.tools/db2/ItemEffect/csv?build=1.60.1.71139).

Fetched **320 current Wowhead Forever tooltips**: 318 named Food & Drink items plus Prowler Steak and Sunrise Omelette, found by expanding the scan to other consumable subclasses. The two latter items demonstrate why relying on the usual subclass alone misses valid food. [Undermine Clam Chowder](https://www.wowhead.com/forever/item=16766/undermine-clam-chowder), [Prowler Steak](https://www.wowhead.com/forever/item=238637/prowler-steak), [Sunrise Omelette](https://www.wowhead.com/forever/item=238639/sunrise-omelette).

Downloaded data and URL/SHA256 receipts remain under ignored `research/food-20261130/`. The small regression fixture `tests/food_mapping_71139.json` captures the ten changed facts, export provenance and the shipped 1.30.5 Auto order independently of the new source.

The older 71091 data mapped Undermine Clam Chowder to regeneration spell 1129. The new export maps it to 1248394, which triggers lasting buff 1248406. Regeneration links inside tooltip text are not sufficient to identify the item's current use spell. This was stale curated data, not a translated item-name mismatch.

## Other addon comparison

- [UpgradeScout SupplyData.lua at 53d845f](https://github.com/dibenkobit/upgrade-scout/blob/53d845fffa82afcc0b18910fe9aebd1cb6af670e/UpgradeScout/SupplyData.lua): its food list helped corroborate Prowler Steak, Filet o' Flank and Sunrise Omelette. Its header identifies older build 70938; current client data takes precedence for changed clam/chowder effects. File is actually under the repository's UpgradeScout directory; use the [repository at this revision](https://github.com/dibenkobit/upgrade-scout/tree/53d845fffa82afcc0b18910fe9aebd1cb6af670e/UpgradeScout) if the direct path changes.
- [EasyConsumables at 8b50272](https://github.com/Pa-ntsaloons/EasyConsumables/tree/8b502721dd53cdd1d5209bef65d490de3c4fcd40): inspected Consumables.lua and Parser.lua. It discovers food from tooltip text rather than providing an exhaustive fixed item-to-buff table. Useful comparison of discovery coverage; no implementation copied and no unrestricted tooltip-discovered item actions introduced.
- ForeverCompendium's listing was read, but no public source table was inspected. It is not evidence for mappings.

## Deliberate exclusions and limits

- Dragonbreath Chili is already covered under Utility, so it was not duplicated as food.
- Rumsey drinks, Raptor Punch and Watered-down Beer are alcohol/tradeoff effects; they were not silently added to automatic food selection. Cosmetic transformations and happiness-only items were also excluded.
- Five candidates with missing ItemSparse metadata (17199, 252683, 277313, 246916, 12211) remain unconfirmed rather than being presented as obtainable, supported foods.
- Bobbing Apple and Winter Veil Cookie retain their existing 24870 recognition: current tooltips confirm lasting Well Fed, even though the exported trigger graph does not expose the complete server/scripted chain. Missing graph links alone do not justify breaking working seasonal mappings.
- Current data proves definitions, not that every listed item is obtainable in today's live world. No exhaustive native game test is claimed. Global `ForeverDataBuild` stays 71091 because this pass audits food, not every consumable family.

## Validation

**478 affected mocked scenarios passed, zero failed**, including 34 dedicated new food scenarios; recorded in `food-1306-affected.txt`. Verification script confirms all 127 item-use mappings, exact preservation of the 119-entry Auto order, and compilation of all 55 Lua modules. Dedicated scenarios exercise real PreClick preparation, active-buff suppression, eating suppression, stale live-use rejection and seasonal retention. No full suite was requested or run for this data-only correction. Not installed or published.

