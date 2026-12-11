--[[
	Дерби: Хорьки — установщик.
	Создаёт полноценный проект в текущем Studio-окне: трек, паблик,
	свет, скрипты и UI.

	Как запустить:
	1. Откройте Studio и создайте пустой проект (или новый файл).
	2. В Explorer выберите ServerScriptService → Create Script.
	3. Вставьте всё содержимое этого файла в Script.
	4. Нажмите Play (F5). Установка выполнится один раз.

	Важно: для запуска проекта лучше сначала сохранить его (File → Save As),
	потому что установщик заменяет папки Derby. Прогресс игроков лежит
	в DataStore и не зависит от установки.
--]]

local SERVER_SCRIPT_SERVICE = game:GetService("ServerScriptService")
local REPLICATED_STORAGE = game:GetService("ReplicatedStorage")
local STARTER_PLAYER = game:GetService("StarterPlayer")
local WORKSPACE = game:GetService("Workspace")
local LIGHTING = game:GetService("Lighting")

-- Если установщик был вставлен внутрь папки Derby, вынесите его оттуда,
-- иначе папка будет удалена во время выполнения.
local currentParent = script.Parent
while currentParent and currentParent.Name == "Derby" do
	local grandparent = currentParent.Parent
	if grandparent then
		script.Parent = grandparent
	end
	currentParent = grandparent
end

local function removePath(path)
	local current = game
	local parts = string.split(path, "/")
	for index = 1, #parts - 1 do
		current = current:FindFirstChild(parts[index])
		if not current then
			return
		end
	end
	local target = current:FindFirstChild(parts[#parts])
	if target then
		target:Destroy()
	end
end

local function ensureFolder(path)
	local current = game
	for _, part in ipairs(string.split(path, "/")) do
		local child = current:FindFirstChild(part)
		if not child then
			child = Instance.new("Folder")
			child.Name = part
			child.Parent = current
		end
		current = child
	end
	return current
end

local function writeSource(path, className, source)
	local folderPath = path:match("^(.*)/[^/]*$")
	local name = path:match("[^/]*$")
	local folder = ensureFolder(folderPath)
	local existing = folder:FindFirstChild(name)
	if existing then
		existing:Destroy()
	end
	local instance = Instance.new(className)
	instance.Name = name
	instance.Source = source
	instance.Parent = folder
	return instance
end

local function makePart(parent, name, size, frame, color, material, transparency)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.Massless = true
	part.Size = size
	part.CFrame = frame
	part.Material = material or Enum.Material.Plastic
	part.Color = color
	part.Transparency = transparency or 0
	part.Parent = parent
	return part
end

local function buildStadium(root)
	local a = 150
	local b = 90
	local width = 16
	local segments = 180
	local approximatePerimeter = 2 * math.pi * math.sqrt((a * a + b * b) / 2)
	local segmentLength = approximatePerimeter / segments

	-- поле
	makePart(root, "Ground", Vector3.new(520, 4, 520), CFrame.new(-12, -2, 0),
		Color3.fromRGB(58, 150, 82), Enum.Material.Grass)
	makePart(root, "Infield", Vector3.new(210, 4, 120), CFrame.new(0, -2, 0),
		Color3.fromRGB(74, 164, 94), Enum.Material.Grass)

	-- дорожка
	for index = 0, segments - 1 do
		local theta = (index / segments) * math.pi * 2
		local x = a * math.cos(theta)
		local z = b * math.sin(theta)
		local dx = -a * math.sin(theta)
		local dz = b * math.cos(theta)
		local length = math.sqrt(dx * dx + dz * dz)
		local yaw = math.atan2(dx, dz)
		local frame = CFrame.new(x, 0.6, z) * CFrame.Angles(0, yaw, 0)
		makePart(root, "Track_" .. index, Vector3.new(width, 1.2, segmentLength * 1.03), frame,
			Color3.fromRGB(214, 198, 150), Enum.Material.Sand)
	end

	-- разделители треков
	for index = 0, segments - 1 do
		local theta = (index / segments) * math.pi * 2
		local x = a * math.cos(theta)
		local z = b * math.sin(theta)
		local dx = -a * math.sin(theta)
		local dz = b * math.cos(theta)
		local length = math.sqrt(dx * dx + dz * dz)
		local yaw = math.atan2(dx, dz)
		local right = Vector3.new(dz / length, 0, -dx / length)
		for _, offset in ipairs({ -5.33, 5.33 }) do
			local lx = x + right.X * offset
			local lz = z + right.Z * offset
			makePart(root, "LaneLine_" .. index .. "_" .. tostring(offset), Vector3.new(0.7, 0.3, segmentLength * 1.03),
				CFrame.new(lx, 1.25, lz) * CFrame.Angles(0, yaw, 0),
				Color3.fromRGB(236, 236, 242), Enum.Material.Plastic, 0.15)
		end
	end

	-- старт/финиш: шахматка
	for index = 0, 4 do
		local offset = (index - 2) * 4
		local color = index % 2 == 0 and Color3.fromRGB(248, 248, 250) or Color3.fromRGB(26, 30, 42)
		makePart(root, "StartTile_" .. index, Vector3.new(4, 0.5, 4), CFrame.new(a + offset, 1.25, 0),
			color, Enum.Material.Plastic)
	end

	-- ограждения
	for index = 0, segments - 1 do
		local theta = (index / segments) * math.pi * 2
		local x = a * math.cos(theta)
		local z = b * math.sin(theta)
		local dx = -a * math.sin(theta)
		local dz = b * math.cos(theta)
		local length = math.sqrt(dx * dx + dz * dz)
		local yaw = math.atan2(dx, dz)
		local right = Vector3.new(dz / length, 0, -dx / length)
		local outerX = x + right.X * (width / 2 + 2.5)
		local outerZ = z + right.Z * (width / 2 + 2.5)
		makePart(root, "OuterRail_" .. index, Vector3.new(2.4, 4, segmentLength * 1.03),
			CFrame.new(outerX, 2.0, outerZ) * CFrame.Angles(0, yaw, 0),
			Color3.fromRGB(242, 244, 248), Enum.Material.Plastic)
		local innerX = x + right.X * (-(width / 2 + 2))
		local innerZ = z + right.Z * (-(width / 2 + 2))
		makePart(root, "InnerRail_" .. index, Vector3.new(2.2, 3, segmentLength * 1.03),
			CFrame.new(innerX, 1.5, innerZ) * CFrame.Angles(0, yaw, 0),
			Color3.fromRGB(70, 76, 90), Enum.Material.Plastic, 0.35)
	end

	for index = 0, segments - 1, 15 do
		local theta = (index / segments) * math.pi * 2
		local x = a * math.cos(theta)
		local z = b * math.sin(theta)
		local dx = -a * math.sin(theta)
		local dz = b * math.cos(theta)
		local length = math.sqrt(dx * dx + dz * dz)
		local right = Vector3.new(dz / length, 0, -dx / length)
		makePart(root, "RailPost_" .. index, Vector3.new(1.8, 4, 1.8),
			CFrame.new(x + right.X * (width / 2 + 2.5), 2.0, z + right.Z * (width / 2 + 2.5)),
			Color3.fromRGB(198, 66, 66), Enum.Material.Plastic)
	end

	-- трибуны
	local standAngles = { 45, 135, 225, 315 }
	for standIndex, degrees in ipairs(standAngles) do
		local rad = math.rad(degrees)
		local standX = (a + 46) * math.cos(rad)
		local standZ = (b + 46) * math.sin(rad)
		makePart(root, "Stand" .. standIndex .. "_Base", Vector3.new(58, 8, 34),
			CFrame.new(standX, 4, standZ), Color3.fromRGB(34, 40, 56))
		makePart(root, "Stand" .. standIndex .. "_Tier1", Vector3.new(58, 6, 34),
			CFrame.new(standX, 11, standZ), Color3.fromRGB(40, 47, 66))
		makePart(root, "Stand" .. standIndex .. "_Tier2", Vector3.new(58, 6, 34),
			CFrame.new(standX, 18, standZ), Color3.fromRGB(46, 54, 76))
		makePart(root, "Stand" .. standIndex .. "_Roof", Vector3.new(60, 3, 36),
			CFrame.new(standX, 23, standZ), Color3.fromRGB(30, 36, 52))
		local palette = {
			Color3.fromRGB(242, 222, 176),
			Color3.fromRGB(184, 204, 236),
			Color3.fromRGB(236, 182, 192),
			Color3.fromRGB(194, 222, 204),
		}
		for dot = 1, 28 do
			local seed = standIndex * 31.7 + dot * 7.13
			local rx = (math.sin(seed) * 43758.5453) % 1 - 0.5
			local rz = (math.cos(seed * 1.7) * 24634.6345) % 1 - 0.5
			local dotColor = palette[((dot + standIndex) % #palette) + 1]
			makePart(root, "Crowd_" .. standIndex .. "_" .. dot, Vector3.new(1.8, 1.8, 1.8),
				CFrame.new(standX + rx * 48, 21.9, standZ + rz * 28), dotColor)
		end
	end

	-- деревья
	local treeAngles = { 15, 25, 65, 105, 145, 185, 195, 225, 265, 305, 345 }
	for index, degrees in ipairs(treeAngles) do
		local rad = math.rad(degrees)
		local treeX = (a + 62) * math.cos(rad)
		local treeZ = (b + 62) * math.sin(rad)
		makePart(root, "Tree" .. index .. "_Trunk", Vector3.new(1.4, 5, 1.4),
			CFrame.new(treeX, 2.5, treeZ), Color3.fromRGB(118, 80, 52), Enum.Material.Wood)
		makePart(root, "Tree" .. index .. "_Crown", Vector3.new(4.8, 4.8, 4.8),
			CFrame.new(treeX, 7.5, treeZ), Color3.fromRGB(46, 132, 72), Enum.Material.Grass)
	end

	-- конюшня
	local paddockX = a + 82
	makePart(root, "Paddock", Vector3.new(24, 10, 20), CFrame.new(paddockX, 5, 28),
		Color3.fromRGB(232, 224, 208), Enum.Material.Plastic)
	makePart(root, "Paddock_Roof", Vector3.new(26, 2.4, 22), CFrame.new(paddockX, 10.6, 28),
		Color3.fromRGB(122, 62, 52), Enum.Material.Plastic)
	makePart(root, "Paddock_Door", Vector3.new(5, 6, 1.4), CFrame.new(paddockX, 3, 37.3),
		Color3.fromRGB(70, 52, 42), Enum.Material.Wood)

	-- фонари
	local lampPositions = {
		{ x = paddockX - 8, z = 20 },
		{ x = paddockX + 8, z = 20 },
		{ x = a - 16, z = 14 },
		{ x = a + 16, z = 14 },
	}
	for index, lampPosition in ipairs(lampPositions) do
		local lamp = makePart(root, "Lamp" .. index, Vector3.new(1.6, 2.4, 1.6),
			CFrame.new(lampPosition.x, 2.4, lampPosition.z), Color3.fromRGB(255, 240, 200), Enum.Material.Neon)
		local light = Instance.new("PointLight")
		light.Brightness = 2.2
		light.Color = Color3.fromRGB(255, 228, 176)
		light.Range = 18
		light.Parent = lamp
	end

	-- арка финиша
	makePart(root, "Arch_Left", Vector3.new(1.8, 14, 1.8), CFrame.new(a - 13, 7, 0),
		Color3.fromRGB(245, 246, 250), Enum.Material.Plastic)
	makePart(root, "Arch_Right", Vector3.new(1.8, 14, 1.8), CFrame.new(a + 13, 7, 0),
		Color3.fromRGB(245, 246, 250), Enum.Material.Plastic)
	local banner = makePart(root, "FinishBanner", Vector3.new(30, 6, 2.8), CFrame.new(a, 15.2, 0),
		Color3.fromRGB(16, 20, 32), Enum.Material.Plastic)
	local bannerGui = Instance.new("BillboardGui")
	bannerGui.Name = "FinishSign"
	bannerGui.Adornee = banner
	bannerGui.FaceCamera = true
	bannerGui.AlwaysOnTop = true
	bannerGui.MaxDistance = 90
	bannerGui.Size = Vector2.new(30, 6)
	local bannerLabel = Instance.new("TextLabel")
	bannerLabel.Size = UDim2.fromScale(1, 1)
	bannerLabel.BackgroundTransparency = 1
	bannerLabel.Font = Enum.Font.GothamBold
	bannerLabel.TextSize = 16
	bannerLabel.TextColor3 = Color3.fromRGB(255, 209, 110)
	bannerLabel.Text = "ФИНИШ"
	bannerLabel.RichText = true
	bannerLabel.Parent = bannerGui
	bannerGui.Parent = banner

	-- точка возрождения
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "DerbySpawn"
	spawn.SpawnLocationCFrame = CFrame.new(-215, 14, 30)
	spawn.Parent = root

	-- освещение
	LIGHTING.ClockTime = 14
	LIGHTING.Brightness = 1.15
	LIGHTING.Ambient = Color3.fromRGB(172, 190, 218)
	LIGHTING.OutdoorAmbient = Color3.fromRGB(172, 190, 218)
	LIGHTING.FogStart = 420
	LIGHTING.FogEnd = 950
	LIGHTING.GlobalShadows = true
end

local MODULES = {
	['ReplicatedStorage/Derby/Client/RacerView'] = [=[--[[
	Дерби: Хорьки — процедурная модель "лошадиной девушки".
	Собирается из примитивов и анимируется вручную: никаких сторонних
	анимаций и ассетов, всё детерминировано и завязано на параметры персонажа.
--]]

local RacerView = {}
RacerView.__index = RacerView

local function rgb(color)
	return Color3.fromRGB(color[1], color[2], color[3])
end

local function lighten(color, amount)
	return Color3.fromRGB(
		math.floor(color[1] + (255 - color[1]) * amount),
		math.floor(color[2] + (255 - color[2]) * amount),
		math.floor(color[3] + (255 - color[3]) * amount))
end

local function addPart(parent, name, size, position, color, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.Massless = true
	part.Size = size
	part.CFrame = CFrame.new(position)
	part.Material = material or Enum.Material.Plastic
	part.Color = color
	part.Parent = parent
	return part
end

function RacerView.new(charId, roster, name)
	local character = roster.Characters[charId] or roster.Characters[roster.DefaultCharacter]
	local self = setmetatable({}, RacerView)

	local model = Instance.new("Model")
	model.Name = "Racer"

	local torso = addPart(model, "Torso", Vector3.new(2.4, 4.0, 1.6),
		Vector3.new(0, 8, 0), rgb(character.body))
	model.PrimaryPart = torso

	-- нижняя часть и "халат" (цвет — акцент персонажа)
	local skirt = addPart(model, "Skirt", Vector3.new(3.0, 2.0, 2.2),
		Vector3.new(0, 5.2, 0.2), rgb(character.accent))
	skirt.Material = Enum.Material.SmoothPlastic

	-- шея, голова, морда
	local neck = addPart(model, "Neck", Vector3.new(1.8, 1.4, 1.4),
		Vector3.new(0, 10.2, -0.6), rgb(character.body))
	local head = addPart(model, "Head", Vector3.new(3.2, 3.2, 3.0),
		Vector3.new(0, 11.8, -1.0), rgb(character.body))
	local muzzle = addPart(model, "Muzzle", Vector3.new(2.0, 1.6, 1.8),
		Vector3.new(0, 10.9, -2.5), lighten(character.body, 0.22))

	-- грива
	local hair = addPart(model, "Hair", Vector3.new(3.6, 3.4, 3.2),
		Vector3.new(0, 13.2, -1.2), rgb(character.mane))
	hair.Material = Enum.Material.SmoothPlastic
	local hairBack = addPart(model, "HairBack", Vector3.new(3.8, 4.2, 2.0),
		Vector3.new(0, 12.6, 1.4), rgb(character.mane))
	hairBack.Material = Enum.Material.SmoothPlastic
	local forelock = addPart(model, "Forelock", Vector3.new(2.4, 1.2, 1.2),
		Vector3.new(0, 13.0, -2.4), rgb(character.mane))

	-- уши
	addPart(model, "Ear_L", Vector3.new(0.8, 2.4, 0.8),
		Vector3.new(-1.55, 14.6, -1.5), rgb(character.mane)).CFrame = CFrame.new(-1.55, 14.6, -1.5)
		* CFrame.Angles(math.rad(-18), 0.25, math.rad(-12))
	addPart(model, "Ear_R", Vector3.new(0.8, 2.4, 0.8),
		Vector3.new(1.55, 14.6, -1.5), rgb(character.mane)).CFrame = CFrame.new(1.55, 14.6, -1.5)
		* CFrame.Angles(math.rad(-18), -0.25, math.rad(-12))

	-- глаза
	addPart(model, "Eye_L", Vector3.new(0.85, 0.85, 0.5),
		Vector3.new(-1.05, 11.6, -2.35), rgb(character.eye))
	addPart(model, "Eye_R", Vector3.new(0.85, 0.85, 0.5),
		Vector3.new(1.05, 11.6, -2.35), rgb(character.eye))

	-- шарф
	local scarf = addPart(model, "Scarf", Vector3.new(3.0, 0.9, 1.6),
		Vector3.new(0, 10.1, -1.5), rgb(character.accent))
	scarf.Material = Enum.Material.SmoothPlastic

	-- хвост
	local tail = addPart(model, "Tail", Vector3.new(1.0, 5.2, 1.0),
		Vector3.new(0, 6.2, 2.4), rgb(character.mane))
	tail.Material = Enum.Material.SmoothPlastic
	local tailBase = tail.CFrame

	-- ноги (по две передние и задние)
	self.legs = {}
	local legDefs = {
		{ name = "Leg_FL", position = Vector3.new(-1.25, 3.0, -1.5), phase = 0 },
		{ name = "Leg_FR", position = Vector3.new(1.25, 3.0, -1.5), phase = math.pi },
		{ name = "Leg_BL", position = Vector3.new(-1.25, 3.0, 1.5), phase = math.pi },
		{ name = "Leg_BR", position = Vector3.new(1.25, 3.0, 1.5), phase = 0 },
	}
	for _, definition in ipairs(legDefs) do
		local leg = addPart(model, definition.name, Vector3.new(1.0, 5.0, 1.0),
			definition.position, rgb(character.body))
		addPart(leg, "Hoof", Vector3.new(1.2, 1.2, 1.4),
			Vector3.new(0, -2.4, 0), rgb(character.eye))
		table.insert(self.legs, {
			part = leg,
			base = leg.CFrame,
			phase = definition.phase,
		})
	end

	-- трасса рывка: полупрозрачные полосы за спиной
	self.trail = {}
	local trailDefs = {
		{ name = "Trail_A", position = Vector3.new(0, 5.2, 3.4), size = Vector3.new(2.8, 0.5, 0.5) },
		{ name = "Trail_B", position = Vector3.new(0, 4.6, 4.2), size = Vector3.new(2.4, 0.45, 0.45) },
		{ name = "Trail_C", position = Vector3.new(0, 3.8, 5.0), size = Vector3.new(1.9, 0.4, 0.4) },
	}
	for _, definition in ipairs(trailDefs) do
		local trail = addPart(model, definition.name, definition.size,
			definition.position, Color3.fromRGB(255, 255, 255))
		trail.Transparency = 1
		table.insert(self.trail, trail)
	end

	-- табличка с именем
	local tag = Instance.new("BillboardGui")
	tag.Name = "NameTag"
	tag.Adornee = torso
	tag.FaceCamera = true
	tag.AlwaysOnTop = true
	tag.MaxDistance = 60
	tag.Size = Vector2.new(3.6, 1.15)
	tag.StudsOffset = Vector3.new(0, 3.4, 0)
	local tagFrame = Instance.new("Frame")
	tagFrame.Size = UDim2.fromScale(1, 1)
	tagFrame.BackgroundColor3 = Color3.fromRGB(12, 16, 26)
	tagFrame.BackgroundTransparency = 0.55
	local tagCorner = Instance.new("UICorner")
	tagCorner.CornerRadius = UDim.new(0, 4)
	tagFrame:AddChild(tagCorner)
	local tagLabel = Instance.new("TextLabel")
	tagLabel.Size = UDim2.fromScale(1, 1)
	tagLabel.BackgroundTransparency = 1
	tagLabel.Font = Enum.Font.GothamMedium
	tagLabel.TextSize = 11
	tagLabel.TextColor3 = Color3.fromRGB(245, 240, 230)
	tagLabel.Text = name or character.name
	tagLabel.RichText = true
	tagLabel.TextTruncate = Enum.TextTruncate.AtEnd
	tagLabel.Parent = tagFrame
	tagFrame.Parent = tag
	tag.Parent = model

	self.model = model
	self.torso = torso
	self.head = head
	self.headBase = head.CFrame
	self.tail = tail
	self.tailBase = tailBase
	self.dashing = false
	self.bob = 0

	return self
end

function RacerView:animate(time, intensity, dashing)
	local gait = 0.5 * (0.55 + intensity * 0.9)
	local phase = time * 8.5
	self.dashing = dashing == true
	local trailTransparency = self.dashing and 0.28 or 1
	for _, trail in ipairs(self.trail) do
		trail.Transparency = trailTransparency
	end

	for _, leg in ipairs(self.legs) do
		local angle = math.sin(phase + leg.phase) * gait
		if self.dashing then
			angle = angle * 1.25
		end
		leg.part.CFrame = leg.base * CFrame.Angles(angle, 0, 0)
	end

	local bob = math.sin(phase * 2) * (0.05 + intensity * 0.05)
	self.bob = bob
	self.head.CFrame = self.headBase * CFrame.new(0, bob * 0.6, 0)
	self.tail.CFrame = self.tailBase * CFrame.Angles(math.sin(phase * 0.7) * 0.35, 0, 0)
end

function RacerView:place(frame)
	local pitch = self.dashing and -0.06 or 0
	local rotated = frame * CFrame.Angles(pitch, 0, 0)
	local shifted = CFrame.new(rotated.Position + Vector3.new(0, self.bob, 0))
		* (rotated - rotated.Position)
	self.model:PivotTo(shifted)
end

function RacerView:destroy()
	self.model:Destroy()
end

return RacerView
]=],
	['ReplicatedStorage/Derby/Client/Screens'] = [=[--[[
	Дерби: Хорьки — экраны.
	Каждый экран — фабрика, возвращающая таблицу с методами обновления
	и destroy(). Отрисовка синхронная, анимации — через TweenService.
--]]

local UI = require(script.Parent.UI)
local Config = require(script.Parent.Parent.Config)
local Roster = require(script.Parent.Parent.Roster)

local Screens = {}

local GOLD = Color3.fromRGB(255, 209, 110)
local MUTED = Color3.fromRGB(186, 194, 214)
local INK = Color3.fromRGB(245, 245, 250)
local RED = Color3.fromRGB(255, 170, 180)

local STAT_ORDER = { "speed", "stamina", "power", "agility", "spirit" }
local STAT_NAMES = {
	speed = "Скорость",
	stamina = "Стойкость",
	power = "Сила",
	agility = "Ловкость",
	spirit = "Дух",
}
local STAT_HINTS = {
	speed = "+ к базовой скорости",
	stamina = "максимум выносливости и восстановление",
	power = "+ к мощности рывка",
	agility = "эффективнее тратит выносливость",
	spirit = "быстрее навык и меньше штрафа за пражевание",
}

local function clamp(value, low, high)
	return math.max(low, math.min(high, value))
end

local function ordinal(number)
	local mod10 = number % 10
	local mod100 = number % 100
	if mod100 >= 11 and mod100 <= 14 then
		return number .. "-е"
	end
	if mod10 == 1 then
		return number .. "-й"
	end
	return number .. "-е"
end

local function lapsLabel(laps)
	if laps == math.floor(laps) then
		local whole = math.floor(laps)
		if whole == 1 then
			return "1 круг"
		end
		return whole .. " круга"
	end
	return string.format("%.1f", laps) .. " круга"
end

local function formatTime(seconds)
	if type(seconds) ~= "number" then
		return "—"
	end
	local total = math.floor(seconds)
	local minutes = math.floor(total / 60)
	local rest = total % 60
	return string.format("%d:%02d", minutes, rest)
end

local function setEnabled(button, enabled)
	button.BackgroundTransparency = enabled and 0.35 or 0.72
	local label = button:FindFirstChildWhichIsA("TextLabel")
	if label then
		label.TextTransparency = enabled and 0 or 0.55
	end
end

local function setCentered(label)
	label.Size = UDim2.fromScale(1, 1)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
end

function Screens.Lobby(root, context)
	local player = context.player
	local characters = player and player.characters or {}
	local level = player and player.level or 1
	local tp = player and player.tp or 0
	local selectedId = player and player.selected or nil

	local frame = UI.panel(root, {
		name = "Lobby",
		x = UI.s(24),
		y = UI.s(24),
		width = UI.s(1000),
		height = UI.s(700),
		transparency = 0.42,
		radius = UI.s(26),
	})

	local title = UI.label(frame, { text = "ДЕРБИ: ХОРЬКИ", size = 30, color = GOLD, x = UI.s(34), y = UI.s(22) })
	local subtitle = UI.label(frame, { text = "Выберите спутницу и состязание", size = 13, color = MUTED, x = UI.s(34), y = UI.s(58) })
	local characterSection = UI.label(frame, { text = "СПУТНИЦЫ", size = 11, color = GOLD, x = UI.s(34), y = UI.s(92) })

	local cardY = 116
	for _, id in ipairs({ "aigul", "snezhnaya", "bronzovaya" }) do
		local character = Roster.Characters[id]
		local slot = characters[id]
		local unlocked = slot ~= nil and slot.unlocked == true
		local stats = slot and slot.stats

		local card = UI.panel(frame, {
			name = "Card_" .. id,
			x = UI.s(34),
			y = UI.s(cardY),
			width = UI.s(520),
			height = UI.s(128),
			color = unlocked and Color3.fromRGB(27, 33, 54) or Color3.fromRGB(13, 16, 25),
			transparency = 0.35,
			radius = UI.s(18),
			stroke = true,
			strokeColor = selectedId == id and GOLD or Color3.fromRGB(255, 255, 255),
			strokeTransparency = selectedId == id and 0.15 or 0.6,
		})

		local portrait = UI.panel(card, {
			name = "Portrait",
			x = UI.s(18),
			y = UI.s(16),
			width = UI.s(96),
			height = UI.s(96),
			color = unlocked
				and Color3.fromRGB(character.accent[1], character.accent[2], character.accent[3])
				or Color3.fromRGB(58, 64, 84),
			transparency = unlocked and 0.25 or 0.6,
			radius = UI.s(22),
			stroke = false,
		})
		local initial = UI.label(portrait, {
			text = string.sub(character.name, 1, 1),
			size = 44,
			color = Color3.fromRGB(255, 255, 255),
			align = Enum.TextXAlignment.Center,
			alignY = Enum.TextYAlignment.Center,
			wrap = false,
		})
		setCentered(initial)

		if not unlocked then
			UI.pill(card, {
				text = "УРОВЕНЬ " .. tostring(character.unlock),
				width = 132,
				height = 28,
				x = UI.s(130),
				y = UI.s(18),
				color = Color3.fromRGB(74, 32, 44),
				transparency = 0.2,
				colorText = RED,
				size = 11,
			})
		end

		UI.label(card, {
			text = character.name,
			size = 22,
			color = unlocked and INK or Color3.fromRGB(150, 155, 175),
			x = UI.s(130),
			y = UI.s(18),
		})
		UI.label(card, {
			text = character.tagline,
			size = 12,
			color = MUTED,
			x = UI.s(130),
			y = UI.s(50),
		})
		UI.label(card, {
			text = unlocked and ("Навык: " .. character.skill.name)
				or "Откроется с повышением уровня",
			size = 12,
			color = unlocked and Color3.fromRGB(255, 214, 130) or MUTED,
			x = UI.s(130),
			y = UI.s(76),
		})
		UI.label(card, {
			text = unlocked and stats
				and string.format("Сп %d · Ст %d · Сд %d · Лв %d · Дх %d",
					stats.speed, stats.stamina, stats.power, stats.agility, stats.spirit)
				or "Статистика появится после выбора",
			size = 11,
			color = MUTED,
			x = UI.s(130),
			y = UI.s(100),
		})

		if selectedId == id and unlocked then
			UI.pill(card, {
				text = "ВЫБРАН",
				width = 92,
				height = 24,
				x = UI.s(430),
				y = UI.s(16),
				color = GOLD,
				transparency = 0.15,
				colorText = Color3.fromRGB(32, 22, 6),
				size = 10,
			})
		end

		if unlocked then
			card.MouseButton1Click:Connect(function()
				context.onSelect(id)
			end)
		end
		cardY = cardY + 128 + 12
	end

	UI.label(frame, {
		text = "Очки тренировки: " .. tostring(tp),
		size = 13,
		color = Color3.fromRGB(255, 232, 176),
		x = UI.s(34),
		y = UI.s(528),
	})
	UI.button(frame, {
		name = "TrainButton",
		text = "ТРЕНИРОВКА",
		width = 260,
		height = 46,
		x = UI.s(34),
		y = UI.s(556),
		color = Color3.fromRGB(52, 62, 92),
	}, function()
		context.onTrain()
	end)
	UI.label(frame, {
		text = "УПРАВЛЕНИЕ: ПРОБЕЛ — рывок · E — навык",
		size = 11,
		color = MUTED,
		x = UI.s(34),
		y = UI.s(626),
	})

	UI.label(frame, { text = "РАСПИСАНИЕ", size = 11, color = GOLD, x = UI.s(580), y = UI.s(92) })

	local selectedRaceId = nil
	local selectedRace = nil
	local function raceById(id)
		for _, race in ipairs(Config.Races) do
			if race.id == id then
				return race
			end
		end
		return nil
	end

	for index, race in ipairs(Config.Races) do
		local locked = level < race.unlockLevel
		local row = UI.panel(frame, {
			name = "Race_" .. race.id,
			x = UI.s(580),
			y = UI.s(116 + (index - 1) * 106),
			width = UI.s(386),
			height = UI.s(96),
			color = locked and Color3.fromRGB(18, 21, 33) or Color3.fromRGB(26, 32, 52),
			transparency = 0.35,
			radius = UI.s(16),
			stroke = true,
			strokeColor = selectedRaceId == race.id and GOLD or Color3.fromRGB(255, 255, 255),
			strokeTransparency = selectedRaceId == race.id and 0.15 or 0.6,
		})
		UI.label(row, {
			text = race.name,
			size = 17,
			color = locked and Color3.fromRGB(150, 155, 175) or INK,
			x = UI.s(18),
			y = UI.s(12),
		})
		UI.label(row, {
			text = string.format("%s · %d конкурентов · Рейтинг %d",
				lapsLabel(race.laps), race.opponents, race.rating),
			size = 11,
			color = MUTED,
			x = UI.s(18),
			y = UI.s(44),
		})
		if locked then
			UI.pill(row, {
				text = "УРОВЕНЬ " .. tostring(race.unlockLevel),
				width = 118,
				height = 26,
				x = UI.s(386 - 18 - 118),
				y = UI.s(12),
				color = Color3.fromRGB(74, 32, 44),
				transparency = 0.2,
				colorText = RED,
				size = 10,
			})
		else
			row.MouseButton1Click:Connect(function()
				selectedRaceId = race.id
				selectedRace = race
			end)
		end
	end

	if selectedRaceId == nil then
		for _, race in ipairs(Config.Races) do
			if level >= race.unlockLevel then
				selectedRaceId = race.id
				selectedRace = race
				break
			end
		end
	end

	local startButton = UI.button(frame, {
		name = "StartButton",
		text = "ВЫЕЗД",
		width = UI.s(386),
		height = 56,
		x = UI.s(580),
		y = UI.s(656),
		color = GOLD,
		textColor = Color3.fromRGB(32, 22, 6),
		size = 17,
	}, function()
		if selectedRaceId then
			context.onStart(selectedRaceId)
		end
	end)
	setEnabled(startButton, selectedRace ~= nil and level >= selectedRace.unlockLevel)

	return {
		destroy = function()
			frame:Destroy()
		end,
	}
end

function Screens.Training(root, context)
	local player = context.player
	UI.dim(root)
	local frame = UI.panel(root, {
		name = "Training",
		x = UI.s(300),
		y = UI.s(170),
		width = UI.s(560),
		height = UI.s(580),
		transparency = 0.5,
		radius = UI.s(24),
	})

	UI.label(frame, { text = "ТРЕНИРОВКА", size = 26, color = GOLD, x = UI.s(28), y = UI.s(20) })
	local characterId = player.selected
	local character = Roster.Characters[characterId] or Roster.Characters["aigul"]
	UI.label(frame, {
		text = character.name .. " — " .. character.tagline,
		size = 12,
		color = MUTED,
		x = UI.s(28),
		y = UI.s(54),
	})
	UI.label(frame, {
		text = "Очки тренировки: " .. tostring(player.tp),
		size = 14,
		color = Color3.fromRGB(255, 232, 176),
		x = UI.s(28),
		y = UI.s(80),
	})
	UI.button(frame, {
		name = "CloseTraining",
		text = "ЗАКРЫТЬ",
		width = 120,
		height = 40,
		x = UI.s(560 - 28 - 120),
		y = UI.s(18),
		color = Color3.fromRGB(40, 46, 64),
	}, function()
		context.onClose()
	end)

	local slot = player.characters[characterId]
	local stats = slot and slot.stats
	for index, key in ipairs(STAT_ORDER) do
		local value = stats and stats[key] or 0
		local row = UI.panel(frame, {
			name = "Stat_" .. key,
			x = UI.s(28),
			y = UI.s(116 + (index - 1) * 84),
			width = UI.s(504),
			height = UI.s(70),
			color = Color3.fromRGB(22, 27, 42),
			transparency = 0.25,
			radius = UI.s(14),
			stroke = false,
		})
		UI.label(row, {
			text = STAT_NAMES[key],
			size = 15,
			color = INK,
			x = UI.s(16),
			y = UI.s(10),
		})
		UI.label(row, {
			text = string.format("%d / %d", value, Config.Stats.Max),
			size = 13,
			color = GOLD,
			x = UI.s(240),
			y = UI.s(10),
		})
		local bar = UI.bar(row, {
			name = "StatBar_" .. key,
			width = UI.s(390),
			height = UI.s(8),
			x = UI.s(16),
			y = UI.s(38),
			color = GOLD,
		})
		bar:set(value / Config.Stats.Max)
		UI.label(row, {
			text = STAT_HINTS[key],
			size = 10,
			color = MUTED,
			x = UI.s(16),
			y = UI.s(50),
		})
		UI.button(row, {
			name = "Plus_" .. key,
			text = "+1",
			width = UI.s(56),
			height = UI.s(36),
			x = UI.s(432),
			y = UI.s(16),
			color = Color3.fromRGB(58, 70, 104),
		}, function()
			context.onTrain(key)
		end)
		setEnabled(row:FindFirstChild("Plus_" .. key), player.tp >= 1 and value < Config.Stats.Max)
	end

	UI.label(frame, {
		text = "1 очко тренировки = +1 пункт статистики. Максимум — 100.",
		size = 11,
		color = MUTED,
		x = UI.s(28),
		y = UI.s(548),
	})

	return {
		destroy = function()
			frame:Destroy()
		end,
	}
end

function Screens.Results(root, context)
	local result = context.results
	UI.dim(root)
	local frame = UI.panel(root, {
		name = "Results",
		x = UI.s(270),
		y = UI.s(150),
		width = UI.s(560),
		height = UI.s(500),
		transparency = 0.5,
		radius = UI.s(24),
	})

	UI.label(frame, { text = "ФИНИШ", size = 20, color = MUTED, x = UI.s(28), y = UI.s(20) })
	UI.label(frame, {
		text = result.place == 1 and "ПОБЕДА!" or (ordinal(result.place) .. " МЕСТО"),
		size = 44,
		color = result.place == 1 and GOLD or INK,
		x = UI.s(28),
		y = UI.s(46),
	})
	UI.label(frame, {
		text = result.raceName .. " · " .. lapsLabel(result.laps or 1),
		size = 13,
		color = MUTED,
		x = UI.s(28),
		y = UI.s(106),
	})
	UI.label(frame, {
		text = "Время: " .. formatTime(result.time),
		size = 14,
		color = INK,
		x = UI.s(28),
		y = UI.s(132),
	})

	local rewards = {
		{ text = "Опыт: +" .. tostring(result.xp), color = Color3.fromRGB(160, 200, 255) },
		{ text = "Очки тренировки: +" .. tostring(result.tp), color = GOLD },
		{ text = "Уровень: " .. tostring(result.level), color = INK },
	}
	for index, reward in ipairs(rewards) do
		UI.label(frame, {
			text = reward.text,
			size = 14,
			color = reward.color,
			x = UI.s(28),
			y = UI.s(178 + (index - 1) * 26),
		})
	end

	if result.leveledUp then
		UI.pill(frame, {
			text = "НОВЫЙ УРОВЕНЬ",
			width = 190,
			height = 30,
			x = UI.s(28),
			y = UI.s(254),
			color = Color3.fromRGB(70, 92, 42),
			transparency = 0.25,
			colorText = Color3.fromRGB(238, 255, 196),
			size = 11,
		})
	end
	if result.newlyUnlocked and #result.newlyUnlocked > 0 then
		local names = {}
		for _, id in ipairs(result.newlyUnlocked) do
			names[#names + 1] = Roster.Characters[id].name
		end
		UI.label(frame, {
			text = "Доступен новый спутник: " .. table.concat(names, ", "),
			size = 11,
			color = Color3.fromRGB(255, 214, 130),
			x = UI.s(28),
			y = UI.s(292),
		})
	end
	if result.bestTime then
		UI.label(frame, {
			text = "Лучшее время: " .. formatTime(result.bestTime),
			size = 11,
			color = MUTED,
			x = UI.s(28),
			y = UI.s(320),
		})
	end

	UI.button(frame, {
		name = "AgainButton",
		text = "ЁЩЁ РАЗ",
		width = UI.s(240),
		height = 52,
		x = UI.s(28),
		y = UI.s(356),
		color = GOLD,
		textColor = Color3.fromRGB(32, 22, 6),
	}, function()
		context.onAgain()
	end)
	UI.button(frame, {
		name = "LobbyButton",
		text = "В ЛОББИ",
		width = UI.s(240),
		height = 52,
		x = UI.s(28 + 240 + 20),
		y = UI.s(356),
		color = Color3.fromRGB(44, 52, 74),
	}, function()
		context.onLobby()
	end)

	return {
		destroy = function()
			frame:Destroy()
		end,
	}
end

function Screens.HUD(root, context)
	local hud = {}
	local accent = Color3.fromRGB(255, 209, 110)
	local green = Color3.fromRGB(110, 220, 160)
	local camera = workspace.CurrentCamera
	local bottom = camera.ViewportSize.Y - UI.s(176)
	local rightX = camera.ViewportSize.X - UI.s(304)

	-- скоростные линии: появляются, пока игрок держит рывок
	local speedLines = {}
	local lineDefs = {
		{ x = UI.s(12), y = UI.s(150), width = UI.s(5), height = UI.s(150) },
		{ x = UI.s(28), y = UI.s(110), width = UI.s(3), height = UI.s(190) },
		{ x = UI.s(44), y = UI.s(80), width = UI.s(2), height = UI.s(220) },
	}
	for index, definition in ipairs(lineDefs) do
		local line = UI.panel(root, {
			name = "SpeedLine" .. tostring(index),
			x = definition.x,
			y = definition.y,
			width = definition.width,
			height = definition.height,
			color = Color3.fromRGB(255, 255, 255),
			transparency = 0.95,
			radius = UI.s(2),
			stroke = false,
		})
		table.insert(speedLines, line)
	end

	local positionFrame = UI.panel(root, {
		name = "PositionPanel",
		x = UI.s(24),
		y = UI.s(24),
		width = UI.s(300),
		height = UI.s(56),
		transparency = 0.55,
		radius = UI.s(16),
	})
	local placeLabel = UI.label(positionFrame, {
		text = "1 / 8",
		size = 16,
		color = INK,
		align = Enum.TextXAlignment.Center,
		alignY = Enum.TextYAlignment.Center,
		wrap = false,
	})
	setCentered(placeLabel)
	local progress = UI.bar(positionFrame, {
		name = "Progress",
		width = UI.s(264),
		height = UI.s(6),
		x = UI.s(18),
		y = UI.s(34),
		color = accent,
	})

	local staminaFrame = UI.panel(root, {
		name = "StaminaPanel",
		x = UI.s(rightX),
		y = UI.s(24),
		width = UI.s(280),
		height = UI.s(64),
		transparency = 0.55,
		radius = UI.s(16),
	})
	local staminaLabel = UI.label(staminaFrame, {
		text = "ВЫНОСЛИВОСТЬ",
		size = 10,
		color = MUTED,
		align = Enum.TextXAlignment.Right,
		alignY = Enum.TextYAlignment.Top,
		wrap = false,
	})
	staminaLabel.Position = UDim2.fromOffset(UI.s(252), UI.s(10))
	local staminaBar = UI.bar(staminaFrame, {
		name = "StaminaBar",
		width = UI.s(244),
		height = UI.s(14),
		x = UI.s(18),
		y = UI.s(32),
		color = green,
	})

	local dashButton = UI.panel(root, {
		name = "DashButton",
		x = UI.s(40),
		y = UI.s(bottom),
		width = UI.s(150),
		height = UI.s(150),
		color = Color3.fromRGB(52, 62, 92),
		transparency = 0.55,
		radius = UI.s(75),
	})
	UI.label(dashButton, {
		text = "РЫВОК",
		size = 15,
		color = INK,
		align = Enum.TextXAlignment.Center,
		alignY = Enum.TextYAlignment.Center,
		wrap = false,
	})
	UI.label(dashButton, {
		text = "ПРОБЕЛ",
		size = 9,
		color = MUTED,
		align = Enum.TextXAlignment.Center,
		alignY = Enum.TextYAlignment.Center,
		wrap = false,
	})

	local skillButton = UI.panel(root, {
		name = "SkillButton",
		x = UI.s(rightX),
		y = UI.s(bottom),
		width = UI.s(180),
		height = UI.s(180),
		color = Color3.fromRGB(60, 52, 92),
		transparency = 0.55,
		radius = UI.s(90),
	})
	local skillName = UI.label(skillButton, {
		text = "Навык",
		size = 14,
		color = INK,
		align = Enum.TextXAlignment.Center,
		alignY = Enum.TextYAlignment.Center,
		wrap = true,
	})
	skillName.Size = UDim2.fromScale(1, 1)
	skillName.Position = UDim2.fromScale(0.5, 0.45)
	skillName.AnchorPoint = Vector2.new(0.5, 0.5)
	UI.label(skillButton, {
		text = "E",
		size = 10,
		color = MUTED,
		align = Enum.TextXAlignment.Center,
		alignY = Enum.TextYAlignment.Center,
		wrap = false,
	}).Position = UDim2.fromScale(0.5, 0.82)

	local skillOverlay = Instance.new("Frame")
	skillOverlay.Name = "SkillCooldown"
	skillOverlay.BackgroundColor3 = Color3.fromRGB(8, 10, 18)
	skillOverlay.BackgroundTransparency = 1
	skillOverlay.BorderSizePixel = 0
	skillOverlay.Size = UDim2.fromOffset(UI.s(180), UI.s(180))
	skillOverlay.Position = UDim2.fromOffset(0, 0)
	local overlayCorner = Instance.new("UICorner")
	overlayCorner.CornerRadius = UDim.new(1, 0)
	skillOverlay:AddChild(overlayCorner)
	local skillSeconds = UI.label(skillOverlay, {
		text = "",
		size = 16,
		color = Color3.fromRGB(255, 220, 150),
		align = Enum.TextXAlignment.Center,
		alignY = Enum.TextYAlignment.Center,
		wrap = false,
	})
	setCentered(skillSeconds)
	skillOverlay.Parent = skillButton

	local countdownLabel = UI.label(root, {
		text = "",
		size = 110,
		color = Color3.fromRGB(255, 255, 255),
		align = Enum.TextXAlignment.Center,
		alignY = Enum.TextYAlignment.Center,
		wrap = false,
		transparency = 1,
	})
	countdownLabel.Position = UDim2.fromScale(0.5, 0.42)
	countdownLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	local flashLabel = UI.label(root, {
		text = "",
		size = 24,
		color = GOLD,
		align = Enum.TextXAlignment.Center,
		alignY = Enum.TextYAlignment.Center,
		wrap = false,
		transparency = 1,
	})
	flashLabel.Position = UDim2.fromScale(0.5, 0.58)
	flashLabel.AnchorPoint = Vector2.new(0.5, 0.5)

	local tweenService = game:GetService("TweenService")

	function hud.setStamina(_, value)
		staminaBar:set(value or 0)
	end

	function hud.setSkill(_, name, ratio, seconds, disabled)
		skillName.Text = name or ""
		local ready = not disabled and (ratio or 1) <= 0
		skillOverlay.BackgroundTransparency = ready and 1 or 0.62
		skillSeconds.Text = ready and "" or tostring(math.ceil(seconds or 0))
		skillSeconds.TextTransparency = ready and 1 or 0
		skillButton.BackgroundTransparency = disabled and 0.72 or 0.55
	end

	function hud.setPlace(_, place, total)
		placeLabel.Text = string.format("%d / %d", place or 1, total or 1)
	end

	function hud.setProgress(_, value)
		progress:set(value or 0)
	end

	function hud.showCountdown(_, text)
		countdownLabel.Text = text
		countdownLabel.TextTransparency = 0
		local tween = tweenService:Create(countdownLabel, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			TextSize = UI.s(110),
		})
		tween:Play()
	end

	function hud.hideCountdown()
		countdownLabel.TextTransparency = 1
	end

	function hud.flash(_, text)
		flashLabel.Text = text
		flashLabel.TextTransparency = 0
		local tween = tweenService:Create(flashLabel, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			TextTransparency = 1,
		})
		tween:Play()
	end

	function hud.setPressed(_, pressed)
		dashButton.BackgroundColor3 = pressed and Color3.fromRGB(255, 178, 66) or Color3.fromRGB(52, 62, 92)
		dashButton.BackgroundTransparency = pressed and 0.25 or 0.55
	end

	function hud.setDashing(_, active)
		local transparency = active and 0.15 or 0.95
		for _, line in ipairs(speedLines) do
			line.BackgroundTransparency = transparency
		end
	end

	hud.dashButton = dashButton
	hud.skillButton = skillButton
	hud.destroy = function()
		positionFrame:Destroy()
		staminaFrame:Destroy()
		dashButton:Destroy()
		skillButton:Destroy()
		for _, line in ipairs(speedLines) do
			line:Destroy()
		end
		countdownLabel:Destroy()
		flashLabel:Destroy()
	end

	return hud
end

return Screens
]=],
	['ReplicatedStorage/Derby/Client/TrackPath'] = [=[--[[
	Дерби: Хорьки — геометрия трека.
	Первый круг — эллипс; позиция по расстоянию считается заранее
	(плотная выборка + бинарный поиск), поэтому на кадр не тянет.
--]]

local TrackPath = {}
TrackPath.__index = TrackPath

local function clamp(value, low, high)
	return math.max(low, math.min(high, value))
end

function TrackPath.new(config)
	local self = setmetatable({}, TrackPath)
	self.config = config
	self.samples = {}
	self.lengths = {}

	local a = config.Track.SemiMajor
	local b = config.Track.SemiMinor
	local count = 1440
	local cumulative = 0
	local previous = nil

	for index = 0, count - 1 do
		local theta = (index / count) * math.pi * 2
		local x = a * math.cos(theta)
		local z = b * math.sin(theta)
		local dx = -a * math.sin(theta)
		local dz = b * math.cos(theta)
		local length = math.sqrt(dx * dx + dz * dz)
		local tangent = Vector3.new(dx / length, 0, dz / length)
		local right = Vector3.new(tangent.Z, 0, -tangent.X)
		local curvature = (a * b)
			/ ((a * a * math.sin(theta) ^ 2 + b * b * math.cos(theta) ^ 2) ^ 1.5)

		local sample = {
			position = Vector3.new(x, 0, z),
			tangent = tangent,
			right = right,
			curvature = curvature,
		}
		table.insert(self.samples, sample)
		if previous then
			cumulative = cumulative + (sample.position - previous.position).Magnitude
		end
		table.insert(self.lengths, cumulative)
		previous = sample
	end

	self.total = cumulative
	return self
end

function TrackPath:laneOffset(lane)
	return (lane - 1) * (self.config.Track.Width / self.config.Track.Lanes)
end

function TrackPath:positionAt(distance, lateral)
	if self.total <= 0 then
		return CFrame.new(0, 0, 0)
	end

	local d = distance % self.total
	if d < 0 then
		d = d + self.total
	end

	local low = 1
	local high = #self.lengths
	while low < high do
		local mid = math.floor((low + high + 1) / 2)
		if self.lengths[mid] <= d then
			low = mid
		else
			high = mid - 1
		end
	end

	local index = low
	local sample = self.samples[index]
	local previousSample = self.samples[index - 1] or sample
	local previousLength = self.lengths[index - 1] or 0
	local segment = self.lengths[index] - previousLength
	local alpha = 0
	if segment > 0 then
		alpha = (d - previousLength) / segment
	end
	local position = previousSample.position + (sample.position - previousSample.position) * alpha
	local shifted = position + sample.right * (lateral or 0)
	local roll = clamp(-sample.curvature * 110, -0.08, 0.08)
	local frame = CFrame.lookAt(shifted, shifted + sample.tangent)
	return frame * CFrame.Angles(0, 0, roll)
end

return TrackPath
]=],
	['ReplicatedStorage/Derby/Client/UI'] = [=[--[[
	Дерби: Хорьки — небольшая библиотека UI-примитивов.
	Все размеры проходят через UI.s(), поэтому интерфейс масштабируется
	по высоте окна (весь экран — в "студёных" 1080 пикселях).
--]]

local UI = {}

local inset = 1

local function clamp(value, low, high)
	return math.max(low, math.min(high, value))
end

local function lightenColor(color, amount)
	return Color3.fromRGB(
		math.floor(color.R + (1 - color.R) * amount),
		math.floor(color.G + (1 - color.G) * amount),
		math.floor(color.B + (1 - color.B) * amount))
end

function UI.init()
	local camera = workspace.CurrentCamera
	local height = camera.ViewportSize.Y
	inset = clamp(height / 1080, 0.85, 1.5)
end

function UI.s(value)
	return math.floor(value * inset + 0.5)
end

function UI.panel(parent, options)
	options = options or {}
	local frame = Instance.new("Frame")
	frame.Name = options.name or "Panel"
	frame.BackgroundColor3 = options.color or Color3.fromRGB(16, 20, 32)
	frame.BackgroundTransparency = options.transparency or 0.55
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromOffset(UI.s(options.width or 400), UI.s(options.height or 200))
	frame.Position = UDim2.fromOffset(UI.s(options.x or 0), UI.s(options.y or 0))
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, UI.s(options.radius or 16))
	frame:AddChild(corner)
	if options.stroke ~= false then
		local stroke = Instance.new("UIStroke")
		stroke.Color = options.strokeColor or Color3.fromRGB(255, 255, 255)
		stroke.Transparency = options.strokeTransparency or 0.65
		stroke.Thickness = 1
		frame:AddChild(stroke)
	end
	frame.Parent = parent
	return frame
end

function UI.label(parent, options)
	options = options or {}
	local label = Instance.new("TextLabel")
	label.Name = options.name or "Label"
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Text = options.text or ""
	label.Font = options.font or Enum.Font.GothamMedium
	label.TextSize = UI.s(options.size or 14)
	label.TextColor3 = options.color or Color3.fromRGB(240, 242, 250)
	label.TextTransparency = options.transparency or 0
	label.TextXAlignment = options.align or Enum.TextXAlignment.Left
	label.TextYAlignment = options.alignY or Enum.TextYAlignment.Top
	label.RichText = options.richText or false
	label.TextWrapped = options.wrap ~= false
	label.BackgroundTransparency = 1
	local width = options.width or 120
	local height = options.height or (options.size or 14) * 1.6
	label.Size = UDim2.fromOffset(UI.s(width), UI.s(height))
	label.Position = UDim2.fromOffset(UI.s(options.x or 0), UI.s(options.y or 0))
	if options.anchor then
		label.AnchorPoint = options.anchor
	end
	label.Parent = parent
	return label
end

function UI.button(parent, options, handler)
	options = options or {}
	local button = Instance.new("GuiButton")
	button.Name = options.name or "Button"
	button.BackgroundColor3 = options.color or Color3.fromRGB(42, 48, 66)
	button.BackgroundTransparency = options.transparency or 0.35
	button.BorderSizePixel = 0
	button.Focusable = false
	button.Size = UDim2.fromOffset(UI.s(options.width or 180), UI.s(options.height or 52))
	button.Position = UDim2.fromOffset(UI.s(options.x or 0), UI.s(options.y or 0))
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, UI.s(options.radius or 14))
	button:AddChild(corner)
	local stroke = Instance.new("UIStroke")
	stroke.Color = options.strokeColor or Color3.fromRGB(255, 255, 255)
	stroke.Transparency = options.strokeTransparency or 0.5
	stroke.Thickness = 1
	button:AddChild(stroke)
	local label = UI.label(button, {
		text = options.text or "",
		size = options.size or 15,
		color = options.textColor or Color3.fromRGB(245, 245, 250),
		align = Enum.TextXAlignment.Center,
		alignY = Enum.TextYAlignment.Center,
		wrap = false,
	})
	label.Size = UDim2.fromScale(1, 1)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	button.MouseEnter:Connect(function()
		button.BackgroundColor3 = options.hoverColor or lightenColor(button.BackgroundColor3, 0.12)
	end)
	button.MouseLeave:Connect(function()
		button.BackgroundColor3 = options.color or Color3.fromRGB(42, 48, 66)
	end)
	if handler then
		button.MouseButton1Click:Connect(handler)
	end
	button.Parent = parent
	return button
end

function UI.bar(parent, options)
	options = options or {}
	local frame = Instance.new("Frame")
	frame.Name = (options.name or "Bar") .. "Frame"
	frame.BackgroundColor3 = options.trackColor or Color3.fromRGB(8, 10, 18)
	frame.BackgroundTransparency = options.trackTransparency or 0.55
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromOffset(UI.s(options.width or 240), UI.s(options.height or 12))
	frame.Position = UDim2.fromOffset(UI.s(options.x or 0), UI.s(options.y or 0))
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	frame:AddChild(corner)
	local fill = Instance.new("Frame")
	fill.Name = (options.name or "Bar") .. "Fill"
	fill.BackgroundColor3 = options.color or Color3.fromRGB(255, 205, 92)
	fill.BackgroundTransparency = options.fillTransparency or 0
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = frame
	frame.Parent = parent
	return {
		frame = frame,
		fill = fill,
		set = function(_, value)
			fill.Size = UDim2.fromScale(clamp(value, 0, 1), 1)
		end,
	}
end

function UI.pill(parent, options)
	options = options or {}
	local frame = UI.panel(parent, {
		width = options.width or 150,
		height = options.height or 30,
		color = options.color or Color3.fromRGB(30, 36, 54),
		transparency = options.transparency or 0.35,
		stroke = options.stroke ~= false,
		radius = UI.s(16),
	})
	local label = UI.label(frame, {
		text = options.text or "",
		size = options.size or 12,
		color = options.colorText or Color3.fromRGB(235, 238, 248),
		align = Enum.TextXAlignment.Center,
		alignY = Enum.TextYAlignment.Center,
		wrap = false,
	})
	label.Size = UDim2.fromScale(1, 1)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	return frame
end

function UI.dim(parent)
	local frame = Instance.new("Frame")
	frame.Name = "DimOverlay"
	frame.BackgroundColor3 = Color3.fromRGB(4, 6, 12)
	frame.BackgroundTransparency = 0.62
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromScale(1, 1)
	frame.Parent = parent
	return frame
end

function UI.toast(parent, text)
	local label = UI.label(parent, {
		text = text,
		size = 16,
		color = Color3.fromRGB(255, 232, 176),
		align = Enum.TextXAlignment.Center,
		alignY = Enum.TextYAlignment.Bottom,
		wrap = true,
	})
	label.Position = UDim2.fromScale(0.5, 0.06)
	label.AnchorPoint = Vector2.new(0.5, 0)
	local tween = game:GetService("TweenService"):Create(
		label,
		TweenInfo.new(2.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ TextTransparency = 1 }
	)
	tween:Play()
	return label
end

return UI
]=],
	['ReplicatedStorage/Derby/Config'] = [=[--[[
	Дерби: Хорьки — общая конфигурация.
	Все баланс-числа собраны в одном месте, чтобы их было легко подстроить.
	Слева — "разрешение" трека, справа — экономика и состязания.

	Формулы симуляции (все значения "студёных" — единицы трека):
	  базовая скорость = Sim.BaseSpeed + speed * Sim.SpeedPerPoint
	  множитель рывка   = Sim.DashMultBase + power * Sim.DashMultPerPower
	  расход на рывок    = Sim.DashDrainBase - agility * Sim.DashDrainPerAgility
	  максимум          = Sim.StaminaMaxBase + stamina * Sim.StaminaMaxPerPoint
	  восстановление     = Sim.RegenBase + stamina * Sim.RegenPerStamina
	  штраф за "пражевание" = max(MinExhaustedMult,
	      ExhaustedPenaltyBase - spirit * ExhaustedPenaltyPerSpirit)
--]]

local Config = {
	Track = {
		SemiMajor = 150,
		SemiMinor = 90,
		Width = 16,
		Lanes = 3,
		Segments = 240,
	},

	Race = {
		TickRate = 30,          -- шаг симуляции (Гц)
		SnapshotRate = 20,      -- частота передачи состояния клиенту (Гц)
		CountdownSeconds = 3,
		EndDelay = 1.0,
	},

	Sim = {
		BaseSpeed = 13.5,
		SpeedPerPoint = 0.085,
		DashMultBase = 1.5,
		DashMultPerPower = 0.0018,
		DashDrainBase = 27,
		DashDrainPerAgility = 0.035,
		StaminaMaxBase = 40,
		StaminaMaxPerPoint = 0.6,
		RegenBase = 6,
		RegenPerStamina = 0.06,
		ExhaustedPenaltyBase = 0.9,
		ExhaustedPenaltyPerSpirit = 0.001,
		MinExhaustedMult = 0.82,
		ExhaustedRecoverAt = 30,
	},

	Economy = {
		StartTP = 15,
		XpPerRace = 10,
		XpPerLevel = 100,
		TrainingCost = 1,
		PlaceBonusXp = { [1] = 20, [2] = 12, [3] = 6 },
		PlaceBonusTP = { [1] = 2, [2] = 1, [3] = 1 },
	},

	DataStores = {
		Enabled = true,
		Name = "horse_derby_v1",
	},

	Stats = {
		Keys = { "speed", "stamina", "power", "agility", "spirit" },
		Max = 100,
	},

	AI = {
		-- Общий «средний» набор для конкурентов: персонажи отличаются
		-- визуально и навыком, но не получают преимущество из-за «сильной»
		-- базовой статистики.
		BaseStats = { speed = 33, stamina = 74, power = 55, agility = 55, spirit = 65 },
		Jitter = 6,
	},

	Races = {
		{ id = "sprint", name = "Спринт", laps = 1, opponents = 6, rating = 1, unlockLevel = 1 },
		{ id = "mile", name = "Милая дистанция", laps = 1, opponents = 7, rating = 2, unlockLevel = 2 },
		{ id = "distance", name = "Дистанция", laps = 1.5, opponents = 8, rating = 3, unlockLevel = 3 },
		{ id = "cup", name = "Кубок", laps = 2, opponents = 8, rating = 4, unlockLevel = 4 },
		{ id = "classic", name = "Классика", laps = 3, opponents = 8, rating = 5, unlockLevel = 5 },
	},
}

-- Периметр эллипса (приближение Рамануджана) — единица "длины дистанции".
local function ellipsePerimeter(a, b)
	return math.pi * (3 * (a + b) - math.sqrt((3 * a + b) * (a + 3 * b)))
end

Config.Track.Perimeter = ellipsePerimeter(Config.Track.SemiMajor, Config.Track.SemiMinor)

for _, race in ipairs(Config.Races) do
	race.distance = race.laps * Config.Track.Perimeter
end

return Config
]=],
	['ReplicatedStorage/Derby/Network'] = [=[--[[
	Дерби: Хорьки — RemoteEvents.
	На сервере модуль создаёт недостающие события (на клиенте — только находит
	уже существующие, потому что инсталлятор создаёт их заранее).
--]]

local Network = {}

local folder = script.Parent:FindFirstChild("Network")

local names = {
	"RequestState",
	"State",
	"Input",
	"Skill",
	"StartRace",
	"Train",
	"SelectCharacter",
	"BackToLobby",
	"Notice",
}

local function ensure()
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Network"
		folder.Parent = script.Parent
	end
	for _, name in ipairs(names) do
		if not folder:FindFirstChild(name) then
			local event = Instance.new("RemoteEvent")
			event.Name = name
			event.Parent = folder
		end
	end
end

if game:GetService("RunService"):IsServer() then
	ensure()
end

local function get(name)
	if folder then
		return folder:FindFirstChild(name)
	end
end

Network.ensure = ensure
Network.RequestState = get("RequestState")
Network.State = get("State")
Network.Input = get("Input")
Network.Skill = get("Skill")
Network.StartRace = get("StartRace")
Network.Train = get("Train")
Network.SelectCharacter = get("SelectCharacter")
Network.BackToLobby = get("BackToLobby")
Network.Notice = get("Notice")

return Network
]=],
	['ReplicatedStorage/Derby/Roster'] = [=[--[[
	Дерби: Хорьки — список персонажей и вспомогательные таблицы.
	Персонажи оригинальные: это авторская интерпретация жанра "лошадиные девушки",
	а не официальные персонажи франшизы. Поэтому игры не нужны чужие активы.
--]]

local Roster = {
	DefaultCharacter = "aigul",

	AiNames = {
		"Мария", "Лена", "Юля", "Анна", "Кира", "Света",
		"Таня", "Оля", "Дина", "Вера", "Рита", "Ася",
	},

	AiColors = {
		{ body = { 236, 230, 242 }, mane = { 148, 106, 176 }, accent = { 116, 84, 158 }, eye = { 42, 30, 58 } },
		{ body = { 242, 234, 222 }, mane = { 196, 142, 74 }, accent = { 176, 120, 44 }, eye = { 52, 36, 22 } },
		{ body = { 224, 234, 238 }, mane = { 96, 138, 176 }, accent = { 78, 118, 158 }, eye = { 26, 42, 60 } },
		{ body = { 244, 228, 232 }, mane = { 176, 108, 132 }, accent = { 158, 92, 112 }, eye = { 58, 34, 44 } },
		{ body = { 232, 236, 226 }, mane = { 128, 148, 92 }, accent = { 108, 126, 74 }, eye = { 40, 48, 34 } },
		{ body = { 240, 232, 214 }, mane = { 150, 112, 78 }, accent = { 126, 92, 62 }, eye = { 46, 36, 28 } },
	},

	-- Типы навыков и то, что они делают (для UI-подсказок).
	SkillTypes = {
		stamina_burst = {
			label = "Восстановление",
			description = "Мгновенно возвращает часть выносливости.",
		},
		start_burst = {
			label = "Рывок",
			description = "Временно повышает скорость. Идеален на старте.",
		},
		finish_burst = {
			label = "Финал",
			description = "Мощная ускоренная фаза. Лучше активировать после 55% дистанции.",
		},
	},

	Characters = {
		aigul = {
			id = "aigul",
			name = "Айгуль",
			tagline = "Универсал: берёт дистанцию ровно",
			unlock = 1,
			body = { 244, 236, 226 },
			mane = { 126, 74, 52 },
			accent = { 201, 162, 39 },
			eye = { 42, 30, 22 },
			stats = { speed = 55, stamina = 85, power = 55, agility = 55, spirit = 65 },
			skill = { id = "second_wind", name = "Второй ветер", type = "stamina_burst", cooldown = 110, value = 38 },
		},

		snezhnaya = {
			id = "snezhnaya",
			name = "Снежка",
			tagline = "Спортсмен-спринтер: ранний темп",
			unlock = 2,
			body = { 232, 238, 247 },
			mane = { 110, 143, 214 },
			accent = { 232, 193, 90 },
			eye = { 34, 48, 74 },
			stats = { speed = 88, stamina = 52, power = 72, agility = 78, spirit = 45 },
			skill = { id = "false_start", name = "Рваный старт", type = "start_burst", cooldown = 120, mult = 1.45, duration = 9 },
		},

		bronzovaya = {
			id = "bronzovaya",
			name = "Бронзовая",
			tagline = "Тягач: сильнее всех в финале",
			unlock = 4,
			body = { 232, 201, 160 },
			mane = { 169, 102, 47 },
			accent = { 122, 75, 42 },
			eye = { 58, 36, 21 },
			stats = { speed = 62, stamina = 78, power = 88, agility = 52, spirit = 72 },
			skill = { id = "final_gallop", name = "Финальный галоп", type = "finish_burst", cooldown = 120, mult = 1.55, duration = 11 },
		},
	},
}

return Roster
]=],
	['ServerScriptService/Derby/AI'] = [=[--[[
	Дерби: Хорьки — управление конкурентами.
	ИИ не "читает" нажатия игрока: у каждого конкурента свой ритм,
	настраиваемый параметром discipline (чем выше рейтинг гонки, тем аккуратнее).
--]]

local AI = {}

local function clamp(value, low, high)
	return math.max(low, math.min(high, value))
end

function AI.createConfig(rating)
	-- Чем выше рейтинг, тем реже конкурент тратит силы впустую.
	local discipline = 0.5 + rating * 0.06 + math.random() * 0.1 - 0.05
	return {
		discipline = clamp(discipline, 0.4, 0.95),
		reaction = 0.1 + math.random() * 0.08,
	}
end

function AI.think(racer, race, dt)
	local cfg = racer.aiCfg
	if not cfg or racer.finished then
		return
	end

	racer.aiTimer = (racer.aiTimer or 0) + dt
	if racer.aiTimer < cfg.reaction then
		return
	end
	racer.aiTimer = 0

	-- Навык: используем в подходящий момент.
	if not racer.skillUsed and racer.skillCd <= 0 and racer.skill then
		local kind = racer.skill.type
		local shouldUse = false
		if kind == "start_burst" then
			shouldUse = racer.progress < race.distance * 0.04
		elseif kind == "stamina_burst" then
			shouldUse = racer.stamina < racer.maxStamina * 0.38
		elseif kind == "finish_burst" then
			shouldUse = racer.progress > race.distance * 0.68
		end
		if shouldUse then
			race:useSkill(racer)
		end
	end

	-- Рывок: короткие всплески, пауза для восстановления.
	local ratio = racer.stamina / racer.maxStamina
	local want = false
	if ratio > 0.12 and not racer.exhausted then
		if racer.dash then
			local held = racer.dashTime or 0
			local maxHold = 2.4 + cfg.discipline * 1.4
			if ratio < 0.3 or held > maxHold then
				want = false
			else
				want = true
			end
		else
			local threshold = 0.42 + (1 - cfg.discipline) * 0.18
			if ratio > threshold and math.random() < cfg.discipline * 0.55 then
				want = true
				racer.dashTime = 0
			end
		end
	end
	racer.dashRequested = want
	if want then
		racer.dashTime = (racer.dashTime or 0) + 0.12
	end
end

return AI
]=],
	['ServerScriptService/Derby/Game'] = [=[--[[
	Дерби: Хорьки — серверный контроллер.
	Отвечает за лобби, тренировки, запуск гонок, расчёт наград и сохранение.
--]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Race = require(script.Parent.Race)
local Save = require(script.Parent.Save)

local Game = {}
Game.__index = Game

function Game.new(config, roster, network)
	local self = setmetatable({}, Game)
	self.config = config
	self.roster = roster
	self.network = network
	self.players = {}
	self.phase = "lobby"
	self.race = nil
	self.results = nil
	self.countdown = 0
	self.lastCountdownShown = nil
	self.snapshotAccumulator = 0
	self.save = Save.new(config, roster)
	self.heartbeat = nil
	return self
end

function Game:start()
	self.heartbeat = RunService.Heartbeat:Connect(function(dt)
		self:_tick(dt)
	end)

	Players.PlayerAdded:Connect(function(player)
		self:_onPlayerAdded(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		self:_onPlayerRemoved(player)
	end)

	self.network.RequestState.OnServerEvent:Connect(function(player)
		self:_sendState(self.players[player.UserId])
	end)
	self.network.Input.OnServerEvent:Connect(function(player, on)
		if self.phase ~= "racing" or not self.race then
			return
		end
		self.race:setDashFor(player, on and true)
	end)
	self.network.Skill.OnServerEvent:Connect(function(player, skillId)
		if self.phase ~= "racing" or not self.race then
			return
		end
		if self.race:trySkillFor(player, skillId) then
			self:_broadcastAll()
		end
	end)
	self.network.StartRace.OnServerEvent:Connect(function(player, raceId)
		self:_handleStartRace(player, raceId)
	end)
	self.network.Train.OnServerEvent:Connect(function(player, key)
		self:_handleTrain(player, key)
	end)
	self.network.SelectCharacter.OnServerEvent:Connect(function(player, id)
		self:_handleSelectCharacter(player, id)
	end)
	self.network.BackToLobby.OnServerEvent:Connect(function(player)
		self:_handleBackToLobby(player)
	end)
end

function Game:_tick(dt)
	dt = math.min(dt, 0.1)

	if self.phase == "countdown" then
		self.countdown = self.countdown - dt
		if self.countdown <= 0 then
			self.countdown = 0
			self.phase = "racing"
			if self.race then
				self.race:start()
			end
			self:_broadcastAll()
		else
			local shown = math.ceil(self.countdown)
			if shown ~= self.lastCountdownShown then
				self.lastCountdownShown = shown
				self:_broadcastAll()
			end
		end
	elseif self.phase == "racing" and self.race then
		self.race:update(dt)
		self.snapshotAccumulator = self.snapshotAccumulator + dt
		if self.snapshotAccumulator >= 1 / self.config.Race.SnapshotRate then
			self.snapshotAccumulator = 0
			self:_broadcastAll()
		end
	end
end

function Game:_onPlayerAdded(player)
	local record = self.save:load(player)
	self.players[player.UserId] = {
		player = player,
		record = record,
		notice = nil,
		lastSave = 0,
	}
	self:_sendState(self.players[player.UserId])
end

function Game:_onPlayerRemoved(player)
	local playerState = self.players[player.UserId]
	if not playerState then
		return
	end
	self.save:save(player, playerState.record)
	self.players[player.UserId] = nil

	if self.race then
		local removed = false
		for index = #self.race.racers, 1, -1 do
			if self.race.racers[index].player == player then
				table.remove(self.race.racers, index)
				removed = true
			end
		end
		if removed and self.phase == "racing" then
			self:_broadcastAll()
		end
	end
end

function Game:_save(playerState, force)
	local now = os.clock()
	if not force and now - (playerState.lastSave or 0) < 5 then
		return
	end
	playerState.lastSave = now
	self.save:save(playerState.player, playerState.record)
end

function Game:_notify(playerState, text)
	playerState.notice = text
	self:_sendState(playerState)
end

function Game:_buildPayload(playerState)
	local record = playerState.record
	local payload = {
		phase = self.phase,
		countdown = self.countdown,
		player = {
			level = record.level,
			xp = record.xp,
			tp = record.tp,
			selected = record.selected,
			characters = {},
		},
	}

	for id, slot in pairs(record.characters) do
		payload.player.characters[id] = {
			unlocked = slot.unlocked,
			stats = slot.stats,
		}
	end

	if self.race then
		payload.race = {
			id = self.race.def.id,
			name = self.race.def.name,
			laps = self.race.def.laps,
			rating = self.race.def.rating,
			distance = self.race.distance,
			racers = self.race:snapshot(),
		}
	else
		payload.race = nil
	end

	if self.results then
		local reward = self.results[playerState.player.UserId]
		if reward then
			payload.results = reward
		end
	end

	return payload
end

function Game:_sendState(playerState)
	if not playerState then
		return
	end
	self.network.State:FireClient(playerState.player, self:_buildPayload(playerState))
	playerState.notice = nil
end

function Game:_broadcastAll()
	for _, playerState in ipairs(self.players) do
		self:_sendState(playerState)
	end
end

function Game:_findRace(raceId)
	for _, race in ipairs(self.config.Races) do
		if race.id == raceId then
			return race
		end
	end
	return nil
end

function Game:_handleStartRace(player, raceId)
	local playerState = self.players[player.UserId]
	if not playerState then
		return
	end

	local def = self:_findRace(raceId)
	if not def then
		self:_notify(playerState, "Неизвестное состязание")
		return
	end

	local slot = playerState.record.characters[playerState.record.selected]
	if not slot or not slot.unlocked then
		self:_notify(playerState, "Сначала выберите спутницу")
		return
	end

	if playerState.record.level < def.unlockLevel then
		self:_notify(playerState, string.format(
			"Для этого состязания нужен уровень %d", def.unlockLevel))
		return
	end

	if self.phase == "racing" then
		self:_notify(playerState, "Гонка уже идёт")
		return
	end

	if self.phase == "countdown" and self.race and self.race.def.id == def.id then
		if self.race:hasPlayer(player) then
			self:_notify(playerState, "Вы уже в гонке")
			return
		end
		self.race:addPlayer(playerState)
		self:_broadcastAll()
		return
	end

	if self.phase == "countdown" then
		self:_notify(playerState, "В этом раунде — другое состязание")
		return
	end

	self:_beginRace(def, { playerState })
end

function Game:_beginRace(def, players)
	self.results = nil
	self.race = Race.new(self.config, self.roster, def, players, def.opponents)
	self.race.onFinish = function(race)
		self:_finishRace(race)
	end
	self.phase = "countdown"
	self.countdown = self.config.Race.CountdownSeconds
	self.lastCountdownShown = nil
	self.snapshotAccumulator = 0
	for _, playerState in ipairs(players) do
		playerState.notice = nil
	end
	self:_broadcastAll()
end

function Game:_finishRace(race)
	local ranking = race:ranking()
	local places = {}
	for _, entry in ipairs(ranking) do
		local racer = entry.racer
		if racer.player then
			places[racer.player.UserId] = { place = entry.place, time = racer.finishTime }
		end
	end

	self.results = {}
	for userId, finish in pairs(places) do
		local playerState = self.players[userId]
		if playerState then
			self.results[userId] = self:_award(playerState, finish, race)
		end
	end

	self.phase = "results"
	self.race = nil
	self:_broadcastAll()
end

function Game:_award(playerState, finish, race)
	local record = playerState.record
	local bonusXp = self.config.Economy.PlaceBonusXp[finish.place] or 0
	local bonusTp = self.config.Economy.PlaceBonusTP[finish.place] or 0
	local xpGain = self.config.Economy.XpPerRace + race.def.rating * 4 + bonusXp
	local tpGain = 1 + bonusTp
	local oldLevel = record.level

	record.xp = record.xp + xpGain
	record.tp = record.tp + tpGain
	record.level = 1 + math.floor(record.xp / self.config.Economy.XpPerLevel)

	local newlyUnlocked = {}
	for id, character in pairs(self.roster.Characters) do
		local slot = record.characters[id]
		if slot and not slot.unlocked and record.level >= character.unlock then
			slot.unlocked = true
			table.insert(newlyUnlocked, id)
		end
	end

	local best = record.bestTimes[race.def.id]
	if finish.time and (not best or finish.time < best) then
		record.bestTimes[race.def.id] = finish.time
	end

	self:_save(playerState, true)

	return {
		raceId = race.def.id,
		raceName = race.def.name,
		place = finish.place,
		time = finish.time,
		xp = xpGain,
		tp = tpGain,
		level = record.level,
		leveledUp = record.level > oldLevel,
		newlyUnlocked = newlyUnlocked,
		bestTime = record.bestTimes[race.def.id],
	}
end

function Game:_handleTrain(player, key)
	local playerState = self.players[player.UserId]
	if not playerState then
		return
	end
	if self.phase ~= "lobby" then
		self:_notify(playerState, "Тренировка доступна в лобби")
		return
	end

	local valid = false
	for _, candidate in ipairs(self.config.Stats.Keys) do
		if candidate == key then
			valid = true
		end
	end
	if not valid then
		return
	end

	local slot = playerState.record.characters[playerState.record.selected]
	if not slot then
		return
	end
	if playerState.record.tp < self.config.Economy.TrainingCost then
		self:_notify(playerState, "Недостаточно очков тренировки")
		return
	end
	if slot.stats[key] >= self.config.Stats.Max then
		self:_notify(playerState, "Эта статистика уже максимальная")
		return
	end

	playerState.record.tp = playerState.record.tp - self.config.Economy.TrainingCost
	slot.stats[key] = math.min(self.config.Stats.Max, slot.stats[key] + 1)
	self:_save(playerState, false)
	self:_sendState(playerState)
end

function Game:_handleSelectCharacter(player, id)
	local playerState = self.players[player.UserId]
	if not playerState then
		return
	end
	local slot = playerState.record.characters[id]
	if not slot or not slot.unlocked then
		self:_notify(playerState, "Этот персонаж ещё недоступен")
		return
	end
	playerState.record.selected = id
	self:_save(playerState, false)
	self:_sendState(playerState)
end

function Game:_handleBackToLobby(player)
	local playerState = self.players[player.UserId]
	if not playerState then
		return
	end
	if self.phase == "racing" or self.phase == "countdown" then
		self:_notify(playerState, "Нельзя выйти во время гонки")
		return
	end
	self.phase = "lobby"
	self.race = nil
	self.results = nil
	self:_broadcastAll()
end

return Game
]=],
	['ServerScriptService/Derby/Race'] = [=[--[[
	Дерби: Хорьки — симуляция гонки.
	Сервер единственный источник правды: позиция, выносливость и навыки
	разрешаются здесь же; клиент лишь отрисовывает принятые снимки.
--]]

local AI = require(script.Parent.AI)

local Race = {}
Race.__index = Race

local function clamp(value, low, high)
	return math.max(low, math.min(high, value))
end

local function makeStats(config, source, scale)
	local stats = {}
	for _, key in ipairs(config.Stats.Keys) do
		local value = source[key] or 40
		stats[key] = clamp(math.floor(value * (scale or 1)), 1, 100)
	end
	return stats
end

function Race.new(config, roster, def, players, aiCount)
	local self = setmetatable({}, Race)
	self.config = config
	self.roster = roster
	self.def = def
	self.racers = {}
	self.elapsed = 0
	self.finished = false
	self.endTimer = 0
	self.snapshotTimer = 0
	self.distance = def.distance
	self.onFinish = nil

	for _, playerState in ipairs(players) do
		local slot = playerState.record.characters[playerState.record.selected]
		local character = roster.Characters[playerState.record.selected]
		local stats = makeStats(config, slot.stats, 1)
		self:_addRacer({
			id = "p" .. playerState.player.UserId,
			name = playerState.player.DisplayName or playerState.player.Name,
			charId = character.id,
			color = character,
			stats = stats,
			skill = character.skill,
			player = playerState.player,
		})
	end

	for index = 1, aiCount do
		local pool = {}
		for _, character in pairs(roster.Characters) do
			table.insert(pool, character)
		end
		table.sort(pool, function(a, b)
			return a.id < b.id
		end)
		local character = pool[((index - 1) % #pool) + 1]
		local scale = 1 + 0.05 * (def.rating - 1)
		local stats = {}
		for _, key in ipairs(config.Stats.Keys) do
			local jitter = (math.random() * 2 - 1) * (config.AI and config.AI.Jitter or 0)
			stats[key] = clamp(math.floor(config.AI.BaseStats[key] * scale + jitter), 1, 100)
		end
		self:_addRacer({
			id = "ai" .. index,
			name = roster.AiNames[((index - 1) % #roster.AiNames) + 1],
			charId = character.id,
			color = character,
			stats = stats,
			skill = character.skill,
			ai = true,
			aiCfg = AI.createConfig(def.rating),
		})
	end

	self:_assignLanes()
	return self
end

function Race:_addRacer(data)
	local stats = data.stats
	local maxStamina = self.config.Sim.StaminaMaxBase
		+ stats.stamina * self.config.Sim.StaminaMaxPerPoint
	table.insert(self.racers, {
		id = data.id,
		name = data.name,
		charId = data.charId,
		color = data.color,
		stats = stats,
		skill = data.skill,
		player = data.player,
		progress = 0,
		stamina = maxStamina,
		maxStamina = maxStamina,
		dash = false,
		dashRequested = false,
		dashTime = 0,
		skillCd = 0,
		skillUsed = false,
		exhausted = false,
		buffMult = 1,
		buffTime = 0,
		finished = false,
		finishTime = nil,
		lane = 0,
		ai = data.ai == true,
		aiCfg = data.aiCfg,
		aiTimer = 0,
	})
end

function Race:_assignLanes()
	local order = {}
	for index = 1, #self.racers do
		order[index] = index
	end
	for index = #order, 2, -1 do
		local swap = math.random(index)
		order[index], order[swap] = order[swap], order[index]
	end
	for index, racer in ipairs(self.racers) do
		racer.lane = (order[index] - 1) % self.config.Track.Lanes
	end
end

function Race:start()
	self.elapsed = 0
	for _, racer in ipairs(self.racers) do
		if racer.ai and racer.skill and not racer.skillUsed and racer.skill.type == "start_burst" then
			self:useSkill(racer)
		end
	end
end

function Race:addPlayer(playerState)
	local slot = playerState.record.characters[playerState.record.selected]
	local character = self.roster.Characters[playerState.record.selected]
	self:_addRacer({
		id = "p" .. playerState.player.UserId,
		name = playerState.player.DisplayName or playerState.player.Name,
		charId = character.id,
		color = character,
		stats = makeStats(self.config, slot.stats, 1),
		skill = character.skill,
		player = playerState.player,
	})
	self:_assignLanes()
end

function Race:_stepRacer(racer, dt)
	local stats = racer.stats
	local baseSpeed = self.config.Sim.BaseSpeed + stats.speed * self.config.Sim.SpeedPerPoint
	local multiplier = 1

	local drain = self.config.Sim.DashDrainBase - stats.agility * self.config.Sim.DashDrainPerAgility
	if racer.ai then
		-- Конкуренты чуть менее экономно расходуют силы: так гонка остаётся честной.
		drain = drain * 1.06
	end
	if racer.dashRequested and racer.stamina > 0 then
		racer.dash = true
		racer.stamina = racer.stamina - drain * dt
		multiplier = multiplier * (self.config.Sim.DashMultBase + stats.power * self.config.Sim.DashMultPerPower)
	else
		racer.dash = false
		local regen = self.config.Sim.RegenBase + stats.stamina * self.config.Sim.RegenPerStamina
		racer.stamina = math.min(racer.maxStamina, racer.stamina + regen * dt)
	end

	if racer.stamina <= 0 then
		racer.stamina = 0
		racer.exhausted = true
	elseif racer.stamina >= self.config.Sim.ExhaustedRecoverAt then
		racer.exhausted = false
	end

	if racer.exhausted and racer.stamina < self.config.Sim.ExhaustedRecoverAt then
		local penalty = self.config.Sim.ExhaustedPenaltyBase
			- stats.spirit * self.config.Sim.ExhaustedPenaltyPerSpirit
		multiplier = multiplier * math.max(self.config.Sim.MinExhaustedMult, penalty)
	end

	if racer.buffTime > 0 then
		racer.buffTime = racer.buffTime - dt
		if racer.buffTime > 0 then
			multiplier = multiplier * racer.buffMult
		end
	end

	racer.skillCd = math.max(0, racer.skillCd - dt)
	racer.progress = racer.progress + baseSpeed * multiplier * dt

	if racer.progress >= self.distance then
		racer.progress = self.distance
		if not racer.finished then
			racer.finished = true
			racer.finishTime = self.elapsed
		end
	end
end

function Race:update(dt)
	if self.finished then
		self.endTimer = self.endTimer + dt
		return
	end

	self.elapsed = self.elapsed + dt

	for _, racer in ipairs(self.racers) do
		if racer.ai and not racer.finished then
			AI.think(racer, self, dt)
		end
	end

	local furthest = 0
	for _, racer in ipairs(self.racers) do
		if not racer.finished then
			self:_stepRacer(racer, dt)
			if racer.progress > furthest then
				furthest = racer.progress
			end
		end
	end

	if furthest >= self.distance then
		self:_finish()
	end
end

function Race:_finish()
	self.finished = true
	self.endTimer = 0
	if self.onFinish then
		self.onFinish(self)
	end
end

function Race:ranking()
	local entries = {}
	for _, racer in ipairs(self.racers) do
		table.insert(entries, {
			racer = racer,
			finished = racer.finished,
			progress = racer.progress,
			time = racer.finishTime,
		})
	end
	table.sort(entries, function(a, b)
		if a.finished ~= b.finished then
			return a.finished
		end
		if a.finished then
			return (a.time or 0) < (b.time or 0)
		end
		return a.progress > b.progress
	end)
	for index, entry in ipairs(entries) do
		entry.place = index
	end
	return entries
end

function Race:useSkill(racer)
	local skill = racer and racer.skill
	if not skill or racer.skillUsed or racer.skillCd > 0 or racer.finished then
		return false
	end
	if skill.type == "finish_burst" and racer.progress < self.distance * 0.55 then
		return false
	end

	if skill.type == "stamina_burst" then
		racer.stamina = math.min(racer.maxStamina, racer.stamina + skill.value)
	elseif skill.type == "start_burst" or skill.type == "finish_burst" then
		racer.buffMult = skill.mult or 1.45
		racer.buffTime = skill.duration or 9
	else
		return false
	end

	racer.skillUsed = true
	local scale = math.max(0.7, 1 - racer.stats.spirit * 0.0015)
	racer.skillCd = skill.cooldown * scale
	return true
end

function Race:hasPlayer(player)
	for _, racer in ipairs(self.racers) do
		if racer.player == player then
			return true
		end
	end
	return false
end

function Race:setDashFor(player, on)
	for _, racer in ipairs(self.racers) do
		if racer.player == player and not racer.finished then
			racer.dashRequested = on and racer.stamina > 0
			return true
		end
	end
	return false
end

function Race:trySkillFor(player, skillId)
	for _, racer in ipairs(self.racers) do
		if racer.player == player then
			if skillId and racer.skill and racer.skill.id ~= skillId then
				return false
			end
			return self:useSkill(racer)
		end
	end
	return false
end

function Race:snapshot()
	local ranking = self:ranking()
	local places = {}
	for _, entry in ipairs(ranking) do
		places[entry.racer.id] = entry.place
	end
	local snapshot = {}
	for _, racer in ipairs(self.racers) do
		table.insert(snapshot, {
			id = racer.id,
			name = racer.name,
			charId = racer.charId,
			lane = racer.lane,
			progress = racer.progress,
			stamina = racer.stamina,
			maxStamina = racer.maxStamina,
			dash = racer.dash,
			skillCd = racer.skillCd,
			skillUsed = racer.skillUsed,
			finished = racer.finished,
			place = places[racer.id],
			ai = racer.ai,
		})
	end
	return snapshot
end

return Race
]=],
	['ServerScriptService/Derby/Save'] = [=[--[[
	Дерби: Хорьки — сохранение прогресса.
	Используется DataStore; если он недоступен (например, в обычном Play в Studio),
	прогресс просто живёт до конца сессии — игра не ломается.
--]]

local Save = {}
Save.__index = Save

local function clampNumber(value, low, high, fallback)
	if type(value) ~= "number" or value ~= value then
		return fallback
	end
	return math.max(low, math.min(high, value))
end

function Save.new(config, roster)
	local self = setmetatable({}, Save)
	self.config = config
	self.roster = roster
	self.store = nil

	if config.DataStores.Enabled then
		local ok, store = pcall(function()
			return game:GetService("DataStoreService"):GetDataStore(config.DataStores.Name)
		end)
		if ok and store then
			self.store = store
		end
	end
	return self
end

function Save:defaultRecord()
	local record = {
		xp = 0,
		tp = self.config.Economy.StartTP,
		level = 1,
		selected = self.roster.DefaultCharacter,
		characters = {},
		bestTimes = {},
	}
	for id, character in pairs(self.roster.Characters) do
		local stats = {}
		for _, key in ipairs(self.config.Stats.Keys) do
			stats[key] = character.stats[key]
		end
		record.characters[id] = {
			unlocked = 1 >= character.unlock,
			stats = stats,
		}
	end
	return record
end

function Save:load(player)
	local record = self:defaultRecord()
	if not self.store then
		return record
	end

	local key = "u" .. player.UserId
	local ok, data = pcall(function()
		return self.store:GetAsync(key)
	end)
	if not ok or type(data) ~= "table" then
		return record
	end

	record.xp = clampNumber(data.xp, 0, 1e9, 0)
	record.tp = clampNumber(data.tp, 0, 1e6, record.tp)
	record.level = 1 + math.floor(record.xp / self.config.Economy.XpPerLevel)

	if type(data.bestTimes) == "table" then
		record.bestTimes = {}
		for raceId, value in pairs(data.bestTimes) do
			if type(raceId) == "string" and type(value) == "number" then
				record.bestTimes[raceId] = value
			end
		end
	end

	if type(data.selected) == "string" and self.roster.Characters[data.selected] then
		record.selected = data.selected
	end

	for id, character in pairs(self.roster.Characters) do
		local slot = record.characters[id]
		local saved = data.characters and data.characters[id]
		if type(saved) == "table" then
			slot.unlocked = slot.unlocked or saved.unlocked == true
			if type(saved.stats) == "table" then
				for _, key in ipairs(self.config.Stats.Keys) do
					slot.stats[key] = clampNumber(
						saved.stats[key], 1, self.config.Stats.Max, slot.stats[key])
				end
			end
		end
		slot.unlocked = slot.unlocked or record.level >= character.unlock
	end

	local selected = record.characters[record.selected]
	if not selected or not selected.unlocked then
		record.selected = self.roster.DefaultCharacter
	end
	return record
end

function Save:save(player, record)
	if not self.store then
		return
	end

	local key = "u" .. player.UserId
	local snapshot = {
		xp = record.xp,
		tp = record.tp,
		selected = record.selected,
		characters = {},
		bestTimes = record.bestTimes or {},
	}
	for id, slot in pairs(record.characters) do
		snapshot.characters[id] = {
			unlocked = slot.unlocked,
			stats = slot.stats,
		}
	end

	pcall(function()
		self.store:UpdateAsync(key, function(_previous)
			return snapshot
		end)
	end)
end

return Save
]=],
}

local SCRIPTS = {
	['ServerScriptService/Derby/Main'] = { class = 'Script', source = [=[--[[
	Дерби: Хорьки — точка входа сервера.
	Модуль Network создаёт RemoteEvents, Game запускает симуляцию.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local derbyFolder = ReplicatedStorage:WaitForChild("Derby")
local Network = require(derbyFolder:WaitForChild("Network"))
local Config = require(derbyFolder:WaitForChild("Config"))
local Roster = require(derbyFolder:WaitForChild("Roster"))
local Game = require(ServerScriptService:WaitForChild("Derby"):WaitForChild("Game"))

Network.ensure()

local controller = Game.new(Config, Roster, Network)
controller:start()

print(string.format("[Derby] Сервер запущен: %d состязаний в расписании",
	#Config.Races))
]=] },
	['StarterPlayer/StarterPlayerScripts/Derby/Client'] = { class = 'LocalScript', source = [=[--[[
	Дерби: Хорьки — клиентский контроллер.
	Сервер — единственный источник правды; здесь только отрисовка,
	интерполяция снимков, камера и обработка ввода.
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local derby = ReplicatedStorage:WaitForChild("Derby")
local clientFolder = derby:WaitForChild("Client")
local Network = require(derby:WaitForChild("Network"))
local Config = require(derby:WaitForChild("Config"))
local Roster = require(derby:WaitForChild("Roster"))
local UI = require(clientFolder:WaitForChild("UI"))
local Screens = require(clientFolder:WaitForChild("Screens"))
local RacerView = require(clientFolder:WaitForChild("RacerView"))
local TrackPath = require(clientFolder:WaitForChild("TrackPath"))

local player = Players.LocalPlayer
UI.init()

local path = TrackPath.new(Config)
local camera = workspace.CurrentCamera
local savedCamera = nil
local savedFov = nil

local state = { phase = "lobby", race = nil, results = nil, player = nil }
local playerInfo = nil
local localRacer = nil
local localId = nil
local raceDistance = 0
local screens = {}
local views = {}
local animTime = 0
local lastCountdown = nil

local character = player.Character or player.CharacterAdded:Wait()
local hiddenParts = {}
local characterHidden = false

local uiRoot = Instance.new("ScreenGui")
uiRoot.Name = "DerbyUI"
uiRoot.ResetOnSpawn = false
uiRoot.Parent = player:WaitForChild("PlayerGui")

local function findLocalRacer(racers)
	if not racers then
		return nil
	end
	for _, racer in ipairs(racers) do
		if racer.id == localId then
			return racer
		end
	end
	return nil
end

local function clearViews()
	for _, entry in pairs(views) do
		entry.view:destroy()
	end
	views = {}
	animTime = 0
end

local function ensureViews(racers)
	for _, racer in ipairs(racers) do
		if not views[racer.id] then
			local view = RacerView.new(racer.charId, Roster, racer.name)
			view:place(path:positionAt(racer.progress, path:laneOffset(racer.lane)))
			views[racer.id] = {
				view = view,
				current = racer.progress,
				target = racer.progress,
				info = racer,
			}
		end
		local entry = views[racer.id]
		entry.target = racer.progress
		entry.info = racer
	end
	for id, entry in pairs(views) do
		local found = false
		for _, racer in ipairs(racers) do
			if racer.id == id then
				found = true
				break
			end
		end
		if not found then
			entry.view:destroy()
			views[id] = nil
		end
	end
end

local function updateSkillHud(racer)
	if not screens.hud or not racer or not racer.charId then
		return
	end
	local characterData = Roster.Characters[racer.charId]
	local skill = characterData and characterData.skill
	if not skill then
		return
	end
	local slot = playerInfo and playerInfo.characters and playerInfo.characters[racer.charId]
	local stats = slot and slot.stats
	local scale = 1
	if stats then
		scale = math.max(0.7, 1 - stats.spirit * 0.0015)
	end
	local maxCooldown = skill.cooldown * scale
	local ratio = 0
	if maxCooldown > 0 then
		ratio = math.max(0, racer.skillCd or 0) / maxCooldown
	end
	local disabled = racer.skillUsed == true or ratio > 0
	if skill.type == "finish_burst" and racer.progress < raceDistance * 0.55 then
		disabled = true
	end
	screens.hud:setSkill(skill.name, ratio, racer.skillCd or 0, disabled)
end

local function hideCharacter()
	if characterHidden or not character then
		return
	end
	characterHidden = true
	hiddenParts = {}
	for _, object in ipairs(character:GetDescendants()) do
		if object:IsA("BasePart") then
			table.insert(hiddenParts, { object, object.LocalTransparency })
			object.LocalTransparency = 1
		end
	end
end

local function showCharacter()
	if not characterHidden then
		return
	end
	characterHidden = false
	for _, entry in ipairs(hiddenParts) do
		entry[1].LocalTransparency = entry[2]
	end
	hiddenParts = {}
end

local function restoreCamera()
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = savedFov or 70
	if savedCamera then
		camera.CFrame = savedCamera
		savedCamera = nil
	end
	savedFov = nil
end

local function updateCamera(dt, intensity)
	local entry = views[localId]
	if not entry or not entry.info then
		return
	end
	local frame = path:positionAt(entry.current, path:laneOffset(entry.info.lane))
	local forward = frame.LookVector
	local desired = frame.Position + forward * -26 + Vector3.new(0, 11, 0)
	local lookAt = frame.Position + forward * 10 + Vector3.new(0, 7, 0)
	local current = camera.CFrame.Position
	local nextPosition = current + (desired - current) * math.min(1, dt * 5)
	camera.CFrame = CFrame.new(nextPosition, lookAt)
	local dashKick = localRacer and localRacer.dash and 7 or 0
	camera.FieldOfView = math.lerp(camera.FieldOfView, 60 + math.min(12, intensity * 6) - dashKick, dt * 2)
end

local function dash(on)
	if state.phase ~= "racing" then
		return
	end
	Network.Input:FireServer(on)
	if screens.hud then
		screens.hud:setPressed(on == true)
	end
end

local function useSkill()
	if state.phase ~= "racing" or not localRacer then
		return
	end
	local characterData = Roster.Characters[localRacer.charId]
	local skill = characterData and characterData.skill
	if not skill then
		return
	end
	if localRacer.skillUsed or localRacer.skillCd > 0 then
		return
	end
	if skill.type == "finish_burst" and localRacer.progress < raceDistance * 0.55 then
		return
	end
	Network.Skill:FireServer(skill.id)
end

local function pointerOver(object, position)
	if not object then
		return false
	end
	local point = position or UserInputService.MousePosition
	for _, candidate in ipairs(GuiService:GetGuiObjectsAtPosition(point.X, point.Y)) do
		if candidate == object or candidate:IsDescendantOf(object) or object:IsDescendantOf(candidate) then
			return true
		end
	end
	return false
end

local function openTraining()
	screens.training = Screens.Training(uiRoot, {
		player = playerInfo,
		onTrain = function(key)
			Network.Train:FireServer(key)
		end,
		onClose = function()
			if screens.training then
				screens.training:destroy()
				screens.training = nil
			end
		end,
	})
end

local function applyState(payload)
	local previousPhase = state.phase
	if payload.notice and payload.notice ~= "" then
		UI.toast(uiRoot, payload.notice)
	end
	state = payload
	playerInfo = payload.player
	localId = "p" .. player.UserId

	if payload.phase == "lobby" or (payload.phase == "results" and not payload.results) then
		if screens.hud then
			screens.hud:destroy()
			screens.hud = nil
		end
		clearViews()
		if screens.results then
			screens.results:destroy()
			screens.results = nil
		end
		if screens.training then
			screens.training:destroy()
			screens.training = nil
		end
		if screens.lobby then
			screens.lobby:destroy()
		end
		screens.lobby = Screens.Lobby(uiRoot, {
			player = payload.player,
			onSelect = function(id)
				Network.SelectCharacter:FireServer(id)
			end,
			onTrain = function()
				openTraining()
			end,
			onStart = function(raceId)
				Network.StartRace:FireServer(raceId)
			end,
		})
		showCharacter()
		restoreCamera()
		lastCountdown = nil
		return
	end

	if payload.phase == "countdown" or payload.phase == "racing" then
		if previousPhase == "results" or previousPhase == "lobby" then
			clearViews()
		end
		hideCharacter()
		if not screens.hud then
			screens.hud = Screens.HUD(uiRoot, {})
			screens.hud.skillButton.MouseButton1Click:Connect(function()
				useSkill()
			end)
		end
		ensureViews(payload.race.racers)
		local racer = findLocalRacer(payload.race.racers)
		localRacer = racer
		raceDistance = payload.race.distance or raceDistance

		if racer then
			screens.hud:setPlace(racer.place, #payload.race.racers)
			screens.hud:setStamina(racer.stamina / racer.maxStamina)
			updateSkillHud(racer)
			screens.hud:setProgress(1 - (raceDistance - racer.progress) / raceDistance)
		end

		if payload.phase == "countdown" then
			local number = math.ceil(payload.countdown or 0)
			if number ~= lastCountdown then
				lastCountdown = number
				screens.hud:showCountdown(tostring(number))
			end
		else
			if lastCountdown ~= 0 then
				lastCountdown = 0
				screens.hud:showCountdown("ПОГОНЯ!")
				screens.hud.flash("ПОГОНЯ!")
			end
		end

		if not savedCamera then
			savedCamera = camera.CFrame
			savedFov = camera.FieldOfView
			camera.CameraType = Enum.CameraType.Scriptable
		end
		return
	end

	if payload.phase == "results" and payload.results then
		if screens.hud then
			screens.hud:hideCountdown()
			screens.hud:setDashing(false)
			screens.hud:flash("ФИНИШ!")
		end
		if screens.results then
			screens.results:destroy()
		end
		local result = payload.results
		screens.results = Screens.Results(uiRoot, {
			results = result,
			onAgain = function()
				Network.StartRace:FireServer(result.raceId)
			end,
			onLobby = function()
				Network.BackToLobby:FireServer()
			end,
		})
		restoreCamera()
		showCharacter()
	end
end

local function onCharacterAdded(newCharacter)
	character = newCharacter
	hideCharacter()
end

player.CharacterAdded:Connect(onCharacterAdded)

Network.State.OnClientEvent:Connect(applyState)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.KeyCode == Enum.KeyCode.Space then
		dash(true)
	elseif input.KeyCode == Enum.KeyCode.E then
		useSkill()
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		if pointerOver(screens.hud and screens.hud.dashButton, input.Position) then
			dash(true)
		elseif pointerOver(screens.hud and screens.hud.skillButton, input.Position) then
			useSkill()
		end
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.Space then
		dash(false)
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dash(false)
	end
end)

RunService.RenderStepped:Connect(function(dt)
	dt = math.min(dt, 0.05)
	local race = state.race
	local active = (state.phase == "countdown" or state.phase == "racing") and race
	if not active then
		return
	end

	local intensity = 0
	for id, entry in pairs(views) do
		local info = entry.info
		if info then
			local difference = entry.target - entry.current
			entry.current = entry.current + difference * math.min(1, dt * 12)
			if math.abs(difference) < 0.05 then
				entry.current = entry.target
			end
			local localIntensity = 0.35 + math.min(1.4, math.abs(difference) / 0.12)
			entry.view:animate(animTime, localIntensity, info.dash == true)
			entry.view:place(path:positionAt(entry.current, path:laneOffset(info.lane)))
			if id == localId then
				intensity = math.max(intensity, localIntensity)
			end
		end
	end
	animTime = animTime + dt * (1 + intensity * 1.5)

	if screens.hud and localRacer then
		screens.hud:setStamina(localRacer.stamina / localRacer.maxStamina)
		screens.hud:setProgress(1 - (raceDistance - localRacer.progress) / raceDistance)
		screens.hud:setDashing(localRacer.dash == true)
		updateSkillHud(localRacer)
	end
	updateCamera(dt, intensity)
end)

Network.RequestState:FireServer()
]=] },
}

removePath("ServerScriptService/Derby")
removePath("ReplicatedStorage/Derby")
removePath("StarterPlayer/StarterPlayerScripts/Derby")
removePath("Workspace/Derby")

local serverFolder = ensureFolder("ServerScriptService/Derby")
local sharedFolder = ensureFolder("ReplicatedStorage/Derby")
local clientFolder = ensureFolder("ReplicatedStorage/Derby/Client")
local playerScriptsFolder = ensureFolder("StarterPlayer/StarterPlayerScripts/Derby")
local networkFolder = ensureFolder("ReplicatedStorage/Derby/Network")

for path, source in pairs(MODULES) do
	writeSource(path, "ModuleScript", source)
end

for path, entry in pairs(SCRIPTS) do
	writeSource(path, entry.class, entry.source)
end

for _, name in ipairs({
	"RequestState",
	"State",
	"Input",
	"Skill",
	"StartRace",
	"Train",
	"SelectCharacter",
	"BackToLobby",
	"Notice",
}) do
	if not networkFolder:FindFirstChild(name) then
		local event = Instance.new("RemoteEvent")
		event.Name = name
		event.Parent = networkFolder
	end
end

local placeFolder = ensureFolder("Workspace/Derby")
buildStadium(placeFolder)

WORKSPACE.StreamingEnabled = false

local moduleCount = 0
for _ in pairs(MODULES) do
	moduleCount = moduleCount + 1
end
local scriptCount = 0
for _ in pairs(SCRIPTS) do
	scriptCount = scriptCount + 1
end

print("[Derby] Установка завершена.")
print(string.format("  • модули: %d, сценарии: %d", moduleCount, scriptCount))
print("  • проверьте папку Workspace → Derby (трек и трибуны)")
print("  • нажмите Play (F5), чтобы войти в игру")
