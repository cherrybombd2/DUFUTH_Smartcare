import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class BrandMark extends StatelessWidget {
  static const String logoAssetPath = 'assets/branding/dufuth_logo.png';

  const BrandMark({
    super.key,
    this.compact = false,
  });

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final iconSize = compact ? 22.0 : 46.0;
    final badgeSize = compact ? 48.0 : 96.0;
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      label: 'DUFUTH SmartCare logo',
      image: true,
      child: RepaintBoundary(
        child: Column(
          children: [
            Container(
              width: badgeSize,
              height: badgeSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFFBFD9FF), Color(0xFFEAF3FF)],
                ),
                border: Border.all(color: Colors.white, width: compact ? 2 : 4),
              ),
              padding: EdgeInsets.all(compact ? 3 : 7),
              child: Image.asset(
                logoAssetPath,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => Icon(
                  Icons.local_hospital_rounded,
                  size: iconSize,
                  color: AppTheme.brandBlueDark,
                ),
              ),
            ),
            SizedBox(height: compact ? 8 : 18),
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                children: [
                  TextSpan(
                    text: 'DUFUTH',
                    style: (compact
                            ? textTheme.titleLarge
                            : textTheme.headlineSmall)
                        ?.copyWith(
                          color: AppTheme.brandBlueDark,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  TextSpan(
                    text: compact ? ' SmartCare' : '\nSmartCare',
                    style: (compact
                            ? textTheme.titleLarge
                            : textTheme.headlineSmall)
                        ?.copyWith(
                          color: const Color(0xFF4D6FA4),
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
