--[[
    lua.lol | HUB (inline loader) + STEAL A SOCCER PLAYER
    - Auto Jump, TP, Doors, Soccer — all embedded as source strings
    - Launch calls loadstring(SRC.id)() — no URLs, no HttpGet
    - Soccer: 5 position slots, speed boost, BodyVelocity fly
    - Floating HUB button re-opens Rayfield after launch
    Mobile + PC. RightShift toggles.
]]

if not game:IsLoaded() then game.Loaded:Wait() end
task.wait(0.25)

local Players   = game:GetService("Players")
local CoreGui   = game:GetService("CoreGui")
local UserInput = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
    or (function() repeat task.wait(0.1) until Players.LocalPlayer; return Players.LocalPlayer end)()

-- ============================================================
-- RAYFIELD
-- ============================================================
local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()

-- ============================================================
-- EMBEDDED SCRIPT SOURCE
-- ============================================================
local SRC = {}

-- ────────────────────────────────────────────────────────────
-- AUTO JUMP + COUNTER  (previous build — unchanged)
-- ────────────────────────────────────────────────────────────
SRC.auto_jump = [===[
if not game:IsLoaded() then game.Loaded:Wait() end
task.wait(0.25)
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer or (function() repeat task.wait(0.1) until Players.LocalPlayer; return Players.LocalPlayer end)()
local repo = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
local ok, Library = pcall(function() return loadstring(game:HttpGet(repo .. "Library.lua"))() end)
if not ok or not Library then warn("[AutoJump] Obsidian failed"); return end
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager  = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

local S = {
    AutoJump = false, RapidMode = true, KillCooldown = false,
    JumpPowerOn = false, JumpPower = 50, LoopInterval = 0.005,
    JumpCount = 0,
}
local activeLoop, loopToken = false, 0
local savedPower = 50
local disabledConns = {}
local counterLabel, counterBoxLabel

local function getChar()
    local c = LocalPlayer.Character
    if not c then return nil end
    return c, c:FindFirstChildOfClass("Humanoid"), c:FindFirstChild("HumanoidRootPart")
end

local function refreshCounter()
    if counterLabel then pcall(function() counterLabel:SetText("Jumps: " .. tostring(S.JumpCount)) end) end
    if counterBoxLabel then pcall(function() counterBoxLabel:SetText(tostring(S.JumpCount)) end) end
end

local function bindCounter(hum)
    if not hum then return end
    hum.StateChanged:Connect(function(_, new)
        if new == Enum.HumanoidStateType.Jumping then
            S.JumpCount = S.JumpCount + 1
            refreshCounter()
        end
    end)
end

local function killCooldown()
    local _, hum = getChar()
    if not hum then return end
    local ok2, conns = pcall(function() return getconnections(hum.StateChanged) end)
    if not ok2 or not conns then return end
    for _, c in ipairs(conns) do
        local iok, info = pcall(function() return getinfo(c.Function) end)
        if iok and info then
            local src = tostring(info.source or ""):lower()
            local name = tostring(info.name or ""):lower()
            if src:find("movement") or name:find("jump") then
                pcall(function() c:Disable() end)
                table.insert(disabledConns, c)
            end
        end
    end
end

local function restoreCooldown()
    for _, c in ipairs(disabledConns) do pcall(function() c:Enable() end) end
    disabledConns = {}
end

local function applyPower()
    if not S.JumpPowerOn then return end
    local _, hum = getChar()
    if not hum then return end
    if not hum.UseJumpPower then hum.UseJumpPower = true end
    hum.JumpPower = S.JumpPower
end

local function startLoop()
    if activeLoop then return end
    activeLoop = true
    loopToken = loopToken + 1
    local myToken = loopToken
    task.spawn(function()
        while activeLoop and myToken == loopToken and S.AutoJump do
            local _, hum = getChar()
            if hum then
                if S.RapidMode then
                    pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
                else
                    local st = hum:GetState()
                    if st == Enum.HumanoidStateType.Running or st == Enum.HumanoidStateType.Landed then
                        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
                    end
                end
                applyPower()
            end
            task.wait(S.LoopInterval)
        end
        activeLoop = false
    end)
end

local function stopLoop()
    activeLoop = false
    loopToken = loopToken + 1
end

local function bindChar(char)
    local hum = char:WaitForChild("Humanoid", 5)
    if not hum then return end
    task.wait(0.3)
    bindCounter(hum)
    if S.JumpPowerOn then
        pcall(function() hum.UseJumpPower = true; hum.JumpPower = S.JumpPower end)
    end
    if S.KillCooldown then pcall(killCooldown) end
    if S.AutoJump then startLoop() end
end

LocalPlayer.CharacterAdded:Connect(bindChar)
if LocalPlayer.Character then pcall(bindChar, LocalPlayer.Character) end

local Window = Library:CreateWindow({
    Title = "lua.lol | Jump", Footer = "universal + counter",
    Icon = "arrow-up", NotifySide = "Right", ShowCustomCursor = true,
    ToggleKeybind = Enum.KeyCode.RightShift, SetMobileButtonSide = "Left",
})
local Tab = Window:AddTab("Jump", "arrow-up")

local gCounter = Tab:AddLeftGroupbox("Counter")
counterLabel = gCounter:AddLabel("Jumps: 0")
gCounter:AddButton({ Text = "Reset Counter", Func = function()
    S.JumpCount = 0
    refreshCounter()
end })

local gMain = Tab:AddLeftGroupbox("Auto Jump")
gMain:AddToggle("aj", { Text = "Enable Auto Jump", Default = false,
    Callback = function(v)
        S.AutoJump = v
        if v then startLoop() else stopLoop() end
    end })
gMain:AddToggle("rm", { Text = "Rapid Mode (no cooldown)", Default = true,
    Callback = function(v) S.RapidMode = v end })
gMain:AddSlider("li", { Text = "Loop Interval", Default = 5, Min = 1, Max = 50, Rounding = 0, Suffix = " ms",
    Callback = function(v) S.LoopInterval = math.max(v, 1) / 1000 end })

local gCD = Tab:AddRightGroupbox("Cooldown")
gCD:AddToggle("kc", { Text = "Kill Jump Cooldown", Default = false,
    Callback = function(v)
        S.KillCooldown = v
        if v then pcall(killCooldown) else pcall(restoreCooldown) end
    end })

local gPow = Tab:AddRightGroupbox("Jump Power")
gPow:AddToggle("po", { Text = "Override Jump Power", Default = false,
    Callback = function(v)
        S.JumpPowerOn = v
        if v then
            local _, hum = getChar()
            if hum then savedPower = hum.JumpPower end
            applyPower()
        else
            local _, hum = getChar()
            if hum then pcall(function() hum.JumpPower = savedPower end) end
        end
    end })
gPow:AddSlider("pv", { Text = "Power", Default = 50, Min = 10, Max = 300, Rounding = 0,
    Callback = function(v) S.JumpPower = v; applyPower() end })

pcall(function()
    local parent
    local okp = pcall(function() parent = gethui() end)
    if not okp or not parent then local ok2, cg = pcall(function() return game:GetService("CoreGui") end); if ok2 then parent = cg end end
    if not parent then parent = LocalPlayer:FindFirstChild("PlayerGui") or LocalPlayer.PlayerGui end
    if not parent then return end
    local gui = Instance.new("ScreenGui")
    gui.Name = "_lol_jump_counter"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999
    local pok = pcall(function() gui.Parent = parent end)
    if not pok then gui.Parent = LocalPlayer.PlayerGui end
    local box = Instance.new("Frame", gui)
    box.Size = UDim2.new(0, 120, 0, 42)
    box.Position = UDim2.new(1, -136, 0, 16)
    box.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
    box.BackgroundTransparency = 0.15
    box.BorderSizePixel = 0
    local c = Instance.new("UICorner", box); c.CornerRadius = UDim.new(0, 8)
    local s = Instance.new("UIStroke", box); s.Color = Color3.fromRGB(120, 90, 240); s.Thickness = 1
    local head = Instance.new("TextLabel", box)
    head.Size = UDim2.new(1, 0, 0, 14); head.Position = UDim2.new(0, 0, 0, 2)
    head.BackgroundTransparency = 1; head.Text = "JUMPS"
    head.Font = Enum.Font.GothamBold; head.TextSize = 10
    head.TextColor3 = Color3.fromRGB(90, 200, 255)
    counterBoxLabel = Instance.new("TextLabel", box)
    counterBoxLabel.Size = UDim2.new(1, 0, 0, 24); counterBoxLabel.Position = UDim2.new(0, 0, 0, 14)
    counterBoxLabel.BackgroundTransparency = 1; counterBoxLabel.Text = "0"
    counterBoxLabel.Font = Enum.Font.GothamBold; counterBoxLabel.TextSize = 20
    counterBoxLabel.TextColor3 = Color3.new(1,1,1)
end)
refreshCounter()

ThemeManager:SetLibrary(Library); SaveManager:SetLibrary(Library)
SaveManager:SetFolder("lua_lol_jump"); ThemeManager:SetFolder("lua_lol_jump")
SaveManager:BuildConfigSection(Tab); ThemeManager:ApplyToTab(Tab)
pcall(function() Library:Notify({ Title = "lua.lol | Jump", Content = "Loaded.", Duration = 3 }) end)
print("[AutoJump] loaded")
]===]

-- ────────────────────────────────────────────────────────────
-- UNIVERSAL TELEPORT  (unchanged)
-- ────────────────────────────────────────────────────────────
SRC.tp = [===[
if not game:IsLoaded() then game.Loaded:Wait() end
task.wait(0.25)
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer or (function() repeat task.wait(0.1) until Players.LocalPlayer; return Players.LocalPlayer end)()
local repo = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
local ok, Library = pcall(function() return loadstring(game:HttpGet(repo .. "Library.lua"))() end)
if not ok or not Library then warn("[TP] Obsidian failed"); return end
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager  = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

local State = { Slots = {nil,nil,nil}, LastTPOrigin = nil, Smooth = true, Duration = 0.6, AnchorDuringTP = true }

local function getRoot()
    local c = LocalPlayer.Character
    if not c then return nil end
    return c:FindFirstChild("HumanoidRootPart"), c:FindFirstChildOfClass("Humanoid")
end
local function describeCF(cf)
    local p = cf.Position
    return string.format("(%.0f, %.0f, %.0f)", p.X, p.Y, p.Z)
end
local function instantTP(target)
    local root = getRoot()
    if not root or not target then return false end
    State.LastTPOrigin = root.CFrame
    root.CFrame = target
    root.AssemblyLinearVelocity = Vector3.zero
    return true
end
local function smoothTP(target, duration)
    local root, hum = getRoot()
    if not root or not target then return false end
    State.LastTPOrigin = root.CFrame
    local startCF = root.CFrame
    local startTime = tick()
    local savedSpeed = hum and hum.WalkSpeed or 16
    local savedStand = hum and hum.PlatformStand or false
    if State.AnchorDuringTP and hum then
        hum.WalkSpeed = 0
        hum.PlatformStand = true
        root.AssemblyLinearVelocity = Vector3.zero
    end
    local done, conn = false, nil
    conn = RunService.Heartbeat:Connect(function()
        if not root or not root.Parent then
            if conn then conn:Disconnect() end
            done = true; return
        end
        local a = math.clamp((tick() - startTime) / duration, 0, 1)
        local t = a * a * (3 - 2 * a)
        root.CFrame = startCF:Lerp(target, t)
        root.AssemblyLinearVelocity = Vector3.zero
        if a >= 1 then
            if conn then conn:Disconnect() end
            done = true
        end
    end)
    local timeout = tick() + duration + 0.5
    while not done and tick() < timeout do task.wait() end
    if conn then pcall(function() conn:Disconnect() end) end
    if State.AnchorDuringTP and hum then
        pcall(function() hum.WalkSpeed = savedSpeed; hum.PlatformStand = savedStand end)
    end
    return true
end
local function doTP(target)
    if not target then Library:Notify({ Title = "TP", Content = "No position saved.", Duration = 3 }); return end
    if State.Smooth and State.Duration > 0.05 then
        task.spawn(function() pcall(smoothTP, target, State.Duration) end)
    else
        pcall(instantTP, target)
    end
end

local Window = Library:CreateWindow({
    Title = "lua.lol | TP", Footer = "universal",
    Icon = "map-pin", NotifySide = "Right", ShowCustomCursor = true,
    ToggleKeybind = Enum.KeyCode.RightShift, SetMobileButtonSide = "Left",
})
local Tab = Window:AddTab("Teleport", "map-pin")

for i = 1, 3 do
    local g = Tab:AddLeftGroupbox("Slot " .. i)
    local statusLabel = g:AddLabel("Empty")
    g:AddButton({ Text = "Save Current Position", Func = function()
        local root = getRoot()
        if not root then Library:Notify({ Title = "Slot " .. i, Content = "No character.", Duration = 3 }); return end
        State.Slots[i] = { cf = root.CFrame }
        pcall(function() statusLabel:SetText("Saved " .. describeCF(root.CFrame)) end)
    end })
    g:AddButton({ Text = "Teleport Here", Func = function()
        local s = State.Slots[i]
        if not s or not s.cf then Library:Notify({ Title = "Slot " .. i, Content = "Empty.", Duration = 3 }); return end
        doTP(s.cf)
    end })
    g:AddButton({ Text = "Clear Slot", Func = function()
        State.Slots[i] = nil
        pcall(function() statusLabel:SetText("Empty") end)
    end })
end

local gBack = Tab:AddRightGroupbox("Undo")
gBack:AddButton({ Text = "Go Back (undo last TP)", Func = function()
    if not State.LastTPOrigin then Library:Notify({ Title = "Back", Content = "Nothing to undo.", Duration = 3 }); return end
    local t = State.LastTPOrigin
    State.LastTPOrigin = nil
    doTP(t)
end })

local gCfg = Tab:AddRightGroupbox("Settings")
gCfg:AddToggle("sm", { Text = "Smooth Teleport", Default = true, Callback = function(v) State.Smooth = v end })
gCfg:AddSlider("sd", { Text = "Duration", Default = 0.6, Min = 0.1, Max = 3, Rounding = 1, Suffix = "s",
    Callback = function(v) State.Duration = v end })
gCfg:AddToggle("anc", { Text = "Lock Movement During TP", Default = true,
    Callback = function(v) State.AnchorDuringTP = v end })

ThemeManager:SetLibrary(Library); SaveManager:SetLibrary(Library)
SaveManager:SetFolder("lua_lol_tp"); ThemeManager:SetFolder("lua_lol_tp")
SaveManager:BuildConfigSection(Tab); ThemeManager:ApplyToTab(Tab)
pcall(function() Library:Notify({ Title = "lua.lol | TP", Content = "Loaded.", Duration = 3 }) end)
print("[TP] loaded")
]===]

-- ────────────────────────────────────────────────────────────
-- DOORS  (empty placeholder — paste source between markers)
-- ────────────────────────────────────────────────────────────
SRC.doors = [===[
-- PASTE DOORS SOURCE HERE
]===]

-- ────────────────────────────────────────────────────────────
-- STEAL A SOCCER PLAYER  (place 103719179160331)
-- Set Position (5 slots) · Speed Boost · Fly
-- ────────────────────────────────────────────────────────────
SRC.soccer = [===[
if not game:IsLoaded() then game.Loaded:Wait() end
task.wait(0.3)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local UserInput = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer or (function() repeat task.wait(0.1) until Players.LocalPlayer; return Players.LocalPlayer end)()
local Camera = Workspace.CurrentCamera

local repo = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
local ok, Library = pcall(function() return loadstring(game:HttpGet(repo .. "Library.lua"))() end)
if not ok or not Library then warn("[Soccer] Obsidian failed"); return end
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager  = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

local C = {
    SpeedOn = false, SpeedValue = 60,
    FlyOn = false, FlySpeed = 50, FlyMode = "Camera",
}
local SavedPositions = {}
local flyBV, flyBG

local function char()
    local c = LocalPlayer.Character
    if not c then return nil end
    return c, c:FindFirstChildOfClass("Humanoid"), c:FindFirstChild("HumanoidRootPart")
end
local function notif(t, c2, d)
    pcall(function() Library:Notify({ Title = t, Content = c2, Duration = d or 3 }) end)
end
local function describeCF(cf)
    local p = cf.Position
    return string.format("(%.0f, %.0f, %.0f)", p.X, p.Y, p.Z)
end

local function startFly()
    local _, hum, root = char()
    if not hum or not root then return end
    if flyBV and flyBV.Parent == root then return end
    flyBV = Instance.new("BodyVelocity")
    flyBV.Name = "_lol_fly"
    flyBV.MaxForce = Vector3.new(1e5, 1e5, 1e5)
    flyBV.Velocity = Vector3.zero
    flyBV.Parent = root
    flyBG = Instance.new("BodyGyro")
    flyBG.Name = "_lol_flygyro"
    flyBG.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
    flyBG.P = 1000
    flyBG.D = 50
    flyBG.CFrame = root.CFrame
    flyBG.Parent = root
    hum.PlatformStand = true
end

local function stopFly()
    if flyBV then pcall(function() flyBV:Destroy() end); flyBV = nil end
    if flyBG then pcall(function() flyBG:Destroy() end); flyBG = nil end
    local _, hum = char()
    if hum then hum.PlatformStand = false end
end

local function updateFly()
    if not C.FlyOn then return end
    local _, hum, root = char()
    if not root then return end
    if not flyBV or flyBV.Parent ~= root then startFly(); return end
    local dir = Vector3.zero
    local moving = hum.MoveDirection.Magnitude > 0
    if C.FlyMode == "Move" then
        if moving then dir = hum.MoveDirection.Unit end
    else
        if moving then dir = Camera.CFrame.LookVector end
    end
    if UserInput:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.yAxis end
    if UserInput:IsKeyDown(Enum.KeyCode.LeftControl) then dir -= Vector3.yAxis end
    if UserInput:IsKeyDown(Enum.KeyCode.E) then dir += Vector3.yAxis end
    if UserInput:IsKeyDown(Enum.KeyCode.Q) then dir -= Vector3.yAxis end
    if dir.Magnitude > 0 then dir = dir.Unit end
    flyBV.Velocity = dir * C.FlySpeed
    if flyBG then flyBG.CFrame = Camera.CFrame end
end

local function tp(cf)
    local _, hum, root = char()
    if not root then notif("TP", "No character."); return end
    root.CFrame = cf + Vector3.new(0, 3, 0)
    if hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Landed) end) end
end

local Window = Library:CreateWindow({
    Title = "lua.lol | Soccer", Footer = "place 103719179160331",
    Icon = "trophy", NotifySide = "Right", ShowCustomCursor = true,
    ToggleKeybind = Enum.KeyCode.RightShift, SetMobileButtonSide = "Left",
})
local TabPos  = Window:AddTab("Position", "map-pin")
local TabMove = Window:AddTab("Movement", "zap")

local gPos = TabPos:AddLeftGroupbox("Set Position")
local posLabels = {}
for i = 1, 5 do
    local lbl
    lbl = gPos:AddLabel("Slot " .. i .. ": empty")
    posLabels[i] = lbl
    gPos:AddButton({ Text = "Save Slot " .. i, Func = function()
        local _, _, root = char()
        if not root then notif("Slot " .. i, "No character."); return end
        SavedPositions[i] = root.CFrame
        pcall(function() lbl:SetText("Slot " .. i .. ": " .. describeCF(root.CFrame)) end)
    end })
    gPos:AddButton({ Text = "Teleport to Slot " .. i, Func = function()
        local cf = SavedPositions[i]
        if not cf then notif("Slot " .. i, "Empty."); return end
        tp(cf)
    end })
    gPos:AddButton({ Text = "Clear Slot " .. i, Func = function()
        SavedPositions[i] = nil
        pcall(function() lbl:SetText("Slot " .. i .. ": empty") end)
    end })
end

local gSpeed = TabMove:AddLeftGroupbox("Speed")
gSpeed:AddToggle("spd_on", { Text = "Speed Boost", Default = false,
    Callback = function(v) C.SpeedOn = v end })
gSpeed:AddSlider("spd_val", { Text = "Speed Value", Default = 60, Min = 16, Max = 200, Rounding = 0, Suffix = " studs",
    Callback = function(v) C.SpeedValue = v end })

local gFly = TabMove:AddRightGroupbox("Fly")
gFly:AddToggle("fly_on", { Text = "Enable Fly", Default = false,
    Tooltip = "BodyVelocity. WASD / joystick, Space/E up, Ctrl/Q down.",
    Callback = function(v)
        C.FlyOn = v
        if v then startFly() else stopFly() end
    end })
gFly:AddSlider("fly_spd", { Text = "Fly Speed", Default = 50, Min = 10, Max = 200, Rounding = 0,
    Callback = function(v) C.FlySpeed = v end })
gFly:AddDropdown("fly_mode", { Text = "Direction", Values = {"Camera", "Move"}, Default = 1, Multi = false,
    Callback = function(v) C.FlyMode = v end })

RunService.Heartbeat:Connect(function()
    local _, hum, root = char()
    if not hum or not root then return end
    if C.SpeedOn then
        hum.WalkSpeed = C.SpeedValue
    elseif hum.WalkSpeed ~= 16 and not C.FlyOn then
        hum.WalkSpeed = 16
    end
    if C.FlyOn then updateFly() end
end)

ThemeManager:SetLibrary(Library); SaveManager:SetLibrary(Library)
SaveManager:SetIgnoreIndexes({})
SaveManager:SetFolder("lua_lol_soccer"); ThemeManager:SetFolder("lua_lol_soccer")
SaveManager:BuildConfigSection(TabPos); ThemeManager:ApplyToTab(TabPos)
pcall(function() Library:Notify({ Title = "lua.lol | Soccer", Content = "Position + Speed + Fly ready.", Duration = 4 }) end)
print("[Soccer] loaded")
]===]

-- ============================================================
-- CATALOG
-- ============================================================
local SCRIPTS = {
    auto_jump = { name = "Auto Jump + Counter", desc = "Rapid jumps, cooldown killer, live counter", source = SRC.auto_jump },
    tp        = { name = "Universal Teleport", desc = "Save positions, smooth TP, undo",           source = SRC.tp },
    doors     = { name = "Doors Full",         desc = "ESP, FOV, Auto Interact, bypasses",         source = SRC.doors },
    soccer    = { name = "Steal A Soccer Player", desc = "Set Position (5 slots), Speed, Fly",     source = SRC.soccer },
}

local Settings = { CloseHubOnLaunch = true, ResetAfterLaunch = false, ForceReload = false }

-- ============================================================
-- WINDOW
-- ============================================================
local Window = Rayfield:CreateWindow({
    Name = "lua.lol | HUB",
    LoadingTitle = "Loading lua.lol hub",
    LoadingSubtitle = "inline loader",
    ConfigurationSaving = { Enabled = false },
    KeySystem = false,
})
Rayfield.ToggleKeybind = Enum.KeyCode.RightShift

-- ============================================================
-- STATE
-- ============================================================
local Selected = {}
local Loaded = {}
local RayfieldGui = nil

local function resolveRayfieldGui()
    if RayfieldGui and RayfieldGui.Parent then return RayfieldGui end
    local function scan(parent)
        if not parent then return nil end
        for _, g in ipairs(parent:GetChildren()) do
            if g:IsA("ScreenGui") and g.Name:lower():find("rayfield") then return g end
        end
        return nil
    end
    local found = scan(CoreGui)
    if found then RayfieldGui = found; return found end
    local okh, hui = pcall(function() return gethui() end)
    if okh and hui then
        found = scan(hui)
        if found then RayfieldGui = found; return found end
    end
    return nil
end
local function hideHub()
    local g = resolveRayfieldGui()
    if g then g.Enabled = false end
end
local function showHub()
    local g = resolveRayfieldGui()
    if g then g.Enabled = true end
end

-- ============================================================
-- LAUNCHER
-- ============================================================
local function launchAll()
    local picked = {}
    for id, entry in pairs(SCRIPTS) do
        if Selected[id] then
            if Loaded[id] and not Settings.ForceReload then
                Rayfield:Notify({
                    Title = "Skipped: " .. entry.name,
                    Content = "Already loaded. Enable Force Reload to run again.",
                    Duration = 5,
                })
            else
                table.insert(picked, { id = id, entry = entry })
            end
        end
    end
    if #picked == 0 then
        Rayfield:Notify({ Title = "Nothing to launch", Content = "Select at least one script.", Duration = 4 })
        return
    end
    if Settings.CloseHubOnLaunch then hideHub() end
    task.spawn(function()
        for _, p in ipairs(picked) do
            local ok, err = pcall(function()
                local fn, loadErr = loadstring(p.entry.source)
                if not fn then error(loadErr) end
                fn()
            end)
            if not ok then
                Rayfield:Notify({
                    Title = "Failed: " .. p.entry.name,
                    Content = tostring(err):sub(1, 140),
                    Duration = 6,
                })
            else
                Loaded[p.id] = true
                task.wait(0.4)
            end
        end
        if Settings.ResetAfterLaunch then
            for id in pairs(Selected) do Selected[id] = false end
        end
    end)
end

-- ============================================================
-- TAB: SCRIPTS
-- ============================================================
local Tab = Window:CreateTab("Scripts", 4483362458)
Tab:CreateSection("Available Scripts")

for id, entry in pairs(SCRIPTS) do
    Tab:CreateToggle({
        Name = entry.name,
        CurrentValue = false,
        Flag = "sel_" .. id,
        Callback = function(v) Selected[id] = v end,
    })
end

Tab:CreateSection("Actions")

Tab:CreateButton({ Name = "Launch Selected", Callback = launchAll })

Tab:CreateButton({
    Name = "Launch + Destroy Hub",
    Callback = function()
        local picked = {}
        for id, entry in pairs(SCRIPTS) do
            if Selected[id] and (not Loaded[id] or Settings.ForceReload) then
                table.insert(picked, entry)
            end
        end
        if #picked == 0 then
            Rayfield:Notify({ Title = "Nothing to launch", Content = "Select at least one.", Duration = 4 })
            return
        end
        Rayfield:Destroy()
        task.wait(0.2)
        for _, entry in ipairs(picked) do
            pcall(function()
                local fn = loadstring(entry.source)
                if fn then fn() end
            end)
            task.wait(0.4)
        end
    end,
})

-- ============================================================
-- TAB: SETTINGS
-- ============================================================
local SettingsTab = Window:CreateTab("Settings", 4483362458)
SettingsTab:CreateSection("Behaviour")
SettingsTab:CreateToggle({ Name = "Close Hub on Launch", CurrentValue = true,
    Flag = "close_on_launch", Callback = function(v) Settings.CloseHubOnLaunch = v end })
SettingsTab:CreateToggle({ Name = "Reset Selections After Launch", CurrentValue = false,
    Flag = "reset_after", Callback = function(v) Settings.ResetAfterLaunch = v end })
SettingsTab:CreateToggle({ Name = "Force Reload (allow re-launch)", CurrentValue = false,
    Flag = "force_reload", Tooltip = "Re-run scripts even if already loaded once",
    Callback = function(v) Settings.ForceReload = v end })
SettingsTab:CreateSection("Rayfield")
SettingsTab:CreateButton({ Name = "Show Hub", Callback = function() showHub() end })
SettingsTab:CreateButton({ Name = "Destroy Hub", Callback = function()
    Rayfield:Destroy()
    if HubButtonGui then HubButtonGui:Destroy() end
end })

-- ============================================================
-- FLOATING HUB BUTTON
-- ============================================================
local HubButtonGui
do
    local parent
    local ok = pcall(function() parent = gethui() end)
    if not ok or not parent then local ok2, cg = pcall(function() return CoreGui end); if ok2 and cg then parent = cg end end
    if not parent then parent = LocalPlayer:FindFirstChild("PlayerGui") or LocalPlayer.PlayerGui end
    if parent then
        HubButtonGui = Instance.new("ScreenGui")
        HubButtonGui.Name = "_lol_hub_button"
        HubButtonGui.ResetOnSpawn = false
        HubButtonGui.IgnoreGuiInset = true
        HubButtonGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        HubButtonGui.DisplayOrder = 1000
        pcall(function() HubButtonGui.Parent = parent end)
        if not HubButtonGui.Parent then HubButtonGui.Parent = LocalPlayer.PlayerGui end

        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, 82, 0, 32)
        btn.Position = UDim2.new(0, 14, 0, 56)
        btn.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
        btn.BackgroundTransparency = 0.15
        btn.Text = "lua.lol"
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 13
        btn.TextColor3 = Color3.fromRGB(90, 200, 255)
        btn.BorderSizePixel = 0
        btn.Parent = HubButtonGui

        local c = Instance.new("UICorner", btn); c.CornerRadius = UDim.new(0, 8)
        local s = Instance.new("UIStroke", btn); s.Color = Color3.fromRGB(120, 90, 240); s.Thickness = 1

        local drag, startIn, startPos
        btn.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
                drag, startIn, startPos = true, inp.Position, btn.Position
                inp.Changed:Connect(function()
                    if inp.UserInputState == Enum.UserInputState.End then drag = false end
                end)
            end
        end)
        UserInput.InputChanged:Connect(function(inp)
            if not drag then return end
            if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseMovement then
                local d = inp.Position - startIn
                btn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end)
        btn.MouseButton1Click:Connect(function()
            local g = resolveRayfieldGui()
            if not g then return end
            g.Enabled = not g.Enabled
        end)
    end
end

-- ============================================================
-- READY
-- ============================================================
Rayfield:Notify({
    Title = "lua.lol HUB",
    Content = "Soccer added. Select → Launch Selected. RightShift toggles hub.",
    Duration = 6,
})
print("[lua.lol|HUB] inline loader ready | soccer added")
