local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local TS = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")

local lp = Players.LocalPlayer
local pgui = lp:WaitForChild("PlayerGui")
if pgui:FindFirstChild("NebulaGui") then pgui.NebulaGui:Destroy() end

-- Theme & Original World Defaults
local T = {
	Bg = Color3.fromRGB(10, 12, 22), Bg2 = Color3.fromRGB(16, 19, 34),
	Card = Color3.fromRGB(23, 27, 46), Hover = Color3.fromRGB(32, 38, 64),
	Purple = Color3.fromRGB(168, 85, 247), Cyan = Color3.fromRGB(34, 211, 238),
	Text = Color3.fromRGB(241, 245, 249), Muted = Color3.fromRGB(148, 163, 184),
	Green = Color3.fromRGB(52, 211, 153), Yellow = Color3.fromRGB(251, 191, 36),
	Red = Color3.fromRGB(244, 63, 94), Off = Color3.fromRGB(51, 65, 85),
}
local DEF = {
	WS = 16, JP = 50, FS = 65, Grav = workspace.Gravity, FOV = 70,
	MaxZoom = lp.CameraMaxZoomDistance, Bright = Lighting.Brightness,
	Time = Lighting.ClockTime, Fog = Lighting.FogEnd, Shadows = Lighting.GlobalShadows,
	Amb = Lighting.Ambient, OutAmb = Lighting.OutdoorAmbient,
}

local st = {
	open = true, flight = false, flightSpd = DEF.FS, noclip = false, infJump = false,
	sprint = false, clickTp = false, freeze = false, ws = DEF.WS, jp = DEF.JP,
	npcEsp = false, plrEsp = false, xray = false, lowGrav = false, fullbright = false,
	unlockZoom = false, fov = DEF.FOV, spectate = nil, waypoint = nil,
}

local origCol, xrayParts, npcMap, npcConns, plrEsp, monRows, resets = {}, {}, {}, {}, {}, {}, {}
local flAtt, linVel, alignOri, flConn, ncConn

-- Compact UI Builders
local function mk(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function tw(o, t, props, style)
	local anim = TS:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	anim:Play()
	return anim
end
local function corner(p, r) return mk("UICorner", { CornerRadius = UDim.new(0, r or 8) }, p) end
local function stroke(p, c, th, tr) return mk("UIStroke", { Color = c or T.Purple, Thickness = th or 1, Transparency = tr or 0.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, p) end
local function grad(p, c1, c2, rot) return mk("UIGradient", { Color = ColorSequence.new(c1 or T.Purple, c2 or T.Cyan), Rotation = rot or 45 }, p) end
local function getParts(char) return char, char and char:FindFirstChildOfClass("Humanoid"), char and char:FindFirstChild("HumanoidRootPart") end

-- Root GUI, ESP Container & Toast
local gui = mk("ScreenGui", { Name = "NebulaGui", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 100 }, pgui)
local espGuiFolder = mk("Folder", { Name = "NebulaPlayerTags" }, gui)

local toast = mk("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -48), Size = UDim2.new(0, 370, 0, 32), BackgroundColor3 = T.Card, TextColor3 = T.Text, Font = Enum.Font.GothamSemibold, TextSize = 12, ZIndex = 70, Visible = false }, gui)
corner(toast, 10)
local toastSt = stroke(toast, T.Cyan, 1.5, 0.15)
local toastSeq = 0
local function notify(msg, col)
	toastSeq += 1
	local id = toastSeq
	toast.Text, toastSt.Color, toast.Visible = msg, col or T.Cyan, true
	toast.Position = UDim2.new(0.5, 0, 0, -48)
	tw(toast, 0.24, { Position = UDim2.new(0.5, 0, 0, 16) }, Enum.EasingStyle.Back)
	task.delay(2.3, function()
		if toastSeq == id and toast.Parent then
			tw(toast, 0.2, { Position = UDim2.new(0.5, 0, 0, -48) }).Completed:Connect(function()
				if toastSeq == id then toast.Visible = false end
			end)
		end
	end)
end

-- Startup Overlay
local bootBg = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(7, 9, 16), BorderSizePixel = 0, ZIndex = 50 }, gui)
grad(bootBg, Color3.fromRGB(20, 12, 38), Color3.fromRGB(8, 22, 32), 135)
local bootCard = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 390, 0, 200), BackgroundColor3 = T.Bg2, ZIndex = 51 }, bootBg)
corner(bootCard, 16)
grad(stroke(bootCard, Color3.new(1, 1, 1), 2, 0.2), T.Purple, T.Cyan, 35)
local emb = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 20), Size = UDim2.new(0, 38, 0, 38), Rotation = 45, BackgroundColor3 = T.Card, ZIndex = 52 }, bootCard)
corner(emb, 9)
grad(stroke(emb, Color3.new(1, 1, 1), 2, 0), T.Cyan, T.Purple, 90)
mk("TextLabel", { Position = UDim2.new(0, 0, 0, 74), Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, Text = "N E B U L A", TextSize = 24, TextColor3 = T.Text, ZIndex = 52 }, bootCard)
mk("TextLabel", { Position = UDim2.new(0, 0, 0, 104), Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamSemibold, Text = "STUDIO CONTROL SUITE", TextSize = 11, TextColor3 = T.Cyan, ZIndex = 52 }, bootCard)
local loadTrack = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 136), Size = UDim2.new(0.8, 0, 0, 6), BackgroundColor3 = T.Bg, ZIndex = 52 }, bootCard)
corner(loadTrack, 4)
local loadFill = mk("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 53 }, loadTrack)
corner(loadFill, 4)
grad(loadFill, T.Purple, T.Cyan, 0)
local bootMsg = mk("TextLabel", { Position = UDim2.new(0, 0, 0, 154), Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Font = Enum.Font.Gotham, Text = "Booting...", TextSize = 11, TextColor3 = T.Muted, ZIndex = 52 }, bootCard)

-- Main Window & Floating Reopen Pill
local FULL_SZ = UDim2.new(0, 670, 0, 440)
local win = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 670, 0, 0), BackgroundColor3 = T.Bg, ClipsDescendants = true, Visible = false, ZIndex = 10 }, gui)
corner(win, 14)
grad(stroke(win, Color3.new(1, 1, 1), 1.6, 0.15), T.Purple, T.Cyan, 30)

local pill = mk("TextButton", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0), Size = UDim2.new(0, 128, 0, 36), BackgroundColor3 = T.Bg2, Font = Enum.Font.GothamBold, Text = "◆ NEBULA", TextSize = 12, TextColor3 = T.Text, Visible = false, ZIndex = 30 }, gui)
corner(pill, 18)
grad(stroke(pill, Color3.new(1, 1, 1), 1.5, 0.1), T.Cyan, T.Purple, 45)

-- Header + Active Counter + Quick Reset
local hdr = mk("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = T.Bg2, BorderSizePixel = 0, ZIndex = 11 }, win)
local hLine = mk("Frame", { Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 12 }, hdr)
grad(hLine, T.Purple, T.Cyan, 0)
local hBadge = mk("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0), Size = UDim2.new(0, 20, 0, 20), Rotation = 45, BackgroundColor3 = T.Card, ZIndex = 12 }, hdr)
corner(hBadge, 5)
grad(stroke(hBadge, Color3.new(1, 1, 1), 1.5, 0), T.Cyan, T.Purple, 45)
mk("TextLabel", { Position = UDim2.new(0, 44, 0, 4), Size = UDim2.new(0, 150, 0, 20), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, Text = "NEBULA", TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, ZIndex = 12 }, hdr)
mk("TextLabel", { Position = UDim2.new(0, 44, 0, 23), Size = UDim2.new(0, 210, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.Gotham, Text = (RunService:IsStudio() and "STUDIO" or "LIVE") .. "  •  DEV CONTROL PANEL", TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Cyan, ZIndex = 12 }, hdr)

local activeBadge = mk("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -114, 0.5, 0), Size = UDim2.new(0, 84, 0, 22), BackgroundColor3 = T.Card, Font = Enum.Font.GothamBold, Text = "0 ACTIVE", TextSize = 10, TextColor3 = T.Muted, ZIndex = 12 }, hdr)
corner(activeBadge, 11)
stroke(activeBadge, T.Cyan, 1, 0.5)

local function updateActiveCount()
	local n = 0
	for _, k in ipairs({ "flight", "noclip", "infJump", "sprint", "clickTp", "freeze", "npcEsp", "plrEsp", "xray", "lowGrav", "fullbright", "unlockZoom" }) do
		if st[k] then n += 1 end
	end
	activeBadge.Text = n .. " ACTIVE"
	activeBadge.TextColor3 = n > 0 and T.Green or T.Muted
end

local function winBtn(txt, xOff, col)
	local b = mk("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, xOff, 0.5, 0), Size = UDim2.new(0, 26, 0, 26), BackgroundColor3 = T.Card, Font = Enum.Font.GothamBold, Text = txt, TextSize = 13, TextColor3 = T.Text, AutoButtonColor = false, ZIndex = 13 }, hdr)
	corner(b, 7)
	b.MouseEnter:Connect(function() tw(b, 0.14, { BackgroundColor3 = col }) end)
	b.MouseLeave:Connect(function() tw(b, 0.14, { BackgroundColor3 = T.Card }) end)
	return b
end
local quickRstBtn = winBtn("↺", -74, T.Yellow)
local minBtn = winBtn("—", -42, T.Purple)
local clsBtn = winBtn("✕", -10, T.Red)

-- Draggable Header
do
	local drag, dIn, dStart, sPos
	hdr.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			drag, dStart, sPos = true, i.Position, win.Position
			i.Changed:Connect(function() if i.UserInputState == Enum.UserInputState.End then drag = false end end)
		end
	end)
	hdr.InputChanged:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then dIn = i end end)
	UIS.InputChanged:Connect(function(i)
		if drag and i == dIn then
			local d = i.Position - dStart
			win.Position = UDim2.new(sPos.X.Scale, sPos.X.Offset + d.X, sPos.Y.Scale, sPos.Y.Offset + d.Y)
		end
	end)
end

local function hideWin(isMin)
	st.open = false
	tw(win, 0.22, { Size = UDim2.new(0, 670, 0, 0) }).Completed:Connect(function()
		if not st.open then
			win.Visible, pill.Visible = false, true
			pill.Size = UDim2.new(0, 0, 0, 36)
			tw(pill, 0.22, { Size = UDim2.new(0, 128, 0, 36) }, Enum.EasingStyle.Back)
		end
	end)
	if not isMin then notify("Panel hidden — Click NEBULA pill or press RightShift", T.Purple) end
end
local function showWin()
	st.open, pill.Visible, win.Visible = true, false, true
	win.Size = UDim2.new(0, 670, 0, 0)
	tw(win, 0.26, { Size = FULL_SZ }, Enum.EasingStyle.Back)
end
minBtn.MouseButton1Click:Connect(function() hideWin(true) end)
clsBtn.MouseButton1Click:Connect(function() hideWin(false) end)
pill.MouseButton1Click:Connect(showWin)

-- Sidebar + Mini Character Status Card + Content + Telemetry Footer
local side = mk("Frame", { Position = UDim2.new(0, 0, 0, 44), Size = UDim2.new(0, 152, 1, -70), BackgroundColor3 = T.Bg2, BorderSizePixel = 0, ZIndex = 11 }, win)
local sideBtns = mk("Frame", { Size = UDim2.new(1, 0, 1, -86), BackgroundTransparency = 1, ZIndex = 11 }, side)
mk("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, sideBtns)
mk("UIListLayout", { Padding = UDim.new(0, 5) }, sideBtns)

local miniStat = mk("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.new(1, -16, 0, 74), BackgroundColor3 = T.Card, ZIndex = 12 }, side)
corner(miniStat, 9)
stroke(miniStat, T.Purple, 1, 0.6)
mk("TextLabel", { Position = UDim2.new(0, 8, 0, 5), Size = UDim2.new(1, -16, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, Text = "CHARACTER", TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Cyan, ZIndex = 13 }, miniStat)
local miniStatTxt = mk("TextLabel", { Position = UDim2.new(0, 8, 0, 21), Size = UDim2.new(1, -16, 0, 48), BackgroundTransparency = 1, Font = Enum.Font.Code, Text = "HP: 100\nWS: 16 | JP: 50\nState: Ready", TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.Text, ZIndex = 13 }, miniStat)

mk("Frame", { Position = UDim2.new(0, 152, 0, 44), Size = UDim2.new(0, 1, 1, -70), BackgroundColor3 = T.Purple, BackgroundTransparency = 0.75, BorderSizePixel = 0, ZIndex = 12 }, win)
local area = mk("Frame", { Position = UDim2.new(0, 153, 0, 44), Size = UDim2.new(1, -153, 1, -70), BackgroundTransparency = 1, ZIndex = 11 }, win)
local ftr = mk("Frame", { Position = UDim2.new(0, 0, 1, -26), Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = T.Bg2, BorderSizePixel = 0, ZIndex = 12 }, win)
local telem = mk("TextLabel", { Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(1, -24, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "FPS: --  |  PING: --  |  [RightShift] Toggle", ZIndex = 13 }, ftr)

local pages, tabBtns = {}, {}
local function pickTab(name)
	for n, p in pairs(pages) do p.Visible = (n == name) end
	for n, d in pairs(tabBtns) do
		local on = (n == name)
		tw(d.b, 0.16, { BackgroundColor3 = on and T.Hover or T.Bg2, TextColor3 = on and T.Text or T.Muted })
		d.bar.Visible, d.s.Transparency = on, on and 0.25 or 0.85
	end
end
local function makeTab(name, ico)
	local b = mk("TextButton", { Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.Bg2, Font = Enum.Font.GothamSemibold, Text = "  " .. ico .. "  " .. name, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, AutoButtonColor = false, ZIndex = 12 }, sideBtns)
	corner(b, 8)
	local s = stroke(b, T.Cyan, 1, 0.85)
	local bar = mk("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.new(0, 3, 0, 16), BackgroundColor3 = T.Cyan, Visible = false, ZIndex = 13 }, b)
	corner(bar, 2)
	local sc = mk("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = T.Purple, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false, ZIndex = 11 }, area)
	mk("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, sc)
	mk("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, sc)
	pages[name], tabBtns[name] = sc, { b = b, bar = bar, s = s }
	b.MouseButton1Click:Connect(function() pickTab(name) end)
	return sc
end

-- Widget Builders (with Keybind Tag Badges!)
local function sec(p, txt)
	return mk("TextLabel", { Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, Text = string.upper(txt), TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Cyan, ZIndex = 12 }, p)
end
local function tog(p, title, sub, tagTxt, cb, reg)
	local c = mk("Frame", { Size = UDim2.new(1, 0, 0, 50), BackgroundColor3 = T.Card, ZIndex = 12 }, p)
	corner(c, 9)
	local cs = stroke(c, T.Purple, 1, 0.72)
	mk("TextLabel", { Position = UDim2.new(0, 12, 0, 7), Size = UDim2.new(1, -130, 0, 17), BackgroundTransparency = 1, Font = Enum.Font.GothamSemibold, Text = title, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, ZIndex = 13 }, c)
	mk("TextLabel", { Position = UDim2.new(0, 12, 0, 26), Size = UDim2.new(1, -76, 0, 15), BackgroundTransparency = 1, Font = Enum.Font.Gotham, Text = sub, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, ZIndex = 13 }, c)
	if tagTxt then
		local tag = mk("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -64, 0, 7), Size = UDim2.new(0, 70, 0, 16), BackgroundColor3 = T.Bg2, Font = Enum.Font.Code, Text = tagTxt, TextSize = 9, TextColor3 = T.Cyan, ZIndex = 13 }, c)
		corner(tag, 4)
	end
	local sw = mk("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.new(0, 44, 0, 22), BackgroundColor3 = T.Off, Text = "", AutoButtonColor = false, ZIndex = 13 }, c)
	corner(sw, 11)
	local knob = mk("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.new(0, 16, 0, 16), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 14 }, sw)
	corner(knob, 8)
	local on = false
	local function set(v, fire)
		on = v == true
		tw(sw, 0.18, { BackgroundColor3 = on and T.Purple or T.Off })
		tw(knob, 0.18, { Position = on and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, Enum.EasingStyle.Back)
		tw(cs, 0.18, { Color = on and T.Cyan or T.Purple, Transparency = on and 0.25 or 0.72 })
		if fire and cb then cb(on) end
		updateActiveCount()
	end
	sw.MouseButton1Click:Connect(function() set(not on, true) end)
	if reg then table.insert(resets, function() set(false, false) end) end
	return { set = set }
end

local function sld(p, title, mn, mx, def, unit, cb, reg)
	local c = mk("Frame", { Size = UDim2.new(1, 0, 0, 62), BackgroundColor3 = T.Card, ZIndex = 12 }, p)
	corner(c, 9)
	stroke(c, T.Purple, 1, 0.72)
	mk("TextLabel", { Position = UDim2.new(0, 12, 0, 7), Size = UDim2.new(0.55, 0, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamSemibold, Text = title, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, ZIndex = 13 }, c)
	local vl = mk("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -62, 0, 7), Size = UDim2.new(0, 72, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.Code, Text = def .. unit, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = T.Cyan, ZIndex = 13 }, c)
	local rb = mk("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 6), Size = UDim2.new(0, 44, 0, 18), BackgroundColor3 = T.Bg2, Font = Enum.Font.GothamSemibold, Text = "Reset", TextSize = 10, TextColor3 = T.Muted, AutoButtonColor = false, ZIndex = 13 }, c)
	corner(rb, 5)
	local trk = mk("Frame", { Position = UDim2.new(0, 12, 0, 38), Size = UDim2.new(1, -24, 0, 7), BackgroundColor3 = T.Bg, ZIndex = 13 }, c)
	corner(trk, 4)
	local p0 = math.clamp((def - mn) / (mx - mn), 0, 1)
	local fl = mk("Frame", { Size = UDim2.new(p0, 0, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 14 }, trk)
	corner(fl, 4)
	grad(fl, T.Purple, T.Cyan, 0)
	local hd = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(p0, 0, 0.5, 0), Size = UDim2.new(0, 14, 0, 14), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 15 }, trk)
	corner(hd, 7)
	stroke(hd, T.Cyan, 2, 0)
	local function set(v, fire)
		v = math.clamp(math.round(v), mn, mx)
		local pct = (v - mn) / (mx - mn)
		fl.Size, hd.Position, vl.Text = UDim2.new(pct, 0, 1, 0), UDim2.new(pct, 0, 0.5, 0), v .. unit
		if fire and cb then cb(v) end
	end
	local drag = false
	local function upd(x) set(mn + math.clamp((x - trk.AbsolutePosition.X) / math.max(trk.AbsoluteSize.X, 1), 0, 1) * (mx - mn), true) end
	trk.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = true upd(i.Position.X) end end)
	hd.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = true end end)
	UIS.InputChanged:Connect(function(i) if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then upd(i.Position.X) end end)
	UIS.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = false end end)
	rb.MouseButton1Click:Connect(function() set(def, true) end)
	if reg then table.insert(resets, function() set(def, false) end) end
end

local function btn(p, title, sub, col, cb)
	local b = mk("TextButton", { Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = T.Card, Text = "", AutoButtonColor = false, ZIndex = 12 }, p)
	corner(b, 9)
	local s = stroke(b, col or T.Cyan, 1, 0.55)
	mk("TextLabel", { Position = UDim2.new(0, 12, 0, 6), Size = UDim2.new(1, -24, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, Text = title, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = col or T.Text, ZIndex = 13 }, b)
	mk("TextLabel", { Position = UDim2.new(0, 12, 0, 23), Size = UDim2.new(1, -24, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.Gotham, Text = sub, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, ZIndex = 13 }, b)
	b.MouseEnter:Connect(function() tw(b, 0.14, { BackgroundColor3 = T.Hover }) tw(s, 0.14, { Transparency = 0.15 }) end)
	b.MouseLeave:Connect(function() tw(b, 0.14, { BackgroundColor3 = T.Card }) tw(s, 0.14, { Transparency = 0.55 }) end)
	b.MouseButton1Click:Connect(cb)
end

--==============================================================================
-- CORE MODULES
--==============================================================================
local function stopFlight()
	if flConn then flConn:Disconnect() flConn = nil end
	if linVel then linVel:Destroy() linVel = nil end
	if alignOri then alignOri:Destroy() alignOri = nil end
	if flAtt then flAtt:Destroy() flAtt = nil end
	local _, hum, root = getParts(lp.Character)
	if root then root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero end
	if hum then hum.PlatformStand = false hum:ChangeState(Enum.HumanoidStateType.GettingUp) end
end

local function startFlight()
	stopFlight()
	local _, hum, root = getParts(lp.Character)
	if not hum or not root then return end
	flAtt = mk("Attachment", { Name = "NebulaFlyAtt" }, root)
	linVel = mk("LinearVelocity", { Attachment0 = flAtt, VelocityConstraintMode = Enum.VelocityConstraintMode.Vector, RelativeTo = Enum.ActuatorRelativeTo.World, MaxForce = 150000, VectorVelocity = Vector3.zero }, root)
	alignOri = mk("AlignOrientation", { Attachment0 = flAtt, Mode = Enum.OrientationAlignmentMode.OneAttachment, RigidityEnabled = false, MaxTorque = 100000, Responsiveness = 35, CFrame = root.CFrame }, root)
	hum.PlatformStand = true
	flConn = RunService.RenderStepped:Connect(function()
		if not st.flight then return end
		local _, h, r = getParts(lp.Character)
		local cam = workspace.CurrentCamera
		if not h or not r or not cam or not linVel then return end
		h.PlatformStand = true
		local mv, cf = Vector3.zero, cam.CFrame
		if not UIS:GetFocusedTextBox() then
			if UIS:IsKeyDown(Enum.KeyCode.W) then mv += cf.LookVector end
			if UIS:IsKeyDown(Enum.KeyCode.S) then mv -= cf.LookVector end
			if UIS:IsKeyDown(Enum.KeyCode.D) then mv += cf.RightVector end
			if UIS:IsKeyDown(Enum.KeyCode.A) then mv -= cf.RightVector end
			if UIS:IsKeyDown(Enum.KeyCode.Space) then mv += Vector3.yAxis end
			if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then mv -= Vector3.yAxis end
		end
		linVel.VectorVelocity = mv.Magnitude > 0 and mv.Unit * st.flightSpd or Vector3.zero
		local flat = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
		if flat.Magnitude > 0.01 then alignOri.CFrame = CFrame.lookAt(Vector3.zero, flat.Unit) end
	end)
end

local function setNoclip(on)
	st.noclip = on
	if ncConn then ncConn:Disconnect() ncConn = nil end
	if on then
		ncConn = RunService.Stepped:Connect(function()
			local char = lp.Character
			if not char then return end
			for _, d in ipairs(char:GetDescendants()) do
				if d:IsA("BasePart") then
					if origCol[d] == nil then origCol[d] = d.CanCollide end
					d.CanCollide = false
				end
			end
		end)
	else
		for p, c in pairs(origCol) do if p and p.Parent then p.CanCollide = c end end
		table.clear(origCol)
	end
end

local function applyMoveStats()
	local _, hum, root = getParts(lp.Character)
	if hum then hum.WalkSpeed, hum.UseJumpPower, hum.JumpPower = st.ws, true, st.jp end
	if root then root.Anchored = st.freeze end
end

-- NPC ESP (Purple fill + Cyan outline, AlwaysOnTop)
local function rmNpc(m)
	local e = npcMap[m]
	if not e then return end
	for _, c in ipairs(e.c) do if c.Connected then c:Disconnect() end end
	if e.h then e.h:Destroy() end
	npcMap[m] = nil
end
local function addNpc(m)
	if not st.npcEsp or not m or not m:IsA("Model") or npcMap[m] or Players:GetPlayerFromCharacter(m) then return end
	local hum = m:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end
	local hl = mk("Highlight", { Name = "NebulaNpcESP", Adornee = m, FillColor = T.Purple, FillTransparency = 0.55, OutlineColor = T.Cyan, OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop }, m)
	npcMap[m] = { h = hl, c = {
		hum.Died:Connect(function() rmNpc(m) end),
		m.AncestryChanged:Connect(function(_, p) if not p then rmNpc(m) end end),
	} }
end
local function setNpcEsp(on)
	st.npcEsp = on
	for _, c in ipairs(npcConns) do c:Disconnect() end
	table.clear(npcConns)
	local list = {} for m in pairs(npcMap) do table.insert(list, m) end
	for _, m in ipairs(list) do rmNpc(m) end
	if not on then return end
	local function scan(root) if root then for _, d in ipairs(root:GetDescendants()) do if d:IsA("Model") then addNpc(d) end end end end
	scan(workspace:FindFirstChild("TrainingTargets"))
	scan(workspace)
	table.insert(npcConns, workspace.DescendantAdded:Connect(function(d)
		if not st.npcEsp then return end
		if d:IsA("Model") then task.defer(addNpc, d)
		elseif d:IsA("Humanoid") and d.Parent and d.Parent:IsA("Model") then addNpc(d.Parent) end
	end))
end

-- Player 3D ESP (Works Through Walls Anywhere!)
local function rmPlrEsp(p)
	local e = plrEsp[p]
	if not e then return end
	for _, c in ipairs(e.c) do if c.Connected then c:Disconnect() end end
	if e.hl then e.hl:Destroy() end
	if e.bb then e.bb:Destroy() end
	plrEsp[p] = nil
end
local function addPlrEsp(p, char)
	rmPlrEsp(p)
	if not st.plrEsp or p == lp or not char then return end
	local targetPart = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart") or char:WaitForChild("HumanoidRootPart", 5)
	local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5)
	if not targetPart or not hum or not st.plrEsp then return end

	local hl = mk("Highlight", { Name = "NebulaPlrESP", Adornee = char, FillColor = T.Cyan, FillTransparency = 0.68, OutlineColor = T.Cyan, OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, Enabled = true }, char)
	local bb = mk("BillboardGui", { Name = "NebulaPlrTag", Adornee = targetPart, Size = UDim2.new(0, 148, 0, 48), StudsOffset = Vector3.new(0, 2.8, 0), AlwaysOnTop = true, MaxDistance = 5000, Enabled = true }, espGuiFolder)
	local box = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.Bg, BackgroundTransparency = 0.2 }, bb)
	corner(box, 8)
	stroke(box, T.Cyan, 1.2, 0.2)
	mk("TextLabel", { Position = UDim2.new(0, 4, 0, 2), Size = UDim2.new(1, -8, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, Text = p.DisplayName, TextSize = 11, TextColor3 = T.Text, TextTruncate = Enum.TextTruncate.AtEnd }, box)
	local hpBg = mk("Frame", { Position = UDim2.new(0, 8, 0, 21), Size = UDim2.new(1, -16, 0, 5), BackgroundColor3 = T.Card }, box)
	corner(hpBg, 3)
	local hpBar = mk("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = T.Green }, hpBg)
	corner(hpBar, 3)
	local info = mk("TextLabel", { Position = UDim2.new(0, 4, 0, 29), Size = UDim2.new(1, -8, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.Code, Text = "0 st • 100 HP", TextSize = 10, TextColor3 = T.Cyan }, box)

	plrEsp[p] = {
		hl = hl, bb = bb, hpBar = hpBar, info = info, hum = hum, part = targetPart, char = char,
		c = { char.AncestryChanged:Connect(function(_, par) if not par then rmPlrEsp(p) end end) },
	}
end
local function setPlrEsp(on)
	st.plrEsp = on
	local list = {} for p in pairs(plrEsp) do table.insert(list, p) end
	for _, p in ipairs(list) do rmPlrEsp(p) end
	if on then
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= lp and p.Character then task.spawn(addPlrEsp, p, p.Character) end
		end
	end
end

-- X-Ray World View
local function setXRay(on)
	st.xray = on
	if on then
		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("BasePart") and not d:IsA("Terrain") then
				local mdl = d:FindFirstAncestorOfClass("Model")
				if not (mdl and Players:GetPlayerFromCharacter(mdl)) then
					if xrayParts[d] == nil then xrayParts[d] = d.LocalTransparencyModifier end
					d.LocalTransparencyModifier = 0.65
				end
			end
		end
	else
		for p, orig in pairs(xrayParts) do if p and p.Parent then p.LocalTransparencyModifier = orig end end
		table.clear(xrayParts)
	end
end

-- Spectate & Spawn
local specLbl
local function setSpectate(target)
	local cam = workspace.CurrentCamera
	if not cam then return end
	if not target or target == lp then
		st.spectate = nil
		local _, hum = getParts(lp.Character)
		if hum then cam.CameraSubject = hum end
		if specLbl then specLbl.Text = "Viewing: Your Character" end
		return
	end
	local _, hum = getParts(target.Character)
	if hum then
		st.spectate, cam.CameraSubject = target, hum
		if specLbl then specLbl.Text = "Spectating: " .. target.DisplayName end
	else
		notify(target.DisplayName .. " has no active character", T.Yellow)
	end
end

local function tpSpawn()
	local char, _, root = getParts(lp.Character)
	if not char or not root then return end
	local cf = lp.RespawnLocation and lp.RespawnLocation.CFrame
	if not cf then
		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("SpawnLocation") and d.Enabled and (d.Neutral or d.TeamColor == lp.TeamColor) then
				cf = d.CFrame break
			end
		end
	end
	root.AssemblyLinearVelocity = Vector3.zero
	char:PivotTo((cf or CFrame.new(0, 10, 0)) + Vector3.new(0, 4.5, 0))
	notify("Teleported to Spawn", T.Green)
end

local function resetAll()
	st.flight, st.infJump, st.sprint, st.clickTp, st.freeze, st.lowGrav, st.fullbright, st.unlockZoom =
		false, false, false, false, false, false, false, false
	stopFlight() setNoclip(false) setNpcEsp(false) setPlrEsp(false) setXRay(false) setSpectate(nil)
	st.ws, st.jp, st.flightSpd, st.fov = DEF.WS, DEF.JP, DEF.FS, DEF.FOV
	workspace.Gravity, lp.CameraMaxZoomDistance = DEF.Grav, DEF.MaxZoom
	Lighting.ClockTime, Lighting.Brightness, Lighting.FogEnd, Lighting.GlobalShadows, Lighting.Ambient, Lighting.OutdoorAmbient =
		DEF.Time, DEF.Bright, DEF.Fog, DEF.Shadows, DEF.Amb, DEF.OutAmb
	if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = DEF.FOV end
	applyMoveStats()
	for _, fn in ipairs(resets) do fn() end
	updateActiveCount()
	notify("All NEBULA systems reset", T.Green)
end
quickRstBtn.MouseButton1Click:Connect(resetAll)

--==============================================================================
-- TABS & CONTROLS
--==============================================================================
local tMove = makeTab("Movement", "⚡")
local tVis  = makeTab("ESP", "👁️")
local tPlr  = makeTab("Players", "👥")
local tHack = makeTab("Hacks", "🌀")
local tWrld = makeTab("World", "🌐")

-- Movement
sec(tMove, "Aerial & Physics")
tog(tMove, "Flight Mode", "Smooth camera-relative flight without shake", "WASD/Space", function(on) st.flight = on if on then startFlight() else stopFlight() end end, true)
sld(tMove, "Flight Speed", 16, 250, DEF.FS, " st/s", function(v) st.flightSpd = v end, true)
tog(tMove, "Noclip", "Pass through walls & restore collisions on off", "NOCLIP", setNoclip, true)

sec(tMove, "Speed & Jump")
sld(tMove, "Walk Speed", 16, 200, DEF.WS, " st/s", function(v) st.ws = v applyMoveStats() end, true)
sld(tMove, "Jump Power", 50, 250, DEF.JP, " JP", function(v) st.jp = v applyMoveStats() end, true)

-- ESP
sec(tVis, "3D Wall-Through ESP")
tog(tVis, "Player 3D ESP", "Through-wall outlines, names, HP bars & distance", "ALL WALLS", setPlrEsp, true)
tog(tVis, "NPC ESP", "Purple fill + Cyan outline (TrainingTargets & workspace)", "NPC", setNpcEsp, true)
tog(tVis, "X-Ray World View", "Makes map geometry semi-transparent for inspection", "XRAY", setXRay, true)

-- Players & Spectate
sec(tPlr, "Spectate Mode")
local scard = mk("Frame", { Size = UDim2.new(1, 0, 0, 68), BackgroundColor3 = T.Card, ZIndex = 12 }, tPlr)
corner(scard, 9)
stroke(scard, T.Cyan, 1, 0.5)
specLbl = mk("TextLabel", { Position = UDim2.new(0, 10, 0, 6), Size = UDim2.new(1, -20, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamSemibold, Text = "Viewing: Your Character", TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Cyan, ZIndex = 13 }, scard)
local function sbtn(txt, x, w, col, cb)
	local b = mk("TextButton", { Position = UDim2.new(x, 8, 0, 30), Size = UDim2.new(w, -12, 0, 28), BackgroundColor3 = col, Font = Enum.Font.GothamBold, Text = txt, TextSize = 11, TextColor3 = T.Text, AutoButtonColor = false, ZIndex = 13 }, scard)
	corner(b, 6)
	b.MouseButton1Click:Connect(cb)
end
local function cycSpec(dir)
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do if p ~= lp and p.Character and p.Character:FindFirstChildOfClass("Humanoid") then table.insert(list, p) end end
	if #list == 0 then notify("No other active players", T.Yellow) return end
	local i = table.find(list, st.spectate)
	setSpectate(i and list[((i - 1 + dir) % #list) + 1] or list[1])
end
sbtn("◀ Prev", 0, 0.25, T.Bg2, function() cycSpec(-1) end)
sbtn("Next ▶", 0.25, 0.25, T.Bg2, function() cycSpec(1) end)
sbtn("Return to Self", 0.5, 0.5, T.Purple, function() setSpectate(nil) end)

sec(tPlr, "Live Player Monitor")
local monList = mk("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 12 }, tPlr)
mk("UIListLayout", { Padding = UDim.new(0, 5) }, monList)

local function addMon(p)
	if monRows[p] then return end
	local r = mk("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = T.Card, ZIndex = 12 }, monList)
	corner(r, 8)
	stroke(r, p == lp and T.Cyan or T.Purple, 1, 0.72)
	mk("TextLabel", { Position = UDim2.new(0, 10, 0, 5), Size = UDim2.new(0.5, 0, 0, 15), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, Text = p.DisplayName .. (p == lp and " (You)" or ""), TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 13 }, r)
	local hl = mk("TextLabel", { Position = UDim2.new(0, 10, 0, 23), Size = UDim2.new(0.45, 0, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.Code, Text = "HP: --", TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Green, ZIndex = 13 }, r)
	local dl = mk("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, p == lp and -10 or -82, 0.5, 0), Size = UDim2.new(0, 85, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.Code, Text = "0 st", TextSize = 10, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = T.Cyan, ZIndex = 13 }, r)
	if p ~= lp then
		local sb = mk("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.new(0, 66, 0, 24), BackgroundColor3 = T.Bg2, Font = Enum.Font.GothamSemibold, Text = "Spectate", TextSize = 10, TextColor3 = T.Text, AutoButtonColor = false, ZIndex = 13 }, r)
		corner(sb, 6)
		stroke(sb, T.Cyan, 1, 0.5)
		sb.MouseButton1Click:Connect(function() setSpectate(p) end)
	end
	monRows[p] = { r = r, hl = hl, dl = dl }
end

-- Hacks
sec(tHack, "Ability Toggles")
tog(tHack, "Infinite Jump", "Jump continuously in mid-air", "SPACE", function(on) st.infJump = on end, true)
tog(tHack, "Shift Sprint Boost", "Hold LeftShift for +35 speed boost", "L-SHIFT", function(on) st.sprint = on if not on then applyMoveStats() end end, true)
tog(tHack, "Ctrl + Click Teleport", "Hold LeftCtrl and click to teleport there", "CTRL+LMB", function(on) st.clickTp = on end, true)
tog(tHack, "Freeze Position", "Anchors your character in place mid-air or on ground", "ANCHOR", function(on) st.freeze = on applyMoveStats() end, true)

sec(tHack, "Teleports")
btn(tHack, "Teleport to Spawn", "Warps instantly to SpawnLocation", T.Cyan, tpSpawn)
btn(tHack, "Save Waypoint", "Saves your current position", T.Purple, function()
	local _, _, root = getParts(lp.Character)
	if root then st.waypoint = root.CFrame notify("Waypoint saved!", T.Purple) end
end)
btn(tHack, "Teleport to Waypoint", "Warps back to saved waypoint", T.Green, function()
	local char, _, root = getParts(lp.Character)
	if not st.waypoint then notify("Save a waypoint first", T.Yellow) return end
	if char and root then root.AssemblyLinearVelocity = Vector3.zero char:PivotTo(st.waypoint) end
end)

-- World
sec(tWrld, "Environment & Camera")
tog(tWrld, "Fullbright & No Fog", "Clears shadows, darkness & fog", "BRIGHT", function(on)
	st.fullbright = on
	if on then
		Lighting.Brightness, Lighting.FogEnd, Lighting.GlobalShadows = 2, 1e6, false
		Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromRGB(190, 190, 190), Color3.fromRGB(190, 190, 190)
	else
		Lighting.Brightness, Lighting.FogEnd, Lighting.GlobalShadows = DEF.Bright, DEF.Fog, DEF.Shadows
		Lighting.Ambient, Lighting.OutdoorAmbient = DEF.Amb, DEF.OutAmb
	end
end, true)
tog(tWrld, "Low Gravity", "Sets Workspace.Gravity to 50", "GRAV 50", function(on) st.lowGrav = on workspace.Gravity = on and 50 or DEF.Grav end, true)
tog(tWrld, "Unlock Max Camera Zoom", "Zoom camera up to 500 studs out", "ZOOM+", function(on) st.unlockZoom = on lp.CameraMaxZoomDistance = on and 500 or DEF.MaxZoom end, true)
sld(tWrld, "Camera FOV", 50, 120, DEF.FOV, "°", function(v) st.fov = v if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = v end end, true)
sld(tWrld, "Time of Day", 0, 24, math.round(DEF.Time), "h", function(v) Lighting.ClockTime = v end, true)
btn(tWrld, "Reset All Systems", "Restores every setting, ESP, physics & world default", T.Red, resetAll)

--==============================================================================
-- INPUTS, PLAYER HOOKS & LOW-LAG HEARTBEAT
--==============================================================================
UIS.JumpRequest:Connect(function()
	if st.infJump then
		local _, hum = getParts(lp.Character)
		if hum and hum:GetState() ~= Enum.HumanoidStateType.Dead then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
	end
end)

UIS.InputBegan:Connect(function(i, gp)
	if gp then return end
	if i.KeyCode == Enum.KeyCode.RightShift then
		if st.open then hideWin(true) else showWin() end
	elseif st.sprint and i.KeyCode == Enum.KeyCode.LeftShift and not st.flight then
		local _, hum = getParts(lp.Character)
		if hum then hum.WalkSpeed = st.ws + 35 end
	elseif st.clickTp and i.UserInputType == Enum.UserInputType.MouseButton1 and (UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)) then
		local char, _, root = getParts(lp.Character)
		local cam = workspace.CurrentCamera
		if char and root and cam then
			local m = UIS:GetMouseLocation()
			local ray = cam:ViewportPointToRay(m.X, m.Y)
			local rp = RaycastParams.new()
			rp.FilterType, rp.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { char }
			local hit = workspace:Raycast(ray.Origin, ray.Direction * 1500, rp)
			if hit then root.AssemblyLinearVelocity = Vector3.zero char:PivotTo(CFrame.new(hit.Position + Vector3.new(0, 3.5, 0))) end
		end
	end
end)

UIS.InputEnded:Connect(function(i)
	if st.sprint and i.KeyCode == Enum.KeyCode.LeftShift and not st.flight then
		local _, hum = getParts(lp.Character)
		if hum then hum.WalkSpeed = st.ws end
	end
end)

local function hookPlr(p)
	addMon(p)
	p.CharacterAdded:Connect(function(c)
		if p == lp then
			task.wait(0.1)
			applyMoveStats()
			if st.flight then startFlight() end
		else
			if st.plrEsp then task.spawn(addPlrEsp, p, c) end
			if st.spectate == p then task.wait(0.1) setSpectate(p) end
		end
	end)
end
for _, p in ipairs(Players:GetPlayers()) do hookPlr(p) end
Players.PlayerAdded:Connect(hookPlr)
Players.PlayerRemoving:Connect(function(p)
	if monRows[p] then monRows[p].r:Destroy() monRows[p] = nil end
	rmPlrEsp(p)
	if st.spectate == p then setSpectate(nil) notify(p.DisplayName .. " left", T.Yellow) end
end)

local t02, t05, fc = 0, 0, 0
RunService.Heartbeat:Connect(function(dt)
	fc += 1 t02 += dt t05 += dt

	if t02 >= 0.2 then
		t02 = 0
		local _, lHum, lRoot = getParts(lp.Character)

		-- Sidebar mini character card
		if st.open and lHum then
			miniStatTxt.Text = string.format("HP: %.0f/%.0f\nWS: %.0f | JP: %.0f\n%s",
				lHum.Health, lHum.MaxHealth, lHum.WalkSpeed, lHum.JumpPower,
				st.flight and "Flying" or (st.freeze and "Frozen" or "Active"))
		end

		-- Player ESP HP & distance refresh
		if st.plrEsp then
			for _, e in pairs(plrEsp) do
				if e.char and e.char.Parent and e.hum and e.hum.Health > 0 and e.part then
					local pct = math.clamp(e.hum.Health / math.max(e.hum.MaxHealth, 1), 0, 1)
					e.hpBar.Size = UDim2.new(pct, 0, 1, 0)
					e.hpBar.BackgroundColor3 = pct > 0.5 and T.Green or (pct > 0.25 and T.Yellow or T.Red)
					local d = lRoot and (lRoot.Position - e.part.Position).Magnitude or 0
					e.info.Text = string.format("%.0f st • %.0f HP", d, e.hum.Health)
				end
			end
		end

		-- Player Monitor tab refresh (only when visible)
		if st.open and pages["Players"].Visible then
			for p, r in pairs(monRows) do
				local _, h, rt = getParts(p.Character)
				if h then
					local pct = h.Health / math.max(h.MaxHealth, 1)
					r.hl.Text = string.format("HP: %.0f/%.0f", h.Health, h.MaxHealth)
					r.hl.TextColor3 = pct > 0.5 and T.Green or (pct > 0.25 and T.Yellow or T.Red)
				else
					r.hl.Text, r.hl.TextColor3 = "HP: Respawning", T.Muted
				end
				r.dl.Text = (p == lp and "0 st") or (lRoot and rt and string.format("%.0f st", (lRoot.Position - rt.Position).Magnitude) or "N/A")
			end
		end
	end

	if t05 >= 0.5 then
		local fps = math.round(fc / t05)
		fc, t05 = 0, 0
		local ping = 0
		pcall(function() ping = math.round(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
		local _, _, rt = getParts(lp.Character)
		local pos = rt and string.format("%.0f, %.0f, %.0f", rt.Position.X, rt.Position.Y, rt.Position.Z) or "N/A"
		telem.Text = string.format("FPS: %d  |  PING: %d ms  |  POS: %s  |  [RightShift] Toggle", fps, ping, pos)
	end
end)

-- Startup Animation
pickTab("Movement")
task.spawn(function()
	for _, s in ipairs({ { 0.35, "Loading NEBULA core..." }, { 0.72, "Binding Movement & ESP..." }, { 1, "Ready." } }) do
		bootMsg.Text = s[2]
		tw(loadFill, 0.2, { Size = UDim2.new(s[1], 0, 1, 0) })
		task.wait(0.22)
	end
	tw(bootBg, 0.28, { BackgroundTransparency = 1 })
	tw(bootCard, 0.24, { Size = UDim2.new(0, 350, 0, 0), BackgroundTransparency = 1 })
	for _, d in ipairs(bootCard:GetDescendants()) do
		if d:IsA("TextLabel") then tw(d, 0.16, { TextTransparency = 1 })
		elseif d:IsA("Frame") then tw(d, 0.16, { BackgroundTransparency = 1 }) end
	end
	task.wait(0.3)
	bootBg:Destroy()
	showWin()
	applyMoveStats()
end)
