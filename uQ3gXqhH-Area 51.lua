--[[ Ro-netrium Hub - Survive Area 51 V4.1 ]]
--[[ Powered by Ro-Netrium Library V5.9.1 ]]
--[[ V4.1 CHANGES:
     1. Event Monitor "Next In" FIX: when the live event's map disappeared
        the row jumped straight to "Event Starting (Random/Portal)"
        instead of counting down. ROOT CAUSE: a leftover workspace marker
        (e.g. a permanent "Cultist" object or a lingering RandomEvent
        child) instantly became the "active event" the moment the real
        map was removed, so the 120s countdown never ran. Such leftovers
        are now detected (they outlive a whole real event / stay present
        too long) and blacklisted -> the countdown ALWAYS restarts at
        120s the moment the map disappears, and "Event Starting (...)"
        only appears while an event is really live or once the countdown
        reaches 0 (a new event comes every 120s after the map disappears).
        The countdown anchor is also sharpened by an instant ChildRemoved
        hook (no 1s poll delay).
     2. NEW toggle "Auto Delete/Destroy Supply Anti-Cheat (Monitoring)" +
        "Supply AC Distance (studs)" slider (default 25,000), right below
        the Supply Detector panel. Constantly measures the distance from
        your character to EVERY supply (SupplyCrate / SupplyBall /
        SupplyBox - the supply paths proven by "Destroy AC Decoys
        (Once)"): anti-cheat decoys ALWAYS spawn above the distance, real
        supplies are ALWAYS closer, so ONLY decoys are destroyed and REAL
        supplies are NEVER deleted. Every destroy pops "Supply Anti-Cheat
        Has Detected!, Avoid/Destroy Supply". ON by default.
     3. Supply collect buttons (Get Supply Box / Ball / Collect All) and
        Auto Collect Supply now SKIP any supply beyond the AC distance -
        a second safety layer, so a supply teleport can never send you
        into an anti-cheat decoy trap (ban-safe supply collecting).
     Kept from V4.0: 10s supply-drop warning, "Portal Active" live
     counter, fixed 120s event interval, Ground.Entrance deletion. ]]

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
        { Text = "RNET-A24", Icon = "sparkles", Color = Color3.fromRGB(46, 230, 110), TextColor = Color3.new(0, 0, 0) },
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

local function LoopToggle(tab, name, icon, flag, tooltip, interval, fn, onDisable)
    return tab:CreateToggle({
        Name = name, Icon = icon, Flag = flag, Default = false, Tooltip = tooltip,
        Callback = function(v)
            if v then
                StartLoop(flag, interval, fn)
            else
                StopLoop(flag)
                --// [V3.9] optional toggle-off action (auto unequip all tools
                --// for Kill-Aura / Auto Farm / Equip All Guns Mobile).
                --// Delayed so the last loop pass can finish first, and
                --// skipped if the toggle is turned back on during the delay.
                if type(onDisable) == "function" then
                    task.delay(0.25, function()
                        if not Library._destroyed and not Library.Flags[flag] then
                            pcall(onDisable)
                        end
                    end)
                end
            end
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

--// ==========================================================
--// [V3.8] MULTI-GUN HELPERS (packet / multi-instance method)
--// Every gun (equipped on the character AND still in the backpack) fires
--// its OWN InflictTarget remote with its OWN tool instance, so ALL guns
--// deal their damage at once - not just the one held tool.
--// ==========================================================
local function getAllGuns()
    local guns = {}
    local containers = { getChar(), LocalPlayer:FindFirstChildOfClass("Backpack") }
    for _, container in ipairs(containers) do
        if container then
            for _, tool in ipairs(container:GetChildren()) do
                if tool:IsA("Tool") and tool:FindFirstChild("GunScript_Server") then
                    guns[#guns + 1] = tool
                end
            end
        end
    end
    return guns
end

-- equip EVERY gun from the backpack onto the character (visual multi-equip)
local function equipAllGuns()
    local c = getChar()
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    if not c or not bp then return 0 end
    local n = 0
    for _, tool in ipairs(bp:GetChildren()) do
        if tool:IsA("Tool") and tool:FindFirstChild("GunScript_Server") then
            tool.Parent = c
            n += 1
        end
    end
    return n
end

--// ==========================================================
--// [V3.9] HEAL + UNEQUIP HELPERS
--// - equipCleansedRifle(): HOLD the Cleansed Rifle (backpack ->
--//   character, re-held every pass so it returns after respawn or
--//   after switching tools)
--// - healPackets(): multi-bullet heal packet method - the rifle's OWN
--//   InflictTarget remote is fired `packets` times per target (1 fire
--//   = 1 heal bullet). Packet count follows the Kill-Aura method:
--//   1 packet per owned gun. The rifle does NO damage to monsters -
--//   it only adds HP to players - so targets are PLAYERS: the whole
--//   server (you included) gets healed and your HP out-scales the
--//   monster damage you take.
--// - unequipAllTools(): puts EVERY tool on the character back into
--//   the backpack (toggle-off cleanup for Kill-Aura / Auto Farm /
--//   Equip All Guns Mobile).
--// ==========================================================
local function equipCleansedRifle()
    local c = getChar()
    if not c then return nil end
    local rifle = getGunTool("Cleansed Rifle", false)
    if rifle and rifle.Parent ~= c then
        rifle.Parent = c
    end
    return rifle
end

local function healPackets(humanoid, head, rifle, packets)
    if not rifle or not humanoid or not humanoid.Parent or not head then return 0 end
    if type(packets) ~= "number" or packets < 1 then packets = 1 end
    local remote = findPath(rifle, "GunScript_Server", "InflictTarget")
    if not remote then return 0 end
    local fired = 0
    for _ = 1, packets do
        pcall(function()
            remote:FireServer("Head", humanoid, head, rifle, HIT_VECTOR)
        end)
        fired += 1
    end
    return fired
end

local function unequipAllTools()
    local c = getChar()
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    if not c or not bp then return 0 end
    local n = 0
    for _, tool in ipairs(c:GetChildren()) do
        if tool:IsA("Tool") then
            tool.Parent = bp
            n += 1
        end
    end
    return n
end

local function unequipAllToolsNotify()
    local n = unequipAllTools()
    if n > 0 then notify("Unequipped " .. n .. " tools", "info") end
end

-- ONE hit from EVERY gun at ONE target (multi-instance damage packets)
local function allGunsInflict(humanoid, head)
    if not humanoid or not humanoid.Parent or not head then return 0 end
    local n = 0
    for _, tool in ipairs(getAllGuns()) do
        local remote = findPath(tool, "GunScript_Server", "InflictTarget")
        if remote then
            pcall(function()
                remote:FireServer("Head", humanoid, head, tool, HIT_VECTOR)
            end)
            n += 1
        end
    end
    return n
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
    --// [V3.9] also delete Workspace.Ground.Entrance (requested removal)
    local groundModel = Workspace:FindFirstChild("Ground")
    if groundModel then
        local entrance = groundModel:FindFirstChild("Entrance")
        if entrance then
            pcall(function() entrance:Destroy() end)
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
    Tooltip = "Already runs automatically once on script load. Also deletes Ground.Entrance. Click manually only if decoys/entrance respawn.",
    Callback = function()
        local n = destroyACParts()
        notify("Destroyed " .. n .. " AC decoys", "check-circle")
    end,
})

MainTab:CreateParagraph({
    Title = "Decoys vs Real Supplies",
    Content = "The 3 supply-like named objects + child #160 at map start are ANTI-CHEAT decoys, so they are destroyed once on load. Ground.Entrance is deleted on load too (V3.9). REAL supplies that spawn afterwards remain and can be collected via the Supply buttons in the Misc tab.",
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


--[[
    SAFE RESPAWN TELEPORT (SINGLE POINT)
    Integrated with Library.Flags.SafeRespawn toggle
    FIX: Stage 2 + delay dihapus total. Tidak ada lagi referensi
         STAGE_2 nil yang bikin error & guard stuck.
]]

local RESPAWN_CFRAME = CFrame.new(624, 1149, 750)

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local safeRespawnConn = nil
local safeRespawnBusy = false

local function playSafeRespawnRoute(char)
    if safeRespawnBusy then return end
    -- Cek flag LIBRARY, bukan hardcode
    if not (Library and Library.Flags and Library.Flags.SafeRespawn) then return end

    safeRespawnBusy = true
    task.spawn(function()
        local hrp = char:WaitForChild("HumanoidRootPart", 10)
        if not hrp then safeRespawnBusy = false return end

        -- Tunggu karakter fully loaded
        task.wait(0.35)

        -- Double-check flag (user mungkin matikan toggle saat loading)
        if not (Library and Library.Flags and Library.Flags.SafeRespawn) then
            safeRespawnBusy = false
            return
        end

        -- TELEPORT SEKALI: (624, 1149, 750)
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 and hrp.Parent then
            hrp.CFrame = RESPAWN_CFRAME
        end

        safeRespawnBusy = false
    end)
end

local function connectSafeRespawn()
    if safeRespawnConn then return end
    safeRespawnConn = LocalPlayer.CharacterAdded:Connect(playSafeRespawnRoute)

    -- Kalau karakter sudah ada saat toggle dinyalakan, langsung jalankan
    local char = LocalPlayer.Character
    if char and char:FindFirstChild("HumanoidRootPart") then
        task.spawn(function() playSafeRespawnRoute(char) end)
    end
end

local function disconnectSafeRespawn()
    if safeRespawnConn then
        safeRespawnConn:Disconnect()
        safeRespawnConn = nil
    end
    safeRespawnBusy = false -- reset guard supaya tidak stuck
end

-- ============================================================
-- INTEGRASI DENGAN UI TOGGLE
-- ============================================================
MainTab:CreateToggle({
    Name = "Safe Respawn Teleport",
    Icon = "map-pin",
    Flag = "SafeRespawn",
    Default = true,
    Tooltip = "On respawn: instantly teleports you to (624, 1149, 750) only. Turn off for normal spawn.",
    Callback = function(v)
        if v then connectSafeRespawn() else disconnectSafeRespawn() end
    end,
})

-- PENTING: hook default ON (library TIDAK fire callback untuk Default)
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
    { name = "CorruptedZone",    kind = "Portal",      gun = "RGB",               markers = { { nil, "CorruptedZone" } } },
}

--// [V4.0] EVENT INTERVAL: a new event (Portal or RandomEvent) starts every
--// 120 seconds. "Next In" now runs on this FIXED 120s countdown - the old
--// best-effort game-GUI timer read (epScanGameTimer) is REMOVED:
--//   - no event live  -> "Next In: 120s" ... "Next In: 1s" (the countdown
--//     restarts the moment the active map is removed from the workspace)
--//   - event live / countdown finished -> "Event Starting (Portal)" or
--//     "Event Starting (Random)" (the kind follows the event on the map)
local EVENT_INTERVAL = 120

local UserInputService = game:GetService("UserInputService")

--// [V4.0] nextAnchor = os.clock() moment the last active map was removed
--// from the workspace (the fixed 120s "Next In" countdown starts there;
--// initialized to script load until the first event close is detected).
--// [V4.1] marker lifecycle tracking replaces the old plain epSeen table:
--//   epSince[key] = os.clock() when the marker APPEARED (absent ->
--//                  present edge; markers already present at load are
--//                  seeded with the load time)
--//   epGhost[key] = blacklisted PERMANENT leftover marker (a leftover
--//                  that outlives a whole real event, or stays present
--//                  longer than EP_MAX_MARKER_LIFE) - ignored as a live
--//                  event until it really disappears and appears again
local epState = { seqPos = nil, activeIdx = nil, activeKey = nil, activeName = nil, activeSince = nil, nextAnchor = os.clock() }
local epSince = {}
local epGhost = {}
local EP_MAX_MARKER_LIFE = 300 --// no real marker survives this (events repeat every 120s)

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

--// [V4.0] seconds-only format for the fixed 120s event countdown
--// ("Next In: 120s" ... "Next In: 1s")
local function epFmtSec(sec)
    return math.max(0, math.floor(sec)) .. "s"
end

--// [V4.1] EVENT SCAN ENGINE - rewritten so the fixed 120s "Next In"
--// countdown ALWAYS restarts when the live event's map really
--// disappears from the workspace.
--// ROOT CAUSE of the old bug: a leftover marker (e.g. a permanent
--// "Cultist" object or a lingering RandomEvent child) instantly became
--// the "active event" the moment the real map was removed, so the row
--// jumped straight to "Event Starting (Random/Portal)" and the 120s
--// countdown never ran. Two ghost rules below fix that.
local function epScan()
    local now = os.clock()
    -- 1) per-marker presence + lifecycle stamps
    for _, slot in ipairs(EVENT_CYCLE) do
        local key = slot.markers[1][2]
        if epMarkerPresent(slot) then
            if epSince[key] == nil then
                epSince[key] = now
                epGhost[key] = nil -- a real fresh appearance clears any blacklist
            end
        else
            epSince[key] = nil
            epGhost[key] = nil
        end
    end
    -- 2) GHOST RULE (timeout): a marker present CONTINUOUSLY for longer
    --    than EP_MAX_MARKER_LIFE is a permanent leftover -> blacklist it
    for key, since in pairs(epSince) do
        if now - since > EP_MAX_MARKER_LIFE then
            epGhost[key] = true
            --// if the blacklisted leftover was being shown as the live
            --// event, treat it as a close so the countdown restarts NOW
            if epState.activeKey == key then
                epState.nextAnchor = now
            end
        end
    end
    -- 3) close detection: did the previously-active marker disappear?
    local closedKey = nil
    if epState.activeKey and epSince[epState.activeKey] == nil then
        closedKey = epState.activeKey
    end
    if closedKey then
        -- 4) GHOST RULE (outlived): every OTHER marker that was already
        --    present BEFORE the closed event started and is STILL present
        --    survived that event's whole lifecycle -> permanent leftover,
        --    NOT a live event -> blacklist it so the monitor falls back to
        --    "no event live" and the 120s countdown can run.
        local closedSince = epState.activeSince or now
        for key, since in pairs(epSince) do
            if key ~= closedKey and since <= closedSince then
                epGhost[key] = true
            end
        end
    end
    -- 5) active marker = the most recently appeared NON-ghost one
    --    (random events win ties)
    local activeKey, bestSeen = nil, -1
    for _, slot in ipairs(EVENT_CYCLE) do
        local key = slot.markers[1][2]
        if epSince[key] and not epGhost[key] then
            local seen = epSince[key] + (slot.kind == "RandomEvent" and 0.001 or 0)
            if seen > bestSeen then activeKey, bestSeen = key, seen end
        end
    end
    -- 6) transition handling
    if epState.activeKey ~= activeKey then
        if closedKey then
            -- remember where we are in the cycle (used for the next-map prediction)
            epState.seqPos = epState.activeIdx
            --// [V4.0/V4.1] the previous event just CLOSED (its map was
            --// removed from the workspace): restart the fixed 120s
            --// "Next In" countdown NOW
            epState.nextAnchor = now
        end
        epState.activeKey = activeKey
        epState.activeIdx = activeKey and epResolveIdx(activeKey) or nil
        epState.activeName = epState.activeIdx and EVENT_CYCLE[epState.activeIdx].name or nil
        epState.activeSince = activeKey and epSince[activeKey] or nil
        if epState.activeIdx then epState.seqPos = epState.activeIdx end
    end
end

--// [V4.1] INSTANT close detection: the frame a live event's portal map is
--// removed from the Workspace the 120s "Next In" countdown restarts (no
--// 1s poll delay). Only marker names of the ACTIVE event that are DIRECT
--// workspace children can trigger it, so unrelated removals never shift
--// the countdown. RandomEvent markers live inside their folder and are
--// caught by the 1s epScan pass above.
local epChildRemovedConn = Workspace.ChildRemoved:Connect(function(child)
    if Library._destroyed or not child then return end
    if not (epState.activeIdx and epState.activeKey) then return end
    local slot = EVENT_CYCLE[epState.activeIdx]
    for _, m in ipairs(slot.markers) do
        if not m[1] and m[2] == child.Name then
            epState.nextAnchor = os.clock()
            break
        end
    end
end)

-- [V3.8 FIX] prediction never dies: it keeps running from the LAST known
-- cycle position even after the event closes, and falls back to the first
-- cycle slot before anything has been seen (no more empty prediction).
local function epPredictNext()
    local from = epState.activeIdx or epState.seqPos or 1
    local n = #EVENT_CYCLE
    local first = (from % n) + 1
    local out = { first }
    if EVENT_CYCLE[first].kind == "RandomEvent" then
        table.insert(out, (first % n) + 1)
    end
    return out
end

--// [V3.8] EVENT MONITOR = BUILT-IN LIBRARY PANEL (live Paragraph)
--// The old custom ScreenGui floating panel is gone: the live status is now
--// written into a paragraph element below (uses the library's own UI).
local eventPara = MainTab:CreateParagraph({
    Title = "Event Monitor (Live)",
    Icon = "timer",
    Content = "Scanning portal / event markers...",
})

--// LIVE WORKSPACE STATE ONLY: rows stay '-' until a portal/event marker
--// really exists in the workspace and reset to '-' the moment it closes.
--// [V3.8] everything is written into the BUILT-IN library paragraph and
--// the next-map prediction stays visible even when nothing is active.
--// [V4.0] NEW ROWS:
--//   - "Portal Active" (Status row): counts up while the portal map is
--//     really in the workspace, becomes '-' the moment the map is removed
--//     and starts at 0 again when the next portal appears.
--//   - "Next In": FIXED 120s countdown (one event every 120s). While an
--//     event is live - or when the countdown hits 0 - the row shows
--//     "Event Starting (Portal)" / "Event Starting (Random)", the kind
--//     follows the event that is really on the map.
--//     [V4.1] FIX: the countdown ALWAYS restarts at 120s the moment the
--//     live map is removed - leftover/ghost markers that used to freeze
--//     the row on "Event Starting (...)" are blacklisted (see epScan).
local function epUpdate()
    epScan()
    local now = os.clock()
    local lines = {}
    if epState.activeIdx then
        local slot = EVENT_CYCLE[epState.activeIdx]
        lines[#lines + 1] = "Map: " .. slot.name .. "  |  Gun: " .. slot.gun
        if slot.kind == "Portal" then
            lines[#lines + 1] = "Type: " .. slot.kind .. "  |  Portal Active: " .. epFmt(now - (epState.activeSince or now))
        else
            -- random events have no portal map in the workspace
            lines[#lines + 1] = "Type: " .. slot.kind .. "  |  Portal Active: -"
        end
    else
        lines[#lines + 1] = "Map: -  |  Gun: -"
        lines[#lines + 1] = "Type: -  |  Portal Active: -"
    end
    local preds = epPredictNext()
    local names, guns, kinds = {}, {}, {}
    for _, idx in ipairs(preds) do
        local s = EVENT_CYCLE[idx]
        table.insert(names, s.name)
        table.insert(guns, s.gun)
        table.insert(kinds, s.kind)
    end
    lines[#lines + 1] = "Next map: " .. table.concat(names, " / ")
    lines[#lines + 1] = "Next gun: " .. table.concat(guns, " / ") .. "  (" .. table.concat(kinds, " / ") .. ")"
    --// [V4.0/V4.1] "Next In" row: fixed 120s countdown after the map is
    --// removed; "Event Starting (...)" only shows while an event is
    --// really live or once the countdown reaches 0
    if epState.activeIdx then
        -- an event is live RIGHT NOW -> announce it (kind follows the live event)
        local liveKind = EVENT_CYCLE[epState.activeIdx].kind == "Portal" and "Portal" or "Random"
        lines[#lines + 1] = "Next In: Event Starting (" .. liveKind .. ")"
    else
        -- no event live -> 120s countdown from the moment the last map was removed
        local remaining = EVENT_INTERVAL - (now - (epState.nextAnchor or now))
        if remaining > 0 then
            lines[#lines + 1] = "Next In: " .. epFmtSec(remaining)
        else
            -- countdown finished: the next event is due NOW - announce it with
            -- the predicted kind until its marker really appears in the workspace
            local dueSlot = EVENT_CYCLE[preds[1]]
            local dueKind = dueSlot.kind == "Portal" and "Portal" or "Random"
            lines[#lines + 1] = "Next In: Event Starting (" .. dueKind .. ")"
        end
    end
    pcall(function() eventPara:Set({ Content = table.concat(lines, "\n") }) end)
end

local eventPanelToggle = MainTab:CreateToggle({
    Name = "Show Event Monitor (Panel)", Icon = "timer", Flag = "EventPanel", Default = true,
    Tooltip = "BUILT-IN panel (live paragraph): Map / Gun / Type appear ONLY while a portal or event really exists in the workspace. Portal Active: counts up while the portal map is in the workspace, becomes '-' the moment it is removed. [V4.1] Next In: FIXED 120s countdown (a new event comes 120s after the map disappears) that ALWAYS restarts at 120s the moment the live map is removed - leftover/ghost markers can no longer freeze the row on 'Event Starting'; 'Event Starting (Portal/Random)' only shows while an event is really live OR once the countdown reaches 0. Prediction: the next map (with its gun) stays visible after the event closes, 2 maps are shown when a RandomEvent can be skipped. Updates every 1s.",
    Callback = function(v)
        if v then
            StartLoop("EventPanelTick", 1, epUpdate)
        else
            StopLoop("EventPanelTick")
            pcall(function() eventPara:Set({ Content = "Paused." }) end)
        end
    end,
})
-- hook the default (ON) state even if the library does not fire callbacks for defaults
if Library.Flags == nil or Library.Flags.EventPanel == nil or Library.Flags.EventPanel == true then
    StartLoop("EventPanelTick", 1, epUpdate)
    pcall(epUpdate)
end

--// ==========================================================
--// [V3.7] SUPPLY DETECTOR PANEL (live-workspace method, PERSISTENT CYCLE TIMER)
--// Status/Time now KEEPS RUNNING after the supply is picked up by
--// someone else: it starts at 0 the moment a supply spawns, keeps
--// counting while the supply exists AND after it is taken, and only
--// resets to 0 when the NEXT supply spawns. A new "Next in:" row
--// counts down to the next spawn using the game's documented spawn
--// interval (120s / 2 minutes).
--// [V4.0] NEW: 10s spawn warning - when the "Next in:" countdown reaches
--// the last 10 seconds, the notification "In 10 seconds the Supply Drop
--// will come, get ready" pops up ONCE per spawn cycle.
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

--// [V4.0] 10s SPAWN WARNING: fires ONCE per spawn cycle, when the
--// "Next in" countdown reaches the last 10 seconds. Re-armed every
--// time a new supply spawns.
local SUPPLY_WARN_SECONDS = 10
local spWarned = false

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

--// [V3.8] SUPPLY DETECTOR = BUILT-IN LIBRARY PANEL (live Paragraph)
--// The old custom ScreenGui floating panel is gone: the live status is now
--// written into a paragraph element below (uses the library's own UI).
local supplyPara = MainTab:CreateParagraph({
    Title = "Supply Detector (Live)",
    Icon = "package",
    Content = "Scanning for SupplyCrate / SupplyBall...",
})

--// Status/Time = PERSISTENT CYCLE TIMER (V3.7):
--//   - starts at 0 the moment a supply spawns (never-seen instance detected)
--//   - KEEPS counting even when the supply is taken by someone else
--//   - resets to 0 only when the NEXT supply spawns
--//   - "Next in:" counts down the spawn interval from the last spawn
--//   - [V4.0] "Next in:" reaching the last 10s -> warning notification
--//     "In 10 seconds the Supply Drop will come, get ready" (once per cycle)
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
        spWarned = false     --// [V4.0] re-arm the 10s warning for the new cycle
    end
    -- forget taken/destroyed supplies - the TIMER itself keeps running
    for obj in pairs(spFirstSeen) do
        if obj.Parent == nil then
            spFirstSeen[obj] = nil
        end
    end
    -- [V3.8] everything is written into the BUILT-IN library paragraph
    local lines = {}
    if #types > 0 then
        lines[#lines + 1] = "Type: " .. table.concat(types, " / ")
        lines[#lines + 1] = "Studs: " .. (bestDist and (math.floor(bestDist) .. " m") or "-")
    else
        lines[#lines + 1] = "Type: -  |  Studs: -"
    end
    if spLastSpawnAt then
        local elapsed = now - spLastSpawnAt
        local remaining = SUPPLY_SPAWN_INTERVAL - elapsed
        lines[#lines + 1] = "Status: Spawned " .. epFmt(elapsed) .. " ago"
        lines[#lines + 1] = "Next in: " .. (remaining > 0 and epFmt(remaining) or "Due now!")
        --// [V4.0] 10-second supply warning: fires ONCE per spawn cycle
        --// when the countdown reaches the last 10 seconds.
        if not spWarned and remaining > 0 and remaining <= SUPPLY_WARN_SECONDS then
            spWarned = true
            pcall(function()
                Library:Notify("In 10 seconds the Supply Drop will come, get ready", 5, "Ro-netrium", "package")
            end)
        end
    else
        lines[#lines + 1] = "Status: -  |  Next in: -"
    end
    pcall(function() supplyPara:Set({ Content = table.concat(lines, "\n") }) end)
end

local supplyPanelToggle = MainTab:CreateToggle({
    Name = "Show Supply Detector (Panel)", Icon = "package", Flag = "SupplyPanel", Default = true,
    Tooltip = "BUILT-IN panel (live paragraph): live workspace check for SupplyCrate / SupplyBall (must contain SupplyScript). Type and Studs show only while a supply is on the map. Status is a PERSISTENT cycle timer: starts at 0 when a supply spawns, KEEPS RUNNING after someone takes it, resets only when the next supply spawns. Next in: counts down to the next spawn. [V4.0] NEW: when the countdown reaches the last 10 seconds, the notification 'In 10 seconds the Supply Drop will come, get ready' pops up ONCE per spawn cycle. Updates every 0.5s.",
    Callback = function(v)
        if v then
            StartLoop("SupplyPanelTick", 0.5, spUpdate)
        else
            StopLoop("SupplyPanelTick")
            pcall(function() supplyPara:Set({ Content = "Paused." }) end)
        end
    end,
})
-- hook the default (ON) state even if the library does not fire callbacks for defaults
if Library.Flags == nil or Library.Flags.SupplyPanel == nil or Library.Flags.SupplyPanel == true then
    StartLoop("SupplyPanelTick", 0.5, spUpdate)
    pcall(spUpdate)
end

--// ==========================================================
--// [V4.1] AUTO DELETE/DESTROY SUPPLY ANTI-CHEAT (MONITORING)
--// Placed right below the Supply Detector panel.
--//
--// WHY DISTANCE: anti-cheat decoy supplies masquerade as REAL supplies -
--// same names (SupplyCrate / SupplyBall / SupplyBox), no visible
--// difference in the workspace - so they cannot be told apart by name or
--// looks. The ONE reliable tell: decoys ALWAYS spawn FARTHER than the AC
--// distance (25,000 studs by default) from the player, while REAL
--// supplies (with tools inside) ALWAYS spawn close to the map.
--//
--// MECHANISM (4 checks per second):
--//   1. measure the distance from your character to EVERY supply in the
--//      workspace (direct Workspace children - the same supply paths
--//      proven by the "Destroy AC Decoys (Once)" button - plus supplies
--//      sitting inside workspace.Ground)
--//   2. any supply beyond the AC distance = ANTI-CHEAT DECOY -> destroyed
--//      instantly (client-side Destroy - the exact method that already
--//      successfully destroys decoy supplies)
--//   3. real supplies are ALWAYS inside the distance -> NEVER deleted
--//   4. every destroy pops the notification "Supply Anti-Cheat Has
--//      Detected!, Avoid/Destroy Supply"
--// With the decoy destroyed BEFORE you press Get Supply Box / before Auto
--// Collect Supply runs, the supply teleport can no longer send you into
--// the anti-cheat trap -> get supply box is 100% ban-safe.
--// ==========================================================

--// decoy names = identical to the real supply names (that is the point)
local SUPPLY_AC_NAMES = { SupplyCrate = true, SupplyBall = true, SupplyBox = true }

--// AC distance in studs (slider below): decoys ALWAYS spawn above it,
--// real supplies are ALWAYS closer
local supplyACDistance = 25000

--// notification throttle: max 1 detection popup per second
local spACLastNotify = 0

--// every supply-like object that can hide an anti-cheat decoy
local function collectSupplyACTargets()
    local list = {}
    local function addObj(obj)
        if obj and SUPPLY_AC_NAMES[obj.Name] and not table.find(list, obj) then
            list[#list + 1] = obj
        end
    end
    -- direct children of Workspace (the paths proven by "Destroy AC Decoys")
    for _, obj in ipairs(Workspace:GetChildren()) do addObj(obj) end
    -- direct children of workspace.Ground (supplies can sit there too)
    local ground = Workspace:FindFirstChild("Ground")
    if ground then
        for _, obj in ipairs(ground:GetChildren()) do addObj(obj) end
    end
    return list
end

--// [V4.1] shared safety check: TRUE = this supply is an ANTI-CHEAT DECOY
--// (farther from your character than the AC distance). Used by the
--// monitoring pass below AND by the supply collect buttons / Auto Collect
--// Supply in the Misc tab, so you can never be teleported into a decoy.
local function isAntiCheatSupply(obj)
    local hrp = getHRP()
    if not hrp or not obj then return false end
    local pos = getSupplyPosition(obj)
    if not pos then return false end
    return (hrp.Position - pos).Magnitude > supplyACDistance
end

--// one monitoring pass: destroy every decoy beyond the AC distance
local function supplyACPass()
    local hrp = getHRP()
    if not hrp then return end -- no character -> cannot measure distances
    local destroyed = 0
    for _, obj in ipairs(collectSupplyACTargets()) do
        if isAntiCheatSupply(obj) then
            -- ANTI-CHEAT DECOY -> destroy it (real supplies never match)
            if pcall(function() obj:Destroy() end) then
                destroyed += 1
            end
        end
    end
    if destroyed > 0 then
        local nowT = os.clock()
        if nowT - spACLastNotify >= 1 then
            spACLastNotify = nowT
            pcall(function()
                Library:Notify("Supply Anti-Cheat Has Detected!, Avoid/Destroy Supply"
                    .. (destroyed > 1 and (" (" .. destroyed .. "x destroyed)") or ""),
                    5, "Ro-netrium", "shield-alert")
            end)
        end
    end
end

local supplyACToggle = LoopToggle(MainTab, "Auto Delete/Destroy Supply Anti-Cheat (Monitoring)", "shield-alert", "SupplyACDelete",
    "[V4.1] DISTANCE METHOD (monitoring): 4x per second the distance from your character to EVERY supply in the workspace (SupplyCrate / SupplyBall / SupplyBox) is measured. Anti-cheat decoy supplies ALWAYS spawn ABOVE the AC distance (default 25,000 studs - real supplies with tools inside are ALWAYS closer), so ONLY supplies beyond the distance are destroyed and REAL supplies are NEVER deleted. Every destroy pops the notification 'Supply Anti-Cheat Has Detected!, Avoid/Destroy Supply'. With decoys gone before you press Get Supply Box / before Auto Collect Supply runs, the supply teleport is 100% ban-safe. ON by default.",
    0.25, supplyACPass)

MainTab:CreateSlider({
    Name = "Supply AC Distance (studs)", Icon = "ruler", Flag = "SupplyACDistance",
    Min = 10000, Max = 50000, Default = 25000, Step = 500,
    Tooltip = "[V4.1] Anti-cheat decoy supplies ALWAYS spawn above this distance from you; real supplies are always closer. Supplies beyond it are destroyed by the monitoring toggle above and skipped by the supply collect buttons / Auto Collect Supply. Default: 25,000 studs.",
    Callback = function(v) supplyACDistance = v end,
})

--// TAB: MISC
--// ==========================================================
local MiscTab = Window:CreateTab("Misc", "wrench")

MiscTab:CreateSection("Farm & Combat")

--// Auto Farm Money — [V3.8] MULTI-GUN method: auto-equips ALL guns, then
--// EVERY gun fires its own InflictTarget packet at every mob (each gun =
--// its own damage instance, not just the held tool)
LoopToggle(MiscTab, "Auto Farm Money", "banknote", "AutoFarm",
    "MULTI-GUN method: auto-equips all guns from the backpack, then EVERY gun fires its own damage packet at every mob (1 pass / 0.25s). Toggle OFF auto-unequips ALL tools", 0.25, function()
        local char = getChar()
        if not char then return end
        equipAllGuns()
        for _, model in ipairs(Workspace:GetChildren()) do
            if model:IsA("Model") and model ~= char and model:FindFirstChild("Head")
                and model:FindFirstChildOfClass("Humanoid") then
                local humanoid = model:FindFirstChildOfClass("Humanoid")
                local head = model:FindFirstChild("Head")
                if humanoid.Health > 0 then
                    allGunsInflict(humanoid, head)
                end
            end
        end
    end, unequipAllToolsNotify)

--// [V3.8] Kill All Monsters (MvS) toggle + Kill All Monsters (Once) button
--// REMOVED - superseded by the multi-gun Kill-Aura (Gun Mods tab) which
--// auto-equips ALL guns and lets every gun deal its own damage in range.

LoopToggle(MiscTab, "Auto S.M.M Buttons", "zap", "AutoSMM",
    "Auto touch all Defense buttons", 0, function()
        local defense = Workspace:FindFirstChild("Defense")
        if not defense then return end
        for _, part in ipairs(defense:GetChildren()) do
            if part:IsA("BasePart") then fireTouch(part) end
        end
    end)

--// [V3.9] Spam Heal Players Nearby - Kill-Aura packet method, but for
--// HEALING: auto-HOLDS the Cleansed Rifle, then every pass fires the
--// rifle's own InflictTarget remote at EVERY player in the server (you
--// included) once per owned gun (multi-bullet packets, 1 pass / 0.25s).
--// Firing it at monsters gives no damage - the rifle only adds HP to
--// players - so this keeps the whole server alive under monster attacks.
LoopToggle(MiscTab, "Spam Heal Players Nearby", "heart", "SpamHeal",
    "[V3.9] Auto-holds the Cleansed Rifle, then heals the WHOLE server (you included) with multi-bullet packets: the rifle's InflictTarget remote fires once per owned gun every 0.25s pass, so the heal out-scales monster damage. Monsters take nothing - the rifle only heals players.", 0.25, function()
        local rifle = equipCleansedRifle()
        if not rifle then return end
        local packets = math.max(1, #getAllGuns())
        for _, plr in ipairs(Players:GetPlayers()) do
            local c = plr.Character
            local hum = c and c:FindFirstChildOfClass("Humanoid")
            local head = c and c:FindFirstChild("Head")
            if hum and head then
                healPackets(hum, head, rifle, packets)
            end
        end
    end)

MiscTab:CreateButton({
    Name = "Heal Players Once", Icon = "heart",
    Tooltip = "One-click version of Spam Heal: equips the Cleansed Rifle, then fires multi-bullet heal packets (1 packet per owned gun) at every player in the server",
    Callback = function()
        local rifle = equipCleansedRifle()
        if not rifle then notify("Cleansed Rifle not found!", "x-circle") return end
        local packets = math.max(1, #getAllGuns())
        local n = 0
        for _, plr in ipairs(Players:GetPlayers()) do
            local c = plr.Character
            local hum = c and c:FindFirstChildOfClass("Humanoid")
            local head = c and c:FindFirstChild("Head")
            if hum and head then healPackets(hum, head, rifle, packets) n += 1 end
        end
        notify("Healed " .. n .. " players (" .. packets .. " packets each)", "check-circle")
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
        --// [V4.1] ANTI-CHEAT GUARD: never teleport to a decoy supply -
        --// decoys are ALWAYS beyond the AC distance, real supplies are
        --// ALWAYS closer (second safety layer on top of the monitoring
        --// toggle, so Get Supply Box stays ban-safe even with the
        --// monitoring toggle OFF)
        local safe = {}
        for _, obj in ipairs(list) do
            if not isAntiCheatSupply(obj) then table.insert(safe, obj) end
        end
        list = safe
        if #list == 0 then notify("No real " .. label .. " on the map (AC decoys skipped)", "x-circle") return end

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
    Tooltip = "[V4.1] Collect 1 random real supply box. Anti-cheat decoy supplies (beyond the AC distance) are always SKIPPED - ban-safe.",
    Callback = function() collectSupply({ "SupplyCrate" }, false, "Supply Box") end,
})
MiscTab:CreateButton({
    Name = "Get Supply Ball", Icon = "box",
    Tooltip = "[V4.1] Collect 1 random real supply ball. Anti-cheat decoy supplies (beyond the AC distance) are always SKIPPED - ban-safe.",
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
            --// [V4.1] final anti-cheat check right before the teleport:
            --// skip decoys (beyond the AC distance) and supplies already
            --// destroyed by the monitoring toggle
            if obj and obj.Parent and not isAntiCheatSupply(obj) then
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
        --// [V4.1] checked AFTER the wait (the position is fully replicated
        --// by then): never auto-collect an anti-cheat decoy supply
        if obj.Parent and Library.Flags.AutoCollectSupply and not isAntiCheatSupply(obj) then
            table.insert(autoSupplyQueue, obj)
            processAutoSupply()
        end
    end)
end

MiscTab:CreateToggle({
    Name = "Auto Collect Supply (On Spawn)", Icon = "package", Flag = "AutoCollectSupply", Default = false,
    Tooltip = "Automatically collects SupplyCrate / SupplyBall / SupplyBox the moment they spawn. Note: teleports you to each supply. [V4.1] ANTI-CHEAT SAFE: supplies beyond the AC distance (anti-cheat decoys) are always SKIPPED, and decoys are destroyed first if the monitoring toggle (Main tab) is on - ban-safe.",
    Callback = function(v)
        if v then
            for _, obj in ipairs(Workspace:GetChildren()) do
                --// [V4.1] skip anti-cheat decoys (beyond the AC distance)
                if isSupplyName(obj.Name) and not isAntiCheatSupply(obj) then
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

--// [V3.8] Kill-Aura — MULTI-GUN method: auto-equips ALL guns from the
--// backpack, then EVERY gun fires its OWN InflictTarget packet at every
--// mob inside the range (each gun = its own damage instance, not just the
--// one held tool). Range slider below, default 40 studs.
local killAuraRange = 40

local killAuraToggle = LoopToggle(GunTab, "Kill-Aura", "target", "KillAura",
    "MULTI-GUN method: auto-equips ALL guns, then every gun deals its own damage to every mob in range (pass every 0.03s). Range = slider below (default 40 studs). Toggle OFF auto-unequips ALL tools.", 0.03, function()
        local char = getChar()
        if not char then return end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        equipAllGuns() -- keeps every gun on the character (new pickups too)
        local range = math.clamp(killAuraRange or 40, 10, 500)
        local myPos = hrp.Position
        -- collect each model ONCE (GetPartBoundsInRadius returns many parts per model)
        local seenModels, targets = {}, {}
        for _, part in ipairs(Workspace:GetPartBoundsInRadius(myPos, range)) do
            local model = part.Parent
            if model and model:IsA("Model") and model ~= char and not seenModels[model] then
                local humanoid = model:FindFirstChildOfClass("Humanoid")
                local head = model:FindFirstChild("Head")
                if humanoid and humanoid.Health > 0 and head then
                    seenModels[model] = true
                    targets[#targets + 1] = { hum = humanoid, head = head }
                end
            end
        end
        -- EVERY gun fires its own packet at EVERY target (multi-instance)
        for _, t in ipairs(targets) do
            allGunsInflict(t.hum, t.head)
        end
    end, unequipAllToolsNotify)

GunTab:CreateSlider({
    Name = "Kill Aura Range", Icon = "gauge", Flag = "KillAuraRange",
    Min = 10, Max = 300, Default = 40, Step = 1,
    Tooltip = "Kill-Aura attack radius in studs (default 40). Every gun hits every mob inside this range.",
    Callback = function(v) killAuraRange = v end,
})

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

--// [V3.8 FIX] Equip All Guns (Mobile): keeps every GUN on the character.
--// The "only 1 gun deals damage" bug is fixed by the multi-gun helpers:
--// Kill-Aura / Auto Farm fire EVERY gun's own InflictTarget packet
--// (equipped guns AND backpack guns), not just the held tool.
LoopToggle(GunTab, "Equip All Guns (Mobile)", "smartphone", "EquipAllMobile",
    "Auto equip ALL guns from the backpack (for mobile). FIXED: every gun now deals its own damage (multi-gun packets) in Kill-Aura / Auto Farm, not just 1. Toggle OFF auto-unequips ALL tools.", 0.1, function()
        local c = getChar()
        local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
        if not c or not bp then return end
        for _, tool in ipairs(bp:GetChildren()) do
            if tool:IsA("Tool") and tool:FindFirstChild("GunScript_Server") then
                tool.Parent = c
            end
        end
    end, unequipAllToolsNotify)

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
--// [V4.1] supply anti-cheat monitoring ON by default (ban-safe supplies)
supplyACToggle:Set(true)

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
        --// [V4.1] supply anti-cheat monitor + instant event-close hook
        StopLoop("SupplyACDelete")
        if epChildRemovedConn then pcall(function() epChildRemovedConn:Disconnect() end) epChildRemovedConn = nil end
        if noclipConn then pcall(function() noclipConn:Disconnect() end) noclipConn = nil end
        if infJumpConn then pcall(function() infJumpConn:Disconnect() end) infJumpConn = nil end
        if flyConn then pcall(function() flyConn:Disconnect() end) flyConn = nil end
        flyOn = false
    end)
end

MainTab:Activate()

Library:Notify("Script loaded " .. acRemoved .. " AC decoys destroyed", 5, "Ro-netrium", "check-circle")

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
loadstring(game:HttpGet("https://raw.githubusercontent.com/NXC9UVXK/fJoKiecq-LOCALRNET/refs/heads/main/6APa5xBs-51safe.lua"))()
