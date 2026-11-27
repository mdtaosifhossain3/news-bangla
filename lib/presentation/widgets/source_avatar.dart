import 'package:flutter/material.dart';

import '../../domain/entities/news_source.dart';
import '../theme/app_palette.dart';

/// Circular portal logo built from brand color + initials (no network needed).
class SourceAvatar extends StatelessWidget {
  const SourceAvatar({super.key, required this.source, this.size = 32});

  final NewsSource? source;
  final double size;

  @override
  Widget build(BuildContext context) {
    final s = source;
    final color = s != null ? Color(s.brandColor) : context.palette.inkFaint;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Padding(
        padding: EdgeInsets.all(size * 0.14),
        child: FittedBox(
          child: Text(
            s?.initials ?? '?',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontFamily: 'Poppins',
              letterSpacing: -0.3,
            ),
          ),
        ),
      ),
    );
  }
}
