--[[
	ShaggyAlert: the list. Which harmful spells sound which alert, by the spell's name as the game writes it in
	English (the combat log gives the name; an alert goes by it, whoever casts it).
	  high   move, now: it is on the ground under you and it will kill you
	  low    something lesser that hurts because of where you stand
	  fail   a hit you could have stepped away from
	Written out for this addon from how the fights go. Breaths, cleaves and the like, which a tank is meant to
	take, are left out so that tanks are not alerted all fight long. Something missing or wrong for you:
	/salert add, /salert remove (and /salert last names what just hit you).
]]
local SA = ShaggyAlert
local Add = SA.Add

-- anywhere (also other players' spells, in battlegrounds and duels) ---------------------------------------------
Add("low", "Blizzard", "Flamestrike", "Rain of Fire", "Volley", "Hurricane", "Consecration", "Death and Decay", "Explosive Trap",
	"Hellfire", "Desecration", "Poison Cloud", "Fire Nova", "Magma Totem")

-- Naxxramas ------------------------------------------------------------------------------------------------------
Add("high", "Void Zone", "Consumption", "Locust Swarm", "Chill")
Add("fail", "Eruption", "Shadow Fissure", "Void Blast", "Positive Charge", "Negative Charge", "Plague Cloud")

-- The Obsidian Sanctum, The Eye of Eternity, Vault of Archavon, Onyxia ---------------------------------------------
Add("high", "Lava Strike", "Static Field", "Choking Cloud", "Flaming Cinder")
Add("fail", "Flame Tsunami", "Lightning Nova", "Deep Breath", "Tail Sweep")

-- Ulduar ---------------------------------------------------------------------------------------------------------
Add("high", "Scorch", "Devouring Flame", "Rune of Death", "Lightning Tendrils", "Focused Eyebeam", "Seeping Feral Essence",
	"Unstable Energy", "Flames", "Death Ray", "Ground Fissure")
Add("low", "Biting Cold")
Add("fail", "Overload", "Icicle", "Flash Freeze", "Runic Smash", "Nature Bomb", "Shock Blast", "Proximity Mine", "Rocket Strike",
	"Frost Bomb", "Laser Barrage", "P3Wx2 Laser Barrage", "Cosmic Smash", "Lunatic Gaze", "Sentinel Blast")

-- Trial of the Crusader ------------------------------------------------------------------------------------------
Add("high", "Fire Bomb", "Slime Pool", "Legion Flame", "Fel Inferno", "Poison Bottle")
Add("fail", "Massive Crash", "Trample", "Whirl")

-- Icecrown Citadel -----------------------------------------------------------------------------------------------
Add("high", "Coldflame", "Ooze Flood", "Sticky Ooze", "Slime Puddle", "Mana Void", "Defile", "Remorseless Winter")
Add("low", "Bone Storm", "Pain and Suffering")
Add("fail", "Unstable Ooze Explosion", "Slime Spray", "Choking Gas Bomb", "Choking Gas Explosion", "Malleable Goo", "Shock Vortex",
	"Empowered Shock Vortex", "Column of Frost", "Acid Burst", "Blistering Cold", "Tail Smash", "Shadow Trap", "Spirit Burst",
	"Shockwave", "Ice Burst", "Bloodbolt Splash")

-- The Ruby Sanctum -----------------------------------------------------------------------------------------------
Add("high", "Combustion", "Fiery Combustion", "Soul Consumption")
Add("fail", "Meteor Strike", "Twilight Cutter", "Tail Lash")

-- Northrend dungeons ---------------------------------------------------------------------------------------------
Add("high", "Mojo Puddle", "Storm of Grief", "Freezing Cloud", "Frostbomb", "Well of Souls", "Soulstorm", "Toxic Waste", "Icy Blast",
	"Well of Corruption", "Flame Sphere", "Arcane Field")
Add("low", "Intense Cold", "Permafrost", "Pulsing Shockwave")
Add("fail", "Crystal Spikes", "Dark Smash", "Pound", "Poison Nova", "Whirling Slash", "Ground Slam", "Shattering Stomp",
	"Static Overload", "Empowered Arcane Explosion", "Energize Cores", "Wailing Souls", "Explosive Barrage", "Radiance")

-- ------------------------------------------------------------------------------------------------
-- A name is not enough: a mage's Scorch and the burning ground in Ulduar are both called "Scorch". The numbers below
-- (looked up in the game's own spell table) sort out the spells that share a name with one in the list.
-- ------------------------------------------------------------------------------------------------
-- cast at one chosen target, wherever it stands: nothing to step out of, no alert
SA.targeted = {}
for _, id in ipairs({
	2948, 8444, 8445, 8446, 10205, 10206, 10207, 11131, 13878, 15241, 15643, 17195, 27073, 27074, 27177, 29768,
	32325, 34811, 35377, 36345, 36807, 38391, 38509, 38636, 38760, 39196, 42858, 42859, 46161, 47723, 50183, 50627,
	50645, 50646, 50704, 52212, 52658, 56938, 59795, 60241, 62998, 64766, 68391, 69508, 69783, 69797, 69799, 69802,
	72756, 74162, 74163, 74164, 75412, 75419,
}) do SA.targeted[id] = true end

-- a debuff that goes on hurting after you have stepped away: an alert when it lands on you, none for each tick
SA.lingers = {}
for _, id in ipairs({
	1949, 3815, 11683, 11684, 11790, 12766, 25653, 27213, 28786, 31961, 34261, 36486, 47823, 48095, 53235, 54022,
	55081, 55249, 57061, 57491, 59825, 59842, 65816, 66199, 67473, 67475, 68126, 68127, 68128, 68145, 68146, 68147,
	68989, 69586, 70283, 70434, 70744, 71733, 72017, 72018, 72133, 73788, 73789, 73790, 74562, 74792, 75883, 75884,
}) do SA.lingers[id] = true end
