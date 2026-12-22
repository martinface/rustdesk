/// Centralized branding and UI feature flags for downstream Flutter customization.
/// Keep edits to upstream Dart files minimal by reading values from this class.
class CustomBrandConfig {
  CustomBrandConfig._();

  static const String appName = String.fromEnvironment(
    'RUSTDESK_CUSTOM_APP_NAME',
    defaultValue: 'MyRust',
  );

  static const bool hideDonationBanner = false;
  static const bool hideDefaultPublicServerHint = false;
}
