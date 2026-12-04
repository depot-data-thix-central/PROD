/// THIX · Blanc Dépoli — Verre dépoli lumineux partagé.
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:thix_id/core/theme/thix_design_policy.dart';

class GlassBox extends StatelessWidget {
  final Widget child;
  final double blur;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Border? border;
  final List<BoxShadow>? shadow;

  const GlassBox({
    super.key,
    required this.child,
    this.blur = ThixPolicy.glassBlur,
    this.borderRadius = ThixPolicy.rLg,
    this.padding = ThixPolicy.cardPadding,
    this.color,
    this.border,
    this.shadow,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      // Ombre portée HORS du clip (sinon elle serait rognée)
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow: shadow ?? ThixPolicy.shadowSoft,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
            child: Container(
              padding: padding,
              decoration: BoxDecoration(
                color: color ?? ThixPolicy.glassColor,
                borderRadius: BorderRadius.circular(borderRadius),
                border: border ?? Border.all(color: ThixPolicy.glassBorder),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
