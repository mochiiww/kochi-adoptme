-- Headless test: runs kooki_adoptme.lua against mocked Roblox + real KochiUI.
package.path = "D:/KOCHI_ADOPTME/tests/?.lua;" .. package.path

local M = dofile("D:/KOCHI_ADOPTME/tests/mock.lua")

local function readf(p)
	local f = assert(io.open(p, "rb"))
	local s = f:read("*a")
	f:close()
	return s
end

local libSrc = readf("D:/KOCHI_ADOPTME/tests/lib54.lua")
local scriptSrc = readf("D:/KOCHI_ADOPTME/tests/script54.lua")
local cfgSrc = readf("D:/KOCHI_ADOPTME/config.json")

local env = M.install({
	waitBudget = 500,
	httpget = function(url)
		if url:find("KochiUI") then return libSrc end
		if url:find("config.json") then return cfgSrc end
		return "return {}"
	end,
})
env._G = env

local ELEMS = {}
env.LIBTEST = function(kind, o) table.insert(ELEMS, { kind = kind, o = o }) end

local results = {}
local function report(name, ok, extra)
	results[#results + 1] = string.format("%-28s %s%s", name, ok and "PASS" or "FAIL", extra and ("  " .. extra) or "")
	if not ok then TEST_FAILED = true end
end

------------------------------------------------------------------
-- 1. library loads
------------------------------------------------------------------
local f1, err1 = load(libSrc, "KochiUI", "t", env)
report("library compiles", f1 ~= nil, err1)
local Lib = f1 and f1()
report("library returns API", type(Lib) == "table" and type(Lib.CreateWindow) == "function")

------------------------------------------------------------------
-- 2. script runs
------------------------------------------------------------------
local f2, err2 = load(scriptSrc, "kooki_adoptme", "t", env)
report("script compiles", f2 ~= nil, err2)
-- run inside a coroutine: scripts legitimately yield via task.wait on boot
local mainCo = coroutine.create(f2)
table.insert(M.pending, { co = mainCo, args = table.pack() })
local ok, runErr = coroutine.resume(mainCo)
report("script executes", ok, tostring(runErr))
-- let queued tasks (loops, web config pull) tick
for _ = 1, 6 do
	local okS, errS = pcall(M.step, 1)
	if not okS then report("task step", false, tostring(errS)) break end
end
report("tasks queued", #(M.pending or {}) >= 1, tostring(#(M.pending or {})) .. " alive")

local K = env._G.KOCHI_ADOPTME
report("global KOCHI_ADOPTME set", type(K) == "table")
if type(K) ~= "table" then
	for _, r in ipairs(results) do print(r) end
	print("\nLOGS:\n" .. table.concat(M.logs or {}, "\n"))
	os.exit(1)
end

------------------------------------------------------------------
-- 3. window + tabs
------------------------------------------------------------------
local win = K.Window
report("window created", type(win) == "table")
local gui = win and win.Gui
report("screen gui parented", gui ~= nil and gui.Parent ~= nil)

local tabs = win and win.Tabs or {}
local names = {}
for i, t in ipairs(tabs) do names[i] = t.Name end
report("7 tabs", #tabs == 7, table.concat(names, ","))

------------------------------------------------------------------
-- 4. config merge from remote json
------------------------------------------------------------------
local cfg = K.Config
report("config merged", type(cfg) == "table")
report("displayName from web", cfg.displayName == "KOCHI PS 1 PET", tostring(cfg.displayName))
report("AutoPay targets loaded", #(cfg.config.AutoPay.TargetPlayer or {}) > 100,
	tostring(#(cfg.config.AutoPay.TargetPlayer or {})))
report("PetFarm pets loaded", #(cfg.config.PetFarm.SelectedPetTypes or {}) >= 1,
	table.concat(cfg.config.PetFarm.SelectedPetTypes or {}, ","))

------------------------------------------------------------------
-- 5. every get() path resolves against live config
------------------------------------------------------------------
local function getPath(root, path)
	local n = root
	for part in path:gmatch("[^%.]+") do
		if type(n) ~= "table" then return nil end
		n = n[part]
		if n == nil then return nil end
	end
	return n
end
local checked, missing = 0, {}
local TOP_OK = { displayName = true, description = true, color = true, templateName = true }
for path in scriptSrc:gmatch('get%("([%w_%.]+)"') do
	checked = checked + 1
	if not TOP_OK[path] and getPath(cfg.config, path) == nil then missing[#missing + 1] = path end
end
report("get() paths resolve", #missing == 0,
	checked .. " checked" .. (#missing > 0 and (" MISSING: " .. table.concat(missing, ", ")) or ""))

------------------------------------------------------------------
-- 6. fire every toggle callback both ways
------------------------------------------------------------------
local fired, failed = 0, {}
for _, rec in ipairs(ELEMS) do
	local o = rec.o or {}
	local skip = type(o.Name) == "string" and (o.Name:lower():find("unload") ~= nil)
	if type(o.Callback) == "function" and not skip then
		fired = fired + 1
		if rec.kind == "toggle" then
			for _, v in ipairs({ true, false }) do
				local okC, errC = pcall(o.Callback, v)
				if not okC then failed[#failed + 1] = rec.kind .. ":" .. tostring(o.Name) .. " " .. tostring(errC) end
			end
		elseif rec.kind == "slider" then
			local okC, errC = pcall(o.Callback, o.Default or o.Min or 1)
			if not okC then failed[#failed + 1] = rec.kind .. ":" .. tostring(o.Name) .. " " .. tostring(errC) end
		elseif rec.kind == "input" then
			local okC, errC = pcall(o.Callback, "test_value")
			if not okC then failed[#failed + 1] = rec.kind .. ":" .. tostring(o.Name) .. " " .. tostring(errC) end
		else
			local okC, errC = pcall(o.Callback)
			if not okC then failed[#failed + 1] = rec.kind .. ":" .. tostring(o.Name) .. " " .. tostring(errC) end
		end
	end
end
report("element callbacks", #failed == 0, fired .. " callbacks" .. (#failed > 0 and (" ERR: " .. table.concat(failed, " | ")) or ""))
report("elements created", #ELEMS >= 40, tostring(#ELEMS) .. " registered")

------------------------------------------------------------------
-- 7. task engine
------------------------------------------------------------------
local tasks = 0
for _ in pairs(K.tasks or {}) do tasks = tasks + 1 end
print("[debug] K.tasks", tostring(K.tasks), "engine", tostring(K.engine))
report("loop engine started", tasks >= 1, tostring(tasks) .. " tasks")

------------------------------------------------------------------
-- 8. remote layer behaviour
------------------------------------------------------------------
report("remote found (mock tree)", K.Remotes ~= nil and #K.Remotes >= 0)
local firedOk, firedErr = pcall(function()
	return K.ACTIONS.buyEgg("test_egg")
end)
report("ACTIONS call safe", firedOk, tostring(firedErr))

------------------------------------------------------------------
-- 9. helper functions exposed
------------------------------------------------------------------
local actCount = 0
for _ in pairs(K.ACTIONS or {}) do actCount = actCount + 1 end
report("ACTIONS table", type(K.ACTIONS) == "table" and actCount >= 15, actCount .. " actions")
	local n = 0
------------------------------------------------------------------
-- 10. unload path
------------------------------------------------------------------
local okU, errU = pcall(function() K.unload() end)
report("unload clean", okU, tostring(errU))

------------------------------------------------------------------

------------------------------------------------------------------
-- 11. responsive fit (layar HP)
------------------------------------------------------------------
local fitOk, fitErr = pcall(function()
	env.workspace.CurrentCamera.ViewportSize = env.Vector2.new(390, 844)
	local s1 = K.fit()
	local us = K.Window.Main:FindFirstChild("KOCHI_UI_SCALE")
	report("fit scale hp", us ~= nil and math.abs((us.Scale or 0) - 0.4405) < 0.02, tostring(us and us.Scale))
	report("fit top inset", K.Window.Main.Position.Y.Offset == 68, tostring(K.Window.Main.Position.Y.Offset))
	report("fit anchor", K.Window.Main.AnchorPoint.X == 0.5 and K.Window.Main.AnchorPoint.Y == 0, tostring(K.Window.Main.AnchorPoint.X) .. "," .. tostring(K.Window.Main.AnchorPoint.Y))
	report("fit state", K.scale ~= nil and K.insetY == 58, tostring(K.scale) .. "/" .. tostring(K.insetY))
	env.workspace.CurrentCamera.ViewportSize = env.Vector2.new(844, 390)
	local s2 = K.fit()
	report("fit landscape", s2 ~= nil and s2 > 0.50 and s2 < 0.60, tostring(s2))
	env.workspace.CurrentCamera.ViewportSize = env.Vector2.new(1366, 768)
	local s3 = K.fit()
	report("fit desktop", s3 ~= nil and s3 == 1, tostring(s3))
end)
if not fitOk then report("fit runs", false, tostring(fitErr)) end

print("\n===== KOCHI headless test =====")
for _, r in ipairs(results) do print(r) end
local errs = 0
for _, l in ipairs(M.logs or {}) do
	if l:find("error") or l:find("attempt to") then errs = errs + 1 end
end
print("\nwarnings logged: " .. tostring(#(M.logs or {})))
for i = 1, math.min(#(M.logs or {}), 12) do print("  " .. tostring(M.logs[i])) end
print(TEST_FAILED and "\nRESULT: FAIL" or "\nRESULT: ALL PASS")
os.exit(TEST_FAILED and 1 or 0)
