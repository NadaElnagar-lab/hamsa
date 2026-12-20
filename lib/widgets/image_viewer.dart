import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

void showImageViewer(BuildContext context, String url) {
  showDialog(
    context: context,
    builder: (ctx) => Dialog.fullscreen(
      backgroundColor: Colors.black87,
      child: Stack(children: [
        Center(child: InteractiveViewer(child: CachedNetworkImage(imageUrl: url))),
        SafeArea(
          child: IconButton(
            icon: const Icon(Icons.close_rounded, color: Colors.white),
            onPressed: () => Navigator.pop(ctx),
          ),
        ),
      ]),
    ),
  );
}
