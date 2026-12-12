# HL TEAM GROW A GARDEN HUB — v1.2.0 (GARDEN NIGHTFALL + Liminal Key)

**Nhà phát triển:** HL TEAM · **Chủ sở hữu:** HOÀNG LÂM  
**Sản phẩm:** [HL_TEAM_GROW_A_GARDEN_HUB.lua](HL_TEAM_GROW_A_GARDEN_HUB.lua) — 42 module, 14 tab, tương thích Lua 5.1/LuaJIT/Lua 5.4/Luau.

> Companion UI cho Grow a Garden: dashboard đọc số thật từ phiên khi game cung cấp, database tra cứu cây/pet/sự kiện, lập kế hoạch vườn bằng giá **bạn tự nhập**, theo dõi sưu tầm cục bộ. Không tự động hoá gameplay, không can thiệp game bên thứ ba.

## Tab

| Tab | Chức năng thật |
|---|---|
| MAIN | Welcome + tên/level/money/health từ snapshot (thiếu thì `N/A`), SERVER/SYSTEM status đo thật, Quick Tools điều hướng |
| CROPS | 28 cây: tìm kiếm, lọc Tier, xếp hạng liên quan + fuzzy, chi tiết, đánh dấu sưu tầm |
| GARDEN PLANNER | 8 ô vườn: chọn cây từng ô, nhập giá tùy ý (`Carrot=100,...`), ước tính tổng chỉ trên cây đã nhập giá |
| INVENTORY | Đếm cây/pet đã sưu tầm cục bộ + tìm xuyên hạng mục |
| PETS | 16 pet: tra cứu + sưu tầm như Crops |
| EVENTS & GUIDE | Checklist 8 sự kiện theo dõi bằng toggle lưu cục bộ |
| MUTATIONS | Tra cứu mutation tham khảo (Rainbow, Gold, Wet...) + ghi nhận đã gặp cục bộ |
| SHOP | Danh mục hạt giống Seed Shop tham khảo, lọc theo Tier |
| CODES | Quản lý code quà tặng của bạn: thêm/xóa/sao chép/đánh dấu đã nhập (lưu cục bộ) |
| DAILY | Checklist việc vườn hàng ngày 8 mục, đặt lại mỗi ngày |
| PRICEBOOK | Sổ giá do bạn tự nhập + Calculator số lượng x đơn giá; Planner tự dùng sổ giá khi chưa nhập giá riêng |
| KEYS | Xác thực key HL TEAM qua Liminal Server (`/api/verify`), HWID cá nhân, heartbeat 25s, HMAC-SHA256 thuần Lua |
| SETTINGS | 3 theme (GARDEN mặc định), UI scale, giảm chuyển động, phím tắt, config save/load/export/import/reset (có backup `.bak` + migration) |
| DEBUG | Nhật ký, chẩn đoán JSON sao chép được, Reload UI, PANIC |

## Dữ liệu — trung thực

Toàn bộ 70 mục dữ liệu (nây/cây/pet/event/mutation/seed shop) gắn `UNVERIFIED` (tên/hạng là tra cứu tham khảo): **giá bán, thời gian lớn, hiệu ứng mutation là DATA NOT VERIFIED** trừ giá bạn tự nhập trong Planner. Không bịa số cho đẹp. Xem `DataRegistry.validate()` trong DEBUG/harness.

**SHA-256 source:** `548bede304624d422f8f4dc31e74b04db704c08a9f8ef3783b232b05e7b220a2` (7,200 dòng sau StyLua format).

## Chạy & kiểm thử

- Roblox: nạp toàn bộ file vào `LocalScript` hợp lệ; tự chạy khi nạp thẳng, hoặc đặt `_G.__HL_NO_AUTORUN = true` trước khi nạp để gọi `HL.Init.run({ skipIntro = true })`.
- Headless: `lua5.1 test_gag_hub.lua` (cả `luajit`, `lua`) → **217/217 PASS**. Selene 0 errors/0 warnings, StyLua `--check` PASS, Luau CLI autorun exit 0.

## Giới hạn

Chưa kiểm thử trên Roblox Client/executor thật trong môi trường phát triển này (`Not Tested`); pixel/layout cần nhìn trên thiết bị thật. Database cần đối chiếu wiki Grow a Garden khi có điều kiện truy cập nguồn ổn định.


## Liminal Key System

Mở tab KEYS, nhập key do admin cấp rồi bấm Xác thực: script gọi `/api/verify` tới `liminal-key.gojosatoru0184847.workers.dev`, lưu key vào cấu hình cục bộ, bật heartbeat 25 giây khi hợp lệ. Không nhúng secret nào vào source.
