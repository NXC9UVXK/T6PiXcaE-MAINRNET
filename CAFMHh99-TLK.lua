--// ============================================================
--// RO-NETRIUM (English) + Plutonium ports
--// Ports: Multi Kill Auras, No Cooldown (Plutonium), Skybox,
--//        Custom Skin (all tools), Hitbox Pickaxe
--// New: Auto Chase, Kill All (Stealer Health - StopSign), Auto Shoot Musket,
--//      Auto Heal (Stealer Method), Hitbox Knife + Auto Throw Knife, More Skins
--// V5: Kill All noclip ON/OFF, STAT panel = built-in Quick Bar style,
--//      Guide tab (all info), skip unkillable target (auto switch)
--// All features wrapped in do...end scopes (no local-limit issues)
--// ============================================================
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

--// LOAD LIBRARY (V5.10.0)
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/NXC9UVXK/LEKz4VKd-BASERNET/refs/heads/main/jyoVHJa8-Library.luau"))()
Library.ToggleKey = Enum.KeyCode.K

--// WINDOW + TAGS
local Window = (Library.SafeCreateWindow or Library.CreateWindow)(Library, {
	Title = "Ro-Netrium",
	Subtitle = "Powered by Zaycapcay & Zeutron",
	Tags = {
		{Text = "RNET-A15", Icon = "flame", Color = Color3.fromRGB(255, 0, 0), TextColor = Color3.fromRGB(0, 0, 0)},
		{Text = "TLK PRISON", Icon = "shield", Color = Color3.fromRGB(46, 230, 110), TextColor = Color3.fromRGB(0, 0, 0)},
	},
	InfoTab = true,
	InfoTabName = "Dashboard",
	ToolsTab = true,
	ThemeTab = true,
	InterfaceTab = true,
	SaveLoad = true,
	QuickBar = true,
	NetStatsBar = true,
	ConfirmTitle = "Close ZETHUB",
	ConfirmSubtitle = "Close the interface? Unsaved changes will be lost.",
})
if not Window then return end

local function Notify(title, content, duration, image)
	Library:Notify({Title = title, Content = content, Duration = duration or 5, Image = image or "info"})
end

-- // [1b] DEFAULT THEME = BLOOD MOON
pcall(function() Library:SetTheme("Inferno") end)
pcall(function()
    local tp = Library._elements and Library._elements["RoNet_ThemePreset"]
    if tp and tp.Object and tp.Object.Set then tp.Object:Set("Inferno") end
    local rb = Library._elements and Library._elements["RoNet_Rainbow"]
    if rb and rb.Object and rb.Object.Set then rb.Object:Set(false) end
end)

Notify("Maintenance", "Download Assets, Please Wait......", 10, "download")

--// Bypass Anti-cheat (boot)
loadstring(game:HttpGet("https://raw.githubusercontent.com/NXC9UVXK/fJoKiecq-LOCALRNET/refs/heads/main/mecCbdQx-bypass.lua"))()
task.wait(1)
loadstring(game:HttpGet("https://raw.githubusercontent.com/c00lhaxOFFICAL/GrayScriptsAntiCheatRemoverV2LITE/refs/heads/main/GrayGrayGray"))()
task.wait(10)
Notify("Maintenance", "Download Assets Successfully!", 5, "check")
task.wait(1)

--// ============================================================
--// MULTI-DROPDOWN ELEMENT (Ro-netrium only has single dropdown)
--// Builds a real multi-select dropdown inside a tab container.
--// ============================================================
local function resolveTabContainer(tab)
	local keys = {"Content", "Container", "Elements", "ContentFrame", "TabContent", "ScrollingFrame", "Frame", "Holder"}
	for _, k in ipairs(keys) do
		local v = tab[k]
		if typeof(v) == "Instance" and (v:IsA("ScrollingFrame") or v:IsA("Frame")) then
			return v
		end
	end
	local best = nil
	for _, v in pairs(tab) do
		if typeof(v) == "Instance" and (v:IsA("ScrollingFrame") or v:IsA("Frame")) then
			if v:FindFirstChildOfClass("UIListLayout") then
				if v:IsA("ScrollingFrame") then return v end
				best = best or v
			end
		end
	end
	return best
end

local function CreateMultiDropdown(tab, cfg)
	cfg = cfg or {}
	local options = cfg.Options or {}
	local selected = {}
	for _, v in ipairs(cfg.Default or {}) do selected[v] = true end

	local container = resolveTabContainer(tab)
	local holder = Instance.new("Frame")
	holder.Name = "MultiDropdown_" .. tostring(cfg.Name or "Multi")
	holder.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
	holder.BorderSizePixel = 0
	holder.ClipsDescendants = true
	holder.Size = UDim2.new(1, 0, 0, 40)
	local hc = Instance.new("UICorner") hc.CornerRadius = UDim.new(0, 8) hc.Parent = holder
	local hs = Instance.new("UIStroke") hs.Color = Color3.fromRGB(50, 50, 60) hs.Thickness = 1 hs.Parent = holder

	local header = Instance.new("TextButton")
	header.Size = UDim2.new(1, 0, 0, 40)
	header.BackgroundTransparency = 1
	header.Text = ""
	header.AutoButtonColor = false
	header.Parent = holder

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(0.5, -12, 1, 0)
	title.Position = UDim2.new(0, 12, 0, 0)
	title.BackgroundTransparency = 1
	title.Text = tostring(cfg.Name or "Multi Dropdown")
	title.TextColor3 = Color3.fromRGB(235, 235, 240)
	title.TextSize = 13
	title.Font = Enum.Font.GothamMedium
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = header

	local value = Instance.new("TextLabel")
	value.Size = UDim2.new(0.5, -30, 1, 0)
	value.Position = UDim2.new(0.5, 0, 0, 0)
	value.BackgroundTransparency = 1
	value.TextColor3 = Color3.fromRGB(160, 160, 175)
	value.TextSize = 12
	value.Font = Enum.Font.Gotham
	value.TextXAlignment = Enum.TextXAlignment.Right
	value.TextTruncate = Enum.TextTruncate.AtEnd
	value.Parent = header

	local arrow = Instance.new("TextLabel")
	arrow.Size = UDim2.new(0, 18, 0, 18)
	arrow.Position = UDim2.new(1, -24, 0, 11)
	arrow.BackgroundTransparency = 1
	arrow.Text = "›"
	arrow.TextColor3 = Color3.fromRGB(160, 160, 175)
	arrow.TextSize = 16
	arrow.Font = Enum.Font.GothamBold
	arrow.Rotation = 90
	arrow.Parent = header

	local list = Instance.new("Frame")
	list.Size = UDim2.new(1, -12, 0, 0)
	list.Position = UDim2.new(0, 6, 0, 42)
	list.BackgroundTransparency = 1
	list.ClipsDescendants = true
	list.Parent = holder
	local ll = Instance.new("UIListLayout")
	ll.SortOrder = Enum.SortOrder.LayoutOrder
	ll.Padding = UDim.new(0, 2)
	ll.Parent = list

	local rows = {}
	local function getList()
		local out = {}
		for _, opt in ipairs(options) do
			if selected[opt] then table.insert(out, opt) end
		end
		return out
	end
	local function refreshHeader()
		local l = getList()
		if #l == 0 then
			value.Text = cfg.Placeholder or "None selected"
		else
			value.Text = (#l == 1) and l[1] or (#l .. " selected")
		end
	end
	local function fire()
		if cfg.Callback then task.spawn(cfg.Callback, getList()) end
	end
	local function buildRows()
		for _, c in ipairs(list:GetChildren()) do
			if c:IsA("TextButton") then c:Destroy() end
		end
		rows = {}
		for _, opt in ipairs(options) do
			local row = Instance.new("TextButton")
			row.Size = UDim2.new(1, 0, 0, 26)
			row.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
			row.BackgroundTransparency = 0.4
			row.BorderSizePixel = 0
			row.AutoButtonColor = false
			row.TextColor3 = Color3.fromRGB(210, 210, 220)
			row.TextSize = 12
			row.Font = Enum.Font.Gotham
			row.TextXAlignment = Enum.TextXAlignment.Left
			row.Parent = list
			local rc = Instance.new("UICorner") rc.CornerRadius = UDim.new(0, 5) rc.Parent = row
			local rp = Instance.new("UIPadding") rp.PaddingLeft = UDim.new(0, 8) rp.Parent = row
			local function paint()
				row.Text = (selected[opt] and "  [✓] " or "  [  ] ") .. opt
				row.TextColor3 = selected[opt] and Color3.fromRGB(120, 220, 160) or Color3.fromRGB(210, 210, 220)
			end
			paint()
			row.MouseButton1Click:Connect(function()
				selected[opt] = not selected[opt]
				paint()
				refreshHeader()
				fire()
			end)
			table.insert(rows, row)
		end
	end
	buildRows()
	refreshHeader()

	local open = false
	local function setOpen(state)
		open = state
		local listH = open and (#options * 28 + 4) or 0
		local totalH = open and (42 + listH + 6) or 40
		TweenService:Create(holder, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Size = UDim2.new(1, 0, 0, totalH)}):Play()
		TweenService:Create(list, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Size = UDim2.new(1, -12, 0, listH)}):Play()
		TweenService:Create(arrow, TweenInfo.new(0.2, Enum.EasingStyle.Quint), {Rotation = open and -90 or 90}):Play()
	end
	header.MouseButton1Click:Connect(function() setOpen(not open) end)

	if container then
		holder.Parent = container
	else
		-- Fallback: floating panel if tab container cannot be resolved
		local sg = Instance.new("ScreenGui")
		sg.Name = "RNET_MultiDropdown"
		sg.ResetOnSpawn = false
		pcall(function() sg.Parent = game:GetService("CoreGui") end)
		if not sg.Parent then sg.Parent = LocalPlayer:WaitForChild("PlayerGui") end
		holder.Parent = sg
		holder.Size = UDim2.new(0, 260, 0, 40)
		holder.Position = UDim2.new(0.5, -130, 0.4, 0)
	end

	return {
		Get = getList,
		Refresh = function(newOpts)
			options = newOpts or {}
			buildRows()
			refreshHeader()
			if open then setOpen(true) end
		end,
		Set = function(newList)
			selected = {}
			for _, v in ipairs(newList or {}) do selected[v] = true end
			buildRows()
			refreshHeader()
			fire()
		end,
	}
end

--// TABS
local MainTab = Window:CreateTab("Attack", "swords")
local Buff = Window:CreateTab("Buffer & Modifier", "gauge")
local Bypass = Window:CreateTab("Anti Cheat Bypass", "shield-alert")
local Team = Window:CreateTab("Team & Esp", "users")
local Other = Window:CreateTab("Scripts & Teleport", "wrench")
local Target = Window:CreateTab("Target & Player", "crosshair")
local Guide = Window:CreateTab("Guide", "book-open")

--// ==========================================================
--// GUIDE TAB (all info paragraphs, condensed, gathered here)
--// ==========================================================
Guide:CreateSection("Attack")
Guide:CreateParagraph({Title = "Main Script", Icon = "info", Content = "Kill Aura, Stealer Health (V2) & Auto Heal are working now.\nOne Hit keybind (F) is in the Target & Player tab."})
Guide:CreateParagraph({Title = "Kill All (Stealer Health)", Icon = "skull", Content = "Glides straight to the nearest player and attacks with the Stealer Health (StopSign) method until dead, then moves to the next player. Noclip is ON the whole time Kill All is active (passes through walls) and turns OFF when Kill All is disabled.\nNeeds StopSign in Backpack - checked before running: if missing, Kill All will not run + notification.\nIf the target's health doesn't drop, the target is SKIPPED and Kill All immediately switches to another player (skipped targets are retried after 45 seconds).\nThe KILL ALL STAT panel (built-in Quick Bar style) shows Player / Distance / Health / Status live; drag the header to move it, click it to collapse."})
Guide:CreateParagraph({Title = "Kill Auras (Multi-Select)", Icon = "info", Content = "Pick one or more auras, then enable the toggle. The matching tool must be equipped."})
Guide:CreateSection("Warnings")
Guide:CreateParagraph({Title = "Tool Spam", Icon = "shield-alert", Content = "Don't spam your tool / use auto click - can get banned!"})
Guide:CreateParagraph({Title = "Anti Cheat", Icon = "shield-alert", Content = "Some anti cheats are not bypassed properly, so be careful."})
Guide:CreateParagraph({Title = "Teleport Conflicts", Icon = "info", Content = "If you use an Anti TP / WalkSpeed script you can't use Click TP and other TPs."})
Guide:CreateSection("Buffer & Modifier")
Guide:CreateParagraph({Title = "WalkSpeed / JumpPower", Icon = "info", Content = "Several Anti Cheat Bypass types exist (just choose one):\n- Cframe & Randomization Method = recommended\n- Hookmethod = not recommended"})
Guide:CreateSection("Scripts & Teleport")
Guide:CreateParagraph({Title = "Script Tool", Icon = "info", Content = "All the listed scripts support this game."})
Guide:CreateParagraph({Title = "Teleporter", Icon = "info", Content = "Make sure your character is on the ground (hovering = you die to the anti-fly detection).\nTeleport duration to reach the destination is 7 seconds."})
Guide:CreateSection("Target & Player")
Guide:CreateParagraph({Title = "Choose Target", Icon = "info", Content = "Choose your target (ESP only, does not include teleport), use teleport to reach them, then kill with the keybind or auto kill toggle. Refresh the username target if a new player joins.\nOne Hit needs more weapons: 3-5 weapons for one-hit kills."})
Guide:CreateParagraph({Title = "Musket Auto Shoot", Icon = "info", Content = "Pick a target + press Execute: ESP appears on the target player (auto shoot prioritizes this target).\nHold the Musket and make sure it is in shoot/fire mode, then enable Auto Shoot - it fires automatically at the target (or the nearest enemy) within the set range. Auto reload included."})
Guide:CreateParagraph({Title = "Auto Chase", Icon = "info", Content = "Detects the nearest player; if they are inside the trigger range it teleports you right behind them (facing their back).\nKeep the distances small - teleport too far and the anti-cheat returns you to your old position."})

--// ==========================================================
--// ATTACK TAB
--// ==========================================================
MainTab:CreateSection("Main Script Toggle")

--// ---------- KILL AURA V1 (separate scope) ----------
do
	local SUPPORTED_TOOLS = {
		"Pickaxe", "Axe", "PoliceBaton", "Shovel", "Pipe", "Knife",
		"Crowbar", "Bat", "Musket", "StopSign", "Screwdriver",
		"Pliers", "Handsaw", "Hammer", "Fist",
	}
	local TOOL_LOOKUP = {}
	for _, name in ipairs(SUPPORTED_TOOLS) do TOOL_LOOKUP[name:lower()] = true end

	local MAX_DISTANCE = 14.4
	local BASE_CD = 0.29
	local ATTACK_SPEED = BASE_CD / 1.30
	local SMOOTH_OFFSET = 0.3
	local RANDOM_DELAY = {0.02, 0.08}

	local auraEnabled = false
	_G.UniversalAura = false
	local currentEquippedToolName = ""
	local lastAttackTime = 0
	local attackCount = 0
	local killCount = 0

	local CombatEvent = nil
	task.spawn(function()
		pcall(function() CombatEvent = ReplicatedStorage:WaitForChild("Combat", 10) end)
	end)

	local function updateToolState(char)
		if not char then return end
		local equippedItem = nil
		for _, child in ipairs(char:GetChildren()) do
			if (child:IsA("Tool") or child:IsA("Model")) and TOOL_LOOKUP[child.Name:lower()] then
				equippedItem = child
				break
			end
		end
		currentEquippedToolName = equippedItem and equippedItem.Name or ""
	end

	LocalPlayer.CharacterAdded:Connect(function(char)
		if Library._destroyed then return end
		currentEquippedToolName = ""
		task.defer(function() updateToolState(char) end)
		char.ChildAdded:Connect(function()
			if Library._destroyed then return end
			task.defer(function() updateToolState(char) end)
		end)
		char.ChildRemoved:Connect(function()
			if Library._destroyed then return end
			task.defer(function() updateToolState(char) end)
		end)
	end)
	if LocalPlayer.Character then
		task.defer(function() updateToolState(LocalPlayer.Character) end)
	end

	MainTab:CreateToggle({
		Name = "Kill Aura (Nearest & Beta)",
		Default = false,
		Flag = "UniversalKillAura",
		Icon = "swords",
		Callback = function(Value)
			auraEnabled = Value
			_G.UniversalAura = Value
			Notify("Information alert", Value and "Kill Aura: ON" or "Kill Aura: OFF", 6, Value and "radio" or "x")
		end,
	})

	task.spawn(function()
		while true do
			task.wait(ATTACK_SPEED + math.random(RANDOM_DELAY[1] * 100, RANDOM_DELAY[2] * 100) / 100)
			if Library._destroyed then return end

			local MyChar = LocalPlayer.Character
			local MyHRP = MyChar and MyChar:FindFirstChild("HumanoidRootPart")

			local currentWeapon = nil
			if MyChar then
				for _, child in ipairs(MyChar:GetChildren()) do
					if (child:IsA("Tool") or child:IsA("Model")) and TOOL_LOOKUP[child.Name:lower()] then
						currentWeapon = child
						break
					end
				end
			end

			if not auraEnabled or not currentWeapon or not MyChar or not MyHRP or not CombatEvent then
				continue
			end

			local now = tick()
			if now - lastAttackTime < 0.25 then
				attackCount += 1
				if attackCount > 4 then
					task.wait(0.5)
					attackCount = 0
					continue
				end
			else
				attackCount = 1
			end
			lastAttackTime = now

			local closestTarget = nil
			local closestScore = math.huge
			for _, player in ipairs(Players:GetPlayers()) do
				if player ~= LocalPlayer and player.Character then
					local TargetChar = player.Character
					local TargetTorso = TargetChar:FindFirstChild("Torso") or TargetChar:FindFirstChild("HumanoidRootPart")
					local TargetHumanoid = TargetChar:FindFirstChildOfClass("Humanoid")
					if TargetTorso and TargetHumanoid and TargetHumanoid.Health > 0 then
						local distance = (MyHRP.Position - TargetTorso.Position).Magnitude
						if distance <= MAX_DISTANCE then
							local score = distance + (TargetHumanoid.Health / TargetHumanoid.MaxHealth) * 5
							if score < closestScore then
								closestScore = score
								closestTarget = {char = TargetChar, torso = TargetTorso, humanoid = TargetHumanoid, distance = distance}
							end
						end
					end
				end
			end

			if closestTarget then
				local initialHealth = closestTarget.humanoid.Health
				pcall(function()
					local TargetTorso = closestTarget.torso
					local randomOffset = Vector3.new(math.random(-10, 10) / 50, 0, math.random(-10, 10) / 50)
					local attackPos = TargetTorso.Position - (TargetTorso.CFrame.LookVector * SMOOTH_OFFSET) + randomOffset
					local originalCFrame = MyHRP.CFrame
					local targetLook = CFrame.new(attackPos, TargetTorso.Position)
					MyHRP.CFrame = originalCFrame:Lerp(targetLook, 1)
					CombatEvent:FireServer(MyChar, TargetTorso, currentWeapon)
					MyHRP.CFrame = MyHRP.CFrame:Lerp(originalCFrame, 1)
					MyHRP.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
					MyHRP.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
					task.delay(0.1, function()
						if closestTarget.humanoid and closestTarget.humanoid.Health <= 0 and initialHealth > 0 then
							killCount += 1
						end
					end)
				end)
			end
		end
	end)
end

--// ---------- STEALER HEALTH / KILL AURA V2 (separate scope) ----------
-- Stealer Health (StopSign) + TOOL EQUIP BLACKLIST (CLICK UNEQUIP METHOD)
do
	local SUPPORTED_TOOLS = {"StopSign"}
	local TOOL_LOOKUP = {}
	for _, name in ipairs(SUPPORTED_TOOLS) do TOOL_LOOKUP[name:lower()] = true end

	--// ===== BLACKLIST TOOLS (hanya ini yang di-unequip; Food/Other tetap bebas) =====
	local TOOL_BLACKLIST_NAMES = {
		"Pickaxe", "Axe", "PoliceBaton", "Shovel", "Pipe", "Knife", "Crowbar",
		"Bat", "Musket", "StopSign", "AK-47", "SprayPaint", "Taser",
		"Screwdriver", "Pliers", "Handsaw", "Hammer", "Fist",
	}
	local TOOL_BLACKLIST = {}
	for _, name in ipairs(TOOL_BLACKLIST_NAMES) do
		TOOL_BLACKLIST[name:lower()] = true
	end

	local MAX_DISTANCE = 14.4
	local BASE_CD = 0.29
	local ATTACK_SPEED = BASE_CD / 1.30
	local SMOOTH_OFFSET = 0.3
	local RANDOM_DELAY = {0.02, 0.08}

	--// ===== CONFIG CLICK UNEQUIP =====
	local UNEQUIP_DELAY = 0.35  -- delay tunggu kotak biru / equip ke-register
	local UNEQUIP_RETRY = 3     -- ulang klik jika masih equipped
	local CLICK_HOLD    = 0.03  -- durasi tekan tombol
	local AFTER_CLICK   = 0.15  -- jeda setelah klik sebelum cek status

	local VirtualInputManager = game:GetService("VirtualInputManager")

	--// tombol hotbar klasik: slot 1-9 = One..Nine, slot 10 = Zero
	local SLOT_KEYS = {
		Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three,
		Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six,
		Enum.KeyCode.Seven, Enum.KeyCode.Eight, Enum.KeyCode.Nine,
		Enum.KeyCode.Zero,
	}

	_G.UniversalAura2 = false
	local lastAttackTime = 0
	local attackCount = 0
	local killCount = 0

	--// ===== EQUIP GUARD SYSTEM (CLICK METHOD) =====
	local guardConnections = {}
	local charChildConn = nil
	local backpackConn = nil
	local lastWarnTime = 0
	local WARN_COOLDOWN = 2 --// anti-spam notify (detik)

	local slotMap = setmetatable({}, {__mode = "k"})   -- [tool] = nomor slot
	local nextSlot = 1
	local unequipping = setmetatable({}, {__mode = "k"}) -- anti dobel proses

	local function warnEquip(toolName, success)
		local now = tick()
		if now - lastWarnTime < WARN_COOLDOWN then return end
		lastWarnTime = now
		if success then
			Notify("Stealer Health", ("Protection: %s removed, equip tool causes can get kick from server!"):format(toolName or "Tool"), 6, "x")
		else
			Notify("Stealer Health", ("Unequip %s failed! Manually release now!"):format(toolName or "Tool"), 6, "x")
		end
	end

	--// Track urutan slot hotbar (tool yang equipped tetap pegang slotnya)
	local function hookBackpack()
		if backpackConn then
			pcall(function() backpackConn:Disconnect() end)
			backpackConn = nil
		end
		local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
		if not bp then return end
		slotMap = setmetatable({}, {__mode = "k"})
		nextSlot = 1
		for _, child in ipairs(bp:GetChildren()) do
			if child:IsA("Tool") then
				slotMap[child] = nextSlot
				nextSlot += 1
			end
		end
		backpackConn = bp.ChildAdded:Connect(function(child)
			if child:IsA("Tool") and not slotMap[child] then
				slotMap[child] = nextSlot
				nextSlot += 1
			end
		end)
	end

	--// METHOD INTI: klik 1x tombol slot (kotak biru) => toggle unequip native
	local function clickUnequipOnce(tool)
		local slot = slotMap[tool]
		local key = slot and SLOT_KEYS[slot]
		if not key then return false end
		pcall(function()
			VirtualInputManager:SendKeyEvent(true, key, false, game)
			task.wait(CLICK_HOLD)
			VirtualInputManager:SendKeyEvent(false, key, false, game)
		end)
		return true
	end

	local function forceUnequip(tool)
		if not tool or not tool:IsA("Tool") then return end
		if not TOOL_BLACKLIST[tool.Name:lower()] then return end
		local char = LocalPlayer.Character
		if not char or tool.Parent ~= char then return end
		if unequipping[tool] then return end
		unequipping[tool] = true

		task.spawn(function()
			-- 1. DELAY: tunggu equip / kotak biru muncul & ke-register server
			task.wait(UNEQUIP_DELAY)

			for _ = 1, UNEQUIP_RETRY do
				local c = LocalPlayer.Character
				if not c or tool.Parent ~= c then break end

				-- 2. KLIK 1x slot hotbar tool (sama seperti klik manual di kotak biru)
				clickUnequipOnce(tool)
				task.wait(AFTER_CLICK)
				if tool.Parent ~= c then break end

				-- 3. FALLBACK: API native yang dipanggil core saat slot biru diklik
				local hum = c:FindFirstChildOfClass("Humanoid")
				if hum then pcall(function() hum:UnequipTools() end) end
				task.wait(AFTER_CLICK)
				if tool.Parent ~= c then break end
			end

			unequipping[tool] = nil

			-- 4. NOTIFICATION setelah proses selesai
			local c = LocalPlayer.Character
			if not c or tool.Parent ~= c then
				warnEquip(tool.Name, true)
			else
				warnEquip(tool.Name, false)
			end
		end)
	end

	local function sweepEquipped()
		local char = LocalPlayer.Character
		if not char then return end
		for _, child in ipairs(char:GetChildren()) do
			if child:IsA("Tool") and TOOL_BLACKLIST[child.Name:lower()] then
				forceUnequip(child)
			end
		end
	end

	local function stopGuard()
		if charChildConn then
			pcall(function() charChildConn:Disconnect() end)
			charChildConn = nil
		end
		if backpackConn then
			pcall(function() backpackConn:Disconnect() end)
			backpackConn = nil
		end
		for _, c in ipairs(guardConnections) do
			pcall(function() c:Disconnect() end)
		end
		guardConnections = {}
	end

	local function hookCharacter(char)
		if charChildConn then
			pcall(function() charChildConn:Disconnect() end)
			charChildConn = nil
		end
		if not char then return end
		hookBackpack() --// refresh nomor slot tiap respawn
		charChildConn = char.ChildAdded:Connect(function(child)
			if not _G.UniversalAura then return end
			if child:IsA("Tool") and TOOL_BLACKLIST[child.Name:lower()] then
				task.defer(function()
					if _G.UniversalAura2 then
						forceUnequip(child)
					end
				end)
			end
		end)
	end

	local function startGuard()
		stopGuard()
		hookCharacter(LocalPlayer.Character)
		local ca = LocalPlayer.CharacterAdded:Connect(function(char)
			task.wait(0.1)
			hookCharacter(char)
			if _G.UniversalAura then sweepEquipped() end
		end)
		table.insert(guardConnections, ca)
		sweepEquipped() --// langsung unequip tool yang sedang dipegang saat toggle ON
	end

	local function findAnyWeapon(character)
		if not character then return nil end
		for _, child in ipairs(character:GetChildren()) do
			if child:IsA("Tool") or child:IsA("Model") then
				if TOOL_LOOKUP[child.Name:lower()] then return child end
			end
		end
		local backpack = LocalPlayer:FindFirstChild("Backpack")
		if backpack then
			for _, child in ipairs(backpack:GetChildren()) do
				if child:IsA("Tool") and TOOL_LOOKUP[child.Name:lower()] then return child end
			end
		end
		return nil
	end

	local CombatEvent = nil
	task.spawn(function()
		pcall(function() CombatEvent = ReplicatedStorage:WaitForChild("Combat", 10) end)
	end)

	task.spawn(function()
		while true do
			task.wait(ATTACK_SPEED + math.random(RANDOM_DELAY[1] * 100, RANDOM_DELAY[2] * 100) / 100)
			if Library._destroyed then
				stopGuard()
				return
			end
			if not _G.UniversalAura2 then continue end

			sweepEquipped() --// jaga-jaga kalau ada tool lolos dari ChildAdded

			local MyChar = LocalPlayer.Character
			local MyWeapon = findAnyWeapon(MyChar)
			local MyHRP = MyChar and MyChar:FindFirstChild("HumanoidRootPart")
			if not (MyChar and MyWeapon and MyHRP and CombatEvent) then continue end

			local now = tick()
			if now - lastAttackTime < 0.25 then
				attackCount += 1
				if attackCount > 4 then
					task.wait(0.5)
					attackCount = 0
					continue
				end
			else
				attackCount = 1
			end
			lastAttackTime = now

			local closestTarget = nil
			local closestScore = math.huge
			for _, player in ipairs(Players:GetPlayers()) do
				if player ~= LocalPlayer and player.Character then
					local TargetChar = player.Character
					local TargetTorso = TargetChar:FindFirstChild("Torso") or TargetChar:FindFirstChild("HumanoidRootPart")
					local TargetHumanoid = TargetChar:FindFirstChildOfClass("Humanoid")
					if TargetTorso and TargetHumanoid and TargetHumanoid.Health > 0 then
						local distance = (MyHRP.Position - TargetTorso.Position).Magnitude
						if distance <= MAX_DISTANCE then
							local score = distance + (TargetHumanoid.Health / TargetHumanoid.MaxHealth) * 5
							if score < closestScore then
								closestScore = score
								closestTarget = {char = TargetChar, torso = TargetTorso, humanoid = TargetHumanoid, distance = distance}
							end
						end
					end
				end
			end

			if closestTarget then
				local initialHealth = closestTarget.humanoid.Health
				pcall(function()
					local TargetTorso = closestTarget.torso
					local randomOffset = Vector3.new(math.random(-10, 10) / 50, 0, math.random(-10, 10) / 50)
					local attackPos = TargetTorso.Position - (TargetTorso.CFrame.LookVector * SMOOTH_OFFSET) + randomOffset
					local originalCFrame = MyHRP.CFrame
					local targetLook = CFrame.new(attackPos, TargetTorso.Position)
					MyHRP.CFrame = originalCFrame:Lerp(targetLook, 1)
					CombatEvent:FireServer(MyChar, TargetTorso, MyWeapon)
					MyHRP.CFrame = MyHRP.CFrame:Lerp(originalCFrame, 1)
					MyHRP.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
					MyHRP.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
					task.delay(0.1, function()
						if closestTarget.humanoid and closestTarget.humanoid.Health <= 0 and initialHealth > 0 then
							killCount += 1
						end
					end)
				end)
			end
		end
	end)

	MainTab:CreateToggle({
		Name = "Stealer Health (StopSign)",
		Default = false,
		Flag = "StealerHealthV2",
		Icon = "heart",
		Tooltip = "Need StopSign for Stealer Health to works",
		Callback = function(Value)
			_G.UniversalAura2 = Value
			if Value then
				startGuard()
			else
				stopGuard()
			end
			Notify("Information alert", Value and "Stealer Health V2: ON" or "Stealer Health V2: OFF", 6, Value and "heart" or "x")
		end,
	})
end

--// ---------- KILL ALL (STEALER HEALTH - STOPSIGN) (separate scope) ----------
--// Langsung glide ke player terdekat (TANPA turun ke bawah tanah), lalu
--// serang pakai method Stealer Health (StopSign) sampai player mati, lanjut
--// ke player berikutnya. Butuh StopSign di Backpack (dicek SEBELUM kill all
--// dijalankan; kalau tidak ada, kill all tidak jalan + notifikasi).
--// Kalau darah target tidak berkurang -> target di-SKIP dan langsung ganti
--// ke player lain (target yang di-skip dicoba lagi setelah 45 detik).
--// NOCLIP: aktif selama Kill All ON (bisa nembus tembok), otomatis OFF
--// (collision kembali normal) saat Kill All dimatikan.
--// Panel KILL ALL STAT (bisa digeser) menampilkan target, jarak, health,
--// dan status kill all secara live (Go to player target / Attack player /
--// Standby), dan jadi "-" saat kill all dimatikan.
do
	local glideSpeed = 70
	local ATTACK_RANGE = 14.4   -- jangkauan method Stealer Health (StopSign)
	local STANDOFF = 9          -- berhenti glide di jarak ini (di dalam range)
	local UNHITTABLE_HITS = 5   -- darah tidak berkurang setelah N hit -> skip & ganti target
	local killAllOn = false
	local glideActive = false
	local currentTarget = nil   -- Player yang sedang ditarget kill all
	local statStatus = "-"
	local SKIP_EXPIRE = 45      -- target yang di-skip dicoba lagi setelah 45 detik
	local skipList = {}         -- [player] = tick() kedaluwarsa skip

	local Combat = nil
	task.spawn(function()
		pcall(function() Combat = ReplicatedStorage:WaitForChild("Combat", 15) end)
	end)

	local function getMyParts()
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		return char, hrp, hum
	end

	local function findStopSign()
		local char = LocalPlayer.Character
		if char then
			for _, child in ipairs(char:GetChildren()) do
				if child:IsA("Tool") and child.Name == "StopSign" then return child end
			end
		end
		local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
		if backpack then
			for _, child in ipairs(backpack:GetChildren()) do
				if child:IsA("Tool") and child.Name == "StopSign" then return child end
			end
		end
		return nil
	end

	--// target yang pernah di-SKIP (darah tidak pernah berkurang) tidak
	--// dipilih lagi sampai waktunya habis (SKIP_EXPIRE detik)
	local function isSkipped(player)
		local exp = skipList[player]
		if not exp then return false end
		if tick() >= exp then
			skipList[player] = nil
			return false
		end
		return true
	end

	local function listTargets(myPos)
		local list = {}
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer and player.Character then
				local torso = player.Character:FindFirstChild("Torso") or player.Character:FindFirstChild("HumanoidRootPart")
				local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
				if torso and humanoid and humanoid.Health > 0 and not isSkipped(player) then
					local distance = myPos and (myPos - torso.Position).Magnitude or math.huge
					table.insert(list, {player = player, torso = torso, humanoid = humanoid, distance = distance})
				end
			end
		end
		table.sort(list, function(a, b) return a.distance < b.distance end)
		return list
	end

	--// noclip diri sendiri HANYA saat glide (biar bisa menembus dinding menuju target)
	local function setSelfNoclip(state)
		local char = LocalPlayer.Character
		if not char then return end
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") then
				pcall(function() part.CanCollide = not state end)
			end
		end
	end

	--// NOCLIP PERSISTEN: selama Kill All ON karakter bisa nembus tembok
	--// (Stepped menjaga CanCollide=false tiap frame physics), saat Kill
	--// All OFF collision langsung dikembalikan normal
	local noclipConn = nil
	local function startNoclip()
		if noclipConn then return end
		noclipConn = RunService.Stepped:Connect(function()
			if not killAllOn then return end
			local char = LocalPlayer.Character
			if not char then return end
			pcall(function()
				for _, part in ipairs(char:GetDescendants()) do
					if part:IsA("BasePart") then part.CanCollide = false end
				end
			end)
		end)
	end
	local function stopNoclip()
		if noclipConn then
			pcall(function() noclipConn:Disconnect() end)
			noclipConn = nil
		end
		setSelfNoclip(false)
	end

	--// GLIDE PHYSICAL: gerak halus step-by-step, jarak per step kecil supaya
	--// anti-TP tidak mengembalikan posisi kita ke lokasi yang sesuai
	local function glideTo(getGoal, getFace, force)
		glideActive = true
		local steps = 0
		while glideActive and steps < 5000 do
			local hb = RunService.Heartbeat:Wait()
			steps += 1
			if not force and not killAllOn then break end
			local char, hrp, hum = getMyParts()
			if not (char and hrp and hum and hum.Health > 0) then break end
			local goal = getGoal()
			if not goal then break end
			local delta = goal - hrp.Position
			local dist = delta.Magnitude
			if dist <= 0.6 then break end
			local step = math.min(glideSpeed * hb, dist)
			local newPos = hrp.Position + delta.Unit * step
			local face = getFace and getFace()
			local newCFrame
			if face then
				newCFrame = CFrame.new(newPos, face)
			else
				newCFrame = CFrame.new(newPos) * (hrp.CFrame - hrp.CFrame.Position)
			end
			pcall(function()
				hrp.CFrame = newCFrame
				hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
				hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
			end)
		end
		glideActive = false
	end

	--// tujuan glide: titik standoff menghadap target (mengikuti posisi target)
	local function chaseGoal(player)
		return function()
			if not killAllOn then return nil end
			local tchar = player and player.Character
			local ttorso = tchar and (tchar:FindFirstChild("Torso") or tchar:FindFirstChild("HumanoidRootPart"))
			local thum = tchar and tchar:FindFirstChildOfClass("Humanoid")
			if not (ttorso and thum and thum.Health > 0) then return nil end
			local _, myhrp = getMyParts()
			if not myhrp then return nil end
			local delta = myhrp.Position - ttorso.Position
			local dir = delta.Magnitude > 0.1 and delta.Unit or Vector3.new(0, 0, 1)
			return ttorso.Position + dir * STANDOFF
		end
	end

	local function chaseFace(player)
		return function()
			local tchar = player and player.Character
			local ttorso = tchar and (tchar:FindFirstChild("Torso") or tchar:FindFirstChild("HumanoidRootPart"))
			if ttorso then return ttorso.Position end
			return nil
		end
	end

	--// ============ PANEL KILL ALL STAT (gaya Quick Bar bawaan) ============
	--// Sama seperti Quick Bar 1 di library: header + chevron + baris elemen,
	--// warna mengikuti tema library (registerThemeRef), bisa digeser lewat
	--// header, klik header untuk buka/tutup panel.
	local guiRoot = Window._gui
	if not guiRoot then
		guiRoot = Instance.new("ScreenGui")
		guiRoot.Name = "RNET_KillAllStatFallback"
		guiRoot.ResetOnSpawn = false
		pcall(function() guiRoot.Parent = game:GetService("CoreGui") end)
		if not guiRoot.Parent then guiRoot.Parent = LocalPlayer:WaitForChild("PlayerGui") end
	end
	local registerThemeRef = Window._registerThemeRef or function() end
	local KP_W, KP_HEADER_H = 232, 30
	local statPanel = Instance.new("Frame")
	statPanel.Name = "KillAllStatBar"
	statPanel.AnchorPoint = Vector2.new(0.5, 0)
	statPanel.Position = UDim2.new(0.5, 0, 0, 300)
	statPanel.Size = UDim2.new(0, KP_W, 0, KP_HEADER_H)
	statPanel.BackgroundColor3 = Color3.fromRGB(16, 6, 4)
	statPanel.BackgroundTransparency = 0.12
	statPanel.BorderSizePixel = 0
	statPanel.ClipsDescendants = true
	statPanel.ZIndex = 70
	statPanel.Parent = guiRoot
	pcall(function()
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 9)
		c.Parent = statPanel
	end)
	pcall(function() registerThemeRef(statPanel, "BackgroundColor3", "Background") end)
	pcall(function()
		local s = Instance.new("UIStroke")
		s.Color = Library.Accent
		s.Thickness = 1.6
		s.Parent = statPanel
		if Window.onAccent then Window:onAccent(function(col) s.Color = col end) end
	end)
	local kpHeader = Instance.new("TextButton")
	kpHeader.Name = "Header"
	kpHeader.Size = UDim2.new(1, 0, 0, KP_HEADER_H)
	kpHeader.BackgroundTransparency = 1
	kpHeader.Text = ""
	kpHeader.AutoButtonColor = false
	kpHeader.ZIndex = 71
	kpHeader.Parent = statPanel
	pcall(function()
		local ic = Instance.new("ImageLabel")
		ic.Name = "Icon"
		ic.Size = UDim2.new(0, 14, 0, 14)
		ic.Position = UDim2.new(0, 10, 0.5, -7)
		ic.BackgroundTransparency = 1
		ic.Image = "rbxassetid://7733799969"
		ic.ImageColor3 = Color3.fromRGB(235, 235, 240)
		ic.ZIndex = 71
		ic.Parent = kpHeader
		registerThemeRef(ic, "ImageColor3", "Text")
	end)
	local kpTitle = Instance.new("TextLabel")
	kpTitle.Size = UDim2.new(1, -60, 1, 0)
	kpTitle.Position = UDim2.new(0, 30, 0, 0)
	kpTitle.BackgroundTransparency = 1
	kpTitle.Text = "KILL ALL STAT"
	kpTitle.TextColor3 = Color3.fromRGB(235, 235, 240)
	kpTitle.TextSize = 12
	kpTitle.Font = Enum.Font.GothamBold
	kpTitle.TextXAlignment = Enum.TextXAlignment.Left
	kpTitle.TextYAlignment = Enum.TextYAlignment.Center
	kpTitle.ZIndex = 71
	kpTitle.Parent = kpHeader
	pcall(function() registerThemeRef(kpTitle, "TextColor3", "Text") end)
	local kpChevron = Instance.new("TextLabel")
	kpChevron.Size = UDim2.new(0, 16, 0, 16)
	kpChevron.Position = UDim2.new(1, -24, 0.5, -8)
	kpChevron.BackgroundTransparency = 1
	kpChevron.Text = ">"
	kpChevron.TextColor3 = Color3.fromRGB(165, 165, 172)
	kpChevron.TextSize = 14
	kpChevron.Font = Enum.Font.GothamBold
	kpChevron.Rotation = 90
	kpChevron.ZIndex = 71
	kpChevron.Parent = kpHeader
	pcall(function() registerThemeRef(kpChevron, "TextColor3", "SubText") end)
	local kpBody = Instance.new("Frame")
	kpBody.Name = "Body"
	kpBody.Size = UDim2.new(1, -12, 0, 0)
	kpBody.Position = UDim2.new(0, 6, 0, KP_HEADER_H + 2)
	kpBody.BackgroundTransparency = 1
	kpBody.BorderSizePixel = 0
	kpBody.ZIndex = 71
	kpBody.Parent = statPanel
	local kpList = Instance.new("UIListLayout")
	kpList.SortOrder = Enum.SortOrder.LayoutOrder
	kpList.Padding = UDim.new(0, 5)
	kpList.Parent = kpBody
	local kpPad = Instance.new("UIPadding")
	kpPad.PaddingBottom = UDim.new(0, 6)
	kpPad.Parent = kpBody
	--// baris stat gaya Quick Bar: label kiri + nilai kanan (warna accent)
	local function makeStatRow(title)
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 24)
		row.BackgroundColor3 = Color3.fromRGB(30, 12, 8)
		row.BackgroundTransparency = 0.35
		row.BorderSizePixel = 0
		row.ZIndex = 72
		row.Parent = kpBody
		pcall(function()
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 6)
			c.Parent = row
		end)
		pcall(function() registerThemeRef(row, "BackgroundColor3", "Element") end)
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(0.4, -8, 1, 0)
		lbl.Position = UDim2.new(0, 8, 0, 0)
		lbl.BackgroundTransparency = 1
		lbl.Text = title
		lbl.TextColor3 = Color3.fromRGB(235, 235, 240)
		lbl.TextSize = 11
		lbl.Font = Enum.Font.GothamMedium
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextYAlignment = Enum.TextYAlignment.Center
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.ZIndex = 73
		lbl.Parent = row
		pcall(function() registerThemeRef(lbl, "TextColor3", "Text") end)
		local val = Instance.new("TextLabel")
		val.Size = UDim2.new(0.6, -8, 1, 0)
		val.Position = UDim2.new(0.4, 0, 0, 0)
		val.BackgroundTransparency = 1
		val.Text = "-"
		val.TextColor3 = Library.Accent
		val.TextSize = 11
		val.Font = Enum.Font.GothamBold
		val.TextXAlignment = Enum.TextXAlignment.Right
		val.TextYAlignment = Enum.TextYAlignment.Center
		val.TextTruncate = Enum.TextTruncate.AtEnd
		val.ZIndex = 73
		val.Parent = row
		pcall(function()
			if Window.onAccent then Window:onAccent(function(col) val.TextColor3 = col end) end
		end)
		return val
	end
	local nameRow = makeStatRow("Player")
	local distRow = makeStatRow("Distance")
	local hpRow = makeStatRow("Health")
	local statusRow = makeStatRow("Status")
	--// buka/tutup panel (klik header), sama seperti Quick Bar
	local kpOpen = true
	local function setStatOpen(on, instant)
		kpOpen = on and true or false
		local bodyH = kpOpen and (kpList.AbsoluteContentSize.Y + 8) or 0
		local targetH = KP_HEADER_H + 2 + bodyH
		if instant then
			statPanel.Size = UDim2.new(0, KP_W, 0, targetH)
			kpBody.Visible = kpOpen
		else
			if kpOpen then kpBody.Visible = true end
			TweenService:Create(statPanel, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Size = UDim2.new(0, KP_W, 0, targetH)}):Play()
			if not kpOpen then
				task.delay(0.26, function()
					if statPanel.Parent and not kpOpen then kpBody.Visible = false end
				end)
			end
		end
		TweenService:Create(kpChevron, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Rotation = kpOpen and 90 or -90}):Play()
	end
	kpList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		if kpOpen and statPanel.Parent then
			statPanel.Size = UDim2.new(0, KP_W, 0, KP_HEADER_H + 2 + kpList.AbsoluteContentSize.Y + 8)
		end
	end)
	--// geser panel lewat header (PC + Mobile)
	local kpDrag, kpStart, kpMoved = false, nil, 0
	local kpOrigX, kpOrigY = 0, 300
	kpHeader.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			kpDrag = true
			kpMoved = 0
			kpStart = inp.Position
			kpOrigX = statPanel.Position.X.Offset
			kpOrigY = statPanel.Position.Y.Offset
		end
	end)
	UserInputService.InputChanged:Connect(function(inp)
		if kpDrag and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
			local d = inp.Position - kpStart
			kpMoved = math.max(kpMoved, math.abs(d.X) + math.abs(d.Y))
			statPanel.Position = UDim2.new(0.5, kpOrigX + d.X, 0, kpOrigY + d.Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			kpDrag = false
		end
	end)
	kpHeader.MouseButton1Click:Connect(function()
		if kpMoved > 6 then return end
		setStatOpen(not kpOpen)
	end)
	setStatOpen(true, true)
	task.defer(function() if statPanel.Parent then setStatOpen(kpOpen, true) end end)
	--// update isi panel tiap 0.25 detik (jarak & health live mengikuti target)
	task.spawn(function()
		while true do
			task.wait(0.25)
			if Library._destroyed then return end
			if not killAllOn then
				nameRow.Text = "-"
				distRow.Text = "-"
				hpRow.Text = "-"
				statusRow.Text = "-"
			else
				local t = currentTarget
				local ok = false
				if t then
					local tchar = t.Character
					local ttorso = tchar and (tchar:FindFirstChild("Torso") or tchar:FindFirstChild("HumanoidRootPart"))
					local thum = tchar and tchar:FindFirstChildOfClass("Humanoid")
					local _, myhrp = getMyParts()
					if ttorso and thum and myhrp then
						nameRow.Text = t.Name
						distRow.Text = string.format("%.1f m", (myhrp.Position - ttorso.Position).Magnitude)
						hpRow.Text = string.format("%d/%d", math.floor(thum.Health + 0.5), math.floor(thum.MaxHealth + 0.5))
						ok = true
					end
				end
				if not ok then
					nameRow.Text = "-"
					distRow.Text = "-"
					hpRow.Text = "-"
				end
				statusRow.Text = statStatus
			end
		end
	end)
	--// UI: section + toggle + slider
	MainTab:CreateSection("Kill All (Stealer Health)")

	MainTab:CreateToggle({
		Name = "Kill All (Stealer Health - StopSign)",
		Default = false,
		Flag = "KillAllStealerGlide",
		Icon = "skull",
		Tooltip = "Glides directly to each player and attacks with the Stealer Health (StopSign) method until dead, then moves to the next player. Needs StopSign in Backpack",
		Callback = function(Value)
			killAllOn = Value
			if Value then
				if not findStopSign() then
					Notify("Kill All", "StopSign not found in Backpack! Kill All will not run.", 6, "triangle-alert")
					killAllOn = false
					task.defer(function()
						pcall(function()
							local el = Library._elements and Library._elements["KillAllStealerGlide"]
							local obj = el and (el.Object or el)
							if obj and obj.Set then obj:Set(false) end
						end)
					end)
					return
				end
				currentTarget = nil
				skipList = {}
				startNoclip()
				statStatus = "Standby"
				Notify("Kill All", "Kill All (Stealer Health): ON - noclip aktif, gliding to the nearest player", 6, "skull")
			else
				glideActive = false
				currentTarget = nil
				statStatus = "-"
				stopNoclip()
				Notify("Kill All", "Kill All (Stealer Health): OFF - noclip off, all actions stopped", 4, "x")
			end
		end,
	})

	MainTab:CreateSlider({
		Name = "Glide Speed",
		Min = 30,
		Max = 150,
		Default = 70,
		Rounding = 0,
		Suffix = " studs/s",
		Flag = "KillAllGlideSpeed",
		Icon = "gauge",
		Callback = function(Value) glideSpeed = Value end,
	})

	--// ================= LOOP UTAMA KILL ALL =================
	task.spawn(function()
		while true do
			task.wait(0.4)
			if Library._destroyed then return end
			if not killAllOn then continue end
			if glideActive then continue end

			local char, hrp, hum = getMyParts()
			if not (char and hrp and hum and hum.Health > 0) then continue end

			--// wajib ada StopSign di Backpack / Character
			if not findStopSign() then
				currentTarget = nil
				statStatus = "Standby"
				continue
			end

			local targets = listTargets(hrp.Position)
			local target = targets[1]
			if not target then
				currentTarget = nil
				statStatus = "Standby"
				continue
			end

			--// ===== LANGSUNG GLIDE KE PLAYER (tanpa turun ke bawah tanah) =====
			currentTarget = target.player
			statStatus = "Go to player target"
			glideTo(chaseGoal(target.player), chaseFace(target.player), false)
			if not killAllOn then continue end

			--// ===== SERANG SAMPAI MATI (method Stealer Health - StopSign) =====
			local lastHealth = nil
			local noDamageHits = 0
			local hitCount = 0
			while killAllOn do
				task.wait(0.22)
				if Library._destroyed then break end
				local c2, h2, hum2 = getMyParts()
				if not (c2 and h2 and hum2 and hum2.Health > 0) then break end
				local tchar = target.player.Character
				local ttorso = tchar and (tchar:FindFirstChild("Torso") or tchar:FindFirstChild("HumanoidRootPart"))
				local thum = tchar and tchar:FindFirstChildOfClass("Humanoid")
				if not (ttorso and thum) or thum.Health <= 0 then break end -- mati/hilang -> target berikutnya

				--// darah tidak berkurang -> SKIP target ini & langsung ganti ke
				--// player lain yang bisa dihit
				if lastHealth ~= nil then
					if thum.Health < lastHealth - 0.01 then
						noDamageHits = 0
					else
						noDamageHits += 1
						if noDamageHits >= UNHITTABLE_HITS then
							skipList[target.player] = tick() + SKIP_EXPIRE
							Notify("Kill All", target.player.Name .. " can't be damaged, switching to another player...", 4, "triangle-alert")
							break
						end
					end
				end
				lastHealth = thum.Health

				--// target kabur / keluar range: kejar lagi
				local dist = (h2.Position - ttorso.Position).Magnitude
				if dist > ATTACK_RANGE + 3 then
					statStatus = "Go to player target"
					glideTo(chaseGoal(target.player), chaseFace(target.player), false)
					if not killAllOn then break end
					continue
				end

				--// serang dengan method Stealer Health (StopSign, tanpa equip)
				local weapon = findStopSign()
				if not weapon then
					Notify("Kill All", "StopSign not found in Backpack! Kill All stopped.", 5, "triangle-alert")
					killAllOn = false
					stopNoclip()
					break
				end
				statStatus = "Attack player"
				if Combat then
					pcall(function()
						Combat:FireServer(c2, ttorso, weapon)
					end)
				end
				hitCount += 1
				if hitCount % 5 == 0 then
					task.wait(0.55)
				else
					task.wait(0.08)
				end
			end
			--// selesai dengan target ini (mati / tidak bisa dihit / toggle off)
			currentTarget = nil
			if killAllOn then
				statStatus = "Standby"
			else
				statStatus = "-"
			end
		end
	end)

	table.insert(Window._extraCleanups, function()
		killAllOn = false
		glideActive = false
		currentTarget = nil
		statStatus = "-"
		stopNoclip()
		pcall(function() statPanel:Destroy() end)
	end)
end

--// ---------- [PORT] HITBOX PICKAXE (below Stealer Health) ----------
do
	local enabled = false
	local hitboxSize = 10.5
	local lastSwing = 0
	local Combat = ReplicatedStorage:WaitForChild("Combat", 10)

	MainTab:CreateToggle({
		Name = "Hitbox Pickaxe (Beta)",
		Default = false,
		Flag = "PickaxeHitboxToggle",
		Icon = "pickaxe",
		Tooltip = "Extends pickaxe reach. Click / tap to swing.",
		Callback = function(Value)
			enabled = Value
			Notify("Hitbox Pickaxe", Value and "Hitbox Pickaxe: ON" or "Hitbox Pickaxe: OFF", 5, Value and "pickaxe" or "x")
		end,
	})

	MainTab:CreateSlider({
		Name = "Pickaxe Hitbox Size",
		Min = 1,
		Max = 10.5,
		Default = 10.5,
		Rounding = 1,
		Suffix = " studs",
		Flag = "PickaxeHitboxSize",
		Icon = "ruler",
		Callback = function(Value) hitboxSize = Value end,
	})

	local function addRing(player)
		local char = player.Character
		if not char then return end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if not hrp or hrp:FindFirstChild("SecureRingV5") then return end
		local ring = Instance.new("CylinderHandleAdornment")
		ring.Name = "SecureRingV5"
		ring.Adornee = hrp
		ring.CylinderRadius = 1.2
		ring.Height = 0.05
		ring.Color3 = Color3.fromRGB(255, 170, 0)
		ring.Transparency = 0.5
		ring.Angle = 90
		ring.ZIndex = 3
		ring.Parent = hrp
	end

	task.spawn(function()
		while true do
			task.wait(0.5)
			if Library._destroyed then return end
			if enabled then
				for _, p in ipairs(Players:GetPlayers()) do
					if p ~= LocalPlayer and p.Character then addRing(p) end
				end
			end
		end
	end)

	local function getPickaxe()
		local char = LocalPlayer.Character
		return char and char:FindFirstChild("Pickaxe") or nil
	end

	local function trySwing()
		if not enabled then return end
		if tick() - lastSwing < 2.45 then return end
		local pickaxe = getPickaxe()
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not pickaxe or not hrp or (hum and hum.Health <= 0) then return end

		local reach = hitboxSize - math.random(0, 40) / 100
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LocalPlayer then
				local tc = p.Character
				local thrp = tc and tc:FindFirstChild("HumanoidRootPart")
				local thum = tc and tc:FindFirstChildOfClass("Humanoid")
				if thrp and thum and thum.Health > 0 then
					if (hrp.Position - thrp.Position).Magnitude <= reach then
						lastSwing = tick()
						local part = thrp
						for _, name in ipairs({"HumanoidRootPart", "Torso", "UpperTorso", "Head"}) do
							if tc:FindFirstChild(name) then
								part = tc[name]
								if math.random(1, 2) == 1 then break end
							end
						end
						if Combat then Combat:FireServer(char, part, pickaxe) end
						break
					end
				end
			end
		end
	end

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			trySwing()
		end
	end)

	table.insert(Window._extraCleanups, function()
		enabled = false
	end)
end

--// ---------- HITBOX KNIFE (separate scope) ----------
--// Perbesar hitbox lawan (local) supaya lemparan Knife lebih mudah kena
--// + memunculkan box hitbox di lawan. Range sekarang 2 - 35 studs.
--// AUTO THROW KNIFE: lempar Knife otomatis ke box hitbox player terdekat
--// (protokol game: ThrowStart -> waktu terbang -> ThrowHit).
do
	local knifeHitboxOn = false
	local knifeHitboxSize = 5
	local autoThrowOn = false
	local ThrowStart = nil
	local ThrowHit = nil
	local originalHRP = {}   -- [hrp] = {size, cancollide}
	local adornments = {}    -- [player] = BoxHandleAdornment

	--// resolve remote lempar (folder Remotes di ReplicatedStorage)
	task.spawn(function()
		pcall(function()
			local rs = ReplicatedStorage
			local folder = rs:WaitForChild("Remotes", 15)
			local src = folder or rs
			ThrowStart = src:WaitForChild("ThrowStart", 15)
			ThrowHit = src:WaitForChild("ThrowHit", 15)
		end)
	end)

	local function removeBox(player)
		local ad = adornments[player]
		if ad then
			pcall(function() ad:Destroy() end)
			adornments[player] = nil
		end
	end

	local function restoreHRP(player)
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp and originalHRP[hrp] then
			pcall(function()
				hrp.Size = originalHRP[hrp].size
				hrp.CanCollide = originalHRP[hrp].cancollide
			end)
			originalHRP[hrp] = nil
		end
		removeBox(player)
	end

	local function applyHitbox(player)
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not hrp then return end
		if not originalHRP[hrp] then
			originalHRP[hrp] = {size = hrp.Size, cancollide = hrp.CanCollide}
		end
		local size = math.clamp(knifeHitboxSize, 2, 35)
		pcall(function()
			hrp.Size = Vector3.new(size, size, size)
			hrp.CanCollide = false
		end)
		local box = adornments[player]
		if not box or not box.Parent then
			removeBox(player)
			box = Instance.new("BoxHandleAdornment")
			box.Name = "RNET_KnifeHitbox"
			box.Adornee = hrp
			box.Size = Vector3.new(size, size, size)
			box.Color3 = Color3.fromRGB(255, 60, 60)
			box.Transparency = 0.65
			box.ZIndex = 2
			box.AlwaysOnTop = true
			box.Parent = hrp
			adornments[player] = box
		else
			pcall(function() box.Size = Vector3.new(size, size, size) end)
		end
	end

	local function restoreAll()
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer then restoreHRP(player) end
		end
		originalHRP = {}
	end

	MainTab:CreateToggle({
		Name = "Hitbox Knife (Throw)",
		Default = false,
		Flag = "KnifeHitboxToggle",
		Icon = "square-dashed",
		Tooltip = "Expands enemy hitbox for knife throws + shows the hitbox box. Range 2 - 35 studs",
		Callback = function(Value)
			knifeHitboxOn = Value
			if not Value then restoreAll() end
			Notify("Hitbox Knife", Value and "Hitbox Knife: ON" or "Hitbox Knife: OFF", 5, Value and "square-dashed" or "x")
		end,
	})

	MainTab:CreateSlider({
		Name = "Knife Hitbox Size",
		Min = 2,
		Max = 35,
		Default = 5,
		Rounding = 1,
		Suffix = " studs",
		Flag = "KnifeHitboxSize",
		Icon = "ruler",
		Tooltip = "Range 2 - 35. Too big may not register on the server!",
		Callback = function(Value) knifeHitboxSize = Value end,
	})

	MainTab:CreateToggle({
		Name = "Auto Throw Knife (Hitbox)",
		Default = false,
		Flag = "KnifeAutoThrow",
		Icon = "send",
		Tooltip = "Auto throws the Knife at the nearest player's hitbox box. Needs a Knife in Backpack/Character (no equip needed). Best used together with Hitbox Knife",
		Callback = function(Value)
			autoThrowOn = Value
			if Value and not (ThrowStart and ThrowHit) then
				Notify("Auto Throw Knife", "ThrowStart/ThrowHit remote not found - throwing may not work", 6, "triangle-alert")
			end
			Notify("Auto Throw Knife", Value and "Auto Throw Knife: ON" or "Auto Throw Knife: OFF", 5, Value and "send" or "x")
		end,
	})

	task.spawn(function()
		while true do
			task.wait(0.5)
			if Library._destroyed then return end
			if knifeHitboxOn then
				for _, player in ipairs(Players:GetPlayers()) do
					if player ~= LocalPlayer then applyHitbox(player) end
				end
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		if Library._destroyed then return end
		removeBox(player)
	end)

	--// AUTO THROW KNIFE: lempar Knife ke box hitbox player terdekat
	local function jitterDir(dir)
		local j = dir + Vector3.new((math.random() - 0.5) * 0.04, (math.random() - 0.5) * 0.03, (math.random() - 0.5) * 0.04)
		if j.Magnitude < 0.05 then return dir end
		return j.Unit
	end

	task.spawn(function()
		while true do
			task.wait(0.85)
			if Library._destroyed then return end
			if not (autoThrowOn and ThrowStart and ThrowHit) then continue end

			local char = LocalPlayer.Character
			local head = char and char:FindFirstChild("Head")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not (char and head and hum and hum.Health > 0) then continue end

			--// Knife cukup ada di Backpack / Character (tidak perlu equip)
			local knife = nil
			for _, child in ipairs(char:GetChildren()) do
				if child:IsA("Tool") and child.Name == "Knife" then knife = child break end
			end
			if not knife then
				local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
				if backpack then
					for _, child in ipairs(backpack:GetChildren()) do
						if child:IsA("Tool") and child.Name == "Knife" then knife = child break end
					end
				end
			end
			if not knife then continue end

			--// target terdekat (box hitbox / torso)
			local myPos = head.Position
			local best, bestDist = nil, math.huge
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= LocalPlayer and p.Character then
					local ttorso = p.Character:FindFirstChild("Torso") or p.Character:FindFirstChild("UpperTorso") or p.Character:FindFirstChild("HumanoidRootPart")
					local thum = p.Character:FindFirstChildOfClass("Humanoid")
					if ttorso and thum and thum.Health > 0 then
						local d = (myPos - ttorso.Position).Magnitude
						if d < bestDist then bestDist = d best = ttorso end
					end
				end
			end
			if best then
				local dir = best.Position - myPos
				if dir.Magnitude < 0.05 then dir = Vector3.new(0, 0, -1) end
				pcall(function()
					ThrowStart:FireServer(myPos, jitterDir(dir.Unit))
				end)
				--// tunggu waktu terbang (speed knife dari attribute ThrowSpeed)
				local speed = 120
				pcall(function()
					local v = knife:GetAttribute("ThrowSpeed")
					if type(v) == "number" and v > 0 then speed = math.min(v, 500) end
				end)
				task.wait(math.clamp(bestDist / speed, 0.05, 2.5))
				if best.Parent then
					local hitPos = best.Position + Vector3.new((math.random() - 0.5) * 0.2, (math.random() - 0.5) * 0.2, (math.random() - 0.5) * 0.2)
					pcall(function()
						ThrowHit:FireServer(best, hitPos)
					end)
				end
			end
		end
	end)

	table.insert(Window._extraCleanups, function()
		knifeHitboxOn = false
		autoThrowOn = false
		restoreAll()
	end)
end

--// ---------- AUTO HEAL (STEALER METHOD) (separate scope) ----------
--// Darah naik sendiri TANPA memegang food: cukup food ada di Backpack.
--// Cek dulu Backpack: kalau ada food -> eksekusi (equip singkat untuk klik
--// makan, langsung dikembalikan ke Backpack setelahnya). Kalau tidak ada
--// food, tidak terjadi apa-apa. (Mekanisme food = klik untuk makan + health
--// bertambah, jadi beda tipis dengan Stealer Health yang murni Combat remote.)
do
	local FoodList = {"Drink", "Doughnut", "Hamburger", "Food", "Subway"}
	local AllowedFood = {}
	for _, foodName in ipairs(FoodList) do AllowedFood[foodName] = true end
	local autoHealOn = false

	MainTab:CreateToggle({
		Name = "Auto Heal (Stealer Method)",
		Default = false,
		Flag = "AutoHeal",
		Icon = "activity",
		Tooltip = "Heals using food from the Backpack WITHOUT holding it (short equip to click-eat, then back to Backpack). No food = nothing happens",
		Callback = function(value)
			autoHealOn = value
			Notify("Information alert", value and "Auto Heal (Stealer Method): ON" or "Auto Heal (Stealer Method): OFF", 5, value and "activity" or "x")
		end,
	})

	task.spawn(function()
		while true do
			task.wait(0.3)
			if Library._destroyed then return end
			if not autoHealOn then continue end

			local char = LocalPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not (char and hum) or hum.Health <= 0 then continue end
			if hum.Health >= hum.MaxHealth then continue end

			--// cek Backpack dulu: tidak ada food = tidak terjadi apa-apa
			local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
			if not backpack then continue end
			local food = nil
			for _, tool in ipairs(backpack:GetChildren()) do
				if tool:IsA("Tool") and AllowedFood[tool.Name] then
					food = tool
					break
				end
			end
			if not food then continue end

			--// eksekusi tanpa memegang: equip singkat -> klik makan -> balik ke Backpack
			pcall(function()
				food.Parent = char
				task.wait(0.15)
				food:Activate()
				task.wait(0.65)
				if food.Parent == char and backpack.Parent then
					food.Parent = backpack
				end
			end)
			task.wait(0.25)
		end
	end)
end

--// ---------- AUTO DROP FOOD (separate scope) ----------
do
	local FoodList = {["Subway"] = true, ["Food"] = true, ["Hamburger"] = true, ["Doughnut"] = true, ["Drink"] = true}
	local autoDropFoodActive = false

	MainTab:CreateKeybind({
		Name = "Auto Drop (Food)",
		CurrentKeybind = "G",
		HoldToInteract = false,
		Flag = "AutoDropFood",
		Icon = "package",
		Callback = function()
			autoDropFoodActive = not autoDropFoodActive
			Notify("Information Alert", autoDropFoodActive and "Auto Drop Food: ON" or "Auto Drop Food: OFF", 5, autoDropFoodActive and "check" or "x")
		end,
	})

	task.spawn(function()
		while task.wait(0.5) do
			if Library._destroyed then return end
			if autoDropFoodActive then
				if LocalPlayer.Backpack then
					for _, item in pairs(LocalPlayer.Backpack:GetChildren()) do
						if item:IsA("Tool") and FoodList[item.Name] then
							item.Parent = LocalPlayer.Character
						end
					end
				end
				task.wait(0.1)
				if LocalPlayer.Character then
					for _, item in pairs(LocalPlayer.Character:GetChildren()) do
						if item:IsA("Tool") and FoodList[item.Name] then
							item.Parent = Workspace
						end
					end
				end
			end
		end
	end)
end

--// ---------- [PORT] MULTI-SELECT KILL AURAS + TOGGLE ----------
do
	local AURA_TOOLS = {
		{Label = "Fist Kill Aura", Tool = "Fist"},
		{Label = "Police Baton Aura", Tool = "PoliceBaton"},
		{Label = "Hammer Aura", Tool = "Hammer"},
		{Label = "Musket Aura", Tool = "Musket"},
		{Label = "Screwdriver Aura", Tool = "Screwdriver"},
		{Label = "Handsaw Aura", Tool = "Handsaw"},
		{Label = "Stop Sign Aura", Tool = "StopSign"},
	}
	local optionLabels = {}
	local labelToTool = {}
	for _, d in ipairs(AURA_TOOLS) do
		table.insert(optionLabels, d.Label)
		labelToTool[d.Label] = d.Tool
	end

	local selectedLabels = {}
	local auraOn = false
	local Combat = ReplicatedStorage:WaitForChild("Combat", 10)

	MainTab:CreateSection("Kill Auras (Multi-Select)")

	CreateMultiDropdown(MainTab, {
		Name = "Select Kill Auras",
		Icon = "swords",
		Flag = "MultiKillAuraDropdown",
		Options = optionLabels,
		Default = {},
		Placeholder = "None selected",
		Tooltip = "Choose which tool auras to run",
		Callback = function(list)
			selectedLabels = list or {}
		end,
	})

	MainTab:CreateToggle({
		Name = "Enable Selected Kill Auras",
		Default = false,
		Flag = "MultiKillAuraToggle",
		Icon = "swords",
		Callback = function(Value)
			auraOn = Value
			if Value then
				if #selectedLabels == 0 then
					Notify("Kill Auras", "No aura selected! Pick tools in the multi-dropdown first.", 6, "triangle-alert")
				else
					Notify("Kill Auras", "Kill Auras ON: " .. table.concat(selectedLabels, ", "), 6, "swords")
				end
			else
				Notify("Kill Auras", "Kill Auras: OFF", 4, "x")
			end
		end,
	})

	task.spawn(function()
		while task.wait(0.25) do
			if Library._destroyed then return end
			if auraOn and Combat then
				pcall(function()
					local char = LocalPlayer.Character
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					if not char or not hrp then return end
					for _, label in ipairs(selectedLabels) do
						local toolName = labelToTool[label]
						local tool = toolName and char:FindFirstChild(toolName)
						if tool then
							local best, bestDist = nil, 12
							for _, p in ipairs(Players:GetPlayers()) do
								if p ~= LocalPlayer and p.Character then
									local thrp = p.Character:FindFirstChild("HumanoidRootPart")
									local thum = p.Character:FindFirstChildOfClass("Humanoid")
									if thrp and thum and thum.Health > 0 then
										local d = (hrp.Position - thrp.Position).Magnitude
										if d < bestDist then bestDist = d best = p end
									end
								end
							end
							if best then
								local part = best.Character:FindFirstChild("Right Arm")
									or best.Character:FindFirstChild("UpperTorso")
									or best.Character:FindFirstChild("Torso")
								if part then Combat:FireServer(char, part, tool) end
							end
						end
					end
				end)
			end
		end
	end)

	table.insert(Window._extraCleanups, function() auraOn = false end)
end

--// ---------- NO COOLDOWN TOOL (+ Plutonium option) ----------
MainTab:CreateSection("Main Script Button")

do
	local selectedScriptOption = "None"
	local plutoniumApplied = false
	local SCRIPT_URLS = {
		["No Cooldown Tool (Fast)"] = "https://pastebin.com/raw/uNaUfZpL",
		["No Cooldown Tool (Medium)"] = "https://pastebin.com/raw/Gz3Kzh7v",
		["No Cooldown Tool (Low)"] = "https://pastebin.com/raw/UURZKdcb",
	}

	local function applyPlutoniumNoCooldown()
		if plutoniumApplied then return end
		plutoniumApplied = true
		pcall(function()
			local map = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("WeaponModule"))
			if type(map) == "table" then
				for key in pairs(map) do
					if type(map[key]) == "number" then map[key] = 0 end
				end
				if map.CD then
					for key in pairs(map.CD) do map.CD[key] = 0 end
				end
			end
		end)
		RunService.Stepped:Connect(function()
			if Library._destroyed then return end
			local char = LocalPlayer.Character
			local tool = char and char:FindFirstChildOfClass("Tool")
			if tool then
				for _, v in ipairs(tool:GetDescendants()) do
					if v:IsA("NumberValue") or v:IsA("IntValue") then
						local n = v.Name:lower()
						if n:find("cd") or n:find("cooldown") or n:find("delay") then
							v.Value = 0
						end
					end
				end
				if tool:GetAttribute("Cooldown") then tool:SetAttribute("Cooldown", 0) end
				if tool:GetAttribute("CD") then tool:SetAttribute("CD", 0) end
			end
		end)
	end

	MainTab:CreateDropdown({
		Name = "Select Script",
		Options = {"None", "No Cooldown Tool (Fast)", "No Cooldown Tool (Medium)", "No Cooldown Tool (Low)", "No Cooldown Weapons (Safe)"},
		Default = "None",
		Flag = "NoCooldownDropdown",
		Icon = "list",
		Callback = function(option)
			selectedScriptOption = option or "None"
		end,
	})

	MainTab:CreateButton({
		Name = "Execute Selected Script",
		Icon = "play",
		Callback = function()
			if selectedScriptOption == "None" or selectedScriptOption == "" then
				Notify("Error", "Please select a script first!", 5, "triangle-alert")
				return
			end
			if selectedScriptOption == "No Cooldown Weapons (Safe)" then
				applyPlutoniumNoCooldown()
				Notify("Success", "Plutonium No Cooldown applied to all weapons!", 5, "check")
				return
			end
			Notify("Executing", "Loading script: " .. selectedScriptOption, 3, "loader")
			local url = SCRIPT_URLS[selectedScriptOption]
			local ok = pcall(function() loadstring(game:HttpGet(url))() end)
			if ok then
				Notify("Success", "Script executed successfully: " .. selectedScriptOption, 5, "check")
			else
				Notify("Error", "Script failed to execute: " .. selectedScriptOption, 5, "x")
			end
		end,
	})
end

--// ==========================================================
--// ANTI CHEAT BYPASS TAB
--// ==========================================================
Bypass:CreateSection("Anti Cheat Remover/Delete")

Bypass:CreateButton({
	Name = "Anti-Cheat Remover (Plus)",
	Icon = "shield",
	Callback = function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/c00lhaxOFFICAL/GrayScriptsAntiCheatRemoverV2PLUS/refs/heads/main/V2PLUS"))()
	end,
})
Bypass:CreateButton({
	Name = "Anti-Cheat Remover (Lite)",
	Icon = "shield-check",
	Callback = function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/c00lhaxOFFICAL/GrayScriptsAntiCheatRemoverV2LITE/refs/heads/main/GrayGrayGray"))()
	end,
})

Bypass:CreateSection("Protection Ingame")

--// ---------- ANTI ADMIN / ANTI BAN (separate scope) ----------
do
	local AdminIds = {
		10845349168, -- @Neonkoot38
		2379898542,  -- @jolyjoes
		9723024807,  -- @Zathxr
		5320250713,  -- @sqvdxs
		2502559057,  -- @OneShotArts
		310556414,   -- @CuteNekoUvU
	}
	local antiAdminActive = false

	local function CheckAdmin(player)
		for _, id in pairs(AdminIds) do
			if player.UserId == id then return true, player.Name end
		end
		return false
	end

	local function KickSelf(adminName)
		Notify("Notification Alert", "Admin '" .. adminName .. "' detected! Kicking to avoid ban...", 6, "triangle-alert")
		task.wait(2)
		LocalPlayer:Kick("Anti-Ban System: Admin (" .. adminName .. ") Detected. Exiting to avoid a ban!")
	end

	local function CheckAllPlayers()
		for _, player in pairs(Players:GetPlayers()) do
			if player ~= LocalPlayer then
				local isAdmin, name = CheckAdmin(player)
				if isAdmin then KickSelf(name) return true end
			end
		end
		return false
	end

	Bypass:CreateToggle({
		Name = "Admin/Dev Detection",
		Default = false,
		Flag = "AntiAdmin",
		Icon = "eye",
		Callback = function(Value)
			antiAdminActive = Value
			if Value then
				CheckAllPlayers()
				Notify("Anti-Ban System", "Monitoring for admins... ", 5, "eye")
			else
				Notify("Anti-Ban System", "Monitoring For admins: OFF", 5, "x")
			end
		end,
	})

	Players.PlayerAdded:Connect(function(player)
		if Library._destroyed then return end
		task.wait(1)
		if antiAdminActive then
			local isAdmin, name = CheckAdmin(player)
			if isAdmin then KickSelf(name) end
		end
	end)
end

Bypass:CreateButton({
	Name = "Anti Fling",
	Icon = "shield",
	Callback = function()
		loadstring(game:HttpGet("https://pastebin.com/raw/MhJDcWjR"))()
	end,
})
Bypass:CreateButton({
	Name = "Anti TP/Walkspeed",
	Icon = "lock",
	Callback = function()
		loadstring(game:HttpGet("https://pastebin.com/raw/VttTZyrT"))()
	end,
})

--// ==========================================================
--// BUFFER & MODIFIER TAB
--// ==========================================================
Buff:CreateSection("Information/Guide")

Buff:CreateButton({
	Name = "All Method [Working]",
	Icon = "wrench",
	Callback = function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/NXC9UVXK/fJoKiecq-LOCALRNET/refs/heads/main/sNrEsJx5-Buffer.lua"))()
	end,
})

Buff:CreateSection("Modification")
Buff:CreateButton({
	Name = "Free Import Gamepass [Beta]",
	Icon = "ticket",
	Callback = function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/Uo2iQnNhD/Maintenance/refs/heads/main/ksLmg79b-FreeInport.lua"))()
	end,
})

--// ---------- [PORT] SKYBOX (single dropdown + button) ----------
do
	local SKYBOX_IDS = {
		["Bikini Buttom"] = "103614064094072",
		["Minicraft"] = "139793912336773",
		["Space"] = "97773971212121",
	}
	local selectedSky = "None"

	Buff:CreateDropdown({
		Name = "Select Skybox",
		Options = {"None", "Bikini Buttom", "Minicraft", "Space"},
		Default = "None",
		Flag = "SkyboxDropdown",
		Icon = "eye",
		Callback = function(option) selectedSky = option or "None" end,
	})

	Buff:CreateButton({
		Name = "Apply Skybox",
		Icon = "play",
		Callback = function()
			if selectedSky == "None" then
				Notify("Skybox", "Please select a skybox first!", 5, "triangle-alert")
				return
			end
			for _, obj in ipairs(Lighting:GetChildren()) do
				if obj:IsA("Sky") then pcall(function() obj:Destroy() end) end
			end
			local id = SKYBOX_IDS[selectedSky]
			if id then
				local url = "rbxthumb://type=Asset&id=" .. id .. "&w=420&h=420"
				local sky = Instance.new("Sky")
				sky.Name = "DeltaCustomSky"
				sky.SkyboxBk = url
				sky.SkyboxDn = url
				sky.SkyboxFt = url
				sky.SkyboxLf = url
				sky.SkyboxRt = url
				sky.SkyboxUp = url
				sky.Parent = Lighting
				Notify("Skybox", "Skybox applied: " .. selectedSky, 5, "check")
			else
				Notify("Skybox", "Unknown skybox: " .. selectedSky, 5, "x")
			end
		end,
	})
end

--// ---------- [PORT] CUSTOM SKIN (multi dropdown + button, all tools) ----------
do
	-- Tool names taken from the ESP Tools list (all supported tools)
	local SKIN_TOOLS = {
		"Pickaxe", "Axe", "PoliceBaton", "Shovel", "Pipe", "Knife", "Crowbar",
		"Bat", "Musket", "StopSign", "AK-47", "SprayPaint", "Taser",
		"Screwdriver", "Pliers", "Handsaw", "Hammer",
	}
	local SKIN_LOOKUP = {}
	for _, n in ipairs(SKIN_TOOLS) do SKIN_LOOKUP[n] = true end

	local rainbowActive = false
	local rainbowThread = nil
	local selectedStyles = {}

	local function eachTool(fn)
		local count = 0
		for _, container in ipairs({LocalPlayer:FindFirstChild("Backpack"), LocalPlayer.Character}) do
			if container then
				for _, tool in ipairs(container:GetChildren()) do
					if tool:IsA("Tool") and SKIN_LOOKUP[tool.Name] then
						fn(tool)
						count += 1
					end
				end
			end
		end
		return count
	end

	local function resetSkin(tool)
		for _, part in ipairs(tool:GetDescendants()) do
			if part:IsA("BasePart") then
				part:SetAttribute("Rainbow", nil)
				part.Material = Enum.Material.Plastic
				part.Color = Color3.fromRGB(163, 162, 165)
			end
		end
		local hl = tool:FindFirstChildOfClass("Highlight")
		if hl then hl:Destroy() end
	end

	local function blackSkin(tool)
		task.wait(0.05)
		for _, part in ipairs(tool:GetDescendants()) do
			if part:IsA("BasePart") then
				part.Color = Color3.fromRGB(0, 0, 0)
				part.Material = Enum.Material.Neon
				if part:IsA("MeshPart") then part.TextureID = "" end
			end
		end
		local hl = tool:FindFirstChildOfClass("Highlight") or Instance.new("Highlight", tool)
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.FillColor = Color3.fromRGB(0, 0, 0)
		hl.FillTransparency = 1
		hl.OutlineColor = Color3.fromRGB(255, 0, 0)
		hl.OutlineTransparency = 0
	end

	--// ===== STYLES TAMBAHAN (more skins for all tools) =====
	local STYLE_ORDER = {
		"Gold Luxury", "Red Neon", "Toxic Green", "Ice White", "Purple Haze",
		"Blue Electric", "Orange Blaze", "Pink Candy",
	}
	local STYLE_DEFS = {
		["Gold Luxury"] = {color = Color3.fromRGB(255, 200, 60), material = Enum.Material.Metal},
		["Red Neon"] = {color = Color3.fromRGB(255, 40, 40), material = Enum.Material.Neon},
		["Toxic Green"] = {color = Color3.fromRGB(60, 255, 80), material = Enum.Material.Neon},
		["Ice White"] = {color = Color3.fromRGB(205, 240, 255), material = Enum.Material.Glass},
		["Purple Haze"] = {color = Color3.fromRGB(170, 60, 255), material = Enum.Material.Neon},
		["Blue Electric"] = {color = Color3.fromRGB(40, 120, 255), material = Enum.Material.Neon},
		["Orange Blaze"] = {color = Color3.fromRGB(255, 120, 20), material = Enum.Material.Neon},
		["Pink Candy"] = {color = Color3.fromRGB(255, 105, 180), material = Enum.Material.Neon},
	}

	local function applyStyleSkin(tool, style)
		task.wait(0.05)
		for _, part in ipairs(tool:GetDescendants()) do
			if part:IsA("BasePart") then
				part:SetAttribute("Rainbow", nil)
				part.Color = style.color
				part.Material = style.material
				if part:IsA("MeshPart") then part.TextureID = "" end
			end
		end
		local hl = tool:FindFirstChildOfClass("Highlight") or Instance.new("Highlight", tool)
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.FillColor = style.color
		hl.FillTransparency = 1
		hl.OutlineColor = style.color
		hl.OutlineTransparency = 0
	end

	local function startRainbow()
		if rainbowThread then return end
		rainbowThread = task.spawn(function()
			while rainbowActive and not Library._destroyed do
				pcall(function()
					eachTool(function(tool)
						for _, part in ipairs(tool:GetDescendants()) do
							if part:IsA("BasePart") and not part:GetAttribute("Rainbow") then
								part.Material = Enum.Material.Neon
								part:SetAttribute("Rainbow", true)
								task.spawn(function()
									local hue = math.random()
									while part and part.Parent and rainbowActive do
										hue = (hue + 0.07) % 1
										part.Color = Color3.fromHSV(hue, 1, 1)
										task.wait(0.01)
									end
								end)
							end
						end
					end)
				end)
				task.wait(0.8)
			end
			rainbowThread = nil
		end)
	end

	CreateMultiDropdown(Buff, {
		Name = "Select Custom Skins",
		Icon = "palette",
		Flag = "CustomSkinMultiDropdown",
		Options = {"Rainbow", "Black Neon", "Gold Luxury", "Red Neon", "Toxic Green", "Ice White", "Purple Haze", "Blue Electric", "Orange Blaze", "Pink Candy", "Reset Default"},
		Default = {},
		Placeholder = "None selected",
		Tooltip = "11 skin styles, applies to all supported tools (see ESP Tools list)",
		Callback = function(list) selectedStyles = list or {} end,
	})

	Buff:CreateButton({
		Name = "Apply Custom Skin",
		Icon = "play",
		Callback = function()
			if #selectedStyles == 0 then
				Notify("Custom Skin", "Please select a skin style first!", 5, "triangle-alert")
				return
			end
			local selectedSet = {}
			local hasRainbow = false
			for _, s in ipairs(selectedStyles) do
				selectedSet[s] = true
				if s == "Rainbow" then hasRainbow = true end
			end

			rainbowActive = false
			local count = eachTool(resetSkin)
			local applied = "Reset Default"
			if hasRainbow then
				rainbowActive = true
				startRainbow()
				applied = "Rainbow"
			else
				for _, styleName in ipairs(STYLE_ORDER) do
					if selectedSet[styleName] then
						eachTool(function(tool) applyStyleSkin(tool, STYLE_DEFS[styleName]) end)
						applied = styleName
						break
					end
				end
				if applied == "Reset Default" and selectedSet["Black Neon"] then
					eachTool(blackSkin)
					applied = "Black Neon"
				end
			end
			Notify("Custom Skin", "Skin '" .. applied .. "' executed on " .. count .. " tool(s).", 6, "check")
		end,
	})

	table.insert(Window._extraCleanups, function()
		rainbowActive = false
	end)
end

--// ---------- LEVEL EDITOR (separate scope) ----------
do
	local latestText = ""

	local function notify(message)
		Notify("Level Information", message, 6, "rocket")
		print("[LevelEditor]", message)
	end

	local function parseLevel(text)
		if type(text) ~= "string" then return nil end
		text = text:gsub("%s", ""):gsub(",", ".")
		local num = tonumber(text)
		if not num then return nil end
		num = math.floor(num)
		if num < 0 then num = 0 end
		return num
	end

	local function trySetValueBase(object, num)
		if object:IsA("IntValue") then object.Value = math.floor(num) return true
		elseif object:IsA("NumberValue") then object.Value = num return true
		elseif object:IsA("StringValue") then object.Value = tostring(num) return true end
		return false
	end

	local function setLeaderstatsLevel(num)
		local leaderstats = LocalPlayer:FindFirstChild("leaderstats")
		if not leaderstats then
			leaderstats = Instance.new("Folder")
			leaderstats.Name = "leaderstats"
			leaderstats.Parent = LocalPlayer
		end
		local levelObject = leaderstats:FindFirstChild("Level")
		if levelObject then return trySetValueBase(levelObject, num) end
		local newLevel = Instance.new("IntValue")
		newLevel.Name = "Level"
		newLevel.Value = math.floor(num)
		newLevel.Parent = leaderstats
		return true
	end

	local function setPlayerStat(statName, num)
		local object = LocalPlayer:FindFirstChild(statName)
		if object and trySetValueBase(object, num) then return true end
		local ok = pcall(function() LocalPlayer:SetAttribute(statName, num) end)
		return ok
	end

	Buff:CreateInput({
		Name = "Level Editor Value",
		CurrentValue = "",
		PlaceholderText = "Example: 100",
		RemoveTextAfterFocusLost = false,
		Flag = "ClientLevelEditorInput",
		Icon = "pencil",
		Callback = function(Text) latestText = Text end,
	})

	Buff:CreateButton({
		Name = "Execute Level [Client]",
		Icon = "zap",
		Callback = function()
			local levelValue = parseLevel(latestText)
			if not levelValue then
				notify("Invalid level input, Please enter a valid number")
				return
			end
			local okLeaderstats, resultLeaderstats = pcall(setLeaderstatsLevel, levelValue)
			local okLevel, resultLevel = pcall(setPlayerStat, "Level", levelValue)
			local okPermLevel, resultPermLevel = pcall(setPlayerStat, "PermLevel", levelValue)
			local success = okLeaderstats and resultLeaderstats == true
				and okLevel and resultLevel == true
				and okPermLevel and resultPermLevel == true
			if success then
				notify("level has been set to " .. levelValue .. ".")
			else
				notify("Execution completed, but some parts failed, Check the console")
				if not okLeaderstats then warn("[LevelEditor] leaderstats error:", resultLeaderstats)
				elseif resultLeaderstats ~= true then warn("[LevelEditor] Failed to set leaderstats.Level.") end
				if not okLevel then warn("[LevelEditor] Level error:", resultLevel)
				elseif resultLevel ~= true then warn("[LevelEditor] Failed to set Player Level") end
				if not okPermLevel then warn("[LevelEditor] PermLevel error:", resultPermLevel)
				elseif resultPermLevel ~= true then warn("[LevelEditor] Failed to set Player PermLevel") end
			end
		end,
	})
end

--// ==========================================================
--// TEAM & ESP TAB
--// ==========================================================
Team:CreateSection("Choose Team")

--// ---------- TEAM CHANGER (separate scope) ----------
do
	local selectedTeamOption = "None"

	Team:CreateDropdown({
		Name = "Select Team",
		Options = {"None", "Fugitive", "Prison", "Police", "Civilian (Client)", "ADMIN (Client)", "Hostage (Client)", "Choosing (Client)"},
		Default = "None",
		Flag = "TLKPrisonTeamDropdown",
		Icon = "users",
		Callback = function(option) selectedTeamOption = option or "None" end,
	})

	Team:CreateButton({
		Name = "Execute Team Change",
		Icon = "shuffle",
		Callback = function()
			if selectedTeamOption == "None" or selectedTeamOption == "" then
				Notify("Action Cancelled", "Please select a valid team from the dropdown first!", 5, "triangle-alert")
				return
			end
			Notify("Processing...", "Changing team to: " .. selectedTeamOption, 3, "loader")
			task.wait(0.5)

			local Teams = game:GetService("Teams")
			local teamMappings = {
				["Fugitive"] = {Remote = "ShowguiFugitive", TeamName = "Fugitive"},
				["Prison"] = {Remote = "Showgui", TeamName = "Prison"},
				["Police"] = {Remote = "ShowguiGuard", TeamName = "Police"},
				["Civilian (Client)"] = {Remote = "ShowguiCivilian", TeamName = "Civilian"},
				["ADMIN (Client)"] = {Remote = "ShowguiAdmin", TeamName = "ADMIN"},
				["Hostage (Client)"] = {Remote = "ShowguiHostage", TeamName = "Hostage"},
				["Choosing (Client)"] = {Remote = "ShowguiChoosing", TeamName = "Choosing"},
			}
			local mapping = teamMappings[selectedTeamOption]
			local success, message = false, ""

			if mapping then
				local remote = ReplicatedStorage:FindFirstChild(mapping.Remote)
				if remote and remote:IsA("RemoteEvent") then
					local fireSuccess, err = pcall(function()
						if typeof(firesignal) == "function" then
							firesignal(remote.OnClientEvent)
						else
							remote:FireServer()
						end
					end)
					if fireSuccess then
						success = true
						message = "Successfully triggered remote for: " .. selectedTeamOption
					else
						message = "Failed to fire signal: " .. tostring(err)
					end
				end
				if not success then
					local targetTeam = Teams:FindFirstChild(mapping.TeamName)
					if targetTeam then
						LocalPlayer.Team = targetTeam
						LocalPlayer.TeamColor = targetTeam.TeamColor
						success = true
						message = "Successfully moved to " .. mapping.TeamName .. " (Direct Method)"
					else
						message = "Team '" .. mapping.TeamName .. "' or Remote '" .. mapping.Remote .. "' not found in game!"
					end
				end
			else
				message = "Invalid team mapping for: " .. selectedTeamOption
			end

			if success then
				Notify("Team Change Successful", message, 6, "check")
			else
				Notify("Team Change Failed", message, 6, "x")
			end
		end,
	})
end

Team:CreateSection("Esp Toggle")

--// ---------- ESP PLAYER (separate scope + cleanup) ----------
do
	local espEnabled = false
	local espObjects = {}
	local espCharacterConnections = {}
	local updateConnection = nil

	local function collectKeys(tbl)
		local keys = {}
		for key in pairs(tbl) do table.insert(keys, key) end
		return keys
	end

	local function getTeamColor(player)
		local team = player.Team
		local teamName = team and team.Name or ""
		local teamColorMap = {
			["Fugitive"] = Color3.fromRGB(255, 50, 50), ["Prison"] = Color3.fromRGB(255, 150, 0),
			["Police"] = Color3.fromRGB(0, 100, 255), ["Civilian"] = Color3.fromRGB(50, 255, 50),
			["Hostage"] = Color3.fromRGB(255, 0, 255), ["Choosing"] = Color3.fromRGB(0, 255, 255),
			["ADMIN"] = Color3.fromRGB(255, 215, 0), ["Red"] = Color3.fromRGB(255, 50, 50),
			["Blue"] = Color3.fromRGB(50, 100, 255), ["Green"] = Color3.fromRGB(50, 255, 50),
			["Yellow"] = Color3.fromRGB(255, 255, 50), ["Purple"] = Color3.fromRGB(200, 50, 255),
			["White"] = Color3.fromRGB(255, 255, 255), ["Black"] = Color3.fromRGB(50, 50, 50),
		}
		for name, color in pairs(teamColorMap) do
			if string.lower(teamName) == string.lower(name) then return color end
		end
		if team and team.TeamColor then return team.TeamColor.Color end
		return Color3.fromRGB(255, 255, 255)
	end

	local function clearPlayerESP(player)
		local data = espObjects[player]
		if data then
			pcall(function() if data.billboard then data.billboard:Destroy() end end)
			pcall(function() if data.highlight then data.highlight:Destroy() end end)
			espObjects[player] = nil
		end
		local conn = espCharacterConnections[player]
		if conn then pcall(function() conn:Disconnect() end) espCharacterConnections[player] = nil end
	end

	local function clearAllESP()
		for _, player in ipairs(collectKeys(espObjects)) do clearPlayerESP(player) end
		for _, player in ipairs(collectKeys(espCharacterConnections)) do clearPlayerESP(player) end
		espObjects = {}
	end

	local function createESP(targetPlayer)
		if targetPlayer == LocalPlayer then return end
		local function setupESP(char)
			if not char then return end
			if Library._destroyed or Window._destroyed then return end
			local head = char:WaitForChild("Head", 5)
			local hum = char:WaitForChild("Humanoid", 5)
			local hrp = char:WaitForChild("HumanoidRootPart", 5)
			if not head or not hum or not hrp then return end
			if not espEnabled then return end
			local teamColor = getTeamColor(targetPlayer)
			if head:FindFirstChild("PlayerESP_GUI") then head.PlayerESP_GUI:Destroy() end
			if char:FindFirstChild("PlayerESP_HL") then char.PlayerESP_HL:Destroy() end

			local highlight = Instance.new("Highlight")
			highlight.Name = "PlayerESP_HL"
			highlight.FillColor = teamColor
			highlight.OutlineColor = Color3.fromRGB(0, 0, 0)
			highlight.FillTransparency = 0.7
			highlight.OutlineTransparency = 0
			highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			highlight.Adornee = char
			highlight.Parent = char

			local billboard = Instance.new("BillboardGui")
			billboard.Name = "PlayerESP_GUI"
			billboard.Adornee = head
			billboard.Size = UDim2.new(0, 140, 0, 60)
			billboard.StudsOffset = Vector3.new(0, 3, 0)
			billboard.AlwaysOnTop = true
			billboard.ResetOnSpawn = false
			billboard.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			billboard.Parent = head

			local nameLabel = Instance.new("TextLabel")
			nameLabel.Size = UDim2.new(1, 0, 0, 14)
			nameLabel.BackgroundTransparency = 1
			nameLabel.Text = targetPlayer.Name
			nameLabel.TextColor3 = teamColor
			nameLabel.TextStrokeTransparency = 0
			nameLabel.Font = Enum.Font.GothamBold
			nameLabel.TextSize = 12
			nameLabel.Parent = billboard

			local distanceLabel = Instance.new("TextLabel")
			distanceLabel.Size = UDim2.new(1, 0, 0, 12)
			distanceLabel.Position = UDim2.new(0, 0, 0, 13)
			distanceLabel.BackgroundTransparency = 1
			distanceLabel.Text = "[0m]"
			distanceLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
			distanceLabel.TextStrokeTransparency = 0
			distanceLabel.Font = Enum.Font.GothamBold
			distanceLabel.TextSize = 11
			distanceLabel.Parent = billboard

			local hpBg = Instance.new("Frame")
			hpBg.Size = UDim2.new(0, 120, 0, 6)
			hpBg.Position = UDim2.new(0.5, -60, 0, 26)
			hpBg.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
			hpBg.BorderSizePixel = 0
			hpBg.Parent = billboard
			local c1 = Instance.new("UICorner") c1.CornerRadius = UDim.new(0, 3) c1.Parent = hpBg

			local hpFill = Instance.new("Frame")
			hpFill.Size = UDim2.new(1, 0, 1, 0)
			hpFill.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
			hpFill.BorderSizePixel = 0
			hpFill.Parent = hpBg
			local c2 = Instance.new("UICorner") c2.CornerRadius = UDim.new(0, 3) c2.Parent = hpFill

			local hpLabel = Instance.new("TextLabel")
			hpLabel.Size = UDim2.new(1, 0, 0, 12)
			hpLabel.Position = UDim2.new(0, 0, 0, 34)
			hpLabel.BackgroundTransparency = 1
			hpLabel.Text = "HP: 100/100"
			hpLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
			hpLabel.TextStrokeTransparency = 0
			hpLabel.Font = Enum.Font.GothamBold
			hpLabel.TextSize = 11
			hpLabel.Parent = billboard

			local teamLabel = Instance.new("TextLabel")
			teamLabel.Size = UDim2.new(1, 0, 0, 10)
			teamLabel.Position = UDim2.new(0, 0, 0, 46)
			teamLabel.BackgroundTransparency = 1
			teamLabel.Text = "[" .. (targetPlayer.Team and targetPlayer.Team.Name or "No Team") .. "]"
			teamLabel.TextColor3 = teamColor
			teamLabel.TextStrokeTransparency = 0
			teamLabel.Font = Enum.Font.Gotham
			teamLabel.TextSize = 10
			teamLabel.Parent = billboard

			espObjects[targetPlayer] = {
				billboard = billboard, highlight = highlight, hpFill = hpFill, hpLabel = hpLabel,
				distanceLabel = distanceLabel, humanoid = hum, hrp = hrp, character = char,
			}
		end
		if targetPlayer.Character then setupESP(targetPlayer.Character) end
		if not espCharacterConnections[targetPlayer] then
			espCharacterConnections[targetPlayer] = targetPlayer.CharacterAdded:Connect(function(char)
				if Library._destroyed then return end
				if espEnabled then task.wait(0.5) setupESP(char) end
			end)
		end
	end

	local function startUpdateLoop()
		if updateConnection then updateConnection:Disconnect() updateConnection = nil end
		updateConnection = RunService.RenderStepped:Connect(function()
			if Library._destroyed then
				if updateConnection then updateConnection:Disconnect() updateConnection = nil end
				return
			end
			local myChar = LocalPlayer.Character
			local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
			for _, data in pairs(espObjects) do
				pcall(function()
					local hum, hrp = data.humanoid, data.hrp
					local fill, hpLabel, distLabel = data.hpFill, data.hpLabel, data.distanceLabel
					if hum and fill and hpLabel and hum.Parent then
						local currentHP = math.floor(hum.Health)
						local maxHP = math.floor(hum.MaxHealth)
						local percent = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
						fill.Size = UDim2.new(percent, 0, 1, 0)
						hpLabel.Text = string.format("HP: %d/%d", currentHP, maxHP)
						if percent > 0.6 then
							fill.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
							hpLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
						elseif percent > 0.3 then
							fill.BackgroundColor3 = Color3.fromRGB(255, 200, 0)
							hpLabel.TextColor3 = Color3.fromRGB(255, 200, 0)
						else
							fill.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
							hpLabel.TextColor3 = Color3.fromRGB(255, 0, 0)
						end
					end
					if myHRP and hrp and hrp.Parent and distLabel then
						local distance = (myHRP.Position - hrp.Position).Magnitude
						distLabel.Text = string.format("[%dm]", math.floor(distance))
						if distance < 15 then distLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
						elseif distance < 40 then distLabel.TextColor3 = Color3.fromRGB(255, 200, 0)
						else distLabel.TextColor3 = Color3.fromRGB(255, 255, 255) end
					end
				end)
			end
		end)
	end

	local function toggleESP(state)
		espEnabled = state
		if state then
			for _, player in ipairs(Players:GetPlayers()) do
				if player ~= LocalPlayer then createESP(player) end
			end
			startUpdateLoop()
		else
			if updateConnection then updateConnection:Disconnect() updateConnection = nil end
			clearAllESP()
		end
	end

	Players.PlayerAdded:Connect(function(player)
		if Library._destroyed then return end
		if espEnabled and player ~= LocalPlayer then createESP(player) end
	end)
	Players.PlayerRemoving:Connect(function(player)
		if Library._destroyed then return end
		clearPlayerESP(player)
	end)

	Team:CreateToggle({
		Name = "ESP Player",
		Default = false,
		Flag = "TeamESPPlayerToggle",
		Icon = "scan",
		Callback = function(Value)
			toggleESP(Value)
			Notify("Notification Alert", Value and "Esp Player: ON" or "Esp Player: OFF", 5, Value and "scan" or "x")
		end,
	})

	table.insert(Window._extraCleanups, function()
		espEnabled = false
		if updateConnection then pcall(function() updateConnection:Disconnect() end) updateConnection = nil end
		clearAllESP()
	end)
end

--// ---------- FACTORY ESP TOOL (1 function = 3 toggles, no duplicates) ----------
local function makeToolESP(tab, def)
	local espEnabled = false
	local toolESP = {}
	local updateConnection = nil
	local listenerConnected = false

	local function isRegisteredTool(item)
		if not item then return false end
		return def.Items[item.Name] ~= nil
	end

	local function findAnchorPart(item)
		if item:IsA("Tool") then
			local handle = item:FindFirstChild("Handle")
			if handle and handle:IsA("BasePart") then return handle end
		end
		if item:IsA("Model") then
			local handle = item:FindFirstChild("Handle", true)
			if handle and handle:IsA("BasePart") then return handle end
			if item.PrimaryPart then return item.PrimaryPart end
			for _, child in ipairs(item:GetDescendants()) do
				if child:IsA("BasePart") then return child end
			end
		end
		if item:IsA("BasePart") then return item end
		return nil
	end

	local function createToolESP(tool)
		if not tool or toolESP[tool] then return end
		if Library._destroyed then return end
		if not isRegisteredTool(tool) then return end
		local anchor = findAnchorPart(tool)
		if not anchor then return end
		local info = def.Items[tool.Name]

		local highlight = Instance.new("Highlight")
		highlight.Name = "ToolESP_HL"
		highlight.FillColor = info.color
		highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
		highlight.FillTransparency = 0.5
		highlight.OutlineTransparency = 0
		highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		highlight.Adornee = tool
		highlight.Parent = tool

		local billboard = Instance.new("BillboardGui")
		billboard.Name = "ToolESP_GUI"
		billboard.Adornee = anchor
		billboard.Size = UDim2.new(0, 100, 0, 25)
		billboard.StudsOffset = Vector3.new(0, 2.5, 0)
		billboard.AlwaysOnTop = true
		billboard.ResetOnSpawn = false
		billboard.LightInfluence = 0
		billboard.Parent = anchor

		local nameLabel = Instance.new("TextLabel")
		nameLabel.Size = UDim2.new(1, 0, 0, 12)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Text = info.icon .. " " .. tool.Name
		nameLabel.TextColor3 = info.color
		nameLabel.TextStrokeTransparency = 0
		nameLabel.Font = Enum.Font.GothamBold
		nameLabel.TextSize = 11
		nameLabel.Parent = billboard

		local distLabel = Instance.new("TextLabel")
		distLabel.Size = UDim2.new(1, 0, 0, 12)
		distLabel.Position = UDim2.new(0, 0, 0, 12)
		distLabel.BackgroundTransparency = 1
		distLabel.Text = "[0m]"
		distLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		distLabel.TextStrokeTransparency = 0
		distLabel.Font = Enum.Font.GothamBold
		distLabel.TextSize = 10
		distLabel.Parent = billboard

		toolESP[tool] = {billboard = billboard, highlight = highlight, distLabel = distLabel, anchor = anchor}
	end

	local function removeToolESP(tool)
		if toolESP[tool] then
			pcall(function()
				if toolESP[tool].billboard then toolESP[tool].billboard:Destroy() end
				if toolESP[tool].highlight then toolESP[tool].highlight:Destroy() end
			end)
			toolESP[tool] = nil
		end
	end

	local function clearAllToolESP()
		for tool in pairs(toolESP) do removeToolESP(tool) end
	end

	local function scanAllTools()
		local toolsFolder = Workspace:FindFirstChild("Tools")
		if not toolsFolder then return end
		for _, item in ipairs(toolsFolder:GetChildren()) do
			if isRegisteredTool(item) then createToolESP(item) end
		end
	end

	local function startUpdateLoop()
		if updateConnection then updateConnection:Disconnect() end
		updateConnection = RunService.RenderStepped:Connect(function()
			if Library._destroyed then
				if updateConnection then updateConnection:Disconnect() updateConnection = nil end
				return
			end
			local myChar = LocalPlayer.Character
			local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
			if not myHRP then return end
			local toRemove = {}
			for tool, data in pairs(toolESP) do
				local success = pcall(function()
					local anchor, distLabel, highlight = data.anchor, data.distLabel, data.highlight
					if not anchor or not anchor.Parent or not tool.Parent then
						table.insert(toRemove, tool)
						return
					end
					local distance = (myHRP.Position - anchor.Position).Magnitude
					distLabel.Text = string.format("[%dm]", math.floor(distance))
					if distance < 10 then distLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
					elseif distance < 30 then distLabel.TextColor3 = Color3.fromRGB(255, 200, 0)
					else distLabel.TextColor3 = Color3.fromRGB(0, 255, 0) end
					if highlight and highlight.Parent then highlight.Enabled = true end
				end)
				if not success then table.insert(toRemove, tool) end
			end
			for _, tool in ipairs(toRemove) do removeToolESP(tool) end
		end)
	end

	local function setupToolFolderListener()
		if listenerConnected then return end
		local toolsFolder = Workspace:FindFirstChild("Tools")
		if not toolsFolder then return end
		toolsFolder.ChildAdded:Connect(function(child)
			if Library._destroyed or not espEnabled then return end
			if isRegisteredTool(child) then
				task.wait(0.2)
				createToolESP(child)
			end
		end)
		toolsFolder.ChildRemoved:Connect(function(child)
			if toolESP[child] then removeToolESP(child) end
		end)
		listenerConnected = true
	end

	local function toggleToolESP(state)
		espEnabled = state
		if state then
			local toolsFolder = Workspace:FindFirstChild("Tools") or Workspace:WaitForChild("Tools", 15)
			if toolsFolder then
				scanAllTools()
				setupToolFolderListener()
				startUpdateLoop()
			end
		else
			if updateConnection then updateConnection:Disconnect() updateConnection = nil end
			clearAllToolESP()
		end
	end

	tab:CreateToggle({
		Name = def.Name,
		Default = false,
		Flag = def.Flag,
		Icon = def.Icon,
		Callback = function(Value)
			toggleToolESP(Value)
			Notify("Notification Alert", Value and def.OnMsg or def.OffMsg, Value and 5 or 3, Value and def.Icon or "x")
		end,
	})

	table.insert(Window._extraCleanups, function()
		espEnabled = false
		if updateConnection then pcall(function() updateConnection:Disconnect() end) updateConnection = nil end
		clearAllToolESP()
	end)
end

makeToolESP(Team, {
	Name = "ESP Tools", Flag = "ESPToolsToggle", Icon = "pickaxe",
	OnMsg = "Esp Tools: ON", OffMsg = "Esp Tools: OFF",
	Items = {
		["Pickaxe"] = {color = Color3.fromRGB(255, 200, 0), icon = "⛏️"},
		["Axe"] = {color = Color3.fromRGB(139, 69, 19), icon = "🪓"},
		["PoliceBaton"] = {color = Color3.fromRGB(0, 100, 255), icon = "👮"},
		["Shovel"] = {color = Color3.fromRGB(160, 82, 45), icon = "🔨"},
		["Pipe"] = {color = Color3.fromRGB(150, 150, 150), icon = "🔧"},
		["Knife"] = {color = Color3.fromRGB(220, 220, 220), icon = "🔪"},
		["Crowbar"] = {color = Color3.fromRGB(255, 80, 80), icon = "🔴"},
		["Bat"] = {color = Color3.fromRGB(101, 67, 33), icon = "🏏"},
		["Musket"] = {color = Color3.fromRGB(80, 80, 80), icon = "🔫"},
		["StopSign"] = {color = Color3.fromRGB(255, 0, 0), icon = "🛑"},
		["AK-47"] = {color = Color3.fromRGB(255, 128, 0), icon = "❓"},
		["SprayPaint"] = {color = Color3.fromRGB(252, 3, 248), icon = "🎨"},
		["Taser"] = {color = Color3.fromRGB(97, 94, 255), icon = "🔦"},
		["Screwdriver"] = {color = Color3.fromRGB(180, 180, 180), icon = "⚙️"},
		["Pliers"] = {color = Color3.fromRGB(200, 50, 50), icon = "🔧"},
		["Handsaw"] = {color = Color3.fromRGB(139, 90, 43), icon = "🔩"},
		["Hammer"] = {color = Color3.fromRGB(101, 67, 33), icon = "🔨"},
	},
})

makeToolESP(Team, {
	Name = "ESP Food", Flag = "ESPFoodToggle", Icon = "pizza",
	OnMsg = "Esp Food: ON", OffMsg = "Esp Food: OFF",
	Items = {
		["Drink"] = {color = Color3.fromRGB(100, 200, 255), icon = "🥤"},
		["Doughnut"] = {color = Color3.fromRGB(255, 150, 200), icon = "🍩"},
		["Hamburger"] = {color = Color3.fromRGB(255, 180, 50), icon = "🍔"},
		["Food"] = {color = Color3.fromRGB(255, 100, 100), icon = "🍱"},
		["Subway"] = {color = Color3.fromRGB(200, 255, 100), icon = "🥪"},
	},
})

makeToolESP(Team, {
	Name = "ESP Other", Flag = "ESPOtherToggle", Icon = "hammer",
	OnMsg = "Esp Other Tools: ON", OffMsg = "Esp Other Tools: OFF",
	Items = {
		["KeyCard"] = {color = Color3.fromRGB(255, 215, 0), icon = "🔑"},
		["BallNChainTool"] = {color = Color3.fromRGB(80, 80, 80), icon = "⛓️"},
		["Broom"] = {color = Color3.fromRGB(160, 82, 45), icon = "🧹"},
		["BlindFold"] = {color = Color3.fromRGB(50, 50, 50), icon = "🙈"},
		["Rope"] = {color = Color3.fromRGB(210, 180, 140), icon = "🧶"},
		["Handcuffs (fugitive)"] = {color = Color3.fromRGB(192, 192, 192), icon = "⛓️"},
		["Flashlight"] = {color = Color3.fromRGB(255, 255, 150), icon = "🔦"},
		["Board"] = {color = Color3.fromRGB(139, 90, 43), icon = "🖼️"},
	},
})

--// ==========================================================
--// SCRIPTS & TELEPORT TAB
--// ==========================================================
Other:CreateSection("Script Tool")

do
	local selectedOptions = {}
	local SCRIPT_URLS = {
		["♾️ Infinite Yield"] = "https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source",
		["🔍 Multi Tools"] = "https://raw.githubusercontent.com/zephyr10101/MultiToolsV1/main/script",
		["📷 Freecam (Mobile)"] = "https://pastebin.com/raw/QsqZcTAV",
		["👤 Invisisble"] = "https://pastebin.com/raw/3Rnd9rHf",
		["🧱 Noclip Tool"] = "https://raw.githubusercontent.com/IOERHUB/Noclip/refs/heads/main/Testing",
		["✂️ Tool Giver"] = "https://raw.githubusercontent.com/yofriendfromschool1/Sky-Hub-Backup/main/gametoolgiver.lua",
		["👆 Instant Click E"] = "https://pastebin.com/raw/5qXz6a5L",
		["🔄️ Super Ring V6"] = "https://pastebin.com/raw/hhyT3gQr",
	}

	local function runScript(optionName)
		local url = SCRIPT_URLS[optionName]
		if not url then return end
		local ok = pcall(function() loadstring(game:HttpGet(url))() end)
		Notify("Executed Scripts", ok and "Scripts Successfully Executed!" or ("Failed: " .. optionName), 6, ok and "check" or "x")
	end

	Other:CreateDropdown({
		Name = "Select Scripts",
		Options = {"None", "♾️ Infinite Yield", "🔍 Multi Tools", "📷 Freecam (Mobile)", "👤 Invisisble", "🧱 Noclip Tool", "✂️ Tool Giver", "👆 Instant Click E", "🔄️ Super Ring V6"},
		Default = "None",
		Flag = "OtherScriptDropdown",
		Icon = "layers",
		Callback = function(option)
			if option and option ~= "None" then selectedOptions = {option} else selectedOptions = {} end
		end,
	})

	Other:CreateButton({
		Name = "Execute Selected Scripts",
		Icon = "play",
		Callback = function()
			if #selectedOptions == 0 or selectedOptions[1] == "None" then
				Notify("Error", "Please select a script first!", 5, "triangle-alert")
				return
			end
			for _, option in ipairs(selectedOptions) do
				if option and option ~= "None" then runScript(option) end
			end
		end,
	})
end

Other:CreateSection("Teleporter Tool")
Other:CreateButton({
	Name = "Teleport Items [Beta]",
	Icon = "map-pin",
	Callback = function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/NXC9UVXK/fJoKiecq-LOCALRNET/refs/heads/main/k8VvAge4-Teleporter.lua"))()
	end,
})

--// ==========================================================
--// TARGET & PLAYER TAB
--// ==========================================================
Target:CreateSection("Choose Target")

--// ---------- TARGET ESP (separate scope + cleanup) ----------
--// ==========================================================
--// TARGET ESP MULTI-DROPDOWN + BUTTON EXECUTE
--// Pilih banyak player (>=2), lalu tekan "Execute ESP Targets"
--// ==========================================================
do
	local SelectedTargets = {}   -- list nama hasil pilihan multi-dropdown
	local ActiveTargets = {}     -- [player] = true (sedang di-ESP)
	local TargetData = {}        -- [player] = {billboard, highlight, ...}
	local CharConns = {}         -- [player] = CharacterAdded connection
	local UpdateConnection = nil
	local RemovingConnection = nil

	--// Hapus visual saja (target tetap aktif, respawn di-handle CharacterAdded)
	local function removeVisuals(player)
		local data = TargetData[player]
		if data then
			pcall(function()
				if data.billboard then data.billboard:Destroy() end
				if data.highlight then data.highlight:Destroy() end
			end)
			TargetData[player] = nil
		end
	end

	--// Hapus total 1 target (visual + koneksi + status aktif)
	local function clearTargetESP(player)
		removeVisuals(player)
		local conn = CharConns[player]
		if conn then pcall(function() conn:Disconnect() end) CharConns[player] = nil end
		ActiveTargets[player] = nil
	end

	local function clearAllTargetESP()
		if UpdateConnection then UpdateConnection:Disconnect() UpdateConnection = nil end
		local keys = {}
		for plr in pairs(ActiveTargets) do table.insert(keys, plr) end
		for _, plr in ipairs(keys) do clearTargetESP(plr) end
		local rest = {}
		for plr in pairs(TargetData) do table.insert(rest, plr) end
		for _, plr in ipairs(rest) do removeVisuals(plr) end
	end

	local function setupTargetESP(player, char)
		if not player or not char then return end
		if Library._destroyed then return end
		local head = char:FindFirstChild("Head") or char:WaitForChild("Head", 3)
		local hum = char:FindFirstChild("Humanoid") or char:WaitForChild("Humanoid", 3)
		local hrp = char:FindFirstChild("HumanoidRootPart") or char:WaitForChild("HumanoidRootPart", 3)
		if not head or not hum or not hrp then return end
		removeVisuals(player)
		local targetColor = Color3.fromRGB(255, 50, 50)
		if head:FindFirstChild("PlayerESP_GUI") then head.PlayerESP_GUI:Destroy() end
		if char:FindFirstChild("PlayerESP_HL") then char.PlayerESP_HL:Destroy() end

		local highlight = Instance.new("Highlight")
		highlight.Name = "PlayerESP_HL"
		highlight.FillColor = targetColor
		highlight.OutlineColor = Color3.fromRGB(0, 0, 0)
		highlight.FillTransparency = 0.6
		highlight.OutlineTransparency = 0
		highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		highlight.Adornee = char
		highlight.Parent = char

		local billboard = Instance.new("BillboardGui")
		billboard.Name = "PlayerESP_GUI"
		billboard.Adornee = head
		billboard.Size = UDim2.new(0, 150, 0, 60)
		billboard.StudsOffset = Vector3.new(0, 3, 0)
		billboard.AlwaysOnTop = true
		billboard.ResetOnSpawn = false
		billboard.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		billboard.Parent = head

		local nameLabel = Instance.new("TextLabel")
		nameLabel.Size = UDim2.new(1, 0, 0, 14)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Text = "[Target] " .. player.Name
		nameLabel.TextColor3 = targetColor
		nameLabel.TextStrokeTransparency = 0
		nameLabel.Font = Enum.Font.GothamBold
		nameLabel.TextSize = 13
		nameLabel.Parent = billboard

		local distanceLabel = Instance.new("TextLabel")
		distanceLabel.Size = UDim2.new(1, 0, 0, 12)
		distanceLabel.Position = UDim2.new(0, 0, 0, 13)
		distanceLabel.BackgroundTransparency = 1
		distanceLabel.Text = "[0m]"
		distanceLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		distanceLabel.TextStrokeTransparency = 0
		distanceLabel.Font = Enum.Font.GothamBold
		distanceLabel.TextSize = 11
		distanceLabel.Parent = billboard

		local hpBg = Instance.new("Frame")
		hpBg.Size = UDim2.new(0, 130, 0, 6)
		hpBg.Position = UDim2.new(0.5, -65, 0, 26)
		hpBg.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
		hpBg.BorderSizePixel = 0
		hpBg.Parent = billboard
		local c1 = Instance.new("UICorner") c1.CornerRadius = UDim.new(0, 3) c1.Parent = hpBg

		local hpFill = Instance.new("Frame")
		hpFill.Size = UDim2.new(1, 0, 1, 0)
		hpFill.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
		hpFill.BorderSizePixel = 0
		hpFill.Parent = hpBg
		local c2 = Instance.new("UICorner") c2.CornerRadius = UDim.new(0, 3) c2.Parent = hpFill

		local hpLabel = Instance.new("TextLabel")
		hpLabel.Size = UDim2.new(1, 0, 0, 12)
		hpLabel.Position = UDim2.new(0, 0, 0, 34)
		hpLabel.BackgroundTransparency = 1
		hpLabel.Text = "HP: 100/100"
		hpLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		hpLabel.TextStrokeTransparency = 0
		hpLabel.Font = Enum.Font.GothamBold
		hpLabel.TextSize = 11
		hpLabel.Parent = billboard

		TargetData[player] = {
			billboard = billboard, highlight = highlight, hpFill = hpFill,
			hpLabel = hpLabel, distanceLabel = distanceLabel, humanoid = hum, hrp = hrp, character = char,
		}
	end

	--// SATU loop untuk SEMUA target
	local function startTargetUpdateLoop()
		if UpdateConnection then UpdateConnection:Disconnect() UpdateConnection = nil end
		UpdateConnection = RunService.RenderStepped:Connect(function()
			if Library._destroyed then
				if UpdateConnection then UpdateConnection:Disconnect() UpdateConnection = nil end
				return
			end
			if not next(ActiveTargets) then
				if UpdateConnection then UpdateConnection:Disconnect() UpdateConnection = nil end
				return
			end
			local myChar = LocalPlayer.Character
			local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
			for player, data in pairs(TargetData) do
				pcall(function()
					local hum, hrp = data.humanoid, data.hrp
					local fill, hpLabel, distLabel = data.hpFill, data.hpLabel, data.distanceLabel
					if not hum or not hum.Parent or not hrp or not hrp.Parent then
						removeVisuals(player) -- mati/respawn: visual dihapus, target TETAP aktif
						return
					end
					local currentHP = math.floor(hum.Health)
					local maxHP = math.floor(hum.MaxHealth)
					local percent = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
					fill.Size = UDim2.new(percent, 0, 1, 0)
					hpLabel.Text = string.format("HP: %d/%d", currentHP, maxHP)
					if percent > 0.6 then
						fill.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
						hpLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
					elseif percent > 0.3 then
						fill.BackgroundColor3 = Color3.fromRGB(255, 200, 0)
						hpLabel.TextColor3 = Color3.fromRGB(255, 200, 0)
					else
						fill.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
						hpLabel.TextColor3 = Color3.fromRGB(255, 0, 0)
					end
					if myHRP then
						local distance = (myHRP.Position - hrp.Position).Magnitude
						distLabel.Text = string.format("[%dm]", math.floor(distance))
						if distance < 15 then distLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
						elseif distance < 40 then distLabel.TextColor3 = Color3.fromRGB(255, 200, 0)
						else distLabel.TextColor3 = Color3.fromRGB(255, 255, 255) end
					end
				end)
			end
		end)
	end

	--// Dipanggil oleh BUTTON EXECUTE
	local function applyTargets(nameList)
		clearAllTargetESP()
		local applied = 0
		for _, name in ipairs(nameList or {}) do
			local plr = Players:FindFirstChild(name)
			if plr and plr ~= LocalPlayer then
				ActiveTargets[plr] = true
				if plr.Character then setupTargetESP(plr, plr.Character) end
				CharConns[plr] = plr.CharacterAdded:Connect(function(char)
					if Library._destroyed then return end
					if ActiveTargets[plr] then
						task.wait(0.5)
						setupTargetESP(plr, char)
					end
				end)
				applied = applied + 1
			end
		end
		if applied > 0 then startTargetUpdateLoop() end
		return applied
	end

	RemovingConnection = Players.PlayerRemoving:Connect(function(player)
		if Library._destroyed then return end
		if ActiveTargets[player] then clearTargetESP(player) end
		for i = #SelectedTargets, 1, -1 do
			if SelectedTargets[i] == player.Name then table.remove(SelectedTargets, i) end
		end
	end)

	local function getPlayerNames()
		local names = {}
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer then table.insert(names, plr.Name) end
		end
		return names
	end

	--// MULTI-DROPDOWN: hanya menyimpan pilihan, TIDAK langsung apply
	local TargetDropdown = Target:CreateMultiDropdown({
		Name = "Select Targets",
		Icon = "crosshair",
		Flag = "TargetMultiDropdownFlag",
		Options = getPlayerNames(),
		Default = {},
		Placeholder = "None selected",
		Tooltip = "Select 1 or more players can be more than 2, then press Execute",
		Callback = function(list)
			if type(list) == "table" then SelectedTargets = list
			elseif type(list) == "string" then SelectedTargets = { list }
			else SelectedTargets = {} end
		end,
	})

	--// BUTTON EXECUTE: menjalankan ESP untuk semua target terpilih
	Target:CreateButton({
		Name = "Execute ESP Targets",
		Icon = "play",
		Tooltip = "Run ESP for all selected targets, Empty option = clear all ESP",
		Callback = function()
			local list = TargetDropdown:Get()
			if type(list) == "table" then SelectedTargets = list end
			if #SelectedTargets == 0 then
				clearAllTargetESP()
				Notify("Notification Alert", "No targets selected - ESP cleared", 5, "x-circle")
				return
			end
			local applied = applyTargets(SelectedTargets)
			if applied > 0 then
				Notify("Notification Alert", "ESP active on " .. applied .. " target(s)", 5, "eye")
			else
				Notify("Notification Alert", "Selected players not found. Refresh list.", 5, "x-circle")
			end
		end,
	})

	Target:CreateButton({
		Name = "Refresh Player List",
		Icon = "refresh-cw",
		Callback = function()
			TargetDropdown:Refresh(getPlayerNames())
			local list = TargetDropdown:Get()
			if type(list) == "table" then SelectedTargets = list end
			Notify("Notification Alert", "Refresh player name", 5, "refresh-cw")
		end,
	})

	Window._extraCleanups = Window._extraCleanups or {}
	table.insert(Window._extraCleanups, function()
		clearAllTargetESP()
		if RemovingConnection then pcall(function() RemovingConnection:Disconnect() end) RemovingConnection = nil end
	end)
end

--// ---------- MUSKET AUTO SHOOT (separate scope + cleanup) ----------
--// Pilih target + Execute: ESP muncul di player target (prioritas auto shoot).
--// Pegang Musket + pastikan musket sudah dalam mode shoot/tembak, nyalakan
--// Auto Shoot: menembak OTOMATIS ke target (atau musuh terdekat) sesuai
--// jarak yang ditentukan, plus auto reload saat peluru habis (Loaded false).
--// Path musket: workspace.RonetriumV4.Musket (GunEvent + ShootKey)
do
	local autoShootOn = false
	local autoShootRange = 100
	local selectedAimName = "None"
	local selectedPlayer = nil
	local GunEvent = nil
	local ShootKey = nil
	local espHighlight = nil
	local espBillboard = nil
	local espRespawnConn = nil

	--// resolve path musket di background (tidak membuat load lambat kalau beda game)
	task.spawn(function()
		pcall(function()
			local r4 = Workspace:WaitForChild("RonetriumV4", 60)
			local musket = r4 and r4:WaitForChild("Musket", 60)
			if musket then
				GunEvent = musket:WaitForChild("GunEvent", 60)
				ShootKey = musket:WaitForChild("ShootKey", 60)
			end
		end)
	end)

	--// ESP target auto shoot
	local function clearAimESP()
		if espHighlight then
			pcall(function() espHighlight:Destroy() end)
			espHighlight = nil
		end
		if espBillboard then
			pcall(function() espBillboard:Destroy() end)
			espBillboard = nil
		end
		if espRespawnConn then
			pcall(function() espRespawnConn:Disconnect() end)
			espRespawnConn = nil
		end
	end

	local function attachAimESP(player)
		clearAimESP()
		selectedPlayer = player
		if not player then return end
		local char = player.Character
		if not char then return end
		if char:FindFirstChild("RNET_SilentAim_HL") then char.RNET_SilentAim_HL:Destroy() end

		espHighlight = Instance.new("Highlight")
		espHighlight.Name = "RNET_SilentAim_HL"
		espHighlight.FillColor = Color3.fromRGB(255, 40, 40)
		espHighlight.OutlineColor = Color3.fromRGB(255, 255, 255)
		espHighlight.FillTransparency = 0.55
		espHighlight.OutlineTransparency = 0
		espHighlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		espHighlight.Adornee = char
		espHighlight.Parent = char

		local head = char:FindFirstChild("Head")
		if head then
			espBillboard = Instance.new("BillboardGui")
			espBillboard.Name = "RNET_SilentAim_GUI"
			espBillboard.Adornee = head
			espBillboard.Size = UDim2.new(0, 160, 0, 18)
			espBillboard.StudsOffset = Vector3.new(0, 3.6, 0)
			espBillboard.AlwaysOnTop = true
			espBillboard.ResetOnSpawn = false
			espBillboard.Parent = head
			local label = Instance.new("TextLabel")
			label.Size = UDim2.new(1, 0, 1, 0)
			label.BackgroundTransparency = 1
			label.Text = "[Auto Shoot] " .. player.Name
			label.TextColor3 = Color3.fromRGB(255, 60, 60)
			label.TextStrokeTransparency = 0
			label.Font = Enum.Font.GothamBold
			label.TextSize = 12
			label.Parent = espBillboard
		end

		espRespawnConn = player.CharacterAdded:Connect(function(c)
			if Library._destroyed then return end
			task.wait(0.6)
			if selectedPlayer == player then attachAimESP(player) end
		end)
	end

	local function getPlayerNames()
		local names = {}
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer then table.insert(names, plr.Name) end
		end
		return names
	end

	Target:CreateSection("Musket Auto Shoot")

	local AimTargetDropdown = Target:CreateDropdown({
		Name = "Select Auto Shoot Target",
		Options = getPlayerNames(),
		Default = "None",
		Flag = "MusketSilentAimTarget",
		Icon = "crosshair",
		Callback = function(option) selectedAimName = option or "None" end,
	})

	Target:CreateButton({
		Name = "Refresh Auto Shoot List",
		Icon = "refresh-cw",
		Callback = function()
			pcall(function() AimTargetDropdown:Refresh(getPlayerNames()) end)
			Notify("Auto Shoot", "Player list refreshed", 4, "refresh-cw")
		end,
	})

	Target:CreateButton({
		Name = "Execute Auto Shoot Target",
		Icon = "locate-fixed",
		Tooltip = "Lock auto shoot + ESP to the selected player (select None to clear)",
		Callback = function()
			if not selectedAimName or selectedAimName == "None" or selectedAimName == "" then
				clearAimESP()
				selectedPlayer = nil
				Notify("Auto Shoot", "Target cleared", 4, "x")
				return
			end
			local player = Players:FindFirstChild(selectedAimName)
			if not player or player == LocalPlayer then
				Notify("Auto Shoot", "Player not found! Use Refresh Auto Shoot List first.", 5, "triangle-alert")
				return
			end
			attachAimESP(player)
			Notify("Auto Shoot", "Target locked: " .. player.Name .. " - hold Musket + shoot mode, then enable Auto Shoot", 6, "locate-fixed")
		end,
	})

	Target:CreateToggle({
		Name = "Enable Auto Shoot Musket",
		Default = false,
		Flag = "MusketAutoShootToggle",
		Icon = "target",
		Tooltip = "Hold the Musket, switch it to shoot/fire mode, then enable - it auto-fires at the locked target (or nearest enemy) within the set range",
		Callback = function(Value)
			autoShootOn = Value
			Notify("Auto Shoot", Value and "Auto Shoot Musket: ON" or "Auto Shoot Musket: OFF", 5, Value and "target" or "x")
		end,
	})

	Target:CreateSlider({
		Name = "Auto Shoot Range",
		Min = 20,
		Max = 400,
		Default = 100,
		Rounding = 0,
		Suffix = " studs",
		Flag = "MusketAutoShootRange",
		Icon = "ruler",
		Tooltip = "Auto shoot only fires at players inside this distance",
		Callback = function(Value) autoShootRange = Value end,
	})

	--// LOOP AUTO SHOOT: menembak otomatis sesuai jarak + auto reload
	task.spawn(function()
		while true do
			task.wait(0.35)
			if Library._destroyed then return end
			if not autoShootOn then continue end
			if not (GunEvent and ShootKey) then continue end

			local char = LocalPlayer.Character
			if not char or char:GetAttribute("GunReload") then continue end

			--// musket harus dipegang (equipped)
			local tool = char:FindFirstChild("Musket")
			if not tool then continue end

			--// auto reload saat peluru habis
			local loaded = tool:GetAttribute("Loaded")
			if loaded == false then
				pcall(function() GunEvent:FireServer("Reload") end)
				task.wait(0.6)
				continue
			elseif loaded ~= true then
				continue
			end

			local head = char:FindFirstChild("Head")
			local myPos = head and head.Position or char:GetPivot().Position

			--// 1) PRIORITAS: target yang dipilih (Execute) selama masih dalam range
			local chosenPart = nil
			if selectedPlayer then
				local c = selectedPlayer.Character
				local hum = c and c:FindFirstChildOfClass("Humanoid")
				local part = c and (c:FindFirstChild("Head") or c:FindFirstChild("Torso") or c:FindFirstChild("UpperTorso") or c:FindFirstChild("HumanoidRootPart"))
				if hum and hum.Health > 0 and part and (myPos - part.Position).Magnitude <= autoShootRange then
					chosenPart = part
				end
			end

			--// 2) fallback: musuh terdekat dalam range
			if not chosenPart then
				local bestDist = autoShootRange
				for _, p in ipairs(Players:GetPlayers()) do
					if p ~= LocalPlayer and p.Character then
						local hum = p.Character:FindFirstChildOfClass("Humanoid")
						local part = p.Character:FindFirstChild("Head") or p.Character:FindFirstChild("Torso") or p.Character:FindFirstChild("UpperTorso") or p.Character:FindFirstChild("HumanoidRootPart")
						if hum and hum.Health > 0 and part then
							local d = (myPos - part.Position).Magnitude
							if d < bestDist then bestDist = d chosenPart = part end
						end
					end
				end
			end

			--// tembak: ShootKey token -> GunEvent "Hit" ke posisi target
			if chosenPart then
				pcall(function()
					local key = ShootKey:InvokeServer()
					local hitPos = chosenPart.Position
					local normal = hitPos - myPos
					if normal.Magnitude > 0.001 then normal = normal.Unit else normal = Vector3.new(0, 1, 0) end
					GunEvent:FireServer("Hit", key, chosenPart, hitPos, normal, {
						Start = myPos,
						Offset = CFrame.new(chosenPart.Position):ToObjectSpace(CFrame.new(hitPos)),
					})
				end)
				task.wait(0.9)
			end
		end
	end)

	table.insert(Window._extraCleanups, function()
		autoShootOn = false
		clearAimESP()
	end)
end

Target:CreateSection("Player menu")
pcall(function() Workspace.FallenPartsDestroyHeight = -50000 end)

--// ---------- ONE HIT (separate scope) ----------
do
	local IgnoredItems2 = {
		["Drink"] = true, ["Doughnut"] = true, ["Hamburger"] = true, ["Food"] = true, ["Subway"] = true,
		["KeyCard"] = true, ["BallNChainTool"] = true, ["Broom"] = true, ["BlindFold"] = true,
		["Rope"] = true, ["Handcuffs (fugitive)"] = true, ["Flashlight"] = true, ["Board"] = true, ["Grab"] = true,
	}

	Target:CreateKeybind({
		Name = "One Hit (Target/Player)",
		CurrentKeybind = "F",
		HoldToInteract = false,
		Flag = "OneHitKeybind",
		Icon = "swords",
		Callback = function()
			pcall(function()
				if LocalPlayer.Character and LocalPlayer.Backpack then
					for _, tool in pairs(LocalPlayer.Backpack:GetChildren()) do
						if tool:IsA("Tool") and not IgnoredItems2[tool.Name] then
							tool.Parent = LocalPlayer.Character
						end
					end
					for _, tool in pairs(LocalPlayer.Character:GetChildren()) do
						if tool:IsA("Tool") and not IgnoredItems2[tool.Name] then
							tool:Activate()
						end
					end
					Notify("Information Alert", "One Hit has been triggered!", 3, "swords")
				end
			end)
		end,
	})
end

--// ---------- NOCLIP (separate scope + cleanup) ----------
do
	local noclipEnabled = false
	local noclipConnection = nil

	local function setNoclip(state)
		noclipEnabled = state
		if state then
			noclipConnection = RunService.Heartbeat:Connect(function()
				if Library._destroyed then
					if noclipConnection then noclipConnection:Disconnect() noclipConnection = nil end
					return
				end
				local character = LocalPlayer.Character
				if character then
					for _, part in ipairs(character:GetDescendants()) do
						if part:IsA("BasePart") then part.CanCollide = false end
					end
				end
			end)
			Notify("Noclip", "Noclip has been turned ON", 4, "ghost")
		else
			if noclipConnection then noclipConnection:Disconnect() noclipConnection = nil end
			local character = LocalPlayer.Character
			if character then
				for _, part in ipairs(character:GetDescendants()) do
					if part:IsA("BasePart") then part.CanCollide = true end
				end
			end
			Notify("Noclip", "Noclip has been turned OFF", 4, "shield-off")
		end
	end

	Target:CreateToggle({
		Name = "Noclip [Working]",
		Default = false,
		Flag = "NoclipToggleFlag",
		Icon = "ghost",
		Callback = function(Value) setNoclip(Value) end,
	})

	table.insert(Window._extraCleanups, function()
		noclipEnabled = false
		if noclipConnection then pcall(function() noclipConnection:Disconnect() end) noclipConnection = nil end
		pcall(function()
			local character = LocalPlayer.Character
			if character then
				for _, part in ipairs(character:GetDescendants()) do
					if part:IsA("BasePart") then part.CanCollide = true end
				end
			end
		end)
	end)
end

--// ---------- AUTO CHASE (separate scope) ----------
--// Deteksi player terdekat, kalau ada di sekitar (dalam jarak trigger)
--// akan teleport ke belakang player tersebut. Jarak teleport dibuat kecil
--// supaya anti-TP tidak mengembalikan kita ke lokasi yang sesuai.
do
	local chaseOn = false
	local behindDistance = 3
	local triggerDistance = 12
	local lastChase = 0

	local function getNearestTarget(myPos)
		local best, bestDist = nil, math.huge
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer and player.Character then
				local thrp = player.Character:FindFirstChild("HumanoidRootPart") or player.Character:FindFirstChild("Torso")
				local thum = player.Character:FindFirstChildOfClass("Humanoid")
				if thrp and thum and thum.Health > 0 then
					local d = (myPos - thrp.Position).Magnitude
					if d < bestDist then
						bestDist = d
						best = thrp
					end
				end
			end
		end
		return best, bestDist
	end

	Target:CreateSection("Auto Chase")

	Target:CreateToggle({
		Name = "Auto Chase (Behind Nearest Player)",
		Default = false,
		Flag = "AutoChaseToggle",
		Icon = "footprints",
		Tooltip = "Follows the nearest player by teleporting a few studs behind them",
		Callback = function(Value)
			chaseOn = Value
			Notify("Auto Chase", Value and "Auto Chase: ON" or "Auto Chase: OFF", 5, Value and "footprints" or "x")
		end,
	})

	Target:CreateSlider({
		Name = "Chase Behind Distance",
		Min = 2,
		Max = 6,
		Default = 3,
		Rounding = 1,
		Suffix = " studs",
		Flag = "AutoChaseBehind",
		Icon = "move-horizontal",
		Callback = function(Value) behindDistance = Value end,
	})

	Target:CreateSlider({
		Name = "Chase Trigger Range",
		Min = 5,
		Max = 25,
		Default = 12,
		Rounding = 0,
		Suffix = " studs",
		Flag = "AutoChaseTrigger",
		Icon = "radar",
		Tooltip = "Only chase if the nearest player is inside this range (keep it small so the anti-cheat is happy)",
		Callback = function(Value) triggerDistance = Value end,
	})

	task.spawn(function()
		while true do
			task.wait(0.35)
			if Library._destroyed then return end
			if chaseOn then
				pcall(function()
					local char = LocalPlayer.Character
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					local hum = char and char:FindFirstChildOfClass("Humanoid")
					if not (char and hrp and hum and hum.Health > 0) then return end
					local torso, dist = getNearestTarget(hrp.Position)
					if not torso or dist > triggerDistance then return end
					if tick() - lastChase < 0.25 then return end
					lastChase = tick()
					--// teleport kecil: beberapa studs di belakang player, menghadap ke player
					local behindPos = torso.Position - (torso.CFrame.LookVector * behindDistance) + Vector3.new(0, 0.25, 0)
					hrp.CFrame = CFrame.new(behindPos, Vector3.new(torso.Position.X, behindPos.Y, torso.Position.Z))
					hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
					hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
				end)
			end
		end
	end)
end

--// ==========================================================
--// FINAL
--// ==========================================================

task.spawn(function()
    task.wait(1)
    if Library._destroyed then return end
    local done = false
    local conn
    conn = LocalPlayer.CharacterAdded:Connect(function(c)
        if done then return end
        done = true
        if conn then pcall(function() conn:Disconnect() end) end
        local h = c:WaitForChild("Humanoid", 5)
        if h then
            task.wait(0.4)
            Library:Notify("Character reset, speed normalized", 3, "Startup", "refresh-cw")
        end
    end)
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local ok = false
    if hum then ok = pcall(function() hum.Health = 0 end) end
    if (not ok or not hum) and char then
        pcall(function() char:BreakJoints() end)
    end
    task.delay(8, function()
        if not done and conn then pcall(function() conn:Disconnect() end) end
    end)
end)

Notify("Notification Alert", "Thank you for using this script", 5, "bell")
task.wait(0.1)
Notify("Notification Alert", "This script is still in beta stage so there are many bugs", 5, "megaphone")
