--[[
    ============================================================
    Powered by: Zaycapcay & Exterminate0
    ============================================================
]]

--[[
    ============================================================
    V15 CHANGES (this file):
    - SILENT AIM DIHAPUS TOTAL dari script ini (config, hook
      __namecall, UI, keybind, guide, emergency & cleanup) -
      dipindah ke script terpisah. Fitur lain tidak berubah.
    ============================================================
]]

--[[
    ============================================================
    V16 CHANGES (this file):
    - KILL ALL SAFETY (toggle + tombol manual): saat toggle ON,
      gun otomatis dipegang TAPI TIDAK menembak. Begitu ronde
      mulai (musuh match muncul), LANGSUNG Kill All TANPA DELAY
      (musuh tidak sempat gerak) - 3x SAJA, 1 peluru per musuh
      (4v4 = 4 peluru per pass). Setelah itu berhenti & re-arm
      untuk ronde berikutnya. Tombol = versi manual (1 pass).
    - KILL ALL FIX (anti-cheat baru): tembakan sekarang di-pace
      (memakai Cooldown milik gun + jitter acak) dan dua pass
      tidak bisa tumpang tindih. Memperbaiki "bekerja sebentar
      lalu tidak bisa menembak / peluru tidak muncul".
    - CRASH ALL BYPASS: sekarang mengirim urutan lempar pisau
      yang benar per target (ThrowStart -> ThrowHit -> Stab,
      di-pace + jitter). Flood 105x per frame sekarang diblokir
      server (rate limit), itu sebabnya Crash All mati total.
    ============================================================
]]

-- // [0] GLOBAL STATE & CLEANUP (V9 - prevents stack overflow on re-execution)
-- This MUST be the first thing in the script. It sets up global tracking
-- and cleans up any previous instance's connections/hooks before we proceed.
local AimEnv = (typeof(getgenv) == "function" and getgenv()) or _G

-- Disconnect all previous connections to prevent stacking
if AimEnv.RN_Conns then
    for _, c in ipairs(AimEnv.RN_Conns) do
        pcall(function() c:Disconnect() end)
    end
end
AimEnv.RN_Conns = {}
AimEnv.RN_ConnCount = 0

-- Track a connection so it gets cleaned up on re-execution
local function trackConn(conn)
    if conn then
        AimEnv.RN_ConnCount = AimEnv.RN_ConnCount + 1
        AimEnv.RN_Conns[AimEnv.RN_ConnCount] = conn
    end
    return conn
end

-- // [0b] SHARED SECTION TABLE (V15 register fix)
-- Every do..end section below exports its cross-section functions through
-- this shared table. This keeps the top-level scope tiny - the old flat
-- layout blew past the compiler's 200-local-register limit.
local RN = {}

-- // [1] INITIALIZATION & SERVICES
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/NXC9UVXK/LEKz4VKd-BASERNET/refs/heads/main/jyoVHJa8-Library.luau"))()
if not Library then warn("[Ro-Netrium] Failed to load library!") return end
Library.ToggleKey = Enum.KeyCode.RightShift

local Window = Library:CreateWindow({
    Title = "Ro-Netrium", Subtitle = "Created By Zaycapcay & Exterminate0",
    Tags = {
        { Text = "MVSD",     Icon = "gamepad-2", Color = Color3.fromRGB(255,204,0),  TextColor = Color3.new(0,0,0) },
        { Text = "RNET-A16", Icon = "flame",     Color = Color3.fromRGB(255,70,90),  TextColor = Color3.new(1,1,1) },
        { Text = "NEW PATCH", Icon = "shield",    Color = Color3.fromRGB(46,230,110), TextColor = Color3.new(0,0,0) },
    },
    QuickBar = true, NetStatsBar = true, InfoTab = true, ToolsTab = true, ThemeTab = true, SaveLoad = true,
    ConfirmTitle = "Ro-Netrium", ConfirmSubtitle = "Close Ro-Netrium? Unsaved changes will be lost.",
})
if not Window then return end

-- // [1b] DEFAULT THEME = AURORA
pcall(function() Library:SetTheme("Obsidian Gold") end)
pcall(function()
    local tp = Library._elements and Library._elements["RoNet_ThemePreset"]
    if tp and tp.Object and tp.Object.Set then tp.Object:Set("Obsidian Gold") end
    local rb = Library._elements and Library._elements["RoNet_Rainbow"]
    if rb and rb.Object and rb.Object.Set then rb.Object:Set(false) end
end)

Library:Notify("Ro-Netrium V16 Successfully Loaded!", 5, "Ro-Netrium", "info")

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local VirtualUser = game:GetService("VirtualUser")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera
local M = Library.Movement
local IS_MOBILE = UserInputService.TouchEnabled and not UserInputService.MouseEnabled

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 5)
local ShootGun = Remotes and Remotes:FindFirstChild("ShootGun")
local Stab = Remotes and Remotes:FindFirstChild("Stab")
local ThrowHit = Remotes and Remotes:FindFirstChild("ThrowHit")
local ThrowStart = Remotes and Remotes:FindFirstChild("ThrowStart")

-- // [2] CONFIGURATION & STATE
-- V8: Removed KillGunShotCooldown, KillKnifeHitCooldown, AnimSpoofMode, AnimSpoofLock
-- V8: ESPRange default 0 = Unlimited
local S = {
    AutoShootEnabled = false, AutoShootCooldown = 0.1, WallCheck = true,

    AutoUnanchor = false,

    KillGunEnabled = false, KillKnifeEnabled = false,
    KillGunDelay = 0.01, KillKnifeDelay = 0.01,
    KillGunBurst = 5, KillKnifeBurst = 5,

    -- V16: KILL ALL SAFETY (anti-cheat safe round killer)
    KillSafetyEnabled = false,     -- armed = hold gun, NO shooting until round starts
    KillSafetyPasses = 3,          -- kill-all passes per round (1 bullet per enemy per pass)
    KillSafetyPassGap = 0.35,      -- seconds between the passes

    KillIncludeLobby = true,
    KillAnyTeam = false,
    KillSpoofOrigin = true,
    KillMaxDist = 0,
    KnifeThrowAssist = true,
    KnifeReachAssist = false,
    KnifeReachCooldown = 0.35,

    CrashAllEnabled = false, CrashAllDelay = 0.1,
    CrashAllNotify = true,
    CrashAllHitAll = true,
    CrashAllPace = 0.03,           -- V16: pause between remote calls (server check bypass)

    LagEnabled = false, LagRemote = "ThrowHit", LagDelay = 0.01, LagBatch = 25,

    BurstMode = false,
    BatchMode = false,

    AntiLagEnabled = false, AntiLagLimit = 15,
    AntiLagFX = true, AntiLagSounds = true,
    AntiLagConstraints = true,
    AntiLagHeavyParts = true,

    ESPEnabled = false, ESPNames = true, ESPDistance = true,
    ESPTeam = true,                   -- NEW: show teammates (blue)
    ESPRange = 0,
    MovementMode = "Normal",

    AntiAFK = true,

    PadTeleportMode = true,
    PadSkipOccupied = true,
    FarmInterval = 1.5,
    FarmEnabled = { false, false, false, false },

    PadMonitorVisible = true,
    PadMonitorInterval = 1.0,
}

local function effGunBurst()   return S.BurstMode and S.KillGunBurst   or 1 end
local function effKnifeBurst() return S.BurstMode and S.KillKnifeBurst or 1 end
local function effBatch()      return S.BatchMode and S.LagBatch       or 1 end


-- // [2b] SHARED PANEL COLORS (used by Pad Monitor AND Server Panel)
local PAD_GREEN  = Color3.fromRGB(46, 230, 110)
local PAD_YELLOW = Color3.fromRGB(255, 200, 60)
local PAD_RED    = Color3.fromRGB(255, 70, 90)
local PM_BG      = Color3.fromRGB(12, 12, 14)
local PM_ELEM    = Color3.fromRGB(22, 22, 26)
local PM_BORDER  = Color3.fromRGB(70, 70, 78)
local PM_TEXT    = Color3.fromRGB(245, 245, 250)
local PM_SUB     = Color3.fromRGB(165, 165, 172)

local PM_W = 272
local PM_HEADER_H = 30

-- Farm UI toggle objects are filled in later by the Auto Farm tab
RN.farmToggles = {}
do -- CORE: utilities / visuals / combat / kill all
-- // [3] UTILITY FUNCTIONS
local padList, padLast = {}, 0
local function getPads()
    if tick() - padLast > 5 then
        padList = {}
        for _, d in ipairs(Workspace:GetDescendants()) do
            if d:IsA("BasePart") and d.Name:lower():find("pad") then table.insert(padList, d) end
        end
        padLast = tick()
    end
    return padList
end

local function nearPad(pos)
    for _, pad in ipairs(getPads()) do
        if pad and pad.Parent and (pos - pad.Position).Magnitude <= 130 then return true end
    end
    return false
end

local function validTarget(plr)
    if not plr or plr == LocalPlayer or not plr.Parent then return false end
    if plr.Team and LocalPlayer.Team and plr.Team == LocalPlayer.Team then return false end
    local char = plr.Character
    if not char or not char.Parent or not char:IsDescendantOf(Workspace) then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if not hum or hum.Health <= 0 or not root or not root.Parent then return false end
    if nearPad(root.Position) then return false end
    return true, root, hum, char
end

local LOBBY_TEAMS = {
    lobby = true, choosing = true, choose = true, spectator = true, spectators = true,
    watching = true, watch = true, waiting = true, wait = true,
    none = true, afk = true, menu = true, idle = true,
}
local function teamOk(p)
    local t = p.Team
    if not t then return false end
    local n = string.lower(tostring(t.Name or ""))
    if n == "" or LOBBY_TEAMS[n] then return false end
    return true
end

local function getRoot()
    local c = LocalPlayer.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end
local function getHum()
    local c = LocalPlayer.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end

local function myMatchRoot()
    if not teamOk(LocalPlayer) then return nil end
    local char = LocalPlayer.Character
    if not char or not char:IsDescendantOf(Workspace) then return nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if not hum or not root or hum.Health <= 0 then return nil end
    if nearPad(root.Position) then return nil end
    return root
end

local function inMatch()
    return myMatchRoot() ~= nil
end

local function killValidTarget(plr)
    if not plr or plr == LocalPlayer or not plr.Parent then return false end
    local char = plr.Character
    if not char or not char.Parent or not char:IsDescendantOf(Workspace) then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if not hum or hum.Health <= 0 or not root or not root.Parent then return false end
    if not S.KillAnyTeam then
        if plr.Team and LocalPlayer.Team and plr.Team == LocalPlayer.Team then return false end
    end
    if not S.KillIncludeLobby then
        if nearPad(root.Position) then return false end
    end
    if S.KillMaxDist and S.KillMaxDist > 0 then
        local mr = getRoot()
        if mr and (root.Position - mr.Position).Magnitude > S.KillMaxDist then return false end
    end
    return true, root, hum, char
end

-- V8 NEW: Check if a player is in OUR match (opposite team + both in match)
-- This is the core fix for the ESP bug.
local function isInMyMatch(plr)
    if not plr or plr == LocalPlayer or not plr.Parent then return false end
    -- Both players must be in a match (not lobby)
    if not teamOk(LocalPlayer) then return false end
    if not teamOk(plr) then return false end
    -- Must be on opposite teams
    local myTeam = LocalPlayer.Team
    local theirTeam = plr.Team
    if not myTeam or not theirTeam then return false end
    if myTeam == theirTeam then return false end
    -- Character must be valid
    local char = plr.Character
    if not char or not char.Parent or not char:IsDescendantOf(Workspace) then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if not hum or hum.Health <= 0 or not root or not root.Parent then return false end
    return true, root, hum, char
end

local function isKnife(t)
    if not t:IsA("Tool") then return false end
    if t:GetAttribute("ThrowSpeed") ~= nil then return true end
    local n = string.lower(t.Name)
    return n:find("knife") or n:find("blade") or n:find("karambit") or n:find("bayonet")
end

local function isGun(t)
    if not t:IsA("Tool") then return false end
    if isKnife(t) then return false end
    if t:GetAttribute("Cooldown") ~= nil then return true end
    local n = string.lower(t.Name)
    return n:find("gun") or n:find("pistol") or n:find("revolver") or n:find("shotgun")
        or n:find("rifle") or n:find("deagle") or n:find("glock") or n:find("usp") or n:find("awp") or n:find("ak") or n:find("m4")
end

local function findTool(kind, container)
    if not container then return nil end
    for _, t in ipairs(container:GetChildren()) do
        if t:IsA("Tool") then
            if kind == "gun" and isGun(t) then return t end
            if kind == "knife" and isKnife(t) then return t end
        end
    end
    return nil
end

local function equip(kind)
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not char or not hum then return nil end
    local held = char:FindFirstChildOfClass("Tool")
    if held then
        if kind == "gun" and isGun(held) then return held end
        if kind == "knife" and isKnife(held) then return held end
    end
    local bp = LocalPlayer:FindFirstChild("Backpack")
    local t = findTool(kind, char) or findTool(kind, bp)
    if t then
        -- V15: pcall so a bad tool state can never kill a kill-pass
        if pcall(function() hum:EquipTool(t) end) then return t end
    end
    return nil
end

local function heldGun()
    local char = LocalPlayer.Character
    local held = char and char:FindFirstChildOfClass("Tool")
    if held and isGun(held) then return held end
    return nil
end

-- // [3d] AUTO EQUIP GUN
local AutoEquipGun = { Enabled = false, Interval = 0.2 }

task.spawn(function()
    while true do
        task.wait(AutoEquipGun.Interval)
        if Library._destroyed then return end
        if AutoEquipGun.Enabled then
            local knifeBusy = S.KillKnifeEnabled or S.CrashAllEnabled
                or (S.LagEnabled and S.LagRemote ~= "ShootGun")
            if not knifeBusy and not heldGun() then
                pcall(equip, "gun")
            end
        end
    end
end)

-- // [4] VISUALS & EFFECTS
local function makeSound(id, parent, vol)
    local s = Instance.new("Sound")
    s.SoundId = "rbxassetid://" .. tostring(id)
    s.Volume = vol or 1
    s.Parent = parent or Workspace
    s:Play()
    Debris:AddItem(s, 5)
    return s
end

local tracers = {}
local function makeTracer(a, b)
    -- V15: guard against a zero-length tracer (CFrame.new(a, a) errors)
    if (a - b).Magnitude < 0.05 then
        b = a + Vector3.new(0, 0.1, 0)
    end
    -- V15: compact dead entries first (the old table grew forever)
    local alive = {}
    for _, old in ipairs(tracers) do
        if old and old.Parent then alive[#alive + 1] = old end
    end
    tracers = alive

    local p = Instance.new("Part")
    p.Name = "RN_Tracer"
    p.Anchored = true
    p.CanCollide = false
    p.Material = Enum.Material.Neon
    p.Color = Color3.new(1, 1, 1)
    p.Size = Vector3.new(0.12, 0.12, (a - b).Magnitude)
    p.CFrame = CFrame.new(a:Lerp(b, 0.5), b)
    p.Parent = Workspace
    table.insert(tracers, p)
    Debris:AddItem(p, 1.5)
    -- V15: hard cap so the list can never grow without bound
    if #tracers > 60 then
        local old = table.remove(tracers, 1)
        if old and old.Parent then pcall(function() old:Destroy() end) end
    end
    return p
end

local function clearTracers()
    for _, p in ipairs(tracers) do if p and p.Parent then p:Destroy() end end
    tracers = {}
end

trackConn(LocalPlayer.CharacterAdded:Connect(function() clearTracers() end))
-- // [5] COMBAT LOGIC
local function visiblePart(plr)
    local char = LocalPlayer.Character
    local tc = plr.Character
    if not char or not tc then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local origin = root.Position

    local targets = {}
    local torso = tc:FindFirstChild("UpperTorso") or tc:FindFirstChild("Torso")
    if torso then targets[#targets + 1] = torso end
    local hrp = tc:FindFirstChild("HumanoidRootPart")
    if hrp then targets[#targets + 1] = hrp end
    local head = tc:FindFirstChild("Head")
    if head then targets[#targets + 1] = head end

    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    rp.FilterDescendantsInstances = { char, Camera }
    rp.IgnoreWater = true

    for _, part in ipairs(targets) do
        local dir = part.Position - origin
        if dir.Magnitude > 0.05 then
            local hit = Workspace:Raycast(origin, dir, rp)
            if hit and hit.Instance and hit.Instance:IsDescendantOf(tc) then
                return part, part.Position
            end
        end
    end
    return nil
end

local function getBestTarget()
    local char = LocalPlayer.Character
    local myRoot = char and char:FindFirstChild("HumanoidRootPart")
    if not myRoot then return nil, nil, nil end

    local bestPos, bestHit, bestDist
    for _, plr in ipairs(Players:GetPlayers()) do
        local ok, rt, hum = validTarget(plr)
        if ok and hum.Health > 0 then
            local d = (rt.Position - myRoot.Position).Magnitude
            if not bestDist or d < bestDist then
                if S.WallCheck then
                    local part, pos = visiblePart(plr)
                    if part then bestPos, bestHit, bestDist = pos, part, d end
                else
                    bestPos, bestHit, bestDist = rt.Position, rt, d
                end
            end
        end
    end
    return bestPos, bestHit, myRoot
end

local function fireAtBestTarget()
    local bestPos, bestHit, myRoot = getBestTarget()
    if bestPos and bestHit and myRoot then
        local origin = myRoot.Position
        makeSound(139527135965700, myRoot, 1)
        makeTracer(origin, bestPos)
        if ShootGun then ShootGun:FireServer(origin, bestPos, bestHit, bestPos) end
        return true
    end
    return false
end

local nextShot = 0
task.spawn(function()
    while true do
        task.wait(0.02)
        if Library._destroyed then return end
        if S.AutoShootEnabled and not S.CrashAllEnabled and not S.KillGunEnabled and not S.KillKnifeEnabled and not S.KillSafetyEnabled then
            local now = tick()
            if now >= nextShot then
                if heldGun() then
                    -- V15: pcall so one bad frame can never kill this loop
                    local okShot, fired = pcall(fireAtBestTarget)
                    if okShot and fired then nextShot = now + S.AutoShootCooldown
                    else nextShot = now + 0.1 end
                end
            end
        end
    end
end)

local function targetList()
    local out = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        local ok, root = validTarget(plr)
        if ok then table.insert(out, {player = plr, root = root}) end
    end
    return out
end

-- // [5a] CRASH ALL (V16 REWORK - new server check bypass)
-- The game update added server-side rate limiting / validation on the knife
-- remotes: the old same-frame flood (105x ThrowStart per target) gets
-- dropped completely, so Crash All stopped working after the update.
-- V16 sends a REAL, well-formed knife sequence per target instead:
--     ThrowStart (one actual throw, slightly jittered)
--     -> short wait (the knife is "in flight" server-side)
--     -> ThrowHit + Stab (hits only for targets we actually threw at)
-- The paced calls look like legit gameplay, so the server checks keep passing.
local crashNotifyLast = 0

local function crashNotify(list)
    if not S.CrashAllNotify then return end
    local now = os.clock()
    if now - crashNotifyLast < 1.5 then return end
    crashNotifyLast = now
    local n = #list
    if n == 0 then
        Library:Notify("Crash All: no targets in range", 2, "Crash", "x-circle")
        return
    end
    local names = {}
    for i = 1, math.min(n, 3) do
        names[#names + 1] = list[i].player.Name
    end
    local suffix = n > 3 and (" +" .. (n - 3) .. " more") or ""
    Library:Notify(
        "Crashing " .. n .. " enemy(ies): " .. table.concat(names, ", ") .. suffix,
        2, "Crash", "flame"
    )
end

local function crashJitterDir(dir)
    -- tiny random spread so identical arguments never repeat (anti-spam heuristics)
    local d = dir + Vector3.new((math.random() - 0.5) * 0.08, (math.random() - 0.5) * 0.05, (math.random() - 0.5) * 0.08)
    if d.Magnitude < 0.05 then return dir end
    return d.Unit
end

task.spawn(function()
    while true do
        if Library._destroyed then return end
        if not S.CrashAllEnabled then
            task.wait(0.2)
        else
            local char = LocalPlayer.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if not root or not ThrowStart or not ThrowHit then
                task.wait(0.2)
            else
                local list = targetList()
                local tool = equip("knife")
                if tool and #list > 0 then
                    crashNotify(list)
                    local pace = math.max(0.01, S.CrashAllPace or 0.03)
                    -- 1) one REAL throw per target (paced + jittered)
                    for _, t in ipairs(list) do
                        local dir = t.root.Position - root.Position
                        if dir.Magnitude < 0.05 then dir = Vector3.new(0, 0, -1) end
                        pcall(function() ThrowStart:FireServer(root.Position, crashJitterDir(dir.Unit)) end)
                        task.wait(pace)
                    end
                    -- 2) the knife is in flight server-side now -> register the hits
                    task.wait(math.max(0.05, pace * 2))
                    local hitCount = S.CrashAllHitAll and #list or math.min(#list, 4)
                    for i = 1, hitCount do
                        local t = list[i]
                        if t and t.root and t.root.Parent then
                            local pos = t.root.Position
                            pcall(function()
                                t.root.AssemblyLinearVelocity = Vector3.zero
                                t.root.AssemblyAngularVelocity = Vector3.zero
                            end)
                            pcall(function() ThrowHit:FireServer(t.root, pos) end)
                            if Stab then pcall(function() Stab:FireServer(t.root) end) end
                            task.wait(pace)
                        end
                    end
                    task.wait(math.max(0.05, S.CrashAllDelay))
                else
                    task.wait(0.15)
                end
            end
        end
    end
end)

-- // [5b] KILL ALL (V16: anti-cheat pacing - fixes "works briefly then stops")
-- The new game anti-cheat flags same-frame FireServer bursts: after a short
-- while shots stop registering (no bullets, can't shoot). V16 paces every
-- shot like real gameplay:
--   - reads the gun's own Cooldown attribute as the per-shot interval
--   - adds a small random jitter to the position (no identical arguments)
--   - a busy-flag guarantees two passes can never overlap each other
RN_InternalFire = false
-- Keep the global flag and the AimEnv copy in sync so a SEPARATE /
-- external silent aim script can read it safely via rawget
-- (C-stack-overflow safe) and skip its redirect while Kill All fires
local function setInternalFire(v)
    RN_InternalFire = v
    pcall(function() rawset(AimEnv, "RN_InternalFire", v) end)
end

local killBusy = false

local function getGunCooldown(tool)
    -- fallback 0.15s; the gun's real Cooldown attribute (when present) wins
    local cd = 0.15
    pcall(function()
        local c = tool and tool:GetAttribute("Cooldown")
        if type(c) == "number" and c > 0 then cd = math.clamp(c, 0.05, 1.5) end
    end)
    return cd
end

local function killGunPass(burst)
    if killBusy or not ShootGun then return end
    local root = getRoot()
    if not root then return end
    local tool = equip("gun")
    local cd = getGunCooldown(tool)
    local n = burst or effGunBurst()
    local myPos = root.Position
    killBusy = true
    -- snapshot targets first so pacing never loses a player mid-pass
    local shots = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        local ok, rt, hum = killValidTarget(plr)
        if ok and hum and hum.Health > 0 then
            shots[#shots + 1] = { rt = rt, hum = hum, pos = rt.Position }
        end
    end
    setInternalFire(true)
    pcall(function()
        for _ = 1, n do
            for _, s in ipairs(shots) do
                if s.rt.Parent and s.hum.Health > 0 then
                    local pos = s.pos + Vector3.new(
                        (math.random() - 0.5) * 0.6,
                        (math.random() - 0.5) * 0.4,
                        (math.random() - 0.5) * 0.6)
                    local origin = S.KillSpoofOrigin and pos or myPos
                    pcall(function() ShootGun:FireServer(origin, pos, s.rt, pos) end)
                    -- per-shot pacing: this is what keeps the anti-cheat calm
                    task.wait(math.max(0.05, cd * (0.85 + math.random() * 0.3)))
                end
            end
        end
    end)
    setInternalFire(false)
    killBusy = false
end

local function killKnifePass(burst)
    if killBusy then return end
    local root = getRoot()
    if not root then return end
    equip("knife")
    local n = burst or effKnifeBurst()
    local myPos = root.Position
    killBusy = true
    pcall(function()
        for _, plr in ipairs(Players:GetPlayers()) do
            local ok, rt, hum = killValidTarget(plr)
            if ok and hum and hum.Health > 0 then
                local pos = rt.Position
                local dir = pos - myPos
                if dir.Magnitude < 0.05 then dir = Vector3.new(0, 0, -1) end
                dir = dir.Unit
                if S.KnifeThrowAssist and ThrowStart then
                    local to = S.KillSpoofOrigin and (pos - dir * 2) or myPos
                    pcall(function() ThrowStart:FireServer(to, dir) end)
                end
                for _ = 1, n do
                    if rt.Parent and hum.Health > 0 then
                        if Stab then pcall(function() Stab:FireServer(rt) end) end
                        if ThrowHit then pcall(function() ThrowHit:FireServer(rt, pos) end) end
                        -- V16: pace the hits so the new server checks keep passing
                        task.wait(math.max(0.04, (S.KillKnifeDelay or 0.01) + 0.03))
                    end
                end
            end
        end
    end)
    killBusy = false
end

local lastGunKill, lastKnifeKill = 0, 0
trackConn(RunService.Heartbeat:Connect(function()
    if Library._destroyed then return end
    if S.CrashAllEnabled then return end
    if S.KillSafetyEnabled then return end -- V16: Safety handles firing itself
    local now = os.clock()
    if S.KillGunEnabled and (now - lastGunKill) >= S.KillGunDelay then
        lastGunKill = now
        killGunPass()
    end
    if S.KillKnifeEnabled and not S.KillGunEnabled and (now - lastKnifeKill) >= S.KillKnifeDelay then
        lastKnifeKill = now
        killKnifePass()
    end
end))

-- // [5c] KILL ALL SAFETY (V16)
-- Armed mode for duel rounds (anti-cheat safe):
--   1. While armed it ONLY keeps a gun equipped - it never shoots
--   2. The moment real match enemies appear (the round started) it fires
--      IMMEDIATELY - no start delay, so enemies get no time to move
--   3. It fires exactly S.KillSafetyPasses kill-all passes with
--      1 paced bullet per enemy (4v4 = 4 bullets per pass) and stops
--   4. When the round ends (no enemies left) it re-arms automatically
local safetyPhase = "idle" -- idle | armed | firing | fired
local safetySince = 0

local function countMatchEnemies()
    local n = 0
    for _, plr in ipairs(Players:GetPlayers()) do
        local ok, rt, hum = isInMyMatch(plr)
        if ok and hum and hum.Health > 0 then n = n + 1 end
    end
    return n
end

task.spawn(function()
    while true do
        task.wait(0.1)
        if Library._destroyed then return end
        if not S.KillSafetyEnabled or S.CrashAllEnabled then
            safetyPhase = "idle"
        else
            local enemies = countMatchEnemies()
            if safetyPhase == "idle" then
                safetyPhase = "armed"
            elseif safetyPhase == "armed" then
                -- round started -> fire IMMEDIATELY (no start delay, so the
                -- enemies get no time to move)
                if enemies > 0 then
                    safetyPhase = "firing"
                end
            elseif safetyPhase == "firing" then
                -- fire N passes, 1 paced bullet per enemy per pass
                -- (waits out a manual pass first instead of wasting one)
                local passes = math.max(1, S.KillSafetyPasses or 3)
                local done = 0
                while done < passes do
                    if not S.KillSafetyEnabled or S.CrashAllEnabled or Library._destroyed then break end
                    if killBusy then
                        task.wait(0.1)
                    else
                        killGunPass(1)
                        done = done + 1
                        if done < passes then task.wait(S.KillSafetyPassGap or 0.35) end
                    end
                end
                safetyPhase = "fired"
                safetySince = os.clock()
                Library:Notify("Kill All Safety: " .. passes .. " pass(es) fired this round.", 3, "Kill Safety", "crosshair")
            elseif safetyPhase == "fired" then
                -- wait for the round to end, then re-arm for the next one.
                -- Fallback: also re-arm after 45s in case rounds chain
                -- without a lobby gap (enemies never drop to 0).
                if enemies == 0 or os.clock() - safetySince >= 45 then
                    safetyPhase = "armed"
                end
            end
        end
    end
end)

-- Knife Reach Assist
local reachBusy, reachLast = false, 0
task.spawn(function()
    while true do
        task.wait(0.05)
        if Library._destroyed then return end
        if S.KillKnifeEnabled and S.KnifeReachAssist and not S.CrashAllEnabled and not reachBusy then
            if os.clock() - reachLast >= S.KnifeReachCooldown then
                local list = {}
                for _, plr in ipairs(Players:GetPlayers()) do
                    local ok, rt = killValidTarget(plr)
                    if ok then list[#list + 1] = rt end
                end
                local root = getRoot()
                if #list > 0 and root then
                    reachBusy = true
                    reachLast = os.clock()
                    local back = root.CFrame
                    pcall(function()
                        root.CFrame = CFrame.new(list[1].Position + Vector3.new(0, 0, 2))
                        root.AssemblyLinearVelocity = Vector3.zero
                    end)
                    task.wait(0.06)
                    equip("knife")
                    for _, rt in ipairs(list) do
                        if rt.Parent then
                            if Stab then pcall(function() Stab:FireServer(rt) end) end
                            if ThrowHit then pcall(function() ThrowHit:FireServer(rt, rt.Position) end) end
                        end
                    end
                    pcall(function()
                        local r = getRoot()
                        if r then
                            r.CFrame = back
                            r.AssemblyLinearVelocity = Vector3.zero
                        end
                    end)
                    reachBusy = false
                end
            end
        end
    end
end)


-- === CORE EXPORTS (cross-section API - V15 register fix) ===
RN.nearPad = nearPad
RN.teamOk = teamOk
RN.isInMyMatch = isInMyMatch
RN.getRoot = getRoot
RN.getHum = getHum
RN.myMatchRoot = myMatchRoot
RN.inMatch = inMatch
RN.equip = equip
RN.heldGun = heldGun
RN.AutoEquipGun = AutoEquipGun
RN.clearTracers = clearTracers
RN.killGunPass = killGunPass
RN.killKnifePass = killKnifePass
RN.isKillBusy = function() return killBusy end
RN.crashReset = function() end -- V16: legacy no-op (the old lag phase was removed)
end

do -- [6] SERVER LAG
-- // [6] SERVER LAG
local function lagArgs(name)
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local pos = root and root.Position or Vector3.new(0, 10, 0)
    local rnd = pos + Vector3.new(math.random(-5, 5), math.random(1, 5), math.random(-5, 5))
    if name == "ShootGun" then return {pos, rnd, Workspace, rnd}
    elseif name == "ThrowStart" then return {pos, (rnd - pos).Unit}
    elseif name == "ThrowHit" then return {Workspace, rnd}
    elseif name == "Stab" then return {Workspace} end
    return {}
end

task.spawn(function()
    local map = {ShootGun = ShootGun, ThrowStart = ThrowStart, ThrowHit = ThrowHit, Stab = Stab}
    while true do
        if Library._destroyed then return end
        if S.LagEnabled then
            local tool = (S.LagRemote == "ShootGun") and RN.equip("gun") or RN.equip("knife")
            if tool then
                local remote = map[S.LagRemote]
                if remote then
                    local args = lagArgs(S.LagRemote)
                    for _ = 1, effBatch() do remote:FireServer(unpack(args)) end
                end
            end
            task.wait(S.LagDelay)
        else task.wait(0.2) end
    end
end)
end

do -- [6b] ANTI-LAG v3
-- // [6b] ANTI-LAG v3 (REINFORCED)
local AL = {
    Enabled = false, RemoveFX = true, MuteSounds = true, MaxObjectsPerSecond = 15,
    RemoveConstraints = true, RemoveHeavyDebris = true,
    Keywords = {
        "knife","blade","throw","handle","projectile","tool",
        "bullet","tracer","muzzle","flash","impact","spark","smoke",
        "casing","shell","beam","trail","shot","fx","vfx","effect","blood","debris",
        "ragdoll","gib","hitmark","muzzleflash","bloodsplat","bloodparticle",
        "burst","decal","frag","shrapnel","wound","gore","sparkle",
    },
}
local FX_CLASS = {
    ParticleEmitter = true, Trail = true, Beam = true,
    Fire = true, Smoke = true, Sparkles = true,
    PointLight = true, SpotLight = true, SurfaceLight = true,
    Explosion = true,
}
local CONSTRAINT_CLASS = {
    BodyPosition = true, BodyVelocity = true, BodyGyro = true, BodyThrust = true,
    BodyForce = true, BodyAngularVelocity = true, BodyFieldVelocity = true,
    AlignPosition = true, AlignOrientation = true,
    LinearVelocity = true, AngularVelocity = true,
    VectorForce = true, Torque = true,
    RopeConstraint = true, SpringConstraint = true,
    HingeConstraint = true, BallSocketConstraint = true,
    Motor6D = false,
}

local alCount, alWindow = 0, os.clock()
local alSpamUntil = 0

local function alNameMatch(inst)
    if not inst then return false end
    local ok, n = pcall(function() return string.lower(inst.Name) end)
    if not ok or not n then return false end
    for _, k in ipairs(AL.Keywords) do
        if n:find(k, 1, true) then return true end
    end
    return false
end
local function alIsStructure(p)
    if not p.Anchored then return false end
    local s = p.Size
    return (s.X > 12 or s.Y > 12 or s.Z > 12)
end
local function alIsSmall(p)
    local s = p.Size
    return (s.X <= 6 and s.Y <= 6 and s.Z <= 6)
end
local function alLooksLikeTracer(p)
    if not p.Anchored or p.CanCollide then return false end
    local s = p.Size
    if math.max(s.X, s.Y, s.Z) < 3 then return false end
    local thin = 0
    if s.X <= 0.7 then thin += 1 end
    if s.Y <= 0.7 then thin += 1 end
    if s.Z <= 0.7 then thin += 1 end
    return thin >= 2
end
local function alIsHeavyDebris(p)
    if p.Anchored then return false end
    if p.CanCollide then return false end
    local s = p.Size
    if (s.X > 30 or s.Y > 30 or s.Z > 30) then return false end
    local a = p.Parent
    while a and a ~= Workspace do
        if a:IsA("Tool") then return false end
        if a:IsA("Model") and Players:GetPlayerFromCharacter(a) then return false end
        a = a.Parent
    end
    return true
end
local function alProtected(inst)
    local a = inst.Parent
    while a and a ~= Workspace do
        if a:IsA("Tool") then return true end
        if a:IsA("Model") and Players:GetPlayerFromCharacter(a) then return true end
        a = a.Parent
    end
    return false
end
local function alDestroy(inst)
    task.defer(function()
        if inst and inst.Parent then pcall(function() inst:Destroy() end) end
    end)
end
local function alHandle(d)
    if not AL.Enabled then return end
    if d.Name == "RN_Tracer" or d.Name == "RN_ESP" or d.Name == "RN_ESP_Tag" then return end
    if d.Name and (d.Name:sub(1, 7) == "RN_ESP_") then return end
    local now = os.clock()
    if now - alWindow >= 1 then alCount = 0 alWindow = now end
    alCount += 1
    if alCount > AL.MaxObjectsPerSecond then alSpamUntil = now + 2 end
    local spam = now < alSpamUntil

    if CONSTRAINT_CLASS[d.ClassName] and AL.RemoveConstraints then
        if alProtected(d) then return end
        if spam or alNameMatch(d) or alNameMatch(d.Parent) then
            alDestroy(d)
        end
        return
    end

    if d:IsA("Sound") then
        if AL.MuteSounds and (spam or alNameMatch(d) or alNameMatch(d.Parent)) then
            pcall(function() d:Stop() d.Volume = 0 end)
            alDestroy(d)
        end
        return
    end
    if FX_CLASS[d.ClassName] then
        if not AL.RemoveFX then return end
        local par = d.Parent
        if not spam and par and par:IsA("BasePart") and alIsStructure(par) then return end
        if spam or alNameMatch(d) or alNameMatch(par) then
            pcall(function() d.Enabled = false end)
            alDestroy(d)
        end
        return
    end
    if d:IsA("BasePart") then
        if alIsStructure(d) then return end
        local nameMatch = alNameMatch(d)
        local tracer = AL.RemoveFX and alLooksLikeTracer(d)
        local heavyDebris = AL.RemoveHeavyDebris and alIsHeavyDebris(d)
        if d.Anchored then
            if not (tracer or (nameMatch and alIsSmall(d))) then return end
        else
            if not (nameMatch or tracer or spam or heavyDebris) then return end
        end
        if alProtected(d) then return end
        alDestroy(d)
        return
    end
    if d:IsA("Model") then
        if not alNameMatch(d) then return end
        if alProtected(d) then return end
        alDestroy(d)
    end
    if d:IsA("Decal") or d:IsA("Texture") then
        if AL.RemoveFX and (spam or alNameMatch(d) or alNameMatch(d.Parent)) then
            alDestroy(d)
        end
        return
    end
end
trackConn(Workspace.DescendantAdded:Connect(function(d)
    if not AL.Enabled then return end
    alHandle(d)
end))
local function alInitialSweep()
    for _, obj in ipairs(Workspace:GetChildren()) do
        alHandle(obj)
        if obj:IsA("Model") or obj:IsA("Folder") then
            for _, ch in ipairs(obj:GetChildren()) do alHandle(ch) end
        end
    end
end


local function alReset()
    alCount, alWindow, alSpamUntil = 0, os.clock(), 0
end

-- === ANTI-LAG EXPORTS ===
RN.AL = AL
RN.alInitialSweep = alInitialSweep
RN.alReset = alReset
end

do -- [7] ESP SYSTEM
-- // [7] ESP SYSTEM (V8 FIXED - MATCH ONLY)
-- V8 FIX: ESP was showing ALL players in-game (lobby + other matches)
-- Result: ESP now ONLY shows your current match opponent(s),

local ESP = { Enabled = false, Range = 0, Names = true, Distance = true, Team = true, Objects = {} }
local ESP_ENEMY = Color3.fromRGB(255, 60, 60)
local ESP_TEAM  = Color3.fromRGB(60, 120, 255)

local ESP_FOLDER
local function ensureESPFolder()
    if not ESP_FOLDER or not ESP_FOLDER.Parent then
        pcall(function()
            ESP_FOLDER = Instance.new("Folder")
            ESP_FOLDER.Name = "RN_ESP_Folder"
            ESP_FOLDER.Parent = Workspace
            RN.ESP_FOLDER = ESP_FOLDER
        end)
    end
    return ESP_FOLDER
end

local function espRemove(p)
    local o = ESP.Objects[p]
    if o then
        if o.hl then pcall(function() o.hl:Destroy() end) end
        if o.bb then pcall(function() o.bb:Destroy() end) end
        ESP.Objects[p] = nil
    end
end

local function clearLibraryESP()
    for _, plr in ipairs(Players:GetPlayers()) do
        local char = plr.Character
        if char then
            local hl = char:FindFirstChild("PlayerESP_HL")
            if hl then pcall(function() hl:Destroy() end) end
            local head = char:FindFirstChild("Head")
            if head then
                local bb = head:FindFirstChild("PlayerESP_GUI")
                if bb then pcall(function() bb:Destroy() end) end
            end
        end
    end
end

trackConn(Workspace.DescendantAdded:Connect(function(d)
    if ESP.Enabled and (d.Name == "PlayerESP_GUI" or d.Name == "PlayerESP_HL") then
        task.defer(function()
            if d and d.Parent then pcall(function() d:Destroy() end) end
        end)
    end
end))

local function espCreate(p, color, dist)
    local char = p.Character
    if not char then return end
    local head = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
    if not head then return end
    local folder = ensureESPFolder()
    if not folder then return end

    local libHL = char:FindFirstChild("PlayerESP_HL")
    if libHL then pcall(function() libHL:Destroy() end) end
    local libBB = head:FindFirstChild("PlayerESP_GUI")
    if libBB then pcall(function() libBB:Destroy() end) end

    espRemove(p)

    local hl = Instance.new("Highlight")
    hl.Name = "RN_ESP_" .. p.Name
    hl.Adornee = char
    hl.FillColor = color
    hl.OutlineColor = color
    hl.FillTransparency = 0.6
    hl.OutlineTransparency = 0
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Parent = folder

    local bb, txt, dtxt
    if ESP.Names or ESP.Distance then
        bb = Instance.new("BillboardGui")
        bb.Name = "RN_ESP_Tag_" .. p.Name
        bb.Adornee = head
        bb.Size = UDim2.new(0, 160, 0, 34)
        bb.StudsOffset = Vector3.new(0, 2.5, 0)
        bb.AlwaysOnTop = true
        bb.Parent = folder

        local y = 0
        if ESP.Names then
            txt = Instance.new("TextLabel")
            txt.Size = UDim2.new(1, 0, 0, 16)
            txt.Position = UDim2.new(0, 0, 0, y)
            txt.BackgroundTransparency = 1
            txt.Text = p.Name
            txt.TextColor3 = color
            txt.TextStrokeTransparency = 0
            txt.Font = Enum.Font.GothamBold
            txt.TextSize = 12
            txt.Parent = bb
            y = y + 16
        end
        if ESP.Distance then
            dtxt = Instance.new("TextLabel")
            dtxt.Size = UDim2.new(1, 0, 0, 14)
            dtxt.Position = UDim2.new(0, 0, 0, y)
            dtxt.BackgroundTransparency = 1
            dtxt.Text = string.format("[%dm]", math.floor(dist or 0))
            dtxt.TextColor3 = Color3.new(1, 1, 1)
            dtxt.TextStrokeTransparency = 0
            dtxt.Font = Enum.Font.GothamBold
            dtxt.TextSize = 11
            dtxt.Parent = bb
        end
    end

    ESP.Objects[p] = {hl = hl, bb = bb, txt = txt, dist = dtxt, color = color, char = char, head = head}
end

local function espRebind(p, o)
    local char = p.Character
    if not char then return false end
    local head = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
    if not head then return false end
    if o.hl then o.hl.Adornee = char end
    if o.bb then o.bb.Adornee = head end
    o.char = char
    o.head = head
    return true
end

local function espClearAll()
    for _, p in ipairs(Players:GetPlayers()) do espRemove(p) end
end

-- NEW: teammate check = SAME team + both in match (kebalikan RN.isInMyMatch)
local function isTeamInMyMatch(plr)
        if not plr or plr == LocalPlayer or not plr.Parent then return false end
        if not RN.teamOk(LocalPlayer) then return false end
        if not RN.teamOk(plr) then return false end
        local myTeam, theirTeam = LocalPlayer.Team, plr.Team
        if not myTeam or not theirTeam then return false end
        if myTeam ~= theirTeam then return false end   -- MUST be SAME team
        local char = plr.Character
        if not char or not char.Parent or not char:IsDescendantOf(Workspace) then return false end
        local hum = char:FindFirstChildOfClass("Humanoid")
        local root = char:FindFirstChild("HumanoidRootPart")
        if not hum or hum.Health <= 0 or not root or not root.Parent then return false end
        return true, root, hum, char
end

-- ESP update: ENEMY = red, TEAMMATE = blue
local function espUpdate()
        if ESP.Enabled then clearLibraryESP() end
        local myRoot = RN.myMatchRoot()
        if not myRoot then
                for _, p in ipairs(Players:GetPlayers()) do espRemove(p) end
                return
        end
        local maxRange = (ESP.Range and ESP.Range > 0) and ESP.Range or math.huge
        for _, p in ipairs(Players:GetPlayers()) do
                if p == LocalPlayer then
                        espRemove(p)
                else
                        local show, color, dist = false, ESP_ENEMY, 0

                        -- 1) ENEMY (red) - opposite team in our match
                        local isEnemy, root, hum = RN.isInMyMatch(p)
                        if isEnemy and root and hum and hum.Health > 0 then
                                dist = (root.Position - myRoot.Position).Magnitude
                                if dist <= maxRange then
                                        show = true
                                        color = ESP_ENEMY
                                end
                        end

                        -- 2) TEAMMATE (blue) - same team in our match
                        if not show and ESP.Team then
                                local isMate, mroot, mhum = isTeamInMyMatch(p)
                                if isMate and mroot and mhum and mhum.Health > 0 then
                                        dist = (mroot.Position - myRoot.Position).Magnitude
                                        if dist <= maxRange then
                                                show = true
                                                color = ESP_TEAM
                                        end
                                end
                        end

                        if show then
                                local o = ESP.Objects[p]
                                local needCreate = not o
                                if o and (not o.char or not o.char.Parent or not o.char:IsDescendantOf(Workspace)) then
                                        needCreate = true
                                end
                                if o and o.hl and (not o.hl.Adornee or not o.hl.Adornee.Parent) then
                                        if not espRebind(p, o) then needCreate = true end
                                end
                                if needCreate then
                                        espCreate(p, color, dist)
                                else
                                        if o.color ~= color then
                                                o.color = color
                                                if o.hl then o.hl.FillColor = color o.hl.OutlineColor = color end
                                                if o.txt then o.txt.TextColor3 = color end
                                        end
                                        if o.dist then o.dist.Text = string.format("[%dm]", math.floor(dist)) end
                                        if o.hl and (not o.hl.Adornee or not o.hl.Adornee.Parent) then espRebind(p, o) end
                                end
                        else
                                espRemove(p)
                        end
                end
        end
end

task.spawn(function()
    while true do
        task.wait(0.2)
        if Library._destroyed then return end
        if ESP.Enabled then espUpdate() else espClearAll() end
    end
end)

local function bindCharForESP(p)
    trackConn(p.CharacterAdded:Connect(function()
        task.wait(0.3)
        if Library._destroyed then return end
        if ESP.Enabled then
            espRemove(p)
        end
    end))
end
for _, p in ipairs(Players:GetPlayers()) do bindCharForESP(p) end
trackConn(Players.PlayerAdded:Connect(function(p)
    bindCharForESP(p)
end))
trackConn(Players.PlayerRemoving:Connect(function(p)
    espRemove(p)
end))

task.spawn(function()
    while true do
        task.wait(5)
        if Library._destroyed then return end
        for p, o in pairs(ESP.Objects) do
            if not p.Parent then
                espRemove(p)
            elseif not ESP.Enabled then
                espRemove(p)
            end
        end
    end
end)


-- === ESP EXPORTS ===
RN.ESP = ESP
RN.ESP_TEAM = ESP_TEAM
RN.espRemove = espRemove
RN.espClearAll = espClearAll
RN.clearLibraryESP = clearLibraryESP
end

-- // [8] MOVEMENT SYSTEM
trackConn(RunService.RenderStepped:Connect(function(dt)
    if Library._destroyed then return end
    local char = LocalPlayer.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if not hum or not root then return end
    if S.MovementMode == "CFrame" and M.WalkSpeedActive and hum.MoveDirection.Magnitude > 0 then
        hum.WalkSpeed = 16
        root.CFrame = root.CFrame + hum.MoveDirection * (M.WalkSpeedValue * dt)
    end
end))

-- // [8b] AUTO UNANCHOR
trackConn(RunService.Stepped:Connect(function()
    if Library._destroyed then return end
    if not S.AutoUnanchor then return end
    local char = LocalPlayer.Character
    if not char then return end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") and p.Anchored then
            pcall(function() p.Anchored = false end)
        end
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        pcall(function()
            if hum.PlatformStand then hum.PlatformStand = false end
            if hum.Sit then hum.Sit = false end
            if hum.WalkSpeed == 0 then
                hum.WalkSpeed = (M.WalkSpeedActive and M.WalkSpeedValue or 16)
            end
            if hum.UseJumpPower and hum.JumpPower == 0 then
                hum.JumpPower = (M.JumpPowerActive and M.JumpPowerValue or 50)
            end
            if not hum.UseJumpPower and hum.JumpHeight == 0 then
                hum.JumpHeight = 7.2
            end
        end)
    end
    local root = char:FindFirstChild("HumanoidRootPart")
    if root then
        for _, c in ipairs(root:GetChildren()) do
            if c:IsA("BodyPosition") or c:IsA("BodyGyro")
                or c:IsA("AlignPosition") or c:IsA("AlignOrientation") then
                pcall(function() c:Destroy() end)
            end
        end
    end
end))

do -- [8c] ANTI-AFK + DUEL PADS + PAD MONITOR + FARM
-- // [8c] ANTI-AFK + DUEL PAD SYSTEM
local OUTSIDE_CF = CFrame.new(1, -504, 290)

pcall(function()
    math.randomseed(math.floor((os.clock() * 1000) % 2147483647))
    math.random()
end)

local PAD_MODES = { "1v1", "2v2", "3v3", "4v4" }

local DUEL_PADS = {
    ["1v1"] = {
        { pos = Vector3.new(-13, -504, 295), side = "Right", section = 1 },
        { pos = Vector3.new(-13, -504, 301), side = "Left",  section = 1 },
        { pos = Vector3.new(17,  -504, 294), side = "Left",  section = 2 },
        { pos = Vector3.new(16,  -504, 299), side = "Right", section = 2 },
    },
    ["2v2"] = {
        { pos = Vector3.new(-12, -504, 308), side = "Right", section = 1 },
        { pos = Vector3.new(-12, -504, 315), side = "Left",  section = 1 },
        { pos = Vector3.new(17,  -504, 308), side = "Left",  section = 2 },
        { pos = Vector3.new(17,  -504, 315), side = "Right", section = 2 },
    },
    ["3v3"] = {
        { pos = Vector3.new(-11, -504, 325), side = "Right", section = 1 },
        { pos = Vector3.new(-10, -504, 331), side = "Left",  section = 1 },
        { pos = Vector3.new(17,  -504, 324), side = "Left",  section = 2 },
        { pos = Vector3.new(17,  -504, 331), side = "Right", section = 2 },
    },
    ["4v4"] = {
        { pos = Vector3.new(-10, -504, 343), side = "Right", section = 1 },
        { pos = Vector3.new(-9,  -504, 351), side = "Left",  section = 1 },
        { pos = Vector3.new(16,  -504, 342), side = "Left",  section = 2 },
        { pos = Vector3.new(16,  -504, 350), side = "Right", section = 2 },
    },
}

-- Anti-AFK
trackConn(LocalPlayer.Idled:Connect(function()
    if not S.AntiAFK then return end
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new(0, 0))
    end)
end))
task.spawn(function()
    while true do
        task.wait(60)
        if Library._destroyed then return end
        if S.AntiAFK then
            pcall(function()
                VirtualUser:CaptureController()
                VirtualUser:ClickButton2(Vector2.new(0, 0))
            end)
        end
    end
end)

-- ============ PAD OCCUPANCY DETECTION ============
local PAD_LABEL_RADIUS = 7
local PAD_NEAR_RADIUS  = 3.2
local PAD_CACHE = { t = 0, list = {} }

local function labelPart(d)
    local p = d.Parent
    local hops = 0
    while p and hops < 8 do
        if p:IsA("BasePart") then return p end
        if p:IsA("SurfaceGui") or p:IsA("BillboardGui") then
            local ad = p.Adornee
            if ad and ad:IsA("BasePart") then return ad end
            if p.Parent and p.Parent:IsA("BasePart") then return p.Parent end
        end
        if p:IsA("Attachment") and p.Parent and p.Parent:IsA("BasePart") then return p.Parent end
        p = p.Parent
        hops += 1
    end
    return nil
end

local function refreshPadStructs(force)
    if not force and os.clock() - PAD_CACHE.t < 6 then return end
    PAD_CACHE.t = os.clock()
    local out = {}
    local ok = pcall(function()
        for _, d in ipairs(Workspace:GetDescendants()) do
            if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
                local a, b = tostring(d.Text or ""):match("(%d+)%s*/%s*(%d+)")
                if a and b then
                    local part = labelPart(d)
                    if part then
                        out[#out + 1] = { part = part, label = d, cur = tonumber(a), max = tonumber(b) }
                    end
                end
            end
        end
    end)
    if ok then PAD_CACHE.list = out end
end

local function padState(pos, capacity)
    refreshPadStructs(false)
    local cur, max, bestD
    for _, s in ipairs(PAD_CACHE.list) do
        if s.part and s.part.Parent and s.label and s.label.Parent then
            local d = (s.part.Position - pos).Magnitude
            if d <= PAD_LABEL_RADIUS and (not bestD or d < bestD) then
                bestD = d
                local a, b = tostring(s.label.Text or ""):match("(%d+)%s*/%s*(%d+)")
                cur = tonumber(a) or s.cur
                max = tonumber(b) or s.max
            end
        end
    end
    local near = 0
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local c = plr.Character
            local r = c and c:FindFirstChild("HumanoidRootPart")
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if r and h and h.Health > 0 and (r.Position - pos).Magnitude <= PAD_NEAR_RADIUS then
                near += 1
            end
        end
    end
    max = max or capacity or 1
    cur = math.max(cur or 0, near)
    return cur, max, (cur >= max)
end

-- ============ TELEPORT ============
local function teleportToPad(pos)
    local root = RN.getRoot()
    if not root then return false end
    pcall(function()
        root.CFrame = OUTSIDE_CF + Vector3.new(0, 3, 0)
        root.AssemblyLinearVelocity = Vector3.zero
    end)
    task.wait(0.15)
    root = RN.getRoot()
    if not root then return false end
    pcall(function()
        root.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
        root.AssemblyLinearVelocity = Vector3.zero
    end)
    task.wait(0.08)
    root = RN.getRoot()
    if root then
        pcall(function() root.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) end)
    end
    return true
end

-- ============ WALK MODE ============
local function insideLobby(root)
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    rp.FilterDescendantsInstances = { LocalPlayer.Character }
    rp.IgnoreWater = true
    local dir = OUTSIDE_CF.Position - root.Position
    if dir.Magnitude > 5 then
        local hit = Workspace:Raycast(root.Position, dir, rp)
        if hit and hit.Instance and hit.Instance.CanCollide then return true end
    end
    local up = Workspace:Raycast(root.Position, Vector3.new(0, 60, 0), rp)
    if up and up.Instance and up.Instance.CanCollide then return true end
    return false
end

local RN_Walk = { active = false, cancel = false }
local function walkRoute(points)
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not hum or not root then return false end
    RN_Walk.active = true
    RN_Walk.cancel = false
    for _, wp in ipairs(points) do
        if RN_Walk.cancel then break end
        hum:MoveTo(wp)
        local t0 = os.clock()
        local last = root.Position
        local stuck = 0
        while os.clock() - t0 < 10 do
            task.wait(0.1)
            if RN_Walk.cancel then break end
            local cur = root.Position
            if (cur - wp).Magnitude < 5 then break end
            if (cur - last).Magnitude < 0.3 then
                stuck += 0.1
                if stuck >= 0.8 then
                    hum:ChangeState(Enum.HumanoidStateType.Jumping)
                    stuck = 0
                end
            else
                stuck = 0
            end
            last = cur
        end
    end
    RN_Walk.active = false
    return true
end

local function walkToPadPos(pos)
    local root = RN.getRoot()
    if not root then return end
    if insideLobby(root) then
        root.CFrame = OUTSIDE_CF + Vector3.new(0, 3, 0)
        task.wait(0.15)
        root = RN.getRoot()
        if not root then return end
    end
    local start = root.Position
    local target = pos + Vector3.new(0, 3, 0)
    local dir = target - start
    local perp = Vector3.new(-dir.Z, 0, dir.X)
    if perp.Magnitude > 1 then
        perp = perp.Unit * math.clamp(dir.Magnitude * 0.12, 4, 18)
    else
        perp = Vector3.new(0, 0, 0)
    end
    local mid = start:Lerp(target, 0.5) + perp
    local pts = { OUTSIDE_CF.Position + Vector3.new(0, 3, 0), mid, target }
    if (start - pts[1]).Magnitude < 8 then table.remove(pts, 1) end
    walkRoute(pts)
end

-- ============ MANUAL: FILL AN EMPTY PAD ============
local function pickEmptyPad(mode)
    local list = DUEL_PADS[tostring(mode)]
    if not list or #list == 0 then return nil end
    local cap = tonumber(tostring(mode):match("^(%d+)")) or 1
    local free, partial = {}, {}
    for _, p in ipairs(list) do
        local cur, max, full = padState(p.pos, cap)
        if not full then
            if cur == 0 then free[#free + 1] = p
            else partial[#partial + 1] = p end
        end
    end
    if #free > 0 then return free[math.random(1, #free)], "empty" end
    if #partial > 0 then return partial[math.random(1, #partial)], "filling" end
    return nil
end

local function gotoPadSmart(mode)
    local pick, kind = pickEmptyPad(mode)
    if not pick then
        Library:Notify("All " .. tostring(mode) .. " pads are FULL. Wait or try another mode.", 4, "Duel", "x-circle")
        return
    end
    Library:Notify(mode .. " -> Section " .. pick.section .. " " .. pick.side .. " (" .. kind .. ")", 4, "Duel", "navigation")
    if S.PadTeleportMode then
        teleportToPad(pick.pos)
    else
        walkToPadPos(pick.pos)
    end
end
-- ============================================================
-- LIVE PAD MONITOR PANEL (PAGINATED)
-- ============================================================

local PadMon = {
    frame = nil, body = nil, list = nil, header = nil, chevron = nil,
    stroke = nil, icon = nil, titleLbl = nil,
    groups = {}, rows = {},
    open = true, visible = true,
    ownGui = nil, refreshBtn = nil, refreshLbl = nil, statusLbl = nil,
    page = 1, pageLbl = nil,
}

local function pmCorner(p, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 6)
    c.Parent = p
    return c
end

local function pmParent()
    if Window and Window._gui then return Window._gui end
    local g = Instance.new("ScreenGui")
    g.Name = "RN_PadMonitorGui"
    g.ResetOnSpawn = false
    g.DisplayOrder = 997
    g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    g.IgnoreGuiInset = true
    pcall(function() g.Parent = game:GetService("CoreGui") end)
    if not g.Parent then pcall(function() g.Parent = LocalPlayer:WaitForChild("PlayerGui") end) end
    PadMon.ownGui = g
    return g
end

local function pmAccent()
    return (Window and Window.accent) or Library.Accent or Color3.fromRGB(120, 90, 255)
end

local function pmResize(instant)
    if not PadMon.frame or not PadMon.frame.Parent then return end
    local h = PM_HEADER_H
    if PadMon.open and PadMon.list then
        h = PM_HEADER_H + 2 + PadMon.list.AbsoluteContentSize.Y + 8
    end
    local target = UDim2.new(0, PM_W, 0, h)
    if instant then
        PadMon.frame.Size = target
    else
        TweenService:Create(PadMon.frame, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = target }):Play()
    end
end

local function pmSetOpen(on, instant)
    PadMon.open = on and true or false
    if PadMon.body then
        if PadMon.open then
            PadMon.body.Visible = true
        else
            task.delay(0.24, function()
                if PadMon.body and PadMon.body.Parent and not PadMon.open then
                    PadMon.body.Visible = false
                end
            end)
        end
    end
    if PadMon.chevron then
        TweenService:Create(PadMon.chevron, TweenInfo.new(0.22), { Rotation = PadMon.open and 90 or -90 }):Play()
    end
    pmResize(instant)
end

local function pmSetVisible(v)
    PadMon.visible = v and true or false
    if PadMon.frame then PadMon.frame.Visible = PadMon.visible end
end

local function pmRow(parent, order, mode, idx, pad)
    local row = Instance.new("Frame")
    row.Name = "PadRow"
    row.Size = UDim2.new(1, 0, 0, 19)
    row.BackgroundColor3 = PM_ELEM
    row.BackgroundTransparency = 0.4
    row.BorderSizePixel = 0
    row.LayoutOrder = order
    row.ZIndex = 73
    row.Parent = parent
    pmCorner(row, 5)

    local dot = Instance.new("Frame")
    dot.Name = "Dot"
    dot.AnchorPoint = Vector2.new(0, 0.5)
    dot.Size = UDim2.new(0, 8, 0, 8)
    dot.Position = UDim2.new(0, 7, 0.5, 0)
    dot.BackgroundColor3 = PAD_GREEN
    dot.BorderSizePixel = 0
    dot.ZIndex = 74
    dot.Parent = row
    pmCorner(dot, 99)

    local nameLbl = Instance.new("TextLabel")
    nameLbl.Size = UDim2.new(0, 108, 1, 0)
    nameLbl.Position = UDim2.new(0, 21, 0, 0)
    nameLbl.BackgroundTransparency = 1
    nameLbl.Text = string.format("S%d  %s", pad.section, pad.side)
    nameLbl.TextColor3 = PM_TEXT
    nameLbl.TextSize = 11
    nameLbl.Font = Enum.Font.GothamMedium
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left
    nameLbl.TextYAlignment = Enum.TextYAlignment.Center
    nameLbl.ZIndex = 74
    nameLbl.Parent = row

    local countLbl = Instance.new("TextLabel")
    countLbl.Size = UDim2.new(0, 40, 1, 0)
    countLbl.Position = UDim2.new(0, 132, 0, 0)
    countLbl.BackgroundTransparency = 1
    countLbl.Text = "0/1"
    countLbl.TextColor3 = PAD_GREEN
    countLbl.TextSize = 11
    countLbl.Font = Enum.Font.GothamBold
    countLbl.TextXAlignment = Enum.TextXAlignment.Center
    countLbl.TextYAlignment = Enum.TextYAlignment.Center
    countLbl.ZIndex = 74
    countLbl.Parent = row

    local statusLbl = Instance.new("TextLabel")
    statusLbl.Size = UDim2.new(0, 66, 1, 0)
    statusLbl.Position = UDim2.new(1, -72, 0, 0)
    statusLbl.BackgroundTransparency = 1
    statusLbl.Text = "EMPTY"
    statusLbl.TextColor3 = PAD_GREEN
    statusLbl.TextSize = 10
    statusLbl.Font = Enum.Font.GothamBold
    statusLbl.TextXAlignment = Enum.TextXAlignment.Right
    statusLbl.TextYAlignment = Enum.TextYAlignment.Center
    statusLbl.ZIndex = 74
    statusLbl.Parent = row

    PadMon.rows[mode] = PadMon.rows[mode] or {}
    PadMon.rows[mode][idx] = { dot = dot, count = countLbl, status = statusLbl, name = nameLbl }
    return row
end

local pmSetPage -- forward declaration

local function buildPadMonitor()
    local parent = pmParent()
    if not parent then return end

    local frame = Instance.new("Frame")
    frame.Name = "RN_PadMonitor"
    frame.AnchorPoint = Vector2.new(0.5, 0)
    frame.Position = UDim2.new(0.5, 250, 0, 92)
    frame.Size = UDim2.new(0, PM_W, 0, PM_HEADER_H)
    frame.BackgroundColor3 = PM_BG
    frame.BackgroundTransparency = 0.1
    frame.BorderSizePixel = 0
    frame.ClipsDescendants = true
    frame.ZIndex = 70
    frame.Parent = parent
    pmCorner(frame, 9)
    PadMon.frame = frame

    local st = Instance.new("UIStroke")
    st.Color = pmAccent()
    st.Thickness = 1.6
    st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    st.Parent = frame
    PadMon.stroke = st

    local header = Instance.new("TextButton")
    header.Name = "Header"
    header.Size = UDim2.new(1, 0, 0, PM_HEADER_H)
    header.BackgroundTransparency = 1
    header.Text = ""
    header.AutoButtonColor = false
    header.ZIndex = 71
    header.Parent = frame
    PadMon.header = header

    local ic = Instance.new("ImageLabel")
    ic.Name = "Icon"
    ic.Size = UDim2.new(0, 14, 0, 14)
    ic.Position = UDim2.new(0, 10, 0.5, -7)
    ic.BackgroundTransparency = 1
    ic.Image = "rbxassetid://7733955179"
    ic.ImageColor3 = pmAccent()
    ic.ZIndex = 72
    ic.Parent = header
    PadMon.icon = ic

    local titleLbl = Instance.new("TextLabel")
    titleLbl.Size = UDim2.new(1, -62, 1, 0)
    titleLbl.Position = UDim2.new(0, 30, 0, 0)
    titleLbl.BackgroundTransparency = 1
    titleLbl.Text = "Pad Monitor (Live)"
    titleLbl.TextColor3 = PM_TEXT
    titleLbl.TextSize = 12
    titleLbl.Font = Enum.Font.GothamBold
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    titleLbl.TextYAlignment = Enum.TextYAlignment.Center
    titleLbl.ZIndex = 72
    titleLbl.Parent = header
    PadMon.titleLbl = titleLbl

    local chev = Instance.new("TextLabel")
    chev.Size = UDim2.new(0, 16, 0, 16)
    chev.Position = UDim2.new(1, -24, 0.5, -8)
    chev.BackgroundTransparency = 1
    chev.Text = ">"
    chev.TextColor3 = PM_SUB
    chev.TextSize = 14
    chev.Font = Enum.Font.GothamBold
    chev.Rotation = 90
    chev.ZIndex = 72
    chev.Parent = header
    PadMon.chevron = chev

    local body = Instance.new("Frame")
    body.Name = "Body"
    body.Size = UDim2.new(1, -12, 0, 0)
    body.Position = UDim2.new(0, 6, 0, PM_HEADER_H + 2)
    body.BackgroundTransparency = 1
    body.BorderSizePixel = 0
    body.ZIndex = 71
    body.Parent = frame
    PadMon.body = body

    local list = Instance.new("UIListLayout")
    list.SortOrder = Enum.SortOrder.LayoutOrder
    list.Padding = UDim.new(0, 4)
    list.Parent = body
    PadMon.list = list

    local bodyPad = Instance.new("UIPadding")
    bodyPad.PaddingBottom = UDim.new(0, 6)
    bodyPad.Parent = body

    local legend = Instance.new("Frame")
    legend.Name = "Legend"
    legend.Size = UDim2.new(1, 0, 0, 18)
    legend.BackgroundColor3 = PM_ELEM
    legend.BackgroundTransparency = 0.55
    legend.BorderSizePixel = 0
    legend.LayoutOrder = 0
    legend.ZIndex = 72
    legend.Parent = body
    pmCorner(legend, 5)

    local legendTxt = Instance.new("TextLabel")
    legendTxt.Size = UDim2.new(1, -8, 1, 0)
    legendTxt.Position = UDim2.new(0, 4, 0, 0)
    legendTxt.BackgroundTransparency = 1
    legendTxt.Text = "GREEN [Empty]   YELLOW [In use]   RED [Full]"
    legendTxt.TextColor3 = PM_SUB
    legendTxt.TextSize = 9
    legendTxt.Font = Enum.Font.GothamBold
    legendTxt.TextXAlignment = Enum.TextXAlignment.Center
    legendTxt.TextYAlignment = Enum.TextYAlignment.Center
    legendTxt.ZIndex = 73
    legendTxt.Parent = legend

    local navRow = Instance.new("Frame")
    navRow.Name = "NavRow"
    navRow.Size = UDim2.new(1, 0, 0, 26)
    navRow.BackgroundColor3 = PM_ELEM
    navRow.BackgroundTransparency = 0.5
    navRow.BorderSizePixel = 0
    navRow.LayoutOrder = 1
    navRow.ZIndex = 72
    navRow.Parent = body
    pmCorner(navRow, 5)

    local prevBtn = Instance.new("TextButton")
    prevBtn.Name = "PrevBtn"
    prevBtn.Size = UDim2.new(0, 46, 1, -6)
    prevBtn.Position = UDim2.new(0, 6, 0, 3)
    prevBtn.BackgroundColor3 = pmAccent()
    prevBtn.BackgroundTransparency = 0.1
    prevBtn.Text = "<<"
    prevBtn.TextColor3 = PM_TEXT
    prevBtn.TextSize = 10
    prevBtn.Font = Enum.Font.GothamBold
    prevBtn.ZIndex = 73
    prevBtn.Parent = navRow
    pmCorner(prevBtn, 4)

    local pageLbl = Instance.new("TextLabel")
    pageLbl.Name = "PageLbl"
    pageLbl.Size = UDim2.new(1, -116, 1, 0)
    pageLbl.Position = UDim2.new(0, 58, 0, 0)
    pageLbl.BackgroundTransparency = 1
    pageLbl.Text = "Page 1 / 2"
    pageLbl.TextColor3 = PM_TEXT
    pageLbl.TextSize = 11
    pageLbl.Font = Enum.Font.GothamBold
    pageLbl.ZIndex = 73
    pageLbl.Parent = navRow
    PadMon.pageLbl = pageLbl

    local nextBtn = Instance.new("TextButton")
    nextBtn.Name = "NextBtn"
    nextBtn.Size = UDim2.new(0, 46, 1, -6)
    nextBtn.Position = UDim2.new(1, -52, 0, 3)
    nextBtn.BackgroundColor3 = pmAccent()
    nextBtn.BackgroundTransparency = 0.1
    nextBtn.Text = ">>"
    nextBtn.TextColor3 = PM_TEXT
    nextBtn.TextSize = 10
    nextBtn.Font = Enum.Font.GothamBold
    nextBtn.ZIndex = 73
    nextBtn.Parent = navRow
    pmCorner(nextBtn, 4)

    prevBtn.MouseButton1Click:Connect(function() pmSetPage(PadMon.page - 1) end)
    nextBtn.MouseButton1Click:Connect(function() pmSetPage(PadMon.page + 1) end)

    for gi, mode in ipairs(PAD_MODES) do
        local group = Instance.new("Frame")
        group.Name = "Group_" .. mode
        group.Size = UDim2.new(1, 0, 0, 0)
        group.AutomaticSize = Enum.AutomaticSize.Y
        group.BackgroundTransparency = 1
        group.BorderSizePixel = 0
        group.LayoutOrder = gi + 1
        group.ZIndex = 72
        group.Parent = body

        local gList = Instance.new("UIListLayout")
        gList.SortOrder = Enum.SortOrder.LayoutOrder
        gList.Padding = UDim.new(0, 2)
        gList.Parent = group

        local gHead = Instance.new("Frame")
        gHead.Name = "ModeHeader"
        gHead.Size = UDim2.new(1, 0, 0, 17)
        gHead.BackgroundTransparency = 1
        gHead.BorderSizePixel = 0
        gHead.LayoutOrder = 0
        gHead.ZIndex = 73
        gHead.Parent = group

        local bar = Instance.new("Frame")
        bar.Size = UDim2.new(0, 3, 0, 11)
        bar.Position = UDim2.new(0, 2, 0.5, -5)
        bar.BackgroundColor3 = pmAccent()
        bar.BorderSizePixel = 0
        bar.ZIndex = 74
        bar.Parent = gHead
        pmCorner(bar, 2)

        local mTitle = Instance.new("TextLabel")
        mTitle.Size = UDim2.new(0, 60, 1, 0)
        mTitle.Position = UDim2.new(0, 10, 0, 0)
        mTitle.BackgroundTransparency = 1
        mTitle.Text = mode .. " DUEL"
        mTitle.TextColor3 = PM_SUB
        mTitle.TextSize = 10
        mTitle.Font = Enum.Font.GothamBold
        mTitle.TextXAlignment = Enum.TextXAlignment.Left
        mTitle.TextYAlignment = Enum.TextYAlignment.Center
        mTitle.ZIndex = 74
        mTitle.Parent = gHead

        local mSummary = Instance.new("TextLabel")
        mSummary.Size = UDim2.new(0, 130, 1, 0)
        mSummary.Position = UDim2.new(1, -136, 0, 0)
        mSummary.BackgroundTransparency = 1
        mSummary.Text = "E0  U0  F0"
        mSummary.TextColor3 = PM_SUB
        mSummary.TextSize = 10
        mSummary.Font = Enum.Font.GothamBold
        mSummary.TextXAlignment = Enum.TextXAlignment.Right
        mSummary.TextYAlignment = Enum.TextYAlignment.Center
        mSummary.ZIndex = 74
        mSummary.Parent = gHead

        local page = (gi <= 2) and 1 or 2
        PadMon.groups[mode] = { frame = group, summary = mSummary, bar = bar, page = page }

        for i, pad in ipairs(DUEL_PADS[mode]) do
            pmRow(group, i, mode, i, pad)
        end
    end

    local scanRow = Instance.new("Frame")
    scanRow.Name = "ScanRow"
    scanRow.Size = UDim2.new(1, 0, 0, 16)
    scanRow.BackgroundTransparency = 1
    scanRow.BorderSizePixel = 0
    scanRow.LayoutOrder = 90
    scanRow.ZIndex = 72
    scanRow.Parent = body

    local scanLbl = Instance.new("TextLabel")
    scanLbl.Size = UDim2.new(1, -4, 1, 0)
    scanLbl.Position = UDim2.new(0, 2, 0, 0)
    scanLbl.BackgroundTransparency = 1
    scanLbl.Text = "Scanning pads..."
    scanLbl.TextColor3 = PM_SUB
    scanLbl.TextSize = 9
    scanLbl.Font = Enum.Font.Gotham
    scanLbl.TextXAlignment = Enum.TextXAlignment.Center
    scanLbl.TextYAlignment = Enum.TextYAlignment.Center
    scanLbl.ZIndex = 73
    scanLbl.Parent = scanRow
    PadMon.statusLbl = scanLbl

    local rBtn = Instance.new("TextButton")
    rBtn.Name = "RefreshPads"
    rBtn.Size = UDim2.new(1, 0, 0, 26)
    rBtn.BackgroundColor3 = pmAccent()
    rBtn.BackgroundTransparency = 0.15
    rBtn.BorderSizePixel = 0
    rBtn.Text = ""
    rBtn.AutoButtonColor = false
    rBtn.LayoutOrder = 100
    rBtn.ZIndex = 73
    rBtn.Parent = body
    pmCorner(rBtn, 6)
    PadMon.refreshBtn = rBtn

    local rIcon = Instance.new("ImageLabel")
    rIcon.Size = UDim2.new(0, 12, 0, 12)
    rIcon.Position = UDim2.new(0, 10, 0.5, -6)
    rIcon.BackgroundTransparency = 1
    rIcon.Image = "rbxassetid://7734051052"
    rIcon.ImageColor3 = PM_TEXT
    rIcon.ZIndex = 74
    rIcon.Parent = rBtn

    local rLbl = Instance.new("TextLabel")
    rLbl.Size = UDim2.new(1, -30, 1, 0)
    rLbl.Position = UDim2.new(0, 26, 0, 0)
    rLbl.BackgroundTransparency = 1
    rLbl.Text = "REFRESH PAD DETECTION"
    rLbl.TextColor3 = PM_TEXT
    rLbl.TextSize = 10
    rLbl.Font = Enum.Font.GothamBold
    rLbl.TextXAlignment = Enum.TextXAlignment.Center
    rLbl.TextYAlignment = Enum.TextYAlignment.Center
    rLbl.ZIndex = 74
    rLbl.Parent = rBtn
    PadMon.refreshLbl = rLbl

    pcall(function()
        Window:onAccent(function(c)
            if st and st.Parent then st.Color = c end
            if ic and ic.Parent then ic.ImageColor3 = c end
            if rBtn and rBtn.Parent then rBtn.BackgroundColor3 = c end
            if prevBtn and prevBtn.Parent then prevBtn.BackgroundColor3 = c end
            if nextBtn and nextBtn.Parent then nextBtn.BackgroundColor3 = c end
            for _, g in pairs(PadMon.groups) do
                if g.bar and g.bar.Parent then g.bar.BackgroundColor3 = c end
            end
        end)
    end)

    list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        if PadMon.open and frame.Parent then pmResize(true) end
    end)

    local drag, start, moved = false, nil, 0
    local origX, origY = 250, 92
    header.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            drag = true
            moved = 0
            start = inp.Position
            origX = frame.Position.X.Offset
            origY = frame.Position.Y.Offset
        end
    end)
    trackConn(UserInputService.InputChanged:Connect(function(inp)
        if drag and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            local d = inp.Position - start
            moved = math.max(moved, math.abs(d.X) + math.abs(d.Y))
            frame.Position = UDim2.new(0.5, origX + d.X, 0, origY + d.Y)
        end
    end))
    trackConn(UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            if drag and moved > 6 then
                Library._layout = Library._layout or {}
                Library._layout.PadMonitor = {
                    X = math.floor(frame.Position.X.Offset),
                    Y = math.floor(frame.Position.Y.Offset),
                }
            end
            drag = false
        end
    end))
    header.MouseButton1Click:Connect(function()
        if moved > 6 then return end
        pmSetOpen(not PadMon.open)
    end)

    task.defer(function()
        local L = Library._layout
        if L and L.PadMonitor and frame.Parent then
            frame.Position = UDim2.new(0.5, L.PadMonitor.X or 250, 0, L.PadMonitor.Y or 92)
        end
    end)

    pmSetOpen(true, true)
    pmSetVisible(S.PadMonitorVisible)
    task.defer(function() pmResize(true) end)
end

local function updatePadMonitor(force)
    if not PadMon.frame or not PadMon.frame.Parent then return end
    if not force and (not PadMon.visible or not PadMon.open) then return end
    local totalFree, totalBusy, totalFull = 0, 0, 0
    for _, mode in ipairs(PAD_MODES) do
        local list = DUEL_PADS[mode]
        local cap = tonumber(mode:match("^(%d+)")) or 1
        local free, busy, full = 0, 0, 0
        for i, p in ipairs(list) do
            local cur, max, isFull = padState(p.pos, cap)
            local col, txt
            if cur <= 0 then
                col, txt = PAD_GREEN, "EMPTY"
                free += 1
            elseif isFull then
                col, txt = PAD_RED, "FULL"
                full += 1
            else
                col, txt = PAD_YELLOW, "IN USE"
                busy += 1
            end
            local row = PadMon.rows[mode] and PadMon.rows[mode][i]
            if row then
                row.dot.BackgroundColor3 = col
                row.count.Text = cur .. "/" .. max
                row.count.TextColor3 = col
                row.status.Text = txt
                row.status.TextColor3 = col
            end
        end
        totalFree += free
        totalBusy += busy
        totalFull += full
        local g = PadMon.groups[mode]
        if g then
            if g.summary then g.summary.Text = string.format("E%d  U%d  F%d", free, busy, full) end
            if g.frame then
                g.frame.Visible = (g.page == PadMon.page)
            end
        end
    end
    if PadMon.statusLbl then
        PadMon.statusLbl.Text = string.format("Live scan  -  Empty %d   In use %d   Full %d", totalFree, totalBusy, totalFull)
    end
    pmResize(false)
end

pmSetPage = function(p)
    PadMon.page = math.clamp(p, 1, 2)
    if PadMon.pageLbl then
        PadMon.pageLbl.Text = "Page " .. PadMon.page .. " / 2"
    end
    updatePadMonitor(true)
end

local function forceRefreshPads()
    refreshPadStructs(true)
    updatePadMonitor(true)
end

-- ============ AUTO FARM LOOP 1v1 (2 ACCOUNTS) ============
local farmToggles = RN.farmToggles -- toggle objects are filled in by the Auto Farm tab

local function activeFarm()
    for i = 1, 4 do
        if S.FarmEnabled[i] then return i end
    end
    return nil
end

local function setFarm(idx, on)
    on = on and true or false
    if on then
        for i = 1, 4 do
            if i ~= idx and S.FarmEnabled[i] then
                S.FarmEnabled[i] = false
                local t = farmToggles[i]
                if t and t.Set then pcall(function() t:Set(false) end) end
            end
        end
    end
    S.FarmEnabled[idx] = on
end

local function stopAllFarm()
    for i = 1, 4 do
        S.FarmEnabled[i] = false
        local t = farmToggles[i]
        if t and t.Set then pcall(function() t:Set(false) end) end
    end
    RN_Walk.cancel = true
end

local farmBusy, farmLast = false, 0
task.spawn(function()
    while true do
        task.wait(0.25)
        if Library._destroyed then return end
        local idx = activeFarm()
        if idx and not farmBusy then
            if not RN.inMatch() then
                if os.clock() - farmLast >= math.max(0.4, S.FarmInterval) then
                    local pad = DUEL_PADS["1v1"][idx]
                    local root, hum = RN.getRoot(), RN.getHum()
                    if pad and root and hum and hum.Health > 0 then
                        if (root.Position - pad.pos).Magnitude > 4 then
                            local cur, max, full = padState(pad.pos, 1)
                            if not (S.PadSkipOccupied and full) then
                                farmBusy = true
                                farmLast = os.clock()
                                pcall(teleportToPad, pad.pos)
                                farmBusy = false
                            end
                        end
                    end
                end
            end
        end
    end
end)

local function buildFarmStatus()
    local idx = activeFarm()
    if not idx then
        return "Loop: OFF\nAccount 1 = LEFT, Account 2 = RIGHT (same section)."
    end
    local pad = DUEL_PADS["1v1"][idx]
    local state
    if RN.inMatch() then
        state = "IN DUEL - loop paused"
    else
        local root = RN.getRoot()
        if root and (root.Position - pad.pos).Magnitude <= 4 then
            state = "ON PAD - waiting for opponent"
        else
            local cur, max, full = padState(pad.pos, 1)
            if S.PadSkipOccupied and full then
                state = "PAD TAKEN - waiting"
            else
                state = "LOBBY - will teleport"
            end
        end
    end
    return string.format("Loop: Section %d %s\nState: %s", pad.section, pad.side, state)
end

-- Build the panel + start live loops
buildPadMonitor()

PadMon.refreshBtn.MouseButton1Click:Connect(function()
    if Library.Locked then return end
    forceRefreshPads()
    if PadMon.refreshLbl then
        PadMon.refreshLbl.Text = "REFRESHED!"
        task.delay(1, function()
            if PadMon.refreshLbl and PadMon.refreshLbl.Parent then
                PadMon.refreshLbl.Text = "REFRESH PAD DETECTION"
            end
        end)
    end
    Library:Notify("Pad detection refreshed.", 2, "Pad Monitor", "refresh-cw")
end)
PadMon.refreshBtn.MouseEnter:Connect(function()
    TweenService:Create(PadMon.refreshBtn, TweenInfo.new(0.15), { BackgroundTransparency = 0 }):Play()
end)
PadMon.refreshBtn.MouseLeave:Connect(function()
    TweenService:Create(PadMon.refreshBtn, TweenInfo.new(0.15), { BackgroundTransparency = 0.15 }):Play()
end)

task.spawn(function()
    while true do
        task.wait(math.max(0.4, S.PadMonitorInterval))
        if Library._destroyed then return end
        updatePadMonitor(false)
    end
end)

task.spawn(function()
    while true do
        task.wait(1)
        if Library._destroyed then return end
        if RN.farmStatusPara then pcall(function() RN.farmStatusPara:Set({ Title = "Farm Status", Content = buildFarmStatus() }) end) end
    end
end)

function Window:SetPadMonitorVisible(v) pmSetVisible(v) end
function Window:TogglePadMonitor(force)
    pmSetVisible((force == nil) and not PadMon.visible or force)
end
function Window:ResetPadMonitorPosition()
    Library._layout = Library._layout or {}
    Library._layout.PadMonitor = nil
    if PadMon.frame and PadMon.frame.Parent then
        PadMon.frame.Position = UDim2.new(0.5, 250, 0, 92)
    end
end


-- === PAD / FARM EXPORTS ===
RN.PadMon = PadMon
RN.pmSetVisible = pmSetVisible
RN.pmSetOpen = pmSetOpen
RN.updatePadMonitor = updatePadMonitor
RN.forceRefreshPads = forceRefreshPads
RN.buildFarmStatus = buildFarmStatus
RN.setFarm = setFarm
RN.stopAllFarm = stopAllFarm
RN.gotoPadSmart = gotoPadSmart
RN.RN_Walk = RN_Walk
end

do -- MODIFICATION SYSTEM (Gun + Ability Cooldowns, from Rivo Hub)
-- ============================================================
-- MODIFICATION SYSTEM (Gun + Ability Cooldowns, from Rivo Hub)
-- Replaces the old Anti-Player system. Sliders live in the
-- Modification tab and are PENDING: a value only takes effect
-- after its EXECUTE button is pressed.
-- ============================================================
local MOD = {
    GunCD = 2.5,
    CD = { DashCooldown = 6, SprintCooldown = 15, ShroudCooldown = 7, SoulReapCombatDelay = 3 },
    -- GunCD / CD     = PENDING slider values (do NOTHING on their own).
    -- Applied        = values confirmed by the Execute buttons (in effect).
    Applied = { GunCD = nil, CD = {} },
    AbilityCfg = nil,
}

-- Original gun cooldowns survive re-execution (stored in getgenv)
AimEnv.RN_ModGunOriginals = AimEnv.RN_ModGunOriginals or {}
local MOD_GunOriginals = AimEnv.RN_ModGunOriginals

local function modLoadAbilityCfg()
    if MOD.AbilityCfg then return true end
    pcall(function()
        local ab = ReplicatedStorage:FindFirstChild("Ability")
        local cfg = ab and ab:FindFirstChild("AbilityConfig")
        if cfg then
            local ok, m = pcall(function() return require(cfg) end)
            if ok and type(m) == "table" then
                MOD.AbilityCfg = m
                if not AimEnv.RN_ModAbilityOriginals then
                    AimEnv.RN_ModAbilityOriginals = {
                        DashCooldown = m.DashCooldown,
                        SprintCooldown = m.SprintCooldown,
                        ShroudCooldown = m.ShroudCooldown,
                        SoulReapCombatDelay = m.SoulReapCombatDelay,
                    }
                end
            end
        end
    end)
    return MOD.AbilityCfg ~= nil
end
modLoadAbilityCfg()

-- PENDING ONLY: moving a slider changes NOTHING by itself.
-- The value takes effect ONLY when its Execute button is pressed.
local function modSetGunCD(v)
    MOD.GunCD = tonumber(v) or 0
end

local function modSetAbility(field, v)
    MOD.CD[field] = tonumber(v) or 0
end

-- EXECUTE helpers (the ONLY path that puts a value into effect,
-- used by the Execute buttons in the Modification tab)
local function modApplyGunCD()
    MOD.Applied.GunCD = MOD.GunCD
    local n = 0
    for _, cont in ipairs({ LocalPlayer:FindFirstChild("Backpack"), LocalPlayer.Character }) do
        if cont then
            for _, t in ipairs(cont:GetChildren()) do
                if t:IsA("Tool") and t:FindFirstChild("Fire") then
                    if MOD_GunOriginals[t] == nil then
                        MOD_GunOriginals[t] = t:GetAttribute("Cooldown")
                    end
                    pcall(function() t:SetAttribute("Cooldown", MOD.Applied.GunCD) end)
                    n += 1
                end
            end
        end
    end
    return n
end

local function modApplyAbility(field)
    if not MOD.AbilityCfg then modLoadAbilityCfg() end
    if not MOD.AbilityCfg then return false end
    MOD.Applied.CD[field] = MOD.CD[field]
    local ok = pcall(function() MOD.AbilityCfg[field] = MOD.Applied.CD[field] end)
    return ok
end

local function modExecAbility(field, label)
    if modApplyAbility(field) then
        Library:Notify(string.format("%s Cooldown executed: %.2fs", label, MOD.CD[field] or 0), 3, "Modification", "zap")
    else
        Library:Notify("AbilityConfig not found (join a match first, then Execute again).", 3, "Modification", "x-circle")
    end
end

local function modRestoreAll()
    pcall(function()
        if MOD.AbilityCfg and AimEnv.RN_ModAbilityOriginals then
            for k, v in pairs(AimEnv.RN_ModAbilityOriginals) do
                MOD.AbilityCfg[k] = v
            end
        end
    end)
    pcall(function()
        for tool, orig in pairs(AimEnv.RN_ModGunOriginals or {}) do
            if tool and tool.Parent then
                tool:SetAttribute("Cooldown", orig)
            end
        end
        AimEnv.RN_ModGunOriginals = {}
    end)
    MOD_GunOriginals = AimEnv.RN_ModGunOriginals
    -- stop enforcing: back to PENDING-only until Execute is pressed again
    MOD.Applied = { GunCD = nil, CD = {} }
end

-- Re-apply ONLY the EXECUTED values every 0.2s (covers guns / abilities
-- equipped after Execute). Raw slider values are NEVER applied here -
-- they stay PENDING until their Execute button is pressed.
task.spawn(function()
    while true do
        task.wait(0.2)
        if Library._destroyed then return end
        if not MOD.AbilityCfg then modLoadAbilityCfg() end
        if MOD.AbilityCfg then
            pcall(function()
                for field, v in pairs(MOD.Applied.CD) do
                    if v ~= nil then MOD.AbilityCfg[field] = v end
                end
            end)
        end
        if MOD.Applied.GunCD ~= nil then
            for _, cont in ipairs({ LocalPlayer:FindFirstChild("Backpack"), LocalPlayer.Character }) do
                if cont then
                    for _, t in ipairs(cont:GetChildren()) do
                        if t:IsA("Tool") and t:FindFirstChild("Fire") then
                            if MOD_GunOriginals[t] == nil then
                                MOD_GunOriginals[t] = t:GetAttribute("Cooldown")
                            end
                            pcall(function() t:SetAttribute("Cooldown", MOD.Applied.GunCD) end)
                        end
                    end
                end
            end
        end
    end
end)


-- === MODIFICATION EXPORTS ===
RN.MOD = MOD
RN.modSetGunCD = modSetGunCD
RN.modSetAbility = modSetAbility
RN.modApplyGunCD = modApplyGunCD
RN.modExecAbility = modExecAbility
RN.modRestoreAll = modRestoreAll
end

do -- AUTO WALK TO DUEL PADS (from Rivo Hub Teleport tab)
-- ============================================================
-- AUTO WALK TO DUEL PADS (from Rivo Hub Teleport tab)
-- Walks (noclip, speed 35) to a duel pad that needs exactly
-- 1 more player, then waits there until the duel starts.
-- ============================================================
local AW = { Enabled = false, Target = nil }
local AW_RINGS = { DuelRing_1v1 = 1, DuelRing_2v2 = 2, DuelRing_3v3 = 3, DuelRing_4v4 = 4 }
local awLastJump = 0

local function awRestoreCharacter()
    local char = LocalPlayer.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        pcall(function() hum.WalkSpeed = (M.WalkSpeedActive and M.WalkSpeedValue or 16) end)
    end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then pcall(function() p.CanCollide = true end) end
    end
end

local function awWalkTo(padModel)
    local char = LocalPlayer.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if not hum or not root or not padModel or not padModel.PrimaryPart then return end
    if (root.Position - padModel.PrimaryPart.Position).Magnitude <= 6 then
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = true end
        end
        return
    end
    hum.WalkSpeed = 35
    hum:MoveTo(padModel.PrimaryPart.Position)
    if os.clock() - awLastJump >= 2 then
        hum.Jump = true
        awLastJump = os.clock()
    end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then p.CanCollide = false end
    end
end

local function awSetEnabled(on)
    AW.Enabled = on and true or false
    if not AW.Enabled then
        AW.Target = nil
        awRestoreCharacter()
    end
end

task.spawn(function()
    while true do
        task.wait(0.2)
        if Library._destroyed then return end
        if AW.Enabled then
            if LocalPlayer:GetAttribute("Match") ~= nil then
                AW.Target = nil
            else
                local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                local lobby = Workspace:FindFirstChild("Lobby")
                local rings = lobby and lobby:FindFirstChild("DuelRingsGroup")
                if not AW.Target and rings and root then
                    for ringName, cap in pairs(AW_RINGS) do
                        local ring = rings:FindFirstChild(ringName)
                        if ring then
                            local total, pads = 0, {}
                            for _, m in ipairs(ring:GetChildren()) do
                                if m:IsA("Model") and m.Name == "DuelPad" then
                                    local cc = m:GetAttribute("CharacterCount") or 0
                                    total += cc
                                    pads[#pads + 1] = { model = m, count = cc }
                                end
                            end
                            if total == cap * 2 - 1 then
                                for _, e in ipairs(pads) do
                                    if e.count < cap then
                                        awWalkTo(e.model)
                                        if e.model.PrimaryPart and (root.Position - e.model.PrimaryPart.Position).Magnitude <= 6 then
                                            AW.Target = e.model
                                        end
                                        break
                                    end
                                end
                            end
                        end
                    end
                elseif AW.Target then
                    awWalkTo(AW.Target)
                end
            end
        end
    end
end)


-- === AUTO WALK EXPORTS ===
RN.awSetEnabled = awSetEnabled
end

do -- SERVER PANEL (moved from S7X Combat - SERVERS tab only)
-- ============================================================
-- SERVER PANEL (moved from S7X Combat - SERVERS tab only)
-- Its own floating frame (same style as Pad Monitor / Quick Bar 1):
--   - SERVER ID
--   - REJOIN / SERVER HOP / LOWEST PING / REFRESH LIST
--   - FRIENDS IN THIS GAME (live)
--   - ACTIVE PUBLIC SERVERS (filter + JOIN, paste JobId + Enter)
-- ============================================================
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")

local SP_W        = 380   -- V13: widened so the JOIN button + full ping text fit
local SP_HEADER_H = 30
local SP_MAX_BODY = 360
local SP_CYAN     = Color3.fromRGB(0, 245, 195)
local SP_GREEN    = Color3.fromRGB(46, 230, 110)

local SP = {
    frame = nil, header = nil, chevron = nil, stroke = nil, icon = nil,
    scroll = nil, body = nil, bodyList = nil,
    jobIdLbl = nil, btnRefresh = nil,
    friendsLbl = nil, friendsHolder = nil,
    serversLbl = nil, filterBox = nil, listHolder = nil,
    open = true, visible = true, ownGui = nil,
    list = {}, loading = false, friendsBusy = false,
}

local function spCorner(p, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 6)
    c.Parent = p
    return c
end

local function spParent()
    if Window and Window._gui then return Window._gui end
    local g = Instance.new("ScreenGui")
    g.Name = "RN_ServerPanelGui"
    g.ResetOnSpawn = false
    g.DisplayOrder = 997
    g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    g.IgnoreGuiInset = true
    pcall(function() g.Parent = game:GetService("CoreGui") end)
    if not g.Parent then pcall(function() g.Parent = LocalPlayer:WaitForChild("PlayerGui") end) end
    SP.ownGui = g
    return g
end

local function spAccent()
    return (Window and Window.accent) or Library.Accent or Color3.fromRGB(120, 90, 255)
end

local function spIcon(parent, name, size, pos, color)
    local im = Instance.new("ImageLabel")
    im.Name = "SP_Icon"
    im.Size = size or UDim2.new(0, 14, 0, 14)
    im.Position = pos or UDim2.new(0, 10, 0.5, -7)
    im.BackgroundTransparency = 1
    local asset = Library.Lucide and (Library.Lucide[name] or Library.Lucide["info"])
    local rect = Library.LucideRect and Library.LucideRect[name]
    if asset then
        im.Image = asset
        if rect then
            im.ImageRectOffset = rect.ImageRectOffset or Vector2.zero
            im.ImageRectSize = rect.ImageRectSize or Vector2.zero
        end
    end
    im.ImageColor3 = color or PM_SUB
    im.ZIndex = 72
    im.Parent = parent
    return im
end

-- // HTTP fetch (S7X: executor request chain + game:HttpGet fallback, roblox.com + roproxy.com)
local spRequest = (typeof(syn) == "table" and syn.request)
    or (typeof(http) == "table" and http.request)
    or (typeof(fluxus) == "table" and fluxus.request)
    or (typeof(http_request) == "function" and http_request)
    or (typeof(request) == "function" and request)

local function spHttpJson(url)
    if type(spRequest) == "function" then
        local ok, res = pcall(function() return spRequest({ Url = url, Method = "GET" }) end)
        if ok and type(res) == "table" and (res.Body or res.body) then
            local ok2, data = pcall(function() return HttpService:JSONDecode(res.Body or res.body) end)
            if ok2 and type(data) == "table" and type(data.data) == "table" then
                return data
            end
        end
    end
    local ok3, body = pcall(function() return game:HttpGet(url) end)
    if ok3 and type(body) == "string" and #body > 10 then
        local ok4, data2 = pcall(function() return HttpService:JSONDecode(body) end)
        if ok4 and type(data2) == "table" and type(data2.data) == "table" then
            return data2
        end
    end
    return nil
end

-- // Build the server list (S7X method: current server first, then public servers, sorted)
local function spFetchServers()
    local list, seen = {}, {}
    local jobId = tostring(game.JobId)
    local myPing = 50
    pcall(function() myPing = math.round(LocalPlayer:GetNetworkPing() * 1000) end)
    if myPing <= 0 then myPing = 50 end
    if jobId ~= "" then
        list[#list + 1] = { id = jobId, playing = #Players:GetPlayers(), maxPlayers = Players.MaxPlayers, ping = myPing, isCurrent = true }
        seen[jobId] = true
    end
    local placeId = game.PlaceId
    for _, url in ipairs({
        string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=2&excludeFullGames=false&limit=100", placeId),
        string.format("https://games.roproxy.com/v1/games/%d/servers/Public?sortOrder=2&excludeFullGames=false&limit=100", placeId),
    }) do
        local data = spHttpJson(url)
        if data and type(data.data) == "table" and #data.data > 0 then
            for _, s in ipairs(data.data) do
                if type(s) == "table" and s.id then
                    local id = tostring(s.id)
                    local playing = tonumber(s.playing) or 0
                    if playing > 0 and not seen[id] then
                        seen[id] = true
                        list[#list + 1] = {
                            id = id,
                            playing = playing,
                            maxPlayers = tonumber(s.maxPlayers) or Players.MaxPlayers,
                            ping = math.round(tonumber(s.ping) or myPing),
                            isCurrent = false,
                        }
                    end
                end
            end
            break
        end
    end
    table.sort(list, function(a, b)
        if a.isCurrent ~= b.isCurrent then return a.isCurrent == true end
        if a.playing ~= b.playing then return a.playing > b.playing end
        return a.ping < b.ping
    end)
    SP.list = list
    return list
end

-- // FRIENDS IN THIS GAME (live)
local function spRenderFriends(friends)
    if not SP.friendsHolder or not SP.friendsHolder.Parent then return end
    for _, ch in ipairs(SP.friendsHolder:GetChildren()) do
        if ch:IsA("Frame") or ch:IsA("TextLabel") then ch:Destroy() end
    end
    if #friends == 0 then
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, 0, 0, 14)
        lbl.BackgroundTransparency = 1
        lbl.Text = "No friends in this server."
        lbl.TextColor3 = PM_SUB
        lbl.TextSize = 9
        lbl.Font = Enum.Font.Gotham
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.LayoutOrder = 1
        lbl.ZIndex = 73
        lbl.Parent = SP.friendsHolder
    else
        for i, plr in ipairs(friends) do
            local row = Instance.new("Frame")
            row.Size = UDim2.new(1, 0, 0, 24)
            row.BackgroundColor3 = PM_BG
            row.BackgroundTransparency = 0.35
            row.BorderSizePixel = 0
            row.LayoutOrder = i
            row.ZIndex = 73
            row.Parent = SP.friendsHolder
            spCorner(row, 5)

            local av = Instance.new("ImageLabel")
            av.Size = UDim2.new(0, 18, 0, 18)
            av.Position = UDim2.new(0, 5, 0.5, -9)
            av.BackgroundTransparency = 1
            av.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(plr.UserId) .. "&w=48&h=48"
            av.ZIndex = 74
            av.Parent = row
            spCorner(av, 99)

            local nm = Instance.new("TextLabel")
            nm.Size = UDim2.new(1, -34, 1, 0)
            nm.Position = UDim2.new(0, 30, 0, 0)
            nm.BackgroundTransparency = 1
            nm.Text = string.format("@%s  -  %s", plr.Name, plr.DisplayName)
            nm.TextColor3 = PM_TEXT
            nm.TextSize = 9
            nm.Font = Enum.Font.GothamBold
            nm.TextXAlignment = Enum.TextXAlignment.Left
            nm.TextTruncate = Enum.TextTruncate.AtEnd
            nm.ZIndex = 74
            nm.Parent = row
        end
    end
    if SP.friendsLbl then
        SP.friendsLbl.Text = string.format("FRIENDS IN THIS GAME (%d)", #friends)
    end
end

local function spRefreshFriends()
    if SP.friendsBusy then return end
    SP.friendsBusy = true
    task.spawn(function()
        local friends = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer then
                local ok, isF = pcall(function() return LocalPlayer:IsFriendsWith(plr.UserId) end)
                if ok and isF and plr.Parent then friends[#friends + 1] = plr end
            end
        end
        if not Library._destroyed then
            pcall(spRenderFriends, friends)
        end
        SP.friendsBusy = false
    end)
end

-- // ACTIVE PUBLIC SERVERS rows (S7X list: ID + players + ping + JOIN)
local function spRenderServers(filterText)
    if not SP.listHolder or not SP.listHolder.Parent then return end
    for _, ch in ipairs(SP.listHolder:GetChildren()) do
        if ch:IsA("Frame") or ch:IsA("TextLabel") then ch:Destroy() end
    end
    SP.joinBtns = {}
    local q = string.lower(tostring(filterText or "")):gsub("^%s+", ""):gsub("%s+$", "")
    local count = 0
    local jobId = tostring(game.JobId)
    for index, sv in ipairs(SP.list) do
        if q == "" or string.find(string.lower(sv.id), q, 1, true) then
            count += 1
            local here = sv.id == jobId
            local ping = tonumber(sv.ping) or 50
            local row = Instance.new("Frame")
            row.Size = UDim2.new(1, 0, 0, 46)
            row.BackgroundColor3 = PM_BG
            row.BackgroundTransparency = 0.25
            row.BorderSizePixel = 0
            row.LayoutOrder = index
            row.ZIndex = 73
            row.Parent = SP.listHolder
            spCorner(row, 7)

            local rst = Instance.new("UIStroke")
            rst.Color = here and SP_CYAN or PM_BORDER
            rst.Thickness = 1
            rst.Transparency = here and 0.1 or 0.35
            rst.Parent = row

            local idL = Instance.new("TextLabel")
            idL.Size = UDim2.new(1, -90, 0, 15)
            idL.Position = UDim2.new(0, 8, 0, 6)
            idL.BackgroundTransparency = 1
            idL.Text = "ID: " .. tostring(sv.id)
            idL.TextColor3 = here and SP_CYAN or PM_TEXT
            idL.TextSize = 8
            idL.Font = Enum.Font.Code
            idL.TextXAlignment = Enum.TextXAlignment.Left
            idL.TextTruncate = Enum.TextTruncate.AtEnd
            idL.ZIndex = 74
            idL.Parent = row

            local pingHex = (ping <= 95 and "#00f5c3") or (ping <= 170 and "#ffd147") or "#ff4f6d"
            local stat = Instance.new("TextLabel")
            stat.Size = UDim2.new(1, -90, 0, 15)
            stat.Position = UDim2.new(0, 8, 0, 24)
            stat.BackgroundTransparency = 1
            stat.RichText = true
            stat.Text = string.format(
                "PLAYERS: <font color='#00f5c3'><b>%d/%d</b></font>   -   PING: <font color='%s'><b>%dms</b></font>",
                sv.playing, sv.maxPlayers, pingHex, ping
            )
            stat.TextColor3 = PM_SUB
            stat.TextSize = 9
            stat.Font = Enum.Font.GothamBold
            stat.TextXAlignment = Enum.TextXAlignment.Left
            stat.TextTruncate = Enum.TextTruncate.AtEnd
            stat.ZIndex = 74
            stat.Parent = row

            local joinB = Instance.new("TextButton")
            joinB.Size = UDim2.new(0, 72, 0, 22)
            joinB.Position = UDim2.new(1, -80, 0.5, -11)
            joinB.BackgroundColor3 = here and Color3.fromRGB(22, 42, 38) or spAccent()
            joinB.BorderSizePixel = 0
            joinB.Font = Enum.Font.GothamBold
            joinB.Text = here and "HERE" or "JOIN"
            joinB.TextColor3 = here and SP_CYAN or PM_TEXT
            joinB.TextSize = 8
            joinB.AutoButtonColor = false
            joinB.ZIndex = 74
            joinB.Parent = row
            spCorner(joinB, 5)

            local idJoin = tostring(sv.id)
            joinB.MouseButton1Click:Connect(function()
                if here then
                    Library:Notify("You are already in this server.", 2, "Server Panel", "info")
                    return
                end
                pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, idJoin, LocalPlayer) end)
            end)
            if not here then
                SP.joinBtns[#SP.joinBtns + 1] = joinB
            end
        end
    end
    if count == 0 then
        local empty = Instance.new("TextLabel")
        empty.Size = UDim2.new(1, 0, 0, 18)
        empty.BackgroundTransparency = 1
        empty.Text = "No servers found. Try REFRESH LIST."
        empty.TextColor3 = PM_SUB
        empty.TextSize = 9
        empty.Font = Enum.Font.Gotham
        empty.TextXAlignment = Enum.TextXAlignment.Left
        empty.LayoutOrder = 9999
        empty.ZIndex = 74
        empty.Parent = SP.listHolder
    end
    if SP.serversLbl then
        SP.serversLbl.Text = string.format("ACTIVE PUBLIC SERVERS (%d)", count)
    end
end

-- // Refresh server list (S7X f37)
local function spRefreshServers(notify)
    if SP.loading then return end
    SP.loading = true
    if SP.btnRefresh and SP.btnRefresh.Parent then SP.btnRefresh.Text = "LOADING..." end
    task.spawn(function()
        pcall(spFetchServers)
        pcall(spRenderServers, tostring(SP.filterBox and SP.filterBox.Text or ""))
        if SP.btnRefresh and SP.btnRefresh.Parent then SP.btnRefresh.Text = "REFRESH LIST" end
        SP.loading = false
        if notify and not Library._destroyed then
            Library:Notify(string.format("Loaded %d active server(s).", #SP.list), 3, "Server Panel", "server")
        end
    end)
end

-- // Actions (S7X REJOIN / SERVER HOP / LOWEST PING)
local function spRejoin()
    Library:Notify("Rejoining current server...", 3, "Server Panel", "refresh-cw")
    pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, tostring(game.JobId), LocalPlayer) end)
end

local function spServerHop()
    Library:Notify("Server hopping...", 3, "Server Panel", "globe")
    task.spawn(function()
        if #SP.list <= 1 then pcall(spFetchServers) end
        for _, sv in ipairs(SP.list) do
            if sv.id ~= tostring(game.JobId) and sv.playing < sv.maxPlayers then
                pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, sv.id, LocalPlayer) end)
                return
            end
        end
        pcall(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
    end)
end

local function spLowestPing()
    Library:Notify("Finding lowest ping server...", 3, "Server Panel", "gauge")
    task.spawn(function()
        if #SP.list <= 1 then pcall(spFetchServers) end
        local best
        for _, sv in ipairs(SP.list) do
            if sv.id ~= tostring(game.JobId) and sv.playing < sv.maxPlayers then
                if not best or (tonumber(sv.ping) or 999) < (tonumber(best.ping) or 999) then best = sv end
            end
        end
        if best then
            pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, best.id, LocalPlayer) end)
        else
            Library:Notify("No alternative servers available right now.", 3, "Server Panel", "x-circle")
        end
    end)
end

local function spResize(instant)
    if not SP.frame or not SP.frame.Parent then return end
    local h = SP_HEADER_H
    if SP.open and SP.bodyList then
        h = SP_HEADER_H + 2 + math.min(SP.bodyList.AbsoluteContentSize.Y + 10, SP_MAX_BODY)
    end
    local target = UDim2.new(0, SP_W, 0, h)
    if instant then
        SP.frame.Size = target
    else
        TweenService:Create(SP.frame, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = target }):Play()
    end
end

local function spSetOpen(on, instant)
    SP.open = on and true or false
    if SP.scroll then
        if SP.open then
            SP.scroll.Visible = true
        else
            task.delay(0.24, function()
                if SP.scroll and SP.scroll.Parent and not SP.open then
                    SP.scroll.Visible = false
                end
            end)
        end
    end
    if SP.chevron then
        TweenService:Create(SP.chevron, TweenInfo.new(0.22), { Rotation = SP.open and 90 or -90 }):Play()
    end
    spResize(instant)
end

local function spSetVisible(v)
    SP.visible = v and true or false
    if SP.frame then SP.frame.Visible = SP.visible end
end

local function spCard(order, title, dotColor)
    local card = Instance.new("Frame")
    card.Name = "SP_Card"
    card.Size = UDim2.new(1, 0, 0, 0)
    card.AutomaticSize = Enum.AutomaticSize.Y
    card.BackgroundColor3 = PM_ELEM
    card.BackgroundTransparency = 0.35
    card.BorderSizePixel = 0
    card.LayoutOrder = order
    card.ZIndex = 73
    card.Parent = SP.body
    spCorner(card, 8)

    local cPad = Instance.new("UIPadding")
    cPad.PaddingTop = UDim.new(0, 8)
    cPad.PaddingBottom = UDim.new(0, 8)
    cPad.PaddingLeft = UDim.new(0, 8)
    cPad.PaddingRight = UDim.new(0, 8)
    cPad.Parent = card

    local cList = Instance.new("UIListLayout")
    cList.SortOrder = Enum.SortOrder.LayoutOrder
    cList.Padding = UDim.new(0, 5)
    cList.Parent = card

    local head = Instance.new("Frame")
    head.Size = UDim2.new(1, 0, 0, 14)
    head.BackgroundTransparency = 1
    head.BorderSizePixel = 0
    head.LayoutOrder = 0
    head.ZIndex = 74
    head.Parent = card

    local dot = Instance.new("Frame")
    dot.Size = UDim2.new(0, 6, 0, 6)
    dot.Position = UDim2.new(0, 2, 0.5, -3)
    dot.BackgroundColor3 = dotColor or spAccent()
    dot.BorderSizePixel = 0
    dot.ZIndex = 75
    dot.Parent = head
    spCorner(dot, 99)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -14, 1, 0)
    lbl.Position = UDim2.new(0, 14, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = title
    lbl.TextColor3 = PM_SUB
    lbl.TextSize = 9
    lbl.Font = Enum.Font.GothamBold
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 75
    lbl.Parent = head

    return card, lbl, dot
end

local function buildServerPanel()
    local parent = spParent()
    if not parent then return end

    local frame = Instance.new("Frame")
    frame.Name = "RN_ServerPanel"
    frame.AnchorPoint = Vector2.new(0.5, 0)
    frame.Position = UDim2.new(0.5, -264, 0, 92)
    frame.Size = UDim2.new(0, SP_W, 0, SP_HEADER_H)
    frame.BackgroundColor3 = PM_BG
    frame.BackgroundTransparency = 0.1
    frame.BorderSizePixel = 0
    frame.ClipsDescendants = true
    frame.ZIndex = 70
    frame.Parent = parent
    spCorner(frame, 9)
    SP.frame = frame

    local st = Instance.new("UIStroke")
    st.Color = spAccent()
    st.Thickness = 1.6
    st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    st.Parent = frame
    SP.stroke = st

    local header = Instance.new("TextButton")
    header.Name = "Header"
    header.Size = UDim2.new(1, 0, 0, SP_HEADER_H)
    header.BackgroundTransparency = 1
    header.Text = ""
    header.AutoButtonColor = false
    header.ZIndex = 71
    header.Parent = frame
    SP.header = header

    SP.icon = spIcon(header, "server", UDim2.new(0, 14, 0, 14), UDim2.new(0, 10, 0.5, -7), spAccent())

    local titleLbl = Instance.new("TextLabel")
    titleLbl.Size = UDim2.new(1, -60, 1, 0)
    titleLbl.Position = UDim2.new(0, 30, 0, 0)
    titleLbl.BackgroundTransparency = 1
    titleLbl.Text = "Server Panel"
    titleLbl.TextColor3 = PM_TEXT
    titleLbl.TextSize = 12
    titleLbl.Font = Enum.Font.GothamBold
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    titleLbl.ZIndex = 72
    titleLbl.Parent = header

    local chev = Instance.new("TextLabel")
    chev.Size = UDim2.new(0, 16, 0, 16)
    chev.Position = UDim2.new(1, -24, 0.5, -8)
    chev.BackgroundTransparency = 1
    chev.Text = ">"
    chev.TextColor3 = PM_SUB
    chev.TextSize = 14
    chev.Font = Enum.Font.GothamBold
    chev.Rotation = 90
    chev.ZIndex = 72
    chev.Parent = header
    SP.chevron = chev

    -- Scroll body (S7X scrollingFrame6 equivalent, capped height)
    local scroll = Instance.new("ScrollingFrame")
    scroll.Name = "Scroll"
    scroll.Size = UDim2.new(1, -10, 1, -SP_HEADER_H - 4)
    scroll.Position = UDim2.new(0, 5, 0, SP_HEADER_H + 2)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollingDirection = Enum.ScrollingDirection.Y
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.ScrollBarThickness = 3
    scroll.ScrollBarImageColor3 = PM_BORDER
    scroll.ZIndex = 71
    scroll.Parent = frame
    SP.scroll = scroll

    local body = Instance.new("Frame")
    body.Name = "Body"
    body.Size = UDim2.new(1, -6, 0, 0)
    body.AutomaticSize = Enum.AutomaticSize.Y
    body.BackgroundTransparency = 1
    body.BorderSizePixel = 0
    body.ZIndex = 72
    body.Parent = scroll
    SP.body = body

    local bodyList = Instance.new("UIListLayout")
    bodyList.SortOrder = Enum.SortOrder.LayoutOrder
    bodyList.Padding = UDim.new(0, 6)
    bodyList.Parent = body
    SP.bodyList = bodyList

    local bodyPad = Instance.new("UIPadding")
    bodyPad.PaddingBottom = UDim.new(0, 4)
    bodyPad.Parent = body

    -- ===== CARD 1: CURRENT SERVER =====
    local idCard = spCard(1, "CURRENT SERVER", SP_CYAN)

    local jobRow = Instance.new("Frame")
    jobRow.Size = UDim2.new(1, 0, 0, 20)
    jobRow.BackgroundTransparency = 1
    jobRow.LayoutOrder = 1
    jobRow.ZIndex = 74
    jobRow.Parent = idCard

    local jobIdLbl = Instance.new("TextLabel")
    jobIdLbl.Size = UDim2.new(1, -8, 1, 0)
    jobIdLbl.BackgroundTransparency = 1
    jobIdLbl.Text = "SERVER ID: " .. tostring(game.JobId ~= "" and game.JobId or "Private Instance")
    jobIdLbl.TextColor3 = SP_CYAN
    jobIdLbl.TextSize = 8
    jobIdLbl.Font = Enum.Font.Code
    jobIdLbl.TextXAlignment = Enum.TextXAlignment.Left
    jobIdLbl.TextTruncate = Enum.TextTruncate.AtEnd
    jobIdLbl.ZIndex = 75
    jobIdLbl.Parent = jobRow
    SP.jobIdLbl = jobIdLbl

    local grid = Instance.new("Frame")
    grid.Size = UDim2.new(1, 0, 0, 52)
    grid.BackgroundTransparency = 1
    grid.LayoutOrder = 2
    grid.ZIndex = 74
    grid.Parent = idCard

    local gl = Instance.new("UIGridLayout")
    gl.CellSize = UDim2.new(0.5, -3, 0, 23)
    gl.CellPadding = UDim2.new(0, 6, 0, 6)
    gl.FillDirection = Enum.FillDirection.Horizontal
    gl.HorizontalAlignment = Enum.HorizontalAlignment.Center
    gl.SortOrder = Enum.SortOrder.LayoutOrder
    gl.Parent = grid

    local function spBtn(text, accent)
        local b = Instance.new("TextButton")
        b.BackgroundColor3 = accent and spAccent() or PM_BG
        b.BackgroundTransparency = 0.15
        b.BorderSizePixel = 0
        b.Font = Enum.Font.GothamBold
        b.Text = text
        b.TextColor3 = PM_TEXT
        b.TextSize = 9
        b.AutoButtonColor = false
        b.ZIndex = 75
        b.Parent = grid
        spCorner(b, 6)
        return b
    end

    local bRejoin = spBtn("REJOIN", false)
    local bHop = spBtn("SERVER HOP", false)
    local bPing = spBtn("LOWEST PING", false)
    local bRefresh = spBtn("REFRESH LIST", true)
    SP.btnRefresh = bRefresh

    bRejoin.MouseButton1Click:Connect(spRejoin)
    bHop.MouseButton1Click:Connect(spServerHop)
    bPing.MouseButton1Click:Connect(spLowestPing)
    bRefresh.MouseButton1Click:Connect(function() spRefreshServers(true) end)

    -- ===== CARD 2: FRIENDS IN THIS GAME =====
    local fCard, fLbl = spCard(2, "FRIENDS IN THIS GAME (0)", SP_GREEN)
    SP.friendsLbl = fLbl

    local fHolder = Instance.new("Frame")
    fHolder.Size = UDim2.new(1, 0, 0, 0)
    fHolder.AutomaticSize = Enum.AutomaticSize.Y
    fHolder.BackgroundTransparency = 1
    fHolder.LayoutOrder = 1
    fHolder.ZIndex = 74
    fHolder.Parent = fCard

    local fl = Instance.new("UIListLayout")
    fl.SortOrder = Enum.SortOrder.LayoutOrder
    fl.Padding = UDim.new(0, 4)
    fl.Parent = fHolder
    SP.friendsHolder = fHolder

    -- ===== CARD 3: ACTIVE PUBLIC SERVERS =====
    local sCard, sLbl, sDot = spCard(3, "ACTIVE PUBLIC SERVERS (0)", nil)
    SP.serversLbl = sLbl
    SP.cardDot = sDot

    local filter = Instance.new("TextBox")
    filter.Size = UDim2.new(1, 0, 0, 26)
    filter.BackgroundColor3 = PM_BG
    filter.BackgroundTransparency = 0.15
    filter.BorderSizePixel = 0
    filter.Font = Enum.Font.Gotham
    filter.PlaceholderText = "Filter by JobId or paste JobId + Enter to join..."
    filter.PlaceholderColor3 = PM_SUB
    filter.Text = ""
    filter.TextColor3 = PM_TEXT
    filter.TextSize = 9
    filter.TextXAlignment = Enum.TextXAlignment.Left
    filter.ClearTextOnFocus = false
    filter.LayoutOrder = 1
    filter.ZIndex = 74
    filter.Parent = sCard
    spCorner(filter, 6)

    local fPad = Instance.new("UIPadding")
    fPad.PaddingLeft = UDim.new(0, 8)
    fPad.Parent = filter
    SP.filterBox = filter

    local lHolder = Instance.new("Frame")
    lHolder.Size = UDim2.new(1, 0, 0, 0)
    lHolder.AutomaticSize = Enum.AutomaticSize.Y
    lHolder.BackgroundTransparency = 1
    lHolder.LayoutOrder = 2
    lHolder.ZIndex = 74
    lHolder.Parent = sCard

    local ll = Instance.new("UIListLayout")
    ll.SortOrder = Enum.SortOrder.LayoutOrder
    ll.Padding = UDim.new(0, 5)
    ll.Parent = lHolder
    SP.listHolder = lHolder

    filter:GetPropertyChangedSignal("Text"):Connect(function()
        spRenderServers(filter.Text)
    end)

    filter.FocusLost:Connect(function(enter)
        if not enter then return end
        local txt = tostring(filter.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if #txt >= 24 and string.find(txt, "-", 1, true) then
            Library:Notify("Joining server: " .. txt, 3, "Server Panel", "log-in")
            pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, txt, LocalPlayer) end)
        end
    end)

    bodyList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        if SP.open and frame.Parent then spResize(true) end
    end)

    pcall(function()
        Window:onAccent(function(c)
            if st and st.Parent then st.Color = c end
            if SP.icon and SP.icon.Parent then SP.icon.ImageColor3 = c end
            if bRefresh and bRefresh.Parent then bRefresh.BackgroundColor3 = c end
            if SP.cardDot and SP.cardDot.Parent then SP.cardDot.BackgroundColor3 = c end
            -- recolor JOIN buttons directly (no re-render: accent listeners
            -- fire 10x/s in RGB Rainbow mode, rebuilding rows would lag)
            for _, jb in ipairs(SP.joinBtns or {}) do
                if jb.Parent then jb.BackgroundColor3 = c end
            end
        end)
    end)

    local drag, start, moved = false, nil, 0
    local origX, origY = -264, 92
    header.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            drag = true
            moved = 0
            start = inp.Position
            origX = frame.Position.X.Offset
            origY = frame.Position.Y.Offset
        end
    end)
    trackConn(UserInputService.InputChanged:Connect(function(inp)
        if drag and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            local d = inp.Position - start
            moved = math.max(moved, math.abs(d.X) + math.abs(d.Y))
            frame.Position = UDim2.new(0.5, origX + d.X, 0, origY + d.Y)
        end
    end))
    trackConn(UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            if drag and moved > 6 then
                Library._layout = Library._layout or {}
                Library._layout.ServerPanel = {
                    X = math.floor(frame.Position.X.Offset),
                    Y = math.floor(frame.Position.Y.Offset),
                }
            end
            drag = false
        end
    end))
    header.MouseButton1Click:Connect(function()
        if moved > 6 then return end
        spSetOpen(not SP.open)
    end)

    task.defer(function()
        local L = Library._layout
        if L and L.ServerPanel and frame.Parent then
            frame.Position = UDim2.new(0.5, L.ServerPanel.X or -264, 0, L.ServerPanel.Y or 92)
        end
    end)

    spSetOpen(true, true)
    spSetVisible(true)
    task.defer(function() spResize(true) end)
end

-- Build the panel + start live loops (same pattern as Pad Monitor)
buildServerPanel()

-- S7X refreshes the list when the SERVERS tab is opened - do the same on load
task.delay(1.5, function()
    if Library._destroyed then return end
    spRefreshServers(false)
end)

spRefreshFriends()
trackConn(Players.PlayerAdded:Connect(function()
    task.delay(0.8, function()
        if not Library._destroyed then spRefreshFriends() end
    end)
end))
trackConn(Players.PlayerRemoving:Connect(function()
    task.delay(0.8, function()
        if not Library._destroyed then spRefreshFriends() end
    end)
end))

function Window:SetServerPanelVisible(v) spSetVisible(v) end
function Window:ToggleServerPanel(force)
    spSetVisible((force == nil) and not SP.visible or force)
end
function Window:ResetServerPanelPosition()
    Library._layout = Library._layout or {}
    Library._layout.ServerPanel = nil
    if SP.frame and SP.frame.Parent then
        SP.frame.Position = UDim2.new(0.5, -264, 0, 92)
    end
end

-- === SERVER PANEL EXPORTS ===
RN.SP = SP
RN.spSetVisible = spSetVisible
RN.spSetOpen = spSetOpen
RN.spRefreshServers = spRefreshServers
end

do -- [9]+[10] UI HELPERS + ALL TABS
-- // [9] SLIDER LOCK HELPER
local function setSliderEnabled(flag, enabled, lockText)
    local el = Library._elements and Library._elements[flag]
    if not el or not el.Frame then return end
    local f = el.Frame
    local gate = f:FindFirstChild("RN_Gate")
    if not gate then
        gate = Instance.new("Frame")
        gate.Name = "RN_Gate"
        gate.Size = UDim2.new(1, 0, 1, 0)
        gate.BackgroundColor3 = Color3.fromRGB(8, 8, 10)
        gate.BackgroundTransparency = 0.35
        gate.BorderSizePixel = 0
        gate.ZIndex = 60
        gate.Active = true
        gate.Parent = f
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 8)
        c.Parent = gate
        local lbl = Instance.new("TextLabel")
        lbl.Name = "LockLabel"
        lbl.Size = UDim2.new(1, -12, 1, 0)
        lbl.Position = UDim2.new(0, 6, 0, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = lockText or "LOCKED"
        lbl.TextColor3 = Color3.fromRGB(235, 235, 240)
        lbl.TextTransparency = 0.15
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 11
        lbl.TextXAlignment = Enum.TextXAlignment.Center
        lbl.ZIndex = 61
        lbl.Parent = gate
    end
    local lbl = gate:FindFirstChild("LockLabel")
    if lbl and lockText then lbl.Text = lockText end
    gate.Visible = not enabled
end

local function applyGates()
    setSliderEnabled("MVSD_KillGunBurst",   S.BurstMode, "Enable BURST MODE first")
    setSliderEnabled("MVSD_KillKnifeBurst", S.BurstMode, "Enable BURST MODE first")
    setSliderEnabled("MVSD_LagBatch",       S.BatchMode, "Enable BATCH MODE first")
end

-- // [9b] ACTION ADAPTER
local function showAction(cfg)
    local yes = cfg.ConfirmText or "Apply"
    local no  = cfg.CancelText or "Revert"
    local payload = {
        Title = cfg.Title,
        Content = cfg.Content, Text = cfg.Content, Message = cfg.Content, Desc = cfg.Content,
        Icon = cfg.Icon or "alert-triangle",
        Danger = true,
        ConfirmText = yes, YesText = yes, OkText = yes,
        CancelText = no,  NoText = no,
        OnConfirm = cfg.OnConfirm, OnYes = cfg.OnConfirm, Callback = cfg.OnConfirm,
        OnCancel = cfg.OnCancel,  OnNo = cfg.OnCancel,
        RequireConfirm = true,
    }
    local targets = {
        { o = Library, n = "Action" }, { o = Library, n = "ShowAction" },
        { o = Library, n = "ShowActionConfirm" }, { o = Library, n = "ActionConfirm" },
        { o = Library, n = "Confirm" }, { o = Window, n = "Action" },
        { o = Window, n = "ShowAction" }, { o = Window, n = "ShowActionConfirm" },
        { o = Window, n = "ActionConfirm" }, { o = Window, n = "Confirm" },
    }
    for _, t in ipairs(targets) do
        local fn = t.o and t.o[t.n]
        if type(fn) == "function" then
            if pcall(fn, t.o, payload) then return true end
            if pcall(fn, payload) then return true end
        end
    end
    return false
end

local lastBurstPrompt = 0
local function burstGuard(kind, value, flag, apply)
    apply(value)
    if value <= 20 then return end
    if Library._actionOpen or Library._confirmOpen then return end
    local now = os.clock()
    if now - lastBurstPrompt < 2 then return end
    lastBurstPrompt = now
    local shown = showAction({
        Title = "High Burst Warning",
        Content = string.format(
            "%dx %s burst is above the safe limit (20x).\nThis can cause heavy character delay / rubber-banding and high ping.\n\nApply anyway?",
            value, kind),
        Icon = "alert-triangle",
        ConfirmText = "Apply", CancelText = "Revert",
        OnConfirm = function()
            Library:Notify(value .. "x " .. kind .. " burst applied. Watch your ping!", 4, "Kill All", "flame")
        end,
        OnCancel = function()
            apply(20)
            local el = Library._elements and Library._elements[flag]
            if el and el.Object and el.Object.Set then
                pcall(function() el.Object:Set(20) end)
            end
            Library:Notify("Reverted to 20x (safe limit).", 3, "Kill All", "shield")
        end,
    })
    if not shown then
        Library:Notify("Warning: " .. value .. "x " .. kind .. " burst WILL cause character delay!", 5, "Kill All", "alert-triangle")
    end
end

-- // [9c] INTERFACE VISIBILITY HELPERS
local function findLibGui()
    if Window and Window._gui then return Window._gui end
    local parents = {}
    pcall(function() table.insert(parents, game:GetService("CoreGui")) end)
    pcall(function()
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        if pg then table.insert(parents, pg) end
    end)
    if typeof(gethui) == "function" then
        pcall(function() local h = gethui(); if h then table.insert(parents, h) end end)
    end
    for _, p in ipairs(parents) do
        if p then
            local g = p:FindFirstChild("Ro-NetriumV4") or p:FindFirstChild("ZethHubV5")
            if g then return g end
        end
    end
    return nil
end
local function setNamedVisible(names, v)
    local g = findLibGui()
    if not g then return end
    for _, d in ipairs(g:GetDescendants()) do
        for _, n in ipairs(names) do
            if d.Name == n and d:IsA("GuiObject") then
                pcall(function() d.Visible = v end)
            end
        end
    end
end
local function setKeybindList(v)
    if Window and Window.ToggleKeybindList then
        pcall(function() Window:ToggleKeybindList(v) end)
    else
        setNamedVisible({"KeybindList"}, v)
    end
end
local function setQuickBar(v)
    if Window and Window.SetQuickBarVisible then
        pcall(function() Window:SetQuickBarVisible(v) end)
    else
        setNamedVisible({"QuickBar"}, v)
    end
end
local function setNetStats(v)
    if Window and Window.SetNetStatsBarVisible then
        pcall(function() Window:SetNetStatsBarVisible(v) end)
    else
        setNamedVisible({"NetPerformanceBar", "NetStatsBar", "SidebarNetStats"}, v)
    end
end
-- // [10] UI CONSTRUCTION
local Main = Window:CreateTab("Main", "crosshair")
local Binds = Window:CreateTab("Keybind", "key")

Main:CreateSection("Auto Shoot")
local tAutoShoot = Main:CreateToggle({Name = "Auto Shoot", Icon = "target", Flag = "MVSD_AutoShoot", Default = false,
    Tooltip = "Automatically shoots the nearest enemy while holding a gun",
    Callback = function(v) S.AutoShootEnabled = v end})

local tAutoEquipGun = Main:CreateToggle({
    Name = "Auto Equip Gun", Icon = "package", Flag = "MVSD_AutoEquipGun", Default = false,
    Tooltip = "- Keeps a gun equipped automatically\n- Auto-paused while Kill Knife, Crash All, knife Server Lag is active",
    Callback = function(v)
        RN.AutoEquipGun.Enabled = v
        if v then pcall(RN.equip, "gun") end
        Library:Notify(v and "Auto Equip Gun ON." or "Auto Equip Gun OFF.", 3, "Auto Equip", "package")
    end})

Main:CreateToggle({Name = "Wall Check", Icon = "shield", Flag = "MVSD_WallCheck", Default = true,
    Tooltip = "Only shoot enemies you can actually see",
    Callback = function(v) S.WallCheck = v end})
Main:CreateSlider({Name = "Auto Shoot Cooldown", Icon = "timer", Min = 0.01, Max = 6, Default = 0.1, Step = 0.05, Flag = "MVSD_AutoShootCooldown",
    Format = function(v) return string.format("%.2fs", v) end, Callback = function(v) S.AutoShootCooldown = v end})

Main:CreateSection("Kill All (Ultra Fast)")
local tKillGun = Main:CreateToggle({Name = "Kill All Gun", Icon = "crosshair", Flag = "MVSD_KillGun", Default = false,
    Tooltip = "High-speed shooting, pauses Knife kill",
    Callback = function(v) S.KillGunEnabled = v end})
local tKillKnife = Main:CreateToggle({Name = "Kill All Knife", Icon = "sword", Flag = "MVSD_KillKnife", Default = false,
    Tooltip = "High-speed throwing, auto-paused if Kill Gun is ON",
    Callback = function(v) S.KillKnifeEnabled = v end})
Main:CreateSlider({Name = "Kill Gun Delay", Icon = "timer", Min = 0.01, Max = 0.5, Default = 0.01, Step = 0.01, Flag = "MVSD_KillGunDelay",
    Format = function(v) return string.format("%.2fs", v) end, Callback = function(v) S.KillGunDelay = v end})
Main:CreateSlider({Name = "Kill Knife Delay", Icon = "timer", Min = 0.01, Max = 0.5, Default = 0.01, Step = 0.01, Flag = "MVSD_KillKnifeDelay",
    Format = function(v) return string.format("%.2fs", v) end, Callback = function(v) S.KillKnifeDelay = v end})

Main:CreateToggle({Name = "Burst Mode", Icon = "layers", Flag = "MVSD_BurstMode", Default = false,
    Tooltip = "Unlocks the burst sliders below, OFF = 1 hit per tick",
    Callback = function(v)
        S.BurstMode = v
        applyGates()
        if v then Library:Notify("Burst Mode ON, burst sliders unlocked", 4, "Burst", "layers")
        else Library:Notify("Burst Mode OFF, burst forced to 1x", 3, "Burst", "shield") end
    end})
Main:CreateSlider({Name = "Kill Gun Burst", Icon = "layers", Min = 1, Max = 30, Default = 5, Step = 1, Flag = "MVSD_KillGunBurst",
    Format = function(v) return tostring(v) .. "x" end,
    Callback = function(v) burstGuard("Gun", v, "MVSD_KillGunBurst", function(n) S.KillGunBurst = n end) end})
Main:CreateSlider({Name = "Kill Knife Burst", Icon = "layers", Min = 1, Max = 30, Default = 5, Step = 1, Flag = "MVSD_KillKnifeBurst",
    Format = function(v) return tostring(v) .. "x" end,
    Callback = function(v) burstGuard("Knife", v, "MVSD_KillKnifeBurst", function(n) S.KillKnifeBurst = n end) end})
Main:CreateButton({Name = "Kill All Gun (Once)", Icon = "target",
    Callback = function() RN.killGunPass() Library:Notify("Kill All Gun burst executed.", 3, "Kill All", "crosshair") end})
Main:CreateButton({Name = "Kill All Knife (Once)", Icon = "sword",
    Callback = function() RN.killKnifePass() Library:Notify("Kill All Knife burst executed.", 3, "Kill All", "sword") end})

Main:CreateSection("Kill All Safety (Anti-Cheat Safe)")
local tKillSafety = Main:CreateToggle({Name = "Kill All Safety (Auto)", Icon = "shield-check", Flag = "MVSD_KillSafety", Default = false,
    Tooltip = "Round-start killer, anti-cheat safe:\n- Auto-equips a gun but NEVER shoots while waiting\n- Fires INSTANTLY the moment the round starts (no delay - enemies die before they can move)\n- Fires 3 passes with 1 paced bullet per enemy (4v4 = 4 bullets per pass)\n- Stops after that and re-arms for the next round\nPauses Kill All Gun/Knife + Auto Shoot while active.",
    Callback = function(v)
        S.KillSafetyEnabled = v
        Library:Notify(v and "Kill All Safety ARMED - fires instantly when the round starts." or "Kill All Safety OFF.", 4, "Kill Safety", "shield-check")
    end})
Main:CreateButton({Name = "Kill All Safety (Manual Shot)", Icon = "target",
    Tooltip = "Manual version of Safety: exactly ONE anti-cheat safe pass - 1 paced bullet per enemy (4v4 = 4 bullets).",
    Callback = function()
        task.spawn(function()
            if RN.isKillBusy and RN.isKillBusy() then
                Library:Notify("A kill pass is still running - wait a moment.", 2, "Kill Safety", "alert-triangle")
                return
            end
            RN.killGunPass(1)
            Library:Notify("Safety shot done: 1 bullet per enemy.", 3, "Kill Safety", "crosshair")
        end)
    end})
Main:CreateSlider({Name = "Safety Passes Per Round", Icon = "layers", Min = 1, Max = 10, Default = 3, Step = 1, Flag = "MVSD_KillSafetyPasses",
    Format = function(v) return tostring(v) .. "x per round" end,
    Tooltip = "How many kill-all passes fire per round (each pass = 1 paced bullet per enemy).",
    Callback = function(v) S.KillSafetyPasses = v end})

Main:CreateSection("Kill All Reach (No Distance)")
Main:CreateToggle({Name = "Ignore Lobby / Pad Filter", Icon = "unlock", Flag = "MVSD_KillLobby", Default = true,
    Tooltip = "ON = enemies who teleport to lobby or stand near pads are STILL targeted",
    Callback = function(v)
        S.KillIncludeLobby = v
        Library:Notify(v and "Lobby filter OFF - all enemies targeted." or "Lobby filter ON - match only.", 3, "Kill Reach", "unlock")
    end})
Main:CreateToggle({Name = "No Distance (Spoof Origin)", Icon = "globe", Flag = "MVSD_KillSpoof", Default = true,
    Tooltip = "Sends the shot origin at the target position so the server distance check always passes",
    Callback = function(v)
        S.KillSpoofOrigin = v
        Library:Notify(v and "No-Distance ON (origin spoofed)" or "No-Distance OFF (real origin).", 3, "Kill Reach", "globe")
    end})
Main:CreateSlider({Name = "Kill Max Distance (0 = Unlimited)", Icon = "gauge", Min = 0, Max = 3000, Default = 0, Step = 10, Flag = "MVSD_KillMaxDist",
    Format = function(v) return (v <= 0) and "UNLIMITED" or (tostring(v) .. " studs") end,
    Callback = function(v) S.KillMaxDist = v end})
Main:CreateToggle({Name = "Knife Throw Assist", Icon = "send", Flag = "MVSD_KnifeThrow", Default = true,
    Tooltip = "Fires ThrowStart with a spoofed origin before ThrowHit/Stab so long-range knives register",
    Callback = function(v) S.KnifeThrowAssist = v end})
Main:CreateToggle({Name = "Knife Reach Assist (TP)", Icon = "navigation", Flag = "MVSD_KnifeReach", Default = false,
    Tooltip = "Experimental: briefly hops next to the target then returns. Guarantees knife kills at any range",
    Callback = function(v)
        S.KnifeReachAssist = v
        Library:Notify(v and "Reach Assist ON - expect small camera jumps." or "Reach Assist OFF.", 3, "Kill Reach", "navigation")
    end})
Main:CreateSlider({Name = "Reach Assist Cooldown", Icon = "timer", Min = 0.2, Max = 2, Default = 0.35, Step = 0.05, Flag = "MVSD_KnifeReachCD",
    Format = function(v) return string.format("%.2fs", v) end, Callback = function(v) S.KnifeReachCooldown = v end})
Main:CreateToggle({Name = "Allow Same Team", Icon = "users", Flag = "MVSD_KillAnyTeam", Default = false,
    Tooltip = "ON = also hits players on your own team (use with care)",
    Callback = function(v) S.KillAnyTeam = v end})

-- Player Tab
local Player = Window:CreateTab("Player", "user")
Player:CreateSection("Movement")
local pMove = Player:CreateToggle({Name = "Movement", Icon = "activity", Flag = "MVSD_Movement", Default = false,
    Callback = function(v) M:SetWalkSpeedActive(v) end})
local pWalk = Player:CreateSlider({Name = "Walk Speed", Icon = "gauge", Min = 0, Max = 200, Default = 16, Step = 1, Flag = "MVSD_WalkSpeed",
    Callback = function(v) M:SetWalkSpeed(v) end})
local pMode = Player:CreateDropdown({Name = "Movement Mode", Icon = "list", Options = {"Normal", "CFrame", "SafeWalk"},
    Default = "Normal", Flag = "MVSD_MoveMode", Callback = function(v) S.MovementMode = v end})

Player:CreateSection("Jump")
local pInf = Player:CreateToggle({Name = "Infinite Jump", Icon = "chevron-up", Flag = "MVSD_InfJump", Default = false,
    Callback = function(v) M:SetInfJump(v) end})
local pJumpEn = Player:CreateToggle({Name = "Jump Power", Icon = "chevron-up", Flag = "MVSD_JumpEnable", Default = false,
    Callback = function(v) M:SetJumpPowerActive(v) end})
local pJumpVal = Player:CreateSlider({Name = "Jump Power Value", Icon = "gauge", Min = 50, Max = 1000, Default = 50, Step = 1,
    Flag = "MVSD_JumpPower", Callback = function(v) M:SetJumpPower(v) end})

Player:CreateSection("Character")
local tUnanchor = Player:CreateToggle({Name = "Auto Unanchor Character", Icon = "unlock", Flag = "MVSD_AutoUnanchor", Default = false,
    Tooltip = "Lets you move during the 5-second prep freeze",
    Callback = function(v)
        S.AutoUnanchor = v
        Library:Notify(v and "Auto Unanchor ON." or "Auto Unanchor OFF.", 3, "Character", "unlock")
    end})

Player:CreateSection("Anti AFK")
Player:CreateToggle({Name = "Anti AFK / Idle", Icon = "timer", Flag = "MVSD_AntiAFK", Default = true,
    Tooltip = "Prevents the 20-minute idle kick",
    Callback = function(v)
        S.AntiAFK = v
        Library:Notify(v and "Anti AFK ON." or "Anti AFK OFF.", 3, "Anti AFK", "timer")
    end})

Player:CreateSection("ESP PLAYER")
Player:CreateToggle({Name = "ESP Player", Icon = "eye", Flag = "MVSD_ESP", Default = false,
    Tooltip = "Only shows players in YOUR match (opposite team). Lobby and other matches are filtered out",
    Callback = function(v)
        S.ESPEnabled = v
        RN.ESP.Enabled = v
        if not v then
            RN.espClearAll()
        else
            RN.clearLibraryESP()
            if Library and Library._elements and Library._elements["ESPPlayerToggle"] then
                local el = Library._elements["ESPPlayerToggle"]
                if el and el.Object and el.Object.Set then
                    pcall(function() el.Object:Set(false) end)
                end
            end
        end
    end})
Player:CreateToggle({Name = "ESP Names", Icon = "type", Flag = "MVSD_ESPNames", Default = true,
    Callback = function(v) S.ESPNames = v RN.ESP.Names = v end})
Player:CreateToggle({Name = "ESP Distance", Icon = "gauge", Flag = "MVSD_ESPDistance", Default = true,
    Callback = function(v) S.ESPDistance = v RN.ESP.Distance = v end})
Player:CreateToggle({Name = "ESP Team", Icon = "users", Flag = "MVSD_ESPTeam", Default = true,
        Tooltip = "Show teammates in YOUR match with BLUE highlight",
        Callback = function(v)
                S.ESPTeam = v
                RN.ESP.Team = v
                if not v then
                        -- drop existing blue objects immediately
                        for p, o in pairs(RN.ESP.Objects) do
                                if o.color == RN.ESP_TEAM then RN.espRemove(p) end
                        end
                end
        end})
-- V8: ESP Range now 0 = Unlimited, default 0
Player:CreateSlider({Name = "ESP Range (0 = Unlimited)", Icon = "gauge", Min = 0, Max = 5000, Default = 0, Step = 50, Flag = "MVSD_ESPRange",
    Format = function(v) return (v <= 0) and "UNLIMITED" or (tostring(v) .. " studs") end,
    Callback = function(v) S.ESPRange = v RN.ESP.Range = v end})

-- Two-Way Sync for Movement (V9: store originals to prevent double-wrap on re-execution)
if not AimEnv.RN_MOriginals then
    AimEnv.RN_MOriginals = {}
    AimEnv.RN_MOriginals.SetInfJump = M.SetInfJump
    AimEnv.RN_MOriginals.SetWalkSpeedActive = M.SetWalkSpeedActive
    AimEnv.RN_MOriginals.SetWalkSpeed = M.SetWalkSpeed
    AimEnv.RN_MOriginals.SetJumpPowerActive = M.SetJumpPowerActive
    AimEnv.RN_MOriginals.SetJumpPower = M.SetJumpPower
end

-- Always restore originals first, then wrap once
M.SetInfJump = AimEnv.RN_MOriginals.SetInfJump
M.SetWalkSpeedActive = AimEnv.RN_MOriginals.SetWalkSpeedActive
M.SetWalkSpeed = AimEnv.RN_MOriginals.SetWalkSpeed
M.SetJumpPowerActive = AimEnv.RN_MOriginals.SetJumpPowerActive
M.SetJumpPower = AimEnv.RN_MOriginals.SetJumpPower

local function wrap(name, key)
    local orig = M[name]
    M[name] = function(self, v, ...)
        orig(self, v, ...)
        if AimEnv.RN_Syncing then return end
        AimEnv.RN_Syncing = true
        local tg = AimEnv.RN_SyncTargets or {}
        local obj = tg[key]
        if obj and obj.Set then pcall(obj.Set, obj, v) end
        AimEnv.RN_Syncing = false
    end
end
wrap("SetInfJump", "InfJump")
wrap("SetWalkSpeedActive", "Move")
wrap("SetWalkSpeed", "Walk")
wrap("SetJumpPowerActive", "JumpEn")
wrap("SetJumpPower", "JumpVal")
AimEnv.RN_SyncTargets = { InfJump = pInf, Move = pMove, Walk = pWalk, JumpEn = pJumpEn, JumpVal = pJumpVal }

-- Misc Tab
local Misc = Window:CreateTab("Misc", "skull")

Misc:CreateSection("Crash All")
local tCrashAll = Misc:CreateToggle({Name = "Crash All", Icon = "x-circle", Flag = "MVSD_CrashAll", Default = false,
    Tooltip = "V16 server-check bypass: sends a REAL paced knife sequence per target (ThrowStart -> ThrowHit -> Stab, jittered) instead of the old same-frame flood the server now rate-limits. Pauses Kill All and Auto Shoot.",
    Callback = function(v) S.CrashAllEnabled = v RN.crashReset() end})
Misc:CreateSlider({Name = "Crash All Delay", Icon = "clock", Min = 0.05, Max = 0.3, Default = 0.1, Step = 0.01, Flag = "MVSD_CrashDelay",
    Format = function(v) return string.format("%.2fs", v) end, Callback = function(v) S.CrashAllDelay = v end})
Misc:CreateSlider({Name = "Crash Remote Pace", Icon = "clock", Min = 0.01, Max = 0.15, Default = 0.03, Step = 0.01, Flag = "MVSD_CrashPace",
    Format = function(v) return string.format("%.2fs", v) end,
    Tooltip = "Pause between each knife remote call. Higher = safer against the new server checks, lower = faster.",
    Callback = function(v) S.CrashAllPace = v end})
Misc:CreateToggle({Name = "Crash Notifications", Icon = "bell", Flag = "MVSD_CrashNotify", Default = true,
    Tooltip = "Show live notifications: who is being crashed, hit counts, etc.",
    Callback = function(v)
        S.CrashAllNotify = v
        Library:Notify(v and "Crash notifications ON." or "Crash notifications OFF.", 3, "Crash", "bell")
    end})
Misc:CreateToggle({Name = "Hit ALL Enemies (not just 4)", Icon = "users", Flag = "MVSD_CrashHitAll", Default = true,
    Tooltip = "ON = hit every enemy in the kill phase. OFF = only hit 4 (older behavior - some enemies escape).",
    Callback = function(v)
        S.CrashAllHitAll = v
        Library:Notify(v and "Crash All now hits ALL enemies." or "Crash All now hits 4 enemies.", 3, "Crash", "users")
    end})

Misc:CreateSection("Server Lag")
local tLag = Misc:CreateToggle({Name = "Server Lag", Icon = "wifi", Flag = "MVSD_Lag", Default = false,
    Callback = function(v) S.LagEnabled = v end})
Misc:CreateDropdown({Name = "Select Remote", Icon = "send", Options = {"ThrowHit", "ThrowStart", "ShootGun", "Stab"}, Default = "ThrowHit", Flag = "MVSD_LagRemote", Callback = function(v) S.LagRemote = v end})
Misc:CreateSlider({Name = "Cooldown Send", Icon = "timer", Min = 0.01, Max = 0.5, Default = 0.01, Step = 0.01, Flag = "MVSD_LagDelay",
    Format = function(v) return string.format("%.2fs", v) end, Callback = function(v) S.LagDelay = v end})
Misc:CreateToggle({Name = "Batch Mode", Icon = "layers", Flag = "MVSD_BatchMode", Default = false,
    Tooltip = "Unlocks How Much Send, OFF = 1 remote per tick",
    Callback = function(v)
        S.BatchMode = v
        applyGates()
        if v then Library:Notify("Batch Mode ON - main delay source", 5, "Server Lag", "alert-triangle")
        else Library:Notify("Batch Mode OFF, send forced to 1", 3, "Server Lag", "shield") end
    end})
Misc:CreateSlider({Name = "How Much Send", Icon = "layers", Min = 1, Max = 9999, Default = 25, Step = 1, Flag = "MVSD_LagBatch",
    Format = function(v) return tostring(v) .. "x" end,
    Callback = function(v) S.LagBatch = v
        if v > 100 then
            Library:Notify("Warning: " .. v .. "x send batch is very heavy - expect delay!", 5, "Server Lag", "alert-triangle")
        end
    end})

Misc:CreateSection("Anti Lag")
local tAntiLag = Misc:CreateToggle({Name = "Anti Lag", Icon = "shield", Flag = "MVSD_AntiLag", Default = false,
    Tooltip = "Removes gun-shot VFX spam, BodyMovers / Constraints + heavy unanchored debris. Can be toggled via keybind.",
    Callback = function(v)
        S.AntiLagEnabled = v
        RN.AL.Enabled = v
        if v then
            RN.alReset()
            RN.alInitialSweep()
            Library:Notify("Anti Lag ON.", 3, "Anti Lag", "shield")
        else
            Library:Notify("Anti Lag OFF.", 3, "Anti Lag", "shield")
        end
    end})
Misc:CreateToggle({Name = "Remove Gun FX", Icon = "sparkles", Flag = "MVSD_AntiLagFX", Default = true,
    Callback = function(v) S.AntiLagFX = v RN.AL.RemoveFX = v end})
Misc:CreateToggle({Name = "Mute Spam Sounds", Icon = "bell", Flag = "MVSD_AntiLagSounds", Default = true,
    Callback = function(v) S.AntiLagSounds = v RN.AL.MuteSounds = v end})
Misc:CreateToggle({Name = "Remove BodyMovers / Constraints", Icon = "link", Flag = "MVSD_AntiLagConstraints", Default = true,
    Tooltip = "Destroys spam BodyPosition / BodyVelocity / AlignPosition / etc. that cause physics lag.",
    Callback = function(v)
        S.AntiLagConstraints = v
        RN.AL.RemoveConstraints = v
    end})
Misc:CreateToggle({Name = "Remove Heavy Debris", Icon = "trash-2", Flag = "MVSD_AntiLagHeavy", Default = true,
    Tooltip = "Destroys unanchored debris parts (no character / tool owner) that pile up and lag the client.",
    Callback = function(v)
        S.AntiLagHeavyParts = v
        RN.AL.RemoveHeavyDebris = v
    end})
Misc:CreateSlider({Name = "Anti Lag Limit", Icon = "gauge", Min = 5, Max = 9999, Default = 15, Step = 1, Flag = "MVSD_AntiLagLimit",
    Format = function(v) return tostring(v) .. "/s" end,
    Callback = function(v) S.AntiLagLimit = v RN.AL.MaxObjectsPerSecond = v end})

-- // [10a] SERVER PANEL CONTROLS (from S7X Combat - SERVERS tab)
Misc:CreateSection("Server Panel")
local tServerPanel = Misc:CreateToggle({
    Name = "Show Server Panel", Icon = "server", Flag = "RN_ServerPanelVis", Default = true,
    Tooltip = "Show/hide the floating Server frame (Server ID, Rejoin, Server Hop, Lowest Ping, Friends, Server List)",
    Callback = function(v)
        RN.spSetVisible(v)
        Library:Notify(v and "Server Panel shown." or "Server Panel hidden.", 2, "Server Panel", v and "eye" or "eye-off")
    end})
Misc:CreateButton({Name = "Collapse / Expand Server Panel", Icon = "chevron-down",
    Callback = function()
        RN.spSetOpen(not RN.SP.open)
    end})
Misc:CreateButton({Name = "Reset Server Panel Position", Icon = "navigation",
    Callback = function()
        Window:ResetServerPanelPosition()
        Library:Notify("Server Panel position reset.", 2, "Server Panel", "navigation")
    end})
Misc:CreateButton({Name = "Refresh Server List", Icon = "refresh-cw",
    Tooltip = "Same action as the REFRESH LIST button inside the Server panel",
    Callback = function()
        RN.spRefreshServers(true)
    end})

-- // [10b] AUTO FARM TAB
local Duel = Window:CreateTab("Auto Farm", "swords")

Duel:CreateSection("Live-Pad Monitor Panel")
local tPadMon = Duel:CreateToggle({
    Name = "Show Pad Monitor Panel", Icon = "eye", Flag = "MVSD_PadMonitor", Default = true,
    Tooltip = "Show/hide the floating Live Pad Monitor frame",
    Callback = function(v)
        S.PadMonitorVisible = v
        RN.pmSetVisible(v)
        if v then RN.updatePadMonitor(true) end
        Library:Notify(v and "Pad Monitor shown." or "Pad Monitor hidden.", 2, "Pad Monitor", v and "eye" or "eye-off")
    end})
Duel:CreateSlider({
    Name = "Monitor Refresh Interval", Icon = "timer", Flag = "MVSD_PadMonInterval",
    Min = 0.5, Max = 5, Default = 1, Step = 0.1,
    Format = function(v) return string.format("%.1fs", v) end,
    Callback = function(v) S.PadMonitorInterval = v end})
Duel:CreateButton({Name = "Collapse / Expand Monitor", Icon = "chevron-down",
    Callback = function()
        RN.pmSetOpen(not RN.PadMon.open)
        if RN.PadMon.open then RN.updatePadMonitor(true) end
    end})
Duel:CreateButton({Name = "Reset Monitor Position", Icon = "navigation",
    Callback = function()
        Window:ResetPadMonitorPosition()
        Library:Notify("Pad Monitor position reset.", 2, "Pad Monitor", "navigation")
    end})
Duel:CreateButton({Name = "Force Refresh Detection", Icon = "refresh-cw",
    Tooltip = "Same action as the REFRESH button inside the monitor panel",
    Callback = function()
        RN.forceRefreshPads()
        Library:Notify("Pad detection refreshed", 2, "Pad Monitor", "refresh-cw")
    end})

Duel:CreateSection("Auto Farm Loop 1v1")
RN.farmToggles[2] = Duel:CreateToggle({
    Name = "Loop 1v1 - Section 1 LEFT", Icon = "refresh-cw", Flag = "MVSD_Farm_S1Left", Default = false,
    Tooltip = "Account 1 picks LEFT. Teleports outside then onto the pad, Pauses during duels",
    Callback = function(v) RN.setFarm(2, v) end})
RN.farmToggles[1] = Duel:CreateToggle({
    Name = "Loop 1v1 - Section 1 RIGHT", Icon = "refresh-cw", Flag = "MVSD_Farm_S1Right", Default = false,
    Tooltip = "Account 2 picks RIGHT, Meets the LEFT account and duels automatically.",
    Callback = function(v) RN.setFarm(1, v) end})
RN.farmToggles[3] = Duel:CreateToggle({
    Name = "Loop 1v1 - Section 2 LEFT", Icon = "refresh-cw", Flag = "MVSD_Farm_S2Left", Default = false,
    Tooltip = "Section 2 left pad loop",
    Callback = function(v) RN.setFarm(3, v) end})
RN.farmToggles[4] = Duel:CreateToggle({
    Name = "Loop 1v1 - Section 2 RIGHT", Icon = "refresh-cw", Flag = "MVSD_Farm_S2Right", Default = false,
    Tooltip = "Section 2 right pad loop",
    Callback = function(v) RN.setFarm(4, v) end})

RN.farmStatusPara = Duel:CreateParagraph({ Title = "Farm Status", Content = RN.buildFarmStatus(), Icon = "activity" })

Duel:CreateButton({Name = "Stop All Farm Loops", Icon = "x-circle",
    Callback = function()
        RN.stopAllFarm()
        Library:Notify("All farm loops stopped.", 3, "Duel", "x-circle")
    end})

Duel:CreateSection("Pad Settings")
Duel:CreateToggle({Name = "Instant Teleport (no walk)", Icon = "navigation", Flag = "MVSD_PadTP", Default = true,
    Tooltip = "ON = teleport outside lobby then straight to the pad. OFF = curved walk.",
    Callback = function(v) S.PadTeleportMode = v end})
Duel:CreateToggle({Name = "Skip If Pad Occupied", Icon = "shield", Flag = "MVSD_PadSkip", Default = true,
    Tooltip = "Loop waits if somebody else already stands on your chosen pad",
    Callback = function(v) S.PadSkipOccupied = v end})
Duel:CreateSlider({Name = "Loop Check Interval", Icon = "timer", Min = 0.5, Max = 6, Default = 1.5, Step = 0.1, Flag = "MVSD_FarmInterval",
    Format = function(v) return string.format("%.1fs", v) end,
    Callback = function(v) S.FarmInterval = v end})

Duel:CreateSection("Go to Pad Duels (Manual)")
Duel:CreateButton({Name = "Go To Empty Pad 1v1", Icon = "navigation",
    Tooltip = "Automatically picks a Free pad (never a full one)",
    Callback = function() task.spawn(RN.gotoPadSmart, "1v1") end})
Duel:CreateButton({Name = "Go To Empty Pad 2v2", Icon = "navigation",
    Callback = function() task.spawn(RN.gotoPadSmart, "2v2") end})
Duel:CreateButton({Name = "Go To Empty Pad 3v3", Icon = "navigation",
    Callback = function() task.spawn(RN.gotoPadSmart, "3v3") end})
Duel:CreateButton({Name = "Go To Empty Pad 4v4", Icon = "navigation",
    Callback = function() task.spawn(RN.gotoPadSmart, "4v4") end})
Duel:CreateToggle({
    Name = "Auto Walk to Duel Pads", Icon = "navigation", Flag = "MVSD_AutoWalkPads", Default = false,
    Tooltip = "Automatically walks (noclip, speed 35) to a duel pad that needs 1 more player, then waits there. Re-queues automatically after every duel.",
    Callback = function(v) RN.awSetEnabled(v) end})
Duel:CreateButton({Name = "Stop Walking", Icon = "x-circle",
    Callback = function() RN.RN_Walk.cancel = true Library:Notify("Walk cancelled", 2, "Duel", "x-circle") end})

-- // [10c] MODIFICATION TAB (gun + ability cooldown sliders, from Rivo Hub)
local Mod = Window:CreateTab("Modification", "zap")

Mod:CreateSection("Gun")
Mod:CreateSlider({
    Name = "Gun Cooldown", Icon = "timer", Flag = "MVSD_Mod_GunCD",
    Min = 0, Max = 5, Default = 2.50, Step = 0.01,
    Format = function(v) return string.format("%.2fs", v) end,
    Tooltip = "PENDING until Execute: set the slider, then press Execute Gun Cooldown.\n0.00 = no cooldown (Remove Gun Cooldown).",
    Callback = function(v) RN.modSetGunCD(v) end})
Mod:CreateButton({Name = "Execute Gun Cooldown", Icon = "zap",
    Tooltip = "Runs the Gun Cooldown slider value NOW on every gun you currently have.",
    Callback = function()
        local n = RN.modApplyGunCD()
        Library:Notify(string.format("Gun Cooldown executed: %.2fs (%d gun%s)", RN.MOD.GunCD or 0, n, n == 1 and "" or "s"), 3, "Modification", "zap")
    end})

Mod:CreateSection("Abilities Cooldown")
Mod:CreateSlider({
    Name = "Dash Cooldown", Icon = "timer", Flag = "MVSD_Mod_DashCD",
    Min = 0, Max = 10, Default = 6, Step = 0.01,
    Format = function(v) return string.format("%.2fs", v) end,
    Tooltip = "PENDING until Execute: set the slider, then press Execute Dash Cooldown.\n0.00 = no cooldown.",
    Callback = function(v) RN.modSetAbility("DashCooldown", v) end})
Mod:CreateButton({Name = "Execute Dash Cooldown", Icon = "zap",
    Tooltip = "Runs the Dash Cooldown slider value NOW.",
    Callback = function() RN.modExecAbility("DashCooldown", "Dash") end})
Mod:CreateSlider({
    Name = "Sprint Cooldown", Icon = "timer", Flag = "MVSD_Mod_SprintCD",
    Min = 0, Max = 20, Default = 15, Step = 0.01,
    Format = function(v) return string.format("%.2fs", v) end,
    Tooltip = "PENDING until Execute: set the slider, then press Execute Sprint Cooldown.\n0.00 = no cooldown.",
    Callback = function(v) RN.modSetAbility("SprintCooldown", v) end})
Mod:CreateButton({Name = "Execute Sprint Cooldown", Icon = "zap",
    Tooltip = "Runs the Sprint Cooldown slider value NOW.",
    Callback = function() RN.modExecAbility("SprintCooldown", "Sprint") end})
Mod:CreateSlider({
    Name = "Shroud Cooldown", Icon = "timer", Flag = "MVSD_Mod_ShroudCD",
    Min = 0, Max = 10, Default = 7, Step = 0.01,
    Format = function(v) return string.format("%.2fs", v) end,
    Tooltip = "PENDING until Execute: set the slider, then press Execute Shroud Cooldown.\n0.00 = no cooldown.",
    Callback = function(v) RN.modSetAbility("ShroudCooldown", v) end})
Mod:CreateButton({Name = "Execute Shroud Cooldown", Icon = "zap",
    Tooltip = "Runs the Shroud Cooldown slider value NOW.",
    Callback = function() RN.modExecAbility("ShroudCooldown", "Shroud") end})
Mod:CreateSlider({
    Name = "Soul Reaper Cooldown", Icon = "timer", Flag = "MVSD_Mod_SoulReapCD",
    Min = 0, Max = 7, Default = 4, Step = 0.01,
    Format = function(v) return string.format("%.2fs", v) end,
    Tooltip = "PENDING until Execute: set the slider, then press Execute Soul Reaper Cooldown.\n0.00 = no delay.",
    Callback = function(v) RN.modSetAbility("SoulReapCombatDelay", v) end})
Mod:CreateButton({Name = "Execute Soul Reaper Cooldown", Icon = "zap",
    Tooltip = "Runs the Soul Reaper Cooldown slider value NOW.",
    Callback = function() RN.modExecAbility("SoulReapCombatDelay", "Soul Reaper") end})

-- // [10d] GUIDE TAB (V8 NEW)
-- All info paragraphs organized neatly by section
local Guide = Window:CreateTab("Guide", "book-open")

Guide:CreateSection("Auto Shoot")
Guide:CreateParagraph({Title = "Auto Shoot", Icon = "target",
    Content = "Automatically shoots the nearest enemy while you hold a gun.\nWall Check: ON = only shoot enemies you can actually see (no wallbangs).\nCooldown: delay between each auto-shot. Lower = faster, higher = less lag."})
Guide:CreateParagraph({Title = "Auto Equip Gun", Icon = "package",
    Content = "Keeps a gun equipped automatically.\nAuto-paused while Kill Knife, Crash All, or knife Server Lag is active.\nUseful so you don't accidentally hold a knife when you need to shoot."})

Guide:CreateSection("Kill All")
Guide:CreateParagraph({Title = "Kill All Safety (V16)", Icon = "shield-check",
    Content = "Anti-cheat safe round killer with 2 modes:\n\nTOGGLE (auto): armed = auto-equips a gun but NEVER shoots. When the round starts (match opponents appear) it waits 5s (the game's pre-round delay), then fires 3 passes with 1 paced bullet per enemy (4v4 = 4 bullets per pass), stops, and re-arms for the next round.\n\nBUTTON (manual): the same thing but fired by you - exactly 1 pass, 1 bullet per enemy.\n\nSliders: Safety Start Delay (wait after round start) and Safety Passes Per Round.\nEvery shot is paced using the gun's own Cooldown so the new server checks keep passing."})
Guide:CreateParagraph({Title = "Kill All Gun / Knife", Icon = "crosshair",
    Content = "Kill All Gun: paced shooting of all valid enemies. Pauses Knife kill when active.\nKill All Knife: paced throwing. Auto-paused if Kill Gun is ON.\n\nV16 anti-cheat pacing: bullets are sent one by one (gun Cooldown + small jitter) instead of a same-frame burst, and two passes can never overlap - this fixes 'works for a moment, then can't shoot / no bullets'.\n\nDelay: time between each kill pass.\nBurst Mode: unlocks burst sliders. OFF = 1 hit per tick.\nKill Gun/Knife Burst: how many hits to send per pass (requires Burst Mode ON).\n\nWarning: bursts are now paced, so Burst 10 = 10 paced shots per enemy per pass."})
Guide:CreateParagraph({Title = "Kill All Reach", Icon = "globe",
    Content = "Ignore Lobby / Pad Filter: ON = enemies in lobby or near pads are STILL targeted.\nNo Distance (Spoof Origin): sends the shot origin at the target position so the server distance check always passes.\nKill Max Distance: 0 = UNLIMITED.\nKnife Throw Assist: fires ThrowStart with spoofed origin before ThrowHit/Stab so long-range knives register.\nKnife Reach Assist (TP): briefly hops next to target then returns. Guarantees knife kills at any range.\nAllow Same Team: ON = also hits players on your own team (use with care)."})

Guide:CreateSection("Player / Movement")
Guide:CreateParagraph({Title = "Movement", Icon = "activity",
    Content = "Movement: toggle to enable custom walk speed.\nWalk Speed: 16 = default, higher = faster.\nMovement Mode:\n- Normal: standard Roblox movement\n- CFrame: teleport-based movement (faster, can bypass some anti-cheat)\n- SafeWalk: safer variant"})
Guide:CreateParagraph({Title = "Jump", Icon = "chevron-up",
    Content = "Infinite Jump: jump as many times as you want (even mid-air).\nJump Power: toggle to enable custom jump height.\nJump Power Value: 50 = default, higher = jump higher."})
Guide:CreateParagraph({Title = "Auto Unanchor", Icon = "unlock",
    Content = "Keeps your character unanchored and removes freeze constraints.\nLets you move during the 5s pre-round countdown.\nAlso removes BodyPosition / BodyGyro / AlignPosition / AlignOrientation from your root."})
Guide:CreateParagraph({Title = "Anti AFK", Icon = "timer",
    Content = "Resets the idle timer periodically so the 20-minute AFK kick never triggers.\nKeep ON while idling in lobby or farming."})
Guide:CreateParagraph({Title = "ESP (V8 Match-Only Fix)", Icon = "eye",
    Content = "V8 FIX: ESP now ONLY shows players in YOUR current match.\n\nHow it works:\n- ESP activates only when you are in a match (not in lobby)\n- ESP only shows players on the OPPOSITE team (your match opponents)\n- Lobby players, same-team players, and players in other matches are ALL filtered out\n- ESP objects persist across respawns (stored in a dedicated folder)\n\nESP Range: 0 = UNLIMITED (shows match opponents at any distance)\nESP Names: show player name above their head\nESP Distance: show distance in studs"})

Guide:CreateSection("Misc - Crash All")
Guide:CreateParagraph({Title = "Crash All (V16 Bypass)", Icon = "flame",
    Content = "The game update now rate-limits same-frame remote floods, so the old 105x ThrowStart spam got dropped completely and Crash All did nothing.\n\nV16 method: for every enemy it sends a REAL knife sequence, paced and slightly jittered:\n- ThrowStart (one actual throw toward the target)\n- short wait while the knife is in flight server-side\n- ThrowHit + Stab (hits only for targets we threw at)\n- repeats every cycle (Crash All Delay)\n\nCrash Remote Pace: pause between each remote call - raise it if hits stop registering.\nVelocity zeroed on each enemy root to freeze them mid-air.\nCrash Notifications + Hit ALL Enemies work like before.\n\nPauses Kill All and Auto Shoot while active."})

Guide:CreateSection("Misc - Server Lag")
Guide:CreateParagraph({Title = "Server Lag", Icon = "wifi",
    Content = "Spams a selected remote to lag the server.\nSelect Remote: ThrowHit, ThrowStart, ShootGun, or Stab.\nCooldown Send: delay between each spam tick.\nBatch Mode: unlocks How Much Send. OFF = 1 remote per tick.\nHow Much Send: how many remotes to send per tick (requires Batch Mode ON).\n\nWarning: Above 100x causes heavy character delay. Do not stack high Batch with high Burst Mode."})

Guide:CreateSection("Misc - Anti Lag")
Guide:CreateParagraph({Title = "Anti Lag", Icon = "shield",
    Content = "Removes lag-causing objects from the workspace.\n\nWhat it removes:\n- Gun-shot VFX (particles, trails, beams, fire, smoke)\n- Gun sounds (muzzle, hitmark)\n- Blood splats / decals / textures\n- BodyMovers + Constraints (BodyPosition, AlignPosition, etc.)\n- Heavy unanchored debris with no owner\n- Ragdoll / gib / wound / gore parts\n\nToggles:\n- Remove Gun FX: destroy particle/trail/beam effects\n- Mute Spam Sounds: stop and destroy spam sounds\n- Remove BodyMovers / Constraints: destroy physics lag sources\n- Remove Heavy Debris: destroy unanchored debris parts\n- Anti Lag Limit: max objects to destroy per second (prevents lag from cleanup itself)\n\nCan be toggled via keybind (K) - see the Keybind tab."})

Guide:CreateSection("Auto Farm")
Guide:CreateParagraph({Title = "Pad Monitor Panel", Icon = "grid",
    Content = "A floating panel that shows live pad occupancy for 1v1, 2v2, 3v3, 4v4 duels.\n\nColors:\n- GREEN = Empty pad\n- YELLOW = In use (partially filled)\n- RED = Full\n\nUse << PREV and NEXT >> buttons to switch between pages (1v1/2v2 on page 1, 3v3/4v4 on page 2).\nThe panel is draggable - click and drag the header to move it."})
Guide:CreateParagraph({Title = "Auto Farm Loop 1v1 (2 Accounts)", Icon = "refresh-cw",
    Content = "Automatically teleports to a 1v1 pad and waits for an opponent.\n\nHow to farm with 2 accounts:\n- Account 1: Enable Section 1 Left (or Section 2 Left)\n- Account 2: Enable Section 1 Right (or Section 2 Right)\n- Both accounts will teleport to the same section and duel each other automatically\n\nThe loop pauses while you are in a duel and resumes when you return to lobby.\nSkip If Pad Occupied: waits if somebody else is on your pad.\nLoop Check Interval: how often to check if you need to teleport (lower = faster response)."})
Guide:CreateParagraph({Title = "Auto Walk to Duel Pads", Icon = "navigation",
    Content = "Automatically walks to a duel pad that needs exactly 1 more player.\n\nWalk style: noclip + speed 35, jumps when stuck.\nOnce you are on the pad it waits there. When the duel starts the walker pauses, and after the duel it queues again automatically.\n\nTurn the toggle OFF to stop early - collision and walk speed are restored."})

Guide:CreateSection("Modification")
Guide:CreateParagraph({Title = "Gun & Abilities Cooldown", Icon = "zap",
    Content = "Sliders are PENDING: moving a slider alone does NOTHING.\nFlow: set the slider -> press its EXECUTE button -> the value takes effect.\nExecute Gun Cooldown: applies the cooldown to every gun you hold.\nExecute Dash / Sprint / Shroud / Soul Reaper: writes the value straight into AbilityConfig (join a match first).\nThe last EXECUTED value keeps covering guns / abilities you RN.equip later.\nChanging a slider again after Execute stays PENDING until you press Execute again.\nEverything is restored to normal when the script is destroyed."})

Guide:CreateSection("Emergency")
Guide:CreateParagraph({Title = "Unstuck Round (V15)", Icon = "life-buoy",
    Content = "Fixes the frozen state after very long sessions (can't shoot, can't hold gun/knife, can't move, match HUD stuck after the round ended, players from another match visible).\n\nIt turns every combat feature off and resets your character - the server then respawns you with a clean state, no rejoin needed in most cases.\nIf the freeze persists, use REJOIN in the Server Panel."})

Guide:CreateSection("Keybinds")
Guide:CreateParagraph({Title = "Keybind Reference", Icon = "key",
    Content = "Combat:\n- G = Kill All Gun toggle\n- H = Kill All Knife toggle\n- T = Crash All toggle\n- Y = Auto Shoot toggle\n- V = Auto Equip Gun toggle\n- U = Auto Unanchor toggle\n\nAnti Lag:\n- K = Anti Lag toggle\n\nFarm:\n- F3 = Farm Section 1 Left\n- F4 = Farm Section 1 Right\n- F5 = Farm Section 2 Left\n- F7 = Farm Section 2 Right\n\nInterface:\n- RightShift = Toggle whole UI\n- RightControl = Hide/Show Interface"})

-- // [11] KEYBIND TAB
local function bindNotify(label, state, icon)
    Library:Notify(
        label .. "  " .. (state and "ON" or "OFF"),
        2, "Keybind",
        state and (icon or "check-circle") or "x-circle"
    )
end

Binds:CreateSection("Combat Binds")
Binds:CreateKeybind({Name = "Kill All Gun", Icon = "crosshair", Flag = "Bind_KillGun",
    CurrentKeybind = Enum.KeyCode.G, Tooltip = "Toggle Kill All Gun ON/OFF",
    Callback = function()
        tKillGun:Set(not S.KillGunEnabled)
        bindNotify("Kill All Gun", S.KillGunEnabled, "crosshair")
    end})
Binds:CreateKeybind({Name = "Kill All Knife", Icon = "sword", Flag = "Bind_KillKnife",
    CurrentKeybind = Enum.KeyCode.H, Tooltip = "Toggle Kill All Knife ON/OFF",
    Callback = function()
        tKillKnife:Set(not S.KillKnifeEnabled)
        bindNotify("Kill All Knife", S.KillKnifeEnabled, "sword")
    end})
Binds:CreateKeybind({Name = "Crash All", Icon = "x-circle", Flag = "Bind_CrashAll",
    CurrentKeybind = Enum.KeyCode.T, Tooltip = "Toggle Crash All ON/OFF",
    Callback = function()
        tCrashAll:Set(not S.CrashAllEnabled)
        bindNotify("Crash All", S.CrashAllEnabled, "flame")
    end})
Binds:CreateKeybind({Name = "Auto Shoot", Icon = "target", Flag = "Bind_AutoShoot",
    CurrentKeybind = Enum.KeyCode.Y, Tooltip = "Toggle Auto Shoot ON/OFF",
    Callback = function()
        tAutoShoot:Set(not S.AutoShootEnabled)
        bindNotify("Auto Shoot", S.AutoShootEnabled, "target")
    end})
Binds:CreateKeybind({Name = "Auto Equip Gun", Icon = "package", Flag = "Bind_AutoEquipGun",
    CurrentKeybind = Enum.KeyCode.V, Tooltip = "Toggle Auto Equip Gun ON/OFF",
    Callback = function()
        if tAutoEquipGun then
            tAutoEquipGun:Set(not RN.AutoEquipGun.Enabled)
            bindNotify("Auto Equip Gun", RN.AutoEquipGun.Enabled, "package")
        end
    end})
Binds:CreateKeybind({Name = "Auto Unanchor", Icon = "unlock", Flag = "Bind_Unanchor",
    CurrentKeybind = Enum.KeyCode.U, Tooltip = "Toggle Auto Unanchor Character ON/OFF",
    Callback = function()
        if tUnanchor then
            tUnanchor:Set(not S.AutoUnanchor)
            bindNotify("Auto Unanchor", S.AutoUnanchor, "unlock")
        end
    end})

Binds:CreateSection("Anti Lag Bind")
Binds:CreateKeybind({Name = "Anti Lag Toggle", Icon = "shield", Flag = "Bind_AntiLag",
    CurrentKeybind = Enum.KeyCode.K, Tooltip = "Toggle Anti Lag ON/OFF instantly",
    Callback = function()
        if tAntiLag then
            tAntiLag:Set(not S.AntiLagEnabled)
            bindNotify("Anti Lag", S.AntiLagEnabled, "shield")
        end
    end})

Binds:CreateSection("Farm Binds")
Binds:CreateKeybind({Name = "Farm S1 Left", Icon = "refresh-cw", Flag = "Bind_FarmS1L",
    CurrentKeybind = Enum.KeyCode.F3, Tooltip = "Toggle Farm Loop Section 1 LEFT",
    Callback = function()
        local t = RN.farmToggles[2]
        if t then
            t:Set(not S.FarmEnabled[2])
            bindNotify("Farm S1 Left", S.FarmEnabled[2], "refresh-cw")
        end
    end})
Binds:CreateKeybind({Name = "Farm S1 Right", Icon = "refresh-cw", Flag = "Bind_FarmS1R",
    CurrentKeybind = Enum.KeyCode.F4, Tooltip = "Toggle Farm Loop Section 1 RIGHT",
    Callback = function()
        local t = RN.farmToggles[1]
        if t then
            t:Set(not S.FarmEnabled[1])
            bindNotify("Farm S1 Right", S.FarmEnabled[1], "refresh-cw")
        end
    end})
Binds:CreateKeybind({Name = "Farm S2 Left", Icon = "refresh-cw", Flag = "Bind_FarmS2L",
    CurrentKeybind = Enum.KeyCode.F5, Tooltip = "Toggle Farm Loop Section 2 LEFT",
    Callback = function()
        local t = RN.farmToggles[3]
        if t then
            t:Set(not S.FarmEnabled[3])
            bindNotify("Farm S2 Left", S.FarmEnabled[3], "refresh-cw")
        end
    end})
Binds:CreateKeybind({Name = "Farm S2 Right", Icon = "refresh-cw", Flag = "Bind_FarmS2R",
    CurrentKeybind = Enum.KeyCode.F7, Tooltip = "Toggle Farm Loop Section 2 RIGHT",
    Callback = function()
        local t = RN.farmToggles[4]
        if t then
            t:Set(not S.FarmEnabled[4])
            bindNotify("Farm S2 Right", S.FarmEnabled[4], "refresh-cw")
        end
    end})

Binds:CreateSection("Interface & Visibility")
Binds:CreateKeybind({Name = "Hide/Show Interface", Icon = "eye", Flag = "Bind_ToggleUI",
    CurrentKeybind = Enum.KeyCode.RightControl, Tooltip = "Toggle the whole interface",
    Callback = function() Window:Toggle() end})
Binds:CreateToggle({Name = "Show Keybind List", Icon = "key", Flag = "RN_ShowKeybindList", Default = not IS_MOBILE,
    Callback = function(v) setKeybindList(v) end})
Binds:CreateToggle({Name = "Show Quick Bar 1", Icon = "gauge", Flag = "RN_ShowQuickBar", Default = not IS_MOBILE,
    Callback = function(v) setQuickBar(v) end})
Binds:CreateToggle({Name = "Show Net Performance", Icon = "activity", Flag = "RN_ShowNetStats", Default = not IS_MOBILE,
    Callback = function(v) setNetStats(v) end})
Binds:CreateToggle({Name = "Show Pad Monitor", Icon = "grid", Flag = "RN_ShowPadMonitor", Default = true,
    Callback = function(v)
        S.PadMonitorVisible = v
        RN.pmSetVisible(v)
        if tPadMon then pcall(function() tPadMon:Set(v) end) end
    end})
Binds:CreateToggle({Name = "Show Server Panel", Icon = "server", Flag = "RN_ShowServerPanel", Default = true,
    Callback = function(v)
        RN.spSetVisible(v)
        if tServerPanel then pcall(function() tServerPanel:Set(v) end) end
    end})

-- // [10e] EMERGENCY UNSTUCK (V15)
-- Fixes the frozen state after long sessions: can't shoot / hold gun or
-- knife, can't move, match HUD stuck after the round ended, or players
-- from another match becoming visible. Turns every combat feature off
-- and resets the character so the server respawns us cleanly - no
-- rejoin needed in most cases.
Main:CreateSection("Emergency / Unstuck")
local function emergencyUnstuck()
    -- 1) every combat feature OFF through its UI toggle (callbacks run too)
    local offs = { tAutoShoot, tKillGun, tKillKnife, tKillSafety, tCrashAll, tAutoEquipGun, tUnanchor, tAntiLag, tLag }
    for _, t in ipairs(offs) do
        if t and t.Set then pcall(function() t:Set(false) end) end
    end
    -- direct flags as a safety net
    S.AutoShootEnabled = false
    S.KillGunEnabled = false
    S.KillKnifeEnabled = false
    S.KillSafetyEnabled = false
    S.CrashAllEnabled = false
    S.LagEnabled = false
    S.AutoUnanchor = false
    pcall(function() RN.crashReset() end)
    if RN.AutoEquipGun then RN.AutoEquipGun.Enabled = false end
    pcall(function() RN.awSetEnabled(false) end)
    pcall(function() RN.stopAllFarm() end)
    -- 2) clear leftover visuals
    pcall(function() RN.clearTracers() end)
    -- 3) reset the character -> the server respawns us with clean state
    Library:Notify("Emergency reset sent - wait ~3s for respawn.", 5, "Unstuck", "life-buoy")
    local char = LocalPlayer.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Dead) end) end
        task.wait(0.25)
        char = LocalPlayer.Character
        if char then pcall(function() char:BreakJoints() end) end
    end
    Library:Notify("Still frozen? Use REJOIN in the Server Panel.", 7, "Unstuck", "alert-triangle")
end
Main:CreateButton({Name = "Unstuck Round (Fix Frozen Character)", Icon = "life-buoy",
    Tooltip = "Fixes the freeze that can appear after long sessions:\ncan't shoot / hold gun or knife, can't move, match HUD stuck after the round ended, or players from another match becoming visible.\n\nTurns every combat feature OFF and resets your character so the server respawns you cleanly.\nIf it does not help, REJOIN from the Server Panel.",
    Callback = function() task.spawn(emergencyUnstuck) end})

setKeybindList(not IS_MOBILE)
setQuickBar(not IS_MOBILE)
setNetStats(not IS_MOBILE)
RN.pmSetVisible(true)

task.defer(applyGates)
task.defer(function()
    RN.forceRefreshPads()
end)

end

-- // [12] CLEANUP ON DESTROY
if Window._extraCleanups then
    table.insert(Window._extraCleanups, function()
        RN.stopAllFarm()
        S.KillGunEnabled = false
        S.KillKnifeEnabled = false
        S.KillSafetyEnabled = false
        S.KnifeReachAssist = false
        S.CrashAllEnabled = false
        S.LagEnabled = false
        RN.ESP.Enabled = false
        RN.AutoEquipGun.Enabled = false
        RN.awSetEnabled(false)
        RN.modRestoreAll()
        RN.espClearAll()
        RN.clearTracers()
        pcall(function() if RN.ESP_FOLDER and RN.ESP_FOLDER.Parent then RN.ESP_FOLDER:Destroy() end end)
        pcall(function() if RN.PadMon.frame and RN.PadMon.frame.Parent then RN.PadMon.frame:Destroy() end end)
        pcall(function() if RN.PadMon.ownGui and RN.PadMon.ownGui.Parent then RN.PadMon.ownGui:Destroy() end end)
        pcall(function() if RN.SP.frame and RN.SP.frame.Parent then RN.SP.frame:Destroy() end end)
        pcall(function() if RN.SP.ownGui and RN.SP.ownGui.Parent then RN.SP.ownGui:Destroy() end end)
    end)
end

-- // [13] STARTUP: RESET CHARACTER ONCE
task.spawn(function()
    task.wait(3)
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

Library:Notify("Thank you for using this script!", 6, "Ro-Netrium", "flame")

task.wait(1)
loadstring(game:HttpGet("https://raw.githubusercontent.com/NXC9UVXK/fJoKiecq-LOCALRNET/refs/heads/main/7gTbA5Yy-Silent%20aim.lua"))()
