# ShaggyBuffs 1.33

Paladin blessings for a group, in place of PallyPower. `/sbuffs` (or `/shaggybuffs`) opens the assignments.

**Who gives what.** A line for each paladin in the group and a column for each class (and pets): which greater
blessing that paladin gives that class, and which aura they keep up. Click a square for the next blessing that
paladin knows, right-click for the one before, Shift-click to give the whole line that blessing. You can change your
own line; the raid leader and assistants (the party leader in a party) can change everyone's, and anyone can for a
paladin who ticks "Others may change my line".

**Shared with PallyPower.** ShaggyBuffs speaks PallyPower's own messages, so paladins with PallyPower and paladins
with ShaggyBuffs see and change one set of assignments: what each knows, the blessings per class, small blessings
for single players, auras, how many Symbols of Kings each has left.

**The bar.** A button for each class you are to bless, only for the classes that are here: how many lack it (red),
or how long it has left (yellow when it runs out soon, green otherwise). Click casts the greater blessing on someone
of that class in range; right-click casts the small one on whoever lacks it. The "buff" button casts what is needed
next. There are buttons for your aura, your seal (right-click it to choose the seal) and Righteous Fury, red while
they are not up. Drag the bar by its left end; `/sbuffs reset` puts it back in the middle.

**Extras.** "Auto" shares the blessings out by itself: each class gets what suits it best, as many blessings as there
are paladins, each from the paladin best at it. "Report" says the assignments in raid or party chat.
`/sbuffs auto`, `/sbuffs report` and `/sbuffs bar` do the same from the chat line.

Small blessings for single players that a PallyPower user sets are kept and cast; setting them from ShaggyBuffs is
not there yet. What a click casts is settled just before the click while you are out of combat; in combat a button
keeps what it was last given.

While PallyPower itself is running (the ShaggyAIO pack's module, or the addon), ShaggyBuffs stays off.

It wears the Shaggy look (see CREDITS.md). After installing or updating, restart the game once so it can read the
new art and font.

Part of the Shaggy addons for World of Warcraft 3.3.5a (Wrath of the Lich King). Each one works on its
own and they work together when installed side by side. Written by Shaggy.

## Every other class

The same bar, with what your class has. Right-click the gem for its settings.

- **A choice button**: the one thing of its kind you keep up. Hunter: aspect. Mage and warlock: armor. Death
  knight: presence. Warrior: shout. Shaman: shield. Green while it is up, red while it is not; click to cast it.
  Which one it casts is chosen in the settings window.
- **Buff buttons**: priest (Fortitude, Spirit, Shadow Protection), mage (Arcane Intellect), druid (Mark of the
  Wild), death knight (Horn of Winter). Each shows how many in the group lack it, or how long it has left. Click
  casts the group version on someone who lacks it; right-click casts the single one; Shift-click renews anyway.
- **Buffs for one person**: druid (Thorns), shaman (Earth Shield), priest (Fear Ward), warrior (Vigilance), mage (Focus
  Magic). Click casts it on the one it is for; target someone in your group and right-click to make it for them from
  then on. Until then it is for you, where it can go on yourself.
- **Buffs only you can have** (Inner Fire, Vampiric Embrace, Bone Shield, Trueshot Aura): red while missing, click
  to cast.

Rogues have nothing of the kind and get no bar. A group leader of another class can still open the paladins'
assignments with `/sbuffs pally`.
