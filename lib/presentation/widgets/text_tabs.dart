import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// Domoco-style text tabs: active label bold ink with a dot, others faint.
class TextTabs<T> extends StatelessWidget {
  const TextTabs({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
  });

  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: Gap.page - 10),
      itemCount: values.length,
      itemBuilder: (_, i) {
        final v = values[i];
        final active = v == selected;
        return InkWell(
          onTap: () => onSelected(v),
          borderRadius: BorderRadius.circular(Radii.sm),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 160),
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14.5,
                    height: 1.3,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: active ? p.ink : p.inkFaint,
                  ),
                  child: Text(label(v), maxLines: 1),
                ),
                const SizedBox(height: 4),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: active ? 5 : 0,
                  height: 5,
                  decoration: BoxDecoration(
                    color: p.accent,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
