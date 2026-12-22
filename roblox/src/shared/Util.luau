--!strict

local Util = {}

function Util.pad2(n: number): string
	if n < 10 then
		return "0" .. tostring(n)
	end
	return tostring(n)
end

function Util.formatTime(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	local m = math.floor(seconds / 60)
	local s = seconds % 60
	return `{Util.pad2(m)}:{Util.pad2(s)}`
end

function Util.lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

function Util.safeWait(parent: Instance, name: string, timeout: number?): Instance
	local child = parent:WaitForChild(name, timeout or 10)
	assert(child, `Missing {name} under {parent:GetFullName()}`)
	return child
end

return Util
