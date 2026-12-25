# ShaggyMacro 1.45

Long macros and one-button sequences for World of Warcraft 3.3.5a (Wrath of the Lich King).

## What it does

- **Long macros:** each macro lives on its own hidden button, so it can be as long as you like instead of 255 characters.
- **Sequences:** a macro with a `#sequence` line runs the next step every time you press it.
- **Put on bar:** makes a small normal macro that presses the hidden button and hands it to your cursor.

## Install

Copy the `ShaggyMacro` folder into `World of Warcraft\Interface\AddOns` and restart the game.

## Commands

| Command | What it does |
|---|---|
| `/sm` or `/smacro` | Opens the window (so does the button at the top right of the game's `/macro` window) |
| `/smacro help` | Opens the help window |
| `/smacro watch` | Shows in chat what every press does; type it again to stop |
| `/smacro rotations` | Brings back deleted rotations of your class |
| `/smacro import` | Copies button and floating macros from Super Duper Macro, if it is loaded |

Press a sequence quickly: every press tries the next step, and whatever is ready is cast.

## Rotations

Each class finds one rotation per spec in its list, for level 80. Pick yours, click **Put on bar** and press it quickly.

- Damage and tank specs: one target. Healing specs: whoever the mouse is over, else your target, else you.
- No macro can see procs or a target's health, so the grey line at the top of each names what to press by hand.
- Most use `/castsequence`, which goes on only when a spell was cast. If it stops at a spell you do not have
  or cannot use, take that spell out of the line, or change target to start again.
- They are yours to change. A deleted one stays away until you type `/smacro rotations`.

## Writing a sequence

```
#showtooltip Spell A -- icon on your bar
#clear -- no red error text while you press it
#sequence -- one step on every press
#reset combat -- step 1 again after a fight
#pre -- lines below run on every press
/startattack -- attack your target
#steps -- the steps begin here
/cast Spell A -- step 1, the opener
/cast Spell B -- step 2
/cast Spell C -- step 3
#loop 2 -- after step 3 go back to step 2
#post -- lines below run after the step
/use 13
```

| Line | Meaning |
|---|---|
| `-- text` | A comment, on a line of its own or after a command: grey, and not run |
| lines above `#sequence` | Stay on the action-bar macro itself (icon, tooltip) |
| `#steps` | One line = one step. Lines right under `#sequence` are steps too |
| `#clear` | No red error text while you press it. Works in a plain macro too |
| `#pre` / `#post` | Lines run on every press, before / after the step. A plain `/cast` under `#pre` takes turns with the steps |
| `#loop N` | After the last step go back to step N (so step 1 can be an opener) |
| `#reset combat` | Back to step 1 when combat ends |
| `#reset [mod:shift]` | Back to step 1 while these macro conditions are true |
| `#reset 10` | Back to step 1 after 10 seconds without a press |
| `#gcd` | During the global cooldown the button waits at its step, however often it is pressed (classes other than paladins and druids need a spell without a cooldown of its own on their action bars, which most have anyway) |
| `#hold 1.5` | Stay on each step for 1.5 s: strict order, but a step on cooldown holds up the rest |

## Good to know

- The game only lets one global-cooldown spell start per press, and no addon can check cooldowns or procs in
  combat. A step that can't be cast is skipped by pressing again, so a sequence never gets stuck.
- For an icon and tooltip, name the spell: `#showtooltip Spell A`. A bare `#showtooltip` has nothing to show,
  because the action-bar macro only presses the hidden button.
- Pressing quickly brings up a lot of red "not ready yet" text. A `#clear` line, in any macro, keeps all red text away while
  you press that one. The rotations have it; delete the line to see the text.
- Changes made in combat take effect when combat ends.
- Macros are saved for the whole account, unless you tick "Class specific" (the rotations have it) or
  "This character".

## Credits

Written by Shaggy. The idea of stepping through a list on one button comes from GnomeSequencer (semlar) and
GSE - Gnome Sequencer Enhanced (TimothyLuke); running long macros through a hidden button is the approach
Super Duper Macro (hypehuman) made popular. No code from any of them is used.
