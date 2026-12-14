# Forever aura scope and blessings (1.33.0 Group check)

Source: Blizzard client DB2 tables for WoW Forever build 1.60.1.70425, exported by wago.tools
(`SpellEffect`, `SpellName`, `SkillLineAbility`, fetched 2026-12-14). Effect 35 = APPLY_AREA_AURA_PARTY,
Effect 65 = APPLY_AREA_AURA_RAID, ImplicitTarget 56 = caster area raid.

## Raid-wide in Forever (affects raid members in range, not only the provider's group)
- Trueshot Aura 19506/20906: Effect 65.
- Moonkin Aura 24907: Effect 65.
- Leader of the Pack 24932: Effect 65.
- Battle Shout 6673/25289: Effect 6, ImplicitTarget 56.
- Totems: Strength of Earth, Grace of Air, Windfury: Effect 65.

## Party only in Forever
- Paladin auras (Devotion 465/10293, Concentration 19746): Effect 35.
- Blood Pact 6307/11767: Effect 35.
- Totems: Mana Spring, Healing Stream, Stoneskin, Tranquil Air: Effect 35.
- Vampiric Embrace 15286: party heal mechanic (dummy aura on the enemy); kept as party.

## Blessings in Forever
- Learnable: Kings 20217 / Greater 25898; Might and Greater Might; Wisdom and Greater Wisdom;
  Blessing of Light 19977/19978/19979 (26650 unlearnable rank) / Greater Light 25890.
- Salvation 1038 and Mass Salvation 25895 are renamed and are not blessings (project evidence since 1.15.2).
- Blessing of Sanctuary 20911-20914 / Greater 25899 have no SpellName row in this build: removed.
- One-blessing-per-paladin stacking is server rule, not in DB2; not verified live.
