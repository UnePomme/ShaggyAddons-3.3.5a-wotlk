# ShaggyRecipes 1.50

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
  for each point of skill (a vendor's price for what vendors always have, else auction prices where known). Under each, what it takes: green what you have, orange what you still need. Click one to pick it; "Make" makes as many as you can, with Shift just one
- **worth learning now**: recipes your trainer teaches or a vendor sells (with "Map") that would teach better
- the skill at which your trainer has the next recipe, and a warning when your skill is at its cap

The profession window itself has a tick "Has level ranks" where "Have Materials" was: ticked, the grey recipes
(which can no longer raise your skill) are left out of the list.

**Find Recipes**, at the bottom of the profession window, lists the recipes vendors sell for that profession. It is
there while an enchant or a tinker is picked; for anything else the game has "Create All" in that place.

The X closes the panel; it is back the next time the profession window is opened.

## Favorites

Click the star at the end of a line in the profession window's list: gold is a favorite. The page "Favorites" of the panel lists
those of the profession, with what they take, what that costs, and "Make". One that is not learned yet has "Map" instead, when a
vendor sells the recipe. The list of `/srecipes` has the same stars, and a tick "Favorites only".

## The recipe tracker

Click the magnifying glass beside a recipe (in the profession window's list, in the panel, or in the list of `/srecipes`) and it
is tracked: a list on your screen, apart from the quest tracker, with what it takes and how much of that you have. Each
character has its own.

- A recipe: click opens its profession at it, right-click asks how many you want to make (the reagents are counted for that
  many), Shift-click stops tracking. Pointing at it says about what the missing reagents cost.
- A reagent: point for its tooltip, Shift-click to put it into chat or a search box.
- Each one you make is counted off; the last one leaves the list.
- Drag the heading to move the list, click it to fold it, right-click it to lock it or empty it. The corner at its foot makes it
  wider or higher.

## Commands

- `/srecipes` opens or closes the window
- `/srecipes track` puts the recipe tracker back at its own place and size
- `/srecipes pins` takes every recipe pin off the map
- `/srecipes scan` reads again which recipes you know (it is read by itself each time the window opens)
