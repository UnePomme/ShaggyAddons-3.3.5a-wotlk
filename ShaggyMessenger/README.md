# ShaggyMessenger 1.138

Whispers in a messenger window, a tidier chat, and chat sounds. Open it with `/sme`; `/sme Name` starts a whisper;
`/sme options` (or the gear in the window) opens the settings. People call it SME for short.

**Messenger.** Every whisper conversation in one window: the people on the left (newest first, with a count of
unread lines), the conversation on the right, a box to type in underneath. The window opens by itself when someone
whispers (not in combat unless you choose that). A round button on the chat window, above the chat menu button,
opens it and shows how many whispers are unread.
The reply key and "Whisper" on a name open it too. Conversations are kept between sessions (the last 200 lines per
person, per character). Enter sends, Up / Down bring back what you typed, Tab goes to the next person, a line
starting with `/` runs as a chat command, Shift-click links items. "Copy" gives a conversation as plain text. Shift + right-click a
name in the list forgets that conversation (it asks first).

Pull the corner at the bottom right to make the window any size (right-click it: the size it came with).

**Tabs.** Next to Whispers there is a tab for Guild, for Party or Raid, and for each numbered channel you are in
(General, Trade, LookingForGroup, your own). A chat tab shows what was said there since you logged in and has a box
to answer; all of them list who is there, and a click on a
name whispers them. In a channel the Game Masters who are online stand at the top, marked GM (on AzerothCore servers). They are folder tabs that
share the room: the more there are, the narrower, with long names cut off (the mouse on one shows the whole name). A
tick in the settings makes them buttons again, with a "More" button at the end of the row. Right-click a channel's tab to leave that channel; its tab stays,
greyed, with what was said (right-click it again to join or to forget it), unless you switch that off. The settings
also say how many messages each chat keeps (50 to 500).

**Levels.** The level stands before a name in the chat windows ([80:Name]) and in the messenger, and in the lists of who
is there, which are in class colours. Chat does not carry it, so what is not known is asked of the server with a quiet
/who, one every seven seconds at most and never in a fight: it can take a moment, and the first line of someone new is
without. What was learned is kept for a month.

**ShaggyGames.** The channel named ShaggyGames has a tab of its own, with everyone who is in it at the left: the place
to find someone for a game (click a name to whisper). The messenger joins it by itself, with or without the
ShaggyGames addon, and what is said there shows only in the messenger. Right-click the tab, or untick it in the
settings, to put it away.

**Channels in order.** General 1, Trade 2, LocalDefense 3, ShaggyGames 4, World 5.
Channels on another number are left and joined again (in a city, where all of them can be joined). The first time on a
character the missing ones are joined too; one you leave after that stays left. LookingForGroup and
GuildRecruitment go behind these, if you are in them. A channel of your own on one of these numbers is never
touched; the messenger says so and leaves everything as it is. "Keep my channels in order" in the settings (on by
default) switches this off.

**Who has it.** The messenger shows who else runs ShaggyMessenger or WIM (an "S" or "W" in the list, a line under the
name, a line in their tooltip, and `/sme who`), and "... is typing" for them. They see you typing as well, unless
you switch that off. WIM switches its own addon messages off on private servers, so a WIM user there is only seen
after typing `/wim addon_messages` once.

**Chat windows.** Timestamps, short channel names ([G], [P], [2]), web addresses as links you can copy, a copy button
on each chat window, names in class colours, the chat box staying on the last channel, arrow keys in the chat box,
Tab to switch channel, mouse wheel scrolling (Shift: a page, Ctrl: to the end), and repeated lines in public
channels hidden, and the last 150 lines of each chat window brought back after a /reload. Each has its own tick.

**Sounds and mentions.** A sound of your choice for whispers, guild, officer, party, raid, raid leader, battleground
and numbered channels (the game's own sounds). When your name or one of your own words is said, the mention sound
plays and the line is collected under "Mentions" in the messenger.

With ShaggyTranslate installed, `/spanish` and `/english` typed in the messenger's box whisper the translation to
the person you are talking to, and translations of what they write appear under their lines.

If WIM is loaded, the messenger part stands down; if Prat is loaded, the chat part does.

It wears the Shaggy look (see CREDITS.md). After installing or updating, restart the game once so it can read the
new art and font.

Part of the Shaggy addons for World of Warcraft 3.3.5a (Wrath of the Lich King). Each one works on its
own and they work together when installed side by side. Written by Shaggy.
