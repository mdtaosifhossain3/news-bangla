import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_palette.dart';

class PillNavItem {
  const PillNavItem(this.icon, this.activeIcon, this.label);
  final IconData icon;
  final IconData activeIcon;
  final String label;
}

/// Domoco-style bottom bar: the active tab grows into a dark pill with its
/// label; inactive tabs are icons only.
///
/// Every width is animated (not a flex swap), so selection glides instead of
/// snapping. Icons give a small scale "pop" and the label fades in.
class PillNavBar extends StatelessWidget {
  const PillNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    this.onReselect,
  });

  final List<PillNavItem> items;
  final int index;
  final ValueChanged<int> onChanged;

  /// Tapping the already-active tab (e.g. scroll to top).
  final ValueChanged<int>? onReselect;

  static const _duration = Duration(milliseconds: 320);
  static const _curve = Curves.easeOutCubic;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.card,
        border: Border(top: BorderSide(color: p.divider, width: 0.6)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.md),
            child: LayoutBuilder(
              builder: (context, c) {
                // Active slot gets 2 shares, the rest 1 share each.
                final unit = c.maxWidth / (items.length + 1);
                return Row(
                  children: [
                    for (var i = 0; i < items.length; i++)
                      AnimatedContainer(
                        duration: _duration,
                        curve: _curve,
                        width: unit * (i == index ? 2 : 1),
                        child: _Item(
                          item: items[i],
                          active: i == index,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            i == index ? onReselect?.call(i) : onChanged(i);
                          },
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.item, required this.active, required this.onTap});

  final PillNavItem item;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      selected: active,
      label: item.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: AnimatedContainer(
            duration: PillNavBar._duration,
            curve: PillNavBar._curve,
            height: 42,
            padding: EdgeInsets.symmetric(horizontal: active ? 16 : 10),
            decoration: BoxDecoration(
              color: active ? p.pill : p.pill.withValues(alpha: 0),
              borderRadius: BorderRadius.circular(Radii.pill),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  scale: active ? 1.08 : 1.0,
                  duration: PillNavBar._duration,
                  curve: Curves.easeOutBack,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      active ? item.activeIcon : item.icon,
                      key: ValueKey(active),
                      size: 21,
                      color: active ? p.onPill : p.inkFaint,
                    ),
                  ),
                ),
                // Label width animates from 0 so the pill grows smoothly.
                Flexible(
                  child: AnimatedSize(
                    duration: PillNavBar._duration,
                    curve: PillNavBar._curve,
                    child: active
                        ? Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: _FadeInLabel(
                              text: item.label,
                              color: p.onPill,
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FadeInLabel extends StatelessWidget {
  const _FadeInLabel({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 260),
      curve: const Interval(0.3, 1, curve: Curves.easeOut),
      builder: (_, t, child) => Opacity(opacity: t, child: child),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.fade,
        softWrap: false,
        style: TextStyle(
          color: color,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          height: 1.2,
        ),
      ),
    );
  }
}
