# Changelog

## v0.4.0

- **Save/Load Delete Modal Fix (`1072c97`):** Removed the duplicate in-pack delete confirmation dialog so clicking Delete opens strictly one host `DELETE SAVE` modal, and guarded against `nil` selection when pressing Delete or clicking actions.
- **VIUI `v0.4.0` Compatibility:** Verified cleanly against the refactored `viui-core` / `HostBackend` architecture (`last_error = null`, `pending_canvases = 0` drain, and clean live pack switching).

## v0.3.0

- First standalone release of **VIUI Pack — Ink & Blade** (`requires = ["viui"]`).
- Pure-Rust PengVIn addon registrar (`libviui_pack_ink_blade.so`, zero external crates.io dependencies) publishing `packs/ink-blade/` over the VIUI event bus (`viui:register_pack_dir` / `viui:ready`).
- Includes full dark ink-wash and torn-paper Pause, Game, Settings, PengVIn Options, Help, Save/Load, Alert, and Photo Studio Luau screens plus `theme.toml` and bundled SIL OFL-1.1 Noto fonts.
- Added distinct Ink & Blade emblem (`icon.svg` and 256x256 icon).
