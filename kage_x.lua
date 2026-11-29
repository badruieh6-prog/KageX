-- KAGE X // DELTA SAFE VERSION
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Stats = game:GetService("Stats")

local lp = Players.LocalPlayer
local pGui = lp:WaitForChild("PlayerGui")

local function getUiParent()
	local parent = nil
	pcall(function()
		if gethui then
			parent = gethui()
		end
	end)
	if not parent then
		pcall(function()
			parent = game:GetService("CoreGui")
		end)
	end
	if not parent then
		parent = pGui
	end
	return parent
end

local uiRoot = getUiParent()

pcall(function()
	if uiRoot:FindFirstChild("KageX_Hub") then
		uiRoot.KageX_Hub:Destroy()
	end
	if pGui:FindFirstChild("KageX_Hub") then
		pGui.KageX_Hub:Destroy()
	end
end)

local sg = Instance.new("ScreenGui")
sg.Name = "KageX_Hub"
sg.ResetOnSpawn = false
pcall(function()
	sg.DisplayOrder = 999999
end)

local okParent = pcall(function()
	sg.Parent = uiRoot
end)
if not okParent or not sg.Parent then
	sg.Parent = pGui
end

-- Notification Banner
local notifyFrame = Instance.new("Frame")
notifyFrame.Name = "KageNotify"
notifyFrame.Size = UDim2.new(0, 230, 0, 44)
notifyFrame.Position = UDim2.new(1, -244, 1, -58)
notifyFrame.BackgroundColor3 = Color3.fromRGB(16, 17, 22)
notifyFrame.BorderSizePixel = 0
notifyFrame.Visible = false
notifyFrame.Parent = sg

local notifyBar = Instance.new("Frame")
notifyBar.Size = UDim2.new(0, 4, 1, -10)
notifyBar.Position = UDim2.new(0, 6, 0, 5)
notifyBar.BackgroundColor3 = Color3.fromRGB(230, 45, 70)
notifyBar.BorderSizePixel = 0
notifyBar.Parent = notifyFrame

local notifyTitle = Instance.new("TextLabel")
notifyTitle.Size = UDim2.new(1, -16, 0, 16)
notifyTitle.Position = UDim2.new(0, 14, 0, 4)
notifyTitle.BackgroundTransparency = 1
notifyTitle.Text = "KAGE X"
notifyTitle.TextColor3 = Color3.fromRGB(240, 65, 88)
notifyTitle.TextSize = 11
notifyTitle.Font = Enum.Font.GothamBold
notifyTitle.TextXAlignment = Enum.TextXAlignment.Left
notifyTitle.Parent = notifyFrame

local notifyBody = Instance.new("TextLabel")
notifyBody.Size = UDim2.new(1, -16, 0, 18)
notifyBody.Position = UDim2.new(0, 14, 0, 21)
notifyBody.BackgroundTransparency = 1
notifyBody.Text = ""
notifyBody.TextColor3 = Color3.fromRGB(235, 238, 245)
notifyBody.TextSize = 10
notifyBody.Font = Enum.Font.GothamBold
notifyBody.TextXAlignment = Enum.TextXAlignment.Left
notifyBody.Parent = notifyFrame

local notifyToken = 0
local function pushNotify(msg)
	notifyToken += 1
	local currentToken = notifyToken
	notifyBody.Text = tostring(msg)
	notifyFrame.Visible = true
	task.spawn(function()
		task.wait(2.2)
		if notifyToken == currentToken then
			notifyFrame.Visible = false
		end
	end)
end

-- State
local state = {
	greySky = false,
	antiLag = false,
	lowRes = false,
	particleLite = false,
	killLights = false,
	farPlayerLod = false,
	pvpMode = false,
	autoSweep = false,
	fpsCap = 0,
	playerDist = 320,
	menuOpen = true
}

local fpsCaps = {0, 30, 60, 90}
local capIndex = 1
local lastFps = 60

local origLight = {
	GlobalShadows = Lighting.GlobalShadows,
	Brightness = Lighting.Brightness,
	Ambient = Lighting.Ambient,
	OutdoorAmbient = Lighting.OutdoorAmbient,
	FogStart = Lighting.FogStart,
	FogEnd = Lighting.FogEnd,
	FogColor = Lighting.FogColor,
	ClockTime = Lighting.ClockTime
}

local origSkyAndClouds = {}
pcall(function()
	for _, item in ipairs(Lighting:GetChildren()) do
		if item:IsA("Sky") or item:IsA("Clouds") then
			table.insert(origSkyAndClouds, item)
			item.Parent = nil
		end
	end
end)

local greySky = Instance.new("Sky")
greySky.Name = "Kage_GreySky"
greySky.SunAngularSize = 0
greySky.MoonAngularSize = 0

local skyWatchConn = nil
local descConn = nil
local lodHidden = {}

local function isCharacterPart(obj)
	for _, plr in ipairs(Players:GetPlayers()) do
		local c = plr.Character
		if c and (obj == c or obj:IsDescendantOf(c)) then
			return true
		end
	end
	local mdl = obj:FindFirstAncestorOfClass("Model")
	if mdl and mdl:FindFirstChildOfClass("Humanoid") then
		return true
	end
	return false
end

local function enforceGreySkyOnly()
	pcall(function()
		for _, v in ipairs(Lighting:GetChildren()) do
			if v ~= greySky and (v:IsA("Sky") or v:IsA("Clouds")) then
				v.Parent = nil
			end
		end
		if greySky.Parent ~= Lighting then
			greySky.Parent = Lighting
		end
		Lighting.ClockTime = 14.5
		Lighting.Brightness = 0.95
		Lighting.Ambient = Color3.fromRGB(130, 130, 130)
		Lighting.OutdoorAmbient = Color3.fromRGB(140, 140, 140)
	end)
end

local function setGreySky(enabled)
	state.greySky = enabled
	if enabled then
		enforceGreySkyOnly()
		if not skyWatchConn then
			skyWatchConn = Lighting.ChildAdded:Connect(function(child)
				if not state.greySky then return end
				task.defer(function()
					if child ~= greySky and (child:IsA("Sky") or child:IsA("Clouds")) then
						pcall(function()
							child.Parent = nil
						end)
					end
				end)
			end)
		end
	else
		if skyWatchConn then
			skyWatchConn:Disconnect()
			skyWatchConn = nil
		end
		pcall(function()
			if greySky.Parent == Lighting then greySky.Parent = nil end
			for _, old in ipairs(origSkyAndClouds) do
				if old then old.Parent = Lighting end
			end
			Lighting.GlobalShadows = origLight.GlobalShadows
			Lighting.Brightness = origLight.Brightness
			Lighting.Ambient = origLight.Ambient
			Lighting.OutdoorAmbient = origLight.OutdoorAmbient
			Lighting.FogStart = origLight.FogStart
			Lighting.FogEnd = origLight.FogEnd
			Lighting.FogColor = origLight.FogColor
			Lighting.ClockTime = origLight.ClockTime
		end)
	end
end

local function tuneTerrain()
	pcall(function()
		local ter = workspace:FindFirstChildOfClass("Terrain")
		if ter then
			ter.WaterWaveSize = 0
			ter.WaterWaveSpeed = 0
			ter.WaterReflectance = 0
			ter.WaterTransparency = state.lowRes and 0.94 or 0.88
		end
	end)
end

local function optimizeObj(obj)
	if isCharacterPart(obj) then return end
	pcall(function()
		if state.antiLag or state.lowRes then
			if obj:IsA("BasePart") then
				obj.Material = Enum.Material.SmoothPlastic
				obj.Reflectance = 0
				obj.CastShadow = false
				if state.lowRes and obj:IsA("MeshPart") then
					obj.TextureID = ""
				end
			elseif state.lowRes and (obj:IsA("Decal") or obj:IsA("Texture")) then
				obj.Transparency = 1
			end
		end

		if state.killLights or state.lowRes then
			if obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight") then
				obj.Enabled = false
			end
		end

		if state.particleLite then
			if obj:IsA("ParticleEmitter") then
				obj.Rate = math.min(obj.Rate, 1)
				obj.Lifetime = NumberRange.new(0.05, 0.15)
			elseif obj:IsA("Trail") or obj:IsA("Beam") then
				obj.Enabled = false
			end
		elseif state.antiLag or state.pvpMode or state.lowRes then
			if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("Fire") or obj:IsA("Smoke") then
				obj.Enabled = false
			end
		end
	end)
end

local function runBoostPass()
	tuneTerrain()
	local desc = workspace:GetDescendants()
	for i = 1, #desc do
		optimizeObj(desc[i])
		if i % 400 == 0 then
			task.wait()
		end
	end
end

local function syncWatcher()
	local need = state.antiLag or state.lowRes or state.particleLite or state.killLights or state.pvpMode
	if need and not descConn then
		descConn = workspace.DescendantAdded:Connect(function(item)
			task.defer(function()
				optimizeObj(item)
			end)
		end)
	elseif not need and descConn then
		descConn:Disconnect()
		descConn = nil
	end
end

local function resetFarLod()
	for item, _ in pairs(lodHidden) do
		pcall(function()
			if item and item.Parent then
				if item:IsA("BasePart") then
					item.LocalTransparencyModifier = 0
				elseif item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Beam") then
					item.Enabled = true
				end
			end
		end)
	end
	table.clear(lodHidden)
end

local function updateFarPlayers()
	if not state.farPlayerLod then
		resetFarLod()
		return
	end
	local char = lp.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= lp and plr.Character then
			local pRoot = plr.Character:FindFirstChild("HumanoidRootPart")
			if pRoot then
				local isFar = (pRoot.Position - root.Position).Magnitude > state.playerDist
				for _, d in ipairs(plr.Character:GetDescendants()) do
					pcall(function()
						if d:IsA("Accessory") then
							for _, part in ipairs(d:GetDescendants()) do
								if part:IsA("BasePart") then
									part.LocalTransparencyModifier = isFar and 1 or 0
									lodHidden[part] = isFar or nil
								end
							end
						elseif d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") then
							if isFar then
								d.Enabled = false
								lodHidden[d] = true
							elseif lodHidden[d] then
								d.Enabled = true
								lodHidden[d] = nil
							end
						end
					end)
				end
			end
		end
	end
end

local function applyFpsCap(fpsVal)
	state.fpsCap = fpsVal
	pcall(function()
		if setfpscap then
			setfpscap(fpsVal)
		elseif getgenv and getgenv().setfpscap then
			getgenv().setfpscap(fpsVal)
		end
	end)
end

local function getSpecAdvice()
	local dev = UserInputService.TouchEnabled and "Mobile" or "PC"
	local mem = "N/A"
	pcall(function()
		mem = tostring(math.floor(Stats:GetTotalMemoryUsageMb())) .. " MB"
	end)
	local tip = ""
	if lastFps < 32 then
		tip = "ثبّت 30 FPS وفعّل Low Res + Anti-Lag."
	elseif lastFps < 55 then
		tip = "جرّب 30/60 FPS مع Grey Sky و Particle Lite."
	else
		tip = "60 FPS ممتاز، و90 FPS فقط إن دعمته الشاشة."
	end
	return dev .. " | Mem: " .. mem .. " | FPS: " .. lastFps .. "\n" .. tip
end

-- UI
local toggleBtn = Instance.new("TextButton")
toggleBtn.Name = "KageToggle"
toggleBtn.Size = UDim2.new(0, 108, 0, 34)
toggleBtn.Position = UDim2.new(0, 14, 0.44, 0)
toggleBtn.BackgroundColor3 = Color3.fromRGB(15, 16, 21)
toggleBtn.TextColor3 = Color3.fromRGB(240, 55, 78)
toggleBtn.Text = "KAGE X"
toggleBtn.TextSize = 12
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.BorderSizePixel = 0
toggleBtn.Parent = sg

local frame = Instance.new("Frame")
frame.Name = "KageMain"
frame.Size = UDim2.new(0, 340, 0, 295)
frame.Position = UDim2.new(0.5, -170, 0.16, 0)
frame.BackgroundColor3 = Color3.fromRGB(13, 14, 18)
frame.BorderSizePixel = 0
frame.Parent = sg

local top = Instance.new("Frame")
top.Size = UDim2.new(1, 0, 0, 36)
top.BackgroundColor3 = Color3.fromRGB(22, 24, 31)
top.BorderSizePixel = 0
top.Parent = frame

local accent = Instance.new("Frame")
accent.Size = UDim2.new(0, 4, 1, -10)
accent.Position = UDim2.new(0, 8, 0, 5)
accent.BackgroundColor3 = Color3.fromRGB(230, 45, 70)
accent.BorderSizePixel = 0
accent.Parent = top

local title = Instance.new("TextLabel")
title.Size = UDim2.new(0.65, 0, 1, 0)
title.Position = UDim2.new(0, 18, 0, 0)
title.BackgroundTransparency = 1
title.TextColor3 = Color3.fromRGB(250, 250, 255)
title.Text = "KAGE X // FPS CORE"
title.TextSize = 12
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = top

local fpsLbl = Instance.new("TextLabel")
fpsLbl.Size = UDim2.new(0, 76, 0, 22)
fpsLbl.Position = UDim2.new(1, -86, 0.5, -11)
fpsLbl.BackgroundColor3 = Color3.fromRGB(12, 13, 17)
fpsLbl.TextColor3 = Color3.fromRGB(75, 240, 138)
fpsLbl.Text = "FPS: --"
fpsLbl.TextSize = 11
fpsLbl.Font = Enum.Font.GothamBold
fpsLbl.BorderSizePixel = 0
fpsLbl.Parent = top

local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, -16, 0, 28)
tabBar.Position = UDim2.new(0, 8, 0, 42)
tabBar.BackgroundTransparency = 1
tabBar.Parent = frame

local tabMainBtn = Instance.new("TextButton")
tabMainBtn.Size = UDim2.new(0.5, -4, 1, 0)
tabMainBtn.Position = UDim2.new(0, 0, 0, 0)
tabMainBtn.BackgroundColor3 = Color3.fromRGB(220, 42, 66)
tabMainBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
tabMainBtn.Text = "BOOST"
tabMainBtn.TextSize = 11
tabMainBtn.Font = Enum.Font.GothamBold
tabMainBtn.BorderSizePixel = 0
tabMainBtn.Parent = tabBar

local tabSysBtn = Instance.new("TextButton")
tabSysBtn.Size = UDim2.new(0.5, -4, 1, 0)
tabSysBtn.Position = UDim2.new(0.5, 4, 0, 0)
tabSysBtn.BackgroundColor3 = Color3.fromRGB(26, 28, 36)
tabSysBtn.TextColor3 = Color3.fromRGB(190, 195, 208)
tabSysBtn.Text = "SPEC & CAP"
tabSysBtn.TextSize = 11
tabSysBtn.Font = Enum.Font.GothamBold
tabSysBtn.BorderSizePixel = 0
tabSysBtn.Parent = tabBar

local page1 = Instance.new("Frame")
page1.Size = UDim2.new(1, -16, 1, -78)
page1.Position = UDim2.new(0, 8, 0, 74)
page1.BackgroundTransparency = 1
page1.Visible = true
page1.Parent = frame

local page2 = Instance.new("Frame")
page2.Size = UDim2.new(1, -16, 1, -78)
page2.Position = UDim2.new(0, 8, 0, 74)
page2.BackgroundTransparency = 1
page2.Visible = false
page2.Parent = frame

tabMainBtn.MouseButton1Click:Connect(function()
	page1.Visible = true
	page2.Visible = false
	tabMainBtn.BackgroundColor3 = Color3.fromRGB(220, 42, 66)
	tabMainBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	tabSysBtn.BackgroundColor3 = Color3.fromRGB(26, 28, 36)
	tabSysBtn.TextColor3 = Color3.fromRGB(190, 195, 208)
end)

tabSysBtn.MouseButton1Click:Connect(function()
	page1.Visible = false
	page2.Visible = true
	tabSysBtn.BackgroundColor3 = Color3.fromRGB(220, 42, 66)
	tabSysBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	tabMainBtn.BackgroundColor3 = Color3.fromRGB(26, 28, 36)
	tabMainBtn.TextColor3 = Color3.fromRGB(190, 195, 208)
end)

local function makeRowBtn(parent, txt, y, h, bg)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, h or 28)
	b.Position = UDim2.new(0, 0, 0, y)
	b.BackgroundColor3 = bg or Color3.fromRGB(25, 27, 35)
	b.TextColor3 = Color3.fromRGB(245, 246, 252)
	b.Text = txt
	b.TextSize = 11
	b.Font = Enum.Font.GothamBold
	b.BorderSizePixel = 0
	b.Parent = parent
	return b
end

local skyBtn = makeRowBtn(page1, "GREY SKY: OFF", 0, 27)
local lagBtn = makeRowBtn(page1, "ANTI-LAG MAP & SEA: OFF", 31, 27)
local lowBtn = makeRowBtn(page1, "LOW RES DETAIL: OFF", 62, 27)
local partBtn = makeRowBtn(page1, "PARTICLE LITE: OFF", 93, 27)
local lightBtn = makeRowBtn(page1, "KILL EXTRA LIGHTS: OFF", 124, 27)
local lodBtn = makeRowBtn(page1, "FAR PLAYER LOD: OFF", 155, 27)
local pvpBtn = makeRowBtn(page1, "PVP FAST MODE: OFF", 186, 27, Color3.fromRGB(36, 24, 30))

local capBtn = makeRowBtn(page2, "FPS CAP: OFF (30/60/90)", 0, 30)

local specCard = Instance.new("TextLabel")
specCard.Size = UDim2.new(1, 0, 0, 66)
specCard.Position = UDim2.new(0, 0, 0, 36)
specCard.BackgroundColor3 = Color3.fromRGB(20, 22, 29)
specCard.TextColor3 = Color3.fromRGB(225, 230, 242)
specCard.Text = "اضغط زر فحص العتاد لعرض حالة الجهاز والنصيحة"
specCard.TextSize = 10
specCard.Font = Enum.Font.GothamBold
specCard.TextWrapped = true
specCard.BorderSizePixel = 0
specCard.Parent = page2

local specBtn = makeRowBtn(page2, "INSPECT SPEC & ADVICE", 108, 30, Color3.fromRGB(185, 42, 62))
local sweepBtn = makeRowBtn(page2, "AUTO SWEEP: OFF", 144, 28)

skyBtn.MouseButton1Click:Connect(function()
	state.greySky = not state.greySky
	setGreySky(state.greySky)
	skyBtn.Text = state.greySky and "GREY SKY: ON" or "GREY SKY: OFF"
	skyBtn.BackgroundColor3 = state.greySky and Color3.fromRGB(85, 92, 108) or Color3.fromRGB(25, 27, 35)
	pushNotify(state.greySky and "تم تفعيل السماء الرمادية" or "تم إيقاف السماء الرمادية")
end)

lagBtn.MouseButton1Click:Connect(function()
	state.antiLag = not state.antiLag
	lagBtn.Text = state.antiLag and "ANTI-LAG MAP & SEA: ON" or "ANTI-LAG MAP & SEA: OFF"
	syncWatcher()
	pushNotify(state.antiLag and "جاري تبسيط الخريطة والبحر..." or "تم إيقاف Anti-Lag")
	if state.antiLag then task.spawn(runBoostPass) end
end)

lowBtn.MouseButton1Click:Connect(function()
	state.lowRes = not state.lowRes
	lowBtn.Text = state.lowRes and "LOW RES DETAIL: ON" or "LOW RES DETAIL: OFF"
	syncWatcher()
	pushNotify(state.lowRes and "تم تفعيل وضع الدقة المخففة" or "تم إيقاف Low Res")
	if state.lowRes then task.spawn(runBoostPass) end
end)

partBtn.MouseButton1Click:Connect(function()
	state.particleLite = not state.particleLite
	partBtn.Text = state.particleLite and "PARTICLE LITE: ON" or "PARTICLE LITE: OFF"
	syncWatcher()
	pushNotify(state.particleLite and "تم تخفيف كثافة الجزيئات" or "تم إيقاف Particle Lite")
	if state.particleLite then task.spawn(runBoostPass) end
end)

lightBtn.MouseButton1Click:Connect(function()
	state.killLights = not state.killLights
	lightBtn.Text = state.killLights and "KILL EXTRA LIGHTS: ON" or "KILL EXTRA LIGHTS: OFF"
	syncWatcher()
	pushNotify(state.killLights and "تم إطفاء الأضواء الإضافية" or "تمت إعادة الأضواء")
	if state.killLights then task.spawn(runBoostPass) end
end)

lodBtn.MouseButton1Click:Connect(function()
	state.farPlayerLod = not state.farPlayerLod
	lodBtn.Text = state.farPlayerLod and "FAR PLAYER LOD: ON" or "FAR PLAYER LOD: OFF"
	updateFarPlayers()
	pushNotify(state.farPlayerLod and "تم تفعيل تخفيف اللاعبين البعيدين" or "تم إيقاف Far Player LOD")
end)

pvpBtn.MouseButton1Click:Connect(function()
	state.pvpMode = not state.pvpMode
	state.antiLag = state.pvpMode
	state.killLights = state.pvpMode
	state.autoSweep = state.pvpMode
	pvpBtn.Text = state.pvpMode and "PVP FAST MODE: ON" or "PVP FAST MODE: OFF"
	lagBtn.Text = state.antiLag and "ANTI-LAG MAP & SEA: ON" or "ANTI-LAG MAP & SEA: OFF"
	lightBtn.Text = state.killLights and "KILL EXTRA LIGHTS: ON" or "KILL EXTRA LIGHTS: OFF"
	sweepBtn.Text = state.autoSweep and "AUTO SWEEP: ON" or "AUTO SWEEP: OFF"
	syncWatcher()
	pushNotify(state.pvpMode and "تم تفعيل وضع القتال السريع PVP" or "تم إيقاف وضع PVP")
	if state.pvpMode then task.spawn(runBoostPass) end
end)

capBtn.MouseButton1Click:Connect(function()
	capIndex = (capIndex % #fpsCaps) + 1
	local chosen = fpsCaps[capIndex]
	applyFpsCap(chosen)
	capBtn.Text = chosen == 0 and "FPS CAP: OFF (30/60/90)" or ("FPS CAP: " .. chosen)
	pushNotify(chosen == 0 and "تم إلغاء تثبيت FPS" or ("تم ضبط FPS على " .. chosen))
end)

specBtn.MouseButton1Click:Connect(function()
	specCard.Text = getSpecAdvice()
	pushNotify("تم تحديث فحص العتاد والنصيحة")
end)

sweepBtn.MouseButton1Click:Connect(function()
	state.autoSweep = not state.autoSweep
	sweepBtn.Text = state.autoSweep and "AUTO SWEEP: ON" or "AUTO SWEEP: OFF"
	pushNotify(state.autoSweep and "تم تشغيل التنظيف الدوري" or "تم إيقاف التنظيف الدوري")
end)

local dragging, dStart, sPos = false, nil, nil
top.InputBegan:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dStart = inp.Position
		sPos = frame.Position
		inp.Changed:Connect(function()
			if inp.UserInputState == Enum.UserInputState.End then dragging = false end
		end)
	end
end)

UserInputService.InputChanged:Connect(function(inp)
	if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
		local delta = inp.Position - dStart
		frame.Position = UDim2.new(sPos.X.Scale, sPos.X.Offset + delta.X, sPos.Y.Scale, sPos.Y.Offset + delta.Y)
	end
end)

toggleBtn.MouseButton1Click:Connect(function()
	state.menuOpen = not state.menuOpen
	frame.Visible = state.menuOpen
	toggleBtn.Text = state.menuOpen and "KAGE X" or "SHOW"
end)

task.spawn(function()
	while true do
		if state.farPlayerLod then
			updateFarPlayers()
		end
		if state.autoSweep then
			runBoostPass()
		end
		task.wait(2.5)
	end
end)

local fc, ft = 0, 0
RunService.RenderStepped:Connect(function(dt)
	fc += 1
	ft += dt
	if ft >= 0.5 then
		lastFps = math.floor(fc / ft)
		fpsLbl.Text = "FPS: " .. lastFps
		fc = 0
		ft = 0
	end
end)
