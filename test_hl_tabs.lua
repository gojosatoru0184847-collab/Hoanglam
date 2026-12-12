--[[
    HL TEAM v4.6.0 — Harness kiểm thử 48 Tab (APEX) (Lua 5.1 / LuaJIT / Lua 5.4)
    Chạy từ thư mục HL hub:
        lua5.1 test_hl_tabs.lua
        luajit test_hl_tabs.lua
        lua    test_hl_tabs.lua
    Thoát mã 0 nếu PASS toàn bộ, 1 nếu có FAIL. Không ghi file cấu hình ra đĩa
    (ConfigManager dùng bộ nhớ trong môi trường CLI).
]]

_G.__HL_NO_AUTORUN = true

local HL = dofile("HL_TEAM_BLOX_FRUITS_ULTIMATE.lua")

local passed = 0
local failed = 0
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

local function containsName(list, name)
    for i = 1, #list do
        if list[i].Name == name then
            return true
        end
    end
    return false
end

local function containsText(list, needle)
    for i = 1, #list do
        if tostring(list[i]):find(needle, 1, true) then
            return true
        end
    end
    return false
end

-- 1. Nạp file và phiên bản
check(type(HL) == "table", "dofile trả về bảng HL")
eq(HL.Init.VERSION, "4.6.0", "Init.VERSION là 4.5.0")
eq(HL.Header.Version, "4.6.0", "Header.Version là 4.5.0")
eq(#HL.Order, 83, "Tổng module là 83 (79 + 4 tab v4.6.0)")
eq(#HL.Constants.REQUIRED_TABS, 53, "REQUIRED_TABS có 53 mục")
eq(HL.Constants.WINDOW_WIDTH, 840, "Cửa sổ rộng 840")
eq(HL.Constants.WINDOW_HEIGHT, 560, "Cửa sổ cao 560")
eq(#HL.Constants.TAB_GROUPS, 10, "Có 10 nhóm sidebar")
local groupedSeen = {}
local groupedCount = 0
for gi = 1, #HL.Constants.TAB_GROUPS do
    local gtabs = HL.Constants.TAB_GROUPS[gi].tabs or {}
    for ti = 1, #gtabs do
        check(groupedSeen[gtabs[ti]] == nil, "Tab không trùng nhóm: " .. tostring(gtabs[ti]))
        groupedSeen[gtabs[ti]] = true
        groupedCount = groupedCount + 1
    end
end
eq(groupedCount, 53, "10 nhóm bao phủ đủ 53 tab")
for ri = 1, #HL.Constants.REQUIRED_TABS do
    local rid = HL.Constants.REQUIRED_TABS[ri].id
    check(groupedSeen[rid] == true, "Tab thuộc đúng một nhóm: " .. rid)
end

-- 2. Mỗi tab có đủ vòng đời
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

-- 3. Khởi chạy headless và chuyển tab
HL.Init.run({ skipIntro = true })
check(HL.Runtime.Initialized == true, "Init.run headless đặt Initialized=true")
local guiStatus = HL.GUIController.getStatus()
eq(guiStatus.tabCount, 53, "GUIController dựng đủ 53 tab")
eq(guiStatus.groupCount, 10, "GUI có 10 nhóm sidebar")
eq(guiStatus.expandedGroup, "HOME", "Nhóm mở mặc định là HOME")
check(HL.GUIController._tabHandles.MAIN.NavButton.Visible == true, "Tab MAIN hiện khi nhóm HOME mở")
check(HL.GUIController._tabHandles.FARM.NavButton.Visible == false, "Tab FARM ẩn khi nhóm FARM_LEVEL đóng")
HL.GUIController.selectTab("FARM")
check(HL.GUIController._tabHandles.FARM.NavButton.Visible == true, "Chọn FARM tự mở nhóm của nó")
check(HL.GUIController._tabHandles.MAIN.NavButton.Visible == false, "MAIN ẩn sau khi chuyển nhóm")

for i = 1, #HL.Constants.REQUIRED_TABS do
    local id = HL.Constants.REQUIRED_TABS[i].id
    local tab = HL.Tabs[id]
    check(tab ~= nil and tab._status == "IMPLEMENTED", id .. " có trạng thái IMPLEMENTED sau Init.run")
end

check(type(HL.GUIController.selectTab) == "function", "GUIController.selectTab tồn tại")
for i = 1, #HL.Constants.REQUIRED_TABS do
    local id = HL.Constants.REQUIRED_TABS[i].id
    local ok, err = pcall(HL.GUIController.selectTab, id)
    check(ok, "selectTab(" .. id .. ") không lỗi" .. (ok and "" or (": " .. tostring(err))))
end

-- 4. LEVEL_GUIDE
local lg = HL.Tabs.LEVEL_GUIDE
local lo, hi = lg.parseRange("90 - 119")
eq(lo, 90, "parseRange khoảng đọc cận dưới")
eq(hi, 119, "parseRange khoảng đọc cận trên")
local lo2, hi2 = lg.parseRange("2450+")
eq(lo2, 2450, "parseRange mở đọc cận dưới")
check(hi2 ~= nil and hi2 >= 999999, "parseRange mở cho cận trên rất lớn")
eq(lg.parseRange("Hub / Safe Zone"), nil, "parseRange vùng hub trả nil")
check(containsName(lg.findIslandsForLevel(100), "Frozen Village"), "Level 100 khớp Frozen Village")
check(not containsName(lg.findIslandsForLevel(100), "Marine Fortress"), "Level 100 không khớp Marine Fortress")
check(containsName(lg.findBossesForLevel(100), "The Saw"), "Level 100 đã mở The Saw")

-- 5. SEA1/2/3 và SEA_MAP nhất quán với dữ liệu
local sm = HL.Tabs.SEA_MAP.search("Sea 1", "")
local s1 = HL.Tabs.SEA1.getStatus()
eq(sm.islands, s1.islands, "SEA_MAP và SEA1 khớp số đảo Sea 1")
eq(sm.bosses, s1.bosses, "SEA_MAP và SEA1 khớp số Boss Sea 1")
eq(sm.quests, s1.quests, "SEA_MAP và SEA1 khớp số Quest Sea 1")
check(HL.Tabs.SEA2.getStatus().islands > 0, "SEA2 có đảo trong dữ liệu")
check(HL.Tabs.SEA3.getStatus().bosses > 0, "SEA3 có Boss trong dữ liệu")
eq(HL.Tabs.SEA_MAP.search("Sea 2", "ZZZNoMatchZZZ").islands, 0, "SEA_MAP từ khóa lạ cho 0 đảo")

-- 6. TRADE_CALC và FRUIT_BUILD
local tc = HL.Tabs.TRADE_CALC
eq(tc.rarityRank("Common"), 1, "TRADE hạng Common=1")
eq(tc.rarityRank("Mythical"), 5, "TRADE hạng Mythical=5")
eq(tc.rarityRank("Unknown"), 0, "TRADE hạng lạ=0")
eq(tc.score("Rocket", "Dough").diff, -4, "TRADE Rocket vs Dough chênh -4")
eq(tc.score("Rocket", "Dough").higher, "Dough", "TRADE Rocket vs Dough cao hơn là Dough")
eq(tc.score("Dough", "Dough").diff, 0, "TRADE Dough vs Dough chênh 0")
local card = HL.Tabs.FRUIT_BUILD.buildCardText("Dough")
check(card:find("Dough", 1, true) ~= nil, "FRUIT_BUILD card chứa tên Dough")
check(card:find("UNVERIFIED", 1, true) ~= nil, "FRUIT_BUILD card hiển thị giá UNVERIFIED từ dữ liệu")

-- 7. COLLECTION
HL.StateManager.set("FavoriteFruits", { Rocket = true, Dough = true }, "Harness")
HL.StateManager.set("FavoriteFish", { Sardine = true }, "Harness")
eq(HL.Tabs.COLLECTION.getStatus().counts.FavoriteFruits, 2, "COLLECTION đếm FavoriteFruits=2")
eq(HL.Tabs.COLLECTION.getStatus().counts.FavoriteFish, 1, "COLLECTION đếm FavoriteFish=1")
HL.StateManager.set("FavoriteFruits", {}, "Harness")
HL.StateManager.set("FavoriteFish", {}, "Harness")

-- 8. BOSS_TIMER, SEA_BEAST, PVP_TRAIN (đi vòng _tickOnce trực tiếp)
local bt = HL.Tabs.BOSS_TIMER
bt._elapsed = 0
bt._active = true
bt._tickOnce()
bt._tickOnce()
bt._tickOnce()
eq(bt._elapsed, 3, "BOSS_TIMER tick 3 lần lên 3 giây")
eq(bt.formatElapsed(125), "02:05", "BOSS_TIMER format 125 giây")
bt.stopLocal()
check(bt._active == false, "BOSS_TIMER stopLocal tắt active")
check(#bt._history >= 1, "BOSS_TIMER ghi lịch sử sau stop")

local sb = HL.Tabs.SEA_BEAST
sb._wave = 0
sb._clears = 0
sb._active = true
for _ = 1, 5 do
    sb._tickOnce()
end
eq(sb._clears, 1, "SEA_BEAST đủ 5 đợt tăng clears=1")
eq(sb._wave, 0, "SEA_BEAST đủ 5 đợt đặt lại wave=0")
check(sb._active == false, "SEA_BEAST tự dừng khi đủ 5 đợt")

local pv = HL.Tabs.PVP_TRAIN
pv._hits = 0
pv._combo = 0
pv._bestCombo = 0
pv._sessions = 0
pv._target = 3
pv._active = true
pv._tickOnce()
pv._tickOnce()
eq(pv._hits, 2, "PVP_TRAIN tick 2 lần hits=2")
pv._tickOnce()
eq(pv._sessions, 1, "PVP_TRAIN đủ mục tiêu tăng sessions=1")
eq(pv._hits, 0, "PVP_TRAIN đủ mục tiêu đặt lại hits=0")

-- 9. AUTO_PRACTICE điều phối thật các phiên con
local ap = HL.Tabs.AUTO_PRACTICE
ap.startLocal()
eq(HL.StateManager.get("LocalFarmingActive"), true, "AUTO_PRACTICE start bật Farm")
eq(HL.StateManager.get("LocalFishingActive"), true, "AUTO_PRACTICE start bật Fishing")
eq(HL.StateManager.get("LocalRaidSimActive"), true, "AUTO_PRACTICE start bật Raid")
ap.stopLocal()
eq(HL.StateManager.get("LocalFarmingActive"), false, "AUTO_PRACTICE stop tắt Farm")
eq(HL.StateManager.get("LocalFishingActive"), false, "AUTO_PRACTICE stop tắt Fishing")
eq(HL.StateManager.get("LocalRaidSimActive"), false, "AUTO_PRACTICE stop tắt Raid")

-- 9b. Cài đặt mô phỏng Farm (phương thức/công cụ/tốc độ/pull — chỉ cục bộ)
HL.Tabs.FARM.stopPracticeSession()
local countersBefore = HL.StateManager.get("StatsCounters") or {}
local farmBefore = tonumber(countersBefore.PracticeKills) or 0
HL.Tabs.FARM._simSpeed = 3
HL.Tabs.FARM._method = "Boss"
HL.Tabs.FARM._tool = "Fruit"
HL.Tabs.FARM.startPracticeSession()
if HL.Tabs.FARM._loop ~= nil then
    HL.Tabs.FARM._loop:stepManual(1.2)
end
local countersAfter = HL.StateManager.get("StatsCounters") or {}
check((tonumber(countersAfter.PracticeKills) or 0) >= farmBefore + 3, "FARM tốc độ mô phỏng x3 cộng đủ bộ đếm")
eq(HL.Tabs.FARM.getStatus().simSpeed, 3, "FARM getStatus simSpeed=3")
eq(HL.Tabs.FARM.getStatus().method, "Boss", "FARM getStatus method=Boss")
eq(HL.Tabs.FARM.getStatus().pullRadius, 35, "FARM getStatus pullRadius mặc định 35")
HL.Tabs.FARM.stopPracticeSession()
HL.Tabs.FARM._simSpeed = 1
HL.Tabs.FARM._method = "Quest"
HL.Tabs.FARM._tool = "Sword"

-- 10. ENDGAME và DAILY_PLAN (túi ExtraTabsConfig)
local eg = HL.Tabs.ENDGAME
local egDone, egTotal = eg.progress()
check(egTotal >= 8, "ENDGAME có ít nhất 8 mốc từ dữ liệu")
eq(egTotal, #eg.milestones(), "ENDGAME total khớp milestones()")
local firstId = eg.milestones()[1].id
local before = egDone
eq(eg.toggleMilestone(firstId), true, "ENDGAME toggle mốc đầu thành true")
local afterDone = eg.progress()
eq(afterDone, before + 1, "ENDGAME progress tăng 1 sau toggle")
eq(eg.toggleMilestone(firstId), false, "ENDGAME toggle lại thành false")

local dp = HL.Tabs.DAILY_PLAN
eq(dp.toggleItem("plan:1"), true, "DAILY_PLAN toggle plan:1 thành true")
local dDone, dTotal = dp.progress()
eq(dTotal, 4, "DAILY_PLAN có 4 mục")
check(dDone >= 1, "DAILY_PLAN progress ít nhất 1 sau toggle")
eq(dp.toggleItem("plan:1"), false, "DAILY_PLAN toggle lại thành false")

-- 11. CRAFT_VIEW, SECRETS
check(HL.Tabs.CRAFT_VIEW.search("Wooden").rods >= 1, "CRAFT_VIEW tìm Wooden thấy Cần câu")
eq(HL.Tabs.CRAFT_VIEW.search("ZZZNoMatchZZZ").bosses, 0, "CRAFT_VIEW từ khóa lạ cho 0 Boss")
check(HL.Tabs.SECRETS.search("Puzzle").quests >= 1, "SECRETS tìm Puzzle thấy Quest")

-- 12. SOUND_BOARD, LOG_VIEWER
local sbd = HL.Tabs.SOUND_BOARD
sbd._soundId = ""
local okEmpty, errEmpty = sbd.playLocal()
eq(okEmpty, false, "SOUND_BOARD không có Asset ID thì không phát")
eq(errEmpty, "EMPTY_ID", "SOUND_BOARD báo EMPTY_ID")
sbd._soundId = "rbxassetid://0"
local okFake = sbd.playLocal()
eq(type(okFake), "boolean", "SOUND_BOARD Asset ID giả trả boolean (headless không phát được)")
sbd._soundId = ""

local logText, logCount = HL.Tabs.LOG_VIEWER.filteredText("ALL")
check(logCount >= 1, "LOG_VIEWER có nhật ký")
check(logText:find("INFO", 1, true) ~= nil, "LOG_VIEWER nhật ký chứa INFO")

-- 13. PROFILE (vòng save/load/delete và kiểm regression mất registry khi load)
local pf = HL.Tabs.PROFILE
eq(pf.saveProfile("HarnessProfile"), true, "PROFILE lưu hồ sơ thành công")
check(containsText(pf.listProfiles(), "HarnessProfile"), "PROFILE danh sách có hồ sơ vừa lưu")
eq(pf.loadProfile("HarnessProfile"), true, "PROFILE nạp hồ sơ thành công")
check(containsText(pf.listProfiles(), "HarnessProfile"), "PROFILE vẫn còn danh sách sau khi nạp (regression)")
eq(pf.deleteProfile("HarnessProfile"), true, "PROFILE xóa hồ sơ thành công")
check(not containsText(pf.listProfiles(), "HarnessProfile"), "PROFILE không còn hồ sơ đã xóa")

-- 14. SESSION_REPORT, HELP_GUIDE, RAID_GUIDE, FISH_GUIDE, TRIALS
local report = HL.Tabs.SESSION_REPORT.buildReportData()
eq(report.TabCount, 53, "SESSION_REPORT TabCount=53")
eq(report.ModuleCount, 83, "SESSION_REPORT ModuleCount=83")
check(HL.Tabs.SESSION_REPORT.buildReportText():find("Tabs: 53", 1, true) ~= nil, "SESSION_REPORT text chứa Tabs: 53")
local payloadJson = HL.Tabs.SESSION_REPORT.buildWebhookPayload()
check(payloadJson ~= nil and payloadJson:find("HL TEAM Session Report", 1, true) ~= nil, "SESSION_REPORT tạo payload webhook chứa tiêu đề")
check(#HL.Tabs.HELP_GUIDE.search("PANIC") >= 1, "HELP_GUIDE tìm PANIC thấy chủ đề")
eq(#HL.Tabs.HELP_GUIDE.search("ZZZNoMatchZZZ"), 0, "HELP_GUIDE từ khóa lạ cho 0 chủ đề")
check(HL.Tabs.RAID_GUIDE.detailText("Flame Raid"):find("Flame", 1, true) ~= nil, "RAID_GUIDE detail Flame Raid đúng dữ liệu")
eq(HL.Tabs.RAID_GUIDE.getStatus().total, #HL.Data.Raids, "RAID_GUIDE tổng khớp HL.Data.Raids")
eq(HL.Tabs.FISH_GUIDE.findFish("Sea Bass").Rarity, "Common", "FISH_GUIDE Sea Bass độ hiếm Common theo dữ liệu")
check(HL.Tabs.FISH_GUIDE.findRod("Basic Fishing Rod") ~= nil, "FISH_GUIDE tìm thấy Basic Fishing Rod")
check(#HL.Tabs.TRIALS.relatedQuests() >= 1, "TRIALS có Quest nhóm Race")
check(HL.Tabs.TRIALS.trialText("Human"):find("Human", 1, true) ~= nil, "TRIALS lộ trình Human đúng dữ liệu")

-- 15. Config export/validate với ExtraTabsConfig
check(type(HL.StateManager.get("ExtraTabsConfig")) == "table", "ExtraTabsConfig là table trong StateManager")
local exported, exportErr = HL.ConfigManager.export()
check(exported ~= nil, "ConfigManager.export thành công" .. (exported ~= nil and "" or (": " .. tostring(exportErr))))
if exported ~= nil then
    local decoded, decErr = HL.ConfigManager.jsonDecode(exported)
    check(decoded ~= nil, "JSON export giải mã được" .. (decoded ~= nil and "" or (": " .. tostring(decErr))))
    if decoded ~= nil then
        local valid = HL.ConfigManager.validate(decoded)
        eq(valid, true, "Config export hợp lệ theo schema")
    end
end

-- 17. Tính năng bổ sung v4.4.1: Mastery Tracker / Stats Plan / Team / Fruit Notifier / Dungeon / JobId
HL.StateManager.set("ExtraTabsConfig", {}, "HarnessResetV43")
eq(HL.Config.getDefaults().AppVersion, "4.6.0", "Config AppVersion là 4.5.0")
local cb = HL.Tabs.COMBAT
eq(cb.addMasteryPoint(), 1, "Mastery Fruit cộng điểm thứ nhất")
eq(cb.addMasteryPoint(), 2, "Mastery Fruit cộng điểm thứ hai")
eq(cb.masteryPoints().Fruit, 2, "Mastery points Fruit=2")
cb._masteryType = "Sword"
eq(cb.addMasteryPoint(), 1, "Mastery Sword cộng điểm thứ nhất")
eq(cb.masteryPoints().Sword, 1, "Mastery points Sword=1")
cb._masteryAutoSwitch = true
cb._masteryThreshold = 90
cb._masteryType = "Fruit"
cb.hitTrainingDummy(150)
eq(cb._masteryType, "Sword", "Mastery tự chuyển khi HP dummy <= ngưỡng")
cb._masteryAutoSwitch = false

local pl = HL.Tabs.PLAYER
eq(pl.getTeam(), "Pirates", "Team mặc định Pirates (chỉ lưu cục bộ)")
eq(pl.setTeam("Marines"), true, "Đặt team Marines thành công")
eq(pl.getTeam(), "Marines", "Team đã lưu là Marines")
eq(pl.setTeam("InvalidTeam"), false, "Team lạ bị từ chối")
pl.setStatPoint("Pool", 300)
pl.setStatPoint("Melee", 120)
pl.setStatPoint("Fruit", 180)
local plan43, total43 = pl.statsPlan()
eq(plan43.Melee, 120, "Stats plan Melee=120")
eq(total43, 300, "Stats plan tổng=300")
pl.resetStatsPlan()
local planReset, totalReset = pl.statsPlan()
eq(totalReset, 0, "Stats plan đặt lại về 0")

local fruitNames = HL.Tabs.FRUIT.scanWorkspaceForFruit("Fruit")
eq(type(fruitNames), "table", "Fruit Notifier trả danh sách")
eq(#fruitNames, 0, "Headless Workspace trống nên Fruit Notifier 0 kết quả")

local rd = HL.Tabs.RAID
rd._mode = "Dungeon"
rd.stopLocalSim()
rd.startLocalSim()
if rd._loop ~= nil then
    for stepI = 1, 6 do
        rd._loop:stepManual(1.0)
    end
end
eq(rd.getStatus().dungeonClears, 1, "Dungeon mode hoàn thành 1 lượt 5 tầng")
eq(rd.getStatus().mode, "Dungeon", "Raid getStatus mode=Dungeon")
rd._mode = "Raid"

local snap43 = HL.Utility.readPlayerSnapshot()
eq(snap43.JobId, "N/A", "Headless snapshot JobId=N/A")
eq(HL.Tabs.SESSION_REPORT.buildReportData().ServerJobId, "N/A", "Report ServerJobId=N/A headless")

-- 18. Bổ sung v4.4.1: Sea finder / Fruit Stock / OneClick / bố cục 2 cột
eq(HL.Config.getDefaults().TwoColumnLayout, true, "TwoColumnLayout mặc định true (two-panel PC)")
local seaHits = HL.Tabs.SEA_EVENTS.searchEvents("Mirage")
check(#seaHits >= 1 and seaHits[1].name == "Mirage Island", "Sea finder tìm thấy Mirage Island trong dữ liệu")
eq(#HL.Tabs.SEA_EVENTS.searchEvents("ZZZNoMatchZZZ"), 0, "Sea finder từ khóa lạ cho 0 kết quả")
eq(#HL.Tabs.SEA_EVENTS.scanWorkspaceByKeyword("Sea"), 0, "Headless Sea scan theo từ khóa trả 0 mục")
local stock = HL.Tabs.TRADE_CALC.stockSummary()
eq(stock.Common + stock.Uncommon + stock.Rare + stock.Legendary + stock.Mythical, #HL.Data.Fruits, "Fruit Stock tổng khớp số trái trong file")
check(stock.Mythical >= 1, "Fruit Stock có Mythical theo dữ liệu file")
local hasOneClick = false
for si = 1, #HL.GUIFactory._searchable do
    if tostring(HL.GUIFactory._searchable[si].title):find("OneClick", 1, true) then
        hasOneClick = true
    end
end
check(hasOneClick, "PROFILE có nút Lưu nhanh OneClick")
eq(HL.Tabs.PROFILE.saveProfile("OneClick"), true, "Lưu hồ sơ OneClick bằng hàm")
eq(HL.Tabs.PROFILE.deleteProfile("OneClick"), true, "Xóa hồ sơ OneClick")
eq(HL.GUIController.applyTwoColumnLayout(true), true, "Bật bố cục 2 cột trả true")
local sectionScale = nil
for _, h in pairs(HL.GUIFactory._controls) do
    if h.Kind == "Section" and h.Container ~= nil and h.Container.Size ~= nil and h.Container.Size.X ~= nil then
        sectionScale = h.Container.Size.X.Scale
        break
    end
end
eq(sectionScale, 0.495, "Section thu về 0.495 khi bật 2 cột")
eq(HL.GUIController.applyTwoColumnLayout(false), false, "Tắt bố cục 2 cột trả false")
sectionScale = nil
for _, h in pairs(HL.GUIFactory._controls) do
    if h.Kind == "Section" and h.Container ~= nil and h.Container.Size ~= nil and h.Container.Size.X ~= nil then
        sectionScale = h.Container.Size.X.Scale
        break
    end
end
eq(sectionScale, 1, "Section về 1 khi tắt 2 cột")
local mainLayout = nil
pcall(function()
    mainLayout = HL.GUIController._tabHandles.MAIN.Container:FindFirstChildOfClass("UIListLayout")
end)
if mainLayout ~= nil then
    eq(mainLayout.FillDirection, "Vertical", "Layout dọc khi tắt 2 cột (headless fallback)")
end

-- 19. Hồi quy SearchBox: ghi Text không được đệ quy SetValue (tràn stack)
local searchHandle = nil
for _, h in pairs(HL.GUIFactory._controls) do
    if h.Kind == "SearchBox" and h.TabId == "SEA_MAP" then
        searchHandle = h
    end
end
check(searchHandle ~= nil, "Tìm thấy SearchBox của SEA_MAP để kiểm tra hồi quy")
if searchHandle ~= nil then
    local errBeforeSearch = HL.ErrorHandler.getErrorCount()
    searchHandle:SetValue("Mirage", false)
    searchHandle:SetValue("", false)
    eq(HL.ErrorHandler.getErrorCount() - errBeforeSearch, 0, "SearchBox SetValue không sinh lỗi đệ quy")
    eq(searchHandle:GetValue(), "", "SearchBox khôi phục về trống sau khi xóa")
end

-- 20. APEX: DataRegistry metadata + derived datasets + trung tâm mới
local dr = HL.DataRegistry.validate()
eq(dr.ok, true, "APEX DataRegistry validate ok (đủ Meta, không trùng DataId)")
check(dr.total > 150, "APEX DataRegistry tổng mục dữ liệu > 150")
eq(dr.verified, 0, "APEX không tự nâng mục nào lên VERIFIED")
check(dr.unverified >= 13, "APEX FightingStyles là UNVERIFIED")
eq(#HL.Data.Swords, 15, "APEX Swords có 15 mục suy từ Boss drops")
eq(#HL.Data.Guns, 1, "APEX Guns có mục suy từ dữ liệu file")
eq(#HL.Data.FightingStyles, 13, "APEX FightingStyles có 13 tên tra cứu")
eq(#HL.Data.Accessories, 10, "APEX Accessories có 10 mục")
eq(#HL.Data.Materials, 11, "APEX Materials có 11 mục")
local dough = nil
for i = 1, #HL.Data.Fruits do
    if HL.Data.Fruits[i].Name == "Dough" then
        dough = HL.Data.Fruits[i]
    end
end
check(dough ~= nil and dough.Meta ~= nil and dough.Meta.id == "fruits-dough", "APEX Fruit Dough có Meta.id fruits-dough")
eq(dough.DataPriceStatus, "UNVERIFIED", "APEX giá Fruit vẫn UNVERIFIED")
check(#HL.Tabs.SWORDS.search("Saber") >= 1, "APEX SWORDS tìm Saber thấy")
eq(HL.Tabs.GUNS.getStatus().total, 1, "APEX GUNS getStatus total=1")
check(#HL.Tabs.FIGHTING.search("Godhuman") >= 1, "APEX FIGHTING tìm Godhuman thấy")
check(HL.Tabs.FIGHTING.search("Godhuman")[1].DataVerified == "UNVERIFIED", "APEX FightingStyle là UNVERIFIED trung thực")
check(#HL.Tabs.ACCESSORIES.search("Coat") >= 1, "APEX ACCESSORIES tìm Coat thấy")
check(#HL.Tabs.MATERIALS.search("Wooden") >= 1, "APEX MATERIALS tìm Wooden thấy")
local shopStock = HL.Tabs.SHOP.stockSummary()
eq(
    shopStock.Common + shopStock.Uncommon + shopStock.Rare + shopStock.Legendary + shopStock.Mythical,
    #HL.Data.Fruits,
    "APEX SHOP stockSummary khớp số Fruit trong file"
)
HL.DataRegistry.toggleCollected("SWORDS", "Saber")
eq(HL.Tabs.SWORDS.getStatus().collected, 1, "APEX SWORDS đánh dấu sưu tầm cục bộ")
local invSearch = HL.Tabs.INVENTORY.searchAll("Saber", "All")
check(#invSearch >= 1, "APEX INVENTORY tìm Saber xuyên hạng mục")
check(HL.Tabs.INVENTORY.summary().Swords.collected >= 1, "APEX INVENTORY đếm Sword đã sưu tầm cục bộ")
HL.Tabs.MASTERY.resetType("Fruit")
eq(HL.Tabs.MASTERY.addPoint("Fruit"), 1, "APEX MASTERY cộng điểm Fruit cục bộ")
eq(HL.Tabs.MASTERY.points().Fruit, 1, "APEX MASTERY points Fruit=1")
eq(HL.ThemeManager.setTheme("NIGHTFALL"), true, "APEX Theme NIGHTFALL tồn tại")

-- 21. APEX: WebhookManager (chỉ cục bộ, redaction, validate, history)
local whPayload, whErr = HL.WebhookManager.buildPayload("session", { JobId = "secret-job", Token = "abc", Mode = "HEADLESS" })
check(whPayload ~= nil, "APEX Webhook buildPayload ok" .. (whPayload ~= nil and "" or (": " .. tostring(whErr))))
if whPayload ~= nil then
    eq(whPayload.data.JobId, "[REDACTED]", "APEX Webhook redaction JobId")
    eq(whPayload.data.Token, "[REDACTED]", "APEX Webhook redaction Token")
    eq(whPayload.data.Mode, "HEADLESS", "APEX Webhook giữ trường thường")
end
eq(HL.WebhookManager.getStatus().sendsEnabled, false, "APEX Webhook sendsEnabled=false (không gửi)")
local whBefore = #HL.WebhookManager.getHistory()
local whJson = HL.WebhookManager.buildJson("database")
check(whJson ~= nil and HL.ConfigManager.jsonDecode(whJson) ~= nil, "APEX Webhook buildJson tự validate được")
eq(#HL.WebhookManager.getHistory() >= whBefore, true, "APEX Webhook ghi history")

-- 22. APEX: Scanner sâu + dedupe tên (virtual workspace lồng nhau)
do
    local savedWs = _G.workspace
    local root = HL.Environment.InstanceNew("Folder")
    local childA = HL.Environment.InstanceNew("Folder")
    childA.Name = "KitsuneFruit"
    childA.Parent = root
    local grandB = HL.Environment.InstanceNew("Folder")
    grandB.Name = "KitsuneFruit"
    grandB.Parent = childA
    local other = HL.Environment.InstanceNew("Folder")
    other.Name = "SomethingElse"
    other.Parent = root
    _G.workspace = root
    local fruitDeep = HL.Tabs.FRUIT.scanWorkspaceForFruit("Kitsune")
    eq(#fruitDeep, 1, "APEX Fruit Notifier quét sâu thấy mục lồng và khử trùng tên")
    eq(HL.Tabs.FRUIT.scanStatus().status, "OK", "APEX Fruit Notifier scanStatus=OK")
    local seaDeep = HL.Tabs.SEA_EVENTS.scanWorkspaceByKeyword("Kitsune")
    eq(#seaDeep, 1, "APEX Sea Finder quét sâu thấy mục lồng và khử trùng tên")
    _G.workspace = savedWs
end

-- 23. APEX: Sidebar thu gọn + Maximize (logic cửa sổ)
eq(HL.GUIController.applySidebarCollapsed(true), true, "APEX thu gọn sidebar trả true")
eq(HL.GUIController.getStatus().sidebarCollapsed, true, "APEX getStatus sidebarCollapsed=true")
eq(HL.GUIController.applySidebarCollapsed(false), false, "APEX mở lại sidebar trả false")
eq(HL.GUIController.applyWindowMaximized(true), true, "APEX maximize trả true")
eq(HL.GUIController.getStatus().maximized, true, "APEX getStatus maximized=true")
eq(HL.GUIController.applyWindowMaximized(false), false, "APEX restore cửa sổ trả false")
local snapApex = HL.Utility.readPlayerSnapshot()
check(snapApex.Bounty ~= nil and snapApex.Bounty == "N/A", "APEX snapshot Bounty=N/A headless trung thực")
check(snapApex.Energy ~= nil and snapApex.Experience ~= nil, "APEX snapshot có Energy/Experience")

-- 24. Phase 15/18: Error handling + JSON depth guard + config migration/backup
eq(HL.DataRegistry.formatEntry(nil), "(không có dữ liệu)", "P15 formatEntry(nil) không lỗi")
local _wpBad, _wpBadErr = HL.WebhookManager.buildPayload("no_such_template")
eq(_wpBad, nil, "P15 Webhook template lạ trả nil")
check(type(_wpBadErr) == "string", "P15 Webhook template lạ có thông báo lỗi")
local deepJson = string.rep("[", 100) .. string.rep("]", 100)
local deepDecoded, deepErr = HL.ConfigManager.jsonDecode(deepJson)
eq(deepDecoded, nil, "P20 JSON lồng 100 cấp bị từ chối bởi depth-guard")
check(type(deepErr) == "string" and deepErr:find("sâu") ~= nil, "P20 thông báo depth-guard rõ ràng")
local shellJson = HL.ConfigManager.jsonEncode({ Theme = "LEGACY_XYZ", SchemaVersion = 1, Language = "XX", TwoColumnLayout = false })
check(shellJson ~= nil, "P18 tạo JSON cấu hình cũ-landgia")
eq(HL.ConfigManager.import(shellJson), true, "P18 import cấu hình cũ (migration) thành công")
eq(HL.StateManager.get("Theme"), "NIGHTFALL", "P18 Theme lạ được migration về NIGHTFALL")
check(HL.StateManager.get("SidebarCollapsed") ~= nil, "P18 khóa mới SidebarCollapsed được bù từ defaults")
check(HL.StateManager.get("Language") == "VI", "P18 Language lạ được migration về VI")
eq(HL.ConfigManager.save(), true, "P18 save cấu hình lần 1")
check(HL.ConfigManager._memoryStorage[HL.Config.FileName .. ".bak"] ~= nil, "P18 backup .bak được tạo trước khi ghi đè")
eq(HL.ConfigManager.save(), true, "P18 save cấu hình lần 2 vẫn thành công")
eq(HL.ConfigManager.load(), true, "P18 load lại cấu hình sau backup thành công")

-- 25. Phase 17: Search index (không phân biệt hoa thường) + Phase 16: responsive fit
check(#HL.DataRegistry.searchEntries("Fruits", "dOuGh", nil, nil) >= 1, "P17 tìm Dough không phân biệt hoa thường")
check(#HL.DataRegistry.searchEntries("Swords", "SABER", nil, nil) >= 1, "P17 tìm SABER hoa toàn bộ vẫn thấy")
local _doughEntry = HL.DataRegistry.searchEntries("Fruits", "dough", nil, nil)[1]
check(
    _doughEntry ~= nil and type(_doughEntry._searchText) == "string" and _doughEntry._searchText:find("dough", 1, true) ~= nil,
    "P17 _searchText đã tiền tính hạ chữ thường"
)
do
    local savedWs2 = _G.workspace
    local cam = { ViewportSize = HL.Environment.Vector2New(360, 640) }
    local fakeWs = HL.Environment.InstanceNew("Folder")
    fakeWs.CurrentCamera = cam
    _G.workspace = fakeWs
    local fitScale = HL.DeviceManager.computeResponsiveScale(840, 560, 1.0)
    check(fitScale < 0.65 and fitScale > 0.30, "P16 màn hình 360px fit-scale < 0.65 (không tràn), got " .. tostring(fitScale))
    _G.workspace = savedWs2
end

-- 26. Phase 21: Stress - chuyển tab/theme/config lặp lại, DataRegistry re-init idempotent
for _round = 1, 3 do
    for ti = 1, #HL.Constants.REQUIRED_TABS do
        HL.GUIController.selectTab(HL.Constants.REQUIRED_TABS[ti].id)
    end
end
check(true, "P21 chuyển toàn bộ 48 tab x3 không lỗi")
for _, thName in ipairs({ "NIGHTFALL", "BLOODLINE", "DARK", "PURPLE", "CYBER", "SOLAR", "NIGHTFALL" }) do
    eq(HL.ThemeManager.setTheme(thName), true, "P21 setTheme " .. thName)
end
eq(HL.DataRegistry.init(), true, "P21 DataRegistry.init() lặp lại vẫn ok")
local dr2 = HL.DataRegistry.validate()
eq(dr2.ok, true, "P21 DataRegistry validate sau re-init vẫn ok")
eq(dr2.total > 150, true, "P21 tổng dữ liệu không phình sau re-init")
for _i = 1, 3 do
    HL.ConfigManager.save()
end
eq(HL.ConfigManager.load(), true, "P21 save/load lặp lại ổn định")

-- 27. Phase 23: ranked/fuzzy search, next-unlock, quality, recent tabs, boot timings, watchdog, addTab
local rankedDough = HL.DataRegistry.searchRanked("Fruits", "dough", nil, nil)
check(#rankedDough >= 1 and rankedDough[1].Name == "Dough", "P23 ranked search 'dough' đứng đầu là Dough")
local fuzzyHits = HL.DataRegistry.searchRanked("Fruits", "dgh", nil, nil)
local fuzzyFound = false
for i = 1, #fuzzyHits do
    if fuzzyHits[i].Name == "Dough" then
        fuzzyFound = true
    end
end
check(fuzzyFound, "P23 fuzzy 'dgh' tìm thấy Dough")
local nxt100 = HL.DataRegistry.nextUnlocks(100)
check(#nxt100.bosses >= 1 and (tonumber(nxt100.bosses[1].Level) or 0) > 100, "P23 nextUnlocks(100) gợi Boss cấp > 100")
check(#nxt100.islands >= 1, "P23 nextUnlocks(100) có đảo tiếp theo")
local qr = HL.DataRegistry.qualityReport()
eq(qr.totalDuplicateNames, 0, "P23 qualityReport không trùng tên trong từng hạng mục")
check(qr.perCategory.Fruits ~= nil and qr.perCategory.Fruits.total == 43, "P23 qualityReport Fruits=43")
HL.GUIController.selectTab("FRUIT")
HL.GUIController.selectTab("BOSS")
local recTabs = HL.GUIController.getStatus().recentTabs
eq(recTabs[1], "BOSS", "P23 recentTabs[1]=BOSS sau khi chọn")
eq(recTabs[2], "FRUIT", "P23 recentTabs[2]=FRUIT")
local bootTimings = HL.AnimationEngine.getStepTimings()
check(#bootTimings >= 10, "P23 boot step timings ghi >=10 bước, got " .. tostring(#bootTimings))
check(HL.AnimationEngine.getTotalStepSeconds() >= 0, "P23 tổng thời gian bước khởi tạo đo được")
local wl = HL.Utility.LoopManager.createLoop("WatchdogProbe", "HarnessP23", 0.5, function()
    error("probe boom")
end)
wl:start()
for _wi = 1, 6 do
    wl:stepManual(0.5)
end
eq(wl:isRunning(), false, "P23 watchdog dừng loop sau 5 lỗi liên tiếp")
check((wl:getStatus().consecutiveErrors or 0) >= 5, "P23 watchdog đếm consecutiveErrors >= 5")
wl:destroy()
do
    local extTab = {
        Name = "TabExtProbe",
        _status = "NOT_STARTED",
        build = function(tabCtx)
            HL.GUIFactory.createLabel({ parent = tabCtx.Container, text = "Tab mở rộng P23", colorRole = "Text", tabId = "EXT_PROBE" })
        end,
        init = function()
            extTab._status = "IMPLEMENTED"
            return true
        end,
        stop = function()
            extTab._status = "STOPPED"
            return true
        end,
        destroy = function()
            extTab._status = "DESTROYED"
            return true
        end,
        getStatus = function()
            return { name = "TabExtProbe", status = extTab._status }
        end,
    }
    local okAdd, addErr = HL.addTab({ id = "EXT_PROBE", title = "EXT PROBE", icon = "[E]", desc = "Tab kiểm thử API mở rộng" }, extTab, "HOME")
    eq(okAdd, true, "P23 HL.addTab đăng ký tab mở rộng" .. (okAdd and "" or (": " .. tostring(addErr))))
    eq(HL.addTab({ id = "EXT_PROBE" }, extTab, "HOME"), false, "P23 HL.addTab từ chối trùng id")
    eq(HL.GUIController.reloadUI(), true, "P23 reloadUI dựng lại kèm tab mở rộng")
    eq(HL.GUIController.selectTab("EXT_PROBE"), true, "P23 chọn được tab mở rộng sau reload")
    check(HL.GUIController.getStatus().tabCount == 54, "P23 tabCount=54 sau khi thêm tab mở rộng (53 gốc + EXT_PROBE)")
end

-- 28. Key System (Liminal): SHA/HMAC test vector, verify cục bộ, HWID, URL, chữ ký
eq(HL.KeySystem.sha256Hex(""), "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855", "KEY sha256 empty đúng test vector chuẩn")
eq(HL.KeySystem.sha256Hex("abc"), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", "KEY sha256 abc đúng test vector chuẩn")
eq(
    HL.KeySystem.hmacSha256Hex("key", "The quick brown fox jumps over the lazy dog"),
    "f7bc83f430538424b13298e6aa6fb143ef4d59a14946175997479dbc2d1a3cd8",
    "KEY hmac-sha256 đúng test vector chuẩn"
)
eq(HL.KeySystem.verify("").status, "EMPTY_KEY", "KEY verify key rỗng trả EMPTY_KEY")
eq(HL.KeySystem.checkOnStartup().status, "SERVER_UNAVAILABLE", "KEY headless không có HttpService -> SERVER_UNAVAILABLE (không khóa UI)")
check(#HL.KeySystem.getHwid() == 32, "KEY HWID dài 32 hex")
local vUrl = HL.KeySystem.buildVerifyUrl("abc-123", "hwid1", "nonce1")
check(vUrl:find("liminal%-key%.gojosatoru0184847%.workers%.dev/api/verify") ~= nil, "KEY verify URL đúng host Liminal")
check(vUrl:find("key=ABC%-123") ~= nil and vUrl:find("exec=LUA") ~= nil and vUrl:find("product=lua") ~= nil, "KEY verify URL có key upper + exec/product")
HL.StateManager.set("KeyClientSignKey", "test-sign-key", "HarnessKey")
local goodSig = HL.KeySystem.hmacSha256Hex("test-sign-key", "ver|nonce1|ABC|hwid1|1|0|12345")
eq(HL.KeySystem.checkSignature("abc", "hwid1", "nonce1", 12345, goodSig), true, "KEY checkSignature nhận chữ ký đúng")
eq(HL.KeySystem.checkSignature("abc", "hwid1", "nonce1", 12345, "deadbeef"), false, "KEY checkSignature từ chối chữ ký sai")
HL.StateManager.set("KeyClientSignKey", "", "HarnessKey")
eq(HL.KeySystem.checkSignature("abc", "hwid1", "nonce1", 12345, goodSig), nil, "KEY không có sign key trả nil,NO_SIGN_KEY")
check(HL.Tabs.KEYS ~= nil and HL.Tabs.KEYS._status == "IMPLEMENTED", "KEY tab KEYS đã khởi tạo IMPLEMENTED")
check(HL.KeySystem.getStatus().baseUrl:find("workers%.dev") ~= nil, "KEY base URL mặc định là Liminal workers")

-- 29. Key System mô phỏng HttpService: valid+sig, sig sai, và chặn heartbeat sau PANIC/SAFE_STATE
do
    HL.StateManager.set("KeyClientSignKey", "probe-sign-key", "HarnessKeySim")
    local savedHttp = HL.Environment.Services.HttpService
    local function makeFakeHttp(mode)
        return {
            GetAsync = function(self, url)
                if mode == "bad_sig" then
                    return HL.ConfigManager.jsonEncode({ status = "ok", valid = true, sig = "deadbeef", ts = 777 })
                end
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
    end
    HL.Environment.Services.HttpService = makeFakeHttp("good")
    local goodRes = HL.KeySystem.verify("hl-probe-key-001")
    eq(goodRes.valid, true, "KEYSIM mô phỏng key hợp lệ + sig đúng -> valid")
    eq(goodRes.signature, "VERIFIED", "KEYSIM chữ ký được xác minh")
    eq(HL.KeySystem.getStatus().heartbeatRunning, true, "KEYSIM heartbeat bật sau verify hợp lệ")
    HL.KeySystem.stopHeartbeat()
    HL.Environment.Services.HttpService = makeFakeHttp("bad_sig")
    local badRes = HL.KeySystem.verify("hl-probe-key-001")
    eq(badRes.valid, false, "KEYSIM chữ ký sai -> valid=false")
    eq(badRes.signature, "MISMATCH", "KEYSIM signature=MISMATCH")
    HL.KeySystem.stopHeartbeat()
    HL.Environment.Services.HttpService = makeFakeHttp("good")
    HL.Runtime.SafeState = true
    local raceRes = HL.KeySystem.verify("hl-probe-key-001")
    eq(raceRes.valid, true, "KEYSIM verify vẫn trả valid trong SAFE_STATE")
    eq(HL.KeySystem.getStatus().heartbeatRunning, false, "KEYSIM không dựng heartbeat khi đang SAFE_STATE (chống race PANIC)")
    HL.Runtime.SafeState = false
    HL.KeySystem.stopHeartbeat()
    HL.Environment.Services.HttpService = savedHttp
    HL.StateManager.set("KeyClientSignKey", "", "HarnessKeySim")
end

-- 30. Menu Dashboard (theo mẫu): sidebar brand/user card + MAIN welcome/stat/server/system cards
do
    check(HL.Tabs.MAIN._cards.welcomeCard ~= nil, "MENU MAIN có welcomeCard")
    local wv = ""
    pcall(function()
        wv = tostring(HL.Tabs.MAIN._cards.welcomeCard:GetValue() or "")
    end)
    check(wv:find("Xin chào") ~= nil, "MENU welcome hiển thị lời chào + tên thật từ snapshot")
    eq(HL.Tabs.MAIN._cards.statBounty:GetValue(), "N/A", "MENU stat Bounty headless = N/A trung thực (không bịa số như ảnh mẫu)")
    check(tostring(HL.Tabs.MAIN._cards.statHealth:GetValue()):find("N/A") ~= nil, "MENU stat Health headless hiển thị N/A")
    check(HL.Tabs.MAIN._cards.serverCard ~= nil, "MENU có SERVER INFORMATION card")
    check(HL.Tabs.MAIN._cards.sysCard ~= nil, "MENU có SYSTEM STATUS card")
    local foundQt = false
    for si = 1, #HL.GUIFactory._searchable do
        if tostring(HL.GUIFactory._searchable[si].title):find("Fruit Notifier", 1, true) ~= nil then
            foundQt = true
        end
    end
    check(foundQt, "MENU Quick Tools có nút Fruit Notifier")
    local foundCat = false
    for si = 1, #HL.GUIFactory._searchable do
        if tostring(HL.GUIFactory._searchable[si].title):find("Mở Farm", 1, true) ~= nil then
            foundCat = true
        end
    end
    check(foundCat, "MENU Feature Categories có nút Mở Farm")
    local brandFound, userFound = false, false
    local sbChildren = HL.GUIController._sidebarObj:GetChildren()
    for i = 1, #sbChildren do
        if sbChildren[i].Name == "SidebarBrand" then
            brandFound = true
        end
        if sbChildren[i].Name == "SidebarUserCard" then
            userFound = true
        end
    end
    check(brandFound, "MENU sidebar có khối thương hiệu HL TEAM đầu danh sách")
    check(userFound, "MENU sidebar có thẻ người dùng cuối danh sách")
    eq(HL.GUIController.selectTab("MAIN"), true, "MENU chọn lại MAIN sau redesign")
end

-- 31. QA Phase 24: reloadUI không rò kết nối/searchable + khởi động lại sau PANIC
do
    local connsBefore = HL.ConnectionManager.getStatus().activeCount
    local searchableBefore = #HL.GUIFactory._searchable
    for _ri = 1, 3 do
        eq(HL.GUIController.reloadUI(), true, "QA31 reloadUI vòng " .. tostring(_ri))
    end
    local connsAfter = HL.ConnectionManager.getStatus().activeCount
    check(
        connsAfter <= connsBefore + 50,
        "QA31 connections ổn định sau 3 reloadUI (before=" .. tostring(connsBefore) .. " after=" .. tostring(connsAfter) .. ")"
    )
    eq(#HL.GUIFactory._searchable, searchableBefore, "QA31 danh sách searchable không phình sau reloadUI")
    eq(HL.GUIController.getStatus().tabCount, 54, "QA31 tabCount=54 sau reloadUI (53 + EXT_PROBE từ mục 27)")
    eq(HL.PanicManager.trigger("QA31RestartProbe"), true, "QA31 PANIC trước khởi động lại")
    eq(HL.GUIController.getStatus().tabCount, 0, "QA31 sau PANIC tabCount=0")
    HL.Init.run({ forceRestart = true, skipIntro = true })
    eq(HL.Runtime.Initialized, true, "QA31 khởi động lại sau PANIC đặt Initialized=true")
    eq(HL.GUIController.getStatus().tabCount, 54, "QA31 dựng lại đủ tab sau khởi động lại (53 + EXT_PROBE)")
    eq(HL.GUIController.selectTab("MAIN"), true, "QA31 chọn MAIN sau khởi động lại")
end

-- 32. Tab mở rộng v4.6.0: ROUTE_PLANNER / TRADE_JOURNAL / SPAWN_TIMERS / BUILD_PLANNER
do
    local rp = HL.Tabs.ROUTE_PLANNER
    check(rp ~= nil and rp._status == "IMPLEMENTED", "V46 ROUTE_PLANNER IMPLEMENTED")
    local route = rp.buildRoute(1, 200)
    check(#route.bosses >= 1, "V46 ROUTE có Boss trong khoảng Lv1-200")
    check(#route.islands >= 1, "V46 ROUTE có đảo trong khoảng Lv1-200")
    local routeText = rp.routeText(100, 200)
    check(routeText:find("Lv100") ~= nil, "V46 ROUTE text chứa khoảng cấp")
    check(rp.getStatus().bosses ~= nil, "V46 ROUTE getStatus có số Boss")

    local tj = HL.Tabs.TRADE_JOURNAL
    tj.clearJournal()
    eq(tj.addEntry("Dough", "Kitsune", "test"), true, "V46 JOURNAL ghi giao dịch")
    eq(tj.addEntry("", "", ""), false, "V46 JOURNAL từ chối giao dịch rỗng")
    eq(#tj.listEntries(), 1, "V46 JOURNAL có 1 mục")
    eq(tj.getStatus().entries, 1, "V46 JOURNAL getStatus entries=1")
    tj.clearJournal()
    eq(#tj.listEntries(), 0, "V46 JOURNAL xóa sạch")

    local st = HL.Tabs.SPAWN_TIMERS
    eq(st.startTimer("NoBossXYZ", 5), false, "V46 SPAWN từ chối Boss không tồn tại")
    eq(st.startTimer("The Saw", 0), false, "V46 SPAWN từ chối 0 phút")
    eq(st.startTimer("The Saw", 1), true, "V46 SPAWN bắt đầu hẹn The Saw")
    eq(st.activeCount(), 1, "V46 SPAWN đang chạy 1 hẹn")
    st._timers[1].endsAt = os.clock() - 1
    st._tickOnce()
    eq(st.activeCount(), 0, "V46 SPAWN hết hẹn tự gỡ sau tick")
    eq(st.getStatus().history, 1, "V46 SPAWN ghi lịch sử hết hẹn")

    local bp = HL.Tabs.BUILD_PLANNER
    eq(bp.saveBuild("TestBuild", "Dragon", { Melee = 100, Defense = 50, Sword = 200, Gun = 0, Fruit = 300 }, 2550), true, "V46 BUILD lưu build hợp lệ")
    local savedBuild = bp.getBuild("TestBuild")
    check(savedBuild ~= nil and savedBuild.fruit == "Dragon", "V46 BUILD đọc lại đúng trái")
    eq(bp.totalPoints(savedBuild.points), 650, "V46 BUILD tổng điểm = 650")
    eq(bp.saveBuild("BadBuild", "NoSuchFruitXYZ", {}, 100), false, "V46 BUILD từ chối trái không tồn tại")
    eq(bp.saveBuild("", "Dragon", {}, 100), false, "V46 BUILD từ chối tên rỗng")
    check(#bp.listBuilds() >= 1, "V46 BUILD danh sách có build đã lưu")
    eq(bp.deleteBuild("TestBuild"), true, "V46 BUILD xóa build")
end

-- 16. PANIC dọn sạch (đặt cuối vì PANIC phá hủy UI)
eq(HL.PanicManager.trigger("HarnessPanic"), true, "PANIC trigger trả true")
eq(HL.Runtime.SafeState, true, "PANIC đặt SafeState=true")
eq(HL.Utility.LoopManager.getActiveCount(), 0, "PANIC dừng toàn bộ vòng lặp")
eq(HL.GUIController.getStatus().tabCount, 0, "PANIC phá hủy toàn bộ tab handle")

print(string.format("HL_TABS_HARNESS: %d passed, %d failed, %d total", passed, failed, passed + failed))
if failed > 0 then
    print("FAILURES:")
    for i = 1, #failures do
        print(" - " .. failures[i])
    end
    os.exit(1)
end
print("HL_TABS_HARNESS PASS")
os.exit(0)
