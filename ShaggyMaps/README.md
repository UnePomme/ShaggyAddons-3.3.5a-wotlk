# ShaggyMaps 1.110

What the map does not tell you. For World of Warcraft 3.3.5a.

## Quests

On the map and the minimap (the **!** and **?** only on the map, unless "! and ? on the minimap" is ticked in the settings):

- **!** a quest you can take. It goes by your level, race, class, professions, reputations, the quests you have done, and the
  holidays in the game's calendar. Blue: a daily. Darker: a trivial one, far below your level ("Show trivial quests" in
  the settings).
- **?** a quest you can hand in. Blue: a daily, or one that can be handed in again and again.
- **Swords**: whom to kill. **Bags**: where things to gather come from. **Gears**: something to use, or a place to
  see.

The mouse over a mark tells more; a right-click hides that quest for good (the settings bring hidden ones back). What is
inside a dungeon is marked at its door. Tooltips of creatures, items and objects say which of your quests want them, how
many are left, and how often they drop. "Show quests" in the settings hides or shows it all.

## The quest tracker

The list at the side of the screen, in place of the game's own; it shows the quests the game tracks (Shift-click a quest in
the quest log). Those of the zone you are in come first. Each says what is left, how far the nearest place is, and, when it
is done, whom to go back to. Quests against the clock count down. Things to use for a quest are buttons at the left of the
list (they change only out of combat, as the game wants it). Tracked achievements are at the end.

- Click a quest: it is shown on the map, the marks of the others faint for a moment
- Right-click: the arrow points to it
- Shift-click: no longer tracked. Ctrl-click: the quest log
- Drag the heading to move the list, click it to fold it
- Drag the corner at its foot (seen while the mouse is in the list) to make it wider or higher; what does not fit scrolls, with the wheel or the bar

## The quest finder

The "Quests" button on the map, or `/smaps quests`.

- Left: the cities, then the zones of each continent by level (a click on a heading folds it), and how many quests each still has for you (without dailies, quests without an end, and holidays
  that are not on)
- Middle: the quests given there: in your log, to take now (dungeons and dailies apart), later and what is missing (a
  level, an earlier quest, a reputation ...), and done. A click on a heading folds it. Or type a name in the box to find a quest anywhere
- Right: the quest you click: who gives it, what it asks, and the whole chain it is in, with how far you are

"On the map" shows who gives it (or where to do it, when it is in your log); a right-click on a quest sends the arrow there.
The star it leaves on the map stays until you right-click it, use `/way clear`, or reload.

## Your party's quests

The tooltip of a creature, a thing or an object says who in your party still needs it, and how many each has:

    The Zhevra
      Zhevra Hooves   35%
        Yourname  3/4
        Friend  2/4

They need ShaggyMaps too; of others on the same quest it says only that they are on it. It is told between the addons,
out of sight. In the settings, on the "Quests" page: "My party in tooltips too" and "Tell my party how far my quests are".

## Rare creatures

A horn, the rare's name on the screen and a button that targets it, when a rare of the zone you are in is near.
A rare is found in three ways: the game learns of it (this works before you can see it, but only the first time
you ever meet that rare: after that the game goes on remembering it), its name plate is on the screen, or it is
under your mouse or targeted. The places each rare can be are marked on the zone's map with a skull, each rare in a colour
of its own; a key at the bottom left of the map names the zone's rares, each with a tick (unticked: no skulls and no
alert for that one).

- `/smaps rares` lists the rares of this zone; `/smaps rare test` shows an alert
- The "Rares" button on the map (or `/smaps rare choose`, or "Choose..." in the settings) lists every rare under its zone (click
  a zone to unfold it; "Hide all" puts every skull and alert away without losing your ticks; its tick is for all of its rares), each with a tick: unticked, a rare sounds no
  alert and has no skull on the map
- `/smaps rare add <name>` watches for a creature of your own; `/smaps rare remove <name>`
- `/smaps rare never <name>` stops one rare from sounding; `/smaps rare allow <name>` brings it back
- `/smaps rare again` lets a rare that sounded a moment ago sound again (the same one is quiet for five minutes)

The button cannot appear during combat; it comes when combat ends. Works with the English game only (rares are
matched to zones by name).

## The quest barker

Tells your party in chat, with a link to the quest, when you have done all it asks. In the settings, on the "Quests" page: whom to tell
(party, party or raid, only you) and what else to tell: each part of a quest, a quest taken, a quest handed in. There is also a
sound for yourself. It is silent in battlegrounds and arenas. `/smaps bark` turns it on or off.

## The arrow

It points to one thing: the quest picked in the tracker (the nearest place to do it, then whom to hand it in to), a mark
clicked on the map, or a place. Green: the right way; red: behind you. Under it: how far, and how long at the speed you go.
As a ghost it shows the way to your body. Drag it to move it, right-click it to end it. It can also find the nearest tracked
quest by itself (a setting, off at first).

- `/way 45 60 name` or `/way Elwynn Forest 45 60 name` sets a place; so does Ctrl + right-click on the map
- `/way clear` takes them all away; a right-click on a star takes away one

Several places are visited one after the other, the nearest next.

## Trainers and flight masters

On the map and the minimap: your class's trainers, those of your professions, and the flight masters of your side. Each of
the three can show all of them or none. The mouse over one names who is there, and for a profession up to which skill they
teach. A click sends the arrow there.

Flight paths you have not discovered yet are green. Which you have is learned when you open a flight map, once on each
continent. "Not discovered yet" shows only those.

Also mailboxes, who repairs, innkeepers, bankers and auctioneers; stable masters for hunters, and spirit healers while you
are dead (or always, if you like). Each has a switch of its own in the settings.

## Nodes

Where herbs, ore, fishing pools and gas clouds are found: a small icon (the herb, the ore, the fish, the mote) at each place, on the
zone's map and on the minimap. The mouse over an icon names it and the skill it asks.

By itself it shows what you have the skill for: herbs for a herbalist, ore for a miner, pools for someone who
fishes, gas clouds for an engineer. Each of the four can also be shown always, or never.

The places are the server's own (`Data.lua`), so every node is there from the start; nothing has to be found first.

## Zones

On a continent's map, under the name of the zone the mouse is on: its levels, the fishing skill at which nothing
gets away there, and its dungeons with their levels.

On a zone's map: a mark at the way into each dungeon. At the foot of the map: where you are and where the mouse
is, in numbers.

## Dungeons

The "Dungeons" button on the world map lists every dungeon and raid, by part of the world, with its levels. A click
shows its map:

- Northrend: the game's own map of it (which the game shows only while you are inside), with its floors in the
  game's own list at the top of the map
- Classic and Outland: a picture of the dungeon over the map. A dungeon in several parts has a button for each;
  the mouse wheel turns the pages too.

A click on a dungeon's mark on a zone's map does the same.

## What bosses drop

Beside a dungeon's map, at the left, is its key: the bosses and places, with the numbers they have on the picture.
On the game's own maps (Northrend) the bosses whose place is known have a number in the list and beside their
place on the map, on the floor they are on.
A click on a boss (in gold) shows what it drops and about how often. Where a dungeon has several difficulties
(heroic; 10 and 25 players) there is a button for each. The mouse over an item shows it; Shift-click puts it in
chat, Ctrl-click tries it on.

## The map as a window

The game's large map takes the whole screen: everything else is hidden, and you cannot walk with it open. With
ShaggyMaps the map (large or small) is a window like any other. The rest of the screen stays, you can move with
the map open, and Escape still closes it.

- Drag the map by its title to move it.
- Pull the grip at its bottom right corner to make it larger or smaller; right-click the grip for its own size.

The large and the small map each keep their own place and size.

The open map also stays on the zone you are looking at: other addons can throw it back to where you stand, and that is
undone at once.

## Zooming the map

The mouse wheel over the map brings it nearer, up to six times, towards where the mouse is; the window stays as large as it is. Hold
the left button to pull the map about. The marks grow much less than the map, so that what lies close together comes apart.
Another zone, or closing the map, brings the usual size back. (The blue areas of the game's own quest view are not shown while it is
near.)

## The tracking menu

The minimap's tracking menu looks as the game's does, but any number of its lines can be ticked. Repairs, innkeepers,
flight masters, trainers, auctioneers, bankers and mailboxes are ShaggyMaps' own marks (from the places it knows), so
they can all be on at once. What only the game can find (Find Minerals and the like, food, ammunition, reagents,
battlemasters) still shares the game's one place: one of those at a time. Under the list: herbs, ore, pools, gas
clouds, stable masters and spirit healers.

## Zooming the minimap

The mouse wheel over the minimap zooms it in and out (a tick in the settings, on "The map" page).

## Your group on the minimap

Each member of your party or raid is a dot in the color of its class that moves smoothly (the game moves its own marks
about once a second). In dungeons without a map the game's own marks are shown. "The same for me" in the settings puts one in place of your own arrow too,
with a small pointer to where you look.

## Settings

`/smaps` (or the "Options" button on the world map) opens the window, with a page each for the map, nodes, NPCs, quests and rares. Each kind of mark (nodes, quests, what your quests ask, dungeon
entrances, your group) has a size of its own there, from 50% to 200%.

## Commands

- `/smaps quests` opens the quest finder
- `/smaps bark` turns the quest barker on or off
- `/smaps flight`, `trainer`, `mining` (any profession), `mailbox`, `repair`, `inn`, `bank`, `auction`, `stable`, `healer`: the arrow points to the nearest one
- `/smaps dungeons` opens the list of dungeon maps
- `/smaps hide <node>` stops one kind of node from being shown (its full name, as the tooltip has it)
- `/smaps show <node>` brings it back; `/smaps hidden` lists what is hidden

Works with the English game only (zones are matched by name).
