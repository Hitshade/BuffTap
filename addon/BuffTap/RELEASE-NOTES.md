# BuffTap 1.32.9

Outgoing buff requests and thank-you whispers default to English, including known buff names. Change this under Customization > Interface. Custom message wording is preserved.

Fixed overlapping text at the bottom of Patch notes. The notice and link to older releases stay below the list as you scroll.
Default thank-you wording also follows the selected message language. Thanks to **GhostvOne** for reporting the issue.


# BuffTap 1.32.8

Open **Choose** on Consumables to browse Elixirs in collapsible benefit groups. Within Food, Flask and Elixir categories, comparable effects run from weakest to strongest. Your Auto selection still follows its own order.

Utility items show their effects in the list. Natural Flasks show where their extra bonuses apply, and the Elixir and Firewater descriptions reflect the latest duration changes.

If BuffTap skips someone or offers a single cast where you expected a group spell, open **Diagnostics > Full check-up**. The report now gives more detail about the decision. The reset prompt and chooser scrollbar also received layout fixes.

# BuffTap 1.32.7

Food and Flask are grouped by benefit and sorted by name within each group. Click a heading to collapse it. Search still shows matching items from collapsed groups.

## Choose the benefit, let Auto choose the carried item
Open **Consumables**, pick the scenario and spec you want to edit, then click **Choose** for Food or Flask. With **Auto** selected, the **Auto type** dropdown lets you choose a benefit such as Strength, Intellect, Healing or Mana where supported. **Any type** keeps the previous selection behavior.

Your Auto order applies inside that type: Lowest stock first uses the smallest total carried supply among matching items; Lowest level first also stays within the type. Auto does not switch to an unrelated benefit if matching stock runs out. A specific item choice still wins; select Auto again to edit its type.

These choices save separately with your scenario and spec setups. Existing food or flask buffs remain protected. Click-only reminders, the normal binding, previews and Supplies tracking use the same type selection.

The catalog audit refreshed current item mapping evidence and clarified Flask descriptions. Natural flasks appear under Stamina, which they grant generally; their extra bonuses apply only in the named raid zones shown in their descriptions.

Thanks to **tinect** for the weapon Auto choices that inspired this extension.
