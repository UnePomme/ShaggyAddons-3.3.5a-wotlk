-- Made by build-journal.py from the server's data (AzerothCore, GNU AGPL v3). Do not edit by hand.
ShaggyJournal.DATA = {}
local D = ShaggyJournal.DATA
-- what raises each reputation, by the name the game shows for it:
--   kills:   { place, reputation for each, the standing it stops at (nil: it does not), "names" }
--   quests:  "number;name;reputation;kind (d daily, w weekly, r again and again);side;level needed;zone;event;items" for each, one a line
--   rewards: { [standing needed] = { items sold } }
D.rep = {
	[" Engineering - Gnome"] = {
		quests = [[
3641;Show Your Work;150;;A;10;Ironforge;;
3643;Show Your Work;150;;;10;Stranglethorn Vale;;]],
	},
	[" Engineering - Goblin"] = {
		quests = [[
3639;Show Your Work;150;;;10;Tanaris;;]],
	},
	[" Leatherworking - Dragonscale"] = {
		quests = [[
5141;Dragonscale Leatherworking;500;;A;40;Azshara;;
5145;Dragonscale Leatherworking;500;;H;40;Badlands;;]],
	},
	[" Leatherworking - Elemental"] = {
		quests = [[
5146;Elemental Leatherworking;500;;H;40;Arathi Highlands;;
5144;Elemental Leatherworking;500;;A;40;Searing Gorge;;]],
	},
	[" Leatherworking - Tribal"] = {
		quests = [[
5143;Tribal Leatherworking;500;;A;40;Feralas;;
5148;Tribal Leatherworking;500;;H;40;Stranglethorn Vale;;]],
	},
	["Alliance"] = {
		quests = [[
8725;Riversong the Elder;75;;;1;Ashenvale;Lunar Festival;
13022;Nurgen the Elder;75;;;1;Azjol-Nerub;Lunar Festival;
8720;Skygleam the Elder;75;;;1;Azshara;Lunar Festival;
8619;Morndeep the Elder;75;;;1;Blackrock Depths;Lunar Festival;
8644;Stonefort the Elder;75;;;1;Blackrock Spire;Lunar Festival;
5102;General Drakkisath's Demise;500;;A;55;Blackrock Spire;;
8647;Bellowrage the Elder;75;;;1;Blasted Lands;Lunar Festival;
13033;Arp the Elder;75;;;1;Borean Tundra;Lunar Festival;
13016;Northal the Elder;75;;;1;Borean Tundra;Lunar Festival;
13029;Pamuya the Elder;75;;;1;Borean Tundra;Lunar Festival;
13012;Sardis the Elder;75;;;1;Borean Tundra;Lunar Festival;
8683;Dawnstrider the Elder;75;;;1;Burning Steppes;Lunar Festival;
8636;Rumblerock the Elder;75;;;1;Burning Steppes;Lunar Festival;
8721;Starweave the Elder;75;;;1;Darkshore;Lunar Festival;
8718;Bladeswift the Elder;75;;;1;Darnassus;Lunar Festival;
4510;Calm Before the Storm;500;;A;50;Darnassus;;
7488;Lethtendris's Web;500;;A;54;Dire Maul;;
13014;Morthie the Elder;75;;;1;Dragonblight;Lunar Festival;
13031;Skywarden the Elder;75;;;1;Dragonblight;Lunar Festival;
13019;Thoim the Elder;75;;;1;Dragonblight;Lunar Festival;
13023;Kilias the Elder;75;;;1;Drak'Tharon Keep;Lunar Festival;
8653;Goldwell the Elder;75;;;1;Dun Morogh;Lunar Festival;
8670;Runetotem the Elder;75;;;1;Durotar;Lunar Festival;
253;Bride of the Embalmer;500;;A;20;Duskwood;;
8650;Snowcrown the Elder;75;;;1;Eastern Plaguelands;Lunar Festival;
8688;Windrun the Elder;75;;;1;Eastern Plaguelands;Lunar Festival;
5246;Fragments of the Past;25;;A;53;Eastern Plaguelands;;
5247;Fragments of the Past;250;;A;53;Eastern Plaguelands;;
5248;Tormented By the Past;25;;A;53;Eastern Plaguelands;;
8649;Stormbrow the Elder;75;;;1;Elwynn Forest;Lunar Festival;
8723;Nightwind the Elder;75;;;1;Felwood;Lunar Festival;
8484;The Brokering of Peace;500;;A;45;Felwood;;
8679;Grimtotem the Elder;75;;;1;Feralas;Lunar Festival;
8685;Mistwalker the Elder;75;;;1;Feralas;Lunar Festival;
4266;A Hero's Welcome;500;;A;40;Feralas;;
13013;Beldak the Elder;75;;;1;Grizzly Hills;Lunar Festival;
13025;Lunaro the Elder;75;;;1;Grizzly Hills;Lunar Festival;
13030;Whurain the Elder;75;;;1;Grizzly Hills;Lunar Festival;
13065;Ohanzee the Elder;75;;;1;Gundrak;Lunar Festival;
13066;Yurauk the Elder;75;;;1;Halls of Stone;Lunar Festival;
1658;Crashing the Wickerman Festival;250;;A;25;Hillsbrad Foothills;Hallow's End;
8373;The Power of Pine;250;;;25;Hillsbrad Foothills;Hallow's End;
8866;Bronzebeard the Elder;75;;;1;Ironforge;Lunar Festival;
8149;Honoring a Hero;500;;;30;Ironforge;Harvest Festival;
8642;Silvervein the Elder;75;;;1;Loch Modan;Lunar Festival;
8635;Splitrock the Elder;75;;;1;Maraudon;Lunar Festival;
8673;Bloodhoof the Elder;75;;;1;Mulgore;Lunar Festival;
8677;Darkhorn the Elder;75;;;1;Orgrimmar;Lunar Festival;
8651;Ironband the Elder;75;;;1;Searing Gorge;Lunar Festival;
13018;Sandrene the Elder;75;;;1;Sholazar Basin;Lunar Festival;
13024;Wanikaya the Elder;75;;;1;Sholazar Basin;Lunar Festival;
8719;Bladesing the Elder;75;;;1;Silithus;Lunar Festival;
8654;Primestone the Elder;75;;;1;Silithus;Lunar Festival;
8645;Obsidian the Elder;75;;;1;Silverpine Forest;Lunar Festival;
1081;Reception from Tyrande;500;;A;17;Stonetalon Mountains;;
8646;Hammershout the Elder;75;;;1;Stormwind City;Lunar Festival;
8311;Hallow's End Treats for Jesper!;250;;;10;Stormwind City;Hallow's End;
1267;The Missing Diplomat;500;;A;28;Stormwind City;;
8716;Starglade the Elder;75;;;1;Stranglethorn Vale;Lunar Festival;
8674;Winterhoof the Elder;75;;;1;Stranglethorn Vale;Lunar Festival;
8727;Farwhisper the Elder;75;;;1;Stratholme;Lunar Festival;
8713;Starsong the Elder;75;;;1;Sunken Temple;Lunar Festival;
1393;Galen's Escape;75;;;30;Swamp of Sorrows;;
8684;Dreamseer the Elder;75;;;1;Tanaris;Lunar Festival;
8671;Ragetotem the Elder;75;;;1;Tanaris;Lunar Festival;
162;Rise of the Silithid;350;;A;39;Tanaris;;
8715;Bladeleaf the Elder;75;;;1;Teldrassil;Lunar Festival;
8686;High Mountain the Elder;75;;;1;The Barrens;Lunar Festival;
8717;Moonwarden the Elder;75;;;1;The Barrens;Lunar Festival;
8680;Windtotem the Elder;75;;;1;The Barrens;Lunar Festival;
8643;Highpeak the Elder;75;;;1;The Hinterlands;Lunar Festival;
13021;Igasho the Elder;75;;;1;The Nexus;Lunar Festival;
13015;Fargal the Elder;75;;;1;The Storm Peaks;Lunar Festival;
13028;Graymane the Elder;75;;;1;The Storm Peaks;Lunar Festival;
13032;Muraco the Elder;75;;;1;The Storm Peaks;Lunar Festival;
13020;Stonebeard the Elder;75;;;1;The Storm Peaks;Lunar Festival;
8724;Morningdew the Elder;75;;;1;Thousand Needles;Lunar Festival;
8682;Skyseer the Elder;75;;;1;Thousand Needles;Lunar Festival;
8678;Wheathoof the Elder;75;;;1;Thunder Bluff;Lunar Festival;
8652;Graveborn the Elder;75;;;1;Tirisfal Glades;Lunar Festival;
8681;Thunderhorn the Elder;75;;;1;Un'Goro Crater;Lunar Festival;
8648;Darkcore the Elder;75;;;1;Undercity;Lunar Festival;
13017;Jarten the Elder;75;;;1;Utgarde Keep;Lunar Festival;
13067;Chogan'gada the Elder;75;;;1;Utgarde Pinnacle;Lunar Festival;
8722;Meadowrun the Elder;75;;;1;Western Plaguelands;Lunar Festival;
8714;Moonstrike the Elder;75;;;1;Western Plaguelands;Lunar Festival;
211;Alas, Andorhal;350;;A;50;Western Plaguelands;;
5237;Mission Accomplished!;500;;A;50;Western Plaguelands;;
8675;Skychaser the Elder;75;;;1;Westfall;Lunar Festival;
13026;Bluewolf the Elder;75;;;1;Wintergrasp;Lunar Festival;
8726;Brightspear the Elder;75;;;1;Winterspring;Lunar Festival;
8672;Stonespire the Elder;75;;;1;Winterspring;Lunar Festival;
4902;Wildkin of Elune;250;;A;52;Winterspring;;
5252;Remorseful Highborne;25;;A;53;Winterspring;;
5253;The Crystal of Zin-Malor;250;;A;53;Winterspring;;
5245;Troubled Spirits of Kel'Theril;25;;A;53;Winterspring;;
13027;Tauros the Elder;75;;;1;Zul'Drak;Lunar Festival;
8676;Wildmane the Elder;75;;;1;Zul'Farrak;Lunar Festival;]],
	},
	["Alliance Vanguard"] = {
		kills = {
			{ "The Oculus (Heroic)", 275, nil, "Drakos the Interrogator, Ley-Guardian Eregos, Mage-Lord Urom, Varos Cloudstrider" },
			{ "The Violet Hold (Heroic)", 275, nil, "Erekem, Ichoron, Lavanthor, Moragg, Xevozz, Zuramat the Obliterator" },
			{ "Ahn'kahet", 250, nil, "Amanitar" },
			{ "Ahn'kahet (Heroic)", 250, nil, "Amanitar, Elder Nadox, Herald Volazj, Jedoga Shadowseeker, Prince Taldaram" },
			{ "Azjol-Nerub (Heroic)", 250, nil, "Anub'arak, Hadronox, Krik'thir the Gatewatcher" },
			{ "Drak'Tharon Keep (Heroic)", 250, nil, "King Dred, Novos the Summoner, The Prophet Tharon'ja, Trollgore" },
			{ "Gundrak", 250, nil, "Drakkari Colossus" },
			{ "Gundrak (Heroic)", 250, nil, "Drakkari Colossus, Gal'darah, Moorabi, Slad'ran" },
			{ "Halls of Lightning (Heroic)", 250, nil, "General Bjarngrim, Ionar, Loken, Volkhan" },
			{ "Halls of Reflection", 250, nil, "The Lich King, Falric, Marwyn" },
			{ "Halls of Reflection (Heroic)", 250, nil, "Falric, Marwyn" },
			{ "Halls of Stone (Heroic)", 250, nil, "Krystallus, Maiden of Grief, Sjonnir The Ironshaper" },
			{ "Pit of Saron", 250, nil, "Forgemaster Garfrost, Ick" },
			{ "Pit of Saron (Heroic)", 250, nil, "Forgemaster Garfrost, Ick" },
			{ "The Forge of Souls", 250, nil, "Bronjahm, Devourer of Souls" },
			{ "The Forge of Souls (Heroic)", 250, nil, "Bronjahm, Devourer of Souls" },
			{ "The Nexus (Heroic)", 250, nil, "Anomalus, Grand Magus Telestra, Keristrasza, Ormorok the Tree-Shaper" },
			{ "Utgarde Keep (Heroic)", 250, nil, "Dalronn the Controller, Ingvar the Plunderer, Prince Keleseth, Skarvald the Constructor" },
			{ "Utgarde Pinnacle (Heroic)", 250, nil, "Gortok Palehoof, King Ymiron, Skadi the Ruthless" },
			{ "Halls of Lightning", 50, nil, "General Bjarngrim, Ionar, Loken, Volkhan" },
			{ "The Oculus", 50, nil, "Drakos the Interrogator, Ley-Guardian Eregos, Mage-Lord Urom, Varos Cloudstrider" },
			{ "Utgarde Pinnacle", 50, nil, "Gortok Palehoof, King Ymiron, Skadi the Ruthless" },
			{ "Ahn'kahet (Heroic)", 30, nil, "Ahn'kahar Watcher, Bonegrinder, Forgotten One, Savage Cave Beast" },
			{ "Azjol-Nerub (Heroic)", 30, nil, "Anub'ar Prime Guard, Watcher Gashra, Watcher Narjil, Watcher Silthik" },
			{ "Drak'Tharon Keep (Heroic)", 30, nil, "Wretched Belcher" },
			{ "Halls of Lightning (Heroic)", 30, nil, "Stormforged Construct, Stormforged Giant, Stormforged Mender" },
			{ "The Culling of Stratholme (Heroic)", 30, nil, "Bile Golem, Patchwork Construct" },
			{ "The Nexus (Heroic)", 30, nil, "Azure Warder, Crystalline Protector" },
			{ "Utgarde Keep (Heroic)", 30, nil, "Enslaved Proto-Drake" },
			{ "Utgarde Pinnacle (Heroic)", 30, nil, "Scourge Hulk" },
			{ "The Oculus (Heroic)", 18, nil, "Azure Inquisitor, Azure Spellbinder, Centrifuge Construct, Ring-Lord Conjurer, Ring-Lord Sorceress" },
			{ "The Violet Hold (Heroic)", 18, nil, "Erekem Guard" },
			{ "Ahn'kahet (Heroic)", 15, nil, "Ahn'kahar Slasher, Ahn'kahar Spell Flinger, Ahn'kahar Web Winder, Bound Air Elemental, Bound Fire Elemental, Bound Water Elemental, Deep Crawler, Eye of Taldaram and 5 more" },
			{ "Azjol-Nerub (Heroic)", 15, nil, "Anub'ar Shadowcaster, Anub'ar Skirmisher, Anub'ar Warrior, Anub'ar Webspinner" },
			{ "Drak'Tharon Keep (Heroic)", 15, nil, "Darkweb Recluse, Drakkari Commander, Drakkari Guardian, Drakkari Gutripper, Drakkari Scytheclaw, Drakkari Shaman, Flesheating Ghoul, Ghoul Tormentor and 7 more" },
			{ "Gundrak (Heroic)", 15, nil, "Drakkari Earthshaker, Drakkari Fire Weaver, Drakkari God Hunter, Drakkari Golem, Drakkari Lancer, Drakkari Medicine Man, Drakkari Rhino, Living Mojo and 2 more" },
			{ "Halls of Lightning (Heroic)", 15, nil, "Blistering Steamrager, Hardened Steel Berserker, Hardened Steel Reaver, Hardened Steel Skycaller, Stormforged Runeshaper, Stormforged Sentinel, Stormforged Tactician, Stormfury Revenant and 5 more" },
			{ "Halls of Reflection", 15, nil, "Ghostly Priest, Shadowy Mercenary, Spectral Footman, Spiritual Reflection, Tortured Rifleman" },
			{ "Halls of Reflection (Heroic)", 15, nil, "Ghostly Priest, Shadowy Mercenary, Spectral Footman, Tortured Rifleman" },
			{ "Halls of Stone (Heroic)", 15, nil, "Dark Rune Controller, Dark Rune Elementalist, Dark Rune Giant, Dark Rune Scholar, Dark Rune Shaper, Dark Rune Theurgist, Dark Rune Worker, Lightning Construct and 2 more" },
			{ "Pit of Saron", 15, nil, "Deathwhisper Necrolyte, Deathwhisper Shadowcaster, Deathwhisper Torturer, Disturbed Glacial Revenant, Fallen Warrior, Hungering Ghoul, Iceborn Proto-Drake, Plagueborn Horror and 7 more" },
			{ "Pit of Saron (Heroic)", 15, nil, "Deathwhisper Necrolyte, Deathwhisper Shadowcaster, Deathwhisper Torturer, Fallen Warrior, Hungering Ghoul, Iceborn Proto-Drake, Plagueborn Horror, Stonespine Gargoyle and 5 more" },
			{ "The Culling of Stratholme (Heroic)", 15, nil, "Crypt Fiend, Devouring Ghoul, Enraging Ghoul" },
			{ "The Forge of Souls", 15, nil, "Soul Horror, Soulguard Adept, Soulguard Bonecaster, Soulguard Reaper, Soulguard Watchman, Spectral Warden, Spiteful Apparition" },
			{ "The Forge of Souls (Heroic)", 15, nil, "Soul Horror, Soulguard Adept, Soulguard Bonecaster, Soulguard Reaper, Soulguard Watchman, Spectral Warden, Spiteful Apparition" },
			{ "The Nexus (Heroic)", 15, nil, "Azure Enforcer, Azure Magus, Azure Scale-Binder, Azure Skyrazor, Crazed Mana-Surge, Crystalline Keeper, Crystalline Tender, Mage Hunter Ascendant and 3 more" },
			{ "Utgarde Keep (Heroic)", 15, nil, "Dragonflayer Bonecrusher, Dragonflayer Forge Master, Dragonflayer Heartsplitter, Dragonflayer Ironhelm, Dragonflayer Metalworker, Dragonflayer Overseer, Dragonflayer Runecaster, Dragonflayer Spiritualist and 4 more" },
			{ "Utgarde Pinnacle (Heroic)", 15, nil, "Bloodthirsty Tundra Wolf, Dragonflayer Deathseeker, Dragonflayer Fanatic, Dragonflayer Seer, Ferocious Rhino, Frenzied Worgen, Massive Jormungar, Ravenous Furbolg and 5 more" },
			{ "Halls of Lightning", 10, nil, "Stormforged Construct, Stormforged Giant, Stormforged Mender" },
			{ "The Culling of Stratholme", 10, nil, "Bile Golem, Patchwork Construct" },
			{ "Utgarde Pinnacle", 10, nil, "Scourge Hulk" },
			{ "Halls of Lightning", 5, nil, "Blistering Steamrager, Hardened Steel Berserker, Hardened Steel Reaver, Hardened Steel Skycaller, Stormforged Runeshaper, Stormforged Sentinel, Stormforged Tactician, Stormfury Revenant and 5 more" },
			{ "The Culling of Stratholme", 5, nil, "Crypt Fiend, Devouring Ghoul, Enraging Ghoul" },
			{ "The Oculus", 5, nil, "Azure Inquisitor, Azure Spellbinder, Centrifuge Construct, Ring-Lord Conjurer, Ring-Lord Sorceress" },
			{ "Utgarde Pinnacle", 5, nil, "Bloodthirsty Tundra Wolf, Dragonflayer Deathseeker, Dragonflayer Fanatic, Dragonflayer Seer, Ferocious Rhino, Frenzied Worgen, Massive Jormungar, Ravenous Furbolg and 5 more" },
			{ "Ahn'kahet (Heroic)", 2, nil, "Ahn'kahar Swarmer, Plundering Geist" },
			{ "Azjol-Nerub", 2, nil, "Skittering Swarmer" },
			{ "Azjol-Nerub (Heroic)", 2, nil, "Anub'ar Brood Keeper" },
			{ "Drak'Tharon Keep (Heroic)", 2, nil, "Drakkari Bat" },
			{ "Gundrak (Heroic)", 2, nil, "Drakkari Frenzy, Drakkari Inciter" },
			{ "Halls of Lightning (Heroic)", 2, nil, "Cyclone, Slag" },
			{ "Halls of Stone (Heroic)", 2, nil, "Crystalline Shardling" },
			{ "The Culling of Stratholme (Heroic)", 2, nil, "Acolyte, Risen Zombie" },
			{ "The Nexus (Heroic)", 2, nil, "Crazed Mana-Wraith, Crystalline Frayer" },
			{ "Utgarde Keep (Heroic)", 2, nil, "Frenzied Geist, Savage Worg, Tunneling Ghoul" },
			{ "Utgarde Pinnacle (Heroic)", 2, nil, "Dragonflayer Spectator, Mindless Servant" },
			{ "Halls of Lightning", 1, nil, "Cyclone, Slag" },
			{ "The Culling of Stratholme", 1, nil, "Acolyte, Risen Zombie" },
			{ "The Oculus", 1, nil, "Azure Ring Guardian, Azure Ley-Whelp" },
			{ "The Oculus (Heroic)", 1, nil, "Azure Ring Guardian, Azure Ley-Whelp" },
		},
		quests = [[
13036;Honor Above All Else;10;;;77;Icecrown;;]],
		rewards = { [7] = { 38464, 38455, 38463, 38459, 38457, 38453, 38465 }, [8] = { 50372, 44503, 44937 } },
	},
	["Argent Crusade"] = {
		quests = [[
12291;The Forgotten Tale;250;;A;71;Dragonblight;;
12290;The Murkweed Elixir;250;;A;71;Dragonblight;;
12301;The Truth Shall Set Us Free;500;;A;71;Dragonblight;;
12542;The Call Of The Crusade;25;;;74;Dragonblight;;
12545;The Cleansing Of Jintha'kalar;250;;;74;Dragonblight;;
11289;Guided by Honor;75;;A;68;Howling Fjord;;
24442;Battle Plans Of The Kvaldir;250;;;77;Hrothgar's Landing;;
13702;A Champion Rises;350;;A;77;Icecrown;;
13732;A Champion Rises;350;;A;77;Icecrown;;
13733;A Champion Rises;350;;A;77;Icecrown;;
13734;A Champion Rises;350;;A;77;Icecrown;;
13735;A Champion Rises;350;;A;77;Icecrown;;
13736;A Champion Rises;350;;H;77;Icecrown;;
13737;A Champion Rises;350;;H;77;Icecrown;;
13738;A Champion Rises;350;;H;77;Icecrown;;
13739;A Champion Rises;350;;H;77;Icecrown;;
13740;A Champion Rises;350;;H;77;Icecrown;;
13070;A Cold Front Approaches;10;;;77;Icecrown;;
13072;A Hero Remains;250;;;77;Icecrown;;
13068;A Tale of Valor;10;;;77;Icecrown;;
13790;Among the Champions;250;d;A;77;Icecrown;;
13811;Among the Champions;250;d;H;77;Icecrown;;
13861;Battle Before The Citadel;250;d;A;77;Icecrown;;
13862;Battle Before The Citadel;250;d;H;77;Icecrown;;
13211;By Fire Be Purged;250;;;77;Icecrown;;
13846;Contributin' To The Cause;100;d;;77;Icecrown;;
13040;Curing The Incurable;250;;;77;Icecrown;;
13039;Defending The Vanguard;250;;;77;Icecrown;;
13794;Eadric the Pure;10;;;77;Icecrown;;
13080;Hope Yet Remains;10;;;77;Icecrown;;
13221;I'm Not Dead Yet!;250;;A;77;Icecrown;;
13138;I'm Smelting... Smelting!;250;;;77;Icecrown;;
13139;Into The Frozen Heart Of Northrend;250;;;77;Icecrown;;
13045;Into The Wild Green Yonder;350;;;77;Icecrown;;
13135;It Could Kill Us All;250;;;77;Icecrown;;
13136;Jagged Shards;250;;;77;Icecrown;;
13226;Judgment Day Comes!;25;;A;77;Icecrown;;
13227;Judgment Day Comes!;25;;H;77;Icecrown;;
13083;Light Within the Darkness;500;;;77;Icecrown;;
13104;Once More Unto The Breach, Hero;10;;;77;Icecrown;;
13105;Once More Unto The Breach, Hero;10;;;77;Icecrown;;
13008;Scourge Tactics;250;;;77;Icecrown;;
13300;Slaves to Saronite;250;d;A;77;Icecrown;;
13302;Slaves to Saronite;250;d;H;77;Icecrown;;
13789;Taking Battle To The Enemy;250;d;A;77;Icecrown;;
13810;Taking Battle To The Enemy;250;d;H;77;Icecrown;;
13125;The Air Stands Still;500;;;77;Icecrown;;
13141;The Battle For Crusaders' Pinnacle;250;;;77;Icecrown;;
13634;The Black Knight of Silverpine?;250;;H;77;Icecrown;;
13633;The Black Knight of Westfall?;250;;A;77;Icecrown;;
14016;The Black Knight's Curse;250;;;77;Icecrown;;
13664;The Black Knight's Fall;350;;;77;Icecrown;;
14017;The Black Knight's Fate;250;;;77;Icecrown;;
13663;The Black Knight's Orders;250;;;77;Icecrown;;
13082;The Boon of A'dal;250;;;77;Icecrown;;
13079;The Boon of Alexstrasza;250;;;77;Icecrown;;
13075;The Boon of Remulos;250;;;77;Icecrown;;
13157;The Crusaders' Pinnacle;500;;;77;Icecrown;;
13073;The Keeper's Favor;150;;;77;Icecrown;;
13086;The Last Line Of Defense;500;;;77;Icecrown;;
13118;The Purging Of Scourgeholme;250;;;77;Icecrown;;
13110;The Restless Dead;250;;;77;Icecrown;;
13140;The Runesmiths of Malykriss;250;;;77;Icecrown;;
13122;The Scourgestone;250;;;77;Icecrown;;
13641;The Seer's Crystal;250;;;77;Icecrown;;
13130;The Stone That Started A Revolution;250;;;77;Icecrown;;
13643;The Stories Dead Men Tell;250;;;77;Icecrown;;
13077;The Touch of an Aspect;150;;;77;Icecrown;;
13081;The Will of the Naaru;150;;;77;Icecrown;;
13682;Threat From Above;250;d;A;77;Icecrown;;
13809;Threat From Above;250;d;H;77;Icecrown;;
13076;Time Yet Remains;10;;;77;Icecrown;;
13364;Tirion's Gambit;500;;H;77;Icecrown;;
13403;Tirion's Gambit;500;;A;77;Icecrown;;
12555;A Tangled Skein;250;;;74;Zul'Drak;;
12504;Argent Crusade, We Are Leaving!;250;;;74;Zul'Drak;;
12610;Clipping Their Wings;250;;;74;Zul'Drak;;
12606;Cocooned!;250;;;74;Zul'Drak;;
12604;Congratulations!;500;d;;74;Zul'Drak;;
12583;Crashed Sprayer;250;;;74;Zul'Drak;;
12599;Creature Comforts;75;;;74;Zul'Drak;;
12894;Crusader Forward Camp;25;;;74;Zul'Drak;;
12552;Death to the Necromagi;250;;;74;Zul'Drak;;
12503;Defend the Stand;250;;;74;Zul'Drak;;
12527;Gluttonous Lurkers;250;;;74;Zul'Drak;;
12914;Gymer's Salvation;250;;;74;Zul'Drak;;
12902;In Search Of Answers;150;;;74;Zul'Drak;;
12512;Leave No One Behind;250;;;74;Zul'Drak;;
12904;Light Won't Grant Me Vengeance;350;;;74;Zul'Drak;;
12901;Making Something Out Of Nothing;250;;;74;Zul'Drak;;
12554;Malas the Corrupter;350;;;74;Zul'Drak;;
12508;Mopping Up;250;;;74;Zul'Drak;;
12505;New Orders for Sergeant Stackhammer;10;;;74;Zul'Drak;;
12883;Orders From Drakuru;250;;;74;Zul'Drak;;
12916;Our Only Hope;75;;;74;Zul'Drak;;
12596;Pa'Troll;250;;;74;Zul'Drak;;
12740;Parachutes for the Argent Crusade;250;;;74;Zul'Drak;;
12584;Pure Evil;250;;;74;Zul'Drak;;
12553;Skimmer Spinnerets;250;;;74;Zul'Drak;;
12597;Something for the Pain;75;;;74;Zul'Drak;;
12609;Stocking the Shelves;250;;;74;Zul'Drak;;
12903;That's What Friends Are For...;250;;;74;Zul'Drak;;
12562;The Drakkari Do Not Need Water Elementals!;250;;;74;Zul'Drak;;
12919;The Storm King's Vengeance;500;;;74;Zul'Drak;;
12859;This Just In: Fire Still Hot!;250;;;74;Zul'Drak;;
12598;Throwing Down;75;;;74;Zul'Drak;;
12501;Troll Patrol;350;d;;74;Zul'Drak;;
12563;Troll Patrol;350;d;;74;Zul'Drak;;
12587;Troll Patrol;350;d;;74;Zul'Drak;;
12857;Wanted: Ragemane's Flipper;350;;;74;Zul'Drak;;]],
		rewards = { [5] = { 43154 }, [6] = { 44139, 44216, 44240, 44239 }, [7] = { 50369, 44244, 44248, 41726, 44247, 44214, 44245 }, [8] = { 44297, 44296, 44295, 44283, 42187 } },
	},
	["Argent Dawn"] = {
		kills = {
			{ "Scholomance", 100, nil, "Ras Frostwhisper" },
			{ "Stratholme", 100, nil, "Baron Rivendare" },
			{ "Scholomance", 50, nil, "Darkmaster Gandling, Doctor Theolen Krastinov, Instructor Malicia, Jandice Barov, Lady Illucia Barov, Lord Alexei Barov, Lorekeeper Polkelt, Marduk Blackpool and 3 more" },
			{ "Stratholme", 50, nil, "Hearthsinger Forresten, Skul, Stonespine, Baroness Anastari, Magistrate Barthilas, Maleki the Pallid, Nerub'enkan, The Unforgiven and 1 more" },
			{ "Western Plaguelands", 50, 6, "Araj the Summoner" },
			{ "Eastern Plaguelands", 30, 5, "Gish the Unmoving, Hed'mush the Rotting, Lord Darkscythe" },
			{ "Eastern Plaguelands", 30, nil, "Nerubian Overseer" },
			{ "Western Plaguelands", 30, 5, "Foulmane" },
			{ "Eastern Plaguelands", 10, 4, "Cannibal Ghoul, Crypt Horror, Crypt Stalker, Crypt Walker, Cursed Mage, Dark Caster, Death Singer, Diseased Flayer and 15 more" },
			{ "Eastern Plaguelands", 10, 5, "Deathspeaker Selendre, Dark Adept, Dark Summoner, Death Cultist, Gibbering Ghoul, Necromancer, Shadowmage, Vile Tutor" },
			{ "Eastern Plaguelands", 10, 6, "Crypt Slayer, Slaughterhouse Protector, Stitched Golem, Stitched Horror, Ziggurat Protector" },
			{ "Scholomance", 10, 6, "Blood Steward of Kirtonos, Diseased Ghoul, Necrofiend, Risen Bonewarder, Risen Construct, Risen Guard, Risen Protector, Risen Warrior and 14 more" },
			{ "Stratholme", 10, 6, "Bile Spewer, Crypt Beast, Crypt Crawler, Fleshflayer Ghoul, Ghostly Citizen, Ghoul Ravener, Mangled Cadaver, Patchwork Horror and 15 more" },
			{ "Western Plaguelands", 10, 4, "Blighted Zombie, Fetid Zombie, Freezing Ghoul, Haunting Vision, Hungering Wraith, Jabbering Ghoul, Rotting Cadaver, Rotting Ghoul and 9 more" },
			{ "Western Plaguelands", 10, 6, "Skeletal Warlord, Spectral Attendant, Wailing Death" },
			{ "Western Plaguelands", 10, 5, "Flesh Golem" },
		},
		quests = [[
9247;The Keeper's Call;10;;;1;;;
9250;Frame of Atiesh;500;;;60;;;
1200;Blackfathom Villainy;500;;A;18;Blackfathom Deeps;;
6561;Blackfathom Villainy;500;;H;18;Blackfathom Deeps;;
1198;In Search of Thaelrid;500;;A;18;Blackfathom Deeps;;
1199;Twilight Falls;500;;A;20;Blackfathom Deeps;;
5522;Leonid Barthalomew;150;;;57;Burning Steppes;;
6027;Book of the Ancients;350;;;30;Desolace;;
5741;Sceptre of Light;250;;;30;Desolace;;
5503;Argent Dawn Commission;10;;;50;Eastern Plaguelands;;
5210;Brother Carlin;75;;;50;Eastern Plaguelands;;
5508;Corruptor's Scourgestones;25;r;;50;Eastern Plaguelands;;12843x1
5942;Hidden Treasures;500;;;50;Eastern Plaguelands;;
5509;Invader's Scourgestones;25;r;;50;Eastern Plaguelands;;12841x10
5206;Marauders of Darrowshire;250;;;50;Eastern Plaguelands;;
5510;Minion's Scourgestones;25;r;;50;Eastern Plaguelands;;12840x20
9085;Shadows of Doom;75;;;50;Eastern Plaguelands;;
9153;Under the Shadow;75;;;50;Eastern Plaguelands;;
5181;Villains of Darrowshire;250;;;50;Eastern Plaguelands;;
6021;Zaeldarr the Outcast;150;;;50;Eastern Plaguelands;;
9131;Binding the Dreadnaught;500;;;55;Eastern Plaguelands;;
9127;Bone Fragments;10;r;;55;Eastern Plaguelands;;22526x30
9126;Bonescythe Digs;500;;;55;Eastern Plaguelands;;
5517;Chromatic Mantle of the Dawn;350;;;55;Eastern Plaguelands;;
9129;Core of Elements;10;r;;55;Eastern Plaguelands;;22527x30
9142;Craftsman's Writ;10;r;;55;Eastern Plaguelands;;12844x1
9188;Craftsman's Writ - Brightcloth Pants;75;r;;55;Eastern Plaguelands;;22609x1,14104x6
9178;Craftsman's Writ - Dense Weightstone;75;r;;55;Eastern Plaguelands;;22600x1,12643x120
9197;Craftsman's Writ - Gnomish Battle Chicken;75;r;;55;Eastern Plaguelands;;22615x1,10725x4
9195;Craftsman's Writ - Goblin Sapper Charge;75;r;;55;Eastern Plaguelands;;22613x1,10646x20
9201;Craftsman's Writ - Greater Arcane Protection Potion;75;r;;55;Eastern Plaguelands;;22620x1,13461x15
9182;Craftsman's Writ - Huge Thorium Battleaxe;75;r;;55;Eastern Plaguelands;;22603x1,12775x3
9179;Craftsman's Writ - Imperial Plate Chest;75;r;;55;Eastern Plaguelands;;22601x1,12422x3
9206;Craftsman's Writ - Lightning Eel;75;r;;55;Eastern Plaguelands;;22624x1,13757x30
9202;Craftsman's Writ - Major Healing Potion;75;r;;55;Eastern Plaguelands;;22618x1,13446x20
9200;Craftsman's Writ - Major Mana Potion;75;r;;55;Eastern Plaguelands;;22617x1,13444x10
9205;Craftsman's Writ - Plated Armorfish;75;r;;55;Eastern Plaguelands;;22623x1,13890x30
9203;Craftsman's Writ - Potion of Petrification;75;r;;55;Eastern Plaguelands;;22621x1,13506x1
9183;Craftsman's Writ - Radiant Circlet;75;r;;55;Eastern Plaguelands;;22604x1,12417x3
9185;Craftsman's Writ - Rugged Armor Kit;75;r;;55;Eastern Plaguelands;;22606x1,15564x25
9191;Craftsman's Writ - Runecloth Bag;75;r;;55;Eastern Plaguelands;;22611x1,14046x8
9190;Craftsman's Writ - Runecloth Boots;75;r;;55;Eastern Plaguelands;;22610x1,13864x8
9194;Craftsman's Writ - Runecloth Robe;75;r;;55;Eastern Plaguelands;;22612x1,13858x8
9187;Craftsman's Writ - Runic Leather Pants;75;r;;55;Eastern Plaguelands;;22608x1,15095x4
9204;Craftsman's Writ - Stonescale Eel;75;r;;55;Eastern Plaguelands;;22622x1,13422x40
9196;Craftsman's Writ - Thorium Grenade;75;r;;55;Eastern Plaguelands;;22614x1,15993x20
9198;Craftsman's Writ - Thorium Tube;75;r;;55;Eastern Plaguelands;;22616x1,16000x14
9181;Craftsman's Writ - Volcanic Hammer;75;r;;55;Eastern Plaguelands;;22602x1,12792x3
9186;Craftsman's Writ - Wicked Leather Belt;75;r;;55;Eastern Plaguelands;;22607x1,15088x9
9184;Craftsman's Writ - Wicked Leather Headband;75;r;;55;Eastern Plaguelands;;22605x1,15086x10
9125;Crypt Fiend Parts;10;r;;55;Eastern Plaguelands;;22525x30
9124;Cryptstalker Armor Doesn't Make Itself...;500;;;55;Eastern Plaguelands;;
9132;Dark Iron Scraps;10;r;;55;Eastern Plaguelands;;22528x30
9228;Epic Armaments of Battle - Exalted Amongst the Dawn;250;r;;55;Eastern Plaguelands;;22523x27,22524x27
9222;Epic Armaments of Battle - Friend of the Dawn;250;r;;55;Eastern Plaguelands;;22523x110,22524x110
9224;Epic Armaments of Battle - Honored Amongst the Dawn;250;r;;55;Eastern Plaguelands;;22523x75,22524x75
9225;Epic Armaments of Battle - Revered Amongst the Dawn;250;r;;55;Eastern Plaguelands;;22523x45,22524x45
5264;Lord Maxwell Tyrosus;250;;;55;Eastern Plaguelands;;
5513;Mantles of the Dawn;250;;;55;Eastern Plaguelands;;
9136;Savage Flora;500;;;55;Eastern Plaguelands;;
9137;Savage Fronds;10;r;;55;Eastern Plaguelands;;22529x30
9227;Superior Armaments of Battle - Exalted Amongst the Dawn;250;r;;55;Eastern Plaguelands;;22523x6,22524x6
9221;Superior Armaments of Battle - Friend of the Dawn;250;r;;55;Eastern Plaguelands;;22523x30,22524x30
9223;Superior Armaments of Battle - Honored Amongst the Dawn;250;r;;55;Eastern Plaguelands;;22523x20,22524x20
9226;Superior Armaments of Battle - Revered Amongst the Dawn;250;r;;55;Eastern Plaguelands;;22523x7,22524x7
5265;The Argent Hold;500;;;55;Eastern Plaguelands;;
9128;The Elemental Equation;500;;;55;Eastern Plaguelands;;
9141;They Call Me "The Rooster";500;;;55;Eastern Plaguelands;;
5464;Menethil's Gift;350;;;57;Eastern Plaguelands;;
9121;The Dread Citadel - Naxxramas;500;;;60;Eastern Plaguelands;;
9122;The Dread Citadel - Naxxramas;500;;;60;Eastern Plaguelands;;
9123;The Dread Citadel - Naxxramas;500;;;60;Eastern Plaguelands;;
9211;The Ice Guard;250;r;;60;Eastern Plaguelands;;22524x10
9213;The Shadow Guard;250;r;;60;Eastern Plaguelands;;22524x10
9033;Echoes of War;500;;;60;Naxxramas;;
9045;Redemption Headpiece;500;;;60;Naxxramas;;
9120;The Fall of Kel'Thuzad;1000;;;60;Naxxramas;;
5582;Healthy Dragon Scale;75;r;;55;Scholomance;;13920x1
5529;Plagued Hatchlings;500;;;55;Scholomance;;
5531;Betina Bigglezink;25;;;57;Scholomance;;
4771;Dawn's Gambit;500;;;57;Scholomance;;
5263;Above and Beyond;1000;;;55;Stratholme;;
5243;Houses of the Holy;500;;;55;Stratholme;;
5213;The Active Agent;500;;;55;Stratholme;;
5251;The Archivist;500;;;55;Stratholme;;
5212;The Flesh Does Not Lie;500;;;55;Stratholme;;
5262;The Truth Comes Crashing Down;500;;;55;Stratholme;;
8945;Dead Man's Plea;1000;;;58;Stratholme;;
9257;Atiesh, Greatstaff of the Guardian;500;;;60;Tanaris;;
9269;Atiesh, Greatstaff of the Guardian;500;;;60;Tanaris;;
9270;Atiesh, Greatstaff of the Guardian;500;;;60;Tanaris;;
9271;Atiesh, Greatstaff of the Guardian;500;;;60;Tanaris;;
9251;Atiesh, the Befouled Greatstaff;500;;;60;Tanaris;;
105;Alas, Andorhal;350;;H;50;Western Plaguelands;;
211;Alas, Andorhal;350;;A;50;Western Plaguelands;;
5401;Argent Dawn Commission;10;;A;50;Western Plaguelands;;
5405;Argent Dawn Commission;10;;H;50;Western Plaguelands;;
5404;Corruptor's Scourgestones;25;r;A;50;Western Plaguelands;;12843x1
5406;Corruptor's Scourgestones;50;r;H;50;Western Plaguelands;;12843x1
5221;Dalson's Tears Cauldron;25;r;;50;Western Plaguelands;;13320x1,13356x5,14047x4
8414;Dispelling Evil;250;;A;50;Western Plaguelands;;
5218;Felstone Field Cauldron;25;r;;50;Western Plaguelands;;13320x1,13357x6,14047x4
8418;Forging the Mightstone;500;;A;50;Western Plaguelands;;
5227;Gahrron's Withering Cauldron;25;r;;50;Western Plaguelands;;13320x1,13354x4,14047x4
8416;Inert Scourgestones;75;;A;50;Western Plaguelands;;
5403;Invader's Scourgestones;50;r;H;50;Western Plaguelands;;12841x10
5407;Invader's Scourgestones;25;r;A;50;Western Plaguelands;;12841x10
5402;Minion's Scourgestones;50;r;H;50;Western Plaguelands;;12840x20
5408;Minion's Scourgestones;25;r;A;50;Western Plaguelands;;12840x20
5237;Mission Accomplished!;500;;A;50;Western Plaguelands;;
5238;Mission Accomplished!;500;;H;50;Western Plaguelands;;
5217;Return to Chillwind Camp;75;;A;50;Western Plaguelands;;
5220;Return to Chillwind Camp;75;;A;50;Western Plaguelands;;
5223;Return to Chillwind Camp;75;;A;50;Western Plaguelands;;
5226;Return to Chillwind Camp;75;;A;50;Western Plaguelands;;
5230;Return to the Bulwark;75;;H;50;Western Plaguelands;;
5232;Return to the Bulwark;75;;H;50;Western Plaguelands;;
5234;Return to the Bulwark;75;;H;50;Western Plaguelands;;
5236;Return to the Bulwark;75;;H;50;Western Plaguelands;;
5219;Target: Dalson's Tears;250;;A;50;Western Plaguelands;;
5231;Target: Dalson's Tears;250;;H;50;Western Plaguelands;;
5216;Target: Felstone Field;250;;A;50;Western Plaguelands;;
5229;Target: Felstone Field;500;;H;50;Western Plaguelands;;
5225;Target: Gahrron's Withering;250;;A;50;Western Plaguelands;;
5235;Target: Gahrron's Withering;250;;H;50;Western Plaguelands;;
5222;Target: Writhing Haunt;250;;A;50;Western Plaguelands;;
5233;Target: Writhing Haunt;250;;H;50;Western Plaguelands;;
5224;Writhing Haunt Cauldron;25;r;;50;Western Plaguelands;;13320x1,13356x5,14047x4
5521;Chromatic Mantle of the Dawn;350;;;55;Western Plaguelands;;
5524;Chromatic Mantle of the Dawn;350;;;55;Western Plaguelands;;
5504;Mantles of the Dawn;250;;;55;Western Plaguelands;;
5507;Mantles of the Dawn;250;;;55;Western Plaguelands;;
6030;Duke Nicholas Zverenhoff;75;;;50;Winterspring;;
6028;The Everlook Report;75;;A;50;Winterspring;;
6029;The Everlook Report;75;;H;50;Winterspring;;]],
		rewards = { [5] = { 13724 }, [6] = { 13482, 19446, 19442, 22014, 19216, 19328, 19203 }, [7] = { 13810, 13813, 19447, 19217, 19329, 19205 } },
	},
	["Ashtongue Deathsworn"] = {
		kills = {
			{ "Black Temple", 250, nil, "Gurtogg Bloodboil, High Warlord Naj'entus, Mother Shahraz, Shade of Akama, Supremus, Teron Gorefiend" },
			{ "Black Temple", 15, nil, "Aqueous Lord, Aqueous Surger, Ashtongue Battlelord, Ashtongue Feral Spirit, Ashtongue Mystic, Ashtongue Primalist, Ashtongue Stalker, Ashtongue Stormcaller and 43 more" },
			{ "Black Temple", 3, nil, "Aqueous Spawn, Bonechewer Worker, Charming Courtesan, Shadowmoon Grunt, Shadowmoon Soldier, Storm Fury, Temple Concubine, Shadowmoon War Hound" },
		},
		quests = [[
10947;An Artifact From the Past;500;;;70;Hyjal Summit;;
10706;A Mysterious Portent;150;;;68;Shadowmoon Valley;;
10628;Akama;25;;;68;Shadowmoon Valley;;
10708;Akama's Promise;1000;;;68;Shadowmoon Valley;;
10622;Proof of Allegiance;250;;;68;Shadowmoon Valley;;
10707;The Ata'mal Terrace;250;;;68;Shadowmoon Valley;;
10949;Entry Into the Black Temple;150;;;70;Shadowmoon Valley;;
10957;Redemption of the Ashtongue;500;;;70;Shadowmoon Valley;;
10958;Seek Out the Ashtongue;350;;;70;Shadowmoon Valley;;
10959;The Fall of the Betrayer;500;;;70;Shadowmoon Valley;;
10944;The Secret Compromised;350;;;70;Shadowmoon Valley;;
10948;The Hostage Soul;75;;;70;Shattrath City;;
10705;Seer Udalo;250;;;68;Tempest Keep;;
10946;Ruse of the Ashtongue;500;;;70;Tempest Keep;;]],
		rewards = { [5] = { 32429, 32430, 32436, 32435, 32438, 32440, 32442, 32444 }, [6] = { 32431, 32447, 32433, 32434, 32439, 32437, 32432, 32443, 32441 }, [8] = { 32490, 32486, 32488, 32492, 32493, 32487, 32485, 32491, 32489 } },
	},
	["Bloodsail Buccaneers"] = {
		kills = {
			{ "Arathi Highlands", 25, 5, "Blackwater Deckhand, Deckhand Moishe" },
			{ "Stranglethorn Vale", 25, 5, "Baron Revilgaz, Booty Bay Bruiser, Grimestack, Grizzlowe, Rickle Goldgrubber, Viznik Goldgrubber" },
			{ "Arathi Highlands", 5, 5, "Captain Steelgut, Doctor Draxlegauge, First Mate Nilzlix, Professor Phizzlethorpe, Shakes O'Breen" },
			{ "Badlands", 5, 5, "Rigglefuzz" },
			{ "Badlands", 5, 6, "Jazzrik" },
			{ "Dun Morogh", 5, 5, "Sprok" },
			{ "Dun Morogh", 5, nil, "High Admiral \"Shelly\" Jorrik" },
			{ "Stranglethorn Vale", 5, 5, "\"Sea Wolf\" MacKinley, \"Shaky\" Phillipe, Blixrez Goodstitch, Brikk Keencraft, Captain Hecklebury Smotts, Caravaneer Ruzzgot, Catelyn the Blade, Crank Fizzlebub and 37 more" },
		},
		quests = [[
9272;Dressing the Part;10;;;49;Stranglethorn Vale;;
4621;Avast Ye, Admiral!;500;;;55;Stranglethorn Vale;;
1036;Avast Ye, Scallywag;25;;;55;Stranglethorn Vale;;]],
	},
	["Booty Bay"] = {
		kills = {
			{ "Stranglethorn Vale", 25, 5, "\"Pretty Boy\" Duncan, Brutus, Captain Keelhaul, Captain Stillwater, Fleet Master Firallon, Garr Salthoof, Ironpatch" },
			{ "Stranglethorn Vale", 5, 5, "Verifonix, Foreman Cozzle, Venture Co. Foreman, Venture Co. Geologist, Venture Co. Lumberjack, Venture Co. Mechanic, Venture Co. Miner, Venture Co. Shredder and 4 more" },
			{ "Stranglethorn Vale", 5, 3, "Bloodsail Deckhand, Bloodsail Elder Magus, Bloodsail Mage, Bloodsail Raider, Bloodsail Sea Dog, Bloodsail Swabby, Bloodsail Swashbuckler, Bloodsail Warlock" },
		},
		quests = [[
667;Death From Below;350;;;35;Arathi Highlands;;
662;Deep Sea Salvage;250;;;35;Arathi Highlands;;
664;Drowned Sorrows;250;;;35;Arathi Highlands;;
663;Land Ho!;25;;;35;Arathi Highlands;;
665;Sunken Treasure;250;;;35;Arathi Highlands;;
666;Sunken Treasure;350;;;35;Arathi Highlands;;
668;Sunken Treasure;75;;;35;Arathi Highlands;;
669;Sunken Treasure;250;;;35;Arathi Highlands;;
670;Sunken Treasure;250;;;35;Arathi Highlands;;
1040;Passage to Booty Bay;25;;A;25;Ashenvale;;
3601;Kim'jael Indeed!;350;;;47;Azshara;;
5534;Kim'jael's "Missing" Equipment;350;;;47;Azshara;;
705;Pearl Diving;250;;;30;Badlands;;
2418;Power Stones;250;;;30;Badlands;;
703;Barbecued Buzzard Wings;150;;;33;Badlands;;
4981;Operative Bijou;500;;;55;Blackrock Spire;;
2766;Find OOX-22/FE!;250;;;40;Feralas;;
2767;Rescue OOX-22/FE!;350;;;40;Feralas;;
575;Supply and Demand;250;;;26;Stranglethorn Vale;;
201;Investigate the Camp;75;;;28;Stranglethorn Vale;;
189;Bloodscalp Ears;250;;;30;Stranglethorn Vale;;
613;Cracking Maury's Foot;350;;;30;Stranglethorn Vale;;
607;Return to MacKinley;150;;;30;Stranglethorn Vale;;
606;Scaring Shaky;25;;;30;Stranglethorn Vale;;
605;Singing Blue Shards;250;;;30;Stranglethorn Vale;;
9259;Traitor to the Bloodsail;500;r;;30;Stranglethorn Vale;;4306x40,2604x4
600;Venture Company Mining;250;;;30;Stranglethorn Vale;;
609;Voodoo Dues;250;;;30;Stranglethorn Vale;;
628;Excelsior;250;;;31;Stranglethorn Vale;;
213;Hostile Takeover;250;;;31;Stranglethorn Vale;;
577;Some Assembly Required;250;;;31;Stranglethorn Vale;;
610;"Pretty Boy" Duncan;250;;A;32;Stranglethorn Vale;;
603;Ansirem's Key;75;;A;32;Stranglethorn Vale;;
627;Favor for Krazek;150;;A;32;Stranglethorn Vale;;
210;Krazek's Cookery;75;;A;32;Stranglethorn Vale;;
611;The Curse of the Tides;350;;A;32;Stranglethorn Vale;;
578;The Stone of the Tides;250;;A;32;Stranglethorn Vale;;
601;Water Elementals;250;;A;32;Stranglethorn Vale;;
618;Facing Negolash;500;;A;35;Stranglethorn Vale;;
8554;Facing Negolash;500;;;35;Stranglethorn Vale;;
614;The Captain's Chest;250;;A;35;Stranglethorn Vale;;
8551;The Captain's Chest;250;;H;35;Stranglethorn Vale;;
8552;The Monogrammed Sash;75;r;;35;Stranglethorn Vale;;3985x1
621;Zanzil's Secret;250;;;35;Stranglethorn Vale;;
576;Keep An Eye Out;350;;;37;Stranglethorn Vale;;
209;Skullsplitter Tusks;250;;;37;Stranglethorn Vale;;
595;The Bloodsail Buccaneers;150;;;37;Stranglethorn Vale;;
597;The Bloodsail Buccaneers;150;;;37;Stranglethorn Vale;;
599;The Bloodsail Buccaneers;25;;;37;Stranglethorn Vale;;
604;The Bloodsail Buccaneers;250;;;37;Stranglethorn Vale;;
608;The Bloodsail Buccaneers;350;;;37;Stranglethorn Vale;;
587;Up to Snuff;250;;;37;Stranglethorn Vale;;
617;Akiris by the Bundle;250;;;38;Stranglethorn Vale;;
623;Akiris by the Bundle;350;;A;38;Stranglethorn Vale;;
3721;An OOX of Your Own;500;;;40;Stranglethorn Vale;;
348;Stranglethorn Fever;500;;;40;Stranglethorn Vale;;
580;Whiskey Slim's Lost Grog;250;;;40;Stranglethorn Vale;;
351;Find OOX-17/TN!;250;;;43;Tanaris;;
648;Rescue OOX-17/TN!;350;;;43;Tanaris;;
485;Find OOX-09/HL!;250;;;43;The Hinterlands;;
836;Rescue OOX-09/HL!;350;;;43;The Hinterlands;;
1180;Goblin Sponsorship;25;;;29;Thousand Needles;;
1182;Goblin Sponsorship;250;;;29;Thousand Needles;;]],
	},
	["Brood of Nozdormu"] = {
		kills = {
			{ "Temple of Ahn'Qiraj", 2500, nil, "C'Thun" },
			{ "Temple of Ahn'Qiraj", 210, 3, "Emperor Vek'lor, Emperor Vek'nilash" },
			{ "Ruins of Ahn'Qiraj", 100, nil, "Ossirian the Unscarred" },
			{ "Temple of Ahn'Qiraj", 100, 3, "Anubisath Defender, Anubisath Sentinel, Anubisath Warder, Obsidian Eradicator, Obsidian Nullifier, Qiraji Brainwasher, Qiraji Champion, Qiraji Lasher and 7 more" },
			{ "Temple of Ahn'Qiraj", 100, nil, "Vekniss Guardian" },
			{ "Ruins of Ahn'Qiraj", 50, nil, "Ayamiss the Hunter, Buru the Gorger, General Rajaxx, Kurinnaxx, Moam" },
		},
		quests = [[
9250;Frame of Atiesh;500;;;60;;;
8627;Avenger's Breastplate;500;;;60;Ahn'Qiraj;;
8628;Avenger's Crown;500;;;60;Ahn'Qiraj;;
8655;Avenger's Greaves;500;;;60;Ahn'Qiraj;;
8629;Avenger's Legguards;500;;;60;Ahn'Qiraj;;
8630;Avenger's Pauldrons;500;;;60;Ahn'Qiraj;;
8801;C'Thun's Legacy;500;;;60;Ahn'Qiraj;;
8562;Conqueror's Breastplate;500;;;60;Ahn'Qiraj;;
8561;Conqueror's Crown;500;;;60;Ahn'Qiraj;;
8559;Conqueror's Greaves;500;;;60;Ahn'Qiraj;;
8560;Conqueror's Legguards;500;;;60;Ahn'Qiraj;;
8544;Conqueror's Spaulders;500;;;60;Ahn'Qiraj;;
8637;Deathdealer's Boots;500;;;60;Ahn'Qiraj;;
8639;Deathdealer's Helm;500;;;60;Ahn'Qiraj;;
8640;Deathdealer's Leggings;500;;;60;Ahn'Qiraj;;
8641;Deathdealer's Spaulders;500;;;60;Ahn'Qiraj;;
8638;Deathdealer's Vest;500;;;60;Ahn'Qiraj;;
8662;Doomcaller's Circlet;500;;;60;Ahn'Qiraj;;
8660;Doomcaller's Footwraps;500;;;60;Ahn'Qiraj;;
8664;Doomcaller's Mantle;500;;;60;Ahn'Qiraj;;
8661;Doomcaller's Robes;500;;;60;Ahn'Qiraj;;
8663;Doomcaller's Trousers;500;;;60;Ahn'Qiraj;;
8634;Enigma Boots;500;;;60;Ahn'Qiraj;;
8632;Enigma Circlet;500;;;60;Ahn'Qiraj;;
8631;Enigma Leggings;500;;;60;Ahn'Qiraj;;
8633;Enigma Robes;500;;;60;Ahn'Qiraj;;
8625;Enigma Shoulderpads;500;;;60;Ahn'Qiraj;;
8596;Footwraps of the Oracle;500;;;60;Ahn'Qiraj;;
8665;Genesis Boots;500;;;60;Ahn'Qiraj;;
8667;Genesis Helm;500;;;60;Ahn'Qiraj;;
8669;Genesis Shoulderpads;500;;;60;Ahn'Qiraj;;
8668;Genesis Trousers;500;;;60;Ahn'Qiraj;;
8666;Genesis Vest;500;;;60;Ahn'Qiraj;;
8789;Imperial Qiraji Armaments;500;r;;60;Ahn'Qiraj;;21232x1,18562x3
8790;Imperial Qiraji Regalia;500;r;;60;Ahn'Qiraj;;21237x1,18562x3
8594;Mantle of the Oracle;500;;;60;Ahn'Qiraj;;
8595;Mortal Champions;500;r;;60;Ahn'Qiraj;;21229x1
8784;Secrets of the Qiraji;1000;r;;60;Ahn'Qiraj;;21230x1
8623;Stormcaller's Diadem;500;;;60;Ahn'Qiraj;;
8621;Stormcaller's Footguards;500;;;60;Ahn'Qiraj;;
8622;Stormcaller's Hauberk;500;;;60;Ahn'Qiraj;;
8624;Stormcaller's Leggings;500;;;60;Ahn'Qiraj;;
8602;Stormcaller's Pauldrons;500;;;60;Ahn'Qiraj;;
8657;Striker's Diadem;500;;;60;Ahn'Qiraj;;
8626;Striker's Footguards;500;;;60;Ahn'Qiraj;;
8656;Striker's Hauberk;500;;;60;Ahn'Qiraj;;
8658;Striker's Leggings;500;;;60;Ahn'Qiraj;;
8659;Striker's Pauldrons;500;;;60;Ahn'Qiraj;;
8802;The Savior of Kalimdor;1000;;;60;Ahn'Qiraj;;
8592;Tiara of the Oracle;500;;;60;Ahn'Qiraj;;
8593;Trousers of the Oracle;500;;;60;Ahn'Qiraj;;
8603;Vestments of the Oracle;500;;;60;Ahn'Qiraj;;
8575;Azuregos's Magical Ledger;10;;;60;Azshara;;
8729;The Wrath of Neptulon;500;;;60;Azshara;;
8730;Nefarius's Corruption;500;;;60;Blackwing Lair;;
8288;Only One May Rise;500;;;60;Blackwing Lair;;
8578;Scrying Goggles? No Problem!;10;;;60;Molten Core;;
8741;The Champion Returns;250;;;60;Moonglade;;
8736;The Nightmare Manifests;500;;;60;Moonglade;;
8735;The Nightmare's Corruption;250;;;60;Moonglade;;
8791;The Fall of Ossirian;500;;;60;Ruins of Ahn'Qiraj;;
8519;A Pawn on the Eternal Board;250;;;60;Silithus;;
8303;Anachronos;500;;;60;Silithus;;
8305;Long Forgotten Memories;75;;;60;Silithus;;
8302;The Hand of the Righteous;500;r;;60;Silithus;;20384x200
8301;The Path of the Righteous;500;;;60;Silithus;;
8745;Treasure of the Timeless One;500;;;60;Silithus;;
8286;What Tomorrow Brings;250;;;60;Silithus;;
9257;Atiesh, Greatstaff of the Guardian;500;;;60;Tanaris;;
9269;Atiesh, Greatstaff of the Guardian;500;;;60;Tanaris;;
9270;Atiesh, Greatstaff of the Guardian;500;;;60;Tanaris;;
9271;Atiesh, Greatstaff of the Guardian;500;;;60;Tanaris;;
9251;Atiesh, the Befouled Greatstaff;500;;;60;Tanaris;;
8606;Decoy!;25;;;60;Tanaris;;
8597;Draconic for Dummies;10;;;60;Tanaris;;
8599;Love Song for Narain;10;;;60;Tanaris;;
8587;Return to Narain;500;;;60;Tanaris;;
8577;Stewvul, Ex-B.F.F.;10;;;60;Tanaris;;
8555;The Charge of the Dragonflights;10;;;60;Tanaris;;
8728;The Good News and The Bad News;250;;;60;Tanaris;;
8761;The Grand Invoker;250;;;60;Tanaris;;
8742;The Might of Kalimdor;500;;;60;Tanaris;;
8620;The Only Prescription;150;;;60;Tanaris;;
8752;The Path of the Conqueror;250;;;60;Tanaris;;
8753;The Path of the Conqueror;250;;;60;Tanaris;;
8754;The Path of the Conqueror;250;;;60;Tanaris;;
8755;The Path of the Conqueror;250;;;60;Tanaris;;
8757;The Path of the Invoker;250;;;60;Tanaris;;
8758;The Path of the Invoker;250;;;60;Tanaris;;
8759;The Path of the Invoker;250;;;60;Tanaris;;
8760;The Path of the Invoker;250;;;60;Tanaris;;
8747;The Path of the Protector;250;;;60;Tanaris;;
8748;The Path of the Protector;250;;;60;Tanaris;;
8749;The Path of the Protector;250;;;60;Tanaris;;
8750;The Path of the Protector;250;;;60;Tanaris;;
8751;The Protector of Kalimdor;250;;;60;Tanaris;;
8756;The Qiraji Conqueror;250;;;60;Tanaris;;
8576;Translating the Ledger;10;;;60;Tanaris;;
8598;rAnS0m;10;;;60;Tanaris;;
8734;Tyrande and Remulos;10;;;60;Teldrassil;;]],
	},
	["Cenarion Circle"] = {
		kills = {
			{ "Temple of Ahn'Qiraj", 1000, nil, "C'Thun" },
			{ "Ruins of Ahn'Qiraj", 600, nil, "Ossirian the Unscarred" },
			{ "Ruins of Ahn'Qiraj", 300, nil, "Ayamiss the Hunter, Buru the Gorger, General Rajaxx, Kurinnaxx, Moam" },
			{ "Temple of Ahn'Qiraj", 73, nil, "Emperor Vek'lor, Emperor Vek'nilash" },
			{ "Silithus", 30, nil, "Twilight Prophet" },
			{ "Ruins of Ahn'Qiraj", 10, nil, "Anubisath Guardian, Captain Drenn, Captain Qeez, Captain Tuubid, Captain Xurrem, Colonel Zerran, Flesh Hunter, Hive'Zara Collector and 15 more" },
			{ "Silithus", 10, nil, "Twilight Lord Everun, Twilight Marauder Morna, Twilight Avenger, Twilight Flamereaver, Twilight Geolord, Twilight Keeper Exeter, Twilight Keeper Mayna, Twilight Master and 2 more" },
			{ "Silithus", 10, 6, "Twilight Keeper Havunth" },
			{ "Silithus", 10, 5, "Vyral the Vile" },
			{ "Temple of Ahn'Qiraj", 10, nil, "Anubisath Defender, Anubisath Sentinel, Obsidian Eradicator, Qiraji Lasher, Vekniss Hive Crawler, Vekniss Soldier, Vekniss Stinger, Vekniss Warrior and 3 more" },
			{ "Ruins of Ahn'Qiraj", 5, nil, "Spitting Scarab" },
			{ "Silithus", 2, nil, "Twilight Marauder" },
		},
		quests = [[
8446;Shrouded in Nightmare;500;;;60;;;
8700;Band of Unending Life;250;;;60;Ahn'Qiraj;;
8699;Band of Vaulted Secrets;250;;;60;Ahn'Qiraj;;
8701;Band of Veiled Shadows;250;;;60;Ahn'Qiraj;;
8711;Blade of Eternal Justice;250;;;60;Ahn'Qiraj;;
8707;Blade of Vaulted Secrets;250;;;60;Ahn'Qiraj;;
8801;C'Thun's Legacy;500;;;60;Ahn'Qiraj;;
8695;Cape of Eternal Justice;250;;;60;Ahn'Qiraj;;
8692;Cloak of Unending Life;250;;;60;Ahn'Qiraj;;
8693;Cloak of Veiled Shadows;250;;;60;Ahn'Qiraj;;
8690;Cloak of the Gathering Storm;250;;;60;Ahn'Qiraj;;
8696;Cloak of the Unseen Path;250;;;60;Ahn'Qiraj;;
8709;Dagger of Veiled Shadows;250;;;60;Ahn'Qiraj;;
8557;Drape of Unyielding Strength;250;;;60;Ahn'Qiraj;;
8691;Drape of Vaulted Secrets;250;;;60;Ahn'Qiraj;;
8705;Gavel of Infinite Wisdom;250;;;60;Ahn'Qiraj;;
8706;Hammer of the Gathering Storm;250;;;60;Ahn'Qiraj;;
8710;Kris of Unspoken Names;250;;;60;Ahn'Qiraj;;
8708;Mace of Unending Life;250;;;60;Ahn'Qiraj;;
8595;Mortal Champions;250;r;;60;Ahn'Qiraj;;21229x1
8703;Ring of Eternal Justice;250;;;60;Ahn'Qiraj;;
8697;Ring of Infinite Wisdom;250;;;60;Ahn'Qiraj;;
8702;Ring of Unspoken Names;250;;;60;Ahn'Qiraj;;
8698;Ring of the Gathering Storm;250;;;60;Ahn'Qiraj;;
8712;Scythe of the Unseen Path;250;;;60;Ahn'Qiraj;;
8689;Shroud of Infinite Wisdom;250;;;60;Ahn'Qiraj;;
8694;Shroud of Unspoken Names;250;;;60;Ahn'Qiraj;;
8558;Sickle of Unyielding Strength;250;;;60;Ahn'Qiraj;;
8556;Signet of Unyielding Strength;250;;;60;Ahn'Qiraj;;
8704;Signet of the Unseen Path;250;;;60;Ahn'Qiraj;;
8802;The Savior of Kalimdor;500;;;60;Ahn'Qiraj;;
8867;Lunar Fireworks;75;;;1;Dalaran;Lunar Festival;
8870;The Lunar Festival;5;;A;1;Dalaran;Lunar Festival;
8871;The Lunar Festival;5;;A;1;Dalaran;Lunar Festival;
8872;The Lunar Festival;5;;A;1;Dalaran;Lunar Festival;
6124;Curing the Sick;150;;A;14;Darkshore;;
6123;Gathering the Cure;150;;A;14;Darkshore;;
6001;Body and Heart;250;;A;10;Darnassus;;
5921;Moonglade;25;;A;10;Darnassus;;
6121;Lessons Anew;10;;A;14;Darnassus;;
6762;Rabine Saturna;25;;A;54;Darnassus;;
8275;Taking Back Silithus;10;;A;54;Ironforge;;
7064;Corruption of Earth and Seed;500;;H;45;Maraudon;;
7065;Corruption of Earth and Seed;500;;A;45;Maraudon;;
5929;Great Bear Spirit;75;;A;10;Moonglade;;
5930;Great Bear Spirit;75;;H;10;Moonglade;;
6125;Power over Poison;250;;A;14;Moonglade;;
6130;Power over Poison;250;;H;14;Moonglade;;
6122;The Principal Source;150;;A;14;Moonglade;;
6127;The Principal Source;150;;H;14;Moonglade;;
31;Aquatic Form;250;;H;16;Moonglade;;
5061;Aquatic Form;250;;A;16;Moonglade;;
28;Trial of the Lake;150;;H;16;Moonglade;;
29;Trial of the Lake;150;;A;16;Moonglade;;
30;Trial of the Sea Lion;150;;H;16;Moonglade;;
272;Trial of the Sea Lion;150;;A;16;Moonglade;;
8868;Elune's Blessing;250;;;40;Moonglade;Lunar Festival;
6845;Uncovering Past Secrets;350;;;54;Moonglade;;
1185;Under the Chitin Was...;75;;;54;Moonglade;;
1124;Wasteland;75;;;54;Moonglade;;
5527;A Reliquary of Purity;250;;;56;Moonglade;;
5526;Shards of the Felvine;500;;;56;Moonglade;;
8736;The Nightmare Manifests;500;;;60;Moonglade;;
8735;The Nightmare's Corruption;250;;;60;Moonglade;;
8447;Waking Legends;500;;;60;Moonglade;;
5926;Heeding the Call;25;;H;10;Mulgore;;
5927;Heeding the Call;25;;H;10;Mulgore;;
8873;The Lunar Festival;5;;H;1;Orgrimmar;Lunar Festival;
8874;The Lunar Festival;5;;;1;Orgrimmar;Lunar Festival;
8875;The Lunar Festival;5;;H;1;Orgrimmar;Lunar Festival;
8276;Taking Back Silithus;10;;H;54;Orgrimmar;;
8791;The Fall of Ossirian;500;;;60;Ruins of Ahn'Qiraj;;
8287;A Terrible Purpose;250;;;54;Silithus;;
8277;Deadly Desert Venom;150;;;54;Silithus;;
8307;Desert Recipe;10;;;54;Silithus;;
1126;Hive in the Tower;250;;;54;Silithus;;
8317;Kitchen Assistance;75;;;54;Silithus;;
8278;Noggle's Last Hope;250;;;54;Silithus;;
8282;Noggle's Lost Satchel;250;;;54;Silithus;;
8280;Securing the Supply Lines;150;;;54;Silithus;;
8313;Sharing the Knowledge;75;;;54;Silithus;;
8281;Stepping Up Security;250;;;54;Silithus;;
8285;The Deserter;75;;;54;Silithus;;
1125;The Spirits of Southwind;250;;;54;Silithus;;
8279;The Twilight Lexicon;250;;;54;Silithus;;
8284;The Twilight Mystery;250;;;54;Silithus;;
6844;Umber, Archivist;75;;;54;Silithus;;
8283;Wanted - Deathclasp, Terror of the Sands;250;;;54;Silithus;;
9419;Scouring the Desert;250;;A;55;Silithus;;
9422;Scouring the Desert;250;;;55;Silithus;;
8319;Encrypted Twilight Texts;500;r;;57;Silithus;;20404x10
8318;Secret Communication;250;;;57;Silithus;;
9248;A Humble Offering;500;;;58;Silithus;;
8316;Armaments of War;250;;;58;Silithus;;
8376;Armaments of War;250;;;58;Silithus;;
8377;Armaments of War;250;;;58;Silithus;;
8378;Armaments of War;250;;;58;Silithus;;
8379;Armaments of War;250;;;58;Silithus;;
8380;Armaments of War;250;;;58;Silithus;;
8381;Armaments of War;250;;;58;Silithus;;
8382;Armaments of War;250;;;58;Silithus;;
8308;Brann Bronzebeard's Lost Letter;250;;;58;Silithus;;
8310;Breaking the Code;250;;;58;Silithus;;
8304;Dearest Natalia;250;;;58;Silithus;;
8309;Glyph Chasing;250;;;58;Silithus;;
8306;Into The Maw of Madness;350;;;58;Silithus;;
8315;The Calling;350;;;58;Silithus;;
8314;Unraveling the Mystery;150;;;58;Silithus;;
8361;Abyssal Contacts;250;;;60;Silithus;;
8362;Abyssal Crests;75;r;;60;Silithus;;20513x3
8364;Abyssal Scepters;350;r;;60;Silithus;;20515x3
8363;Abyssal Signets;250;r;;60;Silithus;;20514x3
9338;Allegiance to Cenarion Circle;500;r;;60;Silithus;;20802x1,20800x1,20801x1
8780;Armor Kits for the Field;75;r;A;60;Silithus;;15564x8,4265x8,21263x1
8787;Armor Kits for the Field;75;r;H;60;Silithus;;15564x8,4265x8,21264x1
8781;Arms for the Field;75;r;A;60;Silithus;;3853x2,21260x1
8786;Arms for the Field;75;r;H;60;Silithus;;3855x3,21261x1
8331;Aurel Goldleaf;25;;;60;Silithus;;
8737;Azure Templar;75;r;;60;Silithus;;21245x1
8496;Bandages for the Field;75;r;;60;Silithus;;14530x30,8545x30,6451x30,20806x1
8810;Bandages for the Field;75;r;;60;Silithus;;14530x30,8545x30,6451x30,21385x1
8540;Boots for the Guard;75;r;;60;Silithus;;7936x3,20939x1
8805;Boots for the Guard;75;r;;60;Silithus;;7936x3,21379x1
8349;Bor Wildmane;25;;;60;Silithus;;
8351;Bor Wishes to Speak;25;;;60;Silithus;;
8800;Cenarion Battlegear;10;;;60;Silithus;;
8573;Champion's Battlegear;75;;;60;Silithus;;
8537;Crimson Templar;75;r;;60;Silithus;;20945x1
8497;Desert Survival Kits;75;r;;60;Silithus;;7079x4,19440x4,20452x4,20807x1
8804;Desert Survival Kits;75;;;60;Silithus;;
8332;Dukes of the Council;150;;;60;Silithus;;
8536;Earthen Templar;75;;;60;Silithus;;
8783;Extraordinary Materials;75;r;;60;Silithus;;12655x2,12810x2,21265x1
8809;Extraordinary Materials;75;r;;60;Silithus;;12655x2,12810x2,21381x1
8507;Field Duty;25;r;A;60;Silithus;;20810x1
8731;Field Duty;25;r;H;60;Silithus;;20810x1
8343;Goldleaf's Discovery;25;;;60;Silithus;;
8541;Grinding Stones for the Guard;75;r;;60;Silithus;;12644x10,7966x10,3486x10,20940x1
8806;Grinding Stones for the Guard;75;;;60;Silithus;;
8739;Hive'Ashi Scout Report;75;r;;60;Silithus;;21161x1,21167x1
8738;Hive'Regal Scout Report;75;r;;60;Silithus;;21160x1,21166x1
8534;Hive'Zora Scout Report;75;r;;60;Silithus;;21158x1,21165x1
8535;Hoary Templar;75;r;;60;Silithus;;20947x1
8341;Lords of the Council;250;;;60;Silithus;;
8352;Scepter of the Council;500;;;60;Silithus;;
8779;Scrying Materials;75;r;;60;Silithus;;14344x1,11178x1,12364x1,21259x1
8807;Scrying Materials;75;r;;60;Silithus;;14344x1,11178x1,12364x1,21382x1
8348;Signet of the Dukes;350;;;60;Silithus;;
8574;Stalwart's Battlegear;75;;;60;Silithus;;
8770;Target: Hive'Ashi Defenders;75;r;;60;Silithus;;21749x1
8771;Target: Hive'Ashi Sandstalkers;75;r;;60;Silithus;;21750x1
8501;Target: Hive'Ashi Stingers;75;r;;60;Silithus;;20941x1
8502;Target: Hive'Ashi Workers;75;r;;60;Silithus;;20942x1
8774;Target: Hive'Regal Ambushers;75;r;;60;Silithus;;21252x1
8777;Target: Hive'Regal Burrowers;75;r;;60;Silithus;;21256x1
8776;Target: Hive'Regal Slavemakers;75;r;;60;Silithus;;21255x1
8775;Target: Hive'Regal Spitfires;75;r;;60;Silithus;;21253x1
8539;Target: Hive'Zora Hive Sisters;75;r;;60;Silithus;;21249x1
8773;Target: Hive'Zora Reavers;75;r;;60;Silithus;;21248x1
8687;Target: Hive'Zora Tunnelers;75;r;;60;Silithus;;21251x1
8772;Target: Hive'Zora Waywatchers;75;r;;60;Silithus;;21250x1
8538;The Four Dukes;250;r;;60;Silithus;;20948x1
8778;The Ironforge Brigade Needs Explosives!;75;r;A;60;Silithus;;8956x6,9061x5,15992x10,21257x1
8785;The Orgrimmar Legion Needs Mojo!;75;r;H;60;Silithus;;8956x8,8152x6,12804x6,21258x1
9023;The Perfect Poison;250;;;60;Silithus;;
8829;The Ultimate Deception;250;;;60;Silithus;;
8498;Twilight Battle Orders;75;;;60;Silithus;;
8320;Twilight Geolords;250;;;60;Silithus;;
8740;Twilight Marauders;75;r;;60;Silithus;;20944x1
8782;Uniform Supplies;75;r;;60;Silithus;;14342x1,14048x2,14227x1,21262x1
8808;Uniform Supplies;75;r;;60;Silithus;;14342x1,14048x2,14227x1,21384x1
8572;Veteran's Battlegear;75;;;60;Silithus;;
8548;Volunteer's Battlegear;75;;;60;Silithus;;
8321;Vyral the Vile;350;;;60;Silithus;;
5928;Heeding the Call;25;;H;10;Silvermoon City;;
5924;Heeding the Call;25;;A;10;Stormwind City;;
8742;The Might of Kalimdor;500;;;60;Tanaris;;
5923;Heeding the Call;25;;A;10;Teldrassil;;
8734;Tyrande and Remulos;250;;;60;Teldrassil;;
6129;Curing the Sick;150;;H;14;The Barrens;;
6128;Gathering the Cure;150;;H;14;The Barrens;;
5925;Heeding the Call;25;;A;10;The Exodar;;
6002;Body and Heart;250;;H;10;Thunder Bluff;;
5922;Moonglade;25;;H;10;Thunder Bluff;;
6126;Lessons Anew;10;;H;14;Thunder Bluff;;
1123;Rabine Saturna;25;;H;54;Thunder Bluff;;
4984;The Wildlife Suffers Too;150;;;51;Western Plaguelands;;
4985;The Wildlife Suffers Too;150;;;51;Western Plaguelands;;]],
		rewards = { [5] = { 20732, 22769, 22310, 20509, 20506, 22772, 22209, 22768 }, [6] = { 20733, 22770, 20510, 20507, 22773, 22767, 22214 }, [7] = { 22771, 22683, 20511, 22312, 20508, 22774, 22766 }, [8] = { 20382 } },
	},
	["Cenarion Expedition"] = {
		kills = {
			{ "The Slave Pens (Heroic)", 250, nil, "Mennu the Betrayer, Quagmirran, Rokmar the Crackler" },
			{ "The Steamvault (Heroic)", 250, nil, "Hydromancer Thespia, Mekgineer Steamrigger, Warlord Kalithresh" },
			{ "The Underbog (Heroic)", 250, nil, "Ghaz'an, Hungarfen, Swamplord Musel'ek, The Black Stalker" },
			{ "The Steamvault", 120, nil, "Hydromancer Thespia, Mekgineer Steamrigger, Warlord Kalithresh" },
			{ "The Underbog", 70, 4, "Ghaz'an, Hungarfen, Swamplord Musel'ek, The Black Stalker" },
			{ "The Slave Pens", 50, 4, "Mennu the Betrayer, Quagmirran, Rokmar the Crackler" },
			{ "The Steamvault (Heroic)", 30, nil, "Bog Overlord" },
			{ "Zangarmarsh", 25, 3, "Bloodscale Enchantress, Bloodscale Overseer, Bloodscale Slavedriver, Bloodscale Wavecaller, Darkcrest Siren, Darkcrest Slaver, Darkcrest Sorceress, Darkcrest Taskmaster" },
			{ "The Steamvault", 24, nil, "Bog Overlord" },
			{ "The Slave Pens (Heroic)", 15, nil, "Bogstrok, Coilfang Champion, Coilfang Collaborator, Coilfang Defender, Coilfang Enchantress, Coilfang Observer, Coilfang Slavehandler, Coilfang Soothsayer and 4 more" },
			{ "The Steamvault (Heroic)", 15, nil, "Coilfang Engineer, Coilfang Myrmidon, Coilfang Oracle, Coilfang Siren, Coilfang Slavemaster, Coilfang Sorceress, Coilfang Warrior, Coilfang Water Elemental and 2 more" },
			{ "The Underbog (Heroic)", 15, nil, "Bog Giant, Fen Ray, Murkblood Healer, Murkblood Oracle, Murkblood Spearman, Murkblood Tribesman, Underbat, Underbog Frenzy and 6 more" },
			{ "Zangarmarsh", 15, 3, "Dreghood Drudge, Wrekt Slave" },
			{ "The Steamvault", 12, nil, "Coilfang Engineer, Coilfang Myrmidon, Coilfang Oracle, Coilfang Siren, Coilfang Slavemaster, Coilfang Sorceress, Coilfang Warrior, Coilfang Water Elemental and 2 more" },
			{ "The Underbog", 7, 4, "Bog Giant, Fen Ray, Lykul Stinger, Murkblood Healer, Murkblood Oracle, Murkblood Spearman, Murkblood Tribesman, Underbat and 7 more" },
			{ "The Slave Pens", 5, 4, "Bogstrok, Coilfang Champion, Coilfang Collaborator, Coilfang Defender, Coilfang Enchantress, Coilfang Slavehandler, Coilfang Soothsayer, Coilfang Technician and 2 more" },
			{ "The Slave Pens", 5, nil, "Coilfang Observer, Coilfang Ray" },
			{ "Zangarmarsh", 5, 3, "Steam Pump Overseer" },
			{ "The Steamvault (Heroic)", 3, nil, "Coilfang Leper, Steam Surger" },
			{ "The Steamvault", 2, nil, "Coilfang Leper, Steam Surger" },
		},
		quests = [[
10713;...and a Time for Action;250;;;65;Blade's Edge Mountains;;
10682;A Time for Negotiation...;250;;;65;Blade's Edge Mountains;;
10753;Culling the Wild;150;;;65;Blade's Edge Mountains;;
10810;Damaged Mask;25;;;65;Blade's Edge Mountains;;
10910;Death's Door;250;;;65;Blade's Edge Mountains;;
10820;Deceive thy Enemy;150;;;65;Blade's Edge Mountains;;
10719;Did You Get The Note?;10;;;65;Blade's Edge Mountains;;
10819;Felsworn Gas Mask;250;;;65;Blade's Edge Mountains;;
10911;Fire At Will!;250;;;65;Blade's Edge Mountains;;
10771;From the Ashes;250;;;65;Blade's Edge Mountains;;
10904;Harvesting the Fel Ammunition;250;;;65;Blade's Edge Mountains;;
10770;Little Embers;250;;;65;Blade's Edge Mountains;;
10893;Longtail is the Lynchpin;250;;;65;Blade's Edge Mountains;;
10748;Maxnar Must Die!;350;;;65;Blade's Edge Mountains;;
10722;Meeting at the Blackwing Coven;250;;;65;Blade's Edge Mountains;;
10812;Mystery Mask;25;;;65;Blade's Edge Mountains;;
10912;The Hound-Master;500;;;65;Blade's Edge Mountains;;
10894;Wyrmskull Watcher;10;;;65;Blade's Edge Mountains;;
10821;You're Fired!;250;;;65;Blade's Edge Mountains;;
10567;Creating the Pendant;250;;;66;Blade's Edge Mountains;;
10607;Whispers of the Raven God;250;;;66;Blade's Edge Mountains;;
10986;Eyes in the Sky;10;;;70;Blade's Edge Mountains;;
10993;Return to Cenarion Refuge;10;;;70;Blade's Edge Mountains;;
10980;The Book of the Raven;150;;;70;Blade's Edge Mountains;;
10990;The Eagle's Essence;150;;;70;Blade's Edge Mountains;;
11570;Escape from the Winterfin Caverns;250;;;69;Borean Tundra;;
11571;Learning to Communicate;250;;;69;Borean Tundra;;
11560;Oh Noes, the Tadpoles!;250;;;69;Borean Tundra;;
11566;Surrender... Not!;350;;;69;Borean Tundra;;
11565;The Spare Suit;10;;;69;Borean Tundra;;
11864;A Mission Statement;10;;;70;Borean Tundra;;
11867;Can't Get Ear-nough...;150;r;;70;Borean Tundra;;35188x15
11866;Ears of Our Enemies;250;;;70;Borean Tundra;;
11869;Happy as a Clam;250;;;70;Borean Tundra;;
11876;Help Those That Cannot Help Themselves;250;;;70;Borean Tundra;;
11879;Kaw the Mammoth Destroyer;350;;;70;Borean Tundra;;
11878;Khu'nok Will Know;150;;;70;Borean Tundra;;
11884;Ned, Lord of Rhinos...;350;;;70;Borean Tundra;;
11871;Not On Our Watch;250;;;70;Borean Tundra;;
11870;The Abandoned Reach;10;;;70;Borean Tundra;;
11892;The Assassination of Harold Lane;500;;;70;Borean Tundra;;
11868;The Culler Cometh;250;;;70;Borean Tundra;;
11872;The Nefarious Clam Master...;250;;;70;Borean Tundra;;
11865;Unfit for Death;250;;;70;Borean Tundra;;
9373;Missing Missive;250;;;58;Hellfire Peninsula;;
10132;Colossal Menace;350;;;61;Hellfire Peninsula;;
10134;Crimson Crystal Clue;75;;;61;Hellfire Peninsula;;
9372;Demonic Contamination;250;;;61;Hellfire Peninsula;;
10442;Helping the Cenarion Post;10;;H;61;Hellfire Peninsula;;
10443;Helping the Cenarion Post;10;;A;61;Hellfire Peninsula;;
10159;Keep Thornfang Hill Clear!;250;;;61;Hellfire Peninsula;;
10351;Natural Remedies;350;;;61;Hellfire Peninsula;;
10255;Testing the Antidote;250;;;61;Hellfire Peninsula;;
10349;The Earthbinder;10;;;61;Hellfire Peninsula;;
10955;Morthis Whisperwing;10;;;70;Moonglade;;
10965;No Mere Dream;250;;;70;Moonglade;;
10978;Return to Morthis Whisperwing;10;;;70;Moonglade;;
10988;The Raven Stones;250;;;70;Nagrand;;
10987;To Catch A Sparrowhawk;150;;;70;Nagrand;;
10427;Creatures of the Eco-Domes;350;;;67;Netherstorm;;
10426;Flora of the Eco-Domes;250;;;67;Netherstorm;;
10429;When Nature Goes Too Far;250;;;67;Netherstorm;;
9766;Coilfang Armaments;75;r;;67;Serpentshrine Cavern;;24368x1
9971;Clues in the Thicket;250;;;62;Terokkar Forest;;
9990;Investigate Tuurem;250;;;62;Terokkar Forest;;
9951;It's Watching You!;350;;;62;Terokkar Forest;;
10005;Letting Earthbinder Tavgren Know;500;;A;62;Terokkar Forest;;
10006;Letting Earthbinder Tavgren Know;500;;H;62;Terokkar Forest;;
9968;Strange Energy;250;;;62;Terokkar Forest;;
10896;The Infested Protectors;250;;;62;Terokkar Forest;;
9957;What's Wrong at Cenarion Thicket?;25;;;62;Terokkar Forest;;
9960;What's Wrong at Cenarion Thicket?;25;;H;62;Terokkar Forest;;
9961;What's Wrong at Cenarion Thicket?;25;;A;62;Terokkar Forest;;
9764;Orders from Lady Vashj;500;;;67;The Steamvault;;
9765;Preparing for War;250;;;67;The Steamvault;;
9763;The Warlord's Hideout;500;;;67;The Steamvault;;
9817;Leader of the Bloodscale;350;;;58;Zangarmarsh;;
9730;Leader of the Darkcrest;350;;;58;Zangarmarsh;;
9785;Blessings of the Ancients;75;;;59;Zangarmarsh;;
9731;Drain Schematics;250;;;59;Zangarmarsh;;
9788;A Damp, Dark Place;250;;;60;Zangarmarsh;;
9752;Escape from Umbrafen;250;;;60;Zangarmarsh;;
9784;Identify Plant Parts;250;r;;60;Zangarmarsh;;24401x10
9802;Plants of Zangarmarsh;250;;;60;Zangarmarsh;;
9732;Return to the Marsh;250;;;60;Zangarmarsh;;
9894;Safeguarding the Watchers;250;;;60;Zangarmarsh;;
10096;Saving the Sporeloks;250;;;60;Zangarmarsh;;
9895;The Dying Balance;250;;;60;Zangarmarsh;;
9747;The Umbrafen Tribe;250;;;60;Zangarmarsh;;
9875;Uncatalogued Species;500;r;;60;Zangarmarsh;;24407x1
9702;A Question of Gluttony;250;;;61;Zangarmarsh;;
9728;A Warm Welcome;350;;;61;Zangarmarsh;;
9718;As the Crow Flies;150;;;61;Zangarmarsh;;
9720;Balance Must Be Preserved;350;;;61;Zangarmarsh;;
9716;Disturbance at Umbrafen Lake;250;;;61;Zangarmarsh;;
9708;Familiar Fungi;250;;;61;Zangarmarsh;;
9701;Observing the Sporelings;250;;;61;Zangarmarsh;;
9709;Stealing Back the Mushrooms;350;;;61;Zangarmarsh;;
9724;Warning the Cenarion Circle;75;;;61;Zangarmarsh;;
9697;Watcher Leesa'oh;75;;;61;Zangarmarsh;;
9876;Failed Incursion;10;;;62;Zangarmarsh;;
9738;Lost in Action;500;;;62;Zangarmarsh;;
9911;The Count of the Marshes;250;;;62;Zangarmarsh;;
10897;Master of Potions;250;;;68;Zangarmarsh;;
10994;Chasing the Moonstone;150;;;70;Zangarmarsh;;
10961;The Ward of Wakening;250;;;70;Zangarmarsh;;
10979;To the Evergrove;10;;;70;Zangarmarsh;;
11001;Vanquish the Raven God;500;;;70;Zangarmarsh;;
10964;Waking the Sleeper;10;;;70;Zangarmarsh;;
11369;Wanted: A Black Stalker Egg;350;d;;70;Zangarmarsh;;
11371;Wanted: Coilfang Myrmidons;250;d;;70;Zangarmarsh;;
11368;Wanted: The Heart of Quagmirran;350;d;;70;Zangarmarsh;;
11370;Wanted: The Warlord's Treatise;350;d;;70;Zangarmarsh;;]],
		rewards = { [5] = { 25737, 24417, 24429, 23814 }, [6] = { 35403, 35415, 35358, 35329, 35347, 25835, 35365, 35336, 35367, 25736, 25735, 25836, 35342, 35408, 35385, 35387, 35394, 35379, 25838, 35374, 29194, 29720, 23618, 28632, 25526, 32070, 25869, 30623 }, [7] = { 31392, 31391, 24183, 29173, 31949, 29174, 29192, 28271, 22918 }, [8] = { 29172, 33999, 31402, 29171, 31390, 29170, 33149, 31356, 31804, 29721, 22922 } },
	},
	["Darkmoon Faire"] = {
		quests = [[
7907;Darkmoon Beast Deck;350;r;;1;;;19228x1
10938;Darkmoon Blessings Deck;350;r;;1;;;31890x1
13325;Darkmoon Chaos Deck;350;r;;1;;;44276x1
7929;Darkmoon Elementals Deck;350;r;;1;;;19267x1
10940;Darkmoon Furies Deck;350;r;;1;;;31907x1
10941;Darkmoon Lunacy Deck;350;r;;1;;;31914x1
13326;Darkmoon Nobles Deck;350;r;;1;;;44326x1
7927;Darkmoon Portals Deck;350;r;;1;;;19277x1
13324;Darkmoon Prisms Deck;350;r;;1;;;44259x1
10939;Darkmoon Storms Deck;350;r;;1;;;31891x1
13327;Darkmoon Undeath Deck;350;r;;1;;;44294x1
7928;Darkmoon Warlords Deck;350;r;;1;;;19257x1
12517;Rogues Deck;25;r;;10;;;43039x1
7937;Your Fortune Awaits You...;75;;;10;;;
7938;Your Fortune Awaits You...;75;;;10;;;
7944;Your Fortune Awaits You...;75;r;;10;;;19443x1
7945;Your Fortune Awaits You...;75;;;10;;;
12798;Swords Deck;25;r;;20;;;42922x1
12518;Mages Deck;25;r;;30;;;44184x1
13311;Demons Deck;25;r;;40;;;44185x1
7881;Carnival Boots;250;r;;1;Elwynn Forest;;2309x3
7882;Carnival Jerkins;250;r;;10;Elwynn Forest;;2314x3
7883;The World's Largest Gnome!;250;r;;20;Elwynn Forest;;5739x3
7884;Crocolisk Boy and the Bearded Murloc;250;r;;30;Elwynn Forest;;8185x1
7885;Armor Kits;250;r;;40;Elwynn Forest;;15564x8
7905;The Darkmoon Faire;75;;A;6;Ironforge;;
7926;The Darkmoon Faire;75;;;6;Orgrimmar;;
7889;Coarse Weightstone;250;r;;1;Shattrath City;;3240x10
7894;Copper Modulator;250;r;;1;Shattrath City;;4363x5
7899;Small Furry Paws;250;r;;1;Shattrath City;;5134x5
7890;Heavy Grinding Stone;250;r;;10;Shattrath City;;3486x7
7900;Torn Bear Pelts;250;r;;10;Shattrath City;;11407x5
7895;Whirring Bronze Gizmo;250;r;;10;Shattrath City;;4375x7
7896;Green Fireworks;250;r;;20;Shattrath City;;9313x36
7891;Green Iron Bracers;250;r;;20;Shattrath City;;3835x3
7901;Soft Bushy Tails;250;r;;20;Shattrath City;;4582x5
7892;Big Black Mace;250;r;;30;Shattrath City;;7945x1
7897;Mechanical Repair Kits;250;r;;30;Shattrath City;;11590x6
7902;Vibrant Plumes;250;r;;30;Shattrath City;;5117x5
7903;Evil Bat Eyes;250;r;;40;Shattrath City;;11404x10
8222;Glowing Scorpid Blood;250;r;;40;Shattrath City;;19933x10
7893;Rituals of Strength;250;r;;40;Shattrath City;;12644x8
7898;Thorium Widget;250;r;;40;Shattrath City;;15994x6]],
	},
	["Darkspear Trolls"] = {
		quests = [[
671;Foul Magics;250;;H;30;Arathi Highlands;;
643;Sigil of Arathor;250;;H;32;Arathi Highlands;;
639;Sigil of Strom;250;;H;32;Arathi Highlands;;
641;Sigil of Thoradin;25;;H;32;Arathi Highlands;;
644;Sigil of Trollbane;250;;H;32;Arathi Highlands;;
645;Trol'kalar;25;;H;32;Arathi Highlands;;
646;Trol'kalar;350;;H;32;Arathi Highlands;;
673;Foul Magics;250;;H;35;Arathi Highlands;;
6442;Naga at the Zoram Strand;250;;H;14;Ashenvale;;
6503;Ashenvale Outrunners;250;;H;19;Ashenvale;;
6462;Troll Charm;250;;H;19;Ashenvale;;
6922;Baron Aquanis;500;;H;21;Ashenvale;;
824;Je'neu of the Earthen Ring;250;;H;23;Ashenvale;;
2258;Badlands Reagent Run;250;;H;36;Badlands;;
2202;Uldaman Reagent Run;250;;H;36;Badlands;;
2339;Find the Gems and Power Source;500;;H;37;Badlands;;
2341;Necklace Recovery, Take 3;250;;H;37;Badlands;;
2318;Translating the Journal;250;;;37;Badlands;;
2338;Translating the Journal;10;;;37;Badlands;;
2203;Badlands Reagent Run II;250;;H;40;Badlands;;
3821;Dreadmaul Rock;250;;H;48;Badlands;;
6564;Allegiance to the Old Gods;150;;H;17;Blackfathom Deeps;;
6565;Allegiance to the Old Gods;500;;H;17;Blackfathom Deeps;;
6563;The Essence of Aku'Mai;250;;H;17;Blackfathom Deeps;;
6562;Trouble in the Deeps;25;;H;17;Blackfathom Deeps;;
6921;Amongst the Ruins;500;;H;21;Blackfathom Deeps;;
4974;For The Horde!;500;;H;55;Blackrock Spire;;
6142;Clam Bait;250;;H;31;Desolace;;
6143;Other Fish to Fry;250;;H;32;Desolace;;
2161;A Peon's Burden;25;;H;1;Durotar;;
794;Burning Blade Medallion;500;;H;1;Durotar;;
788;Cutting Teeth;250;;H;1;Durotar;;
3083;Encrypted Tablet;75;;H;1;Durotar;;
3082;Etched Tablet;75;;H;1;Durotar;;
4402;Galgar's Cactus Apple Surprise;500;;;1;Durotar;;
3086;Glyphic Tablet;75;;H;1;Durotar;;
3085;Hallowed Tablet;75;;H;1;Durotar;;
805;Report to Sen'jin Village;75;;H;1;Durotar;;
3084;Rune-Inscribed Tablet;75;;H;1;Durotar;;
790;Sarkoth;250;;;1;Durotar;;
804;Sarkoth;25;;;1;Durotar;;
3065;Simple Tablet;75;;H;1;Durotar;;
789;Sting of the Scorpid;250;;H;1;Durotar;;
830;The Admiral's Orders;250;;H;1;Durotar;;
831;The Admiral's Orders;250;;H;1;Durotar;;
787;The New Horde;75;;;1;Durotar;;
1499;Vile Familiars;10;;H;1;Durotar;;
4641;Your Place In The World;75;;H;1;Durotar;;
792;Vile Familiars;350;;H;2;Durotar;;
825;From The Wreckage....;250;;H;3;Durotar;;
5441;Lazy Peons;350;;;3;Durotar;;
6394;Thazz'ril's Pick;350;;;3;Durotar;;
784;Vanquish the Betrayers;250;;H;3;Durotar;;
809;Ak'Zeloth;75;;H;4;Durotar;;
832;Burning Shadows;150;;H;4;Durotar;;
791;Carry Your Weight;250;;H;4;Durotar;;
806;Dark Storms;250;;H;4;Durotar;;
828;Margoz;10;;H;4;Durotar;;
808;Minshina's Skull;250;;H;4;Durotar;;
829;Neeru Fireblade;75;;H;4;Durotar;;
823;Report to Orgnil;75;;H;4;Durotar;;
827;Skull Rock;250;;H;4;Durotar;;
826;Zalazane;250;;H;4;Durotar;;
818;A Solvent Spirit;250;;H;5;Durotar;;
817;Practical Prey;250;;H;5;Durotar;;
786;Thwarting Kolkar Aggression;250;;H;5;Durotar;;
815;Break a Few Eggs;250;;H;6;Durotar;;
837;Encroachment;150;;H;6;Durotar;;
812;Need for a Cure;350;;H;7;Durotar;;
835;Securing the Lines;250;;;7;Durotar;;
834;Winds in the Desert;250;;;7;Durotar;;
816;Lost But Not Forgotten;250;;H;8;Durotar;;
840;Conscript of the Horde;75;;H;10;Durotar;;
842;Crossroads Conscription;250;;H;10;Durotar;;
1240;The Troll Witchdoctor;250;;H;30;Dustwallow Marsh;;
8479;Zul'Marosh;75;;H;8;Eversong Woods;;
3002;The Gordunni Orb;75;;H;38;Feralas;;
3125;Faerie Dragon Muisek;250;;H;40;Feralas;;
3124;Hippogryph Muisek;250;;H;40;Feralas;;
3127;Mountain Giant Muisek;250;;H;40;Feralas;;
3128;Natural Materials;250;;H;40;Feralas;;
3122;Return to Witch Doctor Uzer'i;25;;H;40;Feralas;;
3123;Testing the Vessel;250;;H;40;Feralas;;
3126;Treant Muisek;250;;H;40;Feralas;;
3129;Weapons of Spirit;250;;H;40;Feralas;;
676;The Hammer May Fall;250;;H;30;Hillsbrad Foothills;;
13768;A Blade Fit For A Champion;250;d;H;77;Icecrown;;
13693;A Valiant Of Sen'jin;10;;H;77;Icecrown;;
13771;A Valiant's Field Training;250;d;H;77;Icecrown;;
13769;A Worthy Weapon;250;d;H;77;Icecrown;;
13857;At The Enemy's Gates;250;d;H;77;Icecrown;;
13770;The Edge Of Winter;250;d;H;77;Icecrown;;
13772;The Grand Melee;250;d;H;77;Icecrown;;
13727;The Valiant's Challenge;250;;H;77;Icecrown;;
13719;The Valiant's Charge;250;;H;77;Icecrown;;
13708;Valiant Of Sen'jin;10;;H;77;Icecrown;;
7068;Shadowshard Fragments;500;;H;39;Maraudon;;
8816;One Commendation Signet;5;r;H;1;Orgrimmar;;21438x1
8844;One Commendation Signet;5;r;H;1;Orgrimmar;;21438x1
8824;Ten Commendation Signets;150;r;H;1;Orgrimmar;;21438x10
8845;Ten Commendation Signets;150;r;H;1;Orgrimmar;;21438x10
7833;A Donation of Wool;350;;H;12;Orgrimmar;;
7834;A Donation of Silk;350;;H;26;Orgrimmar;;
7835;A Donation of Mageweave;350;;H;40;Orgrimmar;;
4300;Bone-Bladed Weapons;250;;;48;Orgrimmar;;
7836;A Donation of Runecloth;350;;H;50;Orgrimmar;;
7837;Additional Runecloth;75;r;H;50;Orgrimmar;;14047x20
7783;The Lord of Blackrock;500;;H;60;Orgrimmar;;
7784;The Lord of Blackrock;500;;H;60;Orgrimmar;;
6461;Blood Feeders;250;;H;13;Stonetalon Mountains;;
1058;Jin'Zil's Forest Magic;250;;H;20;Stonetalon Mountains;;
584;Bloodscalp Clan Heads;250;;H;30;Stranglethorn Vale;;
596;Bloody Bone Necklaces;250;;H;30;Stranglethorn Vale;;
582;Headhunting;250;;H;30;Stranglethorn Vale;;
581;Hunt for Yenniku;250;;H;30;Stranglethorn Vale;;
592;Saving Yenniku;350;;H;30;Stranglethorn Vale;;
586;Speaking with Gan'zulah;250;;H;30;Stranglethorn Vale;;
585;Speaking with Nezzliok;150;;H;30;Stranglethorn Vale;;
598;Split Bone Necklace;250;;H;30;Stranglethorn Vale;;
588;The Fate of Yenniku;25;;H;30;Stranglethorn Vale;;
591;The Mind's Eye;250;;H;30;Stranglethorn Vale;;
589;The Singing Crystals;250;;H;30;Stranglethorn Vale;;
629;The Vile Reef;250;;H;30;Stranglethorn Vale;;
638;Trollbane;25;;H;32;Stranglethorn Vale;;
2936;The Spider God;500;;H;40;Tanaris;;
2748;A Fine Egg;10;r;;42;Tanaris;;8644x1
4509;Calm Before the Storm;10;;H;50;Tanaris;;
6385;Doras the Wind Rider Master;25;;H;10;The Barrens;;
6365;Meats to Orgrimmar;25;;H;10;The Barrens;;
6386;Return to the Crossroads.;350;;H;10;The Barrens;;
6384;Ride to Orgrimmar;75;;H;10;The Barrens;;
1060;Letter to Jin'Zil;250;;H;15;The Barrens;;
868;Egg Hunt;250;;H;17;The Barrens;;
2932;Grim Message;250;;;35;The Hinterlands;;
2935;Consult Master Gadrin;150;;H;40;The Hinterlands;;
2742;Rin'ji is Trapped!;250;;H;42;The Hinterlands;;
1148;Parts of the Swarm;250;;H;28;Thousand Needles;;
969;Luck Be With You;250;;;55;Winterspring;;
9773;No More Mushrooms!;250;;H;58;Zangarmarsh;;
10117;Wanted: Chieftain Mummaki;250;;H;58;Zangarmarsh;;
9771;Searching for Scout Jyoba;250;;;59;Zangarmarsh;;
9774;Thick Hydra Scales;250;;;59;Zangarmarsh;;
9899;A Job Undone;250;;;60;Zangarmarsh;;
9847;A Spirit Ally?;250;;;60;Zangarmarsh;;
9772;Jyoba's Report;250;;;60;Zangarmarsh;;
9770;Menacing Marshfangs;250;;;60;Zangarmarsh;;
9898;Nothin' Says Lovin' Like a Big Stinger;250;;;60;Zangarmarsh;;
9846;Spirits of the Feralfen;250;;H;60;Zangarmarsh;;
9769;There's No Explanation for Fashion;250;;;60;Zangarmarsh;;
9828;Withered Basidium;250;;H;60;Zangarmarsh;;
9845;Angling to Beat the Competition;250;;H;62;Zangarmarsh;;
9814;Burstcap Mushrooms, Mon!;250;;;62;Zangarmarsh;;
9816;Have You Ever Seen One of These?;250;;;62;Zangarmarsh;;
9822;Impending Attack;250;;;62;Zangarmarsh;;
10118;Message to the Daggerfen;250;;;62;Zangarmarsh;;
9904;Pursuing Terrorclaw;250;;H;62;Zangarmarsh;;
9841;Stinging the Stingers;250;;;62;Zangarmarsh;;
9903;The Biggest of Them All;250;;H;62;Zangarmarsh;;
9842;The Sharpest Blades;250;;;62;Zangarmarsh;;
9823;Us or Them;250;;;62;Zangarmarsh;;]],
		rewards = { [8] = { 46760 } },
	},
	["Darnassus"] = {
		quests = [[
1008;The Zoram Strand;250;;A;14;Ashenvale;;
1070;On Guard in Stonetalon;75;;A;17;Ashenvale;;
1025;An Aggressive Defense;250;;A;18;Ashenvale;;
1054;Culling the Threat;250;;A;18;Ashenvale;;
1056;Journey to Stonetalon Peak;75;;A;18;Ashenvale;;
10752;Onward to Ashenvale;150;;A;18;Ashenvale;;
1134;Pridewings of Stonetalon;250;;A;18;Ashenvale;;
991;Raene's Cleansing;250;;A;18;Ashenvale;;
1023;Raene's Cleansing;150;;A;18;Ashenvale;;
1024;Raene's Cleansing;75;;A;18;Ashenvale;;
1026;Raene's Cleansing;250;;A;18;Ashenvale;;
1027;Raene's Cleansing;250;;A;18;Ashenvale;;
1028;Raene's Cleansing;150;;A;18;Ashenvale;;
1029;Raene's Cleansing;25;;A;18;Ashenvale;;
1030;Raene's Cleansing;150;;A;18;Ashenvale;;
1045;Raene's Cleansing;250;;A;18;Ashenvale;;
1046;Raene's Cleansing;350;;A;18;Ashenvale;;
1055;Raene's Cleansing;25;;A;18;Ashenvale;;
976;Supplies to Auberdine;500;;A;19;Ashenvale;;
1007;The Ancient Statuette;150;;A;19;Ashenvale;;
1010;Bathran's Hair;75;;A;20;Ashenvale;;
1016;Elemental Bracers;250;;A;20;Ashenvale;;
1033;Elune's Tear;250;;A;20;Ashenvale;;
1035;Fallen Sky Lake;350;;A;20;Ashenvale;;
1017;Mage Summoner;350;;A;20;Ashenvale;;
1020;Orendil's Cure;350;;A;20;Ashenvale;;
1009;Ruuzel;350;;A;20;Ashenvale;;
1034;The Ruins of Stardust;250;;A;20;Ashenvale;;
9519;The Lost Chalice;250;;A;23;Ashenvale;;
9517;A Shameful Waste;250;;A;24;Ashenvale;;
9518;Agents of Destruction;250;;A;24;Ashenvale;;
1011;Forsaken Diseases;250;;A;24;Ashenvale;;
1012;Insane Druids;350;;A;24;Ashenvale;;
4581;Kayneth Stillwind;25;;A;24;Ashenvale;;
1044;Answered Questions;350;;A;25;Ashenvale;;
1039;The Barrens Port;75;;A;25;Ashenvale;;
1022;The Howling Vale;250;;A;25;Ashenvale;;
1037;Velinde Starsong;25;;A;25;Ashenvale;;
1038;Velinde's Effects;25;;A;25;Ashenvale;;
1032;Satyr Slaying!;250;;A;26;Ashenvale;;
1031;The Branch of Cenarius;250;;A;26;Ashenvale;;
1021;Vile Satyr! Dryads in Danger!;250;;A;26;Ashenvale;;
9526;Reclaiming Felfire Hill;250;;A;27;Ashenvale;;
9528;A Cry For Help;250;;A;6;Azuremyst Isle;;
9527;All That Remains;250;;A;6;Azuremyst Isle;;
9513;Reclaiming the Ruins;250;;A;6;Azuremyst Isle;;
9514;Rune Covered Tablet;10;;A;6;Azuremyst Isle;;
9515;Warlord Sriss'tiz;500;;A;6;Azuremyst Isle;;
1200;Blackfathom Villainy;500;;A;18;Blackfathom Deeps;;
1198;In Search of Thaelrid;500;;A;18;Blackfathom Deeps;;
1275;Researching the Corruption;250;;A;18;Blackfathom Deeps;;
1199;Twilight Falls;500;;A;20;Blackfathom Deeps;;
4701;Put Her Down;500;;;55;Blackrock Spire;;
9550;A Map to Where?;250;;A;13;Bloodmyst Isle;;
9561;Nolkai's Words;250;;A;13;Bloodmyst Isle;;
9632;Newfound Allies;75;;A;15;Bloodmyst Isle;;
9687;Restoring Sanctity;250;;A;15;Bloodmyst Isle;;
9633;The Way to Auberdine;250;;A;15;Bloodmyst Isle;;
9688;Into the Dream;250;;A;16;Bloodmyst Isle;;
9689;Razormaw;500;;A;19;Bloodmyst Isle;;
954;Bashal'Aran;150;;;7;Darkshore;;
955;Bashal'Aran;250;;;7;Darkshore;;
956;Bashal'Aran;250;;;7;Darkshore;;
957;Bashal'Aran;150;;;7;Darkshore;;
2178;Easy Strider Living;250;;;9;Darkshore;;
953;The Fall of Ameth'Aran;250;;;9;Darkshore;;
958;Tools of the Highborne;250;;;9;Darkshore;;
4740;WANTED: Murkdeep!;350;;;9;Darkshore;;
986;A Lost Master;250;;;10;Darkshore;;
993;A Lost Master;75;;;10;Darkshore;;
2138;Cleansing of the Infected;250;;;10;Darkshore;;
994;Escape Through Force;250;;;10;Darkshore;;
995;Escape Through Stealth;75;;;10;Darkshore;;
6342;Flight to Auberdine;75;;A;10;Darkshore;;
984;How Big a Threat?;150;;;10;Darkshore;;
985;How Big a Threat?;250;;;10;Darkshore;;
5713;One Shot.  One Kill.;250;;;10;Darkshore;;
2118;Plagued Lands;250;;;10;Darkshore;;
6343;Return to Nessa;350;;A;10;Darkshore;;
2139;Tharnariun's Hope;250;;;10;Darkshore;;
6341;The Bounty of Teldrassil;25;;A;10;Darkshore;;
968;The Powers Below;350;;;10;Darkshore;;
945;Therylune's Escape;250;;;10;Darkshore;;
4723;Beached Sea Creature;75;;A;11;Darkshore;;
4722;Beached Sea Turtle;75;;A;11;Darkshore;;
963;For Love Eternal;150;;;11;Darkshore;;
4762;The Cliffspring River;150;;;11;Darkshore;;
4761;Thundris Windweaver;10;;;11;Darkshore;;
3524;Washed Ashore;150;;;11;Darkshore;;
4681;Washed Ashore;250;;;11;Darkshore;;
4812;As Water Cascades;75;;A;12;Darkshore;;
4728;Beached Sea Creature;75;;A;12;Darkshore;;
4730;Beached Sea Creature;75;;A;12;Darkshore;;
4725;Beached Sea Turtle;75;;A;12;Darkshore;;
4727;Beached Sea Turtle;75;;A;12;Darkshore;;
947;Cave Mushrooms;250;;;12;Darkshore;;
951;Mathystra Relics;350;;;12;Darkshore;;
948;Onu;75;;;12;Darkshore;;
950;Return to Onu;150;;;12;Darkshore;;
4813;The Fragments Within;250;;;12;Darkshore;;
944;The Master's Glaive;75;;;12;Darkshore;;
4811;The Red Crystal;75;;A;12;Darkshore;;
4733;Beached Sea Creature;75;;A;13;Darkshore;;
4731;Beached Sea Turtle;75;;A;13;Darkshore;;
4732;Beached Sea Turtle;75;;A;13;Darkshore;;
982;Deep Ocean, Vast Sea;250;;;13;Darkshore;;
965;The Tower of Althalaxx;75;;;13;Darkshore;;
966;The Tower of Althalaxx;250;;;13;Darkshore;;
967;The Tower of Althalaxx;150;;;13;Darkshore;;
970;The Tower of Althalaxx;250;;;13;Darkshore;;
973;The Tower of Althalaxx;250;;;13;Darkshore;;
981;The Tower of Althalaxx;250;;;13;Darkshore;;
1140;The Tower of Althalaxx;250;;;13;Darkshore;;
1143;The Tower of Althalaxx;250;;;13;Darkshore;;
1167;The Tower of Althalaxx;25;;;13;Darkshore;;
4763;The Blackwood Corrupted;350;;;15;Darkshore;;
5321;The Sleeper Has Awakened;250;;;17;Darkshore;;
14054;Easy As Pie;150;d;A;1;Darnassus;;
2520;Sathrah's Sacrifice;250;;A;5;Darnassus;;
2518;Tears of the Moon;350;;A;5;Darnassus;;
2519;The Temple of the Moon;10;;A;5;Darnassus;;
952;Grove of the Ancients;250;;;6;Darnassus;;
1582;Moonglow Vest;250;;A;8;Darnassus;;
6344;Nessa Shadowsong;25;;A;10;Darnassus;;
10352;A Donation of Wool;350;;A;12;Darnassus;;
10354;A Donation of Silk;350;;A;26;Darnassus;;
7799;A Donation of Mageweave;350;;A;40;Darnassus;;
3763;Assisting Arch Druid Staghelm;10;;A;47;Darnassus;;
3781;Morrowgrain Research;10;;A;47;Darnassus;;
3785;Morrowgrain Research;250;r;A;47;Darnassus;;11040x10
3803;Morrowgrain to Darnassus;75;r;A;47;Darnassus;;11040x10
3764;Un'Goro Soil;250;;A;47;Darnassus;;
7800;A Donation of Runecloth;350;;A;50;Darnassus;;
7801;Additional Runecloth;75;r;A;50;Darnassus;;14047x20
4493;March of the Silithid;10;;;50;Darnassus;;
6761;The New Frontier;10;;A;54;Darnassus;;
1440;Return to Vahlarriel;350;;A;30;Desolace;;
1439;Search for Tyranis;250;;A;30;Desolace;;
1437;Vahlarriel's Search;150;;A;30;Desolace;;
1438;Vahlarriel's Search;250;;A;30;Desolace;;
1465;Vahlarriel's Search;150;;A;30;Desolace;;
5249;To Winterspring!;10;;A;53;Felwood;;
4298;Becoming a Parent;25;;A;37;Feralas;;
3842;A Short Incubation;75;;A;38;Feralas;;
3841;An Orphan Looking For a Home;25;;A;38;Feralas;;
2970;Doling Justice;150;;A;38;Feralas;;
2972;Doling Justice;350;;A;38;Feralas;;
4297;Food for Baby;250;;A;38;Feralas;;
2969;Freedom for All Creatures;150;;A;38;Feralas;;
3843;The Newest Member of the Family;250;;A;38;Feralas;;
2982;The High Wilderness;250;;A;39;Feralas;;
2870;Against Lord Shalzaru;150;;A;40;Feralas;;
2869;Against the Hatecrest;150;;A;40;Feralas;;
3130;Against the Hatecrest;25;;A;40;Feralas;;
2871;Delivering the Relic;250;;A;40;Feralas;;
4265;Freed from the Hive;250;;A;40;Feralas;;
7733;Improved Quality;250;;A;40;Feralas;;
7735;Pristine Yeti Hide;250;r;A;40;Feralas;;18969x1
2867;Return to Feathermoon Stronghold;75;;A;40;Feralas;;
4281;Thalanaar Delivery;150;;A;40;Feralas;;
2821;The Mark of Quality;250;;A;40;Feralas;;
4125;The Missing Courier;150;;A;40;Feralas;;
2866;The Ruins of Solarsal;150;;A;40;Feralas;;
4131;The Woodpaw Gnolls;150;;A;40;Feralas;;
4135;The Writhing Deep;150;;A;40;Feralas;;
2940;Feralas: A History;25;;A;42;Feralas;;
2939;In Search of Knowledge;25;;A;42;Feralas;;
2943;Return to Troyas;150;;A;42;Feralas;;
2942;The Morrow Stone;250;;A;42;Feralas;;
2879;The Stave of Equinex;250;;A;42;Feralas;;
2944;The Super Snapper FX;250;;A;42;Feralas;;
3788;Jonespyre's Request;25;;A;47;Feralas;;
3792;Morrowgrain to Feathermoon Stronghold;25;r;A;47;Feralas;;11040x5
3791;The Mystery of Morrowgrain;250;;A;47;Feralas;;
13757;A Blade Fit For A Champion;250;d;A;77;Icecrown;;
13689;A Valiant Of Darnassus;10;;A;77;Icecrown;;
13760;A Valiant's Field Training;250;d;A;77;Icecrown;;
13758;A Worthy Weapon;250;d;A;77;Icecrown;;
13855;At The Enemy's Gates;250;d;A;77;Icecrown;;
13759;The Edge Of Winter;250;d;A;77;Icecrown;;
13761;The Grand Melee;250;d;A;77;Icecrown;;
13725;The Valiant's Challenge;250;;A;77;Icecrown;;
13717;The Valiant's Charge;250;;A;77;Icecrown;;
13706;Valiant Of Darnassus;10;;A;77;Icecrown;;
8811;One Commendation Signet;5;r;A;1;Ironforge;;21436x1
8819;Ten Commendation Signets;150;r;A;1;Ironforge;;21436x10
3790;Assisting Arch Druid Staghelm;10;;A;47;Ironforge;;
3378;Prayer to Elune;350;;A;40;Searing Gorge;;
1091;Kaela's Update;25;;A;17;Stonetalon Mountains;;
1082;Update for Sentinel Thenysil;75;;A;17;Stonetalon Mountains;;
1083;Enraged Spirits;250;;A;20;Stonetalon Mountains;;
1057;Reclaiming the Charred Vale;250;;A;20;Stonetalon Mountains;;
1059;Reclaiming the Charred Vale;250;;A;20;Stonetalon Mountains;;
1084;Wounded Ancients;250;;A;22;Stonetalon Mountains;;
14035;Slow-roasted Turkey;75;;A;1;Stormwind City;Pilgrim's Bounty;
14030;They're Ravenous In Darnassus;75;;A;1;Stormwind City;Pilgrim's Bounty;
3765;The Corruption Abroad;150;;A;18;Stormwind City;;
3789;Assisting Arch Druid Staghelm;10;;A;47;Stormwind City;;
3787;Jonespyre's Request;25;;;47;Stormwind City;;
7781;The Lord of Blackrock;500;;A;60;Stormwind City;;
7782;The Lord of Blackrock;500;;A;60;Stormwind City;;
2750;A Bad Egg;10;r;;42;Tanaris;;8646x1
2748;A Fine Egg;10;r;;42;Tanaris;;8644x1
2747;An Extraordinary Egg;10;r;;42;Tanaris;;8643x1
2749;An Ordinary Egg;10;r;;42;Tanaris;;8645x1
2741;The Super Egg-O-Matic;250;;;42;Tanaris;;
4508;Calm Before the Storm;25;;A;50;Tanaris;;
921;Crown of the Earth;150;;;1;Teldrassil;;
928;Crown of the Earth;75;;;1;Teldrassil;;
929;Crown of the Earth;250;;;1;Teldrassil;;
933;Crown of the Earth;250;;;1;Teldrassil;;
935;Crown of the Earth;350;;;1;Teldrassil;;
7383;Crown of the Earth;150;;;1;Teldrassil;;
2159;Dolanaar Delivery;25;;A;1;Teldrassil;;
3118;Encrypted Sigil;75;;A;1;Teldrassil;;
3117;Etched Sigil;75;;A;1;Teldrassil;;
2459;Ferocitas the Dream Eater;350;;;1;Teldrassil;;
3119;Hallowed Sigil;75;;A;1;Teldrassil;;
4161;Recipe of the Kaldorei;250;;;1;Teldrassil;;
3116;Simple Sigil;75;;A;1;Teldrassil;;
920;Tenaron's Summons;10;;;1;Teldrassil;;
456;The Balance of Nature;250;;;1;Teldrassil;;
457;The Balance of Nature;250;;;1;Teldrassil;;
2438;The Emerald Dreamcatcher;150;;;1;Teldrassil;;
458;The Woodland Protector;75;;;1;Teldrassil;;
459;The Woodland Protector;250;;;1;Teldrassil;;
3120;Verdant Sigil;75;;A;1;Teldrassil;;
917;Webwood Egg;350;;;1;Teldrassil;;
3519;A Friend in Need;25;;;2;Teldrassil;;
4495;A Good Friend;150;;;2;Teldrassil;;
3521;Iverron's Antidote;250;;;2;Teldrassil;;
3522;Iverron's Antidote;350;;;2;Teldrassil;;
2561;Druid of the Claw;350;;;3;Teldrassil;;
2541;The Sleeping Druid;250;;;3;Teldrassil;;
916;Webwood Venom;250;;;3;Teldrassil;;
475;A Troubling Breeze;75;;A;4;Teldrassil;;
997;Denalan's Earth;75;;;4;Teldrassil;;
1581;Elixirs for the Bladeleafs;250;;A;4;Teldrassil;;
476;Gnarlpine Corruption;250;;;4;Teldrassil;;
2499;Oakenscowl;250;;;4;Teldrassil;;
922;Rellian Greenspyre;75;;;4;Teldrassil;;
2498;Return to Denalan;10;;;4;Teldrassil;;
489;Seek Redemption!;500;;;4;Teldrassil;;
930;The Glowing Fruit;250;;A;4;Teldrassil;;
483;The Relics of Wakening;250;;;4;Teldrassil;;
931;The Shimmering Frond;250;;A;4;Teldrassil;;
2399;The Sprouted Fronds;10;;;4;Teldrassil;;
918;Timberling Seeds;250;;;4;Teldrassil;;
919;Timberling Sprouts;350;;;4;Teldrassil;;
923;Tumors;350;;;4;Teldrassil;;
932;Twisted Hatred;250;;;4;Teldrassil;;
486;Ursal the Mauler;350;;;4;Teldrassil;;
927;The Moss-twined Heart;75;;;5;Teldrassil;;
487;The Road to Darnassus;250;;;5;Teldrassil;;
940;Teldrassil;75;;;6;Teldrassil;;
937;The Enchanted Glade;75;;;6;Teldrassil;;
938;Mist;250;;;7;Teldrassil;;
941;Planting the Heart;250;;A;9;Teldrassil;;
3661;Favored of Elune?;250;;A;42;Teldrassil;;
979;Find Ranshalla;75;;A;52;Teldrassil;;
978;Moontouched Wildkin;250;;A;52;Teldrassil;;
5250;Starfall;10;;A;53;Teldrassil;;
3370;In Nightmares;250;;A;10;The Barrens;;
1142;Mortality Wanes;500;;A;25;The Barrens;;
10520;Assisting Arch Druid Staghelm;10;;A;47;The Exodar;;
4986;Glyphed Oaken Branch;250;;A;51;Western Plaguelands;;
4901;Guardians of the Altar;150;;A;52;Winterspring;;]],
		rewards = { [8] = { 46759 } },
	},
	["Everlook"] = {
		quests = [[
4808;Felnok Steelspring;75;;;50;Burning Steppes;;
9266;Making Amends;500;r;;40;Stranglethorn Vale;;14047x40,3857x4
4809;Chillwind Horns;250;;;50;Winterspring;;
6030;Duke Nicholas Zverenhoff;75;;;50;Winterspring;;
6028;The Everlook Report;75;;A;50;Winterspring;;
6029;The Everlook Report;75;;H;50;Winterspring;;
4842;Strange Sources;250;;;51;Winterspring;;
977;Are We There, Yeti?;150;;;52;Winterspring;;
3783;Are We There, Yeti?;150;;;52;Winterspring;;
5163;Are We There, Yeti?;350;;;52;Winterspring;;
5084;Falling to Corruption;150;;;52;Winterspring;;
5121;High Chief Winterfall;350;;;52;Winterspring;;
5085;Mystery Goo;150;;;52;Winterspring;;
5123;The Final Piece;75;;;52;Winterspring;;
5082;Threat of the Winterfall;250;;;52;Winterspring;;
5086;Toxic Horrors;250;;;52;Winterspring;;
5083;Winterfall Firewater;75;;;52;Winterspring;;
5087;Winterfall Runners;250;;;52;Winterspring;;
5128;Words of the High Chief;250;;;52;Winterspring;;]],
	},
	["Exodar"] = {
		quests = [[
9432;Travel to Astranaar;75;;A;18;Ashenvale;;
9533;A Helping Hand;25;;A;22;Ashenvale;;
9516;Destroy the Legion;250;;A;27;Ashenvale;;
9520;Diabolical Plans;75;;A;27;Ashenvale;;
9522;Never Again!;350;;A;27;Ashenvale;;
9799;Botanical Legwork;250;;A;1;Azuremyst Isle;;
9371;Botanist Taerix;25;;A;1;Azuremyst Isle;;
9294;Healing the Lake;250;;A;1;Azuremyst Isle;;
9288;Hunter Training;75;;A;1;Azuremyst Isle;;
9290;Mage Training;75;;A;1;Azuremyst Isle;;
9287;Paladin Training;75;;A;1;Azuremyst Isle;;
9291;Priest Training;75;;A;1;Azuremyst Isle;;
9280;Replenishing the Healing Crystals;250;;A;1;Azuremyst Isle;;
9369;Replenishing the Healing Crystals;250;;A;1;Azuremyst Isle;;
9283;Rescue the Survivors!;350;;A;1;Azuremyst Isle;;
9421;Shaman Training;75;;A;1;Azuremyst Isle;;
10303;The Blood Elves;250;;A;1;Azuremyst Isle;;
9409;Urgent Delivery!;25;;;1;Azuremyst Isle;;
10304;Vindicator Aldar;75;;;1;Azuremyst Isle;;
10302;Volatile Mutations;250;;A;1;Azuremyst Isle;;
9289;Warrior Training;75;;;1;Azuremyst Isle;;
9293;What Must Be Done...;250;;A;1;Azuremyst Isle;;
9314;Word from Azure Watch;25;;A;1;Azuremyst Isle;;
9279;You Survived!;75;;A;1;Azuremyst Isle;;
9798;Blood Elf Plans;250;;A;2;Azuremyst Isle;;
9311;Blood Elf Spy;500;;A;2;Azuremyst Isle;;
9303;Inoculation;350;;A;2;Azuremyst Isle;;
9305;Spare Parts;250;;A;2;Azuremyst Isle;;
9309;The Missing Scout;25;;A;2;Azuremyst Isle;;
9313;Travel to Azure Watch;350;;A;2;Azuremyst Isle;;
9312;The Emitter;25;;A;3;Azuremyst Isle;;
9453;Find Acteon!;10;;A;4;Azuremyst Isle;;
9463;Medicinal Purpose;250;;A;4;Azuremyst Isle;;
9452;Red Snapper - Very Tasty!;250;;A;4;Azuremyst Isle;;
9454;The Great Moongraze Hunt;150;;A;4;Azuremyst Isle;;
10324;The Great Moongraze Hunt;150;;A;4;Azuremyst Isle;;
9612;A Hearty Thanks!;350;;A;5;Azuremyst Isle;;
9506;A Small Start;250;;A;5;Azuremyst Isle;;
9473;An Alternative Alternative;250;;A;5;Azuremyst Isle;;
9616;Bandits!;250;;A;5;Azuremyst Isle;;
9512;Cookie's Jumbo Gumbo;150;;A;5;Azuremyst Isle;;
9602;Deliver Them From Evil...;250;;A;5;Azuremyst Isle;;
9530;I've Got a Plant;150;;A;5;Azuremyst Isle;;
9456;Nightstalker Clean Up, Isle 2...;250;;A;5;Azuremyst Isle;;
9537;Show Gnomercy;500;;A;5;Azuremyst Isle;;
9455;Strange Findings;150;;A;5;Azuremyst Isle;;
9505;The Prophecy of Velen;150;;A;5;Azuremyst Isle;;
9531;Tree's Company;250;;A;5;Azuremyst Isle;;
9528;A Cry For Help;150;;A;6;Azuremyst Isle;;
9527;All That Remains;150;;A;6;Azuremyst Isle;;
9523;Precious and Fragile Things Need Special Handling;150;;A;6;Azuremyst Isle;;
9513;Reclaiming the Ruins;150;;A;6;Azuremyst Isle;;
9514;Rune Covered Tablet;10;;A;6;Azuremyst Isle;;
9515;Warlord Sriss'tiz;250;;A;6;Azuremyst Isle;;
9559;Stillpine Hold;25;;A;7;Azuremyst Isle;;
9622;Warn Your People;250;;A;7;Azuremyst Isle;;
9544;The Prophecy of Akida;500;;A;8;Azuremyst Isle;;
9623;Coming of Age;10;;A;10;Azuremyst Isle;;
9625;Elekks Are Serious Business;25;;A;10;Azuremyst Isle;;
9582;Strength of One;250;;A;10;Azuremyst Isle;;
9634;Alien Predators;250;;A;8;Bloodmyst Isle;;
9624;A Favorite Treat;250;;A;9;Bloodmyst Isle;;
9576;Cruelfin's Necklace;250;;A;9;Bloodmyst Isle;;
9646;WANTED: Deathclaw;250;;A;9;Bloodmyst Isle;;
9603;Beds, Bandages, and Beyond;75;;A;10;Bloodmyst Isle;;
9694;Blood Watch;250;;A;10;Bloodmyst Isle;;
9629;Catch and Release;250;;A;10;Bloodmyst Isle;;
9666;Declaration of Power;250;;A;10;Bloodmyst Isle;;
9605;Hippogryph Master Stephanos;75;;A;10;Bloodmyst Isle;;
9581;Learning from the Crystals;250;;A;10;Bloodmyst Isle;;
9648;Mac'Aree Mushroom Menagerie;250;;A;10;Bloodmyst Isle;;
9604;On the Wings of a Hippogryph;75;;A;10;Bloodmyst Isle;;
9668;Report to Exarch Admetius;10;;A;10;Bloodmyst Isle;;
9606;Return to Topher Loaal;250;;A;10;Bloodmyst Isle;;
9628;Salvaging the Data;250;;A;10;Bloodmyst Isle;;
9667;Saving Princess Stillpine;250;;A;10;Bloodmyst Isle;;
9594;Signs of the Legion;250;;A;10;Bloodmyst Isle;;
9585;The Final Sample;250;;A;10;Bloodmyst Isle;;
9663;The Kessel Run;250;;A;10;Bloodmyst Isle;;
9620;The Missing Survey Team;150;;A;10;Bloodmyst Isle;;
9584;The Second Sample;250;;A;10;Bloodmyst Isle;;
9574;Victims of Corruption;250;;A;10;Bloodmyst Isle;;
9693;What Argus Means to Me;10;;A;10;Bloodmyst Isle;;
9569;Containing the Threat;250;;A;13;Bloodmyst Isle;;
9557;Deciphering the Book;250;;A;13;Bloodmyst Isle;;
9641;Irradiated Crystal Shards;250;;A;13;Bloodmyst Isle;;
9567;Know Thine Enemy;250;;A;13;Bloodmyst Isle;;
9698;Audience with the Prophet;250;;A;14;Bloodmyst Isle;;
9643;Constrictor Vines;250;;A;14;Bloodmyst Isle;;
9647;Culling the Flutterers;250;;A;14;Bloodmyst Isle;;
9700;I Shoot Magic Into the Darkness;250;;A;14;Bloodmyst Isle;;
9779;Intercepting the Message;250;;A;14;Bloodmyst Isle;;
9580;The Bear Necessities;250;;A;14;Bloodmyst Isle;;
9696;Translations...;10;;A;14;Bloodmyst Isle;;
9699;Truth or Fiction;25;;A;14;Bloodmyst Isle;;
9579;Galaen's Fate;250;;A;15;Bloodmyst Isle;;
9706;Galaen's Journal - The Fate of Vindicator Saruan;150;;A;15;Bloodmyst Isle;;
9711;Matis the Cruel;250;;A;15;Bloodmyst Isle;;
9578;Searching for Galaen;250;;A;15;Bloodmyst Isle;;
9703;The Cryo-Core;250;;A;15;Bloodmyst Isle;;
9649;Ysera's Tears;250;;A;15;Bloodmyst Isle;;
9741;Critters of the Void;150;;A;16;Bloodmyst Isle;;
10065;Cutting a Path;250;;A;16;Bloodmyst Isle;;
9748;Don't Drink the Water;250;;A;16;Bloodmyst Isle;;
10067;Fouled Water Spirits;250;;A;16;Bloodmyst Isle;;
9746;Limits of Physical Exhaustion;250;;A;16;Bloodmyst Isle;;
10066;Oh, the Tangled Webs They Weave;250;;A;16;Bloodmyst Isle;;
9669;The Missing Expedition;250;;A;16;Bloodmyst Isle;;
9740;The Sun Gate;250;;A;16;Bloodmyst Isle;;
9670;They're Alive! Maybe...;250;;A;16;Bloodmyst Isle;;
9761;Clearing the Way;350;;A;18;Bloodmyst Isle;;
9759;Ending Their World;500;;A;18;Bloodmyst Isle;;
9762;The Unwritten Prophecy;500;;A;18;Bloodmyst Isle;;
9760;Vindicator's Rest;25;;A;18;Bloodmyst Isle;;
9756;What We Don't Know...;150;;A;18;Bloodmyst Isle;;
9753;What We Know...;10;;A;18;Bloodmyst Isle;;
9429;Travel to Darkshire;75;;A;18;Duskwood;;
11440;Fire Brigade Practice;75;;;1;Elwynn Forest;Hallow's End;
10047;The Path of Glory;250;;A;58;Hellfire Peninsula;;
9543;Atonement;10;;A;60;Hellfire Peninsula;;
9427;Cleansing the Waters;250;;A;60;Hellfire Peninsula;;
9399;Cruel Taskmasters;250;;A;60;Hellfire Peninsula;;
9398;Deadly Predators;250;;A;60;Hellfire Peninsula;;
9390;In Search of Sedai;25;;A;60;Hellfire Peninsula;;
9423;Return to Obadei;25;;A;60;Hellfire Peninsula;;
9430;Sha'naar Relics;250;;A;60;Hellfire Peninsula;;
9426;The Pools of Aggonar;250;;A;60;Hellfire Peninsula;;
9490;The Rock Flayer Matriarch;350;;A;60;Hellfire Peninsula;;
9545;The Seer's Relic;350;;A;60;Hellfire Peninsula;;
9383;An Ambitious Plan;250;;A;61;Hellfire Peninsula;;
9435;Missing Crystals;250;;A;25;Hillsbrad Foothills;;
13752;A Blade Fit For A Champion;250;d;A;77;Icecrown;;
13690;A Valiant Of The Exodar;10;;A;77;Icecrown;;
13755;A Valiant's Field Training;250;d;A;77;Icecrown;;
13753;A Worthy Weapon;250;d;A;77;Icecrown;;
13854;At The Enemy's Gates;250;d;A;77;Icecrown;;
13754;The Edge Of Winter;250;d;A;77;Icecrown;;
13756;The Grand Melee;250;d;A;77;Icecrown;;
13724;The Valiant's Challenge;250;;A;77;Icecrown;;
13716;The Valiant's Charge;250;;A;77;Icecrown;;
13705;Valiant Of The Exodar;10;;A;77;Icecrown;;
7781;The Lord of Blackrock;500;;A;60;Stormwind City;;
7782;The Lord of Blackrock;500;;A;60;Stormwind City;;
9448;Mercy for the Cursed;250;;;35;Swamp of Sorrows;;
9610;Pool of Tears;350;;A;38;Swamp of Sorrows;;
7792;A Donation of Wool;350;;A;12;The Exodar;;
7798;A Donation of Silk;350;;A;26;The Exodar;;
10356;A Donation of Mageweave;350;;A;40;The Exodar;;
10357;A Donation of Runecloth;350;;A;50;The Exodar;;
10358;Additional Runecloth;75;r;A;50;The Exodar;;14047x20
9471;Preying on the Predators;250;;A;40;The Hinterlands;;
9470;A Gesture of Goodwill;250;;;42;The Hinterlands;;
9475;Reclaiming the Eggs;250;;A;42;The Hinterlands;;
9474;The Mark of the Lightbringer;250;;A;55;Western Plaguelands;;
9446;Tomb of the Lightbringer;350;;A;55;Western Plaguelands;;
9783;An Unnatural Drought;250;;;60;Zangarmarsh;;
9790;Diaphanous Wings;250;;;60;Zangarmarsh;;
9777;Fulgor Spores;250;;;60;Zangarmarsh;;
9801;Gathering the Reagents;250;;;60;Zangarmarsh;;
9787;Idols of the Feralfen;250;;;60;Zangarmarsh;;
9791;Menacing Marshfangs;250;;A;60;Zangarmarsh;;
9803;Messenger to the Feralfen;250;;;60;Zangarmarsh;;
9786;The Boha'mu Ruins;250;;;60;Zangarmarsh;;
9782;The Dead Mire;250;;;60;Zangarmarsh;;
9781;Too Many Mouths to Feed;250;;;60;Zangarmarsh;;
9780;Umbrafen Eel Filets;250;;A;60;Zangarmarsh;;
9827;Withered Basidium;250;;A;60;Zangarmarsh;;
10355;Withered Flesh;250;;;60;Zangarmarsh;;]],
		rewards = { [8] = { 46756 } },
	},
	["Explorers' League"] = {
		quests = [[
11218;Danger! Explosives!;250;;A;68;Howling Fjord;;
11468;Falcon Versus Hawk;250;;A;68;Howling Fjord;;
11489;Iron Rune Constructs and You: Collecting Data;10;;A;68;Howling Fjord;;
11485;Iron Rune Constructs and You: Rocket Jumping;10;;A;68;Howling Fjord;;
11491;Iron Rune Constructs and You: The Bluff;10;;A;68;Howling Fjord;;
11240;Leader of the Deranged;250;;A;68;Howling Fjord;;
11494;Lightning Infused Relics;350;;A;68;Howling Fjord;;
11501;News From the East;10;;A;68;Howling Fjord;;
11477;Out of My Element?;250;;A;68;Howling Fjord;;
11478;Outpost Over Yonder...;25;;A;68;Howling Fjord;;
11474;Problems on the High Bluff;10;;A;68;Howling Fjord;;
11224;Send Them Packing;250;;A;68;Howling Fjord;;
11495;The Delicate Sound of Thunder;350;;A;68;Howling Fjord;;
11465;The Ransacked Caravan;250;;A;68;Howling Fjord;;
11470;There Exists No Honor Among Birds;350;;A;68;Howling Fjord;;
11475;Tools to Get the Job Done;250;;A;68;Howling Fjord;;
11483;We Can Rebuild It;250;;A;68;Howling Fjord;;
11484;We Have the Technology;250;;A;68;Howling Fjord;;
11394;And You Thought Murlocs Smelled Bad!;250;;A;69;Howling Fjord;;
11396;Bring Down Those Shields;350;;A;69;Howling Fjord;;
11390;I've Got a Flying Machine!;250;;A;69;Howling Fjord;;
11395;It's a Scourge Device;10;;A;69;Howling Fjord;;
11349;Mastering the Runes;250;;A;69;Howling Fjord;;
11175;My Daughter;10;;A;69;Howling Fjord;;
11176;See to the Operations;10;;A;69;Howling Fjord;;
11391;Steel Gate Patrol;250;d;A;69;Howling Fjord;;
11346;The Book of Runes;250;;A;69;Howling Fjord;;
11348;The Rune of Command;250;;A;69;Howling Fjord;;
11393;Where is Explorer Jaren?;10;;A;69;Howling Fjord;;
11189;One Last Time;250;;;70;Howling Fjord;;
12870;Ancient Relics;250;;A;77;The Storm Peaks;;
12872;Norgannon's Shell;250;;A;77;The Storm Peaks;;
12855;Sniffing Out the Perpetrator;250;;A;77;The Storm Peaks;;
12973;The Brothers Bronzebeard;500;;A;77;The Storm Peaks;;
12880;The Master Explorer;10;;A;77;The Storm Peaks;;]],
	},
	["Frenzyheart Tribe"] = {
		quests = [[
12536;A Rough Ride;350;;;76;Sholazar Basin;;
12702;Chicken Party!;250;d;;76;Sholazar Basin;;
12532;Flown the Coop!;350;;;76;Sholazar Basin;;
12703;Kartak's Rampage;350;d;;76;Sholazar Basin;;
12535;Mischief in the Making;350;;;76;Sholazar Basin;;
12528;Playing Along;350;;;76;Sholazar Basin;;
12760;Secret Strength of the Frenzyheart;350;d;;76;Sholazar Basin;;
12529;The Ape Hunter's Slave;350;;;76;Sholazar Basin;;
12534;The Sapphire Queen;500;;;76;Sholazar Basin;;
12531;The Underground Menace;500;;;76;Sholazar Basin;;
12533;The Wasp Hunter's Apprentice;350;;;76;Sholazar Basin;;
12759;Tools of War;350;d;;76;Sholazar Basin;;
12758;A Hero's Headgear;250;d;;77;Sholazar Basin;;
12734;Rejek: First Blood;250;d;;77;Sholazar Basin;;
12741;Strength of the Tempest;250;d;;77;Sholazar Basin;;
12732;The Heartblood's Strength;250;d;;77;Sholazar Basin;;]],
		rewards = { [5] = { 41561, 44064, 44072 }, [7] = { 44117, 41723, 44123, 44120, 44116, 44122, 44121, 44118, 44717 }, [8] = { 44073 } },
	},
	["Frostwolf Clan"] = {
		kills = {
			{ "Alterac Mountains", 5, 6, "Stormpike Battleguard" },
		},
		quests = [[
7124;Capture a Mine;250;;H;51;Alterac Valley;;
7165;Earned Reverence;350;;;51;Alterac Valley;;
8272;Hero of the Frostwolf;10;;;51;Alterac Valley;;
7164;Honored Amongst the Clan;250;;H;51;Alterac Valley;;
7241;In Defense of Frostwolf;250;;H;51;Alterac Valley;;
7166;Legendary Heroes;500;;H;51;Alterac Valley;;
7161;Proving Grounds;250;;;51;Alterac Valley;;
7163;Rise and Be Recognized;250;;H;51;Alterac Valley;;
7142;The Battle for Alterac;500;;H;51;Alterac Valley;;
7167;The Eye of Command;500;;H;51;Alterac Valley;;
7082;The Graveyards of Alterac;250;r;H;51;Alterac Valley;;
7101;Towers and Bunkers;250;;H;51;Alterac Valley;;]],
	},
	["Gadgetzan"] = {
		kills = {
			{ "Tanaris", 25, 5, "Andre Firebeard" },
			{ "Tanaris", 15, 4, "Caliph Scorpidsting" },
			{ "Tanaris", 5, 3, "Wastewander Assassin, Wastewander Bandit, Wastewander Rogue, Wastewander Shadow Mage, Wastewander Thief" },
			{ "Tanaris", 5, 5, "Southsea Dock Worker, Southsea Freebooter, Southsea Pirate, Southsea Swashbuckler" },
		},
		quests = [[
11174;Corrosion Prevention;250;;;35;Dustwallow Marsh;;
11208;Delivery for Drazzit;10;;;35;Dustwallow Marsh;;
11207;Secure the Cargo!;250;;;35;Dustwallow Marsh;;
11172;The Zeppelin Crash;10;;;35;Dustwallow Marsh;;
11184;WANTED: Goreclaw the Ravenous;250;;;35;Dustwallow Marsh;;
11217;Catch a Dragon by the Tail;250;;;37;Dustwallow Marsh;;
11211;Help for Mudsprocket;10;;;38;Dustwallow Marsh;;
4450;Ledger from Tanaris;350;;;43;Searing Gorge;;
992;Gadgetzan Water Survey;150;;;38;Tanaris;;
379;Slake That Thirst;150;;H;38;Tanaris;;
2875;WANTED: Andre Firebeard;250;;;38;Tanaris;;
2781;WANTED: Caliph Scorpidsting;350;;;38;Tanaris;;
110;Insect Part Analysis;10;;;39;Tanaris;;
113;Insect Part Analysis;10;;;39;Tanaris;;
82;Noxious Lair Investigation;150;;;39;Tanaris;;
32;Rise of the Silithid;350;;H;39;Tanaris;;
162;Rise of the Silithid;350;;A;39;Tanaris;;
10;The Scrimshank Redemption;250;;;39;Tanaris;;
2768;Divino-matic Rod;500;;;40;Tanaris;;
1691;More Wastewander Justice;250;;;40;Tanaris;;
8365;Pirate Hats Ahoy!;250;;;40;Tanaris;;
2865;Scarab Shells;500;;;40;Tanaris;;
2876;Ship Schedules;350;;;40;Tanaris;;
8366;Southsea Shakedown;250;;;40;Tanaris;;
2864;Tran'rek;25;;;40;Tanaris;;
9268;War at Sea;500;r;;40;Tanaris;;4338x40,3466x4
1690;Wastewander Justice;250;;;40;Tanaris;;
1707;Water Pouch Bounty;150;;;40;Tanaris;;
1878;Water Pouch Bounty;10;r;;40;Tanaris;;8483x5
3161;Gahz'ridian;250;;;43;Tanaris;;
2661;Delivery for Marin;25;;;44;Tanaris;;
2641;Sprinkle's Secret Ingredient;250;;;44;Tanaris;;
5863;The Dunemaul Compound;250;;;44;Tanaris;;
2605;The Thirsty Goblin;250;;;44;Tanaris;;
3362;Thistleshrub Valley;250;;;45;Tanaris;;
4504;Super Sticky;250;;;48;Tanaris;;
4496;Bungle in the Jungle;250;;;50;Tanaris;;
8586;Dirge's Kickin' Chimaerok Chops;500;;;60;Tanaris;;
8585;The Isle of Dread!;500;;;60;Tanaris;;
1188;Safety First;25;;;29;Thousand Needles;;]],
	},
	["Gelkis Clan Centaur"] = {
		kills = {
			{ "Desolace", 25, 5, "Khan Jehn" },
			{ "Desolace", 20, 5, "Magram Bonepaw, Magram Marauder, Magram Mauler, Magram Outrunner, Magram Pack Runner, Magram Scout, Magram Stormer, Magram Windchaser and 1 more" },
			{ "Desolace", 5, 5, "Warug's Bodyguard" },
		},
		quests = [[
1368;Gelkis Alliance;250;;H;30;Desolace;;
1382;Strange Alliance;250;;A;30;Desolace;;]],
	},
	["Gnomeregan Exiles"] = {
		quests = [[
1085;On Guard in Stonetalon;25;;A;17;Ashenvale;;
2200;Back to Uldaman;500;;A;37;Badlands;;
2199;Lore for a Price;150;;A;37;Badlands;;
2361;Restoring the Necklace;500;;A;37;Badlands;;
4263;Incendius!;500;;A;48;Blackrock Depths;;
4262;Overmaster Pyron;250;;A;48;Blackrock Mountain;;
9549;Artifacts of the Blacksilt;250;;A;13;Bloodmyst Isle;;
9548;Pilfered Equipment;250;;A;13;Bloodmyst Isle;;
1002;Buzzbox 323;250;;;7;Darkshore;;
1001;Buzzbox 411;350;;;7;Darkshore;;
1003;Buzzbox 525;250;;;7;Darkshore;;
983;Buzzbox 827;250;;;7;Darkshore;;
1580;Electropellers;250;;A;10;Darkshore;;
1579;Gaffer Jacks;75;;A;10;Darkshore;;
170;A New Threat;250;;A;1;Dun Morogh;;
233;Coldridge Valley Mail Delivery;150;;A;1;Dun Morogh;;
234;Coldridge Valley Mail Delivery;150;;A;1;Dun Morogh;;
179;Dwarven Outfitters;250;;A;1;Dun Morogh;;
3113;Encrypted Memorandum;75;;A;1;Dun Morogh;;
3114;Glyphic Memorandum;75;;A;1;Dun Morogh;;
282;Senir's Observations;150;;;1;Dun Morogh;;
420;Senir's Observations;150;;A;1;Dun Morogh;;
3112;Simple Memorandum;75;;A;1;Dun Morogh;;
2160;Supplies to Tannok;25;;A;1;Dun Morogh;;
3115;Tainted Memorandum;75;;A;1;Dun Morogh;;
183;The Boar Hunter;250;;A;1;Dun Morogh;;
291;The Reports;75;;A;1;Dun Morogh;;
218;The Stolen Journal;500;;A;1;Dun Morogh;;
182;The Troll Cave;250;;A;1;Dun Morogh;;
319;A Favor for Evershine;150;;A;2;Dun Morogh;;
310;Bitter Rivals;25;;A;2;Dun Morogh;;
318;Evershine;25;;A;2;Dun Morogh;;
320;Return to Bellowfiz;350;;A;2;Dun Morogh;;
311;Return to Marleth;250;;A;2;Dun Morogh;;
317;Stocking Jetsteam;350;;A;2;Dun Morogh;;
400;Tools for Steelgrill;25;;A;2;Dun Morogh;;
3361;A Refugee's Quandary;250;;A;3;Dun Morogh;;
3365;Bring Back the Mug;250;;A;4;Dun Morogh;;
3364;Scalding Mornbrew Delivery;75;;A;4;Dun Morogh;;
313;The Grizzled Den;250;;A;4;Dun Morogh;;
5541;Ammo for Rumbleshot;250;;A;5;Dun Morogh;;
384;Beer Basted Boar Ribs;250;;A;5;Dun Morogh;;
315;The Perfect Stout;250;;A;5;Dun Morogh;;
432;Those Blasted Troggs!;150;;A;5;Dun Morogh;;
314;Protecting the Herd;250;;A;6;Dun Morogh;;
433;The Public Servant;150;;A;6;Dun Morogh;;
287;Frostmane Hold;150;;A;7;Dun Morogh;;
412;Operation Recombobulation;250;;A;7;Dun Morogh;;
312;Tundra MacGrann's Stolen Stash;250;;A;7;Dun Morogh;;
417;A Pilot's Revenge;150;;A;8;Dun Morogh;;
415;Rejold's New Brew;10;;A;8;Dun Morogh;;
413;Shimmer Stout;75;;A;8;Dun Morogh;;
414;Stout to Kadrell;150;;A;8;Dun Morogh;;
419;The Lost Pilot;75;;A;8;Dun Morogh;;
2926;Gnogaine;500;;A;20;Dun Morogh;;
2928;Gyrodrillmatic Excavationators;500;;A;20;Dun Morogh;;
2922;Save Techbot's Brain!;350;;A;20;Dun Morogh;;
2927;The Day After;10;;A;20;Dun Morogh;;
2923;Tinkmaster Overspark;25;;A;20;Dun Morogh;;
2924;Essential Artificials;500;;A;24;Dun Morogh;;
2925;Klockmort's Essentials;25;;A;24;Dun Morogh;;
2931;Castpipe's Task;10;;A;25;Dun Morogh;;
2930;Data Rescue;500;;A;25;Dun Morogh;;
2929;The Grand Betrayal;500;;A;25;Dun Morogh;;
13746;A Blade Fit For A Champion;250;d;A;77;Icecrown;;
13688;A Valiant Of Gnomeregan;10;;A;77;Icecrown;;
13749;A Valiant's Field Training;250;d;A;77;Icecrown;;
13747;A Worthy Weapon;250;d;A;77;Icecrown;;
13852;At The Enemy's Gates;250;d;A;77;Icecrown;;
13748;The Edge Of Winter;250;d;A;77;Icecrown;;
13750;The Grand Melee;250;d;A;77;Icecrown;;
13723;The Valiant's Challenge;250;;A;77;Icecrown;;
13715;The Valiant's Charge;250;;A;77;Icecrown;;
13704;Valiant Of Gnomeregan;10;;A;77;Icecrown;;
8812;One Commendation Signet;5;r;A;1;Ironforge;;21436x1
8838;One Commendation Signet;5;r;A;1;Ironforge;;21436x1
8820;Ten Commendation Signets;150;r;A;1;Ironforge;;21436x10
8839;Ten Commendation Signets;150;r;A;1;Ironforge;;21436x10
7807;A Donation of Wool;350;;A;12;Ironforge;;
2039;Find Bingles;25;;A;12;Ironforge;;
2041;Speak with Shoni;25;;A;15;Ironforge;;
7808;A Donation of Silk;350;;A;26;Ironforge;;
2948;Gnome Improvement;250;;A;28;Ironforge;;
7809;A Donation of Mageweave;350;;A;40;Ironforge;;
4512;A Little Slime Goes a Long Way;350;;A;48;Ironforge;;
4513;A Little Slime Goes a Long Way;350;;A;48;Ironforge;;
7811;A Donation of Runecloth;350;;A;50;Ironforge;;
7812;Additional Runecloth;75;r;A;50;Ironforge;;14047x20
6388;Gryth Thurden;25;;A;10;Loch Modan;;
6387;Honor Students;25;;A;10;Loch Modan;;
6392;Return to Brock;350;;A;10;Loch Modan;;
6391;Ride to Ironforge;75;;A;10;Loch Modan;;
2038;Bingles' Missing Supplies;250;;A;12;Loch Modan;;
1071;A Gnome's Respite;250;;A;17;Stonetalon Mountains;;
1075;A Scroll from Mauren;75;;A;17;Stonetalon Mountains;;
1072;An Old Colleague;75;;A;17;Stonetalon Mountains;;
1079;Covert Ops - Alpha;350;;A;17;Stonetalon Mountains;;
1080;Covert Ops - Beta;350;;A;17;Stonetalon Mountains;;
1076;Devils in Westfall;250;;A;17;Stonetalon Mountains;;
1073;Ineptitude + Chemicals = Fun;250;;A;17;Stonetalon Mountains;;
1074;Ineptitude + Chemicals = Fun;75;;A;17;Stonetalon Mountains;;
1078;Retrieval for Mauren;250;;A;17;Stonetalon Mountains;;
1077;Special Delivery for Gaxim;75;;A;17;Stonetalon Mountains;;
7781;The Lord of Blackrock;500;;A;60;Stormwind City;;
7782;The Lord of Blackrock;500;;A;60;Stormwind City;;
2040;Underground Assault;500;;A;15;The Deadmines;;
1179;The Brassbolts Brothers;250;;A;28;Thousand Needles;;]],
		rewards = { [8] = { 46763 } },
	},
	["Honor Hold"] = {
		kills = {
			{ "Hellfire Ramparts (Heroic)", 250, nil, "Omor the Unscarred, Vazruden the Herald, Watchkeeper Gargolmar" },
			{ "The Blood Furnace (Heroic)", 250, nil, "Broggok, Keli'dan the Breaker, The Maker" },
			{ "The Shattered Halls", 250, nil, "Blood Guard Porung" },
			{ "The Shattered Halls (Heroic)", 250, nil, "Grand Warlock Nethekurse, Shattered Hand Blood Guard, Warbringer O'mrogg, Warchief Kargath Bladefist" },
			{ "The Shattered Halls", 120, nil, "Grand Warlock Nethekurse, Warbringer O'mrogg, Warchief Kargath Bladefist" },
			{ "Hellfire Ramparts", 50, 4, "Omor the Unscarred, Watchkeeper Gargolmar" },
			{ "The Blood Furnace", 50, 4, "Broggok, Keli'dan the Breaker, The Maker" },
			{ "The Shattered Halls", 50, nil, "Shattered Hand Executioner" },
			{ "The Shattered Halls (Heroic)", 30, nil, "Shattered Hand Centurion" },
			{ "Hellfire Peninsula", 25, 3, "Shattered Hand Acolyte, Shattered Hand Captain, Shattered Hand Grunt, Shattered Hand Guard, Shattered Hand Mage, Shattered Hand Warlock" },
			{ "Hellfire Ramparts", 25, 4, "Vazruden the Herald" },
			{ "The Shattered Halls", 24, nil, "Shattered Hand Blood Guard, Shattered Hand Centurion" },
			{ "Hellfire Ramparts (Heroic)", 15, nil, "Bleeding Hollow Archer, Bleeding Hollow Darkcaster, Bleeding Hollow Scryer, Bonechewer Beastmaster, Bonechewer Destroyer, Bonechewer Hungerer, Bonechewer Ravener, Bonechewer Ripper and 1 more" },
			{ "The Blood Furnace (Heroic)", 15, nil, "Felguard Brute, Laughing Skull Enforcer, Laughing Skull Legionnaire, Laughing Skull Rogue, Laughing Skull Warden, Nascent Fel Orc, Shadowmoon Adept, Shadowmoon Channeler and 3 more" },
			{ "The Shattered Halls (Heroic)", 15, nil, "Shadowmoon Acolyte, Shadowmoon Darkcaster, Shattered Hand Archer, Shattered Hand Brawler, Shattered Hand Champion, Shattered Hand Gladiator, Shattered Hand Heathen, Shattered Hand Houndmaster and 5 more" },
			{ "The Shattered Halls", 12, nil, "Shadowmoon Acolyte, Shadowmoon Darkcaster, Shattered Hand Archer, Shattered Hand Brawler, Shattered Hand Champion, Shattered Hand Gladiator, Shattered Hand Heathen, Shattered Hand Houndmaster and 5 more" },
			{ "Hellfire Ramparts (Heroic)", 7, nil, "Shattered Hand Warhound" },
			{ "Hellfire Peninsula", 5, 3, "Bleeding Hollow Necrolyte, Shattered Hand Berserker" },
			{ "Hellfire Ramparts", 5, 4, "Bleeding Hollow Archer, Bleeding Hollow Darkcaster, Bleeding Hollow Scryer, Bonechewer Beastmaster, Bonechewer Destroyer, Bonechewer Hungerer, Bonechewer Ravener, Bonechewer Ripper and 1 more" },
			{ "The Blood Furnace", 5, 4, "Felguard Brute, Laughing Skull Enforcer, Laughing Skull Legionnaire, Laughing Skull Rogue, Laughing Skull Warden, Nascent Fel Orc, Shadowmoon Adept, Shadowmoon Channeler and 3 more" },
			{ "The Blood Furnace", 5, 5, "Orc Captive" },
			{ "The Shattered Halls", 5, nil, "Captain Alina, Private Jacint, Randy Whizzlesprocket" },
			{ "Hellfire Ramparts", 3, 4, "Shattered Hand Warhound" },
			{ "The Blood Furnace (Heroic)", 3, nil, "Hellfire Imp" },
			{ "The Shattered Halls (Heroic)", 3, nil, "Shattered Hand Assassin, Fel Orc Convert, Rabid Warhound, Shattered Hand Zealot" },
			{ "The Shattered Halls", 2, nil, "Shattered Hand Assassin, Fel Orc Convert, Rabid Warhound, Shattered Hand Zealot" },
			{ "The Blood Furnace", 1, 5, "Felguard Annihilator" },
			{ "The Blood Furnace", 1, 4, "Hellfire Imp" },
		},
		quests = [[
9607;Heart of Rage;350;;A;59;Hellfire Citadel;;
9589;The Blood is Life;350;;A;59;Hellfire Citadel;;
9575;Weaken the Ramparts;350;;A;59;Hellfire Citadel;;
9493;Pride of the Fel Horde;250;;A;66;Hellfire Citadel;;
9494;Fel Embers;250;;A;67;Hellfire Citadel;;
9524;Imprisoned in the Citadel;500;;;67;Hellfire Citadel;;
9492;Turning the Tide;500;;A;67;Hellfire Citadel;;
11363;Wanted: Bladefist's Seal;350;d;;70;Hellfire Citadel;;
11362;Wanted: Keli'dan's Feathered Stave;350;d;;70;Hellfire Citadel;;
11354;Wanted: Nazan's Riding Crop;350;d;;70;Hellfire Citadel;;
11364;Wanted: Shattered Hand Centurions;250;d;;70;Hellfire Citadel;;
10106;Hellfire Fortifications;150;d;A;55;Hellfire Peninsula;;
13408;Hellfire Fortifications;150;;A;55;Hellfire Peninsula;;
13410;Hellfire Fortifications;150;;A;55;Hellfire Peninsula;;
9355;A Job for an Intelligent Man;250;;A;58;Hellfire Peninsula;;
10058;An Old Gift;250;;A;58;Hellfire Peninsula;;
10288;Arrival in Outland;250;;A;58;Hellfire Peninsula;;
10484;Cursed Talismans;250;;A;58;Hellfire Peninsula;;
10916;Digging for Prayer Beads;75;;A;58;Hellfire Peninsula;;
10144;Disrupt Their Reinforcements;250;;A;58;Hellfire Peninsula;;
10394;Disruption - Forge Camp: Mageddon;250;;A;58;Hellfire Peninsula;;
10937;Drill the Drillmaster;1000;;A;58;Hellfire Peninsula;;
10396;Enemy of my Enemy...;250;;A;58;Hellfire Peninsula;;
10143;Expedition Point;10;;A;58;Hellfire Peninsula;;
10482;Fel Orc Scavengers;250;;A;58;Hellfire Peninsula;;
10909;Fel Spirits;250;;A;58;Hellfire Peninsula;;
10382;Go to the Front;25;;A;58;Hellfire Peninsula;;
10483;Ill Omens;25;;A;58;Hellfire Peninsula;;
10397;Invasion Point: Annihilator;250;;A;58;Hellfire Peninsula;;
10140;Journey to Honor Hold;250;;A;58;Hellfire Peninsula;;
10078;Laying Waste to the Unwanted;250;;A;58;Hellfire Peninsula;;
10057;Looking to the Leadership;250;;A;58;Hellfire Peninsula;;
10163;Mission: The Abyssal Shelf;250;;A;58;Hellfire Peninsula;;
10146;Mission: The Murketh and Shaadraz Gateways;350;;A;58;Hellfire Peninsula;;
10400;Overlord;500;;A;58;Hellfire Peninsula;;
10395;The Dark Missive;250;;A;58;Hellfire Peninsula;;
10935;The Exorcism of Colonel Jules;250;;A;58;Hellfire Peninsula;;
10399;The Heart of Darkness;250;;A;58;Hellfire Peninsula;;
10141;The Legion Reborn;250;;A;58;Hellfire Peninsula;;
10099;The Mastermind;250;;A;58;Hellfire Peninsula;;
10142;The Path of Anguish;250;;A;58;Hellfire Peninsula;;
10119;Through the Dark Portal;250;;A;58;Hellfire Peninsula;;
10050;Unyielding Souls;250;;A;58;Hellfire Peninsula;;
10485;Warlord of the Bleeding Hollow;250;;A;58;Hellfire Peninsula;;
10055;Waste Not, Want Not;250;;A;58;Hellfire Peninsula;;
10079;When This Mine's a-Rockin';250;;A;58;Hellfire Peninsula;;
10895;Zeth'Gor Must Burn!;250;;A;58;Hellfire Peninsula;;
9587;Dark Tidings;250;;A;59;Hellfire Peninsula;;
9563;Gaining Mirren's Trust;250;;A;60;Hellfire Peninsula;;
9385;Rampaging Ravagers;250;;A;60;Hellfire Peninsula;;
9417;The Arakkoa Threat;250;;A;60;Hellfire Peninsula;;
9420;The Finest Down;250;;A;60;Hellfire Peninsula;;
10763;Dumphry's Request;250;;A;68;Hellfire Peninsula;;
10754;Entry Into the Citadel;250;;A;68;Hellfire Peninsula;;
10762;Grand Master Dumphry;25;;A;68;Hellfire Peninsula;;
10764;Hotter than Hell;350;;A;68;Hellfire Peninsula;;
11002;The Fall of Magtheridon;1000;;A;70;Hellfire Peninsula;;]],
		rewards = { [5] = { 29213, 23142, 24008, 24007, 22531 }, [6] = { 35476, 35477, 35469, 35464, 35465, 25825, 35470, 35467, 35468, 29214, 29215, 25826, 35466, 35478, 35474, 35472, 35473, 35475, 35471, 29196, 30622, 29719, 22905, 25870 }, [7] = { 24180, 32883, 29166, 29169, 29189, 22547, 34218 }, [8] = { 29153, 29156, 29151, 33150, 23999, 29722, 23619 } },
	},
	["Horde"] = {
		quests = [[
8725;Riversong the Elder;75;;;1;Ashenvale;Lunar Festival;
13022;Nurgen the Elder;75;;;1;Azjol-Nerub;Lunar Festival;
8720;Skygleam the Elder;75;;;1;Azshara;Lunar Festival;
8619;Morndeep the Elder;75;;;1;Blackrock Depths;Lunar Festival;
4004;The Princess Saved?;500;;H;48;Blackrock Depths;;
8644;Stonefort the Elder;75;;;1;Blackrock Spire;Lunar Festival;
8647;Bellowrage the Elder;75;;;1;Blasted Lands;Lunar Festival;
13033;Arp the Elder;75;;;1;Borean Tundra;Lunar Festival;
13016;Northal the Elder;75;;;1;Borean Tundra;Lunar Festival;
13029;Pamuya the Elder;75;;;1;Borean Tundra;Lunar Festival;
13012;Sardis the Elder;75;;;1;Borean Tundra;Lunar Festival;
8683;Dawnstrider the Elder;75;;;1;Burning Steppes;Lunar Festival;
8636;Rumblerock the Elder;75;;;1;Burning Steppes;Lunar Festival;
8721;Starweave the Elder;75;;;1;Darkshore;Lunar Festival;
8718;Bladeswift the Elder;75;;;1;Darnassus;Lunar Festival;
1488;The Corrupter;350;;H;25;Desolace;;
7489;Lethtendris's Web;500;;H;54;Dire Maul;;
13014;Morthie the Elder;75;;;1;Dragonblight;Lunar Festival;
13031;Skywarden the Elder;75;;;1;Dragonblight;Lunar Festival;
13019;Thoim the Elder;75;;;1;Dragonblight;Lunar Festival;
13023;Kilias the Elder;75;;;1;Drak'Tharon Keep;Lunar Festival;
8653;Goldwell the Elder;75;;;1;Dun Morogh;Lunar Festival;
8670;Runetotem the Elder;75;;;1;Durotar;Lunar Festival;
8150;Honoring a Hero;500;;;30;Durotar;Harvest Festival;
8650;Snowcrown the Elder;75;;;1;Eastern Plaguelands;Lunar Festival;
8688;Windrun the Elder;75;;;1;Eastern Plaguelands;Lunar Festival;
8649;Stormbrow the Elder;75;;;1;Elwynn Forest;Lunar Festival;
8723;Nightwind the Elder;75;;;1;Felwood;Lunar Festival;
8485;The Brokering of Peace;500;;H;45;Felwood;;
8679;Grimtotem the Elder;75;;;1;Feralas;Lunar Festival;
8685;Mistwalker the Elder;75;;;1;Feralas;Lunar Festival;
7731;Stinglasher;350;;H;39;Feralas;;
7730;Zukk'ash Infestation;250;;H;39;Feralas;;
7732;Zukk'ash Report;75;;H;39;Feralas;;
13013;Beldak the Elder;75;;;1;Grizzly Hills;Lunar Festival;
13025;Lunaro the Elder;75;;;1;Grizzly Hills;Lunar Festival;
13030;Whurain the Elder;75;;;1;Grizzly Hills;Lunar Festival;
13065;Ohanzee the Elder;75;;;1;Gundrak;Lunar Festival;
13066;Yurauk the Elder;75;;;1;Halls of Stone;Lunar Festival;
8866;Bronzebeard the Elder;75;;;1;Ironforge;Lunar Festival;
8642;Silvervein the Elder;75;;;1;Loch Modan;Lunar Festival;
8635;Splitrock the Elder;75;;;1;Maraudon;Lunar Festival;
8673;Bloodhoof the Elder;75;;;1;Mulgore;Lunar Festival;
8409;Ruined Kegs;250;;H;30;Old Hillsbrad Foothills;Hallow's End;
8677;Darkhorn the Elder;75;;;1;Orgrimmar;Lunar Festival;
8312;Hallow's End Treats for Spoops!;250;;;10;Orgrimmar;Hallow's End;
4511;Calm Before the Storm;500;;H;50;Orgrimmar;;
7667;Material Assistance;350;;H;58;Orgrimmar;;
8258;The Darkreaver Menace;500;;H;58;Orgrimmar;;
8651;Ironband the Elder;75;;;1;Searing Gorge;Lunar Festival;
13018;Sandrene the Elder;75;;;1;Sholazar Basin;Lunar Festival;
13024;Wanikaya the Elder;75;;;1;Sholazar Basin;Lunar Festival;
8719;Bladesing the Elder;75;;;1;Silithus;Lunar Festival;
8654;Primestone the Elder;75;;;1;Silithus;Lunar Festival;
8645;Obsidian the Elder;75;;;1;Silverpine Forest;Lunar Festival;
8646;Hammershout the Elder;75;;;1;Stormwind City;Lunar Festival;
8716;Starglade the Elder;75;;;1;Stranglethorn Vale;Lunar Festival;
8674;Winterhoof the Elder;75;;;1;Stranglethorn Vale;Lunar Festival;
8727;Farwhisper the Elder;75;;;1;Stratholme;Lunar Festival;
8713;Starsong the Elder;75;;;1;Sunken Temple;Lunar Festival;
1393;Galen's Escape;75;;;30;Swamp of Sorrows;;
8684;Dreamseer the Elder;75;;;1;Tanaris;Lunar Festival;
8671;Ragetotem the Elder;75;;;1;Tanaris;Lunar Festival;
32;Rise of the Silithid;350;;H;39;Tanaris;;
8715;Bladeleaf the Elder;75;;;1;Teldrassil;Lunar Festival;
8686;High Mountain the Elder;75;;;1;The Barrens;Lunar Festival;
8717;Moonwarden the Elder;75;;;1;The Barrens;Lunar Festival;
8680;Windtotem the Elder;75;;;1;The Barrens;Lunar Festival;
3922;Nugget Slugs;75;;H;10;The Barrens;;
3923;Rilli Greasygob;10;;H;10;The Barrens;;
3924;Samophlange Manual;150;;H;10;The Barrens;;
3921;Wenikee Boltbucket;25;;H;10;The Barrens;;
891;The Guns of Northwatch;75;;H;13;The Barrens;;
8643;Highpeak the Elder;75;;;1;The Hinterlands;Lunar Festival;
13021;Igasho the Elder;75;;;1;The Nexus;Lunar Festival;
13015;Fargal the Elder;75;;;1;The Storm Peaks;Lunar Festival;
13028;Graymane the Elder;75;;;1;The Storm Peaks;Lunar Festival;
13032;Muraco the Elder;75;;;1;The Storm Peaks;Lunar Festival;
13020;Stonebeard the Elder;75;;;1;The Storm Peaks;Lunar Festival;
8724;Morningdew the Elder;75;;;1;Thousand Needles;Lunar Festival;
8682;Skyseer the Elder;75;;;1;Thousand Needles;Lunar Festival;
1394;Final Passage;500;;H;25;Thousand Needles;;
8678;Wheathoof the Elder;75;;;1;Thunder Bluff;Lunar Festival;
8652;Graveborn the Elder;75;;;1;Tirisfal Glades;Lunar Festival;
8681;Thunderhorn the Elder;75;;;1;Un'Goro Crater;Lunar Festival;
8648;Darkcore the Elder;75;;;1;Undercity;Lunar Festival;
8322;Rotten Eggs;25;;H;30;Undercity;Hallow's End;
13017;Jarten the Elder;75;;;1;Utgarde Keep;Lunar Festival;
13067;Chogan'gada the Elder;75;;;1;Utgarde Pinnacle;Lunar Festival;
8722;Meadowrun the Elder;75;;;1;Western Plaguelands;Lunar Festival;
8714;Moonstrike the Elder;75;;;1;Western Plaguelands;Lunar Festival;
105;Alas, Andorhal;350;;H;50;Western Plaguelands;;
5238;Mission Accomplished!;500;;H;50;Western Plaguelands;;
8675;Skychaser the Elder;75;;;1;Westfall;Lunar Festival;
13026;Bluewolf the Elder;75;;;1;Wintergrasp;Lunar Festival;
8726;Brightspear the Elder;75;;;1;Winterspring;Lunar Festival;
8672;Stonespire the Elder;75;;;1;Winterspring;Lunar Festival;
13027;Tauros the Elder;75;;;1;Zul'Drak;Lunar Festival;
8676;Wildmane the Elder;75;;;1;Zul'Farrak;Lunar Festival;]],
	},
	["Horde Expedition"] = {
		kills = {
			{ "The Oculus (Heroic)", 275, nil, "Drakos the Interrogator, Ley-Guardian Eregos, Mage-Lord Urom, Varos Cloudstrider" },
			{ "The Violet Hold (Heroic)", 275, nil, "Erekem, Ichoron, Lavanthor, Moragg, Xevozz, Zuramat the Obliterator" },
			{ "Ahn'kahet", 250, nil, "Amanitar" },
			{ "Ahn'kahet (Heroic)", 250, nil, "Amanitar, Elder Nadox, Herald Volazj, Jedoga Shadowseeker, Prince Taldaram" },
			{ "Azjol-Nerub (Heroic)", 250, nil, "Anub'arak, Hadronox, Krik'thir the Gatewatcher" },
			{ "Drak'Tharon Keep (Heroic)", 250, nil, "King Dred, Novos the Summoner, The Prophet Tharon'ja, Trollgore" },
			{ "Gundrak", 250, nil, "Drakkari Colossus" },
			{ "Gundrak (Heroic)", 250, nil, "Drakkari Colossus, Gal'darah, Moorabi, Slad'ran" },
			{ "Halls of Lightning (Heroic)", 250, nil, "General Bjarngrim, Ionar, Loken, Volkhan" },
			{ "Halls of Reflection", 250, nil, "The Lich King, Falric, Marwyn" },
			{ "Halls of Reflection (Heroic)", 250, nil, "Falric, Marwyn" },
			{ "Halls of Stone (Heroic)", 250, nil, "Krystallus, Maiden of Grief, Sjonnir The Ironshaper" },
			{ "Pit of Saron", 250, nil, "Ick" },
			{ "Pit of Saron (Heroic)", 250, nil, "Ick" },
			{ "The Forge of Souls", 250, nil, "Bronjahm, Devourer of Souls" },
			{ "The Forge of Souls (Heroic)", 250, nil, "Bronjahm, Devourer of Souls" },
			{ "The Nexus", 250, nil, "Alliance Commander" },
			{ "The Nexus (Heroic)", 250, nil, "Anomalus, Commander Stoutbeard, Grand Magus Telestra, Keristrasza, Ormorok the Tree-Shaper" },
			{ "Utgarde Keep (Heroic)", 250, nil, "Dalronn the Controller, Ingvar the Plunderer, Prince Keleseth, Skarvald the Constructor" },
			{ "Utgarde Pinnacle (Heroic)", 250, nil, "Gortok Palehoof, King Ymiron, Skadi the Ruthless" },
			{ "Halls of Lightning", 50, nil, "General Bjarngrim, Ionar, Loken, Volkhan" },
			{ "The Oculus", 50, nil, "Drakos the Interrogator, Ley-Guardian Eregos, Mage-Lord Urom, Varos Cloudstrider" },
			{ "Utgarde Pinnacle", 50, nil, "Gortok Palehoof, King Ymiron, Skadi the Ruthless" },
			{ "Ahn'kahet (Heroic)", 30, nil, "Ahn'kahar Watcher, Bonegrinder, Forgotten One, Savage Cave Beast" },
			{ "Azjol-Nerub (Heroic)", 30, nil, "Anub'ar Prime Guard, Watcher Gashra, Watcher Narjil, Watcher Silthik" },
			{ "Drak'Tharon Keep (Heroic)", 30, nil, "Wretched Belcher" },
			{ "Halls of Lightning (Heroic)", 30, nil, "Stormforged Construct, Stormforged Giant, Stormforged Mender" },
			{ "The Culling of Stratholme (Heroic)", 30, nil, "Bile Golem, Patchwork Construct" },
			{ "The Nexus (Heroic)", 30, nil, "Azure Warder, Crystalline Protector" },
			{ "Utgarde Keep (Heroic)", 30, nil, "Enslaved Proto-Drake" },
			{ "Utgarde Pinnacle (Heroic)", 30, nil, "Scourge Hulk" },
			{ "The Oculus (Heroic)", 18, nil, "Azure Inquisitor, Azure Spellbinder, Centrifuge Construct, Ring-Lord Conjurer, Ring-Lord Sorceress" },
			{ "The Violet Hold (Heroic)", 18, nil, "Erekem Guard" },
			{ "Ahn'kahet (Heroic)", 15, nil, "Ahn'kahar Slasher, Ahn'kahar Spell Flinger, Ahn'kahar Web Winder, Bound Air Elemental, Bound Fire Elemental, Bound Water Elemental, Deep Crawler, Eye of Taldaram and 5 more" },
			{ "Azjol-Nerub (Heroic)", 15, nil, "Anub'ar Shadowcaster, Anub'ar Skirmisher, Anub'ar Warrior, Anub'ar Webspinner" },
			{ "Drak'Tharon Keep (Heroic)", 15, nil, "Darkweb Recluse, Drakkari Commander, Drakkari Guardian, Drakkari Gutripper, Drakkari Scytheclaw, Drakkari Shaman, Flesheating Ghoul, Ghoul Tormentor and 7 more" },
			{ "Gundrak (Heroic)", 15, nil, "Drakkari Earthshaker, Drakkari Fire Weaver, Drakkari God Hunter, Drakkari Golem, Drakkari Lancer, Drakkari Medicine Man, Drakkari Rhino, Living Mojo and 2 more" },
			{ "Halls of Lightning (Heroic)", 15, nil, "Blistering Steamrager, Hardened Steel Berserker, Hardened Steel Reaver, Hardened Steel Skycaller, Stormforged Runeshaper, Stormforged Sentinel, Stormforged Tactician, Stormfury Revenant and 5 more" },
			{ "Halls of Reflection", 15, nil, "Ghostly Priest, Shadowy Mercenary, Spectral Footman, Spiritual Reflection, Tortured Rifleman" },
			{ "Halls of Reflection (Heroic)", 15, nil, "Ghostly Priest, Shadowy Mercenary, Spectral Footman, Tortured Rifleman" },
			{ "Halls of Stone (Heroic)", 15, nil, "Dark Rune Controller, Dark Rune Elementalist, Dark Rune Giant, Dark Rune Scholar, Dark Rune Shaper, Dark Rune Theurgist, Dark Rune Worker, Lightning Construct and 2 more" },
			{ "Pit of Saron", 15, nil, "Deathwhisper Necrolyte, Deathwhisper Shadowcaster, Deathwhisper Torturer, Disturbed Glacial Revenant, Fallen Warrior, Forgemaster Garfrost, Hungering Ghoul, Iceborn Proto-Drake and 8 more" },
			{ "Pit of Saron (Heroic)", 15, nil, "Deathwhisper Necrolyte, Deathwhisper Shadowcaster, Deathwhisper Torturer, Fallen Warrior, Forgemaster Garfrost, Hungering Ghoul, Iceborn Proto-Drake, Plagueborn Horror and 6 more" },
			{ "The Culling of Stratholme (Heroic)", 15, nil, "Crypt Fiend, Devouring Ghoul, Enraging Ghoul" },
			{ "The Forge of Souls", 15, nil, "Soul Horror, Soulguard Adept, Soulguard Bonecaster, Soulguard Reaper, Soulguard Watchman, Spectral Warden, Spiteful Apparition" },
			{ "The Forge of Souls (Heroic)", 15, nil, "Soul Horror, Soulguard Adept, Soulguard Bonecaster, Soulguard Reaper, Soulguard Watchman, Spectral Warden, Spiteful Apparition" },
			{ "The Nexus (Heroic)", 15, nil, "Alliance Berserker, Alliance Cleric, Alliance Ranger, Azure Enforcer, Azure Magus, Azure Scale-Binder, Azure Skyrazor, Crazed Mana-Surge and 6 more" },
			{ "Utgarde Keep (Heroic)", 15, nil, "Dragonflayer Bonecrusher, Dragonflayer Forge Master, Dragonflayer Heartsplitter, Dragonflayer Ironhelm, Dragonflayer Metalworker, Dragonflayer Overseer, Dragonflayer Runecaster, Dragonflayer Spiritualist and 4 more" },
			{ "Utgarde Pinnacle (Heroic)", 15, nil, "Bloodthirsty Tundra Wolf, Dragonflayer Deathseeker, Dragonflayer Fanatic, Dragonflayer Seer, Ferocious Rhino, Frenzied Worgen, Massive Jormungar, Ravenous Furbolg and 5 more" },
			{ "Halls of Lightning", 10, nil, "Stormforged Construct, Stormforged Giant, Stormforged Mender" },
			{ "The Culling of Stratholme", 10, nil, "Bile Golem, Patchwork Construct" },
			{ "Utgarde Pinnacle", 10, nil, "Scourge Hulk" },
			{ "Halls of Lightning", 5, nil, "Blistering Steamrager, Hardened Steel Berserker, Hardened Steel Reaver, Hardened Steel Skycaller, Stormforged Runeshaper, Stormforged Sentinel, Stormforged Tactician, Stormfury Revenant and 5 more" },
			{ "The Culling of Stratholme", 5, nil, "Crypt Fiend, Devouring Ghoul, Enraging Ghoul" },
			{ "The Oculus", 5, nil, "Azure Inquisitor, Azure Spellbinder, Centrifuge Construct, Ring-Lord Conjurer, Ring-Lord Sorceress" },
			{ "Utgarde Pinnacle", 5, nil, "Bloodthirsty Tundra Wolf, Dragonflayer Deathseeker, Dragonflayer Fanatic, Dragonflayer Seer, Ferocious Rhino, Frenzied Worgen, Massive Jormungar, Ravenous Furbolg and 5 more" },
			{ "Ahn'kahet (Heroic)", 2, nil, "Ahn'kahar Swarmer, Plundering Geist" },
			{ "Azjol-Nerub", 2, nil, "Skittering Swarmer" },
			{ "Azjol-Nerub (Heroic)", 2, nil, "Anub'ar Brood Keeper" },
			{ "Drak'Tharon Keep (Heroic)", 2, nil, "Drakkari Bat" },
			{ "Gundrak (Heroic)", 2, nil, "Drakkari Frenzy, Drakkari Inciter" },
			{ "Halls of Lightning (Heroic)", 2, nil, "Cyclone, Slag" },
			{ "Halls of Stone (Heroic)", 2, nil, "Crystalline Shardling" },
			{ "The Culling of Stratholme (Heroic)", 2, nil, "Acolyte, Risen Zombie" },
			{ "The Nexus (Heroic)", 2, nil, "Crazed Mana-Wraith, Crystalline Frayer" },
			{ "Utgarde Keep (Heroic)", 2, nil, "Frenzied Geist, Savage Worg, Tunneling Ghoul" },
			{ "Utgarde Pinnacle (Heroic)", 2, nil, "Dragonflayer Spectator, Mindless Servant" },
			{ "Halls of Lightning", 1, nil, "Cyclone, Slag" },
			{ "The Culling of Stratholme", 1, nil, "Acolyte, Risen Zombie" },
			{ "The Oculus", 1, nil, "Azure Ring Guardian, Azure Ley-Whelp" },
			{ "The Oculus (Heroic)", 1, nil, "Azure Ring Guardian, Azure Ley-Whelp" },
		},
		quests = [[
11639;Revenge Upon Magmoth;250;;H;69;Borean Tundra;;
12064;Chains of the Anub'ar;250;;H;71;Dragonblight;;
12069;Return of the High Chief;500;;H;71;Dragonblight;;
12063;Strength of Icemist;150;;H;71;Dragonblight;;
12096;Strengthen the Ancients;250;;H;71;Dragonblight;;
12041;The Lost Empire;150;;H;71;Dragonblight;;
12090;Wanted: Gigantaur;350;;H;71;Dragonblight;;
12176;A Minor Substitution;250;;H;73;Grizzly Hills;;
12170;Blackriver Brawl;250;d;H;73;Grizzly Hills;;
12178;Delivery to Krenna;75;;H;73;Grizzly Hills;;
12175;Gray Worg Hides;250;;H;73;Grizzly Hills;;
12177;Jun'ik's Coverup;75;;H;73;Grizzly Hills;;
11282;A Lesson in Fear;250;;H;68;Howling Fjord;;
12481;Adding Injury to Insult;350;;H;68;Howling Fjord;;
11230;Ambushed!;150;;H;68;Howling Fjord;;
11285;Baleheim Must Burn!;150;;H;68;Howling Fjord;;
11309;Parts for the Job;250;;H;68;Howling Fjord;;
11424;Shield Hill;250;;H;68;Howling Fjord;;
11253;Sniff Out the Enemy;150;;H;68;Howling Fjord;;
11254;The Dragonskin Map;75;;H;68;Howling Fjord;;
11167;The New Plague;250;;H;68;Howling Fjord;;
11295;The Offensive Begins;10;;H;68;Howling Fjord;;
11229;The Windrunner Fleet;25;;H;68;Howling Fjord;;
11241;Trail of Fire;350;;H;68;Howling Fjord;;
11310;Warning: Some Assembly Required;250;;H;68;Howling Fjord;;
11423;The Enemy's Legacy;250;;H;70;Howling Fjord;;
11272;A Score to Settle;500;;H;68;Utgarde Keep;;]],
		rewards = { [7] = { 38452, 38460, 38458, 38456, 38454, 38461, 38462 }, [8] = { 50373, 44502, 44938 } },
	},
	["Hydraxian Waterlords"] = {
		kills = {
			{ "Molten Core", 150, nil, "Golemagg the Incinerator" },
			{ "Molten Core", 100, 6, "Baron Geddon, Garr, Gehennas, Lucifron, Magmadar, Shazzrah, Sulfuron Harbinger" },
			{ "Molten Core", 40, 5, "Firewalker, Flameguard, Lava Elemental, Lava Reaver, Molten Destroyer" },
			{ "Silithus", 25, 5, "Huricanian" },
			{ "Blackrock Spire", 20, 5, "Pyroguard Emberseer" },
			{ "Molten Core", 20, 5, "Ancient Core Hound, Firelord, Lava Surger, Molten Giant" },
			{ "Blackrock Depths", 15, 5, "Lord Incendius" },
			{ "Burning Steppes", 5, 4, "Greater Obsidian Elemental" },
			{ "Silithus", 5, 4, "Desert Rumbler, Dust Stormer" },
			{ "Silithus", 5, 5, "Desert Rager" },
			{ "Molten Core", 4, 6, "Core Rager" },
		},
		quests = [[
7486;A Hero's Reward;500;;;55;Azshara;;]],
	},
	["Ironforge"] = {
		quests = [[
554;Stormpike's Deciphering;250;;A;28;Alterac Mountains;;
514;Letter to Stormpike;75;;A;30;Alterac Mountains;;
7081;Alterac Valley Graveyards;250;r;A;51;Alterac Valley;;
7122;Capture a Mine;250;;A;51;Alterac Valley;;
7170;Earned Reverence;350;;A;51;Alterac Valley;;
8271;Hero of the Stormpike;10;;;51;Alterac Valley;;
7169;Honored Amongst the Guard;250;;A;51;Alterac Valley;;
7171;Legendary Heroes;500;;A;51;Alterac Valley;;
7162;Proving Grounds;250;;A;51;Alterac Valley;;
7168;Rise and Be Recognized;250;;A;51;Alterac Valley;;
7141;The Battle of Alterac;500;;A;51;Alterac Valley;;
7172;The Eye of Command;500;;A;51;Alterac Valley;;
7261;The Sovereign Imperative;250;;A;51;Alterac Valley;;
7102;Towers and Bunkers;250;;A;51;Alterac Valley;;
695;An Apprentice's Enchantment;25;;A;30;Arathi Highlands;;
696;Attack on the Tower;250;;A;30;Arathi Highlands;;
693;Wand over Fist;250;;A;30;Arathi Highlands;;
9523;Precious and Fragile Things Need Special Handling;250;;A;6;Azuremyst Isle;;
704;Agmond's Fate;250;;A;30;Badlands;;
738;Find Agmond;75;;A;30;Badlands;;
739;Murdaloc;250;;A;30;Badlands;;
708;The Black Box;150;;A;30;Badlands;;
1360;Reclaimed Treasures;250;;A;33;Badlands;;
719;A Dwarf and His Tools;250;;A;35;Badlands;;
720;A Sign of Hope;75;;A;35;Badlands;;
721;A Sign of Hope;250;;A;35;Badlands;;
722;Amulet of Secrets;250;;A;35;Badlands;;
762;An Ambassador of Evil;350;;A;35;Badlands;;
718;Mirages;150;;A;35;Badlands;;
725;Passing Word of a Threat;75;;A;35;Badlands;;
726;Passing Word of a Threat;150;;A;35;Badlands;;
723;Prospect of Faith;150;;A;35;Badlands;;
724;Prospect of Faith;250;;A;35;Badlands;;
733;Scrounging;250;;A;35;Badlands;;
2240;The Hidden Chamber;500;;A;35;Badlands;;
1139;The Lost Tablets of Will;500;;A;35;Badlands;;
17;Uldaman Reagent Run;250;;A;38;Badlands;;
706;Fiery Blaze Enchantments;250;;A;40;Badlands;;
2279;The Platinum Discs;350;;A;40;Badlands;;
971;Knowledge in the Deeps;75;;A;19;Blackfathom Deeps;;
4341;Kharan Mighthammer;500;;A;50;Blackrock Depths;;
4362;The Fate of the Kingdom;500;;A;50;Blackrock Depths;;
4286;The Good Stuff;500;;A;50;Blackrock Depths;;
3823;Extinguish the Firegut;250;;A;48;Burning Steppes;;
3824;Gor'tesh the Brute Lord;250;;A;48;Burning Steppes;;
3825;Ogre Head On A Stick = Party;250;;A;48;Burning Steppes;;
4283;FIFTY! YEP!;250;;A;50;Burning Steppes;;
1141;The Family and the Fishing Pole;250;;;10;Darkshore;;
2098;Gyromast's Retrieval;250;;;14;Darkshore;;
2078;Gyromast's Revenge;250;;;14;Darkshore;;
1138;Fruit of the Sea;250;;;15;Darkshore;;
729;The Absent Minded Prospector;150;;;15;Darkshore;;
731;The Absent Minded Prospector;350;;;15;Darkshore;;
741;The Absent Minded Prospector;150;;;15;Darkshore;;
942;The Absent Minded Prospector;250;;;15;Darkshore;;
943;The Absent Minded Prospector;350;;;15;Darkshore;;
730;Trouble In Darkshore?;75;;;14;Darnassus;;
1458;Reagents for Reclaimers Inc.;250;;A;30;Desolace;;
1459;Reagents for Reclaimers Inc.;250;;A;30;Desolace;;
1466;Reagents for Reclaimers Inc.;250;;A;30;Desolace;;
1467;Reagents for Reclaimers Inc.;250;;A;30;Desolace;;
1454;The Karnitol Shipwreck;250;;A;30;Desolace;;
1455;The Karnitol Shipwreck;75;;A;30;Desolace;;
1456;The Karnitol Shipwreck;250;;A;30;Desolace;;
1457;The Karnitol Shipwreck;150;;A;30;Desolace;;
170;A New Threat;250;;A;1;Dun Morogh;;
233;Coldridge Valley Mail Delivery;150;;A;1;Dun Morogh;;
234;Coldridge Valley Mail Delivery;150;;A;1;Dun Morogh;;
3107;Consecrated Rune;75;;A;1;Dun Morogh;;
179;Dwarven Outfitters;250;;A;1;Dun Morogh;;
3109;Encrypted Rune;75;;A;1;Dun Morogh;;
3108;Etched Rune;75;;A;1;Dun Morogh;;
3110;Hallowed Rune;75;;A;1;Dun Morogh;;
282;Senir's Observations;150;;;1;Dun Morogh;;
420;Senir's Observations;150;;A;1;Dun Morogh;;
3106;Simple Rune;75;;A;1;Dun Morogh;;
2160;Supplies to Tannok;25;;A;1;Dun Morogh;;
183;The Boar Hunter;250;;A;1;Dun Morogh;;
291;The Reports;75;;A;1;Dun Morogh;;
218;The Stolen Journal;350;;A;1;Dun Morogh;;
182;The Troll Cave;250;;A;1;Dun Morogh;;
319;A Favor for Evershine;150;;A;2;Dun Morogh;;
310;Bitter Rivals;25;;A;2;Dun Morogh;;
318;Evershine;25;;A;2;Dun Morogh;;
320;Return to Bellowfiz;350;;A;2;Dun Morogh;;
311;Return to Marleth;250;;A;2;Dun Morogh;;
317;Stocking Jetsteam;350;;A;2;Dun Morogh;;
400;Tools for Steelgrill;25;;A;2;Dun Morogh;;
3361;A Refugee's Quandary;250;;A;3;Dun Morogh;;
3365;Bring Back the Mug;250;;A;4;Dun Morogh;;
3364;Scalding Mornbrew Delivery;75;;A;4;Dun Morogh;;
313;The Grizzled Den;250;;A;4;Dun Morogh;;
5541;Ammo for Rumbleshot;250;;A;5;Dun Morogh;;
384;Beer Basted Boar Ribs;250;;A;5;Dun Morogh;;
315;The Perfect Stout;250;;A;5;Dun Morogh;;
432;Those Blasted Troggs!;150;;A;5;Dun Morogh;;
314;Protecting the Herd;250;;A;6;Dun Morogh;;
433;The Public Servant;150;;A;6;Dun Morogh;;
287;Frostmane Hold;150;;A;7;Dun Morogh;;
412;Operation Recombobulation;250;;A;7;Dun Morogh;;
312;Tundra MacGrann's Stolen Stash;250;;A;7;Dun Morogh;;
417;A Pilot's Revenge;150;;A;8;Dun Morogh;;
415;Rejold's New Brew;10;;A;8;Dun Morogh;;
413;Shimmer Stout;75;;A;8;Dun Morogh;;
414;Stout to Kadrell;150;;A;8;Dun Morogh;;
419;The Lost Pilot;75;;A;8;Dun Morogh;;
466;Search for Incendicite;250;;A;20;Dun Morogh;;
322;Blessed Arm;75;;;20;Duskwood;;
526;Lightforge Ingots;150;;A;20;Duskwood;;
324;The Lost Ingots;150;;A;20;Duskwood;;
11439;Fire Brigade Practice;75;;;1;Elwynn Forest;Hallow's End;
13741;A Blade Fit For A Champion;250;d;A;77;Icecrown;;
13685;A Valiant Of Ironforge;10;;A;77;Icecrown;;
13744;A Valiant's Field Training;250;d;A;77;Icecrown;;
13742;A Worthy Weapon;250;d;A;77;Icecrown;;
13851;At The Enemy's Gates;250;d;A;77;Icecrown;;
13743;The Edge Of Winter;250;d;A;77;Icecrown;;
13745;The Grand Melee;250;d;A;77;Icecrown;;
13713;The Valiant's Challenge;250;;A;77;Icecrown;;
13714;The Valiant's Charge;250;;A;77;Icecrown;;
13703;Valiant Of Ironforge;10;;A;77;Icecrown;;
14048;Can't Get Enough Turkey;150;d;A;1;Ironforge;;
14051;Don't Forget The Stuffing!;150;d;A;1;Ironforge;;
8813;One Commendation Signet;5;r;A;1;Ironforge;;21436x1
8834;One Commendation Signet;5;r;A;1;Ironforge;;21436x1
1578;Supplying the Front;250;;A;1;Ironforge;;
8821;Ten Commendation Signets;150;r;A;1;Ironforge;;21436x10
8835;Ten Commendation Signets;150;r;A;1;Ironforge;;21436x10
7063;The Feast of Winter Veil;500;;A;10;Ironforge;Winter Veil;
7802;A Donation of Wool;350;;A;12;Ironforge;;
686;A King's Tribute;75;;A;25;Ironforge;;
689;A King's Tribute;250;;A;25;Ironforge;;
700;A King's Tribute;250;;A;25;Ironforge;;
683;Sara Balloo's Plea;75;;A;25;Ironforge;;
637;Sully Balloo's Letter;250;;A;25;Ironforge;;
7803;A Donation of Silk;350;;A;26;Ironforge;;
2948;Gnome Improvement;250;;A;28;Ironforge;;
707;Ironband Wants You!;25;;A;30;Ironforge;;
1453;Reclaimers' Business in Desolace;75;;A;30;Ironforge;;
7804;A Donation of Mageweave;350;;A;40;Ironforge;;
3201;At Last!;250;;A;40;Ironforge;;
3371;Dwarven Justice;250;;A;40;Ironforge;;
2964;A Future Task;250;;A;45;Ironforge;;
3449;Arcane Runes;75;;A;45;Ironforge;;
2963;Portents of Uldum;10;;A;45;Ironforge;;
2977;Return to Ironforge;10;;A;45;Ironforge;;
2946;Seeing What Happens;250;;A;45;Ironforge;;
7805;A Donation of Runecloth;350;;A;50;Ironforge;;
7806;Additional Runecloth;75;r;A;50;Ironforge;;14047x20
3701;The Smoldering Ruins of Thaurissan;250;;A;50;Ironforge;;
3702;The Smoldering Ruins of Thaurissan;10;;A;50;Ironforge;;
418;Thelsamar Blood Sausages;250;;A;7;Loch Modan;;
307;Filthy Paws;350;;A;9;Loch Modan;;
1339;Mountaineer Stormpike's Task;75;;A;9;Loch Modan;;
1338;Stormpike's Order;250;;A;9;Loch Modan;;
256;WANTED: Chok'sul;250;;A;9;Loch Modan;;
454;After the Ambush;10;;A;10;Loch Modan;;
385;Crocolisk Hunting;250;;A;10;Loch Modan;;
298;Excavation Progress Report;25;;A;10;Loch Modan;;
6388;Gryth Thurden;25;;A;10;Loch Modan;;
6387;Honor Students;25;;A;10;Loch Modan;;
217;In Defense of the King's Lands;350;;A;10;Loch Modan;;
224;In Defense of the King's Lands;250;;A;10;Loch Modan;;
237;In Defense of the King's Lands;250;;A;10;Loch Modan;;
263;In Defense of the King's Lands;250;;A;10;Loch Modan;;
302;Powder to Ironband;25;;A;10;Loch Modan;;
309;Protecting the Shipment;250;;A;10;Loch Modan;;
416;Rat Catching;250;;A;10;Loch Modan;;
301;Report to Ironforge;75;;A;10;Loch Modan;;
273;Resupplying the Excavation;25;;A;10;Loch Modan;;
6392;Return to Brock;350;;A;10;Loch Modan;;
6391;Ride to Ironforge;75;;A;10;Loch Modan;;
267;The Trogg Threat;250;;A;10;Loch Modan;;
297;Gathering Idols;250;;A;13;Loch Modan;;
436;Ironband's Excavation;25;;A;13;Loch Modan;;
255;Mercenaries;250;;A;15;Loch Modan;;
161;A Dark Threat Looms;250;;A;16;Loch Modan;;
199;A Dark Threat Looms;250;;A;16;Loch Modan;;
250;A Dark Threat Looms;75;;A;16;Loch Modan;;
274;A Dark Threat Looms;25;;A;16;Loch Modan;;
278;A Dark Threat Looms;250;;A;16;Loch Modan;;
280;A Dark Threat Looms;75;;A;16;Loch Modan;;
283;A Dark Threat Looms;350;;A;16;Loch Modan;;
2500;Badlands Reagent Run;250;;A;36;Loch Modan;;
2501;Badlands Reagent Run II;250;;A;40;Loch Modan;;
3182;Proof of Deed;250;;A;40;Loch Modan;;
1050;Mythology of the Titans;500;;A;28;Scarlet Monastery;;
3372;Release Them;250;;A;40;Searing Gorge;;
3566;Rise, Obsidion!;500;;A;40;Searing Gorge;;
3367;Suntara Stones;250;;A;40;Searing Gorge;;
3181;The Horn of the Beast;250;;A;40;Searing Gorge;;
14024;Pumpkin Pie;75;;A;1;Stormwind City;Pilgrim's Bounty;
353;Stormpike's Delivery;250;;A;9;Stormwind City;;
690;Malin's Request;150;;A;30;Stormwind City;;
1448;In Search of The Temple;250;;A;38;Stormwind City;;
7642;Collection of Goods;500;;A;60;Stormwind City;;
7637;Emphasis on Sacrifice;350;;A;60;Stormwind City;;
7781;The Lord of Blackrock;500;;A;60;Stormwind City;;
7782;The Lord of Blackrock;500;;A;60;Stormwind City;;
1475;Into The Temple of Atal'Hakkar;500;;A;38;Sunken Temple;;
2991;Nekrum's Medallion;500;;A;40;Tanaris;;
168;Collecting Memories;250;;A;14;The Deadmines;;
167;Oh Brother. . .;250;;A;15;The Deadmines;;
1469;Rhapsody's Tale;150;;A;38;The Hinterlands;;
2990;Thadius Grimshade;75;;A;40;The Hinterlands;;
2992;The Divination;25;;A;40;The Hinterlands;;
378;The Fury Runs Deep;500;;A;22;The Stockade;;
470;Digging Through the Ooze;350;;;19;Wetlands;;
468;Report to Mountaineer Rockgar;25;;A;19;Wetlands;;
455;The Algaz Gauntlet;150;;A;19;Wetlands;;
305;In Search of The Excavation Team;75;;A;21;Wetlands;;
306;In Search of The Excavation Team;25;;A;21;Wetlands;;
294;Ormer's Revenge;250;;A;22;Wetlands;;
295;Ormer's Revenge;250;;A;22;Wetlands;;
296;Ormer's Revenge;350;;A;22;Wetlands;;
474;Defeat Nek'rosh;250;;A;23;Wetlands;;
465;Nek'rosh's Gambit;150;;A;23;Wetlands;;
473;Report to Captain Stoutfist;25;;A;23;Wetlands;;
464;War Banners;250;;A;23;Wetlands;;
472;Fall of Dun Modr;75;;;25;Wetlands;;
303;The Dark Iron War;250;;A;25;Wetlands;;
299;Uncovering the Past;250;;A;25;Wetlands;;
304;A Grim Task;250;;A;26;Wetlands;;
647;MacKreel's Moonshine;350;;A;28;Wetlands;;
631;The Thandol Span;250;;A;28;Wetlands;;
632;The Thandol Span;250;;A;28;Wetlands;;
633;The Thandol Span;250;;A;28;Wetlands;;
4864;Enraged Wildkin;250;;A;53;Winterspring;;
5244;The Ruins of Kel'Theril;10;;A;53;Winterspring;;
9896;Blacksting's Bane;250;;;60;Zangarmarsh;;
9901;Unfinished Business;250;;A;60;Zangarmarsh;;]],
		rewards = { [8] = { 46762 } },
	},
	["Keepers of Time"] = {
		kills = {
			{ "Old Hillsbrad Foothills (Heroic)", 15, nil, "Durnholde Rifleman, Durnholde Sentry, Durnholde Veteran, Durnholde Warden, Tarren Mill Guardsman, Tarren Mill Lookout, Tarren Mill Protector, Durnholde Armorer and 1 more" },
			{ "Old Hillsbrad Foothills", 8, nil, "Durnholde Rifleman, Durnholde Sentry, Durnholde Veteran, Durnholde Warden, Tarren Mill Guardsman, Tarren Mill Lookout, Tarren Mill Protector, Durnholde Armorer and 1 more" },
			{ "Old Hillsbrad Foothills (Heroic)", 3, nil, "Durnholde Tracking Hound" },
			{ "Old Hillsbrad Foothills", 1, nil, "Durnholde Tracking Hound" },
		},
		quests = [[
10284;Escape from Durnholde;1000;;;66;Caverns of Time;;
10298;Hero of the Brood;8000;;;66;Caverns of Time;;
10282;Old Hillsbrad;10;;;66;Caverns of Time;;
10285;Return to Andormu;3000;;;66;Caverns of Time;;
10283;Taretha's Diversion;1000;;;66;Caverns of Time;;
10296;The Black Morass;250;;;66;Caverns of Time;;
10277;The Caverns of Time;250;;;66;Caverns of Time;;
10297;The Opening of the Dark Portal;500;;;66;Caverns of Time;;
10279;To The Master's Lair;10;;;66;Caverns of Time;;
11382;Wanted: Aeonus's Hourglass;350;d;;70;Caverns of Time;;
11383;Wanted: Rift Lords;250;d;;70;Caverns of Time;;
11378;Wanted: The Epoch Hunter's Head;350;d;;70;Caverns of Time;;]],
		rewards = { [6] = { 35402, 35414, 35356, 35328, 35346, 35363, 35334, 35369, 35338, 35410, 35384, 35390, 35393, 35376, 35372, 29198, 28272, 25910, 33160, 22536, 30635, 29713 }, [7] = { 29185, 24181, 24174, 29184, 29186, 33158 }, [8] = { 29183, 29182, 29181, 33152, 31355, 31777 } },
	},
	["Kirin Tor"] = {
		quests = [[
13148;Necklace Repair;25;r;;77;;;43298x1
11671;A Race Against Time;250;;;69;Borean Tundra;;
11590;Abduction;250;;;69;Borean Tundra;;
11682;Dragonspeak;75;;;69;Borean Tundra;;
11914;Keep the Secret Safe;250;;;69;Borean Tundra;;
11576;Monitoring the Rift: Cleftcliff Anomaly;150;;;69;Borean Tundra;;
11582;Monitoring the Rift: Sundered Chasm;150;;;69;Borean Tundra;;
12728;Monitoring the Rift: Winterfin Cavern;350;;;69;Borean Tundra;;
11912;Nuts for Berries;250;;;69;Borean Tundra;;
11587;Prison Break;250;;;69;Borean Tundra;;
11900;Reading the Meters;250;;;69;Borean Tundra;;
11681;Rescuing Evanor;250;;;69;Borean Tundra;;
11910;Secrets of the Ancients;250;;;69;Borean Tundra;;
11663;Sharing Intelligence;10;;;69;Borean Tundra;;
11680;Taking Wing;10;;;69;Borean Tundra;;
11648;The Art of Persuasion;150;;;69;Borean Tundra;;
11646;The Borean Inquisition;25;;;69;Borean Tundra;;
11733;Traversing the Rift;150;;;69;Borean Tundra;;
14151;Cardinal Ruby;250;;;65;Dalaran;;
13103;Cheese for Glowergold;150;d;A;65;Dalaran;;
13115;Cheese for Glowergold;150;d;H;65;Dalaran;;
13101;Convention at the Legerdemain;150;d;A;65;Dalaran;;
13113;Convention at the Legerdemain;150;d;H;65;Dalaran;;
13100;Infused Mushroom Meatloaf;150;d;A;65;Dalaran;;
13112;Infused Mushroom Meatloaf;150;d;H;65;Dalaran;;
13107;Mustard Dogs!;150;d;A;65;Dalaran;;
13116;Mustard Dogs!;150;d;H;65;Dalaran;;
13102;Sewer Stew;150;d;A;65;Dalaran;;
13114;Sewer Stew;150;d;H;65;Dalaran;;
12958;Shipment: Blood Jade Amulet;25;d;;65;Dalaran;;
12962;Shipment: Bright Armor Relic;25;d;;65;Dalaran;;
12959;Shipment: Glowing Ivory Figurine;25;d;;65;Dalaran;;
12961;Shipment: Intricate Bone Figurine;25;d;;65;Dalaran;;
12963;Shipment: Shifting Sun Curio;25;d;;65;Dalaran;;
12960;Shipment: Wicked Sun Brooch;25;d;;65;Dalaran;;
12790;Learning to Leave and Return: the Magical Way;10;;;68;Dalaran;;
13833;Blood Is Thicker;250;d;;70;Dalaran;;
13834;Dangerously Delicious;250;d;;70;Dalaran;;
13836;Disarmed!;250;d;;70;Dalaran;;
13832;Jewel Of The Sewers;250;d;;70;Dalaran;;
13845;Sealed Vial of Poison;250;r;;70;Dalaran;;46005x1
13830;The Ghostfish;250;d;;70;Dalaran;;
14203;Waterlogged Recipe;250;r;;70;Dalaran;;48681x1
24431;Waterlogged Recipe;250;;;70;Dalaran;;
12791;The Magical Kingdom of Dalaran;10;;H;74;Dalaran;;
12794;The Magical Kingdom of Dalaran;10;;A;74;Dalaran;;
12796;The Magical Kingdom of Dalaran;10;;;74;Dalaran;;
12055;A Strange Device;75;;A;71;Dragonblight;;
12059;A Strange Device;75;;H;71;Dragonblight;;
12083;Atop the Woodlands;250;;A;71;Dragonblight;;
12084;Atop the Woodlands;250;;H;71;Dragonblight;;
12172;Attunement to Dalaran;250;;A;71;Dragonblight;;
12173;Attunement to Dalaran;250;;H;71;Dragonblight;;
12004;Prevent the Accord;350;;A;71;Dragonblight;;
12005;Prevent the Accord;350;;H;71;Dragonblight;;
12060;Projections and Plans;250;;A;71;Dragonblight;;
12061;Projections and Plans;250;;H;71;Dragonblight;;
11999;Rifle the Bodies;250;;H;71;Dragonblight;;
12000;Rifle the Bodies;250;;A;71;Dragonblight;;
12098;Search Indu'le Village;250;;A;71;Dragonblight;;
12106;Search Indu'le Village;250;;H;71;Dragonblight;;
12107;The End of the Line;350;;A;71;Dragonblight;;
12110;The End of the Line;350;;H;71;Dragonblight;;
12065;The Focus on the Beach;250;;A;71;Dragonblight;;
12066;The Focus on the Beach;250;;H;71;Dragonblight;;
11996;Your Presence is Required at Agmar's Hammer;10;;H;71;Dragonblight;;
11995;Your Presence is Required at Stars' Rest;10;;A;71;Dragonblight;;
24590;Lord Marrowgar Must Die!;250;w;;80;Icecrown Citadel;;
24580;Anub'Rekhan Must Die!;250;w;;80;Naxxramas;;
24582;Instructor Razuvious Must Die!;250;w;;80;Naxxramas;;
24581;Noth the Plaguebringer Must Die!;250;w;;80;Naxxramas;;
24583;Patchwerk Must Die!;250;w;;80;Naxxramas;;
24584;Malygos Must Die!;250;w;;80;The Eye of Eternity;;
13094;Have They No Shame?;350;;A;68;The Nexus;;
13095;Have They No Shame?;350;;H;68;The Nexus;;
11905;Postponing the Inevitable;350;;;69;The Nexus;;
11911;Quickening;250;;;69;The Nexus;;
24579;Sartharion Must Die!;250;w;;80;The Obsidian Sanctum;;
13159;Containment;500;;;75;The Violet Hold;;
24589;Lord Jaraxxus Must Die!;250;w;;80;Trial of the Crusader;;
24585;Flame Leviathan Must Die!;250;w;;80;Ulduar;;
24587;Ignis the Furnace Master Must Die!;250;w;;80;Ulduar;;
24586;Razorscale Must Die!;250;w;;80;Ulduar;;
24588;XT-002 Deconstructor Must Die!;250;w;;80;Ulduar;;]],
		rewards = { [5] = { 43157 }, [6] = { 44141, 44170, 44166, 44167, 44171 }, [7] = { 50368, 44173, 44176, 44179, 44174 }, [8] = { 44182, 44183, 44181, 44180, 41718, 42188 } },
	},
	["Knights of the Ebon Blade"] = {
		quests = [[
13166;The Battle For The Ebon Hold;500;;;55;Eastern Plaguelands;;
13165;Taking Back Acherus;10;;;55;Ebon Hold;;
12801;The Light of Dawn;3000;;;55;Ebon Hold;;
13152;A Visit to the Doctor;250;;;77;Icecrown;;
13174;Amidst the Confusion;250;;;77;Icecrown;;
13793;Among the Champions;250;d;A;77;Icecrown;;
13814;Among the Champions;250;d;H;77;Icecrown;;
13169;An Undead's Best Friend;250;;;77;Icecrown;;
13142;Banshee's Revenge;500;;;77;Icecrown;;
13863;Battle Before The Citadel;250;d;H;77;Icecrown;;
13864;Battle Before The Citadel;250;d;A;77;Icecrown;;
13329;Before the Gate of Horror;250;;H;77;Icecrown;;
13335;Before the Gate of Horror;250;;A;77;Icecrown;;
13106;Blackwatch;10;;;77;Icecrown;;
12810;Blood in the Water;250;;;77;Icecrown;;
13307;Bloodspattered Banners;250;;H;77;Icecrown;;
13334;Bloodspattered Banners;250;;A;77;Icecrown;;
12992;Crush Dem Vrykuls!;250;;;77;Icecrown;;
13120;Death's Gaze;250;;;77;Icecrown;;
13042;Deep in the Bowels of The Underhalls;250;;;77;Icecrown;;
13119;Destroying the Altars;250;;;77;Icecrown;;
12982;Ebon Blade Prisoners;250;;;77;Icecrown;;
12955;Eliminate the Competition;250;;;77;Icecrown;;
13133;Find the Ancient Hero;250;;;77;Icecrown;;
12893;Free Your Mind;350;;;77;Icecrown;;
12813;From Their Corpses, Rise!;250;d;;77;Icecrown;;
13171;From Whence They Came;250;;;77;Icecrown;;
13146;Generosity Abounds;250;;;77;Icecrown;;
12949;Get the Key;250;;;77;Icecrown;;
13212;He's Gone to Pieces;250;;;77;Icecrown;;
12939;Honor Challenge;250;;;77;Icecrown;;
13170;Honor is for the Weak;250;;;77;Icecrown;;
12891;I Have an Idea, But First...;250;;;77;Icecrown;;
12840;In Strict Confidence;250;;;77;Icecrown;;
12838;Intelligence Gathering;250;d;;77;Icecrown;;
12887;It's All Fun and Games;250;;A;77;Icecrown;;
12892;It's All Fun and Games;250;;H;77;Icecrown;;
13144;Killing Two Scourge With One Skeleton;250;;;77;Icecrown;;
12995;Leave Our Mark;250;d;;77;Icecrown;;
12951;Let the Baron Know;25;;;77;Icecrown;;
13147;Matchmaker;250;;;77;Icecrown;;
13143;New Recruit;250;;;77;Icecrown;;
12815;No Fly Zone;250;d;;77;Icecrown;;
13137;Not-So-Honorable Combat;350;;;77;Icecrown;;
13104;Once More Unto The Breach, Hero;10;;;77;Icecrown;;
13105;Once More Unto The Breach, Hero;10;;;77;Icecrown;;
13168;Parting Gifts;10;;;77;Icecrown;;
13220;Putting Olakin Back Together Again;250;;;77;Icecrown;;
13306;Raise the Barricades;250;;H;77;Icecrown;;
13332;Raise the Barricades;250;;A;77;Icecrown;;
13092;Reading the Bones;250;;;77;Icecrown;;
13093;Reading the Bones;10;r;;77;Icecrown;;43089x15
13059;Revenge for the Vargul;350;;;77;Icecrown;;
12847;Second Chances;350;;;77;Icecrown;;
13172;Seeds of Chaos;250;;;77;Icecrown;;
12943;Shadow Vault Decree;250;;;77;Icecrown;;
13328;Shatter the Shards;350;;H;77;Icecrown;;
13339;Shatter the Shards;350;;A;77;Icecrown;;
13069;Shoot 'Em Up;250;d;;77;Icecrown;;
13134;Spill Their Blood;250;;;77;Icecrown;;
13160;Stunning View;250;;;77;Icecrown;;
13791;Taking Battle To The Enemy;250;d;A;77;Icecrown;;
13813;Taking Battle To The Enemy;250;d;H;77;Icecrown;;
13125;The Air Stands Still;500;;;77;Icecrown;;
13091;The Art of Being a Water Terror;250;;;77;Icecrown;;
12999;The Bone Witch;10;;;77;Icecrown;;
12938;The Duke;10;;;77;Icecrown;;
13164;The Fate of Bloodbane;500;;;77;Icecrown;;
13235;The Flesh Giant Champion;350;;;77;Icecrown;;
12839;The Grand (Admiral's) Plan;250;;;77;Icecrown;;
13316;The Guardians of Corp'rethar;350;;H;77;Icecrown;;
13338;The Guardians of Corp'rethar;350;;A;77;Icecrown;;
13312;The Ironwall Rampart;350;;H;77;Icecrown;;
13337;The Ironwall Rampart;350;;A;77;Icecrown;;
13118;The Purging Of Scourgeholme;250;;;77;Icecrown;;
13163;The Rider of Blood;350;;;77;Icecrown;;
13162;The Rider of Frost;350;;;77;Icecrown;;
13161;The Rider of the Unholy;350;;;77;Icecrown;;
13795;The Scourgebane;10;;;77;Icecrown;;
13122;The Scourgestone;250;;;77;Icecrown;;
12898;The Shadow Vault;10;;A;77;Icecrown;;
12899;The Shadow Vault;10;;H;77;Icecrown;;
12807;The Story Thus Far...;10;;;77;Icecrown;;
13043;The Sum is Greater than the Parts;350;;;77;Icecrown;;
13145;The Vile Hold;250;;;77;Icecrown;;
13788;Threat From Above;250;d;A;77;Icecrown;;
13812;Threat From Above;250;d;H;77;Icecrown;;
13121;Through the Eye;250;;;77;Icecrown;;
13364;Tirion's Gambit;500;;H;77;Icecrown;;
13403;Tirion's Gambit;500;;A;77;Icecrown;;
12806;To the Rise with all Due Haste!;10;;;77;Icecrown;;
13085;Vaelen Has Returned;10;;;77;Icecrown;;
13084;Vandalizing Jotunheim;250;;;77;Icecrown;;
13155;Vereth the Cunning;75;;;77;Icecrown;;
13071;Vile Like Fire!;250;d;;77;Icecrown;;
13117;Where Are They Coming From?;150;;;77;Icecrown;;
12814;You'll Need a Gryphon;250;;;77;Icecrown;;
12631;An Invitation, of Sorts...;150;;;74;Zul'Drak;;
12713;Betrayal;500;;;74;Zul'Drak;;
12638;Close Call;75;;;74;Zul'Drak;;
12633;Darkness Calling;150;;;74;Zul'Drak;;
12648;Dressing Down;150;;;74;Zul'Drak;;
12677;Hazardous Materials;250;;;74;Zul'Drak;;
12661;Infiltrating Voltarus;250;;;74;Zul'Drak;;
12637;Near Miss;75;;;74;Zul'Drak;;
12676;Sabotage;250;;;74;Zul'Drak;;
12643;Silver Lining;250;;;74;Zul'Drak;;
12669;So Far, So Bad;250;;;74;Zul'Drak;;
12649;Suit Up!;150;;;74;Zul'Drak;;
12884;The Ebon Watch;25;;;74;Zul'Drak;;
12629;You Can Run, But You Can't Hide;250;;;74;Zul'Drak;;]],
		rewards = { [5] = { 41562, 43155 }, [6] = { 44138, 44242, 44512, 44243, 44241 }, [7] = { 50367, 41721, 44250, 44249, 44257, 44256, 44258, 42183 }, [8] = { 44302, 44303, 44306, 44305, 41725 } },
	},
	["Kurenai"] = {
		kills = {
			{ "Nagrand", 10, nil, "Warmaul Chef Bufferlo, Boulderfist Crusher, Boulderfist Hunter, Boulderfist Mage, Boulderfist Mystic, Boulderfist Warrior, Kil'sorrow Cultist, Kil'sorrow Ritualist and 10 more" },
			{ "Shadowmoon Valley", 10, nil, "Kil'sorrow Deathsworn" },
			{ "Terokkar Forest", 10, nil, "Boulderfist Invader" },
			{ "Nagrand", 2, nil, "Murkblood Scavenger" },
		},
		quests = [[
9924;Corki's Gone Missing Again!;500;;A;64;Nagrand;;
10108;Diplomatic Measures;150;;A;64;Nagrand;;
9917;Do My Eyes Deceive Me;500;;A;64;Nagrand;;
9923;HELP!;500;;A;64;Nagrand;;
11502;In Defense of Halaa;500;d;A;64;Nagrand;;
9933;Message to Telaar;700;;A;64;Nagrand;;
9920;Mo'mor the Breaker;10;;A;64;Nagrand;;
9871;Murkblood Invaders;500;;A;64;Nagrand;;
9918;Not On My Watch!;1000;;A;64;Nagrand;;
9873;Ortor My Old Friend...;500;;A;64;Nagrand;;
9878;Solving the Problem;500;;;64;Nagrand;;
9874;Stopping the Spread;500;;A;64;Nagrand;;
9921;The Ruins of Burning Blade;500;;A;64;Nagrand;;
9869;The Throne of the Elements;25;;A;64;Nagrand;;
9879;The Totem of Kar'dash;700;;A;64;Nagrand;;
9922;The Twin Clefts of Nagrand;700;;A;64;Nagrand;;
9936;Wanted: Giselda the Crone;500;;A;64;Nagrand;;
9940;Wanted: Zorbo the Advisor;500;;A;64;Nagrand;;
9955;Cho'war the Pillager;700;;A;65;Nagrand;;
9954;Corki's Ransom;500;;A;65;Nagrand;;
10476;Fierce Enemies;500;;A;65;Nagrand;;
10477;More Warbeads;500;r;A;65;Nagrand;;25433x10
9956;The Ravaged Caravan;700;;;65;Nagrand;;
9938;Wanted: Durn the Hungerer;700;;A;66;Nagrand;;
10116;Wanted: Chieftain Mummaki;500;;A;58;Zangarmarsh;;
9835;Ango'rosh Encroachment;500;;A;62;Zangarmarsh;;
10115;Daggerfen Deviance;500;;;62;Zangarmarsh;;
9833;Lines of Communication;500;;;62;Zangarmarsh;;
9905;Maktu's Revenge;500;;;62;Zangarmarsh;;
9834;Natural Armor;500;;A;62;Zangarmarsh;;
9839;Overlord Gorefist;500;;A;62;Zangarmarsh;;
9830;Stinger Venom;500;;;62;Zangarmarsh;;
9902;The Terror of Marshlight Lake;500;;;62;Zangarmarsh;;]],
		rewards = { [5] = { 29217 }, [6] = { 29219, 29144, 34175, 34173, 30444 }, [7] = { 29146, 29148, 29142, 29218, 30443 }, [8] = { 31830, 29227, 31832, 29229, 31834, 29230, 31836, 29231, 29138, 29140, 29136, 31774 } },
	},
	["Lower City"] = {
		kills = {
			{ "Auchenai Crypts (Heroic)", 250, nil, "Exarch Maladaar, Shirrak the Dead Watcher" },
			{ "Sethekk Halls (Heroic)", 250, nil, "Darkweaver Syth, Talon King Ikiss" },
			{ "Shadow Labyrinth (Heroic)", 250, nil, "Ambassador Hellmaw, Blackheart the Inciter, Grandmaster Vorpil, Murmur" },
			{ "Shadow Labyrinth", 120, nil, "Ambassador Hellmaw, Blackheart the Inciter, Grandmaster Vorpil, Murmur" },
			{ "Auchenai Crypts", 90, 4, "Exarch Maladaar, Shirrak the Dead Watcher" },
			{ "Sethekk Halls", 90, nil, "Darkweaver Syth, Talon King Ikiss" },
			{ "Shadow Labyrinth (Heroic)", 30, nil, "Fel Overseer, Malicious Instructor" },
			{ "Shadow Labyrinth", 24, nil, "Fel Overseer, Malicious Instructor" },
			{ "Auchenai Crypts (Heroic)", 18, nil, "Auchenai Monk, Auchenai Necromancer, Auchenai Soulpriest, Auchenai Vindicator" },
			{ "Auchenai Crypts (Heroic)", 15, nil, "Angered Skeleton, Raging Skeleton, Phasing Cleric, Phasing Soldier, Phasing Sorcerer, Phasing Stalker" },
			{ "Sethekk Halls (Heroic)", 15, nil, "Avian Darkhawk, Avian Warhawk, Cobalt Serpent, Sethekk Guard, Sethekk Initiate, Sethekk Oracle, Sethekk Prophet, Sethekk Ravenguard and 6 more" },
			{ "Shadow Labyrinth (Heroic)", 15, nil, "Cabal Acolyte, Cabal Assassin, Cabal Cultist, Cabal Deathsworn, Cabal Executioner, Cabal Fanatic, Cabal Ritualist, Cabal Shadow Priest and 4 more" },
			{ "Shadow Labyrinth", 12, nil, "Cabal Acolyte, Cabal Assassin, Cabal Cultist, Cabal Deathsworn, Cabal Executioner, Cabal Fanatic, Cabal Ritualist, Cabal Shadow Priest and 4 more" },
			{ "Auchenai Crypts", 10, 4, "Auchenai Monk, Auchenai Soulpriest, Auchenai Vindicator" },
			{ "Auchenai Crypts", 10, nil, "Raging Soul" },
			{ "Sethekk Halls", 9, nil, "Avian Darkhawk, Avian Warhawk, Cobalt Serpent, Sethekk Guard, Sethekk Initiate, Sethekk Oracle, Sethekk Prophet, Sethekk Ravenguard and 6 more" },
			{ "Auchenai Crypts", 8, 4, "Angered Skeleton, Raging Skeleton, Phasing Soldier, Phasing Stalker" },
			{ "Auchenai Crypts", 8, nil, "Phasing Cleric, Phasing Sorcerer" },
			{ "Auchenai Crypts (Heroic)", 3, nil, "Reanimated Bones" },
			{ "Shadow Labyrinth (Heroic)", 3, nil, "Cabal Familiar, Fel Guardhound, Maiden of Discipline" },
			{ "Sethekk Halls", 2, nil, "Avian Ripper" },
			{ "Sethekk Halls (Heroic)", 2, nil, "Avian Ripper" },
			{ "Shadow Labyrinth", 2, nil, "Cabal Familiar, Fel Guardhound, Maiden of Discipline" },
			{ "Auchenai Crypts", 1, 4, "Reanimated Bones" },
		},
		quests = [[
10831;Becoming a Mooncloth Tailor;150;;;60;Shattrath City;;
10833;Becoming a Shadoweave Tailor;150;;;60;Shattrath City;;
10832;Becoming a Spellfire Tailor;150;;;60;Shattrath City;;
10902;Master of Elixirs;250;;;68;Shattrath City;;
10878;Before Darkness Falls;250;;;62;Terokkar Forest;;
10880;Cabal Orders;75;;;62;Terokkar Forest;;
10887;Escaping the Tomb;250;;;62;Terokkar Forest;;
10852;Missing Friends;250;;;62;Terokkar Forest;;
10918;More Feathers;250;r;;62;Terokkar Forest;;25719x30
10889;Return to Shattrath;150;;;62;Terokkar Forest;;
10863;Secrets of the Arakkoa;75;;A;62;Terokkar Forest;;
10849;Seek Out Kirrik;25;;;62;Terokkar Forest;;
10862;Surrender to the Horde;75;;H;62;Terokkar Forest;;
10847;The Eyes of Skettis;250;;;62;Terokkar Forest;;
10917;The Outcast's Plight;250;;;62;Terokkar Forest;;
10881;The Shadow Tomb;350;;;62;Terokkar Forest;;
10879;The Skettis Offensive;500;;;62;Terokkar Forest;;
10861;Veil Lithic: Preemptive Strike;250;;;62;Terokkar Forest;;
10848;Veil Rhaze: Unliving Evil;250;;;62;Terokkar Forest;;
10874;Veil Shalas: Signal Fires;250;;;62;Terokkar Forest;;
10839;Veil Skith: Darkstone of Terokk;250;;;62;Terokkar Forest;;
10914;A Hero Is Needed;250;;;63;Terokkar Forest;;
10913;An Improper Burial;250;;;63;Terokkar Forest;;
10922;Digging Through Bones;250;;;63;Terokkar Forest;;
10929;Fumping;250;;;63;Terokkar Forest;;
10031;Helping the Lost Find Their Way;250;;;63;Terokkar Forest;;
10030;Recover the Bones;250;;;63;Terokkar Forest;;
10898;Skywing;350;;;63;Terokkar Forest;;
10930;The Big Bone Worm;350;;;63;Terokkar Forest;;
10915;The Fallen Exarch;250;;;63;Terokkar Forest;;
10840;The Tomb of Lights;250;;;63;Terokkar Forest;;
10842;Vengeful Souls;250;;;63;Terokkar Forest;;
10097;Brother Against Brother;350;;;65;Terokkar Forest;;
10178;Find Spy To'gun;250;;;68;Terokkar Forest;;
10095;Into the Heart of the Labyrinth;500;;;68;Terokkar Forest;;
10094;The Codex of Blood;350;;;68;Terokkar Forest;;
10091;The Soul Devices;350;;;68;Terokkar Forest;;
10177;Trouble at Auchindoun;150;;;68;Terokkar Forest;;
11376;Wanted: Malicious Instructors;250;d;;70;Terokkar Forest;;
11375;Wanted: Murmur's Whisper;350;d;;70;Terokkar Forest;;
11374;Wanted: The Exarch's Soul Gem;350;d;;70;Terokkar Forest;;
11372;Wanted: The Headfeathers of Ikiss;350;d;;70;Terokkar Forest;;]],
		rewards = { [5] = { 23138 }, [6] = { 35405, 35412, 35357, 35331, 35344, 35361, 35335, 35370, 35340, 35411, 35382, 35389, 35391, 35378, 35373, 29199, 30633, 22538, 30833 }, [7] = { 24179, 24175, 30836, 30841, 30835, 30846, 22910, 33157, 34200 }, [8] = { 30832, 30834, 30830, 33148, 31357, 31778 } },
	},
	["Magram Clan Centaur"] = {
		kills = {
			{ "Desolace", 25, 5, "Khan Shaka" },
			{ "Desolace", 20, 5, "Gelkis Earthcaller, Gelkis Marauder, Gelkis Mauler, Gelkis Outrunner, Gelkis Rumbler, Gelkis Scout, Gelkis Stamper, Gelkis Windchaser" },
		},
		quests = [[
1385;Brutal Politics;250;;A;30;Desolace;;
1367;Magram Alliance;250;;H;30;Desolace;;]],
	},
	["Netherwing"] = {
		quests = [[
11041;A Job Unfinished...;250;;;70;Shadowmoon Valley;;
11020;A Slow Death;250;d;;70;Shadowmoon Valley;;
11050;Accepting All Eggs;250;r;;70;Shadowmoon Valley;;32506x1
10870;Ally of the Netherwing;42000;;;70;Shadowmoon Valley;;
11083;Crazed and Confused;350;;;70;Shadowmoon Valley;;
11086;Disrupting the Twilight Portal;500;d;;70;Shadowmoon Valley;;
11071;Dragonmaw Race: Captain Skyshatter;1000;;;70;Shadowmoon Valley;;
11068;Dragonmaw Race: Corlok the Vet;500;;;70;Shadowmoon Valley;;
11064;Dragonmaw Race: The Ballad of Oldie McOld;350;;;70;Shadowmoon Valley;;
11067;Dragonmaw Race: Trope the Filth-Belcher;350;;;70;Shadowmoon Valley;;
11069;Dragonmaw Race: Wing Commander Ichman;500;;;70;Shadowmoon Valley;;
11070;Dragonmaw Race: Wing Commander Mulverick;500;;;70;Shadowmoon Valley;;
11077;Dragons are the Least of Our Problems;350;d;;70;Shadowmoon Valley;;
11092;Hail, Commander!;500;;;70;Shadowmoon Valley;;
11013;In Service of the Illidari;250;;;70;Shadowmoon Valley;;
11094;Kill Them All!;250;;;70;Shadowmoon Valley;;
11099;Kill Them All!;250;;;70;Shadowmoon Valley;;
11108;Lord Illidan Stormrage;1000;;;70;Shadowmoon Valley;;
11018;Nethercite Ore;250;d;;70;Shadowmoon Valley;;
11017;Netherdust Pollen;250;d;;70;Shadowmoon Valley;;
11016;Nethermine Flayer Hide;250;d;;70;Shadowmoon Valley;;
11015;Netherwing Crystals;250;d;;70;Shadowmoon Valley;;
11054;Overseeing and You: Making the Right Choices;250;;;70;Shadowmoon Valley;;
11076;Picking Up The Pieces...;350;d;;70;Shadowmoon Valley;;
11053;Rise, Overseer!;250;;;70;Shadowmoon Valley;;
11082;Seeker of Truth;500;;;70;Shadowmoon Valley;;
11084;Stand Tall, Captain!;500;;;70;Shadowmoon Valley;;
11090;Subdue the Subduer;500;;;70;Shadowmoon Valley;;
11055;The Booterang: A Cure For The Common Worthless Peon;350;d;;70;Shadowmoon Valley;;
11097;The Deadliest Trap Ever Laid;500;d;;70;Shadowmoon Valley;;
11101;The Deadliest Trap Ever Laid;500;d;;70;Shadowmoon Valley;;
11081;The Great Murkblood Revolt;350;;;70;Shadowmoon Valley;;
11049;The Great Netherwing Egg Hunt;350;;;70;Shadowmoon Valley;;
11075;The Netherwing Mines;75;;;70;Shadowmoon Valley;;
11035;The Not-So-Friendly Skies...;250;d;;70;Shadowmoon Valley;;
11089;The Soul Cannon of Reth'hedron;500;;;70;Shadowmoon Valley;;]],
	},
	["Ogri'la"] = {
		quests = [[
11060;A Crystalforged Darkrune;10;;;70;Blade's Edge Mountains;;
11061;A Father's Duty;250;;;70;Blade's Edge Mountains;;
11079;A Fel Whip For Gahk;500;;;70;Blade's Edge Mountains;;
11091;A Special Thank You;10;;;70;Blade's Edge Mountains;;
11058;An Apexis Relic;250;;;70;Blade's Edge Mountains;;
11051;Banish More Demons;350;d;;70;Blade's Edge Mountains;;
11026;Banish the Demons;350;;;70;Blade's Edge Mountains;;
11023;Bomb Them Again!;500;d;;70;Blade's Edge Mountains;;
11010;Bombing Run;500;;;70;Blade's Edge Mountains;;
11102;Bombing Run;500;;;70;Blade's Edge Mountains;;
11059;Guardian of the Monument;500;;;70;Blade's Edge Mountains;;
11009;Ogre Heaven;25;;;70;Blade's Edge Mountains;;
11030;Our Boy Wants To Be A Skyguard Ranger;250;;;70;Blade's Edge Mountains;;
11025;The Crystals;250;;;70;Blade's Edge Mountains;;
11080;The Relic's Emanation;350;d;;70;Blade's Edge Mountains;;
11066;Wrangle More Aether Rays!;350;d;;70;Blade's Edge Mountains;;
11065;Wrangle Some Aether Rays!;350;;;70;Blade's Edge Mountains;;
11027;Yous Have Da Darkrune?;10;r;;70;Blade's Edge Mountains;;32643x1]],
		rewards = { [6] = { 32783, 32784 }, [7] = { 32653, 32650, 32654, 32652 }, [8] = { 32651, 32645, 32647, 32648, 32828 } },
	},
	["Orgrimmar"] = {
		quests = [[
7124;Capture a Mine;250;;H;51;Alterac Valley;;
7165;Earned Reverence;350;;;51;Alterac Valley;;
8272;Hero of the Frostwolf;10;;;51;Alterac Valley;;
7164;Honored Amongst the Clan;250;;H;51;Alterac Valley;;
7241;In Defense of Frostwolf;250;;H;51;Alterac Valley;;
7166;Legendary Heroes;500;;H;51;Alterac Valley;;
7161;Proving Grounds;250;;;51;Alterac Valley;;
7163;Rise and Be Recognized;250;;H;51;Alterac Valley;;
7142;The Battle for Alterac;500;;H;51;Alterac Valley;;
7167;The Eye of Command;500;;H;51;Alterac Valley;;
7082;The Graveyards of Alterac;250;r;H;51;Alterac Valley;;
7101;Towers and Bunkers;250;;H;51;Alterac Valley;;
701;Guile of the Raptor;250;;H;29;Arathi Highlands;;
702;Guile of the Raptor;25;;H;29;Arathi Highlands;;
847;Guile of the Raptor;250;;H;29;Arathi Highlands;;
655;Hammerfall;25;;H;29;Arathi Highlands;;
672;Raising Spirits;250;;H;29;Arathi Highlands;;
674;Raising Spirits;25;;H;29;Arathi Highlands;;
675;Raising Spirits;25;;H;29;Arathi Highlands;;
677;Call to Arms;250;;H;30;Arathi Highlands;;
678;Call to Arms;250;;H;30;Arathi Highlands;;
679;Call to Arms;250;;H;30;Arathi Highlands;;
680;The Real Threat;350;;H;30;Arathi Highlands;;
640;The Broken Sigil;250;;H;32;Arathi Highlands;;
6543;The Warsong Reports;350;;H;17;Ashenvale;;
6544;Torek's Assault;350;;H;20;Ashenvale;;
216;Between a Rock and a Thistlefur;250;;H;21;Ashenvale;;
6571;Warsong Supplies;350;;H;22;Ashenvale;;
25;Stonetalon Standstill;250;;H;23;Ashenvale;;
1918;The Befouled Element;25;;H;23;Ashenvale;;
6504;The Lost Pages;250;;H;23;Ashenvale;;
9534;Destroy the Legion;250;;H;27;Ashenvale;;
9535;Diabolical Plans;75;;H;27;Ashenvale;;
9536;Never Again!;350;;H;27;Ashenvale;;
1419;Coyote Thieves;250;;H;30;Badlands;;
1420;Report to Helgrum;150;;H;30;Badlands;;
2340;Deliver the Gems;75;;H;37;Badlands;;
2283;Necklace Recovery;150;;;37;Badlands;;
2284;Necklace Recovery, Take 2;500;;;37;Badlands;;
782;Broken Alliances;250;;H;40;Badlands;;
793;Broken Alliances;350;;H;40;Badlands;;
3981;Commander Gor'shak;500;;H;48;Blackrock Depths;;
4081;KILL ON SIGHT: Dark Iron Dwarves;500;;H;48;Blackrock Depths;;
4082;KILL ON SIGHT: High Ranking Dark Iron Officials;500;;H;48;Blackrock Depths;;
3982;What Is Going On?;500;;H;48;Blackrock Depths;;
4001;What Is Going On?;350;;H;48;Blackrock Depths;;
4132;Operation: Death to Angerforge;500;;H;52;Blackrock Depths;;
4121;Precarious Predicament;350;;H;52;Blackrock Depths;;
4983;Bijou's Reconnaissance Report;250;;;55;Blackrock Spire;;
4974;For The Horde!;500;;H;55;Blackrock Spire;;
4724;The Pack Mistress;500;;H;55;Blackrock Spire;;
4903;Warlord's Command;500;;H;55;Blackrock Spire;;
13257;Herald of War;250;;H;71;Borean Tundra;;
1366;Centaur Bounty;350;;H;30;Desolace;;
1365;Khan Dez'hepah;350;;H;30;Desolace;;
1361;Regthar Deathgate;25;;H;30;Desolace;;
1362;The Kolkar of Desolace;25;;H;30;Desolace;;
2841;Rig Wars;500;;H;25;Dun Morogh;;
2161;A Peon's Burden;25;;H;1;Durotar;;
794;Burning Blade Medallion;500;;H;1;Durotar;;
14061;Can't Get Enough Turkey;150;d;H;1;Durotar;;
788;Cutting Teeth;250;;H;1;Durotar;;
14062;Don't Forget The Stuffing!;150;d;H;1;Durotar;;
3088;Encrypted Parchment;75;;H;1;Durotar;;
3087;Etched Parchment;75;;H;1;Durotar;;
4402;Galgar's Cactus Apple Surprise;500;;;1;Durotar;;
805;Report to Sen'jin Village;75;;H;1;Durotar;;
3089;Rune-Inscribed Parchment;75;;H;1;Durotar;;
790;Sarkoth;250;;;1;Durotar;;
804;Sarkoth;25;;;1;Durotar;;
2383;Simple Parchment;75;;H;1;Durotar;;
789;Sting of the Scorpid;250;;H;1;Durotar;;
3090;Tainted Parchment;75;;H;1;Durotar;;
830;The Admiral's Orders;250;;H;1;Durotar;;
831;The Admiral's Orders;250;;H;1;Durotar;;
787;The New Horde;75;;;1;Durotar;;
1499;Vile Familiars;10;;H;1;Durotar;;
4641;Your Place In The World;75;;H;1;Durotar;;
792;Vile Familiars;350;;H;2;Durotar;;
825;From The Wreckage....;250;;H;3;Durotar;;
5441;Lazy Peons;350;;;3;Durotar;;
6394;Thazz'ril's Pick;350;;;3;Durotar;;
784;Vanquish the Betrayers;250;;H;3;Durotar;;
809;Ak'Zeloth;75;;H;4;Durotar;;
832;Burning Shadows;150;;H;4;Durotar;;
791;Carry Your Weight;250;;H;4;Durotar;;
806;Dark Storms;250;;H;4;Durotar;;
828;Margoz;10;;H;4;Durotar;;
808;Minshina's Skull;250;;H;4;Durotar;;
829;Neeru Fireblade;75;;H;4;Durotar;;
823;Report to Orgnil;75;;H;4;Durotar;;
827;Skull Rock;250;;H;4;Durotar;;
826;Zalazane;250;;H;4;Durotar;;
818;A Solvent Spirit;250;;H;5;Durotar;;
817;Practical Prey;250;;H;5;Durotar;;
786;Thwarting Kolkar Aggression;250;;H;5;Durotar;;
815;Break a Few Eggs;250;;H;6;Durotar;;
837;Encroachment;150;;H;6;Durotar;;
812;Need for a Cure;350;;H;7;Durotar;;
835;Securing the Lines;250;;;7;Durotar;;
834;Winds in the Desert;250;;;7;Durotar;;
816;Lost But Not Forgotten;250;;H;8;Durotar;;
924;The Demon Seed;350;;H;9;Durotar;;
840;Conscript of the Horde;75;;H;10;Durotar;;
842;Crossroads Conscription;250;;H;10;Durotar;;
1261;Marg Speaks;250;;H;30;Dustwallow Marsh;;
1262;Report to Zor;250;;H;30;Dustwallow Marsh;;
7541;Service to the Horde;350;;H;30;Dustwallow Marsh;;
1238;The Lost Report;150;;H;30;Dustwallow Marsh;;
1239;The Severed Head;150;;H;30;Dustwallow Marsh;;
1202;The Theramore Docks;250;;H;30;Dustwallow Marsh;;
1201;Theramore Spies;250;;H;30;Dustwallow Marsh;;
13189;Warchief's Blessing;6000;;H;55;Eastern Plaguelands;;
6162;A Husband's Last Battle;250;;H;46;Felwood;;
4521;Wild Guardians;250;;H;52;Felwood;;
4721;Wild Guardians;250;;H;52;Felwood;;
4741;Wild Guardians;250;;H;52;Felwood;;
2976;A Grim Discovery;350;;H;37;Feralas;;
2974;A Grim Discovery;250;;H;38;Feralas;;
2973;A New Cloak's Sheen;250;;H;38;Feralas;;
2979;Dark Ceremony;250;;H;38;Feralas;;
2987;Gordunni Cobalt;250;;H;38;Feralas;;
2978;The Gordunni Scroll;75;;H;38;Feralas;;
2975;The Ogres of Feralas;150;;H;38;Feralas;;
2980;The Ogres of Feralas;250;;H;38;Feralas;;
3121;A Strange Request;75;;H;40;Feralas;;
9438;Messenger to Thrall;500;;H;60;Hellfire Peninsula;;
498;The Rescue;350;;H;17;Hillsbrad Foothills;;
506;Blackmoore's Legacy;150;;;29;Hillsbrad Foothills;;
503;Gol'dir;250;;H;29;Hillsbrad Foothills;;
533;Infiltration;250;;H;29;Hillsbrad Foothills;;
508;Taretha's Gift;350;;;29;Hillsbrad Foothills;;
13762;A Blade Fit For A Champion;250;d;H;77;Icecrown;;
13691;A Valiant Of Orgrimmar;10;;H;77;Icecrown;;
13765;A Valiant's Field Training;250;d;H;77;Icecrown;;
13763;A Worthy Weapon;250;d;H;77;Icecrown;;
13856;At The Enemy's Gates;250;d;H;77;Icecrown;;
13764;The Edge Of Winter;250;d;H;77;Icecrown;;
13767;The Grand Melee;250;d;H;77;Icecrown;;
13726;The Valiant's Challenge;250;;H;77;Icecrown;;
13697;The Valiant's Charge;250;;H;77;Icecrown;;
13707;Valiant Of Orgrimmar;10;;H;77;Icecrown;;
8815;One Commendation Signet;5;r;H;1;Orgrimmar;;21438x1
8823;Ten Commendation Signets;150;r;H;1;Orgrimmar;;21438x10
5726;Hidden Enemies;250;;H;9;Orgrimmar;;
5727;Hidden Enemies;75;;H;9;Orgrimmar;;
5730;Hidden Enemies;350;;H;9;Orgrimmar;;
7826;A Donation of Wool;350;;H;12;Orgrimmar;;
9626;Meeting the Warchief;250;;H;15;Orgrimmar;;
9813;Meeting the Warchief;250;;H;15;Orgrimmar;;
7827;A Donation of Silk;350;;H;26;Orgrimmar;;
2950;Nogg's Ring Redo;250;;;28;Orgrimmar;;
1146;The Swarm Grows;150;;H;29;Orgrimmar;;
1431;Alliance Relations;25;;;30;Orgrimmar;;
1432;Alliance Relations;75;;;30;Orgrimmar;;
1436;Alliance Relations;250;;H;30;Orgrimmar;;
2981;A Threat in Feralas;25;;H;38;Orgrimmar;;
7831;A Donation of Mageweave;350;;H;40;Orgrimmar;;
81;Ripple Delivery;250;;;42;Orgrimmar;;
650;Ripple Recovery;250;;;42;Orgrimmar;;
3504;Betrayed;75;;;44;Orgrimmar;;
3505;Betrayed;150;;;44;Orgrimmar;;
3506;Betrayed;150;;;44;Orgrimmar;;
3507;Betrayed;350;;;44;Orgrimmar;;
7824;A Donation of Runecloth;350;;H;50;Orgrimmar;;
7832;Additional Runecloth;75;r;H;50;Orgrimmar;;14047x20
4494;March of the Silithid;10;;;50;Orgrimmar;;
4941;Eitrigg's Wisdom;250;;H;55;Orgrimmar;;
7783;The Lord of Blackrock;500;;H;60;Orgrimmar;;
7784;The Lord of Blackrock;500;;H;60;Orgrimmar;;
7490;Victory for the Horde;500;;H;60;Orgrimmar;;
13266;A Life Without Regret;10;;H;71;Orgrimmar;;
24429;A Most Puzzling Circumstance;500;;;80;Orgrimmar;;
5728;Hidden Enemies;500;;H;9;Ragefire Chasm;;
11361;Fire Training;75;;;1;Silvermoon City;Hallow's End;
1062;Goblin Invaders;250;;H;13;Stonetalon Mountains;;
1068;Shredding Machines;250;;H;13;Stonetalon Mountains;;
1061;The Spirits of Stonetalon;25;;H;13;Stonetalon Mountains;;
570;Mok'thardin's Enchantment;250;;H;33;Stranglethorn Vale;;
571;Mok'thardin's Enchantment;250;;H;33;Stranglethorn Vale;;
572;Mok'thardin's Enchantment;250;;H;33;Stranglethorn Vale;;
573;Mok'thardin's Enchantment;350;;H;33;Stranglethorn Vale;;
568;The Defense of Grom'gol;250;;H;33;Stranglethorn Vale;;
569;The Defense of Grom'gol;250;;H;33;Stranglethorn Vale;;
1445;The Temple of Atal'Hakkar;500;;;38;Sunken Temple;;
1418;Neeka Bloodscar;75;;H;30;Swamp of Sorrows;;
1428;Continued Threat;250;;H;35;Swamp of Sorrows;;
1430;Fresh Meat;250;;H;35;Swamp of Sorrows;;
698;Lack of Surplus;250;;H;35;Swamp of Sorrows;;
699;Lack of Surplus;250;;H;35;Swamp of Sorrows;;
1426;Threat From the Sea;350;;H;35;Swamp of Sorrows;;
1427;Threat From the Sea;250;;H;35;Swamp of Sorrows;;
1424;Pool of Tears;350;;H;38;Swamp of Sorrows;;
855;Centaur Bracers;350;;H;9;The Barrens;;
871;Disrupt the Attacks;250;;H;9;The Barrens;;
869;Raptor Thieves;250;;H;9;The Barrens;;
3281;Stolen Silver;250;;H;9;The Barrens;;
5041;Supplies for the Crossroads;250;;H;9;The Barrens;;
872;The Disruption Ends;250;;H;9;The Barrens;;
6385;Doras the Wind Rider Master;25;;H;10;The Barrens;;
881;Echeyakee;350;;H;10;The Barrens;;
6365;Meats to Orgrimmar;25;;H;10;The Barrens;;
844;Plainstrider Menace;250;;H;10;The Barrens;;
903;Prowlers of the Barrens;250;;H;10;The Barrens;;
6386;Return to the Crossroads.;350;;H;10;The Barrens;;
6384;Ride to Orgrimmar;75;;H;10;The Barrens;;
905;The Angry Scytheclaws;250;;H;10;The Barrens;;
845;The Zhevra;250;;H;10;The Barrens;;
819;Chen's Empty Keg;250;;H;11;The Barrens;;
821;Chen's Empty Keg;350;;H;11;The Barrens;;
822;Chen's Empty Keg;75;r;H;11;The Barrens;;4898x5,4897x1,4896x1
4021;Counterattack!;350;;H;11;The Barrens;;
852;Hezrul Bloodmark;150;;H;11;The Barrens;;
850;Kolkar Leaders;150;;H;11;The Barrens;;
851;Verog the Dervish;150;;H;11;The Barrens;;
875;Harpy Lieutenants;250;;H;12;The Barrens;;
867;Harpy Raiders;250;;H;12;The Barrens;;
876;Serena Bloodfeather;350;;H;12;The Barrens;;
5052;Blood Shards of Agamaggan;150;;H;14;The Barrens;;
899;Consumed by Hatred;350;;H;14;The Barrens;;
4921;Lost in Battle;150;;H;14;The Barrens;;
878;Tribes at War;250;;H;14;The Barrens;;
862;Dig Rat Stew;250;;H;15;The Barrens;;
3514;Horde Presence;350;;H;15;The Barrens;;
3513;The Runed Scroll;350;;H;15;The Barrens;;
879;Betrayal from Within;150;;H;17;The Barrens;;
906;Betrayal from Within;500;;H;17;The Barrens;;
893;Weapons of Choice;250;;H;17;The Barrens;;
1153;A New Ore Sample;250;;H;25;The Barrens;;
1145;The Swarm Grows;75;;H;29;The Barrens;;
1444;Return to Fel'Zerul;350;;H;38;The Hinterlands;;
77;A Sticky Situation;250;;;42;The Hinterlands;;
1184;Parts of the Swarm;75;;H;28;Thousand Needles;;
1147;The Swarm Grows;250;;H;29;Thousand Needles;;
14043;Candied Sweet Potatoes;75;;H;1;Thunder Bluff;Pilgrim's Bounty;
8840;One Commendation Signet;5;r;H;1;Undercity;;21438x1
14040;Pumpkin Pie;75;;H;1;Undercity;Pilgrim's Bounty;
14047;Slow-roasted Turkey;75;;H;1;Undercity;Pilgrim's Bounty;
8841;Ten Commendation Signets;150;r;H;1;Undercity;;21438x10
13267;The Battle For The Undercity;500;;H;71;Undercity;;
4882;Guarding Secrets;75;;H;52;Winterspring;;]],
	},
	["Ratchet"] = {
		kills = {
			{ "The Barrens", 25, 6, "Baron Longshore" },
			{ "The Barrens", 5, 5, "Southsea Brigand, Southsea Cannoneer, Southsea Cutthroat, Southsea Privateer" },
		},
		quests = [[
6441;Satyr Horns;250;;H;21;Ashenvale;;
5501;Bone Collector;150;;;29;Desolace;;
5821;Bodyguard for Hire;250;;;30;Desolace;;
5561;Kodo Roundup;150;;;30;Desolace;;
835;Securing the Lines;250;;;7;Durotar;;
834;Winds in the Desert;250;;;7;Durotar;;
1270;Stinky's Escape;250;;H;30;Dustwallow Marsh;;
1094;Further Instructions;75;;;16;Stonetalon Mountains;;
1095;Further Instructions;75;;;16;Stonetalon Mountains;;
1096;Gerenzo Wrenchwhistle;250;;;16;Stonetalon Mountains;;
1093;Super Reaper 6000;250;;;16;Stonetalon Mountains;;
1090;Gerenzo's Orders;350;;;17;Stonetalon Mountains;;
1092;Gerenzo's Orders;150;;;17;Stonetalon Mountains;;
866;Root Samples;250;;;9;The Barrens;;
887;Southsea Freebooters;150;;;9;The Barrens;;
888;Stolen Booty;250;;;9;The Barrens;;
890;The Missing Shipment;10;;;9;The Barrens;;
892;The Missing Shipment;10;;;9;The Barrens;;
895;WANTED: Baron Longshore;250;;;9;The Barrens;;
1492;Wharfmaster Dizzywig;75;;H;9;The Barrens;;
3922;Nugget Slugs;250;;H;10;The Barrens;;
3923;Rilli Greasygob;25;;H;10;The Barrens;;
894;Samophlange;150;;;10;The Barrens;;
900;Samophlange;75;;;10;The Barrens;;
901;Samophlange;150;;;10;The Barrens;;
902;Samophlange;250;;;10;The Barrens;;
3924;Samophlange Manual;350;;H;10;The Barrens;;
3921;Wenikee Boltbucket;75;;H;10;The Barrens;;
898;Free From the Hold;350;;H;13;The Barrens;;
858;Ignition;250;;;13;The Barrens;;
896;Miner's Fortune;350;;;13;The Barrens;;
865;Raptor Horns;250;;;13;The Barrens;;
863;The Escape;350;;;13;The Barrens;;
891;The Guns of Northwatch;250;;H;13;The Barrens;;
1069;Deepmoss Spider Eggs;350;;;15;The Barrens;;
9267;Mending Old Wounds;500;r;;15;The Barrens;;2589x40,3371x4
1483;Ziz Fizziks;25;;;16;The Barrens;;
1221;Blueleaf Tubers;500;;;20;The Barrens;;
1144;Willix the Importer;500;;;22;The Barrens;;
1178;Goblin Sponsorship;25;;;29;Thousand Needles;;
1180;Goblin Sponsorship;25;;;29;Thousand Needles;;
1190;Keeping Pace;75;;;29;Thousand Needles;;
1176;Load Lightening;250;;;29;Thousand Needles;;
1187;Razzeric's Tweaking;250;;;29;Thousand Needles;;
1194;Rizzle's Schematics;75;;;29;Thousand Needles;;
1189;Safety First;25;;;29;Thousand Needles;;
4502;Volcanic Activity;250;;;49;Un'Goro Crater;;
1491;Smart Drinks;500;;;13;Wailing Caverns;;
959;Trouble at the Docks;250;;;14;Wailing Caverns;;]],
	},
	["Ravenholdt"] = {
		kills = {
			{ "Alterac Mountains", 5, 5, "Syndicate Assassin, Syndicate Enforcer, Syndicate Footpad, Syndicate Saboteur, Syndicate Sentry, Syndicate Spy, Syndicate Thief, Syndicate Wizard" },
			{ "Arathi Highlands", 5, 5, "Syndicate Conjuror, Syndicate Highwayman, Syndicate Magus, Syndicate Mercenary, Syndicate Pathstalker, Syndicate Prowler, Syndicate Thief" },
			{ "Hillsbrad Foothills", 5, 5, "Syndicate Rogue, Syndicate Shadow Mage, Syndicate Watchman" },
		},
		quests = [[
6681;The Manor, Ravenholdt;250;;;24;;;
6701;Syndicate Emblems;250;r;;24;Alterac Mountains;;17124x1
8249;Junkboxes Needed;75;r;;50;Alterac Mountains;;16885x5
8234;Sealed Azure Bag;250;;;50;Alterac Mountains;;
8235;Encoded Fragments;250;;;50;Azshara;;
8236;The Azure Key;500;;;50;Azshara;;
8233;A Simple Request;10;;;50;Stormwind City;;]],
	},
	["Sha'tari Skyguard"] = {
		kills = {
			{ "Terokkar Forest", 30, nil, "Talonsworn Forest-Rager" },
			{ "Terokkar Forest", 10, nil, "Monstrous Kaliri, Skettis Eviscerator, Skettis Sentinel, Skettis Soulcaller, Skettis Surger, Skettis Talonite, Skettis Time-Shifter, Skettis Windwalker and 7 more" },
			{ "Terokkar Forest", 5, 6, "Skettis Kaliri" },
		},
		quests = [[
11058;An Apexis Relic;250;;;70;Blade's Edge Mountains;;
11119;Assault on Bash'ir Landing!;10;;;70;Blade's Edge Mountains;;
11026;Banish the Demons;350;;;70;Blade's Edge Mountains;;
11023;Bomb Them Again!;500;d;;70;Blade's Edge Mountains;;
11010;Bombing Run;500;;;70;Blade's Edge Mountains;;
11102;Bombing Run;500;;;70;Blade's Edge Mountains;;
11059;Guardian of the Monument;500;;;70;Blade's Edge Mountains;;
11062;The Skyguard Outpost;10;;;70;Blade's Edge Mountains;;
11078;To Rule The Skies;500;;;70;Blade's Edge Mountains;;
11066;Wrangle More Aether Rays!;350;d;;70;Blade's Edge Mountains;;
11065;Wrangle Some Aether Rays!;350;;;70;Blade's Edge Mountains;;
11024;An Ally in Lower City;75;;;70;Shattrath City;;
11096;Threat from Above;250;;;70;Shattrath City;;
11029;A Shabby Disguise;150;;;70;Terokkar Forest;;
11885;Adversarial Blood;350;;;70;Terokkar Forest;;
11028;Countdown to Doom;75;;;70;Terokkar Forest;;
11085;Escape from Skettis;150;d;;70;Terokkar Forest;;
11008;Fires Over Skettis;350;d;;70;Terokkar Forest;;
11056;Hazzik's Bargain;75;;;70;Terokkar Forest;;
11093;Hungry Nether Rays;250;;;70;Terokkar Forest;;
11021;Ishaal's Almanac;75;;;70;Terokkar Forest;;
11006;More Shadow Dust;150;r;;70;Terokkar Forest;;32388x6
11005;Secrets of the Talonpriests;250;;;70;Terokkar Forest;;
11073;Terokk's Downfall;1000;;;70;Terokkar Forest;;
11098;To Skettis!;10;;;70;Terokkar Forest;;
11074;Tokens of the Descendants;350;r;;70;Terokkar Forest;;32715x1,32717x1,32716x1,32718x1
11004;World of Shadows;250;;;70;Terokkar Forest;;]],
		rewards = { [5] = { 32722 }, [6] = { 32721 }, [7] = { 32539, 32538 }, [8] = { 32771, 32319, 32314, 32316, 32317, 32318, 32770, 38628, 32445 } },
	},
	["Shattered Sun Offensive"] = {
		kills = {
			{ "Magisters' Terrace (Heroic)", 250, nil, "Kael'thas Sunstrider, Priestess Delrissa, Selin Fireheart, Vexallus" },
			{ "Magisters' Terrace", 120, nil, "Kael'thas Sunstrider, Priestess Delrissa, Selin Fireheart, Vexallus" },
			{ "Magisters' Terrace (Heroic)", 30, nil, "Sunblade Sentinel" },
			{ "Magisters' Terrace", 24, nil, "Sunblade Sentinel" },
			{ "Magisters' Terrace (Heroic)", 15, nil, "Coilskar Witch, Ethereum Smuggler, Sunblade Blood Knight, Sunblade Mage Guard, Sunblade Magister, Sunblade Physician, Sunblade Warlock" },
			{ "Magisters' Terrace", 12, nil, "Coilskar Witch, Ethereum Smuggler, Sister of Torment, Sunblade Blood Knight, Sunblade Mage Guard, Sunblade Magister, Sunblade Physician, Sunblade Warlock" },
			{ "Magisters' Terrace (Heroic)", 12, nil, "Wretched Bruiser, Wretched Husk, Wretched Skulker" },
			{ "Magisters' Terrace", 9, nil, "Wretched Bruiser, Wretched Husk, Wretched Skulker" },
			{ "Magisters' Terrace (Heroic)", 2, nil, "Brightscale Wyrm" },
			{ "Magisters' Terrace", 1, 5, "Brightscale Wyrm" },
		},
		quests = [[
11516;Blast the Gateway;250;d;;70;Hellfire Peninsula;;
11515;Blood for Blood;250;d;;70;Hellfire Peninsula;;
11481;Crisis at the Sunwell;10;;;70;Isle of Quel'Danas;;
11482;Duty Calls;10;;;70;Isle of Quel'Danas;;
11550;Enter, the Deceiver...;25;;;70;Isle of Quel'Danas;;
11526;The Missing Magistrix;75;;;70;Isle of Quel'Danas;;
11488;Magisters' Terrace;250;;;70;Magisters' Terrace;;
11490;The Scryer's Scryer;250;;;70;Magisters' Terrace;;
11500;Wanted: Sisters of Torment;250;d;;70;Magisters' Terrace;;
11499;Wanted: The Signet Ring of Prince Kael'thas;350;d;;70;Magisters' Terrace;;
11880;The Multiphase Survey;150;d;;70;Nagrand;;
11877;Sunfury Attack Plans;250;d;;70;Netherstorm;;
11875;Gaining the Advantage;250;d;;70;Shattrath City;;]],
		rewards = { [5] = { 35244, 35245, 35255, 35246, 35256, 35262, 35248, 35260, 35263, 35264, 35249, 35250, 35261, 34780 }, [6] = { 35238, 35251, 35266, 35239, 35240, 35253, 35268, 35269, 35254, 35500, 34872 }, [7] = { 35769, 35768, 35767, 35766, 34667, 34665, 34672, 34671, 34673, 34670, 34666, 34674, 29193, 35505, 35252, 35502, 35697, 35695, 35696, 35699, 35698, 35708, 35259, 35241, 35271 }, [8] = { 34676, 34678, 34679, 34680, 34677, 34675, 35325, 35322, 35323, 35247, 35257, 35267, 35258, 37504, 35242, 35243, 35265, 35270, 35755, 35752, 35754, 35753, 35221 } },
	},
	["Shen'dralar"] = {
		quests = [[
7649;Enchanted Thorium Platemail: Volume I;500;;;50;;;
7650;Enchanted Thorium Platemail: Volume II;500;;;50;;;
7651;Enchanted Thorium Platemail: Volume III;500;r;;50;;;18771x1
7499;Codex of Defense;500;;;54;Dire Maul;;
7505;Frost Shock and You;500;;;54;Dire Maul;;
7498;Garona: A Study on Stealth and Treachery;500;;;54;Dire Maul;;
7502;Harnessing Shadows;500;;;54;Dire Maul;;
7504;Holy Bologna: What the Light Won't Tell You;500;;;54;Dire Maul;;
7484;Libram of Focus;500;r;;54;Dire Maul;;18333x1,18335x1,14344x4,12753x2
7485;Libram of Protection;500;r;;54;Dire Maul;;18334x1,18335x1,14344x2,12735x1
7483;Libram of Rapidity;500;r;;54;Dire Maul;;18332x1,18335x1,14344x2,12938x2
7441;Pusillin and the Elder Azj'Tordin;500;;;54;Dire Maul;;
7500;The Arcanist's Cookbook;500;;;54;Dire Maul;;
7506;The Emerald Dream...;500;;;54;Dire Maul;;
7503;The Greatest Race of Hunters;500;;;54;Dire Maul;;
7501;The Light and How To Swing It;500;;;54;Dire Maul;;
7463;Arcane Refreshment;500;;;60;Dire Maul;;]],
	},
	["Silvermoon City"] = {
		quests = [[
9428;Report to Splintertree Post;75;;H;18;Ashenvale;;
9439;Unclaimed Baggage;250;;H;36;Badlands;;
4974;For The Horde!;500;;H;55;Blackrock Spire;;
9437;Twilight of the Dawn Runner;250;;H;33;Dustwallow Marsh;;
8334;Aggression;250;;H;1;Eversong Woods;;
8335;Felendren the Banished;350;;H;1;Eversong Woods;;
9393;Hunter Training;75;;H;1;Eversong Woods;;
8328;Mage Training;75;;H;1;Eversong Woods;;
9676;Paladin Training;75;;H;1;Eversong Woods;;
8564;Priest Training;75;;H;1;Eversong Woods;;
8325;Reclaiming Sunstrider Isle;250;;H;1;Eversong Woods;;
8327;Report to Lanthan Perilon;10;;H;1;Eversong Woods;;
9392;Rogue Training;75;;H;1;Eversong Woods;;
8338;Tainted Arcane Sliver;250;;H;1;Eversong Woods;;
8326;Unfortunate Measures;250;;H;1;Eversong Woods;;
8563;Warlock Training;75;;H;1;Eversong Woods;;
8336;A Fistful of Slivers;250;;H;2;Eversong Woods;;
8330;Solanian's Belongings;250;;H;2;Eversong Woods;;
8345;The Shrine of Dath'Remar;250;;H;2;Eversong Woods;;
8346;Thirst Unending;250;;H;2;Eversong Woods;;
10068;Well Watcher Solanian;10;;H;2;Eversong Woods;;
10069;Well Watcher Solanian;10;;H;2;Eversong Woods;;
10070;Well Watcher Solanian;10;;H;2;Eversong Woods;;
10071;Well Watcher Solanian;10;;H;2;Eversong Woods;;
10072;Well Watcher Solanian;10;;H;2;Eversong Woods;;
10073;Well Watcher Solanian;10;;H;2;Eversong Woods;;
8347;Aiding the Outrunners;10;;H;4;Eversong Woods;;
8486;Arcane Instability;250;;H;4;Eversong Woods;;
8350;Completing the Delivery;25;;H;4;Eversong Woods;;
9352;Darnassian Intrusions;250;;H;4;Eversong Woods;;
8895;Delivery to the North Sanctum;25;;H;4;Eversong Woods;;
8482;Incriminating Documents;250;;H;4;Eversong Woods;;
8472;Major Malfunction;250;;H;4;Eversong Woods;;
9119;Malfunction at the West Sanctum;250;;H;4;Eversong Woods;;
9705;Package Recovery;75;;H;4;Eversong Woods;;
8491;Pelt Collection;250;;H;4;Eversong Woods;;
9035;Roadside Ambush;10;;H;4;Eversong Woods;;
9704;Slain by the Wretched;25;;H;4;Eversong Woods;;
9062;Soaked Pages;75;;H;4;Eversong Woods;;
9066;Swift Discipline;250;;H;4;Eversong Woods;;
9064;Taking the Fall;25;;H;4;Eversong Woods;;
8475;The Dead Scar;250;;H;4;Eversong Woods;;
8483;The Dwarven Spy;250;;H;4;Eversong Woods;;
8463;Unstable Mana Crystals;250;;H;4;Eversong Woods;;
8468;Wanted: Thaelis the Hungerer;250;;H;4;Eversong Woods;;
8887;Captain Kelisendra's Lost Rutters;250;;H;5;Eversong Woods;;
8884;Fish Heads, Fish Heads...;250;;H;5;Eversong Woods;;
8886;Grimscale Pirates!;250;;H;5;Eversong Woods;;
8480;Lost Armaments;250;;H;5;Eversong Woods;;
8892;Situation at Sunsail Anchorage;250;;H;5;Eversong Woods;;
8885;The Ring of Mmmrrrggglll;350;;H;5;Eversong Woods;;
9076;Wretched Ringleader;250;;H;5;Eversong Woods;;
8473;A Somber Task;250;;H;6;Eversong Woods;;
9256;Fairbreeze Village;75;;H;6;Eversong Woods;;
8476;Amani Encroachment;250;;H;7;Eversong Woods;;
8487;Corrupted Soil;250;;H;7;Eversong Woods;;
9252;Defending Fairbreeze Village;250;;H;7;Eversong Woods;;
8474;Old Whitebark's Pendant;250;;H;7;Eversong Woods;;
9255;Research Notes;75;;H;7;Eversong Woods;;
9067;The Party Never Ends;250;;H;7;Eversong Woods;;
8477;The Spearcrafter's Hammer;250;;H;7;Eversong Woods;;
9254;The Wayward Apprentice;75;;H;7;Eversong Woods;;
8488;Unexpected Results;250;;H;7;Eversong Woods;;
10166;Whitebark's Memory;250;;H;7;Eversong Woods;;
8891;Abandoned Investigations;250;;H;8;Eversong Woods;;
9360;Amani Invasion;250;;H;8;Eversong Woods;;
8894;Cleaning up the Grounds;250;;H;8;Eversong Woods;;
8889;Deactivating the Spire;150;;H;8;Eversong Woods;;
8490;Powering our Defenses;250;;H;8;Eversong Woods;;
9358;Ranger Sareyn;10;;H;8;Eversong Woods;;
9253;Runewarden Deryan;25;;H;8;Eversong Woods;;
9395;Saltheril's Haven;10;;H;8;Eversong Woods;;
8888;The Magister's Apprentice;10;;H;8;Eversong Woods;;
9258;The Scorched Grove;25;;H;8;Eversong Woods;;
9363;Warning Fairbreeze Village;250;;H;8;Eversong Woods;;
9394;Where's Wyllithen?;10;;H;8;Eversong Woods;;
8890;Word from the Spire;250;;H;8;Eversong Woods;;
9215;Bring Me Kel'gash's Head!;350;;H;9;Ghostlands;;
9143;Dealing with Zeb'Sora;250;;H;9;Ghostlands;;
9274;Spirits of the Drowned;250;;H;9;Ghostlands;;
9174;Vanquishing Aquantion;250;;H;9;Ghostlands;;
9133;Fly to Silvermoon City;75;;H;10;Ghostlands;;
9130;Goods from Silvermoon City;25;;H;10;Ghostlands;;
9144;Missing in the Ghostlands;75;;H;10;Ghostlands;;
9134;Skymistress Gloaming;25;;H;10;Ghostlands;;
9158;Bearers of the Plague;250;;H;11;Ghostlands;;
9159;Curbing the Plague;250;;H;11;Ghostlands;;
9212;Escape from the Catacombs;250;;H;14;Ghostlands;;
9277;Assault on Zeb'Nowa;250;;H;15;Ghostlands;;
9276;Attack on Zeb'Tela;250;;H;15;Ghostlands;;
9811;Friend of the Sin'dorei;75;;H;15;Ghostlands;;
9328;Hero of the Sin'dorei;75;;H;15;Ghostlands;;
9162;Hints of the Past;250;;H;15;Ghostlands;;
9214;Shadowpine Weaponry;250;;H;15;Ghostlands;;
9161;The Traitor's Shadow;250;;H;15;Ghostlands;;
9466;Wanted: Blacktalon the Savage;350;;H;58;Hellfire Peninsula;;
9374;Arelion's Journal;250;;H;60;Hellfire Peninsula;;
9472;Arelion's Mistress;350;;H;60;Hellfire Peninsula;;
10286;Arelion's Secret;150;;H;60;Hellfire Peninsula;;
9397;Birds of a Feather;250;;H;60;Hellfire Peninsula;;
9366;In Need of Felblood;250;;H;60;Hellfire Peninsula;;
9396;Magic of the Arakkoa;250;;H;60;Hellfire Peninsula;;
9391;Marking the Path;250;;H;60;Hellfire Peninsula;;
9387;Source of the Corruption;250;;H;60;Hellfire Peninsula;;
9370;The Cleansing Must Be Stopped;250;;H;60;Hellfire Peninsula;;
9340;The Great Fissure;250;;H;60;Hellfire Peninsula;;
10287;The Mistress Revealed;25;;H;60;Hellfire Peninsula;;
9376;A Pilgrim's Plight;250;;H;61;Hellfire Peninsula;;
9375;The Road to Falcon Watch;250;;H;61;Hellfire Peninsula;;
9381;Trueflight Arrows;250;;H;61;Hellfire Peninsula;;
9425;Report to Tarren Mill;75;;H;18;Hillsbrad Foothills;;
13783;A Blade Fit For A Champion;250;d;H;77;Icecrown;;
13696;A Valiant Of Silvermoon;10;;H;77;Icecrown;;
13786;A Valiant's Field Training;250;d;H;77;Icecrown;;
13784;A Worthy Weapon;250;d;H;77;Icecrown;;
13859;At The Enemy's Gates;250;d;H;77;Icecrown;;
13785;The Edge Of Winter;250;d;H;77;Icecrown;;
13787;The Grand Melee;250;d;H;77;Icecrown;;
13731;The Valiant's Challenge;250;;H;77;Icecrown;;
13711;Valiant Of Silvermoon;10;;H;77;Icecrown;;
7783;The Lord of Blackrock;500;;H;60;Orgrimmar;;
7784;The Lord of Blackrock;500;;H;60;Orgrimmar;;
11450;Fire Training;75;;;1;Silvermoon City;Hallow's End;
10359;A Donation of Wool;350;;H;12;Silvermoon City;;
9627;Allegiance to the Horde;500;;H;15;Silvermoon City;;
9690;The Second Trial;10;;H;20;Silvermoon City;;
10360;A Donation of Silk;350;;H;26;Silvermoon City;;
10361;A Donation of Mageweave;350;;H;40;Silvermoon City;;
10362;A Donation of Runecloth;350;;H;50;Silvermoon City;;
10363;Additional Runecloth;75;r;H;50;Silvermoon City;;14047x20
9725;A Demonstration of Loyalty;250;;;60;Silvermoon City;;
9723;A Gesture of Commitment;75;;H;60;Silvermoon City;;
9721;A Summons from Lord Solanar;10;;H;60;Silvermoon City;;
9722;The Master's Path;10;;H;60;Silvermoon City;;
9735;True Masters of the Light;250;;H;60;Silvermoon City;;
9736;True Masters of the Light;150;;H;60;Silvermoon City;;
9737;True Masters of the Light;500;;H;60;Silvermoon City;;
9189;Delivery to the Sepulcher;75;;H;15;Silverpine Forest;;
9457;An Unusual Patron;250;;H;30;Stranglethorn Vale;;
9436;Bloodscalp Insight;250;;H;30;Stranglethorn Vale;;
9440;Little Morsels;250;;H;35;Swamp of Sorrows;;
9431;A Different Approach;250;;H;24;Thousand Needles;;
9434;Testing the Tonic;250;;H;24;Thousand Needles;;
9444;Defiling Uther's Tomb;350;;H;55;Western Plaguelands;;
9443;The So-Called Mark of the Lightbringer;250;;H;55;Western Plaguelands;;]],
		rewards = { [8] = { 46761 } },
	},
	["Silverwing Sentinels"] = {
		quests = [[
9521;Report from the Northern Front;10;;A;21;Ashenvale;;
7863;Sentinel Basic Care Package;10;;A;25;Ashenvale;;
7864;Sentinel Standard Care Package;10;;A;35;Ashenvale;;
7865;Sentinel Advanced Care Package;10;;A;45;Ashenvale;;]],
	},
	["Sporeggar"] = {
		kills = {
			{ "Terokkar Forest", 15, 6, "Lord Klaq" },
			{ "Zangarmarsh", 15, 5, "Bog Lord, Fungal Giant, Starving Bog Lord, Starving Fungal Giant, Withered Bog Lord, Withered Giant" },
			{ "Zangarmarsh", 15, 6, "Marsh Dredger, Marsh Lurker" },
		},
		quests = [[
9715;Bring Me A Shrubbery!;750;;;63;The Underbog;;
9714;Bring Me Another Shrubbery!;750;r;;63;The Underbog;;24246x5
9717;Oh, It's On!;1050;;;63;The Underbog;;
9719;Stalk the Stalker;1050;;;63;The Underbog;;
9919;Sporeggar;750;;;60;Zangarmarsh;;
9742;More Spore Sacs;750;r;;61;Zangarmarsh;;24290x10
9744;More Tendrils!;750;r;;61;Zangarmarsh;;24291x6
9743;Natural Enemies;750;;;61;Zangarmarsh;;
9739;The Sporelings' Plight;750;;;61;Zangarmarsh;;
9806;Fertile Spores;750;;;62;Zangarmarsh;;
9808;Glowcap Mushrooms;750;;;62;Zangarmarsh;;
9807;More Fertile Spores;750;r;;62;Zangarmarsh;;24449x6
9809;More Glowcaps;750;r;;62;Zangarmarsh;;24245x10
9726;Now That We're Friends...;750;;;62;Zangarmarsh;;
9727;Now That We're Still Friends...;750;r;;62;Zangarmarsh;;
9729;Fhwoor Smash!;1050;;;63;Zangarmarsh;;]],
		rewards = { [5] = { 25548 }, [6] = { 25827, 25828, 25550 }, [7] = { 29150, 29149, 22916, 38229 }, [8] = { 34478, 22906, 31775 } },
	},
	["Steamwheedle Cartel"] = {
		quests = [[
4735;Egg Collection;500;;;57;Blackrock Spire;;
4734;Egg Freezing;500;;;57;Blackrock Spire;;
4726;Broodling Essence;250;;;50;Burning Steppes;;
5525;Free Knot!;350;;;56;Dire Maul;;
7429;Free Knot!;350;r;;56;Dire Maul;;18250x1
5518;The Gordok Ogre Suit;250;;;56;Dire Maul;;
5519;The Gordok Ogre Suit;75;r;;56;Dire Maul;;14048x4,8170x8,14341x2,18240x1
7725;Again With the Zapped Giants;25;r;;45;Feralas;;18956x10
7721;Fuel for the Zapping;350;;;45;Feralas;;
7726;Refuel for the Zapping;25;r;;45;Feralas;;18958x6
7003;Zapped Giants;350;;;45;Feralas;;
7025;Treats for Greatfather Winter;25;;A;10;Ironforge;Winter Veil;
7045;A Smokywood Pastures' Thank You!;250;;A;30;Ironforge;Winter Veil;
6962;Treats for Great-father Winter;25;;H;10;Orgrimmar;Winter Veil;
6984;A Smokywood Pastures' Thank You!;250;;H;30;Orgrimmar;Winter Veil;
6963;Stolen Winter Veil Treats;75;;H;30;Orgrimmar;Winter Veil;
4810;Return to Tinkee;75;;;50;Winterspring;;]],
	},
	["Stormpike Guard"] = {
		quests = [[
7081;Alterac Valley Graveyards;250;r;A;51;Alterac Valley;;
7122;Capture a Mine;250;;A;51;Alterac Valley;;
7170;Earned Reverence;350;;A;51;Alterac Valley;;
8271;Hero of the Stormpike;10;;;51;Alterac Valley;;
7169;Honored Amongst the Guard;250;;A;51;Alterac Valley;;
7171;Legendary Heroes;500;;A;51;Alterac Valley;;
7162;Proving Grounds;250;;A;51;Alterac Valley;;
7168;Rise and Be Recognized;250;;A;51;Alterac Valley;;
7141;The Battle of Alterac;500;;A;51;Alterac Valley;;
7172;The Eye of Command;500;;A;51;Alterac Valley;;
7261;The Sovereign Imperative;250;;A;51;Alterac Valley;;
7102;Towers and Bunkers;250;;A;51;Alterac Valley;;]],
	},
	["Stormwind"] = {
		quests = [[
510;Foreboding Plans;75;;A;26;Alterac Mountains;;
512;Noble Deaths;250;;A;26;Alterac Mountains;;
505;Syndicate Assassins;150;;A;26;Alterac Mountains;;
522;Assassin's Contract;25;;A;30;Alterac Mountains;;
523;Baron's Demise;250;;A;30;Alterac Mountains;;
500;Crushridge Bounty;250;;A;30;Alterac Mountains;;
504;Crushridge Warmongers;250;;A;30;Alterac Mountains;;
537;Dark Council;250;;A;30;Alterac Mountains;;
511;Encrypted Letter;75;;A;30;Alterac Mountains;;
525;Further Mysteries;75;;A;30;Alterac Mountains;;
684;Wanted!  Marez Cowl;350;;A;29;Arathi Highlands;;
685;Wanted!  Otto and Falconcrest;350;;A;29;Arathi Highlands;;
697;Malin's Request;350;;A;30;Arathi Highlands;;
681;Northfold Manor;250;;;30;Arathi Highlands;;
682;Stromgarde Badges;350;;A;30;Arathi Highlands;;
694;Trelane's Defenses;250;;A;30;Arathi Highlands;;
691;Worth Its Weight in Gold;350;;A;30;Arathi Highlands;;
1041;The Caravan Road;75;;A;25;Ashenvale;;
1043;The Scythe of Elune;250;;A;25;Ashenvale;;
9506;A Small Start;75;;A;5;Azuremyst Isle;;
9512;Cookie's Jumbo Gumbo;150;;A;5;Azuremyst Isle;;
9530;I've Got a Plant;250;;A;5;Azuremyst Isle;;
9531;Tree's Company;500;;A;5;Azuremyst Isle;;
717;Tremors of the Earth;250;;A;40;Badlands;;
732;Tremors of the Earth;250;;A;40;Badlands;;
5089;General Drakkisath's Command;500;;A;55;Blackrock Spire;;
5081;Maxwell's Mission;500;;A;55;Blackrock Spire;;
5002;Message to Maxwell;250;;;55;Blackrock Spire;;
4765;Delivery to Ridgewell;250;;A;57;Blackrock Spire;;
4764;Doomrigger's Clasp;500;;A;57;Blackrock Spire;;
4766;Mayara Brightwing;10;;A;57;Blackrock Spire;;
9683;Ending the Bloodcurse;250;;A;15;Bloodmyst Isle;;
9672;The Bloodcurse Legacy;25;;A;15;Bloodmyst Isle;;
9751;The Bloodcurse Legacy;25;;A;15;Bloodmyst Isle;;
9674;The Bloodcursed Naga;250;;A;15;Bloodmyst Isle;;
9682;The Hopeless Ones...;250;;A;15;Bloodmyst Isle;;
14033;Candied Sweet Potatoes;75;;A;1;Darnassus;Pilgrim's Bounty;
8836;One Commendation Signet;5;r;A;1;Darnassus;;21436x1
8837;Ten Commendation Signets;150;r;A;1;Darnassus;;21436x10
5091;A Call to Arms: The Plaguelands!;10;;A;50;Darnassus;;
1387;Centaur Bounty;350;;A;30;Desolace;;
1052;Down the Scarlet Path;75;;A;34;Desolace;;
7644;Blessed Arcanite Barding;350;;A;60;Dire Maul;;
13370;A Royal Coup;250;;A;71;Dragonblight;;
13369;Fate, Up Against Your Will;250;;A;71;Dragonblight;;
13347;Reborn From The Ashes;500;;A;71;Dragonblight;;
13377;The Battle For The Undercity;500;;A;71;Dragonblight;;
13371;The Killing Time;10;;A;71;Dragonblight;;
2928;Gyrodrillmatic Excavationators;500;;A;20;Dun Morogh;;
164;Deliveries to Sven;75;;A;17;Duskwood;;
93;Dusky Crab Cakes;75;;A;17;Duskwood;;
245;Eight-Legged Menaces;150;;A;17;Duskwood;;
5;Jitters' Growling Gut;25;;A;17;Duskwood;;
163;Raven Hill;25;;A;17;Duskwood;;
240;Return to Jitters;75;;A;17;Duskwood;;
165;The Hermit;75;;A;17;Duskwood;;
90;Seasoned Wolf Kabobs;250;;A;18;Duskwood;;
56;The Night Watch;150;;A;18;Duskwood;;
57;The Night Watch;250;;A;18;Duskwood;;
58;The Night Watch;250;;A;18;Duskwood;;
101;The Totem of Infliction;350;;A;18;Duskwood;;
226;Wolves at Our Heels;150;;A;19;Duskwood;;
337;An Old History Book;150;;A;20;Duskwood;;
325;Armed and Ready;25;;;20;Duskwood;;
453;Finding the Shadowy Figure;75;;A;20;Duskwood;;
321;Lightforge Iron;25;;;20;Duskwood;;
174;Look To The Stars;250;;A;20;Duskwood;;
177;Look To The Stars;150;;A;20;Duskwood;;
181;Look To The Stars;250;;A;20;Duskwood;;
55;Morbent Fel;500;;;20;Duskwood;;
323;Proving Your Worth;250;;A;20;Duskwood;;
268;Return to Sven;25;;A;20;Duskwood;;
269;Seeking Wisdom;25;;A;20;Duskwood;;
230;Sven's Camp;75;;A;20;Duskwood;;
95;Sven's Revenge;75;;A;20;Duskwood;;
270;The Doomed Fleet;75;;A;20;Duskwood;;
262;The Shadowy Figure;25;;A;20;Duskwood;;
66;The Legend of Stalvan;25;;A;22;Duskwood;;
67;The Legend of Stalvan;75;;A;22;Duskwood;;
68;The Legend of Stalvan;150;;A;22;Duskwood;;
69;The Legend of Stalvan;25;;A;22;Duskwood;;
70;The Legend of Stalvan;150;;A;22;Duskwood;;
74;The Legend of Stalvan;75;;A;22;Duskwood;;
75;The Legend of Stalvan;75;;A;22;Duskwood;;
78;The Legend of Stalvan;25;;A;22;Duskwood;;
79;The Legend of Stalvan;25;;A;22;Duskwood;;
80;The Legend of Stalvan;25;;A;22;Duskwood;;
97;The Legend of Stalvan;25;;A;22;Duskwood;;
98;The Legend of Stalvan;500;;A;22;Duskwood;;
173;Worgen in the Woods;75;;A;23;Duskwood;;
221;Worgen in the Woods;150;;A;23;Duskwood;;
222;Worgen in the Woods;150;;A;23;Duskwood;;
223;Worgen in the Woods;350;;;23;Duskwood;;
228;Mor'Ladim;150;;;25;Duskwood;;
227;Morgan Ladimore;25;;A;25;Duskwood;;
229;The Daughter Who Lived;25;;A;25;Duskwood;;
225;The Weathered Grave;25;;A;25;Duskwood;;
1395;Supplies for Nethergarde;150;;A;40;Duskwood;;
1220;Captain Vimes;250;;A;30;Dustwallow Marsh;;
1222;Stinky's Escape;250;;A;30;Dustwallow Marsh;;
1219;The Orc Report;25;;A;30;Dustwallow Marsh;;
11133;Discrediting the Deserters;250;;A;32;Dustwallow Marsh;;
11128;Propaganda War;250;;A;32;Dustwallow Marsh;;
11134;The End of the Deserters;350;;A;32;Dustwallow Marsh;;
11126;Traitors Among Us;250;;A;32;Dustwallow Marsh;;
1258;... and Bugs;250;;A;33;Dustwallow Marsh;;
1260;Morgan Stern;25;;A;33;Dustwallow Marsh;;
1204;Mudrock Soup and Bugs;250;;A;33;Dustwallow Marsh;;
13188;Where Kings Walk;6000;;A;55;Eastern Plaguelands;;
6187;Order Must Be Restored;500;;A;56;Eastern Plaguelands;;
783;A Threat Within;75;;A;1;Elwynn Forest;;
3101;Consecrated Letter;75;;A;1;Elwynn Forest;;
5261;Eagan Peltskinner;75;;A;1;Elwynn Forest;;
3102;Encrypted Letter;75;;A;1;Elwynn Forest;;
11360;Fire Brigade Practice;75;;;1;Elwynn Forest;Hallow's End;
3104;Glyphic Letter;75;;A;1;Elwynn Forest;;
3103;Hallowed Letter;75;;A;1;Elwynn Forest;;
15;Investigate Echo Ridge;250;;A;1;Elwynn Forest;;
7;Kobold Camp Cleanup;250;;A;1;Elwynn Forest;;
54;Report to Goldshire;75;;A;1;Elwynn Forest;;
2158;Rest and Relaxation;25;;A;1;Elwynn Forest;;
3100;Simple Letter;75;;A;1;Elwynn Forest;;
21;Skirmish at Echo Ridge;250;;A;1;Elwynn Forest;;
3105;Tainted Letter;75;;A;1;Elwynn Forest;;
33;Wolves Across the Border;250;;A;1;Elwynn Forest;;
6;Bounty on Garrick Padfoot;150;;A;2;Elwynn Forest;;
18;Brotherhood of Thieves;250;;A;2;Elwynn Forest;;
3905;Grape Manifest;250;;A;2;Elwynn Forest;;
3903;Milly Osworth;10;;A;2;Elwynn Forest;;
3904;Milly's Harvest;75;;A;2;Elwynn Forest;;
60;Kobold Candles;150;;A;3;Elwynn Forest;;
61;Shipment to Stormwind;350;;A;3;Elwynn Forest;;
47;Gold Dust Exchange;250;;A;4;Elwynn Forest;;
83;Red Linen Goods;250;;A;4;Elwynn Forest;;
62;The Fargodeep Mine;150;;A;4;Elwynn Forest;;
76;The Jasperlode Mine;250;;A;4;Elwynn Forest;;
84;Back to Billy;25;;A;5;Elwynn Forest;;
112;Collecting Kelp;75;;A;5;Elwynn Forest;;
87;Goldtooth;350;;A;5;Elwynn Forest;;
85;Lost Necklace;25;;A;5;Elwynn Forest;;
107;Note to William;25;;A;5;Elwynn Forest;;
86;Pie for Billy;150;;A;5;Elwynn Forest;;
111;Speak with Gramma;25;;A;5;Elwynn Forest;;
114;The Escape;350;;A;5;Elwynn Forest;;
176;Wanted:  "Hogger";250;;A;5;Elwynn Forest;;
106;Young Lovers;25;;A;5;Elwynn Forest;;
88;Princess Must Die!;250;;A;6;Elwynn Forest;;
11;Riverpaw Gnoll Bounty;250;;A;6;Elwynn Forest;;
239;Westbrook Garrison Needs Help!;25;;A;6;Elwynn Forest;;
40;A Fishy Peril;10;;A;7;Elwynn Forest;;
46;Bounty on Murlocs;250;;A;7;Elwynn Forest;;
59;Cloth and Leather Armor;25;;A;7;Elwynn Forest;;
39;Deliver Thomas' Report;350;;A;7;Elwynn Forest;;
45;Discover Rolf's Fate;75;;A;7;Elwynn Forest;;
37;Find the Lost Guards;25;;A;7;Elwynn Forest;;
35;Further Concerns;75;;A;7;Elwynn Forest;;
147;Manhunt;250;;A;7;Elwynn Forest;;
52;Protect the Frontier;150;;A;7;Elwynn Forest;;
71;Report to Thomas;25;;A;7;Elwynn Forest;;
123;The Collector;25;;A;7;Elwynn Forest;;
109;Report to Gryan Stoutmantle;150;;A;9;Elwynn Forest;;
560;Farren's Proof;25;;A;25;Hillsbrad Foothills;;
555;Soothing Turtle Bisque;250;;A;28;Hillsbrad Foothills;;
565;Bartolo's Yeti Fur Cloak;250;;A;29;Hillsbrad Foothills;;
564;Costly Menace;250;;A;30;Hillsbrad Foothills;;
658;Hints of a New Plague?;250;;;30;Hillsbrad Foothills;;
659;Hints of a New Plague?;75;;A;30;Hillsbrad Foothills;;
660;Hints of a New Plague?;250;;;30;Hillsbrad Foothills;;
661;Hints of a New Plague?;350;;A;30;Hillsbrad Foothills;;
13603;A Blade Fit For A Champion;250;d;A;77;Icecrown;;
13684;A Valiant Of Stormwind;10;;A;77;Icecrown;;
13592;A Valiant's Field Training;250;d;A;77;Icecrown;;
13600;A Worthy Weapon;250;d;A;77;Icecrown;;
13847;At The Enemy's Gates;250;d;A;77;Icecrown;;
13616;The Edge Of Winter;250;d;A;77;Icecrown;;
13665;The Grand Melee;250;d;A;77;Icecrown;;
13699;The Valiant's Challenge;250;;A;77;Icecrown;;
13718;The Valiant's Charge;250;;A;77;Icecrown;;
13722;The Valiant's Charge;250;;H;77;Icecrown;;
13593;Valiant Of Stormwind;10;;A;77;Icecrown;;
14028;Cranberry Chutney;75;;A;1;Ironforge;Pilgrim's Bounty;
1618;Gearing Redridge;250;;A;1;Ironforge;;
8814;One Commendation Signet;5;r;A;1;Ironforge;;21436x1
8822;Ten Commendation Signets;150;r;A;1;Ironforge;;21436x10
5090;A Call to Arms: The Plaguelands!;10;;A;50;Ironforge;;
7670;Lord Grayson Shadowbreaker;10;;A;60;Ironforge;;
7639;To Show Due Judgment;75;;A;60;Ironforge;;
7070;Shadowshard Fragments;500;;A;39;Maraudon;;
3636;Bring the Light;500;;A;32;Razorfen Downs;;
246;Assessing the Threat;150;;A;11;Redridge Mountains;;
244;Encroaching Gnolls;25;;A;11;Redridge Mountains;;
169;Wanted: Gath'Ilzogg;350;;A;11;Redridge Mountains;;
180;Wanted: Lieutenant Fangore;350;;A;11;Redridge Mountains;;
116;Dry Times;250;;A;12;Redridge Mountains;;
3741;Hilary's Necklace;250;;;12;Redridge Mountains;;
119;Return to Verner;75;;;13;Redridge Mountains;;
120;Messenger to Stormwind;75;;A;14;Redridge Mountains;;
121;Messenger to Stormwind;25;;A;14;Redridge Mountains;;
143;Messenger to Westfall;75;;A;14;Redridge Mountains;;
144;Messenger to Westfall;25;;A;14;Redridge Mountains;;
118;The Price of Shoes;25;;;14;Redridge Mountains;;
122;Underbelly Scales;350;;;14;Redridge Mountains;;
124;A Baying of Gnolls;150;;;15;Redridge Mountains;;
126;Howling in the Hills;250;;;15;Redridge Mountains;;
92;Redridge Goulash;250;;A;15;Redridge Mountains;;
89;The Everstill Bridge;250;;A;15;Redridge Mountains;;
125;The Lost Tools;150;;A;15;Redridge Mountains;;
178;Theocritus' Retrieval;150;;A;15;Redridge Mountains;;
127;Selling Fish;150;;A;16;Redridge Mountains;;
91;Solomon's Law;250;;A;17;Redridge Mountains;;
34;An Unwelcome Guest;250;;A;18;Redridge Mountains;;
20;Blackrock Menace;250;;A;18;Redridge Mountains;;
145;Messenger to Darkshire;150;;A;18;Redridge Mountains;;
146;Messenger to Darkshire;25;;A;18;Redridge Mountains;;
115;Shadow Magic;250;;A;18;Redridge Mountains;;
19;Tharil'zun;250;;A;18;Redridge Mountains;;
219;Missing In Action;350;;A;19;Redridge Mountains;;
128;Blackrock Bounty;250;;A;20;Redridge Mountains;;
248;Looking Further;250;;A;20;Redridge Mountains;;
249;Morganth;250;;A;20;Redridge Mountains;;
150;Murloc Poachers;250;;A;20;Redridge Mountains;;
1053;In the Name of the Light;500;;A;34;Scarlet Monastery;;
1075;A Scroll from Mauren;75;;A;17;Stonetalon Mountains;;
1076;Devils in Westfall;250;;A;17;Stonetalon Mountains;;
1078;Retrieval for Mauren;250;;A;17;Stonetalon Mountains;;
333;Harlan Needs a Resupply;75;;A;1;Stormwind City;;
334;Package for Thurman;150;;A;1;Stormwind City;;
14055;She Says Potato;150;d;A;1;Stormwind City;;
14023;Spice Bread Stuffing;75;;A;1;Stormwind City;Pilgrim's Bounty;
14053;We're Out of Cranberry Chutney Again?;150;d;A;1;Stormwind City;;
332;Wine Shop Advert;150;;A;1;Stormwind City;;
399;Humble Beginnings;250;;A;10;Stormwind City;;
7791;A Donation of Wool;350;;A;12;Stormwind City;;
396;An Audience with the King;500;;A;16;Stormwind City;;
395;Brotherhood's End;25;;A;16;Stormwind City;;
2746;Items of Some Consequence;25;;A;16;Stormwind City;;
393;Shadow of the Past;25;;A;16;Stormwind City;;
434;The Attack!;150;;A;16;Stormwind City;;
392;The Curious Visitor;25;;A;16;Stormwind City;;
373;The Unsent Letter;75;;A;16;Stormwind City;;
344;Brother Paxton;25;;A;20;Stormwind City;;
345;Ink Supplies;25;;A;20;Stormwind City;;
540;Preserving Knowledge;350;;A;20;Stormwind City;;
347;Rethban Ore;75;;A;20;Stormwind City;;
346;Return to Kristoff;250;;A;20;Stormwind City;;
542;Return to Milton;350;;A;20;Stormwind City;;
538;Southshore;25;;A;20;Stormwind City;;
343;Speaking of Fortitude;10;;A;20;Stormwind City;;
7793;A Donation of Silk;350;;A;26;Stormwind City;;
1248;The Missing Diplomat;25;;A;28;Stormwind City;;
1249;The Missing Diplomat;75;;A;28;Stormwind City;;
1264;The Missing Diplomat;75;;A;28;Stormwind City;;
1266;The Missing Diplomat;25;;A;28;Stormwind City;;
1324;The Missing Diplomat;150;;A;28;Stormwind City;;
1447;The Missing Diplomat;75;;A;28;Stormwind City;;
543;The Perenolde Tiara;500;;A;30;Stormwind City;;
212;A Meal Served Cold;500;;A;35;Stormwind City;;
1363;Mazen's Behest;25;;A;37;Stormwind City;;
1364;Mazen's Behest;250;;A;37;Stormwind City;;
7794;A Donation of Mageweave;350;;A;40;Stormwind City;;
1477;Vital Supplies;25;;A;40;Stormwind City;;
5066;A Call to Arms: The Plaguelands!;10;;A;50;Stormwind City;;
7795;A Donation of Runecloth;350;;A;50;Stormwind City;;
7796;Additional Runecloth;75;r;A;50;Stormwind City;;14047x20
5048;Good Natured Emma;250;;A;50;Stormwind City;;
7640;Exorcising Terrordale;250;;A;60;Stormwind City;;
7648;Grimand's Finest Work;250;;A;60;Stormwind City;;
7647;Judgment and Redemption;500;;A;60;Stormwind City;;
7638;Lord Grayson Shadowbreaker;10;;A;60;Stormwind City;;
7646;The Divination Scryer;75;;A;60;Stormwind City;;
7781;The Lord of Blackrock;500;;A;60;Stormwind City;;
7782;The Lord of Blackrock;500;;A;60;Stormwind City;;
7495;Victory for the Alliance;500;;A;60;Stormwind City;;
24428;A Most Puzzling Circumstance;500;;;80;Stormwind City;;
204;Bad Medicine;250;;A;30;Stranglethorn Vale;;
200;Bookie Herod;150;;A;30;Stranglethorn Vale;;
202;Colonel Kurzen;350;;A;30;Stranglethorn Vale;;
215;Jungle Secrets;75;;A;30;Stranglethorn Vale;;
207;Kurzen's Mystery;350;;A;30;Stranglethorn Vale;;
206;Mai'Zoth;350;;A;30;Stranglethorn Vale;;
331;Report to Doren;250;;A;30;Stranglethorn Vale;;
574;Special Forces;250;;A;30;Stranglethorn Vale;;
198;Supplies to Private Thorsen;75;;A;30;Stranglethorn Vale;;
328;The Hidden Key;75;;A;30;Stranglethorn Vale;;
203;The Second Rebellion;150;;A;30;Stranglethorn Vale;;
329;The Spy Revealed!;75;;A;30;Stranglethorn Vale;;
205;Troll Witchery;250;;A;30;Stranglethorn Vale;;
602;Magical Analysis;75;;A;32;Stranglethorn Vale;;
622;Return to Corporal Kaleb;250;;A;32;Stranglethorn Vale;;
1425;Deliver the Shipment;150;;A;30;Swamp of Sorrows;;
1398;Driftwood;250;;A;30;Swamp of Sorrows;;
1396;Encroaching Wildlife;250;;A;30;Swamp of Sorrows;;
9609;Help Watcher Biggs;75;;A;30;Swamp of Sorrows;;
1421;The Lost Caravan;250;;A;30;Swamp of Sorrows;;
1423;The Lost Supplies;25;;A;30;Swamp of Sorrows;;
214;Red Silk Bandanas;500;;A;14;The Deadmines;;
166;The Defias Brotherhood;500;;A;14;The Deadmines;;
2040;Underground Assault;500;;A;15;The Deadmines;;
10373;A Call to Arms: The Plaguelands!;10;;A;50;The Exodar;;
391;The Stockade Riots;500;;A;16;The Stockade;;
377;Crime and Punishment;500;;A;22;The Stockade;;
387;Quell The Uprising;500;;A;22;The Stockade;;
388;The Color of Blood;500;;A;22;The Stockade;;
386;What Comes Around...;500;;A;22;The Stockade;;
5097;All Along the Watchtowers;250;;A;50;Western Plaguelands;;
5022;Better Late Than Never;75;;A;50;Western Plaguelands;;
5092;Clear the Way;250;;A;50;Western Plaguelands;;
5217;Return to Chillwind Camp;75;;A;50;Western Plaguelands;;
5220;Return to Chillwind Camp;75;;A;50;Western Plaguelands;;
5223;Return to Chillwind Camp;75;;A;50;Western Plaguelands;;
5226;Return to Chillwind Camp;75;;A;50;Western Plaguelands;;
5219;Target: Dalson's Tears;250;;A;50;Western Plaguelands;;
5216;Target: Felstone Field;250;;A;50;Western Plaguelands;;
5225;Target: Gahrron's Withering;250;;A;50;Western Plaguelands;;
5222;Target: Writhing Haunt;250;;A;50;Western Plaguelands;;
5215;The Scourge Cauldrons;10;;A;50;Western Plaguelands;;
5505;The Key to Scholomance;500;;A;55;Western Plaguelands;;
184;Furlbrow's Deed;150;;A;8;Westfall;;
102;Patrolling Westfall;250;;A;8;Westfall;;
9;The Killing Fields;250;;A;8;Westfall;;
22;Goretusk Liver Pie;250;;A;9;Westfall;;
151;Poor Old Blanchy;250;;A;9;Westfall;;
64;The Forgotten Heirloom;250;;A;9;Westfall;;
12;The People's Militia;250;;A;9;Westfall;;
13;The People's Militia;250;;A;9;Westfall;;
14;The People's Militia;350;;A;9;Westfall;;
36;Westfall Stew;75;;A;9;Westfall;;
38;Westfall Stew;250;;A;9;Westfall;;
6181;A Swift Message;25;;A;10;Westfall;;
6281;Continue to Stormwind;75;;A;10;Westfall;;
6261;Dungar Longdrink;25;;A;10;Westfall;;
153;Red Leather Bandanas;250;;A;10;Westfall;;
6285;Return to Lewis;350;;A;10;Westfall;;
65;The Defias Brotherhood;250;;A;14;Westfall;;
132;The Defias Brotherhood;75;;A;14;Westfall;;
135;The Defias Brotherhood;75;;A;14;Westfall;;
141;The Defias Brotherhood;25;;A;14;Westfall;;
142;The Defias Brotherhood;250;;A;14;Westfall;;
155;The Defias Brotherhood;350;;A;14;Westfall;;
471;Apprentice's Duties;250;;A;18;Wetlands;;
469;Daily Delivery;75;;A;18;Wetlands;;
484;Young Crocolisk Skins;250;;A;18;Wetlands;;
279;Claws from the Deep;250;;A;20;Wetlands;;
281;Reclaiming Goods;25;;A;20;Wetlands;;
286;Return the Statuette;150;;A;20;Wetlands;;
285;Search More Hovels;75;;A;20;Wetlands;;
284;The Search Continues;25;;A;20;Wetlands;;
293;Cleansing the Eye;250;;A;22;Wetlands;;
290;Lifting the Curse;75;;A;22;Wetlands;;
289;The Cursed Crew;150;;A;22;Wetlands;;
292;The Eye of Paleth;75;;A;22;Wetlands;;
9848;Secrets of the Daggerfen;250;;A;62;Zangarmarsh;;]],
		rewards = { [8] = { 46758 } },
	},
	["Syndicate"] = {
		kills = {
			{ "Alterac Mountains", 25, 3, "Myrokos Silentform" },
			{ "Alterac Mountains", 5, 3, "Carlo Aurelius, Fahrad, Lord Jorach Ravenholdt, Master Kang, Ravenholdt Assassin, Ravenholdt Guard, Simone Cantrell, Smudge Thunderwood and 2 more" },
		},
	},
	["The Aldor"] = {
		quests = [[
10640;Altruis;75;;;68;Nagrand;;
10380;A Dark Pact;250;;;67;Netherstorm;;
10381;Aldor No More;150;;;67;Netherstorm;;
10246;Attack on Manaforge Coruu;250;;;67;Netherstorm;;
10245;B'naar Console Transcription;75;;;67;Netherstorm;;
10409;Deathblow to the Legion;1000;;;67;Netherstorm;;
10241;Distraction at Manaforge B'naar;250;;;67;Netherstorm;;
10410;Ishanah's Help;150;;;67;Netherstorm;;
10313;Measuring Warp Energies;250;;;67;Netherstorm;;
10243;Naaru Technology;75;;;67;Netherstorm;;
10431;Outside Assistance;25;;;67;Netherstorm;;
10323;Shutting Down Manaforge Ara;250;;;67;Netherstorm;;
10299;Shutting Down Manaforge B'naar;250;;;67;Netherstorm;;
10321;Shutting Down Manaforge Coruu;250;;;67;Netherstorm;;
10322;Shutting Down Manaforge Duro;250;;;67;Netherstorm;;
10407;Socrethar's Shadow;350;;;67;Netherstorm;;
10328;Sunfury Briefings;250;;;67;Netherstorm;;
10637;A Necessary Distraction;250;;;68;Shadowmoon Valley;;
10587;Karabor Training Grounds;250;;;68;Shadowmoon Valley;;
10571;Oronu the Elder;250;;;68;Shadowmoon Valley;;
10816;Reclaiming Holy Grounds;250;;;68;Shadowmoon Valley;;
10650;Return to the Aldor;75;;;68;Shadowmoon Valley;;
10568;Tablets of Baa'ri;250;;;68;Shadowmoon Valley;;
10574;The Ashtongue Corruptors;250;;;68;Shadowmoon Valley;;
10619;The Ashtongue Tribe;250;;;68;Shadowmoon Valley;;
10575;The Warden's Cage;75;;;68;Shadowmoon Valley;;
10651;Varedis Must Be Stopped;1000;;;68;Shadowmoon Valley;;
10551;Allegiance to the Aldor;3500;;;60;Shattrath City;;
10554;Ishanah;10;;;60;Shattrath City;;
10020;A Cure for Zahlia;350;;;62;Shattrath City;;
10325;Marks of Kil'jaeden;250;;;62;Shattrath City;;
10326;More Marks of Kil'jaeden;250;r;;62;Shattrath City;;29425x10
10019;More Venom Sacs;250;r;;62;Shattrath City;;25802x8
10021;Restoring the Light;250;;;62;Shattrath City;;
10327;Single Mark of Kil'jaeden;25;r;;62;Shattrath City;;29425x1
10017;Strained Supplies;250;;;62;Shattrath City;;
10420;A Cleansing Light;350;;;64;Shattrath City;;
10421;Fel Armaments;350;r;;64;Shattrath City;;29740x1
11038;Assist Exarch Orelis;10;;;67;Shattrath City;;
10653;Marks of Sargeras;250;;;68;Shattrath City;;
10826;Marks of Sargeras;250;;;68;Shattrath City;;
10654;More Marks of Sargeras;250;r;;68;Shattrath City;;30809x10
10827;More Marks of Sargeras;250;r;;68;Shattrath City;;30809x10
10655;Single Mark of Sargeras;25;r;;68;Shattrath City;;30809x1
10828;Single Mark of Sargeras;25;r;;68;Shattrath City;;30809x1]],
		rewards = { [5] = { 23149, 30842, 23601 }, [6] = { 29129, 23145, 28881, 28878, 28885, 28882, 29704, 30843, 29693, 24293, 23603 }, [7] = { 29130, 24177, 29128, 29127, 29703, 29691, 25721, 23604 }, [8] = { 29123, 29124, 28886, 28887, 28888, 28889, 31779, 29702, 30844, 29689, 24295, 23602 } },
	},
	["The Ashen Verdict"] = {
		kills = {
			{ "Icecrown Citadel (Heroic)", 3000, nil, "The Lich King" },
			{ "Icecrown Citadel", 1500, nil, "The Lich King" },
			{ "Icecrown Citadel (Heroic)", 1500, nil, "The Lich King" },
			{ "Icecrown Citadel (Heroic)", 500, nil, "Blood-Queen Lana'thel, Festergut, Lady Deathwhisper, Lord Marrowgar, Professor Putricide, Rotface" },
			{ "Icecrown Citadel", 450, nil, "Sister Svalna" },
			{ "Icecrown Citadel (Heroic)", 450, nil, "Sister Svalna" },
			{ "Icecrown Citadel", 250, nil, "Blood-Queen Lana'thel, Deathbringer Saurfang, Festergut, Lady Deathwhisper, Lord Marrowgar, Professor Putricide, Rotface, Valithria Dreamwalker and 1 more" },
			{ "Icecrown Citadel (Heroic)", 250, nil, "Blood-Queen Lana'thel, Deathbringer Saurfang, Festergut, Lady Deathwhisper, Lord Marrowgar, Professor Putricide, Rotface, Valithria Dreamwalker" },
			{ "Icecrown Citadel (Heroic)", 165, nil, "Prince Keleseth, Prince Taldaram, Prince Valanar" },
			{ "Icecrown Citadel", 150, nil, "Precious, Rimefang, Spinestalker, Stinky" },
			{ "Icecrown Citadel (Heroic)", 150, nil, "Precious, Rimefang, Spinestalker, Stinky" },
			{ "Icecrown Citadel", 83, nil, "Prince Keleseth, Prince Taldaram, Prince Valanar" },
			{ "Icecrown Citadel (Heroic)", 83, nil, "Prince Keleseth, Prince Taldaram, Prince Valanar" },
			{ "Icecrown Citadel", 50, nil, "Deathbound Ward, Deathspeaker High Priest, Decaying Colossus, Frostwarden Handler, Val'kyr Herald" },
			{ "Icecrown Citadel (Heroic)", 50, nil, "Deathbound Ward, Deathspeaker High Priest, Decaying Colossus, Frostwarden Handler, Val'kyr Herald" },
			{ "Icecrown Citadel", 30, nil, "Blighted Abomination, Pustulating Horror" },
			{ "Icecrown Citadel (Heroic)", 30, nil, "Blighted Abomination, Pustulating Horror" },
			{ "Icecrown Citadel", 15, nil, "Ancient Skeletal Soldier, Darkfallen Advisor, Darkfallen Archmage, Darkfallen Blood Knight, Darkfallen Commander, Darkfallen Lieutenant, Darkfallen Noble, Darkfallen Tactician and 12 more" },
			{ "Icecrown Citadel (Heroic)", 15, nil, "Ancient Skeletal Soldier, Darkfallen Advisor, Darkfallen Archmage, Darkfallen Blood Knight, Darkfallen Commander, Darkfallen Lieutenant, Darkfallen Noble, Darkfallen Tactician and 12 more" },
			{ "Icecrown Citadel", 2, nil, "Frostwing Whelp, Ymirjar Battle-Maiden, Ymirjar Deathbringer, Ymirjar Frostbinder, Ymirjar Huntress, Ymirjar Warlord" },
			{ "Icecrown Citadel (Heroic)", 2, nil, "Frostwing Whelp, Ymirjar Battle-Maiden, Ymirjar Deathbringer, Ymirjar Frostbinder, Ymirjar Huntress, Ymirjar Warlord" },
		},
		quests = [[
24547;A Feast of Souls;350;;;80;Icecrown Citadel;;
24756;Blood Infusion;350;;;80;Icecrown Citadel;;
24874;Blood Quickening;350;w;;80;Icecrown Citadel;;
24879;Blood Quickening;350;w;;80;Icecrown Citadel;;
24815;Choose Your Path;250;;;80;Icecrown Citadel;;
24869;Deprogramming;350;w;;80;Icecrown Citadel;;
24875;Deprogramming;350;w;;80;Icecrown Citadel;;
24912;Empowerment;250;;;80;Icecrown Citadel;;
24757;Frost Infusion;350;;;80;Icecrown Citadel;;
24915;Mograine's Reunion;250;;;80;Icecrown Citadel;;
24827;Path of Courage;250;;;80;Icecrown Citadel;;
24834;Path of Courage;250;;;80;Icecrown Citadel;;
24835;Path of Courage;250;;;80;Icecrown Citadel;;
24823;Path of Destruction;250;;;80;Icecrown Citadel;;
24828;Path of Destruction;250;;;80;Icecrown Citadel;;
24829;Path of Destruction;250;;;80;Icecrown Citadel;;
25239;Path of Might;250;;;80;Icecrown Citadel;;
25240;Path of Might;250;;;80;Icecrown Citadel;;
25242;Path of Might;250;;;80;Icecrown Citadel;;
24826;Path of Vengeance;250;;;80;Icecrown Citadel;;
24832;Path of Vengeance;250;;;80;Icecrown Citadel;;
24833;Path of Vengeance;250;;;80;Icecrown Citadel;;
24825;Path of Wisdom;250;;;80;Icecrown Citadel;;
24830;Path of Wisdom;250;;;80;Icecrown Citadel;;
24831;Path of Wisdom;250;;;80;Icecrown Citadel;;
24914;Personal Property;250;;;80;Icecrown Citadel;;
24873;Residue Rendezvous;350;w;;80;Icecrown Citadel;;
24878;Residue Rendezvous;350;w;;80;Icecrown Citadel;;
24872;Respite for a Tormented Soul;350;w;;80;Icecrown Citadel;;
24880;Respite for a Tormented Soul;350;w;;80;Icecrown Citadel;;
24870;Securing the Ramparts;350;w;;80;Icecrown Citadel;;
24877;Securing the Ramparts;350;w;;80;Icecrown Citadel;;
24743;Shadow's Edge;250;;;80;Icecrown Citadel;;
24549;Shadowmourne...;3000;;;80;Icecrown Citadel;;
24748;The Lich King's Last Stand;3000;;;80;Icecrown Citadel;;
24545;The Sacred and the Corrupt;350;;;80;Icecrown Citadel;;
24548;The Splintered Throne;350;;;80;Icecrown Citadel;;
24749;Unholy Infusion;350;;;80;Icecrown Citadel;;]],
		rewards = { [6] = { 49958, 49954, 49963, 49961, 49966, 49956, 49974, 49972, 52023, 49970, 52022 }, [7] = { 49959, 49965, 49953, 49957, 49962, 49955, 49971, 49973, 49969 } },
	},
	["The Consortium"] = {
		kills = {
			{ "Mana-Tombs (Heroic)", 250, nil, "Nexus-Prince Shaffar, Pandemonius, Tavarok" },
			{ "Mana-Tombs", 70, 6, "Nexus-Prince Shaffar, Pandemonius, Tavarok" },
			{ "Mana-Tombs (Heroic)", 22, nil, "Nexus Terror" },
			{ "Mana-Tombs (Heroic)", 15, nil, "Ethereal Crypt Raider, Ethereal Darkcaster, Ethereal Priest, Ethereal Scavenger, Ethereal Sorcerer, Ethereal Spellbinder, Ethereal Theurgist, Nexus Stalker and 1 more" },
			{ "Mana-Tombs", 10, 4, "Nexus Terror" },
			{ "Mana-Tombs", 7, 4, "Ethereal Crypt Raider, Ethereal Darkcaster, Ethereal Priest, Ethereal Scavenger, Ethereal Sorcerer, Ethereal Spellbinder, Ethereal Theurgist, Nexus Stalker and 1 more" },
			{ "Mana-Tombs (Heroic)", 3, nil, "Mana Leech" },
			{ "Mana-Tombs", 1, 4, "Mana Leech" },
		},
		quests = [[
10975;Purging the Chambers of Bash'ir;500;r;;70;Blade's Edge Mountains;;29460x5
10974;Stasis Chambers of Bash'ir;500;;;70;Blade's Edge Mountains;;
10976;The Mark of the Nexus-King;500;;;70;Blade's Edge Mountains;;
11382;Wanted: Aeonus's Hourglass;350;d;;70;Caverns of Time;;
11383;Wanted: Rift Lords;250;d;;70;Caverns of Time;;
11378;Wanted: The Epoch Hunter's Head;350;d;;70;Caverns of Time;;
11363;Wanted: Bladefist's Seal;350;d;;70;Hellfire Citadel;;
11362;Wanted: Keli'dan's Feathered Stave;350;d;;70;Hellfire Citadel;;
11354;Wanted: Nazan's Riding Crop;350;d;;70;Hellfire Citadel;;
11364;Wanted: Shattered Hand Centurions;250;d;;70;Hellfire Citadel;;
11500;Wanted: Sisters of Torment;250;d;;70;Magisters' Terrace;;
11499;Wanted: The Signet Ring of Prince Kael'thas;350;d;;70;Magisters' Terrace;;
10216;Safety Is Job One;350;;;64;Mana-Tombs;;
10165;Undercutting the Competition;500;;;64;Mana-Tombs;;
10981;Nexus-Prince Shaffar's Personal Chamber;500;r;;70;Mana-Tombs;;31941x1
10977;Stasis Chambers of the Mana-Tombs;500;;;70;Mana-Tombs;;
9914;A Head Full of Ivory;250;;;64;Nagrand;;
9925;Matters of Security;250;;;64;Nagrand;;
9883;More Crystal Fragments;250;r;;64;Nagrand;;25416x10
9915;More Heads Full of Ivory;250;r;;64;Nagrand;;25463x3
9892;More Obsidian Warbeads;250;r;;64;Nagrand;;25433x10
9893;Obsidian Warbeads;250;;;64;Nagrand;;
9882;Stealing from Thieves;250;;;64;Nagrand;;
9913;The Consortium Needs You!;10;;;64;Nagrand;;
9900;Gava'xi;250;;;65;Nagrand;;
10262;A Heap of Ethereals;250;;;67;Netherstorm;;
10436;All Clear!;250;;;67;Netherstorm;;
10268;An Audience with the Prince;75;;;67;Netherstorm;;
10308;Another Heap of Ethereals;250;r;;67;Netherstorm;;29209x10
10263;Assisting the Consortium;10;;;67;Netherstorm;;
10264;Assisting the Consortium;10;;;67;Netherstorm;;
10265;Consortium Crystal Collection;250;;;67;Netherstorm;;
10418;Deal With the Saboteurs;250;;;67;Netherstorm;;
10855;Fel Reavers, No Thanks!;250;;;67;Netherstorm;;
10276;Full Triangle;500;;;67;Netherstorm;;
10293;Hitting the Motherlode;250;;;67;Netherstorm;;
10348;New Opportunities;250;;;67;Netherstorm;;
10266;Request for Assistance;25;;;67;Netherstorm;;
10267;Rightful Repossession;250;;;67;Netherstorm;;
10417;Run a Diagnostic!;150;;;67;Netherstorm;;
10857;Teleport This!;350;;;67;Netherstorm;;
10856;The Best Defense;250;;;67;Netherstorm;;
10269;Triangulation Point One;250;;;67;Netherstorm;;
10275;Triangulation Point Two;250;;;67;Netherstorm;;
10205;Warp-Raider Nesaad;250;;;67;Netherstorm;;
10270;A Not-So-Modest Proposal;250;;;68;Netherstorm;;
10353;Arconus the Insatiable;250;;;68;Netherstorm;;
10422;Captain Tyralius;250;;;68;Netherstorm;;
10318;Dealing with the Overmaster;250;;;68;Netherstorm;;
10439;Dimensius the All-Devouring;500;;;68;Netherstorm;;
10311;Drijya Needs Your Help;10;;;68;Netherstorm;;
10411;Electro-Shock Goodness!;250;;;68;Netherstorm;;
10425;Escape from the Staging Grounds;250;;;68;Netherstorm;;
10290;In Search of Farahlite;250;;;68;Netherstorm;;
10899;Master of Transmutation;250;;;68;Netherstorm;;
10315;Neutralizing the Nethermancers;250;;;68;Netherstorm;;
10438;On Nethery Wings;250;;;68;Netherstorm;;
10437;Recipe for Destruction;250;;;68;Netherstorm;;
10310;Sabotage the Warp-Gate!;350;;;68;Netherstorm;;
10335;Surveying the Ruins;250;;;68;Netherstorm;;
10345;The Flesh Lies...;250;;;68;Netherstorm;;
10413;The Horrors of Pollution;250;;;68;Netherstorm;;
10336;The Minions of Culuthas;250;;;68;Netherstorm;;
10970;A Mission of Mercy;350;;;70;Netherstorm;;
10973;A Thousand Worlds;500;;;70;Netherstorm;;
10972;Ethereum Prisoner I.D. Catalogue;250;r;;70;Netherstorm;;31957x1
10971;Ethereum Secrets;250;;;70;Netherstorm;;
10969;Seek Out Ameer;10;;;70;Netherstorm;;
10339;The Ethereum;250;;;70;Netherstorm;;
11384;Wanted: A Warp Splinter Clipping;350;d;;70;Tempest Keep;;
11389;Wanted: Arcatraz Sentinels;250;d;;70;Tempest Keep;;
11386;Wanted: Pathaleon's Projector;350;d;;70;Tempest Keep;;
11385;Wanted: Sunseeker Channelers;250;d;;70;Tempest Keep;;
11387;Wanted: Tempest-Forge Destroyers;250;d;;70;Tempest Keep;;
11388;Wanted: The Scroll of Skyriss;350;d;;70;Tempest Keep;;
11376;Wanted: Malicious Instructors;250;d;;70;Terokkar Forest;;
11375;Wanted: Murmur's Whisper;350;d;;70;Terokkar Forest;;
11373;Wanted: Shaffar's Wondrous Pendant;500;d;;70;Terokkar Forest;;
11374;Wanted: The Exarch's Soul Gem;350;d;;70;Terokkar Forest;;
11372;Wanted: The Headfeathers of Ikiss;350;d;;70;Terokkar Forest;;
11369;Wanted: A Black Stalker Egg;350;d;;70;Zangarmarsh;;
11371;Wanted: Coilfang Myrmidons;250;d;;70;Zangarmarsh;;
11368;Wanted: The Heart of Quagmirran;350;d;;70;Zangarmarsh;;
11370;Wanted: The Warlord's Treatise;350;d;;70;Zangarmarsh;;]],
		rewards = { [5] = { 25732, 23136, 23146, 28274 }, [6] = { 29456, 29457, 25733, 29118, 23134, 23155, 23150, 25902, 25908, 22552, 24314 }, [7] = { 29115, 24178, 29116, 25734, 29117, 25903, 33156, 33305, 22535, 23874 }, [8] = { 29121, 29119, 29122, 33622, 31776 } },
	},
	["The Defilers"] = {
		quests = [[
8165;More Resource Crates;75;r;H;20;Arathi Basin;;19725x1
8171;The Battle for Arathi Basin!;500;;H;20;Arathi Basin;;
8263;Defiler's Basic Care Package;10;;H;25;Arathi Basin;;
8164;More Resource Crates;75;r;H;30;Arathi Basin;;19725x1
8170;The Battle for Arathi Basin!;500;;H;30;Arathi Basin;;
8264;Defiler's Standard Care Package;10;;H;35;Arathi Basin;;
8163;More Resource Crates;75;r;H;40;Arathi Basin;;19725x1
8169;The Battle for Arathi Basin!;500;;H;40;Arathi Basin;;
8265;Defiler's Advanced Care Package;10;;H;45;Arathi Basin;;
8124;More Resource Crates;75;r;H;50;Arathi Basin;;19725x1
8120;The Battle for Arathi Basin!;500;;H;50;Arathi Basin;;
8300;More Resource Crates;75;r;H;60;Arathi Basin;;19725x1
8122;Take Five Bases;500;;H;60;Arathi Basin;;
8121;Take Four Bases;1000;;H;60;Arathi Basin;;]],
	},
	["The Frostborn"] = {
		quests = [[
12875;An Experienced Guide;250;;A;77;The Storm Peaks;;
12867;Baby Stealers;250;;A;77;The Storm Peaks;;
12874;Fervor of the Frostborn;250;;A;77;The Storm Peaks;;
12879;Fury of the Frostborn King;350;;A;77;The Storm Peaks;;
12865;Loyal Companions;250;;A;77;The Storm Peaks;;
12864;Missing Scouts;250;;A;77;The Storm Peaks;;
12863;Offering Thanks;10;;A;77;The Storm Peaks;;
12869;Pushed Too Far;250;d;A;77;The Storm Peaks;;
12868;Sirana Iceshriek;350;;A;77;The Storm Peaks;;
12866;Stemming the Aggressors;250;;A;77;The Storm Peaks;;
12973;The Brothers Bronzebeard;500;;A;77;The Storm Peaks;;
12873;The Frostborn King;10;;A;77;The Storm Peaks;;
12877;The Lonesome Watcher;250;;A;77;The Storm Peaks;;
12876;Unwelcome Guests;250;;A;77;The Storm Peaks;;]],
	},
	["The Hand of Vengeance"] = {
		quests = [[
12274;A Fall From Grace;250;;H;71;Dragonblight;;
12240;A Means to an End;250;;H;71;Dragonblight;;
12304;Beachfront Property;250;;H;71;Dragonblight;;
12206;Blighted Last Rites;10;;H;71;Dragonblight;;
12232;Bombard the Ballistae;250;;H;71;Dragonblight;;
12285;Do Unto Others;350;;H;71;Dragonblight;;
12200;Emerald Dragon Tears;250;;H;71;Dragonblight;;
12243;Fire Upon the Waters;250;;H;71;Dragonblight;;
12214;Fresh Remounts;250;;H;71;Dragonblight;;
12303;Funding the War Effort;250;;H;71;Dragonblight;;
12189;Imbeciles Abound!;25;;H;71;Dragonblight;;
12211;Let Them Not Rise!;250;;H;71;Dragonblight;;
12209;Materiel Plunder;250;;H;71;Dragonblight;;
12234;Need to Know;250;;H;71;Dragonblight;;
12245;No Mercy for the Captured;250;;H;71;Dragonblight;;
12218;Spread the Good Word;250;;H;71;Dragonblight;;
12230;Stealing from the Siegesmiths;250;;H;71;Dragonblight;;
12273;The Denouncement;350;;H;71;Dragonblight;;
12221;The Forsaken Blight;150;;H;71;Dragonblight;;
12188;The Forsaken Blight and You: How Not to Die;250;;H;71;Dragonblight;;
12260;The Perfect Dissemblance;250;;H;71;Dragonblight;;
12271;The Rod of Compulsion;75;;H;71;Dragonblight;;
12239;The Spy in New Hearthglen;250;;H;71;Dragonblight;;
12283;The Truth Will Out;250;;H;71;Dragonblight;;
12182;To Venomspite!;10;;H;71;Dragonblight;;
12252;Torture the Torturer;250;;H;71;Dragonblight;;
12205;Wanted: The Scarlet Onslaught;250;;H;71;Dragonblight;;
12254;Without a Prayer;250;;H;71;Dragonblight;;
12488;The High Executor Needs You;10;;H;73;Dragonblight;;
12952;Gem Perfection;25;;H;65;Howling Fjord;;
13089;Northern Cooking;75;;H;65;Howling Fjord;;
11305;A Tailor-Made Formula;250;;H;68;Howling Fjord;;
12482;Against Nifflevar;250;;H;68;Howling Fjord;;
11306;Apply Heat and Stir;150;;H;68;Howling Fjord;;
11283;Baleheim Bodycount;250;;H;68;Howling Fjord;;
11280;Draconis Gastritis;250;;H;68;Howling Fjord;;
11307;Field Test;250;;H;68;Howling Fjord;;
11279;Green Eggs and Whelps;250;;H;68;Howling Fjord;;
11232;Guide Our Sights;250;;H;68;Howling Fjord;;
11233;Landing the Killing Blow;350;;H;68;Howling Fjord;;
11227;Let Them Eat Crow;250;;H;68;Howling Fjord;;
11304;New Agamand;10;;H;68;Howling Fjord;;
11234;Report to Anselm;75;;H;68;Howling Fjord;;
11221;Reports from the Field;150;;H;68;Howling Fjord;;
11170;Test at Sea;250;;H;68;Howling Fjord;;
11303;The Ambush;350;;H;68;Howling Fjord;;
11270;War is Hell;250;;H;68;Howling Fjord;;
11397;And You Thought Murlocs Smelled Bad!;250;;H;69;Howling Fjord;;
11301;Brains! Brains! Brains!;250;;H;69;Howling Fjord;;
11399;Bring Down Those Shields;350;;H;69;Howling Fjord;;
11398;It's a Scourge Device;10;;H;69;Howling Fjord;;
11298;What's in That Brew?;250;;H;69;Howling Fjord;;
12181;Give it a Name;10;;H;71;Howling Fjord;;]],
	},
	["The Kalu'ak"] = {
		quests = [[
11620;A Father's Words;150;;;68;Borean Tundra;;
11623;A Visit to the Curator;250;;;68;Borean Tundra;;
11656;Burn in Effigy;250;;H;68;Borean Tundra;;
12471;Cruelty of the Kvaldir;150;;;68;Borean Tundra;;
11619;Gamel the Cruel;250;;;68;Borean Tundra;;
11617;Hampering Their Escape;350;;;68;Borean Tundra;;
11660;Horn of the Ancient Mariner;250;;H;68;Borean Tundra;;
11655;Into the Mist;250;;H;68;Borean Tundra;;
11613;Karuk's Oath;350;;;68;Borean Tundra;;
11610;Leading the Ancestors Home;350;;;68;Borean Tundra;;
11950;Muahit's Wisdom;250;;;68;Borean Tundra;;
11949;Not Without a Fight!;250;;;68;Borean Tundra;;
11661;Orabus the Helmsman;250;;H;68;Borean Tundra;;
11609;Picking Up the Pieces;250;;;68;Borean Tundra;;
11945;Preparing for the Worst;250;d;;68;Borean Tundra;;
11612;Reclaiming the Quarry;250;;;68;Borean Tundra;;
11662;Seek Out Karuk!;250;;H;68;Borean Tundra;;
11961;Spirits Watch Over Us;150;;;68;Borean Tundra;;
11626;The Emissary;500;;;68;Borean Tundra;;
11605;The Honored Ancestors;250;;;68;Borean Tundra;;
11607;The Lost Spirits;250;;;68;Borean Tundra;;
11968;The Tides Turn;250;;;68;Borean Tundra;;
24806;Better Luck Next Time;75;r;;1;Dalaran;;50289x1
24803;Kalu'ak Fishing Derby;2500;r;;1;Dalaran;;50289x1
12117;Travel to Moa'ki Harbor;10;;;68;Dragonblight;;
12118;Travel to Moa'ki Harbor;10;;;68;Dragonblight;;
12032;Conversing With the Depths;500;;;71;Dragonblight;;
12030;Elder Mana'loa;250;;;71;Dragonblight;;
12031;Freedom for the Lingering;250;;;71;Dragonblight;;
11958;Let Nothing Go To Waste;250;;;71;Dragonblight;;
12017;Meat on the Hook;350;;;71;Dragonblight;;
11960;Planning for the Future;250;d;;71;Dragonblight;;
12011;Signs of Big Watery Trouble;10;;;71;Dragonblight;;
11959;Slay Loguhn;350;;;71;Dragonblight;;
12028;Spiritual Insight;250;;;71;Dragonblight;;
12016;The Bait;250;;;71;Dragonblight;;
12009;Tua'kea's Crab Traps;250;;;71;Dragonblight;;
11510;"Scoodles";250;;;68;Howling Fjord;;
11568;A Return to Resting;250;;;68;Howling Fjord;;
11507;Elder Atuik and Kamagua;75;;;68;Howling Fjord;;
11508;Grezzix Spindlesnap;10;;;68;Howling Fjord;;
11527;Mutiny on the Mercy;150;;;68;Howling Fjord;;
11573;Orfus of Kamagua;25;;A;68;Howling Fjord;;
11572;Return to Atuik;500;;;68;Howling Fjord;;
11529;Sorlof's Booty;150;;;68;Howling Fjord;;
11509;Street "Cred";25;;;68;Howling Fjord;;
11567;The Ancient Armor of the Kvaldir;250;;;68;Howling Fjord;;
11504;The Dead Rise!;250;;;68;Howling Fjord;;
11512;The Frozen Heart of Isuldof;250;;;68;Howling Fjord;;
11519;The Lost Shield of the Aesirites;150;;;68;Howling Fjord;;
11530;The Shield of the Aesirites;250;;;68;Howling Fjord;;
11511;The Staff of Storm's Fury;250;;;68;Howling Fjord;;
11457;Arming Kamagua;250;;;69;Howling Fjord;;
11458;Avenge Iskaal;350;;;69;Howling Fjord;;
11456;Feeding the Survivors;250;;;69;Howling Fjord;;
11472;The Way to His Heart...;250;d;;69;Howling Fjord;;]],
		rewards = { [5] = { 41568, 44049 }, [6] = { 44059, 44060, 44057, 44511, 44061, 44062, 44054, 44055, 44058, 41574 }, [7] = { 44509, 44052, 44051, 44053, 45774 }, [8] = { 44050, 44723 } },
	},
	["The League of Arathor"] = {
		quests = [[
8158;More Resource Crates;75;r;A;20;Arathi Basin;;19725x1
8168;The Battle for Arathi Basin!;500;;A;20;Arathi Basin;;
8260;Arathor Basic Care Package;10;;A;25;Arathi Basin;;
8159;More Resource Crates;75;r;A;30;Arathi Basin;;19725x1
8167;The Battle for Arathi Basin!;500;;A;30;Arathi Basin;;
8261;Arathor Standard Care Package;10;;A;35;Arathi Basin;;
8157;More Resource Crates;75;r;A;40;Arathi Basin;;19725x1
8166;The Battle for Arathi Basin!;500;;A;40;Arathi Basin;;
8262;Arathor Advanced Care Package;10;;A;45;Arathi Basin;;
8081;More Resource Crates;75;r;A;50;Arathi Basin;;19725x1
8105;The Battle for Arathi Basin!;500;;A;50;Arathi Basin;;
8115;Control Five Bases;500;;A;60;Arathi Basin;;
8114;Control Four Bases;1000;;A;60;Arathi Basin;;
8298;More Resource Crates;75;r;A;60;Arathi Basin;;19725x1]],
	},
	["The Mag'har"] = {
		kills = {
			{ "Nagrand", 10, nil, "Warmaul Chef Bufferlo, Boulderfist Crusher, Boulderfist Hunter, Boulderfist Mage, Boulderfist Mystic, Boulderfist Warrior, Kil'sorrow Cultist, Kil'sorrow Ritualist and 11 more" },
			{ "Shadowmoon Valley", 10, nil, "Kil'sorrow Deathsworn" },
			{ "Terokkar Forest", 10, nil, "Boulderfist Invader" },
			{ "Nagrand", 2, nil, "Murkblood Scavenger" },
		},
		quests = [[
10167;Auchindoun...;700;;H;66;Auchenai Crypts;;
9442;A Debilitating Sickness;500;;H;60;Hellfire Peninsula;;
9410;A Spirit Guide;700;;H;60;Hellfire Peninsula;;
9447;Administering the Salve;500;;H;60;Hellfire Peninsula;;
9441;Envoy to the Mag'har;500;;H;60;Hellfire Peninsula;;
9907;An Audacious Advance;700;;H;64;Nagrand;;
9891;Because Kilrath is a Coward;500;;H;64;Nagrand;;
9916;Bleeding Hollow Supply Crates;500;;H;64;Nagrand;;
10107;Diplomatic Measures;150;;H;64;Nagrand;;
11503;Enemies, Old and New;500;d;H;64;Nagrand;;
9866;He Will Walk The Earth...;75;;H;64;Nagrand;;
9906;Message in a Battle;500;;H;64;Nagrand;;
9934;Message to Garadar;700;;H;64;Nagrand;;
9872;Murkblood Invaders;500;;H;64;Nagrand;;
9867;Murkblood Leaders...;500;;;64;Nagrand;;
9865;Once Were Warriors;500;;H;64;Nagrand;;
9910;Standards and Practices;500;;H;64;Nagrand;;
9864;The Missing War Party;25;;H;64;Nagrand;;
9870;The Throne of the Elements;25;;H;64;Nagrand;;
9868;The Totem of Kar'dash;700;;H;64;Nagrand;;
9863;Vile Idolatry;500;;H;64;Nagrand;;
9935;Wanted: Giselda the Crone;500;;H;64;Nagrand;;
9939;Wanted: Zorbo the Advisor;500;;H;64;Nagrand;;
9946;Cho'war the Pillager;700;;H;65;Nagrand;;
9948;Finding the Survivors;700;;H;65;Nagrand;;
9944;Missing Mag'hari Procession;10;;H;65;Nagrand;;
10478;More Warbeads!;500;r;H;65;Nagrand;;25433x10
10479;Proving Your Strength;500;;H;65;Nagrand;;
9945;War on the Warmaul;500;;H;65;Nagrand;;
10102;A Secret Revealed;500;;H;66;Nagrand;;
10085;A Visit With The Ancestors;500;;H;66;Nagrand;;
10044;A Visit With the Greatmother;25;;H;66;Nagrand;;
10212;Hero of the Mag'har;2000;;H;66;Nagrand;;
10045;Material Components;700;;H;66;Nagrand;;
10170;Return to the Greatmother;10;;H;66;Nagrand;;
10082;The Agitated Ancestors;500;;H;66;Nagrand;;
10171;The Inconsolable Chieftain;10;;H;66;Nagrand;;
10172;There Is No Hope;25;;H;66;Nagrand;;
10175;Thrall, Son of Durotan;500;;H;66;Nagrand;;
10081;To Meet Mother Kashur;10;;H;66;Nagrand;;
9937;Wanted: Durn the Hungerer;700;;H;66;Nagrand;;
10101;When Spirits Speak;500;;H;66;Nagrand;;
9889;Don't Kill the Fat One;1000;;H;64;Terokkar Forest;;
9890;Success!;10;;H;64;Terokkar Forest;;
9888;The Impotent Leader;500;;H;64;Terokkar Forest;;]],
		rewards = { [5] = { 25741 }, [6] = { 29143, 25742, 34174, 34172, 29664 }, [7] = { 29145, 25743, 29147, 29141, 22917 }, [8] = { 31829, 29102, 31831, 29104, 31833, 29105, 31835, 29103, 29139, 29135, 29137, 31773 } },
	},
	["The Oracles"] = {
		quests = [[
12704;Appeasing the Great Rain Stone;250;d;;76;Sholazar Basin;;
12574;Back So Soon?;250;;;76;Sholazar Basin;;
12576;Forced Hand;350;;;76;Sholazar Basin;;
12570;Fortunate Misunderstandings;350;;;76;Sholazar Basin;;
12577;Home Time!;250;;;76;Sholazar Basin;;
12571;Make the Bad Snake Go Away;350;;;76;Sholazar Basin;;
12573;Making Peace;350;;;76;Sholazar Basin;;
12761;Mastery of the Crystals;350;d;;76;Sholazar Basin;;
12762;Power of the Great Ones;350;d;;76;Sholazar Basin;;
12578;The Angry Gorloc;250;;;76;Sholazar Basin;;
12575;The Lost Mistwhisper Treasure;350;;;76;Sholazar Basin;;
12705;Will of the Titans;350;d;;76;Sholazar Basin;;
12735;A Cleansing Song;250;d;;77;Sholazar Basin;;
12737;Song of Fecundity;250;d;;77;Sholazar Basin;;
12736;Song of Reflection;250;d;;77;Sholazar Basin;;
12726;Song of Wind and Water;250;d;;77;Sholazar Basin;;]],
		rewards = { [5] = { 41567, 44065 }, [6] = { 44071 }, [7] = { 41724, 44104, 44112, 44106, 44111, 44110, 44108, 44109, 39878 }, [8] = { 44074 } },
	},
	["The Scale of the Sands"] = {
		kills = {
			{ "Hyjal Summit", 1500, nil, "Archimonde" },
			{ "Hyjal Summit", 12, nil, "Abomination, Ghoul, Shadowy Necromancer" },
		},
		quests = [[
10474;Champion's Covenant;350;;;70;Caverns of Time;;
10470;Champion's Oath;350;;;70;Caverns of Time;;
10462;Champion's Pledge;250;;;70;Caverns of Time;;
10466;Champion's Vow;350;;;70;Caverns of Time;;
10475;Defender's Covenant;350;;;70;Caverns of Time;;
10471;Defender's Oath;350;;;70;Caverns of Time;;
10460;Defender's Pledge;250;;;70;Caverns of Time;;
10467;Defender's Vow;350;;;70;Caverns of Time;;
10473;Restorer's Covenant;350;;;70;Caverns of Time;;
10469;Restorer's Oath;350;;;70;Caverns of Time;;
10461;Restorer's Pledge;250;;;70;Caverns of Time;;
10465;Restorer's Vow;350;;;70;Caverns of Time;;
10472;Sage's Covenant;350;;;70;Caverns of Time;;
10468;Sage's Oath;350;;;70;Caverns of Time;;
10463;Sage's Pledge;250;;;70;Caverns of Time;;
10464;Sage's Vow;350;;;70;Caverns of Time;;
13432;The Vials of Eternity;3000;;;70;Caverns of Time;;]],
		rewards = { [5] = { 32274, 32283, 32290, 32277, 32293, 32288, 32282, 32291, 32286, 32287, 32284, 32281, 32294 }, [6] = { 32299, 32311, 35765, 32306, 32301, 32300, 32312, 32305, 32304, 35763, 32310, 35762, 35764, 31737, 31735 }, [7] = { 32309, 32292, 32302, 32308 } },
	},
	["The Scryers"] = {
		quests = [[
10689;Altruis;75;;;68;Nagrand;;
10197;A Convincing Disguise;250;;;67;Netherstorm;;
10202;A Defector;75;;;67;Netherstorm;;
10508;A Gift for Voren'thal;350;;;67;Netherstorm;;
10652;Behind Enemy Lines;10;;;67;Netherstorm;;
10204;Bloodgem Crystals;250;;;67;Netherstorm;;
10432;Damning Evidence;250;;;67;Netherstorm;;
10193;High Value Targets;250;;;67;Netherstorm;;
10198;Information Gathering;150;;;67;Netherstorm;;
10341;Kick Them While They're Down;250;;;67;Netherstorm;;
10189;Manaforge B'naar;250;;;67;Netherstorm;;
10365;Shutting Down Manaforge Ara;250;;;67;Netherstorm;;
10329;Shutting Down Manaforge B'naar;250;;;67;Netherstorm;;
10330;Shutting Down Manaforge Coruu;250;;;67;Netherstorm;;
10338;Shutting Down Manaforge Duro;250;;;67;Netherstorm;;
10194;Stealth Flight;10;;;67;Netherstorm;;
10507;Turning Point;1000;;;67;Netherstorm;;
10688;A Necessary Distraction;250;;;68;Shadowmoon Valley;;
10687;Karabor Training Grounds;250;;;68;Shadowmoon Valley;;
10823;More Sunfury Signets;250;r;;68;Shadowmoon Valley;;30810x10
10684;Oronu the Elder;250;;;68;Shadowmoon Valley;;
10691;Return to the Scryers;75;;;68;Shadowmoon Valley;;
10824;Sunfury Signets;250;;;68;Shadowmoon Valley;;
10683;Tablets of Baa'ri;250;;;68;Shadowmoon Valley;;
10807;The Ashtongue Broken;250;;;68;Shadowmoon Valley;;
10685;The Ashtongue Corruptors;250;;;68;Shadowmoon Valley;;
10817;The Great Retribution;250;;;68;Shadowmoon Valley;;
10686;The Warden's Cage;75;;;68;Shadowmoon Valley;;
10692;Varedis Must Be Stopped;1000;;;68;Shadowmoon Valley;;
10552;Allegiance to the Scryers;3500;;;60;Shattrath City;;
10553;Voren'thal the Seer;10;;;60;Shattrath City;;
10412;Firewing Signets;250;;;62;Shattrath City;;
10025;More Basilisk Eyes;250;r;;62;Shattrath City;;25744x8
10024;Voren'thal's Visions;250;;;62;Shattrath City;;
10419;Arcane Tomes;350;r;;64;Shattrath City;;29739x1
10415;More Firewing Signets;250;r;;64;Shattrath City;;29426x10
10414;Single Firewing Signet;25;r;;64;Shattrath City;;29426x1
10416;Synthesis of Power;350;;;64;Shattrath City;;
10509;Bound for Glory;150;;;67;Shattrath City;;
11039;Report to Spymaster Thalodien;10;;;67;Shattrath City;;
10658;More Sunfury Signets;250;r;;68;Shattrath City;;30810x10
10659;Single Sunfury Signet;25;r;;68;Shattrath City;;30810x1
10822;Single Sunfury Signet;25;r;;68;Shattrath City;;30810x1
10656;Sunfury Signets;250;;;68;Shattrath City;;]],
		rewards = { [5] = { 23133, 23597 }, [6] = { 23143, 28907, 28908, 28904, 28903, 29701, 29682, 24292, 23598 }, [7] = { 24176, 29134, 29131, 29132, 29133, 22908, 29700, 29684, 25722, 23599 }, [8] = { 29125, 29126, 28910, 28911, 28912, 28909, 29698, 29677, 24294, 23600, 31780 } },
	},
	["The Sha'tar"] = {
		kills = {
			{ "The Arcatraz (Heroic)", 250, nil, "Dalliah the Doomsayer, Wrath-Scryer Soccothrates, Zereketh the Unbound" },
			{ "The Botanica (Heroic)", 250, nil, "Commander Sarannis, High Botanist Freywinn, Laj, Thorngrin the Tender, Warp Splinter" },
			{ "The Mechanar (Heroic)", 250, nil, "Gatewatcher Gyro-Kill, Gatewatcher Iron-Hand, Mechano-Lord Capacitus, Nethermancer Sepethrea, Pathaleon the Calculator" },
			{ "The Arcatraz", 120, nil, "Dalliah the Doomsayer, Warden Mellichar, Wrath-Scryer Soccothrates, Zereketh the Unbound" },
			{ "The Botanica", 120, nil, "Commander Sarannis, High Botanist Freywinn, Laj, Thorngrin the Tender, Warp Splinter" },
			{ "The Mechanar", 120, nil, "Mechano-Lord Capacitus, Nethermancer Sepethrea, Pathaleon the Calculator" },
			{ "The Mechanar", 90, nil, "Gatewatcher Gyro-Kill, Gatewatcher Iron-Hand" },
			{ "The Arcatraz (Heroic)", 30, nil, "Arcatraz Sentinel, Death Watcher, Entropic Eye, Eredar Deathbringer, Eredar Soul-Eater, Gargantuan Abyssal, Negaton Screamer, Negaton Warp-Master and 6 more" },
			{ "The Mechanar (Heroic)", 30, nil, "Tempest-Forge Destroyer" },
			{ "The Arcatraz", 24, nil, "Arcatraz Sentinel, Death Watcher, Entropic Eye, Eredar Deathbringer, Eredar Soul-Eater, Gargantuan Abyssal, Negaton Screamer, Negaton Warp-Master and 6 more" },
			{ "The Mechanar", 24, nil, "Tempest-Forge Destroyer" },
			{ "The Arcatraz (Heroic)", 23, nil, "Sargeron Archer, Sargeron Hellcaller" },
			{ "The Arcatraz", 18, nil, "Sargeron Archer, Sargeron Hellcaller" },
			{ "The Arcatraz (Heroic)", 15, nil, "Arcatraz Defender, Arcatraz Warder, Ethereum Slayer, Ethereum Wave-Caster" },
			{ "The Botanica (Heroic)", 15, nil, "Bloodfalcon, Bloodwarder Falconer, Bloodwarder Greenkeeper, Bloodwarder Mender, Bloodwarder Protector, Bloodwarder Steward, Mutate Fear-Shrieker, Mutate Horror and 15 more" },
			{ "The Mechanar (Heroic)", 15, nil, "Bloodwarder Centurion, Bloodwarder Physician, Bloodwarder Slayer, Mechanar Crusher, Mechanar Driller, Mechanar Wrecker, Sunseeker Astromage, Sunseeker Engineer and 2 more" },
			{ "The Arcatraz", 12, nil, "Arcatraz Defender, Arcatraz Warder, Ethereum Life-Binder, Ethereum Slayer, Ethereum Wave-Caster" },
			{ "The Arcatraz (Heroic)", 12, nil, "Ethereum Life-Binder" },
			{ "The Botanica", 12, nil, "Bloodfalcon, Bloodwarder Falconer, Bloodwarder Greenkeeper, Bloodwarder Mender, Bloodwarder Protector, Bloodwarder Steward, Mutate Fear-Shrieker, Mutate Horror and 13 more" },
			{ "The Mechanar", 12, nil, "Bloodwarder Centurion, Bloodwarder Physician, Bloodwarder Slayer, Mechanar Crusher, Mechanar Driller, Mechanar Wrecker, Sunseeker Astromage, Sunseeker Engineer and 2 more" },
			{ "The Mechanar (Heroic)", 8, nil, "Mechanar Tinkerer" },
			{ "The Mechanar", 6, nil, "Mechanar Tinkerer" },
			{ "The Botanica", 4, nil, "Frayer, Frayer Wildling, Greater Frayer" },
			{ "The Botanica (Heroic)", 3, nil, "Frayer Wildling" },
		},
		quests = [[
10164;Everything Will Be Alright;500;;;64;Auchenai Crypts;;
10167;Auchindoun...;350;;H;66;Auchenai Crypts;;
13430;Trial of the Naaru: Magtheridon;500;;;70;Magtheridon's Lair;;
10251;The Master's Grand Design?;75;;;64;Nagrand;;
10252;Vision of the Dead;250;;;64;Nagrand;;
10102;A Secret Revealed;250;;H;66;Nagrand;;
10101;When Spirits Speak;250;;H;66;Nagrand;;
10560;Revered Among the Sha'tar;250;;;68;Netherstorm;;
10708;Akama's Promise;1000;;;68;Shadowmoon Valley;;
10781;Battle of the Crimson Watch;500;;;68;Shadowmoon Valley;;
10793;The Journal of Val'zareq: Portends of War;150;;;68;Shadowmoon Valley;;
10985;A Distraction for Akama;250;;;70;Shadowmoon Valley;;
10949;Entry Into the Black Temple;150;;;70;Shadowmoon Valley;;
10231;What Book? I Don't See Any Book.;250;;;64;Shattrath City;;
10280;Special Delivery to Shattrath City;1000;;;67;Shattrath City;;
10883;The Tempest Key;10;;;70;Shattrath City;;
10884;Trial of the Naaru: Mercy;500;;;70;Shattrath City;;
10885;Trial of the Naaru: Strength;500;;;70;Shattrath City;;
10886;Trial of the Naaru: Tenacity;500;;;70;Shattrath City;;
10882;Harbinger of Doom;1000;;;67;Tempest Keep;;
10704;How to Break Into the Arcatraz;1000;;;67;Tempest Keep;;
11007;Kael'thas and the Verdant Sphere;1000;;;70;Tempest Keep;;
11384;Wanted: A Warp Splinter Clipping;350;d;;70;Tempest Keep;;
11389;Wanted: Arcatraz Sentinels;250;d;;70;Tempest Keep;;
11386;Wanted: Pathaleon's Projector;350;d;;70;Tempest Keep;;
11385;Wanted: Sunseeker Channelers;250;d;;70;Tempest Keep;;
11387;Wanted: Tempest-Forge Destroyers;250;d;;70;Tempest Keep;;
11388;Wanted: The Scroll of Skyriss;350;d;;70;Tempest Keep;;
10210;A'dal;10;;;60;Terokkar Forest;;
10923;Evil Draws Near;350;;;63;Terokkar Forest;;
10920;For the Fallen;250;;;63;Terokkar Forest;;
10926;Return to Sha'tari Base Camp;250;;;63;Terokkar Forest;;
10873;Taken in the Night;250;;;63;Terokkar Forest;;
10921;Terokkarantula;250;;;63;Terokkar Forest;;
10877;The Dread Relic;250;;;63;Terokkar Forest;;
10228;Ezekiel;25;;;64;Terokkar Forest;;
10227;I See Dead Draenei;10;;;64;Terokkar Forest;;
10253;Levixus the Soul Caller;500;;;64;Terokkar Forest;;]],
		rewards = { [5] = { 25904 }, [6] = { 35404, 35416, 30826, 35359, 35330, 35345, 35362, 35333, 35368, 35341, 35407, 35381, 35388, 35395, 35380, 35375, 29195, 28273, 33155, 29717, 30634 }, [7] = { 29180, 24182, 29179, 29191, 28281, 22915, 33159, 22537, 13517 }, [8] = { 29177, 29176, 29175, 33153, 31354, 31781 } },
	},
	["The Silver Covenant"] = {
		quests = [[
13603;A Blade Fit For A Champion;250;d;A;77;Icecrown;;
13666;A Blade Fit For A Champion;250;d;A;77;Icecrown;;
13741;A Blade Fit For A Champion;250;d;A;77;Icecrown;;
13746;A Blade Fit For A Champion;250;d;A;77;Icecrown;;
13752;A Blade Fit For A Champion;250;d;A;77;Icecrown;;
13757;A Blade Fit For A Champion;250;d;A;77;Icecrown;;
13689;A Valiant Of Darnassus;10;;A;77;Icecrown;;
13688;A Valiant Of Gnomeregan;10;;A;77;Icecrown;;
13685;A Valiant Of Ironforge;10;;A;77;Icecrown;;
13684;A Valiant Of Stormwind;10;;A;77;Icecrown;;
13690;A Valiant Of The Exodar;10;;A;77;Icecrown;;
13592;A Valiant's Field Training;250;d;A;77;Icecrown;;
13744;A Valiant's Field Training;250;d;A;77;Icecrown;;
13749;A Valiant's Field Training;250;d;A;77;Icecrown;;
13755;A Valiant's Field Training;250;d;A;77;Icecrown;;
13760;A Valiant's Field Training;250;d;A;77;Icecrown;;
13600;A Worthy Weapon;250;d;A;77;Icecrown;;
13669;A Worthy Weapon;250;d;A;77;Icecrown;;
13742;A Worthy Weapon;250;d;A;77;Icecrown;;
13747;A Worthy Weapon;250;d;A;77;Icecrown;;
13753;A Worthy Weapon;250;d;A;77;Icecrown;;
13758;A Worthy Weapon;250;d;A;77;Icecrown;;
13790;Among the Champions;250;d;A;77;Icecrown;;
13793;Among the Champions;250;d;A;77;Icecrown;;
13847;At The Enemy's Gates;250;d;A;77;Icecrown;;
13851;At The Enemy's Gates;250;d;A;77;Icecrown;;
13852;At The Enemy's Gates;250;d;A;77;Icecrown;;
13854;At The Enemy's Gates;250;d;A;77;Icecrown;;
13855;At The Enemy's Gates;250;d;A;77;Icecrown;;
13861;Battle Before The Citadel;250;d;A;77;Icecrown;;
13864;Battle Before The Citadel;250;d;A;77;Icecrown;;
13625;Learning The Reins;250;d;A;77;Icecrown;;
13828;Mastery Of Melee;75;;A;77;Icecrown;;
13837;Mastery Of The Charge;75;;A;77;Icecrown;;
13835;Mastery Of The Shield-Breaker;75;;A;77;Icecrown;;
13789;Taking Battle To The Enemy;250;d;A;77;Icecrown;;
13791;Taking Battle To The Enemy;250;d;A;77;Icecrown;;
13667;The Argent Tournament;10;;A;77;Icecrown;;
13679;The Aspirant's Challenge;250;;A;77;Icecrown;;
13616;The Edge Of Winter;250;d;A;77;Icecrown;;
13670;The Edge Of Winter;250;d;A;77;Icecrown;;
13743;The Edge Of Winter;250;d;A;77;Icecrown;;
13748;The Edge Of Winter;250;d;A;77;Icecrown;;
13754;The Edge Of Winter;250;d;A;77;Icecrown;;
13759;The Edge Of Winter;250;d;A;77;Icecrown;;
13665;The Grand Melee;250;d;A;77;Icecrown;;
13745;The Grand Melee;250;d;A;77;Icecrown;;
13750;The Grand Melee;250;d;A;77;Icecrown;;
13756;The Grand Melee;250;d;A;77;Icecrown;;
13761;The Grand Melee;250;d;A;77;Icecrown;;
13699;The Valiant's Challenge;250;;A;77;Icecrown;;
13713;The Valiant's Challenge;250;;A;77;Icecrown;;
13723;The Valiant's Challenge;250;;A;77;Icecrown;;
13724;The Valiant's Challenge;250;;A;77;Icecrown;;
13725;The Valiant's Challenge;250;;A;77;Icecrown;;
13714;The Valiant's Charge;250;;A;77;Icecrown;;
13715;The Valiant's Charge;250;;A;77;Icecrown;;
13716;The Valiant's Charge;250;;A;77;Icecrown;;
13717;The Valiant's Charge;250;;A;77;Icecrown;;
13718;The Valiant's Charge;250;;A;77;Icecrown;;
13682;Threat From Above;250;d;A;77;Icecrown;;
13788;Threat From Above;250;d;A;77;Icecrown;;
13671;Training In The Field;250;d;A;77;Icecrown;;
13672;Up To The Challenge;10;;A;77;Icecrown;;
24553;The Purification of Quel'Delar;500;;A;80;Sunwell Plateau;;
24595;The Purification of Quel'Delar;500;;A;80;Sunwell Plateau;;]],
		rewards = { [8] = { 46815, 46813, 46820, 46817 } },
	},
	["The Sons of Hodir"] = {
		quests = [[
13108;Whatever it Takes!;500;;;77;Halls of Lightning;;
12976;A Monument to the Fallen;75;;;77;The Storm Peaks;;
12956;A Spark of Hope;22000;;;77;The Storm Peaks;;
12977;Blowing Hodir's Horn;350;d;;77;The Storm Peaks;;
13420;Everfrost;350;;;77;The Storm Peaks;;
13046;Feeding Arngrim;350;d;;77;The Storm Peaks;;
12985;Forging a Head;250;;;77;The Storm Peaks;;
12924;Forging an Alliance;250;;;77;The Storm Peaks;;
13559;Hodir's Tribute;500;r;;77;The Storm Peaks;;42780x10
12981;Hot and Cold;350;d;;77;The Storm Peaks;;
12975;In Memoriam;250;;;77;The Storm Peaks;;
13011;Jormuttar is Soo Fat...;250;;;77;The Storm Peaks;;
13010;Krolmir, Hammer of Storms;350;;;77;The Storm Peaks;;
12915;Mending Fences;22000;;;77;The Storm Peaks;;
12987;Mounting Hodir's Helm;150;;;77;The Storm Peaks;;
13006;Polishing the Helm;455;d;;77;The Storm Peaks;;
13001;Raising Hodir's Spear;250;;;77;The Storm Peaks;;
13421;Remember Everfrost!;350;r;;77;The Storm Peaks;;44724x1
12994;Spy Hunter;350;d;;77;The Storm Peaks;;
13003;Thrusting Hodir's Spear;500;d;;77;The Storm Peaks;;]],
		rewards = { [6] = { 44137, 44189, 44131, 44130, 44132, 44129, 44510, 44190 }, [7] = { 43958, 44080, 44193, 44194, 44195, 44192 }, [8] = { 50335, 50336, 50337, 50338, 43961, 44086, 41720, 42184 } },
	},
	["The Sunreavers"] = {
		quests = [[
13673;A Blade Fit For A Champion;250;d;H;77;Icecrown;;
13762;A Blade Fit For A Champion;250;d;H;77;Icecrown;;
13768;A Blade Fit For A Champion;250;d;H;77;Icecrown;;
13773;A Blade Fit For A Champion;250;d;H;77;Icecrown;;
13778;A Blade Fit For A Champion;250;d;H;77;Icecrown;;
13783;A Blade Fit For A Champion;250;d;H;77;Icecrown;;
13691;A Valiant Of Orgrimmar;10;;H;77;Icecrown;;
13693;A Valiant Of Sen'jin;10;;H;77;Icecrown;;
13696;A Valiant Of Silvermoon;10;;H;77;Icecrown;;
13694;A Valiant Of Thunder Bluff;10;;H;77;Icecrown;;
13695;A Valiant Of Undercity;10;;H;77;Icecrown;;
13765;A Valiant's Field Training;250;d;H;77;Icecrown;;
13771;A Valiant's Field Training;250;d;H;77;Icecrown;;
13776;A Valiant's Field Training;250;d;H;77;Icecrown;;
13781;A Valiant's Field Training;250;d;H;77;Icecrown;;
13786;A Valiant's Field Training;250;d;H;77;Icecrown;;
13674;A Worthy Weapon;250;d;H;77;Icecrown;;
13763;A Worthy Weapon;250;d;H;77;Icecrown;;
13769;A Worthy Weapon;250;d;H;77;Icecrown;;
13774;A Worthy Weapon;250;d;H;77;Icecrown;;
13779;A Worthy Weapon;250;d;H;77;Icecrown;;
13784;A Worthy Weapon;250;d;H;77;Icecrown;;
13811;Among the Champions;250;d;H;77;Icecrown;;
13814;Among the Champions;250;d;H;77;Icecrown;;
13856;At The Enemy's Gates;250;d;H;77;Icecrown;;
13857;At The Enemy's Gates;250;d;H;77;Icecrown;;
13858;At The Enemy's Gates;250;d;H;77;Icecrown;;
13859;At The Enemy's Gates;250;d;H;77;Icecrown;;
13860;At The Enemy's Gates;250;d;H;77;Icecrown;;
13862;Battle Before The Citadel;250;d;H;77;Icecrown;;
13863;Battle Before The Citadel;250;d;H;77;Icecrown;;
13677;Learning The Reins;250;d;H;77;Icecrown;;
13829;Mastery Of Melee;75;;H;77;Icecrown;;
13839;Mastery Of The Charge;75;;H;77;Icecrown;;
13838;Mastery Of The Shield-Breaker;75;;H;77;Icecrown;;
13810;Taking Battle To The Enemy;250;d;H;77;Icecrown;;
13813;Taking Battle To The Enemy;250;d;H;77;Icecrown;;
13668;The Argent Tournament;10;;H;77;Icecrown;;
13680;The Aspirant's Challenge;250;;H;77;Icecrown;;
13675;The Edge Of Winter;250;d;H;77;Icecrown;;
13764;The Edge Of Winter;250;d;H;77;Icecrown;;
13770;The Edge Of Winter;250;d;H;77;Icecrown;;
13775;The Edge Of Winter;250;d;H;77;Icecrown;;
13780;The Edge Of Winter;250;d;H;77;Icecrown;;
13785;The Edge Of Winter;250;d;H;77;Icecrown;;
13767;The Grand Melee;250;d;H;77;Icecrown;;
13772;The Grand Melee;250;d;H;77;Icecrown;;
13777;The Grand Melee;250;d;H;77;Icecrown;;
13782;The Grand Melee;250;d;H;77;Icecrown;;
13787;The Grand Melee;250;d;H;77;Icecrown;;
13726;The Valiant's Challenge;250;;H;77;Icecrown;;
13727;The Valiant's Challenge;250;;H;77;Icecrown;;
13728;The Valiant's Challenge;250;;H;77;Icecrown;;
13729;The Valiant's Challenge;250;;H;77;Icecrown;;
13731;The Valiant's Challenge;250;;H;77;Icecrown;;
13697;The Valiant's Charge;250;;H;77;Icecrown;;
13719;The Valiant's Charge;250;;H;77;Icecrown;;
13720;The Valiant's Charge;250;;H;77;Icecrown;;
13721;The Valiant's Charge;250;;H;77;Icecrown;;
13722;The Valiant's Charge;250;;H;77;Icecrown;;
13809;Threat From Above;250;d;H;77;Icecrown;;
13812;Threat From Above;250;d;H;77;Icecrown;;
13676;Training In The Field;250;d;H;77;Icecrown;;
13678;Up To The Challenge;10;;H;77;Icecrown;;
24564;The Purification of Quel'Delar;500;;H;80;Sunwell Plateau;;
24594;The Purification of Quel'Delar;500;;H;80;Sunwell Plateau;;
24596;The Purification of Quel'Delar;500;;H;80;Sunwell Plateau;;
24598;The Purification of Quel'Delar;500;;H;80;Sunwell Plateau;;]],
		rewards = { [8] = { 46814, 46816, 46821, 46818 } },
	},
	["The Taunka"] = {
		quests = [[
11641;A Courageous Strike;250;;H;68;Borean Tundra;;
11675;A Proper Death;250;;H;68;Borean Tundra;;
11633;Blending In;250;;H;68;Borean Tundra;;
11898;Breaking Through;350;;H;68;Borean Tundra;;
11906;Cleaning Up the Pools;250;;H;68;Borean Tundra;;
11909;Defeat the Gearmaster;350;;H;68;Borean Tundra;;
11683;Fallen Necropolis;250;;H;68;Borean Tundra;;
11678;Find Bristlehorn;250;;H;68;Borean Tundra;;
11895;Master the Storm;250;;H;68;Borean Tundra;;
11647;Neutralizing the Cauldrons;250;;H;68;Borean Tundra;;
11591;Report to Steeljaw's Caravan;10;;H;68;Borean Tundra;;
11689;Return with the Bad News;350;;H;68;Borean Tundra;;
11888;Ride to Taunka'le Village;10;;H;68;Borean Tundra;;
11674;Sage Highmesa is Missing;10;;H;68;Borean Tundra;;
11684;Scouting the Sinkholes;250;;H;68;Borean Tundra;;
11659;Shatter the Orbs!;250;;H;68;Borean Tundra;;
11628;Shrouds of the Scourge;250;;H;68;Borean Tundra;;
11899;Souls of the Decursed;250;;H;68;Borean Tundra;;
11677;Stop the Plague;250;;H;68;Borean Tundra;;
11630;The Bad Earth;250;;H;68;Borean Tundra;;
11706;The Collapse;350;;H;68;Borean Tundra;;
11687;The Doctor and the Lich-Lord;250;;H;68;Borean Tundra;;
11685;The Heart of the Elements;250;;H;68;Borean Tundra;;
11695;The Horn of Elemental Fury;250;;H;68;Borean Tundra;;
11893;The Power of the Elements;250;;H;68;Borean Tundra;;
11654;The Spire of Blood;150;;H;68;Borean Tundra;;
11907;The Sub-Chieftains;350;;H;68;Borean Tundra;;
11592;We Strike!;350;;H;68;Borean Tundra;;
11896;Weakness to Lightning;250;;H;68;Borean Tundra;;
11890;What Are They Up To?;250;;H;68;Borean Tundra;;
11640;Words of Power;250;;H;68;Borean Tundra;;
11930;Across Transborea;250;;H;71;Borean Tundra;;
11929;The Fall of Taunka'le Village;10;;H;71;Borean Tundra;;
11977;A Tauren Among Taunka;10;;H;71;Dragonblight;;
11983;Blood Oath of the Horde;150;;H;71;Dragonblight;;
12064;Chains of the Anub'ar;250;;H;71;Dragonblight;;
11978;Into the Fold;250;;H;71;Dragonblight;;
12069;Return of the High Chief;500;;H;71;Dragonblight;;
12063;Strength of Icemist;150;;H;71;Dragonblight;;
11979;The Taunka and the Tauren;10;;H;71;Dragonblight;;
12198;... Or Maybe We Don't;250;;H;73;Grizzly Hills;;
12165;An Intriguing Plan;250;;H;73;Grizzly Hills;;
12199;Bringing Down the Iron Thane;350;;H;73;Grizzly Hills;;
12054;Deciphering the Journal;250;;H;73;Grizzly Hills;;
12196;From the Ground Up;250;;H;73;Grizzly Hills;;
12451;Onward to Camp Oneqwah;25;;H;73;Grizzly Hills;;
12026;The Damaged Journal;250;;H;73;Grizzly Hills;;
12415;The Horse Hollerer;250;;H;73;Grizzly Hills;;
12058;The Runic Prophecies;250;;H;73;Grizzly Hills;;
12195;The Unexpected 'Guest';250;;H;73;Grizzly Hills;;
12197;We Have the Power;250;;H;73;Grizzly Hills;;
11411;Camp Winterhoof;10;;H;68;Howling Fjord;;
11263;Dealing With Gjalerbron;250;;H;68;Howling Fjord;;
11266;Gjalerbron Attack Plans;250;;H;68;Howling Fjord;;
12566;Help for Camp Winterhoof;10;;H;68;Howling Fjord;;
11264;Necro Overlord Mezhen;350;;H;68;Howling Fjord;;
11265;Of Keys and Cages;250;;H;68;Howling Fjord;;
11256;Skorn Must Fall!;10;;H;68;Howling Fjord;;
11433;Sleeping Giants;250;;H;68;Howling Fjord;;
11260;Stop the Ascension!;350;;H;68;Howling Fjord;;
11267;The Frost Wyrm and its Master;350;;H;68;Howling Fjord;;
11453;The Slumbering King;350;;H;68;Howling Fjord;;
11268;The Walking Dead;250;;H;68;Howling Fjord;;
11324;Alpha Worg;350;;H;69;Howling Fjord;;
11367;Demolishing Megalith;350;;H;69;Howling Fjord;;
11287;Find Sage Mistwalker;10;;H;69;Howling Fjord;;
11271;Hasty Preparations;250;;H;69;Howling Fjord;;
11365;March of the Giants;250;;H;69;Howling Fjord;;
11351;Mastering the Runes;250;;H;69;Howling Fjord;;
11311;Suppressing the Elements;250;;H;69;Howling Fjord;;
11286;The Artifacts of Steel Gate;250;;H;69;Howling Fjord;;
11350;The Book of Runes;250;;H;69;Howling Fjord;;
11317;The Cleansing;250;;H;69;Howling Fjord;;
11366;The Lodestone;250;;H;69;Howling Fjord;;
11352;The Rune of Command;250;;H;69;Howling Fjord;;
11296;Rivenwood Captives;250;;H;70;Howling Fjord;;]],
	},
	["The Violet Eye"] = {
		kills = {
			{ "Karazhan", 500, nil, "Prince Malchezaar" },
			{ "Karazhan", 250, nil, "Maiden of Virtue, Midnight, Moroes, Netherspite, Nightbane, Shade of Aran, Terestian Illhoof, The Curator" },
			{ "Karazhan", 30, nil, "Ethereal Spellfilcher" },
			{ "Karazhan", 15, nil, "Arcane Anomaly, Arcane Protector, Arcane Watchman, Chaotic Sentience, Coldmist Stalker, Coldmist Widow, Concubine, Dreadbeast and 38 more" },
			{ "Karazhan", 15, 5, "Vampiric Shadowbat" },
			{ "Karazhan", 15, 4, "Wanton Hostess" },
			{ "The Shattered Halls", 15, nil, "Rifleman Brownbeard" },
		},
		quests = [[
9826;Contact from Dalaran;75;;;68;Alterac Mountains;;
9860;The New Directive;3000;;;68;Alterac Mountains;;
9836;The Master's Touch;350;;;68;Caverns of Time;;
9844;A Demonic Presence;250;;;68;Deadwind Pass;;
9824;Arcane Disturbances;250;;;68;Deadwind Pass;;
11216;Archmage Alturus;5;;;68;Deadwind Pass;;
9840;Assessing the Situation;250;;;68;Deadwind Pass;;
9843;Keanna's Log;250;;;68;Deadwind Pass;;
9825;Restless Activity;250;;;68;Deadwind Pass;;
9838;The Violet Eye;75;;;68;Deadwind Pass;;
9680;Digging Up the Past;250;;;70;Deadwind Pass;;
10738;Distinguished Service;350;;;70;Deadwind Pass;;
10739;Distinguished Service;350;;;70;Deadwind Pass;;
10740;Distinguished Service;350;;;70;Deadwind Pass;;
10741;Distinguished Service;350;;;70;Deadwind Pass;;
10733;Down the Violet Path;350;;;70;Deadwind Pass;;
10734;Down the Violet Path;350;;;70;Deadwind Pass;;
10735;Down the Violet Path;350;;;70;Deadwind Pass;;
10736;Down the Violet Path;350;;;70;Deadwind Pass;;
10725;Eminence Among the Violet Eye;350;;;70;Deadwind Pass;;
10726;Eminence Among the Violet Eye;350;;;70;Deadwind Pass;;
10727;Eminence Among the Violet Eye;350;;;70;Deadwind Pass;;
10728;Eminence Among the Violet Eye;350;;;70;Deadwind Pass;;
9638;In Good Hands;10;;;70;Deadwind Pass;;
9637;Kalynna's Request;250;;;70;Deadwind Pass;;
9639;Kamsis;10;;;70;Deadwind Pass;;
9630;Medivh's Journal;250;;;70;Deadwind Pass;;
9644;Nightbane;3000;;;70;Deadwind Pass;;
10731;Path of the Violet Assassin;250;;;70;Deadwind Pass;;
10729;Path of the Violet Mage;250;;;70;Deadwind Pass;;
10732;Path of the Violet Protector;250;;;70;Deadwind Pass;;
10730;Path of the Violet Restorer;250;;;70;Deadwind Pass;;
9645;The Master's Terrace;250;;;70;Deadwind Pass;;
9640;The Shade of Aran;250;;;70;Deadwind Pass;;
9631;A Colleague's Aid;75;;;70;Netherstorm;;
9831;Entry Into Karazhan;250;;;68;Shadow Labyrinth;;
9829;Khadgar;75;;;68;Shattrath City;;
9837;Return to Khadgar;500;;;68;Shattrath City;;
9832;The Second and Third Fragments;350;;;68;Shattrath City;;]],
		rewards = { [6] = { 31401, 31393, 31395, 29187, 33209 }, [7] = { 34581, 34582, 33205, 31394 }, [8] = { 33124, 33165 } },
	},
	["The Wyrmrest Accord"] = {
		quests = [[
11918;Basic Training;250;;;69;Borean Tundra;;
11931;Cracking the Code;250;;;69;Borean Tundra;;
11919;Drake Hunt;250;;;69;Borean Tundra;;
11940;Drake Hunt;250;d;;69;Borean Tundra;;
11936;Hatching a Plan;250;;;69;Borean Tundra;;
11941;Puzzling...;250;;;69;Borean Tundra;;
11969;Springing the Trap;250;;;69;Borean Tundra;;
11943;The Cell;250;;;69;Borean Tundra;;
13413;Aces High!;350;;;80;Borean Tundra;;
13414;Aces High!;250;d;;80;Borean Tundra;;
13412;Corastrasza;25;;;80;Borean Tundra;;
12495;Audience With The Dragon Queen;10;;A;71;Dragonblight;;
12496;Audience With The Dragon Queen;10;;H;71;Dragonblight;;
12372;Defending Wyrmrest Temple;250;d;;71;Dragonblight;;
12119;Gaining an Audience;25;;A;71;Dragonblight;;
12122;Gaining an Audience;25;;H;71;Dragonblight;;
12416;Heated Battle;250;;A;71;Dragonblight;;
12448;Heated Battle;250;;H;71;Dragonblight;;
12123;Informing the Queen;10;;A;71;Dragonblight;;
12124;Informing the Queen;10;;H;71;Dragonblight;;
12498;On Ruby Wings;350;;;71;Dragonblight;;
12435;Report to Lord Afrasastrasz;10;;;71;Dragonblight;;
12460;Report to the Ruby Dragonshrine;10;;A;71;Dragonblight;;
12461;Report to the Ruby Dragonshrine;10;;H;71;Dragonblight;;
12417;Return to the Earth;250;;A;71;Dragonblight;;
12449;Return to the Earth;250;;H;71;Dragonblight;;
12419;The Fate of the Ruby Dragonshrine;350;;;71;Dragonblight;;
12768;The Steward of Wyrmrest Temple;10;;A;71;Dragonblight;;
12769;The Steward of Wyrmrest Temple;10;;H;71;Dragonblight;;
12418;Through Fields of Flame;250;;A;71;Dragonblight;;
12450;Through Fields of Flame;250;;H;71;Dragonblight;;
12264;Culling the Damned;250;;;72;Dragonblight;;
12454;Cycle of Life;250;;;72;Dragonblight;;
12265;Defiling the Defilers;250;;;72;Dragonblight;;
12146;Disturbing Implications;250;;A;72;Dragonblight;;
12147;Disturbing Implications;250;;H;72;Dragonblight;;
12149;Mighty Magnataur;250;;;72;Dragonblight;;
12470;Mystery of the Infinite;350;;;72;Dragonblight;;
12267;Neltharion's Flame;350;;;72;Dragonblight;;
12262;No One to Save You;250;;;72;Dragonblight;;
12261;No Place to Run;250;;;72;Dragonblight;;
12148;One of a Kind;250;;;72;Dragonblight;;
12150;Reclusive Runemaster;350;;;72;Dragonblight;;
12458;Seeds of the Lashers;250;;;72;Dragonblight;;
12266;Tales of Destruction;10;;;72;Dragonblight;;
12459;That Which Creates Can Also Destroy;500;;;72;Dragonblight;;
12263;The Best of Intentions;250;;;72;Dragonblight;;
12447;The Obsidian Dragonshrine;10;;;72;Dragonblight;;
12456;The Plume of Alystros;350;;;72;Dragonblight;;
12151;Wanton Warlord;350;;;72;Dragonblight;;
13343;Mystery of the Infinite, Redux;350;;;80;Dragonblight;;
13375;The Heroic Key to the Focusing Iris;500;;;80;Dragonblight;;
13372;The Key to the Focusing Iris;500;;;80;Dragonblight;;
13385;Heroic Judgment at the Eye of Eternity;1000;;;80;The Eye of Eternity;;
13384;Judgment at the Eye of Eternity;500;;;80;The Eye of Eternity;;
11973;Prisoner of War;250;;;69;The Nexus;;
13126;A Unified Front;350;;;77;The Oculus;;
13124;The Struggle Persists;350;;;77;The Oculus;;]],
		rewards = { [5] = { 43156 }, [6] = { 44140, 44197, 44188, 44187, 44196 }, [7] = { 50370, 44200, 44198, 44199, 44201, 42185 }, [8] = { 44203, 44204, 44205, 43955, 44202, 41722 } },
	},
	["Thorium Brotherhood"] = {
		quests = [[
7604;A Binding Contract;1000;r;;60;Blackrock Depths;;18628x1,17203x1
6646;Favor Amongst the Brotherhood, Blood of the Mountain;500;r;;60;Molten Core;;11382x1
6645;Favor Amongst the Brotherhood, Core Leather;350;r;;60;Molten Core;;17012x2
6642;Favor Amongst the Brotherhood, Dark Iron Ore;75;r;;60;Molten Core;;11370x10
6643;Favor Amongst the Brotherhood, Fiery Core;500;r;;60;Molten Core;;17010x1
6644;Favor Amongst the Brotherhood, Lava Core;500;r;;60;Molten Core;;17011x1
7702;Kill 'Em With Sleep Deprivation;250;;;30;Searing Gorge;;
7723;Curse These Fat Fingers;250;;;45;Searing Gorge;;
7724;Fiery Menace!;250;;;45;Searing Gorge;;
13662;Gaining Acceptance;25;r;;45;Searing Gorge;;18945x4
7737;Gaining Even More Acceptance;625;r;;45;Searing Gorge;;18945x100
7727;Incendosaurs? Whateverosaur is More Like It;250;;;45;Searing Gorge;;
7729;JOB OPPORTUNITY: Culling the Competition;250;;;45;Searing Gorge;;
7704;Look at the Size of It!;250;;;45;Searing Gorge;;
8242;Restoring Fiery Flux Supplies via Heavy Leather;25;r;;45;Searing Gorge;;18944x2,4234x10,3857x1
8241;Restoring Fiery Flux Supplies via Iron;25;r;;45;Searing Gorge;;18944x2,3575x4,3857x1
7736;Restoring Fiery Flux Supplies via Kingsblood;25;r;;45;Searing Gorge;;18944x2,3356x4,3857x1
7728;STOLEN: Smithing Tuyere and Lookout's Spyglass;250;;;45;Searing Gorge;;
7701;WANTED: Overseer Maltorius;250;;;45;Searing Gorge;;
7722;What the Flux?;250;;;45;Searing Gorge;;
7652;A Blue Light Bargain;250;;;50;Tanaris;;
7653;Imperial Plate Belt;250;;;50;Tanaris;;
7654;Imperial Plate Boots;350;;;50;Tanaris;;
7655;Imperial Plate Bracer;250;;;50;Tanaris;;
7656;Imperial Plate Chest;500;;;50;Tanaris;;
7657;Imperial Plate Helm;500;;;50;Tanaris;;
7658;Imperial Plate Leggings;500;;;50;Tanaris;;
7659;Imperial Plate Shoulders;250;;;50;Tanaris;;]],
		rewards = { [5] = { 20761 } },
	},
	["Thrallmar"] = {
		kills = {
			{ "Hellfire Ramparts (Heroic)", 250, nil, "Omor the Unscarred, Vazruden the Herald, Watchkeeper Gargolmar" },
			{ "The Blood Furnace (Heroic)", 250, nil, "Broggok, Keli'dan the Breaker, The Maker" },
			{ "The Shattered Halls", 250, nil, "Blood Guard Porung" },
			{ "The Shattered Halls (Heroic)", 250, nil, "Grand Warlock Nethekurse, Shattered Hand Blood Guard, Warbringer O'mrogg, Warchief Kargath Bladefist" },
			{ "The Shattered Halls", 120, nil, "Grand Warlock Nethekurse, Warbringer O'mrogg, Warchief Kargath Bladefist" },
			{ "Hellfire Ramparts", 50, 4, "Omor the Unscarred, Watchkeeper Gargolmar" },
			{ "The Blood Furnace", 50, 4, "Broggok, Keli'dan the Breaker, The Maker" },
			{ "The Shattered Halls", 50, nil, "Shattered Hand Executioner" },
			{ "The Shattered Halls (Heroic)", 30, nil, "Shattered Hand Centurion" },
			{ "Hellfire Peninsula", 25, 3, "Shattered Hand Acolyte, Shattered Hand Captain, Shattered Hand Grunt, Shattered Hand Guard, Shattered Hand Mage, Shattered Hand Warlock" },
			{ "Hellfire Ramparts", 25, 4, "Vazruden the Herald" },
			{ "The Shattered Halls", 24, nil, "Shattered Hand Blood Guard, Shattered Hand Centurion" },
			{ "Hellfire Ramparts (Heroic)", 15, nil, "Bleeding Hollow Archer, Bleeding Hollow Darkcaster, Bleeding Hollow Scryer, Bonechewer Beastmaster, Bonechewer Destroyer, Bonechewer Hungerer, Bonechewer Ravener, Bonechewer Ripper and 1 more" },
			{ "The Blood Furnace (Heroic)", 15, nil, "Felguard Brute, Laughing Skull Enforcer, Laughing Skull Legionnaire, Laughing Skull Rogue, Laughing Skull Warden, Nascent Fel Orc, Shadowmoon Adept, Shadowmoon Channeler and 3 more" },
			{ "The Shattered Halls (Heroic)", 15, nil, "Shadowmoon Acolyte, Shadowmoon Darkcaster, Shattered Hand Archer, Shattered Hand Brawler, Shattered Hand Champion, Shattered Hand Gladiator, Shattered Hand Heathen, Shattered Hand Houndmaster and 5 more" },
			{ "The Shattered Halls", 12, nil, "Shadowmoon Acolyte, Shadowmoon Darkcaster, Shattered Hand Archer, Shattered Hand Brawler, Shattered Hand Champion, Shattered Hand Gladiator, Shattered Hand Heathen, Shattered Hand Houndmaster and 5 more" },
			{ "Hellfire Ramparts (Heroic)", 7, nil, "Shattered Hand Warhound" },
			{ "Hellfire Peninsula", 5, 3, "Bleeding Hollow Necrolyte, Shattered Hand Berserker" },
			{ "Hellfire Ramparts", 5, 4, "Bleeding Hollow Archer, Bleeding Hollow Darkcaster, Bleeding Hollow Scryer, Bonechewer Beastmaster, Bonechewer Destroyer, Bonechewer Hungerer, Bonechewer Ravener, Bonechewer Ripper and 1 more" },
			{ "The Blood Furnace", 5, 4, "Felguard Brute, Laughing Skull Enforcer, Laughing Skull Legionnaire, Laughing Skull Rogue, Laughing Skull Warden, Nascent Fel Orc, Shadowmoon Adept, Shadowmoon Channeler and 3 more" },
			{ "The Blood Furnace", 5, 5, "Orc Captive" },
			{ "The Shattered Halls", 5, nil, "Captain Alina, Private Jacint, Randy Whizzlesprocket" },
			{ "Hellfire Ramparts", 3, 4, "Shattered Hand Warhound" },
			{ "The Blood Furnace (Heroic)", 3, nil, "Hellfire Imp" },
			{ "The Shattered Halls (Heroic)", 3, nil, "Shattered Hand Assassin, Fel Orc Convert, Rabid Warhound, Shattered Hand Zealot" },
			{ "The Shattered Halls", 2, nil, "Shattered Hand Assassin, Fel Orc Convert, Rabid Warhound, Shattered Hand Zealot" },
			{ "The Blood Furnace", 1, 5, "Felguard Annihilator" },
			{ "The Blood Furnace", 1, 4, "Hellfire Imp" },
		},
		quests = [[
9608;Heart of Rage;350;;H;59;Hellfire Citadel;;
9590;The Blood is Life;350;;H;59;Hellfire Citadel;;
9572;Weaken the Ramparts;350;;H;59;Hellfire Citadel;;
9496;Pride of the Fel Horde;250;;H;66;Hellfire Citadel;;
9495;The Will of the Warchief;500;;H;67;Hellfire Citadel;;
11363;Wanted: Bladefist's Seal;350;d;;70;Hellfire Citadel;;
11362;Wanted: Keli'dan's Feathered Stave;350;d;;70;Hellfire Citadel;;
11354;Wanted: Nazan's Riding Crop;350;d;;70;Hellfire Citadel;;
11364;Wanted: Shattered Hand Centurions;250;d;;70;Hellfire Citadel;;
10110;Hellfire Fortifications;150;d;H;55;Hellfire Peninsula;;
13409;Hellfire Fortifications;150;;H;55;Hellfire Peninsula;;
13411;Hellfire Fortifications;150;;H;55;Hellfire Peninsula;;
10864;A Burden of Souls;250;;H;58;Hellfire Peninsula;;
10835;Apothecary Antonivich;25;;H;58;Hellfire Peninsula;;
10449;Apothecary Zelana;25;;H;58;Hellfire Peninsula;;
10120;Arrival in Outland;250;;H;58;Hellfire Peninsula;;
10250;Bloody Vengeance;250;;H;58;Hellfire Peninsula;;
10538;Boiling Blood;250;;H;58;Hellfire Peninsula;;
10450;Bonechewer Blood;250;;H;58;Hellfire Peninsula;;
10087;Burn It Up... For the Horde!;250;;H;58;Hellfire Peninsula;;
10391;Cannons of Rage;250;;H;58;Hellfire Peninsula;;
10136;Cruel's Intentions;500;;H;58;Hellfire Peninsula;;
10229;Decipher the Tome;10;;H;58;Hellfire Peninsula;;
10208;Disrupt Their Reinforcements;250;;H;58;Hellfire Peninsula;;
10392;Doorway to the Abyss;250;;H;58;Hellfire Peninsula;;
10121;Eradicate the Burning Legion;250;;H;58;Hellfire Peninsula;;
10123;Felspark Ravine;250;;H;58;Hellfire Peninsula;;
10390;Forge Camp: Mageddon;250;;H;58;Hellfire Peninsula;;
10124;Forward Base: Reaver's Fall;10;;H;58;Hellfire Peninsula;;
10295;From the Abyss;250;;H;58;Hellfire Peninsula;;
10834;Grillok "Darkeye";350;;H;58;Hellfire Peninsula;;
10258;Honor the Fallen;250;;H;58;Hellfire Peninsula;;
10086;I Work... For the Horde!;250;;H;58;Hellfire Peninsula;;
10289;Journey to Thrallmar;250;;H;58;Hellfire Peninsula;;
10220;Make Them Listen;250;;H;58;Hellfire Peninsula;;
10129;Mission: Gateways Murketh and Shaadraz;350;;H;58;Hellfire Peninsula;;
10162;Mission: The Abyssal Shelf;250;;H;58;Hellfire Peninsula;;
9345;Preparing the Salve;250;;H;58;Hellfire Peninsula;;
10875;Report to Nazgrel;25;;H;58;Hellfire Peninsula;;
10388;Return to Thrallmar;75;;H;58;Hellfire Peninsula;;
10242;Spinebreaker Post;25;;H;58;Hellfire Peninsula;;
10389;The Agony and the Darkness;250;;H;58;Hellfire Peninsula;;
10230;The Battle Horn;250;;H;58;Hellfire Peninsula;;
10838;The Demoniac Scryer;350;;H;58;Hellfire Peninsula;;
10813;The Eyes of Grillok;75;;H;58;Hellfire Peninsula;;
10876;The Foot of the Citadel;1000;;H;58;Hellfire Peninsula;;
10278;The Warp Rifts;250;;H;58;Hellfire Peninsula;;
9407;Through the Dark Portal;250;;H;58;Hellfire Peninsula;;
10393;Vile Plans;250;;H;58;Hellfire Peninsula;;
10294;Void Ridge;250;;H;58;Hellfire Peninsula;;
10809;Wanted: Worg Master Kruush;250;;H;58;Hellfire Peninsula;;
10792;Zeth'Gor Must Burn!;250;;H;58;Hellfire Peninsula;;
9588;Dark Tidings;250;;H;59;Hellfire Peninsula;;
9401;A Strange Weapon;250;;H;60;Hellfire Peninsula;;
9400;The Assassin;250;;H;60;Hellfire Peninsula;;
9406;The Mag'har;250;;H;60;Hellfire Peninsula;;
9405;The Warchief's Mandate;75;;H;60;Hellfire Peninsula;;
10755;Entry Into the Citadel;250;;H;68;Hellfire Peninsula;;
10756;Grand Master Rohok;25;;H;68;Hellfire Peninsula;;
10758;Hotter than Hell;350;;H;68;Hellfire Peninsula;;
10757;Rohok's Request;250;;H;68;Hellfire Peninsula;;
11003;The Fall of Magtheridon;1000;;H;70;Hellfire Peninsula;;]],
		rewards = { [5] = { 25738, 31359, 24009, 24000, 24006 }, [6] = { 35406, 35413, 35360, 35332, 35343, 25824, 25823, 35364, 35337, 35366, 25739, 25740, 35339, 35409, 35383, 35386, 35392, 35377, 35371, 29197, 30637, 31361, 24001, 29232 }, [7] = { 29168, 29167, 31358, 32882, 29190, 24003, 34201 }, [8] = { 29152, 29155, 29165, 33151, 31362, 24002, 24004 } },
	},
	["Thunder Bluff"] = {
		quests = [[
6482;Freedom to Ruul;350;;H;19;Ashenvale;;
24;Shadumbra's Head;250;;H;20;Ashenvale;;
2;Sharptalon's Claw;250;;H;20;Ashenvale;;
247;The Hunt Completed;350;;H;20;Ashenvale;;
23;Ursangous's Paw;250;;H;20;Ashenvale;;
2280;The Platinum Discs;350;;H;40;Badlands;;
6561;Blackfathom Villainy;500;;H;18;Blackfathom Deeps;;
3907;Disharmony of Fire;500;;H;48;Blackrock Depths;;
3906;Disharmony of Flame;250;;H;48;Blackrock Mountain;;
4974;For The Horde!;500;;H;55;Blackrock Spire;;
5386;Catch of the Day;150;;H;32;Desolace;;
5381;Hand of Iruxos;250;;H;32;Desolace;;
5581;Portals of the Legion;350;;H;32;Desolace;;
14041;Cranberry Chutney;75;;H;1;Durotar;Pilgrim's Bounty;
1205;Deadmire;250;;H;35;Dustwallow Marsh;;
2863;Alpha Strike;150;;H;39;Feralas;;
2903;The Battle Plans;250;;H;39;Feralas;;
2862;War on the Woodpaw;150;;H;39;Feralas;;
2902;Woodpaw Investigation;75;;H;39;Feralas;;
7734;Improved Quality;250;;H;40;Feralas;;
7738;Perfect Yeti Hide;250;r;H;40;Feralas;;18972x1
2822;The Mark of Quality;250;;H;40;Feralas;;
3062;Dark Heart;350;;H;45;Feralas;;
3063;Vengeance on the Northspring;150;;H;45;Feralas;;
4120;The Strength of Corruption;250;;H;47;Feralas;;
13773;A Blade Fit For A Champion;250;d;H;77;Icecrown;;
13694;A Valiant Of Thunder Bluff;10;;H;77;Icecrown;;
13776;A Valiant's Field Training;250;d;H;77;Icecrown;;
13774;A Worthy Weapon;250;d;H;77;Icecrown;;
13858;At The Enemy's Gates;250;d;H;77;Icecrown;;
13775;The Edge Of Winter;250;d;H;77;Icecrown;;
13777;The Grand Melee;250;d;H;77;Icecrown;;
13728;The Valiant's Challenge;250;;H;77;Icecrown;;
13720;The Valiant's Charge;250;;H;77;Icecrown;;
13709;Valiant Of Thunder Bluff;10;;H;77;Icecrown;;
752;A Humble Task;75;;;1;Mulgore;;
753;A Humble Task;250;;;1;Mulgore;;
1656;A Task Unfinished;25;;;1;Mulgore;;
24857;Attack on Camp Narache;250;;H;1;Mulgore;;
3092;Etched Note;75;;H;1;Mulgore;;
757;Rite of Strength;350;;;1;Mulgore;;
755;Rites of the Earthmother;250;;;1;Mulgore;;
763;Rites of the Earthmother;150;;;1;Mulgore;;
3093;Rune-Inscribed Note;75;;H;1;Mulgore;;
745;Sharing the Land;250;;;1;Mulgore;;
3091;Simple Note;75;;H;1;Mulgore;;
780;The Battleboars;350;;;1;Mulgore;;
747;The Hunt Begins;250;;H;1;Mulgore;;
750;The Hunt Continues;250;;;1;Mulgore;;
3094;Verdant Note;75;;H;1;Mulgore;;
3376;Break Sharptusk!;500;;;3;Mulgore;;
775;Journey into Thunder Bluff;75;;;3;Mulgore;;
767;Rite of Vision;25;;;3;Mulgore;;
771;Rite of Vision;250;;;3;Mulgore;;
772;Rite of Vision;150;;;3;Mulgore;;
773;Rite of Wisdom;250;;;3;Mulgore;;
776;Rites of the Earthmother;350;;H;3;Mulgore;;
748;Poison Water;250;;;4;Mulgore;;
761;Swoop Hunting;350;;;4;Mulgore;;
758;Thunderhorn Cleansing;250;;H;4;Mulgore;;
756;Thunderhorn Totem;250;;;4;Mulgore;;
760;Wildmane Cleansing;350;;H;4;Mulgore;;
759;Wildmane Totem;250;;;4;Mulgore;;
754;Winterhoof Cleansing;250;;H;4;Mulgore;;
743;Dangers of the Windfury;250;;;5;Mulgore;;
11129;Kyle's Gone Missing!;250;;H;5;Mulgore;;
766;Mazzranache;250;;;5;Mulgore;;
765;Supervisor Fizsprocket;250;;;5;Mulgore;;
749;The Ravaged Caravan;150;;;5;Mulgore;;
751;The Ravaged Caravan;150;;;5;Mulgore;;
764;The Venture Co.;150;;;5;Mulgore;;
746;Dwarven Digging;250;;;6;Mulgore;;
770;The Demon Scarred Cloak;250;;;6;Mulgore;;
833;A Sacred Burial;150;;;7;Mulgore;;
854;Journey to the Crossroads;25;;H;9;Mulgore;;
861;The Hunter's Way;250;;H;10;Mulgore;;
8818;One Commendation Signet;5;r;H;1;Orgrimmar;;21438x1
8842;One Commendation Signet;5;r;H;1;Orgrimmar;;21438x1
8825;Ten Commendation Signets;150;r;H;1;Orgrimmar;;21438x10
7061;The Feast of Winter Veil;500;;H;10;Orgrimmar;Winter Veil;
235;The Ashenvale Hunt;10;;H;20;Orgrimmar;;
936;Assisting Arch Druid Runetotem;10;;H;47;Orgrimmar;;
1018;The New Frontier;10;;H;54;Orgrimmar;;
7783;The Lord of Blackrock;500;;H;60;Orgrimmar;;
7784;The Lord of Blackrock;500;;H;60;Orgrimmar;;
5724;Returning the Lost Satchel;500;;H;9;Ragefire Chasm;;
5723;Testing an Enemy's Strength;500;;H;9;Ragefire Chasm;;
1049;Compendium of the Fallen;500;;H;28;Scarlet Monastery;;
6284;Arachnophobia;250;;H;12;Stonetalon Mountains;;
6548;Avenge My Village;250;;H;12;Stonetalon Mountains;;
6401;Kaya's Alive;150;;H;12;Stonetalon Mountains;;
6421;Boulderslide Ravine;250;;H;14;Stonetalon Mountains;;
6481;Earthen Arise;250;;H;14;Stonetalon Mountains;;
6301;Cycle of Rebirth;150;;H;17;Stonetalon Mountains;;
6381;New Life;250;;H;17;Stonetalon Mountains;;
6283;Bloodfury Bloodline;250;;H;18;Stonetalon Mountains;;
6282;Harpies Threaten;250;;H;18;Stonetalon Mountains;;
5881;Calling in the Reserves;75;;H;23;Stonetalon Mountains;;
2750;A Bad Egg;10;r;;42;Tanaris;;8646x1
2747;An Extraordinary Egg;10;r;;42;Tanaris;;8643x1
2749;An Ordinary Egg;10;r;;42;Tanaris;;8645x1
2741;The Super Egg-O-Matic;250;;;42;Tanaris;;
874;Mahren Skyseer;25;;H;9;The Barrens;;
6361;A Bundle of Hides;25;;H;10;The Barrens;;
880;Altered Beings;250;;H;10;The Barrens;;
913;Cry of the Thunderhawk;350;;H;10;The Barrens;;
907;Enraged Thunder Lizards;350;;H;10;The Barrens;;
3369;In Nightmares;250;;H;10;The Barrens;;
873;Isha Awak;350;;H;10;The Barrens;;
882;Ishamuhale;350;;H;10;The Barrens;;
3261;Jorn Skyseer;10;;H;10;The Barrens;;
883;Lakota'mani;150;;H;10;The Barrens;;
3301;Mura Runetotem;250;;H;10;The Barrens;;
884;Owatanka;150;;H;10;The Barrens;;
6364;Return to Jahan;350;;H;10;The Barrens;;
6362;Ride to Thunder Bluff;75;;H;10;The Barrens;;
860;Sergra Darkthorn;10;;H;10;The Barrens;;
6363;Tal the Wind Rider Master;25;;H;10;The Barrens;;
886;The Barrens Oases;10;;H;10;The Barrens;;
870;The Forgotten Pools;150;;H;10;The Barrens;;
897;The Harvester;350;;H;10;The Barrens;;
877;The Stagnant Oasis;250;;H;10;The Barrens;;
885;Washte Pawne;150;;H;10;The Barrens;;
843;Gann's Reclamation;250;;H;17;The Barrens;;
846;Revenge of Gann;250;;H;17;The Barrens;;
849;Revenge of Gann;250;;H;17;The Barrens;;
6382;The Ashenvale Hunt;25;;H;20;The Barrens;;
1102;A Vengeful Fate;500;;H;23;The Barrens;;
5147;Wanted - Arnak Grimtotem;250;;H;20;Thousand Needles;;
4881;Assassination Plot;250;;H;23;Thousand Needles;;
4542;Message to Freewind Post;25;;H;23;Thousand Needles;;
4841;Pacify the Centaur;250;;H;23;Thousand Needles;;
4966;Protect Kanati Greycloud;250;;H;23;Thousand Needles;;
9433;A Dip in the Moonwell;150;;H;24;Thousand Needles;;
4821;Alien Egg;250;;H;24;Thousand Needles;;
5088;Arikara;250;;H;24;Thousand Needles;;
5064;Grimtotem Spying;250;;H;24;Thousand Needles;;
4865;Serpent Wild;75;;H;24;Thousand Needles;;
4904;Free at Last;250;;H;25;Thousand Needles;;
4770;Homeward Bound;250;;H;25;Thousand Needles;;
1150;Test of Endurance;250;;H;25;Thousand Needles;;
1149;Test of Faith;75;;H;25;Thousand Needles;;
1152;Test of Lore;75;;H;25;Thousand Needles;;
1154;Test of Lore;150;;H;25;Thousand Needles;;
1151;Test of Strength;350;;H;25;Thousand Needles;;
4767;Wind Rider;150;;H;25;Thousand Needles;;
5361;Family Tree;150;;H;32;Thousand Needles;;
14060;Easy As Pie;150;d;H;1;Thunder Bluff;;
8843;Ten Commendation Signets;150;r;H;1;Thunder Bluff;;21438x10
768;Gathering Leather;350;;H;4;Thunder Bluff;;
769;Kodo Hide Bag;75;;H;4;Thunder Bluff;;
744;Preparation for Ceremony;250;;H;7;Thunder Bluff;;
7820;A Donation of Wool;350;;H;12;Thunder Bluff;;
1064;Forsaken Aid;25;;H;13;Thunder Bluff;;
1065;Journey to Tarren Mill;250;;;13;Thunder Bluff;;
1131;Steelsnap;250;;H;20;Thunder Bluff;;
742;The Ashenvale Hunt;10;;H;20;Thunder Bluff;;
1195;The Sacred Flame;350;;H;20;Thunder Bluff;;
1196;The Sacred Flame;25;;H;20;Thunder Bluff;;
1197;The Sacred Flame;250;;H;20;Thunder Bluff;;
7821;A Donation of Silk;350;;H;26;Thunder Bluff;;
1136;Frostmaw;500;;H;26;Thunder Bluff;;
7822;A Donation of Mageweave;350;;H;40;Thunder Bluff;;
2440;The Platinum Discs;10;;H;40;Thunder Bluff;;
2968;A Future Task;250;;H;45;Thunder Bluff;;
2965;Portents of Uldum;10;;H;45;Thunder Bluff;;
2967;Return to Thunder Bluff;10;;H;45;Thunder Bluff;;
2966;Seeing What Happens;250;;H;45;Thunder Bluff;;
3762;Assisting Arch Druid Runetotem;10;;H;47;Thunder Bluff;;
3782;Morrowgrain Research;10;;H;47;Thunder Bluff;;
3786;Morrowgrain Research;250;;H;47;Thunder Bluff;;
3804;Morrowgrain to Thunder Bluff;75;r;H;47;Thunder Bluff;;11040x10
3761;Un'Goro Soil;250;;H;47;Thunder Bluff;;
7823;A Donation of Runecloth;350;;H;50;Thunder Bluff;;
7825;Additional Runecloth;75;r;H;50;Thunder Bluff;;14047x20
1000;The New Frontier;10;;H;54;Thunder Bluff;;
3784;Assisting Arch Druid Runetotem;10;;H;47;Undercity;;
1004;The New Frontier;10;;H;54;Undercity;;
1489;Hamuul Runetotem;25;;H;10;Wailing Caverns;;
1490;Nara Wildmane;10;;H;10;Wailing Caverns;;
4987;Glyphed Oaken Branch;250;;H;51;Western Plaguelands;;
4883;Guarding Secrets;250;;H;52;Winterspring;;]],
		rewards = { [8] = { 46755 } },
	},
	["Timbermaw Hold"] = {
		kills = {
			{ "Felwood", 100, nil, "Ragepaw" },
			{ "Winterspring", 100, nil, "Grizzle Snowpaw" },
			{ "Felwood", 60, nil, "Chieftain Bloodmaw, Overlord Ror" },
			{ "Winterspring", 40, nil, "High Chief Winterfall" },
			{ "Felwood", 20, 5, "Deadwood Avenger, Deadwood Den Watcher, Deadwood Gardener, Deadwood Pathfinder, Deadwood Shaman, Deadwood Warrior, Winterfall Runner" },
			{ "Winterspring", 20, 5, "Winterfall Den Watcher, Winterfall Pathfinder, Winterfall Shaman, Winterfall Totemic, Winterfall Ursa" },
		},
		quests = [[
8470;Deadwood Ritual Totem;350;;;45;Felwood;;
8461;Deadwood of the North;350;;;45;Felwood;;
8466;Feathers for Grazle;75;r;;45;Felwood;;21377x5
8467;Feathers for Nafien;75;r;;45;Felwood;;21377x5
8462;Speak to Nafien;25;;;45;Felwood;;
8465;Speak to Salfa;25;;;45;Felwood;;
8481;The Root of All Evil;500;;;45;Felwood;;
6131;Timbermaw Ally;250;r;;45;Felwood;;
8460;Timbermaw Ally;350;;;45;Felwood;;
8464;Winterfall Activity;350;;;45;Felwood;;
8469;Beads for Salfa;75;r;;50;Felwood;;21383x5
6031;Runecloth;250;;;50;Felwood;;
6032;Sacred Cloth;250;;;50;Felwood;;
8471;Winterfall Ritual Totem;350;;;50;Winterspring;;]],
		rewards = { [5] = { 13484, 22392, 20253, 20254 }, [6] = { 19445, 19326, 19215, 19202 }, [7] = { 19218, 19327, 19204 } },
	},
	["Tranquillien"] = {
		quests = [[
9315;Anok'suten;1000;;H;9;Ghostlands;;
9148;Delivery to Tranquillien;250;;H;9;Ghostlands;;
9157;Forgotten Rituals;1000;;H;9;Ghostlands;;
9139;Goldenmist Village;1000;;H;9;Ghostlands;;
9758;Return to Arcanist Vandril;250;;H;9;Ghostlands;;
9150;Salvaging the Past;1000;;H;9;Ghostlands;;
9138;Suncrown Village;1000;;H;9;Ghostlands;;
9147;The Fallen Courier;1000;;H;9;Ghostlands;;
9327;The Forsaken;250;;H;9;Ghostlands;;
9329;The Forsaken;250;;H;9;Ghostlands;;
9152;Tomber's Supplies;1000;;H;9;Ghostlands;;
9174;Vanquishing Aquantion;1000;;H;9;Ghostlands;;
9156;Wanted: Knucklerot and Luzran;3000;;H;9;Ghostlands;;
9140;Windrunner Village;3000;;H;9;Ghostlands;;
9155;Down the Dead Scar;1000;;H;10;Ghostlands;;
9133;Fly to Silvermoon City;250;;H;10;Ghostlands;;
9130;Goods from Silvermoon City;250;;H;10;Ghostlands;;
9135;Return to Quartermaster Lymel;250;;H;10;Ghostlands;;
9134;Skymistress Gloaming;250;;H;10;Ghostlands;;
9149;The Plagued Coast;1000;;H;10;Ghostlands;;
9169;Deactivate An'owyn;1000;;H;11;Ghostlands;;
9166;Deliver the Plans to An'telas;250;;H;11;Ghostlands;;
9163;Into Occupied Territory;1000;;H;11;Ghostlands;;
9160;Investigate An'daroth;1000;;H;11;Ghostlands;;
9192;Trouble at the Underlight Mines;1000;;H;11;Ghostlands;;
9207;Underlight Ore Samples;1000;;H;11;Ghostlands;;
9171;Culinary Crunch;1000;;H;12;Ghostlands;;
9193;Investigate the Amani Catacombs;2000;;H;14;Ghostlands;;
9199;Troll Juju;1000;;H;14;Ghostlands;;
9281;Clearing the Way;1000;;H;15;Ghostlands;;
9217;More Rotting Hearts;500;r;H;15;Ghostlands;;22641x10
9219;More Spinal Dust;500;r;H;15;Ghostlands;;22642x10
9172;Report to Magister Kaendris;250;;H;15;Ghostlands;;
9173;Retaking Windrunner Spire;1000;;H;15;Ghostlands;;
9216;Rotting Hearts;500;;H;15;Ghostlands;;
9218;Spinal Dust;500;;H;15;Ghostlands;;
9175;The Lady's Necklace;1000;;H;15;Ghostlands;;
9167;The Traitor's Destruction;8000;;H;15;Ghostlands;;
9176;The Twin Ziggurats;2000;;H;15;Ghostlands;;
9275;A Little Dash of Seasoning;1000;;H;16;Ghostlands;;
9877;A Restorative Draught;250;;H;17;Ghostlands;;
9164;Captives at Deatholme;3000;;H;17;Ghostlands;;
9170;Dar'Khan's Lieutenants;3000;;H;17;Ghostlands;;
9151;The Sanctum of the Sun;250;;H;17;Ghostlands;;
9220;War on Deatholme;3000;;H;17;Ghostlands;;]],
		rewards = { [5] = { 22991, 22992, 28164, 22993 }, [6] = { 28155, 28158, 28162 }, [7] = { 22986, 22987, 22985 }, [8] = { 22990 } },
	},
	["Undercity"] = {
		quests = [[
2342;Reclaimed Treasures;250;;H;33;Badlands;;
7201;The Last Element;500;;H;48;Blackrock Depths;;
4974;For The Horde!;500;;H;55;Blackrock Spire;;
4768;The Darkstone Tablet;500;;;57;Blackrock Spire;;
4769;Vivian Lagrave and the Darkstone Tablet;10;;;57;Blackrock Spire;;
4061;The Rise of the Machines;500;;H;52;Burning Steppes;;
1480;The Corrupter;75;;H;25;Desolace;;
1481;The Corrupter;250;;H;25;Desolace;;
1482;The Corrupter;250;;H;25;Desolace;;
14044;Undersupplied in the Undercity;75;;H;1;Durotar;Pilgrim's Bounty;
1372;Nothing But The Truth;25;;H;37;Duskwood;;
1383;Nothing But The Truth;350;;H;37;Duskwood;;
1388;Nothing But The Truth;25;;H;37;Duskwood;;
1391;Nothing But The Truth;150;;H;37;Duskwood;;
6133;The Ranger Lord's Behest;250;;;54;Eastern Plaguelands;;
6022;To Kill With Purpose;250;;;54;Eastern Plaguelands;;
6042;Un-Life's Little Annoyances;250;;H;54;Eastern Plaguelands;;
6135;Duskwing, Oh How I Hate Thee...;250;;;56;Eastern Plaguelands;;
6147;Return to Nathanos;75;;H;56;Eastern Plaguelands;;
14349;The Call to Command;10;;;56;Eastern Plaguelands;;
6136;The Corpulent One;250;;H;56;Eastern Plaguelands;;
14350;The Crimson Courier;250;;H;56;Eastern Plaguelands;;
6148;The Scarlet Oracle, Demetria;350;;;56;Eastern Plaguelands;;
4506;Corrupted Sabers;250;;H;49;Felwood;;
4505;Well of Corruption;250;;H;49;Felwood;;
567;Dangerous!;250;;H;17;Hillsbrad Foothills;;
566;WANTED: Baron Vardus;250;;H;17;Hillsbrad Foothills;;
549;WANTED: Syndicate Personnel;250;;H;17;Hillsbrad Foothills;;
527;Battle of Hillsbrad;250;;H;19;Hillsbrad Foothills;;
528;Battle of Hillsbrad;250;;H;19;Hillsbrad Foothills;;
529;Battle of Hillsbrad;250;;H;19;Hillsbrad Foothills;;
532;Battle of Hillsbrad;250;;H;19;Hillsbrad Foothills;;
539;Battle of Hillsbrad;250;;H;19;Hillsbrad Foothills;;
541;Battle of Hillsbrad;250;;H;19;Hillsbrad Foothills;;
14351;Battle of Hillsbrad;250;;H;19;Hillsbrad Foothills;;
496;Elixir of Suffering;25;;H;19;Hillsbrad Foothills;;
499;Elixir of Suffering;250;;H;19;Hillsbrad Foothills;;
494;Time To Strike;75;;H;19;Hillsbrad Foothills;;
546;Souvenirs of Death;350;;H;20;Hillsbrad Foothills;;
501;Elixir of Pain;250;;H;21;Hillsbrad Foothills;;
502;Elixir of Pain;150;;H;21;Hillsbrad Foothills;;
509;Elixir of Agony;250;;H;24;Hillsbrad Foothills;;
513;Elixir of Agony;75;;H;24;Hillsbrad Foothills;;
515;Elixir of Agony;350;;;24;Hillsbrad Foothills;;
517;Elixir of Agony;75;;H;24;Hillsbrad Foothills;;
524;Elixir of Agony;500;;H;24;Hillsbrad Foothills;;
547;Humbert's Sword;350;;H;26;Hillsbrad Foothills;;
7321;Soothing Turtle Bisque;250;;H;28;Hillsbrad Foothills;;
552;Helcular's Revenge;250;;H;29;Hillsbrad Foothills;;
553;Helcular's Revenge;350;;H;29;Hillsbrad Foothills;;
557;Bracers of Binding;250;;H;30;Hillsbrad Foothills;;
545;Dalaran Patrols;150;;H;30;Hillsbrad Foothills;;
544;Prison Break In;350;;H;30;Hillsbrad Foothills;;
556;Stone Tokens;250;;H;30;Hillsbrad Foothills;;
518;The Crown of Will;250;;H;34;Hillsbrad Foothills;;
519;The Crown of Will;250;;H;34;Hillsbrad Foothills;;
520;The Crown of Will;350;;H;34;Hillsbrad Foothills;;
521;The Crown of Will;250;;H;34;Hillsbrad Foothills;;
13778;A Blade Fit For A Champion;250;d;H;77;Icecrown;;
13695;A Valiant Of Undercity;10;;H;77;Icecrown;;
13781;A Valiant's Field Training;250;d;H;77;Icecrown;;
13779;A Worthy Weapon;250;d;H;77;Icecrown;;
13860;At The Enemy's Gates;250;d;H;77;Icecrown;;
13780;The Edge Of Winter;250;d;H;77;Icecrown;;
13782;The Grand Melee;250;d;H;77;Icecrown;;
13729;The Valiant's Challenge;250;;H;77;Icecrown;;
13721;The Valiant's Charge;250;;H;77;Icecrown;;
13710;Valiant Of Undercity;10;;H;77;Icecrown;;
8832;One Commendation Signet;5;r;H;1;Orgrimmar;;21438x1
8826;Ten Commendation Signets;150;r;H;1;Orgrimmar;;21438x10
8833;Ten Commendation Signets;150;r;H;1;Orgrimmar;;21438x10
1434;Befouled by Satyr;250;;H;25;Orgrimmar;;
1435;The Burning of Spirits;250;;H;25;Orgrimmar;;
7783;The Lord of Blackrock;500;;H;60;Orgrimmar;;
7784;The Lord of Blackrock;500;;H;60;Orgrimmar;;
14356;The Power to Destroy...;500;;H;9;Ragefire Chasm;;
3341;Bring the End;500;;H;33;Razorfen Downs;;
1160;Test of Lore;500;;H;25;Scarlet Monastery;;
1051;Vorrel's Revenge;500;;H;25;Scarlet Monastery;;
1113;Hearts of Zeal;500;;H;30;Scarlet Monastery;;
14355;Into The Scarlet Monastery;500;;H;30;Scarlet Monastery;;
1013;The Book of Ur;500;;H;16;Shadowfang Keep;;
1014;Arugal Must Die;500;;H;18;Shadowfang Keep;;
1098;Deathstalkers in Shadowfang;500;;H;18;Shadowfang Keep;;
11449;Fire Training;75;;;1;Silvermoon City;Hallow's End;
447;A Recipe For Death;250;;;9;Silverpine Forest;;
450;A Recipe For Death;250;;;9;Silverpine Forest;;
451;A Recipe For Death;500;;;9;Silverpine Forest;;
99;Arugal's Folly;250;;;9;Silverpine Forest;;
422;Arugal's Folly;250;;;9;Silverpine Forest;;
423;Arugal's Folly;250;;;9;Silverpine Forest;;
424;Arugal's Folly;250;;;9;Silverpine Forest;;
421;Prove Your Worth;250;;;9;Silverpine Forest;;
530;A Husband's Revenge;250;;;10;Silverpine Forest;;
479;Ambermill Investigations;250;;;10;Silverpine Forest;;
442;Assault on Fenris Isle;350;;;10;Silverpine Forest;;
477;Border Crossings;250;;;10;Silverpine Forest;;
481;Dalar's Analysis;10;;;10;Silverpine Forest;;
482;Dalaran's Intentions;10;;;10;Silverpine Forest;;
435;Escorting Erland;250;;;10;Silverpine Forest;;
425;Ivar the Foul;150;;;10;Silverpine Forest;;
428;Lost Deathstalkers;25;;;10;Silverpine Forest;;
478;Maps and Runes;150;;;10;Silverpine Forest;;
6322;Michael Garrett;25;;H;10;Silverpine Forest;;
441;Raleigh and the Undercity;75;;;10;Silverpine Forest;;
448;Report to Hadrec;75;;;10;Silverpine Forest;;
6324;Return to Podrig;350;;H;10;Silverpine Forest;;
430;Return to Quinn;150;;;10;Silverpine Forest;;
6323;Ride to the Undercity;75;;H;10;Silverpine Forest;;
439;Rot Hide Clues;25;;H;10;Silverpine Forest;;
443;Rot Hide Ichor;250;;;10;Silverpine Forest;;
444;Rot Hide Origins;25;;;10;Silverpine Forest;;
3221;Speak with Renferrel;10;;;10;Silverpine Forest;;
6321;Supplying the Sepulcher;25;;H;10;Silverpine Forest;;
437;The Dead Fields;250;;;10;Silverpine Forest;;
449;The Deathstalkers' Report;75;;;10;Silverpine Forest;;
438;The Decrepit Ferry;150;;;10;Silverpine Forest;;
440;The Engraved Ring;75;;;10;Silverpine Forest;;
480;The Weaver;250;;;10;Silverpine Forest;;
446;Thule Ravenclaw;25;;;10;Silverpine Forest;;
429;Wild Hearts;75;;;10;Silverpine Forest;;
452;Pyrewood Ambush;250;;;12;Silverpine Forest;;
460;Resting in Pieces;75;;;12;Silverpine Forest;;
461;The Hidden Niche;75;;;12;Silverpine Forest;;
491;Wand to Bethor;350;;;12;Silverpine Forest;;
516;Beren's Peril;150;;;16;Silverpine Forest;;
493;Journey to Hillsbrad Foothills;150;;;19;Silverpine Forest;;
6163;Ramstein;500;;H;56;Stratholme;;
243;Into the Field;75;;H;38;Tanaris;;
379;Slake That Thirst;150;;H;38;Tanaris;;
654;Tanaris Field Sampling;250;;H;38;Tanaris;;
853;Apothecary Zamah;150;;H;10;The Barrens;;
848;Fungal Spores;250;;H;10;The Barrens;;
1109;Going, Going, Guano!;500;;H;22;The Barrens;;
2937;Summoning Shadra;500;;H;40;The Hinterlands;;
2934;Undamaged Venom Sac;250;;H;40;The Hinterlands;;
2933;Venom Bottles;250;;H;40;The Hinterlands;;
2938;Venom to the Undercity;500;;H;40;The Hinterlands;;
8273;Oran's Gratitude;75;;;42;The Hinterlands;;
2782;Rin'ji's Secret;75;;H;42;The Hinterlands;;
1159;Test of Lore;75;;H;25;Thousand Needles;;
8817;One Commendation Signet;5;r;H;1;Thunder Bluff;;21438x1
1066;Blood of Innocents;250;;H;13;Thunder Bluff;;
1067;Return to Thunder Bluff;150;;H;13;Thunder Bluff;;
1086;The Flying Machine Airport;350;;H;13;Thunder Bluff;;
8;A Rogue's Deal;25;;H;1;Tirisfal Glades;;
590;A Rogue's Deal;75;;H;1;Tirisfal Glades;;
3096;Encrypted Scroll;75;;;1;Tirisfal Glades;;
3098;Glyphic Scroll;75;;;1;Tirisfal Glades;;
3097;Hallowed Scroll;75;;;1;Tirisfal Glades;;
3901;Rattling the Rattlecages;250;;H;1;Tirisfal Glades;;
363;Rude Awakening;75;;H;1;Tirisfal Glades;;
3095;Simple Scroll;75;;;1;Tirisfal Glades;;
3099;Tainted Scroll;75;;;1;Tirisfal Glades;;
364;The Mindless Ones;350;;H;1;Tirisfal Glades;;
380;Night Web's Hollow;250;;H;2;Tirisfal Glades;;
3902;Scavenging Deathknell;350;;H;2;Tirisfal Glades;;
376;The Damned;250;;H;2;Tirisfal Glades;;
382;The Red Messenger;500;;H;2;Tirisfal Glades;;
381;The Scarlet Crusade;250;;H;2;Tirisfal Glades;;
383;Vital Intelligence;150;;H;2;Tirisfal Glades;;
6395;Marla's Last Wish;250;;H;3;Tirisfal Glades;;
361;A Letter Undelivered;150;;H;4;Tirisfal Glades;;
404;A Putrid Task;150;;H;4;Tirisfal Glades;;
365;Fields of Grief;250;;H;4;Tirisfal Glades;;
407;Fields of Grief;25;;H;4;Tirisfal Glades;;
358;Graverobbers;250;;H;4;Tirisfal Glades;;
398;Wanted: Maggot Eye;250;;H;4;Tirisfal Glades;;
370;At War With The Scarlet Crusade;250;;H;5;Tirisfal Glades;;
371;At War With The Scarlet Crusade;250;;H;5;Tirisfal Glades;;
372;At War With The Scarlet Crusade;250;;H;5;Tirisfal Glades;;
427;At War With The Scarlet Crusade;250;;H;5;Tirisfal Glades;;
5482;Doom Weed;250;;H;5;Tirisfal Glades;;
5481;Gordo's Task;75;;H;5;Tirisfal Glades;;
374;Proof of Demise;250;;H;5;Tirisfal Glades;;
409;Proving Allegiance;150;;H;5;Tirisfal Glades;;
366;Return the Book;75;;H;5;Tirisfal Glades;;
405;The Prodigal Lich;25;;H;5;Tirisfal Glades;;
411;The Prodigal Lich Returns;250;;H;5;Tirisfal Glades;;
367;A New Plague;250;;H;6;Tirisfal Glades;;
368;A New Plague;250;;H;6;Tirisfal Glades;;
369;A New Plague;25;;H;6;Tirisfal Glades;;
492;A New Plague;250;;H;6;Tirisfal Glades;;
359;Forsaken Duties;25;;H;6;Tirisfal Glades;;
356;Rear Guard Patrol;150;;H;6;Tirisfal Glades;;
360;Return to the Magistrate;75;;H;6;Tirisfal Glades;;
426;The Mills Overrun;350;;H;6;Tirisfal Glades;;
354;Deaths in the Family;250;;H;7;Tirisfal Glades;;
355;Speak with Sevren;10;;H;7;Tirisfal Glades;;
375;The Chill of Death;250;;H;7;Tirisfal Glades;;
408;The Family Crypt;250;;H;7;Tirisfal Glades;;
362;The Haunted Mills;75;;H;7;Tirisfal Glades;;
445;Delivery to Silverpine Forest;150;;H;9;Tirisfal Glades;;
14058;She Says Potato;150;d;H;1;Undercity;;
14037;Spice Bread Stuffing;75;;H;1;Undercity;Pilgrim's Bounty;
14059;We're Out of Cranberry Chutney Again?;150;d;H;1;Undercity;;
357;The Lich's Identity;150;;H;5;Undercity;;
1358;Sample for Helbrim;250;;;10;Undercity;;
1359;Zinge's Delivery;10;;;10;Undercity;;
7813;A Donation of Wool;350;;H;12;Undercity;;
9621;Envoy to the Horde;75;;H;15;Undercity;;
9812;Envoy to the Horde;75;;H;15;Undercity;;
9180;Journey to Undercity;250;;H;15;Undercity;;
1657;Stinking Up Southshore;350;;;25;Undercity;Hallow's End;
7814;A Donation of Silk;350;;H;26;Undercity;;
1164;To Steal From Thieves;250;;H;27;Undercity;;
232;Errand for Apothecary Zinge;10;;H;38;Undercity;;
238;Errand for Apothecary Zinge;10;;H;38;Undercity;;
864;Return to Apothecary Zinge;350;;H;38;Undercity;;
7817;A Donation of Mageweave;350;;H;40;Undercity;;
2995;Lines of Communication;250;;H;42;Undercity;;
3568;Seeping Corruption;75;;H;45;Undercity;;
3570;Seeping Corruption;250;;;45;Undercity;;
4294;... and a Batch of Ooze;250;;H;48;Undercity;;
4293;A Sample of Slime...;250;;H;48;Undercity;;
4642;Melding of Influences;350;;H;48;Undercity;;
7818;A Donation of Runecloth;350;;H;50;Undercity;;
7819;Additional Runecloth;75;r;H;50;Undercity;;14047x20
5049;The Jeremiah Blues;250;;H;50;Undercity;;
5961;The Champion of the Banshee Queen;25;;H;54;Undercity;;
962;Serpentbloom;250;;H;14;Wailing Caverns;;
5093;A Call to Arms: The Plaguelands!;10;;H;50;Western Plaguelands;;
5094;A Call to Arms: The Plaguelands!;10;;H;50;Western Plaguelands;;
5095;A Call to Arms: The Plaguelands!;10;;H;50;Western Plaguelands;;
10374;A Call to Arms: The Plaguelands!;10;;H;50;Western Plaguelands;;
5098;All Along the Watchtowers;250;;H;50;Western Plaguelands;;
5230;Return to the Bulwark;75;;H;50;Western Plaguelands;;
5232;Return to the Bulwark;75;;H;50;Western Plaguelands;;
5234;Return to the Bulwark;75;;H;50;Western Plaguelands;;
5236;Return to the Bulwark;75;;H;50;Western Plaguelands;;
5096;Scarlet Diversions;250;;H;50;Western Plaguelands;;
5231;Target: Dalson's Tears;250;;H;50;Western Plaguelands;;
5229;Target: Felstone Field;250;;H;50;Western Plaguelands;;
5235;Target: Gahrron's Withering;250;;H;50;Western Plaguelands;;
5233;Target: Writhing Haunt;250;;H;50;Western Plaguelands;;
5228;The Scourge Cauldrons;10;;H;50;Western Plaguelands;;
5511;The Key to Scholomance;500;;H;55;Western Plaguelands;;
6605;A Strange One;10;;H;49;Winterspring;;]],
		rewards = { [8] = { 46764 } },
	},
	["Valiance Expedition"] = {
		quests = [[
13004;Gem Perfection;25;;A;65;Borean Tundra;;
13088;Northern Cooking;75;;A;65;Borean Tundra;;
11718;A Bot in Mammoth's Clothing;250;;A;68;Borean Tundra;;
11604;A Deserter;25;;A;68;Borean Tundra;;
11726;A Little Bit of Spice;250;;A;68;Borean Tundra;;
11789;A Soldier in Need;150;;A;68;Borean Tundra;;
11727;A Time for Heroes;10;;A;68;Borean Tundra;;
11701;Back to the Airstrip;350;;A;68;Borean Tundra;;
11938;Buying Some Time;250;;A;68;Borean Tundra;;
11965;Call to Arms!;250;;A;68;Borean Tundra;;
11692;Check in With Bixie;10;;A;68;Borean Tundra;;
11932;Cowards and Fools;75;;A;68;Borean Tundra;;
11920;Cultists Among Us;75;;A;68;Borean Tundra;;
11889;Death From Above;250;;A;68;Borean Tundra;;
11723;Deploy the Shake-n-Quake!;350;;A;68;Borean Tundra;;
11707;Distress Call;10;;A;68;Borean Tundra;;
11795;Emergency Protocol: Section 8.2, Paragraph C;250;;A;68;Borean Tundra;;
11796;Emergency Protocol: Section 8.2, Paragraph D;250;;A;68;Borean Tundra;;
11792;Enemies of the Light;250;;A;68;Borean Tundra;;
11672;Enlistment Day;10;;A;68;Borean Tundra;;
11928;Farshire;10;;A;68;Borean Tundra;;
11725;Finding Pilot Tailspin;10;;A;68;Borean Tundra;;
11956;Finding the Phylactery;250;;A;68;Borean Tundra;;
11904;Fruits of Our Labor;250;;A;68;Borean Tundra;;
11715;Fueling the Project;250;;A;68;Borean Tundra;;
11793;Further Investigation;25;;A;68;Borean Tundra;;
11873;Give Fizzcrank the News;350;;A;68;Borean Tundra;;
11699;I'm Stuck in this Damned Cage... But Not For Long!;250;;A;68;Borean Tundra;;
11603;In Wine, Truth;150;;A;68;Borean Tundra;;
11903;It's Time for Action;250;;A;68;Borean Tundra;;
12019;Last Rites;500;;A;68;Borean Tundra;;
11788;Lefty Loosey, Righty Tighty;350;;A;68;Borean Tundra;;
11700;Let Bixie Know;10;;A;68;Borean Tundra;;
11601;Lost and Found;75;;A;68;Borean Tundra;;
11728;Lupus Pupus;250;;A;68;Borean Tundra;;
11730;Master and Servant;350;;A;68;Borean Tundra;;
11698;Might As Well Wipe Out the Scourge;250;;A;68;Borean Tundra;;
11901;Military?  What Military?;150;;A;68;Borean Tundra;;
11791;Notify Arlos;10;;A;68;Borean Tundra;;
11693;Oh Great... Plagued Magnataur!;250;;A;68;Borean Tundra;;
11962;One Last Delivery;25;;A;68;Borean Tundra;;
11902;Pernicious Evidence;75;;A;68;Borean Tundra;;
11897;Plug the Sinkholes;250;;A;68;Borean Tundra;;
11697;Rats, Tinky Went into the Necropolis!;250;;A;68;Borean Tundra;;
11712;Re-Cursive;250;;A;68;Borean Tundra;;
11908;Reference Material;150;;A;68;Borean Tundra;;
12035;Repurposed Technology;250;;A;68;Borean Tundra;;
11713;Scouting the Sinkholes;250;;A;68;Borean Tundra;;
11944;Surrounded!;250;;A;68;Borean Tundra;;
11913;Take No Chances;250;;A;68;Borean Tundra;;
12088;Thassarian, the Death Knight;25;;A;68;Borean Tundra;;
11798;The Gearmaster;350;;A;68;Borean Tundra;;
11794;The Hunt is On;250;;A;68;Borean Tundra;;
11600;The Late William Allerton;150;;A;68;Borean Tundra;;
11708;The Mechagnomes;10;;A;68;Borean Tundra;;
11797;The Siege;250;;A;68;Borean Tundra;;
12086;The Son of Karkut;250;;A;68;Borean Tundra;;
11729;The Ultrasonic Screwdriver;10;;A;68;Borean Tundra;;
11694;There's Something Going On In Those Caves;250;;A;68;Borean Tundra;;
11963;Weapons for Farshire;25;;A;68;Borean Tundra;;
11710;What's the Matter with the Transmatter?;250;;A;68;Borean Tundra;;
11942;Words of Power;250;;A;68;Borean Tundra;;
11645;Dirty, Stinkin' Snobolds!;250;;A;69;Borean Tundra;;
11673;Get Me Outa Here!;350;;A;69;Borean Tundra;;
11653;Hah... You're Not So Big Now!;250;;A;69;Borean Tundra;;
11670;It Was The Orcs, Honest!;350;;A;69;Borean Tundra;;
11650;Just a Few More Things...;250;;A;69;Borean Tundra;;
11658;Plan B;250;;A;69;Borean Tundra;;
12439;A Disturbance In The West;10;;A;71;Dragonblight;;
12067;A Letter for Home;250;;A;71;Dragonblight;;
12321;A Righteous Sermon;250;;A;71;Dragonblight;;
13370;A Royal Coup;250;;A;71;Dragonblight;;
12473;An End And A Beginning;250;;A;71;Dragonblight;;
12495;Audience With The Dragon Queen;10;;A;71;Dragonblight;;
12462;Breaking Off A Piece;250;;A;71;Dragonblight;;
12466;Chasing Icestorm: The 7th Legion Front;25;;A;71;Dragonblight;;
12467;Chasing Icestorm: Thel'zan's Phylactery;350;;A;71;Dragonblight;;
13369;Fate, Up Against Your Will;250;;A;71;Dragonblight;;
12472;Finality;10;;A;71;Dragonblight;;
12309;Find Durkon!;10;;A;71;Dragonblight;;
12237;Flight of the Wintergarde Defender;250;;A;71;Dragonblight;;
12478;Frostmourne Cavern;350;;A;71;Dragonblight;;
12174;High Commander Halford Wyrmbane;10;;A;71;Dragonblight;;
12298;High Commander Halford Wyrmbane;10;;A;71;Dragonblight;;
12282;Imprints on the Past;250;;A;71;Dragonblight;;
12325;Into Hostile Territory;25;;A;71;Dragonblight;;
12167;Kill the Cultists;250;;A;71;Dragonblight;;
12277;Leave Nothing to Chance;350;;A;71;Dragonblight;;
12464;My Old Enemy;350;;A;71;Dragonblight;;
12319;Mystery of the Tome;10;;A;71;Dragonblight;;
12235;Naxxramas and the Fall of Wintergarde;10;;A;71;Dragonblight;;
12269;Not In Our Mine;250;;A;71;Dragonblight;;
12171;Of Traitors and Treason;10;;A;71;Dragonblight;;
12297;Of Traitors and Treason;10;;A;71;Dragonblight;;
12287;Orik Trueheart and the Forgotten Shore;25;;A;71;Dragonblight;;
12305;Parting Thoughts;25;;A;71;Dragonblight;;
12463;Plunderbeard Must Be Found!;75;;A;71;Dragonblight;;
12465;Plunderbeard's Journal;250;;A;71;Dragonblight;;
13347;Reborn From The Ashes;500;;A;71;Dragonblight;;
12253;Rescue from Town Square;250;;A;71;Dragonblight;;
12499;Return To Angrathar;500;;A;71;Dragonblight;;
12251;Return to the High Commander;10;;A;71;Dragonblight;;
12455;Scattered To The Wind;250;;A;71;Dragonblight;;
12312;Secrets of the Scourge;25;;A;71;Dragonblight;;
12766;Speak with your Ambassador;10;;A;71;Dragonblight;;
12326;Steamtank Surprise;350;;A;71;Dragonblight;;
12092;Strengthen the Ancients;250;;A;71;Dragonblight;;
13377;The Battle For The Undercity;500;;A;71;Dragonblight;;
12272;The Bleeding Ore;250;;A;71;Dragonblight;;
12457;The Chain Gun And You;350;;A;71;Dragonblight;;
12275;The Demo-gnome;5;;A;71;Dragonblight;;
12258;The Fate of the Dead;250;;A;71;Dragonblight;;
12168;The Favor of Zangus;10;;A;71;Dragonblight;;
12291;The Forgotten Tale;250;;A;71;Dragonblight;;
12169;The High Cultist;350;;A;71;Dragonblight;;
13371;The Killing Time;10;;A;71;Dragonblight;;
12166;The Liquid Fire of Elune;250;;A;71;Dragonblight;;
12157;The Lost Courier;25;;A;71;Dragonblight;;
12290;The Murkweed Elixir;250;;A;71;Dragonblight;;
12311;The Noble's Crypt;250;;A;71;Dragonblight;;
12477;The Path of Redemption;250;;A;71;Dragonblight;;
12276;The Search for Slinkin;250;;A;71;Dragonblight;;
12301;The Truth Shall Set Us Free;500;;A;71;Dragonblight;;
12474;To Fordragon Hold!;500;;A;71;Dragonblight;;
12440;To Stars' Rest!;10;;A;71;Dragonblight;;
12320;Understanding the Language of Death;10;;A;71;Dragonblight;;
12281;Understanding the Scourge War Machine;10;;A;71;Dragonblight;;
12441;Wanted: High Shaman Bloodpaw;350;;A;71;Dragonblight;;
12438;Wanted: Kreug Oathbreaker;350;;A;71;Dragonblight;;
12442;Wanted: Onslaught Commander Iustus;350;;A;71;Dragonblight;;
12475;What Secrets Men Hide;250;;A;71;Dragonblight;;
12143;Canyon Chase;250;;A;72;Dragonblight;;
12142;Pest Control;250;;A;72;Dragonblight;;
12246;A Possible Link;350;;A;73;Grizzly Hills;;
12310;A Swift Response;250;;A;73;Grizzly Hills;;
12294;A Tentative Pact;25;;A;73;Grizzly Hills;;
12295;An Exercise in Diplomacy;250;;A;73;Grizzly Hills;;
12444;Blackriver Skirmish;250;d;A;73;Grizzly Hills;;
12293;Close the Deal;25;;A;73;Grizzly Hills;;
12105;Descent into Darkness;75;;A;73;Grizzly Hills;;
12227;Doing Your Duty;150;;A;73;Grizzly Hills;;
12217;Eagle Eyes;250;;A;73;Grizzly Hills;;
12308;Escape from Silverbrook;250;;A;73;Grizzly Hills;;
12226;Just Passing Through;250;;A;73;Grizzly Hills;;
12289;Kick 'Em While They're Down;250;d;A;73;Grizzly Hills;;
12296;Life or Death;250;d;A;73;Grizzly Hills;;
12292;Local Support;250;;A;73;Grizzly Hills;;
12225;Mmm... Amberseeds!;75;;A;73;Grizzly Hills;;
12212;Replenishing the Storehouse;250;;A;73;Grizzly Hills;;
12109;Report to Gryan Stoutmantle... Again;25;;A;73;Grizzly Hills;;
12222;Secrets of the Flamebinders;250;;A;73;Grizzly Hills;;
12216;Take Their Rear!;250;;A;73;Grizzly Hills;;
12219;The Failed World Tree;250;;A;73;Grizzly Hills;;
12511;The Hills Have Us;25;;A;73;Grizzly Hills;;
12255;The Thane of Voldrune;250;;A;73;Grizzly Hills;;
12215;Them or Us!;150;;A;73;Grizzly Hills;;
12223;Thinning the Ranks;250;;A;73;Grizzly Hills;;
12249;Ursoc, the Bear God;500;;A;73;Grizzly Hills;;
12248;Vordrassil's Sapling;250;;A;73;Grizzly Hills;;
12250;Vordrassil's Seeds;250;;A;73;Grizzly Hills;;
12302;Words of Warning;250;;A;73;Grizzly Hills;;
12918;Gem Perfection;25;;A;65;Howling Fjord;;
13087;Northern Cooking;75;;A;65;Howling Fjord;;
11330;Absholutely... Thish Will Work!;75;;A;68;Howling Fjord;;
11276;And Then There Were Two...;150;;A;68;Howling Fjord;;
11344;Anguish of Nifflevar;250;;A;68;Howling Fjord;;
11153;Break the Blockade;250;d;A;68;Howling Fjord;;
11443;Daggercap Divin';250;;A;68;Howling Fjord;;
11235;Dealing With Gjalerbron;250;;A;68;Howling Fjord;;
11290;Dragonflayer Battle Plans;250;;A;68;Howling Fjord;;
11429;Drop It then Rock It!;250;;A;68;Howling Fjord;;
11406;Everything Must Be Ready;10;;A;68;Howling Fjord;;
11468;Falcon Versus Hawk;250;;A;68;Howling Fjord;;
11237;Gjalerbron Attack Plans;250;;A;68;Howling Fjord;;
11289;Guided by Honor;75;;A;68;Howling Fjord;;
11430;Harpoon Master Yavus;250;;A;68;Howling Fjord;;
11243;If Valgarde Falls...;250;;A;68;Howling Fjord;;
11239;In Service to the Light;250;;A;68;Howling Fjord;;
11333;Into the World of Spirits;250;;A;68;Howling Fjord;;
11489;Iron Rune Constructs and You: Collecting Data;10;;A;68;Howling Fjord;;
11485;Iron Rune Constructs and You: Rocket Jumping;10;;A;68;Howling Fjord;;
11491;Iron Rune Constructs and You: The Bluff;10;;A;68;Howling Fjord;;
11421;It Goes to 11...;350;;A;68;Howling Fjord;;
11436;Let's Go Surfing Now;10;;A;68;Howling Fjord;;
11494;Lightning Infused Relics;350;;A;68;Howling Fjord;;
11426;Locating the Mechanism;250;;A;68;Howling Fjord;;
11187;Mage-Lieutenant Malister;10;;A;68;Howling Fjord;;
11427;Meet Lieutenant Icehammer...;10;;A;68;Howling Fjord;;
11202;Mission: Eternal Flame;250;;A;68;Howling Fjord;;
11328;Mission: Forsaken Intel;10;;A;68;Howling Fjord;;
11327;Mission: Package Retrieval;250;;A;68;Howling Fjord;;
11332;Mission: Plague This!;350;;A;68;Howling Fjord;;
11236;Necro Overlord Mezhen;350;;A;68;Howling Fjord;;
11501;News From the East;10;;A;68;Howling Fjord;;
11231;Of Keys and Cages;250;;A;68;Howling Fjord;;
11190;One Size Does Not Fit All;250;;A;68;Howling Fjord;;
11248;Operation: Skornful Wrath;10;;A;68;Howling Fjord;;
11477;Out of My Element?;250;;A;68;Howling Fjord;;
11478;Outpost Over Yonder...;25;;A;68;Howling Fjord;;
11255;Prisoners of Wyrmskull;250;;A;68;Howling Fjord;;
11474;Problems on the High Bluff;10;;A;68;Howling Fjord;;
11199;Report to Scout Knowles;10;;A;68;Howling Fjord;;
11244;Rescuing the Rescuers;250;;A;68;Howling Fjord;;
11278;Return to Valgarde;250;;A;68;Howling Fjord;;
11155;Shoveltusk Soup Again?;250;;A;68;Howling Fjord;;
11432;Sleeping Giants;250;;A;68;Howling Fjord;;
11249;Stop the Ascension!;350;;A;68;Howling Fjord;;
11300;Stunning Defeat at the Ring;250;;A;68;Howling Fjord;;
11157;The Clutches of Evil;250;;A;68;Howling Fjord;;
11495;The Delicate Sound of Thunder;350;;A;68;Howling Fjord;;
11277;The Depths of Depravity;250;;A;68;Howling Fjord;;
11343;The Echo of Ymiron;250;;A;68;Howling Fjord;;
11448;The Explorers' League Outpost;10;;A;68;Howling Fjord;;
11238;The Frost Wyrm and its Master;350;;A;68;Howling Fjord;;
11273;The Human League;25;;A;68;Howling Fjord;;
11410;The One That Got Away;250;;A;68;Howling Fjord;;
11420;The Path to Payback;250;;A;68;Howling Fjord;;
11465;The Ransacked Caravan;250;;A;68;Howling Fjord;;
11299;The Ring of Judgement;10;;A;68;Howling Fjord;;
11288;The Shining Light;250;;A;68;Howling Fjord;;
11452;The Slumbering King;350;;A;68;Howling Fjord;;
11284;The Yeti Next Door;250;;A;68;Howling Fjord;;
11470;There Exists No Honor Among Birds;350;;A;68;Howling Fjord;;
11291;To Westguard Keep!;25;;A;68;Howling Fjord;;
11475;Tools to Get the Job Done;250;;A;68;Howling Fjord;;
11460;Trust is Earned;250;;A;68;Howling Fjord;;
11188;Two Wrongs...;250;;A;68;Howling Fjord;;
11418;We Call Him Steelfeather;150;;A;68;Howling Fjord;;
11483;We Can Rebuild It;250;;A;68;Howling Fjord;;
11484;We Have the Technology;250;;A;68;Howling Fjord;;
11331;You Tell Him ...Hic!;10;;A;68;Howling Fjord;;
11274;Zedd's Probably Dead;25;;A;68;Howling Fjord;;
11326;Alpha Worg;350;;A;69;Howling Fjord;;
11359;Demolishing Megalith;350;;A;69;Howling Fjord;;
11269;Down to the Wire;250;;A;69;Howling Fjord;;
11329;I'll Try Anything!;250;;A;69;Howling Fjord;;
11355;March of the Giants;250;;A;69;Howling Fjord;;
11154;Scare the Guano Out of Them!;250;;A;69;Howling Fjord;;
11322;The Cleansing;250;;A;69;Howling Fjord;;
11358;The Lodestone;250;;A;69;Howling Fjord;;
13309;Assault by Air;250;d;A;77;Icecrown;;
13284;Assault by Ground;250;d;A;77;Icecrown;;
13336;Blood of the Chosen;250;d;A;77;Icecrown;;
13333;Capture More Dispatches;250;d;A;77;Icecrown;;
13386;Exploiting an Opening;75;;A;77;Icecrown;;
13396;Futility;75;;A;77;Icecrown;;
13314;Get the Message;250;;A;77;Icecrown;;
13296;Get to Ymirheim!;10;;A;77;Icecrown;;
13341;Joining the Assault;25;;A;77;Icecrown;;
13280;King of the Mountain;250;d;A;77;Icecrown;;
13362;Knowledge is a Terrible Burden;75;;H;77;Icecrown;;
13418;Preparations for War;25;;A;77;Icecrown;;
13392;Return to the Surface;75;;A;77;Icecrown;;
13387;Securing the Perimeter;250;;A;77;Icecrown;;
13397;Sindragosa's Fall;250;;A;77;Icecrown;;
13225;The Skybreaker;25;;A;77;Icecrown;;
13364;Tirion's Gambit;500;;H;77;Icecrown;;
13403;Tirion's Gambit;500;;A;77;Icecrown;;]],
	},
	["Warsong Offensive"] = {
		quests = [[
13002;Gem Perfection;25;;H;65;Borean Tundra;;
13090;Northern Cooking;75;;H;65;Borean Tundra;;
11719;A Suitable Test Subject;10;;H;68;Borean Tundra;;
11690;Bring 'Em Back Alive;250;;H;68;Borean Tundra;;
11608;Bury Those Cockroaches!;250;;H;68;Borean Tundra;;
11711;Coward Delivery... Under 30 Minutes or it's Free;150;;H;68;Borean Tundra;;
11602;Cutting Off the Source;250;;H;68;Borean Tundra;;
11688;Damned Filthy Swine;250;;H;68;Borean Tundra;;
11664;Escaping the Mist;350;;H;68;Borean Tundra;;
11705;Foolish Endeavors;500;;H;68;Borean Tundra;;
11721;Gammothra the Tormentor;250;;H;68;Borean Tundra;;
11703;Get to Getry;10;;H;68;Borean Tundra;;
11916;Hellscream's Champion;500;;H;68;Borean Tundra;;
11585;Hellscream's Vigil;10;;H;68;Borean Tundra;;
11586;Hellscream's Vigil;10;;H;68;Borean Tundra;;
11636;Magic Carpet Ride;10;;H;68;Borean Tundra;;
11724;Massive Moth Omelet?;250;;H;68;Borean Tundra;;
11676;Merciful Freedom;250;;H;68;Borean Tundra;;
11616;Message to Hellscream;25;;H;68;Borean Tundra;;
11643;Mobu's Pneumatic Tank Transjigamarig;250;;H;68;Borean Tundra;;
11615;Nerub'ar Secrets;25;;H;68;Borean Tundra;;
11709;Nork Bloodfrenzy's Charge;10;;H;68;Borean Tundra;;
11606;Patience is a Virtue that We Don't Need;250;;H;68;Borean Tundra;;
11717;Pollen from the Source;250;;H;68;Borean Tundra;;
11594;Put Them to Rest;250;;H;68;Borean Tundra;;
11618;Reinforcements Incoming...;25;;H;68;Borean Tundra;;
11644;Super Strong Metal Plates!;250;;H;68;Borean Tundra;;
11611;Taken by the Scourge;250;;H;68;Borean Tundra;;
11598;Taking Back Mightstone Quarry;250;;H;68;Borean Tundra;;
11642;Tank Ain't Gonna Fix Itself;10;;H;68;Borean Tundra;;
11651;Tanks a lot...;25;;H;68;Borean Tundra;;
11595;The Defense of Warsong Hold;10;;H;68;Borean Tundra;;
11596;The Defense of Warsong Hold;10;;H;68;Borean Tundra;;
11597;The Defense of Warsong Hold;10;;H;68;Borean Tundra;;
11593;The Honored Dead;250;;H;68;Borean Tundra;;
11720;The Invasion of Gammoth;10;;H;68;Borean Tundra;;
11652;The Plains of Nasam;500;;H;68;Borean Tundra;;
11686;The Warsong Farms;250;;H;68;Borean Tundra;;
11716;The Wondrous Bloodspore;250;;H;68;Borean Tundra;;
11722;Trophies of Gammoth;150;;H;68;Borean Tundra;;
11614;Untold Truths;25;;H;68;Borean Tundra;;
11714;Vermin Extermination;250;;H;68;Borean Tundra;;
11592;We Strike!;350;;H;68;Borean Tundra;;
11632;What the Cold Wind Brings...;250;;H;68;Borean Tundra;;
11634;Wind Master To'bor;10;;H;68;Borean Tundra;;
11635;Farseer Grimwalker's Spirit;250;;H;69;Borean Tundra;;
11637;Kaganishu;250;;H;69;Borean Tundra;;
11638;Return My Remains;350;;H;69;Borean Tundra;;
11629;Return to the Spirit Talker;10;;H;69;Borean Tundra;;
12486;To Bor'gorok Outpost, Quickly!;10;;H;69;Borean Tundra;;
11631;Vision of Air;10;;H;69;Borean Tundra;;
11930;Across Transborea;250;;H;71;Borean Tundra;;
13257;Herald of War;250;;H;71;Borean Tundra;;
11929;The Fall of Taunka'le Village;10;;H;71;Borean Tundra;;
12085;A Letter for Home;250;;H;71;Dragonblight;;
11977;A Tauren Among Taunka;10;;H;71;Dragonblight;;
12008;Agmar's Hammer;150;;H;71;Dragonblight;;
12140;All Hail Roanauk!;250;;H;71;Dragonblight;;
12071;Attack by Air!;10;;H;71;Dragonblight;;
12496;Audience With The Dragon Queen;10;;H;71;Dragonblight;;
12039;Black Blood of Yogg-Saron;250;;H;71;Dragonblight;;
12072;Blightbeasts be Damned!;250;;H;71;Dragonblight;;
11983;Blood Oath of the Horde;150;;H;71;Dragonblight;;
12100;Containing the Rot;250;;H;71;Dragonblight;;
13242;Darkness Stirs;500;;H;71;Dragonblight;;
12036;From the Depths of Azjol-Nerub;250;;H;71;Dragonblight;;
12102;In Search of the Ruby Lilac;250;;H;71;Dragonblight;;
12125;In Service of Blood;250;;H;71;Dragonblight;;
12127;In Service of Frost;250;;H;71;Dragonblight;;
12126;In Service of the Unholy;350;;H;71;Dragonblight;;
11978;Into the Fold;250;;H;71;Dragonblight;;
12115;Koltira and the Language of Death;10;;H;71;Dragonblight;;
12056;Marked for Death: High Cultist Zangus;250;;H;71;Dragonblight;;
12033;Message from the West;150;;H;71;Dragonblight;;
11980;Pride of the Horde;250;;H;71;Dragonblight;;
12500;Return To Angrathar;500;;H;71;Dragonblight;;
12104;Return to Soar;10;;H;71;Dragonblight;;
12097;Sarathstra, Scourge of the North;500;;H;71;Dragonblight;;
12048;Scourge Armaments;250;;H;71;Dragonblight;;
12767;Speak with your Ambassador;10;;H;71;Dragonblight;;
12057;The Flesh-Bound Tome;250;;H;71;Dragonblight;;
12101;The Good Doctor...;10;;H;71;Dragonblight;;
12224;The Kor'kron Vanguard!;25;;H;71;Dragonblight;;
12053;The Might of the Horde;250;;H;71;Dragonblight;;
12132;The Power to Destroy;250;;H;71;Dragonblight;;
11979;The Taunka and the Tauren;10;;H;71;Dragonblight;;
12136;The Translated Tome;500;;H;71;Dragonblight;;
12095;To Dragon's Fall;10;;H;71;Dragonblight;;
12034;Victory Nears...;10;;H;71;Dragonblight;;
12091;Wanted: Dreadtalon;350;;H;71;Dragonblight;;
12089;Wanted: Magister Keldonus;350;;H;71;Dragonblight;;
12111;Where the Wild Things Roam;250;;H;71;Dragonblight;;
12145;Canyon Chase;250;;H;72;Dragonblight;;
12144;Pest Control;250;;H;72;Dragonblight;;
12229;A Possible Link;350;;H;72;Grizzly Hills;;
12241;Destroy the Sapling;250;;H;72;Grizzly Hills;;
12231;The Bear God's Offspring;150;;H;72;Grizzly Hills;;
12213;The Darkness Beneath;250;;H;72;Grizzly Hills;;
12236;Ursoc, the Bear God;500;;H;72;Grizzly Hills;;
12207;Vordrassil's Fall;250;;H;72;Grizzly Hills;;
12220;A Dark Influence;250;;A;73;Grizzly Hills;;
12257;A Show of Strength;250;;H;73;Grizzly Hills;;
12413;Attack on Silverbrook;250;;H;73;Grizzly Hills;;
12247;Children of Ursoc;150;;A;73;Grizzly Hills;;
12453;Eyes Above;150;;H;73;Grizzly Hills;;
12424;Gorgonna;75;;H;73;Grizzly Hills;;
12284;Keep 'Em on Their Heels;250;d;H;73;Grizzly Hills;;
12280;Making Repairs;250;d;H;73;Grizzly Hills;;
12423;Mikhail's Journal;75;;H;73;Grizzly Hills;;
12288;Overwhelmed!;250;d;H;73;Grizzly Hills;;
12073;Pounding the Iron;250;;H;73;Grizzly Hills;;
12270;Shred the Alliance;250;d;H;73;Grizzly Hills;;
12436;Supplemental Income;250;;H;73;Grizzly Hills;;
12422;Tactical Clemency;25;;H;73;Grizzly Hills;;
12431;The Conquest Pit: Final Showdown;500;;H;73;Grizzly Hills;;
12256;The Flamebinders' Secrets;250;;H;73;Grizzly Hills;;
12259;The Thane of Voldrune;250;;H;73;Grizzly Hills;;
12487;To Conquest Hold, But Be Careful!;10;;H;73;Grizzly Hills;;
12242;Vordrassil's Seeds;250;;H;73;Grizzly Hills;;
24802;Wrath of the Lich King;500;;H;78;Halls of Reflection;;
13310;Assault by Air;250;d;H;77;Icecrown;;
13301;Assault by Ground;250;d;H;77;Icecrown;;
13313;Blinding the Eyes in the Sky;250;;H;77;Icecrown;;
13330;Blood of the Chosen;250;d;H;77;Icecrown;;
13349;Cradle of the Frostbrood;250;;H;77;Icecrown;;
13348;Futility;75;;H;77;Icecrown;;
13293;Get to Ymirheim!;10;;H;77;Icecrown;;
13340;Joining the Assault;25;;H;77;Icecrown;;
13331;Keeping the Alliance Blind;250;d;H;77;Icecrown;;
13283;King of the Mountain;250;d;H;77;Icecrown;;
13258;Opportunity;75;;H;77;Icecrown;;
13224;Orgrim's Hammer;25;;H;77;Icecrown;;
13419;Preparations for War;25;;H;77;Icecrown;;
13364;Tirion's Gambit;500;;H;77;Icecrown;;
13403;Tirion's Gambit;500;;A;77;Icecrown;;
13266;A Life Without Regret;10;;H;71;Orgrimmar;;
24507;The Path to the Citadel;500;;H;78;Pit of Saron;;
24511;Echoes of Tortured Souls;500;;H;78;The Forge of Souls;;
24506;Inside the Frozen Citadel;25;;H;78;The Forge of Souls;;
12882;Ancient Relics;250;;H;77;The Storm Peaks;;
13058;Changing the Wind's Course;350;;H;77;The Storm Peaks;;
13038;Distortions in Time;250;;H;77;The Storm Peaks;;
13000;Emergency Measures;250;;H;77;The Storm Peaks;;
13037;Memories of Stormhoof;250;;H;77;The Storm Peaks;;
12917;Speaking with the Wind's Voice;250;;H;77;The Storm Peaks;;
12895;The Missing Bronzebeard;250;;H;77;The Storm Peaks;;
13054;The Missing Tracker;75;;H;77;The Storm Peaks;;
12909;The Nose Knows;10;;H;77;The Storm Peaks;;
13034;The Witness and the Hero;250;;H;77;The Storm Peaks;;
13056;There's Always Time for Revenge;250;;H;77;The Storm Peaks;;
13048;Where Time Went Wrong;250;;H;77;The Storm Peaks;;
13426;Xarantaur, the Witness;10;;H;77;The Storm Peaks;;
13267;The Battle For The Undercity;500;;H;71;Undercity;;]],
	},
	["Warsong Outriders"] = {
		quests = [[
7866;Outrider Basic Care Package;10;;H;25;Ashenvale;;
7867;Outrider Standard Care Package;10;;H;35;Ashenvale;;
7868;Outrider Advanced Care Package;10;;H;45;Ashenvale;;]],
	},
	["Wintersaber Trainers"] = {
		quests = [[
4970;Frostsaber Provisions;250;r;A;58;Winterspring;;12622x5,12623x5
5981;Rampaging Giants;350;r;A;58;Winterspring;;
5201;Winterfall Intrusion;250;r;A;58;Winterspring;;]],
	},
	["Zandalar Tribe"] = {
		kills = {
			{ "Zul'Gurub", 400, nil, "Hakkar" },
			{ "Zul'Gurub", 200, nil, "Bloodlord Mandokir, Jin'do the Hexxer" },
			{ "Zul'Gurub", 100, nil, "High Priest Thekal, High Priest Venoxis, High Priestess Jeklik, High Priestess Mar'li" },
			{ "Zul'Gurub", 15, nil, "Sandfury Speaker, Vilebranch Speaker, Witherbark Speaker" },
			{ "Zul'Gurub", 5, 6, "Gurubashi Blood Drinker, Gurubashi Champion, Gurubashi Headhunter, Hakkari Blood Priest, Hakkari Priest, Hakkari Shadow Hunter, Hakkari Shadowcaster, Hakkari Witch Doctor and 11 more" },
			{ "Zul'Gurub", 3, 6, "Atal'ai Mistress, Gurubashi Axe Thrower, Gurubashi Bat Rider, Gurubashi Berserker, Hooktooth Frenzy, Zulian Crocolisk, Zulian Panther, Zulian Tiger" },
		},
		quests = [[
8240;A Bijou for Zanza;350;;;58;Stranglethorn Vale;;
8201;A Collection of Heads;500;;;58;Stranglethorn Vale;;
8238;Gurubashi, Vilebranch, and Witherbark Coins;25;r;;58;Stranglethorn Vale;;19701x1,19702x1,19703x1
8074;Paragons of Power: The Augur's Belt;350;;;58;Stranglethorn Vale;;
8056;Paragons of Power: The Augur's Bracers;350;;;58;Stranglethorn Vale;;
8075;Paragons of Power: The Augur's Hauberk;350;;;58;Stranglethorn Vale;;
8070;Paragons of Power: The Confessor's Bindings;350;;;58;Stranglethorn Vale;;
8071;Paragons of Power: The Confessor's Mantle;350;;;58;Stranglethorn Vale;;
8061;Paragons of Power: The Confessor's Wraps;350;;;58;Stranglethorn Vale;;
8076;Paragons of Power: The Demoniac's Mantle;350;;;58;Stranglethorn Vale;;
8077;Paragons of Power: The Demoniac's Robes;350;;;58;Stranglethorn Vale;;
8059;Paragons of Power: The Demoniac's Wraps;350;;;58;Stranglethorn Vale;;
8053;Paragons of Power: The Freethinker's Armguards;350;;;58;Stranglethorn Vale;;
8054;Paragons of Power: The Freethinker's Belt;350;;;58;Stranglethorn Vale;;
8055;Paragons of Power: The Freethinker's Breastplate;350;;;58;Stranglethorn Vale;;
8064;Paragons of Power: The Haruspex's Belt;350;;;58;Stranglethorn Vale;;
8057;Paragons of Power: The Haruspex's Bracers;350;;;58;Stranglethorn Vale;;
8065;Paragons of Power: The Haruspex's Tunic;350;;;58;Stranglethorn Vale;;
8068;Paragons of Power: The Illusionist's Mantle;350;;;58;Stranglethorn Vale;;
8069;Paragons of Power: The Illusionist's Robes;350;;;58;Stranglethorn Vale;;
8060;Paragons of Power: The Illusionist's Wraps;350;;;58;Stranglethorn Vale;;
8063;Paragons of Power: The Madcap's Bracers;350;;;58;Stranglethorn Vale;;
8072;Paragons of Power: The Madcap's Mantle;350;;;58;Stranglethorn Vale;;
8073;Paragons of Power: The Madcap's Tunic;350;;;58;Stranglethorn Vale;;
8066;Paragons of Power: The Predator's Belt;350;;;58;Stranglethorn Vale;;
8062;Paragons of Power: The Predator's Bracers;350;;;58;Stranglethorn Vale;;
8067;Paragons of Power: The Predator's Mantle;350;;;58;Stranglethorn Vale;;
8058;Paragons of Power: The Vindicator's Armguards;350;;;58;Stranglethorn Vale;;
8078;Paragons of Power: The Vindicator's Belt;350;;;58;Stranglethorn Vale;;
8079;Paragons of Power: The Vindicator's Breastplate;350;;;58;Stranglethorn Vale;;
8239;Sandfury, Skullsplitter, and Bloodscalp Coins;25;r;;58;Stranglethorn Vale;;19704x1,19705x1,19706x1
8183;The Heart of Hakkar;500;;;58;Stranglethorn Vale;;
8195;Zulian, Razzashi, and Hakkari Coins;25;r;;58;Stranglethorn Vale;;19698x1,19699x1,19700x1
8192;Animist's Caress;250;r;;58;Zul'Gurub;;22637x1,19821x1
8186;Death's Embrace;250;r;;58;Zul'Gurub;;22637x1,19814x1
8110;Enchanted South Seas Kelp;250;;;58;Zul'Gurub;;
8111;Enchanted South Seas Kelp;250;;;58;Zul'Gurub;;
8112;Enchanted South Seas Kelp;250;;;58;Zul'Gurub;;
8187;Falcon's Call;250;r;;58;Zul'Gurub;;22637x1,19816x1
8190;Hoodoo Hex;250;r;;58;Zul'Gurub;;22637x1,19819x1
8106;Kezan's Taint;250;;;58;Zul'Gurub;;
8107;Kezan's Taint;250;;;58;Zul'Gurub;;
8108;Kezan's Taint;250;;;58;Zul'Gurub;;
8109;Kezan's Unstoppable Taint;250;;;58;Zul'Gurub;;
8148;Maelstrom's Wrath;250;;;58;Zul'Gurub;;
8184;Presence of Might;250;r;;58;Zul'Gurub;;22637x1,19813x1
8189;Presence of Sight;250;r;;58;Zul'Gurub;;22637x1,19818x1
8113;Pristine Enchanted South Seas Kelp;250;;;58;Zul'Gurub;;
8191;Prophetic Aura;250;r;;58;Zul'Gurub;;22637x1,19820x1
8041;Strength of Mount Mugamba;250;;;58;Zul'Gurub;;
8042;Strength of Mount Mugamba;250;;;58;Zul'Gurub;;
8043;Strength of Mount Mugamba;250;;;58;Zul'Gurub;;
8185;Syncretist's Sigil;250;r;;58;Zul'Gurub;;22637x1,19815x1
8052;The All-Seeing Eye of Zuldazar;250;;;58;Zul'Gurub;;
8049;The Eye of Zuldazar;250;;;58;Zul'Gurub;;
8050;The Eye of Zuldazar;250;;;58;Zul'Gurub;;
8051;The Eye of Zuldazar;250;;;58;Zul'Gurub;;
8045;The Heathen's Brand;250;;;58;Zul'Gurub;;
8046;The Heathen's Brand;250;;;58;Zul'Gurub;;
8047;The Heathen's Brand;250;;;58;Zul'Gurub;;
8048;The Hero's Brand;250;;;58;Zul'Gurub;;
8104;The Jewel of Kajaro;250;;;58;Zul'Gurub;;
8145;The Maelstrom's Tendril;250;;;58;Zul'Gurub;;
8146;The Maelstrom's Tendril;250;;;58;Zul'Gurub;;
8147;The Maelstrom's Tendril;250;;;58;Zul'Gurub;;
8101;The Pebble of Kajaro;250;;;58;Zul'Gurub;;
8102;The Pebble of Kajaro;250;;;58;Zul'Gurub;;
8103;The Pebble of Kajaro;250;;;58;Zul'Gurub;;
8044;The Rage of Mugamba;250;;;58;Zul'Gurub;;
9210;The Savage Guard - Arcanum of Focus;500;r;;58;Zul'Gurub;;18330x1
9208;The Savage Guard - Arcanum of Protection;500;r;;58;Zul'Gurub;;18331x1
9209;The Savage Guard - Arcanum of Rapidity;500;r;;58;Zul'Gurub;;18329x1
8119;The Unmarred Vision of Voodress;250;;;58;Zul'Gurub;;
8116;Vision of Voodress;250;;;58;Zul'Gurub;;
8117;Vision of Voodress;250;;;58;Zul'Gurub;;
8118;Vision of Voodress;250;;;58;Zul'Gurub;;
8188;Vodouisant's Vigilant Embrace;250;r;;58;Zul'Gurub;;22637x1,19817x1
8144;Zandalarian Shadow Mastery Talisman;250;;;58;Zul'Gurub;;
8141;Zandalarian Shadow Talisman;250;;;58;Zul'Gurub;;
8142;Zandalarian Shadow Talisman;250;;;58;Zul'Gurub;;
8143;Zandalarian Shadow Talisman;250;;;58;Zul'Gurub;;]],
		rewards = { [5] = { 20757, 19766, 19771, 19778, 19781, 20012, 20001 }, [6] = { 20756, 19773, 19765, 19770, 19777, 19780, 20014, 20000 }, [7] = { 19772, 19764, 19769, 19776, 19779, 20011 }, [8] = { 20013 } },
	},
}
-- mounts and pets: { spell, "M" or "P" (F: a mount that flies), creature, item, side, class, { where it comes from } }
D.companions = {
	{ 48778, "M", 28302, 0, "", "DEATHKNIGHT", { "Class: Death knight, from the starting quests" } }, -- Acherus Deathcharger
	{ 60025, "F", 32158, 44178, "", "", { "Achievement: Leading the Cavalry" } }, -- Albino Drake
	{ 10713, "P", 7561, 44822, "", "", { "Vendor: Breanni (Dalaran)", "Costs: 50g" } }, -- Albino Snake
	{ 43688, "M", 24379, 33809, "", "", { "Zul'Aman in time (no longer given)" } }, -- Amani War Bear
	{ 62562, "P", 33205, 44984, "", "", { "Vendor: Irisee (Icecrown) for 40 Champion's Seal" } }, -- Ammen Vale Lashling
	{ 10685, "P", 7394, 11023, "", "", { "Vendor: Magus Tirth (Thousand Needles)", "Costs: 1g" } }, -- Ancona Chicken
	{ 66906, "M", 35179, 47179, "", "PALADIN", { "Vendor: Dame Evniki Kapsalis (Icecrown) for 100 Champion's Seal" } }, -- Argent Charger
	{ 62746, "P", 33239, 45022, "H", "", { "Quest: A Champion Rises" } }, -- Argent Gruntling
	{ 63844, "F", 33857, 45725, "", "", { "Vendors: sold by 10, for 150 Champion's Seal" } }, -- Argent Hippogryph
	{ 62609, "P", 33238, 44998, "A", "", { "Quest: A Champion Rises" } }, -- Argent Squire
	{ 67466, "M", 35445, 47180, "", "", { "Vendor: Dame Evniki Kapsalis (Icecrown) for 100 Champion's Seal" } }, -- Argent Warhorse
	{ 61230, "F", 32336, 44690, "H", "", { "Vendor: Mei Francis (Dalaran)", "Costs: 2000g" } }, -- Armored Blue Wind Rider
	{ 60114, "M", 32206, 44225, "A", "", { "Vendor: Mei Francis (Dalaran)", "Costs: 750g" } }, -- Armored Brown Bear
	{ 60116, "M", 32207, 44226, "H", "", { "Vendor: Mei Francis (Dalaran)", "Costs: 750g" } }, -- Armored Brown Bear
	{ 61229, "F", 32335, 44689, "A", "", { "Vendor: Mei Francis (Dalaran)", "Costs: 2000g" } }, -- Armored Snowy Gryphon
	{ 40192, "F", 18545, 32458, "", "", { "Drop: Kael'thas Sunstrider (The Eye) 2%" } }, -- Ashes of Al'ar
	{ 59567, "F", 31694, 43952, "", "", { "Found in: Alexstrasza's Gift 1%" } }, -- Azure Drake
	{ 41514, "F", 23456, 32858, "", "", { "Quest: Suraku the Azure Netherwing Drake", "Vendor: Drake Dealer Hurlunk (Shadowmoon Valley)", "Costs: 200g" } }, -- Azure Netherwing Drake
	{ 10696, "P", 7547, 34535, "", "", { "Drop: Blue Dragonspawn 0.1%", "Drop: Blue Scalebane 0.1%  +2 more" } }, -- Azure Whelpling
	{ 61855, "P", 32841, 44819, "", "", { "A promotion or the store, outside the game" } }, -- Baby Blizzard Bear
	{ 40549, "P", 23234, 32588, "", "", { "Inside: Landro's Pet Box 0.5%" } }, -- Bananas
	{ 51412, "M", 28363, 49282, "", "", { "Inside: Landro's Gift Box 0.2%" } }, -- Big Battle Bear
	{ 58983, "M", 31319, 43599, "", "", { "A promotion or the store, outside the game" } }, -- Big Blizzard Bear
	{ 71342, "M", 38204, 50250, "", "", { "Inside: Heart-Shaped Box <0.1%" } }, -- Big Love Rocket
	{ 22719, "M", 14334, 29465, "A", "", { "Vendor: Lieutenant Karter (Stormwind City) for 50,000 honor" } }, -- Black Battlestrider
	{ 26609, "P", 15955, 21784, "", "", { "Made with: Jewelcrafting (300)", "Needs: Jewelcrafting 300" } }, -- Black Diamond Crab
	{ 59650, "F", 31778, 43986, "", "", { "Drop: Sartharion (The Obsidian Sanctum: 10)" } }, -- Black Drake
	{ 35022, "M", 20222, 29221, "H", "", { "Vendor: Winaestra (Eversong Woods)", "Costs: 1g" } }, -- Black Hawkstrider
	{ 10714, "P", 7565, 10360, "", "", { "Vendor: Xan'tish (Orgrimmar)", "Costs: 50s" } }, -- Black Kingsnake
	{ 26576, "P", 15926, 21758, "", "", { "Made with: Jewelcrafting (215)", "Needs: Jewelcrafting 215" } }, -- Black Pearl Panther
	{ 59976, "F", 31912, 44164, "", "", { "Achievement: Glory of the Raider (25, no longer given)" } }, -- Black Proto-Drake
	{ 26656, "M", 15711, 21176, "", "", { "Quest: Bang a Gong!" } }, -- Black Qiraji Battle Tank
	{ 64977, "M", 34238, 46308, "H", "", { "Vendor: Zachariah Post (Tirisfal Glades)", "Costs: 1g" } }, -- Black Skeletal Horse
	{ 470, "M", 308, 2411, "A", "", { "Vendor: Unger Statforth (Wetlands)", "Costs: 1g" } }, -- Black Stallion
	{ 10675, "P", 7383, 8491, "", "", { "Drop: Dalaran Spellscribe 17%", "Drop: Dalaran Summoner 0.2%  +2 more" } }, -- Black Tabby Cat
	{ 60118, "M", 32203, 44223, "A", "", { "Achievement: For The Alliance!" } }, -- Black War Bear
	{ 60119, "M", 32205, 44224, "H", "", { "Achievement: For The Horde!" } }, -- Black War Bear
	{ 48027, "M", 26439, 35906, "A", "", { "Vendor: Lieutenant Karter (Stormwind City) for 50,000 honor" } }, -- Black War Elekk
	{ 22718, "M", 14333, 29466, "H", "", { "Vendor: Raider Bork (Orgrimmar) for 50,000 honor" } }, -- Black War Kodo
	{ 59785, "M", 31849, 43956, "A", "", { "Wintergrasp: the quartermasters in the fortress, for Stone Keeper's Shards" } }, -- Black War Mammoth
	{ 59788, "M", 31850, 44077, "H", "", { "Wintergrasp: the quartermasters in the fortress, for Stone Keeper's Shards" } }, -- Black War Mammoth
	{ 22720, "M", 14335, 29467, "A", "", { "Vendor: Lieutenant Karter (Stormwind City) for 50,000 honor" } }, -- Black War Ram
	{ 22721, "M", 14330, 29472, "H", "", { "Vendor: Raider Bork (Orgrimmar) for 50,000 honor" } }, -- Black War Raptor
	{ 22717, "M", 14332, 29468, "A", "", { "Vendor: Lieutenant Karter (Stormwind City) for 50,000 honor" } }, -- Black War Steed
	{ 22723, "M", 14336, 29471, "A", "", { "Vendor: Lieutenant Karter (Stormwind City) for 50,000 honor" } }, -- Black War Tiger
	{ 22724, "M", 14329, 29469, "H", "", { "Vendor: Raider Bork (Orgrimmar) for 50,000 honor" } }, -- Black War Wolf
	{ 64658, "M", 356, 46099, "H", "", { "Vendor: Ogunaro Wolfrunner (Orgrimmar)", "Costs: 1g" } }, -- Black Wolf
	{ 74856, "M", 40165, 54069, "", "", { "Trading card game" } }, -- Blazing Hippogryph
	{ 72808, "F", 38778, 51954, "", "", { "Achievement: Glory of the Icecrown Raider (10 player)" } }, -- Bloodbathed Frostbrood Vanquisher
	{ 75134, "P", 40295, 54436, "", "", { "Vendor: Clockwork Assistant (Dalaran)", "Vendor: Jepetto Joybuzz (Dalaran)", "Costs: 50g" } }, -- Blue Clockwork Rocket Bot
	{ 61996, "F", 31239, 44843, "A", "", { "Achievement: Mountain o' Mounts" } }, -- Blue Dragonhawk
	{ 36031, "P", 21056, 29958, "", "", { "Vendor: Dealer Rashaad (Netherstorm)", "Costs: 10g" } }, -- Blue Dragonhawk Hatchling
	{ 59568, "F", 31695, 43953, "", "", { "Inside: Cache of the Ley-Guardian 5%" } }, -- Blue Drake
	{ 35020, "M", 20220, 29220, "H", "", { "Vendor: Winaestra (Eversong Woods)", "Costs: 1g" } }, -- Blue Hawkstrider
	{ 10969, "M", 7749, 8595, "A", "", { "Vendor: Milli Featherwhistle (Dun Morogh)", "Costs: 1g" } }, -- Blue Mechanostrider
	{ 35907, "P", 21010, 29901, "", "", { "Vendor: Sixx (The Exodar)", "Costs: 50s" } }, -- Blue Moth
	{ 59996, "F", 32151, 44151, "", "", { "Drop: Skadi the Ruthless (Utgarde Pinnacle: heroic) 2%" } }, -- Blue Proto-Drake
	{ 25953, "M", 15666, 21218, "", "", { "Drop: Qiraji Mindslayer (Temple of Ahn'Qiraj) 14%", "Drop: Qiraji Slayer (Temple of Ahn'Qiraj) 13%  +8 more" } }, -- Blue Qiraji Battle Tank
	{ 39803, "F", 22978, 32319, "", "", { "Vendor: Grella (Terokkar Forest)", "Costs: 200g", "Needs: Exalted with Sha'tari Skyguard" } }, -- Blue Riding Nether Ray
	{ 17463, "M", 11154, 13332, "H", "", { "Vendor: Zachariah Post (Tirisfal Glades)", "Costs: 1g" } }, -- Blue Skeletal Horse
	{ 32244, "F", 18364, 25475, "H", "", { "Vendor: Bana Wildmane (Hellfire Peninsula)", "Vendor: Dama Wildmane (Shadowmoon Valley)", "Vendor: Mei Francis (Dalaran)", "Vendor: Tohfo Skyhoof (Borean Tundra)", "Costs: 50g" } }, -- Blue Wind Rider
	{ 10673, "P", 7385, 8485, "", "", { "Vendor: Donni Anthania (Elwynn Forest)", "Costs: 40s" } }, -- Bombay Cat
	{ 43899, "M", 23588, 33976, "", "", { "Vendor: Driz Tumblequick (Durotar)", "Vendor: Pol Amberstill (Dun Morogh)", "Costs: 10g" } }, -- Brewfest Ram
	{ 49378, "M", 27706, 37827, "", "", { "Brewfest: Coren Direbrew" } }, -- Brewfest Riding Kodo
	{ 59569, "F", 31717, 43951, "", "", { "Drop: Infinite Corruptor" } }, -- Bronze Drake
	{ 34406, "M", 19658, 28481, "A", "", { "Vendor: Torallius the Pack Handler (The Exodar)", "Costs: 1g" } }, -- Brown Elekk
	{ 458, "M", 284, 5656, "A", "", { "Vendor: Gregor MacVince (Dustwallow Marsh)", "Vendor: Katie Hunter (Elwynn Forest)", "Vendor: Merideth Carlson (Hillsbrad Foothills)", "Vendor: Unger Statforth (Wetlands)", "Costs: 1g" } }, -- Brown Horse
	{ 18990, "M", 11689, 15290, "H", "", { "Vendor: Harb Clawhoof (Mulgore)", "Costs: 1g" } }, -- Brown Kodo
	{ 10709, "P", 14421, 10394, "", "", { "Vendor: Halpa (Thunder Bluff)", "Costs: 50s" } }, -- Brown Prairie Dog
	{ 35239, "P", 20472, 29364, "", "", { "Quest: Test Quest", "Vendor: Dealer Rashaad (Netherstorm)", "Costs: 10g" } }, -- Brown Rabbit
	{ 6899, "M", 4779, 5872, "A", "", { "Vendor: Veron Amberstill (Dun Morogh)", "Costs: 1g" } }, -- Brown Ram
	{ 17464, "M", 11155, 13333, "H", "", { "Vendor: Zachariah Post (Tirisfal Glades)", "Costs: 1g" } }, -- Brown Skeletal Horse
	{ 10716, "P", 7562, 10361, "", "", { "Vendor: Xan'tish (Orgrimmar)", "Costs: 50s" } }, -- Brown Snake
	{ 6654, "M", 4272, 5668, "H", "", { "Vendor: Ogunaro Wolfrunner (Orgrimmar)", "Costs: 1g" } }, -- Brown Wolf
	{ 58615, "F", 31124, 43516, "", "", { "Arena: a top team's reward at the end of a season (season 4)" } }, -- Brutal Nether Drake
	{ 65358, "P", 34364, 46398, "", "", { "Vendor: Breanni (Dalaran)", "Costs: 50g" } }, -- Calico Cat
	{ 75614, "M", 40625, 54811, "", "", { "A promotion or the store, outside the game" } }, -- Celestial Steed
	{ 43927, "F", 24488, 33999, "", "", { "Vendor: Fedryen Swiftspear (Zangarmarsh)", "Costs: 2000g", "Needs: Exalted with Cenarion Expedition" } }, -- Cenarion War Hippogryph
	{ 23214, "M", 14565, 0, "A", "PALADIN", { "Class: Paladin, level 40" } }, -- Charger
	{ 6648, "M", 4269, 5655, "A", "", { "Vendor: Gregor MacVince (Dustwallow Marsh)", "Vendor: Katie Hunter (Elwynn Forest)", "Vendor: Merideth Carlson (Hillsbrad Foothills)", "Vendor: Unger Statforth (Wetlands)", "Costs: 1g" } }, -- Chestnut Mare
	{ 46426, "P", 26056, 35350, "", "", { "Inside: Bag of Fishing Treasures 15%" } }, -- Chuck
	{ 41515, "F", 23460, 32859, "", "", { "Quest: Jorus the Cobalt Netherwing Drake", "Vendor: Drake Dealer Hurlunk (Shadowmoon Valley)", "Costs: 200g" } }, -- Cobalt Netherwing Drake
	{ 39315, "M", 22510, 31829, "H", "", { "Vendor: Provisioner Nasela (Nagrand)", "Costs: 70g", "Needs: Exalted with The Mag'har", "Vendor: Trader Narasu (Nagrand)" } }, -- Cobalt Riding Talbuk
	{ 34896, "M", 20072, 29102, "H", "", { "Vendor: Provisioner Nasela (Nagrand)", "Costs: 100g", "Needs: Exalted with The Mag'har", "Vendor: Trader Narasu (Nagrand)" } }, -- Cobalt War Talbuk
	{ 61351, "P", 32591, 39898, "", "", { "Inside: Cracked Egg 20%" } }, -- Cobra Hatchling
	{ 10680, "P", 7390, 8496, "", "", { "Vendor: Narkk (Stranglethorn Vale)", "Costs: 40s" } }, -- Cockatiel
	{ 10688, "P", 7395, 10393, "", "", { "Vendor: Dealer Rashaad (Netherstorm)", "Vendor: Jeremiah Payson (Undercity)", "Costs: 50s" } }, -- Cockroach
	{ 69452, "P", 36871, 49646, "", "", { "A promotion or the store, outside the game" } }, -- Core Hound Pup
	{ 10674, "P", 7384, 8486, "", "", { "Vendor: Donni Anthania (Elwynn Forest)", "Costs: 40s" } }, -- Cornish Rex Cat
	{ 73313, "M", 39046, 52200, "", "", { "Quest: Mograine's Reunion" } }, -- Crimson Deathcharger
	{ 46783, "P", 26243, 35700, "", "", { "Made with: Jewelcrafting (375)", "Needs: Jewelcrafting 375" } }, -- Crimson Serpent
	{ 10717, "P", 7567, 10392, "", "", { "Vendor: Dealer Rashaad (Netherstorm)", "Vendor: Xan'tish (Orgrimmar)", "Costs: 50s" } }, -- Crimson Snake
	{ 10697, "P", 7544, 8499, "", "", { "Drop: Crimson Whelp 1%", "Drop: Flamesnorting Whelp 0.5%  +1 more" } }, -- Crimson Whelpling
	{ 68188, "M", 35878, 49098, "H", "", { "Achievement: A Tribute to Immortality" } }, -- Crusader's Black Warhorse
	{ 68187, "M", 35876, 49096, "A", "", { "Achievement: A Tribute to Immortality" } }, -- Crusader's White Warhorse
	{ 65381, "P", 33530, 46545, "", "", { "Quest: Back To The Orphanage (comes by mail)", "Quest: Back To The Orphanage (comes by mail)" } }, -- Curious Oracle Hatchling
	{ 65382, "P", 33529, 46544, "", "", { "Quest: Back To The Orphanage (comes by mail)" } }, -- Curious Wolvar Pup
	{ 26614, "P", 15959, 21789, "", "", { "Made with: Jewelcrafting (300)", "Needs: Jewelcrafting 300" } }, -- Dark Iron Scorpid
	{ 39316, "M", 22511, 28915, "", "", { "Vendor: Aldraan (Nagrand) for 70 Halaa Battle Token + 15 Halaa Research Token", "Vendor: Coreiel (Nagrand) for 70 Halaa Battle Token + 15 Halaa Research Token" } }, -- Dark Riding Talbuk
	{ 34790, "M", 20149, 29228, "", "", { "Vendor: Aldraan (Nagrand) for 100 Halaa Battle Token + 20 Halaa Research Token", "Vendor: Coreiel (Nagrand) for 100 Halaa Battle Token + 20 Halaa Research Token" } }, -- Dark War Talbuk
	{ 10695, "P", 7543, 10822, "", "", { "Drop: Scalding Whelp 0.1%", "Drop: Searing Whelp 0.1%" } }, -- Dark Whelpling
	{ 63635, "M", 33299, 45593, "H", "", { "Vendor: Samamba (Icecrown) for 100 Champion's Seal" } }, -- Darkspear Raptor
	{ 63637, "M", 33298, 45591, "A", "", { "Vendor: Rook Hawkfist (Icecrown) for 100 Champion's Seal" } }, -- Darnassian Nightsaber
	{ 67413, "P", 35396, 48112, "", "", { "Found in: Dart's Nest" } }, -- Darting Hatchling
	{ 31039, "P", 17707, 24125, "", "", { "Made with: Jewelcrafting (370)", "Needs: Jewelcrafting 370" } }, -- Dawnstone Crab
	{ 64927, "F", 34225, 46708, "", "", { "Arena: a top team's reward at the end of a season (season 5)" } }, -- Deadly Gladiator's Frost Wyrm
	{ 67414, "P", 35395, 48114, "", "", { "Drop: Deviate Guardian (Wailing Caverns) 0.5%", "Drop: Deviate Ravager (Wailing Caverns) 0.5%" } }, -- Deviate Hatchling
	{ 6653, "M", 4271, 5665, "H", "", { "Vendor: Ogunaro Wolfrunner (Orgrimmar)", "Costs: 1g" } }, -- Dire Wolf
	{ 25162, "P", 15429, 20769, "", "", { "Inside: Oozing Bag 2%" } }, -- Disgusting Oozeling
	{ 45127, "P", 25110, 34493, "", "", { "Inside: Landro's Pet Box 0.1%" } }, -- Dragon Kite
	{ 23161, "M", 14505, 0, "", "WARLOCK", { "Class: Warlock, level 40" } }, -- Dreadsteed
	{ 62508, "P", 33194, 44970, "", "", { "Vendor: Derrick Brindlebeard (Icecrown) for 40 Champion's Seal" } }, -- Dun Morogh Cub
	{ 62513, "P", 33198, 44973, "", "", { "Vendor: Freka Bloodaxe (Icecrown) for 40 Champion's Seal" } }, -- Durotar Scorpion
	{ 32239, "F", 18357, 25471, "A", "", { "Vendor: Brunn Flamebeard (Shadowmoon Valley)", "Vendor: Durgan Thunderbeak (Borean Tundra)", "Vendor: Grunda Bronzewing (Hellfire Peninsula)", "Vendor: Mei Francis (Dalaran)", "Costs: 50g" } }, -- Ebon Gryphon
	{ 40614, "P", 23258, 32616, "", "", { "Quest: Back to the Orphanage" } }, -- Egbert
	{ 62516, "P", 33200, 44974, "", "", { "Vendor: Corporal Arthur Flew (Icecrown) for 40 Champion's Seal" } }, -- Elwynn Lamb
	{ 8395, "M", 6075, 8588, "H", "", { "Vendor: Zjolnir (Durotar)", "Costs: 1g" } }, -- Emerald Raptor
	{ 10698, "P", 7545, 8498, "", "", { "Drop: Adolescent Whelp 0.1%", "Drop: Dreaming Whelp 0.1%" } }, -- Emerald Whelpling
	{ 46780, "P", 26242, 35693, "", "", { "Made with: Jewelcrafting (375)", "Needs: Jewelcrafting 375" } }, -- Empyrean Tortoise
	{ 62564, "P", 33227, 44982, "", "", { "Vendor: Trellis Morningsun (Icecrown) for 40 Champion's Seal" } }, -- Enchanted Broom
	{ 48408, "P", 27346, 37298, "", "", { "A promotion or the store, outside the game" } }, -- Essence of Competition
	{ 49964, "P", 27914, 38050, "", "", { "Inside: Landro's Pet Box 0.5%" } }, -- Ethereal Soul-Trader
	{ 63639, "M", 33416, 45590, "A", "", { "Vendor: Irisee (Icecrown) for 100 Champion's Seal" } }, -- Exodar Elekk
	{ 26533, "P", 15698, 21301, "", "", { "Inside: Gaily Wrapped Present 25%" } }, -- Father Winter's Helper
	{ 5784, "M", 304, 0, "", "WARLOCK", { "Class: Warlock, level 20" } }, -- Felsteed
	{ 36702, "M", 21354, 30480, "", "", { "Drop: Attumen the Huntsman 1%" } }, -- Fiery Warhorse
	{ 36034, "P", 21076, 29960, "", "", { "Drop: Bogflare Needler <0.1%" } }, -- Firefly
	{ 42667, "F", 23952, 33176, "", "", { "Inside: Loot-Filled Pumpkin 10%" } }, -- Flying Broom
	{ 61451, "F", 33029, 44554, "", "", { "Made with: Tailoring (300)", "Needs: Tailoring 300" } }, -- Flying Carpet
	{ 44153, "F", 24653, 34060, "", "", { "Made with: Engineering (300)", "Needs: Engineering 300" } }, -- Flying Machine
	{ 63643, "M", 33414, 45597, "H", "", { "Vendor: Eliza Killian (Icecrown) for 100 Champion's Seal" } }, -- Forsaken Warhorse
	{ 74932, "P", 40198, 53641, "", "", { "Inside: Satchel of Chilled Goods 3%" } }, -- Frigid Frostling
	{ 23509, "M", 14744, 19029, "H", "", { "Drop: Grunnda Wolfheart <0.1%", "Vendor: Jekyll Flandring (Alterac Mountains) for 50,000 honor" } }, -- Frostwolf Howler
	{ 52615, "P", 28883, 39286, "", "", { "A promotion or the store, outside the game" } }, -- Frosty
	{ 75596, "F", 40533, 54797, "", "", { "Made with: Tailoring (425)", "Needs: Tailoring 425" } }, -- Frosty Flying Carpet
	{ 65439, "F", 34425, 46171, "", "", { "Arena: a top team's reward at the end of a season (season 6)" } }, -- Furious Gladiator's Frost Wyrm
	{ 53316, "P", 29147, 39973, "", "", { "Vendor: Darahir (Dalaran)", "Costs: 40g" } }, -- Ghostly Skull
	{ 59250, "P", 31575, 43698, "", "", { "Fishing: the Underbelly in Dalaran" } }, -- Giant Sewer Rat
	{ 63638, "M", 33301, 45589, "A", "", { "Vendor: Rillie Spindlenut (Icecrown) for 100 Champion's Seal" } }, -- Gnomeregan Mechanostrider
	{ 36027, "P", 21055, 29953, "", "", { "Vendor: Jilanne (Eversong Woods)", "Costs: 50s" } }, -- Golden Dragonhawk Hatchling
	{ 32235, "F", 18360, 25470, "A", "", { "Vendor: Brunn Flamebeard (Shadowmoon Valley)", "Vendor: Durgan Thunderbeak (Borean Tundra)", "Vendor: Grunda Bronzewing (Hellfire Peninsula)", "Vendor: Mei Francis (Dalaran)", "Costs: 50g" } }, -- Golden Gryphon
	{ 26571, "P", 15923, 21756, "", "", { "Made with: Jewelcrafting (200)", "Needs: Jewelcrafting 200" } }, -- Golden Hare
	{ 61465, "M", 31862, 43959, "A", "", { "Drop: Archavon the Stone Watcher (Vault of Archavon: 10, 25) 0.5%", "Drop: Emalon the Storm Watcher (Vault of Archavon: 10, 25) 0.5%  +2 more" } }, -- Grand Black War Mammoth
	{ 61467, "M", 31861, 44083, "H", "", { "Drop: Archavon the Stone Watcher (Vault of Archavon: 10, 25) 0.5%", "Drop: Emalon the Storm Watcher (Vault of Archavon: 10, 25) 0.5%  +2 more" } }, -- Grand Black War Mammoth
	{ 61469, "M", 31857, 44086, "H", "", { "Vendor: Lillehoff (The Storm Peaks)", "Costs: 10000g", "Needs: Exalted with The Sons of Hodir" } }, -- Grand Ice Mammoth
	{ 61470, "M", 31858, 43961, "A", "", { "Vendor: Lillehoff (The Storm Peaks)", "Costs: 10000g", "Needs: Exalted with The Sons of Hodir" } }, -- Grand Ice Mammoth
	{ 35710, "M", 20846, 29744, "A", "", { "Vendor: Torallius the Pack Handler (The Exodar)", "Costs: 1g" } }, -- Gray Elekk
	{ 18989, "M", 12149, 15277, "H", "", { "Vendor: Harb Clawhoof (Mulgore)", "Costs: 1g" } }, -- Gray Kodo
	{ 6777, "M", 4710, 5864, "A", "", { "Vendor: Veron Amberstill (Dun Morogh)", "Costs: 1g" } }, -- Gray Ram
	{ 35713, "M", 20848, 29745, "A", "", { "Vendor: Torallius the Pack Handler (The Exodar)", "Costs: 10g" } }, -- Great Blue Elekk
	{ 49379, "M", 27707, 37828, "", "", { "Inside: Keg-Shaped Treasure Chest 4%" } }, -- Great Brewfest Kodo
	{ 23249, "M", 14549, 18794, "H", "", { "Quest: New Kodo - Green  +1 more", "Vendor: Harb Clawhoof (Mulgore)", "Costs: 10g" } }, -- Great Brown Kodo
	{ 65641, "M", 34558, 46750, "H", "", { "Vendor: Doru Thunderhorn (Icecrown) for 5 Champion's Seal" } }, -- Great Golden Kodo
	{ 23248, "M", 14550, 18795, "H", "", { "Quest: New Kodo - Green  +1 more", "Vendor: Harb Clawhoof (Mulgore)", "Costs: 10g" } }, -- Great Gray Kodo
	{ 35712, "M", 20849, 29746, "A", "", { "Vendor: Torallius the Pack Handler (The Exodar)", "Costs: 10g" } }, -- Great Green Elekk
	{ 10707, "P", 7553, 8500, "", "", { "Vendor: Shylenai (Darnassus)", "Costs: 50s" } }, -- Great Horned Owl
	{ 35714, "M", 20850, 29747, "A", "", { "Vendor: Torallius the Pack Handler (The Exodar)", "Costs: 10g" } }, -- Great Purple Elekk
	{ 65637, "M", 34551, 46745, "A", "", { "Vendor: Irisee (Icecrown) for 5 Champion's Seal" } }, -- Great Red Elekk
	{ 23247, "M", 14542, 18793, "H", "", { "Quest: New Kodo - Green  +1 more", "Vendor: Harb Clawhoof (Mulgore)", "Costs: 10g" } }, -- Great White Kodo
	{ 17453, "M", 11147, 13321, "A", "", { "Vendor: Milli Featherwhistle (Dun Morogh)", "Costs: 1g" } }, -- Green Mechanostrider
	{ 61294, "F", 32562, 44707, "", "", { "Inside: Cracked Egg 2%" } }, -- Green Proto-Drake
	{ 26056, "M", 15715, 21323, "", "", { "Drop: Qiraji Mindslayer (Temple of Ahn'Qiraj) 16%", "Drop: Qiraji Slayer (Temple of Ahn'Qiraj) 14%  +8 more" } }, -- Green Qiraji Battle Tank
	{ 39798, "F", 22958, 32314, "", "", { "Vendor: Grella (Terokkar Forest)", "Costs: 200g", "Needs: Exalted with Sha'tari Skyguard" } }, -- Green Riding Nether Ray
	{ 17465, "M", 11156, 13334, "H", "", { "Vendor: Zachariah Post (Tirisfal Glades)", "Costs: 10g" } }, -- Green Skeletal Warhorse
	{ 32245, "F", 18365, 25476, "H", "", { "Vendor: Bana Wildmane (Hellfire Peninsula)", "Vendor: Dama Wildmane (Shadowmoon Valley)", "Vendor: Mei Francis (Dalaran)", "Vendor: Tohfo Skyhoof (Borean Tundra)", "Costs: 50g" } }, -- Green Wind Rider
	{ 10683, "P", 7387, 8492, "", "", { "Drop: Defias Pirate (The Deadmines) 4%" } }, -- Green Wing Macaw
	{ 66030, "P", 34694, 46802, "", "", { "A promotion or the store, outside the game" } }, -- Grunty
	{ 69535, "P", 36908, 49662, "", "", { "A promotion or the store, outside the game" } }, -- Gryphon Hatchling
	{ 67415, "P", 35400, 48116, "", "", { "Drop: Gundrak Raptor 0.1%" } }, -- Gundrak Hatchling
	{ 27241, "P", 16069, 22114, "", "", { "A promotion or the store, outside the game" } }, -- Gurky
	{ 10706, "P", 7555, 8501, "", "", { "Vendor: Shylenai (Darnassus)", "Costs: 50s" } }, -- Hawk Owl
	{ 48025, "M", 27153, 37012, "", "", { "Inside: Loot-Filled Pumpkin 1%" } }, -- Headless Horseman's Mount
	{ 10682, "P", 7391, 8494, "", "", { "Drop: \"Pretty Boy\" Duncan <0.1%", "Drop: Bloodsail Swabby <0.1%  +8 more" } }, -- Hyacinth Macaw
	{ 59797, "M", 31854, 44080, "H", "", { "Vendor: Lillehoff (The Storm Peaks)", "Costs: 1000g", "Needs: Revered with The Sons of Hodir" } }, -- Ice Mammoth
	{ 59799, "M", 31855, 43958, "A", "", { "Vendor: Lillehoff (The Storm Peaks)", "Costs: 1000g", "Needs: Revered with The Sons of Hodir" } }, -- Ice Mammoth
	{ 72807, "F", 38695, 51955, "", "", { "Achievement: Glory of the Icecrown Raider (25 player)" } }, -- Icebound Frostbrood Vanquisher
	{ 72286, "M", 38545, 50818, "", "", { "Drop: The Lich King (Icecrown Citadel: 25 heroic)" } }, -- Invincible
	{ 63956, "F", 33892, 45801, "", "", { "Achievement: Glory of the Ulduar Raider (25 player)" } }, -- Ironbound Proto-Drake
	{ 63636, "M", 33408, 45586, "A", "", { "Vendor: Derrick Brindlebeard (Icecrown) for 100 Champion's Seal" } }, -- Ironforge Ram
	{ 23811, "P", 14878, 19450, "", "", { "Darkmoon Faire: a Dark Iron Ale Mug for Morja" } }, -- Jubling
	{ 61472, "P", 32643, 44738, "", "", { "Achievement: Higher Learning" } }, -- Kirin Tor Familiar
	{ 67416, "P", 35387, 48118, "", "", { "Found in: Takk's Nest" } }, -- Leaping Hatchling
	{ 19772, "P", 12419, 15996, "", "", { "Made with: Engineering (265)" } }, -- Lifelike Toad
	{ 69677, "P", 36979, 49693, "", "", { "A promotion or the store, outside the game" } }, -- Lil' K.T.
	{ 15049, "P", 9657, 11826, "", "", { "Made with: Engineering (205)" } }, -- Lil' Smoky
	{ 75906, "P", 40703, 54847, "", "", { "A promotion or the store, outside the game" } }, -- Lil' XT
	{ 61991, "P", 32939, 44841, "", "", { "Achievement: Lil' Game Hunter" } }, -- Little Fawn
	{ 31040, "P", 17708, 24126, "", "", { "Made with: Jewelcrafting (370)", "Needs: Jewelcrafting 370" } }, -- Living Ruby Serpent
	{ 24988, "P", 15358, 30360, "", "", { "A promotion or the store, outside the game" } }, -- Lurky
	{ 66175, "P", 34770, 46831, "", "", { "Quest: The Grateful Dead" } }, -- Macabre Marionette
	{ 47977, "M", 23966, 37011, "", "", { "Inside: Loot-Filled Pumpkin 20%" } }, -- Magic Broom
	{ 65917, "M", 34655, 46778, "", "", { "Trading card game" } }, -- Magic Rooster
	{ 33050, "P", 18839, 27445, "", "", { "Fishing: Highland Mixed Schools in Terokkar Forest, from Mr. Pinchy" } }, -- Magical Crawdad
	{ 61309, "F", 33030, 44558, "", "", { "Made with: Tailoring (425)", "Needs: Tailoring 425" } }, -- Magnificent Flying Carpet
	{ 35156, "P", 20408, 29363, "", "", { "Vendor: Dealer Rashaad (Netherstorm)", "Costs: 40g" } }, -- Mana Wyrmling
	{ 12243, "P", 8376, 10398, "", "", { "Quest: An OOX of Your Own" } }, -- Mechanical Chicken
	{ 4055, "P", 2671, 4401, "", "", { "Made with: Engineering (75)" } }, -- Mechanical Squirrel
	{ 55531, "M", 29929, 41508, "H", "", { "Made with: Engineering (450)" } }, -- Mechano-hog
	{ 62674, "P", 33274, 45002, "", "", { "Vendor: Rillie Spindlenut (Icecrown) for 40 Champion's Seal" } }, -- Mechanopeep
	{ 60424, "M", 32286, 44413, "A", "", { "Made with: Engineering (450)" } }, -- Mekgineer's Chopper
	{ 44744, "F", 24743, 34092, "", "", { "Arena: a top team's reward at the end of a season (season 2)" } }, -- Merciless Nether Drake
	{ 63796, "F", 33848, 45693, "", "", { "Drop: Yogg-Saron" } }, -- Mimiron's Head
	{ 17708, "P", 11326, 13584, "", "", { "Quest: Welcome!" } }, -- Mini Diablo
	{ 78381, "P", 42078, 56806, "", "", { "A promotion or the store, outside the game" } }, -- Mini Thor
	{ 53082, "P", 29089, 39656, "", "", { "A promotion or the store, outside the game" } }, -- Mini Tyrael
	{ 39181, "P", 22445, 31760, "", "", { "Quest: Skywing" } }, -- Miniwing
	{ 43918, "P", 24480, 33993, "", "", { "Zul'Aman: an Amani Hex Stick on a Forest Frog" } }, -- Mojo
	{ 55068, "P", 29726, 41133, "", "", { "A promotion or the store, outside the game" } }, -- Mr. Chilly
	{ 28739, "P", 16548, 23007, "", "", { "Quest: A Warden of the Alliance  +1 more" } }, -- Mr. Wiggles
	{ 43698, "P", 24389, 33818, "", "", { "Inside: Bag of Fishing Treasures 15%" } }, -- Muckbreath
	{ 62542, "P", 33219, 44980, "", "", { "Vendor: Doru Thunderhorn (Icecrown) for 40 Champion's Seal" } }, -- Mulgore Hatchling
	{ 63318, "P", 33578, 45180, "", "", { "A promotion or the store, outside the game" } }, -- Murkimus the Gladiator
	{ 75936, "P", 40721, 54857, "", "", { "A promotion or the store, outside the game" } }, -- Murkimus the Gladiator
	{ 24696, "P", 15186, 20371, "", "", { "A promotion or the store, outside the game" } }, -- Murky
	{ 51716, "P", 28470, 38628, "", "", { "Vendor: Grella (Terokkar Forest)", "Costs: 40g", "Needs: Exalted with Sha'tari Skyguard" } }, -- Nether Ray Fry
	{ 32298, "P", 18381, 25535, "", "", { "A promotion or the store, outside the game" } }, -- Netherwhelp
	{ 31047, "P", 17710, 24128, "", "", { "Made with: Jewelcrafting (370)", "Needs: Jewelcrafting 370" } }, -- Nightseye Panther
	{ 67417, "P", 35399, 48120, "", "", { "Vendor: Breanni (Dalaran)", "Costs: 50g" } }, -- Obsidian Hatchling
	{ 66846, "M", 35169, 47101, "H", "", { "Vendor: Zachariah Post (Tirisfal Glades)", "Costs: 10g" } }, -- Ochre Skeletal Warhorse
	{ 41513, "F", 23455, 32857, "", "", { "Quest: Onyxien the Onyx Netherwing Drake", "Vendor: Drake Dealer Hurlunk (Shadowmoon Valley)", "Costs: 200g" } }, -- Onyx Netherwing Drake
	{ 69395, "F", 36837, 49636, "", "", { "Drop: Onyxia (Onyxia's Lair: 10, 25) 2%" } }, -- Onyxian Drake
	{ 69002, "P", 36607, 49362, "", "", { "A promotion or the store, outside the game" } }, -- Onyxian Whelpling
	{ 10676, "P", 7382, 8487, "", "", { "Vendor: Donni Anthania (Elwynn Forest)", "Costs: 40s" } }, -- Orange Tabby Cat
	{ 63640, "M", 33409, 45595, "H", "", { "Vendor: Freka Bloodaxe (Icecrown) for 100 Champion's Seal" } }, -- Orgrimmar Wolf
	{ 17707, "P", 11325, 13583, "", "", { "Quest: Welcome!" } }, -- Panda Cub
	{ 69541, "P", 36911, 49665, "", "", { "A promotion or the store, outside the game" } }, -- Pandaren Monk
	{ 40634, "P", 23266, 32622, "", "", { "Quest: Back to the Orphanage" } }, -- Peanut
	{ 27570, "P", 16085, 22235, "", "", { "Vendor: Lovely Merchant (The Exodar) for 40 Love Token", "Inside: Pledge of Adoration: Undercity 2%  +8 more" } }, -- Peddlefeet
	{ 61357, "P", 32595, 44723, "", "", { "Vendor: Sairuk (Dragonblight)", "Vendor: Tanaika (Howling Fjord)", "Costs: 12g", "Needs: Exalted with The Kalu'ak" } }, -- Pengu
	{ 70613, "P", 37865, 49912, "", "", { "Achievement: Looking For Multitudes" } }, -- Perky Pug
	{ 15048, "P", 9656, 11825, "", "", { "Made with: Engineering (205)" } }, -- Pet Bombling
	{ 46599, "P", 26119, 35504, "", "", { "Drop: Kael'thas Sunstrider (Magisters' Terrace: heroic) 8%" } }, -- Phoenix Hatchling
	{ 44369, "P", 24753, 46707, "", "", { "Vendor: Belbi Quikswitch (Dun Morogh) for 100 Brewfest Prize Token", "Vendor: Blix Fixwidget (Durotar) for 100 Brewfest Prize Token", "Vendor: Larkin Thunderbrew (Ironforge) for 100 Brewfest Prize Token", "Vendor: Ray'ma (Orgrimmar) for 100 Brewfest Prize Token" } }, -- Pint-Sized Pink Pachyderm
	{ 472, "M", 307, 2414, "A", "", { "Vendor: Gregor MacVince (Dustwallow Marsh)", "Vendor: Katie Hunter (Elwynn Forest)", "Vendor: Merideth Carlson (Hillsbrad Foothills)", "Vendor: Unger Statforth (Wetlands)", "Costs: 1g" } }, -- Pinto
	{ 60021, "F", 32156, 44175, "", "", { "Achievement: Glory of the Raider (10, no longer given)" } }, -- Plagued Proto-Drake
	{ 61773, "P", 32818, 44810, "", "", { "Achievement: Pilgrim", "Achievement: Pilgrim" } }, -- Plump Turkey
	{ 28505, "P", 16456, 22781, "", "", { "Quest: Redeem iCoke Prize Voucher" } }, -- Poley
	{ 61350, "P", 32592, 44721, "", "", { "Inside: Cracked Egg 5%" } }, -- Proto-Drake Whelp
	{ 35711, "M", 20847, 29743, "A", "", { "Vendor: Torallius the Pack Handler (The Exodar)", "Costs: 1g" } }, -- Purple Elekk
	{ 35018, "M", 20217, 29222, "H", "", { "Vendor: Winaestra (Eversong Woods)", "Costs: 1g" } }, -- Purple Hawkstrider
	{ 41516, "F", 23458, 32860, "", "", { "Quest: Malfas the Purple Netherwing Drake", "Vendor: Drake Dealer Hurlunk (Shadowmoon Valley)", "Costs: 200g" } }, -- Purple Netherwing Drake
	{ 39801, "F", 22975, 32316, "", "", { "Vendor: Grella (Terokkar Forest)", "Costs: 200g", "Needs: Exalted with Sha'tari Skyguard" } }, -- Purple Riding Nether Ray
	{ 23246, "M", 14558, 18791, "H", "", { "Vendor: Zachariah Post (Tirisfal Glades)", "Costs: 10g" } }, -- Purple Skeletal Warhorse
	{ 66090, "M", 33840, 46815, "A", "", { "Vendor: Hiren Loresong (Icecrown) for 100 Champion's Seal", "Needs: Exalted with The Silver Covenant" } }, -- Quel'dorei Steed
	{ 67418, "P", 35397, 48122, "", "", { "Found in: Ravasaur Matriarch's Nest" } }, -- Ravasaur Hatchling
	{ 41252, "M", 23408, 32768, "", "", { "Drop: Anzu 0.9%" } }, -- Raven Lord
	{ 67419, "P", 35398, 48124, "", "", { "Found in: Razormaw Matriach's Nest" } }, -- Razormaw Hatchling
	{ 67420, "P", 35394, 48126, "", "", { "Drop: Razzashi Raptor (Zul'Gurub) 0.2%" } }, -- Razzashi Hatchling
	{ 61997, "F", 32944, 44842, "H", "", { "Achievement: Mountain o' Mounts" } }, -- Red Dragonhawk
	{ 36028, "P", 21064, 29956, "", "", { "Vendor: Jilanne (Eversong Woods)", "Costs: 50s" } }, -- Red Dragonhawk Hatchling
	{ 59570, "F", 31697, 43955, "", "", { "Vendor: Cielstrasza (Dragonblight)", "Costs: 2000g", "Needs: Exalted with The Wyrmrest Accord" } }, -- Red Drake
	{ 34795, "M", 19280, 28927, "H", "", { "Vendor: Winaestra (Eversong Woods)", "Costs: 1g" } }, -- Red Hawkstrider
	{ 10873, "M", 7739, 8563, "A", "", { "Vendor: Milli Featherwhistle (Dun Morogh)", "Costs: 1g" } }, -- Red Mechanostrider
	{ 35909, "P", 21009, 29902, "", "", { "Vendor: Dealer Rashaad (Netherstorm)", "Costs: 10g" } }, -- Red Moth
	{ 59961, "F", 31902, 44160, "", "", { "Achievement: Glory of the Hero" } }, -- Red Proto-Drake
	{ 26054, "M", 15716, 21321, "", "", { "Drop: Qiraji Mindslayer (Temple of Ahn'Qiraj) 2%", "Drop: Qiraji Lasher (Temple of Ahn'Qiraj) 2%  +8 more" } }, -- Red Qiraji Battle Tank
	{ 39800, "F", 22976, 32317, "", "", { "Vendor: Grella (Terokkar Forest)", "Costs: 200g", "Needs: Exalted with Sha'tari Skyguard" } }, -- Red Riding Nether Ray
	{ 17462, "M", 11153, 13331, "H", "", { "Vendor: Zachariah Post (Tirisfal Glades)", "Costs: 1g" } }, -- Red Skeletal Horse
	{ 22722, "M", 14331, 29470, "H", "", { "Vendor: Raider Bork (Orgrimmar) for 50,000 honor" } }, -- Red Skeletal Warhorse
	{ 67336, "F", 35362, 47840, "", "", { "Arena: a top team's reward at the end of a season (season 7)" } }, -- Relentless Gladiator's Frost Wyrm
	{ 42692, "M", 23966, 33189, "", "", { "Inside: Crudely Wrapped Gift 35%" } }, -- Rickety Magic Broom
	{ 30174, "M", 17266, 23720, "", "", { "Inside: Landro's Gift Box 0.5%" } }, -- Riding Turtle
	{ 17481, "M", 30542, 13335, "", "", { "Drop: Baron Rivendare (Stratholme) 1%" } }, -- Rivendare's Deathcharger
	{ 45125, "P", 25109, 34492, "", "", { "Trading card game" } }, -- Rocket Chicken
	{ 56121, "P", 34279, 42341, "", "", { "Made with: Jewelcrafting (400)", "Needs: Jewelcrafting 400" } }, -- Ruby Hare
	{ 26599, "P", 15944, 21769, "", "", { "Made with: Jewelcrafting (260)", "Needs: Jewelcrafting 260" } }, -- Ruby Serpent
	{ 63963, "F", 33904, 45802, "", "", { "Achievement: Glory of the Ulduar Raider (10 player)" } }, -- Rusted Proto-Drake
	{ 45890, "P", 25706, 34955, "", "", { "Midsummer Fire Festival: Ahune" } }, -- Scorchling
	{ 64731, "M", 34187, 46109, "", "", { "Fishing: pools in Northrend, very rarely" } }, -- Sea Turtle
	{ 63712, "P", 33810, 45606, "", "", { "Vendor: Samamba (Icecrown) for 40 Champion's Seal" } }, -- Sen'jin Fetish
	{ 10684, "P", 7389, 8495, "", "", { "Vendor: Dealer Rashaad (Netherstorm)", "Vendor: Narkk (Stranglethorn Vale)", "Costs: 40s" } }, -- Senegal
	{ 46784, "P", 26244, 35702, "", "", { "Made with: Jewelcrafting (375)", "Needs: Jewelcrafting 375" } }, -- Shadowsong Panther
	{ 66096, "P", 34724, 46820, "A", "", { "Vendor: Hiren Loresong (Icecrown) for 40 Champion's Seal", "Needs: Exalted with The Silver Covenant", "Vendor: Vasarin Redmorn (Icecrown) for 40 Champion's Seal" } }, -- Shimmering Wyrmling
	{ 10677, "P", 7380, 8490, "", "", { "Drop: Cookie (The Deadmines) 15%", "Vendor: Dealer Rashaad (Netherstorm)", "Costs: 60s" } }, -- Siamese Cat
	{ 66087, "F", 35147, 46813, "A", "", { "Vendor: Hiren Loresong (Icecrown) for 150 Champion's Seal", "Needs: Exalted with The Silver Covenant" } }, -- Silver Covenant Hippogryph
	{ 36029, "P", 21063, 29957, "", "", { "Vendor: Jilanne (Eversong Woods)", "Costs: 50s" } }, -- Silver Dragonhawk Hatchling
	{ 39802, "F", 22977, 32318, "", "", { "Vendor: Grella (Terokkar Forest)", "Costs: 200g", "Needs: Exalted with Sha'tari Skyguard" } }, -- Silver Riding Nether Ray
	{ 39317, "M", 22512, 31831, "H", "", { "Vendor: Provisioner Nasela (Nagrand)", "Costs: 70g", "Needs: Exalted with The Mag'har", "Vendor: Trader Narasu (Nagrand)" } }, -- Silver Riding Talbuk
	{ 10678, "P", 7381, 8488, "", "", { "Vendor: Donni Anthania (Elwynn Forest)", "Costs: 40s" } }, -- Silver Tabby Cat
	{ 34898, "M", 20152, 29104, "H", "", { "Vendor: Provisioner Nasela (Nagrand)", "Costs: 100g", "Needs: Exalted with The Mag'har", "Vendor: Trader Narasu (Nagrand)" } }, -- Silver War Talbuk
	{ 63642, "M", 33418, 45596, "H", "", { "Vendor: Trellis Morningsun (Icecrown) for 100 Champion's Seal" } }, -- Silvermoon Hawkstrider
	{ 42609, "P", 23909, 33154, "", "", { "Inside: Loot-Filled Pumpkin 11%  +3 more" } }, -- Sinister Squashling
	{ 16450, "P", 10598, 12529, "", "", { "Quest: En-Ay-Es-Tee-Why" } }, -- Smolderweb Hatchling
	{ 46425, "P", 26050, 35349, "", "", { "Inside: Bag of Fishing Treasures 15%" } }, -- Snarly
	{ 10711, "P", 7560, 8497, "", "", { "Vendor: Yarlyn Amberstill (Dun Morogh)", "Costs: 20s" } }, -- Snowshoe Rabbit
	{ 32240, "F", 18359, 25472, "A", "", { "Vendor: Brunn Flamebeard (Shadowmoon Valley)", "Vendor: Durgan Thunderbeak (Borean Tundra)", "Vendor: Grunda Bronzewing (Hellfire Peninsula)", "Vendor: Mei Francis (Dalaran)", "Costs: 50g" } }, -- Snowy Gryphon
	{ 42776, "M", 24003, 49283, "", "", { "Inside: Landro's Gift Box 0.3%" } }, -- Spectral Tiger
	{ 68810, "P", 36511, 49343, "", "", { "Trading card game" } }, -- Spectral Tiger Cub
	{ 28738, "P", 16547, 23002, "", "", { "Quest: A Warden of the Alliance  +1 more" } }, -- Speedy
	{ 48406, "P", 27217, 37297, "", "", { "A promotion or the store, outside the game" } }, -- Spirit of Competition
	{ 28871, "P", 16701, 23083, "", "", { "Quest: A Light in Dark Places", "Vendor: Midsummer Merchant (Silvermoon City) for 350 Burning Blossom", "Vendor: Midsummer Supplier (Stormwind City) for 350 Burning Blossom" } }, -- Spirit of Summer
	{ 10789, "M", 7687, 8632, "A", "", { "Vendor: Lelanai (Darnassus)", "Costs: 1g" } }, -- Spotted Frostsaber
	{ 61725, "P", 32791, 44794, "", "", { "Vendor: Noblegarden Merchant (Durotar) for 100 Noblegarden Chocolate", "Vendor: Noblegarden Vendor (Dun Morogh) for 100 Noblegarden Chocolate", "Inside: Brightly Colored Egg 0.4%" } }, -- Spring Rabbit
	{ 15067, "P", 9662, 11474, "", "", { "Drop: Sprite Darter 2%", "Quest: Becoming a Parent" } }, -- Sprite Darter Hatchling
	{ 40990, "P", 23274, 40653, "", "", { "Achievement: Shop Smart, Shop Pet...Smart" } }, -- Stinker
	{ 23510, "M", 14745, 19030, "A", "", { "Vendor: Thanthaldis Snowgleam (Alterac Mountains) for 50,000 honor" } }, -- Stormpike Battle Charger
	{ 63232, "M", 33297, 45125, "A", "", { "Vendor: Corporal Arthur Flew (Icecrown) for 100 Champion's Seal" } }, -- Stormwind Steed
	{ 62561, "P", 33226, 44983, "", "", { "Inside: Bag of Fishing Treasures 1%" } }, -- Strand Crawler
	{ 66847, "M", 35168, 47100, "A", "", { "Vendor: Lelanai (Darnassus)", "Costs: 1g" } }, -- Striped Dawnsaber
	{ 8394, "M", 6074, 8631, "A", "", { "Vendor: Lelanai (Darnassus)", "Costs: 1g" } }, -- Striped Frostsaber
	{ 10793, "M", 7690, 8629, "A", "", { "Vendor: Lelanai (Darnassus)", "Costs: 1g" } }, -- Striped Nightsaber
	{ 17567, "P", 11236, 12185, "", "", { "Quest: Avast Ye, Admiral!" } }, -- Summon Blood Parrot
	{ 34767, "M", 20030, 0, "H", "PALADIN", { "Class: Paladin, level 40" } }, -- Summon Charger
	{ 51149, "P", 28267, 38506, "", "", { "Drop: Don Carlos (Old Hillsbrad Foothills: heroic)" } }, -- Summon Coyote Spirit
	{ 34769, "M", 20029, 0, "H", "PALADIN", { "Class: Paladin, level 20" } }, -- Summon Warhorse
	{ 39242, "P", 22484, 31815, "", "", { "Drop: Warp Chaser 70%" } }, -- Summon Zeppit
	{ 66088, "F", 35148, 46814, "H", "", { "Vendor: Vasarin Redmorn (Icecrown) for 150 Champion's Seal", "Needs: Exalted with The Sunreavers" } }, -- Sunreaver Dragonhawk
	{ 66091, "M", 33841, 46816, "H", "", { "Vendor: Vasarin Redmorn (Icecrown) for 100 Champion's Seal", "Needs: Exalted with The Sunreavers" } }, -- Sunreaver Hawkstrider
	{ 68057, "M", 35808, 49044, "A", "", { "Found in: Argent Crusade Tribute Chest" } }, -- Swift Alliance Steed
	{ 32242, "F", 18406, 25473, "A", "", { "Vendor: Brunn Flamebeard (Shadowmoon Valley)", "Vendor: Durgan Thunderbeak (Borean Tundra)", "Vendor: Grunda Bronzewing (Hellfire Peninsula)", "Vendor: Mei Francis (Dalaran)", "Costs: 100g" } }, -- Swift Blue Gryphon
	{ 23241, "M", 14545, 18788, "H", "", { "Quest: Ivory Raptor Replacement  +1 more", "Vendor: Zjolnir (Durotar)", "Costs: 10g" } }, -- Swift Blue Raptor
	{ 43900, "M", 24368, 33977, "", "", { "Vendor: Driz Tumblequick (Durotar)", "Vendor: Pol Amberstill (Dun Morogh)", "Inside: Keg-Shaped Treasure Chest 4%", "Costs: 100g" } }, -- Swift Brewfest Ram
	{ 23238, "M", 14546, 18786, "A", "", { "Quest: Black Ram Exchange  +1 more", "Vendor: Veron Amberstill (Dun Morogh)", "Costs: 10g" } }, -- Swift Brown Ram
	{ 23229, "M", 14561, 18777, "A", "", { "Quest: Palomino Exchange  +1 more", "Vendor: Gregor MacVince (Dustwallow Marsh)", "Vendor: Katie Hunter (Elwynn Forest)", "Vendor: Merideth Carlson (Hillsbrad Foothills)", "Costs: 10g" } }, -- Swift Brown Steed
	{ 23250, "M", 14540, 18796, "H", "", { "Quest: Wolf Swapping - Arctic Wolf  +1 more", "Vendor: Ogunaro Wolfrunner (Orgrimmar)", "Costs: 10g" } }, -- Swift Brown Wolf
	{ 65646, "M", 34555, 46749, "H", "", { "Vendor: Freka Bloodaxe (Icecrown) for 5 Champion's Seal" } }, -- Swift Burgundy Wolf
	{ 42668, "F", 30305, 33182, "", "", { "Hallow's End: from the Headless Horseman (while the feast lasts)" } }, -- Swift Flying Broom
	{ 23221, "M", 14556, 18766, "A", "", { "Quest: Frostsaber Replacement  +1 more", "Vendor: Lelanai (Darnassus)", "Costs: 10g" } }, -- Swift Frostsaber
	{ 23239, "M", 14548, 18787, "A", "", { "Quest: Black Ram Exchange  +1 more", "Vendor: Veron Amberstill (Dun Morogh)", "Costs: 10g" } }, -- Swift Gray Ram
	{ 65640, "M", 34557, 46752, "A", "", { "Vendor: Corporal Arthur Flew (Icecrown) for 5 Champion's Seal" } }, -- Swift Gray Steed
	{ 23252, "M", 14541, 18798, "H", "", { "Quest: Wolf Swapping - Arctic Wolf  +1 more", "Vendor: Ogunaro Wolfrunner (Orgrimmar)", "Costs: 10g" } }, -- Swift Gray Wolf
	{ 32290, "F", 18375, 25528, "A", "", { "Vendor: Brunn Flamebeard (Shadowmoon Valley)", "Vendor: Durgan Thunderbeak (Borean Tundra)", "Vendor: Grunda Bronzewing (Hellfire Peninsula)", "Vendor: Mei Francis (Dalaran)", "Costs: 100g" } }, -- Swift Green Gryphon
	{ 35025, "M", 20224, 29223, "H", "", { "Vendor: Winaestra (Eversong Woods)", "Costs: 10g" } }, -- Swift Green Hawkstrider
	{ 23225, "M", 14553, 18772, "A", "", { "Quest: Icy Blue Mechanostrider Replacement  +1 more", "Vendor: Milli Featherwhistle (Dun Morogh)", "Costs: 10g" } }, -- Swift Green Mechanostrider
	{ 32295, "F", 18378, 25531, "H", "", { "Vendor: Bana Wildmane (Hellfire Peninsula)", "Vendor: Dama Wildmane (Shadowmoon Valley)", "Vendor: Mei Francis (Dalaran)", "Vendor: Tohfo Skyhoof (Borean Tundra)", "Costs: 100g" } }, -- Swift Green Wind Rider
	{ 68056, "M", 35809, 49046, "H", "", { "Found in: Argent Crusade Tribute Chest" } }, -- Swift Horde Wolf
	{ 23219, "M", 14555, 18767, "A", "", { "Quest: Frostsaber Replacement  +1 more", "Vendor: Lelanai (Darnassus)", "Costs: 10g" } }, -- Swift Mistsaber
	{ 65638, "M", 34550, 46744, "A", "", { "Vendor: Rook Hawkfist (Icecrown) for 5 Champion's Seal" } }, -- Swift Moonsaber
	{ 37015, "F", 21510, 30609, "", "", { "Arena: a top team's reward at the end of a season (season 1)" } }, -- Swift Nether Drake
	{ 23242, "M", 14543, 18789, "H", "", { "Quest: Ivory Raptor Replacement  +1 more", "Vendor: Zjolnir (Durotar)", "Costs: 10g" } }, -- Swift Olive Raptor
	{ 23243, "M", 14544, 18790, "H", "", { "Quest: Ivory Raptor Replacement  +1 more", "Vendor: Zjolnir (Durotar)", "Costs: 10g" } }, -- Swift Orange Raptor
	{ 23227, "M", 14559, 18776, "A", "", { "Quest: Palomino Exchange  +1 more", "Vendor: Gregor MacVince (Dustwallow Marsh)", "Vendor: Katie Hunter (Elwynn Forest)", "Vendor: Merideth Carlson (Hillsbrad Foothills)", "Costs: 10g" } }, -- Swift Palomino
	{ 33660, "M", 19281, 28936, "H", "", { "Vendor: Winaestra (Eversong Woods)", "Costs: 10g" } }, -- Swift Pink Hawkstrider
	{ 32292, "F", 18362, 25529, "A", "", { "Vendor: Brunn Flamebeard (Shadowmoon Valley)", "Vendor: Durgan Thunderbeak (Borean Tundra)", "Vendor: Grunda Bronzewing (Hellfire Peninsula)", "Vendor: Mei Francis (Dalaran)", "Costs: 100g" } }, -- Swift Purple Gryphon
	{ 35027, "M", 20223, 29224, "H", "", { "Vendor: Winaestra (Eversong Woods)", "Costs: 10g" } }, -- Swift Purple Hawkstrider
	{ 65644, "M", 34549, 46743, "H", "", { "Vendor: Samamba (Icecrown) for 5 Champion's Seal" } }, -- Swift Purple Raptor
	{ 32297, "F", 18379, 25533, "H", "", { "Vendor: Bana Wildmane (Hellfire Peninsula)", "Vendor: Dama Wildmane (Shadowmoon Valley)", "Vendor: Mei Francis (Dalaran)", "Vendor: Tohfo Skyhoof (Borean Tundra)", "Costs: 100g" } }, -- Swift Purple Wind Rider
	{ 24242, "M", 15090, 19872, "", "", { "Drop: Bloodlord Mandokir (Zul'Gurub) 2%" } }, -- Swift Razzashi Raptor
	{ 32289, "F", 18376, 25527, "A", "", { "Vendor: Brunn Flamebeard (Shadowmoon Valley)", "Vendor: Durgan Thunderbeak (Borean Tundra)", "Vendor: Grunda Bronzewing (Hellfire Peninsula)", "Vendor: Mei Francis (Dalaran)", "Costs: 100g" } }, -- Swift Red Gryphon
	{ 65639, "M", 34556, 46751, "H", "", { "Vendor: Trellis Morningsun (Icecrown) for 5 Champion's Seal" } }, -- Swift Red Hawkstrider
	{ 32246, "F", 18377, 25477, "H", "", { "Vendor: Bana Wildmane (Hellfire Peninsula)", "Vendor: Dama Wildmane (Shadowmoon Valley)", "Vendor: Mei Francis (Dalaran)", "Vendor: Tohfo Skyhoof (Borean Tundra)", "Costs: 100g" } }, -- Swift Red Wind Rider
	{ 42777, "M", 24004, 49284, "", "", { "Inside: Landro's Gift Box 0.3%" } }, -- Swift Spectral Tiger
	{ 23338, "M", 14602, 18902, "A", "", { "Quest: Frostsaber Replacement  +1 more", "Vendor: Lelanai (Darnassus)", "Costs: 10g" } }, -- Swift Stormsaber
	{ 23251, "M", 14539, 18797, "H", "", { "Quest: Wolf Swapping - Arctic Wolf  +1 more", "Vendor: Ogunaro Wolfrunner (Orgrimmar)", "Costs: 10g" } }, -- Swift Timber Wolf
	{ 65643, "M", 34554, 46748, "A", "", { "Vendor: Derrick Brindlebeard (Icecrown) for 5 Champion's Seal" } }, -- Swift Violet Ram
	{ 35028, "M", 20225, 34129, "H", "", { "Vendor: Raider Bork (Orgrimmar) for 50,000 honor" } }, -- Swift Warstrider
	{ 46628, "M", 26131, 35513, "", "", { "Drop: Kael'thas Sunstrider (Magisters' Terrace: heroic) 5%" } }, -- Swift White Hawkstrider
	{ 23223, "M", 14552, 18773, "A", "", { "Quest: Icy Blue Mechanostrider Replacement  +1 more", "Vendor: Milli Featherwhistle (Dun Morogh)", "Costs: 10g" } }, -- Swift White Mechanostrider
	{ 23240, "M", 14547, 18785, "A", "", { "Quest: Black Ram Exchange  +1 more", "Vendor: Veron Amberstill (Dun Morogh)", "Costs: 10g" } }, -- Swift White Ram
	{ 23228, "M", 14560, 18778, "A", "", { "Quest: Palomino Exchange  +1 more", "Vendor: Gregor MacVince (Dustwallow Marsh)", "Vendor: Katie Hunter (Elwynn Forest)", "Vendor: Merideth Carlson (Hillsbrad Foothills)", "Costs: 10g" } }, -- Swift White Steed
	{ 23222, "M", 14551, 18774, "A", "", { "Quest: Icy Blue Mechanostrider Replacement  +1 more", "Vendor: Milli Featherwhistle (Dun Morogh)", "Costs: 10g" } }, -- Swift Yellow Mechanostrider
	{ 32296, "F", 18380, 25532, "H", "", { "Vendor: Bana Wildmane (Hellfire Peninsula)", "Vendor: Dama Wildmane (Shadowmoon Valley)", "Vendor: Mei Francis (Dalaran)", "Vendor: Tohfo Skyhoof (Borean Tundra)", "Costs: 100g" } }, -- Swift Yellow Wind Rider
	{ 49322, "M", 27684, 37719, "", "", { "Recruit-a-Friend" } }, -- Swift Zhevra
	{ 24252, "M", 15104, 19902, "", "", { "Drop: High Priest Thekal (Zul'Gurub) 2%" } }, -- Swift Zulian Tiger
	{ 39318, "M", 22513, 31833, "H", "", { "Vendor: Provisioner Nasela (Nagrand)", "Costs: 70g", "Needs: Exalted with The Mag'har", "Vendor: Trader Narasu (Nagrand)" } }, -- Tan Riding Talbuk
	{ 34899, "M", 20150, 29105, "H", "", { "Vendor: Provisioner Nasela (Nagrand)", "Costs: 100g", "Needs: Exalted with The Mag'har", "Vendor: Trader Narasu (Nagrand)" } }, -- Tan War Talbuk
	{ 32243, "F", 18363, 25474, "H", "", { "Vendor: Bana Wildmane (Hellfire Peninsula)", "Vendor: Dama Wildmane (Shadowmoon Valley)", "Vendor: Mei Francis (Dalaran)", "Vendor: Tohfo Skyhoof (Borean Tundra)", "Costs: 50g" } }, -- Tawny Wind Rider
	{ 62491, "P", 33188, 44965, "", "", { "Vendor: Rook Hawkfist (Icecrown) for 40 Champion's Seal" } }, -- Teldrassil Sproutling
	{ 28487, "P", 16445, 22780, "", "", { "Quest: Redeem iCoke Prize Voucher" } }, -- Terky
	{ 63641, "M", 33300, 45592, "H", "", { "Vendor: Doru Thunderhorn (Icecrown) for 100 Champion's Seal" } }, -- Thunder Bluff Kodo
	{ 61348, "P", 32589, 39896, "", "", { "Inside: Cracked Egg 20%" } }, -- Tickbird Hatchling
	{ 580, "M", 358, 1132, "H", "", { "Vendor: Ogunaro Wolfrunner (Orgrimmar)", "Costs: 1g" } }, -- Timber Wolf
	{ 60002, "F", 32153, 44168, "", "", { "Drop: Time-Lost Proto Drake" } }, -- Time-Lost Proto-Drake
	{ 26045, "P", 15710, 21309, "", "", { "Inside: Gaily Wrapped Present 25%" } }, -- Tiny Snowman
	{ 45082, "P", 25062, 34478, "", "", { "Vendor: Mycah (Zangarmarsh) for 30 Glowcap", "Needs: Exalted with Sporeggar" } }, -- Tiny Sporebat
	{ 62510, "P", 33197, 44971, "", "", { "Vendor: Eliza Killian (Icecrown) for 40 Champion's Seal" } }, -- Tirisfal Batling
	{ 43697, "P", 24388, 33816, "", "", { "Inside: Bag of Fishing Treasures 15%" } }, -- Toothy
	{ 71840, "P", 38374, 50446, "", "", { "Inside: Heart-Shaped Box 6%" } }, -- Toxic Wasteling
	{ 26010, "P", 15699, 21277, "", "", { "Made with: Engineering" } }, -- Tranquil Mechanical Yeti
	{ 61425, "M", 32633, 44235, "A", "", { "Vendor: Mei Francis (Dalaran)", "Costs: 20000g" } }, -- Traveler's Tundra Mammoth
	{ 61447, "M", 32640, 44234, "H", "", { "Vendor: Mei Francis (Dalaran)", "Costs: 20000g" } }, -- Traveler's Tundra Mammoth
	{ 10704, "P", 7549, 11026, "", "", { "Vendor: Flik (Shattrath City)", "Costs: 1g" } }, -- Tree Frog
	{ 26581, "P", 15927, 21760, "", "", { "Made with: Jewelcrafting (225)", "Needs: Jewelcrafting 225" } }, -- Truesilver Crab
	{ 44151, "F", 24654, 34061, "", "", { "Made with: Engineering (375)", "Needs: Engineering 375" } }, -- Turbo-Charged Flying Machine
	{ 65642, "M", 34553, 46747, "A", "", { "Vendor: Rillie Spindlenut (Icecrown) for 5 Champion's Seal" } }, -- Turbostrider
	{ 10796, "M", 7707, 8591, "H", "", { "Vendor: Zjolnir (Durotar)", "Costs: 1g" } }, -- Turquoise Raptor
	{ 68767, "P", 36482, 49287, "", "", { "Trading card game" } }, -- Tuskarr Kite
	{ 59571, "F", 31698, 43954, "", "", { "Drop: Sartharion (The Obsidian Sanctum: 25)" } }, -- Twilight Drake
	{ 17454, "M", 10180, 13322, "A", "", { "Vendor: Milli Featherwhistle (Dun Morogh)", "Costs: 1g" } }, -- Unpainted Mechanostrider
	{ 51851, "P", 28513, 38658, "", "", { "Drop: Prince Tenris Mirkblood (Karazhan)" } }, -- Vampiric Batling
	{ 49193, "F", 27637, 37676, "", "", { "Arena: a top team's reward at the end of a season (season 3)" } }, -- Vengeful Nether Drake
	{ 64659, "M", 34156, 46102, "H", "", { "Quest: Gearing Up To Ride  +1 more" } }, -- Venomhide Ravasaur
	{ 41517, "F", 23457, 32861, "", "", { "Quest: Zoya the Veridian Netherwing Drake", "Vendor: Drake Dealer Hurlunk (Shadowmoon Valley)", "Costs: 200g" } }, -- Veridian Netherwing Drake
	{ 41518, "F", 23459, 32862, "", "", { "Quest: Voranaku the Violet Netherwing Drake", "Vendor: Drake Dealer Hurlunk (Shadowmoon Valley)", "Costs: 200g" } }, -- Violet Netherwing Drake
	{ 60024, "F", 32157, 44177, "", "", { "Achievement: What A Long, Strange Trip It's Been", "Achievement: What A Long, Strange Trip It's Been" } }, -- Violet Proto-Drake
	{ 10799, "M", 7708, 8592, "H", "", { "Vendor: Zjolnir (Durotar)", "Costs: 1g" } }, -- Violet Raptor
	{ 65682, "P", 34587, 46767, "", "", { "A promotion or the store, outside the game" } }, -- Warbot
	{ 13819, "M", 9158, 0, "A", "PALADIN", { "Class: Paladin, level 20" } }, -- Warhorse
	{ 13548, "P", 30379, 11110, "", "", { "Found in: Farm Chicken Egg" } }, -- Westfall Chicken
	{ 28740, "P", 16549, 23015, "", "", { "Quest: A Warden of the Alliance  +1 more" } }, -- Whiskers the Rat
	{ 10679, "P", 7386, 8489, "", "", { "Vendor: Lil Timmy (Stormwind City)", "Costs: 60s" } }, -- White Kitten
	{ 64657, "M", 34155, 46100, "H", "", { "Vendor: Harb Clawhoof (Mulgore)", "Costs: 1g" } }, -- White Kodo
	{ 35911, "P", 21018, 29904, "", "", { "Vendor: Sixx (The Exodar)", "Costs: 50s" } }, -- White Moth
	{ 54753, "M", 29596, 43962, "", "", { "Inside: Hyldnir Spoils 1%" } }, -- White Polar Bear
	{ 6898, "M", 4777, 5873, "A", "", { "Vendor: Veron Amberstill (Dun Morogh)", "Costs: 1g" } }, -- White Ram
	{ 39319, "M", 22514, 31835, "H", "", { "Vendor: Provisioner Nasela (Nagrand)", "Costs: 70g", "Needs: Exalted with The Mag'har", "Vendor: Trader Narasu (Nagrand)" } }, -- White Riding Talbuk
	{ 65645, "M", 34552, 46746, "H", "", { "Vendor: Eliza Killian (Icecrown) for 5 Champion's Seal" } }, -- White Skeletal Warhorse
	{ 61349, "P", 32590, 39899, "", "", { "Inside: Cracked Egg 20%" } }, -- White Tickbird Hatchling
	{ 34897, "M", 20151, 29103, "H", "", { "Vendor: Provisioner Nasela (Nagrand)", "Costs: 100g", "Needs: Exalted with The Mag'har", "Vendor: Trader Narasu (Nagrand)" } }, -- White War Talbuk
	{ 40613, "P", 23231, 32617, "", "", { "Quest: Back to the Orphanage" } }, -- Willy
	{ 69536, "P", 36909, 49663, "", "", { "A promotion or the store, outside the game" } }, -- Wind Rider Cub
	{ 54729, "M", 29582, 40775, "", "DEATHKNIGHT", { "Vendor: Dread Commander Thalanor (Eastern Plaguelands)", "Costs: 1000g" } }, -- Winged Steed of the Ebon Blade
	{ 26529, "P", 15706, 21308, "", "", { "Inside: Gaily Wrapped Present 25%" } }, -- Winter Reindeer
	{ 26541, "P", 15705, 21305, "", "", { "Inside: Gaily Wrapped Present 25%" } }, -- Winter's Little Helper
	{ 17229, "M", 11021, 13086, "A", "", { "Vendor: Rivern Frostwind (Winterspring)", "Costs: 100g" } }, -- Winterspring Frostsaber
	{ 39709, "P", 22943, 32233, "", "", { "Quest: Catch the Wild Wolpertinger!", "Vendor: Belbi Quikswitch (Dun Morogh)", "Vendor: Blix Fixwidget (Durotar)", "Vendor: Larkin Thunderbrew (Ironforge)", "Vendor: Ray'ma (Orgrimmar)", "Costs: 50s" } }, -- Wolpertinger
	{ 10703, "P", 7550, 11027, "", "", { "Vendor: Flik (Shattrath City)", "Costs: 1g" } }, -- Wood Frog
	{ 59791, "M", 31851, 44230, "A", "", { "Vendor: Mei Francis (Dalaran) for 200 Emblem of Heroism" } }, -- Wooly Mammoth
	{ 59793, "M", 31852, 44231, "H", "", { "Vendor: Mei Francis (Dalaran) for 200 Emblem of Heroism" } }, -- Wooly Mammoth
	{ 74918, "M", 40191, 54068, "", "", { "Trading card game" } }, -- Wooly White Rhino
	{ 15999, "P", 10259, 12264, "", "", { "Quest: Kibler's Exotic Pets" } }, -- Worg Pup
	{ 71810, "F", 38361, 50435, "", "", { "Arena: a top team's reward at the end of a season (season 8)" } }, -- Wrathful Gladiator's Frost Wyrm
	{ 46197, "F", 26192, 49285, "", "", { "Inside: Landro's Gift Box 0.1%" } }, -- X-51 Nether-Rocket
	{ 46199, "F", 26164, 49286, "", "", { "Inside: Landro's Gift Box 0.3%" } }, -- X-51 Nether-Rocket X-TREME
	{ 75973, "M", 40725, 54860, "", "", { "Recruit-a-Friend" } }, -- X-53 Touring Rocket
	{ 35910, "P", 21008, 29903, "", "", { "Vendor: Sixx (The Exodar)", "Costs: 50s" } }, -- Yellow Moth
	{ 26055, "M", 15714, 21324, "", "", { "Drop: Qiraji Mindslayer (Temple of Ahn'Qiraj) 18%", "Drop: Qiraji Slayer (Temple of Ahn'Qiraj) 18%  +8 more" } }, -- Yellow Qiraji Battle Tank
	{ 17709, "P", 11327, 13582, "", "", { "Quest: Welcome!" } }, -- Zergling
}
-- what each dungeon asks at its door on this server: { name, map, difficulty, level, item level, { { kind, number, side, leader only } } }
-- kind: a achievement, q quest, i item to carry
D.doors = {
	{ "Shadowfang Keep", 33, 0, 14, 0, {  } },
	{ "The Stockade", 34, 0, 15, 0, {  } },
	{ "The Deadmines", 36, 0, 10, 0, {  } },
	{ "Wailing Caverns", 43, 0, 10, 0, {  } },
	{ "Razorfen Kraul", 47, 0, 17, 0, {  } },
	{ "Blackfathom Deeps", 48, 0, 19, 0, {  } },
	{ "Uldaman", 70, 0, 30, 0, {  } },
	{ "Gnomeregan", 90, 0, 15, 0, {  } },
	{ "Sunken Temple", 109, 0, 35, 0, {  } },
	{ "Razorfen Downs", 129, 0, 25, 0, {  } },
	{ "Scarlet Monastery", 189, 0, 20, 0, {  } },
	{ "Zul'Farrak", 209, 0, 35, 0, {  } },
	{ "Blackrock Spire", 229, 0, 45, 0, {  } },
	{ "Blackrock Depths", 230, 0, 40, 0, {  } },
	{ "Onyxia's Lair", 249, 0, 80, 0, {  } },
	{ "Onyxia's Lair", 249, 1, 80, 0, {  } },
	{ "The Black Morass", 269, 0, 66, 0, { { "q", 10285, "", 0 } } },
	{ "The Black Morass", 269, 1, 70, 0, { { "i", 30635, "", 0 }, { "q", 10285, "", 1 } } },
	{ "Scholomance", 289, 0, 45, 0, {  } },
	{ "Zul'Gurub", 309, 0, 50, 0, {  } },
	{ "Stratholme", 329, 0, 45, 0, {  } },
	{ "Maraudon", 349, 0, 30, 0, {  } },
	{ "Ragefire Chasm", 389, 0, 8, 0, {  } },
	{ "Molten Core", 409, 0, 50, 0, {  } },
	{ "Dire Maul", 429, 0, 45, 0, {  } },
	{ "Blackwing Lair", 469, 0, 60, 0, {  } },
	{ "Ruins of Ahn'Qiraj", 509, 0, 50, 0, {  } },
	{ "Temple of Ahn'Qiraj", 531, 0, 50, 0, {  } },
	{ "Karazhan", 532, 0, 68, 0, {  } },
	{ "Naxxramas", 533, 0, 80, 0, {  } },
	{ "Naxxramas", 533, 1, 80, 0, {  } },
	{ "Hyjal Summit", 534, 0, 70, 0, {  } },
	{ "The Shattered Halls", 540, 0, 55, 0, {  } },
	{ "The Shattered Halls", 540, 1, 70, 0, { { "i", 30622, "A", 0 }, { "i", 30637, "H", 0 } } },
	{ "The Blood Furnace", 542, 0, 55, 0, {  } },
	{ "The Blood Furnace", 542, 1, 70, 0, { { "i", 30622, "A", 0 }, { "i", 30637, "H", 0 } } },
	{ "Hellfire Ramparts", 543, 0, 55, 0, {  } },
	{ "Hellfire Ramparts", 543, 1, 70, 0, { { "i", 30622, "A", 0 }, { "i", 30637, "H", 0 } } },
	{ "Magtheridon's Lair", 544, 0, 65, 0, {  } },
	{ "The Steamvault", 545, 0, 55, 0, {  } },
	{ "The Steamvault", 545, 1, 70, 0, { { "i", 30623, "", 0 } } },
	{ "The Underbog", 546, 0, 55, 0, {  } },
	{ "The Underbog", 546, 1, 70, 0, { { "i", 30623, "", 0 } } },
	{ "The Slave Pens", 547, 0, 55, 0, {  } },
	{ "The Slave Pens", 547, 1, 70, 0, { { "i", 30623, "", 0 } } },
	{ "Serpentshrine Cavern", 548, 0, 68, 0, {  } },
	{ "The Eye", 550, 0, 70, 0, {  } },
	{ "The Arcatraz", 552, 0, 68, 0, {  } },
	{ "The Arcatraz", 552, 1, 70, 0, { { "i", 30634, "", 0 } } },
	{ "The Botanica", 553, 0, 67, 0, {  } },
	{ "The Botanica", 553, 1, 70, 0, { { "i", 30634, "", 0 } } },
	{ "The Mechanar", 554, 0, 67, 0, {  } },
	{ "The Mechanar", 554, 1, 70, 0, { { "i", 30634, "", 0 } } },
	{ "Shadow Labyrinth", 555, 0, 65, 0, {  } },
	{ "Shadow Labyrinth", 555, 1, 70, 0, { { "i", 30633, "", 0 } } },
	{ "Sethekk Halls", 556, 0, 55, 0, {  } },
	{ "Sethekk Halls", 556, 1, 70, 0, { { "i", 30633, "", 0 } } },
	{ "Mana-Tombs", 557, 0, 55, 0, {  } },
	{ "Mana-Tombs", 557, 1, 70, 0, { { "i", 30633, "", 0 } } },
	{ "Auchenai Crypts", 558, 0, 55, 0, {  } },
	{ "Auchenai Crypts", 558, 1, 70, 0, { { "i", 30633, "", 0 } } },
	{ "Old Hillsbrad Foothills", 560, 0, 64, 0, { { "q", 10277, "", 0 } } },
	{ "Old Hillsbrad Foothills", 560, 1, 70, 0, { { "i", 30635, "", 0 }, { "q", 10277, "", 0 } } },
	{ "Black Temple", 564, 0, 70, 0, {  } },
	{ "Gruul's Lair", 565, 0, 70, 0, {  } },
	{ "Zul'Aman", 568, 0, 70, 0, {  } },
	{ "Utgarde Keep", 574, 0, 65, 0, {  } },
	{ "Utgarde Keep", 574, 1, 80, 180, {  } },
	{ "Utgarde Pinnacle", 575, 0, 75, 0, {  } },
	{ "Utgarde Pinnacle", 575, 1, 80, 180, {  } },
	{ "The Nexus", 576, 0, 66, 0, {  } },
	{ "The Nexus", 576, 1, 80, 180, {  } },
	{ "The Oculus", 578, 0, 75, 0, {  } },
	{ "The Oculus", 578, 1, 80, 180, {  } },
	{ "Sunwell Plateau", 580, 0, 70, 0, {  } },
	{ "Magisters' Terrace", 585, 0, 65, 0, {  } },
	{ "Magisters' Terrace", 585, 1, 70, 0, { { "q", 11492, "", 0 } } },
	{ "The Culling of Stratholme", 595, 0, 75, 0, {  } },
	{ "The Culling of Stratholme", 595, 1, 80, 180, {  } },
	{ "Halls of Stone", 599, 0, 72, 0, {  } },
	{ "Halls of Stone", 599, 1, 80, 180, {  } },
	{ "Drak'Tharon Keep", 600, 0, 69, 0, {  } },
	{ "Drak'Tharon Keep", 600, 1, 80, 180, {  } },
	{ "Azjol-Nerub", 601, 0, 67, 0, {  } },
	{ "Azjol-Nerub", 601, 1, 80, 180, {  } },
	{ "Halls of Lightning", 602, 0, 75, 0, {  } },
	{ "Halls of Lightning", 602, 1, 80, 180, {  } },
	{ "Ulduar", 603, 0, 80, 0, {  } },
	{ "Ulduar", 603, 1, 80, 0, {  } },
	{ "Gundrak", 604, 0, 71, 0, {  } },
	{ "Gundrak", 604, 1, 80, 180, {  } },
	{ "The Violet Hold", 608, 0, 70, 0, {  } },
	{ "The Violet Hold", 608, 1, 80, 180, {  } },
	{ "The Obsidian Sanctum", 615, 0, 80, 0, {  } },
	{ "The Obsidian Sanctum", 615, 1, 80, 0, {  } },
	{ "The Eye of Eternity", 616, 0, 80, 0, {  } },
	{ "The Eye of Eternity", 616, 1, 80, 0, {  } },
	{ "Ahn'kahet", 619, 0, 68, 0, {  } },
	{ "Ahn'kahet", 619, 1, 80, 180, {  } },
	{ "Vault of Archavon", 624, 0, 80, 0, {  } },
	{ "Vault of Archavon", 624, 1, 80, 0, {  } },
	{ "Icecrown Citadel", 631, 0, 80, 0, {  } },
	{ "Icecrown Citadel", 631, 1, 80, 0, {  } },
	{ "Icecrown Citadel", 631, 2, 80, 0, { { "a", 4530, "", 0 } } },
	{ "Icecrown Citadel", 631, 3, 80, 0, { { "a", 4597, "", 0 } } },
	{ "The Forge of Souls", 632, 0, 75, 180, {  } },
	{ "The Forge of Souls", 632, 1, 80, 200, {  } },
	{ "Trial of the Crusader", 649, 0, 80, 0, {  } },
	{ "Trial of the Crusader", 649, 1, 80, 0, {  } },
	{ "Trial of the Crusader", 649, 2, 80, 0, { { "a", 3917, "", 0 } } },
	{ "Trial of the Crusader", 649, 3, 80, 0, { { "a", 3916, "", 0 } } },
	{ "Trial of the Champion", 650, 0, 75, 180, {  } },
	{ "Trial of the Champion", 650, 1, 80, 200, {  } },
	{ "Pit of Saron", 658, 0, 78, 180, { { "q", 24499, "A", 0 }, { "q", 24511, "H", 0 } } },
	{ "Pit of Saron", 658, 1, 80, 200, { { "q", 24499, "A", 0 }, { "q", 24511, "H", 0 } } },
	{ "Halls of Reflection", 668, 0, 78, 180, { { "q", 24710, "A", 0 }, { "q", 24712, "H", 0 } } },
	{ "Halls of Reflection", 668, 1, 80, 219, { { "q", 24710, "A", 0 }, { "q", 24712, "H", 0 } } },
	{ "The Ruby Sanctum", 724, 0, 80, 0, {  } },
	{ "The Ruby Sanctum", 724, 1, 80, 0, {  } },
	{ "The Ruby Sanctum", 724, 2, 80, 0, {  } },
	{ "The Ruby Sanctum", 724, 3, 80, 0, {  } },
}
-- keys and passes: { place, kind (i item, q quest), number, what for }
D.keys = {
	{ "Blackrock Depths", "i", 11000, "Opens the gates inside." }, -- Shadowforge Key
	{ "Blackrock Spire (upper half)", "i", 12344, "Opens the door to the upper half." }, -- Seal of Ascension
	{ "Scholomance", "i", 13704, "Opens the front door." }, -- Skeleton Key
	{ "Stratholme", "i", 12382, "Opens the city gate at the back." }, -- Key to the City
	{ "Dire Maul", "i", 18249, "Opens the west and north wings." }, -- Crescent Key
	{ "Scarlet Monastery", "i", 7146, "Opens the Armory and the Cathedral." }, -- The Scarlet Key
	{ "Gnomeregan", "i", 6893, "Opens the workshop door at the back." }, -- Workshop Key
	{ "Searing Gorge", "i", 5396, "Opens the gate to Loch Modan." }, -- Key to Searing Gorge
	{ "Karazhan", "i", 24490, "Opens the doors inside." }, -- The Master's Key
	{ "The Shattered Halls", "i", 28395, "Opens the front door." }, -- Shattered Halls Key
	{ "The Arcatraz", "i", 31084, "Opens the front door." }, -- Key to the Arcatraz
	{ "The Eye of Eternity (10)", "i", 44582, "Starts the fight with Malygos." }, -- Key to the Focusing Iris
	{ "The Eye of Eternity (25)", "i", 44581, "Starts the fight with Malygos." }, -- Heroic Key to the Focusing Iris
	{ "Ulduar (10)", "i", 45796, "Opens the Celestial Planetarium: Algalon." }, -- Celestial Planetarium Key
	{ "Ulduar (25)", "i", 45798, "Opens the Celestial Planetarium: Algalon." }, -- Heroic Celestial Planetarium Key
	{ "Molten Core", "q", 7848, "Lets you step straight in from the window in Blackrock Mountain." }, -- Attunement to the Core
	{ "Blackwing Lair", "q", 7761, "Lets you step in from the orb behind General Drakkisath." }, -- Blackhand's Command
	{ "Ruby Sanctum", "q", 26012, "The quests that lead to it." }, -- Trouble at Wyrmrest
}
-- how to come by those items: { name, { sources }, { quests that give it } }
D.items = {
	[5396] = { "Key to Searing Gorge", { "Quest: At Last!" }, { 3201 } },
	[6893] = { "Workshop Key", { "Drop: Electrocutioner 6000 (Gnomeregan)" }, {  } },
	[7146] = { "The Scarlet Key", { "Found in: Doan's Strongbox (Scarlet Monastery)" }, {  } },
	[11000] = { "Shadowforge Key", { "Quest: Dark Iron Legacy" }, { 3802 } },
	[12344] = { "Seal of Ascension", { "Quest: Seal of Ascension" }, {  } },
	[12382] = { "Key to the City", { "Drop: Magistrate Barthilas (Stratholme)" }, {  } },
	[13704] = { "Skeleton Key", { "Quest: The Key to Scholomance" }, { 5505, 5511 } },
	[18249] = { "Crescent Key", { "Drop: Pusillin (Dire Maul)" }, {  } },
	[24490] = { "The Master's Key", { "Quest: Return to Khadgar" }, { 9837 } },
	[28395] = { "Shattered Halls Key", { "Quest: Hotter than Hell" }, { 10758, 10764 } },
	[30622] = { "Flamewrought Key", { "Vendor: Logistics Officer Ulrike (Hellfire Peninsula)", "Costs: 10g", "Needs: Honored with Honor Hold" }, {  } },
	[30623] = { "Reservoir Key", { "Vendor: Fedryen Swiftspear (Zangarmarsh)", "Costs: 10g", "Needs: Honored with Cenarion Expedition" }, {  } },
	[30633] = { "Auchenai Key", { "Vendor: Nakodu (Shattrath City)", "Costs: 10g", "Needs: Honored with Lower City" }, {  } },
	[30634] = { "Warpforged Key", { "Vendor: Almaador (Shattrath City)", "Costs: 10g", "Needs: Honored with The Sha'tar" }, {  } },
	[30635] = { "Key of Time", { "Vendor: Alurmi (Tanaris)", "Costs: 10g", "Needs: Honored with Keepers of Time" }, {  } },
	[30637] = { "Flamewrought Key", { "Vendor: Quartermaster Urgronn (Hellfire Peninsula)", "Costs: 10g", "Needs: Honored with Thrallmar" }, {  } },
	[31084] = { "Key to the Arcatraz", { "Quest: How to Break Into the Arcatraz" }, { 10704 } },
	[44581] = { "Heroic Key to the Focusing Iris", { "Quest: The Heroic Key to the Focusing Iris" }, { 13375 } },
	[44582] = { "Key to the Focusing Iris", { "Quest: The Key to the Focusing Iris" }, { 13372 } },
	[45796] = { "Celestial Planetarium Key", { "Quest: Algalon" }, { 13614 } },
	[45798] = { "Heroic Celestial Planetarium Key", { "Quest: Heroic: Algalon" }, { 13818 } },
}
-- the quests that lead to a quest, oldest first, for each side
D.chains = {
	["3201A"] = { 3181, 3182, 3201 },
	["3802A"] = { 3801, 3802 },
	["3802H"] = { 3801, 3802 },
	["5505A"] = { 5092, 5097, 5533, 5537, 5538, 5801, 5803, 5505 },
	["5511H"] = { 5096, 5098, 838, 964, 5514, 5802, 5804, 5511 },
	["7761A"] = { 7761 },
	["7761H"] = { 7761 },
	["7848A"] = { 7848 },
	["9837A"] = { 9826, 9829, 9831, 9832, 9836, 9837 },
	["9837H"] = { 9826, 9829, 9831, 9832, 9836, 9837 },
	["10277A"] = { 10279, 10277 },
	["10277H"] = { 10279, 10277 },
	["10285A"] = { 10279, 10277, 10282, 10283, 10284, 10285 },
	["10285H"] = { 10279, 10277, 10282, 10283, 10284, 10285 },
	["10704A"] = { 10265, 10262, 10205, 10266, 10267, 10268, 10269, 10275, 10276, 10280, 10704 },
	["10704H"] = { 10265, 10262, 10205, 10266, 10267, 10268, 10269, 10275, 10276, 10280, 10704 },
	["10758H"] = { 10755, 10756, 10757, 10758 },
	["10764A"] = { 10754, 10762, 10763, 10764 },
	["11492A"] = { 11488, 11490, 11492 },
	["11492H"] = { 11488, 11490, 11492 },
	["13372A"] = { 13372 },
	["13372H"] = { 13372 },
	["13375A"] = { 13375 },
	["13375H"] = { 13375 },
	["13614A"] = { 13604, 13607, 13611, 13614 },
	["13614H"] = { 13604, 13607, 13611, 13614 },
	["13818A"] = { 13817, 13816, 13824, 13818 },
	["13818H"] = { 13817, 13816, 13824, 13818 },
	["24499A"] = { 24510, 24499 },
	["24511H"] = { 24506, 24511 },
	["24710A"] = { 24510, 24499, 24683, 24498, 24710 },
	["24712H"] = { 24506, 24511, 24682, 24507, 24712 },
	["26012A"] = { 26012 },
	["26012H"] = { 26012 },
}
-- those quests: { name, level needed, who starts it, where }
D.quests = {
	[838] = { "Scholomance", 55, "High Executor Derrington", "Tirisfal Glades" },
	[964] = { "Skeletal Fragments", 55, "Apothecary Dithers", "Tirisfal Glades" },
	[3181] = { "The Horn of the Beast", 40, "Margol's Horn", "Searing Gorge" },
	[3182] = { "Proof of Deed", 40, "Mountaineer Pebblebitty", "Loch Modan" },
	[3201] = { "At Last!", 40, "Curator Thorius", "Ironforge" },
	[3801] = { "Dark Iron Legacy", 48, "Franclorn Forgewright", "Burning Steppes" },
	[3802] = { "Dark Iron Legacy", 48, "Franclorn Forgewright", "Burning Steppes" },
	[5092] = { "Clear the Way", 50, "Commander Ashlam Valorfist", "Western Plaguelands" },
	[5096] = { "Scarlet Diversions", 50, "High Executor Derrington", "Tirisfal Glades" },
	[5097] = { "All Along the Watchtowers", 50, "Commander Ashlam Valorfist", "Western Plaguelands" },
	[5098] = { "All Along the Watchtowers", 50, "High Executor Derrington", "Tirisfal Glades" },
	[5505] = { "The Key to Scholomance", 55, "Alchemist Arbington", "Western Plaguelands" },
	[5511] = { "The Key to Scholomance", 55, "Apothecary Dithers", "Tirisfal Glades" },
	[5514] = { "Mold Rhymes With...", 55, "Apothecary Dithers", "Tirisfal Glades" },
	[5533] = { "Scholomance", 55, "Commander Ashlam Valorfist", "Western Plaguelands" },
	[5537] = { "Skeletal Fragments", 55, "Alchemist Arbington", "Western Plaguelands" },
	[5538] = { "Mold Rhymes With...", 55, "Alchemist Arbington", "Western Plaguelands" },
	[5801] = { "Fire Plume Forged", 55, "Krinkle Goodsteel", "Tanaris" },
	[5802] = { "Fire Plume Forged", 55, "Krinkle Goodsteel", "Tanaris" },
	[5803] = { "Araj's Scarab", 55, "Alchemist Arbington", "Western Plaguelands" },
	[5804] = { "Araj's Scarab", 55, "Apothecary Dithers", "Tirisfal Glades" },
	[7761] = { "Blackhand's Command", 55, "Blackhand's Command", "Blackrock Spire" },
	[7848] = { "Attunement to the Core", 55, "Lothos Riftwaker", "Burning Steppes" },
	[9826] = { "Contact from Dalaran", 68, "Archmage Alturus", "Deadwind Pass" },
	[9829] = { "Khadgar", 68, "Archmage Cedric", "Alterac Mountains" },
	[9831] = { "Entry Into Karazhan", 68, "Khadgar", "Shattrath City" },
	[9832] = { "The Second and Third Fragments", 68, "Khadgar", "Shattrath City" },
	[9836] = { "The Master's Touch", 68, "Khadgar", "Shattrath City" },
	[9837] = { "Return to Khadgar", 68, "Medivh", "The Black Morass" },
	[10205] = { "Warp-Raider Nesaad", 67, "Nether-Stalker Khay'ji", "Netherstorm" },
	[10262] = { "A Heap of Ethereals", 67, "Nether-Stalker Khay'ji", "Netherstorm" },
	[10265] = { "Consortium Crystal Collection", 67, "Nether-Stalker Khay'ji", "Netherstorm" },
	[10266] = { "Request for Assistance", 67, "Nether-Stalker Khay'ji", "Netherstorm" },
	[10267] = { "Rightful Repossession", 67, "Gahruj", "Netherstorm" },
	[10268] = { "An Audience with the Prince", 67, "Gahruj", "Netherstorm" },
	[10269] = { "Triangulation Point One", 67, "Image of Nexus-Prince Haramad", "Netherstorm" },
	[10275] = { "Triangulation Point Two", 67, "Dealer Hazzin", "Netherstorm" },
	[10276] = { "Full Triangle", 67, "Wind Trader Tuluman", "Netherstorm" },
	[10277] = { "The Caverns of Time", 66, "Andormu", "Tanaris" },
	[10279] = { "To The Master's Lair", 66, "Steward of Time", "Tanaris" },
	[10280] = { "Special Delivery to Shattrath City", 67, "Image of Nexus-Prince Haramad", "Netherstorm" },
	[10282] = { "Old Hillsbrad", 66, "Andormu", "Tanaris" },
	[10283] = { "Taretha's Diversion", 66, "Erozion", "Old Hillsbrad Foothills" },
	[10284] = { "Escape from Durnholde", 66, "Thrall", "Old Hillsbrad Foothills" },
	[10285] = { "Return to Andormu", 66, "Erozion", "Old Hillsbrad Foothills" },
	[10704] = { "How to Break Into the Arcatraz", 67, "A'dal", "Shattrath City" },
	[10754] = { "Entry Into the Citadel", 68, "Primed Key Mold", "Hellfire Peninsula" },
	[10755] = { "Entry Into the Citadel", 68, "Primed Key Mold", "Hellfire Peninsula" },
	[10756] = { "Grand Master Rohok", 68, "Nazgrel", "Hellfire Peninsula" },
	[10757] = { "Rohok's Request", 68, "Rohok", "Hellfire Peninsula" },
	[10758] = { "Hotter than Hell", 68, "Rohok", "Hellfire Peninsula" },
	[10762] = { "Grand Master Dumphry", 68, "Force Commander Danath Trollbane", "Hellfire Peninsula" },
	[10763] = { "Dumphry's Request", 68, "Dumphry", "Hellfire Peninsula" },
	[10764] = { "Hotter than Hell", 68, "Dumphry", "Hellfire Peninsula" },
	[11488] = { "Magisters' Terrace", 70, "Exarch Larethor", "Isle of Quel'Danas" },
	[11490] = { "The Scryer's Scryer", 70, "Tyrith", "Magisters' Terrace" },
	[11492] = { "Hard to Kill", 70, "", "Magisters' Terrace" },
	[13372] = { "The Key to the Focusing Iris", 80, "Key to the Focusing Iris", "Dragonblight" },
	[13375] = { "The Heroic Key to the Focusing Iris", 80, "Heroic Key to the Focusing Iris", "Dragonblight" },
	[13604] = { "Archivum Data Disc", 80, "Archivum Data Disc", "Ulduar" },
	[13607] = { "The Celestial Planetarium", 80, "Prospector Doren", "Ulduar" },
	[13611] = { "Mimiron's Sigil", 80, "Prospector Doren", "Ulduar" },
	[13614] = { "Algalon", 80, "Prospector Doren", "Ulduar" },
	[13816] = { "Heroic: The Celestial Planetarium", 80, "Prospector Loren", "Ulduar" },
	[13817] = { "Heroic: Archivum Data Disc", 80, "Archivum Data Disc", "Ulduar" },
	[13818] = { "Heroic: Algalon", 80, "Prospector Loren", "Ulduar" },
	[13824] = { "Heroic: Mimiron's Sigil", 80, "Prospector Loren", "Ulduar" },
	[24498] = { "The Path to the Citadel", 78, "", "Pit of Saron" },
	[24499] = { "Echoes of Tortured Souls", 78, "", "The Forge of Souls" },
	[24506] = { "Inside the Frozen Citadel", 78, "Dark Ranger Vorel", "Dalaran" },
	[24507] = { "The Path to the Citadel", 78, "Lady Sylvanas Windrunner", "Pit of Saron" },
	[24510] = { "Inside the Frozen Citadel", 78, "Apprentice Nelphi", "Dalaran" },
	[24511] = { "Echoes of Tortured Souls", 78, "Lady Sylvanas Windrunner", "The Forge of Souls" },
	[24682] = { "The Pit of Saron", 78, "", "Pit of Saron" },
	[24683] = { "The Pit of Saron", 78, "", "Pit of Saron" },
	[24710] = { "Deliverance from the Pit", 78, "", "Pit of Saron" },
	[24712] = { "Deliverance from the Pit", 78, "", "Pit of Saron" },
	[26012] = { "Trouble at Wyrmrest", 80, "Rhonin", "Dalaran" },
}
-- item names, each behind its quality (0 poor to 7 heirloom)
D.names = {
	[1132]="3Horn of the Timber Wolf",[2309]="2Embossed Leather Boots",[2314]="3Toughened Leather Armor",[2411]="3Black Stallion Bridle",[2414]="3Pinto Bridle",[2589]="1Linen Cloth",[2604]="1Red Dye",
	[3240]="1Coarse Weightstone",[3356]="1Kingsblood",[3371]="1Empty Vial",[3466]="1Strong Flux",[3486]="1Heavy Grinding Stone",[3575]="1Iron Bar",[3835]="2Green Iron Bracers",
	[3853]="2Moonsteel Broadsword",[3855]="2Massive Iron Axe",[3857]="1Coal",[3985]="2Monogrammed Sash",[4234]="1Heavy Leather",[4265]="1Heavy Armor Kit",[4306]="1Silk Cloth",[4338]="1Mageweave Cloth",
	[4363]="1Copper Modulator",[4375]="1Whirring Bronze Gizmo",[4401]="1Mechanical Squirrel Box",[4582]="1Soft Bushy Tail",[4896]="1Kodo Liver",[4897]="1Thunderhawk Saliva Gland",
	[4898]="1Lightning Gland",[5117]="1Vibrant Plume",[5134]="1Small Furry Paw",[5396]="1Key to Searing Gorge",[5655]="3Chestnut Mare Bridle",[5656]="3Brown Horse Bridle",[5665]="3Horn of the Dire Wolf",
	[5668]="3Horn of the Brown Wolf",[5739]="2Barbaric Harness",[5864]="3Gray Ram",[5872]="3Brown Ram",[5873]="3White Ram",[6451]="1Heavy Silk Bandage",[6893]="1Workshop Key",[7079]="1Globe of Water",
	[7146]="2The Scarlet Key",[7936]="2Ornate Mithril Boots",[7945]="2Big Black Mace",[7966]="1Solid Grinding Stone",[8152]="1Flask of Big Mojo",[8170]="1Rugged Leather",[8185]="2Turtle Scale Leggings",
	[8483]="1Wastewander Water Pouch",[8485]="1Cat Carrier (Bombay)",[8486]="1Cat Carrier (Cornish Rex)",[8487]="1Cat Carrier (Orange Tabby)",[8488]="1Cat Carrier (Silver Tabby)",
	[8489]="1Cat Carrier (White Kitten)",[8490]="1Cat Carrier (Siamese)",[8491]="1Cat Carrier (Black Tabby)",[8492]="1Parrot Cage (Green Wing Macaw)",[8494]="4Parrot Cage (Hyacinth Macaw)",
	[8495]="1Parrot Cage (Senegal)",[8496]="1Parrot Cage (Cockatiel)",[8497]="1Rabbit Crate (Snowshoe)",[8498]="1Tiny Emerald Whelpling",[8499]="1Tiny Crimson Whelpling",[8500]="1Great Horned Owl",
	[8501]="1Hawk Owl",[8545]="1Heavy Mageweave Bandage",[8563]="3Red Mechanostrider",[8588]="3Whistle of the Emerald Raptor",[8591]="3Whistle of the Turquoise Raptor",
	[8592]="3Whistle of the Violet Raptor",[8595]="3Blue Mechanostrider",[8629]="3Reins of the Striped Nightsaber",[8631]="3Reins of the Striped Frostsaber",[8632]="3Reins of the Spotted Frostsaber",
	[8643]="1Extraordinary Egg",[8644]="1Fine Egg",[8645]="1Ordinary Egg",[8646]="1Bad Egg",[8956]="1Oil of Immolation",[9061]="1Goblin Rocket Fuel",[9313]="1Green Firework",[10360]="1Black Kingsnake",
	[10361]="1Brown Snake",[10392]="1Crimson Snake",[10393]="1Cockroach",[10394]="1Prairie Dog Whistle",[10398]="1Mechanical Chicken",[10646]="1Goblin Sapper Charge",[10725]="1Gnomish Battle Chicken",
	[10822]="1Dark Whelpling",[11000]="1Shadowforge Key",[11023]="1Ancona Chicken",[11026]="1Tree Frog Box",[11027]="1Wood Frog Box",[11040]="1Morrowgrain",[11110]="1Chicken Egg",
	[11178]="3Large Radiant Shard",[11370]="1Dark Iron Ore",[11382]="2Blood of the Mountain",[11404]="1Evil Bat Eye",[11407]="1Torn Bear Pelt",[11474]="1Sprite Darter Egg",
	[11590]="1Mechanical Repair Kit",[11825]="1Pet Bombling",[11826]="1Lil' Smoky",[12185]="2Bloodsail Admiral's Hat",[12264]="1Worg Carrier",[12344]="3Seal of Ascension",[12364]="2Huge Emerald",
	[12382]="2Key to the City",[12417]="2Radiant Circlet",[12422]="2Imperial Plate Chest",[12529]="1Smolderweb Carrier",[12622]="1Shardtooth Meat",[12623]="1Chillwind Meat",[12643]="1Dense Weightstone",
	[12644]="1Dense Grinding Stone",[12655]="1Enchanted Thorium Bar",[12735]="2Frayed Abomination Stitching",[12753]="2Skin of Shadow",[12775]="2Huge Thorium Battleaxe",[12792]="2Volcanic Hammer",
	[12804]="1Powerful Mojo",[12810]="1Enchanted Leather",[12840]="1Minion's Scourgestone",[12841]="1Invader's Scourgestone",[12843]="2Corruptor's Scourgestone",[12844]="2Argent Dawn Valor Token",
	[12938]="1Blood of Heroes",[13086]="4Reins of the Winterspring Frostsaber",[13320]="1Arcane Quickener",[13321]="3Green Mechanostrider",[13322]="3Unpainted Mechanostrider",
	[13331]="3Red Skeletal Horse",[13332]="3Blue Skeletal Horse",[13333]="3Brown Skeletal Horse",[13334]="4Green Skeletal Warhorse",[13335]="4Deathcharger's Reins",[13354]="1Ectoplasmic Resonator",
	[13356]="1Somatic Intensifier",[13357]="1Osseous Agitator",[13422]="1Stonescale Eel",[13444]="1Major Mana Potion",[13446]="1Major Healing Potion",[13461]="1Greater Arcane Protection Potion",
	[13482]="2Recipe: Transmute Air to Fire",[13484]="2Recipe: Transmute Earth to Water",[13506]="1Potion of Petrification",[13517]="1Recipe: Alchemist's Stone",[13582]="3Zergling Leash",
	[13583]="3Panda Collar",[13584]="3Diablo Stone",[13704]="1Skeleton Key",[13724]="1Enriched Manna Biscuit",[13757]="1Lightning Eel",[13810]="1Blessed Sunfruit",[13813]="1Blessed Sunfruit Juice",
	[13858]="2Runecloth Robe",[13864]="2Runecloth Boots",[13890]="1Plated Armorfish",[13920]="1Healthy Dragon Scale",[14046]="1Runecloth Bag",[14047]="1Runecloth",[14048]="1Bolt of Runecloth",
	[14104]="2Brightcloth Pants",[14227]="1Ironweb Spider Silk",[14341]="1Rune Thread",[14342]="1Mooncloth",[14344]="3Large Brilliant Shard",[14530]="1Heavy Runecloth Bandage",
	[15086]="2Wicked Leather Headband",[15088]="2Wicked Leather Belt",[15095]="2Runic Leather Pants",[15277]="3Gray Kodo",[15290]="3Brown Kodo",[15564]="1Rugged Armor Kit",
	[15992]="1Dense Blasting Powder",[15993]="1Thorium Grenade",[15994]="1Thorium Widget",[15996]="1Lifelike Mechanical Toad",[16000]="1Thorium Tube",[16885]="1Heavy Junkbox",[17010]="3Fiery Core",
	[17011]="3Lava Core",[17012]="1Core Leather",[17124]="1Syndicate Emblem",[17203]="4Sulfuron Ingot",[18240]="2Ogre Tannin",[18249]="1Crescent Key",[18250]="2Gordok Shackle Key",
	[18329]="2Arcanum of Rapidity",[18330]="2Arcanum of Focus",[18331]="2Arcanum of Protection",[18332]="2Libram of Rapidity",[18333]="2Libram of Focus",[18334]="2Libram of Protection",
	[18335]="3Pristine Black Diamond",[18562]="4Elementium Ore",[18628]="4Thorium Brotherhood Contract",[18766]="4Reins of the Swift Frostsaber",[18767]="4Reins of the Swift Mistsaber",
	[18771]="3Enchanted Thorium Platemail",[18772]="4Swift Green Mechanostrider",[18773]="4Swift White Mechanostrider",[18774]="4Swift Yellow Mechanostrider",[18776]="4Swift Palomino",
	[18777]="4Swift Brown Steed",[18778]="4Swift White Steed",[18785]="4Swift White Ram",[18786]="4Swift Brown Ram",[18787]="4Swift Gray Ram",[18788]="4Swift Blue Raptor",[18789]="4Swift Olive Raptor",
	[18790]="4Swift Orange Raptor",[18791]="4Purple Skeletal Warhorse",[18793]="4Great White Kodo",[18794]="4Great Brown Kodo",[18795]="4Great Gray Kodo",[18796]="4Horn of the Swift Brown Wolf",
	[18797]="4Horn of the Swift Timber Wolf",[18798]="4Horn of the Swift Gray Wolf",[18902]="4Reins of the Swift Stormsaber",[18944]="1Incendosaur Scale",[18945]="1Dark Iron Residue",
	[18956]="1Miniaturization Residue",[18958]="1Water Elemental Core",[18969]="1Pristine Yeti Hide",[18972]="1Perfect Yeti Hide",[19029]="4Horn of the Frostwolf Howler",
	[19030]="4Stormpike Battle Charger",[19202]="1Plans: Heavy Timbermaw Belt",[19203]="1Plans: Girdle of the Dawn",[19204]="1Plans: Heavy Timbermaw Boots",[19205]="1Plans: Gloves of the Dawn",
	[19215]="1Pattern: Wisdom of the Timbermaw",[19216]="1Pattern: Argent Boots",[19217]="1Pattern: Argent Shoulders",[19218]="1Pattern: Mantle of the Timbermaw",[19228]="4Beasts Deck",
	[19257]="4Warlords Deck",[19267]="4Elementals Deck",[19277]="4Portals Deck",[19326]="1Pattern: Might of the Timbermaw",[19327]="1Pattern: Timbermaw Brawlers",[19328]="1Pattern: Dawn Treaders",
	[19329]="1Pattern: Golden Mantle of the Dawn",[19440]="1Powerful Anti-Venom",[19442]="1Formula: Powerful Anti-Venom",[19443]="1Sayge's Fortune #25",[19445]="1Formula: Enchant Weapon - Agility",
	[19446]="1Formula: Enchant Bracer - Mana Regeneration",[19447]="1Formula: Enchant Bracer - Healing Power",[19450]="1A Jubling's Tiny Home",[19698]="2Zulian Coin",[19699]="2Razzashi Coin",
	[19700]="2Hakkari Coin",[19701]="2Gurubashi Coin",[19702]="2Vilebranch Coin",[19703]="2Witherbark Coin",[19704]="2Sandfury Coin",[19705]="2Skullsplitter Coin",[19706]="2Bloodscalp Coin",
	[19725]="1Arathi Resource Crate",[19764]="1Pattern: Bloodvine Vest",[19765]="1Pattern: Bloodvine Leggings",[19766]="1Pattern: Bloodvine Boots",[19769]="1Pattern: Primal Batskin Jerkin",
	[19770]="1Pattern: Primal Batskin Gloves",[19771]="1Pattern: Primal Batskin Bracers",[19772]="1Pattern: Blood Tiger Breastplate",[19773]="1Pattern: Blood Tiger Shoulders",
	[19776]="1Plans: Bloodsoul Breastplate",[19777]="1Plans: Bloodsoul Shoulders",[19778]="1Plans: Bloodsoul Gauntlets",[19779]="1Plans: Darksoul Breastplate",[19780]="1Plans: Darksoul Leggings",
	[19781]="1Plans: Darksoul Shoulders",[19813]="2Punctured Voodoo Doll",[19814]="2Punctured Voodoo Doll",[19815]="2Punctured Voodoo Doll",[19816]="2Punctured Voodoo Doll",
	[19817]="2Punctured Voodoo Doll",[19818]="2Punctured Voodoo Doll",[19819]="2Punctured Voodoo Doll",[19820]="2Punctured Voodoo Doll",[19821]="2Punctured Voodoo Doll",[19872]="4Swift Razzashi Raptor",
	[19902]="4Swift Zulian Tiger",[19933]="1Glowing Scorpid Blood",[20000]="1Schematic: Bloodvine Goggles",[20001]="1Schematic: Bloodvine Lens",[20011]="1Recipe: Mageblood Elixir",
	[20012]="1Recipe: Greater Dreamless Sleep Potion",[20013]="1Recipe: Living Action Potion",[20014]="1Recipe: Mighty Troll's Blood Elixir",[20253]="1Pattern: Warbear Harness",
	[20254]="1Pattern: Warbear Woolies",[20371]="3Blue Murloc Egg",[20382]="1Pattern: Dreamscale Breastplate",[20384]="1Silithid Carapace Fragment",[20404]="1Encrypted Twilight Text",
	[20452]="1Smoked Desert Dumplings",[20506]="1Pattern: Spitfire Bracers",[20507]="1Pattern: Spitfire Gauntlets",[20508]="1Pattern: Spitfire Breastplate",[20509]="1Pattern: Sandstalker Bracers",
	[20510]="1Pattern: Sandstalker Gauntlets",[20511]="1Pattern: Sandstalker Breastplate",[20513]="2Abyssal Crest",[20514]="3Abyssal Signet",[20515]="4Abyssal Scepter",
	[20732]="1Formula: Enchant Cloak - Greater Fire Resistance",[20733]="1Formula: Enchant Cloak - Greater Nature Resistance",[20756]="1Formula: Brilliant Wizard Oil",
	[20757]="1Formula: Brilliant Mana Oil",[20761]="1Recipe: Transmute Elemental Fire",[20769]="1Disgusting Oozeling",[20800]="2Cenarion Logistics Badge",[20801]="2Cenarion Tactical Badge",
	[20802]="2Cenarion Combat Badge",[20806]="2Logistics Task Briefing X",[20807]="2Logistics Task Briefing I",[20810]="1Signed Field Duty Papers",[20939]="2Logistics Task Briefing II",
	[20940]="2Logistics Task Briefing III",[20941]="2Combat Task Briefing XII",[20942]="2Combat Task Briefing III",[20944]="2Tactical Task Briefing IX",[20945]="2Tactical Task Briefing II",
	[20947]="2Tactical Task Briefing IV",[20948]="2Tactical Task Briefing V",[21158]="1Hive'Zora Scout Report",[21160]="1Hive'Regal Scout Report",[21161]="1Hive'Ashi Scout Report",
	[21165]="2Tactical Task Briefing VI",[21166]="2Tactical Task Briefing VII",[21167]="2Tactical Task Briefing VIII",[21176]="5Black Qiraji Resonating Crystal",[21218]="3Blue Qiraji Resonating Crystal",
	[21229]="1Qiraji Lord's Insignia",[21230]="1Ancient Qiraji Artifact",[21232]="4Imperial Qiraji Armaments",[21237]="4Imperial Qiraji Regalia",[21245]="2Tactical Task Briefing I",
	[21248]="2Combat Task Briefing IV",[21249]="2Combat Task Briefing V",[21250]="2Combat Task Briefing VI",[21251]="2Combat Task Briefing VII",[21252]="2Combat Task Briefing VIII",
	[21253]="2Combat Task Briefing IX",[21255]="2Combat Task Briefing X",[21256]="2Combat Task Briefing XI",[21257]="2Logistics Task Briefing IV",[21258]="2Logistics Task Briefing IV",
	[21259]="2Logistics Task Briefing V",[21260]="2Logistics Task Briefing VI",[21261]="2Logistics Task Briefing VI",[21262]="2Logistics Task Briefing VIII",[21263]="2Logistics Task Briefing VII",
	[21264]="2Logistics Task Briefing VII",[21265]="2Logistics Task Briefing IX",[21277]="1Tranquil Mechanical Yeti",[21301]="1Green Helper Box",[21305]="1Red Helper Box",[21308]="1Jingling Bell",
	[21309]="1Snowman Kit",[21321]="3Red Qiraji Resonating Crystal",[21323]="3Green Qiraji Resonating Crystal",[21324]="3Yellow Qiraji Resonating Crystal",[21377]="1Deadwood Headdress Feather",
	[21379]="2Logistics Task Briefing II",[21381]="2Logistics Task Briefing IX",[21382]="2Logistics Task Briefing V",[21383]="1Winterfall Spirit Beads",[21384]="2Logistics Task Briefing VIII",
	[21385]="2Logistics Task Briefing X",[21436]="1Alliance Commendation Signet",[21438]="1Horde Commendation Signet",[21749]="2Combat Task Briefing I",[21750]="2Combat Task Briefing II",
	[21756]="2Figurine - Golden Hare",[21758]="2Figurine - Black Pearl Panther",[21760]="2Figurine - Truesilver Crab",[21769]="2Figurine - Ruby Serpent",[21784]="3Figurine - Black Diamond Crab",
	[21789]="3Figurine - Dark Iron Scorpid",[22014]="1Hallowed Brazier",[22114]="3Pink Murloc Egg",[22209]="1Plans: Heavy Obsidian Belt",[22214]="1Plans: Light Obsidian Belt",
	[22235]="1Truesilver Shafted Arrow",[22310]="1Pattern: Cenarion Herb Bag",[22312]="1Pattern: Satchel of Cenarius",[22392]="1Formula: Enchant 2H Weapon - Agility",[22523]="2Insignia of the Dawn",
	[22524]="2Insignia of the Crusade",[22525]="1Crypt Fiend Parts",[22526]="1Bone Fragments",[22527]="1Core of Elements",[22528]="1Dark Iron Scraps",[22529]="1Savage Frond",
	[22531]="1Formula: Enchant Bracer - Superior Healing",[22535]="1Formula: Enchant Ring - Striking",[22536]="1Formula: Enchant Ring - Spellpower",[22537]="1Formula: Enchant Ring - Healing Power",
	[22538]="1Formula: Enchant Ring - Stats",[22547]="1Formula: Enchant Chest - Exceptional Stats",[22552]="1Formula: Enchant Weapon - Major Striking",[22600]="1Craftsman's Writ - Dense Weightstone",
	[22601]="1Craftsman's Writ - Imperial Plate Chest",[22602]="1Craftsman's Writ - Volcanic Hammer",[22603]="1Craftsman's Writ - Huge Thorium Battleaxe",[22604]="1Craftsman's Writ - Radiant Circlet",
	[22605]="1Craftsman's Writ - Wicked Leather Headband",[22606]="1Craftsman's Writ - Rugged Armor Kit",[22607]="1Craftsman's Writ - Wicked Leather Belt",
	[22608]="1Craftsman's Writ - Runic Leather Pants",[22609]="1Craftsman's Writ - Brightcloth Pants",[22610]="1Craftsman's Writ - Runecloth Boots",[22611]="1Craftsman's Writ - Runecloth Bag",
	[22612]="1Craftsman's Writ - Runecloth Robe",[22613]="1Craftsman's Writ - Goblin Sapper Charge",[22614]="1Craftsman's Writ - Thorium Grenade",[22615]="1Craftsman's Writ - Gnomish Battle Chicken",
	[22616]="1Craftsman's Writ - Thorium Tube",[22617]="1Craftsman's Writ - Major Mana Potion",[22618]="1Craftsman's Writ - Major Healing Potion",
	[22620]="1Craftsman's Writ - Greater Arcane Protection Potion",[22621]="1Craftsman's Writ - Potion of Petrification",[22622]="1Craftsman's Writ - Stonescale Eel",
	[22623]="1Craftsman's Writ - Plated Armorfish",[22624]="1Craftsman's Writ - Lightning Eel",[22637]="3Primal Hakkari Idol",[22641]="1Rotting Heart",[22642]="1Spinal Dust",
	[22683]="1Pattern: Gaea's Embrace",[22766]="1Plans: Ironvine Breastplate",[22767]="1Plans: Ironvine Gloves",[22768]="1Plans: Ironvine Belt",[22769]="1Pattern: Bramblewood Belt",
	[22770]="1Pattern: Bramblewood Boots",[22771]="1Pattern: Bramblewood Helm",[22772]="1Pattern: Sylvan Shoulders",[22773]="1Pattern: Sylvan Crown",[22774]="1Pattern: Sylvan Vest",
	[22780]="3White Murloc Egg",[22781]="1Polar Bear Collar",[22905]="1Recipe: Elixir of Major Agility",[22906]="2Recipe: Shrouding Potion",[22908]="2Recipe: Elixir of Major Firepower",
	[22910]="2Recipe: Elixir of Major Shadow Power",[22915]="2Recipe: Transmute Primal Air to Fire",[22916]="2Recipe: Transmute Primal Earth to Water",[22917]="2Recipe: Transmute Primal Fire to Earth",
	[22918]="2Recipe: Transmute Primal Water to Air",[22922]="1Recipe: Major Nature Protection Potion",[22985]="2Suncrown Hauberk",[22986]="2Apothecary's Robe",[22987]="2Deathstalker's Vest",
	[22990]="3Tranquillien Champion's Cloak",[22991]="2Apprentice Boots",[22992]="2Bogwalker Boots",[22993]="2Volunteer's Greaves",[23002]="1Turtle Box",[23007]="1Piglet's Collar",[23015]="1Rat Cage",
	[23083]="3Captured Flame",[23133]="2Design: Runed Blood Garnet",[23134]="2Design: Delicate Blood Garnet",[23136]="2Design: Luminous Flame Spessarite",[23138]="2Design: Potent Flame Spessarite",
	[23142]="2Design: Enduring Deep Peridot",[23143]="2Design: Dazzling Deep Peridot",[23145]="2Design: Royal Shadow Draenite",[23146]="2Design: Shifting Shadow Draenite",
	[23149]="2Design: Gleaming Golden Draenite",[23150]="2Design: Thick Golden Draenite",[23155]="2Design: Lustrous Azure Moonstone",[23597]="1Plans: Enchanted Adamantite Belt",
	[23598]="1Plans: Enchanted Adamantite Boots",[23599]="1Plans: Enchanted Adamantite Breastplate",[23600]="1Plans: Enchanted Adamantite Leggings",[23601]="1Plans: Flamebane Bracers",
	[23602]="1Plans: Flamebane Helm",[23603]="1Plans: Flamebane Gloves",[23604]="1Plans: Flamebane Breastplate",[23618]="1Plans: Adamantite Sharpening Stone",[23619]="1Plans: Felsteel Shield Spike",
	[23720]="4Riding Turtle",[23814]="1Schematic: Green Smoke Flare",[23874]="1Schematic: Elemental Seaforium Charge",[23999]="1Honor Hold Tabard",[24000]="1Formula: Enchant Bracer - Superior Healing",
	[24001]="1Recipe: Elixir of Major Agility",[24002]="1Plans: Felsteel Shield Spike",[24003]="1Formula: Enchant Chest - Exceptional Stats",[24004]="1Thrallmar Tabard",[24006]="1Grunt's Waterskin",
	[24007]="1Footman's Waterskin",[24008]="1Dried Mushroom Rations",[24009]="1Dried Fruit Rations",[24125]="3Figurine - Dawnstone Crab",[24126]="3Figurine - Living Ruby Serpent",
	[24128]="3Figurine - Nightseye Panther",[24174]="3Design: Pendant of Frozen Flame",[24175]="3Design: Pendant of Thawing",[24176]="3Design: Pendant of Withering",
	[24177]="3Design: Pendant of Shadow's End",[24178]="3Design: Pendant of the Null Rune",[24179]="3Design: Felsteel Boar",[24180]="3Design: Dawnstone Crab",[24181]="3Design: Living Ruby Serpent",
	[24182]="3Design: Talasite Owl",[24183]="3Design: Nightseye Panther",[24245]="1Glowcap",[24246]="1Sanguine Hibiscus",[24290]="1Mature Spore Sac",[24291]="1Bog Lord Tendril",
	[24292]="1Pattern: Mystic Spellthread",[24293]="1Pattern: Silver Spellthread",[24294]="1Pattern: Runic Spellthread",[24295]="1Pattern: Golden Spellthread",[24314]="1Pattern: Bag of Jewels",
	[24368]="1Coilfang Armaments",[24401]="1Unidentified Plant Parts",[24407]="1Uncatalogued Species",[24417]="2Scout's Arrow",[24429]="1Expedition Flare",[24449]="1Fertile Spores",
	[24490]="1The Master's Key",[25416]="1Oshu'gun Crystal Fragment",[25433]="1Obsidian Warbeads",[25463]="1Pair of Ivory Tusks",[25470]="3Golden Gryphon",[25471]="3Ebon Gryphon",
	[25472]="3Snowy Gryphon",[25473]="4Swift Blue Gryphon",[25474]="3Tawny Wind Rider",[25475]="3Blue Wind Rider",[25476]="3Green Wind Rider",[25477]="4Swift Red Wind Rider",
	[25526]="1Plans: Greater Rune of Warding",[25527]="4Swift Red Gryphon",[25528]="4Swift Green Gryphon",[25529]="4Swift Purple Gryphon",[25531]="4Swift Green Wind Rider",
	[25532]="4Swift Yellow Wind Rider",[25533]="4Swift Purple Wind Rider",[25535]="3Netherwhelp's Collar",[25548]="1Tallstalk Mushroom",[25550]="1Redcap Toadstool",[25719]="1Arakkoa Feather",
	[25721]="1Pattern: Vindicator's Armor Kit",[25722]="1Pattern: Magister's Armor Kit",[25732]="3Pattern: Fel Leather Gloves",[25733]="3Pattern: Fel Leather Boots",
	[25734]="3Pattern: Fel Leather Leggings",[25735]="3Pattern: Heavy Clefthoof Vest",[25736]="3Pattern: Heavy Clefthoof Leggings",[25737]="3Pattern: Heavy Clefthoof Boots",
	[25738]="3Pattern: Felstalker Belt",[25739]="3Pattern: Felstalker Bracers",[25740]="3Pattern: Felstalker Breastplate",[25741]="3Pattern: Netherfury Belt",[25742]="3Pattern: Netherfury Leggings",
	[25743]="3Pattern: Netherfury Boots",[25744]="1Dampscale Basilisk Eye",[25802]="1Dreadfang Venom Sac",[25823]="3Grunt's Waraxe",[25824]="3Farseer's Band",[25825]="3Footman's Longsword",
	[25826]="3Sage's Band",[25827]="3Muck-Covered Drape",[25828]="3Petrified Lichen Guard",[25835]="3Explorer's Walking Stick",[25836]="3Preserver's Cudgel",[25838]="3Warden's Hauberk",
	[25869]="1Recipe: Transmute Earthstorm Diamond",[25870]="1Recipe: Transmute Skyfire Diamond",[25902]="1Design: Powerful Earthstorm Diamond",[25903]="1Design: Bracing Earthstorm Diamond",
	[25904]="1Design: Insightful Earthstorm Diamond",[25908]="1Design: Swift Skyfire Diamond",[25910]="1Design: Enigmatic Skyfire Diamond",[27445]="1Magical Crawdad Box",
	[28155]="2Apothecary's Waistband",[28158]="2Batskin Belt",[28162]="2Tranquillien Defender's Girdle",[28164]="2Tranquillien Flamberge",[28271]="2Formula: Enchant Gloves - Precise Strikes",
	[28272]="2Formula: Enchant Gloves - Major Spellpower",[28273]="2Formula: Enchant Gloves - Major Healing",[28274]="2Formula: Enchant Cloak - Spell Penetration",
	[28281]="2Formula: Enchant Weapon - Major Healing",[28395]="1Shattered Halls Key",[28481]="3Brown Elekk",[28632]="1Plans: Adamantite Weightstone",[28878]="2Inscription of Faith",
	[28881]="2Inscription of Discipline",[28882]="2Inscription of Warding",[28885]="2Inscription of Vengeance",[28886]="3Greater Inscription of Discipline",[28887]="3Greater Inscription of Faith",
	[28888]="3Greater Inscription of Vengeance",[28889]="3Greater Inscription of Warding",[28903]="2Inscription of the Orb",[28904]="2Inscription of the Oracle",[28907]="2Inscription of the Blade",
	[28908]="2Inscription of the Knight",[28909]="3Greater Inscription of the Orb",[28910]="3Greater Inscription of the Blade",[28911]="3Greater Inscription of the Knight",
	[28912]="3Greater Inscription of the Oracle",[28915]="4Reins of the Dark Riding Talbuk",[28927]="3Red Hawkstrider",[28936]="4Swift Pink Hawkstrider",[29102]="4Reins of the Cobalt War Talbuk",
	[29103]="4Reins of the White War Talbuk",[29104]="4Reins of the Silver War Talbuk",[29105]="4Reins of the Tan War Talbuk",[29115]="3Consortium Blaster",[29116]="3Nomad's Leggings",
	[29117]="3Stormspire Vest",[29118]="3Smuggler's Ammo Pouch",[29119]="4Haramad's Bargain",[29121]="4Guile of Khoraazi",[29122]="4Nether Runner's Cowl",[29123]="4Medallion of the Lightbearer",
	[29124]="4Vindicator's Brand",[29125]="4Retainer's Blade",[29126]="4Seer's Signet",[29127]="3Vindicator's Hauberk",[29128]="3Lightwarden's Band",[29129]="3Anchorite's Robes",
	[29130]="3Auchenai Staff",[29131]="3Retainer's Leggings",[29132]="3Scryer's Bloodgem",[29133]="3Seer's Cane",[29134]="3Gauntlets of the Chosen",[29135]="3Earthcaller's Headdress",
	[29136]="3Far Seer's Helm",[29137]="3Hellscream's Will",[29138]="3Arechron's Gift",[29139]="3Ceremonial Cover",[29140]="3Cloak of the Ancient Spirits",[29141]="3Tempest Leggings",
	[29142]="3Kurenai Kilt",[29143]="3Clefthoof Hide Quiver",[29144]="3Worg Hide Quiver",[29145]="3Band of Ancestral Spirits",[29146]="3Band of Elemental Spirits",[29147]="3Talbuk Hide Spaulders",
	[29148]="3Blackened Leather Spaulders",[29149]="3Sporeling's Firestick",[29150]="3Hardened Stone Shard",[29151]="4Veteran's Musket",[29152]="4Marksman's Bow",[29153]="4Blade of the Archmage",
	[29155]="4Stormcaller",[29156]="4Honor's Call",[29165]="4Warbringer",[29166]="3Hellforged Halberd",[29167]="3Blackened Spear",[29168]="3Ancestral Band",[29169]="3Ring of Convalescence",
	[29170]="4Windcaller's Orb",[29171]="4Earthwarden",[29172]="4Ashyen's Gift",[29173]="3Strength of the Untamed",[29174]="3Watcher's Cowl",[29175]="4Gavel of Pure Light",
	[29176]="4Crest of the Sha'tar",[29177]="4A'dal's Command",[29179]="3Xi'ri's Gift",[29180]="3Blessed Scale Girdle",[29181]="4Timelapse Shard",[29182]="4Riftmaker",
	[29183]="4Bindings of the Timewalker",[29184]="3Timewarden's Leggings",[29185]="3Continuum Blade",[29186]="2Arcanum of the Defender",[29187]="2Inscription of Endurance",[29189]="2Arcanum of Renewal",
	[29190]="2Arcanum of Renewal",[29191]="2Arcanum of Power",[29192]="2Arcanum of Ferocity",[29193]="2Arcanum of the Gladiator",[29194]="2Arcanum of Nature Warding",[29195]="2Arcanum of Arcane Warding",
	[29196]="2Arcanum of Fire Warding",[29197]="2Arcanum of Fire Warding",[29198]="2Arcanum of Frost Warding",[29199]="2Arcanum of Shadow Warding",[29209]="1Zaxxis Insignia",
	[29213]="3Pattern: Felstalker Belt",[29214]="3Pattern: Felstalker Bracers",[29215]="3Pattern: Felstalker Breastplate",[29217]="3Pattern: Netherfury Belt",[29218]="3Pattern: Netherfury Boots",
	[29219]="3Pattern: Netherfury Leggings",[29220]="3Blue Hawkstrider",[29221]="3Black Hawkstrider",[29222]="3Purple Hawkstrider",[29223]="4Swift Green Hawkstrider",[29224]="4Swift Purple Hawkstrider",
	[29227]="4Reins of the Cobalt War Talbuk",[29228]="4Reins of the Dark War Talbuk",[29229]="4Reins of the Silver War Talbuk",[29230]="4Reins of the Tan War Talbuk",
	[29231]="4Reins of the White War Talbuk",[29232]="1Recipe: Transmute Skyfire Diamond",[29363]="1Mana Wyrmling",[29364]="1Brown Rabbit Crate",[29425]="1Mark of Kil'jaeden",[29426]="1Firewing Signet",
	[29456]="3Gift of the Ethereal",[29457]="3Nethershard",[29460]="2Ethereum Prison Key",[29465]="4Black Battlestrider",[29466]="4Black War Kodo",[29467]="4Black War Ram",
	[29468]="4Black War Steed Bridle",[29469]="4Horn of the Black War Wolf",[29470]="4Red Skeletal Warhorse",[29471]="4Reins of the Black War Tiger",[29472]="4Whistle of the Black War Raptor",
	[29664]="1Pattern: Reinforced Mining Bag",[29677]="1Pattern: Enchanted Felscale Leggings",[29682]="1Pattern: Enchanted Felscale Gloves",[29684]="1Pattern: Enchanted Felscale Boots",
	[29689]="1Pattern: Flamescale Leggings",[29691]="1Pattern: Flamescale Boots",[29693]="1Pattern: Flamescale Belt",[29698]="1Pattern: Enchanted Clefthoof Leggings",
	[29700]="1Pattern: Enchanted Clefthoof Gloves",[29701]="1Pattern: Enchanted Clefthoof Boots",[29702]="1Pattern: Blastguard Pants",[29703]="1Pattern: Blastguard Boots",
	[29704]="1Pattern: Blastguard Belt",[29713]="1Pattern: Drums of Panic",[29717]="1Pattern: Drums of Battle",[29719]="1Pattern: Cobrahide Leg Armor",[29720]="1Pattern: Clefthide Leg Armor",
	[29721]="1Pattern: Nethercleft Leg Armor",[29722]="1Pattern: Nethercobra Leg Armor",[29739]="2Arcane Tome",[29740]="2Fel Armament",[29743]="3Purple Elekk",[29744]="3Gray Elekk",
	[29745]="4Great Blue Elekk",[29746]="4Great Green Elekk",[29747]="4Great Purple Elekk",[29901]="1Blue Moth Egg",[29902]="1Red Moth Egg",[29903]="1Yellow Moth Egg",[29904]="1White Moth Egg",
	[29953]="1Golden Dragonhawk Hatchling",[29956]="1Red Dragonhawk Hatchling",[29957]="1Silver Dragonhawk Hatchling",[29958]="1Blue Dragonhawk Hatchling",[29960]="1Captured Firefly",
	[30360]="3Lurky's Egg",[30443]="2Recipe: Transmute Primal Fire to Earth",[30444]="1Pattern: Reinforced Mining Bag",[30480]="4Fiery Warhorse's Reins",[30609]="4Swift Nether Drake",
	[30622]="1Flamewrought Key",[30623]="1Reservoir Key",[30633]="1Auchenai Key",[30634]="1Warpforged Key",[30635]="1Key of Time",[30637]="1Flamewrought Key",[30809]="1Mark of Sargeras",
	[30810]="1Sunfury Signet",[30826]="3Design: Ring of Arcane Shielding",[30830]="4Trident of the Outcast Tribe",[30832]="4Gavel of Unearthed Secrets",[30833]="1Pattern: Cloak of Arcane Evasion",
	[30834]="4Shapeshifter's Signet",[30835]="3Salvager's Hauberk",[30836]="3Leggings of the Skettis Exile",[30841]="3Lower City Prayerbook",[30842]="1Pattern: Flameheart Bracers",
	[30843]="1Pattern: Flameheart Gloves",[30844]="1Pattern: Flameheart Vest",[30846]="2Arcanum of the Outcast",[31084]="1Key to the Arcatraz",[31354]="2Recipe: Flask of the Titans",
	[31355]="2Recipe: Flask of Supreme Power",[31356]="2Recipe: Flask of Distilled Wisdom",[31357]="2Recipe: Flask of Chromatic Resistance",[31358]="3Design: Dawnstone Crab",
	[31359]="2Design: Enduring Deep Peridot",[31361]="1Pattern: Cobrahide Leg Armor",[31362]="1Pattern: Nethercobra Leg Armor",[31390]="4Plans: Wildguard Breastplate",
	[31391]="4Plans: Wildguard Leggings",[31392]="4Plans: Wildguard Helm",[31393]="4Plans: Iceguard Breastplate",[31394]="4Plans: Iceguard Leggings",[31395]="4Plans: Iceguard Helm",
	[31401]="4Design: The Frozen Eye",[31402]="4Design: The Natural Ward",[31735]="4Timeless Shell",[31737]="4Timeless Arrow",[31760]="1Miniwing",[31773]="1Mag'har Tabard",[31774]="1Kurenai Tabard",
	[31775]="1Sporeggar Tabard",[31776]="1Consortium Tabard",[31777]="1Keepers of Time Tabard",[31778]="1Lower City Tabard",[31779]="1Aldor Tabard",[31780]="1Scryers Tabard",[31781]="1Sha'tar Tabard",
	[31804]="1Cenarion Expedition Tabard",[31815]="1Zeppit's Crystal",[31829]="4Reins of the Cobalt Riding Talbuk",[31830]="4Reins of the Cobalt Riding Talbuk",
	[31831]="4Reins of the Silver Riding Talbuk",[31832]="4Reins of the Silver Riding Talbuk",[31833]="4Reins of the Tan Riding Talbuk",[31834]="4Reins of the Tan Riding Talbuk",
	[31835]="4Reins of the White Riding Talbuk",[31836]="4Reins of the White Riding Talbuk",[31890]="4Blessings Deck",[31891]="4Storms Deck",[31907]="4Furies Deck",[31914]="4Lunacy Deck",
	[31941]="2Mark of the Nexus-King",[31949]="3Warden's Arrow",[31957]="2Ethereum Prisoner I.D. Tag",[32070]="1Recipe: Earthen Elixir",[32233]="3Wolpertinger's Tankard",
	[32274]="4Design: Bold Crimson Spinel",[32277]="4Design: Delicate Crimson Spinel",[32281]="4Design: Teardrop Crimson Spinel",[32282]="4Design: Runed Crimson Spinel",
	[32283]="4Design: Bright Crimson Spinel",[32284]="4Design: Subtle Crimson Spinel",[32286]="4Design: Solid Empyrean Sapphire",[32287]="4Design: Sparkling Empyrean Sapphire",
	[32288]="4Design: Lustrous Empyrean Sapphire",[32290]="4Design: Brilliant Lionseye",[32291]="4Design: Smooth Lionseye",[32292]="4Design: Rigid Lionseye",[32293]="4Design: Gleaming Lionseye",
	[32294]="4Design: Thick Lionseye",[32299]="4Design: Balanced Shadowsong Amethyst",[32300]="4Design: Infused Shadowsong Amethyst",[32301]="4Design: Glowing Shadowsong Amethyst",
	[32302]="4Design: Royal Shadowsong Amethyst",[32304]="4Design: Potent Pyrestone",[32305]="4Design: Luminous Pyrestone",[32306]="4Design: Glinting Pyrestone",[32308]="4Design: Wicked Pyrestone",
	[32309]="4Design: Enduring Seaspray Emerald",[32310]="4Design: Radiant Seaspray Emerald",[32311]="4Design: Dazzling Seaspray Emerald",[32312]="4Design: Jagged Seaspray Emerald",
	[32314]="4Green Riding Nether Ray",[32316]="4Purple Riding Nether Ray",[32317]="4Red Riding Nether Ray",[32318]="4Silver Riding Nether Ray",[32319]="4Blue Riding Nether Ray",[32388]="1Shadow Dust",
	[32429]="1Pattern: Boots of Shackled Souls",[32430]="1Pattern: Bracers of Shackled Souls",[32431]="1Pattern: Greaves of Shackled Souls",[32432]="1Pattern: Waistguard of Shackled Souls",
	[32433]="1Pattern: Redeemed Soul Moccasins",[32434]="1Pattern: Redeemed Soul Wristguards",[32435]="1Pattern: Redeemed Soul Legguards",[32436]="1Pattern: Redeemed Soul Cinch",
	[32437]="1Pattern: Soulguard Slippers",[32438]="1Pattern: Soulguard Bracers",[32439]="1Pattern: Soulguard Leggings",[32440]="1Pattern: Soulguard Girdle",[32441]="1Plans: Shadesteel Sabots",
	[32442]="1Plans: Shadesteel Bracers",[32443]="1Plans: Shadesteel Greaves",[32444]="1Plans: Shadesteel Girdle",[32445]="1Skyguard Tabard",[32447]="1Pattern: Night's End",[32458]="4Ashes of Al'ar",
	[32485]="4Ashtongue Talisman of Valor",[32486]="4Ashtongue Talisman of Equilibrium",[32487]="4Ashtongue Talisman of Swiftness",[32488]="4Ashtongue Talisman of Insight",
	[32489]="4Ashtongue Talisman of Zeal",[32490]="4Ashtongue Talisman of Acumen",[32491]="4Ashtongue Talisman of Vision",[32492]="4Ashtongue Talisman of Lethality",
	[32493]="4Ashtongue Talisman of Shadows",[32506]="2Netherwing Egg",[32538]="3Skywitch's Drape",[32539]="3Skyguard's Drape",[32588]="3Banana Charm",[32616]="3Egbert's Egg",[32617]="3Sleepy Willy",
	[32622]="3Elekk Training Collar",[32643]="1Darkrune",[32645]="4Crystalline Crossbow",[32647]="4Shard-bound Bracers",[32648]="4Vortex Walking Boots",[32650]="3Cerulean Crystal Rod",
	[32651]="4Crystal Orb of Enlightenment",[32652]="3Ogri'la Aegis",[32653]="3Apexis Cloak",[32654]="3Crystalforged Trinket",[32715]="2Akkarai's Talons",[32716]="2Gezzarak's Claws",
	[32717]="2Karrog's Spine",[32718]="2Vakkiz's Scale",[32721]="1Skyguard Rations",[32722]="1Enriched Terocone Juice",[32768]="4Reins of the Raven Lord",[32770]="4Skyguard Silver Cross",
	[32771]="4Airman's Ribbon of Gallantry",[32783]="1Blue Ogre Brew",[32784]="1Red Ogre Brew",[32828]="1Ogri'la Tabard",[32857]="4Reins of the Onyx Netherwing Drake",
	[32858]="4Reins of the Azure Netherwing Drake",[32859]="4Reins of the Cobalt Netherwing Drake",[32860]="4Reins of the Purple Netherwing Drake",[32861]="4Reins of the Veridian Netherwing Drake",
	[32862]="4Reins of the Violet Netherwing Drake",[32882]="3Hellfire Shot",[32883]="3Felbane Slugs",[33124]="3Pattern: Cloak of Darkness",[33148]="3Formula: Enchant Cloak - Dodge",
	[33149]="3Formula: Enchant Cloak - Stealth",[33150]="3Formula: Enchant Cloak - Subtlety",[33151]="3Formula: Enchant Cloak - Subtlety",[33152]="3Formula: Enchant Gloves - Superior Agility",
	[33153]="3Formula: Enchant Gloves - Threat",[33154]="3Sinister Squashling",[33155]="1Design: Kailee's Rose",[33156]="1Design: Crimson Sun",[33157]="1Design: Falling Star",
	[33158]="1Design: Stone of Blades",[33159]="1Design: Blood of Amber",[33160]="1Design: Facet of Eternity",[33165]="1Formula: Enchant Weapon - Greater Agility",[33176]="3Flying Broom",
	[33182]="4Swift Flying Broom",[33189]="2Rickety Magic Broom",[33205]="4Pattern: Shadowprowler's Chestguard",[33209]="2Recipe: Flask of Chromatic Wonder",[33305]="1Design: Don Julio's Heart",
	[33622]="3Design: Relentless Earthstorm Diamond",[33809]="4Amani War Bear",[33816]="3Toothy's Bucket",[33818]="3Muckbreath's Bucket",[33976]="3Brewfest Ram",[33977]="4Swift Brewfest Ram",
	[33993]="3Mojo",[33999]="4Cenarion War Hippogryph",[34060]="3Flying Machine Control",[34061]="4Turbo-Charged Flying Machine Control",[34092]="4Merciless Nether Drake",[34129]="4Swift Warstrider",
	[34172]="1Pattern: Drums of Speed",[34173]="1Pattern: Drums of Speed",[34174]="1Pattern: Drums of Restoration",[34175]="1Pattern: Drums of Restoration",
	[34200]="1Pattern: Quiver of a Thousand Feathers",[34201]="1Pattern: Netherscale Ammo Pouch",[34218]="1Pattern: Netherscale Ammo Pouch",[34478]="3Tiny Sporebat",[34492]="3Rocket Chicken",
	[34493]="4Dragon Kite",[34535]="1Azure Whelpling",[34581]="4Mysterious Arrow",[34582]="4Mysterious Shell",[34665]="3Bombardier's Blade",[34666]="3The Sunbreaker",[34667]="3Archmage's Guile",
	[34670]="3Seeker's Gavel",[34671]="3K'iru's Presage",[34672]="3Inuuro's Blade",[34673]="3Legionfoe",[34674]="3Truestrike Crossbow",[34675]="4Sunward Crest",[34676]="4Dawnforged Defender",
	[34677]="4Shattered Sun Pendant of Restoration",[34678]="4Shattered Sun Pendant of Acumen",[34679]="4Shattered Sun Pendant of Might",[34680]="4Shattered Sun Pendant of Resolve",
	[34780]="1Naaru Ration",[34872]="1Formula: Void Shatter",[34955]="3Scorched Stone",[35188]="1Nesingwary Lackey Ear",[35221]="1Tabard of the Shattered Sun",
	[35238]="1Design: Balanced Shadowsong Amethyst",[35239]="1Design: Glowing Shadowsong Amethyst",[35240]="1Design: Infused Shadowsong Amethyst",[35241]="1Design: Royal Shadowsong Amethyst",
	[35242]="1Design: Shifting Shadowsong Amethyst",[35243]="1Design: Sovereign Shadowsong Amethyst",[35244]="1Design: Bold Crimson Spinel",[35245]="1Design: Bright Crimson Spinel",
	[35246]="1Design: Delicate Crimson Spinel",[35247]="1Design: Flashing Crimson Spinel",[35248]="1Design: Runed Crimson Spinel",[35249]="1Design: Subtle Crimson Spinel",
	[35250]="1Design: Teardrop Crimson Spinel",[35251]="1Design: Dazzling Seaspray Emerald",[35252]="1Design: Enduring Seaspray Emerald",[35253]="1Design: Jagged Seaspray Emerald",
	[35254]="1Design: Radiant Seaspray Emerald",[35255]="1Design: Brilliant Lionseye",[35256]="1Design: Gleaming Lionseye",[35257]="1Design: Great Lionseye",[35258]="1Design: Mystic Lionseye",
	[35259]="1Design: Rigid Lionseye",[35260]="1Design: Smooth Lionseye",[35261]="1Design: Thick Lionseye",[35262]="1Design: Lustrous Empyrean Sapphire",[35263]="1Design: Solid Empyrean Sapphire",
	[35264]="1Design: Sparkling Empyrean Sapphire",[35265]="1Design: Stormy Empyrean Sapphire",[35266]="1Design: Glinting Pyrestone",[35267]="1Design: Inscribed Pyrestone",
	[35268]="1Design: Luminous Pyrestone",[35269]="1Design: Potent Pyrestone",[35270]="1Design: Veiled Pyrestone",[35271]="1Design: Wicked Pyrestone",[35322]="3Design: Quick Dawnstone",
	[35323]="3Design: Reckless Noble Topaz",[35325]="3Design: Forceful Talasite",[35328]="3Dreadweave Gloves",[35329]="3Dreadweave Hood",[35330]="3Dreadweave Leggings",[35331]="3Dreadweave Mantle",
	[35332]="3Dreadweave Robe",[35333]="3Mooncloth Cowl",[35334]="3Mooncloth Legguards",[35335]="3Mooncloth Mitts",[35336]="3Mooncloth Shoulderpads",[35337]="3Mooncloth Vestments",
	[35338]="3Satin Gloves",[35339]="3Satin Hood",[35340]="3Satin Leggings",[35341]="3Satin Mantle",[35342]="3Satin Robe",[35343]="3Evoker's Silk Amice",[35344]="3Evoker's Silk Cowl",
	[35345]="3Evoker's Silk Handguards",[35346]="3Evoker's Silk Raiment",[35347]="3Evoker's Silk Trousers",[35349]="3Snarly's Bucket",[35350]="3Chuck's Bucket",[35356]="3Dragonhide Gloves",
	[35357]="3Dragonhide Helm",[35358]="3Dragonhide Legguards",[35359]="3Dragonhide Spaulders",[35360]="3Dragonhide Robe",[35361]="3Kodohide Gloves",[35362]="3Kodohide Helm",
	[35363]="3Kodohide Legguards",[35364]="3Kodohide Spaulders",[35365]="3Kodohide Robe",[35366]="3Opportunist's Leather Gloves",[35367]="3Opportunist's Leather Helm",
	[35368]="3Opportunist's Leather Legguards",[35369]="3Opportunist's Leather Spaulders",[35370]="3Opportunist's Leather Tunic",[35371]="3Wyrmhide Gloves",[35372]="3Wyrmhide Helm",
	[35373]="3Wyrmhide Legguards",[35374]="3Wyrmhide Spaulders",[35375]="3Wyrmhide Robe",[35376]="3Stalker's Chain Armor",[35377]="3Stalker's Chain Gauntlets",[35378]="3Stalker's Chain Helm",
	[35379]="3Stalker's Chain Leggings",[35380]="3Stalker's Chain Spaulders",[35381]="3Seer's Linked Armor",[35382]="3Seer's Linked Gauntlets",[35383]="3Seer's Linked Helm",
	[35384]="3Seer's Linked Leggings",[35385]="3Seer's Linked Spaulders",[35386]="3Seer's Mail Armor",[35387]="3Seer's Mail Gauntlets",[35388]="3Seer's Mail Helm",[35389]="3Seer's Mail Leggings",
	[35390]="3Seer's Mail Spaulders",[35391]="3Seer's Ringmail Chestguard",[35392]="3Seer's Ringmail Gloves",[35393]="3Seer's Ringmail Headpiece",[35394]="3Seer's Ringmail Legguards",
	[35395]="3Seer's Ringmail Shoulderpads",[35402]="3Crusader's Ornamented Chestplate",[35403]="3Crusader's Ornamented Gloves",[35404]="3Crusader's Ornamented Headguard",
	[35405]="3Crusader's Ornamented Leggings",[35406]="3Crusader's Ornamented Spaulders",[35407]="3Savage Plate Chestpiece",[35408]="3Savage Plate Gauntlets",[35409]="3Savage Plate Helm",
	[35410]="3Savage Plate Legguards",[35411]="3Savage Plate Shoulders",[35412]="3Crusader's Scaled Chestpiece",[35413]="3Crusader's Scaled Gauntlets",[35414]="3Crusader's Scaled Helm",
	[35415]="3Crusader's Scaled Legguards",[35416]="3Crusader's Scaled Shoulders",[35464]="3Dreadweave Robe",[35465]="3Evoker's Silk Amice",[35466]="3Satin Hood",[35467]="3Mooncloth Vestments",
	[35468]="3Opportunist's Leather Gloves",[35469]="3Dragonhide Robe",[35470]="3Kodohide Spaulders",[35471]="3Wyrmhide Gloves",[35472]="3Seer's Mail Armor",[35473]="3Seer's Ringmail Gloves",
	[35474]="3Seer's Linked Helm",[35475]="3Stalker's Chain Gauntlets",[35476]="3Crusader's Ornamented Spaulders",[35477]="3Crusader's Scaled Gauntlets",[35478]="3Savage Plate Helm",
	[35500]="1Formula: Enchant Chest - Defense",[35502]="1Design: Eternal Earthstorm Diamond",[35504]="3Phoenix Hatchling",[35505]="1Design: Ember Skyfire Diamond",[35513]="4Swift White Hawkstrider",
	[35693]="4Figurine - Empyrean Tortoise",[35695]="1Design: Figurine - Empyrean Tortoise",[35696]="1Design: Figurine - Khorium Boar",[35697]="1Design: Figurine - Crimson Serpent",
	[35698]="1Design: Figurine - Shadowsong Panther",[35699]="1Design: Figurine - Seaspray Albatross",[35700]="4Figurine - Crimson Serpent",[35702]="4Figurine - Shadowsong Panther",
	[35708]="1Design: Regal Nightseye",[35752]="1Recipe: Guardian's Alchemist Stone",[35753]="1Recipe: Sorcerer's Alchemist Stone",[35754]="1Recipe: Redeemer's Alchemist Stone",
	[35755]="1Recipe: Assassin's Alchemist Stone",[35762]="4Design: Reckless Pyrestone",[35763]="4Design: Quick Lionseye",[35764]="4Design: Steady Seaspray Emerald",
	[35765]="4Design: Forceful Seaspray Emerald",[35766]="4Design: Steady Seaspray Emerald",[35767]="4Design: Reckless Pyrestone",[35768]="4Design: Quick Lionseye",
	[35769]="4Design: Forceful Seaspray Emerald",[35906]="4Reins of the Black War Elekk",[37011]="3Magic Broom",[37012]="4The Horseman's Reins",[37297]="3Gold Medallion",[37298]="3Competitor's Souvenir",
	[37504]="1Design: Purified Shadowsong Amethyst",[37676]="4Vengeful Nether Drake",[37719]="4Swift Zhevra",[37827]="3Brewfest Kodo",[37828]="4Great Brewfest Kodo",[38050]="3Soul-Trader Beacon",
	[38229]="1Pattern: Mycah's Botanical Bag",[38452]="3Bulwark of the Warchief",[38453]="3Shield of the Lion-hearted",[38454]="3Warsong Punisher",[38455]="3Hammer of the Alliance Vanguard",
	[38456]="3Sin'dorei Recurve Bow",[38457]="3Sawed-off Hand Cannon",[38458]="3Darkspear Orb",[38459]="3Orb of the Eastern Kingdoms",[38460]="3Charged Wand of the Cleft",[38461]="3Warsong Shanker",
	[38462]="3Warsong Stormshield",[38463]="3Lordaeron's Resolve",[38464]="3Gnomish Magician's Quill",[38465]="3Vanguard Soldier's Dagger",[38506]="3Don Carlos' Famous Hat",[38628]="3Nether Ray Fry",
	[38658]="3Vampiric Batling",[39286]="3Frosty's Collar",[39656]="3Tyrael's Hilt",[39878]="1Mysterious Egg",[39896]="1Tickbird Hatchling",[39898]="1Cobra Hatchling",[39899]="1White Tickbird Hatchling",
	[39973]="3Ghostly Skull",[40653]="3Reeking Pet Carrier",[40775]="4Winged Steed of the Ebon Blade",[41133]="3Unhatched Mr. Chilly",[41508]="4Mechano-hog",[41561]="2Design: Reckless Huge Citrine",
	[41562]="2Design: Deadly Huge Citrine",[41567]="2Design: Vivid Dark Jade",[41568]="2Design: Seer's Dark Jade",[41574]="2Design: Defender's Shadow Crystal",[41718]="3Design: Runed Scarlet Ruby",
	[41720]="3Design: Smooth Autumn's Glow",[41721]="3Design: Wicked Monarch Topaz",[41722]="3Design: Glimmering Monarch Topaz",[41723]="3Design: Jagged Forest Emerald",
	[41724]="3Design: Sundered Forest Emerald",[41725]="3Design: Glowing Twilight Opal",[41726]="3Design: Guardian's Twilight Opal",[42183]="1Pattern: Abyssal Bag",[42184]="1Pattern: Glacial Bag",
	[42185]="1Pattern: Mysterious Bag",[42187]="1Pattern: Brilliant Spellthread",[42188]="1Pattern: Sapphire Spellthread",[42341]="3Figurine - Ruby Hare",[42780]="1Relic of Ulduar",
	[42922]="3Swords Deck",[43039]="2Rogues Deck",[43089]="1Vrykul Bones",[43154]="1Tabard of the Argent Crusade",[43155]="1Tabard of the Ebon Blade",[43156]="1Tabard of the Wyrmrest Accord",
	[43157]="1Tabard of the Kirin Tor",[43298]="2Beautiful Chalcedony Necklace",[43516]="4Brutal Nether Drake",[43599]="3Big Blizzard Bear",[43698]="3Giant Sewer Rat",
	[43951]="4Reins of the Bronze Drake",[43952]="4Reins of the Azure Drake",[43953]="4Reins of the Blue Drake",[43954]="4Reins of the Twilight Drake",[43955]="4Reins of the Red Drake",
	[43956]="4Reins of the Black War Mammoth",[43958]="4Reins of the Ice Mammoth",[43959]="4Reins of the Grand Black War Mammoth",[43961]="4Reins of the Grand Ice Mammoth",
	[43962]="4Reins of the White Polar Bear",[43986]="4Reins of the Black Drake",[44049]="1Freshly-Speared Emperor Salmon",[44050]="4Mastercraft Kalu'ak Fishing Pole",
	[44051]="3Traditional Flensing Knife",[44052]="3Totemic Purification Rod",[44053]="3Whale-Stick Harpoon",[44054]="3Whale-Skin Breastplate",[44055]="3Whale-Skin Vest",
	[44057]="3Ivory-Reinforced Chestguard",[44058]="3Whalebone Carapace",[44059]="3Cuttlefish Scale Breastplate",[44060]="3Cuttlefish Tooth Ringmail",[44061]="3Pigment-Stained Robes",
	[44062]="3Turtle-Minders Robe",[44064]="1Nepeta Leaf",[44065]="1Oracle Secret Solution",[44071]="1Slow-Roasted Eel",[44072]="1Roasted Mystery Beast",[44073]="4Frenzyheart Insignia of Fury",
	[44074]="4Oracle Talisman of Ablution",[44077]="4Reins of the Black War Mammoth",[44080]="4Reins of the Ice Mammoth",[44083]="4Reins of the Grand Black War Mammoth",
	[44086]="4Reins of the Grand Ice Mammoth",[44104]="3Fishy Cinch",[44106]="3Glitterscale Wrap",[44108]="3Shinygem Rod",[44109]="3Toothslice Helm",[44110]="3Sharkjaw Cap",
	[44111]="3Gold Star Spaulders",[44112]="3Glimmershell Shoulder Protectors",[44116]="3Muddied Crimson Gloves",[44117]="3Azure Strappy Pants",[44118]="3Stolen Vrykul Harpoon",
	[44120]="3Giant-Sized Gauntlets",[44121]="3Sparkly Shiny Gloves",[44122]="3Scavenged Feathery Leggings",[44123]="3Discarded Titanium Legplates",[44129]="3Lesser Inscription of the Storm",
	[44130]="3Lesser Inscription of the Crag",[44131]="3Lesser Inscription of the Axe",[44132]="3Lesser Inscription of the Pinnacle",[44137]="3Arcanum of the Frosty Soul",
	[44138]="3Arcanum of Toxic Warding",[44139]="3Arcanum of the Fleeing Shadow",[44140]="3Arcanum of the Eclipsed Moon",[44141]="3Arcanum of the Flame's Soul",[44151]="4Reins of the Blue Proto-Drake",
	[44160]="4Reins of the Red Proto-Drake",[44164]="4Reins of the Black Proto-Drake",[44166]="3Lightblade Rivener",[44167]="3Shroud of Dedicated Research",[44168]="4Reins of the Time-Lost Proto-Drake",
	[44170]="3Helm of the Majestic Stag",[44171]="3Spaulders of Grounded Lightning",[44173]="3Flameheart Spell Scalpel",[44174]="3Stave of Shrouded Mysteries",[44175]="4Reins of the Plagued Proto-Drake",
	[44176]="3Girdle of the Warrior Magi",[44177]="4Reins of the Violet Proto-Drake",[44178]="4Reins of the Albino Drake",[44179]="3Mind-Expanding Leggings",[44180]="4Robes of Crackling Flame",
	[44181]="4Ghostflicker Waistband",[44182]="4Boots of Twinkling Stars",[44183]="4Fireproven Gauntlets",[44184]="3Mages Deck",[44185]="3Demons Deck",[44187]="3Fang of Truth",
	[44188]="3Cloak of Peaceful Resolutions",[44189]="3Giant Ring Belt",[44190]="3Spaulders of Frozen Knives",[44192]="3Stalactite Chopper",[44193]="3Broken Stalactite",[44194]="3Giant-Friend Kilt",
	[44195]="3Spaulders of the Giant Lords",[44196]="3Sash of the Wizened Wyrm",[44197]="3Bracers of Accorded Courtesy",[44198]="3Breastplate of the Solemn Council",[44199]="3Gavel of the Brewing Storm",
	[44200]="3Ancestral Sinew Wristguards",[44201]="3Sabatons of Draconic Vigor",[44202]="4Sandals of Crimson Fury",[44203]="4Dragonfriend Bracers",[44204]="4Grips of Fierce Pronouncements",
	[44205]="4Legplates of Bloody Reprisal",[44214]="3Purifying Torch",[44216]="3Cloak of Holy Extermination",[44223]="4Reins of the Black War Bear",[44224]="4Reins of the Black War Bear",
	[44225]="4Reins of the Armored Brown Bear",[44226]="4Reins of the Armored Brown Bear",[44230]="4Reins of the Wooly Mammoth",[44231]="4Reins of the Wooly Mammoth",
	[44234]="4Reins of the Traveler's Tundra Mammoth",[44235]="4Reins of the Traveler's Tundra Mammoth",[44239]="3Standard Issue Legguards",[44240]="3Special Issue Legplates",[44241]="3Unholy Persuader",
	[44242]="3Dark Soldier Cape",[44243]="3Toxin-Tempered Sabatons",[44244]="3Argent Skeleton Crusher",[44245]="3Zombie Sweeper Shotgun",[44247]="3Fang-Deflecting Faceguard",
	[44248]="3Battle Mender's Helm",[44249]="3Runeblade of Demonstrable Power",[44250]="3Reaper of Dark Souls",[44256]="3Sterile Flesh-Handling Gloves",[44257]="3Spaulders of the Black Arrow",
	[44258]="3Wound-Binder's Wristguards",[44259]="4Prisms Deck",[44276]="4Chaos Deck",[44283]="4Signet of Hopeful Light",[44294]="4Undeath Deck",[44295]="4Polished Regimental Hauberk",
	[44296]="4Helm of Purified Thoughts",[44297]="4Boots of the Neverending Path",[44302]="4Belt of Dark Mending",[44303]="4Darkheart Chestguard",[44305]="4Kilt of Dark Mercy",
	[44306]="4Death-Inured Sabatons",[44326]="4Nobles Deck",[44413]="4Mekgineer's Chopper",[44502]="4Schematic: Mechano-hog",[44503]="4Schematic: Mekgineer's Chopper",
	[44509]="3Pattern: Trapper's Traveling Pack",[44510]="3Pattern: Mammoth Mining Bag",[44511]="3Pattern: Dragonscale Ammo Pouch",[44512]="3Pattern: Nerubian Reinforced Quiver",[44554]="3Flying Carpet",
	[44558]="4Magnificent Flying Carpet",[44581]="4Heroic Key to the Focusing Iris",[44582]="4Key to the Focusing Iris",[44689]="4Armored Snowy Gryphon",[44690]="4Armored Blue Wind Rider",
	[44707]="4Reins of the Green Proto-Drake",[44717]="1Disgusting Jar",[44721]="1Proto-Drake Whelp",[44723]="3Nurtured Penguin Egg",[44724]="1Everfrost Chip",[44738]="3Kirin Tor Familiar",
	[44794]="3Spring Rabbit's Foot",[44810]="3Turkey Cage",[44819]="1Baby Blizzard Bear",[44822]="1Albino Snake",[44841]="3Little Fawn's Salt Lick",[44842]="4Red Dragonhawk Mount",
	[44843]="4Blue Dragonhawk Mount",[44937]="3Plans: Titanium Plating",[44938]="3Plans: Titanium Plating",[44965]="3Teldrassil Sproutling",[44970]="3Dun Morogh Cub",[44971]="3Tirisfal Batling",
	[44973]="3Durotar Scorpion",[44974]="3Elwynn Lamb",[44980]="3Mulgore Hatchling",[44982]="3Enchanted Broom",[44983]="3Strand Crawler",[44984]="3Ammen Vale Lashling",[44998]="3Argent Squire",
	[45002]="3Mechanopeep",[45022]="3Argent Gruntling",[45125]="4Stormwind Steed",[45180]="3Murkimus' Little Spear",[45586]="4Ironforge Ram",[45589]="4Gnomeregan Mechanostrider",[45590]="4Exodar Elekk",
	[45591]="4Darnassian Nightsaber",[45592]="4Thunder Bluff Kodo",[45593]="4Darkspear Raptor",[45595]="4Orgrimmar Wolf",[45596]="4Silvermoon Hawkstrider",[45597]="4Forsaken Warhorse",
	[45606]="3Sen'jin Fetish",[45693]="4Mimiron's Head",[45725]="4Argent Hippogryph",[45774]="1Pattern: Emerald Bag",[45796]="1Celestial Planetarium Key",[45798]="1Heroic Celestial Planetarium Key",
	[45801]="4Reins of the Ironbound Proto-Drake",[45802]="4Reins of the Rusted Proto-Drake",[46005]="1Sealed Vial of Poison",[46099]="3Horn of the Black Wolf",[46100]="3White Kodo",
	[46102]="4Whistle of the Venomhide Ravasaur",[46109]="3Sea Turtle",[46171]="4Furious Gladiator's Frost Wyrm",[46308]="3Black Skeletal Horse",[46398]="1Calico Cat",[46544]="3Curious Wolvar Pup",
	[46545]="3Curious Oracle Hatchling",[46707]="3Pint-Sized Pink Pachyderm",[46708]="4Deadly Gladiator's Frost Wyrm",[46743]="4Swift Purple Raptor",[46744]="4Swift Moonsaber",[46745]="4Great Red Elekk",
	[46746]="4White Skeletal Warhorse",[46747]="4Turbostrider",[46748]="4Swift Violet Ram",[46749]="4Swift Burgundy Wolf",[46750]="4Great Golden Kodo",[46751]="4Swift Red Hawkstrider",
	[46752]="4Swift Gray Steed",[46755]="4Great Golden Kodo",[46756]="4Great Red Elekk",[46758]="4Swift Gray Steed",[46759]="4Swift Moonsaber",[46760]="4Swift Purple Raptor",
	[46761]="4Swift Red Hawkstrider",[46762]="4Swift Violet Ram",[46763]="4Turbostrider",[46764]="4White Skeletal Warhorse",[46767]="3Warbot Ignition Key",[46778]="4Magic Rooster Egg",
	[46802]="3Heavy Murloc Egg",[46813]="4Silver Covenant Hippogryph",[46814]="4Sunreaver Dragonhawk",[46815]="4Quel'dorei Steed",[46816]="4Sunreaver Hawkstrider",[46817]="1Silver Covenant Tabard",
	[46818]="1Sunreaver Tabard",[46820]="3Shimmering Wyrmling",[46821]="3Shimmering Wyrmling",[46831]="1Macabre Marionette",[47100]="3Reins of the Striped Dawnsaber",[47101]="4Ochre Skeletal Warhorse",
	[47179]="4Argent Charger",[47180]="4Argent Warhorse",[47840]="4Relentless Gladiator's Frost Wyrm",[48112]="1Darting Hatchling",[48114]="1Deviate Hatchling",[48116]="1Gundrak Hatchling",
	[48118]="1Leaping Hatchling",[48120]="1Obsidian Hatchling",[48122]="1Ravasaur Hatchling",[48124]="1Razormaw Hatchling",[48126]="1Razzashi Hatchling",[48681]="1Waterlogged Recipe",
	[49044]="4Swift Alliance Steed",[49046]="4Swift Horde Wolf",[49096]="4Crusader's White Warhorse",[49098]="4Crusader's Black Warhorse",[49282]="4Big Battle Bear",
	[49283]="3Reins of the Spectral Tiger",[49284]="4Reins of the Swift Spectral Tiger",[49285]="3X-51 Nether-Rocket",[49286]="4X-51 Nether-Rocket X-TREME",[49287]="4Tuskarr Kite",
	[49343]="3Spectral Tiger Cub",[49362]="1Onyxian Whelpling",[49636]="4Reins of the Onyxian Drake",[49646]="3Core Hound Pup",[49662]="3Gryphon Hatchling",[49663]="3Wind Rider Cub",
	[49665]="3Pandaren Monk",[49693]="3Lil' Phylactery",[49912]="3Perky Pug",[49953]="4Pattern: Leggings of Woven Death",[49954]="4Pattern: Deathfrost Boots",[49955]="4Pattern: Lightweave Leggings",
	[49956]="4Pattern: Sandals of Consecration",[49957]="4Pattern: Legwraps of Unleashed Nature",[49958]="4Pattern: Blessed Cenarion Boots",[49959]="4Pattern: Bladeborn Leggings",
	[49961]="4Pattern: Footpads of Impending Death",[49962]="4Pattern: Lightning-Infused Leggings",[49963]="4Pattern: Earthsoul Boots",[49965]="4Pattern: Draconic Bonesplinter Legguards",
	[49966]="4Pattern: Rock-Steady Treads",[49969]="4Plans: Puresteel Legplates",[49970]="4Plans: Protectors of Life",[49971]="4Plans: Legplates of Painful Death",
	[49972]="4Plans: Hellfrozen Bonegrinders",[49973]="4Plans: Pillars of Might",[49974]="4Plans: Boots of Kingly Upheaval",[50250]="4Big Love Rocket",[50289]="1Blacktip Shark",
	[50335]="7Greater Inscription of the Axe",[50336]="7Greater Inscription of the Crag",[50337]="7Greater Inscription of the Pinnacle",[50338]="7Greater Inscription of the Storm",
	[50367]="7Arcanum of Torment",[50368]="7Arcanum of Burning Mysteries",[50369]="7Arcanum of the Stalwart Protector",[50370]="7Arcanum of Blissful Mending",[50372]="7Arcanum of the Savage Gladiator",
	[50373]="7Arcanum of the Savage Gladiator",[50435]="4Wrathful Gladiator's Frost Wyrm",[50446]="3Toxic Wasteling",[50818]="4Invincible's Reins",
	[51954]="4Reins of the Bloodbathed Frostbrood Vanquisher",[51955]="4Reins of the Icebound Frostbrood Vanquisher",[52022]="4Plans: Shatter Rounds",[52023]="4Plans: Iceblade Arrow",
	[52200]="4Reins of the Crimson Deathcharger",[53641]="3Ice Chip",[54068]="4Wooly White Rhino",[54069]="4Blazing Hippogryph",[54436]="3Blue Clockwork Rocket Bot",[54797]="4Frosty Flying Carpet",
	[54811]="4Celestial Steed",[54847]="3Lil' XT",[54857]="3Murkimus' Little Spear",[54860]="4X-53 Touring Rocket",[56806]="3Mini Thor",
}
-- achievements that belong to one dungeon, raid or battleground, by the name the game gives the place
D.inside = {
	["Kalimdor"] = { 610, 611, 617 },
	["Alterac Valley"] = { 218, 219, 220, 221, 222, 223, 224, 225, 226, 582, 873, 1151, 1164, 1166 },
	["Scarlet Monastery"] = { 637 },
	["Zul'Farrak"] = { 639 },
	["Blackrock Spire"] = { 2188 },
	["Blackrock Depths"] = { 295 },
	["Onyxia's Lair"] = { 4396, 4397, 4402, 4403, 4404, 4405, 4406, 4407 },
	["Opening of the Dark Portal"] = { 676 },
	["Scholomance"] = { 645 },
	["Stratholme"] = { 646 },
	["Dire Maul"] = { 644 },
	["Warsong Gulch"] = { 166, 167, 168, 199, 200, 201, 202, 203, 204, 206, 207, 872, 1251, 1252, 1259, 1502 },
	["Arathi Basin"] = { 73, 154, 155, 156, 157, 158, 159, 161, 162, 165, 583, 584 },
	["Outland"] = { 613, 618, 1024, 1027, 1225, 1311, 1312 },
	["Naxxramas"] = { 562, 563, 564, 565, 566, 567, 568, 569, 572, 573, 574, 575, 578, 579, 1402, 1856, 1857, 1858, 1859, 1996, 2139, 2146, 2147, 2176, 2177, 2178, 2179, 2180, 2181, 2182, 2183, 2184, 2185, 2186, 2187 },
	["Hellfire Citadel: The Blood Furnace"] = { 648, 668 },
	["Hellfire Citadel: Ramparts"] = { 667 },
	["Coilfang: The Underbog"] = { 670 },
	["Coilfang: The Slave Pens"] = { 649, 669 },
	["Tempest Keep: The Botanica"] = { 680 },
	["Tempest Keep: The Mechanar"] = { 679 },
	["Auchindoun: Sethekk Halls"] = { 674 },
	["Auchindoun: Mana-Tombs"] = { 671 },
	["Auchindoun: Auchenai Crypts"] = { 672 },
	["The Escape From Durnholde"] = { 673 },
	["Eye of the Storm"] = { 208, 209, 211, 212, 213, 214, 216, 233, 587, 783, 784, 1258 },
	["Northrend"] = { 293, 1396, 1517, 1717, 1718, 1723, 1727, 1737, 1751, 1755, 1956, 1957, 2094, 2095, 2199, 2476 },
	["Utgarde Keep"] = { 477, 489, 1919 },
	["Utgarde Pinnacle"] = { 488, 499, 1873, 2043, 2156, 2157 },
	["The Nexus"] = { 478, 490, 2036, 2037 },
	["The Oculus"] = { 487, 498, 1868, 1871, 2044, 2045, 2046 },
	["Magister's Terrace"] = { 682 },
	["The Culling of Stratholme"] = { 479, 500, 1817, 1872 },
	["Halls of Stone"] = { 485, 496, 1866, 2154, 2155 },
	["Drak'Tharon Keep"] = { 482, 493, 2039, 2057, 2151 },
	["Azjol-Nerub"] = { 480, 491, 1296, 1297, 1860 },
	["Halls of Lightning"] = { 486, 497, 1834, 1867, 2042 },
	["Ulduar"] = { 2886, 2887, 2888, 2889, 2890, 2891, 2892, 2893, 2903, 2904, 2905, 2906, 2907, 2908, 2909, 2910, 2911, 2912, 2913, 2914, 2915, 2916, 2917, 2918, 2919, 2921, 2923, 2924, 2925, 2926, 2927, 2928, 2929, 2930, 2931, 2932, 2933, 2934, 2935, 2936, 2937, 2938, 2939, 2940, 2941, 2942, 2943, 2944, 2945, 2946, 2947, 2948, 2951, 2952, 2953, 2954, 2955, 2956, 2959, 2960, 2961, 2962, 2963, 2965, 2967, 2968, 2969, 2970, 2971, 2972, 2973, 2974, 2975, 2976, 2977, 2978, 2979, 2980, 2981, 2982, 2983, 2984, 2985, 2989, 2995, 2996, 2997, 3002, 3003, 3004, 3005, 3006, 3007, 3008, 3009, 3010, 3011, 3012, 3013, 3014, 3015, 3016, 3017, 3036, 3037, 3056, 3057, 3058, 3059, 3076, 3077, 3097, 3098, 3117, 3118, 3138, 3141, 3157, 3158, 3159, 3161, 3162, 3163, 3164, 3176, 3177, 3178, 3179, 3180, 3181, 3182, 3183, 3184, 3185, 3186, 3187, 3188, 3189, 3237, 3259, 3316, 4539 },
	["Gundrak"] = { 484, 495, 1864, 2040, 2058, 2152 },
	["Strand of the Ancients"] = { 1308, 1309, 1310, 1757, 1761, 1762, 1763, 1764, 1765, 1766, 2189, 2190, 2191, 2192, 2193, 2200 },
	["Violet Hold"] = { 483, 494, 1816, 1865, 2041, 2153 },
	["The Obsidian Sanctum"] = { 456, 624, 625, 1876, 1877, 2047, 2048, 2049, 2050, 2051, 2052, 2053, 2054 },
	["The Eye of Eternity"] = { 622, 623, 1400, 1869, 1870, 1874, 1875, 2148, 2149 },
	["Ahn'kahet: The Old Kingdom"] = { 481, 492, 1862, 2038, 2056 },
	["Vault of Archavon"] = { 1721, 1722, 3136, 3137, 3836, 3837, 4585, 4586 },
	["Isle of Conquest"] = { 3776, 3777, 3845, 3846, 3847, 3848, 3849, 3850, 3851, 3852, 3853, 3855, 4176, 4177 },
	["Icecrown Citadel"] = { 4527, 4528, 4529, 4530, 4531, 4534, 4535, 4536, 4537, 4538, 4576, 4577, 4578, 4579, 4580, 4581, 4582, 4583, 4584, 4597, 4601, 4604, 4605, 4606, 4607, 4610, 4611, 4612, 4613, 4614, 4615, 4616, 4617, 4618, 4619, 4620, 4621, 4622, 4628, 4629, 4630, 4631, 4632, 4633, 4634, 4635 },
	["The Forge of Souls"] = { 4516, 4519, 4522, 4523 },
	["Trial of the Crusader"] = { 4078 },
	["Trial of the Champion"] = { 3778, 4296, 4297, 4298 },
	["Pit of Saron"] = { 4517, 4520, 4524, 4525 },
	["Halls of Reflection"] = { 4518, 4521, 4526 },
}
-- reputations: { achievement, the standing it takes, side, 1 when it takes nothing else }
D.repach = {
	["Alliance Vanguard"] = { { 1012, 8, "A", 1 } },
	["Argent Crusade"] = { { 947, 8, "", 1 } },
	["Argent Dawn"] = { { 946, 8, "", 1 } },
	["Ashtongue Deathsworn"] = { { 958, 8, "", 1 } },
	["Bloodsail Buccaneers"] = { { 2336, 6, "", 0 } },
	["Booty Bay"] = { { 2336, 8, "", 0 } },
	["Brood of Nozdormu"] = { { 956, 8, "", 1 } },
	["Cenarion Circle"] = { { 953, 8, "", 0 } },
	["Cenarion Expedition"] = { { 763, 8, "H", 0 }, { 764, 8, "A", 0 }, { 953, 8, "", 0 } },
	["Darkmoon Faire"] = { { 2336, 8, "", 0 } },
	["Darkspear Trolls"] = { { 762, 8, "H", 0 }, { 2766, 8, "H", 0 } },
	["Darnassus"] = { { 948, 8, "A", 0 }, { 2760, 8, "A", 0 } },
	["Everlook"] = { { 2336, 8, "", 0 } },
	["Exodar"] = { { 948, 8, "A", 0 }, { 2761, 8, "A", 0 } },
	["Frenzyheart Tribe"] = { { 950, 8, "", 1 } },
	["Frostwolf Clan"] = { { 708, 8, "H", 1 } },
	["Gadgetzan"] = { { 2336, 8, "", 0 } },
	["Gnomeregan Exiles"] = { { 948, 8, "A", 0 }, { 2762, 8, "A", 0 } },
	["Honor Hold"] = { { 764, 8, "A", 0 } },
	["Horde Expedition"] = { { 1011, 8, "H", 1 } },
	["Hydraxian Waterlords"] = { { 955, 8, "", 1 } },
	["Ironforge"] = { { 948, 8, "A", 0 }, { 2763, 8, "A", 0 } },
	["Keepers of Time"] = { { 763, 8, "H", 0 }, { 764, 8, "A", 0 } },
	["Kirin Tor"] = { { 1008, 8, "", 1 } },
	["Knights of the Ebon Blade"] = { { 1009, 8, "", 1 } },
	["Kurenai"] = { { 899, 8, "A", 1 }, { 942, 8, "A", 0 } },
	["Lower City"] = { { 763, 8, "H", 0 }, { 764, 8, "A", 0 } },
	["Netherwing"] = { { 898, 8, "", 1 } },
	["Ogri'la"] = { { 896, 8, "", 1 } },
	["Orgrimmar"] = { { 762, 8, "H", 0 }, { 2765, 8, "H", 0 } },
	["Ratchet"] = { { 2336, 8, "", 0 } },
	["Ravenholdt"] = { { 2336, 8, "", 0 } },
	["Sha'tari Skyguard"] = { { 894, 8, "", 1 } },
	["Shattered Sun Offensive"] = { { 897, 8, "", 1 } },
	["Shen'dralar"] = { { 2336, 8, "", 0 } },
	["Silvermoon City"] = { { 762, 8, "H", 0 }, { 2767, 8, "H", 0 } },
	["Silverwing Sentinels"] = { { 713, 8, "A", 1 } },
	["Sporeggar"] = { { 900, 8, "", 1 }, { 942, 8, "A", 0 }, { 943, 8, "H", 0 } },
	["Stormpike Guard"] = { { 709, 8, "A", 1 } },
	["Stormwind"] = { { 948, 8, "A", 0 }, { 2764, 8, "A", 0 } },
	["The Ashen Verdict"] = { { 4598, 8, "", 1 } },
	["The Consortium"] = { { 902, 8, "", 1 } },
	["The Defilers"] = { { 710, 8, "H", 1 } },
	["The Kalu'ak"] = { { 949, 8, "", 1 } },
	["The League of Arathor"] = { { 711, 8, "A", 1 } },
	["The Mag'har"] = { { 901, 8, "H", 1 }, { 943, 8, "H", 0 } },
	["The Oracles"] = { { 951, 8, "", 1 } },
	["The Scale of the Sands"] = { { 959, 8, "", 1 } },
	["The Sha'tar"] = { { 763, 8, "H", 0 }, { 764, 8, "A", 0 } },
	["The Silver Covenant"] = { { 3676, 8, "A", 0 } },
	["The Sunreavers"] = { { 3677, 8, "H", 0 } },
	["The Violet Eye"] = { { 960, 8, "", 1 } },
	["The Wyrmrest Accord"] = { { 1007, 8, "", 1 } },
	["Thrallmar"] = { { 763, 8, "H", 0 } },
	["Thunder Bluff"] = { { 762, 8, "H", 0 }, { 2768, 8, "H", 0 } },
	["Timbermaw Hold"] = { { 944, 8, "", 1 }, { 942, 8, "A", 0 }, { 943, 8, "H", 0 } },
	["Undercity"] = { { 762, 8, "H", 0 }, { 2769, 8, "H", 0 } },
	["Warsong Outriders"] = { { 712, 8, "H", 1 } },
	["Zandalar Tribe"] = { { 957, 8, "", 1 } },
}
-- mounts and pets: the achievements nobody has without having (or being given) them
D.companionach = {
	[60025] = { 2143 }, -- Albino Drake
	[43688] = { 430 }, -- Amani War Bear
	[60114] = { 2076 }, -- Armored Brown Bear
	[60116] = { 2076 }, -- Armored Brown Bear
	[40192] = { 885 }, -- Ashes of Al'ar
	[58983] = { 415 }, -- Big Blizzard Bear
	[71342] = { 4627 }, -- Big Love Rocket
	[60118] = { 614 }, -- Black War Bear
	[60119] = { 619 }, -- Black War Bear
	[59785] = { 2080 }, -- Black War Mammoth
	[59788] = { 2080 }, -- Black War Mammoth
	[72808] = { 4602 }, -- Bloodbathed Frostbrood Vanquisher
	[61996] = { 2536, 2537 }, -- Blue Dragonhawk
	[58615] = { 2316 }, -- Brutal Nether Drake
	[43927] = { 893 }, -- Cenarion War Hippogryph
	[23214] = { 2358 }, -- Charger
	[68188] = { 4079, 4156 }, -- Crusader's Black Warhorse
	[68187] = { 4079, 4156 }, -- Crusader's White Warhorse
	[40614] = { 275 }, -- Egbert
	[36702] = { 882 }, -- Fiery Warhorse
	[23509] = { 706 }, -- Frostwolf Howler
	[61465] = { 2081 }, -- Grand Black War Mammoth
	[61467] = { 2081 }, -- Grand Black War Mammoth
	[61469] = { 2083 }, -- Grand Ice Mammoth
	[61470] = { 2083 }, -- Grand Ice Mammoth
	[48025] = { 980 }, -- Headless Horseman's Mount
	[59797] = { 2082 }, -- Ice Mammoth
	[59799] = { 2082 }, -- Ice Mammoth
	[72807] = { 4603 }, -- Icebound Frostbrood Vanquisher
	[72286] = { 4625 }, -- Invincible
	[63956] = { 2958 }, -- Ironbound Proto-Drake
	[61472] = { 1956 }, -- Kirin Tor Familiar
	[61991] = { 2516 }, -- Little Fawn
	[44744] = { 887 }, -- Merciless Nether Drake
	[63796] = { 4626 }, -- Mimiron's Head
	[53082] = { 414 }, -- Mini Tyrael
	[63318] = { 3618 }, -- Murkimus the Gladiator
	[75936] = { 3618 }, -- Murkimus the Gladiator
	[24696] = { 411 }, -- Murky
	[40634] = { 275 }, -- Peanut
	[70613] = { 4478 }, -- Perky Pug
	[61773] = { 3478, 3656 }, -- Plump Turkey
	[41252] = { 883 }, -- Raven Lord
	[61997] = { 2536, 2537 }, -- Red Dragonhawk
	[59961] = { 2136 }, -- Red Proto-Drake
	[26054] = { 424 }, -- Red Qiraji Battle Tank
	[17481] = { 729 }, -- Rivendare's Deathcharger
	[63963] = { 2957 }, -- Rusted Proto-Drake
	[42609] = { 292 }, -- Sinister Squashling
	[48406] = { 1637 }, -- Spirit of Competition
	[40990] = { 1250 }, -- Stinker
	[23510] = { 707 }, -- Stormpike Battle Charger
	[37015] = { 886 }, -- Swift Nether Drake
	[24242] = { 881 }, -- Swift Razzashi Raptor
	[46628] = { 884 }, -- Swift White Hawkstrider
	[24252] = { 880 }, -- Swift Zulian Tiger
	[61425] = { 2078 }, -- Traveler's Tundra Mammoth
	[61447] = { 2078 }, -- Traveler's Tundra Mammoth
	[49193] = { 888 }, -- Vengeful Nether Drake
	[64659] = { 3357 }, -- Venomhide Ravasaur
	[60024] = { 2144, 2145 }, -- Violet Proto-Drake
	[40613] = { 275 }, -- Willy
	[17229] = { 3356 }, -- Winterspring Frostsaber
	[59791] = { 2077 }, -- Wooly Mammoth
	[59793] = { 2077 }, -- Wooly Mammoth
}
-- the statistics that count the kills in a dungeon or raid, by its number
D.kills = {
	[33] = { 1092 },
	[36] = { 1091 },
	[189] = { 1093 },
	[209] = { 1094 },
	[229] = { 1096 },
	[230] = { 1095 },
	[249] = { 1098 },
	[269] = { 1076 },
	[309] = { 1102 },
	[329] = { 1097 },
	[409] = { 1099 },
	[469] = { 1100 },
	[531] = { 1101 },
	[532] = { 1083 },
	[533] = { 1361, 1362, 1363, 1364, 1365, 1366, 1367, 1368, 1369, 1370, 1371, 1372, 1373, 1374, 1375, 1376, 1377, 1378, 1379, 1380, 1381, 1382, 1383, 1384, 1385, 1386, 1387, 1388, 1389, 1390 },
	[540] = { 1078 },
	[542] = { 1068 },
	[544] = { 1086 },
	[545] = { 1077 },
	[546] = { 1072 },
	[547] = { 1071 },
	[548] = { 1087 },
	[550] = { 1088 },
	[552] = { 1081 },
	[553] = { 1080 },
	[554] = { 1079 },
	[555] = { 1075 },
	[556] = { 1074 },
	[557] = { 1069 },
	[558] = { 1073 },
	[560] = { 1070 },
	[564] = { 1089 },
	[565] = { 1085 },
	[568] = { 1084 },
	[574] = { 1242, 1504 },
	[575] = { 1240, 1514 },
	[576] = { 1231, 1505 },
	[578] = { 1239, 1513 },
	[580] = { 1090 },
	[585] = { 1082 },
	[595] = { 1241, 1515 },
	[599] = { 1237, 1511 },
	[600] = { 1234, 1508 },
	[601] = { 1232, 1506 },
	[602] = { 1238, 1512 },
	[603] = { 2856, 2857, 2858, 2859, 2860, 2861, 2862, 2863, 2864, 2865, 2866, 2867, 2868, 2869, 2872, 2873, 2874, 2875, 2879, 2880, 2881, 2882, 2883, 2884, 2885, 3256, 3257, 3258 },
	[604] = { 1236, 1510 },
	[608] = { 1235, 1509 },
	[615] = { 1392, 1393 },
	[616] = { 1391, 1394 },
	[619] = { 1233, 1507 },
	[624] = { 1753, 1754, 2870, 3236, 4074, 4075, 4657, 4658 },
	[631] = { 4639, 4640, 4641, 4642, 4643, 4644, 4645, 4646, 4647, 4648, 4650, 4651, 4652, 4653, 4654, 4655, 4656, 4659, 4660, 4661, 4662, 4663, 4664, 4665, 4666, 4667, 4668, 4669, 4670, 4671, 4672, 4673, 4677, 4678, 4679, 4680, 4681, 4682, 4683, 4684, 4685, 4686, 4687, 4688 },
	[632] = { 4713, 4714, 4715, 4716 },
	[649] = { 4028, 4029, 4030, 4031, 4032, 4033, 4034, 4035, 4036, 4037, 4038, 4039, 4040, 4041, 4042, 4043 },
	[650] = { 4018, 4019, 4022, 4023, 4024, 4025, 4026, 4027, 4048, 4049, 4050, 4051, 4052, 4053, 4054, 4055 },
	[658] = { 4717, 4718, 4719, 4720, 4721, 4728 },
	[668] = { 4722, 4723, 4724, 4725 },
	[724] = { 4820, 4821, 4822, 4823 },
}
