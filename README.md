# Hoàng Lâm Hub v21 — OBF-only

**Public repo chỉ chứa `*_obf.lua` + `README.md`. Không push plaintext source.**

- Hub chính: `hoanglam_obf.lua`
- Universal loader: `loader_obf.lua`
- King Legacy: `king_legacy_obf.lua`, `king_legacy_kaitun_obf.lua`
- Kaitun: `kaitun_obf.lua`, `kaitun_standalone_obf.lua`, `kaitun_*_obf.lua` (13 editions)
- Kaitun hỗ trợ: `bounty_obf.lua`, `raid_obf.lua`
- Multi-game (8 + fix lag): `*_obf.lua`

## Chạy

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/gojosatoru0184847-collab/Hoanglam/main/hoanglam_obf.lua"))()
```

## Ghi chú

- Custom Opcode VM v3 + `verify_roundtrip`.
- Source plaintext, `.py`, `.env`, test local giữ ngoài repo public.
- Key system fail-closed HMAC; không fake remote; không push secret.
