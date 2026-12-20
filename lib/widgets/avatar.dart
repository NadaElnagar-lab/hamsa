import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';

class UserAvatar extends StatelessWidget {
  final String? photoUrl;
  final String name;
  final double radius;

  const UserAvatar({super.key, this.photoUrl, required this.name, this.radius = 24});

  static const _palette = [
    AppColors.lavender,
    AppColors.mint,
    AppColors.peach,
    AppColors.pink,
    AppColors.sky,
  ];

  @override
  Widget build(BuildContext context) {
    final seed = name.codeUnits.fold<int>(0, (a, b) => a + b);
    final color = _palette[seed % _palette.length];
    if (photoUrl != null && photoUrl!.isNotEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: color,
        backgroundImage: CachedNetworkImageProvider(photoUrl!),
      );
    }
    final letter = name.trim().isEmpty ? '?' : String.fromCharCode(name.trim().runes.first);
    return CircleAvatar(
      radius: radius,
      backgroundColor: color,
      child: Text(
        letter.toUpperCase(),
        style: TextStyle(
          fontSize: radius * 0.8,
          fontWeight: FontWeight.w800,
          color: AppColors.text,
        ),
      ),
    );
  }
}
