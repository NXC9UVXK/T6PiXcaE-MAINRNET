--[[ Ro-netrium Hub - Survive Area 51 V3.7 ]]
--[[ Powered by Ro-Netrium Library V5.9.1 ]]
--[[ V3.7: Supply Detector = PERSISTENT spawn cycle timer - Status/Time keeps running
    after someone takes the supply (never goes back to '-') and only resets to 0
    when the NEXT supply spawns + new "Next in:" countdown row (spawn cycle = 120s) ]]

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

--// LOAD RO-NETRIUM LIBRARY (latest version)
local okLib, Library = pcall(function()
    return loadstring(game:HttpGet("https://raw.githubusercontent.com/NXC9UVXK/LEKz4VKd-BASERNET/refs/heads/main/jyoVHJa8-Library.luau"))()
end)
if not okLib or type(Library) ~= "table" then
    local msg = "Failed to load Ro-netrium Library: " .. tostring(Library)
    local env = (typeof(getgenv) == "function" and getgenv()) or _G
    local prev = type(env) == "table" and (env.ZethHubLibrary or env.RoNetLibrary) or nil
    if type(prev) == "table" and type(prev.Notify) == "function" then
        pcall(function() prev:Notify(msg, 8, "Ro-netrium", "x-circle") end)
    else
        pcall(function()
            game:GetService("StarterGui"):SetCore("SendNotification", {
                Title = "Ro-netrium", Text = msg, Duration = 8,
            })
        end)
    end
    return
end

local execName = (type(identifyexecutor) == "function" and identifyexecutor()) or "Executor"
Library.ToggleKey = Enum.KeyCode.LeftControl

local Window = Library:CreateWindow({
    Title = "Ro-Netrium",
    Subtitle = "By Zaycapcay & Zeutron Team | " .. execName,
    Tags = {
        { Text = "Area 51", Icon = "gamepad-2", Color = Color3.fromRGB(255, 204, 0), TextColor = Color3.new(0, 0, 0) },
        { Text = "RNET-A15", Icon = "sparkles", Color = Color3.fromRGB(46, 230, 110), TextColor = Color3.new(0, 0, 0) },
        { Text = "NEW PATCH", Icon = "sparkles", Color = Color3.fromRGB(7, 255, 0), TextColor = Color3.new(0, 0, 0) },
    },
    QuickBar = true, NetStatsBar = true, InfoTab = true, ToolsTab = true, ThemeTab = true, SaveLoad = true,
    ConfirmTitle = "Ro-Netrium", ConfirmSubtitle = "Close Ro-Netrium? Unsaved changes will be lost",
})
if not Window then return end

-- // [1b] DEFAULT THEME = AURORA
pcall(function() Library:SetTheme("Matrix") end)
pcall(function()
    local tp = Library._elements and Library._elements["RoNet_ThemePreset"]
    if tp and tp.Object and tp.Object.Set then tp.Object:Set("Matrix") end
    local rb = Library._elements and Library._elements["RoNet_Rainbow"]
    if rb and rb.Object and rb.Object.Set then rb.Object:Set(false) end
end)

Library:Notify("Ro-Netrium Successfully Loaded!", 5, "Ro-Netrium", "info")

--// ==========================================================
--// SAFE HELPERS
--// ==========================================================
local function notify(msg, icon)
    Library:Notify(msg, 3, "Ro-netrium", icon or "info")
end

local function getChar() return LocalPlayer.Character end
local function getHRP()
    local c = getChar()
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function findPath(root, ...)
    local cur = root
    for _, name in ipairs({ ... }) do
        if not cur then return nil end
        cur = cur:FindFirstChild(name)
    end
    return cur
end

local function fireTouch(part)
    local hrp = getHRP()
    if not hrp or not part then return false end
    if type(firetouchinterest) ~= "function" then return false end
    pcall(firetouchinterest, hrp, part, 0)
    pcall(firetouchinterest, hrp, part, 1)
    return true
end

local function firePrompt(prompt)
    if not prompt or type(fireproximityprompt) ~= "function" then return false end
    return pcall(fireproximityprompt, prompt)
end

local function teleport(cf)
    local hrp = getHRP()
    if hrp then hrp.CFrame = cf return true end
    return false
end

local function runExternal(url, name)
    task.spawn(function()
        local ok, src = pcall(function() return game:HttpGet(url) end)
        if not ok or type(src) ~= "string" or src == "" then
            notify("Failed to fetch: " .. name, "x-circle") return
        end
        local chunk = loadstring(src)
        if not chunk then notify("Load error: " .. name, "x-circle") return end
        local ran = pcall(chunk)
        notify(ran and ("Executed: " .. name) or ("Error: " .. name), ran and "check-circle" or "x-circle")
    end)
end

--// Loop manager
local Loops = {}
local function StartLoop(key, interval, fn)
    if Loops[key] then return end
    Loops[key] = true
    task.spawn(function()
        while Loops[key] and not Library._destroyed do
            pcall(fn)
            task.wait(interval)
        end
        Loops[key] = false
    end)
end
local function StopLoop(key) Loops[key] = false end

local function LoopToggle(tab, name, icon, flag, tooltip, interval, fn)
    return tab:CreateToggle({
        Name = name, Icon = icon, Flag = flag, Default = false, Tooltip = tooltip,
        Callback = function(v)
            if v then StartLoop(flag, interval, fn) else StopLoop(flag) end
        end,
    })
end

--// Gun helpers
local HIT_VECTOR = Vector3.new(0.93720120191574, -0.3045220375061, -0.17005980014801)

local function getGunTool(toolName, charOnly)
    local containers = { getChar() }
    if not charOnly then
        table.insert(containers, LocalPlayer:FindFirstChildOfClass("Backpack"))
    end
    for _, container in ipairs(containers) do
        if container then
            for _, tool in ipairs(container:GetChildren()) do
                if tool:IsA("Tool") and tool:FindFirstChild("GunScript_Server")
                    and (not toolName or tool.Name == toolName) then
                    return tool
                end
            end
        end
    end
    return nil
end

local function inflict(tool, humanoid)
    if not tool or not humanoid or not humanoid.Parent then return end
    local head = humanoid.Parent:FindFirstChild("Head")
    local remote = findPath(tool, "GunScript_Server", "InflictTarget")
    if head and remote then
        pcall(function()
            remote:FireServer("Head", humanoid, head, tool, HIT_VECTOR)
        end)
    end
end

local function modifyGuns(applyFn, label)
    if type(getgc) ~= "function" then
        notify("getgc is not supported on this executor", "x-circle") return
    end
    local count = 0
    for _, obj in next, getgc(true) do
        if type(obj) == "table" and rawget(obj, "AmmoPerClip") then
            pcall(applyFn, obj)
            count += 1
        end
    end
    notify(label .. " → " .. count .. " guns", "check-circle")
end

--// ==========================================================
--// [FEATURE] DESTROY AC DECOYS (ONCE ON LOAD)
--// ==========================================================
local function destroyACParts()
    local n = 0
    local children = Workspace:GetChildren()
    local idx160 = children[160]
    if idx160 then
        pcall(function() idx160:Destroy() end)
        n += 1
    end
    for _, obj in ipairs(children) do
        if obj.Parent and (obj.Name == "SupplyBall" or obj.Name == "SupplyBox" or obj.Name == "SupplyCrate") then
            pcall(function() obj:Destroy() end)
            n += 1
        end
    end
    return n
end

--// ==========================================================
--// TAB: MAIN
--// ==========================================================
local MainTab = Window:CreateTab("Main", "home")

MainTab:CreateSection("Anti-Cheat Cleanup")

MainTab:CreateButton({
    Name = "Destroy AC Decoys (Once)", Icon = "trash-2",
    Tooltip = "Already runs automatically once on script load. Click manually only if decoys respawn.",
    Callback = function()
        local n = destroyACParts()
        notify("Destroyed " .. n .. " AC decoys", "check-circle")
    end,
})

MainTab:CreateParagraph({
    Title = "Decoys vs Real Supplies",
    Content = "The 3 supply-like named objects + child #160 at map start are ANTI-CHEAT decoys, so they are destroyed once on load. REAL supplies that spawn afterwards remain and can be collected via the Supply buttons in the Misc tab.",
    Icon = "info",
})

MainTab:CreateSection("Anti-Cheat Bypass")

local AC_CHILD_NAMES = { CheckUnlock = true, Maze = true, Save = true }
local acMaxChildConn, acMaxCharConn = nil, nil

local function stripACChildren(char)
    for _, child in ipairs(char:GetChildren()) do
        if AC_CHILD_NAMES[child.Name] then
            pcall(function() child:Destroy() end)
        end
    end
end

local function hookCharacterAC(char)
    if acMaxChildConn then acMaxChildConn:Disconnect() acMaxChildConn = nil end
    stripACChildren(char)
    acMaxChildConn = char.ChildAdded:Connect(function(child)
        if AC_CHILD_NAMES[child.Name] then
            pcall(function() child:Destroy() end)
        end
    end)
end

local function unhookAC()
    if acMaxChildConn then acMaxChildConn:Disconnect() acMaxChildConn = nil end
    if acMaxCharConn then acMaxCharConn:Disconnect() acMaxCharConn = nil end
end

local bypassPart = nil
local function ensureBypassPart()
    if bypassPart and bypassPart.Parent then return bypassPart end
    bypassPart = Workspace:FindFirstChild("AntiCheatBypass")
    if not bypassPart then
        local p = Instance.new("Part")
        p.Name = "AntiCheatBypass"
        p.Anchored = true
        p.Locked = true
        p.CanCollide = false
        p.Transparency = 1
        p.Size = Vector3.new(35, 2, 35)
        p.Position = Vector3.new(624, 1143.7354695, 747)
        p.Parent = Workspace
        bypassPart = p
    end
    return bypassPart
end

local acMaxToggle = MainTab:CreateToggle({
    Name = "Bypass AC MAX (Recommended)", Icon = "shield-check", Flag = "BypassACMax", Default = false,
    Tooltip = "Hook ChildAdded (instant destroy) + per-frame sweep + touch bypass part + auto re-hook on respawn",
    Callback = function(v)
        if v then
            local c = getChar()
            if c then hookCharacterAC(c) end
            acMaxCharConn = LocalPlayer.CharacterAdded:Connect(function(char)
                task.wait(0.2)
                if Library.Flags.BypassACMax then hookCharacterAC(char) end
            end)
            StartLoop("BypassACMax", 0, function()
                local c = getChar()
                if c then stripACChildren(c) end
                fireTouch(ensureBypassPart())
            end)
        else
            StopLoop("BypassACMax")
            unhookAC()
        end
    end,
})

LoopToggle(MainTab, "Bypass Anti-Cheat 1 (Legacy)", "shield", "BypassAC1",
    "Legacy method: sweep CheckUnlock/Maze/Save every 0.03s", 0.03, function()
        local c = getChar()
        if c then stripACChildren(c) end
    end)

LoopToggle(MainTab, "Bypass Anti-Cheat 2 (Legacy)", "shield", "BypassAC2",
    "Backup method: touch bypass part only", 0, function()
        fireTouch(ensureBypassPart())
    end)

--// [V3.6] SAFE RESPAWN TELEPORT - instant CFrame teleport on death/reset
--// Updated: the old multi-waypoint tween route is gone. After death/reset the
--// character is teleported to ONE location only: CFrame.new(624, 1149, 750).
local RESPAWN_CFRAME = CFrame.new(624, 1149, 750)
local safeRespawnConn = nil
local safeRespawnBusy = false

local function playSafeRespawnRoute(char)
    if safeRespawnBusy then return end
    safeRespawnBusy = true
    task.spawn(function()
        local hrp = char:WaitForChild("HumanoidRootPart", 10)
        if hrp then
            task.wait(0.35) -- let the character fully load first (safe check)
            if Library.Flags.SafeRespawn and not Library._destroyed then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    hrp.CFrame = RESPAWN_CFRAME
                end
            end
        end
        safeRespawnBusy = false
    end)
end

local function connectSafeRespawn()
    if safeRespawnConn then return end
    safeRespawnConn = LocalPlayer.CharacterAdded:Connect(playSafeRespawnRoute)
end

local function disconnectSafeRespawn()
    if safeRespawnConn then safeRespawnConn:Disconnect() safeRespawnConn = nil end
end

MainTab:CreateToggle({
    Name = "Safe Respawn Teleport", Icon = "map-pin", Flag = "SafeRespawn", Default = true,
    Tooltip = "On respawn (after death/reset): instantly teleports you to (624, 1149, 750) only. Turn off if you prefer the normal spawn position.",
    Callback = function(v)
        if v then connectSafeRespawn() else disconnectSafeRespawn() end
    end,
})
-- hook the default (ON) state even if the library does not fire callbacks for defaults
if Library.Flags == nil or Library.Flags.SafeRespawn == nil or Library.Flags.SafeRespawn == true then
    connectSafeRespawn()
end

MainTab:CreateSection("Visuals")

MainTab:CreateButton({
    Name = "No Fog", Icon = "sun",
    Callback = function()
        pcall(function()
            Lighting.FogEnd = 100000
            Lighting.FogStart = 0
            Lighting.ClockTime = 14
            Lighting.Brightness = 2
            Lighting.GlobalShadows = false
        end)
        notify("Fog removed", "check-circle")
    end,
})

MainTab:CreateButton({
    Name = "Night Vision (Fullbright)", Icon = "eye",
    Callback = function()
        runExternal("https://rawscripts.net/raw/Universal-Script-fullbright-1324", "Fullbright")
    end,
})

MainTab:CreateButton({
    Name = "Auto Reporter", Icon = "flag",
    Callback = function()
        runExternal("https://rawscripts.net/raw/Universal-Script-OPEN-SOURCE-Universal-Auto-Report-Script-11095", "Auto Reporter")
    end,
})

--// ==========================================================
--// ==========================================================
--// [V3.4] PORTAL / EVENT MONITOR PANEL (own quick-bar style panel)
--// ==========================================================
MainTab:CreateSection("Portal / Event Monitor")

--// Event cycle: portal maps appear in Workspace while their event runs and are
--// removed when it ends. Random events (Blackout / AllDoorsOpen / CultistSiren)
--// can be SKIPPED by the game - the next portal then spawns directly, so those
--// spots always have 2 predictions (RandomEvent OR the next portal).
local EVENT_CYCLE = {
    { name = "Castle",           kind = "Portal",      gun = "Scarecrow's Skull", markers = { { nil, "Castle" } } },
    { name = "DeadGround",       kind = "Portal",      gun = "LXD",               markers = { { nil, "DeadGround" } } },
    { name = "Blackout",         kind = "RandomEvent", gun = "-",                 markers = { { "RandomEvent", "Blackout" } } },
    { name = "NightCity",        kind = "Portal",      gun = "Corrupted Rifle",   markers = { { nil, "NightCity" } } },
    { name = "AllDoorsOpen",     kind = "RandomEvent", gun = "-",                 markers = { { "RandomEvent", "AllDoorsOpen" } } },
    { name = "CyberLand",        kind = "Portal",      gun = "Mech O' Matic",     markers = { { nil, "CyberLand" } } },
    { name = "MazeWorld",        kind = "Portal",      gun = "Dual LX3",          markers = { { nil, "MazeWorld" } } },
    { name = "Cultist",          kind = "RandomEvent", gun = "-",                      markers = { { "RandomEvent", "CultistSiren" }, { nil, "Cultist" } } },
    { name = "CorruptedZone",    kind = "Portal",      gun = "RGB",               markers = { { nil, "CorruptedZone" }, { nil, "CorruptedZone" } } },
}

local UserInputService = game:GetService("UserInputService")

local epState = { seqPos = nil, activeIdx = nil, activeKey = nil, activeName = nil, activeSince = nil }
local epSeen = {}

local function epMarkerPresent(slot)
    for _, m in ipairs(slot.markers) do
        local container = Workspace
        if m[1] then container = Workspace:FindFirstChild(m[1]) end
        if container and container:FindFirstChild(m[2]) then return true end
    end
    return false
end

local function epResolveIdx(key)
    local n = #EVENT_CYCLE
    if epState.seqPos then
        for step = 1, n do
            local i = ((epState.seqPos + step - 1) % n) + 1
            if EVENT_CYCLE[i].markers[1][2] == key then return i end
        end
    end
    for i, slot in ipairs(EVENT_CYCLE) do
        if slot.markers[1][2] == key then return i end
    end
    return nil
end

local function epFmt(sec)
    sec = math.max(0, math.floor(sec))
    if sec >= 60 then
        return string.format("%dm %02ds", math.floor(sec / 60), sec % 60)
    end
    return sec .. "s"
end

local function epScan()
    local now = os.clock()
    local present = {}
    for _, slot in ipairs(EVENT_CYCLE) do
        local key = slot.markers[1][2]
        if present[key] == nil then present[key] = epMarkerPresent(slot) end
        if present[key] then
            if epSeen[key] == nil then epSeen[key] = now end
        else
            epSeen[key] = nil
        end
    end
    -- active marker = the most recently seen one (random events win ties)
    local activeKey, bestSeen = nil, -1
    for _, slot in ipairs(EVENT_CYCLE) do
        local key = slot.markers[1][2]
        if epSeen[key] then
            local seen = epSeen[key] + (slot.kind == "RandomEvent" and 0.001 or 0)
            if seen > bestSeen then activeKey, bestSeen = key, seen end
        end
    end
    if epState.activeKey ~= activeKey then
        if epState.activeKey then
            -- remember where we are in the cycle (used for the next-map prediction)
            epState.seqPos = epState.activeIdx
        end
        epState.activeKey = activeKey
        epState.activeIdx = activeKey and epResolveIdx(activeKey) or nil
        epState.activeName = epState.activeIdx and EVENT_CYCLE[epState.activeIdx].name or nil
        epState.activeSince = activeKey and epSeen[activeKey] or nil
        if epState.activeIdx then epState.seqPos = epState.activeIdx end
    end
end

local function epPredictNext()
    local from = epState.activeIdx or epState.seqPos
    if not from then return nil end
    local n = #EVENT_CYCLE
    local first = (from % n) + 1
    local out = { first }
    if EVENT_CYCLE[first].kind == "RandomEvent" then
        table.insert(out, (first % n) + 1)
    end
    return out
end

--// best-effort: read the game's own event countdown from PlayerGui labels
local EP_TIMER_KEYWORDS = { "event", "portal", "next", "boss", "map", "wave", "RandomEvent" }
local function epScanGameTimer()
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if not pg then return nil end
    local best, bestScore = nil, 0
    for _, gui in ipairs(pg:GetChildren()) do
        if gui:IsA("ScreenGui") then
            for _, d in ipairs(gui:GetDescendants()) do
                if d:IsA("TextLabel") and type(d.Text) == "string" then
                    local t = d.Text
                    if #t > 0 and #t < 60
                        and (t:find("%d+:%d%d") or t:find("%d+%s*[Ss]ec") or t:find("%d+%s*[Mm]in")) then
                        local lower = string.lower(t)
                        local score = 1
                        for _, kw in ipairs(EP_TIMER_KEYWORDS) do
                            if lower:find(kw, 1, true) then score += 2 break end
                        end
                        if score > bestScore then best, bestScore = t, score end
                    end
                end
            end
        end
    end
    return best
end

--// panel GUI (drag it anywhere via the title bar)
local eventPanelGui = nil
local epCurName, epCurGun, epCurType, epCurStatus
local epNextName, epNextGun, epNextType, epNextIn
local epCloseBtn, epRefreshBtn, epDragConn

do
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if pg then
        local old = pg:FindFirstChild("RN51_EventPanel")
        if old then old:Destroy() end
    end

    eventPanelGui = Instance.new("ScreenGui")
    eventPanelGui.Name = "RN51_EventPanel"
    eventPanelGui.ResetOnSpawn = false
    eventPanelGui.DisplayOrder = 999
    eventPanelGui.Enabled = true

    local panel = Instance.new("Frame")
    panel.Name = "Panel"
    panel.Size = UDim2.new(0, 270, 0, 252)
    panel.Position = UDim2.new(1, -285, 0.5, -126)
    panel.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
    panel.BorderSizePixel = 0
    panel.Active = true
    panel.Parent = eventPanelGui
    Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 8)
    local panelStroke = Instance.new("UIStroke", panel)
    panelStroke.Color = Color3.fromRGB(70, 70, 80)
    panelStroke.Thickness = 1

    local titleBar = Instance.new("Frame")
    titleBar.Name = "TitleBar"
    titleBar.Size = UDim2.new(1, 0, 0, 32)
    titleBar.BackgroundColor3 = Color3.fromRGB(32, 32, 38)
    titleBar.BorderSizePixel = 0
    titleBar.Parent = panel
    Instance.new("UICorner", titleBar).CornerRadius = UDim.new(0, 8)

    local panelTitle = Instance.new("TextLabel")
    panelTitle.Size = UDim2.new(1, -50, 0, 15)
    panelTitle.Position = UDim2.new(0, 10, 0, 3)
    panelTitle.BackgroundTransparency = 1
    panelTitle.Text = "EVENT MONITOR"
    panelTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
    panelTitle.Font = Enum.Font.GothamBold
    panelTitle.TextSize = 13
    panelTitle.TextXAlignment = Enum.TextXAlignment.Left
    panelTitle.Parent = titleBar

    local panelSub = Instance.new("TextLabel")
    panelSub.Size = UDim2.new(1, -50, 0, 12)
    panelSub.Position = UDim2.new(0, 10, 0, 17)
    panelSub.BackgroundTransparency = 1
    panelSub.Text = "Survive Area 51 | Live Portal Status"
    panelSub.TextColor3 = Color3.fromRGB(140, 140, 148)
    panelSub.Font = Enum.Font.Gotham
    panelSub.TextSize = 10
    panelSub.TextXAlignment = Enum.TextXAlignment.Left
    panelSub.Parent = titleBar

    epCloseBtn = Instance.new("TextButton")
    epCloseBtn.Size = UDim2.new(0, 24, 0, 24)
    epCloseBtn.Position = UDim2.new(1, -28, 0, 4)
    epCloseBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
    epCloseBtn.Text = "X"
    epCloseBtn.TextColor3 = Color3.fromRGB(255, 120, 120)
    epCloseBtn.Font = Enum.Font.GothamBold
    epCloseBtn.TextSize = 12
    epCloseBtn.BorderSizePixel = 0
    epCloseBtn.Parent = titleBar
    Instance.new("UICorner", epCloseBtn).CornerRadius = UDim.new(0, 6)

    local function epSectionHeader(y, text, color)
        local h = Instance.new("TextLabel")
        h.Size = UDim2.new(1, -20, 0, 14)
        h.Position = UDim2.new(0, 10, 0, y)
        h.BackgroundTransparency = 1
        h.Text = text
        h.TextColor3 = color
        h.Font = Enum.Font.GothamBold
        h.TextSize = 11
        h.TextXAlignment = Enum.TextXAlignment.Left
        h.Parent = panel
    end

    local function epRow(y, keyText)
        local k = Instance.new("TextLabel")
        k.Size = UDim2.new(0, 58, 0, 14)
        k.Position = UDim2.new(0, 10, 0, y)
        k.BackgroundTransparency = 1
        k.Text = keyText
        k.TextColor3 = Color3.fromRGB(150, 150, 158)
        k.Font = Enum.Font.Gotham
        k.TextSize = 11
        k.TextXAlignment = Enum.TextXAlignment.Left
        k.Parent = panel
        local v = Instance.new("TextLabel")
        v.Size = UDim2.new(1, -84, 0, 14)
        v.Position = UDim2.new(0, 72, 0, y)
        v.BackgroundTransparency = 1
        v.Text = "-"
        v.TextColor3 = Color3.fromRGB(235, 235, 240)
        v.Font = Enum.Font.GothamMedium
        v.TextSize = 11
        v.TextXAlignment = Enum.TextXAlignment.Left
        v.TextTruncate = Enum.TextTruncate.AtEnd
        v.Parent = panel
        return v
    end

    epSectionHeader(38, "CURRENT MAP / EVENT", Color3.fromRGB(255, 204, 0))
    epCurName = epRow(56, "Map:")
    epCurGun = epRow(72, "Gun:")
    epCurType = epRow(88, "Type:")
    epCurStatus = epRow(104, "Status:")

    epSectionHeader(126, "NEXT MAP (PREDICTION)", Color3.fromRGB(46, 230, 110))
    epNextName = epRow(144, "Map:")
    epNextGun = epRow(160, "Gun:")
    epNextType = epRow(176, "Type:")
    epNextIn = epRow(192, "Next in:")

    epRefreshBtn = Instance.new("TextButton")
    epRefreshBtn.Size = UDim2.new(1, -20, 0, 26)
    epRefreshBtn.Position = UDim2.new(0, 10, 0, 214)
    epRefreshBtn.BackgroundColor3 = Color3.fromRGB(46, 230, 110)
    epRefreshBtn.Text = "REFRESH PANEL"
    epRefreshBtn.TextColor3 = Color3.fromRGB(0, 0, 0)
    epRefreshBtn.Font = Enum.Font.GothamBold
    epRefreshBtn.TextSize = 12
    epRefreshBtn.BorderSizePixel = 0
    epRefreshBtn.Parent = panel
    Instance.new("UICorner", epRefreshBtn).CornerRadius = UDim.new(0, 6)

    -- dragging (title bar)
    local dragging = false
    local dragStart, startPos = nil, nil
    titleBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = panel.Position
        end
    end)
    titleBar.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    epDragConn = UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            panel.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)

    pcall(function()
        eventPanelGui.Parent = LocalPlayer:WaitForChild("PlayerGui", 10)
    end)
end

--// LIVE WORKSPACE STATE ONLY: every row stays '-' until a portal/event
--// marker really exists in the workspace, and resets to '-' the moment
--// the portal closes / the marker is removed (no fake time estimates).
local function epUpdate()
    epScan()
    local now = os.clock()
    if epState.activeIdx then
        local slot = EVENT_CYCLE[epState.activeIdx]
        epCurName.Text = slot.name
        epCurGun.Text = slot.gun
        epCurType.Text = slot.kind
        epCurStatus.Text = "Active " .. epFmt(now - (epState.activeSince or now))

        local preds = epPredictNext()
        if preds then
            local names, guns, kinds = {}, {}, {}
            for _, idx in ipairs(preds) do
                local s = EVENT_CYCLE[idx]
                table.insert(names, s.name)
                table.insert(guns, s.gun)
                table.insert(kinds, s.kind)
            end
            epNextName.Text = table.concat(names, " / ")
            epNextGun.Text = table.concat(guns, " / ")
            epNextType.Text = table.concat(kinds, " / ")
        else
            epNextName.Text = "-"
            epNextGun.Text = "-"
            epNextType.Text = "-"
        end
        local timer = epScanGameTimer()
        epNextIn.Text = timer or "-"
    else
        epCurName.Text = "-"
        epCurGun.Text = "-"
        epCurType.Text = "-"
        epCurStatus.Text = "-"
        epNextName.Text = "-"
        epNextGun.Text = "-"
        epNextType.Text = "-"
        epNextIn.Text = "-"
    end
end

local eventPanelToggle = MainTab:CreateToggle({
    Name = "Show Event Monitor Panel", Icon = "timer", Flag = "EventPanel", Default = true,
    Tooltip = "Live workspace check: Map / Gun / Type / Status appear ONLY while a portal or event really exists in the workspace and reset to '-' when it closes. Next map prediction (2 when a RandomEvent can be skipped) shows only while an event is active. REFRESH button included. Drag it anywhere via the title bar.",
    Callback = function(v)
        if eventPanelGui then eventPanelGui.Enabled = v end
        if v then StartLoop("EventPanelTick", 1, epUpdate) else StopLoop("EventPanelTick") end
    end,
})
-- hook the default (ON) state even if the library does not fire callbacks for defaults
if Library.Flags == nil or Library.Flags.EventPanel == nil or Library.Flags.EventPanel == true then
    if eventPanelGui then eventPanelGui.Enabled = true end
    StartLoop("EventPanelTick", 1, epUpdate)
    pcall(epUpdate)
end

epRefreshBtn.MouseButton1Click:Connect(function()
    pcall(epUpdate)
end)

epCloseBtn.MouseButton1Click:Connect(function()
    if eventPanelGui then eventPanelGui.Enabled = false end
    StopLoop("EventPanelTick")
    pcall(function()
        if eventPanelToggle and eventPanelToggle.Set then eventPanelToggle:Set(false) end
    end)
end)

-- destroy the panel when the library UI is destroyed
task.spawn(function()
    while not Library._destroyed do task.wait(1) end
    if epDragConn then pcall(function() epDragConn:Disconnect() end) end
    if eventPanelGui then pcall(function() eventPanelGui:Destroy() end) end
end)

--// ==========================================================
--// [V3.7] SUPPLY DETECTOR PANEL (live-workspace method, PERSISTENT CYCLE TIMER)
--// Status/Time now KEEPS RUNNING after the supply is picked up by
--// someone else: it starts at 0 the moment a supply spawns, keeps
--// counting while the supply exists AND after it is taken, and only
--// resets to 0 when the NEXT supply spawns. A new "Next in:" row
--// counts down to the next spawn using the game's documented spawn
--// interval (120s / 2 minutes).
--// ==========================================================
MainTab:CreateSection("Supply Detector")

--// Real supplies are marked by workspace.SupplyCrate.SupplyScript and
--// workspace.SupplyBall.SupplyScript (workspace.Ground is checked too)
local SUPPLY_NAMES = { "SupplyCrate", "SupplyBall" }

--// Game description: supplies spawn every 120s (2 minutes). The
--// "Next in:" countdown below is measured from the last spawn.
local SUPPLY_SPAWN_INTERVAL = 180

--// Live spawn timer state: the first time each supply instance is
--// detected we stamp it with os.clock() - a never-seen instance is a
--// NEW spawn and resets the cycle timer to 0. Taken/destroyed instances
--// are forgotten, but the timer itself (spLastSpawnAt) is KEPT, so the
--// Status/Time keeps running after someone takes the supply.
local spFirstSeen = {}     -- [supply Instance] = os.clock() when first detected
local spLastSpawnAt = nil  -- os.clock() of the newest supply spawn (survives pickup)

local function findSupplyObjects()
    -- returns { SupplyCrate = {obj,...}, SupplyBall = {obj,...} }
    local found = {}
    local function addObj(obj)
        local list = found[obj.Name] or {}
        table.insert(list, obj)
        found[obj.Name] = list
    end
    -- direct children of Workspace (workspace.SupplyCrate.SupplyScript)
    for _, obj in ipairs(Workspace:GetChildren()) do
        if (obj.Name == "SupplyCrate" or obj.Name == "SupplyBall")
            and obj:FindFirstChild("SupplyScript") then
            addObj(obj)
        end
    end
    -- inside workspace.Ground (direct + recursive, supplies may be nested there)
    local ground = Workspace:FindFirstChild("Ground")
    if ground then
        for _, obj in ipairs(ground:GetChildren()) do
            if (obj.Name == "SupplyCrate" or obj.Name == "SupplyBall")
                and obj:FindFirstChild("SupplyScript") then
                addObj(obj)
            end
        end
        for _, name in ipairs(SUPPLY_NAMES) do
            if not found[name] then
                local obj = ground:FindFirstChild(name, true)
                if obj and obj:FindFirstChild("SupplyScript") then
                    found[name] = { obj }
                end
            end
        end
    end
    return found
end

local function getSupplyPosition(obj)
    if not obj then return nil end
    if obj:IsA("BasePart") then return obj.Position end
    if obj:IsA("Model") then
        local ok, pivot = pcall(function() return obj:GetPivot() end)
        if ok and pivot then return pivot.Position end
        local part = obj:FindFirstChildWhichIsA("BasePart", true)
        if part then return part.Position end
    end
    return nil
end

--// panel GUI (drag it anywhere via the title bar)
local supplyPanelGui = nil
local spCurType, spCurStuds, spCurStatus, spNextIn
local spCloseBtn, spRefreshBtn, spDragConn

do
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if pg then
        local old = pg:FindFirstChild("RN51_SupplyPanel")
        if old then old:Destroy() end
    end

    supplyPanelGui = Instance.new("ScreenGui")
    supplyPanelGui.Name = "RN51_SupplyPanel"
    supplyPanelGui.ResetOnSpawn = false
    supplyPanelGui.DisplayOrder = 999
    supplyPanelGui.Enabled = true

    local panel = Instance.new("Frame")
    panel.Name = "Panel"
    panel.Size = UDim2.new(0, 270, 0, 166)
    panel.Position = UDim2.new(1, -285, 0.5, 138)
    panel.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
    panel.BorderSizePixel = 0
    panel.Active = true
    panel.Parent = supplyPanelGui
    Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 8)
    local panelStroke = Instance.new("UIStroke", panel)
    panelStroke.Color = Color3.fromRGB(70, 70, 80)
    panelStroke.Thickness = 1

    local titleBar = Instance.new("Frame")
    titleBar.Name = "TitleBar"
    titleBar.Size = UDim2.new(1, 0, 0, 32)
    titleBar.BackgroundColor3 = Color3.fromRGB(32, 32, 38)
    titleBar.BorderSizePixel = 0
    titleBar.Parent = panel
    Instance.new("UICorner", titleBar).CornerRadius = UDim.new(0, 8)

    local panelTitle = Instance.new("TextLabel")
    panelTitle.Size = UDim2.new(1, -50, 0, 15)
    panelTitle.Position = UDim2.new(0, 10, 0, 3)
    panelTitle.BackgroundTransparency = 1
    panelTitle.Text = "SUPPLY DETECTOR"
    panelTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
    panelTitle.Font = Enum.Font.GothamBold
    panelTitle.TextSize = 13
    panelTitle.TextXAlignment = Enum.TextXAlignment.Left
    panelTitle.Parent = titleBar

    local panelSub = Instance.new("TextLabel")
    panelSub.Size = UDim2.new(1, -50, 0, 12)
    panelSub.Position = UDim2.new(0, 10, 0, 17)
    panelSub.BackgroundTransparency = 1
    panelSub.Text = "Survive Area 51 | Live Supply Check"
    panelSub.TextColor3 = Color3.fromRGB(140, 140, 148)
    panelSub.Font = Enum.Font.Gotham
    panelSub.TextSize = 10
    panelSub.TextXAlignment = Enum.TextXAlignment.Left
    panelSub.Parent = titleBar

    spCloseBtn = Instance.new("TextButton")
    spCloseBtn.Size = UDim2.new(0, 24, 0, 24)
    spCloseBtn.Position = UDim2.new(1, -28, 0, 4)
    spCloseBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
    spCloseBtn.Text = "X"
    spCloseBtn.TextColor3 = Color3.fromRGB(255, 120, 120)
    spCloseBtn.Font = Enum.Font.GothamBold
    spCloseBtn.TextSize = 12
    spCloseBtn.BorderSizePixel = 0
    spCloseBtn.Parent = titleBar
    Instance.new("UICorner", spCloseBtn).CornerRadius = UDim.new(0, 6)

    local function spSectionHeader(y, text, color)
        local h = Instance.new("TextLabel")
        h.Size = UDim2.new(1, -20, 0, 14)
        h.Position = UDim2.new(0, 10, 0, y)
        h.BackgroundTransparency = 1
        h.Text = text
        h.TextColor3 = color
        h.Font = Enum.Font.GothamBold
        h.TextSize = 11
        h.TextXAlignment = Enum.TextXAlignment.Left
        h.Parent = panel
    end

    local function spRow(y, keyText)
        local k = Instance.new("TextLabel")
        k.Size = UDim2.new(0, 58, 0, 14)
        k.Position = UDim2.new(0, 10, 0, y)
        k.BackgroundTransparency = 1
        k.Text = keyText
        k.TextColor3 = Color3.fromRGB(150, 150, 158)
        k.Font = Enum.Font.Gotham
        k.TextSize = 11
        k.TextXAlignment = Enum.TextXAlignment.Left
        k.Parent = panel
        local v = Instance.new("TextLabel")
        v.Size = UDim2.new(1, -84, 0, 14)
        v.Position = UDim2.new(0, 72, 0, y)
        v.BackgroundTransparency = 1
        v.Text = "-"
        v.TextColor3 = Color3.fromRGB(235, 235, 240)
        v.Font = Enum.Font.GothamMedium
        v.TextSize = 11
        v.TextXAlignment = Enum.TextXAlignment.Left
        v.TextTruncate = Enum.TextTruncate.AtEnd
        v.Parent = panel
        return v
    end

    spSectionHeader(38, "ACTIVE SUPPLY", Color3.fromRGB(255, 204, 0))
    spCurType = spRow(56, "Type:")
    spCurStuds = spRow(72, "Studs:")
    spCurStatus = spRow(88, "Status:")
    spNextIn = spRow(104, "Next in:")

    spRefreshBtn = Instance.new("TextButton")
    spRefreshBtn.Size = UDim2.new(1, -20, 0, 26)
    spRefreshBtn.Position = UDim2.new(0, 10, 0, 126)
    spRefreshBtn.BackgroundColor3 = Color3.fromRGB(46, 230, 110)
    spRefreshBtn.Text = "REFRESH PANEL"
    spRefreshBtn.TextColor3 = Color3.fromRGB(0, 0, 0)
    spRefreshBtn.Font = Enum.Font.GothamBold
    spRefreshBtn.TextSize = 12
    spRefreshBtn.BorderSizePixel = 0
    spRefreshBtn.Parent = panel
    Instance.new("UICorner", spRefreshBtn).CornerRadius = UDim.new(0, 6)

    -- dragging (title bar)
    local dragging = false
    local dragStart, startPos = nil, nil
    titleBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = panel.Position
        end
    end)
    titleBar.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    spDragConn = UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            panel.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)

    pcall(function()
        supplyPanelGui.Parent = LocalPlayer:WaitForChild("PlayerGui", 10)
    end)
end

--// Status/Time = PERSISTENT CYCLE TIMER (V3.7):
--//   - starts at 0 the moment a supply spawns (never-seen instance detected)
--//   - KEEPS counting even when the supply is taken by someone else
--//   - resets to 0 only when the NEXT supply spawns
--//   - "Next in:" counts down the 120s spawn interval from the last spawn
local function spUpdate()
    local found = findSupplyObjects()
    local hrp = getHRP()
    local now = os.clock()
    local types, bestDist = {}, nil
    local newSpawn = false
    for _, name in ipairs(SUPPLY_NAMES) do
        local list = found[name]
        if list then
            table.insert(types, name)
            for _, obj in ipairs(list) do
                -- never-seen instance = a fresh spawn -> restart the timer
                if spFirstSeen[obj] == nil then
                    spFirstSeen[obj] = now
                    newSpawn = true
                end
                if hrp then
                    local pos = getSupplyPosition(obj)
                    if pos then
                        local dist = (hrp.Position - pos).Magnitude
                        if not bestDist or dist < bestDist then bestDist = dist end
                    end
                end
            end
        end
    end
    if newSpawn then
        spLastSpawnAt = now  -- the cycle timer restarts from 0
    end
    -- forget taken/destroyed supplies - the TIMER itself keeps running
    for obj in pairs(spFirstSeen) do
        if obj.Parent == nil then
            spFirstSeen[obj] = nil
        end
    end
    -- Type / Studs describe the supply that is physically on the map now
    if #types > 0 then
        spCurType.Text = table.concat(types, " / ")
        spCurStuds.Text = bestDist and (math.floor(bestDist) .. " m") or "-"
    else
        spCurType.Text = "-"
        spCurStuds.Text = "-"
    end
    -- Status/Time never goes back to '-' once a spawn was seen: it keeps
    -- counting until the next supply resets it to 0. "Next in:" shows the
    -- time left until the expected next spawn (game cycle = 120s).
    if spLastSpawnAt then
        local elapsed = now - spLastSpawnAt
        spCurStatus.Text = "Spawned " .. epFmt(elapsed) .. " ago"
        local remaining = SUPPLY_SPAWN_INTERVAL - elapsed
        spNextIn.Text = remaining > 0 and epFmt(remaining) or "Due now!"
    else
        spCurStatus.Text = "-"
        spNextIn.Text = "-"
    end
end

local supplyPanelToggle = MainTab:CreateToggle({
    Name = "Show Supply Detector Panel", Icon = "package", Flag = "SupplyPanel", Default = true,
    Tooltip = "Live workspace check for SupplyCrate / SupplyBall (must contain SupplyScript). Type and Studs (distance from you) show only while a supply is on the map. Status/Time is a PERSISTENT cycle timer: starts at 0 when a supply spawns, KEEPS RUNNING after someone takes it, and only resets to 0 when the next supply spawns. Next in: counts down to the next spawn (cycle = 120s per the game description). Drag it anywhere via the title bar.",
    Callback = function(v)
        if supplyPanelGui then supplyPanelGui.Enabled = v end
        if v then StartLoop("SupplyPanelTick", 0.5, spUpdate) else StopLoop("SupplyPanelTick") end
    end,
})
-- hook the default (ON) state even if the library does not fire callbacks for defaults
if Library.Flags == nil or Library.Flags.SupplyPanel == nil or Library.Flags.SupplyPanel == true then
    if supplyPanelGui then supplyPanelGui.Enabled = true end
    StartLoop("SupplyPanelTick", 0.5, spUpdate)
    pcall(spUpdate)
end

spRefreshBtn.MouseButton1Click:Connect(function()
    pcall(spUpdate)
end)

spCloseBtn.MouseButton1Click:Connect(function()
    if supplyPanelGui then supplyPanelGui.Enabled = false end
    StopLoop("SupplyPanelTick")
    pcall(function()
        if supplyPanelToggle and supplyPanelToggle.Set then supplyPanelToggle:Set(false) end
    end)
end)

-- destroy the panel when the library UI is destroyed
task.spawn(function()
    while not Library._destroyed do task.wait(1) end
    if spDragConn then pcall(function() spDragConn:Disconnect() end) end
    if supplyPanelGui then pcall(function() supplyPanelGui:Destroy() end) end
end)

--// TAB: MISC
--// ==========================================================
local MiscTab = Window:CreateTab("Misc", "wrench")

MiscTab:CreateSection("Farm & Combat")

--// Auto Farm Money — ORIGINAL KGuestCheatsJ method (no spam, no radius, 1 hit / 0.25s)
LoopToggle(MiscTab, "Auto Farm Money", "banknote", "AutoFarm",
    "Original method: hit every mob once per 0.25s", 0.25, function()
        local char = getChar()
        if not char then return end
        local tool = char:FindFirstChildOfClass("Tool")
        if not tool then return end
        for _, model in ipairs(Workspace:GetChildren()) do
            if model:IsA("Model") and model:FindFirstChild("Head")
                and model:FindFirstChildOfClass("Humanoid") then
                local humanoid = model:FindFirstChildOfClass("Humanoid")
                local head = humanoid.Parent.Head
                pcall(function()
                    tool.GunScript_Server.InflictTarget:FireServer("Head", humanoid, head, tool, HIT_VECTOR)
                end)
            end
        end
    end)

--// [V3.4] KILL ALL MONSTERS - Murderer-vs-Sheriff (MvS) kill-all method,
--// ported for Area 51: auto-equip a gun, then burst-fire every monster's head.
--// Monster detection = same as Auto Farm Money (workspace models with Head + Humanoid).
local function killAllMonstersPass(burst)
    local char = getChar()
    if not char then return -1 end
    local tool = char:FindFirstChildOfClass("Tool")
    if not (tool and tool:FindFirstChild("GunScript_Server")) then
        tool = getGunTool(nil, false) -- auto-equip step (like MvS equip("gun"))
        if tool then tool.Parent = char end
    end
    if not (tool and tool:FindFirstChild("GunScript_Server")) then return -1 end
    local count = 0
    for _, model in ipairs(Workspace:GetChildren()) do
        if model:IsA("Model") and model ~= char and model:FindFirstChild("Head")
            and model:FindFirstChildOfClass("Humanoid")
            and not Players:GetPlayerFromCharacter(model) then
            local humanoid = model:FindFirstChildOfClass("Humanoid")
            if humanoid.Health > 0 then
                local head = model.Head
                for _ = 1, (burst or 1) do
                    pcall(function()
                        tool.GunScript_Server.InflictTarget:FireServer("Head", humanoid, head, tool, HIT_VECTOR)
                    end)
                end
                count += 1
            end
        end
    end
    return count
end

LoopToggle(MiscTab, "Kill All Monsters (MvS)", "sword", "KillAllMonsters",
    "Murderer-vs-Sheriff method: burst-fire every monster's head every 0.15s (same monsters as Auto Farm Money). Auto-equips a gun.", 0.15, function()
        killAllMonstersPass(2)
    end)

MiscTab:CreateButton({
    Name = "Kill All Monsters (Once)", Icon = "sword",
    Tooltip = "One full MvS burst (8 headshots per monster) on every monster on the map",
    Callback = function()
        local n = killAllMonstersPass(8)
        if n < 0 then
            notify("No gun found!", "x-circle")
        elseif n == 0 then
            notify("No monsters found on the map", "x-circle")
        else
            notify("Kill All Monsters: " .. n .. " monsters hit", "check-circle")
        end
    end,
})

LoopToggle(MiscTab, "Auto S.M.M Buttons", "zap", "AutoSMM",
    "Auto touch all Defense buttons", 0, function()
        local defense = Workspace:FindFirstChild("Defense")
        if not defense then return end
        for _, part in ipairs(defense:GetChildren()) do
            if part:IsA("BasePart") then fireTouch(part) end
        end
    end)

LoopToggle(MiscTab, "Spam Heal Players Nearby", "heart", "SpamHeal",
    "Requires Cleansed Rifle in inventory/equipped", 0.37, function()
        local tool = getGunTool("Cleansed Rifle", false)
        if not tool then return end
        for _, plr in ipairs(Players:GetPlayers()) do
            local c = plr.Character
            local hum = c and c:FindFirstChildOfClass("Humanoid")
            if hum and c:FindFirstChild("Head") then
                inflict(tool, hum)
            end
        end
    end)

MiscTab:CreateButton({
    Name = "Heal Players Once", Icon = "heart",
    Tooltip = "One-click version of Spam Heal (requires Cleansed Rifle)",
    Callback = function()
        local tool = getGunTool("Cleansed Rifle", false)
        if not tool then notify("Cleansed Rifle not found!", "x-circle") return end
        local n = 0
        for _, plr in ipairs(Players:GetPlayers()) do
            local c = plr.Character
            local hum = c and c:FindFirstChildOfClass("Humanoid")
            if hum and c:FindFirstChild("Head") then inflict(tool, hum) n += 1 end
        end
        notify("Healed " .. n .. " players", "check-circle")
    end,
})

local function instantE()
    local n = 0
    for _, d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("ProximityPrompt") then d.HoldDuration = 0 n += 1 end
    end
    return n
end

LoopToggle(MiscTab, "Auto Instant E Button", "zap", "AutoInstantE",
    "All E prompts become instant (including new ones)", 1, instantE)

MiscTab:CreateButton({
    Name = "Instant Interact E Button", Icon = "zap",
    Callback = function()
        notify("Instant E → " .. instantE() .. " prompts", "check-circle")
    end,
})

MiscTab:CreateSection("Movement (CFrame - Anti-Cheat Safe)")

local cfSpeedOn, cfSpeedVal = false, 50

local cfConn = RunService.Heartbeat:Connect(function(dt)
    if not cfSpeedOn or Library._destroyed then return end
    local char = getChar()
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not (hum and hrp) then return end
    if hum.Sit then return end
    if hum.MoveDirection.Magnitude > 0 then
        local extra = math.max(0, cfSpeedVal - 16)
        hrp.CFrame = hrp.CFrame + (hum.MoveDirection * extra * math.min(dt, 0.1))
    end
end)

MiscTab:CreateToggle({
    Name = "CFrame Speed", Icon = "gauge", Flag = "CFrameSpeed", Default = false,
    Tooltip = "Move fast using CFrame, WalkSpeed stays 16 → anti-cheat safe. PC & mobile.",
    Callback = function(v)
        cfSpeedOn = v
        if v then
            Library.Movement:SetWalkSpeedActive(false)
            local el = Library._elements and Library._elements["QB_WalkSpeed"]
            if el and el.Object then pcall(function() el.Object:Set(false) end) end
            notify("CFrame Speed ON (WalkSpeed stays 16)", "check-circle")
        end
    end,
})

MiscTab:CreateSlider({
    Name = "CFrame Speed Value", Icon = "gauge", Flag = "CFrameSpeedValue",
    Min = 16, Max = 300, Default = 50, Step = 1,
    Tooltip = "Total effective speed (16 = normal)",
    Callback = function(v) cfSpeedVal = v end,
})

--// [V3.4] NOCLIP / INFINITE JUMP / FLY (CFrame) - toggle + keybind each

--// Noclip
local noclipConn = nil
local noclipToggle = MiscTab:CreateToggle({
    Name = "Noclip", Icon = "unlock", Flag = "Noclip", Default = false,
    Tooltip = "Walk through everything. Default key: N (change it in the keybind below).",
    Callback = function(v)
        if noclipConn then noclipConn:Disconnect() noclipConn = nil end
        if v then
            noclipConn = RunService.Stepped:Connect(function()
                local c = getChar()
                if c then
                    for _, p in ipairs(c:GetDescendants()) do
                        if p:IsA("BasePart") and p.CanCollide then
                            p.CanCollide = false
                        end
                    end
                end
            end)
            notify("Noclip ON (key: N)", "check-circle")
        else
            notify("Noclip OFF", "info")
        end
    end,
})

MiscTab:CreateKeybind({
    Name = "Noclip Keybind", Icon = "key", Flag = "NoclipKey",
    CurrentKeybind = Enum.KeyCode.N,
    Tooltip = "Press N to toggle Noclip ON/OFF",
    Callback = function()
        noclipToggle:Set(not (Library.Flags.Noclip == true))
    end,
})

--// Infinite Jump
local infJumpConn = nil
local infJumpToggle = MiscTab:CreateToggle({
    Name = "Infinite Jump", Icon = "chevron-up", Flag = "InfJump", Default = false,
    Tooltip = "Jump in mid-air (no jump limit). Default key: J (change it in the keybind below).",
    Callback = function(v)
        if infJumpConn then infJumpConn:Disconnect() infJumpConn = nil end
        if v then
            infJumpConn = UserInputService.JumpRequest:Connect(function()
                local c = getChar()
                local hum = c and c:FindFirstChildOfClass("Humanoid")
                if hum then
                    pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
                end
            end)
            notify("Infinite Jump ON (key: J)", "check-circle")
        else
            notify("Infinite Jump OFF", "info")
        end
    end,
})

MiscTab:CreateKeybind({
    Name = "Infinite Jump Keybind", Icon = "key", Flag = "InfJumpKey",
    CurrentKeybind = Enum.KeyCode.J,
    Tooltip = "Press J to toggle Infinite Jump ON/OFF",
    Callback = function()
        infJumpToggle:Set(not (Library.Flags.InfJump == true))
    end,
})

--// Fly (CFrame) - WalkSpeed stays 16, anti-cheat safe
--// WASD = move (camera direction) | Space = up | LeftShift = down
local flyOn, flySpeed = false, 60
local flyConn = RunService.Heartbeat:Connect(function(dt)
    if not flyOn or Library._destroyed then return end
    local c = getChar()
    local hum = c and c:FindFirstChildOfClass("Humanoid")
    local hrp = c and c:FindFirstChild("HumanoidRootPart")
    if not (hum and hrp) or hum.Sit then return end
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local move = Vector3.new(0, 0, 0)
    if UserInputService:IsKeyDown(Enum.KeyCode.W) then move = move + cam.CFrame.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.S) then move = move - cam.CFrame.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.D) then move = move + cam.CFrame.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.A) then move = move - cam.CFrame.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then move = move + Vector3.new(0, 1, 0) end
    if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then move = move - Vector3.new(0, 1, 0) end
    if move.Magnitude > 0 then
        hrp.CFrame = hrp.CFrame + (move.Unit * flySpeed * math.min(dt, 0.1))
    end
    hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
end)

local flyToggle = MiscTab:CreateToggle({
    Name = "Fly (CFrame)", Icon = "navigation", Flag = "FlyCFrame", Default = false,
    Tooltip = "CFrame fly - WalkSpeed stays 16 (anti-cheat safe). WASD + camera, Space = up, LeftShift = down. Default key: F.",
    Callback = function(v)
        flyOn = v
        if v then
            pcall(function() Library.Movement:SetWalkSpeedActive(false) end)
            notify("Fly ON (WASD, Space up, Shift down)", "check-circle")
        else
            notify("Fly OFF", "info")
        end
    end,
})

MiscTab:CreateSlider({
    Name = "Fly Speed", Icon = "gauge", Flag = "FlySpeed",
    Min = 10, Max = 200, Default = 60, Step = 1,
    Tooltip = "CFrame Fly speed (studs per second)",
    Callback = function(v) flySpeed = v end,
})

MiscTab:CreateKeybind({
    Name = "Fly Keybind", Icon = "key", Flag = "FlyKey",
    CurrentKeybind = Enum.KeyCode.F,
    Tooltip = "Press F to toggle Fly ON/OFF",
    Callback = function()
        flyToggle:Set(not (Library.Flags.FlyCFrame == true))
    end,
})

MiscTab:CreateSection("ESP")

--// ==========================================================
--// ESP PLAYERS = BUILT-IN TOGGLE (Name + Distance + HP Bar + Team)
--// ==========================================================
local playerESPObjects = {}
local playerESPConns = {}
local playerESPAddedConn, playerESPRemovingConn = nil, nil

local function getTeamColor(plr)
    local ok, team = pcall(function() return plr.Team end)
    if ok and team then
        local ok2, col = pcall(function() return team.TeamColor.Color end)
        if ok2 and typeof(col) == "Color3" then return col end
    end
    return Color3.fromRGB(255, 255, 255)
end

local function removePlayerVisuals(plr)
    local data = playerESPObjects[plr]
    if not data then return end
    pcall(function() if data.bb and data.bb.Parent then data.bb:Destroy() end end)
    pcall(function() if data.hl and data.hl.Parent then data.hl:Destroy() end end)
    playerESPObjects[plr] = nil
end

local function clearPlayerESP(plr)
    removePlayerVisuals(plr)
    local conn = playerESPConns[plr]
    if conn then pcall(function() conn:Disconnect() end) playerESPConns[plr] = nil end
end

local function buildPlayerESP(plr, char)
    if plr == LocalPlayer or not char then return end
    if Library._destroyed then return end
    local head = char:WaitForChild("Head", 5)
    local hum = char:WaitForChild("Humanoid", 5)
    local hrp = char:WaitForChild("HumanoidRootPart", 5)
    if not (head and hum and hrp) then return end
    if not Library.Flags.ESPPlayers then return end

    removePlayerVisuals(plr)
    local teamColor = getTeamColor(plr)

    local hl = Instance.new("Highlight")
    hl.Name = "PlayerESP_HL"
    hl.FillColor = teamColor
    hl.FillTransparency = 0.7
    hl.OutlineColor = Color3.fromRGB(0, 0, 0)
    hl.OutlineTransparency = 0
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Adornee = char
    hl.Parent = char

    local bb = Instance.new("BillboardGui")
    bb.Name = "PlayerESP_GUI"
    bb.Adornee = head
    bb.Size = UDim2.new(0, 140, 0, 60)
    bb.StudsOffset = Vector3.new(0, 3, 0)
    bb.AlwaysOnTop = true
    bb.ResetOnSpawn = false
    bb.Parent = head

    local nameLbl = Instance.new("TextLabel")
    nameLbl.Size = UDim2.new(1, 0, 0, 14)
    nameLbl.BackgroundTransparency = 1
    nameLbl.Text = plr.Name
    nameLbl.TextColor3 = teamColor
    nameLbl.TextStrokeTransparency = 0
    nameLbl.Font = Enum.Font.GothamBold
    nameLbl.TextSize = 12
    nameLbl.Parent = bb

    local distLbl = Instance.new("TextLabel")
    distLbl.Size = UDim2.new(1, 0, 0, 12)
    distLbl.Position = UDim2.new(0, 0, 0, 13)
    distLbl.BackgroundTransparency = 1
    distLbl.Text = "[0m]"
    distLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    distLbl.TextStrokeTransparency = 0
    distLbl.Font = Enum.Font.GothamBold
    distLbl.TextSize = 11
    distLbl.Parent = bb

    local hpBg = Instance.new("Frame")
    hpBg.Size = UDim2.new(0, 120, 0, 6)
    hpBg.Position = UDim2.new(0.5, -60, 0, 26)
    hpBg.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    hpBg.BorderSizePixel = 0
    hpBg.Parent = bb
    Instance.new("UICorner", hpBg).CornerRadius = UDim.new(0, 3)

    local hpFill = Instance.new("Frame")
    hpFill.Size = UDim2.new(1, 0, 1, 0)
    hpFill.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
    hpFill.BorderSizePixel = 0
    hpFill.Parent = hpBg
    Instance.new("UICorner", hpFill).CornerRadius = UDim.new(0, 3)

    local hpLbl = Instance.new("TextLabel")
    hpLbl.Size = UDim2.new(1, 0, 0, 12)
    hpLbl.Position = UDim2.new(0, 0, 0, 34)
    hpLbl.BackgroundTransparency = 1
    hpLbl.Text = "HP: 100/100"
    hpLbl.TextColor3 = Color3.fromRGB(0, 255, 0)
    hpLbl.TextStrokeTransparency = 0
    hpLbl.Font = Enum.Font.GothamBold
    hpLbl.TextSize = 11
    hpLbl.Parent = bb

    local teamLbl = Instance.new("TextLabel")
    teamLbl.Size = UDim2.new(1, 0, 0, 10)
    teamLbl.Position = UDim2.new(0, 0, 0, 46)
    teamLbl.BackgroundTransparency = 1
    teamLbl.Text = "[" .. ((plr.Team and plr.Team.Name) or "No Team") .. "]"
    teamLbl.TextColor3 = teamColor
    teamLbl.TextStrokeTransparency = 0
    teamLbl.Font = Enum.Font.Gotham
    teamLbl.TextSize = 10
    teamLbl.Parent = bb

    playerESPObjects[plr] = {
        bb = bb, hl = hl, hum = hum, hrp = hrp,
        hpFill = hpFill, hpLbl = hpLbl, distLbl = distLbl,
    }
end

local function createPlayerESP(plr)
    if plr == LocalPlayer then return end
    if plr.Character then task.spawn(buildPlayerESP, plr, plr.Character) end
    if not playerESPConns[plr] then
        playerESPConns[plr] = plr.CharacterAdded:Connect(function(char)
            task.wait(0.5)
            if Library.Flags.ESPPlayers then buildPlayerESP(plr, char) end
        end)
    end
end

local function updatePlayerESP()
    local myHRP = getHRP()
    for plr, data in pairs(playerESPObjects) do
        if not data.hum.Parent or not data.hrp.Parent then
            removePlayerVisuals(plr)
        else
            pcall(function()
                local hum = data.hum
                local pct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                data.hpFill.Size = UDim2.new(pct, 0, 1, 0)
                data.hpLbl.Text = string.format("HP: %d/%d", math.floor(hum.Health), math.floor(hum.MaxHealth))
                local col
                if pct > 0.6 then col = Color3.fromRGB(0, 255, 0)
                elseif pct > 0.3 then col = Color3.fromRGB(255, 200, 0)
                else col = Color3.fromRGB(255, 0, 0) end
                data.hpFill.BackgroundColor3 = col
                data.hpLbl.TextColor3 = col
                if myHRP then
                    local dist = math.floor((myHRP.Position - data.hrp.Position).Magnitude)
                    data.distLbl.Text = "[" .. dist .. "m]"
                    if dist < 15 then data.distLbl.TextColor3 = Color3.fromRGB(255, 50, 50)
                    elseif dist < 40 then data.distLbl.TextColor3 = Color3.fromRGB(255, 200, 0)
                    else data.distLbl.TextColor3 = Color3.fromRGB(255, 255, 255) end
                end
            end)
        end
    end
end

MiscTab:CreateToggle({
    Name = "ESP Players (Name + HP + Distance)", Icon = "eye", Flag = "ESPPlayers", Default = false,
    Tooltip = "Built-in player ESP: name, distance, health bar, HP text, team. Auto respawn & leave. Can be turned OFF.",
    Callback = function(v)
        if v then
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer then createPlayerESP(plr) end
            end
            if not playerESPAddedConn then
                playerESPAddedConn = Players.PlayerAdded:Connect(function(plr)
                    if Library.Flags.ESPPlayers then createPlayerESP(plr) end
                end)
                playerESPRemovingConn = Players.PlayerRemoving:Connect(function(plr)
                    clearPlayerESP(plr)
                end)
            end
            StartLoop("PlayerESPUpdate", 0.1, updatePlayerESP)
        else
            StopLoop("PlayerESPUpdate")
            if playerESPAddedConn then playerESPAddedConn:Disconnect() playerESPAddedConn = nil end
            if playerESPRemovingConn then playerESPRemovingConn:Disconnect() playerESPRemovingConn = nil end
            for _, plr in ipairs(Players:GetPlayers()) do clearPlayerESP(plr) end
        end
    end,
})

--// ESP MOBS (Name + Distance + HP Bar)
local mobESPObjects = {}
local mobESPConn = nil

local function getMobPart(model)
    return model:FindFirstChild("Head") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
end

local function removeMobESP(model)
    local data = mobESPObjects[model]
    if not data then return end
    pcall(function() if data.bb and data.bb.Parent then data.bb:Destroy() end end)
    pcall(function() if data.hl and data.hl.Parent then data.hl:Destroy() end end)
    mobESPObjects[model] = nil
end

local function createMobESP(model)
    if mobESPObjects[model] then return end
    if not model:IsA("Model") then return end
    if model == getChar() then return end
    if Players:GetPlayerFromCharacter(model) then return end
    local hum = model:FindFirstChildOfClass("Humanoid")
    local part = getMobPart(model)
    if not hum or not part then return end

    local hl = Instance.new("Highlight")
    hl.Name = "MobESP_HL"
    hl.FillColor = Color3.fromRGB(255, 60, 60)
    hl.FillTransparency = 0.6
    hl.OutlineColor = Color3.fromRGB(255, 255, 255)
    hl.OutlineTransparency = 0
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Adornee = model
    hl.Parent = model

    local bb = Instance.new("BillboardGui")
    bb.Name = "MobESP_BB"
    bb.Adornee = part
    bb.Size = UDim2.new(0, 150, 0, 58)
    bb.StudsOffset = Vector3.new(0, 3, 0)
    bb.AlwaysOnTop = true
    bb.Parent = part

    local nameLbl = Instance.new("TextLabel")
    nameLbl.Size = UDim2.new(1, 0, 0, 14)
    nameLbl.BackgroundTransparency = 1
    nameLbl.Text = model.Name
    nameLbl.TextColor3 = Color3.fromRGB(255, 80, 80)
    nameLbl.TextStrokeTransparency = 0
    nameLbl.Font = Enum.Font.GothamBold
    nameLbl.TextSize = 13
    nameLbl.Parent = bb

    local distLbl = Instance.new("TextLabel")
    distLbl.Size = UDim2.new(1, 0, 0, 12)
    distLbl.Position = UDim2.new(0, 0, 0, 14)
    distLbl.BackgroundTransparency = 1
    distLbl.Text = "[0m]"
    distLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    distLbl.TextStrokeTransparency = 0
    distLbl.Font = Enum.Font.GothamBold
    distLbl.TextSize = 11
    distLbl.Parent = bb

    local hpBg = Instance.new("Frame")
    hpBg.Size = UDim2.new(0, 120, 0, 6)
    hpBg.Position = UDim2.new(0.5, -60, 0, 28)
    hpBg.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    hpBg.BorderSizePixel = 0
    hpBg.Parent = bb
    Instance.new("UICorner", hpBg).CornerRadius = UDim.new(0, 3)

    local hpFill = Instance.new("Frame")
    hpFill.Size = UDim2.new(1, 0, 1, 0)
    hpFill.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
    hpFill.BorderSizePixel = 0
    hpFill.Parent = hpBg
    Instance.new("UICorner", hpFill).CornerRadius = UDim.new(0, 3)

    local hpLbl = Instance.new("TextLabel")
    hpLbl.Size = UDim2.new(1, 0, 0, 12)
    hpLbl.Position = UDim2.new(0, 0, 0, 36)
    hpLbl.BackgroundTransparency = 1
    hpLbl.Text = "HP: 100/100"
    hpLbl.TextColor3 = Color3.fromRGB(0, 255, 0)
    hpLbl.TextStrokeTransparency = 0
    hpLbl.Font = Enum.Font.GothamBold
    hpLbl.TextSize = 11
    hpLbl.Parent = bb

    mobESPObjects[model] = {
        bb = bb, hl = hl, hum = hum, part = part,
        hpFill = hpFill, hpLbl = hpLbl, distLbl = distLbl,
    }
end

local function updateMobESP()
    for _, m in ipairs(Workspace:GetChildren()) do
        if m:IsA("Model") then createMobESP(m) end
    end
    local myHRP = getHRP()
    for model, data in pairs(mobESPObjects) do
        if not model.Parent or not data.hum.Parent then
            removeMobESP(model)
        else
            pcall(function()
                local hum = data.hum
                local pct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                data.hpFill.Size = UDim2.new(pct, 0, 1, 0)
                data.hpLbl.Text = string.format("HP: %d/%d", math.floor(hum.Health), math.floor(hum.MaxHealth))
                local col
                if pct > 0.6 then col = Color3.fromRGB(0, 255, 0)
                elseif pct > 0.3 then col = Color3.fromRGB(255, 200, 0)
                else col = Color3.fromRGB(255, 0, 0) end
                data.hpFill.BackgroundColor3 = col
                data.hpLbl.TextColor3 = col
                if myHRP and data.part.Parent then
                    local dist = math.floor((myHRP.Position - data.part.Position).Magnitude)
                    data.distLbl.Text = "[" .. dist .. "m]"
                    if dist < 30 then data.distLbl.TextColor3 = Color3.fromRGB(255, 50, 50)
                    elseif dist < 80 then data.distLbl.TextColor3 = Color3.fromRGB(255, 200, 0)
                    else data.distLbl.TextColor3 = Color3.fromRGB(255, 255, 255) end
                end
            end)
        end
    end
end

MiscTab:CreateToggle({
    Name = "ESP Mobs (Name + HP + Distance)", Icon = "eye", Flag = "ESPMobs", Default = false,
    Tooltip = "Mob name, distance, health bar & HP text + red highlight. Can be fully turned OFF.",
    Callback = function(v)
        if v then
            for _, d in ipairs(Workspace:GetDescendants()) do
                if d:IsA("Model") then createMobESP(d) end
            end
            if not mobESPConn then
                mobESPConn = Workspace.DescendantAdded:Connect(function(d)
                    if d:IsA("Model") then
                        task.spawn(function()
                            task.wait(0.15)
                            if Library.Flags.ESPMobs then createMobESP(d) end
                        end)
                    end
                end)
            end
            StartLoop("MobESPUpdate", 0.1, updateMobESP)
        else
            StopLoop("MobESPUpdate")
            if mobESPConn then mobESPConn:Disconnect() mobESPConn = nil end
            for model in pairs(mobESPObjects) do removeMobESP(model) end
        end
    end,
})

--// ==========================================================
--// SUPPLY COLLECT (REAL supplies, not decoys)
--// ==========================================================
MiscTab:CreateSection("Supply")

local function collectSupply(names, collectAll, label)
    task.spawn(function()
        local hrp = getHRP()
        if not hrp then notify("Character not ready", "x-circle") return end
        local startPos = hrp.CFrame
        local list = {}
        for _, obj in ipairs(Workspace:GetChildren()) do
            for _, n in ipairs(names) do
                if obj.Name == n then
                    table.insert(list, obj)
                    break
                end
            end
        end
        if #list == 0 then notify("No " .. label .. " on the map", "x-circle") return end

        local targets = collectAll and list or { list[math.random(1, #list)] }
        for _, obj in ipairs(targets) do
            if Library._destroyed then return end
            local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart")
            if part then
                if obj.Name == "SupplyCrate" then pcall(function() part.Anchored = true end) end
                teleport(part.CFrame + Vector3.new(0, 3, 0))
                task.wait(0.25)
                for _, d in ipairs(obj:GetDescendants()) do
                    if d:IsA("ProximityPrompt") then firePrompt(d) end
                end
                if obj:IsA("ProximityPrompt") then firePrompt(obj) end
                task.wait(0.3)
                if obj.Name == "SupplyBall" then pcall(function() part.Anchored = false end) end
            end
        end
        teleport(startPos)
        notify(collectAll and ("Collected " .. #targets .. " " .. label) or ("Got 1 " .. label), "check-circle")
    end)
end

MiscTab:CreateButton({
    Name = "Get Supply Box", Icon = "package",
    Tooltip = "Collect 1 random real supply box (AC decoys already removed on load)",
    Callback = function() collectSupply({ "SupplyCrate" }, false, "Supply Box") end,
})
MiscTab:CreateButton({
    Name = "Get Supply Ball", Icon = "box",
    Tooltip = "Collect 1 random real supply ball",
    Callback = function() collectSupply({ "SupplyBall" }, false, "Supply Ball") end,
})
MiscTab:CreateButton({
    Name = "Collect All Supply Boxes", Icon = "package",
    RequireConfirm = true,
    ConfirmTitle = "Collect All Boxes",
    ConfirmContent = "Teleport to every real Supply Box, then return to your start position. Continue?",
    ConfirmCooldown = 2,
    Callback = function() collectSupply({ "SupplyBox", "SupplyCrate" }, true, "Supply Boxes") end,
})
MiscTab:CreateButton({
    Name = "Collect All Supply Balls", Icon = "box",
    RequireConfirm = true,
    ConfirmTitle = "Collect All Balls",
    ConfirmContent = "Teleport to every real Supply Ball, then return to your start position. Continue?",
    ConfirmCooldown = 2,
    Callback = function() collectSupply({ "SupplyBall" }, true, "Supply Balls") end,
})

--// AUTO COLLECT SUPPLY ON SPAWN (queued so teleports never overlap)
local autoSupplyConn = nil
local autoSupplyBusy = false
local autoSupplyQueue = {}

local function isSupplyName(name)
    return name == "SupplyCrate" or name == "SupplyBall"
end

local function processAutoSupply()
    if autoSupplyBusy then return end
    autoSupplyBusy = true
    task.spawn(function()
        while #autoSupplyQueue > 0 and Library.Flags.AutoCollectSupply and not Library._destroyed do
            local obj = table.remove(autoSupplyQueue, 1)
            if obj and obj.Parent then
                local hrp = getHRP()
                if hrp then
                    local startPos = hrp.CFrame
                    local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart")
                    if part then
                        pcall(function() part.Anchored = true end)
                        teleport(part.CFrame + Vector3.new(0, 3, 0))
                        task.wait(0.2)
                        for _, d in ipairs(obj:GetDescendants()) do
                            if d:IsA("ProximityPrompt") then firePrompt(d) end
                        end
                        task.wait(0.2)
                        pcall(function() part.Anchored = false end)
                    end
                    teleport(startPos)
                    notify("Auto-collected " .. obj.Name, "check-circle")
                end
            end
            task.wait(0.1)
        end
        autoSupplyBusy = false
    end)
end

local function queueAutoSupply(obj)
    if not Library.Flags.AutoCollectSupply then return end
    if not isSupplyName(obj.Name) then return end
    task.spawn(function()
        task.wait(0.5)
        if obj.Parent and Library.Flags.AutoCollectSupply then
            table.insert(autoSupplyQueue, obj)
            processAutoSupply()
        end
    end)
end

MiscTab:CreateToggle({
    Name = "Auto Collect Supply (On Spawn)", Icon = "package", Flag = "AutoCollectSupply", Default = false,
    Tooltip = "Automatically collects SupplyCrate / SupplyBall / SupplyBox the moment they spawn. Note: teleports you to each supply.",
    Callback = function(v)
        if v then
            for _, obj in ipairs(Workspace:GetChildren()) do
                if isSupplyName(obj.Name) then
                    table.insert(autoSupplyQueue, obj)
                end
            end
            processAutoSupply()
            if not autoSupplyConn then
                autoSupplyConn = Workspace.ChildAdded:Connect(queueAutoSupply)
            end
            notify("Auto Collect Supply enabled", "check-circle")
        else
            if autoSupplyConn then autoSupplyConn:Disconnect() autoSupplyConn = nil end
            autoSupplyQueue = {}
            notify("Auto Collect Supply disabled", "info")
        end
    end,
})

--// ==========================================================
--// TAB: GUN MODS
--// ==========================================================
local GunTab = Window:CreateTab("Gun Mods", "crosshair")

GunTab:CreateSection("Combat")

--// Kill-Aura — ORIGINAL KGuestCheatsJ method (GetPartBoundsInRadius 40, 1 hit / 0.03s)
local killAuraToggle = LoopToggle(GunTab, "Kill-Aura", "target", "KillAura",
    "Original method: attack mobs within 40 studs once per 0.03s", 0.03, function()
        local char = getChar()
        if not char or not char:FindFirstChildOfClass("Tool") then return end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        pcall(function()
            for _, part in ipairs(Workspace:GetPartBoundsInRadius(hrp.Position, 40)) do
                local model = part.Parent
                if model and model:IsA("Model") and model:FindFirstChildOfClass("Humanoid")
                    and model ~= char then
                    local humanoid = model:FindFirstChildOfClass("Humanoid")
                    local head = humanoid.Parent.Head
                    local tool = char:FindFirstChildOfClass("Tool")
                    if tool then
                        tool.GunScript_Server.InflictTarget:FireServer("Head", humanoid, head, tool, HIT_VECTOR)
                    end
                end
            end
        end)
    end)

GunTab:CreateKeybind({
    Name = "Kill Aura Hotkey", Icon = "key", Flag = "KillAuraKey",
    CurrentKeybind = Enum.KeyCode.Unknown,
    Tooltip = "Press this key to toggle Kill Aura ON/OFF",
    Callback = function()
        killAuraToggle:Set(not (Library.Flags.KillAura == true))
    end,
})

GunTab:CreateSection("Gun Modifications (Dropdown Only)")

local MODS = {
    { Name = "INF AMMO", Apply = function(g) g.AmmoPerClip = math.huge end },
    { Name = "RAPID FIRE", Apply = function(g) g.FireRate = 0.01 g.Auto = true end },
    { Name = "FLAMING BULLET", Apply = function(g) g.FlamingBullet = true end },
    { Name = "SUPER BULLET SPEED", Apply = function(g) g.BulletSpeed = math.huge end },
    { Name = "INF RANGE", Apply = function(g) g.Radius = math.huge end },
    { Name = "INSTANT RELOAD", Apply = function(g) g.ReloadTime = 0 end },
    { Name = "NO RECOIL", Apply = function(g) g.CameraShakingEnabled = false end },
    { Name = "NO SPREAD", Apply = function(g) g.Spread = 0 end },
    { Name = "GIGANTIC AMMO", Apply = function(g) g.BulletSize = Vector3.new(8, 8, 100) end },
}

local selectedMods = {}
GunTab:CreateMultiDropdown({
    Name = "Select Mods (Combo)", Icon = "layers", Flag = "GunModsSelected",
    Options = (function()
        local t = {}
        for _, m in ipairs(MODS) do table.insert(t, m.Name) end
        return t
    end)(),
    Placeholder = "None selected",
    Tooltip = "Pick one or more mods, then press Apply Selected Mods",
    Callback = function(list) selectedMods = list end,
})

GunTab:CreateButton({
    Name = "Apply Selected Mods", Icon = "play",
    Callback = function()
        if #selectedMods == 0 then notify("Select mods in the dropdown first!", "x-circle") return end
        local map = {}
        for _, m in ipairs(MODS) do map[m.Name] = m.Apply end
        modifyGuns(function(g)
            for _, name in ipairs(selectedMods) do
                if map[name] then map[name](g) end
            end
        end, "Combo Mods")
    end,
})

GunTab:CreateButton({
    Name = "Open All (Except Big Ammo)", Icon = "sparkles",
    RequireConfirm = true,
    ConfirmTitle = "Open All Mods",
    ConfirmContent = "All gun mods will be enabled (except Gigantic Ammo). Continue?",
    ConfirmCooldown = 3,
    Callback = function()
        modifyGuns(function(g)
            for _, m in ipairs(MODS) do
                if m.Name ~= "GIGANTIC AMMO" then m.Apply(g) end
            end
        end, "Open All")
    end,
})

GunTab:CreateSection("Equip Tools")

--// [V3.4] Equip All Guns (PC) + hotkey
local function equipAllGunsPC()
    local c = getChar()
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    if not c or not bp then notify("Character/Backpack not ready", "x-circle") return end
    local n = 0
    for _, tool in ipairs(bp:GetChildren()) do
        if tool:IsA("Tool") then tool.Parent = c n += 1 end
    end
    notify("Equipped " .. n .. " guns", "check-circle")
end

GunTab:CreateButton({
    Name = "Equip All Guns (PC)", Icon = "package",
    Tooltip = "Equip every gun from your backpack at once. Hotkey: V (changeable below).",
    Callback = function()
        equipAllGunsPC()
    end,
})

GunTab:CreateKeybind({
    Name = "Equip All Guns Hotkey", Icon = "key", Flag = "EquipAllGunsKey",
    CurrentKeybind = Enum.KeyCode.V,
    Tooltip = "Press V to equip all guns instantly (PC)",
    Callback = function()
        equipAllGunsPC()
    end,
})

LoopToggle(GunTab, "Equip All Guns (Mobile)", "smartphone", "EquipAllMobile",
    "Auto equip all tools from backpack (for mobile)", 0.1, function()
        local c = getChar()
        local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
        if not c or not bp then return end
        for _, tool in ipairs(bp:GetChildren()) do
            if tool:IsA("Tool") then tool.Parent = c end
        end
    end)

--// ==========================================================
--// PART 1/2 DONE — PASTE PART 2/2 RIGHT BELOW THIS LINE
--// DO NOT EXECUTE UNTIL PART 2 IS PASTED!
--// ==========================================================

--[[ PART 2/2 : Antis + God Mode + Get Guns + Teleports + Craft + Final ]]

--// ==========================================================
--// TAB: ANTIS
--// ==========================================================
local AntiTab = Window:CreateTab("Antis", "shield")

AntiTab:CreateSection("Protection")

local ownerIds = { [135303445] = true, [984829886] = true }
local ownerConn = nil
AntiTab:CreateToggle({
    Name = "Anti-Owner (Auto Kick)", Icon = "shield-alert", Flag = "AntiOwner", Default = false,
    Tooltip = "Automatically kick you if an owner joins the server",
    Callback = function(v)
        if v then
            for _, p in ipairs(Players:GetPlayers()) do
                if ownerIds[p.UserId] then
                    pcall(function() LocalPlayer:Kick("Blocked User Joined: " .. p.Name) end)
                    return
                end
            end
            ownerConn = Players.PlayerAdded:Connect(function(p)
                if ownerIds[p.UserId] then
                    pcall(function() LocalPlayer:Kick("Blocked User Joined: " .. p.Name) end)
                end
            end)
            notify("Anti-Owner enabled", "shield-check")
        else
            if ownerConn then ownerConn:Disconnect() ownerConn = nil end
        end
    end,
})

AntiTab:CreateButton({
    Name = "Safe Incinerator", Icon = "flame",
    Callback = function()
        pcall(function() Workspace.Incinerator.Challenge1.Model.Model.ChallengeGate:Destroy() end)
        pcall(function() Workspace.Incinerator.Acid:Destroy() end)
        local inc = Workspace:FindFirstChild("Incinerator")
        if inc then
            for _, obj in ipairs(inc:GetChildren()) do
                if obj.Name == "FlameTrap" then pcall(function() obj:Destroy() end) end
            end
        end
        notify("Incinerator is safe", "check-circle")
    end,
})

AntiTab:CreateButton({
    Name = "Safe Mech O Lantern", Icon = "shield",
    Tooltip = "Click when the event starts • removes boss kill parts",
    Callback = function()
        for _, obj in ipairs(Workspace:GetChildren()) do
            if obj.Name == "MechGun" then pcall(function() obj:Destroy() end) end
        end
        local boss = findPath(Workspace, "CyberLand", "Mech O' Lantern")
        if boss then
            for _, name in ipairs({ "DamagePart", "GunSkill", "GunSkill2", "ScytheSkill", "Scythe" }) do
                local part = boss:FindFirstChild(name)
                if part then pcall(function() part:Destroy() end) end
            end
            notify("Mech O Lantern is safe", "check-circle")
        else
            notify("Boss not spawned yet (event not started?)", "x-circle")
        end
    end,
})

LoopToggle(AntiTab, "Anti-Mech-Gun", "shield", "AntiMechGun",
    "Auto destroy MechGun spawns", 0, function()
        for _, obj in ipairs(Workspace:GetChildren()) do
            if obj.Name == "MechGun" then pcall(function() obj:Destroy() end) end
        end
    end)

AntiTab:CreateButton({
    Name = "Anti One Hit Kill", Icon = "shield-check",
    Callback = function()
        local n = 0
        for _, model in ipairs(Workspace:GetDescendants()) do
            if model:IsA("Model") and model:FindFirstChildOfClass("Humanoid")
                and not Players:GetPlayerFromCharacter(model) then
                for _, d in ipairs(model:GetDescendants()) do
                    if d:IsA("TouchTransmitter") then
                        pcall(function() d:Destroy() end) n += 1
                    end
                end
            end
        end
        notify("Removed " .. n .. " kill touches", "check-circle")
    end,
})

AntiTab:CreateButton({
    Name = "Anti-Hunter", Icon = "eye-off",
    Callback = function()
        local maze = Workspace:FindFirstChild("MazeWorld")
        if not maze then notify("MazeWorld not found", "x-circle") return end
        local n = 0
        for _, obj in ipairs(maze:GetChildren()) do
            if obj.Name == "Hunter" then pcall(function() obj:Destroy() end) n += 1 end
        end
        notify("Removed " .. n .. " Hunters", "check-circle")
    end,
})

AntiTab:CreateButton({
    Name = "Anti-FlameTrap", Icon = "flame",
    Callback = function()
        local inc = Workspace:FindFirstChild("Incinerator")
        if not inc then notify("Incinerator not found", "x-circle") return end
        for _, obj in ipairs(inc:GetChildren()) do
            if obj.Name == "FlameTrap" then pcall(function() obj:Destroy() end) end
        end
        notify("FlameTraps removed", "check-circle")
    end,
})

AntiTab:CreateButton({
    Name = "Anti-FreezeTrap", Icon = "cloud",
    Callback = function()
        local ice = Workspace:FindFirstChild("IceZone")
        if not ice then notify("IceZone not found", "x-circle") return end
        for _, obj in ipairs(ice:GetChildren()) do
            if obj.Name == "FreezeTrap" then pcall(function() obj:Destroy() end) end
        end
        notify("FreezeTraps removed", "check-circle")
    end,
})

AntiTab:CreateButton({
    Name = "Anti-FactoryDead", Icon = "settings",
    Callback = function()
        local floor = Workspace:FindFirstChild("Floor 2")
        if not floor then notify("Floor 2 not found", "x-circle") return end
        for _, obj in ipairs(floor:GetChildren()) do
            if obj:IsA("Part") and obj.Name == "Part" then
                local tt = obj:FindFirstChildWhichIsA("TouchTransmitter")
                if tt then pcall(function() tt:Destroy() end) end
            end
        end
        notify("Factory kill parts disabled", "check-circle")
    end,
})

AntiTab:CreateButton({
    Name = "Anti-Bulls", Icon = "x-circle",
    Callback = function()
        local bulls = Workspace:FindFirstChild("Bulls")
        if not bulls then notify("Bulls not found", "x-circle") return end
        for _, obj in ipairs(bulls:GetChildren()) do
            pcall(function() obj:Destroy() end)
        end
        notify("Bulls removed", "check-circle")
    end,
})

AntiTab:CreateButton({
    Name = "Anti-Lava", Icon = "flame",
    Callback = function()
        local lava = Workspace:FindFirstChild("LavaZone")
        if not lava then notify("LavaZone not found", "x-circle") return end
        for _, d in ipairs(lava:GetDescendants()) do
            if d:IsA("BasePart") and d.Name == "Lava" then
                pcall(function() d.CanTouch = false end)
            end
        end
        notify("Lava is safe", "check-circle")
    end,
})

AntiTab:CreateSection("Universal")

AntiTab:CreateButton({ Name = "Anti-Fall", Icon = "navigation",
    Callback = function() runExternal("https://raw.githubusercontent.com/zephyr10101/AntiFall/main/Script", "Anti-Fall") end })
AntiTab:CreateButton({ Name = "Anti-Void", Icon = "shield",
    Callback = function() runExternal("https://rawscripts.net/raw/Universal-Script-Anti-Void-Script-18124", "Anti-Void") end })
AntiTab:CreateButton({ Name = "Anti-AFK", Icon = "clock",
    Callback = function() runExternal("https://raw.githubusercontent.com/evxncodes/mainroblox/main/anti-afk", "Anti-AFK") end })

--// ==========================================================
--// TAB: GOD MODE
--// ==========================================================
local GodTab = Window:CreateTab("God Mode", "shield-check")

GodTab:CreateParagraph({
    Title = "How It Works",
    Content = "Toggles keep auto-touching the armor so god mode never expires. Safe if the armor isn't on the map yet.",
    Icon = "info",
})

local ARMORS = {
    { Name = "God Mode Free", Armor = "Blizzard Armor", Flag = "GodFree", Icon = "shield" },
    { Name = "God Mode 10 Minutes", Armor = "Iron Armor - 10 min Playtime", Flag = "God10", Icon = "shield" },
    { Name = "God Mode 15 Minutes", Armor = "Silver Armor - 15 min Playtime", Flag = "God15", Icon = "shield" },
    { Name = "God Mode 30 Minutes", Armor = "Golden Armor - 30 min Playtime", Flag = "God30", Icon = "shield" },
    { Name = "God Mode 60 Minutes", Armor = "Diamond Armor - 60 min Playtime", Flag = "God60", Icon = "gem" },
    { Name = "God Mode Cultist Armor", Armor = "Cultist Armor", Flag = "GodCultist", Icon = "crown" },
}

local function armorHead(name)
    return findPath(Workspace, "Misc", name, "Head")
end

for _, a in ipairs(ARMORS) do
    LoopToggle(GodTab, a.Name, a.Icon, a.Flag, "Auto touch " .. a.Armor, 0, function()
        fireTouch(armorHead(a.Armor))
    end)
end

LoopToggle(GodTab, "God Mode CRAZY (All Armors)", "crown", "GodCrazy",
    "Touch ALL armors at once • strongest", 0.01, function()
        for _, a in ipairs(ARMORS) do
            fireTouch(armorHead(a.Armor))
        end
    end)

--// ==========================================================
--// TAB: GET GUNS
--// ==========================================================
local GetTab = Window:CreateTab("Get Guns", "database")

GetTab:CreateParagraph({ Title = "Information!", Content = "More Bypassed Get Guns Soon", Icon = "info" })

local function touchTarget(path, label)
    local part = findPath(Workspace, table.unpack(path))
    if fireTouch(part) then
        notify(label .. " ✓", "check-circle")
    else
        notify(label .. " not found (event not active?)", "x-circle")
    end
end

GetTab:CreateButton({
    Name = "Bypassed Get Ice Bow", Icon = "shield-check",
    Tooltip = "Don't spam click! Get the gun without a ban",
    Callback = function()
        task.spawn(function()
            teleport(CFrame.new(624.92657470703, 1142.2391357422, 750.24084472656))
            task.wait(1.3)
            local giver = findPath(Workspace, "IceZone", "GetIceCrossbow")
            if giver then
                local part = giver:IsA("Model")
                    and (giver.PrimaryPart or giver:FindFirstChildWhichIsA("BasePart"))
                    or giver
                if part then teleport(CFrame.new(part.Position)) end
                notify("Ice Bow obtained (bypassed)", "check-circle")
            else
                notify("GetIceCrossbow not found", "x-circle")
            end
        end)
    end,
})

GetTab:CreateButton({
    Name = "Get All Guns In This Tab", Icon = "sparkles",
    RequireConfirm = true,
    ConfirmTitle = "Get All Guns",
    ConfirmContent = "Grab all instant guns at once (Ice Bow, Lava, HEX, Red Missile, LXW). Continue?",
    ConfirmCooldown = 3,
    Callback = function()
        local paths = {
            { "IceZone", "GetIceCrossbow", "Head" },
            { "LavaZone", "Escape", "Head" },
            { "Exit" },
            { "Floor 2", "GetHEXGun", "Head" },
            { "Floor 2", "GetRedMissile", "Head" },
        }
        local n = 0
        for _, p in ipairs(paths) do
            if fireTouch(findPath(Workspace, table.unpack(p))) then n += 1 end
            task.wait(0.15)
        end
        notify("Got " .. n .. "/" .. #paths .. " guns", "check-circle")
    end,
})

GetTab:CreateButton({ Name = "Get Ice Bow (Instant)", Icon = "zap",
    Callback = function() touchTarget({ "IceZone", "GetIceCrossbow", "Head" }, "Ice Bow") end })
GetTab:CreateButton({ Name = "Get Lava Gun (Instant)", Icon = "flame",
    Callback = function() touchTarget({ "LavaZone", "Escape", "Head" }, "Lava Gun") end })
GetTab:CreateButton({ Name = "Get Hex Spitter (Instant)", Icon = "zap",
    Callback = function() touchTarget({ "Floor 2", "GetHEXGun", "Head" }, "Hex Spitter") end })
GetTab:CreateButton({ Name = "Get Red Missile (Instant)", Icon = "target",
    Callback = function() touchTarget({ "Floor 2", "GetRedMissile", "Head" }, "Red Missile") end })
GetTab:CreateButton({ Name = "Get LXW (Instant)", Icon = "zap",
    Callback = function() touchTarget({ "Exit" }, "LXW") end })

GetTab:CreateButton({
    Name = "Get Water Gun OP", Icon = "droplet",
    Tooltip = "Requires Instant E Button enabled",
    Callback = function()
        task.spawn(function()
            for _, valveName in ipairs({ "Valve1", "Valve2" }) do
                local valve = findPath(Workspace, "Sewer", valveName)
                local prompt = valve and valve:FindFirstChild("ProximityPrompt")
                local tries = 0
                while prompt and prompt.Enabled and tries < 60 and not Library._destroyed do
                    teleport(valve.CFrame)
                    firePrompt(prompt)
                    tries += 1
                    task.wait(0.1)
                end
            end
            teleport(CFrame.new(-362, 960, -54))
            notify("Water Gun sequence complete", "check-circle")
        end)
    end,
})

GetTab:CreateButton({
    Name = "Get Fire Sword OP", Icon = "flame",
    Tooltip = "Requires Instant E Button + Anti Bulls",
    Callback = function()
        task.spawn(function()
            local button = findPath(Workspace, "Incinerator", "ChallengeButton7", "Button")
            local prompt = button and button:FindFirstChild("ProximityPrompt")
            local tries = 0
            while prompt and prompt.Enabled and tries < 60 and not Library._destroyed do
                teleport(button.CFrame)
                firePrompt(prompt)
                tries += 1
                task.wait(0.1)
            end
            teleport(CFrame.new(61, 1062, 1158))
            notify("Fire Sword sequence complete", "check-circle")
        end)
    end,
})

GetTab:CreateButton({
    Name = "Get Security Tablet", Icon = "monitor",
    Tooltip = "Click after the boss dies",
    Callback = function()
        local obj = Workspace:FindFirstChild("GetSecurityTablet")
        if obj and obj:IsA("BasePart") then
            teleport(obj.CFrame)
            notify("Teleported to Security Tablet", "check-circle")
        else
            notify("GetSecurityTablet not spawned yet", "x-circle")
        end
    end,
})

GetTab:CreateButton({ Name = "Get Reapers Scythe", Icon = "zap",
    Callback = function() touchTarget({ "GetReaperGun" }, "Reapers Scythe") end })
GetTab:CreateButton({ Name = "Get RGB (Event)", Icon = "sparkles",
    Callback = function() touchTarget({ "CorruptedZone", "RGB - 9999 Cell", "Head" }, "RGB") end })
GetTab:CreateButton({ Name = "Get LXD (Event)", Icon = "gem",
    Callback = function() touchTarget({ "DeadGround", "LXD - 9999 Cell", "Head" }, "LXD") end })
GetTab:CreateButton({ Name = "Get Corrupted Rifle (Event)", Icon = "zap",
    Callback = function() touchTarget({ "NightCity", "Exit", "Head" }, "Corrupted Rifle") end })
GetTab:CreateButton({ Name = "Get ScareCrow Skull (Event)", Icon = "crown",
    Callback = function() touchTarget({ "GetScarecrowSkull" }, "ScareCrow Skull") end })
GetTab:CreateButton({ Name = "Get Mecha Gun (Event)", Icon = "cpu",
    Callback = function() touchTarget({ "CyberLand", "GetMechGun" }, "Mecha Gun") end })

--// ==========================================================
--// TAB: TELEPORTS
--// ==========================================================
local TPTab = Window:CreateTab("Teleports", "map-pin")

local TELEPORTS = {
    { Name = "Lobby", Pos = Vector3.new(710.11, 1149.99, 738.18) },
    { Name = "Ice Zone", Pos = Vector3.new(171, 674, 891) },
    { Name = "Robot Zone", Pos = Vector3.new(225, 982, 1068) },
    { Name = "Prison Zone", Pos = Vector3.new(-394, 1062, 1066) }, 
    { Name = "Reapers Room", Pos = Vector3.new(-192.62, 982.00, 279.22) },
    { Name = "Sherrif Room", Pos = Vector3.new(-492.40, 881.10, -278.16) },
    { Name = "Water Room", Pos = Vector3.new(-361.76, 971.10, -219.05) },
    { Name = "Crafting Room", Pos = Vector3.new(953.65, 1059.99, 714.63) },
    { Name = "Mineshaft", Pos = Vector3.new(-471, 753, 920) },
    { Name = "Mecha Boss", Pos = Vector3.new(794.52, 849.99, -615.50) },
    { Name = "Enter Wrong Portal", Pos = Vector3.new(246.69, 1099.08, 1813.13) },
    { Name = "Enter Portal", Pos = Vector3.new(-104.40, 982.50, 833.76) },
}

for _, tp in ipairs(TELEPORTS) do
    TPTab:CreateButton({
        Name = tp.Name, Icon = "navigation",
        Callback = function()
            if teleport(CFrame.new(tp.Pos)) then
                notify("Teleported: " .. tp.Name, "map-pin")
            else
                notify("Character not ready", "x-circle")
            end
        end,
    })
end

--// ==========================================================
--// TAB: CRAFT GUNS
--// ==========================================================
local CraftTab = Window:CreateTab("Craft Guns", "hammer")

local CRAFTS = {
    { Name = "Obsidian Gun", Req = "WaterGun + LavaGun", Part = "Obsidian Gun" },
    { Name = "Blue Missile Launcher", Req = "RedMissile + WaterGun", Part = "Blue Missile Launcher" },
    { Name = "Acid Gun", Req = "WaterGun + ReapersScythe", Part = "Acid Gun" },
    { Name = "Tracker", Req = "SecurityCamera + RGB", Part = "Tracker" },
    { Name = "Dual Revolver", Req = "Revolver + Dual LX3", Part = "Dual Revolver" },
    { Name = "Cleansed Rifle", Req = "Corrupted Rifle + LXW", Part = "Cleansed Rifle" },
    { Name = "Spitfire", Req = "Revolver + HexSpitter + Vulkan", Part = "Spitfire" },
    { Name = "Inglaciator", Req = "WaterGun + RedMissile + IceBow", Part = "Snowball Launcher" },
    { Name = "Brass Sword", Req = "Vulkan + HexSpitter + FireSword", Part = "Brass Sword" },
    { Name = "Solar Ray", Req = "LXW + HexSpitter + RGB + Vulkan", Part = "Solar Ray" },
}

for _, craft in ipairs(CRAFTS) do
    CraftTab:CreateButton({
        Name = craft.Name, Icon = "hammer",
        Tooltip = "Requires: " .. craft.Req,
        Callback = function()
            touchTarget({ "CraftingRoom", craft.Part, "Head" }, craft.Name)
        end,
    })
end

--// ==========================================================
--// FINALIZATION
--// ==========================================================

local acRemoved = destroyACParts()

pcall(function()
    local sign = findPath(Workspace, "MazeWorld", "ESCAPE FROM THIS HELL")
    if sign then sign:Destroy() end
end)

acMaxToggle:Set(true)

if Window._extraCleanups then
    table.insert(Window._extraCleanups, function()
        cfSpeedOn = false
        pcall(function() if cfConn then cfConn:Disconnect() end end)
        --// Player ESP
        StopLoop("PlayerESPUpdate")
        if playerESPAddedConn then pcall(function() playerESPAddedConn:Disconnect() end) playerESPAddedConn = nil end
        if playerESPRemovingConn then pcall(function() playerESPRemovingConn:Disconnect() end) playerESPRemovingConn = nil end
        for _, plr in ipairs(Players:GetPlayers()) do clearPlayerESP(plr) end
        --// Mob ESP
        StopLoop("MobESPUpdate")
        if mobESPConn then pcall(function() mobESPConn:Disconnect() end) mobESPConn = nil end
        for model in pairs(mobESPObjects) do removeMobESP(model) end
        --// Auto Supply
        if autoSupplyConn then pcall(function() autoSupplyConn:Disconnect() end) autoSupplyConn = nil end
        autoSupplyQueue = {}
        --// AC hooks
        StopLoop("BypassACMax")
        unhookAC()
    end)
end

--// [V3.4] cleanup for the new features
if Window._extraCleanups then
    table.insert(Window._extraCleanups, function()
        disconnectSafeRespawn()
        StopLoop("EventPanelTick")
        StopLoop("SupplyPanelTick")
        StopLoop("KillAllMonsters")
        if epDragConn then pcall(function() epDragConn:Disconnect() end) epDragConn = nil end
        if eventPanelGui then pcall(function() eventPanelGui:Destroy() end) end
        if spDragConn then pcall(function() spDragConn:Disconnect() end) spDragConn = nil end
        if supplyPanelGui then pcall(function() supplyPanelGui:Destroy() end) end
        if noclipConn then pcall(function() noclipConn:Disconnect() end) noclipConn = nil end
        if infJumpConn then pcall(function() infJumpConn:Disconnect() end) infJumpConn = nil end
        if flyConn then pcall(function() flyConn:Disconnect() end) flyConn = nil end
        flyOn = false
    end)
end

MainTab:Activate()

Library:Notify("Script loaded " .. acRemoved .. " AC decoys destroyed • Bypass MAX enabled!", 5, "Ro-netrium", "check-circle")

-- Instant Click Activeted
for i,v in pairs(game:GetService("Workspace"):GetDescendants()) do
	if v:IsA("ProximityPrompt") then
		v["HoldDuration"] = 0
	end
end
 
 
game:GetService("ProximityPromptService").PromptButtonHoldBegan:Connect(function(v)
    v["HoldDuration"] = 0
end)

-- Bypass Anti-Cheat
loadstring(game:HttpGet("https://raw.githubusercontent.com/c00lhaxOFFICAL/GrayScriptsAntiCheatRemoverV2LITE/refs/heads/main/GrayGrayGray"))()
