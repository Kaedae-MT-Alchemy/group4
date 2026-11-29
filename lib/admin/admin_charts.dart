import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Revenue per month (confirmed payments) and orders by status, drawn with
/// plain widgets so no chart package is needed. Reads the `payments` and
/// `orders` collections, which only staff can read (Firestore rules).
class AdminChartsCard extends StatefulWidget {
  const AdminChartsCard({super.key});

  @override
  State<AdminChartsCard> createState() => _AdminChartsCardState();
}

class _ChartData {
  final List<String> monthLabels;
  final List<double> monthRevenue;
  final Map<String, int> ordersByStatus;
  final double total;
  const _ChartData(
      this.monthLabels, this.monthRevenue, this.ordersByStatus, this.total);
}

const _monthNames = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

class _AdminChartsCardState extends State<AdminChartsCard> {
  late Future<_ChartData> _data = _load();

  Future<_ChartData> _load() async {
    final db = FirebaseFirestore.instance;
    final now = DateTime.now();

    // The last 6 months, oldest first.
    final keys = <String>[];
    final labels = <String>[];
    for (var i = 5; i >= 0; i--) {
      final m = DateTime(now.year, now.month - i, 1);
      keys.add('${m.year}-${m.month}');
      labels.add(_monthNames[m.month - 1]);
    }
    final revenue = List<double>.filled(6, 0);
    var total = 0.0;

    final paid =
        await db.collection('payments').where('status', isEqualTo: 'paid').get();
    for (final doc in paid.docs) {
      final d = doc.data();
      final amount = (d['amount'] is num) ? (d['amount'] as num).toDouble() : 0.0;
      total += amount;
      final ts = (d['reviewedAt'] ?? d['createdAt']);
      if (ts is Timestamp) {
        final t = ts.toDate();
        final i = keys.indexOf('${t.year}-${t.month}');
        if (i >= 0) revenue[i] += amount;
      }
    }

    final byStatus = <String, int>{};
    final orders = await db.collection('orders').get();
    for (final doc in orders.docs) {
      final s = '${doc.data()['status'] ?? 'Pending'}';
      byStatus[s] = (byStatus[s] ?? 0) + 1;
    }
    return _ChartData(labels, revenue, byStatus, total);
  }

  void _reload() => setState(() => _data = _load());

  Widget _card({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE4E0E9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  color: AppTheme.deepBlue,
                  fontSize: 16,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  /// Vertical bars, one per label.
  Widget _bars(List<String> labels, List<double> values, String Function(double) fmt) {
    final maxV = values.fold<double>(0, (a, b) => b > a ? b : a);
    return SizedBox(
      height: 190,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(values[i] == 0 ? '' : fmt(values[i]),
                        style: const TextStyle(
                            fontSize: 11, color: AppTheme.greyText)),
                    const SizedBox(height: 4),
                    Container(
                      height: maxV == 0 ? 4 : 4 + (values[i] / maxV) * 120,
                      decoration: BoxDecoration(
                        color: values[i] == 0
                            ? const Color(0xFFE4E0E9)
                            : AppTheme.deepBlue,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6)),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(labels[i],
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_ChartData>(
      future: _data,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snap.hasError || snap.data == null) {
          return _card(
            title: 'Revenue and orders',
            child: Row(children: [
              const Expanded(
                  child: Text('Could not load the charts. Are the Firestore rules published?')),
              TextButton(onPressed: _reload, child: const Text('Try again')),
            ]),
          );
        }
        final d = snap.data!;
        final statuses = d.ordersByStatus.keys.toList()..sort();
        final counts = [for (final s in statuses) d.ordersByStatus[s]!.toDouble()];

        return LayoutBuilder(builder: (context, c) {
          final revenue = _card(
            title:
                'Revenue by month (confirmed payments) · total RM ${d.total.toStringAsFixed(0)}',
            child: _bars(d.monthLabels, d.monthRevenue,
                (v) => v.toStringAsFixed(0)),
          );
          final orders = _card(
            title: 'Orders by status',
            child: statuses.isEmpty
                ? const Text('No orders yet.',
                    style: TextStyle(color: AppTheme.greyText))
                : _bars(statuses, counts, (v) => v.toStringAsFixed(0)),
          );
          if (c.maxWidth < 800) {
            return Column(children: [revenue, const SizedBox(height: 14), orders]);
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: revenue),
              const SizedBox(width: 14),
              Expanded(flex: 2, child: orders),
            ],
          );
        });
      },
    );
  }
}
