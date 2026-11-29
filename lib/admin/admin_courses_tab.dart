import 'package:flutter/material.dart';

import '../learning/course_models.dart';
import '../learning/course_service.dart';
import '../theme/app_theme.dart';
import 'course_editor_screen.dart';

/// Course management (brief 4.31): create, edit, delete, publish/unpublish,
/// archive, see enrolments. Status flow: Draft -> Published -> Archived.
class AdminCoursesTab extends StatefulWidget {
  const AdminCoursesTab({super.key});

  @override
  State<AdminCoursesTab> createState() => _AdminCoursesTabState();
}

class _AdminCoursesTabState extends State<AdminCoursesTab> {
  late final Stream<List<Course>> _courses;
  late final Stream<Map<String, int>> _counts;
  bool _seeding = false;

  @override
  void initState() {
    super.initState();
    _courses = CourseService.instance.allCourses();
    _counts = CourseService.instance.enrolmentCounts();
  }

  void _snack(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _edit([Course? c]) async {
    // The editor needs the protected content too (lessons and quiz).
    Course? full = c;
    if (c != null) {
      try {
        full = await CourseService.instance.getFullCourse(c.id) ?? c;
      } catch (_) {
        full = c;
      }
    }
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CourseEditorScreen(course: full)),
    );
  }

  Future<void> _run(Future<void> Function() action, String ok) async {
    try {
      await action();
      _snack(ok);
    } catch (e) {
      debugPrint('Course action failed: $e');
      _snack('That did not work. Check the Firestore rules.');
    }
  }

  Future<void> _delete(Course c) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this course?'),
        content: Text(
            '"${c.title}" will be removed permanently. Learners who already enrolled keep their progress records. Consider archiving instead.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (yes == true) {
      await _run(() => CourseService.instance.deleteCourse(c.id), 'Course deleted.');
    }
  }

  Future<void> _loadSamples() async {
    setState(() => _seeding = true);
    await _run(CourseService.instance.loadSampleCourses, 'Sample courses loaded.');
    if (mounted) setState(() => _seeding = false);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Course>>(
      stream: _courses,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return const Text('Courses could not be loaded. Are the rules published?');
        }
        final courses = snap.data ?? const <Course>[];

        return StreamBuilder<Map<String, int>>(
          stream: _counts,
          builder: (context, countSnap) {
            final counts = countSnap.data ?? const <String, int>{};
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('${courses.length} courses',
                        style: const TextStyle(
                            color: AppTheme.deepBlue,
                            fontSize: 20,
                            fontWeight: FontWeight.w800)),
                    ElevatedButton.icon(
                      onPressed: () => _edit(),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add course'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _seeding ? null : _loadSamples,
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: Text(_seeding ? 'Loading…' : 'Load sample courses'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (courses.isEmpty)
                  const Text('No courses yet. Add one, or load the samples.')
                else
                  for (final c in courses) _row(c, counts[c.id] ?? 0),
              ],
            );
          },
        );
      },
    );
  }

  Widget _row(Course c, int enrolments) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE4E0E9)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.title,
                    style: const TextStyle(
                        color: AppTheme.deepBlue,
                        fontSize: 16,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(
                  '${c.category} · ${c.moduleCount} modules · ${c.lessonCount} lessons · ${c.priceLabel} · ${c.questionCount == 0 ? 'no assessment' : '${c.questionCount} questions'} · $enrolments enrolled',
                  style: const TextStyle(color: AppTheme.greyText, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: (c.status == 'published'
                      ? const Color(0xFF4C7A6B)
                      : (c.status == 'draft'
                          ? const Color(0xFFB7791F)
                          : AppTheme.greyText))
                  .withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              c.status[0].toUpperCase() + c.status.substring(1),
              style: TextStyle(
                color: c.status == 'published'
                    ? const Color(0xFF4C7A6B)
                    : (c.status == 'draft'
                        ? const Color(0xFFB7791F)
                        : AppTheme.greyText),
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              switch (v) {
                case 'edit':
                  _edit(c);
                  break;
                case 'publish':
                  _run(() => CourseService.instance.setCourseStatus(c.id, 'published'),
                      'Course published.');
                  break;
                case 'unpublish':
                  _run(() => CourseService.instance.setCourseStatus(c.id, 'draft'),
                      'Course moved to draft.');
                  break;
                case 'archive':
                  _run(() => CourseService.instance.setCourseStatus(c.id, 'archived'),
                      'Course archived.');
                  break;
                case 'delete':
                  _delete(c);
                  break;
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Text('Edit')),
              if (c.status != 'published')
                const PopupMenuItem(value: 'publish', child: Text('Publish')),
              if (c.status == 'published')
                const PopupMenuItem(value: 'unpublish', child: Text('Unpublish (draft)')),
              if (c.status != 'archived')
                const PopupMenuItem(value: 'archive', child: Text('Archive')),
              const PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
    );
  }
}
