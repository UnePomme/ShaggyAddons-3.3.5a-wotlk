# ShaggyCalendar 1.24

The holidays of World of Warcraft 3.3.5a (Wrath of the Lich King) in a calendar, with the dates of the ChromieCraft
server and a way to move each of them for any other server.

## What it does

- **The month:** holidays, the Darkmoon Faire, battleground weekends, the fishing contests and your instance resets, each as a
  bar over the days it goes on. Turn off what you don't want to see with the boxes below the month
  (the holidays keep their pictures).
- **The day:** click a day for what is on, how long, and what to do there.
- **Notes:** write something down for a day (**Add note**) or for several in a row: click the first day, then the last one with
  Shift. Click a note on the right to change or delete it.
- **Crafting:** transmutes, alchemy and inscription research, Glacial Bags and other crafting with a long cooldown, on all of
  your characters on the realm: when each is ready, in the calendar, on a page of its own and in chat. Open each profession
  once on every character; the game tells cooldowns only while that window is open.
- **Now and next:** what is on and what comes after it, with the days left.
- **Adjust dates:** move any holiday by a number of days, earlier (-) or later (+), or all of them together. Untick one your
  server does not have. Every realm keeps its own.
- **Read from server:** sets those numbers by what your server tells the game's own calendar.
- A line in chat after you log in: what is on today, and what begins tomorrow (can be turned off).

## Install

Copy the `ShaggyCalendar` folder into `World of Warcraft\Interface\AddOns` and restart the game.

## Commands

| Command | What it does |
|---|---|
| `/scal` | Opens the calendar (so does a click on the calendar at the minimap; a right click there opens the game's own) |
| `/scal crafts` | Opens "Crafting" |
| `/scal dates` | Opens "Adjust dates" |

In "Adjust dates": Shift moves by a week, holding the button down goes on by itself, the mouse wheel over the number works
too, and a right click on the number sets it back to 0.

## Good to know

- Days and times are the server's, not your computer's.
- The dates follow rules, so they go on year after year.
- Winter Veil's presents and New Year's Eve are shown on December 25 and 31. A server that repeats them every 365 days can
  be a day or two early after leap years; move them in "Adjust dates" if yours is.

## Credits

See `CREDITS.md`.
