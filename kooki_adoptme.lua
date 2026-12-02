--[[
    ============================================================
      KOCHI  ·  Adopt Me Utility  ·  v2.0
    ============================================================
      Place ID : 920587237
      UI       : KochiUI (local library, loaded from GitHub raw)
      Config   : schema kompatibel "config adoptme dari temen.json"
      Panel    : https://github.com/mochiiww/kochi-adoptme (GitHub Pages)
    ============================================================
      Semua jalan client side. Tanpa key, tanpa license check.
    ============================================================
]]

local CONFIG_URL = (getgenv and getgenv().KOCHI_CONFIG_URL)
	or "https://cdn.jsdelivr.net/gh/mochiiww/kochi-adoptme@main/config.json"

local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/mochiiww/KochiUI/refs/heads/main/KochiUI.lua"))()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local VirtualUser = game:GetService("VirtualUser")
local VirtualInputManager = game:GetService("VirtualInputManager")
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local PLACE_ID = 920587237

if game.PlaceId ~= PLACE_ID then
	warn("[KOCHI] Script ini untuk Adopt Me (place " .. PLACE_ID .. "). Place sekarang: " .. tostring(game.PlaceId))
end

local KOCHI = {
	Name = "KOCHI_ADOPTME",
	Title = "KOCHI",
	Subtitle = "Adopt Me Utility v2",
	Version = "2.1.0",
	PlaceId = PLACE_ID,
	Folder = "KOCHI_AdoptMe",
	ConfigFile = "KOCHI_AdoptMe/config.json",
	Flags = {},
	Remotes = {},
	Spots = {},
	Logs = {},
	master = false, -- semua loop berhenti sampai ini dinyalakan
	allowRemoteFunctions = false, -- RF Adopt Me butuh argumen persis; nyalakan setelah bound+arg benar
}

------------------------------------------------------------------
-- util
------------------------------------------------------------------

local function notify(title, text, dur)
	pcall(function()
		Library:Notify({ Title = title, Text = text, Duration = dur or 4 })
	end)
end

local function log(txt)
	local line = string.format("[%s] %s", os.date("%H:%M:%S"), tostring(txt))
	table.insert(KOCHI.Logs, line)
	if #KOCHI.Logs > 60 then table.remove(KOCHI.Logs, 1) end
	warn("[KOCHI] " .. tostring(txt))
end

local function char()
	return LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
end

local function humanoid()
	local c = char()
	return c:FindFirstChildOfClass("Humanoid")
end

local function root()
	local c = char()
	return c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart
end

-- deep merge: defaults <- input
local function deepMerge(dst, src)
	if type(src) ~= "table" then return dst end
	for k, v in pairs(src) do
		if type(v) == "table" and type(dst[k]) == "table" then
			deepMerge(dst[k], v)
		else
			dst[k] = v
		end
	end
	return dst
end

local function deepCopy(t)
	if type(t) ~= "table" then return t end
	local out = {}
	for k, v in pairs(t) do out[k] = deepCopy(v) end
	return out
end

------------------------------------------------------------------
-- config schema (sama persis dengan config temen)
------------------------------------------------------------------

local DEFAULTS = {
	templateName = "kochi_adoptme",
	displayName = "PS 1 PET",
	description = "KOCHI",
	icon = "Crown",
	color = "yellow",
	config = {
		Dashboard = { Enabled = true, SyncConfig = true, GroupName = "" },
		Settings = {
			AutoShowUI = true, ShowOverlay = true, ReduceGraphics = false,
			FPSCap = 60, LureId = "", TradeInvites = "Everyone",
		},
		BabyFarm = false,
		AutoCertificate = false,
		Event = { LightningDimension = false, MaxBaits = 3, PropHunt = false },
		PetFarm = {
			Enabled = false, FarmEggs = false, BuyEggs = false,
			EggTypes = {}, BuyEggType = "", MaxPets = 1,
			FarmUntilFullGrown = false, PrioritizeFriendship = false,
			SelectiveFarm = false, SelectedPetTypes = {},
		},
		TaskExclusion = { Enabled = false, ExcludedTasks = {} },
		PetPen = { Enabled = false, Eggs = {}, Pets = {}, Priority = {}, Excluded = {} },
		AutoPotion = { Enabled = false, SelectedPets = {}, PotionVersionFilter = {} },
		AutoNeon = { Enabled = false, MakeMega = false, NeonAll = false, SelectedPets = {}, MaxPerType = {} },
		AutoRecycle = { Enabled = false, RarityFilter = {}, Pets = {}, Keep = {}, Excluded = {} },
		AutoTrade = {
			Enabled = false, AutoAcceptTrades = false, AutoLeaveAfterTrades = false,
			Usernames = {}, TradeMode = "specific", Categories = {}, Items = {},
			ItemCounts = {}, GlobalPetFilter = { Versions = {}, Ages = {} }, PetFilters = {},
		},
		AutoPay = { Enabled = false, TargetPlayer = {}, Methods = {} },
		AutoBuy = { Enabled = false, SelectedItems = {}, BuyAmounts = {} },
		AutoOpen = { Enabled = false, Items = {} },
		Webhook = {
			Enabled = false, URL = "",
			PetUnlock = { Enabled = false, URL = "", FilterRarities = {} },
		},
		AccountManager = {
			Enabled = false, Tool = "",
			FarmSync = { Action = "completed", FromFolderId = "", ToFolderId = "", ChangeWithoutReplacement = false, ConfigId = 0, ApiKey = "" },
			FarmerV5 = { ApiKey = "", Action = "swap", Option = 1 },
			Triggers = { AfterTradeComplete = false, MinBucks = 0, MinPotions = 0 },
			Yummy = { Action = "completed", Reason = "Done" },
		},
	},
}

KOCHI.Config = deepCopy(DEFAULTS)

local function get(path, default)
	local node = KOCHI.Config
	for part in string.gmatch(path, "[^%.]+") do
		if type(node) ~= "table" then return default end
		node = node[part]
		if node == nil then return default end
	end
	return node
end

local function set(path, value)
	local parts = {}
	for p in string.gmatch(path, "[^%.]+") do table.insert(parts, p) end
	local node = KOCHI.Config
	for i = 1, #parts - 1 do
		node[parts[i]] = node[parts[i]] or {}
		node = node[parts[i]]
	end
	node[parts[#parts]] = value
end

-- UI registry (dropdown refs yang perlu di-refresh)
local K = { ui = {} }

local function saveLocal()
	local ok = pcall(function()
		if not isfolder(KOCHI.Folder) then makefolder(KOCHI.Folder) end
		writefile(KOCHI.ConfigFile, HttpService:JSONEncode(KOCHI.Config))
	end)
	notify("Config", ok and "Disimpan ke disk." or "Gagal simpan (executor tanpa fs).", 3)
end

local function loadLocal()
	local ok, txt = pcall(function() return readfile(KOCHI.ConfigFile) end)
	if not ok or type(txt) ~= "string" then
		notify("Config", "Belum ada config lokal.", 3)
		return false
	end
	local ok2, data = pcall(function() return HttpService:JSONDecode(txt) end)
	if not ok2 or type(data) ~= "table" then
		notify("Config", "Config lokal rusak.", 3)
		return false
	end
	deepMerge(KOCHI.Config, data)
	KOCHI.onConfigApplied(KOCHI.Config)
	notify("Config", "Config lokal diterapkan.", 3)
	return true
end

local function loadRemote(url)
	url = url or CONFIG_URL
	local ok, body = pcall(function()
		return game:HttpGet(url .. "?t=" .. tostring(os.time()), true)
	end)
	if not ok or type(body) ~= "string" or #body < 2 then
		notify("Config", "Gagal ambil config dari web.", 4)
		return false
	end
	local ok2, data = pcall(function() return HttpService:JSONDecode(body) end)
	if not ok2 or type(data) ~= "table" then
		notify("Config", "JSON web tidak valid.", 4)
		return false
	end
	deepMerge(KOCHI.Config, data)
	KOCHI.onConfigApplied(KOCHI.Config)
	notify("Config", "Config web diterapkan (" .. tostring(data.displayName or "?") .. ").", 4)
	return true
end

------------------------------------------------------------------
-- remote layer
-- Nama remote Adopt Me berubah tiap update, jadi dicari runtime,
-- bukan di-hardcode. Kalau tidak ketemu, fitur lapor "remote belum ketemu".
------------------------------------------------------------------

local REMOTE_ROOTS = { "Remotes", "RemoteEvents", "RemoteFunctions", "Network", "Net", "RE", "RF", "Events" }
local remoteCache = {}

local function collectHolders()
	local out = { ReplicatedStorage }
	for _, n in ipairs(REMOTE_ROOTS) do
		local f = ReplicatedStorage:FindFirstChild(n)
		if f then table.insert(out, f) end
	end
	local ps = LocalPlayer:FindFirstChild("PlayerScripts")
	if ps then table.insert(out, ps) end
	return out
end

local function findRemote(nameList)
	for _, holder in ipairs(collectHolders()) do
		for _, n in ipairs(nameList) do
			local f = holder:FindFirstChild(n, true)
			if f and (f:IsA("RemoteEvent") or f:IsA("RemoteFunction") or f:IsA("UnreliableRemoteEvent")) then
				return f
			end
		end
	end
	return nil
end

local function remote(key, nameList)
	if remoteCache[key] ~= nil then
		return remoteCache[key] or nil
	end
	local r = findRemote(nameList)
	remoteCache[key] = r or false
	if r then log("remote " .. key .. " -> " .. r:GetFullName()) end
	return r
end

KOCHI.fireCount = {}
local inFlight = {}
local lastFire = {}
local MIN_GAP = 0.25

local function fire(key, nameList, ...)
	local r = remote(key, nameList)
	if not r then return false end
	if r:IsA("RemoteFunction") and KOCHI.allowRemoteFunctions == false then
		return false -- opt-out: RemoteFunction memang bisa nge-blok
	end
	if inFlight[key] then return false end
	local now = os.clock()
	if lastFire[key] and (now - lastFire[key]) < MIN_GAP then return false end
	lastFire[key] = now
	KOCHI.fireCount[key] = (KOCHI.fireCount[key] or 0) + 1
	local args = table.pack(...)
	inFlight[key] = true
	local ok = pcall(function()
		if r:IsA("RemoteFunction") then
			-- InvokeServer memblokir thread pemanggil. task.spawn = thread lain,
			-- jadi UI dan loop lain tidak ikut beku.
			task.spawn(function()
				pcall(function() r:InvokeServer(table.unpack(args, 1, args.n)) end)
				inFlight[key] = nil
			end)
			task.delay(5, function() inFlight[key] = nil end)
		else
			r:FireServer(table.unpack(args, 1, args.n))
			inFlight[key] = nil
		end
	end)
	if not ok then inFlight[key] = nil end
	return ok
end

local function scanRemotes()
	local list = {}
	for _, holder in ipairs(collectHolders()) do
		for _, d in ipairs(holder:GetDescendants()) do
			if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("UnreliableRemoteEvent") then
				table.insert(list, d:GetFullName())
				if #list >= 400 then break end
			end
		end
	end
	table.sort(list)
	KOCHI.Remotes = list
	return list
end

-- Kandidat remote hasil scan in-game (Adopt Me, place 920587237).
-- Dicocokkan lewat akhiran nama; kalau tidak ada, jatuh ke keyword.
local BIND_CANDIDATES = {
	collectEgg = { "AdminAbuseAPI/CollectDrop", "EggAPI/Collect", "EggAPI/Claim" },
	buyEgg = { "EggAPI/Buy", "EggAPI/Purchase", "ShopAPI/BuyEgg" },
	hatchEgg = { "PetAPI/MarkHatched", "PetAPI/PetHatched", "EggAPI/Hatch" },
	feedPet = { "PetAPI/ConsumeFoodObject" },
	petTask = { "PetAPI/ClaimProgressionReward", "PetAPI/PetPetted" },
	makeNeon = { "PetAPI/DoNeonFusion" },
	makeMega = { "PetAPI/DoNeonFusion", "PetAPI/SkipNeonFusion" },
	usePotion = { "EffectsAPI/DrinkGrowPotion", "EffectsAPI/DrinkCureAllPotion", "EffectsAPI/DrinkBigHeadPotion" },
	recycle = { "PetRecyclerAPI/PetsReleased", "PetRecyclerAPI/RewardReceived", "PetRecyclerAPI/TicketsCollected" },
	tradeAccept = { "TradeAPI/AcceptNegotiation", "TradeAPI/ConfirmTrade", "TradeAPI/AcceptOrDeclineTradeRequest" },
	payPlayer = { "PayAPI/Collect" },
	buyItem = { "ShopAPI/BuyItem" },
	openBox = { "LootBoxAPI/ExchangeItemForReward", "LootBoxAPI/ClaimLoginHandouts" },
	register = { "TradeAPI/BeginQuiz", "PlayerProfileAPI/CastTradeVote" },
	lure = { "PlaceableToolAPI/SetItemForTrade" },
	bait = { "PetObjectAPI/CreateFoodCannonObject" },
	taskBoard = { "TasksAPI/Claim", "DailiesAPI/Claim", "AchievementsAPI/ClaimReward" },
}

local BIND_KEYWORDS = {
	collectEgg = { "collectegg", "eggcollect", "claimegg", "eggclaim" },
	buyEgg = { "buyegg", "eggbuypurchase", "purchaseegg" },
	hatchEgg = { "hatchegg", "eggopen", "openegg" },
	feedPet = { "feedpet", "petfeed" },
	petTask = { "pettask", "dotask", "taskcomplete" },
	makeNeon = { "makeneon", "neonfusion" },
	makeMega = { "makemega" },
	usePotion = { "usepotion", "applypotion", "drinkpotion" },
	recycle = { "recyclepet", "petrecycle", "petsreleased" },
	tradeAccept = { "accepttrade", "tradeaccept", "acceptnegotiation" },
	payPlayer = { "payplayer", "givebucks", "payapi" },
	buyItem = { "buyitem", "purchaseitem", "shopapi" },
	openBox = { "openbox", "unbox", "lootbox" },
	register = { "register", "createaccount" },
	lure = { "loadlure", "placelure" },
	bait = { "usebait", "throwbait" },
	taskBoard = { "taskboard", "claimtask" },
}

local function remoteObjects()
	local out = {}
	for _, holder in ipairs(collectHolders()) do
		for _, d in ipairs(holder:GetDescendants()) do
			if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("UnreliableRemoteEvent") then
				table.insert(out, d)
			end
		end
	end
	return out
end

function KOCHI.autoBind()
	local objs = remoteObjects()
	local bound, misses = {}, {}
	for action in pairs(BIND_KEYWORDS) do
		local picked = nil
		-- 1. kandidat persis (akhiran nama penuh)
		for _, cand in ipairs(BIND_CANDIDATES[action] or {}) do
			for _, obj in ipairs(objs) do
				local full = obj:GetFullName()
				local lc = string.lower(cand)
				if string.sub(string.lower(full), -#lc) == lc and string.find(string.lower(full), "api", 1, true) then
					picked = obj
					break
				end
			end
			if picked then break end
		end
		-- 2. fallback keyword
		if not picked then
			for _, obj in ipairs(objs) do
				local n = string.lower(obj.Name)
				for _, k in ipairs(BIND_KEYWORDS[action]) do
					if string.find(n, k, 1, true) then
						picked = obj
						break
					end
				end
				if picked then break end
			end
		end
		if picked then
			remoteCache[action] = picked
			bound[#bound + 1] = action .. " -> " .. picked.Name
		else
			misses[#misses + 1] = action
		end
	end
	KOCHI.boundReport = bound
	KOCHI.missReport = misses
	log(string.format("autoBind: %d bound, %d missing", #bound, #misses))
	return bound, misses
end

-- SelfTest: jalan di executor, hasilnya disalin ke clipboard biar bisa dikirim balik.
function KOCHI.selfTest()
	local lines = {}
	local function add(k, ok, extra)
		lines[#lines + 1] = string.format("%-26s %s%s", k, ok and "PASS" or "FAIL", extra and ("  " .. tostring(extra)) or "")
	end
	local okCall = pcall(function()
		add("place id", game.PlaceId == KOCHI.PlaceId, tostring(game.PlaceId))
		add("kochi lib", type(Library) == "table" and Library.CreateWindow ~= nil)
		add("window", KOCHI.Window ~= nil and KOCHI.Window.Gui ~= nil)
		add("config sections", type(KOCHI.Config.config) == "table", KOCHI.Config.displayName or "?")
		add("character", LocalPlayer.Character ~= nil)
		add("humanoid", humanoid() ~= nil)
		local r = scanRemotes()
		add("remotes scanned", #r > 0, #r)
		local b, m = KOCHI.autoBind()
		add("actions bound", #b > 0, #b .. "/" .. (#b + #m))
		local taskCount = 0
		for _ in pairs(engine.tasks) do taskCount = taskCount + 1 end
		add("loops running", taskCount > 0, taskCount)
		local probes = { "BuyEgg", "CollectEgg", "Trade", "Potion", "Neon", "Recycle", "Pay" }
		local found = {}
		for _, p in ipairs(probes) do
			for _, full in ipairs(r) do
				if string.find(string.lower(full), string.lower(p), 1, true) then
					found[#found + 1] = p
					break
				end
			end
		end
		add("keyword hits", #found > 0, table.concat(found, ","))
	end)
	if not okCall then
		lines[#lines + 1] = "selftest error: " .. tostring(okCall)
	end
	local text = "# KOCHI SELFTEST\n" .. table.concat(lines, "\n")
	pcall(function() setclipboard(text) end)
	if KOCHI.ui and KOCHI.ui.testBox then pcall(function() KOCHI.ui.testBox:Set(text) end) end
	notify("SelfTest", "Report disalin ke clipboard.", 4)
	return text
end

------------------------------------------------------------------
-- player tools
------------------------------------------------------------------

local S = { fly = false, noclip = false, esp = false, fullbright = false, antiafk = false, walk = false, jump = false }
local conns = {}
local highlights = {}

local function addConn(c) table.insert(conns, c) end

local function clearConns()
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	conns = {}
end

local function applyWalk(v)
	local h = humanoid()
	if h then h.WalkSpeed = v end
end

local function applyJump(v)
	local h = humanoid()
	if h then
		h.UseJumpPower = true
		h.JumpPower = v
	end
end

local function setFly(on, speed)
	S.fly = on
	local hrp = root()
	if not on or not hrp then
		if hrp then
			local bv = hrp:FindFirstChild("KOCHI_FLY")
			if bv then bv:Destroy() end
		end
		return
	end
	local h = humanoid()
	local bv = hrp:FindFirstChild("KOCHI_FLY") or Instance.new("BodyVelocity")
	bv.Name = "KOCHI_FLY"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.Velocity = Vector3.zero
	bv.Parent = hrp
	local cam = workspace.CurrentCamera
	local ctrl
	ctrl = RunService.RenderStepped:Connect(function()
		if not S.fly or not hrp.Parent then setFly(false) return end
		local dir = Vector3.zero
		local move = h and h.MoveDirection or Vector3.zero
		if move.Magnitude > 0 then
			dir = (cam.CFrame.LookVector * move.Z + cam.CFrame.RightVector * move.X)
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.yAxis end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then dir -= Vector3.yAxis end
		bv.Velocity = dir * (speed or 60)
		h.PlatformStand = true
	end)
	addConn(ctrl)
end

local function setNoclip(on)
	S.noclip = on
	local loop
	loop = RunService.Stepped:Connect(function()
		if not S.noclip then loop:Disconnect() return end
		for _, p in ipairs(char():GetDescendants()) do
			if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
		end
	end)
	addConn(loop)
end

local function clearEsp()
	for _, h in pairs(highlights) do pcall(function() h:Destroy() end) end
	highlights = {}
end

local function setEsp(on)
	S.esp = on
	clearEsp()
	if not on then return end
	local function tag(m)
		if not m:IsA("Model") or m == LocalPlayer.Character then return end
		if not m:FindFirstChildOfClass("Humanoid") then return end
		local head = m:FindFirstChild("Head")
		if not head then return end
		local hl = Instance.new("Highlight")
		hl.Name = "KOCHI_ESP"
		hl.Adornee = m
		hl.FillColor = Color3.fromRGB(168, 85, 247)
		hl.OutlineColor = Color3.fromRGB(255, 255, 255)
		hl.FillTransparency = 0.55
		hl.Parent = m
		highlights[m] = hl
	end
	for _, m in ipairs(workspace:GetChildren()) do pcall(tag, m) end
	addConn(workspace.ChildAdded:Connect(function(m) if S.esp then pcall(tag, m) end end))
end

local function setFullbright(on)
	S.fullbright = on
	if on then
		Lighting.Ambient = Color3.fromRGB(178, 178, 178)
		Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
		Lighting.Brightness = 3
		Lighting.ClockTime = 14
		Lighting.FogEnd = 1e6
		Lighting.GlobalShadows = false
	else
		Lighting.Ambient = Color3.fromRGB(70, 70, 70)
		Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
		Lighting.Brightness = 2
		Lighting.GlobalShadows = true
	end
end

local function setFps(v)
	pcall(function() setfps(v) end)
end

local function setAntiAfk(on)
	S.antiafk = on
end

UserInputService.WindowFocused:Connect(function()
	if not S.antiafk then return end
	pcall(function() VirtualUser:CaptureController() end)
end)

LocalPlayer.Idled:Connect(function()
	if S.antiafk then
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.zero)
		end)
	end
end)

local function rejoin()
	pcall(function()
		game:GetService("TeleportService"):Teleport(game.PlaceId, LocalPlayer)
	end)
end

local function serverHop()
	local ok, data = pcall(function()
		return HttpService:JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/" .. tostring(PLACE_ID) .. "/servers/Public?sortOrder=Asc&limit=100"))
	end)
	if not ok or not data or not data.data then
		notify("Server Hop", "Gagal ambil daftar server.", 3)
		return
	end
	for _, srv in ipairs(data.data) do
		if srv.id ~= game.JobId and srv.playing < srv.maxPlayers then
			pcall(function()
				game:GetService("TeleportService"):TeleportToPlaceInstance(PLACE_ID, srv.id, LocalPlayer)
			end)
			return
		end
	end
	notify("Server Hop", "Tidak ada server kosong.", 3)
end

------------------------------------------------------------------
-- spots
------------------------------------------------------------------

local function saveSpots()
	pcall(function()
		if not isfolder(KOCHI.Folder) then makefolder(KOCHI.Folder) end
		writefile(KOCHI.Folder .. "/spots.json", HttpService:JSONEncode(KOCHI.Spots))
	end)
end

local function loadSpots()
	pcall(function()
		local txt = readfile(KOCHI.Folder .. "/spots.json")
		local d = HttpService:JSONDecode(txt)
		if type(d) == "table" then KOCHI.Spots = d end
	end)
end

local function spotNames()
	local out = {}
	for n in pairs(KOCHI.Spots) do table.insert(out, n) end
	table.sort(out)
	if #out == 0 then table.insert(out, "(kosong)") end
	return out
end

local function saveSpot(name)
	local hrp = root()
	if not hrp or not name or name == "" then
		notify("Teleport", "Isi nama spot dulu.", 3)
		return
	end
	local p = hrp.CFrame
	KOCHI.Spots[name] = { x = p.X, y = p.Y, z = p.Z }
	saveSpots()
	notify("Teleport", "Spot '" .. name .. "' disimpan.", 3)
end

local function gotoSpot(name)
	local s = KOCHI.Spots[name]
	local hrp = root()
	if not s or not hrp then return end
	hrp.CFrame = CFrame.new(s.x, s.y + 3, s.z)
end

local function gotoPlayer(name)
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Name == name and p.Character then
			local hrp = p.Character:FindFirstChild("HumanoidRootPart")
			local mine = root()
			if hrp and mine then
				mine.CFrame = hrp.CFrame * CFrame.new(0, 0, 3)
			end
			return
		end
	end
end

-- webhook
local function sendWebhook(url, payload)
	if not url or url == "" then return false end
	local body = type(payload) == "table" and HttpService:JSONEncode(payload) or tostring(payload)
	pcall(function()
		request({
			Url = url,
			Method = "POST",
			Headers = { ["Content-Type"] = "application/json" },
			Body = body,
		})
	end)
	return true
end

------------------------------------------------------------------
-- feature engine
-- tiap loop cuma jalan kalau flag-nya nyala; gagal remote = status, bukan crash
------------------------------------------------------------------

local engine = { tasks = {} }

local function startTask(name, interval, fn)
	if engine.tasks[name] then return end
	engine.tasks[name] = true
	task.spawn(function()
		while engine.tasks[name] do
			if KOCHI.master then
				KOCHI.ticks = KOCHI.ticks or {}
				KOCHI.ticks[name] = (KOCHI.ticks[name] or 0) + 1
				local ok, err = pcall(fn)
				if not ok then log(name .. " error: " .. tostring(err)) end
			end
			task.wait(interval or 0.5)
		end
	end)
end

local function stopTask(name)
	engine.tasks[name] = nil
end

local function setTask(name, on, interval, fn)
	if on then startTask(name, interval, fn) else stopTask(name) end
end

-- generic game actions. Nama remote dicari runtime.
local ACTIONS = {
	collectEgg = function()
		return fire("eggCollect", { "EggCollect", "CollectEgg", "ClaimEgg", "EggClaim", "Hatch" })
	end,
	buyEgg = function(eggId)
		return fire("eggBuy", { "BuyEgg", "EggBuy", "PurchaseEgg", "EggPurchase" }, eggId)
	end,
	hatchEgg = function(eggId)
		return fire("eggHatch", { "HatchEgg", "EggHatch", "Hatch" }, eggId)
	end,
	feedPet = function(petId)
		return fire("feedPet", { "FeedPet", "PetFeed", "Feed" }, petId)
	end,
	petTask = function(petId, taskName)
		return fire("petTask", { "PetTask", "DoTask", "StartTask", "AssignTask" }, petId, taskName)
	end,
	makeNeon = function(petId)
		return fire("makeNeon", { "MakeNeon", "Neon", "CombinePet" }, petId)
	end,
	makeMega = function(petId)
		return fire("makeMega", { "MakeMega", "Mega", "CombinePet" }, petId)
	end,
	usePotion = function(petId, potionId)
		return fire("usePotion", { "UsePotion", "Potion", "ApplyPotion" }, petId, potionId)
	end,
	recycle = function(petId)
		return fire("recycle", { "Recycle", "RecyclePet", "PetRecycle" }, petId)
	end,
	tradeAccept = function()
		return fire("tradeAccept", { "AcceptTrade", "TradeAccept", "ConfirmTrade" })
	end,
	payPlayer = function(username, amount)
		return fire("payPlayer", { "PayPlayer", "GiveBucks", "CashTransfer", "Pay" }, username, amount)
	end,
	buyItem = function(itemId, amount)
		return fire("buyItem", { "BuyItem", "Purchase", "ShopBuy", "PurchaseItem" }, itemId, amount)
	end,
	openBox = function(itemId, amount)
		return fire("openBox", { "OpenBox", "UseItem", "OpenChest", "Unbox" }, itemId, amount)
	end,
	registerAccount = function()
		return fire("register", { "Register", "CreateAccount", "AccountRegister" })
	end,
	loadLure = function(lureId)
		return fire("lure", { "LoadLure", "PlaceLure", "Lure" }, lureId)
	end,
	bait = function()
		return fire("bait", { "Bait", "UseBait", "ThrowBait" })
	end,
	taskBoard = function()
		return fire("taskBoard", { "TaskBoard", "ClaimTask", "Task" })
	end,
}

KOCHI.ACTIONS = ACTIONS

------------------------------------------------------------------
-- loop definitions (dibaca dari config)
------------------------------------------------------------------

-- Batch: list panjang (167 target AutoPay) jangan ditembak sekaligus tiap tick.
local CURSOR = {}
local TICK_BUDGET = 3
local function cycle(key, list, fn)
	if type(list) ~= "table" or #list == 0 then return 0 end
	local c = CURSOR[key] or 1
	local n = math.min(TICK_BUDGET, #list)
	for _ = 1, n do
		local item = list[c]
		if item ~= nil then fn(item) end
		c += 1
		if c > #list then c = 1 end
	end
	CURSOR[key] = c
	return n
end

local function loopPetFarm()
	local c = get("PetFarm", {})
	if not c.Enabled then return end
	if c.BuyEggs and c.BuyEggType and c.BuyEggType ~= "" then
		ACTIONS.buyEgg(c.BuyEggType)
	end
	if c.FarmEggs then ACTIONS.collectEgg() end
	if c.SelectiveFarm and c.SelectedPetTypes then
		for _, pet in ipairs(c.SelectedPetTypes) do ACTIONS.petTask(pet) end
	else
		ACTIONS.petTask(nil)
	end
	if c.PrioritizeFriendship then ACTIONS.feedPet(nil) end
end

local function loopAutoPotion()
	local c = get("AutoPotion", {})
	if not c.Enabled then return end
	cycle("potion", c.SelectedPets, function(pet)
		for potion in pairs(c.PotionVersionFilter or {}) do
			ACTIONS.usePotion(pet, potion)
			break
		end
	end)
end

local function loopAutoNeon()
	local c = get("AutoNeon", {})
	if not c.Enabled then return end
	if c.NeonAll then
		ACTIONS.makeNeon(nil)
		if c.MakeMega then ACTIONS.makeMega(nil) end
		return
	end
	cycle("neon", c.SelectedPets, function(pet)
		ACTIONS.makeNeon(pet)
		if c.MakeMega then ACTIONS.makeMega(pet) end
	end)
end

local function loopAutoRecycle()
	local c = get("AutoRecycle", {})
	if not c.Enabled then return end
	cycle("recycle", c.Pets, function(entry)
		local pet = entry:match("^([^:]+)")
		if pet and not (c.Excluded and table.find(c.Excluded, pet)) then
			ACTIONS.recycle(pet)
		end
	end)
end

local function loopAutoTrade()
	local c = get("AutoTrade", {})
	if not c.Enabled then return end
	if c.AutoAcceptTrades then ACTIONS.tradeAccept() end
	if c.AutoLeaveAfterTrades and #(c.Usernames or {}) == 0 then rejoin() end
end

local function loopAutoPay()
	local c = get("AutoPay", {})
	if not c.Enabled then return end
	cycle("pay", c.TargetPlayer, function(who)
		ACTIONS.payPlayer(who, 1)
	end)
end

local function loopAutoBuy()
	local c = get("AutoBuy", {})
	if not c.Enabled then return end
	local pairsList = {}
	for i, item in ipairs(c.SelectedItems or {}) do
		pairsList[#pairsList + 1] = { item = item, amt = (c.BuyAmounts or {})[i] or 1 }
	end
	cycle("buy", pairsList, function(entry)
		ACTIONS.buyItem(entry.item, entry.amt)
	end)
end

local function loopAutoOpen()
	local c = get("AutoOpen", {})
	if not c.Enabled then return end
	cycle("open", c.Items, function(item) ACTIONS.openBox(item, 1) end)
end

local function loopBabyFarm()
	if not get("BabyFarm", false) then return end
	ACTIONS.taskBoard()
	ACTIONS.feedPet(nil)
end

local function loopEvent()
	local e = get("Event", {})
	if e.LightningDimension then ACTIONS.loadLure(get("Settings.LureId", "")) end
	if e.PropHunt then ACTIONS.bait() end
end

local LOOPS = {
	{ name = "PetFarm", fn = loopPetFarm, interval = 1 },
	{ name = "AutoPotion", fn = loopAutoPotion, interval = 1.5 },
	{ name = "AutoNeon", fn = loopAutoNeon, interval = 2 },
	{ name = "AutoRecycle", fn = loopAutoRecycle, interval = 1.5 },
	{ name = "AutoTrade", fn = loopAutoTrade, interval = 1.5 },
	{ name = "AutoPay", fn = loopAutoPay, interval = 3 },
	{ name = "AutoBuy", fn = loopAutoBuy, interval = 2 },
	{ name = "AutoOpen", fn = loopAutoOpen, interval = 2 },
	{ name = "BabyFarm", fn = loopBabyFarm, interval = 2 },
	{ name = "Event", fn = loopEvent, interval = 2 },
}

local function syncLoops()
	for _, l in ipairs(LOOPS) do
		setTask(l.name, true, l.interval, l.fn)
	end
	-- settings yang bukan loop
	if get("Settings.ReduceGraphics", false) then
		pcall(function()
			Lighting.GlobalShadows = false
			for _, v in ipairs(workspace:GetDescendants()) do
				if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Beam") then v.Enabled = false end
			end
		end)
	end
	local cap = tonumber(get("Settings.FPSCap", 60))
	if cap then setFps(cap) end
	task.wait(0.2)
end

KOCHI.onConfigApplied = function()
	task.spawn(syncLoops)
end

------------------------------------------------------------------
-- UI
------------------------------------------------------------------

-- Responsive: layar HP (floating window / fullscreen) lebih kecil dari 840x560.
-- Fixed-size window bikin header + tombol atas kepotong sampai keluar layar.
local DESIGN_W, DESIGN_H = 840, 560

function KOCHI.computeFit(w, h, insetY)
	local margin = 10
	local availW = math.max(200, (w or 1280) - margin * 2)
	local availH = math.max(160, (h or 720) - (insetY or 0) - margin * 2)
	local s = math.min(availW / DESIGN_W, availH / DESIGN_H, 1)
	if s < 0.30 then s = 0.30 end
	return s
end

function KOCHI.guiInsetY()
	local inset = 0
	pcall(function()
		local gs = game:GetService("GuiService")
		local ok, a = pcall(function() return gs:GetGuiInset() end)
		if ok and a and a.Y then inset = a.Y end
	end)
	-- fallback: topbar HP lebih tebal (46-60px) daripada desktop (36px)
	if (not inset or inset == 0) and UserInputService.TouchEnabled then inset = 58 end
	return inset
end

function KOCHI.fit()
	local win = KOCHI.Window
	if not win or not win.Main or not win.Gui then return end
	local cam = workspace.CurrentCamera
	local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
	local inset = KOCHI.guiInsetY()
	local s = KOCHI.computeFit(vp.X, vp.Y, inset)

	local us = win.Main:FindFirstChild("KOCHI_UI_SCALE")
	if not us then
		us = Instance.new("UIScale")
		us.Name = "KOCHI_UI_SCALE"
		us.Parent = win.Main
	end
	us.Scale = s

	-- tempel ke atas (jangkauan jempol), bukan tengah layar
	win.Main.AnchorPoint = Vector2.new(0.5, 0)
	win.Main.Position = UDim2.new(0.5, 0, 0, inset + 10)
	-- HUD kecil (FPS/ping) & overlay lain juga jangan ketiban topbar HP
	for _, ch in ipairs(win.Gui:GetChildren()) do
		if ch ~= win.Main and ch:IsA("GuiObject") and ch.AnchorPoint.Y == 0
			and ch.Position.Y.Offset < 20 and ch.Position.Y.Scale == 0 then
			ch.Position = UDim2.new(ch.Position.X.Scale, ch.Position.X.Offset, 0, inset + 8)
		end
	end

	KOCHI.scale = s
	KOCHI.insetY = inset
	return s
end

function KOCHI.watchViewport()
	local function hookCam(cam)
		if not cam then return end
		pcall(function()
			addConn(cam:GetPropertyChangedSignal("ViewportSize"):Connect(function() KOCHI.fit() end))
		end)
	end
	hookCam(workspace.CurrentCamera)
	pcall(function()
		addConn(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
			hookCam(workspace.CurrentCamera)
			KOCHI.fit()
		end))
	end)
	-- floating window di HP bisa berubah tanpa ganti kamera
	pcall(function()
		addConn(UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(function() KOCHI.fit() end))
	end)
	-- jaring pengaman: cek viewport tiap 1s (freeform/multiwindow tak selalu fire event)
	task.spawn(function()
		local last = nil
		while true do
			local cam = workspace.CurrentCamera
			local vp = cam and cam.ViewportSize
			if vp then
				local key = tostring(vp.X) .. "x" .. tostring(vp.Y)
				if last and key ~= last then pcall(KOCHI.fit) end
				last = key
			end
			task.wait(1)
		end
	end)
end

local function buildUi()
	local Window = Library:CreateWindow({
		Name = KOCHI.Name,
		Title = KOCHI.Title,
		Subtitle = KOCHI.Subtitle,
		Size = UDim2.fromOffset(840, 560),
		ToggleKey = Enum.KeyCode.RightShift,
		StartMinimized = false,
		Status = "KOCHI " .. KOCHI.Version,
		Footer = "KOCHI · Adopt Me · " .. tostring(PLACE_ID),
		FooterName = "KOCHI",
		ShowBadges = true,
	})

	local Tabs = {}

	---------------------------------------------------------------- main
	Tabs.Main = Window:AddTab({ Name = "Main", Section = "General" })
	Tabs.Main:AddSection("SESSION", true)
	Tabs.Main:AddLabel("Place " .. tostring(PLACE_ID) .. " · config " .. tostring(get("displayName", "?")))
	Tabs.Main:AddToggle({
		Name = "Anti AFK",
		Description = "Cegah kick idle 20 menit",
		Flag = "AntiAfk", Default = true,
		Callback = function(v) setAntiAfk(v) end,
	})
	Tabs.Main:AddToggle({
		Name = "MASTER — jalankan semua fitur",
		Description = "Semua auto mati sampai ini nyala",
		Flag = "Master", Default = false,
		Callback = function(v)
			KOCHI.master = v
			notify("KOCHI", v and "MASTER ON — loop jalan." or "MASTER OFF — semua loop berhenti.", 3)
		end,
	})
	Tabs.Main:AddSlider({
		Name = "FPS Cap", Min = 30, Max = 240, Step = 10,
		Default = tonumber(get("Settings.FPSCap", 60)) or 60,
		Callback = function(v) set("Settings.FPSCap", v); setFps(v) end,
	})
	Tabs.Main:AddButton({ Name = "Respawn", Description = "Reset karakter", Callback = function()
		pcall(function() char():BreakJoints() end)
	end })
	Tabs.Main:AddButton({ Name = "Rejoin", Description = "Masuk server yang sama", Callback = rejoin })
	Tabs.Main:AddButton({ Name = "Server Hop", Description = "Cari server publik lain", Callback = serverHop })
	Tabs.Main:AddButton({ Name = "Copy Job ID", Description = "Salin id server", Callback = function()
		pcall(function() setclipboard(game.JobId) end)
		notify("KOCHI", "Job ID disalin.", 3)
	end })

	---------------------------------------------------------------- player
	Tabs.Player = Window:AddTab({ Name = "Player", Section = "Character" })
	Tabs.Player:AddSection("MOVEMENT", true)
	Tabs.Player:AddToggle({
		Name = "Walk Speed", Description = "Aktifkan speed custom", Flag = "WalkOn",
		Callback = function(v) S.walk = v; applyWalk(v and 40 or 16) end,
	})
	Tabs.Player:AddSlider({
		Name = "Speed Value", Min = 16, Max = 200, Step = 2, Default = 40,
		Callback = function(v) if S.walk then applyWalk(v) end end,
	})
	Tabs.Player:AddToggle({
		Name = "Jump Power", Description = "Aktifkan jump custom", Flag = "JumpOn",
		Callback = function(v) S.jump = v; applyJump(v and 80 or 50) end,
	})
	Tabs.Player:AddSlider({
		Name = "Jump Value", Min = 50, Max = 400, Step = 5, Default = 80,
		Callback = function(v) if S.jump then applyJump(v) end end,
	})
	Tabs.Player:AddSection("FLIGHT", true)
	local flySpeed = 60
	Tabs.Player:AddSlider({
		Name = "Fly Speed", Min = 20, Max = 250, Step = 5, Default = 60,
		Callback = function(v) flySpeed = v end,
	})
	Tabs.Player:AddToggle({
		Name = "Fly", Description = "WASD gerak · Space naik · Ctrl turun", Flag = "Fly",
		Callback = function(v) setFly(v, flySpeed) end,
	})
	Tabs.Player:AddToggle({
		Name = "Noclip", Description = "Tembus part", Flag = "Noclip",
		Callback = function(v) setNoclip(v) end,
	})

	---------------------------------------------------------------- auto
	Tabs.Auto = Window:AddTab({ Name = "Auto", Section = "Farm" })

	Tabs.Auto:AddSection("BABY FARM", true)
	Tabs.Auto:AddToggle({
		Name = "Baby Farm", Description = "Task board + feed otomatis", Flag = "BabyFarm",
		Default = get("BabyFarm", false),
		Callback = function(v) set("BabyFarm", v) end,
	})
	Tabs.Auto:AddToggle({
		Name = "Auto Certificate", Description = "Ambil certificate otomatis", Flag = "AutoCert",
		Default = get("AutoCertificate", false),
		Callback = function(v) set("AutoCertificate", v) end,
	})

	Tabs.Auto:AddSection("PET FARM", true)
	Tabs.Auto:AddToggle({
		Name = "Pet Farm", Flag = "PF_Enabled", Default = get("PetFarm.Enabled", false),
		Callback = function(v) set("PetFarm.Enabled", v) end,
	})
	Tabs.Auto:AddToggle({
		Name = "Farm Eggs", Flag = "PF_FarmEggs", Default = get("PetFarm.FarmEggs", false),
		Callback = function(v) set("PetFarm.FarmEggs", v) end,
	})
	Tabs.Auto:AddToggle({
		Name = "Buy Eggs", Flag = "PF_BuyEggs", Default = get("PetFarm.BuyEggs", false),
		Callback = function(v) set("PetFarm.BuyEggs", v) end,
	})
	local eggInput = Tabs.Auto:AddInput({
		Name = "Buy Egg Type", Placeholder = "egg_id",
		Default = get("PetFarm.BuyEggType", ""),
		Callback = function(v) set("PetFarm.BuyEggType", v) end,
	})
	Tabs.Auto:AddSlider({
		Name = "Max Pets", Min = 1, Max = 40, Step = 1,
		Default = get("PetFarm.MaxPets", 1),
		Callback = function(v) set("PetFarm.MaxPets", v) end,
	})
	Tabs.Auto:AddToggle({
		Name = "Farm Until Full Grown", Flag = "PF_FullGrown",
		Default = get("PetFarm.FarmUntilFullGrown", false),
		Callback = function(v) set("PetFarm.FarmUntilFullGrown", v) end,
	})
	Tabs.Auto:AddToggle({
		Name = "Prioritize Friendship", Flag = "PF_Friend",
		Default = get("PetFarm.PrioritizeFriendship", false),
		Callback = function(v) set("PetFarm.PrioritizeFriendship", v) end,
	})
	Tabs.Auto:AddToggle({
		Name = "Selective Farm", Flag = "PF_Selective",
		Default = get("PetFarm.SelectiveFarm", false),
		Callback = function(v) set("PetFarm.SelectiveFarm", v) end,
	})
	Tabs.Auto:AddInput({
		Name = "Selected Pets", Placeholder = "pet_1, pet_2",
		Default = table.concat(get("PetFarm.SelectedPetTypes", {}), ", "),
		Callback = function(v)
			local out = {}
			for p in string.gmatch(v or "", "([^,]+)") do
				p = p:gsub("^%s+", ""):gsub("%s+$", "")
				if p ~= "" then table.insert(out, p) end
			end
			set("PetFarm.SelectedPetTypes", out)
		end,
	})

	Tabs.Auto:AddSection("POTION / NEON", true)
	Tabs.Auto:AddToggle({
		Name = "Auto Potion", Flag = "AP_Enabled", Default = get("AutoPotion.Enabled", false),
		Callback = function(v) set("AutoPotion.Enabled", v) end,
	})
	Tabs.Auto:AddInput({
		Name = "Potion Pets", Placeholder = "pet_1, pet_2",
		Default = table.concat(get("AutoPotion.SelectedPets", {}), ", "),
		Callback = function(v)
			local out = {}
			for p in string.gmatch(v or "", "([^,]+)") do
				p = p:gsub("^%s+", ""):gsub("%s+$", "")
				if p ~= "" then table.insert(out, p) end
			end
			set("AutoPotion.SelectedPets", out)
		end,
	})
	Tabs.Auto:AddToggle({
		Name = "Auto Neon", Flag = "AN_Enabled", Default = get("AutoNeon.Enabled", false),
		Callback = function(v) set("AutoNeon.Enabled", v) end,
	})
	Tabs.Auto:AddToggle({
		Name = "Make Mega", Flag = "AN_Mega", Default = get("AutoNeon.MakeMega", false),
		Callback = function(v) set("AutoNeon.MakeMega", v) end,
	})
	Tabs.Auto:AddToggle({
		Name = "Neon All", Flag = "AN_All", Default = get("AutoNeon.NeonAll", false),
		Callback = function(v) set("AutoNeon.NeonAll", v) end,
	})

	Tabs.Auto:AddSection("RECYCLE / TRADE", true)
	Tabs.Auto:AddToggle({
		Name = "Auto Recycle", Flag = "AR_Enabled", Default = get("AutoRecycle.Enabled", false),
		Callback = function(v) set("AutoRecycle.Enabled", v) end,
	})
	Tabs.Auto:AddToggle({
		Name = "Auto Trade", Flag = "AT_Enabled", Default = get("AutoTrade.Enabled", false),
		Callback = function(v) set("AutoTrade.Enabled", v) end,
	})
	Tabs.Auto:AddToggle({
		Name = "Auto Accept Trades", Flag = "AT_Accept", Default = get("AutoTrade.AutoAcceptTrades", false),
		Callback = function(v) set("AutoTrade.AutoAcceptTrades", v) end,
	})
	Tabs.Auto:AddToggle({
		Name = "Auto Leave After Trades", Flag = "AT_Leave", Default = get("AutoTrade.AutoLeaveAfterTrades", false),
		Callback = function(v) set("AutoTrade.AutoLeaveAfterTrades", v) end,
	})
	Tabs.Auto:AddInput({
		Name = "Trade Usernames", Placeholder = "user1, user2",
		Default = table.concat(get("AutoTrade.Usernames", {}), ", "),
		Callback = function(v)
			local out = {}
			for p in string.gmatch(v or "", "([^,]+)") do
				p = p:gsub("^%s+", ""):gsub("%s+$", "")
				if p ~= "" then table.insert(out, p) end
			end
			set("AutoTrade.Usernames", out)
		end,
	})
	Tabs.Auto:AddDropdown({
		Name = "Trade Mode", Options = { "specific", "all", "friends" }, Multi = false,
		Default = get("AutoTrade.TradeMode", "specific"),
		Callback = function(v) set("AutoTrade.TradeMode", v) end,
	})

	Tabs.Auto:AddSection("PAY / BUY / OPEN", true)
	Tabs.Auto:AddToggle({
		Name = "Auto Pay", Flag = "APA_Enabled", Default = get("AutoPay.Enabled", false),
		Callback = function(v) set("AutoPay.Enabled", v) end,
	})
	Tabs.Auto:AddInput({
		Name = "Pay Targets", Placeholder = "user1, user2",
		Default = table.concat(get("AutoPay.TargetPlayer", {}), ", "),
		Callback = function(v)
			local out = {}
			for p in string.gmatch(v or "", "([^,]+)") do
				p = p:gsub("^%s+", ""):gsub("%s+$", "")
				if p ~= "" then table.insert(out, p) end
			end
			set("AutoPay.TargetPlayer", out)
		end,
	})
	Tabs.Auto:AddToggle({
		Name = "Auto Buy", Flag = "AB_Enabled", Default = get("AutoBuy.Enabled", false),
		Callback = function(v) set("AutoBuy.Enabled", v) end,
	})
	Tabs.Auto:AddInput({
		Name = "Buy Items", Placeholder = "item_1, item_2",
		Default = table.concat(get("AutoBuy.SelectedItems", {}), ", "),
		Callback = function(v)
			local out = {}
			for p in string.gmatch(v or "", "([^,]+)") do
				p = p:gsub("^%s+", ""):gsub("%s+$", "")
				if p ~= "" then table.insert(out, p) end
			end
			set("AutoBuy.SelectedItems", out)
		end,
	})
	Tabs.Auto:AddToggle({
		Name = "Auto Open", Flag = "AO_Enabled", Default = get("AutoOpen.Enabled", false),
		Callback = function(v) set("AutoOpen.Enabled", v) end,
	})
	Tabs.Auto:AddInput({
		Name = "Open Items", Placeholder = "box_1, box_2",
		Default = table.concat(get("AutoOpen.Items", {}), ", "),
		Callback = function(v)
			local out = {}
			for p in string.gmatch(v or "", "([^,]+)") do
				p = p:gsub("^%s+", ""):gsub("%s+$", "")
				if p ~= "" then table.insert(out, p) end
			end
			set("AutoOpen.Items", out)
		end,
	})

	---------------------------------------------------------------- teleport
	Tabs.Teleport = Window:AddTab({ Name = "Teleport", Section = "Travel" })
	Tabs.Teleport:AddSection("SAVED SPOTS", true)
	local spotInput = Tabs.Teleport:AddInput({ Name = "Nama Spot", Placeholder = "nursery" })
	Tabs.Teleport:AddButton({
		Name = "Simpan Posisi", Description = "Simpan posisi karakter",
		Callback = function()
			local n; pcall(function() n = spotInput:Get() end)
			saveSpot(n)
			if K.ui and K.ui.spotDrop then pcall(function() K.ui.spotDrop:Refresh(spotNames()) end) end
		end,
	})
	K.ui.spotDrop = Tabs.Teleport:AddDropdown({ Name = "Saved Spots", Options = spotNames(), Multi = false })
	Tabs.Teleport:AddButton({
		Name = "Teleport ke Spot",
		Callback = function()
			local n; pcall(function() n = K.ui.spotDrop:Get() end)
			if n and n ~= "(kosong)" then gotoSpot(n) end
		end,
	})
	Tabs.Teleport:AddSection("PLAYERS", true)
	local pDrop = Tabs.Teleport:AddDropdown({
		Name = "Player", Options = (function()
			local o = {}
			for _, p in ipairs(Players:GetPlayers()) do table.insert(o, p.Name) end
			return o
		end)(), Multi = false,
	})
	Tabs.Teleport:AddButton({ Name = "Refresh Player", Callback = function()
		local o = {}
		for _, p in ipairs(Players:GetPlayers()) do table.insert(o, p.Name) end
		pcall(function() pDrop:Refresh(o) end)
	end })
	Tabs.Teleport:AddButton({ Name = "Teleport ke Player", Callback = function()
		local n; pcall(function() n = pDrop:Get() end)
		if n then gotoPlayer(n) end
	end })

	---------------------------------------------------------------- visual
	Tabs.Visual = Window:AddTab({ Name = "Visual", Section = "Client" })
	Tabs.Visual:AddSection("WORLD", true)
	Tabs.Visual:AddToggle({
		Name = "Fullbright", Flag = "Fullbright",
		Callback = function(v) setFullbright(v) end,
	})
	Tabs.Visual:AddToggle({
		Name = "Player ESP", Flag = "Esp",
		Callback = function(v) setEsp(v) end,
	})

	---------------------------------------------------------------- remote scan
	Tabs.Remote = Window:AddTab({ Name = "Remote", Section = "Debug" })
	Tabs.Remote:AddSection("SCANNER", true)
	Tabs.Remote:AddLabel("Cari nama RemoteEvent/RemoteFunction yang dipakai game.")
	local remoteList = Tabs.Remote:AddDropdown({ Name = "Ditemukan", Options = { "(belum scan)" }, Multi = false })
	Tabs.Remote:AddButton({
		Name = "Scan Remotes",
		Description = "Isi daftar remote di ReplicatedStorage",
		Callback = function()
			local list = scanRemotes()
			pcall(function() remoteList:Refresh(#list > 0 and list or { "(kosong)" }) end)
			notify("Remote", tostring(#list) .. " remote ditemukan.", 4)
		end,
	})
	Tabs.Remote:AddButton({ Name = "Copy Daftar Remote", Callback = function()
		if #KOCHI.Remotes == 0 then scanRemotes() end
		pcall(function() setclipboard(table.concat(KOCHI.Remotes, "\n")) end)
		notify("Remote", "Daftar disalin.", 3)
	end })
	Tabs.Remote:AddSection("BINDING", true)
	local bindList = Tabs.Remote:AddDropdown({ Name = "Terpasang", Options = { "(belum bind)" }, Multi = false })
	Tabs.Remote:AddButton({
		Name = "Auto Bind",
		Description = "Cocokkan nama remote ke aksi lewat keyword",
		Callback = function()
			local b, m = KOCHI.autoBind()
			pcall(function() bindList:Refresh(#b > 0 and b or { "(tidak ada yang cocok)" }) end)
			notify("Bind", (#b) .. " aksi terpasang, " .. (#m) .. " belum.", 5)
		end,
	})
	Tabs.Remote:AddButton({
		Name = "Self Test",
		Description = "Cek semua fitur, hasil disalin ke clipboard",
		Callback = function()
			KOCHI.selfTest()
		end,
	})

	---------------------------------------------------------------- config
	Tabs.Config = Window:AddTab({ Name = "Config", Section = "System" })
	Tabs.Config:AddSection("WEB SYNC", true)
	local urlInput = Tabs.Config:AddInput({
		Name = "Config URL", Placeholder = "raw.githubusercontent.com/...",
		Default = CONFIG_URL,
	})
	Tabs.Config:AddButton({
		Name = "Tarik Config dari Web",
		Description = "Ambil config.json terbaru",
		Callback = function()
			local u; pcall(function() u = urlInput:Get() end)
			loadRemote(u)
		end,
	})
	Tabs.Config:AddButton({
		Name = "Buka Web Panel",
		Description = "Buka dashboard di browser",
		Callback = function()
			pcall(function()
				setclipboard("https://mochiiww.github.io/kochi-adoptme/")
			end)
			notify("Config", "Link panel disalin ke clipboard.", 4)
		end,
	})
	Tabs.Config:AddSection("LOCAL", true)
	Tabs.Config:AddButton({
		Name = "Rapikan UI (Fit Layar)",
		Description = "Skala + posisi ulang kalau tombol atas kepotong di HP",
		Callback = function()
			local s = KOCHI.fit()
			notify("UI", string.format("fit scale=%.2f inset=%s", s or 0, tostring(KOCHI.insetY)), 3)
		end,
	})
	Tabs.Config:AddButton({ Name = "Simpan Config Lokal", Callback = saveLocal })
	Tabs.Config:AddButton({ Name = "Muat Config Lokal", Callback = loadLocal })
	Tabs.Config:AddButton({ Name = "Copy Config JSON", Callback = function()
		pcall(function() setclipboard(HttpService:JSONEncode(KOCHI.Config)) end)
		notify("Config", "JSON disalin.", 3)
	end })

	Tabs.Config:AddSection("WEBHOOK", true)
	Tabs.Config:AddToggle({
		Name = "Webhook On", Flag = "WH_Enabled", Default = get("Webhook.Enabled", false),
		Callback = function(v) set("Webhook.Enabled", v) end,
	})
	local whInput = Tabs.Config:AddInput({
		Name = "Webhook URL", Placeholder = "https://discord.com/api/webhooks/...",
		Default = get("Webhook.URL", ""),
		Callback = function(v) set("Webhook.URL", v) end,
	})
	Tabs.Config:AddButton({
		Name = "Test Webhook",
		Callback = function()
			local u; pcall(function() u = whInput:Get() end)
			local ok = sendWebhook(u, {
				content = "**KOCHI** · test webhook dari Adopt Me",
				username = "KOCHI",
			})
			notify("Webhook", ok and "Terkirim." or "URL kosong.", 3)
		end,
	})

	Tabs.Config:AddSection("INFO", true)
	Tabs.Config:AddLabel("KOCHI v" .. KOCHI.Version .. " · place " .. tostring(PLACE_ID))
	Tabs.Config:AddLabel("UI: KochiUI · config: web + lokal")
	Tabs.Config:AddButton({
		Name = "Unload KOCHI",
		Callback = function()
			KOCHI.unload()
		end,
	})

	return Window
end

function KOCHI.unload()
	for name in pairs(engine.tasks) do stopTask(name) end
	pcall(function() setFly(false) end)
	pcall(function() setEsp(false) end)
	pcall(function() setFullbright(false) end)
	pcall(function() clearConns() end)
	pcall(function() if KOCHI.Window and KOCHI.Window.Gui then KOCHI.Window.Gui:Destroy() end end)
	pcall(function() _G.KOCHI_ADOPTME = nil end)
	notify("KOCHI", "Unloaded.", 3)
end

-- Bridge instance untuk sesi live: bisa dibaca/dipanggil dari luar tanpa
-- berbagi tabel Lua antar-injeksi. Semua lewat instance di CoreGui.
function KOCHI.readState()
	local out = {
		version = KOCHI.Version,
		place = game.PlaceId,
		player = LocalPlayer.Name,
		remotes = #(KOCHI.Remotes or {}),
		bound = KOCHI.boundReport or {},
		missing = KOCHI.missReport or {},
		config = KOCHI.Config,
		tasks = {},
		master = KOCHI.master,
		scale = KOCHI.scale,
		insetY = KOCHI.insetY,
		ticks = KOCHI.ticks or {},
		fired = KOCHI.fireCount,
	}
	for name in pairs(engine.tasks) do table.insert(out.tasks, name) end
	table.sort(out.tasks)
	return HttpService:JSONEncode(out)
end

function KOCHI.installBridge()
	local core = game:GetService("CoreGui")
	local old = core:FindFirstChild("KOCHI_API")
	if old then old:Destroy() end
	local api = Instance.new("Folder")
	api.Name = "KOCHI_API"

	local state = Instance.new("StringValue")
	state.Name = "State"
	state.Parent = api

	local report = Instance.new("StringValue")
	report.Name = "Report"
	report.Parent = api

	local st = Instance.new("BindableFunction")
	st.Name = "SelfTest"
	st.OnInvoke = function()
		local txt = KOCHI.selfTest()
		report.Value = txt
		state.Value = KOCHI.readState()
		return txt
	end
	st.Parent = api

	local setf = Instance.new("BindableFunction")
	setf.Name = "SetFlag"
	setf.OnInvoke = function(path, value)
		if path == "Master" then
			KOCHI.master = value == true
		else
			set(path, value)
		end
		syncLoops()
		state.Value = KOCHI.readState()
		return HttpService:JSONEncode({ ok = true, path = path, value = get(path) })
	end
	setf.Parent = api

	local bind = Instance.new("BindableFunction")
	bind.Name = "AutoBind"
	bind.OnInvoke = function()
		local b, m = KOCHI.autoBind()
		state.Value = KOCHI.readState()
		return HttpService:JSONEncode({ bound = b, missing = m })
	end
	bind.Parent = api

	local peek = Instance.new("BindableFunction")
	peek.Name = "Peek"
	peek.OnInvoke = function()
		local n = 0
		for name, on in pairs(engine.tasks) do n += 1 end
		return HttpService:JSONEncode({ master = KOCHI.master, tasks = n,
			ticks = KOCHI.ticks or {}, fired = KOCHI.fireCount })
	end
	peek.Parent = api

	local fireFn = Instance.new("BindableFunction")
	fireFn.Name = "Fire"
	fireFn.OnInvoke = function(action, a, b)
		local fn = ACTIONS[action]
		if not fn then return "no_action" end
		local ok, res = pcall(fn, a, b)
		state.Value = KOCHI.readState()
		return HttpService:JSONEncode({ ok = ok, res = res, fired = KOCHI.fireCount })
	end
	fireFn.Parent = api

	local reload = Instance.new("BindableFunction")
	reload.Name = "ReloadConfig"
	reload.OnInvoke = function()
		loadRemote(CONFIG_URL)
		state.Value = KOCHI.readState()
		return "reloaded"
	end
	reload.Parent = api

	api.Parent = core
	state.Value = KOCHI.readState()
	return api
end

------------------------------------------------------------------
-- boot
------------------------------------------------------------------

-- Buang UI lama dulu: tanpa ini, load ulang numpuk GUI dan loop ganda.
local function cleanupOld()
	local holders = {}
	pcall(function() table.insert(holders, game:GetService("CoreGui")) end)
	pcall(function() table.insert(holders, LocalPlayer:FindFirstChild("PlayerGui")) end)
	if gethui then pcall(function() table.insert(holders, gethui()) end) end
	local killed = 0
	local seen = {}
	for _, holder in ipairs(holders) do
		if holder and not seen[holder] then
			seen[holder] = true
			local list = holder:GetDescendants()
			for _, ch in ipairs(list) do
				if ch.Name == KOCHI.Name or ch.Name == "KOCHI_ADOPTME" or ch.Name == "KOCHI_API" then
					pcall(function() ch:Destroy() end)
					killed += 1
				end
			end
		end
	end
	if killed > 0 then log("cleanup: " .. killed .. " UI lama dibuang") end
	return killed
end
KOCHI.cleanupOld = cleanupOld
cleanupOld()

loadSpots()
KOCHI.Window = buildUi()
pcall(KOCHI.fit)
pcall(KOCHI.watchViewport)
task.delay(0.5, function() pcall(KOCHI.fit) end) -- kalau lib ubah size setelah boot
KOCHI.Library = Library

local first = KOCHI.Window.Tabs and KOCHI.Window.Tabs[1]
if first and first.Select then pcall(function() first.Select() end) end

syncLoops()

if get("Dashboard.SyncConfig", true) then
	task.spawn(function()
		task.wait(1)
		loadRemote(CONFIG_URL)
	end)
else
	pcall(loadLocal)
end

_G.KOCHI_ADOPTME = KOCHI
if getgenv then
	local genv = getgenv()
	if type(genv) == "table" then genv.KOCHI_ADOPTME = KOCHI end
end
KOCHI.tasks = engine.tasks
KOCHI.engine = engine
pcall(KOCHI.autoBind)
pcall(KOCHI.installBridge)
notify("KOCHI", "Adopt Me Utility v" .. KOCHI.Version .. " loaded.", 4)
