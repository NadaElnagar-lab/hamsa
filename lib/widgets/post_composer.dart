import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../providers/auth_provider.dart';
import '../services/api_client.dart';
import '../services/post_service.dart';
import '../services/storage_service.dart';

/// "Thought" composer: text and/or one photo (no video, to keep things light).
class PostComposer extends StatefulWidget {
  final VoidCallback? onPosted;
  const PostComposer({super.key, this.onPosted});
  @override
  State<PostComposer> createState() => _PostComposerState();
}

class _PostComposerState extends State<PostComposer> {
  final _c = TextEditingController();
  File? _image;
  bool _busy = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70, maxWidth: 1400);
    if (x != null && mounted) setState(() => _image = File(x.path));
  }

  Future<void> _post() async {
    final me = context.read<AuthProvider>().profile;
    final text = _c.text.trim();
    if (me == null || (text.isEmpty && _image == null)) return;
    final posts = context.read<PostService>();
    final storage = context.read<StorageService>();
    setState(() => _busy = true);
    try {
      String? url;
      if (_image != null) {
        if (!await ApiClient.isOnline()) {
          showSnack('You are offline — photos need a connection.');
          return;
        }
        url = await storage.uploadPostImage(me.uid, _image!);
      }
      await posts.createPost(me, text, imageUrl: url).timeout(const Duration(seconds: 8));
      _c.clear();
      _image = null;
      widget.onPosted?.call();
    } catch (_) {
      if (_image == null) {
        // text-only while offline: Firestore keeps the write queued and syncs later
        _c.clear();
        showSnack('Saved — it will be posted when you are back online.');
        widget.onPosted?.call();
      } else {
        showSnack('Could not share your photo. Try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: AppColors.lavender.withAlpha(35), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          TextField(
            controller: _c,
            maxLines: 4,
            minLines: 2,
            maxLength: 500,
            decoration: const InputDecoration(
              hintText: "What's on your mind? ✨",
              fillColor: Color(0xFFFAF7FF),
              counterText: '',
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            child: _image == null
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.file(_image!, height: 170, width: double.infinity, fit: BoxFit.cover),
                        ),
                        Positioned(
                          top: 6,
                          right: 6,
                          child: CircleAvatar(
                            radius: 16,
                            backgroundColor: Colors.black54,
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              icon: const Icon(Icons.close_rounded, size: 18, color: Colors.white),
                              onPressed: () => setState(() => _image = null),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton(
                tooltip: 'Add a photo',
                onPressed: _busy ? null : _pickImage,
                icon: const Icon(Icons.image_outlined, color: AppColors.lavenderDark),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: _busy ? null : _post,
                icon: _busy
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.send_rounded, size: 18),
                label: const Text('Share'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
