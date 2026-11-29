local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer

--// LOAD LIBRARY (V5.10.0)
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/NXC9UVXK/LEKz4VKd-BASERNET/refs/heads/main/jyoVHJa8-Library.luau"))()
Library.ToggleKey = Enum.KeyCode.K

--// WINDOW + TAGS
local Window = (Library.SafeCreateWindow or Library.CreateWindow)(Library, {
Title = "Ro-Netrium",
Subtitle = "Powered by Zaycapcay & Zeutron",
Tags = {
{Text = "RNET-A12", Icon = "sparkles", Color = Color3.fromRGB(255, 204, 0), TextColor = Color3.fromRGB(0, 0, 0)},
{Text = "TLK PRISON", Icon = "shield", Color = Color3.fromRGB(46, 230, 110), TextColor = Color3.fromRGB(0, 0, 0)},
},
--// [2] Dashboard bawaan DIMUNCULKAN
InfoTab = true,
InfoTabName = "Dashboard",
--// [3] Theme & Tools BAWAAN aktif (pengganti tab Misc custom)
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

Notify("Maintenance", "Download Assets, Please Wait......", 10, "download")

--// Bypass Anti-cheat (boot)
loadstring(game:HttpGet("https://raw.githubusercontent.com/Uo2iQnNhD/Maintenance/refs/heads/main/poXYYMoY-Bypass.lua"))()
task.wait(1)
loadstring(game:HttpGet("https://raw.githubusercontent.com/c00lhaxOFFICAL/GrayScriptsAntiCheatRemoverV2LITE/refs/heads/main/GrayGrayGray"))()
task.wait(10)
Notify("Maintenance", "Download Assets Successfully!", 5, "check")
task.wait(1)

--// TABS [1] Changelog dihapus, [3] Misc dihapus
local MainTab = Window:CreateTab("Attack", "swords")
local Buff = Window:CreateTab("Buffer & Modifier", "gauge")
local Bypass = Window:CreateTab("Anti Cheat Bypass", "shield-alert")
local Team = Window:CreateTab("Team & Esp", "users")
local Other = Window:CreateTab("Scripts & Teleport", "wrench")
local Target = Window:CreateTab("Target & Player", "crosshair")

--// ==========================================================
--// ATTACK TAB
--// ==========================================================
MainTab:CreateSection("Main Script Toggle")
MainTab:CreateParagraph({Title = "INFORMATION", Icon = "info", Content = "Kill Aura, Stealer Health (V2) & Auto Heal Working Now, Keybind One Hit (F) moved to the target tab"})

--// ---------- KILL AURA V1 (scope terpisah) ----------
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

--// ---------- [4] STEALER HEALTH / KILL AURA V2 (BARU) ----------
--// Stealth mode: FIST only, smart finder (character + backpack),
--// tidak perlu equip. Flag & _G sendiri agar tidak bentrok dgn V1.
local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")
local LocalPlayer       = Players.LocalPlayer

-- //==================================================================
-- // DAFTAR SEMUA TOOL YANG DIDUKUNG
-- //==================================================================
local SUPPORTED_TOOLS = {
    "StopSign"
}

local TOOL_LOOKUP = {}
for _, name in ipairs(SUPPORTED_TOOLS) do
    TOOL_LOOKUP[name:lower()] = true
end
-- //==================================================================
-- // [2] UNIVERSAL KILL AURA (STEALTH MODE v2) — TIDAK DIUBAH
-- //==================================================================

local MAX_DISTANCE   = 14.4
local BASE_CD        = 0.29
local ATTACK_SPEED   = BASE_CD / 1.30
local SMOOTH_OFFSET  = 0.3
local RANDOM_DELAY   = {0.02, 0.08}

_G.UniversalAura = false

local lastAttackTime = 0
local attackCount = 0
local killCount = 0

-- ===== SMART TOOL FINDER =====
local function findAnyWeapon(character)
    if not character then return nil end
    
    for _, child in ipairs(character:GetChildren()) do
        if child:IsA("Tool") or child:IsA("Model") then
            if TOOL_LOOKUP[child.Name:lower()] then
                return child
            end
        end
    end
    
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    if backpack then
        for _, child in ipairs(backpack:GetChildren()) do
            if child:IsA("Tool") then
                if TOOL_LOOKUP[child.Name:lower()] then
                    return child
                end
            end
        end
    end
    
    return nil
end

-- Pre-fetch remote
local CombatEvent = nil
task.spawn(function()
    pcall(function()
        CombatEvent = ReplicatedStorage:WaitForChild("Combat", 10)
    end)
end)

-- ===== MAIN AURA LOOP =====
task.spawn(function()
    while true do
        task.wait(ATTACK_SPEED + math.random(RANDOM_DELAY[1]*100, RANDOM_DELAY[2]*100)/100)
        
        if not _G.UniversalAura then
            continue
        end
        
        local MyChar = LocalPlayer.Character
        local MyWeapon = findAnyWeapon(MyChar)
        local MyHRP = MyChar and MyChar:FindFirstChild("HumanoidRootPart")
        
        if not (MyChar and MyWeapon and MyHRP and CombatEvent) then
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
                            closestTarget = {
                                char = TargetChar,
                                torso = TargetTorso,
                                humanoid = TargetHumanoid,
                                distance = distance
                            }
                        end
                    end
                end
            end
        end
        
        if closestTarget then
            local initialHealth = closestTarget.humanoid.Health
            
            pcall(function()
                local TargetTorso = closestTarget.torso
                
                local randomOffset = Vector3.new(
                    math.random(-10, 10) / 50,
                    0,
                    math.random(-10, 10) / 50
                )
                local attackPos = TargetTorso.Position - (TargetTorso.CFrame.LookVector * SMOOTH_OFFSET) + randomOffset
                local originalCFrame = MyHRP.CFrame
                
                local targetLook = CFrame.new(attackPos, TargetTorso.Position)
                MyHRP.CFrame = originalCFrame:Lerp(targetLook, 1)
                
                CombatEvent:FireServer(MyChar, TargetTorso, MyWeapon)
                
                MyHRP.CFrame = MyHRP.CFrame:Lerp(originalCFrame, 1)
                
                MyHRP.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                MyHRP.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                
                task.delay(0.1, function()
                    if closestTarget.humanoid and closestTarget.humanoid.Health <= 0 
                       and initialHealth > 0 then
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
_G.UniversalAura = Value
Notify("Information alert", Value and "Stealer Health V2: ON" or "Stealer Health V2: OFF", 6, Value and "heart" or "x")
end,
})

--// ---------- AUTO HEAL (scope terpisah) ----------
do
local FoodList = {"Drink", "Doughnut", "Hamburger", "Food", "Subway"}
local AllowedFood = {}
for _, foodName in ipairs(FoodList) do AllowedFood[foodName] = true end
local IsAutoHealing = false

MainTab:CreateToggle({
Name = "Auto Heal (Working)",
Default = false,
Flag = "AutoHeal",
Icon = "activity",
Callback = function(value)
IsAutoHealing = value
Notify("Information alert", value and "Auto Heal: ON" or "Auto Heal: OFF", 5, value and "activity" or "x")
if value then
task.spawn(function()
while IsAutoHealing and not Library._destroyed do
pcall(function()
local char = LocalPlayer.Character
local hum = char and char:FindFirstChildOfClass("Humanoid")
if hum and hum.Health > 0 then
if hum.Health < hum.MaxHealth then
local equippedFood = nil
for _, tool in pairs(char:GetChildren()) do
if tool:IsA("Tool") and AllowedFood[tool.Name] then
equippedFood = tool
break
end
end
if equippedFood then
while IsAutoHealing and equippedFood.Parent == char
and hum.Health < hum.MaxHealth and hum.Health > 0 do
equippedFood:Activate()
task.wait(0.1)
end
else
for _, tool in pairs(LocalPlayer.Backpack:GetChildren()) do
if tool:IsA("Tool") and AllowedFood[tool.Name] then
tool.Parent = char
break
end
end
end
else
for _, tool in pairs(char:GetChildren()) do
if tool:IsA("Tool") and AllowedFood[tool.Name] then
tool.Parent = LocalPlayer.Backpack
end
end
end
end
end)
task.wait(0.1)
end
end)
end
end,
})
end

--// ---------- AUTO DROP FOOD (scope terpisah) ----------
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

--// ---------- NO COOLDOWN TOOL (scope terpisah) ----------
MainTab:CreateSection("Main Script Button")
MainTab:CreateParagraph({Title = "WARNING", Icon = "shield-alert", Content = "Don't Spam Your Tool/Use Auto Click Can Get Benned!"})

do
local selectedScriptOption = "None"
local SCRIPT_URLS = {
["No Cooldown Tool (Fast)"] = "https://pastebin.com/raw/uNaUfZpL",
["No Cooldown Tool (Medium)"] = "https://pastebin.com/raw/Gz3Kzh7v",
["No Cooldown Tool (Low)"] = "https://pastebin.com/raw/UURZKdcb",
}

MainTab:CreateDropdown({
Name = "Select Script",
Options = {"None", "No Cooldown Tool (Fast)", "No Cooldown Tool (Medium)", "No Cooldown Tool (Low)"},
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
Bypass:CreateParagraph({Title = "WARNING", Icon = "shield-alert", Content = "Some Anti Cheats are not bypassed properly so be careful"})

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
Bypass:CreateParagraph({Title = "WARNING", Icon = "info", Content = "if you use Anti TP/Walkspeed script you can't use click tp and other tp"})

--// ---------- ANTI ADMIN / ANTI BAN (scope terpisah) ----------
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
Notify("Notification Alert", "Admin '" .. adminName .. "' terdeteksi! Kicking to avoid ban...", 6, "triangle-alert")
task.wait(2)
LocalPlayer:Kick("Anti-Ban System: Admin (" .. adminName .. ") Detected. Exiting to avoid a ban!")
end

local function CheckAllPlayers()
for _, player in pairs(Players:GetPlayers()) do
if player ~= LocalPlayer then
local isAdmin, name = CheckAdmin(player)
if isAdmin then
KickSelf(name)
return true
end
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
--// PART 2/2 : Buff + Team & ESP + Other + Target + Final
--// TEMPEL TEPAT DI BAWAH PART 1/2, LALU EXECUTE.
--// ==========================================================

--// ==========================================================
--// BUFFER & MODIFIER TAB
--// ==========================================================
Buff:CreateSection("Information/Guide")
Buff:CreateParagraph({Title = "INFORMATION", Icon = "info", Content = "For Walkspeed and Jumppower there are several types of Anti Cheat Bypass (Just Choose One)\n- Cframe & Randomization Method = Recommended!\n- Hookmethod = Not Recommended!"})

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

--// ---------- LEVEL EDITOR (scope terpisah) ----------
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
if object:IsA("IntValue") then
object.Value = math.floor(num)
return true
elseif object:IsA("NumberValue") then
object.Value = num
return true
elseif object:IsA("StringValue") then
object.Value = tostring(num)
return true
end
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
if levelObject then
return trySetValueBase(levelObject, num)
end
local newLevel = Instance.new("IntValue")
newLevel.Name = "Level"
newLevel.Value = math.floor(num)
newLevel.Parent = leaderstats
return true
end

local function setPlayerStat(statName, num)
local object = LocalPlayer:FindFirstChild(statName)
if object and trySetValueBase(object, num) then
return true
end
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

--// ---------- TEAM CHANGER (scope terpisah) ----------
do
local selectedTeamOption = "None"

Team:CreateDropdown({
Name = "Select Team",
Options = {"None", "Fugitive", "Prison", "Police", "Civilian (Client)", "ADMIN (Client)", "Hostage (Client)", "Choosing (Client)"},
Default = "None",
Flag = "TLKPrisonTeamDropdown",
Icon = "users",
Callback = function(option) -- library mengirim STRING
selectedTeamOption = option or "None"
end,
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

--// ---------- ESP PLAYER (scope terpisah + cleanup) ----------
--// [FIX] Flag = TeamESPPlayerToggle (bawaan Tools sudah pakai ESPPlayerToggle)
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
Flag = "TeamESPPlayerToggle", -- [FIX] tidak bentrok dgn ESPPlayerToggle bawaan Tools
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

--// ---------- FACTORY ESP TOOL (1 fungsi = 3 toggle, anti dobel) ----------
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
Name = "ESP Other", Flag = "ESPOtherToggle", Icon = "hammer", -- [FIX] flag dobel dgn ESP Tools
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
Other:CreateParagraph({Title = "INFORMATION", Icon = "info", Content = "All these scripts support this game"})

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
Other:CreateParagraph({Title = "INFORMATION", Icon = "info", Content = "- Ensure your character is on the ground, if you are hovering, you will die due to the anti-cheat fly detection\n- The teleport duration to reach the destination is 7 seconds"})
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
Target:CreateParagraph({Title = "INFORMATION", Icon = "info", Content = "- Choose Your Target (ESP only, does not include teleport)\n- Use teleport to the player to eliminate them\n- Kill Them/Your Target Use Keybind or auto Kill Toggle\n- Refresh Username Target if a new player joins"})
Target:CreateParagraph({Title = "INFORMATION", Icon = "shield", Content = "One Hit Need More Weapons, 3-5 Weapons for One-Hit Kills"})

--// ---------- TARGET ESP (scope terpisah + cleanup) ----------
do
local CurrentTarget = nil
local TargetData = nil
local UpdateConnection = nil
local CharacterConnection = nil
local RemovingConnection = nil

local function clearTargetESP()
if UpdateConnection then UpdateConnection:Disconnect() UpdateConnection = nil end
if CharacterConnection then CharacterConnection:Disconnect() CharacterConnection = nil end
if TargetData then
pcall(function()
if TargetData.billboard then TargetData.billboard:Destroy() end
if TargetData.highlight then TargetData.highlight:Destroy() end
end)
TargetData = nil
end
CurrentTarget = nil
end

local function setupTargetESP(char)
if not char or not CurrentTarget then return end
if Library._destroyed then return end
local head = char:FindFirstChild("Head") or char:WaitForChild("Head", 3)
local hum = char:FindFirstChild("Humanoid") or char:WaitForChild("Humanoid", 3)
local hrp = char:FindFirstChild("HumanoidRootPart") or char:WaitForChild("HumanoidRootPart", 3)
if not head or not hum or not hrp then return end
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
nameLabel.Text = "[Target] " .. CurrentTarget.Name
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

TargetData = {
billboard = billboard, highlight = highlight, hpFill = hpFill,
hpLabel = hpLabel, distanceLabel = distanceLabel, humanoid = hum, hrp = hrp, character = char,
}
end

local function startTargetUpdateLoop()
if UpdateConnection then UpdateConnection:Disconnect() end
UpdateConnection = RunService.RenderStepped:Connect(function()
if Library._destroyed then
if UpdateConnection then UpdateConnection:Disconnect() UpdateConnection = nil end
return
end
if not CurrentTarget or not TargetData then return end
pcall(function()
local hum, hrp = TargetData.humanoid, TargetData.hrp
local fill, hpLabel, distLabel = TargetData.hpFill, TargetData.hpLabel, TargetData.distanceLabel
if not hum or not hum.Parent or not hrp or not hrp.Parent then
clearTargetESP()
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
local myChar = LocalPlayer.Character
local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
if myHRP then
local distance = (myHRP.Position - hrp.Position).Magnitude
distLabel.Text = string.format("[%dm]", math.floor(distance))
if distance < 15 then distLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
elseif distance < 40 then distLabel.TextColor3 = Color3.fromRGB(255, 200, 0)
else distLabel.TextColor3 = Color3.fromRGB(255, 255, 255) end
end
end)
end)
end

local function setTarget(player)
clearTargetESP()
if not player or player == LocalPlayer then return end
CurrentTarget = player
if player.Character then
setupTargetESP(player.Character)
startTargetUpdateLoop()
end
CharacterConnection = player.CharacterAdded:Connect(function(char)
if Library._destroyed then return end
if CurrentTarget == player then
task.wait(0.5)
setupTargetESP(char)
startTargetUpdateLoop()
end
end)
end

RemovingConnection = Players.PlayerRemoving:Connect(function(player)
if Library._destroyed then return end
if CurrentTarget == player then clearTargetESP() end
end)

local function getPlayerNames()
local names = {"None"}
for _, plr in ipairs(Players:GetPlayers()) do
if plr ~= LocalPlayer then table.insert(names, plr.Name) end
end
return names
end

local TargetDropdown = Target:CreateDropdown({
Name = "Select Target",
Options = getPlayerNames(),
Default = "None",
Flag = "TargetDropdownFlag",
Icon = "crosshair",
Callback = function(selectedName) -- library mengirim STRING
if not selectedName or selectedName == "None" then
clearTargetESP()
else
local target = Players:FindFirstChild(selectedName)
if target then setTarget(target) else clearTargetESP() end
end
end,
})

Target:CreateButton({
Name = "Refresh Player List",
Icon = "refresh-cw",
Callback = function()
TargetDropdown:Refresh(getPlayerNames()) -- Refresh 1 argumen
Notify("Notification Alert", "Refresh player name", 5, "refresh-cw")
end,
})

table.insert(Window._extraCleanups, function()
clearTargetESP()
if RemovingConnection then pcall(function() RemovingConnection:Disconnect() end) RemovingConnection = nil end
end)
end

Target:CreateSection("Player menu")
pcall(function() Workspace.FallenPartsDestroyHeight = -50000 end)

--// ---------- ONE HIT (scope terpisah) ----------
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

--// ---------- NOCLIP (scope terpisah + cleanup) ----------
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

--// ==========================================================
--// FINAL
--// ==========================================================
task.wait(5)
Notify("Notification Alert", "Thank you for using this script", 5, "bell")
task.wait(0.1)
Notify("Notification Alert", "This script is still in beta stage so there are many bugs", 5, "megaphone")
