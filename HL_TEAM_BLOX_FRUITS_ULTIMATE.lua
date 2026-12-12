--!nonstrict
--[[
================================================================================
  HL TEAM BLOX FRUITS ULTIMATE — APEX EDITION v4.5.7
  Nhà phát triển : HL TEAM
  Chủ sở hữu    : HOÀNG LÂM
  Kiến trúc     : Single-File Modular Luau / Lua 5.1 Compatible
  Phong cách    : NIGHTFALL GAMING (Dark cinematic + RGB accents)
  Phạm vi       : Companion Interface, Cơ sở dữ liệu tham khảo & Công cụ thử nghiệm hợp lệ
================================================================================
]]

local HL = {
    Modules = {},
    Order = {},
    Tabs = {},
    TabOrder = {},
    Data = {},
    Runtime = {
        BootTime = os.clock(),
        SafeState = false,
        Initialized = false,
        Destroyed = false,
    },
}

-- Hàm hỗ trợ đăng ký module theo đúng thứ tự phụ thuộc (tránh circular dependency)
local function registerModule(name, mod)
    HL.Modules[name] = mod
    HL[name] = mod
    HL.Order[#HL.Order + 1] = name
    return mod
end

-- API mở rộng công khai (Phase 23): đăng ký thêm tab mới vào Constants + HL.Tabs
-- để GUIController.buildOneTab dựng được khi mount/reloadUI. Tab mới vẫn phải
-- tự chịu trách nhiệm logic thật (build/init/stop/destroy/getStatus).
function HL.addTab(def, mod, groupId)
    if type(def) ~= "table" or type(def.id) ~= "string" or def.id == "" then
        return false, "Thiếu def.id"
    end
    if type(mod) ~= "table" then
        return false, "Module tab không hợp lệ"
    end
    for _, fnName in ipairs({ "build", "init", "stop", "destroy", "getStatus" }) do
        if type(mod[fnName]) ~= "function" then
            return false, "Tab thiếu hàm " .. fnName
        end
    end
    if HL.Tabs[def.id] ~= nil then
        return false, "Tab đã tồn tại: " .. def.id
    end
    local gid = tostring(groupId or "HOME")
    local groupFound = false
    for gi = 1, #HL.Constants.TAB_GROUPS do
        if HL.Constants.TAB_GROUPS[gi].id == gid then
            groupFound = true
            local tabs = HL.Constants.TAB_GROUPS[gi].tabs
            tabs[#tabs + 1] = def.id
        end
    end
    if not groupFound then
        return false, "Nhóm không tồn tại: " .. gid
    end
    HL.Constants.REQUIRED_TABS[#HL.Constants.REQUIRED_TABS + 1] = {
        id = def.id,
        title = tostring(def.title or def.id),
        icon = tostring(def.icon or "[+]"),
        desc = tostring(def.desc or "Tab mở rộng do người dùng đăng ký."),
    }
    HL.Tabs[def.id] = mod
    mod._status = mod._status or "NOT_STARTED"
    registerModule(tostring(mod.Name or def.id), mod)
    return true, nil
end

local unpackFn = rawget(table, "unpack") or unpack

-- ============================================================================
-- 01. HEADER
-- ============================================================================
do
    local Header = {
        Name = "Header",
        Project = "HL TEAM BLOX FRUITS ULTIMATE",
        ShortTitle = "HL TEAM ULTIMATE",
        ThemeBrand = "NIGHTFALL GAMING",
        Developer = "HL TEAM",
        Owner = "HOÀNG LÂM",
        Version = "4.6.0",
        BuildDate = "2026-12-12",
        Language = "Roblox Luau (Lua 5.1 / LuaJIT Compatible)",
        Changelog = {
            "4.6.0 - Thêm ROUTE_PLANNER, TRADE_JOURNAL, SPAWN_TIMERS, BUILD_PLANNER (53 tab, dữ liệu người dùng tự quản lý).",
            "4.0.0 - Khởi tạo kiến trúc đơn file 43 module hoàn chỉnh theo chuẩn BLOODLINE.",
            "4.0.0 - Tích hợp Component Factory 20 thành phần, StateManager, ConfigManager JSON.",
            "4.0.0 - Bổ sung Cinematic Intro 8-10s đa pha, 16 Tab đầy đủ & Search toàn cục.",
            "4.0.0 - Tích hợp ConnectionManager, LoopManager, ErrorHandler và PanicManager độc lập.",
            "4.1.0 - Mở rộng menu thành 40 Tab (16 gốc + 24 tab công cụ cục bộ), thêm ExtraTabsConfig cho hồ sơ/mục tiêu cục bộ.",
            "4.2.0 - Cửa sổ 840x560, sidebar gom 10 nhóm accordion, cài đặt mô phỏng Farm và payload Webhook tạo tại chỗ (chưa gửi).",
            "4.3.0 - Mastery Tracker, chia điểm Stats mô phỏng, Fruit Notifier quét từ khóa, chọn đội cục bộ, chế độ Dungeon trong Raid, JobId trong snapshot.",
            "4.4.0 - Sea Event keyword finder mở rộng, Fruit Stock theo dữ liệu file, lưu nhanh OneClick, bố cục 2 cột thử nghiệm tùy chọn.",
            "4.4.1 - Sửa lỗi đệ quy SearchBox (ghi Text kích hoạt lại SetValue gây tràn stack) bằng cờ chặn settingText.",
            "4.5.7 - Dọn lint toàn diện: StyLua format toàn file (--check PASS), thêm --!nonstrict cho Luau analyze, Selene 0/0.",
            "4.5.6 - QA Phase 24: sửa rò kết nối khi reloadUI (hủy mọi GUIFactory component), test khởi động lại sau PANIC.",
            "4.5.5 - Menu Dashboard theo mẫu: sidebar brand HL TEAM + thẻ người dùng, MAIN có Welcome + thẻ Bounty/Health/Energy/Fragments + Feature Categories + Server/System status (số liệu thật).",
            "4.5.4 - Sửa lỗi: race heartbeat sau PANIC, cảnh báo lint (biến thừa/table.unpack), thêm test mô phỏng HttpService.",
            "4.5.3 - Liminal Key System: tab KEYS, verify /api/verify + heartbeat 25s, HMAC-SHA256 thuần Lua (sign key chỉ lưu cục bộ), HWID từ snapshot.",
            "4.5.2 - Phase 23: tìm kiếm xếp hạng+fuzzy, watchdog loop tự dừng sau 5 lỗi liên tiếp, recent tabs, boot step timings, next-unlock advisor, API HL.addTab.",
            "4.5.1 - Phase 13-22: sửa fit-scale mobile, header sidebar thu gọn, touch target 30px, JSON depth-guard, config backup+migration, search index, TabMain Quick Tools.",
            "4.5.0 - APEX: giao diện NIGHTFALL mặc định, intro 4 scene, two-panel + sidebar thu gọn mobile + maximize, scanner sâu có giới hạn/dedupe/history, DataRegistry metadata, trung tâm Sword/Gun/Fighting/Accessory/Material/Shop/Mastery/Inventory, WebhookManager payload cục bộ có redaction.",
        },
        _status = "NOT_STARTED",
    }

    function Header.init()
        Header._status = "IMPLEMENTED"
        return true
    end

    function Header.stop()
        Header._status = "STOPPED"
        return true
    end

    function Header.destroy()
        Header._status = "DESTROYED"
        return true
    end

    function Header.getStatus()
        return {
            name = Header.Name,
            status = Header._status,
            version = Header.Version,
            buildDate = Header.BuildDate,
        }
    end

    registerModule("Header", Header)
end

-- ============================================================================
-- 02. ENVIRONMENT (EnvironmentAdapter)
-- ============================================================================
do
    local Environment = {
        Name = "Environment",
        Mode = "UNKNOWN",
        ExecutorName = "Not Tested",
        ExecutorVersion = "N/A",
        Capabilities = {},
        Services = {},
        _status = "NOT_STARTED",
        _g = _G,
    }

    -- Kiểm tra hàm toàn cục tồn tại mà không gọi hàm không có thật
    local function getGlobal(name)
        if type(name) ~= "string" then
            return nil
        end
        local ok, val = pcall(function()
            if _G and _G[name] ~= nil then
                return _G[name]
            end
            if type(getfenv) == "function" then
                local env = getfenv(0)
                if type(env) == "table" and env[name] ~= nil then
                    return env[name]
                end
            end
            return nil
        end)
        if ok then
            return val
        end
        return nil
    end

    function Environment.getGlobal(name)
        return getGlobal(name)
    end

    -- Phân loại kiểu dữ liệu chuẩn hóa giữa Luau (typeof) và Lua 5.1 (type)
    function Environment.typeof(val)
        local fn = getGlobal("typeof")
        if type(fn) == "function" then
            local ok, res = pcall(fn, val)
            if ok and type(res) == "string" then
                return res
            end
        end
        if type(val) == "table" and type(val.__type) == "string" then
            return val.__type
        end
        return type(val)
    end

    -- Shims cho thư viện task (Luau native hoặc coroutine fallback trong Lua CLI)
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

    function Environment.taskDelay(sec, fn, ...)
        local args = { ... }
        local t = getGlobal("task")
        if type(t) == "table" and type(t.delay) == "function" then
            return t.delay(sec, fn, unpackFn(args))
        end
        return nil
    end

    function Environment.taskCancel(thread)
        local t = getGlobal("task")
        if type(t) == "table" and type(t.cancel) == "function" and thread ~= nil then
            local ok, err = pcall(t.cancel, thread)
            return ok, err
        end
        return false, "task.cancel không khả dụng trong môi trường hiện tại"
    end

    -- Shims tạo giá trị Roblox an toàn (chạy được cả trên Engine thật lẫn môi trường mô phỏng/headless)
    function Environment.Color3FromRGB(r, g, b)
        local c3 = getGlobal("Color3")
        if type(c3) == "table" or type(c3) == "userdata" then
            if c3.fromRGB then
                return c3.fromRGB(r, g, b)
            end
        end
        return { __type = "Color3", R = (r or 0) / 255, G = (g or 0) / 255, B = (b or 0) / 255, r = r or 0, g = g or 0, b = b or 0 }
    end

    function Environment.Color3FromHex(hex)
        if type(hex) ~= "string" then
            return Environment.Color3FromRGB(255, 255, 255)
        end
        local clean = string.gsub(hex, "#", "")
        if #clean == 3 then
            local r1 = string.sub(clean, 1, 1)
            local g1 = string.sub(clean, 2, 2)
            local b1 = string.sub(clean, 3, 3)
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

    function Environment.Vector3New(x, y, z)
        local v3 = getGlobal("Vector3")
        if v3 ~= nil and v3.new then
            return v3.new(x or 0, y or 0, z or 0)
        end
        return { __type = "Vector3", X = x or 0, Y = y or 0, Z = z or 0 }
    end

    function Environment.ColorSequenceKeypointNew(t, color)
        local k = getGlobal("ColorSequenceKeypoint")
        if k ~= nil and k.new then
            return k.new(t, color)
        end
        return { Time = t, Value = color }
    end

    function Environment.ColorSequenceNew(arg)
        local cs = getGlobal("ColorSequence")
        if cs ~= nil and cs.new then
            return cs.new(arg)
        end
        return { __type = "ColorSequence", Keypoints = arg }
    end

    function Environment.TweenInfoNew(duration, style, direction, repeatCount, reverses, delayTime)
        local ti = getGlobal("TweenInfo")
        if ti ~= nil and ti.new then
            return ti.new(duration or 0.2, style, direction, repeatCount or 0, reverses or false, delayTime or 0)
        end
        return {
            __type = "TweenInfo",
            Time = duration or 0.2,
            EasingStyle = style,
            EasingDirection = direction,
            RepeatCount = repeatCount or 0,
            Reverses = reverses or false,
            DelayTime = delayTime or 0,
        }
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
        -- Headless virtual instance fallback dùng cho kiểm thử hoặc môi trường không có Roblox engine
        local vobj = nil
        local children = {}
        local events = {}
        local props = {
            ClassName = className,
            Name = className,
            Parent = nil,
            Visible = true,
            Text = "",
            Value = nil,
            Size = Environment.UDim2New(0, 0, 0, 0),
            Position = Environment.UDim2New(0, 0, 0, 0),
            AbsoluteSize = Environment.Vector2New(0, 0),
            AbsolutePosition = Environment.Vector2New(0, 0),
            CanvasSize = Environment.UDim2New(0, 0, 0, 0),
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
                        return props.ClassName == cname
                            or cname == "Instance"
                            or (
                                cname == "GuiObject"
                                and (
                                    props.ClassName == "Frame"
                                    or props.ClassName == "TextLabel"
                                    or props.ClassName == "TextButton"
                                    or props.ClassName == "TextBox"
                                    or props.ClassName == "ScrollingFrame"
                                )
                            )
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

    -- Kiểm tra các khả năng công khai theo chuẩn UNC / Roblox API mà không giả định hoặc gọi sai
    function Environment.probeCapabilities()
        local g = Environment.getGame()
        if g ~= nil then
            if getGlobal("__HL_MOCK_ENGINE") then
                Environment.Mode = "MOCK_ENGINE"
            else
                Environment.Mode = "ROBLOX_CLIENT"
            end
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
            local svc = Environment.getService(svcName)
            caps[capName] = (svc ~= nil) and "Supported" or "Unsupported"
        end

        checkFn("gethui", "gethui")
        checkFn("identifyexecutor", "identifyexecutor")
        checkFn("getexecutorname", "getexecutorname")
        checkFn("setclipboard", "setclipboard")
        checkFn("writefile", "writefile")
        checkFn("readfile", "readfile")
        checkFn("isfile", "isfile")
        checkFn("isfolder", "isfolder")
        checkFn("makefolder", "makefolder")
        checkFn("delfile", "delfile")

        checkService("Players", "Players")
        checkService("RunService", "RunService")
        checkService("TweenService", "TweenService")
        checkService("UserInputService", "UserInputService")
        checkService("ContextActionService", "ContextActionService")
        checkService("GuiService", "GuiService")
        checkService("HttpService", "HttpService")
        checkService("SoundService", "SoundService")
        checkService("Stats", "Stats")

        -- CoreGui có thể tồn tại nhưng bị hạn chế quyền ghi trong LocalScript chuẩn
        if g ~= nil then
            local okCore, coreGui = pcall(function()
                return g:GetService("CoreGui")
            end)
            if okCore and coreGui ~= nil then
                local okProbe = pcall(function()
                    local probe = Environment.InstanceNew("Folder")
                    probe.Name = "__HL_Probe_" .. tostring(math.floor(os.clock() * 1000))
                    probe.Parent = coreGui
                    probe:Destroy()
                end)
                caps["CoreGuiWrite"] = okProbe and "Supported" or "Unsupported"
            else
                caps["CoreGuiWrite"] = "Unsupported"
            end
        else
            caps["CoreGuiWrite"] = "Unsupported"
        end

        -- Xác định tên executor nếu môi trường hỗ trợ hàm công khai
        local idFn = getGlobal("identifyexecutor") or getGlobal("getexecutorname")
        if type(idFn) == "function" then
            local okId, execName, execVer = pcall(idFn)
            if okId and type(execName) == "string" and execName ~= "" then
                Environment.ExecutorName = execName
                Environment.ExecutorVersion = tostring(execVer or "Unknown")
            else
                Environment.ExecutorName = "Unknown"
                Environment.ExecutorVersion = "Unknown"
            end
        elseif Environment.Mode == "MOCK_ENGINE" then
            Environment.ExecutorName = "Simulated Roblox Mock Harness"
            Environment.ExecutorVersion = "Test-1.0"
        elseif Environment.Mode == "HEADLESS_STANDALONE" then
            Environment.ExecutorName = "Headless Lua CLI (Not Tested in Executor)"
            Environment.ExecutorVersion = tostring(_VERSION or "Lua")
        else
            Environment.ExecutorName = "Standard Roblox Client / Unknown"
            Environment.ExecutorVersion = "N/A"
        end

        Environment.Capabilities = caps
        return caps
    end

    -- Chọn parent hợp lệ cho ScreenGui theo thứ tự ưu tiên an toàn: gethui() -> CoreGui -> PlayerGui -> VirtualRoot
    function Environment.resolveGuiParent()
        local gethuiFn = getGlobal("gethui")
        if type(gethuiFn) == "function" then
            local ok, hui = pcall(gethuiFn)
            if ok and hui ~= nil then
                return hui, "gethui()"
            end
        end

        if Environment.Capabilities["CoreGuiWrite"] == "Supported" then
            local cg = Environment.getService("CoreGui")
            if cg ~= nil then
                return cg, "CoreGui"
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

        -- Fallback ảo cho headless mode để Factory & Controller vẫn kiểm thử đầy đủ vòng đời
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

    function Environment.getReport()
        return {
            mode = Environment.Mode,
            executorName = Environment.ExecutorName,
            executorVersion = Environment.ExecutorVersion,
            capabilities = Environment.Capabilities,
        }
    end

    registerModule("Environment", Environment)
end

-- ============================================================================
-- 03. CONSTANTS
-- ============================================================================
do
    local Constants = {
        Name = "Constants",
        WINDOW_WIDTH = 840,
        WINDOW_HEIGHT = 560,
        SIDEBAR_WIDTH = 190,
        TITLEBAR_HEIGHT = 40,
        SEARCHBAR_HEIGHT = 34,
        STATUSBAR_HEIGHT = 24,
        MIN_UI_SCALE = 0.65,
        MAX_UI_SCALE = 1.35,
        AUTOSAVE_INTERVAL_SEC = 60,
        PERF_SAMPLE_INTERVAL_SEC = 0.5,
        INTRO_DURATION_SEC = 5.2,
        INTRO_MAX_TIMEOUT_SEC = 7.0,
        MAX_LOG_ENTRIES = 500,
        MAX_VISIBLE_NOTIFS = 4,

        LOG_LEVELS = {
            INFO = "INFO",
            WARN = "WARN",
            ERROR = "ERROR",
            DEBUG = "DEBUG",
        },

        DATA_STATUS = {
            VERIFIED = "VERIFIED",
            IMPLEMENTED = "IMPLEMENTED",
            UNVERIFIED = "UNVERIFIED",
            DEPRECATED = "DEPRECATED",
            UNAVAILABLE = "UNAVAILABLE",
        },

        COMPLETION_STATUS = {
            NOT_STARTED = "NOT_STARTED",
            IMPLEMENTED = "IMPLEMENTED",
            PARTIAL = "PARTIAL",
            VERIFIED = "VERIFIED",
            BLOCKED = "BLOCKED",
        },

        -- Bảng màu BLOODLINE chính thức (PART 05)
        BLOODLINE_HEX = {
            Background = "#08090E",
            Secondary = "#10131B",
            Panel = "#171B27",
            PanelHover = "#202638",
            Primary = "#FF3155",
            Purple = "#8B5CF6",
            Cyan = "#22D3EE",
            Text = "#F8FAFC",
            Muted = "#8993A8",
            Success = "#34D399",
            Warning = "#FBBF24",
            Error = "#F87171",
        },

        NIGHTFALL_HEX = {
            Background = "#04050A",
            Secondary = "#0A0D16",
            Panel = "#121626",
            PanelHover = "#1B2138",
            Primary = "#FF4D79",
            Purple = "#8B5CF6",
            Cyan = "#22D3EE",
            Text = "#F5F7FF",
            Muted = "#8B93AD",
            Success = "#34D399",
            Warning = "#FBBF24",
            Error = "#FB7185",
        },

        THEMES = { "NIGHTFALL", "BLOODLINE", "DARK", "PURPLE", "CYBER", "SOLAR" },

        -- Danh sách 40 tab: 16 tab gốc theo PART 09 + 24 tab công cụ cục bộ mở rộng
        REQUIRED_TABS = {
            { id = "MAIN", title = "MAIN", icon = "[*]", desc = "Tổng quan người chơi, hiệu năng & chẩn đoán phiên." },
            {
                id = "FARM",
                title = "FARM",
                icon = "[F]",
                desc = "Quản lý tiến độ farm, khu vực & mô phỏng thử nghiệm cục bộ.",
            },
            { id = "COMBAT", title = "COMBAT", icon = "[X]", desc = "Thống kê chiến đấu, Training Dummy & xem trước hoạt ảnh." },
            { id = "PLAYER", title = "PLAYER", icon = "[P]", desc = "Thông tin nhân vật, R6/R15, hồi sinh, di chuyển & camera." },
            { id = "TELEPORT", title = "TELEPORT", icon = "[T]", desc = "Cơ sở dữ liệu đảo Sea 1/2/3 & điểm mốc cục bộ đã lưu." },
            { id = "FRUIT", title = "FRUIT", icon = "[O]", desc = "Thư viện trái ác quỷ, tìm kiếm, lọc, so sánh & bộ sưu tập." },
            { id = "BOSS", title = "BOSS", icon = "[B]", desc = "Danh mục Boss Sea 1/2/3, vị trí, phần thưởng & theo dõi." },
            { id = "QUEST", title = "QUEST", icon = "[Q]", desc = "Tra cứu nhiệm vụ, yêu cầu cấp độ, tiến độ & yêu thích." },
            {
                id = "RAID",
                title = "RAID",
                icon = "[R]",
                desc = "Thông tin Raid, điều kiện thức tỉnh & mô phỏng đợt thử nghiệm.",
            },
            {
                id = "SEA_EVENTS",
                title = "SEA EVENTS",
                icon = "[S]",
                desc = "Cơ sở dữ liệu sự kiện biển, quét Workspace & cảnh báo cục bộ.",
            },
            { id = "RACE", title = "RACE", icon = "[V]", desc = "Thông tin các chủng tộc V1-V4, so sánh & tiến trình mở khóa." },
            {
                id = "FISHING",
                title = "FISHING",
                icon = "[~]",
                desc = "Bảng điều khiển câu cá, cần câu, độ hiếm & bộ sưu tập cá.",
            },
            { id = "MISC", title = "MISC", icon = "[+]", desc = "Giám sát FPS/Bộ nhớ, Console, Chế độ nhẹ & Âm thanh cục bộ." },
            {
                id = "SEA1",
                title = "SEA 1",
                icon = "[S1]",
                desc = "Tổng hợp đảo, Boss và Nhiệm vụ Sea 1 từ dữ liệu trong file.",
            },
            {
                id = "SEA2",
                title = "SEA 2",
                icon = "[S2]",
                desc = "Tổng hợp đảo, Boss và Nhiệm vụ Sea 2 từ dữ liệu trong file.",
            },
            {
                id = "SEA3",
                title = "SEA 3",
                icon = "[S3]",
                desc = "Tổng hợp đảo, Boss và Nhiệm vụ Sea 3 từ dữ liệu trong file.",
            },
            {
                id = "LEVEL_GUIDE",
                title = "LEVEL GUIDE",
                icon = "[Lv]",
                desc = "Nhập cấp độ để lọc đảo và Boss phù hợp theo dữ liệu trong file.",
            },
            {
                id = "TRADE_CALC",
                title = "TRADE CALC",
                icon = "[%]",
                desc = "So sánh hạng trái để ước lượng chênh lệch trao đổi (giá Beli/Robux UNVERIFIED).",
            },
            { id = "FRUIT_BUILD", title = "FRUIT BUILD", icon = "[Bd]", desc = "Tạo thẻ build trái đã chọn và sao chép combo kỹ năng." },
            {
                id = "COLLECTION",
                title = "COLLECTION",
                icon = "[Cl]",
                desc = "Quản lý yêu thích và sưu tầm trên toàn bộ tab, xuất JSON cục bộ.",
            },
            {
                id = "BOSS_TIMER",
                title = "BOSS TIMER",
                icon = "[Bt]",
                desc = "Bấm giờ phiên theo dõi Boss cục bộ (thời gian respawn UNVERIFIED).",
            },
            { id = "SEA_BEAST", title = "SEA BEAST", icon = "[Be]", desc = "Mô phỏng luyện tập Sea Beast cục bộ theo từng đợt." },
            {
                id = "PVP_TRAIN",
                title = "PVP TRAIN",
                icon = "[Pv]",
                desc = "Luyện tập chuỗi combo PvP cục bộ với mục tiêu số đòn.",
            },
            {
                id = "AUTO_PRACTICE",
                title = "AUTO PRACTICE",
                icon = "[Au]",
                desc = "Chạy đồng thời các phiên luyện tập cục bộ Farm, Câu cá và Raid.",
            },
            {
                id = "ENDGAME",
                title = "ENDGAME",
                icon = "[Eg]",
                desc = "Lộ trình mốc cuối game và danh sách kiểm tra tiến độ cục bộ.",
            },
            {
                id = "CRAFT_VIEW",
                title = "CRAFT VIEW",
                icon = "[Cr]",
                desc = "Tra cứu yêu cầu nguyên liệu trong dữ liệu Cần câu và vật rơi Boss.",
            },
            {
                id = "SECRETS",
                title = "SECRETS",
                icon = "[?]",
                desc = "Tra cứu nhiệm vụ bí mật và câu đố theo từ khóa trên toàn bộ dữ liệu.",
            },
            {
                id = "SOUND_BOARD",
                title = "SOUND BOARD",
                icon = "[So]",
                desc = "Phát âm thanh cục bộ theo Asset ID người dùng tự cung cấp.",
            },
            {
                id = "LOG_VIEWER",
                title = "LOG VIEWER",
                icon = "[Lg]",
                desc = "Xem và lọc nhật ký hệ thống theo cấp độ, sao chép để báo cáo.",
            },
            {
                id = "PROFILE",
                title = "PROFILE",
                icon = "[Pr]",
                desc = "Lưu và nạp cấu hình theo hồ sơ được đặt tên trong bộ nhớ cục bộ.",
            },
            {
                id = "DAILY_PLAN",
                title = "DAILY PLAN",
                icon = "[Dy]",
                desc = "Kế hoạch phiên với danh sách mục tiêu cục bộ và thanh tiến độ.",
            },
            {
                id = "SESSION_REPORT",
                title = "SESSION REPORT",
                icon = "[Sr]",
                desc = "Tạo báo cáo phiên tổng hợp (tab, module, bộ đếm) để sao chép.",
            },
            {
                id = "HELP_GUIDE",
                title = "HELP GUIDE",
                icon = "[Hg]",
                desc = "Hướng dẫn sử dụng và tìm kiếm chủ đề trợ giúp trong file.",
            },
            {
                id = "SEA_MAP",
                title = "SEA MAP",
                icon = "[Mp]",
                desc = "Tìm kiếm đảo, Boss và Nhiệm vụ theo Sea và từ khóa trên toàn bộ dữ liệu.",
            },
            {
                id = "RAID_GUIDE",
                title = "RAID GUIDE",
                icon = "[Rd]",
                desc = "Tra cứu điều kiện và phần thưởng Raid, sao chép chi tiết đã chọn.",
            },
            {
                id = "FISH_GUIDE",
                title = "FISH GUIDE",
                icon = "[Fs]",
                desc = "Tra cứu Cá và Cần câu theo độ hiếm, đánh dấu yêu thích cục bộ.",
            },
            {
                id = "TRIALS",
                title = "TRIALS",
                icon = "[Ti]",
                desc = "Chi tiết thử thách tiến hóa chủng tộc V4 và nhiệm vụ liên quan.",
            },
            {
                id = "SWORDS",
                title = "SWORDS",
                icon = "[Sw]",
                desc = "Trung tâm kiếm: tra cứu vật rơi từ Boss trong file, checklist sưu tầm cục bộ.",
            },
            {
                id = "GUNS",
                title = "GUNS",
                icon = "[Gn]",
                desc = "Trung tâm súng: tra cứu từ dữ liệu trong file, checklist cục bộ (số liệu UNVERIFIED).",
            },
            {
                id = "FIGHTING",
                title = "FIGHTING",
                icon = "[Fs]",
                desc = "Trung tâm Fighting Style: tên phong cách + tracker cục bộ (yêu cầu DATA NOT VERIFIED).",
            },
            {
                id = "ACCESSORIES",
                title = "ACCESSORIES",
                icon = "[Ac]",
                desc = "Trung tâm phụ kiện từ vật rơi trong file, checklist cục bộ (hiệu ứng UNVERIFIED).",
            },
            { id = "MATERIALS", title = "MATERIALS", icon = "[Mt]", desc = "Trung tâm nguyên liệu từ yêu cầu Cần câu/Raid/Boss trong file." },
            {
                id = "SHOP",
                title = "SHOP",
                icon = "[$]",
                desc = "Thông tin Shop/Dealer: đếm theo rarity trong file, giá/stock thật DATA NOT VERIFIED.",
            },
            {
                id = "MASTERY",
                title = "MASTERY",
                icon = "[M*]",
                desc = "Tracker mastery cục bộ Fruit/Sword/Gun/Melee/Fighting cho từng mục đã chọn.",
            },
            {
                id = "INVENTORY",
                title = "INVENTORY",
                icon = "[Inv]",
                desc = "Tổng hợp sưu tầm Fruit/Fish/Sword/Gun/Accessory/Material/Fighting + thống kê.",
            },
            {
                id = "KEYS",
                title = "KEYS",
                icon = "[Key]",
                desc = "Xác thực key HL TEAM qua Liminal Server, HWID cá nhân, heartbeat phiên.",
            },
            {
                id = "ROUTE_PLANNER",
                title = "ROUTE PLANNER",
                icon = "[Rt]",
                desc = "Lập lộ trình đảo/Boss theo khoảng cấp độ từ dữ liệu trong file.",
            },
            {
                id = "TRADE_JOURNAL",
                title = "TRADE JOURNAL",
                icon = "[Tj]",
                desc = "Nhật ký giao dịch của bạn: ghi lại đã đưa/nhận gì, lưu cục bộ.",
            },
            {
                id = "SPAWN_TIMERS",
                title = "SPAWN TIMERS",
                icon = "[St]",
                desc = "Bộ đếm thời gian tự đặt để theo dõi spawn (respawn thật: DATA NOT VERIFIED).",
            },
            {
                id = "BUILD_PLANNER",
                title = "BUILD PLANNER",
                icon = "[Bp]",
                desc = "Lưu nhiều bản build điểm Melee/Defense/Sword/Gun/Fruit theo trái đã chọn.",
            },
            {
                id = "SETTINGS",
                title = "SETTINGS",
                icon = "[=]",
                desc = "Giao diện 6 chủ đề (NIGHTFALL mặc định), Tỷ lệ UI, Phím tắt & Quản lý cấu hình JSON.",
            },
            { id = "CREDITS", title = "CREDITS", icon = "[i]", desc = "Thông tin bản quyền HL TEAM, nhật ký phiên bản & tài liệu." },
            { id = "DEBUG", title = "DEBUG", icon = "[!]", desc = "Chẩn đoán kết nối, Xuất log, Trạng thái & Nút PANIC độc lập." },
        },

        -- 10 nhóm sidebar kiểu menu mẫu: mỗi nhóm chứa các tab con ở trên, bao phủ đủ 40 tab không trùng
        TAB_GROUPS = {
            { id = "HOME", title = "Trang Chủ / Home", icon = "[*]", tabs = { "MAIN", "PLAYER", "SESSION_REPORT", "HELP_GUIDE", "CREDITS" } },
            {
                id = "FARM_LEVEL",
                title = "Farm & Level",
                icon = "[F]",
                tabs = { "FARM", "LEVEL_GUIDE", "QUEST", "AUTO_PRACTICE", "DAILY_PLAN", "ROUTE_PLANNER" },
            },
            { id = "PVP_BOSS", title = "PvP & Boss", icon = "[X]", tabs = { "COMBAT", "PVP_TRAIN", "BOSS", "BOSS_TIMER", "FIGHTING", "SPAWN_TIMERS" } },
            { id = "TELEPORT_HUB", title = "Teleport Hub", icon = "[TP]", tabs = { "TELEPORT", "SEA1", "SEA2", "SEA3", "SEA_MAP", "SHOP" } },
            { id = "DEVIL_FRUITS", title = "Devil Fruits", icon = "[O]", tabs = { "FRUIT", "FRUIT_BUILD", "TRADE_CALC", "TRADE_JOURNAL" } },
            { id = "SEA_EVENTS_G", title = "Sea Events", icon = "[S]", tabs = { "SEA_EVENTS", "SEA_BEAST", "SECRETS", "ENDGAME" } },
            { id = "RAID_DUNGEON", title = "Raid & Dungeon", icon = "[R]", tabs = { "RAID", "RAID_GUIDE", "RACE", "TRIALS" } },
            {
                id = "STATS",
                title = "Kho đồ, Mastery & Stats",
                icon = "[#]",
                tabs = {
                    "FISHING",
                    "FISH_GUIDE",
                    "CRAFT_VIEW",
                    "COLLECTION",
                    "SWORDS",
                    "GUNS",
                    "ACCESSORIES",
                    "MATERIALS",
                    "MASTERY",
                    "INVENTORY",
                    "BUILD_PLANNER",
                },
            },
            { id = "VISUAL_CONSOLE", title = "Console & Visual", icon = "[V]", tabs = { "MISC", "LOG_VIEWER", "SOUND_BOARD" } },
            { id = "SETTINGS_GROUP", title = "Settings / Keybind", icon = "[=]", tabs = { "SETTINGS", "KEYS", "DEBUG", "PROFILE" } },
        },

        _status = "NOT_STARTED",
    }

    function Constants.init()
        Constants._status = "IMPLEMENTED"
        return true
    end

    function Constants.stop()
        Constants._status = "STOPPED"
        return true
    end

    function Constants.destroy()
        Constants._status = "DESTROYED"
        return true
    end

    function Constants.getStatus()
        return { name = Constants.Name, status = Constants._status }
    end

    registerModule("Constants", Constants)
end

-- ============================================================================
-- 04. CONFIG (Default Configuration & Validation Schema)
-- ============================================================================
do
    local Config = {
        Name = "Config",
        FileName = "HL_TEAM_BF_ULTIMATE_v4.json",
        _status = "NOT_STARTED",
    }

    function Config.getDefaults()
        return {
            SchemaVersion = 4,
            AppVersion = "4.6.0",
            Theme = "NIGHTFALL",
            UIScale = 1.0,
            AnimationSpeed = 1.0,
            ReducedMotion = false,
            ReducedPerformance = false,
            ReducedParticles = false,
            ScreenshotLayout = false,
            NotificationDuration = 3.5,
            NotificationsEnabled = true,
            SoundEnabled = true,
            SoundVolume = 0.45,
            Transparency = 0.06,
            ToggleKey = "RightShift",
            PanicKey = "End",
            DebugMode = false,
            AutoSave = true,
            SaveOnPanic = true,
            SkipIntro = false,
            WalkSpeedLocal = 16,
            JumpPowerLocal = 50,
            JumpHeightLocal = 7.2,
            CameraFOVLocal = 70,
            FavoriteFruits = {},
            CollectedFruits = {},
            FavoriteBosses = {},
            FavoriteQuests = {},
            FavoriteFish = {},
            CollectedFish = {},
            SavedWaypoints = {},
            RaceProgress = { CurrentRace = "Human", CurrentStage = "V1" },
            StatsCounters = {
                Sessions = 1,
                PracticeKills = 0,
                PracticeFishCaught = 0,
                PracticeRaidsCleared = 0,
                DummyHits = 0,
                DummyDamage = 0,
            },
            ExtraTabsConfig = {},
            TwoColumnLayout = true,
            SidebarCollapsed = false,
            WindowMaximized = false,
            Language = "VI",
            RGBAccent = true,
            KeyVerificationEnabled = true,
            KeyServerBaseURL = "https://liminal-key.gojosatoru0184847.workers.dev",
            KeyValue = "",
            KeyClientSignKey = "",
        }
    end

    function Config.getSchema()
        return {
            SchemaVersion = { type = "number", min = 1, max = 100 },
            AppVersion = { type = "string" },
            Theme = { type = "string", enum = { NIGHTFALL = true, BLOODLINE = true, DARK = true, PURPLE = true, CYBER = true, SOLAR = true } },
            UIScale = { type = "number", min = 0.65, max = 1.35 },
            AnimationSpeed = { type = "number", min = 0.25, max = 2.5 },
            ReducedMotion = { type = "boolean" },
            ReducedPerformance = { type = "boolean" },
            ReducedParticles = { type = "boolean" },
            ScreenshotLayout = { type = "boolean" },
            NotificationDuration = { type = "number", min = 1.0, max = 10.0 },
            NotificationsEnabled = { type = "boolean" },
            SoundEnabled = { type = "boolean" },
            SoundVolume = { type = "number", min = 0.0, max = 1.0 },
            Transparency = { type = "number", min = 0.0, max = 0.6 },
            ToggleKey = { type = "string" },
            PanicKey = { type = "string" },
            DebugMode = { type = "boolean" },
            AutoSave = { type = "boolean" },
            SaveOnPanic = { type = "boolean" },
            SkipIntro = { type = "boolean" },
            WalkSpeedLocal = { type = "number", min = 8, max = 120 },
            JumpPowerLocal = { type = "number", min = 20, max = 200 },
            JumpHeightLocal = { type = "number", min = 2, max = 60 },
            CameraFOVLocal = { type = "number", min = 40, max = 120 },
            FavoriteFruits = { type = "table" },
            CollectedFruits = { type = "table" },
            FavoriteBosses = { type = "table" },
            FavoriteQuests = { type = "table" },
            FavoriteFish = { type = "table" },
            CollectedFish = { type = "table" },
            SavedWaypoints = { type = "table" },
            RaceProgress = { type = "table" },
            StatsCounters = { type = "table" },
            ExtraTabsConfig = { type = "table" },
            TwoColumnLayout = { type = "boolean" },
            SidebarCollapsed = { type = "boolean" },
            WindowMaximized = { type = "boolean" },
            Language = { type = "string", enum = { VI = true, EN = true } },
            RGBAccent = { type = "boolean" },
            KeyVerificationEnabled = { type = "boolean" },
            KeyServerBaseURL = { type = "string" },
            KeyValue = { type = "string" },
            KeyClientSignKey = { type = "string" },
        }
    end

    function Config.init()
        Config._status = "IMPLEMENTED"
        return true
    end

    function Config.stop()
        Config._status = "STOPPED"
        return true
    end

    function Config.destroy()
        Config._status = "DESTROYED"
        return true
    end

    function Config.getStatus()
        return { name = Config.Name, status = Config._status, file = Config.FileName }
    end

    registerModule("Config", Config)
end

-- ============================================================================
-- 05. MATH HELPER
-- ============================================================================
do
    local MathHelper = {
        Name = "MathHelper",
        _status = "NOT_STARTED",
    }

    function MathHelper.clamp(val, minVal, maxVal)
        if val < minVal then
            return minVal
        end
        if val > maxVal then
            return maxVal
        end
        return val
    end

    function MathHelper.lerp(a, b, t)
        return a + (b - a) * t
    end

    function MathHelper.round(val, decimals)
        local mult = 10 ^ (decimals or 0)
        return math.floor(val * mult + 0.5) / mult
    end

    function MathHelper.remap(val, inMin, inMax, outMin, outMax)
        if inMax == inMin then
            return outMin
        end
        local ratio = (val - inMin) / (inMax - inMin)
        return outMin + (outMax - outMin) * ratio
    end

    function MathHelper.smoothStep(t)
        local x = MathHelper.clamp(t, 0, 1)
        return x * x * (3 - 2 * x)
    end

    function MathHelper.distance3D(a, b)
        if a == nil or b == nil then
            return 0
        end
        local dx = (a.X or 0) - (b.X or 0)
        local dy = (a.Y or 0) - (b.Y or 0)
        local dz = (a.Z or 0) - (b.Z or 0)
        return math.sqrt(dx * dx + dy * dy + dz * dz)
    end

    function MathHelper.distance2D(a, b)
        if a == nil or b == nil then
            return 0
        end
        local dx = (a.X or 0) - (b.X or 0)
        local dy = (a.Y or 0) - (b.Y or 0)
        return math.sqrt(dx * dx + dy * dy)
    end

    function MathHelper.formatNumber(n)
        local num = tonumber(n)
        if num == nil then
            return "0"
        end
        local sign = ""
        if num < 0 then
            sign = "-"
            num = -num
        end
        local intPart = tostring(math.floor(num))
        local formatted = string.gsub(intPart, "(%d)(%d%d%d)$", "%1,%2")
        while true do
            local nextFmt, count = string.gsub(formatted, "(%d)(%d%d%d),", "%1,%2,")
            formatted = nextFmt
            if count == 0 then
                break
            end
        end
        return sign .. formatted
    end

    function MathHelper.hsvToRGB(h, s, v)
        local i = math.floor(h * 6)
        local f = h * 6 - i
        local p = v * (1 - s)
        local q = v * (1 - f * s)
        local t = v * (1 - (1 - f) * s)
        local m = i % 6
        local r, g, b = v, t, p
        if m == 1 then
            r, g, b = q, v, p
        elseif m == 2 then
            r, g, b = p, v, t
        elseif m == 3 then
            r, g, b = p, q, v
        elseif m == 4 then
            r, g, b = t, p, v
        elseif m == 5 then
            r, g, b = v, p, q
        end
        return math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5)
    end

    function MathHelper.rgbToHex(r, g, b)
        return string.format(
            "#%02X%02X%02X",
            MathHelper.clamp(math.floor(r), 0, 255),
            MathHelper.clamp(math.floor(g), 0, 255),
            MathHelper.clamp(math.floor(b), 0, 255)
        )
    end

    function MathHelper.init()
        MathHelper._status = "IMPLEMENTED"
        return true
    end

    function MathHelper.stop()
        MathHelper._status = "STOPPED"
        return true
    end

    function MathHelper.destroy()
        MathHelper._status = "DESTROYED"
        return true
    end

    function MathHelper.getStatus()
        return { name = MathHelper.Name, status = MathHelper._status }
    end

    registerModule("MathHelper", MathHelper)
end

-- ============================================================================
-- 06. STRING HELPER
-- ============================================================================
do
    local StringHelper = {
        Name = "StringHelper",
        _status = "NOT_STARTED",
    }

    function StringHelper.trim(str)
        if type(str) ~= "string" then
            return ""
        end
        return (string.gsub(str, "^%s*(.-)%s*$", "%1"))
    end

    function StringHelper.split(str, sep)
        local result = {}
        if type(str) ~= "string" then
            return result
        end
        local delimiter = sep or ","
        if delimiter == "" then
            for i = 1, #str do
                result[#result + 1] = string.sub(str, i, i)
            end
            return result
        end
        local startIdx = 1
        while true do
            local foundIdx, endIdx = string.find(str, delimiter, startIdx, true)
            if not foundIdx then
                result[#result + 1] = string.sub(str, startIdx)
                break
            end
            result[#result + 1] = string.sub(str, startIdx, foundIdx - 1)
            startIdx = endIdx + 1
        end
        return result
    end

    function StringHelper.containsIgnoreCase(haystack, needle)
        if type(haystack) ~= "string" or type(needle) ~= "string" then
            return false
        end
        if needle == "" then
            return true
        end
        return string.find(string.lower(haystack), string.lower(needle), 1, true) ~= nil
    end

    function StringHelper.startsWith(str, prefix)
        if type(str) ~= "string" or type(prefix) ~= "string" then
            return false
        end
        return string.sub(str, 1, #prefix) == prefix
    end

    function StringHelper.sanitizeKey(str)
        if type(str) ~= "string" then
            return "invalid_key"
        end
        local cleaned = string.gsub(StringHelper.trim(str), "[^%w_%-%.]", "_")
        if cleaned == "" then
            return "empty_key"
        end
        return cleaned
    end

    function StringHelper.truncate(str, maxLen)
        if type(str) ~= "string" then
            return ""
        end
        local limit = maxLen or 64
        if #str <= limit then
            return str
        end
        if limit <= 3 then
            return string.sub(str, 1, limit)
        end
        return string.sub(str, 1, limit - 3) .. "..."
    end

    function StringHelper.escapeJson(str)
        local s = tostring(str or "")
        s = string.gsub(s, "\\", "\\\\")
        s = string.gsub(s, '"', '\\"')
        s = string.gsub(s, "\b", "\\b")
        s = string.gsub(s, "\f", "\\f")
        s = string.gsub(s, "\n", "\\n")
        s = string.gsub(s, "\r", "\\r")
        s = string.gsub(s, "\t", "\\t")
        s = string.gsub(s, "[%z\1-\31]", function(c)
            return string.format("\\u%04x", string.byte(c))
        end)
        return s
    end

    function StringHelper.formatBytes(bytes)
        local b = tonumber(bytes) or 0
        if b < 1024 then
            return tostring(math.floor(b)) .. " B"
        elseif b < 1024 * 1024 then
            return string.format("%.1f KB", b / 1024)
        end
        return string.format("%.2f MB", b / (1024 * 1024))
    end

    function StringHelper.init()
        StringHelper._status = "IMPLEMENTED"
        return true
    end

    function StringHelper.stop()
        StringHelper._status = "STOPPED"
        return true
    end

    function StringHelper.destroy()
        StringHelper._status = "DESTROYED"
        return true
    end

    function StringHelper.getStatus()
        return { name = StringHelper.Name, status = StringHelper._status }
    end

    registerModule("StringHelper", StringHelper)
end

-- ============================================================================
-- 07. TABLE HELPER
-- ============================================================================
do
    local TableHelper = {
        Name = "TableHelper",
        _status = "NOT_STARTED",
    }

    function TableHelper.deepCopy(orig, seen)
        if type(orig) ~= "table" then
            return orig
        end
        local tracker = seen or {}
        if tracker[orig] ~= nil then
            return tracker[orig]
        end
        local copy = {}
        tracker[orig] = copy
        for k, v in pairs(orig) do
            copy[TableHelper.deepCopy(k, tracker)] = TableHelper.deepCopy(v, tracker)
        end
        return copy
    end

    function TableHelper.mergeDefaults(target, defaults)
        local out = TableHelper.deepCopy(defaults)
        if type(target) ~= "table" then
            return out
        end
        for k, v in pairs(target) do
            if type(v) == "table" and type(out[k]) == "table" and not TableHelper.isArray(v) and not TableHelper.isArray(out[k]) then
                out[k] = TableHelper.mergeDefaults(v, out[k])
            else
                out[k] = TableHelper.deepCopy(v)
            end
        end
        return out
    end

    function TableHelper.isArray(tbl)
        if type(tbl) ~= "table" then
            return false
        end
        local maxIdx = 0
        local count = 0
        for k, _ in pairs(tbl) do
            if type(k) ~= "number" or k < 1 or math.floor(k) ~= k then
                return false
            end
            count = count + 1
            if k > maxIdx then
                maxIdx = k
            end
        end
        return maxIdx == count
    end

    function TableHelper.keys(tbl)
        local list = {}
        if type(tbl) ~= "table" then
            return list
        end
        for k, _ in pairs(tbl) do
            list[#list + 1] = k
        end
        return list
    end

    function TableHelper.values(tbl)
        local list = {}
        if type(tbl) ~= "table" then
            return list
        end
        for _, v in pairs(tbl) do
            list[#list + 1] = v
        end
        return list
    end

    function TableHelper.count(tbl)
        if type(tbl) ~= "table" then
            return 0
        end
        local n = 0
        for _ in pairs(tbl) do
            n = n + 1
        end
        return n
    end

    function TableHelper.filter(list, predicate)
        local out = {}
        if type(list) ~= "table" or type(predicate) ~= "function" then
            return out
        end
        for i = 1, #list do
            if predicate(list[i], i) then
                out[#out + 1] = list[i]
            end
        end
        return out
    end

    function TableHelper.find(list, predicate)
        if type(list) ~= "table" or type(predicate) ~= "function" then
            return nil, nil
        end
        for i = 1, #list do
            if predicate(list[i], i) then
                return list[i], i
            end
        end
        return nil, nil
    end

    function TableHelper.shallowEqual(a, b)
        if a == b then
            return true
        end
        if type(a) ~= "table" or type(b) ~= "table" then
            return false
        end
        for k, v in pairs(a) do
            if b[k] ~= v then
                return false
            end
        end
        for k, v in pairs(b) do
            if a[k] ~= v then
                return false
            end
        end
        return true
    end

    function TableHelper.init()
        TableHelper._status = "IMPLEMENTED"
        return true
    end

    function TableHelper.stop()
        TableHelper._status = "STOPPED"
        return true
    end

    function TableHelper.destroy()
        TableHelper._status = "DESTROYED"
        return true
    end

    function TableHelper.getStatus()
        return { name = TableHelper.Name, status = TableHelper._status }
    end

    registerModule("TableHelper", TableHelper)
end

-- ============================================================================
-- 08. TIME HELPER
-- ============================================================================
do
    local TimeHelper = {
        Name = "TimeHelper",
        _status = "NOT_STARTED",
    }

    function TimeHelper.clock()
        return os.clock()
    end

    function TimeHelper.unix()
        return os.time()
    end

    -- Định dạng chuẩn HH:MM:SS bắt buộc theo PART 28
    function TimeHelper.formatClock(unixSec)
        local t = unixSec or os.time()
        local ok, formatted = pcall(os.date, "%H:%M:%S", t)
        if ok and type(formatted) == "string" then
            return formatted
        end
        local secs = math.floor(os.clock()) % 86400
        local hh = math.floor(secs / 3600)
        local mm = math.floor((secs % 3600) / 60)
        local ss = secs % 60
        return string.format("%02d:%02d:%02d", hh, mm, ss)
    end

    function TimeHelper.formatDuration(seconds)
        local s = math.max(0, math.floor(seconds or 0))
        local hh = math.floor(s / 3600)
        local mm = math.floor((s % 3600) / 60)
        local ss = s % 60
        if hh > 0 then
            return string.format("%02d:%02d:%02d", hh, mm, ss)
        end
        return string.format("%02d:%02d", mm, ss)
    end

    function TimeHelper.getUptime()
        return math.max(0, os.clock() - (HL.Runtime.BootTime or 0))
    end

    function TimeHelper.init()
        TimeHelper._status = "IMPLEMENTED"
        return true
    end

    function TimeHelper.stop()
        TimeHelper._status = "STOPPED"
        return true
    end

    function TimeHelper.destroy()
        TimeHelper._status = "DESTROYED"
        return true
    end

    function TimeHelper.getStatus()
        return { name = TimeHelper.Name, status = TimeHelper._status, uptime = TimeHelper.getUptime() }
    end

    registerModule("TimeHelper", TimeHelper)
end

-- ============================================================================
-- 09. LOGGER
-- ============================================================================
do
    local Logger = {
        Name = "Logger",
        _entries = {},
        _listeners = {},
        _nextId = 1,
        _counts = { INFO = 0, WARN = 0, ERROR = 0, DEBUG = 0 },
        _debugEnabled = false,
        _status = "NOT_STARTED",
    }

    function Logger.setDebugEnabled(enabled)
        Logger._debugEnabled = (enabled == true)
    end

    local function appendEntry(level, moduleName, message, context)
        if level == "DEBUG" and not Logger._debugEnabled then
            -- Vẫn đếm hoặc bỏ qua tùy cài đặt, nhưng không làm ngập bộ đệm nếu debug tắt
            return nil
        end
        local entry = {
            id = Logger._nextId,
            level = level,
            module = tostring(moduleName or "Core"),
            message = tostring(message or ""),
            context = context and tostring(context) or nil,
            timestamp = HL.TimeHelper.formatClock(),
        }
        Logger._nextId = Logger._nextId + 1
        Logger._counts[level] = (Logger._counts[level] or 0) + 1
        Logger._entries[#Logger._entries + 1] = entry

        local maxEntries = (HL.Constants and HL.Constants.MAX_LOG_ENTRIES) or 500
        while #Logger._entries > maxEntries do
            table.remove(Logger._entries, 1)
        end

        for i = 1, #Logger._listeners do
            local listener = Logger._listeners[i]
            if listener and listener.active and type(listener.fn) == "function" then
                pcall(listener.fn, entry)
            end
        end
        return entry
    end

    function Logger.INFO(moduleName, message, context)
        return appendEntry("INFO", moduleName, message, context)
    end

    function Logger.WARN(moduleName, message, context)
        return appendEntry("WARN", moduleName, message, context)
    end

    function Logger.ERROR(moduleName, message, context)
        return appendEntry("ERROR", moduleName, message, context)
    end

    function Logger.DEBUG(moduleName, message, context)
        return appendEntry("DEBUG", moduleName, message, context)
    end

    function Logger.subscribe(fn)
        local sub = { active = true, fn = fn }
        Logger._listeners[#Logger._listeners + 1] = sub
        return function()
            sub.active = false
        end
    end

    function Logger.getEntries(filterLevel)
        local out = {}
        for i = 1, #Logger._entries do
            local e = Logger._entries[i]
            if filterLevel == nil or filterLevel == "ALL" or e.level == filterLevel then
                out[#out + 1] = e
            end
        end
        return out
    end

    function Logger.getCounts()
        return {
            INFO = Logger._counts.INFO or 0,
            WARN = Logger._counts.WARN or 0,
            ERROR = Logger._counts.ERROR or 0,
            DEBUG = Logger._counts.DEBUG or 0,
            TotalStored = #Logger._entries,
        }
    end

    function Logger.exportLogs()
        local lines = {}
        for i = 1, #Logger._entries do
            local e = Logger._entries[i]
            local line = string.format("[%s] [%s] [%s] %s", e.timestamp, e.level, e.module, e.message)
            if e.context then
                line = line .. " | ctx=" .. e.context
            end
            lines[#lines + 1] = line
        end
        return table.concat(lines, "\n")
    end

    function Logger.clearLogs()
        Logger._entries = {}
        Logger._counts = { INFO = 0, WARN = 0, ERROR = 0, DEBUG = 0 }
        return true
    end

    function Logger.init()
        Logger._status = "IMPLEMENTED"
        Logger.INFO("Logger", "Hệ thống ghi nhật ký HL TEAM sẵn sàng")
        return true
    end

    function Logger.stop()
        Logger._status = "STOPPED"
        return true
    end

    function Logger.destroy()
        Logger._listeners = {}
        Logger._status = "DESTROYED"
        return true
    end

    function Logger.getStatus()
        return { name = Logger.Name, status = Logger._status, counts = Logger.getCounts() }
    end

    registerModule("Logger", Logger)
end

-- ============================================================================
-- 10. ERROR HANDLER
-- ============================================================================
do
    local ErrorHandler = {
        Name = "ErrorHandler",
        _history = {},
        _maxHistory = 100,
        _totalErrors = 0,
        _status = "NOT_STARTED",
    }

    -- Ghi nhận mọi lỗi đầy đủ: Module, Function, Error, Timestamp, Context (không nuốt lỗi)
    function ErrorHandler.capture(moduleName, fnName, err, context)
        local record = {
            Module = tostring(moduleName or "Unknown"),
            Function = tostring(fnName or "unknown"),
            Error = tostring(err or "Unknown error"),
            Timestamp = HL.TimeHelper.formatClock(),
            Context = tostring(context or "N/A"),
        }
        ErrorHandler._totalErrors = ErrorHandler._totalErrors + 1
        ErrorHandler._history[#ErrorHandler._history + 1] = record
        while #ErrorHandler._history > ErrorHandler._maxHistory do
            table.remove(ErrorHandler._history, 1)
        end

        local msg = string.format("%s(): %s", record.Function, record.Error)
        HL.Logger.ERROR(record.Module, msg, record.Context)
        return record
    end

    -- Thực thi an toàn có báo cáo lỗi chi tiết thay vì pcall che lỗi im lặng
    function ErrorHandler.safeCall(moduleName, fnName, fn, context, ...)
        if type(fn) ~= "function" then
            ErrorHandler.capture(moduleName, fnName, "Hàm gọi không hợp lệ (" .. type(fn) .. ")", context)
            return false, "Invalid function"
        end
        local args = { ... }
        local ok, res1, res2, res3 = pcall(function()
            return fn(unpackFn(args))
        end)
        if not ok then
            ErrorHandler.capture(moduleName, fnName, res1, context)
            return false, res1
        end
        return true, res1, res2, res3
    end

    function ErrorHandler.getHistory()
        local out = {}
        for i = 1, #ErrorHandler._history do
            out[i] = ErrorHandler._history[i]
        end
        return out
    end

    function ErrorHandler.getErrorCount()
        return ErrorHandler._totalErrors
    end

    function ErrorHandler.clear()
        ErrorHandler._history = {}
        ErrorHandler._totalErrors = 0
        return true
    end

    function ErrorHandler.init()
        ErrorHandler._status = "IMPLEMENTED"
        return true
    end

    function ErrorHandler.stop()
        ErrorHandler._status = "STOPPED"
        return true
    end

    function ErrorHandler.destroy()
        ErrorHandler._status = "DESTROYED"
        return true
    end

    function ErrorHandler.getStatus()
        return {
            name = ErrorHandler.Name,
            status = ErrorHandler._status,
            errorCount = ErrorHandler._totalErrors,
        }
    end

    registerModule("ErrorHandler", ErrorHandler)
end

-- ============================================================================
-- 11. CONNECTION MANAGER
-- ============================================================================
do
    local ConnectionManager = {
        Name = "ConnectionManager",
        _connections = {},
        _nextId = 1,
        _status = "NOT_STARTED",
    }

    -- Tạo kết nối được quản lý với ID duy nhất, owner, thời điểm tạo và trạng thái active
    function ConnectionManager.connect(owner, target, callback)
        if type(callback) ~= "function" then
            HL.ErrorHandler.capture("ConnectionManager", "connect", "Callback không phải hàm", tostring(owner))
            return nil
        end

        local id = "CONN_" .. tostring(ConnectionManager._nextId)
        ConnectionManager._nextId = ConnectionManager._nextId + 1
        local ownerName = tostring(owner or "Unknown")
        local rawConn = nil
        local active = true

        local wrappedCb = function(...)
            if not active then
                return
            end
            local args = { ... }
            HL.ErrorHandler.safeCall(ownerName, "SignalCallback:" .. id, function()
                callback(unpackFn(args))
            end, "ManagedConnection")
        end

        if target ~= nil then
            local okConn, res = pcall(function()
                if type(target) == "table" or type(target) == "userdata" then
                    if target.Connect then
                        return target:Connect(wrappedCb)
                    end
                elseif type(target) == "function" then
                    return target(wrappedCb)
                end
                return nil
            end)
            if okConn then
                rawConn = res
            else
                HL.ErrorHandler.capture("ConnectionManager", "connect", tostring(res), ownerName)
                return nil
            end
        end

        local record = {
            id = id,
            owner = ownerName,
            creationTime = HL.TimeHelper.formatClock(),
            createdClock = HL.TimeHelper.clock(),
            active = true,
            rawConn = rawConn,
            disconnectCallback = function()
                if not active then
                    return false
                end
                active = false
                if rawConn ~= nil then
                    pcall(function()
                        if type(rawConn) == "function" then
                            rawConn()
                        elseif rawConn.Disconnect then
                            rawConn:Disconnect()
                        elseif rawConn.disconnect then
                            rawConn:disconnect()
                        end
                    end)
                end
                rawConn = nil
                return true
            end,
        }

        ConnectionManager._connections[id] = record
        return id, record
    end

    function ConnectionManager.disconnect(id)
        local rec = ConnectionManager._connections[id]
        if rec == nil then
            return false
        end
        local ok, err = pcall(function()
            if rec.active and type(rec.disconnectCallback) == "function" then
                rec.disconnectCallback()
            end
            rec.active = false
        end)
        ConnectionManager._connections[id] = nil
        if not ok then
            HL.ErrorHandler.capture("ConnectionManager", "disconnect", tostring(err), tostring(id))
            return false
        end
        return true
    end

    function ConnectionManager.disconnectByOwner(owner)
        local ownerName = tostring(owner or "")
        local removed = 0
        local ids = {}
        for id, rec in pairs(ConnectionManager._connections) do
            if rec.owner == ownerName then
                ids[#ids + 1] = id
            end
        end
        for i = 1, #ids do
            if ConnectionManager.disconnect(ids[i]) then
                removed = removed + 1
            end
        end
        return removed
    end

    function ConnectionManager.disconnectAll()
        local ids = {}
        for id, _ in pairs(ConnectionManager._connections) do
            ids[#ids + 1] = id
        end
        local removed = 0
        for i = 1, #ids do
            if ConnectionManager.disconnect(ids[i]) then
                removed = removed + 1
            end
        end
        return removed
    end

    function ConnectionManager.getActiveCount()
        local count = 0
        for _, rec in pairs(ConnectionManager._connections) do
            if rec.active then
                count = count + 1
            end
        end
        return count
    end

    function ConnectionManager.listActive()
        local out = {}
        for id, rec in pairs(ConnectionManager._connections) do
            if rec.active then
                out[#out + 1] = {
                    id = id,
                    owner = rec.owner,
                    creationTime = rec.creationTime,
                    active = rec.active,
                }
            end
        end
        return out
    end

    function ConnectionManager.init()
        ConnectionManager._status = "IMPLEMENTED"
        return true
    end

    function ConnectionManager.stop()
        ConnectionManager.disconnectAll()
        ConnectionManager._status = "STOPPED"
        return true
    end

    function ConnectionManager.destroy()
        ConnectionManager.disconnectAll()
        ConnectionManager._connections = {}
        ConnectionManager._status = "DESTROYED"
        return true
    end

    function ConnectionManager.getStatus()
        return {
            name = ConnectionManager.Name,
            status = ConnectionManager._status,
            activeCount = ConnectionManager.getActiveCount(),
        }
    end

    registerModule("ConnectionManager", ConnectionManager)
end

-- ============================================================================
-- 12. STATE MANAGER
-- ============================================================================
do
    local StateManager = {
        Name = "StateManager",
        _store = {},
        _defaults = {},
        _validators = {},
        _subscribers = {},
        _nextSubId = 1,
        _status = "NOT_STARTED",
    }

    function StateManager.has(key)
        return StateManager._store[key] ~= nil or StateManager._defaults[key] ~= nil
    end

    function StateManager.register(key, defaultValue, validator)
        if type(key) ~= "string" or key == "" then
            HL.ErrorHandler.capture("StateManager", "register", "Key trạng thái không hợp lệ", tostring(key))
            return false
        end
        if StateManager._defaults[key] ~= nil then
            HL.Logger.DEBUG("StateManager", "Bỏ qua đăng ký trùng key: " .. key)
            return true
        end
        StateManager._defaults[key] = HL.TableHelper.deepCopy(defaultValue)
        StateManager._store[key] = HL.TableHelper.deepCopy(defaultValue)
        if type(validator) == "function" then
            StateManager._validators[key] = validator
        end
        return true
    end

    function StateManager.get(key, fallback)
        if StateManager._store[key] ~= nil then
            return StateManager._store[key]
        end
        if StateManager._defaults[key] ~= nil then
            return StateManager._defaults[key]
        end
        return fallback
    end

    function StateManager.set(key, value, source, force)
        if type(key) ~= "string" or key == "" then
            HL.ErrorHandler.capture("StateManager", "set", "Key không hợp lệ", tostring(source))
            return false, "Invalid key"
        end
        local validator = StateManager._validators[key]
        if type(validator) == "function" then
            local okVal, valid, reason = pcall(validator, value)
            if not okVal or not valid then
                local errMsg = reason or tostring(valid) or "Validation failed"
                HL.ErrorHandler.capture("StateManager", "set:" .. key, errMsg, tostring(source))
                return false, errMsg
            end
        end

        local oldValue = StateManager._store[key]
        if not force and oldValue == value and type(value) ~= "table" then
            return true, nil
        end

        StateManager._store[key] = value
        if StateManager._defaults[key] == nil then
            StateManager._defaults[key] = HL.TableHelper.deepCopy(value)
        end

        local subs = StateManager._subscribers[key]
        if subs ~= nil then
            for i = 1, #subs do
                local sub = subs[i]
                if sub and sub.active and type(sub.callback) == "function" then
                    HL.ErrorHandler.safeCall(sub.owner, "StateListener:" .. key, function()
                        sub.callback(value, oldValue, source)
                    end, "StateManager")
                end
            end
        end
        return true, nil
    end

    function StateManager.subscribe(key, owner, callback)
        if type(key) ~= "string" or type(callback) ~= "function" then
            return nil
        end
        if StateManager._subscribers[key] == nil then
            StateManager._subscribers[key] = {}
        end
        local subId = "SUB_" .. tostring(StateManager._nextSubId)
        StateManager._nextSubId = StateManager._nextSubId + 1
        local entry = {
            id = subId,
            key = key,
            owner = tostring(owner or "Unknown"),
            callback = callback,
            active = true,
        }
        local list = StateManager._subscribers[key]
        list[#list + 1] = entry
        return subId
    end

    function StateManager.unsubscribe(subId)
        for _, list in pairs(StateManager._subscribers) do
            for i = #list, 1, -1 do
                if list[i].id == subId then
                    list[i].active = false
                    table.remove(list, i)
                    return true
                end
            end
        end
        return false
    end

    function StateManager.unsubscribeByOwner(owner)
        local ownerName = tostring(owner or "")
        local removed = 0
        for _, list in pairs(StateManager._subscribers) do
            for i = #list, 1, -1 do
                if list[i].owner == ownerName then
                    list[i].active = false
                    table.remove(list, i)
                    removed = removed + 1
                end
            end
        end
        return removed
    end

    function StateManager.resetKey(key)
        if StateManager._defaults[key] == nil then
            return false
        end
        return StateManager.set(key, HL.TableHelper.deepCopy(StateManager._defaults[key]), "ResetKey", true)
    end

    function StateManager.resetAll()
        for key, defVal in pairs(StateManager._defaults) do
            StateManager.set(key, HL.TableHelper.deepCopy(defVal), "ResetAll", true)
        end
        return true
    end

    function StateManager.dump()
        return HL.TableHelper.deepCopy(StateManager._store)
    end

    function StateManager.init()
        local defaults = HL.Config.getDefaults()
        local schema = HL.Config.getSchema()
        for k, v in pairs(defaults) do
            local rule = schema[k]
            local validator = nil
            if rule ~= nil then
                validator = function(val)
                    if type(val) ~= rule.type then
                        return false, "Sai kiểu dữ liệu cho " .. k .. " (cần " .. rule.type .. ")"
                    end
                    if rule.min ~= nil and val < rule.min then
                        return false, k .. " nhỏ hơn giới hạn tối thiểu " .. tostring(rule.min)
                    end
                    if rule.max ~= nil and val > rule.max then
                        return false, k .. " vượt giới hạn tối đa " .. tostring(rule.max)
                    end
                    if rule.enum ~= nil and not rule.enum[val] then
                        return false, k .. " không thuộc danh sách hợp lệ"
                    end
                    return true
                end
            end
            StateManager.register(k, v, validator)
        end
        -- Các state runtime không lưu file config
        StateManager.register("ActiveTab", "MAIN")
        StateManager.register("SearchQuery", "")
        StateManager.register("UIVisible", true)
        StateManager.register("UIMinimized", false)
        StateManager.register("SafeState", false)
        StateManager.register("IntroCompleted", false)
        StateManager.register("LocalFarmingActive", false)
        StateManager.register("LocalFishingActive", false)
        StateManager.register("LocalRaidSimActive", false)
        StateManager.register("LocalDummyActive", false)
        StateManager.register("MovementOverrideActive", false)

        StateManager._status = "IMPLEMENTED"
        return true
    end

    function StateManager.stop()
        StateManager._status = "STOPPED"
        return true
    end

    function StateManager.destroy()
        StateManager._subscribers = {}
        StateManager._status = "DESTROYED"
        return true
    end

    function StateManager.getStatus()
        return {
            name = StateManager.Name,
            status = StateManager._status,
            keyCount = HL.TableHelper.count(StateManager._store),
        }
    end

    registerModule("StateManager", StateManager)
end

-- ============================================================================
-- 13. CONFIG MANAGER (JSON Serialization, Validation & AutoSave 60s)
-- ============================================================================
do
    local ConfigManager = {
        Name = "ConfigManager",
        _memoryStorage = {},
        _lastSaveClock = 0,
        _lastStatusText = "Chưa lưu",
        _autoSaveLoop = nil,
        _status = "NOT_STARTED",
    }

    -- Bộ mã hóa JSON thuần Lua (RFC 8259) hỗ trợ chạy độc lập trên cả Lua 5.1/LuaJIT/Luau
    local function jsonEncodeValue(val, depth)
        if depth > 32 then
            error("JSON vượt quá độ sâu cho phép (32)")
        end
        local t = type(val)
        if val == nil then
            return "null"
        elseif t == "boolean" then
            return val and "true" or "false"
        elseif t == "number" then
            if val ~= val or val == math.huge or val == -math.huge then
                return "null"
            end
            return tostring(val)
        elseif t == "string" then
            return '"' .. HL.StringHelper.escapeJson(val) .. '"'
        elseif t == "table" then
            local isArr = HL.TableHelper.isArray(val)
            local parts = {}
            if isArr then
                for i = 1, #val do
                    parts[#parts + 1] = jsonEncodeValue(val[i], depth + 1)
                end
                return "[" .. table.concat(parts, ",") .. "]"
            else
                local sortedKeys = {}
                for k, _ in pairs(val) do
                    if type(k) == "string" or type(k) == "number" then
                        sortedKeys[#sortedKeys + 1] = k
                    end
                end
                table.sort(sortedKeys, function(a, b)
                    return tostring(a) < tostring(b)
                end)
                for i = 1, #sortedKeys do
                    local k = sortedKeys[i]
                    local keyStr = '"' .. HL.StringHelper.escapeJson(tostring(k)) .. '"'
                    parts[#parts + 1] = keyStr .. ":" .. jsonEncodeValue(val[k], depth + 1)
                end
                return "{" .. table.concat(parts, ",") .. "}"
            end
        end
        return "null"
    end

    function ConfigManager.jsonEncode(tbl)
        local ok, res = pcall(jsonEncodeValue, tbl, 0)
        if not ok then
            return nil, tostring(res)
        end
        return res, nil
    end

    -- Bộ giải mã JSON thuần Lua (không sử dụng trình biên dịch chuỗi động để đảm bảo an toàn tuyệt đối)
    function ConfigManager.jsonDecode(str)
        if type(str) ~= "string" then
            return nil, "Đầu vào JSON không phải chuỗi"
        end
        local len = #str
        local pos = 1

        local function skipWS()
            while pos <= len do
                local b = string.byte(str, pos)
                if b == 32 or b == 9 or b == 10 or b == 13 then
                    pos = pos + 1
                else
                    break
                end
            end
        end

        local parseValue
        local parseDepth = 0
        local MAX_PARSE_DEPTH = 64

        local function parseString()
            pos = pos + 1 -- bỏ qua dấu "
            local buf = {}
            while pos <= len do
                local ch = string.sub(str, pos, pos)
                if ch == '"' then
                    pos = pos + 1
                    return table.concat(buf)
                elseif ch == "\\" then
                    pos = pos + 1
                    if pos > len then
                        error("Chuỗi JSON kết thúc đột ngột")
                    end
                    local esc = string.sub(str, pos, pos)
                    pos = pos + 1
                    if esc == '"' or esc == "\\" or esc == "/" then
                        buf[#buf + 1] = esc
                    elseif esc == "b" then
                        buf[#buf + 1] = "\b"
                    elseif esc == "f" then
                        buf[#buf + 1] = "\f"
                    elseif esc == "n" then
                        buf[#buf + 1] = "\n"
                    elseif esc == "r" then
                        buf[#buf + 1] = "\r"
                    elseif esc == "t" then
                        buf[#buf + 1] = "\t"
                    elseif esc == "u" then
                        local hex = string.sub(str, pos, pos + 3)
                        if #hex < 4 then
                            error("Mã \\u không hợp lệ tại vị trí " .. tostring(pos))
                        end
                        local code = tonumber(hex, 16)
                        if not code then
                            error("Hex \\u không hợp lệ tại vị trí " .. tostring(pos))
                        end
                        pos = pos + 4
                        if code < 128 then
                            buf[#buf + 1] = string.char(code)
                        else
                            buf[#buf + 1] = "?"
                        end
                    else
                        error("Ký tự escape không hợp lệ: \\" .. esc)
                    end
                else
                    buf[#buf + 1] = ch
                    pos = pos + 1
                end
            end
            error("Thiếu dấu ngoặc kép đóng chuỗi JSON")
        end

        local function parseNumber()
            local startPos = pos
            if string.sub(str, pos, pos) == "-" then
                pos = pos + 1
            end
            while pos <= len and string.match(string.sub(str, pos, pos), "%d") do
                pos = pos + 1
            end
            if string.sub(str, pos, pos) == "." then
                pos = pos + 1
                while pos <= len and string.match(string.sub(str, pos, pos), "%d") do
                    pos = pos + 1
                end
            end
            local expChar = string.sub(str, pos, pos)
            if expChar == "e" or expChar == "E" then
                pos = pos + 1
                local signChar = string.sub(str, pos, pos)
                if signChar == "+" or signChar == "-" then
                    pos = pos + 1
                end
                while pos <= len and string.match(string.sub(str, pos, pos), "%d") do
                    pos = pos + 1
                end
            end
            local numStr = string.sub(str, startPos, pos - 1)
            local num = tonumber(numStr)
            if num == nil then
                error("Số JSON không hợp lệ: " .. numStr)
            end
            return num
        end

        local function parseArray()
            pos = pos + 1 -- bỏ qua [
            local arr = {}
            skipWS()
            if string.sub(str, pos, pos) == "]" then
                pos = pos + 1
                return arr
            end
            while true do
                skipWS()
                arr[#arr + 1] = parseValue()
                skipWS()
                local nextCh = string.sub(str, pos, pos)
                if nextCh == "]" then
                    pos = pos + 1
                    return arr
                elseif nextCh == "," then
                    pos = pos + 1
                else
                    error("Kỳ vọng ',' hoặc ']' trong mảng JSON tại vị trí " .. tostring(pos))
                end
            end
        end

        local function parseObject()
            pos = pos + 1 -- bỏ qua {
            local obj = {}
            skipWS()
            if string.sub(str, pos, pos) == "}" then
                pos = pos + 1
                return obj
            end
            while true do
                skipWS()
                if string.sub(str, pos, pos) ~= '"' then
                    error("Kỳ vọng key dạng chuỗi trong JSON tại vị trí " .. tostring(pos))
                end
                local k = parseString()
                skipWS()
                if string.sub(str, pos, pos) ~= ":" then
                    error("Kỳ vọng ':' sau key JSON tại vị trí " .. tostring(pos))
                end
                pos = pos + 1
                skipWS()
                obj[k] = parseValue()
                skipWS()
                local nextCh = string.sub(str, pos, pos)
                if nextCh == "}" then
                    pos = pos + 1
                    return obj
                elseif nextCh == "," then
                    pos = pos + 1
                else
                    error("Kỳ vọng ',' hoặc '}' trong object JSON tại vị trí " .. tostring(pos))
                end
            end
        end

        parseValue = function()
            skipWS()
            if pos > len then
                error("JSON kết thúc sớm")
            end
            local ch = string.sub(str, pos, pos)
            if ch == '"' then
                return parseString()
            elseif ch == "{" then
                parseDepth = parseDepth + 1
                if parseDepth > MAX_PARSE_DEPTH then
                    error("JSON lồng quá sâu (tối đa " .. tostring(MAX_PARSE_DEPTH) .. " cấp)")
                end
                local resObj = parseObject()
                parseDepth = parseDepth - 1
                return resObj
            elseif ch == "[" then
                parseDepth = parseDepth + 1
                if parseDepth > MAX_PARSE_DEPTH then
                    error("JSON lồng quá sâu (tối đa " .. tostring(MAX_PARSE_DEPTH) .. " cấp)")
                end
                local resArr = parseArray()
                parseDepth = parseDepth - 1
                return resArr
            elseif ch == "-" or string.match(ch, "%d") then
                return parseNumber()
            elseif string.sub(str, pos, pos + 3) == "true" then
                pos = pos + 4
                return true
            elseif string.sub(str, pos, pos + 4) == "false" then
                pos = pos + 5
                return false
            elseif string.sub(str, pos, pos + 3) == "null" then
                pos = pos + 4
                return nil
            end
            error("Ký tự JSON không hợp lệ '" .. ch .. "' tại vị trí " .. tostring(pos))
        end

        local ok, result = pcall(function()
            local v = parseValue()
            skipWS()
            if pos <= len then
                error("Dữ liệu thừa sau JSON tại vị trí " .. tostring(pos))
            end
            return v
        end)
        if not ok then
            return nil, tostring(result)
        end
        return result, nil
    end

    function ConfigManager.validate(tbl)
        if type(tbl) ~= "table" then
            return false, "Dữ liệu cấu hình phải là table"
        end
        local schema = HL.Config.getSchema()
        for key, rule in pairs(schema) do
            local val = tbl[key]
            if val ~= nil then
                if type(val) ~= rule.type then
                    return false, string.format("Trường '%s' sai kiểu (nhận %s, cần %s)", key, type(val), rule.type)
                end
                if rule.min ~= nil and val < rule.min then
                    return false, string.format("Trường '%s' nhỏ hơn mức tối thiểu %s", key, tostring(rule.min))
                end
                if rule.max ~= nil and val > rule.max then
                    return false, string.format("Trường '%s' vượt quá mức tối đa %s", key, tostring(rule.max))
                end
                if rule.enum ~= nil and not rule.enum[val] then
                    return false, string.format("Trường '%s' có giá trị không hợp lệ '%s'", key, tostring(val))
                end
            end
        end
        return true, nil
    end

    function ConfigManager.collectCurrentConfig()
        local defaults = HL.Config.getDefaults()
        local out = {}
        for k, defVal in pairs(defaults) do
            local v = HL.StateManager.get(k)
            if v ~= nil then
                out[k] = HL.TableHelper.deepCopy(v)
            else
                out[k] = HL.TableHelper.deepCopy(defVal)
            end
        end
        return out
    end

    local function writeRawFile(fileName, content)
        local wf = HL.Environment.getGlobal("writefile")
        if type(wf) == "function" then
            local ok, err = pcall(wf, fileName, content)
            if not ok then
                return false, "Lỗi writefile: " .. tostring(err)
            end
            return true, "ExecutorFS"
        end
        ConfigManager._memoryStorage[fileName] = content
        return true, "MemoryFallback"
    end

    local function readRawFile(fileName)
        local isf = HL.Environment.getGlobal("isfile")
        local rf = HL.Environment.getGlobal("readfile")
        if type(rf) == "function" then
            if type(isf) == "function" then
                local okEx, exists = pcall(isf, fileName)
                if not okEx or not exists then
                    return nil, "File cấu hình chưa tồn tại"
                end
            end
            local okRead, content = pcall(rf, fileName)
            if not okRead then
                return nil, "Lỗi readfile: " .. tostring(content)
            end
            return content, "ExecutorFS"
        end
        local mem = ConfigManager._memoryStorage[fileName]
        if mem == nil then
            return nil, "Chưa có dữ liệu cấu hình trong bộ nhớ"
        end
        return mem, "MemoryFallback"
    end

    local function deleteRawFile(fileName)
        local df = HL.Environment.getGlobal("delfile")
        local isf = HL.Environment.getGlobal("isfile")
        if type(df) == "function" then
            if type(isf) == "function" then
                local okEx, exists = pcall(isf, fileName)
                if okEx and not exists then
                    ConfigManager._memoryStorage[fileName] = nil
                    return true, "NothingToDelete"
                end
            end
            local okDel, err = pcall(df, fileName)
            if not okDel then
                return false, "Lỗi delfile: " .. tostring(err)
            end
            return true, "ExecutorFS"
        end
        ConfigManager._memoryStorage[fileName] = nil
        return true, "MemoryFallback"
    end

    function ConfigManager.export()
        local cfg = ConfigManager.collectCurrentConfig()
        local valid, reason = ConfigManager.validate(cfg)
        if not valid then
            HL.ErrorHandler.capture("ConfigManager", "export", reason, "Validation")
            return nil, reason
        end
        local jsonStr, encErr = ConfigManager.jsonEncode(cfg)
        if not jsonStr then
            HL.ErrorHandler.capture("ConfigManager", "export", encErr, "JSONEncode")
            return nil, encErr
        end
        return jsonStr, nil
    end

    -- Migration dữ liệu cũ -> schema hiện tại (an toàn, không mất dữ liệu):
    -- nâng SchemaVersion lên hiện tại, map Theme lạ về NIGHTFALL, giữ nguyên
    -- mọi khóa hợp lệ khác; khóa thiếu được mergeDefaults bù khi import.
    function ConfigManager.migrate(tbl)
        if type(tbl) ~= "table" then
            return tbl, { "not-a-table" }
        end
        local notes = {}
        local cur = HL.Config.getDefaults().SchemaVersion or 4
        if type(tbl.SchemaVersion) ~= "number" or tbl.SchemaVersion < cur then
            tbl.SchemaVersion = cur
            notes[#notes + 1] = "SchemaVersion->" .. tostring(cur)
        end
        local themes = HL.Config.getSchema().Theme.enum or {}
        if type(tbl.Theme) == "string" and not themes[tbl.Theme] then
            tbl.Theme = "NIGHTFALL"
            notes[#notes + 1] = "Theme lạ->NIGHTFALL"
        end
        if tbl.Language ~= nil and tbl.Language ~= "VI" and tbl.Language ~= "EN" then
            tbl.Language = "VI"
            notes[#notes + 1] = "Language lạ->VI"
        end
        return tbl, notes
    end

    function ConfigManager.import(jsonStr)
        local decoded, decErr = ConfigManager.jsonDecode(jsonStr)
        if not decoded then
            HL.ErrorHandler.capture("ConfigManager", "import", decErr, "JSONDecode")
            return false, decErr
        end
        decoded = ConfigManager.migrate(decoded)
        local valid, valErr = ConfigManager.validate(decoded)
        if not valid then
            -- Không ghi đè cấu hình hiện hành khi dữ liệu mới không hợp lệ
            HL.ErrorHandler.capture("ConfigManager", "import", valErr, "ValidationGuard")
            return false, valErr
        end

        local merged = HL.TableHelper.mergeDefaults(decoded, HL.Config.getDefaults())
        local schema = HL.Config.getSchema()
        for k, _ in pairs(schema) do
            if merged[k] ~= nil then
                HL.StateManager.set(k, merged[k], "ConfigImport", true)
            end
        end
        ConfigManager._lastStatusText = "Đã nạp lúc " .. HL.TimeHelper.formatClock()
        HL.Logger.INFO("ConfigManager", "Import cấu hình thành công")
        return true, nil
    end

    function ConfigManager.save()
        local jsonStr, err = ConfigManager.export()
        if not jsonStr then
            ConfigManager._lastStatusText = "Lỗi lưu: " .. tostring(err)
            return false, err
        end
        -- Backup bản cũ trước khi ghi đè (nếu đọc được) để khôi phục khi cần.
        local existingRaw = readRawFile(HL.Config.FileName)
        if existingRaw ~= nil then
            writeRawFile(HL.Config.FileName .. ".bak", existingRaw)
        end
        local okWrite, backend = writeRawFile(HL.Config.FileName, jsonStr)
        if not okWrite then
            HL.ErrorHandler.capture("ConfigManager", "save", backend, HL.Config.FileName)
            ConfigManager._lastStatusText = "Lỗi ghi file"
            return false, backend
        end
        ConfigManager._lastSaveClock = HL.TimeHelper.clock()
        ConfigManager._lastStatusText = "Đã lưu (" .. backend .. ") lúc " .. HL.TimeHelper.formatClock()
        HL.Logger.INFO("ConfigManager", "Lưu cấu hình thành công (" .. backend .. ")")
        return true, backend
    end

    function ConfigManager.load()
        local raw, backendOrErr = readRawFile(HL.Config.FileName)
        if not raw then
            HL.Logger.INFO("ConfigManager", "Chưa nạp file cấu hình: " .. tostring(backendOrErr))
            return false, backendOrErr
        end
        local okImp, impErr = ConfigManager.import(raw)
        if not okImp then
            ConfigManager._lastStatusText = "Từ chối dữ liệu cấu hình lỗi"
            return false, impErr
        end
        ConfigManager._lastStatusText = "Đã tải (" .. tostring(backendOrErr) .. ") lúc " .. HL.TimeHelper.formatClock()
        return true, backendOrErr
    end

    function ConfigManager.delete()
        local okDel, info = deleteRawFile(HL.Config.FileName)
        if not okDel then
            HL.ErrorHandler.capture("ConfigManager", "delete", info, HL.Config.FileName)
            return false, info
        end
        ConfigManager._lastStatusText = "Đã xóa file cấu hình"
        HL.Logger.INFO("ConfigManager", "Đã xóa cấu hình (" .. tostring(info) .. ")")
        return true, info
    end

    function ConfigManager.reset()
        local defaults = HL.Config.getDefaults()
        for k, v in pairs(defaults) do
            HL.StateManager.set(k, HL.TableHelper.deepCopy(v), "ConfigReset", true)
        end
        ConfigManager._lastStatusText = "Đã khôi phục mặc định"
        HL.Logger.INFO("ConfigManager", "Đã reset cấu hình về mặc định")
        return true
    end

    function ConfigManager.init()
        ConfigManager.load()
        ConfigManager._status = "IMPLEMENTED"
        return true
    end

    function ConfigManager.start()
        if ConfigManager._autoSaveLoop == nil and HL.Utility and HL.Utility.LoopManager then
            ConfigManager._autoSaveLoop = HL.Utility.LoopManager.createLoop(
                "ConfigAutoSaveLoop",
                "ConfigManager",
                HL.Constants.AUTOSAVE_INTERVAL_SEC,
                function()
                    if HL.StateManager.get("AutoSave") == true and not HL.Runtime.SafeState then
                        ConfigManager.save()
                    end
                end
            )
            ConfigManager._autoSaveLoop:start()
        end
        return true
    end

    function ConfigManager.stop()
        if ConfigManager._autoSaveLoop ~= nil then
            ConfigManager._autoSaveLoop:stop()
        end
        ConfigManager._status = "STOPPED"
        return true
    end

    function ConfigManager.destroy()
        if ConfigManager._autoSaveLoop ~= nil then
            ConfigManager._autoSaveLoop:destroy()
            ConfigManager._autoSaveLoop = nil
        end
        ConfigManager._status = "DESTROYED"
        return true
    end

    function ConfigManager.getStatus()
        return {
            name = ConfigManager.Name,
            status = ConfigManager._status,
            lastStatus = ConfigManager._lastStatusText,
            autoSave = HL.StateManager.get("AutoSave"),
        }
    end

    registerModule("ConfigManager", ConfigManager)
end

-- ============================================================================
-- 14. THEME MANAGER (5 Bộ Giao Diện Độc Quyền — Chuẩn BLOODLINE)
-- ============================================================================
do
    local ThemeManager = {
        Name = "ThemeManager",
        _palettes = {
            NIGHTFALL = {
                Name = "NIGHTFALL",
                Background = "#04050A",
                Secondary = "#0A0D16",
                Panel = "#121626",
                PanelHover = "#1B2138",
                Primary = "#FF4D79",
                Purple = "#8B5CF6",
                Cyan = "#22D3EE",
                Text = "#F5F7FF",
                Muted = "#8B93AD",
                Success = "#34D399",
                Warning = "#FBBF24",
                Error = "#FB7185",
                Border = "#232A45",
            },
            BLOODLINE = {
                Name = "BLOODLINE",
                Background = "#08090E",
                Secondary = "#10131B",
                Panel = "#171B27",
                PanelHover = "#202638",
                Primary = "#FF3155",
                Purple = "#8B5CF6",
                Cyan = "#22D3EE",
                Text = "#F8FAFC",
                Muted = "#8993A8",
                Success = "#34D399",
                Warning = "#FBBF24",
                Error = "#F87171",
                Border = "#262D42",
            },
            DARK = {
                Name = "DARK",
                Background = "#0B0D12",
                Secondary = "#12151E",
                Panel = "#1A1E2B",
                PanelHover = "#23293B",
                Primary = "#E2E8F0",
                Purple = "#64748B",
                Cyan = "#38BDF8",
                Text = "#F8FAFC",
                Muted = "#94A3B8",
                Success = "#34D399",
                Warning = "#FBBF24",
                Error = "#F87171",
                Border = "#2A3142",
            },
            PURPLE = {
                Name = "PURPLE",
                Background = "#0A0714",
                Secondary = "#130E24",
                Panel = "#1B1433",
                PanelHover = "#261D47",
                Primary = "#A855F7",
                Purple = "#C084FC",
                Cyan = "#22D3EE",
                Text = "#FAF5FF",
                Muted = "#A79BBF",
                Success = "#34D399",
                Warning = "#FBBF24",
                Error = "#FB7185",
                Border = "#35285C",
            },
            CYBER = {
                Name = "CYBER",
                Background = "#050B11",
                Secondary = "#0B1520",
                Panel = "#101F2E",
                PanelHover = "#172C40",
                Primary = "#06B6D4",
                Purple = "#3B82F6",
                Cyan = "#22D3EE",
                Text = "#ECFEFF",
                Muted = "#7EA1B8",
                Success = "#10B981",
                Warning = "#F59E0B",
                Error = "#F43F5E",
                Border = "#1D3B54",
            },
            SOLAR = {
                Name = "SOLAR",
                Background = "#120B07",
                Secondary = "#1C120C",
                Panel = "#261911",
                PanelHover = "#332218",
                Primary = "#F97316",
                Purple = "#F59E0B",
                Cyan = "#FDE047",
                Text = "#FFF7ED",
                Muted = "#B89B86",
                Success = "#34D399",
                Warning = "#FBBF24",
                Error = "#EF4444",
                Border = "#452D1E",
            },
        },
        _colorCache = {},
        _bindings = {},
        _listeners = {},
        _currentName = "NIGHTFALL",
        _status = "NOT_STARTED",
    }

    function ThemeManager.getPaletteNames()
        return HL.Constants.THEMES
    end

    function ThemeManager.getTheme(name)
        local key = name or ThemeManager._currentName or "BLOODLINE"
        return ThemeManager._palettes[key] or ThemeManager._palettes.BLOODLINE
    end

    function ThemeManager.getHex(role, themeName)
        local pal = ThemeManager.getTheme(themeName)
        return pal[role] or pal.Text
    end

    function ThemeManager.getColor(role, themeName)
        local tName = themeName or ThemeManager._currentName or "BLOODLINE"
        if not ThemeManager._colorCache[tName] then
            ThemeManager._colorCache[tName] = {}
        end
        if not ThemeManager._colorCache[tName][role] then
            local hex = ThemeManager.getHex(role, tName)
            ThemeManager._colorCache[tName][role] = HL.Environment.Color3FromHex(hex)
        end
        return ThemeManager._colorCache[tName][role]
    end

    function ThemeManager.bind(instance, propMap, owner)
        if instance == nil or type(propMap) ~= "table" then
            return nil
        end
        local entry = {
            instance = instance,
            propMap = propMap,
            owner = tostring(owner or "UI"),
            active = true,
        }
        ThemeManager._bindings[#ThemeManager._bindings + 1] = entry
        for propName, role in pairs(propMap) do
            pcall(function()
                instance[propName] = ThemeManager.getColor(role)
            end)
        end
        return entry
    end

    function ThemeManager.unbindByOwner(owner)
        local ownerName = tostring(owner or "")
        for i = #ThemeManager._bindings, 1, -1 do
            if ThemeManager._bindings[i].owner == ownerName then
                ThemeManager._bindings[i].active = false
                table.remove(ThemeManager._bindings, i)
            end
        end
    end

    function ThemeManager.unbindTree(rootInstance)
        if rootInstance == nil then
            return 0
        end
        local instSet = { [rootInstance] = true }
        pcall(function()
            local desc = rootInstance:GetDescendants()
            for i = 1, #desc do
                instSet[desc[i]] = true
            end
        end)
        local removed = 0
        for i = #ThemeManager._bindings, 1, -1 do
            if instSet[ThemeManager._bindings[i].instance] then
                ThemeManager._bindings[i].active = false
                table.remove(ThemeManager._bindings, i)
                removed = removed + 1
            end
        end
        return removed
    end

    function ThemeManager.subscribe(owner, fn)
        local sub = { owner = tostring(owner or "UI"), fn = fn, active = true }
        ThemeManager._listeners[#ThemeManager._listeners + 1] = sub
        return function()
            sub.active = false
        end
    end

    function ThemeManager.applyAll()
        for i = #ThemeManager._bindings, 1, -1 do
            local b = ThemeManager._bindings[i]
            if not b.active or b.instance == nil then
                table.remove(ThemeManager._bindings, i)
            else
                local okInst = pcall(function()
                    for propName, role in pairs(b.propMap) do
                        b.instance[propName] = ThemeManager.getColor(role)
                    end
                end)
                if not okInst then
                    table.remove(ThemeManager._bindings, i)
                end
            end
        end
        for i = 1, #ThemeManager._listeners do
            local l = ThemeManager._listeners[i]
            if l.active and type(l.fn) == "function" then
                HL.ErrorHandler.safeCall(l.owner, "ThemeChanged", function()
                    l.fn(ThemeManager._currentName, ThemeManager.getTheme())
                end, "ThemeManager")
            end
        end
    end

    function ThemeManager.setTheme(name)
        if ThemeManager._palettes[name] == nil then
            HL.ErrorHandler.capture("ThemeManager", "setTheme", "Chủ đề không tồn tại: " .. tostring(name), "Theme")
            return false
        end
        ThemeManager._currentName = name
        HL.StateManager.set("Theme", name, "ThemeManager")
        ThemeManager.applyAll()
        HL.Logger.INFO("ThemeManager", "Đã chuyển giao diện sang " .. name)
        return true
    end

    function ThemeManager.init()
        local initial = HL.StateManager.get("Theme", "NIGHTFALL")
        if ThemeManager._palettes[initial] == nil then
            initial = "NIGHTFALL"
        end
        ThemeManager._currentName = initial
        HL.StateManager.subscribe("Theme", "ThemeManager", function(newVal)
            if ThemeManager._palettes[newVal] ~= nil and newVal ~= ThemeManager._currentName then
                ThemeManager._currentName = newVal
                ThemeManager.applyAll()
            end
        end)
        ThemeManager._status = "IMPLEMENTED"
        return true
    end

    function ThemeManager.stop()
        ThemeManager._status = "STOPPED"
        return true
    end

    function ThemeManager.destroy()
        ThemeManager._bindings = {}
        ThemeManager._listeners = {}
        ThemeManager._colorCache = {}
        ThemeManager._status = "DESTROYED"
        return true
    end

    function ThemeManager.getStatus()
        return {
            name = ThemeManager.Name,
            status = ThemeManager._status,
            currentTheme = ThemeManager._currentName,
            boundInstances = #ThemeManager._bindings,
        }
    end

    registerModule("ThemeManager", ThemeManager)
end

-- ============================================================================
-- 15. TWEEN ENGINE
-- ============================================================================
do
    local TweenEngine = {
        Name = "TweenEngine",
        _active = {},
        _nextId = 1,
        _status = "NOT_STARTED",
    }

    function TweenEngine.play(instance, duration, goal, opts)
        if instance == nil or type(goal) ~= "table" or HL.Runtime.SafeState then
            return nil
        end
        local options = opts or {}
        local owner = tostring(options.owner or "UI")
        local reducedMotion = HL.StateManager.get("ReducedMotion", false) or HL.StateManager.get("ReducedPerformance", false)
        local speed = math.max(0.25, tonumber(HL.StateManager.get("AnimationSpeed", 1.0)) or 1.0)
        local effectiveDuration = (options.ignoreReduced and duration or (reducedMotion and 0 or (duration / speed)))

        if effectiveDuration <= 0 then
            pcall(function()
                for prop, targetVal in pairs(goal) do
                    instance[prop] = targetVal
                end
            end)
            if type(options.onComplete) == "function" then
                HL.ErrorHandler.safeCall(owner, "TweenOnCompleteInstant", options.onComplete, "TweenEngine")
            end
            return nil
        end

        local ts = HL.Environment.getService("TweenService")
        if ts == nil then
            -- Headless fallback: gán thuộc tính ngay lập tức
            pcall(function()
                for prop, targetVal in pairs(goal) do
                    instance[prop] = targetVal
                end
            end)
            if type(options.onComplete) == "function" then
                HL.ErrorHandler.safeCall(owner, "TweenFallbackComplete", options.onComplete, "TweenEngine")
            end
            return nil
        end

        local style = HL.Environment.EnumItem("EasingStyle", options.style or "Quart", options.style or "Quart")
        local dir = HL.Environment.EnumItem("EasingDirection", options.direction or "Out", options.direction or "Out")
        local ti = HL.Environment.TweenInfoNew(effectiveDuration, style, dir, options.repeatCount or 0, options.reverses or false, options.delayTime or 0)

        local okTw, tweenObj = pcall(function()
            return ts:Create(instance, ti, goal)
        end)
        if not okTw or tweenObj == nil then
            pcall(function()
                for prop, targetVal in pairs(goal) do
                    instance[prop] = targetVal
                end
            end)
            return nil
        end

        local id = "TW_" .. tostring(TweenEngine._nextId)
        TweenEngine._nextId = TweenEngine._nextId + 1
        local handle = {
            id = id,
            owner = owner,
            tween = tweenObj,
            active = true,
        }
        TweenEngine._active[id] = handle

        if tweenObj.Completed then
            local compConnId
            compConnId = HL.ConnectionManager.connect(owner, tweenObj.Completed, function()
                handle.active = false
                TweenEngine._active[id] = nil
                if compConnId then
                    HL.ConnectionManager.disconnect(compConnId)
                end
                if type(options.onComplete) == "function" then
                    options.onComplete()
                end
            end)
            handle.compConnId = compConnId
        end

        local okPlay, errPlay = pcall(function()
            tweenObj:Play()
        end)
        if not okPlay then
            HL.ErrorHandler.capture("TweenEngine", "play", tostring(errPlay), owner)
            TweenEngine.cancel(handle)
            return nil
        end
        return handle
    end

    function TweenEngine.cancel(handle)
        if handle == nil then
            return false
        end
        local target = type(handle) == "string" and TweenEngine._active[handle] or handle
        if target == nil then
            return false
        end
        target.active = false
        if target.compConnId then
            HL.ConnectionManager.disconnect(target.compConnId)
        end
        if target.tween ~= nil then
            pcall(function()
                target.tween:Cancel()
            end)
        end
        TweenEngine._active[target.id] = nil
        return true
    end

    function TweenEngine.cancelByOwner(owner)
        local ownerName = tostring(owner or "")
        local toCancel = {}
        for id, h in pairs(TweenEngine._active) do
            if h.owner == ownerName then
                toCancel[#toCancel + 1] = id
            end
        end
        for i = 1, #toCancel do
            TweenEngine.cancel(toCancel[i])
        end
        return #toCancel
    end

    function TweenEngine.cancelAll()
        local toCancel = {}
        for id, _ in pairs(TweenEngine._active) do
            toCancel[#toCancel + 1] = id
        end
        for i = 1, #toCancel do
            TweenEngine.cancel(toCancel[i])
        end
        return #toCancel
    end

    function TweenEngine.getActiveCount()
        local n = 0
        for _, h in pairs(TweenEngine._active) do
            if h.active then
                n = n + 1
            end
        end
        return n
    end

    function TweenEngine.init()
        TweenEngine._status = "IMPLEMENTED"
        return true
    end

    function TweenEngine.stop()
        TweenEngine.cancelAll()
        TweenEngine._status = "STOPPED"
        return true
    end

    function TweenEngine.destroy()
        TweenEngine.cancelAll()
        TweenEngine._status = "DESTROYED"
        return true
    end

    function TweenEngine.getStatus()
        return {
            name = TweenEngine.Name,
            status = TweenEngine._status,
            activeTweens = TweenEngine.getActiveCount(),
        }
    end

    registerModule("TweenEngine", TweenEngine)
end

-- ============================================================================
-- 16. ANIMATION ENGINE (Cinematic Intro 8-10s & Micro-interactions)
-- ============================================================================
do
    local AnimationEngine = {
        Name = "AnimationEngine",
        _introRunning = false,
        _introPlayed = false,
        _introGui = nil,
        _stepTimings = {},
        _status = "NOT_STARTED",
    }

    local function safeDestroyIntro()
        AnimationEngine._introRunning = false
        HL.TweenEngine.cancelByOwner("Intro")
        HL.ConnectionManager.disconnectByOwner("Intro")
        if AnimationEngine._introGui ~= nil then
            pcall(function()
                AnimationEngine._introGui:Destroy()
            end)
            AnimationEngine._introGui = nil
        end
    end

    function AnimationEngine.stopAll()
        safeDestroyIntro()
        HL.TweenEngine.cancelByOwner("AnimationEngine")
        return true
    end

    local function recordStepTiming(label, seconds, okFlag)
        AnimationEngine._stepTimings[#AnimationEngine._stepTimings + 1] = {
            label = tostring(label or "step"),
            seconds = tonumber(seconds) or 0,
            ok = okFlag == true,
        }
    end

    function AnimationEngine.getStepTimings()
        local out = {}
        for i = 1, #AnimationEngine._stepTimings do
            out[i] = AnimationEngine._stepTimings[i]
        end
        return out
    end

    function AnimationEngine.getTotalStepSeconds()
        local total = 0
        for i = 1, #AnimationEngine._stepTimings do
            total = total + (tonumber(AnimationEngine._stepTimings[i].seconds) or 0)
        end
        return total
    end

    -- Chạy Cinematic Intro thực tế gắn với các bước khởi tạo thật
    function AnimationEngine.playIntro(parentGui, initSteps, onComplete)
        local steps = initSteps or {}
        local function runAllStepsFallback()
            AnimationEngine._stepTimings = {}
            for i = 1, #steps do
                local st = steps[i]
                if st and type(st.fn) == "function" then
                    local _t0 = os.clock()
                    local _okStep = HL.ErrorHandler.safeCall("InitStep", st.label or ("Step" .. tostring(i)), st.fn, "IntroStep")
                    recordStepTiming(st.label or ("Step" .. tostring(i)), os.clock() - _t0, _okStep)
                end
            end
            AnimationEngine._introPlayed = true
            HL.StateManager.set("IntroCompleted", true, "Intro")
            if type(onComplete) == "function" then
                HL.ErrorHandler.safeCall("AnimationEngine", "IntroComplete", onComplete, "Intro")
            end
        end

        if AnimationEngine._introPlayed or AnimationEngine._introRunning then
            runAllStepsFallback()
            return true
        end

        local skip = HL.StateManager.get("SkipIntro", false)
            or HL.StateManager.get("ReducedMotion", false)
            or HL.Environment.Mode == "HEADLESS_STANDALONE"
            or HL.Environment.Mode == "MOCK_ENGINE"

        if skip then
            runAllStepsFallback()
            return true
        end

        AnimationEngine._introRunning = true
        local Inst = HL.Environment.InstanceNew
        local U2 = HL.Environment.UDim2New
        local U1 = HL.Environment.UDimNew
        local C3Hex = HL.Environment.Color3FromHex

        local introGui = Inst("ScreenGui", parentGui)
        introGui.Name = "HL_TEAM_NIGHTFALL_INTRO"
        introGui.IgnoreGuiInset = true
        introGui.ResetOnSpawn = false
        introGui.DisplayOrder = 999
        AnimationEngine._introGui = introGui

        local backdrop = Inst("Frame", introGui)
        backdrop.Name = "Backdrop"
        backdrop.Size = U2(1, 0, 1, 0)
        backdrop.BackgroundColor3 = C3Hex("#08090E")
        backdrop.BackgroundTransparency = 1
        backdrop.BorderSizePixel = 0

        local centerCard = Inst("Frame", backdrop)
        centerCard.Name = "CenterStage"
        centerCard.AnchorPoint = HL.Environment.Vector2New(0.5, 0.5)
        centerCard.Position = U2(0.5, 0, 0.5, 0)
        centerCard.Size = U2(0, 420, 0, 240)
        centerCard.BackgroundColor3 = C3Hex("#10131B")
        centerCard.BackgroundTransparency = 0.2
        centerCard.BorderSizePixel = 0

        local cardCorner = Inst("UICorner", centerCard)
        cardCorner.CornerRadius = U1(0, 16)
        local cardStroke = Inst("UIStroke", centerCard)
        cardStroke.Color = C3Hex("#FF3155")
        cardStroke.Thickness = 1.5
        cardStroke.Transparency = 0.25

        -- Thanh quét RGB đầu thẻ
        local rgbBar = Inst("Frame", centerCard)
        rgbBar.Size = U2(1, 0, 0, 3)
        rgbBar.BackgroundColor3 = C3Hex("#FFFFFF")
        rgbBar.BorderSizePixel = 0
        local grad = Inst("UIGradient", rgbBar)
        grad.Color = HL.Environment.ColorSequenceNew({
            HL.Environment.ColorSequenceKeypointNew(0, C3Hex("#FF3155")),
            HL.Environment.ColorSequenceKeypointNew(0.5, C3Hex("#8B5CF6")),
            HL.Environment.ColorSequenceKeypointNew(1, C3Hex("#22D3EE")),
        })

        local logoTitle = Inst("TextLabel", centerCard)
        logoTitle.AnchorPoint = HL.Environment.Vector2New(0.5, 0.5)
        logoTitle.Position = U2(0.5, 0, 0.30, 0)
        logoTitle.Size = U2(0.9, 0, 0, 44)
        logoTitle.BackgroundTransparency = 1
        logoTitle.Text = "HL TEAM ULTIMATE"
        logoTitle.TextColor3 = C3Hex("#F8FAFC")
        logoTitle.TextTransparency = 1
        logoTitle.TextSize = 28
        logoTitle.Font = HL.Environment.EnumItem("Font", "GothamBold", "GothamBold")

        local subTitle = Inst("TextLabel", centerCard)
        subTitle.AnchorPoint = HL.Environment.Vector2New(0.5, 0.5)
        subTitle.Position = U2(0.5, 0, 0.46, 0)
        subTitle.Size = U2(0.9, 0, 0, 22)
        subTitle.BackgroundTransparency = 1
        subTitle.Text = "NIGHTFALL GAMING EDITION • v4.5.7"
        subTitle.TextColor3 = C3Hex("#FF3155")
        subTitle.TextTransparency = 1
        subTitle.TextSize = 13
        subTitle.Font = HL.Environment.EnumItem("Font", "GothamMedium", "GothamMedium")

        -- Vòng hình học tạo chiều sâu (tối ưu nhẹ cho mobile)
        local ringFrame = Inst("Frame", centerCard)
        ringFrame.AnchorPoint = HL.Environment.Vector2New(0.5, 0.5)
        ringFrame.Position = U2(0.5, 0, 0.38, 0)
        ringFrame.Size = U2(0, 120, 0, 120)
        ringFrame.BackgroundTransparency = 1
        local ringCorner = Inst("UICorner", ringFrame)
        ringCorner.CornerRadius = U1(1, 0)
        local ringStroke = Inst("UIStroke", ringFrame)
        ringStroke.Color = C3Hex("#8B5CF6")
        ringStroke.Thickness = 1
        ringStroke.Transparency = 1

        -- Thanh tiến trình khởi tạo thực tế
        local barBg = Inst("Frame", centerCard)
        barBg.AnchorPoint = HL.Environment.Vector2New(0.5, 0.5)
        barBg.Position = U2(0.5, 0, 0.70, 0)
        barBg.Size = U2(0.82, 0, 0, 8)
        barBg.BackgroundColor3 = C3Hex("#171B27")
        barBg.BorderSizePixel = 0
        local bgCorner = Inst("UICorner", barBg)
        bgCorner.CornerRadius = U1(1, 0)

        local barFill = Inst("Frame", barBg)
        barFill.Size = U2(0, 0, 1, 0)
        barFill.BackgroundColor3 = C3Hex("#FF3155")
        barFill.BorderSizePixel = 0
        local fillCorner = Inst("UICorner", barFill)
        fillCorner.CornerRadius = U1(1, 0)

        local statusLabel = Inst("TextLabel", centerCard)
        statusLabel.AnchorPoint = HL.Environment.Vector2New(0.5, 0.5)
        statusLabel.Position = U2(0.5, 0, 0.82, 0)
        statusLabel.Size = U2(0.86, 0, 0, 20)
        statusLabel.BackgroundTransparency = 1
        statusLabel.Text = "Đang chuẩn bị môi trường..."
        statusLabel.TextColor3 = C3Hex("#8993A8")
        statusLabel.TextSize = 12
        statusLabel.Font = HL.Environment.EnumItem("Font", "Gotham", "Gotham")

        local skipBtn = Inst("TextButton", centerCard)
        skipBtn.AnchorPoint = HL.Environment.Vector2New(1, 1)
        skipBtn.Position = U2(1, -12, 1, -10)
        skipBtn.Size = U2(0, 68, 0, 22)
        skipBtn.BackgroundColor3 = C3Hex("#171B27")
        skipBtn.Text = "BỎ QUA"
        skipBtn.TextColor3 = C3Hex("#8993A8")
        skipBtn.TextSize = 10
        skipBtn.Visible = false
        skipBtn.Font = HL.Environment.EnumItem("Font", "GothamBold", "GothamBold")
        Inst("UICorner", skipBtn).CornerRadius = U1(0, 6)

        local aborted = false
        local function finishIntro()
            if not AnimationEngine._introRunning then
                return
            end
            safeDestroyIntro()
            AnimationEngine._introPlayed = true
            HL.StateManager.set("IntroCompleted", true, "Intro")
            if type(onComplete) == "function" then
                HL.ErrorHandler.safeCall("AnimationEngine", "IntroComplete", onComplete, "Intro")
            end
        end

        HL.ConnectionManager.connect("Intro", skipBtn.MouseButton1Click, function()
            aborted = true
            statusLabel.Text = "Hoàn tất khởi tạo..."
            for i = 1, #steps do
                if steps[i] and not steps[i]._done and type(steps[i].fn) == "function" then
                    steps[i]._done = true
                    HL.ErrorHandler.safeCall("InitStep", steps[i].label or ("Step" .. tostring(i)), steps[i].fn, "IntroSkip")
                end
            end
            finishIntro()
        end)

        -- Bộ bảo vệ timeout tối đa tránh block người dùng vô thời hạn (PART 06)
        HL.Environment.taskDelay(HL.Constants.INTRO_MAX_TIMEOUT_SEC, function()
            if AnimationEngine._introRunning and not AnimationEngine._introPlayed then
                aborted = true
                for i = 1, #steps do
                    if steps[i] and not steps[i]._done and type(steps[i].fn) == "function" then
                        steps[i]._done = true
                        HL.ErrorHandler.safeCall("InitStep", steps[i].label or ("Step" .. tostring(i)), steps[i].fn, "IntroTimeout")
                    end
                end
                finishIntro()
            end
        end)

        HL.Environment.taskSpawn(function()
            local tStart = os.clock()
            -- APEX Scene 01 Dark Awakening (0–0.7s): Cảnh tối + ánh sáng nền
            HL.TweenEngine.play(backdrop, 0.8, { BackgroundTransparency = 0.08 }, { owner = "Intro", ignoreReduced = true })
            HL.Environment.taskWait(0.7)
            if aborted or not AnimationEngine._introRunning then
                return
            end

            -- APEX Scene 02 Logo Reveal: Logo + RGB sweep
            skipBtn.Visible = true
            HL.TweenEngine.play(logoTitle, 0.7, { TextTransparency = 0 }, { owner = "Intro", style = "Back", ignoreReduced = true })
            HL.TweenEngine.play(subTitle, 0.8, { TextTransparency = 0 }, { owner = "Intro", ignoreReduced = true })
            HL.TweenEngine.play(grad, 1.4, { Offset = HL.Environment.Vector2New(0.6, 0) }, { owner = "Intro", ignoreReduced = true })
            HL.Environment.taskWait(1.0)
            if aborted or not AnimationEngine._introRunning then
                return
            end

            -- APEX Scene 03 (System Initialization chuẩn bị): Hiệu ứng hình học + hạt nhẹ tối ưu mobile
            HL.TweenEngine.play(ringStroke, 0.6, { Transparency = 0.45 }, { owner = "Intro", ignoreReduced = true })
            HL.TweenEngine.play(ringFrame, 1.3, { Size = U2(0, 210, 0, 210) }, { owner = "Intro", style = "Sine", ignoreReduced = true })
            if not HL.StateManager.get("ReducedParticles", false) then
                for pIdx = 1, 8 do
                    local dot = Inst("Frame", backdrop)
                    dot.Size = U2(0, 4, 0, 4)
                    dot.Position = U2(0.15 + (pIdx * 0.09), 0, 0.75, 0)
                    dot.BackgroundColor3 = (pIdx % 2 == 0) and C3Hex("#22D3EE") or C3Hex("#FF3155")
                    dot.BackgroundTransparency = 0.25
                    dot.BorderSizePixel = 0
                    Inst("UICorner", dot).CornerRadius = U1(1, 0)
                    HL.TweenEngine.play(dot, 1.4, {
                        Position = U2(0.15 + (pIdx * 0.09), 0, 0.22, 0),
                        BackgroundTransparency = 1,
                    }, { owner = "Intro", ignoreReduced = true })
                end
            end
            HL.Environment.taskWait(1.0)
            if aborted or not AnimationEngine._introRunning then
                return
            end

            -- APEX Scene 03 System Initialization: Thực thi các bước khởi tạo thật & cập nhật thanh tiến trình
            local totalSteps = math.max(1, #steps)
            for i = 1, #steps do
                if aborted or not AnimationEngine._introRunning then
                    return
                end
                local st = steps[i]
                statusLabel.Text = st.label or ("Đang khởi tạo bước " .. tostring(i) .. "...")
                if not st._done and type(st.fn) == "function" then
                    st._done = true
                    local _t0 = os.clock()
                    local _okStep = HL.ErrorHandler.safeCall("InitStep", st.label or ("Step" .. tostring(i)), st.fn, "IntroStep")
                    recordStepTiming(st.label or ("Step" .. tostring(i)), os.clock() - _t0, _okStep)
                end
                local ratio = i / totalSteps
                HL.TweenEngine.play(barFill, 0.18, { Size = U2(ratio, 0, 1, 0) }, { owner = "Intro", ignoreReduced = true })
                HL.Environment.taskWait(1.2 / totalSteps)
            end

            -- APEX Scene 04 Final Reveal (chuẩn bị): Hoàn thiện logo & chuẩn bị giao diện
            statusLabel.Text = "Sẵn sàng mở bảng điều khiển NIGHTFALL..."
            HL.TweenEngine.play(ringStroke, 0.8, { Transparency = 1 }, { owner = "Intro", ignoreReduced = true })
            HL.TweenEngine.play(cardStroke, 0.8, { Color = C3Hex("#22D3EE") }, { owner = "Intro", ignoreReduced = true })
            HL.Environment.taskWait(0.9)
            if aborted or not AnimationEngine._introRunning then
                return
            end

            -- APEX Scene 04 Final Reveal: Chuyển cảnh mượt & giải phóng toàn bộ đối tượng intro
            local elapsed = os.clock() - tStart
            local rem = math.max(0.2, math.min(1.0, HL.Constants.INTRO_DURATION_SEC - elapsed))
            HL.TweenEngine.play(backdrop, rem, { BackgroundTransparency = 1 }, { owner = "Intro", ignoreReduced = true })
            HL.TweenEngine.play(centerCard, rem, { BackgroundTransparency = 1 }, { owner = "Intro", ignoreReduced = true })
            HL.Environment.taskWait(rem)
            finishIntro()
        end)

        return true
    end

    function AnimationEngine.init()
        AnimationEngine._status = "IMPLEMENTED"
        return true
    end

    function AnimationEngine.stop()
        AnimationEngine.stopAll()
        AnimationEngine._status = "STOPPED"
        return true
    end

    function AnimationEngine.destroy()
        AnimationEngine.stopAll()
        AnimationEngine._status = "DESTROYED"
        return true
    end

    function AnimationEngine.getStatus()
        return {
            name = AnimationEngine.Name,
            status = AnimationEngine._status,
            introRunning = AnimationEngine._introRunning,
            introPlayed = AnimationEngine._introPlayed,
        }
    end

    registerModule("AnimationEngine", AnimationEngine)
end

-- ============================================================================
-- 17. NOTIFICATION MANAGER
-- ============================================================================
do
    local NotificationManager = {
        Name = "NotificationManager",
        _container = nil,
        _activeCards = {},
        _history = {},
        _nextId = 1,
        _status = "NOT_STARTED",
    }

    function NotificationManager.bindContainer(container)
        NotificationManager._container = container
    end

    function NotificationManager.getHistory()
        local out = {}
        for i = 1, #NotificationManager._history do
            out[i] = NotificationManager._history[i]
        end
        return out
    end

    function NotificationManager.clearAll()
        for i = #NotificationManager._activeCards, 1, -1 do
            local card = NotificationManager._activeCards[i]
            if card and card.Destroy then
                pcall(card.Destroy, card)
            end
        end
        NotificationManager._activeCards = {}
        return true
    end

    function NotificationManager.push(opts)
        local options = type(opts) == "table" and opts or { message = tostring(opts) }
        local nType = options.type or "INFO"
        local title = tostring(options.title or "HL TEAM")
        local message = tostring(options.message or "")
        local duration = tonumber(options.duration) or tonumber(HL.StateManager.get("NotificationDuration", 3.5)) or 3.5

        local entry = {
            id = "NOTIF_" .. tostring(NotificationManager._nextId),
            title = title,
            message = message,
            type = nType,
            timestamp = HL.TimeHelper.formatClock(),
        }
        NotificationManager._nextId = NotificationManager._nextId + 1
        NotificationManager._history[#NotificationManager._history + 1] = entry
        while #NotificationManager._history > 60 do
            table.remove(NotificationManager._history, 1)
        end

        if HL.StateManager.get("NotificationsEnabled", true) == false and not options.force then
            return entry
        end

        if NotificationManager._container ~= nil and HL.GUIFactory and HL.GUIFactory.createNotification then
            while #NotificationManager._activeCards >= HL.Constants.MAX_VISIBLE_NOTIFS do
                local oldest = table.remove(NotificationManager._activeCards, 1)
                if oldest and oldest.Destroy then
                    pcall(oldest.Destroy, oldest)
                end
            end
            local card = HL.GUIFactory.createNotification({
                parent = NotificationManager._container,
                title = title,
                message = message,
                notifType = nType,
                duration = duration,
                onDismiss = function(selfCard)
                    for i = #NotificationManager._activeCards, 1, -1 do
                        if NotificationManager._activeCards[i] == selfCard then
                            table.remove(NotificationManager._activeCards, i)
                        end
                    end
                end,
            })
            if card ~= nil then
                NotificationManager._activeCards[#NotificationManager._activeCards + 1] = card
            end
        end
        return entry
    end

    function NotificationManager.init()
        NotificationManager._status = "IMPLEMENTED"
        return true
    end

    function NotificationManager.stop()
        NotificationManager.clearAll()
        NotificationManager._status = "STOPPED"
        return true
    end

    function NotificationManager.destroy()
        NotificationManager.clearAll()
        NotificationManager._container = nil
        NotificationManager._status = "DESTROYED"
        return true
    end

    function NotificationManager.getStatus()
        return {
            name = NotificationManager.Name,
            status = NotificationManager._status,
            activeCount = #NotificationManager._activeCards,
            historyCount = #NotificationManager._history,
        }
    end

    registerModule("NotificationManager", NotificationManager)
end

-- ============================================================================
-- 18. INPUT MANAGER
-- ============================================================================
do
    local InputManager = {
        Name = "InputManager",
        _keybinds = {},
        _contextActions = {},
        _status = "NOT_STARTED",
    }

    local function normalizeKeyName(keyInput)
        if type(keyInput) == "string" then
            return keyInput
        end
        local s = tostring(keyInput)
        local short = string.match(s, "Enum%.KeyCode%.([%w_]+)")
        return short or s
    end

    function InputManager.registerKeybind(id, keyName, owner, callback)
        if type(id) ~= "string" or type(callback) ~= "function" then
            return false
        end
        InputManager._keybinds[id] = {
            id = id,
            keyName = normalizeKeyName(keyName),
            owner = tostring(owner or "UI"),
            callback = callback,
        }
        return true
    end

    function InputManager.updateKeybind(id, newKeyName)
        local kb = InputManager._keybinds[id]
        if kb == nil then
            return false
        end
        kb.keyName = normalizeKeyName(newKeyName)
        return true
    end

    function InputManager.unregisterKeybind(id)
        InputManager._keybinds[id] = nil
        return true
    end

    function InputManager.makeDraggable(dragHandle, targetFrame, owner)
        if dragHandle == nil or targetFrame == nil then
            return false
        end
        local uis = HL.Environment.getService("UserInputService")
        if uis == nil then
            return false
        end
        local ownerName = tostring(owner or "GUIController")
        local dragging = false
        local dragInput = nil
        local dragStart = nil
        local startPos = nil

        HL.ConnectionManager.connect(ownerName, dragHandle.InputBegan, function(input)
            local uType = input and input.UserInputType
            local isMouse1 = (uType == HL.Environment.EnumItem("UserInputType", "MouseButton1", "MouseButton1"))
            local isTouch = (uType == HL.Environment.EnumItem("UserInputType", "Touch", "Touch"))
            if isMouse1 or isTouch then
                dragging = true
                dragInput = input
                dragStart = input.Position
                startPos = targetFrame.Position
                if input.Changed then
                    HL.ConnectionManager.connect(ownerName, input.Changed, function()
                        if input.UserInputState == HL.Environment.EnumItem("UserInputState", "End", "End") then
                            dragging = false
                        end
                    end)
                end
            end
        end)

        HL.ConnectionManager.connect(ownerName, dragHandle.InputChanged, function(input)
            local uType = input and input.UserInputType
            local isMove = (uType == HL.Environment.EnumItem("UserInputType", "MouseMovement", "MouseMovement"))
            local isTouch = (uType == HL.Environment.EnumItem("UserInputType", "Touch", "Touch"))
            if isMove or isTouch then
                dragInput = input
            end
        end)

        HL.ConnectionManager.connect(ownerName, uis.InputChanged, function(input)
            if dragging and input == dragInput and dragStart ~= nil and startPos ~= nil then
                local deltaX = (input.Position.X or 0) - (dragStart.X or 0)
                local deltaY = (input.Position.Y or 0) - (dragStart.Y or 0)
                local vp = HL.DeviceManager.getViewportSize()
                local newX = HL.MathHelper.clamp((startPos.X.Offset or 0) + deltaX, -(vp.X * 0.45), vp.X * 0.45)
                local newY = HL.MathHelper.clamp((startPos.Y.Offset or 0) + deltaY, -(vp.Y * 0.45), vp.Y * 0.45)
                targetFrame.Position = HL.Environment.UDim2New(startPos.X.Scale or 0.5, newX, startPos.Y.Scale or 0.5, newY)
            end
        end)

        HL.ConnectionManager.connect(ownerName, uis.InputEnded, function(input)
            if input == dragInput then
                dragging = false
            end
        end)
        return true
    end

    function InputManager.bindContextAction(actionName, fn, createTouchButton, ...)
        local cas = HL.Environment.getService("ContextActionService")
        if cas == nil or type(cas.BindAction) ~= "function" then
            return false, "ContextActionService không khả dụng"
        end
        local args = { ... }
        local ok, err = pcall(function()
            cas:BindAction(actionName, fn, createTouchButton == true, unpackFn(args))
        end)
        if ok then
            InputManager._contextActions[actionName] = true
            return true, nil
        end
        return false, tostring(err)
    end

    function InputManager.unbindContextAction(actionName)
        local cas = HL.Environment.getService("ContextActionService")
        if cas ~= nil and type(cas.UnbindAction) == "function" then
            pcall(function()
                cas:UnbindAction(actionName)
            end)
        end
        InputManager._contextActions[actionName] = nil
    end

    function InputManager.triggerKeyForTest(keyName, gameProcessed)
        if gameProcessed then
            return 0
        end
        local norm = normalizeKeyName(keyName)
        local fired = 0
        for _, kb in pairs(InputManager._keybinds) do
            if kb.keyName == norm then
                fired = fired + 1
                HL.ErrorHandler.safeCall(kb.owner, "Keybind:" .. kb.id, kb.callback, norm)
            end
        end
        return fired
    end

    function InputManager.init()
        local uis = HL.Environment.getService("UserInputService")
        if uis ~= nil and uis.InputBegan then
            HL.ConnectionManager.connect("InputManager", uis.InputBegan, function(input, gameProcessed)
                if gameProcessed or input == nil then
                    return
                end
                local keyCode = input.KeyCode
                if keyCode == nil then
                    return
                end
                local name = normalizeKeyName(keyCode.Name or tostring(keyCode))
                for _, kb in pairs(InputManager._keybinds) do
                    if kb.keyName == name then
                        HL.ErrorHandler.safeCall(kb.owner, "Keybind:" .. kb.id, kb.callback, name)
                    end
                end
            end)
        end
        InputManager._status = "IMPLEMENTED"
        return true
    end

    function InputManager.stop()
        for actName, _ in pairs(InputManager._contextActions) do
            InputManager.unbindContextAction(actName)
        end
        HL.ConnectionManager.disconnectByOwner("InputManager")
        InputManager._status = "STOPPED"
        return true
    end

    function InputManager.destroy()
        InputManager.stop()
        InputManager._keybinds = {}
        InputManager._status = "DESTROYED"
        return true
    end

    function InputManager.getStatus()
        return {
            name = InputManager.Name,
            status = InputManager._status,
            keybindCount = HL.TableHelper.count(InputManager._keybinds),
        }
    end

    registerModule("InputManager", InputManager)
end

-- ============================================================================
-- 19. DEVICE MANAGER
-- ============================================================================
do
    local DeviceManager = {
        Name = "DeviceManager",
        _status = "NOT_STARTED",
    }

    function DeviceManager.getDeviceInfo()
        local uis = HL.Environment.getService("UserInputService")
        if uis == nil then
            return {
                Platform = "Headless",
                TouchEnabled = false,
                KeyboardEnabled = true,
                MouseEnabled = false,
                IsMobile = false,
            }
        end
        local touch = (uis.TouchEnabled == true)
        local kb = (uis.KeyboardEnabled == true)
        local mouse = (uis.MouseEnabled == true)
        local platform = "Desktop"
        if touch and not mouse and not kb then
            platform = "Mobile"
        elseif touch then
            platform = "Touch/Hybrid"
        elseif not kb and not mouse then
            platform = "Console/Other"
        end
        return {
            Platform = platform,
            TouchEnabled = touch,
            KeyboardEnabled = kb,
            MouseEnabled = mouse,
            IsMobile = touch and (not kb or not mouse),
        }
    end

    function DeviceManager.getViewportSize()
        local ws = HL.Environment.getWorkspace()
        if ws ~= nil and ws.CurrentCamera ~= nil and ws.CurrentCamera.ViewportSize ~= nil then
            return ws.CurrentCamera.ViewportSize
        end
        return HL.Environment.Vector2New(1280, 720)
    end

    function DeviceManager.getGuiInset()
        local gs = HL.Environment.getService("GuiService")
        if gs ~= nil and type(gs.GetGuiInset) == "function" then
            local ok, topLeft, bottomRight = pcall(function()
                return gs:GetGuiInset()
            end)
            if ok and topLeft ~= nil then
                return topLeft, bottomRight
            end
        end
        return HL.Environment.Vector2New(0, 0), HL.Environment.Vector2New(0, 0)
    end

    function DeviceManager.computeResponsiveScale(baseW, baseH, userScale)
        local vp = DeviceManager.getViewportSize()
        local topInset = DeviceManager.getGuiInset()
        local usableW = math.max(320, (vp.X or 1280) - 24)
        local usableH = math.max(240, (vp.Y or 720) - (topInset.Y or 0) - 24)
        local fitW = usableW / (baseW or HL.Constants.WINDOW_WIDTH)
        local fitH = usableH / (baseH or HL.Constants.WINDOW_HEIGHT)
        local fitScale = math.min(1.0, math.min(fitW, fitH))
        local uScale = tonumber(userScale) or tonumber(HL.StateManager.get("UIScale", 1.0)) or 1.0
        -- Lower bound 0.35 là giới hạn FIT màn hình (khác MIN_UI_SCALE của người dùng) để không tràn trên mobile hẹp.
        return HL.MathHelper.clamp(fitScale * uScale, 0.35, HL.Constants.MAX_UI_SCALE)
    end

    function DeviceManager.detectRigType(character)
        if character == nil then
            return "Unknown"
        end
        local ok, rig = pcall(function()
            local hum = character:FindFirstChildOfClass("Humanoid")
            if hum == nil then
                return "Unknown"
            end
            local rt = hum.RigType
            local r6 = HL.Environment.EnumItem("HumanoidRigType", "R6", "R6")
            local r15 = HL.Environment.EnumItem("HumanoidRigType", "R15", "R15")
            if rt == r6 or tostring(rt) == "Enum.HumanoidRigType.R6" or rt == 0 or rt == "R6" then
                return "R6"
            elseif rt == r15 or tostring(rt) == "Enum.HumanoidRigType.R15" or rt == 1 or rt == "R15" then
                return "R15"
            end
            return tostring(rt)
        end)
        if ok and rig ~= nil then
            return rig
        end
        return "Unknown"
    end

    function DeviceManager.init()
        DeviceManager._status = "IMPLEMENTED"
        return true
    end

    function DeviceManager.stop()
        DeviceManager._status = "STOPPED"
        return true
    end

    function DeviceManager.destroy()
        DeviceManager._status = "DESTROYED"
        return true
    end

    function DeviceManager.getStatus()
        return {
            name = DeviceManager.Name,
            status = DeviceManager._status,
            device = DeviceManager.getDeviceInfo(),
        }
    end

    registerModule("DeviceManager", DeviceManager)
end

-- ============================================================================
-- 20. UTILITY (LoopManager, Player Snapshot, Clipboard, Safe Workspace Helpers)
-- ============================================================================
do
    local Utility = {
        Name = "Utility",
        LoopManager = {
            _loops = {},
        },
        _status = "NOT_STARTED",
    }

    -- LoopManager quản lý mọi vòng lặp có start/stop/isRunning/getStatus/destroy
    function Utility.LoopManager.createLoop(loopName, owner, intervalSec, tickFn)
        if type(loopName) ~= "string" or loopName == "" then
            HL.ErrorHandler.capture("LoopManager", "createLoop", "Tên vòng lặp không hợp lệ", tostring(owner))
            return nil
        end
        if Utility.LoopManager._loops[loopName] ~= nil then
            HL.Logger.WARN("LoopManager", "Tránh tạo vòng lặp trùng tên: " .. loopName)
            return Utility.LoopManager._loops[loopName]
        end

        local interval = math.max(0.05, tonumber(intervalSec) or 0.5)
        local ownerName = tostring(owner or "Unknown")
        local running = false
        local destroyed = false
        local tickCount = 0
        local lastRunClock = 0
        local threadHandle = nil
        local hbConnId = nil
        local consecErrors = 0
        local MAX_CONSEC_ERRORS = 5

        local loopObj = {}

        function loopObj:isRunning()
            return running and not destroyed
        end

        function loopObj:getStatus()
            return {
                name = loopName,
                owner = ownerName,
                running = running,
                destroyed = destroyed,
                interval = interval,
                tickCount = tickCount,
                consecutiveErrors = consecErrors,
            }
        end

        function loopObj:start()
            if destroyed or running then
                return false
            end
            running = true
            lastRunClock = 0
            local rs = HL.Environment.getService("RunService")
            if rs ~= nil and rs.Heartbeat then
                hbConnId = HL.ConnectionManager.connect(ownerName, rs.Heartbeat, function(dt)
                    if not running or destroyed then
                        return
                    end
                    local now = os.clock()
                    if (now - lastRunClock) >= interval then
                        lastRunClock = now
                        tickCount = tickCount + 1
                        local okTick = HL.ErrorHandler.safeCall(ownerName, "Loop:" .. loopName, function()
                            tickFn(dt, tickCount)
                        end, "LoopManager")
                        if okTick then
                            consecErrors = 0
                        else
                            consecErrors = consecErrors + 1
                            if consecErrors >= MAX_CONSEC_ERRORS and loopObj:isRunning() then
                                loopObj:stop()
                                HL.Logger.WARN(
                                    "LoopManager",
                                    "Watchdog dừng vòng lặp '" .. loopName .. "' sau " .. tostring(MAX_CONSEC_ERRORS) .. " lỗi liên tiếp"
                                )
                                pcall(function()
                                    HL.NotificationManager.push({
                                        title = "Loop watchdog",
                                        message = "Đã dừng '" .. loopName .. "' vì lỗi lặp lại",
                                        type = "WARN",
                                    })
                                end)
                            end
                        end
                    end
                end)
            else
                -- Môi trường không có RunService.Heartbeat (headless): dùng coroutine bước kiểm soát được
                threadHandle = HL.Environment.taskSpawn(function()
                    if running and not destroyed then
                        tickCount = tickCount + 1
                        HL.ErrorHandler.safeCall(ownerName, "LoopHeadless:" .. loopName, function()
                            tickFn(interval, tickCount)
                        end, "LoopManager")
                    end
                end)
            end
            return true
        end

        function loopObj:stepManual(dt)
            if not running or destroyed then
                return false
            end
            tickCount = tickCount + 1
            local okTick, res1, res2, res3 = HL.ErrorHandler.safeCall(ownerName, "LoopStep:" .. loopName, function()
                tickFn(dt or interval, tickCount)
            end, "LoopManagerManual")
            if okTick then
                consecErrors = 0
            else
                consecErrors = consecErrors + 1
                if consecErrors >= MAX_CONSEC_ERRORS and running then
                    loopObj:stop()
                    HL.Logger.WARN(
                        "LoopManager",
                        "Watchdog dừng vòng lặp '" .. loopName .. "' (stepManual) sau " .. tostring(MAX_CONSEC_ERRORS) .. " lỗi liên tiếp"
                    )
                end
            end
            return okTick, res1, res2, res3
        end

        function loopObj:stop()
            if not running then
                return false
            end
            running = false
            if hbConnId ~= nil then
                HL.ConnectionManager.disconnect(hbConnId)
                hbConnId = nil
            end
            if threadHandle ~= nil then
                HL.Environment.taskCancel(threadHandle)
                threadHandle = nil
            end
            return true
        end

        function loopObj:destroy()
            loopObj:stop()
            destroyed = true
            Utility.LoopManager._loops[loopName] = nil
            return true
        end

        Utility.LoopManager._loops[loopName] = loopObj
        return loopObj
    end

    function Utility.LoopManager.stopAll()
        for _, lp in pairs(Utility.LoopManager._loops) do
            pcall(lp.stop, lp)
        end
    end

    function Utility.LoopManager.destroyAll()
        local keys = HL.TableHelper.keys(Utility.LoopManager._loops)
        for i = 1, #keys do
            local lp = Utility.LoopManager._loops[keys[i]]
            if lp then
                pcall(lp.destroy, lp)
            end
        end
        Utility.LoopManager._loops = {}
    end

    function Utility.LoopManager.getActiveCount()
        local n = 0
        for _, lp in pairs(Utility.LoopManager._loops) do
            if lp:isRunning() then
                n = n + 1
            end
        end
        return n
    end

    function Utility.LoopManager.listLoops()
        local out = {}
        for _, lp in pairs(Utility.LoopManager._loops) do
            out[#out + 1] = lp:getStatus()
        end
        return out
    end

    function Utility.copyToClipboard(text)
        local sc = HL.Environment.getGlobal("setclipboard")
        if type(sc) == "function" then
            local ok, err = pcall(sc, tostring(text or ""))
            if ok then
                return true, "Copied"
            end
            return false, tostring(err)
        end
        return false, "setclipboard không được hỗ trợ trong môi trường này"
    end

    function Utility.playLocalSound(soundId)
        if HL.StateManager.get("SoundEnabled", true) == false then
            return false, "Sound disabled"
        end
        local ss = HL.Environment.getService("SoundService")
        if ss == nil or type(ss.PlayLocalSound) ~= "function" then
            return false, "SoundService không khả dụng"
        end
        local idStr = tostring(soundId or "")
        if idStr == "" then
            return false, "Không có Asset ID hợp lệ để phát"
        end
        local ok, err = pcall(function()
            local snd = HL.Environment.InstanceNew("Sound")
            snd.SoundId = idStr
            snd.Volume = tonumber(HL.StateManager.get("SoundVolume", 0.45)) or 0.45
            ss:PlayLocalSound(snd)
            HL.Environment.taskDelay(3, function()
                pcall(function()
                    snd:Destroy()
                end)
            end)
        end)
        if not ok then
            HL.ErrorHandler.capture("Utility", "playLocalSound", tostring(err), idStr)
            return false, tostring(err)
        end
        return true, nil
    end

    -- Đọc thông số người chơi thật một cách trung thực (không bịa nếu thiếu)
    function Utility.readPlayerSnapshot()
        local snap = {
            PlayerName = "N/A",
            DisplayName = "N/A",
            UserId = "N/A",
            CharacterState = "No Character",
            RigType = "Unknown",
            Health = "N/A",
            MaxHealth = "N/A",
            Level = "N/A",
            Currency = "N/A",
            Fragments = "N/A",
            Position = nil,
            PositionText = "N/A",
            PlaceId = "N/A",
            JobId = "N/A",
            Bounty = "N/A",
            Energy = "N/A",
            Experience = "N/A",
        }

        local g = HL.Environment.getGame()
        if g ~= nil then
            pcall(function()
                if g.PlaceId ~= nil then
                    snap.PlaceId = tostring(g.PlaceId)
                end
                if g.JobId ~= nil then
                    snap.JobId = tostring(g.JobId)
                end
            end)
        end

        local players = HL.Environment.getService("Players")
        if players == nil or players.LocalPlayer == nil then
            return snap
        end

        local lp = players.LocalPlayer
        pcall(function()
            snap.PlayerName = tostring(lp.Name or "N/A")
            snap.DisplayName = tostring(lp.DisplayName or snap.PlayerName)
            snap.UserId = tostring(lp.UserId or "N/A")
        end)

        -- Đọc Data hoặc leaderstats nếu trải nghiệm cung cấp
        pcall(function()
            local dataFolder = lp:FindFirstChild("Data") or lp:FindFirstChild("leaderstats")
            if dataFolder ~= nil then
                local lv = dataFolder:FindFirstChild("Level")
                local beli = dataFolder:FindFirstChild("Beli") or dataFolder:FindFirstChild("Money") or dataFolder:FindFirstChild("Cash")
                local frag = dataFolder:FindFirstChild("Fragments")
                local bounty = dataFolder:FindFirstChild("Bounty") or dataFolder:FindFirstChild("Honor")
                local energy = dataFolder:FindFirstChild("Energy") or dataFolder:FindFirstChild("Stamina")
                local expv = dataFolder:FindFirstChild("Experience") or dataFolder:FindFirstChild("Exp")
                if lv ~= nil and lv.Value ~= nil then
                    snap.Level = tostring(lv.Value)
                end
                if beli ~= nil and beli.Value ~= nil then
                    snap.Currency = HL.MathHelper.formatNumber(beli.Value)
                end
                if frag ~= nil and frag.Value ~= nil then
                    snap.Fragments = HL.MathHelper.formatNumber(frag.Value)
                end
                if bounty ~= nil and bounty.Value ~= nil then
                    snap.Bounty = HL.MathHelper.formatNumber(bounty.Value)
                end
                if energy ~= nil and energy.Value ~= nil then
                    snap.Energy = tostring(energy.Value)
                end
                if expv ~= nil and expv.Value ~= nil then
                    snap.Experience = tostring(expv.Value)
                end
            end
        end)

        local char = lp.Character
        if char ~= nil then
            snap.RigType = HL.DeviceManager.detectRigType(char)
            pcall(function()
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum ~= nil then
                    snap.Health = string.format("%.0f", tonumber(hum.Health) or 0)
                    snap.MaxHealth = string.format("%.0f", tonumber(hum.MaxHealth) or 0)
                    if (tonumber(hum.Health) or 0) <= 0 then
                        snap.CharacterState = "Defeated"
                    else
                        snap.CharacterState = "Alive"
                    end
                else
                    snap.CharacterState = "Loaded (No Humanoid)"
                end
                local hrp = char:FindFirstChild("HumanoidRootPart")
                if hrp ~= nil and hrp.Position ~= nil then
                    local p = hrp.Position
                    snap.Position = { X = p.X, Y = p.Y, Z = p.Z }
                    snap.PositionText = string.format("%.1f, %.1f, %.1f", p.X, p.Y, p.Z)
                end
            end)
        end

        return snap
    end

    -- Quét chỉ đọc sâu (APEX): duyệt cây lồng nhau có giới hạn visited/depth/results,
    -- khử trùng theo danh tính đối tượng, bỏ qua an toàn đối tượng đã bị xóa/lỗi.
    -- opts (tùy chọn): { maxVisited = 4000, maxDepth = 24, dedupe = true }
    function Utility.safeWorkspaceScan(filterFn, maxResults, opts)
        local ws = HL.Environment.getWorkspace()
        local out = {}
        if ws == nil then
            return out
        end
        local limit = math.max(1, math.floor(tonumber(maxResults) or 30))
        local options = type(opts) == "table" and opts or {}
        local maxVisited = math.max(limit, math.floor(tonumber(options.maxVisited) or 4000))
        local maxDepth = math.max(0, math.floor(tonumber(options.maxDepth) or 24))
        local seen = {}
        local visited = 0
        local stack = {}

        local function pushChildren(node, depth)
            local children = nil
            local okKids, resKids = pcall(function()
                return node:GetChildren()
            end)
            if okKids and type(resKids) == "table" then
                children = resKids
            end
            if children ~= nil then
                for i = #children, 1, -1 do
                    stack[#stack + 1] = { obj = children[i], depth = depth }
                end
            end
        end

        pushChildren(ws, 1)
        while #stack > 0 and #out < limit and visited < maxVisited do
            local item = stack[#stack]
            stack[#stack] = nil
            local obj = item.obj
            if obj ~= nil then
                if options.dedupe ~= false then
                    if seen[obj] then
                        obj = nil
                    else
                        seen[obj] = true
                    end
                end
            end
            if obj ~= nil then
                visited = visited + 1
                local matched = true
                if filterFn ~= nil then
                    local okFilter, resFilter = pcall(filterFn, obj)
                    matched = okFilter and (resFilter == true)
                    if not okFilter then
                        matched = false
                    end
                end
                if matched then
                    out[#out + 1] = obj
                end
                if item.depth < maxDepth and #out < limit and visited < maxVisited then
                    pushChildren(obj, item.depth + 1)
                end
            end
        end
        return out
    end

    function Utility.init()
        Utility._status = "IMPLEMENTED"
        return true
    end

    function Utility.stop()
        Utility.LoopManager.stopAll()
        Utility._status = "STOPPED"
        return true
    end

    function Utility.destroy()
        Utility.LoopManager.destroyAll()
        Utility._status = "DESTROYED"
        return true
    end

    function Utility.getStatus()
        return {
            name = Utility.Name,
            status = Utility._status,
            activeLoops = Utility.LoopManager.getActiveCount(),
        }
    end

    registerModule("Utility", Utility)
end

-- ============================================================================
-- 21. PERFORMANCE MONITOR
-- ============================================================================
do
    local PerformanceMonitor = {
        Name = "PerformanceMonitor",
        _fps = 0,
        _frameCount = 0,
        _accumTime = 0,
        _pingText = "UNAVAILABLE",
        _memoryText = "UNAVAILABLE",
        _renderConnId = nil,
        _sampleLoop = nil,
        _status = "NOT_STARTED",
    }

    local function readPingAndMemory()
        local stats = HL.Environment.getService("Stats")
        if stats ~= nil then
            local okMem, memMb = pcall(function()
                if type(stats.GetTotalMemoryUsageMb) == "function" then
                    return stats:GetTotalMemoryUsageMb()
                end
                return nil
            end)
            if okMem and type(memMb) == "number" then
                PerformanceMonitor._memoryText = string.format("%.1f MB", memMb)
            else
                PerformanceMonitor._memoryText = "UNAVAILABLE"
            end

            local okPing, pingMs = pcall(function()
                local net = stats.Network
                if net and net.ServerStatsItem then
                    local dataPing = net.ServerStatsItem["Data Ping"]
                    if dataPing and type(dataPing.GetValue) == "function" then
                        return dataPing:GetValue()
                    end
                end
                return nil
            end)
            if okPing and type(pingMs) == "number" then
                PerformanceMonitor._pingText = string.format("%.0f ms", pingMs)
            else
                PerformanceMonitor._pingText = "UNAVAILABLE"
            end
        else
            PerformanceMonitor._memoryText = "UNAVAILABLE"
            PerformanceMonitor._pingText = "UNAVAILABLE"
        end
    end

    function PerformanceMonitor.getMetrics()
        local logCounts = HL.Logger.getCounts()
        return {
            FPS = PerformanceMonitor._fps,
            Ping = PerformanceMonitor._pingText,
            Memory = PerformanceMonitor._memoryText,
            Uptime = HL.TimeHelper.formatDuration(HL.TimeHelper.getUptime()),
            ActiveConnections = HL.ConnectionManager.getActiveCount(),
            ActiveLoops = HL.Utility.LoopManager.getActiveCount(),
            ActiveTweens = HL.TweenEngine.getActiveCount(),
            Errors = logCounts.ERROR or 0,
            Warnings = logCounts.WARN or 0,
        }
    end

    function PerformanceMonitor.sampleNow()
        readPingAndMemory()
        if PerformanceMonitor._fps == 0 and HL.Environment.Mode == "HEADLESS_STANDALONE" then
            PerformanceMonitor._fps = 60
        end
        return PerformanceMonitor.getMetrics()
    end

    function PerformanceMonitor.init()
        PerformanceMonitor._status = "IMPLEMENTED"
        return true
    end

    function PerformanceMonitor.start()
        local rs = HL.Environment.getService("RunService")
        if rs ~= nil and (rs.RenderStepped or rs.Heartbeat) and PerformanceMonitor._renderConnId == nil then
            local sig = rs.RenderStepped or rs.Heartbeat
            PerformanceMonitor._renderConnId = HL.ConnectionManager.connect("PerformanceMonitor", sig, function(dt)
                PerformanceMonitor._frameCount = PerformanceMonitor._frameCount + 1
                PerformanceMonitor._accumTime = PerformanceMonitor._accumTime + (tonumber(dt) or 0.016)
                if PerformanceMonitor._accumTime >= 0.5 then
                    PerformanceMonitor._fps = math.floor((PerformanceMonitor._frameCount / PerformanceMonitor._accumTime) + 0.5)
                    PerformanceMonitor._frameCount = 0
                    PerformanceMonitor._accumTime = 0
                end
            end)
        else
            PerformanceMonitor._fps = 60
        end

        if PerformanceMonitor._sampleLoop == nil then
            PerformanceMonitor._sampleLoop = HL.Utility.LoopManager.createLoop(
                "PerfMonitorLoop",
                "PerformanceMonitor",
                HL.Constants.PERF_SAMPLE_INTERVAL_SEC,
                function()
                    readPingAndMemory()
                end
            )
            PerformanceMonitor._sampleLoop:start()
        end
        readPingAndMemory()
        return true
    end

    function PerformanceMonitor.stop()
        if PerformanceMonitor._renderConnId ~= nil then
            HL.ConnectionManager.disconnect(PerformanceMonitor._renderConnId)
            PerformanceMonitor._renderConnId = nil
        end
        if PerformanceMonitor._sampleLoop ~= nil then
            PerformanceMonitor._sampleLoop:stop()
        end
        PerformanceMonitor._status = "STOPPED"
        return true
    end

    function PerformanceMonitor.destroy()
        PerformanceMonitor.stop()
        if PerformanceMonitor._sampleLoop ~= nil then
            PerformanceMonitor._sampleLoop:destroy()
            PerformanceMonitor._sampleLoop = nil
        end
        PerformanceMonitor._status = "DESTROYED"
        return true
    end

    function PerformanceMonitor.getStatus()
        return {
            name = PerformanceMonitor.Name,
            status = PerformanceMonitor._status,
            metrics = PerformanceMonitor.getMetrics(),
        }
    end

    registerModule("PerformanceMonitor", PerformanceMonitor)
end

-- ============================================================================
-- 22. GUI FACTORY (20 Component Chuẩn BLOODLINE + StateManager Integration)
-- ============================================================================
do
    local GUIFactory = {
        Name = "GUIFactory",
        _controls = {},
        _searchable = {},
        _activeTooltip = nil,
        _status = "NOT_STARTED",
    }

    local Inst = function(cls, parent)
        return HL.Environment.InstanceNew(cls, parent)
    end
    local U2 = function(xs, xo, ys, yo)
        return HL.Environment.UDim2New(xs, xo, ys, yo)
    end
    local U1 = function(s, o)
        return HL.Environment.UDimNew(s, o)
    end
    local V2 = function(x, y)
        return HL.Environment.Vector2New(x, y)
    end
    local EnumItem = function(en, it, fb)
        return HL.Environment.EnumItem(en, it, fb)
    end
    local function getFont(weightName)
        return EnumItem("Font", weightName or "GothamMedium", weightName or "GothamMedium")
    end

    local function addCorner(obj, radius)
        local c = Inst("UICorner", obj)
        c.CornerRadius = U1(0, radius or 8)
        return c
    end

    local function addStroke(obj, role, thickness, trans, owner)
        local s = Inst("UIStroke", obj)
        s.Thickness = thickness or 1
        s.Transparency = trans or 0.35
        HL.ThemeManager.bind(s, { Color = role or "Border" }, owner or "GUIFactory")
        return s
    end

    local function addPadding(obj, top, right, bottom, left)
        local p = Inst("UIPadding", obj)
        p.PaddingTop = U1(0, top or 6)
        p.PaddingRight = U1(0, right or 8)
        p.PaddingBottom = U1(0, bottom or 6)
        p.PaddingLeft = U1(0, left or 8)
        return p
    end

    -- Kiểm soát ID trùng lặp và chuẩn hóa giao diện trả về của mọi component
    local function registerComponent(id, kind, instance, stateKey, opts)
        local compId = id or (kind .. "_" .. tostring(HL.TableHelper.count(GUIFactory._controls) + 1))
        if GUIFactory._controls[compId] ~= nil then
            HL.Logger.WARN("GUIFactory", "Phát hiện ID component trùng lặp: " .. compId .. " — tự động tạo hậu tố duy nhất")
            compId = compId .. "_" .. tostring(math.floor(os.clock() * 1000) % 10000)
        end

        local currentState = "Default"
        local isEnabled = (opts and opts.enabled ~= false)
        local lastError = nil
        local internalValue = opts and opts.defaultValue

        if type(stateKey) == "string" and stateKey ~= "" then
            if not HL.StateManager.has(stateKey) then
                HL.StateManager.register(stateKey, internalValue)
            else
                internalValue = HL.StateManager.get(stateKey, internalValue)
            end
        end

        local handle = {
            Id = compId,
            Kind = kind,
            Instance = instance,
            StateKey = stateKey,
            TabId = opts and opts.tabId or nil,
            Title = opts and (opts.title or opts.text or opts.name) or compId,
            _owner = "COMP_" .. compId,
            _onVisualState = opts and opts.onVisualState or nil,
            _onSetValue = opts and opts.onSetValue or nil,
            _onSetEnabled = opts and opts.onSetEnabled or nil,
            _onDestroy = opts and opts.onDestroy or nil,
        }

        function handle:GetState()
            return currentState
        end

        function handle:SetState(stateName)
            currentState = stateName or "Default"
            if type(handle._onVisualState) == "function" then
                HL.ErrorHandler.safeCall("GUIFactory", "SetState:" .. compId, function()
                    handle._onVisualState(currentState, lastError)
                end, compId)
            end
        end

        function handle:GetValue()
            if type(stateKey) == "string" and stateKey ~= "" then
                return HL.StateManager.get(stateKey)
            end
            return internalValue
        end

        function handle:SetValue(val, silent)
            internalValue = val
            if type(stateKey) == "string" and stateKey ~= "" then
                local ok, err = HL.StateManager.set(stateKey, val, compId)
                if not ok then
                    handle:SetError(err)
                    return false
                end
            end
            if lastError ~= nil then
                lastError = nil
                handle:SetState(isEnabled and "Default" or "Disabled")
            end
            if type(handle._onSetValue) == "function" then
                handle._onSetValue(val, silent == true)
            end
            if not silent and opts and type(opts.callback) == "function" then
                HL.ErrorHandler.safeCall("GUIFactory", "Callback:" .. compId, function()
                    opts.callback(val, handle)
                end, compId)
            end
            return true
        end

        function handle:SetVisible(visible)
            if instance ~= nil then
                pcall(function()
                    instance.Visible = (visible == true)
                end)
            end
        end

        function handle:SetEnabled(enabled)
            isEnabled = (enabled == true)
            if type(handle._onSetEnabled) == "function" then
                handle._onSetEnabled(isEnabled)
            end
            handle:SetState(isEnabled and (lastError and "Error" or "Default") or "Disabled")
        end

        function handle:SetError(errMsg)
            lastError = errMsg
            if errMsg ~= nil and errMsg ~= "" then
                handle:SetState("Error")
            else
                handle:SetState(isEnabled and "Default" or "Disabled")
            end
        end

        function handle:Destroy()
            HL.ConnectionManager.disconnectByOwner(handle._owner)
            HL.TweenEngine.cancelByOwner(handle._owner)
            HL.ThemeManager.unbindByOwner(handle._owner)
            HL.StateManager.unsubscribeByOwner(handle._owner)
            if type(handle._onDestroy) == "function" then
                pcall(handle._onDestroy)
            end
            if instance ~= nil then
                HL.ThemeManager.unbindTree(instance)
                pcall(function()
                    instance:Destroy()
                end)
            end
            GUIFactory._controls[compId] = nil
            for i = #GUIFactory._searchable, 1, -1 do
                if GUIFactory._searchable[i].id == compId then
                    table.remove(GUIFactory._searchable, i)
                end
            end
        end

        if type(stateKey) == "string" and stateKey ~= "" then
            HL.StateManager.subscribe(stateKey, handle._owner, function(newVal, _, source)
                if source ~= compId then
                    internalValue = newVal
                    if type(handle._onSetValue) == "function" then
                        handle._onSetValue(newVal, true)
                    end
                end
            end)
        end

        GUIFactory._controls[compId] = handle
        if opts and opts.searchable ~= false and opts.title then
            GUIFactory._searchable[#GUIFactory._searchable + 1] = {
                id = compId,
                kind = kind,
                title = tostring(opts.title),
                tabId = opts.tabId,
                handle = handle,
            }
        end
        return handle
    end

    local function bindHoverAndPress(hitTarget, handle, bgObj, strokeObj, defaultRole, hoverRole, activeRole)
        if hitTarget == nil then
            return
        end
        HL.ConnectionManager.connect(handle._owner, hitTarget.MouseEnter, function()
            if handle:GetState() ~= "Disabled" and handle:GetState() ~= "Error" then
                handle:SetState("Hover")
                if bgObj then
                    HL.TweenEngine.play(bgObj, 0.14, { BackgroundColor3 = HL.ThemeManager.getColor(hoverRole or "PanelHover") }, { owner = handle._owner })
                end
            end
        end)
        HL.ConnectionManager.connect(handle._owner, hitTarget.MouseLeave, function()
            if handle:GetState() ~= "Disabled" and handle:GetState() ~= "Error" then
                handle:SetState("Default")
                if bgObj then
                    HL.TweenEngine.play(bgObj, 0.14, { BackgroundColor3 = HL.ThemeManager.getColor(defaultRole or "Panel") }, { owner = handle._owner })
                end
            end
        end)
        HL.ConnectionManager.connect(handle._owner, hitTarget.InputBegan, function(input)
            local uType = input and input.UserInputType
            if uType == EnumItem("UserInputType", "MouseButton1", "MouseButton1") or uType == EnumItem("UserInputType", "Touch", "Touch") then
                if handle:GetState() ~= "Disabled" and strokeObj then
                    handle:SetState("Active")
                    HL.TweenEngine.play(strokeObj, 0.1, { Color = HL.ThemeManager.getColor(activeRole or "Primary") }, { owner = handle._owner })
                end
            end
        end)
        HL.ConnectionManager.connect(handle._owner, hitTarget.InputEnded, function()
            if handle:GetState() == "Active" then
                handle:SetState("Default")
                if strokeObj then
                    HL.TweenEngine.play(strokeObj, 0.15, { Color = HL.ThemeManager.getColor("Border") }, { owner = handle._owner })
                end
            end
        end)
    end

    function GUIFactory.getSearchableControls()
        return GUIFactory._searchable
    end

    -- 1. createWindow
    function GUIFactory.createWindow(opts)
        local options = opts or {}
        local parentGui = options.parent
        local w = options.width or HL.Constants.WINDOW_WIDTH
        local h = options.height or HL.Constants.WINDOW_HEIGHT

        local screenGui = Inst("ScreenGui", parentGui)
        screenGui.Name = options.name or "HL_TEAM_NIGHTFALL_ULTIMATE"
        screenGui.IgnoreGuiInset = true
        screenGui.ResetOnSpawn = false
        screenGui.ZIndexBehavior = EnumItem("ZIndexBehavior", "Sibling", "Sibling")
        screenGui.DisplayOrder = 500

        local mainFrame = Inst("Frame", screenGui)
        mainFrame.Name = "MainWindow"
        mainFrame.AnchorPoint = V2(0.5, 0.5)
        mainFrame.Position = U2(0.5, 0, 0.5, 0)
        mainFrame.Size = U2(0, w, 0, h)
        mainFrame.BorderSizePixel = 0
        mainFrame.ClipsDescendants = true
        addCorner(mainFrame, 12)
        local mainStroke = addStroke(mainFrame, "Primary", 1.5, 0.35, "GUI_Window")
        HL.ThemeManager.bind(mainFrame, { BackgroundColor3 = "Background" }, "GUI_Window")

        local uiScale = Inst("UIScale", mainFrame)
        uiScale.Scale = HL.DeviceManager.computeResponsiveScale(w, h)

        -- Viền RGB tinh tế trên cùng
        local topAccent = Inst("Frame", mainFrame)
        topAccent.Name = "BloodlineTopAccent"
        topAccent.Size = U2(1, 0, 0, 2)
        topAccent.BackgroundColor3 = HL.Environment.Color3FromHex("#FFFFFF")
        topAccent.BorderSizePixel = 0
        topAccent.ZIndex = 5
        local grad = Inst("UIGradient", topAccent)
        grad.Color = HL.Environment.ColorSequenceNew({
            HL.Environment.ColorSequenceKeypointNew(0, HL.Environment.Color3FromHex("#FF3155")),
            HL.Environment.ColorSequenceKeypointNew(0.5, HL.Environment.Color3FromHex("#8B5CF6")),
            HL.Environment.ColorSequenceKeypointNew(1, HL.Environment.Color3FromHex("#22D3EE")),
        })

        local winObj = {
            ScreenGui = screenGui,
            MainFrame = mainFrame,
            UIScale = uiScale,
            Stroke = mainStroke,
        }
        return registerComponent(options.id or "MainWindow", "Window", screenGui, nil, {
            searchable = false,
            defaultValue = true,
            onSetValue = function(v)
                mainFrame.Visible = (v == true)
            end,
            onDestroy = function()
                winObj = nil
            end,
        }),
            winObj
    end

    -- 2. createTab
    function GUIFactory.createTab(opts)
        local options = opts or {}
        local tabId = options.id or "TAB"
        local sidebarParent = options.sidebarParent
        local contentParent = options.contentParent

        local navBtn = Inst("TextButton", sidebarParent)
        navBtn.Name = "TabBtn_" .. tabId
        navBtn.Size = U2(1, 0, 0, 32)
        navBtn.AutoButtonColor = false
        navBtn.BorderSizePixel = 0
        navBtn.Text = ""
        addCorner(navBtn, 7)
        HL.ThemeManager.bind(navBtn, { BackgroundColor3 = "Secondary" }, "TAB_" .. tabId)

        local indicator = Inst("Frame", navBtn)
        indicator.Size = U2(0, 3, 0.65, 0)
        indicator.AnchorPoint = V2(0, 0.5)
        indicator.Position = U2(0, 3, 0.5, 0)
        indicator.BorderSizePixel = 0
        indicator.Visible = false
        addCorner(indicator, 2)
        HL.ThemeManager.bind(indicator, { BackgroundColor3 = "Purple" }, "TAB_" .. tabId)

        local navLabel = Inst("TextLabel", navBtn)
        navLabel.Size = U2(1, -14, 1, 0)
        navLabel.Position = U2(0, 10, 0, 0)
        navLabel.BackgroundTransparency = 1
        navLabel.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        navLabel.Text = string.format("%s %s", options.icon or "[*]", options.title or tabId)
        navLabel.TextSize = 11
        navLabel.Font = getFont("GothamBold")
        HL.ThemeManager.bind(navLabel, { TextColor3 = "Muted" }, "TAB_" .. tabId)

        local pageFrame = Inst("Frame", contentParent)
        pageFrame.Name = "TabPage_" .. tabId
        pageFrame.Size = U2(1, 0, 1, 0)
        pageFrame.BackgroundTransparency = 1
        pageFrame.Visible = false

        -- Header mô tả của mỗi Tab
        local headerBox = Inst("Frame", pageFrame)
        headerBox.Size = U2(1, 0, 0, 48)
        headerBox.BorderSizePixel = 0
        addCorner(headerBox, 8)
        addStroke(headerBox, "Border", 1, 0.45, "TAB_" .. tabId)
        HL.ThemeManager.bind(headerBox, { BackgroundColor3 = "Secondary" }, "TAB_" .. tabId)

        local titleLbl = Inst("TextLabel", headerBox)
        titleLbl.Position = U2(0, 12, 0, 6)
        titleLbl.Size = U2(1, -24, 0, 18)
        titleLbl.BackgroundTransparency = 1
        titleLbl.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        titleLbl.Text = string.format("%s  %s", options.icon or "[*]", options.title or tabId)
        titleLbl.TextSize = 14
        titleLbl.Font = getFont("GothamBold")
        HL.ThemeManager.bind(titleLbl, { TextColor3 = "Text" }, "TAB_" .. tabId)

        local descLbl = Inst("TextLabel", headerBox)
        descLbl.Position = U2(0, 12, 0, 24)
        descLbl.Size = U2(1, -24, 0, 18)
        descLbl.BackgroundTransparency = 1
        descLbl.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        descLbl.Text = options.desc or ""
        descLbl.TextSize = 11
        descLbl.Font = getFont("Gotham")
        HL.ThemeManager.bind(descLbl, { TextColor3 = "Muted" }, "TAB_" .. tabId)

        local scroll = Inst("ScrollingFrame", pageFrame)
        scroll.Name = "TabScroll_" .. tabId
        scroll.Position = U2(0, 0, 0, 56)
        scroll.Size = U2(1, 0, 1, -56)
        scroll.BackgroundTransparency = 1
        scroll.BorderSizePixel = 0
        scroll.ScrollBarThickness = 4
        scroll.CanvasSize = U2(0, 0, 0, 0)
        scroll.AutomaticCanvasSize = EnumItem("AutomaticSize", "Y", "Y")
        HL.ThemeManager.bind(scroll, { ScrollBarImageColor3 = "Primary" }, "TAB_" .. tabId)

        local layout = Inst("UIListLayout", scroll)
        layout.Padding = U1(0, 8)
        layout.SortOrder = EnumItem("SortOrder", "LayoutOrder", "LayoutOrder")
        addPadding(scroll, 2, 6, 8, 2)

        HL.ConnectionManager.connect("TAB_" .. tabId, layout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
            pcall(function()
                scroll.CanvasSize = U2(0, 0, 0, (layout.AbsoluteContentSize.Y or 0) + 16)
            end)
        end)

        local handle = registerComponent("Tab_" .. tabId, "Tab", pageFrame, nil, {
            title = options.title or tabId,
            tabId = tabId,
            searchable = false,
            defaultValue = false,
            onSetValue = function(active)
                pageFrame.Visible = (active == true)
                indicator.Visible = (active == true)
                -- Dọn binding cũ của chính handle trước khi gắn lại để không nhân đôi mỗi lần chuyển tab.
                HL.ThemeManager.unbindByOwner("COMP_Tab_" .. tabId)
                HL.ThemeManager.bind(navBtn, { BackgroundColor3 = active and "PanelHover" or "Secondary" }, "COMP_Tab_" .. tabId)
                HL.ThemeManager.bind(navLabel, { TextColor3 = active and "Text" or "Muted" }, "COMP_Tab_" .. tabId)
            end,
            onDestroy = function()
                HL.ConnectionManager.disconnectByOwner("TAB_" .. tabId)
                HL.ThemeManager.unbindByOwner("TAB_" .. tabId)
                navBtn:Destroy()
            end,
        })

        handle.NavButton = navBtn
        handle.Container = scroll
        handle.Page = pageFrame

        HL.ConnectionManager.connect(handle._owner, navBtn.MouseButton1Click, function()
            if type(options.onSelect) == "function" then
                options.onSelect(tabId)
            end
        end)

        return handle
    end

    -- 3. createSection
    function GUIFactory.createSection(opts)
        local options = opts or {}
        local card = Inst("Frame", options.parent)
        card.Name = "Section_" .. HL.StringHelper.sanitizeKey(options.title or "Section")
        card.Size = U2(1, 0, 0, 40)
        card.AutomaticSize = EnumItem("AutomaticSize", "Y", "Y")
        card.BorderSizePixel = 0
        addCorner(card, 9)
        addStroke(card, "Border", 1, 0.45, "SEC_" .. tostring(options.title))
        addPadding(card, 10, 10, 10, 10)
        HL.ThemeManager.bind(card, { BackgroundColor3 = "Secondary" }, "SEC_" .. tostring(options.title))

        local list = Inst("UIListLayout", card)
        list.Padding = U1(0, 6)
        list.SortOrder = EnumItem("SortOrder", "LayoutOrder", "LayoutOrder")

        local titleLbl = Inst("TextLabel", card)
        titleLbl.Size = U2(1, 0, 0, 20)
        titleLbl.BackgroundTransparency = 1
        titleLbl.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        titleLbl.Text = string.upper(tostring(options.title or "SECTION"))
        titleLbl.TextSize = 11
        titleLbl.Font = getFont("GothamBold")
        HL.ThemeManager.bind(titleLbl, { TextColor3 = "Primary" }, "SEC_" .. tostring(options.title))

        local handle = registerComponent(options.id, "Section", card, nil, {
            title = options.title,
            tabId = options.tabId,
            searchable = false,
            defaultValue = true,
        })
        handle.Container = card
        return handle
    end

    -- 4. createToggle
    function GUIFactory.createToggle(opts)
        local options = opts or {}
        local row = Inst("Frame", options.parent)
        row.Size = U2(1, 0, 0, 34)
        row.BorderSizePixel = 0
        addCorner(row, 7)
        local stroke = addStroke(row, "Border", 1, 0.55)
        HL.ThemeManager.bind(row, { BackgroundColor3 = "Panel" })

        local btn = Inst("TextButton", row)
        btn.Size = U2(1, 0, 1, 0)
        btn.BackgroundTransparency = 1
        btn.Text = ""

        local lbl = Inst("TextLabel", row)
        lbl.Position = U2(0, 10, 0, 0)
        lbl.Size = U2(1, -64, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        lbl.Text = tostring(options.title or "Toggle")
        lbl.TextSize = 12
        lbl.Font = getFont("GothamMedium")
        HL.ThemeManager.bind(lbl, { TextColor3 = "Text" })

        local pill = Inst("Frame", row)
        pill.AnchorPoint = V2(1, 0.5)
        pill.Position = U2(1, -10, 0.5, 0)
        pill.Size = U2(0, 38, 0, 20)
        pill.BorderSizePixel = 0
        addCorner(pill, 10)

        local knob = Inst("Frame", pill)
        knob.AnchorPoint = V2(0, 0.5)
        knob.Size = U2(0, 14, 0, 14)
        knob.BorderSizePixel = 0
        addCorner(knob, 7)
        HL.ThemeManager.bind(knob, { BackgroundColor3 = "Text" })

        local handle
        handle = registerComponent(options.id, "Toggle", row, options.stateKey, {
            title = options.title,
            tabId = options.tabId,
            defaultValue = options.default == true,
            callback = options.callback,
            onSetValue = function(v, silent)
                local on = (v == true)
                local targetColor = HL.ThemeManager.getColor(on and "Purple" or "Secondary")
                local targetPos = on and U2(1, -17, 0.5, 0) or U2(0, 3, 0.5, 0)
                if silent then
                    pill.BackgroundColor3 = targetColor
                    knob.Position = targetPos
                else
                    local ownerTag = handle and handle._owner or "Toggle"
                    HL.TweenEngine.play(pill, 0.16, { BackgroundColor3 = targetColor }, { owner = ownerTag })
                    HL.TweenEngine.play(knob, 0.16, { Position = targetPos }, { owner = ownerTag })
                end
            end,
            onVisualState = function(st)
                if st == "Disabled" then
                    HL.ThemeManager.bind(lbl, { TextColor3 = "Muted" })
                    stroke.Color = HL.ThemeManager.getColor("Border")
                elseif st == "Error" then
                    stroke.Color = HL.ThemeManager.getColor("Error")
                else
                    HL.ThemeManager.bind(lbl, { TextColor3 = "Text" })
                    stroke.Color = HL.ThemeManager.getColor(st == "Active" and "Primary" or "Border")
                end
            end,
        })

        handle:SetValue(handle:GetValue() == true, true)
        bindHoverAndPress(btn, handle, row, stroke, "Panel", "PanelHover", "Primary")
        HL.ConnectionManager.connect(handle._owner, btn.MouseButton1Click, function()
            if handle:GetState() ~= "Disabled" then
                handle:SetValue(not (handle:GetValue() == true), false)
            end
        end)
        return handle
    end

    -- 5. createSlider
    function GUIFactory.createSlider(opts)
        local options = opts or {}
        local minV = tonumber(options.min) or 0
        local maxV = tonumber(options.max) or 100
        local stepV = tonumber(options.step) or 1
        local defV = tonumber(options.default) or minV

        local box = Inst("Frame", options.parent)
        box.Size = U2(1, 0, 0, 48)
        box.BorderSizePixel = 0
        addCorner(box, 7)
        local stroke = addStroke(box, "Border", 1, 0.55)
        HL.ThemeManager.bind(box, { BackgroundColor3 = "Panel" })

        local lbl = Inst("TextLabel", box)
        lbl.Position = U2(0, 10, 0, 4)
        lbl.Size = U2(0.7, 0, 0, 18)
        lbl.BackgroundTransparency = 1
        lbl.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        lbl.Text = tostring(options.title or "Slider")
        lbl.TextSize = 12
        lbl.Font = getFont("GothamMedium")
        HL.ThemeManager.bind(lbl, { TextColor3 = "Text" })

        local valLbl = Inst("TextLabel", box)
        valLbl.Position = U2(0.7, -10, 0, 4)
        valLbl.Size = U2(0.3, 0, 0, 18)
        valLbl.BackgroundTransparency = 1
        valLbl.TextXAlignment = EnumItem("TextXAlignment", "Right", "Right")
        valLbl.TextSize = 11
        valLbl.Font = getFont("GothamBold")
        HL.ThemeManager.bind(valLbl, { TextColor3 = "Cyan" })

        local track = Inst("TextButton", box)
        track.Position = U2(0, 10, 0, 29)
        track.Size = U2(1, -20, 0, 8)
        track.AutoButtonColor = false
        track.Text = ""
        track.BorderSizePixel = 0
        addCorner(track, 4)
        HL.ThemeManager.bind(track, { BackgroundColor3 = "Secondary" })

        local fill = Inst("Frame", track)
        fill.Size = U2(0, 0, 1, 0)
        fill.BorderSizePixel = 0
        addCorner(fill, 4)
        HL.ThemeManager.bind(fill, { BackgroundColor3 = "Primary" })

        local function snapVal(raw)
            local clamped = HL.MathHelper.clamp(raw, minV, maxV)
            local steps = math.floor(((clamped - minV) / stepV) + 0.5)
            return HL.MathHelper.round(HL.MathHelper.clamp(minV + steps * stepV, minV, maxV), 3)
        end

        local handle = registerComponent(options.id, "Slider", box, options.stateKey, {
            title = options.title,
            tabId = options.tabId,
            defaultValue = snapVal(defV),
            callback = options.callback,
            onSetValue = function(v)
                local num = snapVal(tonumber(v) or minV)
                local ratio = (maxV == minV) and 0 or ((num - minV) / (maxV - minV))
                fill.Size = U2(HL.MathHelper.clamp(ratio, 0, 1), 0, 1, 0)
                valLbl.Text = tostring(num) .. (options.suffix or "")
            end,
            onVisualState = function(st)
                stroke.Color = HL.ThemeManager.getColor(st == "Error" and "Error" or (st == "Active" and "Primary" or "Border"))
            end,
        })

        handle:SetValue(handle:GetValue(), true)

        local sliding = false
        local function applyFromPosX(posX)
            local absPos = track.AbsolutePosition and track.AbsolutePosition.X or 0
            local absSize = track.AbsoluteSize and track.AbsoluteSize.X or 0
            if absSize <= 1 then
                return
            end
            local ratio = HL.MathHelper.clamp((posX - absPos) / absSize, 0, 1)
            handle:SetValue(snapVal(minV + (maxV - minV) * ratio), false)
        end

        HL.ConnectionManager.connect(handle._owner, track.InputBegan, function(input)
            if handle:GetState() == "Disabled" then
                return
            end
            local uType = input and input.UserInputType
            if uType == EnumItem("UserInputType", "MouseButton1", "MouseButton1") or uType == EnumItem("UserInputType", "Touch", "Touch") then
                sliding = true
                handle:SetState("Active")
                applyFromPosX(input.Position and input.Position.X or 0)
            end
        end)

        local uis = HL.Environment.getService("UserInputService")
        if uis ~= nil then
            HL.ConnectionManager.connect(handle._owner, uis.InputChanged, function(input)
                if not sliding then
                    return
                end
                local uType = input and input.UserInputType
                if uType == EnumItem("UserInputType", "MouseMovement", "MouseMovement") or uType == EnumItem("UserInputType", "Touch", "Touch") then
                    applyFromPosX(input.Position and input.Position.X or 0)
                end
            end)
            HL.ConnectionManager.connect(handle._owner, uis.InputEnded, function(input)
                local uType = input and input.UserInputType
                if uType == EnumItem("UserInputType", "MouseButton1", "MouseButton1") or uType == EnumItem("UserInputType", "Touch", "Touch") then
                    if sliding then
                        sliding = false
                        handle:SetState("Default")
                    end
                end
            end)
        end
        return handle
    end

    -- 6. createDropdown
    function GUIFactory.createDropdown(opts)
        local options = opts or {}
        local items = options.options or {}
        local isOpen = false

        local wrap = Inst("Frame", options.parent)
        wrap.Size = U2(1, 0, 0, 36)
        wrap.AutomaticSize = EnumItem("AutomaticSize", "Y", "Y")
        wrap.BorderSizePixel = 0
        addCorner(wrap, 7)
        local stroke = addStroke(wrap, "Border", 1, 0.55)
        HL.ThemeManager.bind(wrap, { BackgroundColor3 = "Panel" })

        local layout = Inst("UIListLayout", wrap)
        layout.Padding = U1(0, 4)

        local headerBtn = Inst("TextButton", wrap)
        headerBtn.Size = U2(1, 0, 0, 34)
        headerBtn.BackgroundTransparency = 1
        headerBtn.Text = ""

        local titleLbl = Inst("TextLabel", headerBtn)
        titleLbl.Position = U2(0, 10, 0, 0)
        titleLbl.Size = U2(0.55, 0, 1, 0)
        titleLbl.BackgroundTransparency = 1
        titleLbl.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        titleLbl.Text = tostring(options.title or "Dropdown")
        titleLbl.TextSize = 12
        titleLbl.Font = getFont("GothamMedium")
        HL.ThemeManager.bind(titleLbl, { TextColor3 = "Text" })

        local selLbl = Inst("TextLabel", headerBtn)
        selLbl.Position = U2(0.55, -10, 0, 0)
        selLbl.Size = U2(0.45, 0, 1, 0)
        selLbl.BackgroundTransparency = 1
        selLbl.TextXAlignment = EnumItem("TextXAlignment", "Right", "Right")
        selLbl.TextSize = 11
        selLbl.Font = getFont("GothamBold")
        HL.ThemeManager.bind(selLbl, { TextColor3 = "Cyan" })

        local listBox = Inst("Frame", wrap)
        listBox.Size = U2(1, 0, 0, 0)
        listBox.AutomaticSize = EnumItem("AutomaticSize", "Y", "Y")
        listBox.Visible = false
        listBox.BorderSizePixel = 0
        HL.ThemeManager.bind(listBox, { BackgroundColor3 = "Secondary" })
        addPadding(listBox, 4, 6, 6, 6)
        local listLay = Inst("UIListLayout", listBox)
        listLay.Padding = U1(0, 4)

        local handle
        local itemConnIds = {}
        local function rebuildItems(newItems)
            items = newItems or items
            for i = 1, #itemConnIds do
                HL.ConnectionManager.disconnect(itemConnIds[i])
            end
            itemConnIds = {}
            for _, ch in ipairs(listBox:GetChildren()) do
                if ch:IsA("TextButton") then
                    HL.ThemeManager.unbindTree(ch)
                    ch:Destroy()
                end
            end
            for i = 1, #items do
                local optVal = items[i]
                local itemBtn = Inst("TextButton", listBox)
                itemBtn.Size = U2(1, 0, 0, 26)
                itemBtn.BorderSizePixel = 0
                itemBtn.Text = tostring(optVal)
                itemBtn.TextSize = 11
                itemBtn.Font = getFont("Gotham")
                addCorner(itemBtn, 5)
                HL.ThemeManager.bind(itemBtn, { BackgroundColor3 = "Panel", TextColor3 = "Text" }, handle._owner)
                local cId = HL.ConnectionManager.connect(handle._owner, itemBtn.MouseButton1Click, function()
                    isOpen = false
                    listBox.Visible = false
                    handle:SetValue(optVal, false)
                end)
                if cId then
                    itemConnIds[#itemConnIds + 1] = cId
                end
            end
        end

        handle = registerComponent(options.id, "Dropdown", wrap, options.stateKey, {
            title = options.title,
            tabId = options.tabId,
            defaultValue = options.default or items[1] or "",
            callback = options.callback,
            onSetValue = function(v)
                selLbl.Text = tostring(v or "") .. " [v]"
            end,
        })
        handle.SetOptions = rebuildItems
        rebuildItems(items)
        handle:SetValue(handle:GetValue(), true)

        bindHoverAndPress(headerBtn, handle, wrap, stroke, "Panel", "PanelHover", "Primary")
        HL.ConnectionManager.connect(handle._owner, headerBtn.MouseButton1Click, function()
            if handle:GetState() ~= "Disabled" then
                isOpen = not isOpen
                listBox.Visible = isOpen
            end
        end)
        return handle
    end

    -- 7. createMultiDropdown
    function GUIFactory.createMultiDropdown(opts)
        local options = opts or {}
        local items = options.options or {}
        local isOpen = false

        local wrap = Inst("Frame", options.parent)
        wrap.Size = U2(1, 0, 0, 36)
        wrap.AutomaticSize = EnumItem("AutomaticSize", "Y", "Y")
        wrap.BorderSizePixel = 0
        addCorner(wrap, 7)
        local stroke = addStroke(wrap, "Border", 1, 0.55)
        HL.ThemeManager.bind(wrap, { BackgroundColor3 = "Panel" })
        Inst("UIListLayout", wrap).Padding = U1(0, 4)

        local headerBtn = Inst("TextButton", wrap)
        headerBtn.Size = U2(1, 0, 0, 34)
        headerBtn.BackgroundTransparency = 1
        headerBtn.Text = ""

        local titleLbl = Inst("TextLabel", headerBtn)
        titleLbl.Position = U2(0, 10, 0, 0)
        titleLbl.Size = U2(0.55, 0, 1, 0)
        titleLbl.BackgroundTransparency = 1
        titleLbl.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        titleLbl.Text = tostring(options.title or "MultiSelect")
        titleLbl.TextSize = 12
        titleLbl.Font = getFont("GothamMedium")
        HL.ThemeManager.bind(titleLbl, { TextColor3 = "Text" })

        local selLbl = Inst("TextLabel", headerBtn)
        selLbl.Position = U2(0.55, -10, 0, 0)
        selLbl.Size = U2(0.45, 0, 1, 0)
        selLbl.BackgroundTransparency = 1
        selLbl.TextXAlignment = EnumItem("TextXAlignment", "Right", "Right")
        selLbl.TextSize = 11
        selLbl.Font = getFont("GothamBold")
        HL.ThemeManager.bind(selLbl, { TextColor3 = "Purple" })

        local listBox = Inst("Frame", wrap)
        listBox.Size = U2(1, 0, 0, 0)
        listBox.AutomaticSize = EnumItem("AutomaticSize", "Y", "Y")
        listBox.Visible = false
        listBox.BorderSizePixel = 0
        HL.ThemeManager.bind(listBox, { BackgroundColor3 = "Secondary" })
        addPadding(listBox, 4, 6, 6, 6)
        Inst("UIListLayout", listBox).Padding = U1(0, 4)

        local handle
        local itemBtns = {}

        local function refreshBadges(mapVal)
            local count = 0
            for _, v in pairs(mapVal or {}) do
                if v then
                    count = count + 1
                end
            end
            selLbl.Text = tostring(count) .. " đã chọn [v]"
            for optName, btnObj in pairs(itemBtns) do
                local active = (mapVal and mapVal[optName] == true)
                btnObj.Text = (active and "[x] " or "[ ] ") .. tostring(optName)
                HL.ThemeManager.bind(btnObj, { TextColor3 = active and "Success" or "Text" })
            end
        end

        handle = registerComponent(options.id, "MultiDropdown", wrap, options.stateKey, {
            title = options.title,
            tabId = options.tabId,
            defaultValue = options.default or {},
            callback = options.callback,
            onSetValue = function(v)
                refreshBadges(v)
            end,
        })

        for i = 1, #items do
            local optVal = items[i]
            local b = Inst("TextButton", listBox)
            b.Size = U2(1, 0, 0, 26)
            b.BorderSizePixel = 0
            b.TextSize = 11
            b.Font = getFont("Gotham")
            addCorner(b, 5)
            HL.ThemeManager.bind(b, { BackgroundColor3 = "Panel" })
            itemBtns[optVal] = b
            HL.ConnectionManager.connect(handle._owner, b.MouseButton1Click, function()
                local cur = HL.TableHelper.deepCopy(handle:GetValue() or {})
                cur[optVal] = not (cur[optVal] == true)
                handle:SetValue(cur, false)
            end)
        end

        refreshBadges(handle:GetValue())
        bindHoverAndPress(headerBtn, handle, wrap, stroke, "Panel", "PanelHover", "Purple")
        HL.ConnectionManager.connect(handle._owner, headerBtn.MouseButton1Click, function()
            if handle:GetState() ~= "Disabled" then
                isOpen = not isOpen
                listBox.Visible = isOpen
            end
        end)
        return handle
    end

    -- 8. createButton
    function GUIFactory.createButton(opts)
        local options = opts or {}
        local btn = Inst("TextButton", options.parent)
        btn.Size = U2(1, 0, 0, options.height or 34)
        btn.AutoButtonColor = false
        btn.BorderSizePixel = 0
        btn.Text = tostring(options.title or options.text or "Button")
        btn.TextSize = 12
        btn.Font = getFont("GothamBold")
        addCorner(btn, 7)
        local accentRole = options.accentRole or "Primary"
        local stroke = addStroke(btn, accentRole, 1, 0.35)
        HL.ThemeManager.bind(btn, { BackgroundColor3 = options.bgRole or "Panel", TextColor3 = "Text" })

        local handle = registerComponent(options.id, "Button", btn, nil, {
            title = options.title or options.text,
            tabId = options.tabId,
            defaultValue = 0,
            callback = options.callback,
            onVisualState = function(st)
                if st == "Disabled" then
                    HL.ThemeManager.bind(btn, { TextColor3 = "Muted" })
                else
                    HL.ThemeManager.bind(btn, { TextColor3 = "Text" })
                end
            end,
        })

        bindHoverAndPress(btn, handle, btn, stroke, options.bgRole or "Panel", "PanelHover", accentRole)
        HL.ConnectionManager.connect(handle._owner, btn.MouseButton1Click, function()
            if handle:GetState() ~= "Disabled" then
                local clicks = (tonumber(handle:GetValue()) or 0) + 1
                handle:SetValue(clicks, false)
            end
        end)
        return handle
    end

    -- 9. createTextBox
    function GUIFactory.createTextBox(opts)
        local options = opts or {}
        local row = Inst("Frame", options.parent)
        row.Size = U2(1, 0, 0, 36)
        row.BorderSizePixel = 0
        addCorner(row, 7)
        local stroke = addStroke(row, "Border", 1, 0.5)
        HL.ThemeManager.bind(row, { BackgroundColor3 = "Panel" })

        local lbl = Inst("TextLabel", row)
        lbl.Position = U2(0, 10, 0, 0)
        lbl.Size = U2(0.42, 0, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        lbl.Text = tostring(options.title or "Input")
        lbl.TextSize = 12
        lbl.Font = getFont("GothamMedium")
        HL.ThemeManager.bind(lbl, { TextColor3 = "Text" })

        local inputBox = Inst("TextBox", row)
        inputBox.Position = U2(0.44, 0, 0, 4)
        inputBox.Size = U2(0.56, -8, 1, -8)
        inputBox.ClearTextOnFocus = (options.clearOnFocus == true)
        inputBox.PlaceholderText = tostring(options.placeholder or "Nhập giá trị...")
        inputBox.TextSize = 11
        inputBox.Font = getFont("Gotham")
        addCorner(inputBox, 5)
        HL.ThemeManager.bind(inputBox, { BackgroundColor3 = "Secondary", TextColor3 = "Text", PlaceholderColor3 = "Muted" })

        local handle = registerComponent(options.id, "TextBox", row, options.stateKey, {
            title = options.title,
            tabId = options.tabId,
            defaultValue = tostring(options.default or ""),
            callback = options.callback,
            onSetValue = function(v)
                inputBox.Text = tostring(v or "")
            end,
            onVisualState = function(st)
                stroke.Color = HL.ThemeManager.getColor(st == "Error" and "Error" or "Border")
            end,
        })

        handle:SetValue(handle:GetValue(), true)
        HL.ConnectionManager.connect(handle._owner, inputBox.FocusLost, function(enterPressed)
            handle:SetValue(inputBox.Text, false)
            if enterPressed and type(options.onSubmit) == "function" then
                HL.ErrorHandler.safeCall(handle._owner, "TextBoxSubmit", function()
                    options.onSubmit(inputBox.Text)
                end, handle.Id)
            end
        end)
        return handle
    end

    -- 10. createSearchBox
    function GUIFactory.createSearchBox(opts)
        local options = opts or {}
        local box = Inst("Frame", options.parent)
        box.Size = options.size or U2(1, 0, 0, 30)
        box.BorderSizePixel = 0
        addCorner(box, 7)
        local stroke = addStroke(box, "Border", 1, 0.45)
        HL.ThemeManager.bind(box, { BackgroundColor3 = "Panel" })

        local tag = Inst("TextLabel", box)
        tag.Position = U2(0, 8, 0, 0)
        tag.Size = U2(0, 24, 1, 0)
        tag.BackgroundTransparency = 1
        tag.Text = "[?]"
        tag.TextSize = 11
        tag.Font = getFont("GothamBold")
        HL.ThemeManager.bind(tag, { TextColor3 = "Cyan" })

        local tb = Inst("TextBox", box)
        tb.Position = U2(0, 32, 0, 0)
        tb.Size = U2(1, -64, 1, 0)
        tb.BackgroundTransparency = 1
        tb.ClearTextOnFocus = false
        tb.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        tb.PlaceholderText = tostring(options.placeholder or "Tìm kiếm...")
        tb.TextSize = 11
        tb.Font = getFont("Gotham")
        HL.ThemeManager.bind(tb, { TextColor3 = "Text", PlaceholderColor3 = "Muted" })

        local clearBtn = Inst("TextButton", box)
        clearBtn.AnchorPoint = V2(1, 0.5)
        clearBtn.Position = U2(1, -6, 0.5, 0)
        clearBtn.Size = U2(0, 20, 0, 20)
        clearBtn.BackgroundTransparency = 1
        clearBtn.Text = "X"
        clearBtn.TextSize = 10
        clearBtn.Font = getFont("GothamBold")
        HL.ThemeManager.bind(clearBtn, { TextColor3 = "Muted" })

        local settingText = false
        local handle = registerComponent(options.id, "SearchBox", box, options.stateKey, {
            title = options.title or "Search",
            tabId = options.tabId,
            searchable = false,
            defaultValue = "",
            callback = options.callback,
            onSetValue = function(v)
                local newText = tostring(v or "")
                if tb.Text ~= newText then
                    settingText = true
                    local okSet, errSet = pcall(function()
                        tb.Text = newText
                    end)
                    settingText = false
                    if not okSet then
                        error(errSet)
                    end
                end
            end,
            onVisualState = function(st)
                stroke.Color = HL.ThemeManager.getColor(st == "Error" and "Error" or "Border")
            end,
        })

        HL.ConnectionManager.connect(handle._owner, tb:GetPropertyChangedSignal("Text"), function()
            if settingText then
                return
            end
            handle:SetValue(tb.Text, false)
        end)
        HL.ConnectionManager.connect(handle._owner, clearBtn.MouseButton1Click, function()
            handle:SetValue("", false)
        end)
        return handle
    end

    -- 11. createKeybind
    function GUIFactory.createKeybind(opts)
        local options = opts or {}
        local listening = false

        local row = Inst("Frame", options.parent)
        row.Size = U2(1, 0, 0, 34)
        row.BorderSizePixel = 0
        addCorner(row, 7)
        addStroke(row, "Border", 1, 0.55)
        HL.ThemeManager.bind(row, { BackgroundColor3 = "Panel" })

        local lbl = Inst("TextLabel", row)
        lbl.Position = U2(0, 10, 0, 0)
        lbl.Size = U2(0.65, 0, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        lbl.Text = tostring(options.title or "Keybind")
        lbl.TextSize = 12
        lbl.Font = getFont("GothamMedium")
        HL.ThemeManager.bind(lbl, { TextColor3 = "Text" })

        local keyBtn = Inst("TextButton", row)
        keyBtn.AnchorPoint = V2(1, 0.5)
        keyBtn.Position = U2(1, -8, 0.5, 0)
        keyBtn.Size = U2(0, 96, 0, 24)
        keyBtn.BorderSizePixel = 0
        keyBtn.TextSize = 11
        keyBtn.Font = getFont("GothamBold")
        addCorner(keyBtn, 5)
        HL.ThemeManager.bind(keyBtn, { BackgroundColor3 = "Secondary", TextColor3 = "Primary" })

        local handle = registerComponent(options.id, "Keybind", row, options.stateKey, {
            title = options.title,
            tabId = options.tabId,
            defaultValue = tostring(options.default or "RightShift"),
            callback = options.callback,
            onSetValue = function(v)
                keyBtn.Text = tostring(v or "None")
            end,
        })

        handle:SetValue(handle:GetValue(), true)
        HL.ConnectionManager.connect(handle._owner, keyBtn.MouseButton1Click, function()
            if handle:GetState() == "Disabled" then
                return
            end
            listening = true
            keyBtn.Text = "[Nhấn phím...]"
            handle:SetState("Active")
        end)

        local uis = HL.Environment.getService("UserInputService")
        if uis ~= nil then
            HL.ConnectionManager.connect(handle._owner, uis.InputBegan, function(input)
                if not listening or input == nil then
                    return
                end
                if input.UserInputType == EnumItem("UserInputType", "Keyboard", "Keyboard") and input.KeyCode ~= nil then
                    local keyName = input.KeyCode.Name or tostring(input.KeyCode)
                    listening = false
                    handle:SetState("Default")
                    handle:SetValue(keyName, false)
                end
            end)
        end
        return handle
    end

    -- 12. createColorPicker
    function GUIFactory.createColorPicker(opts)
        local options = opts or {}
        local presets = options.presets or { "#FF3155", "#8B5CF6", "#22D3EE", "#34D399", "#FBBF24", "#F8FAFC" }
        local isOpen = false

        local wrap = Inst("Frame", options.parent)
        wrap.Size = U2(1, 0, 0, 36)
        wrap.AutomaticSize = EnumItem("AutomaticSize", "Y", "Y")
        wrap.BorderSizePixel = 0
        addCorner(wrap, 7)
        addStroke(wrap, "Border", 1, 0.55)
        HL.ThemeManager.bind(wrap, { BackgroundColor3 = "Panel" })
        Inst("UIListLayout", wrap).Padding = U1(0, 4)

        local hdr = Inst("TextButton", wrap)
        hdr.Size = U2(1, 0, 0, 34)
        hdr.BackgroundTransparency = 1
        hdr.Text = ""

        local lbl = Inst("TextLabel", hdr)
        lbl.Position = U2(0, 10, 0, 0)
        lbl.Size = U2(0.65, 0, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        lbl.Text = tostring(options.title or "Color Picker")
        lbl.TextSize = 12
        lbl.Font = getFont("GothamMedium")
        HL.ThemeManager.bind(lbl, { TextColor3 = "Text" })

        local swatch = Inst("Frame", hdr)
        swatch.AnchorPoint = V2(1, 0.5)
        swatch.Position = U2(1, -10, 0.5, 0)
        swatch.Size = U2(0, 44, 0, 20)
        swatch.BorderSizePixel = 0
        addCorner(swatch, 5)
        addStroke(swatch, "Border", 1, 0.3)

        local paletteBox = Inst("Frame", wrap)
        paletteBox.Size = U2(1, 0, 0, 36)
        paletteBox.Visible = false
        paletteBox.BorderSizePixel = 0
        HL.ThemeManager.bind(paletteBox, { BackgroundColor3 = "Secondary" })
        addPadding(paletteBox, 4, 8, 4, 8)
        local grid = Inst("UIListLayout", paletteBox)
        grid.FillDirection = EnumItem("FillDirection", "Horizontal", "Horizontal")
        grid.Padding = U1(0, 6)

        local handle = registerComponent(options.id, "ColorPicker", wrap, options.stateKey, {
            title = options.title,
            tabId = options.tabId,
            defaultValue = tostring(options.default or presets[1]),
            callback = options.callback,
            onSetValue = function(hex)
                swatch.BackgroundColor3 = HL.Environment.Color3FromHex(tostring(hex or "#FF3155"))
            end,
        })

        for i = 1, #presets do
            local pHex = presets[i]
            local cBtn = Inst("TextButton", paletteBox)
            cBtn.Size = U2(0, 26, 0, 26)
            cBtn.BackgroundColor3 = HL.Environment.Color3FromHex(pHex)
            cBtn.Text = ""
            cBtn.BorderSizePixel = 0
            addCorner(cBtn, 6)
            HL.ConnectionManager.connect(handle._owner, cBtn.MouseButton1Click, function()
                isOpen = false
                paletteBox.Visible = false
                handle:SetValue(pHex, false)
            end)
        end

        handle:SetValue(handle:GetValue(), true)
        HL.ConnectionManager.connect(handle._owner, hdr.MouseButton1Click, function()
            if handle:GetState() ~= "Disabled" then
                isOpen = not isOpen
                paletteBox.Visible = isOpen
            end
        end)
        return handle
    end

    -- 13. createLabel
    function GUIFactory.createLabel(opts)
        local options = opts or {}
        local lbl = Inst("TextLabel", options.parent)
        lbl.Size = U2(1, 0, 0, options.height or 22)
        lbl.AutomaticSize = EnumItem("AutomaticSize", "Y", "Y")
        lbl.BackgroundTransparency = 1
        lbl.TextWrapped = true
        lbl.TextXAlignment = EnumItem("TextXAlignment", options.align or "Left", options.align or "Left")
        lbl.TextSize = options.textSize or 12
        lbl.Font = getFont(options.fontWeight or "Gotham")
        HL.ThemeManager.bind(lbl, { TextColor3 = options.colorRole or "Text" })

        local handle = registerComponent(options.id, "Label", lbl, options.stateKey, {
            title = options.title or options.text,
            tabId = options.tabId,
            searchable = false,
            defaultValue = tostring(options.text or ""),
            onSetValue = function(v)
                lbl.Text = tostring(v or "")
            end,
        })
        handle:SetValue(handle:GetValue(), true)
        return handle
    end

    -- 14. createDivider
    function GUIFactory.createDivider(opts)
        local options = opts or {}
        local line = Inst("Frame", options.parent)
        line.Size = U2(1, 0, 0, 1)
        line.BorderSizePixel = 0
        HL.ThemeManager.bind(line, { BackgroundColor3 = "Border" })
        return registerComponent(options.id, "Divider", line, nil, {
            searchable = false,
            defaultValue = true,
        })
    end

    -- 15. createNotification
    function GUIFactory.createNotification(opts)
        local options = opts or {}
        local role = "Cyan"
        if options.notifType == "SUCCESS" then
            role = "Success"
        elseif options.notifType == "WARN" then
            role = "Warning"
        elseif options.notifType == "ERROR" then
            role = "Error"
        end

        local card = Inst("Frame", options.parent)
        card.Size = U2(1, 0, 0, 56)
        card.BorderSizePixel = 0
        addCorner(card, 8)
        addStroke(card, role, 1.2, 0.25)
        HL.ThemeManager.bind(card, { BackgroundColor3 = "Secondary" })

        local bar = Inst("Frame", card)
        bar.Size = U2(0, 4, 1, -10)
        bar.Position = U2(0, 5, 0, 5)
        bar.BorderSizePixel = 0
        addCorner(bar, 2)
        HL.ThemeManager.bind(bar, { BackgroundColor3 = role })

        local tLbl = Inst("TextLabel", card)
        tLbl.Position = U2(0, 15, 0, 6)
        tLbl.Size = U2(1, -24, 0, 16)
        tLbl.BackgroundTransparency = 1
        tLbl.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        tLbl.Text = tostring(options.title or "HL TEAM")
        tLbl.TextSize = 11
        tLbl.Font = getFont("GothamBold")
        HL.ThemeManager.bind(tLbl, { TextColor3 = role })

        local mLbl = Inst("TextLabel", card)
        mLbl.Position = U2(0, 15, 0, 23)
        mLbl.Size = U2(1, -24, 0, 28)
        mLbl.BackgroundTransparency = 1
        mLbl.TextWrapped = true
        mLbl.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        mLbl.TextYAlignment = EnumItem("TextYAlignment", "Top", "Top")
        mLbl.Text = tostring(options.message or "")
        mLbl.TextSize = 10
        mLbl.Font = getFont("Gotham")
        HL.ThemeManager.bind(mLbl, { TextColor3 = "Text" })

        local handle = registerComponent(options.id, "Notification", card, nil, {
            searchable = false,
            defaultValue = options.message or "",
        })

        local dur = tonumber(options.duration) or 3.5
        HL.Environment.taskDelay(dur, function()
            if options.onDismiss then
                pcall(options.onDismiss, handle)
            end
            handle:Destroy()
        end)
        return handle
    end

    -- 16. createTooltip
    function GUIFactory.createTooltip(opts)
        local options = opts or {}
        local tipFrame = Inst("Frame", options.parent)
        tipFrame.Size = U2(0, 220, 0, 32)
        tipFrame.AutomaticSize = EnumItem("AutomaticSize", "Y", "Y")
        tipFrame.Visible = false
        tipFrame.ZIndex = 900
        tipFrame.BorderSizePixel = 0
        addCorner(tipFrame, 6)
        addStroke(tipFrame, "Purple", 1, 0.25)
        addPadding(tipFrame, 5, 8, 5, 8)
        HL.ThemeManager.bind(tipFrame, { BackgroundColor3 = "Background" })

        local tipLbl = Inst("TextLabel", tipFrame)
        tipLbl.Size = U2(1, 0, 0, 16)
        tipLbl.AutomaticSize = EnumItem("AutomaticSize", "Y", "Y")
        tipLbl.BackgroundTransparency = 1
        tipLbl.TextWrapped = true
        tipLbl.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        tipLbl.Text = tostring(options.text or "")
        tipLbl.TextSize = 10
        tipLbl.Font = getFont("Gotham")
        HL.ThemeManager.bind(tipLbl, { TextColor3 = "Text" })

        local handle = registerComponent(options.id, "Tooltip", tipFrame, nil, {
            searchable = false,
            defaultValue = tostring(options.text or ""),
            onSetValue = function(v)
                tipLbl.Text = tostring(v or "")
            end,
        })
        if options.target ~= nil then
            HL.ConnectionManager.connect(handle._owner, options.target.MouseEnter, function()
                tipFrame.Visible = true
            end)
            HL.ConnectionManager.connect(handle._owner, options.target.MouseLeave, function()
                tipFrame.Visible = false
            end)
        end
        return handle
    end

    -- 17. createDialog
    function GUIFactory.createDialog(opts)
        local options = opts or {}
        local overlay = Inst("Frame", options.parent)
        overlay.Size = U2(1, 0, 1, 0)
        overlay.BackgroundColor3 = HL.Environment.Color3FromHex("#000000")
        overlay.BackgroundTransparency = 0.45
        overlay.ZIndex = 800
        overlay.BorderSizePixel = 0

        local modal = Inst("Frame", overlay)
        modal.AnchorPoint = V2(0.5, 0.5)
        modal.Position = U2(0.5, 0, 0.5, 0)
        modal.Size = U2(0, 320, 0, 160)
        modal.ZIndex = 801
        modal.BorderSizePixel = 0
        addCorner(modal, 10)
        addStroke(modal, "Primary", 1.3, 0.25)
        HL.ThemeManager.bind(modal, { BackgroundColor3 = "Secondary" })

        local titleLbl = Inst("TextLabel", modal)
        titleLbl.Position = U2(0, 14, 0, 10)
        titleLbl.Size = U2(1, -28, 0, 22)
        titleLbl.BackgroundTransparency = 1
        titleLbl.ZIndex = 802
        titleLbl.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        titleLbl.Text = tostring(options.title or "Xác nhận")
        titleLbl.TextSize = 14
        titleLbl.Font = getFont("GothamBold")
        HL.ThemeManager.bind(titleLbl, { TextColor3 = "Primary" })

        local bodyLbl = Inst("TextLabel", modal)
        bodyLbl.Position = U2(0, 14, 0, 38)
        bodyLbl.Size = U2(1, -28, 0, 68)
        bodyLbl.BackgroundTransparency = 1
        bodyLbl.ZIndex = 802
        bodyLbl.TextWrapped = true
        bodyLbl.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        bodyLbl.TextYAlignment = EnumItem("TextYAlignment", "Top", "Top")
        bodyLbl.Text = tostring(options.message or "")
        bodyLbl.TextSize = 11
        bodyLbl.Font = getFont("Gotham")
        HL.ThemeManager.bind(bodyLbl, { TextColor3 = "Text" })

        local confirmBtn = Inst("TextButton", modal)
        confirmBtn.Position = U2(1, -150, 1, -40)
        confirmBtn.Size = U2(0, 66, 0, 28)
        confirmBtn.ZIndex = 802
        confirmBtn.Text = tostring(options.confirmText or "Đồng ý")
        confirmBtn.TextSize = 11
        confirmBtn.Font = getFont("GothamBold")
        confirmBtn.BorderSizePixel = 0
        addCorner(confirmBtn, 6)
        HL.ThemeManager.bind(confirmBtn, { BackgroundColor3 = "Primary", TextColor3 = "Text" })

        local cancelBtn = Inst("TextButton", modal)
        cancelBtn.Position = U2(1, -76, 1, -40)
        cancelBtn.Size = U2(0, 64, 0, 28)
        cancelBtn.ZIndex = 802
        cancelBtn.Text = tostring(options.cancelText or "Hủy")
        cancelBtn.TextSize = 11
        cancelBtn.Font = getFont("GothamMedium")
        cancelBtn.BorderSizePixel = 0
        addCorner(cancelBtn, 6)
        HL.ThemeManager.bind(cancelBtn, { BackgroundColor3 = "Panel", TextColor3 = "Muted" })

        local handle = registerComponent(options.id, "Dialog", overlay, nil, {
            searchable = false,
            defaultValue = false,
        })

        HL.ConnectionManager.connect(handle._owner, confirmBtn.MouseButton1Click, function()
            handle:SetValue(true, true)
            if type(options.onConfirm) == "function" then
                HL.ErrorHandler.safeCall("Dialog", "Confirm", options.onConfirm, handle.Id)
            end
            handle:Destroy()
        end)
        HL.ConnectionManager.connect(handle._owner, cancelBtn.MouseButton1Click, function()
            handle:SetValue(false, true)
            if type(options.onCancel) == "function" then
                HL.ErrorHandler.safeCall("Dialog", "Cancel", options.onCancel, handle.Id)
            end
            handle:Destroy()
        end)
        return handle
    end

    -- 18. createProgressBar
    function GUIFactory.createProgressBar(opts)
        local options = opts or {}
        local box = Inst("Frame", options.parent)
        box.Size = U2(1, 0, 0, 38)
        box.BorderSizePixel = 0
        addCorner(box, 7)
        addStroke(box, "Border", 1, 0.55)
        HL.ThemeManager.bind(box, { BackgroundColor3 = "Panel" })

        local lbl = Inst("TextLabel", box)
        lbl.Position = U2(0, 10, 0, 4)
        lbl.Size = U2(0.7, 0, 0, 16)
        lbl.BackgroundTransparency = 1
        lbl.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        lbl.Text = tostring(options.title or "Progress")
        lbl.TextSize = 11
        lbl.Font = getFont("GothamMedium")
        HL.ThemeManager.bind(lbl, { TextColor3 = "Text" })

        local pctLbl = Inst("TextLabel", box)
        pctLbl.Position = U2(0.7, -10, 0, 4)
        pctLbl.Size = U2(0.3, 0, 0, 16)
        pctLbl.BackgroundTransparency = 1
        pctLbl.TextXAlignment = EnumItem("TextXAlignment", "Right", "Right")
        pctLbl.TextSize = 11
        pctLbl.Font = getFont("GothamBold")
        HL.ThemeManager.bind(pctLbl, { TextColor3 = "Success" })

        local bg = Inst("Frame", box)
        bg.Position = U2(0, 10, 0, 24)
        bg.Size = U2(1, -20, 0, 7)
        bg.BorderSizePixel = 0
        addCorner(bg, 4)
        HL.ThemeManager.bind(bg, { BackgroundColor3 = "Secondary" })

        local fill = Inst("Frame", bg)
        fill.Size = U2(0, 0, 1, 0)
        fill.BorderSizePixel = 0
        addCorner(fill, 4)
        HL.ThemeManager.bind(fill, { BackgroundColor3 = options.barRole or "Primary" })

        local handle = registerComponent(options.id, "ProgressBar", box, options.stateKey, {
            title = options.title,
            tabId = options.tabId,
            defaultValue = tonumber(options.default) or 0,
            onSetValue = function(v)
                local pct = HL.MathHelper.clamp(tonumber(v) or 0, 0, 1)
                fill.Size = U2(pct, 0, 1, 0)
                pctLbl.Text = string.format("%.0f%%", pct * 100)
            end,
        })
        handle:SetValue(handle:GetValue(), true)
        return handle
    end

    -- 19. createStatusCard
    function GUIFactory.createStatusCard(opts)
        local options = opts or {}
        local card = Inst("Frame", options.parent)
        card.Size = U2(1, 0, 0, 42)
        card.BorderSizePixel = 0
        addCorner(card, 7)
        local stroke = addStroke(card, "Border", 1, 0.5)
        HL.ThemeManager.bind(card, { BackgroundColor3 = "Panel" })

        local dot = Inst("Frame", card)
        dot.AnchorPoint = V2(0, 0.5)
        dot.Position = U2(0, 10, 0.5, 0)
        dot.Size = U2(0, 8, 0, 8)
        dot.BorderSizePixel = 0
        addCorner(dot, 4)

        local titleLbl = Inst("TextLabel", card)
        titleLbl.Position = U2(0, 26, 0, 4)
        titleLbl.Size = U2(0.55, 0, 0, 16)
        titleLbl.BackgroundTransparency = 1
        titleLbl.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        titleLbl.Text = tostring(options.title or "Status")
        titleLbl.TextSize = 11
        titleLbl.Font = getFont("GothamBold")
        HL.ThemeManager.bind(titleLbl, { TextColor3 = "Text" })

        local subLbl = Inst("TextLabel", card)
        subLbl.Position = U2(0, 26, 0, 21)
        subLbl.Size = U2(1, -36, 0, 16)
        subLbl.BackgroundTransparency = 1
        subLbl.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        subLbl.TextSize = 10
        subLbl.Font = getFont("Gotham")
        HL.ThemeManager.bind(subLbl, { TextColor3 = "Muted" })

        local badgeLbl = Inst("TextLabel", card)
        badgeLbl.Position = U2(0.58, 0, 0, 4)
        badgeLbl.Size = U2(0.42, -10, 0, 16)
        badgeLbl.BackgroundTransparency = 1
        badgeLbl.TextXAlignment = EnumItem("TextXAlignment", "Right", "Right")
        badgeLbl.TextSize = 10
        badgeLbl.Font = getFont("GothamBold")

        local handle = registerComponent(options.id, "StatusCard", card, options.stateKey, {
            title = options.title,
            tabId = options.tabId,
            defaultValue = options.default or { status = "IMPLEMENTED", detail = "Sẵn sàng" },
            onSetValue = function(val)
                local st = type(val) == "table" and tostring(val.status or "INFO") or tostring(val)
                local det = type(val) == "table" and tostring(val.detail or "") or tostring(options.detail or "")
                local role = "Cyan"
                if st == "VERIFIED" or st == "Supported" or st == "ONLINE" or st == "ACTIVE" then
                    role = "Success"
                elseif st == "PARTIAL" or st == "WARN" or st == "UNVERIFIED" then
                    role = "Warning"
                elseif st == "BLOCKED" or st == "ERROR" or st == "Unsupported" then
                    role = "Error"
                end
                badgeLbl.Text = st
                subLbl.Text = det
                HL.ThemeManager.bind(dot, { BackgroundColor3 = role })
                HL.ThemeManager.bind(badgeLbl, { TextColor3 = role })
                stroke.Color = HL.ThemeManager.getColor("Border")
            end,
        })
        handle:SetValue(handle:GetValue(), true)
        return handle
    end

    -- 20. createStatisticsCard
    function GUIFactory.createStatisticsCard(opts)
        local options = opts or {}
        local card = Inst("Frame", options.parent)
        card.Size = U2(1, 0, 0, 44)
        card.BorderSizePixel = 0
        addCorner(card, 7)
        addStroke(card, "Border", 1, 0.5)
        HL.ThemeManager.bind(card, { BackgroundColor3 = "Panel" })

        local titleLbl = Inst("TextLabel", card)
        titleLbl.Position = U2(0, 10, 0, 4)
        titleLbl.Size = U2(1, -20, 0, 16)
        titleLbl.BackgroundTransparency = 1
        titleLbl.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        titleLbl.Text = tostring(options.title or "Metric")
        titleLbl.TextSize = 10
        titleLbl.Font = getFont("GothamMedium")
        HL.ThemeManager.bind(titleLbl, { TextColor3 = "Muted" })

        local valueLbl = Inst("TextLabel", card)
        valueLbl.Position = U2(0, 10, 0, 20)
        valueLbl.Size = U2(1, -20, 0, 20)
        valueLbl.BackgroundTransparency = 1
        valueLbl.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        valueLbl.TextSize = 13
        valueLbl.Font = getFont("GothamBold")
        HL.ThemeManager.bind(valueLbl, { TextColor3 = options.valueRole or "Text" })

        local handle = registerComponent(options.id, "StatisticsCard", card, options.stateKey, {
            title = options.title,
            tabId = options.tabId,
            defaultValue = tostring(options.default or "--"),
            onSetValue = function(v)
                valueLbl.Text = tostring(v or "--")
            end,
        })
        handle:SetValue(handle:GetValue(), true)
        return handle
    end

    function GUIFactory.getControlCount()
        return HL.TableHelper.count(GUIFactory._controls)
    end

    function GUIFactory.init()
        GUIFactory._status = "IMPLEMENTED"
        return true
    end

    function GUIFactory.stop()
        GUIFactory._status = "STOPPED"
        return true
    end

    function GUIFactory.destroy()
        local ids = HL.TableHelper.keys(GUIFactory._controls)
        for i = 1, #ids do
            local ctrl = GUIFactory._controls[ids[i]]
            if ctrl and ctrl.Destroy then
                pcall(ctrl.Destroy, ctrl)
            end
        end
        GUIFactory._controls = {}
        GUIFactory._searchable = {}
        GUIFactory._status = "DESTROYED"
        return true
    end

    function GUIFactory.getStatus()
        return {
            name = GUIFactory.Name,
            status = GUIFactory._status,
            controls = GUIFactory.getControlCount(),
            searchable = #GUIFactory._searchable,
        }
    end

    registerModule("GUIFactory", GUIFactory)
end

-- ============================================================================
-- 23. GUI CONTROLLER (600x450 Window, Navigation, Search, Floating Controls)
-- ============================================================================
do
    local GUIController = {
        Name = "GUIController",
        _windowHandle = nil,
        _winObj = nil,
        _tabHandles = {},
        _floatingPill = nil,
        _notifContainer = nil,
        _dialogLayer = nil,
        _statusLabel = nil,
        _searchBanner = nil,
        _expandedGroup = "HOME",
        _groupHeaders = {},
        _tabGroupOf = {},
        _minimized = false,
        _closed = false,
        _sidebarObj = nil,
        _contentObj = nil,
        _sidebarCollapsed = false,
        _maximized = false,
        _savedFrameSize = nil,
        _savedFramePos = nil,
        _recentTabs = {},
        _maxBtn = nil,
        _collapseBtn = nil,
        _statusLoop = nil,
        _status = "NOT_STARTED",
    }

    local Inst = function(cls, parent)
        return HL.Environment.InstanceNew(cls, parent)
    end
    local U2 = function(xs, xo, ys, yo)
        return HL.Environment.UDim2New(xs, xo, ys, yo)
    end
    local U1 = function(s, o)
        return HL.Environment.UDimNew(s, o)
    end
    local V2 = function(x, y)
        return HL.Environment.Vector2New(x, y)
    end
    local EnumItem = function(en, it, fb)
        return HL.Environment.EnumItem(en, it, fb)
    end
    local function getFont(weightName)
        return EnumItem("Font", weightName or "GothamMedium", weightName or "GothamMedium")
    end

    local function findGroupOfTab(tabId)
        local groups = HL.Constants.TAB_GROUPS or {}
        for g = 1, #groups do
            local gtabs = groups[g].tabs or {}
            for t = 1, #gtabs do
                if gtabs[t] == tabId then
                    return groups[g].id
                end
            end
        end
        return nil
    end

    GUIController.findGroupOfTab = findGroupOfTab

    local function applyGroupVisibility()
        local expanded = GUIController._expandedGroup
        local groupOf = GUIController._tabGroupOf or {}
        for tabId, th in pairs(GUIController._tabHandles) do
            if th ~= nil and th.NavButton ~= nil then
                th.NavButton.Visible = (groupOf[tabId] ~= nil and groupOf[tabId] == expanded)
            end
        end
        local headers = GUIController._groupHeaders or {}
        for gid, entry in pairs(headers) do
            if entry ~= nil and entry.Label ~= nil then
                local prefix = (gid == expanded) and "[-] " or "[+] "
                entry.Label.Text = GUIController._sidebarCollapsed and string.format("%s%s", prefix, tostring(entry.Icon or ""))
                    or string.format("%s%s %s", prefix, tostring(entry.Icon or ""), tostring(entry.Title or gid))
            end
        end
    end

    GUIController.applyGroupVisibility = applyGroupVisibility

    function GUIController.applyTwoColumnLayout(on)
        -- Two-panel nội dung: PC bật mặc định; mobile tự về 1 cột để không tràn màn hình.
        local isMobile = false
        pcall(function()
            isMobile = HL.DeviceManager.getDeviceInfo().IsMobile == true
        end)
        local enabled = (on == true) and not isMobile
        for _, th in pairs(GUIController._tabHandles) do
            if th ~= nil and th.Container ~= nil then
                local layout = nil
                pcall(function()
                    layout = th.Container:FindFirstChildOfClass("UIListLayout")
                end)
                if layout ~= nil then
                    pcall(function()
                        local dirName = enabled and "Horizontal" or "Vertical"
                        layout.FillDirection = EnumItem("FillDirection", dirName, dirName)
                    end)
                    pcall(function()
                        layout.Wraps = enabled
                    end)
                end
            end
        end
        for _, h in pairs(HL.GUIFactory._controls) do
            if h ~= nil and h.Kind == "Section" and h.Container ~= nil then
                pcall(function()
                    h.Container.Size = U2(enabled and 0.495 or 1, 0, 0, 40)
                end)
            end
        end
        return enabled
    end

    function GUIController.applySidebarCollapsed(collapsed)
        GUIController._sidebarCollapsed = (collapsed == true)
        HL.StateManager.set("SidebarCollapsed", GUIController._sidebarCollapsed, "GUIController")
        local bodyTop = HL.Constants.TITLEBAR_HEIGHT + HL.Constants.SEARCHBAR_HEIGHT + 8
        local bodyBottom = HL.Constants.STATUSBAR_HEIGHT + 8
        local sideW = GUIController._sidebarCollapsed and 54 or HL.Constants.SIDEBAR_WIDTH
        if GUIController._sidebarObj ~= nil then
            pcall(function()
                GUIController._sidebarObj.Size = U2(0, sideW, 1, -(bodyTop + bodyBottom))
            end)
        end
        if GUIController._contentObj ~= nil then
            pcall(function()
                GUIController._contentObj.Position = U2(0, sideW + 14, 0, bodyTop)
                GUIController._contentObj.Size = U2(1, -(sideW + 22), 1, -(bodyTop + bodyBottom))
            end)
        end
        if GUIController._searchBanner ~= nil then
            pcall(function()
                GUIController._searchBanner.Position = U2(0, sideW + 14, 0, HL.Constants.TITLEBAR_HEIGHT + 40)
                GUIController._searchBanner.Size = U2(1, -(sideW + 22), 0, 16)
            end)
        end
        if GUIController._collapseBtn ~= nil then
            pcall(function()
                GUIController._collapseBtn.Text = GUIController._sidebarCollapsed and "»" or "«"
            end)
        end
        -- Cập nhật ngay nhãn nhóm để tôn trọng trạng thái thu gọn.
        applyGroupVisibility()
        return GUIController._sidebarCollapsed
    end

    function GUIController.toggleSidebarCollapsed()
        return GUIController.applySidebarCollapsed(not GUIController._sidebarCollapsed)
    end

    function GUIController.applyWindowMaximized(on)
        GUIController._maximized = (on == true)
        HL.StateManager.set("WindowMaximized", GUIController._maximized, "GUIController")
        local frame = GUIController._winObj and GUIController._winObj.MainFrame or nil
        if frame ~= nil then
            if GUIController._maximized then
                if GUIController._savedFrameSize == nil then
                    pcall(function()
                        GUIController._savedFrameSize = frame.Size
                        GUIController._savedFramePos = frame.Position
                    end)
                end
                pcall(function()
                    frame.Size = U2(1, -12, 1, -12)
                    frame.Position = U2(0.5, 0, 0.5, 0)
                end)
            else
                pcall(function()
                    if GUIController._savedFrameSize ~= nil then
                        frame.Size = GUIController._savedFrameSize
                    else
                        frame.Size = U2(0, HL.Constants.WINDOW_WIDTH, 0, HL.Constants.WINDOW_HEIGHT)
                    end
                    if GUIController._savedFramePos ~= nil then
                        frame.Position = GUIController._savedFramePos
                    end
                end)
            end
        end
        if GUIController._maxBtn ~= nil then
            pcall(function()
                GUIController._maxBtn.Text = GUIController._maximized and "▣" or "□"
            end)
        end
        return GUIController._maximized
    end

    function GUIController.toggleWindowMaximized()
        return GUIController.applyWindowMaximized(not GUIController._maximized)
    end

    function GUIController.selectTab(tabId)
        if GUIController._tabHandles[tabId] == nil then
            return false
        end
        local grp = findGroupOfTab(tabId)
        if grp ~= nil then
            GUIController._expandedGroup = grp
            applyGroupVisibility()
        end
        for id, th in pairs(GUIController._tabHandles) do
            th:SetValue(id == tabId, true)
        end
        HL.StateManager.set("ActiveTab", tabId, "GUIController")
        -- Recent tabs (Phase 23): đưa tab vừa chọn lên đầu, tối đa 5.
        local rec = GUIController._recentTabs
        for ri = #rec, 1, -1 do
            if rec[ri] == tabId then
                table.remove(rec, ri)
            end
        end
        table.insert(rec, 1, tabId)
        while #rec > 5 do
            rec[#rec] = nil
        end
        return true
    end

    function GUIController.setMinimized(minState)
        GUIController._minimized = (minState == true)
        HL.StateManager.set("UIMinimized", GUIController._minimized, "GUIController")
        if GUIController._winObj and GUIController._winObj.MainFrame then
            if GUIController._minimized then
                GUIController._winObj.MainFrame.Visible = false
                if GUIController._floatingPill then
                    GUIController._floatingPill.Visible = true
                end
            else
                GUIController._closed = false
                GUIController._winObj.MainFrame.Visible = true
                if GUIController._floatingPill then
                    GUIController._floatingPill.Visible = false
                end
            end
        end
    end

    function GUIController.toggleMinimize()
        GUIController.setMinimized(not GUIController._minimized)
    end

    function GUIController.closeWindow()
        GUIController._closed = true
        HL.StateManager.set("UIVisible", false, "GUIController")
        if GUIController._winObj and GUIController._winObj.MainFrame then
            GUIController._winObj.MainFrame.Visible = false
        end
        if GUIController._floatingPill then
            GUIController._floatingPill.Visible = true
        end
    end

    function GUIController.reopenWindow()
        GUIController._closed = false
        GUIController._minimized = false
        HL.StateManager.set("UIVisible", true, "GUIController")
        HL.StateManager.set("UIMinimized", false, "GUIController")
        if GUIController._winObj and GUIController._winObj.MainFrame then
            GUIController._winObj.MainFrame.Visible = true
        end
        if GUIController._floatingPill then
            GUIController._floatingPill.Visible = false
        end
    end

    function GUIController.applyGlobalSearch(query)
        local q = HL.StringHelper.trim(query or "")
        HL.StateManager.set("SearchQuery", q, "GUIController")
        local items = HL.GUIFactory.getSearchableControls()
        local matchCount = 0
        local firstMatchTab = nil

        for i = 1, #items do
            local entry = items[i]
            local matched = (q == "") or HL.StringHelper.containsIgnoreCase(entry.title, q)
            if entry.handle and entry.handle.SetVisible then
                entry.handle:SetVisible(matched)
            end
            if matched and q ~= "" then
                matchCount = matchCount + 1
                if firstMatchTab == nil and entry.tabId ~= nil then
                    firstMatchTab = entry.tabId
                end
            end
        end

        if GUIController._searchBanner ~= nil then
            if q == "" then
                GUIController._searchBanner.Visible = false
            else
                GUIController._searchBanner.Visible = true
                GUIController._searchBanner.Text = string.format("Tìm '%s': %d điều khiển khớp", q, matchCount)
            end
        end

        if firstMatchTab ~= nil and q ~= "" then
            GUIController.selectTab(firstMatchTab)
        end
        return matchCount
    end

    function GUIController.getDialogParent()
        return GUIController._dialogLayer or (GUIController._winObj and GUIController._winObj.ScreenGui)
    end

    function GUIController.mount(parentOverride)
        if GUIController._windowHandle ~= nil then
            return true
        end
        local guiParent, _parentSource = parentOverride, "Override"
        if guiParent == nil then
            guiParent, _parentSource = HL.Environment.resolveGuiParent()
        end

        local winHandle, winObj = HL.GUIFactory.createWindow({
            id = "MainWindow",
            parent = guiParent,
            width = HL.Constants.WINDOW_WIDTH,
            height = HL.Constants.WINDOW_HEIGHT,
        })
        GUIController._windowHandle = winHandle
        GUIController._winObj = winObj

        local mainFrame = winObj.MainFrame

        -- Title Bar
        local titleBar = Inst("Frame", mainFrame)
        titleBar.Name = "TitleBar"
        titleBar.Position = U2(0, 0, 0, 2)
        titleBar.Size = U2(1, 0, 0, HL.Constants.TITLEBAR_HEIGHT)
        titleBar.BorderSizePixel = 0
        HL.ThemeManager.bind(titleBar, { BackgroundColor3 = "Secondary" }, "GUIController")

        local brandLbl = Inst("TextLabel", titleBar)
        brandLbl.Position = U2(0, 12, 0, 4)
        brandLbl.Size = U2(0, 240, 0, 18)
        brandLbl.BackgroundTransparency = 1
        brandLbl.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        brandLbl.Text = "HL HUB"
        brandLbl.TextSize = 15
        brandLbl.Font = getFont("GothamBold")
        HL.ThemeManager.bind(brandLbl, { TextColor3 = "Text" }, "GUIController")
        local brandGrad = Inst("UIGradient", brandLbl)
        brandGrad.Color = HL.Environment.ColorSequenceNew({
            HL.Environment.ColorSequenceKeypointNew(0, HL.Environment.Color3FromHex("#FF3155")),
            HL.Environment.ColorSequenceKeypointNew(0.5, HL.Environment.Color3FromHex("#8B5CF6")),
            HL.Environment.ColorSequenceKeypointNew(1, HL.Environment.Color3FromHex("#22D3EE")),
        })

        local subLbl = Inst("TextLabel", titleBar)
        subLbl.Position = U2(0, 12, 0, 21)
        subLbl.Size = U2(0, 250, 0, 14)
        subLbl.BackgroundTransparency = 1
        subLbl.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        subLbl.Text = "BLOX FRUITS COMPANION • v" .. tostring(HL.Header.Version) .. " • " .. tostring(#HL.Constants.REQUIRED_TABS) .. " TAB"
        subLbl.TextSize = 10
        subLbl.Font = getFont("Gotham")
        HL.ThemeManager.bind(subLbl, { TextColor3 = "Muted" }, "GUIController")

        -- Các nút trên Title Bar: Theme Selector, Panic, Minimize, Close
        local function makeTopBtn(xOffset, wBtn, textStr, roleBg, roleTxt)
            local b = Inst("TextButton", titleBar)
            b.AnchorPoint = V2(1, 0.5)
            b.Position = U2(1, xOffset, 0.5, 0)
            b.Size = U2(0, wBtn, 0, 30)
            b.Text = textStr
            b.TextSize = 10
            b.Font = getFont("GothamBold")
            b.BorderSizePixel = 0
            local c = Inst("UICorner", b)
            c.CornerRadius = U1(0, 6)
            HL.ThemeManager.bind(b, { BackgroundColor3 = roleBg, TextColor3 = roleTxt }, "GUIController")
            return b
        end

        local closeBtn = makeTopBtn(-8, 30, "X", "Panel", "Error")
        local minBtn = makeTopBtn(-42, 30, "_", "Panel", "Text")
        local panicBtn = makeTopBtn(-76, 56, "PANIC", "Error", "Text")
        local themeBtn = makeTopBtn(-136, 76, HL.ThemeManager.getTheme().Name, "Panel", "Cyan")
        local collapseBtn = makeTopBtn(-216, 30, "«", "Panel", "Text")
        local maxBtn = makeTopBtn(-250, 30, "□", "Panel", "Text")
        GUIController._collapseBtn = collapseBtn
        GUIController._maxBtn = maxBtn
        HL.ConnectionManager.connect("GUIController", collapseBtn.MouseButton1Click, function()
            GUIController.toggleSidebarCollapsed()
        end)
        HL.ConnectionManager.connect("GUIController", maxBtn.MouseButton1Click, function()
            GUIController.toggleWindowMaximized()
        end)

        HL.ConnectionManager.connect("GUIController", closeBtn.MouseButton1Click, function()
            GUIController.closeWindow()
        end)
        HL.ConnectionManager.connect("GUIController", minBtn.MouseButton1Click, function()
            GUIController.toggleMinimize()
        end)
        HL.ConnectionManager.connect("GUIController", panicBtn.MouseButton1Click, function()
            HL.PanicManager.trigger("TitleBarPanicButton")
        end)
        HL.ConnectionManager.connect("GUIController", themeBtn.MouseButton1Click, function()
            local list = HL.ThemeManager.getPaletteNames()
            local cur = HL.ThemeManager.getTheme().Name
            local nextIdx = 1
            for i = 1, #list do
                if list[i] == cur then
                    nextIdx = (i % #list) + 1
                    break
                end
            end
            HL.ThemeManager.setTheme(list[nextIdx])
            themeBtn.Text = list[nextIdx]
        end)
        HL.ThemeManager.subscribe("GUIController", function(newTheme)
            themeBtn.Text = newTheme
        end)

        HL.InputManager.makeDraggable(titleBar, mainFrame, "GUIController")

        -- Search Bar
        local searchWrap = Inst("Frame", mainFrame)
        searchWrap.Position = U2(0, 8, 0, HL.Constants.TITLEBAR_HEIGHT + 6)
        searchWrap.Size = U2(1, -16, 0, HL.Constants.SEARCHBAR_HEIGHT)
        searchWrap.BackgroundTransparency = 1
        HL.GUIFactory.createSearchBox({
            id = "GlobalSearchBox",
            parent = searchWrap,
            size = U2(1, 0, 0, 30),
            placeholder = "Tìm kiếm điều khiển theo tên trên toàn bộ 48 tab...",
            callback = function(q)
                GUIController.applyGlobalSearch(q)
            end,
        })

        local searchBanner = Inst("TextLabel", mainFrame)
        searchBanner.Position = U2(0, HL.Constants.SIDEBAR_WIDTH + 14, 0, HL.Constants.TITLEBAR_HEIGHT + 40)
        searchBanner.Size = U2(1, -(HL.Constants.SIDEBAR_WIDTH + 22), 0, 16)
        searchBanner.BackgroundTransparency = 1
        searchBanner.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        searchBanner.TextSize = 10
        searchBanner.Font = getFont("GothamBold")
        searchBanner.Visible = false
        HL.ThemeManager.bind(searchBanner, { TextColor3 = "Cyan" }, "GUIController")
        GUIController._searchBanner = searchBanner

        -- Sidebar (40 Tabs, cuộn dọc)
        local bodyTop = HL.Constants.TITLEBAR_HEIGHT + HL.Constants.SEARCHBAR_HEIGHT + 8
        local bodyBottom = HL.Constants.STATUSBAR_HEIGHT + 8
        local sidebar = Inst("ScrollingFrame", mainFrame)
        sidebar.Name = "Sidebar"
        sidebar.Position = U2(0, 8, 0, bodyTop)
        sidebar.Size = U2(0, HL.Constants.SIDEBAR_WIDTH, 1, -(bodyTop + bodyBottom))
        sidebar.BorderSizePixel = 0
        sidebar.ScrollBarThickness = 3
        sidebar.CanvasSize = U2(0, 0, 0, 0)
        sidebar.AutomaticCanvasSize = EnumItem("AutomaticSize", "Y", "Y")
        local sbCorner = Inst("UICorner", sidebar)
        sbCorner.CornerRadius = U1(0, 8)
        HL.ThemeManager.bind(sidebar, { BackgroundColor3 = "Secondary", ScrollBarImageColor3 = "Primary" }, "GUIController")

        local sbLayout = Inst("UIListLayout", sidebar)
        sbLayout.Padding = U1(0, 4)
        local sbPad = Inst("UIPadding", sidebar)
        sbPad.PaddingTop = U1(0, 6)
        sbPad.PaddingBottom = U1(0, 6)
        sbPad.PaddingLeft = U1(0, 6)
        sbPad.PaddingRight = U1(0, 6)
        HL.ConnectionManager.connect("GUIController", sbLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
            pcall(function()
                sidebar.CanvasSize = U2(0, 0, 0, (sbLayout.AbsoluteContentSize.Y or 0) + 12)
            end)
        end)

        -- Content Area
        local contentArea = Inst("Frame", mainFrame)
        contentArea.Name = "ContentArea"
        contentArea.Position = U2(0, HL.Constants.SIDEBAR_WIDTH + 14, 0, bodyTop)
        contentArea.Size = U2(1, -(HL.Constants.SIDEBAR_WIDTH + 22), 1, -(bodyTop + bodyBottom))
        contentArea.BackgroundTransparency = 1

        -- Status Bar
        local statusBar = Inst("Frame", mainFrame)
        statusBar.Name = "StatusBar"
        statusBar.Position = U2(0, 0, 1, -HL.Constants.STATUSBAR_HEIGHT)
        statusBar.Size = U2(1, 0, 0, HL.Constants.STATUSBAR_HEIGHT)
        statusBar.BorderSizePixel = 0
        HL.ThemeManager.bind(statusBar, { BackgroundColor3 = "Secondary" }, "GUIController")

        local statusLbl = Inst("TextLabel", statusBar)
        statusLbl.Position = U2(0, 10, 0, 0)
        statusLbl.Size = U2(1, -20, 1, 0)
        statusLbl.BackgroundTransparency = 1
        statusLbl.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
        statusLbl.Text = "FPS: -- | Ping: -- | Conns: 0 | Loops: 0"
        statusLbl.TextSize = 10
        statusLbl.Font = getFont("Gotham")
        HL.ThemeManager.bind(statusLbl, { TextColor3 = "Muted" }, "GUIController")
        GUIController._statusLabel = statusLbl

        -- Notification Container & Dialog Layer
        local notifCont = Inst("Frame", winObj.ScreenGui)
        notifCont.Name = "NotificationContainer"
        notifCont.AnchorPoint = V2(1, 1)
        notifCont.Position = U2(1, -16, 1, -16)
        notifCont.Size = U2(0, 270, 0, 260)
        notifCont.BackgroundTransparency = 1
        notifCont.ZIndex = 700
        local nLay = Inst("UIListLayout", notifCont)
        nLay.VerticalAlignment = EnumItem("VerticalAlignment", "Bottom", "Bottom")
        nLay.Padding = U1(0, 6)
        GUIController._notifContainer = notifCont
        HL.NotificationManager.bindContainer(notifCont)

        local dialogLayer = Inst("Frame", winObj.ScreenGui)
        dialogLayer.Name = "DialogLayer"
        dialogLayer.Size = U2(1, 0, 1, 0)
        dialogLayer.BackgroundTransparency = 1
        dialogLayer.ZIndex = 800
        GUIController._dialogLayer = dialogLayer

        -- Nút nổi mở lại giao diện khi Minimize hoặc Close
        local pill = Inst("TextButton", winObj.ScreenGui)
        pill.Name = "FloatingReopenPill"
        pill.Position = U2(0, 16, 0.5, -20)
        pill.Size = U2(0, 96, 0, 34)
        pill.Text = "HL TEAM v4.5.7"
        pill.TextSize = 11
        pill.Font = getFont("GothamBold")
        pill.Visible = false
        pill.ZIndex = 650
        pill.BorderSizePixel = 0
        Inst("UICorner", pill).CornerRadius = U1(0, 17)
        local pStroke = Inst("UIStroke", pill)
        pStroke.Thickness = 1.5
        HL.ThemeManager.bind(pill, { BackgroundColor3 = "Secondary", TextColor3 = "Text" }, "GUIController")
        HL.ThemeManager.bind(pStroke, { Color = "Primary" }, "GUIController")
        HL.InputManager.makeDraggable(pill, pill, "GUIController")
        HL.ConnectionManager.connect("GUIController", pill.MouseButton1Click, function()
            GUIController.reopenWindow()
        end)
        GUIController._floatingPill = pill

        -- Khối thương hiệu đầu sidebar (menu theo mẫu dashboard): HL TEAM + dòng phụ Nightfall.
        do
            local brandFrame = Inst("Frame", sidebar)
            brandFrame.Name = "SidebarBrand"
            brandFrame.Size = U2(1, 0, 0, 58)
            brandFrame.BorderSizePixel = 0
            local bc = Inst("UICorner", brandFrame)
            bc.CornerRadius = U1(0, 8)
            HL.ThemeManager.bind(brandFrame, { BackgroundColor3 = "Panel" }, "GUIController")
            local brandTitle = Inst("TextLabel", brandFrame)
            brandTitle.Position = U2(0, 10, 0, 6)
            brandTitle.Size = U2(1, -20, 0, 24)
            brandTitle.BackgroundTransparency = 1
            brandTitle.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
            brandTitle.Text = "HL TEAM"
            brandTitle.TextSize = 17
            brandTitle.Font = getFont("GothamBold")
            local bg2 = Inst("UIGradient", brandTitle)
            bg2.Color = HL.Environment.ColorSequenceNew({
                HL.Environment.ColorSequenceKeypointNew(0, HL.Environment.Color3FromHex("#FF2E63")),
                HL.Environment.ColorSequenceKeypointNew(0.5, HL.Environment.Color3FromHex("#8B5CF6")),
                HL.Environment.ColorSequenceKeypointNew(1, HL.Environment.Color3FromHex("#22D3EE")),
            })
            local brandSub = Inst("TextLabel", brandFrame)
            brandSub.Position = U2(0, 10, 0, 32)
            brandSub.Size = U2(1, -20, 0, 16)
            brandSub.BackgroundTransparency = 1
            brandSub.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
            brandSub.Text = "BLOX FRUITS HUB • NIGHTFALL"
            brandSub.TextSize = 10
            brandSub.Font = getFont("GothamBold")
            HL.ThemeManager.bind(brandSub, { TextColor3 = "Muted" }, "GUIController")
        end

        -- Tạo và lắp đặt tất cả Tab theo 10 nhóm sidebar (accordion):
        -- header nhóm luôn hiển thị, nút tab con chỉ hiện khi nhóm đang mở.
        local tabs = HL.Constants.REQUIRED_TABS
        local tabById = {}
        for i = 1, #tabs do
            tabById[tabs[i].id] = tabs[i]
        end
        GUIController._tabHandles = {}
        GUIController._groupHeaders = {}
        GUIController._tabGroupOf = {}
        GUIController._expandedGroup = "HOME"
        local usedTabIds = {}

        local function buildOneTab(tDef)
            local th = HL.GUIFactory.createTab({
                id = tDef.id,
                title = tDef.title,
                icon = tDef.icon,
                desc = tDef.desc,
                sidebarParent = sidebar,
                contentParent = contentArea,
                onSelect = function(chosenId)
                    GUIController.selectTab(chosenId)
                end,
            })
            GUIController._tabHandles[tDef.id] = th
            local tabMod = HL.Tabs[tDef.id]
            if tabMod and type(tabMod.build) == "function" then
                HL.ErrorHandler.safeCall("GUIController", "BuildTab:" .. tDef.id, function()
                    tabMod.build(th, GUIController)
                end, tDef.id)
            end
        end

        local groups = HL.Constants.TAB_GROUPS or {}
        for gi = 1, #groups do
            local grp = groups[gi]
            local hdr = Inst("TextButton", sidebar)
            hdr.Name = "GroupHdr_" .. tostring(grp.id)
            hdr.Size = U2(1, 0, 0, 30)
            hdr.AutoButtonColor = false
            hdr.BorderSizePixel = 0
            hdr.Text = ""
            local hc = Inst("UICorner", hdr)
            hc.CornerRadius = U1(0, 7)
            HL.ThemeManager.bind(hdr, { BackgroundColor3 = "Panel" }, "GUIController")
            local hLbl = Inst("TextLabel", hdr)
            hLbl.Size = U2(1, -12, 1, 0)
            hLbl.Position = U2(0, 10, 0, 0)
            hLbl.BackgroundTransparency = 1
            hLbl.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
            hLbl.Text = string.format("%s %s", tostring(grp.icon or ""), tostring(grp.title or grp.id))
            hLbl.TextSize = 11
            hLbl.Font = getFont("GothamBold")
            HL.ThemeManager.bind(hLbl, { TextColor3 = "Text" }, "GUIController")
            GUIController._groupHeaders[grp.id] = { Button = hdr, Label = hLbl, Title = grp.title, Icon = grp.icon }
            HL.ConnectionManager.connect("GUIController", hdr.MouseButton1Click, function()
                GUIController._expandedGroup = grp.id
                applyGroupVisibility()
                local gtabs = grp.tabs or {}
                if gtabs[1] ~= nil then
                    GUIController.selectTab(gtabs[1])
                end
            end)
            local gtabs = grp.tabs or {}
            for ti = 1, #gtabs do
                local tDef = tabById[gtabs[ti]]
                if tDef ~= nil then
                    usedTabIds[tDef.id] = true
                    GUIController._tabGroupOf[tDef.id] = grp.id
                    buildOneTab(tDef)
                end
            end
        end

        -- Dự phòng: tab nào chưa thuộc nhóm nào vẫn được dựng để không mất tab
        for i = 1, #tabs do
            if not usedTabIds[tabs[i].id] then
                buildOneTab(tabs[i])
            end
        end

        GUIController._sidebarObj = sidebar
        GUIController._contentObj = contentArea
        applyGroupVisibility()
        GUIController.selectTab("MAIN")
        GUIController.applyTwoColumnLayout(HL.StateManager.get("TwoColumnLayout", true) == true)
        local startCollapsed = HL.StateManager.get("SidebarCollapsed", false) == true
        pcall(function()
            if HL.DeviceManager.getDeviceInfo().IsMobile == true then
                startCollapsed = true
            end
        end)
        GUIController.applySidebarCollapsed(startCollapsed)
        if HL.StateManager.get("WindowMaximized", false) == true then
            GUIController.applyWindowMaximized(true)
        end

        -- Thẻ người dùng cuối sidebar (theo mẫu): tên thật từ snapshot + trạng thái key đã lưu.
        do
            local userCard = Inst("Frame", sidebar)
            userCard.Name = "SidebarUserCard"
            userCard.Size = U2(1, 0, 0, 54)
            userCard.BorderSizePixel = 0
            local uc = Inst("UICorner", userCard)
            uc.CornerRadius = U1(0, 8)
            HL.ThemeManager.bind(userCard, { BackgroundColor3 = "Panel" }, "GUIController")
            local snapNow = HL.Utility.readPlayerSnapshot()
            local keyStateText = "Key: mở tab KEYS để xác thực"
            pcall(function()
                local kr = HL.KeySystem._lastResult
                if type(kr) == "table" and kr.valid == true then
                    keyStateText = "Key: hợp lệ"
                end
            end)
            local userName = Inst("TextLabel", userCard)
            userName.Position = U2(0, 10, 0, 6)
            userName.Size = U2(1, -20, 0, 18)
            userName.BackgroundTransparency = 1
            userName.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
            userName.Text = tostring(snapNow.PlayerName ~= nil and snapNow.PlayerName ~= "N/A" and snapNow.PlayerName or "HL_PLAYER")
            userName.TextSize = 12
            userName.Font = getFont("GothamBold")
            HL.ThemeManager.bind(userName, { TextColor3 = "Text" }, "GUIController")
            local userSub = Inst("TextLabel", userCard)
            userSub.Position = U2(0, 10, 0, 26)
            userSub.Size = U2(1, -20, 0, 16)
            userSub.BackgroundTransparency = 1
            userSub.TextXAlignment = EnumItem("TextXAlignment", "Left", "Left")
            userSub.Text = keyStateText .. " • v" .. tostring(HL.Header.Version)
            userSub.TextSize = 10
            userSub.Font = getFont("Gotham")
            HL.ThemeManager.bind(userSub, { TextColor3 = "Muted" }, "GUIController")
        end

        -- Đăng ký phím tắt Toggle UI và Panic Key
        HL.InputManager.registerKeybind("ToggleUI", HL.StateManager.get("ToggleKey", "RightShift"), "GUIController", function()
            if GUIController._minimized or GUIController._closed then
                GUIController.reopenWindow()
            else
                GUIController.toggleMinimize()
            end
        end)
        HL.InputManager.registerKeybind("PanicShortcut", HL.StateManager.get("PanicKey", "End"), "GUIController", function()
            HL.PanicManager.trigger("HotkeyPanic")
        end)

        -- Đồng bộ Scale, Transparency, ScreenshotLayout khi state thay đổi
        HL.StateManager.subscribe("UIScale", "GUIController", function(sc)
            if winObj.UIScale then
                winObj.UIScale.Scale = HL.DeviceManager.computeResponsiveScale(HL.Constants.WINDOW_WIDTH, HL.Constants.WINDOW_HEIGHT, sc)
            end
        end)
        HL.StateManager.subscribe("Transparency", "GUIController", function(tr)
            pcall(function()
                mainFrame.BackgroundTransparency = HL.MathHelper.clamp(tonumber(tr) or 0, 0, 0.6)
            end)
        end)
        HL.StateManager.subscribe("ScreenshotLayout", "GUIController", function(cleanMode)
            local hideChrome = (cleanMode == true)
            statusBar.Visible = not hideChrome
            searchWrap.Visible = not hideChrome
        end)
        HL.StateManager.subscribe("ToggleKey", "GUIController", function(newKey)
            HL.InputManager.updateKeybind("ToggleUI", newKey)
        end)

        -- Vòng lặp cập nhật Status Bar
        GUIController._statusLoop = HL.Utility.LoopManager.createLoop("StatusBarLoop", "GUIController", 0.5, function()
            if GUIController._statusLabel == nil then
                return
            end
            local m = HL.PerformanceMonitor.getMetrics()
            GUIController._statusLabel.Text = string.format(
                "HL TEAM • FPS: %s | Ping: %s | Mem: %s | Conns: %d | Loops: %d | Uptime: %s",
                tostring(m.FPS),
                tostring(m.Ping),
                tostring(m.Memory),
                m.ActiveConnections,
                m.ActiveLoops,
                tostring(m.Uptime)
            )
        end)
        GUIController._statusLoop:start()

        HL.Logger.INFO(
            "GUIController",
            "Đã dựng hoàn chỉnh "
                .. tostring(HL.Constants.WINDOW_WIDTH)
                .. "x"
                .. tostring(HL.Constants.WINDOW_HEIGHT)
                .. " NIGHTFALL UI với "
                .. tostring(#tabs)
                .. " Tab (10 nhóm)"
        )
        return true
    end

    function GUIController.reloadUI()
        GUIController.destroy()
        if HL.GUIFactory ~= nil and type(HL.GUIFactory.init) == "function" then
            HL.GUIFactory.init()
        end
        GUIController.init()
        GUIController.mount()
        HL.NotificationManager.push({
            title = "GUIController",
            message = "Đã nạp lại giao diện thành công",
            type = "SUCCESS",
        })
        return true
    end

    function GUIController.init()
        GUIController._status = "IMPLEMENTED"
        return true
    end

    function GUIController.stop()
        if GUIController._statusLoop ~= nil then
            GUIController._statusLoop:stop()
        end
        HL.ConnectionManager.disconnectByOwner("GUIController")
        GUIController._status = "STOPPED"
        return true
    end

    function GUIController.destroy()
        GUIController.stop()
        if GUIController._statusLoop ~= nil then
            GUIController._statusLoop:destroy()
            GUIController._statusLoop = nil
        end
        for _, th in pairs(GUIController._tabHandles) do
            if th and th.Destroy then
                pcall(th.Destroy, th)
            end
        end
        -- Sửa rò rỉ (QA P24): hủy MỌI component đã đăng ký trong GUIFactory
        -- (control bên trong từng tab, không chỉ tab handle) để ngắt kết nối
        -- theo owner và gỡ khỏi danh sách searchable. Nếu không, mỗi lần
        -- reloadUI cộng dồn hàng nghìn kết nối chết.
        if HL.GUIFactory ~= nil and type(HL.GUIFactory.destroy) == "function" then
            pcall(HL.GUIFactory.destroy)
        end
        GUIController._tabHandles = {}
        GUIController._groupHeaders = {}
        GUIController._tabGroupOf = {}
        GUIController._expandedGroup = "HOME"
        if GUIController._windowHandle ~= nil then
            pcall(GUIController._windowHandle.Destroy, GUIController._windowHandle)
            GUIController._windowHandle = nil
        end
        GUIController._winObj = nil
        GUIController._floatingPill = nil
        GUIController._notifContainer = nil
        GUIController._dialogLayer = nil
        GUIController._statusLabel = nil
        GUIController._searchBanner = nil
        GUIController._sidebarObj = nil
        GUIController._contentObj = nil
        GUIController._collapseBtn = nil
        GUIController._maxBtn = nil
        GUIController._sidebarCollapsed = false
        GUIController._maximized = false
        GUIController._savedFrameSize = nil
        GUIController._savedFramePos = nil
        GUIController._status = "DESTROYED"
        return true
    end

    function GUIController.getStatus()
        return {
            name = GUIController.Name,
            status = GUIController._status,
            mounted = (GUIController._windowHandle ~= nil),
            minimized = GUIController._minimized,
            closed = GUIController._closed,
            tabCount = HL.TableHelper.count(GUIController._tabHandles),
            expandedGroup = GUIController._expandedGroup,
            groupCount = #(HL.Constants.TAB_GROUPS or {}),
            sidebarCollapsed = GUIController._sidebarCollapsed == true,
            maximized = GUIController._maximized == true,
            twoColumnLayout = HL.StateManager.get("TwoColumnLayout", true) == true,
            recentTabs = (function()
                local out = {}
                local rec = GUIController._recentTabs or {}
                for i = 1, #rec do
                    out[i] = rec[i]
                end
                return out
            end)(),
        }
    end

    registerModule("GUIController", GUIController)
end

-- ============================================================================
-- CƠ SỞ DỮ LIỆU THAM KHẢO CHÍNH XÁC & PHÂN LOẠI TRẠNG THÁI XÁC MINH
-- Lưu ý: Không bịa giá Beli/Robux, HP Boss, Respawn time, hoặc CFrame ngẫu nhiên.
-- ============================================================================
do
    local FRUITS = {
        {
            Name = "Rocket",
            Rarity = "Common",
            Category = "Natural",
            Desc = "Trái cơ bản phóng tên lửa và lướt ngắn.",
            SkillKeys = { "Z", "X", "C", "F" },
            Skills = { "Missile Fist", "Air Strike", "Rocket Crash", "Blast Off" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Spin",
            Rarity = "Common",
            Category = "Natural",
            Desc = "Xoay chi tiết cơ thể tạo gió và bay lượn.",
            SkillKeys = { "Z", "X", "C", "F" },
            Skills = { "Razor Wind", "Tornado Spin", "Vortex", "Helicopter Flight" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Blade",
            Rarity = "Common",
            Category = "Natural",
            Desc = "Miễn sát thương kiếm thường (Chop rework).",
            SkillKeys = { "Z", "X", "C", "F" },
            Skills = { "Quick Slash", "Whirlwind", "Blade Dance", "Blade Flight" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Spring",
            Rarity = "Common",
            Category = "Natural",
            Desc = "Biến chân thành lò xo để bật nhảy và lao nhanh.",
            SkillKeys = { "Z", "X", "C", "F" },
            Skills = { "Spring Snipe", "Spring Cannon", "Spring Hop", "Spring Leap" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Bomb",
            Rarity = "Common",
            Category = "Natural",
            Desc = "Kích nổ diện rộng và đặt mìn.",
            SkillKeys = { "Z", "X", "C", "F" },
            Skills = { "Targeted Bomb", "Bomb Grab", "Land Mines", "Self Destruct" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Smoke",
            Rarity = "Common",
            Category = "Elemental",
            Desc = "Hệ Elemental tạo khói và bay thả bom khói.",
            SkillKeys = { "Z", "X", "C", "F" },
            Skills = { "Smoke Slam", "Smoke Liberation", "Smoke Blast", "Smoke Bomber" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Spike",
            Rarity = "Common",
            Category = "Natural",
            Desc = "Tạo gai nhọn xuyên giáp từ mặt đất.",
            SkillKeys = { "Z", "X", "C", "F" },
            Skills = { "Spike Summon", "Whirlwind Spikes", "Spike Ball", "Spiky Roll" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Flame",
            Rarity = "Uncommon",
            Category = "Elemental",
            Desc = "Hệ Elemental lửa, hỗ trợ Awakening Raid.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Fire Bullets", "Burning Blast", "Fire Column", "Flame Destroyer", "Fire Flight" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Falcon",
            Rarity = "Uncommon",
            Category = "Beast",
            Desc = "Biến cánh chim ưng tăng cơ động trên không.",
            SkillKeys = { "Z", "X", "C", "F" },
            Skills = { "Plumage", "Soaring Talon", "Windburst", "Winged Flight" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Ice",
            Rarity = "Uncommon",
            Category = "Elemental",
            Desc = "Đóng băng mục tiêu, đi trên mặt nước, có Awakening.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Ice Spears", "Ice Surge", "Ice Bird", "Glacial Epoch", "Ice Skating" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Sand",
            Rarity = "Uncommon",
            Category = "Elemental",
            Desc = "Khống chế cát và bão cát, có Awakening.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Desert Funeral", "Sand Coffin", "Sand Tornado", "Heavy Sand", "Sand Flight" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Dark",
            Rarity = "Uncommon",
            Category = "Elemental",
            Desc = "Hút và khống chế mạnh cho combo PvP, có Awakening.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Dark Rocks", "Black Spiral", "Black Hole", "Dark Bomb", "Dimensional Travel" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Diamond",
            Rarity = "Uncommon",
            Category = "Natural",
            Desc = "Bọc giáp kim cương giảm sát thương nhận vào.",
            SkillKeys = { "Z", "X", "C", "V" },
            Skills = { "Encrust", "Diamond Hail", "Beaming Tackle", "Solar Flare" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Light",
            Rarity = "Rare",
            Category = "Elemental",
            Desc = "Bay cực nhanh, farm Sea 1 tốt, có Awakening.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Light Ray", "Barrage of Light", "Reflection Kick", "Sky Beam", "Light Flight" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Rubber",
            Rarity = "Rare",
            Category = "Natural",
            Desc = "Miễn nhiễm điện (Rumble/Gun), đòn đánh co giãn.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Pistol", "Bazooka", "Gatling", "Transformation", "Slingshot" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Barrier",
            Rarity = "Rare",
            Category = "Natural",
            Desc = "Tạo tường chắn bảo vệ và cầu thang khiên.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Barrier Wall", "Barrier Towers", "Surprise Attack", "Barrier Prison", "Barrier Stairs" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Ghost",
            Rarity = "Rare",
            Category = "Natural",
            Desc = "Hồi sinh lần hai và triệu hồi phân thân ma (Revive rework).",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Shivering Slash", "Ghostly Possession", "Cackle", "Ghost Busters", "Wandering Soul" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Magma",
            Rarity = "Legendary",
            Category = "Elemental",
            Desc = "Sát thương đốt cực cao, rất mạnh khi săn Sea Events.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Magma Clap", "Magma Eruption", "Magma Fist", "Magma Meteor", "Magma Floor" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Door",
            Rarity = "Legendary",
            Category = "Natural",
            Desc = "Tên cũ trước khi rework thành Portal.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Door Dash", "Dimensional Rift", "World Warp" },
            VerificationStatus = "PARTIAL",
        },
        {
            Name = "Portal",
            Rarity = "Legendary",
            Category = "Natural",
            Desc = "Dịch chuyển tức thời giữa các đảo và chiều không gian.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Portal Dash", "Parallel Escape", "World Warp", "Dimensional Rift", "Quantum Leap" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Quake",
            Rarity = "Legendary",
            Category = "Natural",
            Desc = "Chấn động diện rộng, phá Instinct, có Awakening.",
            SkillKeys = { "Z", "X", "C", "V" },
            Skills = { "Quake Punch", "Quake Sphere", "Fatal Demise", "Seaquake" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Buddha",
            Rarity = "Legendary",
            Category = "Beast",
            Desc = "Biến khổng lồ tăng tầm đánh Melee/Sword và giảm sát thương.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Transform", "Impact", "Heavenly Impact", "Twilight of the Gods", "Retribution Dash" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Love",
            Rarity = "Legendary",
            Category = "Natural",
            Desc = "Gây choáng tim hồng, cưỡi hồng hạc và triệu hồi bạn đồng hành.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Heart Shot", "Cupid's Zone", "Irresistible Attraction", "Besto Friendo", "Flamingo Ride" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Spider",
            Rarity = "Legendary",
            Category = "Natural",
            Desc = "Tơ nhện cơ động và cắt diện rộng (String rework).",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Silk Prison", "Multi-String", "Overheated Thread", "Ultimate Thread", "Spider Highway" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Sound",
            Rarity = "Legendary",
            Category = "Natural",
            Desc = "Tích nhịp Tempo buff đồng đội và sát thương âm thanh.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Rhapsody Notes", "Fortissimo", "Prestissimo", "Glorious Harmony", "Disco Flight" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Phoenix",
            Rarity = "Legendary",
            Category = "Beast",
            Desc = "Bay phượng hoàng và hồi máu cho bản thân/đồng đội.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Cannon", "Regeneration Flames", "Fast Kick", "Transformation", "Hybrid Flight" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Rumble",
            Rarity = "Legendary",
            Category = "Elemental",
            Desc = "Sấm sét nhiều bước dịch chuyển và khống chế mạnh.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Sky Dragon", "Thunderball", "Sky Judgement", "Thunderstorm", "Electric Flash" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Paw",
            Rarity = "Legendary",
            Category = "Natural",
            Desc = "Đạn nén áp suất tầm xa (đã đổi tên thành Pain).",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Heavy Pressure", "Barrage", "Self Repel", "Torture", "Repel" },
            VerificationStatus = "PARTIAL",
        },
        {
            Name = "Gravity",
            Rarity = "Mythical",
            Category = "Natural",
            Desc = "Điều khiển trọng lực và triệu hồi thiên thạch.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Gravity Push", "Meteor Pitch", "Gravity Obeisance", "Meteor Rain", "Asteroid Flight" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Dough",
            Rarity = "Mythical",
            Category = "Natural",
            Desc = "Combo PvP hàng đầu sau khi thức tỉnh đầy đủ.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Missile Jab", "Pastry River", "Piercing Clothesline", "Dough Fist Fusillade", "Scorching Donut" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Shadow",
            Rarity = "Mythical",
            Category = "Natural",
            Desc = "Tích Umbra Meter tung kỹ năng bóng tối hút máu.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Somber Rebellion", "Shade Nest", "Nightmare Leech", "Corvus Torment", "Umbra Flight" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Venom",
            Rarity = "Mythical",
            Category = "Natural",
            Desc = "Độc tố rút máu theo thời gian và biến hình Hydra.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Venomous Shot", "Noxious Shot", "Poison Daggers", "Transformation", "Serpent's Wrath" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Control",
            Rarity = "Mythical",
            Category = "Natural",
            Desc = "Tạo vùng Control Area ném vật thể và chém không gian.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Control Area", "Echo Knife", "Levitate", "Gamma Rush", "Teleport" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Spirit",
            Rarity = "Mythical",
            Category = "Natural",
            Desc = "Triệu hồi linh hồn lửa/băng hỗ trợ tấn công và hồi phục.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Frostfire", "Wrath of Ra", "End of Times", "Soul Parade", "Spirit Flight" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Dragon",
            Rarity = "Mythical",
            Category = "Beast",
            Desc = "Hóa rồng khổng lồ với hơi thở rồng và diện rộng cực lớn.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Heatwave Beam", "Dragonic Claw", "Scorching Downfall", "Transformation", "Draconic Soar" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Leopard",
            Rarity = "Mythical",
            Category = "Beast",
            Desc = "Tốc độ cận chiến cao và sát thương bùng nổ khi biến hình.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Finger Revolver", "Spiraling Kick", "Afterimage Assault", "Transformation", "Body Flicker" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Kitsune",
            Rarity = "Mythical",
            Category = "Beast",
            Desc = "Hồ ly xanh tốc độ cao, chạy trên nước khi biến dạng.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Accursed Enchantment", "Wild Assault", "Fox Fire Disruption", "Transformation", "Tails of Burning Agony" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Mammoth",
            Rarity = "Mythical",
            Category = "Beast",
            Desc = "Chống chịu cao và húc dẫm diện rộng khi hóa voi ma mút.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Ancient Cutter", "True Prehistoric Punt", "Colossal Crusher", "Transformation", "Stampede" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "T-Rex",
            Rarity = "Mythical",
            Category = "Beast",
            Desc = "Gắn dấu Prey Mark gây sát thương liên tục khi hóa khủng long.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Tail Swipe", "Predatory Screech", "Hunter's Rage", "Transformation", "Reptilian Leap" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Gas",
            Rarity = "Mythical",
            Category = "Elemental",
            Desc = "Hệ Elemental khí độc với trạng thái biến hình giáp khí.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Suffocating Fumes", "Smog Burst", "Toxic Cloud", "Transformation", "Gas Flight" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Yeti",
            Rarity = "Mythical",
            Category = "Beast",
            Desc = "Băng tuyết cận chiến mạnh, quăng khối băng và biến người tuyết.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Frostbite", "Glacier Tackle", "Avalanche", "Transformation", "Arctic Leap" },
            VerificationStatus = "VERIFIED",
        },
        {
            Name = "Magnet",
            Rarity = "Mythical",
            Category = "Natural",
            Desc = "Điều khiển từ trường hút/đẩy kim loại.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Magnetic Pull", "Scrap Cannon", "Polarity Shift", "Electromagnetic Storm", "Maglev" },
            VerificationStatus = "PARTIAL",
        },
        {
            Name = "Blizzard",
            Rarity = "Legendary",
            Category = "Elemental",
            Desc = "Bão tuyết diện rộng farm và phòng thủ tốt.",
            SkillKeys = { "Z", "X", "C", "V", "F" },
            Skills = { "Snowflake Shuriken", "White Out", "Howling Wind", "Blizzard Domain", "Tornado Flight" },
            VerificationStatus = "VERIFIED",
        },
    }
    for i = 1, #FRUITS do
        local f = FRUITS[i]
        f.Image = ""
        f.ImageStatus = "UNVERIFIED"
        f.DatabaseVersion = "4.0.0-BF-Ref"
        f.BeliPrice = "UNVERIFIED (Not fabricated)"
        f.RobuxPrice = "UNVERIFIED (Not fabricated)"
    end
    HL.Data.Fruits = FRUITS

    HL.Data.Islands = {
        { Sea = "Sea 1", Name = "Starter Island (Pirate / Marine)", LevelRange = "1 - 14", Status = "VERIFIED_NAME" },
        { Sea = "Sea 1", Name = "Jungle", LevelRange = "15 - 29", Status = "VERIFIED_NAME" },
        { Sea = "Sea 1", Name = "Pirate Village", LevelRange = "30 - 59", Status = "VERIFIED_NAME" },
        { Sea = "Sea 1", Name = "Desert", LevelRange = "60 - 89", Status = "VERIFIED_NAME" },
        { Sea = "Sea 1", Name = "Middle Town", LevelRange = "Hub / Safe Zone", Status = "VERIFIED_NAME" },
        { Sea = "Sea 1", Name = "Frozen Village", LevelRange = "90 - 119", Status = "VERIFIED_NAME" },
        { Sea = "Sea 1", Name = "Marine Fortress", LevelRange = "120 - 149", Status = "VERIFIED_NAME" },
        { Sea = "Sea 1", Name = "Skylands", LevelRange = "150 - 189", Status = "VERIFIED_NAME" },
        { Sea = "Sea 1", Name = "Prison", LevelRange = "190 - 274", Status = "VERIFIED_NAME" },
        { Sea = "Sea 1", Name = "Colosseum", LevelRange = "225 - 299", Status = "VERIFIED_NAME" },
        { Sea = "Sea 1", Name = "Magma Village", LevelRange = "300 - 374", Status = "VERIFIED_NAME" },
        { Sea = "Sea 1", Name = "Underwater City", LevelRange = "375 - 449", Status = "VERIFIED_NAME" },
        { Sea = "Sea 1", Name = "Upper Skylands", LevelRange = "450 - 624", Status = "VERIFIED_NAME" },
        { Sea = "Sea 1", Name = "Fountain City", LevelRange = "625 - 700", Status = "VERIFIED_NAME" },

        { Sea = "Sea 2", Name = "Kingdom of Rose", LevelRange = "700 - 874", Status = "VERIFIED_NAME" },
        { Sea = "Sea 2", Name = "Green Zone", LevelRange = "875 - 974", Status = "VERIFIED_NAME" },
        { Sea = "Sea 2", Name = "Graveyard", LevelRange = "975 - 1099", Status = "VERIFIED_NAME" },
        { Sea = "Sea 2", Name = "Snow Mountain", LevelRange = "1100 - 1199", Status = "VERIFIED_NAME" },
        { Sea = "Sea 2", Name = "Hot and Cold", LevelRange = "1100 - 1299", Status = "VERIFIED_NAME" },
        { Sea = "Sea 2", Name = "Cursed Ship", LevelRange = "1000 - 1349", Status = "VERIFIED_NAME" },
        { Sea = "Sea 2", Name = "Ice Castle", LevelRange = "1350 - 1424", Status = "VERIFIED_NAME" },
        { Sea = "Sea 2", Name = "Forgotten Island", LevelRange = "1425 - 1500", Status = "VERIFIED_NAME" },
        { Sea = "Sea 2", Name = "Dark Arena", LevelRange = "1000+ (Boss)", Status = "VERIFIED_NAME" },

        { Sea = "Sea 3", Name = "Port Town", LevelRange = "1500 - 1574", Status = "VERIFIED_NAME" },
        { Sea = "Sea 3", Name = "Hydra Island", LevelRange = "1575 - 1699", Status = "VERIFIED_NAME" },
        { Sea = "Sea 3", Name = "Great Tree", LevelRange = "1700 - 1774", Status = "VERIFIED_NAME" },
        { Sea = "Sea 3", Name = "Floating Turtle", LevelRange = "1775 - 1999", Status = "VERIFIED_NAME" },
        { Sea = "Sea 3", Name = "Castle on the Sea", LevelRange = "Hub / Safe Zone", Status = "VERIFIED_NAME" },
        { Sea = "Sea 3", Name = "Haunted Castle", LevelRange = "1975 - 2074", Status = "VERIFIED_NAME" },
        { Sea = "Sea 3", Name = "Sea of Treats", LevelRange = "2075 - 2449", Status = "VERIFIED_NAME" },
        { Sea = "Sea 3", Name = "Tiki Outpost", LevelRange = "2450+", Status = "VERIFIED_NAME" },
        { Sea = "Sea 3", Name = "Submerged Island", LevelRange = "Update Reference", Status = "UNVERIFIED" },
    }

    HL.Data.Bosses = {
        {
            Name = "The Gorilla King",
            Sea = "Sea 1",
            Level = "25",
            Location = "Jungle",
            SpawnInfo = "Tự nhiên theo chu kỳ đảo",
            Reward = "EXP / Beli (UNVERIFIED số cụ thể)",
            Drops = "Không có vật phẩm hiếm cố định",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Bobby",
            Sea = "Sea 1",
            Level = "55",
            Location = "Pirate Village",
            SpawnInfo = "Tự nhiên tại khu vực trung tâm",
            Reward = "EXP / Beli",
            Drops = "Không",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "The Saw",
            Sea = "Sea 1",
            Level = "100",
            Location = "Middle Town",
            SpawnInfo = "Spawn định kỳ khu vực ngoài rìa",
            Reward = "EXP / Beli",
            Drops = "Shark Saw (Sword)",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Yeti",
            Sea = "Sea 1",
            Level = "110",
            Location = "Frozen Village",
            SpawnInfo = "Spawn trong hang/vùng băng",
            Reward = "EXP / Beli",
            Drops = "Yeti Fur (Material)",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Vice Admiral",
            Sea = "Sea 1",
            Level = "130",
            Location = "Marine Fortress",
            SpawnInfo = "Trong pháo đài Hải Quân",
            Reward = "EXP / Beli",
            Drops = "Vice Admiral's Coat",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Saber Expert",
            Sea = "Sea 1",
            Level = "200",
            Location = "Jungle",
            SpawnInfo = "Mở phòng bí mật sau giải đố nút bấm",
            Reward = "EXP / Beli",
            Drops = "Saber (Sword)",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Chief Warden",
            Sea = "Sea 1",
            Level = "230",
            Location = "Prison",
            SpawnInfo = "Khu vực sân nhà tù",
            Reward = "EXP / Beli",
            Drops = "Warden's Sword",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Magma Admiral",
            Sea = "Sea 1",
            Level = "350",
            Location = "Magma Village",
            SpawnInfo = "Bên trong núi lửa",
            Reward = "EXP / Beli",
            Drops = "Refined Musket",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Fishman Lord",
            Sea = "Sea 1",
            Level = "425",
            Location = "Underwater City",
            SpawnInfo = "Cuối đảo người cá",
            Reward = "EXP / Beli",
            Drops = "Trident",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Thunder God",
            Sea = "Sea 1",
            Level = "575",
            Location = "Upper Skylands",
            SpawnInfo = "Đỉnh đền trên mây",
            Reward = "EXP / Beli",
            Drops = "Pole (1st Form)",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Cyborg",
            Sea = "Sea 1",
            Level = "675",
            Location = "Fountain City",
            SpawnInfo = "Khu vực sau đảo",
            Reward = "EXP / Beli",
            Drops = "Cool Shades",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Greybeard",
            Sea = "Sea 1",
            Level = "750",
            Location = "Marine Fortress",
            SpawnInfo = "Raid Boss spawn định kỳ",
            Reward = "EXP / Beli",
            Drops = "Bisento V2",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },

        {
            Name = "Diamond",
            Sea = "Sea 2",
            Level = "750",
            Location = "Kingdom of Rose",
            SpawnInfo = "Khu vực đồi hoa hồng",
            Reward = "EXP / Beli",
            Drops = "Longsword",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Jeremy",
            Sea = "Sea 2",
            Level = "850",
            Location = "Kingdom of Rose",
            SpawnInfo = "Trên đỉnh núi đá",
            Reward = "EXP / Beli",
            Drops = "Black Spikey Coat",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Fajita",
            Sea = "Sea 2",
            Level = "925",
            Location = "Green Zone",
            SpawnInfo = "Khu vực trung tâm rừng",
            Reward = "EXP / Beli",
            Drops = "Gravity Cane",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Don Swan",
            Sea = "Sea 2",
            Level = "1000",
            Location = "The Mansion (Kingdom of Rose)",
            SpawnInfo = "Cần nộp trái cho Trevor mở phòng",
            Reward = "EXP / Beli",
            Drops = "Swan Glasses",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Darkbeard",
            Sea = "Sea 2",
            Level = "1000",
            Location = "Dark Arena",
            SpawnInfo = "Triệu hồi bằng Fist of Darkness",
            Reward = "Fragments / EXP",
            Drops = "Dark Coat",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Smoke Admiral",
            Sea = "Sea 2",
            Level = "1150",
            Location = "Hot and Cold",
            SpawnInfo = "Bên khu vực nóng",
            Reward = "EXP / Beli",
            Drops = "Jitte",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Awakened Ice Admiral",
            Sea = "Sea 2",
            Level = "1350",
            Location = "Ice Castle",
            SpawnInfo = "Phòng chính lâu đài băng",
            Reward = "EXP / Beli",
            Drops = "Hidden Key / Library Key",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Tide Keeper",
            Sea = "Sea 2",
            Level = "1475",
            Location = "Forgotten Island",
            SpawnInfo = "Đỉnh đảo",
            Reward = "EXP / Beli",
            Drops = "Dragon Trident",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },

        {
            Name = "Stone",
            Sea = "Sea 3",
            Level = "1500",
            Location = "Port Town",
            SpawnInfo = "Trên vách đá cảng",
            Reward = "EXP / Beli",
            Drops = "Pilot Helmet",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Island Empress",
            Sea = "Sea 3",
            Level = "1675",
            Location = "Hydra Island",
            SpawnInfo = "Đỉnh đền Hydra",
            Reward = "EXP / Beli",
            Drops = "Serpent Bow",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Kilo Admiral",
            Sea = "Sea 3",
            Level = "1750",
            Location = "Great Tree",
            SpawnInfo = "Khu vực chân đại thụ",
            Reward = "EXP / Beli",
            Drops = "Lei",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Captain Elephant",
            Sea = "Sea 3",
            Level = "1875",
            Location = "Floating Turtle",
            SpawnInfo = "Bãi rùa nổi",
            Reward = "EXP / Beli",
            Drops = "Twin Hooks",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Beautiful Pirate",
            Sea = "Sea 3",
            Level = "1950",
            Location = "Floating Turtle (Secret Arena)",
            SpawnInfo = "Phòng cổng bí mật",
            Reward = "EXP / Beli",
            Drops = "Canvander",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Soul Reaper",
            Sea = "Sea 3",
            Level = "2000",
            Location = "Haunted Castle",
            SpawnInfo = "Triệu hồi bằng Hallow Essence",
            Reward = "Bones / EXP",
            Drops = "Hallow Scythe",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Cake Queen",
            Sea = "Sea 3",
            Level = "2175",
            Location = "Sea of Treats",
            SpawnInfo = "Đảo kem / bánh",
            Reward = "EXP / Beli",
            Drops = "Buddy Sword",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Cake Prince / Dough King",
            Sea = "Sea 3",
            Level = "2300",
            Location = "Sea of Treats",
            SpawnInfo = "Hạ 500 NPC + Sweet Chalice (Dough King)",
            Reward = "Fragments / EXP",
            Drops = "Pale Scarf / Mirror Fractal / Red Key",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
        {
            Name = "rip_indra True Form",
            Sea = "Sea 3",
            Level = "1500+",
            Location = "Castle on the Sea",
            SpawnInfo = "God's Chalice + 3 Haki màu",
            Reward = "Fragments / EXP",
            Drops = "Valkyrie Helmet / Dark Dagger",
            HP = "UNVERIFIED",
            RespawnTime = "UNVERIFIED",
            Status = "VERIFIED_REF",
        },
    }
end

-- ============================================================================
-- 24. TAB MAIN (Dashboard & Diagnostic Overview)
-- ============================================================================
do
    local TabMain = {
        Name = "TabMain",
        _cards = {},
        _loop = nil,
        _status = "NOT_STARTED",
    }

    local function refreshDashboard()
        local snap = HL.Utility.readPlayerSnapshot()
        local m = HL.PerformanceMonitor.getMetrics()
        local dev = HL.DeviceManager.getDeviceInfo()
        local c = TabMain._cards

        if c.playerCard then
            c.playerCard:SetValue(string.format("%s (@%s) | ID: %s", snap.DisplayName, snap.PlayerName, snap.UserId), true)
        end
        if c.charCard then
            c.charCard:SetValue(string.format("%s | Rig: %s | HP: %s/%s", snap.CharacterState, snap.RigType, snap.Health, snap.MaxHealth), true)
        end
        if c.progCard then
            c.progCard:SetValue(
                string.format(
                    "Lv: %s | Beli: %s | Frag: %s | Bounty: %s | EXP: %s",
                    snap.Level,
                    snap.Currency,
                    snap.Fragments,
                    snap.Bounty or "N/A",
                    snap.Experience or "N/A"
                ),
                true
            )
        end
        if c.locCard then
            c.locCard:SetValue(string.format("Place: %s | JobId: %s | Pos: %s", snap.PlaceId, snap.JobId or "N/A", snap.PositionText), true)
        end
        if c.perfCard then
            c.perfCard:SetValue(string.format("FPS: %s | Ping: %s | Time: %s", tostring(m.FPS), tostring(m.Ping), tostring(m.Uptime)), true)
        end
        if c.envCard then
            c.envCard:SetValue({
                status = HL.Environment.Mode == "ROBLOX_CLIENT" and "ACTIVE" or HL.Environment.Mode,
                detail = string.format("Device: %s | Exec: %s", dev.Platform, HL.Environment.ExecutorName),
            }, true)
        end
        if c.featCard then
            c.featCard:SetValue({
                status = HL.Runtime.SafeState and "BLOCKED" or "IMPLEMENTED",
                detail = string.format("Conns: %d | Loops: %d | Errors: %d", m.ActiveConnections, m.ActiveLoops, m.Errors),
            }, true)
        end
        if c.welcomeCard then
            c.welcomeCard:SetValue(
                string.format(
                    "Xin chào, %s (@%s) | Level: %s | %s",
                    tostring(snap.DisplayName),
                    tostring(snap.PlayerName),
                    tostring(snap.Level),
                    tostring(snap.CharacterState)
                ),
                true
            )
        end
        if c.statBounty then
            c.statBounty:SetValue(tostring(snap.Bounty or "N/A"), true)
        end
        if c.statHealth then
            c.statHealth:SetValue(string.format("%s / %s", tostring(snap.Health), tostring(snap.MaxHealth)), true)
        end
        if c.statEnergy then
            c.statEnergy:SetValue(tostring(snap.Energy or "N/A"), true)
        end
        if c.statFragments then
            c.statFragments:SetValue(tostring(snap.Fragments or "N/A"), true)
        end
        if c.serverCard then
            c.serverCard:SetValue(
                string.format("Place: %s | Ping: %s | FPS: %s | Region: N/A", tostring(snap.PlaceId), tostring(m.Ping), tostring(m.FPS)),
                true
            )
        end
        if c.sysCard then
            local readyCount = 0
            for i = 1, #HL.Order do
                local mod = HL.Modules[HL.Order[i]]
                if mod ~= nil and mod._status == "IMPLEMENTED" then
                    readyCount = readyCount + 1
                end
            end
            local dbOk = false
            pcall(function()
                dbOk = HL.DataRegistry.validate().ok == true
            end)
            c.sysCard:SetValue({
                status = dbOk and "ACTIVE" or "WARN",
                detail = string.format(
                    "UI Loaded | Modules %d/%d | Database %s | Errors %d",
                    readyCount,
                    #HL.Order,
                    dbOk and "Connected" or "Check",
                    m.Errors or 0
                ),
            }, true)
        end
    end

    function TabMain.build(tabCtx, controller)
        local parent = tabCtx.Container
        local F = HL.GUIFactory

        local secWelcome = F.createSection({ parent = parent, title = "HL TEAM DASHBOARD", tabId = "MAIN" })
        TabMain._cards.welcomeCard = F.createStatisticsCard({ parent = secWelcome.Container, title = "Welcome back!", tabId = "MAIN", valueRole = "Cyan" })
        TabMain._cards.statBounty = F.createStatisticsCard({
            parent = secWelcome.Container,
            title = "Bounty (đọc thật, N/A nếu không có)",
            tabId = "MAIN",
            valueRole = "Warning",
        })
        TabMain._cards.statHealth = F.createStatisticsCard({ parent = secWelcome.Container, title = "Health", tabId = "MAIN", valueRole = "Success" })
        TabMain._cards.statEnergy =
            F.createStatisticsCard({ parent = secWelcome.Container, title = "Energy (N/A nếu game không lộ)", tabId = "MAIN", valueRole = "Cyan" })
        TabMain._cards.statFragments = F.createStatisticsCard({ parent = secWelcome.Container, title = "Fragments", tabId = "MAIN", valueRole = "Purple" })

        local secAccount = F.createSection({ parent = parent, title = "Thông tin Người chơi & Nhân vật", tabId = "MAIN" })
        TabMain._cards.playerCard =
            F.createStatisticsCard({ parent = secAccount.Container, title = "Player / DisplayName / UserId", tabId = "MAIN", valueRole = "Text" })
        TabMain._cards.charCard =
            F.createStatisticsCard({ parent = secAccount.Container, title = "Character State & Health", tabId = "MAIN", valueRole = "Success" })
        TabMain._cards.progCard = F.createStatisticsCard({
            parent = secAccount.Container,
            title = "Level & Currency (Chỉ hiển thị dữ liệu thật)",
            tabId = "MAIN",
            valueRole = "Warning",
        })
        TabMain._cards.locCard =
            F.createStatisticsCard({ parent = secAccount.Container, title = "Vị trí hiện tại & PlaceId", tabId = "MAIN", valueRole = "Cyan" })

        local secRuntime = F.createSection({ parent = parent, title = "Hiệu năng & Trạng thái Phiên", tabId = "MAIN" })
        TabMain._cards.perfCard =
            F.createStatisticsCard({ parent = secRuntime.Container, title = "FPS / Ping / Thời gian phiên", tabId = "MAIN", valueRole = "Primary" })
        TabMain._cards.envCard = F.createStatusCard({ parent = secRuntime.Container, title = "Môi trường & Thiết bị", tabId = "MAIN" })
        TabMain._cards.featCard = F.createStatusCard({ parent = secRuntime.Container, title = "Trạng thái Tính năng & Kết nối", tabId = "MAIN" })
        TabMain._cards.serverCard = F.createStatisticsCard({
            parent = secRuntime.Container,
            title = "SERVER INFORMATION (Place/FPS/Ping thật — Region: N/A)",
            tabId = "MAIN",
            valueRole = "Cyan",
        })
        TabMain._cards.sysCard = F.createStatusCard({ parent = secRuntime.Container, title = "SYSTEM STATUS", tabId = "MAIN" })

        local secActions = F.createSection({ parent = parent, title = "Thao tác nhanh Dashboard", tabId = "MAIN" })
        F.createButton({
            parent = secActions.Container,
            title = "Làm mới Dữ liệu Dashboard",
            tabId = "MAIN",
            callback = function()
                HL.PerformanceMonitor.sampleNow()
                refreshDashboard()
                HL.NotificationManager.push({ title = "Dashboard", message = "Đã cập nhật số liệu thực tế", type = "INFO" })
            end,
        })
        F.createButton({
            parent = secActions.Container,
            title = "Kiểm tra lại Môi trường & Adapter",
            tabId = "MAIN",
            accentRole = "Purple",
            callback = function()
                HL.Environment.probeCapabilities()
                refreshDashboard()
                HL.NotificationManager.push({ title = "Reconnect / Probe", message = "Chế độ: " .. HL.Environment.Mode, type = "SUCCESS" })
            end,
        })
        F.createButton({
            parent = secActions.Container,
            title = "Sao chép Thông tin Chẩn đoán (Diagnostics)",
            tabId = "MAIN",
            accentRole = "Cyan",
            callback = function()
                local snap = HL.Utility.readPlayerSnapshot()
                local m = HL.PerformanceMonitor.getMetrics()
                local text = string.format(
                    "HL TEAM ULTIMATE v%s\nMode: %s | Exec: %s\nPlayer: %s (%s)\nRig: %s | FPS: %s | Ping: %s | Mem: %s\nConns: %d | Loops: %d | Errors: %d",
                    HL.Header.Version,
                    HL.Environment.Mode,
                    HL.Environment.ExecutorName,
                    snap.PlayerName,
                    snap.UserId,
                    snap.RigType,
                    tostring(m.FPS),
                    tostring(m.Ping),
                    tostring(m.Memory),
                    m.ActiveConnections,
                    m.ActiveLoops,
                    m.Errors
                )
                local ok, msg = HL.Utility.copyToClipboard(text)
                HL.NotificationManager.push({
                    title = "Diagnostics",
                    message = ok and "Đã sao chép vào clipboard" or msg,
                    type = ok and "SUCCESS" or "WARN",
                })
            end,
        })
        F.createToggle({
            parent = secActions.Container,
            title = "Bật Thông báo Popup",
            stateKey = "NotificationsEnabled",
            tabId = "MAIN",
            default = true,
        })
        F.createButton({
            parent = secActions.Container,
            title = "Mở Cài đặt Thông báo (Tab SETTINGS)",
            tabId = "MAIN",
            callback = function()
                controller.selectTab("SETTINGS")
            end,
        })

        local secQuick = F.createSection({ parent = parent, title = "Quick Tools — lối tắt thật tới các trung tâm", tabId = "MAIN" })
        local quickTools = {
            { label = "Fruit Notifier", target = "FRUIT" },
            { label = "Sea Finder", target = "SEA_EVENTS" },
            { label = "Boss Tracker", target = "BOSS" },
            { label = "Raid Helper", target = "RAID" },
            { label = "Map / Teleport Directory", target = "SEA_MAP" },
            { label = "Inventory", target = "INVENTORY" },
            { label = "Mastery", target = "MASTERY" },
            { label = "Settings", target = "SETTINGS" },
        }
        for qi = 1, #quickTools do
            local qt = quickTools[qi]
            F.createButton({
                parent = secQuick.Container,
                title = "Mở " .. qt.label,
                tabId = "MAIN",
                accentRole = "Cyan",
                callback = function()
                    controller.selectTab(qt.target)
                end,
            })
        end

        local secCats = F.createSection({ parent = parent, title = "FEATURE CATEGORIES", tabId = "MAIN" })
        local featureCats = {
            { label = "Farm", sub = "Auto & Manual (mô phỏng)", target = "FARM" },
            { label = "Combat", sub = "Train & Battle (dummy)", target = "COMBAT" },
            { label = "Boss", sub = "Track & Hunt (tra cứu)", target = "BOSS" },
            { label = "Raid", sub = "Challenge (planner)", target = "RAID" },
            { label = "Fruit", sub = "Collect & Info", target = "FRUIT" },
            { label = "Race", sub = "Awaken & Evolve (info)", target = "RACE" },
            { label = "Teleport", sub = "Island & NPC (directory)", target = "TELEPORT" },
            { label = "Visuals", sub = "Customize UI", target = "SETTINGS" },
        }
        for ci2 = 1, #featureCats do
            local fc = featureCats[ci2]
            F.createButton({
                parent = secCats.Container,
                title = "Mở " .. fc.label .. " — " .. fc.sub,
                tabId = "MAIN",
                accentRole = "Purple",
                callback = function()
                    controller.selectTab(fc.target)
                end,
            })
        end

        refreshDashboard()
        TabMain._loop = HL.Utility.LoopManager.createLoop("TabMainRefresh", "TabMain", 1.0, refreshDashboard)
        TabMain._loop:start()
    end

    function TabMain.init()
        TabMain._status = "IMPLEMENTED"
        return true
    end

    function TabMain.stop()
        if TabMain._loop then
            TabMain._loop:stop()
        end
        TabMain._status = "STOPPED"
        return true
    end

    function TabMain.destroy()
        TabMain.stop()
        if TabMain._loop then
            TabMain._loop:destroy()
            TabMain._loop = nil
        end
        TabMain._cards = {}
        TabMain._status = "DESTROYED"
        return true
    end

    function TabMain.getStatus()
        return { name = TabMain.Name, status = TabMain._status }
    end

    HL.Tabs["MAIN"] = TabMain
    registerModule("TabMain", TabMain)
end

-- ============================================================================
-- 25. TAB FARM (Dashboard, Zone DB & Authorized Local Simulator)
-- ============================================================================
do
    local TabFarm = {
        Name = "TabFarm",
        _loop = nil,
        _history = {},
        _cards = {},
        _method = "Quest",
        _tool = "Sword",
        _simSpeed = 1,
        _pullRadius = 35,
        _status = "NOT_STARTED",
    }

    local function updateFarmDisplay()
        local snap = HL.Utility.readPlayerSnapshot()
        local lvNum = tonumber(snap.Level)
        local c = TabFarm._cards
        if c.levelBar then
            local ratio = lvNum and HL.MathHelper.clamp(lvNum / 2600, 0, 1) or 0
            c.levelBar:SetValue(ratio, true)
        end
        if c.overview then
            c.overview:SetValue({
                status = HL.StateManager.get("LocalFarmingActive") and "ACTIVE" or "IDLE",
                detail = string.format("Lv: %s | Môi trường: %s (Chỉ chạy mô phỏng cục bộ hợp lệ)", snap.Level, HL.Environment.Mode),
            }, true)
        end
        if c.stats then
            local counters = HL.StateManager.get("StatsCounters") or {}
            c.stats:SetValue(
                string.format("Mục tiêu mô phỏng đã hạ: %d | Lịch sử phiên: %d", tonumber(counters.PracticeKills) or 0, #TabFarm._history),
                true
            )
        end
        if c.simLbl then
            c.simLbl:SetValue(
                string.format(
                    "Cài đặt mô phỏng: Phương thức=%s | Công cụ=%s | Tốc độ mô phỏng=%d | Mob Pull mô phỏng=%dm (chỉ cục bộ, không di chuyển nhân vật thật)",
                    tostring(TabFarm._method),
                    tostring(TabFarm._tool),
                    math.floor(tonumber(TabFarm._simSpeed) or 1),
                    math.floor(tonumber(TabFarm._pullRadius) or 35)
                ),
                true
            )
        end
    end

    function TabFarm.startPracticeSession()
        if HL.StateManager.get("LocalFarmingActive") then
            return true
        end
        HL.StateManager.set("LocalFarmingActive", true, "TabFarm")
        if TabFarm._loop == nil then
            TabFarm._loop = HL.Utility.LoopManager.createLoop("LocalFarmPracticeLoop", "TabFarm", 1.2, function(_, tick)
                if not HL.StateManager.get("LocalFarmingActive") then
                    return
                end
                local counters = HL.TableHelper.deepCopy(HL.StateManager.get("StatsCounters") or {})
                counters.PracticeKills = (tonumber(counters.PracticeKills) or 0) + (math.floor(tonumber(TabFarm._simSpeed) or 1))
                HL.StateManager.set("StatsCounters", counters, "TabFarm")
                TabFarm._history[#TabFarm._history + 1] = string.format(
                    "[%s] Lượt mô phỏng #%d (%s/%s, tốc độ x%d, pull %dm)",
                    HL.TimeHelper.formatClock(),
                    tick,
                    tostring(TabFarm._method),
                    tostring(TabFarm._tool),
                    math.floor(tonumber(TabFarm._simSpeed) or 1),
                    math.floor(tonumber(TabFarm._pullRadius) or 35)
                )
                if #TabFarm._history > 20 then
                    table.remove(TabFarm._history, 1)
                end
                if TabFarm._cards.historyLbl then
                    TabFarm._cards.historyLbl:SetValue(table.concat(TabFarm._history, "\n"), true)
                end
                updateFarmDisplay()
            end)
        end
        TabFarm._loop:start()
        updateFarmDisplay()
        return true
    end

    function TabFarm.stopPracticeSession()
        HL.StateManager.set("LocalFarmingActive", false, "TabFarm")
        if TabFarm._loop then
            TabFarm._loop:stop()
        end
        updateFarmDisplay()
        return true
    end

    function TabFarm.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory

        local secOver = F.createSection({ parent = parent, title = "Tổng quan Farm & Tiến độ Cấp độ", tabId = "FARM" })
        TabFarm._cards.overview = F.createStatusCard({ parent = secOver.Container, title = "Trạng thái Farm Companion", tabId = "FARM" })
        TabFarm._cards.levelBar =
            F.createProgressBar({ parent = secOver.Container, title = "Tiến độ Cấp độ (Tham chiếu 2600)", tabId = "FARM", default = 0 })
        TabFarm._cards.stats = F.createStatisticsCard({ parent = secOver.Container, title = "Thống kê Luyện tập Cục bộ", tabId = "FARM" })

        local secScan = F.createSection({ parent = parent, title = "Thông tin NPC / Quest / Mục tiêu (Chỉ đọc an toàn)", tabId = "FARM" })
        local scanInfo = F.createLabel({
            parent = secScan.Container,
            text = "Chưa quét Workspace. Nhấn nút bên dưới để đọc các đối tượng hiển thị hợp lệ.",
            colorRole = "Muted",
            tabId = "FARM",
        })
        F.createButton({
            parent = secScan.Container,
            title = "Quét NPC / Mục tiêu có sẵn trong Workspace (Read-Only)",
            tabId = "FARM",
            accentRole = "Cyan",
            callback = function()
                local objs = HL.Utility.safeWorkspaceScan(function(o)
                    return o and (o.Name == "Enemies" or o.Name == "NPCs" or o:FindFirstChildOfClass("Humanoid") ~= nil)
                end, 15)
                if #objs == 0 then
                    scanInfo:SetValue("Không phát hiện đối tượng mục tiêu trong Workspace hiện tại (Hoặc đang chạy ngoài game).", true)
                else
                    local names = {}
                    for i = 1, #objs do
                        names[#names + 1] = tostring(objs[i].Name)
                    end
                    scanInfo:SetValue("Phát hiện (Read-Only): " .. table.concat(names, ", "), true)
                end
            end,
        })

        local secSim = F.createSection({ parent = parent, title = "Cấu hình Mô phỏng Farm (Chỉ dành cho Project HL TEAM)", tabId = "FARM" })
        F.createToggle({
            parent = secSim.Container,
            title = "Bật Phiên Luyện tập Cục bộ (Không can thiệp server ngoài)",
            stateKey = "LocalFarmingActive",
            tabId = "FARM",
            default = false,
            callback = function(on)
                if on then
                    TabFarm.startPracticeSession()
                else
                    TabFarm.stopPracticeSession()
                end
            end,
        })
        F.createDropdown({
            parent = secSim.Container,
            title = "Cơ sở dữ liệu Khu vực (Zone Reference)",
            tabId = "FARM",
            options = {
                "Sea 1 (Lv 1-700): Starter -> Fountain City",
                "Sea 2 (Lv 700-1500): Kingdom of Rose -> Forgotten",
                "Sea 3 (Lv 1500+): Port Town -> Tiki Outpost",
            },
        })
        F.createDropdown({
            parent = secSim.Container,
            title = "Phương thức mô phỏng (chỉ cục bộ)",
            tabId = "FARM",
            options = { "Quest", "Đánh quái gần nhất", "Boss", "Raid Wave", "Dungeon" },
            default = TabFarm._method,
            callback = function(v)
                TabFarm._method = tostring(v or "Quest")
                updateFarmDisplay()
            end,
        })
        F.createDropdown({
            parent = secSim.Container,
            title = "Công cụ mô phỏng (chỉ cục bộ)",
            tabId = "FARM",
            options = { "Sword", "Fruit", "Melee (mô phỏng)", "Gun (mô phỏng)" },
            default = TabFarm._tool,
            callback = function(v)
                TabFarm._tool = tostring(v or "Sword")
                updateFarmDisplay()
            end,
        })
        F.createSlider({
            parent = secSim.Container,
            title = "Tốc độ mô phỏng (Tween Speed mô phỏng)",
            tabId = "FARM",
            min = 1,
            max = 10,
            step = 1,
            default = 1,
            callback = function(v)
                TabFarm._simSpeed = math.floor(tonumber(v) or 1)
                updateFarmDisplay()
            end,
        })
        F.createSlider({
            parent = secSim.Container,
            title = "Mob Pull mô phỏng (m)",
            tabId = "FARM",
            min = 5,
            max = 100,
            step = 5,
            default = 35,
            callback = function(v)
                TabFarm._pullRadius = math.floor(tonumber(v) or 35)
                updateFarmDisplay()
            end,
        })
        TabFarm._cards.simLbl = F.createLabel({ parent = secSim.Container, text = "", colorRole = "Text", tabId = "FARM" })
        TabFarm._cards.historyLbl =
            F.createLabel({ parent = secSim.Container, text = "Lịch sử phiên: Chưa có dữ liệu.", colorRole = "Muted", tabId = "FARM" })

        updateFarmDisplay()
    end

    function TabFarm.init()
        TabFarm._status = "IMPLEMENTED"
        return true
    end

    function TabFarm.stop()
        TabFarm.stopPracticeSession()
        TabFarm._status = "STOPPED"
        return true
    end

    function TabFarm.destroy()
        TabFarm.stop()
        if TabFarm._loop then
            TabFarm._loop:destroy()
            TabFarm._loop = nil
        end
        TabFarm._history = {}
        TabFarm._cards = {}
        TabFarm._status = "DESTROYED"
        return true
    end

    function TabFarm.getStatus()
        return {
            name = TabFarm.Name,
            status = TabFarm._status,
            active = HL.StateManager.get("LocalFarmingActive"),
            method = TabFarm._method,
            tool = TabFarm._tool,
            simSpeed = TabFarm._simSpeed,
            pullRadius = TabFarm._pullRadius,
        }
    end

    HL.Tabs["FARM"] = TabFarm
    registerModule("TabFarm", TabFarm)
end

-- ============================================================================
-- 26. TAB COMBAT (Training Dummy, Skill Info & Local Cooldown Visualizer)
-- ============================================================================
do
    local TabCombat = {
        Name = "TabCombat",
        _dummyModel = nil,
        _dummyHp = 1000,
        _dummyMaxHp = 1000,
        _cards = {},
        _cdLoop = nil,
        _cooldownEnd = 0,
        _masteryType = "Fruit",
        _masteryAutoSwitch = false,
        _masteryThreshold = 20,
        _status = "NOT_STARTED",
    }

    local MASTERY_TYPES = { "Fruit", "Sword", "Gun", "Melee" }

    local function destroyLocalDummy()
        if TabCombat._dummyModel ~= nil then
            pcall(function()
                TabCombat._dummyModel:Destroy()
            end)
            TabCombat._dummyModel = nil
        end
        HL.StateManager.set("LocalDummyActive", false, "TabCombat")
    end

    local function masteryRootCopy()
        local root = HL.StateManager.get("ExtraTabsConfig")
        if type(root) ~= "table" then
            root = {}
        end
        return HL.TableHelper.deepCopy(root)
    end

    local function masteryPoints()
        local root = masteryRootCopy()
        local stored = type(root.MasteryTracker) == "table" and root.MasteryTracker or {}
        local out = {}
        for i = 1, #MASTERY_TYPES do
            local key = MASTERY_TYPES[i]
            out[key] = math.floor(tonumber(stored[key]) or 0)
        end
        return out
    end

    TabCombat.masteryPoints = masteryPoints

    local function refreshMastery()
        if TabCombat._cards.masteryCard ~= nil then
            local pts = masteryPoints()
            local total = 0
            for i = 1, #MASTERY_TYPES do
                total = total + (pts[MASTERY_TYPES[i]] or 0)
            end
            TabCombat._cards.masteryCard:SetValue(
                string.format(
                    "Loại đang luyện: %s | Fruit %d · Sword %d · Gun %d · Melee %d · Tổng %d | Tự chuyển: %s (ngưỡng %d%% HP)",
                    tostring(TabCombat._masteryType),
                    pts.Fruit or 0,
                    pts.Sword or 0,
                    pts.Gun or 0,
                    pts.Melee or 0,
                    total,
                    TabCombat._masteryAutoSwitch and "Bật" or "Tắt",
                    math.floor(tonumber(TabCombat._masteryThreshold) or 20)
                ),
                true
            )
        end
    end

    TabCombat.refreshMastery = refreshMastery

    function TabCombat.addMasteryPoint()
        local root = masteryRootCopy()
        if type(root.MasteryTracker) ~= "table" then
            root.MasteryTracker = {}
        end
        local cur = tostring(TabCombat._masteryType or "Fruit")
        root.MasteryTracker[cur] = (math.floor(tonumber(root.MasteryTracker[cur]) or 0)) + 1
        HL.StateManager.set("ExtraTabsConfig", root, "TabCombatMastery")
        refreshMastery()
        return root.MasteryTracker[cur]
    end

    function TabCombat._maybeMasteryAutoSwitch()
        if not TabCombat._masteryAutoSwitch then
            return
        end
        if TabCombat._dummyMaxHp == nil or TabCombat._dummyMaxHp <= 0 then
            return
        end
        local pct = (TabCombat._dummyHp / TabCombat._dummyMaxHp) * 100
        if pct <= (tonumber(TabCombat._masteryThreshold) or 20) then
            local idx = 1
            for i = 1, #MASTERY_TYPES do
                if MASTERY_TYPES[i] == TabCombat._masteryType then
                    idx = i
                end
            end
            local nxt = MASTERY_TYPES[(idx % #MASTERY_TYPES) + 1]
            if nxt ~= TabCombat._masteryType then
                TabCombat._masteryType = nxt
                HL.Logger.INFO("TabCombat", "Mastery tự chuyển sang: " .. tostring(nxt))
                refreshMastery()
            end
        end
    end

    function TabCombat.spawnLocalDummy()
        destroyLocalDummy()
        local ws = HL.Environment.getWorkspace()
        local snap = HL.Utility.readPlayerSnapshot()
        if ws ~= nil and HL.Environment.Mode ~= "HEADLESS_STANDALONE" then
            pcall(function()
                local model = HL.Environment.InstanceNew("Model", ws)
                model.Name = "HL_LocalTrainingDummy"
                local part = HL.Environment.InstanceNew("Part", model)
                part.Name = "HumanoidRootPart"
                part.Anchored = true
                part.Size = HL.Environment.Vector3New(3, 5, 2)
                if snap.Position ~= nil then
                    part.Position = HL.Environment.Vector3New(snap.Position.X + 8, snap.Position.Y, snap.Position.Z)
                else
                    part.Position = HL.Environment.Vector3New(0, 5, 0)
                end
                local hum = HL.Environment.InstanceNew("Humanoid", model)
                hum.MaxHealth = 1000
                hum.Health = 1000
                TabCombat._dummyModel = model
            end)
        end
        TabCombat._dummyHp = 1000
        TabCombat._dummyMaxHp = 1000
        HL.StateManager.set("LocalDummyActive", true, "TabCombat")
        if TabCombat._cards.dummyBar then
            TabCombat._cards.dummyBar:SetValue(1, true)
        end
        if TabCombat._cards.dummyStatus then
            TabCombat._cards.dummyStatus:SetValue({ status = "ACTIVE", detail = "Training Dummy cục bộ sẵn sàng (1000/1000 HP)" }, true)
        end
        return true
    end

    function TabCombat.hitTrainingDummy(dmgAmount)
        if not HL.StateManager.get("LocalDummyActive") then
            TabCombat.spawnLocalDummy()
        end
        local dmg = tonumber(dmgAmount) or 125
        TabCombat._dummyHp = TabCombat._dummyHp - dmg
        if TabCombat._dummyHp <= 0 then
            TabCombat._dummyHp = TabCombat._dummyMaxHp
        end
        local counters = HL.TableHelper.deepCopy(HL.StateManager.get("StatsCounters") or {})
        counters.DummyHits = (tonumber(counters.DummyHits) or 0) + 1
        counters.DummyDamage = (tonumber(counters.DummyDamage) or 0) + dmg
        HL.StateManager.set("StatsCounters", counters, "TabCombat")
        TabCombat.addMasteryPoint()
        TabCombat._maybeMasteryAutoSwitch()
        TabCombat._cooldownEnd = os.clock() + 2.0

        if TabCombat._cards.dummyBar then
            TabCombat._cards.dummyBar:SetValue(TabCombat._dummyHp / TabCombat._dummyMaxHp, true)
        end
        if TabCombat._cards.statsCard then
            TabCombat._cards.statsCard:SetValue(
                string.format("Số đòn: %d | Tổng sát thương mô phỏng: %s", counters.DummyHits, HL.MathHelper.formatNumber(counters.DummyDamage)),
                true
            )
        end
        return dmg
    end

    function TabCombat.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory

        local secStats = F.createSection({ parent = parent, title = "Thống kê Chiến đấu & Mô phỏng Sát thương", tabId = "COMBAT" })
        TabCombat._cards.statsCard = F.createStatisticsCard({
            parent = secStats.Container,
            title = "Thống kê Training Dummy",
            tabId = "COMBAT",
            default = "Số đòn: 0 | Sát thương: 0",
        })
        TabCombat._cards.dummyStatus = F.createStatusCard({
            parent = secStats.Container,
            title = "Trạng thái Training Dummy",
            tabId = "COMBAT",
            default = { status = "IDLE", detail = "Chưa khởi tạo" },
        })
        TabCombat._cards.dummyBar = F.createProgressBar({ parent = secStats.Container, title = "HP Training Dummy Cục bộ", tabId = "COMBAT", default = 1 })
        TabCombat._cards.cdBar = F.createProgressBar({
            parent = secStats.Container,
            title = "Hiển thị Cooldown Kỹ năng Cục bộ",
            tabId = "COMBAT",
            barRole = "Cyan",
            default = 0,
        })

        local secCtrl = F.createSection({ parent = parent, title = "Điều khiển Training Dummy (An toàn, Không Hook/Exploit)", tabId = "COMBAT" })
        F.createDropdown({
            parent = secCtrl.Container,
            title = "Chọn Mẫu Dummy Thử nghiệm",
            tabId = "COMBAT",
            options = { "Standard Dummy (1000 HP)", "Armored Dummy (2500 HP)", "Boss Practice Dummy (5000 HP)" },
            callback = function(choice)
                if string.find(choice, "2500", 1, true) then
                    TabCombat._dummyMaxHp = 2500
                elseif string.find(choice, "5000", 1, true) then
                    TabCombat._dummyMaxHp = 5000
                else
                    TabCombat._dummyMaxHp = 1000
                end
                TabCombat._dummyHp = TabCombat._dummyMaxHp
                if TabCombat._cards.dummyBar then
                    TabCombat._cards.dummyBar:SetValue(1, true)
                end
            end,
        })
        F.createButton({
            parent = secCtrl.Container,
            title = "Khởi tạo / Đặt lại Training Dummy Cục bộ",
            tabId = "COMBAT",
            callback = function()
                TabCombat.spawnLocalDummy()
                HL.NotificationManager.push({ title = "Combat Studio", message = "Đã tạo Training Dummy cục bộ", type = "SUCCESS" })
            end,
        })
        F.createButton({
            parent = secCtrl.Container,
            title = "Thử nghiệm Đòn đánh & Đo Cooldown (Test Hit)",
            tabId = "COMBAT",
            accentRole = "Purple",
            callback = function()
                local d = TabCombat.hitTrainingDummy(150)
                HL.NotificationManager.push({ title = "Damage Test", message = "Gây " .. tostring(d) .. " sát thương lên Dummy", type = "INFO" })
            end,
        })
        F.createButton({
            parent = secCtrl.Container,
            title = "Xóa Training Dummy Cục bộ",
            tabId = "COMBAT",
            accentRole = "Error",
            callback = function()
                destroyLocalDummy()
                if TabCombat._cards.dummyStatus then
                    TabCombat._cards.dummyStatus:SetValue({ status = "IDLE", detail = "Đã dọn dẹp Training Dummy" }, true)
                end
            end,
        })

        local secSkill = F.createSection({ parent = parent, title = "Thông tin Khung Kỹ năng & Animation Preview", tabId = "COMBAT" })
        F.createLabel({
            parent = secSkill.Container,
            text = "Các phím kỹ năng chuẩn Blox Fruits: Z (Skill 1), X (Skill 2), C (Skill 3), V (Skill 4), F (Di chuyển).",
            colorRole = "Text",
            tabId = "COMBAT",
        })
        F.createLabel({
            parent = secSkill.Container,
            text = "Lưu ý PART 03/12: Không triển khai Silent Aim, Kill Aura, Fast Attack hay hook Mouse.Hit.",
            colorRole = "Warning",
            tabId = "COMBAT",
        })
        local animInput = F.createTextBox({
            parent = secSkill.Container,
            title = "AnimationId (rbxassetid://...)",
            tabId = "COMBAT",
            placeholder = "Nhập ID hoạt ảnh hợp lệ...",
        })
        F.createButton({
            parent = secSkill.Container,
            title = "Xem trước Hoạt ảnh trên Nhân vật (Animation Preview)",
            tabId = "COMBAT",
            accentRole = "Cyan",
            callback = function()
                local animId = HL.StringHelper.trim(animInput:GetValue())
                if animId == "" then
                    animInput:SetError("Chưa nhập AnimationId")
                    HL.NotificationManager.push({
                        title = "Animation Preview",
                        message = "Vui lòng nhập AnimationId hợp lệ (không tự bịa ID)",
                        type = "WARN",
                    })
                    return
                end
                local players = HL.Environment.getService("Players")
                local lp = players and players.LocalPlayer
                local hum = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
                if hum ~= nil and type(hum.LoadAnimation) == "function" then
                    local okAnim, errAnim = pcall(function()
                        local anim = HL.Environment.InstanceNew("Animation")
                        anim.AnimationId = animId
                        local track = hum:LoadAnimation(anim)
                        track:Play()
                    end)
                    HL.NotificationManager.push({
                        title = "Animation Preview",
                        message = okAnim and ("Đang phát: " .. animId) or ("Lỗi phát: " .. tostring(errAnim)),
                        type = okAnim and "SUCCESS" or "ERROR",
                    })
                else
                    HL.NotificationManager.push({
                        title = "Animation Preview",
                        message = "Chế độ mô phỏng: Đã xác thực chuỗi " .. animId,
                        type = "INFO",
                    })
                end
            end,
        })

        local secMastery = F.createSection({ parent = parent, title = "Mastery Tracker (Mô phỏng cục bộ)", tabId = "COMBAT" })
        TabCombat._cards.masteryCard = F.createStatisticsCard({ parent = secMastery.Container, title = "Điểm Mastery mô phỏng", tabId = "COMBAT" })
        F.createDropdown({
            parent = secMastery.Container,
            title = "Loại Mastery đang luyện",
            tabId = "COMBAT",
            options = MASTERY_TYPES,
            default = TabCombat._masteryType,
            callback = function(v)
                TabCombat._masteryType = tostring(v or "Fruit")
                refreshMastery()
            end,
        })
        F.createToggle({
            parent = secMastery.Container,
            title = "Tự chuyển loại khi HP Dummy xuống ngưỡng (mô phỏng)",
            tabId = "COMBAT",
            default = false,
            callback = function(on)
                TabCombat._masteryAutoSwitch = (on == true)
                refreshMastery()
            end,
        })
        F.createSlider({
            parent = secMastery.Container,
            title = "Ngưỡng HP tự chuyển (%)",
            tabId = "COMBAT",
            min = 5,
            max = 50,
            step = 5,
            default = 20,
            callback = function(v)
                TabCombat._masteryThreshold = math.floor(tonumber(v) or 20)
                refreshMastery()
            end,
        })
        F.createButton({
            parent = secMastery.Container,
            title = "Cộng 1 điểm Mastery luyện tập",
            tabId = "COMBAT",
            accentRole = "Success",
            callback = function()
                local n = TabCombat.addMasteryPoint()
                HL.NotificationManager.push({
                    title = "Mastery Tracker",
                    message = string.format("%s: %d điểm mô phỏng", tostring(TabCombat._masteryType), n),
                    type = "SUCCESS",
                })
            end,
        })
        F.createButton({
            parent = secMastery.Container,
            title = "Đặt lại điểm Mastery mô phỏng",
            tabId = "COMBAT",
            accentRole = "Error",
            callback = function()
                local root = masteryRootCopy()
                root.MasteryTracker = {}
                HL.StateManager.set("ExtraTabsConfig", root, "TabCombatMasteryReset")
                refreshMastery()
            end,
        })
        refreshMastery()

        TabCombat._cdLoop = HL.Utility.LoopManager.createLoop("CombatCooldownLoop", "TabCombat", 0.1, function()
            if TabCombat._cards.cdBar == nil then
                return
            end
            local rem = TabCombat._cooldownEnd - os.clock()
            if rem > 0 then
                TabCombat._cards.cdBar:SetValue(HL.MathHelper.clamp(rem / 2.0, 0, 1), true)
            else
                TabCombat._cards.cdBar:SetValue(0, true)
            end
        end)
        TabCombat._cdLoop:start()
    end

    function TabCombat.init()
        TabCombat._status = "IMPLEMENTED"
        return true
    end

    function TabCombat.stop()
        destroyLocalDummy()
        if TabCombat._cdLoop then
            TabCombat._cdLoop:stop()
        end
        TabCombat._status = "STOPPED"
        return true
    end

    function TabCombat.destroy()
        TabCombat.stop()
        if TabCombat._cdLoop then
            TabCombat._cdLoop:destroy()
            TabCombat._cdLoop = nil
        end
        TabCombat._cards = {}
        TabCombat._status = "DESTROYED"
        return true
    end

    function TabCombat.getStatus()
        local pts = masteryPoints()
        local total = 0
        for i = 1, #MASTERY_TYPES do
            total = total + (pts[MASTERY_TYPES[i]] or 0)
        end
        return {
            name = TabCombat.Name,
            status = TabCombat._status,
            masteryType = TabCombat._masteryType,
            masteryAutoSwitch = TabCombat._masteryAutoSwitch,
            masteryThreshold = TabCombat._masteryThreshold,
            masteryPoints = pts,
            masteryTotal = total,
        }
    end

    HL.Tabs["COMBAT"] = TabCombat
    registerModule("TabCombat", TabCombat)
end

-- ============================================================================
-- 27. TAB PLAYER (Character Info, R6/R15, Respawn Monitor, Movement & Camera)
-- ============================================================================
do
    local TabPlayer = {
        Name = "TabPlayer",
        _baseline = {
            WalkSpeed = nil,
            JumpPower = nil,
            JumpHeight = nil,
            UseJumpPower = nil,
            FOV = nil,
        },
        _respawnCount = 0,
        _lastRespawnAt = "Chưa ghi nhận",
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function captureBaseline()
        local players = HL.Environment.getService("Players")
        local lp = players and players.LocalPlayer
        local char = lp and lp.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum ~= nil and TabPlayer._baseline.WalkSpeed == nil then
            pcall(function()
                TabPlayer._baseline.WalkSpeed = hum.WalkSpeed
                TabPlayer._baseline.UseJumpPower = hum.UseJumpPower
                TabPlayer._baseline.JumpPower = hum.JumpPower
                TabPlayer._baseline.JumpHeight = hum.JumpHeight
            end)
        end
        local ws = HL.Environment.getWorkspace()
        if ws ~= nil and ws.CurrentCamera ~= nil and TabPlayer._baseline.FOV == nil then
            pcall(function()
                TabPlayer._baseline.FOV = ws.CurrentCamera.FieldOfView
            end)
        end
    end

    function TabPlayer.restoreLocalOverrides()
        local players = HL.Environment.getService("Players")
        local lp = players and players.LocalPlayer
        local char = lp and lp.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum ~= nil then
            pcall(function()
                if TabPlayer._baseline.WalkSpeed ~= nil then
                    hum.WalkSpeed = TabPlayer._baseline.WalkSpeed
                end
                if TabPlayer._baseline.JumpPower ~= nil then
                    hum.JumpPower = TabPlayer._baseline.JumpPower
                end
                if TabPlayer._baseline.JumpHeight ~= nil then
                    hum.JumpHeight = TabPlayer._baseline.JumpHeight
                end
            end)
        end
        local ws = HL.Environment.getWorkspace()
        if ws ~= nil and ws.CurrentCamera ~= nil and TabPlayer._baseline.FOV ~= nil then
            pcall(function()
                ws.CurrentCamera.FieldOfView = TabPlayer._baseline.FOV
            end)
        end
        HL.StateManager.set("MovementOverrideActive", false, "TabPlayerRestore")
        return true
    end

    local function applyLocalMovementIfAllowed()
        if not HL.StateManager.get("MovementOverrideActive", false) then
            return
        end
        captureBaseline()
        local players = HL.Environment.getService("Players")
        local lp = players and players.LocalPlayer
        local char = lp and lp.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum ~= nil then
            pcall(function()
                hum.WalkSpeed = tonumber(HL.StateManager.get("WalkSpeedLocal", 16)) or 16
                if hum.UseJumpPower == false then
                    hum.JumpHeight = tonumber(HL.StateManager.get("JumpHeightLocal", 7.2)) or 7.2
                else
                    hum.JumpPower = tonumber(HL.StateManager.get("JumpPowerLocal", 50)) or 50
                end
            end)
        end
    end

    function TabPlayer.refreshCharacterInfo()
        local snap = HL.Utility.readPlayerSnapshot()
        if TabPlayer._cards.charInfo then
            TabPlayer._cards.charInfo:SetValue(
                string.format("Rig: %s | State: %s | HP: %s/%s", snap.RigType, snap.CharacterState, snap.Health, snap.MaxHealth),
                true
            )
        end
        if TabPlayer._cards.respawnInfo then
            TabPlayer._cards.respawnInfo:SetValue(
                string.format("Số lần hồi sinh: %d | Gần nhất: %s", TabPlayer._respawnCount, TabPlayer._lastRespawnAt),
                true
            )
        end
    end

    local STAT_PLAN_KEYS = { "Melee", "Defense", "Sword", "Gun", "Fruit" }

    local function playerRootCopy()
        local root = HL.StateManager.get("ExtraTabsConfig")
        if type(root) ~= "table" then
            root = {}
        end
        return HL.TableHelper.deepCopy(root)
    end

    local function statsPlan()
        local root = playerRootCopy()
        local stored = type(root.StatsPlan) == "table" and root.StatsPlan or {}
        local out = { Pool = math.floor(tonumber(stored.Pool) or 0) }
        local total = 0
        for i = 1, #STAT_PLAN_KEYS do
            local key = STAT_PLAN_KEYS[i]
            out[key] = math.floor(tonumber(stored[key]) or 0)
            total = total + out[key]
        end
        return out, total
    end

    TabPlayer.statsPlan = statsPlan

    local function refreshStatsPlan()
        local plan, total = statsPlan()
        if TabPlayer._cards.statsPlanLbl ~= nil then
            TabPlayer._cards.statsPlanLbl:SetValue(
                string.format(
                    "Pool giả định: %d | Đã chia: %d | Còn trống: %d | Melee %d · Defense %d · Sword %d · Gun %d · Fruit %d (chỉ lập kế hoạch cục bộ, không cộng điểm trong game)",
                    plan.Pool,
                    total,
                    plan.Pool - total,
                    plan.Melee,
                    plan.Defense,
                    plan.Sword,
                    plan.Gun,
                    plan.Fruit
                ),
                true
            )
        end
        if TabPlayer._cards.teamLbl ~= nil then
            TabPlayer._cards.teamLbl:SetValue("Đội hiện tại (chỉ lưu cục bộ): " .. TabPlayer.getTeam(), true)
        end
    end

    TabPlayer.refreshStatsPlan = refreshStatsPlan

    function TabPlayer.getTeam()
        local root = playerRootCopy()
        local t = tostring(root.Team or "Pirates")
        if t ~= "Marines" and t ~= "Pirates" then
            t = "Pirates"
        end
        return t
    end

    function TabPlayer.setTeam(team)
        local t = tostring(team or "")
        if t ~= "Pirates" and t ~= "Marines" then
            return false
        end
        local root = playerRootCopy()
        root.Team = t
        HL.StateManager.set("ExtraTabsConfig", root, "TabPlayerTeam")
        refreshStatsPlan()
        return true
    end

    function TabPlayer.setStatPoint(key, value)
        local k = tostring(key or "")
        local v = math.floor(tonumber(value) or 0)
        if v < 0 then
            v = 0
        end
        local valid = (k == "Pool")
        for i = 1, #STAT_PLAN_KEYS do
            if STAT_PLAN_KEYS[i] == k then
                valid = true
            end
        end
        if not valid then
            return nil
        end
        local root = playerRootCopy()
        if type(root.StatsPlan) ~= "table" then
            root.StatsPlan = {}
        end
        root.StatsPlan[k] = v
        HL.StateManager.set("ExtraTabsConfig", root, "TabPlayerStatsPlan")
        refreshStatsPlan()
        return v
    end

    function TabPlayer.resetStatsPlan()
        local root = playerRootCopy()
        root.StatsPlan = { Pool = 0, Melee = 0, Defense = 0, Sword = 0, Gun = 0, Fruit = 0 }
        HL.StateManager.set("ExtraTabsConfig", root, "TabPlayerStatsReset")
        refreshStatsPlan()
        return true
    end

    function TabPlayer.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory

        local secInfo = F.createSection({ parent = parent, title = "Thông tin Nhân vật & Giám sát Hồi sinh (R6 / R15)", tabId = "PLAYER" })
        TabPlayer._cards.charInfo = F.createStatisticsCard({ parent = secInfo.Container, title = "Loại Rig & Trạng thái Nhân vật", tabId = "PLAYER" })
        TabPlayer._cards.respawnInfo =
            F.createStatisticsCard({ parent = secInfo.Container, title = "Giám sát Hồi sinh (CharacterAdded)", tabId = "PLAYER" })
        F.createButton({
            parent = secInfo.Container,
            title = "Kiểm tra Ngoại hình & RigType hiện tại",
            tabId = "PLAYER",
            callback = function()
                TabPlayer.refreshCharacterInfo()
                local players = HL.Environment.getService("Players")
                local lp = players and players.LocalPlayer
                local char = lp and lp.Character
                local countParts = char and #char:GetChildren() or 0
                HL.NotificationManager.push({
                    title = "Character Inspector",
                    message = "Rig: " .. HL.DeviceManager.detectRigType(char) .. " | Child count: " .. tostring(countParts),
                    type = "INFO",
                })
            end,
        })

        local secMove =
            F.createSection({ parent = parent, title = "Cấu hình Di chuyển & Nhảy (Chỉ dùng trong Project được phép)", tabId = "PLAYER" })
        F.createToggle({
            parent = secMove.Container,
            title = "Kích hoạt Cấu hình Di chuyển Cục bộ (Tự khôi phục khi tắt)",
            stateKey = "MovementOverrideActive",
            tabId = "PLAYER",
            default = false,
            callback = function(on)
                if on then
                    applyLocalMovementIfAllowed()
                else
                    TabPlayer.restoreLocalOverrides()
                end
            end,
        })
        F.createSlider({
            parent = secMove.Container,
            title = "WalkSpeed Cục bộ",
            stateKey = "WalkSpeedLocal",
            tabId = "PLAYER",
            min = 8,
            max = 100,
            step = 1,
            default = 16,
            callback = function()
                applyLocalMovementIfAllowed()
            end,
        })
        F.createSlider({
            parent = secMove.Container,
            title = "JumpPower Cục bộ (Khi UseJumpPower = true)",
            stateKey = "JumpPowerLocal",
            tabId = "PLAYER",
            min = 20,
            max = 150,
            step = 1,
            default = 50,
            callback = function()
                applyLocalMovementIfAllowed()
            end,
        })
        F.createSlider({
            parent = secMove.Container,
            title = "Camera FieldOfView",
            stateKey = "CameraFOVLocal",
            tabId = "PLAYER",
            min = 40,
            max = 110,
            step = 1,
            default = 70,
            callback = function(val)
                captureBaseline()
                local ws = HL.Environment.getWorkspace()
                if ws ~= nil and ws.CurrentCamera ~= nil then
                    pcall(function()
                        ws.CurrentCamera.FieldOfView = tonumber(val) or 70
                    end)
                end
            end,
        })
        F.createButton({
            parent = secMove.Container,
            title = "Khôi phục Toàn bộ Thông số Nhân vật & Camera gốc",
            tabId = "PLAYER",
            accentRole = "Success",
            callback = function()
                TabPlayer.restoreLocalOverrides()
                HL.NotificationManager.push({ title = "Player", message = "Đã khôi phục WalkSpeed/Jump/FOV ban đầu", type = "SUCCESS" })
            end,
        })

        local secPlan = F.createSection({ parent = parent, title = "Chia điểm Stats & Đội (chỉ lưu cục bộ)", tabId = "PLAYER" })
        F.createDropdown({
            parent = secPlan.Container,
            title = "Đội (chỉ lưu cục bộ, không đổi đội trong game)",
            tabId = "PLAYER",
            options = { "Pirates", "Marines" },
            default = TabPlayer.getTeam(),
            callback = function(v)
                TabPlayer.setTeam(v)
            end,
        })
        TabPlayer._cards.teamLbl = F.createLabel({ parent = secPlan.Container, text = "", colorRole = "Text", tabId = "PLAYER" })
        local planNow = TabPlayer.statsPlan()
        F.createSlider({
            parent = secPlan.Container,
            title = "Tổng điểm giả định để lập kế hoạch",
            tabId = "PLAYER",
            min = 0,
            max = 3000,
            step = 50,
            default = planNow.Pool,
            callback = function(v)
                TabPlayer.setStatPoint("Pool", v)
            end,
        })
        for i = 1, #STAT_PLAN_KEYS do
            local statKey = STAT_PLAN_KEYS[i]
            F.createSlider({
                parent = secPlan.Container,
                title = statKey .. " (điểm mô phỏng)",
                tabId = "PLAYER",
                min = 0,
                max = 3000,
                step = 50,
                default = planNow[statKey] or 0,
                callback = function(v)
                    TabPlayer.setStatPoint(statKey, v)
                end,
            })
        end
        TabPlayer._cards.statsPlanLbl = F.createLabel({ parent = secPlan.Container, text = "", colorRole = "Text", tabId = "PLAYER" })
        F.createButton({
            parent = secPlan.Container,
            title = "Đặt lại chia điểm mô phỏng",
            tabId = "PLAYER",
            accentRole = "Error",
            callback = function()
                TabPlayer.resetStatsPlan()
                HL.NotificationManager.push({ title = "Stats Plan", message = "Đã đặt lại chia điểm mô phỏng", type = "INFO" })
            end,
        })
        refreshStatsPlan()

        local players = HL.Environment.getService("Players")
        if players ~= nil and players.LocalPlayer ~= nil and players.LocalPlayer.CharacterAdded then
            HL.ConnectionManager.connect("TabPlayer", players.LocalPlayer.CharacterAdded, function()
                TabPlayer._respawnCount = TabPlayer._respawnCount + 1
                TabPlayer._lastRespawnAt = HL.TimeHelper.formatClock()
                TabPlayer.refreshCharacterInfo()
                HL.Logger.INFO("TabPlayer", "Phát hiện CharacterAdded (Hồi sinh #" .. tostring(TabPlayer._respawnCount) .. ")")
            end)
        end
        TabPlayer.refreshCharacterInfo()
    end

    function TabPlayer.init()
        TabPlayer._status = "IMPLEMENTED"
        return true
    end

    function TabPlayer.stop()
        TabPlayer.restoreLocalOverrides()
        HL.ConnectionManager.disconnectByOwner("TabPlayer")
        TabPlayer._status = "STOPPED"
        return true
    end

    function TabPlayer.destroy()
        TabPlayer.stop()
        TabPlayer._cards = {}
        TabPlayer._status = "DESTROYED"
        return true
    end

    function TabPlayer.getStatus()
        local plan, total = TabPlayer.statsPlan()
        return {
            name = TabPlayer.Name,
            status = TabPlayer._status,
            respawns = TabPlayer._respawnCount,
            team = TabPlayer.getTeam(),
            statsPlan = plan,
            statsTotal = total,
        }
    end

    HL.Tabs["PLAYER"] = TabPlayer
    registerModule("TabPlayer", TabPlayer)
end

-- ============================================================================
-- 28. TAB TELEPORT (Island Database Sea 1/2/3 & Local Waypoints)
-- ============================================================================
do
    local TabTeleport = {
        Name = "TabTeleport",
        _selectedSea = "All",
        _searchQuery = "",
        _selectedWaypointName = "",
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function refreshIslandList()
        if TabTeleport._cards.islandInfo == nil then
            return
        end
        local lines = {}
        for i = 1, #HL.Data.Islands do
            local isl = HL.Data.Islands[i]
            local matchSea = (TabTeleport._selectedSea == "All") or (isl.Sea == TabTeleport._selectedSea)
            local matchSearch = (TabTeleport._searchQuery == "") or HL.StringHelper.containsIgnoreCase(isl.Name, TabTeleport._searchQuery)
            if matchSea and matchSearch then
                lines[#lines + 1] = string.format("[%s] %s | Lv: %s | Tọa độ: UNVERIFIED", isl.Sea, isl.Name, isl.LevelRange)
            end
        end
        if #lines == 0 then
            lines[1] = "Không tìm thấy đảo phù hợp."
        end
        TabTeleport._cards.islandInfo:SetValue(table.concat(lines, "\n"), true)
    end

    local function refreshWaypoints()
        local wps = HL.StateManager.get("SavedWaypoints") or {}
        local snap = HL.Utility.readPlayerSnapshot()
        local lines = {}
        local names = {}
        for name, pos in pairs(wps) do
            names[#names + 1] = name
            local distStr = "N/A"
            if snap.Position ~= nil then
                distStr = string.format("%.1f studs", HL.MathHelper.distance3D(snap.Position, pos))
            end
            lines[#lines + 1] = string.format("- %s: (%.1f, %.1f, %.1f) | Khoảng cách: %s", name, pos.X or 0, pos.Y or 0, pos.Z or 0, distStr)
        end
        table.sort(lines)
        if TabTeleport._cards.wpListLbl then
            TabTeleport._cards.wpListLbl:SetValue(#lines > 0 and table.concat(lines, "\n") or "Chưa có điểm mốc (Waypoint) nào được lưu.", true)
        end
        if TabTeleport._cards.wpDropdown and TabTeleport._cards.wpDropdown.SetOptions then
            table.sort(names)
            TabTeleport._cards.wpDropdown.SetOptions(#names > 0 and names or { "Chưa có Waypoint" })
        end
    end

    function TabTeleport.saveCurrentWaypoint(wpName)
        local clean = HL.StringHelper.trim(wpName or "")
        if clean == "" then
            clean = "Waypoint_" .. tostring(HL.TimeHelper.formatClock())
        end
        local snap = HL.Utility.readPlayerSnapshot()
        local pos = snap.Position or { X = 0, Y = 0, Z = 0 }
        local wps = HL.TableHelper.deepCopy(HL.StateManager.get("SavedWaypoints") or {})
        wps[clean] = { X = pos.X, Y = pos.Y, Z = pos.Z, VerifiedLocal = (snap.Position ~= nil) }
        HL.StateManager.set("SavedWaypoints", wps, "TabTeleport")
        refreshWaypoints()
        return clean, wps[clean]
    end

    function TabTeleport.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory

        local secDb =
            F.createSection({ parent = parent, title = "Cơ sở dữ liệu Đảo Sea 1 / Sea 2 / Sea 3 (Không bịa CFrame)", tabId = "TELEPORT" })
        F.createDropdown({
            parent = secDb.Container,
            title = "Lọc theo Sea",
            tabId = "TELEPORT",
            options = { "All", "Sea 1", "Sea 2", "Sea 3" },
            default = "All",
            callback = function(val)
                TabTeleport._selectedSea = val
                refreshIslandList()
            end,
        })
        F.createTextBox({
            parent = secDb.Container,
            title = "Tìm kiếm Đảo",
            tabId = "TELEPORT",
            placeholder = "Nhập tên đảo (vd: Hydra, Jungle...)",
            callback = function(txt)
                TabTeleport._searchQuery = txt
                refreshIslandList()
            end,
        })
        TabTeleport._cards.islandInfo = F.createLabel({ parent = secDb.Container, text = "", colorRole = "Text", tabId = "TELEPORT" })

        local secWp = F.createSection({ parent = parent, title = "Quản lý Waypoint Cục bộ & Đo Khoảng cách", tabId = "TELEPORT" })
        local wpNameInput = F.createTextBox({ parent = secWp.Container, title = "Tên Waypoint mới", tabId = "TELEPORT", placeholder = "VD: Spawn_Test" })
        F.createButton({
            parent = secWp.Container,
            title = "Lưu Vị trí Hiện tại thành Waypoint",
            tabId = "TELEPORT",
            callback = function()
                local savedName = TabTeleport.saveCurrentWaypoint(wpNameInput:GetValue())
                HL.NotificationManager.push({ title = "Waypoints", message = "Đã lưu điểm mốc: " .. savedName, type = "SUCCESS" })
            end,
        })
        TabTeleport._cards.wpDropdown = F.createDropdown({
            parent = secWp.Container,
            title = "Chọn Waypoint đã lưu",
            tabId = "TELEPORT",
            options = { "Chưa có Waypoint" },
            callback = function(name)
                TabTeleport._selectedWaypointName = name
            end,
        })
        F.createButton({
            parent = secWp.Container,
            title = "Cập nhật Khoảng cách & Bản đồ 2D Waypoint",
            tabId = "TELEPORT",
            accentRole = "Cyan",
            callback = function()
                refreshWaypoints()
            end,
        })
        F.createButton({
            parent = secWp.Container,
            title = "Di chuyển Cục bộ tới Waypoint Đã lưu (Chỉ Project HL TEAM)",
            tabId = "TELEPORT",
            accentRole = "Purple",
            callback = function()
                local name = TabTeleport._selectedWaypointName
                local wps = HL.StateManager.get("SavedWaypoints") or {}
                local target = wps[name]
                if not target then
                    HL.NotificationManager.push({ title = "Waypoint", message = "Chưa chọn Waypoint hợp lệ để di chuyển", type = "WARN" })
                    return
                end
                local players = HL.Environment.getService("Players")
                local lp = players and players.LocalPlayer
                local hrp = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
                local cfGlobal = HL.Environment.getGlobal("CFrame")
                if hrp ~= nil and cfGlobal ~= nil and cfGlobal.new then
                    pcall(function()
                        hrp.CFrame = cfGlobal.new(target.X, target.Y, target.Z)
                    end)
                    HL.NotificationManager.push({ title = "Waypoint Move", message = "Đã di chuyển tới " .. name, type = "SUCCESS" })
                else
                    HL.NotificationManager.push({
                        title = "Waypoint",
                        message = string.format("Mô phỏng tới %s (%.1f, %.1f, %.1f)", name, target.X or 0, target.Y or 0, target.Z or 0),
                        type = "INFO",
                    })
                end
            end,
        })
        F.createButton({
            parent = secWp.Container,
            title = "Xóa Waypoint đang chọn",
            tabId = "TELEPORT",
            accentRole = "Error",
            callback = function()
                local name = TabTeleport._selectedWaypointName
                local wps = HL.TableHelper.deepCopy(HL.StateManager.get("SavedWaypoints") or {})
                if wps[name] ~= nil then
                    wps[name] = nil
                    HL.StateManager.set("SavedWaypoints", wps, "TabTeleport")
                    refreshWaypoints()
                    HL.NotificationManager.push({ title = "Waypoint", message = "Đã xóa Waypoint: " .. name, type = "INFO" })
                end
            end,
        })
        TabTeleport._cards.wpListLbl = F.createLabel({ parent = secWp.Container, text = "", colorRole = "Muted", tabId = "TELEPORT" })

        refreshIslandList()
        refreshWaypoints()
    end

    function TabTeleport.init()
        TabTeleport._status = "IMPLEMENTED"
        return true
    end

    function TabTeleport.stop()
        TabTeleport._status = "STOPPED"
        return true
    end

    function TabTeleport.destroy()
        TabTeleport._cards = {}
        TabTeleport._status = "DESTROYED"
        return true
    end

    function TabTeleport.getStatus()
        return { name = TabTeleport.Name, status = TabTeleport._status }
    end

    HL.Tabs["TELEPORT"] = TabTeleport
    registerModule("TabTeleport", TabTeleport)
end

-- ============================================================================
-- 29. TAB FRUIT (Database, Search, Filter, Compare, Favorites, Collection)
-- ============================================================================
do
    local TabFruit = {
        Name = "TabFruit",
        _filterRarity = "All",
        _filterCategory = "All",
        _search = "",
        _selectedFruit = "Rocket",
        _compareFruit = "Dough",
        _notifyKeyword = "Fruit",
        _lastNotifyCount = 0,
        _notifyHistory = {},
        _notifyLastScanAt = 0,
        _notifyStatus = "IDLE",
        _notifyTruncated = false,
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function findFruit(name)
        for i = 1, #HL.Data.Fruits do
            if HL.Data.Fruits[i].Name == name then
                return HL.Data.Fruits[i]
            end
        end
        return HL.Data.Fruits[1]
    end

    local function updateFruitViews()
        local f = findFruit(TabFruit._selectedFruit)
        local favs = HL.StateManager.get("FavoriteFruits") or {}
        local colls = HL.StateManager.get("CollectedFruits") or {}
        local isFav = (favs[f.Name] == true)
        local isCol = (colls[f.Name] == true)

        if TabFruit._cards.detailLbl then
            local info = string.format(
                "Tên: %s | Hiếm: %s | Hệ: %s | Trạng thái: %s\nMô tả: %s\nPhím: %s | Kỹ năng: %s\nGiá Beli/Robux: %s | Phiên bản DB: %s\nYêu thích: %s | Đã sưu tầm: %s",
                f.Name,
                f.Rarity,
                f.Category,
                f.VerificationStatus,
                f.Desc,
                table.concat(f.SkillKeys, ", "),
                table.concat(f.Skills, ", "),
                f.BeliPrice,
                f.DatabaseVersion,
                isFav and "Có" or "Không",
                isCol and "Đã có" or "Chưa có"
            )
            TabFruit._cards.detailLbl:SetValue(info, true)
        end

        if TabFruit._cards.compareLbl then
            local f2 = findFruit(TabFruit._compareFruit)
            TabFruit._cards.compareLbl:SetValue(
                string.format(
                    "[A] %s (%s / %s / %d skills)  VS  [B] %s (%s / %s / %d skills)",
                    f.Name,
                    f.Rarity,
                    f.Category,
                    #f.Skills,
                    f2.Name,
                    f2.Rarity,
                    f2.Category,
                    #f2.Skills
                ),
                true
            )
        end

        if TabFruit._cards.statsCard then
            local favCount = 0
            for _, v in pairs(favs) do
                if v then
                    favCount = favCount + 1
                end
            end
            local colCount = 0
            for _, v in pairs(colls) do
                if v then
                    colCount = colCount + 1
                end
            end
            TabFruit._cards.statsCard:SetValue(
                string.format("Tổng DB: %d | Đã sưu tầm: %d | Yêu thích: %d", #HL.Data.Fruits, colCount, favCount),
                true
            )
        end

        -- Cập nhật danh sách lọc
        local filtered = {}
        for i = 1, #HL.Data.Fruits do
            local item = HL.Data.Fruits[i]
            local okRar = (TabFruit._filterRarity == "All") or (item.Rarity == TabFruit._filterRarity)
            local okCat = (TabFruit._filterCategory == "All") or (item.Category == TabFruit._filterCategory)
            local okTxt = (TabFruit._search == "") or HL.StringHelper.containsIgnoreCase(item.Name, TabFruit._search)
            if okRar and okCat and okTxt then
                filtered[#filtered + 1] = item.Name
            end
        end
        if TabFruit._cards.fruitDropdown and TabFruit._cards.fruitDropdown.SetOptions then
            TabFruit._cards.fruitDropdown.SetOptions(#filtered > 0 and filtered or { "Không có kết quả" })
        end
    end

    function TabFruit.scanWorkspaceForFruit(keyword)
        local kw = HL.StringHelper.trim(tostring(keyword or TabFruit._notifyKeyword or "Fruit"))
        if kw == "" then
            kw = "Fruit"
        end
        -- Chống quét lặp dồn dập: dùng lại kết quả nếu vừa quét cùng từ khóa < 2 giây.
        local now = os.clock()
        if TabFruit._notifyStatus ~= "IDLE" and TabFruit._notifyKeyword == kw and (now - (TabFruit._notifyLastScanAt or 0)) < 2 then
            return TabFruit._notifyLastNames or {}
        end
        local objs = HL.Utility.safeWorkspaceScan(function(o)
            local n = o ~= nil and o.Name or nil
            return type(n) == "string" and HL.StringHelper.containsIgnoreCase(n, kw)
        end, 50, { maxVisited = 4000, maxDepth = 24 })
        local names = {}
        local seenName = {}
        for i = 1, #objs do
            local nm = tostring(objs[i].Name)
            local key = string.lower(nm)
            if not seenName[key] then
                seenName[key] = true
                names[#names + 1] = nm
            end
        end
        TabFruit._notifyKeyword = kw
        TabFruit._notifyLastNames = names
        TabFruit._lastNotifyCount = #names
        TabFruit._notifyLastScanAt = now
        TabFruit._notifyTruncated = (#objs >= 50)
        TabFruit._notifyStatus = (#names > 0) and "OK" or "EMPTY"
        TabFruit._notifyHistory[#TabFruit._notifyHistory + 1] =
            string.format("[%s] '%s' -> %d mục (%s)", HL.TimeHelper.formatClock(), kw, #names, TabFruit._notifyStatus)
        while #TabFruit._notifyHistory > 20 do
            table.remove(TabFruit._notifyHistory, 1)
        end
        if TabFruit._cards.notifyHistLbl ~= nil then
            TabFruit._cards.notifyHistLbl:SetValue(table.concat(TabFruit._notifyHistory, "\n"), true)
        end
        return names
    end

    function TabFruit.scanStatus()
        return {
            status = TabFruit._notifyStatus,
            keyword = TabFruit._notifyKeyword,
            count = TabFruit._lastNotifyCount,
            truncated = TabFruit._notifyTruncated == true,
            historyCount = #TabFruit._notifyHistory,
            lastNames = TabFruit._notifyLastNames or {},
        }
    end

    function TabFruit.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory

        local secStat = F.createSection({ parent = parent, title = "Thống kê & Bộ lọc Trái Ác Quỷ", tabId = "FRUIT" })
        TabFruit._cards.statsCard =
            F.createStatisticsCard({ parent = secStat.Container, title = "Thư viện Trái Ác Quỷ (Không bịa giá Beli/Robux)", tabId = "FRUIT" })
        F.createTextBox({
            parent = secStat.Container,
            title = "Tìm kiếm Fruit",
            tabId = "FRUIT",
            placeholder = "VD: Kitsune, Dough, Buddha...",
            callback = function(txt)
                TabFruit._search = txt
                updateFruitViews()
            end,
        })
        F.createDropdown({
            parent = secStat.Container,
            title = "Lọc Độ hiếm",
            tabId = "FRUIT",
            options = { "All", "Common", "Uncommon", "Rare", "Legendary", "Mythical" },
            default = "All",
            callback = function(v)
                TabFruit._filterRarity = v
                updateFruitViews()
            end,
        })
        F.createDropdown({
            parent = secStat.Container,
            title = "Lọc Phân hệ",
            tabId = "FRUIT",
            options = { "All", "Natural", "Elemental", "Beast" },
            default = "All",
            callback = function(v)
                TabFruit._filterCategory = v
                updateFruitViews()
            end,
        })

        local names = {}
        for i = 1, #HL.Data.Fruits do
            names[i] = HL.Data.Fruits[i].Name
        end

        local secView = F.createSection({ parent = parent, title = "Chi tiết, Yêu thích & Bộ sưu tập", tabId = "FRUIT" })
        TabFruit._cards.fruitDropdown = F.createDropdown({
            parent = secView.Container,
            title = "Chọn Trái Ác Quỷ",
            tabId = "FRUIT",
            options = names,
            default = "Rocket",
            callback = function(v)
                if v ~= "Không có kết quả" then
                    TabFruit._selectedFruit = v
                    updateFruitViews()
                end
            end,
        })
        TabFruit._cards.detailLbl = F.createLabel({ parent = secView.Container, text = "", colorRole = "Text", tabId = "FRUIT" })
        F.createButton({
            parent = secView.Container,
            title = "Đánh dấu / Bỏ Yêu thích Trái đang chọn",
            tabId = "FRUIT",
            accentRole = "Primary",
            callback = function()
                local favs = HL.TableHelper.deepCopy(HL.StateManager.get("FavoriteFruits") or {})
                favs[TabFruit._selectedFruit] = not (favs[TabFruit._selectedFruit] == true)
                HL.StateManager.set("FavoriteFruits", favs, "TabFruit")
                updateFruitViews()
            end,
        })
        F.createButton({
            parent = secView.Container,
            title = "Đánh dấu Đã sưu tầm / Chưa sưu tầm",
            tabId = "FRUIT",
            accentRole = "Success",
            callback = function()
                local col = HL.TableHelper.deepCopy(HL.StateManager.get("CollectedFruits") or {})
                col[TabFruit._selectedFruit] = not (col[TabFruit._selectedFruit] == true)
                HL.StateManager.set("CollectedFruits", col, "TabFruit")
                updateFruitViews()
            end,
        })

        local secCmp = F.createSection({ parent = parent, title = "So sánh 2 Trái & Cập nhật DB", tabId = "FRUIT" })
        F.createDropdown({
            parent = secCmp.Container,
            title = "Trái So sánh [B]",
            tabId = "FRUIT",
            options = names,
            default = "Dough",
            callback = function(v)
                TabFruit._compareFruit = v
                updateFruitViews()
            end,
        })
        TabFruit._cards.compareLbl = F.createLabel({ parent = secCmp.Container, text = "", colorRole = "Cyan", tabId = "FRUIT" })
        F.createButton({
            parent = secCmp.Container,
            title = "Kiểm tra Phiên bản Dữ liệu Fruit",
            tabId = "FRUIT",
            callback = function()
                updateFruitViews()
                HL.NotificationManager.push({
                    title = "Fruit DB",
                    message = "Database v4.0.0-BF-Ref (" .. tostring(#HL.Data.Fruits) .. " mục)",
                    type = "INFO",
                })
            end,
        })

        local secNotify = F.createSection({ parent = parent, title = "Fruit Notifier (quét Workspace chỉ liệt kê)", tabId = "FRUIT" })
        TabFruit._cards.notifyBox = F.createTextBox({
            parent = secNotify.Container,
            title = "Từ khóa tìm trong Workspace",
            tabId = "FRUIT",
            placeholder = "VD: Fruit, Kitsune...",
            default = TabFruit._notifyKeyword,
            callback = function(v)
                TabFruit._notifyKeyword = HL.StringHelper.trim(tostring(v or ""))
            end,
        })
        TabFruit._cards.notifyLbl = F.createLabel({
            parent = secNotify.Container,
            text = "Chưa quét Workspace trong phiên này. Quét sâu có giới hạn 50 kết quả/4000 đối tượng, chống trùng tên.",
            colorRole = "Muted",
            tabId = "FRUIT",
        })
        TabFruit._cards.notifyHistLbl =
            F.createLabel({ parent = secNotify.Container, text = "Lịch sử quét Fruit Notifier: chưa có.", colorRole = "Muted", tabId = "FRUIT" })
        F.createButton({
            parent = secNotify.Container,
            title = "Quét Workspace tìm Fruit (Read-Only)",
            tabId = "FRUIT",
            accentRole = "Cyan",
            callback = function()
                local handle = TabFruit._cards.notifyBox
                if handle ~= nil and handle.GetValue ~= nil then
                    local hv = handle:GetValue()
                    if type(hv) == "string" then
                        TabFruit._notifyKeyword = hv
                    end
                end
                local kw = HL.StringHelper.trim(tostring(TabFruit._notifyKeyword or ""))
                local names = TabFruit.scanWorkspaceForFruit(kw)
                if #names > 0 then
                    TabFruit._cards.notifyLbl:SetValue("Phát hiện (" .. tostring(#names) .. "): " .. table.concat(names, ", "), true)
                    HL.NotificationManager.push({
                        title = "Fruit Notifier",
                        message = "Phát hiện " .. tostring(#names) .. " mục khớp (chỉ liệt kê)",
                        type = "INFO",
                    })
                else
                    TabFruit._cards.notifyLbl:SetValue(
                        "Không phát hiện mục nào khớp '" .. (kw == "" and "Fruit" or kw) .. "' (đang ngoài game hoặc Workspace trống).",
                        true
                    )
                end
            end,
        })

        updateFruitViews()
    end

    function TabFruit.init()
        TabFruit._status = "IMPLEMENTED"
        return true
    end

    function TabFruit.stop()
        TabFruit._status = "STOPPED"
        return true
    end

    function TabFruit.destroy()
        TabFruit._cards = {}
        TabFruit._status = "DESTROYED"
        return true
    end

    function TabFruit.getStatus()
        local st = TabFruit.scanStatus()
        return {
            name = TabFruit.Name,
            status = TabFruit._status,
            totalFruits = #HL.Data.Fruits,
            notifyKeyword = TabFruit._notifyKeyword,
            lastNotifyCount = TabFruit._lastNotifyCount,
            notifyStatus = st.status,
            notifyHistoryCount = st.historyCount,
            notifyTruncated = st.truncated,
        }
    end

    HL.Tabs["FRUIT"] = TabFruit
    registerModule("TabFruit", TabFruit)
end

-- ============================================================================
-- 30. TAB BOSS (Boss Database, Search, Filter, Live Workspace Tracker)
-- ============================================================================
do
    local TabBoss = {
        Name = "TabBoss",
        _seaFilter = "All",
        _search = "",
        _selectedBoss = "The Gorilla King",
        _history = {},
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function findBoss(name)
        for i = 1, #HL.Data.Bosses do
            if HL.Data.Bosses[i].Name == name then
                return HL.Data.Bosses[i]
            end
        end
        return HL.Data.Bosses[1]
    end

    local function updateBossView()
        local b = findBoss(TabBoss._selectedBoss)
        local favs = HL.StateManager.get("FavoriteBosses") or {}
        if TabBoss._cards.infoLbl then
            TabBoss._cards.infoLbl:SetValue(
                string.format(
                    "Boss: %s (%s)\nCấp tham khảo: %s | Đảo: %s\nCách Spawn: %s\nDrops: %s | Thưởng: %s\nHP / Respawn: %s / %s | Xác minh: %s | Yêu thích: %s",
                    b.Name,
                    b.Sea,
                    b.Level,
                    b.Location,
                    b.SpawnInfo,
                    b.Drops,
                    b.Reward,
                    b.HP,
                    b.RespawnTime,
                    b.Status,
                    favs[b.Name] and "Có" or "Không"
                ),
                true
            )
        end

        local filtered = {}
        for i = 1, #HL.Data.Bosses do
            local item = HL.Data.Bosses[i]
            local okSea = (TabBoss._seaFilter == "All") or (item.Sea == TabBoss._seaFilter)
            local okSearch = (TabBoss._search == "")
                or HL.StringHelper.containsIgnoreCase(item.Name, TabBoss._search)
                or HL.StringHelper.containsIgnoreCase(item.Location, TabBoss._search)
            if okSea and okSearch then
                filtered[#filtered + 1] = item.Name
            end
        end
        if TabBoss._cards.bossDropdown and TabBoss._cards.bossDropdown.SetOptions then
            TabBoss._cards.bossDropdown.SetOptions(#filtered > 0 and filtered or { "Không có kết quả" })
        end
    end

    function TabBoss.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory

        local secTop = F.createSection({ parent = parent, title = "Tra cứu Boss (Không bịa HP / Thời gian Respawn)", tabId = "BOSS" })
        F.createTextBox({
            parent = secTop.Container,
            title = "Tìm Boss / Đảo",
            tabId = "BOSS",
            placeholder = "VD: Rip_indra, Dough King, Saber...",
            callback = function(txt)
                TabBoss._search = txt
                updateBossView()
            end,
        })
        F.createDropdown({
            parent = secTop.Container,
            title = "Lọc Sea",
            tabId = "BOSS",
            options = { "All", "Sea 1", "Sea 2", "Sea 3" },
            default = "All",
            callback = function(v)
                TabBoss._seaFilter = v
                updateBossView()
            end,
        })

        local bossNames = {}
        for i = 1, #HL.Data.Bosses do
            bossNames[i] = HL.Data.Bosses[i].Name
        end

        TabBoss._cards.bossDropdown = F.createDropdown({
            parent = secTop.Container,
            title = "Chọn Boss",
            tabId = "BOSS",
            options = bossNames,
            default = bossNames[1],
            callback = function(v)
                if v ~= "Không có kết quả" then
                    TabBoss._selectedBoss = v
                    updateBossView()
                end
            end,
        })
        TabBoss._cards.infoLbl = F.createLabel({ parent = secTop.Container, text = "", colorRole = "Text", tabId = "BOSS" })
        F.createButton({
            parent = secTop.Container,
            title = "Yêu thích / Bỏ Yêu thích Boss",
            tabId = "BOSS",
            callback = function()
                local favs = HL.TableHelper.deepCopy(HL.StateManager.get("FavoriteBosses") or {})
                favs[TabBoss._selectedBoss] = not (favs[TabBoss._selectedBoss] == true)
                HL.StateManager.set("FavoriteBosses", favs, "TabBoss")
                updateBossView()
            end,
        })

        local secTrack = F.createSection({ parent = parent, title = "Theo dõi Workspace & Lịch sử Boss (Read-Only)", tabId = "BOSS" })
        local trackCard = F.createStatusCard({
            parent = secTrack.Container,
            title = "Quét Boss trong Workspace",
            tabId = "BOSS",
            default = { status = "IDLE", detail = "Chưa quét" },
        })
        F.createButton({
            parent = secTrack.Container,
            title = "Kiểm tra Boss hiện diện trong Workspace",
            tabId = "BOSS",
            accentRole = "Cyan",
            callback = function()
                local found = HL.Utility.safeWorkspaceScan(function(obj)
                    return obj and HL.StringHelper.containsIgnoreCase(tostring(obj.Name), TabBoss._selectedBoss)
                end, 5)
                local statusStr = (#found > 0) and "ACTIVE" or "UNAVAILABLE"
                local detail = (#found > 0) and ("Phát hiện model khớp: " .. tostring(found[1].Name))
                    or ("Chưa thấy '" .. TabBoss._selectedBoss .. "' trong Workspace")
                trackCard:SetValue({ status = statusStr, detail = detail }, true)
                TabBoss._history[#TabBoss._history + 1] = string.format("[%s] Quét %s -> %s", HL.TimeHelper.formatClock(), TabBoss._selectedBoss, statusStr)
                if TabBoss._cards.histLbl then
                    TabBoss._cards.histLbl:SetValue(table.concat(TabBoss._history, "\n"), true)
                end
            end,
        })
        TabBoss._cards.histLbl = F.createLabel({ parent = secTrack.Container, text = "Lịch sử quét: Trống.", colorRole = "Muted", tabId = "BOSS" })

        updateBossView()
    end

    function TabBoss.init()
        TabBoss._status = "IMPLEMENTED"
        return true
    end

    function TabBoss.stop()
        TabBoss._status = "STOPPED"
        return true
    end

    function TabBoss.destroy()
        TabBoss._cards = {}
        TabBoss._history = {}
        TabBoss._status = "DESTROYED"
        return true
    end

    function TabBoss.getStatus()
        return { name = TabBoss.Name, status = TabBoss._status, totalBosses = #HL.Data.Bosses }
    end

    HL.Tabs["BOSS"] = TabBoss
    registerModule("TabBoss", TabBoss)
end

-- ============================================================================
-- DỮ LIỆU BỔ SUNG CHO QUEST, RAID, SEA EVENTS, RACE, FISHING
-- ============================================================================
do
    HL.Data.Quests = {
        {
            Name = "Bandit Quest",
            Category = "Leveling",
            Sea = "Sea 1",
            Req = "Level 1+",
            Reward = "EXP / Beli (UNVERIFIED số chi tiết theo patch)",
            Source = "Blox Fruits Wiki",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Jungle Quest & Saber Puzzle",
            Category = "Puzzle",
            Sea = "Sea 1",
            Req = "Level 200+ (Puzzle nút bấm Jungle)",
            Reward = "Mở khóa Saber Expert -> Saber",
            Source = "Blox Fruits Wiki",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Military Detective (Second Sea Unlock)",
            Category = "Progression",
            Sea = "Sea 1",
            Req = "Level 700+, hoàn thành Ice Admiral",
            Reward = "Mở đường qua Second Sea tại Middle Town",
            Source = "Blox Fruits Wiki",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Bartilo Quest (Colosseum Code)",
            Category = "Progression",
            Sea = "Sea 2",
            Req = "Level 850+, hạ Jeremy",
            Reward = "Mở Don Swan access & Warrior Helmet",
            Source = "Blox Fruits Wiki",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Alchemist Flower Quest (Race V2)",
            Category = "Race",
            Sea = "Sea 2",
            Req = "Level 850+, 3 bông hoa Red/Blue/Yellow",
            Reward = "Nâng cấp Race V2",
            Source = "Blox Fruits Wiki",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Arowe Quest (Race V3)",
            Category = "Race",
            Sea = "Sea 2",
            Req = "Level 1000+, hạ Don Swan + nhiệm vụ riêng từng tộc",
            Reward = "Nâng cấp Race V3",
            Source = "Blox Fruits Wiki",
            Status = "VERIFIED_REF",
        },
        {
            Name = "King Red Head / Third Sea Unlock",
            Category = "Progression",
            Sea = "Sea 2",
            Req = "Level 1500+, hạ Don Swan & rip_indra",
            Reward = "Mở khóa Third Sea",
            Source = "Blox Fruits Wiki",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Citizen Quest (Musk. Hat)",
            Category = "Progression",
            Sea = "Sea 3",
            Req = "Level 1800+ tại Floating Turtle",
            Reward = "Musketeer Hat & mở khóa Yama/Tushita step",
            Source = "Blox Fruits Wiki",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Temple of Time (Race V4 Awakening)",
            Category = "Race",
            Sea = "Sea 3",
            Req = "Đánh bại rip_indra + Dough King + Mirage Blue Gear",
            Reward = "Mở khóa Trial Race V4",
            Source = "Blox Fruits Wiki",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Dojo Trainer & Dragon Race Quest",
            Category = "Race",
            Sea = "Sea 3",
            Req = "Hydra Island Dojo + Prehistoric Island Egg",
            Reward = "Mở khóa Draco Race",
            Source = "Blox Fruits Wiki",
            Status = "VERIFIED_REF",
        },
    }

    HL.Data.Raids = {
        {
            Name = "Flame Raid",
            Type = "Standard",
            Req = "Level 1100+ (hoặc nhận chip từ người khác)",
            Reward = "Fragments + Thức tỉnh Flame",
            Status = "VERIFIED_REF",
        },
        { Name = "Ice Raid", Type = "Standard", Req = "Level 1100+", Reward = "Fragments + Thức tỉnh Ice", Status = "VERIFIED_REF" },
        { Name = "Quake Raid", Type = "Standard", Req = "Level 1100+", Reward = "Fragments + Thức tỉnh Quake", Status = "VERIFIED_REF" },
        { Name = "Light Raid", Type = "Standard", Req = "Level 1100+", Reward = "Fragments + Thức tỉnh Light", Status = "VERIFIED_REF" },
        { Name = "Dark Raid", Type = "Standard", Req = "Level 1100+", Reward = "Fragments + Thức tỉnh Dark", Status = "VERIFIED_REF" },
        { Name = "Spider Raid", Type = "Standard", Req = "Level 1100+", Reward = "Fragments + Thức tỉnh Spider", Status = "VERIFIED_REF" },
        { Name = "Rumble Raid", Type = "Standard", Req = "Level 1100+", Reward = "Fragments + Thức tỉnh Rumble", Status = "VERIFIED_REF" },
        { Name = "Magma Raid", Type = "Standard", Req = "Level 1100+", Reward = "Fragments + Thức tỉnh Magma", Status = "VERIFIED_REF" },
        { Name = "Buddha Raid", Type = "Standard", Req = "Level 1100+", Reward = "Fragments + Thức tỉnh Buddha", Status = "VERIFIED_REF" },
        {
            Name = "Dough Raid",
            Type = "Special",
            Req = "Mở khóa chip tại Cake Land (Sea 3)",
            Reward = "Fragments + Thức tỉnh Dough",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Phoenix Raid",
            Type = "Special",
            Req = "400 Mastery Phoenix + Sick Scientist",
            Reward = "Fragments + Thức tỉnh Phoenix",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Order (Law) Raid",
            Type = "Boss Raid",
            Req = "Microchip tại Hot and Cold (Sea 2)",
            Reward = "Zebra Cap / Koko / Core Brain (Cyborg)",
            Status = "VERIFIED_REF",
        },
    }

    HL.Data.SeaEvents = {
        {
            Name = "Sea Beast",
            Sea = "Sea 2 / Sea 3",
            Req = "Ra vùng biển sâu bằng thuyền",
            Reward = "Beli, Fragments, Fist of Darkness (tỉ lệ hiếm)",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Rumbling Waters",
            Sea = "Sea 2 / Sea 3",
            Req = "Biển sâu xuất hiện nhiều Sea Beast cùng lúc",
            Reward = "Beli, Fragments",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Terror Shark",
            Sea = "Sea 3 (Danger Level cao)",
            Req = "Di chuyển trong vùng Danger Level Sea 3",
            Reward = "Terror Eyes, Mutant Teeth (Shark Anchor / Beast Hunter)",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Leviathan",
            Sea = "Sea 3 (Danger Level 6)",
            Req = "Frozen Dimension + Beast Hunter + Poison Harpoon",
            Reward = "Leviathan Scale, Leviathan Heart",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Mirage Island",
            Sea = "Sea 3 (Danger 3+)",
            Req = "Đảo sương mù tạm thời + Full Moon",
            Reward = "Blue Gear (Mở Race V4) + Fruit Dealer nâng cao",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Kitsune Island",
            Sea = "Sea 3 (Danger 6)",
            Req = "Đảo Kitsune xuất hiện vào đêm trăng/sự kiện biển",
            Reward = "Azure Embers đổi vật phẩm Kitsune Shrine",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Prehistoric Island",
            Sea = "Sea 3 (Danger 6)",
            Req = "Spawn tự nhiên hoặc tăng tỉ lệ bằng Volcanic Magnet",
            Reward = "Dinosaur Bones, Dragon Eggs (liên quan Draco Race)",
            Status = "VERIFIED_REF",
        },
    }

    HL.Data.Races = {
        {
            Name = "Human",
            Obtain = "Roll ngẫu nhiên",
            V1_3 = "Tăng sát thương khi HP giảm, Flash Step tốt",
            V4 = "Psycho / Limit Break khuếch đại sát thương cực đại",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Mink",
            Obtain = "Roll ngẫu nhiên",
            V1_3 = "Tăng tốc độ chạy, giảm cooldown dash",
            V4 = "Tạo lốc xoáy gió và tốc độ di chuyển cao nhất",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Shark",
            Obtain = "Roll ngẫu nhiên",
            V1_3 = "Giảm/miễn sát thương nước biển, khiên giảm sát thương V3",
            V4 = "Khiên nước hấp thụ & phản hồi hiệu ứng",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Angel",
            Obtain = "Roll ngẫu nhiên",
            V1_3 = "Nhảy trên không tốt hơn, V3 hồi máu + giáp",
            V4 = "Bay lượn và trường hào quang hồi máu/gây sát thương",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Ghoul",
            Obtain = "Quest Cursed Ship (Sea 2)",
            V1_3 = "Hút máu cận chiến, giảm hồi chiêu, nhanh vào ban đêm",
            V4 = "Khuếch đại hút máu và làm suy yếu đối thủ xung quanh",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Cyborg",
            Obtain = "Puzzle Core Brain (Sea 2)",
            V1_3 = "Chuyển sát thương thành năng lượng, xung điện V3",
            V4 = "Phóng cầu điện tự động phá Instinct",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Draco",
            Obtain = "Dojo + Prehistoric Island (Sea 3)",
            V1_3 = "Buff đồng minh / debuff địch với Primordial Reign",
            V4 = "Phản sát thương Thorn Mail / trường năng lượng rồng",
            Status = "VERIFIED_REF",
        },
    }

    HL.Data.FishingRods = {
        { Name = "Basic Fishing Rod", Rarity = "Common", Req = "Nhận miễn phí từ Fisherman NPC (Sea 1/2/3)", Status = "VERIFIED_REF" },
        {
            Name = "Gold Fishing Rod",
            Rarity = "Uncommon",
            Req = "10 Quest Sea 1 Fisherman + Nguyên liệu (500k$, Wooden Planks, Scrap Metal)",
            Status = "VERIFIED_REF",
        },
        { Name = "Shark Rod", Rarity = "Rare", Req = "10 Quest Sea 2 Fisherman + Fragments, Meteorite, Vampire Fangs, Wooden Planks", Status = "VERIFIED_REF" },
        {
            Name = "Shell Rod",
            Rarity = "Legendary",
            Req = "40 Quest Sea 3 Fisherman + Fragments, Mutant Teeth, Mystic Droplets, Wooden Planks",
            Status = "VERIFIED_REF",
        },
        {
            Name = "Treasure Fishing Rod",
            Rarity = "Mythical",
            Req = "Fishing Lv65+ & 45 Quest Sea 3 + Mirror Fractal, Scales, Fool's Gold",
            Status = "VERIFIED_REF",
        },
    }

    HL.Data.Fish = {
        { Name = "Sea Bass", Rarity = "Common", Sea = "All Seas", Status = "PARTIAL" },
        { Name = "Sardine", Rarity = "Common", Sea = "All Seas", Status = "PARTIAL" },
        { Name = "Clownfish", Rarity = "Uncommon", Sea = "Sea 1 / Sea 2", Status = "PARTIAL" },
        { Name = "Barracuda", Rarity = "Rare", Sea = "Sea 2 / Sea 3", Status = "PARTIAL" },
        { Name = "Angler Fish", Rarity = "Legendary", Sea = "Sea 2 / Sea 3", Status = "VERIFIED_REF" },
        { Name = "Azure Marlin", Rarity = "Legendary", Sea = "Sea 3", Status = "VERIFIED_REF" },
        { Name = "Deepglow Oarfish", Rarity = "Legendary", Sea = "Sea 3", Status = "VERIFIED_REF" },
        { Name = "Frostjaw", Rarity = "Legendary", Sea = "Frozen Zone", Status = "VERIFIED_REF" },
        { Name = "Gravelhead Shark", Rarity = "Mythical", Sea = "Sea 3", Status = "VERIFIED_REF" },
        { Name = "Levi Fish", Rarity = "Mythical", Sea = "Sea 3", Status = "VERIFIED_REF" },
        { Name = "Terrorfish", Rarity = "Mythical", Sea = "Sea 3", Status = "VERIFIED_REF" },
    }
end

-- ============================================================================
-- 31. TAB QUEST
-- ============================================================================
do
    local TabQuest = {
        Name = "TabQuest",
        _category = "All",
        _search = "",
        _selected = "Bandit Quest",
        _history = {},
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function updateQuestView()
        local q = HL.Data.Quests[1]
        for i = 1, #HL.Data.Quests do
            if HL.Data.Quests[i].Name == TabQuest._selected then
                q = HL.Data.Quests[i]
                break
            end
        end
        local favs = HL.StateManager.get("FavoriteQuests") or {}
        if TabQuest._cards.infoLbl then
            TabQuest._cards.infoLbl:SetValue(
                string.format(
                    "Nhiệm vụ: %s (%s - %s)\nYêu cầu: %s\nPhần thưởng: %s\nNguồn: %s | Xác minh: %s | Yêu thích: %s",
                    q.Name,
                    q.Category,
                    q.Sea,
                    q.Req,
                    q.Reward,
                    q.Source,
                    q.Status,
                    favs[q.Name] and "Có" or "Không"
                ),
                true
            )
        end

        local list = {}
        for i = 1, #HL.Data.Quests do
            local item = HL.Data.Quests[i]
            local okCat = (TabQuest._category == "All") or (item.Category == TabQuest._category)
            local okTxt = (TabQuest._search == "") or HL.StringHelper.containsIgnoreCase(item.Name, TabQuest._search)
            if okCat and okTxt then
                list[#list + 1] = item.Name
            end
        end
        if TabQuest._cards.dropdown and TabQuest._cards.dropdown.SetOptions then
            TabQuest._cards.dropdown.SetOptions(#list > 0 and list or { "Không tìm thấy Quest" })
        end
    end

    function TabQuest.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory

        local sec = F.createSection({ parent = parent, title = "Cơ sở dữ liệu Nhiệm vụ & Tiến trình", tabId = "QUEST" })
        F.createTextBox({
            parent = sec.Container,
            title = "Tìm kiếm Quest",
            tabId = "QUEST",
            placeholder = "VD: Saber, Bartilo, Race V4...",
            callback = function(txt)
                TabQuest._search = txt
                updateQuestView()
            end,
        })
        F.createDropdown({
            parent = sec.Container,
            title = "Phân loại Quest",
            tabId = "QUEST",
            options = { "All", "Leveling", "Progression", "Puzzle", "Race" },
            default = "All",
            callback = function(v)
                TabQuest._category = v
                updateQuestView()
            end,
        })
        local qNames = {}
        for i = 1, #HL.Data.Quests do
            qNames[i] = HL.Data.Quests[i].Name
        end
        TabQuest._cards.dropdown = F.createDropdown({
            parent = sec.Container,
            title = "Chọn Quest",
            tabId = "QUEST",
            options = qNames,
            default = qNames[1],
            callback = function(v)
                if v ~= "Không tìm thấy Quest" then
                    TabQuest._selected = v
                    updateQuestView()
                end
            end,
        })
        TabQuest._cards.infoLbl = F.createLabel({ parent = sec.Container, text = "", colorRole = "Text", tabId = "QUEST" })
        F.createButton({
            parent = sec.Container,
            title = "Yêu thích Quest & Ghi nhận Lịch sử Hoàn thành",
            tabId = "QUEST",
            callback = function()
                local favs = HL.TableHelper.deepCopy(HL.StateManager.get("FavoriteQuests") or {})
                favs[TabQuest._selected] = not (favs[TabQuest._selected] == true)
                HL.StateManager.set("FavoriteQuests", favs, "TabQuest")
                TabQuest._history[#TabQuest._history + 1] = string.format("[%s] Đánh dấu: %s", HL.TimeHelper.formatClock(), TabQuest._selected)
                if TabQuest._cards.histLbl then
                    TabQuest._cards.histLbl:SetValue(table.concat(TabQuest._history, "\n"), true)
                end
                updateQuestView()
            end,
        })
        TabQuest._cards.histLbl = F.createLabel({ parent = sec.Container, text = "Lịch sử Quest: Chưa có.", colorRole = "Muted", tabId = "QUEST" })
        updateQuestView()
    end

    function TabQuest.init()
        TabQuest._status = "IMPLEMENTED"
        return true
    end
    function TabQuest.stop()
        TabQuest._status = "STOPPED"
        return true
    end
    function TabQuest.destroy()
        TabQuest._cards = {}
        TabQuest._history = {}
        TabQuest._status = "DESTROYED"
        return true
    end
    function TabQuest.getStatus()
        return { name = TabQuest.Name, status = TabQuest._status }
    end

    HL.Tabs["QUEST"] = TabQuest
    registerModule("TabQuest", TabQuest)
end

-- ============================================================================
-- 32. TAB RAID
-- ============================================================================
do
    local TabRaid = {
        Name = "TabRaid",
        _selected = "Flame Raid",
        _mode = "Raid",
        _dungeonClears = 0,
        _wave = 0,
        _loop = nil,
        _history = {},
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function updateRaidInfo()
        local r = HL.Data.Raids[1]
        for i = 1, #HL.Data.Raids do
            if HL.Data.Raids[i].Name == TabRaid._selected then
                r = HL.Data.Raids[i]
                break
            end
        end
        if TabRaid._cards.infoLbl then
            TabRaid._cards.infoLbl:SetValue(
                string.format("Loại Raid: %s (%s)\nĐiều kiện: %s\nPhần thưởng: %s\nXác minh: %s", r.Name, r.Type, r.Req, r.Reward, r.Status),
                true
            )
        end
    end

    function TabRaid.startLocalSim()
        if HL.StateManager.get("LocalRaidSimActive") then
            return true
        end
        TabRaid._wave = 0
        HL.StateManager.set("LocalRaidSimActive", true, "TabRaid")
        if TabRaid._loop == nil then
            TabRaid._loop = HL.Utility.LoopManager.createLoop("LocalRaidSimLoop", "TabRaid", 1.0, function()
                if not HL.StateManager.get("LocalRaidSimActive") then
                    return
                end
                TabRaid._wave = TabRaid._wave + 1
                if TabRaid._cards.progress then
                    TabRaid._cards.progress:SetValue(HL.MathHelper.clamp(TabRaid._wave / 5, 0, 1), true)
                end
                if TabRaid._wave >= 5 then
                    if TabRaid._mode == "Dungeon" then
                        TabRaid._dungeonClears = TabRaid._dungeonClears + 1
                        TabRaid._history[#TabRaid._history + 1] =
                            string.format("[%s] Hoàn thành 5 tầng Dungeon mô phỏng (#%d)", HL.TimeHelper.formatClock(), TabRaid._dungeonClears)
                    else
                        local counters = HL.TableHelper.deepCopy(HL.StateManager.get("StatsCounters") or {})
                        counters.PracticeRaidsCleared = (tonumber(counters.PracticeRaidsCleared) or 0) + 1
                        HL.StateManager.set("StatsCounters", counters, "TabRaid")
                        TabRaid._history[#TabRaid._history + 1] =
                            string.format("[%s] Hoàn thành 5 Đảo mô phỏng (%s)", HL.TimeHelper.formatClock(), TabRaid._selected)
                    end
                    if TabRaid._cards.modeLbl then
                        TabRaid._cards.modeLbl:SetValue(
                            string.format("Chế độ: %s | Dungeon đã hoàn thành: %d", tostring(TabRaid._mode), TabRaid._dungeonClears),
                            true
                        )
                    end
                    if TabRaid._cards.histLbl then
                        TabRaid._cards.histLbl:SetValue(table.concat(TabRaid._history, "\n"), true)
                    end
                    TabRaid._wave = 0
                    TabRaid.stopLocalSim()
                end
            end)
        end
        TabRaid._loop:start()
        return true
    end

    function TabRaid.stopLocalSim()
        HL.StateManager.set("LocalRaidSimActive", false, "TabRaid")
        if TabRaid._loop then
            TabRaid._loop:stop()
        end
        return true
    end

    function TabRaid.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory

        local secInfo = F.createSection({ parent = parent, title = "Thông tin Raid & Thức tỉnh Trái Ác Quỷ", tabId = "RAID" })
        local rNames = {}
        for i = 1, #HL.Data.Raids do
            rNames[i] = HL.Data.Raids[i].Name
        end
        F.createDropdown({
            parent = secInfo.Container,
            title = "Chọn Raid",
            tabId = "RAID",
            options = rNames,
            default = rNames[1],
            callback = function(v)
                TabRaid._selected = v
                updateRaidInfo()
            end,
        })
        TabRaid._cards.infoLbl = F.createLabel({ parent = secInfo.Container, text = "", colorRole = "Text", tabId = "RAID" })

        local secSim = F.createSection({ parent = parent, title = "Mô phỏng Đợt Raid (Authorized Local Test Project)", tabId = "RAID" })
        F.createDropdown({
            parent = secSim.Container,
            title = "Chế độ mô phỏng",
            tabId = "RAID",
            options = { "Raid", "Dungeon" },
            default = TabRaid._mode,
            callback = function(v)
                TabRaid._mode = tostring(v or "Raid")
                if TabRaid._cards.modeLbl then
                    TabRaid._cards.modeLbl:SetValue(
                        string.format("Chế độ: %s | Dungeon đã hoàn thành: %d", tostring(TabRaid._mode), TabRaid._dungeonClears),
                        true
                    )
                end
            end,
        })
        TabRaid._cards.modeLbl = F.createLabel({
            parent = secSim.Container,
            text = string.format("Chế độ: %s | Dungeon đã hoàn thành: %d", tostring(TabRaid._mode), TabRaid._dungeonClears),
            colorRole = "Cyan",
            tabId = "RAID",
        })
        TabRaid._cards.progress =
            F.createProgressBar({ parent = secSim.Container, title = "Tiến độ Đợt Raid (5 Islands)", tabId = "RAID", barRole = "Purple", default = 0 })
        F.createToggle({
            parent = secSim.Container,
            title = "Bật Mô phỏng Raid Cục bộ (5 Island Wave)",
            stateKey = "LocalRaidSimActive",
            tabId = "RAID",
            default = false,
            callback = function(on)
                if on then
                    TabRaid.startLocalSim()
                else
                    TabRaid.stopLocalSim()
                end
            end,
        })
        TabRaid._cards.histLbl =
            F.createLabel({ parent = secSim.Container, text = "Lịch sử & Thống kê Raid: Chưa chạy.", colorRole = "Muted", tabId = "RAID" })
        updateRaidInfo()
    end

    function TabRaid.init()
        TabRaid._status = "IMPLEMENTED"
        return true
    end
    function TabRaid.stop()
        TabRaid.stopLocalSim()
        TabRaid._status = "STOPPED"
        return true
    end
    function TabRaid.destroy()
        TabRaid.stop()
        if TabRaid._loop then
            TabRaid._loop:destroy()
            TabRaid._loop = nil
        end
        TabRaid._cards = {}
        TabRaid._history = {}
        TabRaid._status = "DESTROYED"
        return true
    end
    function TabRaid.getStatus()
        return { name = TabRaid.Name, status = TabRaid._status, mode = TabRaid._mode, dungeonClears = TabRaid._dungeonClears, wave = TabRaid._wave }
    end

    HL.Tabs["RAID"] = TabRaid
    registerModule("TabRaid", TabRaid)
end

-- ============================================================================
-- 33. TAB SEA EVENTS
-- ============================================================================
do
    local TabSeaEvent = {
        Name = "TabSeaEvent",
        _selected = "Sea Beast",
        _alerts = false,
        _keyword = "",
        _lastScanCount = 0,
        _scanStatus = "IDLE",
        _scanLastAt = 0,
        _scanTruncated = false,
        _history = {},
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function updateSeaEventView()
        local ev = HL.Data.SeaEvents[1]
        for i = 1, #HL.Data.SeaEvents do
            if HL.Data.SeaEvents[i].Name == TabSeaEvent._selected then
                ev = HL.Data.SeaEvents[i]
                break
            end
        end
        if TabSeaEvent._cards.infoLbl then
            TabSeaEvent._cards.infoLbl:SetValue(
                string.format("Sự kiện: %s (%s)\nĐiều kiện: %s\nPhần thưởng: %s\nXác minh: %s", ev.Name, ev.Sea, ev.Req, ev.Reward, ev.Status),
                true
            )
        end
    end

    function TabSeaEvent.searchEvents(keyword)
        local q = HL.StringHelper.trim(tostring(keyword or TabSeaEvent._keyword or ""))
        local out = {}
        local evts = HL.Data.SeaEvents or {}
        for i = 1, #evts do
            local row = evts[i]
            local hay = table.concat({ tostring(row.Name or ""), tostring(row.Sea or ""), tostring(row.Req or ""), tostring(row.Reward or "") }, " ")
            if q == "" or HL.StringHelper.containsIgnoreCase(hay, q) then
                out[#out + 1] = { name = tostring(row.Name), sea = tostring(row.Sea), req = tostring(row.Req), reward = tostring(row.Reward) }
            end
        end
        return out
    end

    function TabSeaEvent.scanWorkspaceByKeyword(keyword)
        local kw = HL.StringHelper.trim(tostring(keyword or TabSeaEvent._keyword or ""))
        if kw == "" then
            kw = "Sea"
        end
        local now = os.clock()
        if TabSeaEvent._scanStatus ~= "IDLE" and TabSeaEvent._keyword == kw and (now - (TabSeaEvent._scanLastAt or 0)) < 2 then
            return TabSeaEvent._lastScanNames or {}
        end
        local objs = HL.Utility.safeWorkspaceScan(function(o)
            local n = o ~= nil and o.Name or nil
            return type(n) == "string" and HL.StringHelper.containsIgnoreCase(n, kw)
        end, 50, { maxVisited = 4000, maxDepth = 24 })
        local names = {}
        local seenName = {}
        for i = 1, #objs do
            local nm = tostring(objs[i].Name)
            local key = string.lower(nm)
            if not seenName[key] then
                seenName[key] = true
                names[#names + 1] = nm
            end
        end
        TabSeaEvent._keyword = kw
        TabSeaEvent._lastScanNames = names
        TabSeaEvent._lastScanCount = #names
        TabSeaEvent._scanLastAt = now
        TabSeaEvent._scanTruncated = (#objs >= 50)
        TabSeaEvent._scanStatus = (#names > 0) and "OK" or "EMPTY"
        return names
    end

    function TabSeaEvent.scanStatus()
        return {
            status = TabSeaEvent._scanStatus,
            keyword = TabSeaEvent._keyword,
            count = TabSeaEvent._lastScanCount,
            truncated = TabSeaEvent._scanTruncated == true,
            historyCount = #TabSeaEvent._history,
        }
    end

    function TabSeaEvent.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory

        local sec = F.createSection({ parent = parent, title = "Cơ sở dữ liệu Sea Events & Đảo Hiếm", tabId = "SEA_EVENTS" })
        local evNames = {}
        for i = 1, #HL.Data.SeaEvents do
            evNames[i] = HL.Data.SeaEvents[i].Name
        end
        F.createDropdown({
            parent = sec.Container,
            title = "Chọn Sự kiện Biển",
            tabId = "SEA_EVENTS",
            options = evNames,
            default = evNames[1],
            callback = function(v)
                TabSeaEvent._selected = v
                updateSeaEventView()
            end,
        })
        TabSeaEvent._cards.infoLbl = F.createLabel({ parent = sec.Container, text = "", colorRole = "Text", tabId = "SEA_EVENTS" })

        local statusCard = F.createStatusCard({
            parent = sec.Container,
            title = "Trạng thái Sự kiện Biển (Read-Only Workspace)",
            tabId = "SEA_EVENTS",
            default = { status = "IDLE", detail = "Chưa quét" },
        })
        F.createButton({
            parent = sec.Container,
            title = "Quét Workspace tìm Mirage / Kitsune / SeaBeast",
            tabId = "SEA_EVENTS",
            accentRole = "Cyan",
            callback = function()
                local hits = HL.Utility.safeWorkspaceScan(function(o)
                    if not o then
                        return false
                    end
                    local n = tostring(o.Name)
                    return HL.StringHelper.containsIgnoreCase(n, "Mirage")
                        or HL.StringHelper.containsIgnoreCase(n, "Kitsune")
                        or HL.StringHelper.containsIgnoreCase(n, "SeaBeast")
                        or HL.StringHelper.containsIgnoreCase(n, "Prehistoric")
                        or HL.StringHelper.containsIgnoreCase(n, "Leviathan")
                end, 10)
                local st = (#hits > 0) and "ACTIVE" or "UNAVAILABLE"
                local det = (#hits > 0) and ("Tìm thấy: " .. tostring(hits[1].Name)) or "Không thấy thực thể sự kiện biển trong Workspace"
                statusCard:SetValue({ status = st, detail = det }, true)
                TabSeaEvent._history[#TabSeaEvent._history + 1] = string.format("[%s] Quét biển -> %s", HL.TimeHelper.formatClock(), det)
                if TabSeaEvent._cards.histLbl then
                    TabSeaEvent._cards.histLbl:SetValue(table.concat(TabSeaEvent._history, "\n"), true)
                end
            end,
        })
        F.createToggle({
            parent = sec.Container,
            title = "Thông báo Cục bộ khi Phát hiện Sự kiện",
            tabId = "SEA_EVENTS",
            default = false,
            callback = function(on)
                TabSeaEvent._alerts = on
            end,
        })
        TabSeaEvent._cards.histLbl =
            F.createLabel({ parent = sec.Container, text = "Lịch sử sự kiện: Trống.", colorRole = "Muted", tabId = "SEA_EVENTS" })
        F.createSearchBox({
            parent = sec.Container,
            title = "Tìm Sea Event theo từ khóa",
            tabId = "SEA_EVENTS",
            placeholder = "VD: Mirage, Kitsune, Leviathan...",
            callback = function(v)
                TabSeaEvent._keyword = HL.StringHelper.trim(tostring(v or ""))
                if TabSeaEvent._cards.finderLbl ~= nil then
                    local res = TabSeaEvent.searchEvents(TabSeaEvent._keyword)
                    local lines = {}
                    for i = 1, #res do
                        lines[#lines + 1] = string.format("- %s (%s): %s", res[i].name, res[i].sea, res[i].req)
                    end
                    TabSeaEvent._cards.finderLbl:SetValue(#lines > 0 and table.concat(lines, "\n") or "Không có Sea Event nào khớp từ khóa.", true)
                end
            end,
        })
        TabSeaEvent._cards.finderLbl = F.createLabel({
            parent = sec.Container,
            text = "Gõ từ khóa để tìm trong dữ liệu Sea Events, hoặc bấm nút quét Workspace bên dưới.",
            colorRole = "Muted",
            tabId = "SEA_EVENTS",
        })
        F.createButton({
            parent = sec.Container,
            title = "Quét Workspace theo từ khóa (Read-Only)",
            tabId = "SEA_EVENTS",
            accentRole = "Purple",
            callback = function()
                local names = TabSeaEvent.scanWorkspaceByKeyword(TabSeaEvent._keyword)
                local kw = HL.StringHelper.trim(tostring(TabSeaEvent._keyword or ""))
                TabSeaEvent._cards.finderLbl:SetValue(
                    #names > 0 and ("Workspace khớp: " .. table.concat(names, ", "))
                        or (
                            "Workspace: không phát hiện mục nào khớp '"
                            .. (kw == "" and "Sea" or kw)
                            .. "' (đang ngoài game hoặc Workspace trống)."
                        ),
                    true
                )
                TabSeaEvent._history[#TabSeaEvent._history + 1] =
                    string.format("[%s] Quét theo từ khóa '%s' -> %d mục", HL.TimeHelper.formatClock(), kw == "" and "Sea" or kw, #names)
                if TabSeaEvent._cards.histLbl then
                    TabSeaEvent._cards.histLbl:SetValue(table.concat(TabSeaEvent._history, "\n"), true)
                end
            end,
        })
        updateSeaEventView()
    end

    function TabSeaEvent.init()
        TabSeaEvent._status = "IMPLEMENTED"
        return true
    end
    function TabSeaEvent.stop()
        TabSeaEvent._status = "STOPPED"
        return true
    end
    function TabSeaEvent.destroy()
        TabSeaEvent._cards = {}
        TabSeaEvent._history = {}
        TabSeaEvent._status = "DESTROYED"
        return true
    end
    function TabSeaEvent.getStatus()
        local st = TabSeaEvent.scanStatus()
        return {
            name = TabSeaEvent.Name,
            status = TabSeaEvent._status,
            keyword = TabSeaEvent._keyword,
            matched = #TabSeaEvent.searchEvents(TabSeaEvent._keyword),
            lastScanCount = TabSeaEvent._lastScanCount,
            scanStatus = st.status,
            scanTruncated = st.truncated,
        }
    end

    HL.Tabs["SEA_EVENTS"] = TabSeaEvent
    registerModule("TabSeaEvent", TabSeaEvent)
end

-- ============================================================================
-- 34. TAB RACE
-- ============================================================================
do
    local TabRace = {
        Name = "TabRace",
        _raceA = "Human",
        _raceB = "Shark",
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function findRace(name)
        for i = 1, #HL.Data.Races do
            if HL.Data.Races[i].Name == name then
                return HL.Data.Races[i]
            end
        end
        return HL.Data.Races[1]
    end

    local function updateRaceView()
        local ra = findRace(TabRace._raceA)
        local rb = findRace(TabRace._raceB)
        local prog = HL.StateManager.get("RaceProgress") or { CurrentRace = "Human", CurrentStage = "V1" }
        if TabRace._cards.infoLbl then
            TabRace._cards.infoLbl:SetValue(
                string.format(
                    "Tộc: %s | Nguồn: %s\nV1-V3: %s\nV4 Awakening: %s\nTiến trình của bạn: %s (%s)",
                    ra.Name,
                    ra.Obtain,
                    ra.V1_3,
                    ra.V4,
                    tostring(prog.CurrentRace),
                    tostring(prog.CurrentStage)
                ),
                true
            )
        end
        if TabRace._cards.cmpLbl then
            TabRace._cards.cmpLbl:SetValue(string.format("[A] %s (%s)  VS  [B] %s (%s)", ra.Name, ra.Obtain, rb.Name, rb.Obtain), true)
        end
    end

    function TabRace.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory

        local sec = F.createSection({ parent = parent, title = "Cơ sở dữ liệu Chủng tộc (V1 - V4) & So sánh", tabId = "RACE" })
        local rNames = {}
        for i = 1, #HL.Data.Races do
            rNames[i] = HL.Data.Races[i].Name
        end

        F.createDropdown({
            parent = sec.Container,
            title = "Xem Chi tiết Chủng tộc",
            tabId = "RACE",
            options = rNames,
            default = "Human",
            callback = function(v)
                TabRace._raceA = v
                updateRaceView()
            end,
        })
        F.createDropdown({
            parent = sec.Container,
            title = "So sánh với Chủng tộc [B]",
            tabId = "RACE",
            options = rNames,
            default = "Shark",
            callback = function(v)
                TabRace._raceB = v
                updateRaceView()
            end,
        })
        TabRace._cards.infoLbl = F.createLabel({ parent = sec.Container, text = "", colorRole = "Text", tabId = "RACE" })
        TabRace._cards.cmpLbl = F.createLabel({ parent = sec.Container, text = "", colorRole = "Purple", tabId = "RACE" })

        local secProg = F.createSection({ parent = parent, title = "Theo dõi Tiến trình Race Cá nhân", tabId = "RACE" })
        F.createDropdown({
            parent = secProg.Container,
            title = "Giai đoạn Hiện tại (V1-V4)",
            tabId = "RACE",
            options = { "V1", "V2", "V3", "V4" },
            default = "V1",
            callback = function(stage)
                local prog = HL.TableHelper.deepCopy(HL.StateManager.get("RaceProgress") or {})
                prog.CurrentRace = TabRace._raceA
                prog.CurrentStage = stage
                HL.StateManager.set("RaceProgress", prog, "TabRace")
                updateRaceView()
            end,
        })
        updateRaceView()
    end

    function TabRace.init()
        TabRace._status = "IMPLEMENTED"
        return true
    end
    function TabRace.stop()
        TabRace._status = "STOPPED"
        return true
    end
    function TabRace.destroy()
        TabRace._cards = {}
        TabRace._status = "DESTROYED"
        return true
    end
    function TabRace.getStatus()
        return { name = TabRace.Name, status = TabRace._status }
    end

    HL.Tabs["RACE"] = TabRace
    registerModule("TabRace", TabRace)
end

-- ============================================================================
-- 35. TAB FISHING
-- ============================================================================
do
    local TabFishing = {
        Name = "TabFishing",
        _selectedFish = "Sea Bass",
        _rarityFilter = "All",
        _loop = nil,
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function updateFishingView()
        local col = HL.StateManager.get("CollectedFish") or {}
        local fav = HL.StateManager.get("FavoriteFish") or {}
        local counters = HL.StateManager.get("StatsCounters") or {}
        local colCount = 0
        for _, v in pairs(col) do
            if v then
                colCount = colCount + 1
            end
        end

        if TabFishing._cards.statsCard then
            TabFishing._cards.statsCard:SetValue(
                string.format(
                    "Loài đã sưu tầm: %d/%d | Lượt câu thử nghiệm: %d",
                    colCount,
                    #HL.Data.Fish,
                    tonumber(counters.PracticeFishCaught) or 0
                ),
                true
            )
        end

        local fObj = HL.Data.Fish[1]
        for i = 1, #HL.Data.Fish do
            if HL.Data.Fish[i].Name == TabFishing._selectedFish then
                fObj = HL.Data.Fish[i]
                break
            end
        end
        if TabFishing._cards.detailLbl then
            TabFishing._cards.detailLbl:SetValue(
                string.format(
                    "Cá: %s | Độ hiếm: %s | Vùng: %s\nTrạng thái DB: %s | Sưu tầm: %s | Yêu thích: %s",
                    fObj.Name,
                    fObj.Rarity,
                    fObj.Sea,
                    fObj.Status,
                    col[fObj.Name] and "Đã bắt" or "Chưa có",
                    fav[fObj.Name] and "Có" or "Không"
                ),
                true
            )
        end
    end

    function TabFishing.startPracticeFishing()
        if HL.StateManager.get("LocalFishingActive") then
            return true
        end
        HL.StateManager.set("LocalFishingActive", true, "TabFishing")
        if TabFishing._loop == nil then
            TabFishing._loop = HL.Utility.LoopManager.createLoop("LocalFishingSimLoop", "TabFishing", 1.5, function(_, tick)
                if not HL.StateManager.get("LocalFishingActive") then
                    return
                end
                local counters = HL.TableHelper.deepCopy(HL.StateManager.get("StatsCounters") or {})
                counters.PracticeFishCaught = (tonumber(counters.PracticeFishCaught) or 0) + 1
                HL.StateManager.set("StatsCounters", counters, "TabFishing")
                local idx = ((tick - 1) % #HL.Data.Fish) + 1
                local caught = HL.Data.Fish[idx]
                local col = HL.TableHelper.deepCopy(HL.StateManager.get("CollectedFish") or {})
                col[caught.Name] = true
                HL.StateManager.set("CollectedFish", col, "TabFishing")
                updateFishingView()
            end)
        end
        TabFishing._loop:start()
        return true
    end

    function TabFishing.stopPracticeFishing()
        HL.StateManager.set("LocalFishingActive", false, "TabFishing")
        if TabFishing._loop then
            TabFishing._loop:stop()
        end
        return true
    end

    function TabFishing.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory

        local sec = F.createSection({ parent = parent, title = "Bảng điều khiển Câu cá & Bộ sưu tập", tabId = "FISHING" })
        TabFishing._cards.statsCard = F.createStatisticsCard({ parent = sec.Container, title = "Thống kê Câu cá", tabId = "FISHING" })

        local fNames = {}
        for i = 1, #HL.Data.Fish do
            fNames[i] = HL.Data.Fish[i].Name
        end
        F.createDropdown({
            parent = sec.Container,
            title = "Chọn Loài Cá",
            tabId = "FISHING",
            options = fNames,
            default = fNames[1],
            callback = function(v)
                TabFishing._selectedFish = v
                updateFishingView()
            end,
        })
        TabFishing._cards.detailLbl = F.createLabel({ parent = sec.Container, text = "", colorRole = "Text", tabId = "FISHING" })
        F.createButton({
            parent = sec.Container,
            title = "Yêu thích / Đánh dấu Cá đang chọn",
            tabId = "FISHING",
            callback = function()
                local fav = HL.TableHelper.deepCopy(HL.StateManager.get("FavoriteFish") or {})
                fav[TabFishing._selectedFish] = not (fav[TabFishing._selectedFish] == true)
                HL.StateManager.set("FavoriteFish", fav, "TabFishing")
                updateFishingView()
            end,
        })
        F.createToggle({
            parent = sec.Container,
            title = "Bật Mô phỏng Câu cá Thử nghiệm (Local Practice)",
            stateKey = "LocalFishingActive",
            tabId = "FISHING",
            default = false,
            callback = function(on)
                if on then
                    TabFishing.startPracticeFishing()
                else
                    TabFishing.stopPracticeFishing()
                end
            end,
        })

        local rodLines = {}
        for i = 1, #HL.Data.FishingRods do
            local r = HL.Data.FishingRods[i]
            rodLines[#rodLines + 1] = string.format("- %s (%s): %s", r.Name, r.Rarity, r.Req)
        end
        F.createLabel({ parent = sec.Container, text = "Tiến trình Cần câu:\n" .. table.concat(rodLines, "\n"), colorRole = "Muted", tabId = "FISHING" })
        updateFishingView()
    end

    function TabFishing.init()
        TabFishing._status = "IMPLEMENTED"
        return true
    end
    function TabFishing.stop()
        TabFishing.stopPracticeFishing()
        TabFishing._status = "STOPPED"
        return true
    end
    function TabFishing.destroy()
        TabFishing.stop()
        if TabFishing._loop then
            TabFishing._loop:destroy()
            TabFishing._loop = nil
        end
        TabFishing._cards = {}
        TabFishing._status = "DESTROYED"
        return true
    end
    function TabFishing.getStatus()
        return { name = TabFishing.Name, status = TabFishing._status }
    end

    HL.Tabs["FISHING"] = TabFishing
    registerModule("TabFishing", TabFishing)
end

-- ============================================================================
-- 36. TAB MISC (Monitors, Console, Reduced Modes, Local Sound, Clean Layout)
-- ============================================================================
do
    local TabMisc = {
        Name = "TabMisc",
        _cards = {},
        _loop = nil,
        _status = "NOT_STARTED",
    }

    local function updateMisc()
        local m = HL.PerformanceMonitor.getMetrics()
        if TabMisc._cards.perfLbl then
            TabMisc._cards.perfLbl:SetValue(
                string.format("FPS: %s | Memory: %s | Conns: %d | Loops: %d", tostring(m.FPS), tostring(m.Memory), m.ActiveConnections, m.ActiveLoops),
                true
            )
        end
        if TabMisc._cards.consoleLbl then
            local entries = HL.Logger.getEntries("ALL")
            local lines = {}
            local startIdx = math.max(1, #entries - 7)
            for i = startIdx, #entries do
                local e = entries[i]
                lines[#lines + 1] = string.format("[%s][%s] %s: %s", e.timestamp, e.level, e.module, HL.StringHelper.truncate(e.message, 58))
            end
            TabMisc._cards.consoleLbl:SetValue(#lines > 0 and table.concat(lines, "\n") or "Console trống.", true)
        end
    end

    function TabMisc.build(tabCtx, controller)
        local parent = tabCtx.Container
        local F = HL.GUIFactory

        local secMon = F.createSection({ parent = parent, title = "Giám sát Hiệu năng & Bộ đếm Kết nối", tabId = "MISC" })
        TabMisc._cards.perfLbl = F.createStatisticsCard({ parent = secMon.Container, title = "FPS / Memory / Active Connections & Loops", tabId = "MISC" })

        local secMode = F.createSection({ parent = parent, title = "Tối ưu Giao diện & Âm thanh Cục bộ (Không xóa asset ngoài)", tabId = "MISC" })
        F.createToggle({
            parent = secMode.Container,
            title = "Reduced Performance Mode (Giảm tải nền)",
            stateKey = "ReducedPerformance",
            tabId = "MISC",
            default = false,
        })
        F.createToggle({ parent = secMode.Container, title = "Reduced Animation Mode", stateKey = "ReducedMotion", tabId = "MISC", default = false })
        F.createToggle({ parent = secMode.Container, title = "Reduced Particle Mode", stateKey = "ReducedParticles", tabId = "MISC", default = false })
        F.createToggle({
            parent = secMode.Container,
            title = "Screenshot Clean Layout (Ẩn thanh phụ)",
            stateKey = "ScreenshotLayout",
            tabId = "MISC",
            default = false,
        })
        F.createToggle({ parent = secMode.Container, title = "Bật Âm thanh Cục bộ UI", stateKey = "SoundEnabled", tabId = "MISC", default = true })
        F.createSlider({
            parent = secMode.Container,
            title = "Âm lượng Cục bộ",
            stateKey = "SoundVolume",
            tabId = "MISC",
            min = 0,
            max = 1,
            step = 0.05,
            default = 0.45,
        })
        F.createButton({
            parent = secMode.Container,
            title = "Thu gọn giao diện (Minimize to Floating Pill)",
            tabId = "MISC",
            callback = function()
                controller.setMinimized(true)
            end,
        })

        local secCon = F.createSection({ parent = parent, title = "Debug Console Tích hợp", tabId = "MISC" })
        TabMisc._cards.consoleLbl = F.createLabel({ parent = secCon.Container, text = "", colorRole = "Cyan", tabId = "MISC" })
        F.createButton({ parent = secCon.Container, title = "Làm mới Console Logs", tabId = "MISC", callback = updateMisc })

        updateMisc()
        TabMisc._loop = HL.Utility.LoopManager.createLoop("TabMiscRefresh", "TabMisc", 1.5, updateMisc)
        TabMisc._loop:start()
    end

    function TabMisc.init()
        TabMisc._status = "IMPLEMENTED"
        return true
    end
    function TabMisc.stop()
        if TabMisc._loop then
            TabMisc._loop:stop()
        end
        TabMisc._status = "STOPPED"
        return true
    end
    function TabMisc.destroy()
        TabMisc.stop()
        if TabMisc._loop then
            TabMisc._loop:destroy()
            TabMisc._loop = nil
        end
        TabMisc._cards = {}
        TabMisc._status = "DESTROYED"
        return true
    end
    function TabMisc.getStatus()
        return { name = TabMisc.Name, status = TabMisc._status }
    end

    HL.Tabs["MISC"] = TabMisc
    registerModule("TabMisc", TabMisc)
end

-- ============================================================================
-- 37. TAB SETTINGS (Themes, Controls & Full Config Manager)
-- ============================================================================
do
    local TabSettings = {
        Name = "TabSettings",
        _status = "NOT_STARTED",
    }

    function TabSettings.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory

        local secUi =
            F.createSection({ parent = parent, title = "Giao diện, Chủ đề & Tỷ lệ (6 Themes — NIGHTFALL mặc định)", tabId = "SETTINGS" })
        F.createDropdown({
            parent = secUi.Container,
            title = "Chọn Theme",
            stateKey = "Theme",
            tabId = "SETTINGS",
            options = HL.Constants.THEMES,
            default = "NIGHTFALL",
            callback = function(name)
                HL.ThemeManager.setTheme(name)
            end,
        })
        F.createSlider({
            parent = secUi.Container,
            title = "UI Scale",
            stateKey = "UIScale",
            tabId = "SETTINGS",
            min = 0.65,
            max = 1.35,
            step = 0.05,
            default = 1.0,
        })
        F.createSlider({
            parent = secUi.Container,
            title = "Animation Speed",
            stateKey = "AnimationSpeed",
            tabId = "SETTINGS",
            min = 0.25,
            max = 2.5,
            step = 0.25,
            default = 1.0,
        })
        F.createSlider({
            parent = secUi.Container,
            title = "Transparency Nền",
            stateKey = "Transparency",
            tabId = "SETTINGS",
            min = 0,
            max = 0.6,
            step = 0.02,
            default = 0.06,
        })
        F.createSlider({
            parent = secUi.Container,
            title = "Thời lượng Thông báo (giây)",
            stateKey = "NotificationDuration",
            tabId = "SETTINGS",
            min = 1.0,
            max = 10.0,
            step = 0.5,
            default = 3.5,
        })
        F.createKeybind({ parent = secUi.Container, title = "Phím tắt Ẩn/Hiện UI", stateKey = "ToggleKey", tabId = "SETTINGS", default = "RightShift" })
        F.createToggle({
            parent = secUi.Container,
            title = "Chế độ Debug Logs",
            stateKey = "DebugMode",
            tabId = "SETTINGS",
            default = false,
            callback = function(on)
                HL.Logger.setDebugEnabled(on)
            end,
        })
        F.createToggle({
            parent = secUi.Container,
            title = "Tự động Lưu Cấu hình mỗi 60 giây",
            stateKey = "AutoSave",
            tabId = "SETTINGS",
            default = true,
        })
        F.createToggle({
            parent = secUi.Container,
            title = "Hai panel nội dung 2 cột (mặc định bật trên PC, tự tắt trên mobile)",
            stateKey = "TwoColumnLayout",
            tabId = "SETTINGS",
            default = true,
            callback = function(on)
                HL.GUIController.applyTwoColumnLayout(on == true)
            end,
        })

        F.createDropdown({
            parent = secUi.Container,
            title = "Ngôn ngữ giao diện (lưu cục bộ)",
            stateKey = "Language",
            tabId = "SETTINGS",
            options = { "VI", "EN" },
            default = "VI",
            callback = function(v)
                HL.NotificationManager.push({
                    title = "Ngôn ngữ",
                    message = "Đã lưu lựa chọn: " .. tostring(v) .. " (bản hiện tại chủ yếu hiển thị VI)",
                    type = "INFO",
                })
            end,
        })
        F.createToggle({
            parent = secUi.Container,
            title = "RGB Accent (điểm nhấn gradient)",
            stateKey = "RGBAccent",
            tabId = "SETTINGS",
            default = true,
            callback = function(on)
                HL.NotificationManager.push({
                    title = "RGB Accent",
                    message = on and "Bật RGB accent" or "Tắt RGB accent (giữ nền tối phẳng)",
                    type = "INFO",
                })
            end,
        })
        F.createToggle({
            parent = secUi.Container,
            title = "Thu gọn Sidebar (mobile mặc định thu gọn)",
            stateKey = "SidebarCollapsed",
            tabId = "SETTINGS",
            default = false,
            callback = function(on)
                HL.GUIController.applySidebarCollapsed(on == true)
            end,
        })
        F.createToggle({
            parent = secUi.Container,
            title = "Phóng to cửa sổ (Maximize)",
            stateKey = "WindowMaximized",
            tabId = "SETTINGS",
            default = false,
            callback = function(on)
                HL.GUIController.applyWindowMaximized(on == true)
            end,
        })

        local secCfg = F.createSection({ parent = parent, title = "Config Manager (Save / Load / Export / Import / Validate)", tabId = "SETTINGS" })
        local jsonBox = F.createTextBox({
            parent = secCfg.Container,
            title = "Chuỗi JSON Config",
            tabId = "SETTINGS",
            placeholder = "Dán JSON tại đây để Import/Validate...",
        })
        F.createButton({
            parent = secCfg.Container,
            title = "Save Configuration",
            tabId = "SETTINGS",
            accentRole = "Success",
            callback = function()
                local ok, info = HL.ConfigManager.save()
                HL.NotificationManager.push({
                    title = "Config Save",
                    message = ok and ("Đã lưu (" .. tostring(info) .. ")") or tostring(info),
                    type = ok and "SUCCESS" or "ERROR",
                })
            end,
        })
        F.createButton({
            parent = secCfg.Container,
            title = "Load Configuration",
            tabId = "SETTINGS",
            accentRole = "Cyan",
            callback = function()
                local ok, info = HL.ConfigManager.load()
                HL.NotificationManager.push({
                    title = "Config Load",
                    message = ok and ("Đã tải (" .. tostring(info) .. ")") or tostring(info),
                    type = ok and "SUCCESS" or "WARN",
                })
            end,
        })
        F.createButton({
            parent = secCfg.Container,
            title = "Export JSON (Đưa vào ô JSON & Clipboard)",
            tabId = "SETTINGS",
            callback = function()
                local raw, err = HL.ConfigManager.export()
                if raw then
                    jsonBox:SetValue(raw, true)
                    HL.Utility.copyToClipboard(raw)
                    HL.NotificationManager.push({ title = "Config Export", message = "Đã xuất JSON (" .. tostring(#raw) .. " bytes)", type = "SUCCESS" })
                else
                    HL.NotificationManager.push({ title = "Config Export", message = tostring(err), type = "ERROR" })
                end
            end,
        })
        F.createButton({
            parent = secCfg.Container,
            title = "Validate & Import JSON từ ô trên",
            tabId = "SETTINGS",
            accentRole = "Purple",
            callback = function()
                local raw = jsonBox:GetValue()
                local ok, err = HL.ConfigManager.import(raw)
                if not ok then
                    jsonBox:SetError(err)
                end
                HL.NotificationManager.push({
                    title = "Config Import",
                    message = ok and "JSON hợp lệ — Đã áp dụng!" or ("Từ chối: " .. tostring(err)),
                    type = ok and "SUCCESS" or "ERROR",
                })
            end,
        })
        F.createButton({
            parent = secCfg.Container,
            title = "Reset & Delete Saved Config",
            tabId = "SETTINGS",
            accentRole = "Error",
            callback = function()
                HL.ConfigManager.delete()
                HL.ConfigManager.reset()
                HL.NotificationManager.push({ title = "Config Reset", message = "Đã xóa và khôi phục mặc định", type = "WARN" })
            end,
        })
    end

    function TabSettings.init()
        TabSettings._status = "IMPLEMENTED"
        return true
    end
    function TabSettings.stop()
        TabSettings._status = "STOPPED"
        return true
    end
    function TabSettings.destroy()
        TabSettings._status = "DESTROYED"
        return true
    end
    function TabSettings.getStatus()
        return { name = TabSettings.Name, status = TabSettings._status }
    end

    HL.Tabs["SETTINGS"] = TabSettings
    registerModule("TabSettings", TabSettings)
end

-- ============================================================================
-- 38. TAB CREDITS
-- ============================================================================
do
    local TabCredits = {
        Name = "TabCredits",
        _status = "NOT_STARTED",
    }

    function TabCredits.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory

        local secInfo = F.createSection({ parent = parent, title = "Thông tin Dự án & Bản quyền Chính thức", tabId = "CREDITS" })
        F.createStatisticsCard({ parent = secInfo.Container, title = "Project", tabId = "CREDITS", default = HL.Header.Project, valueRole = "Primary" })
        F.createStatisticsCard({
            parent = secInfo.Container,
            title = "Developer / Owner",
            tabId = "CREDITS",
            default = HL.Header.Developer .. " — Owner: " .. HL.Header.Owner,
            valueRole = "Text",
        })
        F.createStatisticsCard({
            parent = secInfo.Container,
            title = "Version / Build Date",
            tabId = "CREDITS",
            default = "v" .. HL.Header.Version .. " (" .. HL.Header.BuildDate .. ")",
            valueRole = "Cyan",
        })
        F.createStatisticsCard({
            parent = secInfo.Container,
            title = "Runtime",
            tabId = "CREDITS",
            default = HL.Environment.Mode .. " | " .. HL.Environment.ExecutorName,
            valueRole = "Success",
        })

        local secDoc = F.createSection({ parent = parent, title = "Tài liệu Nội bộ & Changelog", tabId = "CREDITS" })
        F.createLabel({ parent = secDoc.Container, text = table.concat(HL.Header.Changelog, "\n"), colorRole = "Text", tabId = "CREDITS" })
        F.createLabel({
            parent = secDoc.Container,
            text = "Ghi chú tuân thủ PART 24: Không tạo liên kết Discord hoặc website không tồn tại.",
            colorRole = "Muted",
            tabId = "CREDITS",
        })
    end

    function TabCredits.init()
        TabCredits._status = "IMPLEMENTED"
        return true
    end
    function TabCredits.stop()
        TabCredits._status = "STOPPED"
        return true
    end
    function TabCredits.destroy()
        TabCredits._status = "DESTROYED"
        return true
    end
    function TabCredits.getStatus()
        return { name = TabCredits.Name, status = TabCredits._status }
    end

    HL.Tabs["CREDITS"] = TabCredits
    registerModule("TabCredits", TabCredits)
end

-- ============================================================================
-- 39. TAB DEBUG (Diagnostics, Logs, State Dump, Reload & PANIC BUTTON)
-- ============================================================================
do
    local TabDebug = {
        Name = "TabDebug",
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function refreshDebug()
        local m = HL.PerformanceMonitor.getMetrics()
        local cfgSt = HL.ConfigManager.getStatus()
        local featSummary = HL.FeatureRegistry and HL.FeatureRegistry.getSummary() or { total = 0, active = 0 }
        if TabDebug._cards.summaryLbl then
            TabDebug._cards.summaryLbl:SetValue(
                string.format(
                    "Version: %s | Runtime: %s (%s)\nActive Connections: %d | Active Loops: %d | Features: %d/%d\nFPS: %s | Ping: %s | Uptime: %s\nErrors: %d | Warnings: %d | Config: %s",
                    HL.Header.Version,
                    HL.Environment.Mode,
                    HL.Environment.ExecutorName,
                    m.ActiveConnections,
                    m.ActiveLoops,
                    featSummary.active,
                    featSummary.total,
                    tostring(m.FPS),
                    tostring(m.Ping),
                    tostring(m.Uptime),
                    m.Errors,
                    m.Warnings,
                    tostring(cfgSt.lastStatus)
                ),
                true
            )
        end
    end

    function TabDebug.build(tabCtx, controller)
        local parent = tabCtx.Container
        local F = HL.GUIFactory

        local secDiag = F.createSection({ parent = parent, title = "Bảng Chẩn đoán Hệ thống (Diagnostics)", tabId = "DEBUG" })
        TabDebug._cards.summaryLbl = F.createLabel({ parent = secDiag.Container, text = "", colorRole = "Text", tabId = "DEBUG" })
        local dumpPreview = F.createLabel({
            parent = secDiag.Container,
            text = "Nhấn Dump State hoặc Export Logs để xem dữ liệu.",
            colorRole = "Muted",
            tabId = "DEBUG",
        })

        local secBtn = F.createSection({ parent = parent, title = "Thao tác Gỡ lỗi & Khẩn cấp", tabId = "DEBUG" })
        F.createButton({ parent = secBtn.Container, title = "Refresh Diagnostics", tabId = "DEBUG", callback = refreshDebug })
        F.createButton({
            parent = secBtn.Container,
            title = "Export Logs",
            tabId = "DEBUG",
            accentRole = "Cyan",
            callback = function()
                local txt = HL.Logger.exportLogs()
                HL.Utility.copyToClipboard(txt)
                dumpPreview:SetValue(HL.StringHelper.truncate(txt, 300), true)
                HL.NotificationManager.push({ title = "Logs", message = "Đã xuất " .. tostring(#txt) .. " ký tự log", type = "INFO" })
            end,
        })
        F.createButton({
            parent = secBtn.Container,
            title = "Dump State",
            tabId = "DEBUG",
            accentRole = "Purple",
            callback = function()
                local dump = HL.StateManager.dump()
                local json = HL.ConfigManager.jsonEncode(dump) or "{}"
                dumpPreview:SetValue("State Keys: " .. tostring(HL.TableHelper.count(dump)) .. " | " .. HL.StringHelper.truncate(json, 220), true)
            end,
        })
        F.createButton({
            parent = secBtn.Container,
            title = "Clear Logs",
            tabId = "DEBUG",
            callback = function()
                HL.Logger.clearLogs()
                refreshDebug()
            end,
        })
        F.createButton({
            parent = secBtn.Container,
            title = "Stop All Local Features",
            tabId = "DEBUG",
            accentRole = "Warning",
            callback = function()
                HL.FeatureRegistry.stopAllLocalFeatures()
                refreshDebug()
                HL.NotificationManager.push({ title = "Features", message = "Đã dừng mọi tính năng cục bộ", type = "WARN" })
            end,
        })
        F.createButton({
            parent = secBtn.Container,
            title = "Reset UI & Reload Interface",
            tabId = "DEBUG",
            callback = function()
                HL.StateManager.set("UIScale", 1.0, "ResetUI")
                HL.StateManager.set("Transparency", 0.06, "ResetUI")
                controller.reloadUI()
            end,
        })
        F.createButton({
            parent = secBtn.Container,
            title = "PANIC BUTTON — DỪNG KHẨN CẤP & DỌN SẠCH",
            tabId = "DEBUG",
            accentRole = "Error",
            bgRole = "Error",
            callback = function()
                HL.PanicManager.trigger("TabDebugPanicButton")
            end,
        })

        refreshDebug()
    end

    function TabDebug.init()
        TabDebug._status = "IMPLEMENTED"
        return true
    end
    function TabDebug.stop()
        TabDebug._status = "STOPPED"
        return true
    end
    function TabDebug.destroy()
        TabDebug._cards = {}
        TabDebug._status = "DESTROYED"
        return true
    end
    function TabDebug.getStatus()
        return { name = TabDebug.Name, status = TabDebug._status }
    end

    HL.Tabs["DEBUG"] = TabDebug
    registerModule("TabDebug", TabDebug)
end

-- ============================================================================
-- TAB MỞ RỘNG 40: SEA 1 (Tổng hợp đảo, Boss, Quest của Sea 1)
-- ============================================================================
do
    local TabSea1 = {
        Name = "TabSea1",
        _sea = "Sea 1",
        _selected = "",
        _cards = {},
        _history = {},
        _status = "NOT_STARTED",
    }

    local function countSea(sea)
        local islands, bosses, quests = 0, 0, 0
        local isl = HL.Data.Islands or {}
        for i = 1, #isl do
            if isl[i].Sea == sea then
                islands = islands + 1
            end
        end
        local bos = HL.Data.Bosses or {}
        for i = 1, #bos do
            if bos[i].Sea == sea then
                bosses = bosses + 1
            end
        end
        local qst = HL.Data.Quests or {}
        for i = 1, #qst do
            if qst[i].Sea == sea then
                quests = quests + 1
            end
        end
        return islands, bosses, quests
    end

    TabSea1.countForSea = countSea

    local function refreshSea1()
        local islCount, bosCount, qCount = countSea(TabSea1._sea)
        if TabSea1._cards.stats then
            TabSea1._cards.stats:SetValue(string.format("Đảo: %d | Boss: %d | Quest: %d (%s)", islCount, bosCount, qCount, TabSea1._sea), true)
        end
        local isl = HL.Data.Islands or {}
        local sel = nil
        local firstSea = nil
        for i = 1, #isl do
            if isl[i].Sea == TabSea1._sea then
                if firstSea == nil then
                    firstSea = isl[i]
                end
                if isl[i].Name == TabSea1._selected then
                    sel = isl[i]
                end
            end
        end
        if sel == nil then
            sel = firstSea
        end
        local bNames = {}
        local bos = HL.Data.Bosses or {}
        for i = 1, #bos do
            if bos[i].Sea == TabSea1._sea then
                bNames[#bNames + 1] = bos[i].Name
            end
        end
        local qNames = {}
        local qst = HL.Data.Quests or {}
        for i = 1, #qst do
            if qst[i].Sea == TabSea1._sea then
                qNames[#qNames + 1] = qst[i].Name
            end
        end
        if TabSea1._cards.detailLbl then
            local islText = "Chưa có dữ liệu đảo."
            if sel ~= nil then
                islText =
                    string.format("Đảo: %s\nKhoảng cấp: %s | Trạng thái: %s", tostring(sel.Name), tostring(sel.LevelRange), tostring(sel.Status))
            end
            TabSea1._cards.detailLbl:SetValue(
                string.format(
                    "%s\nBoss (%d): %s\nQuest (%d): %s",
                    islText,
                    #bNames,
                    #bNames > 0 and table.concat(bNames, ", ") or "Không có",
                    #qNames,
                    #qNames > 0 and table.concat(qNames, ", ") or "Không có"
                ),
                true
            )
        end
        if TabSea1._cards.historyLbl then
            TabSea1._cards.historyLbl:SetValue(
                #TabSea1._history > 0 and table.concat(TabSea1._history, "\n") or "Lịch sử xem: Chưa có dữ liệu.",
                true
            )
        end
    end

    function TabSea1.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local secOver = F.createSection({ parent = parent, title = "Tổng quan Sea 1 (Dữ liệu trong file)", tabId = "SEA1" })
        TabSea1._cards.stats = F.createStatisticsCard({ parent = secOver.Container, title = "Số lượng theo dữ liệu", tabId = "SEA1" })
        local secData = F.createSection({ parent = parent, title = "Đảo Sea 1", tabId = "SEA1" })
        local names = {}
        local isl = HL.Data.Islands or {}
        for i = 1, #isl do
            if isl[i].Sea == TabSea1._sea then
                names[#names + 1] = isl[i].Name
            end
        end
        if #names == 0 then
            names = { "Chưa có dữ liệu Sea 1" }
        end
        TabSea1._selected = names[1]
        F.createDropdown({
            parent = secData.Container,
            title = "Chọn đảo Sea 1",
            tabId = "SEA1",
            options = names,
            default = names[1],
            callback = function(v)
                TabSea1._selected = tostring(v or "")
                TabSea1._history[#TabSea1._history + 1] = string.format("[%s] Đã xem đảo: %s", HL.TimeHelper.formatClock(), TabSea1._selected)
                if #TabSea1._history > 20 then
                    table.remove(TabSea1._history, 1)
                end
                refreshSea1()
            end,
        })
        TabSea1._cards.detailLbl = F.createLabel({ parent = secData.Container, text = "", colorRole = "Text", tabId = "SEA1" })
        local secHist = F.createSection({ parent = parent, title = "Lịch sử phiên", tabId = "SEA1" })
        TabSea1._cards.historyLbl =
            F.createLabel({ parent = secHist.Container, text = "Lịch sử xem: Chưa có dữ liệu.", colorRole = "Muted", tabId = "SEA1" })
        F.createButton({ parent = secHist.Container, title = "Làm mới dữ liệu Sea 1", tabId = "SEA1", callback = refreshSea1 })
        refreshSea1()
    end

    function TabSea1.init()
        TabSea1._status = "IMPLEMENTED"
        return true
    end
    function TabSea1.stop()
        TabSea1._status = "STOPPED"
        return true
    end
    function TabSea1.destroy()
        TabSea1._cards = {}
        TabSea1._history = {}
        TabSea1._status = "DESTROYED"
        return true
    end
    function TabSea1.getStatus()
        local a, b, c = countSea(TabSea1._sea)
        return { name = TabSea1.Name, status = TabSea1._status, sea = TabSea1._sea, islands = a, bosses = b, quests = c }
    end

    HL.Tabs["SEA1"] = TabSea1
    registerModule("TabSea1", TabSea1)
end

-- ============================================================================
-- TAB MỞ RỘNG 40: SEA 2 (Tổng hợp đảo, Boss, Quest của Sea 2)
-- ============================================================================
do
    local TabSea2 = {
        Name = "TabSea2",
        _sea = "Sea 2",
        _selected = "",
        _cards = {},
        _history = {},
        _status = "NOT_STARTED",
    }

    local function countSea(sea)
        local islands, bosses, quests = 0, 0, 0
        local isl = HL.Data.Islands or {}
        for i = 1, #isl do
            if isl[i].Sea == sea then
                islands = islands + 1
            end
        end
        local bos = HL.Data.Bosses or {}
        for i = 1, #bos do
            if bos[i].Sea == sea then
                bosses = bosses + 1
            end
        end
        local qst = HL.Data.Quests or {}
        for i = 1, #qst do
            if qst[i].Sea == sea then
                quests = quests + 1
            end
        end
        return islands, bosses, quests
    end

    TabSea2.countForSea = countSea

    local function refreshSea2()
        local islCount, bosCount, qCount = countSea(TabSea2._sea)
        if TabSea2._cards.stats then
            TabSea2._cards.stats:SetValue(string.format("Đảo: %d | Boss: %d | Quest: %d (%s)", islCount, bosCount, qCount, TabSea2._sea), true)
        end
        local isl = HL.Data.Islands or {}
        local sel = nil
        local firstSea = nil
        for i = 1, #isl do
            if isl[i].Sea == TabSea2._sea then
                if firstSea == nil then
                    firstSea = isl[i]
                end
                if isl[i].Name == TabSea2._selected then
                    sel = isl[i]
                end
            end
        end
        if sel == nil then
            sel = firstSea
        end
        local bNames = {}
        local bos = HL.Data.Bosses or {}
        for i = 1, #bos do
            if bos[i].Sea == TabSea2._sea then
                bNames[#bNames + 1] = bos[i].Name
            end
        end
        local qNames = {}
        local qst = HL.Data.Quests or {}
        for i = 1, #qst do
            if qst[i].Sea == TabSea2._sea then
                qNames[#qNames + 1] = qst[i].Name
            end
        end
        if TabSea2._cards.detailLbl then
            local islText = "Chưa có dữ liệu đảo."
            if sel ~= nil then
                islText =
                    string.format("Đảo: %s\nKhoảng cấp: %s | Trạng thái: %s", tostring(sel.Name), tostring(sel.LevelRange), tostring(sel.Status))
            end
            TabSea2._cards.detailLbl:SetValue(
                string.format(
                    "%s\nBoss (%d): %s\nQuest (%d): %s",
                    islText,
                    #bNames,
                    #bNames > 0 and table.concat(bNames, ", ") or "Không có",
                    #qNames,
                    #qNames > 0 and table.concat(qNames, ", ") or "Không có"
                ),
                true
            )
        end
        if TabSea2._cards.historyLbl then
            TabSea2._cards.historyLbl:SetValue(
                #TabSea2._history > 0 and table.concat(TabSea2._history, "\n") or "Lịch sử xem: Chưa có dữ liệu.",
                true
            )
        end
    end

    function TabSea2.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local secOver = F.createSection({ parent = parent, title = "Tổng quan Sea 2 (Dữ liệu trong file)", tabId = "SEA2" })
        TabSea2._cards.stats = F.createStatisticsCard({ parent = secOver.Container, title = "Số lượng theo dữ liệu", tabId = "SEA2" })
        local secData = F.createSection({ parent = parent, title = "Đảo Sea 2", tabId = "SEA2" })
        local names = {}
        local isl = HL.Data.Islands or {}
        for i = 1, #isl do
            if isl[i].Sea == TabSea2._sea then
                names[#names + 1] = isl[i].Name
            end
        end
        if #names == 0 then
            names = { "Chưa có dữ liệu Sea 2" }
        end
        TabSea2._selected = names[1]
        F.createDropdown({
            parent = secData.Container,
            title = "Chọn đảo Sea 2",
            tabId = "SEA2",
            options = names,
            default = names[1],
            callback = function(v)
                TabSea2._selected = tostring(v or "")
                TabSea2._history[#TabSea2._history + 1] = string.format("[%s] Đã xem đảo: %s", HL.TimeHelper.formatClock(), TabSea2._selected)
                if #TabSea2._history > 20 then
                    table.remove(TabSea2._history, 1)
                end
                refreshSea2()
            end,
        })
        TabSea2._cards.detailLbl = F.createLabel({ parent = secData.Container, text = "", colorRole = "Text", tabId = "SEA2" })
        local secHist = F.createSection({ parent = parent, title = "Lịch sử phiên", tabId = "SEA2" })
        TabSea2._cards.historyLbl =
            F.createLabel({ parent = secHist.Container, text = "Lịch sử xem: Chưa có dữ liệu.", colorRole = "Muted", tabId = "SEA2" })
        F.createButton({ parent = secHist.Container, title = "Làm mới dữ liệu Sea 2", tabId = "SEA2", callback = refreshSea2 })
        refreshSea2()
    end

    function TabSea2.init()
        TabSea2._status = "IMPLEMENTED"
        return true
    end
    function TabSea2.stop()
        TabSea2._status = "STOPPED"
        return true
    end
    function TabSea2.destroy()
        TabSea2._cards = {}
        TabSea2._history = {}
        TabSea2._status = "DESTROYED"
        return true
    end
    function TabSea2.getStatus()
        local a, b, c = countSea(TabSea2._sea)
        return { name = TabSea2.Name, status = TabSea2._status, sea = TabSea2._sea, islands = a, bosses = b, quests = c }
    end

    HL.Tabs["SEA2"] = TabSea2
    registerModule("TabSea2", TabSea2)
end

-- ============================================================================
-- TAB MỞ RỘNG 40: SEA 3 (Tổng hợp đảo, Boss, Quest của Sea 3)
-- ============================================================================
do
    local TabSea3 = {
        Name = "TabSea3",
        _sea = "Sea 3",
        _selected = "",
        _cards = {},
        _history = {},
        _status = "NOT_STARTED",
    }

    local function countSea(sea)
        local islands, bosses, quests = 0, 0, 0
        local isl = HL.Data.Islands or {}
        for i = 1, #isl do
            if isl[i].Sea == sea then
                islands = islands + 1
            end
        end
        local bos = HL.Data.Bosses or {}
        for i = 1, #bos do
            if bos[i].Sea == sea then
                bosses = bosses + 1
            end
        end
        local qst = HL.Data.Quests or {}
        for i = 1, #qst do
            if qst[i].Sea == sea then
                quests = quests + 1
            end
        end
        return islands, bosses, quests
    end

    TabSea3.countForSea = countSea

    local function refreshSea3()
        local islCount, bosCount, qCount = countSea(TabSea3._sea)
        if TabSea3._cards.stats then
            TabSea3._cards.stats:SetValue(string.format("Đảo: %d | Boss: %d | Quest: %d (%s)", islCount, bosCount, qCount, TabSea3._sea), true)
        end
        local isl = HL.Data.Islands or {}
        local sel = nil
        local firstSea = nil
        for i = 1, #isl do
            if isl[i].Sea == TabSea3._sea then
                if firstSea == nil then
                    firstSea = isl[i]
                end
                if isl[i].Name == TabSea3._selected then
                    sel = isl[i]
                end
            end
        end
        if sel == nil then
            sel = firstSea
        end
        local bNames = {}
        local bos = HL.Data.Bosses or {}
        for i = 1, #bos do
            if bos[i].Sea == TabSea3._sea then
                bNames[#bNames + 1] = bos[i].Name
            end
        end
        local qNames = {}
        local qst = HL.Data.Quests or {}
        for i = 1, #qst do
            if qst[i].Sea == TabSea3._sea then
                qNames[#qNames + 1] = qst[i].Name
            end
        end
        if TabSea3._cards.detailLbl then
            local islText = "Chưa có dữ liệu đảo."
            if sel ~= nil then
                islText =
                    string.format("Đảo: %s\nKhoảng cấp: %s | Trạng thái: %s", tostring(sel.Name), tostring(sel.LevelRange), tostring(sel.Status))
            end
            TabSea3._cards.detailLbl:SetValue(
                string.format(
                    "%s\nBoss (%d): %s\nQuest (%d): %s",
                    islText,
                    #bNames,
                    #bNames > 0 and table.concat(bNames, ", ") or "Không có",
                    #qNames,
                    #qNames > 0 and table.concat(qNames, ", ") or "Không có"
                ),
                true
            )
        end
        if TabSea3._cards.historyLbl then
            TabSea3._cards.historyLbl:SetValue(
                #TabSea3._history > 0 and table.concat(TabSea3._history, "\n") or "Lịch sử xem: Chưa có dữ liệu.",
                true
            )
        end
    end

    function TabSea3.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local secOver = F.createSection({ parent = parent, title = "Tổng quan Sea 3 (Dữ liệu trong file)", tabId = "SEA3" })
        TabSea3._cards.stats = F.createStatisticsCard({ parent = secOver.Container, title = "Số lượng theo dữ liệu", tabId = "SEA3" })
        local secData = F.createSection({ parent = parent, title = "Đảo Sea 3", tabId = "SEA3" })
        local names = {}
        local isl = HL.Data.Islands or {}
        for i = 1, #isl do
            if isl[i].Sea == TabSea3._sea then
                names[#names + 1] = isl[i].Name
            end
        end
        if #names == 0 then
            names = { "Chưa có dữ liệu Sea 3" }
        end
        TabSea3._selected = names[1]
        F.createDropdown({
            parent = secData.Container,
            title = "Chọn đảo Sea 3",
            tabId = "SEA3",
            options = names,
            default = names[1],
            callback = function(v)
                TabSea3._selected = tostring(v or "")
                TabSea3._history[#TabSea3._history + 1] = string.format("[%s] Đã xem đảo: %s", HL.TimeHelper.formatClock(), TabSea3._selected)
                if #TabSea3._history > 20 then
                    table.remove(TabSea3._history, 1)
                end
                refreshSea3()
            end,
        })
        TabSea3._cards.detailLbl = F.createLabel({ parent = secData.Container, text = "", colorRole = "Text", tabId = "SEA3" })
        local secHist = F.createSection({ parent = parent, title = "Lịch sử phiên", tabId = "SEA3" })
        TabSea3._cards.historyLbl =
            F.createLabel({ parent = secHist.Container, text = "Lịch sử xem: Chưa có dữ liệu.", colorRole = "Muted", tabId = "SEA3" })
        F.createButton({ parent = secHist.Container, title = "Làm mới dữ liệu Sea 3", tabId = "SEA3", callback = refreshSea3 })
        refreshSea3()
    end

    function TabSea3.init()
        TabSea3._status = "IMPLEMENTED"
        return true
    end
    function TabSea3.stop()
        TabSea3._status = "STOPPED"
        return true
    end
    function TabSea3.destroy()
        TabSea3._cards = {}
        TabSea3._history = {}
        TabSea3._status = "DESTROYED"
        return true
    end
    function TabSea3.getStatus()
        local a, b, c = countSea(TabSea3._sea)
        return { name = TabSea3.Name, status = TabSea3._status, sea = TabSea3._sea, islands = a, bosses = b, quests = c }
    end

    HL.Tabs["SEA3"] = TabSea3
    registerModule("TabSea3", TabSea3)
end

-- ============================================================================
-- TAB MỞ RỘNG 40: LEVEL GUIDE (Lọc đảo và Boss theo cấp độ nhập vào)
-- ============================================================================
do
    local TabLevelGuide = {
        Name = "TabLevelGuide",
        _level = 100,
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function parseRange(rangeStr)
        if type(rangeStr) ~= "string" then
            return nil
        end
        local a, b = rangeStr:match("(%d+)%s*-%s*(%d+)")
        if a ~= nil and b ~= nil then
            return tonumber(a), tonumber(b)
        end
        local c = rangeStr:match("^(%d+)")
        if c ~= nil then
            return tonumber(c), 999999
        end
        return nil
    end

    TabLevelGuide.parseRange = parseRange

    function TabLevelGuide.findIslandsForLevel(level)
        local out = {}
        local lvl = tonumber(level) or 0
        local isl = HL.Data.Islands or {}
        for i = 1, #isl do
            local lo, hi = parseRange(isl[i].LevelRange)
            if lo ~= nil and lvl >= lo and lvl <= hi then
                out[#out + 1] = isl[i]
            end
        end
        return out
    end

    function TabLevelGuide.findBossesForLevel(level)
        local out = {}
        local lvl = tonumber(level) or 0
        local bos = HL.Data.Bosses or {}
        for i = 1, #bos do
            local lvStr = tostring(bos[i].Level or "")
            local num = lvStr:match("(%d+)")
            if num ~= nil and lvl >= tonumber(num) then
                out[#out + 1] = bos[i]
            end
        end
        return out
    end

    local function refreshLevelGuide()
        local islands = TabLevelGuide.findIslandsForLevel(TabLevelGuide._level)
        local bosses = TabLevelGuide.findBossesForLevel(TabLevelGuide._level)
        if TabLevelGuide._cards.stats then
            TabLevelGuide._cards.stats:SetValue(
                string.format("Cấp %d: %d đảo | %d Boss đã mở theo dữ liệu", TabLevelGuide._level, #islands, #bosses),
                true
            )
        end
        if TabLevelGuide._cards.resultLbl then
            local iNames = {}
            for i = 1, #islands do
                iNames[#iNames + 1] = islands[i].Name
            end
            local bNames = {}
            for i = 1, #bosses do
                bNames[#bNames + 1] = bosses[i].Name
            end
            TabLevelGuide._cards.resultLbl:SetValue(
                string.format(
                    "Đảo phù hợp: %s\nBoss đã mở: %s",
                    #iNames > 0 and table.concat(iNames, ", ") or "Không có đảo nào khớp khoảng cấp đãparse.",
                    #bNames > 0 and table.concat(bNames, ", ") or "Chưa có Boss nào."
                ),
                true
            )
            local nxt2 = HL.DataRegistry.nextUnlocks(TabLevelGuide._level)
            local np = {}
            for ni = 1, #nxt2.bosses do
                np[#np + 1] = string.format("%s (Lv%s)", tostring(nxt2.bosses[ni].Name), tostring(nxt2.bosses[ni].Level))
            end
            if TabLevelGuide._cards.nextLbl then
                TabLevelGuide._cards.nextLbl:SetValue(
                    "Gợi ý mốc Boss tiếp theo: " .. (#np > 0 and table.concat(np, ", ") or "Không còn Boss nào phía trên trong dữ liệu."),
                    true
                )
            end
        end
    end

    TabLevelGuide.refresh = refreshLevelGuide

    function TabLevelGuide.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local secOver = F.createSection({ parent = parent, title = "Tra cứu theo cấp độ (Dữ liệu trong file)", tabId = "LEVEL_GUIDE" })
        TabLevelGuide._cards.stats = F.createStatisticsCard({ parent = secOver.Container, title = "Kết quả lọc", tabId = "LEVEL_GUIDE" })
        F.createSlider({
            parent = secOver.Container,
            title = "Cấp độ mục tiêu",
            tabId = "LEVEL_GUIDE",
            min = 1,
            max = 2600,
            step = 10,
            default = 100,
            callback = function(v)
                TabLevelGuide._level = math.floor(tonumber(v) or 1)
                refreshLevelGuide()
            end,
        })
        TabLevelGuide._cards.resultLbl = F.createLabel({ parent = secOver.Container, text = "", colorRole = "Text", tabId = "LEVEL_GUIDE" })
        TabLevelGuide._cards.nextLbl = F.createLabel({ parent = secOver.Container, text = "", colorRole = "Cyan", tabId = "LEVEL_GUIDE" })
        F.createButton({
            parent = secOver.Container,
            title = "Sao chép kết quả Level Guide",
            tabId = "LEVEL_GUIDE",
            accentRole = "Cyan",
            callback = function()
                local islands = TabLevelGuide.findIslandsForLevel(TabLevelGuide._level)
                local bosses = TabLevelGuide.findBossesForLevel(TabLevelGuide._level)
                local iNames = {}
                for i = 1, #islands do
                    iNames[#iNames + 1] = islands[i].Name
                end
                local bNames = {}
                for i = 1, #bosses do
                    bNames[#bNames + 1] = bosses[i].Name
                end
                local text = string.format(
                    "Level Guide Lv%d\nĐảo: %s\nBoss: %s",
                    TabLevelGuide._level,
                    #iNames > 0 and table.concat(iNames, ", ") or "Không có",
                    #bNames > 0 and table.concat(bNames, ", ") or "Không có"
                )
                local ok, msg = HL.Utility.copyToClipboard(text)
                HL.NotificationManager.push({
                    title = "Level Guide",
                    message = ok and "Đã sao chép kết quả" or ("Chưa sao chép được: " .. tostring(msg)),
                    type = ok and "SUCCESS" or "WARN",
                })
            end,
        })
        refreshLevelGuide()
    end

    function TabLevelGuide.init()
        TabLevelGuide._status = "IMPLEMENTED"
        return true
    end
    function TabLevelGuide.stop()
        TabLevelGuide._status = "STOPPED"
        return true
    end
    function TabLevelGuide.destroy()
        TabLevelGuide._cards = {}
        TabLevelGuide._status = "DESTROYED"
        return true
    end
    function TabLevelGuide.getStatus()
        return {
            name = TabLevelGuide.Name,
            status = TabLevelGuide._status,
            level = TabLevelGuide._level,
            islands = #TabLevelGuide.findIslandsForLevel(TabLevelGuide._level),
            bosses = #TabLevelGuide.findBossesForLevel(TabLevelGuide._level),
        }
    end

    HL.Tabs["LEVEL_GUIDE"] = TabLevelGuide
    registerModule("TabLevelGuide", TabLevelGuide)
end

-- ============================================================================
-- TAB MỞ RỘNG 40: SEA MAP (Tìm kiếm đảo, Boss, Quest theo Sea và từ khóa)
-- ============================================================================
do
    local TabSeaMap = {
        Name = "TabSeaMap",
        _sea = "All",
        _query = "",
        _cards = {},
        _status = "NOT_STARTED",
    }

    function TabSeaMap.search(sea, query)
        local seaF = tostring(sea or "All")
        local q = HL.StringHelper.trim(tostring(query or ""))
        local lines = {}
        local nIsl, nBos, nQst = 0, 0, 0
        local isl = HL.Data.Islands or {}
        for i = 1, #isl do
            local row = isl[i]
            if (seaF == "All" or row.Sea == seaF) and (q == "" or HL.StringHelper.containsIgnoreCase(tostring(row.Name or ""), q)) then
                nIsl = nIsl + 1
                if #lines < 30 then
                    lines[#lines + 1] = string.format("[Đảo] %s (%s, Lv %s)", tostring(row.Name), tostring(row.Sea), tostring(row.LevelRange))
                end
            end
        end
        local bos = HL.Data.Bosses or {}
        for i = 1, #bos do
            local row = bos[i]
            if (seaF == "All" or row.Sea == seaF) and (q == "" or HL.StringHelper.containsIgnoreCase(tostring(row.Name or ""), q)) then
                nBos = nBos + 1
                if #lines < 30 then
                    lines[#lines + 1] =
                        string.format("[Boss] %s (%s, Lv %s, %s)", tostring(row.Name), tostring(row.Sea), tostring(row.Level), tostring(row.Location))
                end
            end
        end
        local qst = HL.Data.Quests or {}
        for i = 1, #qst do
            local row = qst[i]
            if (seaF == "All" or row.Sea == seaF) and (q == "" or HL.StringHelper.containsIgnoreCase(tostring(row.Name or ""), q)) then
                nQst = nQst + 1
                if #lines < 30 then
                    lines[#lines + 1] = string.format("[Quest] %s (%s, %s)", tostring(row.Name), tostring(row.Sea), tostring(row.Category))
                end
            end
        end
        return { islands = nIsl, bosses = nBos, quests = nQst, lines = lines }
    end

    local function refreshSeaMap()
        local res = TabSeaMap.search(TabSeaMap._sea, TabSeaMap._query)
        if TabSeaMap._cards.stats then
            TabSeaMap._cards.stats:SetValue(
                string.format(
                    "Sea: %s | Từ khóa: '%s' | Đảo: %d | Boss: %d | Quest: %d",
                    TabSeaMap._sea,
                    TabSeaMap._query == "" and "(trống)" or TabSeaMap._query,
                    res.islands,
                    res.bosses,
                    res.quests
                ),
                true
            )
        end
        if TabSeaMap._cards.resultLbl then
            TabSeaMap._cards.resultLbl:SetValue(
                #res.lines > 0 and table.concat(res.lines, "\n") or "Không tìm thấy mục nào khớp Sea và từ khóa.",
                true
            )
        end
    end

    TabSeaMap.refresh = refreshSeaMap

    function TabSeaMap.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local secOver = F.createSection({ parent = parent, title = "Bản đồ tra cứu toàn bộ Sea", tabId = "SEA_MAP" })
        TabSeaMap._cards.stats = F.createStatisticsCard({ parent = secOver.Container, title = "Kết quả tìm kiếm", tabId = "SEA_MAP" })
        F.createDropdown({
            parent = secOver.Container,
            title = "Chọn Sea",
            tabId = "SEA_MAP",
            options = { "All", "Sea 1", "Sea 2", "Sea 3" },
            default = "All",
            callback = function(v)
                TabSeaMap._sea = tostring(v or "All")
                refreshSeaMap()
            end,
        })
        F.createSearchBox({
            parent = secOver.Container,
            title = "Tìm theo tên",
            tabId = "SEA_MAP",
            placeholder = "Nhập tên đảo, Boss hoặc Quest...",
            callback = function(v)
                TabSeaMap._query = HL.StringHelper.trim(tostring(v or ""))
                refreshSeaMap()
            end,
        })
        TabSeaMap._cards.resultLbl = F.createLabel({ parent = secOver.Container, text = "", colorRole = "Text", tabId = "SEA_MAP" })
        refreshSeaMap()
    end

    function TabSeaMap.init()
        TabSeaMap._status = "IMPLEMENTED"
        return true
    end
    function TabSeaMap.stop()
        TabSeaMap._status = "STOPPED"
        return true
    end
    function TabSeaMap.destroy()
        TabSeaMap._cards = {}
        TabSeaMap._status = "DESTROYED"
        return true
    end
    function TabSeaMap.getStatus()
        local res = TabSeaMap.search(TabSeaMap._sea, TabSeaMap._query)
        return {
            name = TabSeaMap.Name,
            status = TabSeaMap._status,
            sea = TabSeaMap._sea,
            query = TabSeaMap._query,
            islands = res.islands,
            bosses = res.bosses,
            quests = res.quests,
        }
    end

    HL.Tabs["SEA_MAP"] = TabSeaMap
    registerModule("TabSeaMap", TabSeaMap)
end

-- ============================================================================
-- TAB MỞ RỘNG 40: TRADE CALC (Chấm hạng trao đổi theo độ hiếm, không dùng giá bịa)
-- ============================================================================
do
    local TabTradeCalc = {
        Name = "TabTradeCalc",
        _fruitA = "Rocket",
        _fruitB = "Dough",
        _cards = {},
        _status = "NOT_STARTED",
    }

    local RANKS = { Common = 1, Uncommon = 2, Rare = 3, Legendary = 4, Mythical = 5 }

    function TabTradeCalc.rarityRank(rarity)
        return RANKS[tostring(rarity or "")] or 0
    end

    local function findFruit(name)
        local fruits = HL.Data.Fruits or {}
        for i = 1, #fruits do
            if fruits[i].Name == name then
                return fruits[i]
            end
        end
        return fruits[1]
    end

    TabTradeCalc.findFruit = findFruit

    function TabTradeCalc.score(nameA, nameB)
        local fa = findFruit(nameA)
        local fb = findFruit(nameB)
        local ra = TabTradeCalc.rarityRank(fa and fa.Rarity or "")
        local rb = TabTradeCalc.rarityRank(fb and fb.Rarity or "")
        local diff = ra - rb
        local higher = "Bằng hạng"
        if diff > 0 and fa ~= nil then
            higher = fa.Name
        elseif diff < 0 and fb ~= nil then
            higher = fb.Name
        end
        local verdict = string.format(
            "%s hạng %d (%s) | %s hạng %d (%s) | Chênh: %d | Cao hơn: %s",
            fa and fa.Name or "?",
            ra,
            fa and fa.Rarity or "?",
            fb and fb.Name or "?",
            rb,
            fb and fb.Rarity or "?",
            diff,
            higher
        )
        return { a = fa, b = fb, rankA = ra, rankB = rb, diff = diff, higher = higher, verdict = verdict }
    end

    function TabTradeCalc.stockSummary()
        local counts = { Common = 0, Uncommon = 0, Rare = 0, Legendary = 0, Mythical = 0 }
        local fruits = HL.Data.Fruits or {}
        for i = 1, #fruits do
            local r = tostring(fruits[i].Rarity or "")
            if counts[r] ~= nil then
                counts[r] = counts[r] + 1
            end
        end
        return counts
    end

    local function refreshTradeCalc()
        local res = TabTradeCalc.score(TabTradeCalc._fruitA, TabTradeCalc._fruitB)
        if TabTradeCalc._cards.stockLbl ~= nil then
            local counts = TabTradeCalc.stockSummary()
            TabTradeCalc._cards.stockLbl:SetValue(
                string.format(
                    "Tồn kho tham chiếu trong file (không phải Dealer thật): Common %d · Uncommon %d · Rare %d · Legendary %d · Mythical %d",
                    counts.Common,
                    counts.Uncommon,
                    counts.Rare,
                    counts.Legendary,
                    counts.Mythical
                ),
                true
            )
        end
        if TabTradeCalc._cards.stats then
            TabTradeCalc._cards.stats:SetValue(string.format("Chênh hạng: %+d | Cao hơn: %s", res.diff, res.higher), true)
        end
        if TabTradeCalc._cards.resultLbl and res.a ~= nil and res.b ~= nil then
            TabTradeCalc._cards.resultLbl:SetValue(
                string.format(
                    "%s\nHệ: %s vs %s | Số kỹ năng: %d vs %d\nGiá Beli/Robux: %s (UNVERIFIED, không dùng để tính)\nLưu ý: Chỉ so hạng độ hiếm trong file, không phải giá thị trường.",
                    res.verdict,
                    tostring(res.a.Category),
                    tostring(res.b.Category),
                    #(res.a.Skills or {}),
                    #(res.b.Skills or {}),
                    tostring(res.a.BeliPrice)
                ),
                true
            )
        end
    end

    function TabTradeCalc.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local names = {}
        local fruits = HL.Data.Fruits or {}
        for i = 1, #fruits do
            names[#names + 1] = fruits[i].Name
        end
        if #names == 0 then
            names = { "Chưa có dữ liệu trái" }
        end
        local secOver = F.createSection({ parent = parent, title = "Ước lượng chênh lệch trao đổi theo hạng", tabId = "TRADE_CALC" })
        TabTradeCalc._cards.stats = F.createStatisticsCard({ parent = secOver.Container, title = "Kết quả chấm hạng", tabId = "TRADE_CALC" })
        F.createDropdown({
            parent = secOver.Container,
            title = "Trái A",
            tabId = "TRADE_CALC",
            options = names,
            default = TabTradeCalc._fruitA,
            callback = function(v)
                TabTradeCalc._fruitA = tostring(v or "")
                refreshTradeCalc()
            end,
        })
        F.createDropdown({
            parent = secOver.Container,
            title = "Trái B",
            tabId = "TRADE_CALC",
            options = names,
            default = TabTradeCalc._fruitB,
            callback = function(v)
                TabTradeCalc._fruitB = tostring(v or "")
                refreshTradeCalc()
            end,
        })
        TabTradeCalc._cards.resultLbl = F.createLabel({ parent = secOver.Container, text = "", colorRole = "Text", tabId = "TRADE_CALC" })
        TabTradeCalc._cards.stockLbl = F.createLabel({ parent = secOver.Container, text = "", colorRole = "Muted", tabId = "TRADE_CALC" })
        F.createButton({
            parent = secOver.Container,
            title = "Sao chép kết quả Trade Calc",
            tabId = "TRADE_CALC",
            accentRole = "Cyan",
            callback = function()
                local res = TabTradeCalc.score(TabTradeCalc._fruitA, TabTradeCalc._fruitB)
                local ok, msg = HL.Utility.copyToClipboard(res.verdict .. "\nLưu ý: Giá Beli/Robux UNVERIFIED, không dùng để tính.")
                HL.NotificationManager.push({
                    title = "Trade Calc",
                    message = ok and "Đã sao chép kết quả so hạng" or ("Chưa sao chép được: " .. tostring(msg)),
                    type = ok and "SUCCESS" or "WARN",
                })
            end,
        })
        refreshTradeCalc()
    end

    function TabTradeCalc.init()
        TabTradeCalc._status = "IMPLEMENTED"
        return true
    end
    function TabTradeCalc.stop()
        TabTradeCalc._status = "STOPPED"
        return true
    end
    function TabTradeCalc.destroy()
        TabTradeCalc._cards = {}
        TabTradeCalc._status = "DESTROYED"
        return true
    end
    function TabTradeCalc.getStatus()
        local res = TabTradeCalc.score(TabTradeCalc._fruitA, TabTradeCalc._fruitB)
        return {
            name = TabTradeCalc.Name,
            status = TabTradeCalc._status,
            fruitA = TabTradeCalc._fruitA,
            fruitB = TabTradeCalc._fruitB,
            diff = res.diff,
            higher = res.higher,
        }
    end

    HL.Tabs["TRADE_CALC"] = TabTradeCalc
    registerModule("TabTradeCalc", TabTradeCalc)
end

-- ============================================================================
-- TAB MỞ RỘNG 40: FRUIT BUILD (Thẻ build và sao chép combo kỹ năng đã chọn)
-- ============================================================================
do
    local TabFruitBuild = {
        Name = "TabFruitBuild",
        _selected = "Rocket",
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function findFruit(name)
        local fruits = HL.Data.Fruits or {}
        for i = 1, #fruits do
            if fruits[i].Name == name then
                return fruits[i]
            end
        end
        return fruits[1]
    end

    TabFruitBuild.findFruit = findFruit

    function TabFruitBuild.buildCardText(name)
        local f = findFruit(name)
        if f == nil then
            return "Chưa có dữ liệu trái."
        end
        local favs = HL.StateManager.get("FavoriteFruits") or {}
        local colls = HL.StateManager.get("CollectedFruits") or {}
        local lines = {}
        lines[#lines + 1] = string.format("HL TEAM Fruit Build Card: %s", tostring(f.Name))
        lines[#lines + 1] =
            string.format("Hiếm: %s | Hệ: %s | Trạng thái DB: %s", tostring(f.Rarity), tostring(f.Category), tostring(f.VerificationStatus))
        lines[#lines + 1] = "Kỹ năng theo thứ tự trong file:"
        local skills = f.Skills or {}
        for i = 1, #skills do
            lines[#lines + 1] = string.format("  %d. %s (phím %s)", i, tostring(skills[i]), tostring((f.SkillKeys or {})[i] or "?"))
        end
        lines[#lines + 1] = string.format("Giá Beli/Robux: %s", tostring(f.BeliPrice))
        lines[#lines + 1] =
            string.format("Yêu thích: %s | Đã sưu tầm: %s", favs[f.Name] == true and "Có" or "Không", colls[f.Name] == true and "Có" or "Chưa")
        return table.concat(lines, "\n")
    end

    local function refreshFruitBuild()
        local f = findFruit(TabFruitBuild._selected)
        if TabFruitBuild._cards.detailLbl and f ~= nil then
            TabFruitBuild._cards.detailLbl:SetValue(TabFruitBuild.buildCardText(TabFruitBuild._selected), true)
        end
        if TabFruitBuild._cards.stats and f ~= nil then
            TabFruitBuild._cards.stats:SetValue(
                string.format("%s (%s / %s) | %d kỹ năng", tostring(f.Name), tostring(f.Rarity), tostring(f.Category), #(f.Skills or {})),
                true
            )
        end
    end

    TabFruitBuild.refresh = refreshFruitBuild

    function TabFruitBuild.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local names = {}
        local fruits = HL.Data.Fruits or {}
        for i = 1, #fruits do
            names[#names + 1] = fruits[i].Name
        end
        if #names == 0 then
            names = { "Chưa có dữ liệu trái" }
        end
        local secOver = F.createSection({ parent = parent, title = "Build Card theo trái trong file", tabId = "FRUIT_BUILD" })
        TabFruitBuild._cards.stats = F.createStatisticsCard({ parent = secOver.Container, title = "Trái đang làm build", tabId = "FRUIT_BUILD" })
        F.createDropdown({
            parent = secOver.Container,
            title = "Chọn trái",
            tabId = "FRUIT_BUILD",
            options = names,
            default = TabFruitBuild._selected,
            callback = function(v)
                TabFruitBuild._selected = tostring(v or "")
                refreshFruitBuild()
            end,
        })
        TabFruitBuild._cards.detailLbl = F.createLabel({ parent = secOver.Container, text = "", colorRole = "Text", tabId = "FRUIT_BUILD" })
        F.createButton({
            parent = secOver.Container,
            title = "Sao chép Build Card",
            tabId = "FRUIT_BUILD",
            accentRole = "Cyan",
            callback = function()
                local text = TabFruitBuild.buildCardText(TabFruitBuild._selected)
                local ok, msg = HL.Utility.copyToClipboard(text)
                HL.NotificationManager.push({
                    title = "Fruit Build",
                    message = ok and "Đã sao chép build card" or ("Chưa sao chép được: " .. tostring(msg)),
                    type = ok and "SUCCESS" or "WARN",
                })
            end,
        })
        F.createButton({
            parent = secOver.Container,
            title = "Đổi trạng thái Yêu thích trái này",
            tabId = "FRUIT_BUILD",
            callback = function()
                local f = findFruit(TabFruitBuild._selected)
                if f ~= nil then
                    local favs = HL.TableHelper.deepCopy(HL.StateManager.get("FavoriteFruits") or {})
                    favs[f.Name] = not (favs[f.Name] == true)
                    HL.StateManager.set("FavoriteFruits", favs, "TabFruitBuild")
                    refreshFruitBuild()
                end
            end,
        })
        F.createButton({
            parent = secOver.Container,
            title = "Đổi trạng thái Đã sưu tầm trái này",
            tabId = "FRUIT_BUILD",
            callback = function()
                local f = findFruit(TabFruitBuild._selected)
                if f ~= nil then
                    local colls = HL.TableHelper.deepCopy(HL.StateManager.get("CollectedFruits") or {})
                    colls[f.Name] = not (colls[f.Name] == true)
                    HL.StateManager.set("CollectedFruits", colls, "TabFruitBuild")
                    refreshFruitBuild()
                end
            end,
        })
        refreshFruitBuild()
    end

    function TabFruitBuild.init()
        TabFruitBuild._status = "IMPLEMENTED"
        return true
    end
    function TabFruitBuild.stop()
        TabFruitBuild._status = "STOPPED"
        return true
    end
    function TabFruitBuild.destroy()
        TabFruitBuild._cards = {}
        TabFruitBuild._status = "DESTROYED"
        return true
    end
    function TabFruitBuild.getStatus()
        local f = findFruit(TabFruitBuild._selected)
        return { name = TabFruitBuild.Name, status = TabFruitBuild._status, fruit = TabFruitBuild._selected, skills = f ~= nil and #(f.Skills or {}) or 0 }
    end

    HL.Tabs["FRUIT_BUILD"] = TabFruitBuild
    registerModule("TabFruitBuild", TabFruitBuild)
end

-- ============================================================================
-- TAB MỞ RỘNG 40: COLLECTION (Bộ sưu tập liên tab và xuất JSON cục bộ)
-- ============================================================================
do
    local TabCollection = {
        Name = "TabCollection",
        _domain = "FavoriteFruits",
        _cards = {},
        _status = "NOT_STARTED",
    }

    local DOMAINS = { "FavoriteFruits", "CollectedFruits", "FavoriteFish", "CollectedFish", "FavoriteBosses", "FavoriteQuests" }

    function TabCollection.summary()
        local out = { counts = {}, lists = {} }
        for d = 1, #DOMAINS do
            local key = DOMAINS[d]
            local tbl = HL.StateManager.get(key)
            if type(tbl) ~= "table" then
                tbl = {}
            end
            local list = {}
            for name, v in pairs(tbl) do
                if v then
                    list[#list + 1] = tostring(name)
                end
            end
            table.sort(list)
            out.lists[key] = list
            out.counts[key] = #list
        end
        return out
    end

    local function refreshCollection()
        local sum = TabCollection.summary()
        if TabCollection._cards.stats then
            TabCollection._cards.stats:SetValue(
                string.format(
                    "Trái YT/ST: %d/%d | Cá YT/ST: %d/%d | Boss YT: %d | Quest YT: %d",
                    sum.counts.FavoriteFruits or 0,
                    sum.counts.CollectedFruits or 0,
                    sum.counts.FavoriteFish or 0,
                    sum.counts.CollectedFish or 0,
                    sum.counts.FavoriteBosses or 0,
                    sum.counts.FavoriteQuests or 0
                ),
                true
            )
        end
        local list = sum.lists[TabCollection._domain] or {}
        if TabCollection._cards.detailLbl then
            TabCollection._cards.detailLbl:SetValue(
                string.format("%s (%d): %s", TabCollection._domain, #list, #list > 0 and table.concat(list, ", ") or "Trống"),
                true
            )
        end
        if TabCollection._cards.itemDrop and TabCollection._cards.itemDrop.SetOptions then
            local opts = {}
            for i = 1, #list do
                opts[#opts + 1] = list[i]
            end
            if #opts == 0 then
                opts = { "(Trống)" }
            end
            TabCollection._cards.itemDrop.SetOptions(opts)
        end
    end

    TabCollection.refresh = refreshCollection

    function TabCollection.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local secOver = F.createSection({ parent = parent, title = "Bộ sưu tập trên toàn bộ tab", tabId = "COLLECTION" })
        TabCollection._cards.stats = F.createStatisticsCard({ parent = secOver.Container, title = "Tổng yêu thích / sưu tầm", tabId = "COLLECTION" })
        F.createDropdown({
            parent = secOver.Container,
            title = "Chọn danh sách",
            tabId = "COLLECTION",
            options = DOMAINS,
            default = TabCollection._domain,
            callback = function(v)
                TabCollection._domain = tostring(v or "FavoriteFruits")
                refreshCollection()
            end,
        })
        TabCollection._cards.detailLbl = F.createLabel({ parent = secOver.Container, text = "", colorRole = "Text", tabId = "COLLECTION" })
        TabCollection._cards.itemDrop = F.createDropdown({
            parent = secOver.Container,
            title = "Mục trong danh sách đã chọn",
            tabId = "COLLECTION",
            options = { "(Trống)" },
            default = "(Trống)",
        })
        F.createButton({
            parent = secOver.Container,
            title = "Xóa mục đã chọn khỏi danh sách",
            tabId = "COLLECTION",
            accentRole = "Error",
            callback = function()
                local handle = TabCollection._cards.itemDrop
                local name = handle ~= nil and handle.GetValue ~= nil and handle:GetValue() or nil
                if type(name) == "string" and name ~= "" and name ~= "(Trống)" then
                    local tbl = HL.TableHelper.deepCopy(HL.StateManager.get(TabCollection._domain) or {})
                    if tbl[name] ~= nil then
                        tbl[name] = nil
                        HL.StateManager.set(TabCollection._domain, tbl, "TabCollection")
                        HL.NotificationManager.push({ title = "Collection", message = "Đã xóa: " .. name, type = "INFO" })
                    end
                else
                    HL.NotificationManager.push({ title = "Collection", message = "Hãy chọn một mục thật trong danh sách", type = "WARN" })
                end
                refreshCollection()
            end,
        })
        F.createButton({
            parent = secOver.Container,
            title = "Sao chép toàn bộ bộ sưu tập (JSON)",
            tabId = "COLLECTION",
            accentRole = "Cyan",
            callback = function()
                local json, err = HL.ConfigManager.jsonEncode(TabCollection.summary())
                if json == nil then
                    HL.NotificationManager.push({ title = "Collection", message = "Lỗi mã hóa JSON: " .. tostring(err), type = "ERROR" })
                    return
                end
                local ok, msg = HL.Utility.copyToClipboard(json)
                HL.NotificationManager.push({
                    title = "Collection",
                    message = ok and ("Đã sao chép " .. tostring(#json) .. " ký tự") or ("Chưa sao chép được: " .. tostring(msg)),
                    type = ok and "SUCCESS" or "WARN",
                })
            end,
        })
        refreshCollection()
    end

    function TabCollection.init()
        TabCollection._status = "IMPLEMENTED"
        return true
    end
    function TabCollection.stop()
        TabCollection._status = "STOPPED"
        return true
    end
    function TabCollection.destroy()
        TabCollection._cards = {}
        TabCollection._status = "DESTROYED"
        return true
    end
    function TabCollection.getStatus()
        local sum = TabCollection.summary()
        local total = 0
        for d = 1, #DOMAINS do
            total = total + (sum.counts[DOMAINS[d]] or 0)
        end
        return { name = TabCollection.Name, status = TabCollection._status, domain = TabCollection._domain, total = total, counts = sum.counts }
    end

    HL.Tabs["COLLECTION"] = TabCollection
    registerModule("TabCollection", TabCollection)
end

-- ============================================================================
-- TAB MỞ RỘNG 40: BOSS TIMER (Bấm giờ phiên theo dõi Boss cục bộ)
-- ============================================================================
do
    local TabBossTimer = {
        Name = "TabBossTimer",
        _selected = "",
        _elapsed = 0,
        _active = false,
        _loop = nil,
        _history = {},
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function fmtElapsed(sec)
        local s = math.floor(tonumber(sec) or 0)
        return string.format("%02d:%02d", math.floor(s / 60), s % 60)
    end

    TabBossTimer.formatElapsed = fmtElapsed

    local function findBoss(name)
        local bosses = HL.Data.Bosses or {}
        for i = 1, #bosses do
            if bosses[i].Name == name then
                return bosses[i]
            end
        end
        return bosses[1]
    end

    TabBossTimer.findBoss = findBoss

    local function refreshBossTimer()
        local b = findBoss(TabBossTimer._selected)
        if TabBossTimer._cards.stats then
            TabBossTimer._cards.stats:SetValue(
                string.format(
                    "Mục tiêu: %s | Đã bấm: %s | Đang chạy: %s | Lịch sử: %d",
                    b ~= nil and tostring(b.Name) or "?",
                    fmtElapsed(TabBossTimer._elapsed),
                    TabBossTimer._active and "Có" or "Không",
                    #TabBossTimer._history
                ),
                true
            )
        end
        if TabBossTimer._cards.detailLbl and b ~= nil then
            TabBossTimer._cards.detailLbl:SetValue(
                string.format(
                    "Boss: %s (%s, Lv %s)\nĐịa điểm: %s\nPhần thưởng: %s | Vật rơi: %s\nHP: %s | Respawn: %s | Xuất hiện: %s",
                    tostring(b.Name),
                    tostring(b.Sea),
                    tostring(b.Level),
                    tostring(b.Location),
                    tostring(b.Reward),
                    tostring(b.Drops),
                    tostring(b.HP),
                    tostring(b.RespawnTime),
                    tostring(b.SpawnInfo)
                ),
                true
            )
        end
        if TabBossTimer._cards.historyLbl then
            TabBossTimer._cards.historyLbl:SetValue(
                #TabBossTimer._history > 0 and table.concat(TabBossTimer._history, "\n") or "Lịch sử phiên: Chưa có dữ liệu.",
                true
            )
        end
    end

    TabBossTimer.refresh = refreshBossTimer

    function TabBossTimer._tickOnce()
        if not TabBossTimer._active then
            return false
        end
        TabBossTimer._elapsed = TabBossTimer._elapsed + 1
        refreshBossTimer()
        return true
    end

    function TabBossTimer.startLocal()
        if TabBossTimer._active then
            return true
        end
        TabBossTimer._active = true
        if TabBossTimer._loop == nil then
            TabBossTimer._loop = HL.Utility.LoopManager.createLoop("BossTimerLoop", "TabBossTimer", 1.0, function()
                TabBossTimer._tickOnce()
            end)
        end
        TabBossTimer._loop:start()
        refreshBossTimer()
        return true
    end

    function TabBossTimer.stopLocal()
        if TabBossTimer._active and TabBossTimer._elapsed > 0 then
            local b = findBoss(TabBossTimer._selected)
            TabBossTimer._history[#TabBossTimer._history + 1] =
                string.format("[%s] %s - %s", HL.TimeHelper.formatClock(), b ~= nil and tostring(b.Name) or "?", fmtElapsed(TabBossTimer._elapsed))
            if #TabBossTimer._history > 20 then
                table.remove(TabBossTimer._history, 1)
            end
        end
        TabBossTimer._active = false
        if TabBossTimer._loop then
            TabBossTimer._loop:stop()
        end
        refreshBossTimer()
        return true
    end

    function TabBossTimer.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local names = {}
        local bosses = HL.Data.Bosses or {}
        for i = 1, #bosses do
            names[#names + 1] = bosses[i].Name
        end
        if #names == 0 then
            names = { "Chưa có dữ liệu Boss" }
        end
        TabBossTimer._selected = names[1]
        local secOver = F.createSection({ parent = parent, title = "Bấm giờ phiên săn Boss (Cục bộ)", tabId = "BOSS_TIMER" })
        TabBossTimer._cards.stats = F.createStatisticsCard({ parent = secOver.Container, title = "Thời gian phiên hiện tại", tabId = "BOSS_TIMER" })
        F.createDropdown({
            parent = secOver.Container,
            title = "Chọn Boss mục tiêu",
            tabId = "BOSS_TIMER",
            options = names,
            default = names[1],
            callback = function(v)
                TabBossTimer._selected = tostring(v or "")
                refreshBossTimer()
            end,
        })
        TabBossTimer._cards.detailLbl = F.createLabel({ parent = secOver.Container, text = "", colorRole = "Text", tabId = "BOSS_TIMER" })
        F.createToggle({
            parent = secOver.Container,
            title = "Bật bấm giờ phiên Boss cục bộ",
            tabId = "BOSS_TIMER",
            default = false,
            callback = function(on)
                if on then
                    TabBossTimer.startLocal()
                else
                    TabBossTimer.stopLocal()
                end
            end,
        })
        F.createButton({
            parent = secOver.Container,
            title = "Đặt lại bộ đếm (không dừng vòng lặp)",
            tabId = "BOSS_TIMER",
            callback = function()
                TabBossTimer._elapsed = 0
                refreshBossTimer()
            end,
        })
        local secHist = F.createSection({ parent = parent, title = "Lịch sử phiên BossTimer", tabId = "BOSS_TIMER" })
        TabBossTimer._cards.historyLbl =
            F.createLabel({ parent = secHist.Container, text = "Lịch sử phiên: Chưa có dữ liệu.", colorRole = "Muted", tabId = "BOSS_TIMER" })
        refreshBossTimer()
    end

    function TabBossTimer.init()
        TabBossTimer._status = "IMPLEMENTED"
        return true
    end
    function TabBossTimer.stop()
        TabBossTimer.stopLocal()
        TabBossTimer._status = "STOPPED"
        return true
    end
    function TabBossTimer.destroy()
        TabBossTimer.stop()
        if TabBossTimer._loop then
            TabBossTimer._loop:destroy()
            TabBossTimer._loop = nil
        end
        TabBossTimer._cards = {}
        TabBossTimer._history = {}
        TabBossTimer._elapsed = 0
        TabBossTimer._status = "DESTROYED"
        return true
    end
    function TabBossTimer.getStatus()
        return {
            name = TabBossTimer.Name,
            status = TabBossTimer._status,
            boss = TabBossTimer._selected,
            elapsed = TabBossTimer._elapsed,
            active = TabBossTimer._active,
            history = #TabBossTimer._history,
        }
    end

    HL.Tabs["BOSS_TIMER"] = TabBossTimer
    registerModule("TabBossTimer", TabBossTimer)
end

-- ============================================================================
-- TAB MỞ RỘNG 40: SEA BEAST (Mô phỏng luyện tập Sea Beast cục bộ)
-- ============================================================================
do
    local TabSeaBeast = {
        Name = "TabSeaBeast",
        _wave = 0,
        _clears = 0,
        _active = false,
        _loop = nil,
        _history = {},
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function findSeaBeast()
        local evts = HL.Data.SeaEvents or {}
        for i = 1, #evts do
            if evts[i].Name == "Sea Beast" then
                return evts[i]
            end
        end
        return evts[1]
    end

    TabSeaBeast.findSeaBeast = findSeaBeast

    local function refreshSeaBeast()
        local ev = findSeaBeast()
        if TabSeaBeast._cards.stats then
            TabSeaBeast._cards.stats:SetValue(
                string.format(
                    "Đợt: %d/5 | Hoàn thành: %d | Đang chạy: %s",
                    TabSeaBeast._wave,
                    TabSeaBeast._clears,
                    TabSeaBeast._active and "Có" or "Không"
                ),
                true
            )
        end
        if TabSeaBeast._cards.progress then
            TabSeaBeast._cards.progress:SetValue(HL.MathHelper.clamp(TabSeaBeast._wave / 5, 0, 1), true)
        end
        if TabSeaBeast._cards.detailLbl and ev ~= nil then
            TabSeaBeast._cards.detailLbl:SetValue(
                string.format(
                    "Sự kiện (dữ liệu trong file): %s (%s)\nYêu cầu: %s\nPhần thưởng mô tả: %s\nLưu ý: Tiến độ đợt là mô phỏng cục bộ, không phải dữ liệu Boss thật trong game.",
                    tostring(ev.Name),
                    tostring(ev.Sea),
                    tostring(ev.Req),
                    tostring(ev.Reward)
                ),
                true
            )
        end
        if TabSeaBeast._cards.historyLbl then
            TabSeaBeast._cards.historyLbl:SetValue(
                #TabSeaBeast._history > 0 and table.concat(TabSeaBeast._history, "\n") or "Lịch sử mô phỏng: Chưa có dữ liệu.",
                true
            )
        end
    end

    TabSeaBeast.refresh = refreshSeaBeast

    function TabSeaBeast._tickOnce()
        if not TabSeaBeast._active then
            return false
        end
        TabSeaBeast._wave = TabSeaBeast._wave + 1
        if TabSeaBeast._wave >= 5 then
            TabSeaBeast._clears = TabSeaBeast._clears + 1
            TabSeaBeast._history[#TabSeaBeast._history + 1] =
                string.format("[%s] Hoàn thành 5 đợt Sea Beast mô phỏng (#%d)", HL.TimeHelper.formatClock(), TabSeaBeast._clears)
            if #TabSeaBeast._history > 20 then
                table.remove(TabSeaBeast._history, 1)
            end
            TabSeaBeast._wave = 0
            TabSeaBeast._active = false
            if TabSeaBeast._loop then
                TabSeaBeast._loop:stop()
            end
        end
        refreshSeaBeast()
        return true
    end

    function TabSeaBeast.startLocal()
        if TabSeaBeast._active then
            return true
        end
        TabSeaBeast._wave = 0
        TabSeaBeast._active = true
        if TabSeaBeast._loop == nil then
            TabSeaBeast._loop = HL.Utility.LoopManager.createLoop("SeaBeastPracticeLoop", "TabSeaBeast", 1.0, function()
                TabSeaBeast._tickOnce()
            end)
        end
        TabSeaBeast._loop:start()
        refreshSeaBeast()
        return true
    end

    function TabSeaBeast.stopLocal()
        TabSeaBeast._active = false
        TabSeaBeast._wave = 0
        if TabSeaBeast._loop then
            TabSeaBeast._loop:stop()
        end
        refreshSeaBeast()
        return true
    end

    function TabSeaBeast.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local secOver = F.createSection({ parent = parent, title = "Mô phỏng Sea Beast cục bộ (5 đợt)", tabId = "SEA_BEAST" })
        TabSeaBeast._cards.stats = F.createStatisticsCard({ parent = secOver.Container, title = "Tiến độ mô phỏng", tabId = "SEA_BEAST" })
        TabSeaBeast._cards.progress =
            F.createProgressBar({ parent = secOver.Container, title = "Tiến độ đợt Sea Beast (5 đợt)", tabId = "SEA_BEAST", default = 0 })
        TabSeaBeast._cards.detailLbl = F.createLabel({ parent = secOver.Container, text = "", colorRole = "Text", tabId = "SEA_BEAST" })
        F.createToggle({
            parent = secOver.Container,
            title = "Bật mô phỏng Sea Beast cục bộ",
            tabId = "SEA_BEAST",
            default = false,
            callback = function(on)
                if on then
                    TabSeaBeast.startLocal()
                else
                    TabSeaBeast.stopLocal()
                end
            end,
        })
        local secHist = F.createSection({ parent = parent, title = "Lịch sử mô phỏng", tabId = "SEA_BEAST" })
        TabSeaBeast._cards.historyLbl =
            F.createLabel({ parent = secHist.Container, text = "Lịch sử mô phỏng: Chưa có dữ liệu.", colorRole = "Muted", tabId = "SEA_BEAST" })
        refreshSeaBeast()
    end

    function TabSeaBeast.init()
        TabSeaBeast._status = "IMPLEMENTED"
        return true
    end
    function TabSeaBeast.stop()
        TabSeaBeast.stopLocal()
        TabSeaBeast._status = "STOPPED"
        return true
    end
    function TabSeaBeast.destroy()
        TabSeaBeast.stop()
        if TabSeaBeast._loop then
            TabSeaBeast._loop:destroy()
            TabSeaBeast._loop = nil
        end
        TabSeaBeast._cards = {}
        TabSeaBeast._history = {}
        TabSeaBeast._wave = 0
        TabSeaBeast._clears = 0
        TabSeaBeast._status = "DESTROYED"
        return true
    end
    function TabSeaBeast.getStatus()
        return { name = TabSeaBeast.Name, status = TabSeaBeast._status, wave = TabSeaBeast._wave, clears = TabSeaBeast._clears, active = TabSeaBeast._active }
    end

    HL.Tabs["SEA_BEAST"] = TabSeaBeast
    registerModule("TabSeaBeast", TabSeaBeast)
end

-- ============================================================================
-- TAB MỞ RỘNG 40: PVP TRAIN (Luyện tập chuỗi combo cục bộ với mục tiêu số đòn)
-- ============================================================================
do
    local TabPvPTrain = {
        Name = "TabPvPTrain",
        _hits = 0,
        _combo = 0,
        _bestCombo = 0,
        _sessions = 0,
        _target = 20,
        _active = false,
        _loop = nil,
        _history = {},
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function refreshPvP()
        if TabPvPTrain._cards.stats then
            TabPvPTrain._cards.stats:SetValue(
                string.format(
                    "Đòn: %d/%d | Combo: %d | Best: %d | Hoàn thành: %d vòng",
                    TabPvPTrain._hits,
                    TabPvPTrain._target,
                    TabPvPTrain._combo,
                    TabPvPTrain._bestCombo,
                    TabPvPTrain._sessions
                ),
                true
            )
        end
        if TabPvPTrain._cards.progress then
            local ratio = TabPvPTrain._target > 0 and (TabPvPTrain._hits / TabPvPTrain._target) or 0
            TabPvPTrain._cards.progress:SetValue(HL.MathHelper.clamp(ratio, 0, 1), true)
        end
        if TabPvPTrain._cards.historyLbl then
            TabPvPTrain._cards.historyLbl:SetValue(
                #TabPvPTrain._history > 0 and table.concat(TabPvPTrain._history, "\n") or "Lịch sử luyện tập: Chưa có dữ liệu.",
                true
            )
        end
    end

    TabPvPTrain.refresh = refreshPvP

    function TabPvPTrain._tickOnce()
        if not TabPvPTrain._active then
            return false
        end
        TabPvPTrain._hits = TabPvPTrain._hits + 1
        TabPvPTrain._combo = TabPvPTrain._combo + 1
        if TabPvPTrain._combo > TabPvPTrain._bestCombo then
            TabPvPTrain._bestCombo = TabPvPTrain._combo
        end
        if TabPvPTrain._hits >= TabPvPTrain._target then
            TabPvPTrain._sessions = TabPvPTrain._sessions + 1
            TabPvPTrain._history[#TabPvPTrain._history + 1] = string.format(
                "[%s] Hoàn thành mục tiêu %d đòn (combo tốt nhất %d)",
                HL.TimeHelper.formatClock(),
                TabPvPTrain._target,
                TabPvPTrain._bestCombo
            )
            if #TabPvPTrain._history > 20 then
                table.remove(TabPvPTrain._history, 1)
            end
            TabPvPTrain._hits = 0
            TabPvPTrain._combo = 0
            TabPvPTrain._active = false
            if TabPvPTrain._loop then
                TabPvPTrain._loop:stop()
            end
        end
        refreshPvP()
        return true
    end

    function TabPvPTrain.startLocal()
        if TabPvPTrain._active then
            return true
        end
        TabPvPTrain._active = true
        if TabPvPTrain._loop == nil then
            TabPvPTrain._loop = HL.Utility.LoopManager.createLoop("PvPTrainLoop", "TabPvPTrain", 0.8, function()
                TabPvPTrain._tickOnce()
            end)
        end
        TabPvPTrain._loop:start()
        refreshPvP()
        return true
    end

    function TabPvPTrain.stopLocal()
        TabPvPTrain._active = false
        TabPvPTrain._combo = 0
        if TabPvPTrain._loop then
            TabPvPTrain._loop:stop()
        end
        refreshPvP()
        return true
    end

    function TabPvPTrain.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local secOver = F.createSection({ parent = parent, title = "Luyện tập combo PvP cục bộ", tabId = "PVP_TRAIN" })
        TabPvPTrain._cards.stats = F.createStatisticsCard({ parent = secOver.Container, title = "Tiến độ combo", tabId = "PVP_TRAIN" })
        TabPvPTrain._cards.progress =
            F.createProgressBar({ parent = secOver.Container, title = "Tiến độ tới mục tiêu đòn", tabId = "PVP_TRAIN", default = 0 })
        F.createSlider({
            parent = secOver.Container,
            title = "Mục tiêu số đòn mỗi vòng",
            tabId = "PVP_TRAIN",
            min = 5,
            max = 100,
            step = 5,
            default = 20,
            callback = function(v)
                TabPvPTrain._target = math.floor(tonumber(v) or 20)
                refreshPvP()
            end,
        })
        F.createToggle({
            parent = secOver.Container,
            title = "Bật luyện tập PvP cục bộ",
            tabId = "PVP_TRAIN",
            default = false,
            callback = function(on)
                if on then
                    TabPvPTrain.startLocal()
                else
                    TabPvPTrain.stopLocal()
                end
            end,
        })
        F.createButton({
            parent = secOver.Container,
            title = "Đặt lại combo hiện tại",
            tabId = "PVP_TRAIN",
            callback = function()
                TabPvPTrain._hits = 0
                TabPvPTrain._combo = 0
                refreshPvP()
            end,
        })
        local secHist = F.createSection({ parent = parent, title = "Lịch sử luyện tập", tabId = "PVP_TRAIN" })
        TabPvPTrain._cards.historyLbl =
            F.createLabel({ parent = secHist.Container, text = "Lịch sử luyện tập: Chưa có dữ liệu.", colorRole = "Muted", tabId = "PVP_TRAIN" })
        refreshPvP()
    end

    function TabPvPTrain.init()
        TabPvPTrain._status = "IMPLEMENTED"
        return true
    end
    function TabPvPTrain.stop()
        TabPvPTrain.stopLocal()
        TabPvPTrain._status = "STOPPED"
        return true
    end
    function TabPvPTrain.destroy()
        TabPvPTrain.stop()
        if TabPvPTrain._loop then
            TabPvPTrain._loop:destroy()
            TabPvPTrain._loop = nil
        end
        TabPvPTrain._cards = {}
        TabPvPTrain._history = {}
        TabPvPTrain._hits = 0
        TabPvPTrain._combo = 0
        TabPvPTrain._status = "DESTROYED"
        return true
    end
    function TabPvPTrain.getStatus()
        return {
            name = TabPvPTrain.Name,
            status = TabPvPTrain._status,
            hits = TabPvPTrain._hits,
            combo = TabPvPTrain._combo,
            bestCombo = TabPvPTrain._bestCombo,
            sessions = TabPvPTrain._sessions,
            target = TabPvPTrain._target,
            active = TabPvPTrain._active,
        }
    end

    HL.Tabs["PVP_TRAIN"] = TabPvPTrain
    registerModule("TabPvPTrain", TabPvPTrain)
end

-- ============================================================================
-- TAB MỞ RỘNG 40: AUTO PRACTICE (Điều phối các phiên luyện tập cục bộ sẵn có)
-- ============================================================================
do
    local TabAutoPractice = {
        Name = "TabAutoPractice",
        _active = false,
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function refreshAutoPractice()
        local counters = HL.StateManager.get("StatsCounters") or {}
        if TabAutoPractice._cards.stats then
            TabAutoPractice._cards.stats:SetValue(
                string.format(
                    "Farm: %s | Câu cá: %s | Raid: %s",
                    HL.StateManager.get("LocalFarmingActive") and "BẬT" or "Tắt",
                    HL.StateManager.get("LocalFishingActive") and "BẬT" or "Tắt",
                    HL.StateManager.get("LocalRaidSimActive") and "BẬT" or "Tắt"
                ),
                true
            )
        end
        if TabAutoPractice._cards.counterLbl then
            TabAutoPractice._cards.counterLbl:SetValue(
                string.format(
                    "Bộ đếm cục bộ: Farm %d | Cá %d | Raid hoàn thành %d",
                    tonumber(counters.PracticeKills) or 0,
                    tonumber(counters.PracticeFishCaught) or 0,
                    tonumber(counters.PracticeRaidsCleared) or 0
                ),
                true
            )
        end
    end

    TabAutoPractice.refresh = refreshAutoPractice

    function TabAutoPractice.startLocal()
        TabAutoPractice._active = true
        if HL.Tabs.FARM ~= nil and type(HL.Tabs.FARM.startPracticeSession) == "function" then
            HL.ErrorHandler.safeCall("TabAutoPractice", "StartFarm", function()
                HL.Tabs.FARM.startPracticeSession()
            end, "Orchestrate")
        end
        if HL.Tabs.FISHING ~= nil and type(HL.Tabs.FISHING.startPracticeFishing) == "function" then
            HL.ErrorHandler.safeCall("TabAutoPractice", "StartFishing", function()
                HL.Tabs.FISHING.startPracticeFishing()
            end, "Orchestrate")
        end
        if HL.Tabs.RAID ~= nil and type(HL.Tabs.RAID.startLocalSim) == "function" then
            HL.ErrorHandler.safeCall("TabAutoPractice", "StartRaid", function()
                HL.Tabs.RAID.startLocalSim()
            end, "Orchestrate")
        end
        refreshAutoPractice()
        return true
    end

    function TabAutoPractice.stopLocal()
        TabAutoPractice._active = false
        if HL.Tabs.FARM ~= nil and type(HL.Tabs.FARM.stopPracticeSession) == "function" then
            HL.ErrorHandler.safeCall("TabAutoPractice", "StopFarm", function()
                HL.Tabs.FARM.stopPracticeSession()
            end, "Orchestrate")
        end
        if HL.Tabs.FISHING ~= nil and type(HL.Tabs.FISHING.stopPracticeFishing) == "function" then
            HL.ErrorHandler.safeCall("TabAutoPractice", "StopFishing", function()
                HL.Tabs.FISHING.stopPracticeFishing()
            end, "Orchestrate")
        end
        if HL.Tabs.RAID ~= nil and type(HL.Tabs.RAID.stopLocalSim) == "function" then
            HL.ErrorHandler.safeCall("TabAutoPractice", "StopRaid", function()
                HL.Tabs.RAID.stopLocalSim()
            end, "Orchestrate")
        end
        refreshAutoPractice()
        return true
    end

    function TabAutoPractice.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local secOver =
            F.createSection({ parent = parent, title = "Điều phối luyện tập cục bộ (Farm + Câu cá + Raid)", tabId = "AUTO_PRACTICE" })
        TabAutoPractice._cards.stats = F.createStatisticsCard({ parent = secOver.Container, title = "Trạng thái các phiên con", tabId = "AUTO_PRACTICE" })
        TabAutoPractice._cards.counterLbl = F.createLabel({ parent = secOver.Container, text = "", colorRole = "Text", tabId = "AUTO_PRACTICE" })
        F.createToggle({
            parent = secOver.Container,
            title = "Bật điều phối luyện tập cục bộ",
            tabId = "AUTO_PRACTICE",
            default = false,
            callback = function(on)
                if on then
                    TabAutoPractice.startLocal()
                else
                    TabAutoPractice.stopLocal()
                end
            end,
        })
        F.createButton({
            parent = secOver.Container,
            title = "Làm mới bộ đếm",
            tabId = "AUTO_PRACTICE",
            accentRole = "Cyan",
            callback = refreshAutoPractice,
        })
        F.createLabel({
            parent = secOver.Container,
            text = "Chỉ khởi động và dừng các mô phỏng cục bộ sẵn có của HL TEAM. Không gửi lệnh tới trò chơi bên thứ ba.",
            colorRole = "Muted",
            tabId = "AUTO_PRACTICE",
        })
        refreshAutoPractice()
    end

    function TabAutoPractice.init()
        TabAutoPractice._status = "IMPLEMENTED"
        return true
    end
    function TabAutoPractice.stop()
        TabAutoPractice.stopLocal()
        TabAutoPractice._status = "STOPPED"
        return true
    end
    function TabAutoPractice.destroy()
        TabAutoPractice._cards = {}
        TabAutoPractice._status = "DESTROYED"
        return true
    end
    function TabAutoPractice.getStatus()
        return {
            name = TabAutoPractice.Name,
            status = TabAutoPractice._status,
            active = TabAutoPractice._active,
            farming = HL.StateManager.get("LocalFarmingActive") == true,
            fishing = HL.StateManager.get("LocalFishingActive") == true,
            raid = HL.StateManager.get("LocalRaidSimActive") == true,
        }
    end

    HL.Tabs["AUTO_PRACTICE"] = TabAutoPractice
    registerModule("TabAutoPractice", TabAutoPractice)
end

-- ============================================================================
-- TAB MỞ RỘNG 40: ENDGAME (Lộ trình mốc cuối game với danh sách kiểm tra cục bộ)
-- ============================================================================
do
    local TabEndgame = {
        Name = "TabEndgame",
        _selectedId = "",
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function extraRoot()
        local root = HL.StateManager.get("ExtraTabsConfig")
        if type(root) ~= "table" then
            root = {}
        end
        return HL.TableHelper.deepCopy(root)
    end

    function TabEndgame.milestones()
        local out = {}
        local quests = HL.Data.Quests or {}
        for i = 1, #quests do
            if quests[i].Category == "Progression" then
                out[#out + 1] = {
                    id = "quest:" .. tostring(quests[i].Name),
                    label = tostring(quests[i].Name),
                    detail = string.format(
                        "%s\nYêu cầu: %s\nPhần thưởng: %s",
                        tostring(quests[i].Name),
                        tostring(quests[i].Req),
                        tostring(quests[i].Reward)
                    ),
                }
            end
        end
        local raids = HL.Data.Raids or {}
        for i = 1, #raids do
            if raids[i].Name == "Dough Raid" or raids[i].Name == "Phoenix Raid" then
                out[#out + 1] = {
                    id = "raid:" .. tostring(raids[i].Name),
                    label = tostring(raids[i].Name),
                    detail = string.format(
                        "%s (%s)\nĐiều kiện: %s\nPhần thưởng: %s",
                        tostring(raids[i].Name),
                        tostring(raids[i].Type),
                        tostring(raids[i].Req),
                        tostring(raids[i].Reward)
                    ),
                }
            end
        end
        local evts = HL.Data.SeaEvents or {}
        for i = 1, #evts do
            if evts[i].Name == "Leviathan" or evts[i].Name == "Mirage Island" then
                out[#out + 1] = {
                    id = "sea:" .. tostring(evts[i].Name),
                    label = tostring(evts[i].Name),
                    detail = string.format(
                        "%s (%s)\nYêu cầu: %s\nPhần thưởng mô tả: %s",
                        tostring(evts[i].Name),
                        tostring(evts[i].Sea),
                        tostring(evts[i].Req),
                        tostring(evts[i].Reward)
                    ),
                }
            end
        end
        return out
    end

    function TabEndgame.progress()
        local root = extraRoot()
        local checks = type(root.EndgameChecks) == "table" and root.EndgameChecks or {}
        local ms = TabEndgame.milestones()
        local done = 0
        for i = 1, #ms do
            if checks[ms[i].id] == true then
                done = done + 1
            end
        end
        return done, #ms
    end

    function TabEndgame.toggleMilestone(id)
        local root = extraRoot()
        if type(root.EndgameChecks) ~= "table" then
            root.EndgameChecks = {}
        end
        local key = tostring(id or "")
        if key == "" then
            return nil
        end
        root.EndgameChecks[key] = not (root.EndgameChecks[key] == true)
        HL.StateManager.set("ExtraTabsConfig", root, "TabEndgame")
        return root.EndgameChecks[key]
    end

    local function refreshEndgame()
        local done, total = TabEndgame.progress()
        if TabEndgame._cards.stats then
            TabEndgame._cards.stats:SetValue(string.format("Tiến độ mốc: %d/%d", done, total), true)
        end
        if TabEndgame._cards.progress then
            TabEndgame._cards.progress:SetValue(total > 0 and HL.MathHelper.clamp(done / total, 0, 1) or 0, true)
        end
        local ms = TabEndgame.milestones()
        local sel = nil
        for i = 1, #ms do
            if ms[i].id == TabEndgame._selectedId then
                sel = ms[i]
            end
        end
        if sel == nil and #ms > 0 then
            sel = ms[1]
        end
        if TabEndgame._cards.detailLbl and sel ~= nil then
            local root = extraRoot()
            local checks = type(root.EndgameChecks) == "table" and root.EndgameChecks or {}
            TabEndgame._cards.detailLbl:SetValue(
                string.format("%s\nTrạng thái cục bộ: %s", sel.detail, checks[sel.id] == true and "Đã đánh dấu xong" or "Chưa đánh dấu"),
                true
            )
        end
    end

    TabEndgame.refresh = refreshEndgame

    function TabEndgame.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local ms = TabEndgame.milestones()
        local labels = {}
        local idByLabel = {}
        for i = 1, #ms do
            labels[#labels + 1] = ms[i].label
            idByLabel[ms[i].label] = ms[i].id
        end
        if #labels == 0 then
            labels = { "Chưa có mốc nào trong dữ liệu" }
        end
        if #ms > 0 then
            TabEndgame._selectedId = ms[1].id
        end
        local secOver = F.createSection({ parent = parent, title = "Lộ trình mốc cuối game (Dữ liệu trong file)", tabId = "ENDGAME" })
        TabEndgame._cards.stats = F.createStatisticsCard({ parent = secOver.Container, title = "Tiến độ danh sách kiểm tra", tabId = "ENDGAME" })
        TabEndgame._cards.progress = F.createProgressBar({ parent = secOver.Container, title = "Hoàn thành mốc", tabId = "ENDGAME", default = 0 })
        F.createDropdown({
            parent = secOver.Container,
            title = "Chọn mốc lộ trình",
            tabId = "ENDGAME",
            options = labels,
            default = labels[1],
            callback = function(v)
                TabEndgame._selectedId = idByLabel[tostring(v or "")] or TabEndgame._selectedId
                refreshEndgame()
            end,
        })
        TabEndgame._cards.detailLbl = F.createLabel({ parent = secOver.Container, text = "", colorRole = "Text", tabId = "ENDGAME" })
        F.createButton({
            parent = secOver.Container,
            title = "Đánh dấu xong / chưa xong mốc đã chọn (lưu cục bộ)",
            tabId = "ENDGAME",
            accentRole = "Success",
            callback = function()
                local now = TabEndgame.toggleMilestone(TabEndgame._selectedId)
                if now ~= nil then
                    refreshEndgame()
                    HL.NotificationManager.push({
                        title = "Endgame",
                        message = now and "Đã đánh dấu xong mốc" or "Đã bỏ đánh dấu mốc",
                        type = "INFO",
                    })
                end
            end,
        })
        refreshEndgame()
    end

    function TabEndgame.init()
        TabEndgame._status = "IMPLEMENTED"
        return true
    end
    function TabEndgame.stop()
        TabEndgame._status = "STOPPED"
        return true
    end
    function TabEndgame.destroy()
        TabEndgame._cards = {}
        TabEndgame._status = "DESTROYED"
        return true
    end
    function TabEndgame.getStatus()
        local done, total = TabEndgame.progress()
        return { name = TabEndgame.Name, status = TabEndgame._status, done = done, total = total, selected = TabEndgame._selectedId }
    end

    HL.Tabs["ENDGAME"] = TabEndgame
    registerModule("TabEndgame", TabEndgame)
end

-- ============================================================================
-- TAB MỞ RỘNG 40: CRAFT VIEW (Tra cứu yêu cầu nguyên liệu trong dữ liệu sẵn có)
-- ============================================================================
do
    local TabCraftView = {
        Name = "TabCraftView",
        _query = "",
        _cards = {},
        _status = "NOT_STARTED",
    }

    function TabCraftView.search(query)
        local q = HL.StringHelper.trim(tostring(query or ""))
        local lines = {}
        local nRods, nBosses = 0, 0
        local rods = HL.Data.FishingRods or {}
        for i = 1, #rods do
            local row = rods[i]
            local hay = tostring(row.Name or "") .. " " .. tostring(row.Req or "")
            if q == "" or HL.StringHelper.containsIgnoreCase(hay, q) then
                nRods = nRods + 1
                if #lines < 30 then
                    lines[#lines + 1] = string.format("[Cần câu] %s (%s): %s", tostring(row.Name), tostring(row.Rarity), tostring(row.Req))
                end
            end
        end
        local bosses = HL.Data.Bosses or {}
        for i = 1, #bosses do
            local row = bosses[i]
            local hay = tostring(row.Name or "") .. " " .. tostring(row.Drops or "")
            if q == "" or HL.StringHelper.containsIgnoreCase(hay, q) then
                nBosses = nBosses + 1
                if #lines < 30 then
                    lines[#lines + 1] = string.format("[Boss] %s rơi: %s (%s)", tostring(row.Name), tostring(row.Drops), tostring(row.Location))
                end
            end
        end
        return { rods = nRods, bosses = nBosses, lines = lines }
    end

    local function refreshCraftView()
        local res = TabCraftView.search(TabCraftView._query)
        if TabCraftView._cards.stats then
            TabCraftView._cards.stats:SetValue(
                string.format(
                    "Từ khóa: '%s' | Cần câu: %d | Boss: %d",
                    TabCraftView._query == "" and "(trống)" or TabCraftView._query,
                    res.rods,
                    res.bosses
                ),
                true
            )
        end
        if TabCraftView._cards.resultLbl then
            TabCraftView._cards.resultLbl:SetValue(
                #res.lines > 0 and table.concat(res.lines, "\n") or "Không tìm thấy yêu cầu nguyên liệu nào khớp.",
                true
            )
        end
    end

    TabCraftView.refresh = refreshCraftView

    function TabCraftView.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local secOver = F.createSection({ parent = parent, title = "Yêu cầu nguyên liệu trong dữ liệu (Chỉ hiển thị)", tabId = "CRAFT_VIEW" })
        TabCraftView._cards.stats = F.createStatisticsCard({ parent = secOver.Container, title = "Kết quả tra cứu", tabId = "CRAFT_VIEW" })
        F.createSearchBox({
            parent = secOver.Container,
            title = "Tìm nguyên liệu / vật rơi",
            tabId = "CRAFT_VIEW",
            placeholder = "Ví dụ: Wooden, Hallow, Saber...",
            callback = function(v)
                TabCraftView._query = HL.StringHelper.trim(tostring(v or ""))
                refreshCraftView()
            end,
        })
        TabCraftView._cards.resultLbl = F.createLabel({ parent = secOver.Container, text = "", colorRole = "Text", tabId = "CRAFT_VIEW" })
        F.createLabel({
            parent = secOver.Container,
            text = "Chỉ hiển thị chuỗi yêu cầu/vật rơi đã có trong file. Không suy diễn công thức chế tạo ngoài dữ liệu này.",
            colorRole = "Muted",
            tabId = "CRAFT_VIEW",
        })
        refreshCraftView()
    end

    function TabCraftView.init()
        TabCraftView._status = "IMPLEMENTED"
        return true
    end
    function TabCraftView.stop()
        TabCraftView._status = "STOPPED"
        return true
    end
    function TabCraftView.destroy()
        TabCraftView._cards = {}
        TabCraftView._status = "DESTROYED"
        return true
    end
    function TabCraftView.getStatus()
        local res = TabCraftView.search(TabCraftView._query)
        return { name = TabCraftView.Name, status = TabCraftView._status, query = TabCraftView._query, rods = res.rods, bosses = res.bosses }
    end

    HL.Tabs["CRAFT_VIEW"] = TabCraftView
    registerModule("TabCraftView", TabCraftView)
end

-- ============================================================================
-- TAB MỞ RỘNG 40: SECRETS (Tra cứu nhiệm vụ bí mật và câu đố trên toàn bộ dữ liệu)
-- ============================================================================
do
    local TabSecrets = {
        Name = "TabSecrets",
        _query = "",
        _cards = {},
        _status = "NOT_STARTED",
    }

    function TabSecrets.search(query)
        local q = HL.StringHelper.trim(tostring(query or ""))
        local lines = {}
        local nQ, nB, nR = 0, 0, 0
        local quests = HL.Data.Quests or {}
        for i = 1, #quests do
            local row = quests[i]
            local hay = table.concat({ tostring(row.Name or ""), tostring(row.Category or ""), tostring(row.Req or ""), tostring(row.Reward or "") }, " ")
            if q == "" or HL.StringHelper.containsIgnoreCase(hay, q) then
                nQ = nQ + 1
                if #lines < 30 then
                    lines[#lines + 1] = string.format("[Quest] %s (%s): %s", tostring(row.Name), tostring(row.Category), tostring(row.Req))
                end
            end
        end
        local bosses = HL.Data.Bosses or {}
        for i = 1, #bosses do
            local row = bosses[i]
            local hay = table.concat({ tostring(row.Name or ""), tostring(row.Drops or ""), tostring(row.SpawnInfo or "") }, " ")
            if q == "" or HL.StringHelper.containsIgnoreCase(hay, q) then
                nB = nB + 1
                if #lines < 30 then
                    lines[#lines + 1] = string.format("[Boss] %s: %s", tostring(row.Name), tostring(row.SpawnInfo))
                end
            end
        end
        local raids = HL.Data.Raids or {}
        for i = 1, #raids do
            local row = raids[i]
            local hay = table.concat({ tostring(row.Name or ""), tostring(row.Req or ""), tostring(row.Reward or "") }, " ")
            if q == "" or HL.StringHelper.containsIgnoreCase(hay, q) then
                nR = nR + 1
                if #lines < 30 then
                    lines[#lines + 1] = string.format("[Raid] %s: %s", tostring(row.Name), tostring(row.Req))
                end
            end
        end
        return { quests = nQ, bosses = nB, raids = nR, lines = lines }
    end

    local function refreshSecrets()
        local res = TabSecrets.search(TabSecrets._query)
        if TabSecrets._cards.stats then
            TabSecrets._cards.stats:SetValue(
                string.format(
                    "Từ khóa: '%s' | Quest: %d | Boss: %d | Raid: %d",
                    TabSecrets._query == "" and "(trống)" or TabSecrets._query,
                    res.quests,
                    res.bosses,
                    res.raids
                ),
                true
            )
        end
        if TabSecrets._cards.resultLbl then
            TabSecrets._cards.resultLbl:SetValue(#res.lines > 0 and table.concat(res.lines, "\n") or "Không tìm thấy mục bí mật nào khớp.", true)
        end
    end

    TabSecrets.refresh = refreshSecrets

    function TabSecrets.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local secOver = F.createSection({ parent = parent, title = "Nhiệm vụ bí mật, câu đố và mục tiêu ẩn (Trong file)", tabId = "SECRETS" })
        TabSecrets._cards.stats = F.createStatisticsCard({ parent = secOver.Container, title = "Kết quả tra cứu bí mật", tabId = "SECRETS" })
        F.createSearchBox({
            parent = secOver.Container,
            title = "Tìm bí mật theo từ khóa",
            tabId = "SECRETS",
            placeholder = "Ví dụ: Puzzle, Saber, Temple...",
            callback = function(v)
                TabSecrets._query = HL.StringHelper.trim(tostring(v or ""))
                refreshSecrets()
            end,
        })
        F.createButton({
            parent = secOver.Container,
            title = "Xem nhanh nhóm Puzzle",
            tabId = "SECRETS",
            accentRole = "Cyan",
            callback = function()
                TabSecrets._query = "Puzzle"
                refreshSecrets()
            end,
        })
        TabSecrets._cards.resultLbl = F.createLabel({ parent = secOver.Container, text = "", colorRole = "Text", tabId = "SECRETS" })
        refreshSecrets()
    end

    function TabSecrets.init()
        TabSecrets._status = "IMPLEMENTED"
        return true
    end
    function TabSecrets.stop()
        TabSecrets._status = "STOPPED"
        return true
    end
    function TabSecrets.destroy()
        TabSecrets._cards = {}
        TabSecrets._status = "DESTROYED"
        return true
    end
    function TabSecrets.getStatus()
        local res = TabSecrets.search(TabSecrets._query)
        return { name = TabSecrets.Name, status = TabSecrets._status, query = TabSecrets._query, quests = res.quests, bosses = res.bosses, raids = res.raids }
    end

    HL.Tabs["SECRETS"] = TabSecrets
    registerModule("TabSecrets", TabSecrets)
end

-- ============================================================================
-- TAB MỞ RỘNG 40: SOUND BOARD (Phát âm thanh cục bộ theo Asset ID người dùng nhập)
-- ============================================================================
do
    local TabSoundBoard = {
        Name = "TabSoundBoard",
        _soundId = "",
        _lastResult = "Chưa phát lần nào trong phiên này.",
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function refreshSoundBoard()
        if TabSoundBoard._cards.stats then
            TabSoundBoard._cards.stats:SetValue(
                string.format(
                    "Âm thanh UI: %s | Âm lượng: %s | Kết quả gần nhất: %s",
                    HL.StateManager.get("SoundEnabled", true) == true and "Bật" or "Tắt",
                    tostring(HL.StateManager.get("SoundVolume", 0.45)),
                    TabSoundBoard._lastResult
                ),
                true
            )
        end
    end

    TabSoundBoard.refresh = refreshSoundBoard

    function TabSoundBoard.playLocal()
        local idStr = HL.StringHelper.trim(tostring(TabSoundBoard._soundId or ""))
        if idStr == "" then
            TabSoundBoard._lastResult = "Chưa có Asset ID để phát."
            refreshSoundBoard()
            return false, "EMPTY_ID"
        end
        local ok, err = HL.Utility.playLocalSound(idStr)
        TabSoundBoard._lastResult = ok and "Đã gửi phát cục bộ." or ("Chưa phát được: " .. tostring(err))
        refreshSoundBoard()
        return ok, err
    end

    function TabSoundBoard.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local secOver = F.createSection({ parent = parent, title = "Âm thanh cục bộ do người dùng cung cấp Asset ID", tabId = "SOUND_BOARD" })
        TabSoundBoard._cards.stats = F.createStatisticsCard({ parent = secOver.Container, title = "Trạng thái âm thanh", tabId = "SOUND_BOARD" })
        TabSoundBoard._cards.idBox = F.createTextBox({
            parent = secOver.Container,
            title = "Asset ID âm thanh của bạn",
            tabId = "SOUND_BOARD",
            placeholder = "Dán rbxassetid hợp lệ của riêng bạn...",
            callback = function(v)
                TabSoundBoard._soundId = HL.StringHelper.trim(tostring(v or ""))
            end,
        })
        F.createToggle({
            parent = secOver.Container,
            title = "Bật Âm thanh Cục bộ UI",
            stateKey = "SoundEnabled",
            tabId = "SOUND_BOARD",
            default = true,
            callback = function()
                refreshSoundBoard()
            end,
        })
        F.createSlider({
            parent = secOver.Container,
            title = "Âm lượng Cục bộ",
            stateKey = "SoundVolume",
            tabId = "SOUND_BOARD",
            min = 0,
            max = 1,
            step = 0.05,
            default = 0.45,
            callback = function()
                refreshSoundBoard()
            end,
        })
        F.createButton({
            parent = secOver.Container,
            title = "Phát âm thanh cục bộ từ Asset ID đã nhập",
            tabId = "SOUND_BOARD",
            accentRole = "Cyan",
            callback = function()
                local handle = TabSoundBoard._cards.idBox
                if handle ~= nil and handle.GetValue ~= nil then
                    local hv = handle:GetValue()
                    if type(hv) == "string" and HL.StringHelper.trim(hv) ~= "" then
                        TabSoundBoard._soundId = hv
                    end
                end
                local ok, err = TabSoundBoard.playLocal()
                if ok then
                    HL.NotificationManager.push({ title = "Sound Board", message = "Đã gửi phát âm thanh cục bộ", type = "SUCCESS" })
                elseif err == "EMPTY_ID" then
                    HL.NotificationManager.push({ title = "Sound Board", message = "Hãy nhập Asset ID của bạn vào ô trên trước", type = "WARN" })
                else
                    HL.NotificationManager.push({ title = "Sound Board", message = "Chưa phát được: " .. tostring(err), type = "WARN" })
                end
            end,
        })
        F.createLabel({
            parent = secOver.Container,
            text = "Tab này không chứa sẵn Asset ID nào. Chỉ phát ID do người dùng tự nhập trong phiên này.",
            colorRole = "Muted",
            tabId = "SOUND_BOARD",
        })
        refreshSoundBoard()
    end

    function TabSoundBoard.init()
        TabSoundBoard._status = "IMPLEMENTED"
        return true
    end
    function TabSoundBoard.stop()
        TabSoundBoard._status = "STOPPED"
        return true
    end
    function TabSoundBoard.destroy()
        TabSoundBoard._cards = {}
        TabSoundBoard._status = "DESTROYED"
        return true
    end
    function TabSoundBoard.getStatus()
        return {
            name = TabSoundBoard.Name,
            status = TabSoundBoard._status,
            hasAssetId = HL.StringHelper.trim(tostring(TabSoundBoard._soundId or "")) ~= "",
            lastResult = TabSoundBoard._lastResult,
        }
    end

    HL.Tabs["SOUND_BOARD"] = TabSoundBoard
    registerModule("TabSoundBoard", TabSoundBoard)
end

-- ============================================================================
-- TAB MỞ RỘNG 40: LOG VIEWER (Xem và lọc nhật ký hệ thống theo cấp độ)
-- ============================================================================
do
    local TabLogViewer = {
        Name = "TabLogViewer",
        _level = "ALL",
        _cards = {},
        _status = "NOT_STARTED",
    }

    function TabLogViewer.filteredText(level)
        local lv = tostring(level or TabLogViewer._level)
        local entries = HL.Logger.getEntries(lv)
        local lines = {}
        for i = 1, #entries do
            local e = entries[i]
            lines[#lines + 1] = string.format("[%s][%s][%s] %s", tostring(e.timestamp), tostring(e.level), tostring(e.module), tostring(e.message))
        end
        return table.concat(lines, "\n"), #entries
    end

    local function refreshLogViewer()
        local counts = HL.Logger.getCounts()
        if TabLogViewer._cards.stats then
            TabLogViewer._cards.stats:SetValue(
                string.format(
                    "INFO: %d | WARN: %d | ERROR: %d | DEBUG: %d | Đã lưu: %d",
                    counts.INFO or 0,
                    counts.WARN or 0,
                    counts.ERROR or 0,
                    counts.DEBUG or 0,
                    counts.TotalStored or 0
                ),
                true
            )
        end
        if TabLogViewer._cards.resultLbl then
            local entries = HL.Logger.getEntries(TabLogViewer._level)
            local lines = {}
            local startIdx = math.max(1, #entries - 24)
            for i = startIdx, #entries do
                local e = entries[i]
                lines[#lines + 1] = string.format(
                    "[%s][%s] %s: %s",
                    tostring(e.timestamp),
                    tostring(e.level),
                    tostring(e.module),
                    HL.StringHelper.truncate(tostring(e.message), 100)
                )
            end
            TabLogViewer._cards.resultLbl:SetValue(#lines > 0 and table.concat(lines, "\n") or "Chưa có nhật ký ở cấp độ đã chọn.", true)
        end
    end

    TabLogViewer.refresh = refreshLogViewer

    function TabLogViewer.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local secOver = F.createSection({ parent = parent, title = "Nhật ký hệ thống HL TEAM", tabId = "LOG_VIEWER" })
        TabLogViewer._cards.stats = F.createStatisticsCard({ parent = secOver.Container, title = "Bộ đếm nhật ký", tabId = "LOG_VIEWER" })
        F.createDropdown({
            parent = secOver.Container,
            title = "Lọc theo cấp độ",
            tabId = "LOG_VIEWER",
            options = { "ALL", "INFO", "WARN", "ERROR", "DEBUG" },
            default = "ALL",
            callback = function(v)
                TabLogViewer._level = tostring(v or "ALL")
                refreshLogViewer()
            end,
        })
        TabLogViewer._cards.resultLbl = F.createLabel({ parent = secOver.Container, text = "", colorRole = "Text", tabId = "LOG_VIEWER" })
        F.createButton({
            parent = secOver.Container,
            title = "Sao chép nhật ký đã lọc",
            tabId = "LOG_VIEWER",
            accentRole = "Cyan",
            callback = function()
                local text, n = TabLogViewer.filteredText(TabLogViewer._level)
                local ok, msg = HL.Utility.copyToClipboard(text)
                HL.NotificationManager.push({
                    title = "Log Viewer",
                    message = ok and ("Đã sao chép " .. tostring(n) .. " dòng nhật ký") or ("Chưa sao chép được: " .. tostring(msg)),
                    type = ok and "SUCCESS" or "WARN",
                })
            end,
        })
        F.createButton({
            parent = secOver.Container,
            title = "Làm mới nhật ký",
            tabId = "LOG_VIEWER",
            callback = refreshLogViewer,
        })
        F.createButton({
            parent = secOver.Container,
            title = "Xóa toàn bộ nhật ký trong phiên",
            tabId = "LOG_VIEWER",
            accentRole = "Error",
            callback = function()
                HL.Logger.clearLogs()
                refreshLogViewer()
                HL.NotificationManager.push({ title = "Log Viewer", message = "Đã xóa nhật ký trong phiên", type = "INFO" })
            end,
        })
        refreshLogViewer()
    end

    function TabLogViewer.init()
        TabLogViewer._status = "IMPLEMENTED"
        return true
    end
    function TabLogViewer.stop()
        TabLogViewer._status = "STOPPED"
        return true
    end
    function TabLogViewer.destroy()
        TabLogViewer._cards = {}
        TabLogViewer._status = "DESTROYED"
        return true
    end
    function TabLogViewer.getStatus()
        local counts = HL.Logger.getCounts()
        return { name = TabLogViewer.Name, status = TabLogViewer._status, level = TabLogViewer._level, totalStored = counts.TotalStored or 0 }
    end

    HL.Tabs["LOG_VIEWER"] = TabLogViewer
    registerModule("TabLogViewer", TabLogViewer)
end

-- ============================================================================
-- TAB MỞ RỘNG 40: PROFILE (Hồ sơ cấu hình được đặt tên, lưu trong ExtraTabsConfig)
-- ============================================================================
do
    local TabProfile = {
        Name = "TabProfile",
        _profileName = "",
        _selected = "",
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function extraRootCopy()
        local root = HL.StateManager.get("ExtraTabsConfig")
        if type(root) ~= "table" then
            root = {}
        end
        return HL.TableHelper.deepCopy(root)
    end

    function TabProfile.listProfiles()
        local root = extraRootCopy()
        local profiles = type(root.Profiles) == "table" and root.Profiles or {}
        local names = {}
        for name, _ in pairs(profiles) do
            names[#names + 1] = tostring(name)
        end
        table.sort(names)
        return names
    end

    function TabProfile.saveProfile(name)
        local pname = HL.StringHelper.trim(tostring(name or ""))
        if pname == "" then
            return false, "EMPTY_NAME"
        end
        local json, err = HL.ConfigManager.export()
        if json == nil then
            return false, tostring(err)
        end
        local root = extraRootCopy()
        if type(root.Profiles) ~= "table" then
            root.Profiles = {}
        end
        root.Profiles[pname] = json
        HL.StateManager.set("ExtraTabsConfig", root, "TabProfile")
        TabProfile._selected = pname
        return true, nil
    end

    function TabProfile.loadProfile(name)
        local pname = HL.StringHelper.trim(tostring(name or ""))
        local root = extraRootCopy()
        local profiles = type(root.Profiles) == "table" and root.Profiles or {}
        local json = profiles[pname]
        if type(json) ~= "string" or json == "" then
            return false, "NOT_FOUND"
        end
        -- Giữ lại registry hồ sơ hiện tại: snapshot JSON được xuất trước khi thêm chính hồ sơ này,
        -- nên import trực tiếp sẽ ghi đè ExtraTabsConfig và làm mất danh sách hồ sơ.
        local savedProfiles = HL.TableHelper.deepCopy(profiles)
        local ok, err = HL.ConfigManager.import(json)
        if ok then
            local rootAfter = extraRootCopy()
            rootAfter.Profiles = savedProfiles
            HL.StateManager.set("ExtraTabsConfig", rootAfter, "TabProfile")
            TabProfile._selected = pname
        end
        return ok, err
    end

    function TabProfile.deleteProfile(name)
        local pname = HL.StringHelper.trim(tostring(name or ""))
        local root = extraRootCopy()
        if type(root.Profiles) ~= "table" then
            root.Profiles = {}
        end
        if root.Profiles[pname] == nil then
            return false, "NOT_FOUND"
        end
        root.Profiles[pname] = nil
        HL.StateManager.set("ExtraTabsConfig", root, "TabProfile")
        return true, nil
    end

    local function refreshProfile()
        local names = TabProfile.listProfiles()
        if TabProfile._cards.stats then
            TabProfile._cards.stats:SetValue(
                string.format("Số hồ sơ: %d | Đang chọn: %s", #names, TabProfile._selected == "" and "(chưa chọn)" or TabProfile._selected),
                true
            )
        end
        if TabProfile._cards.listLbl then
            TabProfile._cards.listLbl:SetValue(
                #names > 0 and table.concat(names, ", ") or "Chưa có hồ sơ nào. Hãy đặt tên và nhấn Lưu hồ sơ.",
                true
            )
        end
        if TabProfile._cards.nameDrop and TabProfile._cards.nameDrop.SetOptions then
            local opts = {}
            for i = 1, #names do
                opts[#opts + 1] = names[i]
            end
            if #opts == 0 then
                opts = { "(Trống)" }
            end
            TabProfile._cards.nameDrop.SetOptions(opts)
        end
    end

    TabProfile.refresh = refreshProfile

    function TabProfile.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local secOver = F.createSection({ parent = parent, title = "Hồ sơ cấu hình cục bộ (ExtraTabsConfig)", tabId = "PROFILE" })
        TabProfile._cards.stats = F.createStatisticsCard({ parent = secOver.Container, title = "Hồ sơ hiện có", tabId = "PROFILE" })
        TabProfile._cards.nameBox = F.createTextBox({
            parent = secOver.Container,
            title = "Tên hồ sơ mới",
            tabId = "PROFILE",
            placeholder = "Ví dụ: DiDong, PC, Test...",
            callback = function(v)
                TabProfile._profileName = HL.StringHelper.trim(tostring(v or ""))
            end,
        })
        TabProfile._cards.nameDrop = F.createDropdown({
            parent = secOver.Container,
            title = "Hồ sơ đã lưu",
            tabId = "PROFILE",
            options = { "(Trống)" },
            default = "(Trống)",
            callback = function(v)
                TabProfile._selected = tostring(v or "")
            end,
        })
        TabProfile._cards.listLbl = F.createLabel({ parent = secOver.Container, text = "", colorRole = "Muted", tabId = "PROFILE" })
        F.createButton({
            parent = secOver.Container,
            title = "Lưu hồ sơ với tên đã nhập",
            tabId = "PROFILE",
            accentRole = "Success",
            callback = function()
                local handle = TabProfile._cards.nameBox
                if handle ~= nil and handle.GetValue ~= nil then
                    local hv = handle:GetValue()
                    if type(hv) == "string" then
                        TabProfile._profileName = hv
                    end
                end
                local ok, err = TabProfile.saveProfile(TabProfile._profileName)
                if ok then
                    refreshProfile()
                    HL.NotificationManager.push({ title = "Profile", message = "Đã lưu hồ sơ: " .. TabProfile._selected, type = "SUCCESS" })
                elseif err == "EMPTY_NAME" then
                    HL.NotificationManager.push({ title = "Profile", message = "Hãy nhập tên hồ sơ vào ô trên", type = "WARN" })
                else
                    HL.NotificationManager.push({ title = "Profile", message = "Chưa lưu được hồ sơ: " .. tostring(err), type = "ERROR" })
                end
            end,
        })
        F.createButton({
            parent = secOver.Container,
            title = "Lưu nhanh hồ sơ OneClick",
            tabId = "PROFILE",
            accentRole = "Purple",
            callback = function()
                local ok, err = TabProfile.saveProfile("OneClick")
                if ok then
                    refreshProfile()
                    HL.NotificationManager.push({ title = "Profile", message = "Đã lưu nhanh hồ sơ OneClick", type = "SUCCESS" })
                else
                    HL.NotificationManager.push({ title = "Profile", message = "Chưa lưu được hồ sơ OneClick: " .. tostring(err), type = "ERROR" })
                end
            end,
        })
        F.createButton({
            parent = secOver.Container,
            title = "Nạp hồ sơ đã chọn",
            tabId = "PROFILE",
            accentRole = "Cyan",
            callback = function()
                local ok, err = TabProfile.loadProfile(TabProfile._selected)
                if ok then
                    refreshProfile()
                    HL.NotificationManager.push({ title = "Profile", message = "Đã nạp hồ sơ: " .. TabProfile._selected, type = "SUCCESS" })
                else
                    HL.NotificationManager.push({ title = "Profile", message = "Chưa nạp được hồ sơ: " .. tostring(err), type = "WARN" })
                end
            end,
        })
        F.createButton({
            parent = secOver.Container,
            title = "Xóa hồ sơ đã chọn",
            tabId = "PROFILE",
            accentRole = "Error",
            callback = function()
                local ok, err = TabProfile.deleteProfile(TabProfile._selected)
                refreshProfile()
                HL.NotificationManager.push({
                    title = "Profile",
                    message = ok and "Đã xóa hồ sơ đã chọn" or ("Chưa xóa được: " .. tostring(err)),
                    type = ok and "INFO" or "WARN",
                })
            end,
        })
        F.createLabel({
            parent = secOver.Container,
            text = "Hồ sơ lưu JSON cấu hình hiện tại bên trong ExtraTabsConfig. Nhấn Save Configuration ở SETTINGS để ghi ra file executor nếu môi trường hỗ trợ.",
            colorRole = "Muted",
            tabId = "PROFILE",
        })
        refreshProfile()
    end

    function TabProfile.init()
        TabProfile._status = "IMPLEMENTED"
        return true
    end
    function TabProfile.stop()
        TabProfile._status = "STOPPED"
        return true
    end
    function TabProfile.destroy()
        TabProfile._cards = {}
        TabProfile._status = "DESTROYED"
        return true
    end
    function TabProfile.getStatus()
        return { name = TabProfile.Name, status = TabProfile._status, selected = TabProfile._selected, profiles = #TabProfile.listProfiles() }
    end

    HL.Tabs["PROFILE"] = TabProfile
    registerModule("TabProfile", TabProfile)
end

-- ============================================================================
-- TAB MỞ RỘNG 40: DAILY PLAN (Kế hoạch phiên cục bộ với tiến độ lưu trong ExtraTabsConfig)
-- ============================================================================
do
    local TabDailyPlan = {
        Name = "TabDailyPlan",
        _selectedId = "plan:1",
        _cards = {},
        _status = "NOT_STARTED",
    }

    local ITEMS = {
        { id = "plan:1", label = "Tra Level Guide cho cấp hiện tại" },
        { id = "plan:2", label = "Chạy một phiên Farm hoặc Câu cá cục bộ" },
        { id = "plan:3", label = "Theo dõi một Boss bằng Boss Timer" },
        { id = "plan:4", label = "Kiểm tra Collection và lưu cấu hình trước khi thoát" },
    }

    function TabDailyPlan.items()
        return HL.TableHelper.deepCopy(ITEMS)
    end

    local function extraRootCopy()
        local root = HL.StateManager.get("ExtraTabsConfig")
        if type(root) ~= "table" then
            root = {}
        end
        return HL.TableHelper.deepCopy(root)
    end

    function TabDailyPlan.progress()
        local root = extraRootCopy()
        local checks = type(root.DailyChecks) == "table" and root.DailyChecks or {}
        local done = 0
        for i = 1, #ITEMS do
            if checks[ITEMS[i].id] == true then
                done = done + 1
            end
        end
        return done, #ITEMS
    end

    function TabDailyPlan.toggleItem(id)
        local key = tostring(id or "")
        if key == "" then
            return nil
        end
        local root = extraRootCopy()
        if type(root.DailyChecks) ~= "table" then
            root.DailyChecks = {}
        end
        root.DailyChecks[key] = not (root.DailyChecks[key] == true)
        HL.StateManager.set("ExtraTabsConfig", root, "TabDailyPlan")
        return root.DailyChecks[key]
    end

    local function refreshDailyPlan()
        local done, total = TabDailyPlan.progress()
        if TabDailyPlan._cards.stats then
            TabDailyPlan._cards.stats:SetValue(string.format("Hoàn thành kế hoạch: %d/%d", done, total), true)
        end
        if TabDailyPlan._cards.progress then
            TabDailyPlan._cards.progress:SetValue(total > 0 and HL.MathHelper.clamp(done / total, 0, 1) or 0, true)
        end
        local root = extraRootCopy()
        local checks = type(root.DailyChecks) == "table" and root.DailyChecks or {}
        if TabDailyPlan._cards.listLbl then
            local lines = {}
            for i = 1, #ITEMS do
                lines[#lines + 1] = string.format("%s %s", checks[ITEMS[i].id] == true and "[x]" or "[ ]", ITEMS[i].label)
            end
            TabDailyPlan._cards.listLbl:SetValue(table.concat(lines, "\n"), true)
        end
    end

    TabDailyPlan.refresh = refreshDailyPlan

    function TabDailyPlan.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local labels = {}
        local idByLabel = {}
        for i = 1, #ITEMS do
            labels[#labels + 1] = ITEMS[i].label
            idByLabel[ITEMS[i].label] = ITEMS[i].id
        end
        local secOver = F.createSection({ parent = parent, title = "Kế hoạch phiên cục bộ", tabId = "DAILY_PLAN" })
        TabDailyPlan._cards.stats = F.createStatisticsCard({ parent = secOver.Container, title = "Tiến độ kế hoạch", tabId = "DAILY_PLAN" })
        TabDailyPlan._cards.progress =
            F.createProgressBar({ parent = secOver.Container, title = "Hoàn thành mục tiêu phiên", tabId = "DAILY_PLAN", default = 0 })
        F.createDropdown({
            parent = secOver.Container,
            title = "Chọn mục kế hoạch",
            tabId = "DAILY_PLAN",
            options = labels,
            default = labels[1],
            callback = function(v)
                TabDailyPlan._selectedId = idByLabel[tostring(v or "")] or TabDailyPlan._selectedId
            end,
        })
        TabDailyPlan._cards.listLbl = F.createLabel({ parent = secOver.Container, text = "", colorRole = "Text", tabId = "DAILY_PLAN" })
        F.createButton({
            parent = secOver.Container,
            title = "Đánh dấu xong / chưa xong mục đã chọn (lưu cục bộ)",
            tabId = "DAILY_PLAN",
            accentRole = "Success",
            callback = function()
                local now = TabDailyPlan.toggleItem(TabDailyPlan._selectedId)
                if now ~= nil then
                    refreshDailyPlan()
                    HL.NotificationManager.push({
                        title = "Daily Plan",
                        message = now and "Đã đánh dấu xong mục kế hoạch" or "Đã bỏ đánh dấu mục kế hoạch",
                        type = "INFO",
                    })
                end
            end,
        })
        refreshDailyPlan()
    end

    function TabDailyPlan.init()
        TabDailyPlan._status = "IMPLEMENTED"
        return true
    end
    function TabDailyPlan.stop()
        TabDailyPlan._status = "STOPPED"
        return true
    end
    function TabDailyPlan.destroy()
        TabDailyPlan._cards = {}
        TabDailyPlan._status = "DESTROYED"
        return true
    end
    function TabDailyPlan.getStatus()
        local done, total = TabDailyPlan.progress()
        return { name = TabDailyPlan.Name, status = TabDailyPlan._status, done = done, total = total }
    end

    HL.Tabs["DAILY_PLAN"] = TabDailyPlan
    registerModule("TabDailyPlan", TabDailyPlan)
end

-- ============================================================================
-- TAB MỞ RỘNG 40: SESSION REPORT (Tạo báo cáo phiên tổng hợp để sao chép)
-- ============================================================================
do
    local TabSessionReport = {
        Name = "TabSessionReport",
        _cards = {},
        _status = "NOT_STARTED",
    }

    function TabSessionReport.buildReportData()
        local feat = { total = 0, active = 0 }
        if HL.FeatureRegistry ~= nil and type(HL.FeatureRegistry.getSummary) == "function" then
            feat = HL.FeatureRegistry.getSummary()
        end
        local guiStatus = HL.GUIController.getStatus()
        local endDone, endTotal = 0, 0
        if HL.Tabs.ENDGAME ~= nil and type(HL.Tabs.ENDGAME.progress) == "function" then
            endDone, endTotal = HL.Tabs.ENDGAME.progress()
        end
        local dailyDone, dailyTotal = 0, 0
        if HL.Tabs.DAILY_PLAN ~= nil and type(HL.Tabs.DAILY_PLAN.progress) == "function" then
            dailyDone, dailyTotal = HL.Tabs.DAILY_PLAN.progress()
        end
        return {
            Version = HL.Header.Version,
            Runtime = HL.Environment.Mode,
            Executor = HL.Environment.ExecutorName,
            ServerJobId = (HL.Utility.readPlayerSnapshot().JobId or "N/A"),
            ModuleCount = #HL.Order,
            TabCount = #HL.Constants.REQUIRED_TABS,
            GuiTabCount = guiStatus.tabCount or 0,
            Initialized = HL.Runtime.Initialized == true,
            SafeState = HL.Runtime.SafeState == true,
            StatsCounters = HL.TableHelper.deepCopy(HL.StateManager.get("StatsCounters") or {}),
            LoggerCounts = HL.Logger.getCounts(),
            FeaturesTotal = feat.total or 0,
            FeaturesActive = feat.active or 0,
            EndgameDone = endDone,
            EndgameTotal = endTotal,
            DailyDone = dailyDone,
            DailyTotal = dailyTotal,
        }
    end

    function TabSessionReport.buildReportText()
        local d = TabSessionReport.buildReportData()
        local c = d.StatsCounters or {}
        return string.format(
            "HL TEAM Session Report v%s\nRuntime: %s (%s)\nServer JobId: %s\nModules: %d | Tabs: %d (GUI mounted: %d)\nInitialized: %s | SafeState: %s\nFeatures active: %d/%d\nCounters: Farm %d | Fish %d | Raid %d | Dummy %d\nEndgame: %d/%d | DailyPlan: %d/%d",
            tostring(d.Version),
            tostring(d.Runtime),
            tostring(d.Executor),
            tostring(d.ServerJobId or "N/A"),
            d.ModuleCount,
            d.TabCount,
            d.GuiTabCount,
            tostring(d.Initialized),
            tostring(d.SafeState),
            d.FeaturesActive,
            d.FeaturesTotal,
            tonumber(c.PracticeKills) or 0,
            tonumber(c.PracticeFishCaught) or 0,
            tonumber(c.PracticeRaidsCleared) or 0,
            tonumber(c.DummyHits) or 0,
            d.EndgameDone,
            d.EndgameTotal,
            d.DailyDone,
            d.DailyTotal
        )
    end

    function TabSessionReport.buildWebhookPayload()
        if HL.WebhookManager ~= nil then
            local extra = TabSessionReport.buildReportData()
            extra.content = TabSessionReport.buildReportText()
            local json, err = HL.WebhookManager.buildJson("session", extra)
            if json ~= nil then
                return json, nil
            end
            HL.Logger.WARN("TabSessionReport", "WebhookManager lỗi, quay về payload cũ: " .. tostring(err))
        end
        local payload = {
            title = "HL TEAM Session Report",
            content = TabSessionReport.buildReportText(),
            data = TabSessionReport.buildReportData(),
        }
        return HL.ConfigManager.jsonEncode(payload)
    end

    local function refreshSessionReport()
        if TabSessionReport._cards.previewLbl then
            TabSessionReport._cards.previewLbl:SetValue(TabSessionReport.buildReportText(), true)
        end
    end

    TabSessionReport.refresh = refreshSessionReport

    function TabSessionReport.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local secOver = F.createSection({ parent = parent, title = "Báo cáo phiên tổng hợp", tabId = "SESSION_REPORT" })
        TabSessionReport._cards.previewLbl = F.createLabel({ parent = secOver.Container, text = "", colorRole = "Text", tabId = "SESSION_REPORT" })
        F.createButton({
            parent = secOver.Container,
            title = "Sao chép báo cáo dạng chữ",
            tabId = "SESSION_REPORT",
            accentRole = "Cyan",
            callback = function()
                local text = TabSessionReport.buildReportText()
                local ok, msg = HL.Utility.copyToClipboard(text)
                HL.NotificationManager.push({
                    title = "Session Report",
                    message = ok and "Đã sao chép báo cáo dạng chữ" or ("Chưa sao chép được: " .. tostring(msg)),
                    type = ok and "SUCCESS" or "WARN",
                })
            end,
        })
        F.createButton({
            parent = secOver.Container,
            title = "Sao chép báo cáo dạng JSON",
            tabId = "SESSION_REPORT",
            callback = function()
                local json, err = HL.ConfigManager.jsonEncode(TabSessionReport.buildReportData())
                if json == nil then
                    HL.NotificationManager.push({ title = "Session Report", message = "Lỗi mã hóa JSON: " .. tostring(err), type = "ERROR" })
                    return
                end
                local ok, msg = HL.Utility.copyToClipboard(json)
                HL.NotificationManager.push({
                    title = "Session Report",
                    message = ok and ("Đã sao chép JSON (" .. tostring(#json) .. " ký tự)") or ("Chưa sao chép được: " .. tostring(msg)),
                    type = ok and "SUCCESS" or "WARN",
                })
            end,
        })
        F.createButton({
            parent = secOver.Container,
            title = "Sao chép payload Webhook (JSON, chưa gửi)",
            tabId = "SESSION_REPORT",
            accentRole = "Purple",
            callback = function()
                local json, err = TabSessionReport.buildWebhookPayload()
                if json == nil then
                    HL.NotificationManager.push({ title = "Session Report", message = "Lỗi tạo payload: " .. tostring(err), type = "ERROR" })
                    return
                end
                local ok, msg = HL.Utility.copyToClipboard(json)
                HL.NotificationManager.push({
                    title = "Session Report",
                    message = ok and ("Đã sao chép payload (" .. tostring(#json) .. " ký tự, chưa gửi đi đâu)")
                        or ("Chưa sao chép được: " .. tostring(msg)),
                    type = ok and "SUCCESS" or "WARN",
                })
            end,
        })
        F.createDropdown({
            parent = secOver.Container,
            title = "Template Webhook (chỉ tạo cục bộ, không gửi)",
            tabId = "SESSION_REPORT",
            options = { "session", "database", "fruit_scan", "sea_scan", "custom" },
            default = "session",
            callback = function(v)
                TabSessionReport._cards.webhookTemplate = v
                local json, err = HL.WebhookManager.buildJson(v)
                if json ~= nil and TabSessionReport._cards.webhookPreviewLbl then
                    TabSessionReport._cards.webhookPreviewLbl:SetValue(
                        "Preview (" .. tostring(#json) .. " bytes, đã redaction):\n" .. HL.WebhookManager.preview(json),
                        true
                    )
                elseif TabSessionReport._cards.webhookPreviewLbl then
                    TabSessionReport._cards.webhookPreviewLbl:SetValue("Lỗi tạo payload: " .. tostring(err), true)
                end
                if TabSessionReport._cards.webhookHistLbl then
                    local lines = {}
                    local hist = HL.WebhookManager.getHistory()
                    for i = 1, #hist do
                        lines[#lines + 1] = string.format("[%s] %s (%d bytes)", hist[i].at, hist[i].template, hist[i].bytes)
                    end
                    TabSessionReport._cards.webhookHistLbl:SetValue(#lines > 0 and table.concat(lines, "\n") or "Lịch sử payload: chưa có.", true)
                end
            end,
        })
        TabSessionReport._cards.webhookPreviewLbl = F.createLabel({
            parent = secOver.Container,
            text = "Preview payload sẽ hiện khi chọn template. Chưa gửi đi đâu.",
            colorRole = "Muted",
            tabId = "SESSION_REPORT",
        })
        TabSessionReport._cards.webhookHistLbl =
            F.createLabel({ parent = secOver.Container, text = "Lịch sử payload: chưa có.", colorRole = "Muted", tabId = "SESSION_REPORT" })
        F.createButton({ parent = secOver.Container, title = "Làm mới báo cáo", tabId = "SESSION_REPORT", callback = refreshSessionReport })
        refreshSessionReport()
    end

    function TabSessionReport.init()
        TabSessionReport._status = "IMPLEMENTED"
        return true
    end
    function TabSessionReport.stop()
        TabSessionReport._status = "STOPPED"
        return true
    end
    function TabSessionReport.destroy()
        TabSessionReport._cards = {}
        TabSessionReport._status = "DESTROYED"
        return true
    end
    function TabSessionReport.getStatus()
        local d = TabSessionReport.buildReportData()
        return { name = TabSessionReport.Name, status = TabSessionReport._status, modules = d.ModuleCount, tabs = d.TabCount, guiTabs = d.GuiTabCount }
    end

    HL.Tabs["SESSION_REPORT"] = TabSessionReport
    registerModule("TabSessionReport", TabSessionReport)
end

-- ============================================================================
-- TAB MỞ RỘNG 40: HELP GUIDE (Trợ giúp tra cứu theo chủ đề trong file)
-- ============================================================================
do
    local TabHelpGuide = {
        Name = "TabHelpGuide",
        _query = "",
        _selected = "",
        _cards = {},
        _status = "NOT_STARTED",
    }

    function TabHelpGuide.topics()
        return {
            {
                Title = "Bắt đầu nhanh",
                Body = "Nạp trực tiếp file này trong LocalScript hợp lệ thì HL.Init.run() tự khởi chạy. Muốn nạp dạng thư viện để tự điều khiển, đặt _G.__HL_NO_AUTORUN = true trước khi nạp rồi gọi HL.Init.run({ skipIntro = true }) khi cần.",
            },
            {
                Title = "Ẩn hiện giao diện và dừng khẩn cấp",
                Body = "Phím ẩn/hiện UI mặc định là RightShift, phím Panic mặc định là End; cả hai đổi được ở tab SETTINGS. Nút PANIC trong tab DEBUG dừng vòng lặp, hủy giao diện và khôi phục thông số cục bộ.",
            },
            {
                Title = "Lưu cấu hình",
                Body = string.format(
                    "Dùng các nút Save/Load/Export/Import trong tab SETTINGS hoặc tab PROFILE để lưu hồ sơ được đặt tên. Tên file cấu hình mặc định: %s.",
                    tostring(HL.Config.FileName)
                ),
            },
            {
                Title = "Tìm kiếm toàn cục",
                Body = "Ô tìm kiếm trên thanh giao diện tìm các nút điều khiển theo tiêu đề và chuyển tới tab chứa chúng. Mỗi tab dữ liệu cũng có ô tìm riêng theo tên mục trong file.",
            },
            {
                Title = "Dữ liệu chưa xác minh",
                Body = "Các mục được đánh dấu UNVERIFIED trong file (ví dụ giá Beli/Robux, HP Boss, thời gian respawn) là dữ liệu chưa có nguồn ổn định để khẳng định. File cố ý không bịa các số này.",
            },
            {
                Title = "Môi trường chưa kiểm thử",
                Body = "Trong Linux/Termux không có Roblox Client hay executor thật, nên giao diện chỉ được kiểm thử bằng Lua CLI và mô phỏng Instance trong file. Chưa tuyên bố tương thích với executor cụ thể nào khi chưa chạy thử trên đó.",
            },
        }
    end

    function TabHelpGuide.search(query)
        local q = HL.StringHelper.trim(tostring(query or ""))
        local topics = TabHelpGuide.topics()
        local out = {}
        for i = 1, #topics do
            local hay = tostring(topics[i].Title) .. " " .. tostring(topics[i].Body)
            if q == "" or HL.StringHelper.containsIgnoreCase(hay, q) then
                out[#out + 1] = topics[i]
            end
        end
        return out
    end

    local function refreshHelpGuide()
        local res = TabHelpGuide.search(TabHelpGuide._query)
        if TabHelpGuide._cards.stats then
            TabHelpGuide._cards.stats:SetValue(
                string.format(
                    "Từ khóa: '%s' | Chủ đề khớp: %d/%d",
                    TabHelpGuide._query == "" and "(trống)" or TabHelpGuide._query,
                    #res,
                    #TabHelpGuide.topics()
                ),
                true
            )
        end
        local sel = nil
        for i = 1, #res do
            if res[i].Title == TabHelpGuide._selected then
                sel = res[i]
            end
        end
        if sel == nil and #res > 0 then
            sel = res[1]
        end
        if TabHelpGuide._cards.detailLbl then
            if sel ~= nil then
                TabHelpGuide._cards.detailLbl:SetValue(string.format("%s\n%s", tostring(sel.Title), tostring(sel.Body)), true)
            else
                TabHelpGuide._cards.detailLbl:SetValue("Không có chủ đề nào khớp từ khóa.", true)
            end
        end
        if TabHelpGuide._cards.topicDrop and TabHelpGuide._cards.topicDrop.SetOptions then
            local opts = {}
            for i = 1, #res do
                opts[#opts + 1] = res[i].Title
            end
            if #opts == 0 then
                opts = { "(Không có chủ đề)" }
            end
            TabHelpGuide._cards.topicDrop.SetOptions(opts)
        end
    end

    TabHelpGuide.refresh = refreshHelpGuide

    function TabHelpGuide.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local secOver = F.createSection({ parent = parent, title = "Hướng dẫn sử dụng HL TEAM", tabId = "HELP_GUIDE" })
        TabHelpGuide._cards.stats = F.createStatisticsCard({ parent = secOver.Container, title = "Chủ đề trợ giúp", tabId = "HELP_GUIDE" })
        F.createSearchBox({
            parent = secOver.Container,
            title = "Tìm chủ đề trợ giúp",
            tabId = "HELP_GUIDE",
            placeholder = "Ví dụ: cấu hình, PANIC, UNVERIFIED...",
            callback = function(v)
                TabHelpGuide._query = HL.StringHelper.trim(tostring(v or ""))
                refreshHelpGuide()
            end,
        })
        TabHelpGuide._cards.topicDrop = F.createDropdown({
            parent = secOver.Container,
            title = "Chọn chủ đề",
            tabId = "HELP_GUIDE",
            options = { "Bắt đầu nhanh" },
            default = "Bắt đầu nhanh",
            callback = function(v)
                TabHelpGuide._selected = tostring(v or "")
                refreshHelpGuide()
            end,
        })
        TabHelpGuide._cards.detailLbl = F.createLabel({ parent = secOver.Container, text = "", colorRole = "Text", tabId = "HELP_GUIDE" })
        refreshHelpGuide()
    end

    function TabHelpGuide.init()
        TabHelpGuide._status = "IMPLEMENTED"
        return true
    end
    function TabHelpGuide.stop()
        TabHelpGuide._status = "STOPPED"
        return true
    end
    function TabHelpGuide.destroy()
        TabHelpGuide._cards = {}
        TabHelpGuide._status = "DESTROYED"
        return true
    end
    function TabHelpGuide.getStatus()
        return {
            name = TabHelpGuide.Name,
            status = TabHelpGuide._status,
            query = TabHelpGuide._query,
            matched = #TabHelpGuide.search(TabHelpGuide._query),
            total = #TabHelpGuide.topics(),
        }
    end

    HL.Tabs["HELP_GUIDE"] = TabHelpGuide
    registerModule("TabHelpGuide", TabHelpGuide)
end

-- ============================================================================
-- TAB MỞ RỘNG 40: RAID GUIDE (Tra cứu chi tiết Raid và sao chép hướng dẫn đã chọn)
-- ============================================================================
do
    local TabRaidGuide = {
        Name = "TabRaidGuide",
        _selected = "",
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function findRaid(name)
        local raids = HL.Data.Raids or {}
        for i = 1, #raids do
            if raids[i].Name == name then
                return raids[i]
            end
        end
        return raids[1]
    end

    TabRaidGuide.findRaid = findRaid

    function TabRaidGuide.detailText(name)
        local r = findRaid(name)
        if r == nil then
            return "Chưa có dữ liệu Raid."
        end
        return string.format(
            "Raid: %s (%s)\nĐiều kiện: %s\nPhần thưởng: %s\nXác minh: %s",
            tostring(r.Name),
            tostring(r.Type),
            tostring(r.Req),
            tostring(r.Reward),
            tostring(r.Status)
        )
    end

    local function refreshRaidGuide()
        local r = findRaid(TabRaidGuide._selected)
        if TabRaidGuide._cards.stats and r ~= nil then
            TabRaidGuide._cards.stats:SetValue(
                string.format("Đang chọn: %s (%s) | Tổng Raid trong file: %d", tostring(r.Name), tostring(r.Type), #(HL.Data.Raids or {})),
                true
            )
        end
        if TabRaidGuide._cards.detailLbl then
            TabRaidGuide._cards.detailLbl:SetValue(TabRaidGuide.detailText(TabRaidGuide._selected), true)
        end
    end

    TabRaidGuide.refresh = refreshRaidGuide

    function TabRaidGuide.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local names = {}
        local raids = HL.Data.Raids or {}
        for i = 1, #raids do
            names[#names + 1] = raids[i].Name
        end
        if #names == 0 then
            names = { "Chưa có dữ liệu Raid" }
        end
        TabRaidGuide._selected = names[1]
        local secOver = F.createSection({ parent = parent, title = "Hướng dẫn Raid (Dữ liệu trong file)", tabId = "RAID_GUIDE" })
        TabRaidGuide._cards.stats = F.createStatisticsCard({ parent = secOver.Container, title = "Raid đang xem", tabId = "RAID_GUIDE" })
        F.createDropdown({
            parent = secOver.Container,
            title = "Chọn Raid",
            tabId = "RAID_GUIDE",
            options = names,
            default = names[1],
            callback = function(v)
                TabRaidGuide._selected = tostring(v or "")
                refreshRaidGuide()
            end,
        })
        TabRaidGuide._cards.detailLbl = F.createLabel({ parent = secOver.Container, text = "", colorRole = "Text", tabId = "RAID_GUIDE" })
        F.createButton({
            parent = secOver.Container,
            title = "Sao chép hướng dẫn Raid đã chọn",
            tabId = "RAID_GUIDE",
            accentRole = "Cyan",
            callback = function()
                local text = TabRaidGuide.detailText(TabRaidGuide._selected)
                local ok, msg = HL.Utility.copyToClipboard(text)
                HL.NotificationManager.push({
                    title = "Raid Guide",
                    message = ok and "Đã sao chép hướng dẫn Raid" or ("Chưa sao chép được: " .. tostring(msg)),
                    type = ok and "SUCCESS" or "WARN",
                })
            end,
        })
        F.createLabel({
            parent = secOver.Container,
            text = "Muốn luyện tập mô phỏng đợt Raid, hãy dùng tab RAID. Tab này chỉ tra cứu và sao chép chi tiết.",
            colorRole = "Muted",
            tabId = "RAID_GUIDE",
        })
        refreshRaidGuide()
    end

    function TabRaidGuide.init()
        TabRaidGuide._status = "IMPLEMENTED"
        return true
    end
    function TabRaidGuide.stop()
        TabRaidGuide._status = "STOPPED"
        return true
    end
    function TabRaidGuide.destroy()
        TabRaidGuide._cards = {}
        TabRaidGuide._status = "DESTROYED"
        return true
    end
    function TabRaidGuide.getStatus()
        local r = findRaid(TabRaidGuide._selected)
        return {
            name = TabRaidGuide.Name,
            status = TabRaidGuide._status,
            raid = TabRaidGuide._selected,
            type = r ~= nil and r.Type or "?",
            total = #(HL.Data.Raids or {}),
        }
    end

    HL.Tabs["RAID_GUIDE"] = TabRaidGuide
    registerModule("TabRaidGuide", TabRaidGuide)
end

-- ============================================================================
-- TAB MỞ RỘNG 40: FISH GUIDE (Tra cứu Cá và Cần câu, đánh dấu yêu thích cục bộ)
-- ============================================================================
do
    local TabFishGuide = {
        Name = "TabFishGuide",
        _fish = "",
        _rod = "",
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function findFish(name)
        local fish = HL.Data.Fish or {}
        for i = 1, #fish do
            if fish[i].Name == name then
                return fish[i]
            end
        end
        return fish[1]
    end

    local function findRod(name)
        local rods = HL.Data.FishingRods or {}
        for i = 1, #rods do
            if rods[i].Name == name then
                return rods[i]
            end
        end
        return rods[1]
    end

    TabFishGuide.findFish = findFish
    TabFishGuide.findRod = findRod

    local function refreshFishGuide()
        local f = findFish(TabFishGuide._fish)
        local r = findRod(TabFishGuide._rod)
        local favs = HL.StateManager.get("FavoriteFish") or {}
        if TabFishGuide._cards.stats and f ~= nil then
            TabFishGuide._cards.stats:SetValue(
                string.format("Cá: %s (%s) | Yêu thích: %s", tostring(f.Name), tostring(f.Rarity), favs[f.Name] == true and "Có" or "Không"),
                true
            )
        end
        if TabFishGuide._cards.fishLbl and f ~= nil then
            TabFishGuide._cards.fishLbl:SetValue(
                string.format(
                    "Cá: %s\nĐộ hiếm: %s | Khu vực: %s | Trạng thái: %s",
                    tostring(f.Name),
                    tostring(f.Rarity),
                    tostring(f.Sea),
                    tostring(f.Status)
                ),
                true
            )
        end
        if TabFishGuide._cards.rodLbl and r ~= nil then
            TabFishGuide._cards.rodLbl:SetValue(
                string.format(
                    "Cần câu: %s (%s)\nYêu cầu: %s\nTrạng thái: %s",
                    tostring(r.Name),
                    tostring(r.Rarity),
                    tostring(r.Req),
                    tostring(r.Status)
                ),
                true
            )
        end
    end

    TabFishGuide.refresh = refreshFishGuide

    function TabFishGuide.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local fishNames = {}
        local fishes = HL.Data.Fish or {}
        for i = 1, #fishes do
            fishNames[#fishNames + 1] = fishes[i].Name
        end
        if #fishNames == 0 then
            fishNames = { "Chưa có dữ liệu Cá" }
        end
        TabFishGuide._fish = fishNames[1]
        local rodNames = {}
        local rods = HL.Data.FishingRods or {}
        for i = 1, #rods do
            rodNames[#rodNames + 1] = rods[i].Name
        end
        if #rodNames == 0 then
            rodNames = { "Chưa có dữ liệu Cần câu" }
        end
        TabFishGuide._rod = rodNames[1]
        local secFish = F.createSection({ parent = parent, title = "Cá trong dữ liệu", tabId = "FISH_GUIDE" })
        TabFishGuide._cards.stats = F.createStatisticsCard({ parent = secFish.Container, title = "Cá đang xem", tabId = "FISH_GUIDE" })
        F.createDropdown({
            parent = secFish.Container,
            title = "Chọn Cá",
            tabId = "FISH_GUIDE",
            options = fishNames,
            default = fishNames[1],
            callback = function(v)
                TabFishGuide._fish = tostring(v or "")
                refreshFishGuide()
            end,
        })
        TabFishGuide._cards.fishLbl = F.createLabel({ parent = secFish.Container, text = "", colorRole = "Text", tabId = "FISH_GUIDE" })
        F.createButton({
            parent = secFish.Container,
            title = "Đổi trạng thái Yêu thích Cá này",
            tabId = "FISH_GUIDE",
            callback = function()
                local f = findFish(TabFishGuide._fish)
                if f ~= nil then
                    local favs = HL.TableHelper.deepCopy(HL.StateManager.get("FavoriteFish") or {})
                    favs[f.Name] = not (favs[f.Name] == true)
                    HL.StateManager.set("FavoriteFish", favs, "TabFishGuide")
                    refreshFishGuide()
                end
            end,
        })
        local secRod = F.createSection({ parent = parent, title = "Cần câu trong dữ liệu", tabId = "FISH_GUIDE" })
        F.createDropdown({
            parent = secRod.Container,
            title = "Chọn Cần câu",
            tabId = "FISH_GUIDE",
            options = rodNames,
            default = rodNames[1],
            callback = function(v)
                TabFishGuide._rod = tostring(v or "")
                refreshFishGuide()
            end,
        })
        TabFishGuide._cards.rodLbl = F.createLabel({ parent = secRod.Container, text = "", colorRole = "Text", tabId = "FISH_GUIDE" })
        F.createLabel({
            parent = secRod.Container,
            text = "Muốn câu mô phỏng cục bộ, hãy dùng tab FISHING.",
            colorRole = "Muted",
            tabId = "FISH_GUIDE",
        })
        refreshFishGuide()
    end

    function TabFishGuide.init()
        TabFishGuide._status = "IMPLEMENTED"
        return true
    end
    function TabFishGuide.stop()
        TabFishGuide._status = "STOPPED"
        return true
    end
    function TabFishGuide.destroy()
        TabFishGuide._cards = {}
        TabFishGuide._status = "DESTROYED"
        return true
    end
    function TabFishGuide.getStatus()
        local f = findFish(TabFishGuide._fish)
        return {
            name = TabFishGuide.Name,
            status = TabFishGuide._status,
            fish = TabFishGuide._fish,
            rarity = f ~= nil and f.Rarity or "?",
            rod = TabFishGuide._rod,
        }
    end

    HL.Tabs["FISH_GUIDE"] = TabFishGuide
    registerModule("TabFishGuide", TabFishGuide)
end

-- ============================================================================
-- TAB MỞ RỘNG 40: TRIALS (Thử thách tiến hóa chủng tộc và nhiệm vụ liên quan)
-- ============================================================================
do
    local TabTrials = {
        Name = "TabTrials",
        _selected = "",
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function findRace(name)
        local races = HL.Data.Races or {}
        for i = 1, #races do
            if races[i].Name == name then
                return races[i]
            end
        end
        return races[1]
    end

    TabTrials.findRace = findRace

    function TabTrials.relatedQuests()
        local out = {}
        local quests = HL.Data.Quests or {}
        for i = 1, #quests do
            if quests[i].Category == "Race" then
                out[#out + 1] = quests[i]
            end
        end
        return out
    end

    function TabTrials.trialText(name)
        local r = findRace(name)
        if r == nil then
            return "Chưa có dữ liệu chủng tộc."
        end
        local lines = {}
        lines[#lines + 1] = string.format("Thử thách chủng tộc: %s", tostring(r.Name))
        lines[#lines + 1] = string.format("Cách nhận: %s", tostring(r.Obtain))
        lines[#lines + 1] = string.format("Giai đoạn V1-V3 (mô tả trong file): %s", tostring(r.V1_3))
        lines[#lines + 1] = string.format("Giai đoạn V4 (mô tả trong file): %s", tostring(r.V4))
        lines[#lines + 1] = "Nhiệm vụ nhóm Race trong file:"
        local rel = TabTrials.relatedQuests()
        for i = 1, #rel do
            lines[#lines + 1] = string.format("  - %s: %s", tostring(rel[i].Name), tostring(rel[i].Req))
        end
        return table.concat(lines, "\n")
    end

    local function refreshTrials()
        local r = findRace(TabTrials._selected)
        if TabTrials._cards.stats and r ~= nil then
            TabTrials._cards.stats:SetValue(string.format("Chủng tộc: %s | Quest nhóm Race: %d", tostring(r.Name), #TabTrials.relatedQuests()), true)
        end
        if TabTrials._cards.detailLbl then
            TabTrials._cards.detailLbl:SetValue(TabTrials.trialText(TabTrials._selected), true)
        end
    end

    TabTrials.refresh = refreshTrials

    function TabTrials.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local names = {}
        local races = HL.Data.Races or {}
        for i = 1, #races do
            names[#names + 1] = races[i].Name
        end
        if #names == 0 then
            names = { "Chưa có dữ liệu chủng tộc" }
        end
        TabTrials._selected = names[1]
        local secOver = F.createSection({ parent = parent, title = "Thử thách tiến hóa chủng tộc", tabId = "TRIALS" })
        TabTrials._cards.stats = F.createStatisticsCard({ parent = secOver.Container, title = "Chủng tộc đang xem", tabId = "TRIALS" })
        F.createDropdown({
            parent = secOver.Container,
            title = "Chọn chủng tộc",
            tabId = "TRIALS",
            options = names,
            default = names[1],
            callback = function(v)
                TabTrials._selected = tostring(v or "")
                refreshTrials()
            end,
        })
        TabTrials._cards.detailLbl = F.createLabel({ parent = secOver.Container, text = "", colorRole = "Text", tabId = "TRIALS" })
        F.createButton({
            parent = secOver.Container,
            title = "Sao chép lộ trình thử thách đã chọn",
            tabId = "TRIALS",
            accentRole = "Cyan",
            callback = function()
                local text = TabTrials.trialText(TabTrials._selected)
                local ok, msg = HL.Utility.copyToClipboard(text)
                HL.NotificationManager.push({
                    title = "Trials",
                    message = ok and "Đã sao chép lộ trình thử thách" or ("Chưa sao chép được: " .. tostring(msg)),
                    type = ok and "SUCCESS" or "WARN",
                })
            end,
        })
        F.createLabel({
            parent = secOver.Container,
            text = "Đặt chủng tộc và giai đoạn đang dùng được thực hiện ở tab RACE. Tab này chỉ tổng hợp lộ trình V4 và sao chép.",
            colorRole = "Muted",
            tabId = "TRIALS",
        })
        refreshTrials()
    end

    function TabTrials.init()
        TabTrials._status = "IMPLEMENTED"
        return true
    end
    function TabTrials.stop()
        TabTrials._status = "STOPPED"
        return true
    end
    function TabTrials.destroy()
        TabTrials._cards = {}
        TabTrials._status = "DESTROYED"
        return true
    end
    function TabTrials.getStatus()
        return { name = TabTrials.Name, status = TabTrials._status, race = TabTrials._selected, relatedQuests = #TabTrials.relatedQuests() }
    end

    HL.Tabs["TRIALS"] = TabTrials
    registerModule("TabTrials", TabTrials)
end

-- ============================================================================
-- APEX-A. DATA REGISTRY (metadata xác minh đồng nhất + dữ liệu phái sinh minh bạch)
-- Mọi mục trong HL.Data.* được gắn Meta: id/name/category/source/verified/
-- last_verified/confidence/notes. Không tự nâng UNVERIFIED thành VERIFIED:
-- dữ liệu cũ chỉ ở mức PARTIALLY_VERIFIED vì phiên APEX không fetch lại được
-- từng trang wiki (Fandom HTTP 403). Giá/HP/respawn/CFrame/stock vẫn UNVERIFIED.
-- ============================================================================
do
    local DataRegistry = {
        Name = "DataRegistry",
        _status = "NOT_STARTED",
    }

    local CATEGORIES = {
        "Fruits",
        "Islands",
        "Bosses",
        "Quests",
        "Raids",
        "SeaEvents",
        "Races",
        "FishingRods",
        "Fish",
        "Swords",
        "Guns",
        "FightingStyles",
        "Accessories",
        "Materials",
    }
    DataRegistry.CATEGORIES = CATEGORIES

    local function slugify(text)
        local s = tostring(text or "entry")
        s = string.gsub(s, "[^%w]+", "-")
        s = string.gsub(s, "^-+", "")
        s = string.gsub(s, "-+$", "")
        if s == "" then
            s = "entry"
        end
        return string.lower(s)
    end
    DataRegistry.slugify = slugify

    local function deriveDatasets()
        if HL.Data.Swords == nil then
            HL.Data.Swords = {
                { Name = "Shark Saw", Boss = "The Saw", Sea = "Sea 1", Type = "Sword", Req = "Hạ The Saw (xem tab BOSS)", Skills = "DATA NOT VERIFIED" },
                {
                    Name = "Saber",
                    Boss = "Saber Expert",
                    Sea = "Sea 1",
                    Type = "Sword",
                    Req = "Giải đố Jungle mở phòng Saber Expert",
                    Skills = "DATA NOT VERIFIED",
                },
                { Name = "Warden's Sword", Boss = "Chief Warden", Sea = "Sea 1", Type = "Sword", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
                { Name = "Pole (1st Form)", Boss = "Thunder God", Sea = "Sea 1", Type = "Polearm", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
                { Name = "Trident", Boss = "Fishman Lord", Sea = "Sea 1", Type = "Trident", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
                { Name = "Bisento V2", Boss = "Greybeard", Sea = "Sea 1", Type = "Sword", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
                { Name = "Longsword", Boss = "Diamond", Sea = "Sea 2", Type = "Sword", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
                { Name = "Jitte", Boss = "Smoke Admiral", Sea = "Sea 2", Type = "Sword", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
                { Name = "Dragon Trident", Boss = "Tide Keeper", Sea = "Sea 2", Type = "Trident", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
                { Name = "Serpent Bow", Boss = "Island Empress", Sea = "Sea 3", Type = "Bow (Gun)", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
                { Name = "Twin Hooks", Boss = "Captain Elephant", Sea = "Sea 3", Type = "Dual", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
                { Name = "Canvander", Boss = "Beautiful Pirate", Sea = "Sea 3", Type = "Sword", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
                { Name = "Hallow Scythe", Boss = "Soul Reaper", Sea = "Sea 3", Type = "Scythe", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
                { Name = "Buddy Sword", Boss = "Cake Queen", Sea = "Sea 3", Type = "Sword", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
                { Name = "Dark Dagger", Boss = "rip_indra True Form", Sea = "Sea 3", Type = "Dagger", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
            }
        end
        if HL.Data.Guns == nil then
            HL.Data.Guns = {
                { Name = "Refined Musket", Boss = "Magma Admiral", Sea = "Sea 1", Type = "Gun", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
            }
        end
        if HL.Data.Accessories == nil then
            HL.Data.Accessories = {
                { Name = "Vice Admiral's Coat", SourceInfo = "Boss Vice Admiral (Sea 1)", Effects = "DATA NOT VERIFIED" },
                { Name = "Cool Shades", SourceInfo = "Boss Cyborg (Sea 1)", Effects = "DATA NOT VERIFIED" },
                { Name = "Black Spikey Coat", SourceInfo = "Boss Jeremy (Sea 2)", Effects = "DATA NOT VERIFIED" },
                { Name = "Swan Glasses", SourceInfo = "Boss Don Swan (Sea 2)", Effects = "DATA NOT VERIFIED" },
                { Name = "Dark Coat", SourceInfo = "Boss Darkbeard (Sea 2)", Effects = "DATA NOT VERIFIED" },
                { Name = "Pilot Helmet", SourceInfo = "Boss Stone (Sea 3)", Effects = "DATA NOT VERIFIED" },
                { Name = "Pale Scarf", SourceInfo = "Cake Prince / Dough King (Sea 3)", Effects = "DATA NOT VERIFIED" },
                { Name = "Valkyrie Helmet", SourceInfo = "rip_indra True Form (Sea 3)", Effects = "DATA NOT VERIFIED" },
                { Name = "Musketeer Hat", SourceInfo = "Citizen Quest (Sea 3)", Effects = "DATA NOT VERIFIED" },
                { Name = "Warrior Helmet", SourceInfo = "Bartilo Quest (Sea 2)", Effects = "DATA NOT VERIFIED" },
            }
        end
        if HL.Data.Materials == nil then
            HL.Data.Materials = {
                { Name = "Yeti Fur", Location = "Boss Yeti (Sea 1 nerve Frozen Village)", UsedIn = "DATA NOT VERIFIED" },
                { Name = "Wooden Planks", Location = "Yêu cầu Fishing Rod trong file (Gold/Shark/Shell)", UsedIn = "Nâng cấp Cần câu (xem FISHING)" },
                { Name = "Scrap Metal", Location = "Yêu cầu Gold Fishing Rod", UsedIn = "Nâng cấp Cần câu (xem FISHING)" },
                { Name = "Meteorite", Location = "Yêu cầu Shark Fishing Rod", UsedIn = "Nâng cấp Cần câu (xem FISHING)" },
                { Name = "Vampire Fangs", Location = "Yêu cầu Shark Fishing Rod", UsedIn = "Nâng cấp Cần câu (xem FISHING)" },
                { Name = "Mutant Teeth", Location = "Yêu cầu Shell Fishing Rod / Sea Event Terror Shark", UsedIn = "DATA NOT VERIFIED" },
                { Name = "Mystic Droplets", Location = "Yêu cầu Shell Fishing Rod", UsedIn = "Nâng cấp Cần câu (xem FISHING)" },
                { Name = "Mirror Fractal", Location = "Yêu cầu Treasure Fishing Rod / Dough King drop", UsedIn = "DATA NOT VERIFIED" },
                { Name = "Scales", Location = "Yêu cầu Treasure Fishing Rod", UsedIn = "Nâng cấp Cần câu (xem FISHING)" },
                { Name = "Fool's Gold", Location = "Yêu cầu Treasure Fishing Rod", UsedIn = "Nâng cấp Cần câu (xem FISHING)" },
                { Name = "Bones", Location = "Phần thưởng Soul Reaper (Haunted Castle)", UsedIn = "DATA NOT VERIFIED" },
            }
        end
        if HL.Data.FightingStyles == nil then
            -- Chỉ liệt kê TÊN phong cách để tra cứu/tracker; yêu cầu/kỹ năng chưa có nguồn
            -- fetch được trong phiên APEX nên giữ DATA NOT VERIFIED một cách trung thực.
            HL.Data.FightingStyles = {
                { Name = "Black Leg", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
                { Name = "Electro", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
                { Name = "Fishman Karate", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
                { Name = "Dark Step", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
                { Name = "Water Kung Fu", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
                { Name = "Dragon Breath", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
                { Name = "Superhuman", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
                { Name = "Death Step", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
                { Name = "Electric Claw", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
                { Name = "Sharkman Karate", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
                { Name = "Godhuman", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
                { Name = "Sanguine Art", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
                { Name = "Dragon Talon", Req = "DATA NOT VERIFIED", Skills = "DATA NOT VERIFIED" },
            }
        end
    end

    local function mapVerified(entry)
        local raw = tostring(entry.VerificationStatus or entry.Status or "")
        if raw == "VERIFIED" or raw == "VERIFIED_REF" or raw == "VERIFIED_NAME" then
            return "PARTIALLY_VERIFIED",
                0.6,
                "Tên/cấu trúc có trong dữ liệu HL TEAM; chưa đối chiếu lại từng trường với wiki trong phiên APEX."
        elseif raw == "PARTIAL" then
            return "PARTIALLY_VERIFIED", 0.5, "Chỉ xác minh được một phần trong dữ liệu hiện có."
        elseif raw == "UNVERIFIED" or string.find(raw, "UNVERIFIED", 1, true) ~= nil then
            return "UNVERIFIED", 0.2, "Chưa có nguồn xác minh ổn định; không dùng làm số liệu chính thức."
        end
        -- Dữ liệu phái sinh (Sword/Gun/Accessory/Material) suy ra từ Drops/Req trong file.
        if entry.Boss ~= nil or entry.SourceInfo ~= nil or entry.Location ~= nil then
            return "PARTIALLY_VERIFIED",
                0.55,
                "Trích từ trường Drops/Req của Boss/Cần câu đã có trong file; chi tiết yêu cầu vẫn UNVERIFIED."
        end
        return "UNVERIFIED", 0.3, "Chỉ có tên để tra cứu/tracker; yêu cầu và kỹ năng là DATA NOT VERIFIED."
    end

    local function normalizeAll()
        local lastVerified = "2026-12-12"
        for ci = 1, #CATEGORIES do
            local cat = CATEGORIES[ci]
            local list = HL.Data[cat]
            if type(list) == "table" then
                for i = 1, #list do
                    local e = list[i]
                    if type(e) == "table" and type(e.Name) == "string" and e.Name ~= "" then
                        local verified, confidence, notes = mapVerified(e)
                        local source = e.Source
                        if source == nil or source == "" then
                            source = "HL TEAM in-file reference (Boss Drops/Req/Dữ liệu v4.x)"
                        end
                        if cat == "FightingStyles" then
                            source = "Tên phong cách phổ thông; cần đối chiếu Blox Fruits Wiki trước khi dùng chính thức"
                            verified, confidence = "UNVERIFIED", 0.3
                            notes = "Chỉ dùng để tra cứu/tracker; Req/Skills là DATA NOT VERIFIED."
                        end
                        e.DataId = string.lower(cat) .. "-" .. slugify(e.Name)
                        e.DataCategory = cat
                        e.DataSource = tostring(source)
                        e.DataVerified = verified
                        e.DataLastVerified = lastVerified
                        e.DataConfidence = confidence
                        e.DataNotes = notes
                        e.Meta = {
                            id = e.DataId,
                            name = e.Name,
                            category = cat,
                            source = e.DataSource,
                            verified = verified,
                            last_verified = lastVerified,
                            confidence = confidence,
                            notes = notes,
                        }
                        if e.BeliPrice ~= nil or e.RobuxPrice ~= nil then
                            e.DataPriceStatus = "UNVERIFIED"
                        end
                        if e.HP ~= nil or e.RespawnTime ~= nil then
                            e.DataCombatStatus = "UNVERIFIED"
                        end
                        -- Chỉ mục tìm kiếm tiền tính: nối các trường chữ rồi hạ chữ thường một lần
                        -- khi nạp dữ liệu, tránh concat lặp lại ở mỗi lần người dùng gõ phím.
                        local hayParts = { e.Name, e.DataCategory, e.DataSource, e.DataVerified }
                        local hayKeys = {
                            "Sea",
                            "Rarity",
                            "Category",
                            "Type",
                            "Level",
                            "LevelRange",
                            "Location",
                            "Boss",
                            "SourceInfo",
                            "UsedIn",
                            "Effects",
                            "Req",
                            "Reward",
                            "Drops",
                            "Desc",
                            "SpawnInfo",
                        }
                        for hi = 1, #hayKeys do
                            local hv = e[hayKeys[hi]]
                            if type(hv) == "string" then
                                hayParts[#hayParts + 1] = hv
                            end
                        end
                        if type(e.Skills) == "table" then
                            hayParts[#hayParts + 1] = table.concat(e.Skills, " ")
                        end
                        e._searchText = string.lower(table.concat(hayParts, " | "))
                        e._nameLower = string.lower(e.Name)
                    end
                end
            end
        end
    end

    function DataRegistry.validate()
        local counts = { VERIFIED = 0, PARTIALLY_VERIFIED = 0, UNVERIFIED = 0 }
        local total, missing, dup = 0, 0, 0
        local seen = {}
        for ci = 1, #CATEGORIES do
            local list = HL.Data[CATEGORIES[ci]]
            if type(list) == "table" then
                for i = 1, #list do
                    local e = list[i]
                    if type(e) == "table" then
                        total = total + 1
                        if e.DataId == nil or e.Meta == nil then
                            missing = missing + 1
                        end
                        if e.DataId ~= nil then
                            if seen[e.DataId] then
                                dup = dup + 1
                            else
                                seen[e.DataId] = true
                            end
                        end
                        local v = e.DataVerified or "UNVERIFIED"
                        counts[v] = (counts[v] or 0) + 1
                    end
                end
            end
        end
        return {
            total = total,
            verified = counts.VERIFIED or 0,
            partial = counts.PARTIALLY_VERIFIED or 0,
            unverified = counts.UNVERIFIED or 0,
            missingMeta = missing,
            duplicateIds = dup,
            ok = (missing == 0 and dup == 0),
        }
    end

    function DataRegistry.summary()
        local v = DataRegistry.validate()
        local perCategory = {}
        for ci = 1, #CATEGORIES do
            local list = HL.Data[CATEGORIES[ci]]
            perCategory[CATEGORIES[ci]] = type(list) == "table" and #list or 0
        end
        return {
            total = v.total,
            verified = v.verified,
            partial = v.partial,
            unverified = v.unverified,
            missingMeta = v.missingMeta,
            duplicateIds = v.duplicateIds,
            perCategory = perCategory,
        }
    end

    function DataRegistry.getEntries(category)
        local list = HL.Data[category]
        if type(list) ~= "table" then
            return {}
        end
        return list
    end

    function DataRegistry.searchEntries(category, query, filterKey, filterVal)
        local list = DataRegistry.getEntries(category)
        local q = HL.StringHelper.trim(tostring(query or ""))
        local out = {}
        for i = 1, #list do
            local e = list[i]
            local okFilter = true
            if filterKey ~= nil and filterVal ~= nil and filterVal ~= "" and filterVal ~= "All" then
                okFilter = (tostring(e[filterKey] or "") == tostring(filterVal))
            end
            if okFilter then
                if q == "" then
                    out[#out + 1] = e
                elseif e._searchText ~= nil then
                    -- Đường nhanh: tìm trên chỉ mục đã hạ chữ thường lúc nạp.
                    if string.find(e._searchText, string.lower(q), 1, true) ~= nil then
                        out[#out + 1] = e
                    end
                else
                    local hay = tostring(e.Name or "")
                    if HL.StringHelper.containsIgnoreCase(hay, q) then
                        out[#out + 1] = e
                    end
                end
            end
        end
        return out
    end

    local function fuzzySubsequence(pattern, text)
        if pattern == "" then
            return true
        end
        local pi = 1
        for ti = 1, #text do
            if string.sub(text, ti, ti) == string.sub(pattern, pi, pi) then
                pi = pi + 1
                if pi > #pattern then
                    return true
                end
            end
        end
        return false
    end
    DataRegistry.fuzzySubsequence = fuzzySubsequence

    function DataRegistry.scoreEntry(e, query)
        local q = string.lower(HL.StringHelper.trim(tostring(query or "")))
        if q == "" then
            return 0
        end
        local nameLower = e._nameLower or string.lower(tostring(e.Name or ""))
        if nameLower == q then
            return 100
        elseif string.sub(nameLower, 1, #q) == q then
            return 80
        elseif string.find(nameLower, q, 1, true) ~= nil then
            return 60
        elseif e._searchText ~= nil and string.find(e._searchText, q, 1, true) ~= nil then
            return 40
        elseif fuzzySubsequence(q, nameLower) then
            return 20
        end
        return 0
    end

    -- Tìm xếp hạng theo độ liên quan (Phase 23): khớp tên > đầu tên > trong tên > trường > fuzzy.
    function DataRegistry.searchRanked(category, query, filterKey, filterVal)
        local base = DataRegistry.searchEntries(category, "", filterKey, filterVal)
        local scored = {}
        for i = 1, #base do
            local sc = DataRegistry.scoreEntry(base[i], query)
            if sc > 0 then
                scored[#scored + 1] = { entry = base[i], score = sc }
            end
        end
        table.sort(scored, function(a, b)
            if a.score ~= b.score then
                return a.score > b.score
            end
            return tostring(a.entry.Name) < tostring(b.entry.Name)
        end)
        local out = {}
        for i = 1, #scored do
            out[i] = scored[i].entry
        end
        return out
    end

    -- Gợi ý mốc mở khóa tiếp theo theo cấp độ (Phase 23 companion advisor).
    function DataRegistry.nextUnlocks(level)
        local lv = math.floor(tonumber(level) or 1)
        local bossCands = {}
        local bosses = DataRegistry.getEntries("Bosses")
        for i = 1, #bosses do
            local blv = tonumber(bosses[i].Level)
            if blv ~= nil and blv > lv then
                bossCands[#bossCands + 1] = { entry = bosses[i], level = blv }
            end
        end
        table.sort(bossCands, function(a, b)
            return a.level < b.level
        end)
        local islCands = {}
        local islands = DataRegistry.getEntries("Islands")
        for i = 1, #islands do
            local low = tonumber(string.match(tostring(islands[i].LevelRange or ""), "%d+"))
            if low ~= nil and low > lv then
                islCands[#islCands + 1] = { entry = islands[i], level = low }
            end
        end
        table.sort(islCands, function(a, b)
            return a.level < b.level
        end)
        local outBosses, outIslands = {}, {}
        for i = 1, math.min(#bossCands, 5) do
            outBosses[i] = bossCands[i].entry
        end
        for i = 1, math.min(#islCands, 5) do
            outIslands[i] = islCands[i].entry
        end
        return { bosses = outBosses, islands = outIslands, level = lv }
    end

    -- Báo cáo chất lượng dữ liệu (Phase 23): thiếu trường, trùng tên theo hạng mục.
    function DataRegistry.qualityReport()
        local perCategory = {}
        local totalMissing, totalDupNames = 0, 0
        for ci = 1, #CATEGORIES do
            local cat = CATEGORIES[ci]
            local list = DataRegistry.getEntries(cat)
            local missingReq, seenNames, dupNames = 0, {}, 0
            for i = 1, #list do
                local e = list[i]
                if e.Req == nil and e.Desc == nil and e.LevelRange == nil and e.Obtain == nil then
                    missingReq = missingReq + 1
                end
                local nm = string.lower(tostring(e.Name or ""))
                if nm ~= "" then
                    if seenNames[nm] then
                        dupNames = dupNames + 1
                    else
                        seenNames[nm] = true
                    end
                end
            end
            perCategory[cat] = { total = #list, missingKeyField = missingReq, duplicateNames = dupNames }
            totalMissing = totalMissing + missingReq
            totalDupNames = totalDupNames + dupNames
        end
        return { perCategory = perCategory, totalMissingKeyField = totalMissing, totalDuplicateNames = totalDupNames }
    end

    function DataRegistry.formatEntry(e)
        if type(e) ~= "table" then
            return "(không có dữ liệu)"
        end
        local lines = {}
        lines[#lines + 1] = tostring(e.Name or "(chưa đặt tên)")
        local order = {
            "Sea",
            "Rarity",
            "Category",
            "Type",
            "Level",
            "LevelRange",
            "Location",
            "Boss",
            "SourceInfo",
            "Req",
            "Reward",
            "Drops",
            "UsedIn",
            "Effects",
            "Skills",
            "Desc",
            "Obtain",
            "V1_3",
            "V4",
            "SpawnInfo",
        }
        for i = 1, #order do
            local k = order[i]
            local val = e[k]
            if type(val) == "table" then
                lines[#lines + 1] = k .. ": " .. table.concat(val, ", ")
            elseif val ~= nil and tostring(val) ~= "" then
                lines[#lines + 1] = k .. ": " .. tostring(val)
            end
        end
        lines[#lines + 1] = string.format(
            "Xác minh: %s | Nguồn: %s | Tin cậy: %s",
            tostring(e.DataVerified or "UNVERIFIED"),
            tostring(e.DataSource or "UNVERIFIED"),
            tostring(e.DataConfidence or 0)
        )
        if e.DataVerified == "UNVERIFIED" then
            lines[#lines + 1] = "DATA NOT VERIFIED — chỉ dùng để tra cứu/tracker, không dùng làm số liệu chính thức."
        end
        if e.DataNotes ~= nil and e.DataNotes ~= "" then
            lines[#lines + 1] = "Ghi chú: " .. tostring(e.DataNotes)
        end
        return table.concat(lines, "\n")
    end

    local function collectedBag(center, create)
        local root = HL.StateManager.get("ExtraTabsConfig")
        if type(root) ~= "table" then
            root = {}
        end
        local key = tostring(center or "APEX") .. "Collected"
        if type(root[key]) ~= "table" then
            if not create then
                return {}, root
            end
            root[key] = {}
        end
        return root[key], root
    end

    function DataRegistry.isCollected(center, entryName)
        local bag = collectedBag(center, false)
        return bag[tostring(entryName or "")] == true
    end

    function DataRegistry.toggleCollected(center, entryName)
        local name = tostring(entryName or "")
        if name == "" then
            return false
        end
        local bag, root = collectedBag(center, true)
        bag[name] = not (bag[name] == true)
        local key = tostring(center or "APEX") .. "Collected"
        root[key] = bag
        HL.StateManager.set("ExtraTabsConfig", root, "DataRegistryCollected")
        return bag[name]
    end

    function DataRegistry.collectedCount(center)
        local bag = collectedBag(center, false)
        local n = 0
        for _, v in pairs(bag) do
            if v == true then
                n = n + 1
            end
        end
        return n
    end

    function DataRegistry.init()
        deriveDatasets()
        normalizeAll()
        DataRegistry._status = "IMPLEMENTED"
        return true
    end

    function DataRegistry.stop()
        DataRegistry._status = "STOPPED"
        return true
    end

    function DataRegistry.destroy()
        DataRegistry._status = "DESTROYED"
        return true
    end

    function DataRegistry.getStatus()
        return { name = DataRegistry.Name, status = DataRegistry._status, summary = DataRegistry.validate() }
    end

    -- Chuẩn hóa ngay khi nạp file để mọi tab (kể cả trước Init.run) đều thấy Meta.
    deriveDatasets()
    normalizeAll()
    DataRegistry._status = "IMPLEMENTED"
    registerModule("DataRegistry", DataRegistry)
end

-- ============================================================================
-- APEX-B. WEBHOOK MANAGER (chỉ tạo payload cục bộ — KHÔNG gửi, KHÔNG lưu secret)
-- Payload Builder + Event Templates + JSON Validation + Preview + History
-- + Sensitive Data Redaction. Chỉ gửi khi có cấu hình hợp lệ và người dùng
-- chủ động cho phép (đợt APEX cố ý không có nút gửi).
-- ============================================================================
do
    local WebhookManager = {
        Name = "WebhookManager",
        _history = {},
        _maxHistory = 20,
        _status = "NOT_STARTED",
    }

    local SENSITIVE_HINTS = { "token", "secret", "password", "apikey", "api_key", "jobid", "userid", "authorization", "cookie" }

    local function isSensitiveKey(key)
        local lk = string.lower(tostring(key or ""))
        for i = 1, #SENSITIVE_HINTS do
            if string.find(lk, SENSITIVE_HINTS[i], 1, true) ~= nil then
                return true
            end
        end
        return false
    end
    WebhookManager.isSensitiveKey = isSensitiveKey

    local function redactValue(val, depth)
        depth = depth or 0
        if depth > 8 then
            return "[deep]"
        end
        if type(val) == "table" then
            local out = {}
            for k, v in pairs(val) do
                if isSensitiveKey(k) then
                    out[k] = "[REDACTED]"
                else
                    out[k] = redactValue(v, depth + 1)
                end
            end
            return out
        end
        return val
    end
    WebhookManager.redact = redactValue

    function WebhookManager.templates()
        return { "session", "database", "fruit_scan", "sea_scan", "custom" }
    end

    local function templateData(templateId, explicit)
        if type(explicit) == "table" then
            return explicit
        end
        if templateId == "session" and HL.Tabs.SESSION_REPORT ~= nil and type(HL.Tabs.SESSION_REPORT.buildReportData) == "function" then
            return HL.Tabs.SESSION_REPORT.buildReportData()
        elseif templateId == "database" then
            return HL.DataRegistry.summary()
        elseif templateId == "fruit_scan" and HL.Tabs.FRUIT ~= nil and type(HL.Tabs.FRUIT.getStatus) == "function" then
            return HL.Tabs.FRUIT.getStatus()
        elseif templateId == "sea_scan" and HL.Tabs.SEA_EVENTS ~= nil and type(HL.Tabs.SEA_EVENTS.getStatus) == "function" then
            return HL.Tabs.SEA_EVENTS.getStatus()
        end
        return { note = "Payload tùy chỉnh do người dùng cung cấp trong phiên (không lưu secret)." }
    end

    function WebhookManager.buildPayload(templateId, explicitData)
        local tid = tostring(templateId or "session")
        local known = false
        local list = WebhookManager.templates()
        for i = 1, #list do
            if list[i] == tid then
                known = true
            end
        end
        if not known then
            return nil, "Template không tồn tại: " .. tid
        end
        local payload = {
            title = "HL TEAM Webhook (local preview)",
            template = tid,
            version = HL.Header.Version,
            data = redactValue(templateData(tid, explicitData)),
        }
        return payload, nil
    end

    function WebhookManager.validatePayload(payload)
        if type(payload) ~= "table" then
            return false, "Payload phải là table"
        end
        if type(payload.title) ~= "string" or payload.title == "" then
            return false, "Payload thiếu title"
        end
        if type(payload.data) ~= "table" then
            return false, "Payload thiếu data (table)"
        end
        return true, nil
    end

    function WebhookManager.buildJson(templateId, explicitData)
        local payload, err = WebhookManager.buildPayload(templateId, explicitData)
        if payload == nil then
            return nil, err
        end
        local okVal, valErr = WebhookManager.validatePayload(payload)
        if not okVal then
            return nil, valErr
        end
        local json, encErr = HL.ConfigManager.jsonEncode(payload)
        if json == nil then
            return nil, encErr
        end
        local decoded, decErr = HL.ConfigManager.jsonDecode(json)
        if decoded == nil or type(decoded) ~= "table" then
            return nil, "JSON tự kiểm tra thất bại: " .. tostring(decErr)
        end
        WebhookManager._history[#WebhookManager._history + 1] = {
            template = payload.template,
            at = HL.TimeHelper.formatClock(),
            bytes = #json,
            preview = string.sub(json, 1, 200),
        }
        while #WebhookManager._history > WebhookManager._maxHistory do
            table.remove(WebhookManager._history, 1)
        end
        return json, nil
    end

    function WebhookManager.preview(jsonStr)
        local s = tostring(jsonStr or "")
        if #s <= 500 then
            return s
        end
        return string.sub(s, 1, 500) .. "…"
    end

    function WebhookManager.getHistory()
        local out = {}
        for i = 1, #WebhookManager._history do
            out[i] = WebhookManager._history[i]
        end
        return out
    end

    function WebhookManager.init()
        WebhookManager._status = "IMPLEMENTED"
        return true
    end

    function WebhookManager.stop()
        WebhookManager._status = "STOPPED"
        return true
    end

    function WebhookManager.destroy()
        WebhookManager._history = {}
        WebhookManager._status = "DESTROYED"
        return true
    end

    function WebhookManager.getStatus()
        return { name = WebhookManager.Name, status = WebhookManager._status, historyCount = #WebhookManager._history, sendsEnabled = false }
    end

    registerModule("WebhookManager", WebhookManager)
end

-- ============================================================================
-- APEX-T. CÁC TRUNG TÂM DỮ LIỆU CÒN THIẾU (bản hợp lệ: tra cứu + checklist cục bộ)
-- Dữ liệu lấy từ HL.Data (Boss Drops/Req trong file) qua DataRegistry; số liệu
-- chưa có nguồn hiển thị DATA NOT VERIFIED. Không có nút giả: mọi nút đều gắn
-- logic thật (lọc/tìm/chọn/đánh dấu sưu tầm cục bộ/sao chép).
-- ============================================================================
do
    local TabSwords = {
        Name = "TabSwords",
        _query = "",
        _filter = "All",
        _selected = nil,
        _cards = {},
        _status = "NOT_STARTED",
    }

    function TabSwords.search(query, filter)
        return HL.DataRegistry.searchEntries("Swords", query or TabSwords._query, "Sea", filter or TabSwords._filter)
    end

    local function refreshSwords()
        local res = TabSwords.search()
        local sel = TabSwords._selected
        if sel == nil and #res > 0 then
            sel = res[1]
        end
        if TabSwords._cards.stats then
            TabSwords._cards.stats:SetValue(
                string.format(
                    "Kiếm trong file: %d | Khớp lọc: %d | Đã sưu tầm (cục bộ): %d",
                    #HL.DataRegistry.getEntries("Swords"),
                    #res,
                    HL.DataRegistry.collectedCount("SWORDS")
                ),
                true
            )
        end
        if TabSwords._cards.detailLbl then
            if sel ~= nil then
                TabSwords._cards.detailLbl:SetValue(
                    HL.DataRegistry.formatEntry(sel)
                        .. "\nĐã sưu tầm cục bộ: "
                        .. (HL.DataRegistry.isCollected("SWORDS", sel.Name) and "Có" or "Không"),
                    true
                )
            else
                TabSwords._cards.detailLbl:SetValue("Không có kiếm nào khớp bộ lọc. DATA NOT VERIFIED cho yêu cầu/kỹ năng chi tiết.", true)
            end
        end
        if TabSwords._cards.drop and TabSwords._cards.drop.SetOptions then
            local opts = {}
            for i = 1, #res do
                opts[#opts + 1] = res[i].Name
            end
            if #opts == 0 then
                opts = { "(Không có kết quả)" }
            end
            TabSwords._cards.drop.SetOptions(opts)
        end
    end

    function TabSwords.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local sec = F.createSection({ parent = parent, title = "Sword Center — tra cứu từ vật rơi Boss trong file", tabId = "SWORDS" })
        TabSwords._cards.stats = F.createStatisticsCard({ parent = sec.Container, title = "Sword Center", tabId = "SWORDS" })
        F.createSearchBox({
            parent = sec.Container,
            title = "Tìm kiếm Sword",
            tabId = "SWORDS",
            placeholder = "Ví dụ: Saber, Bisento, Hallow...",
            callback = function(v)
                TabSwords._query = HL.StringHelper.trim(tostring(v or ""))
                TabSwords._selected = nil
                refreshSwords()
            end,
        })
        F.createDropdown({
            parent = sec.Container,
            title = "Lọc theo Sea",
            tabId = "SWORDS",
            options = { "All", "Sea 1", "Sea 2", "Sea 3" },
            default = "All",
            callback = function(v)
                TabSwords._filter = v
                TabSwords._selected = nil
                refreshSwords()
            end,
        })
        local opts = {}
        local all = HL.DataRegistry.getEntries("Swords")
        for i = 1, #all do
            opts[#opts + 1] = all[i].Name
        end
        TabSwords._cards.drop = F.createDropdown({
            parent = sec.Container,
            title = "Chọn Sword",
            tabId = "SWORDS",
            options = opts,
            default = opts[1],
            callback = function(v)
                if v ~= "(Không có kết quả)" then
                    local list = HL.DataRegistry.getEntries("Swords")
                    for i = 1, #list do
                        if list[i].Name == v then
                            TabSwords._selected = list[i]
                        end
                    end
                    refreshSwords()
                end
            end,
        })
        TabSwords._cards.detailLbl = F.createLabel({ parent = sec.Container, text = "", colorRole = "Text", tabId = "SWORDS" })
        F.createButton({
            parent = sec.Container,
            title = "Đánh dấu Đã sưu tầm / Chưa (cục bộ)",
            tabId = "SWORDS",
            accentRole = "Success",
            callback = function()
                if TabSwords._selected ~= nil then
                    HL.DataRegistry.toggleCollected("SWORDS", TabSwords._selected.Name)
                end
                refreshSwords()
            end,
        })
        F.createButton({
            parent = sec.Container,
            title = "Sao chép thông tin Sword đang chọn",
            tabId = "SWORDS",
            accentRole = "Cyan",
            callback = function()
                if TabSwords._selected ~= nil then
                    HL.Utility.copyToClipboard(HL.DataRegistry.formatEntry(TabSwords._selected))
                end
            end,
        })
        refreshSwords()
    end

    function TabSwords.init()
        TabSwords._status = "IMPLEMENTED"
        return true
    end
    function TabSwords.stop()
        TabSwords._status = "STOPPED"
        return true
    end
    function TabSwords.destroy()
        TabSwords._cards = {}
        TabSwords._selected = nil
        TabSwords._status = "DESTROYED"
        return true
    end
    function TabSwords.getStatus()
        return {
            name = TabSwords.Name,
            status = TabSwords._status,
            total = #HL.DataRegistry.getEntries("Swords"),
            matched = #TabSwords.search(),
            collected = HL.DataRegistry.collectedCount("SWORDS"),
        }
    end

    HL.Tabs["SWORDS"] = TabSwords
    registerModule("TabSwords", TabSwords)
end

do
    local TabGuns = {
        Name = "TabGuns",
        _query = "",
        _filter = "All",
        _selected = nil,
        _cards = {},
        _status = "NOT_STARTED",
    }

    function TabGuns.search(query, filter)
        return HL.DataRegistry.searchEntries("Guns", query or TabGuns._query, "Sea", filter or TabGuns._filter)
    end

    local function refreshGuns()
        local res = TabGuns.search()
        local sel = TabGuns._selected
        if sel == nil and #res > 0 then
            sel = res[1]
        end
        if TabGuns._cards.stats then
            TabGuns._cards.stats:SetValue(
                string.format(
                    "Gun suy ra từ dữ liệu file: %d | Khớp lọc: %d | Đã sưu tầm (cục bộ): %d",
                    #HL.DataRegistry.getEntries("Guns"),
                    #res,
                    HL.DataRegistry.collectedCount("GUNS")
                ),
                true
            )
        end
        if TabGuns._cards.detailLbl then
            if sel ~= nil then
                TabGuns._cards.detailLbl:SetValue(
                    HL.DataRegistry.formatEntry(sel)
                        .. "\nĐã sưu tầm cục bộ: "
                        .. (HL.DataRegistry.isCollected("GUNS", sel.Name) and "Có" or "Không"),
                    true
                )
            else
                TabGuns._cards.detailLbl:SetValue("Không có Gun nào khớp bộ lọc. Danh mục Gun trong file còn mỏng — DATA NOT VERIFIED.", true)
            end
        end
        if TabGuns._cards.drop and TabGuns._cards.drop.SetOptions then
            local opts = {}
            for i = 1, #res do
                opts[#opts + 1] = res[i].Name
            end
            if #opts == 0 then
                opts = { "(Không có kết quả)" }
            end
            TabGuns._cards.drop.SetOptions(opts)
        end
    end

    function TabGuns.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local sec = F.createSection({ parent = parent, title = "Gun Center — tra cứu từ dữ liệu trong file", tabId = "GUNS" })
        TabGuns._cards.stats = F.createStatisticsCard({ parent = sec.Container, title = "Gun Center", tabId = "GUNS" })
        F.createSearchBox({
            parent = sec.Container,
            title = "Tìm kiếm Gun",
            tabId = "GUNS",
            placeholder = "Ví dụ: Musket, Bow...",
            callback = function(v)
                TabGuns._query = HL.StringHelper.trim(tostring(v or ""))
                TabGuns._selected = nil
                refreshGuns()
            end,
        })
        F.createDropdown({
            parent = sec.Container,
            title = "Lọc theo Sea",
            tabId = "GUNS",
            options = { "All", "Sea 1", "Sea 2", "Sea 3" },
            default = "All",
            callback = function(v)
                TabGuns._filter = v
                TabGuns._selected = nil
                refreshGuns()
            end,
        })
        local opts = {}
        local all = HL.DataRegistry.getEntries("Guns")
        for i = 1, #all do
            opts[#opts + 1] = all[i].Name
        end
        if #opts == 0 then
            opts = { "(Không có kết quả)" }
        end
        TabGuns._cards.drop = F.createDropdown({
            parent = sec.Container,
            title = "Chọn Gun",
            tabId = "GUNS",
            options = opts,
            default = opts[1],
            callback = function(v)
                if v ~= "(Không có kết quả)" then
                    local list = HL.DataRegistry.getEntries("Guns")
                    for i = 1, #list do
                        if list[i].Name == v then
                            TabGuns._selected = list[i]
                        end
                    end
                    refreshGuns()
                end
            end,
        })
        TabGuns._cards.detailLbl = F.createLabel({ parent = sec.Container, text = "", colorRole = "Text", tabId = "GUNS" })
        F.createButton({
            parent = sec.Container,
            title = "Đánh dấu Đã sưu tầm / Chưa (cục bộ)",
            tabId = "GUNS",
            accentRole = "Success",
            callback = function()
                if TabGuns._selected ~= nil then
                    HL.DataRegistry.toggleCollected("GUNS", TabGuns._selected.Name)
                end
                refreshGuns()
            end,
        })
        F.createButton({
            parent = sec.Container,
            title = "Sao chép thông tin Gun đang chọn",
            tabId = "GUNS",
            accentRole = "Cyan",
            callback = function()
                if TabGuns._selected ~= nil then
                    HL.Utility.copyToClipboard(HL.DataRegistry.formatEntry(TabGuns._selected))
                end
            end,
        })
        refreshGuns()
    end

    function TabGuns.init()
        TabGuns._status = "IMPLEMENTED"
        return true
    end
    function TabGuns.stop()
        TabGuns._status = "STOPPED"
        return true
    end
    function TabGuns.destroy()
        TabGuns._cards = {}
        TabGuns._selected = nil
        TabGuns._status = "DESTROYED"
        return true
    end
    function TabGuns.getStatus()
        return {
            name = TabGuns.Name,
            status = TabGuns._status,
            total = #HL.DataRegistry.getEntries("Guns"),
            matched = #TabGuns.search(),
            collected = HL.DataRegistry.collectedCount("GUNS"),
        }
    end

    HL.Tabs["GUNS"] = TabGuns
    registerModule("TabGuns", TabGuns)
end

do
    local TabFighting = {
        Name = "TabFighting",
        _query = "",
        _filter = "All",
        _selected = nil,
        _cards = {},
        _status = "NOT_STARTED",
    }

    function TabFighting.search(query, filter)
        return HL.DataRegistry.searchEntries("FightingStyles", query or TabFighting._query, "DataVerified", filter or TabFighting._filter)
    end

    local function refreshFighting()
        local res = TabFighting.search()
        local sel = TabFighting._selected
        if sel == nil and #res > 0 then
            sel = res[1]
        end
        if TabFighting._cards.stats then
            TabFighting._cards.stats:SetValue(
                string.format(
                    "Fighting Style (tên tra cứu): %d | Khớp lọc: %d | Đã luyện/ghi nhận (cục bộ): %d",
                    #HL.DataRegistry.getEntries("FightingStyles"),
                    #res,
                    HL.DataRegistry.collectedCount("FIGHTING")
                ),
                true
            )
        end
        if TabFighting._cards.detailLbl then
            if sel ~= nil then
                TabFighting._cards.detailLbl:SetValue(
                    HL.DataRegistry.formatEntry(sel)
                        .. "\nĐã ghi nhận cục bộ: "
                        .. (HL.DataRegistry.isCollected("FIGHTING", sel.Name) and "Có" or "Không"),
                    true
                )
            else
                TabFighting._cards.detailLbl:SetValue("Không có Fighting Style nào khớp bộ lọc.", true)
            end
        end
        if TabFighting._cards.drop and TabFighting._cards.drop.SetOptions then
            local opts = {}
            for i = 1, #res do
                opts[#opts + 1] = res[i].Name
            end
            if #opts == 0 then
                opts = { "(Không có kết quả)" }
            end
            TabFighting._cards.drop.SetOptions(opts)
        end
    end

    function TabFighting.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local sec = F.createSection({ parent = parent, title = "Fighting Style Center — tên tra cứu + tracker cục bộ", tabId = "FIGHTING" })
        TabFighting._cards.stats = F.createStatisticsCard({ parent = sec.Container, title = "Fighting Style Center", tabId = "FIGHTING" })
        F.createSearchBox({
            parent = sec.Container,
            title = "Tìm Fighting Style",
            tabId = "FIGHTING",
            placeholder = "Ví dụ: Godhuman, Electric, Dark...",
            callback = function(v)
                TabFighting._query = HL.StringHelper.trim(tostring(v or ""))
                TabFighting._selected = nil
                refreshFighting()
            end,
        })
        F.createDropdown({
            parent = sec.Container,
            title = "Lọc theo trạng thái xác minh",
            tabId = "FIGHTING",
            options = { "All", "UNVERIFIED", "PARTIALLY_VERIFIED" },
            default = "All",
            callback = function(v)
                TabFighting._filter = v
                TabFighting._selected = nil
                refreshFighting()
            end,
        })
        local opts = {}
        local all = HL.DataRegistry.getEntries("FightingStyles")
        for i = 1, #all do
            opts[#opts + 1] = all[i].Name
        end
        TabFighting._cards.drop = F.createDropdown({
            parent = sec.Container,
            title = "Chọn Fighting Style",
            tabId = "FIGHTING",
            options = opts,
            default = opts[1],
            callback = function(v)
                if v ~= "(Không có kết quả)" then
                    local list = HL.DataRegistry.getEntries("FightingStyles")
                    for i = 1, #list do
                        if list[i].Name == v then
                            TabFighting._selected = list[i]
                        end
                    end
                    refreshFighting()
                end
            end,
        })
        TabFighting._cards.detailLbl = F.createLabel({ parent = sec.Container, text = "", colorRole = "Text", tabId = "FIGHTING" })
        F.createButton({
            parent = sec.Container,
            title = "Ghi nhận Đã luyện / Bỏ ghi nhận (cục bộ)",
            tabId = "FIGHTING",
            accentRole = "Success",
            callback = function()
                if TabFighting._selected ~= nil then
                    HL.DataRegistry.toggleCollected("FIGHTING", TabFighting._selected.Name)
                end
                refreshFighting()
            end,
        })
        F.createButton({
            parent = sec.Container,
            title = "Sao chép thông tin Fighting Style đang chọn",
            tabId = "FIGHTING",
            accentRole = "Cyan",
            callback = function()
                if TabFighting._selected ~= nil then
                    HL.Utility.copyToClipboard(HL.DataRegistry.formatEntry(TabFighting._selected))
                end
            end,
        })
        refreshFighting()
    end

    function TabFighting.init()
        TabFighting._status = "IMPLEMENTED"
        return true
    end
    function TabFighting.stop()
        TabFighting._status = "STOPPED"
        return true
    end
    function TabFighting.destroy()
        TabFighting._cards = {}
        TabFighting._selected = nil
        TabFighting._status = "DESTROYED"
        return true
    end
    function TabFighting.getStatus()
        return {
            name = TabFighting.Name,
            status = TabFighting._status,
            total = #HL.DataRegistry.getEntries("FightingStyles"),
            matched = #TabFighting.search(),
            collected = HL.DataRegistry.collectedCount("FIGHTING"),
        }
    end

    HL.Tabs["FIGHTING"] = TabFighting
    registerModule("TabFighting", TabFighting)
end

do
    local TabAccessories = {
        Name = "TabAccessories",
        _query = "",
        _filter = "All",
        _selected = nil,
        _cards = {},
        _status = "NOT_STARTED",
    }

    function TabAccessories.search(query, filter)
        return HL.DataRegistry.searchEntries("Accessories", query or TabAccessories._query, "DataVerified", filter or TabAccessories._filter)
    end

    local function refreshAccessories()
        local res = TabAccessories.search()
        local sel = TabAccessories._selected
        if sel == nil and #res > 0 then
            sel = res[1]
        end
        if TabAccessories._cards.stats then
            TabAccessories._cards.stats:SetValue(
                string.format(
                    "Phụ kiện từ dữ liệu file: %d | Khớp lọc: %d | Đã sưu tầm (cục bộ): %d",
                    #HL.DataRegistry.getEntries("Accessories"),
                    #res,
                    HL.DataRegistry.collectedCount("ACCESSORIES")
                ),
                true
            )
        end
        if TabAccessories._cards.detailLbl then
            if sel ~= nil then
                TabAccessories._cards.detailLbl:SetValue(
                    HL.DataRegistry.formatEntry(sel)
                        .. "\nĐã sưu tầm cục bộ: "
                        .. (HL.DataRegistry.isCollected("ACCESSORIES", sel.Name) and "Có" or "Không"),
                    true
                )
            else
                TabAccessories._cards.detailLbl:SetValue("Không có phụ kiện nào khớp bộ lọc. Hiệu ứng là DATA NOT VERIFIED.", true)
            end
        end
        if TabAccessories._cards.drop and TabAccessories._cards.drop.SetOptions then
            local opts = {}
            for i = 1, #res do
                opts[#opts + 1] = res[i].Name
            end
            if #opts == 0 then
                opts = { "(Không có kết quả)" }
            end
            TabAccessories._cards.drop.SetOptions(opts)
        end
    end

    function TabAccessories.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local sec = F.createSection({ parent = parent, title = "Accessory Center — từ vật rơi Boss/Quest trong file", tabId = "ACCESSORIES" })
        TabAccessories._cards.stats = F.createStatisticsCard({ parent = sec.Container, title = "Accessory Center", tabId = "ACCESSORIES" })
        F.createSearchBox({
            parent = sec.Container,
            title = "Tìm phụ kiện",
            tabId = "ACCESSORIES",
            placeholder = "Ví dụ: Coat, Helmet, Scarf...",
            callback = function(v)
                TabAccessories._query = HL.StringHelper.trim(tostring(v or ""))
                TabAccessories._selected = nil
                refreshAccessories()
            end,
        })
        F.createDropdown({
            parent = sec.Container,
            title = "Lọc theo trạng thái xác minh",
            tabId = "ACCESSORIES",
            options = { "All", "PARTIALLY_VERIFIED", "UNVERIFIED" },
            default = "All",
            callback = function(v)
                TabAccessories._filter = v
                TabAccessories._selected = nil
                refreshAccessories()
            end,
        })
        local opts = {}
        local all = HL.DataRegistry.getEntries("Accessories")
        for i = 1, #all do
            opts[#opts + 1] = all[i].Name
        end
        TabAccessories._cards.drop = F.createDropdown({
            parent = sec.Container,
            title = "Chọn phụ kiện",
            tabId = "ACCESSORIES",
            options = opts,
            default = opts[1],
            callback = function(v)
                if v ~= "(Không có kết quả)" then
                    local list = HL.DataRegistry.getEntries("Accessories")
                    for i = 1, #list do
                        if list[i].Name == v then
                            TabAccessories._selected = list[i]
                        end
                    end
                    refreshAccessories()
                end
            end,
        })
        TabAccessories._cards.detailLbl = F.createLabel({ parent = sec.Container, text = "", colorRole = "Text", tabId = "ACCESSORIES" })
        F.createButton({
            parent = sec.Container,
            title = "Đánh dấu Đã sưu tầm / Chưa (cục bộ)",
            tabId = "ACCESSORIES",
            accentRole = "Success",
            callback = function()
                if TabAccessories._selected ~= nil then
                    HL.DataRegistry.toggleCollected("ACCESSORIES", TabAccessories._selected.Name)
                end
                refreshAccessories()
            end,
        })
        F.createButton({
            parent = sec.Container,
            title = "Sao chép thông tin phụ kiện đang chọn",
            tabId = "ACCESSORIES",
            accentRole = "Cyan",
            callback = function()
                if TabAccessories._selected ~= nil then
                    HL.Utility.copyToClipboard(HL.DataRegistry.formatEntry(TabAccessories._selected))
                end
            end,
        })
        refreshAccessories()
    end

    function TabAccessories.init()
        TabAccessories._status = "IMPLEMENTED"
        return true
    end
    function TabAccessories.stop()
        TabAccessories._status = "STOPPED"
        return true
    end
    function TabAccessories.destroy()
        TabAccessories._cards = {}
        TabAccessories._selected = nil
        TabAccessories._status = "DESTROYED"
        return true
    end
    function TabAccessories.getStatus()
        return {
            name = TabAccessories.Name,
            status = TabAccessories._status,
            total = #HL.DataRegistry.getEntries("Accessories"),
            matched = #TabAccessories.search(),
            collected = HL.DataRegistry.collectedCount("ACCESSORIES"),
        }
    end

    HL.Tabs["ACCESSORIES"] = TabAccessories
    registerModule("TabAccessories", TabAccessories)
end

do
    local TabMaterials = {
        Name = "TabMaterials",
        _query = "",
        _filter = "All",
        _selected = nil,
        _cards = {},
        _status = "NOT_STARTED",
    }

    function TabMaterials.search(query, filter)
        return HL.DataRegistry.searchEntries("Materials", query or TabMaterials._query, "DataVerified", filter or TabMaterials._filter)
    end

    local function refreshMaterials()
        local res = TabMaterials.search()
        local sel = TabMaterials._selected
        if sel == nil and #res > 0 then
            sel = res[1]
        end
        if TabMaterials._cards.stats then
            TabMaterials._cards.stats:SetValue(
                string.format(
                    "Nguyên liệu từ dữ liệu file: %d | Khớp lọc: %d | Đã ghi nhận (cục bộ): %d",
                    #HL.DataRegistry.getEntries("Materials"),
                    #res,
                    HL.DataRegistry.collectedCount("MATERIALS")
                ),
                true
            )
        end
        if TabMaterials._cards.detailLbl then
            if sel ~= nil then
                TabMaterials._cards.detailLbl:SetValue(
                    HL.DataRegistry.formatEntry(sel)
                        .. "\nĐã ghi nhận cục bộ: "
                        .. (HL.DataRegistry.isCollected("MATERIALS", sel.Name) and "Có" or "Không"),
                    true
                )
            else
                TabMaterials._cards.detailLbl:SetValue("Không có nguyên liệu nào khớp bộ lọc.", true)
            end
        end
        if TabMaterials._cards.drop and TabMaterials._cards.drop.SetOptions then
            local opts = {}
            for i = 1, #res do
                opts[#opts + 1] = res[i].Name
            end
            if #opts == 0 then
                opts = { "(Không có kết quả)" }
            end
            TabMaterials._cards.drop.SetOptions(opts)
        end
    end

    function TabMaterials.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local sec = F.createSection({ parent = parent, title = "Material Center — từ yêu cầu Cần câu/Boss trong file", tabId = "MATERIALS" })
        TabMaterials._cards.stats = F.createStatisticsCard({ parent = sec.Container, title = "Material Center", tabId = "MATERIALS" })
        F.createSearchBox({
            parent = sec.Container,
            title = "Tìm nguyên liệu",
            tabId = "MATERIALS",
            placeholder = "Ví dụ: Wooden, Mirror, Bones...",
            callback = function(v)
                TabMaterials._query = HL.StringHelper.trim(tostring(v or ""))
                TabMaterials._selected = nil
                refreshMaterials()
            end,
        })
        F.createDropdown({
            parent = sec.Container,
            title = "Lọc theo trạng thái xác minh",
            tabId = "MATERIALS",
            options = { "All", "PARTIALLY_VERIFIED", "UNVERIFIED" },
            default = "All",
            callback = function(v)
                TabMaterials._filter = v
                TabMaterials._selected = nil
                refreshMaterials()
            end,
        })
        local opts = {}
        local all = HL.DataRegistry.getEntries("Materials")
        for i = 1, #all do
            opts[#opts + 1] = all[i].Name
        end
        TabMaterials._cards.drop = F.createDropdown({
            parent = sec.Container,
            title = "Chọn nguyên liệu",
            tabId = "MATERIALS",
            options = opts,
            default = opts[1],
            callback = function(v)
                if v ~= "(Không có kết quả)" then
                    local list = HL.DataRegistry.getEntries("Materials")
                    for i = 1, #list do
                        if list[i].Name == v then
                            TabMaterials._selected = list[i]
                        end
                    end
                    refreshMaterials()
                end
            end,
        })
        TabMaterials._cards.detailLbl = F.createLabel({ parent = sec.Container, text = "", colorRole = "Text", tabId = "MATERIALS" })
        F.createButton({
            parent = sec.Container,
            title = "Đánh dấu Đã ghi nhận / Chưa (cục bộ)",
            tabId = "MATERIALS",
            accentRole = "Success",
            callback = function()
                if TabMaterials._selected ~= nil then
                    HL.DataRegistry.toggleCollected("MATERIALS", TabMaterials._selected.Name)
                end
                refreshMaterials()
            end,
        })
        F.createButton({
            parent = sec.Container,
            title = "Sao chép thông tin nguyên liệu đang chọn",
            tabId = "MATERIALS",
            accentRole = "Cyan",
            callback = function()
                if TabMaterials._selected ~= nil then
                    HL.Utility.copyToClipboard(HL.DataRegistry.formatEntry(TabMaterials._selected))
                end
            end,
        })
        refreshMaterials()
    end

    function TabMaterials.init()
        TabMaterials._status = "IMPLEMENTED"
        return true
    end
    function TabMaterials.stop()
        TabMaterials._status = "STOPPED"
        return true
    end
    function TabMaterials.destroy()
        TabMaterials._cards = {}
        TabMaterials._selected = nil
        TabMaterials._status = "DESTROYED"
        return true
    end
    function TabMaterials.getStatus()
        return {
            name = TabMaterials.Name,
            status = TabMaterials._status,
            total = #HL.DataRegistry.getEntries("Materials"),
            matched = #TabMaterials.search(),
            collected = HL.DataRegistry.collectedCount("MATERIALS"),
        }
    end

    HL.Tabs["MATERIALS"] = TabMaterials
    registerModule("TabMaterials", TabMaterials)
end

do
    local TabShop = {
        Name = "TabShop",
        _query = "",
        _filter = "All",
        _selected = nil,
        _history = {},
        _cards = {},
        _status = "NOT_STARTED",
    }

    function TabShop.stockSummary()
        local counts = { Common = 0, Uncommon = 0, Rare = 0, Legendary = 0, Mythical = 0 }
        local fruits = HL.Data.Fruits or {}
        for i = 1, #fruits do
            local r = fruits[i].Rarity
            if counts[r] ~= nil then
                counts[r] = counts[r] + 1
            end
        end
        return counts
    end

    function TabShop.search(query, filter)
        return HL.DataRegistry.searchEntries("Fruits", query or TabShop._query, "Rarity", filter or TabShop._filter)
    end

    local function refreshShop(recordHistory)
        local res = TabShop.search()
        local sel = TabShop._selected
        if sel == nil and #res > 0 then
            sel = res[1]
        end
        local st = TabShop.stockSummary()
        if TabShop._cards.stats then
            TabShop._cards.stats:SetValue(
                string.format(
                    "Fruit trong file: %d (Common %d · Uncommon %d · Rare %d · Legendary %d · Mythical %d) — KHÔNG phải tồn kho Dealer thật",
                    #HL.Data.Fruits,
                    st.Common,
                    st.Uncommon,
                    st.Rare,
                    st.Legendary,
                    st.Mythical
                ),
                true
            )
        end
        if TabShop._cards.detailLbl then
            if sel ~= nil then
                TabShop._cards.detailLbl:SetValue(
                    HL.DataRegistry.formatEntry(sel)
                        .. "\nBeli: "
                        .. tostring(sel.BeliPrice or "DATA NOT VERIFIED")
                        .. "\nRobux: "
                        .. tostring(sel.RobuxPrice or "DATA NOT VERIFIED")
                        .. "\nDealer stock hiện tại: DATA NOT VERIFIED",
                    true
                )
                if recordHistory then
                    TabShop._history[#TabShop._history + 1] = string.format("[%s] Xem Shop: %s", HL.TimeHelper.formatClock(), tostring(sel.Name))
                    if #TabShop._history > 20 then
                        table.remove(TabShop._history, 1)
                    end
                end
            else
                TabShop._cards.detailLbl:SetValue("Không có Fruit nào khớp bộ lọc. Giá/stock thật: DATA NOT VERIFIED.", true)
            end
        end
        if TabShop._cards.drop and TabShop._cards.drop.SetOptions then
            local opts = {}
            for i = 1, #res do
                opts[#opts + 1] = res[i].Name
            end
            if #opts == 0 then
                opts = { "(Không có kết quả)" }
            end
            TabShop._cards.drop.SetOptions(opts)
        end
        if TabShop._cards.histLbl then
            TabShop._cards.histLbl:SetValue(#TabShop._history > 0 and table.concat(TabShop._history, "\n") or "Lịch sử xem Shop: chưa có.", true)
        end
    end

    function TabShop.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local sec = F.createSection({ parent = parent, title = "Shop Center — Dealer thông tin chung (giá/stock DATA NOT VERIFIED)", tabId = "SHOP" })
        TabShop._cards.stats = F.createStatisticsCard({ parent = sec.Container, title = "Thống kê theo độ hiếm trong file", tabId = "SHOP" })
        F.createSearchBox({
            parent = sec.Container,
            title = "Tìm Fruit trong Shop reference",
            tabId = "SHOP",
            placeholder = "Ví dụ: Dough, Kitsune...",
            callback = function(v)
                TabShop._query = HL.StringHelper.trim(tostring(v or ""))
                TabShop._selected = nil
                refreshShop(false)
            end,
        })
        F.createDropdown({
            parent = sec.Container,
            title = "Lọc độ hiếm",
            tabId = "SHOP",
            options = { "All", "Common", "Uncommon", "Rare", "Legendary", "Mythical" },
            default = "All",
            callback = function(v)
                TabShop._filter = v
                TabShop._selected = nil
                refreshShop(false)
            end,
        })
        local opts = {}
        for i = 1, #HL.Data.Fruits do
            opts[#opts + 1] = HL.Data.Fruits[i].Name
        end
        TabShop._cards.drop = F.createDropdown({
            parent = sec.Container,
            title = "Chọn Fruit",
            tabId = "SHOP",
            options = opts,
            default = opts[1],
            callback = function(v)
                if v ~= "(Không có kết quả)" then
                    for i = 1, #HL.Data.Fruits do
                        if HL.Data.Fruits[i].Name == v then
                            TabShop._selected = HL.Data.Fruits[i]
                        end
                    end
                    refreshShop(true)
                end
            end,
        })
        TabShop._cards.detailLbl = F.createLabel({ parent = sec.Container, text = "", colorRole = "Text", tabId = "SHOP" })
        TabShop._cards.histLbl = F.createLabel({ parent = sec.Container, text = "Lịch sử xem Shop: chưa có.", colorRole = "Muted", tabId = "SHOP" })
        F.createButton({
            parent = sec.Container,
            title = "Sao chép thông tin Shop đang chọn (kèm DATA NOT VERIFIED)",
            tabId = "SHOP",
            accentRole = "Cyan",
            callback = function()
                if TabShop._selected ~= nil then
                    HL.Utility.copyToClipboard(HL.DataRegistry.formatEntry(TabShop._selected) .. "\nGiá/stock: DATA NOT VERIFIED")
                end
            end,
        })
        refreshShop(false)
    end

    function TabShop.init()
        TabShop._status = "IMPLEMENTED"
        return true
    end
    function TabShop.stop()
        TabShop._status = "STOPPED"
        return true
    end
    function TabShop.destroy()
        TabShop._cards = {}
        TabShop._history = {}
        TabShop._selected = nil
        TabShop._status = "DESTROYED"
        return true
    end
    function TabShop.getStatus()
        local st = TabShop.stockSummary()
        return { name = TabShop.Name, status = TabShop._status, totalFruits = #HL.Data.Fruits, stock = st, historyCount = #TabShop._history }
    end

    HL.Tabs["SHOP"] = TabShop
    registerModule("TabShop", TabShop)
end

do
    local TabMastery = {
        Name = "TabMastery",
        _type = "Fruit",
        _selected = nil,
        _cards = {},
        _status = "NOT_STARTED",
    }

    local TYPE_CATEGORY = { Fruit = "Fruits", Sword = "Swords", Gun = "Guns", FightingStyle = "FightingStyles" }
    local MASTERY_TARGET = 600

    local function loadStore()
        local root = HL.StateManager.get("ExtraTabsConfig")
        if type(root) ~= "table" then
            root = {}
        end
        if type(root.ApexMastery) ~= "table" then
            root.ApexMastery = {}
        end
        if type(root.ApexMasteryEntries) ~= "table" then
            root.ApexMasteryEntries = {}
        end
        return root
    end

    local function saveStore(root)
        HL.StateManager.set("ExtraTabsConfig", root, "TabMasteryApex")
    end

    function TabMastery.points()
        local root = loadStore()
        local m = root.ApexMastery
        return {
            Fruit = math.floor(tonumber(m.Fruit) or 0),
            Sword = math.floor(tonumber(m.Sword) or 0),
            Gun = math.floor(tonumber(m.Gun) or 0),
            Melee = math.floor(tonumber(m.Melee) or 0),
            FightingStyle = math.floor(tonumber(m.FightingStyle) or 0),
        }
    end

    function TabMastery.entryPoints(entryName)
        local root = loadStore()
        return math.floor(tonumber(root.ApexMasteryEntries[tostring(entryName or "")]) or 0)
    end

    function TabMastery.addPoint(masteryType)
        local t = tostring(masteryType or TabMastery._type)
        if t ~= "Fruit" and t ~= "Sword" and t ~= "Gun" and t ~= "Melee" and t ~= "FightingStyle" then
            return nil
        end
        local root = loadStore()
        root.ApexMastery[t] = (math.floor(tonumber(root.ApexMastery[t]) or 0)) + 1
        if TabMastery._selected ~= nil then
            local nm = TabMastery._selected.Name
            root.ApexMasteryEntries[nm] = (math.floor(tonumber(root.ApexMasteryEntries[nm]) or 0)) + 1
        end
        saveStore(root)
        if TabMastery.refresh then
            TabMastery.refresh()
        end
        return root.ApexMastery[t]
    end

    function TabMastery.resetType(masteryType)
        local t = tostring(masteryType or TabMastery._type)
        local root = loadStore()
        root.ApexMastery[t] = 0
        saveStore(root)
        if TabMastery.refresh then
            TabMastery.refresh()
        end
        return 0
    end

    function TabMastery.progress(masteryType)
        local p = TabMastery.points()
        local v = p[tostring(masteryType or TabMastery._type)] or 0
        return v, MASTERY_TARGET
    end

    local function refreshMasteryCenter()
        local p = TabMastery.points()
        local total = p.Fruit + p.Sword + p.Gun + p.Melee + p.FightingStyle
        if TabMastery._cards.stats then
            TabMastery._cards.stats:SetValue(
                string.format(
                    "Fruit %d · Sword %d · Gun %d · Melee %d · FightingStyle %d · Tổng %d | Mục tiêu tham chiếu %d (UNVERIFIED)",
                    p.Fruit,
                    p.Sword,
                    p.Gun,
                    p.Melee,
                    p.FightingStyle,
                    total,
                    MASTERY_TARGET
                ),
                true
            )
        end
        local cur, _target = TabMastery.progress(TabMastery._type)
        if TabMastery._cards.bar then
            TabMastery._cards.bar:SetValue(math.min(1, cur / MASTERY_TARGET), true)
        end
        if TabMastery._cards.detailLbl then
            if TabMastery._selected ~= nil then
                TabMastery._cards.detailLbl:SetValue(
                    HL.DataRegistry.formatEntry(TabMastery._selected)
                        .. string.format(
                            "\nĐiểm mục này (cục bộ): %d | Loại đang cộng: %s",
                            TabMastery.entryPoints(TabMastery._selected.Name),
                            TabMastery._type
                        ),
                    true
                )
            else
                TabMastery._cards.detailLbl:SetValue("Chọn mục bên dưới để gắn điểm mastery cục bộ. Melee không gắn theo mục.", true)
            end
        end
    end
    TabMastery.refresh = refreshMasteryCenter

    function TabMastery.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local sec = F.createSection({ parent = parent, title = "Mastery Center — tracker cục bộ (không cộng điểm trong game)", tabId = "MASTERY" })
        TabMastery._cards.stats = F.createStatisticsCard({ parent = sec.Container, title = "Điểm Mastery cục bộ", tabId = "MASTERY" })
        TabMastery._cards.bar = F.createProgressBar({
            parent = sec.Container,
            title = "Tiến độ loại đang chọn (mục tiêu tham chiếu 600 — UNVERIFIED)",
            tabId = "MASTERY",
            default = 0,
        })
        F.createDropdown({
            parent = sec.Container,
            title = "Loại Mastery",
            tabId = "MASTERY",
            options = { "Fruit", "Sword", "Gun", "Melee", "FightingStyle" },
            default = "Fruit",
            callback = function(v)
                TabMastery._type = v
                TabMastery._selected = nil
                if TabMastery._cards.itemDrop and TabMastery._cards.itemDrop.SetOptions then
                    local cat = TYPE_CATEGORY[v]
                    local opts = {}
                    if cat ~= nil then
                        local list = HL.DataRegistry.getEntries(cat)
                        for i = 1, #list do
                            opts[#opts + 1] = list[i].Name
                        end
                    end
                    if #opts == 0 then
                        opts = { "(theo loại)" }
                    end
                    TabMastery._cards.itemDrop.SetOptions(opts)
                end
                refreshMasteryCenter()
            end,
        })
        local fruitOpts = {}
        local fruits = HL.DataRegistry.getEntries("Fruits")
        for i = 1, #fruits do
            fruitOpts[#fruitOpts + 1] = fruits[i].Name
        end
        TabMastery._cards.itemDrop = F.createDropdown({
            parent = sec.Container,
            title = "Mục gắn điểm (theo loại)",
            tabId = "MASTERY",
            options = fruitOpts,
            default = fruitOpts[1],
            callback = function(v)
                local cat = TYPE_CATEGORY[TabMastery._type]
                if cat ~= nil and v ~= "(theo loại)" then
                    local list = HL.DataRegistry.getEntries(cat)
                    for i = 1, #list do
                        if list[i].Name == v then
                            TabMastery._selected = list[i]
                        end
                    end
                    refreshMasteryCenter()
                end
            end,
        })
        TabMastery._cards.detailLbl = F.createLabel({ parent = sec.Container, text = "", colorRole = "Text", tabId = "MASTERY" })
        F.createButton({
            parent = sec.Container,
            title = "Cộng 1 điểm Mastery cục bộ",
            tabId = "MASTERY",
            accentRole = "Success",
            callback = function()
                TabMastery.addPoint(TabMastery._type)
            end,
        })
        F.createButton({
            parent = sec.Container,
            title = "Đặt lại điểm loại đang chọn",
            tabId = "MASTERY",
            accentRole = "Error",
            callback = function()
                TabMastery.resetType(TabMastery._type)
            end,
        })
        refreshMasteryCenter()
    end

    function TabMastery.init()
        TabMastery._status = "IMPLEMENTED"
        return true
    end
    function TabMastery.stop()
        TabMastery._status = "STOPPED"
        return true
    end
    function TabMastery.destroy()
        TabMastery._cards = {}
        TabMastery._selected = nil
        TabMastery._status = "DESTROYED"
        return true
    end
    function TabMastery.getStatus()
        local p, target = TabMastery.progress(TabMastery._type)
        return { name = TabMastery.Name, status = TabMastery._status, type = TabMastery._type, points = p, target = target, totals = TabMastery.points() }
    end

    HL.Tabs["MASTERY"] = TabMastery
    registerModule("TabMastery", TabMastery)
end

do
    local TabInventory = {
        Name = "TabInventory",
        _query = "",
        _filter = "All",
        _cards = {},
        _status = "NOT_STARTED",
    }

    local CATEGORY_OPTIONS = { "All", "Fruits", "Fish", "Swords", "Guns", "FightingStyles", "Accessories", "Materials" }

    local function countTrue(map)
        local n = 0
        if type(map) == "table" then
            for _, v in pairs(map) do
                if v == true then
                    n = n + 1
                end
            end
        end
        return n
    end

    function TabInventory.summary()
        return {
            Fruits = {
                total = #HL.DataRegistry.getEntries("Fruits"),
                collected = countTrue(HL.StateManager.get("CollectedFruits")),
                favorites = countTrue(HL.StateManager.get("FavoriteFruits")),
            },
            Fish = { total = #HL.DataRegistry.getEntries("Fish"), collected = countTrue(HL.StateManager.get("CollectedFish")) },
            Swords = { total = #HL.DataRegistry.getEntries("Swords"), collected = HL.DataRegistry.collectedCount("SWORDS") },
            Guns = { total = #HL.DataRegistry.getEntries("Guns"), collected = HL.DataRegistry.collectedCount("GUNS") },
            FightingStyles = { total = #HL.DataRegistry.getEntries("FightingStyles"), collected = HL.DataRegistry.collectedCount("FIGHTING") },
            Accessories = { total = #HL.DataRegistry.getEntries("Accessories"), collected = HL.DataRegistry.collectedCount("ACCESSORIES") },
            Materials = { total = #HL.DataRegistry.getEntries("Materials"), collected = HL.DataRegistry.collectedCount("MATERIALS") },
        }
    end

    function TabInventory.searchAll(query, category)
        local q = HL.StringHelper.trim(tostring(query or ""))
        local cat = tostring(category or "All")
        local out = {}
        for ci = 1, #CATEGORY_OPTIONS do
            local c = CATEGORY_OPTIONS[ci]
            if c ~= "All" and (cat == "All" or cat == c) then
                local res = HL.DataRegistry.searchEntries(c, q, nil, nil)
                for i = 1, #res do
                    out[#out + 1] = { category = c, entry = res[i] }
                end
            end
        end
        return out
    end

    local function refreshInventory()
        local s = TabInventory.summary()
        if TabInventory._cards.stats then
            TabInventory._cards.stats:SetValue(
                string.format(
                    "Fruit %d/%d · Fish %d/%d · Sword %d/%d · Gun %d/%d · Fighting %d/%d · Accessory %d/%d · Material %d/%d (sưu tầm cục bộ)",
                    s.Fruits.collected,
                    s.Fruits.total,
                    s.Fish.collected,
                    s.Fish.total,
                    s.Swords.collected,
                    s.Swords.total,
                    s.Guns.collected,
                    s.Guns.total,
                    s.FightingStyles.collected,
                    s.FightingStyles.total,
                    s.Accessories.collected,
                    s.Accessories.total,
                    s.Materials.collected,
                    s.Materials.total
                ),
                true
            )
        end
        if TabInventory._cards.resultLbl then
            local res = TabInventory.searchAll(TabInventory._query, TabInventory._filter)
            if #res == 0 then
                TabInventory._cards.resultLbl:SetValue(
                    "Không có mục nào khớp. Inventory chỉ ghi nhận lựa chọn cục bộ của người dùng.",
                    true
                )
            else
                local lines = {}
                local cap = math.min(#res, 40)
                for i = 1, cap do
                    local e = res[i].entry
                    lines[#lines + 1] = string.format("[%s] %s (%s)", res[i].category, tostring(e.Name), tostring(e.DataVerified or "UNVERIFIED"))
                end
                if #res > cap then
                    lines[#lines + 1] = string.format("… và %d mục nữa (tổng %d).", #res - cap, #res)
                end
                TabInventory._cards.resultLbl:SetValue(table.concat(lines, "\n"), true)
            end
        end
    end
    TabInventory.refresh = refreshInventory

    function TabInventory.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local sec = F.createSection({ parent = parent, title = "Inventory — tổng hợp sưu tầm cục bộ mọi hạng mục", tabId = "INVENTORY" })
        TabInventory._cards.stats = F.createStatisticsCard({ parent = sec.Container, title = "Thống kê Inventory cục bộ", tabId = "INVENTORY" })
        F.createSearchBox({
            parent = sec.Container,
            title = "Tìm trong Inventory",
            tabId = "INVENTORY",
            placeholder = "Ví dụ: Saber, Dough, Coat...",
            callback = function(v)
                TabInventory._query = HL.StringHelper.trim(tostring(v or ""))
                refreshInventory()
            end,
        })
        F.createDropdown({
            parent = sec.Container,
            title = "Hạng mục",
            tabId = "INVENTORY",
            options = CATEGORY_OPTIONS,
            default = "All",
            callback = function(v)
                TabInventory._filter = v
                refreshInventory()
            end,
        })
        TabInventory._cards.resultLbl = F.createLabel({ parent = sec.Container, text = "", colorRole = "Text", tabId = "INVENTORY" })
        F.createButton({
            parent = sec.Container,
            title = "Làm mới Inventory",
            tabId = "INVENTORY",
            accentRole = "Cyan",
            callback = refreshInventory,
        })
        F.createButton({
            parent = sec.Container,
            title = "Sao chép thống kê Inventory (JSON cục bộ)",
            tabId = "INVENTORY",
            callback = function()
                local json, err = HL.ConfigManager.jsonEncode(TabInventory.summary())
                if json == nil then
                    HL.NotificationManager.push({ title = "Inventory", message = "Lỗi JSON: " .. tostring(err), type = "ERROR" })
                else
                    HL.Utility.copyToClipboard(json)
                end
            end,
        })
        refreshInventory()
    end

    function TabInventory.init()
        TabInventory._status = "IMPLEMENTED"
        return true
    end
    function TabInventory.stop()
        TabInventory._status = "STOPPED"
        return true
    end
    function TabInventory.destroy()
        TabInventory._cards = {}
        TabInventory._status = "DESTROYED"
        return true
    end
    function TabInventory.getStatus()
        return { name = TabInventory.Name, status = TabInventory._status, summary = TabInventory.summary() }
    end

    HL.Tabs["INVENTORY"] = TabInventory
    registerModule("TabInventory", TabInventory)
end

-- ============================================================================
-- APEX-K. KEY SYSTEM (Liminal server — verify qua HTTPS, heartbeat 25s)
-- Endpoint đã kiểm chứng thật 2026-12-13: GET /api/verify?key=&hwid=&nonce=
-- &user=&exec=&product= -> JSON {status, valid, reason[, sig, ts]}.
-- Bảo mật: KHÔNG nhúng CLIENT_SIGN_KEY/admin secret vào source. Sign key do
-- người dùng (admin server) tự nhập ở tab KEYS và chỉ lưu trong file cấu hình
-- cục bộ của executor. Không có HttpService (headless) -> trạng thái
-- SERVER_UNAVAILABLE, không khóa giao diện.
-- ============================================================================
do
    local KeySystem = {
        Name = "KeySystem",
        _status = "NOT_STARTED",
        _lastResult = nil,
        _heartbeatLoop = nil,
    }

    KeySystem.DEFAULT_BASE_URL = "https://liminal-key.gojosatoru0184847.workers.dev"

    -- ---------- SHA-256 / HMAC-SHA256 thuần Lua (test vector trong harness) ----------
    local function bxor32(a, b)
        local r, bit = 0, 1
        a, b = a or 0, b or 0
        while a > 0 or b > 0 do
            local ab, bb = a % 2, b % 2
            if ab ~= bb then
                r = r + bit
            end
            a = (a - ab) / 2
            b = (b - bb) / 2
            bit = bit * 2
        end
        return r
    end
    local function band32(a, b)
        local r, bit = 0, 1
        while a > 0 and b > 0 do
            local ab, bb = a % 2, b % 2
            if ab == 1 and bb == 1 then
                r = r + bit
            end
            a = (a - ab) / 2
            b = (b - bb) / 2
            bit = bit * 2
        end
        return r
    end
    local function bnot32(a)
        return 4294967295 - a
    end
    local function rotr32(x, n)
        local p = 2 ^ n
        return math.floor(x / p) + (x % p) * (2 ^ (32 - n))
    end
    local function shr32(x, n)
        return math.floor(x / (2 ^ n))
    end
    local function mod32(x)
        return x % 4294967296
    end

    local SHA256_K = {
        0x428a2f98,
        0x71374491,
        0xb5c0fbcf,
        0xe9b5dba5,
        0x3956c25b,
        0x59f111f1,
        0x923f82a4,
        0xab1c5ed5,
        0xd807aa98,
        0x12835b01,
        0x243185be,
        0x550c7dc3,
        0x72be5d74,
        0x80deb1fe,
        0x9bdc06a7,
        0xc19bf174,
        0xe49b69c1,
        0xefbe4786,
        0x0fc19dc6,
        0x240ca1cc,
        0x2de92c6f,
        0x4a7484aa,
        0x5cb0a9dc,
        0x76f988da,
        0x983e5152,
        0xa831c66d,
        0xb00327c8,
        0xbf597fc7,
        0xc6e00bf3,
        0xd5a79147,
        0x06ca6351,
        0x14292967,
        0x27b70a85,
        0x2e1b2138,
        0x4d2c6dfc,
        0x53380d13,
        0x650a7354,
        0x766a0abb,
        0x81c2c92e,
        0x92722c85,
        0xa2bfe8a1,
        0xa81a664b,
        0xc24b8b70,
        0xc76c51a3,
        0xd192e819,
        0xd6990624,
        0xf40e3585,
        0x106aa070,
        0x19a4c116,
        0x1e376c08,
        0x2748774c,
        0x34b0bcb5,
        0x391c0cb3,
        0x4ed8aa4a,
        0x5b9cca4f,
        0x682e6ff3,
        0x748f82ee,
        0x78a5636f,
        0x84c87814,
        0x8cc70208,
        0x90befffa,
        0xa4506ceb,
        0xbef9a3f7,
        0xc67178f2,
    }

    local function sha256Bytes(msg)
        local h = { 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19 }
        local bytes = {}
        for i = 1, #msg do
            bytes[i] = string.byte(msg, i)
        end
        local bitLen = #msg * 8
        bytes[#bytes + 1] = 0x80
        while (#bytes % 64) ~= 56 do
            bytes[#bytes + 1] = 0
        end
        for shift = 56, 0, -8 do
            local byteVal = math.floor(bitLen / (2 ^ shift)) % 256
            bytes[#bytes + 1] = byteVal
        end
        local w = {}
        for chunkStart = 1, #bytes, 64 do
            for t = 0, 15 do
                local i = chunkStart + t * 4
                w[t] = bytes[i] * 16777216 + bytes[i + 1] * 65536 + bytes[i + 2] * 256 + bytes[i + 3]
            end
            for t = 16, 63 do
                local s0 = bxor32(bxor32(rotr32(w[t - 15], 7), rotr32(w[t - 15], 18)), shr32(w[t - 15], 3))
                local s1 = bxor32(bxor32(rotr32(w[t - 2], 17), rotr32(w[t - 2], 19)), shr32(w[t - 2], 10))
                w[t] = mod32(w[t - 16] + s0 + w[t - 7] + s1)
            end
            local a, b, c, d, e, f, g, hh = h[1], h[2], h[3], h[4], h[5], h[6], h[7], h[8]
            for t = 0, 63 do
                local s1 = bxor32(bxor32(rotr32(e, 6), rotr32(e, 11)), rotr32(e, 25))
                -- Ch, Maj dùng band/bnot/bxor theo đúng công thức SHA-256.
                local ch = bxor32(band32(e, f), band32(bnot32(e), g))
                local temp1 = mod32(hh + s1 + ch + SHA256_K[t + 1] + w[t])
                local s0b = bxor32(bxor32(rotr32(a, 2), rotr32(a, 13)), rotr32(a, 22))
                local maj = bxor32(bxor32(band32(a, b), band32(a, c)), band32(b, c))
                local temp2 = mod32(s0b + maj)
                hh = g
                g = f
                f = e
                e = mod32(d + temp1)
                d = c
                c = b
                b = a
                a = mod32(temp1 + temp2)
            end
            h[1] = mod32(h[1] + a)
            h[2] = mod32(h[2] + b)
            h[3] = mod32(h[3] + c)
            h[4] = mod32(h[4] + d)
            h[5] = mod32(h[5] + e)
            h[6] = mod32(h[6] + f)
            h[7] = mod32(h[7] + g)
            h[8] = mod32(h[8] + hh)
        end
        local out = {}
        for i = 1, 8 do
            local v = h[i]
            out[#out + 1] = string.char(math.floor(v / 16777216) % 256, math.floor(v / 65536) % 256, math.floor(v / 256) % 256, v % 256)
        end
        return table.concat(out)
    end

    local function toHex(bin)
        local parts = {}
        for i = 1, #bin do
            parts[#parts + 1] = string.format("%02x", string.byte(bin, i))
        end
        return table.concat(parts)
    end

    function KeySystem.sha256Hex(msg)
        return toHex(sha256Bytes(tostring(msg or "")))
    end

    function KeySystem.hmacSha256Hex(key, msg)
        local k = tostring(key or "")
        if #k > 64 then
            k = sha256Bytes(k)
        end
        local keyBlock = {}
        for i = 1, 64 do
            keyBlock[i] = string.byte(k, i) or 0
        end
        local ipad, opad = {}, {}
        for i = 1, 64 do
            ipad[i] = string.char(bxor32(keyBlock[i], 0x36))
            opad[i] = string.char(bxor32(keyBlock[i], 0x5c))
        end
        local inner = sha256Bytes(table.concat(ipad) .. tostring(msg or ""))
        return toHex(sha256Bytes(table.concat(opad) .. inner))
    end

    -- ---------- HWID / nonce / URL ----------
    local function fnvHex(text, seed, rounds)
        local hash = seed or 2166136261
        local s = tostring(text or "")
        for _r = 1, (rounds or 1) do
            for i = 1, #s do
                local b = string.byte(s, i)
                hash = bxor32(hash, b)
                hash = mod32(hash * 16777619)
                hash = bxor32(hash, math.floor(hash / 65536))
            end
        end
        return string.format("%08x", hash % 4294967296)
    end

    function KeySystem.getHwid()
        local snap = HL.Utility.readPlayerSnapshot()
        local material = tostring(snap.UserId or "unknown")
            .. "|"
            .. tostring(snap.PlayerName or "unknown")
            .. "|"
            .. tostring(snap.PlaceId or "0")
            .. "|HL_TEAM_KEY"
        return fnvHex(material, 2166136261, 2)
            .. fnvHex(material, 42424242, 3)
            .. fnvHex(material .. "x", 305419896, 2)
            .. fnvHex(material .. "y", 2596069104, 2)
    end

    local function makeNonce()
        local a = math.floor((os.clock() % 1) * 1000000)
        local b = math.random(0, 999999999)
        local t = os.time()
        return string.format("%08x-%04x-4%03x-%04x-%08x%04x", t % 4294967296, a % 65536, b % 4096, (b % 16384) + 32768, b % 4294967296, a % 65536)
    end

    local function urlEncode(text)
        local s = tostring(text or "")
        s = string.gsub(s, "([^%w%-_%.~])", function(c)
            return string.format("%%%02X", string.byte(c))
        end)
        return s
    end
    KeySystem.urlEncode = urlEncode

    function KeySystem.getBaseUrl()
        local cfg = tostring(HL.StateManager.get("KeyServerBaseURL", KeySystem.DEFAULT_BASE_URL) or "")
        if cfg == "" then
            cfg = KeySystem.DEFAULT_BASE_URL
        end
        cfg = string.gsub(cfg, "/+$", "")
        return cfg
    end

    function KeySystem.buildVerifyUrl(keyValue, hwid, nonce)
        local snap = HL.Utility.readPlayerSnapshot()
        local params = {
            "key=" .. urlEncode(string.upper(tostring(keyValue or ""))),
            "hwid=" .. urlEncode(tostring(hwid or KeySystem.getHwid())),
            "nonce=" .. urlEncode(tostring(nonce or makeNonce())),
            "user=" .. urlEncode(tostring(snap.PlayerName or "Unknown")),
            "exec=LUA",
            "product=lua",
        }
        return KeySystem.getBaseUrl() .. "/api/verify?" .. table.concat(params, "&")
    end

    local function httpGetJson(url)
        local http = HL.Environment.getService("HttpService")
        if http == nil or type(http.GetAsync) ~= "function" then
            return nil, "NO_HTTP_SERVICE"
        end
        local ok, body = pcall(function()
            return http:GetAsync(url)
        end)
        if not ok or type(body) ~= "string" then
            return nil, "HTTP_ERROR: " .. tostring(body)
        end
        local decoded, decErr = HL.ConfigManager.jsonDecode(body)
        if decoded == nil then
            return nil, "BAD_JSON: " .. tostring(decErr)
        end
        return decoded, nil
    end

    local function httpPostJson(url, payloadTable)
        local http = HL.Environment.getService("HttpService")
        if http == nil or type(http.PostAsync) ~= "function" then
            return nil, "NO_HTTP_SERVICE"
        end
        local bodyJson, encErr = HL.ConfigManager.jsonEncode(payloadTable)
        if bodyJson == nil then
            return nil, "ENCODE_ERROR: " .. tostring(encErr)
        end
        local contentType = HL.Environment.EnumItem("HttpContentType", "ApplicationJson", "ApplicationJson")
        local ok, body = pcall(function()
            return http:PostAsync(url, bodyJson, contentType)
        end)
        if not ok then
            return nil, "HTTP_ERROR: " .. tostring(body)
        end
        if type(body) == "string" and body ~= "" then
            local decoded = HL.ConfigManager.jsonDecode(body)
            if decoded ~= nil then
                return decoded, nil
            end
        end
        return { status = "posted" }, nil
    end

    -- Kiểm tra chữ ký HMAC nếu server trả sig và người dùng đã nhập sign key cục bộ.
    function KeySystem.checkSignature(keyValue, hwid, nonce, ts, sigHex)
        local signKey = tostring(HL.StateManager.get("KeyClientSignKey", "") or "")
        if signKey == "" then
            return nil, "NO_SIGN_KEY"
        end
        local msg = "ver|"
            .. tostring(nonce or "")
            .. "|"
            .. string.upper(tostring(keyValue or ""))
            .. "|"
            .. tostring(hwid or "")
            .. "|1|0|"
            .. tostring(ts or "")
        local expected = KeySystem.hmacSha256Hex(signKey, msg)
        if string.lower(tostring(sigHex or "")) == expected then
            return true, nil
        end
        return false, "SIGNATURE_MISMATCH"
    end

    function KeySystem.verify(keyValue)
        local key = HL.StringHelper.trim(tostring(keyValue or HL.StateManager.get("KeyValue", "") or ""))
        if key == "" then
            KeySystem._lastResult = { status = "EMPTY_KEY", valid = false }
            return KeySystem._lastResult
        end
        local hwid = KeySystem.getHwid()
        local nonce = makeNonce()
        local url = KeySystem.buildVerifyUrl(key, hwid, nonce)
        local decoded, err = httpGetJson(url)
        if decoded == nil then
            KeySystem._lastResult = { status = "SERVER_UNAVAILABLE", valid = false, reason = err }
            return KeySystem._lastResult
        end
        local valid = decoded.valid == true
        local result = {
            status = tostring(decoded.status or (valid and "ok" or "error")),
            valid = valid,
            reason = decoded.reason,
            expiresAt = decoded.expires_at or decoded.expiresAt,
            hwid = hwid,
            checkedAt = HL.TimeHelper.formatClock(),
            signature = "UNCHECKED",
        }
        if valid and decoded.sig ~= nil then
            local sigOk, sigErr = KeySystem.checkSignature(key, hwid, nonce, decoded.ts, decoded.sig)
            if sigOk == true then
                result.signature = "VERIFIED"
            elseif sigOk == false then
                result.signature = "MISMATCH"
                result.valid = false
                result.reason = sigErr
            else
                result.signature = "UNCHECKED_NO_SIGN_KEY"
            end
        end
        KeySystem._lastResult = result
        if result.valid then
            HL.StateManager.set("KeyValue", key, "KeySystem")
            -- Chặn race: nếu PANIC/SAFE_STATE xảy ra trong lúc chờ HTTP, không dựng lại heartbeat.
            if not HL.Runtime.SafeState and not HL.Runtime.Destroyed then
                KeySystem.startHeartbeat()
            end
        end
        return result
    end

    function KeySystem.startHeartbeat()
        if HL.Runtime.SafeState or HL.Runtime.Destroyed then
            return false
        end
        if KeySystem._heartbeatLoop ~= nil and KeySystem._heartbeatLoop:isRunning() then
            return true
        end
        KeySystem._heartbeatLoop = HL.Utility.LoopManager.createLoop("KeyHeartbeat", "KeySystem", 25, function()
            local key = tostring(HL.StateManager.get("KeyValue", "") or "")
            if key == "" then
                return
            end
            local snap = HL.Utility.readPlayerSnapshot()
            httpPostJson(KeySystem.getBaseUrl() .. "/api/heartbeat", {
                hwid = KeySystem.getHwid(),
                key = key,
                username = tostring(snap.PlayerName or "Unknown"),
                executor = "LUA",
                product = "lua",
                mode = "Script",
            })
        end)
        KeySystem._heartbeatLoop:start()
        return true
    end

    function KeySystem.stopHeartbeat()
        if KeySystem._heartbeatLoop ~= nil then
            KeySystem._heartbeatLoop:stop()
            KeySystem._heartbeatLoop = nil
        end
        return true
    end

    function KeySystem.checkOnStartup()
        if HL.StateManager.get("KeyVerificationEnabled", true) == false then
            return { status = "DISABLED", valid = false }
        end
        local http = HL.Environment.getService("HttpService")
        if http == nil then
            return { status = "SERVER_UNAVAILABLE", valid = false }
        end
        return KeySystem.verify(tostring(HL.StateManager.get("KeyValue", "") or ""))
    end

    function KeySystem.getStatus()
        return {
            name = KeySystem.Name,
            status = KeySystem._status,
            baseUrl = KeySystem.getBaseUrl(),
            hwid = KeySystem.getHwid(),
            lastResult = KeySystem._lastResult,
            heartbeatRunning = (KeySystem._heartbeatLoop ~= nil and KeySystem._heartbeatLoop:isRunning() == true),
            hasSavedKey = tostring(HL.StateManager.get("KeyValue", "") or "") ~= "",
            sendsEnabled = HL.Environment.getService("HttpService") ~= nil,
        }
    end

    function KeySystem.init()
        KeySystem._status = "IMPLEMENTED"
        return true
    end

    function KeySystem.stop()
        KeySystem.stopHeartbeat()
        KeySystem._status = "STOPPED"
        return true
    end

    function KeySystem.destroy()
        KeySystem.stopHeartbeat()
        KeySystem._lastResult = nil
        KeySystem._status = "DESTROYED"
        return true
    end

    registerModule("KeySystem", KeySystem)
end

do
    local TabKeys = {
        Name = "TabKeys",
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function refreshKeys()
        local st = HL.KeySystem.getStatus()
        local last = st.lastResult
        if TabKeys._cards.stats then
            local lastText = "Chưa kiểm tra trong phiên này"
            if type(last) == "table" then
                lastText = string.format(
                    "valid=%s | status=%s | reason=%s | chữ ký=%s | %s",
                    tostring(last.valid),
                    tostring(last.status),
                    tostring(last.reason or "-"),
                    tostring(last.signature or "-"),
                    tostring(last.checkedAt or "")
                )
            end
            TabKeys._cards.stats:SetValue(string.format("Server: %s\nHWID của bạn: %s\n%s", tostring(st.baseUrl), tostring(st.hwid), lastText), true)
        end
    end
    TabKeys.refresh = refreshKeys

    function TabKeys.verifyKey()
        local key = ""
        if TabKeys._cards.keyBox ~= nil and TabKeys._cards.keyBox.GetValue ~= nil then
            key = tostring(TabKeys._cards.keyBox:GetValue() or "")
        end
        if TabKeys._cards.signBox ~= nil and TabKeys._cards.signBox.GetValue ~= nil then
            local sk = tostring(TabKeys._cards.signBox:GetValue() or "")
            if sk ~= "" then
                HL.StateManager.set("KeyClientSignKey", sk, "TabKeys")
            end
        end
        local res = HL.KeySystem.verify(key)
        refreshKeys()
        if res.valid then
            HL.NotificationManager.push({ title = "HL TEAM Key", message = "Key hợp lệ — heartbeat 25s đã bật", type = "SUCCESS" })
            if HL.ConfigManager ~= nil then
                pcall(function()
                    HL.ConfigManager.save()
                end)
            end
        else
            local msg = res.status == "SERVER_UNAVAILABLE"
                    and "Không gọi được server (headless/trình chạy không có HttpService) — chưa xác thực được key."
                or ("Key chưa hợp lệ: " .. tostring(res.reason or res.status))
            HL.NotificationManager.push({ title = "HL TEAM Key", message = msg, type = "WARN" })
        end
        return res
    end

    function TabKeys.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local sec = F.createSection({ parent = parent, title = "HL TEAM Key — Liminal Server", tabId = "KEYS" })
        TabKeys._cards.stats = F.createStatisticsCard({ parent = sec.Container, title = "Trạng thái Key / Server", tabId = "KEYS" })
        TabKeys._cards.keyBox = F.createTextBox({
            parent = sec.Container,
            title = "Nhập Key HL TEAM",
            tabId = "KEYS",
            placeholder = "Dán key do admin cấp...",
            default = tostring(HL.StateManager.get("KeyValue", "") or ""),
        })
        TabKeys._cards.signBox = F.createTextBox({
            parent = sec.Container,
            title = "CLIENT_SIGN_KEY (tùy chọn, không bắt buộc)",
            tabId = "KEYS",
            placeholder = "Chỉ nhập khi admin cung cấp — lưu cục bộ, không có trong source",
        })
        F.createButton({
            parent = sec.Container,
            title = "Xác thực Key & Lưu cấu hình",
            tabId = "KEYS",
            accentRole = "Success",
            callback = function()
                HL.Environment.taskSpawn(function()
                    TabKeys.verifyKey()
                end)
            end,
        })
        F.createButton({
            parent = sec.Container,
            title = "Sao chép HWID của tôi",
            tabId = "KEYS",
            accentRole = "Cyan",
            callback = function()
                HL.Utility.copyToClipboard(HL.KeySystem.getHwid())
                HL.NotificationManager.push({ title = "HWID", message = "Đã sao chép HWID để gửi admin khi cần bind key", type = "INFO" })
            end,
        })
        F.createButton({
            parent = sec.Container,
            title = "Xóa Key đã lưu trên máy này",
            tabId = "KEYS",
            accentRole = "Error",
            callback = function()
                HL.KeySystem.stopHeartbeat()
                HL.StateManager.set("KeyValue", "", "TabKeys")
                HL.KeySystem._lastResult = nil
                refreshKeys()
            end,
        })
        F.createLabel({
            parent = sec.Container,
            text = "Admin quản lý/tạo key tại trang quản trị Liminal của HL TEAM. Script chỉ gọi /api/verify và /api/heartbeat tới máy chủ đã cấu hình; URL admin không nằm trong source.",
            colorRole = "Muted",
            tabId = "KEYS",
        })
        refreshKeys()
    end

    function TabKeys.init()
        TabKeys._status = "IMPLEMENTED"
        return true
    end
    function TabKeys.stop()
        TabKeys._status = "STOPPED"
        return true
    end
    function TabKeys.destroy()
        TabKeys._cards = {}
        TabKeys._status = "DESTROYED"
        return true
    end
    function TabKeys.getStatus()
        local st = HL.KeySystem.getStatus()
        return { name = TabKeys.Name, status = TabKeys._status, hwid = st.hwid, lastResult = st.lastResult, hasSavedKey = st.hasSavedKey }
    end

    HL.Tabs["KEYS"] = TabKeys
    registerModule("TabKeys", TabKeys)
end

-- ============================================================================
-- TAB MỞ RỘNG v4.6.0: ROUTE PLANNER / TRADE JOURNAL / SPAWN TIMERS / BUILD PLANNER
-- Companion hợp lệ: lập lộ trình theo dữ liệu trong file, nhật ký giao dịch do
-- người dùng tự ghi, bộ đếm thời gian do người dùng tự đặt (respawn thật là
-- DATA NOT VERIFIED), và các build điểm tự lưu cục bộ.
-- ============================================================================
do
    local TabRoutePlanner = {
        Name = "TabRoutePlanner",
        _from = 1,
        _to = 100,
        _cards = {},
        _status = "NOT_STARTED",
    }

    function TabRoutePlanner.buildRoute(fromLevel, toLevel)
        local lo = math.floor(tonumber(fromLevel) or 1)
        local hi = math.floor(tonumber(toLevel) or lo)
        if hi < lo then
            lo, hi = hi, lo
        end
        local bosses = {}
        local bossList = HL.Data.Bosses or {}
        for i = 1, #bossList do
            local blv = tonumber(bossList[i].Level)
            if blv ~= nil and blv > lo and blv <= hi then
                bosses[#bosses + 1] = bossList[i]
            end
        end
        table.sort(bosses, function(a, b)
            return (tonumber(a.Level) or 0) < (tonumber(b.Level) or 0)
        end)
        local islands = {}
        local islandList = HL.Data.Islands or {}
        for i = 1, #islandList do
            local low = tonumber(string.match(tostring(islandList[i].LevelRange or ""), "%d+"))
            if low ~= nil and low > lo and low <= hi then
                islands[#islands + 1] = islandList[i]
            end
        end
        table.sort(islands, function(a, b)
            local la = tonumber(string.match(tostring(a.LevelRange or ""), "%d+")) or 0
            local lb = tonumber(string.match(tostring(b.LevelRange or ""), "%d+")) or 0
            return la < lb
        end)
        return { from = lo, to = hi, bosses = bosses, islands = islands }
    end

    function TabRoutePlanner.routeText(fromLevel, toLevel)
        local route = TabRoutePlanner.buildRoute(fromLevel, toLevel)
        local lines = {
            string.format("LO TRINH Lv%d -> Lv%d", route.from, route.to),
            "Dao/Boss mo khoa (theo du lieu trong file):",
        }
        for i = 1, #route.islands do
            lines[#lines + 1] =
                string.format("- Dao: %s (%s, Lv %s)", tostring(route.islands[i].Sea), tostring(route.islands[i].Name), tostring(route.islands[i].LevelRange))
        end
        for i = 1, #route.bosses do
            lines[#lines + 1] =
                string.format("- Boss: %s (Lv%s, %s)", tostring(route.bosses[i].Name), tostring(route.bosses[i].Level), tostring(route.bosses[i].Location))
        end
        if #route.islands == 0 and #route.bosses == 0 then
            lines[#lines + 1] = "- Khong co moc nao trong khoang nay theo du lieu hien co."
        end
        lines[#lines + 1] = "HP/Respawn/CFrame: DATA NOT VERIFIED neu co hien thi o tab BOSS."
        return table.concat(lines, "\n"), route
    end

    local function refreshRoute()
        local text, route = TabRoutePlanner.routeText(TabRoutePlanner._from, TabRoutePlanner._to)
        if TabRoutePlanner._cards.stats then
            TabRoutePlanner._cards.stats:SetValue(
                string.format("Lv%d -> Lv%d | %d dao | %d Boss trong khoang", route.from, route.to, #route.islands, #route.bosses),
                true
            )
        end
        if TabRoutePlanner._cards.resultLbl then
            TabRoutePlanner._cards.resultLbl:SetValue(text, true)
        end
    end
    TabRoutePlanner.refresh = refreshRoute

    function TabRoutePlanner.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local sec =
            F.createSection({ parent = parent, title = "Route Planner — lộ trình theo cấp độ (dữ liệu trong file)", tabId = "ROUTE_PLANNER" })
        TabRoutePlanner._cards.stats = F.createStatisticsCard({ parent = sec.Container, title = "Kết quả lộ trình", tabId = "ROUTE_PLANNER" })
        F.createSlider({
            parent = sec.Container,
            title = "Cấp độ hiện tại (từ)",
            tabId = "ROUTE_PLANNER",
            min = 1,
            max = 2600,
            step = 10,
            default = 1,
            callback = function(v)
                TabRoutePlanner._from = math.floor(tonumber(v) or 1)
                refreshRoute()
            end,
        })
        F.createSlider({
            parent = sec.Container,
            title = "Cấp độ đích (đến)",
            tabId = "ROUTE_PLANNER",
            min = 1,
            max = 2600,
            step = 10,
            default = 100,
            callback = function(v)
                TabRoutePlanner._to = math.floor(tonumber(v) or TabRoutePlanner._from)
                refreshRoute()
            end,
        })
        TabRoutePlanner._cards.resultLbl = F.createLabel({ parent = sec.Container, text = "", colorRole = "Text", tabId = "ROUTE_PLANNER", height = 180 })
        F.createButton({
            parent = sec.Container,
            title = "Sao chép lộ trình",
            tabId = "ROUTE_PLANNER",
            accentRole = "Cyan",
            callback = function()
                local text = TabRoutePlanner.routeText(TabRoutePlanner._from, TabRoutePlanner._to)
                HL.Utility.copyToClipboard(text)
            end,
        })
        refreshRoute()
    end

    function TabRoutePlanner.init()
        TabRoutePlanner._status = "IMPLEMENTED"
        return true
    end
    function TabRoutePlanner.stop()
        TabRoutePlanner._status = "STOPPED"
        return true
    end
    function TabRoutePlanner.destroy()
        TabRoutePlanner._cards = {}
        TabRoutePlanner._status = "DESTROYED"
        return true
    end
    function TabRoutePlanner.getStatus()
        local _, route = TabRoutePlanner.routeText(TabRoutePlanner._from, TabRoutePlanner._to)
        return {
            name = TabRoutePlanner.Name,
            status = TabRoutePlanner._status,
            from = route.from,
            to = route.to,
            bosses = #route.bosses,
            islands = #route.islands,
        }
    end
    HL.Tabs["ROUTE_PLANNER"] = TabRoutePlanner
    registerModule("TabRoutePlanner", TabRoutePlanner)
end

do
    local TabTradeJournal = {
        Name = "TabTradeJournal",
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function loadJournal()
        local root = HL.StateManager.get("ExtraTabsConfig")
        if type(root) ~= "table" then
            root = {}
        end
        if type(root.TradeJournal) ~= "table" then
            root.TradeJournal = {}
        end
        return root
    end

    function TabTradeJournal.addEntry(gave, got, note)
        local g = HL.StringHelper.trim(tostring(gave or ""))
        local r = HL.StringHelper.trim(tostring(got or ""))
        if g == "" and r == "" then
            return false, "EMPTY"
        end
        local root = loadJournal()
        root.TradeJournal[#root.TradeJournal + 1] = {
            gave = g,
            got = r,
            note = HL.StringHelper.trim(tostring(note or "")),
            at = HL.TimeHelper.formatClock(),
        }
        while #root.TradeJournal > 200 do
            table.remove(root.TradeJournal, 1)
        end
        HL.StateManager.set("ExtraTabsConfig", root, "TabTradeJournal")
        return true, nil
    end

    function TabTradeJournal.listEntries()
        local root = loadJournal()
        return HL.TableHelper.deepCopy(root.TradeJournal)
    end

    function TabTradeJournal.clearJournal()
        local root = loadJournal()
        root.TradeJournal = {}
        HL.StateManager.set("ExtraTabsConfig", root, "TabTradeJournalClear")
        return true
    end

    local function refreshJournal()
        local entries = TabTradeJournal.listEntries()
        if TabTradeJournal._cards.stats then
            TabTradeJournal._cards.stats:SetValue(
                string.format("Nhật ký giao dịch: %d mục (lưu cục bộ, giá trị thật do bạn tự ghi)", #entries),
                true
            )
        end
        if TabTradeJournal._cards.listLbl then
            if #entries == 0 then
                if TabTradeJournal._cards.listLbl then
                    TabTradeJournal._cards.listLbl:SetValue("Chưa có giao dịch nào. Thêm giao dịch đầu tiên ở ô bên trên.", true)
                end
            else
                local lines = {}
                local startIdx = math.max(1, #entries - 29)
                for i = startIdx, #entries do
                    local e = entries[i]
                    lines[#lines + 1] = string.format(
                        "[%s] Đưa: %s | Nhận: %s%s",
                        tostring(e.at),
                        tostring(e.gave),
                        tostring(e.got),
                        e.note ~= "" and (" | " .. tostring(e.note)) or ""
                    )
                end
                TabTradeJournal._cards.listLbl:SetValue(table.concat(lines, "\n"), true)
            end
        end
    end
    TabTradeJournal.refresh = refreshJournal

    function TabTradeJournal.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local sec = F.createSection({ parent = parent, title = "Trade Journal — nhật ký trao đổi của bạn", tabId = "TRADE_JOURNAL" })
        TabTradeJournal._cards.stats = F.createStatisticsCard({ parent = sec.Container, title = "Nhật ký giao dịch", tabId = "TRADE_JOURNAL" })
        TabTradeJournal._cards.gaveBox = F.createTextBox({
            parent = sec.Container,
            title = "Bạn đưa đi",
            tabId = "TRADE_JOURNAL",
            placeholder = "Ví dụ: Dough (permanent)",
        })
        TabTradeJournal._cards.gotBox = F.createTextBox({
            parent = sec.Container,
            title = "Bạn nhận được",
            tabId = "TRADE_JOURNAL",
            placeholder = "Ví dụ: Kitsune + 2x Mastery",
        })
        TabTradeJournal._cards.noteBox = F.createTextBox({
            parent = sec.Container,
            title = "Ghi chú (tùy chọn)",
            tabId = "TRADE_JOURNAL",
            placeholder = "Đối tác / điều kiện trade...",
        })
        F.createButton({
            parent = sec.Container,
            title = "Ghi giao dịch vào nhật ký",
            tabId = "TRADE_JOURNAL",
            accentRole = "Success",
            callback = function()
                local gave = TabTradeJournal._cards.gaveBox and tostring(TabTradeJournal._cards.gaveBox:GetValue() or "") or ""
                local got = TabTradeJournal._cards.gotBox and tostring(TabTradeJournal._cards.gotBox:GetValue() or "") or ""
                local note = TabTradeJournal._cards.noteBox and tostring(TabTradeJournal._cards.noteBox:GetValue() or "") or ""
                local okAdd = TabTradeJournal.addEntry(gave, got, note)
                if okAdd then
                    refreshJournal()
                    HL.NotificationManager.push({ title = "Trade Journal", message = "Đã ghi một giao dịch", type = "SUCCESS" })
                else
                    HL.NotificationManager.push({ title = "Trade Journal", message = "Nhập ít nhất một phía trước khi ghi.", type = "WARN" })
                end
            end,
        })
        TabTradeJournal._cards.listLbl = F.createLabel({ parent = sec.Container, text = "", colorRole = "Text", tabId = "TRADE_JOURNAL", height = 170 })
        F.createButton({
            parent = sec.Container,
            title = "Sao chép nhật ký (JSON)",
            tabId = "TRADE_JOURNAL",
            accentRole = "Cyan",
            callback = function()
                local json = HL.ConfigManager.jsonEncode(TabTradeJournal.listEntries())
                if json ~= nil then
                    HL.Utility.copyToClipboard(json)
                end
            end,
        })
        F.createButton({
            parent = sec.Container,
            title = "Xóa toàn bộ nhật ký",
            tabId = "TRADE_JOURNAL",
            accentRole = "Error",
            callback = function()
                TabTradeJournal.clearJournal()
                refreshJournal()
            end,
        })
        refreshJournal()
    end

    function TabTradeJournal.init()
        TabTradeJournal._status = "IMPLEMENTED"
        return true
    end
    function TabTradeJournal.stop()
        TabTradeJournal._status = "STOPPED"
        return true
    end
    function TabTradeJournal.destroy()
        TabTradeJournal._cards = {}
        TabTradeJournal._status = "DESTROYED"
        return true
    end
    function TabTradeJournal.getStatus()
        return { name = TabTradeJournal.Name, status = TabTradeJournal._status, entries = #TabTradeJournal.listEntries() }
    end
    HL.Tabs["TRADE_JOURNAL"] = TabTradeJournal
    registerModule("TabTradeJournal", TabTradeJournal)
end

do
    local TabSpawnTimers = {
        Name = "TabSpawnTimers",
        _selectedBoss = "",
        _minutes = 30,
        _timers = {},
        _history = {},
        _loop = nil,
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function findBoss(name)
        local bosses = HL.Data.Bosses or {}
        for i = 1, #bosses do
            if bosses[i].Name == name then
                return bosses[i]
            end
        end
        return nil
    end
    TabSpawnTimers.findBoss = findBoss

    function TabSpawnTimers.formatRemaining(sec)
        local s = math.max(0, math.floor(tonumber(sec) or 0))
        return string.format("%02d:%02d", math.floor(s / 60), s % 60)
    end

    function TabSpawnTimers.startTimer(bossName, minutes)
        local boss = findBoss(bossName)
        if boss == nil then
            return false, "BOSS_NOT_FOUND"
        end
        local mins = tonumber(minutes)
        if mins == nil or mins < 1 or mins > 1440 then
            return false, "INVALID_MINUTES"
        end
        TabSpawnTimers._timers[#TabSpawnTimers._timers + 1] = {
            boss = boss.Name,
            minutes = mins,
            endsAt = os.clock() + mins * 60,
        }
        if TabSpawnTimers._loop == nil then
            TabSpawnTimers._loop = HL.Utility.LoopManager.createLoop("SpawnTimerLoop", "TabSpawnTimers", 1.0, function()
                TabSpawnTimers._tickOnce()
            end)
        end
        if TabSpawnTimers._loop and not TabSpawnTimers._loop:isRunning() then
            TabSpawnTimers._loop:start()
        end
        if TabSpawnTimers.refresh then
            TabSpawnTimers.refresh()
        end
        return true, nil
    end

    function TabSpawnTimers._tickOnce()
        local now = os.clock()
        local remaining = {}
        for i = 1, #TabSpawnTimers._timers do
            local t = TabSpawnTimers._timers[i]
            if now >= t.endsAt then
                TabSpawnTimers._history[#TabSpawnTimers._history + 1] =
                    string.format("[%s] Hết hẹn theo dõi: %s", HL.TimeHelper.formatClock(), tostring(t.boss))
                if #TabSpawnTimers._history > 20 then
                    table.remove(TabSpawnTimers._history, 1)
                end
                HL.NotificationManager.push({
                    title = "Spawn Timer",
                    message = "Đã hết " .. tostring(t.minutes) .. " phút tự đặt cho " .. tostring(t.boss) .. " (respawn thật: DATA NOT VERIFIED).",
                    type = "INFO",
                })
            else
                remaining[#remaining + 1] = t
            end
        end
        TabSpawnTimers._timers = remaining
        if #remaining == 0 and TabSpawnTimers._loop ~= nil then
            TabSpawnTimers._loop:stop()
        end
        if TabSpawnTimers.refresh then
            TabSpawnTimers.refresh()
        end
        return #remaining
    end

    function TabSpawnTimers.activeCount()
        return #TabSpawnTimers._timers
    end

    local function refreshTimers()
        if TabSpawnTimers._cards.stats then
            TabSpawnTimers._cards.stats:SetValue(
                string.format("Đang theo dõi: %d hẹn | Lịch sử hết hẹn: %d mục", #TabSpawnTimers._timers, #TabSpawnTimers._history),
                true
            )
        end
        if TabSpawnTimers._cards.listLbl then
            if #TabSpawnTimers._timers == 0 then
                local histText = #TabSpawnTimers._history > 0 and table.concat(TabSpawnTimers._history, "\n")
                    or "Chưa có hẹn nào. Chọn Boss và thời lượng bạn muốn tự theo dõi."
                TabSpawnTimers._cards.listLbl:SetValue(histText, true)
            else
                local lines = {}
                local now = os.clock()
                for i = 1, #TabSpawnTimers._timers do
                    local t = TabSpawnTimers._timers[i]
                    lines[#lines + 1] = string.format(
                        "%s — còn %s (tự đặt %s phút)",
                        tostring(t.boss),
                        TabSpawnTimers.formatRemaining(t.endsAt - now),
                        tostring(t.minutes)
                    )
                end
                TabSpawnTimers._cards.listLbl:SetValue(table.concat(lines, "\n"), true)
            end
        end
    end
    TabSpawnTimers.refresh = refreshTimers

    function TabSpawnTimers.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local sec =
            F.createSection({ parent = parent, title = "Spawn Timers — bộ đếm tự đặt (respawn thật: DATA NOT VERIFIED)", tabId = "SPAWN_TIMERS" })
        TabSpawnTimers._cards.stats = F.createStatisticsCard({ parent = sec.Container, title = "Hẹn theo dõi spawn", tabId = "SPAWN_TIMERS" })
        local bossNames = {}
        local bosses = HL.Data.Bosses or {}
        for i = 1, #bosses do
            bossNames[#bossNames + 1] = bosses[i].Name
        end
        TabSpawnTimers._selectedBoss = bossNames[1] or ""
        F.createDropdown({
            parent = sec.Container,
            title = "Chọn Boss",
            tabId = "SPAWN_TIMERS",
            options = bossNames,
            default = bossNames[1],
            callback = function(v)
                TabSpawnTimers._selectedBoss = v
            end,
        })
        F.createSlider({
            parent = sec.Container,
            title = "Thời lượng tự đặt (phút)",
            tabId = "SPAWN_TIMERS",
            min = 1,
            max = 240,
            step = 1,
            default = 30,
            callback = function(v)
                TabSpawnTimers._minutes = math.floor(tonumber(v) or 30)
            end,
        })
        TabSpawnTimers._cards.listLbl = F.createLabel({ parent = sec.Container, text = "", colorRole = "Text", tabId = "SPAWN_TIMERS", height = 110 })
        F.createButton({
            parent = sec.Container,
            title = "Bắt đầu đếm hẹn này",
            tabId = "SPAWN_TIMERS",
            accentRole = "Success",
            callback = function()
                local okStart, errStart = TabSpawnTimers.startTimer(TabSpawnTimers._selectedBoss, TabSpawnTimers._minutes)
                if not okStart then
                    HL.NotificationManager.push({ title = "Spawn Timer", message = "Không bắt đầu được: " .. tostring(errStart), type = "WARN" })
                end
            end,
        })
        F.createButton({
            parent = sec.Container,
            title = "Xóa mọi hẹn đang chạy",
            tabId = "SPAWN_TIMERS",
            accentRole = "Error",
            callback = function()
                TabSpawnTimers._timers = {}
                if TabSpawnTimers._loop then
                    TabSpawnTimers._loop:stop()
                end
                refreshTimers()
            end,
        })
        refreshTimers()
    end

    function TabSpawnTimers.init()
        TabSpawnTimers._status = "IMPLEMENTED"
        return true
    end
    function TabSpawnTimers.stop()
        if TabSpawnTimers._loop then
            TabSpawnTimers._loop:stop()
        end
        TabSpawnTimers._status = "STOPPED"
        return true
    end
    function TabSpawnTimers.destroy()
        TabSpawnTimers.stop()
        if TabSpawnTimers._loop then
            TabSpawnTimers._loop:destroy()
            TabSpawnTimers._loop = nil
        end
        TabSpawnTimers._timers = {}
        TabSpawnTimers._history = {}
        TabSpawnTimers._cards = {}
        TabSpawnTimers._status = "DESTROYED"
        return true
    end
    function TabSpawnTimers.getStatus()
        return { name = TabSpawnTimers.Name, status = TabSpawnTimers._status, active = #TabSpawnTimers._timers, history = #TabSpawnTimers._history }
    end
    HL.Tabs["SPAWN_TIMERS"] = TabSpawnTimers
    registerModule("TabSpawnTimers", TabSpawnTimers)
end

do
    local TabBuildPlanner = {
        Name = "TabBuildPlanner",
        _selectedFruit = "Dragon",
        _points = { Melee = 0, Defense = 0, Sword = 0, Gun = 0, Fruit = 0 },
        _pool = 2550,
        _cards = {},
        _status = "NOT_STARTED",
    }
    local POINT_KEYS = { "Melee", "Defense", "Sword", "Gun", "Fruit" }

    local function loadRoot()
        local root = HL.StateManager.get("ExtraTabsConfig")
        if type(root) ~= "table" then
            root = {}
        end
        if type(root.Builds) ~= "table" then
            root.Builds = {}
        end
        return root
    end

    function TabBuildPlanner.totalPoints(points)
        local total = 0
        if type(points) == "table" then
            for i = 1, #POINT_KEYS do
                total = total + math.max(0, math.floor(tonumber(points[POINT_KEYS[i]]) or 0))
            end
        end
        return total
    end

    function TabBuildPlanner.saveBuild(name, fruitName, points, pool)
        local buildName = HL.StringHelper.trim(tostring(name or ""))
        if buildName == "" then
            return false, "EMPTY_NAME"
        end
        local fruitFound = false
        local fruits = HL.Data.Fruits or {}
        for i = 1, #fruits do
            if fruits[i].Name == fruitName then
                fruitFound = true
            end
        end
        if not fruitFound then
            return false, "FRUIT_NOT_FOUND"
        end
        local cleanPoints = {}
        for i = 1, #POINT_KEYS do
            local k = POINT_KEYS[i]
            cleanPoints[k] = math.max(0, math.floor(tonumber(points and points[k]) or 0))
        end
        local cleanPool = math.max(0, math.floor(tonumber(pool) or TabBuildPlanner._pool or 2550))
        local root = loadRoot()
        root.Builds[buildName] = { fruit = fruitName, points = cleanPoints, pool = cleanPool }
        HL.StateManager.set("ExtraTabsConfig", root, "TabBuildPlannerSave")
        return true, nil
    end

    function TabBuildPlanner.getBuild(name)
        local root = loadRoot()
        local b = root.Builds[tostring(name or "")]
        if type(b) ~= "table" then
            return nil
        end
        return HL.TableHelper.deepCopy(b)
    end

    function TabBuildPlanner.listBuilds()
        local root = loadRoot()
        local names = HL.TableHelper.keys(root.Builds)
        table.sort(names)
        return names
    end

    function TabBuildPlanner.deleteBuild(name)
        local root = loadRoot()
        if root.Builds[tostring(name or "")] == nil then
            return false
        end
        root.Builds[tostring(name or "")] = nil
        HL.StateManager.set("ExtraTabsConfig", root, "TabBuildPlannerDelete")
        return true
    end

    local function refreshBuilds()
        local names = TabBuildPlanner.listBuilds()
        if TabBuildPlanner._cards.stats then
            local total = TabBuildPlanner.totalPoints(TabBuildPlanner._points)
            TabBuildPlanner._cards.stats:SetValue(
                string.format("Tổng điểm đang đặt: %d / Pool %d | Số build đã lưu: %d", total, TabBuildPlanner._pool, #names),
                true
            )
        end
        if TabBuildPlanner._cards.listLbl then
            if #names == 0 then
                TabBuildPlanner._cards.listLbl:SetValue("Chưa có build nào được lưu.", true)
            else
                local lines = {}
                local root = loadRoot()
                for i = 1, #names do
                    local b = root.Builds[names[i]]
                    local tot = TabBuildPlanner.totalPoints(b.points)
                    lines[#lines + 1] =
                        string.format("%s (%s): %d điểm%s", names[i], tostring(b.fruit), tot, tot > (tonumber(b.pool) or 0) and " [VƯỢT POOL]" or "")
                end
                TabBuildPlanner._cards.listLbl:SetValue(table.concat(lines, "\n"), true)
            end
        end
        if TabBuildPlanner._cards.buildDrop and TabBuildPlanner._cards.buildDrop.SetOptions then
            local opts = {}
            for i = 1, #names do
                opts[#opts + 1] = names[i]
            end
            if #opts == 0 then
                opts = { "(chưa có build)" }
            end
            TabBuildPlanner._cards.buildDrop.SetOptions(opts)
        end
    end
    TabBuildPlanner.refresh = refreshBuilds

    function TabBuildPlanner.build(tabCtx)
        local parent = tabCtx.Container
        local F = HL.GUIFactory
        local sec = F.createSection({ parent = parent, title = "Build Planner — lưu nhiều bản build điểm của bạn", tabId = "BUILD_PLANNER" })
        TabBuildPlanner._cards.stats = F.createStatisticsCard({ parent = sec.Container, title = "Tổng điểm đang đặt", tabId = "BUILD_PLANNER" })
        TabBuildPlanner._cards.nameBox = F.createTextBox({
            parent = sec.Container,
            title = "Tên build",
            tabId = "BUILD_PLANNER",
            placeholder = "Ví dụ: Dragon PvP",
        })
        local fruitNames = {}
        local fruits = HL.Data.Fruits or {}
        for i = 1, #fruits do
            fruitNames[#fruitNames + 1] = fruits[i].Name
        end
        F.createDropdown({
            parent = sec.Container,
            title = "Trái của build",
            tabId = "BUILD_PLANNER",
            options = fruitNames,
            default = TabBuildPlanner._selectedFruit,
            callback = function(v)
                TabBuildPlanner._selectedFruit = v
            end,
        })
        for i = 1, #POINT_KEYS do
            local key = POINT_KEYS[i]
            F.createSlider({
                parent = sec.Container,
                title = "Điểm " .. key,
                tabId = "BUILD_PLANNER",
                min = 0,
                max = 3000,
                step = 10,
                default = 0,
                callback = function(v)
                    TabBuildPlanner._points[key] = math.floor(tonumber(v) or 0)
                    refreshBuilds()
                end,
            })
        end
        F.createSlider({
            parent = sec.Container,
            title = "Pool tham chiếu (tổng điểm tối đa bạn đặt)",
            tabId = "BUILD_PLANNER",
            min = 0,
            max = 10000,
            step = 50,
            default = TabBuildPlanner._pool,
            callback = function(v)
                TabBuildPlanner._pool = math.floor(tonumber(v) or TabBuildPlanner._pool)
                refreshBuilds()
            end,
        })
        F.createButton({
            parent = sec.Container,
            title = "Lưu build này",
            tabId = "BUILD_PLANNER",
            accentRole = "Success",
            callback = function()
                local nm = ""
                if TabBuildPlanner._cards.nameBox ~= nil then
                    nm = tostring(TabBuildPlanner._cards.nameBox:GetValue() or "")
                end
                local okSave, errSave = TabBuildPlanner.saveBuild(nm, TabBuildPlanner._selectedFruit, TabBuildPlanner._points, TabBuildPlanner._pool)
                if okSave then
                    refreshBuilds()
                    HL.NotificationManager.push({ title = "Build Planner", message = "Đã lưu build", type = "SUCCESS" })
                else
                    HL.NotificationManager.push({ title = "Build Planner", message = "Không lưu được: " .. tostring(errSave), type = "WARN" })
                end
            end,
        })
        TabBuildPlanner._cards.buildDrop = F.createDropdown({
            parent = sec.Container,
            title = "Build đã lưu",
            tabId = "BUILD_PLANNER",
            options = { "(chưa có build)" },
            default = "(chưa có build)",
        })
        F.createButton({
            parent = sec.Container,
            title = "Xóa build đang chọn",
            tabId = "BUILD_PLANNER",
            accentRole = "Error",
            callback = function()
                local sel = ""
                if TabBuildPlanner._cards.buildDrop ~= nil then
                    sel = tostring(TabBuildPlanner._cards.buildDrop:GetValue() or "")
                end
                if TabBuildPlanner.deleteBuild(sel) then
                    refreshBuilds()
                end
            end,
        })
        TabBuildPlanner._cards.listLbl = F.createLabel({ parent = sec.Container, text = "", colorRole = "Text", tabId = "BUILD_PLANNER", height = 120 })
        refreshBuilds()
    end

    function TabBuildPlanner.init()
        TabBuildPlanner._status = "IMPLEMENTED"
        return true
    end
    function TabBuildPlanner.stop()
        TabBuildPlanner._status = "STOPPED"
        return true
    end
    function TabBuildPlanner.destroy()
        TabBuildPlanner._cards = {}
        TabBuildPlanner._status = "DESTROYED"
        return true
    end
    function TabBuildPlanner.getStatus()
        return {
            name = TabBuildPlanner.Name,
            status = TabBuildPlanner._status,
            builds = #TabBuildPlanner.listBuilds(),
            currentPoints = TabBuildPlanner.totalPoints(TabBuildPlanner._points),
        }
    end
    HL.Tabs["BUILD_PLANNER"] = TabBuildPlanner
    registerModule("TabBuildPlanner", TabBuildPlanner)
end

-- ============================================================================
-- 40. FEATURE REGISTRY
-- ============================================================================
do
    local FeatureRegistry = {
        Name = "FeatureRegistry",
        _features = {},
        _status = "NOT_STARTED",
    }

    function FeatureRegistry.register(id, ownerModule, statusTag, isActiveFn, stopFn)
        FeatureRegistry._features[id] = {
            id = id,
            owner = ownerModule,
            completion = statusTag or HL.Constants.COMPLETION_STATUS.IMPLEMENTED,
            isActiveFn = isActiveFn,
            stopFn = stopFn,
        }
    end

    function FeatureRegistry.setCompletion(id, statusTag)
        if FeatureRegistry._features[id] then
            FeatureRegistry._features[id].completion = statusTag
        end
    end

    function FeatureRegistry.stopAllLocalFeatures()
        local stopped = 0
        for _, f in pairs(FeatureRegistry._features) do
            if type(f.stopFn) == "function" then
                HL.ErrorHandler.safeCall("FeatureRegistry", "Stop:" .. f.id, f.stopFn, "StopAll")
                stopped = stopped + 1
            end
        end
        return stopped
    end

    function FeatureRegistry.getSummary()
        local total = 0
        local active = 0
        for _, f in pairs(FeatureRegistry._features) do
            total = total + 1
            if type(f.isActiveFn) == "function" and f.isActiveFn() then
                active = active + 1
            end
        end
        return { total = total, active = active }
    end

    function FeatureRegistry.listAll()
        return HL.TableHelper.deepCopy(FeatureRegistry._features)
    end

    function FeatureRegistry.init()
        FeatureRegistry.register("LocalFarmSimulator", "TabFarm", "IMPLEMENTED", function()
            return HL.StateManager.get("LocalFarmingActive", false)
        end, function()
            HL.Tabs.FARM.stopPracticeSession()
        end)
        FeatureRegistry.register("LocalCombatDummy", "TabCombat", "IMPLEMENTED", function()
            return HL.StateManager.get("LocalDummyActive", false)
        end, function()
            HL.Tabs.COMBAT.stop()
        end)
        FeatureRegistry.register("LocalMovementOverrides", "TabPlayer", "IMPLEMENTED", function()
            return HL.StateManager.get("MovementOverrideActive", false)
        end, function()
            HL.Tabs.PLAYER.restoreLocalOverrides()
        end)
        FeatureRegistry.register("LocalRaidSimulator", "TabRaid", "IMPLEMENTED", function()
            return HL.StateManager.get("LocalRaidSimActive", false)
        end, function()
            HL.Tabs.RAID.stopLocalSim()
        end)
        FeatureRegistry.register("LocalFishingSimulator", "TabFishing", "IMPLEMENTED", function()
            return HL.StateManager.get("LocalFishingActive", false)
        end, function()
            HL.Tabs.FISHING.stopPracticeFishing()
        end)
        for i = 1, #HL.Order do
            local modName = HL.Order[i]
            if FeatureRegistry._features["MOD_" .. modName] == nil then
                FeatureRegistry.register("MOD_" .. modName, modName, "IMPLEMENTED", function()
                    local m = HL.Modules[modName]
                    return m ~= nil and m._status == "IMPLEMENTED"
                end, nil)
            end
        end
        FeatureRegistry._status = "IMPLEMENTED"
        return true
    end

    function FeatureRegistry.stop()
        FeatureRegistry.stopAllLocalFeatures()
        FeatureRegistry._status = "STOPPED"
        return true
    end

    function FeatureRegistry.destroy()
        FeatureRegistry.stop()
        FeatureRegistry._features = {}
        FeatureRegistry._status = "DESTROYED"
        return true
    end

    function FeatureRegistry.getStatus()
        return { name = FeatureRegistry.Name, status = FeatureRegistry._status, summary = FeatureRegistry.getSummary() }
    end

    registerModule("FeatureRegistry", FeatureRegistry)
end

-- ============================================================================
-- 41. LIFECYCLE MANAGER
-- ============================================================================
do
    local LifecycleManager = {
        Name = "LifecycleManager",
        _status = "NOT_STARTED",
    }

    function LifecycleManager.initCoreModules()
        for i = 1, #HL.Order do
            local modName = HL.Order[i]
            if modName ~= "LifecycleManager" and modName ~= "PanicManager" and modName ~= "Init" then
                local mod = HL.Modules[modName]
                if mod and type(mod.init) == "function" then
                    HL.ErrorHandler.safeCall("LifecycleManager", "init:" .. modName, mod.init, "Startup")
                end
            end
        end
        return true
    end

    function LifecycleManager.startBackgroundServices()
        if HL.PerformanceMonitor and HL.PerformanceMonitor.start then
            HL.PerformanceMonitor.start()
        end
        if HL.ConfigManager and HL.ConfigManager.start then
            HL.ConfigManager.start()
        end
        return true
    end

    function LifecycleManager.stopAll()
        for i = #HL.Order, 1, -1 do
            local modName = HL.Order[i]
            if modName ~= "PanicManager" and modName ~= "Init" then
                local mod = HL.Modules[modName]
                if mod and type(mod.stop) == "function" then
                    pcall(mod.stop)
                end
            end
        end
        LifecycleManager._status = "STOPPED"
        return true
    end

    function LifecycleManager.destroyAll()
        for i = #HL.Order, 1, -1 do
            local modName = HL.Order[i]
            if modName ~= "PanicManager" and modName ~= "Init" then
                local mod = HL.Modules[modName]
                if mod and type(mod.destroy) == "function" then
                    pcall(mod.destroy)
                end
            end
        end
        LifecycleManager._status = "DESTROYED"
        return true
    end

    function LifecycleManager.init()
        LifecycleManager._status = "IMPLEMENTED"
        return true
    end

    function LifecycleManager.stop()
        return LifecycleManager.stopAll()
    end

    function LifecycleManager.destroy()
        return LifecycleManager.destroyAll()
    end

    function LifecycleManager.getStatus()
        return { name = LifecycleManager.Name, status = LifecycleManager._status }
    end

    registerModule("LifecycleManager", LifecycleManager)
end

-- ============================================================================
-- 42. PANIC MANAGER (Độc lập hoàn toàn với các module khác khi khẩn cấp)
-- ============================================================================
do
    local PanicManager = {
        Name = "PanicManager",
        _triggeredCount = 0,
        _lastReason = nil,
        _status = "NOT_STARTED",
    }

    -- Hoạt động độc lập: dừng loop, ngắt kết nối, hủy tween, khôi phục trạng thái, lưu config (nếu bật), dọn UI
    function PanicManager.trigger(reason)
        PanicManager._triggeredCount = PanicManager._triggeredCount + 1
        PanicManager._lastReason = tostring(reason or "ManualPanic")
        HL.Runtime.SafeState = true

        -- 1. Dừng mọi vòng lặp đang chạy
        pcall(function()
            if HL.Utility and HL.Utility.LoopManager then
                HL.Utility.LoopManager.stopAll()
                HL.Utility.LoopManager.destroyAll()
            end
        end)

        -- 2. Hủy toàn bộ tweens & animation
        pcall(function()
            if HL.AnimationEngine and HL.AnimationEngine.stopAll then
                HL.AnimationEngine.stopAll()
            end
        end)
        pcall(function()
            if HL.TweenEngine and HL.TweenEngine.cancelAll then
                HL.TweenEngine.cancelAll()
            end
        end)

        -- 3. Phá hủy toàn bộ UI tạm & giao diện chính trước khi khôi phục state
        pcall(function()
            if HL.NotificationManager and HL.NotificationManager.destroy then
                HL.NotificationManager.destroy()
            end
        end)
        pcall(function()
            if HL.GUIController and HL.GUIController.destroy then
                HL.GUIController.destroy()
            end
        end)
        pcall(function()
            if HL.GUIFactory and HL.GUIFactory.destroy then
                HL.GUIFactory.destroy()
            end
        end)

        -- 4. Khôi phục thông số nhân vật/camera cục bộ đã chỉnh (nếu có)
        pcall(function()
            if HL.Tabs and HL.Tabs.PLAYER and HL.Tabs.PLAYER.restoreLocalOverrides then
                HL.Tabs.PLAYER.restoreLocalOverrides()
            end
        end)
        pcall(function()
            if HL.Tabs and HL.Tabs.COMBAT and HL.Tabs.COMBAT.stop then
                HL.Tabs.COMBAT.stop()
            end
        end)

        -- 5. Lưu cấu hình nếu AutoSave / SaveOnPanic được bật và hợp lệ
        pcall(function()
            if HL.StateManager and HL.ConfigManager then
                HL.StateManager.set("SafeState", true, "PanicManager")
                if HL.StateManager.get("SaveOnPanic", true) and HL.StateManager.get("AutoSave", true) then
                    HL.ConfigManager.save()
                end
            end
        end)

        -- 6. Quét dọn lần cuối đảm bảo 0 kết nối & 0 tween tồn đọng
        pcall(function()
            if HL.TweenEngine and HL.TweenEngine.cancelAll then
                HL.TweenEngine.cancelAll()
            end
        end)
        pcall(function()
            if HL.ConnectionManager and HL.ConnectionManager.disconnectAll then
                HL.ConnectionManager.disconnectAll()
            end
        end)

        pcall(function()
            if HL.Logger and HL.Logger.WARN then
                HL.Logger.WARN("PanicManager", "Đã kích hoạt SAFE STATE khẩn cấp: " .. PanicManager._lastReason)
            end
        end)

        PanicManager._status = "SAFE_STATE"
        return true
    end

    function PanicManager.init()
        PanicManager._status = "IMPLEMENTED"
        return true
    end

    function PanicManager.stop()
        PanicManager._status = "STOPPED"
        return true
    end

    function PanicManager.destroy()
        PanicManager._status = "DESTROYED"
        return true
    end

    function PanicManager.getStatus()
        return {
            name = PanicManager.Name,
            status = PanicManager._status,
            triggeredCount = PanicManager._triggeredCount,
            lastReason = PanicManager._lastReason,
            safeState = HL.Runtime.SafeState,
        }
    end

    registerModule("PanicManager", PanicManager)
end

-- ============================================================================
-- 43. INIT (Entry Point, Run, Destroy & Version Metadata)
-- ============================================================================
do
    local Init = {
        Name = "Init",
        VERSION = "4.6.0",
        CHANGELOG = HL.Header.Changelog,
        _status = "NOT_STARTED",
    }

    function Init.init()
        Init._status = "IMPLEMENTED"
        return true
    end

    function Init.stop()
        HL.LifecycleManager.stopAll()
        Init._status = "STOPPED"
        return true
    end

    function Init.destroy()
        HL.PanicManager.trigger("Init.destroy")
        HL.LifecycleManager.destroyAll()
        HL.Runtime.Destroyed = true
        Init._status = "DESTROYED"
        return true
    end

    function Init.getStatus()
        return {
            name = Init.Name,
            version = Init.VERSION,
            status = Init._status,
            initialized = HL.Runtime.Initialized,
            destroyed = HL.Runtime.Destroyed,
            safeState = HL.Runtime.SafeState,
            moduleCount = #HL.Order,
        }
    end

    function Init.run(opts)
        local options = opts or {}
        if HL.Runtime.Initialized and not HL.Runtime.Destroyed and not options.forceRestart then
            return HL
        end

        HL.Runtime.SafeState = false
        HL.Runtime.Destroyed = false
        HL.Runtime.BootTime = os.clock()

        -- Khởi tạo các module nền trước khi chạy intro
        HL.Header.init()
        HL.Environment.init()
        HL.Constants.init()
        HL.Config.init()
        HL.MathHelper.init()
        HL.StringHelper.init()
        HL.TableHelper.init()
        HL.TimeHelper.init()
        HL.Logger.init()
        HL.ErrorHandler.init()
        HL.ConnectionManager.init()
        HL.StateManager.init()
        HL.ConfigManager.init()
        HL.ThemeManager.init()
        HL.TweenEngine.init()
        HL.AnimationEngine.init()
        HL.NotificationManager.init()
        HL.InputManager.init()
        HL.DeviceManager.init()
        HL.Utility.init()
        HL.PerformanceMonitor.init()
        HL.GUIFactory.init()
        HL.GUIController.init()
        HL.DataRegistry.init()
        HL.WebhookManager.init()
        HL.KeySystem.init()
        HL.PanicManager.init()
        HL.LifecycleManager.init()
        Init.init()

        if options.skipIntro ~= nil then
            HL.StateManager.set("SkipIntro", options.skipIntro == true, "InitRun")
        end

        local guiParent = options.parent
        if guiParent == nil then
            guiParent = HL.Environment.resolveGuiParent()
        end

        local introSteps = {
            {
                label = "Khởi tạo Tab MAIN & FARM...",
                fn = function()
                    HL.Tabs.MAIN.init()
                    HL.Tabs.FARM.init()
                end,
            },
            {
                label = "Khởi tạo Tab COMBAT, PLAYER & TELEPORT...",
                fn = function()
                    HL.Tabs.COMBAT.init()
                    HL.Tabs.PLAYER.init()
                    HL.Tabs.TELEPORT.init()
                end,
            },
            {
                label = "Nạp Cơ sở dữ liệu FRUIT, BOSS & QUEST...",
                fn = function()
                    HL.Tabs.FRUIT.init()
                    HL.Tabs.BOSS.init()
                    HL.Tabs.QUEST.init()
                end,
            },
            {
                label = "Khởi tạo Tab RAID, SEA EVENTS, RACE & FISHING...",
                fn = function()
                    HL.Tabs.RAID.init()
                    HL.Tabs.SEA_EVENTS.init()
                    HL.Tabs.RACE.init()
                    HL.Tabs.FISHING.init()
                end,
            },
            {
                label = "Khởi tạo MISC, SETTINGS, CREDITS & DEBUG...",
                fn = function()
                    HL.Tabs.MISC.init()
                    HL.Tabs.SETTINGS.init()
                    HL.Tabs.CREDITS.init()
                    HL.Tabs.DEBUG.init()
                end,
            },
            {
                label = "Khởi tạo Tab SEA 1/2/3, LEVEL GUIDE...",
                fn = function()
                    HL.Tabs.SEA1.init()
                    HL.Tabs.SEA2.init()
                    HL.Tabs.SEA3.init()
                    HL.Tabs.LEVEL_GUIDE.init()
                    HL.Tabs.SEA_MAP.init()
                end,
            },
            {
                label = "Khởi tạo Tab TRADE, BUILD, COLLECTION...",
                fn = function()
                    HL.Tabs.TRADE_CALC.init()
                    HL.Tabs.FRUIT_BUILD.init()
                    HL.Tabs.COLLECTION.init()
                    HL.Tabs.BOSS_TIMER.init()
                    HL.Tabs.SEA_BEAST.init()
                end,
            },
            {
                label = "Khởi tạo Tab PVP, AUTO, ENDGAME & CRAFT...",
                fn = function()
                    HL.Tabs.PVP_TRAIN.init()
                    HL.Tabs.AUTO_PRACTICE.init()
                    HL.Tabs.ENDGAME.init()
                    HL.Tabs.CRAFT_VIEW.init()
                    HL.Tabs.SECRETS.init()
                end,
            },
            {
                label = "Khởi tạo Tab SOUND, LOG, PROFILE & PLAN...",
                fn = function()
                    HL.Tabs.SOUND_BOARD.init()
                    HL.Tabs.LOG_VIEWER.init()
                    HL.Tabs.PROFILE.init()
                    HL.Tabs.DAILY_PLAN.init()
                    HL.Tabs.SESSION_REPORT.init()
                end,
            },
            {
                label = "Khởi tạo Tab HELP, RAID/FISH GUIDE & TRIALS...",
                fn = function()
                    HL.Tabs.HELP_GUIDE.init()
                    HL.Tabs.RAID_GUIDE.init()
                    HL.Tabs.FISH_GUIDE.init()
                    HL.Tabs.TRIALS.init()
                end,
            },
            {
                label = "Khởi tạo Tab SWORD/GUN/FIGHTING/ACCESSORY...",
                fn = function()
                    HL.Tabs.SWORDS.init()
                    HL.Tabs.GUNS.init()
                    HL.Tabs.FIGHTING.init()
                    HL.Tabs.ACCESSORIES.init()
                end,
            },
            {
                label = "Khởi tạo Tab MATERIAL/SHOP/MASTERY/INVENTORY...",
                fn = function()
                    HL.Tabs.MATERIALS.init()
                    HL.Tabs.SHOP.init()
                    HL.Tabs.MASTERY.init()
                    HL.Tabs.INVENTORY.init()
                end,
            },
            {
                label = "Khởi tạo Tab KEYS (Liminal Key System)...",
                fn = function()
                    HL.Tabs.KEYS.init()
                end,
            },
            {
                label = "Khởi tạo Tab ROUTE/JOURNAL/TIMER/BUILD...",
                fn = function()
                    HL.Tabs.ROUTE_PLANNER.init()
                    HL.Tabs.TRADE_JOURNAL.init()
                    HL.Tabs.SPAWN_TIMERS.init()
                    HL.Tabs.BUILD_PLANNER.init()
                end,
            },
            {
                label = "Đăng ký FeatureRegistry & Giám sát nền...",
                fn = function()
                    HL.FeatureRegistry.init()
                    HL.LifecycleManager.startBackgroundServices()
                end,
            },
        }

        HL.AnimationEngine.playIntro(guiParent, introSteps, function()
            HL.GUIController.mount(guiParent)
            HL.Runtime.Initialized = true
            HL.Logger.INFO("Init", "HL TEAM BLOX FRUITS ULTIMATE v" .. Init.VERSION .. " đã sẵn sàng (" .. tostring(#HL.Order) .. " modules)")
            HL.Environment.taskSpawn(function()
                local kRes = HL.KeySystem.checkOnStartup()
                if kRes ~= nil and kRes.valid == true then
                    HL.NotificationManager.push({
                        title = "HL TEAM Key",
                        message = "Key hợp lệ — xin chào " .. tostring(HL.Utility.readPlayerSnapshot().PlayerName),
                        type = "SUCCESS",
                    })
                elseif kRes ~= nil and kRes.status ~= "SERVER_UNAVAILABLE" and kRes.status ~= "DISABLED" then
                    HL.NotificationManager.push({
                        title = "HL TEAM Key",
                        message = "Chưa xác thực key (" .. tostring(kRes.reason or kRes.status) .. ") — mở tab KEYS để nhập key.",
                        type = "WARN",
                    })
                    HL.GUIController.selectTab("KEYS")
                end
            end)
            HL.NotificationManager.push({
                title = "HL TEAM ULTIMATE v" .. Init.VERSION,
                message = "NIGHTFALL Hub sẵn sàng • Môi trường: " .. HL.Environment.Mode,
                type = "SUCCESS",
            })
        end)

        return HL
    end

    registerModule("Init", Init)
end

-- Tự động chạy khi thực thi trực tiếp (nhưng nhường quyền điều khiển khi test harness đặt _G.__HL_NO_AUTORUN = true)
if not (_G and _G.__HL_NO_AUTORUN) then
    HL.Init.run()
end

return HL
