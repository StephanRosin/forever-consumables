# Forever Consumables

A small bar for WoW: Forever with one button per consumable category: food, drink, healing, healthstone, mana, potions,
flasks, elixirs, protection potions, scrolls, bandages and weapon oils, stones and poisons (main hand, shift-click for the off hand; shaman imbues too). A left click uses the item; a right click
(or, as an option, a small arrow beside or below the button) opens the list that picks which item of the category it uses, or "Automatic (best)". A right click on an item in
that list uses it once and leaves the button as it was. Empty
categories are hidden. The bar can always be collapsed to a small button, also in combat. Every category can have
its own key in the game's key bindings (section "Forever Consumables"), shown on the button.

Everything is configurable in the options window (`/fcon`, the minimap button or the addon compartment):
direction, buttons per row, size, spacing, scale, border and background, position and lock, when the bar shows
(always, in or out of combat, only in instances or groups, hidden while dead or on a taxi), opacity in and out
of combat, the count's font and place, whether the automatic choice takes the worst item first and conjured
items always first, which categories show and in which order, profiles with export and
import. English, German, Spanish and French. If you use Masque, the buttons follow your skin (optional).

## Buff timers and custom buttons

Open `/fcon` → **Categories** and add an item by name or ID to any of the eight custom buttons.
Adding the first item enables the button. Give each elixir its own button to see several timers at once.
You can bind a separate key to each button.

Under **Display**, turn on **Show buff timers below buttons**. The timer follows the item currently
shown on each button, including custom buttons. It turns amber with less than five minutes left.
Small buttons use rounded-up minutes or seconds when the full time would be too wide.
The timer is independent of the Watcher and works outside instances.

The bar matches an active player buff by its exact aura ID from `Data/RaidBuffs.lua` or, for other
items, by the item's use spell. It leaves the timer blank when the client hides the duration or
the effect has no matching player buff, such as a weapon enchant. If the item runs out and the
button disappears or switches items, its timer goes away too.

## Consumables Watcher

Use `/fcon news` to reopen the latest announcement. The Watcher tab in `/fcon` enables reminders in raid instances by default. Dungeons and solo play
(ungrouped in the open world) have separate opt-ins. The watcher hides in combat, while dead, in
battlegrounds and in arenas. With no buffs to apply, it disappears.

- Try `/fcon watch` outdoors to toggle a preview with your own bags. Drag the title to move the window.
  Use `/fcon watch reset` to restore its position. Width, scale and row height are on the Watcher tab.
- Left-click to use the item. For weapon buffs the row names the hand it targets. Right-click to hide an
  item. The Watcher tab lets you restore items and switch entire categories on or off.
- A count means a missing buff. A coloured countdown means less than five minutes remain.
- A number on a dimmed elixir icon shows how many seconds until you can use it.
- Casters and healers can use Mongoose for its 2% critical strike chance. The watcher prefers
  Intellect or Spirit when available. While a crit elixir is active, only that same elixir can
  appear for renewal, even if you have a higher-priority alternative.
- The food reminder disappears while you eat or have a drink that grants Well Fed.
  If you stop early and still need food, the reminder returns.
- The watcher uses active talents to choose a tank, healer or damage profile. You can override the role.
  Feral uses the assigned role or bear form. The window follows Forever Themes when available.

The watcher reads carried items from the same scan as the bar. `Data/RaidBuffs.lua` maps supported
long-duration buffs to their auras, competing effects and role preferences. Only one candidate per
conflicting effect is shown, even when the active buff came from an item you no longer carry.
New consumables with new effects may need entries in that file. Instant potions and known spells stay on the bar.

## How items are sorted

1. Hand-made ID lists (`Data/Items.lua`): runes, gems, healthstones, Juju, Zanza, Blasted Lands buffs,
   protection and combat potions, flasks, elixirs, scrolls, bandages.
2. The item's use spell, compared by name with reference spells in the client's language
   (Food, Drink, Refreshment, Healing Potion, Restore Mana, First Aid).
3. The item subclass (Forever uses the modern ones: potion 1, elixir 2, flask 3, scroll 4, food and drink 5,
   bandage 7). Any other potion goes to "Potions", so new Forever potions show without a list update.

`/fcon scan` and `/fcon ids` record what the client says about the items in your bags and the listed IDs into
the saved variables (after `/reload`), for checking the lists.

## Development

    tests/run                    # Lua 5.1, as in the game; tests/run <name> runs tests/run_<name>.lua
    ./install "<WoW>/_forever_/Interface/AddOns"
    tools/package                # dist/ForeverConsumables-<version>.zip
    tools/release release "<changelog>"    # CurseForge 1736889; bump ## Version first

Design: `docs/specs/2026-10-10-forever-consumables-design.md`; plan: `docs/plans/2026-10-10-plan-forever-consumables.md`.
