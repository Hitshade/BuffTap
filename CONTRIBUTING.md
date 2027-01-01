# Contributing to BuffTap

For full feature releases that need an in-game announcement, use the [update popup template](docs/UPDATE-POPUP.md). Patch releases keep the existing announcement and its account-wide seen flag.

BuffTap is maintained by a solo developer, so small, focused changes are easiest to review.

## Reporting a problem
Open an issue and include your class, BuffTap version, game build and the steps to reproduce it. A screenshot of the settings page involved helps. Please check the latest release first, since many reports are fixed there.

## Suggesting a change
Describe what you want to happen and why. BuffTap only prepares actions; every cast or item use must stay a player input, so ideas that automate casting cannot be accepted.

## Pull requests
1. Keep one change per pull request and match the existing Lua 5.1 style.
2. Route new player-facing text through `B:Text` or the existing local translation helper. Update all locale files in `addon/BuffTap/Locales` and run the locale audit below.
3. Run the mocked release suite before submitting. Use Python 3 and install the pinned development dependency, which supplies the Lua 5.1 runtime for the tests.
4. Do not edit release notes or version numbers. The maintainer handles those.

```sh
python -m pip install -r requirements-dev.txt
python tools/audit_locales.py
python tests/run_release.py
```

## License
Contributions are offered under the Mozilla Public License 2.0, the same as the project.
