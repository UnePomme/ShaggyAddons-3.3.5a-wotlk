--[[
	ShaggyCalendar: what there is, when it starts and how long it goes on. The dates are ChromieCraft's: the rules of its
	server (AzerothCore) worked out anew here. (Two are set by hand to the day they are meant for: the server repeats the
	presents and New Year's Eve every 365 days, which slips a day after each leap year.) Every offset (see Core.lua) is counted from these dates.
	Each: key, name, a short name for the calendar, group, picture (a "!": one picture for every day), the name in the
	game's own calendar, the days it starts on, the time of day it starts (in minutes), how many hours it lasts, a hint.
]]
local SC = ShaggyCalendar

-- what follows the moon and the sun, by year from 2020 on:
local LUNAR = { 24, 42, 31, 21, 40, 28, 47, 36, 25, 43, 33, 22, 41, 30, 49, 38, 27, 45, 34, 23, 42, 31, 21, 40, 29, 47, 36, 25, 44, 32, 22 }      -- the day of the year: the day before the Chinese New Year
local HARVEST = { 20, 20, 21, 21, 20, 20, 21, 21, 20, 20, 20, 21, 20, 20, 20, 21, 20, 20, 20, 21, 20, 20, 20, 21, 20, 20, 20, 21, 20, 20, 20 }    -- the day in September: two days before autumn begins
local VEIL = { 15, 15, 15, 16, 15, 15, 15, 16, 15, 15, 15, 16, 15, 15, 15, 16, 15, 15, 15, 16, 15, 15, 15, 16, 15, 15, 15, 15, 15, 15, 15 }       -- the day in December: six days before winter begins

SC.EVENTS = {
	{ "lunar", "Lunar Festival", "Lunar Festival", "holiday", [[LunarFestival]], "Lunar Festival", SC.Table(LUNAR, 1), 0, 504,
		"Elders all over the world give a Coin of Ancestry each; the coins are traded in Moonglade, where Omen rises." },
	{ "love", "Love is in the Air", "Love in the Air", "holiday", [[LoveInTheAir]], "Love is in the Air", SC.OnOrAfter(2, 3, 1), 0, 336,
		"Gather love tokens in the cities, and take on the Crown Chemical Co. in Shadowfang Keep." },
	{ "noble", "Noblegarden", "Noblegarden", "holiday", [[Noblegarden]], "Noblegarden", SC.Easter(1), 0, 168,
		"Hunt for brightly colored eggs in the villages where the young heroes start out." },
	{ "children", "Children's Week", "Children's Week", "holiday", [[ChildrensWeek]], "Children's Week", SC.OnOrAfter(4, 25, 1), 0, 168,
		"Show an orphan the world: from Stormwind, Orgrimmar, Shattrath or Dalaran. A pet is the thanks." },
	{ "fire", "Midsummer Fire Festival", "Midsummer", "holiday", [[Midsummer]], "Midsummer Fire Festival", SC.Fixed(6, 21), 0, 336,
		"Honor your side's bonfires, put out the other side's. Ahune waits in the Slave Pens." },
	{ "fireworks", "Fireworks Spectacular", "Fireworks", "holiday", [[Fireworks!]], "Fireworks Spectacular", SC.Fixed(7, 4), 0, 18,
		"Fireworks over the capital cities and Booty Bay." },
	{ "brewfest", "Brewfest", "Brewfest", "holiday", [[Brewfest]], "Brewfest", SC.Fixed(9, 20), 0, 384,
		"Ram races and brews outside Ironforge and Orgrimmar, and Coren Direbrew in Blackrock Depths. The camps are built in the week before." },
	{ "pirates", "Pirates' Day", "Pirates' Day", "holiday", [[PiratesDay!]], "Pirates' Day", SC.Fixed(9, 19), 0, 24,
		"Captain DeMeza in Booty Bay makes a pirate of you for the day." },
	{ "harvest", "Harvest Festival", "Harvest Festival", "holiday", [[HarvestFestival]], "Harvest Festival", SC.Table(HARVEST, 9), 0, 168,
		"Honor the fallen heroes, and feast at the tables outside Ironforge and Orgrimmar." },
	{ "hallow", "Hallow's End", "Hallow's End", "holiday", [[HallowsEnd]], "Hallow's End", SC.Fixed(10, 18), 0, 335,
		"Trick or treat at the innkeepers, and the Headless Horseman in the Scarlet Monastery." },
	{ "dead", "Day of the Dead", "Day of the Dead", "holiday", [[DayOfTheDead]], "Day of the Dead", SC.Fixed(11, 1), 0, 47,
		"Celebrate with the spirits in the graveyards of the capital cities." },
	{ "pilgrim", "Pilgrim's Bounty", "Pilgrim's Bounty", "holiday", [[HarvestFestival]], "Pilgrim's Bounty", SC.Nth(11, 4, 4, -4), 0, 167,
		"Cook, and share the feast at the tables outside the capital cities. Good for leveling cooking." },
	{ "veil", "Feast of Winter Veil", "Winter Veil", "holiday", [[WinterVeil]], "Feast of Winter Veil", SC.Table(VEIL, 12), 0, 432,
		"Greatfather Winter is in Ironforge and Orgrimmar." },
	{ "gifts", "Winter Veil: Presents", "Presents", "holiday", [[Icons\INV_Holiday_Christmas_Present_01]], "", SC.Fixed(12, 25), 0, 192,
		"The presents under the trees in Ironforge and Orgrimmar can be opened." },
	{ "newyear", "New Year's Eve", "New Year's Eve", "holiday", [[Fireworks!]], "", SC.Fixed(12, 31), 0, 24,
		"Fireworks and drinks in the capital cities." },
	{ "elwynn", "Darkmoon Faire: Elwynn", "Darkmoon: Elwynn", "darkmoon", [[DarkmoonFaireElwynn]], "", SC.Darkmoon(0), 0, 168,
		"In Elwynn Forest, near Goldshire. Hand in decks and prize tickets. The stalls go up two days before." },
	{ "mulgore", "Darkmoon Faire: Mulgore", "Darkmoon: Mulgore", "darkmoon", [[DarkmoonFaireMulgore]], "", SC.Darkmoon(1), 0, 168,
		"In Mulgore, at the foot of Thunder Bluff. Hand in decks and prize tickets. The stalls go up two days before." },
	{ "terokkar", "Darkmoon Faire: Terokkar", "Darkmoon: Terokkar", "darkmoon", [[DarkmoonFaireTerokkar]], "", SC.Darkmoon(2), 0, 168,
		"In Terokkar Forest, outside Shattrath. Hand in decks and prize tickets. The stalls go up two days before." },
	{ "av", "Battleground: Alterac Valley", "Alterac Valley", "pvp", [[Calendar\UI-Calendar-Event-PVP]], "Call to Arms: Alterac Valley", SC.Every(2007, 10, 26, 42), 0, 96,
		"More honor than usual in this battleground." },
	{ "wsg", "Battleground: Warsong Gulch", "Warsong Gulch", "pvp", [[Calendar\UI-Calendar-Event-PVP]], "Call to Arms: Warsong Gulch", SC.Every(2007, 11, 2, 42), 0, 96,
		"More honor than usual in this battleground." },
	{ "sota", "Battleground: Strand of the Ancients", "Strand of the A.", "pvp", [[Calendar\UI-Calendar-Event-PVP]], "Call to Arms: Strand of the Ancients", SC.Every(2007, 11, 9, 42), 0, 96,
		"More honor than usual in this battleground." },
	{ "ioc", "Battleground: Isle of Conquest", "Isle of Conquest", "pvp", [[Calendar\UI-Calendar-Event-PVP]], "Call to Arms: Isle of Conquest", SC.Every(2007, 11, 16, 42), 0, 96,
		"More honor than usual in this battleground." },
	{ "ab", "Battleground: Arathi Basin", "Arathi Basin", "pvp", [[Calendar\UI-Calendar-Event-PVP]], "Call to Arms: Arathi Basin", SC.Every(2007, 10, 12, 42), 0, 96,
		"More honor than usual in this battleground." },
	{ "eots", "Battleground: Eye of the Storm", "Eye of the Storm", "pvp", [[Calendar\UI-Calendar-Event-PVP]], "Call to Arms: Eye of the Storm", SC.Every(2007, 10, 19, 42), 0, 96,
		"More honor than usual in this battleground." },
	{ "stv", "Stranglethorn Fishing Contest", "Fishing contest", "fishing", [[FishingExtravaganza!]], "Stranglethorn Fishing Extravaganza", SC.Every(2016, 10, 30, 7), 840, 2,
		"Be the first to bring forty Speckled Tastyfish to Booty Bay." },
	{ "kaluak", "Kalu'ak Fishing Derby", "Kalu'ak Derby", "fishing", [[FishingExtravaganza!]], "Kalu'ak Fishing Derby", SC.Every(2014, 3, 22, 7), 840, 1,
		"Be the first to catch a Blacktip Shark in Northrend and bring it to Dalaran." },
	{ "edge", "Edge of Madness: Gri'lek", "Gri'lek", "other", [[Icons\INV_Misc_Head_Troll_01]], "", SC.Every(2008, 3, 24, 60), 0, 336,
		"The boss at the Edge of Madness in Zul'Gurub (it changes every two weeks)." },
	{ "edge", "Edge of Madness: Hazza'rah", "Hazza'rah", "other", [[Icons\INV_Misc_Head_Troll_01]], "", SC.Every(2008, 4, 7, 60), 0, 336,
		"The boss at the Edge of Madness in Zul'Gurub (it changes every two weeks)." },
	{ "edge", "Edge of Madness: Renataki", "Renataki", "other", [[Icons\INV_Misc_Head_Troll_01]], "", SC.Every(2008, 4, 21, 60), 0, 336,
		"The boss at the Edge of Madness in Zul'Gurub (it changes every two weeks)." },
	{ "edge", "Edge of Madness: Wushoolay", "Wushoolay", "other", [[Icons\INV_Misc_Head_Troll_01]], "", SC.Every(2008, 5, 5, 60), 0, 336,
		"The boss at the Edge of Madness in Zul'Gurub (it changes every two weeks)." },
}
