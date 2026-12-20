/// Central place for keys and static config.
/// Either edit the default values here or pass them at build time:
/// flutter run --dart-define=GIPHY_API_KEY=xxx --dart-define=ZEGO_APP_ID=123 --dart-define=ZEGO_APP_SIGN=xxx
class AppConfig {
  static const giphyApiKey =
      String.fromEnvironment('GIPHY_API_KEY', defaultValue: 'PASTE_YOUR_GIPHY_KEY');
  static const zegoAppId = int.fromEnvironment('ZEGO_APP_ID', defaultValue: 0);
  static const zegoAppSign = String.fromEnvironment('ZEGO_APP_SIGN', defaultValue: ' ');
  /// Cloudinary (image storage) - unsigned upload preset only
  static const cloudinaryCloudName =
  String.fromEnvironment('CLOUDINARY_CLOUD_NAME', defaultValue: 'your name');
  static const cloudinaryUploadPreset =
  String.fromEnvironment('CLOUDINARY_UPLOAD_PRESET', defaultValue: 'your preset');
  /// Optional: an email raises the free MyMemory quota (5k -> 50k chars/day).
  static const myMemoryEmail = String.fromEnvironment('MYMEMORY_EMAIL', defaultValue: '');

  static const languages = <String, String>{
    'ar': 'Arabic',
    'en': 'English',
    'fr': 'French',
    'de': 'German',
    'es': 'Spanish',
    'it': 'Italian',
    'tr': 'Turkish',
  };

}
