# ShaggyAlert 1.27

A sound the moment something on the ground is hurting you, so that you step out before you have read what it is.
For World of Warcraft 3.3.5a (English game client: spells are matched by their English names).

## The three alerts

- **Move**: you are standing in something that will kill you (fire on the ground, a void zone, lava). Three rising
  notes, a flash at the edge of the screen.
- **Mild**: something lesser is ticking on you because of where you stand. Two soft knocks.
- **Avoidable**: you were hit by something you could have stepped away from. A falling note.

Each alert also names the spell in the middle of the screen.

With the game's sound effects switched off (Ctrl+S) the alerts are silent too; the words and the flash still show.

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
