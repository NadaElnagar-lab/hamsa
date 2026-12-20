import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/utils.dart';

/// Shows up to 3 on-device suggested replies above the input field.
class SmartReplyBar extends StatelessWidget {
  final List<String> suggestions;
  final void Function(String) onSelected;
  const SmartReplyBar({super.key, required this.suggestions, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      child: suggestions.isEmpty
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 2),
              child: Row(
                children: [
                  const Icon(Icons.auto_awesome_rounded, size: 18, color: AppColors.lavenderDark),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final s in suggestions)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ActionChip(
                                label: Text(s,
                                    textDirection: isRtlText(s) ? TextDirection.rtl : TextDirection.ltr),
                                backgroundColor: AppColors.lavenderSoft,
                                onPressed: () => onSelected(s),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
