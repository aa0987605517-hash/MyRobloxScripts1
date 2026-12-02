--[[
	Monochrome Pop-Out ESP & UI (LocalScript)
	- Toggle UI: Right Shift (with pop-out animation)
	- Theme: Black & White (toggleable Dark/Light monochrome)
	- Tabs: ESP | SETTINGS (Background Transparency, Save/Overwrite, Auto-Load)
	- ESP: Box, Skeleton (R6/R15), Head ESP, Name, Distance, Health (Side Bar / Minecraft Hearts), Snap Line, Look
	- Per-feature Color Swatches + Right-Side Color Palette + Expandable Mode Drawers
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")
local HttpService = game:GetService("HttpService")

local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer

--// State & Configuration
local Config = {
	UIOpen = true,
	UIMode = "Panel", -- "Panel" | "Radial"
	ActiveTab = "HOME", -- "HOME" | "ESP" | "MOVEMENT" | "FLING" | "AURA" | "SETTINGS"
	Theme = "Dark", -- "Dark" (Black base / White accents) | "Light" (White base / Black accents)
	BgTransparency = 0, -- 0 (Opaque) to 0.90 (Translucent)
	ProfileName = "default",
	AutoLoad = false,

	Enabled = true,
	TeamCheck = false,

	Box = true,
	Skeleton = true,
	HeadEsp = true,
	Name = true,
	Distance = true,
	Health = true,
	HealthStyle = "Minecraft", -- "Bar" (Side) | "Minecraft" (Bottom Hearts)
	SnapLine = true,
	SnapOrigin = "Bottom", -- "Bottom" | "Center" | "Top"
	Look = true,

	AuraEnabled = false,
	SkyEnabled = false,
	SkyPreset = "NIGHT", -- "NIGHT" | "SUNSET" | "VOID" | "DAWN"
	TintEnabled = false,
	Fullbright = false,
	ClockTime = 14,
	NoFog = false,
	FovEnabled = false,
	FovValue = 90,
	BloomEnabled = false,
	AmbientEnabled = false,

	Colors = {
		Box = Color3.fromRGB(255, 255, 255),
		Skeleton = Color3.fromRGB(255, 255, 255),
		HeadEsp = Color3.fromRGB(255, 255, 255),
		Name = Color3.fromRGB(255, 255, 255),
		Distance = Color3.fromRGB(225, 225, 225),
		Health = Color3.fromRGB(255, 255, 255),
		SnapLine = Color3.fromRGB(255, 255, 255),
		Look = Color3.fromRGB(255, 255, 255),
		Aura = Color3.fromRGB(133, 220, 255),
		SkyTint = Color3.fromRGB(95, 135, 220),
		VisualTint = Color3.fromRGB(255, 255, 255),
		AmbientTint = Color3.fromRGB(160, 160, 220),
	},

	MaxDistance = 1500,
	LookLength = 10,
}

local MoveState = {
	Spin = false,
	SpinSpeed = 20,
	Fly = false,
	FlySpeed = 60,
	Noclip = false,
	SpeedEnabled = false,
	WalkSpeed = 32,
	JumpEnabled = false,
	JumpPower = 100,
}
local DefaultWalkSpeed = 16
local DefaultJumpPower = 50

--// Themes (Strict Black & White Monochrome)
local Themes = {
	Dark = {
		Background = Color3.fromRGB(12, 12, 12),
		Surface = Color3.fromRGB(24, 24, 24),
		SurfaceHover = Color3.fromRGB(36, 36, 36),
		SubSurface = Color3.fromRGB(18, 18, 18),
		Border = Color3.fromRGB(215, 215, 215),
		SubBorder = Color3.fromRGB(60, 60, 60),
		TextPrimary = Color3.fromRGB(205, 205, 205),
		TextSecondary = Color3.fromRGB(145, 145, 145),
		Accent = Color3.fromRGB(225, 225, 225),
		AccentText = Color3.fromRGB(10, 10, 10),
		ToggleOff = Color3.fromRGB(45, 45, 45),
		ToggleKnobOff = Color3.fromRGB(175, 175, 175),
		ToggleKnobOn = Color3.fromRGB(12, 12, 12),
	},
	Light = {
		Background = Color3.fromRGB(248, 248, 248),
		Surface = Color3.fromRGB(232, 232, 232),
		SurfaceHover = Color3.fromRGB(216, 216, 216),
		SubSurface = Color3.fromRGB(242, 242, 242),
		Border = Color3.fromRGB(18, 18, 18),
		SubBorder = Color3.fromRGB(185, 185, 185),
		TextPrimary = Color3.fromRGB(12, 12, 12),
		TextSecondary = Color3.fromRGB(95, 95, 95),
		Accent = Color3.fromRGB(15, 15, 15),
		AccentText = Color3.fromRGB(250, 250, 250),
		ToggleOff = Color3.fromRGB(195, 195, 195),
		ToggleKnobOff = Color3.fromRGB(250, 250, 250),
		ToggleKnobOn = Color3.fromRGB(250, 250, 250),
	},
}

--// Config Persistence (File API with Studio Attribute Fallback)
local CONFIG_DIR = "MonochromeEsp"
local META_PATH = CONFIG_DIR .. "/meta.json"
local SAVE_KEYS = {
	"UIMode",
	"Theme",
	"BgTransparency",
	"Enabled",
	"TeamCheck",
	"Box",
	"Skeleton",
	"HeadEsp",
	"Name",
	"Distance",
	"Health",
	"HealthStyle",
	"SnapLine",
	"SnapOrigin",
	"Look",
	"AuraEnabled",
	"SkyEnabled",
	"SkyPreset",
	"TintEnabled",
	"Fullbright",
	"ClockTime",
	"NoFog",
	"FovEnabled",
	"FovValue",
	"BloomEnabled",
	"AmbientEnabled",
}

local hasFileApi = (type(writefile) == "function") and (type(readfile) == "function")

local function getMemStore()
	local g = (type(getgenv) == "function" and getgenv()) or _G
	if type(g._MonochromeEspStore) ~= "table" then
		g._MonochromeEspStore = {}
	end
	return g._MonochromeEspStore
end

local function sanitizeProfileName(name)
	local cleaned = tostring(name or "default"):gsub("[^%w_%-]", "")
	if cleaned == "" then
		cleaned = "default"
	end
	return cleaned
end

local function ensureConfigDir()
	if not hasFileApi then
		return false
	end
	if type(isfolder) == "function" and type(makefolder) == "function" then
		local okCheck, exists = pcall(isfolder, CONFIG_DIR)
		if okCheck and not exists then
			pcall(makefolder, CONFIG_DIR)
		end
		local okAfter, existsAfter = pcall(isfolder, CONFIG_DIR)
		return okAfter and existsAfter == true
	end
	return false
end

local function safeIsFile(path)
	if type(isfile) == "function" then
		local ok, res = pcall(isfile, path)
		return ok and res == true
	end
	return true
end

local function writeRawData(key, jsonStr)
	local flatKey = "MonochromeEsp_" .. key:gsub("[^%w_]", "_")
	getMemStore()[flatKey] = jsonStr
	pcall(function()
		LocalPlayer:SetAttribute(flatKey, jsonStr)
	end)

	if hasFileApi then
		ensureConfigDir()
		pcall(writefile, key, jsonStr)
		local okCheck1, check1 = pcall(readfile, key)
		if okCheck1 and type(check1) == "string" and #check1 > 0 then
			return true
		end

		local flatPath = flatKey .. ".json"
		pcall(writefile, flatPath, jsonStr)
		local okCheck2, check2 = pcall(readfile, flatPath)
		if okCheck2 and type(check2) == "string" and #check2 > 0 then
			return true
		end
		return false
	end
	return true
end

local function readRawData(key)
	local flatKey = "MonochromeEsp_" .. key:gsub("[^%w_]", "_")
	if hasFileApi then
		if safeIsFile(key) then
			local ok, data = pcall(readfile, key)
			if ok and type(data) == "string" and data ~= "" then
				return data
			end
		end
		local flatPath = flatKey .. ".json"
		if safeIsFile(flatPath) then
			local okFlat, dataFlat = pcall(readfile, flatPath)
			if okFlat and type(dataFlat) == "string" and dataFlat ~= "" then
				return dataFlat
			end
		end
	end

	local mem = getMemStore()[flatKey]
	if type(mem) == "string" and mem ~= "" then
		return mem
	end

	local okAttr, attr = pcall(function()
		return LocalPlayer:GetAttribute(flatKey)
	end)
	if okAttr and type(attr) == "string" and attr ~= "" then
		return attr
	end
	return nil
end

local SavedProfilesList = {}

local function registerProfileName(name)
	local clean = sanitizeProfileName(name)
	for _, existing in ipairs(SavedProfilesList) do
		if existing == clean then
			return
		end
	end
	table.insert(SavedProfilesList, clean)
	table.sort(SavedProfilesList)
end

local function getSavedProfiles()
	if hasFileApi and type(listfiles) == "function" then
		ensureConfigDir()
		local ok, files = pcall(listfiles, CONFIG_DIR)
		if ok and type(files) == "table" then
			for _, path in ipairs(files) do
				local fileName = tostring(path):match("([^/\\]+)%.json$")
				if fileName and fileName ~= "meta" then
					registerProfileName(fileName)
				end
			end
		end
		local okRoot, rootFiles = pcall(listfiles, "")
		if okRoot and type(rootFiles) == "table" then
			for _, path in ipairs(rootFiles) do
				local flatName = tostring(path):match("MonochromeEsp_MonochromeEsp_([%w_%-]+)_json%.json$")
				if flatName and flatName ~= "meta" then
					registerProfileName(flatName)
				end
			end
		end
	end
	return SavedProfilesList
end

local function saveMeta()
	local payload = HttpService:JSONEncode({
		AutoLoad = Config.AutoLoad,
		ProfileName = sanitizeProfileName(Config.ProfileName),
		Profiles = SavedProfilesList,
	})
	writeRawData(META_PATH, payload)
end

local function saveConfigProfile(profileName)
	local cleanName = sanitizeProfileName(profileName)
	Config.ProfileName = cleanName
	registerProfileName(cleanName)
	local data = {}
	for _, k in ipairs(SAVE_KEYS) do
		data[k] = Config[k]
	end
	local serializedColors = {}
	for k, c in pairs(Config.Colors) do
		serializedColors[k] = {
			math.floor(c.R * 255 + 0.5),
			math.floor(c.G * 255 + 0.5),
			math.floor(c.B * 255 + 0.5),
		}
	end
	data.Colors = serializedColors

	local moveCopy = {}
	for mk, mv in pairs(MoveState) do
		moveCopy[mk] = mv
	end
	data.Movement = moveCopy

	local okEncode, jsonStr = pcall(function()
		return HttpService:JSONEncode(data)
	end)
	if not okEncode then
		return false, "ENCODE ERROR"
	end
	local okWrite = writeRawData(CONFIG_DIR .. "/" .. cleanName .. ".json", jsonStr)
	saveMeta()
	if not okWrite then
		return true, cleanName .. " (SESSION)"
	end
	return true, cleanName
end

local function loadConfigProfile(profileName)
	local cleanName = sanitizeProfileName(profileName)
	local raw = readRawData(CONFIG_DIR .. "/" .. cleanName .. ".json")
	if not raw then
		return false, "NOT FOUND: " .. cleanName
	end
	local okDecode, decoded = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not okDecode or type(decoded) ~= "table" then
		return false, "INVALID CONFIG"
	end
	for _, k in ipairs(SAVE_KEYS) do
		if decoded[k] ~= nil then
			Config[k] = decoded[k]
		end
	end
	if type(decoded.Colors) == "table" then
		for k, rgb in pairs(decoded.Colors) do
			if Config.Colors[k] ~= nil and type(rgb) == "table" and #rgb == 3 then
				Config.Colors[k] = Color3.fromRGB(tonumber(rgb[1]) or 255, tonumber(rgb[2]) or 255, tonumber(rgb[3]) or 255)
			end
		end
	end
	if type(decoded.Movement) == "table" then
		for mk, mv in pairs(decoded.Movement) do
			if MoveState[mk] ~= nil then
				MoveState[mk] = mv
			end
		end
	end
	Config.ProfileName = cleanName
	registerProfileName(cleanName)
	saveMeta()
	return true, cleanName
end

--// Safe GUI Parenting
local function getGuiParent()
	local ok, result = pcall(function()
		local probe = Instance.new("Folder")
		probe.Parent = CoreGui
		probe:Destroy()
		return CoreGui
	end)
	if ok and result then
		return result
	end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local GuiParent = getGuiParent()

local Existing = GuiParent:FindFirstChild("MonochromeEspSuite")
if Existing then
	Existing:Destroy()
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MonochromeEspSuite"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.DisplayOrder = 999
ScreenGui.Parent = GuiParent

local EspLayer = Instance.new("Frame")
EspLayer.Name = "EspLayer"
EspLayer.Size = UDim2.fromScale(1, 1)
EspLayer.BackgroundTransparency = 1
EspLayer.ZIndex = 1
EspLayer.Parent = ScreenGui

--// Theme Registry
local ThemeAppliers = {}
local function registerTheme(fn)
	table.insert(ThemeAppliers, fn)
	fn(Themes[Config.Theme])
end

local function applyTheme(themeName)
	Config.Theme = themeName
	local t = Themes[themeName]
	for _, fn in ipairs(ThemeAppliers) do
		fn(t)
	end
end

--// Main Pop-Out Menu Container (Landscape Rounded Rectangle)
local PANEL_WIDTH = 560
local PANEL_HEIGHT = 420
local BASE_POS = UDim2.new(0.5, 0, 0.5, 0)
local HIDDEN_POS = UDim2.new(0.5, 0, 0.5, 24)

local MenuHolder = Instance.new("Frame")
MenuHolder.Name = "MenuHolder"
MenuHolder.AnchorPoint = Vector2.new(0.5, 0.5)
MenuHolder.Position = BASE_POS
MenuHolder.Size = UDim2.fromOffset(PANEL_WIDTH, PANEL_HEIGHT)
MenuHolder.BackgroundTransparency = 1
MenuHolder.ZIndex = 20
MenuHolder.Parent = ScreenGui

local MenuScale = Instance.new("UIScale")
MenuScale.Scale = 1
MenuScale.Parent = MenuHolder

local MenuCanvas = Instance.new("Frame")
MenuCanvas.Name = "MenuCanvas"
MenuCanvas.Size = UDim2.fromScale(1, 1)
MenuCanvas.BorderSizePixel = 0
MenuCanvas.ClipsDescendants = true
MenuCanvas.ZIndex = 20
MenuCanvas.Parent = MenuHolder

local MenuCorner = Instance.new("UICorner")
MenuCorner.CornerRadius = UDim.new(0, 18)
MenuCorner.Parent = MenuCanvas

local MenuStroke = Instance.new("UIStroke")
MenuStroke.Thickness = 1.5
MenuStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
MenuStroke.Parent = MenuCanvas

local MenuStrokeGrad = Instance.new("UIGradient")
MenuStrokeGrad.Rotation = 45
MenuStrokeGrad.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.5, 0.55),
	NumberSequenceKeypoint.new(1, 0),
})
MenuStrokeGrad.Parent = MenuStroke

local InnerRim = Instance.new("Frame")
InnerRim.Name = "InnerRim"
InnerRim.AnchorPoint = Vector2.new(0.5, 0.5)
InnerRim.Position = UDim2.fromScale(0.5, 0.5)
InnerRim.Size = UDim2.new(1, -6, 1, -6)
InnerRim.BackgroundTransparency = 1
InnerRim.ZIndex = 20
InnerRim.Parent = MenuCanvas

local InnerRimCorner = Instance.new("UICorner")
InnerRimCorner.CornerRadius = UDim.new(0, 15)
InnerRimCorner.Parent = InnerRim

local InnerRimStroke = Instance.new("UIStroke")
InnerRimStroke.Thickness = 1
InnerRimStroke.Transparency = 0.84
InnerRimStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
InnerRimStroke.Parent = InnerRim

local MenuFrostGrad = Instance.new("UIGradient")
MenuFrostGrad.Rotation = 135
MenuFrostGrad.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.5, 0.08),
	NumberSequenceKeypoint.new(1, 0),
})
MenuFrostGrad.Parent = MenuCanvas

local ExistingBlur = Lighting:FindFirstChild("MonochromeEspFrostBlur")
if ExistingBlur then
	ExistingBlur:Destroy()
end
local FrostBlur = Instance.new("BlurEffect")
FrostBlur.Name = "MonochromeEspFrostBlur"
FrostBlur.Size = 0
FrostBlur.Enabled = false
FrostBlur.Parent = Lighting

local function updateFrostEffect()
	pcall(function()
		local active = Config.UIOpen and Config.BgTransparency > 0.02
		FrostBlur.Enabled = active
		FrostBlur.Size = active and math.floor(Config.BgTransparency * 14 + 0.5) or 0
	end)
end

registerTheme(function(t)
	MenuCanvas.BackgroundColor3 = t.Background
	MenuCanvas.BackgroundTransparency = Config.BgTransparency
	MenuStroke.Color = t.Border
	InnerRimStroke.Color = t.Border
	MenuFrostGrad.Enabled = Config.BgTransparency > 0.02
	updateFrostEffect()
end)

local setUIOpen
local switchUIMode
local setRadialOpen

--// Header (Draggable)
do
local Header = Instance.new("Frame")
Header.Name = "Header"
Header.Size = UDim2.new(1, 0, 0, 56)
Header.BackgroundTransparency = 1
Header.Parent = MenuCanvas

local TitleAccentBar = Instance.new("Frame")
TitleAccentBar.Name = "TitleAccentBar"
TitleAccentBar.Position = UDim2.fromOffset(16, 13)
TitleAccentBar.Size = UDim2.fromOffset(3, 30)
TitleAccentBar.BorderSizePixel = 0
TitleAccentBar.Parent = Header

local TitleAccentCorner = Instance.new("UICorner")
TitleAccentCorner.CornerRadius = UDim.new(1, 0)
TitleAccentCorner.Parent = TitleAccentBar

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Name = "Title"
TitleLabel.Position = UDim2.fromOffset(25, 10)
TitleLabel.Size = UDim2.new(1, -264, 0, 22)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Font = Enum.Font.SourceSansSemibold
TitleLabel.Text = "ESP // OVERLAY"
TitleLabel.TextSize = 16
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.Parent = Header

local SubtitleLabel = Instance.new("TextLabel")
SubtitleLabel.Name = "Subtitle"
SubtitleLabel.Position = UDim2.fromOffset(25, 33)
SubtitleLabel.Size = UDim2.new(1, -264, 0, 14)
SubtitleLabel.BackgroundTransparency = 1
SubtitleLabel.Font = Enum.Font.RobotoMono
SubtitleLabel.Text = "RIGHT SHIFT TO TOGGLE"
SubtitleLabel.TextSize = 10
SubtitleLabel.TextXAlignment = Enum.TextXAlignment.Left
SubtitleLabel.Parent = Header

local HideBtn = Instance.new("TextButton")
HideBtn.Name = "HideBtn"
HideBtn.AnchorPoint = Vector2.new(1, 0.5)
HideBtn.Position = UDim2.new(1, -16, 0.5, 0)
HideBtn.Size = UDim2.fromOffset(28, 28)
HideBtn.AutoButtonColor = false
HideBtn.Font = Enum.Font.SourceSansSemibold
HideBtn.Text = "—"
HideBtn.TextSize = 13
HideBtn.Parent = Header

local HideBtnCorner = Instance.new("UICorner")
HideBtnCorner.CornerRadius = UDim.new(0, 8)
HideBtnCorner.Parent = HideBtn

local HideBtnStroke = Instance.new("UIStroke")
HideBtnStroke.Thickness = 1
HideBtnStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
HideBtnStroke.Parent = HideBtn

local ThemeBtn = Instance.new("TextButton")
ThemeBtn.Name = "ThemeBtn"
ThemeBtn.AnchorPoint = Vector2.new(1, 0.5)
ThemeBtn.Position = UDim2.new(1, -52, 0.5, 0)
ThemeBtn.Size = UDim2.fromOffset(92, 28)
ThemeBtn.AutoButtonColor = false
ThemeBtn.Font = Enum.Font.SourceSansSemibold
ThemeBtn.TextSize = 11
ThemeBtn.Parent = Header

local ThemeBtnCorner = Instance.new("UICorner")
ThemeBtnCorner.CornerRadius = UDim.new(0, 8)
ThemeBtnCorner.Parent = ThemeBtn

local ThemeBtnStroke = Instance.new("UIStroke")
ThemeBtnStroke.Thickness = 1
ThemeBtnStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
ThemeBtnStroke.Parent = ThemeBtn

local UiModeBtn = Instance.new("TextButton")
UiModeBtn.Name = "UiModeBtn"
UiModeBtn.AnchorPoint = Vector2.new(1, 0.5)
UiModeBtn.Position = UDim2.new(1, -152, 0.5, 0)
UiModeBtn.Size = UDim2.fromOffset(78, 28)
UiModeBtn.AutoButtonColor = false
UiModeBtn.Font = Enum.Font.SourceSansSemibold
UiModeBtn.Text = "UI: PANEL"
UiModeBtn.TextSize = 11
UiModeBtn.Parent = Header

local UiModeCorner = Instance.new("UICorner")
UiModeCorner.CornerRadius = UDim.new(0, 8)
UiModeCorner.Parent = UiModeBtn

local UiModeStroke = Instance.new("UIStroke")
UiModeStroke.Thickness = 1
UiModeStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
UiModeStroke.Parent = UiModeBtn

local HeaderDivider = Instance.new("Frame")
HeaderDivider.Name = "Divider"
HeaderDivider.Position = UDim2.new(0, 16, 0, 56)
HeaderDivider.Size = UDim2.new(1, -32, 0, 1)
HeaderDivider.BorderSizePixel = 0
HeaderDivider.Parent = MenuCanvas

local HeaderDivGrad = Instance.new("UIGradient")
HeaderDivGrad.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.85),
	NumberSequenceKeypoint.new(0.2, 0),
	NumberSequenceKeypoint.new(0.8, 0),
	NumberSequenceKeypoint.new(1, 0.85),
})
HeaderDivGrad.Parent = HeaderDivider

registerTheme(function(t)
	local surfaceAlpha = math.clamp(Config.BgTransparency * 0.78, 0, 0.85)
	TitleAccentBar.BackgroundColor3 = t.Accent
	TitleLabel.TextColor3 = t.TextPrimary
	SubtitleLabel.TextColor3 = t.TextSecondary
	ThemeBtn.BackgroundColor3 = t.Surface
	ThemeBtn.BackgroundTransparency = surfaceAlpha
	ThemeBtn.TextColor3 = t.TextPrimary
	ThemeBtnStroke.Color = t.SubBorder
	ThemeBtn.Text = Config.Theme == "Dark" and "THEME: BLK" or "THEME: WHT"
	UiModeBtn.BackgroundColor3 = t.Surface
	UiModeBtn.BackgroundTransparency = surfaceAlpha
	UiModeBtn.TextColor3 = t.TextPrimary
	UiModeStroke.Color = t.SubBorder
	UiModeBtn.Text = Config.UIMode == "Radial" and "UI: RADIAL" or "UI: PANEL"
	HideBtn.BackgroundColor3 = t.Surface
	HideBtn.BackgroundTransparency = surfaceAlpha
	HideBtn.TextColor3 = t.TextPrimary
	HideBtnStroke.Color = t.SubBorder
	HeaderDivider.BackgroundColor3 = t.SubBorder
end)

ThemeBtn.MouseButton1Click:Connect(function()
	local nextTheme = Config.Theme == "Dark" and "Light" or "Dark"
	applyTheme(nextTheme)
end)

UiModeBtn.MouseButton1Click:Connect(function()
	if switchUIMode then
		switchUIMode(Config.UIMode == "Radial" and "Panel" or "Radial")
	end
end)

HideBtn.MouseButton1Click:Connect(function()
	if setUIOpen then
		setUIOpen(false)
	end
end)

--// Smooth Dragging
do
	local dragging = false
	local dragStart
	local startPos

	Header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = MenuHolder.Position
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			local nextPos = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
			MenuHolder.Position = nextPos
			BASE_POS = nextPos
			HIDDEN_POS = UDim2.new(nextPos.X.Scale, nextPos.X.Offset, nextPos.Y.Scale, nextPos.Y.Offset + 24)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end
end -- end Header block

--// Top Tab Switcher (ESP | MOVEMENT | SETTINGS)
local TabBar = Instance.new("Frame")
TabBar.Name = "TabBar"
TabBar.Position = UDim2.fromOffset(16, 64)
TabBar.Size = UDim2.new(1, -32, 0, 32)
TabBar.BackgroundTransparency = 1
TabBar.Parent = MenuCanvas

local TabLayout = Instance.new("UIListLayout")
TabLayout.FillDirection = Enum.FillDirection.Horizontal
TabLayout.Padding = UDim.new(0, 4)
TabLayout.Parent = TabBar

local Tabs = {}

local function makeTabButton(key, labelText)
	local Btn = Instance.new("TextButton")
	Btn.Size = UDim2.new(1 / 7, -4, 1, 0)
	Btn.AutoButtonColor = false
	Btn.Text = ""
	Btn.Parent = TabBar

	local Corner = Instance.new("UICorner")
	Corner.CornerRadius = UDim.new(0, 8)
	Corner.Parent = Btn

	local Stroke = Instance.new("UIStroke")
	Stroke.Thickness = 1
	Stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	Stroke.Parent = Btn

	local Cutout = Instance.new("Frame")
	Cutout.Name = "HollowCutout"
	Cutout.AnchorPoint = Vector2.new(0.5, 0.5)
	Cutout.Position = UDim2.fromScale(0.5, 0.5)
	Cutout.Size = UDim2.new(1, -6, 1, -6)
	Cutout.BorderSizePixel = 0
	Cutout.ZIndex = 2
	Cutout.Parent = Btn

	local CutoutCorner = Instance.new("UICorner")
	CutoutCorner.CornerRadius = UDim.new(0, 5)
	CutoutCorner.Parent = Cutout

	local Lbl = Instance.new("TextLabel")
	Lbl.Size = UDim2.fromScale(1, 1)
	Lbl.BackgroundTransparency = 1
	Lbl.Font = Enum.Font.SourceSansSemibold
	Lbl.Text = labelText
	Lbl.TextSize = 14
	Lbl.TextStrokeTransparency = 1
	Lbl.ZIndex = 3
	Lbl.Parent = Btn

	Btn.MouseEnter:Connect(function()
		if Config.ActiveTab ~= key then
			local t = Themes[Config.Theme]
			TweenService:Create(Stroke, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Color = t.Border,
			}):Play()
			TweenService:Create(Lbl, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				TextColor3 = t.TextPrimary,
			}):Play()
		end
	end)

	Btn.MouseLeave:Connect(function()
		if Config.ActiveTab ~= key then
			local t = Themes[Config.Theme]
			TweenService:Create(Stroke, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Color = t.SubBorder,
			}):Play()
			TweenService:Create(Lbl, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				TextColor3 = t.TextSecondary,
			}):Play()
		end
	end)

	Tabs[key] = { Btn = Btn, Stroke = Stroke, Cutout = Cutout, Lbl = Lbl }
end

makeTabButton("HOME", "HOME")
makeTabButton("ESP", "ESP")
makeTabButton("MOVEMENT", "MOVE")
makeTabButton("FLING", "FLING")
makeTabButton("AURA", "AURA")
makeTabButton("VISUAL", "VISUAL")
makeTabButton("SETTINGS", "SET")

--// Content Container & Pages
local PageContainer = Instance.new("Frame")
PageContainer.Name = "PageContainer"
PageContainer.Position = UDim2.fromOffset(16, 104)
PageContainer.Size = UDim2.new(1, -32, 1, -118)
PageContainer.BackgroundTransparency = 1
PageContainer.ClipsDescendants = true
PageContainer.Parent = MenuCanvas

local HomePage = Instance.new("Frame")
HomePage.Name = "HomePage"
HomePage.Size = UDim2.fromScale(1, 1)
HomePage.BackgroundTransparency = 1
HomePage.Visible = true
HomePage.Parent = PageContainer

local EspPage = Instance.new("ScrollingFrame")
EspPage.Name = "EspPage"
EspPage.Size = UDim2.fromScale(1, 1)
EspPage.BackgroundTransparency = 1
EspPage.BorderSizePixel = 0
EspPage.ScrollBarThickness = 3
EspPage.AutomaticCanvasSize = Enum.AutomaticSize.Y
EspPage.CanvasSize = UDim2.new(0, 0, 0, 0)
EspPage.Visible = false
EspPage.Parent = PageContainer

local EspPagePad = Instance.new("UIPadding")
EspPagePad.PaddingRight = UDim.new(0, 6)
EspPagePad.Parent = EspPage

local EspLayout = Instance.new("UIListLayout")
EspLayout.Padding = UDim.new(0, 7)
EspLayout.SortOrder = Enum.SortOrder.LayoutOrder
EspLayout.Parent = EspPage

local MovementPage = Instance.new("ScrollingFrame")
MovementPage.Name = "MovementPage"
MovementPage.Size = UDim2.fromScale(1, 1)
MovementPage.BackgroundTransparency = 1
MovementPage.BorderSizePixel = 0
MovementPage.ScrollBarThickness = 2
MovementPage.AutomaticCanvasSize = Enum.AutomaticSize.Y
MovementPage.CanvasSize = UDim2.new(0, 0, 0, 0)
MovementPage.Visible = false
MovementPage.Parent = PageContainer

local MovementPad = Instance.new("UIPadding")
MovementPad.PaddingRight = UDim.new(0, 4)
MovementPad.Parent = MovementPage

local MovementLayout = Instance.new("UIListLayout")
MovementLayout.Padding = UDim.new(0, 8)
MovementLayout.SortOrder = Enum.SortOrder.LayoutOrder
MovementLayout.Parent = MovementPage

local FlingPage = Instance.new("Frame")
FlingPage.Name = "FlingPage"
FlingPage.Size = UDim2.fromScale(1, 1)
FlingPage.BackgroundTransparency = 1
FlingPage.Visible = false
FlingPage.Parent = PageContainer

local AuraPage = Instance.new("Frame")
AuraPage.Name = "AuraPage"
AuraPage.Size = UDim2.fromScale(1, 1)
AuraPage.BackgroundTransparency = 1
AuraPage.Visible = false
AuraPage.Parent = PageContainer

local AuraLayout = Instance.new("UIListLayout")
AuraLayout.Padding = UDim.new(0, 8)
AuraLayout.SortOrder = Enum.SortOrder.LayoutOrder
AuraLayout.Parent = AuraPage

local VisualPage = Instance.new("Frame")
VisualPage.Name = "VisualPage"
VisualPage.Size = UDim2.fromScale(1, 1)
VisualPage.BackgroundTransparency = 1
VisualPage.Visible = false
VisualPage.Parent = PageContainer

local VisualLayout = Instance.new("UIListLayout")
VisualLayout.Padding = UDim.new(0, 8)
VisualLayout.SortOrder = Enum.SortOrder.LayoutOrder
VisualLayout.Parent = VisualPage

local SettingsPage = Instance.new("ScrollingFrame")
SettingsPage.Name = "SettingsPage"
SettingsPage.Size = UDim2.fromScale(1, 1)
SettingsPage.BackgroundTransparency = 1
SettingsPage.BorderSizePixel = 0
SettingsPage.ScrollBarThickness = 2
SettingsPage.AutomaticCanvasSize = Enum.AutomaticSize.Y
SettingsPage.CanvasSize = UDim2.new(0, 0, 0, 0)
SettingsPage.Visible = false
SettingsPage.Parent = PageContainer

local SettingsPad = Instance.new("UIPadding")
SettingsPad.PaddingRight = UDim.new(0, 4)
SettingsPad.Parent = SettingsPage

local SettingsLayout = Instance.new("UIListLayout")
SettingsLayout.Padding = UDim.new(0, 8)
SettingsLayout.SortOrder = Enum.SortOrder.LayoutOrder
SettingsLayout.Parent = SettingsPage

registerTheme(function(t)
	EspPage.ScrollBarImageColor3 = t.SubBorder
	MovementPage.ScrollBarImageColor3 = t.SubBorder
	SettingsPage.ScrollBarImageColor3 = t.SubBorder
end)

--// 1. Standalone Top Status Long Bar (Avatar, Name, Executor, Live FPS)
local FpsBadge
do
local function detectExecutorName()
	if type(identifyexecutor) == "function" then
		local ok, name = pcall(identifyexecutor)
		if ok and type(name) == "string" and name ~= "" then
			return name
		end
	end
	if type(getexecutorname) == "function" then
		local ok, name = pcall(getexecutorname)
		if ok and type(name) == "string" and name ~= "" then
			return name
		end
	end
	return "Roblox Studio"
end

local StatusBar = Instance.new("Frame")
StatusBar.Name = "StatusBar"
StatusBar.AnchorPoint = Vector2.new(0.5, 0)
StatusBar.Position = UDim2.new(0.5, 0, 0, 8)
StatusBar.Size = UDim2.fromOffset(468, 42)
StatusBar.BorderSizePixel = 0
StatusBar.ZIndex = 18
StatusBar.Parent = ScreenGui

local StatusCorner = Instance.new("UICorner")
StatusCorner.CornerRadius = UDim.new(0, 14)
StatusCorner.Parent = StatusBar

local StatusStroke = Instance.new("UIStroke")
StatusStroke.Thickness = 1.5
StatusStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
StatusStroke.Parent = StatusBar

local StatusStrokeGrad = Instance.new("UIGradient")
StatusStrokeGrad.Rotation = 45
StatusStrokeGrad.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.5, 0.55),
	NumberSequenceKeypoint.new(1, 0),
})
StatusStrokeGrad.Parent = StatusStroke

do
	local dragging = false
	local dragStart, startPos
	StatusBar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = StatusBar.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			StatusBar.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

local AvatarImg = Instance.new("ImageLabel")
AvatarImg.Name = "Avatar"
AvatarImg.AnchorPoint = Vector2.new(0, 0.5)
AvatarImg.Position = UDim2.new(0, 8, 0.5, 0)
AvatarImg.Size = UDim2.fromOffset(28, 28)
AvatarImg.BackgroundTransparency = 1
AvatarImg.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=100&h=100"
AvatarImg.Parent = StatusBar

local AvatarCorner = Instance.new("UICorner")
AvatarCorner.CornerRadius = UDim.new(1, 0)
AvatarCorner.Parent = AvatarImg

local AvatarStroke = Instance.new("UIStroke")
AvatarStroke.Thickness = 1.2
AvatarStroke.Parent = AvatarImg

task.spawn(function()
	local ok, url = pcall(function()
		return Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
	end)
	if ok and type(url) == "string" and url ~= "" then
		AvatarImg.Image = url
	end
end)

local PlayerNameLbl = Instance.new("TextLabel")
PlayerNameLbl.Name = "PlayerDisplayName"
PlayerNameLbl.Position = UDim2.fromOffset(44, 5)
PlayerNameLbl.Size = UDim2.fromOffset(155, 16)
PlayerNameLbl.BackgroundTransparency = 1
PlayerNameLbl.Font = Enum.Font.SourceSansSemibold
PlayerNameLbl.Text = LocalPlayer.DisplayName
PlayerNameLbl.TextSize = 12
PlayerNameLbl.TextTruncate = Enum.TextTruncate.AtEnd
PlayerNameLbl.TextXAlignment = Enum.TextXAlignment.Left
PlayerNameLbl.Parent = StatusBar

local PlayerHandleLbl = Instance.new("TextLabel")
PlayerHandleLbl.Name = "PlayerHandle"
PlayerHandleLbl.Position = UDim2.fromOffset(44, 21)
PlayerHandleLbl.Size = UDim2.fromOffset(155, 14)
PlayerHandleLbl.BackgroundTransparency = 1
PlayerHandleLbl.Font = Enum.Font.RobotoMono
PlayerHandleLbl.Text = "@" .. LocalPlayer.Name
PlayerHandleLbl.TextSize = 10
PlayerHandleLbl.TextTruncate = Enum.TextTruncate.AtEnd
PlayerHandleLbl.TextXAlignment = Enum.TextXAlignment.Left
PlayerHandleLbl.Parent = StatusBar

local StatusDiv = Instance.new("Frame")
StatusDiv.AnchorPoint = Vector2.new(0, 0.5)
StatusDiv.Position = UDim2.new(0, 206, 0.5, 0)
StatusDiv.Size = UDim2.fromOffset(1, 22)
StatusDiv.BorderSizePixel = 0
StatusDiv.Parent = StatusBar

local ExecBadge = Instance.new("TextLabel")
ExecBadge.Name = "ExecutorBadge"
ExecBadge.AnchorPoint = Vector2.new(0, 0.5)
ExecBadge.Position = UDim2.new(0, 216, 0.5, 0)
ExecBadge.Size = UDim2.fromOffset(164, 24)
ExecBadge.Font = Enum.Font.RobotoMono
ExecBadge.Text = "EXEC: " .. detectExecutorName()
ExecBadge.TextSize = 10
ExecBadge.TextTruncate = Enum.TextTruncate.AtEnd
ExecBadge.Parent = StatusBar

local ExecCorner = Instance.new("UICorner")
ExecCorner.CornerRadius = UDim.new(0, 6)
ExecCorner.Parent = ExecBadge

local ExecStroke = Instance.new("UIStroke")
ExecStroke.Thickness = 1
ExecStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
ExecStroke.Parent = ExecBadge

FpsBadge = Instance.new("TextLabel")
FpsBadge.Name = "FpsBadge"
FpsBadge.AnchorPoint = Vector2.new(1, 0.5)
FpsBadge.Position = UDim2.new(1, -10, 0.5, 0)
FpsBadge.Size = UDim2.fromOffset(72, 24)
FpsBadge.Font = Enum.Font.RobotoMono
FpsBadge.Text = "FPS: --"
FpsBadge.TextSize = 10
FpsBadge.Parent = StatusBar

local FpsCorner = Instance.new("UICorner")
FpsCorner.CornerRadius = UDim.new(0, 6)
FpsCorner.Parent = FpsBadge

local FpsStroke = Instance.new("UIStroke")
FpsStroke.Thickness = 1
FpsStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
FpsStroke.Parent = FpsBadge

registerTheme(function(t)
	local surfaceAlpha = math.clamp(Config.BgTransparency * 0.78, 0, 0.85)
	StatusBar.BackgroundColor3 = t.Background
	StatusBar.BackgroundTransparency = Config.BgTransparency
	StatusStroke.Color = t.Border
	AvatarStroke.Color = t.Border
	PlayerNameLbl.TextColor3 = t.TextPrimary
	PlayerHandleLbl.TextColor3 = t.TextSecondary
	StatusDiv.BackgroundColor3 = t.SubBorder

	ExecBadge.BackgroundColor3 = t.Surface
	ExecBadge.BackgroundTransparency = surfaceAlpha
	ExecBadge.TextColor3 = t.TextPrimary
	ExecStroke.Color = t.SubBorder

	FpsBadge.BackgroundColor3 = t.Surface
	FpsBadge.BackgroundTransparency = surfaceAlpha
	FpsBadge.TextColor3 = t.TextPrimary
	FpsStroke.Color = t.SubBorder
end)
end -- end StatusBar block

--// 2. Movement Tab Controls (Spin, Fly, Noclip, WalkSpeed, JumpPower)
local flyVelocity, flyAlign
local setupFly, cleanupFly
do

local function createMoveGridRow(order)
	local RowFrame = Instance.new("Frame")
	RowFrame.Name = "MoveRow_" .. tostring(order)
	RowFrame.Size = UDim2.new(1, 0, 0, 46)
	RowFrame.BackgroundTransparency = 1
	RowFrame.LayoutOrder = order
	RowFrame.Parent = MovementPage

	local RowLayout = Instance.new("UIListLayout")
	RowLayout.FillDirection = Enum.FillDirection.Horizontal
	RowLayout.Padding = UDim.new(0, 8)
	RowLayout.Parent = RowFrame

	return RowFrame
end

local function createMoveCard(parentRow, opts)
	local hasValue = opts.ValueKey ~= nil

	local Card = Instance.new("TextButton")
	Card.Name = opts.StateKey .. "Card"
	Card.Size = UDim2.new(0.5, -4, 1, 0)
	Card.AutoButtonColor = false
	Card.Text = ""
	Card.LayoutOrder = opts.Order
	Card.Parent = parentRow

	local CardCorner = Instance.new("UICorner")
	CardCorner.CornerRadius = UDim.new(0, 10)
	CardCorner.Parent = Card

	local CardStroke = Instance.new("UIStroke")
	CardStroke.Thickness = 1
	CardStroke.Parent = Card

	local rightReserve = hasValue and -104 or -56
	local Label = Instance.new("TextLabel")
	Label.Position = UDim2.fromOffset(10, 6)
	Label.Size = UDim2.new(1, rightReserve, 0, 16)
	Label.BackgroundTransparency = 1
	Label.Font = Enum.Font.SourceSansSemibold
	Label.Text = opts.Label
	Label.TextSize = 13
	Label.TextXAlignment = Enum.TextXAlignment.Left
	Label.Parent = Card

	local SubLabel = Instance.new("TextLabel")
	SubLabel.Position = UDim2.fromOffset(10, 24)
	SubLabel.Size = UDim2.new(1, rightReserve, 0, 12)
	SubLabel.BackgroundTransparency = 1
	SubLabel.Font = Enum.Font.RobotoMono
	SubLabel.Text = opts.SubText
	SubLabel.TextSize = 9
	SubLabel.TextXAlignment = Enum.TextXAlignment.Left
	SubLabel.Parent = Card

	local Track = Instance.new("Frame")
	Track.AnchorPoint = Vector2.new(1, 0.5)
	Track.Position = UDim2.new(1, -10, 0.5, 0)
	Track.Size = UDim2.fromOffset(38, 20)
	Track.BorderSizePixel = 0
	Track.Parent = Card

	local TrackCorner = Instance.new("UICorner")
	TrackCorner.CornerRadius = UDim.new(1, 0)
	TrackCorner.Parent = Track

	local Knob = Instance.new("Frame")
	Knob.AnchorPoint = Vector2.new(0, 0.5)
	Knob.Size = UDim2.fromOffset(14, 14)
	Knob.BorderSizePixel = 0
	Knob.Parent = Track

	local KnobCorner = Instance.new("UICorner")
	KnobCorner.CornerRadius = UDim.new(1, 0)
	KnobCorner.Parent = Knob

	local ValueBox, ValueStroke
	if hasValue then
		ValueBox = Instance.new("TextBox")
		ValueBox.AnchorPoint = Vector2.new(1, 0.5)
		ValueBox.Position = UDim2.new(1, -56, 0.5, 0)
		ValueBox.Size = UDim2.fromOffset(42, 24)
		ValueBox.ClearTextOnFocus = false
		ValueBox.Font = Enum.Font.RobotoMono
		ValueBox.Text = tostring(MoveState[opts.ValueKey])
		ValueBox.TextSize = 11
		ValueBox.ZIndex = 3
		ValueBox.Parent = Card

		local VCorner = Instance.new("UICorner")
		VCorner.CornerRadius = UDim.new(0, 6)
		VCorner.Parent = ValueBox

		ValueStroke = Instance.new("UIStroke")
		ValueStroke.Thickness = 1
		ValueStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		ValueStroke.Parent = ValueBox

		ValueBox.FocusLost:Connect(function()
			local num = tonumber(ValueBox.Text)
			if num then
				MoveState[opts.ValueKey] = math.clamp(num, opts.Min or 1, opts.Max or 500)
			end
			ValueBox.Text = tostring(MoveState[opts.ValueKey])
		end)
	end

	local hovered = false
	local function refresh(animate)
		local t = Themes[Config.Theme]
		local surfaceAlpha = math.clamp(Config.BgTransparency * 0.78, 0, 0.85)
		local on = MoveState[opts.StateKey]

		Card.BackgroundColor3 = hovered and t.SurfaceHover or t.Surface
		Card.BackgroundTransparency = surfaceAlpha
		CardStroke.Color = on and t.Border or t.SubBorder
		Label.TextColor3 = t.TextPrimary
		SubLabel.TextColor3 = t.TextSecondary

		if ValueBox then
			ValueBox.BackgroundColor3 = t.Background
			ValueBox.BackgroundTransparency = surfaceAlpha
			ValueBox.TextColor3 = t.TextPrimary
			ValueBox.Text = tostring(MoveState[opts.ValueKey])
			ValueStroke.Color = t.SubBorder
		end

		local targetTrack = on and t.Accent or Color3.fromRGB(45, 45, 45)
		if Config.Theme == "Light" and not on then
			targetTrack = Color3.fromRGB(195, 195, 195)
		end
		local targetKnob = on and t.ToggleKnobOn or t.ToggleKnobOff
		local targetPos = on and UDim2.new(0, 21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)

		if animate then
			local info = TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			TweenService:Create(Track, info, { BackgroundColor3 = targetTrack }):Play()
			TweenService:Create(Knob, info, { BackgroundColor3 = targetKnob, Position = targetPos }):Play()
		else
			Track.BackgroundColor3 = targetTrack
			Knob.BackgroundColor3 = targetKnob
			Knob.Position = targetPos
		end
	end

	registerTheme(function()
		refresh(false)
	end)

	Card.MouseEnter:Connect(function()
		hovered = true
		Card.BackgroundColor3 = Themes[Config.Theme].SurfaceHover
	end)
	Card.MouseLeave:Connect(function()
		hovered = false
		Card.BackgroundColor3 = Themes[Config.Theme].Surface
	end)
	Card.MouseButton1Click:Connect(function()
		MoveState[opts.StateKey] = not MoveState[opts.StateKey]
		refresh(true)
		if opts.OnToggle then
			opts.OnToggle(MoveState[opts.StateKey])
		end
	end)
end

local flyAttachment
cleanupFly = function()
	if flyVelocity then flyVelocity:Destroy(); flyVelocity = nil end
	if flyAlign then flyAlign:Destroy(); flyAlign = nil end
	if flyAttachment then flyAttachment:Destroy(); flyAttachment = nil end
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then hum.PlatformStand = false end
end

setupFly = function()
	cleanupFly()
	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then return end
	hum.PlatformStand = true
	flyAttachment = Instance.new("Attachment", hrp)
	flyVelocity = Instance.new("LinearVelocity")
	flyVelocity.Attachment0 = flyAttachment
	flyVelocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	flyVelocity.RelativeTo = Enum.ActuatorRelativeTo.World
	flyVelocity.MaxForce = math.huge
	flyVelocity.VectorVelocity = Vector3.zero
	flyVelocity.Parent = hrp
	flyAlign = Instance.new("AlignOrientation")
	flyAlign.Attachment0 = flyAttachment
	flyAlign.Mode = Enum.OrientationAlignmentMode.OneAttachment
	flyAlign.RigidityEnabled = true
	flyAlign.MaxTorque = math.huge
	flyAlign.CFrame = hrp.CFrame
	flyAlign.Parent = hrp
end

local cachedMoveParts = {}
local function rebuildMoveParts(char)
	table.clear(cachedMoveParts)
	if not char then return end
	for _, desc in ipairs(char:GetDescendants()) do
		if desc:IsA("BasePart") then
			table.insert(cachedMoveParts, desc)
		end
	end
end
if LocalPlayer.Character then rebuildMoveParts(LocalPlayer.Character) end

LocalPlayer.CharacterAdded:Connect(function(char)
	rebuildMoveParts(char)
	char.DescendantAdded:Connect(function(desc)
		if desc:IsA("BasePart") then table.insert(cachedMoveParts, desc) end
	end)
	local hum = char:WaitForChild("Humanoid", 5)
	if hum then
		DefaultWalkSpeed = hum.WalkSpeed
		DefaultJumpPower = hum.JumpPower
		if MoveState.Fly then task.wait(0.1); setupFly() end
	end
end)

local mRow1 = createMoveGridRow(1)
createMoveCard(mRow1, {
	Order = 1,
	Label = "Spin",
	SubText = "ROTATE SPEED",
	StateKey = "Spin",
	ValueKey = "SpinSpeed",
	Min = 1,
	Max = 300,
	OnToggle = function(on)
		local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if hum and not on then hum.AutoRotate = true end
	end,
})
createMoveCard(mRow1, {
	Order = 2,
	Label = "Fly",
	SubText = "WASD + SPACE/CTRL",
	StateKey = "Fly",
	ValueKey = "FlySpeed",
	Min = 5,
	Max = 500,
	OnToggle = function(on)
		if on then setupFly() else cleanupFly() end
	end,
})

local mRow2 = createMoveGridRow(2)
createMoveCard(mRow2, {
	Order = 1,
	Label = "Noclip",
	SubText = "DISABLE COLLISION",
	StateKey = "Noclip",
	OnToggle = function(on)
		if not on then
			for _, part in ipairs(cachedMoveParts) do
				if part.Parent and part.Name ~= "HumanoidRootPart" then part.CanCollide = true end
			end
		end
	end,
})
createMoveCard(mRow2, {
	Order = 2,
	Label = "Speed",
	SubText = "WALK SPEED",
	StateKey = "SpeedEnabled",
	ValueKey = "WalkSpeed",
	Min = 1,
	Max = 500,
	OnToggle = function(on)
		local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum.WalkSpeed = on and MoveState.WalkSpeed or DefaultWalkSpeed end
	end,
})

local mRow3 = createMoveGridRow(3)
createMoveCard(mRow3, {
	Order = 1,
	Label = "Jump",
	SubText = "JUMP POWER",
	StateKey = "JumpEnabled",
	ValueKey = "JumpPower",
	Min = 1,
	Max = 500,
	OnToggle = function(on)
		local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.UseJumpPower = true
			hum.JumpPower = on and MoveState.JumpPower or DefaultJumpPower
		end
	end,
})

RunService.Stepped:Connect(function()
	if not MoveState.Noclip then return end
	for _, part in ipairs(cachedMoveParts) do
		if part.Parent and part.CanCollide then
			part.CanCollide = false
		end
	end
end)
end -- end Movement block

--// Right-Side Color Palette Popup (sibling of MenuCanvas inside MenuHolder)
local ActiveColorKey = nil
local PaletteOpen = false
local setPaletteOpen
local PaletteCanvas
local ColorChangeListeners = {}
do
local ActiveSwatchUpdater = nil

PaletteCanvas = Instance.new("Frame")
PaletteCanvas.Name = "ColorPalettePanel"
PaletteCanvas.Position = UDim2.new(1, 12, 0, 0)
PaletteCanvas.Size = UDim2.fromOffset(228, 306)
PaletteCanvas.BorderSizePixel = 0
PaletteCanvas.ClipsDescendants = true
PaletteCanvas.Visible = false
PaletteCanvas.ZIndex = 25
PaletteCanvas.Parent = MenuHolder

local PaletteScale = Instance.new("UIScale")
PaletteScale.Scale = 0.90
PaletteScale.Parent = PaletteCanvas

local PaletteCorner = Instance.new("UICorner")
PaletteCorner.CornerRadius = UDim.new(0, 16)
PaletteCorner.Parent = PaletteCanvas

local PaletteStroke = Instance.new("UIStroke")
PaletteStroke.Thickness = 1.5
PaletteStroke.Parent = PaletteCanvas

local PaletteTitle = Instance.new("TextLabel")
PaletteTitle.Position = UDim2.fromOffset(14, 10)
PaletteTitle.Size = UDim2.new(1, -48, 0, 18)
PaletteTitle.BackgroundTransparency = 1
PaletteTitle.Font = Enum.Font.SourceSansSemibold
PaletteTitle.Text = "COLOR // BOX"
PaletteTitle.TextSize = 12
PaletteTitle.TextXAlignment = Enum.TextXAlignment.Left
PaletteTitle.Parent = PaletteCanvas

local PaletteCloseBtn = Instance.new("TextButton")
PaletteCloseBtn.AnchorPoint = Vector2.new(1, 0)
PaletteCloseBtn.Position = UDim2.new(1, -10, 0, 8)
PaletteCloseBtn.Size = UDim2.fromOffset(22, 22)
PaletteCloseBtn.AutoButtonColor = false
PaletteCloseBtn.Font = Enum.Font.SourceSansSemibold
PaletteCloseBtn.Text = "×"
PaletteCloseBtn.TextSize = 14
PaletteCloseBtn.Parent = PaletteCanvas

local PaletteCloseCorner = Instance.new("UICorner")
PaletteCloseCorner.CornerRadius = UDim.new(0, 6)
PaletteCloseCorner.Parent = PaletteCloseBtn

local PaletteCloseStroke = Instance.new("UIStroke")
PaletteCloseStroke.Thickness = 1
PaletteCloseStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
PaletteCloseStroke.Parent = PaletteCloseBtn

-- SV Gradient Square
local curH, curS, curV = 0, 0, 1

local SvBox = Instance.new("TextButton")
SvBox.Position = UDim2.fromOffset(14, 38)
SvBox.Size = UDim2.new(1, -28, 0, 146)
SvBox.AutoButtonColor = false
SvBox.Text = ""
SvBox.BorderSizePixel = 0
SvBox.Parent = PaletteCanvas

local SvCorner = Instance.new("UICorner")
SvCorner.CornerRadius = UDim.new(0, 8)
SvCorner.Parent = SvBox

local SvStroke = Instance.new("UIStroke")
SvStroke.Thickness = 1
SvStroke.Parent = SvBox

local WhiteLayer = Instance.new("Frame")
WhiteLayer.Size = UDim2.fromScale(1, 1)
WhiteLayer.BorderSizePixel = 0
WhiteLayer.BackgroundColor3 = Color3.new(1, 1, 1)
WhiteLayer.Parent = SvBox

local WhiteCorner = Instance.new("UICorner")
WhiteCorner.CornerRadius = UDim.new(0, 8)
WhiteCorner.Parent = WhiteLayer

local WhiteGrad = Instance.new("UIGradient")
WhiteGrad.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(1, 1),
})
WhiteGrad.Parent = WhiteLayer

local BlackLayer = Instance.new("Frame")
BlackLayer.Size = UDim2.fromScale(1, 1)
BlackLayer.BorderSizePixel = 0
BlackLayer.BackgroundColor3 = Color3.new(0, 0, 0)
BlackLayer.ZIndex = 2
BlackLayer.Parent = SvBox

local BlackCorner = Instance.new("UICorner")
BlackCorner.CornerRadius = UDim.new(0, 8)
BlackCorner.Parent = BlackLayer

local BlackGrad = Instance.new("UIGradient")
BlackGrad.Rotation = 90
BlackGrad.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(1, 0),
})
BlackGrad.Parent = BlackLayer

local SvCursor = Instance.new("Frame")
SvCursor.AnchorPoint = Vector2.new(0.5, 0.5)
SvCursor.Position = UDim2.fromScale(0, 0)
SvCursor.Size = UDim2.fromOffset(10, 10)
SvCursor.BackgroundTransparency = 1
SvCursor.ZIndex = 4
SvCursor.Parent = SvBox

local SvCursorCorner = Instance.new("UICorner")
SvCursorCorner.CornerRadius = UDim.new(1, 0)
SvCursorCorner.Parent = SvCursor

local SvCursorStroke = Instance.new("UIStroke")
SvCursorStroke.Color = Color3.new(1, 1, 1)
SvCursorStroke.Thickness = 1.5
SvCursorStroke.Parent = SvCursor

-- Horizontal Hue Bar
local HueBar = Instance.new("TextButton")
HueBar.Position = UDim2.fromOffset(14, 194)
HueBar.Size = UDim2.new(1, -28, 0, 16)
HueBar.AutoButtonColor = false
HueBar.Text = ""
HueBar.BorderSizePixel = 0
HueBar.Parent = PaletteCanvas

local HueCorner = Instance.new("UICorner")
HueCorner.CornerRadius = UDim.new(1, 0)
HueCorner.Parent = HueBar

local HueStroke = Instance.new("UIStroke")
HueStroke.Thickness = 1
HueStroke.Parent = HueBar

local HueGrad = Instance.new("UIGradient")
HueGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 0)),
	ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
	ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
	ColorSequenceKeypoint.new(0.50, Color3.fromRGB(0, 255, 255)),
	ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
	ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
	ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 0)),
})
HueGrad.Parent = HueBar

local HueCursor = Instance.new("Frame")
HueCursor.AnchorPoint = Vector2.new(0.5, 0.5)
HueCursor.Position = UDim2.fromScale(0, 0.5)
HueCursor.Size = UDim2.fromOffset(8, 18)
HueCursor.BackgroundColor3 = Color3.new(1, 1, 1)
HueCursor.BorderSizePixel = 0
HueCursor.ZIndex = 3
HueCursor.Parent = HueBar

local HueCursorCorner = Instance.new("UICorner")
HueCursorCorner.CornerRadius = UDim.new(1, 0)
HueCursorCorner.Parent = HueCursor

local HueCursorStroke = Instance.new("UIStroke")
HueCursorStroke.Color = Color3.new(0, 0, 0)
HueCursorStroke.Thickness = 1
HueCursorStroke.Parent = HueCursor

-- Quick Color Presets
local PresetsRow = Instance.new("Frame")
PresetsRow.Position = UDim2.fromOffset(14, 222)
PresetsRow.Size = UDim2.new(1, -28, 0, 22)
PresetsRow.BackgroundTransparency = 1
PresetsRow.Parent = PaletteCanvas

local PresetsLayout = Instance.new("UIListLayout")
PresetsLayout.FillDirection = Enum.FillDirection.Horizontal
PresetsLayout.Padding = UDim.new(0, 5)
PresetsLayout.Parent = PresetsRow

local PRESET_COLORS = {
	Color3.fromRGB(255, 255, 255),
	Color3.fromRGB(15, 15, 15),
	Color3.fromRGB(255, 65, 65),
	Color3.fromRGB(255, 175, 45),
	Color3.fromRGB(255, 235, 65),
	Color3.fromRGB(70, 235, 120),
	Color3.fromRGB(65, 200, 255),
	Color3.fromRGB(185, 105, 255),
}

-- Preview + Hex Readout
local PreviewSwatch = Instance.new("Frame")
PreviewSwatch.Position = UDim2.fromOffset(14, 258)
PreviewSwatch.Size = UDim2.fromOffset(32, 32)
PreviewSwatch.BorderSizePixel = 0
PreviewSwatch.Parent = PaletteCanvas

local PreviewCorner = Instance.new("UICorner")
PreviewCorner.CornerRadius = UDim.new(0, 8)
PreviewCorner.Parent = PreviewSwatch

local PreviewStroke = Instance.new("UIStroke")
PreviewStroke.Thickness = 1
PreviewStroke.Parent = PreviewSwatch

local HexLabel = Instance.new("TextLabel")
HexLabel.Position = UDim2.fromOffset(56, 258)
HexLabel.Size = UDim2.new(1, -70, 0, 32)
HexLabel.BackgroundTransparency = 1
HexLabel.Font = Enum.Font.RobotoMono
HexLabel.Text = "#FFFFFF"
HexLabel.TextSize = 12
HexLabel.TextXAlignment = Enum.TextXAlignment.Left
HexLabel.Parent = PaletteCanvas

registerTheme(function(t)
	PaletteCanvas.BackgroundColor3 = t.Background
	PaletteCanvas.BackgroundTransparency = Config.BgTransparency
	PaletteStroke.Color = t.Border
	PaletteTitle.TextColor3 = t.TextPrimary
	PaletteCloseBtn.BackgroundColor3 = t.Surface
	PaletteCloseBtn.TextColor3 = t.TextPrimary
	PaletteCloseStroke.Color = t.SubBorder
	SvStroke.Color = t.SubBorder
	HueStroke.Color = t.SubBorder
	PreviewStroke.Color = t.Border
	HexLabel.TextColor3 = t.TextPrimary
end)

local function syncPaletteVisuals()
	local chosen = Color3.fromHSV(curH, curS, curV)
	SvBox.BackgroundColor3 = Color3.fromHSV(curH, 1, 1)
	SvCursor.Position = UDim2.fromScale(curS, 1 - curV)
	HueCursor.Position = UDim2.fromScale(curH, 0.5)
	PreviewSwatch.BackgroundColor3 = chosen
	HexLabel.Text = string.format(
		"#%02X%02X%02X  (%d,%d,%d)",
		math.floor(chosen.R * 255 + 0.5),
		math.floor(chosen.G * 255 + 0.5),
		math.floor(chosen.B * 255 + 0.5),
		math.floor(chosen.R * 255 + 0.5),
		math.floor(chosen.G * 255 + 0.5),
		math.floor(chosen.B * 255 + 0.5)
	)
	if ActiveColorKey then
		Config.Colors[ActiveColorKey] = chosen
		if ActiveSwatchUpdater then
			ActiveSwatchUpdater()
		end
		if ColorChangeListeners[ActiveColorKey] then
			ColorChangeListeners[ActiveColorKey](chosen)
		end
	end
end

for _, presetColor in ipairs(PRESET_COLORS) do
	local PBtn = Instance.new("TextButton")
	PBtn.Size = UDim2.fromOffset(20, 20)
	PBtn.BackgroundColor3 = presetColor
	PBtn.AutoButtonColor = false
	PBtn.Text = ""
	PBtn.Parent = PresetsRow

	local PCorner = Instance.new("UICorner")
	PCorner.CornerRadius = UDim.new(0, 5)
	PCorner.Parent = PBtn

	local PStroke = Instance.new("UIStroke")
	PStroke.Thickness = 1
	PStroke.Parent = PBtn

	registerTheme(function(t)
		PStroke.Color = t.SubBorder
	end)

	PBtn.MouseButton1Click:Connect(function()
		curH, curS, curV = presetColor:ToHSV()
		syncPaletteVisuals()
	end)
end

do
	local dragSv = false
	local dragHue = false

	local function updateSvFromPos(pos)
		local absPos = SvBox.AbsolutePosition
		local absSize = SvBox.AbsoluteSize
		curS = math.clamp((pos.X - absPos.X) / math.max(absSize.X, 1), 0, 1)
		curV = 1 - math.clamp((pos.Y - absPos.Y) / math.max(absSize.Y, 1), 0, 1)
		syncPaletteVisuals()
	end

	local function updateHueFromPos(pos)
		local absPos = HueBar.AbsolutePosition
		local absSize = HueBar.AbsoluteSize
		curH = math.clamp((pos.X - absPos.X) / math.max(absSize.X, 1), 0, 1)
		syncPaletteVisuals()
	end

	SvBox.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragSv = true
			updateSvFromPos(input.Position)
		end
	end)

	HueBar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragHue = true
			updateHueFromPos(input.Position)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			if dragSv then
				updateSvFromPos(input.Position)
			elseif dragHue then
				updateHueFromPos(input.Position)
			end
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragSv = false
			dragHue = false
		end
	end)
end

setPaletteOpen = function(open, colorKey, titleLabel, swatchUpdater)
	PaletteOpen = open
	if open then
		ActiveColorKey = colorKey
		ActiveSwatchUpdater = swatchUpdater
		PaletteTitle.Text = "COLOR // " .. string.upper(titleLabel or colorKey)
		local c = Config.Colors[colorKey] or Color3.new(1, 1, 1)
		curH, curS, curV = c:ToHSV()
		syncPaletteVisuals()

		PaletteCanvas.Visible = true
		PaletteScale.Scale = 0.88
		TweenService:Create(PaletteScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	else
		ActiveColorKey = nil
		ActiveSwatchUpdater = nil
		local tw = TweenService:Create(PaletteScale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0.88 })
		tw:Play()
		tw.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed and not PaletteOpen then
				PaletteCanvas.Visible = false
			end
		end)
	end
end

PaletteCloseBtn.MouseButton1Click:Connect(function()
	setPaletteOpen(false)
end)
end -- end Color Palette block

local function setActiveTab(tabName)
	local changed = (Config.ActiveTab ~= tabName)
	Config.ActiveTab = tabName
	local pages = {
		HOME = HomePage,
		ESP = EspPage,
		MOVEMENT = MovementPage,
		FLING = FlingPage,
		AURA = AuraPage,
		VISUAL = VisualPage,
		SETTINGS = SettingsPage,
	}
	for pKey, page in pairs(pages) do
		local isTarget = (pKey == tabName)
		page.Visible = isTarget
		if isTarget and changed then
			page.Position = UDim2.fromOffset(0, 8)
			TweenService:Create(page, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
				Position = UDim2.fromOffset(0, 0),
			}):Play()
		elseif isTarget then
			page.Position = UDim2.fromOffset(0, 0)
		end
	end

	if not (tabName == "ESP" or tabName == "AURA" or tabName == "VISUAL") and PaletteOpen then
		setPaletteOpen(false)
	end

	local t = Themes[Config.Theme]
	for key, item in pairs(Tabs) do
		local active = (key == tabName)
		item.Btn.BackgroundColor3 = active and t.Accent or t.Background
		item.Btn.BackgroundTransparency = active and 0 or 1
		item.Stroke.Color = active and t.Border or t.SubBorder
		item.Stroke.Thickness = 1
		item.Cutout.Visible = active
		item.Cutout.BackgroundColor3 = t.Background
		item.Lbl.TextColor3 = active and t.TextPrimary or t.TextSecondary
	end
end

registerTheme(function()
	setActiveTab(Config.ActiveTab)
end)

for key, item in pairs(Tabs) do
	item.Btn.MouseButton1Click:Connect(function()
		setActiveTab(key)
	end)
end

--// 0. Home Page (Full Block Grid "KAI" + Custom Mode)
do
	local DEFAULT_KAI = {
		"0000000000000000000000000000000000000",
		"0000000001000100011100011111000000000",
		"0000000001001000100010000100000000000",
		"0000000001010000100010000100000000000",
		"0000000001100000111110000100000000000",
		"0000000001010000100010000100000000000",
		"0000000001001000100010000100000000000",
		"0000000001000100100010011111000000000",
		"0000000000000000000000000000000000000",
	}
	local BLOCK_SIZE = 11
	local BLOCK_GAP = 2
	local COLS = #DEFAULT_KAI[1]
	local ROWS = #DEFAULT_KAI

	local customMode = false
	local painting = false
	local paintTargetState = true
	local GridState = {}

	local function resetGridToKai()
		for r = 1, ROWS do
			GridState[r] = {}
			local rowStr = DEFAULT_KAI[r]
			for c = 1, COLS do
				GridState[r][c] = (rowStr:sub(c, c) == "1")
			end
		end
	end

	local function clearGrid()
		for r = 1, ROWS do
			GridState[r] = {}
			for c = 1, COLS do
				GridState[r][c] = false
			end
		end
	end

	resetGridToKai()

	local LogoCard = Instance.new("Frame")
	LogoCard.Name = "KaiLogoCard"
	LogoCard.Position = UDim2.fromOffset(0, 4)
	LogoCard.Size = UDim2.new(1, 0, 0, 174)
	LogoCard.Parent = HomePage

	local CardCorner = Instance.new("UICorner")
	CardCorner.CornerRadius = UDim.new(0, 12)
	CardCorner.Parent = LogoCard

	local CardStroke = Instance.new("UIStroke")
	CardStroke.Thickness = 1
	CardStroke.Parent = LogoCard

	local GridW = COLS * BLOCK_SIZE + (COLS - 1) * BLOCK_GAP
	local GridH = ROWS * BLOCK_SIZE + (ROWS - 1) * BLOCK_GAP

	local GridHolder = Instance.new("Frame")
	GridHolder.Name = "KaiBlockGrid"
	GridHolder.AnchorPoint = Vector2.new(0.5, 0)
	GridHolder.Position = UDim2.new(0.5, 0, 0, 14)
	GridHolder.Size = UDim2.fromOffset(GridW, GridH)
	GridHolder.BackgroundTransparency = 1
	GridHolder.Parent = LogoCard

	local Blocks = {}
	local function updateAllBlocksVisual()
		local t = Themes[Config.Theme]
		local emptyColor = Config.Theme == "Dark" and Color3.fromRGB(52, 52, 52) or Color3.fromRGB(192, 192, 192)
		for _, b in ipairs(Blocks) do
			local active = GridState[b.Row][b.Col]
			b.Frame.BackgroundColor3 = active and t.Accent or emptyColor
			b.Stroke.Color = active and t.Border or t.SubBorder
		end
	end

	for r = 1, ROWS do
		for c = 1, COLS do
			local Block = Instance.new("TextButton")
			Block.AnchorPoint = Vector2.new(0.5, 0.5)
			Block.Position = UDim2.fromOffset(
				(c - 1) * (BLOCK_SIZE + BLOCK_GAP) + BLOCK_SIZE * 0.5,
				(r - 1) * (BLOCK_SIZE + BLOCK_GAP) + BLOCK_SIZE * 0.5
			)
			Block.Size = UDim2.fromOffset(BLOCK_SIZE, BLOCK_SIZE)
			Block.BorderSizePixel = 0
			Block.AutoButtonColor = false
			Block.Text = ""
			Block.Parent = GridHolder

			local BStroke = Instance.new("UIStroke")
			BStroke.Thickness = 1
			BStroke.Parent = Block

			local BScale = Instance.new("UIScale")
			BScale.Scale = 0
			BScale.Parent = Block

			local rowIdx, colIdx = r, c

			Block.InputBegan:Connect(function(input)
				if customMode and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
					painting = true
					paintTargetState = not GridState[rowIdx][colIdx]
					GridState[rowIdx][colIdx] = paintTargetState
					updateAllBlocksVisual()
				end
			end)

			Block.MouseEnter:Connect(function()
				TweenService:Create(BScale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.18 }):Play()
				if customMode and painting then
					GridState[rowIdx][colIdx] = paintTargetState
					updateAllBlocksVisual()
				end
			end)

			Block.MouseLeave:Connect(function()
				TweenService:Create(BScale, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			end)

			table.insert(Blocks, { Frame = Block, Stroke = BStroke, Scale = BScale, Row = r, Col = c })
		end
	end

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			painting = false
		end
	end)

	task.spawn(function()
		for _, b in ipairs(Blocks) do
			task.delay((b.Col - 1) * 0.02, function()
				if b.Scale.Parent then
					TweenService:Create(b.Scale, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				end
			end)
		end
	end)

	-- Bottom Control Bar inside LogoCard
	local WelcomeLbl = Instance.new("TextLabel")
	WelcomeLbl.AnchorPoint = Vector2.new(0, 1)
	WelcomeLbl.Position = UDim2.new(0, 12, 1, -10)
	WelcomeLbl.Size = UDim2.new(1, -240, 0, 22)
	WelcomeLbl.BackgroundTransparency = 1
	WelcomeLbl.Font = Enum.Font.RobotoMono
	WelcomeLbl.Text = "KAI // " .. string.upper(LocalPlayer.DisplayName)
	WelcomeLbl.TextSize = 10
	WelcomeLbl.TextTruncate = Enum.TextTruncate.AtEnd
	WelcomeLbl.TextXAlignment = Enum.TextXAlignment.Left
	WelcomeLbl.Parent = LogoCard

	local function makeMiniBtn(text, xRight, width)
		local Btn = Instance.new("TextButton")
		Btn.AnchorPoint = Vector2.new(1, 1)
		Btn.Position = UDim2.new(1, xRight, 1, -9)
		Btn.Size = UDim2.fromOffset(width, 22)
		Btn.AutoButtonColor = false
		Btn.BackgroundTransparency = 1
		Btn.Font = Enum.Font.RobotoMono
		Btn.Text = text
		Btn.TextSize = 10
		Btn.Parent = LogoCard

		local C = Instance.new("UICorner")
		C.CornerRadius = UDim.new(0, 6)
		C.Parent = Btn

		local S = Instance.new("UIStroke")
		S.Thickness = 1
		S.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		S.Parent = Btn
		return Btn, S
	end

	local CustomBtn, CustomStroke = makeMiniBtn("CUSTOM: OFF", -12, 86)
	local ResetBtn, ResetStroke = makeMiniBtn("RESET KAI", -104, 68)
	local ClearBtn, ClearStroke = makeMiniBtn("CLEAR", -178, 52)
	ResetBtn.Visible = false
	ClearBtn.Visible = false

	local function refreshHomeTheme()
		local t = Themes[Config.Theme]
		local surfaceAlpha = math.clamp(Config.BgTransparency * 0.78, 0, 0.85)
		LogoCard.BackgroundColor3 = t.Surface
		LogoCard.BackgroundTransparency = surfaceAlpha
		CardStroke.Color = t.SubBorder
		WelcomeLbl.TextColor3 = t.TextSecondary

		CustomBtn.Text = customMode and "CUSTOM: ON" or "CUSTOM: OFF"
		CustomBtn.TextColor3 = customMode and t.TextPrimary or t.TextSecondary
		CustomStroke.Color = customMode and t.Border or t.SubBorder
		CustomStroke.Thickness = customMode and 1.5 or 1

		ResetBtn.TextColor3 = t.TextSecondary
		ResetStroke.Color = t.SubBorder
		ClearBtn.TextColor3 = t.TextSecondary
		ClearStroke.Color = t.SubBorder

		updateAllBlocksVisual()
	end

	CustomBtn.MouseButton1Click:Connect(function()
		customMode = not customMode
		ResetBtn.Visible = customMode
		ClearBtn.Visible = customMode
		refreshHomeTheme()
	end)

	ResetBtn.MouseButton1Click:Connect(function()
		resetGridToKai()
		updateAllBlocksVisual()
	end)

	ClearBtn.MouseButton1Click:Connect(function()
		clearGrid()
		updateAllBlocksVisual()
	end)

	-- Bottom Info Cards
	local InfoRow = Instance.new("Frame")
	InfoRow.Position = UDim2.fromOffset(0, 188)
	InfoRow.Size = UDim2.new(1, 0, 0, 104)
	InfoRow.BackgroundTransparency = 1
	InfoRow.Parent = HomePage

	local InfoLayout = Instance.new("UIListLayout")
	InfoLayout.FillDirection = Enum.FillDirection.Horizontal
	InfoLayout.Padding = UDim.new(0, 8)
	InfoLayout.Parent = InfoRow

	local function makeInfoCard(title, body)
		local Card = Instance.new("Frame")
		Card.Size = UDim2.new(0.5, -4, 1, 0)
		Card.Parent = InfoRow

		local CC = Instance.new("UICorner")
		CC.CornerRadius = UDim.new(0, 10)
		CC.Parent = Card

		local CS = Instance.new("UIStroke")
		CS.Thickness = 1
		CS.Parent = Card

		local T = Instance.new("TextLabel")
		T.Position = UDim2.fromOffset(12, 10)
		T.Size = UDim2.new(1, -24, 0, 16)
		T.BackgroundTransparency = 1
		T.Font = Enum.Font.SourceSansSemibold
		T.Text = title
		T.TextSize = 12
		T.TextXAlignment = Enum.TextXAlignment.Left
		T.Parent = Card

		local B = Instance.new("TextLabel")
		B.Position = UDim2.fromOffset(12, 30)
		B.Size = UDim2.new(1, -24, 1, -38)
		B.BackgroundTransparency = 1
		B.Font = Enum.Font.RobotoMono
		B.Text = body
		B.TextSize = 10
		B.TextWrapped = true
		B.TextXAlignment = Enum.TextXAlignment.Left
		B.TextYAlignment = Enum.TextYAlignment.Top
		B.Parent = Card

		registerTheme(function(th)
			local surfaceAlpha = math.clamp(Config.BgTransparency * 0.78, 0, 0.85)
			Card.BackgroundColor3 = th.Surface
			Card.BackgroundTransparency = surfaceAlpha
			CS.Color = th.SubBorder
			T.TextColor3 = th.TextPrimary
			B.TextColor3 = th.TextSecondary
		end)
	end

	makeInfoCard("CONTROLS", "[RIGHT SHIFT]  Pop-Out / Hide UI\n[CUSTOM MODE]  Click / Drag Blocks\n[COLOR BOX]    Open Right Palette")
	makeInfoCard("MODULES", "ESP       Box / Skeleton / Head / HP\nMOVEMENT  Spin / Fly / Noclip / Speed\nFLING     Multi-Target Fling\nSETTINGS  Theme / Opacity / Save")

	registerTheme(refreshHomeTheme)
end -- end Home Page block

--// 3. Multi-Target Fling Tab Controls (Scoped in do-end)
do
	local FlingLayout = Instance.new("UIListLayout")
	FlingLayout.Padding = UDim.new(0, 7)
	FlingLayout.SortOrder = Enum.SortOrder.LayoutOrder
	FlingLayout.Parent = FlingPage

	local StatusBarRow = Instance.new("Frame")
	StatusBarRow.Size = UDim2.new(1, 0, 0, 22)
	StatusBarRow.BackgroundTransparency = 1
	StatusBarRow.LayoutOrder = 1
	StatusBarRow.Parent = FlingPage

	local FlingStatusLbl = Instance.new("TextLabel")
	FlingStatusLbl.Size = UDim2.fromScale(1, 1)
	FlingStatusLbl.BackgroundTransparency = 1
	FlingStatusLbl.Font = Enum.Font.RobotoMono
	FlingStatusLbl.Text = "0 target(s) selected"
	FlingStatusLbl.TextSize = 11
	FlingStatusLbl.TextXAlignment = Enum.TextXAlignment.Left
	FlingStatusLbl.Parent = StatusBarRow

	local FlingListFrame = Instance.new("Frame")
	FlingListFrame.Size = UDim2.new(1, 0, 0, 178)
	FlingListFrame.LayoutOrder = 2
	FlingListFrame.Parent = FlingPage

	local ListCorner = Instance.new("UICorner")
	ListCorner.CornerRadius = UDim.new(0, 10)
	ListCorner.Parent = FlingListFrame

	local ListStroke = Instance.new("UIStroke")
	ListStroke.Thickness = 1
	ListStroke.Parent = FlingListFrame

	local PlayerScroll = Instance.new("ScrollingFrame")
	PlayerScroll.Position = UDim2.fromOffset(6, 6)
	PlayerScroll.Size = UDim2.new(1, -12, 1, -12)
	PlayerScroll.BackgroundTransparency = 1
	PlayerScroll.BorderSizePixel = 0
	PlayerScroll.ScrollBarThickness = 2
	PlayerScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	PlayerScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	PlayerScroll.Parent = FlingListFrame

	local ScrollLayout = Instance.new("UIListLayout")
	ScrollLayout.Padding = UDim.new(0, 4)
	ScrollLayout.SortOrder = Enum.SortOrder.LayoutOrder
	ScrollLayout.Parent = PlayerScroll

	local ActionRow1 = Instance.new("Frame")
	ActionRow1.Size = UDim2.new(1, 0, 0, 36)
	ActionRow1.BackgroundTransparency = 1
	ActionRow1.LayoutOrder = 3
	ActionRow1.Parent = FlingPage

	local Act1Layout = Instance.new("UIListLayout")
	Act1Layout.FillDirection = Enum.FillDirection.Horizontal
	Act1Layout.Padding = UDim.new(0, 8)
	Act1Layout.Parent = ActionRow1

	local ActionRow2 = Instance.new("Frame")
	ActionRow2.Size = UDim2.new(1, 0, 0, 30)
	ActionRow2.BackgroundTransparency = 1
	ActionRow2.LayoutOrder = 4
	ActionRow2.Parent = FlingPage

	local Act2Layout = Instance.new("UIListLayout")
	Act2Layout.FillDirection = Enum.FillDirection.Horizontal
	Act2Layout.Padding = UDim.new(0, 8)
	Act2Layout.Parent = ActionRow2

	local function makeFlingBtn(parent, widthScale, widthOff, text, isPrimary)
		local Btn = Instance.new("TextButton")
		Btn.Size = UDim2.new(widthScale, widthOff, 1, 0)
		Btn.AutoButtonColor = false
		Btn.BackgroundTransparency = 1
		Btn.Font = Enum.Font.SourceSansSemibold
		Btn.Text = text
		Btn.TextSize = 11
		Btn.Parent = parent

		local C = Instance.new("UICorner")
		C.CornerRadius = UDim.new(0, 8)
		C.Parent = Btn

		local S = Instance.new("UIStroke")
		S.Thickness = isPrimary and 1.6 or 1
		S.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		S.Parent = Btn

		registerTheme(function(t)
			Btn.TextColor3 = isPrimary and t.TextPrimary or t.TextSecondary
			S.Color = isPrimary and t.Border or t.SubBorder
		end)
		return Btn
	end

	local StartFlingBtn = makeFlingBtn(ActionRow1, 0.5, -4, "START FLING", true)
	local StopFlingBtn = makeFlingBtn(ActionRow1, 0.5, -4, "STOP FLING", false)
	local SelectAllBtn = makeFlingBtn(ActionRow2, 1 / 3, -5, "SELECT ALL", false)
	local DeselectAllBtn = makeFlingBtn(ActionRow2, 1 / 3, -5, "DESELECT ALL", false)
	local RefreshBtn = makeFlingBtn(ActionRow2, 1 / 3, -5, "REFRESH", false)

	local SelectedTargets = {}
	local PlayerCheckboxes = {}
	local FlingActive = false

	local env = (type(getgenv) == "function" and getgenv()) or _G
	env.OldPos = nil
	env.FPDH = Workspace.FallenPartsDestroyHeight

	registerTheme(function(t)
		local surfaceAlpha = math.clamp(Config.BgTransparency * 0.78, 0, 0.85)
		FlingListFrame.BackgroundColor3 = t.Surface
		FlingListFrame.BackgroundTransparency = surfaceAlpha
		ListStroke.Color = t.SubBorder
		PlayerScroll.ScrollBarImageColor3 = t.SubBorder
		FlingStatusLbl.TextColor3 = FlingActive and t.TextPrimary or t.TextSecondary
	end)

	local function countTargets()
		local c = 0
		for _ in pairs(SelectedTargets) do
			c += 1
		end
		return c
	end

	local function updateFlingStatus()
		local count = countTargets()
		local t = Themes[Config.Theme]
		if FlingActive then
			FlingStatusLbl.Text = "FLINGING " .. tostring(count) .. " TARGET(S)..."
			FlingStatusLbl.TextColor3 = t.TextPrimary
		else
			FlingStatusLbl.Text = tostring(count) .. " target(s) selected"
			FlingStatusLbl.TextColor3 = t.TextSecondary
		end
	end

	local function refreshFlingPlayers()
		for _, child in ipairs(PlayerScroll:GetChildren()) do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		table.clear(PlayerCheckboxes)

		local list = Players:GetPlayers()
		table.sort(list, function(a, b)
			return a.Name:lower() < b.Name:lower()
		end)

		local t = Themes[Config.Theme]
		local surfaceAlpha = math.clamp(Config.BgTransparency * 0.78, 0, 0.85)
		local idx = 0

		for _, plr in ipairs(list) do
			if plr ~= LocalPlayer then
				idx += 1
				local isSel = SelectedTargets[plr.Name] ~= nil

				local Entry = Instance.new("TextButton")
				Entry.Size = UDim2.new(1, -4, 0, 28)
				Entry.AutoButtonColor = false
				Entry.BackgroundColor3 = t.Background
				Entry.BackgroundTransparency = surfaceAlpha
				Entry.Text = ""
				Entry.LayoutOrder = idx
				Entry.Parent = PlayerScroll

				local EC = Instance.new("UICorner")
				EC.CornerRadius = UDim.new(0, 6)
				EC.Parent = Entry

				local ES = Instance.new("UIStroke")
				ES.Thickness = isSel and 1.5 or 1
				ES.Color = isSel and t.Border or t.SubBorder
				ES.Parent = Entry

				local BoxLbl = Instance.new("TextLabel")
				BoxLbl.AnchorPoint = Vector2.new(0, 0.5)
				BoxLbl.Position = UDim2.new(0, 8, 0.5, 0)
				BoxLbl.Size = UDim2.fromOffset(18, 18)
				BoxLbl.BackgroundTransparency = 1
				BoxLbl.Font = Enum.Font.RobotoMono
				BoxLbl.Text = isSel and "[X]" or "[ ]"
				BoxLbl.TextSize = 11
				BoxLbl.TextColor3 = isSel and t.TextPrimary or t.TextSecondary
				BoxLbl.Parent = Entry

				local NameLbl = Instance.new("TextLabel")
				NameLbl.Position = UDim2.fromOffset(34, 0)
				NameLbl.Size = UDim2.new(1, -42, 1, 0)
				NameLbl.BackgroundTransparency = 1
				NameLbl.Font = Enum.Font.RobotoMono
				NameLbl.Text = plr.DisplayName ~= plr.Name and (plr.DisplayName .. " (@" .. plr.Name .. ")") or plr.Name
				NameLbl.TextSize = 11
				NameLbl.TextTruncate = Enum.TextTruncate.AtEnd
				NameLbl.TextColor3 = isSel and t.TextPrimary or t.TextSecondary
				NameLbl.TextXAlignment = Enum.TextXAlignment.Left
				NameLbl.Parent = Entry

				PlayerCheckboxes[plr.Name] = { BoxLbl = BoxLbl, NameLbl = NameLbl, Stroke = ES }

				Entry.MouseButton1Click:Connect(function()
					local curT = Themes[Config.Theme]
					if SelectedTargets[plr.Name] then
						SelectedTargets[plr.Name] = nil
						BoxLbl.Text = "[ ]"
						BoxLbl.TextColor3 = curT.TextSecondary
						NameLbl.TextColor3 = curT.TextSecondary
						ES.Color = curT.SubBorder
						ES.Thickness = 1
					else
						SelectedTargets[plr.Name] = plr
						BoxLbl.Text = "[X]"
						BoxLbl.TextColor3 = curT.TextPrimary
						NameLbl.TextColor3 = curT.TextPrimary
						ES.Color = curT.Border
						ES.Thickness = 1.5
					end
					updateFlingStatus()
				end)
			end
		end
	end

	registerTheme(refreshFlingPlayers)

	local function toggleAll(selectAll)
		local t = Themes[Config.Theme]
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer then
				local cb = PlayerCheckboxes[plr.Name]
				if selectAll then
					SelectedTargets[plr.Name] = plr
					if cb then
						cb.BoxLbl.Text = "[X]"
						cb.BoxLbl.TextColor3 = t.TextPrimary
						cb.NameLbl.TextColor3 = t.TextPrimary
						cb.Stroke.Color = t.Border
						cb.Stroke.Thickness = 1.5
					end
				else
					SelectedTargets[plr.Name] = nil
					if cb then
						cb.BoxLbl.Text = "[ ]"
						cb.BoxLbl.TextColor3 = t.TextSecondary
						cb.NameLbl.TextColor3 = t.TextSecondary
						cb.Stroke.Color = t.SubBorder
						cb.Stroke.Thickness = 1
					end
				end
			end
		end
		updateFlingStatus()
	end

	local function skidFling(TargetPlayer)
		local Character = LocalPlayer.Character
		local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
		local RootPart = Humanoid and Humanoid.RootPart
		local TCharacter = TargetPlayer.Character
		if not TCharacter or not Character or not Humanoid or not RootPart then
			return
		end

		local THumanoid = TCharacter:FindFirstChildOfClass("Humanoid")
		local TRootPart = THumanoid and THumanoid.RootPart
		local THead = TCharacter:FindFirstChild("Head")
		local Accessory = TCharacter:FindFirstChildOfClass("Accessory")
		local Handle = Accessory and Accessory:FindFirstChild("Handle")

		if RootPart.Velocity.Magnitude < 50 then
			env.OldPos = RootPart.CFrame
		end
		if THumanoid and THumanoid.Sit then
			return
		end

		if THead then
			Workspace.CurrentCamera.CameraSubject = THead
		elseif Handle then
			Workspace.CurrentCamera.CameraSubject = Handle
		elseif THumanoid and TRootPart then
			Workspace.CurrentCamera.CameraSubject = THumanoid
		end

		if not TCharacter:FindFirstChildWhichIsA("BasePart") then
			return
		end

		local function FPos(BasePart, Pos, Ang)
			RootPart.CFrame = CFrame.new(BasePart.Position) * Pos * Ang
			if Character.PrimaryPart then
				Character:SetPrimaryPartCFrame(CFrame.new(BasePart.Position) * Pos * Ang)
			end
			RootPart.Velocity = Vector3.new(9e7, 9e7 * 10, 9e7)
			RootPart.RotVelocity = Vector3.new(9e8, 9e8, 9e8)
		end

		local function SFBasePart(BasePart)
			local TimeToWait = 2
			local StartTime = tick()
			local Angle = 0
			repeat
				if RootPart and THumanoid and BasePart and BasePart.Parent then
					if BasePart.Velocity.Magnitude < 50 then
						Angle += 100
						FPos(BasePart, CFrame.new(0, 1.5, 0) + THumanoid.MoveDirection * BasePart.Velocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle), 0, 0))
						task.wait()
						FPos(BasePart, CFrame.new(0, -1.5, 0) + THumanoid.MoveDirection * BasePart.Velocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle), 0, 0))
						task.wait()
						FPos(BasePart, CFrame.new(0, 1.5, 0) + THumanoid.MoveDirection * BasePart.Velocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle), 0, 0))
						task.wait()
						FPos(BasePart, CFrame.new(0, -1.5, 0) + THumanoid.MoveDirection * BasePart.Velocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle), 0, 0))
						task.wait()
					else
						FPos(BasePart, CFrame.new(0, 1.5, THumanoid.WalkSpeed), CFrame.Angles(math.rad(90), 0, 0))
						task.wait()
						FPos(BasePart, CFrame.new(0, -1.5, -THumanoid.WalkSpeed), CFrame.Angles(0, 0, 0))
						task.wait()
						FPos(BasePart, CFrame.new(0, -1.5, 0), CFrame.Angles(math.rad(90), 0, 0))
						task.wait()
						FPos(BasePart, CFrame.new(0, -1.5, 0), CFrame.Angles(0, 0, 0))
						task.wait()
					end
				end
			until StartTime + TimeToWait < tick() or not FlingActive or not BasePart.Parent
		end

		pcall(function()
			Workspace.FallenPartsDestroyHeight = 0 / 0
		end)

		local BV = Instance.new("BodyVelocity")
		BV.Parent = RootPart
		BV.Velocity = Vector3.zero
		BV.MaxForce = Vector3.new(9e9, 9e9, 9e9)

		Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
		if TRootPart then
			SFBasePart(TRootPart)
		elseif THead then
			SFBasePart(THead)
		elseif Handle then
			SFBasePart(Handle)
		end

		BV:Destroy()
		Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
		Workspace.CurrentCamera.CameraSubject = Humanoid

		if env.OldPos then
			repeat
				RootPart.CFrame = env.OldPos * CFrame.new(0, 0.5, 0)
				if Character.PrimaryPart then
					Character:SetPrimaryPartCFrame(env.OldPos * CFrame.new(0, 0.5, 0))
				end
				Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
				for _, part in ipairs(Character:GetChildren()) do
					if part:IsA("BasePart") then
						part.Velocity = Vector3.zero
						part.RotVelocity = Vector3.zero
					end
				end
				task.wait()
			until (RootPart.Position - env.OldPos.Position).Magnitude < 25 or not RootPart.Parent
			pcall(function()
				Workspace.FallenPartsDestroyHeight = env.FPDH
			end)
		end
	end

	StartFlingBtn.MouseButton1Click:Connect(function()
		if FlingActive then
			return
		end
		if countTargets() == 0 then
			FlingStatusLbl.Text = "NO TARGETS SELECTED!"
			task.delay(1.5, updateFlingStatus)
			return
		end
		FlingActive = true
		updateFlingStatus()
		task.spawn(function()
			while FlingActive and ScreenGui.Parent do
				local validTargets = {}
				for name, plr in pairs(SelectedTargets) do
					if plr and plr.Parent then
						validTargets[name] = plr
					else
						SelectedTargets[name] = nil
					end
				end
				for _, plr in pairs(validTargets) do
					if not FlingActive or not ScreenGui.Parent then
						break
					end
					pcall(skidFling, plr)
					task.wait(0.1)
				end
				updateFlingStatus()
				task.wait(0.4)
			end
		end)
	end)

	StopFlingBtn.MouseButton1Click:Connect(function()
		FlingActive = false
		updateFlingStatus()
	end)

	SelectAllBtn.MouseButton1Click:Connect(function()
		toggleAll(true)
	end)

	DeselectAllBtn.MouseButton1Click:Connect(function()
		toggleAll(false)
	end)

	RefreshBtn.MouseButton1Click:Connect(refreshFlingPlayers)

	Players.PlayerAdded:Connect(refreshFlingPlayers)
	Players.PlayerRemoving:Connect(function(plr)
		SelectedTargets[plr.Name] = nil
		refreshFlingPlayers()
		updateFlingStatus()
	end)

	refreshFlingPlayers()
	updateFlingStatus()
end -- end Fling Tab block

--// Reusable Grid Row (2-Column Landscape)
local function createGridRow(parentContainer, layoutOrder)
	local RowFrame = Instance.new("Frame")
	RowFrame.Name = "GridRow_" .. tostring(layoutOrder)
	RowFrame.Size = UDim2.new(1, 0, 0, 44)
	RowFrame.AutomaticSize = Enum.AutomaticSize.Y
	RowFrame.BackgroundTransparency = 1
	RowFrame.LayoutOrder = layoutOrder
	RowFrame.Parent = parentContainer

	local RowLayout = Instance.new("UIListLayout")
	RowLayout.FillDirection = Enum.FillDirection.Horizontal
	RowLayout.Padding = UDim.new(0, 8)
	RowLayout.VerticalAlignment = Enum.VerticalAlignment.Top
	RowLayout.Parent = RowFrame

	return RowFrame
end

--// Reusable Feature Row (with optional Color Swatch + Expandable Mode Drawer below)
local function createFeatureItem(opts)
	--[[
		opts = {
			Parent = EspPage / SettingsPage / GridRow,
			HalfWidth = boolean?,
			Label = string,
			SubText = string,
			ConfigKey = string,
			ColorKey = string? (shows color swatch next to toggle),
			Modes = { { Text = "SIDE BAR", Short = "BAR", Value = "Bar" }, ... }?,
			ModeKey = string?,
			LayoutOrder = number?,
			OnChanged = function?,
		}
	]]
	local Wrapper = Instance.new("Frame")
	Wrapper.Name = opts.ConfigKey .. "Item"
	Wrapper.Size = opts.HalfWidth and UDim2.new(0.5, -4, 0, 44) or UDim2.new(1, 0, 0, 44)
	Wrapper.AutomaticSize = Enum.AutomaticSize.Y
	Wrapper.BackgroundTransparency = 1
	if opts.LayoutOrder then
		Wrapper.LayoutOrder = opts.LayoutOrder
	end
	Wrapper.Parent = opts.Parent

	local WrapperLayout = Instance.new("UIListLayout")
	WrapperLayout.Padding = UDim.new(0, 4)
	WrapperLayout.SortOrder = Enum.SortOrder.LayoutOrder
	WrapperLayout.Parent = Wrapper

	local Row = Instance.new("TextButton")
	Row.Name = "HeaderRow"
	Row.Size = UDim2.new(1, 0, 0, 44)
	Row.AutoButtonColor = false
	Row.Text = ""
	Row.LayoutOrder = 1
	Row.Parent = Wrapper

	local RowCorner = Instance.new("UICorner")
	RowCorner.CornerRadius = UDim.new(0, 10)
	RowCorner.Parent = Row

	local RowStroke = Instance.new("UIStroke")
	RowStroke.Thickness = 1
	RowStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	RowStroke.Parent = Row

	local ActiveBar = Instance.new("Frame")
	ActiveBar.Name = "ActiveBar"
	ActiveBar.AnchorPoint = Vector2.new(0, 0.5)
	ActiveBar.Position = UDim2.new(0, 4, 0.5, 0)
	ActiveBar.Size = UDim2.fromOffset(3, 8)
	ActiveBar.BorderSizePixel = 0
	ActiveBar.Parent = Row

	local ActiveBarCorner = Instance.new("UICorner")
	ActiveBarCorner.CornerRadius = UDim.new(1, 0)
	ActiveBarCorner.Parent = ActiveBar

	local labelRightPad = opts.HalfWidth and -142 or -174
	local Label = Instance.new("TextLabel")
	Label.Position = UDim2.fromOffset(12, opts.SubText and 6 or 0)
	Label.Size = UDim2.new(1, labelRightPad, 0, opts.SubText and 16 or 44)
	Label.BackgroundTransparency = 1
	Label.Font = Enum.Font.SourceSansSemibold
	Label.Text = opts.Label
	Label.TextSize = 13
	Label.TextXAlignment = Enum.TextXAlignment.Left
	Label.Parent = Row

	local SubLabel
	if opts.SubText then
		SubLabel = Instance.new("TextLabel")
		SubLabel.Position = UDim2.fromOffset(12, 23)
		SubLabel.Size = UDim2.new(1, labelRightPad, 0, 12)
		SubLabel.BackgroundTransparency = 1
		SubLabel.Font = Enum.Font.RobotoMono
		SubLabel.Text = opts.SubText
		SubLabel.TextSize = 9
		SubLabel.TextXAlignment = Enum.TextXAlignment.Left
		SubLabel.Parent = Row
	end

	-- Toggle Switch (far right)
	local Track = Instance.new("Frame")
	Track.AnchorPoint = Vector2.new(1, 0.5)
	Track.Position = UDim2.new(1, -10, 0.5, 0)
	Track.Size = UDim2.fromOffset(38, 20)
	Track.BorderSizePixel = 0
	Track.Parent = Row

	local TrackCorner = Instance.new("UICorner")
	TrackCorner.CornerRadius = UDim.new(1, 0)
	TrackCorner.Parent = Track

	local Knob = Instance.new("Frame")
	Knob.AnchorPoint = Vector2.new(0, 0.5)
	Knob.Size = UDim2.fromOffset(14, 14)
	Knob.BorderSizePixel = 0
	Knob.Parent = Track

	local KnobCorner = Instance.new("UICorner")
	KnobCorner.CornerRadius = UDim.new(1, 0)
	KnobCorner.Parent = Knob

	local nextRightOffset = -56

	-- Color Swatch Button (left of toggle)
	local SwatchBtn, SwatchStroke
	local function updateSwatchVisual()
		if SwatchBtn and opts.ColorKey then
			SwatchBtn.BackgroundColor3 = Config.Colors[opts.ColorKey] or Color3.new(1, 1, 1)
		end
	end

	if opts.ColorKey then
		SwatchBtn = Instance.new("TextButton")
		SwatchBtn.Name = "ColorSwatch"
		SwatchBtn.AnchorPoint = Vector2.new(1, 0.5)
		SwatchBtn.Position = UDim2.new(1, nextRightOffset, 0.5, 0)
		SwatchBtn.Size = UDim2.fromOffset(22, 22)
		SwatchBtn.AutoButtonColor = false
		SwatchBtn.Text = ""
		SwatchBtn.ZIndex = 3
		SwatchBtn.Parent = Row

		local SwatchCorner = Instance.new("UICorner")
		SwatchCorner.CornerRadius = UDim.new(0, 6)
		SwatchCorner.Parent = SwatchBtn

		SwatchStroke = Instance.new("UIStroke")
		SwatchStroke.Thickness = 1.2
		SwatchStroke.Parent = SwatchBtn

		updateSwatchVisual()
		nextRightOffset -= 30

		SwatchBtn.MouseButton1Click:Connect(function()
			if PaletteOpen and ActiveColorKey == opts.ColorKey then
				setPaletteOpen(false)
			else
				setPaletteOpen(true, opts.ColorKey, opts.Label, updateSwatchVisual)
			end
		end)
	end

	-- Expandable Mode Pill + Drawer below Row
	local ModePill, ModePillStroke
	local Drawer, DrawerStroke
	local ModeButtons = {}
	local drawerExpanded = false

	if opts.Modes and opts.ModeKey then
		ModePill = Instance.new("TextButton")
		ModePill.Name = "ModePill"
		ModePill.AnchorPoint = Vector2.new(1, 0.5)
		ModePill.Position = UDim2.new(1, nextRightOffset, 0.5, 0)
		ModePill.Size = UDim2.fromOffset(opts.HalfWidth and 68 or 92, 22)
		ModePill.AutoButtonColor = false
		ModePill.Font = Enum.Font.RobotoMono
		ModePill.TextSize = 10
		ModePill.ZIndex = 3
		ModePill.Parent = Row

		local PillCorner = Instance.new("UICorner")
		PillCorner.CornerRadius = UDim.new(0, 6)
		PillCorner.Parent = ModePill

		ModePillStroke = Instance.new("UIStroke")
		ModePillStroke.Thickness = 1
		ModePillStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		ModePillStroke.Parent = ModePill

		Drawer = Instance.new("Frame")
		Drawer.Name = "ModeDrawer"
		Drawer.Size = UDim2.new(1, 0, 0, 0)
		Drawer.ClipsDescendants = true
		Drawer.Visible = false
		Drawer.LayoutOrder = 2
		Drawer.Parent = Wrapper

		local DrawerCorner = Instance.new("UICorner")
		DrawerCorner.CornerRadius = UDim.new(0, 8)
		DrawerCorner.Parent = Drawer

		DrawerStroke = Instance.new("UIStroke")
		DrawerStroke.Thickness = 1
		DrawerStroke.Parent = Drawer

		local DrawerInner = Instance.new("Frame")
		DrawerInner.Position = UDim2.fromOffset(8, 6)
		DrawerInner.Size = UDim2.new(1, -16, 0, 28)
		DrawerInner.BackgroundTransparency = 1
		DrawerInner.Parent = Drawer

		local DrawerLayout = Instance.new("UIListLayout")
		DrawerLayout.FillDirection = Enum.FillDirection.Horizontal
		DrawerLayout.Padding = UDim.new(0, 6)
		DrawerLayout.Parent = DrawerInner

		local count = #opts.Modes
		for _, modeOpt in ipairs(opts.Modes) do
			local MBtn = Instance.new("TextButton")
			MBtn.Size = UDim2.new(1 / count, -math.floor(6 * (count - 1) / count), 1, 0)
			MBtn.AutoButtonColor = false
			MBtn.Font = Enum.Font.SourceSansSemibold
			MBtn.Text = modeOpt.Text
			MBtn.TextSize = 11
			MBtn.Parent = DrawerInner

			local MCorner = Instance.new("UICorner")
			MCorner.CornerRadius = UDim.new(0, 6)
			MCorner.Parent = MBtn

			local MStroke = Instance.new("UIStroke")
			MStroke.Thickness = 1
			MStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			MStroke.Parent = MBtn

			table.insert(ModeButtons, { Btn = MBtn, Stroke = MStroke, Option = modeOpt })

			MBtn.MouseButton1Click:Connect(function()
				Config[opts.ModeKey] = modeOpt.Value
				applyTheme(Config.Theme)
			end)
		end

		ModePill.MouseButton1Click:Connect(function()
			drawerExpanded = not drawerExpanded
			if drawerExpanded then
				Drawer.Visible = true
				TweenService:Create(Drawer, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
					Size = UDim2.new(1, 0, 0, 40),
				}):Play()
			else
				local tw = TweenService:Create(Drawer, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
					Size = UDim2.new(1, 0, 0, 0),
				})
				tw:Play()
				tw.Completed:Connect(function(state)
					if state == Enum.PlaybackState.Completed and not drawerExpanded then
						Drawer.Visible = false
					end
				end)
			end
			applyTheme(Config.Theme)
		end)
	end

	local hovered = false

	local function refresh(animate)
		local t = Themes[Config.Theme]
		local on = Config[opts.ConfigKey]
		local surfaceAlpha = math.clamp(Config.BgTransparency * 0.78, 0, 0.85)

		Row.BackgroundColor3 = hovered and t.SurfaceHover or t.Surface
		Row.BackgroundTransparency = surfaceAlpha
		RowStroke.Color = on and t.Border or t.SubBorder
		Label.TextColor3 = t.TextPrimary
		if SubLabel then
			SubLabel.TextColor3 = t.TextSecondary
		end
		if SwatchStroke then
			SwatchStroke.Color = t.Border
			updateSwatchVisual()
		end

		if ModePill and opts.ModeKey then
			local curMode = Config[opts.ModeKey]
			local displayMode = tostring(curMode)
			for _, m in ipairs(opts.Modes) do
				if m.Value == curMode then
					displayMode = m.Short or m.Text
					break
				end
			end
			ModePill.Text = displayMode .. (drawerExpanded and " [^]" or " [v]")
			ModePill.BackgroundColor3 = t.SubSurface
			ModePill.BackgroundTransparency = surfaceAlpha
			ModePill.TextColor3 = t.TextPrimary
			ModePillStroke.Color = drawerExpanded and t.Border or t.SubBorder

			if Drawer then
				Drawer.BackgroundColor3 = t.SubSurface
				Drawer.BackgroundTransparency = surfaceAlpha
				DrawerStroke.Color = t.SubBorder
				for _, mb in ipairs(ModeButtons) do
					local selected = Config[opts.ModeKey] == mb.Option.Value
					mb.Btn.BackgroundTransparency = 1
					mb.Btn.TextColor3 = selected and t.TextPrimary or t.TextSecondary
					mb.Stroke.Color = selected and t.Border or t.SubBorder
					mb.Stroke.Thickness = selected and 1.8 or 1
				end
			end
		end

		local targetTrack = on and t.Accent or t.ToggleOff
		local targetKnob = on and t.ToggleKnobOn or t.ToggleKnobOff
		local targetPos = on and UDim2.new(0, 21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
		local targetBarSize = on and UDim2.fromOffset(3, 22) or UDim2.fromOffset(3, 8)
		local targetBarColor = on and t.Accent or t.SubBorder

		if animate then
			local info = TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			TweenService:Create(Track, info, { BackgroundColor3 = targetTrack }):Play()
			TweenService:Create(Knob, info, { BackgroundColor3 = targetKnob, Position = targetPos }):Play()
			TweenService:Create(ActiveBar, info, { Size = targetBarSize, BackgroundColor3 = targetBarColor }):Play()
		else
			Track.BackgroundColor3 = targetTrack
			Knob.BackgroundColor3 = targetKnob
			Knob.Position = targetPos
			ActiveBar.Size = targetBarSize
			ActiveBar.BackgroundColor3 = targetBarColor
		end
	end

	registerTheme(function()
		refresh(false)
	end)

	Row.MouseEnter:Connect(function()
		hovered = true
		TweenService:Create(Row, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundColor3 = Themes[Config.Theme].SurfaceHover,
		}):Play()
	end)

	Row.MouseLeave:Connect(function()
		hovered = false
		TweenService:Create(Row, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundColor3 = Themes[Config.Theme].Surface,
		}):Play()
	end)

	Row.MouseButton1Click:Connect(function()
		Config[opts.ConfigKey] = not Config[opts.ConfigKey]
		refresh(true)
		if opts.OnChanged then
			opts.OnChanged(Config[opts.ConfigKey])
		end
	end)

	return Wrapper
end

--// UI Background Transparency Slider (0% - 90%)
local function createTransparencySlider(parentContainer, layoutOrder)
	local Card = Instance.new("Frame")
	Card.Name = "BgTransparencySlider"
	Card.Size = UDim2.new(1, 0, 0, 62)
	Card.Parent = parentContainer
	Card.LayoutOrder = layoutOrder

	local CardCorner = Instance.new("UICorner")
	CardCorner.CornerRadius = UDim.new(0, 10)
	CardCorner.Parent = Card

	local CardStroke = Instance.new("UIStroke")
	CardStroke.Thickness = 1
	CardStroke.Parent = Card

	local Label = Instance.new("TextLabel")
	Label.Position = UDim2.fromOffset(12, 8)
	Label.Size = UDim2.new(1, -80, 0, 14)
	Label.BackgroundTransparency = 1
	Label.Font = Enum.Font.RobotoMono
	Label.Text = "UI BACKGROUND TRANSPARENCY"
	Label.TextSize = 10
	Label.TextXAlignment = Enum.TextXAlignment.Left
	Label.Parent = Card

	local ValueLabel = Instance.new("TextLabel")
	ValueLabel.AnchorPoint = Vector2.new(1, 0)
	ValueLabel.Position = UDim2.new(1, -12, 0, 8)
	ValueLabel.Size = UDim2.fromOffset(56, 14)
	ValueLabel.BackgroundTransparency = 1
	ValueLabel.Font = Enum.Font.RobotoMono
	ValueLabel.TextSize = 11
	ValueLabel.TextXAlignment = Enum.TextXAlignment.Right
	ValueLabel.Parent = Card

	local HitArea = Instance.new("TextButton")
	HitArea.Position = UDim2.fromOffset(12, 28)
	HitArea.Size = UDim2.new(1, -24, 0, 22)
	HitArea.BackgroundTransparency = 1
	HitArea.Text = ""
	HitArea.AutoButtonColor = false
	HitArea.Parent = Card

	local Track = Instance.new("Frame")
	Track.AnchorPoint = Vector2.new(0, 0.5)
	Track.Position = UDim2.fromScale(0, 0.5)
	Track.Size = UDim2.new(1, 0, 0, 6)
	Track.BorderSizePixel = 0
	Track.Parent = HitArea

	local TrackCorner = Instance.new("UICorner")
	TrackCorner.CornerRadius = UDim.new(1, 0)
	TrackCorner.Parent = Track

	local Fill = Instance.new("Frame")
	Fill.Size = UDim2.fromScale(0, 1)
	Fill.BorderSizePixel = 0
	Fill.Parent = Track

	local FillCorner = Instance.new("UICorner")
	FillCorner.CornerRadius = UDim.new(1, 0)
	FillCorner.Parent = Fill

	local Knob = Instance.new("Frame")
	Knob.AnchorPoint = Vector2.new(0.5, 0.5)
	Knob.Position = UDim2.fromScale(0, 0.5)
	Knob.Size = UDim2.fromOffset(14, 14)
	Knob.BorderSizePixel = 0
	Knob.Parent = HitArea

	local KnobCorner = Instance.new("UICorner")
	KnobCorner.CornerRadius = UDim.new(1, 0)
	KnobCorner.Parent = Knob

	local KnobStroke = Instance.new("UIStroke")
	KnobStroke.Thickness = 1.5
	KnobStroke.Parent = Knob

	local MAX_TRANSPARENCY = 0.90

	local function refreshSlider()
		local t = Themes[Config.Theme]
		local ratio = math.clamp(Config.BgTransparency / MAX_TRANSPARENCY, 0, 1)
		Card.BackgroundColor3 = t.Surface
		Card.BackgroundTransparency = math.clamp(Config.BgTransparency * 0.78, 0, 0.85)
		CardStroke.Color = t.SubBorder
		Label.TextColor3 = t.TextSecondary
		ValueLabel.TextColor3 = t.TextPrimary
		ValueLabel.Text = string.format("%d%%", math.floor(Config.BgTransparency * 100 + 0.5))

		Track.BackgroundColor3 = t.ToggleOff
		Fill.BackgroundColor3 = t.Accent
		Fill.Size = UDim2.fromScale(ratio, 1)
		Knob.Position = UDim2.fromScale(ratio, 0.5)
		Knob.BackgroundColor3 = t.Accent
		KnobStroke.Color = t.Background
	end

	registerTheme(refreshSlider)

	local draggingSlider = false

	local function setFromInputX(inputX)
		local absPos = HitArea.AbsolutePosition.X
		local absSize = math.max(HitArea.AbsoluteSize.X, 1)
		local ratio = math.clamp((inputX - absPos) / absSize, 0, 1)
		Config.BgTransparency = ratio * MAX_TRANSPARENCY
		applyTheme(Config.Theme)
	end

	HitArea.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			draggingSlider = true
			setFromInputX(input.Position.X)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if draggingSlider and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFromInputX(input.Position.X)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			draggingSlider = false
		end
	end)
end

--// Build ESP Tab Controls (2-Column Landscape Grid)
do
local r1 = createGridRow(EspPage, 1)
createFeatureItem({
	Parent = r1,
	HalfWidth = true,
	Label = "Master ESP",
	SubText = "GLOBAL SWITCH",
	ConfigKey = "Enabled",
	LayoutOrder = 1,
})
createFeatureItem({
	Parent = r1,
	HalfWidth = true,
	Label = "Team Check",
	SubText = "HIDE TEAMMATES",
	ConfigKey = "TeamCheck",
	LayoutOrder = 2,
})

local r2 = createGridRow(EspPage, 2)
createFeatureItem({
	Parent = r2,
	HalfWidth = true,
	Label = "Box",
	SubText = "2D BOUNDING",
	ConfigKey = "Box",
	ColorKey = "Box",
	LayoutOrder = 1,
})
createFeatureItem({
	Parent = r2,
	HalfWidth = true,
	Label = "Skeleton",
	SubText = "R6 / R15 BONES",
	ConfigKey = "Skeleton",
	ColorKey = "Skeleton",
	LayoutOrder = 2,
})

local r3 = createGridRow(EspPage, 3)
createFeatureItem({
	Parent = r3,
	HalfWidth = true,
	Label = "Head ESP",
	SubText = "HEAD CIRCLE",
	ConfigKey = "HeadEsp",
	ColorKey = "HeadEsp",
	LayoutOrder = 1,
})
createFeatureItem({
	Parent = r3,
	HalfWidth = true,
	Label = "Name",
	SubText = "PLAYER NAME",
	ConfigKey = "Name",
	ColorKey = "Name",
	LayoutOrder = 2,
})

local r4 = createGridRow(EspPage, 4)
createFeatureItem({
	Parent = r4,
	HalfWidth = true,
	Label = "Distance",
	SubText = "CAMERA STUDS",
	ConfigKey = "Distance",
	ColorKey = "Distance",
	LayoutOrder = 1,
})
createFeatureItem({
	Parent = r4,
	HalfWidth = true,
	Label = "Look",
	SubText = "HEAD VECTOR",
	ConfigKey = "Look",
	ColorKey = "Look",
	LayoutOrder = 2,
})

local r5 = createGridRow(EspPage, 5)
createFeatureItem({
	Parent = r5,
	HalfWidth = true,
	Label = "Health",
	SubText = "HP MODE",
	ConfigKey = "Health",
	ColorKey = "Health",
	ModeKey = "HealthStyle",
	Modes = {
		{ Text = "SIDE BAR", Short = "BAR", Value = "Bar" },
		{ Text = "MINECRAFT", Short = "MC", Value = "Minecraft" },
	},
	LayoutOrder = 1,
})
createFeatureItem({
	Parent = r5,
	HalfWidth = true,
	Label = "Snap Line",
	SubText = "TRACER MODE",
	ConfigKey = "SnapLine",
	ColorKey = "SnapLine",
	ModeKey = "SnapOrigin",
	Modes = {
		{ Text = "BTM", Short = "BTM", Value = "Bottom" },
		{ Text = "CTR", Short = "CTR", Value = "Center" },
		{ Text = "TOP", Short = "TOP", Value = "Top" },
	},
	LayoutOrder = 2,
})
end -- end ESP Tab Controls block

--// 4. Aura & Sky Visuals Tab Controls (Scoped in do-end)
do
	local AuraEngine = {}
	local auraState = {
		loaded = false,
		tree = nil,
		instances = {},
		roots = {},
		rig = nil,
	}

	local BONE_MAP = {
		Head = { "Head" },
		UpperTorso = { "UpperTorso", "Torso" },
		LowerTorso = { "LowerTorso" },
		RightUpperArm = { "RightUpperArm", "Right Arm" },
		RightLowerArm = { "RightLowerArm", "Right Arm" },
		RightHand = { "RightHand", "Right Arm" },
		LeftUpperArm = { "LeftUpperArm", "Left Arm" },
		LeftLowerArm = { "LeftLowerArm", "Left Arm" },
		LeftHand = { "LeftHand", "Left Arm" },
		RightUpperLeg = { "RightUpperLeg", "Right Leg" },
		RightLowerLeg = { "RightLowerLeg", "Right Leg" },
		LeftUpperLeg = { "LeftUpperLeg", "Left Leg" },
		LeftLowerLeg = { "LeftLowerLeg", "Left Leg" },
		HumanoidRootPart = { "HumanoidRootPart" },
		Torso = { "Torso", "UpperTorso" },
	}

	local function resolveBone(node)
		local candidates = BONE_MAP[node.name]
		if not candidates or not auraState.rig then return nil end
		for _, name in ipairs(candidates) do
			local found = auraState.rig:FindFirstChild(name)
			if found and found:IsA("BasePart") then return found end
		end
		return nil
	end

	local function applyAuraColor(color)
		local seq = ColorSequence.new(color)
		for _, inst in pairs(auraState.instances) do
			if inst and inst.Parent and (inst:IsA("ParticleEmitter") or inst:IsA("Beam")) then
				pcall(function()
					inst.Color = seq
				end)
			end
		end
	end

	function AuraEngine.Unload()
		for _, inst in pairs(auraState.instances) do
			if inst and inst.Parent then pcall(function() inst:Destroy() end) end
		end
		for _, anchor in pairs(auraState.roots) do
			if anchor and anchor.Parent then pcall(function() anchor:Destroy() end) end
		end
		auraState.instances = {}
		auraState.roots = {}
		auraState.tree = nil
		auraState.loaded = false
	end

	function AuraEngine.Load(tree, character)
		AuraEngine.Unload()
		if type(tree) ~= "table" then return false end
		auraState.tree = tree
		auraState.rig = character or LocalPlayer.Character
		if not auraState.rig then return false end

		local nodes = tree.nodes or {}
		local byId = {}
		for _, node in ipairs(nodes) do
			byId[node.id] = node
		end

		for _, node in ipairs(nodes) do
			local ok, inst = pcall(function() return Instance.new(node.class) end)
			if ok and inst then
				local props = node.props or {}
				for key, value in pairs(props) do
					if key ~= "CFrame" then
						pcall(function() inst[key] = value end)
					end
				end
				auraState.instances[node.id] = inst
			end
		end

		for _, node in ipairs(nodes) do
			local inst = auraState.instances[node.id]
			if not inst then continue end
			if node.parent == 0 then
				local bone = resolveBone(node)
				if bone then
					inst.Name = "AuraRoot_" .. node.name
					inst.CanCollide = false
					inst.CanTouch = false
					inst.CanQuery = false
					inst.Massless = true
					inst.CastShadow = false
					inst.Transparency = 1
					inst.CFrame = bone.CFrame
					inst.Parent = bone
					local weld = Instance.new("WeldConstraint")
					weld.Part0 = inst
					weld.Part1 = bone
					weld.Parent = inst
					auraState.roots[node.id] = inst
				end
			else
				local parentNode = byId[node.parent]
				local parentInst = auraState.instances[node.parent]
				if inst:IsA("Attachment") and parentNode and parentNode.class == "Attachment" then
					local topNode = parentNode
					while topNode do
						local up = byId[topNode.parent]
						if not up or up.class ~= "Attachment" then break end
						topNode = up
					end
					local partNode = topNode and byId[topNode.parent]
					if partNode and partNode.class ~= "Attachment" then
						parentInst = auraState.instances[partNode.id]
					end
				end
				if parentInst then
					inst.Parent = parentInst
				end
			end
		end

		for _, link in ipairs(tree.links or {}) do
			local beam = auraState.instances[link[1]]
			local a0 = auraState.instances[link[2]]
			local a1 = auraState.instances[link[3]]
			if beam and a0 and a1 then
				pcall(function()
					beam.Attachment0 = a0
					beam.Attachment1 = a1
				end)
			end
		end

		for _, node in ipairs(nodes) do
			local inst = auraState.instances[node.id]
			if inst and inst:IsA("Attachment") and node.props and node.props.CFrame then
				pcall(function() inst.CFrame = node.props.CFrame end)
			end
		end

		auraState.loaded = true
		applyAuraColor(Config.Colors.Aura)
		return true
	end

	local ANGEL_TREE = {
		name = "angel",
		nodes = {
			{ id = 1, parent = 0, class = "Part", name = "Head", props = { Size = Vector3.new(2, 1, 1), Transparency = 1, Anchored = false, CanCollide = false } },
			{ id = 2, parent = 1, class = "Attachment", name = "Halo", props = { CFrame = CFrame.new(-0.25, 0.933013, 0.25882, 0.965932, -0.249973, 0.0670034, 0.258797, 0.933026, -0.249973, -2.93739e-05, 0.258797, 0.965932), Visible = false } },
			{ id = 3, parent = 2, class = "ParticleEmitter", name = "Ring2", props = { Brightness = 2, Color = ColorSequence.new(Color3.fromRGB(133, 220, 255)), EmissionDirection = Enum.NormalId.Top, Enabled = true, Lifetime = NumberRange.new(1, 1), LightEmission = 1, LightInfluence = 0, LockedToPart = true, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Rate = 7, RotSpeed = NumberRange.new(-400, 400), Rotation = NumberRange.new(0, 360), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2, 0), NumberSequenceKeypoint.new(1, 3, 0) }), Speed = NumberRange.new(0.001, 0.001), Texture = "rbxassetid://8819682608", Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1, 0), NumberSequenceKeypoint.new(0.2, 0, 0), NumberSequenceKeypoint.new(0.8, 0, 0), NumberSequenceKeypoint.new(1, 1, 0) }) } },
			{ id = 4, parent = 2, class = "ParticleEmitter", name = "Ring1", props = { Brightness = 2, Color = ColorSequence.new(Color3.fromRGB(133, 220, 255)), EmissionDirection = Enum.NormalId.Top, Enabled = true, Lifetime = NumberRange.new(1, 1), LightEmission = 1, LightInfluence = 0, LockedToPart = true, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Rate = 7, RotSpeed = NumberRange.new(-400, 400), Rotation = NumberRange.new(0, 360), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.5, 0), NumberSequenceKeypoint.new(1, 3, 0) }), Speed = NumberRange.new(0.001, 0.001), Texture = "rbxassetid://8819682608", Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1, 0), NumberSequenceKeypoint.new(0.2, 0, 0), NumberSequenceKeypoint.new(0.8, 0, 0), NumberSequenceKeypoint.new(1, 1, 0) }) } },
			{ id = 5, parent = 0, class = "Part", name = "RightUpperArm", props = { Size = Vector3.new(1, 2, 1), Transparency = 1, Anchored = false, CanCollide = false } },
			{ id = 6, parent = 5, class = "Attachment", name = "Beam1", props = { CFrame = CFrame.new(0.5, -1, 0, 1, 0, 0, 0, 0, 1, 0, -1, 0), Visible = false } },
			{ id = 7, parent = 6, class = "Beam", name = "Beam", props = { Brightness = 10, Color = ColorSequence.new(Color3.fromRGB(133, 220, 255)), Enabled = true, LightEmission = 1, LightInfluence = 0, Segments = 10, Texture = "http://www.roblox.com/asset/?id=5059527230", TextureLength = 0.1, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 1, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1, 0), NumberSequenceKeypoint.new(0.5, 0.9, 0), NumberSequenceKeypoint.new(1, 1, 0) }), Width0 = 2, Width1 = 2, ZOffset = 0.1 } },
			{ id = 8, parent = 6, class = "Attachment", name = "Attachment", props = { CFrame = CFrame.new(0, 0, 2), Visible = false } },
			{ id = 9, parent = 5, class = "Attachment", name = "Beam3", props = { CFrame = CFrame.new(0, -1, -0.5, 0, -1, 0, 0, 0, 1, -1, 0, 0), Visible = false } },
			{ id = 10, parent = 9, class = "Beam", name = "Beam", props = { Brightness = 10, Color = ColorSequence.new(Color3.fromRGB(133, 220, 255)), Enabled = true, LightEmission = 1, LightInfluence = 0, Segments = 10, Texture = "http://www.roblox.com/asset/?id=5059527230", TextureLength = 0.1, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 1, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1, 0), NumberSequenceKeypoint.new(0.5, 0.9, 0), NumberSequenceKeypoint.new(1, 1, 0) }), Width0 = 2, Width1 = 2, ZOffset = 0.1 } },
			{ id = 11, parent = 9, class = "Attachment", name = "Attachment", props = { CFrame = CFrame.new(0, 0, 2), Visible = false } },
			{ id = 12, parent = 5, class = "Attachment", name = "Beam2", props = { CFrame = CFrame.new(-0.5, -1, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), Visible = false } },
			{ id = 13, parent = 12, class = "Beam", name = "Beam", props = { Brightness = 10, Color = ColorSequence.new(Color3.fromRGB(133, 220, 255)), Enabled = true, LightEmission = 1, LightInfluence = 0, Segments = 10, Texture = "http://www.roblox.com/asset/?id=5059527230", TextureLength = 0.1, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 1, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1, 0), NumberSequenceKeypoint.new(0.5, 0.9, 0), NumberSequenceKeypoint.new(1, 1, 0) }), Width0 = 2, Width1 = 2, ZOffset = 0.1 } },
			{ id = 14, parent = 12, class = "Attachment", name = "Attachment", props = { CFrame = CFrame.new(0, 0, 2), Visible = false } },
			{ id = 15, parent = 5, class = "Attachment", name = "Beam4", props = { CFrame = CFrame.new(0, -1, 0.5, 0, 1, 0, 0, 0, 1, 1, 0, 0), Visible = false } },
			{ id = 16, parent = 15, class = "Attachment", name = "Attachment", props = { CFrame = CFrame.new(0, 0, 2), Visible = false } },
			{ id = 17, parent = 15, class = "Beam", name = "Beam", props = { Brightness = 10, Color = ColorSequence.new(Color3.fromRGB(133, 220, 255)), Enabled = true, LightEmission = 1, LightInfluence = 0, Segments = 10, Texture = "http://www.roblox.com/asset/?id=5059527230", TextureLength = 0.1, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 1, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1, 0), NumberSequenceKeypoint.new(0.5, 0.9, 0), NumberSequenceKeypoint.new(1, 1, 0) }), Width0 = 2, Width1 = 2, ZOffset = 0.1 } },
			{ id = 18, parent = 0, class = "Part", name = "UpperTorso", props = { Size = Vector3.new(2, 2, 1), Transparency = 1, Anchored = false, CanCollide = false } },
			{ id = 19, parent = 18, class = "Attachment", name = "Center", props = { CFrame = CFrame.new(), Visible = false } },
			{ id = 20, parent = 19, class = "ParticleEmitter", name = "Ambient", props = { Brightness = 2, Color = ColorSequence.new(Color3.fromRGB(133, 220, 255)), EmissionDirection = Enum.NormalId.Top, Enabled = true, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, Lifetime = NumberRange.new(2, 2), LightEmission = 1, LightInfluence = 0, LockedToPart = true, Orientation = Enum.ParticleOrientation.FacingCamera, Rate = 5, Rotation = NumberRange.new(0, 360), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3, 0), NumberSequenceKeypoint.new(1, 4, 0) }), SpreadAngle = Vector2.new(180, 180), Speed = NumberRange.new(0.5, 0.5), Texture = "rbxassetid://11402221943", Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1, 0), NumberSequenceKeypoint.new(0.5, 0.3, 0), NumberSequenceKeypoint.new(1, 1, 0) }) } },
			{ id = 21, parent = 18, class = "Attachment", name = "LeftWing", props = { CFrame = CFrame.new(-2, 0.5, 1, 0.96593, 0, 0.258805, 0, 1, 0, -0.258805, 0, 0.96593), Visible = false } },
			{ id = 22, parent = 21, class = "ParticleEmitter", name = "Wing", props = { Brightness = 1, Color = ColorSequence.new(Color3.fromRGB(133, 220, 255)), EmissionDirection = Enum.NormalId.Back, Enabled = true, Lifetime = NumberRange.new(1, 1), LightEmission = 1, LightInfluence = 0, LockedToPart = true, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Rate = 4, Rotation = NumberRange.new(-15, -15), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.75, 0), NumberSequenceKeypoint.new(1, 3.5, 0) }), Speed = NumberRange.new(0.05, 0.05), Texture = "http://www.roblox.com/asset/?id=13267054240", Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.94, 0), NumberSequenceKeypoint.new(0.2, 0, 0), NumberSequenceKeypoint.new(0.8, 0, 0), NumberSequenceKeypoint.new(1, 1, 0) }) } },
			{ id = 23, parent = 18, class = "Attachment", name = "RightWing", props = { CFrame = CFrame.new(2, 0.5, 1, 0.96593, 0, -0.258805, 0, 1, 0, 0.258805, 0, 0.96593), Visible = false } },
			{ id = 24, parent = 23, class = "ParticleEmitter", name = "Wing", props = { Brightness = 1, Color = ColorSequence.new(Color3.fromRGB(133, 220, 255)), EmissionDirection = Enum.NormalId.Front, Enabled = true, Lifetime = NumberRange.new(1, 1), LightEmission = 1, LightInfluence = 0, LockedToPart = true, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Rate = 4, Rotation = NumberRange.new(-15, -15), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.75, 0), NumberSequenceKeypoint.new(1, 3.5, 0) }), Speed = NumberRange.new(0.05, 0.05), Texture = "http://www.roblox.com/asset/?id=13267054240", Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.94, 0), NumberSequenceKeypoint.new(0.2, 0, 0), NumberSequenceKeypoint.new(0.8, 0, 0), NumberSequenceKeypoint.new(1, 1, 0) }) } },
			{ id = 25, parent = 0, class = "Part", name = "LeftUpperArm", props = { Size = Vector3.new(1, 2, 1), Transparency = 1, Anchored = false, CanCollide = false } },
			{ id = 26, parent = 25, class = "Attachment", name = "Beam3", props = { CFrame = CFrame.new(0, -1, -0.5, 0, -1, 0, 0, 0, 1, -1, 0, 0), Visible = false } },
			{ id = 27, parent = 26, class = "Attachment", name = "Attachment", props = { CFrame = CFrame.new(0, 0, 2), Visible = false } },
			{ id = 28, parent = 26, class = "Beam", name = "Beam", props = { Brightness = 10, Color = ColorSequence.new(Color3.fromRGB(133, 220, 255)), Enabled = true, LightEmission = 1, LightInfluence = 0, Segments = 10, Texture = "http://www.roblox.com/asset/?id=5059527230", TextureLength = 0.1, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 1, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1, 0), NumberSequenceKeypoint.new(0.5, 0.9, 0), NumberSequenceKeypoint.new(1, 1, 0) }), Width0 = 2, Width1 = 2, ZOffset = 0.1 } },
			{ id = 29, parent = 25, class = "Attachment", name = "Beam4", props = { CFrame = CFrame.new(0, -1, 0.5, 0, 1, 0, 0, 0, 1, 1, 0, 0), Visible = false } },
			{ id = 30, parent = 29, class = "Beam", name = "Beam", props = { Brightness = 10, Color = ColorSequence.new(Color3.fromRGB(133, 220, 255)), Enabled = true, LightEmission = 1, LightInfluence = 0, Segments = 10, Texture = "http://www.roblox.com/asset/?id=5059527230", TextureLength = 0.1, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 1, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1, 0), NumberSequenceKeypoint.new(0.5, 0.9, 0), NumberSequenceKeypoint.new(1, 1, 0) }), Width0 = 2, Width1 = 2, ZOffset = 0.1 } },
			{ id = 31, parent = 29, class = "Attachment", name = "Attachment", props = { CFrame = CFrame.new(0, 0, 2), Visible = false } },
			{ id = 32, parent = 25, class = "Attachment", name = "Beam2", props = { CFrame = CFrame.new(-0.5, -1, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), Visible = false } },
			{ id = 33, parent = 32, class = "Attachment", name = "Attachment", props = { CFrame = CFrame.new(0, 0, 2), Visible = false } },
			{ id = 34, parent = 32, class = "Beam", name = "Beam", props = { Brightness = 10, Color = ColorSequence.new(Color3.fromRGB(133, 220, 255)), Enabled = true, LightEmission = 1, LightInfluence = 0, Segments = 10, Texture = "http://www.roblox.com/asset/?id=5059527230", TextureLength = 0.1, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 1, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1, 0), NumberSequenceKeypoint.new(0.5, 0.9, 0), NumberSequenceKeypoint.new(1, 1, 0) }), Width0 = 2, Width1 = 2, ZOffset = 0.1 } },
			{ id = 35, parent = 25, class = "Attachment", name = "Beam1", props = { CFrame = CFrame.new(0.5, -1, 0, 1, 0, 0, 0, 0, 1, 0, -1, 0), Visible = false } },
			{ id = 36, parent = 35, class = "Beam", name = "Beam", props = { Brightness = 10, Color = ColorSequence.new(Color3.fromRGB(133, 220, 255)), Enabled = true, LightEmission = 1, LightInfluence = 0, Segments = 10, Texture = "http://www.roblox.com/asset/?id=5059527230", TextureLength = 0.1, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 1, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1, 0), NumberSequenceKeypoint.new(0.5, 0.9, 0), NumberSequenceKeypoint.new(1, 1, 0) }), Width0 = 2, Width1 = 2, ZOffset = 0.1 } },
			{ id = 37, parent = 35, class = "Attachment", name = "Attachment", props = { CFrame = CFrame.new(0, 0, 2), Visible = false } },
			{ id = 38, parent = 0, class = "Part", name = "RightUpperLeg", props = { Size = Vector3.new(1, 2, 1), Transparency = 1, Anchored = false, CanCollide = false } },
			{ id = 39, parent = 0, class = "Part", name = "HumanoidRootPart", props = { Size = Vector3.new(2, 2, 1), Transparency = 1, Anchored = false, CanCollide = false } },
			{ id = 40, parent = 39, class = "Attachment", name = "Floor", props = { CFrame = CFrame.new(0, -2.75, 0), Visible = false } },
			{ id = 41, parent = 40, class = "ParticleEmitter", name = "Ambient1", props = { Brightness = 2, Color = ColorSequence.new(Color3.fromRGB(133, 220, 255)), EmissionDirection = Enum.NormalId.Top, Enabled = true, Lifetime = NumberRange.new(2, 2), LightEmission = 1, LightInfluence = 0, LockedToPart = true, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Rate = 20, RotSpeed = NumberRange.new(-40, 40), Rotation = NumberRange.new(0, 360), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0, 0), NumberSequenceKeypoint.new(0.3, 2, 0), NumberSequenceKeypoint.new(0.6, 5, 0), NumberSequenceKeypoint.new(0.8, 8, 0), NumberSequenceKeypoint.new(1, 12, 0) }), Speed = NumberRange.new(0.001, 0.001), Squash = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0, 0), NumberSequenceKeypoint.new(1, 0, 0.2) }), Texture = "rbxassetid://7216855136", Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1, 0), NumberSequenceKeypoint.new(0.2, 0.3, 0), NumberSequenceKeypoint.new(1, 1, 0) }) } },
			{ id = 42, parent = 40, class = "ParticleEmitter", name = "Ambient2", props = { Brightness = 2, Color = ColorSequence.new(Color3.fromRGB(133, 220, 255)), EmissionDirection = Enum.NormalId.Top, Enabled = true, Lifetime = NumberRange.new(2, 2), LightEmission = 1, LightInfluence = 0, LockedToPart = true, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Rate = 20, RotSpeed = NumberRange.new(-600, 600), Rotation = NumberRange.new(0, 360), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0, 0), NumberSequenceKeypoint.new(0.3, 1, 0), NumberSequenceKeypoint.new(0.6, 2.5, 0), NumberSequenceKeypoint.new(0.8, 4, 0), NumberSequenceKeypoint.new(1, 6, 0) }), Speed = NumberRange.new(0.001, 0.001), Squash = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0, 0), NumberSequenceKeypoint.new(1, 0, 0.2) }), Texture = "https://assetgame.roblox.com/asset/?id=12713358087&assetName=crescent", Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0, 0), NumberSequenceKeypoint.new(1, 1, 0) }) } },
			{ id = 43, parent = 40, class = "ParticleEmitter", name = "Stars", props = { Brightness = 2, Color = ColorSequence.new(Color3.fromRGB(133, 220, 255)), EmissionDirection = Enum.NormalId.Top, Enabled = true, Lifetime = NumberRange.new(2, 2), LightEmission = 1, LightInfluence = 0, LockedToPart = true, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Rate = 20, RotSpeed = NumberRange.new(-30, 30), Rotation = NumberRange.new(0, 360), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0, 0), NumberSequenceKeypoint.new(0.3, 1, 0), NumberSequenceKeypoint.new(0.6, 2.5, 0), NumberSequenceKeypoint.new(0.8, 4, 0), NumberSequenceKeypoint.new(1, 6, 0) }), Speed = NumberRange.new(0.001, 0.001), Squash = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0, 0), NumberSequenceKeypoint.new(1, 2, 0) }), Texture = "rbxassetid://7216849325", Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0, 0), NumberSequenceKeypoint.new(0.6, 0.2, 0), NumberSequenceKeypoint.new(1, 1, 0) }) } },
			{ id = 44, parent = 0, class = "Part", name = "LeftUpperLeg", props = { Size = Vector3.new(1, 2, 1), Transparency = 1, Anchored = false, CanCollide = false } },
		},
		links = {
			{ 7, 6, 8 }, { 10, 9, 11 }, { 13, 12, 14 }, { 17, 15, 16 },
			{ 28, 26, 27 }, { 30, 29, 31 }, { 34, 32, 33 }, { 36, 35, 37 },
		},
	}

	local OrigLighting = {
		ClockTime = Lighting.ClockTime,
		Ambient = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient,
		ColorShift_Top = Lighting.ColorShift_Top,
		FogColor = Lighting.FogColor,
		FogStart = Lighting.FogStart,
		FogEnd = Lighting.FogEnd,
		Brightness = Lighting.Brightness,
		GlobalShadows = Lighting.GlobalShadows,
	}
	local OrigCameraFov = (Workspace.CurrentCamera and Workspace.CurrentCamera.FieldOfView) or 70

	local ExistingTint = Lighting:FindFirstChild("MonochromeEspColorTint")
	if ExistingTint then ExistingTint:Destroy() end
	local TintEffect = Instance.new("ColorCorrectionEffect")
	TintEffect.Name = "MonochromeEspColorTint"
	TintEffect.Enabled = false
	TintEffect.Parent = Lighting

	local ExistingBloom = Lighting:FindFirstChild("MonochromeEspBloom")
	if ExistingBloom then ExistingBloom:Destroy() end
	local BloomEffect = Instance.new("BloomEffect")
	BloomEffect.Name = "MonochromeEspBloom"
	BloomEffect.Enabled = false
	BloomEffect.Intensity = 0.85
	BloomEffect.Size = 24
	BloomEffect.Threshold = 0.9
	BloomEffect.Parent = Lighting

	local function applyVisuals()
		if Config.Fullbright then
			Lighting.Brightness = 2
			Lighting.GlobalShadows = false
			Lighting.Ambient = Color3.fromRGB(175, 175, 175)
			Lighting.OutdoorAmbient = Color3.fromRGB(175, 175, 175)
			Lighting.FogStart = OrigLighting.FogStart
			Lighting.FogEnd = OrigLighting.FogEnd
		elseif Config.SkyEnabled then
			local skyCol = Config.Colors.SkyTint
			if Config.SkyPreset == "NIGHT" then
				Lighting.ClockTime = 0
				Lighting.Ambient = skyCol:Lerp(Color3.fromRGB(15, 20, 40), 0.7)
				Lighting.OutdoorAmbient = skyCol:Lerp(Color3.fromRGB(25, 30, 55), 0.65)
				Lighting.ColorShift_Top = skyCol
				Lighting.FogColor = skyCol:Lerp(Color3.fromRGB(10, 12, 25), 0.6)
				Lighting.FogStart = OrigLighting.FogStart
				Lighting.FogEnd = 900
			elseif Config.SkyPreset == "SUNSET" then
				Lighting.ClockTime = 18.2
				Lighting.Ambient = skyCol:Lerp(Color3.fromRGB(120, 65, 50), 0.5)
				Lighting.OutdoorAmbient = skyCol
				Lighting.ColorShift_Top = skyCol
				Lighting.FogColor = skyCol
				Lighting.FogStart = OrigLighting.FogStart
				Lighting.FogEnd = 1100
			elseif Config.SkyPreset == "VOID" then
				Lighting.ClockTime = 0
				Lighting.Ambient = Color3.fromRGB(12, 12, 12)
				Lighting.OutdoorAmbient = Color3.fromRGB(18, 18, 18)
				Lighting.ColorShift_Top = skyCol
				Lighting.FogColor = skyCol:Lerp(Color3.fromRGB(8, 8, 8), 0.7)
				Lighting.FogStart = OrigLighting.FogStart
				Lighting.FogEnd = 420
			elseif Config.SkyPreset == "DAWN" then
				Lighting.ClockTime = 6.2
				Lighting.Ambient = skyCol:Lerp(Color3.fromRGB(95, 110, 140), 0.5)
				Lighting.OutdoorAmbient = skyCol
				Lighting.ColorShift_Top = skyCol
				Lighting.FogColor = skyCol
				Lighting.FogStart = OrigLighting.FogStart
				Lighting.FogEnd = 1200
			end
			Lighting.Brightness = OrigLighting.Brightness
			Lighting.GlobalShadows = OrigLighting.GlobalShadows
		else
			Lighting.ClockTime = Config.ClockTime
			Lighting.Ambient = OrigLighting.Ambient
			Lighting.OutdoorAmbient = OrigLighting.OutdoorAmbient
			Lighting.ColorShift_Top = OrigLighting.ColorShift_Top
			Lighting.FogColor = OrigLighting.FogColor
			Lighting.FogStart = OrigLighting.FogStart
			Lighting.FogEnd = OrigLighting.FogEnd
			Lighting.Brightness = OrigLighting.Brightness
			Lighting.GlobalShadows = OrigLighting.GlobalShadows
		end

		if Config.AmbientEnabled and not Config.Fullbright then
			Lighting.Ambient = Config.Colors.AmbientTint
			Lighting.OutdoorAmbient = Config.Colors.AmbientTint
		end

		if Config.NoFog then
			Lighting.FogStart = 100000
			Lighting.FogEnd = 100000
		end

		TintEffect.Enabled = Config.TintEnabled
		TintEffect.TintColor = Config.Colors.VisualTint
		TintEffect.Contrast = Config.TintEnabled and 0.08 or 0
		BloomEffect.Enabled = Config.BloomEnabled

		local cam = Workspace.CurrentCamera
		if cam then
			cam.FieldOfView = Config.FovEnabled and Config.FovValue or OrigCameraFov
		end
	end

	ColorChangeListeners.Aura = function(c)
		applyAuraColor(c)
	end
	ColorChangeListeners.SkyTint = function()
		applyVisuals()
	end
	ColorChangeListeners.VisualTint = function()
		applyVisuals()
	end
	ColorChangeListeners.AmbientTint = function()
		applyVisuals()
	end

	local function syncAuraState()
		if Config.AuraEnabled then
			local char = LocalPlayer.Character
			if char then
				task.spawn(function()
					char:WaitForChild("HumanoidRootPart", 5)
					AuraEngine.Load(ANGEL_TREE, char)
				end)
			end
		else
			AuraEngine.Unload()
		end
	end

	LocalPlayer.CharacterAdded:Connect(function(char)
		if Config.AuraEnabled then
			char:WaitForChild("HumanoidRootPart", 10)
			task.wait(0.25)
			AuraEngine.Load(ANGEL_TREE, char)
		end
	end)

	--// AURA TAB CONTROLS (Angel Aura Only)
	createFeatureItem({
		Parent = AuraPage,
		Label = "Angel Aura",
		SubText = "HALO + WINGS + ARMS + FLOOR STARS",
		ConfigKey = "AuraEnabled",
		ColorKey = "Aura",
		LayoutOrder = 1,
		OnChanged = syncAuraState,
	})

	local AuraBtnRow = Instance.new("Frame")
	AuraBtnRow.Size = UDim2.new(1, 0, 0, 38)
	AuraBtnRow.BackgroundTransparency = 1
	AuraBtnRow.LayoutOrder = 2
	AuraBtnRow.Parent = AuraPage

	local AuraBtnLayout = Instance.new("UIListLayout")
	AuraBtnLayout.FillDirection = Enum.FillDirection.Horizontal
	AuraBtnLayout.Padding = UDim.new(0, 8)
	AuraBtnLayout.Parent = AuraBtnRow

	local function makeAuraBtn(text, isPrimary)
		local Btn = Instance.new("TextButton")
		Btn.Size = UDim2.new(0.5, -4, 1, 0)
		Btn.AutoButtonColor = false
		Btn.BackgroundTransparency = 1
		Btn.Font = Enum.Font.SourceSansSemibold
		Btn.Text = text
		Btn.TextSize = 11
		Btn.Parent = AuraBtnRow

		local C = Instance.new("UICorner")
		C.CornerRadius = UDim.new(0, 8)
		C.Parent = Btn

		local S = Instance.new("UIStroke")
		S.Thickness = isPrimary and 1.5 or 1
		S.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		S.Parent = Btn

		registerTheme(function(t)
			Btn.TextColor3 = isPrimary and t.TextPrimary or t.TextSecondary
			S.Color = isPrimary and t.Border or t.SubBorder
		end)
		return Btn
	end

	local ReloadAuraBtn = makeAuraBtn("RELOAD AURA", true)
	local UnloadAuraBtn = makeAuraBtn("UNLOAD AURA", false)

	ReloadAuraBtn.MouseButton1Click:Connect(function()
		Config.AuraEnabled = true
		applyTheme(Config.Theme)
		syncAuraState()
	end)

	UnloadAuraBtn.MouseButton1Click:Connect(function()
		Config.AuraEnabled = false
		applyTheme(Config.Theme)
		AuraEngine.Unload()
	end)

	--// VISUAL TAB CONTROLS (Sky Changer, Color Tint, Fullbright, Clock Time)
	local vRow1 = createGridRow(VisualPage, 1)
	createFeatureItem({
		Parent = vRow1,
		HalfWidth = true,
		Label = "Sky Changer",
		SubText = "SKY & ATMOSPHERE",
		ConfigKey = "SkyEnabled",
		ColorKey = "SkyTint",
		ModeKey = "SkyPreset",
		Modes = {
			{ Text = "NIGHT", Short = "NIGHT", Value = "NIGHT" },
			{ Text = "SUNSET", Short = "SUNSET", Value = "SUNSET" },
			{ Text = "VOID", Short = "VOID", Value = "VOID" },
			{ Text = "DAWN", Short = "DAWN", Value = "DAWN" },
		},
		LayoutOrder = 1,
		OnChanged = applyVisuals,
	})
	createFeatureItem({
		Parent = vRow1,
		HalfWidth = true,
		Label = "Color Tint",
		SubText = "SCREEN COLOR FILTER",
		ConfigKey = "TintEnabled",
		ColorKey = "VisualTint",
		LayoutOrder = 2,
		OnChanged = applyVisuals,
	})

	local vRow2 = createGridRow(VisualPage, 2)
	createFeatureItem({
		Parent = vRow2,
		HalfWidth = true,
		Label = "Fullbright",
		SubText = "NO SHADOWS / BRIGHT",
		ConfigKey = "Fullbright",
		LayoutOrder = 1,
		OnChanged = applyVisuals,
	})

	-- Compact Clock Time Slider (0h - 24h) placed in vRow2 right slot
	local TimeCard = Instance.new("Frame")
	TimeCard.Size = UDim2.new(0.5, -4, 0, 44)
	TimeCard.LayoutOrder = 2
	TimeCard.Parent = vRow2

	local TimeCorner = Instance.new("UICorner")
	TimeCorner.CornerRadius = UDim.new(0, 10)
	TimeCorner.Parent = TimeCard

	local TimeStroke = Instance.new("UIStroke")
	TimeStroke.Thickness = 1
	TimeStroke.Parent = TimeCard

	local TimeLbl = Instance.new("TextLabel")
	TimeLbl.Position = UDim2.fromOffset(10, 6)
	TimeLbl.Size = UDim2.new(1, -60, 0, 12)
	TimeLbl.BackgroundTransparency = 1
	TimeLbl.Font = Enum.Font.RobotoMono
	TimeLbl.Text = "SKY CLOCK"
	TimeLbl.TextSize = 10
	TimeLbl.TextXAlignment = Enum.TextXAlignment.Left
	TimeLbl.Parent = TimeCard

	local TimeValLbl = Instance.new("TextLabel")
	TimeValLbl.AnchorPoint = Vector2.new(1, 0)
	TimeValLbl.Position = UDim2.new(1, -10, 0, 6)
	TimeValLbl.Size = UDim2.fromOffset(48, 12)
	TimeValLbl.BackgroundTransparency = 1
	TimeValLbl.Font = Enum.Font.RobotoMono
	TimeValLbl.TextSize = 10
	TimeValLbl.TextXAlignment = Enum.TextXAlignment.Right
	TimeValLbl.Parent = TimeCard

	local TimeHit = Instance.new("TextButton")
	TimeHit.Position = UDim2.fromOffset(10, 21)
	TimeHit.Size = UDim2.new(1, -20, 0, 18)
	TimeHit.BackgroundTransparency = 1
	TimeHit.Text = ""
	TimeHit.AutoButtonColor = false
	TimeHit.Parent = TimeCard

	local TimeTrack = Instance.new("Frame")
	TimeTrack.AnchorPoint = Vector2.new(0, 0.5)
	TimeTrack.Position = UDim2.fromScale(0, 0.5)
	TimeTrack.Size = UDim2.new(1, 0, 0, 5)
	TimeTrack.BorderSizePixel = 0
	TimeTrack.Parent = TimeHit

	local TimeTC = Instance.new("UICorner")
	TimeTC.CornerRadius = UDim.new(1, 0)
	TimeTC.Parent = TimeTrack

	local TimeFill = Instance.new("Frame")
	TimeFill.Size = UDim2.fromScale(0, 1)
	TimeFill.BorderSizePixel = 0
	TimeFill.Parent = TimeTrack

	local TimeFC = Instance.new("UICorner")
	TimeFC.CornerRadius = UDim.new(1, 0)
	TimeFC.Parent = TimeFill

	local TimeKnob = Instance.new("Frame")
	TimeKnob.AnchorPoint = Vector2.new(0.5, 0.5)
	TimeKnob.Size = UDim2.fromOffset(11, 11)
	TimeKnob.BorderSizePixel = 0
	TimeKnob.Parent = TimeHit

	local TimeKC = Instance.new("UICorner")
	TimeKC.CornerRadius = UDim.new(1, 0)
	TimeKC.Parent = TimeKnob

	local TimeKS = Instance.new("UIStroke")
	TimeKS.Thickness = 1.5
	TimeKS.Parent = TimeKnob

	local vRow3 = createGridRow(VisualPage, 3)
	createFeatureItem({
		Parent = vRow3,
		HalfWidth = true,
		Label = "No Fog",
		SubText = "CLEAR DISTANCE",
		ConfigKey = "NoFog",
		LayoutOrder = 1,
		OnChanged = applyVisuals,
	})
	createFeatureItem({
		Parent = vRow3,
		HalfWidth = true,
		Label = "Custom FOV",
		SubText = "CAMERA ZOOM",
		ConfigKey = "FovEnabled",
		ModeKey = "FovValue",
		Modes = {
			{ Text = "70", Short = "70", Value = 70 },
			{ Text = "90", Short = "90", Value = 90 },
			{ Text = "110", Short = "110", Value = 110 },
			{ Text = "120", Short = "120", Value = 120 },
		},
		LayoutOrder = 2,
		OnChanged = applyVisuals,
	})

	local vRow4 = createGridRow(VisualPage, 4)
	createFeatureItem({
		Parent = vRow4,
		HalfWidth = true,
		Label = "Bloom Glow",
		SubText = "NEON POST-FX",
		ConfigKey = "BloomEnabled",
		LayoutOrder = 1,
		OnChanged = applyVisuals,
	})
	createFeatureItem({
		Parent = vRow4,
		HalfWidth = true,
		Label = "Ambient",
		SubText = "WORLD TINT",
		ConfigKey = "AmbientEnabled",
		ColorKey = "AmbientTint",
		LayoutOrder = 2,
		OnChanged = applyVisuals,
	})

	local function refreshTimeSlider()
		local t = Themes[Config.Theme]
		local ratio = math.clamp(Config.ClockTime / 24, 0, 1)
		TimeCard.BackgroundColor3 = t.Surface
		TimeCard.BackgroundTransparency = math.clamp(Config.BgTransparency * 0.78, 0, 0.85)
		TimeStroke.Color = t.SubBorder
		TimeLbl.TextColor3 = t.TextSecondary
		TimeValLbl.TextColor3 = t.TextPrimary
		TimeValLbl.Text = string.format("%.1fh", Config.ClockTime)
		TimeTrack.BackgroundColor3 = t.ToggleOff
		TimeFill.BackgroundColor3 = t.Accent
		TimeFill.Size = UDim2.fromScale(ratio, 1)
		TimeKnob.Position = UDim2.fromScale(ratio, 0.5)
		TimeKnob.BackgroundColor3 = t.Accent
		TimeKS.Color = t.Background
		applyVisuals()
	end

	registerTheme(refreshTimeSlider)

	local dragTime = false
	local function setTimeFromX(xPos)
		local ratio = math.clamp((xPos - TimeHit.AbsolutePosition.X) / math.max(TimeHit.AbsoluteSize.X, 1), 0, 1)
		Config.ClockTime = math.floor(ratio * 240 + 0.5) / 10
		Lighting.ClockTime = Config.ClockTime
		refreshTimeSlider()
	end

	TimeHit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragTime = true
			setTimeFromX(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragTime and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setTimeFromX(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragTime = false
		end
	end)
end -- end Aura & Visuals block

--// Build Settings Tab Controls
do
createTransparencySlider(SettingsPage, 1)

local ProfileWrapper = Instance.new("Frame")
ProfileWrapper.Name = "ProfileWrapper"
ProfileWrapper.Size = UDim2.new(1, 0, 0, 56)
ProfileWrapper.AutomaticSize = Enum.AutomaticSize.Y
ProfileWrapper.BackgroundTransparency = 1
ProfileWrapper.LayoutOrder = 2
ProfileWrapper.Parent = SettingsPage

local ProfileWrapLayout = Instance.new("UIListLayout")
ProfileWrapLayout.Padding = UDim.new(0, 4)
ProfileWrapLayout.SortOrder = Enum.SortOrder.LayoutOrder
ProfileWrapLayout.Parent = ProfileWrapper

local ProfileCard = Instance.new("Frame")
ProfileCard.Name = "ProfileCard"
ProfileCard.Size = UDim2.new(1, 0, 0, 56)
ProfileCard.LayoutOrder = 1
ProfileCard.Parent = ProfileWrapper

local ProfileCardCorner = Instance.new("UICorner")
ProfileCardCorner.CornerRadius = UDim.new(0, 10)
ProfileCardCorner.Parent = ProfileCard

local ProfileCardStroke = Instance.new("UIStroke")
ProfileCardStroke.Thickness = 1
ProfileCardStroke.Parent = ProfileCard

local ProfileLabel = Instance.new("TextLabel")
ProfileLabel.Position = UDim2.fromOffset(12, 7)
ProfileLabel.Size = UDim2.new(1, -24, 0, 14)
ProfileLabel.BackgroundTransparency = 1
ProfileLabel.Font = Enum.Font.RobotoMono
ProfileLabel.Text = "CONFIG PROFILE NAME"
ProfileLabel.TextSize = 10
ProfileLabel.TextXAlignment = Enum.TextXAlignment.Left
ProfileLabel.Parent = ProfileCard

local ProfileBox = Instance.new("TextBox")
ProfileBox.Position = UDim2.fromOffset(12, 24)
ProfileBox.Size = UDim2.new(1, -128, 0, 24)
ProfileBox.ClearTextOnFocus = false
ProfileBox.Font = Enum.Font.RobotoMono
ProfileBox.PlaceholderText = "default"
ProfileBox.Text = Config.ProfileName
ProfileBox.TextSize = 12
ProfileBox.TextXAlignment = Enum.TextXAlignment.Left
ProfileBox.Parent = ProfileCard

local ProfileBoxCorner = Instance.new("UICorner")
ProfileBoxCorner.CornerRadius = UDim.new(0, 6)
ProfileBoxCorner.Parent = ProfileBox

local ProfileBoxStroke = Instance.new("UIStroke")
ProfileBoxStroke.Thickness = 1
ProfileBoxStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
ProfileBoxStroke.Parent = ProfileBox

local ProfileBoxPad = Instance.new("UIPadding")
ProfileBoxPad.PaddingLeft = UDim.new(0, 8)
ProfileBoxPad.PaddingRight = UDim.new(0, 8)
ProfileBoxPad.Parent = ProfileBox

local SelectProfileBtn = Instance.new("TextButton")
SelectProfileBtn.Name = "SelectProfileBtn"
SelectProfileBtn.AnchorPoint = Vector2.new(1, 0)
SelectProfileBtn.Position = UDim2.new(1, -12, 0, 24)
SelectProfileBtn.Size = UDim2.fromOffset(100, 24)
SelectProfileBtn.AutoButtonColor = false
SelectProfileBtn.Font = Enum.Font.SourceSansSemibold
SelectProfileBtn.Text = "SAVED [v]"
SelectProfileBtn.TextSize = 10
SelectProfileBtn.Parent = ProfileCard

local SelectBtnCorner = Instance.new("UICorner")
SelectBtnCorner.CornerRadius = UDim.new(0, 6)
SelectBtnCorner.Parent = SelectProfileBtn

local SelectBtnStroke = Instance.new("UIStroke")
SelectBtnStroke.Thickness = 1
SelectBtnStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
SelectBtnStroke.Parent = SelectProfileBtn

-- Expandable Saved Configs Drawer
local ProfileDrawer = Instance.new("Frame")
ProfileDrawer.Name = "ProfileDrawer"
ProfileDrawer.Size = UDim2.new(1, 0, 0, 0)
ProfileDrawer.ClipsDescendants = true
ProfileDrawer.Visible = false
ProfileDrawer.LayoutOrder = 2
ProfileDrawer.Parent = ProfileWrapper

local ProfileDrawerCorner = Instance.new("UICorner")
ProfileDrawerCorner.CornerRadius = UDim.new(0, 8)
ProfileDrawerCorner.Parent = ProfileDrawer

local ProfileDrawerStroke = Instance.new("UIStroke")
ProfileDrawerStroke.Thickness = 1
ProfileDrawerStroke.Parent = ProfileDrawer

local ProfileScroll = Instance.new("ScrollingFrame")
ProfileScroll.Position = UDim2.fromOffset(8, 6)
ProfileScroll.Size = UDim2.new(1, -16, 1, -12)
ProfileScroll.BackgroundTransparency = 1
ProfileScroll.BorderSizePixel = 0
ProfileScroll.ScrollBarThickness = 2
ProfileScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
ProfileScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
ProfileScroll.Parent = ProfileDrawer

local ProfileScrollLayout = Instance.new("UIListLayout")
ProfileScrollLayout.Padding = UDim.new(0, 4)
ProfileScrollLayout.SortOrder = Enum.SortOrder.LayoutOrder
ProfileScrollLayout.Parent = ProfileScroll

local profileDrawerOpen = false

registerTheme(function(t)
	local surfaceAlpha = math.clamp(Config.BgTransparency * 0.78, 0, 0.85)
	ProfileCard.BackgroundColor3 = t.Surface
	ProfileCard.BackgroundTransparency = surfaceAlpha
	ProfileCardStroke.Color = t.SubBorder
	ProfileLabel.TextColor3 = t.TextSecondary
	ProfileBox.BackgroundColor3 = t.Background
	ProfileBox.BackgroundTransparency = surfaceAlpha
	ProfileBox.TextColor3 = t.TextPrimary
	ProfileBox.PlaceholderColor3 = t.TextSecondary
	ProfileBoxStroke.Color = t.SubBorder

	SelectProfileBtn.BackgroundColor3 = t.SubSurface
	SelectProfileBtn.BackgroundTransparency = surfaceAlpha
	SelectProfileBtn.TextColor3 = t.TextPrimary
	SelectProfileBtn.Text = profileDrawerOpen and "SAVED [^]" or "SAVED [v]"
	SelectBtnStroke.Color = profileDrawerOpen and t.Border or t.SubBorder

	ProfileDrawer.BackgroundColor3 = t.SubSurface
	ProfileDrawer.BackgroundTransparency = surfaceAlpha
	ProfileDrawerStroke.Color = t.SubBorder
	ProfileScroll.ScrollBarImageColor3 = t.SubBorder
end)

ProfileBox.FocusLost:Connect(function()
	Config.ProfileName = sanitizeProfileName(ProfileBox.Text)
	ProfileBox.Text = Config.ProfileName
	saveMeta()
end)

createFeatureItem({
	Parent = SettingsPage,
	Label = "Auto Load",
	SubText = "AUTO LOAD SAVED CONFIG ON START",
	ConfigKey = "AutoLoad",
	LayoutOrder = 3,
	OnChanged = function()
		Config.ProfileName = sanitizeProfileName(ProfileBox.Text)
		saveMeta()
	end,
})

local ActionsRow = Instance.new("Frame")
ActionsRow.Name = "ActionsRow"
ActionsRow.Size = UDim2.new(1, 0, 0, 42)
ActionsRow.BackgroundTransparency = 1
ActionsRow.LayoutOrder = 4
ActionsRow.Parent = SettingsPage

local ActionsLayout = Instance.new("UIListLayout")
ActionsLayout.FillDirection = Enum.FillDirection.Horizontal
ActionsLayout.Padding = UDim.new(0, 8)
ActionsLayout.Parent = ActionsRow

local function makeActionBtn(text, isPrimary)
	local Btn = Instance.new("TextButton")
	Btn.Size = UDim2.new(0.5, -4, 1, 0)
	Btn.AutoButtonColor = false
	Btn.Font = Enum.Font.SourceSansSemibold
	Btn.Text = text
	Btn.TextSize = 12
	Btn.Parent = ActionsRow

	local Corner = Instance.new("UICorner")
	Corner.CornerRadius = UDim.new(0, 10)
	Corner.Parent = Btn

	local Stroke = Instance.new("UIStroke")
	Stroke.Thickness = 1
	Stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	Stroke.Parent = Btn

	registerTheme(function(t)
		Btn.BackgroundTransparency = 1
		Btn.TextColor3 = t.TextPrimary
		Stroke.Color = isPrimary and t.Border or t.SubBorder
		Stroke.Thickness = isPrimary and 1.8 or 1
	end)

	return Btn
end

local SaveBtn = makeActionBtn("SAVE / OVERWRITE", true)
local LoadBtn = makeActionBtn("LOAD CONFIG", false)

local StatusLabel = Instance.new("TextLabel")
StatusLabel.Name = "StatusLabel"
StatusLabel.Size = UDim2.new(1, 0, 0, 18)
StatusLabel.BackgroundTransparency = 1
StatusLabel.Font = Enum.Font.RobotoMono
StatusLabel.Text = hasFileApi and "STORAGE: FILE SYSTEM READY" or "STORAGE: STUDIO SESSION ATTRIBUTE"
StatusLabel.TextSize = 10
StatusLabel.TextXAlignment = Enum.TextXAlignment.Left
StatusLabel.LayoutOrder = 5
StatusLabel.Parent = SettingsPage

registerTheme(function(t)
	StatusLabel.TextColor3 = t.TextSecondary
end)

local statusToken = 0
local function setStatus(msg)
	statusToken += 1
	local myToken = statusToken
	StatusLabel.Text = msg
	task.delay(2.5, function()
		if statusToken == myToken then
			StatusLabel.Text = hasFileApi and "STORAGE: FILE SYSTEM READY" or "STORAGE: STUDIO SESSION ATTRIBUTE"
		end
	end)
end

local function rebuildProfileList()
	for _, child in ipairs(ProfileScroll:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	local profiles = getSavedProfiles()
	local t = Themes[Config.Theme]
	local surfaceAlpha = math.clamp(Config.BgTransparency * 0.78, 0, 0.85)

	if #profiles == 0 then
		local EmptyLbl = Instance.new("TextLabel")
		EmptyLbl.Size = UDim2.new(1, 0, 0, 26)
		EmptyLbl.BackgroundTransparency = 1
		EmptyLbl.Font = Enum.Font.RobotoMono
		EmptyLbl.Text = "NO SAVED CONFIGS YET"
		EmptyLbl.TextSize = 11
		EmptyLbl.TextColor3 = t.TextSecondary
		EmptyLbl.Parent = ProfileScroll
		return
	end

	for idx, profName in ipairs(profiles) do
		local selected = profName == Config.ProfileName
		local ItemBtn = Instance.new("TextButton")
		ItemBtn.Size = UDim2.new(1, -4, 0, 26)
		ItemBtn.AutoButtonColor = false
		ItemBtn.BackgroundTransparency = 1
		ItemBtn.Font = Enum.Font.RobotoMono
		ItemBtn.Text = "  " .. profName .. (selected and "  [ACTIVE]" or "")
		ItemBtn.TextSize = 11
		ItemBtn.TextColor3 = selected and t.TextPrimary or t.TextSecondary
		ItemBtn.TextXAlignment = Enum.TextXAlignment.Left
		ItemBtn.LayoutOrder = idx
		ItemBtn.Parent = ProfileScroll

		local ItemCorner = Instance.new("UICorner")
		ItemCorner.CornerRadius = UDim.new(0, 6)
		ItemCorner.Parent = ItemBtn

		local ItemStroke = Instance.new("UIStroke")
		ItemStroke.Thickness = selected and 1.8 or 1
		ItemStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		ItemStroke.Color = selected and t.Border or t.SubBorder
		ItemStroke.Parent = ItemBtn

		ItemBtn.MouseButton1Click:Connect(function()
			ProfileBox.Text = profName
			local ok, res = loadConfigProfile(profName)
			if ok then
				ProfileBox.Text = Config.ProfileName
				applyTheme(Config.Theme)
				rebuildProfileList()
				setStatus("LOADED: " .. res)
			else
				setStatus(tostring(res))
			end
		end)
	end
end

registerTheme(rebuildProfileList)

SelectProfileBtn.MouseButton1Click:Connect(function()
	profileDrawerOpen = not profileDrawerOpen
	if profileDrawerOpen then
		rebuildProfileList()
		ProfileDrawer.Visible = true
		TweenService:Create(ProfileDrawer, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
			Size = UDim2.new(1, 0, 0, 96),
		}):Play()
	else
		local tw = TweenService:Create(ProfileDrawer, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
			Size = UDim2.new(1, 0, 0, 0),
		})
		tw:Play()
		tw.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed and not profileDrawerOpen then
				ProfileDrawer.Visible = false
			end
		end)
	end
	applyTheme(Config.Theme)
end)

SaveBtn.MouseButton1Click:Connect(function()
	local name = sanitizeProfileName(ProfileBox.Text)
	ProfileBox.Text = name
	local ok, result = saveConfigProfile(name)
	if ok then
		rebuildProfileList()
		setStatus("SAVED & OVERWRITTEN: " .. result)
	else
		setStatus("SAVE FAILED: " .. tostring(result))
	end
end)

LoadBtn.MouseButton1Click:Connect(function()
	local name = sanitizeProfileName(ProfileBox.Text)
	ProfileBox.Text = name
	local ok, result = loadConfigProfile(name)
	if ok then
		ProfileBox.Text = Config.ProfileName
		applyTheme(Config.Theme)
		rebuildProfileList()
		setStatus("LOADED: " .. result)
	else
		setStatus(tostring(result))
	end
end)

--// Startup Auto-Load Check
do
	local metaRaw = readRawData(META_PATH)
	if metaRaw then
		local okMeta, meta = pcall(function()
			return HttpService:JSONDecode(metaRaw)
		end)
		if okMeta and type(meta) == "table" then
			if type(meta.Profiles) == "table" then
				for _, pName in ipairs(meta.Profiles) do
					if type(pName) == "string" then
						registerProfileName(pName)
					end
				end
			end
			if type(meta.ProfileName) == "string" then
				Config.ProfileName = sanitizeProfileName(meta.ProfileName)
				ProfileBox.Text = Config.ProfileName
			end
			if type(meta.AutoLoad) == "boolean" then
				Config.AutoLoad = meta.AutoLoad
			end
			if Config.AutoLoad then
				local okLoad, res = loadConfigProfile(Config.ProfileName)
				if okLoad then
					ProfileBox.Text = Config.ProfileName
					setStatus("AUTO-LOADED: " .. res)
				end
			end
		end
	end
	getSavedProfiles()
	applyTheme(Config.Theme)
end
end -- end Settings Tab Controls block

--// Radial Wheel UI Mode (Switchable with Classic Panel UI)
do
	local RADIAL_TABS = {
		{ Key = "HOME", Title = "HOME", Full = "HOME // KAI GRID" },
		{ Key = "ESP", Title = "ESP", Full = "ESP // OVERLAY" },
		{ Key = "MOVEMENT", Title = "MOVE", Full = "PLAYER // MOVEMENT" },
		{ Key = "FLING", Title = "FLING", Full = "TARGET // FLING" },
		{ Key = "AURA", Title = "AURA", Full = "ANGEL // AURA" },
		{ Key = "VISUAL", Title = "VISUAL", Full = "WORLD // VISUALS" },
		{ Key = "SETTINGS", Title = "SET", Full = "SYSTEM // SETTINGS" },
	}
	local WHEEL_RADIUS = 112
	local CIRCLE_SIZE = 52
	local CENTER_X = 150
	local CENTER_Y = 150

	local RadialContainer = Instance.new("Frame")
	RadialContainer.Name = "RadialContainer"
	RadialContainer.AnchorPoint = Vector2.new(0.5, 0.5)
	RadialContainer.Position = UDim2.new(0.5, 0, 0.5, 0)
	RadialContainer.Size = UDim2.fromOffset(300, 300)
	RadialContainer.BackgroundTransparency = 1
	RadialContainer.ClipsDescendants = false
	RadialContainer.Visible = false
	RadialContainer.ZIndex = 20
	RadialContainer.Parent = ScreenGui

	local RadialWheel = Instance.new("Frame")
	RadialWheel.Name = "RadialWheel"
	RadialWheel.Position = UDim2.fromOffset(0, 38)
	RadialWheel.Size = UDim2.fromOffset(300, 300)
	RadialWheel.BackgroundTransparency = 1
	RadialWheel.ZIndex = 22
	RadialWheel.Parent = RadialContainer

	local RadialRectUI = Instance.new("Frame")
	RadialRectUI.Name = "RadialRectUI"
	RadialRectUI.Position = UDim2.fromOffset(312, 0)
	RadialRectUI.Size = UDim2.fromOffset(560, 376)
	RadialRectUI.BorderSizePixel = 0
	RadialRectUI.Visible = false
	RadialRectUI.ClipsDescendants = false
	RadialRectUI.ZIndex = 20
	RadialRectUI.Parent = RadialContainer

	local RRectCorner = Instance.new("UICorner")
	RRectCorner.CornerRadius = UDim.new(0, 18)
	RRectCorner.Parent = RadialRectUI

	local RRectStroke = Instance.new("UIStroke")
	RRectStroke.Thickness = 1.5
	RRectStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	RRectStroke.Parent = RadialRectUI

	local RRectStrokeGrad = Instance.new("UIGradient")
	RRectStrokeGrad.Rotation = 45
	RRectStrokeGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.5, 0.55),
		NumberSequenceKeypoint.new(1, 0),
	})
	RRectStrokeGrad.Parent = RRectStroke

	local RRectFrostGrad = Instance.new("UIGradient")
	RRectFrostGrad.Rotation = 135
	RRectFrostGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.5, 0.08),
		NumberSequenceKeypoint.new(1, 0),
	})
	RRectFrostGrad.Parent = RadialRectUI

	local RHeaderBar = Instance.new("Frame")
	RHeaderBar.Name = "RadialHeaderBar"
	RHeaderBar.Position = UDim2.fromOffset(16, 8)
	RHeaderBar.Size = UDim2.new(1, -32, 0, 46)
	RHeaderBar.BackgroundTransparency = 1
	RHeaderBar.ZIndex = 22
	RHeaderBar.Parent = RadialRectUI

	local RTitleAccent = Instance.new("Frame")
	RTitleAccent.Position = UDim2.fromOffset(0, 11)
	RTitleAccent.Size = UDim2.fromOffset(3, 24)
	RTitleAccent.BorderSizePixel = 0
	RTitleAccent.Parent = RHeaderBar

	local RTitleAccentC = Instance.new("UICorner")
	RTitleAccentC.CornerRadius = UDim.new(1, 0)
	RTitleAccentC.Parent = RTitleAccent

	local RTabTitle = Instance.new("TextLabel")
	RTabTitle.Position = UDim2.fromOffset(10, 0)
	RTabTitle.Size = UDim2.new(1, -240, 1, 0)
	RTabTitle.BackgroundTransparency = 1
	RTabTitle.Font = Enum.Font.SourceSansSemibold
	RTabTitle.Text = "HOME // KAI GRID"
	RTabTitle.TextSize = 16
	RTabTitle.TextXAlignment = Enum.TextXAlignment.Left
	RTabTitle.Parent = RHeaderBar

	local function makeRHeaderBtn(text, posX, width)
		local b = Instance.new("TextButton")
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Position = UDim2.new(1, posX, 0.5, 0)
		b.Size = UDim2.fromOffset(width, 28)
		b.AutoButtonColor = false
		b.Font = Enum.Font.SourceSansSemibold
		b.Text = text
		b.TextSize = 11
		b.Parent = RHeaderBar

		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 8)
		c.Parent = b

		local s = Instance.new("UIStroke")
		s.Thickness = 1
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Parent = b
		return b, s
	end

	local RSwitchBtn, RSwitchStroke = makeRHeaderBtn("UI: RADIAL", -132, 82)
	local RThemeBtn, RThemeStroke = makeRHeaderBtn("THEME: BLK", -36, 90)
	local RCloseBtn, RCloseStroke = makeRHeaderBtn("✕", 0, 28)

	local RDivider = Instance.new("Frame")
	RDivider.Position = UDim2.fromOffset(16, 56)
	RDivider.Size = UDim2.new(1, -32, 0, 1)
	RDivider.BorderSizePixel = 0
	RDivider.ZIndex = 22
	RDivider.Parent = RadialRectUI

	local RDivGrad = Instance.new("UIGradient")
	RDivGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.85),
		NumberSequenceKeypoint.new(0.2, 0),
		NumberSequenceKeypoint.new(0.8, 0),
		NumberSequenceKeypoint.new(1, 0.85),
	})
	RDivGrad.Parent = RDivider

	local RadialPagesContainer = Instance.new("Frame")
	RadialPagesContainer.Name = "RadialPagesContainer"
	RadialPagesContainer.Position = UDim2.fromOffset(16, 64)
	RadialPagesContainer.Size = UDim2.new(1, -32, 1, -74)
	RadialPagesContainer.BackgroundTransparency = 1
	RadialPagesContainer.ClipsDescendants = false
	RadialPagesContainer.ZIndex = 22
	RadialPagesContainer.Parent = RadialRectUI

	-- Floating 'UI' button at bottom-left for Radial Mode
	local RadialFloatBtn = Instance.new("TextButton")
	RadialFloatBtn.Name = "RadialFloatBtn"
	RadialFloatBtn.Size = UDim2.fromOffset(42, 42)
	RadialFloatBtn.Position = UDim2.new(0, 20, 1, -64)
	RadialFloatBtn.AutoButtonColor = false
	RadialFloatBtn.Font = Enum.Font.SourceSansSemibold
	RadialFloatBtn.Text = "UI"
	RadialFloatBtn.TextSize = 13
	RadialFloatBtn.Visible = false
	RadialFloatBtn.ZIndex = 25
	RadialFloatBtn.Parent = ScreenGui

	local FloatC = Instance.new("UICorner")
	FloatC.CornerRadius = UDim.new(1, 0)
	FloatC.Parent = RadialFloatBtn

	local FloatS = Instance.new("UIStroke")
	FloatS.Thickness = 1.5
	FloatS.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	FloatS.Parent = RadialFloatBtn

	local RadialBtns = {}
	local isRectOpen = false
	local currentRadialKey = nil

	local function refreshRadialVisuals()
		local t = Themes[Config.Theme]
		local surfaceAlpha = math.clamp(Config.BgTransparency * 0.78, 0, 0.85)
		RadialRectUI.BackgroundColor3 = t.Background
		RadialRectUI.BackgroundTransparency = Config.BgTransparency
		RRectStroke.Color = t.Border
		RRectFrostGrad.Enabled = Config.BgTransparency > 0.02
		RTitleAccent.BackgroundColor3 = t.Accent
		RTabTitle.TextColor3 = t.TextPrimary
		RDivider.BackgroundColor3 = t.SubBorder

		RSwitchBtn.BackgroundColor3 = t.Surface
		RSwitchBtn.BackgroundTransparency = surfaceAlpha
		RSwitchBtn.TextColor3 = t.TextPrimary
		RSwitchStroke.Color = t.SubBorder

		RThemeBtn.BackgroundColor3 = t.Surface
		RThemeBtn.BackgroundTransparency = surfaceAlpha
		RThemeBtn.TextColor3 = t.TextPrimary
		RThemeStroke.Color = t.SubBorder
		RThemeBtn.Text = Config.Theme == "Dark" and "THEME: BLK" or "THEME: WHT"

		RCloseBtn.BackgroundColor3 = t.Surface
		RCloseBtn.BackgroundTransparency = surfaceAlpha
		RCloseBtn.TextColor3 = t.TextPrimary
		RCloseStroke.Color = t.SubBorder

		RadialFloatBtn.BackgroundColor3 = t.Surface
		RadialFloatBtn.BackgroundTransparency = surfaceAlpha
		RadialFloatBtn.TextColor3 = t.TextPrimary
		FloatS.Color = t.Border

		for _, rTab in ipairs(RADIAL_TABS) do
			local item = RadialBtns[rTab.Key]
			if item then
				local active = isRectOpen and (currentRadialKey == rTab.Key)
				item.Btn.BackgroundColor3 = active and t.Accent or t.Surface
				item.Btn.BackgroundTransparency = active and 0 or surfaceAlpha
				item.Btn.TextColor3 = active and t.AccentText or t.TextPrimary
				item.Stroke.Color = active and t.Border or t.SubBorder
				item.Stroke.Thickness = active and 1.8 or 1
			end
		end
	end

	registerTheme(refreshRadialVisuals)

	local ALL_PAGES = { HomePage, EspPage, MovementPage, FlingPage, AuraPage, VisualPage, SettingsPage }

	local function openRadialRect(tabKey)
		isRectOpen = true
		currentRadialKey = tabKey
		RadialContainer.Size = UDim2.fromOffset(872, 376)
		RadialRectUI.Size = UDim2.fromOffset(560, 376)
		RadialRectUI.Position = UDim2.fromOffset(324, 0)
		RadialRectUI.Visible = true
		RadialRectUI.ClipsDescendants = false

		for _, p in ipairs(ALL_PAGES) do
			p.Parent = RadialPagesContainer
		end

		for _, rTab in ipairs(RADIAL_TABS) do
			if rTab.Key == tabKey then
				RTabTitle.Text = rTab.Full
				break
			end
		end

		setActiveTab(tabKey)
		refreshRadialVisuals()

		TweenService:Create(RadialRectUI, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(312, 0),
		}):Play()

		local t = Themes[Config.Theme]
		for _, rTab in ipairs(RADIAL_TABS) do
			local item = RadialBtns[rTab.Key]
			local active = (rTab.Key == tabKey)
			TweenService:Create(item.Btn, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(active and (CIRCLE_SIZE + 5) or CIRCLE_SIZE, active and (CIRCLE_SIZE + 5) or CIRCLE_SIZE),
				BackgroundColor3 = active and t.Accent or t.Surface,
			}):Play()
		end
	end

	local function closeRadialRect()
		if not isRectOpen then return end
		if PaletteOpen then setPaletteOpen(false) end
		isRectOpen = false
		currentRadialKey = nil
		refreshRadialVisuals()

		for _, rTab in ipairs(RADIAL_TABS) do
			local item = RadialBtns[rTab.Key]
			TweenService:Create(item.Btn, TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(CIRCLE_SIZE, CIRCLE_SIZE),
			}):Play()
		end

		RadialRectUI.Visible = false
		RadialContainer.Size = UDim2.fromOffset(300, 376)
	end

	local totalTabs = #RADIAL_TABS
	for idx, rTab in ipairs(RADIAL_TABS) do
		local angle = -math.pi / 2 + (idx - 1) * (2 * math.pi / totalTabs)
		local tx = CENTER_X + math.cos(angle) * WHEEL_RADIUS
		local ty = CENTER_Y + math.sin(angle) * WHEEL_RADIUS

		local cBtn = Instance.new("TextButton")
		cBtn.Name = "Radial_" .. rTab.Key
		cBtn.AnchorPoint = Vector2.new(0.5, 0.5)
		cBtn.Position = UDim2.fromOffset(tx, ty)
		cBtn.Size = UDim2.fromOffset(CIRCLE_SIZE, CIRCLE_SIZE)
		cBtn.AutoButtonColor = false
		cBtn.Font = Enum.Font.SourceSansSemibold
		cBtn.Text = rTab.Title
		cBtn.TextSize = 12
		cBtn.Parent = RadialWheel

		local cCorner = Instance.new("UICorner")
		cCorner.CornerRadius = UDim.new(1, 0)
		cCorner.Parent = cBtn

		local cStroke = Instance.new("UIStroke")
		cStroke.Thickness = 1
		cStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		cStroke.Parent = cBtn

		cBtn.MouseEnter:Connect(function()
			if currentRadialKey ~= rTab.Key then
				local t = Themes[Config.Theme]
				TweenService:Create(cBtn, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Size = UDim2.fromOffset(CIRCLE_SIZE + 4, CIRCLE_SIZE + 4),
				}):Play()
				TweenService:Create(cStroke, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Color = t.Border,
				}):Play()
			end
		end)

		cBtn.MouseLeave:Connect(function()
			if currentRadialKey ~= rTab.Key then
				local t = Themes[Config.Theme]
				TweenService:Create(cBtn, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Size = UDim2.fromOffset(CIRCLE_SIZE, CIRCLE_SIZE),
				}):Play()
				TweenService:Create(cStroke, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Color = t.SubBorder,
				}):Play()
			end
		end)

		cBtn.MouseButton1Click:Connect(function()
			if isRectOpen and currentRadialKey == rTab.Key then
				closeRadialRect()
			else
				openRadialRect(rTab.Key)
			end
		end)

		RadialBtns[rTab.Key] = { Btn = cBtn, Stroke = cStroke, TargetX = tx, TargetY = ty }
	end

	RCloseBtn.MouseButton1Click:Connect(closeRadialRect)
	RThemeBtn.MouseButton1Click:Connect(function()
		applyTheme(Config.Theme == "Dark" and "Light" or "Dark")
	end)
	RSwitchBtn.MouseButton1Click:Connect(function()
		switchUIMode("Panel")
	end)

	-- Dragging for RadialRectUI header
	do
		local dragging, dragStart, startPos = false, nil, nil
		RHeaderBar.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragStart = input.Position
				startPos = RadialContainer.Position
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				local delta = input.Position - dragStart
				RadialContainer.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)
	end

	-- Floating button drag + click
	do
		local fDrag, fMoved, fStart, fPos = false, false, nil, nil
		RadialFloatBtn.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				fDrag = true
				fMoved = false
				fStart = input.Position
				fPos = RadialFloatBtn.Position
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if fDrag and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				local delta = input.Position - fStart
				if delta.Magnitude > 4 then fMoved = true end
				RadialFloatBtn.Position = UDim2.new(fPos.X.Scale, fPos.X.Offset + delta.X, fPos.Y.Scale, fPos.Y.Offset + delta.Y)
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				fDrag = false
			end
		end)
		RadialFloatBtn.MouseButton1Click:Connect(function()
			if not fMoved then
				setUIOpen(not Config.UIOpen)
			end
		end)
	end

	setRadialOpen = function(isOpen)
		Config.UIOpen = isOpen
		updateFrostEffect()
		if isOpen then
			RadialContainer.Visible = true
			RadialContainer.Size = UDim2.fromOffset(300, 376)
			RadialRectUI.Visible = false
			RadialRectUI.Size = UDim2.fromOffset(560, 376)
			isRectOpen = false
			currentRadialKey = nil
			refreshRadialVisuals()

			for idx, rTab in ipairs(RADIAL_TABS) do
				local item = RadialBtns[rTab.Key]
				item.Btn.Position = UDim2.fromOffset(CENTER_X, CENTER_Y)
				item.Btn.Size = UDim2.fromOffset(0, 0)
				task.delay((idx - 1) * 0.03, function()
					if Config.UIOpen and Config.UIMode == "Radial" then
						TweenService:Create(item.Btn, TweenInfo.new(0.38, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
							Position = UDim2.fromOffset(item.TargetX, item.TargetY),
							Size = UDim2.fromOffset(CIRCLE_SIZE, CIRCLE_SIZE),
						}):Play()
					end
				end)
			end
		else
			if PaletteOpen then setPaletteOpen(false) end
			if isRectOpen then closeRadialRect() end
			for _, rTab in ipairs(RADIAL_TABS) do
				local item = RadialBtns[rTab.Key]
				TweenService:Create(item.Btn, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
					Position = UDim2.fromOffset(CENTER_X, CENTER_Y),
					Size = UDim2.fromOffset(0, 0),
				}):Play()
			end
			task.delay(0.24, function()
				if not Config.UIOpen or Config.UIMode ~= "Radial" then
					RadialContainer.Visible = false
				end
			end)
		end
	end

	switchUIMode = function(mode)
		if PaletteOpen then setPaletteOpen(false) end
		Config.UIMode = (mode == "Radial") and "Radial" or "Panel"

		if Config.UIMode == "Radial" then
			MenuHolder.Visible = false
			StatusBar.Visible = false
			for _, p in ipairs(ALL_PAGES) do
				p.Parent = RadialPagesContainer
			end
			PaletteCanvas.Parent = RadialRectUI
			RadialFloatBtn.Visible = true
			setRadialOpen(true)
			openRadialRect(Config.ActiveTab or "HOME")
		else
			RadialFloatBtn.Visible = false
			RadialContainer.Visible = false
			isRectOpen = false
			currentRadialKey = nil
			for _, p in ipairs(ALL_PAGES) do
				p.Parent = PageContainer
			end
			PaletteCanvas.Parent = MenuHolder
			StatusBar.Visible = true
			setUIOpen(true)
			setActiveTab(Config.ActiveTab or "HOME")
		end
		applyTheme(Config.Theme)
	end
end -- end Radial UI block

--// Pop-Out Toggle Animation (Right Shift)
local ActiveTweens = {}
local function cancelTweens()
	for _, tw in ipairs(ActiveTweens) do
		tw:Cancel()
	end
	table.clear(ActiveTweens)
end

setUIOpen = function(isOpen)
	if Config.UIMode == "Radial" and setRadialOpen then
		setRadialOpen(isOpen)
		return
	end
	Config.UIOpen = isOpen
	updateFrostEffect()
	cancelTweens()

	if isOpen then
		MenuHolder.Visible = true
		MenuScale.Scale = 0.80
		MenuHolder.Position = HIDDEN_POS

		local scaleTw = TweenService:Create(
			MenuScale,
			TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = 1 }
		)
		local posTw = TweenService:Create(
			MenuHolder,
			TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
			{ Position = BASE_POS }
		)

		table.insert(ActiveTweens, scaleTw)
		table.insert(ActiveTweens, posTw)
		scaleTw:Play()
		posTw:Play()
	else
		if PaletteOpen then
			setPaletteOpen(false)
		end

		local scaleTw = TweenService:Create(
			MenuScale,
			TweenInfo.new(0.20, Enum.EasingStyle.Back, Enum.EasingDirection.In),
			{ Scale = 0.82 }
		)
		local posTw = TweenService:Create(
			MenuHolder,
			TweenInfo.new(0.20, Enum.EasingStyle.Quint, Enum.EasingDirection.In),
			{ Position = HIDDEN_POS }
		)

		table.insert(ActiveTweens, scaleTw)
		table.insert(ActiveTweens, posTw)
		scaleTw:Play()
		posTw:Play()

		scaleTw.Completed:Connect(function(playbackState)
			if playbackState == Enum.PlaybackState.Completed and not Config.UIOpen then
				MenuHolder.Visible = false
			end
		end)
	end
end

UserInputService.InputBegan:Connect(function(input)
	if UserInputService:GetFocusedTextBox() then
		return
	end
	if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.RightShift then
		setUIOpen(not Config.UIOpen)
	end
end)

if Config.UIMode == "Radial" and switchUIMode then
	switchUIMode("Radial")
else
	setUIOpen(true)
end

--// ESP Math & Rendering Helpers
do
local NEAR_PLANE = -0.15

local function clipSegmentAndProject(camera, p1World, p2World)
	local camCF = camera.CFrame
	local p1Cam = camCF:PointToObjectSpace(p1World)
	local p2Cam = camCF:PointToObjectSpace(p2World)

	if p1Cam.Z > NEAR_PLANE and p2Cam.Z > NEAR_PLANE then
		return nil, nil
	end

	if p1Cam.Z > NEAR_PLANE then
		local t = (NEAR_PLANE - p1Cam.Z) / (p2Cam.Z - p1Cam.Z)
		p1Cam = p1Cam:Lerp(p2Cam, t)
	elseif p2Cam.Z > NEAR_PLANE then
		local t = (NEAR_PLANE - p2Cam.Z) / (p1Cam.Z - p2Cam.Z)
		p2Cam = p2Cam:Lerp(p1Cam, t)
	end

	local w1 = camCF:PointToWorldSpace(p1Cam)
	local w2 = camCF:PointToWorldSpace(p2Cam)

	local v1 = camera:WorldToViewportPoint(w1)
	local v2 = camera:WorldToViewportPoint(w2)
	return Vector2.new(v1.X, v1.Y), Vector2.new(v2.X, v2.Y)
end

local function updateLineFrame(frame, p1, p2, thickness, color)
	local diff = p2 - p1
	local length = diff.Magnitude
	if length < 1 then
		frame.Visible = false
		return
	end
	local mid = (p1 + p2) * 0.5
	frame.Position = UDim2.fromOffset(mid.X, mid.Y)
	frame.Size = UDim2.fromOffset(length, thickness)
	frame.Rotation = math.deg(math.atan2(diff.Y, diff.X))
	if color then
		frame.BackgroundColor3 = color
	end
	frame.Visible = true
end

local BODY_PART_NAMES = {
	Head = true,
	Torso = true,
	["Left Arm"] = true,
	["Right Arm"] = true,
	["Left Leg"] = true,
	["Right Leg"] = true,
	UpperTorso = true,
	LowerTorso = true,
	LeftUpperArm = true,
	LeftLowerArm = true,
	LeftHand = true,
	RightUpperArm = true,
	RightLowerArm = true,
	RightHand = true,
	LeftUpperLeg = true,
	LeftLowerLeg = true,
	LeftFoot = true,
	RightUpperLeg = true,
	RightLowerLeg = true,
	RightFoot = true,
	HumanoidRootPart = true,
}

local R15_BONES = {
	{ "Head", "UpperTorso" },
	{ "UpperTorso", "LowerTorso" },
	{ "UpperTorso", "LeftUpperArm" },
	{ "LeftUpperArm", "LeftLowerArm" },
	{ "LeftLowerArm", "LeftHand" },
	{ "UpperTorso", "RightUpperArm" },
	{ "RightUpperArm", "RightLowerArm" },
	{ "RightLowerArm", "RightHand" },
	{ "LowerTorso", "LeftUpperLeg" },
	{ "LeftUpperLeg", "LeftLowerLeg" },
	{ "LeftLowerLeg", "LeftFoot" },
	{ "LowerTorso", "RightUpperLeg" },
	{ "RightUpperLeg", "RightLowerLeg" },
	{ "RightLowerLeg", "RightFoot" },
}

local R6_BONES = {
	{ "Head", "Torso" },
	{ "Torso", "Left Arm" },
	{ "Torso", "Right Arm" },
	{ "Torso", "Left Leg" },
	{ "Torso", "Right Leg" },
}

local CORNER_SIGNS = {
	Vector3.new(-1, -1, -1),
	Vector3.new(1, -1, -1),
	Vector3.new(-1, 1, -1),
	Vector3.new(1, 1, -1),
	Vector3.new(-1, -1, 1),
	Vector3.new(1, -1, 1),
	Vector3.new(-1, 1, 1),
	Vector3.new(1, 1, 1),
}

local BOX_HALF_EXTENTS = Vector3.new(1.85, 2.75, 1.35)

local function computeScreenBox(camera, hrp, vpSize)
	local minX, minY = math.huge, math.huge
	local maxX, maxY = -math.huge, -math.huge
	local anyInFront = false

	local cf = hrp.CFrame
	for i = 1, 8 do
		local worldCorner = cf:PointToWorldSpace(BOX_HALF_EXTENTS * CORNER_SIGNS[i])
		local vp = camera:WorldToViewportPoint(worldCorner)
		if vp.Z > 0 then
			anyInFront = true
			if vp.X < minX then minX = vp.X end
			if vp.Y < minY then minY = vp.Y end
			if vp.X > maxX then maxX = vp.X end
			if vp.Y > maxY then maxY = vp.Y end
		end
	end

	if not anyInFront then
		return nil
	end

	if maxX < 0 or minX > vpSize.X or maxY < 0 or minY > vpSize.Y then
		return nil
	end

	return minX, minY, math.max(maxX - minX, 8), math.max(maxY - minY, 12)
end

local function cacheCharacterParts(entry, character)
	entry.CachedCharacter = character
	entry.Humanoid = character:FindFirstChildOfClass("Humanoid")
	entry.HRP = character:FindFirstChild("HumanoidRootPart")
	entry.Head = character:FindFirstChild("Head")
	entry.LastDistInt = -1

	local boneList = character:FindFirstChild("UpperTorso") and R15_BONES or R6_BONES
	local bones = {}
	for _, pair in ipairs(boneList) do
		local partA = character:FindFirstChild(pair[1])
		local partB = character:FindFirstChild(pair[2])
		if partA and partB and partA:IsA("BasePart") and partB:IsA("BasePart") then
			table.insert(bones, { partA, partB })
		end
	end
	entry.BoneParts = bones
end

--// Per-Player ESP Object Pool
local EspEntries = {}

local function createEspEntry(player)
	local Root = Instance.new("Frame")
	Root.Name = "ESP_" .. player.Name
	Root.Size = UDim2.fromScale(1, 1)
	Root.BackgroundTransparency = 1
	Root.Visible = false
	Root.Parent = EspLayer

	-- 2D Box
	local BoxOuter = Instance.new("Frame")
	BoxOuter.BackgroundTransparency = 1
	BoxOuter.ZIndex = 2
	BoxOuter.Parent = Root

	local BoxOuterStroke = Instance.new("UIStroke")
	BoxOuterStroke.Color = Color3.fromRGB(0, 0, 0)
	BoxOuterStroke.Thickness = 2.5
	BoxOuterStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	BoxOuterStroke.Parent = BoxOuter

	local BoxInner = Instance.new("Frame")
	BoxInner.Size = UDim2.fromScale(1, 1)
	BoxInner.BackgroundTransparency = 1
	BoxInner.ZIndex = 3
	BoxInner.Parent = BoxOuter

	local BoxInnerStroke = Instance.new("UIStroke")
	BoxInnerStroke.Color = Color3.fromRGB(255, 255, 255)
	BoxInnerStroke.Thickness = 1.2
	BoxInnerStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	BoxInnerStroke.Parent = BoxInner

	-- Skeleton Bone Pool (14 max segments for R15)
	local SkeletonPool = {}
	for i = 1, 14 do
		local BoneOuter = Instance.new("Frame")
		BoneOuter.AnchorPoint = Vector2.new(0.5, 0.5)
		BoneOuter.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
		BoneOuter.BorderSizePixel = 0
		BoneOuter.ZIndex = 2
		BoneOuter.Visible = false
		BoneOuter.Parent = Root

		local BoneInner = Instance.new("Frame")
		BoneInner.AnchorPoint = Vector2.new(0.5, 0.5)
		BoneInner.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		BoneInner.BorderSizePixel = 0
		BoneInner.ZIndex = 3
		BoneInner.Visible = false
		BoneInner.Parent = Root

		SkeletonPool[i] = { Outer = BoneOuter, Inner = BoneInner }
	end

	-- Head ESP Circle
	local HeadRingOuter = Instance.new("Frame")
	HeadRingOuter.AnchorPoint = Vector2.new(0.5, 0.5)
	HeadRingOuter.BackgroundTransparency = 1
	HeadRingOuter.ZIndex = 4
	HeadRingOuter.Visible = false
	HeadRingOuter.Parent = Root

	local HeadOuterCorner = Instance.new("UICorner")
	HeadOuterCorner.CornerRadius = UDim.new(1, 0)
	HeadOuterCorner.Parent = HeadRingOuter

	local HeadOuterStroke = Instance.new("UIStroke")
	HeadOuterStroke.Color = Color3.fromRGB(0, 0, 0)
	HeadOuterStroke.Thickness = 2.4
	HeadOuterStroke.Parent = HeadRingOuter

	local HeadRingInner = Instance.new("Frame")
	HeadRingInner.Size = UDim2.fromScale(1, 1)
	HeadRingInner.BackgroundTransparency = 1
	HeadRingInner.ZIndex = 5
	HeadRingInner.Parent = HeadRingOuter

	local HeadInnerCorner = Instance.new("UICorner")
	HeadInnerCorner.CornerRadius = UDim.new(1, 0)
	HeadInnerCorner.Parent = HeadRingInner

	local HeadInnerStroke = Instance.new("UIStroke")
	HeadInnerStroke.Color = Color3.fromRGB(255, 255, 255)
	HeadInnerStroke.Thickness = 1.2
	HeadInnerStroke.Parent = HeadRingInner

	-- Name Label
	local NameLabel = Instance.new("TextLabel")
	NameLabel.AnchorPoint = Vector2.new(0.5, 1)
	NameLabel.Size = UDim2.fromOffset(200, 16)
	NameLabel.BackgroundTransparency = 1
	NameLabel.Font = Enum.Font.SourceSansSemibold
	NameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	NameLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	NameLabel.TextStrokeTransparency = 0
	NameLabel.TextSize = 12
	NameLabel.ZIndex = 6
	NameLabel.Parent = Root

	-- Distance Label
	local DistLabel = Instance.new("TextLabel")
	DistLabel.AnchorPoint = Vector2.new(0.5, 0)
	DistLabel.Size = UDim2.fromOffset(140, 14)
	DistLabel.BackgroundTransparency = 1
	DistLabel.Font = Enum.Font.RobotoMono
	DistLabel.TextColor3 = Color3.fromRGB(225, 225, 225)
	DistLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	DistLabel.TextStrokeTransparency = 0
	DistLabel.TextSize = 11
	DistLabel.ZIndex = 6
	DistLabel.Parent = Root

	-- Side Health Bar
	local HealthBarBg = Instance.new("Frame")
	HealthBarBg.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
	HealthBarBg.BorderSizePixel = 0
	HealthBarBg.ZIndex = 3
	HealthBarBg.Parent = Root

	local HealthBarStroke = Instance.new("UIStroke")
	HealthBarStroke.Color = Color3.fromRGB(0, 0, 0)
	HealthBarStroke.Thickness = 1
	HealthBarStroke.Parent = HealthBarBg

	local HealthBarFill = Instance.new("Frame")
	HealthBarFill.AnchorPoint = Vector2.new(0, 1)
	HealthBarFill.Position = UDim2.fromScale(0, 1)
	HealthBarFill.Size = UDim2.fromScale(1, 1)
	HealthBarFill.BorderSizePixel = 0
	HealthBarFill.ZIndex = 4
	HealthBarFill.Parent = HealthBarBg

	-- Minecraft Hearts Bar (10 Pure White Solid Hearts under character)
	local HEART_COUNT = 10
	local HEART_SIZE = 10
	local HEART_GAP = 1

	local McHolder = Instance.new("Frame")
	McHolder.Name = "MinecraftHealth"
	McHolder.AnchorPoint = Vector2.new(0.5, 0)
	McHolder.Size = UDim2.fromOffset(HEART_COUNT * HEART_SIZE + (HEART_COUNT - 1) * HEART_GAP, HEART_SIZE)
	McHolder.BackgroundTransparency = 1
	McHolder.ZIndex = 5
	McHolder.Parent = Root

	local Hearts = {}
	for i = 1, HEART_COUNT do
		local Slot = Instance.new("Frame")
		Slot.Size = UDim2.fromOffset(HEART_SIZE, HEART_SIZE)
		Slot.BackgroundTransparency = 1
		Slot.Parent = McHolder

		local EmptyHeart = Instance.new("TextLabel")
		EmptyHeart.Size = UDim2.fromOffset(HEART_SIZE, HEART_SIZE)
		EmptyHeart.BackgroundTransparency = 1
		EmptyHeart.Font = Enum.Font.SourceSansSemibold
		EmptyHeart.Text = "♥"
		EmptyHeart.TextSize = 13
		EmptyHeart.TextColor3 = Color3.fromRGB(28, 28, 28)
		EmptyHeart.TextTransparency = 0.45
		EmptyHeart.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		EmptyHeart.TextStrokeTransparency = 0.35
		EmptyHeart.ZIndex = 5
		EmptyHeart.Parent = Slot

		local FillClip = Instance.new("Frame")
		FillClip.Size = UDim2.fromScale(1, 1)
		FillClip.BackgroundTransparency = 1
		FillClip.ClipsDescendants = true
		FillClip.ZIndex = 6
		FillClip.Parent = Slot

		local FillHeart = Instance.new("TextLabel")
		FillHeart.Size = UDim2.fromOffset(HEART_SIZE, HEART_SIZE)
		FillHeart.BackgroundTransparency = 1
		FillHeart.Font = Enum.Font.SourceSansSemibold
		FillHeart.Text = "♥"
		FillHeart.TextSize = 13
		FillHeart.TextColor3 = Color3.fromRGB(255, 255, 255)
		FillHeart.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		FillHeart.TextStrokeTransparency = 0.4
		FillHeart.ZIndex = 6
		FillHeart.Parent = FillClip

		Hearts[i] = {
			Slot = Slot,
			Clip = FillClip,
			Fill = FillHeart,
		}
	end

	-- Snap Line
	local SnapLineOuter = Instance.new("Frame")
	SnapLineOuter.AnchorPoint = Vector2.new(0.5, 0.5)
	SnapLineOuter.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	SnapLineOuter.BorderSizePixel = 0
	SnapLineOuter.ZIndex = 1
	SnapLineOuter.Parent = Root

	local SnapLineInner = Instance.new("Frame")
	SnapLineInner.AnchorPoint = Vector2.new(0.5, 0.5)
	SnapLineInner.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	SnapLineInner.BorderSizePixel = 0
	SnapLineInner.ZIndex = 2
	SnapLineInner.Parent = Root

	-- Look Direction Line + Endpoint Dot
	local LookLineOuter = Instance.new("Frame")
	LookLineOuter.AnchorPoint = Vector2.new(0.5, 0.5)
	LookLineOuter.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	LookLineOuter.BorderSizePixel = 0
	LookLineOuter.ZIndex = 3
	LookLineOuter.Parent = Root

	local LookLineInner = Instance.new("Frame")
	LookLineInner.AnchorPoint = Vector2.new(0.5, 0.5)
	LookLineInner.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	LookLineInner.BorderSizePixel = 0
	LookLineInner.ZIndex = 4
	LookLineInner.Parent = Root

	local LookTip = Instance.new("Frame")
	LookTip.AnchorPoint = Vector2.new(0.5, 0.5)
	LookTip.Size = UDim2.fromOffset(5, 5)
	LookTip.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	LookTip.BorderSizePixel = 0
	LookTip.ZIndex = 5
	LookTip.Parent = Root

	local LookTipCorner = Instance.new("UICorner")
	LookTipCorner.CornerRadius = UDim.new(1, 0)
	LookTipCorner.Parent = LookTip

	local LookTipStroke = Instance.new("UIStroke")
	LookTipStroke.Color = Color3.fromRGB(0, 0, 0)
	LookTipStroke.Thickness = 1
	LookTipStroke.Parent = LookTip

	local entry = {
		Player = player,
		Root = Root,
		BoneParts = {},
		BoxOuter = BoxOuter,
		BoxInnerStroke = BoxInnerStroke,
		SkeletonPool = SkeletonPool,
		HeadRingOuter = HeadRingOuter,
		HeadInnerStroke = HeadInnerStroke,
		NameLabel = NameLabel,
		DistLabel = DistLabel,
		HealthBarBg = HealthBarBg,
		HealthBarFill = HealthBarFill,
		McHolder = McHolder,
		Hearts = Hearts,
		SnapLineOuter = SnapLineOuter,
		SnapLineInner = SnapLineInner,
		LookLineOuter = LookLineOuter,
		LookLineInner = LookLineInner,
		LookTip = LookTip,
	}

	EspEntries[player] = entry
	return entry
end

local function removeEspEntry(player)
	local entry = EspEntries[player]
	if entry then
		entry.Root:Destroy()
		EspEntries[player] = nil
	end
end

for _, p in ipairs(Players:GetPlayers()) do
	if p ~= LocalPlayer then
		createEspEntry(p)
	end
end

Players.PlayerAdded:Connect(function(p)
	if p ~= LocalPlayer then
		createEspEntry(p)
	end
end)

Players.PlayerRemoving:Connect(removeEspEntry)

--// Render Loop
local fpsFrames = 0
local fpsElapsed = 0

RunService.RenderStepped:Connect(function(dt)
	fpsFrames += 1
	fpsElapsed += dt
	if fpsElapsed >= 0.25 then
		local currentFps = math.floor((fpsFrames / fpsElapsed) + 0.5)
		FpsBadge.Text = "FPS: " .. tostring(currentFps)
		fpsFrames = 0
		fpsElapsed = 0
	end

	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end

	if not Config.Enabled then
		for _, entry in pairs(EspEntries) do
			entry.Root.Visible = false
		end
		return
	end

	local vpSize = camera.ViewportSize
	local snapOrigin
	if Config.SnapOrigin == "Top" then
		snapOrigin = Vector2.new(vpSize.X * 0.5, 4)
	elseif Config.SnapOrigin == "Center" then
		snapOrigin = Vector2.new(vpSize.X * 0.5, vpSize.Y * 0.5)
	else
		snapOrigin = Vector2.new(vpSize.X * 0.5, vpSize.Y - 4)
	end

	local camPos = camera.CFrame.Position

	for player, entry in pairs(EspEntries) do
		local character = player.Character
		if not character then
			entry.CachedCharacter = nil
			entry.Root.Visible = false
			continue
		end

		if entry.CachedCharacter ~= character or not entry.HRP or not entry.HRP.Parent or not entry.Humanoid or #entry.BoneParts == 0 then
			cacheCharacterParts(entry, character)
		end

		local humanoid = entry.Humanoid
		local hrp = entry.HRP
		local head = entry.Head

		local teamBlocked = Config.TeamCheck and player.Team ~= nil and player.Team == LocalPlayer.Team

		if not humanoid or not hrp or humanoid.Health <= 0 or teamBlocked then
			entry.Root.Visible = false
			continue
		end

		local dist = (camPos - hrp.Position).Magnitude
		if dist > Config.MaxDistance then
			entry.Root.Visible = false
			continue
		end

		entry.Root.Visible = true

		local x, y, w, h = computeScreenBox(camera, hrp, vpSize)
		local hasBoxBounds = x ~= nil

		-- 1. Box
		if Config.Box and hasBoxBounds then
			entry.BoxOuter.Position = UDim2.fromOffset(x, y)
			entry.BoxOuter.Size = UDim2.fromOffset(w, h)
			if entry.LastBoxColor ~= Config.Colors.Box then
				entry.LastBoxColor = Config.Colors.Box
				entry.BoxInnerStroke.Color = Config.Colors.Box
			end
			entry.BoxOuter.Visible = true
		else
			entry.BoxOuter.Visible = false
		end

		-- 2. Skeleton (R15 / R6 cached bone refs)
		if Config.Skeleton and hasBoxBounds then
			local skelColor = Config.Colors.Skeleton
			local used = 0
			for _, pair in ipairs(entry.BoneParts) do
				local partA, partB = pair[1], pair[2]
				if partA.Parent and partB.Parent then
					local p1, p2 = clipSegmentAndProject(camera, partA.Position, partB.Position)
					if p1 and p2 then
						used += 1
						local bone = entry.SkeletonPool[used]
						if bone then
							updateLineFrame(bone.Outer, p1, p2, 2.4)
							updateLineFrame(bone.Inner, p1, p2, 1.2, skelColor)
						end
					end
				end
			end
			for i = used + 1, #entry.SkeletonPool do
				entry.SkeletonPool[i].Outer.Visible = false
				entry.SkeletonPool[i].Inner.Visible = false
			end
		else
			for i = 1, #entry.SkeletonPool do
				entry.SkeletonPool[i].Outer.Visible = false
				entry.SkeletonPool[i].Inner.Visible = false
			end
		end

		-- 3. Head ESP (2D Head Circle)
		if Config.HeadEsp and hasBoxBounds and head then
			local headCenterVp = camera:WorldToViewportPoint(head.Position)
			if headCenterVp.Z > 0 then
				local headTopVp = camera:WorldToViewportPoint(head.Position + camera.CFrame.UpVector * (head.Size.Y * 0.55))
				local radiusPx = math.clamp(math.abs(headCenterVp.Y - headTopVp.Y), 4, 42)
				local diam = radiusPx * 2
				entry.HeadRingOuter.Position = UDim2.fromOffset(headCenterVp.X, headCenterVp.Y)
				entry.HeadRingOuter.Size = UDim2.fromOffset(diam, diam)
				if entry.LastHeadColor ~= Config.Colors.HeadEsp then
					entry.LastHeadColor = Config.Colors.HeadEsp
					entry.HeadInnerStroke.Color = Config.Colors.HeadEsp
				end
				entry.HeadRingOuter.Visible = true
			else
				entry.HeadRingOuter.Visible = false
			end
		else
			entry.HeadRingOuter.Visible = false
		end

		local centerX = hasBoxBounds and (x + w * 0.5) or 0
		local topY = hasBoxBounds and y or 0
		local bottomY = hasBoxBounds and (y + h) or 0

		-- 4. Name
		if Config.Name and hasBoxBounds then
			local targetName = player.DisplayName ~= "" and player.DisplayName or player.Name
			if entry.LastNameText ~= targetName then
				entry.LastNameText = targetName
				entry.NameLabel.Text = targetName
			end
			if entry.LastNameColor ~= Config.Colors.Name then
				entry.LastNameColor = Config.Colors.Name
				entry.NameLabel.TextColor3 = Config.Colors.Name
			end
			entry.NameLabel.Position = UDim2.fromOffset(centerX, topY - 3)
			entry.NameLabel.Visible = true
		else
			entry.NameLabel.Visible = false
		end

		-- 5. Health (Side Bar OR Minecraft Bottom Hearts)
		local hpRatio = math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1)
		local showingMcHealth = Config.Health and Config.HealthStyle == "Minecraft" and hasBoxBounds
		local showingSideBar = Config.Health and Config.HealthStyle == "Bar" and hasBoxBounds
		local hpColor = Config.Colors.Health

		if showingSideBar then
			entry.HealthBarBg.Position = UDim2.fromOffset(x - 6, y)
			entry.HealthBarBg.Size = UDim2.fromOffset(3, h)
			entry.HealthBarFill.Size = UDim2.fromScale(1, hpRatio)
			entry.HealthBarFill.BackgroundColor3 = hpColor
			entry.HealthBarBg.Visible = true
		else
			entry.HealthBarBg.Visible = false
		end

		local mcHolderH = 10
		if showingMcHealth then
			local HEART_COUNT = 10
			local HEART_SIZE = 10
			local HEART_GAP = 1
			local apparentWidth = (4.2 * vpSize.Y) / (2 * math.max(dist, 1) * math.tan(math.rad(camera.FieldOfView * 0.5)))
			local cols = math.clamp(math.floor((apparentWidth + HEART_GAP) / (HEART_SIZE + HEART_GAP)), 5, HEART_COUNT)
			local rows = math.ceil(HEART_COUNT / cols)
			local mcHolderW = cols * HEART_SIZE + (cols - 1) * HEART_GAP
			mcHolderH = rows * HEART_SIZE + (rows - 1) * HEART_GAP

			entry.McHolder.Size = UDim2.fromOffset(mcHolderW, mcHolderH)
			entry.McHolder.Position = UDim2.fromOffset(centerX, bottomY + 4)

			local totalHalfHearts = math.ceil(hpRatio * 20)
			if humanoid.Health > 0 and totalHalfHearts < 1 then
				totalHalfHearts = 1
			end

			for i = 1, HEART_COUNT do
				local idx = i - 1
				local rowIdx = math.floor(idx / cols)
				local colIdx = idx % cols
				local heart = entry.Hearts[i]
				heart.Slot.Position = UDim2.fromOffset(colIdx * (HEART_SIZE + HEART_GAP), rowIdx * (HEART_SIZE + HEART_GAP))
				heart.Fill.TextColor3 = hpColor
				local heartHalfValue = totalHalfHearts - (i - 1) * 2
				if heartHalfValue >= 2 then
					heart.Clip.Size = UDim2.fromScale(1, 1)
					heart.Clip.Visible = true
				elseif heartHalfValue == 1 then
					heart.Clip.Size = UDim2.fromScale(0.5, 1)
					heart.Clip.Visible = true
				else
					heart.Clip.Visible = false
				end
			end

			entry.McHolder.Visible = true
		else
			entry.McHolder.Visible = false
		end

		-- 6. Distance
		if Config.Distance and hasBoxBounds then
			local distInt = math.floor(dist + 0.5)
			if entry.LastDistInt ~= distInt then
				entry.LastDistInt = distInt
				entry.DistLabel.Text = string.format("[%dm]", distInt)
			end
			if entry.LastDistColor ~= Config.Colors.Distance then
				entry.LastDistColor = Config.Colors.Distance
				entry.DistLabel.TextColor3 = Config.Colors.Distance
			end
			local distOffsetY = showingMcHealth and (mcHolderH + 7) or 3
			entry.DistLabel.Position = UDim2.fromOffset(centerX, bottomY + distOffsetY)
			entry.DistLabel.Visible = true
		else
			entry.DistLabel.Visible = false
		end

		-- 7. Snap Line
		if Config.SnapLine then
			local feetPos = hrp.Position - Vector3.new(0, 2.5, 0)
			local vp = camera:WorldToViewportPoint(feetPos)
			if vp.Z > 0 then
				local targetPt = Vector2.new(vp.X, vp.Y)
				updateLineFrame(entry.SnapLineOuter, snapOrigin, targetPt, 2.5)
				updateLineFrame(entry.SnapLineInner, snapOrigin, targetPt, 1.1, Config.Colors.SnapLine)
			else
				entry.SnapLineOuter.Visible = false
				entry.SnapLineInner.Visible = false
			end
		else
			entry.SnapLineOuter.Visible = false
			entry.SnapLineInner.Visible = false
		end

		-- 8. Look Direction
		if Config.Look and head then
			local startWorld = head.Position
			local endWorld = startWorld + head.CFrame.LookVector * Config.LookLength
			local p1, p2 = clipSegmentAndProject(camera, startWorld, endWorld)
			if p1 and p2 then
				updateLineFrame(entry.LookLineOuter, p1, p2, 2.6)
				updateLineFrame(entry.LookLineInner, p1, p2, 1.2, Config.Colors.Look)
				entry.LookTip.Position = UDim2.fromOffset(p2.X, p2.Y)
				entry.LookTip.BackgroundColor3 = Config.Colors.Look
				entry.LookTip.Visible = true
			else
				entry.LookLineOuter.Visible = false
				entry.LookLineInner.Visible = false
				entry.LookTip.Visible = false
			end
		else
			entry.LookLineOuter.Visible = false
			entry.LookLineInner.Visible = false
			entry.LookTip.Visible = false
		end
	end
end)

--// Movement Bar RenderStepped Loop (Spin, Fly, Speed, Jump)
RunService.RenderStepped:Connect(function(dt)
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not char or not hum or not hrp then return end

	if MoveState.SpeedEnabled then hum.WalkSpeed = MoveState.WalkSpeed end
	if MoveState.JumpEnabled then
		hum.UseJumpPower = true
		hum.JumpPower = MoveState.JumpPower
	end
	if MoveState.Spin then
		hum.AutoRotate = false
		hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(MoveState.SpinSpeed) * dt * 30, 0)
	end
	if MoveState.Fly then
		if not flyVelocity or not flyVelocity.Parent then setupFly() end
		local camera = Workspace.CurrentCamera
		if camera and flyVelocity and flyAlign then
			local moveVec = Vector3.zero
			local camCF = camera.CFrame
			if not UserInputService:GetFocusedTextBox() then
				if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveVec += camCF.LookVector end
				if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveVec -= camCF.LookVector end
				if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveVec += camCF.RightVector end
				if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveVec -= camCF.RightVector end
				if UserInputService:IsKeyDown(Enum.KeyCode.Space) then moveVec += Vector3.new(0, 1, 0) end
				if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
					moveVec -= Vector3.new(0, 1, 0)
				end
			end
			flyVelocity.VectorVelocity = moveVec.Magnitude > 0 and (moveVec.Unit * MoveState.FlySpeed) or Vector3.zero
			if not MoveState.Spin then
				local lookFlat = Vector3.new(camCF.LookVector.X, 0, camCF.LookVector.Z)
				if lookFlat.Magnitude > 0.01 then
					flyAlign.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + lookFlat)
				end
			else
				flyAlign.CFrame = hrp.CFrame
			end
		end
	end
end)
end -- end ESP & Movement Render Loop block
