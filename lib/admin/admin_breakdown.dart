import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Admin dashboard: how many learners and staff, and for every course how
/// many people enrolled, completed and received a certificate. Also, for each
/// staff member, the courses they own and the learners in them.
class AdminBreakdownCard extends StatefulWidget {
  const AdminBreakdownCard({super.key});

  @override
  State<AdminBreakdownCard> createState() => _AdminBreakdownCardState();
}

class _Row {
  final String title;
  final String owner;
  int enrolled = 0;
  int completed = 0;
  int certificates = 0;
  _Row(this.title, this.owner);
}

class _Staff {
  final String name;
  int courses = 0;
  int learners = 0;
  _Staff(this.name);
}

class _Data {
  final int learners;
  final int staffCount;
  final int published;
  final int pending;
  final int enrolments;
  final List<_Row> courseRows;
  final List<_Staff> staffRows;
  const _Data(this.learners, this.staffCount, this.published, this.pending,
      this.enrolments, this.courseRows, this.staffRows);
}

class _AdminBreakdownCardState extends State<AdminBreakdownCard> {
  late Future<_Data> _data = _load();

  Future<_Data> _load() async {
    final db = FirebaseFirestore.instance;
    final users = await db.collection('users').get();
    final courses = await db.collection('courses').get();
    final enrolments = await db.collection('enrolments').get();

    var learners = 0;
    final staff = <String, _Staff>{};
    for (final u in users.docs) {
      final d = u.data();
      final role = '${d['role'] ?? ''}';
      if (role == 'individual' || role == 'employer') learners++;
      if (role == 'trainer') {
        staff[u.id] = _Staff('${d['name'] ?? d['email'] ?? 'Staff'}');
      }
    }

    final rows = <String, _Row>{};
    var published = 0;
    var pending = 0;
    for (final c in courses.docs) {
      final d = c.data();
      final status = '${d['status'] ?? ''}';
      if (status == 'published') published++;
      if (status == 'pending') pending++;
      final ownerUid = '${d['ownerUid'] ?? ''}';
      rows[c.id] = _Row('${d['title'] ?? c.id}', staff[ownerUid]?.name ?? '');
      staff[ownerUid]?.courses++;
    }

    for (final e in enrolments.docs) {
      final d = e.data();
      final row = rows['${d['courseId'] ?? ''}'];
      if (row != null) {
        row.enrolled++;
        if ('${d['status'] ?? ''}' == 'completed') row.completed++;
        if ('${d['certificateId'] ?? ''}'.isNotEmpty) row.certificates++;
      }
      staff['${d['ownerUid'] ?? ''}']?.learners++;
    }

    final list = rows.values.toList()
      ..sort((a, b) => b.enrolled.compareTo(a.enrolled));
    return _Data(learners, staff.length, published, pending,
        enrolments.docs.length, list, staff.values.toList());
  }

  Widget _stat(String label, String value) => Container(
        width: 170,
        padding: const EdgeInsets.all(14),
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
                    color: AppTheme.deepBlue,
                    fontSize: 24,
                    fontWeight: FontWeight.w800)),
            Text(label,
                style: const TextStyle(color: AppTheme.greyText, fontSize: 12.5)),
          ],
        ),
      );

  Widget _box(String title, Widget child) => Container(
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
            const SizedBox(height: 12),
            SingleChildScrollView(scrollDirection: Axis.horizontal, child: child),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_Data>(
      future: _data,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()));
        }
        if (snap.hasError || snap.data == null) {
          return Row(children: [
            const Expanded(child: Text('Could not load the breakdown. Are the Firestore rules published?')),
            TextButton(
                onPressed: () => setState(() => _data = _load()),
                child: const Text('Try again')),
          ]);
        }
        final d = snap.data!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _stat('Learners', '${d.learners}'),
                _stat('Employees (staff)', '${d.staffCount}'),
                _stat('Courses published', '${d.published}'),
                _stat('Waiting for approval', '${d.pending}'),
                _stat('Total enrolments', '${d.enrolments}'),
              ],
            ),
            const SizedBox(height: 16),
            _box(
              'Courses: enrolled, completed, certificates',
              DataTable(
                columns: const [
                  DataColumn(label: Text('Course')),
                  DataColumn(label: Text('Owner')),
                  DataColumn(label: Text('Enrolled'), numeric: true),
                  DataColumn(label: Text('Completed'), numeric: true),
                  DataColumn(label: Text('Certificates'), numeric: true),
                ],
                rows: [
                  for (final r in d.courseRows)
                    DataRow(cells: [
                      DataCell(Text(r.title)),
                      DataCell(Text(r.owner.isEmpty ? '-' : r.owner)),
                      DataCell(Text('${r.enrolled}')),
                      DataCell(Text('${r.completed}')),
                      DataCell(Text('${r.certificates}')),
                    ]),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _box(
              'Employees (staff): courses owned and learners',
              d.staffRows.isEmpty
                  ? const Text('No employee accounts yet.',
                      style: TextStyle(color: AppTheme.greyText))
                  : DataTable(
                      columns: const [
                        DataColumn(label: Text('Employee')),
                        DataColumn(label: Text('Courses'), numeric: true),
                        DataColumn(label: Text('Learners'), numeric: true),
                      ],
                      rows: [
                        for (final s in d.staffRows)
                          DataRow(cells: [
                            DataCell(Text(s.name)),
                            DataCell(Text('${s.courses}')),
                            DataCell(Text('${s.learners}')),
                          ]),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }
}
