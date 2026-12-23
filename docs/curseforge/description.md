**Summary**

A small, movable bar for your consumables: food, drink, healing and mana potions, healthstones, combat potions, flasks, elixirs, protection potions, scrolls, bandages and weapon oils. Pick the item per category with a right click, click to use it, collapse the bar with one click, even in combat.

---

# Forever Consumables

A consumables bar for **WoW: Forever**. One button per category shows the item it uses and how many you carry; a left click eats, drinks or quaffs it. No macros to write, no bag diving in the middle of a pull. English, Deutsch, Español, Français.

## Consumables Watcher

In raid instances, the Watcher shows missing buffs you can apply with items in your bags. It picks consumables for your role and offers one option at a time for effects that replace each other, such as flasks or weapon oils. A coloured countdown appears when a buff has less than five minutes left.

- **Left-click** a reminder to use the item, or **right-click** to hide it. Drag the title to move the window.
- When elixirs share a cooldown, their icons dim and count down the seconds until you can use them again.
- Casters and healers can use Mongoose for its 2% crit bonus. While a crit elixir is active, the Watcher hides the other crit elixirs until it expires.
- The food reminder disappears while you eat or have a drink that grants Well Fed. It returns if you stop early and still need food.
- Open **`/fcon` → Watcher** to adjust size and categories, restore items, override the detected role, or enable reminders in dungeons and solo play.
- The Watcher follows Forever Themes and hides during combat, in battlegrounds and in arenas. Try **`/fcon watch`** outside instances to preview it with your own bags.

## One button per category
- **Food**, **Drink**, **Healing**, **Mana**, **Potions**, **Flasks**, **Elixirs**, **Protection**, **Scrolls**, **Bandages**.
- The button shows the item's icon, the **count over all your bags** and its **cooldown** (the shared potion cooldown too).
- Turn on **Show buff timers below buttons** under **Display** to see how long each active buff has left. The timer follows the item shown, turns amber below five minutes and works independently of the Watcher. It appears when the addon can match the item to a player buff with a readable duration.
- **Left click uses it.** Works in combat like any action button.
- **Weapon oils, stones and rogue poisons** go on your main hand with a click, on your off hand with a shift-click, no cursor targeting. Shamans find their weapon imbues (highest known rank) on the same button.
- **A key for every category**: set it in the game's key bindings, section "Forever Consumables". The key shows on the button (one setting turns that off). For the off hand of weapon oils, bind Shift plus a key as well.
- **Empty categories are hidden**, so the bar only ever shows what you can actually use. Or keep them, greyed, if you prefer a fixed layout.

## Choose the item
- A **right click** on a button lists every item of that category in your bags, with its count. Pick one, and the button uses it from now on.
- Want a different item just this once? **Right-click it in the list** to use it right away. The button keeps what it had.
- Or leave it on **"Automatic (best)"**: the best item you can use at your level is taken: conjured food, water, mana gems and healthstones first (they vanish otherwise), then the highest level. Buff food is never eaten automatically, only when you choose it.
- Two options change the automatic choice: **use the worst item first**, and **always use conjured items first** (on by default; turn it off and mage water competes by level like any other drink).
- Run out of your chosen item and the button falls back to the best one; restock and your choice is back.
- Prefer a **small arrow** beside or below each button to open the list? One setting.

## What counts as what
- Healing potions, Whipper Root Tuber, Major Rejuvenation Potion.
- Healthstones get their own button: their cooldown is separate, so you can use one right after a potion.
- Mana potions, mana gems, Night Dragon's Breath, Dark and Demonic Runes. Runes have a cooldown of their own: an optional **Runes button** (off by default, Categories page) takes them out of Mana.
- Rage, Swiftness, Invisibility, Limited Invulnerability, Magic Resistance potions, Thistle Tea, and **Forever's new potions** (Frenzy, Spellblasting, Mender's, ...): any potion that is not healing, mana or protection lands in **Potions**, so new ones show up without an update.
- Flasks, elixirs, Juju, Zanza, the Blasted Lands buffs, Winterfall Firewater. Elixirs stack, so an optional **second elixir button** (off by default, Categories page) uses a different elixir than the first. An optional **Juju button** (off by default) takes the Jujus out of Elixirs.
- Fire, Frost, Nature, Shadow, Arcane and Holy Protection, Free Action, Living Action, Restorative, Purification.
- Scrolls of every stat and rank, every bandage. Forever's mage scrolls that need Comprehension show for mages only.
- **Hearthstone**, and Astral Recall for shamans: whichever is ready, Astral Recall first (right click to pick one for good).
- Set up **eight custom buttons** under **Categories**. Add an item by name if it's in your bags, or enter its item ID. Each button has its own keybinding. Give each elixir a separate button to see their timers side by side.

## Collapse it
- A small **+/–** tab at the start of the bar folds it away to just that tab and opens it again, **also in combat**. Remembered per character.

## Show it when you need it
- **Always**, **only in combat**, **only out of combat**, or off.
- Optionally **only in dungeons and raids**, **only in a group**, hidden **while dead** or **on a flight path**.
- **Opacity** in and out of combat, and fully visible under the mouse if you like.

## Make it yours
- **Horizontal or vertical**, **buttons per row** (wraps into more rows), button size, spacing, scale.
- Border and background, each with colour and opacity.
- **Unlock and drag** it anywhere, or set point and X/Y exactly.
- The count: font (LibSharedMedia fonts too), size, outline, colour and its place on the button.
- Switch each category on or off and set its **place on the bar**.
- **Masque** support (optional): skin the buttons under Masque's group "Forever Consumables". The count keeps its own settings.

## Options and profiles
- Its own options window in the golden Forever style (ornate frame, icons on every page and section), opened with `/fcon`, the minimap button or Blizzard's addon compartment.
- **Profiles** shared across characters (save as, switch, delete), **export and import** as text. The chosen items and the collapsed state stay with each character.

## Notes
- Made for WoW: Forever (Interface 16001). Built and tested on the Forever client.
- The bar only changes its buttons out of combat, as the game requires; in combat it keeps counts and cooldowns up to date and catches up as soon as combat ends.
