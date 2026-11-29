import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/auth_provider.dart';
import '../employer/employer_models.dart';
import '../employer/employer_service.dart';
import '../learning/course_models.dart';
import '../learning/course_service.dart';
import '../payments/payment_models.dart';
import '../payments/payment_service.dart';
import '../theme/app_theme.dart';
import '../widgets/main_app_bar.dart';
import '../widgets/stat_card.dart';
import 'certificate_screen.dart';
import 'course_player_screen.dart';
import 'courses_screen.dart';
import 'digital_library_screen.dart';
import 'my_orders_screen.dart';
import 'my_payments_screen.dart';
import 'store_screen.dart';

typedef _Snap = AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>>;

/// Home / dashboard for Individual Learners (brief Page 10).
/// Numbers come from Firestore: `enrolments` and `orders` where uid == me.
class LearnerHomeScreen extends StatefulWidget {
  const LearnerHomeScreen({super.key});

  @override
  State<LearnerHomeScreen> createState() => _LearnerHomeScreenState();
}

class _LearnerHomeScreenState extends State<LearnerHomeScreen> {
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _enrolments;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _orders;
  late final Stream<List<AssignmentRecord>> _assigned;
  late final Stream<List<NotificationRecord>> _notes;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    final uid = user?.uid ?? '';
    final email = (user?.email ?? '').toLowerCase();
    _assigned = EmployerService.instance.assignmentsForEmployee(email);
    _notes = EmployerService.instance.notificationsFor(email);
    // If an employer added this e-mail as an employee, mark them Active.
    EmployerService.instance.linkAccount(uid, email);
    final db = FirebaseFirestore.instance;
    _enrolments =
        db.collection('enrolments').where('uid', isEqualTo: uid).snapshots();
    _orders = db.collection('orders').where('uid', isEqualTo: uid).snapshots();
  }

  List<Map<String, dynamic>> _docs(_Snap snap) {
    if (snap.hasError) debugPrint('Dashboard query error: ${snap.error}');
    return snap.data?.docs.map((d) => d.data()).toList() ?? [];
  }

  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  int _tab = 0;
  static const _tabNames = ['My learning', 'Certificates', 'Purchases', 'Account'];

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final name = (user?.name ?? '').trim();
    final first = name.isEmpty ? 'there' : name.split(' ').first;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F5FA),
      appBar: const MainAppBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _enrolments,
              builder: (context, snap) {
                final enrolments = _docs(snap);
                final completed =
                    enrolments.where((e) => e['status'] == 'completed').toList();
                final inProgress = enrolments
                    .where((e) => e['status'] != 'completed')
                    .toList()
                  ..sort((a, b) => ((b['progress'] ?? 0) as num)
                      .compareTo((a['progress'] ?? 0) as num));
                final hours = enrolments.fold<double>(
                  0,
                  (total, e) => total + ((e['learningHours'] ?? 0) as num),
                );
                final average = enrolments.isEmpty
                    ? 0.0
                    : enrolments.fold<double>(
                            0, (t, e) => t + ((e['progress'] ?? 0) as num)) /
                        enrolments.length;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _header(first, average, enrolments.length, inProgress.length,
                        completed.length, hours),
                    const SizedBox(height: 20),
                    _tabBar(),
                    const SizedBox(height: 18),
                    if (_tab == 0)
                      ..._learningTab(enrolments, inProgress)
                    else if (_tab == 1)
                      _achievementsCard(completed, hours)
                    else if (_tab == 2) ...[
                      _ordersCard(),
                      const SizedBox(height: 16),
                      _paymentsCard(),
                    ] else
                      _profileCard(),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'GOOD MORNING';
    if (h < 18) return 'GOOD AFTERNOON';
    return 'GOOD EVENING';
  }

  // ---- notifications from an employer -------------------------------------
  Widget _notificationsCard() {
    return StreamBuilder<List<NotificationRecord>>(
      stream: _notes,
      builder: (context, snap) {
        final unread = (snap.data ?? const <NotificationRecord>[])
            .where((n) => !n.read)
            .take(3)
            .toList();
        if (unread.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 20),
          child: DashCard(
            title: 'Notifications',
            child: Column(
              children: [
                for (final n in unread)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.notifications_active_outlined,
                        color: AppTheme.purple),
                    title: Text(n.title,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(n.body),
                    trailing: TextButton(
                      onPressed: () =>
                          EmployerService.instance.markRead(n.id),
                      child: const Text('Dismiss'),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ---- courses assigned by an employer ------------------------------------
  Widget _assignedCard() {
    return StreamBuilder<List<AssignmentRecord>>(
      stream: _assigned,
      builder: (context, snap) {
        final items = snap.data ?? const <AssignmentRecord>[];
        if (items.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 20),
          child: DashCard(
            title: 'Assigned by your employer',
            child: Column(
              children: [
                for (final a in items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(a.courseTitle,
                                  style: const TextStyle(
                                      color: AppTheme.deepBlue,
                                      fontWeight: FontWeight.w800)),
                              const SizedBox(height: 3),
                              Text(
                                a.deadline == null
                                    ? 'No deadline'
                                    : 'Due ${formatDate(a.deadline!)}${a.overdue ? ' (overdue)' : ''}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: a.overdue
                                      ? const Color(0xFFD92D20)
                                      : AppTheme.greyText,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: a.progress / 100,
                                  minHeight: 8,
                                  backgroundColor: const Color(0xFFEDEAF4),
                                  color: AppTheme.purple,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Text('${a.progress}%',
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: a.completed ? null : () => _openAssigned(a),
                          child: Text(a.completed
                              ? 'Completed'
                              : (a.progress == 0 ? 'Start' : 'Continue')),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openAssigned(AssignmentRecord a) async {
    final me = context.read<AuthProvider>().user;
    final uid = me?.uid;
    final messenger = ScaffoldMessenger.of(context);
    if (uid == null) return;
    try {
      final course = await CourseService.instance.getCourse(a.courseId);
      if (course == null) {
        messenger.showSnackBar(
            const SnackBar(content: Text('This course is no longer available.')));
        return;
      }
      await CourseService.instance.enrolFromAssignment(course, uid, a.id,
          learnerName: me?.name ?? '', learnerEmail: me?.email ?? '');
      if (!mounted) return;
      _open(CoursePlayerScreen(courseId: a.courseId));
    } catch (e) {
      debugPrint('Open assigned course failed: $e');
      messenger.showSnackBar(
          const SnackBar(content: Text('Could not open the course. Please try again.')));
    }
  }

  // ---- header with the overall progress ring -----------------------------
  Widget _header(String first, double average, int enrolled, int running,
      int done, double hours) {
    Widget pill(IconData icon, String text) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: AppTheme.deepBlue.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: AppTheme.deepBlue),
              const SizedBox(width: 6),
              Text(text,
                  style: const TextStyle(
                      fontSize: 12.5, fontWeight: FontWeight.w700)),
            ],
          ),
        );

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(_greeting(),
            style: const TextStyle(
                color: AppTheme.purple,
                fontWeight: FontWeight.w800,
                fontSize: 12,
                letterSpacing: 1.4)),
        const SizedBox(height: 6),
        Text('Hello, $first',
            style: const TextStyle(
                color: AppTheme.deepBlue,
                fontSize: 28,
                fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        const Text('Here is where your learning stands today.',
            style: TextStyle(color: AppTheme.greyText)),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            pill(Icons.menu_book_outlined, '$enrolled enrolled'),
            pill(Icons.timelapse_rounded, '$running in progress'),
            pill(Icons.verified_outlined, '$done completed'),
            pill(Icons.schedule_rounded,
                '${hours.toStringAsFixed(hours % 1 == 0 ? 0 : 1)} learning hrs'),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          children: [
            TextButton.icon(
              onPressed: () => _open(const CoursesScreen()),
              icon: const Icon(Icons.school_outlined, size: 18),
              label: const Text('Browse courses'),
            ),
            TextButton.icon(
              onPressed: () => _open(const StoreScreen()),
              icon: const Icon(Icons.storefront_outlined, size: 18),
              label: const Text('Visit store'),
            ),
          ],
        ),
      ],
    );

    final ring = _ProgressRing(value: average / 100, size: 120);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFE4E0E9)),
      ),
      child: LayoutBuilder(builder: (context, c) {
        if (c.maxWidth < 640) {
          return Column(children: [ring, const SizedBox(height: 18), text]);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [Expanded(child: text), const SizedBox(width: 24), ring],
        );
      }),
    );
  }

  // ---- tab bar ----------------------------------------------------------
  Widget _tabBar() {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppTheme.deepBlue.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          for (var i = 0; i < _tabNames.length; i++)
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => setState(() => _tab = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _tab == i ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: _tab == i
                        ? const [
                            BoxShadow(
                                color: Color(0x14000000),
                                blurRadius: 8,
                                offset: Offset(0, 2))
                          ]
                        : null,
                  ),
                  child: Text(
                    _tabNames[i],
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: _tab == i ? FontWeight.w800 : FontWeight.w600,
                      color: _tab == i ? AppTheme.deepBlue : AppTheme.greyText,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ---- "My learning" tab --------------------------------------------------
  List<Widget> _learningTab(
      List<Map<String, dynamic>> all, List<Map<String, dynamic>> running) {
    final sorted = [...all]
      ..sort((a, b) => ((b['progress'] ?? 0) as num)
          .compareTo((a['progress'] ?? 0) as num));

    return [
      _resumeCard(running.isEmpty ? null : running.first),
      const SizedBox(height: 22),
      if (sorted.isNotEmpty) ...[
        const Text('All my courses',
            style: TextStyle(
                color: AppTheme.deepBlue,
                fontSize: 17,
                fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        for (final e in sorted) _courseRow(e),
      ],
      _notificationsCard(),
      _assignedCard(),
    ];
  }

  Widget _resumeCard(Map<String, dynamic>? active) {
    if (active == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(26),
        decoration: BoxDecoration(
          color: AppTheme.softYellow.withValues(alpha: 0.28),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          children: [
            const Icon(Icons.rocket_launch_outlined,
                size: 36, color: AppTheme.deepBlue),
            const SizedBox(height: 10),
            const Text('Start your first course',
                style: TextStyle(
                    color: AppTheme.deepBlue,
                    fontSize: 18,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('Courses you enrol in appear here with your progress.',
                style: TextStyle(color: AppTheme.greyText)),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () => _open(const CoursesScreen()),
              child: const Text('Browse courses'),
            ),
          ],
        ),
      );
    }
    final progress =
        (((active['progress'] ?? 0) as num).toDouble()).clamp(0, 100).toDouble();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppTheme.deepBlue,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: AppTheme.softYellow,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.play_arrow_rounded,
                color: AppTheme.deepBlue, size: 34),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('PICK UP WHERE YOU LEFT OFF',
                    style: TextStyle(
                        color: AppTheme.softYellow,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2)),
                const SizedBox(height: 4),
                Text('${active['courseTitle'] ?? 'Your course'}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress / 100,
                    minHeight: 7,
                    backgroundColor: Colors.white24,
                    color: AppTheme.softYellow,
                  ),
                ),
                const SizedBox(height: 6),
                Text('${progress.round()}% complete',
                    style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 14),
          ElevatedButton(
            onPressed: () => _open(
                CoursePlayerScreen(courseId: '${active['courseId'] ?? ''}')),
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.softYellow,
                foregroundColor: AppTheme.deepBlue),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
  }

  Widget _courseRow(Map<String, dynamic> e) {
    final progress = ((e['progress'] ?? 0) as num).toInt().clamp(0, 100);
    final done = e['status'] == 'completed';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE4E0E9)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 46,
            height: 46,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 46,
                  height: 46,
                  child: CircularProgressIndicator(
                    value: progress / 100,
                    strokeWidth: 5,
                    backgroundColor: const Color(0xFFEDEAF4),
                    color: done ? const Color(0xFF4C7A6B) : AppTheme.purple,
                  ),
                ),
                Text('$progress%',
                    style: const TextStyle(
                        fontSize: 10.5, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${e['courseTitle'] ?? 'Course'}',
                    style: const TextStyle(
                        color: AppTheme.deepBlue, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(done ? 'Completed' : 'In progress',
                    style: const TextStyle(
                        color: AppTheme.greyText, fontSize: 12.5)),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: () => _open(
                CoursePlayerScreen(courseId: '${e['courseId'] ?? ''}')),
            child: Text(done ? 'Review' : 'Continue'),
          ),
        ],
      ),
    );
  }

  Widget _achievementsCard(List<Map<String, dynamic>> completed, double hours) {
    return DashCard(
      title: 'Achievements',
      child: completed.isEmpty
          ? const Text(
              'Finish a course and pass its assessment to earn your first certificate.',
              style: TextStyle(color: AppTheme.greyText, height: 1.5),
            )
          : Column(
              children: [
                _line(Icons.workspace_premium_outlined, 'Certificates',
                    '${completed.length}'),
                _line(Icons.schedule_rounded, 'Learning hours',
                    hours.toStringAsFixed(hours % 1 == 0 ? 0 : 1)),
                const Divider(),
                for (final c in completed)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: const Icon(Icons.verified_outlined,
                        color: AppTheme.purple),
                    title: Text('${c['courseTitle'] ?? 'Course'}'),
                    trailing: TextButton(
                      onPressed: ((c['certificateId'] ?? '') as String).isEmpty
                          ? null
                          : () => _open(CertificateScreen(
                              certificateId: c['certificateId'] as String)),
                      child: const Text('View'),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _line(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.purple, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(label)),
          Text(value,
              style: const TextStyle(
                  color: AppTheme.deepBlue, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  /// Status of each payment: Pending review, Confirmed or Rejected.
  Widget _paymentsCard() {
    final uid = context.read<AuthProvider>().user?.uid ?? '';
    return DashCard(
      title: 'My Payments',
      trailing: TextButton(
        onPressed: () => _open(const MyPaymentsScreen()),
        child: const Text('All payments'),
      ),
      child: StreamBuilder<List<PaymentRecord>>(
        stream: PaymentService.instance.mine(uid),
        builder: (context, snap) {
          final list = (snap.data ?? const <PaymentRecord>[]).take(5).toList();
          if (list.isEmpty) {
            return const Text('No payments yet.',
                style: TextStyle(color: AppTheme.greyText));
          }
          return Column(
            children: [
              for (final p in list)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(p.title),
                  subtitle: Text('RM ${p.amount.toStringAsFixed(2)} · ${p.reference}'),
                  trailing: Chip(
                    label: Text(p.statusLabel,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _ordersCard() {
    return DashCard(
      title: 'My Orders',
      trailing: Wrap(
        children: [
          TextButton(
            onPressed: () => _open(const DigitalLibraryScreen()),
            child: const Text('Digital Products'),
          ),
          TextButton(
            onPressed: () => _open(const MyOrdersScreen()),
            child: const Text('All orders'),
          ),
        ],
      ),
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _orders,
        builder: (context, snap) {
          final orders = _docs(snap);
          if (orders.isEmpty) {
            return EmptyState(
              icon: Icons.receipt_long_outlined,
              message: 'No orders yet. Digital and physical products you buy '
                  'will show here with their status.',
              actionLabel: 'Visit Store',
              onAction: () => _open(const StoreScreen()),
            );
          }
          orders.sort((a, b) => ((b['createdAt'] as Timestamp?)
                      ?.millisecondsSinceEpoch ??
                  0)
              .compareTo(
                  (a['createdAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 0));
          return Column(
            children: [
              for (final o in orders.take(5))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.shopping_bag_outlined,
                      color: AppTheme.purple),
                  title: Text('#${o['orderNumber'] ?? '—'}'),
                  subtitle: Text(
                      'RM ${((o['total'] ?? 0) as num).toStringAsFixed(2)}'),
                  trailing: Chip(
                    label: Text((o['status'] ?? 'Pending') as String),
                    backgroundColor: AppTheme.softYellow.withValues(alpha: 0.4),
                    side: BorderSide.none,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _profileCard() {
    final user = context.watch<AuthProvider>().user;
    final extra = user?.extra ?? const <String, dynamic>{};
    return DashCard(
      title: 'Profile',
      child: Column(
        children: [
          _line(Icons.person_outline, 'Name', user?.name ?? ''),
          _line(Icons.email_outlined, 'Email', user?.email ?? ''),
          _line(Icons.phone_outlined, 'Phone', '${extra['phone'] ?? '—'}'),
          _line(Icons.public, 'Country', '${extra['country'] ?? '—'}'),
        ],
      ),
    );
  }
}

/// Circular "overall progress" indicator in the dashboard header.
class _ProgressRing extends StatelessWidget {
  final double value; // 0..1
  final double size;
  const _ProgressRing({required this.value, required this.size});

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(size: Size(size, size), painter: _RingPainter(v)),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${(v * 100).round()}%',
                  style: const TextStyle(
                      color: AppTheme.deepBlue,
                      fontSize: 24,
                      fontWeight: FontWeight.w800)),
              const Text('overall',
                  style: TextStyle(color: AppTheme.greyText, fontSize: 11.5)),
            ],
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;
  _RingPainter(this.value);

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 12.0;
    final rect = Rect.fromLTWH(
        stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = const Color(0xFFEDEAF4);
    final bar = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = AppTheme.deepBlue;
    canvas.drawArc(rect, 0, 6.283185, false, track);
    if (value > 0) {
      canvas.drawArc(rect, -1.570796, 6.283185 * value, false, bar);
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.value != value;
}
