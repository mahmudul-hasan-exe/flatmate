import 'package:flutter/material.dart';
import 'package:flatmate/core/icons/iconly.dart';

import '../theme/app_colors.dart';

/// 16px-radius monochrome card with 1px hairline border and zero elevation.
class BentoCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final bool showBorder;

  const BentoCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.backgroundColor,
    this.showBorder = true,
  });

  /// Spacious hero card variant (16px radius, 24px padding).
  const BentoCard.hero({
    super.key,
    required this.child,
    this.onTap,
    this.backgroundColor,
  })  : padding = const EdgeInsets.all(24),
        showBorder = true;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final bg = backgroundColor ?? palette.card;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: showBorder
          ? BorderSide(color: palette.border, width: 1)
          : BorderSide.none,
    );

    if (onTap != null) {
      return Material(
        color: bg,
        shape: shape,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(padding: padding, child: child),
        ),
      );
    }

    return Container(
      padding: padding,
      decoration: ShapeDecoration(color: bg, shape: shape),
      child: child,
    );
  }
}

/// Primary button: solid primary ink background, contrasting text, 12px radius, 14px vertical padding.
class PrimaryInkButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool expand;

  const PrimaryInkButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.expand = true,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final button = ElevatedButton(
      onPressed: isLoading ? null : onPressed,
      child: isLoading
          ? SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(palette.secondaryText),
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18, color: palette.onPrimaryInk),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: palette.onPrimaryInk,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
              ],
            ),
    );

    if (!expand) return button;
    return SizedBox(width: double.infinity, child: button);
  }
}

/// Secondary button: transparent background, 1px hairline border, 12px radius.
class SecondaryHairlineButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;

  const SecondaryHairlineButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expand = true,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final button = OutlinedButton(
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: palette.primaryText),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: palette.primaryText,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );

    if (!expand) return button;
    return SizedBox(width: double.infinity, child: button);
  }
}

/// Tonal add (+) action used in Grid / Catalog strips and section headers.
class TonalAddButton extends StatelessWidget {
  final VoidCallback onTap;
  final String? label;

  const TonalAddButton({
    super.key,
    required this.onTap,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.subtle,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
          padding: EdgeInsets.symmetric(
            horizontal: label != null ? 12 : 10,
            vertical: 8,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(IconlyLight.plus, size: 18, color: palette.primaryText),
              if (label != null) ...[
                const SizedBox(width: 6),
                Text(
                  label!,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: palette.primaryText,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Thin 2.5px monochrome progress/ratio bar for Bento grid & breakdown cards.
class ThinProgressBar extends StatelessWidget {
  final double progress;

  const ThinProgressBar({
    super.key,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final clamped = progress.isNaN || progress.isInfinite
        ? 0.0
        : progress.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: SizedBox(
        height: 2.5,
        width: double.infinity,
        child: ColoredBox(
          color: palette.subtle,
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: clamped,
            child: ColoredBox(color: palette.primaryText),
          ),
        ),
      ),
    );
  }
}

/// Consistent geometric rounded-square monogram avatar.
class MonochromeAvatar extends StatelessWidget {
  final String name;
  final double size;
  final bool inverted;

  const MonochromeAvatar({
    super.key,
    required this.name,
    this.size = 38,
    this.inverted = false,
  });

  String _initials(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '•';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length >= 2 &&
        parts[0].characters.isNotEmpty &&
        parts[1].characters.isNotEmpty) {
      return '${parts[0].characters.first}${parts[1].characters.first}'
          .toUpperCase();
    }
    return trimmed.characters.take(2).toString().toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: inverted ? palette.primaryText : palette.subtle,
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(
          color: inverted ? palette.primaryText : palette.border,
          width: 1,
        ),
      ),
      child: Text(
        _initials(name),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontSize: size * 0.34,
              fontWeight: FontWeight.w700,
              color: inverted ? palette.onPrimaryInk : palette.primaryText,
            ),
      ),
    );
  }
}

/// Editorial subtle section heading with optional trailing widget.
class MinimalSectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  const MinimalSectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.padding = const EdgeInsets.only(bottom: 10),
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: palette.secondaryText,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Indented 1px divider for grouped list items inside cards.
class IndentedHairlineDivider extends StatelessWidget {
  final double indent;

  const IndentedHairlineDivider({
    super.key,
    this.indent = 52,
  });

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: indent,
      color: context.palette.border,
    );
  }
}

/// Clean transparent centered empty state without card background.
class MinimalEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const MinimalEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(icon, size: 36, color: palette.secondaryText),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              PrimaryInkButton(
                label: actionLabel!,
                onPressed: onAction,
                expand: false,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class MinimalLoadingState extends StatelessWidget {
  final String label;

  const MinimalLoadingState({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(palette.primaryText),
              ),
            ),
            const SizedBox(height: 12),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
