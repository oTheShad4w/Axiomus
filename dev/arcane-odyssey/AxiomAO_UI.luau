local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local LP = Players.LocalPlayer
local g = getgenv()

local ACCENT = Color3.fromRGB(120, 230, 160)
local BG     = Color3.fromRGB(16, 16, 20)
local BAR    = Color3.fromRGB(22, 22, 28)
local ROW    = Color3.fromRGB(28, 28, 34)
local TXT    = Color3.fromRGB(235, 235, 240)
local OFFCOL = Color3.fromRGB(70, 70, 80)

local parent = (gethui and gethui()) or game:GetService("CoreGui")
for _, o in ipairs(parent:GetChildren()) do
	if o.Name == "AxiomAO_UI" then o:Destroy() end
end

local gui = Instance.new("ScreenGui")
gui.Name = "AxiomAO_UI"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = parent

local main = Instance.new("Frame")
main.Size = UDim2.fromOffset(300, 448)
main.Position = UDim2.fromOffset(40, 70)
main.BackgroundColor3 = BG
main.BorderSizePixel = 0
main.Active = true
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 34)
title.BackgroundColor3 = BAR
title.BorderSizePixel = 0
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.TextColor3 = ACCENT
title.Text = "AxiomHUB · Arcane Odyssey"
title.Parent = main
Instance.new("UICorner", title).CornerRadius = UDim.new(0, 10)

do
	local dragging, startPos, startMain
	title.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = true; startPos = i.Position; startMain = main.Position
		end
	end)
	title.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
	end)
	UIS.InputChanged:Connect(function(i)
		if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
			local d = i.Position - startPos
			main.Position = UDim2.new(startMain.X.Scale, startMain.X.Offset + d.X, startMain.Y.Scale, startMain.Y.Offset + d.Y)
		end
	end)
end

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, -12, 1, -44)
scroll.Position = UDim2.fromOffset(6, 38)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 4
scroll.ScrollBarImageColor3 = ACCENT
scroll.CanvasSize = UDim2.new()
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.Parent = main
local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 5)
list.Parent = scroll

local toggles = {}

local function header(t)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, 0, 0, 22)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextSize = 12
	l.TextColor3 = Color3.fromRGB(150, 150, 165)
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Text = string.upper(t)
	l.Parent = scroll
end

local function toggleRow(label, flag)
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, 0, 0, 30); f.BackgroundColor3 = ROW; f.BorderSizePixel = 0; f.Parent = scroll
	Instance.new("UICorner", f).CornerRadius = UDim.new(0, 6)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, -62, 1, 0); l.Position = UDim2.fromOffset(10, 0); l.BackgroundTransparency = 1
	l.Font = Enum.Font.Gotham; l.TextSize = 13; l.TextColor3 = TXT; l.TextXAlignment = Enum.TextXAlignment.Left
	l.Text = label; l.Parent = f
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(42, 20); b.Position = UDim2.new(1, -50, 0.5, -10); b.BorderSizePixel = 0; b.Text = ""; b.AutoButtonColor = false; b.Parent = f
	Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
	local knob = Instance.new("Frame")
	knob.Size = UDim2.fromOffset(16, 16); knob.BorderSizePixel = 0; knob.BackgroundColor3 = Color3.new(1, 1, 1); knob.Parent = b
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)
	local function render()
		local on = g[flag] and true or false
		b.BackgroundColor3 = on and ACCENT or OFFCOL
		knob.Position = on and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)
	end
	b.MouseButton1Click:Connect(function() g[flag] = not g[flag]; render() end)
	render()
	toggles[#toggles + 1] = render
end

local function numRow(label, flag, default, clampfn)
	if type(g[flag]) ~= "number" then g[flag] = default end
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, 0, 0, 30); f.BackgroundColor3 = ROW; f.BorderSizePixel = 0; f.Parent = scroll
	Instance.new("UICorner", f).CornerRadius = UDim.new(0, 6)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, -82, 1, 0); l.Position = UDim2.fromOffset(10, 0); l.BackgroundTransparency = 1
	l.Font = Enum.Font.Gotham; l.TextSize = 13; l.TextColor3 = TXT; l.TextXAlignment = Enum.TextXAlignment.Left
	l.Text = label; l.Parent = f
	local box = Instance.new("TextBox")
	box.Size = UDim2.fromOffset(66, 22); box.Position = UDim2.new(1, -74, 0.5, -11); box.BackgroundColor3 = Color3.fromRGB(44, 44, 52); box.BorderSizePixel = 0
	box.Font = Enum.Font.GothamBold; box.TextSize = 13; box.TextColor3 = ACCENT; box.ClearTextOnFocus = false; box.Text = tostring(g[flag]); box.Parent = f
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 5)
	box.FocusLost:Connect(function()
		local n = tonumber((tostring(box.Text):gsub("[^%d%.]", "")))
		if n then g[flag] = clampfn and clampfn(n) or n end
		box.Text = tostring(g[flag])
	end)
end

local function btnRow(label, fnName, col)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 30); b.BackgroundColor3 = col or Color3.fromRGB(44, 44, 52); b.BorderSizePixel = 0
	b.Font = Enum.Font.GothamBold; b.TextSize = 13; b.TextColor3 = TXT; b.Text = label; b.AutoButtonColor = true; b.Parent = scroll
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
	b.MouseButton1Click:Connect(function()
		local fn = g[fnName]
		if type(fn) == "function" then task.spawn(function() pcall(fn) end) end
	end)
end

header("Combat")
numRow("Damage Multiplier", "AxiomAO_dmgMult", 1, function(n) return math.clamp(math.floor(n + 0.5), 1, 100) end)
toggleRow("God Mode", "AxiomAO_godmode")
toggleRow("Boat Kill", "AxiomAO_boatkill")
numRow("Boat Kill Mult", "AxiomAO_boatkillMult", 15, function(n) return math.clamp(math.floor(n + 0.5), 1, 50) end)

header("Survival")
toggleRow("No Fall Damage", "AxiomAO_nofall")
toggleRow("No Stamina Drain", "AxiomAO_nostam")

header("Boat")
toggleRow("Boat Speed", "AxiomAO_boat_speed")
numRow("Boat Speed x", "AxiomAO_boat_speedMul", 2.5)
toggleRow("Boat Rotation", "AxiomAO_boat_turn")

header("ESP")
toggleRow("ESP", "AxiomAO_ESP_on")
toggleRow("  Players", "AxiomAO_ESP_players")
toggleRow("  Enemies", "AxiomAO_ESP_enemies")
toggleRow("Chest ESP", "AxiomAO_Chest_on")
numRow("ESP Range", "AxiomAO_MAXD", 4000, function(n) return math.clamp(math.floor(n), 100, 100000) end)

header("Movement / Loot")
btnRow("TP to Quest", "AxiomAO_TPQuest")
btnRow("Fly to Nearest Chest", "AxiomAO_FlyToNearestChest")
btnRow("Stop Fly", "AxiomAO_StopFly")
btnRow("Auto-Collect Chests", "AxiomAO_StartCollect", Color3.fromRGB(40, 90, 60))
btnRow("Stop Collect", "AxiomAO_StopCollect", Color3.fromRGB(90, 45, 45))
toggleRow("Anti-AFK", "AxiomAO_antiafk")

task.spawn(function()
	while gui.Parent do
		for _, r in ipairs(toggles) do pcall(r) end
		task.wait(0.5)
	end
end)

UIS.InputBegan:Connect(function(i, gpe)
	if gpe then return end
	if i.KeyCode == Enum.KeyCode.RightShift then main.Visible = not main.Visible end
end)

print("[AxiomAO] UI loaded — RightShift to show/hide.")
