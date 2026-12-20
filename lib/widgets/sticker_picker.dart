import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../core/view_state.dart';
import '../models/sticker.dart';
import '../providers/sticker_provider.dart';
import '../services/giphy_service.dart';
import 'state_views.dart';

class StickerPicker extends StatelessWidget {
  final void Function(Sticker) onSelected;
  const StickerPicker({super.key, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => StickerProvider(GiphyService()),
      child: _PickerView(onSelected: onSelected),
    );
  }
}

class _PickerView extends StatefulWidget {
  final void Function(Sticker) onSelected;
  const _PickerView({required this.onSelected});
  @override
  State<_PickerView> createState() => _PickerViewState();
}

class _PickerViewState extends State<_PickerView> {
  final _search = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<StickerProvider>().load();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onChanged(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (mounted) context.read<StickerProvider>().load(q);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<StickerProvider>();
    Widget body;
    switch (p.status) {
      case ViewStatus.loading:
      case ViewStatus.idle:
        body = const LoadingView();
      case ViewStatus.error:
        body = ErrorRetry.fromApi(p.error!, p.retry);
      case ViewStatus.empty:
        body = const EmptyState(icon: Icons.search_off_rounded, title: 'No stickers found', subtitle: 'Try another word');
      case ViewStatus.success:
        body = GridView.builder(
          padding: const EdgeInsets.all(8),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 110, mainAxisSpacing: 8, crossAxisSpacing: 8),
          itemCount: p.stickers.length,
          itemBuilder: (_, i) {
            final s = p.stickers[i];
            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => widget.onSelected(s),
              child: Container(
                decoration: BoxDecoration(
                    color: Colors.white, borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.all(4),
                child: CachedNetworkImage(
                  imageUrl: s.previewUrl,
                  fit: BoxFit.contain,
                  errorWidget: (_, __, ___) => const Icon(Icons.broken_image_rounded),
                ),
              ),
            );
          },
        );
    }
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.lavenderSoft,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: TextField(
              controller: _search,
              onChanged: _onChanged,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Search stickers (GIPHY)',
                prefixIcon: Icon(Icons.search_rounded),
                isDense: true,
              ),
            ),
          ),
          Expanded(child: body),
          const Padding(
            padding: EdgeInsets.only(bottom: 4),
            child: Text('Powered by GIPHY', style: TextStyle(fontSize: 10.5, color: AppColors.textSoft)),
          ),
        ],
      ),
    );
  }
}
