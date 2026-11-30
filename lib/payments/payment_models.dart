import 'package:cloud_firestore/cloud_firestore.dart';

/// A card payment waiting for (or past) admin review.
/// kind: order | course | license
/// status: pending | paid | rejected
class PaymentRecord {
  final String id;
  final String uid;
  final String userName;
  final String userEmail;
  final String kind;
  final String refId; // order id, course id, or course id for a seat purchase
  final String title;
  final double amount;
  final String status;
  final String cardBrand;
  final String last4;
  final String cardName;
  final String reference;
  final Map<String, dynamic> payload;
  final String note;
  final DateTime createdAt;

  const PaymentRecord({
    required this.id,
    required this.uid,
    required this.userName,
    required this.userEmail,
    required this.kind,
    required this.refId,
    required this.title,
    required this.amount,
    required this.status,
    required this.cardBrand,
    required this.last4,
    required this.cardName,
    required this.reference,
    required this.payload,
    required this.note,
    required this.createdAt,
  });

  /// How the customer paid, for lists.
  String get methodLabel =>
      cardBrand == 'Stripe' ? 'Stripe (test mode)' : '$cardBrand •••• $last4';

  String get kindLabel {
    switch (kind) {
      case 'course':
        return 'Course';
      case 'license':
        return 'Course seats';
      default:
        return 'Store order';
    }
  }

  String get statusLabel {
    switch (status) {
      case 'paid':
        return 'Confirmed';
      case 'rejected':
        return 'Rejected';
      default:
        return 'Pending review';
    }
  }

  factory PaymentRecord.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    String s(String k) => (d[k] ?? '') as String;
    final card = d['card'] == null
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(d['card'] as Map);
    return PaymentRecord(
      id: doc.id,
      uid: s('uid'),
      userName: s('userName'),
      userEmail: s('userEmail'),
      kind: s('kind'),
      refId: s('refId'),
      title: s('title'),
      amount: ((d['amount'] ?? 0) as num).toDouble(),
      status: s('status').isEmpty ? 'pending' : s('status'),
      cardBrand: (card['brand'] ?? 'Card') as String,
      last4: (card['last4'] ?? '') as String,
      cardName: (card['name'] ?? '') as String,
      reference: s('reference'),
      payload: d['payload'] == null
          ? <String, dynamic>{}
          : Map<String, dynamic>.from(d['payload'] as Map),
      note: s('note'),
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
