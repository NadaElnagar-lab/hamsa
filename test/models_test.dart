import 'package:flutter_test/flutter_test.dart';
import 'package:hamsa/models/sticker.dart';
import 'package:hamsa/models/translation_result.dart';
import 'package:hamsa/services/smart_reply_service.dart';
import 'package:hamsa/services/translate_service.dart';

void main() {
  test('GiphyResponse parses stickers', () {
    final r = GiphyResponse.fromJson({
      'data': [
        {
          'id': 'abc',
          'title': 'hi',
          'images': {
            'fixed_height': {'url': 'https://x/full.gif'},
            'fixed_height_small': {'url': 'https://x/small.gif'},
          }
        }
      ],
      'pagination': {'total_count': 1}
    });
    expect(r.stickers.single.url, 'https://x/full.gif');
    expect(r.stickers.single.previewUrl, 'https://x/small.gif');
    expect(r.totalCount, 1);
  });

  test('GiphyResponse handles empty data', () {
    expect(GiphyResponse.fromJson({'data': []}).stickers, isEmpty);
  });

  test('TranslationResult parses MyMemory JSON and unescapes entities', () {
    final r = TranslationResult.fromJson({
      'responseData': {'translatedText': 'It&#39;s fine', 'match': 0.9},
      'responseStatus': 200,
    });
    expect(r.translatedText, "It's fine");
    expect(r.status, 200);
  });

  test('splitText keeps chunks under the limit', () {
    final text = List.generate(40, (i) => 'line number $i with some words').join('\n');
    final chunks = TranslateService.splitText(text, max: 100);
    expect(chunks.every((c) => c.length <= 100), isTrue);
    expect(chunks.join('\n').replaceAll('\n', ' '), text.replaceAll('\n', ' '));
  });

  test('QuickReplyRules picks intent based replies', () {
    expect(QuickReplyRules.suggest('شكرا ليكي'), contains('العفو 🌸'));
    expect(QuickReplyRules.suggest('Are you coming?').length, 3);
  });
}
