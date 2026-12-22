/// Downstream default settings injected at compile time via `RUSTDESK_CUSTOM_*`
/// environment variables so secrets (e.g., server key) stay out of a public fork.
#[derive(Debug, Clone, Copy)]
pub struct CustomDefaults {
    pub app_name: &'static str,
    pub id_server: &'static str,
    pub relay_server: &'static str,
    pub api_server: &'static str,
    pub key: &'static str,
    pub auto_connect_on_startup: bool,
}

pub const fn defaults() -> CustomDefaults {
    CustomDefaults {
        app_name: match option_env!("RUSTDESK_CUSTOM_APP_NAME") {
            Some(v) => v,
            None => "MyRust",
        },
        id_server: match option_env!("RUSTDESK_CUSTOM_ID_SERVER") {
            Some(v) => v,
            None => "",
        },
        relay_server: match option_env!("RUSTDESK_CUSTOM_RELAY_SERVER") {
            Some(v) => v,
            None => "",
        },
        api_server: match option_env!("RUSTDESK_CUSTOM_API_SERVER") {
            Some(v) => v,
            None => "",
        },
        key: match option_env!("RUSTDESK_CUSTOM_KEY") {
            Some(v) => v,
            None => "",
        },
        auto_connect_on_startup: false,
    }
}
