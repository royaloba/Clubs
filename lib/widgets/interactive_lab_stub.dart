import 'package:flutter/material.dart';

Widget buildPlatformLabViewport({required Key key, required String html}) {
  return const Center(
    child: Text(
      'Interactive lab ready on mobile and web.',
      style: TextStyle(color: Colors.white70),
    ),
  );
}
