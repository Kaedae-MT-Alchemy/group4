import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../learning/certificate_utils.dart';
import '../learning/course_models.dart';
import '../screens/certificate_screen.dart';
import '../theme/app_theme.dart';

/// Admin Portal > Certificates: the most recent certificates that learners
/// have earned, with a link to open each one.
class AdminCertificatesTab extends StatelessWidget {
  const AdminCertificatesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final query = FirebaseFirestore.instance
        .collection('certificates')
        .orderBy('issuedAt', descending: true)
        .limit(100);

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: query.snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const Text(
              'Could not load certificates. Publish the Firestore rules and sign in as an administrator.');
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final certs = snap.data!.docs.map(CertificateRecord.fromDoc).toList();
        if (certs.isEmpty) {
          return const Text('No certificates have been issued yet.');
        }
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE4E7EC)),
          ),
          child: Column(
            children: [
              for (var i = 0; i < certs.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.workspace_premium_outlined,
                      color: AppTheme.purple),
                  title: Text(certs[i].learnerName,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                      '${certs[i].courseTitle}\n${certs[i].id} · ${formatDate(certs[i].issuedAt)}'),
                  isThreeLine: true,
                  trailing: TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            CertificateScreen(certificateId: certs[i].id),
                      ),
                    ),
                    child: const Text('Open'),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
