import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../theme/app_theme.dart';

/// Returns the 11-character video id from a YouTube link, or null.
/// Accepts watch?v=, youtu.be/, /embed/, /shorts/ and a bare id.
String? youtubeIdFrom(String url) {
  final u = url.trim();
  if (u.isEmpty) return null;
  final m = RegExp(
    r'(?:youtu\.be/|youtube\.com/(?:watch\?(?:.*&)?v=|embed/|shorts/|live/)|youtube-nocookie\.com/embed/)([A-Za-z0-9_-]{11})',
  ).firstMatch(u);
  if (m != null) return m.group(1);
  if (RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(u)) return u;
  return null;
}

/// A YouTube video that plays INSIDE the lesson page (no leaving the site).
/// Calls [onEnded] once when the video finishes, so the lesson can be marked
/// complete automatically.
class YoutubeLesson extends StatefulWidget {
  final String videoId;
  final String link; // the original link, shown as a fallback
  final VoidCallback? onEnded;

  const YoutubeLesson({
    super.key,
    required this.videoId,
    required this.link,
    this.onEnded,
  });

  @override
  State<YoutubeLesson> createState() => _YoutubeLessonState();
}

class _YoutubeLessonState extends State<YoutubeLesson> {
  late final YoutubePlayerController _controller;
  bool _endedFired = false;

  @override
  void initState() {
    super.initState();
    _controller = YoutubePlayerController.fromVideoId(
      videoId: widget.videoId,
      autoPlay: false,
      params: const YoutubePlayerParams(showFullscreenButton: true),
    );
  }

  @override
  void dispose() {
    _controller.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // A compact player (about 620 px wide) so the lesson text below stays
        // within reach and the page is easy to scroll.
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: YoutubePlayer(controller: _controller, aspectRatio: 16 / 9),
          ),
        ),
        // Watches the player state; fires onEnded once when the video ends.
        YoutubeValueBuilder(
          controller: _controller,
          builder: (context, value) {
            if (value.playerState == PlayerState.ended && !_endedFired) {
              _endedFired = true;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) widget.onEnded?.call();
              });
            }
            return const SizedBox.shrink();
          },
        ),
        const SizedBox(height: 8),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Video not playing? Open it on YouTube: ',
                style: TextStyle(color: AppTheme.greyText, fontSize: 12)),
            SelectableText(widget.link,
                style: const TextStyle(color: AppTheme.purple, fontSize: 12)),
          ],
        ),
      ],
    );
  }
}
