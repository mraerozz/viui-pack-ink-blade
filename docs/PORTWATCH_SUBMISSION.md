# VIUI Pack — Ink & Blade · PortWatch Submission (v0.4.0)

## Mod name

VIUI Pack — Ink & Blade

## Category

Other

## Public Git repository URL

https://github.com/mraerozz/viui-pack-ink-blade

## Ownership verification token

`portwatch-verify-9h94ih9bdkgw`

Stored in `.portwatch` at the repository root.

## Short summary

Dark ink-wash & torn-paper Pause, Settings, Help, Save/Load, Alert, and Photo Studio addon pack for VIUI (requires VIUI).

## Release changelog (for PortWatch `v0.4.0` release entry)

```markdown
- **Save/Load Delete Modal Fix (`1072c97`):** Removed the duplicate in-pack delete confirmation dialog so clicking Delete opens strictly one host `DELETE SAVE` modal, and guarded against `nil` selection.
- **VIUI `v0.4.0` Compatibility:** Verified cleanly against the refactored `viui-core` / `HostBackend` architecture (`last_error = null`, `pending_canvases = 0` drain, and clean live pack switching).
```

## Full description

```markdown
# VIUI Pack — Ink & Blade

A standalone **Luau UI addon pack for [VIUI](https://github.com/mraerozz/viui)** featuring dark ink-wash and torn-paper menus across **Pause, Game, Settings, PengVIn Options, Help, Save/Load, Alert, and Photo Studio**.

Keeps VIUI's built-in weapon/item wheel and radio deck untouched, and supports live hot-reload when editing `ui.luau`, `theme.toml`, or bundled assets.

## What's New in v0.4.0

- Removed the duplicate in-pack Save/Load delete confirmation dialog so clicking Delete opens strictly one host `DELETE SAVE` modal.
- Guarded against `nil` selection when pressing Delete or clicking Save/Load actions.
- Verified compatibility with [VIUI v0.4.0](https://github.com/mraerozz/viui/releases/tag/v0.4.0).

## Features

- Organic torn-paper brush rows, crimson hanko seal accents, and warm parchment/bone typography.
- Full keyboard (`Q`/`E`, arrow keys, `Enter`, `Esc`) and mouse support across every replaced menu screen.
- Pure-Rust PengVIn addon registrar (`requires = ["viui"]`, zero external crates.io dependencies).
- Clean toggle back to VIUI's built-in Coastal Wayfinding Stock UI at any time.

## Requirements & Installation

1. Install and enable **[VIUI v0.4.0](https://github.com/mraerozz/viui/releases/tag/v0.4.0)** first (Linux x86_64, PengVIn).
2. Download `viui-pack-ink-blade-v0.4.0-linux-x86_64.zip` and its checksum from the [v0.4.0 release](https://github.com/mraerozz/viui-pack-ink-blade/releases/tag/v0.4.0).
3. Run `sha256sum -c viui-pack-ink-blade-v0.4.0-linux-x86_64.zip.sha256`.
4. Extract `viui-pack-ink-blade/` into `~/.local/share/PengVIn/mods/` and confirm `enabled = true` in `mod.toml`.
5. Select **Ink & Blade** (`ink-blade`) in VIUI's Pause Command Center or via `mod.viui.pack ink-blade`.
```

## Offsite banner / cover URL

https://raw.githubusercontent.com/mraerozz/viui-pack-ink-blade/main/docs/screenshots/showcase_pause_ink.jpg

## Offsite icon URL

https://raw.githubusercontent.com/mraerozz/viui-pack-ink-blade/main/docs/store/icon_256.png

## More gallery image URLs

```
https://raw.githubusercontent.com/mraerozz/viui-pack-ink-blade/main/docs/screenshots/showcase_pause_ink.jpg
https://raw.githubusercontent.com/mraerozz/viui-pack-ink-blade/main/docs/screenshots/showcase_settings_ink.jpg
https://raw.githubusercontent.com/mraerozz/viui-pack-ink-blade/main/docs/screenshots/showcase_game_ink.jpg
```

## Version tag

`v0.4.0`

## Offsite release URL

https://github.com/mraerozz/viui-pack-ink-blade/releases/tag/v0.4.0

## Licence

GPL-3.0-or-later

## Tested / supported ports

PengVIn
