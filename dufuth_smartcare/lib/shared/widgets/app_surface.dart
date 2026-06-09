import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class AppSurfaceCard extends StatelessWidget {
  const AppSurfaceCard({
    super.key,
    required this.child,
    this.padding = AppTheme.cardPadding,
    this.color = AppTheme.surfaceCard,
    this.borderRadius,
    this.border,
    this.boxShadow = const [AppTheme.cardShadow],
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final BorderRadius? borderRadius;
  final BoxBorder? border;
  final List<BoxShadow> boxShadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: borderRadius ?? AppTheme.panelRadius,
        border: border,
        boxShadow: boxShadow,
      ),
      child: child,
    );
  }
}

class AppSectionCard extends StatelessWidget {
  const AppSectionCard({
    super.key,
    required this.title,
    required this.child,
    this.description,
    this.padding = AppTheme.cardPadding,
  });

  final String title;
  final String? description;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppSurfaceCard(
      padding: padding,
      color: const Color(0xFFF2F7FF),
      borderRadius: AppTheme.cardRadius,
      border: Border.all(color: AppTheme.borderMuted),
      boxShadow: const [],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: textTheme.titleMedium?.copyWith(
              fontSize: 15,
              color: AppTheme.brandBlueDark,
            ),
          ),
          if (description != null) ...[
            const SizedBox(height: AppTheme.space4),
            Text(
              description!,
              style: textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: AppTheme.space12),
          child,
        ],
      ),
    );
  }
}
