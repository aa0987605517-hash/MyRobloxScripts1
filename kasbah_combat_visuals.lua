-- ========================================================
--  Kasbah: Combat, ESP & World Visuals (Linoria UI)
-- ========================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

-- 遊戲內部核心模組
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local ClientWeaponState = require(ReplicatedStorage.Shared.Logic.ClientWeaponState)
local MatchRules = require(ReplicatedStorage.Shared.Logic.MatchRules)
local Spread = require(ReplicatedStorage.Shared.Logic.Spread)
local Recoil = require(ReplicatedStorage.Shared.Logic.Recoil)
local CameraRecoil = require(ReplicatedStorage.Shared.Logic.CameraRecoil)
local ShotDirection = require(ReplicatedStorage.Shared.Logic.ShotDirection)
local WeaponController = require(LocalPlayer.PlayerScripts.Client.Controllers.Weapon)
local CameraController = require(LocalPlayer.PlayerScripts.Client.Controllers.Camera)
local MatchStateClient = require(LocalPlayer.PlayerScripts.Client.Controllers.MatchStateClient)
local VirtualInput = require(LocalPlayer.PlayerScripts.Client.Controllers.VirtualInput)

-- 載入 UE-Linoria-Lib UI Library
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/yenkgg/UE-Linoria-Lib/main/Library.lua"))()

local Window = Library:CreateWindow({
	Title = "Kasbah | Combat, ESP & World Visuals",
	Center = true,
	AutoShow = true,
	TabPadding = 8,
	MenuFadeTime = 0.2
})

local Tabs = {
	Combat = Window:AddTab("Combat"),
	Visuals = Window:AddTab("Visuals"),
	World = Window:AddTab("World Visuals"),
	Settings = Window:AddTab("Settings")
}

-- ==================== Combat 分組 ====================
local CombatGroup = Tabs.Combat:AddLeftGroupbox("Silent Aim & Accuracy")
local AutoFireGroup = Tabs.Combat:AddRightGroupbox("Auto Fire & FOV")

CombatGroup:AddToggle("SilentAim", { Text = "Enable Silent Aim", Default = true })
CombatGroup:AddToggle("NoDiffusion", { Text = "No Diffusion (Zero Spread)", Default = true })
CombatGroup:AddToggle("NoRecoil", { Text = "No Recoil (Zero Climb)", Default = true })
CombatGroup:AddDropdown("SilentAimTarget", {
	Values = { "Head", "Body" },
	Default = 1,
	Multi = false,
	Text = "Target Hitbox"
})

AutoFireGroup:AddToggle("AutoFire", { Text = "Enable Auto Fire", Default = true })
AutoFireGroup:AddDropdown("AutoFireMode", {
	Values = { "Always", "Hold Key" },
	Default = 1,
	Multi = false,
	Text = "Auto Fire Trigger Mode"
})
AutoFireGroup:AddLabel("Auto Fire Key"):AddKeyPicker("AutoFireKey", { Default = "V", Mode = "Hold", Text = "Auto Fire Key" })
AutoFireGroup:AddSlider("AutoFireDelay", { Text = "Shot Interval (s)", Default = 0.1, Min = 0.05, Max = 0.3, Rounding = 2 })
AutoFireGroup:AddToggle("TargetDummies", { Text = "Target Spawn Dummies", Default = false })
AutoFireGroup:AddToggle("WallCheck", { Text = "Wall Check (Visible Only)", Default = true })
AutoFireGroup:AddToggle("ShowFOV", { Text = "Show FOV Circle", Default = true })
	:AddColorPicker("FOVColor", { Default = Color3.fromRGB(0, 255, 128) })
AutoFireGroup:AddSlider("SilentAimFOV", { Text = "FOV Radius (px)", Default = 130, Min = 30, Max = 500, Rounding = 0 })

-- ==================== ESP UI 設定 ====================
local EspGroup = Tabs.Visuals:AddLeftGroupbox("ESP Features")
local ConfigGroup = Tabs.Visuals:AddRightGroupbox("ESP Settings")
local SkillGroup = Tabs.Visuals:AddRightGroupbox("Burst Effect")

EspGroup:AddToggle("EspEnabled", { Text = "Enable ESP", Default = true })
EspGroup:AddToggle("BoxEsp", { Text = "Box", Default = true }):AddColorPicker("BoxColor", { Default = Color3.fromRGB(255, 255, 255) })
EspGroup:AddToggle("NameEsp", { Text = "Name", Default = true }):AddColorPicker("NameColor", { Default = Color3.fromRGB(255, 255, 255) })
EspGroup:AddToggle("DistanceEsp", { Text = "Distance", Default = true }):AddColorPicker("DistanceColor", { Default = Color3.fromRGB(200, 200, 200) })
EspGroup:AddToggle("HealthEsp", { Text = "Health Bar", Default = true })
EspGroup:AddToggle("SnapLineEsp", { Text = "Snap Line", Default = false }):AddColorPicker("SnapLineColor", { Default = Color3.fromRGB(255, 80, 80) })
EspGroup:AddToggle("LookEsp", { Text = "Look Tracer", Default = true }):AddColorPicker("LookColor", { Default = Color3.fromRGB(0, 255, 170) })

ConfigGroup:AddToggle("TeamCheck", { Text = "Team Check", Default = true })
ConfigGroup:AddSlider("MaxDistance", { Text = "Max Distance", Default = 1500, Min = 100, Max = 5000, Rounding = 0 })
ConfigGroup:AddSlider("LookLength", { Text = "Look Line Length (Studs)", Default = 8, Min = 2, Max = 25, Rounding = 1 })
ConfigGroup:AddDropdown("SnapOrigin", {
	Values = { "Bottom", "Center", "Top" },
	Default = 1,
	Multi = false,
	Text = "Snap Line Origin"
})

-- ==================== 爆發特效與按鍵 ====================
SkillGroup:AddToggle("BurstEnabled", { Text = "Enable Burst", Default = true })
	:AddColorPicker("BurstColor", { Default = Color3.fromRGB(0, 200, 255) })
	:AddKeyPicker("BurstKey", { Default = "F", Mode = "Toggle", Text = "Burst Keybind" })

SkillGroup:AddButton("Trigger Burst", function()
	local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if root then
		spawnBurst(root.Position + root.CFrame.LookVector * 5)
	end
end)

function spawnBurst(position)
	if not (Toggles.BurstEnabled and Toggles.BurstEnabled.Value) then return end

	local col = Options.BurstColor and Options.BurstColor.Value or Color3.fromRGB(0, 200, 255)
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Material = Enum.Material.Neon
	part.Color = col
	part.Size = Vector3.new(1, 1, 1)
	part.CFrame = CFrame.new(position)
	part.Anchored = true
	part.CanCollide = false
	part.CastShadow = false
	part.Transparency = 0.2
	part.Parent = workspace

	local light = Instance.new("PointLight")
	light.Color = col
	light.Range = 18
	light.Brightness = 4
	light.Parent = part

	local attach = Instance.new("Attachment")
	attach.Parent = part

	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(col)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 0) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	emitter.Lifetime = NumberRange.new(0.4, 0.8)
	emitter.Speed = NumberRange.new(15, 28)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.LightEmission = 1
	emitter.Rate = 0
	emitter.Parent = attach
	emitter:Emit(35)

	local info = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(part, info, { Size = Vector3.new(18, 18, 18), Transparency = 1 }):Play()
	TweenService:Create(light, info, { Brightness = 0 }):Play()
	Debris:AddItem(part, 1)
end

-- ==================== 天空與環境視覺效果 ====================
local SkyGroup = Tabs.World:AddLeftGroupbox("Sky & Atmosphere")
local LightGroup = Tabs.World:AddRightGroupbox("Lighting & PostFX")

local customSky = Lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky")
customSky.Name = "CustomWorldSky"
customSky.Parent = Lighting

local customAtmo = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
customAtmo.Name = "CustomWorldAtmosphere"
customAtmo.Parent = Lighting

local bloom = Lighting:FindFirstChild("CustomWorldBloom") or Instance.new("BloomEffect")
bloom.Name = "CustomWorldBloom"
bloom.Parent = Lighting

local colorCorr = Lighting:FindFirstChild("CustomWorldColorCorrection") or Instance.new("ColorCorrectionEffect")
colorCorr.Name = "CustomWorldColorCorrection"
colorCorr.Parent = Lighting

local origLighting = {
	ClockTime = Lighting.ClockTime,
	ExposureCompensation = Lighting.ExposureCompensation,
	FogEnd = Lighting.FogEnd,
	Density = customAtmo.Density,
	Haze = customAtmo.Haze,
	AtmoColor = customAtmo.Color,
	StarCount = customSky.StarCount,
	SunAngularSize = customSky.SunAngularSize
}

SkyGroup:AddToggle("WorldVisualsEnabled", { Text = "Enable World Visuals", Default = true })

SkyGroup:AddDropdown("SkyPreset", {
	Values = { "Default", "Clear Day", "Golden Sunset", "Midnight Stars", "Cyber Neon" },
	Default = 1,
	Multi = false,
	Text = "Sky & Mood Preset"
})

SkyGroup:AddSlider("StarCount", { Text = "Star Count", Default = 3000, Min = 0, Max = 5000, Rounding = 0 })
SkyGroup:AddSlider("SunSize", { Text = "Sun Size (deg)", Default = 11, Min = 1, Max = 40, Rounding = 1 })

SkyGroup:AddToggle("AtmoEnabled", { Text = "Custom Atmosphere", Default = true })
	:AddColorPicker("AtmoColor", { Default = Color3.fromRGB(199, 170, 107) })

SkyGroup:AddSlider("AtmoDensity", { Text = "Fog / Haze Density", Default = 0.25, Min = 0, Max = 1, Rounding = 2 })
SkyGroup:AddSlider("AtmoGlare", { Text = "Atmo Glare", Default = 0.2, Min = 0, Max = 10, Rounding = 1 })

LightGroup:AddSlider("ClockTime", { Text = "Time of Day", Default = Lighting.ClockTime, Min = 0, Max = 24, Rounding = 2 })
LightGroup:AddSlider("Exposure", { Text = "Exposure", Default = Lighting.ExposureCompensation, Min = -3, Max = 3, Rounding = 2 })

LightGroup:AddToggle("BloomEnabled", { Text = "Bloom Glow", Default = true })
LightGroup:AddSlider("BloomIntensity", { Text = "Bloom Intensity", Default = 0.6, Min = 0, Max = 3, Rounding = 2 })

LightGroup:AddToggle("TintEnabled", { Text = "Screen Tint", Default = false })
	:AddColorPicker("TintColor", { Default = Color3.fromRGB(255, 255, 255) })
LightGroup:AddSlider("Saturation", { Text = "Saturation", Default = 0, Min = -1, Max = 1, Rounding = 2 })

LightGroup:AddButton("Reset Lighting", function()
	Lighting.ClockTime = origLighting.ClockTime
	Lighting.ExposureCompensation = origLighting.ExposureCompensation
	customSky.StarCount = origLighting.StarCount
	customSky.SunAngularSize = origLighting.SunAngularSize
	customAtmo.Density = origLighting.Density
	customAtmo.Haze = origLighting.Haze
	customAtmo.Color = origLighting.AtmoColor
	bloom.Enabled = false
	colorCorr.Enabled = false
	colorCorr.TintColor = Color3.new(1, 1, 1)
	colorCorr.Saturation = 0
end)

local function applySkyPreset(presetName)
	if presetName == "Clear Day" then
		Lighting.ClockTime = 14
		customAtmo.Density = 0.12
		customAtmo.Haze = 0.5
		customAtmo.Color = Color3.fromRGB(185, 215, 255)
		colorCorr.TintColor = Color3.fromRGB(255, 252, 245)
	elseif presetName == "Golden Sunset" then
		Lighting.ClockTime = 18.2
		customAtmo.Density = 0.35
		customAtmo.Haze = 2.2
		customAtmo.Color = Color3.fromRGB(255, 145, 85)
		colorCorr.TintColor = Color3.fromRGB(255, 195, 155)
	elseif presetName == "Midnight Stars" then
		Lighting.ClockTime = 0.5
		customAtmo.Density = 0.2
		customAtmo.Haze = 0.3
		customAtmo.Color = Color3.fromRGB(35, 50, 95)
		customSky.StarCount = 5000
		colorCorr.TintColor = Color3.fromRGB(165, 190, 255)
	elseif presetName == "Cyber Neon" then
		Lighting.ClockTime = 21.5
		customAtmo.Density = 0.32
		customAtmo.Haze = 1.5
		customAtmo.Color = Color3.fromRGB(120, 65, 220)
		bloom.Enabled = true
		bloom.Intensity = 1.4
		colorCorr.TintColor = Color3.fromRGB(235, 185, 255)
	end
end

Options.SkyPreset:OnChanged(function(val)
	if Toggles.WorldVisualsEnabled and Toggles.WorldVisualsEnabled.Value then
		applySkyPreset(val)
	end
end)

-- ==================== Menu 與按鍵設定 ====================
local MenuGroup = Tabs.Settings:AddLeftGroupbox("Menu")
MenuGroup:AddLabel("Menu Keybind"):AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu Keybind" })
MenuGroup:AddButton("Unload Script", function()
	Library:Unload()
end)

Library.ToggleKeybind = Options.MenuKeybind

Options.BurstKey:OnClick(function()
	local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if root then
		spawnBurst(root.Position + root.CFrame.LookVector * 5)
	end
end)

-- ==================== Combat: 零擴散 & 零後座力 Hook ====================

local fovCircle = Drawing.new("Circle")
fovCircle.Thickness = 1.5
fovCircle.Color = Color3.fromRGB(0, 255, 128)
fovCircle.Filled = false
fovCircle.Transparency = 0.7
fovCircle.NumSides = 64
fovCircle.Radius = 130
fovCircle.Visible = false

-- 1. 客戶端零擴散 (No Diffusion)
if not getgenv()._OriginalTotalError then
	getgenv()._OriginalTotalError = Spread.totalError
end
if not getgenv()._OriginalShotBloom then
	getgenv()._OriginalShotBloom = Spread.shotBloom
end

Spread.totalError = function(stats, band, crouch, bloom)
	if Toggles.NoDiffusion and Toggles.NoDiffusion.Value then return 0, 0 end
	return getgenv()._OriginalTotalError(stats, band, crouch, bloom)
end

Spread.shotBloom = function(stats, bloom, shotInBurst)
	if Toggles.NoDiffusion and Toggles.NoDiffusion.Value then return 0, 0 end
	return getgenv()._OriginalShotBloom(stats, bloom, shotInBurst)
end

-- 2. 客戶端相機零後座力 (No Recoil) - 消除視角上跳與槍口晃動
if not getgenv()._OriginalAddRecoil then
	getgenv()._OriginalAddRecoil = CameraController.addRecoil
end
CameraController.addRecoil = function(...)
	if Toggles.NoRecoil and Toggles.NoRecoil.Value then
		return
	end
	return getgenv()._OriginalAddRecoil(...)
end

if not getgenv()._OriginalCameraKick then
	getgenv()._OriginalCameraKick = CameraRecoil.kick
end
CameraRecoil.kick = function(...)
	if Toggles.NoRecoil and Toggles.NoRecoil.Value then
		return nil
	end
	return getgenv()._OriginalCameraKick(...)
end

if not getgenv()._OriginalRecoilOffset then
	getgenv()._OriginalRecoilOffset = Recoil.offset
end
Recoil.offset = function(...)
	if Toggles.NoRecoil and Toggles.NoRecoil.Value then
		return 0, 0
	end
	return getgenv()._OriginalRecoilOffset(...)
end

-- 數學計算輔助
local function vecDot(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
local function vecCross(a, b)
	return Vector3.new(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X)
end

local function isValidUnit(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and math.abs(v.Magnitude - 1) < 0.05
end

local function getMovementBand(char)
	if not char then return "Still", false end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	local vel = hrp and hrp.AssemblyLinearVelocity or Vector3.zero
	local onGround = hum and (hum.FloorMaterial ~= Enum.Material.Air) or false
	local horizSpeed = math.sqrt(vel.X * vel.X + vel.Z * vel.Z)
	local isWalking = char:GetAttribute("Walking") == true
	local isCrouching = char:GetAttribute("Crouching") == true
	return Spread.band(horizSpeed, onGround, isWalking, false, nil), isCrouching
end

local function isVisible(origin, targetPos, char)
	if not (Toggles.WallCheck and Toggles.WallCheck.Value) then
		return true
	end
	local dir = targetPos - origin
	local dist = dir.Magnitude
	if dist < 0.1 then return true end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { LocalPlayer.Character, workspace.CurrentCamera }
	params.RespectCanCollide = true

	local hit = workspace:Raycast(origin, dir.Unit * dist, params)
	if not hit then return true end
	if char and hit.Instance:IsDescendantOf(char) then return true end
	if hit.Distance >= dist - 2 then return true end
	return false
end

local function getTargetPos(character, targetZone)
	if targetZone == "Head" then
		local head = character:FindFirstChild("Head")
		if head then return head.Position end
	end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if hrp then
		return targetZone == "Head" and (hrp.Position + Vector3.new(0, 1.8, 0)) or hrp.Position
	end
	return nil
end

local function findBestCombatTarget(origin, camera)
	if not (Toggles.SilentAim and Toggles.SilentAim.Value) then return nil end
	local myTeam = LocalPlayer.Team
	local screenCenter = camera.ViewportSize / 2
	local bestPoint = nil
	local bestScreenDist = math.huge
	local targetZone = Options.SilentAimTarget and Options.SilentAimTarget.Value or "Head"
	local fovLimit = Options.SilentAimFOV and Options.SilentAimFOV.Value or 130

	local candidates = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer and p.Character and (myTeam == nil or p.Team ~= myTeam) then
			table.insert(candidates, p.Character)
		end
	end

	-- 僅在玩家開啟 TargetDummies 時才鎖定假人，防止在重生點對著木樁狂射
	if Toggles.TargetDummies and Toggles.TargetDummies.Value then
		local Dummies = workspace:FindFirstChild("Dummies")
		if Dummies then
			local mySide = myTeam and myTeam.Name or nil
			for _, dummy in ipairs(Dummies:GetChildren()) do
				if dummy:IsA("Model") and dummy:GetAttribute("Side") ~= mySide then
					table.insert(candidates, dummy)
				end
			end
		end
	end

	for _, character in ipairs(candidates) do
		local hum = character:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			local tPos = getTargetPos(character, targetZone)
			if tPos then
				local screenPos, onScreen = camera:WorldToViewportPoint(tPos)
				if onScreen and screenPos.Z > 0 then
					local screenDist = (Vector2.new(screenPos.X, screenPos.Y) - screenCenter).Magnitude
					if screenDist <= fovLimit and isVisible(origin, tPos, character) then
						if screenDist < bestScreenDist then
							bestScreenDist = screenDist
							bestPoint = tPos
						end
					end
				end
			end
		end
	end

	return bestPoint
end

-- Hook 服務端發射封包（Silent Aim 重定向 + 散佈/後座力逆運算補償）
local mt = getrawmetatable(game)
if isfunctionhooked and isfunctionhooked(mt.__namecall) then
	restorefunction(mt.__namecall)
end

local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
	local method = getnamecallmethod()

	if method == "FireServer" and self.Name == "Fire" then
		local payload = ...
		if type(payload) == "table" and payload.aimDir and payload.weaponId then
			pcall(function()
				local camera = workspace.CurrentCamera
				local origin = payload.origin
				local char = LocalPlayer.Character
				local weapon = WeaponConfig.get(payload.weaponId)

				if weapon and char then
					local targetPoint = findBestCombatTarget(origin, camera)
					if targetPoint and (Toggles.SilentAim and Toggles.SilentAim.Value) then
						local dir = targetPoint - origin
						if dir.Magnitude > 0.01 then
							payload.aimDir = dir.Unit
						end
					end

					if Toggles.NoDiffusion and Toggles.NoDiffusion.Value then
						local altFire = payload.alt and weapon.altFire or nil
						local aiming = payload.aiming == true
						local band, crouching = getMovementBand(char)
						local st = WeaponController.state()
						local bloom = st and st.bloom or 0
						local seed = st and st.seed or 0
						local shotIndex = st and st.shotIndex or 0
						local stabilityBase = (st and st.stability and st.stability.base) or 0
						local burstStart = (st and st.stability and st.stability.burstStart) or 0

						local stats = Spread.statsFor(weapon, altFire, aiming)
						local sMin, sMax = getgenv()._OriginalTotalError(stats, altFire and "Still" or band, crouching, bloom)
						local pitch, yaw = getgenv()._OriginalRecoilOffset(weapon.recoil, stabilityBase, seed, burstStart)

						if Toggles.NoRecoil and Toggles.NoRecoil.Value then
							pitch = 0
							yaw = 0
						end

						local targetDir = payload.aimDir.Unit
						local currentAim = targetDir
						for iter = 1, 5 do
							local simBullet = ShotDirection.compute(currentAim, pitch, yaw, sMin, sMax, 1, seed, shotIndex)[1]
							if simBullet then
								local cross = vecCross(simBullet, targetDir)
								local crossMag = math.sqrt(cross.X * cross.X + cross.Y * cross.Y + cross.Z * cross.Z)
								if crossMag < 1e-6 then break end
								local dot = math.clamp(vecDot(simBullet, targetDir), -1, 1)
								local rot = CFrame.fromAxisAngle(cross / crossMag, math.acos(dot))
								local nextAim = (rot * currentAim).Unit
								if isValidUnit(nextAim) then
									currentAim = nextAim
								else
									break
								end
							end
						end

						if isValidUnit(currentAim) then
							payload.aimDir = currentAim
						end
					end
				end
			end)
		end
	end

	setnamecallmethod(method)
	return oldNamecall(self, ...)
end))

-- ==================== Auto Fire 智慧節奏扳機循環 ====================
local lastAutoFireTime = 0
local autoFireConnection

autoFireConnection = RunService.Heartbeat:Connect(function()
	if Library.Unloaded then
		autoFireConnection:Disconnect()
		if fovCircle then fovCircle:Remove() end
		return
	end

	-- 更新 FOV 圓圈狀態
	if fovCircle then
		local showFov = Toggles.ShowFOV and Toggles.ShowFOV.Value and Toggles.SilentAim and Toggles.SilentAim.Value
		fovCircle.Visible = showFov
		fovCircle.Radius = Options.SilentAimFOV and Options.SilentAimFOV.Value or 130
		fovCircle.Position = Camera.ViewportSize / 2
		if Options.FOVColor then
			fovCircle.Color = Options.FOVColor.Value
		end
	end

	-- Auto Fire 主控開關檢測
	if not (Toggles.AutoFire and Toggles.AutoFire.Value and Toggles.SilentAim and Toggles.SilentAim.Value) then
		return
	end

	-- 模式檢測 (Always 或 Hold Key)
	local mode = Options.AutoFireMode and Options.AutoFireMode.Value or "Always"
	if mode == "Hold Key" then
		if not (Options.AutoFireKey and Options.AutoFireKey:GetState()) then
			return
		end
	end

	local char = LocalPlayer.Character
	if not char then return end

	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end

	local matchState = MatchStateClient.get()
	if not MatchRules.canShoot(matchState and matchState.phase or nil) then return end

	local st = WeaponController.state()
	if not st then return end
	local equipped = ClientWeaponState.equipped(st)
	if not equipped or equipped.id == WeaponConfig.KNIFE or st.equippedSlot == WeaponConfig.KNIFE_SLOT then return end

	local now = workspace:GetServerTimeNow()
	if now < st.canFireAt or now < st.nextFireAt or st.reloadingUntil > now then return end

	-- 射擊節奏控制（避免失控亂噴）
	local delaySetting = Options.AutoFireDelay and Options.AutoFireDelay.Value or 0.1
	if os.clock() - lastAutoFireTime < delaySetting then return end

	local targetPos = findBestCombatTarget(Camera.CFrame.Position, Camera)
	if targetPos then
		lastAutoFireTime = os.clock()
		-- 點按觸發單發/連發節奏，開火後立即放開，由狀態機接管
		VirtualInput.press(Enum.UserInputType.MouseButton1)
		task.delay(0.05, function()
			VirtualInput.release(Enum.UserInputType.MouseButton1)
		end)
	end
end)

-- ==================== ESP Drawing 物件池 ====================
local EspObjects = {}

local function newDrawing(className, props)
	local obj = Drawing.new(className)
	for k, v in pairs(props) do
		obj[k] = v
	end
	return obj
end

local function createPlayerEsp(player)
	if player == LocalPlayer or EspObjects[player] then return end

	EspObjects[player] = {
		BoxOutline = newDrawing("Square", { Thickness = 3, Color = Color3.new(0, 0, 0), Filled = false, Visible = false }),
		Box = newDrawing("Square", { Thickness = 1.5, Filled = false, Visible = false }),
		Name = newDrawing("Text", { Size = 14, Center = true, Outline = true, Visible = false }),
		Distance = newDrawing("Text", { Size = 13, Center = true, Outline = true, Visible = false }),
		HealthOutline = newDrawing("Square", { Thickness = 1, Color = Color3.new(0, 0, 0), Filled = true, Visible = false }),
		HealthBar = newDrawing("Square", { Thickness = 1, Filled = true, Visible = false }),
		SnapLine = newDrawing("Line", { Thickness = 1.5, Visible = false }),
		LookLine = newDrawing("Line", { Thickness = 1.5, Visible = false })
	}
end

local function hidePlayerEsp(data)
	for _, drawingObj in pairs(data) do
		drawingObj.Visible = false
	end
end

local function removePlayerEsp(player)
	local data = EspObjects[player]
	if not data then return end
	for _, drawingObj in pairs(data) do
		drawingObj:Remove()
	end
	EspObjects[player] = nil
end

for _, player in ipairs(Players:GetPlayers()) do
	createPlayerEsp(player)
end
Players.PlayerAdded:Connect(createPlayerEsp)
Players.PlayerRemoving:Connect(removePlayerEsp)

local function getSnapOrigin()
	local viewportSize = Camera.ViewportSize
	local originMode = Options.SnapOrigin and Options.SnapOrigin.Value or "Bottom"
	if originMode == "Center" then
		return Vector2.new(viewportSize.X / 2, viewportSize.Y / 2)
	elseif originMode == "Top" then
		return Vector2.new(viewportSize.X / 2, 0)
	else
		return Vector2.new(viewportSize.X / 2, viewportSize.Y)
	end
end

-- ==================== 主渲染迴圈 ====================
local renderConnection
renderConnection = RunService.RenderStepped:Connect(function()
	if Library.Unloaded then
		renderConnection:Disconnect()
		for player in pairs(EspObjects) do
			removePlayerEsp(player)
		end
		return
	end

	-- 更新天空與環境光影
	if Toggles.WorldVisualsEnabled and Toggles.WorldVisualsEnabled.Value then
		Lighting.ClockTime = Options.ClockTime and Options.ClockTime.Value or Lighting.ClockTime
		Lighting.ExposureCompensation = Options.Exposure and Options.Exposure.Value or 0
		customSky.StarCount = Options.StarCount and Options.StarCount.Value or 3000
		customSky.SunAngularSize = Options.SunSize and Options.SunSize.Value or 11

		local atmoOn = Toggles.AtmoEnabled and Toggles.AtmoEnabled.Value
		customAtmo.Density = atmoOn and (Options.AtmoDensity and Options.AtmoDensity.Value or 0.25) or 0
		customAtmo.Glare = atmoOn and (Options.AtmoGlare and Options.AtmoGlare.Value or 0.2) or 0
		if atmoOn and Options.AtmoColor then
			customAtmo.Color = Options.AtmoColor.Value
		end

		bloom.Enabled = Toggles.BloomEnabled and Toggles.BloomEnabled.Value or false
		bloom.Intensity = Options.BloomIntensity and Options.BloomIntensity.Value or 0.6

		local tintOn = Toggles.TintEnabled and Toggles.TintEnabled.Value
		local satVal = Options.Saturation and Options.Saturation.Value or 0
		colorCorr.Enabled = tintOn or math.abs(satVal) > 0.01
		colorCorr.TintColor = tintOn and (Options.TintColor and Options.TintColor.Value or Color3.new(1, 1, 1)) or Color3.new(1, 1, 1)
		colorCorr.Saturation = satVal
	end

	-- 更新 2D ESP
	local masterEnabled = Toggles.EspEnabled and Toggles.EspEnabled.Value
	local localRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	local snapFrom = getSnapOrigin()
	local maxDist = Options.MaxDistance and Options.MaxDistance.Value or 1500
	local lookLen = Options.LookLength and Options.LookLength.Value or 8

	for player, data in pairs(EspObjects) do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local head = character and character:FindFirstChild("Head")

		local teamPass = not (Toggles.TeamCheck and Toggles.TeamCheck.Value and player.Team == LocalPlayer.Team)

		if not masterEnabled or not teamPass or not character or not humanoid or not root or humanoid.Health <= 0 then
			hidePlayerEsp(data)
			continue
		end

		local distStuds = localRoot and (root.Position - localRoot.Position).Magnitude or (Camera.CFrame.Position - root.Position).Magnitude
		if distStuds > maxDist then
			hidePlayerEsp(data)
			continue
		end

		local rootPos, onScreen = Camera:WorldToViewportPoint(root.Position)
		if not onScreen or rootPos.Z <= 0 then
			hidePlayerEsp(data)
			continue
		end

		local topWorld = root.Position + Vector3.new(0, 3.1, 0)
		local bottomWorld = root.Position - Vector3.new(0, 3.5, 0)
		local topScreen = Camera:WorldToViewportPoint(topWorld)
		local bottomScreen = Camera:WorldToViewportPoint(bottomWorld)

		local height = math.max(12, math.abs(bottomScreen.Y - topScreen.Y))
		local width = height * 0.58
		local boxX = rootPos.X - width / 2
		local boxY = topScreen.Y

		if Toggles.BoxEsp and Toggles.BoxEsp.Value then
			local boxCol = Options.BoxColor and Options.BoxColor.Value or Color3.new(1, 1, 1)
			data.BoxOutline.Size = Vector2.new(width, height)
			data.BoxOutline.Position = Vector2.new(boxX, boxY)
			data.BoxOutline.Visible = true

			data.Box.Size = Vector2.new(width, height)
			data.Box.Position = Vector2.new(boxX, boxY)
			data.Box.Color = boxCol
			data.Box.Visible = true
		else
			data.Box.Visible = false
			data.BoxOutline.Visible = false
		end

		if Toggles.NameEsp and Toggles.NameEsp.Value then
			data.Name.Text = player.DisplayName
			data.Name.Position = Vector2.new(rootPos.X, boxY - 17)
			data.Name.Color = Options.NameColor and Options.NameColor.Value or Color3.new(1, 1, 1)
			data.Name.Visible = true
		else
			data.Name.Visible = false
		end

		if Toggles.DistanceEsp and Toggles.DistanceEsp.Value then
			data.Distance.Text = string.format("[%d m]", math.floor(distStuds))
			data.Distance.Position = Vector2.new(rootPos.X, boxY + height + 3)
			data.Distance.Color = Options.DistanceColor and Options.DistanceColor.Value or Color3.new(0.8, 0.8, 0.8)
			data.Distance.Visible = true
		else
			data.Distance.Visible = false
		end

		if Toggles.HealthEsp and Toggles.HealthEsp.Value and humanoid.MaxHealth > 0 then
			local hpRatio = math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1)
			local barWidth = 4
			local barX = boxX - barWidth - 4

			data.HealthOutline.Size = Vector2.new(barWidth + 2, height + 2)
			data.HealthOutline.Position = Vector2.new(barX - 1, boxY - 1)
			data.HealthOutline.Visible = true

			local fillHeight = height * hpRatio
			data.HealthBar.Size = Vector2.new(barWidth, fillHeight)
			data.HealthBar.Position = Vector2.new(barX, boxY + (height - fillHeight))
			data.HealthBar.Color = Color3.fromRGB(255 * (1 - hpRatio), 255 * hpRatio, 50)
			data.HealthBar.Visible = true
		else
			data.HealthBar.Visible = false
			data.HealthOutline.Visible = false
		end

		if Toggles.SnapLineEsp and Toggles.SnapLineEsp.Value then
			data.SnapLine.From = snapFrom
			data.SnapLine.To = Vector2.new(rootPos.X, boxY + height)
			data.SnapLine.Color = Options.SnapLineColor and Options.SnapLineColor.Value or Color3.new(1, 0.3, 0.3)
			data.SnapLine.Visible = true
		else
			data.SnapLine.Visible = false
		end

		if Toggles.LookEsp and Toggles.LookEsp.Value and head then
			local lookStart, startVis = Camera:WorldToViewportPoint(head.Position)
			local lookEndWorld = head.Position + head.CFrame.LookVector * lookLen
			local lookEnd, endVis = Camera:WorldToViewportPoint(lookEndWorld)

			if startVis and endVis and lookStart.Z > 0 and lookEnd.Z > 0 then
				data.LookLine.From = Vector2.new(lookStart.X, lookStart.Y)
				data.LookLine.To = Vector2.new(lookEnd.X, lookEnd.Y)
				data.LookLine.Color = Options.LookColor and Options.LookColor.Value or Color3.fromRGB(0, 255, 170)
				data.LookLine.Visible = true
			else
				data.LookLine.Visible = false
			end
		else
			data.LookLine.Visible = false
		end
	end
end)
