# ShaggyGames 1.25

Games to play inside World of Warcraft 3.3.5a, against other players who have ShaggyGames or against the computer.

Open it with `/sgames`.

## Players

The left side lists everyone found who has ShaggyGames:

- your guild, your group and the friends on your friends list, with no setup;
- with **Across the realm** ticked (it is to begin with), anyone else on the realm who ticked it too. For this the addon joins a chat
  channel called `ShaggyAddons`, which the Shaggy addons share so that together they take one of your ten channels;
  nothing of it shows in your chat windows.

Click a player and press **Invite** (or double-click the name). They get a question with Accept and Decline.
`/sgames invite Name` does the same.

Right-click a name and pick **Ignore** to take that player off your list and turn their invitations away;
click **ignored** above the list to bring one back.

Untick **Take invitations** to be left alone. Invitations are refused by themselves while you are fighting.

## The games

Pick a game above the board, then invite a player or press **Computer** (easy, normal or hard). Whoever went second goes
first in the next game.

- **Connect 4**: click a column to drop your piece; four in a line wins.
- **Chess**: all the rules, with castling, taking in passing and promotion. Click a piece, then one of the marked squares. A
  draw is called by itself (stalemate, the same position three times, fifty moves without a capture, too little left to win).
- **Checkers**: jumps have to be taken, kings go both ways, whoever cannot move has lost. For a chain of jumps click each square
  in turn.
- **Reversi**: put a piece so that theirs are caught between two of yours; they turn over. Most pieces wins.
- **Battleboat**: click a ship to move it, right-click to turn it, then **Ready**. Take turns to fire; sink all five.
- **Poker**: Texas hold'em for two, no limit. Both start with 1000 chips and play until one has them all. The blinds go up
  every eight hands. Set a raise with the buttons or the mouse wheel.

**Give up** ends a game. Against a player it counts as a loss once both of you have moved. Your wins and losses are kept for each
game, against each player and against the computer at each level.

If the window is closed when your turn comes, a line in your own chat window says so.

## Fair play

- Both sides check every move against the rules.
- Battleboat: before the first shot each side sends a fingerprint of where its ships are. At the end the winner's ships are
  shown and checked against it, so moving a ship or giving a false answer loses the game.
- Poker: both players lock and shuffle the deck, one after the other, so neither addon knows the other's cards or what comes next.

## Commands

- `/sgames` opens the window; `/sgames chess` (or any other game) opens it on that game
- `/sgames invite Name` and `/sgames computer` start the game that is picked

## Good to know

- Both players need ShaggyGames 0.3 or newer. A game is lost track of if either player reloads or logs off.
- The messages between players are addon messages; nothing is said in chat.
