import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// The NewsFlutt shield on a rounded tile.
///
/// Brand rule: the tile is always black with a white shield (as in the
/// original logo), in light *and* dark theme. In dark theme a hairline
/// outline keeps the black tile visible against the near-black background.
/// [inverted] gives the white-tile variant used on the black onboarding.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 40, this.inverted = false});
  final double size;
  final bool inverted;

  static const asset = 'assets/brand/emblem_white.png';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tile = inverted ? Colors.white : Colors.black;
    final mark = inverted ? Colors.black : Colors.white;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return Container(
      width: size,
      height: size,
      // More room above/below than at the sides: the shield is tall.
      padding: EdgeInsets.symmetric(
        vertical: size * 0.20,
        horizontal: size * 0.16,
      ),
      decoration: BoxDecoration(
        color: tile,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: isDark && !inverted
            ? Border.all(color: context.palette.divider, width: 1)
            : null,
      ),
      child: Image.asset(
        asset,
        color: mark,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        // Decode at display size — the asset is 512px.
        cacheHeight: (size * dpr).round(),
        semanticLabel: 'NewsFlutt',
      ),
    );
  }
}
