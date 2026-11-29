import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// One photo with a description for screen readers.
class PhotoSpec {
  final String asset; // file name inside assets/images/
  final String alt; // what the photo shows
  const PhotoSpec(this.asset, this.alt);
}

/// A rounded photo. If the file is ever missing it shows a plain block
/// instead of crashing.
class PhotoFrame extends StatelessWidget {
  final PhotoSpec photo;
  final double aspectRatio;
  final double radius;

  const PhotoFrame({
    super.key,
    required this.photo,
    this.aspectRatio = 16 / 10,
    this.radius = 18,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: Image.asset(
          'assets/images/${photo.asset}',
          fit: BoxFit.cover,
          semanticLabel: photo.alt,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, _, _) => Container(
            color: AppTheme.deepBlue.withValues(alpha: 0.08),
            alignment: Alignment.center,
            child: const Icon(Icons.image_outlined,
                color: AppTheme.greyText, size: 36),
          ),
        ),
      ),
    );
  }
}

/// Two or three photos side by side on wide screens, stacked on phones.
/// (The photos are small files, so they are shown at modest widths to stay
/// sharp.)
class PhotoRow extends StatelessWidget {
  final List<PhotoSpec> photos;
  const PhotoRow({super.key, required this.photos});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 26),
      child: LayoutBuilder(
        builder: (context, c) {
          if (c.maxWidth < 640) {
            return Column(
              children: [
                for (final p in photos)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: PhotoFrame(photo: p),
                  ),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < photos.length; i++) ...[
                if (i > 0) const SizedBox(width: 14),
                Expanded(child: PhotoFrame(photo: photos[i])),
              ],
            ],
          );
        },
      ),
    );
  }
}
