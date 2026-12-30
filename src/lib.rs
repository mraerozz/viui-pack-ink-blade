//! Standalone VIUI addon pack registrar (`requires = ["viui"]`).
//!
//! Registers this mod's `packs/` directory with the VIUI host mod over the PengVIn event bus
//! regardless of mod load order.

use std::path::Path;
use std::sync::Mutex;

use pengvin_mod::events::EVENT_EXCLUDE_SELF;
use pengvin_mod::{Host, LogLevel, NativeMod, Utf8, declare_mod};

const PLUGIN_ID: &str = "viui-pack-ink-blade";
const TOPIC_READY: &str = "viui:ready";
const TOPIC_REGISTER_PACK_DIR: &str = "viui:register_pack_dir";

pub struct PackAddon {
    host: Host,
    ready_sub: Mutex<Option<u64>>,
}

fn escape_json_str(s: &str) -> String {
    let mut out = String::with_capacity(s.len());
    for ch in s.chars() {
        match ch {
            '"' => out.push_str("\\\""),
            '\\' => out.push_str("\\\\"),
            '\n' => out.push_str("\\n"),
            '\r' => out.push_str("\\r"),
            '\t' => out.push_str("\\t"),
            c if c.is_control() => out.push_str(&format!("\\u{:04x}", c as u32)),
            c => out.push(c),
        }
    }
    out
}

impl PackAddon {
    fn register_pack_dir(&self) {
        let packs_dir = Path::new(self.host.mod_dir()).join("packs");
        let dir_str = packs_dir.to_string_lossy();
        let payload = format!(
            "{{\"plugin_id\":\"{}\",\"dir\":\"{}\"}}",
            escape_json_str(PLUGIN_ID),
            escape_json_str(&dir_str),
        );
        let _ = self
            .host
            .events()
            .emit(TOPIC_REGISTER_PACK_DIR, &payload, EVENT_EXCLUDE_SELF);
        self.host.log(
            LogLevel::Info,
            &format!("{PLUGIN_ID}: registered pack dir '{dir_str}'"),
        );
    }
}

impl NativeMod for PackAddon {
    fn init(host: Host) -> Result<Self, String> {
        Ok(Self {
            host,
            ready_sub: Mutex::new(None),
        })
    }

    fn register(&self, _host: Host) -> Result<(), String> {
        let user = self as *const Self as usize;
        if let Some(handle) = self
            .host
            .events()
            .subscribe(TOPIC_READY, on_viui_ready, user)
            && let Ok(mut guard) = self.ready_sub.lock()
        {
            *guard = Some(handle);
        }
        self.register_pack_dir();
        Ok(())
    }

    fn shutdown(&self) {
        if let Ok(mut guard) = self.ready_sub.lock()
            && let Some(handle) = guard.take()
        {
            let _ = self.host.events().unsubscribe(handle);
        }
    }
}

unsafe extern "C" fn on_viui_ready(user: usize, _name: Utf8, _payload: Utf8) {
    if user == 0 {
        return;
    }
    let _ = std::panic::catch_unwind(|| unsafe {
        let addon = &*(user as *const PackAddon);
        addon.register_pack_dir();
    });
}

declare_mod!(PackAddon);
