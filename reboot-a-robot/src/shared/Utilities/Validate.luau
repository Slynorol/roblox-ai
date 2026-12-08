--!strict
-- Type guards for anything that arrives from a client. Every remote handler
-- checks its arguments with these before using them.

local Validate = {}

function Validate.finite(n: any): boolean
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

function Validate.int(n: any, min: number, max: number): boolean
	return Validate.finite(n) and n % 1 == 0 and n >= min and n <= max
end

function Validate.number(n: any, min: number, max: number): boolean
	return Validate.finite(n) and n >= min and n <= max
end

function Validate.id(s: any): boolean
	return type(s) == "string" and #s > 0 and #s <= 40 and s:match("^[%w_%-]+$") ~= nil
end

function Validate.bool(b: any): boolean
	return type(b) == "boolean"
end

function Validate.oneOf(v: any, set: { [string]: boolean }): boolean
	return type(v) == "string" and set[v] == true
end

return Validate
