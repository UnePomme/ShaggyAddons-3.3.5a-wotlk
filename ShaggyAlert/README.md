# ShaggyAlert 1.13

A sound the moment something on the ground is hurting you, so that you step out before you have read what it is.
For World of Warcraft 3.3.5a (English game client: spells are matched by their English names).

## The three alerts

- **Move**: you are standing in something that will kill you (fire on the ground, a void zone, lava). Three rising
  notes, a flash at the edge of the screen.
- **Mild**: something lesser is ticking on you because of where you stand. Two soft knocks.
- **Avoidable**: you were hit by something you could have stepped away from. A falling note.

Each alert also names the spell in the middle of the screen.

With the game's sound effects switched off (Ctrl+S) the alerts are silent too; the words and the flash still show.

## Rare creatures

A horn, the rare's name on the screen and a button that targets it, when a rare of the zone you are in is near.
A rare is found in three ways: the game learns of it (this works before you can see it, but only the first time
you ever meet that rare: after that the game goes on remembering it), its name plate is on the screen, or it is
under your mouse or targeted. The places each rare can be are marked on the zone's map with a skull, each rare in a colour
of its own; a key at the bottom left of the map names the zone's rares, each with a tick (unticked: no skulls and no
alert for that one).

- `/salert rares` lists the rares of this zone; `/salert rare test` shows an alert
- `/salert rare choose` (or "Choose..." in the settings) lists every rare with a tick: unticked, a rare sounds no
  alert and has no skull on the map
- `/salert rare add <name>` watches for a creature of your own; `/salert rare remove <name>`
- `/salert rare never <name>` stops one rare from sounding; `/salert rare allow <name>` brings it back
- `/salert rare again` lets a rare that sounded a moment ago sound again (the same one is quiet for five minutes)

The button cannot appear during combat; it comes when combat ends. Works with the English game only (rares are
matched to zones by name).

## Settings

`/salert` opens the window: switch each kind on or off, the flash, the words, the volume, "only in dungeons, raids
and battlegrounds", and tests.

## Commands

- `/salert test` plays a made-up fight; `/salert test move`, `mild` or `avoidable` plays one alert
- `/salert last` names the last spells that hurt you, and whether each sounds an alert
- `/salert add <spell> [move | mild | avoidable]` adds a spell of your own
- `/salert remove <spell>` stops a spell from sounding
- `/salert reset <spell>` puts a spell back to what the list says
- `/salert own` lists what you have added or removed
- `/salert on`, `/salert off`
