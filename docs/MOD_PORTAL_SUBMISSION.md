# VIUI Pack — Ink & Blade · Community Mod Portal Submission (v0.4.0)

## 1. Mod title (in English)

VIUI Pack — Ink & Blade (Requires VIUI)

## 2. Co-author (optional)

Leave blank.

## 3. Category

UI / HUD / Interface

## 4. Mod description

```text
PLATFORM NOTICE: LINUX x86_64 ONLY (PengVIn native .so). There is currently no Windows build — this addon pack requires Linux x86_64 with PengVIn and VIUI v0.4.0 installed first.

VIUI Pack — Ink & Blade is a standalone Luau UI addon pack for VIUI that replaces Pause, Game, Settings, PengVIn Options, Help, Save/Load, Alert, and Photo Studio with dark ink-wash and torn-paper menus.

Requires VIUI v0.4.0 (https://github.com/mraerozz/viui) to be installed and enabled first.

WHAT'S NEW IN v0.4.0
• Save/Load Delete Modal Fix (1072c97): Removed the duplicate in-pack delete confirmation dialog so clicking Delete opens strictly one host DELETE SAVE modal, and guarded against nil selection.
• VIUI v0.4.0 Compatibility: Verified cleanly against the refactored viui-core / HostBackend architecture (last_error = null, pending_canvases = 0 drain, and clean live pack switching).

FEATURES
• Torn-paper brush rows, crimson seal accents, and crisp parchment/bone typography.
• Keeps VIUI's built-in weapon/item wheel and radio deck untouched.
• Full mouse and keyboard navigation (Q/E tabs, arrow keys, Enter, Esc) with instant hot-reload when editing packs/ink-blade/.
• Pure-Rust PengVIn addon registrar (zero external dependencies) that registers itself with VIUI automatically.
• Switch back to VIUI's built-in Coastal Wayfinding Stock UI anytime.
```

## 5. Requires one of these mods to work?

Check dependency / note: Requires VIUI (`https://github.com/mraerozz/viui`).

## 6. Installation instructions

```text
1. Linux x86_64 only (PengVIn) — no Windows build is available. Install and enable VIUI v0.4.0 first (~/.local/share/PengVIn/mods/viui/).
2. Open viui-pack-ink-blade-v0.4.0-linux-x86_64.zip and extract the inner viui-pack-ink-blade/ folder into ~/.local/share/PengVIn/mods/.
3. Confirm viui-pack-ink-blade/mod.toml contains enabled = true beside libviui_pack_ink_blade.so.
4. Launch the game and select Ink & Blade (ink-blade) from VIUI's Pause Command Center or mod.viui.pack ink-blade.
```

## 7. Mod images

1. `docs/screenshots/showcase_pause_ink.jpg`
2. `docs/screenshots/showcase_settings_ink.jpg`
3. `docs/screenshots/showcase_game_ink.jpg`

## 8. Version (optional)

0.4.0

## 9. Your mod

Upload `dist/viui-pack-ink-blade-v0.4.0-linux-x86_64.zip`.

## 10. GitHub repository

https://github.com/mraerozz/viui-pack-ink-blade
