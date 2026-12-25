# ShaggyRecipes 1.30

The recipes vendors sell: which you can learn, who sells them, and where they stand.
For World of Warcraft 3.3.5a (English game client: professions, zones and reputations are matched by name).

Open it with `/srecipes`.

## What it does

- Lists every recipe a vendor sells, for your professions, for one profession, or for all of them.
- Marks each one: you can learn it now, your skill is too low, your standing is too low, or you already know it.
- Shows who sells it, on which side, where they stand, whether their stock is limited, and what it costs.
- **Map** opens the world map at the vendor's zone with a pin where they stand. Right-click a pin to remove it;
  "Clear all recipe pins" removes them all.
- **Sold in this zone** shows only what the vendors around you sell.
- **Your other characters**: each character you play is noted, and a recipe names the ones who could learn it.
- Shift-click a recipe to link it in chat.

## Levelling a profession

Open a profession's window and a panel stands at its side:

- **what to make next**: the few recipes you know that raise your skill most cheaply, by what their reagents cost
  for each point of skill (auction prices where known). Click one to pick it; "Make" makes one, with Shift as many as you can
- **worth learning now**: recipes your trainer teaches or a vendor sells (with "Map") that would teach better
- the skill at which your trainer has the next recipe, and a warning when your skill is at its cap

The profession window itself has a tick "Has level ranks" where "Have Materials" was: ticked, the grey recipes
(which can no longer raise your skill) are left out of the list.

**Find Recipes**, at the bottom of the profession window, lists the recipes vendors sell for that profession. It is
there while an enchant or a tinker is picked; for anything else the game has "Create All" in that place.

The X closes the panel; it is back the next time the profession window is opened.

## Commands

- `/srecipes` opens or closes the window
- `/srecipes pins` takes every recipe pin off the map
- `/srecipes scan` reads again which recipes you know (it is read by itself each time the window opens)
