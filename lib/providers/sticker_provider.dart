import '../core/view_state.dart';
import '../models/sticker.dart';
import '../services/api_client.dart';
import '../services/giphy_service.dart';

class StickerProvider extends SafeNotifier {
  StickerProvider(this._service);
  final GiphyService _service;

  ViewStatus status = ViewStatus.loading;
  List<Sticker> stickers = [];
  ApiException? error;
  String _query = '';

  Future<void> load([String query = '']) async {
    _query = query.trim();
    status = ViewStatus.loading;
    error = null;
    notifyListeners();
    try {
      stickers = _query.isEmpty
          ? await _service.trending()
          : await _service.search(_query);
      status = stickers.isEmpty ? ViewStatus.empty : ViewStatus.success;
    } on ApiException catch (e) {
      error = e;
      status = ViewStatus.error;
    } catch (_) {
      error = const ApiException(ApiErrorType.unknown, 'Could not load stickers.');
      status = ViewStatus.error;
    }
    notifyListeners();
  }

  Future<void> retry() => load(_query);
}
