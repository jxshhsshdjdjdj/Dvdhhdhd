-- xhazg v53 — pulse-style visuals, fixed auto jump, fixed quick buttons
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local VU = game:GetService("VirtualUser")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")
local lp = Players.LocalPlayer

local DEAD = false
local conns = {}
local function track(c)
    if DEAD then pcall(function() c:Disconnect() end) return c end
    conns[#conns+1] = c
    return c
end

print("[XHAZG] v53 loading")

-- ===== PALETTE =====
local C = {
    bg = Color3.fromRGB(10, 10, 10), panel = Color3.fromRGB(22, 22, 22),
    row = Color3.fromRGB(28, 28, 28), btn = Color3.fromRGB(42, 42, 42),
    off = Color3.fromRGB(60, 60, 60), on = Color3.fromRGB(240, 240, 240),
    text = Color3.fromRGB(235, 235, 235), sub = Color3.fromRGB(150, 150, 150),
    black = Color3.fromRGB(0, 0, 0), white = Color3.fromRGB(255, 255, 255),
}

-- ===== STATE =====
local S = {
    killaura = false, aim = true, silentAim = false, hitbox = true, hitboxSize = 2,
    crits = false, noDelay = false, reach = 9.6, mode = 1, targetHud = true,
    esp = false, nametag = true, chams = false,
    halo = true, headStyle = 1, footRing = true, accent = 0, hitFx = 0,
    watermark = true, trail = false, jumpCircle = true,
    fovOn = false, fov = 90, zoom = false,
    totem = false, apple = false, autoHeal = false, autoArmor = false,
    speedOn = false, walkSpeed = 16, autoJump = false, bunnyHop = false,
    infItems = false, antiVoid = false, antiKb = false, antiAfk = true,
    fullbright = false, noClip = false,
    totemThreshold = 2, appleThreshold = 12,
    btnPearl = false, btnApple = false, btnSword = false, btnWeb = false, btnTotem = false,
    btnKA = false, btnJump = false, btnEsp = false,
}

local modes = {
    [0] = {speed = 0.67, hits = 1, reach = 9.6},
    [1] = {speed = 1.6,  hits = 1, reach = 12},
    [2] = {speed = 2.5,  hits = 3, reach = 16},
}

local ACCENT_NAMES = {"Белый", "Красный", "Розовый", "Фиолетовый", "Голубой", "Радуга"}
local ACCENT_COLORS = {
    Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 70, 70),
    Color3.fromRGB(255, 120, 190), Color3.fromRGB(170, 110, 255),
    Color3.fromRGB(90, 200, 255),
}
local function accent()
    if S.accent == 5 then return Color3.fromHSV((os.clock() * 0.25) % 1, 0.75, 1) end
    return ACCENT_COLORS[S.accent + 1] or C.white
end

-- ===== GUI =====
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

local sg = Instance.new("ScreenGui")
sg.Name = "XhazgPanel"
sg.IgnoreGuiInset = true
sg.DisplayOrder = 999
sg.ResetOnSpawn = false
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local okParent = pcall(function() sg.Parent = parent end)
if not okParent or not sg.Parent then sg.Parent = lp:WaitForChild("PlayerGui") end
print("[XHAZG] gui ok")

local scale = Instance.new("UIScale")
scale.Scale = 0.7
scale.Parent = sg

-- ===== FORWARD DECLARATIONS =====
local MF, tabButtons, activeTab, renderSection, setTabActive
tabButtons = {}
activeTab = 1

local function onClick(gui, cb)
    local fired = false
    local function fire()
        if DEAD or fired then return end
        fired = true
        task.delay(0.15, function() fired = false end)
        cb()
    end
    pcall(function() track(gui.Activated:Connect(fire)) end)
    pcall(function() track(gui.MouseButton1Click:Connect(fire)) end)
end

-- ===== DRAG + TAP (по конкретному касанию, джойстик не мешает) =====
local function makeDrag(handle, target, onTap)
    local dragging, dragInput, dragStart, startPos, moved = false, nil, nil, nil, false
    track(handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            moved = false
            dragStart = input.Position
            startPos = target.Position
            local c
            c = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    c:Disconnect()
                    dragging = false
                    if not moved and onTap and not DEAD then onTap() end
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
                target.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + d.X,
                    startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end
    end))
end

-- ===== ОТКРЫВАЛКА =====
local function togglePanel()
    if DEAD or not MF then return end
    MF.Visible = not MF.Visible
    print("[XHAZG] panel: " .. (MF.Visible and "open" or "close"))
    if MF.Visible then
        if setTabActive then setTabActive(activeTab) end
        if renderSection then
            local ok, err = pcall(renderSection, activeTab)
            if not ok then print("[XHAZG] render err: " .. tostring(err)) end
        end
    end
end

local openBtn = Instance.new("TextButton")
openBtn.Size = UDim2.fromOffset(50, 50)
openBtn.Position = UDim2.new(0, 15, 0.5, -25)
openBtn.BackgroundColor3 = C.bg
openBtn.BackgroundTransparency = 0.05
openBtn.BorderSizePixel = 0
openBtn.Text = "≡"
openBtn.TextColor3 = C.white
openBtn.TextSize = 24
openBtn.Font = Enum.Font.GothamBold
openBtn.Active = true
openBtn.ZIndex = 100
openBtn.Parent = sg
do
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = openBtn
    local s = Instance.new("UIStroke"); s.Color = C.white; s.Thickness = 2; s.Parent = openBtn
end
makeDrag(openBtn, openBtn, togglePanel)
print("[XHAZG] openBtn created")

-- ===== ПАНЕЛЬ =====
MF = Instance.new("Frame")
MF.Size = UDim2.fromOffset(540, 440)
MF.Position = UDim2.new(0.5, -270, 0.5, -220)
MF.BackgroundColor3 = C.bg
MF.BorderSizePixel = 0
MF.Visible = false
MF.Active = true
MF.ClipsDescendants = true
MF.ZIndex = 50
MF.Parent = sg
do
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 12); c.Parent = MF
    local s = Instance.new("UIStroke"); s.Color = C.white; s.Thickness = 1.5; s.Transparency = 0.5; s.Parent = MF
end

local hdr = Instance.new("Frame")
hdr.Size = UDim2.new(1, 0, 0, 40)
hdr.BackgroundColor3 = C.panel
hdr.BorderSizePixel = 0
hdr.Active = true
hdr.ZIndex = 51
hdr.Parent = MF
do
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 12); c.Parent = hdr
end

local hdrLbl = Instance.new("TextLabel")
hdrLbl.Size = UDim2.new(1, -80, 1, 0)
hdrLbl.Position = UDim2.fromOffset(16, 0)
hdrLbl.BackgroundTransparency = 1
hdrLbl.Text = "xhazg v53"
hdrLbl.TextColor3 = C.white
hdrLbl.TextSize = 14
hdrLbl.Font = Enum.Font.GothamBold
hdrLbl.TextXAlignment = Enum.TextXAlignment.Left
hdrLbl.ZIndex = 52
hdrLbl.Parent = hdr

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.fromOffset(32, 24)
closeBtn.Position = UDim2.new(1, -40, 0, 8)
closeBtn.BackgroundColor3 = C.white
closeBtn.BorderSizePixel = 0
closeBtn.Text = "X"
closeBtn.TextColor3 = C.black
closeBtn.TextSize = 12
closeBtn.Font = Enum.Font.GothamBold
closeBtn.ZIndex = 52
closeBtn.Parent = hdr
do
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 6); c.Parent = closeBtn
end
onClick(closeBtn, function() MF.Visible = false end)
makeDrag(hdr, MF, nil)

-- ===== ТАБЫ =====
local tabs = Instance.new("Frame")
tabs.Size = UDim2.new(1, -16, 0, 70)
tabs.Position = UDim2.fromOffset(8, 44)
tabs.BackgroundTransparency = 1
tabs.ZIndex = 51
tabs.Parent = MF

local tabNames = {"Combat", "Auto", "Visual", "Misc", "Кнопки", "Info"}

setTabActive = function(i)
    for j, bb in ipairs(tabButtons) do
        bb.BackgroundColor3 = (j == i) and C.on or C.row
        bb.TextColor3 = (j == i) and C.black or C.text
    end
end

for i, name in ipairs(tabNames) do
    local row = math.floor((i - 1) / 3)
    local col = (i - 1) % 3
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1/3, -4, 0, 30)
    b.Position = UDim2.new(col * (1/3), col * 6, 0, row * 34)
    b.BackgroundColor3 = C.row
    b.BorderSizePixel = 0
    b.Text = name
    b.TextColor3 = C.text
    b.TextSize = 10
    b.Font = Enum.Font.GothamBold
    b.ZIndex = 52
    b.Parent = tabs
    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 6); bc.Parent = b
    tabButtons[i] = b
    onClick(b, function()
        activeTab = i
        setTabActive(i)
        local ok, err = pcall(renderSection, i)
        if not ok then print("[XHAZG] tab render err: " .. tostring(err)) end
    end)
end

-- ===== КОНТЕНТ =====
local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, -16, 1, -124)
scroll.Position = UDim2.fromOffset(8, 118)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 5
scroll.ScrollBarImageColor3 = C.white
scroll.CanvasSize = UDim2.fromOffset(0, 0)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.ScrollingDirection = Enum.ScrollingDirection.Y
scroll.ClipsDescendants = true
scroll.ZIndex = 51
scroll.Parent = MF

local sContent = Instance.new("Frame")
sContent.Size = UDim2.new(1, 0, 0, 0)
sContent.AutomaticSize = Enum.AutomaticSize.Y
sContent.BackgroundTransparency = 1
sContent.ZIndex = 51
sContent.Parent = scroll

local sLayout = Instance.new("UIListLayout")
sLayout.Padding = UDim.new(0, 4)
sLayout.SortOrder = Enum.SortOrder.LayoutOrder
sLayout.Parent = sContent

local function clearContent()
    for _, c in ipairs(sContent:GetChildren()) do
        if c:IsA("GuiObject") then c:Destroy() end
    end
end

local function addSection(text)
    local t = Instance.new("TextLabel")
    t.Size = UDim2.new(1, 0, 0, 26)
    t.BackgroundTransparency = 1
    t.Text = text
    t.TextColor3 = C.sub
    t.TextSize = 11
    t.Font = Enum.Font.GothamBold
    t.TextXAlignment = Enum.TextXAlignment.Left
    t.ZIndex = 52
    t.Parent = sContent
end

local function addToggle(label, initial, cb)
    local row = Instance.new("TextButton")
    row.Size = UDim2.new(1, 0, 0, 34)
    row.BackgroundColor3 = C.row
    row.BorderSizePixel = 0
    row.Text = ""
    row.AutoButtonColor = false
    row.ZIndex = 52
    row.Parent = sContent
    local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 8); rc.Parent = row

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -70, 1, 0)
    lbl.Position = UDim2.fromOffset(12, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = C.text
    lbl.TextSize = 11
    lbl.Font = Enum.Font.Gotham
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 53
    lbl.Parent = row

    local sw = Instance.new("Frame")
    sw.Size = UDim2.fromOffset(40, 20)
    sw.Position = UDim2.new(1, -52, 0.5, -10)
    sw.BackgroundColor3 = initial and C.on or C.off
    sw.BorderSizePixel = 0
    sw.ZIndex = 53
    sw.Parent = row
    local swc = Instance.new("UICorner"); swc.CornerRadius = UDim.new(1, 0); swc.Parent = sw

    local knob = Instance.new("Frame")
    knob.Size = UDim2.fromOffset(16, 16)
    knob.Position = UDim2.fromOffset(initial and 22 or 2, 2)
    knob.BackgroundColor3 = initial and C.black or Color3.fromRGB(190, 190, 190)
    knob.BorderSizePixel = 0
    knob.ZIndex = 54
    knob.Parent = sw
    local knc = Instance.new("UICorner"); knc.CornerRadius = UDim.new(1, 0); knc.Parent = knob

    local state = initial or false
    onClick(row, function()
        state = not state
        sw.BackgroundColor3 = state and C.on or C.off
        knob.BackgroundColor3 = state and C.black or Color3.fromRGB(190, 190, 190)
        TweenService:Create(knob, TweenInfo.new(0.15), {Position = UDim2.fromOffset(state and 22 or 2, 2)}):Play()
        cb(state)
    end)
end

local function addSlider(label, min, max, initial, cb)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 0, 50)
    frame.BackgroundColor3 = C.row
    frame.BorderSizePixel = 0
    frame.ZIndex = 52
    frame.Parent = sContent
    local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(0, 8); fc.Parent = frame

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -130, 0, 22)
    lbl.Position = UDim2.fromOffset(12, 4)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = C.text
    lbl.TextSize = 11
    lbl.Font = Enum.Font.Gotham
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 53
    lbl.Parent = frame

    local valLbl = Instance.new("TextLabel")
    valLbl.Size = UDim2.fromOffset(50, 22)
    valLbl.Position = UDim2.new(1, -62, 0, 4)
    valLbl.BackgroundTransparency = 1
    valLbl.Text = tostring(math.floor(initial))
    valLbl.TextColor3 = C.white
    valLbl.TextSize = 11
    valLbl.Font = Enum.Font.GothamBold
    valLbl.TextXAlignment = Enum.TextXAlignment.Right
    valLbl.ZIndex = 53
    valLbl.Parent = frame

    local function mk(txt, x)
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(40, 22)
        b.Position = UDim2.new(1, x, 0, 24)
        b.BackgroundColor3 = C.btn
        b.BorderSizePixel = 0
        b.Text = txt
        b.TextColor3 = C.text
        b.TextSize = 14
        b.Font = Enum.Font.GothamBold
        b.ZIndex = 53
        b.Parent = frame
        local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 5); bc.Parent = b
        return b
    end
    local bMinus, bPlus = mk("-", -112), mk("+", -66)

    local value = initial
    local function setV(v)
        v = math.clamp(v, min, max)
        value = v
        valLbl.Text = tostring(math.floor(v))
        cb(v)
    end
    onClick(bMinus, function() setV(value - 1) end)
    onClick(bPlus, function() setV(value + 1) end)
end

local function addChooser(label, options, initial, cb)
    local row = Instance.new("TextButton")
    row.Size = UDim2.new(1, 0, 0, 34)
    row.BackgroundColor3 = C.row
    row.BorderSizePixel = 0
    row.Text = ""
    row.AutoButtonColor = false
    row.ZIndex = 52
    row.Parent = sContent
    local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 8); rc.Parent = row

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -140, 1, 0)
    lbl.Position = UDim2.fromOffset(12, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = C.text
    lbl.TextSize = 11
    lbl.Font = Enum.Font.Gotham
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 53
    lbl.Parent = row

    local valLbl = Instance.new("TextLabel")
    valLbl.Size = UDim2.new(0, 110, 1, 0)
    valLbl.Position = UDim2.new(1, -122, 0, 0)
    valLbl.BackgroundTransparency = 1
    valLbl.Text = options[(initial or 0) + 1] or options[1]
    valLbl.TextColor3 = C.white
    valLbl.TextSize = 11
    valLbl.Font = Enum.Font.GothamMedium
    valLbl.TextXAlignment = Enum.TextXAlignment.Right
    valLbl.ZIndex = 53
    valLbl.Parent = row

    local idx = initial or 0
    onClick(row, function()
        idx = (idx + 1) % #options
        valLbl.Text = options[idx + 1]
        cb(idx, options[idx + 1])
    end)
end

local function addButton(text, color, cb, textColor)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 40)
    b.BackgroundColor3 = color
    b.BorderSizePixel = 0
    b.Text = text
    b.TextColor3 = textColor or C.white
    b.TextSize = 13
    b.Font = Enum.Font.GothamBold
    b.ZIndex = 52
    b.Parent = sContent
    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 8); bc.Parent = b
    onClick(b, cb)
end

-- ===== ЯДРО =====
local function findFirst(pred)
    local dirs = {lp:FindFirstChild("Backpack"), lp:FindFirstChild("StarterGear"), lp.Character}
    for _, dir in ipairs(dirs) do
        if dir then
            for _, it in ipairs(dir:GetChildren()) do
                if it:IsA("Tool") and pred(it) then return it end
            end
        end
    end
    return nil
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

local function equip(tool)
    if not tool then return false end
    local ch = lp.Character
    if not ch then return false end
    local hum = ch:FindFirstChildOfClass("Humanoid")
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

local function eatApple()
    local a = findFirst(isApple)
    if not a then return false end
    if not equip(a) then return false end
    task.wait(0.1)
    local eatRemote = RS:FindFirstChild("EatGoldenApple")
    if eatRemote then pcall(function() eatRemote:FireServer(a) end) end
    local dur = a:GetAttribute("EatingDuration") or 1.45
    pcall(function() a:Activate() end)
    task.wait(dur + 0.1)
    pcall(function() a:Deactivate() end)
    return true
end

local function fireAttack()
    local cam = workspace.CurrentCamera
    if not cam then return end
    pcall(function()
        VU:Button1Down(Vector2.new(0.5, 0.5), cam.CFrame)
        task.wait(0.01)
        VU:Button1Up(Vector2.new(0.5, 0.5), cam.CFrame)
    end)
end

local function getTarget()
    local ch = lp.Character
    if not ch then return nil end
    local hrp = ch:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end
    local eye = hrp.Position + Vector3.new(0, 1.5, 0)
    local best, bd = nil, math.huge
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= lp and plr.Character then
            local thrp = plr.Character:FindFirstChild("HumanoidRootPart")
            local hum = plr.Character:FindFirstChildOfClass("Humanoid")
            if thrp and hum and hum.Health > 0 then
                local d = (thrp.Position - eye).Magnitude
                if d < bd then best, bd = plr.Character, d end
            end
        end
    end
    return best, bd
end

local function aimAt(target)
    if not target or not S.aim then return end
    local ch = lp.Character
    if not ch then return end
    local myHRP = ch:FindFirstChild("HumanoidRootPart")
    local tHRP = target:FindFirstChild("HumanoidRootPart")
    if not myHRP or not tHRP then return end
    local eye = myHRP.Position + Vector3.new(0, 1.5, 0)
    local dir = ((tHRP.Position + Vector3.new(0, 1, 0)) - eye).Unit
    pcall(function() lp:SetAttribute("FrontCameraAimDirection", dir) end)
    if S.silentAim then return end
    local cam = workspace.CurrentCamera
    if cam then
        local camPos = cam.CFrame.Position
        local newCF = CFrame.new(camPos, camPos + dir * 100)
        pcall(function() cam.CFrame = cam.CFrame:Lerp(newCF, 0.3) end)
    end
end

-- ===== VIS FOLDER / HELPERS =====
local visFolder = Instance.new("Folder")
visFolder.Name = "XhazgVis"
visFolder.Parent = workspace

local function newPart(parentObj, shape, size)
    local p = Instance.new("Part")
    p.Anchored = true
    p.CanCollide = false
    p.CanQuery = false
    p.CanTouch = false
    p.CastShadow = false
    p.Massless = true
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

-- круг на SurfaceGui: возвращает два UIStroke
local function buildRingGui(part)
    local gui = Instance.new("SurfaceGui")
    gui.Face = Enum.NormalId.Top
    gui.LightInfluence = 0
    gui.AlwaysOnTop = false
    gui.PixelsPerStud = 50
    gui.Parent = part

    local fr = Instance.new("Frame")
    fr.Size = UDim2.fromScale(1, 1)
    fr.BackgroundTransparency = 1
    fr.BorderSizePixel = 0
    fr.Parent = gui
    local cr = Instance.new("UICorner"); cr.CornerRadius = UDim.new(1, 0); cr.Parent = fr
    local st1 = Instance.new("UIStroke"); st1.Thickness = 6; st1.Color = C.white; st1.Parent = fr

    local inner = Instance.new("Frame")
    inner.AnchorPoint = Vector2.new(0.5, 0.5)
    inner.Position = UDim2.fromScale(0.5, 0.5)
    inner.Size = UDim2.fromScale(0.8, 0.8)
    inner.BackgroundTransparency = 1
    inner.BorderSizePixel = 0
    inner.Parent = fr
    local cr2 = Instance.new("UICorner"); cr2.CornerRadius = UDim.new(1, 0); cr2.Parent = inner
    local st2 = Instance.new("UIStroke"); st2.Thickness = 3; st2.Transparency = 0.5; st2.Color = C.white; st2.Parent = inner

    return {st1, st2}
end

-- ===== ЭФФЕКТ УДАРА =====
local FX = {
    [0] = {count = 9,  spread = 4.5, rise = 2.5, t = 0.95, size = 1.0, glyph = "✦"},
    [1] = {count = 7,  spread = 2.2, rise = 4.5, t = 1.5,  size = 1.1, glyph = "♡"},
    [2] = {count = 12, spread = 6.0, rise = 1.5, t = 0.65, size = 0.7, glyph = "✸"},
    [3] = {count = 10, spread = 7.5, rise = 0.5, t = 0.6,  size = 1.2, glyph = "✺"},
    [4] = {count = 6,  spread = 1.2, rise = 6.0, t = 0.5,  size = 1.3, glyph = "ϟ"},
}

local function spawnEffect(adornee, kind)
    if not adornee or not adornee.Parent then return end
    local cfg = FX[kind]
    if not cfg then return end
    local col = accent()
    for i = 1, cfg.count do
        local startOff = Vector3.new((math.random() - 0.5) * 0.8, 0.8 + math.random() * 0.8, (math.random() - 0.5) * 0.8)
        local bill = Instance.new("BillboardGui")
        bill.Adornee = adornee
        bill.Size = UDim2.fromOffset(44, 44)
        bill.AlwaysOnTop = true
        bill.LightInfluence = 0
        bill.StudsOffset = startOff
        bill.Parent = sg

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.fromScale(1, 1)
        lbl.BackgroundTransparency = 1
        lbl.Text = cfg.glyph
        lbl.TextSize = 30
        lbl.Font = Enum.Font.GothamBold
        lbl.TextColor3 = col
        lbl.TextStrokeColor3 = C.black
        lbl.TextStrokeTransparency = 0.35
        lbl.TextTransparency = 1
        lbl.Parent = bill

        local sc = Instance.new("UIScale")
        sc.Scale = 0.2
        sc.Parent = lbl

        local ang = (i / cfg.count) * math.pi * 2 + math.random() * 0.7
        local spread = cfg.spread * (0.65 + math.random() * 0.5)
        local endOff = startOff + Vector3.new(math.cos(ang) * spread, cfg.rise * (0.6 + math.random() * 0.6), math.sin(ang) * spread)

        TweenService:Create(bill, TweenInfo.new(cfg.t, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {StudsOffset = endOff}):Play()
        TweenService:Create(lbl, TweenInfo.new(0.12, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {TextTransparency = 0}):Play()
        TweenService:Create(sc, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = cfg.size}):Play()

        task.delay(cfg.t * 0.45, function()
            if not (lbl and lbl.Parent) then return end
            local fade = TweenInfo.new(cfg.t * 0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
            TweenService:Create(lbl, fade, {TextTransparency = 1, TextStrokeTransparency = 1}):Play()
            TweenService:Create(sc, fade, {Scale = cfg.size * 0.35}):Play()
        end)
        task.delay(cfg.t + 0.15, function()
            if bill and bill.Parent then bill:Destroy() end
        end)
    end
end

local lastFxTime = 0
local function hitFx(char)
    if DEAD or S.hitFx == 5 then return end
    if tick() - lastFxTime < 0.12 then return end
    lastFxTime = tick()
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then spawnEffect(hrp, S.hitFx) end
end

-- ===== VISUALS: шляпа / halo над головой + кольцо под ногами =====
local HAT_LAYERS, HAT_H, HAT_R = 9, 0.1, 1.35
local HALO_N, HALO_R = 14, 0.85
local vis = {}

local function getHead(char)
    return char:FindFirstChild("HeadBlock") or char:FindFirstChild("Head")
end

local function buildHead(e, style)
    e.headStyle = style
    e.headParts = {}
    if style == 1 then
        for i = 1, HAT_LAYERS do
            local r = HAT_R * (1 - (i - 1) / HAT_LAYERS)
            e.headParts[i] = newPart(e.folder, Enum.PartType.Cylinder, Vector3.new(HAT_H * 1.2, r * 2, r * 2))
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
        e.headParts = nil
        e.headStyle = nil
    end
end

local function buildRing(e)
    local p = newPart(e.folder, nil, Vector3.new(4.2, 0.05, 4.2))
    p.Transparency = 1
    e.ring = p
    e.ringStrokes = buildRingGui(p)
end

local function clearRing(e)
    if e.ring then
        pcall(function() e.ring:Destroy() end)
        e.ring = nil
        e.ringStrokes = nil
    end
end

local function killVis(char)
    local e = vis[char]
    if e then
        pcall(function() e.folder:Destroy() end)
        vis[char] = nil
    end
end

task.spawn(function()
    while not DEAD do
        task.wait(0.5)
        if S.halo or S.footRing then
            for _, plr in ipairs(Players:GetPlayers()) do
                local char = plr.Character
                if plr ~= lp and char then
                    local hum = char:FindFirstChildOfClass("Humanoid")
                    if hum and hum.Health > 0 and char:FindFirstChild("HumanoidRootPart") then
                        local e = vis[char]
                        if not e then
                            local f = Instance.new("Folder")
                            f.Name = char.Name
                            f.Parent = visFolder
                            e = {folder = f}
                            vis[char] = e
                        end
                        if S.halo then
                            if e.headStyle ~= S.headStyle then
                                clearHead(e)
                                buildHead(e, S.headStyle)
                            end
                        else
                            clearHead(e)
                        end
                        if S.footRing then
                            if not e.ring then buildRing(e) end
                        else
                            clearRing(e)
                        end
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
    end
end)

local visT = 0
local fpsSm = 60
track(RunService.RenderStepped:Connect(function(dt)
    fpsSm = fpsSm + (1 / math.max(dt, 1e-4) - fpsSm) * 0.1
    if DEAD then return end
    visT = visT + dt
    local col = accent()
    local dark = col:Lerp(C.black, 0.3)
    for char, e in pairs(vis) do
        local head = getHead(char)
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if e.headParts and head then
            if e.headStyle == 1 then
                local base = head.Position + Vector3.new(0, head.Size.Y / 2 + 0.02 + math.sin(visT * 2) * 0.04, 0)
                for i, p in ipairs(e.headParts) do
                    p.CFrame = CFrame.new(base + Vector3.new(0, (i - 0.5) * HAT_H, 0)) * CFrame.Angles(0, 0, math.pi / 2)
                    p.Color = (i % 2 == 0) and col or dark
                    p.Transparency = 0.15
                end
            else
                local base = head.Position + Vector3.new(0, head.Size.Y / 2 + 0.75 + math.sin(visT * 2) * 0.07, 0)
                for i, p in ipairs(e.headParts) do
                    local a = (i / HALO_N) * math.pi * 2 + visT * 1.3
                    p.CFrame = CFrame.new(base + Vector3.new(math.cos(a) * HALO_R, 0, math.sin(a) * HALO_R))
                    p.Color = col
                    p.Transparency = 0
                end
            end
        end
        if e.ring and hrp then
            local pulse = 1 + math.sin(visT * 3) * 0.06
            e.ring.Size = Vector3.new(4.2 * pulse, 0.05, 4.2 * pulse)
            e.ring.CFrame = CFrame.new(hrp.Position.X, groundY(char, hrp), hrp.Position.Z)
            for _, st in ipairs(e.ringStrokes) do st.Color = col end
        end
    end
end))

-- ===== NAMETAG (имя + "N Здоровья") / ESP / CHAMS =====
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

task.spawn(function()
    while not DEAD do
        task.wait(0.15)
        if S.esp or S.nametag or S.chams then
            local col = accent()
            for _, plr in ipairs(Players:GetPlayers()) do
                local char = plr.Character
                if plr ~= lp and char and not espData[char] then
                    local hrp = char:FindFirstChild("HumanoidRootPart")
                    local colPart = char:FindFirstChild("VoxelFallbackCollider") or hrp
                    if colPart then
                        local box = Instance.new("SelectionBox")
                        box.Adornee = colPart
                        box.LineThickness = 0.08
                        box.Color3 = col
                        box.SurfaceTransparency = 1
                        box.Parent = sg

                        local head = getHead(char) or colPart
                        local bill = Instance.new("BillboardGui")
                        bill.Adornee = head
                        bill.Size = UDim2.fromOffset(200, 36)
                        bill.StudsOffset = Vector3.new(0, 3.2, 0)
                        bill.AlwaysOnTop = true
                        bill.LightInfluence = 0
                        bill.Parent = sg

                        local nm = Instance.new("TextLabel")
                        nm.Size = UDim2.new(1, 0, 0, 18)
                        nm.BackgroundTransparency = 1
                        nm.Text = plr.Name
                        nm.TextColor3 = C.white
                        nm.TextStrokeColor3 = C.black
                        nm.TextStrokeTransparency = 0.3
                        nm.TextSize = 13
                        nm.Font = Enum.Font.GothamBold
                        nm.Parent = bill

                        local hp = Instance.new("TextLabel")
                        hp.Size = UDim2.new(1, 0, 0, 16)
                        hp.Position = UDim2.fromOffset(0, 18)
                        hp.BackgroundTransparency = 1
                        hp.Text = "? Здоровья"
                        hp.TextColor3 = col
                        hp.TextStrokeColor3 = C.black
                        hp.TextStrokeTransparency = 0.3
                        hp.TextSize = 12
                        hp.Font = Enum.Font.GothamBold
                        hp.Parent = bill

                        espData[char] = {box = box, bill = bill, hp = hp, nm = nm, chams = nil}
                    end
                end
            end
            for char, data in pairs(espData) do
                if not char or not char.Parent then
                    killEsp(char)
                else
                    local hum = char:FindFirstChildOfClass("Humanoid")
                    if hum then data.hp.Text = string.format("%d Здоровья", math.floor(hum.Health + 0.5)) end
                    data.hp.TextColor3 = col
                    data.box.Color3 = col
                    data.box.Visible = S.esp
                    data.bill.Enabled = S.nametag
                    if S.chams and not data.chams then
                        local h = Instance.new("Highlight")
                        h.FillColor = col
                        h.FillTransparency = 0.6
                        h.OutlineColor = C.black
                        h.Adornee = char
                        h.Parent = sg
                        data.chams = h
                    elseif data.chams and S.chams then
                        data.chams.FillColor = col
                    elseif not S.chams and data.chams then
                        data.chams:Destroy()
                        data.chams = nil
                    end
                end
            end
        else
            for char in pairs(espData) do killEsp(char) end
        end
    end
end)

-- ===== HITBOX =====
local hbOrig = setmetatable({}, {__mode = "k"})
local HB_NAMES = {HeadBlock = 1, TorsoBlock = 1, LeftArmBlock = 1, RightArmBlock = 1,
    LeftLegBlock = 1, RightLegBlock = 1, VoxelFallbackCollider = 1}
local function applyHB(char, sf)
    if not char then return end
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("BasePart") and HB_NAMES[d.Name] then
            if not hbOrig[d] then hbOrig[d] = d.Size end
            pcall(function()
                d.Size = hbOrig[d] * sf
                if sf > 1 then d.Transparency = 1; d.CanCollide = false end
            end)
        end
    end
end
local function applyAllHB()
    local sf = S.hitbox and S.hitboxSize or 1
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= lp and plr.Character then applyHB(plr.Character, sf) end
    end
end
task.spawn(function()
    while not DEAD do
        task.wait(1)
        if S.hitbox then applyAllHB() end
    end
end)

-- ===== FEEDBACK + детект удара =====
local lastTarget, lastTargetTime = nil, 0
local VC = RS:FindFirstChild("VoxelCombat")
local feedback = VC and VC:FindFirstChild("Feedback")
if feedback then
    track(feedback.OnClientEvent:Connect(function(kind)
        if DEAD then return end
        if tostring(kind) == "HitConfirm" and lastTarget and lastTarget.Parent then hitFx(lastTarget) end
    end))
end

local hpMemo = setmetatable({}, {__mode = "k"})
task.spawn(function()
    while not DEAD do
        task.wait(0.05)
        local ch = lp.Character
        local myHRP = ch and ch:FindFirstChild("HumanoidRootPart")
        if myHRP then
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= lp and plr.Character then
                    local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                    local thrp = plr.Character:FindFirstChild("HumanoidRootPart")
                    if hum and thrp then
                        local prev = hpMemo[hum]
                        if prev and hum.Health < prev - 0.01 and (thrp.Position - myHRP.Position).Magnitude <= 18 then
                            hitFx(plr.Character)
                        end
                        hpMemo[hum] = hum.Health
                    end
                end
            end
        end
    end
end)

-- ===== KILLAURA =====
task.spawn(function()
    local lastFire = 0
    while not DEAD do
        task.wait(0.03)
        if not S.killaura then continue end
        local ch = lp.Character
        if not ch then continue end
        local hum = ch:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then continue end
        local mode = modes[S.mode] or modes[1]
        local reach = math.max(S.reach, mode.reach)
        local target, dist = getTarget()
        if not target or not dist then continue end
        if dist > reach then continue end
        lastTarget = target
        lastTargetTime = tick()
        aimAt(target)
        local tool = ch:FindFirstChildOfClass("Tool")
        local speed = mode.speed
        if not tool then speed = mode.speed * 2.5 end
        local cd = 1 / speed
        local now = tick()
        if not S.noDelay and now - lastFire < cd + 0.02 then continue end
        lastFire = now
        for i = 1, mode.hits do
            fireAttack()
            if i < mode.hits then task.wait(0.02) end
        end
        if S.crits then task.wait(0.02); fireAttack() end
    end
end)

-- ===== AUTO TOTEM / APPLE =====
task.spawn(function()
    local lastT, lastA = 0, 0
    while not DEAD do
        task.wait(0.2)
        local ch = lp.Character
        if not ch then continue end
        local hum = ch:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then continue end
        if S.totem and hum.Health <= S.totemThreshold and tick() - lastT > 0.8 then
            lastT = tick()
            local cur = ch:FindFirstChildOfClass("Tool")
            if not (cur and isTotem(cur)) then
                local t = findFirst(isTotem)
                if t then
                    equip(t)
                    local offhand = RS:FindFirstChild("Remotes") and RS.Remotes:FindFirstChild("OffhandSwap")
                    if offhand then pcall(function() offhand:FireServer(t) end) end
                else
                    local sh = findFirst(isShield)
                    if sh then equip(sh) end
                end
            end
        end
        if (S.apple or S.autoHeal) and hum.Health < S.appleThreshold and tick() - lastA > 2 then
            lastA = tick()
            eatApple()
        end
    end
end)

-- ===== SPEED =====
task.spawn(function()
    while not DEAD do
        task.wait(0.1)
        local ch = lp.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if hum and S.speedOn and hum.WalkSpeed ~= S.walkSpeed then
            pcall(function() hum.WalkSpeed = S.walkSpeed end)
        end
    end
end)

-- ===== AUTO JUMP / BUNNY HOP (FIX) =====
-- проверка земли по FloorMaterial + state, прыжок через Jump + ChangeState,
-- если игра обнулила JumpPower/JumpHeight - возвращаем нормальное значение
local lastJump = 0
track(RunService.Heartbeat:Connect(function()
    if DEAD or not (S.autoJump or S.bunnyHop) then return end
    local ch = lp.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return end
    local now = tick()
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
end))

-- ===== AUTO ARMOR =====
task.spawn(function()
    local lastA = 0
    while not DEAD do
        task.wait(1)
        if not S.autoArmor then continue end
        if tick() - lastA < 3 then continue end
        lastA = tick()
        local ch = lp.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        local bp = lp:FindFirstChild("Backpack")
        if not hum or not bp then continue end
        for _, it in ipairs(bp:GetChildren()) do
            if it:IsA("Tool") and isArmor(it) then
                pcall(function() hum:EquipTool(it) end)
                task.wait(0.15)
            end
        end
    end
end)

-- ===== ANTI =====
task.spawn(function()
    while not DEAD do
        task.wait(0.2)
        if not S.antiVoid then continue end
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if hrp and hrp.Position.Y < -50 then
            pcall(function() hrp.CFrame = CFrame.new(hrp.Position.X, 100, hrp.Position.Z) end)
        end
    end
end)

task.spawn(function()
    while not DEAD do
        task.wait(0.05)
        if not S.antiKb then continue end
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if hrp then
            local v = hrp.Velocity
            if v.Y > 15 then
                pcall(function() hrp.Velocity = Vector3.new(v.X * 0.5, 0, v.Z * 0.5) end)
            end
        end
    end
end)

task.spawn(function()
    while not DEAD do
        task.wait(0.2)
        if not S.noClip then continue end
        local ch = lp.Character
        if ch then
            for _, d in ipairs(ch:GetDescendants()) do
                if d:IsA("BasePart") and d.CanCollide then
                    pcall(function() d.CanCollide = false end)
                end
            end
        end
    end
end)

track(lp.Idled:Connect(function()
    if DEAD or not S.antiAfk then return end
    pcall(function()
        VU:CaptureController()
        VU:ClickButton2(Vector2.new(0, 0))
    end)
end))

-- ===== FULLBRIGHT =====
local _lastFB = false
task.spawn(function()
    while not DEAD do
        task.wait(0.5)
        if S.fullbright and not _lastFB then
            _lastFB = true
            pcall(function()
                Lighting.Ambient = Color3.fromRGB(200, 200, 200)
                Lighting.OutdoorAmbient = Color3.fromRGB(200, 200, 200)
                Lighting.Brightness = 3
                Lighting.ClockTime = 12
                Lighting.GlobalShadows = false
            end)
        elseif not S.fullbright and _lastFB then
            _lastFB = false
            pcall(function()
                Lighting.Ambient = Color3.fromRGB(70, 70, 70)
                Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
                Lighting.Brightness = 2
                Lighting.GlobalShadows = true
            end)
        end
    end
end)

-- ===== INF ITEMS =====
task.spawn(function()
    while not DEAD do
        task.wait(2)
        if not S.infItems then continue end
        local bp = lp:FindFirstChild("Backpack")
        if bp then
            for _, it in ipairs(bp:GetChildren()) do
                if it:IsA("Tool") then
                    pcall(function()
                        if it:GetAttribute("Count") ~= nil then it:SetAttribute("Count", 999) end
                    end)
                end
            end
        end
    end
end)

-- ===== TRAIL / JUMP CIRCLE / FOV / ZOOM =====
task.spawn(function()
    while not DEAD do
        task.wait(0.5)
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if hrp then
            local tr = hrp:FindFirstChild("XhazgTrail")
            if S.trail then
                if not tr then
                    local a0 = Instance.new("Attachment"); a0.Name = "XhazgA0"; a0.Position = Vector3.new(0, 0.8, 0); a0.Parent = hrp
                    local a1 = Instance.new("Attachment"); a1.Name = "XhazgA1"; a1.Position = Vector3.new(0, -0.8, 0); a1.Parent = hrp
                    tr = Instance.new("Trail")
                    tr.Name = "XhazgTrail"
                    tr.Attachment0 = a0
                    tr.Attachment1 = a1
                    tr.Lifetime = 0.6
                    tr.LightEmission = 1
                    tr.MinLength = 0.05
                    tr.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1)})
                    tr.Parent = hrp
                end
                tr.Color = ColorSequence.new(accent())
            elseif tr then
                tr:Destroy()
                local a0 = hrp:FindFirstChild("XhazgA0"); if a0 then a0:Destroy() end
                local a1 = hrp:FindFirstChild("XhazgA1"); if a1 then a1:Destroy() end
            end
        end
    end
end)

local function spawnJumpRing(pos)
    local part = newPart(visFolder, nil, Vector3.new(1, 0.05, 1))
    part.Transparency = 1
    part.CFrame = CFrame.new(pos)
    local strokes = buildRingGui(part)
    local col = accent()
    for _, s in ipairs(strokes) do
        s.Color = col
        TweenService:Create(s, TweenInfo.new(0.7), {Transparency = 1}):Play()
    end
    TweenService:Create(part, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        {Size = Vector3.new(7, 0.05, 7)}):Play()
    task.delay(0.85, function() if part then part:Destroy() end end)
end

local function hookChar(ch)
    local hum = ch:WaitForChild("Humanoid", 5)
    if not hum then return end
    track(hum.StateChanged:Connect(function(_, new)
        if DEAD or not S.jumpCircle then return end
        if new == Enum.HumanoidStateType.Jumping then
            local hrp = ch:FindFirstChild("HumanoidRootPart")
            if hrp then spawnJumpRing(Vector3.new(hrp.Position.X, groundY(ch, hrp), hrp.Position.Z)) end
        end
    end))
end
track(lp.CharacterAdded:Connect(function(ch) task.spawn(hookChar, ch) end))
if lp.Character then task.spawn(hookChar, lp.Character) end

local origFov
track(RunService.RenderStepped:Connect(function()
    local cam = workspace.CurrentCamera
    if not cam or DEAD then return end
    if S.fovOn then
        if not origFov then origFov = cam.FieldOfView end
        cam.FieldOfView = S.fov
    elseif origFov then
        cam.FieldOfView = origFov
        origFov = nil
    end
end))

task.spawn(function()
    local was = false
    while not DEAD do
        task.wait(0.5)
        if S.zoom ~= was then
            was = S.zoom
            pcall(function() lp.CameraMaxZoomDistance = was and 400 or 128 end)
        end
    end
end)

-- ===== WATERMARK (name | ping | fps) =====
local wm = Instance.new("Frame")
wm.AnchorPoint = Vector2.new(0.5, 0)
wm.Position = UDim2.new(0.5, 0, 0, 10)
wm.Size = UDim2.fromOffset(250, 26)
wm.BackgroundColor3 = C.bg
wm.BackgroundTransparency = 0.15
wm.BorderSizePixel = 0
wm.ZIndex = 90
wm.Parent = sg
do
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = wm
    local s = Instance.new("UIStroke"); s.Color = C.white; s.Transparency = 0.6; s.Thickness = 1; s.Parent = wm
end
local wmLbl = Instance.new("TextLabel")
wmLbl.Size = UDim2.fromScale(1, 1)
wmLbl.BackgroundTransparency = 1
wmLbl.TextColor3 = C.white
wmLbl.TextSize = 12
wmLbl.Font = Enum.Font.GothamBold
wmLbl.ZIndex = 91
wmLbl.Text = "xhazg"
wmLbl.Parent = wm

task.spawn(function()
    while not DEAD do
        task.wait(0.5)
        wm.Visible = S.watermark
        if S.watermark then
            local ping = 0
            pcall(function() ping = tonumber(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) or 0 end)
            wmLbl.Text = string.format("xhazg  |  %dms  |  %d FPS", math.floor(ping), math.floor(fpsSm))
        end
    end
end)

-- ===== TARGET HUD =====
local thud = Instance.new("Frame")
thud.AnchorPoint = Vector2.new(0.5, 0)
thud.Position = UDim2.new(0.5, 0, 0, 48)
thud.Size = UDim2.fromOffset(220, 54)
thud.BackgroundColor3 = C.bg
thud.BackgroundTransparency = 0.1
thud.BorderSizePixel = 0
thud.Visible = false
thud.ZIndex = 90
thud.Parent = sg
do
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 10); c.Parent = thud
    local s = Instance.new("UIStroke"); s.Color = C.white; s.Transparency = 0.6; s.Parent = thud
end
local thName = Instance.new("TextLabel")
thName.Size = UDim2.new(1, -16, 0, 20)
thName.Position = UDim2.fromOffset(8, 6)
thName.BackgroundTransparency = 1
thName.TextColor3 = C.white
thName.TextSize = 13
thName.Font = Enum.Font.GothamBold
thName.TextXAlignment = Enum.TextXAlignment.Left
thName.ZIndex = 91
thName.Parent = thud
local thBarBg = Instance.new("Frame")
thBarBg.Size = UDim2.new(1, -16, 0, 8)
thBarBg.Position = UDim2.fromOffset(8, 30)
thBarBg.BackgroundColor3 = C.off
thBarBg.BorderSizePixel = 0
thBarBg.ZIndex = 91
thBarBg.Parent = thud
do local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = thBarBg end
local thFill = Instance.new("Frame")
thFill.Size = UDim2.fromScale(1, 1)
thFill.BackgroundColor3 = C.white
thFill.BorderSizePixel = 0
thFill.ZIndex = 92
thFill.Parent = thBarBg
do local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = thFill end
local thHp = Instance.new("TextLabel")
thHp.Size = UDim2.new(1, -16, 0, 12)
thHp.Position = UDim2.fromOffset(8, 40)
thHp.BackgroundTransparency = 1
thHp.TextColor3 = C.sub
thHp.TextSize = 10
thHp.Font = Enum.Font.Gotham
thHp.TextXAlignment = Enum.TextXAlignment.Left
thHp.ZIndex = 91
thHp.Parent = thud

local thCur = 1
task.spawn(function()
    while not DEAD do
        task.wait(0.05)
        local show = false
        if S.targetHud and lastTarget and lastTarget.Parent and tick() - lastTargetTime < 1.5 then
            local hum = lastTarget:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                show = true
                local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                thCur = thCur + (ratio - thCur) * 0.3
                thFill.Size = UDim2.new(thCur, 0, 1, 0)
                thFill.BackgroundColor3 = accent()
                thName.Text = lastTarget.Name
                thHp.Text = string.format("%d / %d", math.floor(hum.Health + 0.5), math.floor(hum.MaxHealth))
            end
        end
        thud.Visible = show
    end
end)

-- ===== QUICK BUTTONS (плавающие, тап по касанию) =====
local quick = {}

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
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.fromOffset(46, 46)
    btn.Position = UDim2.new(0, 80 + math.floor(count / 6) * 56, 0.5, -150 + (count % 6) * 56)
    btn.BackgroundColor3 = C.bg
    btn.BackgroundTransparency = 0.1
    btn.BorderSizePixel = 0
    btn.Text = label
    btn.TextColor3 = C.white
    btn.TextSize = 11
    btn.Font = Enum.Font.GothamBold
    btn.Active = true
    btn.AutoButtonColor = false
    btn.ZIndex = 80
    btn.Parent = sg
    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(1, 0); bc.Parent = btn
    local st = Instance.new("UIStroke"); st.Color = C.white; st.Thickness = 2; st.Transparency = 0.2; st.Parent = btn
    makeDrag(btn, btn, onTap)
    quick[name] = {btn = btn, isOn = isOn}
end

task.spawn(function()
    while not DEAD do
        task.wait(0.2)
        for _, q in pairs(quick) do
            if q.btn.Parent then
                local on = false
                if q.isOn then
                    local ok, r = pcall(q.isOn)
                    on = ok and r and true or false
                end
                q.btn.BackgroundColor3 = on and C.white or C.bg
                q.btn.TextColor3 = on and C.black or C.white
            end
        end
    end
end)

local function toolTap(pred)
    return function()
        task.spawn(function()
            local ch = lp.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if not hum then return end
            local held = ch:FindFirstChildOfClass("Tool")
            if held and pred(held) then
                pcall(function() hum:UnequipTools() end)
            else
                local it = findFirst(pred)
                if it then equip(it) else print("[ICON] не найдено") end
            end
        end)
    end
end

local function toolOn(pred)
    return function()
        local ch = lp.Character
        local t = ch and ch:FindFirstChildOfClass("Tool")
        return (t ~= nil and pred(t)) and true or false
    end
end

local QUICK_DEFS = {
    {key = "btnPearl", name = "pearl", label = "PRL", text = "Перл", pred = isPearl},
    {key = "btnApple", name = "apple", label = "APL", text = "Яблоко", pred = isApple},
    {key = "btnSword", name = "sword", label = "SWD", text = "Меч", pred = isSword},
    {key = "btnWeb", name = "web", label = "WEB", text = "Паутина", pred = isCobweb},
    {key = "btnTotem", name = "totem", label = "TTM", text = "Тотем", pred = isTotem},
}
local FEATURE_DEFS = {
    {key = "btnKA", name = "ka", label = "KA", text = "Killaura (вкл/выкл)",
        get = function() return S.killaura end, set = function(v) S.killaura = v end},
    {key = "btnJump", name = "jmp", label = "JMP", text = "Auto Jump (вкл/выкл)",
        get = function() return S.autoJump end, set = function(v) S.autoJump = v end},
    {key = "btnEsp", name = "esp", label = "ESP", text = "ESP (вкл/выкл)",
        get = function() return S.esp end, set = function(v) S.esp = v end},
}

-- ===== RENDER =====
local function renderButtons()
    clearContent()
    addSection("Предметы (тап: взять / убрать из руки)")
    for _, d in ipairs(QUICK_DEFS) do
        addToggle(d.text, S[d.key], function(v)
            S[d.key] = v
            if v then makeQuick(d.name, d.label, toolTap(d.pred), toolOn(d.pred)) else killQuick(d.name) end
        end)
    end
    addSection("Быстрые переключатели")
    for _, d in ipairs(FEATURE_DEFS) do
        addToggle(d.text, S[d.key], function(v)
            S[d.key] = v
            if v then makeQuick(d.name, d.label, function() d.set(not d.get()) end, d.get) else killQuick(d.name) end
        end)
    end
    addSection("Действия")
    addButton("УБРАТЬ ВСЕ КНОПКИ", C.btn, function()
        for name in pairs(quick) do killQuick(name) end
        for _, d in ipairs(QUICK_DEFS) do S[d.key] = false end
        for _, d in ipairs(FEATURE_DEFS) do S[d.key] = false end
        renderButtons()
    end)
end

local function unload()
    DEAD = true
    S.hitbox = false
    pcall(applyAllHB)
    for char in pairs(vis) do killVis(char) end
    pcall(function() visFolder:Destroy() end)
    for char in pairs(espData) do killEsp(char) end
    for name in pairs(quick) do killQuick(name) end
    pcall(function()
        local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            for _, n in ipairs({"XhazgTrail", "XhazgA0", "XhazgA1"}) do
                local o = hrp:FindFirstChild(n); if o then o:Destroy() end
            end
        end
    end)
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    pcall(function() sg:Destroy() end)
    print("[XHAZG] unloaded")
end

renderSection = function(idx)
    if idx == 5 then renderButtons() return end
    clearContent()
    if idx == 1 then
        addSection("Killaura")
        addToggle("Killaura [K]", S.killaura, function(v) S.killaura = v end)
        addChooser("Режим", {"Слабая", "Обычная", "Сильная"}, S.mode, function(i)
            S.mode = i
            if modes[i] then S.reach = modes[i].reach end
        end)
        addSlider("Reach", 9, 25, S.reach, function(v) S.reach = v end)
        addToggle("Silent Aim", S.silentAim, function(v) S.silentAim = v end)
        addToggle("Crits", S.crits, function(v) S.crits = v end)
        addToggle("No Delay", S.noDelay, function(v) S.noDelay = v end)
        addToggle("Target HUD", S.targetHud, function(v) S.targetHud = v end)
        addSection("Hitbox")
        addToggle("Hitbox", S.hitbox, function(v) S.hitbox = v; applyAllHB() end)
        addSlider("Размер hitbox", 1, 8, S.hitboxSize, function(v) S.hitboxSize = v; applyAllHB() end)
    elseif idx == 2 then
        addSection("Healing")
        addToggle("Auto Totem [T]", S.totem, function(v) S.totem = v end)
        addSlider("Totem HP", 1, 10, S.totemThreshold, function(v) S.totemThreshold = v end)
        addToggle("Auto Apple [Y]", S.apple, function(v) S.apple = v end)
        addSlider("Apple HP", 3, 20, S.appleThreshold, function(v) S.appleThreshold = v end)
        addToggle("Auto-Heal Combo", S.autoHeal, function(v) S.autoHeal = v end)
        addSection("Armor")
        addToggle("Auto Armor", S.autoArmor, function(v) S.autoArmor = v end)
    elseif idx == 3 then
        addSection("Игроки")
        addToggle("Над головой [H]", S.halo, function(v) S.halo = v end)
        addChooser("Стиль", {"Halo", "Шляпа"}, S.headStyle, function(i) S.headStyle = i end)
        addToggle("Кольцо под ногами", S.footRing, function(v) S.footRing = v end)
        addToggle("Ник + здоровье", S.nametag, function(v) S.nametag = v end)
        addToggle("ESP box", S.esp, function(v) S.esp = v end)
        addToggle("Chams", S.chams, function(v) S.chams = v end)
        addSection("Цвет")
        addChooser("Акцент", ACCENT_NAMES, S.accent, function(i) S.accent = i end)
        addSection("Эффект удара")
        addChooser("Тип", {"Звёзды", "Сердца", "Искры", "Взрыв", "Молния", "Нет"}, S.hitFx, function(i) S.hitFx = i end)
        addButton("ТЕСТ эффекта", C.btn, function()
            local ch = lp.Character
            local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
            if hrp then
                lastFxTime = 0
                spawnEffect(hrp, S.hitFx == 5 and 0 or S.hitFx)
            end
        end)
        addSection("HUD")
        addToggle("Ватермарк (ping / fps)", S.watermark, function(v) S.watermark = v end)
        addSection("Свой персонаж")
        addToggle("Trail", S.trail, function(v) S.trail = v end)
        addToggle("Круги при прыжке", S.jumpCircle, function(v) S.jumpCircle = v end)
        addToggle("FOV", S.fovOn, function(v) S.fovOn = v end)
        addSlider("FOV значение", 30, 120, S.fov, function(v) S.fov = v end)
        addToggle("Зум камеры (далеко)", S.zoom, function(v) S.zoom = v end)
    elseif idx == 4 then
        addSection("Movement")
        addToggle("Speed", S.speedOn, function(v) S.speedOn = v end)
        addSlider("WalkSpeed", 1, 200, S.walkSpeed, function(v) S.walkSpeed = v end)
        addToggle("Auto Jump (всегда)", S.autoJump, function(v) S.autoJump = v end)
        addToggle("Bunny Hop (в движении)", S.bunnyHop, function(v) S.bunnyHop = v end)
        addToggle("No-Clip", S.noClip, function(v) S.noClip = v end)
        addSection("Safety")
        addToggle("Anti-Void", S.antiVoid, function(v) S.antiVoid = v end)
        addToggle("Anti-Knockback", S.antiKb, function(v) S.antiKb = v end)
        addToggle("Anti-AFK", S.antiAfk, function(v) S.antiAfk = v end)
        addSection("Screen")
        addToggle("Fullbright", S.fullbright, function(v) S.fullbright = v end)
        addSection("Cheats")
        addToggle("Inf Items", S.infItems, function(v) S.infItems = v end)
    elseif idx == 6 then
        addSection("Info")
        local infoLbl = Instance.new("TextLabel")
        infoLbl.Size = UDim2.new(1, 0, 0, 100)
        infoLbl.BackgroundColor3 = C.row
        infoLbl.BorderSizePixel = 0
        infoLbl.Text = ""
        infoLbl.TextColor3 = C.white
        infoLbl.TextSize = 11
        infoLbl.Font = Enum.Font.Code
        infoLbl.TextXAlignment = Enum.TextXAlignment.Left
        infoLbl.TextYAlignment = Enum.TextYAlignment.Top
        infoLbl.ZIndex = 52
        infoLbl.Parent = sContent
        local ic = Instance.new("UICorner"); ic.CornerRadius = UDim.new(0, 8); ic.Parent = infoLbl
        task.spawn(function()
            while infoLbl.Parent and not DEAD do
                local ch = lp.Character
                local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                infoLbl.Text = string.format("  HP: %d\n  WS: %d\n  Kills: %d",
                    hum and math.floor(hum.Health) or 0,
                    hum and math.floor(hum.WalkSpeed) or 0,
                    tonumber(lp:GetAttribute("Kills")) or 0)
                task.wait(1)
            end
        end)
        addButton("SCAN INVENTORY", C.btn, function()
            local bp = lp:FindFirstChild("Backpack")
            if bp then
                for _, it in ipairs(bp:GetChildren()) do
                    if it:IsA("Tool") then print("[INV] " .. it.Name) end
                end
            end
        end)
        addButton("ВЫГРУЗИТЬ СКРИПТ", C.white, unload, C.black)
    end
end

-- ===== KEYBINDS =====
track(UIS.InputBegan:Connect(function(input, gp)
    if DEAD or gp then return end
    if input.KeyCode == Enum.KeyCode.K then S.killaura = not S.killaura end
    if input.KeyCode == Enum.KeyCode.T then S.totem = not S.totem end
    if input.KeyCode == Enum.KeyCode.Y then S.apple = not S.apple end
    if input.KeyCode == Enum.KeyCode.H then S.halo = not S.halo end
end))

track(lp.CharacterAdded:Connect(function()
    task.wait(1.5)
    if MF then MF.Visible = false end
    task.wait(0.5)
    applyAllHB()
end))

applyAllHB()
setTabActive(1)
local ok, err = pcall(renderSection, 1)
if not ok then print("[XHAZG] initial render err: " .. tostring(err)) end

print("[XHAZG v53] READY — tap ≡ to open")