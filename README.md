# Hoàng Lâm Hub v21 — OBF-only

**Public repo chỉ chứa `*_obf.lua` + `README.md`. Không push plaintext source.**

## Chạy tất cả bằng 1 lệnh (Universal Loader)

Vào game rồi dán lệnh này vào executor. Loader tự nhận game theo PlaceId/GameId và tải đúng payload: Blox Fruits, King Legacy, Fisch, Grow a Garden, Meme Sea, Arise Crossover, Dead Rails, 99 Nights in the Forest, Blue Lock Rivals, Fix Lag.

```lua
-- Universal Loader (chạy cho mọi game ở trên)
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/loader_obf.lua"))()
```

## Lệnh chạy trực tiếp từng script

Mỗi game chỉ cần chạy 1 lệnh của game đó. Nếu raw.githubusercontent chậm, có thể thay domain bằng `https://cdn.jsdelivr.net/gh/gojosatoru0184847-collab/Hoanglam@main/`.

### Blox Fruits / King Legacy / Kaitun chính

```lua
-- Blox Fruits — Hub chính
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/hoanglam_obf.lua"))()
-- King Legacy
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/king_legacy_obf.lua"))()
-- King Legacy Kaitun
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/king_legacy_kaitun_obf.lua"))()
-- Kaitun Standalone (13-in-1)
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/kaitun_standalone_obf.lua"))()
```

### Kaitun 13 Editions

```lua
-- Kaitun Boss
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/kaitun_editions/kaitun_boss_obf.lua"))()
-- Kaitun Bounty
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/kaitun_editions/kaitun_bounty_obf.lua"))()
-- Kaitun Chest
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/kaitun_editions/kaitun_chest_obf.lua"))()
-- Kaitun Dojo
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/kaitun_editions/kaitun_dojo_obf.lua"))()
-- Kaitun Dungeon
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/kaitun_editions/kaitun_dungeon_obf.lua"))()
-- Kaitun Fish
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/kaitun_editions/kaitun_fish_obf.lua"))()
-- Kaitun Fruit
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/kaitun_editions/kaitun_fruit_obf.lua"))()
-- Kaitun Level
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/kaitun_editions/kaitun_level_obf.lua"))()
-- Kaitun Leviathan
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/kaitun_editions/kaitun_leviathan_obf.lua"))()
-- Kaitun Mastery
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/kaitun_editions/kaitun_mastery_obf.lua"))()
-- Kaitun Raid
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/kaitun_editions/kaitun_raid_obf.lua"))()
-- Kaitun Sea
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/kaitun_editions/kaitun_sea_obf.lua"))()
-- Kaitun V4
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/kaitun_editions/kaitun_v4_obf.lua"))()
```

### Game khác

```lua
-- Fisch
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/fisch_obf.lua"))()
-- Grow a Garden
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/grow_a_garden_obf.lua"))()
-- Meme Sea
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/meme_sea_obf.lua"))()
-- Arise Crossover
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/arise_crossover_obf.lua"))()
-- Dead Rails
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/dead_rails_obf.lua"))()
-- 99 Nights in the Forest
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/nights_99_obf.lua"))()
-- Blue Lock Rivals
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/blue_lock_rivals_obf.lua"))()
```

### Fix Lag

```lua
-- Fix Lag
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/fix_lag_obf.lua"))()
-- Fix Lag Aim
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/fix_lag_aim_obf.lua"))()
```

### Module Kaitun hỗ trợ

```lua
-- Kaitun — module hỗ trợ
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/kaitun_obf.lua"))()
-- Bounty — module hỗ trợ
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/bounty_obf.lua"))()
-- Raid — module hỗ trợ
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/raid_obf.lua"))()
```

## Ghi chú

- Custom Opcode VM v3 + `verify_roundtrip`.
- Source plaintext, `.py`, `.env`, test local giữ ngoài repo public.
- Universal Loader chỉ tải payload khi khớp manifest (kích thước + SHA-256) và xác thực phiên ở Worker; sai/thiếu thì dừng (fail-closed).
- Bypass/mã hóa OBF chỉ để làm khó đọc tĩnh; lệnh ở trên là cách chạy chính thức của repo này.
