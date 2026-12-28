-- AstaUI V3 • wipe 4 garis, morph tombol OPEN, bar zoom, tekstur stud, ripple
local Players, UIS, TS, RS, Stats = game:GetService("Players"), game:GetService("UserInputService"),
    game:GetService("TweenService"), game:GetService("RunService"), game:GetService("Stats")
local LP = Players.LocalPlayer

local Library = {}
Library.__index = Library

---------------- FINDER (gabungan)
local Finder = (function()
-- AstaFinder • daftar item + icon + tombol. Bisa berdiri sendiri atau ditempel di UI apa pun.
local Players, UIS, TS = game:GetService("Players"), game:GetService("UserInputService"), game:GetService("TweenService")
local Finder = {}

local hex, WHITE = Color3.fromHex, Color3.new(1,1,1)
local RARITY = {
    Common=hex("#B8C0CC"), Uncommon=hex("#6FE08A"), Rare=hex("#5CB6FF"), Epic=hex("#B98BFF"),
    Legendary=hex("#FFC65C"), Mythic=hex("#FF6B81"), Divine=hex("#A8D8FF"),
}
local RANK = {Common=1, Uncommon=2, Rare=3, Epic=4, Legendary=5, Mythic=6, Divine=7}

local function new(class, props, kids)
    local o = Instance.new(class)
    if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
    if o:IsA("GuiButton") then o.AutoButtonColor = false end
    for k, v in pairs(props or {}) do if k ~= "Parent" then o[k] = v end end
    for _, c in ipairs(kids or {}) do c.Parent = o end
    if props and props.Parent then o.Parent = props.Parent end
    return o
end
local function round(r) return new("UICorner", {CornerRadius=UDim.new(0,r)}) end
local function tween(o, p, t, s) TS:Create(o, TweenInfo.new(t or .25, s or Enum.EasingStyle.Quint), p):Play() end
local function press(i)
    return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end
local function label(parent, text, size, color, pos, sz)
    return new("TextLabel", {BackgroundTransparency=1, Text=text, TextSize=size, TextColor3=color or WHITE,
        Font=Enum.Font.GothamBold, TextXAlignment=Enum.TextXAlignment.Left,
        TextTruncate=Enum.TextTruncate.AtEnd, Position=pos, Size=sz, Parent=parent})
end
local function button(parent, text, pos, sz, color, fn)
    local b = new("TextButton", {Text=text, TextSize=12, Font=Enum.Font.GothamBold, TextColor3=WHITE,
        BackgroundColor3=color, Position=pos, Size=sz, Parent=parent}, {round(8)})
    local sc = new("UIScale", {Parent=b})
    b.InputBegan:Connect(function(i) if press(i) then tween(sc, {Scale=.93}, .08) end end)
    b.InputEnded:Connect(function() tween(sc, {Scale=1}, .3, Enum.EasingStyle.Back) end)
    if fn then b.Activated:Connect(fn) end
    return b
end

--[[ cfg: Title, ButtonText, Accent, Callback(item), OnRefresh()
     item: { Name, Rarity, Icon (id), Weight, Value, Tag } ]]
function Finder.new(cfg)
    cfg = cfg or {}
    local self = {items={}, favs={}, conns={}}
    local accent = cfg.Accent or hex("#43D69A")
    local bg, card = hex("#0E0E14"), hex("#181824")
    local query, filter, byValue = "", "Semua", true

    local parent = gethui and gethui()
    if not parent then
        local ok, core = pcall(function() return game:GetService("CoreGui") end)
        parent = ok and core or Players.LocalPlayer:WaitForChild("PlayerGui")
    end
    local gui = new("ScreenGui", {Name="AstaFinder", ResetOnSpawn=false, DisplayOrder=1001, Parent=parent})

    local win = new("Frame", {BackgroundColor3=bg, AnchorPoint=Vector2.new(.5,.5), Position=UDim2.fromScale(.5,.5),
        Size=UDim2.fromOffset(340,330), Active=true, ClipsDescendants=true, Parent=gui},
        {round(16), new("UIStroke", {Color=WHITE, Transparency=.88})})
    local winScale = new("UIScale", {Scale=.6, Parent=win})
    tween(winScale, {Scale=1}, .45, Enum.EasingStyle.Back)
    local head = new("Frame", {BackgroundTransparency=1, Size=UDim2.new(1,0,0,38), Active=true, Parent=win})
    local title = label(head, cfg.Title or "Finder", 14, WHITE, UDim2.fromOffset(14,0), UDim2.new(1,-90,1,0))

    -- isi (dipindah saat ditempel / dilepas)
    local body = new("Frame", {BackgroundColor3=bg, Position=UDim2.fromOffset(0,38), Size=UDim2.new(1,0,1,-38),
        Parent=win}, {round(16)})
    local search = new("TextBox", {BackgroundColor3=card, Position=UDim2.fromOffset(8,4), Size=UDim2.new(1,-126,0,30),
        Text="", PlaceholderText="Cari nama / tag...", TextSize=12, TextColor3=WHITE, Font=Enum.Font.GothamMedium,
        ClearTextOnFocus=false, Parent=body}, {round(9)})
    local chips = new("ScrollingFrame", {BackgroundTransparency=1, Position=UDim2.fromOffset(8,40),
        Size=UDim2.new(1,-16,0,26), ScrollBarThickness=0, CanvasSize=UDim2.fromOffset(9*78,0),
        ScrollingDirection=Enum.ScrollingDirection.X, Parent=body},
        {new("UIListLayout", {FillDirection=Enum.FillDirection.Horizontal, Padding=UDim.new(0,6),
            SortOrder=Enum.SortOrder.LayoutOrder})})
    local scroll = new("ScrollingFrame", {BackgroundTransparency=1, Position=UDim2.fromOffset(8,72),
        Size=UDim2.new(1,-16,1,-94), CanvasSize=UDim2.new(), AutomaticCanvasSize=Enum.AutomaticSize.Y,
        ScrollBarThickness=3, Parent=body},
        {new("UIGridLayout", {CellSize=UDim2.new(.5,-6,0,178), CellPadding=UDim2.fromOffset(8,8),
            SortOrder=Enum.SortOrder.LayoutOrder})})
    local count = label(body, "", 10, hex("#8E8EA0"), UDim2.new(0,10,1,-20), UDim2.new(1,-20,0,16))

    local function render()
        for _, o in ipairs(scroll:GetChildren()) do
            if o:IsA("GuiObject") then o:Destroy() end
        end
        local shown = {}
        for _, it in ipairs(self.items) do
            local text = string.lower((it.Name or "") .. " " .. (it.Tag or ""))
            local okFilter = filter == "Semua" or (filter == "Favorit" and self.favs[it.Name]) or it.Rarity == filter
            if okFilter and text:find(query, 1, true) then table.insert(shown, it) end
        end
        table.sort(shown, function(a, b)
            local x = byValue and (a.Value or 0) or (RANK[a.Rarity] or 0)
            local y = byValue and (b.Value or 0) or (RANK[b.Rarity] or 0)
            if x == y then return (a.Name or "") < (b.Name or "") end
            return x > y
        end)
        for n, it in ipairs(shown) do
            local color = RARITY[it.Rarity] or accent
            local c = new("Frame", {BackgroundColor3=card, LayoutOrder=n, Parent=scroll},
                {round(12), new("UIStroke", {Color=color, Transparency=.75}),
                new("UIGradient", {Rotation=90, Color=ColorSequence.new(WHITE, hex("#C4C4D4"))})})
            local sc = new("UIScale", {Scale=.75, Parent=c})
            task.delay(math.min(n, 8)*.035, function() tween(sc, {Scale=1}, .35, Enum.EasingStyle.Back) end)
            new("ImageLabel", {BackgroundTransparency=1, AnchorPoint=Vector2.new(.5,0), Position=UDim2.new(.5,0,0,6),
                Size=UDim2.fromOffset(64,64), ScaleType=Enum.ScaleType.Fit, Parent=c,
                Image=Library.icon(it.Icon)})
            label(c, it.Name or "?", 12, WHITE, UDim2.fromOffset(9,74), UDim2.new(1,-18,0,16))
            label(c, it.Rarity or "", 10, color, UDim2.fromOffset(9,91), UDim2.new(1,-18,0,13))
            label(c, it.Weight or "", 10, hex("#B9B9C9"), UDim2.fromOffset(9,106), UDim2.new(.45,0,0,14))
            local v = label(c, it.Value and ("$" .. (it.ValueText or tostring(it.Value))) or "", 10, accent,
                UDim2.new(.45,0,0,106), UDim2.new(.55,-9,0,14))
            v.TextXAlignment = Enum.TextXAlignment.Right
            label(c, it.Tag or "", 10, hex("#B9B9C9"), UDim2.fromOffset(9,122), UDim2.new(1,-18,0,14))
            button(c, cfg.ButtonText or "Pilih", UDim2.new(0,7,1,-36), UDim2.new(1,-14,0,29), accent, function()
                if cfg.Callback then task.spawn(cfg.Callback, it) end
            end)
            local star
            star = button(c, self.favs[it.Name] and "★" or "☆", UDim2.new(1,-28,0,6), UDim2.fromOffset(22,22), bg, function()
                self.favs[it.Name] = not self.favs[it.Name] or nil
                if filter == "Favorit" then render() else star.Text = self.favs[it.Name] and "★" or "☆" end
            end)
        end
        count.Text = #shown .. " dari " .. #self.items .. " item"
    end

    local chipList = {}
    for n, name in ipairs({"Semua","Favorit","Common","Uncommon","Rare","Epic","Legendary","Mythic","Divine"}) do
        local b
        b = button(chips, name, UDim2.new(), UDim2.fromOffset(72,26), name == "Semua" and accent or card, function()
            filter = name
            for k, other in pairs(chipList) do tween(other, {BackgroundColor3 = k == name and accent or card}) end
            render()
        end)
        b.LayoutOrder, b.TextSize, chipList[name] = n, 10, b
    end
    local sortBtn
    sortBtn = button(body, "Harga", UDim2.new(1,-112,0,4), UDim2.fromOffset(62,30), card, function()
        byValue = not byValue
        sortBtn.Text = byValue and "Harga" or "Rarity"
        render()
    end)
    button(body, "↻", UDim2.new(1,-44,0,4), UDim2.fromOffset(36,30), card, function()
        if cfg.OnRefresh then self:Set(cfg.OnRefresh() or self.items) else render() end
    end)
    search:GetPropertyChangedSignal("Text"):Connect(function() query = search.Text:lower() render() end)

    -- geser
    local drag, start, origin
    head.InputBegan:Connect(function(i)
        if press(i) then drag, start, origin = i, i.Position, win.Position end
    end)
    table.insert(self.conns, UIS.InputChanged:Connect(function(i)
        if drag and (i == drag or i.UserInputType == Enum.UserInputType.MouseMovement) then
            local d = i.Position - start
            win.Position = UDim2.new(origin.X.Scale, origin.X.Offset+d.X, origin.Y.Scale, origin.Y.Offset+d.Y)
        end
    end))
    table.insert(self.conns, UIS.InputEnded:Connect(function(i)
        if drag and (i == drag or i.UserInputType == drag.UserInputType) then drag = nil end
    end))

    local small = false
    button(head, "−", UDim2.new(1,-66,0,7), UDim2.fromOffset(26,24), card, function()
        small = not small
        tween(win, {Size=UDim2.fromOffset(340, small and 38 or 330)}, .35)
    end)
    button(head, "×", UDim2.new(1,-34,0,7), UDim2.fromOffset(26,24), card, function() self:Hide() end)

    local host, undockBtn
    function self:Set(items) self.items = items or {} render() end
    function self:Add(item) table.insert(self.items, item) render() end
    function self:Remove(name)
        for i = #self.items, 1, -1 do
            if self.items[i].Name == name then table.remove(self.items, i) end
        end
        render()
    end
    function self:Show() win.Visible = true winScale.Scale = .7 tween(winScale, {Scale=1}, .4, Enum.EasingStyle.Back) end
    function self:Hide() win.Visible = false end
    -- tempel ke frame/tab UI apa pun
    function self:Dock(frame)
        host = frame
        body.Parent, body.Position, body.Size = frame, UDim2.new(), UDim2.fromScale(1,1)
        win.Visible = false
        if not undockBtn then
            undockBtn = button(body, "Lepas ↗", UDim2.new(1,-74,1,-22), UDim2.fromOffset(66,19), card, function()
                if body.Parent == win then self:Dock(host) else self:Undock() end
            end)
            undockBtn.TextSize = 10
        end
        undockBtn.Text = "Lepas ↗"
    end
    function self:Undock()
        body.Parent, body.Position, body.Size = win, UDim2.fromOffset(0,38), UDim2.new(1,0,1,-38)
        if undockBtn then undockBtn.Text = "Tempel ↙" end
        self:Show()
    end
    function self:Destroy()
        for _, c in ipairs(self.conns) do c:Disconnect() end
        body:Destroy()
        gui:Destroy()
    end

    render()
    return self
end

return Finder
end)()
Library.Finder = Finder

local function thumb(id) return "rbxthumb://type=Asset&id=" .. id .. "&w=420&h=420" end
local ICON, BACK, AD = thumb(87697428137107), thumb(129396294138527), thumb(137143649537671)

local IDS = {
    home=10723407389, settings=10734950309, search=10734943674, minus=10734896206,
    ["maximize-2"]=10734886496, x=10747384394, list=10723433811, ["layout-grid"]=10723424838,
    terminal=10734982144, ["sliders-horizontal"]=10734963191, check=10709790644, info=10723415903,
    user=10747373176, palette=10734910430, bell=10709775704, swords=10734975692, eye=10723346959,
    ["gamepad-2"]=10723395215, ["message-circle"]=10734888000, star=10734966248, link=10723426722,
}
local loaded
local function icon(v)
    if not v then return "" end
    if type(v) == "number" then return thumb(v) end
    if v:find("rbx") == 1 then return v end
    if not IDS[v] and not loaded then
        loaded = true
        pcall(function()
            local src = game:HttpGet("https://raw.githubusercontent.com/dawid-scripts/Fluent/master/src/Icons.lua")
            for k, id in pairs(loadstring(src)().assets) do IDS[k:gsub("^lucide%-", "")] = id:match("%d+") end
        end)
    end
    return "rbxassetid://" .. (IDS[v] or IDS.star)
end

function Library.icon(v) return v and icon(v) or ICON end

local hex, WHITE, BLACK = Color3.fromHex, Color3.new(1,1,1), Color3.new(0,0,0)
local THEMES = {
    Asta   = {hex("#0F1722"), hex("#A8D8FF")}, Pink = {hex("#12111B"), hex("#FF92B8")},
    Purple = {hex("#171329"), hex("#BF97FF")}, Blue = {hex("#0C1727"), hex("#77BEFF")},
    Jade   = {hex("#0C1A18"), hex("#5FE3C0")}, Orange = {hex("#201613"), hex("#FFAF7D")},
}
local ORDER = {"Asta","Pink","Purple","Blue","Jade","Orange"}
local function palette(t)
    return {bg=t[1], accent=t[2], card=t[1]:Lerp(t[2], 0.08), sel=t[1]:Lerp(t[2], 0.28),
        text=WHITE, sub=hex("#B9B8C6")}
end

local function new(class, props, kids)
    local o = Instance.new(class)
    if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
    if o:IsA("GuiButton") then o.AutoButtonColor = false end
    for k, v in pairs(props or {}) do if k ~= "Parent" then o[k] = v end end
    for _, c in ipairs(kids or {}) do c.Parent = o end
    if props and props.Parent then o.Parent = props.Parent end
    return o
end
local function round(r) return new("UICorner", {CornerRadius=UDim.new(0, r)}) end
local function list(g, dir)
    return new("UIListLayout", {Padding=UDim.new(0,g), SortOrder=Enum.SortOrder.LayoutOrder,
        FillDirection=dir or Enum.FillDirection.Vertical})
end
local function press(i)
    return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end
local function run(f, ...) if f then task.spawn(f, ...) end end
local function ripple(lib, b)
    b.ClipsDescendants = true
    local sc = new("UIScale", {Parent=b})
    b.InputBegan:Connect(function(i)
        if not press(i) then return end
        lib:tween(sc, {Scale=0.965}, 0.09)
        local x, y = i.Position.X - b.AbsolutePosition.X, i.Position.Y - b.AbsolutePosition.Y
        local c = new("Frame", {AnchorPoint=Vector2.new(.5,.5), Position=UDim2.fromOffset(x,y),
            Size=UDim2.fromOffset(0,0), BackgroundTransparency=0.75, ZIndex=8, Parent=b}, {round(999)})
        lib:paint(c, "BackgroundColor3", "accent")
        lib:tween(c, {Size=UDim2.fromOffset(520,520), BackgroundTransparency=1}, 0.6)
        task.delay(0.62, function() c:Destroy() end)
    end)
    local function up() lib:tween(sc, {Scale=1}, 0.35, Enum.EasingStyle.Back) end
    b.InputEnded:Connect(up)
    b.MouseLeave:Connect(up)
end

function Library.new()
    local self = setmetatable({finders={}, bind={}, conns={}, theme="Asta", pal=palette(THEMES.Asta),
        wipeOn=true, notifs=true, corner="Kanan atas"}, Library)
    local parent = gethui and gethui()
    if not parent then
        local ok, core = pcall(function() return game:GetService("CoreGui") end)
        parent = ok and core or LP:WaitForChild("PlayerGui")
    end
    local old = parent:FindFirstChild("AstaUI3")
    if old then old:Destroy() end
    self.gui = new("ScreenGui", {Name="AstaUI3", ResetOnSpawn=false, IgnoreGuiInset=true,
        DisplayOrder=999, ZIndexBehavior=Enum.ZIndexBehavior.Sibling, Parent=parent})
    self.toasts = new("Frame", {BackgroundTransparency=1, Size=UDim2.new(0,285,1,-100), ZIndex=60,
        Parent=self.gui}, {list(8)})
    self:SetNotifyPosition(self.corner)
    table.insert(self.conns, UIS.InputChanged:Connect(function(i)
        local d = self.drag
        if d and (i == d.input or i.UserInputType == Enum.UserInputType.MouseMovement) then
            d.move(i.Position - d.start, i.Position)
        end
    end))
    table.insert(self.conns, UIS.InputEnded:Connect(function(i)
        local d = self.drag
        if d and (i == d.input or i.UserInputType == d.input.UserInputType) then
            self.drag = nil
            if d.stop then d.stop(i.Position - d.start) end
        end
    end))
    return self
end

function Library:startDrag(i, move, stop) self.drag = {input=i, start=i.Position, move=move, stop=stop} end
function Library:tween(o, p, t, s, d)
    local tw = TS:Create(o, TweenInfo.new(t or 0.3, s or Enum.EasingStyle.Quint, d or Enum.EasingDirection.Out), p)
    tw:Play()
    return tw
end
function Library:paint(o, prop, key)
    if not self.bind[o] then
        self.bind[o] = {}
        o.Destroying:Connect(function() self.bind[o] = nil end)
    end
    self.bind[o][prop] = key
    o[prop] = self.pal[key]
    return o
end
function Library:SetColors(bg, accent)
    self.pal = palette({bg, accent})
    for o, props in pairs(self.bind) do
        local goal = {}
        for p, k in pairs(props) do goal[p] = self.pal[k] end
        self:tween(o, goal, 0.45)
    end
end
function Library:SetTheme(name)
    if not THEMES[name] then return end
    self.theme = name
    self:SetColors(THEMES[name][1], THEMES[name][2])
end
function Library:Unload()
    for _, f in ipairs(self.finders) do f:Destroy() end
    for _, c in ipairs(self.conns) do c:Disconnect() end
    self.gui:Destroy()
end

function Library:text(parent, str, size, key, props)
    local l = new("TextLabel", {BackgroundTransparency=1, Text=str or "", TextSize=size,
        Font=Enum.Font.GothamBold, TextXAlignment=Enum.TextXAlignment.Left,
        TextTruncate=Enum.TextTruncate.AtEnd, Size=UDim2.new(1,0,0,size+5), Parent=parent})
    for k, v in pairs(props or {}) do l[k] = v end
    return self:paint(l, "TextColor3", key or "text")
end
function Library:image(parent, name, size, key, props)
    local i = new("ImageLabel", {BackgroundTransparency=1, Image=icon(name),
        Size=UDim2.fromOffset(size,size), Parent=parent})
    for k, v in pairs(props or {}) do i[k] = v end
    if key then self:paint(i, "ImageColor3", key) end
    return i
end
-- permukaan kaca
function Library:glass(o, radius, key, alpha)
    round(radius).Parent = o
    self:paint(o, "BackgroundColor3", key or "card")
    o.BackgroundTransparency = alpha or 0.2
    local rim = new("UIStroke", {Color=WHITE, Transparency=0.55, Thickness=1.3, ApplyStrokeMode=Enum.ApplyStrokeMode.Border, Parent=o})
    new("UIGradient", {Rotation=65, Parent=rim, Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),
        NumberSequenceKeypoint.new(0.5,0.85), NumberSequenceKeypoint.new(1,0.35)})})
    return o
end
function Library:circle(parent, name, size, fn, props)
    local b = new("TextButton", {Text="", Size=UDim2.fromOffset(size,size), Parent=parent})
    for k, v in pairs(props or {}) do b[k] = v end
    self:glass(b, size//2)
    self:image(b, name, size//2, "text", {AnchorPoint=Vector2.new(.5,.5), Position=UDim2.fromScale(.5,.5)})
    b.Activated:Connect(function() run(fn) end)
    return b
end

function Library:SetNotifyPosition(p)
    self.corner = p
    local right, top = p:find("Kanan") ~= nil, p:find("atas") ~= nil
    self.toasts.AnchorPoint = Vector2.new(right and 1 or 0, top and 0 or 1)
    self.toasts.Position = UDim2.new(right and 1 or 0, right and -12 or 12, top and 0 or 1, top and 60 or -12)
    self.toasts.UIListLayout.VerticalAlignment = top and Enum.VerticalAlignment.Top or Enum.VerticalAlignment.Bottom
end
function Library:Notify(c)
    if not self.notifs then return end
    local wrap = new("Frame", {BackgroundTransparency=1, Size=UDim2.new(1,0,0,72), Parent=self.toasts})
    local side = self.corner:find("Kanan") and 1 or -1
    local box = new("Frame", {Size=UDim2.fromScale(1,1), Position=UDim2.fromScale(side*1.2,0), Parent=wrap})
    self:glass(box, 16, "bg", 0.04)
    local dot = new("Frame", {Position=UDim2.fromOffset(12,16), Size=UDim2.fromOffset(32,32), Parent=box}, {round(16)})
    self:paint(dot, "BackgroundColor3", "accent")
    local pop = new("UIScale", {Scale=0, Parent=dot})
    self:image(dot, "check", 18, "bg", {Position=UDim2.fromOffset(7,7)})
    self:text(box, c.Title or "Info", 13, "text", {Position=UDim2.fromOffset(54,13), Size=UDim2.new(1,-90,0,18)})
    self:text(box, c.Description or "", 11, "sub", {Position=UDim2.fromOffset(54,32), Size=UDim2.new(1,-66,0,16)})
    local bar = new("Frame", {Position=UDim2.new(0,12,1,-10), Size=UDim2.new(1,-24,0,3), Parent=box}, {round(2)})
    self:paint(bar, "BackgroundColor3", "accent")
    local dur, gone = c.Duration or 4, false
    local function close()
        if gone or not wrap.Parent then return end
        gone = true
        self:tween(box, {Position=UDim2.fromScale(side*1.3,0)}, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In)
        task.delay(0.32, function() wrap:Destroy() end)
    end
    local x = new("TextButton", {Text="×", TextSize=18, BackgroundTransparency=1, Font=Enum.Font.Gotham,
        Position=UDim2.new(1,-32,0,6), Size=UDim2.fromOffset(24,24), Parent=box})
    self:paint(x, "TextColor3", "text")
    x.Activated:Connect(close)
    self:tween(box, {Position=UDim2.new()}, 0.55, Enum.EasingStyle.Back)
    self:tween(pop, {Scale=1}, 0.6, Enum.EasingStyle.Back)
    self:tween(bar, {Size=UDim2.fromOffset(0,3)}, dur, Enum.EasingStyle.Linear)
    task.delay(dur, close)
end

local function viewport()
    local cam = workspace.CurrentCamera
    return cam and cam.ViewportSize or Vector2.new(1280,720)
end
local function fit(w, h)
    local v = viewport()
    return math.min(1, (v.X-24)/w, (v.Y-60)/h)
end

---------------------------------------------------------------- MOBIL 3D
-- bodi mobil: irisan halus (Catmull-Rom) yang dijahit jadi permukaan segitiga
local function carGeometry()
    local tris, cyls = {}, {}
    local paint, glass, black = Color3.fromRGB(8,72,225), Color3.fromRGB(14,22,40), Color3.fromRGB(12,13,18)
    local white = Color3.new(1,1,1)
    local function V(x,y,z) return Vector3.new(x,y,z) end
    local function add(a,b,c,color,gloss)
        local n = (b-a):Cross(c-a)
        if n.Magnitude < 0.002 then return end
        n = n.Unit
        local mid = (a+b+c)/3
        if n:Dot(mid - V(0,1.4,mid.Z*0.8)) < 0 then n = -n end
        if gloss then -- pantulan "langit" yang dipanggang ke warna
            local sky = math.clamp(n.Y,0,1)^2 * 0.28
            local band = math.exp(-((n.Y-0.42)/0.11)^2) * 0.38
            color = color:Lerp(black, math.clamp(-n.Y + 0.25 - math.abs(n.Y)*0.5, 0, 0.4))
            local k = color == glass and 0.45 or 1
            color = color:Lerp(white, math.clamp((sky+band)*k, 0, 0.6))
        end
        table.insert(tris, {a,b,c,color})
    end
    local function spline(keys, z)
        local i = 1
        while i < #keys-1 and z > keys[i+1][1] do i += 1 end
        local p0, p1, p2, p3 = keys[math.max(i-1,1)], keys[i], keys[i+1], keys[math.min(i+2,#keys)]
        local t = math.clamp((z-p1[1])/(p2[1]-p1[1]), 0, 1)
        local out = {}
        for k = 2, #p1 do
            local m1 = (p2[k]-p0[k]) / math.max(p2[1]-p0[1], 0.01) * (p2[1]-p1[1])
            local m2 = (p3[k]-p1[k]) / math.max(p3[1]-p1[1], 0.01) * (p2[1]-p1[1])
            local t2, t3 = t*t, t*t*t
            out[k-1] = (2*t3-3*t2+1)*p1[k] + (t3-2*t2+t)*m1 + (-2*t3+3*t2)*p2[k] + (t3-t2)*m2
        end
        return out
    end
    local function loft(stations, colorFor, gloss)
        for s = 1, #stations-1 do
            local A, B = stations[s], stations[s+1]
            for k = 1, #A-1 do
                for _, sx in ipairs({1,-1}) do
                    local function m(p) return V(p.X*sx, p.Y, p.Z) end
                    local color = colorFor(k, s)
                    add(m(A[k]), m(B[k]), m(B[k+1]), color, gloss)
                    add(m(A[k]), m(B[k+1]), m(A[k+1]), color, gloss)
                end
            end
        end
    end
    -- z, lebar bawah, lebar pinggang, lebar bahu, y pinggang, y bahu, y tengah
    local body = {
        {-7.2, 2.2, 2.5, 1.7, 0.95, 1.12, 1.16}, {-6.4, 3.0, 3.3, 2.5, 1.15, 1.52, 1.50},
        {-4.4, 3.35, 3.65, 3.05, 1.70, 2.38, 2.02}, {-2.2, 3.15, 3.35, 2.75, 1.55, 2.25, 2.35},
        {0.6, 3.05, 3.3, 2.7, 1.50, 2.30, 2.45}, {3.0, 3.3, 3.75, 3.1, 1.80, 2.65, 2.55},
        {4.6, 3.35, 3.8, 3.15, 1.95, 2.75, 2.55}, {6.4, 3.1, 3.5, 2.9, 1.85, 2.50, 2.42},
        {7.0, 2.7, 3.1, 2.6, 1.80, 2.32, 2.30},
    }
    local wheelZ, R, wy = {-4.5, 4.5}, 1.62, 1.35
    local stations, N = {}, 44
    for i = 0, N do
        local z = -7.2 + 14.2*i/N
        local v = spline(body, z)
        local yb = 0.55
        for _, wz in ipairs(wheelZ) do
            local d = math.abs(z-wz)
            if d < R then yb = math.max(yb, wy + math.sqrt(R*R-d*d)) end
        end
        local yw, ys, yc = math.max(v[4], yb+0.06), v[5], v[6]
        ys = math.max(ys, yw+0.06)
        stations[i+1] = {V(v[1],yb,z), V(v[2],yw,z), V((v[2]+v[3])/2+0.12, (yw+ys)/2+0.14, z),
            V(v[3],ys,z), V(v[3]*0.55, ys*0.35+yc*0.65+0.06, z), V(0,yc,z)}
    end
    loft(stations, function() return paint end, true)
    -- tutup depan & belakang
    for _, st in ipairs({stations[1], stations[#stations]}) do
        local mid = V(0, 0.9, st[1].Z)
        for k = 1, #st-1 do
            for _, sx in ipairs({1,-1}) do
                add(mid, V(st[k].X*sx, st[k].Y, st[k].Z), V(st[k+1].X*sx, st[k+1].Y, st[k+1].Z), black)
            end
        end
    end
    -- kabin: z, lebar kaca bawah, y bawah, lebar atap, y atap
    local cab = {
        {-2.9, 2.35, 2.20, 2.1, 2.24}, {-1.4, 2.55, 2.20, 2.0, 3.18}, {0.2, 2.55, 2.20, 1.85, 3.62},
        {1.7, 2.45, 2.30, 1.7, 3.52}, {3.3, 2.1, 2.40, 1.4, 3.02}, {4.8, 1.6, 2.45, 1.1, 2.56},
    }
    local top, M = {}, 22
    for i = 0, M do
        local z = -2.9 + 7.7*i/M
        local v = spline(cab, z)
        top[i+1] = {V(v[1],v[2],z), V((v[1]+v[3])/2+0.08, (v[2]+v[4])/2+0.08, z), V(v[3],v[4],z),
            V(v[3]*0.5,v[4]+0.1,z), V(0,v[4]+0.13,z)}
    end
    loft(top, function(k, s)
        if k >= 3 and s >= 8 and s <= 14 then return paint end
        if s >= 15 and k <= 2 then return paint end
        if s >= 15 then return (s % 2 == 0) and black or paint end
        return glass
    end, true)
    -- lampu, grill, splitter, diffuser, spoiler, spion
    local function quad(a,b,c,d,color) add(a,b,c,color) add(a,c,d,color) end
    local function slab(x1,x2,y1,y2,z1,z2,color)
        local p = {}
        for _, x in ipairs({x1,x2}) do for _, y in ipairs({y1,y2}) do for _, z in ipairs({z1,z2}) do
            table.insert(p, V(x,y,z)) end end end
        for _, f in ipairs({{1,2,4,3},{5,6,8,7},{1,2,6,5},{3,4,8,7},{1,3,7,5},{2,4,8,6}}) do
            quad(p[f[1]],p[f[2]],p[f[3]],p[f[4]],color)
        end
    end
    slab(-1.5,1.5, 0.62,1.0, -7.32,-7.2, black)
    slab(-2.9,2.9, 0.42,0.6, -7.45,-5.9, black)
    slab(-2.9,2.9, 0.42,0.62, 5.9,7.15, black)
    slab(-2.5,2.5, 1.95,2.12, 7.02,7.08, Color3.fromRGB(255,35,55))
    slab(-3.0,3.0, 2.92,3.04, 6.1,7.0, paint)
    for _, x in ipairs({-1,1}) do
        quad(V(x*1.35,1.56,-6.42), V(x*2.55,1.66,-6.22), V(x*2.85,1.92,-5.62), V(x*1.6,1.74,-5.85),
            Color3.fromRGB(215,240,255))
        slab(x*1.7,x*2.0, 2.4,2.95, 6.4,6.6, black)
        slab(x*3.0,x*3.75, 2.55,2.85, -1.9,-1.45, paint)
        slab(x*2.45,x*3.1, 2.48,2.56, -1.75,-1.6, black)
        slab(x*2.85,x*3.12, 0.45,0.68, -2.9,2.9, black)
        slab(x*3.25,x*3.36, 1.05,1.75, 1.7,2.4, black)
        for _, z in ipairs(wheelZ) do
            slab(x*1.2,x*1.3, 0.6,1.95, z-1.55,z+1.55, black)
            local function cyl(cx, w, d, color) table.insert(cyls, {V(x*cx,wy,z), w, d, color}) end
            cyl(3.05, 1.15, 2.9, Color3.fromRGB(16,16,20))
            cyl(3.66, 0.1, 2.15, Color3.fromRGB(205,212,225))
            cyl(3.69, 0.1, 1.82, Color3.fromRGB(34,36,44))
            cyl(3.8, 0.1, 0.55, Color3.fromRGB(225,230,240))
            for n = 0, 4 do
                local a = n*math.pi*2/5
                for _, off in ipairs({-0.13, 0.13}) do
                    local u, w = V(0, math.cos(a+off), math.sin(a+off)), V(0, math.cos(a+off*0.3), math.sin(a+off*0.3))
                    quad(V(x*3.77,wy,z), V(x*3.77,wy,z)+w*0.3, V(x*3.77,wy,z)+u*1.0, V(x*3.77,wy,z)+u*0.95,
                        Color3.fromRGB(215,220,232))
                end
            end
        end
    end
    return tris, cyls
end

function Library.CarViewport(lib, parent, modelId)
    local vf = Instance.new("ViewportFrame")
    vf.BackgroundTransparency, vf.BorderSizePixel, vf.Active = 1, 0, true
    vf.Ambient, vf.LightColor = Color3.fromRGB(135,140,165), Color3.new(1,1,1)
    vf.LightDirection = Vector3.new(-1,-2,-1)
    vf.Parent = parent
    local cam = Instance.new("Camera")
    cam.FieldOfView = 30
    cam.Parent = vf
    vf.CurrentCamera = cam

    local model, center, dist
    if modelId then
        pcall(function()
            model = game:GetObjects("rbxassetid://" .. modelId)[1]
            model.Parent = vf
            local cf, size = model:GetBoundingBox()
            center, dist = cf.Position, size.Magnitude * 1.6
        end)
        if not center and model then model:Destroy() model = nil end
    end
    if not center then
        -- permukaan segitiga dari dua WedgePart, plus salinan cermin sebagai pantulan lantai
        local function part(class, size, cf, color, alpha, material)
            local p = Instance.new(class)
            p.Anchored, p.CastShadow, p.Size, p.CFrame, p.Color = true, false, size, cf, color
            p.Transparency, p.Material = alpha, material or Enum.Material.SmoothPlastic
            p.Parent = vf
            return p
        end
        local function triangle(a, b, c, color, alpha)
            local ab, ac, bc = b-a, c-a, c-b
            local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
            if abd > acd and abd > bcd then c, a = a, c elseif acd > bcd and acd > abd then a, b = b, a end
            ab, ac, bc = b-a, c-a, c-b
            local right = ac:Cross(ab).Unit
            local up = bc:Cross(right).Unit
            local back = bc.Unit
            local height = math.abs(ab:Dot(up))
            part("WedgePart", Vector3.new(0.05, height, math.abs(ab:Dot(back))),
                CFrame.fromMatrix((a+b)/2, right, up, back), color, alpha)
            part("WedgePart", Vector3.new(0.05, height, math.abs(ac:Dot(back))),
                CFrame.fromMatrix((a+c)/2, -right, up, -back), color, alpha)
        end
        local tris, cyls = carGeometry()
        for _, pass in ipairs({{1, 0}, {-1, 0.76}}) do
            local flip, alpha = pass[1], pass[2]
            local function m(p) return Vector3.new(p.X, p.Y*flip, p.Z) end
            for _, t in ipairs(tris) do triangle(m(t[1]), m(t[2]), m(t[3]), t[4], alpha) end
            for _, c in ipairs(cyls) do
                local p = part("Part", Vector3.new(c[2], c[3], c[3]), CFrame.new(m(c[1])), c[4], alpha)
                p.Shape = Enum.PartType.Cylinder
            end
        end
        center, dist = Vector3.new(0, 1.3, 0), 34
    end

    local yaw, pitch, held, touched = math.rad(130), math.rad(16), false, 0
    local function look()
        local flat = math.cos(pitch) * dist
        cam.CFrame = CFrame.lookAt(center + Vector3.new(math.sin(yaw)*flat, math.sin(pitch)*dist,
            math.cos(yaw)*flat), center)
    end
    look()
    vf.InputBegan:Connect(function(i)
        if i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        local y0, p0 = yaw, pitch
        held = true
        lib:startDrag(i, function(d)
            yaw = y0 - d.X * 0.012
            pitch = math.clamp(p0 + d.Y * 0.006, 0.03, 1.1)
            look()
        end, function() held, touched = false, os.clock() end)
    end)
    table.insert(lib.conns, game:GetService("RunService").RenderStepped:Connect(function(dt)
        if not held and vf.Visible and os.clock() - touched > 2 then
            yaw += (dt or 0.016) * 0.4
            look()
        end
    end))
    return vf
end

---------------------------------------------------------------- KEY SYSTEM
function Library:CreateKeySystem(cfg)
    local lib = self
    lib:SetTheme(cfg.Theme or "Asta")
    local f = new("Frame", {AnchorPoint=Vector2.new(.5,.5), Position=UDim2.fromScale(.5,.5),
        Size=UDim2.fromOffset(330,210), Parent=lib.gui})
    lib:glass(f, 20, "bg", 0.05)
    local sc = new("UIScale", {Scale=0.6, Parent=f})
    lib:tween(sc, {Scale=fit(330,210)}, 0.5, Enum.EasingStyle.Back)
    lib:image(f, ICON, 44, nil, {Position=UDim2.fromOffset(18,16)})
    lib:text(f, cfg.Title or "Key System", 17, "text", {Position=UDim2.fromOffset(72,20), Size=UDim2.new(1,-84,0,20)})
    lib:text(f, "Masukkan key kamu", 11, "sub", {Position=UDim2.fromOffset(72,42), Size=UDim2.new(1,-84,0,16)})
    local box = new("TextBox", {Position=UDim2.fromOffset(18,74), Size=UDim2.new(1,-36,0,36), Text="",
        PlaceholderText="Key...", ClearTextOnFocus=false, TextSize=13, Font=Enum.Font.GothamMedium, Parent=f})
    lib:glass(box, 12)
    lib:paint(box, "TextColor3", "text")
    local row = new("Frame", {BackgroundTransparency=1, Position=UDim2.fromOffset(18,118),
        Size=UDim2.new(1,-36,0,30), Parent=f}, {list(8, Enum.FillDirection.Horizontal)})
    local KS = {}
    local function pill(parent, label, size, key, alpha, fn)
        local b = new("TextButton", {Text=label, Size=size, TextSize=12, Font=Enum.Font.GothamBold, Parent=parent})
        lib:glass(b, 12, key, alpha)
        lib:paint(b, "TextColor3", key == "accent" and "bg" or "text")
        b.Activated:Connect(function() run(fn) end)
        return b
    end
    function KS:CreateSocialButton(c)
        local b = pill(row, c.Type or "Link", UDim2.fromOffset(94,30), "card", 0.2, function()
            if setclipboard then setclipboard(c.Link or "") end
            lib:Notify({Title="Link "..(c.Type or ""), Description=c.Link})
        end)
        b.LayoutOrder = c.Order or 1
    end
    function KS:CreateButton(c)
        pill(f, c.Description or "Verify", UDim2.new(1,-36,0,38), "accent", 0, c.Callback).Position = UDim2.fromOffset(18,158)
    end
    function KS:GetText() return (box.Text:gsub("%s", "")) end
    function KS:Notify(c) lib:Notify(c) end
    function KS:Destroy() f:Destroy() end
    return KS
end

---------------------------------------------------------------- WINDOW
function Library:CreateWindow(cfg)
    local lib = self
    lib:SetTheme(cfg.Theme or "Asta")
    local W, H = cfg.Size and cfg.Size.X or 600, cfg.Size and cfg.Size.Y or 350
    local Window, tabs = {}, {}
    local current, pos, maxed, open = nil, 1, false, true
    local zoom = 1
    local function S(w, h) return fit(w or W, h or H) * zoom end

    local shell = new("Frame", {AnchorPoint=Vector2.new(.5,.5), Position=UDim2.fromScale(.5,.5),
        Size=UDim2.fromOffset(W,H), ClipsDescendants=true, Active=true, Parent=lib.gui})
    lib:glass(shell, 18, "bg", 0.04)
    shell.UIStroke.Transparency = 0.6
    lib:paint(shell.UIStroke, "Color", "accent")
    local scale = new("UIScale", {Scale=0, Parent=shell})
    local art = new("ImageLabel", {BackgroundTransparency=1, Size=UDim2.fromScale(1,1), ScaleType=Enum.ScaleType.Crop,
        Image=cfg.Background and icon(cfg.Background) or BACK, ImageTransparency=0.45, Parent=shell}, {round(18)})

    local tex = new("Frame", {BackgroundTransparency=1, ClipsDescendants=true, Position=UDim2.fromOffset(10,10),
        Size=UDim2.new(1,-20,1,-20), Parent=shell})
    for x = 0, 27 do
        for y = 0, 17 do
            local st = new("Frame", {Position=UDim2.fromOffset(x*34+7, y*34+7), Size=UDim2.fromOffset(19,19),
                BackgroundTransparency=0.9, Parent=tex}, {round(10), new("UIGradient", {Rotation=90,
                Color=ColorSequence.new(WHITE, hex("#303040"))})})
            lib:paint(st, "BackgroundColor3", "accent")
        end
    end
    local function layer(z, parent)
        return new("Frame", {BackgroundTransparency=1, Size=UDim2.fromScale(1,1), ZIndex=z, Parent=parent or shell})
    end
    local home, pageRoot, head, over = layer(2), layer(3), layer(5), layer(10)
    pageRoot.Visible = false

    ------------------------------------------------ HOME
    local marquee = lib:text(home, "", 34, "accent", {Position=UDim2.fromOffset(0,70), Size=UDim2.fromOffset(2400,40),
        TextTransparency=0.82, TextTruncate=Enum.TextTruncate.None, Font=Enum.Font.GothamBlack})
    local brand = new("Frame", {BackgroundTransparency=1, Position=UDim2.fromOffset(14,10),
        Size=UDim2.fromOffset(220,60), Parent=home})
    lib:image(brand, ICON, 26, nil, {}).Parent = brand
    lib:text(brand, cfg.Title or "AstaRaids", 13, "text", {Position=UDim2.fromOffset(34,4), Size=UDim2.fromOffset(180,18)})
    lib:text(brand, LP.DisplayName, 11, "text", {Position=UDim2.fromOffset(2,32), Size=UDim2.fromOffset(200,14)})
    lib:text(brand, "@"..LP.Name, 9, "sub", {Position=UDim2.fromOffset(2,46), Size=UDim2.fromOffset(200,12)})
    lib:text(home, cfg.GameTitle or "AstaRaids Hub", 18, "text", {Position=UDim2.new(0,16,1,-90), Size=UDim2.new(.5,0,0,22)})
    lib:text(home, cfg.Description or cfg.Subtitle or "", 10, "sub", {Position=UDim2.new(0,16,1,-66), Size=UDim2.new(.5,0,0,14)})
    local links = new("Frame", {BackgroundTransparency=1, Position=UDim2.new(0,16,1,-44), Size=UDim2.new(.55,0,0,28),
        Parent=home}, {list(8, Enum.FillDirection.Horizontal)})
    for _, l in ipairs(cfg.Links or {{Name="Discord", Url="https://discord.gg/example"}}) do
        local b = new("TextButton", {Text=l.Name, Size=UDim2.fromOffset(78,28), TextSize=11,
            Font=Enum.Font.GothamBold, Parent=links})
        lib:glass(b, 14, "bg", 0.25)
        lib:paint(b, "TextColor3", "text")
        b.Activated:Connect(function()
            if setclipboard then setclipboard(l.Url) end
            lib:Notify({Title=l.Name.." disalin", Description=l.Url})
        end)
    end

    -- mobil 3D (geser untuk memutar)
    if cfg.Car ~= false then
        local car = Library.CarViewport(lib, home, cfg.CarModel)
        car.Position, car.Size = UDim2.fromOffset(8,72), UDim2.new(1,-292,1,-166)
    end

    -- roda menu
    local wheel = new("TextButton", {Text="", BackgroundTransparency=1, Position=UDim2.new(1,-270,0,46),
        Size=UDim2.new(0,270,1,-46), ClipsDescendants=true, Parent=home})
    for i = -10, 10 do -- garis busur
        local tick = new("Frame", {BackgroundTransparency=0.75, AnchorPoint=Vector2.new(0,.5), Rotation=-i*3,
            Position=UDim2.new(0, 30 + i*i*0.8, .5, i*16), Size=UDim2.fromOffset(i%5 == 0 and 12 or 7, 1), Parent=wheel})
        lib:paint(tick, "BackgroundColor3", "text")
    end
    local dot = new("Frame", {AnchorPoint=Vector2.new(.5,.5), Position=UDim2.new(0,30,.5,0),
        Size=UDim2.fromOffset(9,9), Parent=wheel}, {round(9)})
    lib:paint(dot, "BackgroundColor3", "accent")

    local openPage
    local function drawWheel(t)
        for i, tab in ipairs(tabs) do
            local d = i - pos
            local a = math.abs(d)
            local near = math.max(0, 1 - a)
            tab.wheel.Visible = a < 3.2
            lib:tween(tab.wheel, {Position=UDim2.new(0, 46 + d*d*9, .5, d*52),
                Size=UDim2.fromOffset(150 + near*45, 36 + near*10)}, t or 0.35)
            lib:tween(tab.wheel, {BackgroundTransparency = near > .5 and 0.25 or 0.7}, t or 0.35)
            local fade = math.clamp(a*0.3, 0, 0.85)
            tab.wTitle.TextTransparency, tab.wIcon.ImageTransparency = fade, fade
            tab.wSub.Visible = near > .5
            tab.wTitle.Position = UDim2.fromOffset(52, near > .5 and 7 or 9)
        end
        local cur = tabs[math.clamp(math.floor(pos+.5), 1, math.max(#tabs,1))]
        if cur then marquee.Text = string.rep(cur.title:upper().."   ", 8) end
    end
    local function snap() pos = math.clamp(math.floor(pos+.5), 1, #tabs) drawWheel() end
    local moved = 0
    local function wheelDrag(i)
        if not press(i) then return end
        local start = pos
        moved = 0
        lib:startDrag(i, function(d)
            moved = math.max(moved, math.abs(d.Y))
            pos = math.clamp(start - d.Y/(52*scale.Scale), 0.7, #tabs+0.3)
            drawWheel(0.08)
        end, snap)
    end
    wheel.InputBegan:Connect(wheelDrag)
    table.insert(lib.conns, UIS.InputChanged:Connect(function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseWheel or not home.Visible or not open then return end
        local m, a, s = i.Position, wheel.AbsolutePosition, wheel.AbsoluteSize
        if m.X >= a.X and m.X <= a.X+s.X and m.Y >= a.Y and m.Y <= a.Y+s.Y then
            pos = math.clamp(math.floor(pos+.5) - i.Position.Z, 1, #tabs)
            drawWheel()
        end
    end))
    table.insert(lib.conns, RS.RenderStepped:Connect(function()
        if home.Visible then marquee.Position = UDim2.fromOffset(-(os.clock()*28 % 300), 70) end
    end))

    ------------------------------------------------ WIPE 4 GARIS
    local K = NumberSequenceKeypoint.new
    local stripes = {}
    for n = 1, 4 do
        local f = new("Frame", {Size=UDim2.fromScale(1,1), ZIndex=8, Visible=false, Parent=shell}, {round(18)})
        lib:paint(f, "BackgroundColor3", n % 2 == 1 and "accent" or "bg")
        local a = n == 1 and 0.001 or (n-1)*0.25
        local b = n == 4 and 0.998 or n*0.25 + 0.002
        local g = new("UIGradient", {Rotation=16, Transparency=NumberSequence.new({
            K(0,1), K(a,1), K(a+0.0005,0), K(b,0), K(b+0.0005,1), K(1,1)}), Parent=f})
        stripes[n] = {f, g}
    end
    local busy
    local function transition(change)
        if not lib.wipeOn then change() return end
        if busy then return end
        busy = true
        for n, st in ipairs(stripes) do
            st[1].Visible, st[2].Offset = true, Vector2.new(-1.3,0)
            task.delay((n-1)*0.045, function()
                lib:tween(st[2], {Offset=Vector2.new(0,0)}, 0.26, Enum.EasingStyle.Quart)
            end)
        end
        task.delay(0.42, function()
            change()
            for n, st in ipairs(stripes) do
                task.delay((n-1)*0.045, function()
                    lib:tween(st[2], {Offset=Vector2.new(1.3,0)}, 0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
                end)
            end
            task.delay(0.46, function()
                for _, st in ipairs(stripes) do st[1].Visible = false end
                busy = false
            end)
        end)
    end

    ------------------------------------------------ HEADER
    local right = new("Frame", {BackgroundTransparency=1, AnchorPoint=Vector2.new(1,0), Position=UDim2.new(1,-10,0,8),
        Size=UDim2.fromOffset(140,30), Parent=head})
    local back, menu, drawer, search
    openPage = function(tab)
        transition(function()
            current, pos = tab, tab.index
            home.Visible, pageRoot.Visible, back.Visible, menu.Visible = false, true, true, true
            for _, t in ipairs(tabs) do t.root.Visible = t == tab end
            tab.root.Position = UDim2.fromOffset(0,18)
            lib:tween(tab.root, {Position=UDim2.new()}, 0.45, Enum.EasingStyle.Back)
            for n, o in ipairs(tab.items) do
                local sc = o:FindFirstChildOfClass("UIScale") or new("UIScale", {Parent=o})
                sc.Scale = 0.7
                task.delay(math.min(n,8)*0.05, function() lib:tween(sc, {Scale=1}, 0.45, Enum.EasingStyle.Back) end)
            end
        end)
    end
    local function goHome()
        transition(function()
            current = nil
            home.Visible, pageRoot.Visible, back.Visible, menu.Visible = true, false, false, false
            drawWheel(0)
        end)
    end

    ------------------------------------------------ DRAWER PILIHAN
    function drawer(title, options, chosen, pick)
        over:ClearAllChildren()
        local scrim = new("TextButton", {Text="", BackgroundColor3=BLACK, BackgroundTransparency=1,
            Size=UDim2.fromScale(1,1), Parent=over}, {round(18)})
        lib:tween(scrim, {BackgroundTransparency=0.45}, 0.25)
        local p = new("Frame", {Position=UDim2.new(1,8,0,8), Size=UDim2.new(0,230,1,-16), Active=true, Parent=over})
        lib:glass(p, 16, "bg", 0.03)
        lib:tween(p, {Position=UDim2.new(1,-238,0,8)}, 0.4)
        local function close()
            lib:tween(scrim, {BackgroundTransparency=1}, 0.2)
            lib:tween(p, {Position=UDim2.new(1,8,0,8)}, 0.25)
            task.delay(0.26, function() if p.Parent then p:Destroy() scrim:Destroy() end end)
        end
        scrim.Activated:Connect(close)
        lib:text(p, title, 13, "text", {Position=UDim2.fromOffset(14,12), Size=UDim2.new(1,-50,0,18)})
        lib:circle(p, "x", 24, close, {Position=UDim2.new(1,-34,0,9)})
        local q = new("TextBox", {Position=UDim2.fromOffset(10,42), Size=UDim2.new(1,-20,0,32), Text="",
            PlaceholderText="Cari pilihan...", TextSize=11, Font=Enum.Font.GothamMedium,
            ClearTextOnFocus=false, Parent=p})
        lib:glass(q, 12)
        lib:paint(q, "TextColor3", "text")
        local sc = new("ScrollingFrame", {BackgroundTransparency=1, Position=UDim2.fromOffset(10,82),
            Size=UDim2.new(1,-20,1,-110), CanvasSize=UDim2.new(), AutomaticCanvasSize=Enum.AutomaticSize.Y,
            ScrollBarThickness=2, Parent=p}, {list(5)})
        lib:text(p, "Ketuk di luar untuk menutup", 9, "sub", {Position=UDim2.new(0,14,1,-22), Size=UDim2.new(1,-28,0,14)})
        local rows = {}
        for n, o in ipairs(options) do
            local b = new("TextButton", {Text="", LayoutOrder=n, Size=UDim2.new(1,-4,0,32), Parent=sc})
            lib:glass(b, 10, chosen(o) and "sel" or "card")
            lib:text(b, tostring(o), 11, "text", {Position=UDim2.fromOffset(12,0), Size=UDim2.new(1,-40,1,0)})
            local ck = lib:image(b, "check", 14, "accent", {Position=UDim2.new(1,-24,.5,-7), Visible=chosen(o)})
            b.Activated:Connect(function()
                local keep = pick(o)
                for _, r in ipairs(rows) do
                    r.check.Visible = chosen(r.value)
                    lib:paint(r.button, "BackgroundColor3", chosen(r.value) and "sel" or "card")
                end
                if not keep then close() end
            end)
            rows[n] = {button=b, check=ck, value=o}
        end
        q:GetPropertyChangedSignal("Text"):Connect(function()
            for _, r in ipairs(rows) do r.button.Visible = tostring(r.value):lower():find(q.Text:lower(),1,true) ~= nil end
        end)
    end

    ------------------------------------------------ PENCARIAN
    function search()
        over:ClearAllChildren()
        local scrim = new("TextButton", {Text="", BackgroundTransparency=1, Size=UDim2.fromScale(1,1), Parent=over})
        local bar = new("Frame", {AnchorPoint=Vector2.new(1,0), Position=UDim2.new(1,-112,0,8),
            Size=UDim2.fromOffset(30,30), ClipsDescendants=true, Parent=over})
        lib:glass(bar, 15, "bg", 0.05)
        lib:tween(bar, {Size=UDim2.fromOffset(260,30)}, 0.35, Enum.EasingStyle.Back)
        local q = new("TextBox", {BackgroundTransparency=1, Position=UDim2.fromOffset(12,0), Size=UDim2.new(1,-44,1,0),
            Text="", PlaceholderText="Cari tab...", TextSize=11, Font=Enum.Font.GothamMedium,
            TextXAlignment=Enum.TextXAlignment.Left, ClearTextOnFocus=false, Parent=bar})
        lib:paint(q, "TextColor3", "text")
        local res = new("ScrollingFrame", {AnchorPoint=Vector2.new(1,0), Position=UDim2.new(1,-112,0,44),
            Size=UDim2.fromOffset(260,0), CanvasSize=UDim2.new(), AutomaticCanvasSize=Enum.AutomaticSize.Y,
            ScrollBarThickness=2, Parent=over}, {list(3)})
        lib:glass(res, 14, "bg", 0.04)
        lib:tween(res, {Size=UDim2.fromOffset(260,190)}, 0.35)
        local function close() over:ClearAllChildren() end
        scrim.Activated:Connect(close)
        lib:circle(bar, "x", 24, close, {Position=UDim2.new(1,-27,0,3)})
        local rows = {}
        for n, t in ipairs(tabs) do
            local b = new("TextButton", {Text="", LayoutOrder=n, Size=UDim2.new(1,-4,0,34), Parent=res})
            lib:glass(b, 10, "card", 0.35)
            lib:image(b, t.iconName, 15, "accent", {Position=UDim2.fromOffset(12,10)})
            lib:text(b, t.title, 11, "text", {Position=UDim2.fromOffset(38,0), Size=UDim2.new(1,-70,1,0)})
            lib:text(b, "Tab", 9, "sub", {Position=UDim2.new(1,-30,0,0), Size=UDim2.new(0,24,1,0)})
            b.Activated:Connect(function() close() openPage(t) end)
            rows[n] = {b, t.title:lower()}
        end
        q:GetPropertyChangedSignal("Text"):Connect(function()
            for _, r in ipairs(rows) do r[1].Visible = r[2]:find(q.Text:lower(),1,true) ~= nil end
        end)
    end

    back = lib:circle(head, "x", 30, goHome, {Position=UDim2.fromOffset(10,8), Visible=false})
    back:FindFirstChildOfClass("ImageLabel"):Destroy()
    lib:text(back, "←", 18, "text", {Size=UDim2.fromScale(1,1), TextXAlignment=Enum.TextXAlignment.Center})
    menu = lib:circle(head, "list", 30, function()
        local names = {}
        for i, t in ipairs(tabs) do names[i] = t.title end
        drawer("Menu", names, function(n) return current and current.title == n end, function(n)
            for _, t in ipairs(tabs) do if t.title == n then openPage(t) end end
        end)
    end, {Position=UDim2.fromOffset(46,8), Visible=false})

    local float = new("TextButton", {Text="", AnchorPoint=Vector2.new(.5,.5), Position=UDim2.new(0,110,0,90),
        Size=UDim2.fromOffset(176,46), Visible=false, Parent=lib.gui})
    round(23).Parent = float
    lib:paint(float, "BackgroundColor3", "bg")
    local edge = new("UIStroke", {Thickness=2, Color=WHITE, ApplyStrokeMode=Enum.ApplyStrokeMode.Border, Parent=float})
    local spin = new("UIGradient", {Color=ColorSequence.new(hex("#A8D8FF"), hex("#FF8FB8")), Parent=edge})
    new("ImageLabel", {BackgroundTransparency=1, Image=ICON, Position=UDim2.fromOffset(6,6),
        Size=UDim2.fromOffset(34,34), Parent=float}, {round(17)})
    lib:text(float, "Open "..(cfg.Title or "AstaRaids"), 12, "text", {Position=UDim2.fromOffset(48,0), Size=UDim2.new(1,-72,1,0)})
    lib:text(float, "›", 20, "text", {Position=UDim2.new(1,-22,0,0), Size=UDim2.new(0,12,1,0)})
    local floatScale = new("UIScale", {Parent=float})
    table.insert(lib.conns, RS.RenderStepped:Connect(function()
        if float.Visible then spin.Rotation = os.clock()*90 % 360 end
    end))

    local bottom, showBar, morphing = nil, true, false
    local home0 = shell.Position
    local function morph(fromPos, fromSize, toPos, toSize, done)
        local blob = new("Frame", {AnchorPoint=Vector2.new(.5,.5), Position=fromPos, Size=fromSize, ZIndex=40,
            BackgroundColor3=BLACK, Parent=lib.gui})
        local cr = round(22)
        cr.Parent = blob
        lib:tween(blob, {Position=toPos, Size=toSize}, 0.45, Enum.EasingStyle.Back, Enum.EasingDirection.InOut)
        lib:tween(cr, {CornerRadius=UDim.new(0,28)}, 0.3)
        task.delay(0.46, function()
            done()
            lib:tween(blob, {BackgroundTransparency=1}, 0.18)
            task.delay(0.2, function() blob:Destroy() end)
        end)
    end
    function Window:Toggle()
        if morphing then return end
        morphing, open = true, not open
        local big = UDim2.fromOffset(W*S(), H*S())
        if not open then
            home0 = shell.Position
            shell.Visible, bottom.Visible = false, false
            morph(home0, big, float.Position, float.Size, function()
                float.Visible, morphing = true, false
                floatScale.Scale = 0.8
                lib:tween(floatScale, {Scale=1}, 0.4, Enum.EasingStyle.Back)
            end)
        else
            float.Visible = false
            morph(float.Position, float.Size, home0, big, function()
                shell.Visible, bottom.Visible, morphing = true, showBar, false
                scale.Scale = S()*0.92
                lib:tween(scale, {Scale=S()}, 0.4, Enum.EasingStyle.Back)
            end)
        end
    end
    float.InputBegan:Connect(function(i)
        if not press(i) then return end
        local p = float.Position
        lib:jellyDrag(i, float, function(d)
            float.Position = UDim2.new(p.X.Scale, p.X.Offset+d.X, p.Y.Scale, p.Y.Offset+d.Y)
        end, function(d) if d.Magnitude < 8 then Window:Toggle() end end)
    end)

    -- bar zoom di bawah
    bottom = new("Frame", {AnchorPoint=Vector2.new(.5,1), Position=UDim2.new(.5,0,1,-10),
        Size=UDim2.fromOffset(252,40), Parent=lib.gui})
    lib:glass(bottom, 20, "bg", 0.08)
    lib:paint(bottom.UIStroke, "Color", "accent")
    bottom.UIStroke.Transparency = 0.3
    local pct
    local function setZoom(z)
        zoom = math.clamp(z, 0.5, 1.4)
        pct.Text = math.floor(zoom*100+0.5).."%"
        lib:tween(scale, {Scale=S()}, 0.35, Enum.EasingStyle.Back)
    end
    local function tool(x, w, label, iconName, fn)
        local b = new("TextButton", {Text=label or "", TextSize=16, Font=Enum.Font.GothamBold,
            Position=UDim2.fromOffset(x,5), Size=UDim2.fromOffset(w,30), Parent=bottom})
        lib:glass(b, 15)
        lib:paint(b, "TextColor3", "text")
        if iconName then lib:image(b, iconName, 15, "text", {Position=UDim2.new(.5,-7,.5,-7)}) end
        ripple(lib, b)
        b.Activated:Connect(fn)
        return b
    end
    tool(8, 34, "−", nil, function() setZoom(zoom-0.1) end)
    pct = tool(46, 52, "100%", nil, function() setZoom(1) end)
    pct.TextSize = 12
    lib:paint(pct, "TextColor3", "accent")
    tool(102, 34, "+", nil, function() setZoom(zoom+0.1) end)
    tool(140, 32, nil, "list", function()
        local names = {}
        for i, t in ipairs(tabs) do names[i] = t.title end
        drawer("Menu", names, function(n) return current and current.title == n end, function(n)
            for _, t in ipairs(tabs) do if t.title == n then openPage(t) end end
        end)
    end)
    tool(176, 32, nil, "maximize-2", function() lib:tween(shell, {Position=UDim2.fromScale(.5,.5)}, 0.45, Enum.EasingStyle.Back) end)
    tool(212, 32, nil, "minus", function() Window:Toggle() end)
    local function resize(w, h)
        W, H = w, h
        lib:tween(shell, {Size=UDim2.fromOffset(w,h)}, 0.35)
        lib:tween(scale, {Scale=S(w,h)}, 0.35)
    end
    local normal
    lib:circle(right, "search", 30, function() search() end, {Position=UDim2.fromOffset(0,0)})
    lib:circle(right, "minus", 30, function() Window:Toggle() end, {Position=UDim2.fromOffset(36,0)})
    lib:circle(right, "maximize-2", 30, function()
        maxed = not maxed
        if maxed then
            normal = Vector2.new(W,H)
            local v = viewport()
            resize(math.max(W, v.X-40), math.max(H, v.Y-80))
            shell.Position = UDim2.fromScale(.5,.5)
        else
            resize(normal.X, normal.Y)
        end
    end, {Position=UDim2.fromOffset(72,0)})
    lib:circle(right, "x", 30, function()
        drawer("Tutup UI?", {"Ya, tutup", "Batal"}, function() return false end, function(o)
            if o == "Ya, tutup" then lib:Unload() end
        end)
    end, {Position=UDim2.fromOffset(108,0)})

    local drag = new("Frame", {BackgroundTransparency=1, Position=UDim2.fromOffset(84,0),
        Size=UDim2.new(1,-240,0,42), Active=true, Parent=head})
    drag.InputBegan:Connect(function(i)
        if not press(i) then return end
        local p = shell.Position
        lib:jellyDrag(i, shell, function(d)
            shell.Position = UDim2.new(p.X.Scale, p.X.Offset+d.X, p.Y.Scale, p.Y.Offset+d.Y)
        end)
    end)
    local grip = new("TextButton", {Text="//", TextSize=14, Font=Enum.Font.GothamBold, BackgroundTransparency=1,
        AnchorPoint=Vector2.new(1,1), Position=UDim2.new(1,-2,1,-2), Size=UDim2.fromOffset(24,24), ZIndex=9, Parent=shell})
    lib:paint(grip, "TextColor3", "accent")
    grip.InputBegan:Connect(function(i)
        if not press(i) then return end
        local w, h, s, p = W, H, scale.Scale, shell.Position
        lib:startDrag(i, function(d)
            W = math.clamp(w + d.X/s, 500, 900)
            H = math.clamp(h + d.Y/s, 300, 560)
            shell.Size = UDim2.fromOffset(W,H)
            shell.Position = UDim2.new(p.X.Scale, p.X.Offset+(W-w)*s/2, p.Y.Scale, p.Y.Offset+(H-h)*s/2)
        end)
    end)
    table.insert(lib.conns, UIS.InputBegan:Connect(function(i)
        if i.KeyCode == (cfg.ToggleKey or Enum.KeyCode.RightControl) then Window:Toggle() end
    end))

    ------------------------------------------------ STATISTIK
    local statLabels, clockStart, frames, last = {}, os.clock(), 0, os.clock()
    table.insert(lib.conns, RS.RenderStepped:Connect(function()
        frames += 1
        local now = os.clock()
        if now - last < 1 then return end
        local ok, ping = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
        local ok2, mem = pcall(function() return Stats:GetTotalMemoryUsageMb() end)
        local t = math.floor(now - clockStart)
        local values = {string.format("%02d:%02d:%02d", t//3600, t//60%60, t%60),
            tostring(math.floor(frames/(now-last))),
            (ok and math.floor(ping) or "-") .. " ms", (ok2 and math.floor(mem) or "-") .. " MB"}
        for _, set in ipairs(statLabels) do
            for n, l in ipairs(set) do l.Text = values[n] end
        end
        frames, last = 0, now
    end))

    function Window:CreateSeparator() end
    function Window:Notify(c) lib:Notify(c) end
    function Window:SetTheme(n) lib:SetTheme(n) end
    function Window:Destroy() lib:Unload() end

    ------------------------------------------------ TAB
    function Window:CreateTab(c)
        local Tab = {items={}, index=#tabs+1, title=c.Title or "Tab", iconName=c.Icon or "star"}
        local sub = c.Subtitle or "AstaRaids"
        tabs[Tab.index] = Tab

        local item = new("TextButton", {Text="", AnchorPoint=Vector2.new(0,.5), Parent=wheel})
        lib:glass(item, 24, "bg", 0.7)
        local ring = new("Frame", {Position=UDim2.new(0,6,.5,-16), Size=UDim2.fromOffset(32,32), Parent=item}, {round(16)})
        lib:paint(ring, "BackgroundColor3", "sel")
        Tab.wheel = item
        Tab.wIcon = lib:image(ring, Tab.iconName, 17, "accent", {Position=UDim2.fromOffset(8,8)})
        Tab.wTitle = lib:text(item, Tab.title, 12, "text", {Size=UDim2.new(1,-58,0,17)})
        Tab.wSub = lib:text(item, sub, 9, "sub", {Position=UDim2.fromOffset(52,25), Size=UDim2.new(1,-58,0,12)})
        item.InputBegan:Connect(wheelDrag)
        item.Activated:Connect(function()
            if moved > 8 then return end
            if math.abs(pos - Tab.index) < .5 then openPage(Tab) else pos = Tab.index drawWheel() end
        end)

        local root = layer(1, pageRoot)
        root.Visible = false
        Tab.root = root
        local badge = new("Frame", {Position=UDim2.fromOffset(14,48), Size=UDim2.fromOffset(36,36), Parent=root}, {round(18)})
        lib:paint(badge, "BackgroundColor3", "accent")
        lib:image(badge, Tab.iconName, 20, "bg", {Position=UDim2.fromOffset(8,8)})
        lib:text(root, Tab.title, 17, "text", {Position=UDim2.fromOffset(60,48), Size=UDim2.new(1,-160,0,20)})
        lib:text(root, sub, 9, "sub", {Position=UDim2.fromOffset(60,70), Size=UDim2.new(1,-160,0,12)})
        for n, a in ipairs({{"‹",-1},{"›",1}}) do
            local b = new("TextButton", {Text=a[1], TextSize=18, Font=Enum.Font.GothamBold,
                Position=UDim2.new(1,-74+(n-1)*34,0,52), Size=UDim2.fromOffset(28,28), Parent=root})
            lib:glass(b, 14)
            lib:paint(b, "TextColor3", "text")
            b.Activated:Connect(function() openPage(tabs[(Tab.index-1+a[2]) % #tabs + 1]) end)
        end

        local stats = not c.Wide
        local body = new("ScrollingFrame", {BackgroundTransparency=1, Position=UDim2.fromOffset(12,94),
            Size=UDim2.new(1, stats and -176 or -24, 1, stats and -102 or -124), CanvasSize=UDim2.new(),
            AutomaticCanvasSize=Enum.AutomaticSize.Y, ScrollBarThickness=2, Parent=root}, {list(7)})
        if stats then
            local s = new("Frame", {Position=UDim2.new(1,-156,0,94), Size=UDim2.fromOffset(144,180), Parent=root})
            lib:glass(s, 14)
            new("ImageLabel", {Position=UDim2.fromOffset(10,10), Size=UDim2.fromOffset(30,30), Parent=s,
                Image="rbxthumb://type=AvatarHeadShot&id="..LP.UserId.."&w=150&h=150"}, {round(15)})
            lib:text(s, LP.DisplayName, 11, "text", {Position=UDim2.fromOffset(46,11), Size=UDim2.new(1,-52,0,15)})
            lib:text(s, "@"..LP.Name, 9, "sub", {Position=UDim2.fromOffset(46,26), Size=UDim2.new(1,-52,0,12)})
            local set = {}
            for n, name in ipairs({"Waktu","FPS","Ping","RAM"}) do
                local y = 48 + (n-1)*32
                lib:text(s, name, 9, "sub", {Position=UDim2.fromOffset(12,y+8), Size=UDim2.fromOffset(50,14)})
                set[n] = lib:text(s, "-", 10, "text", {Position=UDim2.new(0,56,0,y+8), Size=UDim2.new(1,-68,0,14),
                    TextXAlignment=Enum.TextXAlignment.Right})
            end
            table.insert(statLabels, set)
        else
            local foot = new("Frame", {Position=UDim2.new(0,12,1,-26), Size=UDim2.new(1,-44,0,20), Parent=root})
            lib:glass(foot, 8, "bg", 0.2)
            local set = {}
            for n = 1, 4 do
                set[n] = lib:text(foot, "-", 9, "sub", {Position=UDim2.fromOffset(10+(n-1)*66,0), Size=UDim2.fromOffset(62,20)})
            end
            table.insert(statLabels, set)
        end

        local order = 0
        local function add(o) order += 1 o.LayoutOrder = order table.insert(Tab.items, o) return o end
        local function row(title, desc, class)
            local r = add(new(class or "Frame", {Size=UDim2.new(1,-6,0,46), Parent=body}))
            if class then r.Text = "" end
            lib:glass(r, 12)
            if class then ripple(lib, r) end
            lib:text(r, title, 11, "text", {Position=UDim2.fromOffset(12, desc and 7 or 14), Size=UDim2.new(1,-70,0,17)})
            local d = desc and lib:text(r, desc, 9, "sub", {Position=UDim2.fromOffset(12,26), Size=UDim2.new(1,-70,0,13)})
            return r, d
        end

        -- area kosong untuk komponen luar (misalnya AstaFinder)
        function Tab:CreateFrame(height)
            return add(new("Frame", {BackgroundTransparency=1, Size=UDim2.new(1,-6,0,height or 260), Parent=body}))
        end
        function Tab:CreateFinder(o)
            o = o or {}
            o.Accent = o.Accent or lib.pal.accent
            local f = Finder.new(o)
            table.insert(lib.finders, f)
            f:Dock(Tab:CreateFrame(o.Height or 230))
            return f
        end
        function Tab:CreateSection(s)
            add(lib:text(body, s.Text, 11, "accent", {Size=UDim2.new(1,0,0,18)}))
        end
        function Tab:CreateParagraph(p)
            local _, d = row(p.Title, p.Description or "")
            return {Set=function(_, t) d.Text = t end}
        end
        function Tab:CreateButton(b)
            local r = row(b.Title or b.Description, nil, "TextButton")
            lib:text(r, "›", 18, "accent", {Position=UDim2.new(1,-24,0,11), Size=UDim2.fromOffset(16,22)})
            r.Activated:Connect(function() run(b.Callback) end)
        end
        function Tab:CreateToggle(t)
            local r = row(t.Title, t.Description, "TextButton")
            local sw = new("Frame", {Position=UDim2.new(1,-48,.5,-9), Size=UDim2.fromOffset(36,18), Parent=r}, {round(9)})
            local knob = new("Frame", {BackgroundColor3=WHITE, Size=UDim2.fromOffset(14,14), Parent=sw}, {round(7)})
            local mark = lib:image(knob, "check", 10, "bg", {Position=UDim2.fromOffset(2,2)})
            local v = t.Default and true or false
            local function draw()
                mark.ImageTransparency = v and 0 or 1
                lib:paint(sw, "BackgroundColor3", v and "accent" or "sel")
                lib:tween(knob, {Position=UDim2.fromOffset(v and 20 or 2, 2)}, 0.3, Enum.EasingStyle.Back)
            end
            draw()
            local api = {Set=function(_, n) v = n and true or false draw() run(t.Callback, v)
                    lib:Notify({Title=t.Title, Description=v and "Aktif" or "Nonaktif", Duration=2.5}) end,
                Get=function() return v end}
            r.Activated:Connect(function() api:Set(not v) end)
            return api
        end
        function Tab:CreateSlider(s)
            local min, max = s.Min or 0, s.Max or 100
            local r = row(s.Title, nil)
            r.Size = UDim2.new(1,-6,0,52)
            r:FindFirstChildOfClass("TextLabel").Position = UDim2.fromOffset(12,7)
            local val = lib:text(r, "", 10, "accent", {Position=UDim2.new(1,-62,0,8), Size=UDim2.fromOffset(50,15),
                TextXAlignment=Enum.TextXAlignment.Right})
            local hit = new("TextButton", {Text="", BackgroundTransparency=1, Position=UDim2.fromOffset(12,28),
                Size=UDim2.new(1,-24,0,20), Parent=r})
            local track = new("Frame", {Position=UDim2.new(0,0,.5,-3), Size=UDim2.new(1,0,0,6), Parent=hit}, {round(3)})
            lib:paint(track, "BackgroundColor3", "sel")
            local fill = new("Frame", {Size=UDim2.new(), Parent=track}, {round(3)})
            lib:paint(fill, "BackgroundColor3", "accent")
            local value
            local function set(n, fire)
                n = math.clamp(math.floor(n+.5), min, max)
                if n == value then return end
                value, val.Text = n, tostring(n)
                lib:tween(fill, {Size=UDim2.fromScale((n-min)/math.max(max-min,1),1)}, 0.15)
                if fire then run(s.Callback, n) end
            end
            hit.InputBegan:Connect(function(i)
                if not press(i) then return end
                local function at(p)
                    set(min + (max-min)*math.clamp((p.X-track.AbsolutePosition.X)/track.AbsoluteSize.X,0,1), true)
                end
                body.ScrollingEnabled = false
                at(i.Position)
                lib:startDrag(i, function(_, p) at(p) end, function() body.ScrollingEnabled = true end)
            end)
            set(s.Default or min)
            return {Set=function(_, n) set(n, true) end}
        end
        function Tab:CreateDropdown(d)
            local picked = {}
            if d.Default then picked[d.Default] = true end
            local r, label = row(d.Title, tostring(d.Default or "Pilih..."), "TextButton")
            lib:paint(label, "TextColor3", "accent")
            lib:text(r, "›", 18, "text", {Position=UDim2.new(1,-24,0,11), Size=UDim2.fromOffset(16,22)})
            r.Activated:Connect(function()
                drawer(d.Title, d.Options, function(o) return picked[o] == true end, function(o)
                    if d.Multi then picked[o] = not picked[o] or nil else picked = {[o]=true} end
                    local out = {}
                    for _, v in ipairs(d.Options) do if picked[v] then table.insert(out, v) end end
                    label.Text = #out > 0 and table.concat(out, ", ") or "Pilih..."
                    run(d.Callback, d.Multi and out or o)
                    return d.Multi
                end)
            end)
        end
        -- kartu event, 2 kolom
        local grid
        function Tab:CreateCard(k)
            if not grid then
                grid = add(new("Frame", {BackgroundTransparency=1, Size=UDim2.new(1,-6,0,0),
                    AutomaticSize=Enum.AutomaticSize.Y, Parent=body},
                    {new("UIGridLayout", {CellSize=UDim2.new(.5,-4,0,78), CellPadding=UDim2.fromOffset(8,8)})}))
            end
            local color = k.Color or lib.pal.accent
            local b = new("TextButton", {Text="", Parent=grid})
            lib:glass(b, 12)
            b.UIStroke.Color, b.UIStroke.Transparency = color, 0.55
            lib:text(b, "☆ "..(k.Tag or "EVENT"), 8, "text", {Position=UDim2.fromOffset(10,8), Size=UDim2.new(1,-80,0,12)}).TextColor3 = color
            lib:text(b, k.Title, 11, "text", {Position=UDim2.fromOffset(10,27), Size=UDim2.new(1,-80,0,16)})
            lib:text(b, k.Description or "", 9, "sub", {Position=UDim2.fromOffset(10,50), Size=UDim2.new(1,-80,0,14)})
            local tile = new("Frame", {BackgroundColor3=color, Position=UDim2.new(1,-66,.5,-29),
                Size=UDim2.fromOffset(58,58), Parent=b}, {round(12),
                new("UIGradient", {Rotation=60, Color=ColorSequence.new(WHITE, hex("#8A8A9A"))})})
            lib:image(tile, k.Icon or "star", 32, nil, {Position=UDim2.fromOffset(13,13)})
            b.Activated:Connect(function() run(k.Callback) end)
        end
        function Tab:CreateItemGrid(g)
            for _, it in ipairs(g.Items) do
                Tab:CreateCard({Tag="ITEM", Title=it.Name, Icon=it.Icon,
                    Callback=function() run(g.Callback, it.Name) end})
            end
        end
        function Tab:CreateBanner(b)
            b = b or {}
            local img = add(new("ImageButton", {Size=UDim2.new(1,-6,0,b.Height or 100), ScaleType=Enum.ScaleType.Crop,
                Image=b.Image and icon(b.Image) or AD, Parent=body}, {round(12)}))
            img.Activated:Connect(function() run(b.Callback) end)
        end
        function Tab:CreateConsole()
            local f = add(new("ScrollingFrame", {BackgroundColor3=hex("#08080E"), BackgroundTransparency=0.15,
                Size=UDim2.new(1,-6,0,150), CanvasSize=UDim2.new(), AutomaticCanvasSize=Enum.AutomaticSize.Y,
                ScrollBarThickness=2, Parent=body}, {round(12), list(2)}))
            local n = 0
            return {Log=function(_, m)
                n += 1
                lib:text(f, "  "..os.date("%H:%M:%S").."  "..tostring(m), 11, "text", {LayoutOrder=n, Font=Enum.Font.Code})
            end}
        end
        drawWheel(0)
        return Tab
    end

    ------------------------------------------------ SETTINGS OTOMATIS
    if cfg.ConfigPanel == nil or cfg.ConfigPanel.Enabled then
        task.defer(function()
            local T = Window:CreateTab({Title="Settings", Subtitle="Tampilan & gerakan", Icon="sliders-horizontal", Wide=true})
            T:CreateDropdown({Title="Warna tema", Options=ORDER, Default=lib.theme, Callback=function(n) lib:SetTheme(n) end})
            T:CreateDropdown({Title="Warna aksen", Options={"#A8D8FF","#FF92B8","#BF97FF","#77BEFF","#5FE3C0","#FFAF7D"},
                Callback=function(v) lib:SetColors(lib.pal.bg, hex(v)) end})
            T:CreateToggle({Title="Efek transisi", Description="Bidang warna menyapu layar", Default=true,
                Callback=function(v) lib.wipeOn = v end})
            T:CreateToggle({Title="Notifikasi", Default=true, Callback=function(v) lib.notifs = v end})
            T:CreateDropdown({Title="Posisi notifikasi", Default=lib.corner,
                Options={"Kanan atas","Kanan bawah","Kiri atas","Kiri bawah"},
                Callback=function(v) lib:SetNotifyPosition(v) lib:Notify({Title="Posisi diubah"}) end})
            T:CreateToggle({Title="Gambar latar", Default=true, Callback=function(v) art.Visible = v end})
            T:CreateToggle({Title="Tekstur stud", Default=true, Callback=function(v) tex.Visible = v end})
            T:CreateToggle({Title="Bar zoom", Default=true, Callback=function(v) showBar = v bottom.Visible = v end})
            T:CreateButton({Title="Reset posisi tombol OPEN", Callback=function() float.Position = UDim2.new(0,110,0,90) end})
        end)
    end

    lib:tween(scale, {Scale=S()}, 0.55, Enum.EasingStyle.Back)
    return Window
end

---------------------------------------------------------------- JELLY (pegas saat digeser)
function Library:jelly(frame)
    self.jellies = self.jellies or {}
    if self.jellies[frame] then return self.jellies[frame] end
    local x, y, vx, vy, lx, ly, expect = 0, 0, 0, 0, 0, 0, nil
    local j = {}
    function j.kick(dx, dy)
        vx += (math.abs(dx) - math.abs(dy)*0.7) * 11
        vy += (math.abs(dy) - math.abs(dx)*0.7) * 11
    end
    local conn = game:GetService("RunService").RenderStepped:Connect(function(dt)
        if math.abs(x)+math.abs(y)+math.abs(vx)+math.abs(vy) < 0.4 and lx == 0 and ly == 0 then return end
        dt = math.min(dt or 0.016, 1/30)
        vx += (-230*x - 11*vx)*dt
        vy += (-230*y - 11*vy)*dt
        x, y = math.clamp(x + vx*dt, -30, 30), math.clamp(y + vy*dt, -30, 30)
        if math.abs(x)+math.abs(y)+math.abs(vx)+math.abs(vy) < 0.4 then x, y, vx, vy = 0, 0, 0, 0 end
        local s = frame.Size
        if s ~= expect then lx, ly = 0, 0 end -- ukuran diubah kode lain
        local nx, ny = math.floor(x+0.5), math.floor(y+0.5)
        expect = UDim2.new(s.X.Scale, s.X.Offset-lx+nx, s.Y.Scale, s.Y.Offset-ly+ny)
        frame.Size, lx, ly = expect, nx, ny
    end)
    table.insert(self.conns, conn)
    self.jellies[frame] = j
    return j
end
function Library:jellyDrag(input, frame, move, stop)
    local j, px, py = self:jelly(frame), 0, 0
    self:startDrag(input, function(d, p)
        j.kick(d.X-px, d.Y-py)
        px, py = d.X, d.Y
        move(d, p)
    end, stop)
end

---------------------------------------------------------------- PANEL STEAL (liquid glass)
function Library:CreateSidePanel(cfg)
    cfg = cfg or {}
    local lib = self
    local hex, WHITE = Color3.fromHex, Color3.new(1,1,1)
    local c1 = cfg.Colors and cfg.Colors[1] or hex("#A8D8FF")
    local c2 = cfg.Colors and cfg.Colors[2] or hex("#B995FF")
    local INK, GREEN, GRAY, RED = hex("#10132A"), hex("#4BE38F"), hex("#697089"), hex("#FF5C7A")
    local W, H = 376, 452
    local Elastic, Back = Enum.EasingStyle.Elastic, Enum.EasingStyle.Back

    local function make(class, parent, props)
        local o = Instance.new(class)
        if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
        if o:IsA("GuiButton") then o.AutoButtonColor = false end
        for k, v in pairs(props or {}) do o[k] = v end
        o.Parent = parent
        return o
    end
    local function round(o, r) make("UICorner", o, {CornerRadius=UDim.new(0,r)}) return o end
    local function seq(a, b, c)
        return NumberSequence.new({NumberSequenceKeypoint.new(0,a), NumberSequenceKeypoint.new(0.5,b),
            NumberSequenceKeypoint.new(1,c)})
    end
    -- lapisan kaca: tint, garis tepi berkilau, kilap atas
    local function glass(class, parent, tint, x, y, w, h, r, alpha)
        local o = make(class, parent, {BackgroundColor3=tint, BackgroundTransparency=alpha or 0.3,
            Position=UDim2.fromOffset(x,y), Size=UDim2.fromOffset(w,h)})
        if class == "TextButton" then o.Text = "" end
        round(o, r)
        make("UIGradient", o, {Rotation=105, Color=ColorSequence.new(WHITE, hex("#9CA3C4"))})
        local s = make("UIStroke", o, {Color=WHITE, Thickness=1.4, ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
        make("UIGradient", s, {Rotation=60, Transparency=seq(0.05, 0.85, 0.35)})
        local shine = round(make("Frame", o, {BackgroundColor3=WHITE, Position=UDim2.new(0,6,0,2),
            Size=UDim2.new(1,-12,0.42,0)}), math.max(r-3, 3))
        make("UIGradient", shine, {Rotation=90, Transparency=seq(0.7, 0.9, 1)})
        return o
    end
    local function txt(parent, str, size, color, x, y, w, h, align)
        local l = make("TextLabel", parent, {BackgroundTransparency=1, Text=str, TextSize=size,
            TextColor3=color or WHITE, Font=Enum.Font.GothamBlack, ZIndex=3, TextTruncate=Enum.TextTruncate.AtEnd,
            Position=UDim2.fromOffset(x,y), Size=UDim2.fromOffset(w,h),
            TextXAlignment=align or Enum.TextXAlignment.Center})
        make("UIStroke", l, {Color=INK, Thickness=1.2, Transparency=0.35})
        return l
    end
    local function img(parent, what, x, y, s, tint)
        return make("ImageLabel", parent, {BackgroundTransparency=1, ZIndex=3, Image=Library.icon(what or cfg.Icon),
            ImageColor3=tint or WHITE, Position=UDim2.fromOffset(x,y), Size=UDim2.fromOffset(s,s),
            ScaleType=Enum.ScaleType.Fit})
    end
    local function click(b, fn) -- tekan kenyal
        local sc = make("UIScale", b)
        b.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
                lib:tween(sc, {Scale=0.88}, 0.1)
            end
        end)
        b.InputEnded:Connect(function() lib:tween(sc, {Scale=1}, 0.7, Elastic) end)
        b.Activated:Connect(function() if fn then task.spawn(fn) end end)
    end

    local cam = workspace.CurrentCamera
    local view = cam and cam.ViewportSize or Vector2.new(1280,720)
    local fitted = math.min(1, (view.Y-50)/H, (view.X-70)/W)

    local root = glass("Frame", lib.gui, hex("#2A3161"), 0, 0, W, H, 28, 0.16)
    root.AnchorPoint, root.Position = Vector2.new(1,.5), UDim2.new(1, W+40, .5, 0)
    root.Active, root.Visible = true, false
    make("UIScale", root, {Scale=fitted})

    -- gelembung cahaya di dalam kaca
    local bubbles = {}
    for n = 1, 7 do
        local s = 40 + (n*37) % 70
        bubbles[n] = round(make("Frame", root, {BackgroundColor3 = n % 2 == 0 and c1 or c2,
            BackgroundTransparency=0.86, Size=UDim2.fromOffset(s,s)}), s)
    end

    local head = glass("Frame", root, WHITE, 0, 0, W, 60, 26, 0.12)
    head.Size, head.Active = UDim2.new(1,0,0,60), true
    head:FindFirstChildOfClass("UIGradient").Color = ColorSequence.new(c1, c2)
    img(head, cfg.Icon, 14, 12, 36)
    txt(head, cfg.Title or "Steal Panel", 19, WHITE, 56, 0, 160, 60, Enum.TextXAlignment.Left)
    local beam = make("Frame", head, {BackgroundColor3=WHITE, Size=UDim2.fromScale(1,1), ZIndex=2})
    round(beam, 26)
    local beamG = make("UIGradient", beam, {Rotation=18, Transparency=NumberSequence.new({
        NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(0.42,1), NumberSequenceKeypoint.new(0.5,0.6),
        NumberSequenceKeypoint.new(0.58,1), NumberSequenceKeypoint.new(1,1)})})

    local function toggle(parent, x, y, w, h, default, onText, offText, fn)
        local state = default and true or false
        local b = glass("TextButton", parent, state and GREEN or GRAY, x, y, w, h, h//2, 0.12)
        local l = txt(b, state and onText or offText, 12, WHITE, 0, 0, w, h)
        click(b, function()
            state = not state
            l.Text = state and onText or offText
            lib:tween(b, {BackgroundColor3 = state and GREEN or GRAY}, 0.25)
            if fn then fn(state) end
        end)
    end

    local listView, setView
    local function show(settings)
        listView.Visible, setView.Visible = not settings, settings
        local v = settings and setView or listView
        local y = settings and 0 or 140
        local x = settings and 0 or 12
        v.Position = UDim2.fromOffset(x+60, y)
        lib:tween(v, {Position=UDim2.fromOffset(x, y)}, 0.8, Elastic)
    end
    local gear = glass("TextButton", head, WHITE, 232, 14, 32, 32, 16, 0.55)
    img(gear, "settings", 7, 7, 18, INK)
    click(gear, function()
        show(not setView.Visible)
        if cfg.OnSettings then cfg.OnSettings() end
    end)
    toggle(head, 271, 14, 92, 32, cfg.Auto, "AUTO ON", "AUTO OFF", cfg.OnAuto)

    local tileColors = {green=GREEN, blue=hex("#55B6FF"), gray=GRAY, orange=hex("#FFB14A"), purple=c2, red=RED}
    for n, t in ipairs(cfg.Tiles or {}) do
        if n > 4 then break end
        local index = 1
        local b = glass("TextButton", root, tileColors[t.Color or "blue"] or c1, 16+(n-1)*87, 68, 83, 42, 14, 0.25)
        txt(b, string.upper(t.Name), 9, WHITE, 0, 5, 83, 11)
        local value = txt(b, t.Options[1], 14, WHITE, 2, 18, 79, 19)
        click(b, function()
            index = index % #t.Options + 1
            value.Text = t.Options[index]
            if t.Callback then t.Callback(t.Options[index]) end
        end)
    end
    local status = txt(root, cfg.Status or "Live", 13, WHITE, 0, 115, W, 20)

    setView = make("Frame", root, {BackgroundTransparency=1, Size=UDim2.fromScale(1,1), Visible=false})
    listView = make("ScrollingFrame", root, {BackgroundTransparency=1, ScrollBarThickness=3,
        ScrollBarImageColor3=c1, Position=UDim2.fromOffset(12,140), Size=UDim2.fromOffset(W-20, H-150),
        CanvasSize=UDim2.new(), ElasticBehavior=Enum.ElasticBehavior.Always})

    txt(setView, "Masuk sebagai " .. game:GetService("Players").LocalPlayer.DisplayName, 15, WHITE, 0, 138, W, 22)
    local info = glass("Frame", setView, hex("#161A36"), 20, 166, W-40, 76, 18, 0.35)
    local values = {}
    for n, item in ipairs(cfg.Info or {}) do
        if n > 6 then break end
        local x, y = ((n-1)%3)*112, math.floor((n-1)/3)*36
        txt(info, item[1], 9, c1, x, y+5, 112, 11)
        values[item[1]] = txt(info, item[2], 13, item[3] or WHITE, x, y+18, 112, 17)
    end
    for n, row in ipairs(cfg.Rows or {}) do
        if n > 3 then break end
        local y = 252 + (n-1)*42
        txt(setView, row.Name, 12, WHITE, 24, y, 210, 34, Enum.TextXAlignment.Left)
        if row.Options then
            local index = 1
            local b = glass("TextButton", setView, hex("#55B6FF"), 250, y, 106, 34, 17, 0.2)
            local l = txt(b, row.Options[1], 12, WHITE, 0, 0, 106, 34)
            click(b, function()
                index = index % #row.Options + 1
                l.Text = row.Options[index]
                if row.Callback then row.Callback(row.Options[index]) end
            end)
        else
            toggle(setView, 250, y, 106, 34, row.Default, "ON", "OFF", row.Callback)
        end
    end
    local action = glass("TextButton", setView, RED, 80, 392, 106, 36, 18, 0.15)
    txt(action, cfg.ActionText or "Refresh", 13, WHITE, 0, 0, 106, 36)
    click(action, cfg.OnAction)
    local back = glass("TextButton", setView, GRAY, 192, 392, 106, 36, 18, 0.2)
    txt(back, "Kembali", 13, WHITE, 0, 0, 106, 36)
    click(back, function() show(false) end)

    -- popup info item
    local popup
    local function closeInfo()
        if popup then popup:Destroy() popup = nil end
    end
    local function openInfo(it)
        closeInfo()
        popup = make("TextButton", root, {Text="", BackgroundColor3=INK, BackgroundTransparency=0.45,
            Size=UDim2.fromScale(1,1), ZIndex=10})
        round(popup, 28)
        popup.Activated:Connect(closeInfo)
        local card = glass("TextButton", popup, hex("#2E356B"), W/2, H/2, 280, 310, 26, 0.04)
        card.AnchorPoint = Vector2.new(.5,.5)
        local sc = make("UIScale", card, {Scale=0.4})
        lib:tween(sc, {Scale=1}, 0.8, Elastic)
        img(card, it.Icon, 100, 14, 80)
        txt(card, it.Name or "?", 18, hex("#FFDD55"), 10, 100, 260, 22)
        local data = {{"Nilai", it.Value}, {"Pengali", it.Mult}, {"Rarity", it.Rarity}, {"Varian", it.Variant}}
        for _, extra in ipairs(it.Info or {}) do table.insert(data, extra) end
        local n = 0
        for _, d in ipairs(data) do
            if d[2] and n < 5 then
                local y = 130 + n*23
                txt(card, d[1], 11, c1, 24, y, 100, 20, Enum.TextXAlignment.Left)
                txt(card, tostring(d[2]), 12, WHITE, 120, y, 136, 20, Enum.TextXAlignment.Right)
                n += 1
            end
        end
        local go = glass("TextButton", card, GREEN, 30, 254, 220, 42, 21, 0.08)
        txt(go, cfg.ButtonText or "Steal", 17, WHITE, 0, 0, 220, 42)
        click(go, function() closeInfo() if cfg.OnSelect then cfg.OnSelect(it) end end)
    end

    local Panel, opened = {}, false
    local openPos = UDim2.new(1,-52,.5,0)
    local ages, items, rows = {}, {}, {}
    local VARIANT = {Golden=hex("#FFD84A"), Silver=hex("#DCE6F2"), Rainbow=hex("#FF8AD8")}
    function Panel:SetList(list)
        for _, o in ipairs(rows) do o:Destroy() end
        ages, rows, items = {}, {}, list
        for n, it in ipairs(list) do
            local tint = VARIANT[it.Variant] or c1
            local row = glass("Frame", listView, hex("#3A427A"):Lerp(tint, 0.18), 4, 4+(n-1)*70, 344, 62, 20, 0.28)
            rows[n] = row
            local sc = make("UIScale", row, {Scale=0.5})
            task.delay(math.min(n,7)*0.06, function() lib:tween(sc, {Scale=1}, 0.9, Elastic) end)
            local halo = round(make("Frame", row, {BackgroundColor3=tint, BackgroundTransparency=0.7,
                Position=UDim2.fromOffset(8,6), Size=UDim2.fromOffset(48,48)}), 24)
            img(halo, it.Icon, 4, 4, 40)
            if it.Variant then txt(row, it.Variant, 9, tint, 2, 46, 60, 12) end
            local L = Enum.TextXAlignment.Left
            txt(row, it.Name or "?", 13, hex("#FFDD55"), 64, 9, 150, 19, L)
            txt(row, it.Value or "", 11, hex("#8BFF9D"), 64, 34, 76, 16, L)
            txt(row, it.Mult or "", 11, hex("#FFD86B"), 142, 34, 40, 16, L)
            local ago = txt(row, "", 10, hex("#D0D4F5"), 182, 34, 40, 16, L)
            ago.Text = (os.time() - (it.Time or os.time())) .. "s"
            table.insert(ages, {ago, it.Time or os.time()})
            local i = glass("TextButton", row, hex("#55B6FF"), 222, 17, 28, 28, 14, 0.2)
            img(i, "info", 6, 6, 16)
            click(i, function() openInfo(it) end)
            local b = glass("TextButton", row, GREEN, 256, 11, 78, 40, 20, 0.08)
            txt(b, cfg.ButtonText or "Steal", 14, WHITE, 0, 0, 78, 40)
            click(b, function() if cfg.OnSelect then cfg.OnSelect(it) end end)
        end
        listView.CanvasSize = UDim2.fromOffset(0, #list*70+8)
    end
    function Panel:AddItem(it)
        local copy = {it}
        for _, v in ipairs(items) do table.insert(copy, v) end
        Panel:SetList(copy)
    end

    -- pegangan kanan: bisa ditarik seperti karet
    local handle = glass("TextButton", lib.gui, WHITE, 0, 0, 40, 100, 20, 0.1)
    handle.AnchorPoint, handle.Position = Vector2.new(1,.5), UDim2.new(1,-3,.5,0)
    handle:FindFirstChildOfClass("UIGradient").Color = ColorSequence.new(c1, c2)
    img(handle, cfg.Icon, 7, 12, 26)
    local mark = txt(handle, "‹", 24, WHITE, 0, 40, 40, 24)
    txt(handle, cfg.HandleText or "STEAL", 8, WHITE, 0, 74, 40, 16)

    function Panel:SetOpen(v)
        opened = v
        if v then root.Visible = true end
        lib:tween(root, {Position = v and openPos or UDim2.new(1,W+40,.5,0)}, v and 1 or 0.45,
            v and Elastic or Back, v and Enum.EasingDirection.Out or Enum.EasingDirection.In)
        mark.Text = v and "›" or "‹"
        local j = lib:jelly(root)
        j.kick(28, 0)
        if not v then
            closeInfo()
            task.delay(0.46, function() if not opened then root.Visible = false end end)
        end
    end
    function Panel:Toggle() Panel:SetOpen(not opened) end
    function Panel:SetStatus(t) status.Text = t end
    function Panel:SetInfo(name, t) if values[name] then values[name].Text = t end end

    handle.InputBegan:Connect(function(i)
        if i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        lib:startDrag(i, function(d)
            local pull = math.clamp(opened and d.X or -d.X, 0, 140)
            handle.Size = UDim2.fromOffset(40 + pull^0.8, 100 - pull*0.18)
        end, function(d)
            lib:tween(handle, {Size=UDim2.fromOffset(40,100)}, 0.9, Elastic)
            if math.abs(d.X) < 8 then Panel:Toggle()
            elseif not opened and d.X < -30 then Panel:SetOpen(true)
            elseif opened and d.X > 30 then Panel:SetOpen(false) end
        end)
    end)
    head.InputBegan:Connect(function(i)
        if i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        local p = root.Position
        lib:jellyDrag(i, root, function(d)
            openPos = UDim2.new(p.X.Scale, p.X.Offset+d.X, p.Y.Scale, p.Y.Offset+d.Y)
            lib:tween(root, {Position=openPos}, 0.12)
        end)
    end)

    local lastSecond = 0
    table.insert(lib.conns, game:GetService("RunService").RenderStepped:Connect(function()
        if not root.Visible then return end
        local t = os.clock()
        beamG.Offset = Vector2.new((t*0.45 % 3) - 1.5, 0)
        for n, b in ipairs(bubbles) do
            b.Position = UDim2.fromOffset((n*61) % (W-90) + math.sin(t*0.6+n)*18,
                60 + (n*97) % (H-170) + math.cos(t*0.5+n*2)*22)
        end
        if os.time() ~= lastSecond then
            lastSecond = os.time()
            for _, a in ipairs(ages) do a[1].Text = (lastSecond-a[2]) .. "s" end
        end
    end))
    Panel:SetList(cfg.Items or {})
    return Panel
end

return Library
