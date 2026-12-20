import 'dart:io';
import 'package:dio/dio.dart';
import '../core/constants.dart';

class StorageService {
  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 15),
    sendTimeout: const Duration(seconds: 60),
    receiveTimeout: const Duration(seconds: 30),
  ));

  Future<String> _upload(String folder, File file) async {
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(file.path),
      'upload_preset': AppConfig.cloudinaryUploadPreset,
      'folder': folder,
    });
    final res = await _dio.post<Map<String, dynamic>>(
      'https://api.cloudinary.com/v1_1/${AppConfig.cloudinaryCloudName}/image/upload',
      data: form,
    );
    final url = res.data?['secure_url'] as String?;
    if (url == null || url.isEmpty) {
      throw Exception('Cloudinary did not return a URL');
    }
    return url;
  }

  Future<String> uploadAvatar(String uid, File file) => _upload('hamsa/avatars/$uid', file);

  Future<String> uploadChatImage(String chatId, File file) => _upload('hamsa/chats/$chatId', file);

  Future<String> uploadPostImage(String uid, File file) => _upload('hamsa/posts/$uid', file);

  /// الحذف محتاج API Secret ومينفعش يتحط في التطبيق، فالدالة فاضية.
  Future<void> deleteByUrl(String url) async {}
}