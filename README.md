# ShaggyAddons

A set of addons for World of Warcraft 3.3.5a (Wrath of the Lich King), all in one look: dark windows with a thin
Diablo frame. Each addon works on its own. Take one, a few, or all of them.

Made and played on ChromieCraft (AzerothCore). Some features read data made for that server; on others, dates, drops or
prices may differ.

## Install

1. Download this repository: **Code > Download ZIP**, and unzip it.
2. Copy the folders you want (`ShaggyBags`, `ShaggyMaps` and so on) into `World of Warcraft\Interface\AddOns`.
3. Restart the game. A `/reload` is not enough the first time: the game reads new pictures and fonts only when it starts.

To update, replace the folders with the new ones. Your settings are kept by the game in another place (`WTF`).

**New here?** Start with ShaggyHub: it lists the others, opens them, and switches them on and off.

## The addons

| Addon | Version | Opens with | What it is for |
|---|---|---|---|
| [ShaggyAccounting](#shaggyaccounting) | 1.54 | `/sacc` | Sales, purchases and gold over time |
| [ShaggyAlert](#shaggyalert) | 1.27 | `/salert` | Warns you of bad ground and of hits you could avoid |
| [ShaggyAnalytics](#shaggyanalytics) | 1.33 | `/sanalytics` | How you use these addons |
| [ShaggyAuctions](#shaggyauctions) | 1.69 | `/sah` | Auction house: scan, search, sell |
| [ShaggyBags](#shaggybags) | 1.89 | `/sbags` | All bags in one window |
| [ShaggyBars](#shaggybars) | 1.166 | `/sbars` | Action bars, orbs, frames, nameplates |
| [ShaggyBuffs](#shaggybuffs) | 1.33 | `/sbuffs` | Class and group buffs |
| [ShaggyCalendar](#shaggycalendar) | 1.34 | `/scal` | Holidays, lockouts, notes |
| [ShaggyDisenchant](#shaggydisenchant) | 1.57 | `/sde` | Disenchant, mill and prospect |
| [ShaggyGames](#shaggygames) | 1.22 | `/sgames` | Board and card games |
| [ShaggyGuild](#shaggyguild) | 1.29 | `/sguild` | Guild roster, ranks, history, recruiting |
| [ShaggyHub](#shaggyhub) | 1.52 | `/shaggyhub` | One window for all addons |
| [ShaggyJournal](#shaggyjournal) | 1.40 | `/sj` | Collections, reputations, characters |
| [ShaggyLoot](#shaggyloot) | 1.46 | `/sloot` | Looting, rolls, vendors, junk |
| [ShaggyMacro](#shaggymacro) | 1.57 | `/smacro` | Long macros and sequences |
| [ShaggyMail](#shaggymail) | 1.39 | `/smail` | A quicker mailbox |
| [ShaggyMaps](#shaggymaps) | 1.97 | `/smaps` | Quests, places, rare creatures and dungeon maps |
| [ShaggyMessenger](#shaggymessenger) | 1.150 | `/sme` | Whispers and chat in tabs |
| [ShaggyOutfits](#shaggyoutfits) | 1.68 | `/soutfit` | Gear sets and looks |
| [ShaggyProfile](#shaggyprofile) | 1.63 | `/sprofile` | Save and load the whole interface |
| [ShaggyRecipes](#shaggyrecipes) | 1.50 | `/srecipes` | Recipes and levelling professions |
| [ShaggyStats](#shaggystats) | 1.27 | `/sstats` | Every stat at once |
| [ShaggyTalents](#shaggytalents) | 1.29 | `/stalents` | Talent trees and builds |
| [ShaggyTooltips](#shaggytooltips) | 1.73 | `/stt` | More on items and creatures |
| [ShaggyTranslate](#shaggytranslate) | 3.13 | `/stranslate` | English and Spanish chat |

### ShaggyAccounting

What you sold and bought, where your gold comes from and where it goes, a chart of your gold over time for each character, profit per item, and a CSV export. Open it with `/sacc`.

<img src="images/ShaggyAccounting.png" width="800" alt="ShaggyAccounting">

Summary, every sale, and what each item earned:

<img src="images/ShaggyAccounting-summary.png" width="800" alt="Summary">

| | |
|---|---|
| <img src="images/ShaggyAccounting-ledger.png" width="440" alt="Ledger"> | <img src="images/ShaggyAccounting-items.png" width="440" alt="Items"> |

[More about ShaggyAccounting](ShaggyAccounting/README.md)

### ShaggyAlert

A sound, and a flash at the edge of the screen, the moment you stand in something harmful or take a hit you could have avoided. Open it with `/salert`.

<img src="images/ShaggyAlert.png" width="504" alt="ShaggyAlert">

[More about ShaggyAlert](ShaggyAlert/README.md)

### ShaggyAnalytics

How you use these addons: windows opened and for how long, commands, settings changed, errors and memory, for today, the last seven days or all time. Its Server page charts how many players are on your server, and when the server was updated. Open it with `/sanalytics`.

The numbers stay on your computer unless you tick **Send Analytics**, which is off to begin with. [What is sent, and what is not](ShaggyAnalytics/README.md#send-analytics)

<img src="images/ShaggyAnalytics.png" width="800" alt="ShaggyAnalytics">

[More about ShaggyAnalytics](ShaggyAnalytics/README.md)

### ShaggyAuctions

A tab on the auction house: full scan with market values, search with vendor and disenchant deals, selling with suggested prices, and cancelling what was undercut. One purchase per click; nothing is bought by itself. Open it with `/sah`.

<img src="images/ShaggyAuctions.png" width="800" alt="ShaggyAuctions">

Search filters and settings:

<img src="images/ShaggyAuctions-options.png" width="900" alt="Search filters and settings">

[More about ShaggyAuctions](ShaggyAuctions/README.md)

### ShaggyBags

All your bags in one window and the bank in another. Search, sort, item counts, junk marks, and a look into the bags of your other characters. Open it with `/sbags`.

<img src="images/ShaggyBags.png" width="480" alt="ShaggyBags">

[More about ShaggyBags](ShaggyBags/README.md)

### ShaggyBars

Action bars, cast bars, health and power orbs, unit frames, heal frames with click casting, nameplates and a damage meter, in the Diablo look or with the game's own art. A setup walks you through it the first time. Open it with `/sbars`.

<img src="images/ShaggyBars.png" width="900" alt="ShaggyBars">

Setup: pick the art behind your bars:

<img src="images/ShaggyBars-setup.png" width="640" alt="Setup: pick the art behind your bars">

More of the choices it asks about:

| | |
|---|---|
| <img src="images/ShaggyBars-setup-orbs.png" width="440" alt="Life and power"> | <img src="images/ShaggyBars-setup-target.png" width="440" alt="Target, pet and focus"> |
| <img src="images/ShaggyBars-setup-group.png" width="440" alt="Group health bars"> | <img src="images/ShaggyBars-setup-windows.png" width="440" alt="Colour of the game windows"> |

Nameplates:

<img src="images/ShaggyBars-nameplates.png" width="360" alt="Nameplates">

Damage meter:

<img src="images/ShaggyBars-meter.png" width="330" alt="Damage meter"> <img src="images/ShaggyBars-meter-plain.png" width="194" alt="Damage meter without its frame">

Heal frames, for a party and a raid (a made-up group):

<img src="images/ShaggyBars-heal-party.png" width="194" alt="Heal frames of a party"> <img src="images/ShaggyBars-heal.png" width="568" alt="Heal frames of a raid">

[More about ShaggyBars](ShaggyBars/README.md)

### ShaggyBuffs

Your class's buffs on a bar: group buffs with who lacks them, and your aspect, armor, presence, shout or shield. For paladins: blessings shared with everyone in the group who has ShaggyBuffs or PallyPower. Open it with `/sbuffs`.

<img src="images/ShaggyBuffs.png" width="671" alt="ShaggyBuffs">

[More about ShaggyBuffs](ShaggyBuffs/README.md)

### ShaggyCalendar

Holidays, Darkmoon Faire, battleground weekends, fishing contests and your raid lockouts in a calendar, with your own notes and crafting cooldowns. Dates can be moved to fit your server. Open it with `/scal`.

<img src="images/ShaggyCalendar.png" width="800" alt="ShaggyCalendar">

[More about ShaggyCalendar](ShaggyCalendar/README.md)

### ShaggyDisenchant

Everything in your bags you can disenchant, mill or prospect in one list, one click per item. Skip an item once or for good. Open it with `/sde`.

<img src="images/ShaggyDisenchant.png" width="318" alt="ShaggyDisenchant">

[More about ShaggyDisenchant](ShaggyDisenchant/README.md)

### ShaggyGames

Connect 4, chess, checkers, Reversi, Battleboat and poker, against other players who have ShaggyGames or against the computer. Open it with `/sgames`.

<img src="images/ShaggyGames.png" width="800" alt="ShaggyGames">

[More about ShaggyGames](ShaggyGames/README.md)

### ShaggyGuild

Your guild in one window, in place of the game's own. Sort and search the roster, tick several members and change their rank together, see who has been away, and link alts to their main. Keeps a history of who joined, left or was promoted, and of whom you invited. Open it with `/sguild`.

<img src="images/ShaggyGuild.png" width="900" alt="ShaggyGuild">

The history, and what each rank may do (for the guild master):

| | |
|---|---|
| <img src="images/ShaggyGuild-history.png" width="440" alt="History"> | <img src="images/ShaggyGuild-control.png" width="440" alt="Ranks"> |

[More about ShaggyGuild](ShaggyGuild/README.md)

### ShaggyHub

One window for all your addons: switch them on and off, or open them. One minimap button in place of many, an error log, and a way to move and size any window. Open it with `/shaggyhub`.

<img src="images/ShaggyHub.png" width="547" alt="ShaggyHub">

The list on the minimap button:

<img src="images/ShaggyHub-minimap.png" width="546" alt="The list on the minimap button">

[More about ShaggyHub](ShaggyHub/README.md)

### ShaggyJournal

Mounts and pets, reputations, attunements, achievements and all your characters: what you have, what is missing, and where it comes from. Open it with `/sj`.

<img src="images/ShaggyJournal.png" width="800" alt="ShaggyJournal">

The other pages:

| | |
|---|---|
| <img src="images/ShaggyJournal-reputation.png" width="440" alt="Reputation"> | <img src="images/ShaggyJournal-attunements.png" width="440" alt="Attunements"> |
| <img src="images/ShaggyJournal-achievements.png" width="440" alt="Achievements"> | <img src="images/ShaggyJournal-characters.png" width="440" alt="Characters"> |

[More about ShaggyJournal](ShaggyJournal/README.md)

### ShaggyLoot

Fast loot, a compact loot window, roll bars with rules that can roll for you, vendors as one searchable list, and junk selling. Open it with `/sloot`.

<img src="images/ShaggyLoot.png" width="388" alt="ShaggyLoot">

Roll bars; a choice you cannot make is grey:

<img src="images/ShaggyLoot-rolls.png" width="312" alt="Roll bars">

[More about ShaggyLoot](ShaggyLoot/README.md)

### ShaggyMacro

Macros longer than 255 characters, and sequences: one button that runs the next step with every press. Open it with `/smacro`.

<img src="images/ShaggyMacro.png" width="800" alt="ShaggyMacro">

[More about ShaggyMacro](ShaggyMacro/README.md)

### ShaggyMail

Open All with filters, ticks to open or return many mails at once, quick clicks and an address book. Open it with `/smail`.

<img src="images/ShaggyMail.png" width="394" alt="ShaggyMail">

Settings:

<img src="images/ShaggyMail-settings.png" width="800" alt="Settings">

[More about ShaggyMail](ShaggyMail/README.md)

### ShaggyMaps

Quests on the map and minimap with a tracker and an arrow. Trainers, flight masters, herbs, ore, fishing pools and gas clouds. A map of every dungeon and what its bosses drop. A horn and a target button when a rare creature is near. Open it with `/smaps`.

<img src="images/ShaggyMaps.png" width="800" alt="ShaggyMaps">

Every quest, by zone:

<img src="images/ShaggyMaps-quests.png" width="800" alt="Quests by zone">

A dungeon map:

<img src="images/ShaggyMaps-dungeon.png" width="800" alt="A dungeon map">

[More about ShaggyMaps](ShaggyMaps/README.md)

### ShaggyMessenger

Whispers, guild, group and channels in one messenger window with tabs. Shows who is there with their class and level, and keeps your conversations between sessions. Also a tidier chat and chat sounds. Open it with `/sme`.

<img src="images/ShaggyMessenger-whispers.png" width="800" alt="Whispers">

A channel, with who is there:

<img src="images/ShaggyMessenger.png" width="800" alt="ShaggyMessenger">

[More about ShaggyMessenger](ShaggyMessenger/README.md)

### ShaggyOutfits

Sets of gear to change into with one click, or by themselves when you change spec or enter a battleground. The Looks window browses appearances for transmogrification. Open it with `/soutfit`.

<img src="images/ShaggyOutfits-sets.png" width="453" alt="Your outfits">

Looks, to try on and price a transmog:

<img src="images/ShaggyOutfits.png" width="800" alt="ShaggyOutfits">

[More about ShaggyOutfits](ShaggyOutfits/README.md)

### ShaggyProfile

One profile name for the whole interface: the settings of your addons, and the game's options, keys, macros and chat, saved and loaded together. Export a profile as text to use it on another computer. Open it with `/sprofile`.

<img src="images/ShaggyProfile.png" width="453" alt="ShaggyProfile">

[More about ShaggyProfile](ShaggyProfile/README.md)

### ShaggyRecipes

Every recipe a vendor sells and where to buy it, with a pin on the map. Beside a profession's window: what to make next to raise your skill cheaply. Open it with `/srecipes`.

<img src="images/ShaggyRecipes.png" width="764" alt="ShaggyRecipes">

Recipes you can still learn, and where to get them:

<img src="images/ShaggyRecipes-browser.png" width="800" alt="Recipes you can still learn">

[More about ShaggyRecipes](ShaggyRecipes/README.md)

### ShaggyStats

Every stat at once in a panel beside the character sheet: gear score, attributes, melee, ranged, spell and defenses. Open it with `/sstats`.

<img src="images/ShaggyStats.png" width="640" alt="ShaggyStats">

[More about ShaggyStats](ShaggyStats/README.md)

### ShaggyTalents

All three talent trees in one window, with builds you can plan ahead, share as a link and spend with one click. Open it with `/stalents`.

<img src="images/ShaggyTalents.png" width="800" alt="ShaggyTalents">

[More about ShaggyTalents](ShaggyTalents/README.md)

### ShaggyTooltips

Market value, disenchant value, GearScore and where an item comes from, in its tooltip. For creatures: health, damage, what they drop and what they are immune to. Open it with `/stt`.

<img src="images/ShaggyTooltips.png" width="736" alt="ShaggyTooltips">

Every line can be switched off:

<img src="images/ShaggyTooltips-settings.png" width="800" alt="Settings">

[More about ShaggyTooltips](ShaggyTooltips/README.md)

### ShaggyTranslate

English and Spanish chat translated inside the game. `/spanish` and `/english` translate what you type. Rough, but quick. Open it with `/stranslate`.

<img src="images/ShaggyTranslate.png" width="478" alt="ShaggyTranslate">

[More about ShaggyTranslate](ShaggyTranslate/README.md)

The names of characters and players in the pictures are made up, and so are the messages in the ShaggyMessenger pictures.

## Good to know

- The game's own language should be English for ShaggyAlert, ShaggyRecipes and a few parts of others: they go by names.
- Used the ShaggyAIO pack before? A module of the pack that does the same job goes first. Switch it off to use the addon from here.
- An error? ShaggyHub keeps a log (`/shub errors`) with a report to copy. Look it over before you post it: it can hold names.

## Credits and license

Written by Shaggy. Licensed under the GNU General Public License v3 (see `LICENSE`), except for these parts:

- The frames, buttons, orbs and bar art are from **DiabolicUI** by **Lars Norberg** (Goldpaw), MIT License.
- The pictures of the Classic and Outland dungeons in ShaggyMaps are from **Atlas** by **Dan Gilbert**, GNU GPL v2.
- Lists of quests, places, drops and creatures are made from the world database of **AzerothCore** (azerothcore.org), GNU AGPL v3.

The font, ShaggyReliquary, was drawn for these addons.

Many of these addons do the job of a well-known older one, written anew. The `CREDITS.md` in an addon's folder names it.

World of Warcraft, Diablo and their art belong to Blizzard Entertainment. These addons are free, made by a fan, and have nothing
to do with Blizzard.
