import 'package:google_mlkit_smart_reply/google_mlkit_smart_reply.dart' hide Message;
import '../core/utils.dart';
import '../models/message.dart';
import 'language_service.dart';

/// On-device reply suggestions.
/// * English conversations  -> Google ML Kit Smart Reply (neural model, offline).
/// * Other languages (e.g. Arabic) -> lightweight intent rules, because ML Kit
///   Smart Reply currently supports English only.
class SmartReplyService {
  final SmartReply _smartReply = SmartReply();
  final LanguageService _lang = LanguageService();

  /// [conversation] must be in chronological order (oldest first).
  Future<List<String>> suggest(List<Message> conversation, String myUid) async {
    final texts = conversation.where((m) => m.type == MessageType.text).toList();
    if (texts.isEmpty) return [];
    final last = texts.last;
    if (last.senderId == myUid) return [];

    final lang = await _lang.detect(last.text);
    final looksLatin = !isRtlText(last.text);
    if (lang == 'en' || (lang == 'und' && looksLatin)) {
      try {
        _smartReply.clearConversation();
        for (final m in texts) {
          final ts = m.createdAt.millisecondsSinceEpoch;
          if (m.senderId == myUid) {
            _smartReply.addMessageToConversationFromLocalUser(m.text, ts);
          } else {
            _smartReply.addMessageToConversationFromRemoteUser(m.text, ts, m.senderId);
          }
        }
        final result = await _smartReply.suggestReplies();
        if (result.status == SmartReplySuggestionResultStatus.success &&
            result.suggestions.isNotEmpty) {
          return result.suggestions.take(3).toList();
        }
      } catch (_) {
        // fall through to rules
      }
    }
    return QuickReplyRules.suggest(last.text);
  }

  void dispose() {
    _smartReply.close();
    _lang.dispose();
  }
}

/// Rule based fallback (Arabic + English intents). Pure Dart, easy to unit-test.
class QuickReplyRules {
  static final _intents = <_Intent>[
    _Intent(RegExp(r'(سلام|السلام|اهلا|أهلا|مرحبا|هاي|صباح|مساء|hello|hi\b|hey)', caseSensitive: false),
        ['أهلاً بيكِ 💜', 'وعليكم السلام', 'هاي! عاملة إيه؟']),
    _Intent(RegExp(r'(عامل|عاملة|اخبار|أخبار|ازيك|إزيك|how are you)', caseSensitive: false),
        ['الحمد لله تمام ✨', 'كويسة، وانتِ؟', 'تمام الحمد لله']),
    _Intent(RegExp(r'(شكرا|شكراً|تسلم|متشكر|thanks|thank you)', caseSensitive: false),
        ['العفو 🌸', 'ولا يهمك', 'في أي وقت']),
    _Intent(RegExp(r'(فين|وين|where)', caseSensitive: false),
        ['جاية في الطريق', 'ثواني وأكون عندك', 'هبعتلك اللوكيشن']),
    _Intent(RegExp(r'(امتى|إمتى|متى|when)', caseSensitive: false),
        ['النهاردة', 'بكرة إن شاء الله', 'هقولك بعدين']),
    _Intent(RegExp(r'(تعال|تعالي|نخرج|ننزل|let.?s go|wanna)', caseSensitive: false),
        ['يلا بينا!', 'ماشي 👍', 'مش النهاردة معلش']),
    _Intent(RegExp(r'(تمام|اوكي|أوكي|ok\b|okay)', caseSensitive: false),
        ['👍', 'تمام', 'ماشي']),
    _Intent(RegExp(r'(بحبك|وحشتيني|وحشتني|love you|miss you)', caseSensitive: false),
        ['وانتِ كمان 💜', 'وحشتيني أكتر', '🥰']),
  ];

  static List<String> suggest(String text) {
    for (final i in _intents) {
      if (i.pattern.hasMatch(text)) return i.replies;
    }
    final t = text.trim();
    if (t.endsWith('?') || t.endsWith('؟')) {
      return ['أيوه', 'لأ', 'مش عارفة، هشوف'];
    }
    return ['تمام 👍', 'حاضر', 'ماشي'];
  }
}

class _Intent {
  final RegExp pattern;
  final List<String> replies;
  _Intent(this.pattern, this.replies);
}
