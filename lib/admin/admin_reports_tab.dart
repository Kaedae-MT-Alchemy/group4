import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../employer/report_export.dart' show saveCsv;
import '../theme/app_theme.dart';

/// Admin Portal > Reports: platform-wide CSV exports for enrolments, orders
/// and certificates (the brief's "Generate reports").
class AdminReportsTab extends StatefulWidget {
  const AdminReportsTab({super.key});

  @override
  State<AdminReportsTab> createState() => _AdminReportsTabState();
}

class _AdminReportsTabState extends State<AdminReportsTab> {
  String? _busy;

  static String _cell(Object? v) {
    final s = '${v ?? ''}';
    final needsQuotes = s.contains(',') || s.contains('"') || s.contains('\n');
    return needsQuotes ? '"${s.replaceAll('"', '""')}"' : s;
  }

  static String _csv(List<List<Object?>> rows) =>
      rows.map((r) => r.map(_cell).join(',')).join('\n');

  static String _date(Object? t) =>
      t is Timestamp ? t.toDate().toIso8601String().substring(0, 10) : '';

  Future<void> _export(String key, String file) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = key);
    try {
      final db = FirebaseFirestore.instance;
      late final String csv;
      if (key == 'enrolments') {
        final s = await db.collection('enrolments').limit(2000).get();
        csv = _csv([
          ['Learner', 'Email', 'Course', 'Progress %', 'Passed', 'Best score', 'Enrolled on'],
          for (final d in s.docs)
            [
              d['learnerName'] ?? '',
              d['learnerEmail'] ?? '',
              d['courseTitle'] ?? '',
              d.data()['progress'] ?? 0,
              (d.data()['passed'] ?? false) == true ? 'Yes' : 'No',
              d.data()['bestScore'] ?? '',
              _date(d.data()['enrolledAt']),
            ],
        ]);
      } else if (key == 'orders') {
        final s = await db.collection('orders').limit(2000).get();
        csv = _csv([
          ['Order number', 'Customer', 'Total (RM)', 'Payment status', 'Order status', 'Date'],
          for (final d in s.docs)
            [
              d.data()['orderNumber'] ?? d.id,
              (d.data()['customer'] is Map)
                  ? (d.data()['customer'] as Map)['name'] ?? ''
                  : '',
              d.data()['total'] ?? 0,
              d.data()['paymentStatus'] ?? '',
              d.data()['status'] ?? '',
              _date(d.data()['createdAt']),
            ],
        ]);
      } else {
        final s = await db.collection('certificates').limit(2000).get();
        csv = _csv([
          ['Certificate ID', 'Learner', 'Course', 'Instructor', 'Issued on'],
          for (final d in s.docs)
            [
              d.id,
              d.data()['learnerName'] ?? '',
              d.data()['courseTitle'] ?? '',
              d.data()['instructor'] ?? '',
              _date(d.data()['issuedAt']),
            ],
        ]);
      }
      await saveCsv(csv, file);
    } catch (e) {
      debugPrint('Report export failed: $e');
      messenger.showSnackBar(const SnackBar(
          content: Text('Could not create the report. Publish the Firestore rules and sign in as an administrator.')));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Widget _tile(IconData icon, String key, String title, String text, String file) {
    final busy = _busy == key;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE4E7EC)),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppTheme.purple.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppTheme.purple),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: AppTheme.deepBlue,
                        fontWeight: FontWeight.w800,
                        fontSize: 16)),
                const SizedBox(height: 2),
                Text(text,
                    style: const TextStyle(
                        color: AppTheme.greyText, height: 1.4)),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: _busy != null ? null : () => _export(key, file),
            icon: busy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.download_outlined, size: 18),
            label: Text(busy ? 'Preparing…' : 'Export CSV'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _tile(Icons.menu_book_outlined, 'enrolments', 'Enrolments',
            'Every learner, their course, progress, score and pass result.',
            'Enrolments-Report'),
        _tile(Icons.receipt_long_outlined, 'orders', 'Orders',
            'Order numbers, customers, totals and payment and order status.',
            'Orders-Report'),
        _tile(Icons.workspace_premium_outlined, 'certificates', 'Certificates',
            'Every certificate issued, with its ID, learner and course.',
            'Certificates-Report'),
      ],
    );
  }
}
