import '../core/constants.dart';
import '../models/translation_result.dart';
import 'api_client.dart';

/// MyMemory translation API: https://mymemory.translated.net/doc/spec.php
/// (free, no key; 500 chars per request, so long text is split into chunks)
class TranslateService {
  final ApiClient _client = ApiClient('https://api.mymemory.translated.net/');

  Future<String> translate(String text, {required String from, required String to}) async {
    final clean = text.trim();
    if (clean.isEmpty) {
      throw const ApiException(ApiErrorType.empty, 'Nothing to translate.');
    }
    if (from == to) return clean;
    final parts = <String>[];
    for (final chunk in splitText(clean)) {
      parts.add(await _translateChunk(chunk, from, to));
    }
    return parts.join('\n');
  }

  Future<String> _translateChunk(String q, String from, String to) async {
    final json = await _client.getJson('get', query: {
      'q': q,
      'langpair': '$from|$to',
      if (AppConfig.myMemoryEmail.isNotEmpty) 'de': AppConfig.myMemoryEmail,
    });
    final result = TranslationResult.fromJson(json);
    if (result.status == 429) {
      throw const ApiException(ApiErrorType.server, 'Daily translation limit reached.');
    }
    if (result.status != 200 || result.translatedText.isEmpty) {
      throw ApiException(ApiErrorType.server,
          result.details.isNotEmpty ? result.details : 'Translation failed.');
    }
    return result.translatedText;
  }

  /// Splits on line breaks, keeping each piece below the API limit.
  static List<String> splitText(String text, {int max = 450}) {
    final out = <String>[];
    var buf = '';
    for (final line in text.split('\n')) {
      var l = line.trim();
      if (l.isEmpty) continue;
      while (l.length > max) {
        if (buf.isNotEmpty) {
          out.add(buf);
          buf = '';
        }
        out.add(l.substring(0, max));
        l = l.substring(max);
      }
      if (buf.length + l.length + 1 > max) {
        if (buf.isNotEmpty) out.add(buf);
        buf = l;
      } else {
        buf = buf.isEmpty ? l : '$buf\n$l';
      }
    }
    if (buf.isNotEmpty) out.add(buf);
    return out;
  }
}
