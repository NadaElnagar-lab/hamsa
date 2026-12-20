/// Strongly typed model for the MyMemory translation API response.
class TranslationResult {
  final String translatedText;
  final double match;
  final int status;
  final String details;

  const TranslationResult({
    required this.translatedText,
    required this.match,
    required this.status,
    required this.details,
  });

  factory TranslationResult.fromJson(Map<String, dynamic> json) {
    final data = (json['responseData'] as Map?)?.cast<String, dynamic>() ?? const {};
    return TranslationResult(
      translatedText: _unescape('${data['translatedText'] ?? ''}'),
      match: double.tryParse('${data['match']}') ?? 0,
      status: int.tryParse('${json['responseStatus']}') ?? 0,
      details: '${json['responseDetails'] ?? ''}',
    );
  }

  static String _unescape(String s) => s
      .replaceAll('&#39;', "'")
      .replaceAll('&quot;', '"')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&amp;', '&');
}
