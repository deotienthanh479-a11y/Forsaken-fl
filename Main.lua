-- File: main.lua (tối ưu đồ họa nhẹ, có nút bật/tắt cho Mobile)
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local lp = Players.LocalPlayer
local gui = lp:WaitForChild("PlayerGui")

-- Tránh tạo trùng nút nếu chạy lệnh nhiều lần
if gui:FindFirstChild("LowGfxBtnGui") then
	gui.LowGfxBtnGui:Destroy()
end

local isLow = false
local saved = {
	Shadows = Lighting.GlobalShadows,
	Diffuse = Lighting.EnvironmentDiffuseScale,
	Specular = Lighting.EnvironmentSpecularScale,
	Effects = {},
	Parts = {},
	Particles = {},
	Decals = {},
}

local sg = Instance.new("ScreenGui")
sg.Name = "LowGfxBtnGui"
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.Parent = gui

local btn = Instance.new("TextButton")
btn.Size = UDim2.new(0, 74, 0, 32)
btn.Position = UDim2.new(1, -86, 0, 12)
btn.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
btn.BackgroundTransparency = 0.2
btn.TextColor3 = Color3.new(1, 1, 1)
btn.TextScaled = true
btn.Font = Enum.Font.GothamBold
btn.Text = "GFX: CAO"
btn.Parent = sg

local c = Instance.new("UICorner")
c.CornerRadius = UDim.new(0, 8)
c.Parent = btn

local function keepEffect(obj)
	local n = string.lower(obj.Name)
	return string.find(n, "warning") or string.find(n, "hitbox") or string.find(n, "indicator")
end

local function applyObj(obj, low)
	if obj:IsA("BasePart") then
		if low then
			if saved.Parts[obj] == nil then saved.Parts[obj] = obj.CastShadow end
			obj.CastShadow = false
		elseif saved.Parts[obj] ~= nil then
			obj.CastShadow = saved.Parts[obj]
		end
	elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam")
		or obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles") then
		if keepEffect(obj) then return end
		if low then
			if saved.Particles[obj] == nil then saved.Particles[obj] = obj.Enabled end
			obj.Enabled = false
		elseif saved.Particles[obj] ~= nil then
			obj.Enabled = saved.Particles[obj]
		end
	elseif obj:IsA("Decal") or obj:IsA("Texture") then
		if obj.Name == "face" then return end
		if low then
			if saved.Decals[obj] == nil then saved.Decals[obj] = obj.Transparency end
			if obj.Transparency < 1 then obj.Transparency = 0.85 end
		elseif saved.Decals[obj] ~= nil then
			obj.Transparency = saved.Decals[obj]
		end
	end
end

local function setLow(low)
	if low then
		Lighting.GlobalShadows = false
		Lighting.EnvironmentDiffuseScale = 0
		Lighting.EnvironmentSpecularScale = 0
		for _, v in ipairs(Lighting:GetChildren()) do
			if v:IsA("PostEffect") or v:IsA("Atmosphere") or v:IsA("Clouds") then
				if saved.Effects[v] == nil then saved.Effects[v] = v.Enabled end
				v.Enabled = false
			end
		end
	else
		Lighting.GlobalShadows = saved.Shadows
		Lighting.EnvironmentDiffuseScale = saved.Diffuse
		Lighting.EnvironmentSpecularScale = saved.Specular
		for v, old in pairs(saved.Effects) do
			if v and v.Parent then v.Enabled = old end
		end
	end

	local t = Workspace:FindFirstChildOfClass("Terrain")
	if t then
		t.WaterWaveSize = low and 0 or 0.15
		t.WaterWaveSpeed = low and 0 or 10
		t.WaterReflectance = low and 0 or 1
		pcall(function() t.Decoration = not low end)
	end

	for _, obj in ipairs(Workspace:GetDescendants()) do
		applyObj(obj, low)
	end

	btn.Text = low and "GFX: THẤP" or "GFX: CAO"
	btn.BackgroundColor3 = low and Color3.fromRGB(40, 140, 75) or Color3.fromRGB(30, 30, 35)
end

Workspace.DescendantAdded:Connect(function(obj)
	if isLow then task.defer(applyObj, obj, true) end
end)

btn.MouseButton1Click:Connect(function()
	isLow = not isLow
	setLow(isLow)
end)
