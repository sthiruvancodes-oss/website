--!strict

local Format = {}

function Format.cash(n: number): string
	local sign = ""
	if n < 0 then
		sign = "-"
		n = -n
	end
	if n >= 1_000_000 then
		return sign .. string.format("$%.1fM", n / 1_000_000)
	end
	if n >= 10_000 then
		return sign .. string.format("$%.1fK", n / 1000)
	end
	return sign .. "$" .. tostring(math.floor(n + 0.5))
end

function Format.income(n: number): string
	local s = string.format("%.1f", n)
	if string.sub(s, -2) == ".0" then
		s = string.sub(s, 1, -3)
	end
	return "+$" .. s .. "/s"
end

function Format.upper(s: string): string
	return string.upper(s)
end

return Format
