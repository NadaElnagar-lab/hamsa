import '../core/constants.dart';
import '../models/sticker.dart';
import 'api_client.dart';

/// GIPHY Stickers API: https://developers.giphy.com/docs/api/endpoint#trending
class GiphyService {
  final ApiClient _client = ApiClient('https://api.giphy.com/v1/');

  void _checkKey() {
    if (AppConfig.giphyApiKey.startsWith('PASTE')) {
      throw const ApiException(ApiErrorType.server,
          'GIPHY API key is missing. Add it in lib/core/constants.dart.');
    }
  }

  Future<List<Sticker>> trending({int limit = 30}) async {
    _checkKey();
    final json = await _client.getJson('stickers/trending',
        query: {'api_key': AppConfig.giphyApiKey, 'limit': limit, 'rating': 'g'});
    return GiphyResponse.fromJson(json).stickers;
  }

  Future<List<Sticker>> search(String query, {int limit = 30}) async {
    _checkKey();
    final json = await _client.getJson('stickers/search', query: {
      'api_key': AppConfig.giphyApiKey,
      'q': query,
      'limit': limit,
      'rating': 'g',
    });
    return GiphyResponse.fromJson(json).stickers;
  }
}
