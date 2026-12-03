-- xhazg v57 — project by @xhazg  (boot wrapper: ошибки запуска показываются на экране)
local function bootError(title, msg)
    msg = tostring(msg)
    warn("[XHAZG BOOT] " .. title .. ": " .. msg)
    pcall(function()
        local g = Instance.new("ScreenGui")
        g.Name = "XhazgBoot"
        g.IgnoreGuiInset = true
        g.DisplayOrder = 1000000
        g.ResetOnSpawn = false
        local okp = pcall(function() g.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
        if not okp or not g.Parent then
            g.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
        end
        local f = Instance.new("Frame")
        f.Size = UDim2.new(0.94, 0, 0, 240)
        f.Position = UDim2.new(0.03, 0, 0, 40)
        f.BackgroundColor3 = Color3.fromRGB(22, 8, 8)
        f.BorderSizePixel = 0
        f.Parent = g
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 10)
        c.Parent = f
        local t = Instance.new("TextLabel")
        t.Size = UDim2.new(1, -16, 0, 22)
        t.Position = UDim2.fromOffset(8, 6)
        t.BackgroundTransparency = 1
        t.Text = "xhazg: " .. title
        t.TextColor3 = Color3.fromRGB(255, 110, 110)
        t.Font = Enum.Font.GothamBold
        t.TextSize = 15
        t.TextXAlignment = Enum.TextXAlignment.Left
        t.Parent = f
        local m = Instance.new("TextLabel")
        m.Size = UDim2.new(1, -16, 1, -84)
        m.Position = UDim2.fromOffset(8, 30)
        m.BackgroundTransparency = 1
        m.Text = msg:sub(1, 700)
        m.TextColor3 = Color3.fromRGB(235, 235, 235)
        m.Font = Enum.Font.Code
        m.TextSize = 12
        m.TextWrapped = true
        m.TextXAlignment = Enum.TextXAlignment.Left
        m.TextYAlignment = Enum.TextYAlignment.Top
        m.Parent = f
        local function btn(txt, x, cb)
            local b = Instance.new("TextButton")
            b.Size = UDim2.fromOffset(110, 34)
            b.Position = UDim2.new(0, x, 1, -42)
            b.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
            b.TextColor3 = Color3.fromRGB(255, 255, 255)
            b.Font = Enum.Font.GothamBold
            b.TextSize = 13
            b.Text = txt
            b.BorderSizePixel = 0
            b.Parent = f
            local bc = Instance.new("UICorner")
            bc.CornerRadius = UDim.new(0, 8)
            bc.Parent = b
            b.Activated:Connect(cb)
        end
        btn("COPY", 8, function()
            local clip = setclipboard or toclipboard
            if clip then pcall(clip, title .. ": " .. msg) end
        end)
        btn("CLOSE", 126, function() g:Destroy() end)
    end)
end

if not loadstring then
    bootError("нет loadstring", "этот executor не поддерживает loadstring")
    return
end

local SRC = [==[
-- xhazg v57 — project by @xhazg
local VERSION, AUTHOR = "v57", "@xhazg"
local genv = (getgenv and getgenv()) or _G
if genv.XhazgUnload then pcall(genv.XhazgUnload) end
genv.XhazgStore = genv.XhazgStore or {}
if not game:IsLoaded() then game.Loaded:Wait() end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local VU = game:GetService("VirtualUser")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")
local TeleportService = game:GetService("TeleportService")
local MarketplaceService = game:GetService("MarketplaceService")
local HttpService = game:GetService("HttpService")
local lp = Players.LocalPlayer
while not lp do task.wait(0.1); lp = Players.LocalPlayer end
local START = os.clock()

local DEAD = false
local conns = {}
local function track(c)
    if DEAD then pcall(function() c:Disconnect() end) return c end
    conns[#conns + 1] = c
    return c
end

print("[XHAZG] " .. VERSION .. " loading")

-- ===== общий namespace (лимит 200 локалок на функцию в Luau) =====
local X = {cleanups = {}, pingMs = 0, fps = 60, target = nil, targetClock = 0, kills = 0, streak = 0, lastKill = 0}
local ERR = {log = {}, seen = {}, count = 0}
local notify
local function onUnload(fn) X.cleanups[#X.cleanups + 1] = fn end

local function logErr(tag, e)
    ERR.count = ERR.count + 1
    local msg = tostring(e)
    local key = tag .. "|" .. msg
    ERR.seen[key] = (ERR.seen[key] or 0) + 1
    if ERR.seen[key] == 1 then
        ERR.log[#ERR.log + 1] = string.format("[%s] %s: %s", os.date("%H:%M:%S"), tag, (msg:gsub("\n", " ")):sub(1, 150))
        if #ERR.log > 40 then table.remove(ERR.log, 1) end
        warn("[XHAZG][ERR] " .. tag .. ": " .. msg)
        if notify then notify("Ошибка: " .. tag, 3) end
    end
end

local function loop(name, interval, fn)
    task.spawn(function()
        while not DEAD do
            local ok, e = pcall(fn)
            if not ok then logErr(name, e); task.wait(1) end
            task.wait(interval)
        end
    end)
end

local function bind(signal, name, fn)
    return track(signal:Connect(function(...)
        local ok, e = pcall(fn, ...)
        if not ok then logErr(name, e) end
    end))
end

local EXE = {
    fps = setfpscap or set_fps_cap or (syn and syn.set_fps_cap),
    clip = setclipboard or toclipboard or (syn and syn.write_clipboard),
    name = "unknown",
    fs = (writefile and readfile and isfile) and true or false,
    dir = "xhazg",
}
pcall(function() if identifyexecutor then EXE.name = tostring((identifyexecutor())) end end)
pcall(function() if EXE.fs and makefolder and isfolder and not isfolder(EXE.dir) then makefolder(EXE.dir) end end)

local function mk(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end
local function corner(o, r) return mk("UICorner", {CornerRadius = r}, o) end

-- ===== PALETTE =====
local C = {
    bg = Color3.fromRGB(10, 10, 10), panel = Color3.fromRGB(22, 22, 22),
    row = Color3.fromRGB(28, 28, 28), btn = Color3.fromRGB(42, 42, 42),
    off = Color3.fromRGB(60, 60, 60), on = Color3.fromRGB(240, 240, 240),
    text = Color3.fromRGB(235, 235, 235), sub = Color3.fromRGB(150, 150, 150),
    black = Color3.fromRGB(0, 0, 0), white = Color3.fromRGB(255, 255, 255),
}
X.THEME_NAMES = {"Белая", "Красная", "Розовая", "Фиолетовая", "Голубая", "Зелёная"}
X.THEME_COLORS = {
    Color3.fromRGB(240, 240, 240), Color3.fromRGB(255, 95, 95), Color3.fromRGB(255, 130, 195),
    Color3.fromRGB(175, 120, 255), Color3.fromRGB(100, 205, 255), Color3.fromRGB(110, 230, 140),
}
local themed = {}
local function themeReg(obj, prop)
    themed[#themed + 1] = {obj, prop}
    obj[prop] = C.on
end

-- ===== STATE =====
local S = {
    killaura = false, ka2 = false, ka3 = false, aim = true, silentAim = false, teamCheck = false, friendsSafe = true,
    hitbox = true, hitboxSize = 2, crits = false, noDelay = false, reach = 9.6, mode = 1,
    kaPrio = 0, atkMethod = 0, maxCps = 10, targetHud = true, targetMark = true,
    totem = false, totemMode = 1, totemReturn = true, apple = false, autoHeal = false, autoArmor = false,
    totemThreshold = 2, appleThreshold = 12,
    halo = true, headStyle = 1, footRing = true, orbit = false, spawnAnim = true, accent = 0, hitFx = 0,
    nametag = true, esp = false, chams = false, tracers = false, dmgNumbers = true, visRange = 150,
    hitMarker = true, killFx = true, crosshair = false, radar = false, radarRange = 120,
    watermark = true, trail = false, jumpCircle = true, fovOn = false, fov = 90, zoom = false,
    noFog = false, timeOn = false, clockTime = 14, fullbright = false,
    speedOn = false, walkSpeed = 16, autoJump = false, bunnyHop = false, infJump = false,
    fly = false, flySpeed = 50, noClip = false, antiVoid = false, antiKb = false, antiAfk = true,
    infItems = false,
    fpsCap = 5, fpsBoost = false, pingGuard = true, pingLimit = 400, pingIdx = 2,
    notify = true, perfHud = false, autoSave = true, theme = 0, uiScale = 70, profile = 0,
    btnPearl = false, btnApple = false, btnSword = false, btnWeb = false, btnTotem = false,
    btnKA = false, btnKA2 = false, btnKA3 = false, btnJump = false, btnEsp = false, btnFly = false,
}
local DEFAULTS = {}
for k, v in pairs(S) do DEFAULTS[k] = v end

local binds = {panel = "RightShift", killaura = "K", ka2 = "L", ka3 = "J", totem = "T", apple = "Y", halo = "H", fly = "F"}
X.DEFAULT_BINDS = {}
for k, v in pairs(binds) do X.DEFAULT_BINDS[k] = v end
X.BIND_ORDER = {"panel", "killaura", "ka2", "ka3", "totem", "apple", "halo", "fly"}
X.BIND_NAMES = {panel = "Открыть/закрыть панель", killaura = "Killaura v1", ka2 = "Killaura v2",
    ka3 = "Killaura v3 (classic)", totem = "Auto Totem", apple = "Auto Apple", halo = "Halo / шляпа", fly = "Fly"}

X.modes = {
    [0] = {speed = 0.67, hits = 1, reach = 9.6},
    [1] = {speed = 1.6,  hits = 1, reach = 12},
    [2] = {speed = 2.5,  hits = 3, reach = 16},
}
X.ACCENT_NAMES = {"Белый", "Красный", "Розовый", "Фиолетовый", "Голубой", "Радуга"}
X.ACCENT_COLORS = {
    Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 70, 70), Color3.fromRGB(255, 120, 190),
    Color3.fromRGB(170, 110, 255), Color3.fromRGB(90, 200, 255),
}
local function accent()
    if S.accent == 5 then return Color3.fromHSV((os.clock() * 0.25) % 1, 0.75, 1) end
    return X.ACCENT_COLORS[S.accent + 1] or C.white
end
X.FPS_NAMES = {"30", "60", "90", "120", "240", "Unlock"}
X.FPS_VALUES = {30, 60, 90, 120, 240, 999}
X.PING_VALUES = {200, 300, 400, 600, 1000}
X.PING_NAMES = {"200 ms", "300 ms", "400 ms", "600 ms", "1000 ms"}
X.pingBad = function() return S.pingGuard and X.pingMs > S.pingLimit end

loop("ping", 0.25, function()
    X.pingMs = tonumber(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) or 0
end)
bind(RunService.RenderStepped, "fps", function(dt)
    X.fps = X.fps + (1 / math.max(dt, 1e-4) - X.fps) * 0.1
end)

-- ===== GUI base =====
local sg, scale
do
    local parent
    pcall(function() parent = (gethui and gethui()) or game:GetService("CoreGui") end)
    if not parent then parent = lp:WaitForChild("PlayerGui") end
    local function cleanOld(container)
        pcall(function()
            for _, g in ipairs(container:GetChildren()) do
                if g:IsA("ScreenGui") and (g.Name == "XhazgVertex" or g.Name == "XhazgPanel") then g:Destroy() end
            end
        end)
    end
    cleanOld(parent)
    cleanOld(game:GetService("CoreGui"))
    pcall(function() cleanOld(lp:WaitForChild("PlayerGui")) end)
    pcall(function()
        for _, n in ipairs({"XhazgHalos", "XhazgVis"}) do
            local old = workspace:FindFirstChild(n)
            if old then old:Destroy() end
        end
    end)
    sg = mk("ScreenGui", {Name = "XhazgPanel", IgnoreGuiInset = true, DisplayOrder = 999,
        ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling})
    local okParent = pcall(function() sg.Parent = parent end)
    if not okParent or not sg.Parent then sg.Parent = lp:WaitForChild("PlayerGui") end
    scale = mk("UIScale", {Scale = S.uiScale / 100}, sg)
end

local function onClick(gui, cb)
    local fired = false
    local function fire()
        if DEAD or fired then return end
        fired = true
        task.delay(0.15, function() fired = false end)
        local ok, e = pcall(cb)
        if not ok then logErr("ui", e) end
    end
    pcall(function() track(gui.Activated:Connect(fire)) end)
    pcall(function() track(gui.MouseButton1Click:Connect(fire)) end)
end

local function makeDrag(handle, target, onTap)
    local dragging, dragInput, dragStart, startPos, moved = false, nil, nil, nil, false
    track(handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging, moved = true, false
            dragStart, startPos = input.Position, target.Position
            local c
            c = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    c:Disconnect()
                    dragging = false
                    if not moved and onTap and not DEAD then
                        local ok, e = pcall(onTap)
                        if not ok then logErr("tap", e) end
                    end
                end
            end)
        end
    end))
    track(handle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end))
    track(UIS.InputChanged:Connect(function(input)
        if dragging and input == dragInput then
            local d = (input.Position - dragStart) / scale.Scale
            if not moved and (math.abs(d.X) > 6 or math.abs(d.Y) > 6) then moved = true end
            if moved then
                target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
                    startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end
    end))
end

-- ===== уведомления =====
do
    local holder = mk("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 50),
        Size = UDim2.fromOffset(250, 260), BackgroundTransparency = 1, ZIndex = 120}, sg)
    mk("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder,
        HorizontalAlignment = Enum.HorizontalAlignment.Right}, holder)
    local n = 0
    notify = function(text, dur)
        if DEAD or not S.notify then return end
        dur = dur or 2.2
        n = n + 1
        local kids = {}
        for _, c in ipairs(holder:GetChildren()) do
            if c:IsA("Frame") then kids[#kids + 1] = c end
        end
        if #kids >= 5 then kids[1]:Destroy() end
        local f = mk("Frame", {Size = UDim2.fromOffset(240, 26), BackgroundColor3 = C.bg, BackgroundTransparency = 1,
            BorderSizePixel = 0, LayoutOrder = n, ZIndex = 121}, holder)
        corner(f, UDim.new(0, 8))
        local st = mk("UIStroke", {Color = C.on, Thickness = 1, Transparency = 1}, f)
        local lbl = mk("TextLabel", {Size = UDim2.new(1, -16, 1, 0), Position = UDim2.fromOffset(8, 0), BackgroundTransparency = 1,
            Text = text, TextColor3 = C.white, TextSize = 11, Font = Enum.Font.GothamBold,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
            TextTransparency = 1, ZIndex = 122}, f)
        TweenService:Create(f, TweenInfo.new(0.2), {BackgroundTransparency = 0.1}):Play()
        TweenService:Create(st, TweenInfo.new(0.2), {Transparency = 0.4}):Play()
        TweenService:Create(lbl, TweenInfo.new(0.2), {TextTransparency = 0}):Play()
        task.delay(dur, function()
            if not f.Parent then return end
            local ti = TweenInfo.new(0.3)
            TweenService:Create(f, ti, {BackgroundTransparency = 1}):Play()
            TweenService:Create(st, ti, {Transparency = 1}):Play()
            TweenService:Create(lbl, ti, {TextTransparency = 1}):Play()
            task.delay(0.35, function() if f and f.Parent then f:Destroy() end end)
        end)
    end
end

-- ===== сплэш =====
do
    local f = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45),
        Size = UDim2.fromOffset(300, 98), BackgroundColor3 = C.bg, BackgroundTransparency = 0.05,
        BorderSizePixel = 0, ZIndex = 300}, sg)
    corner(f, UDim.new(0, 14))
    local st = mk("UIStroke", {Color = C.white, Thickness = 1.5, Transparency = 0.4}, f)
    local title = mk("TextLabel", {Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 8), BackgroundTransparency = 1,
        Text = "xhazg " .. VERSION, TextColor3 = C.white, TextSize = 24, Font = Enum.Font.GothamBold, ZIndex = 301}, f)
    local sub = mk("TextLabel", {Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 40), BackgroundTransparency = 1,
        Text = "project by " .. AUTHOR, TextColor3 = C.sub, TextSize = 11, Font = Enum.Font.Gotham, ZIndex = 301}, f)
    local barBg = mk("Frame", {Position = UDim2.fromOffset(20, 64), Size = UDim2.new(1, -40, 0, 6),
        BackgroundColor3 = C.off, BorderSizePixel = 0, ZIndex = 301}, f)
    corner(barBg, UDim.new(1, 0))
    local fill = mk("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.white, BorderSizePixel = 0, ZIndex = 302}, barBg)
    corner(fill, UDim.new(1, 0))
    local status = mk("TextLabel", {Size = UDim2.new(1, -40, 0, 14), Position = UDim2.fromOffset(20, 76), BackgroundTransparency = 1,
        Text = "запуск...", TextColor3 = C.sub, TextSize = 10, Font = Enum.Font.Code,
        TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 301}, f)
    X.splash = function(text, pct, isErr)
        if not f.Parent then return end
        status.Text = text
        status.TextColor3 = isErr and Color3.fromRGB(255, 110, 110) or C.sub
        TweenService:Create(fill, TweenInfo.new(0.2), {Size = UDim2.fromScale(math.clamp(pct, 0, 1), 1)}):Play()
    end
    X.splashClose = function()
        if not f.Parent then return end
        local ti = TweenInfo.new(0.4)
        TweenService:Create(f, ti, {BackgroundTransparency = 1}):Play()
        TweenService:Create(st, ti, {Transparency = 1}):Play()
        TweenService:Create(title, ti, {TextTransparency = 1}):Play()
        TweenService:Create(sub, ti, {TextTransparency = 1}):Play()
        TweenService:Create(status, ti, {TextTransparency = 1}):Play()
        TweenService:Create(barBg, ti, {BackgroundTransparency = 1}):Play()
        TweenService:Create(fill, ti, {BackgroundTransparency = 1}):Play()
        task.delay(0.5, function() if f then f:Destroy() end end)
    end
end

local SECTION_TOTAL, secDone = 9, 0
local function section(name, fn)
    local ok, e = xpcall(fn, function(m) return debug.traceback(tostring(m), 2) end)
    if not ok then logErr("init:" .. name, e) end
    secDone = secDone + 1
    print("[XHAZG] " .. name .. (ok and " ok" or " FAIL"))
    if X.splash then X.splash((ok and "загрузка: " or "ошибка: ") .. name, secDone / SECTION_TOTAL, not ok) end
end

local function unload()
    if DEAD then return end
    if S.autoSave and X.saveProfile then pcall(X.saveProfile, S.profile, true) end
    DEAD = true
    pcall(function() genv.XhazgUnload = nil end)
    for _, fn in ipairs(X.cleanups) do pcall(fn) end
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    pcall(function() sg:Destroy() end)
    print("[XHAZG] unloaded")
end
genv.XhazgUnload = unload

-- =====================================================================
-- 1. COMBAT (предметы, killaura v1/v2/v3, totem v1/v2, apple, armor, hitbox)
-- =====================================================================
section("combat", function()
    local function findFirst(pred)
        for _, dir in ipairs({lp:FindFirstChild("Backpack"), lp:FindFirstChild("StarterGear"), lp.Character}) do
            if dir then
                for _, it in ipairs(dir:GetChildren()) do
                    if it:IsA("Tool") and pred(it) then return it end
                end
            end
        end
    end
    local function findInBackpack(pred)
        local bp = lp:FindFirstChild("Backpack")
        if bp then
            for _, it in ipairs(bp:GetChildren()) do
                if it:IsA("Tool") and pred(it) then return it end
            end
        end
    end
    local function isTotem(t) local n = t.Name:lower(); return n:find("totem") or n:find("тотем") or n:find("undying") end
    local function isApple(t) local n = t.Name:lower(); return n:find("gold apple") or n:find("golden apple") or n:find("яблок") end
    local function isShield(t) local n = t.Name:lower(); return n == "shield" or n:find("щит") end
    local function isPearl(t) local n = t.Name:lower(); return n:find("pearl") or n:find("жемчуг") end
    local function isSword(t)
        local n = t.Name:lower()
        return t:GetAttribute("WeaponType") == "sword" or n:find("sword") or n:find("меч")
            or n:find("netherite") or n:find("diamond")
    end
    local function isCobweb(t) local n = t.Name:lower(); return n:find("cobweb") or n:find("паутин") end
    local function isArmor(t)
        local n = t.Name:lower()
        return n:find("helmet") or n:find("chestplate") or n:find("leggings") or n:find("boots")
            or n:find("шлем") or n:find("нагруд") or n:find("понож") or n:find("ботин")
    end
    X.findFirst = findFirst
    X.pred = {totem = isTotem, apple = isApple, pearl = isPearl, sword = isSword, web = isCobweb}

    local function equip(tool)
        if not tool then return false end
        local ch = lp.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if not hum then return false end
        if ch:FindFirstChildOfClass("Tool") == tool then return true end
        pcall(function() hum:EquipTool(tool) end)
        task.wait(0.08)
        if ch:FindFirstChildOfClass("Tool") == tool then return true end
        pcall(function() tool.Parent = ch end)
        task.wait(0.08)
        if ch:FindFirstChildOfClass("Tool") == tool then return true end
        pcall(function() tool:Activate() end)
        task.wait(0.08)
        return ch:FindFirstChildOfClass("Tool") == tool
    end
    X.equip = equip

    local function eatApple()
        local a = findFirst(isApple)
        if not a or not equip(a) then return false end
        task.wait(0.1)
        local eatRemote = RS:FindFirstChild("EatGoldenApple")
        if eatRemote then pcall(function() eatRemote:FireServer(a) end) end
        local dur = a:GetAttribute("EatingDuration") or 1.45
        pcall(function() a:Activate() end)
        task.wait(dur + 0.1)
        pcall(function() a:Deactivate() end)
        return true
    end

    -- друзей не бьём (кэш, проверка асинхронная)
    local friendCache = {}
    local function isFriend(plr)
        if not S.friendsSafe then return false end
        local c = friendCache[plr.UserId]
        if c == nil then
            friendCache[plr.UserId] = false
            task.spawn(function()
                local ok, r = pcall(lp.IsFriendsWith, lp, plr.UserId)
                if ok then friendCache[plr.UserId] = r and true or false end
            end)
            return false
        end
        return c
    end

    local aimSetT = 0
    local function setAimAttr(dir, force)
        local now = os.clock()
        if not force and now - aimSetT < 0.1 then return end
        aimSetT = now
        pcall(function() lp:SetAttribute("FrontCameraAimDirection", dir) end)
    end

    local function fireAttack()
        if S.atkMethod == 1 then
            local ch = lp.Character
            local tool = ch and ch:FindFirstChildOfClass("Tool")
            if tool then
                pcall(function() tool:Activate() end)
                return
            end
        end
        local cam = workspace.CurrentCamera
        if not cam then return end
        pcall(function()
            VU:Button1Down(Vector2.new(0.5, 0.5), cam.CFrame)
            task.wait(0.01)
            VU:Button1Up(Vector2.new(0.5, 0.5), cam.CFrame)
        end)
    end

    local function getTarget(reach)
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if not hrp then return nil end
        local eye = hrp.Position + Vector3.new(0, 1.5, 0)
        local best, bestScore = nil, math.huge
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= lp and plr.Character then
                local skip = (S.teamCheck and plr.Team ~= nil and plr.Team == lp.Team) or isFriend(plr)
                local thrp = plr.Character:FindFirstChild("HumanoidRootPart")
                local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                if not skip and thrp and hum and hum.Health > 0 then
                    local d = (thrp.Position - eye).Magnitude
                    if d <= reach then
                        local score = (S.kaPrio == 1) and hum.Health or d
                        if score < bestScore then best, bestScore = plr.Character, score end
                    end
                end
            end
        end
        return best
    end

    -- v1 крутит камеру (если не silent). v2 камеру не трогает вообще
    local function aimAt(target, v2)
        if not target then return end
        if not v2 and not S.aim then return end
        local ch = lp.Character
        local myHRP = ch and ch:FindFirstChild("HumanoidRootPart")
        local tHRP = target:FindFirstChild("HumanoidRootPart")
        if not myHRP or not tHRP then return end
        local eye = myHRP.Position + Vector3.new(0, 1.5, 0)
        local dir = ((tHRP.Position + Vector3.new(0, 1, 0)) - eye).Unit
        setAimAttr(dir, true)
        if v2 or S.silentAim then return end
        local cam = workspace.CurrentCamera
        if cam then
            local camPos = cam.CFrame.Position
            pcall(function() cam.CFrame = cam.CFrame:Lerp(CFrame.new(camPos, camPos + dir * 100), 0.3) end)
        end
    end

    -- только одна килка за раз
    X.kaSet = function(name, v)
        S[name] = v
        if v then
            for _, n in ipairs({"killaura", "ka2", "ka3"}) do
                if n ~= name then S[n] = false end
            end
        end
    end

    local lastFire, guardShown = 0, false
    loop("killaura", 0.05, function()
        if not (S.killaura or S.ka2) then return end
        if X.pingBad() then
            if not guardShown then
                guardShown = true
                notify("Ping Guard: пауза ударов (" .. math.floor(X.pingMs) .. " ms)", 2.5)
            end
            return
        end
        guardShown = false
        local ch = lp.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return end
        local mode = X.modes[S.mode] or X.modes[1]
        local target = getTarget(math.max(S.reach, mode.reach))
        if not target then return end
        X.target, X.targetClock = target, os.clock()
        aimAt(target, S.ka2)
        local tool = ch:FindFirstChildOfClass("Tool")
        local speed = tool and mode.speed or mode.speed * 2.5
        local minGap = 1 / math.max(S.maxCps, 1)
        local cd = math.max(1 / speed, minGap * mode.hits)
        if S.noDelay then cd = minGap * mode.hits end
        local now = os.clock()
        if now - lastFire < cd then return end
        lastFire = now
        for i = 1, mode.hits do
            fireAttack()
            if i < mode.hits then task.wait(minGap) end
        end
        if S.crits then task.wait(minGap); fireAttack() end
    end)

    -- ===== KILLAURA v3 (classic: алгоритм из первых версий) =====
    local function aimClassic(target)
        if not target or not S.aim then return end
        local ch = lp.Character
        local myHRP = ch and ch:FindFirstChild("HumanoidRootPart")
        local tHRP = target:FindFirstChild("HumanoidRootPart")
        if not myHRP or not tHRP then return end
        local eye = myHRP.Position + Vector3.new(0, 1.5, 0)
        local dir = ((tHRP.Position + Vector3.new(0, 1, 0)) - eye).Unit
        pcall(function() lp:SetAttribute("FrontCameraAimDirection", dir) end)
        if S.silentAim then return end
        local cam = workspace.CurrentCamera
        if cam then
            local camPos = cam.CFrame.Position
            pcall(function() cam.CFrame = cam.CFrame:Lerp(CFrame.new(camPos, camPos + dir * 100), 0.3) end)
        end
    end
    local function clickClassic()
        local cam = workspace.CurrentCamera
        if not cam then return end
        pcall(function()
            VU:Button1Down(Vector2.new(0.5, 0.5), cam.CFrame)
            task.wait(0.01)
            VU:Button1Up(Vector2.new(0.5, 0.5), cam.CFrame)
        end)
    end
    local lastFire3 = 0
    loop("killaura3", 0.03, function()
        if not S.ka3 then return end
        if X.pingBad() then return end
        local ch = lp.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return end
        local mode = X.modes[S.mode] or X.modes[1]
        local target = getTarget(math.max(S.reach, mode.reach))
        if not target then return end
        X.target, X.targetClock = target, os.clock()
        aimClassic(target)
        local tool = ch:FindFirstChildOfClass("Tool")
        local speed = mode.speed
        if not tool then speed = mode.speed * 2.5 end
        local cd = 1 / speed
        local now = os.clock()
        if not S.noDelay and now - lastFire3 < cd + 0.02 then return end
        lastFire3 = now
        for i = 1, mode.hits do
            clickClassic()
            if i < mode.hits then task.wait(0.02) end
        end
        if S.crits then task.wait(0.02); clickClassic() end
    end)

    -- ===== AUTO TOTEM: v1 = по HP (старый), v2 = если нет в руке =====
    local function totemEquipped(ch)
        for _, d in ipairs(ch:GetChildren()) do
            if isTotem(d) then return true end
        end
        return false
    end
    local function offhandSwap(t)
        local remotes = RS:FindFirstChild("Remotes")
        local offhand = remotes and remotes:FindFirstChild("OffhandSwap")
        if offhand then
            pcall(function() offhand:FireServer(t) end)
            return true
        end
        return false
    end

    local lastT, lastA = 0, 0
    loop("totem", 0.15, function()
        local ch = lp.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return end

        if S.totem then
            if S.totemMode == 0 then
                -- v1: по HP
                if hum.Health <= S.totemThreshold and os.clock() - lastT > 0.8 then
                    lastT = os.clock()
                    local cur = ch:FindFirstChildOfClass("Tool")
                    if not (cur and isTotem(cur)) then
                        local t = findFirst(isTotem)
                        if t then
                            equip(t)
                            offhandSwap(t)
                        else
                            local sh = findFirst(isShield)
                            if sh then equip(sh) end
                        end
                    end
                end
            elseif os.clock() - lastT > 1.2 and not totemEquipped(ch) then
                -- v2: берёт тотем, когда его нет в руке
                local t = findInBackpack(isTotem)
                if t then
                    lastT = os.clock()
                    local prev = ch:FindFirstChildOfClass("Tool")
                    if equip(t) and offhandSwap(t) then
                        task.wait(0.15)
                        if S.totemReturn and prev and prev.Parent and prev ~= t then equip(prev) end
                    end
                end
            end
        end

        if (S.apple or S.autoHeal) and hum.Health < S.appleThreshold and os.clock() - lastA > 2 then
            lastA = os.clock()
            eatApple()
        end
    end)

    local lastArmor = 0
    loop("armor", 1, function()
        if not S.autoArmor or os.clock() - lastArmor < 3 then return end
        lastArmor = os.clock()
        local ch = lp.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        local bp = lp:FindFirstChild("Backpack")
        if not hum or not bp then return end
        for _, it in ipairs(bp:GetChildren()) do
            if it:IsA("Tool") and isArmor(it) then
                pcall(function() hum:EquipTool(it) end)
                task.wait(0.15)
            end
        end
    end)

    -- ===== HITBOX =====
    local hbOrig = setmetatable({}, {__mode = "k"})
    local hbApplied = setmetatable({}, {__mode = "k"})
    local HB = {HeadBlock = 1, TorsoBlock = 1, LeftArmBlock = 1, RightArmBlock = 1,
        LeftLegBlock = 1, RightLegBlock = 1, VoxelFallbackCollider = 1}
    local function applyHB(char, sf)
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("BasePart") and HB[d.Name] then
                if not hbOrig[d] then hbOrig[d] = d.Size end
                pcall(function()
                    d.Size = hbOrig[d] * sf
                    if sf > 1 then d.Transparency = 1; d.CanCollide = false end
                end)
            end
        end
        hbApplied[char] = sf
    end
    local function applyAllHB()
        local sf = S.hitbox and S.hitboxSize or 1
        for _, plr in ipairs(Players:GetPlayers()) do
            local char = plr.Character
            if plr ~= lp and char and hbApplied[char] ~= sf then applyHB(char, sf) end
        end
    end
    X.applyAllHB = applyAllHB
    loop("hitbox", 2, applyAllHB)
    onUnload(function() S.hitbox = false; applyAllHB() end)
end)

-- =====================================================================
-- 2. VIS BASE
-- =====================================================================
section("visbase", function()
    local visFolder = mk("Folder", {Name = "XhazgVis"}, workspace)
    X.visFolder = visFolder
    onUnload(function() visFolder:Destroy() end)

    local function newPart(parentObj, shape, size)
        local p = Instance.new("Part")
        p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
        p.CastShadow, p.Massless = false, true
        p.Material = Enum.Material.Neon
        if shape then p.Shape = shape end
        p.Size = size
        p.Parent = parentObj
        return p
    end

    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    local function groundY(char, hrp)
        rayParams.FilterDescendantsInstances = {char, visFolder}
        local r = workspace:Raycast(hrp.Position, Vector3.new(0, -15, 0), rayParams)
        if r then return r.Position.Y + 0.06 end
        return hrp.Position.Y - 3
    end

    local function buildRingGui(part)
        local gui = mk("SurfaceGui", {Face = Enum.NormalId.Top, LightInfluence = 0, AlwaysOnTop = false, PixelsPerStud = 50}, part)
        local fr = mk("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0}, gui)
        corner(fr, UDim.new(1, 0))
        local st1 = mk("UIStroke", {Thickness = 6, Color = C.white}, fr)
        local g1 = mk("UIGradient", {}, st1)
        local inner = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromScale(0.8, 0.8), BackgroundTransparency = 1, BorderSizePixel = 0}, fr)
        corner(inner, UDim.new(1, 0))
        local st2 = mk("UIStroke", {Thickness = 3, Transparency = 0.5, Color = C.white}, inner)
        local g2 = mk("UIGradient", {}, st2)
        return {st1, st2}, {g1, g2}
    end

    -- ударное кольцо, расходится по земле
    X.shock = function(pos, size, col, t)
        t = t or 0.7
        local part = newPart(visFolder, nil, Vector3.new(1, 0.05, 1))
        part.Transparency = 1
        part.CFrame = CFrame.new(pos)
        local strokes = buildRingGui(part)
        col = col or accent()
        for _, s in ipairs(strokes) do
            s.Color = col
            TweenService:Create(s, TweenInfo.new(t), {Transparency = 1}):Play()
        end
        TweenService:Create(part, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {Size = Vector3.new(size, 0.05, size)}):Play()
        task.delay(t + 0.15, function() if part then part:Destroy() end end)
    end

    X.newPart, X.groundY, X.buildRingGui = newPart, groundY, buildRingGui
end)

-- =====================================================================
-- 3. FX (эффекты ударов без шрифтовых символов)
-- =====================================================================
section("fx", function()
    local newPart, visFolder, groundY = X.newPart, X.visFolder, X.groundY

    local function frame(parent, w, h, rot, col, round, dx, dy)
        local f = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, dx or 0, 0.5, dy or 0),
            Size = UDim2.fromOffset(w, h), Rotation = rot or 0, BackgroundColor3 = col, BorderSizePixel = 0}, parent)
        if round then corner(f, UDim.new(1, 0)) end
        return f
    end

    -- фигуры из Frame: star / heart / circle / diamond
    local function makeShape(kind, parent, col)
        local root = mk("Frame", {Size = UDim2.fromOffset(28, 28), AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1}, parent)
        local parts = {}
        if kind == "star" then
            for _, r in ipairs({0, 45, 90, 135}) do parts[#parts + 1] = frame(root, 26, 4, r, col, true) end
            parts[#parts + 1] = frame(root, 8, 8, 0, C.white, true)
        elseif kind == "heart" then
            parts[1] = frame(root, 14, 14, 45, col, false, 0, 1)
            parts[2] = frame(root, 14, 14, 0, col, true, -5, -4)
            parts[3] = frame(root, 14, 14, 0, col, true, 5, -4)
        elseif kind == "diamond" then
            parts[1] = frame(root, 13, 13, 45, col, false)
            parts[2] = frame(root, 5, 5, 45, C.white, false)
        else
            parts[1] = frame(root, 12, 12, 0, col, true)
            parts[2] = frame(root, 5, 5, 0, C.white, true)
        end
        return root, parts
    end

    local function fadeParts(parts, ti)
        for _, o in ipairs(parts) do
            TweenService:Create(o, ti, {BackgroundTransparency = 1}):Play()
        end
    end

    local function particle(adornee, kind, col, s0, e0, t, size, drop, spin)
        if not (adornee and adornee.Parent) then return end
        local bill = mk("BillboardGui", {Adornee = adornee, Size = UDim2.fromOffset(40, 40), AlwaysOnTop = true,
            LightInfluence = 0, StudsOffsetWorldSpace = s0}, sg)
        local root, parts = makeShape(kind, bill, col)
        local sc = mk("UIScale", {Scale = 0.1}, root)
        TweenService:Create(bill, TweenInfo.new(t, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {StudsOffsetWorldSpace = e0}):Play()
        TweenService:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = size}):Play()
        if spin and spin ~= 0 then
            TweenService:Create(root, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Rotation = spin}):Play()
        end
        task.delay(t * 0.4, function()
            if not (bill and bill.Parent) then return end
            local ti = TweenInfo.new(t * 0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
            fadeParts(parts, ti)
            TweenService:Create(sc, ti, {Scale = size * 0.3}):Play()
            if drop and drop > 0 then
                TweenService:Create(bill, ti, {StudsOffsetWorldSpace = e0 - Vector3.new(0, drop, 0)}):Play()
            end
        end)
        task.delay(t + 0.1, function() if bill and bill.Parent then bill:Destroy() end end)
    end

    local function flash(pos, col, size, t)
        local p = newPart(visFolder, Enum.PartType.Ball, Vector3.new(0.5, 0.5, 0.5))
        p.CFrame = CFrame.new(pos)
        p.Color, p.Transparency = col, 0.25
        TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {Size = Vector3.new(size, size, size), Transparency = 1}):Play()
        task.delay(t + 0.05, function() if p then p:Destroy() end end)
    end

    local function sparkBurst(pos, col, n)
        local p = Instance.new("Part")
        p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
        p.Transparency, p.Size, p.CFrame = 1, Vector3.new(0.2, 0.2, 0.2), CFrame.new(pos)
        p.Parent = visFolder
        local pe = mk("ParticleEmitter", {Texture = "rbxasset://textures/particles/sparkles_main.dds",
            Color = ColorSequence.new(col), LightEmission = 1, Rate = 0, Drag = 3,
            Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0)}),
            Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(8, 16),
            SpreadAngle = Vector2.new(180, 180)}, p)
        pe:Emit(n)
        task.delay(1.4, function() if p then p:Destroy() end end)
    end

    -- настоящий разряд молнии из неоновых сегментов
    local function bolt(pos, col)
        local top = pos + Vector3.new(0, 9, 0)
        local pts = {top}
        for i = 1, 5 do
            pts[#pts + 1] = top:Lerp(pos, i / 6) + Vector3.new((math.random() - 0.5) * 1.8, 0, (math.random() - 0.5) * 1.8)
        end
        pts[#pts + 1] = pos
        for i = 1, #pts - 1 do
            local a, b = pts[i], pts[i + 1]
            local len = (b - a).Magnitude
            if len > 0.01 then
                local p = newPart(visFolder, nil, Vector3.new(0.2, 0.2, len))
                p.CFrame = CFrame.lookAt((a + b) / 2, b)
                p.Color = (i % 2 == 0) and col or C.white
                TweenService:Create(p, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                    {Transparency = 1, Size = Vector3.new(0.02, 0.02, len)}):Play()
                task.delay(0.45, function() if p then p:Destroy() end end)
            end
        end
        flash(pos, C.white, 3.2, 0.25)
    end

    local function spawnText(adornee, text, col, size, rise, t)
        if not (adornee and adornee.Parent) then return end
        local s0 = Vector3.new((math.random() - 0.5) * 1.6, 2.2, (math.random() - 0.5) * 0.6)
        local bill = mk("BillboardGui", {Adornee = adornee, Size = UDim2.fromOffset(170, 40), AlwaysOnTop = true,
            LightInfluence = 0, StudsOffsetWorldSpace = s0}, sg)
        local lbl = mk("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = text, TextSize = size,
            Font = Enum.Font.GothamBold, TextColor3 = col, TextStrokeColor3 = C.black, TextStrokeTransparency = 0.2}, bill)
        local sc = mk("UIScale", {Scale = 0.4}, lbl)
        TweenService:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
        TweenService:Create(bill, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {StudsOffsetWorldSpace = s0 + Vector3.new(0, rise, 0)}):Play()
        task.delay(t * 0.45, function()
            if lbl and lbl.Parent then
                TweenService:Create(lbl, TweenInfo.new(t * 0.55), {TextTransparency = 1, TextStrokeTransparency = 1}):Play()
            end
        end)
        task.delay(t + 0.1, function() if bill and bill.Parent then bill:Destroy() end end)
    end
    X.spawnText = spawnText

    local function rnd(a, b) return a + math.random() * (b - a) end
    local function radial(hrp, n, shapes, spread, rise, t, size, drop, col, colFn)
        for i = 1, n do
            local ang = (i / n) * math.pi * 2 + math.random() * 0.6
            local sp = spread * rnd(0.6, 1.1)
            local s0 = Vector3.new(rnd(-0.4, 0.4), rnd(0.6, 1.4), rnd(-0.4, 0.4))
            local e0 = s0 + Vector3.new(math.cos(ang) * sp, rise * rnd(0.5, 1.2), math.sin(ang) * sp)
            particle(hrp, shapes[(i - 1) % #shapes + 1], colFn and colFn(i) or col, s0, e0,
                t * rnd(0.85, 1.15), size * rnd(0.8, 1.2), drop, rnd(-200, 200))
        end
    end

    -- 0 звёзды, 1 сердца, 2 искры, 3 взрыв, 4 молния, 5 радуга, 6 нет
    local function burst(char, kind)
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        local col = accent()
        local pos = hrp.Position
        local ground = Vector3.new(pos.X, groundY(char, hrp), pos.Z)
        if kind == 0 then
            radial(hrp, 8, {"star", "circle"}, 4.5, 2.2, 0.9, 1.0, 0, col)
            flash(pos, col, 2.5, 0.25)
            X.shock(ground, 6, col, 0.6)
            sparkBurst(pos, col, 10)
        elseif kind == 1 then
            radial(hrp, 6, {"heart"}, 2.0, 4.8, 1.5, 1.0, 0, Color3.fromRGB(255, 105, 165))
            flash(pos, Color3.fromRGB(255, 105, 165), 2, 0.3)
        elseif kind == 2 then
            radial(hrp, 14, {"circle", "diamond"}, 6.5, 1.8, 0.65, 0.7, 2.5, col)
            sparkBurst(pos, col, 22)
            flash(pos, col, 1.8, 0.2)
        elseif kind == 3 then
            flash(pos, col, 6, 0.35)
            X.shock(ground, 12, col, 0.6)
            radial(hrp, 10, {"diamond"}, 8, 1, 0.6, 1.1, 1.5, col)
            radial(hrp, 6, {"star"}, 5, 3, 0.8, 1.2, 0, col)
            sparkBurst(pos, col, 30)
        elseif kind == 4 then
            bolt(pos, col)
            radial(hrp, 6, {"star"}, 2, 3, 0.5, 0.8, 0, col)
        elseif kind == 5 then
            radial(hrp, 12, {"star", "circle", "diamond", "heart"}, 5.5, 2.5, 0.9, 1.0, 1, col,
                function(i) return Color3.fromHSV(i / 12, 0.8, 1) end)
            X.shock(ground, 7, Color3.fromHSV(math.random(), 0.8, 1), 0.6)
            flash(pos, Color3.fromHSV(math.random(), 0.7, 1), 2.5, 0.25)
        end
    end

    local lastFxTime = 0
    local function hitFx(char)
        if DEAD or S.hitFx == 6 then return end
        if os.clock() - lastFxTime < 0.12 then return end
        lastFxTime = os.clock()
        burst(char, S.hitFx)
        if X.hitMarker then X.hitMarker(false) end
    end

    local function spawnDamage(adornee, amount)
        spawnText(adornee, string.format("-%.1f", amount), accent(), amount >= 6 and 26 or 20, 2.6, 0.9)
    end

    local function killFx(char)
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        if os.clock() - X.lastKill > 12 then X.streak = 0 end
        X.kills, X.streak, X.lastKill = X.kills + 1, X.streak + 1, os.clock()
        local col = accent()
        local pos = hrp.Position
        flash(pos, col, 7, 0.45)
        X.shock(Vector3.new(pos.X, groundY(char, hrp), pos.Z), 15, col, 0.8)
        radial(hrp, 16, {"star", "diamond", "circle", "heart"}, 7, 3.5, 1.0, 1.2, 1.5, col)
        sparkBurst(pos, col, 40)
        spawnText(hrp, "KILL x" .. X.streak, col, 30, 3.2, 1.3)
        if X.hitMarker then X.hitMarker(true) end
        notify(string.format("KILL +1 (серия %d, всего %d)", X.streak, X.kills), 2)
    end

    X.hitFx, X.spawnDamage, X.killFx = hitFx, spawnDamage, killFx
    X.testFx = function()
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if hrp then
            burst(ch, S.hitFx == 6 and 0 or S.hitFx)
            spawnDamage(hrp, 4.5)
            if X.hitMarker then X.hitMarker(false) end
        end
    end

    local VC = RS:FindFirstChild("VoxelCombat")
    local feedback = VC and VC:FindFirstChild("Feedback")
    if feedback then
        bind(feedback.OnClientEvent, "feedback", function(kind)
            if tostring(kind) == "HitConfirm" and X.target and X.target.Parent then hitFx(X.target) end
        end)
    end

    -- падение HP рядом = удар; HP 0 = килл
    local hpMemo = setmetatable({}, {__mode = "k"})
    loop("hit-detect", 0.1, function()
        local ch = lp.Character
        local myHRP = ch and ch:FindFirstChild("HumanoidRootPart")
        if not myHRP then return end
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= lp and plr.Character then
                local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                local thrp = plr.Character:FindFirstChild("HumanoidRootPart")
                if hum and thrp then
                    local prev = hpMemo[hum]
                    if prev and hum.Health < prev - 0.01 and (thrp.Position - myHRP.Position).Magnitude <= 18 then
                        hitFx(plr.Character)
                        if S.dmgNumbers then spawnDamage(thrp, prev - hum.Health) end
                        if hum.Health <= 0 and S.killFx then killFx(plr.Character) end
                    end
                    hpMemo[hum] = hum.Health
                end
            end
        end
    end)
end)

-- =====================================================================
-- 4. PLAYERS (шляпа / halo / кольцо / орбиты / метка цели / ESP / трейсеры)
-- =====================================================================
section("players", function()
    local newPart, visFolder, groundY, buildRingGui = X.newPart, X.visFolder, X.groundY, X.buildRingGui
    local HAT = {{1.75, 0.08}}
    for i = 1, 8 do HAT[#HAT + 1] = {1.25 * (1 - (i - 1) / 9), 0.11} end
    local HALO_N, HALO_R = 14, 0.85
    local vis = {}
    X.vis = vis

    local function getHead(char) return char:FindFirstChild("HeadBlock") or char:FindFirstChild("Head") end

    local function buildHead(e, style)
        e.headStyle = style
        e.headParts = {}
        if style == 1 then
            e.hatYs = {}
            local y = 0
            for i, sp in ipairs(HAT) do
                local r, h = sp[1], sp[2]
                e.headParts[i] = newPart(e.folder, Enum.PartType.Cylinder, Vector3.new(h, r * 2, r * 2))
                e.hatYs[i] = y + h / 2
                y = y + h
            end
        else
            for i = 1, HALO_N do
                e.headParts[i] = newPart(e.folder, Enum.PartType.Ball, Vector3.new(0.2, 0.2, 0.2))
            end
        end
    end
    local function clearHead(e)
        if e.headParts then
            for _, p in ipairs(e.headParts) do pcall(function() p:Destroy() end) end
            e.headParts, e.headStyle, e.hatYs = nil, nil, nil
        end
    end
    local function buildRing(e)
        local p = newPart(e.folder, nil, Vector3.new(4.2, 0.05, 4.2))
        p.Transparency = 1
        e.ring = p
        e.ringStrokes, e.ringGrads = buildRingGui(p)
    end
    local function clearRing(e)
        if e.ring then pcall(function() e.ring:Destroy() end) end
        e.ring, e.ringStrokes, e.ringGrads = nil, nil, nil
    end
    local function buildOrbit(e)
        e.orbit = {}
        for k = 1, 4 do e.orbit[k] = newPart(e.folder, Enum.PartType.Ball, Vector3.new(0.25, 0.25, 0.25)) end
    end
    local function clearOrbit(e)
        if e.orbit then
            for _, p in ipairs(e.orbit) do pcall(function() p:Destroy() end) end
            e.orbit = nil
        end
    end
    local function killVis(char)
        local e = vis[char]
        if e then
            pcall(function() e.folder:Destroy() end)
            vis[char] = nil
        end
    end

    loop("vis-life", 0.5, function()
        if S.halo or S.footRing or S.orbit then
            for _, plr in ipairs(Players:GetPlayers()) do
                local char = plr.Character
                if plr ~= lp and char then
                    local hum = char:FindFirstChildOfClass("Humanoid")
                    if hum and hum.Health > 0 and char:FindFirstChild("HumanoidRootPart") then
                        local e = vis[char]
                        if not e then
                            e = {folder = mk("Folder", {Name = char.Name}, visFolder), born = os.clock()}
                            vis[char] = e
                        end
                        if S.halo then
                            if e.headStyle ~= S.headStyle then clearHead(e); buildHead(e, S.headStyle) end
                        else clearHead(e) end
                        if S.footRing then
                            if not e.ring then buildRing(e) end
                        else clearRing(e) end
                        if S.orbit then
                            if not e.orbit then buildOrbit(e) end
                        else clearOrbit(e) end
                    end
                end
            end
            for char in pairs(vis) do
                local hum = char and char.Parent and char:FindFirstChildOfClass("Humanoid")
                if not char or not char.Parent or not hum or hum.Health <= 0 then killVis(char) end
            end
        else
            for char in pairs(vis) do killVis(char) end
        end
    end)

    local tMark = newPart(visFolder, nil, Vector3.new(5.4, 0.05, 5.4))
    tMark.Transparency = 1
    local _, tGrads = buildRingGui(tMark)
    tMark.Parent = nil

    local visT = 0
    bind(RunService.RenderStepped, "render", function(dt)
        if DEAD then return end
        visT = visT + dt
        local col = accent()
        local dark = col:Lerp(C.black, 0.35)
        local seq = ColorSequence.new({ColorSequenceKeypoint.new(0, col), ColorSequenceKeypoint.new(0.5, C.white),
            ColorSequenceKeypoint.new(1, col)})
        local myHrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        local now = os.clock()

        for char, e in pairs(vis) do
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if hrp then
                local far = myHrp and (hrp.Position - myHrp.Position).Magnitude > S.visRange or false
                if far ~= (e.hidden or false) then
                    e.hidden = far
                    e.folder.Parent = far and nil or visFolder
                end
                if not far then
                    -- анимация появления: easeOutCubic за 0.7с
                    local age = now - (e.born or 0)
                    local g = (S.spawnAnim and age < 0.7) and (1 - (1 - age / 0.7) ^ 3) or 1
                    local head = getHead(char)
                    if e.headParts and head then
                        if e.headStyle == 1 and e.hatYs then
                            local base = head.Position + Vector3.new(0, head.Size.Y / 2 + 0.02 + math.sin(visT * 2) * 0.04 + (1 - g) * 2.4, 0)
                            local n = #e.headParts
                            for i, p in ipairs(e.headParts) do
                                p.CFrame = CFrame.new(base + Vector3.new(0, e.hatYs[i], 0)) * CFrame.Angles(0, 0, math.pi / 2)
                                p.Color = (i == 1) and dark or col:Lerp(dark, (i - 1) / n)
                                p.Transparency = 0.1 + (1 - g) * 0.9
                            end
                        else
                            local base = head.Position + Vector3.new(0, head.Size.Y / 2 + 0.75 + math.sin(visT * 2) * 0.07 + (1 - g) * 1.5, 0)
                            local r = HALO_R * (0.4 + 0.6 * g)
                            for i, p in ipairs(e.headParts) do
                                local a = (i / HALO_N) * math.pi * 2 + visT * 1.3
                                p.CFrame = CFrame.new(base + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r))
                                p.Color = col
                                p.Transparency = (1 - g)
                            end
                        end
                    end
                    if e.ring then
                        if now - (e.gyT or 0) > 0.1 then e.gy, e.gyT = groundY(char, hrp), now end
                        local pulse = (1 + math.sin(visT * 3) * 0.06) * math.max(g, 0.05)
                        e.ring.Size = Vector3.new(4.2 * pulse, 0.05, 4.2 * pulse)
                        e.ring.CFrame = CFrame.new(hrp.Position.X, e.gy or hrp.Position.Y - 3, hrp.Position.Z)
                        e.ringGrads[1].Color, e.ringGrads[2].Color = seq, seq
                        e.ringGrads[1].Rotation = (visT * 90) % 360
                        e.ringGrads[2].Rotation = (-visT * 60) % 360
                    end
                    if e.orbit then
                        for k, p in ipairs(e.orbit) do
                            local a = visT * 2 + (k - 1) * math.pi / 2
                            local rr = 1.9 * g
                            p.CFrame = CFrame.new(hrp.Position + Vector3.new(math.cos(a) * rr, math.sin(visT * 3 + k) * 0.7, math.sin(a) * rr))
                            p.Color, p.Transparency = col, (1 - g)
                        end
                    end
                end
            end
        end

        local tgt = X.target
        if S.targetMark and tgt and tgt.Parent and now - X.targetClock < 1.2 then
            local thrp = tgt:FindFirstChild("HumanoidRootPart")
            if thrp then
                if tMark.Parent ~= visFolder then tMark.Parent = visFolder end
                tMark.CFrame = CFrame.new(thrp.Position.X, groundY(tgt, thrp), thrp.Position.Z)
                local pulse = 1 + math.sin(visT * 6) * 0.08
                tMark.Size = Vector3.new(5.4 * pulse, 0.05, 5.4 * pulse)
                for _, gr in ipairs(tGrads) do gr.Color = seq end
                tGrads[1].Rotation = (-visT * 140) % 360
                tGrads[2].Rotation = (visT * 100) % 360
            elseif tMark.Parent then tMark.Parent = nil end
        elseif tMark.Parent then
            tMark.Parent = nil
        end
    end)

    -- ===== NAMETAG / ESP / CHAMS =====
    local espData = {}
    local function killEsp(char)
        local d = espData[char]
        if d then
            pcall(function() if d.box then d.box:Destroy() end end)
            pcall(function() if d.bill then d.bill:Destroy() end end)
            pcall(function() if d.chams then d.chams:Destroy() end end)
            espData[char] = nil
        end
    end

    loop("esp", 0.15, function()
        if not (S.esp or S.nametag or S.chams) then
            for char in pairs(espData) do killEsp(char) end
            return
        end
        local col = accent()
        local myHrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        for _, plr in ipairs(Players:GetPlayers()) do
            local char = plr.Character
            if plr ~= lp and char and not espData[char] then
                local hrp = char:FindFirstChild("HumanoidRootPart")
                local colPart = char:FindFirstChild("VoxelFallbackCollider") or hrp
                if colPart then
                    local box = mk("SelectionBox", {Adornee = colPart, LineThickness = 0.08, Color3 = col, SurfaceTransparency = 1}, sg)
                    local bill = mk("BillboardGui", {Adornee = getHead(char) or colPart, Size = UDim2.fromOffset(200, 50),
                        StudsOffset = Vector3.new(0, 3.5, 0), AlwaysOnTop = true, LightInfluence = 0}, sg)
                    local nm = mk("TextLabel", {Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = plr.Name,
                        TextColor3 = C.white, TextStrokeColor3 = C.black, TextStrokeTransparency = 0.3, TextSize = 13,
                        Font = Enum.Font.GothamBold}, bill)
                    local hp = mk("TextLabel", {Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 18),
                        BackgroundTransparency = 1, Text = "? Здоровья", TextColor3 = col, TextStrokeColor3 = C.black,
                        TextStrokeTransparency = 0.3, TextSize = 12, Font = Enum.Font.GothamBold}, bill)
                    local barBg = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 36),
                        Size = UDim2.fromOffset(90, 5), BackgroundColor3 = C.off, BorderSizePixel = 0}, bill)
                    corner(barBg, UDim.new(1, 0))
                    local barFill = mk("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = col, BorderSizePixel = 0}, barBg)
                    corner(barFill, UDim.new(1, 0))
                    espData[char] = {box = box, bill = bill, hp = hp, nm = nm, fill = barFill, name = plr.Name}
                end
            end
        end
        for char, data in pairs(espData) do
            if not char or not char.Parent then
                killEsp(char)
            else
                local hum = char:FindFirstChildOfClass("Humanoid")
                local hrp = char:FindFirstChild("HumanoidRootPart")
                if hum then
                    data.hp.Text = string.format("%d Здоровья", math.floor(hum.Health + 0.5))
                    local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                    data.fill.Size = UDim2.new(ratio, 0, 1, 0)
                    data.fill.BackgroundColor3 = Color3.fromRGB(255, 70, 70):Lerp(col, ratio)
                end
                if myHrp and hrp then
                    data.nm.Text = string.format("%s  [%dm]", data.name, math.floor((hrp.Position - myHrp.Position).Magnitude))
                end
                data.hp.TextColor3 = col
                data.box.Color3 = col
                data.box.Visible = S.esp
                data.bill.Enabled = S.nametag
                if S.chams and not data.chams then
                    data.chams = mk("Highlight", {FillColor = col, FillTransparency = 0.6, OutlineColor = C.black, Adornee = char}, sg)
                elseif data.chams and S.chams then
                    data.chams.FillColor = col
                elseif not S.chams and data.chams then
                    data.chams:Destroy()
                    data.chams = nil
                end
            end
        end
    end)

    -- ===== TRACERS (линии от низа экрана к игрокам) =====
    local lines = {}
    bind(RunService.RenderStepped, "tracers", function()
        if not S.tracers then
            for k, f in pairs(lines) do f:Destroy(); lines[k] = nil end
            return
        end
        local cam = workspace.CurrentCamera
        if not cam then return end
        local vp = cam.ViewportSize
        local s = scale.Scale
        local ax, ay = vp.X / 2, vp.Y
        local col = accent()
        local seen = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            local char = plr.Character
            local hrp = plr ~= lp and char and char:FindFirstChild("HumanoidRootPart")
            if hrp then
                seen[plr] = true
                local v = cam:WorldToViewportPoint(hrp.Position)
                local f = lines[plr]
                if v.Z > 0 then
                    if not f then
                        f = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, ZIndex = 5}, sg)
                        lines[plr] = f
                    end
                    local dx, dy = v.X - ax, v.Y - ay
                    local len = math.sqrt(dx * dx + dy * dy)
                    f.Size = UDim2.fromOffset(len / s, 1.6 / s)
                    f.Position = UDim2.fromOffset((ax + dx / 2) / s, (ay + dy / 2) / s)
                    f.Rotation = math.deg(math.atan2(dy, dx))
                    f.BackgroundColor3 = col
                    f.BackgroundTransparency = 0.35
                    f.Visible = true
                elseif f then
                    f.Visible = false
                end
            end
        end
        for plr, f in pairs(lines) do
            if not seen[plr] then f:Destroy(); lines[plr] = nil end
        end
    end)

    onUnload(function()
        for char in pairs(vis) do killVis(char) end
        for char in pairs(espData) do killEsp(char) end
        for k, f in pairs(lines) do pcall(function() f:Destroy() end); lines[k] = nil end
    end)
end)

-- =====================================================================
-- 5. MOVEMENT / WORLD
-- =====================================================================
section("movement", function()
    local newPart, groundY = X.newPart, X.groundY
    local ORIG = {ambient = Lighting.Ambient, outdoor = Lighting.OutdoorAmbient, brightness = Lighting.Brightness,
        shadows = Lighting.GlobalShadows, fog = Lighting.FogEnd, zoom = lp.CameraMaxZoomDistance}

    X.applyFpsCap = function()
        if EXE.fps then pcall(EXE.fps, X.FPS_VALUES[S.fpsCap + 1] or 60) end
    end
    X.applyFpsCap()
    onUnload(function() if EXE.fps then pcall(EXE.fps, 60) end end)

    -- speed
    local wsOrig = setmetatable({}, {__mode = "k"})
    loop("speed", 0.1, function()
        local ch = lp.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if not hum then return end
        if S.speedOn then
            if wsOrig[hum] == nil then wsOrig[hum] = hum.WalkSpeed end
            if hum.WalkSpeed ~= S.walkSpeed then hum.WalkSpeed = S.walkSpeed end
        elseif wsOrig[hum] ~= nil then
            hum.WalkSpeed = wsOrig[hum]
            wsOrig[hum] = nil
        end
    end)
    onUnload(function()
        local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
        if hum and wsOrig[hum] ~= nil then hum.WalkSpeed = wsOrig[hum] end
    end)

    -- noclip
    local ncOrig = setmetatable({}, {__mode = "k"})
    loop("noclip", 0.2, function()
        local ch = lp.Character
        if S.noClip and ch then
            for _, d in ipairs(ch:GetDescendants()) do
                if d:IsA("BasePart") and d.CanCollide then
                    ncOrig[d] = true
                    d.CanCollide = false
                end
            end
        elseif not S.noClip then
            for p in pairs(ncOrig) do
                pcall(function() p.CanCollide = true end)
                ncOrig[p] = nil
            end
        end
    end)
    onUnload(function() for p in pairs(ncOrig) do pcall(function() p.CanCollide = true end) end end)

    loop("antivoid", 0.2, function()
        if not S.antiVoid then return end
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if hrp and hrp.Position.Y < -50 then hrp.CFrame = CFrame.new(hrp.Position.X, 100, hrp.Position.Z) end
    end)
    loop("antikb", 0.05, function()
        if not S.antiKb then return end
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if hrp then
            local v = hrp.Velocity
            if v.Y > 15 then hrp.Velocity = Vector3.new(v.X * 0.5, 0, v.Z * 0.5) end
        end
    end)
    bind(lp.Idled, "antiafk", function()
        if DEAD or not S.antiAfk then return end
        VU:CaptureController()
        VU:ClickButton2(Vector2.new(0, 0))
    end)
    loop("infitems", 2, function()
        if not S.infItems then return end
        local bp = lp:FindFirstChild("Backpack")
        if bp then
            for _, it in ipairs(bp:GetChildren()) do
                if it:IsA("Tool") and it:GetAttribute("Count") ~= nil then it:SetAttribute("Count", 999) end
            end
        end
    end)

    -- auto jump / bunny / inf jump
    local lastJump = 0
    bind(RunService.Heartbeat, "autojump", function()
        if DEAD or not (S.autoJump or S.bunnyHop) then return end
        local ch = lp.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return end
        local now = os.clock()
        if now - lastJump < 0.12 then return end
        pcall(function()
            if hum.UseJumpPower then
                if hum.JumpPower < 30 then hum.JumpPower = 50 end
            elseif hum.JumpHeight < 4 then
                hum.JumpHeight = 7.2
            end
            hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
        end)
        local st = hum:GetState()
        local grounded = hum.FloorMaterial ~= Enum.Material.Air
            or st == Enum.HumanoidStateType.Running
            or st == Enum.HumanoidStateType.RunningNoPhysics
            or st == Enum.HumanoidStateType.Landed
        if not grounded then return end
        if S.bunnyHop and not S.autoJump and hum.MoveDirection.Magnitude < 0.1 then return end
        lastJump = now
        pcall(function() hum.Jump = true end)
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
    end)
    bind(UIS.JumpRequest, "infjump", function()
        if DEAD or not S.infJump then return end
        local ch = lp.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end)

    -- fly
    local flyBV
    local function killFly()
        if flyBV then pcall(function() flyBV:Destroy() end); flyBV = nil end
    end
    bind(RunService.Heartbeat, "fly", function()
        if DEAD then return end
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if S.fly and hrp and hum and hum.Health > 0 then
            if not flyBV or flyBV.Parent ~= hrp then
                killFly()
                flyBV = mk("BodyVelocity", {MaxForce = Vector3.new(1e9, 1e9, 1e9), Velocity = Vector3.zero}, hrp)
            end
            local cam = workspace.CurrentCamera
            local md = hum.MoveDirection
            local vel = Vector3.zero
            if cam and md.Magnitude > 0.05 then
                local look = cam.CFrame.LookVector
                local fl = Vector3.new(look.X, 0, look.Z)
                fl = fl.Magnitude > 1e-3 and fl.Unit or Vector3.new(0, 0, -1)
                local fr = Vector3.new(-fl.Z, 0, fl.X)
                vel = look * md:Dot(fl) * S.flySpeed + fr * md:Dot(fr) * S.flySpeed
            end
            if hum.Jump then vel = vel + Vector3.new(0, S.flySpeed, 0) end
            flyBV.Velocity = vel
        elseif flyBV then
            killFly()
        end
    end)
    onUnload(killFly)

    -- waypoint
    X.wpSave = function()
        local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        if hrp then X.wp = hrp.CFrame; notify("Точка сохранена", 1.6) end
    end
    X.wpTp = function()
        local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        if hrp and X.wp then hrp.CFrame = X.wp; notify("ТП к точке", 1.6) else notify("Точка не задана", 1.6) end
    end

    -- lighting
    local lightTouched, fogTouched = false, false
    loop("lighting", 0.5, function()
        if S.fullbright then
            if not lightTouched then
                lightTouched = true
                ORIG.ambient, ORIG.outdoor = Lighting.Ambient, Lighting.OutdoorAmbient
                ORIG.brightness, ORIG.shadows = Lighting.Brightness, Lighting.GlobalShadows
            end
            Lighting.Ambient = Color3.fromRGB(200, 200, 200)
            Lighting.OutdoorAmbient = Color3.fromRGB(200, 200, 200)
            Lighting.Brightness = 3
            Lighting.GlobalShadows = false
        elseif lightTouched then
            Lighting.Ambient, Lighting.OutdoorAmbient = ORIG.ambient, ORIG.outdoor
            Lighting.Brightness, Lighting.GlobalShadows = ORIG.brightness, ORIG.shadows
            lightTouched = false
        end
        if S.noFog then
            if not fogTouched then fogTouched = true; ORIG.fog = Lighting.FogEnd end
            Lighting.FogEnd = 1e6
        elseif fogTouched then
            Lighting.FogEnd = ORIG.fog
            fogTouched = false
        end
        if S.timeOn then Lighting.ClockTime = S.clockTime end
    end)
    onUnload(function()
        if lightTouched then
            Lighting.Ambient, Lighting.OutdoorAmbient = ORIG.ambient, ORIG.outdoor
            Lighting.Brightness, Lighting.GlobalShadows = ORIG.brightness, ORIG.shadows
        end
        if fogTouched then Lighting.FogEnd = ORIG.fog end
    end)

    -- fps boost
    local boost = {on = false, list = {}, post = {}, shadows = true}
    X.setBoost = function(on)
        if on and not boost.on then
            boost.on = true
            boost.shadows = Lighting.GlobalShadows
            pcall(function() Lighting.GlobalShadows = false end)
            pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
            for _, d in ipairs(workspace:GetDescendants()) do
                if (d:IsA("ParticleEmitter") or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles")
                    or d:IsA("Trail") or d:IsA("Beam")) and d.Enabled and d.Name ~= "XhazgTrail" then
                    boost.list[#boost.list + 1] = d
                    pcall(function() d.Enabled = false end)
                end
            end
            for _, d in ipairs(Lighting:GetChildren()) do
                if d:IsA("PostEffect") and d.Enabled then
                    boost.post[#boost.post + 1] = d
                    pcall(function() d.Enabled = false end)
                end
            end
        elseif not on and boost.on then
            boost.on = false
            pcall(function() Lighting.GlobalShadows = boost.shadows end)
            for _, d in ipairs(boost.list) do pcall(function() d.Enabled = true end) end
            for _, d in ipairs(boost.post) do pcall(function() d.Enabled = true end) end
            boost.list, boost.post = {}, {}
        end
    end
    onUnload(function() X.setBoost(false) end)

    -- trail
    local function cleanTrail()
        local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            for _, n in ipairs({"XhazgTrail", "XhazgA0", "XhazgA1"}) do
                local o = hrp:FindFirstChild(n)
                if o then o:Destroy() end
            end
        end
    end
    loop("trail", 0.5, function()
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        local tr = hrp:FindFirstChild("XhazgTrail")
        if S.trail then
            if not tr then
                local a0 = mk("Attachment", {Name = "XhazgA0", Position = Vector3.new(0, 0.8, 0)}, hrp)
                local a1 = mk("Attachment", {Name = "XhazgA1", Position = Vector3.new(0, -0.8, 0)}, hrp)
                tr = mk("Trail", {Name = "XhazgTrail", Attachment0 = a0, Attachment1 = a1, Lifetime = 0.6,
                    LightEmission = 1, MinLength = 0.05,
                    Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1)})}, hrp)
            end
            tr.Color = ColorSequence.new(accent())
        elseif tr then
            cleanTrail()
        end
    end)
    onUnload(cleanTrail)

    -- круги при прыжке
    local function hookChar(ch)
        local hum = ch:WaitForChild("Humanoid", 5)
        if not hum then return end
        bind(hum.StateChanged, "jumpring", function(_, new)
            if DEAD or not S.jumpCircle then return end
            if new == Enum.HumanoidStateType.Jumping then
                local hrp = ch:FindFirstChild("HumanoidRootPart")
                if hrp then X.shock(Vector3.new(hrp.Position.X, groundY(ch, hrp), hrp.Position.Z), 7, accent(), 0.7) end
            end
        end)
    end
    bind(lp.CharacterAdded, "char-hook", function(ch) task.spawn(hookChar, ch) end)
    if lp.Character then task.spawn(hookChar, lp.Character) end

    -- fov / zoom
    local origFov
    bind(RunService.RenderStepped, "fov", function()
        local cam = workspace.CurrentCamera
        if not cam or DEAD then return end
        if S.fovOn then
            if not origFov then origFov = cam.FieldOfView end
            cam.FieldOfView = S.fov
        elseif origFov then
            cam.FieldOfView = origFov
            origFov = nil
        end
    end)
    onUnload(function()
        if origFov and workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = origFov end
        lp.CameraMaxZoomDistance = ORIG.zoom
    end)
    local zoomWas = false
    loop("zoom", 0.5, function()
        if S.zoom ~= zoomWas then
            zoomWas = S.zoom
            lp.CameraMaxZoomDistance = zoomWas and 400 or ORIG.zoom
        end
    end)
end)

-- =====================================================================
-- 6. HUD (watermark, perf, target HUD, radar, crosshair, hit marker)
-- =====================================================================
section("hud", function()
    local wm = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10),
        Size = UDim2.fromOffset(330, 26), BackgroundColor3 = C.bg, BackgroundTransparency = 0.15,
        BorderSizePixel = 0, ZIndex = 90}, sg)
    corner(wm, UDim.new(1, 0))
    themeReg(mk("UIStroke", {Transparency = 0.6, Thickness = 1}, wm), "Color")
    local wmLbl = mk("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, TextColor3 = C.white,
        TextSize = 12, Font = Enum.Font.GothamBold, ZIndex = 91, Text = "xhazg"}, wm)
    loop("watermark", 0.5, function()
        wm.Visible = S.watermark
        if S.watermark then
            wmLbl.Text = string.format("xhazg %s | %dms | %d FPS | K %d | %s", VERSION,
                math.floor(X.pingMs), math.floor(X.fps), X.kills, AUTHOR)
        end
    end)

    local perfLbl = mk("TextLabel", {Size = UDim2.fromOffset(200, 96), Position = UDim2.new(0, 12, 0, 70),
        BackgroundColor3 = C.bg, BackgroundTransparency = 0.25, BorderSizePixel = 0, TextColor3 = C.white,
        TextSize = 11, Font = Enum.Font.Code, TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top, Visible = false, ZIndex = 90, Text = ""}, sg)
    corner(perfLbl, UDim.new(0, 8))
    loop("perfhud", 0.5, function()
        perfLbl.Visible = S.perfHud
        if not S.perfHud then return end
        local mem, hb, inst = 0, 0, 0
        pcall(function() mem = Stats:GetTotalMemoryUsageMb() end)
        pcall(function() hb = Stats.HeartbeatTimeMs end)
        pcall(function() inst = Stats.InstanceCount end)
        local visN = 0
        for _ in pairs(X.vis or {}) do visN = visN + 1 end
        perfLbl.Text = string.format(" FPS   %d\n PING  %d ms\n MEM   %d MB\n HB    %.1f ms\n INST  %d\n VIS   %d  ERR %d",
            math.floor(X.fps), math.floor(X.pingMs), math.floor(mem), hb, inst, visN, ERR.count)
    end)

    local thud = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 48),
        Size = UDim2.fromOffset(220, 54), BackgroundColor3 = C.bg, BackgroundTransparency = 0.1,
        BorderSizePixel = 0, Visible = false, ZIndex = 90}, sg)
    corner(thud, UDim.new(0, 10))
    themeReg(mk("UIStroke", {Transparency = 0.6}, thud), "Color")
    local thName = mk("TextLabel", {Size = UDim2.new(1, -16, 0, 20), Position = UDim2.fromOffset(8, 6), BackgroundTransparency = 1,
        TextColor3 = C.white, TextSize = 13, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 91}, thud)
    local thBarBg = mk("Frame", {Size = UDim2.new(1, -16, 0, 8), Position = UDim2.fromOffset(8, 30), BackgroundColor3 = C.off,
        BorderSizePixel = 0, ZIndex = 91}, thud)
    corner(thBarBg, UDim.new(1, 0))
    local thFill = mk("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.white, BorderSizePixel = 0, ZIndex = 92}, thBarBg)
    corner(thFill, UDim.new(1, 0))
    local thHp = mk("TextLabel", {Size = UDim2.new(1, -16, 0, 12), Position = UDim2.fromOffset(8, 40), BackgroundTransparency = 1,
        TextColor3 = C.sub, TextSize = 10, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 91}, thud)
    local thCur = 1
    loop("target-hud", 0.05, function()
        local show = false
        local t = X.target
        if S.targetHud and t and t.Parent and os.clock() - X.targetClock < 1.5 then
            local hum = t:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                show = true
                local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                thCur = thCur + (ratio - thCur) * 0.3
                thFill.Size = UDim2.new(thCur, 0, 1, 0)
                thFill.BackgroundColor3 = accent()
                thName.Text = t.Name
                thHp.Text = string.format("%d / %d", math.floor(hum.Health + 0.5), math.floor(hum.MaxHealth))
            end
        end
        thud.Visible = show
    end)

    -- radar
    local R = 56
    local radar = mk("Frame", {Position = UDim2.new(0, 12, 0, 180), Size = UDim2.fromOffset(R * 2, R * 2),
        BackgroundColor3 = C.bg, BackgroundTransparency = 0.3, BorderSizePixel = 0, Visible = false,
        ZIndex = 90, ClipsDescendants = true}, sg)
    corner(radar, UDim.new(1, 0))
    themeReg(mk("UIStroke", {Thickness = 1.5, Transparency = 0.4}, radar), "Color")
    mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = C.white, BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 91}, radar)
    mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 1, 1, 0),
        BackgroundColor3 = C.white, BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 91}, radar)
    corner(mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(6, 6),
        BackgroundColor3 = C.white, BorderSizePixel = 0, ZIndex = 93}, radar), UDim.new(1, 0))
    local dots = {}
    loop("radar", 0.1, function()
        radar.Visible = S.radar
        if not S.radar then return end
        local cam = workspace.CurrentCamera
        local myHrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        if not cam or not myHrp then return end
        local look = cam.CFrame.LookVector
        local fl = Vector3.new(look.X, 0, look.Z)
        fl = fl.Magnitude > 1e-3 and fl.Unit or Vector3.new(0, 0, -1)
        local fr = Vector3.new(-fl.Z, 0, fl.X)
        local col = accent()
        local seen = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            local char = plr.Character
            local hrp = plr ~= lp and char and char:FindFirstChild("HumanoidRootPart")
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hrp and hum and hum.Health > 0 then
                seen[plr] = true
                local rel = hrp.Position - myHrp.Position
                local rx, rz = rel:Dot(fr), rel:Dot(fl)
                local dist = math.sqrt(rx * rx + rz * rz)
                local d = dots[plr]
                if dist <= S.radarRange then
                    if not d then
                        d = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(6, 6),
                            BorderSizePixel = 0, ZIndex = 92}, radar)
                        corner(d, UDim.new(1, 0))
                        dots[plr] = d
                    end
                    local k = (R - 4) / S.radarRange
                    d.Position = UDim2.fromOffset(R + rx * k, R - rz * k)
                    local isT = X.target == char and os.clock() - X.targetClock < 1.5
                    d.BackgroundColor3 = isT and Color3.fromRGB(255, 80, 80) or col
                    d.Size = isT and UDim2.fromOffset(8, 8) or UDim2.fromOffset(6, 6)
                    d.Visible = true
                elseif d then
                    d.Visible = false
                end
            end
        end
        for plr, d in pairs(dots) do
            if not seen[plr] then d:Destroy(); dots[plr] = nil end
        end
    end)

    -- crosshair
    local cross = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Visible = false, ZIndex = 95}, sg)
    local crossParts = {}
    for _, d in ipairs({{0, -9, 2, 7}, {0, 9, 2, 7}, {-9, 0, 7, 2}, {9, 0, 7, 2}, {0, 0, 2, 2}}) do
        crossParts[#crossParts + 1] = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, d[1], 0.5, d[2]),
            Size = UDim2.fromOffset(d[3], d[4]), BorderSizePixel = 0, ZIndex = 95}, cross)
    end
    loop("crosshair", 0.1, function()
        cross.Visible = S.crosshair
        if S.crosshair then
            local col = accent()
            for _, p in ipairs(crossParts) do p.BackgroundColor3 = col end
        end
    end)

    -- hit marker (красный при килле)
    X.hitMarker = function(isKill)
        if not S.hitMarker then return end
        local col = isKill and Color3.fromRGB(255, 80, 80) or C.white
        local holder = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(60, 60), BackgroundTransparency = 1, ZIndex = 96}, sg)
        for i = 1, 4 do
            local ang = math.rad(45 + (i - 1) * 90)
            local r0, r1 = 8, 8 + (isKill and 18 or 11)
            local b = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.new(0.5, math.cos(ang) * r0, 0.5, math.sin(ang) * r0),
                Size = UDim2.fromOffset(isKill and 12 or 9, 2), Rotation = math.deg(ang),
                BackgroundColor3 = col, BorderSizePixel = 0, ZIndex = 96}, holder)
            TweenService:Create(b, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Position = UDim2.new(0.5, math.cos(ang) * r1, 0.5, math.sin(ang) * r1), BackgroundTransparency = 1}):Play()
        end
        task.delay(0.3, function() if holder then holder:Destroy() end end)
    end
end)

-- =====================================================================
-- 7. QUICK BUTTONS + CONFIG
-- =====================================================================
section("quick-config", function()
    local quick = {}
    X.quick = quick
    local function killQuick(name)
        if quick[name] then
            pcall(function() quick[name].btn:Destroy() end)
            quick[name] = nil
        end
    end
    local function makeQuick(name, label, onTap, isOn)
        if quick[name] then return end
        local count = 0
        for _ in pairs(quick) do count = count + 1 end
        local btn = mk("TextButton", {Size = UDim2.fromOffset(46, 46),
            Position = UDim2.new(0, 80 + math.floor(count / 6) * 56, 0.5, -150 + (count % 6) * 56),
            BackgroundColor3 = C.bg, BackgroundTransparency = 0.1, BorderSizePixel = 0, Text = label, TextColor3 = C.white,
            TextSize = 11, Font = Enum.Font.GothamBold, Active = true, AutoButtonColor = false, ZIndex = 80}, sg)
        corner(btn, UDim.new(1, 0))
        themeReg(mk("UIStroke", {Thickness = 2, Transparency = 0.2}, btn), "Color")
        makeDrag(btn, btn, onTap)
        quick[name] = {btn = btn, isOn = isOn}
    end
    X.makeQuick, X.killQuick = makeQuick, killQuick
    loop("quick-state", 0.2, function()
        for _, q in pairs(quick) do
            if q.btn.Parent then
                local on = false
                if q.isOn then
                    local ok, r = pcall(q.isOn)
                    on = ok and r and true or false
                end
                q.btn.BackgroundColor3 = on and C.on or C.bg
                q.btn.TextColor3 = on and C.black or C.white
            end
        end
    end)
    onUnload(function() for name in pairs(quick) do killQuick(name) end end)

    X.toolTap = function(pred)
        return function()
            task.spawn(function()
                local ch = lp.Character
                local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                if not hum then return end
                local held = ch:FindFirstChildOfClass("Tool")
                if held and pred(held) then
                    pcall(function() hum:UnequipTools() end)
                else
                    local it = X.findFirst(pred)
                    if it then X.equip(it) else notify("Предмет не найден", 1.5) end
                end
            end)
        end
    end
    X.toolOn = function(pred)
        return function()
            local ch = lp.Character
            local t = ch and ch:FindFirstChildOfClass("Tool")
            return (t ~= nil and pred(t)) and true or false
        end
    end

    X.QUICK_DEFS = {
        {key = "btnPearl", name = "pearl", label = "PRL", text = "Перл", pk = "pearl"},
        {key = "btnApple", name = "apple", label = "APL", text = "Яблоко", pk = "apple"},
        {key = "btnSword", name = "sword", label = "SWD", text = "Меч", pk = "sword"},
        {key = "btnWeb", name = "web", label = "WEB", text = "Паутина", pk = "web"},
        {key = "btnTotem", name = "totem", label = "TTM", text = "Тотем", pk = "totem"},
    }
    X.FEATURE_DEFS = {
        {key = "btnKA", name = "ka", label = "KA", text = "Killaura v1", flag = "killaura"},
        {key = "btnKA2", name = "ka2", label = "KA2", text = "Killaura v2", flag = "ka2"},
        {key = "btnKA3", name = "ka3", label = "KA3", text = "Killaura v3", flag = "ka3"},
        {key = "btnJump", name = "jmp", label = "JMP", text = "Auto Jump", flag = "autoJump"},
        {key = "btnEsp", name = "esp", label = "ESP", text = "ESP", flag = "esp"},
        {key = "btnFly", name = "fly", label = "FLY", text = "Fly", flag = "fly"},
    }

    -- ===== профили настроек =====
    local VOLATILE = {killaura = true, ka2 = true, ka3 = true, fly = true, noClip = true}
    local SKIP = {profile = true}
    local function profilePath(i) return EXE.dir .. "/profile" .. (i + 1) .. ".json" end
    local function readRaw(path)
        if EXE.fs then
            local ok, r = pcall(function() if isfile(path) then return readfile(path) end end)
            return ok and r or nil
        end
        return genv.XhazgStore[path]
    end
    local function writeRaw(path, data)
        if EXE.fs then return (pcall(writefile, path, data)) end
        genv.XhazgStore[path] = data
        return true
    end
    X.readRaw = readRaw

    local function serialize()
        local d = {}
        for k, v in pairs(S) do
            local t = type(v)
            if (t == "boolean" or t == "number") and not SKIP[k] and not tostring(k):find("^btn") then d[k] = v end
        end
        d.__binds = binds
        return HttpService:JSONEncode(d)
    end

    local function applyAfterLoad()
        if X.applyFpsCap then X.applyFpsCap() end
        if X.setBoost then X.setBoost(S.fpsBoost) end
        scale.Scale = S.uiScale / 100
        if X.applyAllHB then X.applyAllHB() end
        local c = X.THEME_COLORS[S.theme + 1] or X.THEME_COLORS[1]
        C.on = c
        for _, t in ipairs(themed) do
            if t[1].Parent then pcall(function() t[1][t[2]] = c end) end
        end
        if X.refreshUI then X.refreshUI() end
    end

    X.saveProfile = function(i, silent)
        local ok = writeRaw(profilePath(i), serialize())
        writeRaw(EXE.dir .. "/last.txt", tostring(i))
        if not silent then notify(ok and ("Профиль " .. (i + 1) .. " сохранён") or "Ошибка сохранения", 2) end
        return ok
    end

    X.loadProfile = function(i, silent)
        local raw = readRaw(profilePath(i))
        if not raw then
            if not silent then notify("Профиль " .. (i + 1) .. " пуст", 2) end
            return false
        end
        local ok, d = pcall(function() return HttpService:JSONDecode(raw) end)
        if not ok or type(d) ~= "table" then
            logErr("config", d)
            if not silent then notify("Файл профиля повреждён", 2.5) end
            return false
        end
        for k, v in pairs(d) do
            if k == "__binds" and type(v) == "table" then
                for a, key in pairs(v) do
                    if binds[a] ~= nil and type(key) == "string" then binds[a] = key end
                end
            elseif S[k] ~= nil and type(S[k]) == type(v) and not SKIP[k] and not tostring(k):find("^btn") then
                S[k] = v
            end
        end
        for k in pairs(VOLATILE) do S[k] = false end
        S.profile = i
        applyAfterLoad()
        if not silent then notify("Профиль " .. (i + 1) .. " загружен", 2) end
        return true
    end

    X.resetAll = function()
        for k, v in pairs(DEFAULTS) do S[k] = v end
        for k, v in pairs(X.DEFAULT_BINDS) do binds[k] = v end
        for name in pairs(quick) do killQuick(name) end
        applyAfterLoad()
        notify("Настройки сброшены", 2)
    end
    X.applyAfterLoad = applyAfterLoad

    local acc = 0
    loop("autosave", 1, function()
        acc = acc + 1
        if S.autoSave and acc >= 20 then
            acc = 0
            X.saveProfile(S.profile, true)
        end
    end)
end)

-- =====================================================================
-- 8. PANEL (UI, вкладки, клавиши)
-- =====================================================================
section("panel", function()
    local MF, mfScale, scroll, sContent
    local tabButtons, activeTab = {}, 1
    local setTabActive, rawRender
    local listening
    local closing = false

    local function setPanel(open)
        if open then
            closing = false
            MF.Visible = true
            mfScale.Scale = 0.88
            TweenService:Create(mfScale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
            if X.refreshUI then X.refreshUI() end
        else
            closing = true
            TweenService:Create(mfScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0.88}):Play()
            task.delay(0.13, function() if closing then MF.Visible = false end end)
        end
    end
    local function togglePanel()
        if MF.Visible and not closing then setPanel(false) else setPanel(true) end
    end

    local openBtn = mk("TextButton", {Size = UDim2.fromOffset(50, 50), Position = UDim2.new(0, 15, 0.5, -25),
        BackgroundColor3 = C.bg, BackgroundTransparency = 0.05, BorderSizePixel = 0, Text = "≡",
        TextColor3 = C.white, TextSize = 24, Font = Enum.Font.GothamBold, Active = true, ZIndex = 100}, sg)
    corner(openBtn, UDim.new(1, 0))
    themeReg(mk("UIStroke", {Thickness = 2}, openBtn), "Color")
    makeDrag(openBtn, openBtn, togglePanel)

    MF = mk("Frame", {Size = UDim2.fromOffset(540, 440), Position = UDim2.new(0.5, -270, 0.5, -220),
        BackgroundColor3 = C.bg, BorderSizePixel = 0, Visible = false, Active = true,
        ClipsDescendants = true, ZIndex = 50}, sg)
    corner(MF, UDim.new(0, 12))
    themeReg(mk("UIStroke", {Thickness = 1.5, Transparency = 0.5}, MF), "Color")
    mfScale = mk("UIScale", {Scale = 1}, MF)

    local hdr = mk("Frame", {Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = C.panel, BorderSizePixel = 0,
        Active = true, ZIndex = 51}, MF)
    corner(hdr, UDim.new(0, 12))
    mk("TextLabel", {Size = UDim2.new(1, -80, 1, 0), Position = UDim2.fromOffset(16, 0), BackgroundTransparency = 1,
        Text = "xhazg " .. VERSION .. "  ·  " .. AUTHOR, TextColor3 = C.white, TextSize = 14,
        Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 52}, hdr)
    local closeBtn = mk("TextButton", {Size = UDim2.fromOffset(32, 24), Position = UDim2.new(1, -40, 0, 8),
        BackgroundColor3 = C.white, BorderSizePixel = 0, Text = "X", TextColor3 = C.black, TextSize = 12,
        Font = Enum.Font.GothamBold, ZIndex = 52}, hdr)
    corner(closeBtn, UDim.new(0, 6))
    onClick(closeBtn, function() setPanel(false) end)
    makeDrag(hdr, MF, nil)

    local tabs = mk("Frame", {Size = UDim2.new(1, -16, 0, 70), Position = UDim2.fromOffset(8, 44),
        BackgroundTransparency = 1, ZIndex = 51}, MF)
    local tabNames = {"Combat", "Auto", "Visual", "Misc", "Кнопки", "Keys", "Config", "Info"}

    setTabActive = function(i)
        for j, bb in ipairs(tabButtons) do
            bb.BackgroundColor3 = (j == i) and C.on or C.row
            bb.TextColor3 = (j == i) and C.black or C.text
        end
    end

    local function renderSection(idx)
        rawRender(idx)
        if MF.Visible then
            sContent.Position = UDim2.fromOffset(0, 14)
            TweenService:Create(sContent, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                {Position = UDim2.fromOffset(0, 0)}):Play()
        end
    end

    for i, name in ipairs(tabNames) do
        local row, col = math.floor((i - 1) / 4), (i - 1) % 4
        local b = mk("TextButton", {Size = UDim2.new(0.25, -4, 0, 30), Position = UDim2.new(col * 0.25, col, 0, row * 34),
            BackgroundColor3 = C.row, BorderSizePixel = 0, Text = name, TextColor3 = C.text, TextSize = 10,
            Font = Enum.Font.GothamBold, ZIndex = 52}, tabs)
        corner(b, UDim.new(0, 6))
        tabButtons[i] = b
        onClick(b, function()
            activeTab = i
            setTabActive(i)
            local ok, err = pcall(renderSection, i)
            if not ok then logErr("tab" .. i, err) end
        end)
    end

    scroll = mk("ScrollingFrame", {Size = UDim2.new(1, -16, 1, -124), Position = UDim2.fromOffset(8, 118),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5,
        CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y, ClipsDescendants = true, ZIndex = 51}, MF)
    themeReg(scroll, "ScrollBarImageColor3")
    sContent = mk("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1, ZIndex = 51}, scroll)
    mk("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, sContent)

    X.refreshUI = function()
        setTabActive(activeTab)
        if MF.Visible then
            local ok, err = pcall(renderSection, activeTab)
            if not ok then logErr("render", err) end
        end
    end

    local function clearContent()
        for _, c in ipairs(sContent:GetChildren()) do
            if c:IsA("GuiObject") then c:Destroy() end
        end
    end
    local function addSection(text)
        mk("TextLabel", {Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Text = text, TextColor3 = C.sub,
            TextSize = 11, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true, ZIndex = 52}, sContent)
    end
    local function addToggle(label, initial, cb)
        local row = mk("TextButton", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.row, BorderSizePixel = 0,
            Text = "", AutoButtonColor = false, ZIndex = 52}, sContent)
        corner(row, UDim.new(0, 8))
        mk("TextLabel", {Size = UDim2.new(1, -70, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
            Text = label, TextColor3 = C.text, TextSize = 11, Font = Enum.Font.Gotham,
            TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 53}, row)
        local sw = mk("Frame", {Size = UDim2.fromOffset(40, 20), Position = UDim2.new(1, -52, 0.5, -10),
            BackgroundColor3 = initial and C.on or C.off, BorderSizePixel = 0, ZIndex = 53}, row)
        corner(sw, UDim.new(1, 0))
        local knob = mk("Frame", {Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(initial and 22 or 2, 2),
            BackgroundColor3 = initial and C.black or Color3.fromRGB(190, 190, 190), BorderSizePixel = 0, ZIndex = 54}, sw)
        corner(knob, UDim.new(1, 0))
        local state = initial or false
        onClick(row, function()
            state = not state
            sw.BackgroundColor3 = state and C.on or C.off
            knob.BackgroundColor3 = state and C.black or Color3.fromRGB(190, 190, 190)
            TweenService:Create(knob, TweenInfo.new(0.15), {Position = UDim2.fromOffset(state and 22 or 2, 2)}):Play()
            cb(state)
            notify(label .. ": " .. (state and "ON" or "OFF"), 1.6)
        end)
    end
    local function addSlider(label, min, max, initial, cb, step)
        step = step or 1
        local frame = mk("Frame", {Size = UDim2.new(1, 0, 0, 50), BackgroundColor3 = C.row, BorderSizePixel = 0, ZIndex = 52}, sContent)
        corner(frame, UDim.new(0, 8))
        mk("TextLabel", {Size = UDim2.new(1, -130, 0, 22), Position = UDim2.fromOffset(12, 4), BackgroundTransparency = 1,
            Text = label, TextColor3 = C.text, TextSize = 11, Font = Enum.Font.Gotham,
            TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 53}, frame)
        local valLbl = mk("TextLabel", {Size = UDim2.fromOffset(50, 22), Position = UDim2.new(1, -62, 0, 4),
            BackgroundTransparency = 1, Text = tostring(math.floor(initial)), TextColor3 = C.white, TextSize = 11,
            Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 53}, frame)
        local function mkBtn(