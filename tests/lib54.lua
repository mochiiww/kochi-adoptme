--[[
    MochiUI - local UI library (dark sidebar hub style)
    local Library = loadstring(readfile("MochiUI.lua"))()
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Library = { Flags = {}, Windows = {}, AutoLoadIcons = true }
local C = Color3.fromRGB

local Theme = {
	Background = C(13, 13, 15), Sidebar = C(17, 17, 19), Element = C(26, 26, 29), Field = C(21, 21, 24),
	Hover = C(38, 38, 43), Stroke = C(46, 46, 52),
	Text = C(240, 240, 245), SubText = C(138, 138, 150),
	Accent = C(168, 85, 247), Green = C(34, 197, 94), Gold = C(250, 204, 21),
	WindowAlpha = 0.04, ElementAlpha = 0.25,
}
Library.Theme = Theme

-- font: ganti lewat Library.FontFamily sebelum CreateWindow kalau mau yang lain
local FAM = Library.FontFamily or "rbxasset://fonts/families/BuilderSans.json"
local REG = Font.new(FAM, Enum.FontWeight.Regular)
local SEMI = Font.new(FAM, Enum.FontWeight.SemiBold)
local BOLD = Font.new(FAM, Enum.FontWeight.Bold)

-- helpers -------------------------------------------------------------
local function New(class, props, children)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	for _, c in ipairs(children or {}) do c.Parent = o end
	return o
end
local function Corner(r) return New("UICorner", { CornerRadius = UDim.new(0, r) }) end
local function Stroke(c, t) return New("UIStroke", { Color = c or Theme.Stroke, Thickness = t or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) end
local function Pad(l, t, r, b)
	return New("UIPadding", { PaddingLeft = UDim.new(0, l), PaddingTop = UDim.new(0, t), PaddingRight = UDim.new(0, r), PaddingBottom = UDim.new(0, b) })
end
local function Tween(o, props, t)
	TweenService:Create(o, TweenInfo.new(t or 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end
local function Label(props)
	local o = New("TextLabel", { BackgroundTransparency = 1, FontFace = SEMI, TextSize = 13, TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left, BorderSizePixel = 0 })
	for k, v in pairs(props) do o[k] = v end
	return o
end
local function GetParent()
	if gethui then local ok, h = pcall(gethui); if ok and h then return h end end
	local ok, cg = pcall(function() return game:GetService("CoreGui") end)
	if ok and cg then return cg end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end
local function MakeDraggable(handle, target)
	local dragging, startPos, startMouse
	handle.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, startMouse, startPos = true, i.Position, target.Position
			i.Changed:Connect(function() if i.UserInputState == Enum.UserInputState.End then dragging = false end end)
		end
	end)
	UserInputService.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - startMouse
			target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
end

-- icon gambar (tanpa glyph font, jadi gak jadi kotak) ----------------------
local function Line(p, x, y, len, rot, color, th)
	return New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(len, th or 1.6), Rotation = rot, BackgroundColor3 = color, BorderSizePixel = 0, Parent = p }, { Corner(1) })
end
local function Ring(p, x, y, w, h, color, th)
	return New("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Parent = p },
		{ New("UICorner", { CornerRadius = UDim.new(0.5, 0) }), New("UIStroke", { Color = color, Thickness = th or 1.5 }) })
end
local Draw = {}
function Draw.chevron(p, color, up, cy, len)
	cy, len = cy or 8, len or 6
	local s = up and -1 or 1
	Line(p, 5.9, cy, len, 45 * s, color); Line(p, 10.1, cy, len, -45 * s, color)
end
function Draw.down(p, color) Draw.chevron(p, color, false) end
function Draw.up(p, color) Draw.chevron(p, color, true) end
function Draw.updown(p, color) Draw.chevron(p, color, true, 5, 5); Draw.chevron(p, color, false, 11, 5) end
function Draw.right(p, color) Line(p, 7.75, 5.75, 6.3, 45, color); Line(p, 7.75, 10.25, 6.3, -45, color) end
function Draw.check(p, color) Line(p, 5.2, 9.2, 4.5, 45, color, 1.8); Line(p, 9.7, 7.6, 9, -48, color, 1.8) end
function Draw.x(p, color) Line(p, 8, 8, 12, 45, color); Line(p, 8, 8, 12, -45, color) end
function Draw.minus(p, color) Line(p, 8, 8, 11, 0, color) end
function Draw.search(p, color) Ring(p, 1.5, 1.5, 10, 10, color); Line(p, 12.2, 12.2, 5, 45, color) end
function Draw.globe(p, color) Ring(p, 1, 1, 14, 14, color); Ring(p, 5, 1, 6, 14, color, 1.2); Line(p, 8, 8, 14, 0, color, 1.2) end
function Draw.bell(p, color)
	Ring(p, 3.5, 2, 9, 9, color)
	Line(p, 8, 12.2, 12, 0, color)
	New("Frame", { Position = UDim2.fromOffset(6.5, 13.5), Size = UDim2.fromOffset(3, 2), BackgroundColor3 = color, BorderSizePixel = 0, Parent = p }, { Corner(1) })
end
local function Seg(p, x1, y1, x2, y2, color, th)
	local dx, dy = x2 - x1, y2 - y1
	return Line(p, (x1 + x2) / 2, (y1 + y2) / 2, math.sqrt(dx * dx + dy * dy), math.deg(math.atan2(dy, dx)), color, th)
end
function Draw.pulse(p, color)
	local pts = { { 1, 8 }, { 4.5, 8 }, { 6.5, 3 }, { 9.5, 13 }, { 11.5, 8 }, { 15, 8 } }
	for i = 1, #pts - 1 do Seg(p, pts[i][1], pts[i][2], pts[i + 1][1], pts[i + 1][2], color, 1.5) end
end
function Draw.house(p, c)
	Seg(p, 1.5, 8, 8, 2.5, c, 1.5); Seg(p, 8, 2.5, 14.5, 8, c, 1.5)
	Seg(p, 3.5, 7, 3.5, 13.5, c, 1.5); Seg(p, 12.5, 7, 12.5, 13.5, c, 1.5); Seg(p, 3.5, 13.5, 12.5, 13.5, c, 1.5)
	Seg(p, 6.5, 13.5, 6.5, 9.5, c, 1.4); Seg(p, 9.5, 13.5, 9.5, 9.5, c, 1.4); Seg(p, 6.5, 9.5, 9.5, 9.5, c, 1.4)
end
function Draw.coins(p, c)
	Ring(p, 1, 6, 9, 9, c, 1.5); Ring(p, 6, 1.5, 9, 9, c, 1.5)
	Line(p, 5.5, 10.5, 3, 0, c, 1.4)
end
function Draw.trend(p, c)
	Seg(p, 1.5, 12, 6, 7.5, c, 1.6); Seg(p, 6, 7.5, 9, 10.5, c, 1.6); Seg(p, 9, 10.5, 14.5, 4.5, c, 1.6)
	Seg(p, 14.5, 4.5, 10.8, 4.5, c, 1.5); Seg(p, 14.5, 4.5, 14.5, 8.2, c, 1.5)
end
function Draw.message(p, c)
	Ring(p, 1.5, 1.5, 13, 11.5, c, 1.5)
	Seg(p, 3.2, 11.2, 2, 14.5, c, 1.5); Seg(p, 2, 14.5, 6, 12.6, c, 1.5)
end
function Draw.gear(p, c)
	Ring(p, 4.5, 4.5, 7, 7, c, 1.5)
	for k = 0, 7 do
		local a = math.rad(k * 45)
		Seg(p, 8 + math.cos(a) * 5.2, 8 + math.sin(a) * 5.2, 8 + math.cos(a) * 7.4, 8 + math.sin(a) * 7.4, c, 2)
	end
end
function Draw.crown(p, c)
	Seg(p, 2, 12, 2, 5, c, 1.5); Seg(p, 2, 5, 5.5, 8.5, c, 1.5); Seg(p, 5.5, 8.5, 8, 3, c, 1.5)
	Seg(p, 8, 3, 10.5, 8.5, c, 1.5); Seg(p, 10.5, 8.5, 14, 5, c, 1.5); Seg(p, 14, 5, 14, 12, c, 1.5)
	Seg(p, 2, 12, 14, 12, c, 1.5); Seg(p, 2.8, 14.2, 13.2, 14.2, c, 1.4)
end
function Draw.list(p, c)
	for k = 0, 2 do
		local y = 3.5 + k * 4.5
		Line(p, 2.5, y, 2, 0, c, 2); Line(p, 9.5, y, 8, 0, c, 1.6)
	end
end
local function Fill(p, x, y, w, h, color, round)
	return New("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color, BorderSizePixel = 0, Parent = p },
		{ New("UICorner", { CornerRadius = round and UDim.new(0.5, 0) or UDim.new(0, 1) }) })
end
function Draw.hand(p, c)
	Seg(p, 5.3, 8, 5.3, 3.5, c, 1.5)
	Seg(p, 7.7, 7.5, 7.7, 2.2, c, 1.5)
	Seg(p, 10.1, 7.5, 10.1, 2.8, c, 1.5)
	Seg(p, 12.5, 8.5, 12.5, 5, c, 1.5)
	Seg(p, 5.3, 8, 5.3, 9, c, 1.5)
	Seg(p, 3.2, 8.2, 3.2, 10, c, 1.5)
	Seg(p, 3.2, 10, 6, 14, c, 1.5)
	Seg(p, 6, 14, 11, 14, c, 1.5)
	Seg(p, 11, 14, 13.8, 10.5, c, 1.5)
	Seg(p, 13.8, 10.5, 13.8, 7.5, c, 1.5)
	Seg(p, 3.2, 8.2, 2, 6.8, c, 1.5)
end
function Draw.user(p, c)
	Ring(p, 5, 1.5, 6, 6, c, 1.5)
	Seg(p, 2.5, 14.5, 2.5, 12.5, c, 1.5)
	Seg(p, 2.5, 12.5, 5, 10.5, c, 1.5)
	Seg(p, 5, 10.5, 11, 10.5, c, 1.5)
	Seg(p, 11, 10.5, 13.5, 12.5, c, 1.5)
	Seg(p, 13.5, 12.5, 13.5, 14.5, c, 1.5)
end
function Draw.users(p, c)
	Ring(p, 3, 2, 4, 4, c, 1.3)
	Seg(p, 0.8, 13, 0.8, 11.5, c, 1.3)
	Seg(p, 0.8, 11.5, 2.5, 9.5, c, 1.3)
	Seg(p, 2.5, 9.5, 7, 9.5, c, 1.3)
	Seg(p, 7, 9.5, 8.7, 11.5, c, 1.3)
	Seg(p, 8.7, 11.5, 8.7, 13, c, 1.3)
	Ring(p, 9.5, 3, 3, 3, c, 1.2)
	Seg(p, 10.5, 9.8, 13, 9.8, c, 1.2)
	Seg(p, 13, 9.8, 14.8, 11.5, c, 1.2)
	Seg(p, 14.8, 11.5, 14.8, 13, c, 1.2)
end
function Draw.gift(p, c)
	Seg(p, 2, 6.5, 14, 6.5, c, 1.5)
	Seg(p, 14, 6.5, 14, 14, c, 1.5)
	Seg(p, 14, 14, 2, 14, c, 1.5)
	Seg(p, 2, 14, 2, 6.5, c, 1.5)
	Seg(p, 1, 6.5, 15, 6.5, c, 1.5)
	Seg(p, 8, 6.5, 8, 14, c, 1.5)
	Seg(p, 8, 6.5, 5.2, 6.5, c, 1.3)
	Seg(p, 5.2, 6.5, 4.2, 5.2, c, 1.3)
	Seg(p, 4.2, 5.2, 5, 3.5, c, 1.3)
	Seg(p, 5, 3.5, 6.8, 4, c, 1.3)
	Seg(p, 6.8, 4, 8, 6.5, c, 1.3)
	Seg(p, 8, 6.5, 10.8, 6.5, c, 1.3)
	Seg(p, 10.8, 6.5, 11.8, 5.2, c, 1.3)
	Seg(p, 11.8, 5.2, 11, 3.5, c, 1.3)
	Seg(p, 11, 3.5, 9.2, 4, c, 1.3)
	Seg(p, 9.2, 4, 8, 6.5, c, 1.3)
end
function Draw.chart(p, c)
	Seg(p, 2, 14, 14, 14, c, 1.4)
	Fill(p, 3, 8, 2.6, 5, c)
	Fill(p, 6.7, 4, 2.6, 9, c)
	Fill(p, 10.4, 6.5, 2.6, 6.5, c)
end
function Draw.bolt(p, c)
	Seg(p, 9.5, 1.5, 3.5, 9, c, 1.5)
	Seg(p, 3.5, 9, 8, 9, c, 1.5)
	Seg(p, 8, 9, 6.5, 14.5, c, 1.5)
	Seg(p, 6.5, 14.5, 12.5, 7, c, 1.5)
	Seg(p, 12.5, 7, 8, 7, c, 1.5)
	Seg(p, 8, 7, 9.5, 1.5, c, 1.5)
end
function Draw.bot(p, c)
	Seg(p, 2.5, 5.5, 13.5, 5.5, c, 1.5)
	Seg(p, 13.5, 5.5, 13.5, 13.5, c, 1.5)
	Seg(p, 13.5, 13.5, 2.5, 13.5, c, 1.5)
	Seg(p, 2.5, 13.5, 2.5, 5.5, c, 1.5)
	Seg(p, 8, 5.5, 8, 3, c, 1.5)
	Fill(p, 7, 1, 2, 2, c, true)
	Fill(p, 5, 8.2, 2, 2, c, true)
	Fill(p, 9, 8.2, 2, 2, c, true)
	Seg(p, 5.5, 12, 10.5, 12, c, 1.2)
	Seg(p, 1, 8.5, 1, 11, c, 1.4)
	Seg(p, 15, 8.5, 15, 11, c, 1.4)
end
function Draw.shield(p, c)
	Seg(p, 8, 1.5, 13.5, 3.5, c, 1.5)
	Seg(p, 13.5, 3.5, 13.5, 8, c, 1.5)
	Seg(p, 13.5, 8, 11.5, 11.5, c, 1.5)
	Seg(p, 11.5, 11.5, 8, 14.5, c, 1.5)
	Seg(p, 8, 14.5, 4.5, 11.5, c, 1.5)
	Seg(p, 4.5, 11.5, 2.5, 8, c, 1.5)
	Seg(p, 2.5, 8, 2.5, 3.5, c, 1.5)
	Seg(p, 2.5, 3.5, 8, 1.5, c, 1.5)
	Seg(p, 5.5, 8, 7.5, 10, c, 1.5)
	Seg(p, 7.5, 10, 10.8, 6, c, 1.5)
end
function Draw.sword(p, c)
	Seg(p, 3, 13, 13, 3, c, 1.6)
	Seg(p, 13, 3, 13.3, 1.7, c, 1.6)
	Seg(p, 13, 3, 14.3, 2.7, c, 1.6)
	Seg(p, 4.5, 8.5, 7.5, 11.5, c, 1.5)
	Seg(p, 2, 14, 4, 12, c, 1.8)
end
function Draw.pin(p, c)
	Ring(p, 5, 2, 6, 6, c, 1.5)
	Seg(p, 3.5, 7.5, 8, 14.5, c, 1.5)
	Seg(p, 8, 14.5, 12.5, 7.5, c, 1.5)
	Fill(p, 7, 4, 2, 2, c, true)
end
function Draw.star(p, c)
	Seg(p, 8, 1.5, 9.9, 5.9, c, 1.4)
	Seg(p, 9.9, 5.9, 14.5, 6.3, c, 1.4)
	Seg(p, 14.5, 6.3, 11, 9.4, c, 1.4)
	Seg(p, 11, 9.4, 12.1, 14, c, 1.4)
	Seg(p, 12.1, 14, 8, 11.5, c, 1.4)
	Seg(p, 8, 11.5, 3.9, 14, c, 1.4)
	Seg(p, 3.9, 14, 5, 9.4, c, 1.4)
	Seg(p, 5, 9.4, 1.5, 6.3, c, 1.4)
	Seg(p, 1.5, 6.3, 6.1, 5.9, c, 1.4)
	Seg(p, 6.1, 5.9, 8, 1.5, c, 1.4)
end
function Draw.sparkle(p, c)
	Seg(p, 8, 1, 9.4, 6.6, c, 1.4)
	Seg(p, 9.4, 6.6, 15, 8, c, 1.4)
	Seg(p, 15, 8, 9.4, 9.4, c, 1.4)
	Seg(p, 9.4, 9.4, 8, 15, c, 1.4)
	Seg(p, 8, 15, 6.6, 9.4, c, 1.4)
	Seg(p, 6.6, 9.4, 1, 8, c, 1.4)
	Seg(p, 1, 8, 6.6, 6.6, c, 1.4)
	Seg(p, 6.6, 6.6, 8, 1, c, 1.4)
end
function Draw.heart(p, c)
	Seg(p, 8, 14, 2.6, 8.6, c, 1.5)
	Seg(p, 2.6, 8.6, 2.2, 5.4, c, 1.5)
	Seg(p, 2.2, 5.4, 4.4, 3, c, 1.5)
	Seg(p, 4.4, 3, 6.6, 3.3, c, 1.5)
	Seg(p, 6.6, 3.3, 8, 5.2, c, 1.5)
	Seg(p, 8, 5.2, 9.4, 3.3, c, 1.5)
	Seg(p, 9.4, 3.3, 11.6, 3, c, 1.5)
	Seg(p, 11.6, 3, 13.8, 5.4, c, 1.5)
	Seg(p, 13.8, 5.4, 13.4, 8.6, c, 1.5)
	Seg(p, 13.4, 8.6, 8, 14, c, 1.5)
end
function Draw.lock(p, c)
	Seg(p, 3, 7, 13, 7, c, 1.5)
	Seg(p, 13, 7, 13, 14.5, c, 1.5)
	Seg(p, 13, 14.5, 3, 14.5, c, 1.5)
	Seg(p, 3, 14.5, 3, 7, c, 1.5)
	Seg(p, 5, 7, 5, 4.5, c, 1.5)
	Seg(p, 5, 4.5, 6.5, 2.5, c, 1.5)
	Seg(p, 6.5, 2.5, 9.5, 2.5, c, 1.5)
	Seg(p, 9.5, 2.5, 11, 4.5, c, 1.5)
	Seg(p, 11, 4.5, 11, 7, c, 1.5)
	Fill(p, 7, 9.7, 2, 2.4, c, true)
end
function Draw.key(p, c)
	Ring(p, 1.5, 3.5, 6, 6, c, 1.5)
	Seg(p, 8.8, 8.5, 14, 13.7, c, 1.5)
	Seg(p, 11.5, 11.2, 13.2, 9.5, c, 1.5)
	Seg(p, 13, 13.2, 14.5, 11.7, c, 1.4)
end
function Draw.eye(p, c)
	Seg(p, 1, 8, 4, 4.5, c, 1.4)
	Seg(p, 4, 4.5, 8, 3.2, c, 1.4)
	Seg(p, 8, 3.2, 12, 4.5, c, 1.4)
	Seg(p, 12, 4.5, 15, 8, c, 1.4)
	Seg(p, 15, 8, 12, 11.5, c, 1.4)
	Seg(p, 12, 11.5, 8, 12.8, c, 1.4)
	Seg(p, 8, 12.8, 4, 11.5, c, 1.4)
	Seg(p, 4, 11.5, 1, 8, c, 1.4)
	Ring(p, 6.3, 6.3, 3.4, 3.4, c, 1.4)
end
function Draw.clock(p, c)
	Ring(p, 2, 2, 12, 12, c, 1.5)
	Seg(p, 8, 4.2, 8, 8.2, c, 1.5)
	Seg(p, 8, 8.2, 10.8, 9.8, c, 1.5)
end
function Draw.folder(p, c)
	Seg(p, 1.8, 13, 1.8, 3.5, c, 1.5)
	Seg(p, 1.8, 3.5, 6, 3.5, c, 1.5)
	Seg(p, 6, 3.5, 7.5, 5.2, c, 1.5)
	Seg(p, 7.5, 5.2, 14.2, 5.2, c, 1.5)
	Seg(p, 14.2, 5.2, 14.2, 13, c, 1.5)
	Seg(p, 14.2, 13, 1.8, 13, c, 1.5)
end
function Draw.file(p, c)
	Seg(p, 3.5, 1.8, 9.5, 1.8, c, 1.5)
	Seg(p, 9.5, 1.8, 12.8, 5.2, c, 1.5)
	Seg(p, 12.8, 5.2, 12.8, 14.2, c, 1.5)
	Seg(p, 12.8, 14.2, 3.5, 14.2, c, 1.5)
	Seg(p, 3.5, 14.2, 3.5, 1.8, c, 1.5)
	Seg(p, 9.5, 1.8, 9.5, 5.2, c, 1.4)
	Seg(p, 9.5, 5.2, 12.8, 5.2, c, 1.4)
	Seg(p, 5.5, 9, 10.8, 9, c, 1.3)
	Seg(p, 5.5, 11.6, 10.8, 11.6, c, 1.3)
end
function Draw.download(p, c)
	Seg(p, 8, 2, 8, 10.5, c, 1.5)
	Seg(p, 4.5, 7.5, 8, 11, c, 1.5)
	Seg(p, 8, 11, 11.5, 7.5, c, 1.5)
	Seg(p, 2.5, 14, 13.5, 14, c, 1.5)
end
function Draw.upload(p, c)
	Seg(p, 8, 11.5, 8, 3, c, 1.5)
	Seg(p, 4.5, 6, 8, 2.5, c, 1.5)
	Seg(p, 8, 2.5, 11.5, 6, c, 1.5)
	Seg(p, 2.5, 14, 13.5, 14, c, 1.5)
end
function Draw.play(p, c)
	Seg(p, 4.5, 2.5, 13, 8, c, 1.6)
	Seg(p, 13, 8, 4.5, 13.5, c, 1.6)
	Seg(p, 4.5, 13.5, 4.5, 2.5, c, 1.6)
end
function Draw.pause(p, c)
	Fill(p, 3.5, 2.5, 3.2, 11, c)
	Fill(p, 9.3, 2.5, 3.2, 11, c)
end
function Draw.refresh(p, c)
	Seg(p, 13.5, 8, 12.5, 4.8, c, 1.5)
	Seg(p, 12.5, 4.8, 9.5, 2.7, c, 1.5)
	Seg(p, 9.5, 2.7, 6, 2.9, c, 1.5)
	Seg(p, 6, 2.9, 3.2, 5, c, 1.5)
	Seg(p, 2.5, 8, 3.5, 11.2, c, 1.5)
	Seg(p, 3.5, 11.2, 6.5, 13.3, c, 1.5)
	Seg(p, 6.5, 13.3, 10, 13.1, c, 1.5)
	Seg(p, 10, 13.1, 12.8, 11, c, 1.5)
	Seg(p, 3.2, 2.2, 3.2, 5.2, c, 1.4)
	Seg(p, 3.2, 5.2, 6.2, 5.2, c, 1.4)
	Seg(p, 12.8, 13.8, 12.8, 10.8, c, 1.4)
	Seg(p, 12.8, 10.8, 9.8, 10.8, c, 1.4)
end
function Draw.trash(p, c)
	Seg(p, 2.5, 4.2, 13.5, 4.2, c, 1.5)
	Seg(p, 6, 4.2, 6, 2.4, c, 1.4)
	Seg(p, 6, 2.4, 10, 2.4, c, 1.4)
	Seg(p, 10, 2.4, 10, 4.2, c, 1.4)
	Seg(p, 3.8, 4.2, 4.5, 14, c, 1.5)
	Seg(p, 4.5, 14, 11.5, 14, c, 1.5)
	Seg(p, 11.5, 14, 12.2, 4.2, c, 1.5)
	Seg(p, 6.6, 6.8, 6.8, 11.8, c, 1.3)
	Seg(p, 9.4, 6.8, 9.2, 11.8, c, 1.3)
end
function Draw.pencil(p, c)
	Seg(p, 3, 13, 3.8, 10, c, 1.5)
	Seg(p, 3, 13, 6, 12.2, c, 1.5)
	Seg(p, 3.8, 10, 10.8, 3, c, 1.5)
	Seg(p, 10.8, 3, 13, 5.2, c, 1.5)
	Seg(p, 13, 5.2, 6, 12.2, c, 1.5)
end
function Draw.bag(p, c)
	Seg(p, 3, 5, 13, 5, c, 1.5)
	Seg(p, 13, 5, 14, 14, c, 1.5)
	Seg(p, 14, 14, 2, 14, c, 1.5)
	Seg(p, 2, 14, 3, 5, c, 1.5)
	Seg(p, 5.5, 5, 5.5, 3.5, c, 1.5)
	Seg(p, 5.5, 3.5, 6.8, 2, c, 1.5)
	Seg(p, 6.8, 2, 9.2, 2, c, 1.5)
	Seg(p, 9.2, 2, 10.5, 3.5, c, 1.5)
	Seg(p, 10.5, 3.5, 10.5, 5, c, 1.5)
end
function Draw.cart(p, c)
	Seg(p, 1, 2.5, 3, 2.5, c, 1.5)
	Seg(p, 3, 2.5, 4.5, 10.5, c, 1.5)
	Seg(p, 4.5, 10.5, 12.5, 10.5, c, 1.5)
	Seg(p, 12.5, 10.5, 13.8, 5, c, 1.5)
	Seg(p, 13.8, 5, 3.6, 5, c, 1.5)
	Fill(p, 5, 12.3, 2.4, 2.4, c, true)
	Fill(p, 10, 12.3, 2.4, 2.4, c, true)
end
function Draw.trophy(p, c)
	Seg(p, 4, 2, 12, 2, c, 1.5)
	Seg(p, 12, 2, 12, 6, c, 1.5)
	Seg(p, 12, 6, 10.5, 9, c, 1.5)
	Seg(p, 10.5, 9, 8, 10, c, 1.5)
	Seg(p, 8, 10, 5.5, 9, c, 1.5)
	Seg(p, 5.5, 9, 4, 6, c, 1.5)
	Seg(p, 4, 6, 4, 2, c, 1.5)
	Seg(p, 4, 3.5, 1.8, 3.5, c, 1.3)
	Seg(p, 1.8, 3.5, 2, 6, c, 1.3)
	Seg(p, 2, 6, 4.6, 7, c, 1.3)
	Seg(p, 12, 3.5, 14.2, 3.5, c, 1.3)
	Seg(p, 14.2, 3.5, 14, 6, c, 1.3)
	Seg(p, 14, 6, 11.4, 7, c, 1.3)
	Seg(p, 8, 10, 8, 12.8, c, 1.5)
	Seg(p, 5, 14.2, 11, 14.2, c, 1.5)
end
function Draw.flag(p, c)
	Seg(p, 3.2, 1.5, 3.2, 15, c, 1.5)
	Seg(p, 3.2, 2.5, 12.5, 2.5, c, 1.5)
	Seg(p, 12.5, 2.5, 10.3, 5.5, c, 1.5)
	Seg(p, 10.3, 5.5, 12.5, 8.5, c, 1.5)
	Seg(p, 12.5, 8.5, 3.2, 8.5, c, 1.5)
end
function Draw.flame(p, c)
	Seg(p, 8, 1.2, 11.8, 5.5, c, 1.5)
	Seg(p, 11.8, 5.5, 13, 9, c, 1.5)
	Seg(p, 13, 9, 11.5, 12.8, c, 1.5)
	Seg(p, 11.5, 12.8, 8, 14.8, c, 1.5)
	Seg(p, 8, 14.8, 4.5, 12.8, c, 1.5)
	Seg(p, 4.5, 12.8, 3, 9.5, c, 1.5)
	Seg(p, 3, 9.5, 4.5, 6.5, c, 1.5)
	Seg(p, 4.5, 6.5, 6.2, 8, c, 1.5)
	Seg(p, 6.2, 8, 8, 1.2, c, 1.5)
end
function Draw.diamond(p, c)
	Seg(p, 4, 2.5, 12, 2.5, c, 1.5)
	Seg(p, 12, 2.5, 14.8, 6, c, 1.5)
	Seg(p, 14.8, 6, 8, 14, c, 1.5)
	Seg(p, 8, 14, 1.2, 6, c, 1.5)
	Seg(p, 1.2, 6, 4, 2.5, c, 1.5)
	Seg(p, 1.5, 6, 14.5, 6, c, 1.3)
end
function Draw.grid(p, c)
	Seg(p, 2, 2, 7, 2, c, 1.5)
	Seg(p, 7, 2, 7, 7, c, 1.5)
	Seg(p, 7, 7, 2, 7, c, 1.5)
	Seg(p, 2, 7, 2, 2, c, 1.5)
	Seg(p, 9, 2, 14, 2, c, 1.5)
	Seg(p, 14, 2, 14, 7, c, 1.5)
	Seg(p, 14, 7, 9, 7, c, 1.5)
	Seg(p, 9, 7, 9, 2, c, 1.5)
	Seg(p, 2, 9, 7, 9, c, 1.5)
	Seg(p, 7, 9, 7, 14, c, 1.5)
	Seg(p, 7, 14, 2, 14, c, 1.5)
	Seg(p, 2, 14, 2, 9, c, 1.5)
	Seg(p, 9, 9, 14, 9, c, 1.5)
	Seg(p, 14, 9, 14, 14, c, 1.5)
	Seg(p, 14, 14, 9, 14, c, 1.5)
	Seg(p, 9, 14, 9, 9, c, 1.5)
end
function Draw.sliders(p, c)
	Seg(p, 2, 4.5, 14, 4.5, c, 1.4)
	Seg(p, 2, 11.5, 14, 11.5, c, 1.4)
	Ring(p, 5.2, 3, 3, 3, c, 1.3)
	Ring(p, 9.2, 10, 3, 3, c, 1.3)
end
function Draw.wifi(p, c)
	Seg(p, 1.5, 6, 4, 4, c, 1.5)
	Seg(p, 4, 4, 8, 2.8, c, 1.5)
	Seg(p, 8, 2.8, 12, 4, c, 1.5)
	Seg(p, 12, 4, 14.5, 6, c, 1.5)
	Seg(p, 3.8, 8.8, 5.5, 7.5, c, 1.5)
	Seg(p, 5.5, 7.5, 8, 6.8, c, 1.5)
	Seg(p, 8, 6.8, 10.5, 7.5, c, 1.5)
	Seg(p, 10.5, 7.5, 12.2, 8.8, c, 1.5)
	Seg(p, 6, 11, 8, 10, c, 1.5)
	Seg(p, 8, 10, 10, 11, c, 1.5)
	Fill(p, 7, 12.8, 2, 2, c, true)
end
function Draw.code(p, c)
	Seg(p, 5.5, 3.5, 1.5, 8, c, 1.6)
	Seg(p, 1.5, 8, 5.5, 12.5, c, 1.6)
	Seg(p, 10.5, 3.5, 14.5, 8, c, 1.6)
	Seg(p, 14.5, 8, 10.5, 12.5, c, 1.6)
	Seg(p, 9, 2.5, 7, 13.5, c, 1.4)
end
function Draw.bug(p, c)
	Ring(p, 5, 4, 6, 8, c, 1.5)
	Seg(p, 8, 4, 8, 12, c, 1.2)
	Seg(p, 3, 6, 5.2, 7, c, 1.3)
	Seg(p, 3, 10, 5.2, 9.2, c, 1.3)
	Seg(p, 13, 6, 10.8, 7, c, 1.3)
	Seg(p, 13, 10, 10.8, 9.2, c, 1.3)
	Seg(p, 6, 3.4, 5, 1.8, c, 1.3)
	Seg(p, 10, 3.4, 11, 1.8, c, 1.3)
end
function Draw.link(p, c)
	Seg(p, 6.8, 9.2, 5.2, 10.8, c, 1.5)
	Seg(p, 5.2, 10.8, 3.5, 10.8, c, 1.5)
	Seg(p, 3.5, 10.8, 2, 9.2, c, 1.5)
	Seg(p, 2, 9.2, 2, 7.6, c, 1.5)
	Seg(p, 2, 7.6, 3.6, 6, c, 1.5)
	Seg(p, 3.6, 6, 5.2, 6, c, 1.5)
	Seg(p, 9.2, 6.8, 10.8, 5.2, c, 1.5)
	Seg(p, 10.8, 5.2, 12.5, 5.2, c, 1.5)
	Seg(p, 12.5, 5.2, 14, 6.8, c, 1.5)
	Seg(p, 14, 6.8, 14, 8.4, c, 1.5)
	Seg(p, 14, 8.4, 12.4, 10, c, 1.5)
	Seg(p, 12.4, 10, 10.8, 10, c, 1.5)
	Seg(p, 5.8, 8, 10.2, 8, c, 1.5)
end
function Draw.mail(p, c)
	Seg(p, 1.8, 3.5, 14.2, 3.5, c, 1.5)
	Seg(p, 14.2, 3.5, 14.2, 13, c, 1.5)
	Seg(p, 14.2, 13, 1.8, 13, c, 1.5)
	Seg(p, 1.8, 13, 1.8, 3.5, c, 1.5)
	Seg(p, 1.8, 4, 8, 9, c, 1.4)
	Seg(p, 8, 9, 14.2, 4, c, 1.4)
end
function Draw.camera(p, c)
	Seg(p, 1.8, 5, 4.8, 5, c, 1.5)
	Seg(p, 4.8, 5, 6, 3, c, 1.5)
	Seg(p, 6, 3, 10, 3, c, 1.5)
	Seg(p, 10, 3, 11.2, 5, c, 1.5)
	Seg(p, 11.2, 5, 14.2, 5, c, 1.5)
	Seg(p, 14.2, 5, 14.2, 13, c, 1.5)
	Seg(p, 14.2, 13, 1.8, 13, c, 1.5)
	Seg(p, 1.8, 13, 1.8, 5, c, 1.5)
	Ring(p, 6, 6.5, 4, 4, c, 1.4)
end
function Draw.target(p, c)
	Ring(p, 2, 2, 12, 12, c, 1.4)
	Ring(p, 5, 5, 6, 6, c, 1.3)
	Fill(p, 7, 7, 2, 2, c, true)
end
function Draw.rocket(p, c)
	Seg(p, 8, 1.2, 11.2, 4.5, c, 1.4)
	Seg(p, 11.2, 4.5, 11.2, 9.5, c, 1.4)
	Seg(p, 11.2, 9.5, 8, 12.5, c, 1.4)
	Seg(p, 8, 12.5, 4.8, 9.5, c, 1.4)
	Seg(p, 4.8, 9.5, 4.8, 4.5, c, 1.4)
	Seg(p, 4.8, 4.5, 8, 1.2, c, 1.4)
	Ring(p, 6.7, 5.2, 2.6, 2.6, c, 1.2)
	Seg(p, 4.8, 8, 2.5, 10.5, c, 1.3)
	Seg(p, 2.5, 10.5, 2.5, 12.5, c, 1.3)
	Seg(p, 2.5, 12.5, 5.2, 11, c, 1.3)
	Seg(p, 11.2, 8, 13.5, 10.5, c, 1.3)
	Seg(p, 13.5, 10.5, 13.5, 12.5, c, 1.3)
	Seg(p, 13.5, 12.5, 10.8, 11, c, 1.3)
	Seg(p, 8, 13.2, 8, 15, c, 1.5)
end
function Draw.egg(p, c)
	Seg(p, 8, 1.5, 10.8, 4.5, c, 1.5)
	Seg(p, 10.8, 4.5, 12.3, 8.2, c, 1.5)
	Seg(p, 12.3, 8.2, 11.8, 11.5, c, 1.5)
	Seg(p, 11.8, 11.5, 9.8, 13.8, c, 1.5)
	Seg(p, 9.8, 13.8, 8, 14.5, c, 1.5)
	Seg(p, 8, 14.5, 6.2, 13.8, c, 1.5)
	Seg(p, 6.2, 13.8, 4.2, 11.5, c, 1.5)
	Seg(p, 4.2, 11.5, 3.7, 8.2, c, 1.5)
	Seg(p, 3.7, 8.2, 5.2, 4.5, c, 1.5)
	Seg(p, 5.2, 4.5, 8, 1.5, c, 1.5)
end
function Draw.paw(p, c)
	Seg(p, 4.5, 12.5, 4.5, 10.5, c, 1.5)
	Seg(p, 4.5, 10.5, 6.5, 8.2, c, 1.5)
	Seg(p, 6.5, 8.2, 9.5, 8.2, c, 1.5)
	Seg(p, 9.5, 8.2, 11.5, 10.5, c, 1.5)
	Seg(p, 11.5, 10.5, 11.5, 12.5, c, 1.5)
	Seg(p, 11.5, 12.5, 9.5, 13.5, c, 1.5)
	Seg(p, 9.5, 13.5, 6.5, 13.5, c, 1.5)
	Seg(p, 6.5, 13.5, 4.5, 12.5, c, 1.5)
	Fill(p, 1.8, 5.5, 2.6, 3.2, c, true)
	Fill(p, 5.2, 2.2, 2.6, 3.6, c, true)
	Fill(p, 8.2, 2.2, 2.6, 3.6, c, true)
	Fill(p, 11.6, 5.5, 2.6, 3.2, c, true)
end
function Draw.tag(p, c)
	Seg(p, 1.8, 2.5, 8.5, 2.5, c, 1.5)
	Seg(p, 8.5, 2.5, 14.2, 8.2, c, 1.5)
	Seg(p, 14.2, 8.2, 8.4, 14, c, 1.5)
	Seg(p, 8.4, 14, 1.8, 7.5, c, 1.5)
	Seg(p, 1.8, 7.5, 1.8, 2.5, c, 1.5)
	Fill(p, 4.2, 4.5, 2.2, 2.2, c, true)
end
function Draw.map(p, c)
	Seg(p, 1.5, 3.5, 5.5, 2, c, 1.4)
	Seg(p, 5.5, 2, 10.5, 3.8, c, 1.4)
	Seg(p, 10.5, 3.8, 14.5, 2.2, c, 1.4)
	Seg(p, 14.5, 2.2, 14.5, 12.5, c, 1.4)
	Seg(p, 14.5, 12.5, 10.5, 14, c, 1.4)
	Seg(p, 10.5, 14, 5.5, 12.2, c, 1.4)
	Seg(p, 5.5, 12.2, 1.5, 13.8, c, 1.4)
	Seg(p, 1.5, 13.8, 1.5, 3.5, c, 1.4)
	Seg(p, 5.5, 2, 5.5, 12.2, c, 1.3)
	Seg(p, 10.5, 3.8, 10.5, 14, c, 1.3)
end
function Draw.drop(p, c)
	Seg(p, 8, 1.5, 12.2, 7, c, 1.5)
	Seg(p, 12.2, 7, 12.5, 10, c, 1.5)
	Seg(p, 12.5, 10, 10.5, 13, c, 1.5)
	Seg(p, 10.5, 13, 8, 14.2, c, 1.5)
	Seg(p, 8, 14.2, 5.5, 13, c, 1.5)
	Seg(p, 5.5, 13, 3.5, 10, c, 1.5)
	Seg(p, 3.5, 10, 3.8, 7, c, 1.5)
	Seg(p, 3.8, 7, 8, 1.5, c, 1.5)
end
function Draw.info(p, c)
	Ring(p, 2, 2, 12, 12, c, 1.5)
	Seg(p, 8, 7.2, 8, 11.2, c, 1.6)
	Fill(p, 7, 4.4, 2, 2, c, true)
end
function Draw.wallet(p, c)
	Seg(p, 2, 4.5, 13.5, 4.5, c, 1.5)
	Seg(p, 13.5, 4.5, 13.5, 13.5, c, 1.5)
	Seg(p, 13.5, 13.5, 2, 13.5, c, 1.5)
	Seg(p, 2, 13.5, 2, 4.5, c, 1.5)
	Seg(p, 2, 4.5, 3, 2.5, c, 1.4)
	Seg(p, 3, 2.5, 11.5, 2.5, c, 1.4)
	Seg(p, 11.5, 2.5, 11.5, 4.5, c, 1.4)
	Fill(p, 9.5, 8, 3, 2.4, c)
end
function Draw.sun(p, c)
	Ring(p, 4.5, 4.5, 7, 7, c, 1.5)
	Seg(p, 13.8, 8, 15.5, 8, c, 1.4)
	Seg(p, 12.1, 12.1, 13.3, 13.3, c, 1.4)
	Seg(p, 8, 13.8, 8, 15.5, c, 1.4)
	Seg(p, 3.9, 12.1, 2.7, 13.3, c, 1.4)
	Seg(p, 2.2, 8, 0.5, 8, c, 1.4)
	Seg(p, 3.9, 3.9, 2.7, 2.7, c, 1.4)
	Seg(p, 8, 2.2, 8, 0.5, c, 1.4)
	Seg(p, 12.1, 3.9, 13.3, 2.7, c, 1.4)
end
function Draw.moon(p, c)
	Seg(p, 11.5, 2, 7, 3.5, c, 1.5)
	Seg(p, 7, 3.5, 4, 7, c, 1.5)
	Seg(p, 4, 7, 3.5, 11, c, 1.5)
	Seg(p, 3.5, 11, 6, 14, c, 1.5)
	Seg(p, 6, 14, 10, 14.5, c, 1.5)
	Seg(p, 10, 14.5, 13.8, 11.5, c, 1.5)
	Seg(p, 13.8, 11.5, 9.5, 11, c, 1.5)
	Seg(p, 9.5, 11, 7.5, 8, c, 1.5)
	Seg(p, 7.5, 8, 8, 4.5, c, 1.5)
	Seg(p, 8, 4.5, 11.5, 2, c, 1.5)
end
function Draw.music(p, c)
	Seg(p, 5.5, 12, 5.5, 3, c, 1.5)
	Seg(p, 5.5, 3, 13, 1.5, c, 1.5)
	Seg(p, 13, 1.5, 13, 10.5, c, 1.5)
	Ring(p, 2.5, 10.5, 3, 3, c, 1.3)
	Ring(p, 10, 9, 3, 3, c, 1.3)
end
function Draw.inbox(p, c)
	Seg(p, 1.8, 9, 4, 3, c, 1.5)
	Seg(p, 4, 3, 12, 3, c, 1.5)
	Seg(p, 12, 3, 14.2, 9, c, 1.5)
	Seg(p, 14.2, 9, 14.2, 13.5, c, 1.5)
	Seg(p, 14.2, 13.5, 1.8, 13.5, c, 1.5)
	Seg(p, 1.8, 13.5, 1.8, 9, c, 1.5)
	Seg(p, 1.8, 9, 5.5, 9, c, 1.4)
	Seg(p, 5.5, 9, 6.5, 11, c, 1.4)
	Seg(p, 6.5, 11, 9.5, 11, c, 1.4)
	Seg(p, 9.5, 11, 10.5, 9, c, 1.4)
	Seg(p, 10.5, 9, 14.2, 9, c, 1.4)
end

-- icon tambahan (otomatis dipakai buat tab baru lewat kata kunci) -------------
local function RingR(p, x, y, w, h, rot, color, th)
	local r = Ring(p, x, y, w, h, color, th); r.Rotation = rot; return r
end
function Draw.arrowup(p, c)
	Seg(p, 8, 14, 8, 2.5, c, 1.5)
	Seg(p, 3.5, 7, 8, 2.5, c, 1.5)
	Seg(p, 8, 2.5, 12.5, 7, c, 1.5)
end
function Draw.arrowdown(p, c)
	Seg(p, 8, 2, 8, 13.5, c, 1.5)
	Seg(p, 3.5, 9, 8, 13.5, c, 1.5)
	Seg(p, 8, 13.5, 12.5, 9, c, 1.5)
end
function Draw.arrowleft(p, c)
	Seg(p, 14, 8, 2.5, 8, c, 1.5)
	Seg(p, 7, 3.5, 2.5, 8, c, 1.5)
	Seg(p, 2.5, 8, 7, 12.5, c, 1.5)
end
function Draw.arrowright(p, c)
	Seg(p, 2, 8, 13.5, 8, c, 1.5)
	Seg(p, 9, 3.5, 13.5, 8, c, 1.5)
	Seg(p, 13.5, 8, 9, 12.5, c, 1.5)
end
function Draw.plus(p, c)
	Seg(p, 8, 3, 8, 13, c, 1.5)
	Seg(p, 3, 8, 13, 8, c, 1.5)
end
function Draw.power(p, c)
	Seg(p, 10.5, 4.67, 11.7, 5.63, c, 1.5)
	Seg(p, 11.7, 5.63, 12.54, 6.91, c, 1.5)
	Seg(p, 12.54, 6.91, 12.96, 8.39, c, 1.5)
	Seg(p, 12.96, 8.39, 12.91, 9.92, c, 1.5)
	Seg(p, 12.91, 9.92, 12.41, 11.37, c, 1.5)
	Seg(p, 12.41, 11.37, 11.48, 12.59, c, 1.5)
	Seg(p, 11.48, 12.59, 10.23, 13.48, c, 1.5)
	Seg(p, 10.23, 13.48, 8.77, 13.94, c, 1.5)
	Seg(p, 8.77, 13.94, 7.23, 13.94, c, 1.5)
	Seg(p, 7.23, 13.94, 5.77, 13.48, c, 1.5)
	Seg(p, 5.77, 13.48, 4.52, 12.59, c, 1.5)
	Seg(p, 4.52, 12.59, 3.59, 11.37, c, 1.5)
	Seg(p, 3.59, 11.37, 3.09, 9.92, c, 1.5)
	Seg(p, 3.09, 9.92, 3.04, 8.39, c, 1.5)
	Seg(p, 3.04, 8.39, 3.46, 6.91, c, 1.5)
	Seg(p, 3.46, 6.91, 4.3, 5.63, c, 1.5)
	Seg(p, 4.3, 5.63, 5.5, 4.67, c, 1.5)
	Seg(p, 8, 1.8, 8, 8, c, 1.5)
end
function Draw.volume(p, c)
	Seg(p, 1.8, 6, 4.8, 6, c, 1.5)
	Seg(p, 4.8, 6, 8.2, 3, c, 1.5)
	Seg(p, 8.2, 3, 8.2, 13, c, 1.5)
	Seg(p, 8.2, 13, 4.8, 10, c, 1.5)
	Seg(p, 4.8, 10, 1.8, 10, c, 1.5)
	Seg(p, 1.8, 10, 1.8, 6, c, 1.5)
	Seg(p, 11.08, 5.47, 11.68, 6.2, c, 1.5)
	Seg(p, 11.68, 6.2, 12.07, 7.06, c, 1.5)
	Seg(p, 12.07, 7.06, 12.2, 8, c, 1.5)
	Seg(p, 12.2, 8, 12.07, 8.94, c, 1.5)
	Seg(p, 12.07, 8.94, 11.68, 9.8, c, 1.5)
	Seg(p, 11.68, 9.8, 11.08, 10.53, c, 1.5)
	Seg(p, 12.81, 3.54, 13.89, 4.82, c, 1.5)
	Seg(p, 13.89, 4.82, 14.57, 6.35, c, 1.5)
	Seg(p, 14.57, 6.35, 14.8, 8, c, 1.5)
	Seg(p, 14.8, 8, 14.57, 9.65, c, 1.5)
	Seg(p, 14.57, 9.65, 13.89, 11.18, c, 1.5)
	Seg(p, 13.89, 11.18, 12.81, 12.46, c, 1.5)
end
function Draw.mic(p, c)
	Seg(p, 5.5, 4.5, 5.5, 8, c, 1.5)
	Seg(p, 10.5, 4.5, 10.5, 8, c, 1.5)
	Seg(p, 5.5, 4.5, 5.6, 3.8, c, 1.5)
	Seg(p, 5.6, 3.8, 5.9, 3.15, c, 1.5)
	Seg(p, 5.9, 3.15, 6.36, 2.61, c, 1.5)
	Seg(p, 6.36, 2.61, 6.96, 2.23, c, 1.5)
	Seg(p, 6.96, 2.23, 7.64, 2.03, c, 1.5)
	Seg(p, 7.64, 2.03, 8.36, 2.03, c, 1.5)
	Seg(p, 8.36, 2.03, 9.04, 2.23, c, 1.5)
	Seg(p, 9.04, 2.23, 9.64, 2.61, c, 1.5)
	Seg(p, 9.64, 2.61, 10.1, 3.15, c, 1.5)
	Seg(p, 10.1, 3.15, 10.4, 3.8, c, 1.5)
	Seg(p, 10.4, 3.8, 10.5, 4.5, c, 1.5)
	Seg(p, 10.5, 8, 10.4, 8.7, c, 1.5)
	Seg(p, 10.4, 8.7, 10.1, 9.35, c, 1.5)
	Seg(p, 10.1, 9.35, 9.64, 9.89, c, 1.5)
	Seg(p, 9.64, 9.89, 9.04, 10.27, c, 1.5)
	Seg(p, 9.04, 10.27, 8.36, 10.47, c, 1.5)
	Seg(p, 8.36, 10.47, 7.64, 10.47, c, 1.5)
	Seg(p, 7.64, 10.47, 6.96, 10.27, c, 1.5)
	Seg(p, 6.96, 10.27, 6.36, 9.89, c, 1.5)
	Seg(p, 6.36, 9.89, 5.9, 9.35, c, 1.5)
	Seg(p, 5.9, 9.35, 5.6, 8.7, c, 1.5)
	Seg(p, 5.6, 8.7, 5.5, 8, c, 1.5)
	Seg(p, 12.98, 8.44, 12.64, 9.87, c, 1.5)
	Seg(p, 12.64, 9.87, 11.89, 11.15, c, 1.5)
	Seg(p, 11.89, 11.15, 10.8, 12.15, c, 1.5)
	Seg(p, 10.8, 12.15, 9.46, 12.78, c, 1.5)
	Seg(p, 9.46, 12.78, 8, 13, c, 1.5)
	Seg(p, 8, 13, 6.54, 12.78, c, 1.5)
	Seg(p, 6.54, 12.78, 5.2, 12.15, c, 1.5)
	Seg(p, 5.2, 12.15, 4.11, 11.15, c, 1.5)
	Seg(p, 4.11, 11.15, 3.36, 9.87, c, 1.5)
	Seg(p, 3.36, 9.87, 3.02, 8.44, c, 1.5)
	Seg(p, 8, 13, 8, 14.5, c, 1.5)
	Seg(p, 5.5, 14.5, 10.5, 14.5, c, 1.5)
end
function Draw.headphones(p, c)
	Seg(p, 2.4, 8.5, 2.63, 6.92, c, 1.5)
	Seg(p, 2.63, 6.92, 3.29, 5.47, c, 1.5)
	Seg(p, 3.29, 5.47, 4.33, 4.27, c, 1.5)
	Seg(p, 4.33, 4.27, 5.67, 3.41, c, 1.5)
	Seg(p, 5.67, 3.41, 7.2, 2.96, c, 1.5)
	Seg(p, 7.2, 2.96, 8.8, 2.96, c, 1.5)
	Seg(p, 8.8, 2.96, 10.33, 3.41, c, 1.5)
	Seg(p, 10.33, 3.41, 11.67, 4.27, c, 1.5)
	Seg(p, 11.67, 4.27, 12.71, 5.47, c, 1.5)
	Seg(p, 12.71, 5.47, 13.37, 6.92, c, 1.5)
	Seg(p, 13.37, 6.92, 13.6, 8.5, c, 1.5)
	Fill(p, 2, 8.5, 3, 5.2, c)
	Fill(p, 11, 8.5, 3, 5.2, c)
end
function Draw.image(p, c)
	Seg(p, 1.8, 2.5, 14.2, 2.5, c, 1.5)
	Seg(p, 14.2, 2.5, 14.2, 13.5, c, 1.5)
	Seg(p, 14.2, 13.5, 1.8, 13.5, c, 1.5)
	Seg(p, 1.8, 13.5, 1.8, 2.5, c, 1.5)
	Fill(p, 4.1, 5, 2.4, 2.4, c, true)
	Seg(p, 2, 12.5, 6, 8.5, c, 1.5)
	Seg(p, 6, 8.5, 9, 11.5, c, 1.5)
	Seg(p, 9, 11.5, 11, 9.5, c, 1.5)
	Seg(p, 11, 9.5, 14, 12.5, c, 1.5)
end
function Draw.video(p, c)
	Seg(p, 1.5, 4, 10, 4, c, 1.5)
	Seg(p, 10, 4, 10, 12, c, 1.5)
	Seg(p, 10, 12, 1.5, 12, c, 1.5)
	Seg(p, 1.5, 12, 1.5, 4, c, 1.5)
	Seg(p, 10, 7.2, 14.5, 4.8, c, 1.5)
	Seg(p, 14.5, 4.8, 14.5, 11.2, c, 1.5)
	Seg(p, 14.5, 11.2, 10, 8.8, c, 1.5)
end
function Draw.monitor(p, c)
	Seg(p, 1.5, 2.5, 14.5, 2.5, c, 1.5)
	Seg(p, 14.5, 2.5, 14.5, 10.5, c, 1.5)
	Seg(p, 14.5, 10.5, 1.5, 10.5, c, 1.5)
	Seg(p, 1.5, 10.5, 1.5, 2.5, c, 1.5)
	Seg(p, 8, 10.5, 8, 13.5, c, 1.5)
	Seg(p, 5, 13.5, 11, 13.5, c, 1.5)
end
function Draw.phone(p, c)
	Seg(p, 4.5, 1.5, 11.5, 1.5, c, 1.5)
	Seg(p, 11.5, 1.5, 11.5, 14.5, c, 1.5)
	Seg(p, 11.5, 14.5, 4.5, 14.5, c, 1.5)
	Seg(p, 4.5, 14.5, 4.5, 1.5, c, 1.5)
	Seg(p, 7, 12.6, 9, 12.6, c, 1.5)
end
function Draw.cloud(p, c)
	Seg(p, 4.2, 12.5, 11.8, 12.5, c, 1.5)
	Seg(p, 4.2, 12.5, 3.41, 12.39, c, 1.5)
	Seg(p, 3.41, 12.39, 2.69, 12.06, c, 1.5)
	Seg(p, 2.69, 12.06, 2.08, 11.53, c, 1.5)
	Seg(p, 2.08, 11.53, 1.65, 10.86, c, 1.5)
	Seg(p, 1.65, 10.86, 1.43, 10.1, c, 1.5)
	Seg(p, 1.43, 10.1, 1.43, 9.3, c, 1.5)
	Seg(p, 1.43, 9.3, 1.65, 8.54, c, 1.5)
	Seg(p, 1.65, 8.54, 2.08, 7.87, c, 1.5)
	Seg(p, 2.08, 7.87, 2.69, 7.34, c, 1.5)
	Seg(p, 2.69, 7.34, 3.41, 7.01, c, 1.5)
	Seg(p, 3.41, 7.01, 4.2, 6.9, c, 1.5)
	Seg(p, 4.61, 7.1, 4.85, 6.11, c, 1.5)
	Seg(p, 4.85, 6.11, 5.37, 5.24, c, 1.5)
	Seg(p, 5.37, 5.24, 6.13, 4.56, c, 1.5)
	Seg(p, 6.13, 4.56, 7.06, 4.13, c, 1.5)
	Seg(p, 7.06, 4.13, 8.07, 4, c, 1.5)
	Seg(p, 8.07, 4, 9.07, 4.17, c, 1.5)
	Seg(p, 9.07, 4.17, 9.98, 4.63, c, 1.5)
	Seg(p, 9.98, 4.63, 10.71, 5.34, c, 1.5)
	Seg(p, 10.71, 5.34, 11.19, 6.24, c, 1.5)
	Seg(p, 11.8, 7.1, 12.56, 7.21, c, 1.5)
	Seg(p, 12.56, 7.21, 13.26, 7.53, c, 1.5)
	Seg(p, 13.26, 7.53, 13.84, 8.03, c, 1.5)
	Seg(p, 13.84, 8.03, 14.26, 8.68, c, 1.5)
	Seg(p, 14.26, 8.68, 14.47, 9.42, c, 1.5)
	Seg(p, 14.47, 9.42, 14.47, 10.18, c, 1.5)
	Seg(p, 14.47, 10.18, 14.26, 10.92, c, 1.5)
	Seg(p, 14.26, 10.92, 13.84, 11.57, c, 1.5)
	Seg(p, 13.84, 11.57, 13.26, 12.07, c, 1.5)
	Seg(p, 13.26, 12.07, 12.56, 12.39, c, 1.5)
	Seg(p, 12.56, 12.39, 11.8, 12.5, c, 1.5)
end
function Draw.database(p, c)
	Ring(p, 3, 2, 10, 4, c, 1.5)
	Seg(p, 3, 4, 3, 12, c, 1.5)
	Seg(p, 13, 4, 13, 12, c, 1.5)
	Seg(p, 13, 8, 12.8, 8.56, c, 1.5)
	Seg(p, 12.8, 8.56, 12.21, 9.08, c, 1.5)
	Seg(p, 12.21, 9.08, 11.27, 9.51, c, 1.5)
	Seg(p, 11.27, 9.51, 10.08, 9.82, c, 1.5)
	Seg(p, 10.08, 9.82, 8.71, 9.98, c, 1.5)
	Seg(p, 8.71, 9.98, 7.29, 9.98, c, 1.5)
	Seg(p, 7.29, 9.98, 5.92, 9.82, c, 1.5)
	Seg(p, 5.92, 9.82, 4.73, 9.51, c, 1.5)
	Seg(p, 4.73, 9.51, 3.79, 9.08, c, 1.5)
	Seg(p, 3.79, 9.08, 3.2, 8.56, c, 1.5)
	Seg(p, 3.2, 8.56, 3, 8, c, 1.5)
	Seg(p, 13, 12, 12.8, 12.56, c, 1.5)
	Seg(p, 12.8, 12.56, 12.21, 13.08, c, 1.5)
	Seg(p, 12.21, 13.08, 11.27, 13.51, c, 1.5)
	Seg(p, 11.27, 13.51, 10.08, 13.82, c, 1.5)
	Seg(p, 10.08, 13.82, 8.71, 13.98, c, 1.5)
	Seg(p, 8.71, 13.98, 7.29, 13.98, c, 1.5)
	Seg(p, 7.29, 13.98, 5.92, 13.82, c, 1.5)
	Seg(p, 5.92, 13.82, 4.73, 13.51, c, 1.5)
	Seg(p, 4.73, 13.51, 3.79, 13.08, c, 1.5)
	Seg(p, 3.79, 13.08, 3.2, 12.56, c, 1.5)
	Seg(p, 3.2, 12.56, 3, 12, c, 1.5)
end
function Draw.server(p, c)
	Seg(p, 2, 2.5, 14, 2.5, c, 1.5)
	Seg(p, 14, 2.5, 14, 7, c, 1.5)
	Seg(p, 14, 7, 2, 7, c, 1.5)
	Seg(p, 2, 7, 2, 2.5, c, 1.5)
	Seg(p, 2, 9, 14, 9, c, 1.5)
	Seg(p, 14, 9, 14, 13.5, c, 1.5)
	Seg(p, 14, 13.5, 2, 13.5, c, 1.5)
	Seg(p, 2, 13.5, 2, 9, c, 1.5)
	Fill(p, 3.8, 4, 1.6, 1.6, c, true)
	Fill(p, 3.8, 10.4, 1.6, 1.6, c, true)
	Seg(p, 8, 4.8, 11.5, 4.8, c, 1.2)
	Seg(p, 8, 11.2, 11.5, 11.2, c, 1.2)
end
function Draw.layers(p, c)
	Seg(p, 8, 1.5, 14.5, 5, c, 1.5)
	Seg(p, 14.5, 5, 8, 8.5, c, 1.5)
	Seg(p, 8, 8.5, 1.5, 5, c, 1.5)
	Seg(p, 1.5, 5, 8, 1.5, c, 1.5)
	Seg(p, 1.5, 8, 8, 11.5, c, 1.5)
	Seg(p, 8, 11.5, 14.5, 8, c, 1.5)
	Seg(p, 1.5, 11, 8, 14.5, c, 1.5)
	Seg(p, 8, 14.5, 14.5, 11, c, 1.5)
end
function Draw.box(p, c)
	Seg(p, 8, 1.5, 14, 4.8, c, 1.5)
	Seg(p, 14, 4.8, 14, 11.2, c, 1.5)
	Seg(p, 14, 11.2, 8, 14.5, c, 1.5)
	Seg(p, 8, 14.5, 2, 11.2, c, 1.5)
	Seg(p, 2, 11.2, 2, 4.8, c, 1.5)
	Seg(p, 2, 4.8, 8, 1.5, c, 1.5)
	Seg(p, 2, 4.8, 8, 8.2, c, 1.5)
	Seg(p, 8, 8.2, 14, 4.8, c, 1.5)
	Seg(p, 8, 8.2, 8, 14.5, c, 1.5)
end
function Draw.calendar(p, c)
	Seg(p, 2, 3.5, 14, 3.5, c, 1.5)
	Seg(p, 14, 3.5, 14, 14, c, 1.5)
	Seg(p, 14, 14, 2, 14, c, 1.5)
	Seg(p, 2, 14, 2, 3.5, c, 1.5)
	Seg(p, 2, 7, 14, 7, c, 1.5)
	Seg(p, 5.5, 1.8, 5.5, 4.8, c, 1.5)
	Seg(p, 10.5, 1.8, 10.5, 4.8, c, 1.5)
	Fill(p, 4.7, 9.2, 1.6, 1.6, c, true)
	Fill(p, 7.2, 9.2, 1.6, 1.6, c, true)
	Fill(p, 9.7, 9.2, 1.6, 1.6, c, true)
	Fill(p, 4.7, 11.3, 1.6, 1.6, c, true)
	Fill(p, 7.2, 11.3, 1.6, 1.6, c, true)
end
function Draw.bookmark(p, c)
	Seg(p, 4, 1.8, 12, 1.8, c, 1.5)
	Seg(p, 12, 1.8, 12, 14.2, c, 1.5)
	Seg(p, 12, 14.2, 8, 10.8, c, 1.5)
	Seg(p, 8, 10.8, 4, 14.2, c, 1.5)
	Seg(p, 4, 14.2, 4, 1.8, c, 1.5)
end
function Draw.book(p, c)
	Seg(p, 8, 4, 8, 13.5, c, 1.5)
	Seg(p, 8, 4, 5, 2.5, c, 1.5)
	Seg(p, 5, 2.5, 1.8, 3.2, c, 1.5)
	Seg(p, 1.8, 3.2, 1.8, 12.2, c, 1.5)
	Seg(p, 1.8, 12.2, 5, 11.5, c, 1.5)
	Seg(p, 5, 11.5, 8, 13.5, c, 1.5)
	Seg(p, 8, 4, 11, 2.5, c, 1.5)
	Seg(p, 11, 2.5, 14.2, 3.2, c, 1.5)
	Seg(p, 14.2, 3.2, 14.2, 12.2, c, 1.5)
	Seg(p, 14.2, 12.2, 11, 11.5, c, 1.5)
	Seg(p, 11, 11.5, 8, 13.5, c, 1.5)
end
function Draw.compass(p, c)
	Ring(p, 1.7, 1.7, 12.6, 12.6, c, 1.5)
	Seg(p, 10.8, 5.2, 9.2, 9.2, c, 1.3)
	Seg(p, 9.2, 9.2, 5.2, 10.8, c, 1.3)
	Seg(p, 5.2, 10.8, 6.8, 6.8, c, 1.3)
	Seg(p, 6.8, 6.8, 10.8, 5.2, c, 1.3)
	Fill(p, 7.1, 7.1, 1.8, 1.8, c, true)
end
function Draw.anchor(p, c)
	Ring(p, 6.4, 1.8, 3.2, 3.2, c, 1.5)
	Seg(p, 8, 5, 8, 14, c, 1.5)
	Seg(p, 5, 7.2, 11, 7.2, c, 1.5)
	Seg(p, 13.6, 9.5, 12.94, 11.04, c, 1.5)
	Seg(p, 12.94, 11.04, 11.86, 12.33, c, 1.5)
	Seg(p, 11.86, 12.33, 10.45, 13.26, c, 1.5)
	Seg(p, 10.45, 13.26, 8.84, 13.74, c, 1.5)
	Seg(p, 8.84, 13.74, 7.16, 13.74, c, 1.5)
	Seg(p, 7.16, 13.74, 5.55, 13.26, c, 1.5)
	Seg(p, 5.55, 13.26, 4.14, 12.33, c, 1.5)
	Seg(p, 4.14, 12.33, 3.06, 11.04, c, 1.5)
	Seg(p, 3.06, 11.04, 2.4, 9.5, c, 1.5)
	Seg(p, 2.4, 9.5, 2.2, 7.6, c, 1.3)
	Seg(p, 13.6, 9.5, 13.8, 7.6, c, 1.3)
end
function Draw.skull(p, c)
	Ring(p, 2.5, 1.5, 11, 9.5, c, 1.5)
	Seg(p, 5.2, 10.5, 5.2, 14, c, 1.5)
	Seg(p, 5.2, 14, 10.8, 14, c, 1.5)
	Seg(p, 10.8, 14, 10.8, 10.5, c, 1.5)
	Fill(p, 4.6, 5.7, 2.6, 2.6, c, true)
	Fill(p, 8.8, 5.7, 2.6, 2.6, c, true)
	Seg(p, 8, 11.5, 8, 14, c, 1.2)
end
function Draw.ghost(p, c)
	Seg(p, 3, 14, 3, 7.5, c, 1.5)
	Seg(p, 3, 7.5, 3.2, 6.09, c, 1.5)
	Seg(p, 3.2, 6.09, 3.79, 4.8, c, 1.5)
	Seg(p, 3.79, 4.8, 4.73, 3.72, c, 1.5)
	Seg(p, 4.73, 3.72, 5.92, 2.95, c, 1.5)
	Seg(p, 5.92, 2.95, 7.29, 2.55, c, 1.5)
	Seg(p, 7.29, 2.55, 8.71, 2.55, c, 1.5)
	Seg(p, 8.71, 2.55, 10.08, 2.95, c, 1.5)
	Seg(p, 10.08, 2.95, 11.27, 3.72, c, 1.5)
	Seg(p, 11.27, 3.72, 12.21, 4.8, c, 1.5)
	Seg(p, 12.21, 4.8, 12.8, 6.09, c, 1.5)
	Seg(p, 12.8, 6.09, 13, 7.5, c, 1.5)
	Seg(p, 13, 7.5, 13, 14, c, 1.5)
	Seg(p, 3, 14, 5.5, 12, c, 1.5)
	Seg(p, 5.5, 12, 8, 14, c, 1.5)
	Seg(p, 8, 14, 10.5, 12, c, 1.5)
	Seg(p, 10.5, 12, 13, 14, c, 1.5)
	Fill(p, 5.1, 6.3, 1.8, 1.8, c, true)
	Fill(p, 9.1, 6.3, 1.8, 1.8, c, true)
end
function Draw.axe(p, c)
	Seg(p, 3, 14, 10.5, 6, c, 1.5)
	Seg(p, 7.5, 3, 11.5, 2, c, 1.5)
	Seg(p, 11.5, 2, 14.2, 5.6, c, 1.5)
	Seg(p, 14.2, 5.6, 12.2, 9.5, c, 1.5)
	Seg(p, 12.2, 9.5, 10, 8, c, 1.5)
	Seg(p, 7.5, 3, 9.2, 5.2, c, 1.4)
end
function Draw.pickaxe(p, c)
	Seg(p, 2.8, 13.2, 12.6, 3.4, c, 1.7)
	Seg(p, 5.21, 2.02, 7.14, 1.46, c, 1.5)
	Seg(p, 7.14, 1.46, 9.15, 1.5, c, 1.5)
	Seg(p, 9.15, 1.5, 11.05, 2.15, c, 1.5)
	Seg(p, 11.05, 2.15, 12.67, 3.33, c, 1.5)
	Seg(p, 12.67, 3.33, 13.85, 4.95, c, 1.5)
	Seg(p, 13.85, 4.95, 14.5, 6.85, c, 1.5)
	Seg(p, 14.5, 6.85, 14.54, 8.86, c, 1.5)
	Seg(p, 14.54, 8.86, 13.98, 10.79, c, 1.5)
end
function Draw.hammer(p, c)
	Seg(p, 2.2, 4.8, 6.8, 1.8, c, 1.5)
	Seg(p, 6.8, 1.8, 10.6, 6.4, c, 1.5)
	Seg(p, 10.6, 6.4, 6, 9.6, c, 1.5)
	Seg(p, 6, 9.6, 2.2, 4.8, c, 1.5)
	Seg(p, 8.3, 8, 13, 14, c, 2)
end
function Draw.wrench(p, c)
	Seg(p, 13.68, 4.72, 13.8, 5.76, c, 1.5)
	Seg(p, 13.8, 5.76, 13.59, 6.78, c, 1.5)
	Seg(p, 13.59, 6.78, 13.08, 7.69, c, 1.5)
	Seg(p, 13.08, 7.69, 12.32, 8.4, c, 1.5)
	Seg(p, 12.32, 8.4, 11.38, 8.86, c, 1.5)
	Seg(p, 11.38, 8.86, 10.35, 9, c, 1.5)
	Seg(p, 10.35, 9, 9.32, 8.82, c, 1.5)
	Seg(p, 9.32, 8.82, 8.39, 8.34, c, 1.5)
	Seg(p, 8.39, 8.34, 7.66, 7.61, c, 1.5)
	Seg(p, 7.66, 7.61, 7.18, 6.68, c, 1.5)
	Seg(p, 7.18, 6.68, 7, 5.65, c, 1.5)
	Seg(p, 7, 5.65, 7.14, 4.62, c, 1.5)
	Seg(p, 7.14, 4.62, 7.6, 3.68, c, 1.5)
	Seg(p, 7.6, 3.68, 8.31, 2.92, c, 1.5)
	Seg(p, 8.31, 2.92, 9.22, 2.41, c, 1.5)
	Seg(p, 9.22, 2.41, 10.24, 2.2, c, 1.5)
	Seg(p, 10.24, 2.2, 11.28, 2.32, c, 1.5)
	Seg(p, 8.2, 7.8, 2.8, 13.2, c, 2.2)
end
function Draw.magnet(p, c)
	Seg(p, 2.5, 7.5, 2.72, 5.95, c, 1.5)
	Seg(p, 2.72, 5.95, 3.37, 4.53, c, 1.5)
	Seg(p, 3.37, 4.53, 4.4, 3.34, c, 1.5)
	Seg(p, 4.4, 3.34, 5.72, 2.5, c, 1.5)
	Seg(p, 5.72, 2.5, 7.22, 2.06, c, 1.5)
	Seg(p, 7.22, 2.06, 8.78, 2.06, c, 1.5)
	Seg(p, 8.78, 2.06, 10.28, 2.5, c, 1.5)
	Seg(p, 10.28, 2.5, 11.6, 3.34, c, 1.5)
	Seg(p, 11.6, 3.34, 12.63, 4.53, c, 1.5)
	Seg(p, 12.63, 4.53, 13.28, 5.95, c, 1.5)
	Seg(p, 13.28, 5.95, 13.5, 7.5, c, 1.5)
	Seg(p, 5.5, 7.5, 5.6, 6.8, c, 1.5)
	Seg(p, 5.6, 6.8, 5.9, 6.15, c, 1.5)
	Seg(p, 5.9, 6.15, 6.36, 5.61, c, 1.5)
	Seg(p, 6.36, 5.61, 6.96, 5.23, c, 1.5)
	Seg(p, 6.96, 5.23, 7.64, 5.03, c, 1.5)
	Seg(p, 7.64, 5.03, 8.36, 5.03, c, 1.5)
	Seg(p, 8.36, 5.03, 9.04, 5.23, c, 1.5)
	Seg(p, 9.04, 5.23, 9.64, 5.61, c, 1.5)
	Seg(p, 9.64, 5.61, 10.1, 6.15, c, 1.5)
	Seg(p, 10.1, 6.15, 10.4, 6.8, c, 1.5)
	Seg(p, 10.4, 6.8, 10.5, 7.5, c, 1.5)
	Seg(p, 2.5, 7.5, 2.5, 13.5, c, 1.5)
	Seg(p, 2.5, 13.5, 5.5, 13.5, c, 1.5)
	Seg(p, 5.5, 13.5, 5.5, 7.5, c, 1.5)
	Seg(p, 10.5, 7.5, 10.5, 13.5, c, 1.5)
	Seg(p, 10.5, 13.5, 13.5, 13.5, c, 1.5)
	Seg(p, 13.5, 13.5, 13.5, 7.5, c, 1.5)
end
function Draw.scissors(p, c)
	Ring(p, 2.3, 9.8, 4.4, 4.4, c, 1.5)
	Ring(p, 9.3, 9.8, 4.4, 4.4, c, 1.5)
	Seg(p, 5.9, 10.3, 12.2, 2, c, 1.5)
	Seg(p, 10.1, 10.3, 3.8, 2, c, 1.5)
end
function Draw.brush(p, c)
	Seg(p, 14, 2, 8, 8, c, 2)
	Seg(p, 7, 8, 9, 10, c, 1.4)
	Seg(p, 9, 10, 6.5, 13, c, 1.4)
	Seg(p, 6.5, 13, 2.5, 13.8, c, 1.4)
	Seg(p, 2.5, 13.8, 3.8, 10.2, c, 1.4)
	Seg(p, 3.8, 10.2, 7, 8, c, 1.4)
end
function Draw.palette(p, c)
	Ring(p, 1.5, 2, 13, 12, c, 1.5)
	Fill(p, 4, 5.8, 2, 2, c, true)
	Fill(p, 7.2, 3.8, 2, 2, c, true)
	Fill(p, 10.4, 6, 2, 2, c, true)
	Ring(p, 8.5, 9.8, 3, 3, c, 1.3)
end
function Draw.leaf(p, c)
	Seg(p, 3, 13, 3, 7.5, c, 1.5)
	Seg(p, 3, 7.5, 8, 2.5, c, 1.5)
	Seg(p, 8, 2.5, 13.5, 2.5, c, 1.5)
	Seg(p, 13.5, 2.5, 13.5, 8, c, 1.5)
	Seg(p, 13.5, 8, 8.5, 13, c, 1.5)
	Seg(p, 8.5, 13, 3, 13, c, 1.5)
	Seg(p, 3, 13, 10, 6, c, 1.3)
end
function Draw.tree(p, c)
	Seg(p, 8, 1.5, 12.5, 7.5, c, 1.5)
	Seg(p, 12.5, 7.5, 10, 7.5, c, 1.5)
	Seg(p, 10, 7.5, 13, 11.5, c, 1.5)
	Seg(p, 13, 11.5, 3, 11.5, c, 1.5)
	Seg(p, 3, 11.5, 6, 7.5, c, 1.5)
	Seg(p, 6, 7.5, 3.5, 7.5, c, 1.5)
	Seg(p, 3.5, 7.5, 8, 1.5, c, 1.5)
	Seg(p, 8, 11.5, 8, 14.5, c, 1.5)
end
function Draw.flower(p, c)
	Fill(p, 6.5, 6.5, 3, 3, c, true)
	Ring(p, 5.7, 1.7, 4.6, 4.6, c, 1.3)
	Ring(p, 5.7, 9.7, 4.6, 4.6, c, 1.3)
	Ring(p, 1.7, 5.7, 4.6, 4.6, c, 1.3)
	Ring(p, 9.7, 5.7, 4.6, 4.6, c, 1.3)
end
function Draw.fish(p, c)
	Ring(p, 1.8, 4.5, 9.5, 7, c, 1.5)
	Seg(p, 11, 8, 14.5, 5, c, 1.5)
	Seg(p, 14.5, 5, 14.5, 11, c, 1.5)
	Seg(p, 14.5, 11, 11, 8, c, 1.5)
	Fill(p, 4.2, 6.4, 1.6, 1.6, c, true)
end
function Draw.cake(p, c)
	Seg(p, 2.5, 8, 13.5, 8, c, 1.5)
	Seg(p, 13.5, 8, 13.5, 14, c, 1.5)
	Seg(p, 13.5, 14, 2.5, 14, c, 1.5)
	Seg(p, 2.5, 14, 2.5, 8, c, 1.5)
	Seg(p, 2.5, 11, 5, 10, c, 1.3)
	Seg(p, 5, 10, 8, 11, c, 1.3)
	Seg(p, 8, 11, 11, 10, c, 1.3)
	Seg(p, 11, 10, 13.5, 11, c, 1.3)
	Seg(p, 8, 4.8, 8, 8, c, 1.5)
	Fill(p, 7, 2.5, 2, 2, c, true)
end
function Draw.coffee(p, c)
	Seg(p, 2.5, 6, 10.5, 6, c, 1.5)
	Seg(p, 10.5, 6, 10.5, 13.5, c, 1.5)
	Seg(p, 10.5, 13.5, 2.5, 13.5, c, 1.5)
	Seg(p, 2.5, 13.5, 2.5, 6, c, 1.5)
	Seg(p, 10.5, 7.1, 11.18, 7.2, c, 1.5)
	Seg(p, 11.18, 7.2, 11.8, 7.48, c, 1.5)
	Seg(p, 11.8, 7.48, 12.31, 7.93, c, 1.5)
	Seg(p, 12.31, 7.93, 12.68, 8.5, c, 1.5)
	Seg(p, 12.68, 8.5, 12.88, 9.16, c, 1.5)
	Seg(p, 12.88, 9.16, 12.88, 9.84, c, 1.5)
	Seg(p, 12.88, 9.84, 12.68, 10.5, c, 1.5)
	Seg(p, 12.68, 10.5, 12.31, 11.07, c, 1.5)
	Seg(p, 12.31, 11.07, 11.8, 11.52, c, 1.5)
	Seg(p, 11.8, 11.52, 11.18, 11.8, c, 1.5)
	Seg(p, 11.18, 11.8, 10.5, 11.9, c, 1.5)
	Seg(p, 5, 2.2, 5, 4.5, c, 1.3)
	Seg(p, 8, 2.2, 8, 4.5, c, 1.3)
end
function Draw.pizza(p, c)
	Seg(p, 1.8, 3.5, 14.2, 3.5, c, 1.5)
	Seg(p, 14.2, 3.5, 8, 14.5, c, 1.5)
	Seg(p, 8, 14.5, 1.8, 3.5, c, 1.5)
	Fill(p, 5.1, 5.6, 1.8, 1.8, c, true)
	Fill(p, 9.1, 5.6, 1.8, 1.8, c, true)
	Fill(p, 7.1, 9.1, 1.8, 1.8, c, true)
end
function Draw.apple(p, c)
	Ring(p, 2.5, 4.5, 11, 10, c, 1.5)
	Seg(p, 8, 4.8, 8.6, 2, c, 1.3)
	Seg(p, 9, 3, 11.5, 2.2, c, 1.3)
end
function Draw.car(p, c)
	Seg(p, 1.5, 10.5, 1.5, 7.5, c, 1.5)
	Seg(p, 1.5, 7.5, 4, 7, c, 1.5)
	Seg(p, 4, 7, 5.5, 4, c, 1.5)
	Seg(p, 5.5, 4, 10.5, 4, c, 1.5)
	Seg(p, 10.5, 4, 12, 7, c, 1.5)
	Seg(p, 12, 7, 14.5, 7.5, c, 1.5)
	Seg(p, 14.5, 7.5, 14.5, 10.5, c, 1.5)
	Seg(p, 14.5, 10.5, 1.5, 10.5, c, 1.5)
	Ring(p, 3, 9.4, 3.6, 3.6, c, 1.5)
	Ring(p, 9.4, 9.4, 3.6, 3.6, c, 1.5)
end
function Draw.plane(p, c)
	Seg(p, 8, 1.5, 9.5, 6, c, 1.3)
	Seg(p, 9.5, 6, 14.5, 9, c, 1.3)
	Seg(p, 14.5, 9, 14.5, 10.3, c, 1.3)
	Seg(p, 14.5, 10.3, 9.5, 9, c, 1.3)
	Seg(p, 9.5, 9, 9, 12.5, c, 1.3)
	Seg(p, 9, 12.5, 11, 13.8, c, 1.3)
	Seg(p, 11, 13.8, 11, 14.8, c, 1.3)
	Seg(p, 11, 14.8, 8, 14, c, 1.3)
	Seg(p, 8, 14, 5, 14.8, c, 1.3)
	Seg(p, 5, 14.8, 5, 13.8, c, 1.3)
	Seg(p, 5, 13.8, 7, 12.5, c, 1.3)
	Seg(p, 7, 12.5, 6.5, 9, c, 1.3)
	Seg(p, 6.5, 9, 1.5, 10.3, c, 1.3)
	Seg(p, 1.5, 10.3, 1.5, 9, c, 1.3)
	Seg(p, 1.5, 9, 6.5, 6, c, 1.3)
	Seg(p, 6.5, 6, 8, 1.5, c, 1.3)
end
function Draw.ship(p, c)
	Seg(p, 2, 10, 14, 10, c, 1.5)
	Seg(p, 14, 10, 12, 13.5, c, 1.5)
	Seg(p, 12, 13.5, 4, 13.5, c, 1.5)
	Seg(p, 4, 13.5, 2, 10, c, 1.5)
	Seg(p, 8, 2, 8, 10, c, 1.5)
	Seg(p, 8, 2.8, 12.8, 8.5, c, 1.3)
	Seg(p, 12.8, 8.5, 8, 8.5, c, 1.3)
	Seg(p, 8, 8.5, 8, 2.8, c, 1.3)
end
function Draw.dice(p, c)
	Seg(p, 2.5, 2.5, 13.5, 2.5, c, 1.5)
	Seg(p, 13.5, 2.5, 13.5, 13.5, c, 1.5)
	Seg(p, 13.5, 13.5, 2.5, 13.5, c, 1.5)
	Seg(p, 2.5, 13.5, 2.5, 2.5, c, 1.5)
	Fill(p, 4.7, 4.7, 1.8, 1.8, c, true)
	Fill(p, 9.5, 4.7, 1.8, 1.8, c, true)
	Fill(p, 7.1, 7.1, 1.8, 1.8, c, true)
	Fill(p, 4.7, 9.5, 1.8, 1.8, c, true)
	Fill(p, 9.5, 9.5, 1.8, 1.8, c, true)
end
function Draw.gamepad(p, c)
	Seg(p, 3.5, 5, 12.5, 5, c, 1.5)
	Seg(p, 12.5, 5, 14.8, 11, c, 1.5)
	Seg(p, 14.8, 11, 13, 12.5, c, 1.5)
	Seg(p, 13, 12.5, 10.5, 10.5, c, 1.5)
	Seg(p, 10.5, 10.5, 5.5, 10.5, c, 1.5)
	Seg(p, 5.5, 10.5, 3, 12.5, c, 1.5)
	Seg(p, 3, 12.5, 1.2, 11, c, 1.5)
	Seg(p, 1.2, 11, 3.5, 5, c, 1.5)
	Seg(p, 5, 6.8, 5, 9.2, c, 1.3)
	Seg(p, 3.8, 8, 6.2, 8, c, 1.3)
	Fill(p, 9.7, 6.2, 1.6, 1.6, c, true)
	Fill(p, 11.4, 8, 1.6, 1.6, c, true)
end
function Draw.hash(p, c)
	Seg(p, 6, 2.5, 5, 13.5, c, 1.5)
	Seg(p, 11, 2.5, 10, 13.5, c, 1.5)
	Seg(p, 2.5, 6, 13.5, 6, c, 1.5)
	Seg(p, 2.5, 10, 13.5, 10, c, 1.5)
end
function Draw.percent(p, c)
	Seg(p, 12.5, 3, 3.5, 13, c, 1.5)
	Ring(p, 2.8, 2.8, 4, 4, c, 1.4)
	Ring(p, 9.2, 9.2, 4, 4, c, 1.4)
end
function Draw.dollar(p, c)
	Seg(p, 11, 5, 10, 3.8, c, 1.4)
	Seg(p, 10, 3.8, 6, 3.8, c, 1.4)
	Seg(p, 6, 3.8, 5, 5, c, 1.4)
	Seg(p, 5, 5, 5, 6.5, c, 1.4)
	Seg(p, 5, 6.5, 6.5, 7.8, c, 1.4)
	Seg(p, 6.5, 7.8, 9.5, 8.3, c, 1.4)
	Seg(p, 9.5, 8.3, 11, 9.6, c, 1.4)
	Seg(p, 11, 9.6, 11, 11, c, 1.4)
	Seg(p, 11, 11, 10, 12.2, c, 1.4)
	Seg(p, 10, 12.2, 6, 12.2, c, 1.4)
	Seg(p, 6, 12.2, 5, 11, c, 1.4)
	Seg(p, 8, 1.5, 8, 14.5, c, 1.3)
end
function Draw.ticket(p, c)
	Seg(p, 1.8, 4.5, 14.2, 4.5, c, 1.5)
	Seg(p, 14.2, 4.5, 14.2, 7, c, 1.5)
	Seg(p, 14.2, 7, 13, 8, c, 1.5)
	Seg(p, 13, 8, 14.2, 9, c, 1.5)
	Seg(p, 14.2, 9, 14.2, 11.5, c, 1.5)
	Seg(p, 14.2, 11.5, 1.8, 11.5, c, 1.5)
	Seg(p, 1.8, 11.5, 1.8, 9, c, 1.5)
	Seg(p, 1.8, 9, 3, 8, c, 1.5)
	Seg(p, 3, 8, 1.8, 7, c, 1.5)
	Seg(p, 1.8, 7, 1.8, 4.5, c, 1.5)
	Seg(p, 9.5, 5.6, 9.5, 10.4, c, 1.2)
end
function Draw.medal(p, c)
	Ring(p, 4, 5.5, 8, 8, c, 1.5)
	Seg(p, 5, 1.8, 6.8, 6, c, 1.5)
	Seg(p, 11, 1.8, 9.2, 6, c, 1.5)
	Fill(p, 7, 8.5, 2, 2, c, true)
end
function Draw.thumbsup(p, c)
	Seg(p, 2, 7, 5, 7, c, 1.5)
	Seg(p, 5, 7, 5, 14, c, 1.5)
	Seg(p, 5, 14, 2, 14, c, 1.5)
	Seg(p, 2, 14, 2, 7, c, 1.5)
	Seg(p, 5, 7.5, 7.8, 2, c, 1.5)
	Seg(p, 7.8, 2, 9.5, 2.8, c, 1.5)
	Seg(p, 9.5, 2.8, 9, 6.5, c, 1.5)
	Seg(p, 9, 6.5, 13.8, 6.8, c, 1.5)
	Seg(p, 13.8, 6.8, 13, 13.5, c, 1.5)
	Seg(p, 13, 13.5, 5, 13.5, c, 1.5)
end
function Draw.smile(p, c)
	Ring(p, 1.7, 1.7, 12.6, 12.6, c, 1.5)
	Fill(p, 4.9, 5.6, 1.8, 1.8, c, true)
	Fill(p, 9.3, 5.6, 1.8, 1.8, c, true)
	Seg(p, 11.44, 9.61, 10.86, 10.51, c, 1.5)
	Seg(p, 10.86, 10.51, 10.04, 11.2, c, 1.5)
	Seg(p, 10.04, 11.2, 9.06, 11.65, c, 1.5)
	Seg(p, 9.06, 11.65, 8, 11.8, c, 1.5)
	Seg(p, 8, 11.8, 6.94, 11.65, c, 1.5)
	Seg(p, 6.94, 11.65, 5.96, 11.2, c, 1.5)
	Seg(p, 5.96, 11.2, 5.14, 10.51, c, 1.5)
	Seg(p, 5.14, 10.51, 4.56, 9.61, c, 1.5)
end
function Draw.navigation(p, c)
	Seg(p, 14, 2, 2, 7.5, c, 1.5)
	Seg(p, 2, 7.5, 7.5, 8.5, c, 1.5)
	Seg(p, 7.5, 8.5, 8.5, 14, c, 1.5)
	Seg(p, 8.5, 14, 14, 2, c, 1.5)
end
function Draw.cursor(p, c)
	Seg(p, 3, 2, 3, 13, c, 1.5)
	Seg(p, 3, 13, 6, 10, c, 1.5)
	Seg(p, 6, 10, 8.2, 14.5, c, 1.5)
	Seg(p, 8.2, 14.5, 10.2, 13.5, c, 1.5)
	Seg(p, 10.2, 13.5, 8, 9, c, 1.5)
	Seg(p, 8, 9, 12, 9, c, 1.5)
	Seg(p, 12, 9, 3, 2, c, 1.5)
end
function Draw.move(p, c)
	Seg(p, 8, 1.5, 8, 14.5, c, 1.5)
	Seg(p, 1.5, 8, 14.5, 8, c, 1.5)
	Seg(p, 6, 3.5, 8, 1.5, c, 1.5)
	Seg(p, 8, 1.5, 10, 3.5, c, 1.5)
	Seg(p, 6, 12.5, 8, 14.5, c, 1.5)
	Seg(p, 8, 14.5, 10, 12.5, c, 1.5)
	Seg(p, 3.5, 6, 1.5, 8, c, 1.5)
	Seg(p, 1.5, 8, 3.5, 10, c, 1.5)
	Seg(p, 12.5, 6, 14.5, 8, c, 1.5)
	Seg(p, 14.5, 8, 12.5, 10, c, 1.5)
end
function Draw.maximize(p, c)
	Seg(p, 2, 6, 2, 2, c, 1.5)
	Seg(p, 2, 2, 6, 2, c, 1.5)
	Seg(p, 10, 2, 14, 2, c, 1.5)
	Seg(p, 14, 2, 14, 6, c, 1.5)
	Seg(p, 14, 10, 14, 14, c, 1.5)
	Seg(p, 14, 14, 10, 14, c, 1.5)
	Seg(p, 6, 14, 2, 14, c, 1.5)
	Seg(p, 2, 14, 2, 10, c, 1.5)
end
function Draw.shuffle(p, c)
	Seg(p, 1.8, 4.5, 5, 4.5, c, 1.5)
	Seg(p, 5, 4.5, 10, 11.5, c, 1.5)
	Seg(p, 10, 11.5, 13.5, 11.5, c, 1.5)
	Seg(p, 1.8, 11.5, 5, 11.5, c, 1.5)
	Seg(p, 5, 11.5, 7, 8.8, c, 1.5)
	Seg(p, 9, 7.2, 10, 4.5, c, 1.5)
	Seg(p, 10, 4.5, 13.5, 4.5, c, 1.5)
	Seg(p, 11.5, 2.5, 13.8, 4.5, c, 1.3)
	Seg(p, 13.8, 4.5, 11.5, 6.5, c, 1.3)
	Seg(p, 11.5, 9.5, 13.8, 11.5, c, 1.3)
	Seg(p, 13.8, 11.5, 11.5, 13.5, c, 1.3)
end
function Draw.filter(p, c)
	Seg(p, 1.8, 2.8, 14.2, 2.8, c, 1.5)
	Seg(p, 14.2, 2.8, 9.5, 8.5, c, 1.5)
	Seg(p, 9.5, 8.5, 9.5, 13.5, c, 1.5)
	Seg(p, 9.5, 13.5, 6.5, 12, c, 1.5)
	Seg(p, 6.5, 12, 6.5, 8.5, c, 1.5)
	Seg(p, 6.5, 8.5, 1.8, 2.8, c, 1.5)
end
function Draw.unlock(p, c)
	Seg(p, 3, 7, 13, 7, c, 1.5)
	Seg(p, 13, 7, 13, 14.2, c, 1.5)
	Seg(p, 13, 14.2, 3, 14.2, c, 1.5)
	Seg(p, 3, 14.2, 3, 7, c, 1.5)
	Seg(p, 5, 5.5, 5.12, 4.65, c, 1.5)
	Seg(p, 5.12, 4.65, 5.48, 3.88, c, 1.5)
	Seg(p, 5.48, 3.88, 6.04, 3.23, c, 1.5)
	Seg(p, 6.04, 3.23, 6.75, 2.77, c, 1.5)
	Seg(p, 6.75, 2.77, 7.57, 2.53, c, 1.5)
	Seg(p, 7.57, 2.53, 8.43, 2.53, c, 1.5)
	Seg(p, 8.43, 2.53, 9.25, 2.77, c, 1.5)
	Seg(p, 9.25, 2.77, 9.96, 3.23, c, 1.5)
	Seg(p, 9.96, 3.23, 10.52, 3.88, c, 1.5)
	Seg(p, 10.52, 3.88, 10.88, 4.65, c, 1.5)
	Seg(p, 10.88, 4.65, 11, 5.5, c, 1.5)
	Seg(p, 5, 5.5, 5, 7, c, 1.5)
end
function Draw.battery(p, c)
	Seg(p, 1.5, 4.5, 13, 4.5, c, 1.5)
	Seg(p, 13, 4.5, 13, 11.5, c, 1.5)
	Seg(p, 13, 11.5, 1.5, 11.5, c, 1.5)
	Seg(p, 1.5, 11.5, 1.5, 4.5, c, 1.5)
	Seg(p, 13, 7, 14.8, 7, c, 1.3)
	Seg(p, 14.8, 7, 14.8, 9, c, 1.3)
	Seg(p, 14.8, 9, 13, 9, c, 1.3)
	Fill(p, 3.4, 6.4, 5.2, 3.2, c)
end
function Draw.signal(p, c)
	Fill(p, 2.2, 10.5, 2.2, 3.7, c)
	Fill(p, 5.8, 7.5, 2.2, 6.7, c)
	Fill(p, 9.4, 4.5, 2.2, 9.7, c)
	Fill(p, 13, 1.8, 2.2, 12.4, c)
end
function Draw.flask(p, c)
	Seg(p, 6.8, 1.8, 6.8, 6.5, c, 1.5)
	Seg(p, 6.8, 6.5, 2.5, 13.2, c, 1.5)
	Seg(p, 2.5, 13.2, 3.3, 14.3, c, 1.5)
	Seg(p, 3.3, 14.3, 12.7, 14.3, c, 1.5)
	Seg(p, 12.7, 14.3, 13.5, 13.2, c, 1.5)
	Seg(p, 13.5, 13.2, 9.2, 6.5, c, 1.5)
	Seg(p, 9.2, 6.5, 9.2, 1.8, c, 1.5)
	Seg(p, 5.8, 1.8, 10.2, 1.8, c, 1.3)
	Seg(p, 4.7, 10.5, 11.3, 10.5, c, 1.2)
end
function Draw.atom(p, c)
	Ring(p, 1, 5.5, 14, 5, c, 1.3)
	RingR(p, 1, 5.5, 14, 5, 60, c, 1.3)
	RingR(p, 1, 5.5, 14, 5, 120, c, 1.3)
	Fill(p, 6.8, 6.8, 2.4, 2.4, c, true)
end
function Draw.bomb(p, c)
	Ring(p, 2, 4.3, 10, 10, c, 1.5)
	Seg(p, 10.5, 5.5, 12.5, 3.5, c, 1.5)
	Seg(p, 13, 1.5, 14.5, 3, c, 1.4)
	Fill(p, 13, 1.4, 1.6, 1.6, c, true)
end
function Draw.radar(p, c)
	Ring(p, 1.7, 1.7, 12.6, 12.6, c, 1.5)
	Ring(p, 4.8, 4.8, 6.4, 6.4, c, 1.3)
	Seg(p, 8, 8, 12.5, 3.5, c, 1.4)
	Fill(p, 7.1, 7.1, 1.8, 1.8, c, true)
end
function Draw.ruler(p, c)
	Seg(p, 2, 10, 10, 2, c, 1.5)
	Seg(p, 10, 2, 14, 6, c, 1.5)
	Seg(p, 14, 6, 6, 14, c, 1.5)
	Seg(p, 6, 14, 2, 10, c, 1.5)
	Seg(p, 4, 8, 5.4, 9.4, c, 1.2)
	Seg(p, 6, 6, 7.4, 7.4, c, 1.2)
	Seg(p, 8, 4, 9.4, 5.4, c, 1.2)
end
function Draw.mountain(p, c)
	Seg(p, 1.5, 13.5, 6, 5, c, 1.5)
	Seg(p, 6, 5, 8.5, 9, c, 1.5)
	Seg(p, 8.5, 9, 10.5, 6, c, 1.5)
	Seg(p, 10.5, 6, 14.5, 13.5, c, 1.5)
	Seg(p, 14.5, 13.5, 1.5, 13.5, c, 1.5)
end
function Draw.wave(p, c)
	Seg(p, 1.5, 4.8, 2.58, 6.36, c, 1.5)
	Seg(p, 2.58, 6.36, 3.67, 7, c, 1.5)
	Seg(p, 3.67, 7, 4.75, 6.36, c, 1.5)
	Seg(p, 4.75, 6.36, 5.83, 4.8, c, 1.5)
	Seg(p, 5.83, 4.8, 6.92, 3.24, c, 1.5)
	Seg(p, 6.92, 3.24, 8, 2.6, c, 1.5)
	Seg(p, 8, 2.6, 9.08, 3.24, c, 1.5)
	Seg(p, 9.08, 3.24, 10.17, 4.8, c, 1.5)
	Seg(p, 10.17, 4.8, 11.25, 6.36, c, 1.5)
	Seg(p, 11.25, 6.36, 12.33, 7, c, 1.5)
	Seg(p, 12.33, 7, 13.42, 6.36, c, 1.5)
	Seg(p, 13.42, 6.36, 14.5, 4.8, c, 1.5)
	Seg(p, 1.5, 10.2, 2.58, 11.76, c, 1.5)
	Seg(p, 2.58, 11.76, 3.67, 12.4, c, 1.5)
	Seg(p, 3.67, 12.4, 4.75, 11.76, c, 1.5)
	Seg(p, 4.75, 11.76, 5.83, 10.2, c, 1.5)
	Seg(p, 5.83, 10.2, 6.92, 8.64, c, 1.5)
	Seg(p, 6.92, 8.64, 8, 8, c, 1.5)
	Seg(p, 8, 8, 9.08, 8.64, c, 1.5)
	Seg(p, 9.08, 8.64, 10.17, 10.2, c, 1.5)
	Seg(p, 10.17, 10.2, 11.25, 11.76, c, 1.5)
	Seg(p, 11.25, 11.76, 12.33, 12.4, c, 1.5)
	Seg(p, 12.33, 12.4, 13.42, 11.76, c, 1.5)
	Seg(p, 13.42, 11.76, 14.5, 10.2, c, 1.5)
end
function Draw.snowflake(p, c)
	Seg(p, 8, 14.6, 8, 1.4, c, 1.4)
	Seg(p, 2.28, 11.3, 13.72, 4.7, c, 1.4)
	Seg(p, 2.28, 4.7, 13.72, 11.3, c, 1.4)
	Seg(p, 8, 12.4, 6.44, 13.3, c, 1.2)
	Seg(p, 8, 12.4, 9.56, 13.3, c, 1.2)
	Seg(p, 4.19, 10.2, 2.63, 9.3, c, 1.2)
	Seg(p, 4.19, 10.2, 4.19, 12, c, 1.2)
	Seg(p, 4.19, 5.8, 4.19, 4, c, 1.2)
	Seg(p, 4.19, 5.8, 2.63, 6.7, c, 1.2)
	Seg(p, 8, 3.6, 9.56, 2.7, c, 1.2)
	Seg(p, 8, 3.6, 6.44, 2.7, c, 1.2)
	Seg(p, 11.81, 5.8, 13.37, 6.7, c, 1.2)
	Seg(p, 11.81, 5.8, 11.81, 4, c, 1.2)
	Seg(p, 11.81, 10.2, 11.81, 12, c, 1.2)
	Seg(p, 11.81, 10.2, 13.37, 9.3, c, 1.2)
end
function Draw.circle(p, c)
	Ring(p, 2, 2, 12, 12, c, 1.5)
end
function Draw.square(p, c)
	Seg(p, 2.5, 2.5, 13.5, 2.5, c, 1.5)
	Seg(p, 13.5, 2.5, 13.5, 13.5, c, 1.5)
	Seg(p, 13.5, 13.5, 2.5, 13.5, c, 1.5)
	Seg(p, 2.5, 13.5, 2.5, 2.5, c, 1.5)
end
function Draw.triangle(p, c)
	Seg(p, 8, 2, 14.5, 13.5, c, 1.5)
	Seg(p, 14.5, 13.5, 1.5, 13.5, c, 1.5)
	Seg(p, 1.5, 13.5, 8, 2, c, 1.5)
end
function Draw.hexagon(p, c)
	Seg(p, 8, 1.5, 13.6, 4.8, c, 1.5)
	Seg(p, 13.6, 4.8, 13.6, 11.2, c, 1.5)
	Seg(p, 13.6, 11.2, 8, 14.5, c, 1.5)
	Seg(p, 8, 14.5, 2.4, 11.2, c, 1.5)
	Seg(p, 2.4, 11.2, 2.4, 4.8, c, 1.5)
	Seg(p, 2.4, 4.8, 8, 1.5, c, 1.5)
end
function Draw.bulb(p, c)
	Ring(p, 3.5, 1.5, 9, 9, c, 1.5)
	Seg(p, 6, 10.2, 6, 12.3, c, 1.5)
	Seg(p, 6, 12.3, 10, 12.3, c, 1.5)
	Seg(p, 10, 12.3, 10, 10.2, c, 1.5)
	Seg(p, 6.6, 14.2, 9.4, 14.2, c, 1.3)
end
function Draw.megaphone(p, c)
	Seg(p, 2, 6, 5.5, 6, c, 1.5)
	Seg(p, 5.5, 6, 12, 2.5, c, 1.5)
	Seg(p, 12, 2.5, 12, 12.5, c, 1.5)
	Seg(p, 12, 12.5, 5.5, 10, c, 1.5)
	Seg(p, 5.5, 10, 2, 10, c, 1.5)
	Seg(p, 2, 10, 2, 6, c, 1.5)
	Seg(p, 4.2, 10, 5, 13.8, c, 1.4)
	Seg(p, 5, 13.8, 7, 13.8, c, 1.4)
	Seg(p, 7, 13.8, 6.4, 10.3, c, 1.4)
	Seg(p, 14.3, 5.5, 14.3, 9.5, c, 1.4)
end
function Draw.hourglass(p, c)
	Seg(p, 3.5, 2, 12.5, 2, c, 1.5)
	Seg(p, 12.5, 2, 12.5, 4, c, 1.5)
	Seg(p, 12.5, 4, 8, 8, c, 1.5)
	Seg(p, 8, 8, 12.5, 12, c, 1.5)
	Seg(p, 12.5, 12, 12.5, 14, c, 1.5)
	Seg(p, 12.5, 14, 3.5, 14, c, 1.5)
	Seg(p, 3.5, 14, 3.5, 12, c, 1.5)
	Seg(p, 3.5, 12, 8, 8, c, 1.5)
	Seg(p, 8, 8, 3.5, 4, c, 1.5)
	Seg(p, 3.5, 4, 3.5, 2, c, 1.5)
end
function Draw.calculator(p, c)
	Seg(p, 3, 1.8, 13, 1.8, c, 1.5)
	Seg(p, 13, 1.8, 13, 14.2, c, 1.5)
	Seg(p, 13, 14.2, 3, 14.2, c, 1.5)
	Seg(p, 3, 14.2, 3, 1.8, c, 1.5)
	Seg(p, 5, 3.6, 11, 3.6, c, 1.3)
	Seg(p, 11, 3.6, 11, 6.2, c, 1.3)
	Seg(p, 11, 6.2, 5, 6.2, c, 1.3)
	Seg(p, 5, 6.2, 5, 3.6, c, 1.3)
	Fill(p, 5.2, 8.5, 1.4, 1.4, c, true)
	Fill(p, 7.3, 8.5, 1.4, 1.4, c, true)
	Fill(p, 9.4, 8.5, 1.4, 1.4, c, true)
	Fill(p, 5.2, 10.9, 1.4, 1.4, c, true)
	Fill(p, 7.3, 10.9, 1.4, 1.4, c, true)
	Fill(p, 9.4, 10.9, 1.4, 1.4, c, true)
end
function Draw.creditcard(p, c)
	Seg(p, 1.5, 3.5, 14.5, 3.5, c, 1.5)
	Seg(p, 14.5, 3.5, 14.5, 12.5, c, 1.5)
	Seg(p, 14.5, 12.5, 1.5, 12.5, c, 1.5)
	Seg(p, 1.5, 12.5, 1.5, 3.5, c, 1.5)
	Seg(p, 1.5, 6.8, 14.5, 6.8, c, 1.5)
	Seg(p, 3.5, 10, 7, 10, c, 1.5)
end
function Draw.receipt(p, c)
	Seg(p, 3.5, 1.8, 12.5, 1.8, c, 1.5)
	Seg(p, 12.5, 1.8, 12.5, 14.2, c, 1.5)
	Seg(p, 12.5, 14.2, 10.3, 12.8, c, 1.5)
	Seg(p, 10.3, 12.8, 8, 14.2, c, 1.5)
	Seg(p, 8, 14.2, 5.7, 12.8, c, 1.5)
	Seg(p, 5.7, 12.8, 3.5, 14.2, c, 1.5)
	Seg(p, 3.5, 14.2, 3.5, 1.8, c, 1.5)
	Seg(p, 5.8, 5, 10.2, 5, c, 1.3)
	Seg(p, 5.8, 8, 10.2, 8, c, 1.3)
end
function Draw.shirt(p, c)
	Seg(p, 5.5, 2, 6.8, 3.5, c, 1.5)
	Seg(p, 6.8, 3.5, 9.2, 3.5, c, 1.5)
	Seg(p, 9.2, 3.5, 10.5, 2, c, 1.5)
	Seg(p, 10.5, 2, 14.5, 4.8, c, 1.5)
	Seg(p, 14.5, 4.8, 12.5, 7.5, c, 1.5)
	Seg(p, 12.5, 7.5, 11, 6.5, c, 1.5)
	Seg(p, 11, 6.5, 11, 14, c, 1.5)
	Seg(p, 11, 14, 5, 14, c, 1.5)
	Seg(p, 5, 14, 5, 6.5, c, 1.5)
	Seg(p, 5, 6.5, 3.5, 7.5, c, 1.5)
	Seg(p, 3.5, 7.5, 1.5, 4.8, c, 1.5)
	Seg(p, 1.5, 4.8, 5.5, 2, c, 1.5)
end
function Draw.glasses(p, c)
	Ring(p, 1.5, 6, 6, 6, c, 1.5)
	Ring(p, 8.5, 6, 6, 6, c, 1.5)
	Seg(p, 7.5, 8.4, 8.5, 8.4, c, 1.5)
	Seg(p, 1.5, 9, 2.2, 5, c, 1.3)
	Seg(p, 14.5, 9, 13.8, 5, c, 1.3)
end
function Draw.umbrella(p, c)
	Seg(p, 1.5, 8, 1.76, 6.17, c, 1.5)
	Seg(p, 1.76, 6.17, 2.53, 4.49, c, 1.5)
	Seg(p, 2.53, 4.49, 3.74, 3.09, c, 1.5)
	Seg(p, 3.74, 3.09, 5.3, 2.09, c, 1.5)
	Seg(p, 5.3, 2.09, 7.07, 1.57, c, 1.5)
	Seg(p, 7.07, 1.57, 8.93, 1.57, c, 1.5)
	Seg(p, 8.93, 1.57, 10.7, 2.09, c, 1.5)
	Seg(p, 10.7, 2.09, 12.26, 3.09, c, 1.5)
	Seg(p, 12.26, 3.09, 13.47, 4.49, c, 1.5)
	Seg(p, 13.47, 4.49, 14.24, 6.17, c, 1.5)
	Seg(p, 14.24, 6.17, 14.5, 8, c, 1.5)
	Seg(p, 1.5, 8, 14.5, 8, c, 1.5)
	Seg(p, 8, 8, 8, 13, c, 1.5)
	Seg(p, 8, 13, 7.93, 13.51, c, 1.5)
	Seg(p, 7.93, 13.51, 7.71, 13.97, c, 1.5)
	Seg(p, 7.71, 13.97, 7.38, 14.36, c, 1.5)
	Seg(p, 7.38, 14.36, 6.95, 14.64, c, 1.5)
	Seg(p, 6.95, 14.64, 6.46, 14.78, c, 1.5)
	Seg(p, 6.46, 14.78, 5.94, 14.78, c, 1.5)
	Seg(p, 5.94, 14.78, 5.45, 14.64, c, 1.5)
	Seg(p, 5.45, 14.64, 5.02, 14.36, c, 1.5)
	Seg(p, 5.02, 14.36, 4.69, 13.97, c, 1.5)
	Seg(p, 4.69, 13.97, 4.47, 13.51, c, 1.5)
	Seg(p, 4.47, 13.51, 4.4, 13, c, 1.5)
end
function Draw.spider(p, c)
	Ring(p, 5.4, 6.4, 5.2, 5.2, c, 1.5)
	Fill(p, 6.4, 4, 3.2, 3.2, c, true)
	Seg(p, 5.6, 7, 3, 3.6, c, 1.3)
	Seg(p, 3, 3.6, 1.6, 4, c, 1.3)
	Seg(p, 10.4, 7, 13, 3.6, c, 1.3)
	Seg(p, 13, 3.6, 14.4, 4, c, 1.3)
	Seg(p, 5.4, 8.3, 2, 7.4, c, 1.3)
	Seg(p, 2, 7.4, 1.2, 8.8, c, 1.3)
	Seg(p, 10.6, 8.3, 14, 7.4, c, 1.3)
	Seg(p, 14, 7.4, 14.8, 8.8, c, 1.3)
	Seg(p, 5.4, 9.7, 2, 10.8, c, 1.3)
	Seg(p, 2, 10.8, 1.6, 13.4, c, 1.3)
	Seg(p, 10.6, 9.7, 14, 10.8, c, 1.3)
	Seg(p, 14, 10.8, 14.4, 13.4, c, 1.3)
	Seg(p, 6.2, 11, 4.2, 13.4, c, 1.3)
	Seg(p, 4.2, 13.4, 3.8, 15, c, 1.3)
	Seg(p, 9.8, 11, 11.8, 13.4, c, 1.3)
	Seg(p, 11.8, 13.4, 12.2, 15, c, 1.3)
end
function Draw.dumbbell(p, c)
	Seg(p, 4.5, 8, 11.5, 8, c, 1.8)
	Fill(p, 3, 4, 2, 8, c)
	Fill(p, 11, 4, 2, 8, c)
	Fill(p, 1.3, 6, 1.5, 4, c)
	Fill(p, 13.2, 6, 1.5, 4, c)
end
function Draw.castle(p, c)
	Seg(p, 2, 14, 2, 3.5, c, 1.5)
	Seg(p, 2, 3.5, 4.5, 3.5, c, 1.5)
	Seg(p, 4.5, 3.5, 4.5, 5.5, c, 1.5)
	Seg(p, 4.5, 5.5, 6.7, 5.5, c, 1.5)
	Seg(p, 6.7, 5.5, 6.7, 3.5, c, 1.5)
	Seg(p, 6.7, 3.5, 9.3, 3.5, c, 1.5)
	Seg(p, 9.3, 3.5, 9.3, 5.5, c, 1.5)
	Seg(p, 9.3, 5.5, 11.5, 5.5, c, 1.5)
	Seg(p, 11.5, 5.5, 11.5, 3.5, c, 1.5)
	Seg(p, 11.5, 3.5, 14, 3.5, c, 1.5)
	Seg(p, 14, 3.5, 14, 14, c, 1.5)
	Seg(p, 2, 14, 14, 14, c, 1.5)
	Seg(p, 6.5, 14, 6.5, 10.5, c, 1.3)
	Seg(p, 6.5, 10.5, 9.5, 10.5, c, 1.3)
	Seg(p, 9.5, 10.5, 9.5, 14, c, 1.3)
end
function Draw.tent(p, c)
	Seg(p, 1.5, 14, 8, 2.5, c, 1.5)
	Seg(p, 8, 2.5, 14.5, 14, c, 1.5)
	Seg(p, 8, 2.5, 8, 14, c, 1.3)
	Seg(p, 1.5, 14, 14.5, 14, c, 1.3)
end
function Draw.checkcircle(p, c)
	Ring(p, 1.7, 1.7, 12.6, 12.6, c, 1.5)
	Seg(p, 5, 8.3, 7.2, 10.5, c, 1.7)
	Seg(p, 7.2, 10.5, 11, 5.8, c, 1.7)
end
function Draw.xcircle(p, c)
	Ring(p, 1.7, 1.7, 12.6, 12.6, c, 1.5)
	Seg(p, 5.8, 5.8, 10.2, 10.2, c, 1.6)
	Seg(p, 10.2, 5.8, 5.8, 10.2, c, 1.6)
end
function Draw.alert(p, c)
	Seg(p, 8, 2, 14.5, 13.5, c, 1.5)
	Seg(p, 14.5, 13.5, 1.5, 13.5, c, 1.5)
	Seg(p, 1.5, 13.5, 8, 2, c, 1.5)
	Seg(p, 8, 6, 8, 9.6, c, 1.6)
	Fill(p, 7.2, 10.7, 1.6, 1.6, c, true)
end
function Draw.share(p, c)
	Fill(p, 2.2, 6.2, 3.6, 3.6, c, true)
	Fill(p, 10.2, 2.2, 3.6, 3.6, c, true)
	Fill(p, 10.2, 10.2, 3.6, 3.6, c, true)
	Seg(p, 5.6, 7.2, 10.4, 4.8, c, 1.3)
	Seg(p, 5.6, 8.8, 10.4, 11.2, c, 1.3)
end
function Draw.save(p, c)
	Seg(p, 2, 2, 14, 2, c, 1.5)
	Seg(p, 14, 2, 14, 14, c, 1.5)
	Seg(p, 14, 14, 2, 14, c, 1.5)
	Seg(p, 2, 14, 2, 2, c, 1.5)
	Seg(p, 5, 2, 5, 6, c, 1.3)
	Seg(p, 5, 6, 11, 6, c, 1.3)
	Seg(p, 11, 6, 11, 2, c, 1.3)
	Seg(p, 5, 9.5, 11, 9.5, c, 1.3)
	Seg(p, 11, 9.5, 11, 14, c, 1.3)
	Seg(p, 11, 14, 5, 14, c, 1.3)
	Seg(p, 5, 14, 5, 9.5, c, 1.3)
end
function Draw.cpu(p, c)
	Seg(p, 4, 4, 12, 4, c, 1.5)
	Seg(p, 12, 4, 12, 12, c, 1.5)
	Seg(p, 12, 12, 4, 12, c, 1.5)
	Seg(p, 4, 12, 4, 4, c, 1.5)
	Seg(p, 6.5, 6.5, 9.5, 6.5, c, 1.2)
	Seg(p, 9.5, 6.5, 9.5, 9.5, c, 1.2)
	Seg(p, 9.5, 9.5, 6.5, 9.5, c, 1.2)
	Seg(p, 6.5, 9.5, 6.5, 6.5, c, 1.2)
	Seg(p, 6.5, 1.8, 6.5, 4, c, 1.3)
	Seg(p, 9.5, 1.8, 9.5, 4, c, 1.3)
	Seg(p, 6.5, 12, 6.5, 14.2, c, 1.3)
	Seg(p, 9.5, 12, 9.5, 14.2, c, 1.3)
	Seg(p, 1.8, 6.5, 4, 6.5, c, 1.3)
	Seg(p, 1.8, 9.5, 4, 9.5, c, 1.3)
	Seg(p, 12, 6.5, 14.2, 6.5, c, 1.3)
	Seg(p, 12, 9.5, 14.2, 9.5, c, 1.3)
end
function Draw.terminal(p, c)
	Seg(p, 1.5, 2.5, 14.5, 2.5, c, 1.5)
	Seg(p, 14.5, 2.5, 14.5, 13.5, c, 1.5)
	Seg(p, 14.5, 13.5, 1.5, 13.5, c, 1.5)
	Seg(p, 1.5, 13.5, 1.5, 2.5, c, 1.5)
	Seg(p, 4.5, 6, 7, 8.2, c, 1.4)
	Seg(p, 7, 8.2, 4.5, 10.4, c, 1.4)
	Seg(p, 8.5, 10.8, 11.5, 10.8, c, 1.4)
end
function Draw.wand(p, c)
	Seg(p, 3, 13.2, 10, 6.2, c, 2)
	Seg(p, 12.2, 1.8, 12.2, 6.2, c, 1.3)
	Seg(p, 10, 4, 14.4, 4, c, 1.3)
	Fill(p, 3.5, 3.5, 1.6, 1.6, c, true)
end
function Draw.timer(p, c)
	Ring(p, 2.7, 3.7, 10.6, 10.6, c, 1.5)
	Seg(p, 8, 9, 10.5, 6.5, c, 1.5)
	Seg(p, 6.3, 1.8, 9.7, 1.8, c, 1.5)
	Seg(p, 8, 1.8, 8, 3.7, c, 1.5)
end
function Draw.gauge(p, c)
	Seg(p, 2, 10.5, 2.24, 8.81, c, 1.5)
	Seg(p, 2.24, 8.81, 2.95, 7.26, c, 1.5)
	Seg(p, 2.95, 7.26, 4.07, 5.97, c, 1.5)
	Seg(p, 4.07, 5.97, 5.51, 5.04, c, 1.5)
	Seg(p, 5.51, 5.04, 7.15, 4.56, c, 1.5)
	Seg(p, 7.15, 4.56, 8.85, 4.56, c, 1.5)
	Seg(p, 8.85, 4.56, 10.49, 5.04, c, 1.5)
	Seg(p, 10.49, 5.04, 11.93, 5.97, c, 1.5)
	Seg(p, 11.93, 5.97, 13.05, 7.26, c, 1.5)
	Seg(p, 13.05, 7.26, 13.76, 8.81, c, 1.5)
	Seg(p, 13.76, 8.81, 14, 10.5, c, 1.5)
	Seg(p, 2, 10.5, 14, 10.5, c, 1.5)
	Seg(p, 8, 10.5, 11.2, 6.5, c, 1.6)
	Fill(p, 7, 9.5, 2, 2, c, true)
end
function Draw.mouse(p, c)
	Ring(p, 4, 1.8, 8, 12.4, c, 1.5)
	Seg(p, 8, 1.8, 8, 6.2, c, 1.3)
end
function Draw.keyboard(p, c)
	Seg(p, 1.5, 4, 14.5, 4, c, 1.5)
	Seg(p, 14.5, 4, 14.5, 12, c, 1.5)
	Seg(p, 14.5, 12, 1.5, 12, c, 1.5)
	Seg(p, 1.5, 12, 1.5, 4, c, 1.5)
	Fill(p, 3.6, 6.2, 1.2, 1.2, c, true)
	Fill(p, 5.8, 6.2, 1.2, 1.2, c, true)
	Fill(p, 8, 6.2, 1.2, 1.2, c, true)
	Fill(p, 10.2, 6.2, 1.2, 1.2, c, true)
	Fill(p, 12.4, 6.2, 1.2, 1.2, c, true)
	Fill(p, 3.6, 8.6, 1.2, 1.2, c, true)
	Fill(p, 5.8, 8.6, 1.2, 1.2, c, true)
	Fill(p, 8, 8.6, 1.2, 1.2, c, true)
	Fill(p, 10.2, 8.6, 1.2, 1.2, c, true)
	Fill(p, 12.4, 8.6, 1.2, 1.2, c, true)
	Seg(p, 5, 10.8, 11, 10.8, c, 1.2)
end
function Draw.bank(p, c)
	Seg(p, 1.8, 6, 8, 2, c, 1.5)
	Seg(p, 8, 2, 14.2, 6, c, 1.5)
	Seg(p, 14.2, 6, 1.8, 6, c, 1.5)
	Seg(p, 1.8, 14, 14.2, 14, c, 1.5)
	Seg(p, 4, 7.8, 4, 12.2, c, 1.4)
	Seg(p, 6.7, 7.8, 6.7, 12.2, c, 1.4)
	Seg(p, 9.3, 7.8, 9.3, 12.2, c, 1.4)
	Seg(p, 12, 7.8, 12, 12.2, c, 1.4)
end

-- pemilih icon otomatis: nama icon -> alias -> kata kunci (nama icon / nama tab) -> fallback ---
local IconSkip = { chevron = true, down = true, up = true, updown = true, right = true, x = true, minus = true, check = true }
local IconNames = {}
for k, v in pairs(Draw) do if type(v) == "function" and not IconSkip[k] then IconNames[k] = true end end
local IconAlias = {
	["trending-up"] = "trend", trending = "trend", ["message-circle"] = "message", messages = "message", chat = "message", ["messages-square"] = "message",
	cog = "gear", settings = "gear", ["settings-2"] = "gear", ["list-ordered"] = "list", ["list-checks"] = "list", ["user-round"] = "user", ["circle-user"] = "user",
	home = "house", ["map-pin"] = "pin", zap = "bolt", lightning = "bolt", cpu = "bot", robot = "bot", ["bar-chart"] = "chart", ["bar-chart-2"] = "chart",
	["chart-bar"] = "chart", ["line-chart"] = "chart", ["chart-line"] = "chart", swords = "sword", crosshair = "target", ["shopping-cart"] = "cart",
	["shopping-bag"] = "bag", package = "bag", backpack = "bag", sparkles = "sparkle", gem = "diamond", droplet = "drop", droplets = "drop",
	["alert-circle"] = "info", ["circle-help"] = "info", ["help-circle"] = "info", ["layout-grid"] = "grid", ["grid-2x2"] = "grid", ["sliders-horizontal"] = "sliders",
	["file-text"] = "file", terminal = "code", ["code-2"] = "code", ["link-2"] = "link", fire = "flame", ["rotate-cw"] = "refresh", ["refresh-cw"] = "refresh",
	["trash-2"] = "trash", edit = "pencil", pen = "pencil", ["hand-grab"] = "hand", grab = "hand", ["hand-coins"] = "coins", ["badge-dollar-sign"] = "coins",
	["dollar-sign"] = "coins", banknote = "coins", ["circle-dollar-sign"] = "coins", ["scan-search"] = "search", ["user-plus"] = "users", ["users-round"] = "users",
	mouse = "pin", ["eye-off"] = "eye", ["shield-check"] = "shield", ["lock-keyhole"] = "lock", ["key-round"] = "key", ["gamepad-2"] = "grid", gamepad = "grid",
	puzzle = "grid", blocks = "grid", boxes = "grid", ["more-horizontal"] = "grid", ["layout-dashboard"] = "grid", lightbulb = "sparkle", wand = "sparkle",
	["wand-2"] = "sparkle", flask = "sparkle", crown = "crown", award = "trophy", medal = "trophy", ["gift"] = "gift", ["package-open"] = "gift",
}
for _, e in ipairs({
	{ "arrowup", { "arrow-up", "move-up", "arrow-big-up", "arrow-up-circle" } },
	{ "arrowdown", { "arrow-down", "move-down", "arrow-big-down", "arrow-down-circle" } },
	{ "arrowleft", { "arrow-left", "move-left", "arrow-big-left" } },
	{ "arrowright", { "arrow-right", "move-right", "arrow-big-right" } },
	{ "plus", { "plus-circle", "circle-plus", "square-plus", "badge-plus" } },
	{ "power", { "power-off" } },
	{ "volume", { "volume-1", "volume-2", "volume-x" } },
	{ "mic", { "mic-2", "mic-off", "mic-vocal" } },
	{ "headphones", { "headset", "audio-lines" } },
	{ "image", { "images", "image-plus", "gallery-horizontal", "picture" } },
	{ "video", { "film", "clapperboard", "youtube", "tv-minimal-play" } },
	{ "monitor", { "tv", "display", "laptop", "screen", "monitor-smartphone", "monitor-play", "computer", "laptop-minimal" } },
	{ "phone", { "smartphone", "tablet", "smartphone-nfc", "tablet-smartphone" } },
	{ "cloud", { "cloud-download", "cloud-upload", "cloud-sun", "cloud-cog" } },
	{ "database", { "hard-drive", "database-zap", "hard-drive-download" } },
	{ "server", { "server-cog", "server-crash", "hard-drive-upload" } },
	{ "layers", { "layers-2", "layers-3", "stack", "blocks-stack" } },
	{ "box", { "package-2", "cuboid", "cube", "container", "archive", "chest", "package-check", "package-search" } },
	{ "calendar", { "calendar-days", "calendar-check", "calendar-clock", "calendar-range" } },
	{ "bookmark", { "bookmark-plus", "bookmark-check" } },
	{ "book", { "book-open", "book-marked", "library-big", "notebook", "scroll", "scroll-text", "book-text" } },
	{ "compass", { "compass", "telescope" } },
	{ "anchor", { "ship-wheel" } },
	{ "skull", { "skull", "biohazard", "radiation" } },
	{ "ghost", { "ghost" } },
	{ "axe", { "axe" } },
	{ "pickaxe", { "pickaxe", "shovel" } },
	{ "hammer", { "gavel", "hammer" } },
	{ "wrench", { "tool", "toolbox", "wrench", "screwdriver" } },
	{ "magnet", { "magnet" } },
	{ "scissors", { "scissors", "cut" } },
	{ "brush", { "paintbrush", "paintbrush-vertical", "paint-bucket", "paint-roller", "pen-tool", "brush" } },
	{ "palette", { "palette", "swatch-book" } },
	{ "leaf", { "sprout", "clover", "trees", "leaf", "vegan" } },
	{ "tree", { "tree-pine", "tree-deciduous", "tree-palm" } },
	{ "flower", { "flower-2", "flower" } },
	{ "fish", { "fish-symbol", "fish" } },
	{ "cake", { "cake-slice", "cookie", "candy", "ice-cream-cone", "cake", "popcorn" } },
	{ "coffee", { "cup-soda", "wine", "beer", "milk", "coffee" } },
	{ "pizza", { "utensils", "utensils-crossed", "sandwich", "drumstick", "beef", "carrot", "pizza", "soup" } },
	{ "apple", { "cherry", "citrus", "banana", "grape", "apple" } },
	{ "car", { "truck", "bus", "bike", "car", "tractor" } },
	{ "plane", { "plane-takeoff", "plane-landing", "plane" } },
	{ "ship", { "sailboat", "ship" } },
	{ "dice", { "dice-1", "dice-2", "dice-3", "dice-4", "dice-5", "dice-6", "dices" } },
	{ "gamepad", { "gamepad-2", "gamepad", "joystick" } },
	{ "hash", { "hash" } },
	{ "percent", { "percent", "badge-percent" } },
	{ "ticket", { "ticket-check", "ticket-percent", "ticket-plus", "ticket" } },
	{ "medal", { "medal", "badge", "badge-check" } },
	{ "thumbsup", { "thumbs-up", "thumbs-down" } },
	{ "smile", { "laugh", "meh", "frown", "smile-plus", "angry", "annoyed", "smile" } },
	{ "navigation", { "navigation-2", "locate", "locate-fixed", "send", "compass-navigation" } },
	{ "cursor", { "mouse-pointer", "mouse-pointer-2", "mouse-pointer-click", "pointer" } },
	{ "move", { "move-3d", "move-diagonal", "move" } },
	{ "maximize", { "maximize-2", "fullscreen", "expand", "scaling", "zoom-in", "zoom-out" } },
	{ "shuffle", { "repeat", "repeat-2", "arrow-left-right", "arrow-right-left", "arrow-up-down", "shuffle" } },
	{ "filter", { "funnel", "list-filter", "filter" } },
	{ "unlock", { "lock-open", "unlock-keyhole", "unlock" } },
	{ "battery", { "battery-full", "battery-charging", "battery-low", "battery-medium" } },
	{ "signal", { "signal-high", "signal-medium", "signal-low" } },
	{ "flask", { "flask-conical", "flask-round", "test-tube", "test-tubes", "beaker", "microscope" } },
	{ "atom", { "orbit", "dna", "atom" } },
	{ "bomb", { "bomb" } },
	{ "radar", { "radar", "scan-line" } },
	{ "ruler", { "ruler-dimension-line", "tape-measure", "ruler" } },
	{ "mountain", { "mountain-snow", "mountain" } },
	{ "wave", { "waves", "wave-sine" } },
	{ "snowflake", { "cloud-snow", "snowflake" } },
	{ "circle", { "dot", "disc", "circle" } },
	{ "square", { "square" } },
	{ "triangle", { "triangle" } },
	{ "hexagon", { "octagon", "pentagon", "hexagon" } },
	{ "bulb", { "lightbulb", "lamp", "lamp-desk", "lightbulb-off" } },
	{ "megaphone", { "speaker", "radio", "megaphone" } },
	{ "hourglass", { "loader", "loader-circle", "hourglass" } },
	{ "calculator", { "calculator" } },
	{ "creditcard", { "credit-card" } },
	{ "receipt", { "receipt-text", "receipt" } },
	{ "shirt", { "shirt" } },
	{ "glasses", { "glasses" } },
	{ "umbrella", { "umbrella" } },
	{ "spider", { "spider" } },
	{ "dumbbell", { "biceps-flexed", "muscle", "dumbbell" } },
	{ "castle", { "fortress", "castle" } },
	{ "bank", { "landmark", "building", "building-2", "warehouse", "bank" } },
	{ "tent", { "tent-tree", "campfire", "tent" } },
	{ "checkcircle", { "circle-check", "check-circle", "circle-check-big", "badge-check-circle" } },
	{ "xcircle", { "circle-x", "x-circle", "circle-slash" } },
	{ "alert", { "triangle-alert", "alert-triangle", "octagon-alert", "siren" } },
	{ "share", { "share-2", "forward", "share" } },
	{ "save", { "floppy-disk", "save" } },
	{ "cpu", { "microchip", "memory-stick", "cpu" } },
	{ "terminal", { "terminal-square", "square-terminal", "terminal" } },
	{ "wand", { "wand", "wand-2", "wand-sparkles" } },
	{ "timer", { "timer-reset", "stopwatch", "alarm-clock", "timer" } },
	{ "gauge", { "gauge-circle", "gauge" } },
	{ "keyboard", { "keyboard", "keyboard-music" } },
	{ "mouse", { "mouse" } },
	{ "pulse", { "heart-pulse", "activity" } },
	{ "map", { "map", "map-pinned" } },
	{ "inbox", { "inbox" } },
	{ "upload", { "upload" } },
	{ "drop", { "droplet", "droplets", "drop" } },
}) do
	for _, a in ipairs(e[2]) do IconAlias[a] = e[1] end
end
local IconRules = {
	{ "hand", { "steal", "grab", "snatch", "rob", "take", "pickpocket" } },
	{ "gift", { "drop", "gift", "trade", "reward", "claim", "give", "present" } },
	{ "users", { "friend", "friends", "social", "party", "team", "player", "players", "people", "squad", "group" } },
	{ "user", { "account", "profile", "avatar", "user" } },
	{ "chart", { "stat", "stats", "analytic", "analytics", "chart", "graph", "data", "rank", "level", "leaderboard" } },
	{ "bot", { "kaitun", "auto", "farm", "bot", "macro", "afk", "grind", "automation", "autofarm" } },
	{ "coins", { "economy", "money", "coin", "coins", "cash", "income", "gold", "currency", "earn", "profit", "sell" } },
	{ "wallet", { "wallet", "balance", "deposit", "payment" } },
	{ "bank", { "bank", "landmark", "vault" } },
	{ "cart", { "shop", "store", "buy", "market", "merchant" } },
	{ "house", { "base", "home", "house", "plot", "land", "lobby" } },
	{ "egg", { "egg", "eggs", "hatch", "incubator", "incubate", "mutation" } },
	{ "paw", { "pet", "pets", "animal", "animals", "creature", "mob", "monster", "enemy", "boss", "npc" } },
	{ "dumbbell", { "dumbbell", "gym", "muscle", "strength", "arm", "arms", "lift", "workout", "fitness", "train", "training", "strong" } },
	{ "spider", { "spider", "web", "arachnid", "tarantula", "crawl" } },
	{ "rocket", { "speed", "fly", "jump", "dash", "turbo", "rocket", "teleport", "boost" } },
	{ "move", { "move", "movement", "walk", "run", "sprint", "drag", "reposition" } },
	{ "search", { "search", "find", "checker", "finder", "scan", "lookup" } },
	{ "filter", { "filter", "sort", "whitelist", "blacklist", "ignore", "exclude", "condition" } },
	{ "gear", { "setting", "settings", "config", "pengaturan", "option", "options", "prefer", "preference", "custom" } },
	{ "palette", { "palette", "color", "colour", "theme", "appearance", "ui", "style", "interface" } },
	{ "brush", { "brush", "paint", "draw", "art", "cosmetic", "skin", "decor", "decorate" } },
	{ "sword", { "combat", "fight", "pvp", "aim", "kill", "attack", "battle", "weapon", "sword" } },
	{ "eye", { "esp", "visual", "visuals", "vision", "render", "wallhack" } },
	{ "camera", { "camera", "screenshot", "photo" } },
	{ "image", { "image", "picture", "gallery", "wallpaper", "texture" } },
	{ "video", { "video", "movie", "cinema", "stream", "media", "clip" } },
	{ "monitor", { "monitor", "screen", "display", "desktop", "fps", "graphics", "resolution", "pc" } },
	{ "cpu", { "cpu", "chip", "processor", "hardware", "ram", "memory", "engine", "core", "optimize", "optimization", "performance" } },
	{ "terminal", { "terminal", "console", "cmd", "command", "commands", "shell", "exec", "repl", "output" } },
	{ "map", { "map", "minimap", "atlas", "area", "areas" } },
	{ "pin", { "location", "world", "travel", "island", "zone", "place", "position", "tele" } },
	{ "compass", { "compass", "explore", "adventure", "navigate", "direction", "discover" } },
	{ "navigation", { "navigation", "gps", "route", "waypoint", "follow", "goto", "path", "pathfind" } },
	{ "message", { "discord", "chat", "message", "messages", "live", "community", "comment", "talk" } },
	{ "megaphone", { "megaphone", "announce", "broadcast", "promo", "promotion", "advert", "shout", "spam" } },
	{ "info", { "info", "about", "credit", "credits", "help", "faq", "changelog", "news" } },
	{ "book", { "book", "docs", "documentation", "wiki", "manual", "lore", "story", "codex", "tutorial", "guide" } },
	{ "shield", { "security", "protect", "anti", "safe", "defense", "guard", "kick" } },
	{ "key", { "key", "license", "auth", "login" } },
	{ "keyboard", { "keyboard", "hotkey", "keybind", "typing", "shortcut", "bind" } },
	{ "mouse", { "mouse", "input", "control", "controls" } },
	{ "cursor", { "cursor", "click", "autoclick", "clicker", "pointer", "tap", "select" } },
	{ "crown", { "premium", "vip", "donate", "support", "patreon" } },
	{ "code", { "script", "code", "dev", "executor", "lua", "api" } },
	{ "bug", { "debug", "bug", "log", "error" } },
	{ "link", { "webhook", "link", "url", "hook", "connect", "integration" } },
	{ "wifi", { "server", "hop", "region", "network", "ping", "lag" } },
	{ "server", { "host", "vps", "backend", "cluster" } },
	{ "signal", { "signal", "strength", "connection", "bars", "reception" } },
	{ "timer", { "timer", "stopwatch", "cooldown", "delay", "interval", "tick", "duration", "uptime", "session" } },
	{ "clock", { "time", "clock", "hour" } },
	{ "hourglass", { "hourglass", "wait", "loading", "countdown", "pending", "sand", "timeout", "expire" } },
	{ "calendar", { "calendar", "date", "daily", "weekly", "monthly", "season" } },
	{ "bag", { "inventory", "bag", "backpack", "item", "items", "storage" } },
	{ "box", { "box", "crate", "chest", "container", "cube", "block", "loot", "mystery", "unbox" } },
	{ "layers", { "layer", "layers", "stack", "queue", "overlay" } },
	{ "list", { "task", "tasks", "quest", "quests", "mission", "missions", "todo", "goal", "objective", "order" } },
	{ "trophy", { "event", "events", "trophy", "achievement", "achievements", "tournament", "winner" } },
	{ "medal", { "medal", "badge", "prize", "award", "honor", "title" } },
	{ "music", { "sound", "music", "audio", "song" } },
	{ "volume", { "volume", "speaker", "mute", "sfx" } },
	{ "mic", { "mic", "voice", "microphone", "record", "speak" } },
	{ "headphones", { "headphone", "headphones", "headset", "listen", "podcast" } },
	{ "target", { "target", "focus", "crosshair" } },
	{ "flame", { "fire", "hot", "burn", "flame" } },
	{ "moon", { "moon", "dark", "night", "sleep" } },
	{ "sun", { "light", "sun", "bright", "brightness", "daylight" } },
	{ "cloud", { "cloud", "weather", "online", "sky", "backup" } },
	{ "snowflake", { "snow", "ice", "winter", "frost", "freeze", "cold", "christmas", "blizzard" } },
	{ "tag", { "tag", "price", "label", "sale" } },
	{ "download", { "download", "update", "install", "version", "patch" } },
	{ "upload", { "upload", "push", "outgoing", "send" } },
	{ "refresh", { "refresh", "reload", "reset", "restart", "sync", "rejoin", "rebirth", "prestige" } },
	{ "shuffle", { "shuffle", "mix", "swap", "randomize", "cycle", "rotation" } },
	{ "heart", { "heart", "health", "heal", "life", "regen" } },
	{ "pulse", { "pulse", "heartbeat", "activity", "status", "vital" } },
	{ "star", { "star", "favorite", "favorites", "best", "featured" } },
	{ "sparkle", { "magic", "effect", "effects", "fx", "special", "skill", "skills", "ability", "abilities" } },
	{ "wand", { "wand", "wizard", "spell", "enchant", "mage", "witch", "conjure", "summon" } },
	{ "bolt", { "energy", "stamina", "zap", "bolt", "lightning" } },
	{ "diamond", { "diamond", "gem", "crystal", "rare", "legendary" } },
	{ "folder", { "folder", "category", "collection", "library", "pack" } },
	{ "mail", { "mail", "email", "contact" } },
	{ "inbox", { "inbox", "mailbox", "received", "incoming" } },
	{ "bell", { "notification", "notifications", "notify", "alert", "remind", "reminder" } },
	{ "lock", { "lock", "password", "private", "hidden", "stealth" } },
	{ "unlock", { "unlock", "unlocked", "free", "bypass", "crack" } },
	{ "sliders", { "adjust", "slider", "sliders", "tune", "tweak", "modifier" } },
	{ "flag", { "flag", "checkpoint", "finish" } },
	{ "pencil", { "edit", "write", "rename", "editor" } },
	{ "trash", { "delete", "clear", "remove", "clean", "trash", "wipe" } },
	{ "play", { "play", "start", "execute", "launch" } },
	{ "pause", { "pause", "stop" } },
	{ "file", { "file", "load", "backup", "export", "import" } },
	{ "save", { "save", "saves", "autosave", "savedata" } },
	{ "grid", { "misc", "other", "extra", "more", "various", "general" } },
	{ "arrowup", { "increase", "raise" } },
	{ "arrowdown", { "decrease", "lower" } },
	{ "plus", { "add", "create", "new" } },
	{ "power", { "power", "shutdown", "toggle", "master" } },
	{ "phone", { "phone", "mobile", "android", "ios", "sms", "call" } },
	{ "database", { "database", "db", "sql", "datastore" } },
	{ "bookmark", { "bookmark", "saved", "bookmarks" } },
	{ "anchor", { "anchor", "dock", "port", "harbor" } },
	{ "skull", { "skull", "death", "dead", "die", "poison", "toxic", "hardcore", "nightmare" } },
	{ "ghost", { "ghost", "spirit", "phantom", "halloween", "noclip", "invis", "invisible" } },
	{ "axe", { "axe", "chop", "lumber", "woodcut" } },
	{ "pickaxe", { "pickaxe", "mine", "mining", "ore", "dig", "quarry", "excavate" } },
	{ "hammer", { "hammer", "smith", "forge", "craft", "crafting", "anvil", "repair" } },
	{ "wrench", { "wrench", "tool", "utility", "utilities", "maintenance", "mechanic", "spanner" } },
	{ "magnet", { "magnet", "attract", "pull", "vacuum", "collect", "pickup" } },
	{ "scissors", { "cut", "scissor", "trim", "shear", "crop" } },
	{ "leaf", { "leaf", "nature", "plant", "forest", "garden", "grass", "herb", "eco", "jungle", "meadow", "desert" } },
	{ "tree", { "tree", "biome", "woods" } },
	{ "flower", { "flower", "bloom", "petal", "seed", "seeds", "grow" } },
	{ "fish", { "fish", "fishing", "ocean", "sea", "aquatic", "pond" } },
	{ "drop", { "water", "liquid", "rain", "oil", "juice" } },
	{ "cake", { "cake", "birthday", "dessert", "bake", "cookie", "candy", "sweet" } },
	{ "coffee", { "coffee", "tea", "cafe", "drink", "rest", "idle" } },
	{ "pizza", { "pizza", "food", "eat", "hunger", "meal", "burger", "feed", "cook", "kitchen" } },
	{ "apple", { "apple", "fruit", "orchard", "harvest", "crop", "berry" } },
	{ "car", { "car", "vehicle", "drive", "race", "racing", "truck", "garage", "taxi" } },
	{ "plane", { "plane", "flight", "airport", "aircraft", "jet", "airplane" } },
	{ "ship", { "ship", "boat", "sail", "pirate", "navy", "cruise" } },
	{ "dice", { "dice", "luck", "lucky", "gamble", "casino", "random", "roll", "spin", "gacha", "wheel", "slot" } },
	{ "gamepad", { "game", "games", "gaming", "controller", "arcade", "console", "minigame" } },
	{ "hash", { "hash", "number", "count", "counter", "uid" } },
	{ "percent", { "percent", "rate", "chance", "discount", "ratio", "multiplier", "buff" } },
	{ "dollar", { "dollar", "usd", "robux", "gamepass", "purchase", "cost" } },
	{ "ticket", { "ticket", "coupon", "voucher", "redeem", "invite", "entry" } },
	{ "thumbsup", { "like", "thumb", "vote", "approve", "rating", "review", "feedback" } },
	{ "smile", { "smile", "emoji", "emote", "face", "happy", "mood", "fun", "joke", "troll", "funny" } },
	{ "maximize", { "maximize", "fullscreen", "expand", "resize", "size", "zoom", "scale", "fov" } },
	{ "battery", { "battery", "charge", "fuel", "saver", "lowend", "potato" } },
	{ "flask", { "flask", "potion", "lab", "experiment", "chemistry", "research", "alchemy", "brew" } },
	{ "atom", { "atom", "science", "physics", "quantum", "nuclear", "reactor", "element", "particle" } },
	{ "bomb", { "bomb", "explode", "explosion", "tnt", "nuke", "blast", "grenade", "boom" } },
	{ "radar", { "radar", "detect", "detector", "sonar", "tracker", "locator", "proximity" } },
	{ "ruler", { "ruler", "measure", "distance", "range", "length", "height", "width" } },
	{ "mountain", { "mountain", "hill", "climb", "cliff", "summit", "peak", "terrain" } },
	{ "wave", { "wave", "tide", "surf", "swim", "flood", "tsunami", "ripple" } },
	{ "circle", { "circle", "ring", "orb" } },
	{ "square", { "square", "rect" } },
	{ "triangle", { "triangle" } },
	{ "hexagon", { "hexagon", "hex", "honey" } },
	{ "bulb", { "bulb", "idea", "tip", "tips", "hint", "suggestion", "lamp" } },
	{ "calculator", { "calculator", "calc", "math", "formula", "compute" } },
	{ "creditcard", { "card", "credit", "debit", "billing", "subscription", "checkout" } },
	{ "receipt", { "receipt", "invoice", "history", "transaction", "bill" } },
	{ "shirt", { "shirt", "outfit", "cloth", "clothes", "wear", "fashion", "costume", "accessory" } },
	{ "glasses", { "glasses", "nerd", "spectate", "spectator", "observer", "watch" } },
	{ "umbrella", { "umbrella", "shelter", "cover", "insurance" } },
	{ "castle", { "castle", "fort", "kingdom", "tower", "raid", "siege", "guild", "clan", "fortress", "dungeon" } },
	{ "tent", { "tent", "camp", "camping", "outdoor", "survival", "spawn" } },
	{ "checkcircle", { "complete", "completed", "done", "success", "verified", "verify", "check", "valid", "accept", "confirm", "approved", "ready" } },
	{ "xcircle", { "cancel", "fail", "failed", "invalid", "deny", "reject", "close", "disable", "disabled" } },
	{ "alert", { "warning", "caution", "attention", "risk", "risky", "unsafe" } },
	{ "share", { "share", "referral", "refer" } },
	{ "gauge", { "gauge", "meter", "speedometer", "limit", "threshold", "progress", "capacity" } },
	{ "trend", { "trend", "trending", "growth" } },
	{ "globe", { "globe", "language", "translate", "country", "international" } },
	{ "arrowleft", { "back", "previous" } },
	{ "arrowright", { "next" } },
}
local IconFallback = { "star", "sparkle", "diamond", "hexagon", "atom", "compass", "layers", "box", "bulb", "flag", "tag", "rocket", "target", "grid", "bolt", "folder", "triangle", "circle", "square", "mountain", "leaf", "flame", "gauge", "castle" }

local function splitWords(s)
	s = string.gsub(tostring(s), "(%l)(%u)", "%1 %2")
	local words = {}
	for w in string.gmatch(string.lower(s), "%a+") do words[#words + 1] = w end
	return words
end
-- skor: sama persis 4 > diawali kata kunci 3 > nama kependekan 2
-- seri -> kata paling depan di nama tab menang, lalu urutan IconRules
local function matchIconKeyword(s)
	local best, bestScore = nil, 0
	for _, w in ipairs(splitWords(s)) do
		for _, rule in ipairs(IconRules) do
			for _, kw in ipairs(rule[2]) do
				local sc = 0
				if w == kw then sc = 4
				elseif #kw >= 3 and string.sub(w, 1, #kw) == kw then sc = 3
				elseif #w >= 4 and string.sub(kw, 1, #w) == w then sc = 2 end
				if sc > bestScore then best, bestScore = rule[1], sc end
			end
		end
		if bestScore == 4 then return best end
	end
	return best
end
-- balikin nama icon bawaan (atau nil kalau gak ketemu)
function Library._nativeIcon(want, tname)
	if type(want) == "string" and want ~= "" then
		local k = string.lower(want)
		local nm = IconAlias[k] or k
		if IconNames[nm] then return nm end
		local kw = matchIconKeyword(k)
		if kw and IconNames[kw] then return kw end
	end
	if type(tname) == "string" and tname ~= "" then
		local kw = matchIconKeyword(tname)
		if kw and IconNames[kw] then return kw end
	end
end
-- tab yang gak dikenal tetap dapat icon: konsisten per nama & usahakan beda dari tab lain di window yang sama
function Library._fallbackIcon(tname, used)
	local sum = 0
	for i = 1, #(tname or "") do sum = sum + string.byte(tname, i) * i end
	local start = sum % #IconFallback
	for k = 0, #IconFallback - 1 do
		local nm = IconFallback[(start + k) % #IconFallback + 1]
		if IconNames[nm] and not (used and used[nm]) then return nm end
	end
	return IconFallback[start + 1]
end
Library.IconNames = IconNames
function Library:ListIcons()
	local t = {}
	for k in pairs(IconNames) do t[#t + 1] = k end
	table.sort(t)
	return t
end
-- daftarin icon sendiri: Library:RegisterIcon("name", function(p, color) ... end, { "kata", "kunci" }, { "alias" })
Library.IconKit = { Line = Line, Ring = Ring, Seg = Seg, Fill = Fill }
function Library:RegisterIcon(name, drawFn, keywords, aliases)
	if type(name) ~= "string" or type(drawFn) ~= "function" then return end
	Draw[name] = drawFn; IconNames[name] = true
	if keywords then table.insert(IconRules, 1, { name, keywords }) end
	for _, a in ipairs(aliases or {}) do IconAlias[string.lower(a)] = name end
end

local function DrawIcon(name, color)
	local f = New("Frame", { Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 1 })
	;(Draw[name] or Draw.star)(f, color)
	return f
end
local function Recolor(f, c)
	for _, d in ipairs(f:GetDescendants()) do
		if d:IsA("UIStroke") then Tween(d, { Color = c })
		elseif d:IsA("Frame") and d.BackgroundTransparency < 1 then Tween(d, { BackgroundColor3 = c }) end
	end
end
local function Dot(p, color)
	return New("Frame", { Size = UDim2.fromOffset(6, 6), BackgroundColor3 = color, BorderSizePixel = 0, Parent = p }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
end

-- icon sidebar: rbxassetid / nama lucide (opsional) -------------------------
local iconProvider, lucideTried
function Library:SetIconProvider(fn) iconProvider = fn end
local function ResolveIcon(name)
	if type(name) == "table" then return name end
	if type(name) ~= "string" or name == "" then return nil end
	if string.find(name, "^%d+$") then return { Image = "rbxassetid://" .. name } end
	if string.find(name, "rbxasset") or string.find(name, "^https?://") then return { Image = name } end
	if not iconProvider and Library.AutoLoadIcons and not lucideTried then
		lucideTried = true
		pcall(function()
			local lib = loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/Icons/main/Main.lua"))()
			pcall(function() lib.SetIconsType("lucide") end)
			iconProvider = function(n)
				local d = lib.Icon(n)
				if d then return { Image = d[1], RectOffset = d[2].ImageRectPosition, RectSize = d[2].ImageRectSize } end
			end
		end)
	end
	if iconProvider then
		local ok, r = pcall(iconProvider, name)
		if ok and type(r) == "table" then return r end
	end
end

-- notify --------------------------------------------------------------
local notifyHolder
function Library:Notify(o)
	o = o or {}
	if not notifyHolder or not notifyHolder.Parent then return end
	local card = New("Frame", { Size = UDim2.new(1, 0, 0, 56), BackgroundColor3 = Theme.Element, BackgroundTransparency = 1, Parent = notifyHolder }, { Corner(10), Stroke(), Pad(12, 9, 12, 8) })
	Label({ Text = o.Title or "Notice", FontFace = BOLD, Size = UDim2.new(1, 0, 0, 16), Parent = card })
	Label({ Text = o.Content or "", FontFace = REG, TextColor3 = Theme.SubText, TextSize = 12, Position = UDim2.fromOffset(0, 19), Size = UDim2.new(1, 0, 0, 16), Parent = card })
	Tween(card, { BackgroundTransparency = 0 }, 0.2)
	task.delay(o.Duration or 3, function()
		Tween(card, { BackgroundTransparency = 1 }, 0.2)
		task.wait(0.2)
		card:Destroy()
	end)
end

-- window --------------------------------------------------------------
-- logo default (gambar K, di-embed base64 -> writefile -> getcustomasset) ----
local LOGO_B64 = [=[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]=]
local B64CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64LUT = {}
for i = 1, #B64CHARS do B64LUT[string.byte(B64CHARS, i)] = i - 1 end
local function b64decode(s)
	local out, n, buf, bits = {}, 0, 0, 0
	for i = 1, #s do
		local v = B64LUT[string.byte(s, i)]
		if v then
			buf = buf * 64 + v; bits = bits + 6
			if bits >= 8 then
				bits = bits - 8
				local p = 2 ^ bits
				local byte = math.floor(buf / p)
				buf = buf % p
				n = n + 1; out[n] = string.char(byte)
			end
		end
	end
	return table.concat(out)
end
function Library._loadDefaultLogo()
	local gca = getcustomasset or getsynasset
	if not (writefile and gca) then return nil end
	local ok, res = pcall(function()
		writefile("MochiUI_logo.png", b64decode(LOGO_B64))
		return gca("MochiUI_logo.png")
	end)
	if ok and res and res ~= "" then return res end
	return nil -- fallback: huruf pertama Title
end

function Library:CreateWindow(opt)
	opt = opt or {}
	local Window = { Tabs = {}, Active = nil }
	local lp = Players.LocalPlayer

	local gui = New("ScreenGui", { Name = opt.Name or "MochiUI", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999 })
	pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
	gui.Parent = GetParent()
	Window.Gui = gui

	notifyHolder = New("Frame", { Size = UDim2.new(0, 260, 1, -20), Position = UDim2.new(1, -270, 0, 10), BackgroundTransparency = 1, Parent = gui }, {
		New("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	local size = opt.Size or UDim2.fromOffset(800, 520)
	local main = New("Frame", {
		Size = size, Position = UDim2.new(0.5, -size.X.Offset / 2, 0.5, -size.Y.Offset / 2),
		BackgroundColor3 = Theme.Background, BackgroundTransparency = opt.Transparency or Theme.WindowAlpha, ClipsDescendants = true, Parent = gui,
	}, { Corner(12), Stroke() })
	Window.Main = main
	if opt.Background then
		New("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = opt.Background, ImageTransparency = opt.BackgroundImageTransparency or 0.75, ScaleType = Enum.ScaleType.Crop, Parent = main }, { Corner(12) })
	end

	-- sidebar
	local sbAlpha = opt.SidebarTransparency or 0
	local sidebar = New("Frame", { Size = UDim2.new(0, 158, 1, 0), BackgroundColor3 = Theme.Sidebar, BackgroundTransparency = sbAlpha, BorderSizePixel = 0, Parent = main }, { Corner(12) })
	New("Frame", { Size = UDim2.new(0, 20, 1, 0), Position = UDim2.new(1, -20, 0, 0), BackgroundColor3 = Theme.Sidebar, BackgroundTransparency = sbAlpha, BorderSizePixel = 0, Parent = sidebar })
	New("Frame", { Size = UDim2.new(0, 1, 1, 0), Position = UDim2.new(1, -1, 0, 0), BackgroundColor3 = Theme.Stroke, BorderSizePixel = 0, Parent = sidebar })

	local head = New("Frame", { Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1, Parent = sidebar })
	local logoSrc = opt.Logo
	if logoSrc == nil then logoSrc = Library._loadDefaultLogo() end -- opt.Logo = false -> pakai huruf
	local logo = New(logoSrc and "ImageLabel" or "Frame", { Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(12, 14), BackgroundColor3 = Theme.Hover, Parent = head }, { Corner(8) })
	if logoSrc then logo.Image = logoSrc; logo.ScaleType = Enum.ScaleType.Fit else
		Label({ Text = string.upper(string.sub(opt.Title or "M", 1, 1)), FontFace = BOLD, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), Parent = logo })
	end
	Label({ Text = opt.Title or "MochiUI", FontFace = BOLD, TextSize = 13, Position = UDim2.fromOffset(48, 10), Size = UDim2.new(1, -56, 0, 18), Parent = head })
	Label({ Text = opt.Subtitle or "", FontFace = REG, TextColor3 = Theme.SubText, TextSize = 11, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(48, 28), Size = UDim2.new(1, -56, 0, 14), Parent = head })

	local nav = New("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 1, -116), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 0, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = sidebar,
	}, { New("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }), Pad(8, 0, 8, 0) })

	-- footer (headshot + nama + role + fps)
	local foot = New("Frame", { Size = UDim2.new(1, 0, 0, 56), Position = UDim2.new(0, 0, 1, -56), BackgroundTransparency = 1, Parent = sidebar })
	New("Frame", { Size = UDim2.new(1, -16, 0, 1), Position = UDim2.fromOffset(8, 0), BackgroundColor3 = Theme.Stroke, BorderSizePixel = 0, Parent = foot })
	local fav = New("ImageLabel", { Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(12, 14), BackgroundColor3 = Theme.Hover, Parent = foot }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	if lp then
		task.spawn(function()
			local ok, img = pcall(function() return Players:GetUserThumbnailAsync(lp.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48) end)
			if ok and img then fav.Image = img end
		end)
	end
	Label({ Text = opt.FooterName or (lp and lp.Name) or "Player", TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(48, 14), Size = UDim2.new(1, -56, 0, 15), Parent = foot })
	local fps = Label({ RichText = true, FontFace = REG, TextColor3 = Theme.SubText, TextSize = 11, Position = UDim2.fromOffset(48, 30), Size = UDim2.new(1, -56, 0, 14), Parent = foot })
	local function setFps(n)
		local role = opt.Footer or "Member"
		local col = (opt.RoleColor or Theme.Gold):ToHex()
		fps.Text = string.format('<font color="#%s"><b>%s</b></font>  ·  %d FPS', col, role, n)
	end
	setFps(60)
	do
		local frames, last = 0, os.clock()
		RunService.RenderStepped:Connect(function()
			frames = frames + 1
			if os.clock() - last >= 1 then setFps(frames); if Window._overlayUpdate then Window._overlayUpdate(frames) end; frames, last = 0, os.clock() end
		end)
	end

	-- content / topbar
	local content = New("Frame", { Position = UDim2.fromOffset(158, 0), Size = UDim2.new(1, -158, 1, 0), BackgroundTransparency = 1, Parent = main })
	local top = New("Frame", { Size = UDim2.new(1, 0, 0, 50), BackgroundTransparency = 1, Parent = content })
	New("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = Theme.Stroke, BorderSizePixel = 0, Parent = top })
	MakeDraggable(top, main)

	-- resize manual: tarik pojok kanan-bawah (atau pinggir kanan / bawah) -----
	local minSize = opt.MinSize or Vector2.new(520, 320)
	local maxSize = opt.MaxSize or Vector2.new(1200, 800)
	local function MakeResizer(handle, fx, fy)
		local rs, startMouse, startSize
		handle.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				rs, startMouse, startSize = true, i.Position, main.AbsoluteSize
				i.Changed:Connect(function() if i.UserInputState == Enum.UserInputState.End then rs = false end end)
			end
		end)
		UserInputService.InputChanged:Connect(function(i)
			if rs and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
				local d = i.Position - startMouse
				local screen = gui.AbsoluteSize
				local w = math.clamp(startSize.X + d.X * fx, minSize.X, math.min(maxSize.X, screen.X))
				local h = math.clamp(startSize.Y + d.Y * fy, minSize.Y, math.min(maxSize.Y, screen.Y))
				main.Size = UDim2.fromOffset(w, h)
			end
		end)
	end
	local gripCorner = New("Frame", { Size = UDim2.fromOffset(20, 20), AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Active = true, ZIndex = 50, Parent = main })
	Line(gripCorner, 13, 13, 9, -45, Theme.SubText, 1.4)
	Line(gripCorner, 13, 9, 5, -45, Theme.SubText, 1.4)
	MakeResizer(gripCorner, 1, 1)
	local edgeR = New("Frame", { Size = UDim2.new(0, 6, 1, -28), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Active = true, ZIndex = 49, Parent = main })
	MakeResizer(edgeR, 1, 0)
	local edgeB = New("Frame", { Size = UDim2.new(1, -28, 0, 6), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, 0), BackgroundTransparency = 1, Active = true, ZIndex = 49, Parent = main })
	MakeResizer(edgeB, 0, 1)

	local pageTitle = Label({ Text = "Home", FontFace = BOLD, TextSize = 15, Position = UDim2.fromOffset(16, 0), Size = UDim2.new(0, 140, 1, 0), Parent = top })

	local function iconBtn(name, xOff, cb)
		local b = New("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromOffset(24, 24), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, xOff, 0.5, 0), Parent = top })
		local ic = DrawIcon(name, Theme.SubText); ic.AnchorPoint = Vector2.new(0.5, 0.5); ic.Position = UDim2.fromScale(0.5, 0.5); ic.Parent = b
		b.MouseEnter:Connect(function() Recolor(ic, Theme.Text) end)
		b.MouseLeave:Connect(function() Recolor(ic, Theme.SubText) end)
		b.MouseButton1Click:Connect(cb)
	end
	iconBtn("x", -23, function() gui:Destroy() end)
	iconBtn("minus", -56, function() Window._setMain(false) end)
	iconBtn("bell", -91, function() Library:Notify({ Title = "Notifications", Content = "Tidak ada notifikasi baru." }) end)

	local sbox = New("Frame", { Size = UDim2.fromOffset(152, 30), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -110, 0.5, 0), BackgroundColor3 = Theme.Element, BackgroundTransparency = 0.2, Parent = top }, { Corner(8), Stroke() })
	local sic = DrawIcon("search", Theme.SubText); sic.Position = UDim2.fromOffset(10, 7); sic.Parent = sbox
	local searchBox = New("TextBox", {
		PlaceholderText = opt.SearchText or "Search", PlaceholderColor3 = Theme.SubText, Text = "", ClearTextOnFocus = false, FontFace = SEMI, TextSize = 12,
		TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, Position = UDim2.fromOffset(32, 0), Size = UDim2.new(1, -38, 1, 0), Parent = sbox,
	})

	local cluster = New("Frame", { Size = UDim2.new(0, 0, 0, 28), AutomaticSize = Enum.AutomaticSize.X, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -272, 0.5, 0), BackgroundTransparency = 1, Parent = top },
		{ New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
	local function pill(order, bg, stroke)
		local f = New("Frame", { Size = UDim2.new(0, 0, 0, 28), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = bg, BackgroundTransparency = stroke and 0.2 or 0, LayoutOrder = order, Parent = cluster },
			{ Corner(8), New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }), Pad(10, 0, 10, 0) })
		if stroke then Stroke().Parent = f end
		return f
	end
	local statusPill = pill(1, Theme.Element, true)
	local sd = Dot(statusPill, Theme.Green); sd.LayoutOrder = 1
	local statusLbl = Label({ Text = opt.Status or "online", TextColor3 = Theme.Green, TextSize = 12, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, Parent = statusPill })
	local lang = pill(2, Theme.Accent)
	local gl = DrawIcon("globe", C(255, 255, 255)); gl.LayoutOrder = 1; gl.Parent = lang
	Label({ Text = opt.Lang or "EN", FontFace = BOLD, TextSize = 12, TextColor3 = C(255, 255, 255), Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, Parent = lang })

	local pages = New("Frame", { Position = UDim2.fromOffset(0, 51), Size = UDim2.new(1, 0, 1, -51), BackgroundTransparency = 1, Parent = content })

	function Window:SetStatus(t) statusLbl.Text = t end
	function Window:SetFooter(t) opt.Footer = t end
	function Window:Toggle() Window._setMain(not main.Visible) end
	function Window:Destroy() gui:Destroy() end

	-- overlay HUD (FPS / ping / teks) : tetap tampil walau menu di-hide
	local Stats = game:GetService("Stats")
	local hud = New("Frame", { Size = UDim2.new(0, 0, 0, 40), AutomaticSize = Enum.AutomaticSize.X, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), BackgroundColor3 = Theme.Background, BackgroundTransparency = 0.1, Visible = false, Parent = gui },
		{ Corner(10), Stroke(), Pad(12, 0, 14, 0), New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }) })
	local hcol = New("Frame", { Size = UDim2.new(0, 0, 0, 30), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, LayoutOrder = 2, Parent = hud },
		{ New("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder }) })
	local hudStat = Label({ RichText = true, TextSize = 11, Size = UDim2.new(0, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 1, Parent = hcol })
	local hudText = Label({ RichText = true, Text = "", FontFace = REG, TextSize = 10, TextColor3 = Theme.SubText, Size = UDim2.new(0, 0, 0, 12), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, Visible = (opt.OverlayText or "") ~= "", Parent = hcol })
	MakeDraggable(hud, hud)
	-- klik HUD (tanpa geser) -> buka menu lagi
	hud.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			local startPos = UserInputService:GetMouseLocation()
			local moved = false
			local mv = UserInputService.InputChanged:Connect(function(m)
				if m.UserInputType == Enum.UserInputType.MouseMovement or m.UserInputType == Enum.UserInputType.Touch then
					if (UserInputService:GetMouseLocation() - startPos).Magnitude > 6 then moved = true end
				end
			end)
			local conn
			conn = i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then
					conn:Disconnect(); mv:Disconnect()
					if not moved and Window._setMain then Window._setMain(true) end
				end
			end)
		end
	end)
	local function getPing()
		local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
		if ok and v then return math.floor(v + 0.5) end
		if lp then
			local ok2, pg = pcall(function() return lp:GetNetworkPing() * 1000 end)
			if ok2 and pg then return math.floor(pg + 0.5) end
		end
		return 0
	end
	local function hex(c) return "#" .. c:ToHex() end
	Window._overlayUpdate = function(fpsN)
		local fc = fpsN >= 55 and Theme.Green or (fpsN >= 30 and Theme.Gold or C(239, 68, 68))
		local gray = hex(Theme.SubText)
		local pc = getPing(); local pcol = pc <= 80 and Theme.Green or (pc <= 150 and Theme.Gold or C(239, 68, 68))
		hudStat.Text = string.format('<b><font color="%s">%d</font></b> <font color="%s">FPS</font>  <font color="%s">·</font>  <b><font color="%s">%d</font></b> <font color="%s">ms</font>', hex(fc), fpsN, gray, gray, hex(pcol), pc, gray)
	end
	Window._overlayUpdate(60)
	local overlayEnabled = opt.Overlay ~= false
	Window._setMain = function(v)
		main.Visible = v
		hud.Visible = overlayEnabled and not v -- HUD cuma muncul pas menu di-minimize
	end
	function Window:SetOverlay(v) overlayEnabled = v; hud.Visible = v and not main.Visible end
	if opt.StartMinimized ~= false then Window._setMain(false) end -- default: menu ketutup dulu pas awal execute
	local function fmtOverlay(t)
		local a, b = string.match(t or "", "^(.*/)([^/]+)$")
		if a then return string.format('%s<font color="%s">%s</font>', a, hex(Theme.Text), b) end
		return t or ""
	end
	function Window:SetOverlayText(t) hudText.Text = fmtOverlay(t); hudText.Visible = (t or "") ~= "" end
	Window:SetOverlayText(opt.OverlayText or "")

	local toggleKey = opt.ToggleKey or Enum.KeyCode.RightShift
	UserInputService.InputBegan:Connect(function(i, gp)
		if not gp and i.KeyCode == toggleKey then Window:Toggle() end
	end)

	searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		if not Window.Active then return end
		local q = string.lower(searchBox.Text)
		for _, d in ipairs(Window.Active.Page:GetDescendants()) do
			local s = d:GetAttribute("Search")
			if s then d.Visible = (q == "" or string.find(s, q, 1, true) ~= nil) end
		end
	end)

	-- tabs ------------------------------------------------------------
	local lastSection, order = nil, 0
	local usedIcons = {}
	function Window:AddTab(t)
		t = type(t) == "string" and { Name = t } or t
		if t.Section and t.Section ~= lastSection then
			lastSection = t.Section; order = order + 1
			if opt.ShowSections then
				Label({ Text = string.upper(t.Section), TextColor3 = Theme.SubText, FontFace = BOLD, TextSize = 10, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = order, Parent = nav }, { Pad(10, 8, 0, 0) })
			end
		end
		order = order + 1

		local Tab = { Count = 0, Name = t.Name }
		local btn = New("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = Theme.Hover, BackgroundTransparency = 1, LayoutOrder = order, Parent = nav }, { Corner(8) })
		local bar = New("Frame", { Size = UDim2.fromOffset(3, 18), Position = UDim2.new(0, -5, 0.5, -9), BackgroundColor3 = Theme.Accent, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = btn }, { Corner(2) })
		local icon
		local iconIsImage = type(t.Icon) == "table" or (type(t.Icon) == "string" and (string.find(t.Icon, "^%d+$") or string.find(t.Icon, "rbxasset") or string.find(t.Icon, "^https?://")))
		if iconIsImage then
			local ico = ResolveIcon(t.Icon)
			if ico then
				icon = New("ImageLabel", { BackgroundTransparency = 1, Image = ico.Image or "", ImageRectOffset = ico.RectOffset or Vector2.zero, ImageRectSize = ico.RectSize or Vector2.zero, ImageColor3 = Theme.SubText, Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(12, 8), Parent = btn })
			end
		end
		if not icon then
			-- icon bawaan (gambar sendiri, gak butuh internet). Selalu ada: nama icon -> kata kunci -> fallback
			local nativeName = Library._nativeIcon(t.Icon, t.Name) or Library._fallbackIcon(t.Name, usedIcons)
			usedIcons[nativeName] = true
			icon = DrawIcon(nativeName, Theme.SubText); icon.Position = UDim2.fromOffset(12, 9); icon.Parent = btn
		end
		local function tint(ic, col)
			if not ic then return end
			if ic:IsA("ImageLabel") then Tween(ic, { ImageColor3 = col }) else Recolor(ic, col) end
		end
		local name = Label({ Text = t.Name, FontFace = BOLD, TextColor3 = Theme.SubText, Position = UDim2.fromOffset(icon and 40 or 14, 0), Size = UDim2.new(1, icon and -68 or -44, 1, 0), Parent = btn })
		local badge = Label({ Visible = opt.ShowBadges == true, Text = "", TextColor3 = Theme.SubText, FontFace = REG, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -30, 0, 0), Size = UDim2.new(0, 22, 1, 0), Parent = btn })

		local page = New("ScrollingFrame", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Stroke,
			AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Visible = false, Parent = pages,
		}, { New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }), Pad(14, 12, 14, 12) })
		Tab.Page, Tab.Button = page, btn

		local function bump() Tab.Count = Tab.Count + 1; badge.Text = tostring(Tab.Count) end

		local function select()
			for _, o in ipairs(Window.Tabs) do
				o.Page.Visible = false
				Tween(o.Button, { BackgroundTransparency = 1 })
				Tween(o._name, { TextColor3 = Theme.SubText })
				tint(o._icon, Theme.SubText)
				o._bar.BackgroundTransparency = 1
			end
			page.Visible = true
			Window.Active = Tab
			pageTitle.Text = t.Name
			Tween(btn, { BackgroundTransparency = 0.25 })
			Tween(name, { TextColor3 = Theme.Text })
			tint(icon, Theme.Text)
			bar.BackgroundTransparency = 0
			searchBox.Text = ""
		end
		Tab._name, Tab._icon, Tab._bar, Tab.Select = name, icon, bar, select
		btn.MouseButton1Click:Connect(select)
		btn.MouseEnter:Connect(function() if Window.Active ~= Tab then Tween(btn, { BackgroundTransparency = 0.7 }) end end)
		btn.MouseLeave:Connect(function() if Window.Active ~= Tab then Tween(btn, { BackgroundTransparency = 1 }) end end)

		-- elemen (dipakai Tab dan Group) --------------------------------
		local function attach(T, parent, bumpFn, onChange)
			local n = 0
			T._toggles = {}
			local function nextOrder() n = n + 1; return n end
			local function Row(h, label)
				local r = New("Frame", { Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = Theme.Element, BackgroundTransparency = Theme.ElementAlpha, LayoutOrder = nextOrder(), Parent = parent }, { Corner(10), Stroke() })
				r:SetAttribute("Search", string.lower(label or ""))
				bumpFn()
				return r
			end
			local function HeadH(o) return o.Description and 58 or 44 end
			local function Titles(r, o, h, rightW)
				Label({ Text = o.Name, Position = UDim2.fromOffset(14, o.Description and 10 or 0), Size = UDim2.new(1, -(rightW + 28), 0, o.Description and 18 or h), TextTruncate = Enum.TextTruncate.AtEnd, Parent = r })
				if o.Description then
					Label({ Text = o.Description, FontFace = REG, TextColor3 = Theme.SubText, TextSize = 11, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(14, 30), Size = UDim2.new(1, -(rightW + 28), 0, 16), Parent = r })
				end
			end

			-- AddSection di Tab = group yang bisa dibuka/tutup (default ketutup).
			-- Elemen yang di-add setelahnya masuk ke section itu sampai AddSection berikutnya.
			-- Matikan dengan CollapsibleSections = false di CreateWindow.
			local baseMethods = {}
			local fwd = { "AddLabel", "AddButton", "AddToggle", "AddSlider", "AddInput", "AddDropdown" }
			function T:AddSection(text, openFlag)
				if onChange ~= nil or opt.CollapsibleSections == false then
					Label({ Text = string.upper(text), TextColor3 = Theme.SubText, FontFace = BOLD, TextSize = 10, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = nextOrder(), Parent = parent })
					return
				end
				for _, m in ipairs(fwd) do if baseMethods[m] then T[m] = baseMethods[m] end end
				for _, m in ipairs(fwd) do baseMethods[m] = T[m] end
				local G = T:AddGroup({ Name = text, Open = openFlag == true })
				for _, m in ipairs(fwd) do T[m] = function(_, o) return G[m](G, o) end end
				return G
			end

			function T:AddLabel(text)
				local r = Row(38, text)
				local l = Label({ Text = text, TextColor3 = Theme.SubText, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -28, 1, 0), TextWrapped = true, Parent = r })
				return { Set = function(_, v) l.Text = v end }
			end

			function T:AddButton(o) if LIBTEST then LIBTEST("button", o) end
				local h = HeadH(o)
				local r = Row(h, o.Name)
				Titles(r, o, h, 20)
				local b = New("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = r })
				local ic = DrawIcon("right", Theme.SubText); ic.Position = UDim2.new(1, -28, 0.5, -8); ic.Parent = r
				b.MouseEnter:Connect(function() Tween(r, { BackgroundColor3 = Theme.Hover }) end)
				b.MouseLeave:Connect(function() Tween(r, { BackgroundColor3 = Theme.Element }) end)
				b.MouseButton1Click:Connect(function() if o.Callback then task.spawn(o.Callback) end end)
			end

			function T:AddToggle(o) if LIBTEST then LIBTEST("toggle", o) end
				local h = HeadH(o)
				local r = Row(h, o.Name)
				local box = (o.Style or "Checkbox") ~= "Switch"
				Titles(r, o, h, 46)
				local state = o.Default or false
				local OFF = C(72, 72, 82)
				local hit = New("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = r })
				local sw, knob, ck, st
				if box then
					sw = New("Frame", { Size = UDim2.fromOffset(22, 22), Position = UDim2.new(1, -36, 0.5, -11), BackgroundColor3 = Theme.Text, BackgroundTransparency = 1, Parent = r }, { Corner(6) })
					st = Stroke(OFF, 1.5); st.Parent = sw
					ck = New("Frame", { Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(3, 3), BackgroundTransparency = 1, Visible = false, Parent = sw })
					Draw.check(ck, Theme.Background)
				else
					sw = New("Frame", { Size = UDim2.fromOffset(38, 22), Position = UDim2.new(1, -52, 0.5, -11), BackgroundColor3 = Theme.Hover, Parent = r }, { Corner(11) })
					knob = New("Frame", { Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = Theme.Text, Parent = sw }, { Corner(8) })
				end
				local Tg = {}
				local function apply(fire)
					if box then
						Tween(sw, { BackgroundTransparency = state and 0 or 1 })
						Tween(st, { Color = state and Theme.Text or OFF })
						ck.Visible = state
					else
						Tween(sw, { BackgroundColor3 = state and Theme.Accent or Theme.Hover })
						Tween(knob, { Position = state and UDim2.fromOffset(19, 3) or UDim2.fromOffset(3, 3) })
					end
					if o.Flag then Library.Flags[o.Flag] = state end
					if onChange then onChange() end
					if fire and o.Callback then task.spawn(o.Callback, state) end
				end
				function Tg:Set(v) state = v; apply(true) end
				function Tg:Get() return state end
				function Tg:IsOn() return state end
				hit.MouseEnter:Connect(function() Tween(r, { BackgroundColor3 = Theme.Hover }) end)
				hit.MouseLeave:Connect(function() Tween(r, { BackgroundColor3 = Theme.Element }) end)
				hit.MouseButton1Click:Connect(function() state = not state; apply(true) end)
				table.insert(T._toggles, Tg)
				apply(false)
				if o.Default and o.Callback then task.spawn(o.Callback, state) end
				return Tg
			end

			function T:AddSlider(o) if LIBTEST then LIBTEST("slider", o) end
				local min, max, step = o.Min or 0, o.Max or 100, o.Step or 1
				local val = o.Default or min
				local h = o.Description and 74 or 56
				local r = Row(h, o.Name)
				Titles(r, o, h, 70)
				local vl = Label({ Text = tostring(val), TextColor3 = Theme.SubText, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -74, 0, o.Description and 10 or 8), Size = UDim2.new(0, 60, 0, 18), Parent = r })
				if not o.Description then
					for _, c in ipairs(r:GetChildren()) do
						if c:IsA("TextLabel") and c ~= vl then c.Size = UDim2.new(1, -98, 0, 18); c.Position = UDim2.fromOffset(14, 8) end
					end
				end
				local track = New("TextButton", { Text = "", AutoButtonColor = false, Position = UDim2.new(0, 14, 1, -18), Size = UDim2.new(1, -28, 0, 6), BackgroundColor3 = Theme.Hover, Parent = r }, { Corner(3) })
				local fill = New("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Accent, Parent = track }, { Corner(3) })
				local S = {}
				local function set(v, fire)
					v = math.clamp(math.round(v / step) * step, min, max)
					val = v
					fill.Size = UDim2.fromScale((v - min) / (max - min), 1)
					vl.Text = tostring(v)
					if o.Flag then Library.Flags[o.Flag] = v end
					if fire and o.Callback then task.spawn(o.Callback, v) end
				end
				function S:Set(v) set(v, true) end
				function S:Get() return val end
				local dragging = false
				local function upd(x) set(min + (max - min) * math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1), true) end
				track.InputBegan:Connect(function(i)
					if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = true; upd(i.Position.X) end
				end)
				UserInputService.InputEnded:Connect(function(i)
					if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
				end)
				UserInputService.InputChanged:Connect(function(i)
					if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then upd(i.Position.X) end
				end)
				set(val, false)
				return S
			end

			function T:AddInput(o) if LIBTEST then LIBTEST("input", o) end
				local h = HeadH(o)
				local r = Row(h, o.Name)
				Titles(r, o, h, 230)
				local tb = New("TextBox", {
					Text = o.Default or "", PlaceholderText = o.Placeholder or "...", PlaceholderColor3 = Theme.SubText, ClearTextOnFocus = false,
					FontFace = SEMI, TextSize = 12, TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left, BackgroundColor3 = Theme.Field,
					Size = UDim2.fromOffset(220, 34), Position = UDim2.new(1, -234, 0.5, -17), Parent = r,
				}, { Corner(8), Stroke(), Pad(12, 0, 12, 0) })
				tb.FocusLost:Connect(function()
					if o.Flag then Library.Flags[o.Flag] = tb.Text end
					if o.Callback then task.spawn(o.Callback, tb.Text) end
				end)
				return { Set = function(_, v) tb.Text = v end, Get = function() return tb.Text end }
			end

			function T:AddDropdown(o) if LIBTEST then LIBTEST("dropdown", o) end
				local items = o.Options or {}
				local multi = o.Multi or false
				local headH = HeadH(o)
				local r = Row(headH, o.Name); r.ClipsDescendants = true
				Titles(r, o, headH, 230)

				local btn = New("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(220, 34), Position = UDim2.new(1, -234, 0, (headH - 34) / 2), BackgroundColor3 = Theme.Field, Parent = r }, { Corner(8), Stroke() })
				local btnText = Label({ Text = "None", TextSize = 12, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -38, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = btn })
				local iconBox = New("Frame", { Size = UDim2.fromOffset(16, 16), Position = UDim2.new(1, -26, 0.5, -8), BackgroundTransparency = 1, Parent = btn })
				Draw.updown(iconBox, Theme.SubText)

				local panel = New("Frame", { Position = UDim2.fromOffset(10, headH + 2), Size = UDim2.new(1, -20, 0, 100), BackgroundColor3 = Theme.Background, BackgroundTransparency = 0.1, Parent = r }, { Corner(8), Stroke() })
				local search = New("TextBox", {
					PlaceholderText = "Search", PlaceholderColor3 = Theme.SubText, Text = "", ClearTextOnFocus = false, FontFace = SEMI, TextSize = 12,
					TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left, BackgroundColor3 = Theme.Element,
					Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 30), Parent = panel,
				}, { Corner(6), Pad(10, 0, 8, 0) })
				local list = New("ScrollingFrame", {
					Position = UDim2.fromOffset(8, 44), Size = UDim2.new(1, -16, 1, -52), BackgroundTransparency = 1, BorderSizePixel = 0,
					ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Stroke, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = panel,
				}, { New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }) })

				local selected, entries, open = {}, {}, false
				if multi then for _, v in ipairs(o.Default or {}) do selected[v] = true end
				elseif o.Default ~= nil then selected[o.Default] = true end

				local function value()
					if multi then
						local out = {}
						for _, it in ipairs(items) do if selected[it] then table.insert(out, it) end end
						return out
					end
					for _, it in ipairs(items) do if selected[it] then return it end end
				end
				local function summary()
					local names = {}
					for _, it in ipairs(items) do if selected[it] then table.insert(names, tostring(it)) end end
					if #names == 0 then return "None" end
					if #names <= 2 then return table.concat(names, ", ") end
					return #names .. " selected"
				end
				local function height()
					local vis = 0
					for _, e in ipairs(entries) do if e.Btn.Visible then vis = vis + 1 end end
					local panelH = 52 + math.clamp(vis, 1, 5) * 32
					panel.Size = UDim2.new(1, -20, 0, panelH)
					return headH + panelH + 12
				end
				local function refreshUI()
					btnText.Text = summary()
					for _, e in ipairs(entries) do
						local on = selected[e.Item] == true
						e.Check.Visible = on
						e.Text.TextColor3 = on and Theme.Text or Theme.SubText
						e.Btn.BackgroundTransparency = on and 0.15 or 1
					end
					if o.Flag then Library.Flags[o.Flag] = value() end
				end
				local function fire()
					refreshUI()
					if o.Callback then task.spawn(o.Callback, value()) end
				end
				local function setOpen(s)
					open = s
					iconBox:ClearAllChildren()
					if s then Draw.up(iconBox, Theme.Text) else Draw.updown(iconBox, Theme.SubText) end
					if s then search.Text = "" end
					Tween(r, { Size = UDim2.new(1, 0, 0, s and height() or headH) })
				end
				local function build()
					for _, e in ipairs(entries) do e.Btn:Destroy() end
					entries = {}
					for i, it in ipairs(items) do
						local b = New("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, BackgroundColor3 = Theme.Hover, Size = UDim2.new(1, -6, 0, 32), LayoutOrder = i, Parent = list }, { Corner(6) })
						local tx = Label({ Text = tostring(it), TextColor3 = Theme.SubText, TextSize = 12, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -40, 1, 0), Parent = b })
						local ck = New("Frame", { Size = UDim2.fromOffset(16, 16), Position = UDim2.new(1, -28, 0.5, -8), BackgroundTransparency = 1, Visible = false, Parent = b })
						Draw.check(ck, Theme.Text)
						local e = { Item = it, Btn = b, Text = tx, Check = ck, Key = string.lower(tostring(it)) }
						b.MouseEnter:Connect(function() if not selected[it] then Tween(b, { BackgroundTransparency = 0.5 }) end end)
						b.MouseLeave:Connect(function() if not selected[it] then Tween(b, { BackgroundTransparency = 1 }) end end)
						b.MouseButton1Click:Connect(function()
							if multi then selected[it] = not selected[it] or nil else selected = { [it] = true } end
							fire()
							if not multi then setOpen(false) end
						end)
						entries[#entries + 1] = e
					end
					refreshUI()
				end

				search:GetPropertyChangedSignal("Text"):Connect(function()
					local q = string.lower(search.Text)
					for _, e in ipairs(entries) do e.Btn.Visible = (q == "" or string.find(e.Key, q, 1, true) ~= nil) end
					if open then Tween(r, { Size = UDim2.new(1, 0, 0, height()) }, 0.1) end
				end)
				btn.MouseButton1Click:Connect(function() setOpen(not open) end)

				build()
				if o.Callback and next(selected) then task.spawn(o.Callback, value()) end

				local D = {}
				function D:Get() return value() end
				function D:Set(v)
					selected = {}
					if multi then for _, x in ipairs(v or {}) do selected[x] = true end elseif v ~= nil then selected[v] = true end
					fire()
				end
				function D:Refresh(newItems)
					items = newItems or {}
					local keep = {}
					for _, it in ipairs(items) do if selected[it] then keep[it] = true end end
					selected = keep
					build()
					if open then Tween(r, { Size = UDim2.new(1, 0, 0, height()) }, 0.1) end
				end
				return D
			end

			-- group collapsible: "Auto Steal  ● 1 on  v"
			function T:AddGroup(o)
				o = type(o) == "string" and { Name = o } or o
				bumpFn()
				local G = {}
				local holder = New("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = nextOrder(), Parent = parent },
					{ New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
				local gh = New("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 0, Parent = holder })
				local gi = ResolveIcon(o.Icon)
				if gi then
					New("ImageLabel", { BackgroundTransparency = 1, Image = gi.Image or "", ImageRectOffset = gi.RectOffset or Vector2.zero, ImageRectSize = gi.RectSize or Vector2.zero, ImageColor3 = Theme.Text, Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(4, 11), Parent = gh })
				end
				Label({ Text = o.Name, TextSize = 13, Position = UDim2.fromOffset(gi and 34 or 4, 0), Size = UDim2.new(1, -120, 1, 0), Parent = gh })
				local chev = New("Frame", { Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -16, 0.5, 0), BackgroundTransparency = 1, Parent = gh })
				Draw.down(chev, Theme.SubText)
				local cnt = Label({ Text = "0 on", TextSize = 11, TextColor3 = Theme.SubText, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(60, 40), Position = UDim2.new(1, -92, 0, 0), Parent = gh })
				local dot = Dot(gh, Theme.SubText)
				local body = New("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1, Parent = holder },
					{ New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })

				local function update()
					local on = 0
					for _, tg in ipairs(G._toggles) do if tg:IsOn() then on = on + 1 end end
					cnt.Text = on .. " on"
					local col = on > 0 and Theme.Green or Theme.SubText
					cnt.TextColor3 = col; dot.BackgroundColor3 = col
					if onChange then onChange() end
				end
				local function placeDot() dot.Position = UDim2.new(1, -44 - cnt.TextBounds.X, 0.5, -3) end
				cnt:GetPropertyChangedSignal("TextBounds"):Connect(placeDot)
				placeDot()
				attach(G, body, function() end, update)

				local open = o.Open == true -- default: group ketutup pas awal
				body.Visible = open
				chev.Rotation = open and 0 or -90
				gh.MouseButton1Click:Connect(function()
					open = not open
					body.Visible = open
					Tween(chev, { Rotation = open and 0 or -90 })
				end)
				task.defer(update)
				return G
			end
		end

		attach(Tab, page, bump)

		table.insert(Window.Tabs, Tab)
		if #Window.Tabs == 1 then select() end
		return Tab
	end

	table.insert(Library.Windows, Window)
	return Window
end

return Library
