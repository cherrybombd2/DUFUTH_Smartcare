import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'app_surface.dart';

class AppStatusBanner extends StatelessWidget {
  const AppStatusBanner({
    super.key,
    required this.message,
    this.isError = false,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isError ? AppTheme.dangerSoft : AppTheme.successSoft,
        borderRadius: BorderRadius.circular(AppTheme.radius16),
      ),
      child: Text(
        message,
        style: TextStyle(
          color: isError ? AppTheme.danger : AppTheme.success,
        ),
      ),
    );
  }
}

class AppErrorView extends StatelessWidget {
  const AppErrorView({
    super.key,
    required this.message,
    required this.onRetry,
    this.title = 'Something went wrong',
  });

  final String title;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: AppSurfaceCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: AppTheme.danger,
                size: 42,
                semanticLabel: 'Error',
              ),
              const SizedBox(height: AppTheme.space12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppTheme.brandBlueDark,
                ),
              ),
              const SizedBox(height: AppTheme.space8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textMuted,
                ),
              ),
              const SizedBox(height: AppTheme.space16),
              FilledButton(
                onPressed: onRetry,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AppEmptyView extends StatelessWidget {
  const AppEmptyView({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.inbox_rounded,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return AppSurfaceCard(
      child: Column(
        children: [
          Icon(
            icon,
            size: 42,
            color: AppTheme.brandBlue,
            semanticLabel: title,
          ),
          const SizedBox(height: AppTheme.space12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppTheme.brandBlueDark,
            ),
          ),
          const SizedBox(height: AppTheme.space8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class AppLoadingView extends StatelessWidget {
  const AppLoadingView({
    super.key,
    this.label = 'Loading',
    this.showCard = true,
  });

  final String label;
  final bool showCard;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          width: 32,
          height: 32,
          child: CircularProgressIndicator(strokeWidth: 3),
        ),
        const SizedBox(height: AppTheme.space12),
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppTheme.textMuted,
          ),
        ),
      ],
    );

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: showCard ? AppSurfaceCard(child: content) : content,
      ),
    );
  }
}

class AppSkeletonList extends StatelessWidget {
  const AppSkeletonList({
    super.key,
    this.itemCount = 3,
  });

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: AppTheme.pagePadding,
      itemCount: itemCount,
      separatorBuilder: (_, __) => const SizedBox(height: AppTheme.space16),
      itemBuilder: (context, index) => const AppSurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SkeletonLine(widthFactor: 0.45, height: 18),
            SizedBox(height: AppTheme.space12),
            _SkeletonLine(widthFactor: 1, height: 14),
            SizedBox(height: AppTheme.space8),
            _SkeletonLine(widthFactor: 0.72, height: 14),
            SizedBox(height: AppTheme.space16),
            _SkeletonLine(widthFactor: 0.35, height: 40),
          ],
        ),
      ),
    );
  }
}

class _SkeletonLine extends StatelessWidget {
  const _SkeletonLine({
    required this.widthFactor,
    required this.height,
  });

  final double widthFactor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: widthFactor,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xFFE6EDF8),
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }
}
