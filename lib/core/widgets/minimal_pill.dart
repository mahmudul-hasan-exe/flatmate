import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Unified MinimalPill selector component used across all FlatMate screens:
/// category filters, sub-view selectors, language/theme toggles, and option chips.
///
/// Specifications:
/// - 20px border radius
/// - 14px horizontal padding, 7.5px vertical padding
/// - 12.5px medium/semibold text
/// - No visible border
/// - Active: solid primary ink fill with contrasting text
/// - Inactive: subtle container fill with secondary text
class MinimalPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? leadingIcon;
  final String? trailingCount;

  const MinimalPill({
    super.key,
    required this.label,
    required this.selected,
    this.onTap,
    this.leadingIcon,
    this.trailingCount,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final bgColor = selected ? palette.primaryText : palette.subtle;
    final fgColor = selected ? palette.onPrimaryInk : palette.secondaryText;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7.5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leadingIcon != null) ...[
                  Icon(
                    leadingIcon,
                    size: 15,
                    color: fgColor,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontSize: 12.5,
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w500,
                        color: fgColor,
                        height: 1.2,
                      ),
                ),
                if (trailingCount != null) ...[
                  const SizedBox(width: 6),
                  Text(
                    trailingCount!,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: fgColor.withValues(alpha: 0.82),
                        ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MinimalPillItem<T> {
  final T value;
  final String label;
  final IconData? icon;
  final String? count;

  const MinimalPillItem({
    required this.value,
    required this.label,
    this.icon,
    this.count,
  });
}

/// Horizontal scrollable strip of [MinimalPill] items.
class MinimalPillStrip<T> extends StatelessWidget {
  final List<MinimalPillItem<T>> items;
  final T selectedValue;
  final ValueChanged<T> onChanged;
  final EdgeInsetsGeometry padding;

  const MinimalPillStrip({
    super.key,
    required this.items,
    required this.selectedValue,
    required this.onChanged,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            MinimalPill(
              label: items[i].label,
              leadingIcon: items[i].icon,
              trailingCount: items[i].count,
              selected: items[i].value == selectedValue,
              onTap: () => onChanged(items[i].value),
            ),
          ],
        ],
      ),
    );
  }
}
