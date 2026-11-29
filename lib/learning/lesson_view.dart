import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'course_models.dart';
import 'youtube_lesson.dart';

/// Shows one lesson. Each content type is its own small widget, so a new
/// type (quiz, slides, live session...) is one `case` plus one widget.
class LessonContent extends StatelessWidget {
  final Lesson lesson;
  final String posterImage;
  final bool tall;

  /// Called once when a YouTube lesson video finishes playing.
  final VoidCallback? onVideoEnded;

  const LessonContent({
    super.key,
    required this.lesson,
    required this.posterImage,
    this.tall = true,
    this.onVideoEnded,
  });

  @override
  Widget build(BuildContext context) {
    switch (lesson.type) {
      case 'video':
        final id = youtubeIdFrom(lesson.url);
        if (id != null) {
          // Plays inside the page. Description text sits underneath.
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              YoutubeLesson(
                key: ValueKey('yt_$id'),
                videoId: id,
                link: lesson.url,
                onEnded: onVideoEnded,
              ),
              const SizedBox(height: 16),
              _TextBlock(lesson: lesson),
            ],
          );
        }
        return _VideoBlock(lesson: lesson, poster: posterImage, tall: tall);
      case 'pdf':
        return _FileBlock(
          icon: Icons.picture_as_pdf_outlined,
          label: 'PDF resource',
          lesson: lesson,
        );
      case 'audio':
        return _FileBlock(
          icon: Icons.headphones_rounded,
          label: 'Audio lesson',
          lesson: lesson,
        );
      case 'link':
        return _FileBlock(
          icon: Icons.link_rounded,
          label: 'External resource',
          lesson: lesson,
        );
      case 'image':
        return _ImageBlock(lesson: lesson);
      default:
        return _TextBlock(lesson: lesson);
    }
  }
}

class _VideoBlock extends StatelessWidget {
  final Lesson lesson;
  final String poster;
  final bool tall;
  const _VideoBlock(
      {required this.lesson, required this.poster, required this.tall});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          height: tall ? 340 : 210,
          decoration: BoxDecoration(
            color: AppTheme.deepBlue,
            borderRadius: BorderRadius.circular(24),
            image: DecorationImage(
              image: AssetImage(poster),
              fit: BoxFit.cover,
              opacity: 0.45,
            ),
          ),
          child: Center(
            child: Container(
              width: 76,
              height: 76,
              decoration: const BoxDecoration(
                color: AppTheme.softYellow,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.play_arrow,
                  color: AppTheme.deepBlue, size: 42),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          lesson.url.isEmpty
              ? 'Video lesson · ${lesson.minutes} min (video file not uploaded yet)'
              : 'Video lesson · ${lesson.minutes} min',
          style: const TextStyle(color: AppTheme.greyText, fontSize: 12),
        ),
        const SizedBox(height: 16),
        _TextBlock(lesson: lesson),
      ],
    );
  }
}

/// Shows lesson text. Lessons written in the standard layout (an
/// introduction, then KEY IDEAS, TRY THIS and REFLECT) are drawn as cards;
/// any other text (for example typed in the course editor) is shown as
/// plain paragraphs.
class _TextBlock extends StatelessWidget {
  final Lesson lesson;
  const _TextBlock({required this.lesson});

  static const _headings = ['KEY IDEAS', 'TRY THIS', 'REFLECT'];

  @override
  Widget build(BuildContext context) {
    final text = lesson.body.trim();
    if (text.isEmpty) {
      return Text('Lesson content will appear here.',
          style: Theme.of(context).textTheme.bodyLarge);
    }

    // Split into: intro + named sections.
    final sections = <String, List<String>>{};
    final intro = <String>[];
    String? current;
    for (final raw in text.split('\n')) {
      final line = raw.trim();
      if (_headings.contains(line)) {
        current = line;
        sections[current] = [];
      } else if (line.isEmpty) {
        continue;
      } else if (current == null) {
        intro.add(line);
      } else {
        sections[current]!.add(line);
      }
    }

    if (sections.isEmpty) {
      return Text(text, style: Theme.of(context).textTheme.bodyLarge);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (intro.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Text(
              intro.join('\n\n'),
              style: const TextStyle(
                  fontSize: 17, height: 1.65, color: Color(0xFF1D2939)),
            ),
          ),
        if (sections['KEY IDEAS'] != null)
          _LessonCard(
            icon: Icons.lightbulb_outline_rounded,
            title: 'Key ideas',
            color: AppTheme.purple,
            background: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final line in sections['KEY IDEAS']!)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 3, right: 10),
                          child: Icon(Icons.check_circle_rounded,
                              size: 18, color: AppTheme.purple),
                        ),
                        Expanded(
                          child: Text(
                            line.startsWith('• ') ? line.substring(2) : line,
                            style: const TextStyle(fontSize: 15.5, height: 1.55),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        if (sections['TRY THIS'] != null)
          _LessonCard(
            icon: Icons.edit_note_rounded,
            title: 'Try this',
            color: const Color(0xFF8A6A00),
            background: AppTheme.softYellow.withValues(alpha: 0.22),
            child: Text(sections['TRY THIS']!.join('\n'),
                style: const TextStyle(fontSize: 15.5, height: 1.55)),
          ),
        if (sections['REFLECT'] != null)
          _LessonCard(
            icon: Icons.psychology_alt_outlined,
            title: 'Reflect',
            color: AppTheme.deepBlue,
            background: AppTheme.purple.withValues(alpha: 0.08),
            child: Text(sections['REFLECT']!.join('\n'),
                style: const TextStyle(
                    fontSize: 15.5, height: 1.55, fontStyle: FontStyle.italic)),
          ),
      ],
    );
  }
}

class _LessonCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final Color background;
  final Widget child;
  const _LessonCard({
    required this.icon,
    required this.title,
    required this.color,
    required this.background,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE4E0E9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(width: 8),
              Text(
                title.toUpperCase(),
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _ImageBlock extends StatelessWidget {
  final Lesson lesson;
  const _ImageBlock({required this.lesson});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (lesson.url.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.network(
              lesson.url,
              errorBuilder: (_, _, _) => const SizedBox(
                height: 120,
                child: Center(child: Text('Image could not be loaded.')),
              ),
            ),
          ),
        const SizedBox(height: 12),
        _TextBlock(lesson: lesson),
      ],
    );
  }
}

class _FileBlock extends StatelessWidget {
  final IconData icon;
  final String label;
  final Lesson lesson;
  const _FileBlock(
      {required this.icon, required this.label, required this.lesson});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE4E0E9)),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppTheme.purple.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: AppTheme.purple, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 16)),
                    const SizedBox(height: 4),
                    Text(
                      lesson.url.isEmpty
                          ? 'File not uploaded yet.'
                          : lesson.url,
                      style: const TextStyle(
                          color: AppTheme.greyText, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _TextBlock(lesson: lesson),
      ],
    );
  }
}
