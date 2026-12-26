-- Main.lua - Forsaken Lite GFX (Mobile / Low-end)
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local lp = Players.LocalPlayer
local gui = lp:WaitForChild("PlayerGui")

if gui:FindFirstChild("ForsakenLiteGui") then
	gui.ForsakenLiteGui:Destroy()
end

local isLow = false
local conns = {}
local saved = {
	Shadows = Lighting.GlobalShadows,
	Diffuse = Lighting.EnvironmentDiffuseScale,
	Specular = Lighting.EnvironmentSpecularScale,
	Effects = {},
	Parts = {},
	VFX = {},
	Lights = {},
	Highlights = {},
	Decals = {},
}

-- UI nhỏ gọn cho Mobile
local sg = Instance.new("ScreenGui")
sg.Name = "ForsakenLiteGui"
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.Parent = gui

local btn = Instance.new("TextButton")
btn.Size = UDim2.new(0, 96, 0, 34)
btn.Position = UDim2.new(1, -108, 0, 12)
btn.BackgroundColor3 = Color3.fromRGB(28, 30, 36)
btn.BackgroundTransparency = 0.15
btn.TextColor3 = Color3.new(1, 1, 1)
btn.TextScaled = true
btn.Font = Enum.Font.GothamBold
btn.Text = "LITE: OFF"
btn.Parent = sg
Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

-- Từ khóa GIỮ LẠI (tránh mất chỉ báo sống còn)
local KEEP_KEYWORDS = { "hitbox", "warning", "danger", "indicator", "terror", "redzone" }
-- Từ khóa XÓA MẠNH (hiệu ứng chiêu / stalker / aura trang trí)
local DROP_KEYWORDS = { "stalker", "slash", "afterimage", "ghost", "trail", "shockwave", "ring", "flare", "spark", "blood", "mist", "fog", "vignette" }

local function matchAny(name, list)
	local s = string.lower(name)
	for _, k in ipairs(list) do
		if string.find(s, k, 1, true) then
			return true
		end
	end
	return false
end

local function isKeepObject(obj)
	if matchAny(obj.Name, KEEP_KEYWORDS) then
		return true
	end
	if obj.Parent and matchAny(obj.Parent.Name, KEEP_KEYWORDS) then
		return true
	end
	return false
end

local function stopSkillAnimations(char)
	if not char or char == lp.Character then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator then return end

	for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
		local animName = string.lower(track.Name)
		-- Chỉ dừng các track có vẻ là chiêu/stalker/intro, giữ chuyển động di chuyển cơ bản
		if matchAny(animName, DROP_KEYWORDS) or string.find(animName, "ability", 1, true) or string.find(animName, "skill", 1, true) then
			pcall(function()
				track:Stop(0)
			end)
		end
	end
end

local function applyObj(obj, low)
	if isKeepObject(obj) then return end

	if obj:IsA("BasePart") then
		if low then
			if saved.Parts[obj] == nil then
				saved.Parts[obj] = { obj.CastShadow, obj.Material }
			end
			obj.CastShadow = false
			-- Xóa part hiệu ứng tạm thời (ring/shockwave/afterimage) nếu nằm trong Workspace
			if obj.Anchored and obj.CanCollide == false and matchAny(obj.Name, DROP_KEYWORDS) then
				obj.Transparency = 1
			end
		else
			local prev = saved.Parts[obj]
			if prev and obj.Parent then
				obj.CastShadow = prev[1]
				obj.Material = prev[2]
			end
		end

	elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam")
		or obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles") then
		if low then
			if saved.VFX[obj] == nil then
				saved.VFX[obj] = { obj.Enabled, obj.Parent }
			end
			obj.Enabled = false
			if matchAny(obj.Name, DROP_KEYWORDS) then
				pcall(function() obj.Rate = 0 end)
			end
		else
			local prev = saved.VFX[obj]
			if prev and prev[2] and prev[2].Parent then
				obj.Enabled = prev[1]
			end
		end

	elseif obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight") then
		if low then
			if saved.Lights[obj] == nil then saved.Lights[obj] = obj.Enabled end
			obj.Enabled = false
		elseif saved.Lights[obj] ~= nil and obj.Parent then
			obj.Enabled = saved.Lights[obj]
		end

	elseif obj:IsA("Highlight") then
		-- Giữ highlight của chính mình hoặc mục tiêu quan trọng; tắt highlight trang trí
		if obj:IsDescendantOf(lp.Character or script) then return end
		if low then
			if saved.Highlights[obj] == nil then saved.Highlights[obj] = obj.Enabled end
			if matchAny(obj.Name, DROP_KEYWORDS) then
				obj.Enabled = false
			end
		elseif saved.Highlights[obj] ~= nil and obj.Parent then
			obj.Enabled = saved.Highlights[obj]
		end

	elseif obj:IsA("Decal") or obj:IsA("Texture") then
		if obj.Name == "face" then return end
		if low then
			if saved.Decals[obj] == nil then saved.Decals[obj] = obj.Transparency end
			if obj.Transparency < 1 then obj.Transparency = 0.9 end
		elseif saved.Decals[obj] ~= nil and obj.Parent then
			obj.Transparency = saved.Decals[obj]
		end
	end
end

local function clearConnections()
	for _, c in ipairs(conns) do
		if c.Connected then c:Disconnect() end
	end
	table.clear(conns)
end

local function hookCharacters()
	local function watchChar(char)
		if not char or char == lp.Character then return end
		task.defer(function()
			if not isLow then return end
			stopSkillAnimations(char)
			for _, d in ipairs(char:GetDescendants()) do
				applyObj(d, true)
			end
		end)
		table.insert(conns, char.DescendantAdded:Connect(function(d)
			if isLow then
				task.defer(applyObj, d, true)
			end
		end))
	end

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= lp then
			if plr.Character then watchChar(plr.Character) end
			table.insert(conns, plr.CharacterAdded:Connect(watchChar))
		end
	end
	table.insert(conns, Players.PlayerAdded:Connect(function(plr)
		if plr ~= lp then
			table.insert(conns, plr.CharacterAdded:Connect(watchChar))
		end
	end))
end

local function setLow(low)
	clearConnections()

	if low then
		Lighting.GlobalShadows = false
		Lighting.EnvironmentDiffuseScale = 0
		Lighting.EnvironmentSpecularScale = 0
		for _, child in ipairs(Lighting:GetChildren()) do
			if child:IsA("PostEffect") or child:IsA("Atmosphere") or child:IsA("Clouds") then
				if saved.Effects[child] == nil then saved.Effects[child] = child.Enabled end
				child.Enabled = false
			end
		end
	else
		Lighting.GlobalShadows = saved.Shadows
		Lighting.EnvironmentDiffuseScale = saved.Diffuse
		Lighting.EnvironmentSpecularScale = saved.Specular
		for child, old in pairs(saved.Effects) do
			if child and child.Parent then child.Enabled = old end
		end
	end

	local terrain = Workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		terrain.WaterWaveSize = low and 0 or 0.15
		terrain.WaterWaveSpeed = low and 0 or 10
		terrain.WaterReflectance = low and 0 or 1
		pcall(function() terrain.Decoration = not low end)
	end

	for _, obj in ipairs(Workspace:GetDescendants()) do
		applyObj(obj, low)
	end

	if low then
		hookCharacters()
		table.insert(conns, Workspace.DescendantAdded:Connect(function(obj)
			if not isLow then return end
			task.defer(applyObj, obj, true)
			if obj:IsA("Model") and obj:FindFirstChildOfClass("Humanoid") then
				stopSkillAnimations(obj)
			end
		end))

		-- Quét định kỳ nhẹ để cắt anim chiêu của killer/survivor đang cast
		task.spawn(function()
			while isLow do
				for _, plr in ipairs(Players:GetPlayers()) do
					if plr ~= lp and plr.Character then
						stopSkillAnimations(plr.Character)
					end
				end
				task.wait(0.6)
			end
		end)
	end

	btn.Text = low and "LITE: ON" or "LITE: OFF"
	btn.BackgroundColor3 = low and Color3.fromRGB(38, 138, 78) or Color3.fromRGB(28, 30, 36)
end

btn.MouseButton1Click:Connect(function()
	isLow = not isLow
	setLow(isLow)
end)

-- Tự động bật ngay khi chạy nếu muốn (bỏ comment 2 dòng dưới)
-- isLow = true
-- setLow(true)
