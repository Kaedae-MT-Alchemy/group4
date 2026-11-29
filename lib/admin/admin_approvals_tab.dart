import 'package:flutter/material.dart';

import '../learning/course_models.dart';
import '../learning/course_service.dart';
import '../theme/app_theme.dart';

/// Admin: courses that staff submitted and are waiting for a decision.
class AdminApprovalsTab extends StatelessWidget {
  const AdminApprovalsTab({super.key});

  Future<void> _preview(BuildContext context, Course c) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(c.title),
        content: SizedBox(
          width: 560,
          child: FutureBuilder<Course?>(
            future: CourseService.instance.getFullCourse(c.id),
            builder: (context, snap) {
              if (!snap.hasData) {
                return const SizedBox(
                    height: 80, child: Center(child: CircularProgressIndicator()));
              }
              final full = snap.data!;
              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(full.description),
                    const SizedBox(height: 8),
                    Text('Price: ${full.priceLabel} · Level: ${full.level} · '
                        'Owner: ${full.ownerName.isEmpty ? '-' : full.ownerName}',
                        style: const TextStyle(color: AppTheme.greyText, fontSize: 13)),
                    const SizedBox(height: 12),
                    for (final m in full.modules) ...[
                      Text(m.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                      for (final l in m.lessons)
                        Padding(
                          padding: const EdgeInsets.only(left: 12, top: 2),
                          child: Text(
                            '• ${l.title}  [${l.type}${l.url.isEmpty ? '' : ', has link'}]',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      const SizedBox(height: 8),
                    ],
                    Text('Quiz questions: ${full.questionCount}',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  Future<void> _reject(BuildContext context, Course c) async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject this course'),
        content: TextField(
          controller: reason,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
              hintText: 'Tell the owner what to change (they will see this)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Reject')),
        ],
      ),
    );
    final text = reason.text.trim();
    reason.dispose();
    if (ok != true) return;
    await CourseService.instance
        .rejectCourse(c, text.isEmpty ? 'Please review and resubmit.' : text);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Course>>(
      stream: CourseService.instance.pendingCourses(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const Text('Could not load. Are the Firestore rules published?');
        }
        if (!snap.hasData) {
          return const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator()));
        }
        final list = snap.data!;
        if (list.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Text('No courses are waiting for approval.',
                style: TextStyle(color: AppTheme.greyText)),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${list.length} waiting for approval',
                style: const TextStyle(
                    color: AppTheme.deepBlue, fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            for (final c in list)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE4E0E9)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.title,
                        style: const TextStyle(
                            color: AppTheme.deepBlue, fontSize: 17, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(
                      'By ${c.ownerName.isEmpty ? 'unknown' : c.ownerName} · ${c.category} · '
                      '${c.priceLabel} · ${c.moduleCount} modules · ${c.lessonCount} lessons',
                      style: const TextStyle(color: AppTheme.greyText, fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _preview(context, c),
                          icon: const Icon(Icons.visibility_outlined, size: 18),
                          label: const Text('Preview content'),
                        ),
                        ElevatedButton.icon(
                          onPressed: () => CourseService.instance.approveCourse(c),
                          icon: const Icon(Icons.check_circle_outline, size: 18),
                          label: const Text('Approve'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _reject(context, c),
                          icon: const Icon(Icons.cancel_outlined, size: 18),
                          label: const Text('Reject'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
