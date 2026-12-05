# Hoàng Lâm Hub v21 — OBF-only

**Public repo chỉ chứa `*_obf.lua` + `README.md`. Không push plaintext source.**

- Hub chính (Blox Fruits 35 Tabs): `hoanglam_obf.lua`
- Universal Loader (9 Games + Fix Lag): `loader_obf.lua`
- King Legacy: `king_legacy_obf.lua`, `king_legacy_kaitun_obf.lua`
- Kaitun 13-in-1 Master: `kaitun_standalone_obf.lua`
- Kaitun 13 Editions riêng: `kaitun_editions/kaitun_*_obf.lua` (`level`, `bounty`, `boss`, `v4`, `leviathan`, `sea`, `dojo`, `raid`, `mastery`, `chest`, `fruit`, `dungeon`, `fish`)
- Kaitun hỗ trợ: `kaitun_obf.lua`, `bounty_obf.lua`, `raid_obf.lua`
- Multi-game & Fix Lag: `fisch_obf.lua`, `grow_a_garden_obf.lua`, `meme_sea_obf.lua`, `arise_crossover_obf.lua`, `dead_rails_obf.lua`, `nights_99_obf.lua`, `blue_lock_rivals_obf.lua`, `fix_lag_obf.lua`, `fix_lag_aim_obf.lua`

## Chạy nhanh

```lua
-- Universal Loader (tự nhận game)
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/loader_obf.lua"))()

-- Blox Fruits Hub chính
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/hoanglam_obf.lua"))()

-- Kaitun Level (hỗ trợ getgenv().SettingFarm + getgenv().Key)
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/kaitun_editions/kaitun_level_obf.lua"))()

-- Kaitun Bounty (hỗ trợ getgenv().Setting + getgenv().Key)
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/kaitun_editions/kaitun_bounty_obf.lua"))()
```

## Ghi chú

- Custom Opcode VM v3 + `verify_roundtrip`.
- Source plaintext, `.py`, `.env`, test local giữ ngoài repo public.
- Key system fail-closed HMAC-SHA256; không fake remote; không push secret.
