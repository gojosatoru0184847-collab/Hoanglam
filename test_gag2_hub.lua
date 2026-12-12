--[[
    HL TEAM GROW A GARDEN HUB v1.2.0 — Harness kiểm thử headless
    Chạy: lua5.1 test_gag_hub.lua | luajit test_gag_hub.lua | lua test_gag_hub.lua
]]

_G.__HL_NO_AUTORUN = true

local HL = dofile("HL_TEAM_GROW_A_GARDEN_2_HUB.lua")

local passed, failed = 0, 0
local failures = {}

local function check(cond, msg)
    if cond then
        passed = passed + 1
    else
        failed = failed + 1
        failures[#failures + 1] = msg
        print("FAIL: " .. msg)
    end
end

local function eq(a, b, msg)
    check(a == b, string.format("%s (expected %s, got %s)", msg, tostring(b), tostring(a)))
end

-- 1. Phiên bản + cấu trúc
check(type(HL) == "table", "dofile trả về bảng HL")
eq(HL.Init.VERSION, "1.2.0", "Init.VERSION là 1.0.0")
eq(HL.Header.Version, "1.2.0", "Header.Version là 1.0.0")
eq(#HL.Order, 42, "Tổng module là 42 (37 + TabMutations/TabShop/TabCodes/TabDaily/TabPriceBook)")
eq(#HL.Constants.REQUIRED_TABS, 14, "Có 14 tab")
eq(HL.Constants.WINDOW_WIDTH, 840, "Cửa sổ 840")

local seenIds = {}
for i = 1, #HL.Constants.REQUIRED_TABS do
    local id = HL.Constants.REQUIRED_TABS[i].id
    check(seenIds[id] == nil, "ID tab không trùng: " .. id)
    seenIds[id] = true
    local tab = HL.Tabs[id]
    check(tab ~= nil, "HL.Tabs có tab " .. id)
    if tab ~= nil then
        check(type(tab.build) == "function", id .. ".build là function")
        check(type(tab.init) == "function", id .. ".init là function")
        check(type(tab.stop) == "function", id .. ".stop là function")
        check(type(tab.destroy) == "function", id .. ".destroy là function")
        check(type(tab.getStatus) == "function", id .. ".getStatus là function")
    end
end

-- 2. Khởi chạy + chuyển tab + sidebar/maximize
HL.Init.run({ skipIntro = true })
check(HL.Runtime.Initialized == true, "Init.run đặt Initialized=true")
eq(HL.GUIController.getStatus().tabCount, 14, "GUI dựng đủ 14 tab")
for i = 1, #HL.Constants.REQUIRED_TABS do
    local id = HL.Constants.REQUIRED_TABS[i].id
    local ok, err = pcall(HL.GUIController.selectTab, id)
    check(ok, "selectTab(" .. id .. ") không lỗi" .. (ok and "" or (": " .. tostring(err))))
    check(HL.Tabs[id]._status == "IMPLEMENTED", id .. " IMPLEMENTED sau Init.run")
end
eq(HL.GUIController.applySidebarCollapsed(true), true, "Thu gọn sidebar")
eq(HL.GUIController.applySidebarCollapsed(false), false, "Mở lại sidebar")
eq(HL.GUIController.applyWindowMaximized(true), true, "Maximize cửa sổ")
eq(HL.GUIController.applyWindowMaximized(false), false, "Restore cửa sổ")

-- 3. Dữ liệu: validate + metadata trung thực
local dv = HL.DataRegistry.validate()
eq(dv.ok, true, "DataRegistry validate ok")
eq(dv.total, 70, "Tổng dữ liệu 70 mục (28 cây + 16 pet + 8 event + 8 mutation + 10 seed shop)")
eq(dv.unverified, 70, "Toàn bộ dữ liệu là UNVERIFIED trung thực")
eq(#HL.Data.Crops, 28, "Có 28 cây")
eq(#HL.Data.Pets, 16, "Có 16 pet")
check(HL.Data.Crops[1].Meta ~= nil and HL.Data.Crops[1].Meta.id ~= nil, "Mục dữ liệu có Meta.id")

-- 4. CROPS: tìm/lọc/xếp hạng/fuzzy/sưu tầm
check(#HL.Tabs.CROPS.search("Carrot") >= 1, "CROPS tìm Carrot thấy")
eq(#HL.Tabs.CROPS.search("ZZZ_NO_MATCH"), 0, "CROPS từ khóa lạ cho 0")
local ranked = HL.DataRegistry.searchRanked("Crops", "mango", nil, nil)
check(#ranked >= 1 and ranked[1].Name == "Mango", "Ranked 'mango' đứng đầu là Mango")
local fuzzy = HL.DataRegistry.searchRanked("Crops", "crt", nil, nil)
local fuzzyFound = false
for i = 1, #fuzzy do
    if fuzzy[i].Name == "Carrot" then
        fuzzyFound = true
    end
end
check(fuzzyFound, "Fuzzy 'crt' tìm thấy Carrot")
local epicOnly = HL.Tabs.CROPS.search("", "Epic")
check(#epicOnly >= 1 and epicOnly[1].Tier == "Epic", "CROPS lọc Epic đúng hạng")
HL.DataRegistry.toggleCollected("Crops", "Carrot")
eq(HL.DataRegistry.isCollected("Crops", "Carrot"), true, "Đánh dấu sưu tầm Carrot")
eq(HL.Tabs.CROPS.getStatus().collected, 1, "CROPS đếm đã sưu tầm = 1")
HL.DataRegistry.toggleCollected("Crops", "Carrot")
eq(HL.DataRegistry.isCollected("Crops", "Carrot"), false, "Bỏ sưu tầm Carrot")

-- 5. PETS + EVENTS
check(#HL.Tabs.PETS.search("Dog") >= 1, "PETS tìm Dog thấy")
eq(HL.Tabs.PETS.getStatus().total, 16, "PETS total=16")
HL.DataRegistry.toggleCollected("Pets", "Dog")
eq(HL.Tabs.INVENTORY.summary().Pets.collected, 1, "INVENTORY đếm pet đã sở hữu")
check(#HL.Tabs.INVENTORY.searchAll("Dog") >= 1, "INVENTORY tìm Dog xuyên hạng mục")
check(#HL.Tabs.INVENTORY.searchAll("Carrot") >= 1, "INVENTORY tìm Carrot xuyên hạng mục")
eq(HL.Tabs.EVENTS.getStatus().total, 8, "EVENTS total=8")

-- 6. PLANNER: giá tự nhập + ước tính
local parsed = HL.Tabs.PLANNER.parsePrices("Carrot=100, Mango=5000, saiđịnhdạng, Strawberry = 250")
eq(parsed.Carrot, 100, "PLANNER parse Carrot=100")
eq(parsed.Mango, 5000, "PLANNER parse Mango=5000")
eq(parsed.Strawberry, 250, "PLANNER parse Strawberry có khoảng trắng")
HL.StateManager.set("PlannerSlots", { "Carrot", "Carrot", "Mango", "(trống)" }, "HarnessPlanner")
HL.StateManager.set("PlannerPrices", parsed, "HarnessPlanner")
local est = HL.Tabs.PLANNER.estimate()
eq(est.counts.Carrot, 2, "PLANNER đếm Carrot x2")
eq(est.total, 5200, "PLANNER tổng ước tính chỉ gồm cây đã nhập giá")
eq(est.pricedSlots, 3, "PLANNER 3 ô đã có giá")
eq(est.unpricedSlots, 0, "PLANNER 0 ô chưa giá trong kịch bản này")

-- 7. SETTINGS/CONFIG: export/import/migrate/backup + JSON hỏng
local exported = HL.ConfigManager.export()
check(exported ~= nil, "Config export thành công")
if exported ~= nil then
    local decoded = HL.ConfigManager.jsonDecode(exported)
    check(decoded ~= nil, "JSON export giải mã được")
    if decoded ~= nil then
        eq(HL.ConfigManager.validate(decoded), true, "Config export hợp lệ schema")
    end
end
eq(HL.ConfigManager.import('{"SchemaVersion":0,"Theme":"LEGACY","UIScale":1.2}'), true, "Import config cũ được migration")
eq(HL.StateManager.get("Theme"), "GARDEN", "Theme lạ được migration về GARDEN")
eq(HL.ConfigManager.import("{{{hỏng"), false, "Import JSON hỏng bị từ chối")
eq(HL.ConfigManager.save(), true, "Save cấu hình lần 1")
check(HL.ConfigManager._memoryStorage[HL.Config.FileName .. ".bak"] ~= nil, "Save tạo backup .bak")
eq(HL.ConfigManager.load(), true, "Load cấu hình sau backup")
local deepDecoded = HL.ConfigManager.jsonDecode(string.rep("[", 100) .. string.rep("]", 100))
eq(deepDecoded, nil, "JSON lồng 100 cấp bị từ chối")

-- 8. THEME + DASHBOARD cards
eq(HL.ThemeManager.setTheme("GOLD"), true, "Đặt theme GOLD")
eq(HL.ThemeManager.setTheme("GARDEN"), true, "Quay lại theme GARDEN")
check(HL.Tabs.MAIN._cards.welcomeCard ~= nil, "MAIN có welcomeCard")
eq(HL.Tabs.MAIN._cards.moneyCard:GetValue():find("N/A") ~= nil, true, "MAIN tiền tệ headless hiện N/A trung thực")

-- 9. Reload không rò kết nối (bài học BUG-001 của HL TEAM BF)
local connsBefore = HL.ConnectionManager.getStatus().activeCount
local searchableBefore = #HL.GUIFactory._searchable
HL.GUIController.reloadUI()
HL.GUIController.reloadUI()
check(
    HL.ConnectionManager.getStatus().activeCount <= connsBefore + 50,
    "Connections ổn định sau 2 reloadUI (before=" .. tostring(connsBefore) .. " after=" .. tostring(HL.ConnectionManager.getStatus().activeCount) .. ")"
)
eq(#HL.GUIFactory._searchable, searchableBefore, "Searchable không phình sau reloadUI")

-- 11. Liminal Key System: SHA/HMAC chuẩn, verify cục bộ, mô phỏng HttpService, chặn heartbeat trong SAFE_STATE
eq(HL.KeySystem.sha256Hex("abc"), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", "KEY sha256 abc đúng test vector")
eq(
    HL.KeySystem.hmacSha256Hex("key", "The quick brown fox jumps over the lazy dog"),
    "f7bc83f430538424b13298e6aa6fb143ef4d59a14946175997479dbc2d1a3cd8",
    "KEY hmac đúng test vector"
)
eq(HL.KeySystem.verify("").status, "EMPTY_KEY", "KEY verify key rỗng trả EMPTY_KEY")
eq(HL.KeySystem.checkOnStartup().status, "SERVER_UNAVAILABLE", "KEY headless không HttpService -> SERVER_UNAVAILABLE")
check(#HL.KeySystem.getHwid() == 32, "KEY HWID dài 32")
local kUrl = HL.KeySystem.buildVerifyUrl("abc-123", "hwid1", "nonce1")
check(kUrl:find("liminal%-key%.gojosatoru0184847%.workers%.dev/api/verify") ~= nil, "KEY URL đúng host Liminal")
do
    HL.StateManager.set("KeyClientSignKey", "probe-sign-key", "HarnessKeySim")
    local savedHttp = HL.Environment.Services.HttpService
    HL.Environment.Services.HttpService = {
        GetAsync = function(self, url)
            local nonce = url:match("nonce=([^&]+)")
            local k = url:match("key=([^&]+)")
            local hw = url:match("hwid=([^&]+)")
            local sig = HL.KeySystem.hmacSha256Hex("probe-sign-key", "ver|" .. tostring(nonce) .. "|" .. tostring(k) .. "|" .. tostring(hw) .. "|1|0|777")
            return HL.ConfigManager.jsonEncode({ status = "ok", valid = true, sig = sig, ts = 777 })
        end,
        PostAsync = function(self, url, body)
            return "{}"
        end,
    }
    local goodRes = HL.KeySystem.verify("hl-probe-key-001")
    eq(goodRes.valid, true, "KEYSIM key hợp lệ + sig đúng -> valid")
    eq(goodRes.signature, "VERIFIED", "KEYSIM chữ ký VERIFIED")
    eq(HL.KeySystem.getStatus().heartbeatRunning, true, "KEYSIM heartbeat bật")
    HL.KeySystem.stopHeartbeat()
    HL.Runtime.SafeState = true
    local raceRes = HL.KeySystem.verify("hl-probe-key-001")
    eq(HL.KeySystem.getStatus().heartbeatRunning, false, "KEYSIM SAFE_STATE không dựng heartbeat")
    HL.Runtime.SafeState = false
    HL.KeySystem.stopHeartbeat()
    HL.Environment.Services.HttpService = savedHttp
    HL.StateManager.set("KeyClientSignKey", "", "HarnessKeySim")
    HL.StateManager.set("KeyValue", "", "HarnessKeySim")
end
check(HL.Tabs.KEYS ~= nil and HL.Tabs.KEYS._status == "IMPLEMENTED", "KEY tab KEYS IMPLEMENTED")

-- 12. Tab mở rộng v1.2.0: MUTATIONS/SHOP (factory), CODES, DAILY, PRICEBOOK + Planner merge
check(#HL.Tabs.MUTATIONS.search("Rainbow") >= 1, "MUTATIONS tìm Rainbow thấy")
eq(HL.Tabs.MUTATIONS.getStatus().total, 8, "MUTATIONS total=8")
check(#HL.Tabs.SHOP.search("Mango Seed") >= 1, "SHOP tìm Mango Seed thấy")
local shopEpic = HL.Tabs.SHOP.search("", "Epic")
check(#shopEpic >= 2 and shopEpic[1].Tier == "Epic", "SHOP lọc Epic đúng hạng")
eq(HL.Tabs.CODES.addCode("DEMOCODE1"), true, "CODES thêm code thành công")
eq(HL.Tabs.CODES.addCode("DEMOCODE1"), false, "CODES từ chối code trùng")
eq(HL.Tabs.CODES.addCode(""), false, "CODES từ chối code rỗng")
eq(HL.Tabs.CODES.toggleClaimed(1), true, "CODES đánh dấu đã nhập")
eq(HL.Tabs.CODES.getStatus().claimed, 1, "CODES đếm claimed=1")
eq(HL.Tabs.CODES.removeCode(1), true, "CODES xóa code")
eq(HL.Tabs.CODES.getStatus().total, 0, "CODES total=0 sau xóa")
eq(HL.Tabs.DAILY.getStatus().total, 8, "DAILY có 8 việc")
eq(HL.Tabs.DAILY.resetDaily(), true, "DAILY reset checklist")
eq(HL.Tabs.PRICEBOOK.setPrice("Carrot", 999), true, "PRICEBOOK lưu giá Carrot=999")
eq(HL.Tabs.PRICEBOOK.getPrice("Carrot"), 999, "PRICEBOOK đọc lại giá")
local calcTotal, calcErr = HL.Tabs.PRICEBOOK.calculate("Carrot", 3, nil)
eq(calcTotal, 2997, "PRICEBOOK calculator 3x999 (dùng sổ giá)")
local noPriceTotal, noPriceErr = HL.Tabs.PRICEBOOK.calculate("CarrotX", 2, nil)
eq(noPriceTotal, nil, "PRICEBOOK calculator không có giá trả nil")
eq(noPriceErr, "NO_PRICE", "PRICEBOOK báo NO_PRICE rõ ràng")
eq(HL.Tabs.PRICEBOOK.removePrice("Carrot"), true, "PRICEBOOK xóa mục giá")

-- 10. PANIC + khởi động lại
eq(HL.PanicManager.trigger("HarnessPanic"), true, "PANIC trigger trả true")
eq(HL.Runtime.SafeState, true, "PANIC đặt SafeState=true")
eq(HL.Utility.LoopManager.getActiveCount(), 0, "PANIC dừng toàn bộ loop")
eq(HL.GUIController.getStatus().tabCount, 0, "PANIC hủy toàn bộ tab handle")
HL.Init.run({ forceRestart = true, skipIntro = true })
eq(HL.GUIController.getStatus().tabCount, 14, "Khởi động lại sau PANIC dựng đủ 14 tab")
eq(HL.GUIController.selectTab("CROPS"), true, "Chọn CROPS sau khởi động lại")

print(string.format("GAG2_HARNESS: %d passed, %d failed, %d total", passed, failed, passed + failed))
if failed > 0 then
    print("FAILURES:")
    for i = 1, #failures do
        print(" - " .. failures[i])
    end
    os.exit(1)
end
print("GAG2_HARNESS PASS")
os.exit(0)
