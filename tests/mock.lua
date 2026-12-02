-- Mock Roblox environment for headless testing of KOCHI Adopt Me script.
-- Lua 5.4. Bounds loop iterations so runaway `while true do task.wait() end` can't hang.

local M = {}

local JSON = dofile("D:/KOCHI_ADOPTME/tests/json.lua")
M.jsonDecode = JSON.decode

local function newSignal(name)
	local s = { _handlers = {}, _name = name }
	function s:Connect(fn)
		table.insert(self._handlers, fn)
		return { Disconnect = function() end, disconnect = function() end }
	end
	s.connect = s.Connect
	function s:Once(fn) return self:Connect(fn) end
	function s:Wait() return nil end
	function s:Fire(...)
		for _, fn in ipairs(self._handlers) do pcall(fn, ...) end
	end
	return s
end
M.newSignal = newSignal

------------------------------------------------------------------
-- datatypes
------------------------------------------------------------------

local function vec3(x, y, z)
	local v = { X = x or 0, Y = y or 0, Z = z or 0 }
	v.Magnitude = math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
	v.Unit = v
	function v.toother() end
	return setmetatable(v, {
		__add = function(a, b) return vec3((a.X or 0) + (b.X or 0), (a.Y or 0) + (b.Y or 0), (a.Z or 0) + (b.Z or 0)) end,
		__sub = function(a, b) return vec3((a.X or 0) - (b.X or 0), (a.Y or 0) - (b.Y or 0), (a.Z or 0) - (b.Z or 0)) end,
		__mul = function(a, b)
			if type(b) == "number" then return vec3(a.X * b, a.Y * b, a.Z * b) end
			if type(a) == "number" then return vec3(b.X * a, b.Y * a, b.Z * a) end
			return vec3(0, 0, 0)
		end,
		__index = function(t, k)
			if k == "yAxis" then return vec3(0, 1, 0) end
			if k == "zero" then return vec3() end
			if k == "one" then return vec3(1, 1, 1) end
			return rawget(t, k)
		end,
	})
end
M.vec3 = vec3

local Vector3 = setmetatable({}, {
	__index = function(_, k)
		if k == "new" then return vec3 end
		if k == "yAxis" then return vec3(0, 1, 0) end
		if k == "zero" then return vec3() end
		if k == "one" then return vec3(1, 1, 1) end
	end,
})
M.Vector3 = Vector3

local Vector2 = {
	new = function(x, y)
		return { X = x or 0, Y = y or 0, Magnitude = 0, Unit = { X = 0, Y = 0 } }
	end,
	zero = { X = 0, Y = 0 },
}
M.Vector2 = Vector2

local C3MT = {}
C3MT.__index = {
	ToHex = function(c)
		return string.format("%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
	end,
	Lerp = function(c, o, a)
		return setmetatable({ R = c.R + (o.R - c.R) * a, G = c.G + (o.G - c.G) * a, B = c.B + (o.B - c.B) * a }, C3MT)
	end,
}
local function c3(r, g, b) return setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, C3MT) end
local Color3 = {
	fromRGB = function(r, g, b) return c3((r or 0) / 255, (g or 0) / 255, (b or 0) / 255) end,
	fromHSV = function() return c3() end,
	fromHex = function() return c3() end,
	new = function(r, g, b) return c3(r or 0, g or 0, b or 0) end,
}
M.Color3 = Color3

local UDim2 = {}
UDim2.new = function(xs, xo, ys, yo)
	return { X = { Scale = xs or 0, Offset = xo or 0 }, Y = { Scale = ys or 0, Offset = yo or 0 } }
end
UDim2.fromOffset = function(x, y) return UDim2.new(0, x, 0, y) end
UDim2.fromScale = function(x, y) return UDim2.new(x, 0, y, 0) end
M.UDim2 = UDim2

local UDim = { new = function(s, o) return { Scale = s or 0, Offset = o or 0 } end }
M.UDim = UDim

local CFrame = setmetatable({
	new = function(x, y, z)
		return {
			X = x or 0, Y = y or 0, Z = z or 0,
			LookVector = vec3(0, 0, -1), RightVector = vec3(1, 0, 0),
			Position = vec3(x or 0, y or 0, z or 0),
		}
	end,
}, { __index = function() return function() return CFrame.new() end end })
M.CFrame = CFrame

local Enum = setmetatable({}, {
	__index = function(_, cat)
		return setmetatable({}, {
			__index = function(_, name)
				return { Name = name, Value = 0, EnumType = cat }
			end,
		})
	end,
})
M.Enum = Enum

local TweenInfo = { new = function() return {} end }
local TweenServiceMock = {
	Create = function(_, obj, props)
		return { Play = function()
			if type(obj) == "table" and obj._p and type(props) == "table" then
				for k, v in pairs(props) do pcall(function() obj[k] = v end) end
			end
		end }
	end,
}
M.TweenServiceMock = TweenServiceMock

local Font = { new = function(f, w) return { Family = f, Weight = w } end }
M.Font = Font

local HttpServiceMock = {
	JSONEncode = function(_, t) return M.jsonEncode(t) end,
	JSONDecode = function(_, s) return (M.jsonDecode or function() return {} end)(s) end,
	GenerateGUID = function() return "guid" end,
	UrlEncode = function(_, s) return s end,
}
M.HttpServiceMock = HttpServiceMock

------------------------------------------------------------------
-- json (tiny encoder, enough for config)
------------------------------------------------------------------

local function esc(s)
	return '"' .. tostring(s):gsub('\\', '\\\\'):gsub('"', '\\"'):gsub('\n', '\\n') .. '"'
end
local encode
encode = function(v)
	local t = type(v)
	if t == "nil" then return "null" end
	if t == "number" or t == "boolean" then return tostring(v) end
	if t == "string" then return esc(v) end
	if t == "table" then
		local isArr = #v > 0
		if isArr then
			local out = {}
			for i = 1, #v do out[i] = encode(v[i]) end
			return "[" .. table.concat(out, ",") .. "]"
		end
		local out = {}
		for k, val in pairs(v) do
			if type(k) == "string" then table.insert(out, esc(k) .. ":" .. encode(val)) end
		end
		return "{" .. table.concat(out, ",") .. "}"
	end
	return "null"
end
M.jsonEncode = encode

------------------------------------------------------------------
-- Instance
------------------------------------------------------------------

local CLASS_PARENT = {
	UIListLayout = true, UICorner = true, UIStroke = true, UIPadding = true,
	UIGridLayout = true, UIScale = true, UIAspectRatioConstraint = true,
	TextButton = false, TextLabel = false, Frame = false, ImageLabel = false,
	ScreenGui = false, ScrollingFrame = false, TextBox = false,
}

local Instance = {}
local PROP_DEFAULTS = {
	BackgroundTransparency = 0, TextTransparency = 0, ImageTransparency = 0,
	BackgroundColor3 = 0, TextColor3 = 0, ImageColor3 = 0, Color = 0,
	Text = "", Name = "obj", ClassName = "Instance",
	TextSize = 14, ZIndex = 1,
	TextBounds = { X = 0, Y = 0, Width = 0, Height = 0 },
	AbsoluteSize = { X = 100, Y = 30 }, AbsolutePosition = { X = 0, Y = 0 },
	AbsoluteRotation = 0, BorderSizePixel = 0, LayoutOrder = 0, Rotation = 0,
	Visible = true, RichText = false, AutoButtonColor = true, ClipsDescendants = false,
	TextScaled = false, TextWrapped = false, ClearTextOnFocus = false,
	ScrollBarThickness = 4, CornerRadius = 0, Thickness = 1, LineHeight = 1,
	PaddingLeft = 0, PaddingTop = 0, PaddingRight = 0, PaddingBottom = 0,
	Size = UDim2.new(), Position = UDim2.new(), AnchorPoint = { X = 0, Y = 0 },
	CanvasSize = UDim2.new(), AutomaticCanvasSize = 0,
	TextXAlignment = 0, TextYAlignment = 0, TextTruncate = 0,
	ZIndexBehavior = 0, ApplyStrokeMode = 0, VerticalAlignment = 0,
	HorizontalAlignment = 0, SortOrder = 0, FillDirection = 0, Padding = 0,
	FontFace = { Family = "rbxasset://fonts/families/BuilderSans.json", Weight = 0 },
	PlaceholderText = "", PlaceholderColor3 = 0,
	Ambient = 0, OutdoorAmbient = 0, Brightness = 2, ClockTime = 14, FogEnd = 1000,
	GlobalShadows = true, WalkSpeed = 16, JumpPower = 50, UseJumpPower = false,
	PlatformStand = false, MaxForce = 0, Velocity = 0, CanCollide = true,
}

Instance.__index = function(self, k)
	local v = rawget(self, "_p")[k]
	if v ~= nil then return v end
	local m = rawget(Instance, k)
	if m then return m end
	local d = PROP_DEFAULTS[k]
	if d ~= nil then return d end
	-- lazy signal
	local sig = rawget(self, "_sig")[k]
	if not sig then
		sig = newSignal(k)
		rawget(self, "_sig")[k] = sig
	end
	return sig
end

Instance.__newindex = function(self, k, v)
	local p = rawget(self, "_p")
	if k == "Parent" then
		local old = p.Parent
		if old and old._children then
			for i, c in ipairs(old._children) do
				if c == self then table.remove(old._children, i) break end
			end
		end
		p.Parent = v
		if v and v._children then table.insert(v._children, self) end
		if k == "Parent" and v and v.__isGuiObject then end
		return
	end
	p[k] = v
end

local function newInstance(class, props, children)
	local o = setmetatable({ _p = { ClassName = class }, _sig = {}, _children = {}, _attrs = {} }, Instance)
	o._p.Name = class
	if props then
		for k, v in pairs(props) do o[k] = v end
	end
	if children then
		for _, c in ipairs(children) do c.Parent = o end
	end
	return o
end
M.newInstance = newInstance

function Instance:IsA(c)
	local cn = self._p.ClassName
	if cn == c then return true end
	local m = {
		GuiObject = { Frame = 1, TextLabel = 1, TextButton = 1, ImageLabel = 1, ScrollingFrame = 1, TextBox = 1, ImageButton = 1 },
		BasePart = { Part = 1, MeshPart = 1 },
		GuiButton = { TextButton = 1, ImageButton = 1 },
		LuaSourceContainer = { Script = 1 },
	}
	if m[c] and m[c][cn] then return true end
	if c == "Instance" then return true end
	return false
end

function Instance:GetChildren()
	local out = {}
	for _, c in ipairs(self._children) do table.insert(out, c) end
	return out
end
function Instance:GetDescendants()
	local out = {}
	local function walk(n)
		for _, c in ipairs(n._children) do
			table.insert(out, c)
			walk(c)
		end
	end
	walk(self)
	return out
end
function Instance:FindFirstChild(name, recursive)
	for _, c in ipairs(self._children) do
		if c._p.Name == name then return c end
	end
	if recursive then
		for _, c in ipairs(self._children) do
			local f = c:FindFirstChild(name, true)
			if f then return f end
		end
	end
	return nil
end
function Instance:FindFirstChildOfClass(cls)
	for _, c in ipairs(self._children) do
		if c._p.ClassName == cls then return c end
	end
	return nil
end
function Instance:FindFirstAncestorOfClass(cls) return nil end
function Instance:WaitForChild(name)
	local f = self:FindFirstChild(name)
	if f then return f end
	return newInstance("Folder", { Name = name, Parent = self })
end
function Instance:Destroy()
	self._p.Parent = nil
	self.Destroyed = true
end
function Instance:ClearAllChildren()
	for _, c in ipairs(self._children) do c._p.Parent = nil end
	self._children = {}
end
function Instance:GetPropertyChangedSignal() return newSignal("prop") end
function Instance:GetAttribute(k) return self._attrs[k] end
function Instance:SetAttribute(k, v) self._attrs[k] = v end
function Instance:Clone() return newInstance(self._p.ClassName, self._p) end
function Instance:GetFullName() return self._p.Name or "?" end
function Instance:TweenSize() end
function Instance:TweenPosition() end
function Instance:BreakJoints() end
function Instance:IsDescendantOf() return true end
function Instance:GetPlayers() return M.players end
function Instance:GetMouse() return { Hit = M.CFrame.new() } end
function Instance:GetGuiObjectsAtPosition() return {} end
function Instance:Play() end
function Instance:Stop() end
function Instance:Pause() end
function Instance:Resume() end
function Instance:Kick() end
function Instance:LoadCharacter() end
function Instance:CaptureController() end
function Instance:ClickButton2() end
function Instance:ClickButton1() end
function Instance:SetCore() end
function Instance:SetCoreGuiEnabled() end
function Instance:JSONEncode(t)
	local ok, r = pcall(function() return M.jsonEncode(t) end)
	return ok and r or "{}"
end
local JSON = dofile("D:/KOCHI_ADOPTME/tests/json.lua")

function Instance:JSONDecode(s)
	return JSON.decode(s)
end

------------------------------------------------------------------
-- services + globals
------------------------------------------------------------------

-- Luau math shims (local Lua lacks these)
math.atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
math.clamp = math.clamp or function(v, lo, hi) return math.max(lo, math.min(hi, v)) end
math.round = math.round or function(v) return math.floor(v + 0.5) end
math.sign = math.sign or function(v) return v > 0 and 1 or (v < 0 and -1 or 0) end
math.noise = math.noise or function() return 0 end
math.lerp = math.lerp or function(a, b, t) return a + (b - a) * t end
math.map = math.map or function(v, a, b, c, d) return (v - a) / (b - a) * (d - c) + c end

function M.install(opts)
	opts = opts or {}
	local waitBudget = opts.waitBudget or 400
	local waitCount = 0

	local PlayersSvc = newInstance("Players")
	local LP = newInstance("Player", { Name = "TestPlayer" })
	local hum = newInstance("Humanoid", { WalkSpeed = 16, JumpPower = 50, UseJumpPower = false, PlatformStand = false })
	local hrp = newInstance("Part", { Name = "HumanoidRootPart", CFrame = CFrame.new(0, 5, 0), CanCollide = true })
	local character = newInstance("Model", { Name = "TestPlayer" })
	hum.Parent = character
	hrp.Parent = character
	LP.Character = character
	LP.Idled = newSignal("Idled")
	table.insert(LP._children, character)
	M.players = { LP }
	PlayersSvc.LocalPlayer = LP
	function PlayersSvc:GetPlayers() return { LP } end

	local RunSvc = newInstance("RunService")
	RunSvc.RenderStepped = newSignal("RenderStepped")
	RunSvc.Stepped = newSignal("Stepped")
	RunSvc.Heartbeat = newSignal("Heartbeat")

	local UIS = newInstance("UserInputService")
	UIS.WindowFocused = newSignal("WindowFocused")
	UIS.WindowFocusReleased = newSignal("WindowFocusReleased")
	UIS.InputBegan = newSignal("InputBegan")
	UIS.InputEnded = newSignal("InputEnded")
	function UIS:IsKeyDown() return false end
	function UIS:GetFocusedTextBox() return nil end

	local RS = newInstance("ReplicatedStorage")
	local remotes = newInstance("Folder", { Name = "Remotes", Parent = RS })
	newInstance("RemoteEvent", { Name = "BuyEgg", Parent = remotes })
	newInstance("RemoteEvent", { Name = "CollectEgg", Parent = remotes })
	local cm = newInstance("Folder", { Name = "ClientModules", Parent = RS })

	local workspaceSvc = newInstance("Workspace")
	workspaceSvc.CurrentCamera = newInstance("Camera", { CFrame = CFrame.new(), ViewportSize = Vector2.new(390, 844) })
	character.Parent = workspaceSvc

	local Lighting = newInstance("Lighting", { Ambient = Color3.fromRGB(70, 70, 70), Brightness = 2, ClockTime = 14, FogEnd = 1000, GlobalShadows = true })
	local TS = newInstance("TeleportService")
	function TS:Teleport() end
	function TS:TeleportToPlaceInstance() end

	local services = {
		Players = PlayersSvc,
		RunService = RunSvc,
		UserInputService = UIS,
		TweenService = TweenServiceMock,
		Lighting = Lighting,
		HttpService = HttpServiceMock,
		VirtualUser = newInstance("VirtualUser"),
		VirtualInputManager = newInstance("VirtualInputManager"),
		StarterGui = newInstance("StarterGui"),
		CoreGui = newInstance("CoreGui"),
		ReplicatedStorage = RS,
		Workspace = workspaceSvc,
		TeleportService = TS,
		ContentProvider = newInstance("ContentProvider"),
		TextChatService = newInstance("TextChatService"),
		LocalizationService = newInstance("LocalizationService"),
		GuiService = (function()
			local g = newInstance("GuiService")
			g.GetGuiInset = function() return Vector2.new(0, 58), Vector2.new(0, 0) end
			return g
		end)(),
		SoundService = newInstance("SoundService"),
		MarketplaceService = newInstance("MarketplaceService"),
	}

	local env = {}
	env.Instance = { new = newInstance }
	env.Color3 = Color3
	env.UDim2 = UDim2
	env.UDim = UDim
	env.Vector2 = Vector2
	env.Vector3 = Vector3
	env.CFrame = CFrame
	env.Enum = Enum
	env.TweenInfo = TweenInfo
	env.Font = Font
	env.HttpService = HttpServiceMock
	env.players = M.players

	env.game = setmetatable({
		PlaceId = 920587237,
		JobId = "test-job-id",
		HttpGet = function(_, url)
			if opts.httpget then return opts.httpget(url) end
			return "return {}"
		end,
		GetService = function(_, name)
			return services[name] or newInstance(name)
		end,
		Workspace = workspaceSvc,
		Players = PlayersSvc,
		PlaceVersion = 1,
	}, { __index = function(_, k) return services[k] end })
	env.workspace = workspaceSvc
	env.Workspace = workspaceSvc

	M.pending = {}
	env.task = {
		spawn = function(fn, ...)
			local co = coroutine.create(fn)
			table.insert(M.pending, { co = co, args = table.pack(...), name = debug.traceback(co) })
			return co
		end,
		wait = function(n) return coroutine.yield(n or 0) end,
		delay = function(_, fn) return env.task.spawn(fn) end,
		defer = function(fn) return env.task.spawn(fn) end,
		cancel = function() end,
	}
	M.step = function(rounds)
		rounds = rounds or 1
		for r = 1, rounds do
			local alive = {}
			for _, t in ipairs(M.pending) do
				if coroutine.status(t.co) == "suspended" then
					local ok, err = coroutine.resume(t.co, table.unpack(t.args, 1, t.args.n))
					t.args = table.pack()
					if not ok then
						table.insert(M.errors or {}, tostring(err))
						log(t and err and ("[task] " .. tostring(err)) or "")
					elseif coroutine.status(t.co) == "suspended" then
						table.insert(alive, t)
					end
				end
			end
			M.pending = alive
		end
	end
	env.wait = function(n) return M.wait(n) end
	env.spawn = env.task.spawn
	env.tick = function() return os.clock() end
	env.time = function() return os.time() end
	env.os = os

	M.errors = M.errors or {}
	M.wait = function(n)
		waitCount = waitCount + 1
		if waitCount > waitBudget then
			error("[harness] wait budget exceeded (likely infinite loop)", 2)
		end
		return n or 0
	end

	env.loadstring = function(src, chunkname)
		local fn, err = load(src, chunkname or "chunk", "t", env)
		if not fn then error("loadstring failed: " .. tostring(err), 0) end
		return fn
	end
	env.load = env.loadstring

	env.warn = function(...)
		local parts = {}
		for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
		table.insert(M.logs, table.concat(parts, " "))
	end
	env.print = env.warn
	M.logs = {}
	env.writefile = function(p, c) M.files[p] = c end
	env.readfile = function(p)
		if M.files[p] then return M.files[p] end
		error("no such file: " .. tostring(p), 2)
	end
	env.isfile = function(p) return M.files[p] ~= nil end
	env.isfolder = function(p) return true end
	env.makefolder = function() end
	env.delfile = function(p) M.files[p] = nil end
	env.listfiles = function() return {} end
	env.setclipboard = function(s) M.clipboard = s end
	env.getclipboard = function() return M.clipboard or "" end
	env.request = function(o) M.lastRequest = o return { StatusCode = 204, Body = "{}" } end
	env.http_request = env.request
	env.getgenv = function() return env end
	env.gethui = function() return newInstance("Folder") end
	env.syn = nil
	env.identifyexecutor = function() return "harness", "1.0" end
	env.setfps = function(v) M.fps = v end
	env.getfps = function() return M.fps or 60 end
	env.firetouchinput = function() end
	env.hookfunction = function() end
	env.setreadonly = function() end
	env.getrawmetatable = getmetatable
	env.checkcaller = function() return true end
	env.M = M

	-- standard Lua globals must be reachable from chunks loaded with this env
	setmetatable(env, { __index = _G })

	M.env = env
	M.services = services
	M.character = character
	M.humanoid = hum
	M.hrp = hrp
	M.LP = LP
	return env
end

return M
