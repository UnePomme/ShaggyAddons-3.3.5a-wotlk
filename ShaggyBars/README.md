# ShaggyBars 1.197

Action bars, cast bars, heal frames and the Diablo bar art for World of Warcraft 3.3.5a, in place of Bartender4,
Quartz, HealBot and Decursive.

- **Action bars**: ten bars (bar 1 changes page with stances, stealth, possess and vehicles), pet, stance and bag
  bars, the micro menu, and XP and reputation bars.
- **Diablo parts**: the Diablo bar (the frame around the action bars, with statues, skull and XP groove), the health
  and power orbs, the wide Diablo target bar, the Diablo button bar and the performance bar.
- **Blizzard bar**: the game's own stone strip with gryphons or lions behind your bars (whole strip, one bar or two),
  with "Fit action bars".
- **Every bar**: opacity, when it hides (in combat, out of combat, in a vehicle, mounted, stealthed, with or without a
  pet, in or out of a group, or always), its size, and its position (across / up from the middle of the screen,
  one-pixel nudges, centre, back to its default place).
- **Overlay**: the Diablo look for the rest of the game: tooltips with a dark panel and thin Diablo frame, the game's
  windows in warm brown (five tones), the title font, and grey or dark
  buttons for all Shaggy windows. Each part on its own (ShaggyBars options > Overlay).
- **Escape menu**: the game menu with large Diablo buttons on worn, scratched stone; on or off, its size and how
  strongly the stone shows are on its own page (ShaggyBars options > Diablo Esc Menu).
- **Cast bars**: player, target, focus and pet, with latency and pushback on yours, a GCD bar, a swing timer and
  breath / fatigue bars. A target's cast you cannot interrupt is grey with a shield; one you CAN interrupt right now
  (your interrupt ready and in range) gets a pulsing gold border. Interrupted casts say by whom.
- **Combo points**: five small orbs over the action bars, for rogues and druids in cat form (size, space between them, with
  or without the empty places).
- **Heal frames**: a small frame for you, your party and their pets, or the whole raid by group, in the Diablo
  look: the Diablo target bar made small, or a plain box (life in blood red, or class or health colours). Click to cast: every mouse button, plain or with Shift, Ctrl
  or Alt, casts a spell on the one you click, or targets, opens the menu, sets focus or runs a macro line; set per
  talent spec in the settings ("Heal frames"), where a spell dropped from the spellbook fills a box in. Icons with
  the time left for your own heals over time and shields, healing on its way drawn ahead of their life (from
  LibHealComm-4.0 when another addon has loaded it, otherwise worked out from who is casting at whom), out of range
  frames fade, someone who steers a vehicle has its life on their frame while in it (can be switched off), your target gets a gold edge and whoever has aggro a red one. A little cure square on each frame lights up red when that one has a debuff your class can take off; click it to cure them (a second cure, for priests and druids, is on the right button). "Party" sits over you and your party and a raid by group has the group's name over each group (right-click a name for the party and raid menu: ready check, loot, difficulty, reset instances, leave); and the groups can sit in lines of as many as you choose (two lines of four, say), or each group can be a frame of its own that you move like any bar. "Try it out" in the settings fills them
  with a made-up party or a raid of 10, 25 or 40 to see how they look.
- **Settings**: `/sbars` opens the settings window (also "Open" in ShaggyHub). Unlock the bars there (or
  `/sbars unlock`): drag them (with "Snapping" ticked they line up with other bars and the screen's edges and middle; hold Shift to place freely). Size, buttons per
  row, spacing and fade are sliders in the settings of each bar. Right-click a
  bar to switch it off or on.
- **Setup** (`/sbars setup`, or "Setup" at the bottom of the settings list): a guide through the big choices, with a
  picture of each: the art behind the action bars, statues, orbs, target bar, nameplates, group health bars, cast bars,
  the colour of the game's windows, tooltips, titles, buttons and the extras. Nothing changes until Finish. **Default**
  there sets everything back to how it comes; key bindings and the spells for clicks on the heal frames stay.
- **Lock bars during combat** (off by default): tick it if spells should not be dragged on and off the bars in a fight.
- **Keys**: `/sbars bind`, then point at a button and press a key (Backspace clears, Esc when done). The game's own
  action bar keys already work on the matching ShaggyBars buttons.
- **Cooldown numbers on everything**: the time left on every cooldown in the game (any bar, bags, items, frames), with
  a flash when one is done; choose the shortest cooldown shown, tenths, text size and the smallest icon (off by
  itself when OmniCC is loaded).
- **Buttons**: cooldown numbers, range and power colours, and the button
  you press lights up for a moment.
- **Moving over**: the first time it runs on a character it takes that character's Bartender4 layout, key bindings
  and Diablo part settings, and Quartz's cast bar positions (`/sbars import` takes the Bartender4 layout again,
  `/sbars reset` goes back to the default layout).

While Bartender4 is switched on (the ShaggyAIO pack's module), ShaggyBars stays off, and while Quartz is on its cast
bars stay off: switch those off in Shaggy_Hub. After installing or updating, restart the game once so it can read
the new art and fonts.

Part of the Shaggy addons for World of Warcraft 3.3.5a (Wrath of the Lich King). Each one works on its
own and they work together when installed side by side. Written by Shaggy.
