import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import '../notifications/notify_service.dart';
import 'package:flutter/foundation.dart';

import '../employer/employer_service.dart';
import '../learning/course_service.dart';
import '../store/store_service.dart';
import 'card_payment_sheet.dart';
import 'payment_models.dart';

/// Card payments are reviewed by an admin:
///   customer pays -> status "pending" -> admin confirms -> "paid" (the
///   order / course / seats are then released) or "rejected".
class PaymentService {
  PaymentService._();
  static final PaymentService instance = PaymentService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _col => _db.collection('payments');

  String _reference() {
    final now = DateTime.now();
    final yy = (now.year % 100).toString().padLeft(2, '0');
    final mm = now.month.toString().padLeft(2, '0');
    final dd = now.day.toString().padLeft(2, '0');
    return 'RCPT-$yy$mm$dd-${Random.secure().nextInt(900000) + 100000}';
  }

  /// Records a payment as PENDING. Only brand / last four / name are saved.
  Future<String> submit({
    required String uid,
    required String userName,
    required String userEmail,
    required String kind,
    required String refId,
    required String title,
    required double amount,
    required CardDetails card,
    Map<String, dynamic> payload = const {},
  }) async {
    final ref = _col.doc();
    await ref.set({
      'uid': uid,
      'userName': userName,
      'userEmail': userEmail.toLowerCase(),
      'kind': kind,
      'refId': refId,
      'title': title,
      'amount': amount,
      'status': 'pending',
      'card': {'brand': card.brand, 'last4': card.last4, 'name': card.name},
      'reference': _reference(),
      'payload': payload,
      'note': '',
      'createdAt': FieldValue.serverTimestamp(),
    });
    await Notify.toAdmins(
      'New payment to review',
      '$userName submitted RM${amount.toStringAsFixed(2)} for "$title".',
      link: 'payments',
    );
    return ref.id;
  }

  Stream<List<PaymentRecord>> mine(String uid) {
    return _col.where('uid', isEqualTo: uid).snapshots().map((s) {
      final list = s.docs.map(PaymentRecord.fromDoc).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// Staff: every payment, newest first.
  Stream<List<PaymentRecord>> all() {
    return _col
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(PaymentRecord.fromDoc).toList());
  }

  /// Admin confirms the money arrived: releases what was paid for.
  Future<void> approve(PaymentRecord p) async {
    final current = await _col.doc(p.id).get();
    if ((current.data()?['status'] ?? 'pending') != 'pending') return;

    switch (p.kind) {
      case 'order':
        final order = await _db.collection('orders').doc(p.refId).get();
        if (order.exists) {
          await StoreService.instance.markPaymentReceived(OrderRecord.fromDoc(order));
        }
        break;
      case 'course':
        await CourseService.instance.enrolPaid(
          courseId: p.refId,
          courseTitle: (p.payload['courseTitle'] ?? p.title) as String,
          uid: p.uid,
          amountPaid: p.amount,
          learnerName: p.userName,
          learnerEmail: p.userEmail,
        );
        break;
      case 'license':
        await EmployerService.instance.grantLicense(
          orgId: p.uid,
          courseId: p.refId,
          courseTitle: (p.payload['courseTitle'] ?? p.title) as String,
          pricePerSeat: ((p.payload['pricePerSeat'] ?? 0) as num).toDouble(),
          seats: ((p.payload['seats'] ?? 0) as num).toInt(),
          amountPaid: p.amount,
        );
        break;
    }

    await _col.doc(p.id).update({
      'status': 'paid',
      'reviewedAt': FieldValue.serverTimestamp(),
    });
    await _notify(
      p.userEmail,
      'Payment confirmed',
      'Your payment of RM ${p.amount.toStringAsFixed(2)} for "${p.title}" was confirmed (${p.reference}).',
    );
  }

  /// Admin could not confirm the payment.
  Future<void> reject(PaymentRecord p, String note) async {
    final current = await _col.doc(p.id).get();
    if ((current.data()?['status'] ?? 'pending') != 'pending') return;

    if (p.kind == 'order') {
      await _db.collection('orders').doc(p.refId).update({
        'paymentStatus': 'failed',
        'payment.status': 'failed',
        'status': 'Cancelled',
      });
    }
    await _col.doc(p.id).update({
      'status': 'rejected',
      'note': note,
      'reviewedAt': FieldValue.serverTimestamp(),
    });
    await _notify(
      p.userEmail,
      'Payment not confirmed',
      'We could not confirm your payment for "${p.title}" (${p.reference}).${note.isEmpty ? '' : ' Reason: $note'}',
    );
  }

  Future<void> _notify(String email, String title, String body) async {
    if (email.isEmpty) return;
    try {
      await _db.collection('notifications').add({
        'recipientEmail': email.toLowerCase(),
        'title': title,
        'body': body,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Notification skipped: $e');
    }
  }
}
