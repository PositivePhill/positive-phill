import 'dart:ui';

import 'package:flutter/material.dart';

/// Frosted panel used on Home. The blur filter is created once and reused.
class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.borderRadius = 16,
    this.fill,
    this.gradient,
    this.borderColor,
    this.borderWidth = 1,
    this.padding,
    this.boxShadow,
    this.shape = BoxShape.rectangle,
  });

  /// Shared by every glass surface so the filter is not rebuilt each frame.
  static final ImageFilter blur = ImageFilter.blur(sigmaX: 14, sigmaY: 14);

  final Widget child;
  final double borderRadius;
  final Color? fill;
  final Gradient? gradient;
  final Color? borderColor;
  final double borderWidth;
  final EdgeInsetsGeometry? padding;
  final List<BoxShadow>? boxShadow;
  final BoxShape shape;

  @override
  Widget build(BuildContext context) {
    final radius =
        shape == BoxShape.circle ? null : BorderRadius.circular(borderRadius);
    final border = Border.all(
      color: borderColor ?? Colors.white.withValues(alpha: 0.30),
      width: borderWidth,
    );

    final frosted = BackdropFilter(
      filter: blur,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: gradient == null ? fill : null,
          gradient: gradient,
          borderRadius: radius,
          shape: shape,
          border: border,
        ),
        child:
            padding == null ? child : Padding(padding: padding!, child: child),
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        shape: shape,
        boxShadow: boxShadow,
      ),
      child: shape == BoxShape.circle
          ? ClipOval(child: frosted)
          : ClipRRect(borderRadius: radius!, child: frosted),
    );
  }
}
