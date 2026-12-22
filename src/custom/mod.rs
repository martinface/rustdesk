pub mod config;

/// Centralized feature flags for downstream customizations.
/// Keep upstream files untouched except for minimal one-line hook calls.
pub const CUSTOM_APP_NAME: &str = config::defaults().app_name;
