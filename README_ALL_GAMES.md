# HL TEAM — ALL GAMES LOADER (mỗi game một menu)

Chạy **một file duy nhất**:

```lua
loadstring(readfile("HL_TEAM_LOADER.lua"))()
```

Loader hiện danh sách game (đúng các game trong ảnh mẫu), tự nhận diện game hiện tại qua `PlaceId`, và nạp **menu riêng của game đó**:

| Game | Menu được nạp | Trạng thái |
|---|---|---|
| Blox Fruits (PlaceId 2753915549) | `HL_TEAM_BLOX_FRUITS_ULTIMATE.lua` — 49 tab | READY |
| Grow a Garden (PlaceId 12688469516) | `HL_TEAM_GROW_A_GARDEN_HUB.lua` — 14 tab | READY |
| Grow a Garden 2 (đã phát hành — xác minh qua nhiều kênh lớn; PlaceId cần kiểm chứng trên máy) | `HL_TEAM_GROW_A_GARDEN_2_HUB.lua` — 14 tab, dữ liệu kế thừa tham khảo từ GAG1 | READY |
| BF Kaitun, King Legacy, KL Kaitun, Fisch, Grow a Garden 2, Meme Sea, Arise Crossover, Dead Rails, 99 Nights in the Forest, Blue Lock: Rivals, Fix Lag Pro | Bản obf gốc trên GitHub của HL TEAM (`*_obf.lua` trong repo Hoanglam) tải qua HttpGet | REMOTE |
| HoangLam Universal Loader | `loader_obf.lua` trên GitHub — tự nhận game rồi nạp menu obf tương ứng | REMOTE |

## Intro khi mở Loader

Chạy Loader sẽ hiện intro HL TEAM LOADER với thanh tiến trình chạy theo các bước kiểm tra thật: nhận diện game qua PlaceId → dò khả năng đọc file cục bộ → dò HttpGet tới GitHub → đếm menu READY (hiện là 3: Blox Fruits, Grow a Garden, Grow a Garden 2). Bỏ qua được bằng nút BỎ QUA, có timeout bảo vệ 6 giây; headless/giảm chuyển động thì bỏ qua thẳng. Khi bấm TẢI MENU, Loader hiện overlay “Đang tải menu...” trong lúc nạp (kể cả lúc chờ HttpGet) rồi tự dọn.

## Cách dùng

1. Đặt 3 file (`HL_TEAM_LOADER.lua` + 2 file hub) cùng thư mục workspace của executor.
2. Vào game, chạy Loader. Game được nhận diện sẽ tự được chọn; game lạ thì bấm chọn tay trong danh sách.
3. Bấm **TẢI MENU <GAME>** — Loader thử lần lượt: (1) file hub sạch cùng workspace qua `readfile` (Blox Fruits/Grow a Garden), (2) bản obf trên GitHub qua `game:HttpGet` (mọi game trong danh sách), (3) chép lệnh mẫu `loadstring(game:HttpGet("..."))()` vào clipboard để dán tay.
4. Ô “Thư mục chứa file hub” để trống nếu file nằm ngay thư mục workspace; điền tiền tố thư mục nếu bạn để hub trong thư mục con.

## Kiểm thử

`lua5.1 test_loader.lua` → **43/43 PASS** (Loader, gồm intro + loading overlay) · GAG2 harness 217/217 PASS (nhận diện PlaceId, 13 hàng GUI, chọn radio, nạp READY bằng readfile giả lập, game ROADMAP trả lý do rõ ràng). Selene 0/0, StyLua PASS, Luau autorun exit 0.

Lưu ý: PlaceId Grow a Garden cần kiểm chứng trên thiết bị thật (sửa bảng `Loader.GAMES` trong source nếu khác); các game ROADMAP chưa có menu chạy cho tới khi có đợt phát triển riêng từng game.
