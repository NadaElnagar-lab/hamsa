import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../core/view_state.dart';
import '../providers/translate_provider.dart';
import '../services/language_service.dart';
import '../services/translate_service.dart';
import 'state_views.dart';

/// Bottom sheet that translates [text] using the MyMemory API.
Future<void> showTranslateSheet(BuildContext context, String text) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (_) => ChangeNotifierProvider(
      create: (c) => TranslateProvider(TranslateService(), c.read<LanguageService>()),
      child: _TranslateSheet(text: text),
    ),
  );
}

class _TranslateSheet extends StatefulWidget {
  final String text;
  const _TranslateSheet({required this.text});
  @override
  State<_TranslateSheet> createState() => _TranslateSheetState();
}

class _TranslateSheetState extends State<_TranslateSheet> {
  late String _target = isRtlText(widget.text) ? 'en' : 'ar';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<TranslateProvider>().translate(widget.text, _target);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<TranslateProvider>();
    Widget result;
    switch (p.status) {
      case ViewStatus.loading:
      case ViewStatus.idle:
        result = const Padding(padding: EdgeInsets.all(24), child: LoadingView());
      case ViewStatus.error:
        result = ErrorRetry.fromApi(p.error!, p.retry);
      case ViewStatus.empty:
        result = const Text('Nothing to translate.');
      case ViewStatus.success:
        result = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Detected: ${AppConfig.languages[p.detectedFrom] ?? p.detectedFrom}',
                style: const TextStyle(fontSize: 12, color: AppColors.textSoft)),
            const SizedBox(height: 6),
            SelectableText(
              p.result,
              textDirection: isRtlText(p.result) ? TextDirection.rtl : TextDirection.ltr,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: p.result));
                  showSnack('Copied');
                },
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: const Text('Copy'),
              ),
            ),
          ],
        );
    }
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Translate', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final e in AppConfig.languages.entries)
                    ChoiceChip(
                      label: Text(e.value),
                      selected: _target == e.key,
                      selectedColor: AppColors.lavenderSoft,
                      onSelected: (_) {
                        setState(() => _target = e.key);
                        p.translate(widget.text, e.key);
                      },
                    ),
                ],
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
