import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/app_user.dart';
import '../auth/auth_provider.dart';
import '../content/articles.dart';
import '../content/stories.dart';
import '../learning/course_service.dart';
import '../store/store_service.dart';
import '../theme/app_theme.dart';
import '../widgets/stat_card.dart';
import 'admin_breakdown.dart';
import 'admin_charts.dart';
import 'admin_service.dart';

/// Platform at a glance (brief: Admin Dashboard).
class AdminDashboardTab extends StatefulWidget {
  const AdminDashboardTab({super.key});

  @override
  State<AdminDashboardTab> createState() => _AdminDashboardTabState();
}

class _AdminDashboardTabState extends State<AdminDashboardTab> {
  late Future<Map<String, int>> _counts = AdminService.instance.counts();
  bool _loadingSamples = false;

  /// One click: puts sample courses, products, articles and stories into
  /// Firestore so Upskilling, Store and Insights are not empty.
  /// Courses and products can safely be loaded twice; articles and stories
  /// are only loaded when their collection is still empty.
  Future<void> _loadAllSamples() async {
    setState(() => _loadingSamples = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final db = FirebaseFirestore.instance;
      await CourseService.instance.loadSampleCourses();
      await StoreService.instance.loadSampleProducts();
      if ((await db.collection('articles').limit(1).get()).docs.isEmpty) {
        await ArticleService.instance.loadSamples();
      }
      if ((await db.collection('stories').limit(1).get()).docs.isEmpty) {
        await StoryService.instance.loadSamples();
      }
      messenger.showSnackBar(const SnackBar(
          content: Text('Sample courses, products, articles and stories loaded.')));
      if (mounted) setState(() => _counts = AdminService.instance.counts());
    } catch (e) {
      debugPrint('Load samples failed: $e');
      messenger.showSnackBar(const SnackBar(
          content: Text('Could not load. Publish the Firestore rules and make sure you are an admin.')));
    } finally {
      if (mounted) setState(() => _loadingSamples = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, int>>(
      future: _counts,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Could not load the numbers. Are the Firestore rules published?'),
              TextButton(
                onPressed: () => setState(() => _counts = AdminService.instance.counts()),
                child: const Text('Try again'),
              ),
            ],
          );
        }
        final c = snap.data!;
        String n(String k) => '${c[k] ?? 0}';
        final isAdmin = context.watch<AuthProvider>().role == UserRole.admin;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Needs your attention',
                      style: TextStyle(
                          color: AppTheme.deepBlue,
                          fontSize: 16,
                          fontWeight: FontWeight.w800)),
                ),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: () =>
                      setState(() => _counts = AdminService.instance.counts()),
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                _attention(Icons.payments_outlined, n('ordersPendingPayment'),
                    'Payments awaiting review', AppTheme.deepBlue, Colors.white),
                _attention(Icons.mark_email_unread_outlined, n('enquiriesNew'),
                    'New enquiries', AppTheme.softYellow, AppTheme.deepBlue),
                _attention(Icons.edit_note_rounded, n('coursesDraft'),
                    'Draft courses', Colors.white, AppTheme.deepBlue,
                    outlined: true),
              ],
            ),
            const SizedBox(height: 26),
            const Text('Platform',
                style: TextStyle(
                    color: AppTheme.deepBlue,
                    fontSize: 16,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            StatGrid(children: [
              StatCard(icon: Icons.people_alt_outlined, value: n('users'), label: 'Total users'),
              StatCard(icon: Icons.person_outline, value: n('individuals'), label: 'Individual learners', color: AppTheme.deepBlue),
              StatCard(icon: Icons.business_outlined, value: n('employers'), label: 'Organisations', color: const Color(0xFFD99A00)),
              StatCard(icon: Icons.school_outlined, value: n('coursesPublished'), label: 'Published courses', color: const Color(0xFF4C7A6B)),
              StatCard(icon: Icons.storefront_outlined, value: n('productsPublished'), label: 'Published products', color: AppTheme.deepBlue),
              StatCard(icon: Icons.menu_book_rounded, value: n('enrolments'), label: 'Enrolments', color: const Color(0xFF4C7A6B)),
              StatCard(icon: Icons.workspace_premium_outlined, value: n('certificates'), label: 'Certificates issued'),
              StatCard(icon: Icons.receipt_long_outlined, value: n('orders'), label: 'Orders', color: AppTheme.deepBlue),
            ]),
            const SizedBox(height: 22),
            const AdminChartsCard(),
            const SizedBox(height: 18),
            const AdminBreakdownCard(),
            if (isAdmin) ...[
              const SizedBox(height: 26),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE4E7EC)),
                ),
                child: Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: const Text(
                        'Sample data: adds placeholder courses, products, articles '
                        'and stories (labelled as samples). Existing items are kept.',
                        style: TextStyle(
                            color: AppTheme.greyText, fontSize: 13, height: 1.4),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _loadingSamples ? null : _loadAllSamples,
                      icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                      label: Text(_loadingSamples
                          ? 'Loading…'
                          : 'Load all sample data'),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// A large tile for something an administrator should act on.
Widget _attention(IconData icon, String value, String label, Color bg, Color fg,
    {bool outlined = false}) {
  return Container(
    width: 262,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(20),
      border: outlined ? Border.all(color: const Color(0xFFE4E7EC)) : null,
    ),
    child: Row(
      children: [
        Icon(icon, color: fg, size: 30),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value,
                  style: TextStyle(
                      color: fg,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      height: 1.05)),
              const SizedBox(height: 2),
              Text(label,
                  style: TextStyle(color: fg.withValues(alpha: 0.85), fontSize: 13)),
            ],
          ),
        ),
      ],
    ),
  );
}
