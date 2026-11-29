import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;

/// Writes in-app notifications (the bell icon). No e-mail is sent.
///
/// A notification is addressed in one of three ways:
///  - recipientEmail : a learner / employer (matched with their login email)
///  - recipientUid   : a staff member
///  - forRole        : 'admin', shown to every administrator
class Notify {
  Notify._();

  static final _col = FirebaseFirestore.instance.collection('notifications');

  static Future<void> _add(Map<String, dynamic> data) async {
    try {
      await _col.add({
        ...data,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      // A failed notification must never break the real action.
      debugPrint('Notification skipped: $e');
    }
  }

  static Future<void> toEmail(String email, String title, String body,
      {String link = ''}) {
    final e = email.trim().toLowerCase();
    if (e.isEmpty) return Future.value();
    return _add({'recipientEmail': e, 'title': title, 'body': body, 'link': link});
  }

  static Future<void> toUid(String uid, String title, String body,
      {String link = ''}) {
    if (uid.isEmpty) return Future.value();
    return _add({'recipientUid': uid, 'title': title, 'body': body, 'link': link});
  }

  /// [link] says which admin screen to open: payments | approvals | enquiries.
  static Future<void> toAdmins(String title, String body, {String link = ''}) {
    return _add({'forRole': 'admin', 'title': title, 'body': body, 'link': link});
  }
}
