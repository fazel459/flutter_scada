import 'package:flutter/material.dart';

/// A styled hover card that uses Flutter's built-in [Tooltip] widget.
/// Shows English title and Persian subtitle in a compact card when hovering
/// over collapsed sidebar icons.
class SidebarHoverCard extends StatelessWidget {
  final Widget child;
  final String title;
  final String subtitle;
  final Color accentColor;
  final Color textColor;
  final Color backgroundColor;

  const SidebarHoverCard({
    super.key,
    required this.child,
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.textColor,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: '$title\n$subtitle',
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      textStyle: TextStyle(
        color: textColor,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.4,
      ),
      preferBelow: false,
      verticalOffset: 24,
      waitDuration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.only(right: 8),
      child: child,
    );
  }
}
