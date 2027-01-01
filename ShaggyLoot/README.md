# ShaggyLoot 1.50

Looting, loot rolls and vendors. Settings: `/sloot` (or `/shaggyloot`). `/sloot anchors` shows two boxes to drag: where
the loot rolls and the loot feed go. `/sloot fast` switches fast loot off and on.

**Fast loot.** With the game's auto-loot on (Interface > Controls > Auto Loot, or its key held), every slot is taken
the moment the loot window opens.

**Loot window.** A compact list where your mouse is, in place of the game's loot window: the icon in a quality
border, the name in its quality colour, how many, how many you already carry, a mark on quest items. With fast loot
it waits a moment and only opens for what was left behind. Click takes, Shift-click links, Ctrl-click tries on;
the master looter gets the game's own "give to" menu.

**Loot rolls.** Slim bars with Need / Greed / Disenchant / Pass and a timer. Each button counts who has picked it so
far (names in its tooltip). A choice you do not have is grey, and its tooltip says why. `/sloot test` shows made-up rolls, and
their size is in the settings. Rules can roll for you: by quality (green, blue, epic: ask, greed, disenchant or pass)
and by item name ("always need", "always greed", "always pass"). Name rules come first; Need is only ever rolled
by a name rule. Bind-on-pickup items are left to you unless you say otherwise.

**Loot feed.** Off unless ticked: a floating, fading list of what you receive (with your new total), money picked up
and the rare or better items your group receives.

**Vendors.** The vendor's goods as one scrolling list with a search box (type a name, or a kind: neck, trinket,
shoulder, plate, gem; the arrow beside it lists the kinds this vendor has): prices in gold, honor, arena points and
tokens; what you cannot use in red; recipes, mounts and pets you already know greyed out; how many you own; how
many are left. "Usable" leaves out what you cannot use or already know. Click buys one, Shift-click picks how
many, Alt-click buys a full stack; a purchase paid in honor, points or tokens asks first. The mouse over a
token in the price shows what it is.

**Junk.** A button with moneybags on the vendor window, beside the repair buttons, sells every grey item, and whatever is on your junk list (or it
is sold by itself whenever a vendor opens: a setting). Ctrl + right-click an item in your bags to put it on the junk
list; do the same to a grey item to keep it instead. The item's tooltip says which list it is on, and with ShaggyBags
it gets the junk coin. Right-click the button (or `/sloot junk`) for the lists; `/sloot sell` sells.

**Protected items.** Alt + right-click an item in your bags to protect it (again to allow it); its tooltip says so.
Sell junk never sells a protected item, and one you sell to a vendor yourself is bought back at once (a setting).

During a fight the game's own loot window is used: the game lets only that one take money then.

The loot window, the roll bars and the vendor list each have a tick; switching one of those takes a /reload.
If the ShaggyAIO pack is installed with its own ShaggyLoot module switched on, this copy stays out of the way.

It wears the Shaggy look (see CREDITS.md). After installing or updating, restart the game once so it can read the
new art and font.

Part of the Shaggy addons for World of Warcraft 3.3.5a (Wrath of the Lich King). Each one works on its
own and they work together when installed side by side. Written by Shaggy.
