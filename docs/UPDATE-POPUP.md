# Crossroads update popup

Use the first Crossroads mockup as the design reference for full releases that merit a popup. Beta13’s three left-aligned benefits with small gold icons are awaiting in-game review. The three illustrated presets belong to first-run setup. Follow the [announcement rules](../AGENTS.md#new-feature-popup-new-versions-with-new-features-only).

Open [ShowFeatureIntro](../addon/BuffTap/CardIntro.lua) with `/bt new`. Use `/bt setup` for the separate setup wizard.

## Visual template

- One wide, softly fading landscape across the top. Keep the scene uncluttered.
- Center a gold “New in BuffTap” release heading between short rules. Measure translated text before placing the rules.
- Give the main headline the largest type. For 1.38.0 use “Your BuffTap. Your way.”
- Use a short example, a clear statement of what changed and one practical benefit. Describe only verified changes to background work.
- Reassure players about existing settings when accurate. Center two actions below. The primary action opens the relevant page without applying changes. Dismissal leaves preferences alone.
- Allow room for line wrapping, remeasure on replay and scale to fit the screen.

## Release checks

- Keep the displayed feature version fixed through later patches. Give a genuinely new announcement its own account-wide seen flag. Preserve previous flags, prevent multiple introductions competing at login, and keep the current announcement available to players who skipped its initial release.
- Skip new accounts and wait for a safe moment outside instances and combat. Combat interruption must allow a retry. Keep manual replay available without resetting saved flags.
- Translate new text in all supported locales. Adapt [the popup checks](../tests/test_feature_intro_1380.py) for the new artwork, labels and destination. Verify wrapping, dismissal, replay, safe timing and unchanged settings.
- Preview the actual dialog in game and check both buttons before release. Keep the three release records accurate and separate from the announcement.
