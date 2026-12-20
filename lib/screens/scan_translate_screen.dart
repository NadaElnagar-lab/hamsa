import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../core/view_state.dart';
import '../providers/translate_provider.dart';
import '../services/language_service.dart';
import '../services/ocr_service.dart';
import '../services/translate_service.dart';
import '../widgets/pastel_background.dart';
import '../widgets/responsive.dart';
import '../widgets/state_views.dart';

/// Innovative feature: point the camera at printed text -> on-device OCR
/// (ML Kit) -> translate with the MyMemory API -> optionally drop it in a chat.
class ScanTranslateScreen extends StatelessWidget {
  /// When true the screen returns the translated text to the chat input.
  final bool pickMode;
  const ScanTranslateScreen({super.key, this.pickMode = false});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => TranslateProvider(TranslateService(), c.read<LanguageService>()),
      child: _View(pickMode: pickMode),
    );
  }
}

class _View extends StatefulWidget {
  final bool pickMode;
  const _View({required this.pickMode});
  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  final _text = TextEditingController();
  File? _image;
  bool _reading = false;
  String _target = 'ar';

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    final x = await ImagePicker().pickImage(source: source, imageQuality: 85, maxWidth: 1800);
    if (x == null || !mounted) return;
    setState(() {
      _image = File(x.path);
      _reading = true;
    });
    try {
      final text = await context.read<OcrService>().read(_image!);
      if (!mounted) return;
      _text.text = text;
      if (text.isEmpty) {
        showSnack('No Latin text found in this photo.');
      } else {
        context.read<TranslateProvider>().translate(text, _target);
      }
    } catch (_) {
      showSnack('Could not read this image.');
    } finally {
      if (mounted) setState(() => _reading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<TranslateProvider>();
    Widget result;
    switch (p.status) {
      case ViewStatus.idle:
        result = const SizedBox.shrink();
      case ViewStatus.loading:
        result = const Padding(padding: EdgeInsets.all(20), child: LoadingView());
      case ViewStatus.error:
        result = ErrorRetry.fromApi(p.error!, p.retry);
      case ViewStatus.empty:
        result = const SizedBox.shrink();
      case ViewStatus.success:
        result = Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Translation (${AppConfig.languages[_target]})',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSoft)),
              const SizedBox(height: 6),
              SelectableText(p.result,
                  textDirection: isRtlText(p.result) ? TextDirection.rtl : TextDirection.ltr,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: p.result));
                    showSnack('Copied');
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Copy'),
                ),
                if (widget.pickMode)
                  FilledButton.icon(
                    onPressed: () => Navigator.pop(context, p.result),
                    icon: const Icon(Icons.send_rounded, size: 18),
                    label: const Text('Use in chat'),
                  ),
              ]),
            ],
          ),
        );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Scan & translate', style: TextStyle(fontWeight: FontWeight.w800))),
      body: PastelBackground(
        child: ResponsiveCenter(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                child: _image == null
                    ? Container(
                        height: 150,
                        decoration: BoxDecoration(
                          color: AppColors.lavenderSoft, borderRadius: BorderRadius.circular(22)),
                        child: const Center(
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.document_scanner_rounded, size: 40, color: AppColors.lavenderDark),
                            SizedBox(height: 8),
                            Text('Take or choose a photo of printed text'),
                          ]),
                        ),
                      )
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Image.file(_image!, height: 220, width: double.infinity, fit: BoxFit.cover),
                      ),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: FilledButton.icon(
                  onPressed: _reading ? null : () => _pick(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_rounded), label: const Text('Camera'))),
                const SizedBox(width: 10),
                Expanded(child: OutlinedButton.icon(
                  onPressed: _reading ? null : () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_rounded), label: const Text('Gallery'))),
              ]),
              if (_reading) const Padding(padding: EdgeInsets.all(16), child: LoadingView()),
              const SizedBox(height: 14),
              const Text('Recognized text (editable)', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              TextField(controller: _text, maxLines: 5, minLines: 3,
                  decoration: const InputDecoration(hintText: 'Text from the photo appears here…')),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 4, children: [
                for (final e in AppConfig.languages.entries)
                  ChoiceChip(
                    label: Text(e.value),
                    selected: _target == e.key,
                    selectedColor: AppColors.lavenderSoft,
                    onSelected: (_) {
                      setState(() => _target = e.key);
                      if (_text.text.trim().isNotEmpty) p.translate(_text.text, e.key);
                    },
                  ),
              ]),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () => p.translate(_text.text, _target),
                child: const Text('Translate'),
              ),
              const SizedBox(height: 14),
              AnimatedSwitcher(duration: const Duration(milliseconds: 250), child: result),
            ],
          ),
        ),
      ),
    );
  }
}
