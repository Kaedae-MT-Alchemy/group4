import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The MT Alchemy logo (indigo tile with the gold "MT Alchemy" lettering).
///
/// Files used (both in assets/images/):
///  - mt_alchemy_logo.png : full logo on its indigo background
///  - mt_alchemy_mark.png : gold lettering on a transparent background,
///    for placing on top of any dark panel
class BrandLogo extends StatelessWidget {
  /// Width and height of the logo.
  final double size;

  /// Corner radius of the indigo tile (ignored when [circle] is true).
  final double radius;

  /// Crop the logo into a circle (used for small avatars).
  final bool circle;

  const BrandLogo({
    super.key,
    this.size = 42,
    this.radius = 12,
    this.circle = false,
  });

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      'assets/images/mt_alchemy_logo.png',
      width: size,
      height: size,
      fit: BoxFit.cover,
      semanticLabel: 'MT Alchemy logo',
      filterQuality: FilterQuality.medium,
      // If the file is ever missing, show a plain tile instead of crashing.
      errorBuilder: (_, _, _) => Container(
        width: size,
        height: size,
        color: AppTheme.deepBlue,
        alignment: Alignment.center,
        child: Text(
          'MT',
          style: TextStyle(
            color: AppTheme.softYellow,
            fontWeight: FontWeight.w900,
            fontSize: size * 0.36,
          ),
        ),
      ),
    );

    return circle
        ? ClipOval(child: image)
        : ClipRRect(borderRadius: BorderRadius.circular(radius), child: image);
  }
}

/// Gold "MT Alchemy" lettering with a transparent background. Use it on top
/// of an indigo or dark panel.
class BrandMark extends StatelessWidget {
  final double size;
  const BrandMark({super.key, this.size = 120});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/mt_alchemy_mark.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      semanticLabel: 'MT Alchemy logo',
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) => Icon(
        Icons.auto_awesome_rounded,
        color: AppTheme.softYellow,
        size: size * 0.5,
      ),
    );
  }
}
