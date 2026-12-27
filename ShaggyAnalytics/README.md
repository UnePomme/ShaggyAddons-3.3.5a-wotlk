# ShaggyAnalytics 1.3

Shows how you use the Shaggy addons, for World of Warcraft 3.3.5a (Wrath of the Lich King). `/sanalytics` opens it.

- **For each addon**: how often its windows were opened and for how long, commands typed, settings changed, errors, and the
  most memory it has held. Click a heading to sort, click an addon for its details.
- **Today, 7 days, All time**, for all your characters or one of them.
- **Copy**: all of it as text.
- Errors are counted when ShaggyHub is there (it keeps the log). Processor time shows when the game measures it.
- `/sanalytics clear` empties it (it asks first).

It counts from the day you install it, and keeps the numbers on your computer.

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

- While it is ticked you sit in a chat channel named `ShaggyData`. Nothing is said in it, and it does not show in your chat. It
  takes one of your ten channels.
- Anybody could join that channel and see that you are there. Someone who wrote an addon for it could ask yours for
  the same numbers, which is why nothing private is in them.
- The numbers go by addon whispers, so the name of the character you are on is seen, as with any whisper.
- Untick it, or type `/sanalytics send off`, to stop at once and leave the channel.
