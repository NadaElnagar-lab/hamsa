import '../core/view_state.dart';
import '../services/api_client.dart';
import '../services/language_service.dart';
import '../services/translate_service.dart';

class TranslateProvider extends SafeNotifier {
  TranslateProvider(this._service, this._lang);
  final TranslateService _service;
  final LanguageService _lang;

  ViewStatus status = ViewStatus.idle;
  String result = '';
  ApiException? error;
  String detectedFrom = 'und';

  String _lastText = '';
  String _lastTarget = 'en';

  Future<void> translate(String text, String target) async {
    _lastText = text;
    _lastTarget = target;
    if (text.trim().isEmpty) {
      status = ViewStatus.empty;
      notifyListeners();
      return;
    }
    status = ViewStatus.loading;
    error = null;
    notifyListeners();
    try {
      final code = await _lang.detect(text);
      detectedFrom = code == 'und' ? 'en' : code;
      result = await _service.translate(text, from: detectedFrom, to: target);
      status = ViewStatus.success;
    } on ApiException catch (e) {
      error = e;
      status = ViewStatus.error;
    } catch (_) {
      error = const ApiException(ApiErrorType.unknown, 'Translation failed.');
      status = ViewStatus.error;
    }
    notifyListeners();
  }

  Future<void> retry() => translate(_lastText, _lastTarget);
}
