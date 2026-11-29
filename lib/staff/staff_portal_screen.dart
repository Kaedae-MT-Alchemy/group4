import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../admin/course_editor_screen.dart';
import '../auth/app_user.dart';
import '../auth/auth_provider.dart';
import '../auth/role_gate.dart';
import '../learning/course_models.dart';
import '../learning/course_service.dart';
import '../screens/course_player_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/main_app_bar.dart';

/// Portal for MT Alchemy employees (staff, role "trainer").
/// A staff member sees only their OWN courses and the learners enrolled in
/// them. Everything else (payments, store, users, enquiries) is admin-only,
/// and Firestore rules enforce that, not just these screens.
class StaffPortalScreen extends StatelessWidget {
  /// 0 = My Courses, 1 = My Learners
  final int initialTab;
  const StaffPortalScreen({super.key, this.initialTab = 0});

  @override
  Widget build(BuildContext context) {
    return RoleGate(
      allowed: const [UserRole.trainer, UserRole.admin],
      child: _StaffPortal(initialTab: initialTab),
    );
  }
}

class _StaffPortal extends StatefulWidget {
  final int initialTab;
  const _StaffPortal({required this.initialTab});

  @override
  State<_StaffPortal> createState() => _StaffPortalState();
}

class _StaffPortalState extends State<_StaffPortal> {
  late int _tab = widget.initialTab;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null) return const SizedBox.shrink();
    final first = user.name.trim().isEmpty ? 'there' : user.name.split(' ').first;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: const MainAppBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(26),
                  decoration: BoxDecoration(
                    color: AppTheme.deepBlue,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('EMPLOYEE PORTAL',
                          style: TextStyle(
                              color: AppTheme.softYellow,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2)),
                      const SizedBox(height: 8),
                      Text('Welcome, $first',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      const Text(
                        'Create your courses, send them for approval and follow '
                        'the learners enrolled in them.',
                        style: TextStyle(color: Colors.white70, height: 1.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  children: [
                    ChoiceChip(
                      label: const Text('My Courses'),
                      selected: _tab == 0,
                      onSelected: (_) => setState(() => _tab = 0),
                    ),
                    ChoiceChip(
                      label: const Text('My Learners'),
                      selected: _tab == 1,
                      onSelected: (_) => setState(() => _tab = 1),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_tab == 0) _MyCourses(uid: user.uid) else _MyLearners(uid: user.uid),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- courses
class _MyCourses extends StatelessWidget {
  final String uid;
  const _MyCourses({required this.uid});

  void _open(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  Future<void> _submit(BuildContext context, Course c) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await CourseService.instance.submitForApproval(c);
      messenger.showSnackBar(const SnackBar(
          content: Text('Sent to the admin for approval.')));
    } catch (e) {
      debugPrint('Submit failed: $e');
      messenger.showSnackBar(const SnackBar(
          content: Text('Could not submit. Check the Firestore rules.')));
    }
  }

  Future<void> _delete(BuildContext context, Course c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this course?'),
        content: Text('"${c.title}" will be removed. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) await CourseService.instance.deleteCourse(c.id);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Course>>(
      stream: CourseService.instance.ownedCourses(uid),
      builder: (context, snap) {
        if (snap.hasError) {
          return const Text('Could not load your courses. Are the Firestore rules published?');
        }
        if (!snap.hasData) {
          return const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator()));
        }
        final courses = snap.data!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: ElevatedButton.icon(
                onPressed: () => _open(context, const CourseEditorScreen()),
                icon: const Icon(Icons.add),
                label: const Text('New course'),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'A new course starts as a draft. Send it for approval when it is ready. '
              'Editing a published course sends it back to the admin before it goes live again.',
              style: TextStyle(color: AppTheme.greyText, fontSize: 12.5, height: 1.4),
            ),
            const SizedBox(height: 14),
            if (courses.isEmpty)
              const Text('You have no courses yet. Tap "New course" to start.',
                  style: TextStyle(color: AppTheme.greyText)),
            for (final c in courses) _courseCard(context, c),
          ],
        );
      },
    );
  }

  Widget _courseCard(BuildContext context, Course c) {
    final canSubmit = c.status == 'draft' || c.status == 'rejected';
    return Container(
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
          Row(
            children: [
              Expanded(
                child: Text(c.title,
                    style: const TextStyle(
                        color: AppTheme.deepBlue,
                        fontSize: 17,
                        fontWeight: FontWeight.w800)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: courseStatusColor(c.status).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(courseStatusLabel(c.status),
                    style: TextStyle(
                        color: courseStatusColor(c.status),
                        fontWeight: FontWeight.w700,
                        fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('${c.category} · ${c.priceLabel} · ${c.moduleCount} modules · ${c.lessonCount} lessons',
              style: const TextStyle(color: AppTheme.greyText, fontSize: 13)),
          if (c.status == 'rejected' && c.rejectionReason.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3F2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('Admin feedback: ${c.rejectionReason}',
                  style: const TextStyle(color: Color(0xFFB42318), fontSize: 13)),
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => _open(context, CourseEditorScreen(course: c)),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit'),
              ),
              OutlinedButton.icon(
                onPressed: () => _open(context, CoursePlayerScreen(courseId: c.id)),
                icon: const Icon(Icons.play_circle_outline, size: 18),
                label: const Text('Preview'),
              ),
              if (canSubmit)
                ElevatedButton.icon(
                  onPressed: () => _submit(context, c),
                  icon: const Icon(Icons.send_outlined, size: 18),
                  label: const Text('Submit for approval'),
                ),
              if (canSubmit)
                TextButton(
                  onPressed: () => _delete(context, c),
                  child: const Text('Delete'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------- learners
class _MyLearners extends StatelessWidget {
  final String uid;
  const _MyLearners({required this.uid});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Enrolment>>(
      stream: CourseService.instance.enrolmentsForOwner(uid),
      builder: (context, snap) {
        if (snap.hasError) {
          return const Text('Could not load learners. Are the Firestore rules published?');
        }
        if (!snap.hasData) {
          return const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator()));
        }
        final rows = snap.data!;
        final completed = rows.where((e) => e.status == 'completed' || e.certificateId.isNotEmpty).length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _stat('Learners enrolled', '${rows.length}'),
                _stat('Completed', '$completed'),
                _stat('Passed assessment', '${rows.where((e) => e.passed).length}'),
              ],
            ),
            const SizedBox(height: 16),
            if (rows.isEmpty)
              const Text('No learners yet. They appear here as soon as someone enrols in one of your courses.',
                  style: TextStyle(color: AppTheme.greyText)),
            if (rows.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE4E0E9)),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Learner')),
                      DataColumn(label: Text('Email')),
                      DataColumn(label: Text('Course')),
                      DataColumn(label: Text('Enrolled')),
                      DataColumn(label: Text('Progress')),
                      DataColumn(label: Text('Quiz')),
                      DataColumn(label: Text('Status')),
                    ],
                    rows: [
                      for (final e in rows)
                        DataRow(cells: [
                          DataCell(Text(e.learnerName.isEmpty ? '-' : e.learnerName)),
                          DataCell(Text(e.learnerEmail.isEmpty ? '-' : e.learnerEmail)),
                          DataCell(Text(e.courseTitle)),
                          DataCell(Text(e.enrolledAt == null ? '-' : formatDate(e.enrolledAt!))),
                          DataCell(Text('${e.progress}%')),
                          DataCell(Text(e.attempts == 0
                              ? 'Not taken'
                              : '${e.bestScore}% (${e.attempts} ${e.attempts == 1 ? 'try' : 'tries'})')),
                          DataCell(Text(e.certificateId.isNotEmpty
                              ? 'Certificate issued'
                              : (e.passed ? 'Passed' : (e.status == 'completed' ? 'Completed' : 'In progress')))),
                        ]),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _stat(String label, String value) => Container(
        width: 190,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE4E0E9)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value,
                style: const TextStyle(
                    color: AppTheme.deepBlue, fontSize: 26, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(color: AppTheme.greyText, fontSize: 13)),
          ],
        ),
      );
}
