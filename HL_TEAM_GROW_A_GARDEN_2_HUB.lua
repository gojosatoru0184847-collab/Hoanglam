--[[
===============================================================================
  HL TEAM GROW A GARDEN 2 2 HUB — v1.2.0
  Nhà phát triển : HL TEAM
  Chủ sở hữu    : HOÀNG LÂM
  Kiến trúc     : Single-File Modular Luau / Lua 5.1 Compatible
  Phong cách    : GARDEN NIGHTFALL (Dark + Green/Gold accents)
  Phạm vi       : Companion UI, cơ sở dữ liệu tra cứu & công cụ lập kế hoạch vườn.
                  KHÔNG tự động hoá gameplay, KHÔNG can thiệp game bên thứ ba.
  Dữ liệu game: tên cây/pet là tra cứu tham khảo; giá bán/thời gian trong game
  chưa đối chiếu nguồn ổn định nên hiển thị DATA NOT VERIFIED trừ khi người
  dùng tự nhập giá của mình vào Garden Planner.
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
-- 01. HEADER
-- ============================================================================
do
    local Header = {
        Name = "Header",
        Project = "HL TEAM GROW A GARDEN 2 2 HUB",
        Version = "1.2.0",
        ThemeBrand = "GARDEN NIGHTFALL",
        Developer = "HL TEAM",
        Owner = "HOÀNG LÂM",
        Changelog = {
            "1.2.0 - Thêm MUTATIONS, SEED SHOP, CODES, DAILY checklist, PRICEBOOK + CALCULATOR (toàn bộ dữ liệu người dùng tự quản lý).",
            "1.1.0 - Liminal Key System: tab KEYS, verify /api/verify, heartbeat 25s, HMAC-SHA256 thuần Lua.",
            "1.0.0 - Bản Grow a Garden 2 (đã xác minh phát hành qua nhiều kênh lớn + panel Liminal). Khung/dữ liệu kế thừa từ hub GAG1 để tham khảo, CHƯA đối chiếu cơ chế GAG2 — giá/thời gian trong game là DATA NOT VERIFIED.",
            "1.0.0 - Khởi tạo hub Grow a Garden: dashboard, database cây/pet, garden planner, inventory tracker.",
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
        return { name = Header.Name, status = Header._status, version = Header.Version }
    end
    registerModule("Header", Header)
end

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
-- 03. HELPERS (Math/String/Table/Time) + Logger + ErrorHandler
-- ============================================================================
do
    local MathHelper = { Name = "MathHelper", _status = "NOT_STARTED" }
    function MathHelper.clamp(v, lo, hi)
        if v < lo then
            return lo
        end
        if v > hi then
            return hi
        end
        return v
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
        local prev
        repeat
            prev = formatted
            formatted = string.gsub(formatted, "(%d)(%d%d%d),", "%1,%2,")
        until formatted == prev
        local frac = num - math.floor(num)
        if frac > 0 then
            return sign .. formatted .. string.format("%.2f", frac):sub(2)
        end
        return sign .. formatted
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

do
    local StringHelper = { Name = "StringHelper", _status = "NOT_STARTED" }
    function StringHelper.trim(s)
        local t = tostring(s or "")
        t = string.gsub(t, "^%s+", "")
        t = string.gsub(t, "%s+$", "")
        return t
    end
    function StringHelper.containsIgnoreCase(haystack, needle)
        if haystack == nil or needle == nil then
            return false
        end
        local h = string.lower(tostring(haystack))
        local n = string.lower(tostring(needle))
        if n == "" then
            return true
        end
        return string.find(h, n, 1, true) ~= nil
    end
    function StringHelper.escapeJson(s)
        local t = tostring(s or "")
        t = string.gsub(t, "\\", "\\\\")
        t = string.gsub(t, '"', '\\"')
        t = string.gsub(t, "\n", "\\n")
        t = string.gsub(t, "\r", "\\r")
        t = string.gsub(t, "\t", "\\t")
        return t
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

do
    local TableHelper = { Name = "TableHelper", _status = "NOT_STARTED" }
    function TableHelper.deepCopy(val, seen)
        if type(val) ~= "table" then
            return val
        end
        seen = seen or {}
        if seen[val] then
            return "[cycle]"
        end
        seen[val] = true
        local out = {}
        for k, v in pairs(val) do
            out[k] = TableHelper.deepCopy(v, seen)
        end
        seen[val] = nil
        return out
    end
    function TableHelper.mergeDefaults(src, defaults)
        local out = TableHelper.deepCopy(defaults or {})
        if type(src) == "table" then
            for k, v in pairs(src) do
                out[k] = v
            end
        end
        return out
    end
    function TableHelper.count(t)
        local n = 0
        if type(t) == "table" then
            for _ in pairs(t) do
                n = n + 1
            end
        end
        return n
    end
    function TableHelper.keys(t)
        local out = {}
        if type(t) == "table" then
            for k in pairs(t) do
                out[#out + 1] = k
            end
        end
        table.sort(out, function(a, b)
            return tostring(a) < tostring(b)
        end)
        return out
    end
    function TableHelper.isArray(t)
        if type(t) ~= "table" then
            return false
        end
        local n = 0
        for k in pairs(t) do
            if type(k) ~= "number" then
                return false
            end
            n = n + 1
        end
        return n == #t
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

do
    local TimeHelper = { Name = "TimeHelper", _status = "NOT_STARTED" }
    function TimeHelper.formatClock()
        local t = os.date("*t")
        if type(t) == "table" then
            return string.format("%02d:%02d:%02d", t.hour or 0, t.min or 0, t.sec or 0)
        end
        return "00:00:00"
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
        return { name = TimeHelper.Name, status = TimeHelper._status }
    end
    registerModule("TimeHelper", TimeHelper)
end

do
    local TableHelper = HL.TableHelper
    local TimeHelper = HL.TimeHelper
    -- (alias Phase 26: tham chiếu tắt tới module đã đăng ký)
    local Logger = {
        Name = "Logger",
        _entries = {},
        _maxEntries = 500,
        _counts = { INFO = 0, WARN = 0, ERROR = 0, DEBUG = 0 },
        _debugEnabled = false,
        _status = "NOT_STARTED",
    }
    local function addLog(level, source, message)
        Logger._counts[level] = (Logger._counts[level] or 0) + 1
        Logger._entries[#Logger._entries + 1] = {
            Level = level,
            Source = tostring(source or "?"),
            Message = tostring(message or ""),
            Time = TimeHelper.formatClock(),
        }
        while #Logger._entries > Logger._maxEntries do
            table.remove(Logger._entries, 1)
        end
    end
    function Logger.INFO(source, msg)
        addLog("INFO", source, msg)
    end
    function Logger.WARN(source, msg)
        addLog("WARN", source, msg)
    end
    function Logger.ERROR(source, msg)
        addLog("ERROR", source, msg)
    end
    function Logger.DEBUG(source, msg)
        if Logger._debugEnabled then
            addLog("DEBUG", source, msg)
        end
    end
    function Logger.getEntries()
        return Logger._entries
    end
    function Logger.getCounts()
        return TableHelper.deepCopy(Logger._counts)
    end
    function Logger.setDebugEnabled(on)
        Logger._debugEnabled = (on == true)
    end
    function Logger.init()
        Logger._status = "IMPLEMENTED"
        return true
    end
    function Logger.stop()
        Logger._status = "STOPPED"
        return true
    end
    function Logger.destroy()
        Logger._entries = {}
        Logger._counts = { INFO = 0, WARN = 0, ERROR = 0, DEBUG = 0 }
        Logger._status = "DESTROYED"
        return true
    end
    function Logger.getStatus()
        return { name = Logger.Name, status = Logger._status, counts = Logger.getCounts() }
    end
    registerModule("Logger", Logger)
end

do
    local TimeHelper = HL.TimeHelper
    local Logger = HL.Logger
    -- (alias Phase 26: tham chiếu tắt tới module đã đăng ký)
    local ErrorHandler = {
        Name = "ErrorHandler",
        _history = {},
        _maxHistory = 100,
        _status = "NOT_STARTED",
    }
    function ErrorHandler.capture(moduleName, fnName, errMsg, context)
        local rec = {
            Module = tostring(moduleName or "Unknown"),
            Function = tostring(fnName or "?"),
            Error = tostring(errMsg or "unknown"),
            Context = tostring(context or ""),
            Timestamp = TimeHelper.formatClock(),
        }
        ErrorHandler._history[#ErrorHandler._history + 1] = rec
        while #ErrorHandler._history > ErrorHandler._maxHistory do
            table.remove(ErrorHandler._history, 1)
        end
        Logger.ERROR(rec.Module .. ":" .. rec.Function, rec.Error)
        return rec
    end
    function ErrorHandler.getHistory()
        return ErrorHandler._history
    end
    function ErrorHandler.getErrorCount()
        return #ErrorHandler._history
    end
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
    function ErrorHandler.init()
        ErrorHandler._status = "IMPLEMENTED"
        return true
    end
    function ErrorHandler.stop()
        ErrorHandler._status = "STOPPED"
        return true
    end
    function ErrorHandler.destroy()
        ErrorHandler._history = {}
        ErrorHandler._status = "DESTROYED"
        return true
    end
    function ErrorHandler.getStatus()
        return { name = ErrorHandler.Name, status = ErrorHandler._status, errorCount = #ErrorHandler._history }
    end
    registerModule("ErrorHandler", ErrorHandler)
end

-- ============================================================================
-- 04. CONSTANTS & CONFIG
-- ============================================================================
do
    local Constants = {
        Name = "Constants",
        WINDOW_WIDTH = 840,
        WINDOW_HEIGHT = 560,
        SIDEBAR_WIDTH = 190,
        TITLEBAR_HEIGHT = 42,
        SEARCHBAR_HEIGHT = 6,
        STATUSBAR_HEIGHT = 24,
        MIN_UI_SCALE = 0.65,
        MAX_UI_SCALE = 1.35,
        INTRO_DURATION_SEC = 4.0,
        INTRO_MAX_TIMEOUT_SEC = 6.0,
        AUTOSAVE_INTERVAL_SEC = 60,
        THEMES = { "GARDEN", "DARK", "GOLD" },
        REQUIRED_TABS = {
            { id = "MAIN", title = "MAIN", icon = "[*]", desc = "Tổng quan phiên, chỉ số thật và điều hướng nhanh." },
            { id = "CROPS", title = "CROPS", icon = "[C]", desc = "Cơ sở dữ liệu cây: tìm, lọc theo hạng, chi tiết và sưu tầm." },
            {
                id = "PLANNER",
                title = "GARDEN PLANNER",
                icon = "[G]",
                desc = "Lập kế hoạch các ô vườn và ước tính bằng giá bạn tự nhập.",
            },
            { id = "INVENTORY", title = "INVENTORY", icon = "[I]", desc = "Theo dõi sưu tầm cây và pet trong máy này." },
            { id = "PETS", title = "PETS", icon = "[P]", desc = "Tra cứu thú cưng tham khảo và đánh dấu đã sở hữu." },
            { id = "EVENTS", title = "EVENTS & GUIDE", icon = "[E]", desc = "Danh sách sự kiện/thời tiết để làm checklist theo dõi." },
            { id = "KEYS", title = "KEYS", icon = "[Key]", desc = "Xác thực key HL TEAM qua Liminal Server, HWID cá nhân, heartbeat phiên." },
            { id = "MUTATIONS", title = "MUTATIONS", icon = "[M]", desc = "Tra cứu mutation tham khảo và ghi nhận đã gặp." },
            {
                id = "SHOP",
                title = "SEED SHOP",
                icon = "[$]",
                desc = "Danh mục hạt giống trong shop (tham khảo, tồn kho thật là DATA NOT VERIFIED).",
            },
            { id = "CODES", title = "CODES", icon = "[@]", desc = "Quản lý code quà tặng bạn tự thêm và đánh dấu đã nhập." },
            { id = "DAILY", title = "DAILY", icon = "[D]", desc = "Checklist việc vườn hàng ngày lưu cục bộ." },
            { id = "PRICEBOOK", title = "PRICE BOOK", icon = "[%]", desc = "Sổ giá do bạn tự nhập và máy tính tiền nhanh theo số lượng." },
            { id = "SETTINGS", title = "SETTINGS", icon = "[=]", desc = "Theme, tỷ lệ UI, phím tắt và quản lý cấu hình." },
            { id = "DEBUG", title = "DEBUG", icon = "[!]", desc = "Nhật ký, chẩn đoán và nút PANIC." },
        },
        TAB_GROUPS = {
            { id = "HOME", title = "Trang Chủ / Home", icon = "[*]", tabs = { "MAIN", "INVENTORY", "DAILY", "CODES" } },
            { id = "GARDEN", title = "Vườn & Cây", icon = "[G]", tabs = { "CROPS", "PLANNER", "PETS", "EVENTS", "MUTATIONS", "SHOP", "PRICEBOOK" } },
            { id = "SYSTEM", title = "Hệ thống", icon = "[=]", tabs = { "KEYS", "SETTINGS", "DEBUG" } },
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

do
    local Config = {
        Name = "Config",
        FileName = "HL_TEAM_GAG2_HUB_v1.json",
        _status = "NOT_STARTED",
    }
    function Config.getDefaults()
        return {
            SchemaVersion = 1,
            AppVersion = "1.2.0",
            Theme = "GARDEN",
            UIScale = 1.0,
            AnimationSpeed = 1.0,
            ReducedMotion = false,
            NotificationsEnabled = true,
            ToggleKey = "RightShift",
            PanicKey = "End",
            DebugMode = false,
            AutoSave = true,
            SaveOnPanic = true,
            SidebarCollapsed = false,
            WindowMaximized = false,
            CollectedCrops = {},
            CollectedPets = {},
            CollectedMutations = {},
            CollectedShopSeeds = {},
            UserCodes = {},
            DailyChecks = {},
            UserPriceBook = {},
            PlannerSlots = {},
            PlannerPrices = {},
            EventChecks = {},
            StatsCounters = { Sessions = 1, PlannerEdits = 0, Collections = 0 },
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
            Theme = { type = "string", enum = { GARDEN = true, DARK = true, GOLD = true } },
            UIScale = { type = "number", min = 0.65, max = 1.35 },
            AnimationSpeed = { type = "number", min = 0.25, max = 2.5 },
            ReducedMotion = { type = "boolean" },
            NotificationsEnabled = { type = "boolean" },
            ToggleKey = { type = "string" },
            PanicKey = { type = "string" },
            DebugMode = { type = "boolean" },
            AutoSave = { type = "boolean" },
            SaveOnPanic = { type = "boolean" },
            SidebarCollapsed = { type = "boolean" },
            WindowMaximized = { type = "boolean" },
            CollectedCrops = { type = "table" },
            CollectedPets = { type = "table" },
            CollectedMutations = { type = "table" },
            CollectedShopSeeds = { type = "table" },
            UserCodes = { type = "table" },
            DailyChecks = { type = "table" },
            UserPriceBook = { type = "table" },
            PlannerSlots = { type = "table" },
            PlannerPrices = { type = "table" },
            EventChecks = { type = "table" },
            StatsCounters = { type = "table" },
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
-- 05. CONNECTION MANAGER + STATE MANAGER
-- ============================================================================
do
    local ErrorHandler = HL.ErrorHandler
    -- (alias Phase 26: tham chiếu tắt tới module đã đăng ký)
    local ConnectionManager = {
        Name = "ConnectionManager",
        _connections = {},
        _nextId = 1,
        _status = "NOT_STARTED",
    }
    function ConnectionManager.connect(owner, target, callback)
        if target == nil or type(target.Connect) ~= "function" or type(callback) ~= "function" then
            return nil
        end
        local id = "CONN_" .. tostring(ConnectionManager._nextId)
        ConnectionManager._nextId = ConnectionManager._nextId + 1
        local rec = { id = id, owner = tostring(owner or "Unknown"), active = true }
        local okConn, conn = pcall(function()
            return target:Connect(function(...)
                if rec.active then
                    local args = { ... }
                    local okCb, errCb = pcall(callback, unpackFn(args))
                    if not okCb then
                        ErrorHandler.capture(rec.owner, "ConnectionCallback", tostring(errCb), id)
                    end
                end
            end)
        end)
        if not okConn or conn == nil then
            return nil
        end
        rec.connection = conn
        ConnectionManager._connections[id] = rec
        return id
    end
    function ConnectionManager.disconnect(id)
        local rec = ConnectionManager._connections[id]
        if rec == nil then
            return false
        end
        rec.active = false
        if rec.connection ~= nil and type(rec.connection.Disconnect) == "function" then
            pcall(function()
                rec.connection:Disconnect()
            end)
        end
        ConnectionManager._connections[id] = nil
        return true
    end
    function ConnectionManager.disconnectByOwner(owner)
        local ownerName = tostring(owner or "")
        local ids = {}
        for id, rec in pairs(ConnectionManager._connections) do
            if rec.owner == ownerName then
                ids[#ids + 1] = id
            end
        end
        for i = 1, #ids do
            ConnectionManager.disconnect(ids[i])
        end
        return #ids
    end
    function ConnectionManager.disconnectAll()
        local ids = {}
        for id in pairs(ConnectionManager._connections) do
            ids[#ids + 1] = id
        end
        for i = 1, #ids do
            ConnectionManager.disconnect(ids[i])
        end
        return #ids
    end
    function ConnectionManager.getActiveCount()
        local n = 0
        for _ in pairs(ConnectionManager._connections) do
            n = n + 1
        end
        return n
    end
    function ConnectionManager.init()
        ConnectionManager._status = "IMPLEMENTED"
        return true
    end
    function ConnectionManager.stop()
        return true
    end
    function ConnectionManager.destroy()
        ConnectionManager.disconnectAll()
        ConnectionManager._status = "DESTROYED"
        return true
    end
    function ConnectionManager.getStatus()
        return { name = ConnectionManager.Name, status = ConnectionManager._status, activeCount = ConnectionManager.getActiveCount() }
    end
    registerModule("ConnectionManager", ConnectionManager)
end

do
    local Config = HL.Config
    local TableHelper = HL.TableHelper
    local ErrorHandler = HL.ErrorHandler
    -- (alias Phase 26: tham chiếu tắt tới module đã đăng ký)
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
            return false
        end
        if StateManager._defaults[key] ~= nil then
            return true
        end
        StateManager._defaults[key] = TableHelper.deepCopy(defaultValue)
        StateManager._store[key] = TableHelper.deepCopy(defaultValue)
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
            return false, "Invalid key"
        end
        local validator = StateManager._validators[key]
        if type(validator) == "function" then
            local okVal, valid, reason = pcall(validator, value)
            if not okVal or not valid then
                local errMsg = reason or tostring(valid) or "Validation failed"
                ErrorHandler.capture("StateManager", "set:" .. key, errMsg, tostring(source))
                return false, errMsg
            end
        end
        local oldValue = StateManager._store[key]
        if not force and oldValue == value and type(value) ~= "table" then
            return true, nil
        end
        StateManager._store[key] = value
        if StateManager._defaults[key] == nil then
            StateManager._defaults[key] = TableHelper.deepCopy(value)
        end
        local subs = StateManager._subscribers[key]
        if subs ~= nil then
            for i = 1, #subs do
                local sub = subs[i]
                if sub and sub.active and type(sub.callback) == "function" then
                    ErrorHandler.safeCall(sub.owner, "StateListener:" .. key, function()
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
        StateManager._subscribers[key][#StateManager._subscribers[key] + 1] = {
            id = subId,
            owner = tostring(owner or "Unknown"),
            callback = callback,
            active = true,
        }
        return subId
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
    function StateManager.init()
        local defaults = Config.getDefaults()
        local schema = Config.getSchema()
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
        StateManager.register("ActiveTab", "MAIN")
        StateManager.register("UIVisible", true)
        StateManager.register("UIMinimized", false)
        StateManager.register("SafeState", false)
        StateManager.register("IntroCompleted", false)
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
        return { name = StateManager.Name, status = StateManager._status, keyCount = TableHelper.count(StateManager._store) }
    end
    registerModule("StateManager", StateManager)
end

-- ============================================================================
-- 06. CONFIG MANAGER (JSON thuần Lua + schema + backup/migration cơ bản)
-- ============================================================================
do
    local Environment = HL.Environment
    local Config = HL.Config
    local StringHelper = HL.StringHelper
    local TableHelper = HL.TableHelper
    local TimeHelper = HL.TimeHelper
    local Logger = HL.Logger
    local ErrorHandler = HL.ErrorHandler
    local StateManager = HL.StateManager
    -- (alias Phase 26: tham chiếu tắt tới module đã đăng ký)
    local ConfigManager = {
        Name = "ConfigManager",
        _memoryStorage = {},
        _lastStatusText = "Chưa lưu",
        _autoSaveLoop = nil,
        _status = "NOT_STARTED",
    }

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
            return '"' .. StringHelper.escapeJson(val) .. '"'
        elseif t == "table" then
            if TableHelper.isArray(val) then
                local parts = {}
                for i = 1, #val do
                    parts[#parts + 1] = jsonEncodeValue(val[i], depth + 1)
                end
                return "[" .. table.concat(parts, ",") .. "]"
            end
            local sortedKeys = {}
            for k in pairs(val) do
                sortedKeys[#sortedKeys + 1] = k
            end
            table.sort(sortedKeys, function(a, b)
                return tostring(a) < tostring(b)
            end)
            local parts = {}
            for i = 1, #sortedKeys do
                local k = sortedKeys[i]
                parts[#parts + 1] = '"' .. StringHelper.escapeJson(tostring(k)) .. '":' .. jsonEncodeValue(val[k], depth + 1)
            end
            return "{" .. table.concat(parts, ",") .. "}"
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

    function ConfigManager.jsonDecode(str)
        if type(str) ~= "string" then
            return nil, "Đầu vào JSON không phải chuỗi"
        end
        local len = #str
        local pos = 1
        local parseDepth = 0
        local MAX_DEPTH = 64
        local parseValue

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

        local function parseString()
            pos = pos + 1
            local buf = {}
            while pos <= len do
                local ch = string.sub(str, pos, pos)
                if ch == '"' then
                    pos = pos + 1
                    return table.concat(buf)
                elseif ch == "\\" then
                    local esc = string.sub(str, pos + 1, pos + 1)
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
                        local hex = string.sub(str, pos + 2, pos + 5)
                        local code = tonumber(hex, 16)
                        if not code then
                            error("Mã \\u không hợp lệ")
                        end
                        buf[#buf + 1] = code < 128 and string.char(code) or "?"
                        pos = pos + 4
                    else
                        error("Ký tự escape không hợp lệ: \\" .. esc)
                    end
                    pos = pos + 2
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
            local eChar = string.sub(str, pos, pos)
            if eChar == "e" or eChar == "E" then
                pos = pos + 1
                local sign = string.sub(str, pos, pos)
                if sign == "+" or sign == "-" then
                    pos = pos + 1
                end
                while pos <= len and string.match(string.sub(str, pos, pos), "%d") do
                    pos = pos + 1
                end
            end
            local num = tonumber(string.sub(str, startPos, pos - 1))
            if num == nil then
                error("Số JSON không hợp lệ")
            end
            return num
        end

        local function parseArray()
            pos = pos + 1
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
                    error("Kỳ vọng ',' hoặc ']' trong mảng JSON")
                end
            end
        end

        local function parseObject()
            pos = pos + 1
            local obj = {}
            skipWS()
            if string.sub(str, pos, pos) == "}" then
                pos = pos + 1
                return obj
            end
            while true do
                skipWS()
                if string.sub(str, pos, pos) ~= '"' then
                    error("Kỳ vọng key dạng chuỗi trong JSON")
                end
                local k = parseString()
                skipWS()
                if string.sub(str, pos, pos) ~= ":" then
                    error("Kỳ vọng ':' sau key JSON")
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
                    error("Kỳ vọng ',' hoặc '}' trong object JSON")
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
                if parseDepth > MAX_DEPTH then
                    error("JSON lồng quá sâu (tối đa 64 cấp)")
                end
                local r = parseObject()
                parseDepth = parseDepth - 1
                return r
            elseif ch == "[" then
                parseDepth = parseDepth + 1
                if parseDepth > MAX_DEPTH then
                    error("JSON lồng quá sâu (tối đa 64 cấp)")
                end
                local r = parseArray()
                parseDepth = parseDepth - 1
                return r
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
            error("Ký tự JSON không hợp lệ '" .. ch .. "'")
        end

        local ok, result = pcall(function()
            local v = parseValue()
            skipWS()
            if pos <= len then
                error("Dữ liệu thừa sau JSON")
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
        local schema = Config.getSchema()
        for key, rule in pairs(schema) do
            local val = tbl[key]
            if val ~= nil then
                if type(val) ~= rule.type then
                    return false, string.format("Trường '%s' sai kiểu (nhận %s, cần %s)", key, type(val), rule.type)
                end
                if rule.min ~= nil and val < rule.min then
                    return false, key .. " nhỏ hơn giới hạn tối thiểu"
                end
                if rule.max ~= nil and val > rule.max then
                    return false, key .. " vượt giới hạn tối đa"
                end
                if rule.enum ~= nil and not rule.enum[val] then
                    return false, key .. " có giá trị không hợp lệ '" .. tostring(val) .. "'"
                end
            end
        end
        return true, nil
    end

    function ConfigManager.migrate(tbl)
        if type(tbl) ~= "table" then
            return tbl
        end
        local cur = Config.getDefaults().SchemaVersion or 1
        if type(tbl.SchemaVersion) ~= "number" or tbl.SchemaVersion < cur then
            tbl.SchemaVersion = cur
        end
        local themes = Config.getSchema().Theme.enum or {}
        if type(tbl.Theme) == "string" and not themes[tbl.Theme] then
            tbl.Theme = "GARDEN"
        end
        return tbl
    end

    function ConfigManager.collectCurrentConfig()
        local defaults = Config.getDefaults()
        local out = {}
        for k, defVal in pairs(defaults) do
            local v = StateManager.get(k)
            if v ~= nil then
                out[k] = TableHelper.deepCopy(v)
            else
                out[k] = TableHelper.deepCopy(defVal)
            end
        end
        return out
    end

    local function writeRawFile(fileName, content)
        local wf = Environment.getGlobal("writefile")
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
        local isf = Environment.getGlobal("isfile")
        local rf = Environment.getGlobal("readfile")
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
        local df = Environment.getGlobal("delfile")
        if type(df) == "function" then
            local ok, err = pcall(df, fileName)
            if not ok then
                return false, "Lỗi delfile: " .. tostring(err)
            end
            ConfigManager._memoryStorage[fileName] = nil
            return true, "ExecutorFS"
        end
        ConfigManager._memoryStorage[fileName] = nil
        return true, "MemoryFallback"
    end

    function ConfigManager.export()
        local cfg = ConfigManager.collectCurrentConfig()
        local valid, reason = ConfigManager.validate(cfg)
        if not valid then
            ErrorHandler.capture("ConfigManager", "export", reason, "Validation")
            return nil, reason
        end
        local jsonStr, encErr = ConfigManager.jsonEncode(cfg)
        if not jsonStr then
            ErrorHandler.capture("ConfigManager", "export", encErr, "JSONEncode")
            return nil, encErr
        end
        return jsonStr, nil
    end

    function ConfigManager.import(jsonStr)
        local decoded, decErr = ConfigManager.jsonDecode(jsonStr)
        if not decoded then
            ErrorHandler.capture("ConfigManager", "import", decErr, "JSONDecode")
            return false, decErr
        end
        decoded = ConfigManager.migrate(decoded)
        local valid, valErr = ConfigManager.validate(decoded)
        if not valid then
            ErrorHandler.capture("ConfigManager", "import", valErr, "ValidationGuard")
            return false, valErr
        end
        local merged = TableHelper.mergeDefaults(decoded, Config.getDefaults())
        local schema = Config.getSchema()
        for k in pairs(schema) do
            if merged[k] ~= nil then
                StateManager.set(k, merged[k], "ConfigImport", true)
            end
        end
        ConfigManager._lastStatusText = "Đã nạp lúc " .. TimeHelper.formatClock()
        Logger.INFO("ConfigManager", "Import cấu hình thành công")
        return true, nil
    end

    function ConfigManager.save()
        local jsonStr, err = ConfigManager.export()
        if not jsonStr then
            ConfigManager._lastStatusText = "Lỗi lưu: " .. tostring(err)
            return false, err
        end
        local existingRaw = readRawFile(Config.FileName)
        if existingRaw ~= nil then
            writeRawFile(Config.FileName .. ".bak", existingRaw)
        end
        local okWrite, backend = writeRawFile(Config.FileName, jsonStr)
        if not okWrite then
            ConfigManager._lastStatusText = "Lỗi ghi file"
            return false, backend
        end
        ConfigManager._lastStatusText = "Đã lưu (" .. backend .. ") lúc " .. TimeHelper.formatClock()
        return true, backend
    end

    function ConfigManager.load()
        local raw, backendOrErr = readRawFile(Config.FileName)
        if not raw then
            Logger.INFO("ConfigManager", "Chưa nạp file cấu hình: " .. tostring(backendOrErr))
            return false, backendOrErr
        end
        local okImp, impErr = ConfigManager.import(raw)
        if not okImp then
            ConfigManager._lastStatusText = "Từ chối dữ liệu cấu hình lỗi"
            return false, impErr
        end
        ConfigManager._lastStatusText = "Đã tải (" .. tostring(backendOrErr) .. ") lúc " .. TimeHelper.formatClock()
        return true, backendOrErr
    end

    function ConfigManager.delete()
        return deleteRawFile(Config.FileName)
    end

    function ConfigManager.reset()
        local defaults = Config.getDefaults()
        for k, v in pairs(defaults) do
            StateManager.set(k, TableHelper.deepCopy(v), "ConfigReset", true)
        end
        ConfigManager._lastStatusText = "Đã khôi phục mặc định"
        return true
    end

    function ConfigManager.start()
        if ConfigManager._autoSaveLoop ~= nil then
            return true
        end
        ConfigManager._autoSaveLoop = HL.Utility.LoopManager.createLoop("ConfigAutoSave", "ConfigManager", 60, function()
            if StateManager.get("AutoSave", true) == true then
                ConfigManager.save()
            end
        end)
        ConfigManager._autoSaveLoop:start()
        return true
    end

    function ConfigManager.init()
        ConfigManager._status = "IMPLEMENTED"
        return true
    end
    function ConfigManager.stop()
        if ConfigManager._autoSaveLoop ~= nil then
            ConfigManager._autoSaveLoop:stop()
            ConfigManager._autoSaveLoop = nil
        end
        ConfigManager._status = "STOPPED"
        return true
    end
    function ConfigManager.destroy()
        ConfigManager.stop()
        ConfigManager._status = "DESTROYED"
        return true
    end
    function ConfigManager.getStatus()
        return { name = ConfigManager.Name, status = ConfigManager._status, lastStatus = ConfigManager._lastStatusText }
    end
    registerModule("ConfigManager", ConfigManager)
end

-- ============================================================================
-- 07. THEME MANAGER (GARDEN mặc định + DARK + GOLD)
-- ============================================================================
do
    local Environment = HL.Environment
    local Constants = HL.Constants
    local Logger = HL.Logger
    local ErrorHandler = HL.ErrorHandler
    local StateManager = HL.StateManager
    -- (alias Phase 26: tham chiếu tắt tới module đã đăng ký)
    local ThemeManager = {
        Name = "ThemeManager",
        _palettes = {
            GARDEN = {
                Name = "GARDEN",
                Background = "#07100A",
                Secondary = "#0C1810",
                Panel = "#13251A",
                PanelHover = "#1B3524",
                Primary = "#4ADE80",
                Purple = "#A3E635",
                Cyan = "#FACC15",
                Text = "#F0FDF4",
                Muted = "#9DB8A6",
                Success = "#4ADE80",
                Warning = "#FACC15",
                Error = "#F87171",
                Border = "#24402E",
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
                Muted = "#A8B0C4",
                Success = "#34D399",
                Warning = "#FBBF24",
                Error = "#F87171",
                Border = "#2A3142",
            },
            GOLD = {
                Name = "GOLD",
                Background = "#120E07",
                Secondary = "#1C1710",
                Panel = "#292017",
                PanelHover = "#3A2C1D",
                Primary = "#FACC15",
                Purple = "#F59E0B",
                Cyan = "#FDE68A",
                Text = "#FFFBEA",
                Muted = "#C2B299",
                Success = "#4ADE80",
                Warning = "#FBBF24",
                Error = "#FB7185",
                Border = "#453722",
            },
        },
        _colorCache = {},
        _bindings = {},
        _listeners = {},
        _currentName = "GARDEN",
        _status = "NOT_STARTED",
    }
    function ThemeManager.getPaletteNames()
        return Constants.THEMES
    end
    function ThemeManager.getTheme(name)
        local key = name or ThemeManager._currentName or "GARDEN"
        return ThemeManager._palettes[key] or ThemeManager._palettes.GARDEN
    end
    function ThemeManager.getHex(role, themeName)
        local pal = ThemeManager.getTheme(themeName)
        return pal[role] or pal.Text
    end
    function ThemeManager.getColor(role, themeName)
        local tName = themeName or ThemeManager._currentName or "GARDEN"
        if not ThemeManager._colorCache[tName] then
            ThemeManager._colorCache[tName] = {}
        end
        if not ThemeManager._colorCache[tName][role] then
            ThemeManager._colorCache[tName][role] = Environment.Color3FromHex(ThemeManager.getHex(role, tName))
        end
        return ThemeManager._colorCache[tName][role]
    end
    function ThemeManager.bind(instance, propMap, owner)
        if instance == nil or type(propMap) ~= "table" then
            return nil
        end
        local entry = { instance = instance, propMap = propMap, owner = tostring(owner or "UI"), active = true }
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
                ErrorHandler.safeCall(l.owner, "ThemeChanged", function()
                    l.fn(ThemeManager._currentName, ThemeManager.getTheme())
                end, "ThemeManager")
            end
        end
    end
    function ThemeManager.setTheme(name)
        if ThemeManager._palettes[name] == nil then
            ErrorHandler.capture("ThemeManager", "setTheme", "Chủ đề không tồn tại: " .. tostring(name), "Theme")
            return false
        end
        ThemeManager._currentName = name
        StateManager.set("Theme", name, "ThemeManager")
        ThemeManager.applyAll()
        Logger.INFO("ThemeManager", "Đã chuyển giao diện sang " .. name)
        return true
    end
    function ThemeManager.init()
        local initial = StateManager.get("Theme", "GARDEN")
        if ThemeManager._palettes[initial] == nil then
            initial = "GARDEN"
        end
        ThemeManager._currentName = initial
        StateManager.subscribe("Theme", "ThemeManager", function(newVal)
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
        return { name = ThemeManager.Name, status = ThemeManager._status, currentTheme = ThemeManager._currentName, boundInstances = #ThemeManager._bindings }
    end
    registerModule("ThemeManager", ThemeManager)
end

-- ============================================================================
-- 08. TWEEN ENGINE (đơn giản: TweenService nếu có, ngược lại đặt thẳng thuộc tính)
-- ============================================================================
do
    local Environment = HL.Environment
    local StateManager = HL.StateManager
    -- (alias Phase 26: tham chiếu tắt tới module đã đăng ký)
    local TweenEngine = {
        Name = "TweenEngine",
        _active = {},
        _status = "NOT_STARTED",
    }
    local function getTweenService()
        return Environment.getService("TweenService")
    end
    function TweenEngine.play(obj, duration, props, opts)
        if obj == nil or type(props) ~= "table" then
            return nil
        end
        local options = opts or {}
        local owner = tostring(options.owner or "Tween")
        local dur = tonumber(duration) or 0.2
        if StateManager.get("ReducedMotion", false) == true and not options.ignoreReduced then
            dur = 0
        end
        local speed = tonumber(StateManager.get("AnimationSpeed", 1.0)) or 1.0
        if speed > 0 then
            dur = dur / speed
        end
        local ts = getTweenService()
        if ts ~= nil and type(ts.Create) == "function" and dur > 0 then
            local ok, tween = pcall(function()
                local ti = Environment.getGlobal("TweenInfo")
                local info
                if ti ~= nil and ti.new then
                    info = ti.new(dur, options.style and Environment.EnumItem("EasingStyle", options.style, options.style) or nil, nil, 0, false, 0)
                end
                return ts:Create(obj, info, props)
            end)
            if ok and tween ~= nil then
                TweenEngine._active[#TweenEngine._active + 1] = { tween = tween, owner = owner }
                pcall(function()
                    tween:Play()
                end)
                return tween
            end
        end
        for k, v in pairs(props) do
            pcall(function()
                obj[k] = v
            end)
        end
        return nil
    end
    function TweenEngine.cancelByOwner(owner)
        local ownerName = tostring(owner or "")
        for i = #TweenEngine._active, 1, -1 do
            if TweenEngine._active[i].owner == ownerName then
                pcall(function()
                    TweenEngine._active[i].tween:Cancel()
                end)
                table.remove(TweenEngine._active, i)
            end
        end
    end
    function TweenEngine.cancelAll()
        for i = #TweenEngine._active, 1, -1 do
            pcall(function()
                TweenEngine._active[i].tween:Cancel()
            end)
            table.remove(TweenEngine._active, i)
        end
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
        return { name = TweenEngine.Name, status = TweenEngine._status, activeCount = #TweenEngine._active }
    end
    registerModule("TweenEngine", TweenEngine)
end

-- ============================================================================
-- 09. NOTIFICATION MANAGER
-- ============================================================================
do
    local Environment = HL.Environment
    local TimeHelper = HL.TimeHelper
    local StateManager = HL.StateManager
    local ThemeManager = HL.ThemeManager
    -- (alias Phase 26: tham chiếu tắt tới module đã đăng ký)
    local NotificationManager = {
        Name = "NotificationManager",
        _container = nil,
        _history = {},
        _status = "NOT_STARTED",
    }
    function NotificationManager.bindContainer(container)
        NotificationManager._container = container
    end
    function NotificationManager.push(entry)
        local e = type(entry) == "table" and entry or { message = tostring(entry) }
        local rec = {
            title = tostring(e.title or "HL TEAM GAG"),
            message = tostring(e.message or ""),
            type = tostring(e.type or "INFO"),
            at = TimeHelper.formatClock(),
        }
        NotificationManager._history[#NotificationManager._history + 1] = rec
        while #NotificationManager._history > 60 do
            table.remove(NotificationManager._history, 1)
        end
        if StateManager.get("NotificationsEnabled", true) == false then
            return rec
        end
        if NotificationManager._container == nil then
            return rec
        end
        pcall(function()
            local Inst = Environment.InstanceNew
            local card = Inst("Frame", NotificationManager._container)
            card.Size = Environment.UDim2New(0, 270, 0, 54)
            card.BorderSizePixel = 0
            Inst("UICorner", card).CornerRadius = Environment.UDimNew(0, 8)
            ThemeManager.bind(card, { BackgroundColor3 = "Panel" }, "NotificationManager")
            local titleLbl = Inst("TextLabel", card)
            titleLbl.Position = Environment.UDim2New(0, 10, 0, 4)
            titleLbl.Size = Environment.UDim2New(1, -20, 0, 16)
            titleLbl.BackgroundTransparency = 1
            titleLbl.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
            titleLbl.Text = rec.title
            titleLbl.TextSize = 12
            titleLbl.Font = Environment.EnumItem("Font", "GothamBold", "GothamBold")
            ThemeManager.bind(
                titleLbl,
                { TextColor3 = rec.type == "ERROR" and "Error" or (rec.type == "SUCCESS" and "Success" or "Text") },
                "NotificationManager"
            )
            local msgLbl = Inst("TextLabel", card)
            msgLbl.Position = Environment.UDim2New(0, 10, 0, 22)
            msgLbl.Size = Environment.UDim2New(1, -20, 0, 26)
            msgLbl.BackgroundTransparency = 1
            msgLbl.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
            msgLbl.TextYAlignment = Environment.EnumItem("TextYAlignment", "Top", "Top")
            msgLbl.TextWrapped = true
            msgLbl.Text = rec.message
            msgLbl.TextSize = 11
            msgLbl.Font = Environment.EnumItem("Font", "GothamMedium", "GothamMedium")
            ThemeManager.bind(msgLbl, { TextColor3 = "Muted" }, "NotificationManager")
            Environment.taskWait(0)
            local delayFn = Environment.getGlobal("task")
            if type(delayFn) == "table" and type(delayFn.delay) == "function" then
                delayFn.delay(4, function()
                    pcall(function()
                        card:Destroy()
                    end)
                end)
            end
        end)
        return rec
    end
    function NotificationManager.getHistory()
        local out = {}
        for i = 1, #NotificationManager._history do
            out[i] = NotificationManager._history[i]
        end
        return out
    end
    function NotificationManager.init()
        NotificationManager._status = "IMPLEMENTED"
        return true
    end
    function NotificationManager.stop()
        return true
    end
    function NotificationManager.destroy()
        NotificationManager._container = nil
        NotificationManager._history = {}
        NotificationManager._status = "DESTROYED"
        return true
    end
    function NotificationManager.getStatus()
        return { name = NotificationManager.Name, status = NotificationManager._status, historyCount = #NotificationManager._history }
    end
    registerModule("NotificationManager", NotificationManager)
end

-- ============================================================================
-- 10. INPUT MANAGER (drag + phím tắt) & DEVICE MANAGER
-- ============================================================================
do
    local Environment = HL.Environment
    local TableHelper = HL.TableHelper
    local ErrorHandler = HL.ErrorHandler
    local ConnectionManager = HL.ConnectionManager
    -- (alias Phase 26: tham chiếu tắt tới module đã đăng ký)
    local InputManager = {
        Name = "InputManager",
        _keybinds = {},
        _status = "NOT_STARTED",
    }
    local function normalizeKeyName(keyName)
        local s = tostring(keyName or "")
        s = string.gsub(s, "^Enum%.KeyCode%.", "")
        s = string.gsub(s, "^KeyCode%.", "")
        return s
    end
    InputManager.normalizeKeyName = normalizeKeyName
    function InputManager.registerKeybind(actionName, keyName, owner, callback)
        local name = tostring(actionName or "")
        if name == "" or type(callback) ~= "function" then
            return false
        end
        InputManager._keybinds[name] = {
            action = name,
            keyName = normalizeKeyName(keyName),
            owner = tostring(owner or "Unknown"),
            callback = callback,
        }
        local uis = Environment.getService("UserInputService")
        if uis ~= nil and uis.InputBegan ~= nil then
            ConnectionManager.connect(owner, uis.InputBegan, function(input, processed)
                if processed then
                    return
                end
                local kb = InputManager._keybinds[name]
                if kb ~= nil and input ~= nil and input.KeyCode ~= nil then
                    local codeName = tostring(input.KeyCode.Name or input.KeyCode)
                    if normalizeKeyName(codeName) == kb.keyName then
                        ErrorHandler.safeCall(kb.owner, "Keybind:" .. name, kb.callback, "InputManager")
                    end
                end
            end)
        end
        return true
    end
    function InputManager.updateKeybind(actionName, newKeyName)
        local kb = InputManager._keybinds[tostring(actionName or "")]
        if kb == nil then
            return false
        end
        kb.keyName = normalizeKeyName(newKeyName)
        return true
    end
    function InputManager.makeDraggable(dragHandle, targetFrame, owner)
        if dragHandle == nil or targetFrame == nil then
            return false
        end
        local dragging = false
        local dragStart, frameStart
        local uis = Environment.getService("UserInputService")
        local function onBegan(input)
            if input == nil then
                return
            end
            local ut = input.UserInputType
            if ut == Environment.EnumItem("UserInputType", "MouseButton1", "MouseButton1") or ut == Environment.EnumItem("UserInputType", "Touch", "Touch") then
                dragging = true
                dragStart = input.Position
                frameStart = targetFrame.Position
            end
        end
        local function onChanged(input)
            if not dragging or input == nil then
                return
            end
            local delta = input.Position - dragStart
            local base = frameStart
            pcall(function()
                targetFrame.Position = Environment.UDim2New(base.X.Scale, base.X.Offset + delta.X, base.Y.Scale, base.Y.Offset + delta.Y)
            end)
        end
        local function onEnded(input)
            if input == nil then
                return
            end
            local ut = input.UserInputType
            if ut == Environment.EnumItem("UserInputType", "MouseButton1", "MouseButton1") or ut == Environment.EnumItem("UserInputType", "Touch", "Touch") then
                dragging = false
            end
        end
        if uis ~= nil then
            ConnectionManager.connect(owner, dragHandle.InputBegan, onBegan)
            ConnectionManager.connect(owner, uis.InputChanged, onChanged)
            ConnectionManager.connect(owner, uis.InputEnded, onEnded)
        else
            ConnectionManager.connect(owner, dragHandle.InputBegan, onBegan)
            ConnectionManager.connect(owner, dragHandle.InputChanged, onChanged)
            ConnectionManager.connect(owner, dragHandle.InputEnded, onEnded)
        end
        return true
    end
    function InputManager.init()
        InputManager._status = "IMPLEMENTED"
        return true
    end
    function InputManager.stop()
        return true
    end
    function InputManager.destroy()
        InputManager._keybinds = {}
        InputManager._status = "DESTROYED"
        return true
    end
    function InputManager.getStatus()
        return { name = InputManager.Name, status = InputManager._status, keybindCount = TableHelper.count(InputManager._keybinds) }
    end
    registerModule("InputManager", InputManager)
end

do
    local Environment = HL.Environment
    local Constants = HL.Constants
    local MathHelper = HL.MathHelper
    local StateManager = HL.StateManager
    -- (alias Phase 26: tham chiếu tắt tới module đã đăng ký)
    local DeviceManager = {
        Name = "DeviceManager",
        _status = "NOT_STARTED",
    }
    function DeviceManager.getDeviceInfo()
        local uis = Environment.getService("UserInputService")
        if uis == nil then
            return { Platform = "Headless", TouchEnabled = false, KeyboardEnabled = true, MouseEnabled = false, IsMobile = false }
        end
        local touch = uis.TouchEnabled == true
        local kb = uis.KeyboardEnabled == true
        local mouse = uis.MouseEnabled == true
        local platform = "Desktop"
        if touch and not mouse and not kb then
            platform = "Mobile"
        elseif touch then
            platform = "Touch/Hybrid"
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
        local ws = Environment.getWorkspace()
        if ws ~= nil and ws.CurrentCamera ~= nil and ws.CurrentCamera.ViewportSize ~= nil then
            return ws.CurrentCamera.ViewportSize
        end
        return { X = 1280, Y = 720 }
    end
    function DeviceManager.getGuiInset()
        local gs = Environment.getService("GuiService")
        if gs ~= nil and type(gs.GetGuiInset) == "function" then
            local ok, topLeft, bottomRight = pcall(function()
                return gs:GetGuiInset()
            end)
            if ok and topLeft ~= nil then
                return topLeft, bottomRight
            end
        end
        return { X = 0, Y = 0 }, { X = 0, Y = 0 }
    end
    function DeviceManager.computeResponsiveScale(baseW, baseH, userScale)
        local vp = DeviceManager.getViewportSize()
        local topInset = DeviceManager.getGuiInset()
        local usableW = math.max(320, (vp.X or 1280) - 24)
        local usableH = math.max(240, (vp.Y or 720) - (topInset.Y or 0) - 24)
        local fitScale = math.min(1.0, math.min(usableW / (baseW or Constants.WINDOW_WIDTH), usableH / (baseH or Constants.WINDOW_HEIGHT)))
        local uScale = tonumber(userScale) or tonumber(StateManager.get("UIScale", 1.0)) or 1.0
        return MathHelper.clamp(fitScale * uScale, 0.35, Constants.MAX_UI_SCALE)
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
        return { name = DeviceManager.Name, status = DeviceManager._status, device = DeviceManager.getDeviceInfo() }
    end
    registerModule("DeviceManager", DeviceManager)
end

-- ============================================================================
-- 11. UTILITY (LoopManager có watchdog, snapshot, clipboard, quét workspace)
-- ============================================================================
do
    local Environment = HL.Environment
    local MathHelper = HL.MathHelper
    local TableHelper = HL.TableHelper
    local Logger = HL.Logger
    local ErrorHandler = HL.ErrorHandler
    local ConnectionManager = HL.ConnectionManager
    local NotificationManager = HL.NotificationManager
    -- (alias Phase 26: tham chiếu tắt tới module đã đăng ký)
    local Utility = {
        Name = "Utility",
        LoopManager = { _loops = {} },
        _status = "NOT_STARTED",
    }

    function Utility.LoopManager.createLoop(loopName, owner, intervalSec, tickFn)
        if type(loopName) ~= "string" or loopName == "" or type(tickFn) ~= "function" then
            ErrorHandler.capture("LoopManager", "createLoop", "Tên vòng lặp/hàm tick không hợp lệ", tostring(owner))
            return nil
        end
        if Utility.LoopManager._loops[loopName] ~= nil then
            Logger.WARN("LoopManager", "Tránh tạo vòng lặp trùng tên: " .. loopName)
            return Utility.LoopManager._loops[loopName]
        end
        local interval = math.max(0.05, tonumber(intervalSec) or 0.5)
        local ownerName = tostring(owner or "Unknown")
        local running, destroyed = false, false
        local tickCount, lastRunClock = 0, 0
        local consecErrors = 0
        local MAX_CONSEC_ERRORS = 5
        local hbConnId = nil
        local threadHandle = nil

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
        local function runTick(dt)
            tickCount = tickCount + 1
            local okTick = ErrorHandler.safeCall(ownerName, "Loop:" .. loopName, function()
                tickFn(dt, tickCount)
            end, "LoopManager")
            if okTick then
                consecErrors = 0
            else
                consecErrors = consecErrors + 1
                if consecErrors >= MAX_CONSEC_ERRORS and running then
                    loopObj:stop()
                    Logger.WARN("LoopManager", "Watchdog dừng vòng lặp '" .. loopName .. "' sau " .. tostring(MAX_CONSEC_ERRORS) .. " lỗi liên tiếp")
                    pcall(function()
                        NotificationManager.push({ title = "Loop watchdog", message = "Đã dừng '" .. loopName .. "' vì lỗi lặp lại", type = "WARN" })
                    end)
                end
            end
            return okTick
        end
        function loopObj:start()
            if destroyed or running then
                return false
            end
            running = true
            lastRunClock = 0
            local rs = Environment.getService("RunService")
            if rs ~= nil and rs.Heartbeat then
                hbConnId = ConnectionManager.connect(ownerName, rs.Heartbeat, function(dt)
                    if not running or destroyed then
                        return
                    end
                    local now = os.clock()
                    if (now - lastRunClock) >= interval then
                        lastRunClock = now
                        runTick(dt)
                    end
                end)
            else
                threadHandle = Environment.taskSpawn(function()
                    if running and not destroyed then
                        runTick(interval)
                    end
                end)
            end
            return true
        end
        function loopObj:stepManual(dt)
            if not running or destroyed then
                return false
            end
            return runTick(dt or interval)
        end
        function loopObj:stop()
            if not running then
                return false
            end
            running = false
            if hbConnId ~= nil then
                ConnectionManager.disconnect(hbConnId)
                hbConnId = nil
            end
            if threadHandle ~= nil then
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
        local keys = TableHelper.keys(Utility.LoopManager._loops)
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
        local sc = Environment.getGlobal("setclipboard")
        if type(sc) == "function" then
            local ok, err = pcall(sc, tostring(text or ""))
            if ok then
                return true, "Copied"
            end
            return false, tostring(err)
        end
        return false, "setclipboard không được hỗ trợ trong môi trường này"
    end

    function Utility.readPlayerSnapshot()
        local snap = {
            PlayerName = "N/A",
            DisplayName = "N/A",
            UserId = "N/A",
            CharacterState = "No Character",
            Health = "N/A",
            MaxHealth = "N/A",
            Level = "N/A",
            Currency = "N/A",
            PositionText = "N/A",
            PlaceId = "N/A",
            JobId = "N/A",
        }
        local g = Environment.getGame()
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
        local players = Environment.getService("Players")
        if players == nil or players.LocalPlayer == nil then
            return snap
        end
        local lp = players.LocalPlayer
        pcall(function()
            snap.PlayerName = tostring(lp.Name or "N/A")
            snap.DisplayName = tostring(lp.DisplayName or snap.PlayerName)
            snap.UserId = tostring(lp.UserId or "N/A")
        end)
        pcall(function()
            local dataFolder = lp:FindFirstChild("Data") or lp:FindFirstChild("leaderstats")
            if dataFolder ~= nil then
                local lv = dataFolder:FindFirstChild("Level")
                local money = dataFolder:FindFirstChild("Money")
                    or dataFolder:FindFirstChild("Sheckles")
                    or dataFolder:FindFirstChild("Cash")
                    or dataFolder:FindFirstChild("Beli")
                if lv ~= nil and lv.Value ~= nil then
                    snap.Level = tostring(lv.Value)
                end
                if money ~= nil and money.Value ~= nil then
                    snap.Currency = MathHelper.formatNumber(money.Value)
                end
            end
        end)
        local char = lp.Character
        if char ~= nil then
            pcall(function()
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum ~= nil then
                    snap.Health = string.format("%.0f", tonumber(hum.Health) or 0)
                    snap.MaxHealth = string.format("%.0f", tonumber(hum.MaxHealth) or 0)
                    snap.CharacterState = (tonumber(hum.Health) or 0) <= 0 and "Defeated" or "Alive"
                else
                    snap.CharacterState = "Loaded (No Humanoid)"
                end
                local hrp = char:FindFirstChild("HumanoidRootPart")
                if hrp ~= nil and hrp.Position ~= nil then
                    local p = hrp.Position
                    snap.PositionText = string.format("%.1f, %.1f, %.1f", p.X, p.Y, p.Z)
                end
            end)
        end
        return snap
    end

    function Utility.safeWorkspaceScan(filterFn, maxResults, opts)
        local ws = Environment.getWorkspace()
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
            local okKids, resKids = pcall(function()
                return node:GetChildren()
            end)
            if okKids and type(resKids) == "table" then
                for i = #resKids, 1, -1 do
                    stack[#stack + 1] = { obj = resKids[i], depth = depth }
                end
            end
        end
        pushChildren(ws, 1)
        while #stack > 0 and #out < limit and visited < maxVisited do
            local item = stack[#stack]
            stack[#stack] = nil
            local obj = item.obj
            if obj ~= nil and options.dedupe ~= false then
                if seen[obj] then
                    obj = nil
                else
                    seen[obj] = true
                end
            end
            if obj ~= nil then
                visited = visited + 1
                local matched = true
                if filterFn ~= nil then
                    local okFilter, resFilter = pcall(filterFn, obj)
                    matched = okFilter and (resFilter == true)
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
        return { name = Utility.Name, status = Utility._status, activeLoops = Utility.LoopManager.getActiveCount() }
    end
    registerModule("Utility", Utility)
end

-- ============================================================================
-- 12. PERFORMANCE MONITOR
-- ============================================================================
do
    local Environment = HL.Environment
    local TimeHelper = HL.TimeHelper
    local ErrorHandler = HL.ErrorHandler
    local ConnectionManager = HL.ConnectionManager
    local Utility = HL.Utility
    -- (alias Phase 26: tham chiếu tắt tới module đã đăng ký)
    local PerformanceMonitor = {
        Name = "PerformanceMonitor",
        _fps = 0,
        _frameCount = 0,
        _accum = 0,
        _pingText = "UNAVAILABLE",
        _memoryText = "UNAVAILABLE",
        _renderConnId = nil,
        _sampleLoop = nil,
        _status = "NOT_STARTED",
    }
    local function readPingAndMemory()
        local stats = Environment.getService("Stats")
        if stats ~= nil then
            local okMem, memMb = pcall(function()
                if type(stats.GetTotalMemoryUsageMb) == "function" then
                    return stats:GetTotalMemoryUsageMb()
                end
                return nil
            end)
            if okMem and type(memMb) == "number" then
                PerformanceMonitor._memoryText = string.format("%.1f MB", memMb)
            end
            local okPing, pingVal = pcall(function()
                local net = stats:FindFirstChild("Network")
                if net ~= nil then
                    local serverStats = net:FindFirstChild("ServerStatsItem")
                    if serverStats ~= nil then
                        local item = serverStats:FindFirstChild("Data Ping")
                        if item ~= nil and item.Value ~= nil then
                            return item.Value
                        end
                    end
                end
                return nil
            end)
            if okPing and type(pingVal) == "number" then
                PerformanceMonitor._pingText = string.format("%d ms", math.floor(pingVal))
            end
        end
    end
    function PerformanceMonitor.sampleNow()
        readPingAndMemory()
        return PerformanceMonitor.getMetrics()
    end
    function PerformanceMonitor.getMetrics()
        return {
            FPS = PerformanceMonitor._fps,
            Ping = PerformanceMonitor._pingText,
            Memory = PerformanceMonitor._memoryText,
            Uptime = TimeHelper.formatClock(),
            ActiveConnections = ConnectionManager.getActiveCount(),
            ActiveLoops = Utility.LoopManager.getActiveCount(),
            Errors = ErrorHandler.getErrorCount(),
        }
    end
    function PerformanceMonitor.start()
        if PerformanceMonitor._sampleLoop ~= nil and PerformanceMonitor._sampleLoop:isRunning() then
            return true
        end
        local rs = Environment.getService("RunService")
        if rs ~= nil and rs.RenderStepped ~= nil and PerformanceMonitor._renderConnId == nil then
            PerformanceMonitor._renderConnId = ConnectionManager.connect("PerformanceMonitor", rs.RenderStepped, function(dt)
                PerformanceMonitor._frameCount = PerformanceMonitor._frameCount + 1
                PerformanceMonitor._accum = PerformanceMonitor._accum + (tonumber(dt) or 0)
                if PerformanceMonitor._accum >= 0.5 then
                    PerformanceMonitor._fps = math.floor(PerformanceMonitor._frameCount / PerformanceMonitor._accum + 0.5)
                    PerformanceMonitor._frameCount = 0
                    PerformanceMonitor._accum = 0
                end
            end)
        end
        PerformanceMonitor._sampleLoop = Utility.LoopManager.createLoop("PerfSample", "PerformanceMonitor", 0.5, function()
            readPingAndMemory()
        end)
        PerformanceMonitor._sampleLoop:start()
        return true
    end
    function PerformanceMonitor.stop()
        if PerformanceMonitor._renderConnId ~= nil then
            ConnectionManager.disconnect(PerformanceMonitor._renderConnId)
            PerformanceMonitor._renderConnId = nil
        end
        if PerformanceMonitor._sampleLoop ~= nil then
            PerformanceMonitor._sampleLoop:stop()
            PerformanceMonitor._sampleLoop = nil
        end
        PerformanceMonitor._status = "STOPPED"
        return true
    end
    function PerformanceMonitor.destroy()
        PerformanceMonitor.stop()
        PerformanceMonitor._status = "DESTROYED"
        return true
    end
    function PerformanceMonitor.init()
        PerformanceMonitor._status = "IMPLEMENTED"
        return true
    end
    function PerformanceMonitor.getStatus()
        return { name = PerformanceMonitor.Name, status = PerformanceMonitor._status, fps = PerformanceMonitor._fps }
    end
    registerModule("PerformanceMonitor", PerformanceMonitor)
end

-- ============================================================================
-- 13. ANIMATION ENGINE (intro theo bước thật)
-- ============================================================================
do
    local Header = HL.Header
    local Environment = HL.Environment
    local Constants = HL.Constants
    local ErrorHandler = HL.ErrorHandler
    local ConnectionManager = HL.ConnectionManager
    local StateManager = HL.StateManager
    local TweenEngine = HL.TweenEngine
    -- (alias Phase 26: tham chiếu tắt tới module đã đăng ký)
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
        TweenEngine.cancelByOwner("Intro")
        ConnectionManager.disconnectByOwner("Intro")
        if AnimationEngine._introGui ~= nil then
            pcall(function()
                AnimationEngine._introGui:Destroy()
            end)
            AnimationEngine._introGui = nil
        end
    end
    function AnimationEngine.stopAll()
        safeDestroyIntro()
        TweenEngine.cancelByOwner("AnimationEngine")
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

    function AnimationEngine.playIntro(parentGui, initSteps, onComplete)
        local steps = initSteps or {}
        local function runStep(st, i)
            if st ~= nil and not st._done and type(st.fn) == "function" then
                st._done = true
                local t0 = os.clock()
                local okStep = ErrorHandler.safeCall("InitStep", st.label or ("Step" .. tostring(i)), st.fn, "IntroStep")
                recordStepTiming(st.label or ("Step" .. tostring(i)), os.clock() - t0, okStep)
            end
        end
        local function runAllStepsFallback()
            AnimationEngine._stepTimings = {}
            for i = 1, #steps do
                runStep(steps[i], i)
            end
            AnimationEngine._introPlayed = true
            StateManager.set("IntroCompleted", true, "Intro")
            if type(onComplete) == "function" then
                ErrorHandler.safeCall("AnimationEngine", "IntroComplete", onComplete, "Intro")
            end
        end
        if AnimationEngine._introPlayed or AnimationEngine._introRunning then
            runAllStepsFallback()
            return true
        end
        local skip = StateManager.get("SkipIntro", false)
            or StateManager.get("ReducedMotion", false)
            or Environment.Mode == "HEADLESS_STANDALONE"
            or Environment.Mode == "MOCK_ENGINE"
        if skip then
            runAllStepsFallback()
            return true
        end
        AnimationEngine._introRunning = true
        AnimationEngine._stepTimings = {}
        local Inst = Environment.InstanceNew
        local U2 = Environment.UDim2New
        local C3Hex = Environment.Color3FromHex
        local introGui = Inst("ScreenGui", parentGui)
        introGui.Name = "HL_TEAM_GAG_INTRO"
        introGui.IgnoreGuiInset = true
        introGui.ResetOnSpawn = false
        introGui.DisplayOrder = 999
        AnimationEngine._introGui = introGui
        local backdrop = Inst("Frame", introGui)
        backdrop.Name = "Backdrop"
        backdrop.Size = U2(1, 0, 1, 0)
        backdrop.BackgroundColor3 = C3Hex("#07100A")
        backdrop.BackgroundTransparency = 1
        backdrop.BorderSizePixel = 0
        local centerCard = Inst("Frame", backdrop)
        centerCard.Name = "CenterStage"
        centerCard.AnchorPoint = Environment.Vector2New(0.5, 0.5)
        centerCard.Position = U2(0.5, 0, 0.5, 0)
        centerCard.Size = U2(0, 420, 0, 220)
        centerCard.BackgroundColor3 = C3Hex("#0C1810")
        centerCard.BackgroundTransparency = 0.15
        centerCard.BorderSizePixel = 0
        Inst("UICorner", centerCard).CornerRadius = Environment.UDimNew(0, 16)
        local cardStroke = Inst("UIStroke", centerCard)
        cardStroke.Color = C3Hex("#4ADE80")
        cardStroke.Thickness = 1.5
        cardStroke.Transparency = 0.3
        local logoTitle = Inst("TextLabel", centerCard)
        logoTitle.AnchorPoint = Environment.Vector2New(0.5, 0.5)
        logoTitle.Position = U2(0.5, 0, 0.28, 0)
        logoTitle.Size = U2(0.9, 0, 0, 40)
        logoTitle.BackgroundTransparency = 1
        logoTitle.Text = "HL TEAM GROW A GARDEN 2"
        logoTitle.TextColor3 = C3Hex("#F0FDF4")
        logoTitle.TextTransparency = 1
        logoTitle.TextSize = 24
        logoTitle.Font = Environment.EnumItem("Font", "GothamBold", "GothamBold")
        local subTitle = Inst("TextLabel", centerCard)
        subTitle.AnchorPoint = Environment.Vector2New(0.5, 0.5)
        subTitle.Position = U2(0.5, 0, 0.44, 0)
        subTitle.Size = U2(0.9, 0, 0, 20)
        subTitle.BackgroundTransparency = 1
        subTitle.Text = "GARDEN NIGHTFALL EDITION • v" .. tostring(Header.Version)
        subTitle.TextColor3 = C3Hex("#4ADE80")
        subTitle.TextTransparency = 1
        subTitle.TextSize = 12
        subTitle.Font = Environment.EnumItem("Font", "GothamMedium", "GothamMedium")
        local barBg = Inst("Frame", centerCard)
        barBg.AnchorPoint = Environment.Vector2New(0.5, 0.5)
        barBg.Position = U2(0.5, 0, 0.64, 0)
        barBg.Size = U2(0.82, 0, 0, 8)
        barBg.BackgroundColor3 = C3Hex("#13251A")
        barBg.BorderSizePixel = 0
        Inst("UICorner", barBg).CornerRadius = Environment.UDimNew(1, 0)
        local barFill = Inst("Frame", barBg)
        barFill.Size = U2(0, 0, 1, 0)
        barFill.BackgroundColor3 = C3Hex("#4ADE80")
        barFill.BorderSizePixel = 0
        Inst("UICorner", barFill).CornerRadius = Environment.UDimNew(1, 0)
        local statusLabel = Inst("TextLabel", centerCard)
        statusLabel.AnchorPoint = Environment.Vector2New(0.5, 0.5)
        statusLabel.Position = U2(0.5, 0, 0.78, 0)
        statusLabel.Size = U2(0.86, 0, 0, 20)
        statusLabel.BackgroundTransparency = 1
        statusLabel.Text = "Đang chuẩn bị vườn..."
        statusLabel.TextColor3 = C3Hex("#9DB8A6")
        statusLabel.TextSize = 12
        statusLabel.Font = Environment.EnumItem("Font", "Gotham", "Gotham")
        local skipBtn = Inst("TextButton", centerCard)
        skipBtn.AnchorPoint = Environment.Vector2New(1, 1)
        skipBtn.Position = U2(1, -12, 1, -10)
        skipBtn.Size = U2(0, 68, 0, 24)
        skipBtn.BackgroundColor3 = C3Hex("#13251A")
        skipBtn.Text = "BỎ QUA"
        skipBtn.TextColor3 = C3Hex("#9DB8A6")
        skipBtn.TextSize = 10
        skipBtn.Visible = false
        skipBtn.Font = Environment.EnumItem("Font", "GothamBold", "GothamBold")
        Inst("UICorner", skipBtn).CornerRadius = Environment.UDimNew(0, 6)

        local aborted = false
        local function finishIntro()
            if not AnimationEngine._introRunning then
                return
            end
            safeDestroyIntro()
            AnimationEngine._introPlayed = true
            StateManager.set("IntroCompleted", true, "Intro")
            if type(onComplete) == "function" then
                ErrorHandler.safeCall("AnimationEngine", "IntroComplete", onComplete, "Intro")
            end
        end
        ConnectionManager.connect("Intro", skipBtn.MouseButton1Click, function()
            aborted = true
            statusLabel.Text = "Hoàn tất khởi tạo..."
            for i = 1, #steps do
                runStep(steps[i], i)
            end
            finishIntro()
        end)
        local taskLib = Environment.getGlobal("task")
        if type(taskLib) == "table" and type(taskLib.delay) == "function" then
            taskLib.delay(Constants.INTRO_MAX_TIMEOUT_SEC, function()
                if AnimationEngine._introRunning and not AnimationEngine._introPlayed then
                    aborted = true
                    for i = 1, #steps do
                        runStep(steps[i], i)
                    end
                    finishIntro()
                end
            end)
        end
        Environment.taskSpawn(function()
            TweenEngine.play(backdrop, 0.5, { BackgroundTransparency = 0.05 }, { owner = "Intro", ignoreReduced = true })
            skipBtn.Visible = true
            TweenEngine.play(logoTitle, 0.5, { TextTransparency = 0 }, { owner = "Intro", style = "Back", ignoreReduced = true })
            TweenEngine.play(subTitle, 0.5, { TextTransparency = 0 }, { owner = "Intro", ignoreReduced = true })
            Environment.taskWait(0.8)
            if aborted or not AnimationEngine._introRunning then
                return
            end
            local totalSteps = math.max(1, #steps)
            for i = 1, #steps do
                if aborted or not AnimationEngine._introRunning then
                    return
                end
                local st = steps[i]
                statusLabel.Text = st.label or ("Đang khởi tạo bước " .. tostring(i) .. "...")
                runStep(st, i)
                TweenEngine.play(barFill, 0.15, { Size = U2(i / totalSteps, 0, 1, 0) }, { owner = "Intro", ignoreReduced = true })
                Environment.taskWait(1.4 / totalSteps)
            end
            statusLabel.Text = "Sẵn sàng mở bảng điều khiển GARDEN NIGHTFALL..."
            Environment.taskWait(0.7)
            if aborted or not AnimationEngine._introRunning then
                return
            end
            TweenEngine.play(backdrop, 0.5, { BackgroundTransparency = 1 }, { owner = "Intro", ignoreReduced = true })
            Environment.taskWait(0.5)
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
        return { name = AnimationEngine.Name, status = AnimationEngine._status, stepCount = #AnimationEngine._stepTimings }
    end
    registerModule("AnimationEngine", AnimationEngine)
end

-- ============================================================================
-- 14. GUI FACTORY (component chuẩn + handle thống nhất)
-- ============================================================================
do
    local Environment = HL.Environment
    local Constants = HL.Constants
    local MathHelper = HL.MathHelper
    local StringHelper = HL.StringHelper
    local TableHelper = HL.TableHelper
    local Logger = HL.Logger
    local ErrorHandler = HL.ErrorHandler
    local ConnectionManager = HL.ConnectionManager
    local StateManager = HL.StateManager
    local ThemeManager = HL.ThemeManager
    local TweenEngine = HL.TweenEngine
    local DeviceManager = HL.DeviceManager
    -- (alias Phase 26: tham chiếu tắt tới module đã đăng ký)
    local GUIFactory = {
        Name = "GUIFactory",
        _controls = {},
        _searchable = {},
        _status = "NOT_STARTED",
    }
    local Inst = function(cls, parent)
        return Environment.InstanceNew(cls, parent)
    end
    local U2 = function(xs, xo, ys, yo)
        return Environment.UDim2New(xs, xo, ys, yo)
    end
    local U1 = function(s, o)
        return Environment.UDimNew(s, o)
    end
    local function getFont(w)
        return Environment.EnumItem("Font", w or "GothamMedium", w or "GothamMedium")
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
        ThemeManager.bind(s, { Color = role or "Border" }, owner or "GUIFactory")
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
    local function addListLayout(obj, padding)
        local l = Inst("UIListLayout", obj)
        l.Padding = U1(0, padding or 6)
        l.SortOrder = Environment.EnumItem("SortOrder", "LayoutOrder", "LayoutOrder")
        return l
    end

    local function registerComponent(id, kind, instance, stateKey, opts)
        local options = opts or {}
        local compId = id or (kind .. "_" .. tostring(TableHelper.count(GUIFactory._controls) + 1))
        if GUIFactory._controls[compId] ~= nil then
            Logger.WARN("GUIFactory", "Phát hiện ID component trùng lặp: " .. compId)
            compId = compId .. "_" .. tostring(math.floor(os.clock() * 1000) % 10000)
        end
        local currentState = "Default"
        local isEnabled = (options.enabled ~= false)
        local lastError = nil
        local internalValue = options.defaultValue
        if type(stateKey) == "string" and stateKey ~= "" then
            if not StateManager.has(stateKey) then
                StateManager.register(stateKey, internalValue)
            else
                internalValue = StateManager.get(stateKey, internalValue)
            end
        end
        local handle = {
            Id = compId,
            Kind = kind,
            Instance = instance,
            StateKey = stateKey,
            TabId = options.tabId,
            Title = options.title or options.text or compId,
            _owner = "COMP_" .. compId,
            _onVisualState = options.onVisualState,
            _onSetValue = options.onSetValue,
            _onSetEnabled = options.onSetEnabled,
            _onDestroy = options.onDestroy,
        }
        function handle:GetState()
            return currentState
        end
        function handle:SetState(stateName)
            currentState = stateName or "Default"
            if type(handle._onVisualState) == "function" then
                ErrorHandler.safeCall("GUIFactory", "SetState:" .. compId, function()
                    handle._onVisualState(currentState, lastError)
                end, compId)
            end
        end
        function handle:GetValue()
            if type(stateKey) == "string" and stateKey ~= "" then
                return StateManager.get(stateKey)
            end
            return internalValue
        end
        function handle:SetValue(val, silent)
            internalValue = val
            if type(stateKey) == "string" and stateKey ~= "" then
                local ok, err = StateManager.set(stateKey, val, compId)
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
            if not silent and type(options.callback) == "function" then
                ErrorHandler.safeCall("GUIFactory", "Callback:" .. compId, function()
                    options.callback(val, handle)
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
            ConnectionManager.disconnectByOwner(handle._owner)
            TweenEngine.cancelByOwner(handle._owner)
            ThemeManager.unbindByOwner(handle._owner)
            StateManager.unsubscribeByOwner(handle._owner)
            if type(handle._onDestroy) == "function" then
                pcall(handle._onDestroy)
            end
            if instance ~= nil then
                ThemeManager.unbindTree(instance)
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
            StateManager.subscribe(stateKey, handle._owner, function(newVal, _, source)
                if source ~= compId then
                    internalValue = newVal
                    if type(handle._onSetValue) == "function" then
                        handle._onSetValue(newVal, true)
                    end
                end
            end)
        end
        GUIFactory._controls[compId] = handle
        if options.searchable ~= false and options.title then
            GUIFactory._searchable[#GUIFactory._searchable + 1] = {
                id = compId,
                kind = kind,
                title = tostring(options.title),
                tabId = options.tabId,
                handle = handle,
            }
        end
        return handle
    end

    function GUIFactory.getSearchableControls()
        return GUIFactory._searchable
    end

    function GUIFactory.createWindow(opts)
        local options = opts or {}
        local w = options.width or Constants.WINDOW_WIDTH
        local h = options.height or Constants.WINDOW_HEIGHT
        local screenGui = Inst("ScreenGui", options.parent)
        screenGui.Name = options.name or "HL_TEAM_GARDEN2_HUB"
        screenGui.IgnoreGuiInset = true
        screenGui.ResetOnSpawn = false
        screenGui.ZIndexBehavior = Environment.EnumItem("ZIndexBehavior", "Sibling", "Sibling")
        screenGui.DisplayOrder = 500
        local mainFrame = Inst("Frame", screenGui)
        mainFrame.Name = "MainWindow"
        mainFrame.AnchorPoint = Environment.Vector2New(0.5, 0.5)
        mainFrame.Position = U2(0.5, 0, 0.5, 0)
        mainFrame.Size = U2(0, w, 0, h)
        mainFrame.BorderSizePixel = 0
        mainFrame.ClipsDescendants = true
        addCorner(mainFrame, 12)
        local mainStroke = addStroke(mainFrame, "Primary", 1.5, 0.35, "GUI_Window")
        ThemeManager.bind(mainFrame, { BackgroundColor3 = "Background" }, "GUI_Window")
        local uiScale = Inst("UIScale", mainFrame)
        uiScale.Scale = DeviceManager.computeResponsiveScale(w, h)
        local topAccent = Inst("Frame", mainFrame)
        topAccent.Name = "GardenTopAccent"
        topAccent.Size = U2(1, 0, 0, 2)
        topAccent.BackgroundColor3 = Environment.Color3FromHex("#FFFFFF")
        topAccent.BorderSizePixel = 0
        topAccent.ZIndex = 5
        local grad = Inst("UIGradient", topAccent)
        grad.Color = { __type = "ColorSequence" }
        pcall(function()
            local cs = Environment.getGlobal("ColorSequence")
            local kp = Environment.getGlobal("ColorSequenceKeypoint")
            if cs ~= nil and cs.new and kp ~= nil and kp.new then
                grad.Color = cs.new({
                    kp.new(0, Environment.Color3FromHex("#4ADE80")),
                    kp.new(0.5, Environment.Color3FromHex("#A3E635")),
                    kp.new(1, Environment.Color3FromHex("#FACC15")),
                })
            end
        end)
        local winObj = { ScreenGui = screenGui, MainFrame = mainFrame, UIScale = uiScale, Stroke = mainStroke }
        return registerComponent(options.id or "MainWindow", "Window", screenGui, nil, {
            searchable = false,
            defaultValue = true,
            onSetValue = function(v)
                mainFrame.Visible = (v == true)
            end,
        }),
            winObj
    end

    function GUIFactory.createTab(opts)
        local options = opts or {}
        local tabId = tostring(options.id or "TAB")
        local navBtn = Inst("TextButton", options.sidebarParent)
        navBtn.Name = "TabBtn_" .. tabId
        navBtn.Size = U2(1, 0, 0, 32)
        navBtn.AutoButtonColor = false
        navBtn.BorderSizePixel = 0
        navBtn.Text = ""
        addCorner(navBtn, 7)
        ThemeManager.bind(navBtn, { BackgroundColor3 = "Secondary" }, "TAB_" .. tabId)
        local indicator = Inst("Frame", navBtn)
        indicator.Name = "Indicator"
        indicator.Position = U2(0, 0, 0, 4)
        indicator.Size = U2(0, 3, 1, -8)
        indicator.BackgroundColor3 = Environment.Color3FromHex("#FFFFFF")
        indicator.BorderSizePixel = 0
        indicator.Visible = false
        ThemeManager.bind(indicator, { BackgroundColor3 = "Primary" }, "TAB_" .. tabId)
        local navLabel = Inst("TextLabel", navBtn)
        navLabel.Position = U2(0, 12, 0, 0)
        navLabel.Size = U2(1, -24, 1, 0)
        navLabel.BackgroundTransparency = 1
        navLabel.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
        navLabel.Text = string.format("%s %s", tostring(options.icon or "[*]"), tostring(options.title or tabId))
        navLabel.TextSize = 12
        navLabel.Font = getFont("GothamBold")
        ThemeManager.bind(navLabel, { TextColor3 = "Muted" }, "TAB_" .. tabId)

        local pageFrame = Inst("Frame", options.contentParent)
        pageFrame.Name = "TabPage_" .. tabId
        pageFrame.Size = U2(1, 0, 1, 0)
        pageFrame.BackgroundTransparency = 1
        pageFrame.Visible = false
        local headerBox = Inst("Frame", pageFrame)
        headerBox.Size = U2(1, 0, 0, 48)
        headerBox.BorderSizePixel = 0
        addCorner(headerBox, 8)
        addStroke(headerBox, "Border", 1, 0.45, "TAB_" .. tabId)
        ThemeManager.bind(headerBox, { BackgroundColor3 = "Secondary" }, "TAB_" .. tabId)
        local titleLbl = Inst("TextLabel", headerBox)
        titleLbl.Position = U2(0, 12, 0, 6)
        titleLbl.Size = U2(1, -24, 0, 18)
        titleLbl.BackgroundTransparency = 1
        titleLbl.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
        titleLbl.Text = string.format("%s  %s", tostring(options.icon or "[*]"), tostring(options.title or tabId))
        titleLbl.TextSize = 14
        titleLbl.Font = getFont("GothamBold")
        ThemeManager.bind(titleLbl, { TextColor3 = "Text" }, "TAB_" .. tabId)
        local descLbl = Inst("TextLabel", headerBox)
        descLbl.Position = U2(0, 12, 0, 24)
        descLbl.Size = U2(1, -24, 0, 18)
        descLbl.BackgroundTransparency = 1
        descLbl.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
        descLbl.Text = options.desc or ""
        descLbl.TextSize = 11
        descLbl.Font = getFont("Gotham")
        ThemeManager.bind(descLbl, { TextColor3 = "Muted" }, "TAB_" .. tabId)

        local scroll = Inst("ScrollingFrame", pageFrame)
        scroll.Name = "TabScroll_" .. tabId
        scroll.Position = U2(0, 0, 0, 56)
        scroll.Size = U2(1, 0, 1, -56)
        scroll.BackgroundTransparency = 1
        scroll.BorderSizePixel = 0
        scroll.ScrollBarThickness = 4
        scroll.CanvasSize = U2(0, 0, 0, 0)
        local layout = Inst("UIListLayout", scroll)
        layout.Padding = U1(0, 8)
        layout.SortOrder = Environment.EnumItem("SortOrder", "LayoutOrder", "LayoutOrder")
        addPadding(scroll, 2, 6, 8, 2)
        ConnectionManager.connect("TAB_" .. tabId, layout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
            pcall(function()
                scroll.CanvasSize = U2(0, 0, 0, (layout.AbsoluteContentSize.Y or 0) + 16)
            end)
        end)

        local handle
        handle = registerComponent("Tab_" .. tabId, "Tab", pageFrame, nil, {
            title = options.title or tabId,
            tabId = tabId,
            searchable = false,
            defaultValue = false,
            onSetValue = function(active)
                pageFrame.Visible = (active == true)
                indicator.Visible = (active == true)
                ThemeManager.unbindByOwner("COMP_Tab_" .. tabId)
                ThemeManager.bind(navBtn, { BackgroundColor3 = active and "PanelHover" or "Secondary" }, "COMP_Tab_" .. tabId)
                ThemeManager.bind(navLabel, { TextColor3 = active and "Text" or "Muted" }, "COMP_Tab_" .. tabId)
            end,
            onDestroy = function()
                ConnectionManager.disconnectByOwner("TAB_" .. tabId)
                ThemeManager.unbindByOwner("TAB_" .. tabId)
                navBtn:Destroy()
            end,
        })
        handle.NavButton = navBtn
        handle.Container = scroll
        handle.Page = pageFrame
        ConnectionManager.connect(handle._owner, navBtn.MouseButton1Click, function()
            if type(options.onSelect) == "function" then
                options.onSelect(tabId)
            end
        end)
        return handle
    end

    function GUIFactory.createSection(opts)
        local options = opts or {}
        local card = Inst("Frame", options.parent)
        card.Name = "Section_" .. StringHelper.trim(tostring(options.title or "Section"))
        card.Size = U2(1, 0, 0, 40)
        card.AutomaticSize = Environment.EnumItem("AutomaticSize", "Y", "Y")
        card.BorderSizePixel = 0
        addCorner(card, 9)
        addStroke(card, "Border", 1, 0.45, "SEC_" .. tostring(options.title))
        addPadding(card, 10, 10, 10, 10)
        ThemeManager.bind(card, { BackgroundColor3 = "Secondary" }, "SEC_" .. tostring(options.title))
        local list = addListLayout(card, 6)
        list.FillDirection = Environment.EnumItem("FillDirection", "Vertical", "Vertical")
        local titleLbl = Inst("TextLabel", card)
        titleLbl.Size = U2(1, 0, 0, 20)
        titleLbl.BackgroundTransparency = 1
        titleLbl.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
        titleLbl.Text = string.upper(tostring(options.title or "SECTION"))
        titleLbl.TextSize = 11
        titleLbl.Font = getFont("GothamBold")
        ThemeManager.bind(titleLbl, { TextColor3 = "Primary" }, "SEC_" .. tostring(options.title))
        local handle = registerComponent(options.id, "Section", card, nil, {
            title = options.title,
            tabId = options.tabId,
            searchable = false,
            defaultValue = true,
        })
        handle.Container = card
        return handle
    end

    function GUIFactory.createLabel(opts)
        local options = opts or {}
        local lbl = Inst("TextLabel", options.parent)
        lbl.Size = U2(1, 0, 0, options.height or 34)
        lbl.BackgroundTransparency = 1
        lbl.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
        lbl.TextYAlignment = Environment.EnumItem("TextYAlignment", "Top", "Top")
        lbl.TextWrapped = true
        lbl.Text = tostring(options.text or "")
        lbl.TextSize = options.textSize or 12
        lbl.Font = getFont(options.font or "GothamMedium")
        ThemeManager.bind(lbl, { TextColor3 = options.colorRole or "Text" }, "GUIFactory")
        return registerComponent(options.id, "Label", lbl, options.stateKey, {
            title = options.title,
            tabId = options.tabId,
            defaultValue = options.text or "",
            onSetValue = function(v)
                lbl.Text = tostring(v or "")
            end,
        })
    end

    function GUIFactory.createDivider(opts)
        local options = opts or {}
        local bar = Inst("Frame", options.parent)
        bar.Size = U2(1, 0, 0, 2)
        bar.BorderSizePixel = 0
        ThemeManager.bind(bar, { BackgroundColor3 = "Border" }, "GUIFactory")
        return registerComponent(options.id, "Divider", bar, nil, { searchable = false, defaultValue = true, tabId = options.tabId })
    end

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
        local stroke = addStroke(btn, options.accentRole or "Primary", 1, 0.35)
        ThemeManager.bind(btn, { BackgroundColor3 = options.bgRole or "Panel", TextColor3 = "Text" }, "GUIFactory")
        local handle
        handle = registerComponent(options.id, "Button", btn, nil, {
            title = options.title,
            tabId = options.tabId,
            defaultValue = true,
            onVisualState = function(st)
                stroke.Color = ThemeManager.getColor(st == "Error" and "Error" or (options.accentRole or "Primary"))
            end,
        })
        handle.Instance = btn
        ConnectionManager.connect(handle._owner, btn.MouseButton1Click, function()
            if type(options.callback) == "function" then
                ErrorHandler.safeCall(handle._owner, "ButtonCallback", function()
                    options.callback(handle)
                end, btn.Text)
            end
        end)
        ConnectionManager.connect(handle._owner, btn.MouseEnter, function()
            handle:SetState("Hover")
        end)
        ConnectionManager.connect(handle._owner, btn.MouseLeave, function()
            handle:SetState("Default")
        end)
        return handle
    end

    function GUIFactory.createToggle(opts)
        local options = opts or {}
        local row = Inst("Frame", options.parent)
        row.Size = U2(1, 0, 0, 34)
        row.BorderSizePixel = 0
        addCorner(row, 7)
        local stroke = addStroke(row, "Border", 1, 0.55)
        ThemeManager.bind(row, { BackgroundColor3 = "Panel" }, "GUIFactory")
        local lbl = Inst("TextLabel", row)
        lbl.Position = U2(0, 10, 0, 0)
        lbl.Size = U2(0.65, 0, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
        lbl.Text = tostring(options.title or "Toggle")
        lbl.TextSize = 12
        lbl.Font = getFont("GothamMedium")
        ThemeManager.bind(lbl, { TextColor3 = "Text" }, "GUIFactory")
        local pill = Inst("TextButton", row)
        pill.Position = U2(1, -76, 0.5, -11)
        pill.AnchorPoint = Environment.Vector2New(1, 0.5)
        pill.Size = U2(0, 64, 0, 22)
        pill.AutoButtonColor = false
        pill.BorderSizePixel = 0
        pill.Text = "TẮT"
        pill.TextSize = 11
        pill.Font = getFont("GothamBold")
        addCorner(pill, 11)
        ThemeManager.bind(pill, { BackgroundColor3 = "PanelHover", TextColor3 = "Muted" }, "GUIFactory")
        local handle
        handle = registerComponent(options.id, "Toggle", row, options.stateKey, {
            title = options.title,
            tabId = options.tabId,
            defaultValue = options.default == true,
            onSetValue = function(v)
                pill.Text = v == true and "BẬT" or "TẮT"
                stroke.Color = ThemeManager.getColor(v == true and "Primary" or "Border")
            end,
        })
        ConnectionManager.connect(handle._owner, pill.MouseButton1Click, function()
            handle:SetValue(not (handle:GetValue() == true), false)
        end)
        return handle
    end

    function GUIFactory.createSlider(opts)
        local options = opts or {}
        local row = Inst("Frame", options.parent)
        row.Size = U2(1, 0, 0, 40)
        row.BorderSizePixel = 0
        addCorner(row, 7)
        addStroke(row, "Border", 1, 0.55)
        ThemeManager.bind(row, { BackgroundColor3 = "Panel" }, "GUIFactory")
        local lbl = Inst("TextLabel", row)
        lbl.Position = U2(0, 10, 0, 2)
        lbl.Size = U2(1, -20, 0, 16)
        lbl.BackgroundTransparency = 1
        lbl.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
        lbl.Text = tostring(options.title or "Slider")
        lbl.TextSize = 12
        lbl.Font = getFont("GothamMedium")
        ThemeManager.bind(lbl, { TextColor3 = "Text" }, "GUIFactory")
        local valLbl = Inst("TextLabel", row)
        valLbl.Position = U2(0, 10, 0, 20)
        valLbl.Size = U2(0, 120, 0, 16)
        valLbl.BackgroundTransparency = 1
        valLbl.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
        valLbl.TextSize = 12
        valLbl.Font = getFont("GothamBold")
        ThemeManager.bind(valLbl, { TextColor3 = "Cyan" }, "GUIFactory")
        local function mkStepBtn(xOff, text)
            local b = Inst("TextButton", row)
            b.AnchorPoint = Environment.Vector2New(1, 0.5)
            b.Position = U2(1, xOff, 0.5, 0)
            b.Size = U2(0, 34, 0, 26)
            b.AutoButtonColor = false
            b.BorderSizePixel = 0
            b.Text = text
            b.TextSize = 14
            b.Font = getFont("GothamBold")
            addCorner(b, 6)
            ThemeManager.bind(b, { BackgroundColor3 = "PanelHover", TextColor3 = "Text" }, "GUIFactory")
            return b
        end
        local minusBtn = mkStepBtn(-44, "-")
        local plusBtn = mkStepBtn(-8, "+")
        local minV, maxV, stepV = tonumber(options.min) or 0, tonumber(options.max) or 1, tonumber(options.step) or 0.05
        local decimals = 2
        local stepStr = tostring(stepV)
        if string.match(stepStr, "%.%d+$") then
            decimals = #string.match(stepStr, "%d+$")
        else
            decimals = 0
        end
        local handle
        local function fmtVal(v)
            if decimals == 0 then
                return string.format("%d", math.floor(v + 0.5))
            end
            return string.format("%." .. tostring(decimals) .. "f", v)
        end
        handle = registerComponent(options.id, "Slider", row, options.stateKey, {
            title = options.title,
            tabId = options.tabId,
            defaultValue = tonumber(options.default) or minV,
            onSetValue = function(v)
                valLbl.Text = fmtVal(tonumber(v) or minV)
            end,
            callback = options.callback,
        })
        local function bump(dir)
            local cur = tonumber(handle:GetValue()) or minV
            local nv = MathHelper.clamp(cur + dir * stepV, minV, maxV)
            nv = math.floor(nv / stepV + 0.5) * stepV
            handle:SetValue(nv, false)
        end
        ConnectionManager.connect(handle._owner, minusBtn.MouseButton1Click, function()
            bump(-1)
        end)
        ConnectionManager.connect(handle._owner, plusBtn.MouseButton1Click, function()
            bump(1)
        end)
        handle:SetValue(handle:GetValue(), true)
        return handle
    end

    function GUIFactory.createDropdown(opts)
        local options = opts or {}
        local row = Inst("Frame", options.parent)
        row.Size = U2(1, 0, 0, 34)
        row.BorderSizePixel = 0
        addCorner(row, 7)
        addStroke(row, "Border", 1, 0.55)
        ThemeManager.bind(row, { BackgroundColor3 = "Panel" }, "GUIFactory")
        local lbl = Inst("TextLabel", row)
        lbl.Position = U2(0, 10, 0, 0)
        lbl.Size = U2(0.45, 0, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
        lbl.Text = tostring(options.title or "Dropdown")
        lbl.TextSize = 12
        lbl.Font = getFont("GothamMedium")
        ThemeManager.bind(lbl, { TextColor3 = "Text" }, "GUIFactory")
        local btn = Inst("TextButton", row)
        btn.Position = U2(0.48, 0, 0.5, -12)
        btn.Size = U2(0.5, -8, 0, 24)
        btn.AutoButtonColor = false
        btn.BorderSizePixel = 0
        btn.TextSize = 12
        btn.Font = getFont("GothamBold")
        addCorner(btn, 6)
        ThemeManager.bind(btn, { BackgroundColor3 = "PanelHover", TextColor3 = "Cyan" }, "GUIFactory")
        local curOptions = TableHelper.deepCopy(options.options or {})
        if #curOptions == 0 then
            curOptions = { "(trống)" }
        end
        local handle
        handle = registerComponent(options.id, "Dropdown", row, options.stateKey, {
            title = options.title,
            tabId = options.tabId,
            defaultValue = options.default or curOptions[1],
            onSetValue = function(v)
                btn.Text = tostring(v or "")
            end,
            callback = options.callback,
        })
        handle.SetOptions = function(_, newOpts)
            curOptions = TableHelper.deepCopy(newOpts or {})
            if #curOptions == 0 then
                curOptions = { "(trống)" }
            end
            local cur = handle:GetValue()
            local found = false
            for i = 1, #curOptions do
                if curOptions[i] == cur then
                    found = true
                end
            end
            if not found then
                handle:SetValue(curOptions[1], true)
            end
        end
        ConnectionManager.connect(handle._owner, btn.MouseButton1Click, function()
            local cur = handle:GetValue()
            local idx = 1
            for i = 1, #curOptions do
                if curOptions[i] == cur then
                    idx = i
                end
            end
            idx = (idx % #curOptions) + 1
            handle:SetValue(curOptions[idx], false)
        end)
        handle:SetValue(handle:GetValue(), true)
        return handle
    end

    local compIdOf = function(h)
        return h and h.Id or "?"
    end

    function GUIFactory.createTextBox(opts)
        local options = opts or {}
        local row = Inst("Frame", options.parent)
        row.Size = U2(1, 0, 0, 40)
        row.BorderSizePixel = 0
        addCorner(row, 7)
        addStroke(row, "Border", 1, 0.55)
        ThemeManager.bind(row, { BackgroundColor3 = "Panel" }, "GUIFactory")
        local lbl = Inst("TextLabel", row)
        lbl.Position = U2(0, 10, 0, 2)
        lbl.Size = U2(1, -20, 0, 14)
        lbl.BackgroundTransparency = 1
        lbl.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
        lbl.Text = tostring(options.title or "TextBox")
        lbl.TextSize = 11
        lbl.Font = getFont("GothamMedium")
        ThemeManager.bind(lbl, { TextColor3 = "Muted" }, "GUIFactory")
        local tb = Inst("TextBox", row)
        tb.Position = U2(0, 10, 0, 18)
        tb.Size = U2(1, -20, 0, 20)
        tb.BackgroundTransparency = 1
        tb.BorderSizePixel = 0
        tb.PlaceholderText = options.placeholder or ""
        tb.Text = tostring(options.default or "")
        tb.TextSize = 12
        tb.Font = getFont("GothamMedium")
        tb.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
        ThemeManager.bind(tb, { TextColor3 = "Text", PlaceholderColor3 = "Muted" }, "GUIFactory")
        local settingText = false
        local handle
        handle = registerComponent(options.id, "TextBox", row, options.stateKey, {
            title = options.title,
            tabId = options.tabId,
            defaultValue = tostring(options.default or ""),
            onSetValue = function(v)
                local newText = tostring(v or "")
                if tb.Text ~= newText then
                    settingText = true
                    local okSet, errSet = pcall(function()
                        tb.Text = newText
                    end)
                    settingText = false
                    if not okSet then
                        ErrorHandler.capture("GUIFactory", "TextBoxSetText", tostring(errSet), compIdOf(handle))
                    end
                end
            end,
        })
        ConnectionManager.connect(handle._owner, tb.FocusLost, function(enterPressed)
            if not enterPressed then
                return
            end
            local v = tb.Text or ""
            handle:SetValue(v, false)
            if type(options.callback) == "function" then
                ErrorHandler.safeCall(handle._owner, "TextBoxCallback", function()
                    options.callback(v, handle)
                end, "TextBox")
            end
        end)
        ConnectionManager.connect(handle._owner, tb:GetPropertyChangedSignal("Text"), function()
            if settingText then
                return
            end
            local v = tb.Text or ""
            if handle:GetValue() ~= v then
                handle:SetValue(v, true)
                if type(options.callback) == "function" then
                    ErrorHandler.safeCall(handle._owner, "TextBoxChanged", function()
                        options.callback(v, handle)
                    end, "TextBox")
                end
            end
        end)
        return handle
    end

    function GUIFactory.createSearchBox(opts)
        local options = opts or {}
        local tb = Inst("TextBox", options.parent)
        tb.Size = options.size or U2(1, 0, 0, 30)
        tb.BackgroundColor3 = Environment.Color3FromHex("#13251A")
        tb.BorderSizePixel = 0
        tb.PlaceholderText = options.placeholder or "Tìm kiếm..."
        tb.Text = ""
        tb.TextSize = 12
        tb.Font = getFont("GothamMedium")
        tb.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
        addCorner(tb, 6)
        ThemeManager.bind(tb, { BackgroundColor3 = "Panel", TextColor3 = "Text", PlaceholderColor3 = "Muted" }, "GUIFactory")
        local settingText = false
        local handle
        handle = registerComponent(options.id, "SearchBox", tb, nil, {
            title = options.title or "Tìm kiếm",
            tabId = options.tabId,
            defaultValue = "",
            onSetValue = function(v)
                local newText = tostring(v or "")
                if tb.Text ~= newText then
                    settingText = true
                    local okSet, errSet = pcall(function()
                        tb.Text = newText
                    end)
                    settingText = false
                    if not okSet then
                        ErrorHandler.capture("GUIFactory", "SearchBoxSetText", tostring(errSet), compIdOf(handle))
                    end
                end
            end,
            callback = options.callback,
        })
        ConnectionManager.connect(handle._owner, tb:GetPropertyChangedSignal("Text"), function()
            if settingText then
                return
            end
            local v = tb.Text or ""
            if handle:GetValue() ~= v then
                handle:SetValue(v, false)
            end
        end)
        return handle
    end

    function GUIFactory.createStatisticsCard(opts)
        local options = opts or {}
        local card = Inst("Frame", options.parent)
        card.Size = U2(1, 0, 0, 44)
        card.BorderSizePixel = 0
        addCorner(card, 7)
        addStroke(card, "Border", 1, 0.5)
        ThemeManager.bind(card, { BackgroundColor3 = "Panel" }, "GUIFactory")
        local titleLbl = Inst("TextLabel", card)
        titleLbl.Position = U2(0, 10, 0, 3)
        titleLbl.Size = U2(1, -20, 0, 14)
        titleLbl.BackgroundTransparency = 1
        titleLbl.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
        titleLbl.Text = tostring(options.title or "Statistics")
        titleLbl.TextSize = 10
        titleLbl.Font = getFont("GothamBold")
        ThemeManager.bind(titleLbl, { TextColor3 = "Muted" }, "GUIFactory")
        local valueLbl = Inst("TextLabel", card)
        valueLbl.Position = U2(0, 10, 0, 19)
        valueLbl.Size = U2(1, -20, 0, 20)
        valueLbl.BackgroundTransparency = 1
        valueLbl.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
        valueLbl.Text = ""
        valueLbl.TextSize = 13
        valueLbl.Font = getFont("GothamBold")
        ThemeManager.bind(valueLbl, { TextColor3 = options.valueRole or "Text" }, "GUIFactory")
        local handle
        handle = registerComponent(options.id, "StatisticsCard", card, options.stateKey, {
            title = options.title,
            tabId = options.tabId,
            defaultValue = "",
            onSetValue = function(v)
                valueLbl.Text = tostring(v or "")
            end,
        })
        handle.Container = card
        return handle
    end

    function GUIFactory.createStatusCard(opts)
        local options = opts or {}
        local card = Inst("Frame", options.parent)
        card.Size = U2(1, 0, 0, 42)
        card.BorderSizePixel = 0
        addCorner(card, 7)
        local stroke = addStroke(card, "Border", 1, 0.5)
        ThemeManager.bind(card, { BackgroundColor3 = "Panel" }, "GUIFactory")
        local dot = Inst("Frame", card)
        dot.AnchorPoint = Environment.Vector2New(0, 0.5)
        dot.Position = U2(0, 10, 0.5, 0)
        dot.Size = U2(0, 8, 0, 8)
        dot.BorderSizePixel = 0
        addCorner(dot, 4)
        addStroke(dot, "Success", 1, 0.2)
        local titleLbl = Inst("TextLabel", card)
        titleLbl.Position = U2(0, 26, 0, 4)
        titleLbl.Size = U2(0.55, 0, 0, 16)
        titleLbl.BackgroundTransparency = 1
        titleLbl.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
        titleLbl.Text = tostring(options.title or "Status")
        titleLbl.TextSize = 11
        titleLbl.Font = getFont("GothamBold")
        ThemeManager.bind(titleLbl, { TextColor3 = "Text" }, "GUIFactory")
        local subLbl = Inst("TextLabel", card)
        subLbl.Position = U2(0, 26, 0, 21)
        subLbl.Size = U2(1, -36, 0, 16)
        subLbl.BackgroundTransparency = 1
        subLbl.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
        subLbl.TextSize = 10
        subLbl.Font = getFont("Gotham")
        ThemeManager.bind(subLbl, { TextColor3 = "Muted" }, "GUIFactory")
        local badgeLbl = Inst("TextLabel", card)
        badgeLbl.Position = U2(0.58, 0, 0, 4)
        badgeLbl.Size = U2(0.42, -10, 0, 16)
        badgeLbl.BackgroundTransparency = 1
        badgeLbl.TextXAlignment = Environment.EnumItem("TextXAlignment", "Right", "Right")
        badgeLbl.TextSize = 10
        badgeLbl.Font = getFont("GothamBold")
        local handle
        handle = registerComponent(options.id, "StatusCard", card, options.stateKey, {
            title = options.title,
            tabId = options.tabId,
            defaultValue = { status = "ACTIVE", detail = "" },
            onSetValue = function(v)
                if type(v) == "table" then
                    local st = tostring(v.status or "")
                    subLbl.Text = tostring(v.detail or "")
                    badgeLbl.Text = st
                    local role = (st == "ACTIVE" or st == "IMPLEMENTED" or st == "ONLINE") and "Success"
                        or (st == "WARN" or st == "PARTIAL") and "Warning"
                        or (st == "ERROR" or st == "BLOCKED") and "Error"
                        or "Muted"
                    ThemeManager.bind(dot, { BackgroundColor3 = role }, handle._owner)
                    ThemeManager.bind(badgeLbl, { TextColor3 = role }, handle._owner)
                    stroke.Color = ThemeManager.getColor("Border")
                elseif type(v) == "string" then
                    subLbl.Text = v
                end
            end,
        })
        handle:SetValue(options.default or { status = "ACTIVE", detail = "" }, true)
        return handle
    end

    function GUIFactory.createProgressBar(opts)
        local options = opts or {}
        local card = Inst("Frame", options.parent)
        card.Size = U2(1, 0, 0, 36)
        card.BorderSizePixel = 0
        addCorner(card, 7)
        addStroke(card, "Border", 1, 0.5)
        ThemeManager.bind(card, { BackgroundColor3 = "Panel" }, "GUIFactory")
        local titleLbl = Inst("TextLabel", card)
        titleLbl.Position = U2(0, 10, 0, 3)
        titleLbl.Size = U2(1, -20, 0, 14)
        titleLbl.BackgroundTransparency = 1
        titleLbl.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
        titleLbl.Text = tostring(options.title or "Progress")
        titleLbl.TextSize = 10
        titleLbl.Font = getFont("GothamBold")
        ThemeManager.bind(titleLbl, { TextColor3 = "Muted" }, "GUIFactory")
        local bg = Inst("Frame", card)
        bg.Position = U2(0, 10, 0, 20)
        bg.Size = U2(1, -20, 0, 10)
        bg.BorderSizePixel = 0
        addCorner(bg, 5)
        ThemeManager.bind(bg, { BackgroundColor3 = "Secondary" }, "GUIFactory")
        local fill = Inst("Frame", bg)
        fill.Size = U2(0, 0, 1, 0)
        fill.BorderSizePixel = 0
        addCorner(fill, 5)
        ThemeManager.bind(fill, { BackgroundColor3 = "Primary" }, "GUIFactory")
        local handle
        handle = registerComponent(options.id, "ProgressBar", card, options.stateKey, {
            title = options.title,
            tabId = options.tabId,
            defaultValue = tonumber(options.default) or 0,
            onSetValue = function(v)
                local ratio = MathHelper.clamp(tonumber(v) or 0, 0, 1)
                fill.Size = U2(ratio, 0, 1, 0)
            end,
        })
        return handle
    end

    function GUIFactory.destroy()
        local ids = TableHelper.keys(GUIFactory._controls)
        for i = 1, #ids do
            local ctrl = GUIFactory._controls[ids[i]]
            if ctrl ~= nil and ctrl.Destroy ~= nil then
                pcall(ctrl.Destroy, ctrl)
            end
        end
        GUIFactory._controls = {}
        GUIFactory._searchable = {}
        GUIFactory._status = "DESTROYED"
        return true
    end
    function GUIFactory.init()
        GUIFactory._status = "IMPLEMENTED"
        return true
    end
    function GUIFactory.stop()
        return true
    end
    function GUIFactory.getStatus()
        return { name = GUIFactory.Name, status = GUIFactory._status, controlCount = TableHelper.count(GUIFactory._controls) }
    end
    registerModule("GUIFactory", GUIFactory)
end

-- ============================================================================
-- 15. GUI CONTROLLER (two-panel: sidebar trái + nội dung phải; mobile thu gọn)
-- ============================================================================
do
    local Header = HL.Header
    local Environment = HL.Environment
    local Constants = HL.Constants
    local StringHelper = HL.StringHelper
    local TableHelper = HL.TableHelper
    local Logger = HL.Logger
    local ErrorHandler = HL.ErrorHandler
    local ConnectionManager = HL.ConnectionManager
    local StateManager = HL.StateManager
    local ThemeManager = HL.ThemeManager
    local NotificationManager = HL.NotificationManager
    local InputManager = HL.InputManager
    local DeviceManager = HL.DeviceManager
    local Utility = HL.Utility
    local PerformanceMonitor = HL.PerformanceMonitor
    local GUIFactory = HL.GUIFactory
    -- (alias Phase 26: tham chiếu tắt tới module đã đăng ký)
    local GUIController = {
        Name = "GUIController",
        _windowHandle = nil,
        _winObj = nil,
        _tabHandles = {},
        _floatingPill = nil,
        _sidebarObj = nil,
        _contentObj = nil,
        _sidebarCollapsed = false,
        _maximized = false,
        _savedFrameSize = nil,
        _savedFramePos = nil,
        _collapseBtn = nil,
        _maxBtn = nil,
        _statusLabel = nil,
        _searchBanner = nil,
        _expandedGroup = "HOME",
        _groupHeaders = {},
        _tabGroupOf = {},
        _recentTabs = {},
        _minimized = false,
        _closed = false,
        _statusLoop = nil,
        _status = "NOT_STARTED",
    }

    local Inst = function(cls, parent)
        return Environment.InstanceNew(cls, parent)
    end
    local U2 = function(xs, xo, ys, yo)
        return Environment.UDim2New(xs, xo, ys, yo)
    end
    local U1 = function(s, o)
        return Environment.UDimNew(s, o)
    end
    local function getFont(w)
        return Environment.EnumItem("Font", w or "GothamMedium", w or "GothamMedium")
    end

    local COLORS = {
        gradA = "#4ADE80",
        gradB = "#A3E635",
        gradC = "#FACC15",
    }

    local function findGroupOfTab(tabId)
        local groups = Constants.TAB_GROUPS or {}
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
                if GUIController._sidebarCollapsed then
                    entry.Label.Text = string.format("%s%s", prefix, tostring(entry.Icon or ""))
                else
                    entry.Label.Text = string.format("%s%s %s", prefix, tostring(entry.Icon or ""), tostring(entry.Title or gid))
                end
            end
        end
    end
    GUIController.applyGroupVisibility = applyGroupVisibility

    function GUIController.applySidebarCollapsed(collapsed)
        GUIController._sidebarCollapsed = (collapsed == true)
        StateManager.set("SidebarCollapsed", GUIController._sidebarCollapsed, "GUIController")
        local bodyTop = Constants.TITLEBAR_HEIGHT + Constants.SEARCHBAR_HEIGHT + 8
        local bodyBottom = Constants.STATUSBAR_HEIGHT + 8
        local sideW = GUIController._sidebarCollapsed and 54 or Constants.SIDEBAR_WIDTH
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
                GUIController._searchBanner.Position = U2(0, sideW + 14, 0, Constants.TITLEBAR_HEIGHT + 30)
                GUIController._searchBanner.Size = U2(1, -(sideW + 22), 0, 16)
            end)
        end
        if GUIController._collapseBtn ~= nil then
            pcall(function()
                GUIController._collapseBtn.Text = GUIController._sidebarCollapsed and "»" or "«"
            end)
        end
        applyGroupVisibility()
        return GUIController._sidebarCollapsed
    end

    function GUIController.toggleSidebarCollapsed()
        return GUIController.applySidebarCollapsed(not GUIController._sidebarCollapsed)
    end

    function GUIController.applyWindowMaximized(on)
        GUIController._maximized = (on == true)
        StateManager.set("WindowMaximized", GUIController._maximized, "GUIController")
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
                        frame.Size = U2(0, Constants.WINDOW_WIDTH, 0, Constants.WINDOW_HEIGHT)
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
        StateManager.set("ActiveTab", tabId, "GUIController")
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
        StateManager.set("UIMinimized", GUIController._minimized, "GUIController")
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
        StateManager.set("UIVisible", false, "GUIController")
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
        StateManager.set("UIVisible", true, "GUIController")
        StateManager.set("UIMinimized", false, "GUIController")
        if GUIController._winObj and GUIController._winObj.MainFrame then
            GUIController._winObj.MainFrame.Visible = true
        end
        if GUIController._floatingPill then
            GUIController._floatingPill.Visible = false
        end
    end

    function GUIController.applyGlobalSearch(query)
        local q = StringHelper.trim(query or "")
        StateManager.set("SearchQuery", q, "GUIController")
        local items = GUIFactory.getSearchableControls()
        local matchCount = 0
        local firstMatchTab = nil
        for i = 1, #items do
            local entry = items[i]
            local matched = (q == "") or StringHelper.containsIgnoreCase(entry.title, q)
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

    function GUIController.mount(parentOverride)
        if GUIController._windowHandle ~= nil then
            return true
        end
        local guiParent = parentOverride
        if guiParent == nil then
            guiParent = Environment.resolveGuiParent()
        end
        local winHandle, winObj = GUIFactory.createWindow({
            id = "MainWindow",
            parent = guiParent,
            width = Constants.WINDOW_WIDTH,
            height = Constants.WINDOW_HEIGHT,
        })
        GUIController._windowHandle = winHandle
        GUIController._winObj = winObj
        local mainFrame = winObj.MainFrame

        local titleBar = Inst("Frame", mainFrame)
        titleBar.Name = "TitleBar"
        titleBar.Position = U2(0, 0, 0, 2)
        titleBar.Size = U2(1, 0, 0, Constants.TITLEBAR_HEIGHT)
        titleBar.BorderSizePixel = 0
        ThemeManager.bind(titleBar, { BackgroundColor3 = "Secondary" }, "GUIController")

        local brandLbl = Inst("TextLabel", titleBar)
        brandLbl.Position = U2(0, 12, 0, 4)
        brandLbl.Size = U2(0, 260, 0, 18)
        brandLbl.BackgroundTransparency = 1
        brandLbl.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
        brandLbl.Text = "HL TEAM GROW A GARDEN 2"
        brandLbl.TextSize = 15
        brandLbl.Font = getFont("GothamBold")
        local brandGrad = Inst("UIGradient", brandLbl)
        pcall(function()
            local cs = Environment.getGlobal("ColorSequence")
            local kp = Environment.getGlobal("ColorSequenceKeypoint")
            if cs ~= nil and cs.new and kp ~= nil and kp.new then
                brandGrad.Color = cs.new({
                    kp.new(0, Environment.Color3FromHex(COLORS.gradA)),
                    kp.new(0.5, Environment.Color3FromHex(COLORS.gradB)),
                    kp.new(1, Environment.Color3FromHex(COLORS.gradC)),
                })
            end
        end)

        local subLbl = Inst("TextLabel", titleBar)
        subLbl.Position = U2(0, 12, 0, 22)
        subLbl.Size = U2(0, 280, 0, 14)
        subLbl.BackgroundTransparency = 1
        subLbl.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
        subLbl.Text = "GARDEN COMPANION • v" .. tostring(Header.Version) .. " • " .. tostring(#Constants.REQUIRED_TABS) .. " TAB"
        subLbl.TextSize = 10
        subLbl.Font = getFont("Gotham")
        ThemeManager.bind(subLbl, { TextColor3 = "Muted" }, "GUIController")

        local function makeTopBtn(xOffset, wBtn, textStr, roleBg, roleTxt)
            local b = Inst("TextButton", titleBar)
            b.AnchorPoint = Environment.Vector2New(1, 0.5)
            b.Position = U2(1, xOffset, 0.5, 0)
            b.Size = U2(0, wBtn, 0, 30)
            b.Text = textStr
            b.TextSize = 10
            b.Font = getFont("GothamBold")
            b.BorderSizePixel = 0
            b.AutoButtonColor = false
            local c = Inst("UICorner", b)
            c.CornerRadius = U1(0, 6)
            ThemeManager.bind(b, { BackgroundColor3 = roleBg, TextColor3 = roleTxt }, "GUIController")
            return b
        end

        local closeBtn = makeTopBtn(-8, 30, "X", "Panel", "Error")
        local minBtn = makeTopBtn(-42, 30, "_", "Panel", "Text")
        local panicBtn = makeTopBtn(-76, 56, "PANIC", "Error", "Text")
        local themeBtn = makeTopBtn(-136, 76, ThemeManager.getTheme().Name, "Panel", "Cyan")
        local collapseBtn = makeTopBtn(-216, 30, "«", "Panel", "Text")
        local maxBtn = makeTopBtn(-250, 30, "□", "Panel", "Text")
        GUIController._collapseBtn = collapseBtn
        GUIController._maxBtn = maxBtn

        ConnectionManager.connect("GUIController", closeBtn.MouseButton1Click, function()
            GUIController.closeWindow()
        end)
        ConnectionManager.connect("GUIController", minBtn.MouseButton1Click, function()
            GUIController.toggleMinimize()
        end)
        ConnectionManager.connect("GUIController", panicBtn.MouseButton1Click, function()
            HL.PanicManager.trigger("TitleBarPanicButton")
        end)
        ConnectionManager.connect("GUIController", themeBtn.MouseButton1Click, function()
            local list = ThemeManager.getPaletteNames()
            local cur = ThemeManager.getTheme().Name
            local nextIdx = 1
            for i = 1, #list do
                if list[i] == cur then
                    nextIdx = (i % #list) + 1
                end
            end
            ThemeManager.setTheme(list[nextIdx])
            themeBtn.Text = list[nextIdx]
        end)
        ConnectionManager.connect("GUIController", collapseBtn.MouseButton1Click, function()
            GUIController.toggleSidebarCollapsed()
        end)
        ConnectionManager.connect("GUIController", maxBtn.MouseButton1Click, function()
            GUIController.toggleWindowMaximized()
        end)
        ThemeManager.subscribe("GUIController", function(newTheme)
            themeBtn.Text = newTheme
        end)
        InputManager.makeDraggable(titleBar, mainFrame, "GUIController")

        local searchWrap = Inst("Frame", mainFrame)
        searchWrap.Position = U2(0, 8, 0, Constants.TITLEBAR_HEIGHT + 4)
        searchWrap.Size = U2(1, -16, 0, 30)
        searchWrap.BackgroundTransparency = 1
        GUIFactory.createSearchBox({
            id = "GlobalSearchBox",
            parent = searchWrap,
            size = U2(1, 0, 0, 30),
            placeholder = "Tìm điều khiển theo tên trên toàn bộ tab...",
            callback = function(q)
                GUIController.applyGlobalSearch(q)
            end,
        })

        local searchBanner = Inst("TextLabel", mainFrame)
        searchBanner.Position = U2(0, Constants.SIDEBAR_WIDTH + 14, 0, Constants.TITLEBAR_HEIGHT + 38)
        searchBanner.Size = U2(1, -(Constants.SIDEBAR_WIDTH + 22), 0, 16)
        searchBanner.BackgroundTransparency = 1
        searchBanner.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
        searchBanner.TextSize = 10
        searchBanner.Font = getFont("GothamBold")
        searchBanner.Visible = false
        ThemeManager.bind(searchBanner, { TextColor3 = "Cyan" }, "GUIController")
        GUIController._searchBanner = searchBanner

        local bodyTop = Constants.TITLEBAR_HEIGHT + Constants.SEARCHBAR_HEIGHT + 34
        local bodyBottom = Constants.STATUSBAR_HEIGHT + 8
        local sidebar = Inst("ScrollingFrame", mainFrame)
        sidebar.Name = "Sidebar"
        sidebar.Position = U2(0, 8, 0, bodyTop)
        sidebar.Size = U2(0, Constants.SIDEBAR_WIDTH, 1, -(bodyTop + bodyBottom))
        sidebar.BorderSizePixel = 0
        sidebar.ScrollBarThickness = 3
        sidebar.CanvasSize = U2(0, 0, 0, 0)
        sidebar.AutomaticCanvasSize = Environment.EnumItem("AutomaticSize", "Y", "Y")
        local sbCorner = Inst("UICorner", sidebar)
        sbCorner.CornerRadius = U1(0, 8)
        ThemeManager.bind(sidebar, { BackgroundColor3 = "Secondary", ScrollBarImageColor3 = "Primary" }, "GUIController")
        local sbLayout = Inst("UIListLayout", sidebar)
        sbLayout.Padding = U1(0, 4)
        local sbPad = Inst("UIPadding", sidebar)
        sbPad.PaddingTop = U1(0, 6)
        sbPad.PaddingBottom = U1(0, 6)
        sbPad.PaddingLeft = U1(0, 6)
        sbPad.PaddingRight = U1(0, 6)
        ConnectionManager.connect("GUIController", sbLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
            pcall(function()
                sidebar.CanvasSize = U2(0, 0, 0, (sbLayout.AbsoluteContentSize.Y or 0) + 12)
            end)
        end)

        local contentArea = Inst("Frame", mainFrame)
        contentArea.Name = "ContentArea"
        contentArea.Position = U2(0, Constants.SIDEBAR_WIDTH + 14, 0, bodyTop)
        contentArea.Size = U2(1, -(Constants.SIDEBAR_WIDTH + 22), 1, -(bodyTop + bodyBottom))
        contentArea.BackgroundTransparency = 1

        local statusBar = Inst("Frame", mainFrame)
        statusBar.Name = "StatusBar"
        statusBar.Position = U2(0, 0, 1, -Constants.STATUSBAR_HEIGHT)
        statusBar.Size = U2(1, 0, 0, Constants.STATUSBAR_HEIGHT)
        statusBar.BorderSizePixel = 0
        ThemeManager.bind(statusBar, { BackgroundColor3 = "Secondary" }, "GUIController")
        local statusLbl = Inst("TextLabel", statusBar)
        statusLbl.Position = U2(0, 10, 0, 0)
        statusLbl.Size = U2(1, -20, 1, 0)
        statusLbl.BackgroundTransparency = 1
        statusLbl.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
        statusLbl.Text = "FPS: -- | Ping: -- | Conns: 0 | Loops: 0"
        statusLbl.TextSize = 10
        statusLbl.Font = getFont("Gotham")
        ThemeManager.bind(statusLbl, { TextColor3 = "Muted" }, "GUIController")
        GUIController._statusLabel = statusLbl

        local notifCont = Inst("Frame", winObj.ScreenGui)
        notifCont.Name = "NotificationContainer"
        notifCont.AnchorPoint = Environment.Vector2New(1, 1)
        notifCont.Position = U2(1, -16, 1, -16)
        notifCont.Size = U2(0, 270, 0, 260)
        notifCont.BackgroundTransparency = 1
        notifCont.ZIndex = 700
        local nLay = Inst("UIListLayout", notifCont)
        nLay.VerticalAlignment = Environment.EnumItem("VerticalAlignment", "Bottom", "Bottom")
        nLay.Padding = U1(0, 6)
        GUIController._notifContainer = notifCont
        NotificationManager.bindContainer(notifCont)

        local pill = Inst("TextButton", winObj.ScreenGui)
        pill.Name = "FloatingReopenPill"
        pill.Position = U2(0, 16, 0.5, -20)
        pill.Size = U2(0, 110, 0, 34)
        pill.Text = "HL GAG v1.2"
        pill.TextSize = 11
        pill.Font = getFont("GothamBold")
        pill.Visible = false
        pill.ZIndex = 650
        pill.BorderSizePixel = 0
        pill.AutoButtonColor = false
        Inst("UICorner", pill).CornerRadius = U1(0, 17)
        local pStroke = Inst("UIStroke", pill)
        pStroke.Thickness = 1.5
        ThemeManager.bind(pill, { BackgroundColor3 = "Secondary", TextColor3 = "Text" }, "GUIController")
        ThemeManager.bind(pStroke, { Color = "Primary" }, "GUIController")
        InputManager.makeDraggable(pill, pill, "GUIController")
        ConnectionManager.connect("GUIController", pill.MouseButton1Click, function()
            GUIController.reopenWindow()
        end)
        GUIController._floatingPill = pill

        -- Khối thương hiệu đầu sidebar
        do
            local brandFrame = Inst("Frame", sidebar)
            brandFrame.Name = "SidebarBrand"
            brandFrame.Size = U2(1, 0, 0, 58)
            brandFrame.BorderSizePixel = 0
            local bc = Inst("UICorner", brandFrame)
            bc.CornerRadius = U1(0, 8)
            ThemeManager.bind(brandFrame, { BackgroundColor3 = "Panel" }, "GUIController")
            local brandTitle = Inst("TextLabel", brandFrame)
            brandTitle.Position = U2(0, 10, 0, 6)
            brandTitle.Size = U2(1, -20, 0, 24)
            brandTitle.BackgroundTransparency = 1
            brandTitle.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
            brandTitle.Text = "HL TEAM"
            brandTitle.TextSize = 17
            brandTitle.Font = getFont("GothamBold")
            local bg2 = Inst("UIGradient", brandTitle)
            pcall(function()
                local cs = Environment.getGlobal("ColorSequence")
                local kp = Environment.getGlobal("ColorSequenceKeypoint")
                if cs ~= nil and cs.new and kp ~= nil and kp.new then
                    bg2.Color = cs.new({
                        kp.new(0, Environment.Color3FromHex(COLORS.gradA)),
                        kp.new(0.5, Environment.Color3FromHex(COLORS.gradB)),
                        kp.new(1, Environment.Color3FromHex(COLORS.gradC)),
                    })
                end
            end)
            local brandSub = Inst("TextLabel", brandFrame)
            brandSub.Position = U2(0, 10, 0, 32)
            brandSub.Size = U2(1, -20, 0, 16)
            brandSub.BackgroundTransparency = 1
            brandSub.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
            brandSub.Text = "GROW A GARDEN 2 HUB • NIGHTFALL"
            brandSub.TextSize = 10
            brandSub.Font = getFont("GothamBold")
            ThemeManager.bind(brandSub, { TextColor3 = "Muted" }, "GUIController")
        end

        local tabs = Constants.REQUIRED_TABS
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
            local th = GUIFactory.createTab({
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
                ErrorHandler.safeCall("GUIController", "BuildTab:" .. tDef.id, function()
                    tabMod.build(th, GUIController)
                end, tDef.id)
            end
        end

        local groups = Constants.TAB_GROUPS or {}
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
            ThemeManager.bind(hdr, { BackgroundColor3 = "Panel" }, "GUIController")
            local hLbl = Inst("TextLabel", hdr)
            hLbl.Position = U2(0, 10, 0, 0)
            hLbl.Size = U2(1, -12, 1, 0)
            hLbl.BackgroundTransparency = 1
            hLbl.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
            hLbl.Text = string.format("%s %s", tostring(grp.icon or ""), tostring(grp.title or grp.id))
            hLbl.TextSize = 11
            hLbl.Font = getFont("GothamBold")
            GUIController._groupHeaders[grp.id] = { Button = hdr, Label = hLbl, Title = grp.title, Icon = grp.icon }
            ConnectionManager.connect("GUIController", hdr.MouseButton1Click, function()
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

        for i = 1, #tabs do
            if not usedTabIds[tabs[i].id] then
                buildOneTab(tabs[i])
            end
        end

        -- Thẻ người dùng cuối sidebar
        do
            local userCard = Inst("Frame", sidebar)
            userCard.Name = "SidebarUserCard"
            userCard.Size = U2(1, 0, 0, 54)
            userCard.BorderSizePixel = 0
            local uc = Inst("UICorner", userCard)
            uc.CornerRadius = U1(0, 8)
            ThemeManager.bind(userCard, { BackgroundColor3 = "Panel" }, "GUIController")
            local snapNow = Utility.readPlayerSnapshot()
            local userName = Inst("TextLabel", userCard)
            userName.Position = U2(0, 10, 0, 6)
            userName.Size = U2(1, -20, 0, 18)
            userName.BackgroundTransparency = 1
            userName.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
            userName.Text = tostring(snapNow.PlayerName ~= nil and snapNow.PlayerName ~= "N/A" and snapNow.PlayerName or "HL_PLAYER")
            userName.TextSize = 12
            userName.Font = getFont("GothamBold")
            ThemeManager.bind(userName, { TextColor3 = "Text" }, "GUIController")
            local userSub = Inst("TextLabel", userCard)
            userSub.Position = U2(0, 10, 0, 26)
            userSub.Size = U2(1, -20, 0, 16)
            userSub.BackgroundTransparency = 1
            userSub.TextXAlignment = Environment.EnumItem("TextXAlignment", "Left", "Left")
            userSub.Text = "Garden Companion • v" .. tostring(Header.Version)
            userSub.TextSize = 10
            userSub.Font = getFont("Gotham")
            ThemeManager.bind(userSub, { TextColor3 = "Muted" }, "GUIController")
        end

        GUIController._sidebarObj = sidebar
        GUIController._contentObj = contentArea
        applyGroupVisibility()
        GUIController.selectTab("MAIN")
        local startCollapsed = StateManager.get("SidebarCollapsed", false) == true
        pcall(function()
            if DeviceManager.getDeviceInfo().IsMobile == true then
                startCollapsed = true
            end
        end)
        GUIController.applySidebarCollapsed(startCollapsed)
        if StateManager.get("WindowMaximized", false) == true then
            GUIController.applyWindowMaximized(true)
        end

        InputManager.registerKeybind("ToggleUI", StateManager.get("ToggleKey", "RightShift"), "GUIController", function()
            if GUIController._minimized or GUIController._closed then
                GUIController.reopenWindow()
            else
                GUIController.toggleMinimize()
            end
        end)
        InputManager.registerKeybind("PanicShortcut", StateManager.get("PanicKey", "End"), "GUIController", function()
            HL.PanicManager.trigger("HotkeyPanic")
        end)

        StateManager.subscribe("UIScale", "GUIController", function(sc)
            if winObj.UIScale then
                winObj.UIScale.Scale = DeviceManager.computeResponsiveScale(Constants.WINDOW_WIDTH, Constants.WINDOW_HEIGHT, sc)
            end
        end)

        GUIController._statusLoop = Utility.LoopManager.createLoop("StatusBarLoop", "GUIController", 0.5, function()
            if GUIController._statusLabel == nil then
                return
            end
            local m = PerformanceMonitor.getMetrics()
            GUIController._statusLabel.Text = string.format(
                "HL GAG • FPS: %s | Ping: %s | Mem: %s | Conns: %d | Loops: %d",
                tostring(m.FPS),
                tostring(m.Ping),
                tostring(m.Memory),
                m.ActiveConnections,
                m.ActiveLoops
            )
        end)
        GUIController._statusLoop:start()

        Logger.INFO(
            "GUIController",
            "Đã dựng hoàn chỉnh "
                .. tostring(Constants.WINDOW_WIDTH)
                .. "x"
                .. tostring(Constants.WINDOW_HEIGHT)
                .. " GARDEN UI với "
                .. tostring(#tabs)
                .. " Tab ("
                .. tostring(#groups)
                .. " nhóm)"
        )
        return true
    end

    function GUIController.reloadUI()
        GUIController.destroy()
        if GUIFactory ~= nil and type(GUIFactory.init) == "function" then
            GUIFactory.init()
        end
        GUIController.init()
        GUIController.mount()
        NotificationManager.push({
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
        ConnectionManager.disconnectByOwner("GUIController")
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
        if GUIFactory ~= nil and type(GUIFactory.destroy) == "function" then
            pcall(GUIFactory.destroy)
        end
        GUIController._tabHandles = {}
        GUIController._groupHeaders = {}
        GUIController._tabGroupOf = {}
        GUIController._expandedGroup = "HOME"
        GUIController._windowHandle = nil
        GUIController._winObj = nil
        GUIController._floatingPill = nil
        GUIController._notifContainer = nil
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
            tabCount = TableHelper.count(GUIController._tabHandles),
            expandedGroup = GUIController._expandedGroup,
            groupCount = #(Constants.TAB_GROUPS or {}),
            sidebarCollapsed = GUIController._sidebarCollapsed == true,
            maximized = GUIController._maximized == true,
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
-- 16. DỮ LIỆU GAME (tra cứu tham khảo — chưa đối chiếu nguồn ổn định)
-- Giá bán/thời gian/hiệu ứng: KHÔNG bịa số. Mọi mục gắn UNVERIFIED ở bản v1.
-- ============================================================================
do
    HL.Data.Crops = {
        { Name = "Carrot", Tier = "Common", Type = "Vegetable", Desc = "Cây cơ bản đầu game." },
        { Name = "Strawberry", Tier = "Common", Type = "Berry", Desc = "Thu hoạch nhiều lần sau lần đầu." },
        { Name = "Blueberry", Tier = "Uncommon", Type = "Berry", Desc = "Cây bụi quả mọng." },
        { Name = "Orange Tulip", Tier = "Uncommon", Type = "Flower", Desc = "Hoa màu cam trang trí vườn." },
        { Name = "Tomato", Tier = "Rare", Type = "Vegetable", Desc = "Quả đỏ thu hoạch nhiều lần." },
        { Name = "Corn", Tier = "Rare", Type = "Vegetable", Desc = "Cây cao, thu hoạch nhiều lần." },
        { Name = "Daffodil", Tier = "Rare", Type = "Flower", Desc = "Hoa vàng đầu mùa." },
        { Name = "Watermelon", Tier = "Epic", Type = "Fruit", Desc = "Quả lớn mùa hè." },
        { Name = "Pumpkin", Tier = "Epic", Type = "Vegetable", Desc = "Quả to, hợp sự kiện mùa thu." },
        { Name = "Apple", Tier = "Epic", Type = "Fruit", Desc = "Quả trên cây lâu năm." },
        { Name = "Bamboo", Tier = "Epic", Type = "Plant", Desc = "Sinh trưởng nhanh." },
        { Name = "Coconut", Tier = "Epic", Type = "Fruit", Desc = "Cây nhiệt đới thu hoạch nhiều lần." },
        { Name = "Cactus", Tier = "Epic", Type = "Plant", Desc = "Chịu hạn tốt về mặt hình ảnh." },
        { Name = "Dragon Fruit", Tier = "Legendary", Type = "Fruit", Desc = "Quả quý hiếm trên cây xương rồng." },
        { Name = "Mango", Tier = "Legendary", Type = "Fruit", Desc = "Quả nhiệt đới giá trị cao theo hạng." },
        { Name = "Grape", Tier = "Legendary", Type = "Fruit", Desc = "Chùm quả thu hoạch nhiều lần." },
        { Name = "Mushroom", Tier = "Legendary", Type = "Fungus", Desc = "Thường gắn sự kiện ban đêm." },
        { Name = "Pepper", Tier = "Legendary", Type = "Vegetable", Desc = "Ớt cay nhiều kích cỡ." },
        { Name = "Cacao", Tier = "Mythical", Type = "Fruit", Desc = "Cây ca cao lâu năm." },
        { Name = "Sunflower", Tier = "Mythical", Type = "Flower", Desc = "Hoa hướng dương mùa hè." },
        { Name = "Lavender", Tier = "Mythical", Type = "Flower", Desc = "Hoa tím thơm cho vườn." },
        { Name = "Rose", Tier = "Mythical", Type = "Flower", Desc = "Hoa hồng." },
        { Name = "Moon Mango", Tier = "Divine", Type = "Fruit", Desc = "Biến thể hiếm gắn trăng." },
        { Name = "Dragon Pepper", Tier = "Prismatic", Type = "Vegetable", Desc = "Ớt cực hiếm ở nhóm cao nhất." },
        { Name = "Sugar Apple", Tier = "Legendary", Type = "Fruit", Desc = "Quả ngọt trên cây lâu năm." },
        { Name = "Pineapple", Tier = "Rare", Type = "Fruit", Desc = "Quả nhiệt đới có ngọn." },
        { Name = "Peach", Tier = "Epic", Type = "Fruit", Desc = "Quả đào mùa hè." },
        { Name = "Pear", Tier = "Rare", Type = "Fruit", Desc = "Quả lê trên cây ăn quả." },
    }

    HL.Data.Pets = {
        { Name = "Dog", Tier = "Common", Desc = "Thú cưng đào đất tìm vật phẩm." },
        { Name = "Bunny", Tier = "Common", Desc = "Thú cưng nhảy mạnh." },
        { Name = "Cat", Tier = "Uncommon", Desc = "Thú cưng hỗ trợ nông nghiệp." },
        { Name = "Deer", Tier = "Rare", Desc = "Thú cưng rừng." },
        { Name = "Frog", Tier = "Rare", Desc = "Thú cưng đầm lầy." },
        { Name = "Monkey", Tier = "Epic", Desc = "Thú cưng leo trèo thu hoạch." },
        { Name = "Turtle", Tier = "Epic", Desc = "Thú cưng chậm rãi bền bỉ." },
        { Name = "Hedgehog", Tier = "Legendary", Desc = "Thú cưng gai nhỏ." },
        { Name = "Snail", Tier = "Legendary", Desc = "Thú cưng chậm mà chắc." },
        { Name = "Caterpillar", Tier = "Mythical", Desc = "Giai đoạn ấu trùng bướm." },
        { Name = "Bee", Tier = "Mythical", Desc = "Thú cưng bay gắn thiên nhiên." },
        { Name = "Owl", Tier = "Legendary", Desc = "Thú cưng ban đêm." },
        { Name = "Chicken", Tier = "Uncommon", Desc = "Thú cưng sân vườn quen thuộc." },
        { Name = "Cow", Tier = "Rare", Desc = "Thú cưng nông trại." },
        { Name = "Pig", Tier = "Rare", Desc = "Thú cưng nông trại." },
        { Name = "Sheep", Tier = "Epic", Desc = "Thú cưng chăn thả." },
    }

    HL.Data.Events = {
        { Name = "Blood Moon", Desc = "Đêm trăng máu: theo dõi điều kiện xuất hiện bằng thông báo trong game." },
        { Name = "Meteor Shower", Desc = "Mưa sao băng: ưu tiên thu hoạch vật phẩm rơi nếu game thông báo." },
        { Name = "Summer Event", Desc = "Sự kiện mùa hè theo mùa trong game." },
        { Name = "Autumn / Fall Event", Desc = "Sự kiện mùa thu với cây theo mùa." },
        { Name = "Winter Event", Desc = "Sự kiện mùa đông." },
        { Name = "Bee Swarm", Desc = "Đàn ong trong vườn khi đủ điều kiện trong game." },
        { Name = "Easter Event", Desc = "Sự kiện trứng/phục sinh theo mùa." },
        { Name = "Halloween Event", Desc = "Sự kiện bí ngô cuối tháng 10." },
    }
end

do
    HL.Data.Mutations = {
        { Name = "Rainbow", Type = "Weather", Desc = "Mutation cầu vồng hiếm gặp trên cây." },
        { Name = "Gold", Type = "Special", Desc = "Mutation vàng giá trị cao theo cộng đồng." },
        { Name = "Wet", Type = "Weather", Desc = "Mutation ẩm ướt sau mưa." },
        { Name = "Frozen", Type = "Weather", Desc = "Mutation đóng băng trong thời tiết lạnh." },
        { Name = "Shocked", Type = "Weather", Desc = "Mutation sét đánh." },
        { Name = "Verdant", Type = "Special", Desc = "Mutation xanh tươi." },
        { Name = "Bloodlit", Type = "Event", Desc = "Mutation gắn sự kiện ban đêm." },
        { Name = "Celestial", Type = "Special", Desc = "Mutation thiên thể hiếm." },
    }
    HL.Data.ShopSeeds = {
        { Name = "Carrot Seed", Tier = "Common", Type = "Seed", Desc = "Hạt cà rốt trong shop hạt giống." },
        { Name = "Strawberry Seed", Tier = "Common", Type = "Seed", Desc = "Hạt dâu tây." },
        { Name = "Blueberry Seed", Tier = "Uncommon", Type = "Seed", Desc = "Hạt việt quất." },
        { Name = "Tomato Seed", Tier = "Rare", Type = "Seed", Desc = "Hạt cà chua." },
        { Name = "Corn Seed", Tier = "Rare", Type = "Seed", Desc = "Hạt ngô." },
        { Name = "Watermelon Seed", Tier = "Epic", Type = "Seed", Desc = "Hạt dưa hấu." },
        { Name = "Pumpkin Seed", Tier = "Epic", Type = "Seed", Desc = "Hạt bí ngô." },
        { Name = "Mango Seed", Tier = "Legendary", Type = "Seed", Desc = "Hạt xoài." },
        { Name = "Grape Seed", Tier = "Legendary", Type = "Seed", Desc = "Hạt nho." },
        { Name = "Mushroom Seed", Tier = "Legendary", Type = "Seed", Desc = "Hạt nấm." },
    }
end

-- ============================================================================
-- 17. DATA REGISTRY (metadata + tìm kiếm xếp hạng/fuzzy + sưu tầm cục bộ)
-- ============================================================================
do
    local StringHelper = HL.StringHelper
    local TableHelper = HL.TableHelper
    local StateManager = HL.StateManager
    -- (alias Phase 26: tham chiếu tắt tới module đã đăng ký)
    local DataRegistry = {
        Name = "DataRegistry",
        _status = "NOT_STARTED",
    }
    local CATEGORIES = { "Crops", "Pets", "Events", "Mutations", "ShopSeeds" }
    DataRegistry.CATEGORIES = CATEGORIES

    local function slugify(text)
        local s = string.gsub(tostring(text or "entry"), "[^%w]+", "-")
        s = string.gsub(s, "^-+", "")
        s = string.gsub(s, "-+$", "")
        if s == "" then
            s = "entry"
        end
        return string.lower(s)
    end

    local function normalize()
        for ci = 1, #CATEGORIES do
            local cat = CATEGORIES[ci]
            local list = HL.Data[cat] or {}
            for i = 1, #list do
                local e = list[i]
                e.DataId = string.lower(cat) .. "-" .. slugify(e.Name)
                e.DataCategory = cat
                e.DataSource = "HL TEAM GAG2 reference (kế thừa dataset GAG1 tham khảo; chưa đối chiếu GAG2/wiki)"
                e.DataVerified = "UNVERIFIED"
                e.DataLastVerified = "2026-12-13"
                e.DataConfidence = 0.3
                e.DataNotes = "Tên/hạng tra cứu tham khảo; giá/thời gian/hiệu ứng trong game là DATA NOT VERIFIED."
                e.Meta = {
                    id = e.DataId,
                    name = e.Name,
                    category = cat,
                    source = e.DataSource,
                    verified = e.DataVerified,
                    last_verified = e.DataLastVerified,
                    confidence = e.DataConfidence,
                    notes = e.DataNotes,
                }
                e._nameLower = string.lower(tostring(e.Name or ""))
                local parts = { e.Name, cat, e.Tier or "", e.Type or "", e.Desc or "" }
                e._searchText = string.lower(table.concat(parts, " | "))
            end
        end
    end

    function DataRegistry.validate()
        local total, missing, dup = 0, 0, 0
        local seen = {}
        local unverified = 0
        for ci = 1, #CATEGORIES do
            local list = HL.Data[CATEGORIES[ci]] or {}
            for i = 1, #list do
                local e = list[i]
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
                if e.DataVerified == "UNVERIFIED" then
                    unverified = unverified + 1
                end
            end
        end
        return {
            total = total,
            verified = total - unverified,
            unverified = unverified,
            missingMeta = missing,
            duplicateIds = dup,
            ok = (missing == 0 and dup == 0),
        }
    end

    function DataRegistry.summary()
        local v = DataRegistry.validate()
        local perCategory = {}
        for ci = 1, #CATEGORIES do
            perCategory[CATEGORIES[ci]] = #(HL.Data[CATEGORIES[ci]] or {})
        end
        return { total = v.total, verified = v.verified, unverified = v.unverified, perCategory = perCategory, ok = v.ok }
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
        local q = StringHelper.trim(tostring(query or ""))
        local out = {}
        for i = 1, #list do
            local e = list[i]
            local okFilter = true
            if filterKey ~= nil and filterVal ~= nil and filterVal ~= "" and filterVal ~= "All" then
                okFilter = (tostring(e[filterKey] or "") == tostring(filterVal))
            end
            if okFilter then
                if q == "" or (e._searchText ~= nil and string.find(e._searchText, string.lower(q), 1, true) ~= nil) then
                    out[#out + 1] = e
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
        local q = string.lower(StringHelper.trim(tostring(query or "")))
        if q == "" then
            return 0
        end
        local nameLower = e._nameLower or string.lower(tostring(e.Name or ""))
        if nameLower == q then
            return 100
        end
        if string.sub(nameLower, 1, #q) == q then
            return 80
        end
        if string.find(nameLower, q, 1, true) ~= nil then
            return 60
        end
        if e._searchText ~= nil and string.find(e._searchText, q, 1, true) ~= nil then
            return 40
        end
        if fuzzySubsequence(q, nameLower) then
            return 20
        end
        return 0
    end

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

    function DataRegistry.formatEntry(e)
        if type(e) ~= "table" then
            return "(không có dữ liệu)"
        end
        local lines = { tostring(e.Name or "(chưa đặt tên)") }
        local order = { "Tier", "Type", "Desc" }
        for i = 1, #order do
            local k = order[i]
            if e[k] ~= nil and tostring(e[k]) ~= "" then
                lines[#lines + 1] = k .. ": " .. tostring(e[k])
            end
        end
        lines[#lines + 1] = "Giá/thời gian/hiệu ứng trong game: DATA NOT VERIFIED"
        lines[#lines + 1] = string.format("Xác minh: %s | Nguồn: %s", tostring(e.DataVerified or "UNVERIFIED"), tostring(e.DataSource or "UNVERIFIED"))
        return table.concat(lines, "\n")
    end

    local COLLECTED_KEYS = { Crops = "CollectedCrops", Pets = "CollectedPets", Mutations = "CollectedMutations", ShopSeeds = "CollectedShopSeeds" }

    function DataRegistry.isCollected(category, entryName)
        local key = COLLECTED_KEYS[category]
        if key == nil then
            return false
        end
        local bag = StateManager.get(key)
        return type(bag) == "table" and bag[tostring(entryName or "")] == true
    end

    function DataRegistry.toggleCollected(category, entryName)
        local key = COLLECTED_KEYS[category]
        local name = tostring(entryName or "")
        if key == nil or name == "" then
            return false
        end
        local bag = TableHelper.deepCopy(StateManager.get(key) or {})
        bag[name] = not (bag[name] == true)
        StateManager.set(key, bag, "DataRegistryCollected")
        return bag[name]
    end

    function DataRegistry.collectedCount(category)
        local key = COLLECTED_KEYS[category]
        if key == nil then
            return 0
        end
        local bag = StateManager.get(key)
        local n = 0
        if type(bag) == "table" then
            for _, v in pairs(bag) do
                if v == true then
                    n = n + 1
                end
            end
        end
        return n
    end

    function DataRegistry.init()
        normalize()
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

    normalize()
    DataRegistry._status = "IMPLEMENTED"
    registerModule("DataRegistry", DataRegistry)
end

-- ============================================================================
-- 18. TABS
-- ============================================================================
do
    local GUIFactory = HL.GUIFactory
    local Environment = HL.Environment
    local NotificationManager = HL.NotificationManager
    local DeviceManager = HL.DeviceManager
    local Utility = HL.Utility
    local PerformanceMonitor = HL.PerformanceMonitor
    local DataRegistry = HL.DataRegistry
    -- (alias Phase 26: tham chiếu tắt tới module đã đăng ký)
    local TabMain = {
        Name = "TabMain",
        _cards = {},
        _loop = nil,
        _status = "NOT_STARTED",
    }

    local function refreshDashboard()
        local snap = Utility.readPlayerSnapshot()
        local m = PerformanceMonitor.getMetrics()
        local dev = DeviceManager.getDeviceInfo()
        local c = TabMain._cards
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
        if c.playerCard then
            c.playerCard:SetValue(string.format("%s (@%s) | ID: %s", snap.DisplayName, snap.PlayerName, snap.UserId), true)
        end
        if c.moneyCard then
            c.moneyCard:SetValue(string.format("Tiền tệ đọc được: %s (N/A nếu game không lộ)", tostring(snap.Currency)), true)
        end
        if c.healthCard then
            c.healthCard:SetValue(string.format("HP: %s/%s", tostring(snap.Health), tostring(snap.MaxHealth)), true)
        end
        if c.locCard then
            c.locCard:SetValue(string.format("Place: %s | JobId: %s | Pos: %s", snap.PlaceId, snap.JobId or "N/A", snap.PositionText), true)
        end
        if c.perfCard then
            c.perfCard:SetValue(string.format("FPS: %s | Ping: %s", tostring(m.FPS), tostring(m.Ping)), true)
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
                dbOk = DataRegistry.validate().ok == true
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
        if c.envCard then
            c.envCard:SetValue({
                status = Environment.Mode == "ROBLOX_CLIENT" and "ACTIVE" or Environment.Mode,
                detail = string.format("Device: %s | Exec: %s", dev.Platform, Environment.ExecutorName),
            }, true)
        end
    end
    TabMain.refresh = refreshDashboard

    function TabMain.build(tabCtx, controller)
        local parent = tabCtx.Container
        local F = GUIFactory
        local secWelcome = F.createSection({ parent = parent, title = "HL TEAM DASHBOARD", tabId = "MAIN" })
        TabMain._cards.welcomeCard = F.createStatisticsCard({ parent = secWelcome.Container, title = "Welcome back!", tabId = "MAIN", valueRole = "Cyan" })
        TabMain._cards.playerCard = F.createStatisticsCard({ parent = secWelcome.Container, title = "Player / DisplayName / UserId", tabId = "MAIN" })
        TabMain._cards.moneyCard =
            F.createStatisticsCard({ parent = secWelcome.Container, title = "Money / Sheckles (nếu đọc được)", tabId = "MAIN", valueRole = "Warning" })
        TabMain._cards.healthCard = F.createStatisticsCard({ parent = secWelcome.Container, title = "Health", tabId = "MAIN", valueRole = "Success" })
        TabMain._cards.locCard = F.createStatisticsCard({ parent = secWelcome.Container, title = "Vị trí & PlaceId", tabId = "MAIN" })

        local secRuntime = F.createSection({ parent = parent, title = "SERVER & SYSTEM STATUS", tabId = "MAIN" })
        TabMain._cards.serverCard =
            F.createStatisticsCard({ parent = secRuntime.Container, title = "SERVER INFORMATION (Region: N/A)", tabId = "MAIN", valueRole = "Cyan" })
        TabMain._cards.perfCard = F.createStatisticsCard({ parent = secRuntime.Container, title = "FPS / Ping", tabId = "MAIN", valueRole = "Primary" })
        TabMain._cards.sysCard = F.createStatusCard({ parent = secRuntime.Container, title = "SYSTEM STATUS", tabId = "MAIN" })
        TabMain._cards.envCard = F.createStatusCard({ parent = secRuntime.Container, title = "Môi trường & Thiết bị", tabId = "MAIN" })

        local secQuick = F.createSection({ parent = parent, title = "QUICK TOOLS", tabId = "MAIN" })
        local quickTools = {
            { label = "Crops Database", target = "CROPS" },
            { label = "Garden Planner", target = "PLANNER" },
            { label = "Inventory", target = "INVENTORY" },
            { label = "Pets Database", target = "PETS" },
            { label = "Events & Guide", target = "EVENTS" },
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
        F.createButton({
            parent = secQuick.Container,
            title = "Làm mới Dashboard",
            tabId = "MAIN",
            callback = function()
                PerformanceMonitor.sampleNow()
                refreshDashboard()
                NotificationManager.push({ title = "Dashboard", message = "Đã cập nhật số liệu thực tế", type = "INFO" })
            end,
        })

        refreshDashboard()
        TabMain._loop = Utility.LoopManager.createLoop("TabMainRefresh", "TabMain", 1.0, refreshDashboard)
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

-- Nhà máy tab cơ sở dữ liệu dùng chung cho CROPS/PETS (logic thật, mẫu thống nhất)
local function makeDatabaseTab(def)
    local DataRegistry = HL.DataRegistry
    local GUIFactory = HL.GUIFactory
    local StringHelper = HL.StringHelper
    local Utility = HL.Utility
    local tab = {
        Name = def.moduleName,
        _query = "",
        _filter = "All",
        _selected = nil,
        _cards = {},
        _status = "NOT_STARTED",
    }

    function tab.search(query, filter)
        return DataRegistry.searchEntries(def.category, query or tab._query, def.filterKey, filter or tab._filter)
    end

    local function refreshDb()
        local res = tab.search()
        local sel = tab._selected
        if sel == nil and #res > 0 then
            sel = res[1]
        end
        if tab._cards.stats then
            tab._cards.stats:SetValue(
                string.format(
                    "%s trong file: %d | Khớp lọc: %d | Đã sưu tầm (cục bộ): %d",
                    def.title,
                    #DataRegistry.getEntries(def.category),
                    #res,
                    DataRegistry.collectedCount(def.category)
                ),
                true
            )
        end
        if tab._cards.detailLbl then
            if sel ~= nil then
                tab._cards.detailLbl:SetValue(
                    DataRegistry.formatEntry(sel)
                        .. "\nĐã sưu tầm cục bộ: "
                        .. (DataRegistry.isCollected(def.category, sel.Name) and "Có" or "Không"),
                    true
                )
            else
                tab._cards.detailLbl:SetValue("Không có mục nào khớp bộ lọc. Giá/thời gian trong game: DATA NOT VERIFIED.", true)
            end
        end
        if tab._cards.drop and tab._cards.drop.SetOptions then
            local opts = {}
            for i = 1, #res do
                opts[#opts + 1] = res[i].Name
            end
            if #opts == 0 then
                opts = { "(Không có kết quả)" }
            end
            tab._cards.drop.SetOptions(opts)
        end
    end
    tab.refresh = refreshDb

    function tab.build(tabCtx)
        local parent = tabCtx.Container
        local F = GUIFactory
        local sec = F.createSection({ parent = parent, title = def.title .. " — tra cứu tham khảo (UNVERIFIED)", tabId = def.id })
        tab._cards.stats = F.createStatisticsCard({ parent = sec.Container, title = def.title, tabId = def.id })
        F.createSearchBox({
            parent = sec.Container,
            title = "Tìm kiếm " .. def.title,
            tabId = def.id,
            placeholder = def.placeholder or "Ví dụ: Carrot, Mango...",
            callback = function(v)
                tab._query = StringHelper.trim(tostring(v or ""))
                tab._selected = nil
                refreshDb()
            end,
        })
        F.createDropdown({
            parent = sec.Container,
            title = def.filterTitle,
            tabId = def.id,
            options = def.filterOptions,
            default = "All",
            callback = function(v)
                tab._filter = v
                tab._selected = nil
                refreshDb()
            end,
        })
        local opts = {}
        local all = DataRegistry.getEntries(def.category)
        for i = 1, #all do
            opts[#opts + 1] = all[i].Name
        end
        tab._cards.drop = F.createDropdown({
            parent = sec.Container,
            title = "Chọn " .. def.singular,
            tabId = def.id,
            options = opts,
            default = opts[1],
            callback = function(v)
                if v ~= "(Không có kết quả)" then
                    local list = DataRegistry.getEntries(def.category)
                    for i = 1, #list do
                        if list[i].Name == v then
                            tab._selected = list[i]
                        end
                    end
                    refreshDb()
                end
            end,
        })
        tab._cards.detailLbl = F.createLabel({ parent = sec.Container, text = "", colorRole = "Text", tabId = def.id, height = 90 })
        F.createButton({
            parent = sec.Container,
            title = "Đánh dấu Đã sưu tầm / Chưa (cục bộ)",
            tabId = def.id,
            accentRole = "Success",
            callback = function()
                if tab._selected ~= nil then
                    DataRegistry.toggleCollected(def.category, tab._selected.Name)
                end
                refreshDb()
            end,
        })
        F.createButton({
            parent = sec.Container,
            title = "Sao chép thông tin đang chọn",
            tabId = def.id,
            accentRole = "Cyan",
            callback = function()
                if tab._selected ~= nil then
                    Utility.copyToClipboard(DataRegistry.formatEntry(tab._selected))
                end
            end,
        })
        refreshDb()
    end

    function tab.init()
        tab._status = "IMPLEMENTED"
        return true
    end
    function tab.stop()
        tab._status = "STOPPED"
        return true
    end
    function tab.destroy()
        tab._cards = {}
        tab._selected = nil
        tab._status = "DESTROYED"
        return true
    end
    function tab.getStatus()
        return {
            name = tab.Name,
            status = tab._status,
            total = #DataRegistry.getEntries(def.category),
            matched = #tab.search(),
            collected = DataRegistry.collectedCount(def.category),
        }
    end

    HL.Tabs[def.id] = tab
    registerModule(def.moduleName, tab)
    return tab
end

do
    makeDatabaseTab({
        id = "CROPS",
        moduleName = "TabCrops",
        category = "Crops",
        title = "CROPS",
        singular = "Cây",
        filterTitle = "Lọc theo hạng (Tier)",
        filterKey = "Tier",
        filterOptions = { "All", "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythical", "Divine", "Prismatic" },
        placeholder = "Ví dụ: Carrot, Mango, Grape...",
    })
    makeDatabaseTab({
        id = "PETS",
        moduleName = "TabPets",
        category = "Pets",
        title = "PETS",
        singular = "Pet",
        filterTitle = "Lọc theo hạng (Tier)",
        filterKey = "Tier",
        filterOptions = { "All", "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythical" },
        placeholder = "Ví dụ: Dog, Bunny, Bee...",
    })
end

do
    local GUIFactory = HL.GUIFactory
    local MathHelper = HL.MathHelper
    local StringHelper = HL.StringHelper
    local TableHelper = HL.TableHelper
    local StateManager = HL.StateManager
    local NotificationManager = HL.NotificationManager
    local DataRegistry = HL.DataRegistry
    -- (alias Phase 26: tham chiếu tắt tới module đã đăng ký)
    local TabPlanner = {
        Name = "TabPlanner",
        _cards = {},
        _slotDropdowns = {},
        _status = "NOT_STARTED",
    }
    local SLOT_COUNT = 8

    local function getSlots()
        local slots = StateManager.get("PlannerSlots")
        if type(slots) ~= "table" then
            slots = {}
        end
        local out = {}
        for i = 1, SLOT_COUNT do
            out[i] = tostring(slots[i] or "(trống)")
        end
        return out
    end

    local function saveSlot(index, cropName)
        local slots = getSlots()
        slots[index] = cropName
        StateManager.set("PlannerSlots", slots, "TabPlanner")
        local counters = TableHelper.deepCopy(StateManager.get("StatsCounters") or {})
        counters.PlannerEdits = (tonumber(counters.PlannerEdits) or 0) + 1
        StateManager.set("StatsCounters", counters, "TabPlanner")
    end

    function TabPlanner.parsePrices(text)
        local prices = {}
        local s = tostring(text or "")
        for pairText in string.gmatch(s, "[^,;]+") do
            local name, priceText = string.match(pairText, "^%s*([^=]+)%s*=%s*(.+)%s*$")
            if name ~= nil and priceText ~= nil then
                local price = tonumber(priceText)
                if price ~= nil and price >= 0 then
                    prices[StringHelper.trim(name)] = price
                end
            end
        end
        return prices
    end

    function TabPlanner.estimate()
        local slots = getSlots()
        local prices = StateManager.get("PlannerPrices")
        if type(prices) ~= "table" then
            prices = {}
        end
        local book = StateManager.get("UserPriceBook")
        if type(book) == "table" then
            for bn, bv in pairs(book) do
                if prices[bn] == nil then
                    prices[bn] = bv
                end
            end
        end
        local counts = {}
        local total = 0
        local pricedSlots, unpricedSlots = 0, 0
        for i = 1, #slots do
            local nm = slots[i]
            if nm ~= "(trống)" then
                counts[nm] = (counts[nm] or 0) + 1
                local p = tonumber(prices[nm])
                if p ~= nil then
                    total = total + p
                    pricedSlots = pricedSlots + 1
                else
                    unpricedSlots = unpricedSlots + 1
                end
            end
        end
        return { counts = counts, total = total, pricedSlots = pricedSlots, unpricedSlots = unpricedSlots, slots = slots }
    end

    local function refreshPlanner()
        local est = TabPlanner.estimate()
        if TabPlanner._cards.summaryLbl then
            local parts = {}
            local names = TableHelper.keys(est.counts)
            for i = 1, #names do
                parts[#parts + 1] = string.format("%s x%d", names[i], est.counts[names[i]])
            end
            local totalText = #names > 0 and table.concat(parts, ", ") or "(vườn đang trống)"
            TabPlanner._cards.summaryLbl:SetValue(
                string.format(
                    "Các ô: %s\nTổng ước tính (chỉ cây đã nhập giá): %s | Đã có giá: %d ô | Chưa có giá (DATA NOT VERIFIED): %d ô",
                    totalText,
                    MathHelper.formatNumber(est.total),
                    est.pricedSlots,
                    est.unpricedSlots
                ),
                true
            )
        end
        if TabPlanner._cards.bar then
            local filled = 0
            for i = 1, #est.slots do
                if est.slots[i] ~= "(trống)" then
                    filled = filled + 1
                end
            end
            TabPlanner._cards.bar:SetValue(filled / SLOT_COUNT, true)
        end
    end
    TabPlanner.refresh = refreshPlanner

    function TabPlanner.build(tabCtx)
        local parent = tabCtx.Container
        local F = GUIFactory
        local sec = F.createSection({ parent = parent, title = "Garden Planner — 8 ô vườn của bạn", tabId = "PLANNER" })
        F.createLabel({
            parent = sec.Container,
            text = "Chọn cây cho từng ô bên dưới bằng dropdown (bấm để chuyển lựa chọn). Giá bán trong game thật là DATA NOT VERIFIED — chỉ tính các cây bạn tự nhập giá.",
            colorRole = "Muted",
            tabId = "PLANNER",
            height = 44,
        })
        local cropOpts = { "(trống)" }
        local crops = DataRegistry.getEntries("Crops")
        for i = 1, #crops do
            cropOpts[#cropOpts + 1] = crops[i].Name
        end
        local slots = getSlots()
        TabPlanner._slotDropdowns = {}
        for si = 1, SLOT_COUNT do
            local idx = si
            TabPlanner._slotDropdowns[si] = F.createDropdown({
                parent = sec.Container,
                title = "Ô vườn " .. tostring(si),
                tabId = "PLANNER",
                options = cropOpts,
                default = slots[si],
                callback = function(v)
                    saveSlot(idx, tostring(v))
                    refreshPlanner()
                end,
            })
        end
        TabPlanner._cards.bar = F.createProgressBar({ parent = sec.Container, title = "Tỷ lệ ô đã dùng", tabId = "PLANNER", default = 0 })
        TabPlanner._cards.summaryLbl = F.createLabel({ parent = sec.Container, text = "", colorRole = "Text", tabId = "PLANNER", height = 64 })
        TabPlanner._cards.priceBox = F.createTextBox({
            parent = sec.Container,
            title = "Giá tự nhập (định dạng: Carrot=100, Mango=5000)",
            tabId = "PLANNER",
            placeholder = "Ví dụ: Carrot=100, Strawberry=250",
        })
        F.createButton({
            parent = sec.Container,
            title = "Lưu giá tự nhập & Tính lại",
            tabId = "PLANNER",
            accentRole = "Success",
            callback = function()
                local raw = ""
                if TabPlanner._cards.priceBox ~= nil then
                    raw = tostring(TabPlanner._cards.priceBox:GetValue() or "")
                end
                local prices = TabPlanner.parsePrices(raw)
                StateManager.set("PlannerPrices", prices, "TabPlanner")
                refreshPlanner()
                NotificationManager.push({
                    title = "Planner",
                    message = "Đã lưu " .. tostring(TableHelper.count(prices)) .. " mức giá tự nhập",
                    type = "SUCCESS",
                })
            end,
        })
        F.createButton({
            parent = sec.Container,
            title = "Xóa toàn bộ ô vườn",
            tabId = "PLANNER",
            accentRole = "Error",
            callback = function()
                local empty = {}
                for i = 1, SLOT_COUNT do
                    empty[i] = "(trống)"
                end
                StateManager.set("PlannerSlots", empty, "TabPlanner")
                for i = 1, SLOT_COUNT do
                    if TabPlanner._slotDropdowns[i] ~= nil then
                        TabPlanner._slotDropdowns[i]:SetValue("(trống)", true)
                    end
                end
                refreshPlanner()
            end,
        })
        refreshPlanner()
    end

    function TabPlanner.init()
        TabPlanner._status = "IMPLEMENTED"
        return true
    end
    function TabPlanner.stop()
        TabPlanner._status = "STOPPED"
        return true
    end
    function TabPlanner.destroy()
        TabPlanner._cards = {}
        TabPlanner._slotDropdowns = {}
        TabPlanner._status = "DESTROYED"
        return true
    end
    function TabPlanner.getStatus()
        local est = TabPlanner.estimate()
        return {
            name = TabPlanner.Name,
            status = TabPlanner._status,
            slots = est.slots,
            total = est.total,
            priced = est.pricedSlots,
            unpriced = est.unpricedSlots,
        }
    end
    HL.Tabs["PLANNER"] = TabPlanner
    registerModule("TabPlanner", TabPlanner)
end

do
    local GUIFactory = HL.GUIFactory
    local StringHelper = HL.StringHelper
    local ConfigManager = HL.ConfigManager
    local Utility = HL.Utility
    local DataRegistry = HL.DataRegistry
    -- (alias Phase 26: tham chiếu tắt tới module đã đăng ký)
    local TabInventory = {
        Name = "TabInventory",
        _query = "",
        _cards = {},
        _status = "NOT_STARTED",
    }

    function TabInventory.summary()
        return {
            Crops = { total = #DataRegistry.getEntries("Crops"), collected = DataRegistry.collectedCount("Crops") },
            Pets = { total = #DataRegistry.getEntries("Pets"), collected = DataRegistry.collectedCount("Pets") },
        }
    end

    function TabInventory.searchAll(query)
        local q = StringHelper.trim(tostring(query or ""))
        local out = {}
        for _, cat in ipairs({ "Crops", "Pets" }) do
            local res = DataRegistry.searchEntries(cat, q, nil, nil)
            for i = 1, #res do
                out[#out + 1] = { category = cat, entry = res[i] }
            end
        end
        return out
    end

    local function refreshInventory()
        local s = TabInventory.summary()
        if TabInventory._cards.stats then
            TabInventory._cards.stats:SetValue(
                string.format(
                    "Cây đã sưu tầm: %d/%d | Pet đã sở hữu: %d/%d (lưu cục bộ trên máy này)",
                    s.Crops.collected,
                    s.Crops.total,
                    s.Pets.collected,
                    s.Pets.total
                ),
                true
            )
        end
        if TabInventory._cards.resultLbl then
            local res = TabInventory.searchAll(TabInventory._query)
            if #res == 0 then
                TabInventory._cards.resultLbl:SetValue("Không có mục nào khớp từ khóa.", true)
            else
                local lines = {}
                local cap = math.min(#res, 40)
                for i = 1, cap do
                    lines[#lines + 1] = string.format("[%s] %s (%s)", res[i].category, tostring(res[i].entry.Name), tostring(res[i].entry.Tier or ""))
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
        local F = GUIFactory
        local sec = F.createSection({ parent = parent, title = "Inventory — sưu tầm cục bộ của bạn", tabId = "INVENTORY" })
        TabInventory._cards.stats = F.createStatisticsCard({ parent = sec.Container, title = "Thống kê sưu tầm", tabId = "INVENTORY" })
        F.createSearchBox({
            parent = sec.Container,
            title = "Tìm trong Inventory",
            tabId = "INVENTORY",
            placeholder = "Ví dụ: Carrot, Dog, Mango...",
            callback = function(v)
                TabInventory._query = StringHelper.trim(tostring(v or ""))
                refreshInventory()
            end,
        })
        TabInventory._cards.resultLbl = F.createLabel({ parent = sec.Container, text = "", colorRole = "Text", tabId = "INVENTORY", height = 150 })
        F.createButton({
            parent = sec.Container,
            title = "Làm mới Inventory",
            tabId = "INVENTORY",
            accentRole = "Cyan",
            callback = refreshInventory,
        })
        F.createButton({
            parent = sec.Container,
            title = "Sao chép thống kê Inventory (JSON)",
            tabId = "INVENTORY",
            callback = function()
                local json = ConfigManager.jsonEncode(TabInventory.summary())
                if json ~= nil then
                    Utility.copyToClipboard(json)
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

do
    local GUIFactory = HL.GUIFactory
    local StateManager = HL.StateManager
    local DataRegistry = HL.DataRegistry
    -- (alias Phase 26: tham chiếu tắt tới module đã đăng ký)
    local TabEvents = {
        Name = "TabEvents",
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function refreshEvents()
        local checks = StateManager.get("EventChecks")
        if type(checks) ~= "table" then
            checks = {}
        end
        local done = 0
        local events = DataRegistry.getEntries("Events")
        for i = 1, #events do
            if checks[events[i].Name] == true then
                done = done + 1
            end
        end
        if TabEvents._cards.stats then
            TabEvents._cards.stats:SetValue(string.format("Đã theo dõi: %d/%d sự kiện (checklist cục bộ)", done, #events), true)
        end
        if TabEvents._cards.bar then
            TabEvents._cards.bar:SetValue(#events > 0 and (done / #events) or 0, true)
        end
    end
    TabEvents.refresh = refreshEvents

    function TabEvents.build(tabCtx)
        local parent = tabCtx.Container
        local F = GUIFactory
        local sec = F.createSection({ parent = parent, title = "Events & Guide — checklist theo dõi (UNVERIFIED)", tabId = "EVENTS" })
        TabEvents._cards.stats = F.createStatisticsCard({ parent = sec.Container, title = "Checklist sự kiện", tabId = "EVENTS" })
        TabEvents._cards.bar = F.createProgressBar({ parent = sec.Container, title = "Tiến độ theo dõi", tabId = "EVENTS", default = 0 })
        local checks = StateManager.get("EventChecks")
        if type(checks) ~= "table" then
            checks = {}
        end
        local events = DataRegistry.getEntries("Events")
        for i = 1, #events do
            local ev = events[i]
            local evName = ev.Name
            F.createToggle({
                parent = sec.Container,
                title = evName .. " — " .. tostring(ev.Desc):sub(1, 40),
                tabId = "EVENTS",
                default = checks[evName] == true,
                callback = function(on)
                    local cur = StateManager.get("EventChecks")
                    if type(cur) ~= "table" then
                        cur = {}
                    end
                    cur[evName] = (on == true)
                    StateManager.set("EventChecks", cur, "TabEvents")
                    refreshEvents()
                end,
            })
        end
        F.createLabel({
            parent = sec.Container,
            text = "Danh sách là tham khảo để bạn tự theo dõi trong game; thời điểm/điều kiện xuất hiện của từng sự kiện là DATA NOT VERIFIED ở bản này.",
            colorRole = "Muted",
            tabId = "EVENTS",
            height = 44,
        })
        refreshEvents()
    end

    function TabEvents.init()
        TabEvents._status = "IMPLEMENTED"
        return true
    end
    function TabEvents.stop()
        TabEvents._status = "STOPPED"
        return true
    end
    function TabEvents.destroy()
        TabEvents._cards = {}
        TabEvents._status = "DESTROYED"
        return true
    end
    function TabEvents.getStatus()
        local checks = StateManager.get("EventChecks")
        local n = 0
        if type(checks) == "table" then
            for _, v in pairs(checks) do
                if v == true then
                    n = n + 1
                end
            end
        end
        return { name = TabEvents.Name, status = TabEvents._status, tracked = n, total = #DataRegistry.getEntries("Events") }
    end
    HL.Tabs["EVENTS"] = TabEvents
    registerModule("TabEvents", TabEvents)
end

do
    local GUIFactory = HL.GUIFactory
    local Constants = HL.Constants
    local ConfigManager = HL.ConfigManager
    local ThemeManager = HL.ThemeManager
    local NotificationManager = HL.NotificationManager
    local InputManager = HL.InputManager
    local Utility = HL.Utility
    local GUIController = HL.GUIController
    -- (alias Phase 26: tham chiếu tắt tới module đã đăng ký)
    local TabSettings = {
        Name = "TabSettings",
        _status = "NOT_STARTED",
    }

    function TabSettings.build(tabCtx)
        local parent = tabCtx.Container
        local F = GUIFactory
        local secUi = F.createSection({ parent = parent, title = "Giao diện & Chủ đề", tabId = "SETTINGS" })
        F.createDropdown({
            parent = secUi.Container,
            title = "Chọn Theme",
            stateKey = "Theme",
            tabId = "SETTINGS",
            options = Constants.THEMES,
            default = "GARDEN",
            callback = function(name)
                ThemeManager.setTheme(name)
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
        F.createToggle({
            parent = secUi.Container,
            title = "Giảm chuyển động (Reduced Motion)",
            stateKey = "ReducedMotion",
            tabId = "SETTINGS",
            default = false,
        })
        F.createToggle({ parent = secUi.Container, title = "Bật thông báo", stateKey = "NotificationsEnabled", tabId = "SETTINGS", default = true })
        F.createToggle({
            parent = secUi.Container,
            title = "Tự động lưu cấu hình mỗi 60 giây",
            stateKey = "AutoSave",
            tabId = "SETTINGS",
            default = true,
        })
        F.createToggle({
            parent = secUi.Container,
            title = "Thu gọn Sidebar",
            stateKey = "SidebarCollapsed",
            tabId = "SETTINGS",
            default = false,
            callback = function(on)
                GUIController.applySidebarCollapsed(on == true)
            end,
        })
        F.createToggle({
            parent = secUi.Container,
            title = "Phóng to cửa sổ",
            stateKey = "WindowMaximized",
            tabId = "SETTINGS",
            default = false,
            callback = function(on)
                GUIController.applyWindowMaximized(on == true)
            end,
        })
        F.createDropdown({
            parent = secUi.Container,
            title = "Phím ẩn/hiện UI",
            stateKey = "ToggleKey",
            tabId = "SETTINGS",
            options = { "RightShift", "LeftShift", "Insert", "F4" },
            default = "RightShift",
            callback = function(v)
                InputManager.updateKeybind("ToggleUI", v)
            end,
        })
        F.createDropdown({
            parent = secUi.Container,
            title = "Phím PANIC",
            stateKey = "PanicKey",
            tabId = "SETTINGS",
            options = { "End", "F8", "Delete" },
            default = "End",
            callback = function(v)
                InputManager.updateKeybind("PanicShortcut", v)
            end,
        })

        local secCfg = F.createSection({ parent = parent, title = "Config Manager (Save / Load / Export / Import / Reset)", tabId = "SETTINGS" })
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
                local ok, info = ConfigManager.save()
                NotificationManager.push({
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
                local ok, info = ConfigManager.load()
                NotificationManager.push({
                    title = "Config Load",
                    message = ok and ("Đã tải (" .. tostring(info) .. ")") or tostring(info),
                    type = ok and "SUCCESS" or "WARN",
                })
            end,
        })
        F.createButton({
            parent = secCfg.Container,
            title = "Export JSON (vào ô & Clipboard)",
            tabId = "SETTINGS",
            callback = function()
                local raw, err = ConfigManager.export()
                if raw then
                    jsonBox:SetValue(raw, true)
                    Utility.copyToClipboard(raw)
                    NotificationManager.push({ title = "Config Export", message = "Đã xuất JSON (" .. tostring(#raw) .. " bytes)", type = "SUCCESS" })
                else
                    NotificationManager.push({ title = "Config Export", message = tostring(err), type = "ERROR" })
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
                local ok, err = ConfigManager.import(raw)
                if not ok then
                    jsonBox:SetError(err)
                end
                NotificationManager.push({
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
                ConfigManager.delete()
                ConfigManager.reset()
                NotificationManager.push({ title = "Config Reset", message = "Đã xóa và khôi phục mặc định", type = "WARN" })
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

do
    local GUIFactory = HL.GUIFactory
    local Header = HL.Header
    local Environment = HL.Environment
    local Constants = HL.Constants
    local Logger = HL.Logger
    local ConfigManager = HL.ConfigManager
    local Utility = HL.Utility
    local PerformanceMonitor = HL.PerformanceMonitor
    local GUIController = HL.GUIController
    local DataRegistry = HL.DataRegistry
    -- (alias Phase 26: tham chiếu tắt tới module đã đăng ký)
    local TabDebug = {
        Name = "TabDebug",
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function refreshDebug()
        if TabDebug._cards.logLbl then
            local entries = Logger.getEntries()
            local lines = {}
            local startIdx = math.max(1, #entries - 29)
            for i = startIdx, #entries do
                local e = entries[i]
                lines[#lines + 1] = string.format("[%s][%s] %s: %s", tostring(e.Time), tostring(e.Level), tostring(e.Source), tostring(e.Message))
            end
            TabDebug._cards.logLbl:SetValue(#lines > 0 and table.concat(lines, "\n") or "Chưa có nhật ký.", true)
        end
        if TabDebug._cards.stateLbl then
            local m = PerformanceMonitor.getMetrics()
            TabDebug._cards.stateLbl:SetValue(
                string.format(
                    "Modules: %d | Tabs: %d | Conns: %d | Loops: %d | Errors: %d | SafeState: %s",
                    #HL.Order,
                    #Constants.REQUIRED_TABS,
                    m.ActiveConnections,
                    m.ActiveLoops,
                    m.Errors,
                    tostring(HL.Runtime.SafeState)
                ),
                true
            )
        end
    end
    TabDebug.refresh = refreshDebug

    function TabDebug.build(tabCtx)
        local parent = tabCtx.Container
        local F = GUIFactory
        local sec = F.createSection({ parent = parent, title = "Chẩn đoán & Nhật ký", tabId = "DEBUG" })
        TabDebug._cards.stateLbl = F.createStatisticsCard({ parent = sec.Container, title = "Trạng thái hệ thống", tabId = "DEBUG" })
        TabDebug._cards.logLbl = F.createLabel({ parent = sec.Container, text = "", colorRole = "Muted", tabId = "DEBUG", height = 170 })
        F.createButton({
            parent = sec.Container,
            title = "Làm mới chẩn đoán",
            tabId = "DEBUG",
            accentRole = "Cyan",
            callback = refreshDebug,
        })
        F.createButton({
            parent = sec.Container,
            title = "Sao chép chẩn đoán (JSON)",
            tabId = "DEBUG",
            callback = function()
                local snap = Utility.readPlayerSnapshot()
                local m = PerformanceMonitor.getMetrics()
                local payload = {
                    version = Header.Version,
                    mode = Environment.Mode,
                    executor = Environment.ExecutorName,
                    player = snap.PlayerName,
                    modules = #HL.Order,
                    tabs = #Constants.REQUIRED_TABS,
                    fps = m.FPS,
                    ping = m.Ping,
                    errors = m.Errors,
                    data = DataRegistry.summary(),
                }
                local json = ConfigManager.jsonEncode(payload)
                if json ~= nil then
                    Utility.copyToClipboard(json)
                end
            end,
        })
        F.createButton({
            parent = sec.Container,
            title = "Nạp lại giao diện (Reload UI)",
            tabId = "DEBUG",
            accentRole = "Purple",
            callback = function()
                GUIController.reloadUI()
            end,
        })
        F.createButton({
            parent = sec.Container,
            title = "PANIC — dừng khẩn cấp",
            tabId = "DEBUG",
            accentRole = "Error",
            callback = function()
                HL.PanicManager.trigger("DebugPanicsButton")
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
        local m = PerformanceMonitor.getMetrics()
        return { name = TabDebug.Name, status = TabDebug._status, errors = m.Errors, loops = m.ActiveLoops }
    end
    HL.Tabs["DEBUG"] = TabDebug
    registerModule("TabDebug", TabDebug)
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
-- 18B. TAB MỞ RỘNG v1.2.0: MUTATIONS, SEED SHOP (factory) + CODES/DAILY/PRICEBOOK
-- Dữ liệu mutation/shop là tên tham khảo UNVERIFIED; Codes/Daily/PriceBook là
-- dữ liệu người dùng tự quản lý trong máy (không bịa số liệu game).
-- ============================================================================
do
    makeDatabaseTab({
        id = "MUTATIONS",
        moduleName = "TabMutations",
        category = "Mutations",
        title = "MUTATIONS",
        singular = "Mutation",
        filterTitle = "Lọc theo nhóm",
        filterKey = "Type",
        filterOptions = { "All", "Weather", "Event", "Special" },
        placeholder = "Ví dụ: Rainbow, Gold, Frozen...",
    })
    makeDatabaseTab({
        id = "SHOP",
        moduleName = "TabShop",
        category = "ShopSeeds",
        title = "SEED SHOP",
        singular = "Hạt giống",
        filterTitle = "Lọc theo hạng (Tier)",
        filterKey = "Tier",
        filterOptions = { "All", "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythical" },
        placeholder = "Ví dụ: Carrot Seed, Mango Seed...",
    })
end

do
    local StringHelper = HL.StringHelper
    local StateManager = HL.StateManager
    local NotificationManager = HL.NotificationManager
    local Utility = HL.Utility
    local GUIFactory = HL.GUIFactory
    local TabCodes = {
        Name = "TabCodes",
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function getCodes()
        local codes = StateManager.get("UserCodes")
        if type(codes) ~= "table" then
            codes = {}
        end
        return codes
    end

    function TabCodes.addCode(codeText)
        local code = StringHelper.trim(tostring(codeText or ""))
        if code == "" then
            return false, "EMPTY"
        end
        local codes = getCodes()
        for i = 1, #codes do
            if codes[i].code == code then
                return false, "DUPLICATE"
            end
        end
        codes[#codes + 1] = { code = code, claimed = false }
        StateManager.set("UserCodes", codes, "TabCodes")
        return true, nil
    end

    function TabCodes.toggleClaimed(index)
        local codes = getCodes()
        local entry = codes[tonumber(index) or 0]
        if entry == nil then
            return false
        end
        entry.claimed = not (entry.claimed == true)
        StateManager.set("UserCodes", codes, "TabCodes")
        return entry.claimed
    end

    function TabCodes.removeCode(index)
        local codes = getCodes()
        local idx = tonumber(index) or 0
        if codes[idx] == nil then
            return false
        end
        table.remove(codes, idx)
        StateManager.set("UserCodes", codes, "TabCodes")
        return true
    end

    local function refreshCodes()
        local codes = getCodes()
        if TabCodes._cards.listLbl then
            if #codes == 0 then
                TabCodes._cards.listLbl:SetValue(
                    "Chưa có code nào. Thêm code bạn lấy được từ kênh chính thức của game vào ô bên trên.",
                    true
                )
            else
                local lines = {}
                local claimedCount = 0
                for i = 1, #codes do
                    if codes[i].claimed == true then
                        claimedCount = claimedCount + 1
                    end
                    lines[#lines + 1] = string.format("%d. %s %s", i, tostring(codes[i].code), codes[i].claimed == true and "[ĐÃ NHẬP]" or "")
                end
                TabCodes._cards.listLbl:SetValue(table.concat(lines, "\n") .. string.format("\nĐã nhập: %d/%d", claimedCount, #codes), true)
            end
        end
        if TabCodes._cards.drop and TabCodes._cards.drop.SetOptions then
            local opts = {}
            for i = 1, #codes do
                opts[#opts + 1] = tostring(i) .. ". " .. tostring(codes[i].code)
            end
            if #opts == 0 then
                opts = { "(chưa có code)" }
            end
            TabCodes._cards.drop.SetOptions(opts)
        end
    end
    TabCodes.refresh = refreshCodes

    local function selectedIndex()
        local v = ""
        if TabCodes._cards.drop ~= nil then
            v = tostring(TabCodes._cards.drop:GetValue() or "")
        end
        return tonumber(string.match(v, "^%s*(%d+)")) or 0
    end

    function TabCodes.build(tabCtx)
        local parent = tabCtx.Container
        local F = GUIFactory
        local sec = F.createSection({ parent = parent, title = "Codes — quản lý code của bạn (lưu cục bộ)", tabId = "CODES" })
        TabCodes._cards.codeBox = F.createTextBox({
            parent = sec.Container,
            title = "Thêm code mới",
            tabId = "CODES",
            placeholder = "Dán code lấy từ kênh chính thức...",
        })
        F.createButton({
            parent = sec.Container,
            title = "Thêm code vào danh sách",
            tabId = "CODES",
            accentRole = "Success",
            callback = function()
                local raw = ""
                if TabCodes._cards.codeBox ~= nil then
                    raw = tostring(TabCodes._cards.codeBox:GetValue() or "")
                end
                local okAdd = TabCodes.addCode(raw)
                if okAdd then
                    TabCodes._cards.codeBox:SetValue("", false)
                    refreshCodes()
                else
                    NotificationManager.push({ title = "Codes", message = "Không thêm được (trống hoặc trùng).", type = "WARN" })
                end
            end,
        })
        TabCodes._cards.drop = F.createDropdown({
            parent = sec.Container,
            title = "Chọn code",
            tabId = "CODES",
            options = { "(chưa có code)" },
            default = "(chưa có code)",
        })
        TabCodes._cards.listLbl = F.createLabel({ parent = sec.Container, text = "", colorRole = "Text", tabId = "CODES", height = 120 })
        F.createButton({
            parent = sec.Container,
            title = "Sao chép code đang chọn",
            tabId = "CODES",
            accentRole = "Cyan",
            callback = function()
                local codes = getCodes()
                local entry = codes[selectedIndex()]
                if entry ~= nil then
                    Utility.copyToClipboard(entry.code)
                end
            end,
        })
        F.createButton({
            parent = sec.Container,
            title = "Đánh dấu Đã nhập / Chưa nhập code đang chọn",
            tabId = "CODES",
            callback = function()
                TabCodes.toggleClaimed(selectedIndex())
                refreshCodes()
            end,
        })
        F.createButton({
            parent = sec.Container,
            title = "Xóa code đang chọn",
            tabId = "CODES",
            accentRole = "Error",
            callback = function()
                if TabCodes.removeCode(selectedIndex()) then
                    refreshCodes()
                end
            end,
        })
        refreshCodes()
    end

    function TabCodes.init()
        TabCodes._status = "IMPLEMENTED"
        return true
    end
    function TabCodes.stop()
        TabCodes._status = "STOPPED"
        return true
    end
    function TabCodes.destroy()
        TabCodes._cards = {}
        TabCodes._status = "DESTROYED"
        return true
    end
    function TabCodes.getStatus()
        local codes = getCodes()
        local claimed = 0
        for i = 1, #codes do
            if codes[i].claimed == true then
                claimed = claimed + 1
            end
        end
        return { name = TabCodes.Name, status = TabCodes._status, total = #codes, claimed = claimed }
    end
    HL.Tabs["CODES"] = TabCodes
    registerModule("TabCodes", TabCodes)
end

do
    local StateManager = HL.StateManager
    local NotificationManager = HL.NotificationManager
    local GUIFactory = HL.GUIFactory
    local TabDaily = {
        Name = "TabDaily",
        _cards = {},
        _status = "NOT_STARTED",
    }
    local TASKS = {
        "Thu hoạch cây đã lớn",
        "Tưới nước / chăm sóc cây trong vườn",
        "Kiểm tra Seed Shop hôm nay",
        "Kiểm tra Gear Shop hôm nay",
        "Làm nhiệm vụ hàng ngày trong game",
        "Xem thời tiết / sự kiện đang diễn ra",
        "Chăm sóc thú cưng (nếu có)",
        "Lưu tiến độ vườn vào cấu hình hub",
    }
    TabDaily.TASKS = TASKS

    local function refreshDaily()
        local checks = StateManager.get("DailyChecks")
        if type(checks) ~= "table" then
            checks = {}
        end
        local done = 0
        for i = 1, #TASKS do
            if checks[TASKS[i]] == true then
                done = done + 1
            end
        end
        if TabDaily._cards.stats then
            TabDaily._cards.stats:SetValue(string.format("Việc đã xong hôm nay: %d/%d", done, #TASKS), true)
        end
        if TabDaily._cards.bar then
            TabDaily._cards.bar:SetValue(#TASKS > 0 and (done / #TASKS) or 0, true)
        end
    end
    TabDaily.refresh = refreshDaily

    function TabDaily.resetDaily()
        StateManager.set("DailyChecks", {}, "TabDaily")
        refreshDaily()
        return true
    end

    function TabDaily.build(tabCtx)
        local parent = tabCtx.Container
        local F = GUIFactory
        local sec = F.createSection({ parent = parent, title = "Daily Checklist — việc vườn hôm nay", tabId = "DAILY" })
        TabDaily._cards.stats = F.createStatisticsCard({ parent = sec.Container, title = "Tiến độ hôm nay", tabId = "DAILY" })
        TabDaily._cards.bar = F.createProgressBar({ parent = sec.Container, title = "Hoàn thành", tabId = "DAILY", default = 0 })
        local checks = StateManager.get("DailyChecks")
        if type(checks) ~= "table" then
            checks = {}
        end
        for i = 1, #TASKS do
            local taskName = TASKS[i]
            F.createToggle({
                parent = sec.Container,
                title = taskName,
                tabId = "DAILY",
                default = checks[taskName] == true,
                callback = function(on)
                    local cur = StateManager.get("DailyChecks")
                    if type(cur) ~= "table" then
                        cur = {}
                    end
                    cur[taskName] = (on == true)
                    StateManager.set("DailyChecks", cur, "TabDaily")
                    refreshDaily()
                end,
            })
        end
        F.createButton({
            parent = sec.Container,
            title = "Đặt lại checklist (ngày mới)",
            tabId = "DAILY",
            accentRole = "Purple",
            callback = function()
                TabDaily.resetDaily()
                NotificationManager.push({ title = "Daily", message = "Đã đặt lại checklist hôm nay", type = "INFO" })
            end,
        })
        refreshDaily()
    end

    function TabDaily.init()
        TabDaily._status = "IMPLEMENTED"
        return true
    end
    function TabDaily.stop()
        TabDaily._status = "STOPPED"
        return true
    end
    function TabDaily.destroy()
        TabDaily._cards = {}
        TabDaily._status = "DESTROYED"
        return true
    end
    function TabDaily.getStatus()
        local checks = StateManager.get("DailyChecks")
        local done = 0
        if type(checks) == "table" then
            for _, v in pairs(checks) do
                if v == true then
                    done = done + 1
                end
            end
        end
        return { name = TabDaily.Name, status = TabDaily._status, done = done, total = #TASKS }
    end
    HL.Tabs["DAILY"] = TabDaily
    registerModule("TabDaily", TabDaily)
end

do
    local StringHelper = HL.StringHelper
    local TableHelper = HL.TableHelper
    local StateManager = HL.StateManager
    local NotificationManager = HL.NotificationManager
    local GUIFactory = HL.GUIFactory
    local MathHelper = HL.MathHelper
    local TabPriceBook = {
        Name = "TabPriceBook",
        _cards = {},
        _status = "NOT_STARTED",
    }

    local function getBook()
        local book = StateManager.get("UserPriceBook")
        if type(book) ~= "table" then
            book = {}
        end
        return book
    end

    function TabPriceBook.setPrice(cropName, price)
        local name = StringHelper.trim(tostring(cropName or ""))
        local p = tonumber(price)
        if name == "" or p == nil or p < 0 then
            return false
        end
        local book = getBook()
        book[name] = p
        StateManager.set("UserPriceBook", book, "TabPriceBook")
        return true
    end

    function TabPriceBook.getPrice(cropName)
        local book = getBook()
        return tonumber(book[tostring(cropName or "")])
    end

    function TabPriceBook.removePrice(cropName)
        local book = getBook()
        if book[tostring(cropName or "")] == nil then
            return false
        end
        book[tostring(cropName or "")] = nil
        StateManager.set("UserPriceBook", book, "TabPriceBook")
        return true
    end

    function TabPriceBook.calculate(cropName, quantity, manualPrice)
        local qty = tonumber(quantity)
        if qty == nil or qty < 0 then
            return nil, "QTY_INVALID"
        end
        local unit = tonumber(manualPrice)
        if unit == nil then
            unit = TabPriceBook.getPrice(cropName)
        end
        if unit == nil then
            return nil, "NO_PRICE"
        end
        return qty * unit, nil
    end

    local function refreshBook()
        local book = getBook()
        local names = TableHelper.keys(book)
        if TabPriceBook._cards.listLbl then
            if #names == 0 then
                TabPriceBook._cards.listLbl:SetValue("Sổ giá đang trống. Thêm giá bằng ô bên trên (giá bạn tự đo trong game).", true)
            else
                local lines = {}
                for i = 1, #names do
                    lines[#lines + 1] = string.format("%s = %s", names[i], MathHelper.formatNumber(book[names[i]]))
                end
                TabPriceBook._cards.listLbl:SetValue(table.concat(lines, "\n"), true)
            end
        end
        if TabPriceBook._cards.drop and TabPriceBook._cards.drop.SetOptions then
            local opts = {}
            for i = 1, #names do
                opts[#opts + 1] = names[i]
            end
            if #opts == 0 then
                opts = { "(sổ giá trống)" }
            end
            TabPriceBook._cards.drop.SetOptions(opts)
        end
    end
    TabPriceBook.refresh = refreshBook

    function TabPriceBook.build(tabCtx)
        local parent = tabCtx.Container
        local F = GUIFactory
        local sec = F.createSection({ parent = parent, title = "Price Book & Calculator — giá do bạn tự nhập", tabId = "PRICEBOOK" })
        TabPriceBook._cards.nameBox = F.createTextBox({
            parent = sec.Container,
            title = "Tên cây",
            tabId = "PRICEBOOK",
            placeholder = "Ví dụ: Carrot",
        })
        TabPriceBook._cards.priceBox = F.createTextBox({
            parent = sec.Container,
            title = "Giá mỗi đơn vị (tiền tệ trong game)",
            tabId = "PRICEBOOK",
            placeholder = "Ví dụ: 250",
        })
        F.createButton({
            parent = sec.Container,
            title = "Lưu giá vào sổ",
            tabId = "PRICEBOOK",
            accentRole = "Success",
            callback = function()
                local nm = ""
                local pr = ""
                if TabPriceBook._cards.nameBox ~= nil then
                    nm = tostring(TabPriceBook._cards.nameBox:GetValue() or "")
                end
                if TabPriceBook._cards.priceBox ~= nil then
                    pr = tostring(TabPriceBook._cards.priceBox:GetValue() or "")
                end
                if TabPriceBook.setPrice(nm, pr) then
                    refreshBook()
                    NotificationManager.push({ title = "Price Book", message = "Đã lưu giá cho " .. StringHelper.trim(nm), type = "SUCCESS" })
                else
                    NotificationManager.push({ title = "Price Book", message = "Tên trống hoặc giá không hợp lệ.", type = "WARN" })
                end
            end,
        })
        TabPriceBook._cards.listLbl = F.createLabel({ parent = sec.Container, text = "", colorRole = "Text", tabId = "PRICEBOOK", height = 120 })
        TabPriceBook._cards.drop = F.createDropdown({
            parent = sec.Container,
            title = "Mục trong sổ giá",
            tabId = "PRICEBOOK",
            options = { "(sổ giá trống)" },
            default = "(sổ giá trống)",
        })
        F.createButton({
            parent = sec.Container,
            title = "Xóa mục đang chọn khỏi sổ giá",
            tabId = "PRICEBOOK",
            accentRole = "Error",
            callback = function()
                local sel = ""
                if TabPriceBook._cards.drop ~= nil then
                    sel = tostring(TabPriceBook._cards.drop:GetValue() or "")
                end
                if TabPriceBook.removePrice(sel) then
                    refreshBook()
                end
            end,
        })

        local secCalc = F.createSection({ parent = parent, title = "Calculator — tính tiền nhanh", tabId = "PRICEBOOK" })
        TabPriceBook._cards.calcNameBox = F.createTextBox({
            parent = secCalc.Container,
            title = "Tên cây để tính (để trống giá thì dùng sổ giá)",
            tabId = "PRICEBOOK",
            placeholder = "Ví dụ: Mango",
        })
        TabPriceBook._cards.calcQtyBox = F.createTextBox({
            parent = secCalc.Container,
            title = "Số lượng",
            tabId = "PRICEBOOK",
            placeholder = "Ví dụ: 10",
        })
        TabPriceBook._cards.calcPriceBox = F.createTextBox({
            parent = secCalc.Container,
            title = "Giá ghi đè (tùy chọn, để trống = dùng sổ giá)",
            tabId = "PRICEBOOK",
            placeholder = "Để trống nếu dùng sổ giá",
        })
        TabPriceBook._cards.calcLbl = F.createLabel({
            parent = secCalc.Container,
            text = "Chưa tính. Nhập số lượng rồi bấm Tính.",
            colorRole = "Cyan",
            tabId = "PRICEBOOK",
            height = 44,
        })
        F.createButton({
            parent = secCalc.Container,
            title = "Tính tổng",
            tabId = "PRICEBOOK",
            accentRole = "Success",
            callback = function()
                local nm = ""
                local qty = ""
                local mp = ""
                if TabPriceBook._cards.calcNameBox ~= nil then
                    nm = tostring(TabPriceBook._cards.calcNameBox:GetValue() or "")
                end
                if TabPriceBook._cards.calcQtyBox ~= nil then
                    qty = tostring(TabPriceBook._cards.calcQtyBox:GetValue() or "")
                end
                if TabPriceBook._cards.calcPriceBox ~= nil then
                    mp = tostring(TabPriceBook._cards.calcPriceBox:GetValue() or "")
                end
                local manual = StringHelper.trim(mp) ~= "" and tonumber(mp) or nil
                local total, err = TabPriceBook.calculate(StringHelper.trim(nm), qty, manual)
                if total ~= nil then
                    TabPriceBook._cards.calcLbl:SetValue("Tổng = " .. MathHelper.formatNumber(total) .. " (số lượng x đơn giá của bạn)", true)
                else
                    TabPriceBook._cards.calcLbl:SetValue(
                        "Chưa tính được: " .. tostring(err) .. ". Kiểm tra số lượng và giá trong sổ giá.",
                        true
                    )
                end
            end,
        })
        refreshBook()
    end

    function TabPriceBook.init()
        TabPriceBook._status = "IMPLEMENTED"
        return true
    end
    function TabPriceBook.stop()
        TabPriceBook._status = "STOPPED"
        return true
    end
    function TabPriceBook.destroy()
        TabPriceBook._cards = {}
        TabPriceBook._status = "DESTROYED"
        return true
    end
    function TabPriceBook.getStatus()
        return { name = TabPriceBook.Name, status = TabPriceBook._status, entries = TableHelper.count(getBook()) }
    end
    HL.Tabs["PRICEBOOK"] = TabPriceBook
    registerModule("TabPriceBook", TabPriceBook)
end

-- ============================================================================
-- 19. LIFECYCLE + PANIC + INIT
-- ============================================================================
do
    local ConfigManager = HL.ConfigManager
    local PerformanceMonitor = HL.PerformanceMonitor
    -- (alias Phase 26: tham chiếu tắt tới module đã đăng ký)
    local LifecycleManager = {
        Name = "LifecycleManager",
        _status = "NOT_STARTED",
    }
    function LifecycleManager.startBackgroundServices()
        PerformanceMonitor.start()
        ConfigManager.start()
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

do
    local Logger = HL.Logger
    local ConnectionManager = HL.ConnectionManager
    local StateManager = HL.StateManager
    local ConfigManager = HL.ConfigManager
    local TweenEngine = HL.TweenEngine
    local AnimationEngine = HL.AnimationEngine
    local NotificationManager = HL.NotificationManager
    local Utility = HL.Utility
    local GUIFactory = HL.GUIFactory
    local GUIController = HL.GUIController
    -- (alias Phase 26: tham chiếu tắt tới module đã đăng ký)
    local PanicManager = {
        Name = "PanicManager",
        _triggeredCount = 0,
        _lastReason = nil,
        _status = "NOT_STARTED",
    }
    function PanicManager.trigger(reason)
        PanicManager._triggeredCount = PanicManager._triggeredCount + 1
        PanicManager._lastReason = tostring(reason or "ManualPanic")
        HL.Runtime.SafeState = true
        pcall(function()
            Utility.LoopManager.stopAll()
            Utility.LoopManager.destroyAll()
        end)
        pcall(function()
            AnimationEngine.stopAll()
        end)
        pcall(function()
            TweenEngine.cancelAll()
        end)
        pcall(function()
            NotificationManager.destroy()
        end)
        pcall(function()
            GUIController.destroy()
        end)
        pcall(function()
            GUIFactory.destroy()
        end)
        pcall(function()
            StateManager.set("SafeState", true, "PanicManager")
            if StateManager.get("SaveOnPanic", true) and StateManager.get("AutoSave", true) then
                ConfigManager.save()
            end
        end)
        pcall(function()
            TweenEngine.cancelAll()
        end)
        pcall(function()
            ConnectionManager.disconnectAll()
        end)
        pcall(function()
            Logger.WARN("PanicManager", "Đã kích hoạt SAFE STATE khẩn cấp: " .. PanicManager._lastReason)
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

do
    local Header = HL.Header
    local Environment = HL.Environment
    local Constants = HL.Constants
    local Config = HL.Config
    local MathHelper = HL.MathHelper
    local StringHelper = HL.StringHelper
    local TableHelper = HL.TableHelper
    local TimeHelper = HL.TimeHelper
    local Logger = HL.Logger
    local ErrorHandler = HL.ErrorHandler
    local ConnectionManager = HL.ConnectionManager
    local StateManager = HL.StateManager
    local ConfigManager = HL.ConfigManager
    local ThemeManager = HL.ThemeManager
    local TweenEngine = HL.TweenEngine
    local AnimationEngine = HL.AnimationEngine
    local NotificationManager = HL.NotificationManager
    local InputManager = HL.InputManager
    local DeviceManager = HL.DeviceManager
    local Utility = HL.Utility
    local PerformanceMonitor = HL.PerformanceMonitor
    local GUIFactory = HL.GUIFactory
    local GUIController = HL.GUIController
    local DataRegistry = HL.DataRegistry
    local LifecycleManager = HL.LifecycleManager
    local PanicManager = HL.PanicManager
    local KeySystem = HL.KeySystem
    -- (alias Phase 26: tham chiếu tắt tới module đã đăng ký)
    local Init = {
        Name = "Init",
        VERSION = Header.Version,
        _status = "NOT_STARTED",
    }
    function Init.init()
        Init._status = "IMPLEMENTED"
        return true
    end
    function Init.stop()
        LifecycleManager.stopAll()
        Init._status = "STOPPED"
        return true
    end
    function Init.destroy()
        PanicManager.trigger("Init.destroy")
        LifecycleManager.destroyAll()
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

        Header.init()
        Environment.init()
        Constants.init()
        Config.init()
        MathHelper.init()
        StringHelper.init()
        TableHelper.init()
        TimeHelper.init()
        Logger.init()
        ErrorHandler.init()
        ConnectionManager.init()
        StateManager.init()
        ConfigManager.init()
        ThemeManager.init()
        TweenEngine.init()
        AnimationEngine.init()
        NotificationManager.init()
        InputManager.init()
        DeviceManager.init()
        Utility.init()
        PerformanceMonitor.init()
        GUIFactory.init()
        GUIController.init()
        DataRegistry.init()
        KeySystem.init()
        PanicManager.init()
        LifecycleManager.init()
        Init.init()

        if options.skipIntro ~= nil then
            StateManager.set("SkipIntro", options.skipIntro == true, "InitRun")
        end

        local guiParent = options.parent
        if guiParent == nil then
            guiParent = Environment.resolveGuiParent()
        end

        local introSteps = {
            {
                label = "Khởi tạo MAIN & CROPS...",
                fn = function()
                    HL.Tabs.MAIN.init()
                    HL.Tabs.CROPS.init()
                    HL.Tabs.MUTATIONS.init()
                    HL.Tabs.SHOP.init()
                end,
            },
            {
                label = "Khởi tạo PLANNER & INVENTORY...",
                fn = function()
                    HL.Tabs.PLANNER.init()
                    HL.Tabs.INVENTORY.init()
                end,
            },
            {
                label = "Khởi tạo PETS & EVENTS...",
                fn = function()
                    HL.Tabs.PETS.init()
                    HL.Tabs.EVENTS.init()
                    HL.Tabs.CODES.init()
                    HL.Tabs.DAILY.init()
                end,
            },
            {
                label = "Khởi tạo KEYS & SETTINGS...",
                fn = function()
                    HL.Tabs.KEYS.init()
                    HL.Tabs.SETTINGS.init()
                    HL.Tabs.PRICEBOOK.init()
                end,
            },
            {
                label = "Khởi tạo DEBUG...",
                fn = function()
                    HL.Tabs.DEBUG.init()
                end,
            },
            {
                label = "Giám sát nền & Tự lưu cấu hình...",
                fn = function()
                    LifecycleManager.startBackgroundServices()
                end,
            },
        }

        AnimationEngine.playIntro(guiParent, introSteps, function()
            GUIController.mount(guiParent)
            HL.Runtime.Initialized = true
            Logger.INFO("Init", "HL TEAM GROW A GARDEN 2 v" .. Init.VERSION .. " đã sẵn sàng (" .. tostring(#HL.Order) .. " modules)")
            Environment.taskSpawn(function()
                local kRes = KeySystem.checkOnStartup()
                if kRes ~= nil and kRes.valid == true then
                    NotificationManager.push({
                        title = "HL TEAM Key",
                        message = "Key hợp lệ — xin chào " .. tostring(Utility.readPlayerSnapshot().PlayerName),
                        type = "SUCCESS",
                    })
                elseif kRes ~= nil and kRes.status ~= "SERVER_UNAVAILABLE" and kRes.status ~= "DISABLED" then
                    NotificationManager.push({
                        title = "HL TEAM Key",
                        message = "Chưa xác thực key (" .. tostring(kRes.reason or kRes.status) .. ") — mở tab KEYS để nhập key.",
                        type = "WARN",
                    })
                    GUIController.selectTab("KEYS")
                end
            end)
            NotificationManager.push({
                title = "HL TEAM GROW A GARDEN 2 v" .. Init.VERSION,
                message = "Garden Nightfall sẵn sàng • Môi trường: " .. Environment.Mode,
                type = "SUCCESS",
            })
        end)
        return HL
    end
    registerModule("Init", Init)
end

if not (_G and _G.__HL_NO_AUTORUN) then
    HL.Init.run()
end

return HL
