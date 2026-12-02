-- Minimal JSON decoder for the headless harness.
local J = {}

local function skip(s, i)
	while i <= #s do
		local c = s:sub(i, i)
		if c == " " or c == "\t" or c == "\n" or c == "\r" then
			i = i + 1
		else
			break
		end
	end
	return i
end

local parseValue

local ESC = {
	['"'] = '"', ["\\"] = "\\", ["/"] = "/",
	b = "\b", f = "\f", n = "\n", r = "\r", t = "\t",
}

local function parseString(s, i)
	local out = {}
	i = i + 1
	while i <= #s do
		local c = s:sub(i, i)
		if c == '"' then
			return table.concat(out), i + 1
		elseif c == "\\" then
			local n = s:sub(i + 1, i + 1)
			if n == "u" then
				local code = tonumber(s:sub(i + 2, i + 5), 16) or 63
				table.insert(out, utf8.char(code))
				i = i + 6
			else
				table.insert(out, ESC[n] or n)
				i = i + 2
			end
		else
			table.insert(out, c)
			i = i + 1
		end
	end
	return table.concat(out), i
end

parseValue = function(s, i)
	i = skip(s, i)
	local c = s:sub(i, i)
	if c == "{" then
		local obj = {}
		i = skip(s, i + 1)
		if s:sub(i, i) == "}" then return obj, i + 1 end
		while i <= #s do
			i = skip(s, i)
			local key
			key, i = parseString(s, i)
			i = skip(s, i)
			i = i + 1 -- colon
			local val
			val, i = parseValue(s, i)
			obj[key] = val
			i = skip(s, i)
			local sep = s:sub(i, i)
			i = i + 1
			if sep == "}" then return obj, i end
		end
		return obj, i
	elseif c == "[" then
		local arr = {}
		i = skip(s, i + 1)
		if s:sub(i, i) == "]" then return arr, i + 1 end
		while i <= #s do
			local val
			val, i = parseValue(s, i)
			table.insert(arr, val)
			i = skip(s, i)
			local sep = s:sub(i, i)
			i = i + 1
			if sep == "]" then return arr, i end
		end
		return arr, i
	elseif c == '"' then
		return parseString(s, i)
	elseif s:sub(i, i + 3) == "true" then
		return true, i + 4
	elseif s:sub(i, i + 4) == "false" then
		return false, i + 5
	elseif s:sub(i, i + 3) == "null" then
		return nil, i + 4
	else
		local num = s:match("^-?%d+%.?%d*[eE]?[-+]?%d*", i)
		if num and #num > 0 then return tonumber(num), i + #num end
		return nil, i + 1
	end
end

function J.decode(s)
	local ok, v = pcall(parseValue, tostring(s), 1)
	if ok and type(v) == "table" then return v end
	return {}
end

return J
