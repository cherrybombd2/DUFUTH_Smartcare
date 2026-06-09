import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class AdminPageHeader extends StatelessWidget {
  const AdminPageHeader({
    super.key,
    required this.title,
    required this.description,
    this.icon,
    this.assetPath,
    this.iconTint = const Color(0xFFEAF2FF),
  }) : assert(
         icon != null || assetPath != null,
         'Either icon or assetPath must be provided.',
       );

  final String title;
  final String description;
  final IconData? icon;
  final String? assetPath;
  final Color iconTint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: iconTint,
              borderRadius: BorderRadius.circular(18),
            ),
            child: assetPath != null
                ? Padding(
                    padding: const EdgeInsets.all(8),
                    child: Image.asset(
                      assetPath!,
                      fit: BoxFit.contain,
                    ),
                  )
                : Icon(
                    icon,
                    color: AppTheme.brandBlue,
                    size: 28,
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.brandBlueDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
