# ShaggyTooltips 1.78

Market value, disenchant value (with the materials) and sell price on item tooltips. Minimum buyout and, with
ShaggyAccounting installed, what you have sold can be switched on too. Options with `/stt`.

GearScore: an item's score on its tooltip, just above the source (and how it compares with what you wear in that
slot), a player's score and average item level on their tooltip a moment after you point at them (they have to be
close enough to inspect; their talents, "Protection (0/53/18)", come with it), and the same on the inspect window. It uses the scale 3.3.5 players know, so the numbers
match.

Appearances (transmog): on a server with a transmog collection (ChromieCraft), something you could wear whose look
you have not collected says "New appearance". "Appearances: ask the server" in the settings (or `/stt sync`) fetches
your collection once; new looks are noted by themselves after that.

An item that teaches a mount or a companion pet says "Learned" (green) or "Not Learned" (red).

Where an item comes from: one "Source" line with the main source, always the last line of the tooltip, such as
"Source: Keristrasza (The Nexus: heroic) 25%", "Source: Vendor, Arcanist Ivrenne (Northrend) for 19 Emblem of Heroism" (what it costs, when that is emblems, honor or the like), "Source: Quest, ...",
"Source: Made with Blacksmithing (450)" (the skill needed to learn it) or "Source: World drop (832 kinds of creature, 4 kinds of chest)". Hold Shift to see
every source. The list (`Sources.lua`) is made from an AzerothCore world database, so drop chances are that server's;
another server may have set some differently.

Creatures
---------
Point at a creature. All of it is always shown, in combat too; only the drops wait for Shift:

- Max health and max mana (max health for players too)
- Killed: how often you or your group killed it, for each character
- Kills to level, and the experience each gives, on corpses too (not at the highest level). Your rested experience,
  your heirlooms and your character's experience rate are counted in; the rate is read off your own kills
- Damage and DPS: what it hits for, before your armor, how often, and what that makes a second
- Low health: what it does when it is nearly dead (runs away, calls for help, casts something), and when
- Gold per kill: its coins, on average
- Skinning (or herbs, ore, scrap): the skill it asks, green when yours is enough
- Pockets, for rogues; reputation
- Can use: what it can do to you (stun, fear, silence, polymorph, root, slow, disarm, interrupt, knock back, less healing, mana
  burn), with the spell that does it; hold Shift for all of its spells
- Immune: to which stuns, slows, fears and so on, and to which magic
- Drops, while you hold Shift: all of them, how often, and what they are worth

Nothing has to be killed first: the list (`Creatures.lua`, made by `build-creatures.py`) is the server's own. In a dungeon
or raid it goes by the difficulty you are in. The tooltip
of a creature or a player is at the mouse. Each of these can be switched off with `/stt`.

Part of the Shaggy addons for World of Warcraft 3.3.5a (Wrath of the Lich King). Each one works on its
own and they work together when installed side by side. Written by Shaggy.

If the ShaggyAIO pack is installed with its own ShaggyTooltips module switched on, this copy switches itself off (and says so
once in chat at login). Switch the module off in Shaggy_Hub to use this one; its settings and data are brought over
the first time it runs.
