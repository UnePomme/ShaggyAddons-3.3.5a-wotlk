# ShaggyAnalytics 1.49

Shows how you use the Shaggy addons, for World of Warcraft 3.3.5a (Wrath of the Lich King). `/sanalytics` or `/san` opens it.

- **For each addon**: how often its windows were opened and for how long, commands typed, settings changed, errors, and the
  most memory it has held. Click a heading to sort, click an addon for its details.
- **Today, 7 days, All time**, for all your characters or one of them.
- **Copy**: all of it as text.
- Errors are counted when ShaggyHub is there (it keeps the log). Processor time shows when the game measures it.
- `/sanalytics clear` empties it (it asks first).

## Server

The **Server** page (`/sanalytics server`) shows how many players are on your server, now and over time: the past hour, day, week,
month, 3 months, year, or all of it. Point at the chart to read any moment of it.

- The number comes from the server itself: the answer to `.server info`, which AzerothCore servers (such as ChromieCraft) give. It is
  asked every 5 minutes, or every minute while the page is open, and nothing shows in your chat. **Update Now** asks at once.
- **Updates**: every new revision of the server is kept, with the time it was started. They are the yellow lines on the chart; the
  Updates button lists them.
- It is only recorded while you play. Where you were away, the line is faint.
- A server that does not answer addons is left alone. Type `.server info` yourself, and that answer is recorded too.
- This is never sent to anybody, also not with Send Analytics. `/sanalytics clear` leaves it alone.

It counts from the day you install it, and keeps the numbers on your computer.

## Speed

The **Speed** page (`/sanalytics speed`): what your addons cost.

- **Test**: the interface is loaded again, you play on for a minute, and chat says when it is finished. You get the frame rate, the
  slowest frames with what was going on just then, the busiest events, and for each addon its memory, how much memory it takes up a
  second and its processor time. The game is a little slower while it measures time; that ends with your next `/reload`.
- `/sanalytics speed 120` tests for two minutes at once, without the reload and without processor time.
- Frames that take longer than a tenth of a second are noted all the time, with the zone and whether you were fighting (the last 40).
- `/sanalytics perf` lists in chat which addons took longest to start this session (after a **Test**, until the next `/reload`) and
  how much memory each holds.
- **Copy** gives a test as text. The last ten are kept; **Clear** removes them.

## Events

The **Events** page (`/san events`) records your dungeons and raids: every event, the damage and healing of your group, and when the
creatures cast what.

- As you enter it asks whether to record. **Don't ask again** keeps your answer. It ends when the last boss is dead for good and the fight is over, or when you leave.
  If you die and run back, it goes on. As you leave after a finished run, a button offers
  to save it: the game writes to disk only when the interface is loaded again or when you leave the game, and lets an addon do that only
  with a click.
- **Runs**: the last run of each dungeon, Normal and Heroic by themselves. The next one takes its place with its first fight.
- **Graph**: damage, healing and damage taken a second of everybody in the group, over a fight or the whole run, with the deaths.
  Pets and mounts count for their owners. What shields take up is not counted: the game does not tell.
- **Log**: of a run or one fight, every event of the kinds ticked under Options. While it listens: the events the game sends to the
  addons, as they come; right-click a line to leave its kind out, the pane on the right brings them back.
- **Timers**: how long after the pull each creature casts each spell, and how often.
- **Options**: which events are recorded, and what happens as you enter and leave. It can also switch on the game's own combat log
  file (`Logs/WoWCombatLog.txt`) for each run. That file only grows; delete it yourself now and then.
- **Raids** have a question of their own: yes records the raid here and turns on the game's combat log file. As you
  leave it asks whether to turn that off again. Under
  Options it can always do so, or never, and **Raid Test** shows the question (**Dungeon Test** the one for dungeons). A raid that is not finished goes on when you come back
  within six days, and it offers to save each time you leave. Of its trash only the graph and the timers are kept.
- **Start** and **Stop** (`/san events start`, `stop`) do it by hand, also outside dungeons.
- **Clear** deletes the run you are looking at; `/san events clear` deletes them all (it asks first).

A run holds the names of your group. When all runs together get too large (8 MB), the oldest lose their log of single events; their graph
and timers stay.

Neither page is ever sent to anybody, also not with Send Analytics.

## Send Analytics

**Off until you tick it.** With it off, nothing leaves your computer.

Tick it to help make these addons better. This character's numbers then go to the maker of the addons, inside the game, when both
of you are online on the same realm and side. Each of your characters sends only its own.

| Sent | Not sent |
|---|---|
| Time played, logins, frames a second, slow frames | Your account, realm or other characters |
| Each Shaggy addon and its version | Chat, gold, items, where you are |
| Windows opened, and for how long | What a setting was changed to |
| Commands, with the addon's own word (`/sguild default`) | Anything else you typed after a command |
| Names of the settings changed | Names of other players in a setting's name |
| What went wrong in a Shaggy addon (the error's text) | The text of other addons' errors (only how many) |
| Memory and processor time | |

How it works, so you can judge for yourself (the code is in `Share.lua`):

- While it is ticked you sit in a chat channel named `ShaggyAddons`, which the Shaggy addons share (ShaggyGames uses it
  to find players). This addon says nothing in it, and it does not show in your chat. Together they take one of your ten channels.
- Anybody could join that channel and see that you are there. Someone who wrote an addon for it could ask yours for
  the same numbers, which is why nothing private is in them.
- The numbers go by addon whispers, so the name of the character you are on is seen, as with any whisper.
- Untick it, or type `/sanalytics send off`, to stop at once and leave the channel.
