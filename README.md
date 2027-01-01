# VIUI Pack — Ink & Blade

[![Version](https://img.shields.io/badge/version-0.4.0-9e2a2b?style=flat-square)](CHANGELOG.md)
[![License](https://img.shields.io/badge/license-GPL--3.0--or--later-dcd9d0?style=flat-square)](LICENSE)
[![Requires](https://img.shields.io/badge/requires-VIUI-2c2b28?style=flat-square)](https://github.com/mraerozz/viui)

Dark ink-wash and torn-paper **Pause, Game, Settings, PengVIn Options, Help, Save/Load, Alert, and Photo Studio** addon pack for [**VIUI**](https://github.com/mraerozz/viui).

Keeps VIUI's built-in weapon/item wheel and radio interface while completely transforming full-screen menus in hot-reloadable Luau.

> **Requires [VIUI](https://github.com/mraerozz/viui) (`requires = ["viui"]`).**

## Screenshots

| Pause Command Hub | Settings Menu |
| :---: | :---: |
| ![Ink & Blade Pause](docs/screenshots/showcase_pause_ink.jpg) | ![Ink & Blade Settings](docs/screenshots/showcase_settings_ink.jpg) |

| Game Subdrawer |
| :---: |
| ![Ink & Blade Game](docs/screenshots/showcase_game_ink.jpg) |

## Install

1. Install and enable [**VIUI**](https://github.com/mraerozz/viui/releases) first (`~/.local/share/PengVIn/mods/viui/`).
2. Download `viui-pack-ink-blade-v0.4.0-linux-x86_64.zip` and its `.sha256` from [Releases](https://github.com/mraerozz/viui-pack-ink-blade/releases/tag/v0.4.0).
3. Run `sha256sum -c viui-pack-ink-blade-v0.4.0-linux-x86_64.zip.sha256`.
4. Extract `viui-pack-ink-blade/` into `~/.local/share/PengVIn/mods/` and confirm `enabled = true` in `viui-pack-ink-blade/mod.toml`.
5. In-game, select **Ink & Blade** (`ink-blade`) from VIUI's Pause Command Center, PengVIn Mod Options, or `mod.viui.pack ink-blade`.

## Customize (Hot-Reload)

Edit `packs/ink-blade/ui.luau`, `packs/ink-blade/theme.toml`, or `packs/ink-blade/assets/` — VIUI reloads changes live without restarting.

## Build from Source

Pure Rust (`pengvin-mod` only, zero external crates.io dependencies):

```bash
cargo build --profile release --locked
```

## License

Code is licensed under **GPL-3.0-or-later** ([LICENSE](LICENSE)). Bundled Noto fonts are licensed under **SIL OFL-1.1** ([THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)).
