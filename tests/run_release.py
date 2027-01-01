import ast
import sys
from pathlib import Path

# A green release log must cover every tracked scenario module on disk.
_here=Path(__file__).parent
_expected={p.stem for p in _here.glob("test_*.py")}
_registered=set()
for _stmt in ast.parse(Path(__file__).read_text(encoding="utf-8-sig")).body:
    if isinstance(_stmt,ast.Import):
        _registered.update(x.name for x in _stmt.names if x.name.startswith("test_"))
    elif isinstance(_stmt,ast.Expr) and isinstance(_stmt.value,ast.Call) and getattr(_stmt.value.func,"id","")=="__import__":
        _registered.add(ast.literal_eval(_stmt.value.args[0]))
if _expected!=_registered:
    raise SystemExit(f"Missing or stale release registrations: {_expected ^ _registered}")
__import__('test_consumable_types_1327')
__import__('test_weapon_group_1326')
__import__('test_neon_review_1323')
__import__('test_customization_polish_132')
__import__('test_personal_blessing_spec_1322')
__import__('test_requests_target_1323')
__import__('test_search_terms_1320')
__import__('test_search_languages_1325')
__import__('test_why_nothing_1320')
__import__('test_polish_1330')
__import__("test_places")
__import__("test_place_window")
__import__("test_cards_1370")
__import__("test_card_rows_1371")
__import__("test_card_magic_1372")
__import__("test_card_queue_1373")
__import__("test_target_order_1372")
__import__("test_slider_drag_1372")
__import__("test_final_review_1372")
__import__("test_upgrade_1360")
__import__("test_places_fishing")
__import__("test_places_review19")
__import__("test_places_final")
__import__('test_layout_audit')
__import__('test_redesign_132')
__import__('test_solo_version_policy')
__import__('test_settings_discovery_beta2')
__import__('test_beta2_popups_updates')
__import__('test_settings_finder_1310')
__import__('test_options_smoke_1310')
__import__('test_consumable_auto_order_1310')
__import__('test_weapon_locations_1316')
__import__('test_nearby_retry_1315')
__import__('test_contributions_1314')
__import__('test_support_1314')
__import__('test_revive_refresh_1313')
__import__('test_buff_sound_editor_1267')
__import__('test_extra_sounds_1267')
__import__('test_food_mapping_1306')
__import__('test_equipment_utility_1307')
__import__('test_blessing_requests_1308')
__import__('test_bg_recovery_1310')
__import__('test_nearby_blessing_memory_1312')
__import__('test_group_providers_1311')
__import__('test_translation_gaps')
__import__('test_abolish_1267')
__import__('test_buff_alerts_1267')
__import__('test_aura_evidence')
__import__('test_onboarding_quickstart')
__import__('test_release_1265')
__import__('test_pause_layout_1266')
__import__('test_blessing_ui')
__import__('test_blessings')
__import__('test_branding')
__import__('test_bufftap')
__import__('test_clarity')
__import__('test_coatings')
__import__('test_coating_auto_1325')
__import__('test_context_targets')
__import__('test_convenience')
__import__('test_group_scopes')
__import__('test_helpers')
__import__('test_group_check_13216')
__import__('test_group_check_strip_1340')
__import__('test_nearby_instances_1340')
__import__('test_mage_release')
__import__('test_mechanical_cleanup')
__import__('test_minimap')
__import__('test_mouse_bindings')
__import__('test_ordered_blessings')
__import__('test_party_plans')
__import__('test_player_exceptions')
__import__('test_profile_clarity')
__import__('test_profile_persistence')
__import__('test_profiles')
__import__('test_readiness')
__import__('test_reminder_visibility')
__import__('test_salvation')
__import__('test_shared_sounds')
__import__('test_spell_icons')
__import__('test_supplies')
__import__('test_target_diagnostics')
__import__('test_target_priority')
__import__('test_tracking')
__import__('test_usability')
__import__('test_visual_polish')
__import__('test_visual_status')
__import__('test_warlock_review')
__import__('test_warlock_stones')
__import__('test_weapons')
import test_safety
import test_nearby
import test_bg_self
import test_cast_retry
import test_thanks_robust
import test_mark_rank

import test_nearby_invites

import test_diagnostics_layout
import test_thanks_identity
import test_review_corrections
import test_directed_thanks
import test_performance_beta
import test_performance_cleanup_13211
import test_hardening_fixes_13211
import test_corrections11611
import test_camping
import test_modules_1380
import test_feature_intro_1380
import test_options1170
import test_situations
import test_dualspec
import test_thanks_outsiders
import test_reachability
print('TOTAL',len(__import__('test_bufftap').tests))
import test_group_contexts
import test_pr6_adaptation
import test_secondary_icon_style
import test_thanks_late_caster
import test_thanks_diagnostics
import test_paladin_nearby_short
import test_provider_sort
import test_helpers_spacing_1268
import test_class_groups_1269
import test_situation_controls_1269
import test_class_followup_1269
import test_class_card_polish_1269
import test_blacklist_sharing_1269
print('FINAL_TOTAL',len(__import__('test_bufftap').tests))
import test_release_119
import test_release_1194
import test_release_1200b
import test_cleanse
import test_target_classes
import test_nearby_cleanse
import test_beta3
import test_cast_result
import test_mana_reserve
import test_social_alert
import test_revive
import test_food_status
import test_maintenance_1248
import test_release_1222
import test_release_1223
import test_self_role_1341
import test_release_1224
import test_combat_probe
import test_nearby_motion
import test_nearby_resting
import test_favor
import test_elixirs
import test_user_reload
import test_release_125
import test_manual_consumables
import test_pre_ship_review
import test_gcd_queue
import test_gcd_display
import test_smartshift_nearby
import test_smartshift_reliability
import test_mana_wait_display
import test_self_buff_confirmation
import test_buff_queue_sound
import test_review_1263
import test_regression_1264
import test_recipient_ranks
import test_shields_inspector
import test_layout_setup_beta4
import test_combat_expiry
import test_buff_queue
import test_button_strata
import test_audit_fixes_1344
import test_ranked_buffs_1345
import test_audit_fixes_13415
print('FINAL_TOTAL',len(__import__('test_bufftap').tests))

import test_warrior_rage_wait_12610

import test_overlay_layers_12611

import test_thanks_events_12612

import test_manual_thanks_12612

import test_thanks_payload_12613

import test_legacy_reagents_12614
import test_cleanups_12615
import test_polish_127
import test_class_helpers_tab
import test_thanks_art_faction

import test_revive_preclick_review1292

import test_review_fixes_1292
import test_consumables_1293
import test_combat_cleanse
import test_combat_grid
import test_review_1301
import test_group_fallback_1302
import test_group_threshold_1303
import test_localization_1305
import test_thorns_requests
import test_review_fixes_13213
import test_stealth_poisons_13215

import test_sound_return_1374
import test_maintenance_1383
_review=__import__("test_bufftap")
if not _expected.issubset(sys.modules) or len(_review.tests)<6612:
    raise SystemExit(f"Incomplete release run: {_expected-set(sys.modules)}, {len(_review.tests)} passed")
print("RELEASE_FINAL",len(_review.tests),"PASS",len(_review.failures),"FAIL")
if _review.failures: raise SystemExit(1)
from pathlib import Path
Path(__file__).with_name('last-run.txt').write_text('\n'.join('PASS '+x for x in _review.tests)+'\n\n'+str(len(_review.tests))+' scenarios passed under Lua 5.1. Mocked APIs; no in-client cast or visual verification.\n',encoding='utf8')
