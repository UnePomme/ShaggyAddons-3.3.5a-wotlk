# ShaggyHub 1.29

One window for all your addons: every installed one is listed with its version and what it does, the Shaggy addons
first and any others under "Other addons". Tick or untick
to switch it on or off for this character (a "Reload UI" button appears when something changed), and "Open" opens
its window. Open ShaggyHub with `/shaggyhub` (also `/shub` when the ShaggyAIO pack's own hub is not loaded) or the
"ShaggyHub" button in the Esc menu.

The gear on the minimap edge gathers every addon's minimap button into one list: hover the gear to see them, click
a line to use that addon's button. The tick in front of each name switches that addon on or off (a "Reload UI" line
appears when something changed). The Shaggy addons with a window are listed there too. Drag the gear around the
minimap; Alt-click it (or `/smm`) to put the original buttons back.

The error log keeps every Lua error an addon runs into, also across reloads and sessions: the message, the addon,
the time, how often, the call stack and the local values. A line in chat says when one was caught; nothing pops up
unless you tick "Also show the game's error window". Open it with `/shub errors`, the "Errors" button in the
ShaggyHub window or the "Errors" line in the minimap menu; pick an error, "Select all", Ctrl+C to copy its report.

Move any window: drag a window by its top edge, or hold Alt and drag it from anywhere (the game's own windows,
the Esc menu and addon windows). It opens there from then on. Alt + right-click a window puts it back; "Reset
windows" in the ShaggyHub window (or `/shub windows reset`) puts all of them back, and the tick next to it
switches the whole thing off.

Alt + mouse wheel over a window makes it bigger or smaller (50% to 200%).

Parts of the screen: `/shub screen` puts a labelled box over the player,
target, focus, pet and party frames, buffs, the minimap and its buttons, the quest tracker, the cast bar, the red
error text and the like. Drag a box to move that part, turn the wheel over it to size it, right-click it to hide
or show it, Alt + right-click to put it back as the game has it. `/shub screen reset` puts everything back. The
game does not allow this for its protected frames during combat, so the screen locks itself when a fight starts.

Lag: the "Hardware Cursor" video option is known to cause lag spikes in this version of the game. ShaggyHub switches it off
the first time it finds it on, and says so in chat. If it is on again at a later login it asks, with a "Don't ask again".
`/shub cursor` switches it off at any time.

It wears the Shaggy look: a dark window with a thin Diablo frame, framed Diablo buttons and the Diablo font
(see CREDITS.md). After installing or updating, restart the game once so it can read the new art and font.

Part of the Shaggy addons for World of Warcraft 3.3.5a (Wrath of the Lich King). Each one works on its
own and they work together when installed side by side. Written by Shaggy.

## Speed

"Speed" in the window, or `/shub speed`: what your addons cost.

- **Test**: the interface is loaded again, you play on for a minute, and chat says when it is finished (`/shub speed` shows the results). You get the frame
  rate, the slowest frames with what was going on just then, the busiest events, and for each addon its memory, how much memory it takes up a second and its
  processor time. The game is a little slower while it measures time; that ends with your next `/reload`.
- `/shub speed 120` tests for two minutes at once, without the reload and without processor time.
- Frames that take longer than a tenth of a second are noted all the time, with the zone and whether you were fighting (the last 40).
- `/shub perf` lists in chat which addons took longest to start this session (after a **Test**, until the next `/reload`) and how much memory each holds.
- **Copy** gives a test as text. The last ten are kept; **Clear** removes them.
