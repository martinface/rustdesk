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

/// Apply downstream branding and server defaults into RustDesk's built-in
/// `APP_NAME` and `DEFAULT_SETTINGS`. Runs before `custom.txt` so an external
/// custom config file can still override these values when present.
pub fn apply_defaults() {
    use base::config::keys;
    use hbb_common::config;

    let d = defaults();
    if !d.app_name.is_empty() {
        *config::APP_NAME.write().unwrap() = d.app_name.to_owned();
    }

    let mut settings = config::DEFAULT_SETTINGS.write().unwrap();
    if !d.id_server.is_empty() {
        settings.insert(
            keys::OPTION_CUSTOM_RENDEZVOUS_SERVER.to_owned(),
            d.id_server.to_owned(),
        );
    }
    if !d.relay_server.is_empty() {
        settings.insert(keys::OPTION_RELAY_SERVER.to_owned(), d.relay_server.to_owned());
    }
    if !d.api_server.is_empty() {
        settings.insert(keys::OPTION_API_SERVER.to_owned(), d.api_server.to_owned());
    }
    if !d.key.is_empty() {
        settings.insert(keys::OPTION_KEY.to_owned(), d.key.to_owned());
    }
}
