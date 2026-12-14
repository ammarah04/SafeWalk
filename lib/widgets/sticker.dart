import 'package:flutter/material.dart';

import '../theme.dart';

// A card with a thick outline and a hard shadow (the "sticker" look)
class StickerCard extends StatelessWidget {
  final Widget child;
  final Color? color;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  const StickerCard({
    super.key,
    required this.child,
    this.color,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color ?? context.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: context.ink, width: 2),
          boxShadow: [
            BoxShadow(color: context.shadow, offset: const Offset(3, 4)),
          ],
        ),
        child: child,
      ),
    );
  }
}

// A small coloured label like "Walk companion"
class SmallTag extends StatelessWidget {
  final String text;
  final Color color;

  const SmallTag({super.key, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.ink, width: 1.5),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// A big pill button with an outline and a hard shadow
class StickerButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Color? color;
  final Color textColor;

  const StickerButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.color,
    this.textColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;

    return GestureDetector(
      onTap: onPressed,
      child: Container(
        height: 54,
        width: double.infinity,
        decoration: BoxDecoration(
          color: enabled ? (color ?? AppColors.primary) : context.line,
          borderRadius: BorderRadius.circular(27),
          border: Border.all(color: context.ink, width: 2),
          boxShadow: [
            BoxShadow(color: context.shadow, offset: const Offset(0, 4)),
          ],
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, color: textColor, size: 20),
              const SizedBox(width: 8),
            ],
            Text(
              label,
              style: TextStyle(
                color: textColor,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// A round button, like the back arrow
class CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color color;
  final double size;

  const CircleIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.color = AppColors.coral,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: context.ink, width: 2),
        ),
        child: Icon(icon, color: Colors.black87, size: size * 0.5),
      ),
    );
  }
}
