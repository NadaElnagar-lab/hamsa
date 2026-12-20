import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../widgets/pastel_background.dart';

class SplashScreen extends StatelessWidget {
  final String message;
  const SplashScreen({super.key, this.message = ''});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: PastelBackground(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.chat_bubble_rounded, size: 64, color: AppColors.lavender),
                const SizedBox(height: 18),
                const SizedBox(
                    width: 26, height: 26,
                    child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.lavender)),
                if (message.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(message, style: const TextStyle(color: AppColors.textSoft)),
                ],
              ],
            ),
          ),
        ),
      );
}
