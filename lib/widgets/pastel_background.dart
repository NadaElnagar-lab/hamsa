import 'package:flutter/material.dart';

class PastelBackground extends StatelessWidget {
  final Widget child;
  const PastelBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFBF8FF), Color(0xFFF3EEFF), Color(0xFFEAF7F2)],
          ),
        ),
        child: child,
      ),
    );
  }
}
