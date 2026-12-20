/// Strongly typed models for the GIPHY Stickers API.
class Sticker {
  final String id;
  final String title;
  final String url; // full size, sent in chat
  final String previewUrl; // small, shown in the picker grid

  const Sticker({
    required this.id,
    required this.title,
    required this.url,
    required this.previewUrl,
  });

  factory Sticker.fromJson(Map<String, dynamic> json) {
    final images = (json['images'] as Map).cast<String, dynamic>();
    final full = (images['fixed_height'] as Map).cast<String, dynamic>();
    final small = ((images['fixed_height_small'] ?? full) as Map).cast<String, dynamic>();
    return Sticker(
      id: json['id'] as String,
      title: (json['title'] ?? '') as String,
      url: full['url'] as String,
      previewUrl: (small['url'] ?? full['url']) as String,
    );
  }
}

class GiphyResponse {
  final List<Sticker> stickers;
  final int totalCount;

  const GiphyResponse({required this.stickers, required this.totalCount});

  factory GiphyResponse.fromJson(Map<String, dynamic> json) {
    final list = (json['data'] as List? ?? const [])
        .map((e) => Sticker.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
    final pagination = (json['pagination'] as Map?)?.cast<String, dynamic>() ?? const {};
    return GiphyResponse(
      stickers: list,
      totalCount: (pagination['total_count'] as num?)?.toInt() ?? list.length,
    );
  }
}
