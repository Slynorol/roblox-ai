--!strict
-- Number, time and rating formatting shared by every UI.

local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi" }

local function commas(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return out
end

-- 950 -> "950", 12,400 -> "12.4K", 3,400,000 -> "3.4M"
function Format.number(n: number): string
	if n ~= n then
		return "0"
	end
	local negative = n < 0
	n = math.abs(n)
	local text
	if n < 10000 then
		text = commas(n)
	else
		local i = 1
		while n >= 1000 and i < #SUFFIXES do
			n /= 1000
			i += 1
		end
		text = if n >= 100
			then ("%d%s"):format(math.floor(n), SUFFIXES[i])
			else ("%.1f%s"):format(math.floor(n * 10) / 10, SUFFIXES[i])
	end
	return if negative then "-" .. text else text
end

-- Small rates keep one decimal: 0.7, 4.2, 18, 1.2K
function Format.rate(n: number): string
	if n < 10 then
		return ("%.1f"):format(math.floor(n * 10) / 10)
	end
	return Format.number(n)
end

function Format.duration(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	local h = seconds // 3600
	local m = (seconds % 3600) // 60
	local s = seconds % 60
	if h > 0 then
		return if m > 0 then ("%dh %dm"):format(h, m) else ("%dh"):format(h)
	elseif m > 0 then
		return if s > 0 then ("%dm %ds"):format(m, s) else ("%dm"):format(m)
	end
	return ("%ds"):format(s)
end

-- Stars are drawn with filled and hollow glyphs so quality never relies on colour.
function Format.stars(q: number): string
	q = math.clamp(math.floor(q), 0, 3)
	return string.rep("★", q) .. string.rep("☆", 3 - q)
end

function Format.percent(x: number): string
	return ("%d%%"):format(math.floor(x * 100 + 0.5))
end

return Format
