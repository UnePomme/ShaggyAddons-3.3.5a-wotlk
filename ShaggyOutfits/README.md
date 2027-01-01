# ShaggyOutfits 1.75

Sets of gear to change into with one click, and by themselves. For World of Warcraft 3.3.5a.

An outfit is one of the game's own equipment sets: the game keeps up to ten of them on the server, puts every
piece on in one go and fetches pieces from your bags. ShaggyOutfits adds what the game left out.

## By themselves

- An outfit for your main spec and one for your off spec: put on when you change spec.
- An outfit for battlegrounds and arenas: put on when you enter; when you leave, your spec's outfit (or what you
  wore before) comes back.

Gear cannot be changed in combat. An outfit asked for in combat is put on when combat ends.

## The window

`/soutfit` opens it (so do the "Outfits" button and the game's equipment manager button on the character window; the "Looks" button there opens Looks): your outfits, and how
many pieces of each cannot be found. The outfit you last put on is the active one: "(Active)" after its name. Its
name turns orange when you have changed a piece since.

- Right-click an outfit: put it on, Update (the outfit becomes what you are wearing now), rename it, delete it.
- "New outfit" makes one of what you are wearing now.

## Looks

"Looks" in the window (or `/soutfit looks`) opens a second window beside it: every thing you can wear that shows,
by where it is worn and what it is made of. Things that look the same are one look.

- The grid shows your character in each look. Click one to put it into the look you are putting together, at the
  left; click it again to take it out. Ctrl-click: the game's dressing room. Shift-click: into chat.
- "Save" keeps what the model at the left has on, under a name; with "My gear" on, that is your own gear, as it
  is transmogrified, with the look over it.
  The game does not tell an addon about those, so they are read from the transmogrifier's own menu each time you open it
  (AzerothCore's mod-transmog, "Manage sets"): go there once before the first save. Up to 40 looks for each character.
- "Suggest" fills the grid with whole looks that go together, each on your character. The sets made for your class come
  first, then the ones in the colours of your class and your people; looks that would be nearly the same are shown
  once, and each has a name of its own. With "Show Only Collected" every piece is one you have.
  What is in the look at the left stays, and the sets that go with it best are shown with it; a look that is nearly
  whole gives others like it. The colours, the style
  ("Any style"), the quality and "Show Only Collected" at the top are kept to. Click one to have it at the left,
  to change or save it. Each has a name (after the things it is made of), and they are sorted by it. Only things you can use, of the kind of armour you wear in each
  place.
- "Suggest weapons" shows the look at the left with weapons that go with its colours, different ones in each picture, of
  the kinds you hold now. For a suggestion or a saved look in the grid: right-click it. "Back" returns to where you were.
- "Any style" keeps the grid to one style: raid, dungeon, PvP, Argent Crusade, Sunwell, Northrend, exotic, Horde, old world.
- "Load" fills the grid with your saved looks, each on your character. Click one to have it at the left again;
  right-click it: load, dressing room, rename, delete. "Back" returns to all looks.
- With ShaggyTooltips, a look you have not collected yet is marked "new"; "Show Only Collected" keeps the grid to
  the looks you have.
- The row of colours finds looks of one colour (click it again for every colour). A look's colours come from its
  pictures, counted point by point (`build-looks.bat` does it): the main colour, and a second one when a quarter
  of the look is that.
- The button above the kind of thing keeps the grid to the qualities you tick (that of the best thing that has the look).
- Hold the left button on a model and pull left or right to turn it, up or down for bigger or smaller. The right
  button moves it about; a right-click puts it back. The models of the grid all move together.
- Pull the window's bottom right corner for more looks across and down.

With "Show ChromieCraft Transmog Ruleset" ticked (in the Looks window), the "Find Vendor" button opens the world map
at the city that server's transmogrifier is in (Alliance: Stormwind City; Horde: Orgrimmar). The transmogrifier is always marked on that map, ticked or not, and what a look costs to put on is shown too:
beside each piece, and as a total ("Transmog Cost") beside the window's title, above the model. This is ChromieCraft's pricing;
other servers price it differently. There a piece costs what a vendor gives for the thing you are wearing there (one gold at least),
whichever thing the look comes from; a set kept at the transmogrifier costs three times its pieces together.

A transmog set is a plan, not something the addon can put on: on the server a look is put on at the transmogrifier.
The game knows a thing only once the server has told it, so things you have never met fill in after a moment.

## Commands

- `/soutfit <outfit>` puts an outfit on
- `/soutfit save <name>` makes what you are wearing the outfit of that name (a new one, or the one there is)
- `/soutfit delete <name>`, `/soutfit list`
