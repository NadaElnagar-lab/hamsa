import 'package:google_mlkit_language_id/google_mlkit_language_id.dart';

/// On-device language identification (ML Kit).
class LanguageService {
  final LanguageIdentifier _id = LanguageIdentifier(confidenceThreshold: 0.5);

  /// Returns a BCP-47 code such as "en" / "ar", or "und" if unknown.
  Future<String> detect(String text) async {
    try {
      return await _id.identifyLanguage(text);
    } catch (_) {
      return 'und';
    }
  }

  void dispose() => _id.close();
}
