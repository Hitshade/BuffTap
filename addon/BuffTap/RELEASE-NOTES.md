# BuffTap 1.32.12

- Improved label spacing and readability on the Italian, Portuguese, and Russian options pages.

BuffTap now applies your saved interface language after Reload UI.

- **Saved language now applies on reload:** Fixed a bug where choosing English under **Customization > Interface > Language** saved the setting on disk, yet BuffTap still loaded in the game client's language after **Reload UI**. Thanks to **GhostvOne** for confirming the issue in-game. (Note: **Outgoing message language** already defaulted to English independently since `1.32.9`.)
- **Pick any supported language:** The Language dropdown now offers **Automatic (game language)** plus all 10 supported BuffTap languages (**English**, **Deutsch**, **Español**, **Français**, **Italiano**, **Português**, **Русский**, **Chinese (Simplified)**, **Chinese (Traditional)**, and **Korean**).
- **Safe font switching and ASCII shortcut:** Asian language options appear in readable English before switching, and `/bt language <code|auto>` (such as `/bt language enUS`) lets you switch or inspect language and font status directly from chat.


# BuffTap 1.32.11

Performance, reliability, and small UI polish update on top of 1.32.10.

- **Smoother performance in raids, cities, and idle play:** Cuts unnecessary inventory, spec, group, and aura checks during normal refreshes and filters out unrelated world unit updates when listeners have no work to do.
- **Small fixes and polish:** Role marks are now included in full profile exports, pressing Enter submits New and Rename profile boxes, changing Nearby's short-buff toggle takes effect immediately, multi-class group diagnostics keep each class's reason separate, outgoing chat language shows up in search for requests and thanks, and tight translated labels have more room.
- **Extra safety:** Adds stronger combat and restricted-value checks and stops missing font previews from piling up.
