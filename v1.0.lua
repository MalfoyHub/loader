local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local VirtualUser = game:GetService("VirtualUser")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Configurações do Auto Farm e Toggles
local autoFarmEnabled = false
local antiFlingEnabled = false
local antiAfkEnabled = false

local farmSpeed = 20
local minSpeed = 20
local maxSpeed = 30
local arrivalWait = 0.2
local maxCoinDistance = 800
local bagLimit = 40

local bagCoins = 0
local bagFull = false
local resetDoneForFullBag = false
local lastContainerRef = nil
local containerWasEmpty = false

local activeTween = nil
local cachedContainer = nil
local recentCoins = {}
local recentPositions = {}
local countedCoins = {}

-- Anti-AFK controlado pelo toggle
player.Idled:Connect(function()
	if not antiAfkEnabled then return end
	VirtualUser:CaptureController()
	VirtualUser:ClickButton2(Vector2.new())
end)

if playerGui:FindFirstChild("MM2AutoFarmUI") then
	playerGui.MM2AutoFarmUI:Destroy()
end

-- Criação da ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "MM2AutoFarmUI"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- =========================================================
-- TELA DE CARREGAMENTO FUTURISTA (6s - PRETO E BRANCO, SEM FUNDO EM VOLTA)
-- =========================================================
local loadingDuration = 6

local loadingBackdrop = Instance.new("Frame")
loadingBackdrop.Name = "FuturisticLoading"
loadingBackdrop.Size = UDim2.new(1, 0, 1, 0)
loadingBackdrop.Position = UDim2.new(0, 0, 0, 0)
loadingBackdrop.BackgroundTransparency = 1
loadingBackdrop.BorderSizePixel = 0
loadingBackdrop.ZIndex = 50
loadingBackdrop.Parent = screenGui

local loadCard = Instance.new("Frame")
loadCard.Name = "LoadingCard"
loadCard.Size = UDim2.new(0, 320, 0, 176)
loadCard.AnchorPoint = Vector2.new(0.5, 0.5)
loadCard.Position = UDim2.new(0.5, 0, 0.5, 0)
loadCard.BackgroundColor3 = Color3.fromRGB(18, 18, 21)
loadCard.BorderSizePixel = 0
loadCard.ClipsDescendants = true
loadCard.ZIndex = 51
loadCard.Parent = loadingBackdrop

local loadCorner = Instance.new("UICorner")
loadCorner.CornerRadius = UDim.new(0, 12)
loadCorner.Parent = loadCard

local loadStroke = Instance.new("UIStroke")
loadStroke.Color = Color3.fromRGB(235, 235, 242)
loadStroke.Thickness = 1
loadStroke.Transparency = 0.25
loadStroke.Parent = loadCard

local loadGradient = Instance.new("UIGradient")
loadGradient.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(36, 36, 42)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(19, 19, 22)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(12, 12, 14))
})
loadGradient.Rotation = 135
loadGradient.Parent = loadCard

-- Detalhes geométricos futuristas no fundo do card
local hudTopBar = Instance.new("Frame")
hudTopBar.Name = "HudTopBar"
hudTopBar.Size = UDim2.new(1, -32, 0, 1)
hudTopBar.Position = UDim2.new(0, 16, 0, 18)
hudTopBar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
hudTopBar.BackgroundTransparency = 0.78
hudTopBar.BorderSizePixel = 0
hudTopBar.ZIndex = 52
hudTopBar.Parent = loadCard

local hudTagLabel = Instance.new("TextLabel")
hudTagLabel.Name = "HudTag"
hudTagLabel.Size = UDim2.new(0, 110, 0, 14)
hudTagLabel.Position = UDim2.new(0, 16, 0, 6)
hudTagLabel.BackgroundTransparency = 1
hudTagLabel.Text = "SYS // INIT"
hudTagLabel.TextColor3 = Color3.fromRGB(165, 165, 175)
hudTagLabel.TextSize = 10
hudTagLabel.Font = Enum.Font.Code
hudTagLabel.TextXAlignment = Enum.TextXAlignment.Left
hudTagLabel.ZIndex = 53
hudTagLabel.Parent = loadCard

local hudStatusPercent = Instance.new("TextLabel")
hudStatusPercent.Name = "HudPercent"
hudStatusPercent.Size = UDim2.new(0, 60, 0, 14)
hudStatusPercent.Position = UDim2.new(1, -76, 0, 6)
hudStatusPercent.BackgroundTransparency = 1
hudStatusPercent.Text = "0%"
hudStatusPercent.TextColor3 = Color3.fromRGB(245, 245, 250)
hudStatusPercent.TextSize = 10
hudStatusPercent.Font = Enum.Font.Code
hudStatusPercent.TextXAlignment = Enum.TextXAlignment.Right
hudStatusPercent.ZIndex = 53
hudStatusPercent.Parent = loadCard

local scanLine1 = Instance.new("Frame")
scanLine1.Name = "ScanLine1"
scanLine1.Size = UDim2.new(0, 120, 0, 1)
scanLine1.Position = UDim2.new(0.08, 0, 0.68, 0)
scanLine1.Rotation = -14
scanLine1.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
scanLine1.BackgroundTransparency = 0.9
scanLine1.BorderSizePixel = 0
scanLine1.ZIndex = 52
scanLine1.Parent = loadCard

local scanLine2 = Instance.new("Frame")
scanLine2.Name = "ScanLine2"
scanLine2.Size = UDim2.new(0, 84, 0, 1)
scanLine2.Position = UDim2.new(0.62, 0, 0.78, 0)
scanLine2.Rotation = -14
scanLine2.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
scanLine2.BackgroundTransparency = 0.92
scanLine2.BorderSizePixel = 0
scanLine2.ZIndex = 52
scanLine2.Parent = loadCard

local loadTitle = Instance.new("TextLabel")
loadTitle.Name = "LoadTitle"
loadTitle.Size = UDim2.new(1, -32, 0, 26)
loadTitle.Position = UDim2.new(0, 16, 0, 34)
loadTitle.BackgroundTransparency = 1
loadTitle.Text = "MALFOY HUB // V1.0"
loadTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
loadTitle.TextSize = 17
loadTitle.Font = Enum.Font.GothamBlack
loadTitle.TextXAlignment = Enum.TextXAlignment.Left
loadTitle.ZIndex = 53
loadTitle.Parent = loadCard

local loadCredit = Instance.new("TextLabel")
loadCredit.Name = "LoadCredit"
loadCredit.Size = UDim2.new(1, -32, 0, 18)
loadCredit.Position = UDim2.new(0, 16, 0, 60)
loadCredit.BackgroundTransparency = 1
loadCredit.Text = "developed by ferreirx_2"
loadCredit.TextColor3 = Color3.fromRGB(185, 185, 194)
loadCredit.TextSize = 12
loadCredit.Font = Enum.Font.GothamMedium
loadCredit.TextXAlignment = Enum.TextXAlignment.Left
loadCredit.ZIndex = 53
loadCredit.Parent = loadCard

local loadSubstatus = Instance.new("TextLabel")
loadSubstatus.Name = "LoadSubstatus"
loadSubstatus.Size = UDim2.new(1, -32, 0, 16)
loadSubstatus.Position = UDim2.new(0, 16, 0, 96)
loadSubstatus.BackgroundTransparency = 1
loadSubstatus.Text = "Carregando modulos..."
loadSubstatus.TextColor3 = Color3.fromRGB(160, 160, 170)
loadSubstatus.TextSize = 11
loadSubstatus.Font = Enum.Font.Code
loadSubstatus.TextXAlignment = Enum.TextXAlignment.Left
loadSubstatus.ZIndex = 53
loadSubstatus.Parent = loadCard

-- Barra de progresso futurista
local progressBg = Instance.new("Frame")
progressBg.Name = "ProgressTrack"
progressBg.Size = UDim2.new(1, -32, 0, 8)
progressBg.Position = UDim2.new(0, 16, 0, 118)
progressBg.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
progressBg.BorderSizePixel = 0
progressBg.ZIndex = 53
progressBg.Parent = loadCard

local progressBgCorner = Instance.new("UICorner")
progressBgCorner.CornerRadius = UDim.new(1, 0)
progressBgCorner.Parent = progressBg

local progressBgStroke = Instance.new("UIStroke")
progressBgStroke.Color = Color3.fromRGB(190, 190, 198)
progressBgStroke.Thickness = 1
progressBgStroke.Transparency = 0.65
progressBgStroke.Parent = progressBg

local progressFill = Instance.new("Frame")
progressFill.Name = "ProgressFill"
progressFill.Size = UDim2.new(0, 0, 1, 0)
progressFill.BackgroundColor3 = Color3.fromRGB(245, 245, 250)
progressFill.BorderSizePixel = 0
progressFill.ZIndex = 54
progressFill.Parent = progressBg

local progressFillCorner = Instance.new("UICorner")
progressFillCorner.CornerRadius = UDim.new(1, 0)
progressFillCorner.Parent = progressFill

-- Marcadores de canto estilo HUD
local bottomLeftBracket = Instance.new("Frame")
bottomLeftBracket.Size = UDim2.new(0, 16, 0, 2)
bottomLeftBracket.Position = UDim2.new(0, 16, 1, -18)
bottomLeftBracket.BackgroundColor3 = Color3.fromRGB(245, 245, 250)
bottomLeftBracket.BackgroundTransparency = 0.5
bottomLeftBracket.BorderSizePixel = 0
bottomLeftBracket.ZIndex = 53
bottomLeftBracket.Parent = loadCard

local bottomRightLabel = Instance.new("TextLabel")
bottomRightLabel.Size = UDim2.new(0, 110, 0, 14)
bottomRightLabel.Position = UDim2.new(1, -126, 1, -24)
bottomRightLabel.BackgroundTransparency = 1
bottomRightLabel.Text = "6.0s SYNC"
bottomRightLabel.TextColor3 = Color3.fromRGB(145, 145, 155)
bottomRightLabel.TextSize = 10
bottomRightLabel.Font = Enum.Font.Code
bottomRightLabel.TextXAlignment = Enum.TextXAlignment.Right
bottomRightLabel.ZIndex = 53
bottomRightLabel.Parent = loadCard

-- =========================================================
-- ÍCONE FLUTUANTE + UI PRINCIPAL (INICIAM OCULTOS ATÉ O FIM DO LOAD)
-- =========================================================
local iconSize = 54
local floatingIcon = Instance.new("Frame")
floatingIcon.Name = "FloatingIcon"
floatingIcon.Size = UDim2.new(0, iconSize, 0, iconSize)
floatingIcon.Position = UDim2.new(0.12, 0, 0.35, 0)
floatingIcon.BackgroundColor3 = Color3.fromRGB(22, 22, 25)
floatingIcon.BorderSizePixel = 0
floatingIcon.Visible = false
floatingIcon.ZIndex = 10
floatingIcon.Parent = screenGui

local iconCorner = Instance.new("UICorner")
iconCorner.CornerRadius = UDim.new(0, 14)
iconCorner.Parent = floatingIcon

local iconStroke = Instance.new("UIStroke")
iconStroke.Color = Color3.fromRGB(235, 235, 240)
iconStroke.Thickness = 1.2
iconStroke.Transparency = 0.2
iconStroke.Parent = floatingIcon

local iconGradient = Instance.new("UIGradient")
iconGradient.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(42, 42, 47)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(24, 24, 27)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(15, 15, 17))
})
iconGradient.Rotation = 135
iconGradient.Parent = floatingIcon

local iconInnerBorder = Instance.new("Frame")
iconInnerBorder.Name = "InnerDetail"
iconInnerBorder.Size = UDim2.new(1, -10, 1, -10)
iconInnerBorder.Position = UDim2.new(0, 5, 0, 5)
iconInnerBorder.BackgroundColor3 = Color3.fromRGB(28, 28, 32)
iconInnerBorder.BackgroundTransparency = 0.25
iconInnerBorder.BorderSizePixel = 0
iconInnerBorder.ZIndex = 11
iconInnerBorder.Parent = floatingIcon

local iconInnerCorner = Instance.new("UICorner")
iconInnerCorner.CornerRadius = UDim.new(0, 10)
iconInnerCorner.Parent = iconInnerBorder

local iconInnerStroke = Instance.new("UIStroke")
iconInnerStroke.Color = Color3.fromRGB(210, 210, 218)
iconInnerStroke.Thickness = 1
iconInnerStroke.Transparency = 0.55
iconInnerStroke.Parent = iconInnerBorder

local iconAccentDot = Instance.new("Frame")
iconAccentDot.Name = "AccentDot"
iconAccentDot.Size = UDim2.new(0, 6, 0, 6)
iconAccentDot.Position = UDim2.new(1, -11, 0, 5)
iconAccentDot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
iconAccentDot.BorderSizePixel = 0
iconAccentDot.ZIndex = 12
iconAccentDot.Parent = floatingIcon

local dotCorner = Instance.new("UICorner")
dotCorner.CornerRadius = UDim.new(1, 0)
dotCorner.Parent = iconAccentDot

local iconLetterM = Instance.new("TextLabel")
iconLetterM.Name = "LetterM"
iconLetterM.Size = UDim2.new(1, 0, 1, 0)
iconLetterM.BackgroundTransparency = 1
iconLetterM.Text = "M"
iconLetterM.TextColor3 = Color3.fromRGB(255, 255, 255)
iconLetterM.TextSize = 24
iconLetterM.Font = Enum.Font.GothamBlack
iconLetterM.ZIndex = 13
iconLetterM.Parent = floatingIcon

-- Dimensões da UI Principal
local defaultWidth = 270
local defaultHeight = 266
local minWidth = 230
local maxWidth = 440
local minHeight = 248
local maxHeight = 360
local collapsedHeight = 44

local currentWidth = defaultWidth
local currentHeight = defaultHeight
local uiOpen = true
local minimized = false

-- Frame Principal (Fundo escuro texturizado com gradiente e detalhes brancos/cinzas)
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, currentWidth, 0, currentHeight)
mainFrame.Position = UDim2.new(0.5, -currentWidth / 2, 0.5, -currentHeight / 2)
mainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 23)
mainFrame.BorderSizePixel = 0
mainFrame.ClipsDescendants = true
mainFrame.Visible = false
mainFrame.Parent = screenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 12)
mainCorner.Parent = mainFrame

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(225, 225, 232)
mainStroke.Thickness = 1
mainStroke.Transparency = 0.25
mainStroke.Parent = mainFrame

local mainGradient = Instance.new("UIGradient")
mainGradient.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(34, 34, 39)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(21, 21, 24)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(14, 14, 16))
})
mainGradient.Rotation = 145
mainGradient.Parent = mainFrame

local bgPatternHolder = Instance.new("Frame")
bgPatternHolder.Name = "BgDetails"
bgPatternHolder.Size = UDim2.new(1, 0, 1, 0)
bgPatternHolder.BackgroundTransparency = 1
bgPatternHolder.ZIndex = 0
bgPatternHolder.Parent = mainFrame

local topGlowLine = Instance.new("Frame")
topGlowLine.Name = "TopAccentLine"
topGlowLine.Size = UDim2.new(1, -24, 0, 1)
topGlowLine.Position = UDim2.new(0, 12, 0, collapsedHeight)
topGlowLine.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
topGlowLine.BackgroundTransparency = 0.84
topGlowLine.BorderSizePixel = 0
topGlowLine.ZIndex = 2
topGlowLine.Parent = mainFrame

local diagAccent1 = Instance.new("Frame")
diagAccent1.Name = "DetailStripe1"
diagAccent1.Size = UDim2.new(0, 90, 0, 1)
diagAccent1.Position = UDim2.new(0.15, 0, 0.72, 0)
diagAccent1.Rotation = -18
diagAccent1.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
diagAccent1.BackgroundTransparency = 0.92
diagAccent1.BorderSizePixel = 0
diagAccent1.ZIndex = 1
diagAccent1.Parent = bgPatternHolder

local diagAccent2 = Instance.new("Frame")
diagAccent2.Name = "DetailStripe2"
diagAccent2.Size = UDim2.new(0, 64, 0, 1)
diagAccent2.Position = UDim2.new(0.58, 0, 0.84, 0)
diagAccent2.Rotation = -18
diagAccent2.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
diagAccent2.BackgroundTransparency = 0.94
diagAccent2.BorderSizePixel = 0
diagAccent2.ZIndex = 1
diagAccent2.Parent = bgPatternHolder

local cornerAccentMark = Instance.new("Frame")
cornerAccentMark.Name = "CornerMark"
cornerAccentMark.Size = UDim2.new(0, 14, 0, 2)
cornerAccentMark.Position = UDim2.new(0, 12, 1, -10)
cornerAccentMark.BackgroundColor3 = Color3.fromRGB(240, 240, 245)
cornerAccentMark.BackgroundTransparency = 0.72
cornerAccentMark.BorderSizePixel = 0
cornerAccentMark.ZIndex = 1
cornerAccentMark.Parent = bgPatternHolder

-- Barra Superior
local topBar = Instance.new("Frame")
topBar.Name = "TopBar"
topBar.Size = UDim2.new(1, 0, 0, collapsedHeight)
topBar.BackgroundColor3 = Color3.fromRGB(28, 28, 32)
topBar.BorderSizePixel = 0
topBar.ZIndex = 3
topBar.Parent = mainFrame

local topCorner = Instance.new("UICorner")
topCorner.CornerRadius = UDim.new(0, 12)
topCorner.Parent = topBar

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -48, 0, 20)
titleLabel.Position = UDim2.new(0, 12, 0, 4)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "Malfoy Hub version 1.0"
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.TextSize = 14
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.ZIndex = 4
titleLabel.Parent = topBar

local subtitleLabel = Instance.new("TextLabel")
subtitleLabel.Size = UDim2.new(1, -48, 0, 16)
subtitleLabel.Position = UDim2.new(0, 12, 0, 22)
subtitleLabel.BackgroundTransparency = 1
subtitleLabel.Text = "by ferreirx_2"
subtitleLabel.TextColor3 = Color3.fromRGB(175, 175, 184)
subtitleLabel.TextSize = 11
subtitleLabel.Font = Enum.Font.GothamMedium
subtitleLabel.TextXAlignment = Enum.TextXAlignment.Left
subtitleLabel.ZIndex = 4
subtitleLabel.Parent = topBar

local toggleVisBtn = Instance.new("TextButton")
toggleVisBtn.Size = UDim2.new(0, 24, 0, 24)
toggleVisBtn.Position = UDim2.new(1, -30, 0.5, -12)
toggleVisBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 46)
toggleVisBtn.Text = "-"
toggleVisBtn.TextColor3 = Color3.fromRGB(245, 245, 250)
toggleVisBtn.TextSize = 16
toggleVisBtn.Font = Enum.Font.GothamBold
toggleVisBtn.ZIndex = 4
toggleVisBtn.Parent = topBar

local visCorner = Instance.new("UICorner")
visCorner.CornerRadius = UDim.new(0, 6)
visCorner.Parent = toggleVisBtn

local visStroke = Instance.new("UIStroke")
visStroke.Color = Color3.fromRGB(190, 190, 198)
visStroke.Thickness = 1
visStroke.Transparency = 0.65
visStroke.Parent = toggleVisBtn

-- Área de Conteúdo
local contentFrame = Instance.new("Frame")
contentFrame.Name = "Content"
contentFrame.Size = UDim2.new(1, -24, 1, -64)
contentFrame.Position = UDim2.new(0, 12, 0, 50)
contentFrame.BackgroundTransparency = 1
contentFrame.ZIndex = 3
contentFrame.Parent = mainFrame

local function createToggleRow(name, labelText, yOffset)
	local row = Instance.new("Frame")
	row.Name = name .. "Row"
	row.Size = UDim2.new(1, 0, 0, 32)
	row.Position = UDim2.new(0, 0, 0, yOffset)
	row.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
	row.BackgroundTransparency = 0.35
	row.BorderSizePixel = 0
	row.ZIndex = 4
	row.Parent = contentFrame

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = row

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(165, 165, 174)
	stroke.Thickness = 1
	stroke.Transparency = 0.72
	stroke.Parent = row

	local label = Instance.new("TextLabel")
	label.Name = name .. "Label"
	label.Size = UDim2.new(1, -44, 1, 0)
	label.Position = UDim2.new(0, 12, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = labelText
	label.TextColor3 = Color3.fromRGB(240, 240, 246)
	label.TextSize = 13
	label.Font = Enum.Font.GothamBold
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.ZIndex = 5
	label.Parent = row

	local square = Instance.new("Frame")
	square.Name = name .. "Square"
	square.Size = UDim2.new(0, 18, 0, 18)
	square.Position = UDim2.new(1, -28, 0.5, -9)
	square.BackgroundColor3 = Color3.fromRGB(72, 72, 80)
	square.BorderSizePixel = 0
	square.ZIndex = 5
	square.Parent = row

	local sqCorner = Instance.new("UICorner")
	sqCorner.CornerRadius = UDim.new(0, 4)
	sqCorner.Parent = square

	local sqStroke = Instance.new("UIStroke")
	sqStroke.Color = Color3.fromRGB(185, 185, 194)
	sqStroke.Thickness = 1
	sqStroke.Transparency = 0.55
	sqStroke.Parent = square

	local button = Instance.new("TextButton")
	button.Name = name .. "Button"
	button.Size = UDim2.new(1, 0, 1, 0)
	button.BackgroundTransparency = 1
	button.Text = ""
	button.ZIndex = 6
	button.Parent = row

	return button, square, sqStroke
end

local function applySquareState(square, sqStroke, enabled)
	if enabled then
		square.BackgroundColor3 = Color3.fromRGB(245, 245, 250)
		sqStroke.Color = Color3.fromRGB(255, 255, 255)
		sqStroke.Transparency = 0.15
	else
		square.BackgroundColor3 = Color3.fromRGB(72, 72, 80)
		sqStroke.Color = Color3.fromRGB(185, 185, 194)
		sqStroke.Transparency = 0.55
	end
end

-- 1. Toggle Auto Farm (em cima)
local toggleButton, autoFarmSquare, autoFarmSqStroke = createToggleRow("AutoFarm", "Auto Farm", 0)

-- 2. Indicador e Slider de Velocidade do farm (logo embaixo do Auto Farm)
local speedLabel = Instance.new("TextLabel")
speedLabel.Size = UDim2.new(1, 0, 0, 18)
speedLabel.Position = UDim2.new(0, 0, 0, 38)
speedLabel.BackgroundTransparency = 1
speedLabel.Text = string.format("Velocidade do farm: %d", farmSpeed)
speedLabel.TextColor3 = Color3.fromRGB(215, 215, 222)
speedLabel.TextSize = 12
speedLabel.Font = Enum.Font.GothamMedium
speedLabel.TextXAlignment = Enum.TextXAlignment.Left
speedLabel.ZIndex = 4
speedLabel.Parent = contentFrame

local sliderTrack = Instance.new("Frame")
sliderTrack.Name = "SpeedSliderTrack"
sliderTrack.Size = UDim2.new(1, 0, 0, 14)
sliderTrack.Position = UDim2.new(0, 0, 0, 60)
sliderTrack.BackgroundColor3 = Color3.fromRGB(32, 32, 36)
sliderTrack.BorderSizePixel = 0
sliderTrack.ZIndex = 4
sliderTrack.Parent = contentFrame

local trackCorner = Instance.new("UICorner")
trackCorner.CornerRadius = UDim.new(1, 0)
trackCorner.Parent = sliderTrack

local trackStroke = Instance.new("UIStroke")
trackStroke.Color = Color3.fromRGB(185, 185, 192)
trackStroke.Thickness = 1
trackStroke.Transparency = 0.65
trackStroke.Parent = sliderTrack

local sliderFill = Instance.new("Frame")
sliderFill.Name = "Fill"
sliderFill.Size = UDim2.new((farmSpeed - minSpeed) / (maxSpeed - minSpeed), 0, 1, 0)
sliderFill.BackgroundColor3 = Color3.fromRGB(240, 240, 245)
sliderFill.BorderSizePixel = 0
sliderFill.ZIndex = 5
sliderFill.Parent = sliderTrack

local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(1, 0)
fillCorner.Parent = sliderFill

local sliderKnob = Instance.new("Frame")
sliderKnob.Name = "Knob"
sliderKnob.Size = UDim2.new(0, 18, 0, 18)
sliderKnob.AnchorPoint = Vector2.new(0.5, 0.5)
sliderKnob.Position = UDim2.new((farmSpeed - minSpeed) / (maxSpeed - minSpeed), 0, 0.5, 0)
sliderKnob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
sliderKnob.BorderSizePixel = 0
sliderKnob.ZIndex = 6
sliderKnob.Parent = sliderTrack

local knobCorner = Instance.new("UICorner")
knobCorner.CornerRadius = UDim.new(1, 0)
knobCorner.Parent = sliderKnob

local knobStroke = Instance.new("UIStroke")
knobStroke.Color = Color3.fromRGB(25, 25, 28)
knobStroke.Thickness = 1
knobStroke.Transparency = 0.45
knobStroke.Parent = sliderKnob

-- 3. Toggles Anti AFK e Anti Fling (embaixo do slider)
local antiAfkButton, antiAfkSquare, antiAfkSqStroke = createToggleRow("AntiAfk", "Anti AFK", 84)
local antiFlingButton, antiFlingSquare, antiFlingSqStroke = createToggleRow("AntiFling", "Anti Fling", 122)

-- Área invisível na pontinha inferior direita para redimensionar a UI sem quadrado visível
local resizeHandle = Instance.new("TextButton")
resizeHandle.Name = "ResizeHandle"
resizeHandle.Size = UDim2.new(0, 18, 0, 18)
resizeHandle.Position = UDim2.new(1, -18, 1, -18)
resizeHandle.BackgroundTransparency = 1
resizeHandle.BorderSizePixel = 0
resizeHandle.Text = ""
resizeHandle.ZIndex = 7
resizeHandle.Parent = mainFrame

local function getBagIcons()
	local fullIcon, emptyIcon
	pcall(function()
		local coinUi = playerGui:FindFirstChild("MainGUI")
			and playerGui.MainGUI:FindFirstChild("Game")
			and playerGui.MainGUI.Game:FindFirstChild("CoinBags")
			and playerGui.MainGUI.Game.CoinBags:FindFirstChild("Container")
			and playerGui.MainGUI.Game.CoinBags.Container:FindFirstChild("Coin")
		if coinUi then
			fullIcon = coinUi:FindFirstChild("FullBagIcon")
			emptyIcon = coinUi:FindFirstChild("EmptyBagIcon")
		end
	end)
	return fullIcon, emptyIcon
end

local function isIconVisuallyActive(iconObj)
	if not iconObj then return false end
	local active = false
	pcall(function()
		if iconObj:IsA("GuiObject") then
			if not iconObj.Visible then
				active = false
				return
			end
			if iconObj:IsA("ImageLabel") or iconObj:IsA("ImageButton") then
				active = iconObj.ImageTransparency < 0.5
			else
				active = true
			end
		end
	end)
	return active
end

local function isBagFullByUI()
	local fullIcon = getBagIcons()
	return isIconVisuallyActive(fullIcon)
end

local function isBagEmptyByUI()
	local _, emptyIcon = getBagIcons()
	return isIconVisuallyActive(emptyIcon)
end

local function hasGunOrKnife()
	local found = false
	pcall(function()
		local function checkContainer(container)
			if not container then return end
			for _, item in ipairs(container:GetChildren()) do
				if item:IsA("Tool") then
					local lowerName = string.lower(item.Name)
					if string.find(lowerName, "gun", 1, true) or string.find(lowerName, "knife", 1, true) then
						found = true
						return
					end
				end
			end
		end

		checkContainer(player:FindFirstChild("Backpack"))
		if not found then
			checkContainer(player.Character)
		end
	end)
	return found
end

local function resetCharacterNow()
	if resetDoneForFullBag then return end
	resetDoneForFullBag = true

	pcall(function()
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then
			humanoid.Health = 0
		end
	end)
end

local function getCharacterParts()
	local character = player.Character
	if not character then return nil, nil end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return nil, nil
	end
	return root, humanoid
end

local function updateSpeedText()
	speedLabel.Text = string.format("Velocidade do farm: %d", farmSpeed)
end

local function setSpeedFromAlpha(alpha)
	alpha = math.clamp(alpha, 0, 1)
	local rawSpeed = minSpeed + (maxSpeed - minSpeed) * alpha
	farmSpeed = math.floor(rawSpeed + 0.5)
	local clampedAlpha = (farmSpeed - minSpeed) / (maxSpeed - minSpeed)

	sliderFill.Size = UDim2.new(clampedAlpha, 0, 1, 0)
	sliderKnob.Position = UDim2.new(clampedAlpha, 0, 0.5, 0)
	updateSpeedText()
end

local draggingSlider = false

local function updateSliderFromX(inputX)
	local absPos = sliderTrack.AbsolutePosition.X
	local absSize = sliderTrack.AbsoluteSize.X
	if absSize <= 0 then return end
	local alpha = (inputX - absPos) / absSize
	setSpeedFromAlpha(alpha)
end

sliderTrack.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType.Touch then
		draggingSlider = true
		updateSliderFromX(input.Position.X)
	end
end)

sliderKnob.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType.Touch then
		draggingSlider = true
		updateSliderFromX(input.Position.X)
	end
end)

local function cancelActiveMovement()
	if activeTween then
		activeTween:Cancel()
		activeTween = nil
	end
end

local function resetRoundBagState()
	bagCoins = 0
	bagFull = false
	resetDoneForFullBag = false
	table.clear(recentCoins)
	table.clear(recentPositions)
	table.clear(countedCoins)
end

local function syncBagStatus()
	if isBagFullByUI() then
		bagFull = true
		cancelActiveMovement()
		return true
	end

	if bagFull and isBagEmptyByUI() then
		resetRoundBagState()
		return false
	end

	if bagCoins >= bagLimit then
		bagFull = true
		cancelActiveMovement()
		return true
	end

	return bagFull
end

local function updateToggleVisual()
	applySquareState(autoFarmSquare, autoFarmSqStroke, autoFarmEnabled)
	if not autoFarmEnabled then
		cancelActiveMovement()
	end
end

toggleButton.MouseButton1Click:Connect(function()
	autoFarmEnabled = not autoFarmEnabled
	updateToggleVisual()
end)

antiFlingButton.MouseButton1Click:Connect(function()
	antiFlingEnabled = not antiFlingEnabled
	applySquareState(antiFlingSquare, antiFlingSqStroke, antiFlingEnabled)
end)

antiAfkButton.MouseButton1Click:Connect(function()
	antiAfkEnabled = not antiAfkEnabled
	applySquareState(antiAfkSquare, antiAfkSqStroke, antiAfkEnabled)
end)

-- Proteção Anti Fling quando ativado
RunService.Stepped:Connect(function()
	if not antiFlingEnabled then return end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		if root.AssemblyLinearVelocity.Magnitude > 110 then
			root.AssemblyLinearVelocity = Vector3.zero
		end
		if root.AssemblyAngularVelocity.Magnitude > 50 then
			root.AssemblyAngularVelocity = Vector3.zero
		end
	end
	if character then
		for _, part in ipairs(character:GetDescendants()) do
			if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
				part.CanCollide = false
			end
		end
	end
end)

player.CharacterAdded:Connect(function()
	cachedContainer = nil
	lastContainerRef = nil
	containerWasEmpty = false
	cancelActiveMovement()
	resetRoundBagState()
end)

local function getTargetMainSize()
	local h = minimized and collapsedHeight or currentHeight
	return UDim2.new(0, currentWidth, 0, h)
end

local function setUIOpenState(open)
	uiOpen = open
	if uiOpen then
		mainFrame.Visible = true
		mainFrame.Size = UDim2.new(0, math.max(currentWidth - 36, 120), 0, math.max(currentHeight - 36, 80))
		mainStroke.Transparency = 0.65
		local tween = TweenService:Create(
			mainFrame,
			TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Size = getTargetMainSize() }
		)
		TweenService:Create(mainStroke, TweenInfo.new(0.22, Enum.EasingStyle.Quad), { Transparency = 0.25 }):Play()
		tween:Play()
	else
		local tween = TweenService:Create(
			mainFrame,
			TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Size = UDim2.new(0, currentWidth, 0, 0) }
		)
		TweenService:Create(mainStroke, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { Transparency = 1 }):Play()
		tween:Play()
		tween.Completed:Connect(function()
			if not uiOpen then
				mainFrame.Visible = false
			end
		end)
	end
end

toggleVisBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	contentFrame.Visible = not minimized
	resizeHandle.Visible = not minimized
	toggleVisBtn.Text = minimized and "+" or "-"

	TweenService:Create(
		mainFrame,
		TweenInfo.new(0.18, Enum.EasingStyle.Quad),
		{ Size = getTargetMainSize() }
	):Play()
end)

-- Arrastar janela, redimensionar na pontinha e mover o ícone "M"
local draggingWindow = false
local resizingWindow = false
local draggingIcon = false
local iconMoved = false

local dragStart = Vector2.zero
local startPos = UDim2.zero
local startSize = Vector2.zero
local iconDragStart = Vector2.zero
local iconStartPos = UDim2.zero

topBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType.Touch then
		draggingWindow = true
		dragStart = input.Position
		startPos = mainFrame.Position
	end
end)

resizeHandle.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType.Touch then
		resizingWindow = true
		dragStart = input.Position
		startSize = Vector2.new(currentWidth, currentHeight)
	end
end)

floatingIcon.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType.Touch then
		draggingIcon = true
		iconMoved = false
		iconDragStart = input.Position
		iconStartPos = floatingIcon.Position
		TweenService:Create(floatingIcon, TweenInfo.new(0.12, Enum.EasingStyle.Quad), {
			Size = UDim2.new(0, iconSize - 4, 0, iconSize - 4)
		}):Play()
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType.Touch then
		if draggingSlider then
			updateSliderFromX(input.Position.X)
		elseif resizingWindow then
			local delta = input.Position - dragStart
			currentWidth = math.clamp(startSize.X + delta.X, minWidth, maxWidth)
			currentHeight = math.clamp(startSize.Y + delta.Y, minHeight, maxHeight)
			if not minimized then
				mainFrame.Size = UDim2.new(0, currentWidth, 0, currentHeight)
			end
		elseif draggingWindow then
			local delta = input.Position - dragStart
			mainFrame.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		elseif draggingIcon then
			local delta = input.Position - iconDragStart
			if delta.Magnitude > 5 then
				iconMoved = true
			end
			floatingIcon.Position = UDim2.new(
				iconStartPos.X.Scale,
				iconStartPos.X.Offset + delta.X,
				iconStartPos.Y.Scale,
				iconStartPos.Y.Offset + delta.Y
			)
		end
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType.Touch then
		draggingWindow = false
		resizingWindow = false
		draggingSlider = false

		if draggingIcon then
			draggingIcon = false
			TweenService:Create(floatingIcon, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Size = UDim2.new(0, iconSize, 0, iconSize)
			}):Play()

			if not iconMoved then
				setUIOpenState(not uiOpen)
			end
		end
	end
end)

local function findCoinContainer()
	if cachedContainer and cachedContainer.Parent and #cachedContainer:GetChildren() > 0 then
		return cachedContainer
	end

	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj.Name == "CoinContainer" and #obj:GetChildren() > 0 then
			cachedContainer = obj
			return obj
		end
	end

	cachedContainer = nil
	return nil
end

local function updateRoundCycle(container)
	if not container then
		if lastContainerRef and not lastContainerRef.Parent then
			containerWasEmpty = true
		end
		return
	end

	if container ~= lastContainerRef then
		if lastContainerRef ~= nil or containerWasEmpty then
			resetRoundBagState()
		end
		lastContainerRef = container
		containerWasEmpty = false
	elseif containerWasEmpty and #container:GetChildren() > 0 then
		resetRoundBagState()
		containerWasEmpty = false
	end
end

local function markSpotVisited(coinObj, worldPos)
	local now = os.clock()
	if coinObj then
		recentCoins[coinObj] = now + 4.5
	end
	table.insert(recentPositions, {
		pos = worldPos,
		expires = now + 4.5
	})
end

local function isPositionRecentlyVisited(worldPos)
	local now = os.clock()
	for i = #recentPositions, 1, -1 do
		local entry = recentPositions[i]
		if now >= entry.expires then
			table.remove(recentPositions, i)
		elseif (worldPos - entry.pos).Magnitude <= 3.5 then
			return true
		end
	end
	return false
end

local function isCoinRecentlyVisited(coinObj)
	local expires = recentCoins[coinObj]
	if not expires then return false end
	if os.clock() >= expires then
		recentCoins[coinObj] = nil
		return false
	end
	return true
end

local function getClosestCoin(rootPosition, container)
	local closestCoin = nil
	local closestPart = nil
	local shortestDistance = math.huge

	for _, coin in ipairs(container:GetChildren()) do
		if not isCoinRecentlyVisited(coin) then
			local targetPart = coin:IsA("BasePart") and coin or coin:FindFirstChildWhichIsA("BasePart", true)
			if targetPart and targetPart.Parent and targetPart:IsDescendantOf(workspace) then
				if not isPositionRecentlyVisited(targetPart.Position) then
					local dist = (rootPosition - targetPart.Position).Magnitude
					if dist <= maxCoinDistance and dist < shortestDistance then
						shortestDistance = dist
						closestCoin = coin
						closestPart = targetPart
					end
				end
			end
		end
	end

	return closestCoin, closestPart
end

local function moveToCoin(root, coinObj, coinPart)
	if syncBagStatus() then
		return false
	end

	local coinWorldPos = coinPart.Position
	markSpotVisited(coinObj, coinWorldPos)

	local targetPos = coinWorldPos
	local distance = (root.Position - targetPos).Magnitude
	local duration = math.max(distance / farmSpeed, 0.05)
	local targetCFrame = CFrame.new(targetPos)

	local tween = TweenService:Create(
		root,
		TweenInfo.new(duration, Enum.EasingStyle.Linear),
		{ CFrame = targetCFrame }
	)
	activeTween = tween
	tween:Play()

	while tween.PlaybackState == Enum.PlaybackState.Playing do
		if not autoFarmEnabled or syncBagStatus() then
			tween:Cancel()
			activeTween = nil
			return false
		end

		if not coinObj.Parent or not coinPart.Parent then
			tween:Cancel()
			activeTween = nil
			return true
		end

		RunService.Heartbeat:Wait()
	end

	activeTween = nil

	-- Ao chegar no CFrame da moeda, espera 0.2s e já troca para a próxima
	local startWait = os.clock()
	while os.clock() - startWait < arrivalWait do
		if not autoFarmEnabled or syncBagStatus() then
			return false
		end
		RunService.Heartbeat:Wait()
	end

	return true
end

-- Loop principal
task.spawn(function()
	while true do
		if autoFarmEnabled then
			local root, humanoid = getCharacterParts()
			local container = findCoinContainer()
			updateRoundCycle(container)
			local isFull = syncBagStatus()

			if isFull then
				if not hasGunOrKnife() then
					resetCharacterNow()
				end
				task.wait(0.25)
			elseif root and humanoid and container then
				local coinObj, coinPart = getClosestCoin(root.Position, container)
				if coinObj and coinPart then
					local ok, collected = pcall(function()
						return moveToCoin(root, coinObj, coinPart)
					end)
					if ok and collected and not countedCoins[coinObj] then
						countedCoins[coinObj] = true
						bagCoins += 1
						syncBagStatus()
					end
				else
					table.clear(recentCoins)
					table.clear(recentPositions)
					RunService.Heartbeat:Wait()
				end
			else
				if container == nil and lastContainerRef ~= nil then
					containerWasEmpty = true
				end
				task.wait(0.15)
			end
		else
			task.wait(0.15)
		end
		RunService.Heartbeat:Wait()
	end
end)

-- Executa a animação de 6 segundos da tela de carregamento e depois abre a UI
task.spawn(function()
	local startTime = os.clock()
	loadCard.Size = UDim2.new(0, 290, 0, 158)
	TweenService:Create(loadCard, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.new(0, 320, 0, 176)
	}):Play()

	while true do
		local elapsed = os.clock() - startTime
		local alpha = math.clamp(elapsed / loadingDuration, 0, 1)
		local pct = math.floor(alpha * 100 + 0.5)

		progressFill.Size = UDim2.new(alpha, 0, 1, 0)
		hudStatusPercent.Text = string.format("%d%%", pct)

		if alpha < 0.35 then
			loadSubstatus.Text = "Carregando modulos..."
		elseif alpha < 0.72 then
			loadSubstatus.Text = "Sincronizando CoinContainer..."
		elseif alpha < 1 then
			loadSubstatus.Text = "Finalizando interface..."
		else
			loadSubstatus.Text = "Pronto."
			break
		end

		RunService.RenderStepped:Wait()
	end

	local exitCardTween = TweenService:Create(loadCard, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Size = UDim2.new(0, 320, 0, 0)
	})
	exitCardTween:Play()
	exitCardTween.Completed:Wait()

	loadingBackdrop:Destroy()
	floatingIcon.Visible = true
	setUIOpenState(true)
end)
