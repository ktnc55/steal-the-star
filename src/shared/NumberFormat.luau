--!nocheck
-- Formatiert riesige Zahlen im Idle-Stil: 1.23K, 4.56M, 7.89B, 1.00T, 2.50aa, 9.99ab ...

local NumberFormat = {}

local BASE = { "", "K", "M", "B", "T" }

local function suffixFor(tier)
	if tier < #BASE then
		return BASE[tier + 1]
	end
	local idx = tier - #BASE -- 0 -> "aa"
	local first = math.floor(idx / 26)
	local second = idx % 26
	return string.char(97 + (first % 26)) .. string.char(97 + second)
end

function NumberFormat.Short(n)
	if n ~= n then
		return "0"
	end
	if n == math.huge then
		return "∞"
	end
	local negative = n < 0
	n = math.abs(n)
	local text
	if n < 1000 then
		text = tostring(math.floor(n))
	else
		local tier = math.floor(math.log10(n) / 3)
		local value = n / 10 ^ (tier * 3)
		if value >= 999.995 then
			tier += 1
			value /= 1000
		end
		text = string.format("%.2f%s", value, suffixFor(tier))
	end
	return negative and ("-" .. text) or text
end

-- 661311 -> "661,311"
function NumberFormat.Commas(n)
	n = math.floor(n)
	local s = tostring(n)
	local result = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if result:sub(1, 1) == "," then
		result = result:sub(2)
	end
	return result
end

-- Prozent: kleine Werte mit Tausenderpunkten, große Werte kurz
function NumberFormat.Percent(n)
	if n < 1e7 then
		return NumberFormat.Commas(n) .. "%"
	end
	return NumberFormat.Short(n) .. "%"
end

return NumberFormat
