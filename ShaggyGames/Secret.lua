--[[
	ShaggyGames: keeping secrets honest between two players, with nobody in between.
	  SG.Hash(text)        SHA-256. For "I have written it down and cannot change it": send the hash first, the thing itself
	                       at the end of the game, and the other side checks that they belong together.
	  SG.Random()          64 letters nobody can guess.
	  SG.Lock / Unlock     a lock that can be put on and taken off in any order: if you lock a card, then I lock it, you
	                       can take yours off while mine stays. Two players can shuffle one deck with that, and neither
	                       ever sees a card that is not theirs (Poker.lua).
	The lock is raising to a secret power among the numbers up to a 143-bit prime P = 2Q + 1. Numbers that long do not fit in
	one of the game's numbers, so they are kept in six parts of 24 bits.
]]
local SG = ShaggyGames
local floor = math.floor
local band, bxor, rshift, lshift = bit.band, bit.bxor, bit.rshift, bit.lshift
local W = 4294967296

-- SHA-256 -----------------------------------------------------------------------------------------------
-- its constants are the first bits of the roots of the first primes, so they are worked out rather than listed
local K, H0 = {}, {}
do
	-- the first 32 bits after the point of the cube (or square) root of n, exactly: found bit by bit on whole numbers
	local function Mul(a, b)         -- numbers in parts of 16 bits, lowest first
		local r = {}
		for i = 1, #a + #b do r[i] = 0 end
		for i = 1, #a do
			local c = 0
			for j = 1, #b do
				local x = r[i + j - 1] + a[i] * b[j] + c
				c = floor(x / 65536)
				r[i + j - 1] = x - c * 65536
			end
			r[i + #b] = r[i + #b] + c
		end
		return r
	end
	local function Over(a, n, words)      -- a > n * 2^(16 * words)
		for i = #a, words + 2, -1 do if a[i] > 0 then return true end end
		local top = a[words + 1] or 0
		if top ~= n then return top > n end
		for i = words, 1, -1 do if (a[i] or 0) > 0 then return true end end
		return false
	end
	local function Root(n, power)
		local whole = 0
		while (whole + 1) ^ power <= n do whole = whole + 1 end
		local frac = 0
		for b = 31, 0, -1 do
			local try = frac + 2 ^ b
			local x = { try % 65536, floor(try / 65536), whole }
			local y = Mul(x, x)
			if power == 3 then y = Mul(y, x) end
			if not Over(y, n, 2 * power) then frac = try end
		end
		return frac
	end
	local n, found = 2, 0
	while found < 64 do
		local prime = true
		for d = 2, floor(n ^ 0.5) do if n % d == 0 then prime = false break end end
		if prime then
			found = found + 1
			K[found] = Root(n, 3)
			if found <= 8 then H0[found] = Root(n, 2) end
		end
		n = n + 1
	end
end

local function Turn(x, n) return rshift(x, n) % W + (x % 2 ^ n) * 2 ^ (32 - n) end

local function Words(text)
	local len = #text
	text = text .. "\128" .. ("\0"):rep((55 - len) % 64) .. "\0\0\0\0"
		.. string.char(floor(len / 2097152) % 256, floor(len / 8192) % 256, floor(len / 32) % 256, len * 8 % 256)
	local h = {}
	for i = 1, 8 do h[i] = H0[i] end
	local w = {}
	for at = 1, #text, 64 do
		for i = 1, 16 do
			local a, b, c, d = text:byte(at + i * 4 - 4, at + i * 4 - 1)
			w[i] = ((a * 256 + b) * 256 + c) * 256 + d
		end
		for i = 17, 64 do
			local x, y = w[i - 15], w[i - 2]
			local s0 = bxor(bxor(Turn(x, 7), Turn(x, 18)), rshift(x, 3)) % W
			local s1 = bxor(bxor(Turn(y, 17), Turn(y, 19)), rshift(y, 10)) % W
			w[i] = (w[i - 16] + s0 + w[i - 7] + s1) % W
		end
		local a, b, c, d, e, f, g, k = h[1], h[2], h[3], h[4], h[5], h[6], h[7], h[8]
		for i = 1, 64 do
			local s1 = bxor(bxor(Turn(e, 6), Turn(e, 11)), Turn(e, 25)) % W
			local ch = bxor(band(e, f), band(W - 1 - e, g)) % W
			local t1 = (k + s1 + ch + K[i] + w[i]) % W
			local s0 = bxor(bxor(Turn(a, 2), Turn(a, 13)), Turn(a, 22)) % W
			local maj = bxor(bxor(band(a, b), band(a, c)), band(b, c)) % W
			k, g, f, e, d, c, b, a = g, f, e, (d + t1) % W, c, b, a, (t1 + s0 + maj) % W
		end
		h[1], h[2], h[3], h[4] = (h[1] + a) % W, (h[2] + b) % W, (h[3] + c) % W, (h[4] + d) % W
		h[5], h[6], h[7], h[8] = (h[5] + e) % W, (h[6] + f) % W, (h[7] + g) % W, (h[8] + k) % W
	end
	return h
end

local function Hex(x) return ("%04x%04x"):format(floor(x / 65536), x % 65536) end
function SG.Hash(text)
	local h, out = Words(text), {}
	for i = 1, 8 do out[i] = Hex(h[i]) end
	return table.concat(out)
end

-- guessing it would take knowing where the mouse was, the frame rate, and the clock to a millionth of a second, every time
local pool, drawn = "", 0
local function Stir()
	drawn = drawn + 1
	local x, y = GetCursorPosition()
	local clock = debugprofilestop and debugprofilestop() or 0
	pool = table.concat({ pool, drawn, tostring(x), tostring(y), ("%.9f"):format(GetTime()), ("%.9f"):format(clock),
		("%.9f"):format(GetFramerate and GetFramerate() or 0), math.random(1000000000), math.random(1000000000),
		tostring({}), collectgarbage("count") }, " ")
	pool = SG.Hash(pool)
end
function SG.Random()
	Stir()
	return SG.Hash("out" .. pool)
end

-- the order of n cards, shuffled
function SG.ShuffledOrder(n)
	local order, words = {}, {}
	for i = 1, n do order[i] = i end
	for i = n, 2, -1 do
		if #words == 0 then Stir() words = Words("order" .. pool) end
		local j = tremove(words) % i + 1
		order[i], order[j] = order[j], order[i]
	end
	return order
end

-- the lock ----------------------------------------------------------------------------------------------
local B = 16777216
-- each: the number, what makes its lowest part vanish (-1 / n, mod 2^24), and 2^288 mod n
local P = { 13848359, 12623847, 13568327, 5073046, 5895411, 11696028, inv = 9228137, r2 = { 6108603, 5748407, 1376705, 14882128, 7555479, 2889369 } }
local Q = { 15312787, 14700531, 6784163, 10925131, 2947705, 5848014, inv = 6517093, r2 = { 10999330, 8934097, 11085509, 8794374, 6588930, 3563172 } }
local ONE = { 1, 0, 0, 0, 0, 0 }

local function Less(a, b)
	for i = 6, 1, -1 do if a[i] ~= b[i] then return a[i] < b[i] end end
	return false
end

-- a * b / 2^144 mod n (Montgomery's way: no long division)
local function Times(a, b, n)
	local n1, n2, n3, n4, n5, n6, inv = n[1], n[2], n[3], n[4], n[5], n[6], n.inv
	local a1, a2, a3, a4, a5, a6 = a[1], a[2], a[3], a[4], a[5], a[6]
	local t1, t2, t3, t4, t5, t6, t7 = 0, 0, 0, 0, 0, 0, 0
	for i = 1, 6 do
		local b1 = b[i]
		local x = t1 + a1 * b1
		local m = ((x % B) * inv) % B
		local c = floor((x + m * n1) / B)
		x = t2 + a2 * b1 + m * n2 + c c = floor(x / B) t1 = x - c * B
		x = t3 + a3 * b1 + m * n3 + c c = floor(x / B) t2 = x - c * B
		x = t4 + a4 * b1 + m * n4 + c c = floor(x / B) t3 = x - c * B
		x = t5 + a5 * b1 + m * n5 + c c = floor(x / B) t4 = x - c * B
		x = t6 + a6 * b1 + m * n6 + c c = floor(x / B) t5 = x - c * B
		x = t7 + c c = floor(x / B) t6 = x - c * B
		t7 = c
	end
	local r = { t1, t2, t3, t4, t5, t6 }
	if t7 > 0 or not Less(r, n) then
		local c = 0
		for i = 1, 6 do
			local x = r[i] - n[i] - c
			if x < 0 then r[i], c = x + B, 1 else r[i], c = x, 0 end
		end
	end
	return r
end

local function Power(a, e, n)
	local x = Times(a, n.r2, n)
	local r = Times(ONE, n.r2, n)
	for i = 6, 1, -1 do
		for b = 23, 0, -1 do
			r = Times(r, r, n)
			if floor(e[i] / 2 ^ b) % 2 == 1 then r = Times(r, x, n) end
		end
	end
	return Times(r, ONE, n)
end

local function FromText(text)          -- 8 words of a hash give a number below 2^142
	local h, r = Words(text), {}
	for i = 1, 6 do r[i] = h[i] % B end
	r[6] = r[6] % 4194304
	return r
end

-- a new key: { lock, unlock }
function SG.NewKey()
	local e = FromText("key" .. SG.Random())
	if e[1] < 2 then e[1] = 2 end
	local less = { Q[1] - 2, Q[2], Q[3], Q[4], Q[5], Q[6] }
	return { e, Power(e, less, Q) }
end

-- numbers travel as 24 letters
local ABC = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz+-"
local VALUE = {}
for i = 1, 64 do VALUE[ABC:byte(i)] = i - 1 end
local function Pack(a)
	local out = {}
	for i = 1, 6 do
		local x = a[i]
		for k = 1, 4 do
			local v = x % 64
			out[#out + 1] = ABC:sub(v + 1, v + 1)
			x = floor(x / 64)
		end
	end
	return table.concat(out)
end
local function Unpack(s)
	if type(s) ~= "string" or #s ~= 24 then return nil end
	local a = {}
	for i = 1, 6 do
		local x = 0
		for k = 4, 1, -1 do
			local v = VALUE[s:byte(i * 4 - 4 + k)]
			if not v then return nil end
			x = x * 64 + v
		end
		a[i] = x
	end
	if not Less(a, P) or Less(a, { 2, 0, 0, 0, 0, 0 }) then return nil end
	return a
end
function SG.IsLocked(s) return Unpack(s) ~= nil end

function SG.Lock(s, key) return Pack(Power(Unpack(s), key[1], P)) end
function SG.Unlock(s, key) return Pack(Power(Unpack(s), key[2], P)) end

-- the open (unlocked) cards: a square for each, so that no card can be told by which numbers are squares
local open, whose
local function Open()
	if open then return end
	local all, which = {}, {}
	for i = 0, 51 do
		local x = FromText("ShaggyGames card " .. i)
		local s = Pack(Power(x, { 2, 0, 0, 0, 0, 0 }, P))
		all[i], which[s] = s, i
		SG.Breathe(true)
	end
	open, whose = all, which
end
function SG.OpenCard(i) Open() return open[i] end
function SG.WhichCard(s) Open() return whose[s] end
