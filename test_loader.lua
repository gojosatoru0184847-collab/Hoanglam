_G.__HL_NO_AUTORUN = true
local HL = dofile("HL_TEAM_LOADER.lua")
local Loader = HL.Loader
local passed, failed = 0, 0
local function check(cond, msg)
    if cond then
        passed = passed + 1
    else
        failed = failed + 1
        print("FAIL: " .. msg)
    end
end
local function eq(a, b, msg)
    check(a == b, string.format("%s (expected %s, got %s)", msg, tostring(b), tostring(a)))
end

check(Loader ~= nil, "HL.Loader tồn tại")
eq(#Loader.GAMES, 14, "Danh sách đủ 14 mục (13 game + Universal Loader)")
eq(Loader.GAMES[1].name, "HoangLam Universal Loader", "Mục đầu là Universal Loader")
eq(Loader.GAMES[2].name, "Blox Fruits", "Mục hai là Blox Fruits")
eq(Loader.GAMES[7].name, "Grow a Garden", "Grow a Garden ở vị trí 7 sau Universal")
eq(Loader.detectGame(2753915549), "bloxfruits", "Nhận diện Blox Fruits qua PlaceId")
eq(Loader.detectGame(12688469516), "growagarden", "Nhận diện Grow a Garden qua PlaceId")
eq(Loader.detectGame(999999999), nil, "PlaceId lạ trả nil (chọn tay)")
eq(Loader.gameById("bloxfruits").status, "READY", "Blox Fruits READY")
eq(Loader.gameById("deadrails").status, "ROADMAP", "Dead Rails là ROADMAP (không nút giả)")
eq(Loader.gameById("growagarden2").status, "READY", "Grow a Garden 2 READY (đã phát hành, menu sạch riêng)")
eq(Loader.gameById("growagarden2").hubFile, "HL_TEAM_GROW_A_GARDEN_2_HUB.lua", "GAG2 trỏ đúng file hub riêng")

-- Mount GUI ảo: đủ 13 hàng
Loader.run(HL.Environment.InstanceNew("Folder"))
local gui = Loader._gui
check(gui ~= nil, "Loader GUI đã dựng")
local rowCount = 0
for _ in pairs(Loader._rows) do
    rowCount = rowCount + 1
end
eq(rowCount, 14, "GUI có đủ 14 hàng")
eq(Loader._selected, "bloxfruits", "Mặc định chọn Blox Fruits khi không nhận diện được")

-- Chọn tay game khác
eq(Loader.selectGame("growagarden"), true, "Chọn Grow a Garden")
eq(Loader._selected, "growagarden", "Đang chọn growagarden")
eq(Loader._rows.growagarden.Radio.Text, "●", "Radio của game đã chọn được điền")
eq(Loader._rows.bloxfruits.Radio.Text, "○", "Radio game khác ở trạng thái trống")
eq(Loader.selectGame("nope_game"), false, "Chọn game không tồn tại bị từ chối")

-- Nạp game chỉ có obf GitHub: không có HttpGet/readfile thì trả lệnh mẫu clipboard
Loader.selectGame("deadrails")
local okRoad, whyRoad, snippetRoad = Loader.loadSelected("")
eq(okRoad, false, "Chưa có HttpGet/file cục bộ thì chưa nạp trực tiếp được")
eq(whyRoad, "FALLBACK_SNIPPET", "Trả FALLBACK_SNIPPET để UI chép lệnh mẫu")
check(snippetRoad ~= nil and snippetRoad:find("dead_rails_obf%.lua") ~= nil, "Snippet trỏ đúng file dead_rails_obf.lua trên GitHub")
-- Nạp remote qua game:HttpGet giả lập (đúng URL raw GitHub của chủ repo)
do
    local savedGame = _G.game
    local capturedUrl = nil
    _G.__loader_remote_stub = 0
    _G.game = {
        HttpGet = function(self, url)
            capturedUrl = url
            return "_G.__loader_remote_stub = (_G.__loader_remote_stub or 0) + 1"
        end,
    }
    Loader.selectGame("fisch")
    local okRemote, whyRemote = Loader.loadSelected("")
    eq(okRemote, true, "Nạp Fisch qua HttpGet GitHub thành công" .. (okRemote and "" or (": " .. tostring(whyRemote))))
    eq(whyRemote, "loaded_remote", "Lý do loaded_remote")
    check(
        capturedUrl ~= nil and capturedUrl:find("raw%.githubusercontent%.com/gojosatoru0184847%-collab/Hoanglam/main/fisch_obf%.lua") ~= nil,
        "HttpGet đúng URL raw GitHub của chủ repo"
    )
    eq(_G.__loader_remote_stub, 1, "Chunk obf giả đã thực thi")
    _G.game = savedGame
    _G.__loader_remote_stub = nil
end

-- Nạp game READY bằng readfile/loadstring giả lập
local savedReadfile = _G.readfile
local savedLoadstring = _G.loadstring
_G.__loader_stub = 0
_G.readfile = function(path)
    if path == "HL_TEAM_GROW_A_GARDEN_HUB.lua" then
        return "_G.__loader_stub = (_G.__loader_stub or 0) + 1"
    end
    return nil
end
Loader.selectGame("growagarden")
local okLoad, whyLoad = Loader.loadSelected("")
eq(okLoad, true, "Nạp GAG qua readfile+loadstring thành công" .. (okLoad and "" or (": " .. tostring(whyLoad))))
eq(_G.__loader_stub, 1, "Chunk hub giả đã thực thi đúng 1 lần")
_G.readfile = nil
local okNoFile, whyNoFile = Loader.loadSelected("")
eq(okNoFile, false, "Thiếu readfile thì không nạp được")
eq(whyNoFile, "FALLBACK_SNIPPET", "Không readfile/HttpGet thì trả FALLBACK_SNIPPET để chép lệnh mẫu")
_G.readfile = savedReadfile
_G.loadstring = savedLoadstring
_G.__loader_stub = nil

-- Intro (v1.2.0): các bước kiểm tra thật + overlay đang tải
local introSteps = Loader.introSteps()
eq(#introSteps, 4, "INTRO có 4 bước kiểm tra thật")
for i = 1, #introSteps do
    local okStep = pcall(introSteps[i].fn)
    check(okStep, "INTRO bước " .. tostring(i) .. " chạy không lỗi: " .. tostring(introSteps[i].label))
end
eq(Loader._readyCount, 3, "INTRO đếm đúng 3 menu sạch READY (BF, GAG, GAG2)")
check(type(Loader._probeReadfile) == "boolean", "INTRO probe readfile là boolean")
eq(Loader.showLoading("Đang tải menu..."), true, "LOADING hiện overlay khi tải menu")
check(Loader._loadingGui ~= nil, "LOADING overlay tồn tại")
eq(Loader.hideLoading(), true, "LOADING ẩn overlay sau khi tải xong")
eq(Loader._loadingGui, nil, "LOADING overlay đã dọn sạch")

Loader.destroyGui()
eq(Loader._gui, nil, "Destroy GUI dọn sạch")

print(string.format("LOADER_HARNESS: %d passed, %d failed, %d total", passed, failed, passed + failed))
if failed > 0 then
    os.exit(1)
end
print("LOADER_HARNESS PASS")
os.exit(0)
