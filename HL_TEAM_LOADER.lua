--[[
===============================================================================
  HL TEAM LOADER — Game Picker v1.2.0
  Mỗi game nạp menu riêng của game đó (tự nhận diện PlaceId khi vào game):
    Blox Fruits    -> HL_TEAM_BLOX_FRUITS_ULTIMATE.lua (49 tab)
    Grow a Garden  -> HL_TEAM_GROW_A_GARDEN_HUB.lua    (14 tab)
    Game khác      -> lộ trình ghi trong từng mục (chưa có bản chạy, không nút giả)
  Đặt 2 file hub cùng thư mục workspace của executor rồi chạy file này.
===============================================================================
]]

local HL = {
    Modules = {},
    Order = {},
    Tabs = {},
    Data = {},
    Runtime = { BootTime = os.clock(), SafeState = false, Initialized = false, Destroyed = false },
}

local function registerModule(name, mod)
    HL.Modules[name] = mod
    HL[name] = mod
    HL.Order[#HL.Order + 1] = name
    return mod
end

local unpackFn = rawget(table, "unpack") or unpack

-- ============================================================================
-- 02. ENVIRONMENT (giống chuẩn HL TEAM: probe an toàn + virtual fallback)
-- ============================================================================
do
    local Environment = {
        Name = "Environment",
        Mode = "UNKNOWN",
        ExecutorName = "Not Tested",
        Capabilities = {},
        Services = {},
        _status = "NOT_STARTED",
    }

    local function getGlobal(name)
        if type(name) ~= "string" then
            return nil
        end
        local ok, val = pcall(function()
            if _G and _G[name] ~= nil then
                return _G[name]
            end
            return nil
        end)
        if ok then
            return val
        end
        return nil
    end
    Environment.getGlobal = getGlobal

    function Environment.taskWait(sec)
        local t = getGlobal("task")
        if type(t) == "table" and type(t.wait) == "function" then
            return t.wait(sec)
        end
        local w = getGlobal("wait")
        if type(w) == "function" then
            return w(sec)
        end
        return sec or 0
    end

    function Environment.taskSpawn(fn, ...)
        local args = { ... }
        local t = getGlobal("task")
        if type(t) == "table" and type(t.spawn) == "function" then
            return t.spawn(fn, unpackFn(args))
        end
        local co = coroutine.create(function()
            return fn(unpackFn(args))
        end)
        local ok, err = coroutine.resume(co)
        if not ok and HL.ErrorHandler then
            HL.ErrorHandler.capture("Environment", "taskSpawn", tostring(err), "Coroutine fallback")
        end
        return co
    end

    function Environment.Color3FromRGB(r, g, b)
        local c3 = getGlobal("Color3")
        if (type(c3) == "table" or type(c3) == "userdata") and c3.fromRGB then
            return c3.fromRGB(r, g, b)
        end
        return { __type = "Color3", R = (r or 0) / 255, G = (g or 0) / 255, B = (b or 0) / 255, r = r or 0, g = g or 0, b = b or 0 }
    end

    function Environment.Color3FromHex(hex)
        if type(hex) ~= "string" then
            return Environment.Color3FromRGB(255, 255, 255)
        end
        local clean = string.gsub(hex, "#", "")
        if #clean == 3 then
            local r1, g1, b1 = string.sub(clean, 1, 1), string.sub(clean, 2, 2), string.sub(clean, 3, 3)
            clean = r1 .. r1 .. g1 .. g1 .. b1 .. b1
        end
        local r = tonumber(string.sub(clean, 1, 2), 16) or 255
        local g = tonumber(string.sub(clean, 3, 4), 16) or 255
        local b = tonumber(string.sub(clean, 5, 6), 16) or 255
        return Environment.Color3FromRGB(r, g, b)
    end

    function Environment.UDim2New(xs, xo, ys, yo)
        local u2 = getGlobal("UDim2")
        if u2 ~= nil and u2.new then
            return u2.new(xs or 0, xo or 0, ys or 0, yo or 0)
        end
        return { __type = "UDim2", X = { Scale = xs or 0, Offset = xo or 0 }, Y = { Scale = ys or 0, Offset = yo or 0 } }
    end

    function Environment.UDimNew(s, o)
        local u1 = getGlobal("UDim")
        if u1 ~= nil and u1.new then
            return u1.new(s or 0, o or 0)
        end
        return { __type = "UDim", Scale = s or 0, Offset = o or 0 }
    end

    function Environment.Vector2New(x, y)
        local v2 = getGlobal("Vector2")
        if v2 ~= nil and v2.new then
            return v2.new(x or 0, y or 0)
        end
        return { __type = "Vector2", X = x or 0, Y = y or 0 }
    end

    function Environment.EnumItem(enumName, itemName, fallbackVal)
        local enumRoot = getGlobal("Enum")
        if enumRoot ~= nil then
            local ok, val = pcall(function()
                return enumRoot[enumName][itemName]
            end)
            if ok and val ~= nil then
                return val
            end
        end
        return fallbackVal or (tostring(enumName) .. "." .. tostring(itemName))
    end

    function Environment.InstanceNew(className, parent)
        local instCtor = getGlobal("Instance")
        if instCtor ~= nil and instCtor.new then
            local ok, obj = pcall(function()
                local created = instCtor.new(className)
                if parent ~= nil then
                    created.Parent = parent
                end
                return created
            end)
            if ok and obj ~= nil then
                return obj
            end
        end
        local children, events = {}, {}
        local props = {
            ClassName = className,
            Name = className,
            Parent = nil,
            Visible = true,
            Text = "",
            Value = nil,
            Size = Environment.UDim2New(0, 0, 0, 0),
            Position = Environment.UDim2New(0, 0, 0, 0),
            AbsoluteSize = { X = 0, Y = 0 },
            AbsolutePosition = { X = 0, Y = 0 },
            CanvasSize = Environment.UDim2New(0, 0, 0, 0),
            AbsoluteContentSize = { X = 0, Y = 0 },
        }
        local function makeSignal(evName)
            if not events[evName] then
                local listeners = {}
                events[evName] = {
                    Connect = function(_, fn)
                        local entry = { fn = fn, Connected = true }
                        listeners[#listeners + 1] = entry
                        return {
                            Connected = true,
                            Disconnect = function(self)
                                entry.Connected = false
                                self.Connected = false
                            end,
                        }
                    end,
                    Fire = function(_, ...)
                        for i = 1, #listeners do
                            if listeners[i].Connected then
                                pcall(listeners[i].fn, ...)
                            end
                        end
                    end,
                }
            end
            return events[evName]
        end
        local vobj
        vobj = setmetatable({}, {
            __index = function(self, key)
                if key == "Destroy" then
                    return function()
                        props.Parent = nil
                        for i = #children, 1, -1 do
                            if children[i] and children[i].Destroy then
                                children[i]:Destroy()
                            end
                        end
                        children = {}
                    end
                elseif key == "GetChildren" then
                    return function()
                        local copy = {}
                        for i = 1, #children do
                            copy[i] = children[i]
                        end
                        return copy
                    end
                elseif key == "GetDescendants" then
                    return function()
                        local res = {}
                        local function walk(node)
                            local list = node:GetChildren()
                            for i = 1, #list do
                                res[#res + 1] = list[i]
                                walk(list[i])
                            end
                        end
                        walk(self)
                        return res
                    end
                elseif key == "FindFirstChild" then
                    return function(_, name)
                        for i = 1, #children do
                            if children[i].Name == name then
                                return children[i]
                            end
                        end
                        return nil
                    end
                elseif key == "FindFirstChildOfClass" then
                    return function(_, cname)
                        for i = 1, #children do
                            if children[i].ClassName == cname then
                                return children[i]
                            end
                        end
                        return nil
                    end
                elseif key == "IsA" then
                    return function(_, cname)
                        return props.ClassName == cname or cname == "Instance"
                    end
                elseif
                    key == "MouseButton1Click"
                    or key == "Activated"
                    or key == "InputBegan"
                    or key == "InputChanged"
                    or key == "InputEnded"
                    or key == "FocusLost"
                    or key == "Changed"
                    or key == "MouseEnter"
                    or key == "MouseLeave"
                then
                    return makeSignal(key)
                elseif key == "GetPropertyChangedSignal" then
                    return function(_, propName)
                        return makeSignal("Changed_" .. tostring(propName))
                    end
                elseif key == "__attachChild" then
                    return function(_, child)
                        children[#children + 1] = child
                    end
                elseif key == "__detachChild" then
                    return function(_, child)
                        for i = #children, 1, -1 do
                            if children[i] == child then
                                table.remove(children, i)
                            end
                        end
                    end
                end
                return props[key]
            end,
            __newindex = function(self, key, val)
                if key == "Parent" then
                    local oldParent = props.Parent
                    if oldParent ~= nil and type(oldParent.__detachChild) == "function" then
                        oldParent:__detachChild(self)
                    end
                    props.Parent = val
                    if val ~= nil and type(val.__attachChild) == "function" then
                        val:__attachChild(self)
                    end
                    return
                end
                props[key] = val
                if events["Changed_" .. tostring(key)] then
                    events["Changed_" .. tostring(key)]:Fire(val)
                end
                if events["Changed"] then
                    events["Changed"]:Fire(key)
                end
            end,
        })
        if parent ~= nil then
            vobj.Parent = parent
        end
        return vobj
    end

    function Environment.getGame()
        return getGlobal("game")
    end

    function Environment.getWorkspace()
        local ws = getGlobal("workspace")
        if ws ~= nil then
            return ws
        end
        return Environment.getService("Workspace")
    end

    function Environment.getService(serviceName)
        if Environment.Services[serviceName] ~= nil then
            return Environment.Services[serviceName]
        end
        local g = Environment.getGame()
        if g == nil then
            return nil
        end
        local ok, svc = pcall(function()
            return g:GetService(serviceName)
        end)
        if ok and svc ~= nil then
            Environment.Services[serviceName] = svc
            return svc
        end
        return nil
    end

    function Environment.probeCapabilities()
        local g = Environment.getGame()
        if g ~= nil then
            Environment.Mode = getGlobal("__HL_MOCK_ENGINE") and "MOCK_ENGINE" or "ROBLOX_CLIENT"
        else
            Environment.Mode = "HEADLESS_STANDALONE"
        end
        local caps = {}
        local function checkFn(capName, fnName)
            local fn = getGlobal(fnName)
            if type(fn) == "function" then
                caps[capName] = "Supported"
            elseif Environment.Mode == "HEADLESS_STANDALONE" then
                caps[capName] = "Not Tested"
            else
                caps[capName] = "Unsupported"
            end
        end
        local function checkService(capName, svcName)
            if g == nil then
                caps[capName] = "Unsupported"
                return
            end
            caps[capName] = (Environment.getService(svcName) ~= nil) and "Supported" or "Unsupported"
        end
        checkFn("gethui", "gethui")
        checkFn("setclipboard", "setclipboard")
        checkFn("writefile", "writefile")
        checkFn("readfile", "readfile")
        checkFn("isfile", "isfile")
        checkFn("delfile", "delfile")
        checkService("Players", "Players")
        checkService("RunService", "RunService")
        checkService("TweenService", "TweenService")
        checkService("UserInputService", "UserInputService")
        checkService("GuiService", "GuiService")
        checkService("HttpService", "HttpService")
        checkService("Stats", "Stats")
        local idFn = getGlobal("identifyexecutor") or getGlobal("getexecutorname")
        if type(idFn) == "function" then
            local okId, execName, execVer = pcall(idFn)
            if okId and type(execName) == "string" and execName ~= "" then
                Environment.ExecutorName = execName
                Environment.ExecutorVersion = tostring(execVer or "Unknown")
            end
        elseif Environment.Mode == "HEADLESS_STANDALONE" then
            Environment.ExecutorName = "Headless Lua CLI (Not Tested in Executor)"
        end
        Environment.Capabilities = caps
        return caps
    end

    function Environment.resolveGuiParent()
        local gethuiFn = getGlobal("gethui")
        if type(gethuiFn) == "function" then
            local ok, hui = pcall(gethuiFn)
            if ok and hui ~= nil then
                return hui, "gethui()"
            end
        end
        local players = Environment.getService("Players")
        if players ~= nil and players.LocalPlayer ~= nil then
            local lp = players.LocalPlayer
            local okPg, pg = pcall(function()
                return lp:FindFirstChildOfClass("PlayerGui") or lp:WaitForChild("PlayerGui", 3)
            end)
            if okPg and pg ~= nil then
                return pg, "PlayerGui"
            end
        end
        local virtualRoot = Environment.InstanceNew("Folder")
        virtualRoot.Name = "VirtualGuiRoot"
        return virtualRoot, "VirtualHeadlessRoot"
    end

    function Environment.init()
        Environment.probeCapabilities()
        Environment._status = "IMPLEMENTED"
        return true
    end
    function Environment.stop()
        Environment._status = "STOPPED"
        return true
    end
    function Environment.destroy()
        Environment.Services = {}
        Environment._status = "DESTROYED"
        return true
    end
    function Environment.getStatus()
        return {
            name = Environment.Name,
            status = Environment._status,
            mode = Environment.Mode,
            executor = Environment.ExecutorName,
            capabilities = Environment.Capabilities,
        }
    end
    registerModule("Environment", Environment)
end

-- ============================================================================
-- HL TEAM LOADER — chọn game, nạp menu tương ứng của từng game
--  * Blox Fruits       -> HL_TEAM_BLOX_FRUITS_ULTIMATE.lua (menu 49 tab sẵn có)
--  * Grow a Garden     -> HL_TEAM_GROW_A_GARDEN_HUB.lua    (menu 14 tab sẵn có)
--  * Game khác         -> lộ trình đã ghi trong mục Roadmap (chưa có bản chạy,
--                         không tạo nút giả)
-- Tự động nhận diện qua PlaceId khi vào game; không khớp thì chọn tay trong danh sách.
-- PlaceId: Blox Fruits 2753915549 (URL game công khai trên Roblox);
-- Grow a Garden 12688469516 (cần kiểm chứng trên thiết bị — sửa bảng này nếu sai).
-- ============================================================================

local Loader = {
    Name = "Loader",
    _selected = nil,
    _status = "NOT_STARTED",
    _gui = nil,
    _rows = {},
    _detailLbl = nil,
    _loadBtn = nil,
}

Loader.GAMES = {
    {
        id = "universal",
        name = "HoangLam Universal Loader",
        status = "REMOTE",
        roadmap = "Loader gốc trên GitHub (loader_obf.lua): tự nhận game theo PlaceId rồi nạp menu obf tương ứng.",
    },
    {
        id = "bloxfruits",
        name = "Blox Fruits",
        placeId = 2753915549,
        hubFile = "HL_TEAM_BLOX_FRUITS_ULTIMATE.lua",
        status = "READY",
        roadmap = "Menu 49 tab: Main, Farm, Combat, Player, Teleport, Fruit, Boss, Raid, Sea Events, Race, Inventory, Mastery, Materials, Shop, Keys, Settings...",
    },
    {
        id = "bfkaitun",
        name = "BF Kaitun",
        status = "ROADMAP",
        roadmap = "Bản Blox Fruits rút gọn cho Kaitun: dashboard, level guide, fruit DB, settings.",
    },
    {
        id = "kinglegacy",
        name = "King Legacy",
        status = "ROADMAP",
        roadmap = "Dashboard, sword/fruit DB, raid planner theo dữ liệu King Legacy (chưa đối chiếu).",
    },
    { id = "klkaitun", name = "KL Kaitun", status = "ROADMAP", roadmap = "Bản rút gọn King Legacy cho Kaitun." },
    { id = "fisch", name = "Fisch", status = "ROADMAP", roadmap = "Bestiary cá, cần câu, tracker bộ sưu tầm và settings." },
    {
        id = "growagarden",
        name = "Grow a Garden",
        placeId = 12688469516,
        hubFile = "HL_TEAM_GROW_A_GARDEN_HUB.lua",
        status = "READY",
        roadmap = "Menu 14 tab: Main, Crops, Planner, Inventory, Pets, Events, Mutations, Shop, Codes, Daily, Pricebook, Keys, Settings, Debug.",
    },
    {
        id = "growagarden2",
        name = "Grow a Garden 2",
        hubFile = "HL_TEAM_GROW_A_GARDEN_2_HUB.lua",
        status = "READY",
        roadmap = "Bản 2 đã phát hành (nhiều kênh lớn đã chơi). Menu sạch 14 tab dùng khung GAG1, dữ liệu chưa đối chiếu cơ chế GAG2.",
    },
    { id = "memesea", name = "Meme Sea", status = "ROADMAP", roadmap = "Dashboard + database tham khảo, chờ đối chiếu dữ liệu." },
    { id = "arisecrossover", name = "Arise Crossover", status = "ROADMAP", roadmap = "Shadow/army tracker và dashboard (chưa đối chiếu cơ chế)." },
    { id = "deadrails", name = "Dead Rails", status = "ROADMAP", roadmap = "Checklist tuyến đường, vật phẩm và settings." },
    { id = "99nights", name = "99 Nights in the Forest", status = "ROADMAP", roadmap = "Sinh tồn nhiều đêm: checklist tài nguyên/công trình/NPC." },
    { id = "bluelockrivals", name = "Blue Lock: Rivals", status = "ROADMAP", roadmap = "Dashboard cầu thủ, phong cách/tư thế và settings." },
    { id = "fixlagpro", name = "Fix Lag Pro", status = "ROADMAP", roadmap = "Công cụ giảm tải/FPS cục bộ cho giao diện HL TEAM." },
}

Loader.VERSION = "1.2.0"
Loader.REMOTE_BASE = "https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/"
Loader.REMOTE_FILES = {
    universal = "loader_obf.lua",
    bloxfruits = "hoanglam_obf.lua",
    bfkaitun = "kaitun_standalone_obf.lua",
    kinglegacy = "king_legacy_obf.lua",
    klkaitun = "king_legacy_kaitun_obf.lua",
    fisch = "fisch_obf.lua",
    growagarden = "grow_a_garden_obf.lua",
    memesea = "meme_sea_obf.lua",
    arisecrossover = "arise_crossover_obf.lua",
    deadrails = "dead_rails_obf.lua",
    ["99nights"] = "nights_99_obf.lua",
    bluelockrivals = "blue_lock_rivals_obf.lua",
    fixlagpro = "fix_lag_obf.lua",
}

function Loader.gameById(id)
    for i = 1, #Loader.GAMES do
        if Loader.GAMES[i].id == id then
            return Loader.GAMES[i]
        end
    end
    return nil
end

-- Nhận diện game theo PlaceId hiện tại (game.PlaceId khi chạy trên Roblox).
function Loader.detectGame(placeId)
    local pid = tonumber(placeId)
    if pid == nil then
        local g = HL.Environment.getGame()
        if g ~= nil then
            local ok, val = pcall(function()
                return g.PlaceId
            end)
            if ok then
                pid = tonumber(val)
            end
        end
    end
    if pid == nil then
        return nil
    end
    for i = 1, #Loader.GAMES do
        if Loader.GAMES[i].placeId == pid then
            return Loader.GAMES[i].id
        end
    end
    return nil
end

local function trim(s)
    local t = tostring(s or "")
    return (string.gsub(string.gsub(t, "^%s+", ""), "%s+$", ""))
end

-- Nạp menu của game đã chọn. Trả (true, "loaded") khi loadstring chạy được;
-- (false, lý do) khi không đọc được file — UI sẽ sao chép lệnh mẫu vào clipboard.
function Loader.loadSelected(folderPrefix)
    local game = Loader._selected and Loader.gameById(Loader._selected) or nil
    if game == nil then
        return false, "NO_SELECTION", nil
    end
    local loadstringFn = HL.Environment.getGlobal("loadstring") or HL.Environment.getGlobal("load")
    local function tryRun(content, label)
        if type(content) ~= "string" or content == "" then
            return false, "EMPTY_CONTENT"
        end
        if type(loadstringFn) ~= "function" then
            return false, "NO_LOADSTRING"
        end
        local chunk, errChunk = loadstringFn(content, "@" .. tostring(label or "hub"))
        if chunk == nil then
            return false, "LOADSTRING_ERROR: " .. tostring(errChunk)
        end
        local okRun, errRun = pcall(chunk)
        if not okRun then
            return false, "HUB_ERROR: " .. tostring(errRun)
        end
        return true, "loaded"
    end
    if game.status == "READY" and game.hubFile ~= nil then
        local prefix = trim(folderPrefix or "")
        if prefix ~= "" and not string.match(prefix, "/$") then
            prefix = prefix .. "/"
        end
        local readfileFn = HL.Environment.getGlobal("readfile")
        if type(readfileFn) == "function" then
            local okRead, content = pcall(readfileFn, prefix .. game.hubFile)
            if okRead and type(content) == "string" and content ~= "" then
                local okTry = tryRun(content, game.hubFile)
                if okTry then
                    return true, "loaded_clean"
                end
            end
        end
    end
    local remoteFile = Loader.REMOTE_FILES[game.id]
    local snippet = nil
    if remoteFile ~= nil then
        local remoteUrl = Loader.REMOTE_BASE .. remoteFile
        snippet = 'loadstring(game:HttpGet("' .. remoteUrl .. '"))()'
        local g = HL.Environment.getGame()
        if g ~= nil and type(g.HttpGet) == "function" then
            local okGet, content = pcall(function()
                return g:HttpGet(remoteUrl)
            end)
            if okGet and type(content) == "string" and content ~= "" then
                local okTry = tryRun(content, remoteFile)
                if okTry then
                    return true, "loaded_remote"
                end
            end
        end
    end
    return false, "FALLBACK_SNIPPET", snippet
end
function Loader.selectGame(id, silent)
    local game = Loader.gameById(id)
    if game == nil then
        return false
    end
    Loader._selected = id
    for gid, row in pairs(Loader._rows) do
        pcall(function()
            row.Radio.Text = (gid == id) and "●" or "○"
        end)
    end
    if not silent and Loader._detailLbl ~= nil then
        local statusText = game.status == "READY" and ("Sẵn sàng nạp menu sạch: " .. tostring(game.hubFile))
            or (
                Loader.REMOTE_FILES[game.id] ~= nil and ("Có bản obf trên GitHub: " .. tostring(Loader.REMOTE_FILES[game.id]))
                or "Chưa có menu riêng — xem lộ trình bên dưới."
            )
        pcall(function()
            Loader._detailLbl.Text = game.name .. " — " .. statusText .. "\n" .. tostring(game.roadmap or "")
        end)
    end
    if Loader._loadBtn ~= nil then
        pcall(function()
            Loader._loadBtn.Text = (game.status == "READY" or Loader.REMOTE_FILES[game.id] ~= nil) and ("TẢI MENU " .. string.upper(game.name))
                or ("XEM LỘ TRÌNH " .. string.upper(game.name))
        end)
    end
    return true
end

function Loader.destroyGui()
    if Loader._gui ~= nil then
        pcall(function()
            Loader._gui:Destroy()
        end)
        Loader._gui = nil
    end
    Loader._rows = {}
    return true
end

function Loader.mount(parentGui)
    local Inst = HL.Environment.InstanceNew
    local U2 = HL.Environment.UDim2New
    local U1 = HL.Environment.UDimNew
    local C3 = HL.Environment.Color3FromHex
    local gui = Inst("ScreenGui", parentGui)
    gui.Name = "HL_TEAM_LOADER"
    gui.IgnoreGuiInset = true
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 900
    Loader._gui = gui

    local bg = Inst("Frame", gui)
    bg.Name = "Backdrop"
    bg.Size = U2(1, 0, 1, 0)
    bg.BackgroundColor3 = C3("#05070D")
    bg.BackgroundTransparency = 0.15
    bg.BorderSizePixel = 0

    local card = Inst("Frame", bg)
    card.Name = "GamePicker"
    card.AnchorPoint = HL.Environment.Vector2New(0.5, 0.5)
    card.Position = U2(0.5, 0, 0.5, 0)
    card.Size = U2(0, 430, 0, 620)
    card.BackgroundColor3 = C3("#101728")
    card.BorderSizePixel = 0
    Inst("UICorner", card).CornerRadius = U1(0, 18)
    local stroke = Inst("UIStroke", card)
    stroke.Color = C3("#F5C26B")
    stroke.Thickness = 1.2
    stroke.Transparency = 0.45

    local title = Inst("TextLabel", card)
    title.Position = U2(0, 18, 0, 12)
    title.Size = U2(1, -36, 0, 28)
    title.BackgroundTransparency = 1
    title.TextXAlignment = HL.Environment.EnumItem("TextXAlignment", "Left", "Left")
    title.Text = "HL TEAM — CHỌN GAME"
    title.TextSize = 20
    title.Font = HL.Environment.EnumItem("Font", "GothamBold", "GothamBold")
    title.TextColor3 = C3("#F5C26B")

    local sub = Inst("TextLabel", card)
    sub.Position = U2(0, 18, 0, 44)
    sub.Size = U2(1, -36, 0, 18)
    sub.BackgroundTransparency = 1
    sub.TextXAlignment = HL.Environment.EnumItem("TextXAlignment", "Left", "Left")
    sub.Text = "Mỗi game nạp menu riêng của game đó"
    sub.TextSize = 12
    sub.Font = HL.Environment.EnumItem("Font", "GothamMedium", "GothamMedium")
    sub.TextColor3 = C3("#8E9AB5")

    local list = Inst("ScrollingFrame", card)
    list.Position = U2(0, 14, 0, 72)
    list.Size = U2(1, -28, 0, 360)
    list.BackgroundColor3 = C3("#0A0F1C")
    list.BorderSizePixel = 0
    list.ScrollBarThickness = 4
    list.CanvasSize = U2(0, 0, 0, 0)
    Inst("UICorner", list).CornerRadius = U1(0, 12)
    local listLayout = Inst("UIListLayout", list)
    listLayout.Padding = U1(0, 2)
    listLayout.SortOrder = HL.Environment.EnumItem("SortOrder", "LayoutOrder", "LayoutOrder")
    local pad = Inst("UIPadding", list)
    pad.PaddingTop = U1(0, 6)
    pad.PaddingBottom = U1(0, 6)
    pad.PaddingLeft = U1(0, 6)
    pad.PaddingRight = U1(0, 6)

    Loader._rows = {}
    for i = 1, #Loader.GAMES do
        local game = Loader.GAMES[i]
        local row = Inst("TextButton", list)
        row.Name = "GameRow_" .. game.id
        row.Size = U2(1, 0, 0, 44)
        row.AutoButtonColor = false
        row.BorderSizePixel = 0
        row.Text = ""
        row.BackgroundColor3 = C3("#182138")
        Inst("UICorner", row).CornerRadius = U1(0, 10)
        local nameLbl = Inst("TextLabel", row)
        nameLbl.Position = U2(0, 16, 0, 0)
        nameLbl.Size = U2(1, -60, 1, 0)
        nameLbl.BackgroundTransparency = 1
        nameLbl.TextXAlignment = HL.Environment.EnumItem("TextXAlignment", "Left", "Left")
        nameLbl.Text = game.name
        nameLbl.TextSize = 17
        nameLbl.Font = HL.Environment.EnumItem("Font", "GothamBold", "GothamBold")
        nameLbl.TextColor3 = C3("#EEF2FF")
        local radio = Inst("TextLabel", row)
        radio.AnchorPoint = HL.Environment.Vector2New(1, 0.5)
        radio.Position = U2(1, -14, 0.5, 0)
        radio.Size = U2(0, 30, 0, 30)
        radio.BackgroundTransparency = 1
        radio.Text = "○"
        radio.TextSize = 22
        radio.Font = HL.Environment.EnumItem("Font", "GothamBold", "GothamBold")
        radio.TextColor3 = C3("#F5C26B")
        local badge = Inst("TextLabel", row)
        badge.AnchorPoint = HL.Environment.Vector2New(1, 0.5)
        badge.Position = U2(1, -52, 0.5, 0)
        badge.Size = U2(0, 86, 0, 20)
        badge.BackgroundTransparency = 1
        badge.TextXAlignment = HL.Environment.EnumItem("TextXAlignment", "Right", "Right")
        badge.Text = game.status == "READY" and "● MENU SẴN" or (Loader.REMOTE_FILES[game.id] ~= nil and "● OBF GITHUB" or "○ CHƯA CÓ MENU")
        badge.TextSize = 10
        badge.Font = HL.Environment.EnumItem("Font", "GothamBold", "GothamBold")
        badge.TextColor3 = C3(game.status == "READY" and "#3EE6A4" or "#8E9AB5")
        Loader._rows[game.id] = { Row = row, Radio = radio }
        local gid = game.id
        local connected = false
        pcall(function()
            row.MouseButton1Click:Connect(function()
                Loader.selectGame(gid)
            end)
            connected = true
        end)
        if not connected then
            pcall(function()
                row.Activated:Connect(function()
                    Loader.selectGame(gid)
                end)
            end)
        end
    end

    local detail = Inst("TextLabel", card)
    detail.Position = U2(0, 18, 0, 442)
    detail.Size = U2(1, -36, 0, 64)
    detail.BackgroundTransparency = 1
    detail.TextXAlignment = HL.Environment.EnumItem("TextXAlignment", "Left", "Left")
    detail.TextYAlignment = HL.Environment.EnumItem("TextYAlignment", "Top", "Top")
    detail.TextWrapped = true
    detail.TextSize = 12
    detail.Font = HL.Environment.EnumItem("Font", "GothamMedium", "GothamMedium")
    detail.TextColor3 = C3("#C7D2FE")
    Loader._detailLbl = detail

    local folderBox = Inst("TextBox", card)
    folderBox.Position = U2(0, 18, 0, 512)
    folderBox.Size = U2(1, -36, 0, 34)
    folderBox.BackgroundColor3 = C3("#182138")
    folderBox.BorderSizePixel = 0
    folderBox.PlaceholderText = "Thư mục chứa file hub (để trống nếu file nằm ngay thư mục workspace)..."
    folderBox.Text = ""
    folderBox.TextSize = 12
    folderBox.Font = HL.Environment.EnumItem("Font", "GothamMedium", "GothamMedium")
    folderBox.TextColor3 = C3("#EEF2FF")
    folderBox.TextXAlignment = HL.Environment.EnumItem("TextXAlignment", "Left", "Left")
    Inst("UICorner", folderBox).CornerRadius = U1(0, 8)
    Loader._folderBox = folderBox

    local loadBtn = Inst("TextButton", card)
    loadBtn.Position = U2(0, 18, 0, 554)
    loadBtn.Size = U2(1, -36, 0, 44)
    loadBtn.AutoButtonColor = false
    loadBtn.BorderSizePixel = 0
    loadBtn.Text = "CHỌN GAME TRƯỚC"
    loadBtn.TextSize = 15
    loadBtn.Font = HL.Environment.EnumItem("Font", "GothamBold", "GothamBold")
    loadBtn.BackgroundColor3 = C3("#F5C26B")
    loadBtn.TextColor3 = C3("#131720")
    Inst("UICorner", loadBtn).CornerRadius = U1(0, 10)
    Loader._loadBtn = loadBtn
    pcall(function()
        loadBtn.MouseButton1Click:Connect(function()
            local folder = ""
            pcall(function()
                folder = folderBox.Text or ""
            end)
            Loader.showLoading("Đang tải menu game đã chọn...")
            local okLoad, why, snippet = Loader.loadSelected(folder)
            Loader.hideLoading()
            if okLoad then
                Loader.destroyGui()
            else
                local game = Loader._selected and Loader.gameById(Loader._selected) or nil
                if snippet ~= nil then
                    local sc = HL.Environment.getGlobal("setclipboard")
                    if type(sc) == "function" then
                        pcall(sc, snippet)
                    end
                    pcall(function()
                        detail.Text =
                            "Chưa nạp trực tiếp được trong môi trường này. Đã sao chép lệnh nạp vào clipboard: dán vào executor để chạy menu đã chọn."
                    end)
                elseif game ~= nil then
                    pcall(function()
                        detail.Text = game.name
                            .. ": "
                            .. tostring(why)
                            .. " — giữ nguyên loader để chọn cách khác (đặt file hub cùng thư mục rồi thử lại)."
                    end)
                end
            end
        end)
    end)

    -- Tự chọn game theo PlaceId, không khớp thì mặc định Blox Fruits để người dùng đổi tay.
    local detected = Loader.detectGame()
    Loader.selectGame(detected or "bloxfruits", true)
    if detected ~= nil then
        local g = Loader.gameById(detected)
        pcall(function()
            detail.Text = "Tự nhận diện: " .. tostring(g and g.name or detected) .. " (PlaceId hiện tại).\n" .. tostring(g and g.roadmap or "")
        end)
        Loader._loadBtn.Text = "TẢI MENU " .. string.upper(g and g.name or detected)
    else
        Loader.selectGame("bloxfruits")
    end
    Loader._status = "IMPLEMENTED"
    return true
end

function Loader.init()
    Loader._status = "IMPLEMENTED"
    return true
end

-- ============================================================================
-- INTRO LOADER (v1.2.0): chạy theo các bước kiểm tra THẬT trước khi hiện picker.
-- Headless/giảm chuyển động -> bỏ qua intro, mount thẳng (giữ test đồng bộ).
-- ============================================================================
function Loader.introSteps()
    return {
        {
            label = "Đang nhận diện game hiện tại...",
            fn = function()
                Loader._detected = Loader.detectGame()
            end,
        },
        {
            label = "Đang kiểm tra khả năng nạp file cục bộ...",
            fn = function()
                Loader._probeReadfile = type(HL.Environment.getGlobal("readfile")) == "function"
            end,
        },
        {
            label = "Đang kiểm tra kết nối GitHub (bản obf)...",
            fn = function()
                local g = HL.Environment.getGame()
                Loader._probeHttpGet = (g ~= nil and type(g.HttpGet) == "function")
            end,
        },
        {
            label = "Đang đếm menu sẵn sàng...",
            fn = function()
                local n = 0
                for i = 1, #Loader.GAMES do
                    if Loader.GAMES[i].status == "READY" then
                        n = n + 1
                    end
                end
                Loader._readyCount = n
            end,
        },
    }
end

function Loader.playIntro(parentGui, onDone)
    local function finish()
        if Loader._introGui ~= nil then
            pcall(function()
                Loader._introGui:Destroy()
            end)
            Loader._introGui = nil
        end
        Loader._introRunning = false
        if type(onDone) == "function" then
            onDone()
        end
    end
    local mode = HL.Environment.Mode
    local skip = mode == "HEADLESS_STANDALONE" or mode == "MOCK_ENGINE" or HL.Environment.getGlobal("__HL_NO_AUTORUN") == true
    if skip then
        local steps = Loader.introSteps()
        for i = 1, #steps do
            pcall(steps[i].fn)
        end
        finish()
        return true
    end
    local Inst = HL.Environment.InstanceNew
    local U2 = HL.Environment.UDim2New
    local C3 = HL.Environment.Color3FromHex
    Loader._introRunning = true
    local gui = Inst("ScreenGui", parentGui)
    gui.Name = "HL_TEAM_LOADER_INTRO"
    gui.IgnoreGuiInset = true
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 950
    Loader._introGui = gui
    local bg = Inst("Frame", gui)
    bg.Name = "IntroBackdrop"
    bg.Size = U2(1, 0, 1, 0)
    bg.BackgroundColor3 = C3("#05070D")
    bg.BorderSizePixel = 0
    local card = Inst("Frame", bg)
    card.AnchorPoint = HL.Environment.Vector2New(0.5, 0.5)
    card.Position = U2(0.5, 0, 0.5, 0)
    card.Size = U2(0, 400, 0, 200)
    card.BackgroundColor3 = C3("#101728")
    card.BorderSizePixel = 0
    Inst("UICorner", card).CornerRadius = HL.Environment.UDimNew(0, 16)
    local stroke = Inst("UIStroke", card)
    stroke.Color = C3("#F5C26B")
    stroke.Thickness = 1.2
    local title = Inst("TextLabel", card)
    title.AnchorPoint = HL.Environment.Vector2New(0.5, 0.5)
    title.Position = U2(0.5, 0, 0.3, 0)
    title.Size = U2(0.9, 0, 0, 34)
    title.BackgroundTransparency = 1
    title.Text = "HL TEAM LOADER"
    title.TextSize = 24
    title.Font = HL.Environment.EnumItem("Font", "GothamBold", "GothamBold")
    title.TextColor3 = C3("#F5C26B")
    local sub = Inst("TextLabel", card)
    sub.AnchorPoint = HL.Environment.Vector2New(0.5, 0.5)
    sub.Position = U2(0.5, 0, 0.46, 0)
    sub.Size = U2(0.9, 0, 0, 18)
    sub.BackgroundTransparency = 1
    sub.Text = "Mỗi game một menu riêng • v" .. tostring(Loader.VERSION)
    sub.TextSize = 12
    sub.Font = HL.Environment.EnumItem("Font", "GothamMedium", "GothamMedium")
    sub.TextColor3 = C3("#8E9AB5")
    local barBg = Inst("Frame", card)
    barBg.AnchorPoint = HL.Environment.Vector2New(0.5, 0.5)
    barBg.Position = U2(0.5, 0, 0.66, 0)
    barBg.Size = U2(0.82, 0, 0, 8)
    barBg.BackgroundColor3 = C3("#182138")
    barBg.BorderSizePixel = 0
    Inst("UICorner", barBg).CornerRadius = HL.Environment.UDimNew(1, 0)
    local barFill = Inst("Frame", barBg)
    barFill.Size = U2(0, 0, 1, 0)
    barFill.BackgroundColor3 = C3("#F5C26B")
    barFill.BorderSizePixel = 0
    Inst("UICorner", barFill).CornerRadius = HL.Environment.UDimNew(1, 0)
    local statusLbl = Inst("TextLabel", card)
    statusLbl.AnchorPoint = HL.Environment.Vector2New(0.5, 0.5)
    statusLbl.Position = U2(0.5, 0, 0.8, 0)
    statusLbl.Size = U2(0.86, 0, 0, 20)
    statusLbl.BackgroundTransparency = 1
    statusLbl.Text = "Đang khởi tạo..."
    statusLbl.TextSize = 12
    statusLbl.Font = HL.Environment.EnumItem("Font", "Gotham", "Gotham")
    statusLbl.TextColor3 = C3("#8E9AB5")
    local skipBtn = Inst("TextButton", card)
    skipBtn.AnchorPoint = HL.Environment.Vector2New(1, 1)
    skipBtn.Position = U2(1, -12, 1, -10)
    skipBtn.Size = U2(0, 68, 0, 26)
    skipBtn.BackgroundColor3 = C3("#182138")
    skipBtn.Text = "BỎ QUA"
    skipBtn.TextSize = 10
    skipBtn.Font = HL.Environment.EnumItem("Font", "GothamBold", "GothamBold")
    skipBtn.TextColor3 = C3("#8E9AB5")
    Inst("UICorner", skipBtn).CornerRadius = HL.Environment.UDimNew(0, 6)
    local aborted = false
    local steps = Loader.introSteps()
    local function runAllSteps()
        for i = 1, #steps do
            if not steps[i]._done then
                steps[i]._done = true
                local okStep = pcall(steps[i].fn)
                if not okStep then
                    Loader._introErrors = (Loader._introErrors or 0) + 1
                end
            end
        end
    end
    pcall(function()
        skipBtn.MouseButton1Click:Connect(function()
            aborted = true
            runAllSteps()
            finish()
        end)
    end)
    local taskLib = HL.Environment.getGlobal("task")
    if type(taskLib) == "table" and type(taskLib.delay) == "function" then
        taskLib.delay(6, function()
            if Loader._introRunning and not aborted then
                aborted = true
                runAllSteps()
                finish()
            end
        end)
    end
    HL.Environment.taskSpawn(function()
        local total = math.max(1, #steps)
        HL.Environment.taskWait(0.5)
        for i = 1, #steps do
            if aborted or not Loader._introRunning then
                return
            end
            local st = steps[i]
            statusLbl.Text = st.label
            if not st._done then
                st._done = true
                local okStep = pcall(st.fn)
                if not okStep then
                    Loader._introErrors = (Loader._introErrors or 0) + 1
                end
            end
            barFill.Size = U2(i / total, 0, 1, 0)
            HL.Environment.taskWait(0.45)
        end
        if aborted or not Loader._introRunning then
            return
        end
        statusLbl.Text = "Sẵn sàng — chọn game của bạn."
        HL.Environment.taskWait(0.4)
        finish()
    end)
    return true
end

function Loader.showLoading(text)
    if Loader._loadingGui ~= nil then
        return true
    end
    local parent = Loader._gui
    if parent == nil then
        return false
    end
    local Inst = HL.Environment.InstanceNew
    local U2 = HL.Environment.UDim2New
    local C3 = HL.Environment.Color3FromHex
    local overlay = Inst("Frame", parent)
    overlay.Name = "LoadingOverlay"
    overlay.AnchorPoint = HL.Environment.Vector2New(0.5, 0.5)
    overlay.Position = U2(0.5, 0, 0.5, 0)
    overlay.Size = U2(0, 320, 0, 110)
    overlay.BackgroundColor3 = C3("#101728")
    overlay.BorderSizePixel = 0
    overlay.ZIndex = 800
    Inst("UICorner", overlay).CornerRadius = HL.Environment.UDimNew(0, 14)
    local lbl = Inst("TextLabel", overlay)
    lbl.AnchorPoint = HL.Environment.Vector2New(0.5, 0.5)
    lbl.Position = U2(0.5, 0, 0.5, 0)
    lbl.Size = U2(0.9, 0, 0, 40)
    lbl.BackgroundTransparency = 1
    lbl.TextWrapped = true
    lbl.Text = tostring(text or "Đang tải menu...")
    lbl.TextSize = 15
    lbl.Font = HL.Environment.EnumItem("Font", "GothamBold", "GothamBold")
    lbl.TextColor3 = C3("#F5C26B")
    Loader._loadingGui = overlay
    return true
end

function Loader.hideLoading()
    if Loader._loadingGui ~= nil then
        pcall(function()
            Loader._loadingGui:Destroy()
        end)
        Loader._loadingGui = nil
    end
    return true
end

function Loader.run(parentGui)
    local parent = parentGui
    if parent == nil then
        parent = HL.Environment.resolveGuiParent()
    end
    return Loader.playIntro(parent, function()
        Loader.mount(parent)
    end)
end

HL.Loader = Loader

-- Entry point: tự chạy khi nạp trực tiếp; test đặt _G.__HL_NO_AUTORUN để tự điều khiển.
if not (_G and _G.__HL_NO_AUTORUN) then
    Loader.run()
end

return HL
